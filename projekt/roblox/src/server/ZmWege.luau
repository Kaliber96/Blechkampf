--!strict
-- Wege auf der Karte „Sperrwerk“ (shared/ZmKarte.luau): mehrere Ebenen, Treppen, Türen, die erst gekauft werden müssen.
-- Statt eines großen Netzes hat jede Fläche (Raum oder Treppe) ihr eigenes kleines aus Feldern von 1,5 Studs. Zwischen den Flächen liegen Durchgänge. Von jedem Durchgang
-- weiß jede Fläche, wie weit es von jedem ihrer Felder aus dorthin ist; für ein Ziel wird nur noch sein eigener Raum gerechnet und dann der Weg von Tür zu Tür gesucht.
-- So kostet ein Weg quer über drei Ebenen nicht mehr als einer im selben Raum. Karten.luau und Bossweg.luau reichen ihre Fragen hierher weiter, solange diese Karte steht.
-- Höhen: Wer „oben“ ist, sagt die Höhe seiner Mitte. Jede Antwort mit einem Ort enthält die Höhe des Bodens dort.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local ZK = require(RS.Shared.ZmKarte)

local W = {}
W.an = false -- steht die Karte gerade?
local ZELLE = 1.5
local RAND = 1.6 -- wie in Karten.luau: halbe Roboterbreite und etwas Luft
W.LAUFHOCH = 5.2 -- was tiefer hängt, steht einem Läufer im Weg

type Kasten = { number } -- x0, x1, z0, z1, y0, y1
type Flaeche = { id: string, raum: string, x0: number, x1: number, z0: number, z1: number, nx: number, nz: number, y: number, rampe: any?, hoch: number, himmel: boolean, tore: { any }, fest: { Kasten }, offen: boolean, tiefe: number }
type Tor = { id: string, a: Flaeche, b: Flaeche, quer: boolean, wo: number, mitte: number, halb: number, hoch: number, offen: boolean, pos: Vector3, nr: number }
-- ein Netz gibt es je Breite des Läufers: luft = so weit bleibt seine Mitte von allem weg, hoch = so hoch ist er
type Netz = { luft: number, hoch: number, je: { [string]: any }, ziele: { [string]: any }, zahl: number, nr: number }

local flaechen: { [string]: Flaeche } = {}
local liste: { Flaeche } = {}
local tore: { Tor } = {}
local tor: { [string]: Tor } = {}
local netze: { [number]: Netz } = {}
local kaesten: { Kasten } = {} -- alles Feste
local kacheln: { [number]: { Kasten } } = {} -- dasselbe, nach Ort sortiert (Kacheln von 12 Studs)
local wer: { [number]: { Flaeche } } = {} -- Feld der Karte → Flächen dort, die höchste zuerst
W.stand = 0 -- zählt hoch, sobald sich etwas an den Wegen ändert
W.gerechnet = 0 -- so viele Felder wurden gerechnet (für die Messung)

local BREIT, TIEF = ZK.B, ZK.T
local KNX = math.floor(BREIT / ZELLE)
local KACHEL = 12

-- ---------- Höhe und Fläche ----------
-- Höhe des Bodens dieser Fläche an der Stelle z (nur Treppen sind schräg)
local function boden(f: Flaeche, z: number): number
	local r = f.rampe
	if not r then return f.y end
	return r.unten + (r.oben - r.unten) * math.clamp((z - r.ab) * r.auf / r.lang, 0, 1)
end
local LEER: { Flaeche } = {}
local function hier(x: number, z: number): { Flaeche }
	local ix, iz = math.floor((x + BREIT / 2) / ZELLE), math.floor((z + TIEF / 2) / ZELLE)
	if ix < 0 or iz < 0 or x > BREIT / 2 or z > TIEF / 2 then return LEER end
	local k = iz * (KNX + 1) + ix
	local l = wer[k]
	if not l then
		l = {}
		local mx, mz = math.min((ix + 0.5) * ZELLE - BREIT / 2, BREIT / 2 - 0.1), math.min((iz + 0.5) * ZELLE - TIEF / 2, TIEF / 2 - 0.1)
		for _, f in liste do
			if mx > f.x0 and mx < f.x1 and mz > f.z0 and mz < f.z1 then table.insert(l, f) end
		end
		table.sort(l, function(a: Flaeche, b: Flaeche): boolean return boden(a, mz) > boden(b, mz) end)
		wer[k] = l
	end
	return l
