--!strict
-- Einrichtung der begehbaren Räume, Teil 3: Turmarena, Polarstation, Schrottplatz, Großstadt, Neon-Distrikt, Tempelruinen, Frostfestung, Vulkankrater, Atomsiedlung.
-- Maße und Regeln wie in Innenbild1.luau: Boden = 0, Wand = z 0, +Z in den Raum; höchstens 3 tief, damit in der Mitte 16 × 16 Studs frei bleiben.
local Zg = require(script.Parent.Innenzeug)
local M = Enum.Material
local c = Color3.fromRGB
local PI = math.pi
local K, S, R, Q, B, T, zahnrad = Zg.K, Zg.S, Zg.R, Zg.Q, Zg.B, Zg.T, Zg.zahnrad

type Einrichtung = { blick: () -> (), gegen: () -> (), mitte: (() -> ())? }
local E: { [string]: Einrichtung } = {}

local function tisch(f: Color3, m: Enum.Material, bein: Color3, bm: Enum.Material)
	K(7.4, 0.4, 2.1, 0, 2.3, 1.3, f, m)
	for _, x in { -3.2, 3.2 } do K(0.6, 2.3, 1.8, x, 0, 1.3, bein, bm) end
end
local function regal(x: number, f: Color3, m: Enum.Material)
	for _, u in { -1, 1 } do K(0.35, 6.6, 1.6, x + u * 1.3, 0, 0.8, f, m) end
	for i = 0, 2 do K(2.4, 0.35, 1.6, x, 0.5 + i * 2.2, 0.8, f, m) end
end
-- Tresen unter dem Fenster: Körper, Platte
local function tresen(f: Color3, m: Enum.Material, oben: Color3)
	K(7.4, 2.3, 2, 0, 0, 1.1, f, m)
	K(7.8, 0.3, 2.3, 0, 2.3, 1.2, oben)
end
-- Schrank mit zwei Türen
local function schrank(x: number, f: Color3, tuer: Color3, m: Enum.Material)
	K(2.8, 6.8, 1.6, x, 0, 0.8, f, m)
	for _, u in { -1, 1 } do K(1.2, 6, 0.2, x + u * 0.66, 0.4, 1.65, tuer, m) end
end

local WEISS, SCHWARZ, STAHL, STAHLD = c(238, 240, 244), c(44, 46, 58), c(160, 168, 182), c(82, 90, 108)
local ROT, GELB, BLAU, GRUEN, ORANGE = c(214, 72, 62), c(250, 196, 72), c(66, 130, 190), c(84, 164, 96), c(240, 140, 60)

-- ---------- Turmarena ----------
E.uhrwerk = {
	-- das Uhrwerk des Turms: großes Zifferblatt ohne Ziffern, dahinter Räder, darunter ein Pendel
	blick = function()
		zahnrad(1.9, 0.6, -5.6, 7.2, 0.7, 5, 0, ORANGE, STAHLD, M.Metal)
		zahnrad(1.9, 0.6, 5.6, 7.2, 0.7, 5, PI, ORANGE, STAHLD, M.Metal)
		R(0.7, 7.6, 0, 6.6, 0.6, GELB, M.Metal)
		R(0.8, 6.6, 0, 6.6, 0.7, c(250, 244, 226))
		for i = 0, 3 do
			local w = i * PI / 2
			K(0.45, 1, 0.2, math.cos(w) * 2.75, 6.6 - 0.4 + math.sin(w) * 2.75, 1.15, SCHWARZ, nil, nil, nil, w - PI / 2)
		end
		T(0, 6.6, 1.3, 1.3, 8.3, 1.3, 0.35, SCHWARZ)
		T(0, 6.6, 1.4, -1.7, 7.7, 1.4, 0.3, ROT)
		R(0.4, 0.9, 0, 6.6, 1.4, GELB, M.Metal)
		K(6.4, 1, 2.6, 0, 0, 1.3, STAHLD, M.Metal)
		T(0, 3, 1, 0.7, 1.6, 1.4, 0.3, STAHL, M.Metal)
		R(0.5, 1.7, 0.8, 1.9, 1.5, GELB, M.Metal)
	end,
	gegen = function()
		tisch(c(188, 136, 86), M.WoodPlanks, STAHLD, M.Metal)
		for i = -1, 1 do S(0.4 + math.abs(i) * 0.3, 1.5, i * 2.2, 2.7, 1.3, ({ GELB, STAHL, ORANGE })[i + 2], M.Metal) end
		for _, u in { -1, 1 } do
			K(2.8, 6.8, 1.6, u * 6.4, 0, 0.8, STAHLD, M.Metal)
			K(2.3, 6, 0.2, u * 6.4, 0.4, 1.65, if u < 0 then BLAU else ROT, M.Metal)
		end
	end,
}
E.windrad = {
	-- Windmaschine: ein Lüfter mit sechs Flügeln in einem Ring
	blick = function()
		R(0.5, 9.8, 0, 5.3, 0.3, STAHLD, M.Metal)
		R(1.1, 9.4, 0, 5.3, 0.6, GELB, M.Metal)
		R(1.2, 8.2, 0, 5.3, 0.65, SCHWARZ)
		for i = 0, 5 do
			local w = i * PI / 3
			K(1.9, 3.3, 0.35, math.cos(w) * 2.2, 5.3 - 1.65 + math.sin(w) * 2.2, 1.45, if i % 2 == 0 then STAHL else WEISS, M.Metal, nil, nil, w - PI / 2 + 0.2)
		end
		R(1.6, 2, 0, 5.3, 1.6, ROT, M.Metal)
		K(6, 0.8, 2.8, 0, 0, 1.4, STAHLD, M.Metal)
	end,
	gegen = function()
		tresen(STAHLD, M.Metal, STAHL)
		for i = -1, 1 do K(0.9, 0.5, 0.9, i * 2.1, 2.6, 1.3, ({ GRUEN, GELB, ROT })[i + 2]) end
		for _, u in { -1, 1 } do
			S(6, 2.2, u * 6.4, 0, 1.3, WEISS, M.Metal)
			for i = 0, 1 do S(0.5, 2.4, u * 6.4, 1.2 + i * 3.2, 1.3, if u < 0 then BLAU else ORANGE, M.Metal) end
			S(0.7, 1.3, u * 6.4, 6, 1.3, STAHLD, M.Metal)
		end
	end,
}
E.kran = {
	-- Kranhaken an einer dicken Rolle, darin hängt ein ganzer Container
	blick = function()
		K(13, 1.1, 1.6, 0, 9.3, 1, GELB, M.Metal)
		for i = -2, 2 do K(0.8, 1.15, 0.2, i * 2.5, 9.28, 1.85, SCHWARZ, nil, nil, nil, 0.4) end
		R(1.2, 2, 0, 8.4, 1.4, STAHLD, M.Metal)
		for _, u in { -0.6, 0.6 } do T(u, 8.4, 1.4, u, 6.6, 1.4, 0.2, STAHL, M.Metal) end
		K(1.6, 0.9, 1.2, 0, 6.1, 1.4, ROT, M.Metal)
		for _, u in { -1, 1 } do T(0, 6.3, 1.4, u * 3.6, 4.6, 1.4, 0.22, STAHL, M.Metal) end
		K(8.4, 3.6, 2.4, 0, 1, 1.4, BLAU, M.Metal)
		for i = -3, 3 do K(0.45, 3.2, 0.3, i * 1.15, 1.2, 2.65, c(96, 160, 214), M.Metal) end
		for _, y in { 0.95, 4.3 } do K(8.7, 0.4, 2.7, 0, y, 1.4, STAHLD, M.Metal) end
		for _, u in { -1, 1 } do K(1, 9.4, 1, u * 6.8, 0, 0.8, GELB, M.Metal) end
	end,
	gegen = function()
		tisch(STAHL, M.Metal, STAHLD, M.Metal)
		K(3, 0.7, 1.4, 0, 2.7, 1.3, GELB, M.Metal)
		for _, x in { -0.7, 0.7 } do S(1, 0.25, x, 3.4, 1.3, SCHWARZ) end
		for _, u in { -1, 1 } do
			K(2.7, 2.5, 2.3, u * 6.4, 0, 1.3, c(196, 146, 90), M.WoodPlanks)
			K(2.2, 2, 2, u * 6.4, 2.5, 1.2, if u < 0 then ORANGE else BLAU, M.Metal)
			K(1.6, 1.3, 1.4, u * 6.4, 4.5, 1.1, c(196, 146, 90), M.WoodPlanks)
		end
	end,
}

