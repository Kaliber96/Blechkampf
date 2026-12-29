--!strict
-- Einrichtung der begehbaren Räume, Teil 1 (siehe Innen.luau). blick: der große Blickfang an der Stirnwand (höchstens 11 breit, 3,2 tief, 10 hoch),
-- gegen: Möbel an der Wand gegenüber (dort sitzt in der Mitte ein Fenster: bis 4 nach links und rechts nicht höher als 3), mitte: was von der Decke hängt.
-- Maße: Boden = 0, Wand = z 0, +Z in den Raum. In der Mitte bleiben 16 × 16 Studs frei.
local Zg = require(script.Parent.Innenzeug)
local M = Enum.Material
local c = Color3.fromRGB
local PI = math.pi
local K, S, R, Q, B, T, zahnrad = Zg.K, Zg.S, Zg.R, Zg.Q, Zg.B, Zg.T, Zg.zahnrad

export type Einrichtung = { blick: () -> (), gegen: () -> (), mitte: (() -> ())? }
local E: { [string]: Einrichtung } = {}

-- ---------- Kirschgarten ----------
local HOLZ, HOLZH, PAPIER = c(112, 70, 48), c(190, 142, 92), c(250, 240, 214)
E.teehaus = {
	-- großes rundes Gartenfenster mit blühendem Kirschzweig, davor die Teebank mit einem riesigen gusseisernen Kessel
	blick = function()
		R(0.3, 8.9, 0, 5.8, 0.15, HOLZ, M.Wood)
		R(0.4, 7.8, 0, 5.8, 0.2, c(150, 198, 186))
		T(-3.6, 3.4, 0.5, -0.4, 5.6, 0.5, 0.42, c(94, 62, 50), M.Wood)
		T(-0.4, 5.6, 0.5, 2.8, 7.4, 0.5, 0.3, c(94, 62, 50), M.Wood)
		for i, p in { { -1.6, 5.2, 1.5 }, { 0.5, 8.1, 1.7 }, { 2.7, 7.4, 1.8 }, { 1.2, 6.2, 1.2 } } do B(p[3], p[1], p[2], 0.5, if i % 2 == 0 then c(255, 176, 204) else c(250, 142, 184)) end
		K(9, 1.1, 2.6, 0, 0, 1.7, HOLZH, M.WoodPlanks)
		S(1.5, 2.5, 0, 1.1, 1.7, c(52, 58, 66), M.Metal)
		B(0.7, 0, 2.7, 1.7, c(206, 150, 70), M.Metal)
		T(1.1, 1.9, 1.7, 2, 2.7, 1.7, 0.36, c(52, 58, 66), M.Metal)
	end,
	-- Teeschrank links, Sitzbank unter dem Fenster, Schale mit Zweigen rechts
	gegen = function()
		K(2.8, 6.4, 1.6, -6, 0, 0.8, HOLZ, M.Wood)
		K(7.4, 1.4, 2, 0, 0, 1.1, HOLZH, M.WoodPlanks)
		Zg.schmuck(true)
		K(2.4, 5.5, 0.2, -6, 0.5, 1.6, HOLZH, M.WoodPlanks)
		Zg.schmuck(false)
		Zg.fein(true)
		for i = -1, 1 do K(2, 0.4, 1.7, i * 2.4, 1.4, 1.1, ({ c(214, 104, 120), c(244, 226, 190), c(96, 146, 128) })[i + 2], M.Carpet) end
		Zg.fein(false)
		S(2.2, 1.9, 6, 0, 1.2, c(74, 118, 150))
		for i = -1, 1 do T(6, 2.1, 1.2, 6 + i * 1.1, 5.4 - math.abs(i) * 0.7, 1, 0.2, c(94, 62, 50), M.Wood) end
		for i = -1, 1 do B(1.2, 6 + i * 1.1, 5.4 - math.abs(i) * 0.7, 1, c(255, 176, 204)) end
	end,
	mitte = function()
		for _, x in { -7.4, 7.4 } do
			S(1.6, 1.5, x, 8.6, 0, PAPIER)
		end
	end,
}
E.schirme = {
	-- ein riesiger, halb fertiger Papierschirm lehnt an der Wand: Farbringe, Rippen, Griff nach vorn
	blick = function()
		K(10.6, 0.9, 2.8, 0, 0, 1.4, HOLZH, M.WoodPlanks)
		R(0.5, 8.8, 0, 5.5, 0.9, c(238, 122, 158))
		R(0.6, 6.8, 0, 5.5, 1, c(252, 236, 222))
		R(0.7, 4.2, 0, 5.5, 1.1, c(238, 122, 158))
		R(0.9, 1.4, 0, 5.5, 1.2, HOLZ, M.Wood)
		Zg.schmuck(true)
		for i = 0, 5 do
			local w = i * PI / 6
			Zg.fein(i % 2 == 1)
			T(-math.cos(w) * 4.5, 5.5 - math.sin(w) * 4.5, 1.42, math.cos(w) * 4.5, 5.5 + math.sin(w) * 4.5, 1.42, 0.16, HOLZ, M.Wood)
		end
		Zg.fein(false)
		Zg.schmuck(false)
		T(0, 5.5, 1.2, 0, 1.4, 2.6, 0.34, HOLZH, M.Wood)
		for i, x in { -4.3, 4.3 } do
			S(1.1, 1.1, x, 0.9, 2, ({ c(96, 170, 176), c(246, 196, 92) })[i])
		end
	end,
	-- Regal mit zusammengeklappten Schirmen links, Werktisch unter dem Fenster, Papierrollen rechts
	gegen = function()
		K(3, 0.4, 1.8, -6, 0.6, 1, HOLZ, M.Wood)
		for i = 0, 2 do S(5.4, 0.6, -7 + i, 0.9, 0.9, ({ c(238, 122, 158), c(96, 170, 176), c(246, 196, 92), c(150, 120, 190) })[i + 1], nil, -0.08) end
		K(7.4, 0.3, 2.2, 0, 2.3, 1.3, HOLZH, M.WoodPlanks)
		for _, x in { -3.2, 3.2 } do K(0.5, 2.3, 1.8, x, 0, 1.3, HOLZ, M.Wood) end
		for i = 0, 2 do
			Zg.fein(i > 0)
			Q(2.8, 0.7, 6.1, 0.5 + i * 0.75, 1.1 + (i % 2) * 0.35, ({ PAPIER, c(255, 196, 214), c(196, 226, 220) })[i + 1])
		end
		Zg.fein(false)
		K(3, 2.6, 0.2, 6.1, 4.2, 0.1, PAPIER)
	end,
	-- drei offene Schirme hängen kopfüber an der Decke
	mitte = function()
		for i = -1, 1 do
			local x, z, f = i * 6.6, if i == 0 then 0 else 3, ({ c(96, 170, 176), c(246, 196, 92), c(150, 120, 190) })[i + 2]
			if i == 0 then x, z = 0, -5 end
			S(0.3, 4, x, 8.9, z, f)
			S(0.4, 2.4, x, 9.2, z, PAPIER)
		end
	end,
}

