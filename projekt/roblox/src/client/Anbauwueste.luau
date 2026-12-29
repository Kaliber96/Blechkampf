--!strict
-- Anbauwueste: eigene Anbauten der Karten Wüstenfort (Steinplatten, trockene Erde, Sand in den Ecken), Atomsiedlung (geflickter Asphalt, Risse mit Unkraut, Kanaldeckel, Bretter) und
-- Kristallhöhle (Schienen, Pfützen, Geröll, Kristallsplitter). Anbau.luau ruft die Funktion mit dem Namen der Karte auf. Das Werkzeug erklärt shared/Bildart.luau (Anbauzeug), die
-- Handgriffe stehen in Anbauteile.luau.
local Bildart = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bildart"))
local AT = require(script.Parent.Anbauteile)

local A = {} :: Bildart.Eigenbau

local c, V = Color3.fromRGB, Vector3.new
local M = Enum.Material
local PI = math.pi
local lage, fleck, flicken, riss = AT.lage, AT.fleck, AT.flicken, AT.riss
local kisten, fuss, brocken, blatt, bueschel, aus = AT.kisten, AT.fuss, AT.brocken, AT.blatt, AT.bueschel, AT.aus

-- Lose Steine: zwei bis drei nebeneinander, nie höher als am Boden erlaubt
local function geroell(h: Bildart.Anbauzeug, l: AT.Lage, x: number, z: number, farben: { Color3 }, stoff: Enum.Material, zahl: number)
	local oben = l.platz(x, z, 1.3)
	if not oben then return end
	for j = 1, zahl do
		local g = math.min(0.24 + h.z() * 0.24, (0.57 - oben) / 0.92)
		local p = h.teil(V(g * 2, g, g * 1.6), CFrame.new(x + (j - (zahl + 1) / 2) * 0.95, oben - 0.04 + g * 0.42, z + (h.z() - 0.5) * 1.2) * CFrame.Angles(0, h.z() * 6, 0), aus(h, farben), stoff)
		h.netz(p, "fels")
	end
end

A["Wüstenfort"] = function(h: Bildart.Anbauzeug)
	local BODEN = c(204, 169, 122)
	local stein = { c(186, 160, 122), c(172, 146, 110), c(196, 172, 134) }
	local gras = { c(170, 152, 98), c(154, 138, 88), c(184, 166, 114) }
	if h.stufe >= 3 then
		local l = lage(h)
		-- alte Steinplatten, halb im Sand
		l.viele(61000, 90, 800, function(x: number, z: number)
			local oben = l.platz(x, z, 2.7)
			if not oben then return end
			local w = math.floor(h.z() * 2) * PI / 2 + (h.z() - 0.5) * 0.2
			for j = -1, 1 do l.platte(1.5 + h.z() * 0.3, 1.9 + h.z() * 0.9, oben, x + math.cos(w) * j * 1.75, z - math.sin(w) * j * 1.75, w + (h.z() - 0.5) * 0.1, aus(h, stein):Lerp(BODEN, 0.3), M.Limestone) end
		end)
		-- angewehter Sand und dunklere, trockene Stellen
		l.viele(62000, 120, 640, function(x: number, z: number) fleck(h, l, x, z, 1.2 + h.z() * 2, (if h.z() < 0.6 then c(204, 178, 134) else c(150, 126, 94)):Lerp(BODEN, 0.45), M.Sand) end)
		l.viele(63000, 40, 530, function(x: number, z: number) riss(h, l, x, z, c(124, 102, 74)) end)
		l.viele(64000, 60, 440, function(x: number, z: number) geroell(h, l, x, z, stein, M.Limestone, 3) end)
	end
	kisten(h, c(120, 104, 84), c(158, 128, 94), if h.stufe >= 3 then 250 else 10, 0.058) -- dicker als sonst: Das Tuch der Marktkarren steht 0,05 über
	if h.stufe < 3 then return end
	fuss(h, 13, 4, 12, function(p: Vector3, y: number, _j: number, art: number)
		if art < 0.4 then brocken(h, p, y, aus(h, stein), M.Limestone) elseif art < 0.8 then bueschel(h, p.X, y, p.Z, aus(h, gras)) end
	end)
end