-- ---------- Polarstation ----------
local HOLZ, HOLZH, EIS, SCHNEE = c(140, 98, 68), c(200, 152, 106), c(170, 218, 242), c(242, 247, 252)
E.funkraum = {
	-- riesige Empfangsschüssel über einem Pult voller Regler
	blick = function()
		R(0.5, 8.4, 0, 6.2, 0.4, STAHLD, M.Metal)
		R(0.6, 7.8, 0, 6.2, 0.6, WEISS)
		R(0.7, 5.2, 0, 6.2, 0.7, c(214, 222, 232))
		R(0.8, 2.6, 0, 6.2, 0.8, c(190, 202, 216))
		for i = 0, 2 do
			local w = PI / 2 + i * 2 * PI / 3
			T(math.cos(w) * 3.4, 6.2 + math.sin(w) * 3.4, 0.9, 0, 6.2, 2.7, 0.22, STAHLD, M.Metal)
		end
		B(1.1, 0, 6.2, 2.4, ORANGE)
		K(12.6, 2, 2.6, 0, 0, 1.3, ORANGE, M.Metal)
		K(12.2, 0.3, 2.8, 0, 2, 1.4, STAHLD, M.Metal)
		for i = -2, 2 do K(1.6, 0.35, 1, i * 2.4, 2.3, 1.9, ({ GRUEN, BLAU, GELB, BLAU, GRUEN })[i + 3]) end
		for _, u in { -1, 1 } do
			K(2.2, 2.2, 0.8, u * 5.9, 3.2, 0.5, STAHLD, M.Metal)
			K(1.7, 1.6, 0.2, u * 5.9, 3.5, 0.95, c(120, 230, 190), M.Neon)
		end
	end,
	gegen = function()
		-- Bank mit Decken, Schrank, Öltonne mit Seil
		K(7.4, 1.5, 2.2, 0, 0, 1.2, HOLZH, M.WoodPlanks)
		for i = -1, 1 do K(2.2, 0.5, 1.9, i * 2.4, 1.5, 1.2, ({ ROT, SCHNEE, BLAU })[i + 2], M.Fabric) end
		schrank(-6.4, HOLZ, HOLZH, M.WoodPlanks)
		S(3, 2.2, 6.4, 0, 1.4, ROT, M.Metal)
		S(0.5, 2.6, 6.4, 3, 1.4, c(222, 190, 134))
		S(0.5, 2.1, 6.4, 3.5, 1.4, c(204, 170, 116))
	end,
}
E.schneemobil = {
	-- Schneemobil auf der Hebebühne: Kufen, Raupe, gelbe Haube
	blick = function()
		K(12, 1, 2.9, 0, 0, 1.45, STAHLD, M.Metal)
		for _, x in { -5.2, 5.2 } do S(8.6, 0.9, x, 1, 0.7, ORANGE, M.Metal) end
		K(5, 1.6, 1.8, 1.2, 1.8, 1.5, SCHWARZ)
		for i = 0, 4 do R(1.9, 1, -0.8 + i * 1, 2, 1.5, STAHL, M.Metal) end
		K(4.4, 1.6, 2, 1.4, 3.4, 1.5, ORANGE)
		K(3, 0.6, 1.4, 2, 5, 1.5, SCHWARZ)
		K(2.6, 1.9, 2.1, -2.2, 3, 1.5, ORANGE, nil, nil, nil, 0.25)
		K(1.8, 1.5, 0.3, -1.3, 4.7, 1.5, EIS, nil, nil, PI / 2, nil)
		T(-1, 4.4, 1.5, -0.2, 6, 1.5, 0.3, STAHLD, M.Metal)
		Q(0.4, 0.4, -0.2, 6, 1.5, SCHWARZ)
		K(0.35, 0.35, 2.4, -0.2, 5.8, 1.5, SCHWARZ)
		K(4, 0.35, 0.8, -2.6, 1.2, 2.1, ROT, M.Metal)
		T(-4.4, 1.35, 2.1, -5, 2.2, 2.1, 0.4, ROT, M.Metal)
		for _, x in { -3.2, -1.6 } do T(x, 1.4, 2.1, x + 0.4, 3.4, 1.7, 0.3, STAHL, M.Metal) end
		R(0.3, 1, -3, 4.2, 2.6, c(255, 244, 206), M.Neon)
		K(10.6, 0.7, 0.4, 0, 9, 0.4, EIS, M.Ice)
	end,
	gegen = function()
		tisch(HOLZH, M.WoodPlanks, HOLZ, M.Wood)
		K(2, 0.9, 1.1, -1.8, 2.7, 1.3, ROT, M.Metal)
		R(0.5, 1.6, 1.8, 3.5, 1.1, STAHLD, M.Metal)
		regal(-6.4, HOLZ, M.Wood)
		for i = 0, 2 do B(1.3, -6.4, 1.5 + i * 2.2, 0.9, ({ ORANGE, BLAU, WEISS })[i + 1]) end
		-- Skier
		for i = 0, 3 do K(0.45, 6.8, 0.2, 5.4 + i * 0.7, 0, 0.7, ({ ROT, ROT, BLAU, BLAU })[i + 1], nil, -0.1) end
		K(2.8, 0.5, 1.4, 6.4, 0, 0.9, HOLZ, M.Wood)
	end,
}

