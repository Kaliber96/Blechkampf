--!strict
-- Einrichtung der begehbaren Räume, Teil 2: Gletscher, Wüstenfort, Lavagrube, Dachgarten, Containerhafen, Kristallhöhle.
-- Maße und Regeln wie in Innenbild1.luau: Boden = 0, Wand = z 0, +Z in den Raum; höchstens 3 tief, damit in der Mitte 16 × 16 Studs frei bleiben.
local Zg = require(script.Parent.Innenzeug)
local M = Enum.Material
local c = Color3.fromRGB
local PI = math.pi
local K, S, R, Q, B, T = Zg.K, Zg.S, Zg.R, Zg.Q, Zg.B, Zg.T

type Einrichtung = { blick: () -> (), gegen: () -> (), mitte: (() -> ())? }
local E: { [string]: Einrichtung } = {}

-- Tisch mit zwei Wangen unter dem Fenster
local function tisch(f: Color3, m: Enum.Material, bein: Color3, bm: Enum.Material)
	K(7.4, 0.4, 2.1, 0, 2.3, 1.3, f, m)
	for _, x in { -3.2, 3.2 } do K(0.6, 2.3, 1.8, x, 0, 1.3, bein, bm) end
end
-- Regal: zwei Wangen, drei Bretter
local function regal(x: number, f: Color3, m: Enum.Material)
	for _, u in { -1, 1 } do K(0.35, 6.6, 1.6, x + u * 1.3, 0, 0.8, f, m) end
	for i = 0, 2 do K(2.4, 0.35, 1.6, x, 0.5 + i * 2.2, 0.8, f, m) end
end

