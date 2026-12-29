--!strict
-- Anbautempel: eigene Anbauten der Karten Tempelhof (Steinmuster und Rasenbeete im gefegten Hof), Kirschgarten (Teiche, Wasserrinnen, Blütenblätter) und Tempelruinen (Moos, Schutt,
-- Wurzeln, Laub). Anbau.luau ruft die Funktion mit dem Namen der Karte auf. Das Werkzeug erklärt shared/Bildart.luau (Anbauzeug), die Handgriffe stehen in Anbauteile.luau.
local Bildart = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bildart"))
local AT = require(script.Parent.Anbauteile)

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
	local gras = { c(114, 126, 76), c(124, 134, 84), c(104, 118, 70) }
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

A.Kirschgarten = function(h: Bildart.Anbauzeug)
	local WASSER, STEIN = c(112, 140, 138), c(160, 154, 142)
	local bluete = { c(238, 186, 200), c(246, 212, 220), c(228, 168, 186) }
	local gras = { c(118, 134, 76), c(132, 144, 86), c(106, 122, 66) }
	if h.stufe >= 3 then
		local l = lage(h)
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
		-- Teiche: Rand aus Kies, darin Wasser mit Seerosenblättern, ringsum Steine
		l.viele(91000, 60, 700, function(x: number, z: number)
			local r = 2 + h.z() * 1.8
			local oben = l.platz(x, z, r * 1.7)
			if not oben then return end
			local w = h.z() * 6
			for lagen = 0, 1 do
				for j = 1, 3 do
					local s = (if j % 2 == 0 then 1 else -1) * r * (0.16 + j * 0.2)
					local p = l.scheibe(r * (1.7 - j * 0.3) + (if lagen == 0 then 0.9 else 0), oben + lagen * 0.05 + j * 0.006, x + math.cos(w) * s, z + math.sin(w) * s, if lagen == 0 then STEIN else WASSER, if lagen == 0 then M.Pebble else M.SmoothPlastic)
					if lagen == 1 then p.Reflectance = 0.22 end
				end
			end
			for j = 1, 3 do l.scheibe(0.5 + h.z() * 0.3, oben + 0.105, x + math.cos(w) * r * 0.36 + (h.z() - 0.5) * r * 0.7, z + math.sin(w) * r * 0.36 + (j - 2) * 0.62, aus(h, gras), M.Grass) end
			for j = 1, 4 do
				local a, g = w + j * 1.57 + h.z(), math.min(0.34 + h.z() * 0.2, (0.53 - oben) / 0.86) -- nie höher als erlaubt
				local p = h.teil(V(g * 2, g, g * 1.7), CFrame.new(x + math.cos(a) * r * 1.5, oben + g * 0.36, z + math.sin(a) * r * 1.5) * CFrame.Angles(0, h.z() * 6, 0), STEIN:Lerp(Color3.new(), h.z() * 0.16), M.Slate)
				h.netz(p, "fels")
			end
		end)
		-- Blütenblätter im Gras
		l.viele(92000, 150, 330, function(x: number, z: number)
			local oben = l.platz(x, z, 1.7)
			if not oben then return end
			for j = 1, 4 do blatt(h, V(x + (h.z() - 0.5) * 2.8, 0, z + (h.z() - 0.5) * 2.8), oben - 0.03, j, aus(h, bluete)) end
		end)
	end
	if h.stufe < 3 then return end
	fuss(h, 11, 5, 12, function(p: Vector3, y: number, j: number, art: number)
		if art < 0.5 then blatt(h, p, y, j, aus(h, bluete)) elseif art < 0.62 then brocken(h, p, y, STEIN, M.Slate) elseif j <= 4 then bueschel(h, p.X, y, p.Z, aus(h, gras)) end
	end)
end

return A