-- ---------- Schrottplatz ----------
local ROST = c(184, 112, 68)
E.hebebuehne = {
	-- ein bunter alter Wagen hoch auf der Hebebühne, darunter die Werkzeugwagen
	blick = function()
		for _, x in { -5.4, 5.4 } do
			K(1.1, 9, 1.4, x, 0, 0.9, BLAU, M.Metal)
			K(2.6, 0.4, 1.4, x * 0.72, 3.8, 1.4, BLAU, M.Metal)
		end
		K(8.6, 1.7, 2.3, 0, 4.9, 1.4, c(72, 176, 164), M.Metal)
		K(5, 1.6, 2, 0.3, 6.6, 1.3, c(72, 176, 164), M.Metal)
		for _, u in { -1, 1 } do K(2, 1.1, 0.2, 0.3 + u * 1.15, 6.8, 2.35, c(170, 214, 230)) end
		K(8.8, 0.4, 2.5, 0, 4.9, 1.4, STAHL, M.Metal)
		for _, u in { -1, 1 } do
			R(0.8, 2.1, u * 2.8, 4.9, 2.35, SCHWARZ)
			R(0.95, 1, u * 2.8, 4.9, 2.35, STAHL, M.Metal)
		end
		K(0.3, 0.6, 0.8, -4.4, 5.7, 1.9, c(255, 240, 196), M.Neon)
		K(3, 2.4, 1.8, -1.8, 0, 1.1, ROT, M.Metal)
		for i = 0, 1 do K(2.6, 0.7, 0.2, -1.8, 0.4 + i * 1, 2.05, c(238, 108, 94), M.Metal) end
		for i = 0, 2 do S(0.75, 2.2 - i * 0.1, 2, i * 0.75, 1.4, SCHWARZ) end
	end,
	gegen = function()
		tisch(ROST, M.WoodPlanks, STAHLD, M.Metal)
		K(2.2, 1, 1.4, -1.4, 2.7, 1.3, STAHL, M.Metal)
		S(0.8, 0.8, 1.7, 2.7, 1.3, GELB, M.Metal)
		for i = 0, 3 do S(0.8, 2.5 - (i % 2) * 0.2, -6.4, i * 0.8, 1.4, SCHWARZ) end
		S(3, 2.2, 6.4, 0, 1.4, GRUEN, M.Metal)
		S(0.35, 2.4, 6.4, 1.3, 1.4, STAHL, M.Metal)
		K(2.7, 2.9, 0.3, 6.4, 4.2, 0.2, STAHLD, M.Metal)
		for i = -1, 1 do K(0.35, 2, 0.3, 6.4 + i * 0.8, 4.7, 0.45, ({ ORANGE, STAHL, ROT })[i + 2], M.Metal) end
	end,
}
E.riesenkopf = {
	-- Kopf eines uralten Riesenroboters: ein Auge leuchtet noch
	blick = function()
		K(12, 0.8, 2.9, 0, 0, 1.45, STAHLD, M.Metal)
		K(8, 5, 2.1, 0, 3.6, 1.1, ROST, M.Metal)
		K(7, 1.2, 1.8, 0, 8.6, 1, ROST, M.Metal)
		K(6.4, 2.4, 1.9, 0, 0.8, 1, STAHL, M.Metal)
		for i = -1, 1 do K(0.5, 1.6, 0.2, i * 1.6, 1.2, 2, SCHWARZ) end
		for _, u in { -1, 1 } do
			R(0.5, 2.7, u * 2, 6.3, 2.2, STAHLD, M.Metal)
			R(1.2, 2.2, u * 4.6, 5.6, 1, STAHL, M.Metal)
			Q(1.6, 1.8, u * 4.6, 5.6, 1.1, STAHLD, M.Metal)
			K(2.2, 2.2, 1.8, u * 6.5, 0.6, 1.1, STAHLD, M.CorrodedMetal, nil, u * 0.3)
		end
		R(0.6, 1.9, -2, 6.3, 2.35, c(110, 236, 255), M.Neon)
		R(0.6, 1.9, 2, 6.3, 2.35, SCHWARZ)
		K(1.2, 1, 0.5, 0, 4.4, 2.3, STAHLD, M.Metal)
		K(2.6, 0.5, 0.3, 2, 7.9, 2.2, ROST, M.CorrodedMetal, nil, nil, -0.2)
		T(3.4, 3.6, 2.2, 4.8, 1.4, 2.4, 0.25, ROT)
		T(2.8, 3.6, 2.2, 3.8, 1, 2.5, 0.25, GELB)
	end,
	gegen = function()
		tresen(STAHLD, M.Metal, STAHL)
		-- eine Roboterhand liegt auf der Werkbank
		K(1.8, 0.4, 1.4, 0, 2.6, 1.2, ROST, M.Metal)
		for i = -1, 1 do T(i * 0.6 + 0.9, 2.8, 1.2 + i * 0.4, i * 0.3 + 2.3, 2.85, 1.2 + i * 0.6, 0.3, STAHL, M.Metal) end
		for _, u in { -1, 1 } do
			K(2.8, 3.05, 1.7, u * 6.4, 0, 0.9, STAHLD, M.Metal)
			K(2.8, 0.35, 1.7, u * 6.4, 4.9, 0.9, STAHLD, M.Metal)
			K(1.6, 1.2, 1, u * 6.4, 3.05, 0.9, ROST, M.Metal)
			K(1.7, 0.9, 1.1, u * 6.4, 5.25, 0.9, if u < 0 then GRUEN else GELB, M.Metal)
		end
	end,
}

