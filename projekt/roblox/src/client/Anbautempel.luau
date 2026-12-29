--!strict
-- Anbautempel: eigene Anbauten der Karten Tempelhof (Steinmuster und Rasenbeete im gefegten Hof), Kirschgarten (Teiche, Wasserrinnen, Blütenblätter) und Tempelruinen (Moos, Schutt,
-- Wurzeln, Laub). Anbau.luau ruft die Funktion mit dem Namen der Karte auf. Das Werkzeug erklärt shared/Bildart.luau (Anbauzeug), die Handgriffe stehen in Anbauteile.luau.
local Bildart = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bildart"))
local AT = require(script.Parent.Anbauteile)
local Weichfleck = require(script.Parent.Weichfleck)

local A = {} :: Bildart.Eigenbau

local c, V = Color3.fromRGB, Vector3.new
local M = Enum.Material
local PI = math.pi
local lage, fleck, riss = AT.lage, AT.fleck, AT.riss
local fuss, brocken, blatt, bueschel, aus = AT.fuss, AT.brocken, AT.blatt, AT.bueschel, AT.aus

-- Steinblöcke bekommen eine Fußleiste und eine Deckplatte statt glatter Kanten. moos: auf den Leisten wächst es
local function bloecke(h: Bildart.Anbauzeug, f: Color3, moos: { Color3 }?, bis: number)
	for nr, t in h.bloecke do
		if t.Name ~= "Kiste" or not t:IsA("Part") or t.Shape ~= Enum.PartType.Block or t.Size.Y < 1.8 or t.CFrame.UpVector.Y < 0.99 then continue end
		if h.platz() < bis or not h.weiter() then return end
		h.saat(8000 + nr * 31)
		local dick = 0.124 + nr % 3 * 0.009 -- Nachbarn ungleich dick, sonst lägen die Leisten in einer Ebene
		for _, s in h.seiten(t) do
			h.teil(V(s.b + dick * 2 - 0.02, 0.36, dick), s.cf * CFrame.new(0, s.h / 2 - 0.24, dick / 2), f, M.Limestone)
			h.teil(V(s.b + dick - 0.02, 0.3, dick * 0.7), s.cf * CFrame.new(0, -s.h / 2 + 0.44, dick * 0.35), f:Lerp(Color3.new(), 0.14), M.Limestone)
			if not moos or h.stufe < 3 then continue end
			for j = 1, 2 do
				local b, hoch = 0.8 + h.z() * 1.4, 0.4 + h.z() * 0.7
				h.teil(V(b, hoch, 0.05), s.cf * CFrame.new((h.z() - 0.5) * (s.b - b), s.h / 2 - 0.46 - hoch / 2, 0.03 + j * 0.012), aus(h, moos), M.LeafyGrass)
			end
		end
	end
end

A.Tempelhof = function(h: Bildart.Anbauzeug)
	local rot, creme = c(158, 112, 86), c(168, 156, 132)
	local gras = { c(116, 122, 86), c(124, 128, 92), c(108, 116, 80) }
	if h.stufe >= 3 then
		local l = lage(h)
		-- Rasenbeete mit Steinkante, sauber gestutzt
		l.viele(71000, 70, 620, function(x: number, z: number)
			local a, t = 5 + h.z() * 4, 3 + h.z() * 2
			local w = math.floor(h.z() * 2) * PI / 2
			local oben = l.platz(x, z, a * 0.62)
			if not oben then return end
			l.platte(a + 0.7, t + 0.7, oben, x, z, w, creme, M.Limestone)
			l.platte(a, t, oben + 0.035, x, z, w, aus(h, gras), M.Grass)
			if Weichfleck.geht() then -- feuchte, frische und trockene Stellen im Beet
				for j, e in { { c(66, 80, 44), -0.24, 0.5 }, { c(146, 140, 92), 0.22, -0.5 }, { c(86, 108, 54), 0.02, 0.4 } } do
					local v, q = (e[2] :: number) * a, (e[3] :: number) * t * 0.3
					Weichfleck.form(h, x + (if w == 0 then v else q), z + (if w == 0 then q else v), if w == 0 then a * 0.3 else t * 0.34, if w == 0 then t * 0.34 else a * 0.3, j * 0.2 - 0.4, e[1] :: Color3, 0.5, t * 0.16)
				end
			end
			for j = 1, 3 do bueschel(h, x + (j - 2) * a * (if w == 0 then 0.28 else 0), oben - 0.03, z + (j - 2) * a * (if w == 0 then 0 else 0.28), aus(h, gras)) end
		end)
		-- Muster im Belag: helle Platten im gleichen Abstand, darin eine Raute aus Ziegelstein
		for ix = -math.floor(h.breite / 18), math.floor(h.breite / 18) do
			for iz = -math.floor(h.tiefe / 18), math.floor(h.tiefe / 18) do
				if h.platz() < 430 or not h.weiter() then break end
				local x, z = ix * 9, iz * 9
				local oben = l.platz(x, z, 1.7)
				if oben and (ix + iz) % 2 == 0 then
					l.platte(2.3, 2.3, oben, x, z, 0, creme, M.Limestone)
					l.platte(1.3, 1.3, oben + 0.035, x, z, PI / 4, rot:Lerp(c(140, 132, 118), 0.25), M.Limestone)
				end
			end
		end
	end
	bloecke(h, c(206, 190, 158), nil, if h.stufe >= 3 then 250 else 10)
	if h.stufe < 3 then return end
	fuss(h, 13, 4, 12, function(p: Vector3, y: number, j: number, art: number)
		if art < 0.6 then bueschel(h, p.X, y, p.Z, aus(h, gras)) elseif art < 0.72 then blatt(h, p, y, j, c(188, 156, 96)) end
	end)
