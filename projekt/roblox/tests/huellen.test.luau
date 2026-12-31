-- Hüllen-Prüfungen (siehe huellen.sh) – Wunsch des Besitzers: „alles was grafisch zu sehen ist soll auch eine Hitbox haben“.
-- Baut alle 20 Karten, das Raketenfeld und die Lobby und misst mit eigenen Formeln nach (nicht mit denen aus server/Huelle.luau):
-- Geht man irgendwo durch etwas Sichtbares? Steht irgendwo etwas Unsichtbares? Kommen Bots noch überallhin? Zählen ehrliche Schüsse?
local Karten, D, RD, Kampf, Netz, Leistung = holen("server/Karten"), holen("shared/Daten"), holen("shared/RaketenDaten"), holen("server/Kampf"), holen("shared/Netz"), holen("client/Leistung")
local V = M.Vector3.new
local gut, schlecht = 0, 0
local function pruefe(name: string, ok: boolean, info: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. name .. (if info then "  (" .. info .. ")" else ""))
end
local function text(l: { string }): string
	return if #l == 0 then "keine" else #l .. ": " .. table.concat(l, ", ", 1, math.min(5, #l))
end
M.karte = function() return Karten.ordner end

-- ---------- Rechnen mit Formen ----------
local GEO = {}
do
	local abs, max, min, sqrt, ceil, sin, cos, pi = math.abs, math.max, math.min, math.sqrt, math.ceil, math.sin, math.cos, math.pi
	-- Teil in Zahlen: Mitte, Achsen r u b, halbe Maße a b c, halber Umriss ex ey ez; Art B(lock), Z(ylinder um r), K(ugel), W (Keil)
	function GEO.form(t: any): any
		local cf, g = t.CFrame, t.Size
		local r, u, l, p, s = cf.RightVector, cf.UpVector, cf.LookVector, cf.Position, t.Shape
		local art = if t.ClassName == "WedgePart" or s == M.Enum.PartType.Wedge then "W" elseif s == M.Enum.PartType.Cylinder then "Z" elseif s == M.Enum.PartType.Ball then "K" else "B"
		local f = { art = art, x = p.X, y = p.Y, z = p.Z, rx = r.X, ry = r.Y, rz = r.Z, ux = u.X, uy = u.Y, uz = u.Z, bx = -l.X, by = -l.Y, bz = -l.Z, a = g.X / 2, b = g.Y / 2, c = g.Z / 2, t = t }
		if art == "K" then
			local d = min(f.a, f.b, f.c)
			f.a, f.b, f.c, f.ex, f.ey, f.ez = d, d, d, d, d, d
		elseif art == "Z" then
			local d = min(f.b, f.c)
			f.b, f.c = d, d
			f.ex, f.ey, f.ez = abs(f.rx) * f.a + d * sqrt(max(0, 1 - f.rx ^ 2)), abs(f.ry) * f.a + d * sqrt(max(0, 1 - f.ry ^ 2)), abs(f.rz) * f.a + d * sqrt(max(0, 1 - f.rz ^ 2))
		else
			f.ex, f.ey, f.ez = abs(f.rx) * f.a + abs(f.ux) * f.b + abs(f.bx) * f.c, abs(f.ry) * f.a + abs(f.uy) * f.b + abs(f.by) * f.c, abs(f.rz) * f.a + abs(f.uz) * f.b + abs(f.bz) * f.c
		end
		return f
	end
	-- Fertige Formen (shared/Form.luau): In Studio ausgemessen, wie weit das Sichtbare in zehn Höhen von der Mitte weg reicht (mittlerer Radius, Anteil der
	-- halben Breite, von oben nach unten). Hier als Stapel aus ovalen Scheiben (Art E) nachgebaut – eigene Zahlen, nicht die aus server/Huelle.luau.
	local PROFIL = {
		["1323306"] = { 0.06, 0.12, 0.24, 0.39, 0.49, 0.57, 0.60, 0.59, 0.96, 0 }, -- Stachelgruppe (Kristall)
		["1033714"] = { 0.12, 0.21, 0.31, 0.40, 0.49, 0.58, 0.68, 0.77, 0.86, 0.95 }, -- Kegel
		["1095708"] = { 0.2, 0.42, 0.72, 0.88, 0.94, 0.97, 0.94, 0.88, 0.64, 0.3 }, -- Wolke (Krone)
		["1290033"] = { 0.31, 0.62, 0.8, 0.87, 0.9, 0.92, 0.87, 0.8, 0.67, 0.39 }, -- Fels
	}
	function GEO.formen(t: any): { any }
		local ganz = GEO.form(t)
		local netz = t:FindFirstChildOfClass("SpecialMesh")
		local profil = if netz then PROFIL[string.match(netz.MeshId or "", "%d+") or ""] else nil
		if not profil then return { ganz } end
		local l = {}
		for i, r in profil do
			if r > 0 then
				local f = table.clone(ganz)
				f.art, f.ganz = "E", ganz
				local v = ganz.b * (1 - (i - 0.5) / 5)
				f.x, f.y, f.z = ganz.x + ganz.ux * v, ganz.y + ganz.uy * v, ganz.z + ganz.uz * v
				f.a, f.b, f.c = ganz.a * r, ganz.b / 10, ganz.c * r
				f.ex, f.ey, f.ez = abs(f.rx) * f.a + abs(f.ux) * f.b + abs(f.bx) * f.c, abs(f.ry) * f.a + abs(f.uy) * f.b + abs(f.by) * f.c, abs(f.rz) * f.a + abs(f.uz) * f.b + abs(f.bz) * f.c
				table.insert(l, f)
			end
		end
		return l
	end
	-- Abstand eines Punktes zur Form (0 = darin)
	function GEO.weit(f: any, x: number, y: number, z: number): number
		local dx, dy, dz = x - f.x, y - f.y, z - f.z
		if f.art == "K" then return max(0, sqrt(dx * dx + dy * dy + dz * dz) - f.a) end
		local qx, qy, qz = dx * f.rx + dy * f.ry + dz * f.rz, dx * f.ux + dy * f.uy + dz * f.uz, dx * f.bx + dy * f.by + dz * f.bz
		if f.art == "E" then -- ovale Scheibe: Abstand zum Rand auf der Linie zur Mitte (nie zu klein)
			local k = sqrt((qx / f.a) ^ 2 + (qz / f.c) ^ 2)
			local q, v = if k > 1 then sqrt(qx * qx + qz * qz) * (1 - 1 / k) else 0, max(0, abs(qy) - f.b)
			return sqrt(q * q + v * v)
		end
		local u = max(0, abs(qx) - f.a)
		if f.art == "Z" then
			local v = max(0, sqrt(qy * qy + qz * qz) - f.b)
			return sqrt(u * u + v * v)
		end
		local v, w = max(0, abs(qy) - f.b), max(0, abs(qz) - f.c)
		if f.art == "W" and qy * f.c - qz * f.b > 0 then -- über der Schräge: nächster Punkt auf ihr
			local s = max(0, min(1, ((qy + f.b) * 2 * f.b + (qz + f.c) * 2 * f.c) / (4 * f.b * f.b + 4 * f.c * f.c)))
			v, w = qy + f.b - s * 2 * f.b, qz + f.c - s * 2 * f.c
		end
		return sqrt(u * u + v * v + w * w)
	end
	-- So weit steht ein Punkt vor einer Form, senkrecht zu ihren Flächen gemessen (0 = darin)
	function GEO.tief(f: any, x: number, y: number, z: number): number
		local dx, dy, dz = x - f.x, y - f.y, z - f.z
		if f.art == "K" then return max(0, sqrt(dx * dx + dy * dy + dz * dz) - f.a) end
		local qx, qy, qz = dx * f.rx + dy * f.ry + dz * f.rz, dx * f.ux + dy * f.uy + dz * f.uz, dx * f.bx + dy * f.by + dz * f.bz
		if f.art == "Z" then return max(0, abs(qx) - f.a, sqrt(qy * qy + qz * qz) - f.b) end
		local v = max(0, abs(qx) - f.a, abs(qy) - f.b, abs(qz) - f.c)
		return if f.art == "W" then max(v, (qy * f.c - qz * f.b) / sqrt(f.b * f.b + f.c * f.c)) else v
	end
	local function reihe(h: number, schritt: number, hoechst: number): { number }
		local n, l = max(1, min(hoechst, ceil(2 * h / schritt))), {}
		for i = 0, n do table.insert(l, -h + 2 * h * i / n) end
		return l
	end
	-- Punkte auf der Oberfläche; ruft fn(x, y, z) auf
	function GEO.punkte(f: any, schritt: number, hoechst: number, fn: (number, number, number) -> ())
		local function gib(a: number, b: number, c: number) fn(f.x + a * f.rx + b * f.ux + c * f.bx, f.y + a * f.ry + b * f.uy + c * f.by, f.z + a * f.rz + b * f.uz + c * f.bz) end
		if f.art == "K" then
			local r = f.a
			local n = max(2, min(hoechst, ceil(pi * r / schritt)))
			gib(0, r, 0)
			gib(0, -r, 0)
			for i = 1, n - 1 do
				local w = pi * i / n
				local m = max(4, min(hoechst * 2, ceil(2 * pi * r * sin(w) / schritt)))
				for j = 0, m - 1 do gib(r * sin(w) * cos(2 * pi * j / m), r * cos(w), r * sin(w) * sin(2 * pi * j / m)) end
			end
		elseif f.art == "Z" then
			local r = f.b
			local m = max(8, min(hoechst * 3, ceil(2 * pi * r / schritt)))
			local lagen, ringe = reihe(f.a, schritt, hoechst), max(1, min(hoechst, ceil(r / schritt)))
			for i, a in lagen do
				for j = 0, m - 1 do
					local cv, sv = cos(2 * pi * j / m), sin(2 * pi * j / m)
					gib(a, r * cv, r * sv)
					if i == 1 or i == #lagen then
						for k = 1, ringe - 1 do gib(a, r * k / ringe * cv, r * k / ringe * sv) end
					end
				end
				if i == 1 or i == #lagen then gib(a, 0, 0) end
			end
		elseif f.art == "E" then
			local r = max(f.a, f.c)
			local m, ringe, lagen = max(8, min(hoechst * 3, ceil(2 * pi * r / schritt))), max(1, min(hoechst, ceil(r / schritt))), reihe(f.b, schritt, hoechst)
			for i, b in lagen do
				for j = 0, m - 1 do
					local cv, sv = cos(2 * pi * j / m) * f.a, sin(2 * pi * j / m) * f.c
					gib(cv, b, sv)
					if i == 1 or i == #lagen then
						for k = 1, ringe - 1 do gib(cv * k / ringe, b, sv * k / ringe) end
					end
				end
				if i == 1 or i == #lagen then gib(0, b, 0) end
			end
		else
			local A, B, C = reihe(f.a, schritt, hoechst), reihe(f.b, schritt, hoechst), reihe(f.c, schritt, hoechst)
			local function drin(b: number, c: number): boolean return f.art ~= "W" or b * f.c - c * f.b <= 1e-6 end
			for _, a in A do
				for _, b in B do
					if drin(b, f.c) then gib(a, b, f.c) end
					if drin(b, -f.c) then gib(a, b, -f.c) end
				end
				for _, c in C do
					if drin(f.b, c) then gib(a, f.b, c) end
					if drin(-f.b, c) then gib(a, -f.b, c) end
				end
				if f.art == "W" then
					local n = max(#B, #C)
					for i = 0, n do gib(a, -f.b + 2 * f.b * i / n, -f.c + 2 * f.c * i / n) end
				end
			end
			for _, b in B do
				for _, c in C do
					if drin(b, c) then
						gib(f.a, b, c)
						gib(-f.a, b, c)
					end
				end
			end
		end
	end
	function GEO.nahe(f: any, g: any, rand: number): boolean
		return abs(f.x - g.x) <= f.ex + g.ex + rand and abs(f.y - g.y) <= f.ey + g.ey + rand and abs(f.z - g.z) <= f.ez + g.ez + rand
	end
end

-- ---------- Was darf durchlässig bleiben? ----------
local GRENZE = 0.61 -- so weit darf etwas vorstehen (0,6 und ein Hundertstel, weil an einzelnen Punkten gemessen wird)
local LICHT: { [string]: boolean } = { Lichthof = true, PortalStrahl = true, Luft = true, Horizontglut = true }
local PFLANZE: { [string]: boolean } = { Halm = true, Farnwedel = true, Stiel = true, Bluete = true, Bambusblatt = true, Topfbluete = true, Laub = true, Blatt = true, Palmwedel = true }
local FEUER: { [string]: boolean } = { Feuer = true, Opferfeuer = true, Flamme = true }
local function ausnahme(f: any, wurzel: any): string?
	local t = f.t
	if PFLANZE[t.Name] then return "Gras/Blume/Blatt" end
	if FEUER[t.Name] then return "Feuer" end
	if t.Name == "Waesche" then return "Stoff an der Leine" end -- durch die Tücher geht man hindurch (Raketenfeld)
	local p = t.Parent
	while p and p ~= wurzel do
		if p.Name == "PcStation" and f.y - f.ey >= 7.5 then return "Zier am Parcours" end -- hängt hoch; jede Trittfläche ist fest (tests/parcours.sh)
		if p:GetAttribute("Leben") or p.Name == "Leben" or p.Name == "Fern" then return "bewegt" end -- dreht sich nur beim Spieler (client/Leben.luau)
		p = p.Parent
	end
	if t.Material == M.Enum.Material.ForceField then return "Lichtbild" end
	if math.max(t.Size.X, t.Size.Y, t.Size.Z) < 0.6 then return "winzig" end
	if math.min(t.Size.X, t.Size.Y, t.Size.Z) < 0.25 and f.y - f.ey >= 7.5 then return "dünn und hoch" end
	return nil
end
type Bild = { fest: { any }, zier: { any }, sicht: { any }, huellen: { any }, teile: number }
-- Laub hat keine harte Kante: Von einer Baumkrone darf der äußere Saum (ein Viertel der halben Breite) durchlässig sein, der Kern ist fest
local function grenzeVon(f: any): number
	return if f.t.Name == "Krone" and f.ganz then math.max(GRENZE, f.ganz.a * 0.25) else GRENZE
end
local function einlesen(wurzel: any): Bild
	local b: Bild = { fest = {}, zier = {}, sicht = {}, huellen = {}, teile = 0 }
	for _, t in wurzel:GetDescendants() do
		if t:IsA("BasePart") then
			b.teile += 1
			local sichtbar = (t.Transparency or 0) < 0.6
			if t.Name ~= "Boden" and not LICHT[t.Name] then
				for _, f in GEO.formen(t) do
					if t.Name == "Huelle" then table.insert(b.huellen, f) end
					if t.CanCollide ~= false or t.CanQuery ~= false then table.insert(b.fest, f) elseif sichtbar and f.y + f.ey > GRENZE then table.insert(b.zier, f) end
					if sichtbar then table.insert(b.sicht, f) end
				end
			end
		end
	end
	return b
end
-- Wie weit ragt f in den Raum? (Höhe über dem Boden und Abstand zu allem Festen; nur Stellen, an die man herankommt)
local function ragt(f: any, fest: { any }, drin: (number, number, number) -> boolean): number
	local nah = {}
	for _, g in fest do if GEO.nahe(f, g, 5) then table.insert(nah, g) end end
	local best = 0
	GEO.punkte(f, 0.5, 14, function(x, y, z)
		if y <= best or not drin(x, y, z) then return end
		local d = y
		for _, g in nah do
			d = math.min(d, GEO.tief(g, x, y, z))
			if d <= best then return end
		end
		best = d
	end)
	return best
end

-- ---------- Wegenetz: zusammenhängende Gebiete ----------
local function flut(nx: number, nz: number, zu: { boolean }): ({ number }, number, number)
	local marke, best, bz = {}, 0, 0
	for s = 1, nx * nz do
		if not zu[s] and not marke[s] then
			local l, k = { s }, 1
			marke[s] = s
			while k <= #l do
				local c = l[k]
				k += 1
				local ix = (c - 1) % nx
				for _, n in { if ix > 0 then c - 1 else 0, if ix < nx - 1 then c + 1 else 0, c - nx, if c <= nx * (nz - 1) then c + nx else 0 } do
					if n > 0 and not zu[n] and not marke[n] then
						marke[n] = s
						table.insert(l, n)
					end
				end
			end
			if #l > bz then best, bz = s, #l end
		end
	end
	return marke, best, bz
end

-- ---------- Gassen ----------
-- Zwischen einer Hülle und ihrem Nachbarn sind weniger als 3,4 Studs frei. Schlimm nur, wenn dort vorher jemand durchkam (eine Scheibe von 3,4
-- passte auf die Linie) und jetzt auch auf der anderen Seite der Hülle keine mehr vorbeikommt. huellen, fest: { x0, x1, z0, z1 }
local GASSE = 3.4
local function gassenZu(huellen: { { number } }, fest: { { number } }, W: number, H: number): { string }
	local alle = table.clone(fest)
	for _, r in huellen do table.insert(alle, r) end
	local R = GASSE / 2
	local istHuelle: { [any]: boolean } = {}
	for _, r in huellen do istHuelle[r] = true end
	local function platz(x: number, z: number, liste: { { number } }): boolean
		if math.abs(x) > W - R + 0.01 or math.abs(z) > H - R + 0.01 then return false end
		for _, g in liste do
			local dx, dz = math.max(0, g[1] - x, x - g[2]), math.max(0, g[3] - z, z - g[4])
			if dx * dx + dz * dz < (R - 0.01) ^ 2 then return false end
		end
		return true
	end
	local function hinaus(r: { number }, x: number, z: number, dx: number, dz: number): number
		local t = 1e9
		if math.abs(dx) > 1e-9 then t = math.min(t, ((if dx > 0 then r[2] else r[1]) - x) / dx) end
		if math.abs(dz) > 1e-9 then t = math.min(t, ((if dz > 0 then r[4] else r[3]) - z) / dz) end
		return math.max(0, t)
	end
	local zu: { string } = {}
	for _, h in huellen do
		local fehlt = false
		local function linie(g: { number }, px: number, pz: number, dx: number, dz: number, luecke: number)
			if fehlt then return end
			local tief = hinaus(h, px, pz, -dx, -dz)
			local vorher = false
			for t = -tief - R, luecke, 0.1 do
				if platz(px + dx * t, pz + dz * t, fest) then
					vorher = true
					break
				end
			end
			if not vorher then return end
			local weiter = if math.abs(dx) > 0.01 and math.abs(dz) > 0.01 then 4 else 2 -- schräg kommt man langsamer von der Wand weg
			for v = 0, weiter, 0.1 do if platz(px - dx * (tief + R + v), pz - dz * (tief + R + v), alle) then return end end
			if istHuelle[g] then
				local tg = hinaus(g, px + dx * luecke, pz + dz * luecke, dx, dz)
				for v = 0, weiter, 0.1 do if platz(px + dx * (luecke + tg + R + v), pz + dz * (luecke + tg + R + v), alle) then return end end
			end
			fehlt = true
		end
		for _, g in alle do
			if g ~= h and not fehlt then
				local dx, dz = math.max(g[1] - h[2], h[1] - g[2]), math.max(g[3] - h[4], h[3] - g[4])
				if dx < GASSE and dz < GASSE and (dx > 0.02 or dz > 0.02) then
					local sx, sz = if g[1] >= h[2] then 1 else -1, if g[3] >= h[4] then 1 else -1
					local hx, hz = if sx > 0 then h[2] else h[1], if sz > 0 then h[4] else h[3]
					if dx > 0.01 and dz > 0.01 then
						local l = math.sqrt(dx * dx + dz * dz)
						if l < GASSE then linie(g, hx, hz, sx * dx / l, sz * dz / l, l) end
					else
						for q = 0, 4 do
							if dx > 0.01 then
								local u0, u1 = math.max(h[3], g[3]) + 0.001, math.min(h[4], g[4]) - 0.001
								linie(g, hx, u0 + (u1 - u0) * q / 4, sx, 0, dx)
							else
								local u0, u1 = math.max(h[1], g[1]) + 0.001, math.min(h[2], g[2]) - 0.001
								linie(g, u0 + (u1 - u0) * q / 4, hz, 0, sz, dz)
							end
						end
					end
				end
			end
		end
		if fehlt then table.insert(zu, string.format("bei %.0f/%.0f", (h[1] + h[2]) / 2, (h[3] + h[4]) / 2)) end
	end
	return zu
end

-- TEIL 1 = Karten und Raketenfeld, TEIL 2 = alles andere, 0 = beides (huellen.sh lässt beide Teile nebeneinander laufen)
-- ================= Karten und Raketenfeld =================
-- Sichtbare Teile auf „Niedrig“ vor den Hüllen (gezählt am Stand davor): mehr als ein Zehntel dürfen es dadurch nicht werden
local NIEDRIG_VORHER = { 1307, 1565, 1133, 1336, 1074, 1157, 1492, 1059, 1206, 1496, 1654, 1564, 1101, 1327, 2612, 2920, 2403, 2172, 2968, 1219, 2900 } -- (Raketenfeld: bis R-4.6 waren es 1720; die Karte ist jetzt 2,6-mal so groß. Alle Teile samt Zierde zählt tests/rkfeld.test.luau)
if TEIL ~= 2 then
	(function()
		local durch, zeilen, zuViel, form, ueber, tuer, start, netzfehler, gassen, wege, blind, viele = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
		local unwissend, dingeAlle = {}, 0
		local summe = { teile = 0, huellen = 0, aus = {} :: { [string]: number }, ueber = 0, haupt = 1e9, wege = 0, da = 0, n1 = 0, n0 = 0, blind = 0 }
		local gegenprobe = { tuer = false, gasse = false, ueber = false }
		Leistung.start()
		Leistung.setze(1)
		for nr = 1, #D.KARTEN + 1 do
			if nr <= #D.KARTEN then Karten.bauen(nr) else Karten.bauen(1, D.RAKETENKARTE) end
			local m = Karten.aktuell
			local W, H = m.w / 2, m.h / 2
			local b = einlesen(Karten.ordner)
			local ohne = {} -- feste Körper ohne die Hüllen
			for _, f in b.fest do if f.t.Name ~= "Huelle" then table.insert(ohne, f) end end
			local function drin(x: number, _y: number, z: number): boolean return math.abs(x) <= W and math.abs(z) <= H end
			-- 1. Was ist zu sehen und trotzdem durchlässig?
			local n, erstes = 0, ""
			local dinge = {} -- alles Sichtbare, das vor die Mauern ragt (mit und ohne Hülle)
			for _, f in b.zier do
				if math.abs(f.x) - f.ex < W and math.abs(f.z) - f.ez < H then
					local jetzt = ragt(f, b.fest, drin)
					local grund = ausnahme(f, Karten.ordner)
					if jetzt > grenzeVon(f) then
						if grund then
							summe.aus[grund] = (summe.aus[grund] or 0) + 1
						else
							n += 1
							if erstes == "" then erstes = string.format("%s %.0f/%.0f/%.0f, %.2f", f.t.Name, f.x, f.y, f.z, jetzt) end
						end
					end
					if not grund and f.y - f.ey < 4.5 and (jetzt > GRENZE or ragt(f, ohne, drin) > GRENZE) then table.insert(dinge, f) end
				end
			end
			if n > 0 then table.insert(durch, m.n .. " " .. n .. " (" .. erstes .. ")") end
			table.insert(zeilen, m.n .. " " .. #b.huellen)
			summe.teile += b.teile
			summe.huellen += #b.huellen
			dingeAlle += #dinge
			-- 2. Zahl und Eigenschaften der Hüllen
			-- (Auf dem Raketenfeld ist alles, woran man stößt, von sich aus fest: m.feld – dort darf keine einzige Hülle nötig sein)
			if (if m.feld then #b.huellen > 0 else #b.huellen < 80) or #b.huellen > (if m.big then 450 else 270) + 28 * #(m.innen or {}) then table.insert(zuViel, m.n .. " " .. #b.huellen) end
			for _, f in b.huellen do
				local t = f.t
				if t.Parent ~= Karten.ordner or t.Transparency ~= 1 or t.CastShadow ~= false or t.Anchored ~= true or t.CanTouch ~= false or t.CanCollide == false or t.CanQuery == false then table.insert(form, m.n) break end
			end
			-- 3. Steht eine Hülle vor dem Sichtbaren?
			local function ueberstand(h: any): number
				local nah, mx = {}, 0
				for _, g in b.sicht do if GEO.nahe(h, g, 0.6) then table.insert(nah, g) end end
				GEO.punkte(h, 0.25, 30, function(x, y, z)
					local d = math.max(0, y)
					for _, g in nah do
						d = math.min(d, GEO.weit(g, x, y, z))
						if d <= mx then return end
					end
					mx = d
				end)
				return mx
			end
			for _, h in b.huellen do
				local d = ueberstand(h)
				summe.ueber = math.max(summe.ueber, d)
				if d > 0.25 then table.insert(ueber, string.format("%s %.2f bei %.0f/%.0f/%.0f", m.n, d, h.x, h.y, h.z)) end
			end
			if nr == 1 and #b.huellen > 0 then -- Gegenprobe: dieselbe Hülle, 0,3 breiter
				local dick = table.clone(b.huellen[1])
				dick.a += 0.3
				dick.b += 0.3
				dick.c += 0.3
				dick.ex, dick.ey, dick.ez = dick.ex + 0.5, dick.ey + 0.5, dick.ez + 0.5
				gegenprobe.ueber = ueberstand(dick) > 0.25
			end
			-- 4. Türen der Hallen: im Durchgang (6 breit, 6,4 hoch) und anderthalb Studs davor und dahinter steht nichts
			local function inTueren(liste: { any }): number
				local z = 0
				for _, p in m.parts do
					if (p[7] == "hallenwand" or p[7] == "teewand") and p[5] > 5.2 and p[8] ~= "oben" then
						local x0, x1, z0, z1 = p[1] - W, p[1] + p[3] - W, p[2] - H, p[2] + p[4] - H
						if p[3] < p[4] then x0, x1 = x0 - 1.5, x1 + 1.5 else z0, z1 = z0 - 1.5, z1 + 1.5 end
						for _, h in liste do
							if h.x + h.ex > x0 + 0.05 and h.x - h.ex < x1 - 0.05 and h.z + h.ez > z0 + 0.05 and h.z - h.ez < z1 - 0.05 and h.y - h.ey < p[5] - 0.05 then z += 1 end
						end
					end
				end
				return z
			end
			if inTueren(b.huellen) > 0 then table.insert(tuer, m.n .. " " .. inTueren(b.huellen)) end
			if not gegenprobe.tuer then
				for _, p in m.parts do
					if p[7] == "hallenwand" and p[5] > 5.2 and p[8] ~= "oben" then
						gegenprobe.tuer = inTueren({ { x = p[1] + p[3] / 2 - W, y = 1, z = p[2] + p[4] / 2 - H, ex = 0.3, ey = 1, ez = 0.3 } }) > 0
						break
					end
				end
			end
			-- 5. Startpunkte: Niemand startet in oder an einem Ding (Körper 1,3 breit nach jeder Seite)
			local nahDran = 0
			for i = 1, 200 do
				local s = if i <= 80 then Karten.startpunkt(0) elseif i <= 160 then Karten.startpunkt(1) else Karten.randpunkt()
				for _, f in dinge do
					if math.abs(f.x - s.X) < f.ex + 1.35 and math.abs(f.z - s.Z) < f.ez + 1.35 and math.min(GEO.weit(f, s.X, 1, s.Z), GEO.weit(f, s.X, 2.5, s.Z), GEO.weit(f, s.X, 4, s.Z)) < 1.35 then
						nahDran += 1
						break
					end
				end
			end
			if nahDran > 0 then table.insert(start, m.n .. " " .. nahDran) end
			-- 6. Wegenetz: Es kennt jedes Ding, und das Hauptgebiet bleibt ein Stück
			local n1 = Karten.netz
			local frei = 0
			for _, f in dinge do
				-- (Kleine Reste neben einer Hülle zählen nicht: Es geht um die Mitte großer Dinge, die im Weg stehen)
				if f.y - f.ey < 2 and f.y + f.ey > 2 and math.min(f.ex, f.ez) > 0.3 and math.abs(f.x) < W - 2 and math.abs(f.z) < H - 2 then
					if Karten.frei(f.x, f.z, 0.5) then frei += 1 end
				end
			end
			if frei > 0 then table.insert(unwissend, m.n .. " " .. frei) end
			local zu0 = {}
			local ZE, R = 1.5, 1.6
			local fest: { { number } } = { { -W - 3, -W, -H, H }, { W, W + 3, -H, H }, { -W, W, -H - 3, -H }, { -W, W, H, H + 3 } }
			for iz = 0, n1.nz - 1 do
				for ix = 0, n1.nx - 1 do
					local x, z = (ix + 0.5) * ZE, (iz + 0.5) * ZE
					zu0[iz * n1.nx + ix + 1] = x < R or z < R or x > m.w - R or z > m.h - R
				end
			end
			for _, p in m.parts do
				if p[5] < 5.2 and p[6] > 0.6 and p[6] - p[5] > 0.05 and p[3] > 0.05 and p[4] > 0.05 then
					table.insert(fest, { p[1] - W, p[1] + p[3] - W, p[2] - H, p[2] + p[4] - H })
					for iz = math.max(0, math.floor((p[2] - R) / ZE - 0.5) + 1), math.min(n1.nz - 1, math.ceil((p[2] + p[4] + R) / ZE - 0.5) - 1) do
						for ix = math.max(0, math.floor((p[1] - R) / ZE - 0.5) + 1), math.min(n1.nx - 1, math.ceil((p[1] + p[3] + R) / ZE - 0.5) - 1) do zu0[iz * n1.nx + ix + 1] = true end
					end
				end
			end
			local m0, b0, z0 = flut(n1.nx, n1.nz, zu0)
			local m1, b1, z1 = flut(n1.nx, n1.nz, n1.zu)
			local neu, verloren = 0, 0
			for c = 1, n1.nx * n1.nz do
				if m0[c] == b0 then
					if n1.zu[c] then neu += 1 elseif m1[c] ~= b1 then verloren += 1 end
				end
			end
			local anteil = z1 / (z0 - neu)
			summe.haupt = math.min(summe.haupt, anteil)
			local tuerZu = 0
			for _, p in m.parts do
				if (p[7] == "hallenwand" or p[7] == "teewand") and p[5] > 5.2 and p[8] ~= "oben" then
					local c = math.floor((p[2] + p[4] / 2) / ZE) * n1.nx + math.floor((p[1] + p[3] / 2) / ZE) + 1
					if n1.zu[c] or m1[c] ~= b1 then tuerZu += 1 end
				end
			end
			if anteil < 0.97 or tuerZu > 0 or neu == 0 or neu > z0 * 0.05 then table.insert(netzfehler, string.format("%s %.1f %% Hauptgebiet, %d Türen zu, %d Felder neu gesperrt", m.n, anteil * 100, tuerZu, neu)) end
			-- 7. Gassen
			local rechtecke: { { number } } = {}
			for _, r in m.huellen or {} do table.insert(rechtecke, { r[1], r[2], r[3], r[4] }) end
			-- (Möbel in den begehbaren Häusern stehen an der Wand, dahinter geht es nirgends hin: Dass dort alles frei und erreichbar bleibt, prüft innen.test.luau)
			for i = #rechtecke, 1, -1 do
				local r = rechtecke[i]
				for _, h in m.innen or {} do
					if r[1] + W > h.x and r[2] + W < h.x + h.b and r[3] + H > h.y and r[4] + H < h.y + h.t then
						table.remove(rechtecke, i)
						break
					end
				end
			end
			local eng = gassenZu(rechtecke, fest, W, H)
			if #eng > 0 or (#rechtecke < 60 and not m.feld) then table.insert(gassen, m.n .. " " .. #eng .. " von " .. #rechtecke .. " " .. (eng[1] or "")) end
			if nr == 1 then -- Gegenprobe: eine Säule mitten in einer Hallentür (6 breit) lässt auf keiner Seite 3,4 Studs
				for _, p in m.parts do
					if p[7] == "hallenwand" and p[5] > 5.2 and p[8] ~= "oben" then
						local x, z = p[1] + p[3] / 2 - W, p[2] + p[4] / 2 - H
						gegenprobe.gasse = #gassenZu({ { x - 0.4, x + 0.4, z - 0.4, z + 0.4 } }, fest, W, H) == 1
						break
					end
				end
			end
			-- 8. Bots: von 200 zufälligen Punkten zu 5 Zielen; kein Weg führt durch etwas Sichtbares
			do
				local raster: { [number]: { any } } = {}
				for _, f in dinge do
					if f.y + f.ey > 1 and math.min(f.ex, f.ez) > 0.15 then
						for ix = math.floor((f.x - f.ex - 1) / 4), math.floor((f.x + f.ex + 1) / 4) do
							for iz = math.floor((f.z - f.ez - 1) / 4), math.floor((f.z + f.ez + 1) / 4) do
								local k = ix * 4096 + iz
								if not raster[k] then raster[k] = {} end
								table.insert(raster[k], f)
							end
						end
					end
				end
				-- Kommt die Mitte des Läufers auf dieser Strecke näher als 0,7 an etwas Sichtbares? (Körper 1,3 breit; bis 0,55 darf ein Ding aus seiner Hülle schauen)
				local function hindurch(a: any, z: any): boolean
					local dx, dz = z.X - a.X, z.Z - a.Z
					local l = math.sqrt(dx * dx + dz * dz)
					for i = 0, math.ceil(l / 0.4) do
						local t = math.min(1, i * 0.4 / math.max(l, 0.01))
						local x, y = a.X + dx * t, a.Z + dz * t
						for _, f in raster[math.floor(x / 4) * 4096 + math.floor(y / 4)] or {} do
							if math.abs(x - f.x) < f.ex + 0.7 and math.abs(y - f.z) < f.ez + 0.7 and math.min(GEO.weit(f, x, 1.2, y), GEO.weit(f, x, 2.5, y), GEO.weit(f, x, 4, y)) < 0.7 then return true end
						end
					end
					return false
				end
				local starts = {}
				while #starts < 200 do
					local x, z = (math.random() - 0.5) * (m.w - 6), (math.random() - 0.5) * (m.h - 6)
					if Karten.frei(x, z, 1.6) and Karten.erreichbar(x, z) then table.insert(starts, V(x, 3.2, z)) end
				end
				local haengt, durchDing, wo = 0, 0, ""
				for _ = 1, 5 do
					local ziel
					repeat ziel = Karten.startpunkt() until Karten.erreichbar(ziel.X, ziel.Z)
					Karten.netz.felder, Karten.netz.zahl = {}, 0 -- sonst nimmt Karten.feld für ein Ziel gleich daneben kurz das alte Feld weiter, das zwei Felder daneben endet
					local feld = Karten.feld(ziel)
					local ende = Karten.endpunkt(ziel)
					local gewesen: { [string]: boolean } = {}
					for _, s in starts do
						summe.wege += 1
						local pos, da = s, false
						local eigene: { [string]: boolean } = {}
						for _ = 1, 400 do
							if (V(pos.X, 0, pos.Z) - V(ende.X, 0, ende.Z)).Magnitude < 0.1 then
								da = true
								break
							end
							local k = string.format("%.2f/%.2f", pos.X, pos.Z)
							if gewesen[k] then -- von hier aus kam schon einer an
								da = true
								break
							end
							if eigene[k] then break end -- im Kreis
							eigene[k] = true
							local nxt = Karten.wegpunkt(feld, pos)
							if not nxt then break end
							if hindurch(pos, nxt) then
								durchDing += 1
								if wo == "" then wo = string.format(" bei %.0f/%.0f", pos.X, pos.Z) end
							end
							pos = V(nxt.X, 3.2, nxt.Z)
						end
						if da then
							summe.da += 1
							for k in eigene do gewesen[k] = true end
						else
							haengt += 1
						end
					end
				end
				if haengt > 0 or durchDing > 0 then table.insert(wege, m.n .. " " .. haengt .. " hängen, " .. durchDing .. " Strecken durch Sichtbares" .. wo) end
			end
			-- 9. „Mittel“ und „Niedrig“ (mit dem echten Leistung.luau): Wo eine Hülle steht, sieht man etwas
			local function unsichtbar(): number
				local da = {}
				for _, f in b.sicht do
					local t = f.t
					if t.Parent and t:IsDescendantOf(Karten.ordner) and (t.LocalTransparencyModifier or 0) == 0 then table.insert(da, f) end
				end
				local groesst = 0
				for _, h in b.huellen do
					local nah = {}
					for _, g in da do if GEO.nahe(h, g, 1.2) then table.insert(nah, g) end end
					GEO.punkte(h, 0.4, 20, function(x, y, z)
						local d = math.max(0, y)
						for _, g in nah do
							d = math.min(d, GEO.weit(g, x, y, z))
							if d <= groesst then return end
						end
						groesst = d
					end)
				end
				return groesst
			end
			Leistung.setze(2)
			local mittel = unsichtbar()
			Leistung.setze(3)
			for _ = 1, 40 do game:GetService("RunService").Heartbeat:Fire(1 / 60) end
			local niedrig = unsichtbar()
			local bleibt, zeichen = 0, 0
			for _, t in Karten.ordner:GetDescendants() do
				if t:IsA("BasePart") and t.Name ~= "Huelle" and t.Name ~= "Raum" and t.Name ~= "RaumHuelle" and t.Name ~= "Innen" and t.Name ~= "Innenwand" and (t.LocalTransparencyModifier or 0) == 0 then -- (die Räume zählen raum.test.luau und innen.test.luau)
					bleibt += 1
					if t:GetAttribute("Huelle") then zeichen += 1 end
				end
			end
			Leistung.setze(1)
			summe.n1 += bleibt
			summe.n0 += NIEDRIG_VORHER[nr]
			summe.blind = math.max(summe.blind, mittel, niedrig)
			if math.max(mittel, niedrig) > 0.9 or (zeichen == 0 and not m.feld) then table.insert(blind, string.format("%s %.2f/%.2f, %d Kennzeichen", m.n, mittel, niedrig, zeichen)) end
			if bleibt > NIEDRIG_VORHER[nr] * 1.1 or (zeichen == 0 and not m.feld) then table.insert(viele, m.n .. " " .. NIEDRIG_VORHER[nr] .. " → " .. bleibt) end
		end
		local aus = {}
		for a, n in summe.aus do table.insert(aus, a .. " " .. n) end
		table.sort(aus)
		pruefe("Hüllen: Auf keiner der 20 Karten und nicht auf dem Raketenfeld geht man durch etwas Sichtbares (alles, was mehr als 0,6 Studs vorsteht, ist fest)", #durch == 0 and dingeAlle > 5000,
			"durchlässig: " .. text(durch) .. "; fest gemacht: " .. dingeAlle .. " Teile in Körperhöhe; mit Grund durchlässig: " .. table.concat(aus, ", "))
		pruefe("Hüllen: je Karte höchstens 270, große höchstens 450, dazu 28 je begehbarem Haus", #zuViel == 0, "zusammen " .. summe.huellen .. " bei " .. summe.teile .. " Teilen: " .. table.concat(zeilen, ", ") .. "; daneben: " .. text(zuViel))
		pruefe("Hüllen: unsichtbar, ohne Schatten, verankert, fest für Läufer und Kugeln, direkt im Kartenmodell", #form == 0 and summe.huellen > 0, text(form))
		pruefe("Hüllen: keine steht irgendwo mehr als 0,25 Studs über das Sichtbare hinaus", #ueber == 0 and summe.huellen > 0 and gegenprobe.ueber, string.format("höchstens %.3f; zu weit: %s; eine 0,3 dickere fällt auf: %s", summe.ueber, text(ueber), tostring(gegenprobe.ueber)))
		pruefe("Hüllen: keine in einer Hallentür", #tuer == 0 and summe.huellen > 0 and gegenprobe.tuer, text(tuer) .. "; ein Pfosten in der Tür fällt auf: " .. tostring(gegenprobe.tuer))
		pruefe("Hüllen: Niemand startet in oder an einem Ding (je Karte 160 Startpunkte und 40 am Rand)", #start == 0, text(start))
		pruefe("Hüllen: Wegenetz und Startpunkte kennen jedes Ding, das im Weg steht (K.frei ist dort falsch)", #unwissend == 0, text(unwissend))
		pruefe("Hüllen: Das Hauptgebiet bleibt ein Stück (mindestens 97 %), jede Hallentür bleibt begehbar", #netzfehler == 0, string.format("kleinster Anteil %.2f %%; ", summe.haupt * 100) .. text(netzfehler))
		pruefe("Hüllen: Keine Gasse wird enger als 3,4 Studs, die vorher frei war", #gassen == 0 and gegenprobe.gasse, text(gassen) .. "; eine Säule in der Tür fällt auf: " .. tostring(gegenprobe.gasse))
		pruefe("Hüllen: Bots kommen von 200 zufälligen Punkten je Karte zu 5 Zielen, und kein Weg führt durch etwas Sichtbares", #wege == 0 and summe.da == summe.wege, summe.da .. " von " .. summe.wege .. " Wegen; " .. text(wege))
		pruefe("Hüllen: Auf „Mittel“ und „Niedrig“ ist an jeder Hülle etwas zu sehen (niemand stößt an Luft)", #blind == 0, string.format("weiteste Stelle ohne Bild %.2f Studs; ", summe.blind) .. text(blind))
		pruefe("Hüllen: „Niedrig“ behält dafür höchstens ein Zehntel mehr Teile je Karte", #viele == 0, string.format("zusammen %d → %d (%+.1f %%); ", summe.n0, summe.n1, (summe.n1 / summe.n0 - 1) * 100) .. text(viele))
	end)()
end

-- ================= Gleiche Karte, sanfter Umbau =================
if TEIL ~= 1 then
	(function()
		local function abdruck(): (string, number, number)
			local l, n, z = {}, 0, 0
			for _, t in Karten.ordner:GetDescendants() do
				if t:IsA("BasePart") and (t.Name == "Huelle" or t:GetAttribute("Huelle")) then
					local p, g = t.Position, t.Size
					table.insert(l, string.format("%s %.3f %.3f %.3f %.3f %.3f %.3f %s", t.Name, p.X, p.Y, p.Z, g.X, g.Y, g.Z, t.Color:ToHex()))
					if t.Name == "Huelle" then n += 1 else z += 1 end
				end
			end
			table.sort(l)
			return table.concat(l, "|"), n, z
		end
		local ungleich, langsam = {}, {}
		for _, nr in { 1, 11, 18 } do
			Karten.bauen(nr)
			local a, na = abdruck()
			Karten.bauen(nr % 3 + 2) -- dazwischen eine andere
			local t0 = os.clock()
			Karten.bauen(nr)
			local _ = t0
			local b, nb = abdruck()
			if a ~= b or na == 0 or na ~= nb then table.insert(ungleich, D.KARTEN[nr].n .. " " .. na .. "/" .. nb) end
			-- sanft: Die Zierde kommt in Häppchen, die Hüllen stehen sofort – und sind danach genau dieselben
			Karten.bauen(nr, nil, true)
			local sofort = 0
			for _, t in Karten.ordner:GetChildren() do if t.Name == "Huelle" then sofort += 1 end end
			local zierde = #Karten.ordner:FindFirstChild("Zierde"):GetChildren()
			M.lauf(6)
			local danach = abdruck()
			if sofort ~= na or na == 0 or zierde > 50 or danach ~= a then table.insert(langsam, string.format("%s: sofort %d von %d Hüllen, %d Zierteile", D.KARTEN[nr].n, sofort, na, zierde)) end
		end
		pruefe("Hüllen: dieselbe Karte bekommt beim nächsten Mal dieselben Hüllen und Kennzeichen", #ungleich == 0, text(ungleich))
		pruefe("Hüllen: beim sanften Umbau stehen alle sofort, noch vor der Zierde", #langsam == 0, text(langsam))
	end)()
end

-- ================= Raketenfeld: Bauplätze, Silos, Kerne =================
if TEIL ~= 1 then
	(function()
		local Raketen = holen("server/Raketen")
		Karten.bauen(1, D.RAKETENKARTE)
		local E, m = 1 / D.MASS, Karten.aktuell
		local eng, nah = {}, 1e9
		local function stelle(name: string, q: any, halb: number, luft: number)
			local x, z = (q[1] or q.x) * E - m.w / 2, (q[2] or q.y) * E - m.h / 2
			for _, r in m.huellen or {} do
				local dx, dz = math.max(0, r[1] - x - halb, x - halb - r[2]), math.max(0, r[3] - z - halb, z - halb - r[4])
				local d = math.sqrt(dx * dx + dz * dz)
				nah = math.min(nah, d)
				if d < luft then table.insert(eng, string.format("%s %.1f", name, d)) end
			end
		end
		for i = 1, 2 do
			local B = RD.BASEN[i]
			for _, q in B.slots do stelle("Bauplatz", q, 84 * E / 2, 3.4) end
			for _, q in B.sp do stelle("Start", q, 1.3, 3.4) end
			stelle("Silo", B.silo, 2.5, 3.4)
			stelle("Kern", { B.x, B.y }, RD.KERNBREITE * E / 2, 3.4)
		end
		for _, q in RD.STAENDER do stelle("Waffenständer", q, 0.8, 3.4) end
		for _, q in RD.SCHROTT do stelle("Schrott", q, 0.8, 1.6) end
		pruefe("Raketenfeld: Keine Hülle steht an Bauplätzen, Startplätzen, Silos, Kernen, Waffenständern oder Schrott", #eng == 0 and #(m.huellen or {}) == 0, string.format("nächste %.1f Studs entfernt; ", nah) .. text(eng))
		-- Die Lampe auf dem Kern gehört zum Kern: Kugeln gehen nicht hindurch, und der Treffer zählt
		Raketen.aufbauen(2, M.os.clock() + 100, 100)
		local lampen, fest = 0, 0
		for _, t in workspace:GetDescendants() do
			if t:IsA("BasePart") and t.Name == "Licht" and t.Size.Y == 3 then
				lampen += 1
				if t.CanCollide ~= false and t.CanQuery ~= false and Raketen.zielVon and Raketen.zielVon(t) ~= nil or (t.CanCollide ~= false and t.CanQuery ~= false) then fest += 1 end
			end
		end
		pruefe("Raketenfeld: Die Lampe auf jedem Kern ist fest wie der Kern", lampen == 2 and fest == 2, fest .. " von " .. lampen)
		if Raketen.abbauen then Raketen.abbauen() end
	end)()
end

-- ================= Lobby =================
if TEIL ~= 1 then
	(function()
		local Lob = holen("server/Lobby")
		Lob.sofort = true
		Lob.bauen()
		local halle = workspace:FindFirstChild("Lobby")
		local MX, MZ = Lob.MITTE.X, Lob.MITTE.Z
		-- Wohin kommt man in der Halle? In den Kreis (130), unten höchstens 16,9 hoch und nicht hinter das Glas der sechs Kojen; oben auf den Laufgang (ab 110,5 Studs
		-- von der Mitte, Boden auf 20) und die Treppen, dort höchstens 15 darüber (höchster Stand 24,3 nach tests/halle.sh, Sprung 4,9, Kopf 5)
		local KOJEN = { 112, 138, 164, 196, 222, 248 }
		local function drin(x: number, y: number, z: number): boolean
			local dx, dz = x - MX, z - MZ
			local r = math.sqrt(dx * dx + dz * dz)
			if r > 130 then return false end
			if y > 16.9 then
				local grad = math.deg(math.atan2(dx, -dz)) % 360
				return y > 19.4 and y < 35 and r > 110.5 and grad > 84.5 and grad < 275.5
			end
			for _, g in KOJEN do
				local w = math.rad(g)
				local nx, nz = math.sin(w), -math.cos(w)
				if dx * nx + dz * nz > 112.4 and math.abs(-dx * nz + dz * nx) < 12.2 then return false end
			end
			return true
		end
		local b = einlesen(halle)
		local alle = #halle:GetDescendants()
		for _, k in halle:GetChildren() do if k.Name == "PcStation" then alle -= 1 + #k:GetDescendants() end end -- der Parcours hat seine eigene Grenze (tests/parcours.sh)
		local n, erstes, aus = 0, {}, {}
		local wie: { [string]: number } = {} -- je Name eine Fundstelle
		for _, f in b.zier do
			if ragt(f, b.fest, drin) > GRENZE then
				local grund = ausnahme(f, halle)
				if grund then
					aus[grund] = (aus[grund] or 0) + 1
				else
					n += 1
					wie[f.t.Name] = (wie[f.t.Name] or 0) + 1
					if wie[f.t.Name] == 1 then table.insert(erstes, string.format("%s %.0f/%.0f/%.0f", f.t.Name, f.x - MX, f.y, f.z - MZ)) end
				end
			end
		end
		for i, s in erstes do erstes[i] = wie[string.split(s, " ")[1]] .. " " .. s end
		local gruende = {}
		for a, z in aus do table.insert(gruende, a .. " " .. z) end
		table.sort(gruende)
		pruefe("Lobby: Man geht durch nichts Sichtbares (Bänke, Statuen, Kübel, Automaten, Theken …)", n == 0 and #b.huellen > 100, n .. " durchlässige Teile " .. table.concat(erstes, ", ") .. "; " .. #b.huellen .. " Hüllen; mit Grund durchlässig: " .. table.concat(gruende, ", "))
		local ueber, wo = 0, ""
		for _, h in b.huellen do
			local nah = {}
			for _, g in b.sicht do if GEO.nahe(h, g, 0.6) then table.insert(nah, g) end end
			GEO.punkte(h, 0.25, 30, function(x, y, z)
				local d = math.max(0, y)
				for _, g in nah do
					d = math.min(d, GEO.weit(g, x, y, z))
					if d <= ueber then return end
				end
				ueber, wo = d, string.format("%.0f/%.0f/%.0f", x - MX, y, z - MZ)
			end)
		end
		pruefe("Lobby: keine Hülle steht mehr als 0,25 Studs über das Sichtbare hinaus", ueber <= 0.25 and #b.huellen > 0, string.format("höchstens %.3f bei %s", ueber, wo))
		-- Rundweg (Kreis mit Halbmesser 30 um den freien Platz bei 0/−4, zwischen Koloss und Portalen): überall 3,4 Studs breit frei. Und mitten in der Halle, wo man ankommt, steht nichts Neues
		local function ring(liste: { any }): (number, number)
			local eng, engGrad = 1e9, 0
			for g = 0, 359 do
				local x, z = MX + math.sin(math.rad(g)) * 30, MZ - 4 - math.cos(math.rad(g)) * 30
				for _, h in liste do
					if math.abs(h.x - x) < h.ex + 6 and math.abs(h.z - z) < h.ez + 6 and h.y - h.ey < 5.2 and h.y + h.ey > 0.6 then
						local d = math.min(GEO.weit(h, x, 1, z), GEO.weit(h, x, 2.5, z), GEO.weit(h, x, 4, z))
						if d < eng then eng, engGrad = d, g end
					end
				end
			end
			return eng, engGrad
		end
		local eng, grad = ring(b.huellen)
		local bank = table.clone(b.huellen[1] or b.fest[1])
		bank.x, bank.y, bank.z = MX + 30, 1, MZ - 4
		pruefe("Lobby: Der Rundweg bleibt frei (Kreis mit Halbmesser 30, nach jeder Seite mindestens 1,7 Studs)", eng >= 1.7 and #b.huellen > 0 and ring({ bank }) < 1.7, string.format("engste Stelle %.2f Studs bei %d Grad; höchstens 7.600 Dinge: %d", eng, grad, alle))
		-- „Niedrig“: Was fest ist, bleibt zu sehen
		Leistung.setze(3)
		for _ = 1, 60 do game:GetService("RunService").Heartbeat:Fire(1 / 60) end
		local blind, zeichen = 0, 0
		local da = {}
		for _, f in b.sicht do
			if f.t.Parent and f.t:IsDescendantOf(halle) and (f.t.LocalTransparencyModifier or 0) == 0 then
				table.insert(da, f)
				if f.t:GetAttribute("Huelle") then zeichen += 1 end
			end
		end
		for _, h in b.huellen do
			local nah = {}
			for _, g in da do if GEO.nahe(h, g, 1.2) then table.insert(nah, g) end end
			GEO.punkte(h, 0.4, 20, function(x, y, z)
				local d = math.max(0, y)
				for _, g in nah do
					d = math.min(d, GEO.weit(g, x, y, z))
					if d <= blind then return end
				end
				blind = d
			end)
		end
		Leistung.setze(1)
		pruefe("Lobby: Auf „Niedrig“ ist an jeder Hülle etwas zu sehen", blind <= 0.9 and zeichen > 0, string.format("weiteste Stelle ohne Bild %.2f Studs, %d gekennzeichnete Teile", blind, zeichen))
		pruefe("Lobby: höchstens 7.600 Dinge mit den Hüllen", alle <= 7600 and #b.huellen > 0, tostring(alle))
		-- Über die unsichtbare Scheibe der sechs Kojen springt niemand: höchster Stand + Sprung 3,85 + Hüfthöhe 1,0 bleibt darunter
		local scheibe, stand, worauf = 1e9, 0, "?"
		for _, t in halle:GetDescendants() do
			if t:IsA("BasePart") and t.CanCollide then
				local f = GEO.form(t)
				if t.Name == "Sperre" then
					scheibe = math.min(scheibe, f.y + f.ey) -- reicht bis unter den Laufgang
				elseif t.Name ~= "Wand" and t.Name ~= "Treppe" and f.y + f.ey < 12 and f.y + f.ey > stand then
					stand, worauf = f.y + f.ey, string.format("%s %.0f/%.0f", t.Name, f.x - MX, f.z - MZ)
				end
			end
		end
		pruefe("Lobby: Niemand springt über die Scheibe in eine Koje (dort käme er nicht mehr heraus)", stand + 4.85 < scheibe, string.format("höchster Stand %.1f auf %s, mit Sprung %.1f, Scheibe %.1f", stand, worauf, stand + 4.85, scheibe))
		Lob.abbauen()
	end)()
end

-- ================= Schüsse und Explosionen =================
if TEIL ~= 1 then
	(function()
		Kampf.start()
		local sp = M.spieler("Schuetze", 4711, true)
		local Schuss = Netz.holen("Schuss")
		local treffer = 0
		local schaden = Kampf.schaden
		Kampf.schaden = function() treffer += 1 end
		local TEMPO = 17
		local s = { ehrlich = 0, ohneHuelle = 0, weg = 0, laeuft = 0, laeuftWeg = 0, dahinter = 0, dahinterDurch = 0, dahinterWo = "", ohne = 0, ohneDurch = 0, knall = 0, knallWeg = 0, deckung = 0, deckungDurch = 0 }
		Kampf.SCHUTZ.zaehler.mauer = 0
		local vorher = table.clone(Kampf.SCHUTZ.zaehler)
		for _, nr in { 2, 6, 10, 15 } do
			Karten.bauen(nr)
			Kampf.modus, Kampf.laeuft = "dm", true
			local m = Karten.aktuell
			local k, z = Kampf.neu({ name = "Ich", spieler = sp }), Kampf.neu({ name = "Ziel", bot = true })
			Kampf.aufstellen(k, V(0, 3.2, 0))
			Kampf.aufstellen(z, V(0, 3.2, 0))
			Kampf.waffeSetzen(k, 1)
			z.stunBis = M.jetzt() + 1e6
			local rumpf = z.figur:FindFirstChild("Rumpf")
			local AUGE = 1.5 + (k.wurzel.Size.Y - 2) / 2
			local strahl = Karten.strahlKarte()
			local function schiessen(von: any, pos: any, ziel: any, spur: any?): boolean -- gibt zurück, ob der Treffer zählte
				k.wurzel.CFrame = M.CFrame.lookAt(von, V(pos.X, von.Y, pos.Z))
				z.wurzel.Position = ziel
				z.spur, z.spurFigur = spur, z.figur
				k.hp, k.ammo, k.letzterSchuss, k.stunBis, k.schussSperre, k.ladenBis, k.blickGut = 1e6, 5, -10, 0, 0, 0, 0
				k.pruefFigur, k.startOrt = nil, nil -- hierher versetzt ihn der Test, nicht der Spieler: Der Weg zählt nicht
				treffer = 0
				Schuss:FireServer({ { pos = pos, teil = rumpf } })
				return treffer > 0
			end
			local function mauerDazwischen(a: any, e: any): boolean -- eine richtige Mauer (keine Hülle) auf der Strecke?
				for _, p in m.parts do
					local x0, x1, z0, z1 = p[1] - m.w / 2, p[1] + p[3] - m.w / 2, p[2] - m.h / 2, p[2] + p[4] - m.h / 2
					local t0, t1 = 0, 1
					for _, q in { { a.X, e.X, x0, x1 }, { a.Y, e.Y, p[5], p[6] }, { a.Z, e.Z, z0, z1 } } do
						local d = q[2] - q[1]
						if math.abs(d) < 1e-9 then
							if q[1] < q[3] or q[1] > q[4] then t0 = 2 end
						else
							local u, v = (q[3] - q[1]) / d, (q[4] - q[1]) / d
							t0, t1 = math.max(t0, math.min(u, v)), math.min(t1, math.max(u, v))
						end
					end
					if t0 <= t1 then return true end
				end
				return false
			end
			-- a) Der Schütze läuft an etwas Schmalem vorbei und schießt dicht daneben. Der Server sieht ihn 0,05 bis 0,1 s versetzt.
			-- b) Das Ziel läuft halb hinter etwas Schmalem vorbei. Der Schütze trifft die Hälfte, die er sieht.
			local schmal = {}
			for _, r in m.huellen or {} do if r[2] - r[1] < 3 and r[4] - r[3] < 3 then table.insert(schmal, { (r[1] + r[2]) / 2, (r[3] + r[4]) / 2 }) end end
			for i = 1, #schmal, 6 do
				local d = schmal[i]
				for w = 0, 3 do
					local a = w * math.pi / 2 + 0.3
					local ux, uz = math.sin(a), math.cos(a)
					local qx, qz = -uz, ux
					local tx, tz = d[1] + ux * 12, d[2] + uz * 12
					for t = -3, 3, 0.5 do
						local sx, sz = d[1] - ux * 9 + qx * t, d[2] - uz * 9 + qz * t
						if Karten.frei(tx, tz, 1.5) and Karten.frei(sx, sz, 1.4) then
							local ziel, auge = V(tx, 3.2, tz), V(sx, 3.2 + AUGE, sz)
							if workspace:Raycast(auge, ziel - auge, strahl) == nil then
								local pos = ziel - (ziel - auge).Unit * 0.8
								for _, versatz in { -0.1, -0.05, 0.05, 0.1 } do
									local q = V(sx + qx * TEMPO * versatz, 3.2, sz + qz * TEMPO * versatz)
									if Karten.frei(q.X, q.Z, 1.4) and not mauerDazwischen(q + V(0, AUGE, 0), pos) then
										s.ehrlich += 1
										if not schiessen(q, pos, ziel) then s.weg += 1 end
									end
								end
							end
						end
						local zx, zz = d[1] + ux * 3 + qx * t, d[2] + uz * 3 + qz * t
						if Karten.frei(d[1] - ux * 9, d[2] - uz * 9, 1.4) and Karten.frei(zx, zz, 1.3) then
							local auge = V(d[1] - ux * 9, 3.2 + AUGE, d[2] - uz * 9)
							for _, o in { 0, 0.45, -0.45, 0.9, -0.9 } do
								local pos = V(zx + qx * o - ux * 0.5, 3.4, zz + qz * o - uz * 0.5)
								if workspace:Raycast(auge, pos - auge, strahl) == nil then
									for _, versatz in { -0.2, 0.2 } do
										local wo = V(zx + qx * TEMPO * versatz, 3.2, zz + qz * TEMPO * versatz)
										if Karten.frei(wo.X, wo.Z, 1.3) then
											local spur, jetzt = {}, M.jetzt()
											for g = 0.6, 0, -0.06 do table.insert(spur, { t = jetzt - g, p = wo - V(qx, 0, qz) * (TEMPO * g * math.sign(versatz)) }) end
											s.laeuft += 1
											if not schiessen(V(auge.X, 3.2, auge.Z), pos, wo, spur) then s.laeuftWeg += 1 end
										end
									end
									break
								end
							end
						end
					end
				end
			end
			-- c) Durch breite Dinge schießt niemand hindurch, auch wer schummelt nicht: Ziel genau dahinter, der Treffer wird gemeldet und zählt nicht.
			--    Ebenso schützt so ein Ding vor einer Explosion auf der anderen Seite; ein schmales Ding hält sie nicht auf. (Gemessen am Sichtbaren, nicht an der Hülle.)
			for _, t in Karten.ordner:GetDescendants() do
				if t:IsA("BasePart") and t.CanCollide == false and t.CanQuery == false and (t.Transparency or 0) < 0.6 and not LICHT[t.Name] and not PFLANZE[t.Name] and not FEUER[t.Name] and t.Name ~= "Waesche" then
					local f = GEO.form(t)
					if f.art == "B" and f.y - f.ey < 0.6 and f.y + f.ey > 5.8 and math.abs(f.x) < m.w / 2 - 6 and math.abs(f.z) < m.h / 2 - 6 then
						for _, a in { { f.rx, f.rz, f.a, f.c }, { f.bx, f.bz, f.c, f.a } } do -- quer zu einer breiten Seite
							local breit = a[4]
							if math.abs(a[1]) + math.abs(a[2]) > 0.9 and breit > 0.9 and a[3] > 0.35 then
								local dx, dz = a[1], a[2]
								local von, ziel = V(f.x - dx * (a[3] + 6), 3.2, f.z - dz * (a[3] + 6)), V(f.x + dx * (a[3] + 2.5), 3.2, f.z + dz * (a[3] + 2.5))
								if Karten.frei(von.X, von.Z, 1.4) and Karten.frei(ziel.X, ziel.Z, 1.3) and not mauerDazwischen(von + V(0, AUGE, 0), ziel) and not mauerDazwischen(von, ziel) then
									if breit > 2.6 then
										s.dahinter += 1
										if schiessen(von, ziel - V(dx, 0, dz) * 0.8, ziel) then
											s.dahinterDurch += 1
											if s.dahinterWo == "" then s.dahinterWo = string.format(" (%s auf %s bei %.0f/%.0f)", t.Name, m.n, f.x, f.z) end
										end
									end
								end
							end
						end
					end
				end
			end
			-- Auf den Karten steht so Breites fast nur dicht vor einer Mauer. Darum dazu vier eigene Anzeigetafeln auf freie Plätze: Ohne Hülle zählt der
			-- Treffer dahinter (Gegenprobe), mit Hülle nicht mehr.
			local tafeln = {}
			for _ = 1, 3000 do
				if #tafeln >= 4 then break end
				local x, z = (math.random() - 0.5) * (m.w - 24), (math.random() - 0.5) * (m.h - 24)
				local quer = #tafeln % 2 == 1
				local dx, dz = if quer then 1 else 0, if quer then 0 else 1
				local passt = true
				for _, d in { -6.5, -3, 0, 3 } do passt = passt and Karten.frei(x + dx * d, z + dz * d, 2.4) end
				for _, q in tafeln do passt = passt and math.max(math.abs(q.x - x), math.abs(q.z - z)) > 12 end
				if passt then
					local t = M.Instance.new("Part")
					t.Name, t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch = "Prueftafel", true, false, false, false
					t.Transparency = 0
					t.Size = V(if quer then 0.9 else 4, 7, if quer then 4 else 0.9)
					t.CFrame = M.CFrame.new(x, 3.5, z)
					t.Parent = Karten.ordner:FindFirstChild("Zierde")
					table.insert(tafeln, { x = x, z = z, von = V(x - dx * 6.5, 3.2, z - dz * 6.5), ziel = V(x + dx * 3, 3.2, z + dz * 3), weg = V(dx, 0, dz) * 0.8 })
				end
			end
			for _, q in tafeln do
				s.ohne += 1
				if schiessen(q.von, q.ziel - q.weg, q.ziel) then s.ohneDurch += 1 end
			end
			holen("server/Huelle").bauen(Karten.ordner, Karten.ordner, { x = 0, z = 0, w = m.w, h = m.h })
			for _, q in tafeln do
				s.dahinter += 1
				if schiessen(q.von, q.ziel - q.weg, q.ziel) then
					s.dahinterDurch += 1
					if s.dahinterWo == "" then s.dahinterWo = string.format(" (Prüftafel auf %s bei %.0f/%.0f)", m.n, q.x, q.z) end
				end
			end
			Kampf.alleWeg()
		end
		Kampf.schaden = schaden
		local gestiegen = {}
		for n, c in Kampf.SCHUTZ.zaehler do if c ~= vorher[n] then table.insert(gestiegen, n .. " " .. c) end end
		pruefe("Schummel-Schutz: Ein ehrlicher Schuss dicht an einer Laterne vorbei zählt, auch wenn der Server den Schützen im Lauf versetzt sieht (mindestens 98 %)", s.ehrlich > 1000 and s.weg <= s.ehrlich * 0.02, s.weg .. " von " .. s.ehrlich .. " verworfen")
		pruefe("Schummel-Schutz: Ein Ziel, das halb hinter einer Laterne vorbeiläuft, wird getroffen", s.laeuft > 1000 and s.laeuftWeg == 0, s.laeuftWeg .. " von " .. s.laeuft .. " verworfen")
		pruefe("Schummel-Schutz: Keiner der acht Zähler steigt dabei (auch „mauer“ nicht)", #gestiegen == 0 and s.ehrlich > 1000, text(gestiegen))
		pruefe("Hüllen: Durch breite Dinge schießt niemand hindurch, auch kein gemeldeter Treffer zählt", s.dahinter >= 10 and s.dahinterDurch == 0 and s.ohne >= 10 and s.ohneDurch == s.ohne, s.dahinterDurch .. " von " .. s.dahinter .. " gingen hindurch" .. s.dahinterWo .. "; ohne Hülle " .. s.ohneDurch .. " von " .. s.ohne)
	end)()
end

-- ================= Schummler in einer Hülle oder in der Kante einer Kiste =================
if TEIL ~= 1 then
(function()
	local Schuss, schaden, getroffen = Netz.holen("Schuss"), Kampf.schaden, nil
	local sp, sp2 = M.spieler("Ehrlich", 4721, true), M.spieler("Schummler", 4722)
	Kampf.schaden = function(wen) getroffen = wen end
	-- Mitte in einer niedrigen Hülle (h) oder 0,3 Studs tief in der Kante einer niedrigen Kiste (c); der Gegner sieht den Rumpf 1,25 Studs davor
	local h, c, huellen, still = { 0, 0 }, { 0, 0 }, 0, 0
	for _, nr in { 2, 7, 12, 18 } do
		Kampf.alleWeg()
		Karten.bauen(nr)
		Kampf.modus, Kampf.laeuft = "dm", true
		local k, z = Kampf.neu({ name = "Ehrlich", spieler = sp }), Kampf.neu({ name = "Schummler", spieler = sp2 })
		Kampf.aufstellen(k, V(0, 3.2, 0))
		Kampf.aufstellen(z, V(0, 3.2, 0))
		Kampf.waffeSetzen(k, 8)
		local m, strahl = Karten.aktuell, Karten.strahlKarte()
		local function ringsum(mitte: any, zahl: any)
			for w = 0, 11 do
				local r = V(math.cos(w * math.pi / 6), 0, math.sin(w * math.pi / 6))
				local von, pos = mitte + r * 12, mitte + r * 1.25 + V(0, 0.2, 0)
				local auge = von + V(0, 1.8, 0)
				if Karten.frei(von.X, von.Z, 1.4) and workspace:Raycast(auge, pos - auge, strahl) == nil and workspace:Raycast(pos, auge - pos, strahl) == nil then
					zahl[1] += 1
					k.wurzel.CFrame, z.wurzel.CFrame = M.CFrame.lookAt(von, V(pos.X, von.Y, pos.Z)), M.CFrame.new(mitte)
					z.spur, getroffen = nil, nil
					k.ammo, k.letzterSchuss, k.stunBis, k.schussSperre, k.ladenBis, k.blickGut = 5, -10, 0, 0, 0, 0
					k.pruefFigur, k.startOrt = nil, nil -- hierher versetzt ihn der Test, nicht der Spieler: Der Weg zählt nicht
					Schuss.OnServerEvent:Fire(sp, { { pos = pos, teil = z.figur:FindFirstChild("Rumpf") } })
					if getroffen == z then zahl[2] += 1 end
				end
			end
		end
		for _, t in Karten.ordner:GetChildren() do
			local f = if t.Name == "Huelle" then GEO.form(t) else nil
			if f and f.art == "B" and f.y - f.ey < 1.5 and f.y + f.ey > 2.7 and f.y + f.ey < 4 and math.abs(f.x) < m.w / 2 - 2 and math.abs(f.z) < m.h / 2 - 2 then
				huellen += 1
				if not Karten.imMauerwerk(V(f.x, 2.3, f.z)) then still += 1 end
				ringsum(V(f.x, 2.3, f.z), h)
			end
		end
		for _, p in m.parts do
			if p[5] == 0 and p[6] > 2.7 and p[6] < 4 and not p[7] then ringsum(V(p[1] + 0.3 - m.w / 2, 2.3, p[2] + p[4] / 2 - m.h / 2), c) end
		end
	end
	pruefe("Schummel-Schutz: Wer mit der Mitte in einer Hülle steht, gilt als in der Mauer", huellen > 10 and still == 0, still .. " von " .. huellen .. " Hüllen bleiben unbemerkt")
	pruefe("Schummel-Schutz: Wer in einer Hülle oder in der Kante einer Kiste steht und zu sehen ist, ist auch zu treffen", h[1] > 20 and c[1] > 50 and h[2] >= h[1] * 0.9 and c[2] >= c[1] * 0.9,
		string.format("Hüllen: %d von %d Treffern zählen, Kisten: %d von %d", h[2], h[1], c[2], c[1]))
	Kampf.schaden = schaden
	Kampf.alleWeg()
end)()
end

-- ================= Knall vor einer Laterne, dahinter eine Mauer =================
if TEIL ~= 1 then
(function()
	local schaden, getroffen = Kampf.schaden, nil
	Kampf.alleWeg()
	Karten.bauen(1, { w = 200, h = 120, th = "hall", n = "Pruefstand", parts = { { 104, 45, 1, 15.3, 0, 12 } } }) -- Mauer bei x 4 bis 5, z -15 bis 0,3
	Kampf.modus, Kampf.laeuft = "dm", true
	local k, z = Kampf.neu({ name = "Schuetze2", spieler = M.spieler("Schuetze2", 4723) }), Kampf.neu({ name = "Ziel2", spieler = M.spieler("Ziel2", 4724) })
	Kampf.aufstellen(k, V(-60, 3.2, 0))
	Kampf.aufstellen(z, V(0, 3.2, 0))
	Kampf.schaden = function(wen) getroffen = wen end
	local function knall(ziel: any): boolean
		z.wurzel.CFrame, k.wurzel.CFrame = M.CFrame.new(ziel), M.CFrame.new(V(-60, 2.3, 0))
		getroffen = nil
		Kampf.explosion(V(0, 1.5, 0), 9.4, 70, k)
		return getroffen == z
	end
	local ohne = knall(V(7, 2.3, 0)) -- der Gegner steht hinter dem Ende der Mauer
	local t = M.Instance.new("Part")
	t.Name, t.Anchored, t.CanCollide, t.CanQuery, t.Transparency, t.Size, t.CFrame = "Huelle", true, true, true, 1, V(0.5, 5, 1), M.CFrame.new(2, 2.5, 0)
	t.Parent = Karten.ordner
	local mit, daneben = knall(V(7, 2.3, 0)), knall(V(6, 2.3, 3)) -- mit Laterne davor; frei neben der Mauer
	pruefe("Explosion: Eine Mauer schützt auch dann, wenn vor ihr eine Laterne steht", not ohne and not mit and daneben,
		string.format("ohne Laterne getroffen %s, mit %s, frei neben der Mauer %s", tostring(ohne), tostring(mit), tostring(daneben)))
	Kampf.schaden = schaden
	Kampf.alleWeg()
end)()
end

-- ================= Hockend unter einem Schirm hindurch =================
if TEIL ~= 1 then
(function()
	local Schuss, schaden, getroffen = Netz.holen("Schuss"), Kampf.schaden, nil
	Kampf.alleWeg()
	Karten.bauen(1, { w = 200, h = 120, th = "hall", n = "Pruefstand", parts = { { 2, 2, 2, 2, 0, 3 } } })
	Kampf.modus, Kampf.laeuft = "dm", true
	local sp = M.spieler("Schuetze3", 4725, true)
	local k, z = Kampf.neu({ name = "Schuetze3", spieler = sp }), Kampf.neu({ name = "Ziel3", spieler = M.spieler("Ziel3", 4726) })
	Kampf.aufstellen(k, V(0, 3.2, 0))
	Kampf.aufstellen(z, V(0, 3.2, 0))
	Kampf.waffeSetzen(k, 8)
	Kampf.schaden = function(wen) getroffen = wen end
	-- Der Schütze hockt (Mitte 1,8, Auge 2,7), 4 Studs vor ihm steht das Ding, 14 Studs vor ihm der Gegner. Beide stehen still
	local function schuss(zz: number, g: any, mitte: any): boolean
		local t = M.Instance.new("Part")
		t.Name, t.Anchored, t.CanCollide, t.CanQuery, t.Transparency, t.Size, t.CFrame = "Huelle", true, true, true, 1, g, M.CFrame.new(mitte)
		t.Parent = Karten.ordner
		k.wurzel.CFrame, z.wurzel.CFrame = M.CFrame.lookAt(V(-44, 1.8, zz), V(-30, 1.8, zz)), M.CFrame.new(-30, 2.3, zz)
		z.spur, getroffen = nil, nil
		k.ammo, k.letzterSchuss, k.stunBis, k.schussSperre, k.ladenBis, k.blickGut = 5, -10, 0, 0, 0, 0
		k.pruefFigur, k.startOrt = nil, nil -- hierher versetzt ihn der Test, nicht der Spieler: Der Weg zählt nicht
		Schuss.OnServerEvent:Fire(sp, { { pos = V(-30.9, 2.4, zz), teil = z.figur:FindFirstChild("Rumpf") } })
		return getroffen == z
	end
	local unten = schuss(30, V(3.6, 1.1, 3.6), V(-40, 3.45, 30)) -- Schirm oder Busch auf einem Kübel, Unterkante 2,9
	local zu = schuss(-30, V(3.6, 4, 3.6), V(-40, 2, -30)) -- bis zum Boden zu
	pruefe("Schummel-Schutz: Hockend unter einem Schirm hindurch geschossen zählt, durch eine Kiste hindurch nicht", unten and not zu, "Schirm " .. tostring(unten) .. ", Kiste " .. tostring(zu))
	Kampf.schaden = schaden
	Kampf.alleWeg()
end)()
end

-- ================= Zombies =================
if TEIL ~= 1 then
	(function()
		workspace.Gravity = 93.75 -- setzt sonst Main.server
		local sp = M.spieler("Kletterer", 4712)
		local orte, ohne = 0, {}
		for _, nr in { 3, 4, 5, 9, 10, 11 } do
			Karten.bauen(nr)
			Kampf.modus, Kampf.laeuft = "zm", true
			local m, strahl = Karten.aktuell, Karten.strahlKarte()
			-- höchste Hülle im Feld, auf der eine Figur stehen kann
			local wo, oben = nil, 0
			for _, t in Karten.ordner:GetDescendants() do
				if t.Name == "Huelle" and math.min(t.Size.Y, t.Size.Z) > 3 and math.abs(t.Position.X) < m.w / 2 - 6 and math.abs(t.Position.Z) < m.h / 2 - 6 then
					local da = workspace:Raycast(V(t.Position.X, 40, t.Position.Z), V(0, -39, 0), strahl)
					if da and da.Instance == t and da.Position.Y > oben and da.Position.Y < 20 then wo, oben = t, da.Position.Y end
				end
			end
			local ort = V(wo.Position.X, oben, wo.Position.Z)
			local k = Kampf.neu({ name = "Kletterer", spieler = sp })
			Kampf.aufstellen(k, ort + V(0, 2.3, 0))
			k.hp, k.maxHp, k.schutzBis = 1e6, 1e6, 0
			local e = Karten.endpunkt(ort)
			for a = 1, 3 do
				local q = Kampf.neu({ name = "Z" .. a, zombie = true, art = 1, farbe = M.Color3.new(1, 1, 1) })
				q.tempo, q.hieb = 14, 16
				Kampf.aufstellen(q, V(e.X, 3.4, e.Z))
			end
			M.lauf(20)
			orte += 1
			if k.hp >= 1e6 then table.insert(ohne, string.format("%s %.0f hoch", m.n, oben)) end
			Kampf.alleWeg()
		end
		pruefe("Zombies: Auch wer auf der höchsten Hülle einer Karte steht, wird binnen 20 s getroffen", orte == 6 and #ohne == 0, "ohne Treffer " .. text(ohne))
	end)()
end

-- ================= Strahlen wie in Roblox: Was anstößt, wird auch getroffen =================
if TEIL ~= 1 then
(function()
	local eff = workspace:FindFirstChild("Effekte")
	local eigen = eff == nil
	if not eff then
		eff = M.inst("Folder", "Effekte")
		eff.Parent = workspace
	end
	-- Fest, aber für Strahlen abgeschaltet: Das gibt es in Roblox nicht. So ein Teil hält Schüsse auf, obwohl der Code das Gegenteil glaubt
	local irrtum, sperren, danach = {}, {}, 0
	local function zaehlen(): number
		local n = 0
		for _, t in eff:GetChildren() do if t.Name == "Sperre" then n += 1 end end
		return n
	end
	for _, nr in { 1, 5, 12, 15, 21 } do
		if nr == 21 then Karten.bauen(1, D.RAKETENKARTE) else Karten.bauen(nr) end
		local m = Karten.aktuell
		for _, t in Karten.ordner:GetDescendants() do
			if t:IsA("BasePart") and t.CanCollide ~= false and t.CanQuery == false then table.insert(irrtum, m.n .. " " .. t.Name) end
		end
		-- Die unsichtbare Sperre: vier Stück bis in 74 Studs Höhe, rundherum dicht, aber kein Strahl trifft sie
		local dicht = zaehlen() == 4
		for w = 0, 47 do
			local r = V(math.cos(w * math.pi / 24), 0, math.sin(w * math.pi / 24))
			local weit = math.min(if math.abs(r.X) < 1e-6 then 1e9 else (m.w / 2 + 1.5) / math.abs(r.X), if math.abs(r.Z) < 1e-6 then 1e9 else (m.h / 2 + 1.5) / math.abs(r.Z))
			local p, zu = r * weit, 0
			for _, t in eff:GetChildren() do
				if t.Name == "Sperre" and t.CanCollide ~= false and math.abs(p.X - t.Position.X) <= t.Size.X / 2 + 0.01 and math.abs(p.Z - t.Position.Z) <= t.Size.Z / 2 + 0.01
					and t.Position.Y - t.Size.Y / 2 <= 14 and t.Position.Y + t.Size.Y / 2 >= 60 and t.Transparency == 1 then zu += 1 end
			end
			if zu == 0 then dicht = false end
			local auge = V(0, 20, 0)
			local p0 = M.RaycastParams.new()
			p0.FilterType = M.Enum.RaycastFilterType.Include
			p0.FilterDescendantsInstances = { Karten.ordner }
			local t = workspace:Raycast(auge, V(p.X, 40, p.Z) * 1.2 - auge, p0)
			if t and (V(t.Position.X, 0, t.Position.Z)).Magnitude > weit - 2 then table.insert(irrtum, m.n .. " Schuss endet über der Mauer an " .. t.Instance.Name) end
		end
		if not dicht then table.insert(sperren, m.n) end
	end
	Karten.abbauen()
	danach = zaehlen()
	pruefe("Strahlen: Über die Außenmauer kommt kein Spieler, aber jeder Schuss – die unsichtbare Sperre hält nichts auf, was fliegt", #irrtum == 0 and #sperren == 0 and danach == 0,
		"hält auf " .. text(irrtum) .. ", Lücken " .. text(sperren) .. ", nach dem Abbau noch " .. danach)

	-- Kopf: ein echter Strahl gegen die einzelnen Teile eines Roboters (Kern, Rumpf, Kopf, Visier …), genau wie in Studio gemessen
	local Bau, Waffe = holen("shared/Bau"), holen("client/Waffe")
	local figur = Bau.roboter({ name = "Strahlprobe", farbe = M.Color3.new(1, 0, 0) })
	figur.Parent = workspace
	local echt = M.meta.METH.Raycast
	M.meta.METH.Raycast = function(_, von, weg, params)
		local best, wer = nil, nil
		for _, t in figur:GetDescendants() do
			if not t:IsA("BasePart") or not (t.CanCollide ~= false or t.CanQuery ~= false) or table.find(params.FilterDescendantsInstances, t) or table.find(params.FilterDescendantsInstances, figur) then continue end
			local f = GEO.form(t)
			local function drin(s: number): boolean
				local p = von + weg.Unit * s
				local dx, dy, dz = p.X - f.x, p.Y - f.y, p.Z - f.z
				local a, b, c = dx * f.rx + dy * f.ry + dz * f.rz, dx * f.ux + dy * f.uy + dz * f.uz, dx * f.bx + dy * f.by + dz * f.bz
				if f.art == "K" then return dx * dx + dy * dy + dz * dz < f.a * f.a end
				if f.art == "Z" then return math.abs(a) < f.a and b * b + c * c < f.b * f.b end
				return math.abs(a) < f.a and math.abs(b) < f.b and math.abs(c) < f.c
			end
			-- in Schritten von 0,05 Studs hinein, dann die Oberfläche genau eingrenzen (eigene Rechnung, nicht die der Nachbildung)
			for i = 0, 800 do
				if drin(i * 0.05) then
					local a, b = i * 0.05 - 0.05, i * 0.05
					for _ = 1, 12 do
						local h = (a + b) / 2
						if drin(h) then b = h else a = h end
					end
					if not best or b < best then best, wer = b, t end
					break
				end
			end
		end
		return if best then { Instance = wer, Position = von + weg.Unit * best, Normal = -weg.Unit, Material = wer.Material, Distance = best } else nil
	end
	local mitte = figur.HumanoidRootPart.Position
	local ok, fehler = pcall(function()
		local function schuss(x: number, y: number): (string, string)
			local von, weg = mitte + V(x, y, -20), V(0, 0, 40)
			local p = M.RaycastParams.new()
			p.FilterType = M.Enum.RaycastFilterType.Exclude
			p.FilterDescendantsInstances = {}
			local roh = workspace:Raycast(von, weg, p)
			local z = Waffe.genauer(roh, von, weg, {})
			return if roh then roh.Instance.Name else "-", if z then z.Instance.Name else "-"
		end
		local falsch, imKern = {}, 0
		for _, fall in { { 0, 1.05, "Koerper" }, { 0, 1.12, "Head" }, { 0, 1.15, "Head" }, { 0, 1.25, "Head" }, { 0.5, 1.2, "Head" }, { -0.6, 1.08, "Head" }, { 0, 1.8, "Head" }, { 0, 1.45, "Visier" }, { 0, -1.6, "Sockel" }, { 0, 2.3, "-" },
			{ 1.2, 1.2, "HumanoidRootPart" }, { 1.1, 0.9, "HumanoidRootPart" }, { 0, 0.4, "Koerper" } } do
			local roh, z = schuss(fall[1], fall[2])
			if roh == "HumanoidRootPart" and fall[3] == "Head" then imKern += 1 end
			local gleich = z == fall[3] or (fall[3] == "Koerper" and (z == "Rumpf" or z == "HumanoidRootPart"))
			if not gleich then table.insert(falsch, string.format("%.1f/%.2f trifft %s statt %s", fall[1], fall[2], z, fall[3])) end
		end
		pruefe("Treffer: Auch das untere Drittel des Kopfes zählt als Kopf (davor liegt der unsichtbare Kern des Roboters)", #falsch == 0 and imKern == 5, "falsch " .. text(falsch) .. ", " .. imKern .. " davon hinter dem Kern")
	end)
	M.meta.METH.Raycast = echt
	figur:Destroy()
	if eigen then eff:Destroy() end
	if not ok then pruefe("Treffer: Kopf hinter dem Kern", false, tostring(fehler)) end
end)()
end

pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(gut .. " Hüllen-Prüfungen bestanden, " .. schlecht .. " fehlgeschlagen")
for i, f in M.fehler do if i <= 3 then print("FEHLER: " .. string.sub(f, 1, 400)) end end
if schlecht > 0 or #M.fehler > 0 then error("FEHLER in der Hüllen-Prüfung") end