-- ---------- Großstadt ----------
E.waschsalon = {
	-- eine riesige Waschmaschine, in der bunte Wäsche kreist, links und rechts normale
	blick = function()
		K(7.4, 9, 2.4, 0, 0, 1.2, WEISS, M.Metal)
		K(7, 1.3, 0.3, 0, 7.4, 2.4, c(120, 190, 216))
		for i = 0, 2 do R(0.4, 0.8, -2.6 + i * 1.1, 8.05, 2.5, ({ GELB, ROT, GRUEN })[i + 1]) end
		R(0.5, 6, 0, 4.1, 2.3, STAHL, M.Metal)
		R(0.6, 4.9, 0, 4.1, 2.35, c(60, 104, 150))
		for i = 0, 4 do
			local w = i * 2 * PI / 5
			K(1.9, 1, 0.3, math.cos(w) * 1.4, 4.1 - 0.5 + math.sin(w) * 1.4, 2.65, ({ ROT, GELB, GRUEN, ORANGE, c(170, 130, 220) })[i + 1], nil, nil, nil, w + 1)
		end
		for _, u in { -1, 1 } do
			for j = 0, 1 do
				K(3, 3.5, 2.2, u * 5.7, j * 3.6, 1.1, WEISS, M.Metal)
				R(0.3, 2.1, u * 5.7, 1.6 + j * 3.6, 2.2, STAHL, M.Metal)
				R(0.35, 1.6, u * 5.7, 1.6 + j * 3.6, 2.25, if j == 0 then c(60, 104, 150) else ORANGE)
			end
		end
	end,
	gegen = function()
		K(7.4, 1.4, 2, 0, 0, 1.1, BLAU, M.Metal)
		for i = -1, 1 do K(2.1, 0.4, 1.8, i * 2.4, 1.4, 1.1, ({ GELB, ORANGE, GELB })[i + 2]) end
		for _, u in { -1, 1 } do
			-- Wäschekorb, darüber ein Brett mit Handtüchern
			K(2.6, 2, 2, u * 6.4, 0, 1.3, c(120, 190, 216))
			for i = 0, 1 do B(1.2, u * 6.4 + i * 1.1 - 0.55, 2.1, 1.3, ({ WEISS, ROT, GELB })[(i + u) % 3 + 1]) end
			K(2.9, 0.3, 1.4, u * 6.4, 4.8, 0.8, STAHLD, M.Metal)
			for i = 0, 1 do K(2.2, 0.5, 1.1, u * 6.4, 5.1 + i * 0.5, 0.8, ({ WEISS, GRUEN, ROT })[(i + u) % 3 + 1]) end
		end
	end,
}
E.feuerwache = {
	-- die Front eines Löschwagens schaut aus der Wand: Scheibe, Scheinwerfer, Leiter auf dem Dach
	blick = function()
		K(9, 5.4, 2.2, 0, 1.4, 1.1, ROT, M.Metal)
		K(9, 1.6, 2, 0, 6.8, 1, ROT, M.Metal)
		K(7.8, 2.4, 0.3, 0, 4.6, 2.2, c(150, 204, 226))
		K(0.3, 2.4, 0.4, 0, 4.6, 2.25, ROT, M.Metal)
		K(9.4, 1, 2.8, 0, 1, 1.4, WEISS, M.Metal)
		K(5, 1.6, 0.3, 0, 2.3, 2.25, STAHL, M.Metal)
		for i = 0, 1 do K(4.6, 0.25, 0.2, 0, 2.6 + i * 0.6, 2.45, STAHLD, M.Metal) end
		for _, u in { -1, 1 } do
			R(0.4, 1.4, u * 3.5, 3.1, 2.3, c(255, 244, 206), M.Neon)
			K(1.4, 2.4, 1.8, u * 3.6, 0, 1.1, SCHWARZ)
			K(1.7, 0.7, 1.2, u * 2.8, 8.4, 1, c(86, 160, 255), M.Neon)
			-- Schlauchrolle an der Wand und Stiefel
			R(0.7, 2.8, u * 6.6, 6, 0.5, GELB)
			R(0.8, 1.4, u * 6.6, 6, 0.6, ROT, M.Metal)
			for _, v in { -0.38, 0.38 } do
				K(0.7, 1.7, 0.7, u * 6.6 + v, 0, 0.9, SCHWARZ)
				K(0.7, 0.5, 1.3, u * 6.6 + v, 0, 1.2, SCHWARZ)
			end
		end
		K(8, 0.4, 0.4, 0, 9.4, 1.4, STAHL, M.Metal)
	end,
	gegen = function()
		K(7.4, 1.5, 2, 0, 0, 1.1, c(188, 138, 90), M.WoodPlanks)
		for _, x in { -1.8, 1.8 } do
			B(1.3, x, 2, 1.1, if x < 0 then GELB else ROT)
			S(0.2, 1.7, x, 1.7, 1.1, if x < 0 then GELB else ROT)
		end
		for _, u in { -1, 1 } do
			schrank(u * 6.4, STAHLD, ROT, M.Metal)
			S(1.6, 0.8, u * 6.4, 6.8, 0.9, ROT, M.Metal)
		end
	end,
}
E.baeckerei = {
	-- Steinofen mit drei Mäulern und einem Brotlaib, so groß wie ein Tisch
	blick = function()
		K(11, 3, 2.4, 0, 0, 1.2, c(206, 150, 112), M.Brick)
		K(11, 5, 1.8, 0, 3, 0.9, c(206, 150, 112), M.Brick)
		K(11.6, 0.8, 2.4, 0, 8, 1.2, WEISS)
		for i = -1, 1 do
			K(2.8, 2, 0.3, i * 3.5, 5.2, 1.75, c(66, 46, 42), M.Brick)
			K(2.2, 1, 0.3, i * 3.5, 5.3, 1.85, c(255, 158, 62), M.Neon)
		end
		K(11.4, 0.4, 2.8, 0, 3, 1.4, WEISS)
		for i, b in { 3.4, 4.6, 4.6, 3.4 } do K(1.35, 0.9 + b * 0.18, 1 + b * 0.25, -2 + (i - 1) * 1.33, 3.4, 1.7, if i % 2 == 0 then c(222, 154, 82) else c(206, 134, 66)) end
		for i = -1, 1 do K(0.3, 0.2, 1.5, i * 1.33, 5, 1.7, c(246, 214, 152), nil, nil, 0.5) end
		for _, u in { -1, 1 } do
			B(1.2, u * 4.3, 3.9, 1.8, c(222, 154, 82))
			if u > 0 then K(1.8, 3.3, 1.8, 6.8, 0, 1, c(240, 226, 196), M.Carpet) end
		end
	end,
	gegen = function()
		tresen(c(120, 190, 186), M.WoodPlanks, WEISS)
		-- Torte, Kringel, Brötchen
		S(0.6, 1.9, 0, 2.6, 1.2, c(255, 178, 200))
		S(0.6, 1.3, 0, 3.2, 1.2, WEISS)
		B(0.45, 0, 4, 1.2, ROT)
		S(0.35, 1.5, -2.4, 2.6, 1.2, c(222, 154, 82))
		for _, u in { -1, 1 } do
			regal(u * 6.4, c(188, 138, 90), M.WoodPlanks)
			for i = 0, 1 do Q(1.9, 1.1, u * 6.4, 1.4 + i * 2.2, 0.9, ({ c(222, 154, 82), c(240, 190, 120) })[i + 1]) end
		end
	end,
}