A.Atomsiedlung = function(h: Bildart.Anbauzeug)
	local TEER, BODEN = c(156, 144, 124), c(222, 202, 166)
	local gras = { c(160, 148, 100), c(142, 134, 92), c(174, 160, 114) }
	local laub = { c(158, 132, 88), c(140, 116, 78), c(168, 150, 104) }
	if h.stufe >= 3 then
		local l = lage(h)
		-- Risse, aus denen trockenes Gras wächst
		l.viele(65000, 90, 880, function(x: number, z: number)
			riss(h, l, x, z, c(92, 88, 82))
			local y = h.boden(x, z)
			if y <= 0.12 and h.frei(x, z, 0.5) then for j = -1, 1 do bueschel(h, x + j * 0.5, y, z + (h.z() - 0.5) * 0.5, aus(h, gras)) end end
		end)
		l.viele(66000, 70, 780, function(x: number, z: number) flicken(h, l, x, z, TEER, BODEN:Lerp(if h.z() < 0.6 then TEER else c(220, 200, 168), 0.65), M.Concrete, "BD_BetonFleck") end)
		-- Kanaldeckel
		l.viele(67000, 26, 740, function(x: number, z: number)
			local oben = l.platz(x, z, 1.3)
			if not oben then return end
			l.scheibe(2.3, oben, x, z, c(166, 160, 146), M.Concrete)
			l.scheibe(1.8, oben + 0.035, x, z, c(122, 118, 110), M.DiamondPlate)
		end)
		l.viele(68000, 100, 560, function(x: number, z: number) fleck(h, l, x, z, 1.8 + h.z() * 2.8, (if h.z() < 0.5 then c(176, 160, 132) else c(164, 146, 116)):Lerp(BODEN, 0.3), M.Sand) end) -- große, deutliche Flecken: Der helle Boden wirkte sonst leer
		-- Bretter, die der Wind verstreut hat
		l.viele(69000, 46, 480, function(x: number, z: number)
			local oben = l.platz(x, z, 1.9)
			if not oben then return end
			local w = h.z() * PI
			for j = 0, 1 do l.platte(2.6 + h.z() * 0.8, 0.42, oben + j * 0.052, x + j * 0.3, z + j * 0.2, w + j * (0.4 + h.z() * 0.5), aus(h, { c(164, 150, 128), c(148, 134, 114), c(178, 168, 146) }), M.WoodPlanks, "BD_Kistenholz") end
		end)
	end
	kisten(h, c(136, 130, 118), c(170, 154, 130), if h.stufe >= 3 then 280 else 10)
	if h.stufe < 3 then return end
	fuss(h, 11, 5, 12, function(p: Vector3, y: number, j: number, art: number)
		if art < 0.45 then bueschel(h, p.X, y, p.Z, aus(h, gras)) elseif art < 0.75 then blatt(h, p, y, j, aus(h, laub)) else brocken(h, p, y, c(168, 160, 146), M.Concrete) end
	end)
end

A["Kristallhöhle"] = function(h: Bildart.Anbauzeug)
	local BODEN = c(134, 130, 134)
	local stein = { c(146, 140, 140), c(128, 124, 126), c(158, 150, 148) }
	local kristall = { c(86, 176, 192), c(148, 108, 206), c(196, 92, 156) }
	if h.stufe >= 3 then
		local l = lage(h)
		-- altes Gleis am Fuß der langen Mauern: Schwellen und zwei Schienen
		for _, s in { -1, 1 } do
			local z = s * (h.tiefe / 2 - 3)
			for i = -math.floor(h.breite / 16), math.floor(h.breite / 16) do
				local x = i * 7
				local oben, sperre = 0, false
				for q = -3, 3 do
					local o = l.platz(x + q * 1.15, z, 1, true)
					if not o or not h.frei(x + q * 1.15, z, 1.1) then sperre = true; break end
					oben = math.max(oben, o)
				end
				if sperre or h.platz() < 640 then continue end
				for q = -1, 1 do l.platte(0.5, 2.1, oben, x + q * 2.33, z, (h.z() - 0.5) * 0.06, aus(h, { c(132, 110, 86), c(120, 98, 76) }), M.WoodPlanks, "BD_Kistenholz") end
				for _, t in { -0.66, 0.66 } do h.teil(V(6.98, 0.12, 0.13), CFrame.new(x, oben + 0.05, z + t), c(140, 130, 120), M.Metal) end
			end
		end
		l.viele(71500, 60, 620, function(x: number, z: number) fleck(h, l, x, z, 1.4 + h.z() * 2.2, c(80, 92, 102), M.SmoothPlastic, 0.28) end) -- Pfützen
		l.viele(72500, 110, 480, function(x: number, z: number) fleck(h, l, x, z, 1 + h.z() * 1.6, (if h.z() < 0.5 then c(136, 130, 132) else c(94, 92, 100)):Lerp(BODEN, 0.4), M.Slate) end)
		l.viele(73500, 90, 330, function(x: number, z: number) geroell(h, l, x, z, stein, M.Slate, 3) end)
	end
	kisten(h, c(126, 116, 106), c(146, 120, 94), if h.stufe >= 3 then 200 else 10)
	if h.stufe < 3 then return end
	fuss(h, 10, 4, 12, function(p: Vector3, y: number, j: number, art: number, dreh: CFrame)
		if art < 0.3 then
			-- Splitter, die aus dem Boden wachsen
			local hoch = 0.3 + h.z() * 0.16
			h.teil(V(0.12, hoch, 0.12), CFrame.new(p.X, y + hoch * 0.36, p.Z) * dreh * CFrame.Angles((h.z() - 0.5) * 0.7, h.z() * 3, (h.z() - 0.5) * 0.7), kristall[1 + math.floor(art * 10) % 3], M.Neon)
		elseif j <= 3 then
			brocken(h, p, y, aus(h, stein), M.Slate)
		end
	end)
end

return A
