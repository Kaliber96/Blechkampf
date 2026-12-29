--!strict
-- Anbaulava: eigene Anbauten der Karten Lavagrube (Gleise, geflickter Hallenboden, Ölflecken, Schlacke) und Vulkankrater (Felstrümmer, Krustenschollen, Schwefel).
-- Um jede Lavaader am Boden liegt dunkle erkaltete Kruste: Die Glut sticht heraus und ist gut zu erkennen.
-- Anbau.luau ruft die Funktion mit dem Namen der Karte auf und legt danach Trittspuren dazu. Das Werkzeug erklärt shared/Bildart.luau (Anbauzeug), die Handgriffe stehen in Anbauteile.luau.
local Bildart = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bildart"))
local AT = require(script.Parent.Anbauteile)

local A = {} :: Bildart.Eigenbau

local c, V = Color3.fromRGB, Vector3.new
local M = Enum.Material
local PI = math.pi
local lage, fleck, flicken, kisten, fuss, brocken, aus = AT.lage, AT.fleck, AT.flicken, AT.kisten, AT.fuss, AT.brocken, AT.aus

-- Kruste um jede Lavaader: dunkle, flache Platten zu beiden Seiten, etwas tiefer als die Glut, und auf jedem Knick ein Brocken.
-- So ist es ein Riss in erkalteter Lava und keine nackte gezackte Linie, die wie ein Blitz aussähe
local function kruste(h: Bildart.Anbauzeug, platten: { Color3 }, farben: { Color3 }, stoff: Enum.Material, bis: number)
	h.saat(91000)
	local nr, l = 0, lage(h)
	for _, t in h.karte:GetDescendants() do
		if not t:IsA("BasePart") or t.Name ~= "Lavaader" then continue end
		if h.platz() < bis or not h.weiter() then return end
		local g, oben = t.Size, t.Position.Y + t.Size.Y / 2
		for _, s in { -1, 1 } do
			nr += 1
			local hoch = math.max(oben - 0.01 - (nr % 4) * 0.005, 0.034) -- jede ein wenig anders hoch, sonst flimmern sie, wo sie sich überlappen
			local tief = 0.8 + h.z() * 0.5
			local p = (t.CFrame * CFrame.new((h.z() - 0.5) * 0.4, 0, s * (g.Z / 2 + tief / 2 + 0.01))).Position
			local dreh, f = (h.z() - 0.5) * 0.08, aus(h, platten)
			local grund = l.platz(p.X, p.Z, 0.05, true) -- liegt dort schon ein Fleck darüber?
			if hoch < oben and grund and grund - 0.04 < hoch and h.frei(p.X, p.Z, 0.7) then h.teil(V(g.X * 0.98, hoch, tief), CFrame.new(p.X, hoch / 2 + 0.003, p.Z) * t.CFrame.Rotation * CFrame.Angles(0, dreh, 0), f, stoff) end
		end
		if h.z() < 0.9 then
			local e = (t.CFrame * CFrame.new(g.X / 2, 0, (h.z() - 0.5) * 0.3)).Position
			local d, dreh, f, hoch = 0.5 + h.z() * 0.3, h.z() * 6, aus(h, farben), oben + 0.08 + h.z() * 0.08
			if h.frei(e.X, e.Z, 0.6) then h.teil(V(d * 1.25, hoch, d), CFrame.new(e.X, hoch / 2 + 0.004, e.Z) * CFrame.Angles(0, dreh, 0), f, stoff) end
		end
	end
end

-- Gleis: Schwellen und zwei Schienen, längs der langen Gasse. Wo etwas im Weg steht, ist es unterbrochen
local function gleis(h: Bildart.Anbauzeug, l: AT.Lage, z: number, bis: number)
	local FELD = 5.2
	for i = 1, math.floor((h.breite - 12) / FELD) do
		if h.platz() < bis or not h.weiter() then return end
		local x = -h.breite / 2 + 6 + (i - 0.5) * FELD
		if not h.frei(x - 1.7, z, 1.9) or not h.frei(x + 1.7, z, 1.9) then continue end
		for j = -1, 1, 2 do
			local oben = l.platz(x + j * 1.3, z, 1.3, true)
			if oben then l.platte(0.62, 3, oben, x + j * 1.3, z, (h.z() - 0.5) * 0.06, aus(h, { c(124, 102, 82), c(110, 92, 76), c(132, 112, 92) }), M.Wood) end
		end
		for _, s in { -1, 1 } do h.teil(V(FELD - 0.03, 0.34, 0.15), CFrame.new(x, 0.17, z + s * 0.95), c(150, 134, 118), M.Metal) end
	end