-- ---------- Neon-Distrikt ----------
local LILA, NACHTB, CYAN, PINK = c(122, 98, 196), c(62, 56, 102), c(84, 226, 255), c(255, 98, 196)
E.schuhladen = {
	-- ein Turnschuh, neun Studs lang, dreht sich auf einem leuchtenden Podest
	blick = function()
		K(12, 1.2, 2.9, 0, 0, 1.45, NACHTB, M.Metal)
		K(11.6, 0.3, 0.2, 0, 0.7, 2.9, CYAN, M.Neon)
		R(0.3, 9, 0, 5.8, 0.2, PINK, M.Neon)
		R(0.35, 8.4, 0, 5.8, 0.25, NACHTB)
		K(9, 0.9, 2.3, 0, 1.8, 1.55, WEISS)
		K(9.1, 0.3, 2.4, 0, 2.1, 1.55, CYAN)
		K(5, 2, 2, 1.7, 2.7, 1.5, ORANGE)
		K(3, 1.4, 2, 2.6, 4.7, 1.5, ORANGE)
		K(3, 1.5, 2, -2.4, 2.5, 1.5, WEISS, nil, nil, nil, 0.1)
		K(1.5, 1.2, 2.1, -3.7, 2.5, 1.5, ORANGE)
		K(3.6, 0.8, 1.7, -0.7, 4.3, 1.5, WEISS, nil, nil, nil, 0.62)
		for i = 0, 2 do K(0.35, 0.3, 2, -1.7 + i * 0.8, 4 + i * 0.6, 1.5, PINK, nil, nil, nil, 0.62) end
		K(2.6, 0.7, 0.2, 1.6, 3.2, 2.55, CYAN, nil, nil, nil, 0.45)
		K(0.7, 2, 1, 4.1, 4.4, 1.5, PINK)
		K(3.2, 0.5, 1.6, 2.6, 5.9, 1.5, NACHTB)
	end,
	gegen = function()
		K(7.4, 1.5, 2, 0, 0, 1.1, LILA)
		K(7.2, 0.4, 1.8, 0, 1.5, 1.1, PINK)
		for _, u in { -1, 1 } do
			regal(u * 6.4, NACHTB, M.Metal)
			for i = 0, 1 do
				K(1.7, 0.35, 0.9, u * 6.4, 0.85 + i * 2.2, 0.9, WEISS)
				K(1.1, 0.6, 0.8, u * 6.4 + 0.25, 1.2 + i * 2.2, 0.9, ({ CYAN, PINK, GELB })[(i + u) % 3 + 1])
			end
		end
	end,
}
E.musikladen = {
	-- ein tragbarer Kassettenspieler, so breit wie die Wand
	blick = function()
		K(12.4, 6.6, 2, 0, 0.8, 1.1, c(226, 84, 150), M.Metal)
		K(12.8, 0.8, 2.4, 0, 0, 1.3, NACHTB, M.Metal)
		for _, u in { -1, 1 } do
			R(0.4, 4.4, u * 3.9, 3.7, 2.15, NACHTB, M.Metal)
			R(0.5, 3.4, u * 3.9, 3.7, 2.2, c(150, 136, 214))
			R(0.6, 1.4, u * 3.9, 3.7, 2.25, CYAN, M.Neon)
			T(u * 4.6, 7.2, 1, u * 4.6, 9, 1, 0.6, STAHL, M.Metal)
		end
		K(9.6, 0.7, 0.8, 0, 8.8, 1, STAHL, M.Metal)
		K(3.2, 2.2, 0.3, 0, 2.5, 2.15, NACHTB)
		K(2.6, 1.2, 0.2, 0, 3, 2.3, GELB)
		K(8, 0.8, 0.2, 0, 6.2, 2.15, NACHTB)
		for i = -1, 1 do K(1.6, 0.35, 0.2, i * 2.2, 6.4, 2.25, if i % 2 == 0 then CYAN else GRUEN, M.Neon) end
		for i = -1, 1 do K(0.8, 0.45, 0.6, i * 1, 1.3, 2.3, WEISS) end
	end,
	gegen = function()
		tresen(NACHTB, M.Metal, LILA)
		for _, x in { -2, 2 } do
			S(0.25, 1.9, x, 2.6, 1.2, SCHWARZ)
			S(0.32, 0.7, x, 2.6, 1.2, if x < 0 then PINK else CYAN)
		end
		for _, u in { -1, 1 } do
			-- Lautsprechertürme
			K(2.7, 7, 1.9, u * 6.4, 0, 1, NACHTB, M.Metal)
			for i = 0, 1 do
				R(0.25, 2.3 - i * 0.5, u * 6.4, 2 + i * 2.9, 2, LILA)
				R(0.3, 0.9, u * 6.4, 2 + i * 2.9, 2.05, if u < 0 then PINK else CYAN)
			end
		end
	end,
}
E.nudelkueche = {
	-- eine Suppenschüssel, in der man baden könnte: Nudeln, Ei, zwei Stäbchen, Dampf
	blick = function()
		K(12, 2, 2.9, 0, 0, 1.45, c(196, 62, 66), M.Metal)
		K(12.2, 0.3, 2.9, 0, 2, 1.45, WEISS)
		for i, b in { 3.6, 6, 7.6, 8.6 } do K(b, 1, 1.4 + i * 0.35, 0, 2.3 + (i - 1), 1.45, if i == 3 then WEISS else c(66, 120, 196)) end
		K(8.9, 0.4, 2.9, 0, 6.2, 1.45, WEISS)
		K(8, 0.3, 2.4, 0, 6.5, 1.45, c(236, 164, 84))
		for i = -2, 2 do K(1.9, 0.5, 2, i * 1.4, 6.6 + (i % 2) * 0.2, 1.45, c(255, 224, 140), nil, nil, i * 0.5, 0.2) end
		B(1.8, -2, 7, 1.6, WEISS)
		B(1, -2, 7.6, 1.9, ORANGE)
		for i = 0, 1 do T(1.4 + i * 0.7, 6.8, 1.6, 4.8 + i * 0.7, 10, 1, 0.35, c(160, 96, 62), M.Wood) end
		B(1.1, 1.2, 7.2, 1.6, GRUEN)
		for _, u in { -1, 1 } do
			S(1.4, 1.7, u * 5.2, 2.3, 1.4, WEISS)
			S(0.4, 1.8, u * 5.2, 2.8, 1.4, c(66, 120, 196))
			K(1.1, 5, 0.3, u * 7.2, 3.6, 0.2, PINK, M.Neon)
		end
	end,
	gegen = function()
		tresen(c(196, 62, 66), M.Metal, WEISS)
		for i = -1, 1 do
			S(0.7, 1.3, i * 2.3, 2.6, 1.2, c(66, 120, 196))
		end
		for _, u in { -1, 1 } do
			-- Töpfe auf dem Herd
			K(2.7, 2.6, 2, u * 6.4, 0, 1.1, STAHL, M.Metal)
			S(1.7, 1.9, u * 6.4, 2.6, 1.1, STAHLD, M.Metal)
			S(0.25, 2.1, u * 6.4, 4.3, 1.1, STAHL, M.Metal)
			K(1.8, 0.35, 0.2, u * 6.4, 1.1, 2.1, ORANGE, M.Neon)
		end
	end,
}

