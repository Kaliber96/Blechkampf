--!strict
-- Wege für große Bosse: ein grobes Netz (Felder von 3 Studs), das nur breite Gassen kennt. Karten.luau rechnet für schmale Roboter; ein Boss mit 9 Studs Breite
-- streifte dort überall die Wände und stieße unter Türstürzen an. Kommt man nur durch eine schmale Gasse zum Ziel, gibt W.richtung nil zurück –
-- dann nimmt Bosse.luau den gewöhnlichen Weg.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Karten = require(script.Parent.Karten)
local ZmWege = require(script.Parent.ZmWege) -- Karte mit mehreren Ebenen: Steht sie, kommen alle Antworten von dort (mit Höhe des Bodens)

local W = {}
local ZELLE = 3
W.LUFT = 3.4 -- so weit bleibt die Mitte eines Bosses von allem weg, was höher als eine Stufe ist
W.HOCH = 9 -- und so hoch muss es über ihm frei sein

type Netz = { karte: any, luft: number, nx: number, nz: number, w: number, h: number, zu: { boolean }, haupt: { boolean }, zahl: number, felder: { [number]: any } }
local netze: { [number]: Netz } = {} -- je Breite eines: Der Haldentitan braucht viel mehr Platz als die anderen

local function bauen(m: any, luft: number, hoch: number): Netz
	local nx, nz = math.floor(m.w / ZELLE), math.floor(m.h / ZELLE)
	local zu: { boolean } = table.create(nx * nz, false)
	local function sperren(x0: number, x1: number, z0: number, z1: number) -- Rechteck in Kartenmaßen (linke obere Ecke = 0/0)
		local L = luft
		for iz = math.max(0, math.ceil((z0 - L) / ZELLE - 0.5)), math.min(nz - 1, math.floor((z1 + L) / ZELLE - 0.5)) do
			for ix = math.max(0, math.ceil((x0 - L) / ZELLE - 0.5)), math.min(nx - 1, math.floor((x1 + L) / ZELLE - 0.5)) do
				zu[iz * nx + ix + 1] = true
			end
		end
	end
	sperren(-1, 0, 0, m.h)
	sperren(m.w, m.w + 1, 0, m.h)
	sperren(0, m.w, -1, 0)
	sperren(0, m.w, m.h, m.h + 1)
	for _, p in m.parts do
		if p[5] < hoch and p[6] > 0.6 and p[6] - p[5] > 0.05 and p[3] > 0.05 and p[4] > 0.05 then sperren(p[1], p[1] + p[3], p[2], p[2] + p[4]) end
	end
	for _, r in m.huellen or {} do sperren(r[1] + m.w / 2, r[2] + m.w / 2, r[3] + m.h / 2, r[4] + m.h / 2) end
	-- das größte zusammenhängende Stück; einzelne freie Inseln zählen nicht
	local marke: { number } = table.create(nx * nz, 0)
	local bestNr, bestZahl, nr = 0, 0, 0
	local inseln: { [number]: boolean } = {} -- wer sehr viel Platz braucht, wandert unter der Erde von Insel zu Insel: Für ihn zählt jede, zu der man auch zu Fuß kommt
	for start = 1, nx * nz do
		if zu[start] or marke[start] ~= 0 then continue end
		nr += 1
		marke[start] = nr
		local schlange, kopf = { start }, 1
		while kopf <= #schlange do
			local c = schlange[kopf]
			kopf += 1
			local ix = (c - 1) % nx
			for i = 1, 4 do
				local d = if i == 1 then (if ix > 0 then c - 1 else 0) elseif i == 2 then (if ix < nx - 1 then c + 1 else 0) elseif i == 3 then c - nx else c + nx
				if d >= 1 and d <= nx * nz and marke[d] == 0 and not zu[d] then
					marke[d] = nr
					table.insert(schlange, d)
				end
			end
		end
		if #schlange > bestZahl then bestNr, bestZahl = nr, #schlange end
		if luft > 5 and #schlange >= 3 then
			local c = schlange[1] - 1
			inseln[nr] = Karten.erreichbar((c % nx + 0.5) * ZELLE - m.w / 2, (math.floor(c / nx) + 0.5) * ZELLE - m.h / 2)
		end
	end
	local haupt: { boolean } = table.create(nx * nz, false)
	for c = 1, nx * nz do
		haupt[c] = bestNr > 0 and (marke[c] == bestNr or inseln[marke[c]] == true)
	end
	return { karte = m, luft = luft, nx = nx, nz = nz, w = m.w, h = m.h, zu = zu, haupt = haupt, zahl = bestZahl, felder = {} }
end

local function da(luft: number?): Netz?
	local m = Karten.aktuell
	if not m or ZmWege.an then return nil end
	local l = luft or W.LUFT
	local n: Netz? = netze[l]
	if not n or n.karte ~= m then
		n = bauen(m, l, if l > 5 then 16 else W.HOCH)
		netze[l] = n :: Netz
	end
	return n
end
-- schon beim Start der Welle rechnen (ein paar Tausendstel), nicht erst mitten im Kampf
function W.vorbereiten(luft: number?) da(luft) end
function W.anteil(luft: number?): number -- so viel der Karte ist für Bosse breit genug (Prüfung)
	local n = da(luft)
	return if n then n.zahl / (n.nx * n.nz) else 0
end

local function nummer(n: Netz, x: number, z: number): number
	local ix = math.clamp(math.floor((x + n.w / 2) / ZELLE), 0, n.nx - 1)
	local iz = math.clamp(math.floor((z + n.h / 2) / ZELLE), 0, n.nz - 1)
	return iz * n.nx + ix + 1