-- ---------- Gletscher ----------
local BRAUN, BRAUNH, SCHNEE, EIS = c(136, 96, 66), c(188, 142, 98), c(240, 246, 252), c(168, 216, 240)
E.mammut = {
	-- ein ganzes Mammut aus dem Eis: Fell, Rüssel, zwei riesige Stoßzähne
	blick = function()
		K(12, 1, 2.9, 0, 0, 1.45, EIS, M.Ice)
		local fell, felld = c(142, 92, 62), c(110, 70, 48)
		Zg.schmuck(true)
		R(0.3, 10, 0, 5.5, 0.15, EIS, M.Ice)
		Zg.schmuck(false)
		K(7.4, 4.6, 1.8, 0, 3.4, 0.9, fell, M.Wood)
		K(5.4, 1.4, 1.6, 0, 8, 0.8, fell, M.Wood)
		B(3.4, 0, 6.8, 1.2, felld)
		for _, u in { -1, 1 } do
			K(1.8, 2.6, 1.8, u * 2.7, 1, 1, felld, M.Wood)
			K(1.6, 2.6, 0.4, u * 2.3, 5.4, 1.9, felld, M.Wood, nil, nil, u * 0.25)
			B(0.55, u * 0.95, 7.4, 2.65, c(30, 26, 30))
			T(u * 1.1, 5.4, 2.1, u * 2.6, 3.4, 2.4, 0.65, c(246, 236, 210), nil, true)
			T(u * 2.5, 3.3, 2.5, u * 3.6, 5.4, 2.5, 0.45, c(246, 236, 210), nil, true)
		end
		for i = 0, 2 do S(1.6, 1.35 - i * 0.26, 0, 4.8 - i * 1.5, 2.3, fell) end
	end,
	gegen = function()
		tisch(BRAUNH, M.WoodPlanks, BRAUN, M.Wood)
		regal(-6.4, BRAUN, M.Wood)
		K(2.4, 2, 2.2, 6.4, 0, 1.3, BRAUNH, M.WoodPlanks)
		for _, x in { 5.9, 6.7 } do
			Zg.fein(x > 6)
			T(x, 2, 1.2, x + 0.2, 6.6, 0.5, 0.3, BRAUN, M.Wood)
		end
		Zg.fein(false)
	end,
}
E.ofenstube = {
	-- großer runder Kachelofen mit Bank und offenem Feuer
	blick = function()
		K(9, 1.3, 2.9, 0, 0, 1.45, SCHNEE, M.Cobblestone)
		K(5.4, 5.2, 2.5, 0, 1.3, 1.3, c(70, 142, 156))
		K(6, 0.5, 2.8, 0, 6.5, 1.4, SCHNEE)
		K(3.8, 2.2, 2, 0, 7, 1.1, c(70, 142, 156))
		Zg.schmuck(true)
		K(4.4, 0.4, 2.3, 0, 9.2, 1.2, SCHNEE)
		Zg.schmuck(false)
		K(2.8, 2.4, 0.3, 0, 1.6, 2.55, c(48, 40, 44))
		K(2, 1.3, 0.3, 0, 1.7, 2.7, c(255, 150, 54), M.Neon)
		for _, u in { -1, 1 } do
			for i = 0, 1 do K(1, 1, 0.15, u * 2, 2 + i * 2.4, 2.6, c(236, 206, 130)) end
			K(1.8, 0.4, 2.6, u * 3.6, 1.3, 1.45, BRAUNH, M.WoodPlanks)
			-- Holzstapel
			for i = 0, 2 do R(2.4, 1.5, u * (6.2 + (i % 2) * 0.75 - (if i == 2 then 0.35 else 0)), if i == 2 then 2 else 0.75, 1.3, BRAUN, M.Wood) end
		end
	end,
	gegen = function()
		-- breites Sofa mit Decken, Stehlampe ohne Licht, Schrank
		K(7.4, 1.5, 2.4, 0, 0, 1.4, c(196, 80, 66), M.Leather)
		K(7.4, 1.3, 0.7, 0, 1.5, 0.45, c(196, 80, 66), M.Leather)
		for _, x in { -3.3, 3.3 } do K(0.8, 2.2, 2.4, x, 0, 1.4, c(166, 62, 54), M.Leather) end
		K(1.6, 1.2, 0.5, -1.5, 1.5, 1.1, SCHNEE, M.Leather)
		K(1.6, 1.2, 0.5, 1.5, 1.5, 1.1, c(72, 130, 150), M.Leather)
		K(2.8, 6.8, 1.7, -6.4, 0, 0.85, BRAUN, M.Wood)
		Zg.fein(true)
		for i = 0, 1 do K(2.2, 2.7, 0.2, -6.4, 0.6 + i * 3.1, 1.75, BRAUNH, M.WoodPlanks) end
		Zg.fein(false)
		S(0.4, 1.8, 6.4, 0, 1.4, BRAUN, M.Wood)
		S(4.8, 0.35, 6.4, 0.4, 1.4, BRAUN, M.Wood)
		S(1.7, 2.2, 6.4, 5, 1.4, c(250, 226, 170), M.Leather)
	end,
}

