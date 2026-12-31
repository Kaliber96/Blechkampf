--!strict
--!native
-- Wege auf dem Raketenfeld (Plan: shared/RkFeld.luau): dieselben Fragen und Antworten wie in Karten.luau, aber mit Höhe. Zwei Lagen von Feldern (1,5 Studs):
--   Lage 1: alles unter freiem Himmel – Feld, Gräben, Rampen, Trichter. Grabenränder sind Hindernisse, Rampen die einzigen Lücken darin.
--   Lage 2: der Tunnel darunter. An den Mündungen (F.TORE) hängen die Lagen aneinander.
-- Karten.luau reicht seine Fragen hierher weiter, solange diese Karte steht. Gerechnet wird in Puffern (140.000 Felder), im Match in Portionen (W.takt).
-- Hineinspringen darf jeder überall; hinaus geht es über die Rampen (oder mit einem Sprung). Bots nehmen die Rampen.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local F = require(RS.Shared.RkFeld)
local HU = require(script.Parent.Huelle)

local W = {}
W.an = false
W.netz = nil :: any -- { nx, nz, zu, hind, w, h }: die ersten nx·nz Einträge von zu sind Lage 1 (wie Karten.netz)
W.JE_TAKT = 16000 -- so viele Felder rechnet die Wegsuche höchstens in einem Takt (in Puffern etwa halb so teuer wie in Karten.luau)
W.gerechnet = 0

local ZELLE, RAND, KACHEL = 1.5, 1.6, 12
local NX, NZ = F.B / ZELLE, F.T / ZELLE
local N1 = NX * NZ
local HB, HT = F.B / 2, F.T / 2
-- Lage 2: nur der Streifen, in dem der Tunnel liegt
local TR = F.TUNNEL
local T0: number, T1: number = TR[1].z0, TR[1].z1
for _, r in F.TUNNEL do T0, T1 = math.min(T0, r.z0), math.max(T1, r.z1) end
local TZ0 = math.floor(((T0 :: number) + HT) / ZELLE) - 2 -- erste Reihe
local TN = math.ceil(((T1 :: number) + HT) / ZELLE) + 2 - TZ0 -- Reihen
local N = N1 + NX * TN
W.zahl = N
local KNX = math.ceil(F.B / KACHEL)
local floor, ceil, max, min, abs, clamp, huge = math.floor, math.ceil, math.max, math.min, math.abs, math.clamp, math.huge

type Hindernis = { number } -- x0, x1, z0, z1 (mit Rand), Lage, Stempel
local hind: { Hindernis } = {}
local kacheln: { { [number]: { Hindernis } } } = { {}, {} }
local fest: { [number]: { { number } } } = {} -- feste Kästen für den Schummel-Schutz: x0, x1, z0, z1, y0, y1
local formen: { any } = {}
local quer: { [number]: number } = {} -- Feld an einer Mündung → Feld auf der anderen Lage
local zu = buffer.create(N) -- wie oft gesperrt (0 = frei; Bauwerke zählen dazu)
local zuListe: { boolean } = {}
local senken: { [number]: { F.Senke } } = {}

-- ---------- Höhe ----------
for _, s in F.SENKEN do
	for iz = floor((s.z0 + HT) / KACHEL), floor((s.z1 + HT - 0.01) / KACHEL) do
		for ix = floor((s.x0 + HB) / KACHEL), floor((s.x1 + HB - 0.01) / KACHEL) do
			local k = iz * KNX + ix
			local l = senken[k]
			if l then table.insert(l, s) else senken[k] = { s } end
		end
	end
end
local function senkeBei(x: number, z: number): F.Senke?
	for _, s in senken[floor((z + HT) / KACHEL) * KNX + floor((x + HB) / KACHEL)] or {} do
		if x >= s.x0 and x <= s.x1 and z >= s.z0 and z <= s.z1 then return s end
	end
	return nil
end
W.senkeBei = senkeBei
local function imTunnel(x: number, z: number): boolean
	for _, r in F.TUNNEL do
		if x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1 then return true end
	end
	return false