end
local function mitte(n: Netz, c: number): Vector3
	return Vector3.new(((c - 1) % n.nx + 0.5) * ZELLE - n.w / 2, 0, (math.floor((c - 1) / n.nx) + 0.5) * ZELLE - n.h / 2)
end
-- nächstes breites Feld im Umkreis von „ringe“ Feldern
local function nahes(n: Netz, x: number, z: number, ringe: number): number?
	local c0 = nummer(n, x, z)
	if n.haupt[c0] then return c0 end
	local ix, iz = (c0 - 1) % n.nx, math.floor((c0 - 1) / n.nx)
	for r = 1, ringe do
		local best, bd = nil, math.huge
		for dz = -r, r do
			for dx = -r, r do
				if math.max(math.abs(dx), math.abs(dz)) ~= r then continue end
				local a, b = ix + dx, iz + dz
				if a < 0 or b < 0 or a >= n.nx or b >= n.nz then continue end
				local c = b * n.nx + a + 1
				if n.haupt[c] then
					local d = dx * dx + dz * dz
					if d < bd then best, bd = c, d end
				end
			end
		end
		if best then return best end
	end
	return nil
end

-- Steht ein Boss hier, ohne etwas zu berühren?
function W.frei(pos: Vector3, luft: number?): boolean
	if ZmWege.an then return ZmWege.freiHier(pos, luft or W.LUFT) end
	local n = da(luft)
	if not n or math.abs(pos.X) > n.w / 2 or math.abs(pos.Z) > n.h / 2 then return false end
	return n.haupt[nummer(n, pos.X, pos.Z)] == true
end
-- Nächste breite Stelle (Höhe 0), höchstens „weit“ Studs entfernt
-- (auf der Karte mit mehreren Ebenen: im selben Raum, in Bodenhöhe; findet sich dort nichts, in einem anderen offenen Raum in der Nähe)
function W.stelle(pos: Vector3, weit: number?, luft: number?): Vector3?
	if ZmWege.an then return ZmWege.bossStelle(pos, luft or W.LUFT, weit or 60) end
	local n = da(luft)
	if not n then return nil end
	local c = nahes(n, pos.X, pos.Z, math.ceil((weit or 60) / ZELLE))
	return if c then mitte(n, c) else nil
end

local function gerade(n: Netz, a: Vector3, b: Vector3): boolean
	local v = b - a
	local schritte = math.ceil(Vector3.new(v.X, 0, v.Z).Magnitude / 1.4)
	for i = 1, schritte do
		local p = a + v * (i / schritte)
		if not n.haupt[nummer(n, p.X, p.Z)] then return false end
	end
	return true
end
W.gerade = function(a: Vector3, b: Vector3): boolean
	if ZmWege.an then return ZmWege.bossGerade(a, b, W.LUFT) end
	local n = da()
	return n ~= nil and gerade(n, a, b)
end

-- Richtung zum Ziel durch breite Gassen; nil, wenn es keinen solchen Weg gibt. Zweiter Wert: Weglänge in Studs
function W.richtung(von: Vector3, nach: Vector3, luft: number?): (Vector3?, number)
	if ZmWege.an then return ZmWege.bossRichtung(von, nach, luft or W.LUFT) end
	local n = da(luft)
	if not n then return nil, 0 end
	local a, z = nahes(n, von.X, von.Z, 3), nahes(n, nach.X, nach.Z, if luft then 12 else 4)
	if not a or not z then return nil, 0 end
	local jetzt = os.clock()
	local f = n.felder[z]
	if not f then
		-- Abstand jedes Felds zum Ziel; hält, bis die Karte wechselt. Mehr als 40 Ziele hebt es nicht auf.
		local zahl = 0
		for _ in n.felder do zahl += 1 end
		if zahl >= 40 then n.felder = {} end
		local d: { number } = table.create(n.nx * n.nz, -1)
		d[z] = 0
		local schlange, kopf = { z }, 1
		while kopf <= #schlange do
			local c = schlange[kopf]
			kopf += 1
			local ix = (c - 1) % n.nx
			local dc = d[c] + 1
			for i = 1, 4 do
				local e = if i == 1 then (if ix > 0 then c - 1 else 0) elseif i == 2 then (if ix < n.nx - 1 then c + 1 else 0) elseif i == 3 then c - n.nx else c + n.nx
				if e >= 1 and e <= n.nx * n.nz and d[e] < 0 and n.haupt[e] then
					d[e] = dc
					table.insert(schlange, e)
				end
			end
		end
		f = { d = d, zeit = jetzt }
		n.felder[z] = f
	end
	local d: { number } = f.d
	if d[a] < 0 then return nil, 0 end
	local laenge = d[a] * ZELLE
	local flach = Vector3.new(von.X, 0, von.Z)
	if a ~= nummer(n, von.X, von.Z) then return mitte(n, a) - flach, laenge end -- steht in einer schmalen Ecke: erst heraus
	local c, best = a, nil
	for _ = 1, 14 do
		if d[c] == 0 then break end
		local ix = (c - 1) % n.nx
		local w = d[c] - 1
		if ix > 0 and d[c - 1] == w then c -= 1 elseif ix < n.nx - 1 and d[c + 1] == w then c += 1 elseif c > n.nx and d[c - n.nx] == w then c -= n.nx else c += n.nx end
		local m = mitte(n, c)
		if best and not gerade(n, flach, m) then break end
		best = m
	end
	return if best then best - flach else Vector3.new(nach.X - von.X, 0, nach.Z - von.Z), laenge
end

return W