-- ---------- Wüstenfort ----------
local LEHM, LEHMH, TUERKIS, ROT, OCKER = c(214, 160, 106), c(238, 202, 150), c(46, 150, 156), c(196, 70, 54), c(232, 172, 72)
E.webstuhl = {
	-- Webstuhl über die ganze Wand, darin ein halb fertiger Teppich in kräftigen Streifen
	blick = function()
		for _, x in { -5.2, 5.2 } do K(0.8, 10, 1.6, x, 0, 1, c(120, 76, 46), M.Wood) end
		K(12, 0.9, 1.2, 0, 9.2, 1, c(120, 76, 46), M.Wood)
		Q(9.8, 1, 0, 1.1, 1.3, c(158, 104, 62), M.Wood)
		local f = { ROT, OCKER, TUERKIS, LEHMH, ROT, OCKER }
		for i = 0, 5 do K(9, 0.95, 0.4, 0, 1.4 + i * 0.95, 1, f[i + 1], M.Carpet) end
		for i = -1, 1 do
			K(1.6, 1.6, 0.5, i * 2.9, 3, 1, LEHMH, M.Carpet, nil, nil, PI / 4)
		end
		for i = -1.5, 1.5 do K(0.12, 2.2, 0.12, i * 2.6, 7.05, 1, LEHMH) end
		K(9.6, 0.4, 0.6, 0, 7.3, 1.2, c(158, 104, 62), M.Wood)
		K(5, 1.4, 1.4, 0, 0, 2.2, c(158, 104, 62), M.Wood)
	end,
	gegen = function()
		-- Garnrollen links, Teppichrollen rechts, Bank
		for i = 0, 2 do
			S(1.9, 1.7, -7 + i % 2 * 1.5, if i == 2 then 1.9 else 0, 1.2, ({ ROT, TUERKIS, OCKER })[i + 1], M.Carpet)
		end
		for i = 0, 2 do S(5.6 - i * 0.4, 0.95, 5.4 + i * 0.95, 0, 0.8 + (i % 2) * 0.5, ({ TUERKIS, LEHMH, ROT, OCKER })[i + 1], M.Carpet, -0.06) end
		K(7.4, 1.5, 2, 0, 0, 1.1, LEHM, M.Sandstone)
		Zg.fein(true)
		for i = -1, 1 do K(2.1, 0.5, 1.7, i * 2.4, 1.5, 1.1, ({ OCKER, ROT, TUERKIS })[i + 2], M.Carpet) end
		Zg.fein(false)
	end,
	mitte = function()
		for _, u in { -1, 1 } do K(3, 0.1, 5, u * 7.5, 10.4, 0, if u < 0 then TUERKIS else ROT, M.Carpet) end
	end,
}
E.brunnen = {
	-- Wasserspiel: aus der bunt gekachelten Wand fällt Wasser in drei Becken
	blick = function()
		K(11, 9, 0.5, 0, 0, 0.25, TUERKIS)
		K(8, 6.5, 0.6, 0, 1.5, 0.35, LEHMH, M.Sandstone)
		K(12, 1, 1, 0, 9, 0.5, LEHM, M.Sandstone)
		for i = 0, 2 do
			local b, y, t = 3.4 + i * 2.6, 5.4 - i * 2.2, 1.6 + i * 0.45
			K(b, 0.8, t, 0, y - 0.2, t / 2 + 0.3, LEHM, M.Sandstone)
			K(b - 0.8, 0.12, t - 0.5, 0, y + 0.6, t / 2 + 0.3, c(96, 208, 226))
			Zg.klar(K(b * 0.45, 2, 0.25, 0, y - (if i == 2 then 0.8 else 1.6), t + 0.35, c(150, 226, 240)), 0.25)
		end
		K(1.6, 1.4, 0.8, 0, 7, 0.8, OCKER)
		K(9.6, 1, 2.6, 0, 0, 1.6, TUERKIS)
		for _, u in { -1, 1 } do
			S(2, 1.8, u * 6.8, 0, 1.2, LEHM, M.Sandstone)
			for j = -1, 1, 2 do T(u * 6.8, 1.9, 1.2, u * 6.8 + j * 0.9, 5, 1 + math.abs(j) * 0.5, 0.45, c(86, 150, 84)) end
		end
	end,
	gegen = function()
		K(7.4, 1.4, 2.2, 0, 0, 1.2, LEHM, M.Sandstone)
		for i = -1, 1 do K(2.2, 0.5, 1.9, i * 2.4, 1.4, 1.2, ({ ROT, LEHMH, ROT })[i + 2], M.Carpet) end
		for _, u in { -1, 1 } do
			S(1.6, 1.9, u * 6.4, 0, 1.3, c(196, 108, 66))
			S(1.4, 1.4, u * 6.4, 1.6, 1.3, c(196, 108, 66))
			S(0.7, 0.8, u * 6.4, 3, 1.3, c(196, 108, 66))
			K(2.6, 3.4, 0.2, u * 6.4, 5, 0.2, if u < 0 then TUERKIS else ROT, M.Carpet)
		end
	end,
}