end
-- Auf welcher Lage ist dieser Punkt?
local function lageVon(p: Vector3): number return if p.Y < F.DECKE - 0.5 and p.Z > (T0 :: number) - 0.01 and p.Z < (T1 :: number) + 0.01 and imTunnel(p.X, p.Z) then 2 else 1 end
W.lageVon = lageVon
local function hoehe(x: number, z: number, lage: number): number
	if lage == 2 then return F.UNTEN end
	local s = senkeBei(x, z)
	return if s then F.senkeHoehe(s, x, z) else 0
end
function W.bodenBei(p: Vector3): number return hoehe(p.X, p.Z, lageVon(p)) end
-- Höhe unter freiem Himmel (nie der Tunnel)
function W.obenBei(x: number, z: number): number return hoehe(x, z, 1) end
-- Fühler nach vorn, dem Boden folgend (sonst träfe er auf einer Rampe die Rampe)
function W.entlang(von: Vector3, dir: Vector3, weit: number): Vector3
	local ende = von + dir * weit
	local d = W.bodenBei(ende) - W.bodenBei(von)
	if abs(d) < 0.05 or abs(d) > weit then return dir * weit end
	return dir * weit + Vector3.new(0, d, 0)
end

-- ---------- Netz ----------
local function eintragen(h: Hindernis)
	table.insert(hind, h)
	local l = kacheln[h[5]]
	for iz = max(0, floor((h[3] + HT) / KACHEL)), floor((h[4] + HT) / KACHEL) do
		for ix = max(0, floor((h[1] + HB) / KACHEL)), min(KNX - 1, floor((h[2] + HB) / KACHEL)) do
			local k = iz * KNX + ix
			local q = l[k]
			if q then table.insert(q, h) else l[k] = { h } end
		end
	end
end
-- Felder, deren Mitte echt innerhalb dieses Kastens liegt
local function felder(h: Hindernis, tun: (number) -> ())
	local a0, a1 = max(0, floor((h[1] + HB) / ZELLE - 0.5) + 1), min(NX - 1, ceil((h[2] + HB) / ZELLE - 0.5) - 1)
	local ab, zahl, start = if h[5] == 2 then TZ0 else 0, if h[5] == 2 then TN else NZ, if h[5] == 2 then N1 else 0
	local b0, b1 = max(ab, floor((h[3] + HT) / ZELLE - 0.5) + 1), min(ab + zahl - 1, ceil((h[4] + HT) / ZELLE - 0.5) - 1)
	for iz = b0, b1 do
		for ix = a0, a1 do tun(start + (iz - ab) * NX + ix) end
	end
end
local function hindernis(x0: number, x1: number, z0: number, z1: number, lage: number): Hindernis
	local h: Hindernis = { x0, x1, z0, z1, lage, 0 }
	eintragen(h)
	felder(h, function(c: number)
		buffer.writeu8(zu, c, min(255, buffer.readu8(zu, c) + 1))
		if c < N1 then zuListe[c + 1] = true end
	end)
	return h
end
local function sperrband(x0: number, x1: number, z0: number, z1: number, lage: number) hindernis(x0 - RAND, x1 + RAND, z0 - RAND, z1 + RAND, lage) end

local function mitte(c: number): Vector3 -- c ab 0
	local lage = if c >= N1 then 2 else 1
	local k = if lage == 2 then c - N1 + TZ0 * NX else c
	local x, z = (k % NX + 0.5) * ZELLE - HB, (floor(k / NX) + 0.5) * ZELLE - HT
	return Vector3.new(x, hoehe(x, z, lage), z)
end
W.mitte = mitte
local function nummer(p: Vector3, lage: number): number
	local ix = clamp(floor((p.X + HB) / ZELLE), 0, NX - 1)
	if lage == 2 then return N1 + clamp(floor((p.Z + HT) / ZELLE) - TZ0, 0, TN - 1) * NX + ix end
	return clamp(floor((p.Z + HT) / ZELLE), 0, NZ - 1) * NX + ix