end

-- Wo ein Halbpfeiler genau bündig in den Sturz daneben läuft, lägen zwei verschiedene Steine in einer Ebene und würden flimmern: Dort sitzt ein schmaler Stein davor
local function kragsteine(h: Bildart.Anbauzeug, f: Color3)
	local alle, waende = h.karte:GetDescendants(), {} :: { BasePart }
	for _, t in alle do if t.Name == "Wand" and t:IsA("BasePart") and math.abs(t.CFrame.RightVector.X) > 0.99 then table.insert(waende, t) end end
	for _, p in alle do
		if p.Name ~= "Halbpfeiler" or not p:IsA("BasePart") then continue end
		local quer = math.abs(p.CFrame.RightVector.Z) > 0.99 -- nur die, die an einer Stirnseite stehen: ihre Schmalseite zeigt nach Norden oder Süden
		if not quer then continue end
		for _, t in waende do
			local a, b = p.Position, t.Position
			local s = if a.Z > b.Z then 1 else -1
			local flaeche = b.Z + s * t.Size.Z / 2
			if math.abs(a.Z + s * p.Size.X / 2 - flaeche) > 0.01 or math.abs(a.X - b.X) > t.Size.X / 2 + p.Size.Z / 2 - 0.03 then continue end
			local u, o = math.max(a.Y - p.Size.Y / 2, b.Y - t.Size.Y / 2), math.min(a.Y + p.Size.Y / 2, b.Y + t.Size.Y / 2)
			if o - u > 0.05 then h.teil(V(p.Size.Z + 0.1, o - u + 0.1, 0.09), CFrame.new(a.X, (u + o) / 2, flaeche), f, M.Limestone) end
		end
	end
end