-- ---------- Lavagrube ----------
local BASALT, EISEN, EISENH, GLUT, GLUTR = c(96, 82, 84), c(76, 74, 84), c(158, 156, 168), c(255, 158, 58), c(255, 98, 42)
E.schmiede = {
	-- Esse unter einem großen Abzug, davor ein Amboss mit glühender Klinge und ein Hammer
	blick = function()
		K(8, 2.6, 2.8, 0, 0, 1.4, BASALT, M.Basalt)
		K(6.4, 0.6, 1.9, 0, 2.6, 1.3, GLUTR, M.Neon)
		for i = -1, 1 do B(1.2, i * 1.9, 3.1, 1.2 + (i % 2) * 0.4, if i % 2 == 0 then c(66, 54, 56) else GLUT, if i % 2 == 0 then M.Rock else M.Neon) end
		for _, x in { -3.7, 3.7 } do K(0.8, 3.4, 2.4, x, 2.6, 1.3, BASALT, M.Basalt) end
		K(9, 1, 2.9, 0, 6, 1.45, EISEN, M.Metal)
		K(7, 1.4, 2.4, 0, 7, 1.2, EISEN, M.Metal)
		K(4, 2.4, 1.9, 0, 8.4, 1, EISEN, M.Metal)
		-- Amboss links, Hammer rechts
		S(1.6, 1.8, -6.2, 0, 1.5, c(120, 84, 60), M.Wood)
		K(1.1, 0.8, 1, -6.2, 1.6, 1.5, EISENH, M.Metal)
		K(3, 0.8, 1.3, -6.2, 2.4, 1.5, EISENH, M.Metal)
		K(2.6, 0.2, 0.4, -6, 3.2, 1.5, GLUT, M.Neon)
		T(6.2, 0, 1.6, 6.2, 4.6, 0.8, 0.4, c(120, 84, 60), M.Wood)
		K(2.4, 1.4, 1.4, 6.2, 4.2, 0.9, EISENH, M.Metal)
	end,
	gegen = function()
		K(7.4, 2.4, 2, 0, 0, 1.1, BASALT, M.Basalt)
		K(7.4, 0.3, 2.2, 0, 2.4, 1.1, EISEN, M.Metal)
		Zg.fein(true)
		K(3, 0.25, 0.5, -1, 2.7, 1.1, EISENH, M.Metal, nil, 0.3)
		Zg.fein(false)
		S(3, 2.4, -6.4, 0, 1.4, c(120, 84, 60), M.Wood)
		Zg.fein(true)
		S(0.2, 2, -6.4, 2.85, 1.4, c(80, 140, 160))
		Zg.fein(false)
		K(2.8, 4.4, 0.3, 6.4, 3.4, 0.2, c(120, 84, 60), M.Wood)
		Zg.fein(true)
		for i = 0, 1 do
			K(0.3, 3, 0.3, 5.8 + i * 1.2, 3.8, 0.5, EISENH, M.Metal)
			K(0.8, 0.7, 0.4, 5.8 + i * 1.2, 6.6, 0.5, EISEN, M.Metal)
		end
		Zg.fein(false)
		K(2.6, 2, 2, 6.4, 0, 1.2, BASALT, M.Basalt)
	end,
}
E.glutkern = {
	-- Glutkern: eine Kugel aus Lava in drei Greifern, Kühlrohre laufen in den Boden
	blick = function()
		Zg.schmuck(true)
		R(0.4, 9.6, 0, 5.3, 0.2, EISEN, M.Metal)
		Zg.schmuck(false)
		R(1.2, 7.4, 0, 5.3, 0.6, c(48, 40, 44), M.Metal)
		B(3.9, 0, 5.3, 1, GLUTR, M.Neon)
		for i = 0, 2 do -- drei Greifer von oben
			local w = PI / 6 + i * PI / 3
			local x, y = math.cos(w), math.sin(w)
			T(x * 4.6, 5.3 + y * 4.6, 0.8, x * 2.5, 5.3 + y * 2.5, 2.2, 0.9, EISENH, M.Metal)
			T(x * 2.7, 5.3 + y * 2.7, 2.2, x * 1.2, 5.3 + y * 1.2, 2.6, 0.6, c(214, 146, 70), M.Metal)
		end
		K(7, 1, 2.8, 0, 0, 1.4, BASALT, M.Basalt)
		for _, u in { -1, 1 } do
			for j = 0, 1 do
				S(7.4 - j * 1.4, 1.1, u * (5.6 + j * 1.5), 0, 1, if j == 0 then EISENH else c(214, 146, 70), M.Metal)
				S(0.5, 1.5, u * (5.6 + j * 1.5), 2.4, 1, EISEN, M.Metal)
			end
		end
	end,
	gegen = function()
		K(7.6, 2.5, 2, 0, 0, 1.1, EISEN, M.Metal)
		Zg.fein(true)
		for i = -1, 1, 2 do S(0.4, 0.7, i * 2, 2.7, 1.2, ({ GLUT, c(230, 80, 60), GLUT })[i + 2]) end
		Zg.fein(false)
		for _, u in { -1, 1 } do
			K(2.8, 6.8, 1.8, u * 6.4, 0, 0.9, BASALT, M.Basalt)
			R(0.35, 1.5, u * 6.4, 5, 1.9, c(250, 240, 220))
			Zg.fein(true)
			K(0.2, 0.8, 0.2, u * 6.4, 4.9, 2.05, c(230, 80, 60), nil, nil, nil, u * 0.6)
			Zg.fein(false)
			Zg.fein(true)
			for i = 0, 0 do K(2, 0.6, 0.2, u * 6.4, 1.8 + i * 1, 1.85, GLUT, M.Neon) end
			Zg.fein(false)
		end
	end,
}