end
-- nächstes freies Feld im Umkreis – möglichst eines, das ungefähr auf derselben Höhe liegt (wer oben am Grabenrand steht, gehört nicht in den Graben)
local function feldNr(p: Vector3, ringe: number?): number?
	local lage = lageVon(p)
	local c0 = nummer(p, lage)
	local y = max(p.Y - 3.4, hoehe(p.X, p.Z, lage)) -- (3,4: Mitte einer stehenden Figur, mit Luft)
	if buffer.readu8(zu, c0) == 0 then return c0 end
	local start, reihen = if lage == 2 then N1 else 0, if lage == 2 then TN else NZ
	local ix, iz = (c0 - start) % NX, floor((c0 - start) / NX)
	local best, bd = nil, huge
	for r = 1, ringe or 7 do
		if best and bd <= (r - 1) * (r - 1) then break end
		for dz = -r, r do
			local b = iz + dz
			if b < 0 or b >= reihen then continue end
			for dx = -r, r, if abs(dz) == r then 1 else 2 * r do
				local a = ix + dx
				if a < 0 or a >= NX then continue end
				local c = start + b * NX + a
				if buffer.readu8(zu, c) ~= 0 then continue end
				local x, z = (a + 0.5) * ZELLE - HB, (b + (if lage == 2 then TZ0 else 0) + 0.5) * ZELLE - HT
				local d = dx * dx + dz * dz + abs(hoehe(x, z, lage) - y) * 12
				if d < bd then best, bd = c, d end
			end
		end
	end
	return best
end

-- ---------- Gerade Linie ----------
local function trifft(h: Hindernis, ax: number, az: number, bx: number, bz: number, s: number): boolean
	local h1, h2, h3, h4 = h[1] + s, h[2] - s, h[3] + s, h[4] - s
	if (ax <= h1 and bx <= h1) or (ax >= h2 and bx >= h2) or (az <= h3 and bz <= h3) or (az >= h4 and bz >= h4) then return false end
	if s > 0 and ax > h1 and ax < h2 and az > h3 and az < h4 then
		-- er steht schon näher daran: frei, solange er nicht noch näher kommt (wie in Karten.geradeFrei)
		local x1, x2, z1, z2 = h[1] + RAND, h[2] - RAND, h[3] + RAND, h[4] - RAND
		local nah = max(x1 - ax, ax - x2, z1 - az, az - z2, 0) - 0.02
		if nah > 0 then h1, h2, h3, h4 = x1 - nah, x2 + nah, z1 - nah, z2 + nah end
	end
	local dx, dz = bx - ax, bz - az
	local t0, t1 = 0, 1
	if abs(dx) < 1e-9 then
		if ax <= h1 or ax >= h2 then return false end
	else
		local ta, tb = (h1 - ax) / dx, (h2 - ax) / dx
		if ta > tb then ta, tb = tb, ta end
		t0, t1 = max(t0, ta), min(t1, tb)
	end
	if abs(dz) < 1e-9 then
		if az <= h3 or az >= h4 then return false end
	else
		local ta, tb = (h3 - az) / dz, (h4 - az) / dz
		if ta > tb then ta, tb = tb, ta end
		t0, t1 = max(t0, ta), min(t1, tb)
	end
	return t1 - t0 > 1e-6
end
local stempel = 0
local function linie(ax: number, az: number, bx: number, bz: number, lage: number, s: number): boolean
	local gx, gz = HB - RAND + s, HT - RAND + s
	if abs(bx) > gx or abs(bz) > gz then return false end
	stempel += 1
	local l = kacheln[lage]
	-- Kachel für Kachel an der Linie entlang
	local x, z = (ax + HB) / KACHEL, (az + HT) / KACHEL
	local ix, iz = floor(x), floor(z)
	local ex, ez = floor((bx + HB) / KACHEL), floor((bz + HT) / KACHEL)
	local dx, dz = (bx - ax) / KACHEL, (bz - az) / KACHEL
	local sx, sz = if dx > 0 then 1 else -1, if dz > 0 then 1 else -1
	local tx, tz = if dx ~= 0 then ((if dx > 0 then ix + 1 else ix) - x) / dx else huge, if dz ~= 0 then ((if dz > 0 then iz + 1 else iz) - z) / dz else huge
	local wx, wz = if dx ~= 0 then sx / dx else huge, if dz ~= 0 then sz / dz else huge
	for _ = 0, abs(ex - ix) + abs(ez - iz) + 1 do
		local q = l[iz * KNX + ix]
		if q then
			for _, h in q do
				if h[6] ~= stempel then
					h[6] = stempel
					if trifft(h, ax, az, bx, bz, s) then return false end
				end
			end
		end
		if ix == ex and iz == ez then break end
		if tx < tz then
			ix += sx
			tx += wx
		else
			iz += sz
			tz += wz
		end
	end
	return true
