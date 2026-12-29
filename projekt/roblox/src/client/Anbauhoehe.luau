--!strict
-- Anbauhoehe: eigene Anbauten der Karten Turmarena, Mondbasis und Dachgarten (Belag am Boden, Kantenschutz an Kisten, Schutt, Laub, Moos, Fahrspuren). Anbau.luau ruft die
-- Funktion mit dem Namen der Karte auf, wenn ihr Bild einen Eintrag „anbau“ hat. Das Werkzeug erklärt shared/Bildart.luau (Anbauzeug).
local Bildart = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bildart"))

local AT = require(script.Parent.Anbauteile)

local A = {} :: Bildart.Eigenbau

local c, V = Color3.fromRGB, Vector3.new
local M = Enum.Material
local PI = math.pi
local lage, fleck, flicken, riss = AT.lage, AT.fleck, AT.flicken, AT.riss
local kisten, fuss, brocken, blatt, bueschel, aus = AT.kisten, AT.fuss, AT.brocken, AT.blatt, AT.bueschel, AT.aus

A.Turmarena = function(h: Bildart.Anbauzeug)
	local gras, laub = { c(122, 132, 84), c(138, 140, 92), c(110, 122, 80) }, { c(168, 122, 70), c(150, 104, 62), c(178, 150, 92) }
	local schutt = { c(176, 164, 140), c(172, 124, 98), c(154, 146, 128) }
	if h.stufe >= 3 then
		local l = lage(h)
		l.viele(41000, 60, 700, function(x: number, z: number, i: number) flicken(h, l, x, z, c(120, 112, 96), if i % 2 == 0 then c(140, 132, 116) else c(124, 117, 104), M.Concrete, "BD_BetonFleck") end)
		l.viele(42000, 26, 640, function(x: number, z: number) fleck(h, l, x, z, 1.4 + h.z() * 1.8, c(112, 110, 102), M.SmoothPlastic, 0.18) end)
		l.viele(43000, 40, 600, function(x: number, z: number) fleck(h, l, x, z, 0.5 + h.z() * 0.7, aus(h, gras):Lerp(c(118, 112, 98), 0.65), M.Grass) end)
		l.viele(44000, 22, 560, function(x: number, z: number) riss(h, l, x, z, c(118, 108, 90)) end)
	end
	kisten(h, c(120, 114, 102), c(158, 128, 92), if h.stufe >= 3 then 330 else 10)
	if h.stufe < 3 then return end
	fuss(h, 12, 5, 12, function(p: Vector3, y: number, j: number, art: number)
		if art < 0.36 then brocken(h, p, y, aus(h, schutt), M.Concrete) elseif art < 0.66 then blatt(h, p, y, j, aus(h, laub)) elseif j <= 3 then bueschel(h, p.X, y, p.Z, aus(h, gras)) end
	end)
end