-- ---------- Tempelruinen ----------
local STEIN, STEINH, MOOS, MOOSH, WURZEL = c(190, 178, 146), c(224, 214, 184), c(92, 138, 78), c(132, 176, 96), c(136, 104, 76)
E.wurzelhalle = {
	-- ein Baum ist durch die Wand gewachsen: dicker Stamm, Wurzeln bis auf den Boden, Blätter unter der Decke
	blick = function()
		K(12, 0.9, 2.9, 0, 0, 1.45, STEIN, M.Limestone)
		S(7, 3, 0, 1.8, 1.3, WURZEL, M.Wood)
		K(3.6, 1.8, 2.4, 0, 0.9, 1.4, WURZEL, M.Wood)
		for i, p in { { -1, 3.4, -4.2, 0.9 }, { -0.8, 5, -6.4, 1.6 }, { 1, 3.4, 3.8, 0.9 }, { 0.8, 5.4, 6.4, 1.4 } } do
			T(p[1], p[2], 1.5, p[3], p[4] + 0.2, 1.9 - (i % 2) * 0.6, 1.1, WURZEL, M.Wood)
			T(p[3], p[4] + 0.3, 1.9 - (i % 2) * 0.6, p[3] * 1.12, 0, 2, 0.8, WURZEL, M.Wood)
		end
		for _, u in { -1, 1 } do T(0, 6.6, 1.3, u * 3.8, 9, 1, 0.9, WURZEL, M.Wood) end
		for i = -2, 2 do K(3, 1.8, 2.4, i * 2.6, 8.3 + (i % 2) * 0.4, 1.3, if i % 2 == 0 then MOOS else MOOSH, M.LeafyGrass, nil, i * 0.4) end
		-- eine Eule aus Stein schaut aus dem Stamm
		K(1.5, 2, 0.6, 0, 4.4, 2.6, STEINH, M.Limestone)
		for _, u in { -1, 1 } do R(0.2, 0.6, u * 0.36, 5.8, 2.9, GELB) end
		K(0.3, 0.4, 0.3, 0, 5.1, 2.95, ORANGE)
	end,
	gegen = function()
		K(7.4, 1.6, 2, 0, 0, 1.1, STEIN, M.Limestone)
		K(5, 0.3, 1.6, 0.6, 1.6, 1.1, MOOSH, M.Grass)
		for _, u in { -1, 1 } do
			S(1, 2.4, u * 6.4, 0, 1.4, STEIN, M.Limestone)
			S(if u < 0 then 5.6 else 3.2, 1.7, u * 6.4, 1, 1.4, STEINH, M.Limestone)
			if u < 0 then S(0.8, 2.4, u * 6.4, 6.6, 1.4, STEIN, M.Limestone) else B(1.9, u * 6.4, 4.6, 1.4, MOOS) end
			for i = 0, 1 do K(1.5, 0.6, 1.9, u * 6.4, 2.2 + i * 1.3, 1.5, MOOS, M.LeafyGrass, nil, i + u) end
		end
	end,
}
E.fossil = {
	-- Schädel eines Riesensauriers, halb aus dem Stein gehauen
	blick = function()
		K(13, 1.4, 2.9, 0, 0, 1.45, c(170, 150, 116), M.Sandstone)
		K(13, 8, 0.4, 0, 1.4, 0.2, c(150, 132, 102), M.Sandstone)
		local k, kd = c(246, 236, 208), c(220, 204, 168)
		K(5, 3.6, 2, 2.2, 4.8, 1.3, k)
		K(3.4, 1, 1.7, 2.6, 8.2, 1.2, kd)
		K(5.4, 2.1, 1.8, -2.6, 4.6, 1.3, k, nil, nil, nil, 0.08)
		K(2, 0.8, 1.5, -4, 6.5, 1.2, kd)
		K(8.4, 1, 1.7, -0.9, 1.8, 1.3, kd, nil, nil, nil, -0.1)
		K(1.2, 3, 1.6, 3.6, 2.2, 1.2, kd)
		for i = 0, 5 do K(0.55, 1.2, 0.5, -4.9 + i * 1.05, 3.4 + i * 0.05, 2, c(255, 250, 236)) end
		for i = 0, 4 do K(0.5, 0.9, 0.5, -4.4 + i * 1.05, 2.8 - i * 0.08, 2, c(255, 250, 236)) end
		R(0.3, 1.8, 2, 6.9, 2.25, c(84, 66, 52))
		R(0.3, 0.8, -4.2, 5.9, 2.2, c(84, 66, 52))
		for i = 0, 2 do K(0.9, 2 - i * 0.3, 1, 5 + i * 0.95, 6.6 - i * 0.9, 1, kd, nil, nil, nil, -0.5) end
	end,
	gegen = function()
		-- Ausgrabungstisch, Kisten, ein Riesenei
		tisch(c(188, 142, 96), M.WoodPlanks, WURZEL, M.Wood)
		T(-2.4, 2.95, 1.3, 0.4, 2.95, 1.5, 0.45, c(246, 236, 208))
		for _, x in { -2.4, 0.4 } do B(0.8, x, 3, 1.4, c(246, 236, 208)) end
		S(0.4, 1.4, 2.4, 2.7, 1.3, c(90, 150, 160))
		K(2.7, 2.4, 2.3, -6.4, 0, 1.3, c(188, 142, 96), M.WoodPlanks)
		K(2, 1.8, 1.8, -6.4, 2.4, 1.2, c(188, 142, 96), M.WoodPlanks)
		S(0.9, 2.6, 6.4, 0, 1.4, MOOSH, M.Grass)
		B(2.5, 6.4, 1.9, 1.4, c(196, 220, 206))
		B(1.9, 6.4, 2.9, 1.4, c(196, 220, 206))
	end,
}