end
function W.geradeFrei(a: Vector3, b: Vector3, schrumpf: number?): boolean
	local s = schrumpf or 0
	local la, lb = lageVon(a), lageVon(b)
	if la == lb then return linie(a.X, a.Z, b.X, b.Z, la, s) end
	for _, t in F.TORE do
		local p, q = if t.quer then a.X else a.Z, if t.quer then b.X else b.Z
		if (p - t.wo) * (q - t.wo) >= 0 then continue end
		local k = (t.wo - p) / (q - p)
		local m = if t.quer then a.Z + (b.Z - a.Z) * k else a.X + (b.X - a.X) * k
		if m < t.a + RAND - s or m > t.b - RAND + s then continue end
		local x, z = if t.quer then t.wo else m, if t.quer then m else t.wo
		if linie(a.X, a.Z, x, z, la, s) and linie(x, z, b.X, b.Z, lb, s) then return true end
	end
	return false
end

-- ---------- Abstandsfelder ----------
type Feld = { d: buffer, s: buffer, kopf: number, ende: number, zeit: number, ziel: number, bis: number }
local vorrat: { [number]: Feld } = {}
local alte: { { buffer } } = {} -- Puffer zum Wiederverwenden
local offen: { Feld } = {}
local uebrig, taktZeit = 0, -1e9
local haupt: buffer? = nil
local hauptAlt: buffer? = nil
local hauptLauf: thread? = nil
local function getaktet(): boolean return os.clock() - taktZeit < 0.5 end
local function leeren()
	for _, f in vorrat do if #alte < 12 then table.insert(alte, { f.d, f.s }) end end
	vorrat = {}
	table.clear(offen)
end
local VOLL = 65535
-- Vom Ziel aus Ring um Ring weiter, bis Feld c erreicht ist (ohne c: alles). hoechstens: so viele Felder in diesem Aufruf
local function feldBis(f: Feld, c: number?, hoechstens: number?)
	local d, s, kopf, ende = f.d, f.s, f.kopf, f.ende
	local schluss = if hoechstens then kopf + hoechstens else huge
	while kopf < ende and kopf < schluss and not (c and buffer.readu16(d, c * 2) ~= VOLL) do
		local h = buffer.readu32(s, kopf * 4)
		kopf += 1
		local dc = buffer.readu16(d, h * 2) + 1
		local ix = h % NX
		if ix > 0 and buffer.readu16(d, h * 2 - 2) == VOLL and buffer.readu8(zu, h - 1) == 0 then
			buffer.writeu16(d, h * 2 - 2, dc)
			buffer.writeu32(s, ende * 4, h - 1)
			ende += 1
		end
		if ix < NX - 1 and buffer.readu16(d, h * 2 + 2) == VOLL and buffer.readu8(zu, h + 1) == 0 then
			buffer.writeu16(d, h * 2 + 2, dc)
			buffer.writeu32(s, ende * 4, h + 1)
			ende += 1
		end
		-- (die erste und die letzte Reihe jeder Lage sind immer gesperrt: Von einer Lage in die andere läuft hier nichts)
		if h >= NX and buffer.readu16(d, (h - NX) * 2) == VOLL and buffer.readu8(zu, h - NX) == 0 then
			buffer.writeu16(d, (h - NX) * 2, dc)
			buffer.writeu32(s, ende * 4, h - NX)
			ende += 1
		end
		if h < N - NX and buffer.readu16(d, (h + NX) * 2) == VOLL and buffer.readu8(zu, h + NX) == 0 then
			buffer.writeu16(d, (h + NX) * 2, dc)
			buffer.writeu32(s, ende * 4, h + NX)
			ende += 1
		end
		local q = quer[h]
		if q and buffer.readu16(d, q * 2) == VOLL and buffer.readu8(zu, q) == 0 then
			buffer.writeu16(d, q * 2, dc)
			buffer.writeu32(s, ende * 4, q)
			ende += 1
		end
	end
	W.gerechnet += kopf - f.kopf
	uebrig -= kopf - f.kopf
	f.kopf, f.ende = kopf, ende
end
local function neuesFeld(start: number): Feld
	local p = table.remove(alte)
	local d = if p then p[1] else buffer.create(N * 2)
	buffer.fill(d, 0, 255)
	local s = if p then p[2] else buffer.create(N * 4)
	buffer.writeu16(d, start * 2, 0)
	buffer.writeu32(s, 0, start)
	return { d = d, s = s, kopf = 0, ende = 1, zeit = os.clock(), ziel = start, bis = start }