-- ---------- Dachgarten ----------
local GRUEN, GRUENH, HOLZ, TOPF = c(78, 146, 78), c(128, 190, 96), c(166, 118, 76), c(204, 112, 78)
E.riesenblume = {
	-- eine Sonnenblume, viel größer als jeder Roboter, in einem Pflanzkübel
	blick = function()
		K(8, 1.9, 2.8, 0, 0, 1.4, HOLZ, M.WoodPlanks)
		S(4.4, 0.8, 0, 2, 1.1, GRUEN)
		for i = 0, 8 do
			local w = i * PI / 4.5
			K(1.9, 2.6, 0.4, math.cos(w) * 2.75, 6.3 - 1.3 + math.sin(w) * 2.75, 1.1 + (i % 2) * 0.2, if i % 2 == 0 then c(255, 204, 60) else c(250, 176, 46), nil, nil, nil, w - PI / 2)
		end
		R(0.9, 4, 0, 6.3, 1.4, c(120, 76, 48))
		for _, u in { -1, 1 } do
			K(3.2, 1.5, 0.35, u * 1.9, 2.6, 1.2, GRUENH, nil, nil, nil, u * 0.5)
			S(1.8, 2, u * 6, 0, 1.3, TOPF)
			S(2.6, 0.9, u * 6, 1.6, 1.3, GRUEN)
			for i = 0, 0 do B(1.6, u * 6 + i * 0.6, 4.6 + i * 0.3, 1.2, if u < 0 then c(255, 128, 150) else c(176, 140, 240)) end
		end
	end,
	gegen = function()
		tisch(HOLZ, M.WoodPlanks, c(120, 84, 58), M.Wood)
		K(2.8, 6, 1.6, -6.4, 0, 0.8, c(90, 160, 200), M.WoodPlanks)
		S(2.4, 2, 6.3, 0, 1.4, c(90, 160, 200), M.Metal)
	end,
}
E.imkerei = {
	-- ein goldener Bienenkorb bis unter die Decke, eine dicke Biene, Honiggläser
	blick = function()
		K(8.4, 1.2, 2.8, 0, 0, 1.4, HOLZ, M.WoodPlanks)
		for i, d in { 5.2, 6, 6, 5.4, 4.2, 2.6 } do K(d, 1.35, math.min(d * 0.5, 2.7), 0, 1.2 + (i - 1) * 1.35, 1.35, if i % 2 == 0 then c(236, 172, 62) else c(250, 200, 92)) end
		R(0.4, 1.7, 0, 3.6, 2.75, c(92, 58, 40))
		for _, u in { -1, 1 } do
			S(2.2, 2.4, u * 6.2, 0, 1.4, c(255, 178, 48))
			S(0.5, 2.5, u * 6.2, 2.2, 1.4, c(250, 246, 236))
			if u < 0 then continue end
			local x, y = u * 4.6, 6.6 + u * 0.8
			K(1.6, 1.3, 1.3, x, y, 1.4, c(255, 206, 70))
			K(0.4, 1.4, 1.4, x + u * 0.2, y - 0.05, 1.4, c(54, 44, 44))
			B(1.1, x - u * 1.1, y + 0.7, 1.4, c(54, 44, 44))
			Zg.fein(true)
			K(0.9, 1.3, 0.12, x + 0.2 * u, y + 1.2, 1.4, c(214, 238, 248), nil, nil, nil, u * -0.4)
			Zg.fein(false)
		end
	end,
	gegen = function()
		K(7.4, 2.4, 2, 0, 0, 1.1, HOLZ, M.WoodPlanks)
		Zg.fein(true)
		for i = -1, 1 do S(0.9, 1, i * 2.2, 2.4, 1.1, if i % 2 == 0 then c(255, 178, 48) else c(236, 146, 40)) end
		Zg.fein(false)
		for _, u in { -1, 1 } do
			-- Bienenkästen in drei Farben
			for i = 0, 2 do K(2.6, 1.7, 2, u * 6.4, 0.4 + i * 1.8, 1.2, ({ c(90, 160, 200), c(250, 246, 236), c(255, 206, 70) })[(i + (u + 1) // 2) % 3 + 1], M.WoodPlanks) end
			K(3, 0.4, 2.3, u * 6.4, 5.8, 1.25, c(150, 154, 158), M.Metal)
		end
	end,
}

-- ---------- Containerhafen ----------
local BLAU, KREIDE, HROT = c(66, 124, 164), c(240, 236, 224), c(206, 84, 64)
E.fischhalle = {
	-- ein Fisch, zehn Studs lang, liegt auf einem Berg aus Eis
	blick = function()
		K(12, 2.2, 2.8, 0, 0, 1.4, BLAU, M.WoodPlanks)
		K(11.4, 0.6, 2.4, 0, 2.2, 1.4, c(214, 240, 250), M.Ice)
		for i = 0, 2 do K(1.6, 1.1, 1.2, -4.6 + i * 4.4, 2.6, 1.9, c(228, 246, 252), M.Ice, 0.4, i * 0.7, 0.3) end
		local f, h = c(92, 152, 184), c(222, 230, 232)
		K(5.6, 2.9, 1.7, 0.2, 4.6, 1.2, f)
		K(5, 1.1, 1.75, 0.2, 4, 1.25, h)
		K(1.8, 2.2, 1.5, -3.2, 4.8, 1.2, f)
		K(1.1, 1.2, 1.2, -4.5, 5, 1.2, h)
		K(2, 1.7, 1.2, 3.8, 5.1, 1.2, f)
		for _, u in { -1, 1 } do K(2.6, 1, 0.5, 5.5, 5.4 + u * 0.9, 1.2, c(66, 124, 164), nil, nil, nil, u * 0.7) end
		K(2.6, 1.6, 0.4, 0.4, 7.2, 1.2, c(66, 124, 164), nil, nil, nil, -0.25)
		Zg.fein(true)
		K(1.7, 0.9, 0.4, -0.6, 5.2, 2.2, c(66, 124, 164), nil, nil, nil, -0.4)
		Zg.fein(false)
		R(0.3, 0.9, -3.4, 6.1, 2, KREIDE)
		Zg.fein(true)
		R(0.4, 0.45, -3.4, 6.1, 2.05, c(34, 34, 44))
		Zg.fein(false)
		Zg.schmuck(true)
		K(12, 1, 0.4, 0, 9, 0.3, HROT, M.WoodPlanks)
		Zg.schmuck(false)
	end,
	gegen = function()
		K(7.4, 2.4, 2, 0, 0, 1.1, KREIDE, M.WoodPlanks)
		for i = -1, 1 do
			Zg.fein(true)
			K(1.9, 0.5, 0.9, i * 2.3, 2.4, 1.1, ({ c(240, 146, 110), c(170, 196, 204), c(240, 146, 110) })[i + 2])
			Zg.fein(false)
		end
		for i = 0, 2 do K(2.6, 1.5, 2.2, -6.4, i * 1.6, 1.3, ({ BLAU, HROT, KREIDE })[i + 1], M.WoodPlanks) end
		for _, u in { -1, 1 } do K(0.35, 6.6, 0.5, 6.4 + u * 1.2, 0, 0.5, c(150, 108, 72), M.Wood) end
		for i = 0, 1 do K(2.8, 0.25, 0.3, 6.4, 2.2 + i * 3, 0.6, c(150, 108, 72), M.Wood) end
		Zg.fein(true)
		for i = -1, -1 do B(1.1, 6.4 + i * 0.6, 3 + i * 0.3, 1, ({ HROT, KREIDE, c(255, 196, 70) })[i + 2]) end
		Zg.fein(false)
	end,
}
E.schraube = {
	-- Schiffsschraube aus Messing: fünf Blätter, größer als die Tür
	blick = function()
		K(9, 1.2, 2.8, 0, 0, 1.4, c(150, 108, 72), M.Wood)
		for _, x in { -2.4, 2.4 } do K(1.1, 2.6, 2.2, x, 1, 1.3, c(150, 108, 72), M.Wood) end
		local me, mh = c(214, 152, 66), c(240, 188, 98)
		for i = 0, 4 do
			local w = PI / 2 + i * 2 * PI / 5
			K(2.4, 3.4, 0.5, math.cos(w) * 2.5, 5.7 - 1.7 + math.sin(w) * 2.5, 1.3, me, M.Metal, nil, nil, w - PI / 2 + 0.25)
			R(0.5, 2.5, math.cos(w) * 3.4, 5.7 + math.sin(w) * 3.4, 1.3, mh, M.Metal)
		end
		R(2.2, 2.3, 0, 5.7, 1.4, mh, M.Metal)
		for _, u in { -1, 1 } do
			-- Anker und Taurolle
			S(1.3, 2.6, u * 6.4, 0, 1.4, c(214, 184, 130))
			K(0.6, 4.4, 0.5, u * 6.6, 3.2, 0.5, BLAU, M.Metal)
			K(2, 0.5, 0.5, u * 6.6, 6.8, 0.5, BLAU, M.Metal)
			for _, v in { -1, 1 } do T(u * 6.6, 3.4, 0.5, u * 6.6 + v * 1.2, 4.5, 0.5, 0.5, BLAU, M.Metal) end
		end
	end,
	gegen = function()
		tisch(c(178, 130, 88), M.WoodPlanks, BLAU, M.Metal)
		for _, u in { -1, 1 } do
			-- Rettungsringe über Fässern
			S(2.9, 2.2, u * 6.4, 0, 1.4, if u < 0 then BLAU else HROT, M.Metal)
			R(0.4, 2.8, u * 6.4, 5.7, 0.2, if u < 0 then HROT else KREIDE)
			Zg.fein(true)
			R(0.5, 1.5, u * 6.4, 5.7, 0.25, BLAU)
			Zg.fein(false)
		end
	end,
}

-- ---------- Kristallhöhle ----------
local FELS, GRUBE, KVIO, KTUE, KROS = c(116, 98, 138), c(140, 98, 70), c(190, 116, 255), c(96, 226, 236), c(255, 128, 214)
local function kristall(x: number, y: number, z: number, h: number, d: number, f: Color3, rz: number, rx: number?)
	K(d, h, d, x, y, z, f, M.Neon, rx, 0, rz)
end
E.lore = {
	-- Lore, bis oben voll mit leuchtenden Kristallen, auf Schienen vor dem Stollen
	blick = function()
		K(12, 0.5, 2.9, 0, 0, 1.45, FELS, M.Rock)
		for _, z in { 0.7, 2.3 } do K(12, 0.4, 0.35, 0, 0.7, z, c(150, 150, 166), M.Metal) end
		Zg.fein(true)
		for i = -1, 1 do K(0.8, 0.25, 2.6, i * 4.4, 0.5, 1.5, GRUBE, M.Wood) end
		Zg.fein(false)
		K(7, 2.9, 2.2, 0, 2.2, 1.5, c(94, 100, 122), M.Metal)
		K(7.6, 0.6, 2.7, 0, 4.9, 1.5, c(214, 146, 70), M.Metal)
		for _, x in { -2.2, 2.2 } do
			R(0.5, 1.9, x, 1.9, 2.7, c(214, 146, 70), M.Metal)
			Zg.fein(true)
			K(0.5, 2.7, 0.2, x, 2.2, 2.65, c(214, 146, 70), M.Metal)
			Zg.fein(false)
		end
		for i, k in { { -2.6, 2.6, 1, KVIO, 0.35 }, { -0.9, 4, 1.4, KTUE, 0.12 }, { 0.8, 4.4, 1.4, KROS, -0.08 }, { 2.4, 2.4, 0.9, KTUE, -0.4 } } do
			kristall(k[1] :: number, 5, 1.3 + (i % 2) * 0.4, k[2] :: number, k[3] :: number, k[4] :: Color3, k[5] :: number)
		end
		for _, x in { -6.6, 6.6 } do K(1, 10, 1.4, x, 0, 0.8, GRUBE, M.Wood) end
		K(14.4, 1, 1.4, 0, 9.7, 0.8, GRUBE, M.Wood)
	end,
	gegen = function()
		tisch(c(178, 126, 88), M.WoodPlanks, GRUBE, M.Wood)
		kristall(-2, 2.6, 1.3, 1.3, 0.7, KTUE, 0.3)
		for _, u in { -1, 1 } do
			K(2.7, 2.2, 2.2, u * 6.4, 0, 1.3, GRUBE, M.WoodPlanks)
		end
		-- Helm links, eine Hacke rechts
		B(1.6, -6.4, 3.2, 1.3, c(255, 196, 70))
		Zg.fein(true)
		S(0.2, 2, -6.4, 2.6, 1.3, c(255, 196, 70))
		Zg.fein(false)
		Zg.fein(true)
		R(0.3, 0.6, -6.4, 3.5, 2.05, c(255, 244, 206), M.Neon)
		Zg.fein(false)
		T(6.4, 2.3, 1, 6.4, 7, 0.4, 0.34, c(178, 126, 88), M.Wood)
		K(1.9, 0.5, 0.4, 6.4, 6.5, 0.5, c(150, 150, 166), M.Metal)
	end,
}
E.druse = {
	-- aufgebrochene Druse: im grauen Stein ein Kranz aus Kristallen, der nach innen immer heller wird
	blick = function()
		R(1.9, 10, 0, 5.2, 1, FELS, M.Rock)
		R(2.1, 8.4, 0, 5.2, 1.1, c(98, 84, 118), M.Rock)
		for _, u in { -1, 1 } do for _, v in { -1, 1 } do K(3.6, 2.6, 1.6, u * 3.6, 5.2 - 1.3 + v * 3.3, 0.8, FELS, M.Rock, nil, nil, u * v * -0.7) end end
		R(2.2, 7, 0, 5.2, 1.1, c(98, 60, 160))
		for i = 0, 7 do
			local w = i * PI / 4
			local x, y = math.cos(w), math.sin(w)
			T(x * 3.2, 5.2 + y * 3.2, 2.15, x * 1.5, 5.2 + y * 1.5, 2.3, 0.75, if i % 2 == 0 then KVIO else KROS, M.Neon)
		end
		B(1.6, 0, 5.2, 2, c(240, 214, 255), M.Neon)
		K(9, 1, 2.8, 0, 0, 1.4, FELS, M.Rock)
		for _, u in { -1, 1 } do
			kristall(u * 6.2, 0, 1.4, 4.4, 1.3, KTUE, u * -0.15)
		end
	end,
	gegen = function()
		K(7.4, 2.3, 2, 0, 0, 1.1, FELS, M.Slate)
		for i = -1, 1 do
			Zg.fein(true)
			B(1, i * 2.2, 2.7, 1.1, ({ KTUE, KROS, KVIO })[i + 2])
			Zg.fein(false)
		end
		for _, u in { -1, 1 } do
			K(2.8, 3.05, 1.7, u * 6.4, 0, 0.9, GRUBE, M.WoodPlanks)
			kristall(u * 6.4, 3.05, 0.8, 1.3, 0.8, if u < 0 then KTUE else KROS, 0.2)
		end
	end,
}

return E