-- ---------- Frostfestung ----------
E.eisbaer = {
	-- ein Eisbär, aus einem Block geschnitten, sitzt bis unter die Decke
	blick = function()
		K(10, 1.2, 2.9, 0, 0, 1.45, c(120, 176, 216), M.Ice)
		local f, h = c(206, 236, 250), c(236, 248, 255)
		K(5, 4.6, 2, 0, 1.2, 1.2, f, M.Ice)
		K(3.4, 3.2, 0.4, 0, 1.6, 2.3, h, M.Snow)
		K(3.8, 2.8, 2, 0, 5.8, 1.3, f, M.Ice)
		K(1.9, 1.2, 0.9, 0, 6, 2.5, h, M.Snow)
		K(0.8, 0.5, 0.3, 0, 6.8, 2.95 - 0.05, c(44, 52, 70))
		for _, u in { -1, 1 } do
			R(0.7, 1.2, u * 1.5, 8.6, 1.2, f)
			B(0.45, u * 0.95, 7.6, 2.3, c(44, 52, 70))
			K(1.4, 3.4, 1.6, u * 2.9, 2.2, 1.4, f, M.Ice, nil, nil, u * 0.2)
			K(2, 1.3, 1.5, u * 2, 1.2, 2, h, M.Snow)
			K(1.6, 5.4, 1.4, u * 6, 0, 1.1, c(150, 206, 238), M.Ice, nil, 0.5, u * -0.06)
		end
	end,
	gegen = function()
		K(7.4, 1.5, 2, 0, 0, 1.1, EIS, M.Ice)
		Zg.schmuck(true)
		K(7, 0.5, 1.8, 0, 1.5, 1.1, BLAU, M.Fabric)
		Zg.schmuck(false)
		for _, u in { -1, 1 } do
			K(2.5, 3, 2.1, u * 6.4, 0, 1.3, EIS, M.Ice)
			-- kleiner Pinguin aus Eis
			K(1.2, 1.7, 1, u * 6.4, 3, 1.3, c(74, 100, 140))
			B(1.1, u * 6.4, 5, 1.3, c(74, 100, 140))
			Zg.fein(true)
			K(0.8, 1.2, 0.2, u * 6.4, 3.1, 1.85, WEISS)
			K(0.4, 0.25, 0.5, u * 6.4, 4.8, 1.9, ORANGE)
			Zg.fein(false)
		end
	end,
}
E.kaminsaal = {
	-- Kamin aus Feldsteinen, höher als die Tür, darüber ein Schild mit einer Schneeflocke
	blick = function()
		for _, u in { -1, 1 } do
			K(2.2, 4.8, 2.6, u * 3.6, 0, 1.3, c(140, 150, 166), M.Cobblestone)
			S(4, 0.5, u * 6.7, 0, 1.2, HOLZ, M.Wood)
			B(1, u * 6.7, 4.3, 1.2, c(255, 178, 84), M.Neon)
		end
		K(10, 1, 2.9, 0, 4.8, 1.45, HOLZ, M.Wood)
		K(7, 4.6, 1.8, 0, 5.8, 0.9, c(140, 150, 166), M.Cobblestone)
		K(5, 4.8, 0.4, 0, 0, 0.3, c(54, 52, 62), M.Slate)
		for i = -1, 1, 2 do Q(3.4, 0.8, i * 0.3, 0.7, 1.2 + i * 0.5, HOLZ, M.Wood, i * 0.3) end
		for i = -1, 1 do K(1, 2.4 - math.abs(i) * 0.9, 0.7, i * 1, 1.4, 1.1, if i == 0 then c(255, 190, 70) else c(255, 122, 48), M.Neon, nil, nil, i * -0.25) end
		R(0.4, 3.4, 0, 7.8, 1.9, BLAU, M.Metal)
		for i = 0, 2 do K(0.35, 2.8, 0.2, 0, 6.4, 2.15, WEISS, nil, nil, nil, i * PI / 3) end
	end,
	gegen = function()
		K(7.4, 1.5, 2.3, 0, 0, 1.3, HOLZH, M.WoodPlanks)
		K(7.2, 0.5, 2.1, 0, 1.5, 1.3, ROT, M.Fabric)
		for _, u in { -1, 1 } do
			-- hohe Lehnstühle
			K(2.5, 1.7, 2.1, u * 6.4, 0, 1.4, HOLZ, M.Wood)
			K(2.5, 6.4, 0.5, u * 6.4, 0, 0.4, HOLZ, M.Wood)
			Zg.fein(true)
			K(1.7, 3.2, 0.2, u * 6.4, 2.4, 0.75, BLAU, M.Fabric)
			Zg.fein(false)
		end
	end,
}
E.schlitten = {
	-- großer roter Schlitten mit geschwungenen Kufen, hoch beladen mit Säcken und Kisten
	blick = function()
		K(12.4, 0.6, 2.9, 0, 0, 1.45, SCHNEE, M.Snow)
		for _, z in { 0.7, 2.4 } do
			K(9.4, 0.4, 0.4, 0.4, 0.7, z, GELB, M.Metal)
			if z < 1 then continue end -- die hintere Kufe verschwindet hinter der vorderen
			T(-4.2, 0.9, z, -5.8, 2.2, z, 0.4, GELB, M.Metal)
			T(-5.8, 2.1, z, -5.4, 3.4, z, 0.4, GELB, M.Metal)
			for _, x in { -2.8, 3.4 } do K(0.4, 1.2, 0.4, x, 1, z, GELB, M.Metal) end
		end
		K(8.8, 2, 2.2, 0.4, 2, 1.55, ROT, M.WoodPlanks)
		K(1, 2.2, 2.2, 4.6, 3.4, 1.55, ROT, M.WoodPlanks, nil, nil, -0.15)
		K(1, 1.2, 2.2, -4, 3.4, 1.55, ROT, M.WoodPlanks, nil, nil, 0.3)
		K(9, 0.35, 2.4, 0.4, 3.8, 1.55, GELB)
		B(2.7, -1.8, 5.1, 1.4, c(168, 122, 84))
		B(2.6, 2.6, 5, 1.5, c(196, 150, 104))
		K(2.4, 2, 1.8, 0.5, 4.1, 1.5, HOLZH, M.WoodPlanks)
		K(1.8, 1.6, 1.6, 0.4, 6.1, 1.4, BLAU)
		K(3, 0.8, 0.8, 1.5, 7.8, 1.2, GRUEN, M.Fabric, nil, nil, 0.15)
	end,
	gegen = function()
		tisch(HOLZH, M.WoodPlanks, HOLZ, M.Wood)
		for _, u in { -1, 1 } do
			for i = 0, 1 do K(2.6 - i * 0.5, 2.1, 2.2 - i * 0.3, u * 6.4, i * 2.1, 1.3, if (i + u) % 2 == 0 then HOLZH else HOLZ, M.WoodPlanks) end
			-- Schneeschuhe an der Wand
			Zg.fein(true)
			for _, v in { -0.7, 0.7 } do
				S(0.2, 1.1, u * 6.4 + v, 6.6, 0.4, HOLZH, nil, PI / 2)
				K(0.9, 2, 0.2, u * 6.4 + v, 4.8, 0.3, HOLZH, M.WoodPlanks)
			end
			Zg.fein(false)
		end
	end,
}

-- ---------- Vulkankrater ----------
local BASALT, GLUT, GLUTR, MESSING = c(104, 90, 94), c(255, 158, 58), c(255, 98, 42), c(222, 156, 76)
E.magmapumpe = {
	-- zwei Kolben drücken glühende Schmelze durch ein dickes Glasrohr
	blick = function()
		K(12.6, 1.3, 2.9, 0, 0, 1.45, BASALT, M.Basalt)
		S(6, 2.5, 0, 1.6, 1.4, GLUTR, M.Neon)
		for i = 0, 3 do S(0.6, 3, 0, 1.3 + i * 2, 1.4, STAHL, M.Metal) end
		for _, u in { -1, 1 } do
			S(3.4, 2.5, u * 4, 1.3, 1.4, STAHLD, M.Metal)
			S(2.6 + u * 0.7, 1.2, u * 4, 4.7, 1.4, STAHL, M.Metal)
			K(2.4, 1, 2, u * 4, 7.2 + u * 0.7, 1.4, MESSING, M.Metal)
			Q(2.4, 1.1, u * 2.2, 2.2, 1.6, MESSING, M.Metal)
			S(8.6, 0.9, u * 6.7, 0, 0.8, MESSING, M.Metal)
			R(0.3, 1.5, u * 4, 3, 2.75, c(250, 240, 220))
			K(0.2, 0.7, 0.2, u * 4, 2.9, 2.95, ROT, nil, nil, nil, u * 0.7)
		end
		K(14.4, 1, 1.2, 0, 8.9, 0.8, STAHLD, M.Metal)
	end,
	gegen = function()
		tresen(STAHLD, M.Metal, STAHL)
		for i = -1, 1 do K(1.2, 0.3, 0.9, i * 2.2, 2.6, 1.3, ({ GLUT, ROT, GLUT })[i + 2]) end
		for _, u in { -1, 1 } do
			S(5, 2.3, u * 6.4, 0, 1.4, BASALT, M.Metal)
			B(2.3, u * 6.4, 5, 1.4, BASALT, M.Metal)
			S(0.5, 2.5, u * 6.4, 1.4, 1.4, MESSING, M.Metal)
			K(0.6, 2, 0.3, u * 6.4, 2.4, 2.6, GLUT, M.Neon)
		end
	end,
}
E.bohrer = {
	-- Tunnelbohrer: ein Kegel aus Stahl bricht mitten durch die Wand
	blick = function()
		R(0.4, 10, 0, 5.2, 0.2, BASALT, M.Rock)
		R(0.6, 8.6, 0, 5.2, 0.3, c(214, 190, 176), M.Rock)
		for _, u in { -1, 1 } do for _, v in { -1, 1 } do K(3.4, 2, 1.1, u * 3.5, 5.2 - 1 + v * 3.3, 0.6, BASALT, M.Rock, nil, nil, u * v * -0.8) end end
		for i, d in { 7.4, 6, 4.6, 3.2, 1.8 } do R(0.6, d, 0, 5.2, 0.3 + (i - 1) * 0.55, if i % 2 == 0 then MESSING else STAHL, M.Metal) end
		for i = 0, 5 do
			local w = i * PI / 3
			local r = 3.3 - (i % 2) * 1.3
			K(0.8, 0.8, 0.8, math.cos(w) * r, 5.2 - 0.4 + math.sin(w) * r, 1 + (i % 2) * 0.8, if i % 2 == 0 then c(236, 190, 70) else STAHLD, M.Metal, nil, nil, w + PI / 4)
		end
		K(9, 0.9, 2.8, 0, 0, 1.4, BASALT, M.Rock)
		for _, u in { -1, 1 } do
			K(1.7, 1.4, 1.6, u * 6.4, 0, 1.4, BASALT, M.Rock, nil, u)
			if u > 0 then K(1, 1, 0.9, 5, 0.8, 2, GLUT, M.Neon, nil, 0.6) end
		end
	end,
	gegen = function()
		tisch(STAHL, M.Metal, STAHLD, M.Metal)
		for _, x in { -2, 2 } do
			B(1.4, x, 3.1, 1.3, c(250, 196, 72))
		end
		regal(-6.4, STAHLD, M.Metal)
		for i = 0, 1 do R(1, 1.5, -6.4, 1.6 + i * 2.2, 0.8, ({ MESSING, STAHL })[i + 1], M.Metal) end
		K(2.7, 2, 2.2, 6.4, 0, 1.3, BASALT, M.Metal)
		for i = 0, 1 do T(5.7 + i * 1.3, 2, 1, 5.7 + i * 1.3, 7, 0.6, 0.6, if i == 0 then MESSING else STAHL, M.Metal, true) end
		K(2.8, 0.4, 0.4, 6.4, 5.8, 0.4, STAHLD, M.Metal)
	end,
}