end
W.VORRAT = 24
function W.feld(ziel: Vector3, von: Vector3?): Feld?
	local start = feldNr(ziel)
	if not start then return nil end
	local jetzt = os.clock()
	local alt = vorrat[start]
	if alt and jetzt - alt.zeit < 30 then
		if not von then feldBis(alt) end
		return alt
	end
	-- Hat sich das Ziel nur ein, zwei Felder bewegt, reicht das Feld vom Nachbarn noch ein Weilchen
	local sx = start % NX
	for dz = -2, 2 do
		for dx = -2, 2 do
			if sx + dx >= 0 and sx + dx < NX then
				local nb = vorrat[start + dz * NX + dx]
				if nb and jetzt - nb.zeit < 1.5 then
					if not von then feldBis(nb) end
					return nb
				end
			end
		end
	end
	local zahl = 0
	for _ in vorrat do zahl += 1 end
	if zahl >= W.VORRAT then
		-- das älteste geht
		local weg, wz = nil, huge
		for k, f in vorrat do if f.zeit < wz then weg, wz = k, f.zeit end end
		if weg then
			local f = vorrat[weg]
			vorrat[weg] = nil
			local i = table.find(offen, f)
			if i then table.remove(offen, i) end
			-- (seine Puffer nimmt niemand wieder: Ein Läufer könnte das Feld noch in der Hand halten)
		end
	end
	local f = neuesFeld(start)
	if not von then feldBis(f) end
	vorrat[start] = f
	return f
end
function W.wegpunkt(f: Feld?, von: Vector3, halb: number?, geduldig: boolean?): (Vector3?, number)
	if not f then return nil, 0 end
	local c = feldNr(von)
	if not c then return nil, 0 end
	local d = f.d
	if buffer.readu16(d, c * 2) == VOLL then
		local warten = geduldig and getaktet()
		feldBis(f, c, if warten then max(0, uebrig) else nil)
		if buffer.readu16(d, c * 2) == VOLL then
			if warten and f.kopf < f.ende then
				f.bis = c
				if vorrat[f.ziel] == f and not table.find(offen, f) then table.insert(offen, f) end
				return nil, -1
			end
			return nil, 0
		end
	end
	local laenge = buffer.readu16(d, c * 2) * ZELLE
	local best: Vector3? = if buffer.readu8(zu, nummer(von, lageVon(von))) ~= 0 then mitte(c) else nil
	-- (Steht er dicht an einem Hindernis, zählt weiter vorn nur, was auch vom freien Feld daneben aus frei ist: siehe Karten.wegpunkt)
	local blick = if best and Vector3.new((best :: Vector3).X - von.X, 0, (best :: Vector3).Z - von.Z).Magnitude < 2.5 then best else nil
	local koerper = RAND - clamp(halb or 1.3, 1.35, RAND)
	for _ = 1, 28 do
		local dc = buffer.readu16(d, c * 2)
		if dc == 0 then break end
		local ix = c % NX
		local nxt = c
		local q = quer[c]
		if q and buffer.readu16(d, q * 2) < dc then nxt = q
		elseif ix > 0 and buffer.readu16(d, c * 2 - 2) < dc then nxt = c - 1
		elseif ix < NX - 1 and buffer.readu16(d, c * 2 + 2) < dc then nxt = c + 1
		elseif c >= NX and buffer.readu16(d, (c - NX) * 2) < dc then nxt = c - NX
		elseif c < N - NX and buffer.readu16(d, (c + NX) * 2) < dc then nxt = c + NX end
		if nxt == c then break end
		c = nxt
		local m = mitte(c)
		local frei = if blick then W.geradeFrei(blick, m) and W.geradeFrei(von, m, koerper) else W.geradeFrei(von, m)
		if best == nil or frei then best = m else break end
	end
	return best or mitte(c), laenge
end