-- ---------- Werkhalle ----------
local GELB, STAHL, STAHLD = c(238, 180, 58), c(150, 160, 176), c(74, 82, 98)
E.getriebe = {
	-- ein Räderwerk, größer als ein Roboter: drei Zahnräder greifen ineinander
	blick = function()
		K(13, 9.6, 0.3, 0, 0, 0.15, STAHLD, M.Metal)
		zahnrad(3.3, 0.8, -2.6, 4.6, 1.1, 10, 0, GELB, STAHLD, nil, true)
		zahnrad(2.1, 0.8, 2.65, 5.7, 1.1, 8, 0.2, c(208, 104, 62), STAHLD, nil, true)
		zahnrad(1.4, 0.8, 4.2, 2.3, 1.1, 6, 0.1, c(90, 156, 176), STAHLD, nil, true)
		K(12, 0.8, 2.6, 0, 0, 1.4, STAHLD, M.Metal)
	end,
	gegen = function()
		-- Werkbank unter dem Fenster, Werkzeugschrank, Fässer
		K(7.4, 0.4, 2.2, 0, 2.4, 1.3, c(186, 134, 82), M.WoodPlanks)
		for _, x in { -3.3, 3.3 } do K(0.6, 2.4, 1.9, x, 0, 1.3, STAHLD, M.Metal) end
		K(2.8, 6.6, 1.6, -6.2, 0, 0.8, c(196, 78, 62), M.Metal)
		Zg.schmuck(true)
		K(2.4, 5.6, 0.2, -6.2, 0.6, 1.6, c(222, 104, 82), M.Metal)
		Zg.schmuck(false)
		S(3, 2.1, 6.4, 0, 1.4, c(70, 132, 160), M.Metal)
	end,
}
E.presse = {
	-- Hydraulikpresse: zwischen zwei Säulen drückt ein Stempel auf einen glühenden Block
	blick = function()
		K(10, 1.6, 2.9, 0, 0, 1.45, STAHLD, M.Metal)
		K(9.4, 1.9, 2.4, 0, 8, 1.3, GELB, M.Metal)
		for _, x in { -3.8, 3.8 } do
			S(6.4, 1.2, x, 1.6, 1.4, STAHL, M.Metal)
			Zg.fein(true)
			K(1.7, 1.2, 0.2, x, 8.35, 2.55, STAHLD, M.Metal)
			Zg.fein(false)
		end
		S(3, 1.9, 0, 5.2, 1.4, STAHL, M.Metal)
		K(5, 1.1, 2.4, 0, 4.4, 1.4, GELB, M.Metal)
		K(3, 1.2, 1.7, 0, 1.8, 1.4, c(255, 128, 42), M.Neon)
		for _, x in { -6.6, 6.6 } do
			S(5, 1.7, x, 0, 1.2, c(196, 78, 62), M.Metal)
			T(x, 5, 1.2, x * 0.68, 8.9, 1.2, 0.4, c(52, 56, 66), M.Metal)
		end
	end,
	gegen = function()
		K(7.4, 2.4, 2, 0, 0, 1.1, STAHLD, M.Metal)
		K(6.6, 0.5, 1.4, 0, 2.4, 1.1, STAHL, M.Metal)
		for _, u in { -1, 1 } do
			K(2.6, 2.4, 2.4, u * 6.3, 0, 1.4, c(196, 146, 90), M.WoodPlanks)
			K(1.9, 1.8, 1.8, u * 6.3, 2.4, 1.3, c(214, 164, 104), M.WoodPlanks)
		end
	end,
}