A.Tempelruinen = function(h: Bildart.Anbauzeug)
	kragsteine(h, c(156, 150, 126))
	local moos = { c(108, 122, 70), c(122, 132, 80), c(94, 110, 62) }
	local stein = { c(156, 150, 126), c(142, 138, 114), c(168, 160, 136) }
	local laub = { c(140, 118, 72), c(122, 104, 66), c(150, 136, 84) }
	if h.stufe >= 3 then
		local l = lage(h)
		-- alte Platten, halb versunken und gebrochen
		l.viele(81000, 90, 1180, function(x: number, z: number)
			local oben = l.platz(x, z, 2.6)
			if not oben then return end
			local w = h.z() * PI
			for j = 1, 2 do
				local s = if j == 1 then -1 else 1
				l.platte(1.9 + h.z() * 0.6, 2.4 + h.z() * 0.8, oben, x + math.cos(w) * s * 1.35, z - math.sin(w) * s * 1.35, w + (h.z() - 0.5) * 0.16, aus(h, stein):Lerp(c(126, 122, 98), 0.3), M.Limestone)
			end
		end)
		l.viele(82000, 130, 900, function(x: number, z: number) fleck(h, l, x, z, 0.9 + h.z() * 1.7, aus(h, moos):Lerp(c(126, 122, 98), 0.45), M.LeafyGrass) end)
		l.viele(83000, 40, 780, function(x: number, z: number) riss(h, l, x, z, c(110, 106, 82)) end)
		-- heruntergefallene Steine
		l.viele(84000, 70, 660, function(x: number, z: number)
			local oben = l.platz(x, z, 1.2)
			if not oben then return end
			for j = 1, 2 do
				local g = math.min(0.3 + h.z() * 0.22, (0.57 - oben) / 0.92) -- nie höher als erlaubt
				local p = h.teil(V(g * 2, g, g * 1.6), CFrame.new(x + (j - 1.5) * 1.1, oben - 0.04 + g * 0.42, z + (h.z() - 0.5)) * CFrame.Angles(0, h.z() * 6, 0), aus(h, stein), M.Limestone)
				h.netz(p, "fels")
			end
		end)
		l.viele(85000, 60, 560, function(x: number, z: number)
			local oben = l.platz(x, z, 1.6)
			if not oben then return end
			for j = 1, 3 do blatt(h, V(x + (h.z() - 0.5) * 2.4, 0, z + (h.z() - 0.5) * 2.4), oben - 0.03, j, aus(h, laub)) end
		end)
	end
	bloecke(h, c(158, 152, 128), moos, if h.stufe >= 3 then 300 else 10)
	if h.stufe < 3 then return end
	fuss(h, 14, 4, 12, function(p: Vector3, y: number, j: number, art: number)
		if art < 0.45 then brocken(h, p, y, aus(h, stein), M.Limestone) elseif art < 0.6 then blatt(h, p, y, j, aus(h, laub)) elseif j <= 3 then bueschel(h, p.X, y, p.Z, aus(h, moos)) end
	end)
end

-- ---------- Kirschgarten: was einen Garten ausmacht ----------
-- Schmale Kieswege mit Steinkante, damit der Rasen in Beete zerfällt: X und Z der Mitte, Länge, Breite, true = läuft entlang Z. Liegen tiefer als die Wege der Karte
local PFADE = {
	{ 0, 51, 212, 4.4, false }, { 0, -51, 212, 4.4, false }, { 86, 9, 79.6, 4.4, true }, { -86, 9, 79.6, 4.4, true }, { 19.8, 0.6, 12, 4, false }, { -19.8, -0.6, 12, 4, false }, { 47.5, 0.6, 9.6, 4, false }, { -47.5, -0.6, 9.6, 4, false },
	{ 0, 22, 17, 4, true }, { 71.8, 0.6, 24, 4, false }, { -71.8, -0.6, 24, 4, false }, { 28, 43.3, 11, 4, true }, { -28, -43.3, 11, 4, true },
}
local function aufPfad(x: number, z: number, luft: number): boolean
	for _, p in PFADE do
		local a, b = math.abs(x - p[1] :: number), math.abs(z - p[2] :: number)
		if p[5] then a, b = b, a end
		if a < (p[3] :: number) / 2 + luft and b < (p[4] :: number) / 2 + luft then return true end
	end
	return false
end
local function pfade(h: Bildart.Anbauzeug, f: Color3, kante: Color3)
	for i, p in PFADE do
		if h.platz() < 3 or not h.weiter() then return end
		local lang, b, laengs = p[3] :: number, p[4] :: number, p[5] == true
		local cf = CFrame.new(p[1] :: number, 0, p[2] :: number) * CFrame.Angles(0, if laengs then PI / 2 else 0, 0)
		h.teil(V(lang, 0.05, b), cf * CFrame.new(0, (if laengs then -0.0045 else -0.011), 0), f, M.Pebble, nil, "BD_Kies")
		for _, s in { -1, 1 } do h.teil(V(lang, 0.05, 0.3), cf * CFrame.new(0, 0.0022 + i % 2 * 0.0001, s * b / 2), kante, M.Concrete, nil, "BD_BetonFleck") end
	end