-- ---------- Hauptgebiet ----------
-- das größte zusammenhängende Stück: Nur dort beginnt und endet etwas
local function hauptRechnen(pause: ((number) -> ())?): buffer
	local marke = buffer.create(N * 2)
	local s = buffer.create(N * 4)
	local best, bestZahl, nr = 0, 0, 0
	for start = 0, N - 1 do
		if pause and start % 4000 == 0 then pause(500) end
		if buffer.readu8(zu, start) ~= 0 or buffer.readu16(marke, start * 2) ~= 0 then continue end
		nr += 1
		buffer.writeu16(marke, start * 2, nr)
		buffer.writeu32(s, 0, start)
		local kopf, ende = 0, 1
		local function hin(c: number)
			if buffer.readu8(zu, c) == 0 and buffer.readu16(marke, c * 2) == 0 then
				buffer.writeu16(marke, c * 2, nr)
				buffer.writeu32(s, ende * 4, c)
				ende += 1
			end
		end
		while kopf < ende do
			local c = buffer.readu32(s, kopf * 4)
			kopf += 1
			if pause and kopf % 500 == 0 then pause(500) end
			local ix = c % NX
			if ix > 0 then hin(c - 1) end
			if ix < NX - 1 then hin(c + 1) end
			if c >= NX then hin(c - NX) end
			if c < N - NX then hin(c + NX) end
			local q = quer[c]
			if q then hin(q) end
		end
		if ende > bestZahl then best, bestZahl = nr, ende end
	end
	local h = buffer.create(N)
	for c = 0, N - 1 do
		if buffer.readu16(marke, c * 2) == best then buffer.writeu8(h, c, 1) end
	end
	return h
end
local function hauptgebiet(): buffer
	if haupt then return haupt end
	if hauptAlt and getaktet() then return hauptAlt end -- das neue kommt in ein paar Takten
	local h = hauptRechnen()
	haupt, hauptAlt, hauptLauf = h, nil, nil
	return h
end
local function geaendert()
	leeren()
	hauptAlt = haupt or hauptAlt
	haupt, hauptLauf = nil, nil
end
function W.takt()
	taktZeit = os.clock()
	uebrig = W.JE_TAKT
	while uebrig > 0 and #offen > 0 do
		local f = table.remove(offen, 1) :: Feld
		feldBis(f, f.bis, uebrig)
		if buffer.readu16(f.d, f.bis * 2) == VOLL and f.kopf < f.ende then table.insert(offen, 1, f) end
	end
	if uebrig > 0 and not haupt and hauptAlt then
		local lauf = hauptLauf
		if not lauf then
			lauf = coroutine.create(function(): buffer return hauptRechnen(function(zahl: number)
				uebrig -= zahl
				W.gerechnet += zahl
				if uebrig <= 0 then coroutine.yield() end
			end) end)
			hauptLauf = lauf
		end
		local ok, h = coroutine.resume(lauf :: thread)
		if not ok then warn("[Blechduell] Hauptgebiet:", h) end
		if coroutine.status(lauf :: thread) == "dead" then
			hauptLauf, hauptAlt = nil, nil
			if ok then haupt = h :: any end
		end
	end
end
function W.erreichbar(p: Vector3): boolean
	local c = feldNr(p)
	return c ~= nil and buffer.readu8(hauptgebiet(), c) == 1
end
function W.endpunkt(p: Vector3): Vector3?
	local c = feldNr(p)
	return if c then mitte(c) else nil
end
-- Steht hier niemand im Weg? rand = Abstand zu Wänden und Grabenrändern. Ohne Höhe: unter freiem Himmel
function W.frei(x: number, z: number, rand: number, y: number?): boolean
	if abs(x) > HB - rand or abs(z) > HT - rand then return false end
	local p = Vector3.new(x, y or 0, z)
	local lage = lageVon(p)
	local r = rand - RAND
	for iz = max(0, floor((z - rand + HT) / KACHEL)), floor((z + rand + HT) / KACHEL) do
		for ix = max(0, floor((x - rand + HB) / KACHEL)), min(KNX - 1, floor((x + rand + HB) / KACHEL)) do
			for _, h in kacheln[lage][iz * KNX + ix] or {} do
				if x > h[1] - r and x < h[2] + r and z > h[3] - r and z < h[4] + r then return false end
			end
		end
	end
	return W.erreichbar(p)
end