-- ---------- Neonkreuzung ----------
local LILA, NACHTB, CYAN, PINK = c(98, 74, 170), c(48, 42, 84), c(84, 226, 255), c(255, 98, 196)
E.greifer = {
	-- Greifautomat, so groß wie die Wand: hinter Glas liegen bunte Kugeln, oben hängt die Zange
	blick = function()
		K(10, 2.6, 2.9, 0, 0, 1.45, LILA, M.Metal)
		K(10, 1.5, 2.9, 0, 8.6, 1.45, LILA, M.Metal)
		K(9.4, 6, 0.3, 0, 2.6, 0.2, c(176, 150, 236))
		for _, x in { -4.7, 4.7 } do K(0.5, 6, 0.5, x, 2.6, 2.6, PINK, M.Neon) end
		K(9.6, 0.4, 0.2, 0, 8.9, 2.95, CYAN, M.Neon)
		for i = 0, 8 do B(1.5 + (i % 3) * 0.15, -3.6 + i * 0.9, 3.2 + (i % 2) * 0.6, 1 + (i % 3) * 0.35, ({ c(255, 206, 84), PINK, CYAN, c(130, 230, 120) })[i % 4 + 1]) end
		S(1.9, 0.3, 0.6, 6.7, 1.4, c(210, 214, 230), M.Metal)
		S(0.5, 1.5, 0.6, 6.4, 1.4, c(210, 214, 230), M.Metal)
		for _, u in { -1, 1 } do T(0.6 + u * 0.6, 6.5, 1.4, 0.6 + u * 0.9, 5.1, 1.4, 0.3, c(210, 214, 230), M.Metal) end
		K(3, 1.4, 0.3, 2.6, 0.5, 2.9, NACHTB)
		K(2.4, 0.5, 0.9, -2.6, 2.4, 2.6, NACHTB, M.Metal)
		S(0.9, 0.3, -3.1, 2.8, 2.6, c(210, 214, 230), M.Metal)
		B(0.6, -3.1, 3.8, 2.6, PINK)
	end,
	gegen = function()
		-- zwei Spielautomaten, dazwischen eine Bank
		for _, u in { -1, 1 } do
			K(2.8, 6.2, 1.6, u * 6.3, 0, 0.8, if u < 0 then c(60, 110, 190) else c(190, 66, 140), M.Metal)
			K(2.8, 1, 2.6, u * 6.3, 2.2, 1.3, NACHTB, M.Metal)
			K(2.2, 1.8, 0.2, u * 6.3, 3.8, 1.62, if u < 0 then CYAN else PINK, M.Neon)
			K(2.8, 0.9, 1.9, u * 6.3, 6.2, 0.95, c(255, 206, 84))
			B(0.45, u * 6.3 - 0.6, 3.45, 2.1, c(255, 206, 84))
		end
		K(7, 1.6, 1.9, 0, 0, 1, LILA)
		K(6.8, 0.4, 1.7, 0, 1.6, 1, PINK)
	end,
}
E.rechenkern = {
	-- Rechenkern: leuchtende Säule in einem Turm aus Ringen, links und rechts Schränke mit Lämpchen
	blick = function()
		S(1.2, 3, 0, 0, 1.5, NACHTB, M.Metal)
		S(8.6, 1.5, 0, 1, 1.5, CYAN, M.Neon)
		for i = 0, 4 do S(0.7, 2.9 - (i % 2) * 0.5, 0, 1.9 + i * 1.7, 1.5, if i % 2 == 0 then LILA else c(150, 130, 220), M.Metal) end
		for _, u in { -1, 1 } do
			for j = 0, 1 do
				local x = u * (3.7 + j * 2.7)
				K(2.4, 7.6 - j, 2, x, 0, 1, NACHTB, M.Metal)
				for i = 0, 2 do K(1.8, 0.35, 0.15, x, 1.6 + i * 1.9, 2.02, ({ PINK, CYAN, c(130, 230, 120) })[(i + j) % 3 + 1], M.Neon) end
			end
			T(u * 3.7, 7.6, 1.2, 0, 9.4, 1.4, 0.4, PINK)
		end
	end,
	gegen = function()
		K(7.6, 2.5, 2, 0, 0, 1.1, NACHTB, M.Metal)
		K(7, 0.2, 1.4, 0, 2.5, 1.3, c(150, 130, 220))
		for i = -1, 1 do K(1.3, 0.12, 0.7, i * 2, 2.7, 1.3, ({ PINK, CYAN, PINK })[i + 2], M.Neon) end
		for _, u in { -1, 1 } do
			K(2.6, 6.8, 1.8, u * 6.4, 0, 0.9, LILA, M.Metal)
			K(1.9, 1.9, 0.15, u * 6.4, 4, 1.85, CYAN, M.Neon)
			K(1.9, 0.4, 0.15, u * 6.4, 2.6, 1.85, NACHTB)
		end
	end,
}