A.Mondbasis = function(h: Bildart.Anbauzeug)
	local staub, stein = c(158, 156, 152), { c(144, 142, 138), c(128, 126, 122), c(158, 156, 151) }
	if h.stufe >= 3 then
		local l = lage(h)
		-- Flache Krater: heller Wall, dunkler Grund
		l.viele(51000, 44, 760, function(x: number, z: number)
			local r = 0.9 + h.z() * 1.9
			local oben = l.platz(x, z, r)
			if not oben then return end
			l.scheibe(r * 2, oben, x, z, c(160, 158, 154), M.Rock)
			l.scheibe(r * 1.5, oben + 0.035, x + 0.08, z + 0.06, c(126, 124, 120), M.Rock)
		end)
		-- Fahrspuren des Rovers: zwei Reihen kurzer Stollenabdrücke
		l.viele(52000, 30, 560, function(x: number, z: number)
			local w = h.z() * PI
			local oben = l.platz(x, z, 4.6)
			if not oben then return end
			for j = -4, 4 do
				for _, q in { -1, 1 } do
					local o = CFrame.new(x, 0, z) * CFrame.Angles(0, w, 0) * CFrame.new(q * 1.1, 0, j * 0.9)
					l.platte(0.62, 0.42, oben, o.X, o.Z, w, c(124, 122, 118), M.Rock)
				end
			end
		end)
		l.viele(53000, 40, 480, function(x: number, z: number) fleck(h, l, x, z, 0.8 + h.z() * 1.4, c(150, 148, 144):Lerp(c(134, 132, 128), h.z()), M.Rock) end)
	end
	kisten(h, c(136, 132, 124), c(158, 128, 92), if h.stufe >= 3 then 300 else 10)
	if h.stufe < 3 then return end
	fuss(h, 11, 5, 12, function(p: Vector3, y: number, j: number, art: number, dreh: CFrame)
		if j == 1 and art < 0.5 then
			-- Staub, der sich an der Wand gesammelt hat
			local w = h.teil(V(2.6 + h.z() * 2, 0.5, 1.1), CFrame.new(p.X, y, p.Z) * dreh, staub, M.Sand)
			h.netz(w, "wolke")
		else brocken(h, p, y, aus(h, stein), M.Rock) end
	end)
end

A.Dachgarten = function(h: Bildart.Anbauzeug)
	local moos = { c(122, 126, 88), c(134, 134, 98), c(112, 118, 80) }
	local laub = { c(176, 120, 66), c(158, 100, 58), c(188, 150, 84), c(134, 128, 78) }
	if h.stufe >= 3 then
		local l = lage(h)
		l.viele(61000, 34, 560, function(x: number, z: number, i: number) flicken(h, l, x, z, c(122, 114, 98), if i % 2 == 0 then c(138, 130, 116) else c(112, 106, 94), M.Concrete, "BD_BetonFleck") end)
		l.viele(62000, 14, 520, function(x: number, z: number) fleck(h, l, x, z, 1.2 + h.z() * 1.6, c(122, 119, 110), M.SmoothPlastic, 0.18) end)
		-- aus den Fugen wächst Gras
		for _, t in h.karte:GetDescendants() do
			if not t:IsA("BasePart") or t.Name ~= "Fuge" then continue end
			local lang = math.max(t.Size.X, t.Size.Z)
			local quer = t.Size.Z >= t.Size.X
			for i = 1, math.floor(lang / 16) do
				if h.platz() < 370 then break end
				local s = (i + h.z() * 0.8) * 16 - lang / 2 - 8
				local o = (t.CFrame * (if quer then CFrame.new((h.z() - 0.5) * 0.7, 0, s) else CFrame.new(s, 0, (h.z() - 0.5) * 0.7))).Position
				if math.abs(o.X) > h.breite / 2 - 2 or math.abs(o.Z) > h.tiefe / 2 - 2 then continue end
				local oben = l.platz(o.X, o.Z, 0.5)
				if oben then bueschel(h, o.X, oben - 0.03, o.Z, aus(h, moos)) end
			end
		end
		-- vom Wind verstreutes Laub
		l.viele(64000, 34, 310, function(x: number, z: number)
			local oben = l.platz(x, z, 1.6)
			if not oben then return end
			for j = 1, 3 do blatt(h, V(x + (h.z() - 0.5) * 2.4, 0, z + (h.z() - 0.5) * 2.4), oben - 0.03, j, aus(h, laub)) end
		end)
	end
	kisten(h, c(128, 124, 114), c(152, 122, 88), if h.stufe >= 3 then 230 else 10)
	if h.stufe < 3 then return end
	fuss(h, 11, 5, 12, function(p: Vector3, y: number, j: number, art: number)
		if art < 0.5 then blatt(h, p, y, j, aus(h, laub)) elseif art < 0.68 then brocken(h, p, y, aus(h, { c(178, 126, 100), c(170, 160, 142) }), M.Concrete) elseif j <= 4 then bueschel(h, p.X, y, p.Z, aus(h, moos)) end
	end)
end

return A