end
-- Trittsteine quer durch den Rasen: X, Z des ersten, Schritt in X und Z, Zahl
local function trittsteine(h: Bildart.Anbauzeug, l: AT.Lage, orte: { { number } }, f: { Color3 })
	h.saat(90700)
	for _, o in orte do
		for i = 0, o[5] - 1 do
			if h.platz() < 1 or not h.weiter() then return end
			local seite = (if i % 2 == 0 then 0.34 else -0.34) + (h.z() - 0.5) * 0.2
			local x, z = o[1] + o[3] * i + (if o[3] == 0 then seite else 0), o[2] + o[4] * i + (if o[3] == 0 then 0 else seite)
			local lang, b, w, g = 1.6 + h.z() * 0.4, 1.2 + h.z() * 0.4, (h.z() - 0.5) * 0.7, aus(h, f)
			local oben = l.platz(x, z, 0.9)
			if oben and oben < 0.075 and not aufPfad(x, z, 1) then l.platte(lang, b, 0.1, x, z, w, g, M.Concrete, "BD_BetonFleck") end
		end
	end
end
-- Geharkter Kies mit zwei Felsen darin: X, Z, Länge, Breite
local function kiesbeet(h: Bildart.Anbauzeug, l: AT.Lage, orte: { { number } }, f: Color3, stein: Color3)
	h.saat(90900)
	for _, o in orte do
		if h.platz() < 14 or not h.weiter() then return end
		local x, z, lang, b = o[1], o[2], o[3], o[4]
		local oben = l.platz(x, z, lang * 0.52)
		if not oben or oben > 0.075 then continue end
		l.platte(lang + 0.6, b + 0.6, 0.07, x, z, 0, stein, M.Slate)
		l.platte(lang, b, 0.1, x, z, 0, f, M.Pebble, "BD_Kies")
		local n = math.floor(b / 0.9)
		for i = 1, n do l.platte(lang - 0.5, 0.12, 0.112, x, z + (i - (n + 1) / 2) * b / (n + 0.4), 0, f:Lerp(Color3.new(), 0.24), M.Sand) end
		for i, q in { -0.24, 0.2 } do
			local g = 0.44 - i * 0.05
			h.netz(h.teil(V(g * 3.4, g, g * 2.6), CFrame.new(x + lang * q, 0.05 + g * 0.42, z + (h.z() - 0.5) * b * 0.4) * CFrame.Angles(0, h.z() * 6, 0), stein, M.Slate), "fels")
		end
	end
end
-- Hecken: kleine Blattbüschel in mehreren Grüntönen, dunkle Lücken dazwischen, ein paar Blüten
local function hecken(h: Bildart.Anbauzeug, je: number, bis: number, laub: { Color3 }, bluete: { Color3 })
	h.saat(91500)
	for _, t in h.bloecke do
		if t.Name ~= "Kiste" or t.Material ~= M.LeafyGrass then continue end
		for _, s in h.seiten(t) do
			for i = 1, je do
				if h.platz() < bis or not h.weiter() then return end
				local art = h.z()
				local b, hh = 0.5 + h.z() * 0.5, 0.36 + h.z() * 0.4
				local x, y = ((i - 0.5 + (h.z() - 0.5) * 0.7) / je - 0.5) * (s.b - 1), 0.3 + (h.z() - 0.5) * (s.h - 1.5)
				if art < 0.22 then
					h.teil(V(0.2, 0.2, 0.1), s.cf * CFrame.new(x, y, 0.08) * CFrame.Angles(0, 0, h.z() * 3), aus(h, bluete), M.SmoothPlastic)
				else
					h.teil(V(b, hh, 0.12), s.cf * CFrame.new(x, y, 0.03 + i * 0.012) * CFrame.Angles(0, 0, (h.z() - 0.5) * 0.9), if art < 0.42 then laub[1]:Lerp(Color3.new(), 0.06) else aus(h, laub), M.LeafyGrass)
				end
			end
		end
	end
end
-- Hohe Halme in Horsten: Nur im Rasen, nie auf Wegen
local function halme(h: Bildart.Anbauzeug, zahl: number, bis: number, f: { Color3 })
	h.saat(91700)
	for i = 1, zahl do
		if h.platz() < bis or not h.weiter() then return end
		local w, weit = i * 2.39996 + 1.1, math.sqrt((i - 0.4) / zahl)
		local x, z = math.cos(w) * weit * h.breite * 0.54, math.sin(w) * weit * h.tiefe * 0.58
		local g = aus(h, f)
		if math.abs(x) > h.breite / 2 - 4 or math.abs(z) > h.tiefe / 2 - 4 or not h.frei(x, z, 0.8) or h.boden(x, z) > 0.03 or aufPfad(x, z, 0.6) then continue end
		for j = 1, 2 do -- zwei spitze Horste nebeneinander, der zweite kleiner
			local hoch = (0.5 - j * 0.07) * (0.86 + h.z() * 0.14)
			h.netz(h.teil(V(hoch * 1.5, hoch, hoch * 1.5), CFrame.new(x + (j - 1) * 0.5, hoch * 0.4, z + (h.z() - 0.5) * 0.7) * CFrame.Angles(0, h.z() * 6, 0), g:Lerp(c(150, 146, 92), h.z() * 0.4), M.SmoothPlastic), "stachel")
		end
	end