end

A.Lavagrube = function(h: Bildart.Anbauzeug)
	local schlacke = { c(122, 104, 92), c(138, 118, 104), c(108, 92, 82) }
	kruste(h, { c(84, 74, 68), c(92, 80, 72), c(76, 68, 63) }, schlacke, M.Rock, if h.stufe >= 3 then 700 else 90)
	if h.stufe >= 3 then
		local l = lage(h)
		gleis(h, l, -57.4, 540)
		gleis(h, l, 57.4, 390)
		-- eingelassene Stahlplatten, Ruß und Öl
		l.viele(92000, 24, 340, function(x: number, z: number) flicken(h, l, x, z, c(120, 106, 94), c(154, 142, 128), M.DiamondPlate, "BD_Riffel") end)
		l.viele(93000, 24, 290, function(x: number, z: number) fleck(h, l, x, z, 1 + h.z() * 1.6, c(104, 92, 83), M.Concrete, 0.05) end)
	end
	kisten(h, c(128, 112, 98), c(150, 122, 94), if h.stufe >= 3 then 130 else 40)
	if h.stufe < 3 then return end
	fuss(h, 15, 4, 20, function(p: Vector3, y: number, _j: number, art: number)
		if art < 0.7 then brocken(h, p, y, aus(h, schlacke), M.Rock) else
			-- lose Ofenziegel
			h.teil(V(0.62, 0.24, 0.32), CFrame.new(p.X, y + 0.13, p.Z) * CFrame.Angles(0, h.z() * 6, 0), aus(h, { c(172, 128, 98), c(160, 116, 90), c(182, 146, 116) }), M.Brick)
		end
	end)
end

A.Vulkankrater = function(h: Bildart.Anbauzeug)
	local stein = { c(140, 124, 112), c(124, 108, 98), c(156, 140, 126) }
	kruste(h, { c(86, 78, 72), c(94, 84, 77), c(78, 71, 66) }, stein, M.Rock, if h.stufe >= 3 then 700 else 80)
	if h.stufe >= 3 then
		local l = lage(h)
		-- Krustenschollen: flache Platten erstarrter Lava, dicht nebeneinander
		l.viele(95000, 34, 610, function(x: number, z: number)
			local oben = l.platz(x, z, 2.6)
			if not oben then return end
			local dreh = h.z() * PI
			for j = 0, 4 do
				local a = dreh + j / 5 * PI * 2
				l.platte(1.5 + h.z() * 0.5, 1.1 + h.z() * 0.3, oben, x + math.cos(a) * 1.35, z - math.sin(a) * 1.35, a + PI / 2, aus(h, { c(126, 112, 102), c(136, 120, 108), c(118, 104, 96) }), M.Basalt)
			end
		end)
		l.viele(96000, 18, 560, function(x: number, z: number) fleck(h, l, x, z, 0.9 + h.z() * 1.3, c(190, 168, 104), M.Sand) end) -- Schwefel
		-- Felstrümmer
		l.viele(97000, 50, 440, function(x: number, z: number)
			local oben = l.platz(x, z, 1.3)
			if not oben then return end
			for j = -1, 1 do
				local g = math.min(0.26 + h.z() * 0.22, (0.57 - oben) / 1.16)
				local p = h.teil(V(g * 1.9, g, g * 1.2), CFrame.new(x + j * 0.95, oben - 0.04 + g * 0.4, z + (h.z() - 0.5) * 1.2) * CFrame.Angles((h.z() - 0.5) * 0.3, h.z() * 6, (h.z() - 0.5) * 0.3), aus(h, stein), M.Rock)
				h.netz(p, "fels")
			end
		end)
	end
	-- Latten nur an die Holzkisten, nicht an die Felsen
	local holz: { BasePart } = {}
	for _, t in h.bloecke do
		if t.Name == "Kiste" and t.Material == M.WoodPlanks then table.insert(holz, t) end
	end
	local g = table.clone(h)
	g.bloecke = holz
	kisten(g, c(150, 140, 126), c(168, 138, 106), if h.stufe >= 3 then 150 else 40)
	if h.stufe < 3 then return end
	fuss(h, 13, 4, 20, function(p: Vector3, y: number, _j: number, _art: number) brocken(h, p, y, aus(h, stein), M.Rock) end)
end

return A