-- ---------- Bauwerke ----------
function W.sperren(x0: number, x1: number, z0: number, z1: number): any
	local neu: { number } = {}
	local h: Hindernis = { x0 - RAND, x1 + RAND, z0 - RAND, z1 + RAND, 1, 0 }
	eintragen(h)
	felder(h, function(c: number)
		buffer.writeu8(zu, c, min(255, buffer.readu8(zu, c) + 1))
		if c < N1 then zuListe[c + 1] = true end
		table.insert(neu, c)
	end)
	geaendert()
	return { zellen = neu, h = h, netz = W.netz }
end
function W.freigeben(s: any)
	if not s or not W.an or s.netz ~= W.netz then return end
	for _, c in s.zellen do
		local n = max(0, buffer.readu8(zu, c) - 1)
		buffer.writeu8(zu, c, n)
		if n == 0 and c < N1 then zuListe[c + 1] = false end
	end
	local i = table.find(hind, s.h)
	if i then table.remove(hind, i) end
	for _, l in kacheln[1] do
		local j = table.find(l, s.h)
		if j then table.remove(l, j) end
	end
	geaendert()
end

-- ---------- Schummel-Schutz ----------
function W.imFesten(p: Vector3): boolean
	local x, y, z = p.X, p.Y, p.Z
	if abs(x) > HB + 0.5 or abs(z) > HT + 0.5 then return true end
	if y < hoehe(x, z, lageVon(p)) + 0.5 then return true end
	for _, k in fest[floor((z + HT) / KACHEL) * KNX + floor((x + HB) / KACHEL)] or {} do
		if x > k[1] + 0.5 and x < k[2] - 0.5 and z > k[3] + 0.5 and z < k[4] - 0.5 and y > k[5] + 0.3 and y < k[6] - 0.3 then return true end
	end
	return HU.darin(formen, p)
end
-- Vom Feld in den Tunnel (und zurück) kommt man nur durch eine Mündung. weit: so weit kann er seitdem gelaufen sein
function W.wechselGeht(alt: Vector3, neu: Vector3, weit: number): boolean
	if lageVon(alt) == lageVon(neu) then return true end
	for _, t in F.TORE do
		local function weg(p: Vector3): number
			local q, m = if t.quer then p.X else p.Z, if t.quer then p.Z else p.X
			local a, b = q - t.wo, max(t.a - m, m - t.b, 0)
			return math.sqrt(a * a + b * b)
		end
		if weg(alt) + weg(neu) <= weit then return true end
	end
	return false
end

-- ---------- Aufbau ----------
-- Grabenränder (F.KANTEN) und Mündungen des Tunnels
local function raender()
	for _, k in F.KANTEN do
		if k.quer then sperrband(k.wo, k.wo, k.a, k.b, 1) else sperrband(k.a, k.b, k.wo, k.wo, 1) end
	end
	for _, t in F.TORE do
		-- oben: von der Linie an ins Land hinein; unten: von der Linie an nach draußen
		for lage = 1, 2 do
			local s = if lage == 1 then t.innen else -t.innen
			local p, q = min(t.wo, t.wo + s * RAND), max(t.wo, t.wo + s * RAND)
			if t.quer then hindernis(p, q, t.a - RAND, t.b + RAND, lage) else hindernis(t.a - RAND, t.b + RAND, p, q, lage) end
		end
		for q = t.a + ZELLE / 2, t.b, ZELLE do
			local e = 0.4 * t.innen
			local o = nummer(if t.quer then Vector3.new(t.wo - e, 0, q) else Vector3.new(q, 0, t.wo - e), 1)
			local u = nummer(if t.quer then Vector3.new(t.wo + e, F.UNTEN, q) else Vector3.new(q, F.UNTEN, t.wo + e), 2)
			quer[o], quer[u] = u, o
		end
	end
end
-- Wände des Tunnels: Kanten der Rechtecke, hinter denen kein anderes liegt
local function tunnel()
	-- alles außerhalb ist zu
	for c = N1, N - 1 do
		local k = c - N1 + TZ0 * NX
		if not imTunnel((k % NX + 0.5) * ZELLE - HB, (floor(k / NX) + 0.5) * ZELLE - HT) then buffer.writeu8(zu, c, 1) end
	end
	for _, r in F.TUNNEL do
		for seite = 1, 4 do
			local q = seite <= 2
			local wo = if seite == 1 then r.x0 elseif seite == 2 then r.x1 elseif seite == 3 then r.z0 else r.z1
			local nach = if seite == 1 or seite == 3 then -0.02 else 0.02
			local a, b = if q then r.z0 else r.x0, if q then r.z1 else r.x1
			local ab: number? = nil
			for p = a, b, ZELLE do
				local m = p + ZELLE / 2
				local wand = p < b - 0.01 and not imTunnel(if q then wo + nach else m, if q then m else wo + nach)
				if wand then
					for _, t in F.TORE do
						if t.quer == q and t.wo == wo and m > t.a and m < t.b then wand = false end
					end
				end
				if wand and not ab then ab = p end
				if not wand and ab then
					if q then sperrband(wo, wo, ab, min(p, b), 2) else sperrband(ab, min(p, b), wo, wo, 2) end
					ab = nil
				end
			end
		end
	end