end

-- Rasen ist nie einfarbig: große weiche Flächen in mehreren Tönen (feucht und moosig, frisch, trocken), die ineinanderlaufen. Nicht auf den Wegen
local function rasentoene(h: Bildart.Anbauzeug, zahl: number, toene: { { any } })
	if not Weichfleck.geht() then return end
	h.saat(90300)
	for i = 1, zahl do
		if not h.weiter() then return end
		local w, weit = i * 2.39996 + 0.4, math.sqrt((i - 0.5) / zahl)
		local x, z = math.cos(w) * weit * h.breite * 0.66 + (h.z() - 0.5) * 7, math.sin(w) * weit * h.tiefe * 0.66 + (h.z() - 0.5) * 7
		local lang, b, dreh = 7 + h.z() * 9, 4 + h.z() * 5, h.z() * PI
		local t = toene[1 + i % #toene]
		if math.abs(x) > h.breite / 2 - 3 or math.abs(z) > h.tiefe / 2 - 3 then continue end
		local gut = true
		for _, e in { { 0, 0 }, { 0.42, 0 }, { -0.42, 0 }, { 0, 0.42 }, { 0, -0.42 } } do
			local ex, ez = x + math.cos(dreh) * e[1] * lang - math.sin(dreh) * e[2] * b, z + math.sin(dreh) * e[1] * lang + math.cos(dreh) * e[2] * b
			if h.boden(ex, ez) > 0.03 or (h.stufe >= 3 and aufPfad(ex, ez, 0.2)) then gut = false; break end
		end
		if not gut then lang *= 0.45; b *= 0.45; if h.boden(x, z) > 0.03 or (h.stufe >= 3 and aufPfad(x, z, 1.6)) then continue end end
		Weichfleck.form(h, x, z, lang, b, dreh, t[1], t[2], b * 0.42)
		Weichfleck.form(h, x + (h.z() - 0.5) * lang * 0.7, z + (h.z() - 0.5) * b, lang * 0.5, b * 0.6, dreh + h.z() * 1.4, t[1], t[2] * 0.8, b * 0.24)
	end
end

-- Teich: Wasser aus gegeneinander gedrehten Platten (zusammen ein unregelmäßiges Vieleck mit klarer Kante), darum dicht an dicht Ufersteine, innen dunkler, darauf Seerosenblätter.
-- Weich ist nur der feuchte Saum im Rasen und die Tiefe im Wasser
local function teich(h: Bildart.Anbauzeug, l: AT.Lage, x: number, z: number, r: number, w: number, oben: number, stein: Color3, gras: { Color3 })
	local wasser = c(98, 126, 118)
	local stuecke: { { number } } = {}
	Weichfleck.fleck(h, x, z, r * 1.5, c(118, 120, 82), "matt", 0.8)
	local cw, sw = math.cos(w), math.sin(w)
	for j = 1, 6 do -- je drei für die beiden ungleich großen Becken
		local gross = j % 2 == 1
		local m, seit = (if gross then -0.3 else 0.52) * r, (h.z() - 0.5) * 0.24 * r
		local a, b = r * (if gross then 1.72 else 1.3) * (0.92 + h.z() * 0.2), r * (if gross then 1.1 else 0.8) * (0.9 + h.z() * 0.22)
		local px, pz, dreh = x + cw * m - sw * seit, z + sw * m + cw * seit, w + j * PI / 6 + (h.z() - 0.5) * 0.3
		l.platte(a, b, oben + j * 0.0065, px, pz, -dreh, wasser, M.SmoothPlastic).Reflectance = 0.24
		table.insert(stuecke, { px, pz, math.cos(dreh), math.sin(dreh), a / 2, b / 2 })
	end
	local function nass(px: number, pz: number): boolean
		for _, s in stuecke do
			local dx, dz = px - s[1], pz - s[2]
			if math.abs(dx * s[3] + dz * s[4]) < s[5] and math.abs(dz * s[3] - dx * s[4]) < s[6] then return true end
		end
		return false
	end
	if Weichfleck.geht() then
		local tief = c(26, 46, 46)
		Weichfleck.form(h, x - cw * r * 0.22, z - sw * r * 0.22, r * 1.1, r * 0.95, w, tief, 0.44, r * 0.3, 2)
		Weichfleck.form(h, x + cw * r * 0.45, z + sw * r * 0.45, r * 0.8, r * 0.62, w, tief, 0.42, r * 0.24, 2)
		for j = 0, 1 do Weichfleck.form(h, x - cw * r * (0.34 - j * 0.2) - sw * r * (0.22 + j * 0.13), z - sw * r * (0.34 - j * 0.2) + cw * r * (0.22 + j * 0.13), r * (0.62 - j * 0.24), 0.09, w + 0.1, c(186, 204, 206), 0.4, 0.14, 3) end -- schmaler Widerschein des Himmels
	end
	-- Ufersteine rundum: Der Rand wird in kleinen Schritten abgegangen (auch um die Ecken des Wassers), jeder Stein rückt so weit vor, wie er breit ist. Brocken und Kiesel im Wechsel
	local rand: { Vector3 } = {}
	for i = 0, 119 do
		local ca, sa = math.cos(i * PI / 60), math.sin(i * PI / 60)
		local weit = r * 2
		while weit > 0.4 and not nass(x + ca * weit, z + sa * weit) do weit -= 0.05 end
		rand[i + 1] = V(x + ca * weit, 0, z + sa * weit)
	end
	local umfang = 0
	for i, p in rand do umfang += (rand[i % 120 + 1] - p).Magnitude end
	local zahl = math.min(24, math.floor(umfang / 0.88 / 2 + 0.5) * 2) -- gerade: Der letzte Kiesel trifft wieder auf den ersten Brocken
	local da, i = 0, 1
	for nr = 1, zahl do
		local soll = (nr - 1) / zahl * umfang
		while i < 120 and da + (rand[i + 1] - rand[i]).Magnitude < soll do da += (rand[i + 1] - rand[i]).Magnitude; i += 1 end
		local o, naechst = rand[i], rand[i % 120 + 1]
		local quer = naechst - o
		local dreh = if quer.Magnitude > 0.001 then math.atan2(-quer.Z, quer.X) else 0
		local gross = nr % 2 == 1
		local g = umfang / zahl * (if gross then 1.12 + h.z() * 0.5 else 0.66 + h.z() * 0.3)
		local aussen = (o - V(x, 0, z)).Unit * g * 0.12
		local f = stein:Lerp(if h.z() < 0.3 then c(120, 122, 104) else c(112, 106, 98), h.z() * 0.55)
		if gross then
			local hoch = math.min(g * 0.5, (0.33 - oben) / 0.86) -- flache Steine: Sie verdecken niemandem die Füße
			local p = h.teil(V(g, hoch, g * (0.66 + h.z() * 0.2)), CFrame.new(o.X + aussen.X, oben + hoch * 0.36, o.Z + aussen.Z) * CFrame.Angles(0, dreh + (h.z() - 0.5) * 0.6, 0), f, M.Slate)
			h.netz(p, "fels")
		else
			h.teil(V(g, g, g), CFrame.new(o.X + aussen.X, math.min(oben + g * 0.02, 0.32 - g / 2), o.Z + aussen.Z), f, M.Slate, Enum.PartType.Ball)
		end
	end
	for j = 1, 4 do -- Seerosenblätter: drei beieinander, eins für sich
		local q, s = (if j <= 3 then 0.62 else -0.62) * r + (h.z() - 0.5) * 0.5, (if j <= 3 then -0.12 else -0.3) * r + (j % 3 - 1) * 0.5
		l.scheibe(0.46 + h.z() * 0.4, 0.262 + j * 0.007, x + cw * q - sw * s, z + sw * q + cw * s, aus(h, gras), M.Grass)
	end
end

A.Kirschgarten = function(h: Bildart.Anbauzeug)
	h = AT.gehoben(h)
	rasentoene(h, if h.stufe >= 3 then 130 else 50, { { c(126, 142, 82), 0.48 }, { c(182, 170, 120), 0.55 }, { c(136, 150, 98), 0.4 }, { c(118, 134, 80), 0.28 }, { c(162, 146, 108), 0.46 }, { c(170, 172, 116), 0.6 } })
	local WASSER, STEIN = c(112, 140, 138), c(160, 154, 142)
	local bluete = { c(238, 186, 200), c(246, 212, 220), c(228, 168, 186) }
	local gras = { c(112, 124, 74), c(126, 134, 82), c(98, 112, 64) }
	if h.stufe >= 3 then
		local l = lage(h)
		pfade(h, c(196, 186, 166), c(142, 137, 128))
		-- Wasserrinne am Fuß der langen Mauern, in Stein gefasst
		for _, s in { -1, 1 } do
			local z = s * (h.tiefe / 2 - 2.4)
			for i = -math.floor(h.breite / 22), math.floor(h.breite / 22) do
				local x = i * 10
				local oben, sperre = 0, false -- (platz gibt nie weniger als 0)
				for q = -4, 4 do
					local o = l.platz(x + q * 1.2, z, 0.75, true)
					if not o or not h.frei(x + q * 1.2, z, 0.8) then sperre = true; break end
					oben = math.max(oben, o)
				end
				if sperre then continue end
				l.platte(9.96, 1.9, oben, x, z, 0, STEIN, M.Limestone)
				l.platte(9.4, 1.24, oben + 0.035, x, z, 0, WASSER, M.SmoothPlastic).Reflectance = 0.22
			end
		end
		kiesbeet(h, l, { { -99, 14, 9, 5.4 }, { 99, -14, 9, 5.4 }, { 24, 22, 9, 4.6 }, { -24, -22, 9, 4.6 }, { 44, -14, 9, 4.6 }, { -44, 14, 9, 4.6 } }, c(206, 198, 180), c(134, 130, 124))
		local teiche: { { number } } = {}
		l.viele(91000, 60, 480, function(x: number, z: number)
			local r = 2 + h.z() * 1.8
			local oben = if #teiche < 4 then l.platz(x, z, r * 1.7) else nil
			if not oben then return end
			table.insert(teiche, { x, z, r, h.z() * 6, oben })
			for _ = 1, 33 do h.z() end -- so viele Zufallszahlen brauchte ein Teich früher: Die nächsten bleiben, wo sie waren
		end)
		for i, t in teiche do
			h.saat(91400 + i * 37)
			teich(h, l, t[1], t[2], t[3], t[4], t[5], STEIN, gras)
		end
		trittsteine(h, l, { { -40, 28.6, 0, -2.4, 11 }, { 40, -28.6, 0, 2.4, 11 }, { -72, 40.4, 0, 2.4, 4 }, { 72, -40.4, 0, -2.4, 4 }, { 72, 28, 0, -2.4, 11 }, { -72, -28, 0, 2.4, 11 }, { 91, 20, 2.4, 0, 7 }, { -91, -20, -2.4, 0, 7 }, { 16, 40.4, 0, 2.4, 4 }, { -16, -40.4, 0, -2.4, 4 } }, { STEIN, c(148, 144, 134), c(172, 166, 152) })
		-- Blütenblätter im Gras
		l.viele(92000, 150, 390, function(x: number, z: number)
			local oben = l.platz(x, z, 1.7)
			if not oben then return end
			for j = 1, 4 do blatt(h, V(x + (h.z() - 0.5) * 2.8, 0, z + (h.z() - 0.5) * 2.8), if aufPfad(x, z, 2) then oben else oben - 0.03, j, aus(h, bluete)) end
		end)
	end
	if h.stufe < 3 then return end
	hecken(h, 3, 210, { c(108, 126, 66), c(126, 143, 82), c(134, 148, 88), c(102, 120, 64) }, bluete)
	halme(h, 90, 120, gras)
	fuss(h, 11, 5, 12, function(p: Vector3, y: number, j: number, art: number)
		if art < 0.5 then blatt(h, p, y, j, aus(h, bluete)) elseif art < 0.62 then brocken(h, p, y, STEIN, M.Slate) elseif j <= 4 then bueschel(h, p.X, y, p.Z, aus(h, gras)) end
	end)
end

return A
