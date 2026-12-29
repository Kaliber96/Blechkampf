--!strict
-- Anbaueis: eigene Anbauten der Karten Gletscher (Spalten im Firn, blankes Eis, Eistrümmer, Kabel) und Frostfestung (freigeschaufelte Steine, Bretter im Schnee, Holzspäne).
-- Anbau.luau ruft die Funktion mit dem Namen der Karte auf und legt danach Wehen, Schneebrocken und Trittspuren dazu. Das Werkzeug erklärt shared/Bildart.luau (Anbauzeug), die
-- Handgriffe stehen in Anbauteile.luau.
local Bildart = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bildart"))
local AT = require(script.Parent.Anbauteile)

local A = {} :: Bildart.Eigenbau

local c, V = Color3.fromRGB, Vector3.new
local M = Enum.Material
local PI = math.pi
local lage, fleck, kisten, fuss, brocken, blatt, aus = AT.lage, AT.fleck, AT.kisten, AT.fuss, AT.brocken, AT.blatt, AT.aus

-- Spalte im Boden: gezacktes Band, außen heller Bruch, innen tiefes Blau. Nur aufgelegt, niemand fällt hinein
local function spalte(h: Bildart.Anbauzeug, l: AT.Lage, x: number, z: number)
	local w = h.z() * PI * 2
	local oben = l.platz(x, z, 7)
	if not oben then return end
	x, z = x - math.cos(w) * 6, z - math.sin(w) * 6
	for j = 1, 6 do
		local a = 1.7 + h.z() * 0.6
		local nx, nz = x + math.cos(w) * a, z + math.sin(w) * a
		local breit = 0.95 - math.abs(j - 3.5) * 0.24
		l.platte(a + 0.3, breit + 0.5, oben + j * 0.007, (x + nx) / 2, (z + nz) / 2, -w, c(186, 214, 226), M.Glacier)
		l.platte(a + 0.16, breit, oben + 0.078 + j * 0.007, (x + nx) / 2, (z + nz) / 2, -w, c(74, 140, 164), M.SmoothPlastic)
		x, z = nx, nz
		w += (h.z() - 0.5) * 1.2
	end
end

A.Gletscher = function(h: Bildart.Anbauzeug)
	local FIRN = c(204, 222, 234)
	local eis = { c(150, 200, 216), c(176, 214, 226), c(196, 224, 234) }
	if h.stufe >= 3 then
		local l = lage(h)
		l.viele(81000, 70, 860, function(x: number, z: number) spalte(h, l, x, z) end)
		-- blank gefegtes Eis
		l.viele(82000, 24, 700, function(x: number, z: number) fleck(h, l, x, z, 1.2 + h.z() * 1.6, c(158, 192, 208):Lerp(FIRN, 0.3), M.Ice, 0.06) end)
		-- Eistrümmer
		l.viele(83000, 90, 560, function(x: number, z: number)
			local oben = l.platz(x, z, 1.3)
			if not oben then return end
			for j = -1, 1 do
				local g = math.min(0.26 + h.z() * 0.22, (0.57 - oben) / 1.16)
				h.teil(V(g * 1.9, g, g * 1.2), CFrame.new(x + j * 0.95, oben - 0.04 + g * 0.4, z + (h.z() - 0.5) * 1.2) * CFrame.Angles((h.z() - 0.5) * 0.3, h.z() * 6, (h.z() - 0.5) * 0.3), aus(h, eis), M.Ice)
			end
		end)
	end
	kisten(h, c(150, 158, 162), c(180, 148, 110), if h.stufe >= 3 then 420 else 90)
	if h.stufe < 3 then return end
	fuss(h, 13, 4, 330, function(p: Vector3, y: number, j: number, _art: number)
		if j <= 3 then brocken(h, p, y, aus(h, eis), M.Ice) end
	end)
end

A.Frostfestung = function(h: Bildart.Anbauzeug)
	local stein = { c(172, 170, 168), c(156, 156, 158), c(186, 182, 176) }
	if h.stufe >= 3 then
		local l = lage(h)
		-- alte Pflastersteine, die aus dem Schnee schauen
		l.viele(85000, 90, 860, function(x: number, z: number)
			local oben = l.platz(x, z, 2.4)
			if not oben then return end
			local w = h.z() * PI
			for j = -1, 1 do
				for q = 0, 1 do
					if h.z() < 0.2 then continue end
					l.platte(1.1 + h.z() * 0.3, 0.8 + h.z() * 0.2, oben, x + math.cos(w) * j * 1.5 + math.sin(w) * (q - 0.5) * 1.15, z - math.sin(w) * j * 1.5 + math.cos(w) * (q - 0.5) * 1.15, w + (h.z() - 0.5) * 0.08, aus(h, stein), M.Limestone)
				end
			end
		end)
		-- Bretter als Steg im tiefen Schnee
		l.viele(86000, 50, 700, function(x: number, z: number)
			local oben = l.platz(x, z, 2.3)
			if not oben then return end
			local w = math.floor(h.z() * 2) * PI / 2 + (h.z() - 0.5) * 0.3
			for j = -1, 1 do l.platte(3.2 + h.z() * 0.7, 0.62, oben, x + math.sin(w) * j * 0.72, z + math.cos(w) * j * 0.72, w + (h.z() - 0.5) * 0.05, aus(h, { c(164, 130, 96), c(148, 116, 86), c(176, 144, 108) }), M.WoodPlanks, "BD_Kistenholz") end
		end)
		-- zertretener, schmutziger Schnee
		l.viele(87000, 60, 560, function(x: number, z: number) fleck(h, l, x, z, 1.2 + h.z() * 2, c(200, 200, 204), M.Snow) end)
	end
	kisten(h, c(136, 134, 132), c(150, 118, 86), if h.stufe >= 3 then 460 else 90)
	if h.stufe < 3 then return end
	fuss(h, 15, 4, 330, function(p: Vector3, y: number, j: number, art: number)
		if art < 0.45 then brocken(h, p, y, aus(h, stein), M.Slate) elseif art < 0.7 then blatt(h, p, y, j, aus(h, { c(178, 146, 108), c(156, 122, 88) })) end
	end)
end

return A