-- ---------- Tempelhof ----------
local STEIN, STEINH, TON, TOND = c(196, 178, 136), c(232, 218, 184), c(198, 112, 70), c(150, 78, 48)
-- Krug: Fuß, Bauch, Hals, Rand (h = Höhe des Bauchs)
local function krug(d: number, x: number, y: number, z: number, f: Color3, ring: Color3)
	S(d * 0.35, d * 0.6, x, y, z, f)
	S(d * 0.6, d, x, y + d * 0.3, z, f)
	S(d * 0.16, d * 1.03, x, y + d * 0.5, z, ring)
	S(d * 0.35, d * 0.5, x, y + d * 0.88, z, f)
	S(d * 0.12, d * 0.72, x, y + d * 1.2, z, ring)
end
E.toepferei = {
	-- Brennofen aus Ziegeln mit glühendem Maul, daneben ein Krug, so groß wie ein Roboter
	blick = function()
		K(6.4, 4.6, 2.8, -2.6, 0, 1.4, TON, M.Brick)
		K(5, 1.6, 2.4, -2.6, 4.6, 1.3, TON, M.Brick)
		K(1.8, 4.6, 1.8, -2.6, 6.2, 1.1, TOND, M.Brick)
		K(3.4, 2.8, 0.3, -2.6, 0.9, 2.75, c(70, 46, 40), M.Brick)
		K(2.6, 2, 0.3, -2.6, 1.1, 2.85, c(255, 146, 50), M.Neon)
		K(4, 0.5, 0.5, -2.6, 3.7, 2.75, STEINH, M.Limestone)
		krug(2.9, 3.4, 0, 1.55, c(72, 134, 152), STEINH)
		krug(1.8, 6.4, 0, 1.2, TON, TOND)
		K(3.2, 0.4, 1.5, 5.6, 5.6, 0.8, c(140, 98, 62), M.Wood)
		krug(1.1, 5.6, 6, 0.8, STEINH, TOND)
	end,
	gegen = function()
		-- Töpferscheibe, Regal mit Schalen, Tonblöcke
		K(7.4, 1.5, 2, 0, 0, 1.1, STEIN, M.Limestone)
		for i = -1, 1 do S(0.7, 1.4, i * 2.3, 1.5, 1.1, ({ TON, STEINH, c(72, 134, 152) })[i + 2]) end
		S(1.8, 1, -6.3, 0, 1.4, TOND, M.Wood)
		S(0.4, 2.6, -6.3, 1.8, 1.4, STEINH, M.Limestone)
		S(1.3, 1.1, -6.3, 2.2, 1.4, TON)
		for i = 0, 2 do K(2.6, 0.35, 1.5, 6.4, 1.4 + i * 1.9, 0.8, c(140, 98, 62), M.Wood) end
		for _, u in { -1, 1 } do K(0.35, 6.4, 1.5, 6.4 + u * 1.3, 0, 0.8, c(140, 98, 62), M.Wood) end
		for i = 0, 2 do S(0.9, 1.1, 6 + (i % 2) * 0.9, 1.75 + i * 1.9, 0.8, ({ c(72, 134, 152), TON, STEINH })[i + 1]) end
	end,
}
E.sternkunde = {
	-- Himmelskugel: drei Messingringe um eine blaue Kugel, dahinter eine Tafel mit einem Sternbild
	blick = function()
		R(0.3, 9.6, 0, 5.4, 0.15, c(48, 66, 116))
		R(0.2, 10.2, 0, 5.4, 0.1, c(206, 158, 74), M.Metal)
		local st = { { -3.4, 6.6 }, { -2.2, 8.6 }, { 2.4, 8.7 }, { 3.6, 6.4 }, { 2.9, 3 }, { -3, 3.2 } }
		for i, p in st do
			B(0.5, p[1], p[2], 0.4, c(255, 232, 160))
			local q = st[i % #st + 1]
			if i ~= 2 and i ~= 5 then T(p[1], p[2], 0.35, q[1], q[2], 0.35, 0.1, c(200, 206, 230)) end
		end
		S(1.2, 2.8, 0, 0, 1.5, STEINH, M.Limestone)
		S(1.7, 0.6, 0, 1.2, 1.5, c(206, 158, 74), M.Metal)
		B(2.6, 0, 5.1, 1.6, c(84, 146, 196))
		R(0.3, 5, 0, 5.1, 1.2, c(226, 178, 88), M.Metal)
		R(0.35, 4.3, 0, 5.1, 1.25, c(48, 66, 116))
		Q(4.6, 0.25, 0, 5.1, 1.6, c(226, 178, 88), M.Metal, 0, 0.5)
	end,
	gegen = function()
		K(7.4, 0.35, 2.2, 0, 2.4, 1.3, c(140, 98, 62), M.Wood)
		for _, x in { -3.2, 3.2 } do K(0.5, 2.4, 1.9, x, 0, 1.3, c(110, 76, 50), M.Wood) end
		K(3, 0.1, 1.5, -1, 2.75, 1.3, STEINH)
		Q(1.8, 0.4, 2, 2.95, 1.2, c(232, 210, 160))
		for _, u in { -1, 1 } do
			K(2.6, 6.4, 1.4, u * 6.4, 0, 0.7, c(110, 76, 50), M.Wood)
			for i = 0, 2 do K(2.1, 1.3, 0.3, u * 6.4, 0.7 + i * 1.9, 1.4, ({ c(168, 78, 62), c(72, 134, 152), c(206, 158, 74) })[(i + u) % 3 + 1]) end
		end
	end,
}

-- ---------- Mondbasis ----------
local WEISS, GRAU, ORANGE, HBLAU = c(222, 228, 238), c(120, 130, 150), c(240, 136, 56), c(120, 214, 255)
E.labor = {
	-- drei große Zuchtröhren: in jeder wächst eine andere Pflanze
	blick = function()
		K(13.6, 1.2, 2.9, 0, 0, 1.45, WEISS, M.Metal)
		K(13.6, 1, 2.6, 0, 9, 1.3, WEISS, M.Metal)
		K(13, 0.3, 0.2, 0, 0.5, 2.9, ORANGE, M.Neon)
		for i = -1, 1 do
			local x = i * 4.5
			Zg.klar(S(7.8, 2.8, x, 1.2, 1.5, ({ c(150, 240, 190), HBLAU, c(214, 176, 255) })[i + 2]), 0.6)
			S(0.7, 3, x, 1.2, 1.5, GRAU, M.Metal)
			S(0.6, 3, x, 8.4, 1.5, GRAU, M.Metal)
			S(0.4, 2.3, x, 1.9, 1.5, c(120, 88, 66))
			S(3.4, 0.35, x, 2.2, 1.5, c(76, 150, 84))
			if i == -1 then for j = 0, 2 do B(1.5 - j * 0.3, x, 4 + j * 1.2, 1.5, c(96, 190, 96)) end end
			if i == 0 then
				B(1.9, x, 6, 1.5, c(255, 120, 120))
				B(0.8, x, 7.1, 1.5, c(255, 210, 90))
			end
			if i == 1 then for j = 0, 2 do T(x, 3.4 + j, 1.5, x + (if j % 2 == 0 then 0.9 else -0.9), 4.6 + j, 1.5, 0.35, c(120, 210, 120)) end end
		end
	end,
	gegen = function()
		K(7.6, 2.5, 2, 0, 0, 1.1, WEISS, M.Metal)
		K(7.6, 0.25, 2.2, 0, 2.5, 1.1, GRAU, M.Metal)
		for i = -1, 1 do S(0.9, 0.7, i * 1.6, 2.7, 1.1, ({ c(130, 230, 130), ORANGE, HBLAU })[i + 2]) end
		K(2.8, 6.6, 1.6, -6.4, 0, 0.8, WEISS, M.Metal)
		K(2.2, 2.4, 0.2, -6.4, 3.4, 1.6, c(60, 84, 120))
		K(1.5, 0.25, 0.25, -6.4, 4.5, 1.7, HBLAU, M.Neon)
		K(1, 0.25, 0.25, -6.7, 3.9, 1.7, c(130, 230, 130), M.Neon)
		S(5, 2, 6.4, 0, 1.3, ORANGE, M.Metal)
		B(2, 6.4, 5, 1.3, WEISS)
		S(0.5, 2.2, 6.4, 2.2, 1.3, WEISS, M.Metal)
	end,
}
E.mondauto = {
	-- Mondauto auf der Rampe, schaut aus der Wand: vier dicke Räder, Kabine, Schüssel
	blick = function()
		K(12, 0.8, 2.9, 0, 0, 1.45, GRAU, M.DiamondPlate)
		R(0.3, 9.6, 0, 5.4, 0.15, c(74, 96, 150))
		K(8.4, 1.3, 2.2, 0, 2.4, 1.3, ORANGE, M.Metal)
		for _, x in { -3.6, 0, 3.6 } do
			R(1.3, 2.7, x, 2.15, 2.2, c(52, 58, 72), M.Metal)
			R(1.5, 1.2, x, 2.15, 2.2, ORANGE, M.Metal)
		end
		K(4, 2.4, 2.2, -1.6, 3.7, 1.3, WEISS)
		K(3, 1.5, 0.3, -1.6, 4.2, 2.35, HBLAU)
		K(4.2, 0.4, 2.4, -1.6, 6.1, 1.3, ORANGE, M.Metal)
		K(3, 1.5, 1.8, 2.5, 3.7, 1.3, c(222, 178, 90), M.Metal)
		S(2.6, 0.3, 2.6, 5.2, 1.2, GRAU, M.Metal)
		R(0.3, 3, 2.6, 8, 1.2, WEISS)
		R(0.5, 1, 2.6, 8, 1.4, ORANGE, M.Metal)
		for _, x in { -3.4, 0.2 } do R(0.3, 0.9, x, 3.2, 2.5, c(255, 240, 196), M.Neon) end
		for _, x in { -6.8, 6.8 } do S(6, 0.9, x, 0, 0.8, ORANGE, M.Metal) end
	end,
	gegen = function()
		-- Raumanzüge in zwei Nischen, dazwischen eine Bank mit Helmen
		for _, u in { -1, 1 } do
			local x = u * 6.4
			K(2.9, 7, 0.4, x, 0, 0.2, GRAU, M.Metal)
			K(1.7, 2.3, 1.1, x, 2.4, 1, WEISS)
			for _, v in { -1, 1 } do
				K(0.7, 2.4, 0.9, x + v * 0.45, 0, 1, WEISS)
				K(0.6, 2.1, 0.8, x + v * 1.15, 2.5, 1, ORANGE)
			end
			B(1.6, x, 5.4, 1, WEISS)
			K(1, 0.7, 0.3, x, 5.05, 1.7, c(222, 178, 90))
		end
		K(7, 1.7, 1.8, 0, 0, 1, GRAU, M.Metal)
		for _, x in { -1.8, 1.8 } do B(1.4, x, 2.3, 1, WEISS) end
	end,
}

return E