-- ---------- Atomsiedlung ----------
local MINT, ROSA, CREME, NUSS = c(134, 206, 184), c(246, 150, 150), c(252, 238, 208), c(158, 106, 70)
E.fernsehzimmer = {
	-- Fernseher aus Nussholz, so hoch wie die Wand, mit Fühlern und einem gemalten Sonnenuntergang
	blick = function()
		for _, x in { -4.4, 4.4 } do for _, z in { 0.6, 2.2 } do T(x, 1.4, z, x * 1.12, 0, z, 0.45, NUSS, M.Wood) end end
		K(12, 7, 2.4, 0, 1.4, 1.25, NUSS, M.Wood)
		K(8.4, 5.8, 0.3, -1.4, 2, 2.4, CREME)
		K(7.6, 5, 0.3, -1.4, 2.4, 2.5, c(92, 170, 214))
		K(7.5, 1.35, 0.35, -1.4, 2.45, 2.52, c(214, 148, 92)) -- ringsum etwas kleiner als der Schirm, sonst flimmern die Kanten
		R(0.35, 2.6, -1.4, 4.6, 2.5, c(255, 214, 104))
		for _, x in { -3.6, 1 } do
			K(0.6, 2.2, 0.2, x, 3.4, 2.68, GRUEN)
			K(1.3, 0.5, 0.2, x, 4.1, 2.68, GRUEN)
		end
		for i = 0, 1 do
			R(0.5, 1.5, 4.5, 7 - i * 1.9, 2.6, CREME)
			K(0.3, 1.1, 0.2, 4.5, 6.45 - i * 1.9, 2.9, NUSS, nil, nil, nil, 0.5 + i)
		end
		for i = 0, 2 do K(1.8, 0.25, 0.2, 4.5, 2.4 + i * 0.6, 2.5, CREME) end
		for _, u in { -1, 1 } do
			T(0, 8.4, 1.2, u * 2.4, 10.4, 1, 0.18, STAHL, M.Metal)
			B(0.5, u * 2.4, 10.4, 1, ROSA)
		end
	end,
	gegen = function()
		-- Sofa in Mint, zwei Sessel-Hocker und eine Lampe mit Schirm
		K(7.4, 1.6, 2.4, 0, 0, 1.4, MINT)
		K(7.4, 1.3, 0.7, 0, 1.6, 0.5, MINT)
		for _, x in { -1.2, 1.2 } do K(1.4, 1, 0.5, x * 1.6, 1.6, 1.1, if x < 0 then ROSA else c(255, 206, 110)) end
		K(2.6, 2.4, 1.8, -6.4, 0, 1, NUSS, M.Wood)
		K(1.8, 1.1, 1, -6.4, 2.4, 1, ROSA)
		R(0.2, 0.8, -6.7, 3, 1.55, CREME)
		S(0.4, 1.9, 6.4, 0, 1.4, NUSS, M.Wood)
		S(4.8, 0.3, 6.4, 0.4, 1.4, STAHL, M.Metal)
		S(1.6, 2.4, 6.4, 5, 1.4, c(255, 206, 110))
		S(0.3, 2.6, 6.4, 5, 1.4, CREME)
	end,
}
E.eisdiele = {
	-- eine Eistüte bis unter die Decke: Waffel, drei Kugeln, Kirsche
	blick = function()
		K(10, 1.3, 2.9, 0, 0, 1.45, ROSA)
		K(10.2, 0.3, 2.9, 0, 1.3, 1.45, CREME)
		for i, d in { 0.9, 1.5, 2.1, 2.7 } do S(0.85, d, 0, 1.6 + (i - 1) * 0.85, 1.45, if i % 2 == 0 then c(232, 172, 98) else c(214, 148, 78)) end
		S(0.4, 2.9, 0, 5, 1.45, c(240, 188, 116))
		B(2.9, -1.1, 6.3, 1.45, c(255, 170, 190))
		B(2.9, 1.1, 6.3, 1.45, c(255, 242, 206))
		B(2.8, 0, 8.2, 1.45, c(156, 104, 74))
		B(0.9, 0, 9.8, 1.45, ROT)
		K(0.5, 2.6, 0.5, 1.5, 7.4, 1.2, c(232, 172, 98), nil, nil, nil, -0.5)
		for _, u in { -1, 1 } do
			-- Barhocker und Streifen an der Wand
			S(0.3, 1.6, u * 6.6, 0, 1.5, STAHL, M.Metal)
			S(2.4, 0.4, u * 6.6, 0.3, 1.5, STAHL, M.Metal)
			S(0.6, 1.9, u * 6.6, 2.6, 1.5, if u < 0 then MINT else ROSA)
			for i = 0, 1 do R(0.2, 2.2 - i * 1.1, u * 5.2, 7, 0.2 + i * 0.1, if i == 0 then MINT else CREME) end
			S(1.4, 1, u * 3.4, 1.6, 1.5, if u < 0 then c(255, 206, 110) else MINT)
			B(1.1, u * 3.4, 3.1, 1.5, if u < 0 then ROSA else CREME)
		end
	end,
	gegen = function()
		-- Tresen mit Eistöpfen, zwei runde Sitzecken
		tresen(MINT, M.SmoothPlastic, CREME)
		for i = -2, 2 do S(0.35, 1.2, i * 1.4, 2.6, 1.2, ({ ROSA, CREME, c(156, 104, 74), MINT, c(255, 206, 110) })[i + 3]) end
		for _, u in { -1, 1 } do
			K(2.8, 1.7, 2.2, u * 6.4, 0, 1.3, ROSA)
			K(2.8, 3, 0.6, u * 6.4, 1.7, 0.4, ROSA)
			K(2.8, 0.4, 0.7, u * 6.4, 4.7, 0.4, CREME)
		end
	end,
}

return E