end
-- Etwas Festes: Hindernis für Läufer, wenn es in Körperhöhe über dem Boden steht; und immer für den Schummel-Schutz
local function kasten(x0: number, x1: number, z0: number, z1: number, y0: number, y1: number, nur: string?)
	local k = { x0, x1, z0, z1, y0, y1 }
	if nur ~= "ding" then for iz = max(0, floor((z0 + HT) / KACHEL)), floor((z1 + HT) / KACHEL) do
		for ix = max(0, floor((x0 + HB) / KACHEL)), min(KNX - 1, floor((x1 + HB) / KACHEL)) do
			local nr = iz * KNX + ix
			local l = fest[nr]
			if l then table.insert(l, k) else fest[nr] = { k } end
		end
	end end
	if nur == "fest" then return end
	local p = Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	local lage = if y1 < F.DECKE + 0.1 and imTunnel(p.X, p.Z) then 2 else 1
	local b = hoehe(p.X, p.Z, lage)
	if y0 < b + 5.2 and y1 > b + 0.6 then sperrband(x0, x1, z0, z1, lage) end
end
-- weitere: feste Kästen, die RkBau in Gräben, Tunnel und Räumen aufgestellt hat (x0, x1, z0, z1, y0, y1; siebter Eintrag „fest“: steht schon als Ding im Plan, zählt nur für den Schummel-Schutz); huellen: Körper um Zierde (Huelle.luau)
function W.beginn(parts: { { any } }, weitere: { { any } }, huellen: { any }, grundriss: { { number } })
	hind, kacheln, fest, quer, formen = {}, { {}, {} }, {}, {}, huellen
	buffer.fill(zu, 0, 0)
	zuListe = table.create(N1, false)
	leeren()
	table.clear(alte)
	haupt, hauptAlt, hauptLauf = nil, nil, nil
	-- Rand der Karte und jeder Lage
	hindernis(-HB, HB, -HT, -HT + RAND, 1)
	hindernis(-HB, HB, HT - RAND, HT, 1)
	hindernis(-HB, -HB + RAND, -HT, HT, 1)
	hindernis(HB - RAND, HB, -HT, HT, 1)
	raender()
	tunnel()
	for _, p in parts do kasten(p[1] - HB, p[1] + p[3] - HB, p[2] - HT, p[2] + p[4] - HT, p[5], p[6], p[7]) end
	for _, k in weitere do kasten(k[1], k[2], k[3], k[4], k[5], k[6], k[7]) end
	for _, r in grundriss do sperrband(r[1], r[2], r[3], r[4], 1) end
	W.netz = { nx = NX, nz = NZ, zu = zuListe, hind = hind, w = F.B, h = F.T, felder = {}, zahl = 0 }
	W.an = true
end
function W.aus()
	W.an, W.netz = false, nil
	hind, kacheln, fest, quer, formen = {}, { {}, {} }, {}, {}, {}
	leeren()
	table.clear(alte)
end
-- Weglänge von a nach b in Studs (für Prüfungen und Messungen); math.huge = kein Weg
function W.entfernung(a: Vector3, b: Vector3): number
	local c, z = feldNr(a), feldNr(b)
	if not c or not z then return huge end
	local f = neuesFeld(z)
	feldBis(f, c)
	local d = buffer.readu16(f.d, c * 2)
	table.insert(alte, { f.d, f.s })
	return if d == VOLL then huge else d * ZELLE
end
W.innen = { hind = function(): { Hindernis } return hind end, zu = function(c: number): boolean return buffer.readu8(zu, c) ~= 0 end, feldNr = feldNr, N1 = N1, N = N, haupt = hauptgebiet }

return W