end
-- In welcher Fläche ist dieser Punkt? Die höchste, deren Boden nicht über ihm liegt; unter allen: die tiefste. nil = neben der Karte
local function flaecheVon(pos: Vector3): Flaeche?
	local l = hier(pos.X, pos.Z)
	for _, f in l do
		if boden(f, pos.Z) <= pos.Y + 0.4 then return f end
	end
	return l[#l]
end
W.flaecheVon = flaecheVon
function W.raumVon(pos: Vector3): string?
	local f = flaecheVon(pos)
	return if f then f.raum else nil
end
function W.ebeneVon(pos: Vector3): number?
	local f = flaecheVon(pos)
	return if f then ZK.RAEUME[f.raum].ebene else nil
end
function W.bodenBei(pos: Vector3): number
	local f = flaecheVon(pos)
	return if f then boden(f, pos.Z) else 0
end
-- Fühler nach vorn: vom Läufer aus in diese Richtung, der Treppe nach oben oder unten folgend (sonst träfe er die Stufen vor ihm)
function W.entlang(von: Vector3, dir: Vector3, weit: number): Vector3
	local f = flaecheVon(von)
	local ende = von + dir * weit
	local g = flaecheVon(ende)
	if not f or not g or (not f.rampe and not g.rampe) then return dir * weit end
	return dir * weit + Vector3.new(0, math.clamp(boden(g, ende.Z) - boden(f, von.Z), -0.7 * weit, 0.7 * weit), 0)
end
function W.offen(raum: string): boolean
	local f = flaechen[raum]
	return f ~= nil and f.offen
end
-- alle offenen Räume
function W.offene(): { string }
	local l = {}
	for _, f in liste do
		if f.offen and f.id == f.raum then table.insert(l, f.id) end
	end
	return l
end
function W.istTreppe(pos: Vector3): boolean
	local f = flaecheVon(pos)
	return f ~= nil and f.rampe ~= nil
end

-- ---------- Netze ----------
local function netz(luft: number?): Netz
	local l = luft or RAND
	local n = netze[l]
	if not n then
		n = { luft = l, hoch = if l <= RAND then W.LAUFHOCH elseif l > 5 then 16 else 9, je = {}, ziele = {}, zahl = 0, nr = 0 }
		netze[l] = n
	end
	return n
end
-- Rechtecke, die einem Läufer dieses Netzes in dieser Fläche im Weg sind (schon um seine halbe Breite gewachsen)
local function hindernisse(n: Netz, f: Flaeche): { { number } }
	local h: { { number } } = {}
	local L = n.luft
	local function dazu(x0: number, x1: number, z0: number, z1: number) table.insert(h, { x0 - L, x1 + L, z0 - L, z1 + L }) end
	-- die vier Wände, mit Lücken an den offenen Durchgängen
	local D = ZK.WAND
	for seite = 1, 4 do
		local quer = seite <= 2
		local wo = if seite == 1 then f.x0 elseif seite == 2 then f.x1 elseif seite == 3 then f.z0 else f.z1
		local von, bis = if quer then f.z0 else f.x0, if quer then f.z1 else f.x1
		local luecken: { { number } } = {}
		for _, t in f.tore do
			if t.quer == quer and t.wo == wo and t.offen and t.hoch >= n.hoch then table.insert(luecken, { t.mitte - t.halb, t.mitte + t.halb }) end
		end
		table.sort(luecken, function(a: { number }, b: { number }): boolean return a[1] < b[1] end)
		table.insert(luecken, { bis + 2, bis + 2 })
		local ab = von - 2
		for _, x in luecken do
			if x[1] > ab then
				if quer then dazu(wo - D, wo + D, ab, x[1]) else dazu(ab, x[1], wo - D, wo + D) end
			end
			ab = x[2]
		end
	end
	for _, k in f.fest do
		local y = boden(f, math.clamp((k[3] + k[4]) / 2, f.z0, f.z1))
		if k[5] < y + n.hoch and k[6] > y + 0.6 then dazu(k[1], k[2], k[3], k[4]) end
	end
	return h
end
local function leer(anzahl: number): { number } return table.create(anzahl, -1) end
-- von diesen Feldern aus: wie weit ist es zu jedem anderen Feld der Fläche?
local function ausbreiten(nx: number, nz: number, zu: { boolean }, saat: { number }): { number }
	local d = leer(nx * nz)
	local s: { number } = table.create(nx * nz, 0)
	local ende = 0
	for _, c in saat do
		if not zu[c] and d[c] < 0 then
			d[c] = 0
			ende += 1
			s[ende] = c
		end
	end
	local kopf = 1
	while kopf <= ende do
		local c = s[kopf]
		kopf += 1
		local dc = d[c] + 1
		local ix = (c - 1) % nx
		if ix > 0 and d[c - 1] < 0 and not zu[c - 1] then
			d[c - 1] = dc
			ende += 1
			s[ende] = c - 1
		end
		if ix < nx - 1 and d[c + 1] < 0 and not zu[c + 1] then
			d[c + 1] = dc
			ende += 1
			s[ende] = c + 1
		end
		if c > nx and d[c - nx] < 0 and not zu[c - nx] then
			d[c - nx] = dc
			ende += 1
			s[ende] = c - nx
		end
		if c <= nx * (nz - 1) and d[c + nx] < 0 and not zu[c + nx] then
			d[c + nx] = dc
			ende += 1
			s[ende] = c + nx
		end
	end
	W.gerechnet += ende
	return d
end
-- Netz einer Fläche (wird beim ersten Gebrauch gerechnet und gilt, bis sich dort etwas ändert)
local function netzVon(n: Netz, f: Flaeche): any
	local g = n.je[f.id]
	if g then return g end
	local nx, nz = f.nx, f.nz
	local zu: { boolean } = table.create(nx * nz, false)
	local hind = hindernisse(n, f)
	for _, h in hind do
		local a0, a1 = math.max(0, math.floor((h[1] - f.x0) / ZELLE - 0.5) + 1), math.min(nx - 1, math.ceil((h[2] - f.x0) / ZELLE - 0.5) - 1)
		local b0, b1 = math.max(0, math.floor((h[3] - f.z0) / ZELLE - 0.5) + 1), math.min(nz - 1, math.ceil((h[4] - f.z0) / ZELLE - 0.5) - 1)
		for iz = b0, b1 do
			for ix = a0, a1 do zu[iz * nx + ix + 1] = true end
		end
	end
	-- Nur das größte zusammenhängende Stück zählt: In einer Nische hinter Kisten säße sonst jemand fest
	local marke: { number } = table.create(nx * nz, 0)
	local best, bestZahl, nr = 0, 0, 0
	for start = 1, nx * nz do
		if zu[start] or marke[start] ~= 0 then continue end
		nr += 1
		local zahl = 0
		for c, w in ausbreiten(nx, nz, zu, { start }) do
			if w >= 0 then
				marke[c] = nr
				zahl += 1
			end
		end
		if zahl > bestZahl then best, bestZahl = nr, zahl end
	end
	for c = 1, nx * nz do
		if not zu[c] and marke[c] ~= best then zu[c] = true end
	end
	g = { f = f, zu = zu, hind = hind, frei = bestZahl, felder = {}, tor = {} }
	n.je[f.id] = g
	return g
end
local function nummer(f: Flaeche, x: number, z: number): number
	return math.clamp(math.floor((z - f.z0) / ZELLE), 0, f.nz - 1) * f.nx + math.clamp(math.floor((x - f.x0) / ZELLE), 0, f.nx - 1) + 1
end
local function mitteVon(f: Flaeche, c: number): Vector3
	-- (das letzte Feld einer Reihe kann über den Rand hinausragen: Seine Mitte gehört trotzdem in diese Fläche)
	local z = math.min(f.z0 + (math.floor((c - 1) / f.nx) + 0.5) * ZELLE, f.z1 - 0.3)
	return Vector3.new(math.min(f.x0 + ((c - 1) % f.nx + 0.5) * ZELLE, f.x1 - 0.3), boden(f, z), z)
end
-- nächstes freies Feld im Umkreis
local function freiesFeld(g: any, x: number, z: number, ringe: number): number?
	local f: Flaeche, zu: { boolean } = g.f, g.zu
	local c0 = nummer(f, x, z)
	if not zu[c0] then return c0 end
	local ix, iz = (c0 - 1) % f.nx, math.floor((c0 - 1) / f.nx)
	for r = 1, ringe do
		local best, bd = nil, math.huge
		for dz = -r, r do
			local b = iz + dz
			if b < 0 or b >= f.nz then continue end
			local schritt = if math.abs(dz) == r then 1 else 2 * r
			for dx = -r, r, schritt do
				local a = ix + dx
				if a < 0 or a >= f.nx then continue end
				local c = b * f.nx + a + 1
				if not zu[c] then
					local vx, vz = f.x0 + (a + 0.5) * ZELLE - x, f.z0 + (b + 0.5) * ZELLE - z
					local d = vx * vx + vz * vz
					if d < bd then best, bd = c, d end
				end
			end
		end
		if best then return best end
	end
	return nil
end
-- Felder dieser Fläche, die im Durchgang liegen (das äußerste vor der Wandlinie)
local function torFelder(g: any, t: Tor): { number }
	local l = g.tor[t.nr]
	if l then return l end
	l = {}
	local f: Flaeche = g.f
	local a, b = t.mitte - t.halb, t.mitte + t.halb
	local q = a + ZELLE / 2
	while q < b do
		local x = if t.quer then (if t.wo == f.x0 then f.x0 + 0.5 else f.x1 - 0.5) else q
		local z = if t.quer then q else (if t.wo == f.z0 then f.z0 + 0.5 else f.z1 - 0.5)
		local c = nummer(f, x, z)
		if not g.zu[c] then table.insert(l, c) end
		q += ZELLE
	end
	g.tor[t.nr] = l
	return l
end
-- Wie weit ist es von jedem Feld zu diesem Durchgang?
local function zumTor(g: any, t: Tor): { number }
	local d = g.felder[t.nr]
	if not d then
		d = ausbreiten(g.f.nx, g.f.nz, g.zu, torFelder(g, t))
		g.felder[t.nr] = d
	end
	return d
end
local function passt(n: Netz, t: Tor): boolean
	return t.offen and t.hoch >= n.hoch and #torFelder(netzVon(n, t.a), t) > 0 and #torFelder(netzVon(n, t.b), t) > 0
end

-- ---------- Ziele ----------
W.VORRAT = 60 -- so viele Ziele merkt sich ein Netz
W.HALT = 0.8 -- Sekunden: So lange reicht für jemanden, der woanders ist, auch das Ziel zwei Felder daneben
-- Zu einem Ziel: wie weit ist es dorthin von jedem Feld seines Raums und von jeder Seite jedes Durchgangs?
local function zielRechnen(n: Netz, f: Flaeche, c: number): any
	local g = netzVon(n, f)
	local d = ausbreiten(f.nx, f.nz, g.zu, { c })
	-- weit[Nummer des Durchgangs * 2 + Seite]: Seite 0 = von a aus gesehen, 1 = von b
	-- durch[…]: Kosten für den, der von dieser Seite aus hindurchgeht. Je Durchgang gibt es nur eine Richtung, sonst liefe jemand im Türrahmen hin und her
	local weit: { [number]: number } = {}
	local durch: { [number]: number } = {}
	local offen: { { any } } = {}
	local function dazu(t: Tor, seite: number, w: number)
		local k = t.nr * 2 + seite
		if w < (weit[k] or math.huge) then
			weit[k] = w
			table.insert(offen, { t, seite, w })
		end
	end
	for _, t in f.tore do
		if passt(n, t) then
			local l = torFelder(g, t)
			local w = d[l[math.ceil(#l / 2)]]
			if w >= 0 then dazu(t, if t.a == f then 0 else 1, w) end
		end
	end
	while #offen > 0 do
		local bi = 1
		for i = 2, #offen do
			if offen[i][3] < offen[bi][3] then bi = i end
		end
		local x = offen[bi]
		offen[bi] = offen[#offen]
		offen[#offen] = nil
		local t: Tor, seite: number, w: number = x[1], x[2], x[3]
		if w > weit[t.nr * 2 + seite] then continue end
		-- durch den Durchgang auf die andere Seite und von dort zu allen anderen Durchgängen dieser Fläche
		local drueben: Flaeche = if seite == 0 then t.b else t.a
		if durch[t.nr * 2 + seite] then continue end -- hierher kam man eben durch diesen Durchgang
		durch[t.nr * 2 + 1 - seite] = w + 1
		dazu(t, 1 - seite, w + 1)
		local gd = netzVon(n, drueben)
		local dt = zumTor(gd, t)
		for _, u in drueben.tore do
			if u ~= t and passt(n, u) then
				local l = torFelder(gd, u)
				local e = dt[l[math.ceil(#l / 2)]]
				if e >= 0 then dazu(u, if u.a == drueben then 0 else 1, w + 1 + e) end
			end
		end
	end
	return { f = f, c = c, d = d, weit = durch, zeit = os.clock(), nr = 0 }
end
-- knapp: Der Fragende ist in einem anderen Raum, das Ziel darf ein, zwei Felder daneben liegen
local function zielVon(n: Netz, ziel: Vector3, knapp: boolean?): any
	local f = flaecheVon(ziel)
	if not f then return nil end
	local g = netzVon(n, f)
	local c = freiesFeld(g, ziel.X, ziel.Z, if n.luft > RAND then 14 else 8)
	if not c then return nil end
	local schluessel = f.id .. c
	local z = n.ziele[schluessel]
	if z then return z end
	if knapp then
		local alt = n.ziele["=" .. f.id]
		if alt and os.clock() - alt.zeit < W.HALT then
			local ax, az, bx, bz = (alt.c - 1) % f.nx, (alt.c - 1) // f.nx, (c - 1) % f.nx, (c - 1) // f.nx
			if math.abs(ax - bx) <= 6 and math.abs(az - bz) <= 6 then return alt end
		end
	end
	if n.zahl >= W.VORRAT then n.ziele, n.zahl = {}, 0 end
	z = zielRechnen(n, f, c)
	n.ziele[schluessel] = z
	n.ziele["=" .. f.id] = z
	n.zahl += 1
	return z
end

-- ---------- Gerade Linie ----------
-- Schneidet die Strecke dieses Rechteck? s: so viel schmaler darf der Läufer sein (seine Luft)
local function trifft(h: { number }, ax: number, az: number, bx: number, bz: number, s: number, L: number): boolean
	local h1, h2, h3, h4 = h[1] + s, h[2] - s, h[3] + s, h[4] - s
	if (ax <= h1 and bx <= h1) or (ax >= h2 and bx >= h2) or (az <= h3 and bz <= h3) or (az >= h4 and bz >= h4) then return false end
	if s > 0 and ax > h1 and ax < h2 and az > h3 and az < h4 then
		-- Er steht schon näher daran (die Figur darf bis 1,3 heran): frei, solange er nicht noch näher kommt (wie in Karten.geradeFrei)
		local rx1, rx2, rz1, rz2 = h[1] + L, h[2] - L, h[3] + L, h[4] - L
		local nah = math.max(rx1 - ax, ax - rx2, rz1 - az, az - rz2, 0) - 0.02
		if nah > 0 then h1, h2, h3, h4 = rx1 - nah, rx2 + nah, rz1 - nah, rz2 + nah end
	end
	local dx, dz = bx - ax, bz - az
	local t0, t1 = 0, 1
	if math.abs(dx) < 1e-9 then
		if ax <= h1 or ax >= h2 then return false end
	else
		local ta, tb = (h1 - ax) / dx, (h2 - ax) / dx
		if ta > tb then ta, tb = tb, ta end
		t0, t1 = math.max(t0, ta), math.min(t1, tb)
	end
	if math.abs(dz) < 1e-9 then
		if az <= h3 or az >= h4 then return false end
	else
		local ta, tb = (h3 - az) / dz, (h4 - az) / dz
		if ta > tb then ta, tb = tb, ta end
		t0, t1 = math.max(t0, ta), math.min(t1, tb)
	end
	return t1 - t0 > 1e-6
end
-- Von Fläche zu Fläche: In jeder zählen nur ihre eigenen Hindernisse, hinüber geht es nur durch einen offenen Durchgang
local function linieFrei(n: Netz, fa: Flaeche, a: Vector3, fb: Flaeche, b: Vector3, s: number): boolean
	local f: Flaeche = fa
	local ax, az, bx, bz = a.X, a.Z, b.X, b.Z
	for _ = 1, 12 do
		for _, h in netzVon(n, f).hind do
			if trifft(h, ax, az, bx, bz, s, n.luft) then return false end
		end
		if f == fb then return true end
		-- Wo verlässt die Linie diese Fläche?
		local dx, dz = bx - ax, bz - az
		local t, quer, wo = 1e9, true, 0
		if dx > 1e-9 then t, wo = (f.x1 - ax) / dx, f.x1 elseif dx < -1e-9 then t, wo = (f.x0 - ax) / dx, f.x0 end
		local u = if dz > 1e-9 then (f.z1 - az) / dz elseif dz < -1e-9 then (f.z0 - az) / dz else 1e9
		if u < t then t, quer, wo = u, false, if dz > 0 then f.z1 else f.z0 end
		if t > 1 then return false end -- Ende in dieser Fläche, das Ziel aber in einer anderen (darüber oder darunter)
		local q = if quer then az + dz * t else ax + dx * t
		local weiter: Flaeche? = nil
		for _, x in f.tore do
			if x.offen and x.quer == quer and x.wo == wo and math.abs(q - x.mitte) < x.halb then
				weiter = if x.a == f then x.b else x.a
				break
			end
		end
		if not weiter then return false end
		f = weiter :: Flaeche
	end
	return false
end
-- wie Karten.geradeFrei, für alle Ebenen: frei nur, wenn man auch wirklich dorthin läuft
function W.geradeFrei(a: Vector3, b: Vector3, schrumpf: number?): boolean
	local fa, fb = flaecheVon(a), flaecheVon(b)
	if not fa or not fb then return false end
	if fa ~= fb and math.abs(fa.y - fb.y) > 1 and not fa.rampe and not fb.rampe then return false end
	return linieFrei(netz(), fa, a, fb, b, schrumpf or 0)
end

-- ---------- Der Weg ----------
-- Nächster Punkt auf dem Weg (so weit voraus, wie die gerade Linie frei ist) und die Weglänge in Studs. nil = kein Weg
W.VORAUS = 26
local function wegIm(n: Netz, von: Vector3, ziel: Vector3, halb: number?): (Vector3?, number)
	local f0 = flaecheVon(von)
	if not f0 then return nil, 0 end
	local g = netzVon(n, f0)
	local c = freiesFeld(g, von.X, von.Z, if n.luft > RAND then 10 else 6)
	if not c then return nil, 0 end
	local z = zielVon(n, ziel, flaecheVon(ziel) ~= f0)
	if not z then return nil, 0 end
	local f: Flaeche = f0
	local ziel0: Flaeche = z.f
	-- der beste Durchgang von einem Feld aus
	local function naechstesTor(fl: Flaeche, gg: any, feld: number): (Tor?, number)
		local best: Tor?, bw = nil, math.huge
		for _, t in fl.tore do
			local w = z.weit[t.nr * 2 + (if t.a == fl then 0 else 1)]
			if w and w < bw and passt(n, t) then
				local e = zumTor(gg, t)[feld]
				if e >= 0 and e + w < bw then best, bw = t, e + w end
			end
		end
		return best, bw
	end
	local d: { number }
	local t: Tor? = nil
	local laenge
	if f == ziel0 then
		d = z.d
		laenge = d[c]
		if laenge < 0 then return nil, 0 end
	else
		t, laenge = naechstesTor(f, g, c)
		if not t then return nil, 0 end
		d = zumTor(g, t)
	end
	local start = c
	local best: Vector3? = nil
	local blick: Vector3? = nil
	if g.zu[nummer(f, von.X, von.Z)] then
		-- steht dicht an einem Hindernis: erst heraus; weiter vorn zählt nur, was auch vom freien Feld aus frei ist (siehe Karten.wegpunkt)
		best = mitteVon(f, c)
		if Vector3.new((best :: Vector3).X - von.X, 0, (best :: Vector3).Z - von.Z).Magnitude < 2.5 then blick = best end
	end
	local koerper = n.luft - math.clamp(halb or 1.3, 1.35, RAND)
	if n.luft > RAND then koerper = 0.6 end
	for schritt = 1, W.VORAUS do
		local dc = d[c]
		if dc == 0 then
			if not t then break end
			-- durch den Durchgang in die nächste Fläche
			local fl: Flaeche = if t.a == f then t.b else t.a
			local m = mitteVon(f, c)
			local gg = netzVon(n, fl)
			local x = if t.quer then (if t.wo == fl.x0 then fl.x0 + 0.5 else fl.x1 - 0.5) else m.X
			local zz = if t.quer then m.Z else (if t.wo == fl.z0 then fl.z0 + 0.5 else fl.z1 - 0.5)
			local e = freiesFeld(gg, x, zz, 3)
			if not e then break end
			f, g, c = fl, gg, e
			if f == ziel0 then
				t, d = nil, z.d
			else
				t = naechstesTor(f, g, c)
				if not t then break end
				d = zumTor(g, t :: Tor)
			end
			if d[c] < 0 then break end
		else
			local nx = f.nx
			local ix = (c - 1) % nx
			local w = dc - 1
			-- in Laufrichtung zuerst geradeaus weiter: Das gibt längere freie Linien
			if ix > 0 and d[c - 1] == w then c -= 1
			elseif ix < nx - 1 and d[c + 1] == w then c += 1
			elseif c > nx and d[c - nx] == w then c -= nx
			elseif c <= nx * (f.nz - 1) and d[c + nx] == w then c += nx
			else break end
		end
		if schritt % 2 == 1 and best and d[c] ~= 0 then continue end -- jedes zweite Feld reicht
		local m = mitteVon(f, c)
		local frei = if blick then linieFrei(n, f0, blick, f, m, 0) and linieFrei(n, f0, von, f, m, koerper) else linieFrei(n, f0, von, f, m, 0)
		if best == nil or frei then best = m else break end
	end
	return best or mitteVon(f0, start), laenge * ZELLE
end
function W.weg(von: Vector3, ziel: Vector3, halb: number?): (Vector3?, number) return wegIm(netz(), von, ziel, halb) end
-- Nur die Länge (Studs), ohne den nächsten Punkt zu suchen: Wer ist zu Fuß der Nächste? math.huge = kein Weg
function W.entfernung(von: Vector3, ziel: Vector3): number
	local n = netz()
	local f = flaecheVon(von)
	if not f then return math.huge end
	local g = netzVon(n, f)
	local c = freiesFeld(g, von.X, von.Z, 6)
	local z = if c then zielVon(n, ziel, true) else nil
	if not c or not z then return math.huge end
	local best = math.huge
	if f == z.f and z.d[c] >= 0 then best = z.d[c] end
	if f ~= z.f then
		for _, t in f.tore do
			local w = z.weit[t.nr * 2 + (if t.a == f then 0 else 1)]
			if w and w < best and passt(n, t) then
				local e = zumTor(g, t)[c]
				if e >= 0 then best = math.min(best, e + w) end
			end
		end
	end
	return best * ZELLE
end

-- ---------- Stellen ----------
-- nächste Stelle auf derselben Ebene, an der man stehen kann (am Boden); nil, wenn dort weit und breit nichts frei ist
function W.freierPlatz(pos: Vector3, luft: number?, weit: number?): Vector3?
	local f = flaecheVon(pos)
	if not f then return nil end
	local g = netzVon(netz(luft), f)
	local c = freiesFeld(g, pos.X, pos.Z, math.ceil((weit or 12) / ZELLE))
	return if c then mitteVon(f, c) else nil
end
-- Kann hier jemand stehen, der ringsum so viel Luft braucht, und ist der Raum offen?
function W.freiHier(pos: Vector3, luft: number?): boolean
	local f = flaecheVon(pos)
	return f ~= nil and f.offen and not netzVon(netz(luft), f).zu[nummer(f, pos.X, pos.Z)]
end
function W.erreichbar(pos: Vector3): boolean
	local f = flaecheVon(pos)
	return f ~= nil and f.offen and freiesFeld(netzVon(netz(), f), pos.X, pos.Z, 6) ~= nil
end
-- ein zufälliger freier Punkt in diesem Raum
function W.irgendwo(raum: string, luft: number?): Vector3?
	local f = flaechen[raum]
	if not f then return nil end
	local g = netzVon(netz(luft), f)
	for _ = 1, 40 do
		local c = math.random(1, f.nx * f.nz)
		if not g.zu[c] then return mitteVon(f, c) end
	end
	return freiesFeld(g, (f.x0 + f.x1) / 2, (f.z0 + f.z1) / 2, 20) and mitteVon(f, freiesFeld(g, (f.x0 + f.x1) / 2, (f.z0 + f.z1) / 2, 20) :: number)
end
-- freie Fläche in Studs² (für die Messung); ohne Raum: alles
function W.frei(raum: string?): number
	local s = 0
	for _, f in liste do
		if not raum or f.id == raum then s += netzVon(netz(), f).frei * ZELLE * ZELLE end
	end
	return s
end

-- ---------- Bosse ----------
-- Richtung durch breite Durchgänge; nil = zu Fuß kommt er nicht hin
function W.bossRichtung(von: Vector3, nach: Vector3, luft: number): (Vector3?, number)
	local p, l = wegIm(netz(luft), von, nach, nil)
	if not p then return nil, 0 end
	local v = Vector3.new(p.X - von.X, 0, p.Z - von.Z)
	if v.Magnitude < 0.3 then v = Vector3.new(nach.X - von.X, 0, nach.Z - von.Z) end
	return v, l
end
function W.bossGerade(a: Vector3, b: Vector3, luft: number): boolean
	local fa, fb = flaecheVon(a), flaecheVon(b)
	return fa ~= nil and fb ~= nil and linieFrei(netz(luft), fa, a, fb, b, 0)
end
-- Platz für einen Boss: im selben Raum, sonst im nächsten offenen auf derselben Ebene, höchstens „weit“ Studs entfernt
function W.bossStelle(pos: Vector3, luft: number, weit: number): Vector3?
	local f = flaecheVon(pos)
	if not f then return nil end
	if f.offen then
		local p = W.freierPlatz(pos, luft, weit)
		if p then return p end
	end
	local best: Vector3?, bw = nil, weit
	for _, g in liste do
		if not g.offen or g == f or g.rampe or math.abs(g.y - f.y) > 1 then continue end
		local x, z = math.clamp(pos.X, g.x0 + 1, g.x1 - 1), math.clamp(pos.Z, g.z0 + 1, g.z1 - 1)
		if (Vector3.new(x, 0, z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude >= bw then continue end
		local c = freiesFeld(netzVon(netz(luft), g), x, z, 16)
		if c then
			local m = mitteVon(g, c)
			local d = Vector3.new(m.X - pos.X, 0, m.Z - pos.Z).Magnitude
			if d < bw then best, bw = m, d end
		end
	end
	return best
end
-- freie Stelle dicht neben „pos“, sicher im selben Raum
function W.neben(pos: Vector3, weit: number): Vector3?
	local f = flaecheVon(pos)
	if not f then return nil end
	local x = math.clamp(pos.X + (math.random() * 2 - 1) * weit, f.x0 + 1, f.x1 - 1)
	local z = math.clamp(pos.Z + (math.random() * 2 - 1) * weit, f.z0 + 1, f.z1 - 1)
	local c = freiesFeld(netzVon(netz(), f), x, z, 8)
	return if c then mitteVon(f, c) else nil
end
-- So weit reicht derselbe ebene Boden in diese Richtung (keine Treppe, kein Rand)
function W.ebenLang(von: Vector3, dir: Vector3, weit: number): number
	local f = flaecheVon(von)
	if not f then return 0 end
	local y = boden(f, von.Z)
	local s = 0
	while s < weit do
		local p = von + dir * (s + 1.5)
		local g = flaecheVon(Vector3.new(p.X, von.Y, p.Z))
		if not g or math.abs(boden(g, p.Z) - y) > 0.5 then return s end
		s += 1.5
	end
	return weit
end

-- ---------- Schummel-Schutz ----------
-- Punkt mitten in etwas Festem, unter einem Boden, neben der Karte oder in einem Raum, den noch niemand aufgemacht hat
function W.imFesten(pos: Vector3): boolean
	local l = hier(pos.X, pos.Z)
	if #l == 0 then return true end
	local f: Flaeche? = nil
	for _, x in l do
		if boden(x, pos.Z) <= pos.Y - 0.5 then
			f = x
			break
		end
	end
	if not f then return true end
	if not f.offen then return true end
	for _, k in kacheln[math.floor((pos.Z + TIEF / 2) / KACHEL) * 100 + math.floor((pos.X + BREIT / 2) / KACHEL)] or {} do
		if pos.X > k[1] + 0.5 and pos.X < k[2] - 0.5 and pos.Z > k[3] + 0.5 and pos.Z < k[4] - 0.5 and pos.Y > k[5] + 0.3 and pos.Y < k[6] - 0.3 then return true end
	end
	return false
end
-- Ist jemand auf eine andere Ebene gekommen, ohne dass eine Treppe oder die Kante der Galerie in Reichweite war? weit: so weit kann er seitdem gelaufen sein
function W.wechselGeht(alt: Vector3, neu: Vector3, weit: number): boolean
	local a, b = flaecheVon(alt), flaecheVon(neu)
	if not a or not b or a == b or a.rampe or b.rampe or math.abs(a.y - b.y) < 6 then return true end
	-- die Galerie hängt offen über der Gießerei
	if (a.id == "galerie" and b.id == "giess") or (a.id == "giess" and b.id == "galerie" and neu.Y > alt.Y) then return a.id == "galerie" end
	for _, f in liste do
		if f.rampe then
			local dx = math.max(f.x0 - neu.X, neu.X - f.x1, 0)
			local dz = math.max(f.z0 - neu.Z, neu.Z - f.z1, 0)
			local ex, ez = math.max(f.x0 - alt.X, alt.X - f.x1, 0), math.max(f.z0 - alt.Z, alt.Z - f.z1, 0)
			if math.sqrt(dx * dx + dz * dz) + math.sqrt(ex * ex + ez * ez) <= weit then return true end
		end
	end
	return false
end

-- ---------- Aufbau ----------
local function vergessen(f: Flaeche)
	for _, n in netze do n.je[f.id] = nil end
end
local function zieleWeg()
	for _, n in netze do n.ziele, n.zahl = {}, 0 end
	W.stand += 1
end
-- Welche Flächen erreicht man vom Start aus?
local function offenRechnen()
	local schlange: { Flaeche } = {}
	for _, f in liste do
		f.offen = ZK.RAEUME[f.id] ~= nil and ZK.RAEUME[f.id].start == true
		f.tiefe = if f.offen then 0 else 99
		if f.offen then table.insert(schlange, f) end
	end
	local kopf = 1
	while kopf <= #schlange do
		local f = schlange[kopf]
		kopf += 1
		for _, t in f.tore do
			local g = if t.a == f then t.b else t.a
			if t.offen and not g.offen then
				g.offen, g.tiefe = true, f.tiefe + 1
				table.insert(schlange, g)
			end
		end
	end
end
function W.beginn()
	flaechen, liste, tore, tor, netze, kaesten, kacheln, wer = {}, {}, {}, {}, {}, {}, {}, {}
	local function dazu(id: string, r: any, raum: string, rampe: any?)
		local f: Flaeche = { id = id, raum = raum, x0 = r.x0, x1 = r.x1, z0 = r.z0, z1 = r.z1, nx = math.floor((r.x1 - r.x0) / ZELLE + 0.5), nz = math.floor((r.z1 - r.z0) / ZELLE + 0.5),
			y = if rampe then rampe.unten else r.y, rampe = rampe, hoch = r.hoch or 16, himmel = r.himmel == true, tore = {}, fest = {}, offen = false, tiefe = 99 }
		flaechen[id] = f
		table.insert(liste, f)
	end
	for id, r in ZK.RAEUME do dazu(id, r, id) end
	for id, t in ZK.TREPPEN do
		dazu(id, t, t.raum, { unten = t.unten, oben = t.oben, auf = t.auf, lang = ZK.RAMPE, ab = if t.auf > 0 then t.z0 + ZK.podest(t) else t.z1 - ZK.podest(t) })
	end
	table.sort(liste, function(a: Flaeche, b: Flaeche): boolean return a.id < b.id end)
	for _, l in { ZK.TUEREN, ZK.DURCHGAENGE } do
		for _, d in l do
			local a, b = flaechen[d.a], flaechen[d.b]
			local t: Tor = { id = d.id, a = a, b = b, quer = d.quer, wo = if d.quer then d.pos.X else d.pos.Z, mitte = if d.quer then d.pos.Z else d.pos.X, halb = d.breite / 2, hoch = d.hoch, offen = d.art == "frei", pos = d.pos, nr = #tore + 1 }
			table.insert(tore, t)
			tor[d.id] = t
			table.insert(a.tore, t)
			table.insert(b.tore, t)
		end
	end
	offenRechnen()
	W.an = true
	zieleWeg()
end
-- etwas Festes steht in der Karte (Kartenmaße, y0/y1 = Unter- und Oberkante). Gibt den Eintrag zurück, mit dem W.entfernen es wieder herausnimmt.
-- wand = true: Wände und Türen kennt die Wegsuche schon aus den Kanten der Räume; sie zählen nur für W.imFesten
-- Hindernis für die Wege; wand: auch für den Schummel-Schutz
function W.fest(x0: number, x1: number, z0: number, z1: number, y0: number, y1: number, wand: boolean?): any
	local k: Kasten = { x0, x1, z0, z1, y0, y1 }
	table.insert(kaesten, k)
	if not wand then
		for _, f in liste do
			if x1 > f.x0 - 6 and x0 < f.x1 + 6 and z1 > f.z0 - 6 and z0 < f.z1 + 6 then
				local yb = if f.rampe then math.min(f.rampe.unten, f.rampe.oben) else f.y
				local yo = if f.rampe then math.max(f.rampe.unten, f.rampe.oben) else f.y
				if y1 > yb + 0.6 and y0 < yo + 16 then
					table.insert(f.fest, k)
					vergessen(f)
				end
			end
		end
		return k
	end
	W.block(k)
	return k
end
-- Für den Schummel-Schutz (imFesten) zählt nur, was wirklich fest ist: Eine Gruppe Kisten gilt für die Wege als ein Kasten, dazwischen darf man aber stehen
function W.block(k: { number })
	local x0, x1, z0, z1 = k[1], k[2], k[3], k[4]
	for iz = math.floor((z0 + TIEF / 2) / KACHEL), math.floor((z1 + TIEF / 2) / KACHEL) do
		for ix = math.floor((x0 + BREIT / 2) / KACHEL), math.floor((x1 + BREIT / 2) / KACHEL) do
			local nr = iz * 100 + ix
			local l = kacheln[nr] or {}
			kacheln[nr] = l
			table.insert(l, k)
		end
	end
end
function W.entfernen(k: any)
	local i = table.find(kaesten, k)
	if not i then return end
	table.remove(kaesten, i)
	for _, l in kacheln do
		local j = table.find(l, k)
		if j then table.remove(l, j) end
	end
	for _, f in liste do
		local j = table.find(f.fest, k)
		if j then
			table.remove(f.fest, j)
			vergessen(f)
		end
	end
	zieleWeg()
end
-- Nach dem Aufbau: alle Netze einmal rechnen, damit im Kampf nichts stockt
function W.fertig()
	for _, f in liste do
		local g = netzVon(netz(), f)
		for _, t in f.tore do zumTor(g, t) end
	end
	zieleWeg()
end
function W.oeffnen(id: string): boolean
	local t = tor[id]
	if not t or t.offen then return false end
	t.offen = true
	vergessen(t.a)
	vergessen(t.b)
	offenRechnen()
	zieleWeg()
	return true
end
function W.istOffen(id: string): boolean return tor[id] ~= nil and tor[id].offen end
function W.aus()
	flaechen, liste, tore, tor, netze, kaesten, kacheln, wer = {}, {}, {}, {}, {}, {}, {}, {}
	W.an = false
end
-- für die Prüfungen und die Bilder
W.innen = { flaechen = function() return flaechen end, tore = function() return tore end, netz = function(f: any, luft: number?) return netzVon(netz(luft), f) end, kaesten = function() return kaesten end, boden = boden, mitte = mitteVon }

-- ---------- Einstiege ----------
-- Wo kommt der nächste Zombie herein? Nur in offenen Räumen, zu Fuß zwischen nah und weit entfernt vom nächsten Spieler, und möglichst dort, wo ihn keiner sieht.
-- sieht(ort): Schaut gerade jemand auf diese Stelle?
local zuletzt: { [any]: number } = {}
-- gross: Größe des Zombies. Der Koloss nimmt ein Loch, durch das er passt (Fenster, Schutt, Gully – keinen Schacht und keine Brüstung)
W.GULLYWEIT = 3 -- so weit neben dem Gully steht er, wenn er heraus ist (etwa)
W.BLICK = 40 -- näher als das kommt keiner herein, wo gerade jemand hinsieht; weiter weg darf man ihm dabei zusehen
function W.einstieg(orte: { Vector3 }, nah: number, weit: number, sieht: ((Vector3) -> boolean)?, gross: number?): (Vector3?, any)
	local best, bw = nil, math.huge
	local jetzt = os.clock()
	local moeglich: { { e: any, w: number, d: number } } = {}
	for _, e in ZK.EINSTIEGE do
		local f = flaechen[e.raum]
		if not f or not f.offen then continue end
		local d, luft = math.huge, math.huge
		local vor = if e.art == "gully" then W.GULLYWEIT else 0 -- aus dem Gully steigt er zur Seite des Ziels heraus: So viel näher steht er dann
		for _, o in orte do
			luft = math.min(luft, (o - e.pos).Magnitude - vor)
			if luft < nah * 0.7 then break end
			d = math.min(d, W.entfernung(o, e.pos) - vor)
		end
		if #orte == 0 then d, luft = weit, weit end
		if luft < nah * 0.7 or d == math.huge then continue end
		local w = math.max(0, nah - d) * 50 + math.max(0, d - weit) * 2 + math.random() * 30 + math.max(0, 6 - (jetzt - (zuletzt[e] or -99))) * 8
		if gross and gross > 1.2 and (e.art == "schacht" or ZK.RAEUME[e.raum].ebene == 2) then w += 400 end
		table.insert(moeglich, { e = e, w = w, d = luft })
	end
	-- Der beste, den keiner sieht (nachsehen kostet Strahlen, darum der Reihe nach und nur, bis einer passt). Sieht man alle, dann der am weitesten entfernte
	table.sort(moeglich, function(x: any, y: any): boolean return x.w < y.w end)
	for _, m in moeglich do
		if m.d > W.BLICK or not sieht or not sieht(m.e.pos) then
			best = m.e
			break
		end
		if -m.d < bw then best, bw = nil, -m.d end
	end
	if not best then
		for _, m in moeglich do if -m.d <= bw then best = m.e end end
	end
	if not best then
		-- alle zu nah oder zu Fuß nicht zu erreichen: der am weitesten entfernte in einem offenen Raum. Irgendwo mitten im Raum erscheint nie einer
		local fern = -1
		for _, e in ZK.EINSTIEGE do
			local f = flaechen[e.raum]
			if not f or not f.offen then continue end
			local d = math.huge
			for _, o in orte do d = math.min(d, (o - e.pos).Magnitude) end
			if d < 1e6 and d > fern then best, fern = e, d end
		end
	end
	if not best then return nil, nil end
	zuletzt[best] = jetzt
	return best.pos, best
end
-- Die nächsten Einstiege zu dieser Stelle, zuerst im selben Raum, sonst nebenan (der Boss ruft). fern: so weit weg von jedem dieser Orte
function W.einstiegeBei(pos: Vector3, zahl: number, orte: { Vector3 }, fern: number): { any }
	local hier2 = W.raumVon(pos)
	local l: { { e: any, w: number } } = {}
	for _, e in ZK.EINSTIEGE do
		local f = flaechen[e.raum]
		if not f or not f.offen or (e.pos - pos).Magnitude > 120 then continue end
		local w = W.entfernung(pos, e.pos)
		if w > 200 then continue end
		if e.raum ~= hier2 then w += 30 end
		for _, o in orte do if (o - e.pos).Magnitude < fern then w += 300 end end
		table.insert(l, { e = e, w = w + math.random() * 8 })
	end
	table.sort(l, function(a: any, b: any): boolean return a.w < b.w end)
	local r = {}
	for i = 1, math.min(zahl, #l) do r[i] = l[i].e end
	return r
end
-- Neben einem Gully: dort steht er, wenn er heraus ist, möglichst auf der Seite zum Ziel und nicht, wo der Deckel liegt
function W.amGully(p: Vector3, ziel: Vector3, weit: number, deckel: Vector3): Vector3
	local best, bw = p + Vector3.new(-weit, 0, 0), math.huge
	for i = 0, 15 do
		local r = Vector3.new(math.cos(i * math.pi / 8), 0, math.sin(i * math.pi / 8))
		local q = p + r * weit
		if r:Dot(deckel) > 0.5 or not W.freiHier(q) or not W.geradeFrei(p + r * 1.5, q) then continue end
		local d = (q - ziel).Magnitude
		if d < bw then best, bw = q, d end
	end
	return best
end
-- Platz für einen Boss: nur Räume, die dafür gedacht und offen sind, der nächste zu Fuß zwischen 30 und 90 Studs
function W.bossort(orte: { Vector3 }, luft: number): Vector3?
	local best, bw = nil, math.huge
	for _, id in ZK.BOSSRAEUME do
		local f = flaechen[id]
		if not f or not f.offen then continue end
		for _ = 1, 4 do
			local p = W.irgendwo(id, luft)
			if not p then break end
			local d = math.huge
			for _, o in orte do d = math.min(d, W.entfernung(o, p)) end
			if #orte == 0 then d = 60 end
			local w = math.max(0, 30 - d) * 10 + math.max(0, d - 90) + math.random() * 15
			if w < bw then best, bw = p, w end
		end
	end
	return best
end
-- Wo jemand ins Spiel kommt: am Anfang in den Start-Räumen, sonst nahe bei den anderen
function W.start(meiden: { Vector3 }?): Vector3
	local leute = meiden or {}
	local raeume: { string } = {}
	for _, f in liste do
		if f.offen and f.id == f.raum and (#leute > 0 or ZK.RAEUME[f.id].start) then table.insert(raeume, f.id) end
	end
	local best, bw = nil, math.huge
	for _ = 1, 24 do
		local p = W.irgendwo(raeume[math.random(1, #raeume)])
		if not p then continue end
		local w = math.random() * 10
		if #leute > 0 then
			local d = math.huge
			for _, o in leute do d = math.min(d, W.entfernung(p, o)) end
			w += math.max(0, 12 - d) * 20 + math.max(0, d - 45)
		end
		if w < bw then best, bw = p, w end
	end
	return (best or Vector3.new(0, 0, 0)) + Vector3.new(0, 3.2, 0)
end

return W
