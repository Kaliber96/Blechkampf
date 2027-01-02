--!strict
-- Aussehen der Skins, Teil 3 von 3: Feuer, Strom, Weltall, Lampe, Glitzer, dazu der Drachenfürst (mythisch).
-- GRUND: Material, Glanz, Leuchtfarbe (baut Bau.luau gleich ein). KOPFSCHMUCK: siehe SkinBild.kroneHoch. BAU[Name](w): alles Übrige, gebaut beim Spieler.
local Werk = require(script.Parent.SkinWerk)
local Fo = require(script.Parent.SkinForm)
type Bauer = Werk.Bauer
type Zug = Werk.Zug
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local sin, cos, abs, max, min, PI = math.sin, math.cos, math.abs, math.max, math.min, math.pi
local FA = Werk.FARBE
local WEISS, SCHWARZ, ORANGE, GELB, CYAN, BLAU, LILA = FA.WEISS, FA.SCHWARZ, FA.ORANGE, FA.GELB, FA.CYAN, FA.BLAU, FA.LILA

local T = Werk.teil()
local BAU = T.BAU
Werk.grund(T, "Feuer", M.SmoothPlastic, 0.06, ORANGE)
Werk.grund(T, "Lava", M.CrackedLava, 0, ORANGE)
Werk.grund(T, "Magmariss", M.Basalt, 0, C(255, 90, 20))
Werk.grund(T, "Drachenglut", M.Pebble, 0.04, C(255, 110, 20))
Werk.grund(T, "Drachenfürst", M.Metal, 0.1, C(255, 74, 24)) -- mythisch, nur aus dem Pass+ (Fortschritt.luau)
Werk.grund(T, "Neon", M.SmoothPlastic, 0.1, CYAN)
Werk.grund(T, "Matrix", M.SmoothPlastic, 0.08, C(50, 255, 110))
Werk.grund(T, "Schaltkreis", M.SmoothPlastic, 0.1, C(80, 255, 140))
Werk.grund(T, "Hochspannung", M.SmoothPlastic, 0.1, C(110, 190, 255))
Werk.grund(T, "Plasmakern", M.SmoothPlastic, 0.14, C(120, 200, 255))
Werk.grund(T, "Gewitter", M.SmoothPlastic, 0.08, C(170, 190, 255))
Werk.grund(T, "Galaxie", M.SmoothPlastic, 0.12, LILA)
Werk.grund(T, "Sternbild", M.SmoothPlastic, 0.12, C(190, 215, 255))
Werk.grund(T, "Schwarzes Loch", M.SmoothPlastic, 0.05, C(190, 90, 255))
Werk.grund(T, "Zwielicht", M.SmoothPlastic, 0.14, C(180, 150, 255))
Werk.grund(T, "Polarlicht", M.SmoothPlastic, 0.12, C(80, 255, 190))
Werk.grund(T, "Lavalampe", M.SmoothPlastic, 0.14, C(255, 120, 60))
Werk.grund(T, "Holo-Glitzer", M.Foil, 0.3, C(200, 160, 255))
T.NEU["Hochspannung"] = true
T.NEU["Drachenfürst"] = true
T.NEU["Holo-Glitzer"] = true
T.NEU["Lavalampe"] = true
T.NEU["Polarlicht"] = true
T.NEU["Zwielicht"] = true
T.NEU["Schwarzes Loch"] = true
T.NEU["Sternbild"] = true
T.NEU["Galaxie"] = true
T.NEU["Gewitter"] = true
T.NEU["Plasmakern"] = true
T.NEU["Schaltkreis"] = true
T.NEU["Matrix"] = true
T.NEU["Neon"] = true
T.NEU["Drachenglut"] = true
T.NEU["Magmariss"] = true
T.NEU["Lava"] = true
T.NEU["Feuer"] = true
T.KOPFSCHMUCK["Feuer"] = 3.1
T.KOPFSCHMUCK["Drachenfürst"] = 2.75
T.KOPFSCHMUCK["Gewitter"] = 3.14
T.KOPFSCHMUCK["Plasmakern"] = 2.8
T.KOPFSCHMUCK["Schaltkreis"] = 2.5
T.KOPFSCHMUCK["Neon"] = 2.28
T.KOPFSCHMUCK["Galaxie"] = 2.3
T.KOPFSCHMUCK["Polarlicht"] = 2.3
T.KOPFSCHMUCK["Drachenglut"] = 2.32
T.KOPFSCHMUCK["Lavalampe"] = 3.2
T.KOPFSCHMUCK["Holo-Glitzer"] = 2.45
T.KOPFSCHMUCK["Hochspannung"] = 2.62

-- ---------- Bauteile nur für diesen Teil ----------
-- Flamme: Körperteil, Fuß (sie lodert nach +y), Breite, Höhe, aus wie vielen Teilen (1 Zunge · 2 Bauch und Zunge · 3 dazu der helle Kern)
type Flamme = { any }
local function lodern(w: Bauer, liste: { Flamme }, farben: { Color3 })
	local z: { any } = {}
	for i, e in liste do
		local b, h, n = e[3] :: number, e[4] :: number, e[5] :: number
		local seite = if i % 2 == 0 then 0.22 else -0.22 -- die Zungen biegen sich abwechselnd nach links und rechts
		local t: any = { lage = e[2], nr = i }
		if n == 1 then
			t.spitze, t.oben = w.zn(e[1], "c", V(b, h, b * 0.85), farben[2], M.Neon), CF(0, h * 0.44, 0)
		else
			t.bauch, t.unten = w.zn(e[1], "e", V(b, h * 0.64, b * 0.86), farben[1], M.Neon), CF(0, h * 0.24, 0)
			t.spitze, t.oben = w.zn(e[1], "c", V(b * 0.82, h * 0.74, b * 0.7), farben[1], M.Neon), CF(0, h * 0.3, 0) * W(0, 0, seite) * CF(0, h * 0.34, 0)
			if n > 2 then t.kern, t.mitte = w.zn(e[1], "e", V(b * 0.52, h * 0.52, b * 0.98), farben[3], M.Neon), CF(0, h * 0.2, 0) end
		end
		table.insert(z, t)
	end
	w.immer(function(t, v)
		local wind = min(0.75, v * 0.045) -- beim Laufen wehen sie nach hinten
		for _, e: any in z do
			local i = e.nr
			local f = sin(t * 9 + i * 2.1) * sin(t * 5.3 + i)
			local cf = e.lage * W(wind, 0, sin(t * 6.4 + i * 1.7) * 0.13)
			w.stell(e.spitze, cf * W(0, 0, f * 0.12) * e.oben)
			if e.bauch then w.stell(e.bauch, cf * e.unten) end
			if e.kern then w.stell(e.kern, cf * e.mitte) end
			if e.spitze then e.spitze.teil.Color = farben[1]:Lerp(farben[2], 0.5 + 0.5 * f) end
		end
	end)
end
BAU["Feuer"] = function(w: Bauer)
	if w.hut then w.tief = 0.16 end
	local AUSSEN, MITTE, KERN, EISEN = w.frei(C(255, 84, 16), 0.12), w.frei(C(255, 138, 34), 0.3), w.frei(C(255, 226, 110), 0.72), C(44, 38, 42)
	w.weg({ "BrustL", "BrustR", "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Stirn", "Ohr", "Finger" })
	-- Kopf: schmale Maske, nach unten spitz; darüber brennt der Schopf
	Fo.kopf(w, "e", V(1.08, 1.2, 1.12), -0.15)
	Fo.visier(w, "e", V(0.94, 0.44, 0.5), CF(0, 1.45, -0.38))
	Fo.augen(w, "e", V(0.36, 0.15, 0.1), 0.23, 1.46, -0.63, 0.36)
	w.setze("Kinn", { form = "c", g = V(0.66, 0.62, 0.36), cf = CF(0, 0.98, -0.45) * W(PI - 0.2, 0, 0), ton = 0.12 })
	-- Rumpf: schlanker Ofen; vorn die runde Ofentür, die Glut ist das Brustlicht
	w.setze("Bauch", { form = "e", g = V(1.32, 1.42, 1.08) })
	w.setze("Kragen", { form = "e", g = V(1.0, 0.36, 0.92), cf = CF(0, 1.0, 0), ton = -0.45 })
	w.setze("Lampenring", { g = V(0.16, 0.86, 0.86), cf = CF(0, 0.44, -0.52) * Fo.VORN, farbe = EISEN })
	w.setze("Brustlicht", { g = V(0.16, 0.62, 0.62), cf = CF(0, 0.44, -0.56) * Fo.VORN })
	w.setze("Tornister", { form = "q", g = V(0.86, 1.06, 0.4), cf = CF(0, 0.44, 0.6), farbe = EISEN })
	w.setze("Schurz", { form = "c", g = V(0.5, 0.62, 0.16), cf = CF(0, -0.88, -0.36) * W(PI + 0.14, 0, 0), ton = -0.3 })
	-- Ruß von unten nach oben: Stiefel schwarz, Schienen dunkel, Schenkel rot
	Fo.beine(w, { form = "e", g = V(0.46, 0.72, 0.5), z = 0.1, ton = -0.2 }, { form = "e", g = V(0.4, 0.78, 0.44), z = 0.08, ton = -0.55 }, { form = "w", g = V(0.48, 0.26, 0.5), ton = -0.8 })
	Fo.stulpe(w, "z", V(0.5, 0.42, 0.42), 0.4, -0.45, EISEN)
	-- Feuerschalen auf den Schultern
	local feuer: { Flamme } = {}
	w.paar(function(s, q)
		local cf = CF(1.16 * s, 0.76, 0) * W(0, 0, -0.14 * s)
		w.setze("Panzer" .. q, { form = "c", g = V(1.08, 0.86, 1.08), cf = cf * W(PI, 0, 0), ton = -0.3 })
	end)
	if not w.hut then
		for i, e in { { 0, 0.52, 1.18, 3 }, { -0.27, 0.42, 0.95, 2 }, { 0.27, 0.42, 1.02, 2 }, { -0.44, 0.34, 0.72, 3 }, { 0.44, 0.34, 0.66, 3 } } do
			table.insert(feuer, { "kopf", CF(e[1], 1.86 - abs(e[1]) * 0.55, if i == 1 then 0.02 elseif i <= 3 then 0.14 else -0.06) * W(0.12, 0, -e[1] * 0.75), e[2], e[3], min(w.stufe, e[4]) })
		end
	end
	w.paar(function(s, q)
		table.insert(feuer, { "arm" .. q, CF(1.2 * s, 1.08, 0), 0.56, 0.98, w.stufe })
	end)
	w.paar(function(s, q)
		table.insert(feuer, { "hand" .. q, CF(1.14 * s, 0.04, 0.02) * W(0.75, 0, -0.35 * s), 0.3, 0.66, min(2, w.stufe) })
	end)
	if w.stufe >= 3 then
		w.paar(function(s, q) table.insert(feuer, { "fuss" .. q, CF(0.37 * s, -2.02, 0.24) * W(1.15, 0, 0), 0.26, 0.6, 1 }) end)
		w.paar(function(s, q) table.insert(feuer, { "arm" .. q, CF(1.46 * s, 1.0, -0.14) * W(0, 0, -0.5 * s), 0.32, 0.6, 1 }) end)
	end
	lodern(w, feuer, { AUSSEN, MITTE, KERN })
	w.teilchen("feuer", C(255, 160, 40), C(200, 30, 0), 10)
	w.leuchten(ORANGE)
	w.schweif(GELB, C(255, 40, 0))
	if w.stufe < 2 then return end
	w.paar(function(s, q)
		w.n("arm" .. q, "z", V(0.14, 1.16, 1.16), CF(1.16 * s, 0.76, 0) * W(0, 0, -0.14 * s) * CF(0, 0.38, 0) * Fo.STEHT, EISEN, M.Metal)
	end)
	for i = -1, 1, if w.stufe >= 3 then 1 else 2 do w.n("brust", "q", V(0.055, if i == 0 then 0.62 else 0.5, 0.05), CF(0.17 * i, 0.44, -0.66), EISEN, M.Metal) end -- Gitter vor der Glut
	if w.stufe < 3 then return end
	w.n("brust", "q", V(0.62, 0.055, 0.05), CF(0, 0.44, -0.69), EISEN, M.Metal)
	for i = 0, 1 do w.n("brust", "z", V(0.16, 0.13, 0.13), CF(-0.44, 0.58 - 0.28 * i, -0.53) * Fo.STEHT, C(120, 116, 124), M.Metal) end -- Scharniere
	local schlitze = {}
	for i = 0, 2 do table.insert(schlitze, w.n("brust", "q", V(0.6 - 0.08 * i, 0.09, 0.06), CF(0, 0.74 - 0.24 * i, 0.8), MITTE, M.Neon)) end
	Fo.glimmen(w, schlitze, { "Brustlicht" }, C(255, 96, 20), C(255, 190, 70), 4, 0.9)
end
BAU["Lava"] = function(w: Bauer)
	if w.hut then w.tief = 0.2 end
	local GLUT, HELL = w.frei(C(255, 104, 20), 0.2), w.frei(C(255, 206, 84), 0.6)
	w.weg({ "BrustL", "BrustR", "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Stirn", "Kinn", "Ohr", "Finger", "Schurz" })
	-- Kopf: runder Glutball, der aus dem Krater ragt
	if not w.hut then
		Fo.kopf(w, "e", V(1.2, 1.18, 1.18), 0.2)
		if not w.team then w.setze("Kuppel", { farbe = C(255, 96, 18), mat = M.Neon }) end
	end
	Fo.visier(w, "e", V(1.0, 0.46, 0.46), CF(0, 1.47, -0.42), C(30, 14, 12))
	Fo.augen(w, "e", V(0.28, 0.24, 0.1), 0.24, 1.48, -0.65, -0.2)
	w.setze("Kragen", { form = "z", g = V(0.34, 1.62, 1.62), cf = CF(0, 0.9, 0.04) * Fo.STEHT, ton = 0.06 })
	-- Rumpf: der Berg, oben schmal, unten breit
	w.l("brust", "c", V(1.94, 2.3, 1.72), CF(0, 0.61, 0), -0.1)
	local function hang(a: number, y: number, aus: number): CFrame -- Stelle auf dem Hang: Winkel (0 = vorn), Höhe, Abstand
		local k = 1 - (y + 0.54) / 2.3
		local x, z = sin(a) * 0.97 * k, -cos(a) * 0.86 * k
		return CF(x, y, z) * W(0, -a, 0) * W(0.38, 0, 0) * CF(0, 0, -aus)
	end
	w.setze("Lampenring", { form = "z", g = V(0.2, 0.62, 0.62), cf = CF(0, 0.4, -0.54) * Fo.VORN, farbe = C(48, 34, 30) })
	w.setze("Brustlicht", { g = V(0.2, 0.44, 0.44), cf = CF(0, 0.4, -0.58) * Fo.VORN })
	w.setze("Tornister", { form = "w", g = V(1.1, 1.1, 0.5), cf = CF(0, 0.42, 0.6) * W(0, PI, 0), ton = -0.25 })
	-- Schultern: zwei kleine Vulkane, aus deren Krater es glüht
	local krater = {}
	local berg: { [number]: CFrame } = {}
	w.paar(function(s, q)
		local cf = CF(1.2 * s, 0.98, 0) * W(0, 0, -0.16 * s)
		berg[s] = cf
		w.setze("Panzer" .. q, { form = "c", g = V(1.44, 1.04, 1.44), cf = cf, ton = 0.06 })
		w.l("arm" .. q, "z", V(0.28, 0.78, 0.78), cf * CF(0, 0.12, 0) * Fo.STEHT, -0.25)
		table.insert(krater, w.n("arm" .. q, "e", V(0.62, 0.68, 0.62), cf * CF(0, 0.26, 0), GLUT, M.Neon))
	end)
	w.l("brust", "z", V(0.24, 1.42, 1.42), CF(0, 1.12, 0.04) * Fo.STEHT, -0.25)
	-- Arme: Gesteinsbrocken und glühende Fäuste; Beine: erstarrte Tropfen, unten breit
	Fo.stulpe(w, "f", V(0.62, 0.58, 0.62), 0.35, 0)
	w.paar(function(_, q)
		w.setze("Faust" .. q, { farbe = GLUT, mat = M.Neon })
		w.setze("Stiefel" .. q, { form = "e", g = V(0.88, 0.42, 1.1), ton = -0.15 })
	end)
	Fo.beine(w, { form = "e", g = V(0.56, 0.7, 0.56), z = 0.1, ton = -0.1 }, { form = "c", g = V(0.82, 1.1, 0.82), y = -0.06, z = 0.1, ton = 0.06 }, { form = "e", g = V(0.7, 0.34, 0.5), y = 0.02, z = 0.02, ton = 0.06 })
	-- Lavaströme laufen vom Krater herab
	local strom = {}
	local n = if w.stufe >= 3 then 3 else 1
	for _, a in { -0.72, 0.72 } do
		for i = 1, n do
			local y = if n == 1 then 0.2 else 0.62 - (i - 1) * 0.4
			table.insert(strom, w.n("brust", "q", V(0.16 + 0.05 * i, if n == 1 then 1.2 else 0.46, 0.08), hang(a + (i % 2) * 0.1, y, 0.01), GLUT, M.Neon))
		end
	end
	w.teilchen("feuer", ORANGE, C(120, 20, 0), 7)
	w.leuchten(ORANGE)
	if w.stufe >= 2 then
		table.insert(krater, w.n("brust", "z", V(0.06, 1.3, 1.3), CF(0, 1.24, 0.04) * Fo.STEHT, GLUT, M.Neon))
		-- Schlackeplatten auf dem Rücken, darunter glüht es
		for i = 0, 1 do
			w.l("brust", "q", V(1.16 - 0.22 * i, 0.46, 0.16), CF(0.06 * (i * 2 - 1), 0.72 - 0.5 * i, 0.72 + 0.16 * i) * W(-0.32, 0, 0.1 * (1 - 2 * i)), if i == 0 then 0.1 else -0.05)
			table.insert(krater, w.n("brust", "q", V(0.98 - 0.22 * i, 0.1, 0.12), CF(0.06 * (i * 2 - 1), 0.45 - 0.5 * i, 0.765 + 0.16 * i) * W(-0.32, 0, 0.1 * (1 - 2 * i)), GLUT, M.Neon))
		end
		w.paar(function(s, q) -- ein Rinnsal auf jedem Vulkan und jedem Bein
			table.insert(strom, w.n("arm" .. q, "q", V(0.17, 0.56, 0.08), berg[s] * W(0, -0.7 * s, 0) * CF(0, -0.24, -0.53) * W(0.61, 0, 0), GLUT, M.Neon))
			table.insert(strom, w.n("schiene" .. q, "q", V(0.13, 0.6, 0.08), CF(0.37 * s, -1.74, 0) * W(0, -0.45 * s, 0) * CF(0, 0, -0.24) * W(0.36, 0, 0), GLUT, M.Neon))
		end)
	end
	if w.stufe >= 3 then
		for _, a in { -2.2, 2.2 } do table.insert(strom, w.n("brust", "q", V(0.2, 0.62, 0.08), hang(a, 0.0, 0.01), GLUT, M.Neon)) end
		for i, a in { -1.5, -0.95, -0.4, 0.45, 1.0, 1.6, 2.5, 3.6 } do -- zerklüfteter Kraterrand
			w.l("brust", "q", V(0.4, 0.28 + 0.12 * Werk.zuf(i), 0.2), CF(0, 1.16, 0.04) * W(0, -a, 0) * CF(0, 0, -0.68) * W(0.2, 0, 0.3 * (Werk.zuf(i * 3) - 0.5)), if i % 2 == 0 then 0.1 else -0.3)
		end
		if not w.hut then for i, e in { V(-0.2, 1.88, -0.12), V(0.26, 1.8, 0.2), V(-0.12, 1.72, 0.42) } do w.l("kopf", "f", V(0.42 - 0.05 * i, 0.2, 0.36), CF(e) * W(e.Z * 0.9, i, -e.X * 0.9), -0.2) end end -- erkaltete Kruste
		-- Die Krater spucken kleine Brocken
		local brocken: { { any } } = {}
		w.paar(function(s, q) for i = 0, 1 do table.insert(brocken, { w.zn("arm" .. q, "k", V(0.15, 0.15, 0.15), HELL, M.Neon), berg[s], i * 0.75 + (s + 1) * 0.2, (i * 2 - 1) * 0.9 }) end end)
		w.immer(function(t)
			for _, e in brocken do
				local u = (t * 0.7 + e[3]) % 1.5
				w.stell(e[1], e[2] * CF(sin(e[4]) * u * 0.3, max(-0.1, 0.35 + 3.2 * u - 2.9 * u * u), -cos(e[4]) * u * 0.2))
			end
		end)
	end
	Fo.glimmen(w, krater, {}, GLUT, HELL, 2.6, 1.3)
	Werk.pulsen(w, strom, GLUT, HELL, 3.4, 0.9)
end
BAU["Magmariss"] = function(w: Bauer)
	local GLUT, HELL, TIEF = w.frei(C(255, 86, 16), 0.3), w.frei(C(255, 190, 70), 0.7), w.frei(C(120, 26, 8), -0.1)
	w.weg({ "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Kinn", "Ohr", "Finger" })
	-- Kopf: kleiner Felsbrocken tief zwischen den Schultern, ein Riss statt der Brauen
	Fo.kopf(w, "f", V(1.06, 0.96, 1.06), 0.3)
	Fo.visier(w, "q", V(0.82, 0.24, 0.4), CF(0, 1.4, -0.38), C(22, 12, 10))
	Fo.augen(w, "q", V(0.2, 0.15, 0.08), 0.2, 1.4, -0.58, -0.1)
	w.setze("Stirn", { form = "q", g = V(0.94, 0.2, 0.36), cf = CF(0.03, 1.62, -0.42) * W(-0.16, 0.05, -0.08), ton = 0.4 })
	w.setze("Kragen", { form = "f", g = V(1.3, 0.5, 1.1), cf = CF(0, 0.92, 0.05), ton = -0.1 })
	-- Rumpf: innen Glut, darüber Basaltschollen mit breiten Spalten. Sie heben sich, wenn der Fels atmet
	w.setze("Bauch", { form = "e", g = V(1.5, 1.42, 1.06), farbe = C(255, 92, 18), mat = M.Neon })
	w.setze("BrustL", { g = V(0.62, 0.42, 0.4), cf = CF(-0.45, 0.8, -0.4) * W(0.2, 0.4, 0.14), ton = 0.2 })
	w.setze("BrustR", { g = V(0.54, 0.36, 0.4), cf = CF(0.46, 0.84, -0.38) * W(0.22, -0.42, -0.2), ton = 0.08 })
	w.setze("Lampenring", { form = "z", g = V(0.2, 0.6, 0.6), cf = CF(0, 0.4, -0.56) * Fo.VORN, farbe = C(58, 40, 36) })
	w.setze("Brustlicht", { g = V(0.2, 0.42, 0.42), cf = CF(0, 0.4, -0.61) * Fo.VORN })
	w.setze("Tornister", { form = "q", g = V(1.2, 0.9, 0.3), cf = CF(-0.05, 0.42, 0.56), farbe = GLUT, mat = M.Neon })
	w.setze("Schurz", { form = "f", g = V(0.62, 0.6, 0.4), cf = CF(0.04, -0.84, -0.3), ton = 0.05 })
	local schollen: { { any } } = {}
	local function scholle(g: Vector3, cf: CFrame, ton: number) table.insert(schollen, { w.zn("brust", "q", g, w.ton(ton), w.stoff), cf }) end
	scholle(V(0.52, 0.5, 0.34), CF(-0.52, 0.2, -0.4) * W(-0.1, 0.5, -0.1), 0.04)
	scholle(V(0.56, 0.44, 0.34), CF(0.51, 0.24, -0.38) * W(-0.12, -0.5, 0.16), 0.18)
	-- Links ein Felsgebirge von Schulter und Faust, rechts (die Hand mit der Waffe) nur Splitter
	w.setze("PanzerL", { form = "f", g = V(1.42, 1.3, 1.44), cf = CF(-1.32, 1.12, 0) * W(0, 0.4, 0.2), ton = 0.12 })
	w.setze("ArmschieneL", { form = "f", g = V(0.9, 0.86, 1.0), cf = CF(-1.24, -0.12, -0.12), ton = -0.05 })
	w.setze("FaustL", { form = "f", g = V(1.04, 0.92, 0.94), cf = CF(-1.3, -0.14, -0.72) * W(0.2, 0.3, 0), ton = 0.14 })
	w.l("armL", "f", V(0.86, 0.74, 0.86), CF(-1.46, 1.76, -0.08) * W(0.3, 1, 0.3), 0.18)
	w.setze("PanzerR", { form = "f", g = V(0.7, 0.62, 0.82), cf = CF(1.06, 0.78, 0) * W(0, 0.5, -0.3), ton = -0.05 })
	w.setze("ArmschieneR", { form = "q", g = V(0.46, 0.4, 0.46), cf = Fo.unterarm(1, 0.4) * W(0, 0, 0.4), ton = 0.1 })
	-- Beine: Felsklötze, jeder anders
	w.setze("SchenkelL", { form = "q", g = V(0.62, 0.6, 0.6), cf = CF(-0.42, -1.04, 0) * W(0, 0.2, 0.08), ton = 0.05 })
	w.setze("SchenkelR", { form = "q", g = V(0.5, 0.42, 0.52), cf = CF(0.38, -0.98, 0) * W(0, -0.3, -0.1), ton = -0.05 })
	w.setze("SchieneL", { form = "q", g = V(0.72, 0.58, 0.72), cf = CF(-0.43, -1.68, 0) * W(0, -0.15, -0.05), ton = -0.1 })
	w.setze("SchieneR", { form = "q", g = V(0.56, 0.76, 0.56), cf = CF(0.39, -1.62, 0) * W(0, 0.35, 0.05), ton = 0.12 })
	w.setze("StiefelL", { form = "q", g = V(0.78, 0.34, 1.06), ton = -0.2 })
	w.setze("StiefelR", { form = "q", g = V(0.6, 0.34, 0.94), ton = -0.2 })
	w.setze("Stiefelkappe", function(s) return { form = "f", g = V(if s < 0 then 0.7 else 0.52, 0.4, 0.5), cf = CF(0.38 * s, -2.02, -0.42), ton = 0.08 } end)
	-- Rücken: Basaltsäulen wie Orgelpfeifen, links hoch, rechts niedrig
	local SAEULEN = { { -0.72, 2.7, 0.92, 0.1 }, { -0.3, 2.2, 1.0, -0.12 }, { 0.14, 1.7, 0.96, 0.08 }, { 0.54, 1.25, 0.9, 0 }, { -0.5, 1.5, 1.26, -0.2 }, { 0.0, 1.05, 1.3, 0.04 } }
	for i, e in SAEULEN do
		if i <= (if w.stufe == 1 then 3 elseif w.stufe == 2 then 4 else 6) then
			w.l("brust", "q", V(0.4, e[2], 0.4), CF(e[1], -0.18 + e[2] / 2, e[3]) * W(-0.06, 0.4 + i * 0.5, -e[1] * 0.14), e[4])
		end
	end
	w.paar(function(s) -- Splitter auf der rechten Schulter
		w.l("armR", "c", V(0.26, 0.72, 0.26), CF(1.16 + 0.12 * s, 1.16 - 0.08 * s, 0.14 * s) * W(0.25 * s, 0, -0.5 - 0.3 * s), 0.15 * s)
	end)
	w.teilchen("feuer", C(255, 110, 20), C(80, 10, 0), 4)
	w.leuchten(C(255, 90, 20))
	local spalten = {}
	if w.stufe >= 2 then
		scholle(V(0.62, 0.3, 0.32), CF(0.02, -0.12, -0.42) * W(-0.3, 0, 0.06), 0.02)
		local function riss(glied: string, g: Vector3, cf: CFrame) table.insert(spalten, w.n(glied, "q", g, cf, GLUT, M.Neon)) end
		if not w.hut then riss("kopf", V(0.08, 0.42, 0.14), CF(0.16, 1.78, -0.32) * W(0.7, 0, -0.35)) end
		riss("armL", V(0.15, 0.62, 0.2), CF(-1.5, 1.14, -0.62) * W(0.1, 0.25, 0.5))
		riss("armL", V(0.13, 0.36, 0.2), CF(-1.1, 1.36, -0.6) * W(0.1, 0, 1.1))
		riss("handL", V(0.14, 0.5, 0.2), CF(-1.4, -0.06, -1.1) * W(0.1, 0, 0.6))
		riss("schieneL", V(0.13, 0.46, 0.08), CF(-0.4, -1.66, -0.35) * W(0, -0.15, 0.5))
		riss("schieneR", V(0.12, 0.5, 0.08), CF(0.32, -1.6, -0.31) * W(0, 0.35, -0.4))
		riss("brust", V(0.15, 1.7, 0.2), CF(-0.52, 0.62, 1.13) * W(0, 0, 0.05)) -- Glut in den Fugen zwischen den Säulen
		riss("brust", V(0.13, 1.2, 0.2), CF(-0.08, 0.4, 1.16) * W(0, 0, -0.06))
		scholle(V(0.4, 0.8, 0.5), CF(-0.74, 0.34, 0.04) * W(0, 0.2, 0.1), 0.1)
		scholle(V(0.4, 0.7, 0.5), CF(0.74, 0.3, 0.04) * W(0, -0.2, -0.1), -0.05)
		for i = 1, 3 do -- glühende Bruchflächen oben auf den Säulen
			local e = SAEULEN[i]
			table.insert(spalten, w.n("brust", "q", V(0.24, 0.06, 0.24), CF(e[1], -0.18 + e[2] / 2, e[3]) * W(-0.06, 0.4 + i * 0.5, -e[1] * 0.14) * CF(0, e[2] / 2 + 0.01, 0), GLUT, M.Neon))
		end
		w.setze("Balg", { farbe = GLUT, mat = M.Neon })
	end
	if w.stufe >= 3 then
		w.l("armL", "f", V(0.5, 0.5, 0.5), CF(-1.92, 1.42, 0.24) * W(1, 0, 0.6), -0.1)
		w.l("armL", "c", V(0.3, 0.6, 0.3), CF(-1.2, 1.9, 0.44) * W(0.6, 0, 0.1), 0.05)
		for i = -1, 1 do w.l("handL", "q", V(0.26, 0.3, 0.3), CF(-1.3 + 0.3 * i, -0.02 - 0.04 * i, -1.16) * W(0.3, 0.2 * i, 0.1), if i == 0 then 0.24 else 0.1) end -- Knöchel
		table.insert(spalten, w.n("armL", "q", V(0.08, 0.7, 0.2), CF(-1.92, 0.98, 0.1) * W(0.4, 1.3, 0), GLUT, M.Neon))
		table.insert(spalten, w.n("armL", "q", V(0.07, 0.4, 0.2), CF(-1.42, 1.78, -0.46) * W(0.2, 0.2, -0.5), GLUT, M.Neon))
		table.insert(spalten, w.n("schenkelL", "q", V(0.08, 0.4, 0.08), CF(-0.46, -1.04, -0.29) * W(0, 0.2, -0.5), GLUT, M.Neon))
	end
	Fo.glimmen(w, spalten, { "Balg" }, TIEF, HELL, 1.6, 0.35)
	w.immer(function(t)
		local auf = 0.03 + 0.03 * sin(t * 1.6)
		for i, e in schollen do w.stell(e[1], e[2] * CF(0, 0, if i > 3 then 0 else -auf)) end
	end)
end
BAU["Drachenglut"] = function(w: Bauer)
	-- Glutechse: der Bruder des Drachenfürsten ohne Flügel. Niedriger, schwerer Schädel mit Nasenhorn und Unterbiss, Halskrause aus Stacheln, ein hohes Segel auf dem Rücken,
	-- Schulterplatten wie Dachziegel, Bauchschienen, Krallen und ein Schwanz mit Stachelkeule. Alles aus Keilen und Platten
	local BAUCH, NACHT, GLUT, HELL = w.frei(C(255, 196, 104), 0.55), w.frei(C(72, 20, 12), -0.55), w.frei(C(255, 120, 24), 0.35), w.frei(C(255, 220, 100), 0.75)
	local KRALLE = C(66, 34, 24)
	local hoch, mittel = w.stufe >= 3, w.stufe >= 2
	w.weg({ "Antenne", "Antennenkugel", "Rueckenlicht", "Tornisterdeckel", "Duesenglut", "Auspuffglut", "Schulterlicht", "Ohrlicht" })
	-- Kopf
	if not w.hut then
		w.setze("Kuppel", { form = "q", g = V(1.02, 0.5, 1.0), ton = 0 })
		w.setze("Helmkamm", { form = "w", g = V(0.94, 0.26, 0.9), cf = CF(0, 1.75, 0.06), ton = -0.12 })
		w.setze("Ohrfinne", function(s) return Fo.alsKlinge(s, V(0.36, 1.74, 0.1), V(0.62, 2.12, 0.62), V(0, 1, 0), 0.3, 0.2, NACHT, -0.5) end) -- kurze Hörner
	end
	local vor = if w.hut then -0.14 else 0
	w.setze("Stirn", { form = "w", g = V(0.62, 0.14, 0.66), cf = CF(0, 1.42, -0.86 + vor), ton = -0.2 })
	w.setze("Gesicht", { form = "q", g = V(1.06, 0.26, 0.28), cf = CF(0, 1.5, -0.44 + vor), farbe = C(34, 12, 8) })
	Fo.augen(w, "q", V(0.24, 0.17, 0.1), 0.36, 1.52, -0.6, 0.3)
	w.l("kopf", "q", V(0.7, 0.24, 0.8), CF(0, 1.25, -0.82 + vor), 0.05) -- Oberkiefer
	w.setze("Kinn", { form = "q", g = V(0.8, 0.18, 0.96), cf = CF(0, 0.98, -0.8 + vor) * W(-0.1, 0, 0), ton = -0.3 })
	w.setze("Ohr", function(s) return { form = "q", g = V(0.3, 0.1, 0.8), cf = CF(0.15 * s, 1.1, -0.74 + vor), farbe = GLUT, mat = M.Neon } end)
	w.setze("Wange", function(s) return Fo.alsKlinge(s, V(0.5, 1.2, -0.44), V(0.78, 1.14, 0.42), V(0, 1, 0), 0.44, 0.2, nil, -0.2) end)
	-- Rumpf
	w.setze("Bauch", { form = "q", g = V(1.42, 1.14, 0.94), ton = -0.15 })
	w.setze("Kragen", { form = "q", g = V(0.36, 0.86, 0.84), cf = CF(0, 1.0, 0.02) * Fo.STEHT, ton = -0.35 })
	w.setze("Hals", { form = "q", g = V(0.4, 0.6, 0.6), farbe = NACHT })
	w.setze("Lampenring", { form = "q", g = V(0.12, 0.48, 0.48), cf = CF(0, 0.48, -0.62) * Fo.VORN * W(PI / 4, 0, 0), farbe = NACHT })
	w.setze("Brustlicht", { form = "q", g = V(0.14, 0.34, 0.34), cf = CF(0, 0.48, -0.66) * Fo.VORN * W(PI / 4, 0, 0) })
	w.setze("Brustplatte", { form = "q", g = V(0.84, 0.28, 0.2), cf = CF(0, 0.1, -0.48) * W(0.3, 0, 0), farbe = BAUCH })
	w.setze("Taille", { form = "q", g = V(0.72, 0.7, 0.62), farbe = NACHT })
	local nr = 0
	w.setze("Balg", function()
		nr += 1
		return { form = "q", g = V(0.22, 0.92 - 0.1 * nr, 0.88 - 0.08 * nr), cf = CF(0, 0.08 - 0.19 * nr, -0.05) * W(0.22, 0, 0) * Fo.STEHT, farbe = BAUCH }
	end)
	nr = 0
	w.setze("Rippe", function(s) -- Flankenplatten
		nr += 1
		local tief = (nr - 1) % 2
		return { form = "q", g = V(0.12, 0.3, 0.62), cf = CF((0.72 - 0.05 * tief) * s, 0.36 - 0.34 * tief, -0.02) * W(0.5, 0, 0.24 * s), farbe = NACHT }
	end)
	w.setze("Ader", function(s) return { g = V(0.05, 0.34, 0.05), cf = CF(0.36 * s, 0.24, -0.5) * W(-0.1, 0, 0.7 * s) } end)
	w.setze("Tornister", { g = V(0.9, 0.96, 0.3), cf = CF(0, 0.46, 0.56), farbe = NACHT })
	w.paar(function(s, q)
		w.setze("Brust" .. q, { form = "q", g = V(0.58, 0.58, 0.18), cf = CF(0.48 * s, 0.78, -0.48) * W(0.26, -0.34 * s, 0) * Fo.RAUTE, ton = 0.12 })
		-- Schulter: Platten wie Dachziegel, jede weiter außen und tiefer
		w.setze("Panzer" .. q, { form = "w", g = V(1.04, 0.3, 0.86), cf = CF(1.1 * s, 0.92, 0) * W(0, 0, -0.34 * s) * W(0, PI / 2 * s, 0), ton = 0.08 })
		w.setze("Schenkel" .. q, { form = "q", g = V(0.5, 0.5, 0.18), cf = CF(0.44 * s, -0.98, -0.32) * W(0.22, -0.25 * s, 0) * Fo.RAUTE, ton = 0.1 })
		w.setze("Schiene" .. q, { form = "w", g = V(0.44, 0.3, 0.6), cf = CF(0.37 * s, -1.68, -0.2) * W(-PI / 2, 0, 0) * W(0, 0, PI), ton = -0.1 })
		w.setze("Armschiene" .. q, { form = "w", g = V(0.5, 0.26, 0.76), cf = Fo.unterarm(s, 0.42) * CF(0, 0.2, 0), ton = 0.05 })
		w.setze("Unterarm" .. q, { form = "q", g = V(0.8, 0.42, 0.42), farbe = NACHT })
		w.setze("Oberschenkel" .. q, { form = "q", g = V(0.66, 0.52, 0.6), ton = -0.3 })
		w.setze("Schienbein" .. q, { form = "q", g = V(0.58, 0.36, 0.38), farbe = NACHT })
		w.setze("Faust" .. q, { form = "q", g = V(0.4, 0.4, 0.4), farbe = NACHT })
		w.setze("Stiefel" .. q, { form = "w", g = V(0.56, 0.4, 0.94), farbe = NACHT })
	end)
	w.setze("Sohle", function(s) return { g = V(0.46, 0.06, 0.78), cf = CF(0.37 * s, -2.27, -0.02) } end)
	w.setze("Stiefelkappe", function(s) return { form = "w", g = V(0.62, 0.26, 0.56), cf = CF(0.38 * s, -2.08, -0.48), ton = 0.05 } end)
	w.setze("Kugelgelenk", { form = "q", g = V(0.44, 0.44, 0.44), farbe = NACHT })
	w.setze("Oberarm", { form = "q", g = V(0.7, 0.36, 0.38), ton = -0.25 })
	w.setze("Ellbogen", function(s) return Fo.alsKlinge(s, V(1.1, -0.16, 0.1), V(1.16, -0.02, 0.62), V(0, 1, 0), 0.34, 0.3, NACHT) end)
	w.setze("Handgelenk", { form = "q", g = V(0.09, 0.46, 0.46) })
	w.setze("Becken", { form = "q", g = V(1.0, 0.4, 0.62), farbe = NACHT })
	w.setze("Guertelring", { form = "q", g = V(0.22, 0.94, 0.8), ton = -0.35 })
	w.setze("Guertelstreifen", { form = "q", g = V(0.05, 0.98, 0.84) })
	w.setze("Schnalle", { g = V(0.6, 0.24, 0.12), cf = CF(0, -0.6, -0.44), farbe = BAUCH, mat = w.stoff })
	w.setze("Schurz", { form = "w", g = V(0.5, 0.12, 0.5), cf = CF(0, -0.88, -0.36) * W(-PI / 2 - 0.12, 0, 0) * W(0, 0, PI), farbe = BAUCH })
	w.setze("Knieplatte", function(s) return Fo.alsKlinge(s, V(0.37, -1.42, -0.1), V(0.37, -1.2, -0.52), V(0, 1, 0), 0.32, 0.36, NACHT) end)
	w.setze("Kolben", function(s) return Fo.alsKlinge(s, V(0.37, -1.6, 0.1), V(0.42, -1.4, 0.52), V(0, 1, 0), 0.36, 0.24, nil, -0.2) end)
	w.setze("Finger", function(s) return Fo.alsKlinge(s, V(1.04, -0.14, -0.74), V(1.04, -0.26, -1.1), V(0, 1, 0), 0.2, 0.34, KRALLE) end)
	-- Buckelplatten neben dem Segel
	nr = 0
	local function buckel(): Werk.Setze
		nr += 1
		local s, i = if nr % 2 == 1 then -1 else 1, (nr - 1) // 2
		return { form = "q", g = V(0.34, 0.34, 0.14), cf = CF(0.3 * s, 0.82 - 0.4 * i, 0.72) * W(-0.2 + 0.2 * i, 0, 0) * Fo.RAUTE, ton = 0.1 - 0.2 * i }
	end
	w.setze("Auspuff", buckel)
	w.setze("Duese", buckel)
	-- Rückensegel: Dornen vom Nacken bis zur Hüfte, dazwischen gespannte Haut mit gezacktem Saum; es leuchtet von vorn nach hinten auf
	local rippen: { any } = {}
	local n = if hoch then 6 elseif mittel then 4 else 2
	local dornen: { { Vector3 } } = {}
	for i = 1, n do
		local k = if n == 2 then 0.3 + 0.4 * (i - 1) else (i - 1) / (n - 1)
		local winkel, lang = (if w.hut then 0.95 + k * 1.1 else 0.42 + k * 1.6), 1.25 + 0.62 * sin(0.5 + k * 2.1)
		local a = V(0, (if w.hut then 0.84 else 0.98) - k * 1.2, 0.5 + 0.16 * sin(k * PI))
		dornen[i] = { a, a + V(0, math.cos(winkel), sin(winkel)) * lang }
	end
	for i, d in dornen do
		if i < n then
			local naechster = dornen[i + 1]
			local g1, c1, g2, c2 = Fo.dreieck(d[1]:Lerp(naechster[1], 0.7), d[2], naechster[1]:Lerp(naechster[2], 0.78), 0.06)
			local ton = if i % 2 == 0 then -0.38 else -0.2
			w.l("brust", "w", g1, c1, ton)
			w.l("brust", "w", g2, c2, ton)
		end
		table.insert(rippen, Fo.klinge(w, "brust", d[1], d[2], V(0, 1, -0.3), 0.18, 0.13, GLUT, M.Neon))
	end
	w.immer(function(t)
		local k = t * 4.5 % (#rippen + 5)
		for i, p in rippen do p.Color = GLUT:Lerp(HELL, max(0, 1 - abs(i - k) / 1.6)) end
	end)
	Fo.klinge(w, "kopf", V(0, 1.36, -1.02 + vor), V(0, 1.86, -1.3 + vor), V(0, 1, 1), 0.3, 0.16, KRALLE) -- Nasenhorn
	-- Halskrause: Stacheln im Kranz hinter dem Kopf, sie spreizen sich beim Fauchen
	local kranz: { { any } } = {}
	local WINKEL = { 1.25, 0.62, 1.86 }
	for i = 1, (if hoch then 3 elseif mittel then 2 else 1) do
		if w.hut and WINKEL[i] < 1 then continue end -- hier sitzt der Hut
		w.paar(function(s)
			local neig = if w.hut and i == 1 then 1.6 else WINKEL[i]
			local r = V(sin(neig) * s, math.cos(neig), 0.16)
			local g, cf = Fo.klingeLage(V(0, 1.3, 0.2) + r * 0.3, V(0, 1.3, 0.24) + r * (if i == 3 then 0.98 else 1.22), V(-r.Y * s, r.X * s, 0), 0.62, 0.09)
			table.insert(kranz, { w.zn("kopf", "w", g, if i == 2 then NACHT else w.ton(0.02), w.stoff), cf, s })
		end)
	end
	w.immer(function(t)
		local auf = max(0, sin(t * 0.9)) ^ 6 * 0.3
		for _, e in kranz do w.stell(e[1], CF(0, 1.3, 0.2) * W(0, (0.16 - auf) * e[3], 0) * CF(0, -1.3, -0.2) * e[2]) end
	end)
	-- Schwanz: vier breite Glieder, am Ende die Keule mit Stacheln
	local glieder: { { any } } = {}
	local m = if hoch then 4 else 2
	for i = 1, m do
		local d, lang = 0.62 - 0.36 * (i - 1) / m, 1.5 / m
		table.insert(glieder, { w.zn("brust", if not mittel and i == 2 then "w" else "q", V(d, d * 0.74, lang + 0.08), w.ton(if i % 2 == 0 then -0.35 else -0.05), w.stoff), lang })
	end
	local keule: { { any } } = {}
	if mittel then
		for _, s in { -1, 1 } do
			local g, cf = Fo.klingeLage(V(0.04 * s, 0, 0.1), V(0.4 * s, 0.02, 0.62), V(0, 1, 0), 0.34, 0.24)
			table.insert(keule, { w.zn("brust", "w", g, NACHT, w.stoff), cf })
			if hoch then
				local g2, cf2 = Fo.klingeLage(V(0, 0.08, 0.12), V(0.16 * s, 0.46, 0.36), V(0, 0, 1), 0.24, 0.13)
				table.insert(keule, { w.zn("brust", "w", g2, KRALLE), cf2 })
			end
		end
	end
	w.immer(function(t)
		local cf = CF(0, -0.6, 0.26) * W(0.85, 0, 0)
		for i, e in glieder do
			if i > 1 then cf = cf * W(-0.8 / m, sin(t * 1.7 - i * 3 / m) * 0.9 / m, 0) end
			w.stell(e[1], cf * CF(0, 0, e[2] / 2) * (if not mittel and i == 2 then W(0, PI, 0) else CF()))
			cf = cf * CF(0, 0, e[2])
		end
		for _, e in keule do w.stell(e[1], cf * e[2]) end
	end)
	w.teilchen("feuer", ORANGE, C(140, 20, 0), 8)
	w.leuchten(C(255, 110, 20))
	if not mittel then return end
	w.paar(function(s, q)
		local x = V(s, 1, 1)
		Fo.klinge(w, "kopf", V(0.14, 1.62, -0.62 + vor) * x, V(0.7, 1.74, -0.18 + vor) * x, V(0, 1, 0), 0.22, 0.3, nil, nil, -0.35) -- Brauenwulst
		Fo.klinge(w, "kopf", V(0.34, 1.04, -1.12 + vor) * x, V(0.35, 1.38, -1.16 + vor) * x, V(0, 0, -1), 0.16, 0.11, C(255, 236, 200)) -- Hauer von unten
		if not hoch then return end
		Fo.klinge(w, "kopf", V(0.34, 1.16, -0.86 + vor) * x, V(0.34, 0.94, -0.86 + vor) * x, V(0, 0, -1), 0.15, 0.09, C(255, 236, 200)) -- Zahn
		Fo.klinge(w, "kopf", V(0.24, 1.16, -1.16 + vor) * x, V(0.23, 0.96, -1.18 + vor) * x, V(0, 0, -1), 0.13, 0.08, C(255, 236, 200)) -- Schneidezahn
		w.l("arm" .. q, "w", V(0.94, 0.26, 0.62), CF(1.34 * s, 0.64, 0) * W(0, 0, -0.82 * s) * W(0, PI / 2 * s, 0), -0.3)
		Fo.klinge(w, "arm" .. q, V(1.12, 1.02, 0.02) * x, V(1.46, 1.44, 0.24) * x, V(-s, 0, 0), 0.3, 0.2, NACHT)
		for i = -1, 1 do Fo.klinge(w, "fuss" .. q, V(0.38 + 0.2 * i, -2.12, -0.64) * x, V(0.38 + 0.25 * i, -2.3, -1.04) * x, V(0, 1, 0), 0.22, 0.15, KRALLE) end
	end)
end
-- ---------- Drachenfürst (mythisch, nur aus dem Pass+) ----------
-- Ein Drache aus lauter Kanten: Schädel mit Schnauze, Brauenwülsten, Fängen und offenem Rachen, geschwungene Hörner, rautenförmige Schuppen, Krallen, Rückenkamm,
-- gegliederter Schwanz und Schwingen aus Knochen mit gespannter Flughaut. Keine Kugel und keine Walze bleibt sichtbar. Alles atmet in derselben Glut, und alle
-- sieben Sekunden bricht sie aus: Die Schwingen reißen auf, Rachen, Herz und Adern laufen hell an.
-- Den Leib tragen umgeformte Grundteile, er ist darum auf jeder Stufe da. „Niedrig“: zwei Hörner, Schnauze, je Seite eine Flughaut am glühenden Knochen, Schwanz.
-- „Mittel“: ganze Hörner, Brauen, Fänge, größere Schwingen, Schulterdornen. „Hoch“: Schuppenreihen, Krallen, Kamm, dritte Flughaut, Adern.
local GLUTTEILE: { [string]: number } = { Brustlicht = 0, Ader = 0.12, AugeL = 0.05, AugeR = 0.05, Ohr = 0.02, Rueckenlicht = 0.1, Guertelstreifen = 0.3, Schulterlicht = 0.25, Handgelenk = 0.5, Beinlicht = 0.6, Sohle = 0.75 }
local KNOCHEN, HORN = C(238, 214, 172), C(92, 66, 54)
local OBEN = V(0, 1, 0)
BAU["Drachenfürst"] = function(w: Bauer)
	local hoch, mittel = w.stufe >= 3, w.stufe >= 2
	local HELL = C(255, 196, 92)
	-- im Team: alles in der Teamfarbe (der Lack bleibt dort ganz, wie er ist)
	local SCHWARZROT = w.frei(C(30, 18, 23), -0.72)
	local BLUT, DUNKEL = w.frei(C(158, 12, 24), -0.15), w.frei(C(92, 8, 18), -0.45)
	local BAUCH, HAUT, GLUT = w.frei(C(214, 128, 56), 0.3), w.frei(C(122, 14, 20), -0.3), w.frei(C(255, 58, 14), 0.3)
	local METALL = M.Metal
	-- Ausbruch: 0 = ruhige Glut, 1 = alles steht in Flammen (alle 7 Sekunden, schnell auf, langsam aus)
	local function ausbruch(t: number): number
		local x = t % 7
		return if x < 0.35 then x / 0.35 elseif x < 1.9 then 1 - (x - 0.35) / 1.55 else 0
	end
	local glut: { { any } } = {} -- Teil, Versatz der Welle, Grundhitze, Farbe beim Bau
	local function glueht(p: any, versatz: number, heiss: number?)
		if p then table.insert(glut, { p, versatz, heiss or 0, p.Color }) end
	end
	w.weg({ "Antenne", "Antennenkugel", "Ohrlicht" })

	-- ---------- Leib aus den Grundteilen ----------
	-- Kopf: flacher, breiter Schädel, nach hinten ansteigend. Unter einem Hut bleibt der runde Helm (alle Hüte sind für ihn gebaut), das Gesicht davor bleibt der Drache
	if not w.hut then
		w.setze("Kuppel", { form = "q", g = V(0.9, 0.62, 0.94), farbe = BLUT, mat = METALL })
		w.setze("Helmkamm", { form = "w", g = V(0.82, 0.32, 1.0), cf = CF(0, 1.85, 0.02), farbe = SCHWARZROT })
		w.setze("Stirn", Fo.alsKlinge(1, V(0, 1.86, -0.12), V(0, 2.36, 0.86), OBEN, 0.42, 0.12, BLUT))
		w.setze("Ohrfinne", function(s) return Fo.alsKlinge(s, V(0.4, 1.56, 0.16), V(0.86, 1.66, 0.92), OBEN, 0.26, 0.16, HORN) end)
	else
		w.weg({ "Helmkamm", "Stirn" })
	end
	local vor = if w.hut then -0.14 else 0
	w.setze("Gesicht", { form = "q", g = V(0.94, 0.24, 0.3), cf = CF(0, 1.5, -0.42 + vor), farbe = C(16, 9, 12) })
	Fo.augen(w, "q", V(0.3, if w.hut then 0.16 else 0.13, 0.1), 0.29, 1.52, -0.6, 0.36)
	w.setze("Wange", function(s) return Fo.alsKlinge(s, V(0.4, 1.2, -0.42), V(0.84, 0.98, 0.5), OBEN, 0.42, 0.18, DUNKEL) end)
	w.setze("Kinn", { form = "w", g = V(0.46, 0.2, 0.98), cf = CF(0, 0.94, -0.74 + vor) * W(-0.2, 0, PI), farbe = SCHWARZROT })
	w.setze("Ohr", function(s) return { form = "q", g = V(0.18, 0.12, 0.74), cf = CF(0.09 * s, 1.07, -0.66 + vor) * W(-0.08, 0, 0), farbe = GLUT, mat = M.Neon } end) -- glühender Rachen
	-- Rumpf: Brustkorb als Keil, zwei große Schuppen, davor das glühende Herz; darunter Bauchschienen
	w.setze("Bauch", { form = "q", g = V(1.3, 1.16, 0.92), farbe = DUNKEL })
	w.setze("Kragen", { form = "q", g = V(0.34, 0.74, 0.8), cf = CF(0, 1.0, 0.02) * Fo.STEHT, farbe = SCHWARZROT })
	w.paar(function(s, q)
		w.setze("Brust" .. q, { form = "q", g = V(0.66, 0.66, 0.16), cf = CF(0.36 * s, 0.7, -0.5) * W(0.24, -0.3 * s, 0) * Fo.RAUTE, farbe = BLUT })
		w.setze("Panzer" .. q, { form = "q", g = V(0.84, 0.84, 0.2), cf = CF(1.06 * s, 0.98, 0) * W(0, 0, -0.5 * s) * W(PI / 2, 0, 0) * Fo.RAUTE, farbe = SCHWARZROT })
		w.setze("Schenkel" .. q, { form = "q", g = V(0.46, 0.46, 0.16), cf = CF(0.41 * s, -1.0, -0.26) * W(0.2, -0.2 * s, 0) * Fo.RAUTE, farbe = BLUT })
		w.setze("Schiene" .. q, { form = "w", g = V(0.42, 0.62, 0.3), cf = CF(0.37 * s, -1.66, -0.2) * W(0, 0, PI), farbe = BLUT })
		w.setze("Armschiene" .. q, Fo.alsKlinge(s, V(1.1, 0.02, -0.34), V(1.34, 0.34, 0.62), OBEN, 0.26, 0.2, SCHWARZROT))
		w.setze("Unterarm" .. q, { form = "q", g = V(0.8, 0.36, 0.36), farbe = BLUT })
		w.setze("Oberschenkel" .. q, { form = "q", g = V(0.66, 0.46, 0.58), farbe = DUNKEL })
		w.setze("Schienbein" .. q, { form = "q", g = V(0.58, 0.3, 0.34), farbe = SCHWARZROT })
		w.setze("Faust" .. q, { form = "q", g = V(0.38, 0.38, 0.38), farbe = SCHWARZROT })
		w.setze("Stiefel" .. q, { form = "w", g = V(0.46, 0.46, 0.94), farbe = SCHWARZROT })
	end)
	w.setze("Lampenring", { form = "q", g = V(0.12, 0.44, 0.44), cf = CF(0, 0.44, -0.63) * Fo.VORN * W(PI / 4, 0, 0), farbe = SCHWARZROT })
	w.setze("Brustlicht", { form = "q", g = V(0.14, 0.32, 0.32), cf = CF(0, 0.44, -0.67) * Fo.VORN * W(PI / 4, 0, 0) })
	w.setze("Brustplatte", { form = "q", g = V(0.66, 0.24, 0.2), cf = CF(0, 0.12, -0.46) * W(0.3, 0, 0), farbe = BAUCH })
	w.setze("Taille", { form = "q", g = V(0.72, 0.62, 0.6), farbe = DUNKEL })
	local nr = 0
	w.setze("Balg", function()
		nr += 1
		return { form = "q", g = V(0.22, 0.78 - 0.1 * nr, 0.86 - 0.1 * nr), cf = CF(0, 0.08 - 0.19 * nr, -0.05) * W(0.22, 0, 0) * Fo.STEHT, farbe = BAUCH }
	end)
	nr = 0
	w.setze("Rippe", function(s) -- Rippenbogen: je zwei Dornen an den Flanken
		nr += 1
		local tief = (nr - 1) % 2
		return Fo.alsKlinge(s, V(0.6 - 0.06 * tief, 0.3 - 0.26 * tief, -0.36), V(0.78 - 0.06 * tief, 0.16 - 0.26 * tief, 0.4), OBEN, 0.2, 0.14, BLUT)
	end)
	w.setze("Ader", function(s) return { g = V(0.05, 0.42, 0.05), cf = CF(0.46 * s, 0.2, -0.48) * W(-0.1, 0, 0.5 * s) } end)
	w.setze("Tornister", { g = V(0.86, 0.94, 0.32), cf = CF(0, 0.5, 0.58), farbe = DUNKEL })
	w.setze("Tornisterdeckel", { form = "q", g = V(0.58, 0.58, 0.14), cf = CF(0, 0.5, 0.78) * Fo.RAUTE, farbe = SCHWARZROT })
	-- Rückenkamm vom Nacken bis zum Schwanz: Auspuff und Düsen des Grundroboters werden zu Zacken, ihre Glut zu Schuppen daneben
	local function zacke(i: number): Werk.Setze
		local y, z = 1.2 - 0.42 * i, 0.5 + 0.28 * sin(0.5 + i * 0.8)
		return Fo.alsKlinge(1, V(0, y, z), V(0, y + 0.34 - 0.13 * i, z + 0.72 - 0.08 * i), OBEN, 0.46, 0.14, if i % 2 == 0 then SCHWARZROT else BLUT, nil, METALL)
	end
	local a, b, c, d = -1, 1, 0, 0
	w.setze("Auspuff", function() a += 1; return zacke(a) end)
	w.setze("Duese", function() b += 1; return zacke(b) end)
	w.setze("Auspuffglut", function() c += 1; return { form = "q", g = V(0.42, 0.42, 0.1), cf = CF(if c == 1 then -0.3 else 0.3, 0.86, 0.74) * W(-0.2, 0, 0) * Fo.RAUTE, farbe = BLUT, mat = METALL } end)
	w.setze("Duesenglut", function() d += 1; return { form = "q", g = V(0.4, 0.4, 0.1), cf = CF(if d == 1 then -0.28 else 0.28, 0.14, 0.74) * W(0.2, 0, 0) * Fo.RAUTE, farbe = BLUT, mat = METALL } end)
	w.setze("Hals", { form = "q", g = V(0.4, 0.56, 0.6), farbe = DUNKEL })
	w.setze("Kolben", function(s) return Fo.alsKlinge(s, V(0.37, -1.52, 0.1), V(0.42, -1.2, 0.62), OBEN, 0.4, 0.22, BLUT, nil, METALL) end) -- Sporn an der Wade
	-- Arme, Hüfte, Beine: aus Walzen und Kugeln werden Blöcke, Knie und Fersen tragen Dornen
	w.setze("Kugelgelenk", { form = "q", g = V(0.42, 0.42, 0.42), farbe = DUNKEL })
	w.setze("Oberarm", { form = "q", g = V(0.7, 0.34, 0.36), farbe = DUNKEL })
	w.setze("Ellbogen", { form = "q", g = V(0.34, 0.34, 0.34), farbe = SCHWARZROT })
	w.setze("Handgelenk", { form = "q", g = V(0.09, 0.4, 0.4) })
	w.setze("Becken", { form = "q", g = V(0.94, 0.36, 0.56), farbe = DUNKEL })
	w.setze("Guertelring", { form = "q", g = V(0.22, 0.86, 0.76), farbe = SCHWARZROT })
	w.setze("Guertelstreifen", { form = "q", g = V(0.05, 0.9, 0.8) })
	w.setze("Schnalle", { form = "q", g = V(0.34, 0.34, 0.12), cf = CF(0, -0.58, -0.42) * Fo.RAUTE, farbe = BAUCH, mat = METALL })
	w.setze("Schurz", { form = "q", g = V(0.44, 0.44, 0.12), cf = CF(0, -0.86, -0.34) * W(0.16, 0, 0) * Fo.RAUTE, farbe = SCHWARZROT })
	w.setze("Knieplatte", function(s) return Fo.alsKlinge(s, V(0.37, -1.4, -0.06), V(0.37, -1.12, -0.6), OBEN, 0.34, 0.28, SCHWARZROT, nil, METALL) end)
	w.setze("Stiefelkappe", function(s) return { form = "w", g = V(0.56, 0.28, 0.54), cf = CF(0.37 * s, -2.07, -0.46), farbe = BLUT } end)
	w.setze("Sohle", function(s) return { g = V(0.42, 0.06, 0.78), cf = CF(0.37 * s, -2.29, -0.02) } end)
	w.setze("Finger", { g = V(0.3, 0.2, 0.26), farbe = SCHWARZROT })
	if not w.team then
		for _, p in w.figur:GetChildren() do
			local v = GLUTTEILE[p.Name]
			if v and p:IsA("BasePart") then glueht(p, v, if v <= 0.05 then 0.5 else 0) end -- Augen, Rachen und Herz brennen am hellsten
		end
	end

	-- ---------- Schwingen: Oberarm bis zum Handgelenk, von dort drei Fingerknochen, dazwischen gespannte Haut ----------
	local ACHSE = V(0.26, 0.74, 0.8)
	local GELENK, F1, F2, F3 = V(1.08, 1.62, 1.15), V(1.72, 3.02, 1.45), V(2.38, 1.78, 1.6), V(1.82, 0.42, 1.45)
	local schwinge: { { any } } = {}
	local function haengt(z: Zug?, s: number, g: Vector3, cf: CFrame)
		if z then table.insert(schwinge, { z, s, CF(-ACHSE.X * s, -ACHSE.Y, -ACHSE.Z) * cf }) end
	end
	local function knochen(a: Vector3, b: Vector3, stark: number, farbe: Color3, mat: Enum.Material)
		w.paar(function(s)
			local x = V(s, 1, 1)
			local g, cf = Fo.klingeLage(a * x, b * x, V(0.3 * s, 1, 0), stark, stark * 0.8)
			local z = w.zn("brust", "w", g, farbe, mat)
			haengt(z, s, g, cf)
			if z and mat == M.Neon then glueht(z.teil, 0.3) end
		end)
	end
	local function haut(a: Vector3, b: Vector3, c: Vector3, farbe: Color3)
		w.paar(function(s)
			local x = V(s, 1, 1)
			local g1, c1, g2, c2 = Fo.dreieck(a * x, b * x, c * x, 0.05)
			haengt(w.zn("brust", "w", g1, farbe, M.Metal), s, g1, c1)
			haengt(w.zn("brust", "w", g2, farbe, M.Metal), s, g2, c2)
		end)
	end
	local tief2, tief3 = GELENK:Lerp(F2, 0.6), GELENK:Lerp(F3, 0.62) -- hier greift die Haut am nächsten Finger an: Dessen Spitze steht vor, der Saum wird gezackt
	if not mittel then
		haut(ACHSE, F1, F3, HAUT)
		knochen(ACHSE, F1, 0.24, GLUT, M.Neon)
	else
		haut(if hoch then GELENK else ACHSE, F1, tief2, HAUT)
		haut(if hoch then GELENK else ACHSE, F2, tief3, DUNKEL)
		knochen(ACHSE, GELENK + V(0.1, 0.16, 0), 0.34, SCHWARZROT, METALL)
		knochen(GELENK, F1, 0.2, SCHWARZROT, METALL)
		knochen(GELENK, F2, 0.18, SCHWARZROT, METALL)
	end
	-- ---------- Kopf: Schnauze und Hörner ----------
	w.n("kopf", "q", V(0.52, 0.26, 0.76), CF(0, 1.25, -0.78 + vor), BLUT, METALL)
	if not w.hut then
		-- Horn aus drei Stücken: nach hinten außen, dann hoch, die Spitze wieder nach vorn
		local H0, H1, H2, H3 = V(0.32, 1.84, 0.12), V(0.62, 2.08, 0.4), V(0.82, 2.42, 0.42), V(0.76, 2.84, 0.1)
		w.paar(function(s)
			local x = V(s, 1, 1)
			if not mittel then
				Fo.klinge(w, "kopf", H0 * x, V(0.9, 3.0, 0.3) * x, V(s, 0, 0), 0.34, 0.24, KNOCHEN)
				return
			end
			local function stueck(a: Vector3, b: Vector3, dick: number, farbe: Color3)
				w.n("kopf", "q", V(dick, dick, (b - a).Magnitude + 0.08), CFrame.lookAt((a + b) / 2 * x, b * x) * Fo.RAUTE, farbe)
			end
			stueck(H0, H1, 0.28, HORN)
			stueck(H1, H2, 0.22, HORN:Lerp(KNOCHEN, 0.5))
			Fo.klinge(w, "kopf", H2 * x, H3 * x, V(s, 0, 0), 0.24, 0.2, KNOCHEN)
		end)
	end
	if mittel then
		w.n("kopf", "w", V(0.52, 0.26, 0.36), CF(0, 1.25, -1.33 + vor), BLUT, METALL) -- Nase fällt nach vorn ab
		w.n("kopf", "w", V(0.36, 0.16, 0.8), CF(0, 1.45, -0.78 + vor), SCHWARZROT, METALL) -- Nasenrücken
		w.paar(function(s)
			local x = V(s, 1, 1)
			Fo.klinge(w, "kopf", V(0.08, 1.58, -0.6 + vor) * x, V(0.78, if w.hut then 1.66 else 1.9, -0.16 + vor) * x, OBEN, 0.2, 0.26, SCHWARZROT, METALL) -- Brauenwulst
			Fo.klinge(w, "kopf", V(0.21, 1.14, -1.2 + vor) * x, V(0.2, 0.82, -1.26 + vor) * x, V(0, 0, -1), 0.14, 0.1, KNOCHEN) -- Fang
			Fo.klinge(w, if s < 0 then "armL" else "armR", V(1.02, 1.0, -0.04) * x, V(1.5, 1.5, 0.2) * x, V(-s, 0, 0), 0.4, 0.2, SCHWARZROT, METALL) -- Schulterdorn
		end)
	end
	-- ---------- Schwanz: Glieder mit Grat, am Ende eine Klinge ----------
	local glieder: { { any } } = {}
	local n = if hoch then 6 elseif mittel then 3 else 1
	for i = 1, n do
		local dick, lang = 0.46 - 0.3 * (i - 1) / n, 1.7 / n
		if n == 1 then dick, lang = 0.3, 1.4 end
		table.insert(glieder, { w.zn("brust", if n == 1 then "w" else "q", V(dick, dick, lang + 0.06), if i % 2 == 0 then SCHWARZROT else BLUT, METALL), lang, dick })
	end
	local spitze: { { any } } = {}
	if mittel then
		for _, s in { -1, 1 } do -- zwei Keile Rücken an Rücken: ein Dolch
			table.insert(spitze, { w.zn("brust", "w", V(0.08, 0.2, 0.7), GLUT, M.Neon), CF(0.1 * s, 0, 0.32) * W(0, PI, 0) * W(0, 0, PI / 2 * s) })
			local z = spitze[#spitze][1]
			if z then glueht(z.teil, 0.8) end
		end
	end
	local dornen: { { any } } = {}
	if hoch then for i = 1, 5, 2 do table.insert(dornen, { w.zn("brust", "w", V(0.09, 0.3 - 0.03 * i, 0.34), KNOCHEN), i }) end end
	w.immer(function(t)
		local cf = CF(0, -0.62, 0.3) * W(0.75, 0, 0)
		for i, e in glieder do
			local lang: number = e[2]
			if i > 1 then cf = cf * W(-0.95 / n, sin(t * 2.2 - i * 3.6 / n) * 1.2 / n, 0) end
			local mitte = cf * CF(0, 0, lang / 2)
			w.stell(e[1], if n == 1 then mitte * W(0, PI, 0) else mitte * Fo.RAUTE)
			for _, d in dornen do if d[2] == i then w.stell(d[1], mitte * CF(0, e[3] * 0.62 + 0.06, 0.06) * W(-0.3, 0, 0)) end end
			cf = cf * CF(0, 0, lang)
		end
		for _, e in spitze do w.stell(e[1], cf * e[2]) end
	end)

	if hoch then
		-- Dritte Flughaut bis zum Rücken, dritter Finger, Daumenkralle, glühende Adern in der Haut
		haut(ACHSE, GELENK, tief3, HAUT)
		knochen(GELENK, F3, 0.16, SCHWARZROT, METALL)
		knochen(GELENK, GELENK + V(-0.04, 0.42, -0.2), 0.16, KNOCHEN, M.SmoothPlastic)
		knochen(GELENK + V(0.05, 0, -0.03), F1:Lerp(tief2, 0.5), 0.07, GLUT, M.Neon)
		knochen(GELENK + V(0.05, 0, -0.03), F2:Lerp(tief3, 0.5), 0.07, GLUT, M.Neon)
		w.paar(function(s, q)
			local x = V(s, 1, 1)
			for i = 0, 1 do Fo.klinge(w, "kopf", V(0.23, 1.14, -0.98 + 0.24 * i + vor) * x, V(0.22, 0.96, -1.0 + 0.24 * i + vor) * x, V(0, 0, -1), 0.13, 0.08, KNOCHEN) end -- Zähne
			Fo.klinge(w, "kopf", V(0.18, 0.88, -1.1 + vor) * x, V(0.17, 1.14, -1.12 + vor) * x, V(0, 0, -1), 0.12, 0.08, KNOCHEN) -- Hauer im Unterkiefer
			-- Schulter: zwei weitere Schuppen übereinander, dahinter ein zweiter Dorn
			for i = 0, 1 do Fo.raute(w, "arm" .. q, 0.7 - 0.1 * i, 0.16, CF((1.32 + 0.12 * i) * s, 0.74 - 0.3 * i, 0) * W(0, 0, -(1.0 + 0.3 * i) * s) * W(PI / 2, 0, 0), if i == 0 then BLUT else SCHWARZROT, METALL) end
			Fo.klinge(w, "arm" .. q, V(1.14, 0.96, 0.3) * x, V(1.46, 1.16, 0.8) * x, V(-s, 0, 0), 0.24, 0.16, KNOCHEN)
			-- Krallen: drei an jeder Hand, drei an jedem Fuß
			for i = -1, 1 do
				Fo.klinge(w, "hand" .. q, V(1.04 + 0.13 * i, -0.02 - 0.05 * math.abs(i), -0.74) * x, V(1.04 + 0.16 * i, -0.16, -1.16) * x, OBEN, 0.13, 0.09, KNOCHEN)
				Fo.klinge(w, "fuss" .. q, V(0.37 + 0.18 * i, -2.13, -0.62) * x, V(0.37 + 0.22 * i, -2.32, -1.04) * x, OBEN, 0.2, 0.12, KNOCHEN)
			end
			Fo.raute(w, "schenkel" .. q, 0.36, 0.12, CF(0.5 * s, -0.86, -0.02) * W(0, -PI / 2 * s, 0) * W(0.2, 0, 0), SCHWARZROT, METALL) -- Hüftschuppe
			Fo.raute(w, "brust", 0.44, 0.12, CF(0.4 * s, 0.9, -0.5) * W(0.3, -0.3 * s, 0), SCHWARZROT, METALL) -- Brustschuppe
		end)
	end
	w.immer(function(t, v)
		local auf = ausbruch(t)
		local schlag = sin(t * (1.7 + v * 0.1)) * 0.09 + auf * 0.16 - min(0.3, v * 0.014)
		local falten = 0.1 + min(0.35, v * 0.02) - auf * 0.2 -- beim Laufen legen sich die Schwingen etwas an
		for _, e in schwinge do
			local s = e[2] :: number
			w.stell(e[1], CF(ACHSE.X * s, ACHSE.Y, ACHSE.Z) * W(0, -falten * s, schlag * s) * e[3])
		end
	end)
	w.immer(function(t)
		local auf = ausbruch(t)
		for _, e in glut do
			local welle = 0.5 + 0.5 * sin((t * 0.55 - e[2]) * 2 * PI)
			-- Im Team glühen die Kanten in der Farbe, die sie beim Bau bekommen haben (große Flächen: Teamfarbe)
			e[1].Color = if w.team then (e[4] :: Color3):Lerp(SCHWARZ, 0.4 * (1 - welle)):Lerp(WEISS, auf * 0.45) else BLUT:Lerp(GLUT, 0.35 + 0.65 * welle):Lerp(HELL, max(auf, e[3] + welle * welle * 0.35))
		end
	end)
	w.teilchen("feuer", GLUT, C(120, 0, 12), 12)
	w.leuchten(C(255, 50, 20), 1.3)
	w.schweif(C(255, 120, 40), C(120, 0, 16))
end
BAU["Neon"] = function(w: Bauer)
	local A, B = if w.team then w.licht1 else CYAN, if w.team then w.ton(0.62) else C(255, 50, 200)
	local KAPPE = C(150, 158, 176)
	w.weg({ "BrustL", "BrustR", "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Stirn", "Ohr", "Schurz", "Beinlicht" })
	local rohre = {}
	local function rohr(glied: string, a: Vector3, b: Vector3, farbe: Color3, dick: number?) table.insert(rohre, Fo.rohr(w, glied, a, b, dick or 0.12, farbe, M.Neon)) end
	-- Kopf: schwarzer Würfel in einem Rahmen aus Leuchtröhren
	Fo.kopf(w, "q", V(0.98, 0.9, 0.96), 0.1)
	Fo.visier(w, "q", V(0.86, 0.42, 0.2), CF(0, 1.44, -0.44))
	Fo.augen(w, "q", V(0.26, 0.22, 0.08), 0.22, 1.45, -0.56)
	local hx, hu, ho, hz = 0.76, 1.08, 2.2, 0.7
	w.setze("Kinn", { form = "q", g = V(0.24, 0.1, 1.44), cf = CF(0, 1.04, 0), ton = 0.3 }) -- Träger des Rahmens
	if w.hut then hx, ho = 0.86, 1.86 end
	local function rahmen(z: number, a: Color3, b: Color3)
		rohr("kopf", V(-hx, hu, z), V(-hx, ho, z), a)
		rohr("kopf", V(hx, hu, z), V(hx, ho, z), a)
		if not w.hut then rohr("kopf", V(-hx, ho, z), V(hx, ho, z), b) end
		rohr("kopf", V(-hx, hu, z), V(hx, hu, z), b)
	end
	rahmen(-hz, A, B)
	-- Schultern: offene Dreiecke aus drei Röhren
	w.paar(function(s, q)
		local innen, aussen, oben = V(0.86 * s, 0.5, 0), V(1.92 * s, 0.6, 0), V(1.3 * s, 1.5, 0)
		w.setze("Panzer" .. q, { form = "q", g = V(0.5, 0.42, 0.62), cf = CF(1.16 * s, 0.76, 0) * W(0, 0, -0.1 * s), ton = 0.1 })
		rohr("arm" .. q, innen, aussen, A)
		rohr("arm" .. q, aussen, oben, B)
		rohr("arm" .. q, oben, innen, A)
	end)
	-- Rumpf: schmales schwarzes Schild, auf dem die Röhren als Welle laufen
	w.setze("Bauch", { form = "q", g = V(1.18, 1.2, 0.8) })
	w.setze("Kragen", { form = "q", g = V(0.7, 0.2, 0.7), cf = CF(0, 1.02, 0), ton = 0.12 })
	w.setze("Lampenring", { g = V(0.14, 0.52, 0.52), cf = CF(0, 0.44, -0.42) * Fo.VORN, farbe = KAPPE })
	w.setze("Brustlicht", { g = V(0.16, 0.36, 0.36), cf = CF(0, 0.44, -0.45) * Fo.VORN })
	w.setze("Tornister", { form = "q", g = V(0.9, 0.86, 0.36), cf = CF(0, 0.44, 0.56), farbe = C(58, 64, 80) })
	Fo.stulpe(w, "q", V(0.4, 0.38, 0.5), 0.4, 0.1)
	-- Beine: dünne Stäbe, an jeder Seite eine Röhre
	Fo.beine(w, { form = "q", g = V(0.42, 0.52, 0.42), z = 0.1, ton = 0.06 }, { form = "q", g = V(0.4, 0.6, 0.4), z = 0.1, ton = 0.06 }, { form = "q", g = V(0.56, 0.24, 0.42), y = -0.02, z = -0.03, ton = 0.16 })
	w.leuchten(CYAN)
	w.schweif(CYAN, C(255, 40, 200))
	if w.stufe >= 2 then
		rahmen(hz, B, A)
		for _, x in { -1, 1 } do rohr("kopf", V(hx * x, ho, -hz), V(hx * x, ho, hz), A) end
		w.paar(function(s, q) rohr("schiene" .. q, V((if w.stufe >= 3 then 0.7 else 0.61) * s, -1.24, 0), V((if w.stufe >= 3 then 0.7 else 0.61) * s, -2.06, 0), if s < 0 then A else B) end)
		-- Welle unter dem Brustlicht
		rohr("brust", V(-0.54, 0.12, -0.46), V(-0.2, -0.08, -0.46), B, 0.09)
		rohr("brust", V(-0.2, -0.08, -0.46), V(0.2, 0.12, -0.46), B, 0.09)
		rohr("brust", V(0.2, 0.12, -0.46), V(0.54, -0.08, -0.46), B, 0.09)
	end
	if w.stufe >= 3 then
		-- Halter an den Beinen, Fassungen an den Ecken der Dreiecke, Vorschaltkasten mit Kabel
		w.paar(function(s, q)
			for i = 0, 1 do w.n("schiene" .. q, "q", V(0.22, 0.08, 0.16), CF(0.61 * s, -1.34 - 0.6 * i, 0), KAPPE, M.Metal) end
			w.n("arm" .. q, "k", V(0.2, 0.2, 0.2), CF(1.92 * s, 0.6, 0), KAPPE, M.Metal)
			w.n("arm" .. q, "k", V(0.2, 0.2, 0.2), CF(1.3 * s, 1.5, 0), KAPPE, M.Metal)
		end)
		w.paar(function(s) rohr("brust", V(0.55 * s, 0.94, -0.44), V(0.55 * s, 0.24, -0.44), A, 0.09) end)
		Fo.rohr(w, "brust", V(0.24, 0.8, 0.66), V(0.3, 1.24, 0.5), 0.08, C(30, 34, 44), M.SmoothPlastic)
		rohr("brust", V(-0.32, 0.24, 0.76), V(0.32, 0.24, 0.76), A, 0.09)
		rohr("brust", V(-0.32, 0.6, 0.76), V(0.32, 0.6, 0.76), B, 0.09)
	end
	-- Die Röhren laufen reihum an, und ab und zu flackert eine kurz
	local ton = {}
	for i, p in rohre do ton[i] = p.Color end
	w.immer(function(t)
		local k = t * 11 % (#rohre + 26)
		local wackel = (t * 0.63) // 1 * 7 % max(1, #rohre) + 1
		for i, p in rohre do
			local hell = 1 - min(1, abs(i - k) / 2.5)
			local aus = if i == wackel and t * 0.63 % 1 < 0.22 and sin(t * 70) > 0 then 0.6 else 0
			p.Color = ton[i]:Lerp(WEISS, hell * 0.6):Lerp(SCHWARZ, aus)
		end
	end)
end
BAU["Matrix"] = function(w: Bauer)
	local GRUENLICHT, HELL, DUNKEL = if w.team then w.licht1 else C(40, 255, 100), if w.team then w.ton(0.8) else C(205, 255, 215), if w.team then w.ton(-0.45) else C(4, 74, 28)
	local STAHL, TIEF = C(96, 112, 108), C(10, 16, 14)
	if w.hut then w.weg({ "Helmkamm" }) end -- der Kamm des Grundroboters läge sonst über dem Gesicht
	w.weg({ "BrustL", "BrustR", "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Ohr", "Finger", "Schurz", "Schnalle" })
	-- Kopf: flacher Bildschirm mit Rand, zwei Stabantennen
	Fo.kopf(w, "q", V(1.46, 0.94, 0.42), 0.05, { "Ohrfinne", "Ohrlicht" })
	if not w.hut then
		w.setze("Helmkamm", { form = "q", g = V(0.8, 0.66, 0.44), cf = CF(0, 1.38, 0.3), ton = 0.12 })
		w.setze("Stirn", { form = "q", g = V(1.6, 0.13, 0.54), cf = CF(0, 1.89, -0.02), ton = 0.36 })
		w.setze("Kinn", { form = "q", g = V(1.6, 0.13, 0.54), cf = CF(0, 0.96, -0.02), ton = 0.36 })
	end
	Fo.visier(w, "q", if w.hut then V(1.06, 0.56, 0.2) else V(1.3, 0.78, 0.2), CF(0, 1.41, if w.hut then -0.56 else -0.16))
	Fo.augen(w, "q", V(0.24, 0.34, 0.08), 0.27, 1.45, if w.hut then -0.67 else -0.27)
	-- Mantel: schmaler Rumpf, hoher Kragen, darunter lange Streifen bis zu den Knöcheln
	w.setze("Bauch", { form = "q", g = V(1.24, 0.9, 0.86) })
	w.setze("Kragen", { form = "q", g = V(1.02, 0.44, 0.16), cf = CF(0, 1.0, 0.42) * W(0.2, 0, 0), ton = 0.22 })
	w.setze("Lampenring", { form = "q", g = V(0.52, 0.52, 0.12), cf = CF(0, 0.46, -0.45), farbe = STAHL })
	w.setze("Brustlicht", { form = "q", g = V(0.34, 0.34, 0.12), cf = CF(0, 0.46, -0.49) })
	w.setze("Tornister", { form = "q", g = V(1.08, 1.3, 0.46), cf = CF(0, 0.5, 0.66), farbe = STAHL })
	w.setze("Taille", { form = "q", g = V(1.1, 0.4, 0.8), cf = CF(0, -0.3, 0), farbe = TIEF })
	local bahnen: { { any } } = {}
	local LAGE = { { 0.42, -0.52, 0.22 }, { -0.42, -0.52, -0.22 }, { 0.7, -0.14, 1.35 }, { -0.7, -0.14, -1.35 }, { 0.26, 0.5, PI - 0.15 }, { -0.26, 0.5, PI + 0.15 }, { 0.66, 0.36, 2.15 }, { -0.66, 0.36, -2.15 } }
	for i = 1, (if w.stufe == 1 then 6 else 8) do
		local e = LAGE[i]
		local ruhe = CF(e[1], -0.5, e[2]) * W(0, -e[3], 0)
		table.insert(bahnen, { w.zn("huefte", "q", V(0.54, 1.56, 0.07), w.ton(if i % 2 == 0 then 0.24 else 0.1), w.stoff), ruhe, i })
	end
	-- Schultern: Serverblätter, drei je Seite
	local lichter = {}
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "q", g = V(0.14, 0.92, 1.0), cf = CF(0.94 * s, 0.84, 0), ton = 0.22 })
		for i = 1, if w.stufe >= 2 then 2 else 1 do w.l("arm" .. q, "q", V(0.14, 0.92 - 0.18 * i, 1.0 - 0.12 * i), CF((0.94 + 0.23 * i) * s, 0.84, 0), 0.22 - 0.1 * i) end
		w.n("arm" .. q, "z", V(0.62, 0.3, 0.3), CF(1.1 * s, 0.84, 0), STAHL, M.Metal) -- Welle, auf der die Blätter sitzen
	end)
	Fo.stulpe(w, "q", V(0.44, 0.42, 0.62), 0.4, 0.12)
	w.leuchten(C(40, 255, 100))
	w.teilchen("quadrat", C(120, 255, 150), C(0, 120, 40), 5, { fall = true })
	-- Zeichenregen: Leuchtblöcke in festen Spalten, die Helligkeit fällt von oben nach unten
	local regen: { { any } } = {}
	local function block(glied: string, spalte: number, zeile: number, cf: CFrame, breit: number?)
		local p = w.n(glied, "q", V(breit or 0.09, 0.12, 0.05), cf, GRUENLICHT, M.Neon)
		if p then table.insert(regen, { p, spalte, zeile }) end
	end
	local anhaengsel: { { any } } = {}
	if w.stufe >= 2 then
		w.paar(function(s, q)
			if not w.hut then
				Fo.rohr(w, "kopf", V(0.34 * s, 1.8, 0.16), V(0.66 * s, 2.72, 0.24), 0.06, STAHL)
			end
			for i = 0, if w.stufe >= 3 then 2 else 1 do block("brust", s, i, CF(0.44 * s, 0.76 - 0.26 * i, -0.44)) end
			table.insert(lichter, w.n("arm" .. q, "q", V(0.08, 0.5, 0.05), CF(0.94 * s, 0.84, -0.51), GRUENLICHT, M.Neon))
		end)
	end
	if w.stufe >= 3 then
		for i, e in bahnen do -- auf den Mantelstreifen fallen die Blöcke wirklich
			local z = w.zn("huefte", "q", V(0.11, 0.17, 0.1), GRUENLICHT, M.Neon)
			if z then table.insert(anhaengsel, { z, e, i }) end
		end
		w.paar(function(s, q)
			if not w.hut then w.n("kopf", "q", V(0.13, 0.13, 0.13), CF(0.66 * s, 2.74, 0.24), GRUENLICHT, M.Neon) end
			table.insert(lichter, w.n("arm" .. q, "q", V(0.08, 0.36, 0.05), CF(1.17 * s, 0.84, -0.45), GRUENLICHT, M.Neon))
		end)
		for i = 0, 2 do -- Einschübe im Serverschrank
			w.n("brust", "q", V(0.9, 0.27, 0.06), CF(0, 0.88 - 0.37 * i, 0.89), TIEF, M.Metal)
			table.insert(lichter, w.n("brust", "q", V(0.12, 0.07, 0.05), CF(-0.32 + 0.2 * (i * 2 % 3), 0.88 - 0.37 * i, 0.92), GRUENLICHT, M.Neon))
		end
	end
	w.immer(function(t, v)
		local weht = min(0.5, v * 0.03)
		for _, e in bahnen do
			local i = e[3] :: number
			local cf = (e[2] :: CFrame) * W(0.07 + (if i > 4 then weht else weht * 0.25) + sin(t * 1.7 + i * 1.3) * 0.05, 0, 0) -- unten nach außen
			w.stell(e[1], cf * CF(0, -0.78, 0))
			e[4] = cf
		end
		for _, e in anhaengsel do
			local i = e[3] :: number
			local k = (t * (0.5 + Werk.zuf(i) * 0.4) + Werk.zuf(i * 3)) % 1
			w.stell(e[1], (e[2][4] :: CFrame) * CF(if i % 4 < 2 then 0.08 else -0.08, -0.12 - k * 1.3, -0.02))
			local teil = (e[1] :: any).teil
			teil.Color = if k < 0.16 then HELL else GRUENLICHT:Lerp(DUNKEL, k)
		end
		for _, e in regen do
			local k = (t * 1.1 - (e[3] :: number) * 0.2 + (e[2] :: number) * 0.23) % 1
			e[1].Color = if k < 0.14 then HELL else GRUENLICHT:Lerp(DUNKEL, k)
		end
	end)
	Werk.lauf(w, lichter, DUNKEL, HELL, 6)
end
BAU["Schaltkreis"] = function(w: Bauer)
	local GOLD2, PLATINE, CHIP, SILBER = C(255, 208, 74), if w.team then w.ton(-0.35) else C(18, 96, 56), C(26, 28, 34), C(206, 212, 222)
	local LICHT, AUS = if w.team then w.ton(0.8) else C(190, 255, 205), if w.team then w.ton(0.15) else C(214, 158, 40)
	if w.hut then w.weg({ "Helmkamm" }) end -- der Kamm des Grundroboters läge sonst über dem Gesicht
	w.weg({ "BrustL", "BrustR", "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Stirn", "Kinn", "Ohr", "Finger", "Schurz" })
	-- Kontaktfüßchen: kurzer Steg nach außen, abgeknickt nach unten (auf „Niedrig“ nur der Steg)
	local function fuesse(glied: string, s: number, x: number, y: number, z: number, n: number, ab: number, dick: number)
		for i = 0, n - 1 do w.n(glied, "q", V(0.56, dick, 0.16), CF(x * s, y - i * ab, z) * W(0, 0, -0.35 * s), GOLD2, M.Metal, nil, 0.1) end
	end
	-- Kopf: Prozessor – flacher schwarzer Block mit goldenem Deckel und Füßchen
	Fo.kopf(w, "q", V(1.36, 0.94, 1.06), 0, { "Ohrfinne", "Ohrlicht" })
	if not w.hut then
		w.setze("Kuppel", { mat = M.SmoothPlastic })
		if not w.team then w.setze("Kuppel", { farbe = CHIP }) end
		w.setze("Helmkamm", { form = "q", g = V(1.06, 0.16, 0.8), cf = CF(0, 1.88, 0), ton = 0 })
	end
	Fo.visier(w, "q", V(1.12, 0.5, 0.2), CF(0, 1.42, -0.48))
	Fo.augen(w, "q", V(0.3, 0.2, 0.08), 0.27, 1.43, -0.6)
	-- Rumpf: grüne Platine, auf der alles sitzt
	w.setze("Bauch", { form = "q", g = V(1.2, 1.0, 0.8), farbe = PLATINE })
	w.n("brust", "q", V(1.6, 1.1, 0.12), CF(0, 0.4, -0.44), PLATINE, M.SmoothPlastic)
	w.setze("Kragen", { form = "q", g = V(0.7, 0.2, 0.7), cf = CF(0, 0.96, 0), ton = -0.2 })
	w.setze("Lampenring", { form = "q", g = V(0.6, 0.6, 0.14), cf = CF(0, 0.46, -0.52), farbe = CHIP })
	w.setze("Brustlicht", { form = "q", g = V(0.38, 0.38, 0.12), cf = CF(0, 0.46, -0.57) })
	-- Schultern: Speicherriegel hochkant, zwei je Seite
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "q", g = V(0.16, 0.86, 1.24), cf = CF(1.12 * s, 1.0, 0), ton = 0 })
		w.n("arm" .. q, "q", V(0.16, 1.3, 1.08), CF((if w.stufe == 1 then 1.27 else 1.42) * s, 1.24, 0), PLATINE)
	end)
	-- Beine: Kondensatoren mit heller Kappe
	Fo.beine(w, { form = "z", g = V(0.4, 0.48, 0.48), z = 0.1, dreh = Fo.STEHT, ton = -0.2 }, { form = "z", g = V(0.62, 0.6, 0.6), y = -0.02, z = 0.1, dreh = Fo.STEHT }, { form = "q", g = V(0.56, 0.26, 0.4) })
	w.setze("Knieplatte", function(s) return { form = "z", g = V(0.12, 0.54, 0.54), cf = CF(0.37 * s, -1.31, 0) * Fo.STEHT, farbe = SILBER } end)
	Fo.stulpe(w, "q", V(0.44, 0.36, 0.6), 0.42, 0)
	local n = if w.stufe == 1 then 2 elseif w.stufe == 2 then 3 else 4
	local kopf = if w.hut then 0.74 else 0.86
	w.paar(function(s) fuesse("kopf", s, kopf, 1.7, 0, if w.hut then min(n, 3) else n, 0.68 / max(1, n - 1), if n == 2 then 0.16 else 0.1) end)
	-- Rücken: Lüfter mit fünf Blättern vor einer runden Scheibe
	w.setze("Tornister", { form = "q", g = V(1.3, 1.24, 0.3), cf = CF(0, 0.48, 0.52), farbe = CHIP })
	local blaetter: { any } = {}
	for i = 1, if w.stufe == 1 then 2 else 5 do table.insert(blaetter, w.zn("brust", "e", V(0.42, 0.5, 0.1), w.ton(0.1), w.stoff)) end
	w.immer(function(t)
		for i, z in blaetter do w.stell(z, CF(0, 0.48, 0.74) * W(0, 0, t * 5 + i * 2 * PI / #blaetter) * CF(0, 0.28, 0) * W(0, 0.45, 0)) end
	end)
	w.teilchen("quadrat", C(150, 255, 180), C(255, 220, 90), 4)
	if w.stufe < 2 then return end
	w.n("brust", "z", V(0.16, 0.26, 0.26), CF(0, 0.48, 0.76) * Fo.VORN, SILBER, M.Metal)
	if not w.hut then -- Kühlkörper auf dem Prozessor: stehende Rippen
		for i = -1, 1 do w.n("kopf", "q", V(0.1, 0.5, 0.86), CF(0.32 * i, 2.16, 0), SILBER, M.Metal, nil, 0.1) end
	end
	w.paar(function(s, q) w.n("arm" .. q, "q", V(0.52, 0.14, 0.94), CF(1.2 * s, 0.6, 0), CHIP, M.SmoothPlastic) end) -- Sockel der Speicherriegel
	w.paar(function(s, q) fuesse("schiene" .. q, s, 0.72, -1.5, 0, if w.stufe >= 3 then 3 else 1, 0.18, 0.08) end)
	-- Leiterbahnen im rechten Winkel, darüber wandert Licht
	local bahn = {}
	local function strich(x: number, y: number, breit: number, hoch: number) table.insert(bahn, w.n("brust", "q", V(breit, hoch, 0.03), CF(x, y, if hoch > breit then -0.498 else -0.51), AUS, M.Neon)) end
	for _, s in if w.stufe >= 3 then { -1, 1 } else { -1 } do
		strich(0.5 * s, 0.88, 0.44, 0.05)
		strich(0.7 * s, 0.69, 0.05, 0.38)
		if w.stufe >= 3 then strich(0.54 * s, 0.5, 0.32, 0.05) end
	end
	if w.stufe >= 3 then
		strich(-0.42, 0.1, 0.05, 0.42)
		strich(0.06, -0.09, 0.9, 0.05)
		strich(0.54, 0.1, 0.05, 0.42)
		w.paar(function(s, q)
			for i = -1, 1, 2 do w.n("arm" .. q, "q", V(0.08, 0.46, 0.38), CF(1.51 * s, 1.36, 0.27 * i), CHIP, M.SmoothPlastic) end -- Speicherbausteine
		end)
		w.n("brust", "z", V(0.06, 1.16, 1.16), CF(0, 0.48, 0.68) * Fo.VORN, C(84, 90, 102), M.Metal)
	end
	Werk.lauf(w, bahn, AUS, LICHT, 7)
end
BAU["Hochspannung"] = function(w: Bauer)
	local DRAHT, KERAMIK, STAHL, BOGEN = C(226, 134, 62), C(226, 232, 238), C(120, 130, 148), C(190, 230, 255)
	w.weg({ "Schulterlicht", "Brustplatte", "BrustL", "BrustR", "Ader", "Ohr", "Tornisterdeckel", "Auspuff", "Auspuffglut", "Wange", "Stirn", "Schurz" })
	-- Kopf: Isolator aus Keramiktellern, oben die Kugel, auf die der Lichtbogen überspringt
	Fo.kopf(w, "e", V(1.14, 1.06, 1.14), 0, { "Ohrfinne", "Ohrlicht" })
	if not w.hut then w.setze("Helmkamm", { form = "z", g = V(0.14, 1.36, 1.36), cf = CF(0, 1.74, 0) * Fo.STEHT, farbe = KERAMIK }) end
	Fo.visier(w, "q", V(1.0, 0.34, 0.4), CF(0, 1.42, -0.44))
	Fo.augen(w, "q", V(0.34, 0.12, 0.08), 0.25, 1.43, -0.66, 0.35)
	w.setze("Kinn", { form = "z", g = V(0.16, 0.92, 0.92), cf = CF(0, 1.02, 0) * Fo.STEHT, farbe = KERAMIK })
	-- Schultern: zwei hohe Drahtspulen mit breitem Ring und leuchtender Kugel
	local oben = {}
	w.paar(function(s, q)
		local cf = CF(1.16 * s, 0.68, 0) * W(0, 0, -0.2 * s)
		w.setze("Panzer" .. q, { form = "z", g = V(0.5, 0.86, 0.86), cf = cf * CF(0, 0.06, 0) * Fo.STEHT })
		w.n("arm" .. q, "z", V(0.9, 0.5, 0.5), cf * CF(0, 0.7, 0) * Fo.STEHT, DRAHT, M.Metal)
		w.n("arm" .. q, "e", V(1.02, 0.36, 1.02), cf * CF(0, 1.24, 0), STAHL, M.Metal, nil, 0.25)
		table.insert(oben, w.n("arm" .. q, "k", V(0.34, 0.34, 0.34), cf * CF(0, 1.5, 0), BOGEN, M.Neon))
	end)
	local licht = w.leuchten(C(110, 190, 255))
	local function ziel(s: number): Vector3 return if w.hut then V(0.95 * s, 0.3, 0.9) else V(0, 2.02, 0) end -- mit Hut springt der Bogen zum Rücken
	local strecken = { { "Bauch", V(-1.42, 1.7, 0), if w.stufe == 1 and not w.hut then V(1.42, 1.7, 0) else ziel(-1) } }
	if w.stufe >= 2 then table.insert(strecken, { "Bauch", V(1.42, 1.7, 0), ziel(1) }) end
	if w.stufe >= 3 then table.insert(strecken, { "Bauch", V(-0.5, 0.5, 1.12), V(0.5, 0.5, 1.12) }) end
	Werk.blitze(w, strecken, BOGEN, licht)
	-- Rumpf: Umspannkasten mit Kühlrippen, davor die Leuchtröhre
	w.setze("Bauch", { form = "q", g = V(1.3, 1.16, 0.96) })
	w.setze("Rippe", function(s) return { g = V(0.1, 0.9, 0.86), cf = CF(0.74 * s, 0.36, 0), farbe = STAHL } end)
	w.setze("Brustlicht", { g = V(0.2, 0.5, 0.5), cf = CF(0, 0.44, -0.62) * Fo.VORN })
	w.setze("Lampenring", { g = V(0.2, 0.74, 0.74), cf = CF(0, 0.44, -0.56) * Fo.VORN, farbe = DRAHT })
	w.setze("Tornister", { g = V(0.96, 1.0, 0.4), cf = CF(0, 0.44, 0.68), ton = -0.2 })
	w.setze("Rueckenlicht", { cf = CF(0, 0.5, 0.89) })
	Fo.stulpe(w, "z", V(0.4, 0.5, 0.5), 0.45, 0, DRAHT)
	Fo.beine(w, { form = "z", g = V(0.5, 0.4, 0.4), z = 0.1, dreh = Fo.STEHT }, { form = "z", g = V(0.62, 0.34, 0.34), z = 0.1, dreh = Fo.STEHT }, { form = "q", g = V(0.56, 0.3, 0.6) })
	w.teilchen("funke", C(170, 220, 255), nil, 6)
	Werk.pulsen(w, oben, C(110, 170, 255), WEISS, 9, 1.7)
	if w.stufe < 2 then return end
	w.n("kopf", "z", V(0.12, 0.84, 0.84), CF(0, if w.hut then 0.9 else 1.92, 0) * Fo.STEHT, KERAMIK)
	if not w.hut then table.insert(oben, w.n("kopf", "k", V(0.36, 0.36, 0.36), CF(0, 2.14, 0), BOGEN, M.Neon)) end
	w.paar(function(s, q)
		w.n("schiene" .. q, "z", V(0.12, 0.66, 0.66), CF(0.37 * s, -1.42, 0) * Fo.STEHT, KERAMIK)
		w.n("schiene" .. q, "z", V(0.12, 0.6, 0.6), CF(0.37 * s, -1.68, 0) * Fo.STEHT, KERAMIK)
		w.n("brust", "q", V(0.12, 0.92, 0.5), CF(0.3 * s, 0.44, 0.96), STAHL, M.Metal)
	end)
	if w.stufe < 3 then return end
	w.paar(function(s, q)
		local cf = CF(1.16 * s, 0.68, 0) * W(0, 0, -0.2 * s)
		for i = 0, 3 do w.n("arm" .. q, "z", V(0.07, 0.58, 0.58), cf * CF(0, 0.42 + i * 0.19, 0) * Fo.STEHT, C(255, 188, 110), M.Metal) end -- Windungen
		w.n("brust", "q", V(0.12, 0.92, 0.5), CF(0.1 * s, 0.44, 0.96), STAHL, M.Metal)
		Fo.rohr(w, "brust", V(0.42 * s, -0.08, -0.46), V(0.24 * s, 0.24, -0.6), 0.11, C(30, 32, 40), M.SmoothPlastic)
		w.n("brust", "z", V(0.1, 0.24, 0.24), CF(0.45 * s, 0.76, -0.5) * Fo.VORN, KERAMIK)
	end)
end
BAU["Plasmakern"] = function(w: Bauer)
	local ROSA, VIO, HELL = w.frei(C(255, 120, 240), 0.45), w.frei(C(140, 80, 255), 0.2), if w.team then w.ton(0.85) else C(214, 246, 255)
	local KUPFER, STAHL, TIEF = C(222, 130, 70), C(150, 156, 182), C(34, 28, 52)
	if w.hut then w.weg({ "Helmkamm" }) end -- der Kamm des Grundroboters läge sonst über dem Gesicht
	w.weg({ "BrustL", "BrustR", "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Stirn", "Finger", "Schurz" })
	local mitte = CF(0, 1.98, 0)
	if not w.hut then
		-- Kopf: Plasmakugel. Unten der Sockel mit Augen, darüber die große Glaskugel, in der Fäden umhertasten
		Fo.kopf(w, "e", V(0.94, 0.66, 0.94), 0, { "Ohrfinne", "Ohrlicht", "Ohr", "Helmkamm" })
		w.setze("Kinn", { form = "z", g = V(0.42, 1.36, 1.36), cf = CF(0, 1.2, 0) * Fo.STEHT, ton = 0.12 })
		Fo.visier(w, "z", V(0.3, 1.42, 1.42), CF(0, 1.22, 0) * Fo.STEHT)
		Fo.augen(w, "q", V(0.3, 0.2, 0.1), 0.25, 1.22, -0.68)
		w.n("kopf", "k", V(1.62, 1.62, 1.62), mitte, if w.team then w.ton(0.55) else C(206, 186, 255), M.Glass, 0.54)
		w.n("kopf", "k", V(0.42, 0.42, 0.42), mitte, HELL, M.Neon)
	end
	-- Schultern: dicke Magnetringe liegen um die Oberarme
	w.paar(function(s, q)
		local cf = CF(1.16 * s, 0.5, 0.04) * W(0, 0, 0.1 * s)
		w.setze("Panzer" .. q, { form = "z", g = V(0.26, 1.16, 1.16), cf = cf * CF(0, 0.32, 0) * Fo.STEHT, ton = 0.12 })
		w.l("arm" .. q, "z", V(0.26, 1.16, 1.16), cf * CF(0, -0.22, 0) * Fo.STEHT, 0.12)
		w.n("arm" .. q, "z", V(0.32, 0.92, 0.92), cf * CF(0, 0.05, 0) * Fo.STEHT, KUPFER, M.Metal)
	end)
	-- Brust: Reaktor
	w.setze("Bauch", { form = "e", g = V(1.4, 1.4, 1.14) })
	w.setze("Kragen", { form = "z", g = V(0.2, 1.1, 1.1), cf = CF(0, 0.98, 0) * Fo.STEHT, ton = 0.2 })
	w.setze("Lampenring", { g = V(0.2, 0.86, 0.86), cf = CF(0, 0.44, -0.52) * Fo.VORN, farbe = STAHL })
	w.setze("Brustlicht", { form = "e", g = V(0.62, 0.62, 0.4), cf = CF(0, 0.44, -0.56) })
	w.setze("Tornister", { form = "q", g = V(0.5, 0.9, 0.36), cf = CF(0, 0.44, 0.6), farbe = TIEF })
	-- Hände: je eine kleine Kugel auf dem Unterarm
	Fo.stulpe(w, "z", V(0.4, 0.5, 0.5), 0.42, 0.12, KUPFER)
	local kugeln = {}
	w.paar(function(s, q) table.insert(kugeln, w.n("hand" .. q, "k", V(0.4, 0.4, 0.4), CF(1.1 * s, 0.24, -0.16), ROSA, M.Neon)) end)
	-- Beine: Rohrbündel
	Fo.beine(w, { form = "z", g = V(0.5, 0.46, 0.46), z = 0.1, dreh = Fo.STEHT, ton = 0.06 }, { form = "z", g = V(0.7, 0.3, 0.3), x = 0.13, z = -0.06, dreh = Fo.STEHT, ton = 0.2 }, { form = "e", g = V(0.62, 0.4, 0.66), ton = 0.12 })
	w.teilchen("funke", CYAN, LILA, 8)
	w.leuchten(C(130, 170, 255))
	local faeden: { { any } } = {}
	if not w.hut then
		for i = 1, (if w.stufe == 1 then 1 elseif w.stufe == 2 then 4 else 7) do table.insert(faeden, { w.zn("kopf", "c", V(0.13, 0.62, 0.13), if i % 2 == 0 then ROSA else HELL, M.Neon), i }) end
	end
	w.immer(function(t)
		for _, e in faeden do
			local i = e[2] :: number
			w.stell(e[1], mitte * W(sin(t * 0.9 + i * 2.4) * 0.5 + i * 1.9, t * 0.5 + i * 2.4, sin(t * 1.7 + i) * 0.4) * CF(0, 0.46, 0))
		end
	end)
	if w.stufe >= 2 then
		-- Hinten zwei Behälter, die sich füllen
		local fuell: { { any } } = { {}, {} }
		w.paar(function(s, q)
			local k = if s < 0 then 1 else 2
			for i = 0, if w.stufe >= 3 then 2 else 0 do
				table.insert(fuell[k], w.n("brust", "z", V(if w.stufe >= 3 then 0.3 else 0.96, 0.36, 0.36), CF(0.46 * s, if w.stufe >= 3 then 0.12 + 0.33 * i else 0.45, 0.82) * Fo.STEHT, VIO, M.Neon))
			end
			w.n("brust", "z", V(0.16, 0.54, 0.54), CF(0.46 * s, 1.0, 0.82) * Fo.STEHT, STAHL, M.Metal)
			w.n("brust", "z", V(0.16, 0.54, 0.54), CF(0.46 * s, -0.1, 0.82) * Fo.STEHT, STAHL, M.Metal)
			w.n("schiene" .. q, "z", V(0.7, 0.24, 0.24), CF(0.2 * s, -1.63, -0.12) * Fo.STEHT, STAHL, M.Metal)
		end)
		w.immer(function(t)
			for k, l in fuell do
				local hoch = (0.5 - 0.5 * cos(t * 0.8 + k * 1.6)) * (#l + 0.4)
				for i, p in l do p.Color = TIEF:Lerp(if k == 1 then ROSA else VIO, min(1, max(0.1, hoch - i + 1))) end
			end
		end)
	end
	if w.stufe >= 3 then
		for i = 0, 2 do -- drei Klammern halten den Kern
			w.l("brust", "w", V(0.16, 0.2, 0.42), CF(0, 0.44, -0.62) * W(0, 0, PI + i * 2 * PI / 3) * CF(0, 0.4, 0) * W(-PI / 2, 0, 0) * W(0, 0, PI), 0.3)
		end
		w.paar(function(s, q)
			w.n("schiene" .. q, "z", V(0.1, 0.62, 0.62), CF(0.37 * s, -1.42, 0) * Fo.STEHT, KUPFER, M.Metal)
			w.n("schiene" .. q, "z", V(0.1, 0.62, 0.62), CF(0.37 * s, -1.84, 0) * Fo.STEHT, KUPFER, M.Metal)
			for i = -1, 1, 2 do w.n("arm" .. q, "z", V(0.07, 1.0, 1.0), CF(1.16 * s, 0.5, 0.04) * W(0, 0, 0.1 * s) * CF(0, 0.05 + 0.09 * i, 0) * Fo.STEHT, C(255, 180, 116), M.Metal) end
		end)
	end
	Fo.glimmen(w, kugeln, { "Brustlicht" }, C(110, 190, 255), if w.team then HELL else C(236, 180, 255), 5, 1.4)
end
BAU["Gewitter"] = function(w: Bauer)
	local GELBTON, WOLKE, TIEF, BLITZ = w.frei(C(250, 200, 52), 0.2), C(106, 102, 138), C(66, 62, 94), C(224, 234, 255)
	local MESSING, FELL = C(198, 158, 82), C(238, 226, 200)
	w.weg({ "BrustL", "BrustR", "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Stirn", "Ohr", "Finger", "Schurz" })
	-- Kopf: Regenhelm, die Krempe hinten tief heruntergezogen
	Fo.kopf(w, "e", V(1.16, 1.12, 1.16), -0.1, { "Ohrfinne", "Ohrlicht" })
	if not w.hut then
		w.setze("Helmkamm", { form = "e", g = V(1.62, 0.16, 1.7), cf = CF(0, 1.72, 0.12) * W(0.24, 0, 0), farbe = GELBTON })
		w.n("kopf", "e", V(1.2, 0.86, 1.2), CF(0, 1.76, 0.03), GELBTON)
	end
	Fo.visier(w, "e", V(0.98, 0.42, 0.46), CF(0, 1.42, -0.42))
	Fo.augen(w, "e", V(0.26, 0.2, 0.1), 0.24, 1.42, -0.65, -0.2)
	w.setze("Kinn", { form = "q", g = V(0.66, 0.2, 0.3), cf = CF(0, 1.08, -0.44) * W(0.2, 0, 0), ton = 0.2 })
	-- Regenmantel mit hohem Kragen; unten steht er in Falten ab
	w.setze("Bauch", { form = "e", g = V(1.44, 1.46, 1.18) })
	w.setze("Kragen", { form = "z", g = V(0.34, 1.12, 1.12), cf = CF(0, 0.94, 0.05) * W(0.12, 0, 0) * Fo.STEHT, ton = 0.16 })
	w.setze("Lampenring", { g = V(0.16, 0.56, 0.56), cf = CF(0, 0.44, -0.6) * Fo.VORN, farbe = MESSING })
	w.setze("Brustlicht", { g = V(0.16, 0.42, 0.42), cf = CF(0, 0.44, -0.64) * Fo.VORN })
	if w.stufe >= 2 then Fo.kranz(w, "huefte", 8, "q", V(0.5, 0.8, 0.09), CF(0, -0.9, 0), 0.6, -0.2, nil) end
	-- Schultern: liegende Trommeln, das Fell zeigt nach außen; sie beben nach jedem Blitz
	local trommeln: { { any } } = {}
	w.paar(function(s, q)
		local cf = CF(1.2 * s, 0.84, 0) * W(0, 0, -0.12 * s)
		w.setze("Panzer" .. q, { form = "z", g = V(0.62, 0.94, 0.94), cf = cf, ton = 0.12 })
		table.insert(trommeln, { w.zn("arm" .. q, "z", V(0.08, 0.86, 0.86), FELL), cf, s })
		for i = 1, w.stufe - 1 do w.n("arm" .. q, "z", V(0.12, 1.02, 1.02), cf * CF((if i == 1 then 0.27 else -0.27) * s, 0, 0), MESSING, M.Metal) end
	end)
	-- Gummistiefel mit Umschlag
	Fo.stulpe(w, "z", V(0.42, 0.48, 0.48), 0.4, 0.16, GELBTON)
	Fo.beine(w, { form = "e", g = V(0.5, 0.6, 0.5), z = 0.1 }, { form = "z", g = V(0.56, 0.52, 0.52), y = -0.04, z = 0.1, dreh = Fo.STEHT, ton = 0 }, { form = "e", g = V(0.62, 0.42, 0.66), y = 0.03, z = 0.02, ton = 0 })
	if not w.team then
		w.setze("SchieneL", { farbe = GELBTON })
		w.setze("SchieneR", { farbe = GELBTON })
		w.setze("Stiefelkappe", { farbe = GELBTON })
	end
	w.paar(function(_, q) w.setze("Stiefel" .. q, { form = "e", g = V(0.6, 0.4, 1.02), farbe = GELBTON }) end)
	-- Die Wolke: liegt als breiter Deckel über dem Kopf (mit Hut: hinter dem Nacken) und steckt auf dem Blitzableiter
	local mitte = if w.hut then CF(0, 1.66, 1.2) else CF(0, 2.72, 0.05)
	local k = if w.hut then 0.6 else 1
	local ballen: { { any } } = {}
	for i, e in { { V(2.3, 0.72, 1.4), V(0, 0, 0) }, { V(1.24, 0.66, 1.1), V(-0.82, -0.1, -0.12) }, { V(1.3, 0.62, 1.16), V(0.8, -0.08, 0.1) }, { V(1.2, 0.56, 1.0), V(0.12, 0.16, -0.22) }, { V(0.9, 0.5, 0.9), V(-0.3, -0.16, 0.42) } } do
		if i > (if w.stufe < 3 then 3 else 5) then break end
		local z = w.zn("brust", "o", (e[1] :: Vector3) * k, if i == 1 or i == 5 then TIEF else WOLKE)
		if z then table.insert(ballen, { z, mitte * CF((e[2] :: Vector3) * k), z.teil.Color, i }) end
	end
	w.setze("Tornister", { form = "z", g = V(0.94, 0.56, 0.56), cf = CF(0, 0.32, 0.7), ton = 0.16 })
	Fo.rohr(w, "brust", V(0.36, 0.3, 0.8), if w.hut then V(0.36, 1.6, 1.1) else V(0.98, 2.6, 0.5), 0.09, C(206, 122, 66))
	-- Regen fällt schräg um die Figur
	local tropfen: { { any } } = {}
	for i = 1, (if w.stufe == 1 then 0 elseif w.stufe == 2 then 2 else 6) do
		local a = i * 2.4
		table.insert(tropfen, { w.zn("brust", "q", V(0.035, 0.36, 0.035), C(170, 200, 255), M.Neon), sin(a) * 1.05, cos(a) * 0.75, i })
	end
	local licht = w.leuchten(C(170, 190, 255))
	local schein: any = { Brightness = 0 } -- Werk.blitze stellt hier hoch, solange ein Blitz steht: daran hängen Wetterleuchten und Trommeln
	local ab, bis = if w.hut then V(-0.3, 1.2, 1.1) else V(-0.95, 2.0, 0), if w.hut then V(-1.1, 0.7, 0.3) else V(-1.24, 0.74, 0)
	local strecken = {}
	if w.stufe >= 2 then table.insert(strecken, { "Bauch", ab, bis }) end
	if w.stufe >= 3 then table.insert(strecken, { "Bauch", ab * V(-1, 1, 1), bis * V(-1, 1, 1) }) end
	Werk.blitze(w, strecken, BLITZ, schein)
	local letzter = -9
	w.immer(function(t)
		local an = schein.Brightness > 1
		if an or letzter > t then letzter = t end
		local rest = max(0, 1 - (t - letzter) * 1.6)
		for _, e in ballen do
			w.stell(e[1], (e[2] :: CFrame) * CF(sin(t * 0.7 + e[4]) * 0.05, sin(t * 0.9 + e[4] * 2) * 0.03, 0))
			e[1].teil.Color = (e[3] :: Color3):Lerp(BLITZ, if an then 0.75 else rest * 0.35)
		end
		for _, e in trommeln do w.stell(e[1], (e[2] :: CFrame) * CF((0.36 + sin(t * 46) * 0.03 * rest) * e[3], 0, 0)) end
		for _, e in tropfen do
			local f = (t * 1.5 + Werk.zuf(e[4])) % 1
			w.stell(e[1], CF(e[2] - f * 0.25, 2.3 - f * 4.3, e[3]) * W(0, 0, -0.06))
		end
		if licht then licht.Brightness = if an then 2.6 else 0.6 end
	end)
	if w.stufe < 3 then return end
	for i = 0, 1 do w.n("brust", "z", V(0.06, 0.13, 0.13), CF(0, 0.08 - 0.2 * i, -0.53 + 0.11 * i) * Fo.VORN, GELBTON) end -- Knöpfe
	for _, x in { -0.36, 0.36 } do w.n("brust", "z", V(0.14, 0.64, 0.64), CF(x, 0.32, 0.7), MESSING, M.Metal) end -- Bänder der Rückentrommel
end
BAU["Galaxie"] = function(w: Bauer)
	local KERN, INNEN, AUSSEN = if w.team then w.ton(0.85) else C(255, 240, 206), if w.team then w.ton(0.5) else C(236, 130, 255), if w.team then w.ton(0.1) else C(86, 110, 255)
	local STAHL, GOLD2 = C(140, 148, 176), C(238, 190, 96)
	w.weg({ "BrustL", "BrustR", "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Stirn", "Kinn", "Ohr", "Finger", "Schurz" })
	-- Kopf: Raumfahrerhelm – Glaskugel, vorn ein großes dunkles Visier mit goldenem Rand
	Fo.kopf(w, "e", V(1.1, 1.1, 1.0), -0.1)
	if not w.hut then
		w.n("kopf", "k", V(1.62, 1.62, 1.62), CF(0, 1.48, 0.08), if w.team then w.ton(0.45) else C(150, 168, 255), M.Glass, 0.5)
		Fo.visier(w, "e", V(1.22, 0.78, 0.7), CF(0, 1.46, -0.46))
		Fo.augen(w, "e", V(0.24, 0.32, 0.1), 0.26, 1.47, -0.78)
	end
	w.setze("Kragen", { form = "z", g = V(0.26, 1.34, 1.34), cf = CF(0, 0.88, 0.02) * Fo.STEHT, ton = 0.3 })
	-- Anzug mit Kasten vor der Brust
	w.setze("Bauch", { form = "e", g = V(1.5, 1.44, 1.2) })
	w.setze("Lampenring", { g = V(0.16, 0.6, 0.6), cf = CF(0, 0.44, -0.58) * Fo.VORN, farbe = STAHL })
	w.setze("Brustlicht", { g = V(0.16, 0.42, 0.42), cf = CF(0, 0.44, -0.62) * Fo.VORN })
	w.setze("Tornister", { form = "q", g = V(1.0, 1.0, 0.66), cf = CF(0, 0.5, 0.8), farbe = STAHL })
	-- Schultern: zwei verschiedene Planeten, der rechte mit Ring
	w.setze("PanzerL", { form = "k", g = V(1.08, 1.08, 1.08), cf = CF(-1.24, 0.96, 0), farbe = C(226, 142, 84), ton = if w.team then 0 else nil })
	w.setze("PanzerR", { form = "k", g = V(0.84, 0.84, 0.84), cf = CF(1.18, 0.92, 0), farbe = C(70, 150, 236), ton = if w.team then 0 else nil })
	local ring = w.zn("armR", "z", V(0.04, 1.62, 1.62), if w.team then w.ton(0.6) else C(236, 214, 170))
	local ringInnen = if w.stufe >= 2 then w.zn("armR", "z", V(0.055, 1.16, 1.16), w.ton(-0.3)) else nil
	-- Rücken: Spiralscheibe mit zwei Armen
	local mitte = CF(0, 0.86, 1.34) * W(0.2, 0.12, -0.3)
	local spirale: { { any } } = {}
	local n = if w.stufe == 1 then 3 elseif w.stufe == 2 then 5 else 7
	w.n("brust", "e", V(3.5, 3.5, 0.07), mitte, if w.team then w.ton(-0.15) else C(96, 60, 190), M.Neon, 0.5)
	w.n("brust", "e", V(0.86, 0.86, 0.52), mitte, KERN, M.Neon)
	for i = 1, n do
		for j = 0, 1 do
			local f = i / n
			local a, r = j * PI + f * 3.3, 0.3 + f * 1.5
			table.insert(spirale, { w.zn("brust", "e", V((if n == 3 then 1.6 elseif n == 5 then 1.12 else 0.86) * (0.62 + 0.4 * f), 0.44 - 0.16 * f, 0.18), INNEN:Lerp(AUSSEN, f), M.Neon), W(0, 0, a) * CF(r, 0, 0) * W(0, 0, PI / 2 - 0.42) })
		end
	end
	w.immer(function(t)
		local dreh = mitte * W(0, 0, t * 0.7)
		for _, e in spirale do w.stell(e[1], dreh * e[2]) end
		local kipp = CF(1.18, 0.92, 0) * W(0.3 + sin(t * 0.9) * 0.16, 0, -0.32 + cos(t * 0.7) * 0.14) * Fo.STEHT
		w.stell(ring, kipp)
		w.stell(ringInnen, kipp)
	end)
	Fo.stulpe(w, "z", V(0.46, 0.5, 0.5), 0.4, 0.14, STAHL)
	-- Beine: dicke Raumstiefel mit Ringfalten
	Fo.beine(w, { form = "e", g = V(0.6, 0.76, 0.6), z = 0.1, ton = 0.06 }, { form = "z", g = V(0.62, 0.6, 0.6), y = -0.02, z = 0.1, dreh = Fo.STEHT, ton = 0.06 }, { form = "e", g = V(0.72, 0.44, 0.72), y = 0.02, z = 0.02, ton = 0.2 })
	w.paar(function(_, q) w.setze("Stiefel" .. q, { form = "e", g = V(0.7, 0.42, 1.08) }) end)
	w.teilchen("funke", C(200, 150, 255), C(90, 120, 255), 6)
	w.schweif(LILA, BLAU)
	if w.stufe < 2 then return end
	w.paar(function(s, q) w.n("schiene" .. q, "z", V(0.1, 0.7, 0.7), CF(0.37 * s, -1.46, 0) * Fo.STEHT, STAHL, M.Metal) end)
	w.n("armL", "z", V(0.14, 1.07, 1.07), CF(-1.24, 0.96, 0) * W(0.2, 0, 0.3) * CF(0, 0.1, 0) * Fo.STEHT, if w.team then w.ton(-0.35) else C(176, 88, 52))
	w.n("brust", "q", V(0.78, 0.3, 0.26), CF(0, 0.02, -0.5) * W(-0.14, 0, 0), STAHL, M.Metal)
	if not w.hut then w.n("kopf", "e", V(1.38, 0.94, 0.62), CF(0, 1.46, -0.4), GOLD2, M.Foil, nil, 0.2) end
	if w.stufe < 3 then return end
	w.n("armL", "z", V(0.1, 0.98, 0.98), CF(-1.24, 0.96, 0) * W(0.2, 0, 0.3) * CF(0, -0.24, 0) * Fo.STEHT, if w.team then w.ton(-0.2) else C(255, 206, 150))
	for i = -1, 1 do w.n("brust", "z", V(0.08, 0.12, 0.12), CF(0.22 * i, 0.02, -0.64) * W(-0.14, 0, 0) * Fo.VORN, Werk.wert({ GOLD2, INNEN, KERN }, i + 2), M.Neon) end
	local punkte = {}
	w.paar(function(s, q)
		Fo.rohr(w, "brust", V(0.34 * s, 0.0, -0.52), V(0.62 * s, 0.7, -0.3), 0.12, STAHL)
		w.n("schiene" .. q, "z", V(0.1, 0.7, 0.7), CF(0.37 * s, -1.68, 0) * Fo.STEHT, STAHL, M.Metal)
		-- Punktnebel auf Anzug und Beinen
		for i, e in { { "brust", V(0.52, 0.62, -0.42) }, { "brust", V(0.36, 0.84, -0.42) }, { "schenkel" .. q, V(0.5, -0.92, -0.27) }, { "schenkel" .. q, V(0.36, -1.14, -0.28) } } do
			local o = e[2] :: Vector3
			table.insert(punkte, w.n(e[1] :: string, "k", V(1, 1, 1) * (if i % 2 == 0 then 0.07 else 0.11), CF(o.X * s, o.Y, o.Z), KERN, M.Neon))
		end
	end)
	Werk.pulsen(w, punkte, KERN, AUSSEN, 2.6, 1.9)
end
BAU["Sternbild"] = function(w: Bauer)
	local MESSING, HELL, LINIE = C(226, 176, 84), C(255, 250, 230), if w.team then w.ton(0.4) else C(128, 158, 240)
	local PAPIER, TIEF = C(240, 224, 184), C(16, 20, 44)
	w.weg({ "BrustL", "BrustR", "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Stirn", "Ohr", "Finger", "Schurz" })
	-- Kopf: Sternwarte – Kuppel auf einem Messingkranz, oben der offene Spalt
	Fo.kopf(w, "e", V(1.3, 1.24, 1.3), 0.1, { "Ohrfinne", "Ohrlicht" })
	if not w.hut then w.setze("Helmkamm", { form = "z", g = V(0.3, 1.3, 1.3), cf = CF(0, 1.38, 0), farbe = TIEF, ton = if w.team then -0.4 else nil }) end
	Fo.visier(w, "q", V(0.98, 0.32, 0.4), CF(0, 1.4, -0.48))
	Fo.augen(w, "z", V(0.1, 0.24, 0.24), 0.25, 1.4, -0.7)
	w.setze("Kinn", { form = "z", g = V(0.2, 1.24, 1.24), cf = CF(0, 1.08, 0) * Fo.STEHT, ton = -0.25 })
	-- Rumpf: Globus mit Punkten und feinen Linien
	w.setze("Bauch", { form = "e", g = V(1.5, 1.5, 1.26) })
	w.setze("Kragen", { form = "z", g = V(0.12, 0.98, 0.98), cf = CF(0, 0.98, 0) * Fo.STEHT, ton = 0.3 })
	w.setze("Lampenring", { g = V(0.14, 0.54, 0.54), cf = CF(0, 0.44, -0.62) * Fo.VORN, farbe = MESSING })
	w.setze("Brustlicht", { g = V(0.14, 0.4, 0.4), cf = CF(0, 0.44, -0.66) * Fo.VORN })
	-- Links das Fernrohr, rechts der Bogen des Winkelmessers
	local rohr = CF(-1.24, 1.04, 0) * W(0.42, 0.24, 0)
	w.setze("PanzerL", { form = "e", g = V(0.72, 0.62, 0.86), cf = CF(-1.06, 0.74, 0), ton = 0 })
	w.setze("PanzerR", { form = "e", g = V(0.72, 0.62, 0.86), cf = CF(1.06, 0.74, 0), ton = 0 })
	w.l("armL", "z", V(1.1, 0.42, 0.42), rohr * CF(0, 0, 0.1) * Fo.VORN, 0.2)
	w.n("armL", "z", V(0.7, 0.54, 0.54), rohr * CF(0, 0, -0.68) * Fo.VORN, MESSING, M.Metal)
	-- Zwei Messingringe, verschieden geneigt, drehen sich gegeneinander
	local ringe: { { any } } = { {}, {} }
	local RAD = { 1.72, 1.58 }
	local n = if w.stufe == 1 then 8 elseif w.stufe == 2 then 8 else 10
	for k = 1, if w.stufe == 1 then 1 else 2 do
		for i = 1, n do
			local r = RAD[k]
			table.insert(ringe[k], { w.zn("brust", "q", V(2 * r * math.tan(PI / n) * 1.03, 0.09, 0.08 + 0.03 * (i % 2)), if i % 2 == 0 then MESSING else C(196, 144, 60), M.Metal), W(0, 0, i * 2 * PI / n) * CF(0, r, 0) })
		end
	end
	local mitte = CF(0, 1.02, 0.12)
	-- Halter am Rücken: trägt den ersten Ring, der zweite kreuzt ihn
	local von, bis = V(0, if w.hut then 0.7 else -0.24, 0.3), if w.hut then V(0, 2.14, 1.46) else V(0, -0.54, 0.96)
	w.setze("Tornister", { form = "z", g = V((bis - von).Magnitude, 0.15, 0.15), cf = CFrame.lookAt((von + bis) / 2, bis) * Fo.VORN, farbe = MESSING })
	local kugeln = {}
	if w.stufe >= 3 then for k = 1, 2 do kugeln[k] = w.zn("brust", "k", V(0.22, 0.22, 0.22), if k == 1 then HELL else MESSING, if k == 1 then M.Neon else M.Metal) end end
	w.immer(function(t)
		for k = 1, 2 do
			local lage = if w.hut then mitte * W(0.86 + sin(t * 0.5 + k) * 0.05, 0, 0) * W(0, if k == 1 then 0.12 else -0.3, 0) -- mit Hut kippen die Ringe hinter den Kopf
				elseif k == 1 then mitte * W(-0.44 + sin(t * 0.5) * 0.06, 0.12, 0) else mitte * W(0.5, 0.8 + sin(t * 0.4) * 0.14, 0)
			local dreh = lage * W(0, 0, t * (if k == 1 then 0.25 else -0.3))
			for _, e in ringe[k] do w.stell(e[1], dreh * e[2]) end
			if kugeln[k] then w.stell(kugeln[k], lage * W(0, 0, t * (if k == 1 then -0.8 else 0.6)) * CF(0, RAD[k], 0)) end
		end
	end)
	Fo.stulpe(w, "z", V(0.4, 0.46, 0.46), 0.4, 0.1)
	-- Beine: Stativ – dünn, unten gespreizt
	Fo.beine(w, { form = "z", g = V(0.42, 0.44, 0.44), z = 0.1, dreh = Fo.STEHT, ton = 0.06 }, { form = "z", g = V(0.4, 0.42, 0.42), y = 0.08, z = 0.1, dreh = Fo.STEHT, ton = 0.2 }, { form = "e", g = V(0.5, 0.28, 0.5) })
	w.teilchen("funke", C(210, 225, 255), nil, 5)
	if w.stufe < 2 then return end
	w.n("armR", "z", V(0.08, 1.16, 1.16), CF(1.3, 0.92, 0) * W(0, 0, -0.2), MESSING, M.Metal)
	w.n("brust", "z", V(1.5, 0.34, 0.34), CF(0, 0.52, 0.72) * W(0, 0, 0.5), PAPIER, M.SmoothPlastic) -- Kartenrolle
	if w.stufe == 2 then
		local p = {}
		for i, e in { V(-0.46, 0.72, -0.44), V(0.44, 0.78, -0.42) } do table.insert(p, w.n("brust", "k", V(0.13, 0.13, 0.13), CF(e), HELL, M.Neon)) end
		Werk.pulsen(w, p, LINIE, HELL, 3, 1.4)
		return
	end
	w.l("armR", "z", V(0.1, 0.9, 0.9), CF(1.3, 0.92, 0) * W(0, 0, -0.2), -0.1)
	for _, x in { -0.62, 0.62 } do w.n("brust", "z", V(0.12, 0.42, 0.42), CF(0, 0.52, 0.72) * W(0, 0, 0.5) * CF(x, 0, 0), MESSING, M.Metal) end
	w.paar(function(s, q) w.n("schiene" .. q, "c", V(0.16, 0.86, 0.16), CF(0.66 * s, -1.82, 0.04) * W(0, 0, 0.36 * s), MESSING, M.Metal) end)
	-- Punkt-Linien-Bild: Punkte auf dem Rumpf, dazwischen feine Linien; einer nach dem anderen leuchtet auf
	local PUNKTE = { V(-0.52, 0.86, -0.36), V(-0.6, 0.42, -0.4), V(-0.3, 0.02, -0.52), V(0.28, -0.02, -0.52), V(0.56, 0.3, -0.42), V(0.46, 0.82, -0.4) }
	local punkte = {}
	for i, p in PUNKTE do
		table.insert(punkte, w.n("brust", "k", V(1, 1, 1) * (if i % 2 == 0 then 0.12 else 0.16), CF(p), HELL, M.Neon))
		if i < #PUNKTE then Fo.rohr(w, "brust", p, PUNKTE[i + 1], 0.035, LINIE, M.Neon) end
	end
	Werk.lauf(w, punkte, LINIE, WEISS, 2.4)
end
BAU["Schwarzes Loch"] = function(w: Bauer)
	local HEISS, WARM, VIO = if w.team then w.ton(0.8) else C(255, 236, 190), if w.team then w.ton(0.25) else C(255, 150, 60), if w.team then w.ton(-0.1) else C(130, 50, 230)
	local LOCH = C(4, 2, 8)
	w.weg({ "BrustL", "BrustR", "Brustplatte", "Ader", "Rippe", "Tornister", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Stirn", "Kinn", "Ohr", "Finger", "Schurz", "Kragen", "Balg", "PanzerL", "PanzerR" })
	-- Kopf: das Loch – eine schwarze Kugel, dahinter steht senkrecht ihr heller Lichtsaum
	Fo.kopf(w, "e", V(1.02, 1.02, 1.02), -0.9)
	if not w.hut then
		w.setze("Kuppel", { farbe = LOCH, mat = M.SmoothPlastic })
		w.weg({ "Hals" })
		w.n("kopf", "z", V(0.06, 1.46, 1.46), CF(0, 1.42, 0.14) * Fo.VORN, WARM, M.Neon)
		w.n("kopf", "z", V(0.09, 1.28, 1.28), CF(0, 1.42, 0.14) * Fo.VORN, HEISS, M.Neon)
		w.n("kopf", "z", V(0.12, 1.12, 1.12), CF(0, 1.42, 0.14) * Fo.VORN, LOCH, M.SmoothPlastic)
	end
	Fo.visier(w, "e", V(0.9, 0.4, 0.5), CF(0, 1.42, -0.3), LOCH)
	Fo.augen(w, "e", V(0.34, if w.hut then 0.22 else 0.14, 0.1), 0.23, 1.44, -0.56, 0.2)
	-- Scheibe: liegt flach um Schultern und Hals, außen violett, innen weißglühend
	local eben = CF(0, 0.9, 0) * W(0.07, 0, 0.09)
	w.n("brust", "e", V(4.5, 0.09, 3.3), eben, VIO, M.Neon)
	w.n("brust", "e", V(3.5, 0.15, 2.6), eben, WARM, M.Neon)
	if w.stufe >= 2 then w.n("brust", "e", V(2.5, 0.2, 1.9), eben, HEISS, M.Neon) end
	-- Rumpf: nach unten eingeschnürt, als würde er eingesogen
	w.setze("Bauch", { form = "e", g = V(1.16, 1.2, 1.0) })
	w.l("brust", "c", V(1.5, 2.0, 1.36), CF(0, -0.16, 0) * W(PI, 0, 0), 0.1)
	w.setze("Taille", { g = V(0.72, 0.36, 0.36), farbe = LOCH })
	w.setze("Lampenring", { g = V(0.2, 0.56, 0.56), cf = CF(0, 0.42, -0.5) * Fo.VORN, farbe = LOCH })
	w.setze("Brustlicht", { g = V(0.2, 0.42, 0.42), cf = CF(0, 0.42, -0.55) * Fo.VORN })
	-- Arme und Beine: Splitter, die alle zur Mitte zeigen
	w.paar(function(s, q)
		w.setze("Armschiene" .. q, { form = "c", g = V(0.56, 0.96, 0.52), cf = Fo.unterarm(s, 0.36) * W(PI / 2, 0, 0), ton = 0.14 })
		w.setze("Schenkel" .. q, { form = "c", g = V(0.56, 1.0, 0.52), cf = CF(0.46 * s, -0.96, 0) * W(0, 0, 0.3 * s), ton = 0.14 })
		w.setze("Schiene" .. q, { form = "c", g = V(0.62, 1.0, 0.6), cf = CF(0.42 * s, -1.68, 0) * W(0, 0, 0.14 * s), ton = 0.06 })
	end)
	w.setze("Stiefelkappe", function(s) return { form = "w", g = V(0.56, 0.3, 0.56), cf = CF(0.4 * s, -2.06, -0.42), ton = 0.14 } end)
	-- Trümmer stürzen auf enger werdenden Bahnen hinein, helle Schlieren jagen über die Scheibe
	local truemmer: { { any } } = {}
	for i = 1, (if w.stufe == 1 then 2 elseif w.stufe == 2 then 5 else 9) do
		table.insert(truemmer, { w.zn("brust", if i % 2 == 0 then "q" else "f", V(1, 0.8, 0.9) * (0.16 + 0.12 * Werk.zuf(i)), if i % 3 == 0 then VIO else w.ton(0.24), if i % 3 == 0 then M.Neon else w.stoff), i })
	end
	local schlieren: { any } = {}
	for i = 1, (if w.stufe == 1 then 0 elseif w.stufe == 2 then 6 else 10) do table.insert(schlieren, w.zn("brust", "e", V(0.86, 0.13, 0.16), if i % 2 == 0 then HEISS else WARM, M.Neon)) end
	w.immer(function(t)
		for i, z in schlieren do
			local a = t * (if i % 2 == 0 then 1.5 else 2.1) + i * 2 * PI / #schlieren
			local r = if i % 2 == 0 then 0.86 else 0.68
			w.stell(z, eben * CF(sin(a) * 2.25 * r, 0, -cos(a) * 1.65 * r) * W(0, math.atan2(-1.65 * sin(a), 2.25 * cos(a)), 0))
		end
		for _, e in truemmer do
			local i = e[2] :: number
			local k = (t * 0.13 + i / #truemmer) % 1 -- 0 = weit außen, 1 = am Rand des Lochs
			local r = 1.02 - k * 0.6
			local a = i * 2.4 + k * k * 9
			w.stell(e[1], eben * CF(sin(a) * 2.15 * r, 0.1 + 0.34 * (1 - k) * sin(i * 1.7), -cos(a) * 1.5 * r) * W(t + i, t * 1.3, 0))
		end
	end)
	w.teilchen("funke", C(190, 100, 255), C(255, 150, 60), 9)
	w.leuchten(LILA)
	w.schweif(LILA, C(20, 0, 50))
	if w.stufe < 2 then return end
	local wirbel = {}
	for i = 0, 2 do -- Sogringe um den Trichter
		local y = 0.1 - i * 0.24
		local d = 1.44 * (y + 1.16) / 2 + 0.14
		table.insert(wirbel, w.n("brust", "z", V(0.05, d, d), CF(0, y, 0) * W(0.12 * (i % 2 * 2 - 1), 0, 0.1) * Fo.STEHT, VIO, M.Neon))
	end
	Werk.pulsen(w, wirbel, VIO, WARM, 4, 1.2)
	if w.stufe < 3 then return end
	w.paar(function(s, q)
		w.l("arm" .. q, "c", V(0.34, 0.8, 0.3), CF(1.24 * s, 0.42, 0.08) * W(0, 0, 0.5 * s), 0.2) -- Schulterscherben
		w.l("arm" .. q, "c", V(0.28, 0.6, 0.26), CF(1.2 * s, 0.3, -0.22) * W(0.3, 0, 0.3 * s), -0.2)
		w.n("fuss" .. q, "q", V(0.6, 0.06, 0.1), CF(0.4 * s, -2.1, -0.66), VIO, M.Neon)
		w.l("schenkel" .. q, "c", V(0.26, 0.6, 0.24), CF(0.66 * s, -1.1, 0.12) * W(0, 0, 0.5 * s), 0.3)
	end)
end
BAU["Zwielicht"] = function(w: Bauer)
	-- Links die Nacht, rechts der Tag: dunkel mit Dornen und Fledermausflügel, hell und rund mit Federflügel. Dazwischen leuchtet die Naht
	local TAG, TAG2, GOLD2 = if w.team then w.ton(0.66) else C(236, 226, 255), if w.team then w.ton(0.48) else C(196, 178, 240), C(255, 200, 120)
	local NACHT2, NAHT, ABEND = if w.team then w.ton(-0.4) else C(58, 38, 112), if w.team then w.ton(0.85) else C(255, 176, 120), if w.team then w.ton(0.2) else C(172, 96, 255)
	w.weg({ "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Stirn", "Kinn", "Ohr", "Finger", "Schurz" })
	-- Kopf: rechts eine helle Maskenhälfte, links ein gebogenes Horn
	Fo.kopf(w, "e", V(1.2, 1.26, 1.22), 0.06)
	Fo.visier(w, "e", V(1.0, 0.44, 0.5), CF(0, 1.44, -0.4))
	Fo.augen(w, "e", V(0.32, 0.18, 0.1), 0.25, 1.45, -0.64, 0.3)
	if not w.team then w.setze("AugeR", { farbe = C(255, 206, 130) }) end
	if not w.hut then
		w.n("kopf", "e", V(0.66, 1.34, 1.3), CF(0.31, 1.4, 0.02), TAG)
		w.l("kopf", "e", V(0.38, 0.84, 0.38), CF(-0.5, 1.84, 0.02) * W(0, 0, 0.85), 0.14)
		w.l("kopf", "c", V(0.34, 0.86, 0.34), CF(-0.68, 2.38, 0.02) * W(0, 0, -0.12), 0.3)
	end
	-- Rumpf: zwei Hälften
	w.setze("Bauch", { form = "e", g = V(1.44, 1.42, 1.14), ton = 0.04 })
	w.n("brust", "e", V(0.78, 1.46, 1.2), CF(0.36, 0.42, 0), TAG)
	w.setze("BrustL", { form = "w", g = V(0.56, 0.22, 0.74), cf = CF(-0.36, 0.6, -0.5) * W(PI / 2 + 0.12, 0, 0) * W(0, 0, -0.2), ton = 0.14 })
	w.setze("BrustR", { form = "e", g = V(0.62, 0.66, 0.3), cf = CF(0.38, 0.66, -0.46) * W(0.14, -0.4, 0), farbe = TAG2, mat = M.SmoothPlastic })
	w.setze("Lampenring", { g = V(0.16, 0.6, 0.6), cf = CF(0, 0.42, -0.64) * Fo.VORN, farbe = GOLD2 })
	w.setze("Brustlicht", { g = V(0.16, 0.42, 0.42), cf = CF(0, 0.42, -0.69) * Fo.VORN })
	w.setze("Tornister", { form = "e", g = V(0.96, 1.1, 0.76), cf = CF(0, 0.6, 0.6) })
	-- Schultern: links Dornen, rechts eine runde Kachel
	w.setze("PanzerL", { form = "w", g = V(0.8, 0.5, 0.9), cf = CF(-1.1, 0.82, 0) * W(0, PI / 2, 0) * W(0.24, 0, 0), ton = 0.14 })
	w.setze("PanzerR", { form = "e", g = V(0.86, 0.84, 1.0), cf = CF(1.08, 0.82, 0) * W(0, 0, -0.2), farbe = TAG, mat = M.SmoothPlastic })
	-- Arme und Beine: links kantig mit Krallen, rechts rund mit Schuh
	w.setze("ArmschieneL", { form = "w", g = V(0.46, 0.44, 0.7), cf = Fo.unterarm(-1, 0.36), ton = 0.14 })
	w.setze("ArmschieneR", { form = "e", g = V(0.5, 0.48, 0.74), cf = Fo.unterarm(1, 0.4), farbe = TAG, mat = M.SmoothPlastic })
	w.setze("SchenkelL", { form = "q", g = V(0.46, 0.52, 0.46), cf = CF(-0.4, -1.02, 0), ton = 0.06 })
	w.setze("SchenkelR", { form = "e", g = V(0.58, 0.78, 0.6), cf = CF(0.4, -1.02, 0), farbe = TAG2, mat = M.SmoothPlastic })
	w.setze("SchieneL", { form = "w", g = V(0.46, 0.56, 0.7), cf = CF(-0.38, -1.62, 0.02) * W(PI / 2, 0, 0) * W(0, 0, PI), ton = 0.14 })
	w.setze("SchieneR", { form = "e", g = V(0.52, 0.84, 0.52), cf = CF(0.38, -1.62, 0), farbe = TAG, mat = M.SmoothPlastic })
	w.setze("Stiefelkappe", function(s) return if s < 0 then { form = "w", g = V(0.56, 0.32, 0.5), cf = CF(-0.38, -2.05, -0.42), ton = 0.14 } else { form = "e", g = V(0.6, 0.4, 0.66), cf = CF(0.38, -2.05, -0.34), farbe = TAG, mat = M.SmoothPlastic } end)
	-- Flügel: links Haut zwischen drei Fingern mit Zacken, rechts lange runde Federn
	local links: { { any } } = {}
	local rechts: { { any } } = {}
	local fuss = CF(-0.16, 0.72, 0.84) * W(0, 0.42, 0)
	local function haut(form: string, g: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material?) table.insert(links, { w.zn("brust", form, g, farbe, mat or w.stoff), cf }) end
	-- in der Flügelebene: −x nach außen, +y nach oben
	haut("q", V(1.5, 0.13, 0.13), CF(-0.54, 0.44, 0) * W(0, 0, -0.66), NACHT2)
	for i, e in { { 0.62, 2.3 }, { 0.0, 2.05 }, { -0.66, 1.7 } } do -- Finger: Winkel (0 = waagrecht nach außen), Länge
		local a, lang = e[1], e[2]
		if i <= (if w.stufe == 1 then 2 else 3) then haut("c", V(0.92, lang, 0.07), CF(-0.34, 0.2, 0.02 * i) * W(0, 0, PI / 2 - a) * CF(0, lang * 0.5 - 0.1, 0), if w.team then w.ton(if i == 2 then -0.15 else -0.35) elseif i == 2 then C(78, 54, 146) else C(50, 34, 100)) end
	end
	if w.stufe >= 3 then -- Fingerknochen auf der Flughaut
		for i, e in { { 0.62, 2.0 }, { 0.0, 1.76 }, { -0.66, 1.42 } } do haut("c", V(0.13, e[2], 0.13), CF(-0.34, 0.2, 0.02 * i) * W(0, 0, PI / 2 - e[1]) * CF(0, e[2] * 0.5 - 0.05, 0), ABEND, M.Neon) end
	end
	local federn = if w.stufe == 1 then 2 elseif w.stufe == 2 then 4 else 6
	for i = 1, federn do
		local f = (i - 1) / (federn - 1)
		local a, lang = 1.0 - f * 1.5, 2.3 - f * 0.75
		table.insert(rechts, { w.zn("brust", "e", V(lang, if federn == 2 then 0.7 elseif federn == 4 then 0.52 else 0.44, 0.1), if i % 2 == 0 then TAG2 else TAG), CF(0.04, 0.1 - f * 0.16, 0.035 * i - 0.06) * W(0, 0, a) * CF(lang * 0.5 - 0.14, 0, 0) })
	end
	w.immer(function(t, v)
		local schlag = 0.16 * sin(t * (1.7 + v * 0.1))
		local l = fuss * W(0, 0, schlag)
		for _, e in links do w.stell(e[1], l * e[2]) end
		local r = CF(0.16, 0.72, 0.84) * W(0, -0.42, 0) * W(0, 0, 0.16 * sin(t * (1.7 + v * 0.1) - 1.2))
		for _, e in rechts do w.stell(e[1], r * e[2]) end
	end)
	w.teilchen("funke", C(255, 190, 120), C(150, 130, 255), 7)
	w.schweif(C(255, 140, 80), C(80, 60, 200))
	if w.stufe < 2 then return end
	-- Die Naht: läuft vorn und hinten herab und wandert langsam hin und her
	local naht: { { any } } = {}
	table.insert(naht, { w.zn("brust", "e", V(0.09, 1.5, 1.24), NAHT, M.Neon), CF(0, 0.42, 0) })
	if not w.hut then table.insert(naht, { w.zn("kopf", "e", V(0.08, 1.38, 1.36), NAHT, M.Neon), CF(0, 1.4, 0.02) }) end
	w.immer(function(t)
		local x = sin(t * 0.8) * 0.05
		for _, e in naht do
			w.stell(e[1], (e[2] :: CFrame) + V(x, 0, 0))
			e[1].teil.Color = NAHT:Lerp(ABEND, 0.5 + 0.5 * sin(t * 0.8))
		end
	end)
	for i = 0, 1 do w.l("armL", "c", V(0.24, 0.66 - 0.12 * i, 0.24), CF(-1.12 - 0.3 * i, 1.12 - 0.14 * i, 0.1 - 0.16 * i) * W(0, 0, 0.35 + 0.5 * i), 0.42) end
	w.n("armR", "e", V(0.9, 0.12, 1.04), CF(1.1, 0.74, 0) * W(0, 0, -0.2), GOLD2, M.Foil)
	for i = -1, 1, 2 do w.l("handL", "c", V(0.14, 0.4, 0.14), CF(-1.06 + 0.14 * i, -0.1, -0.92) * W(-PI / 2 - 0.2, 0, 0), 0.4) end
	w.n("fussR", "e", V(0.63, 0.1, 0.7), CF(0.38, -2.16, -0.34), GOLD2, M.Foil)
	w.n("schieneR", "z", V(0.09, 0.56, 0.56), CF(0.38, -1.4, 0) * Fo.STEHT, GOLD2, M.Foil)
	w.n("handR", "z", V(0.09, 0.52, 0.52), Fo.unterarm(1, 0.62) * Fo.VORN, GOLD2, M.Foil)
	for i = 0, 1 do -- glühende Adern in der Nacht
		w.n("brust", "q", V(0.05, 0.5, 0.05), CF(-0.62 + 0.1 * i, 0.3 - 0.24 * i, -0.4 - 0.08 * i) * W(-0.1, 0.5, 0.5), ABEND, M.Neon)
	end
	if w.stufe < 3 then return end
	for i = -1, 1 do w.l("fussL", "c", V(0.15, 0.36, 0.15), CF(-0.38 + 0.18 * i, -2.16, -0.76) * W(-PI / 2 - 0.12, 0, 0), 0.4) end
	w.n("schieneL", "q", V(0.05, 0.44, 0.06), CF(-0.42, -1.8, -0.13) * W(0.67, 0, 0) * W(0, 0, 0.3), ABEND, M.Neon)
	if not w.hut then for i = 0, 1 do w.n("kopf", "z", V(0.07, 0.34 - 0.08 * i, 0.34 - 0.08 * i), CF(-0.72 + 0.03 * i, 2.12 + 0.24 * i, 0.02) * W(0, 0, -0.12) * Fo.STEHT, ABEND, M.Neon) end end
end
BAU["Polarlicht"] = function(w: Bauer)
	local FELL, FELL2, HOLZ, LEDER = C(236, 232, 222), C(204, 200, 198), C(186, 134, 78), C(92, 62, 44)
	w.weg({ "BrustL", "BrustR", "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Stirn", "Kinn", "Ohr", "Finger", "Schurz" })
	w.setze("Tornister", { form = "z", g = V(1.3, 0.6, 0.6), cf = CF(0, 0.56, 0.74), farbe = LEDER, mat = M.Leather }) -- Fellrolle auf dem Rücken, aus ihr steigen die Schleier
	-- Kopf: Kapuze mit dickem Fellkranz, darin die Eisbrille mit schmalem Spalt
	Fo.kopf(w, "e", V(1.36, 1.36, 1.24), 0.08)
	Fo.visier(w, "e", V(0.96, 0.84, 0.4), CF(0, 1.38, -0.44))
	Fo.augen(w, "q", V(0.32, 0.1, 0.08), 0.22, 1.44, -0.72)
	w.n("kopf", "e", V(0.92, 0.36, 0.3), CF(0, 1.44, -0.56), HOLZ)
	local n = if w.stufe == 1 then 0 elseif w.stufe == 2 then 6 else 8
	for i = 1, n do -- Fellkranz ums Gesicht; unter einem Hut bleibt nur der untere Bogen
		local a = if w.hut then PI * (0.5 + (i - 0.5) / n) else i * 2 * PI / n
		local d = if n == 6 then 0.62 else 0.52 + 0.05 * (i % 2)
		w.n("kopf", "o", V(d, d * 0.92, d * 0.9), CF(sin(a) * 0.6, 1.4 + cos(a) * 0.6, -0.42), if i % 2 == 0 then FELL else FELL2)
	end
	-- Parka: rund, unten Fellsaum, Knebel vorn
	w.setze("Bauch", { form = "e", g = V(1.6, 1.62, 1.34) })
	w.setze("Kragen", { form = "e", g = V(1.3, 0.5, 1.2), cf = CF(0, 0.98, 0.04), ton = 0.14 })
	w.setze("Taille", { g = V(0.62, 1.16, 1.16), cf = CF(0, -0.32, 0) * Fo.STEHT, ton = 0.1 })
	w.setze("Lampenring", { g = V(0.16, 0.56, 0.56), cf = CF(0, 0.5, -0.66) * Fo.VORN, farbe = LEDER })
	w.setze("Brustlicht", { g = V(0.16, 0.42, 0.42), cf = CF(0, 0.5, -0.7) * Fo.VORN })
	w.n("huefte", "e", V(1.5, 0.36, 1.44), CF(0, -0.6, 0), FELL)
	-- Schultern: dicke Fellrollen; Arme und Beine weich gefüttert
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "e", g = V(0.76, 0.86, 0.9), cf = CF(1.04 * s, 0.66, 0), ton = 0.08 })
		if w.stufe >= 2 then w.n("arm" .. q, "e", V(0.86, 0.36, 1.06), CF(1.06 * s, 0.98, 0) * W(0, 0, -0.3 * s), if w.stufe >= 3 then FELL2 else FELL) end
		-- Schneeschuhe: große flache Ovale
		w.n("fuss" .. q, "e", V(0.7, 0.09, 1.86), CF(0.43 * s, -2.24, -0.08), HOLZ)
	end)
	Fo.stulpe(w, "e", V(0.52, 0.5, 0.62), 0.4, 0.08)
	Fo.beine(w, { form = "e", g = V(0.64, 0.8, 0.64), z = 0.1 }, { form = "e", g = V(0.62, 0.86, 0.62), z = 0.1, ton = 0.14 }, { form = "e", g = V(0.62, 0.44, 0.66), y = 0.03, z = 0.02, ton = 0.14 })
	-- Vier hohe Lichtschleier im Halbkreis hinter dem Körper: unten grün, oben violett; die Farbe zieht hindurch
	w.paar(function(s) w.n("brust", "q", V(1.36, 0.12, 0.12), CF(0.96 * s, 0.62, 0.86) * W(0, 0.42 * s, 0), HOLZ, M.Wood) end) -- Ausleger der Trage: daran hängen die äußeren Schleier
	local streifen: { { any } } = {}
	local je = if w.stufe == 1 then 1 elseif w.stufe == 2 then 1 else 3
	for b = 0, 3 do
		for i = 1, je do
			local a = PI + (b - 1.5) * 0.74 + (i - (je + 1) / 2) * 0.2
			local hoch = if b == 1 or b == 2 then 2.75 else 2.3
			local stufe = b % 2 * 0.2 + 0.24 * sin(b * 2.1 + i * 1.5) -- oben eine Welle statt einer geraden Kante
			local breit = if je == 1 then 0.94 else 0.36
			local ort = CF(sin(a) * 1.55, 0, 0.1 - cos(a) * 1.2) * W(0, -a, 0)
			table.insert(streifen, { w.zn("brust", "q", V(breit, hoch * 0.62, 0.05), CYAN, M.Neon, 0.35), ort, -0.6 + hoch * 0.31 + stufe, b * 1.1 + i * 0.5, 0 })
			if w.stufe >= 2 then table.insert(streifen, { w.zn("brust", "q", V(breit * 0.92, hoch * 0.52, 0.09), LILA, M.Neon, 0.5), ort, -0.6 + hoch * 0.86 + stufe, b * 1.1 + i * 0.5, 1 }) end
		end
	end
	w.immer(function(t)
		for _, e in streifen do
			local p = e[4] :: number
			local welle = sin(t * 1.5 - p)
			w.stell(e[1], (e[2] :: CFrame) * CF(0, 0.6 + sin(t * 1.1 + p) * 0.12, welle * 0.1) * W(welle * 0.07, 0, cos(t * 1.5 - p) * 0.05) * CF(0, (e[3] :: number) - 0.6, 0)) -- untere und obere Hälfte schwingen um denselben Punkt
			local z = e[1] :: any
			if z then
				local f = 0.5 + 0.5 * sin(t * 0.8 - p)
				z.teil.Color = if w.team then w.ton((e[5] :: number) * 0.25 + 0.4 * f) else Color3.fromHSV(0.4 + (e[5] :: number) * 0.26 + 0.1 * f, 0.72, 1)
			end
		end
	end)
	w.teilchen("funke", C(130, 255, 210), C(150, 110, 255), 6)
	w.leuchten(C(80, 255, 190))
	if w.stufe < 3 then return end
	for i = 0, 1 do w.n("brust", "z", V(0.4, 0.1, 0.1), CF(0.02, 0.18 - 0.22 * i, -0.66 + 0.06 * i), HOLZ, M.Wood) end -- Knebel
	w.paar(function(s, q)
		w.n("schiene" .. q, "e", V(0.74, 0.26, 0.74), CF(0.37 * s, -1.4, 0), FELL)
		w.n("hand" .. q, "e", V(0.6, 0.58, 0.24), Fo.unterarm(s, 0.66), FELL)
	end)
end
BAU["Lavalampe"] = function(w: Bauer)
	if w.hut then w.tief = 0.2 end
	local WACHS, WACHS2, WACHS3 = w.frei(C(255, 120, 40), 0.3), w.frei(C(255, 74, 140), 0.1), w.frei(C(255, 200, 70), 0.65)
	local GLAS, CHROM, KABEL = if w.team then w.ton(0.5) else C(196, 130, 255), C(206, 210, 222), C(30, 28, 38)
	if w.hut then w.weg({ "Helmkamm" }) end -- der Kamm des Grundroboters läge sonst über dem Gesicht
	w.weg({ "BrustL", "BrustR", "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Stirn", "Finger", "Schurz", "Balg" })
	local blasen: { { any } } = {}
	-- Blase: steigt von unten nach oben und sinkt wieder; unten und oben verschwindet sie in der Fassung
	local function blase(glied: string, form: string, d: number, ort: CFrame, unten: number, oben: number, farbe: Color3, tempo: number, ab: number)
		table.insert(blasen, { w.zn(glied, form, V(d, d * (if form == "e" then 1.35 else 1), d), farbe, M.Neon), ort, unten, oben, tempo, ab })
	end
	-- Kopf: hoher Glaskegel mit Kappe; die Augen sitzen auf dem Metallring darunter
	if not w.hut then
		Fo.kopf(w, "e", V(1.02, 0.7, 1.02), 0, { "Ohrfinne", "Ohrlicht", "Ohr", "Helmkamm" })
		w.setze("Kuppel", { mat = M.Neon, farbe = WACHS2 })
		w.n("kopf", "c", V(1.4, 2.0, 1.4), CF(0, 2.1, 0), GLAS, M.Glass, 0.54)
		w.l("kopf", "e", V(0.6, 0.98, 0.6), CF(0, 2.66, 0), 0.24)
		blase("kopf", "e", 0.46, CF(0.04, 0, -0.03), 1.5, 2.12, WACHS, 0.5, 0)
		if w.stufe >= 2 then blase("kopf", "k", 0.3, CF(-0.1, 0, 0.08), 1.5, 2.2, WACHS3, 0.72, 2.2) end
		if w.stufe >= 3 then blase("kopf", "k", 0.24, CF(0.2, 0, 0.12), 1.4, 1.95, WACHS2, 0.6, 4) end
		w.setze("Kinn", { form = "z", g = V(0.36, 1.46, 1.46), cf = CF(0, 1.08, 0) * Fo.STEHT, ton = 0.2 })
		Fo.visier(w, "z", V(0.26, 1.5, 1.5), CF(0, 1.09, 0) * Fo.STEHT)
		Fo.augen(w, "e", V(0.24, 0.2, 0.1), 0.25, 1.09, -0.72)
	else
		w.setze("Kinn", { ton = 0.2 })
	end
	-- Rumpf: Glasbauch mit aufsteigendem Wachs in einer Fassung
	w.setze("Bauch", { form = "e", g = V(1.02, 1.1, 0.8), ton = -0.2 })
	w.n("brust", "e", V(1.56, 1.42, 1.3), CF(0, 0.4, 0), GLAS, M.Glass, 0.54)
	w.setze("Kragen", { form = "z", g = V(0.22, 1.12, 1.12), cf = CF(0, 0.92, 0) * Fo.STEHT, ton = 0.2 })
	w.setze("Taille", { g = V(0.42, 1.14, 1.14), cf = CF(0, -0.32, 0) * Fo.STEHT, ton = 0.2 })
	w.setze("Lampenring", { g = V(0.16, 0.56, 0.56), cf = CF(0, 0.42, -0.64) * Fo.VORN, farbe = CHROM })
	w.setze("Brustlicht", { g = V(0.16, 0.42, 0.42), cf = CF(0, 0.42, -0.68) * Fo.VORN })
	w.setze("Tornister", { form = "q", g = V(0.46, 0.7, 0.2), cf = CF(0, 0.4, 0.66), farbe = CHROM })
	-- Schultern: kleine Glaskugeln mit einer Blase auf Metallfassung
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "z", g = V(0.34, 0.72, 0.72), cf = CF(1.12 * s, 0.62, 0) * Fo.STEHT, ton = 0.2 })
		w.n("arm" .. q, "k", V(0.86, 0.86, 0.86), CF(1.12 * s, 1.06, 0), GLAS, M.Glass, 0.54)
		if w.stufe >= 2 then blase("arm" .. q, "e", 0.34, CF(1.12 * s, 0, 0), 0.86, 1.2, if s < 0 then WACHS3 else WACHS, 1.1, s) end
	end)
	-- Beine: Metallkegel, nach unten breit wie der Fuß einer Lampe
	Fo.beine(w, { form = "z", g = V(0.46, 0.5, 0.5), z = 0.1, dreh = Fo.STEHT }, { form = "c", g = V(1.0, 1.7, 1.0), y = 0.28, x = 0.08, z = 0.1, ton = 0.1 }, { form = "e", g = V(0.66, 0.4, 0.7), y = 0.02, z = 0.02, ton = 0.2 })
	Fo.stulpe(w, "c", V(0.62, 0.66, 0.62), 0.4, 0.1)
	w.paar(function(s, q) w.setze("Armschiene" .. q, { cf = Fo.unterarm(s, 0.36) * W(PI / 2, 0, 0) }) end)
	w.immer(function(t)
		for _, e in blasen do
			local k = 0.5 - 0.5 * cos(t * (e[5] :: number) + (e[6] :: number))
			w.stell(e[1], (e[2] :: CFrame) + V(0, (e[3] :: number) + k * ((e[4] :: number) - (e[3] :: number)), 0))
		end
	end)
	w.leuchten(C(255, 110, 90))
	w.paar(function(s, q) w.n("schiene" .. q, "z", V(0.1, 1.02, 1.02), CF(0.45 * s, -2.16, 0) * Fo.STEHT, CHROM, M.Metal) end)
	if w.stufe < 2 then return end
	blase("brust", "e", 0.42, CF(0.46, 0, -0.2), 0.02, 0.76, WACHS, 0.7, 1)
	blase("brust", "e", 0.36, CF(-0.46, 0, -0.18), 0.05, 0.76, WACHS2, 0.6, 3.6)
	if not w.hut then
		w.n("kopf", "z", V(0.16, 0.7, 0.7), CF(0, 2.52, 0) * Fo.STEHT, CHROM, M.Metal)
		w.n("kopf", "z", V(0.12, 1.54, 1.54), CF(0, 0.92, 0) * Fo.STEHT, CHROM, M.Metal)
	end
	Fo.rohr(w, "brust", V(0.12, 0.2, 0.8), V(0.62, -0.7, 0.72), 0.09, KABEL, M.SmoothPlastic)
	w.n("brust", "z", V(0.07, 1.24, 1.24), CF(0, -0.02, 0) * Fo.STEHT, CHROM, M.Metal) -- Fassung unter dem Glasbauch
	w.paar(function(s, q) -- Kappe mit Knopf und Ring an jeder Schulterkugel
		w.n("arm" .. q, "e", V(0.5, 0.2, 0.5), CF(1.12 * s, 1.43, 0), CHROM, M.Metal)
		w.n("arm" .. q, "k", V(0.16, 0.16, 0.16), CF(1.12 * s, 1.55, 0), if s < 0 then WACHS3 else WACHS, M.Neon)
		w.n("arm" .. q, "z", V(0.08, 0.8, 0.8), CF(1.12 * s, 0.8, 0) * Fo.STEHT, CHROM, M.Metal)
	end)
	if w.stufe < 3 then return end
	blase("brust", "k", 0.3, CF(0.3, 0, 0.36), 0.05, 0.72, WACHS3, 0.8, 2)
	blase("brust", "k", 0.34, CF(-0.36, 0, 0.32), 0.05, 0.72, WACHS, 0.66, 5)
	w.paar(function(s, q) -- erstarrte Wachstropfen am Fuß der Lampe
		w.n("schiene" .. q, "e", V(0.2, 0.46, 0.14), CF((0.45 + 0.14) * s, -1.83, -0.34) * W(0.29, 0, 0), WACHS, M.Neon)
		w.n("schiene" .. q, "e", V(0.16, 0.32, 0.12), CF((0.45 - 0.08) * s, -1.77, -0.34) * W(0.29, 0, 0), WACHS3, M.Neon)
	end)
	Fo.rohr(w, "brust", V(0.62, -0.7, 0.72), V(0.3, -1.6, 0.86), 0.09, KABEL, M.SmoothPlastic)
	w.n("brust", "k", V(0.13, 0.13, 0.13), CF(0.62, -0.7, 0.72), KABEL)
	w.n("brust", "q", V(0.2, 0.3, 0.16), CF(0.38, -0.24, 0.77) * W(0, 0, 0.5), CHROM, M.Metal) -- Schalter
	w.n("brust", "q", V(0.1, 0.12, 0.06), CF(0.38, -0.24, 0.86) * W(0, 0, 0.5), WACHS, M.Neon)
	w.n("brust", "z", V(0.1, 0.3, 0.3), CF(0.3, -1.64, 0.86) * W(0, 0, 1.2), CHROM, M.Metal) -- Stecker
	w.paar(function(s, q)
		w.n("schiene" .. q, "z", V(0.07, 0.68, 0.68), CF(0.45 * s, -1.62, 0) * Fo.STEHT, WACHS2, M.Neon)
	end)
end
BAU["Holo-Glitzer"] = function(w: Bauer)
	if w.hut then w.weg({ "Helmkamm" }) end -- der Kamm des Grundroboters läge sonst über dem Gesicht
	w.weg({ "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Ohr", "Finger" })
	-- Kopf: aus Papier gefaltet – ein Kiel mit spitzer Stirn, zwei schräge Wangen, hinten abgeknickt
	Fo.kopf(w, "q", V(0.98, 0.94, 0.86), 0, { "Ohrfinne", "Ohrlicht" })
	if not w.hut then
		w.setze("Helmkamm", { form = "w", g = V(0.66, 0.4, 0.84), cf = CF(0, 2.03, 0.02) * W(0, PI, 0), ton = 0.3 })
		w.setze("Stirn", { form = "c", g = V(0.76, 0.72, 0.4), cf = CF(0, 2.0, -0.44) * W(-0.2, 0, 0), ton = 0.5 })
	end
	w.setze("Wange", function(s) return { form = "w", g = V(0.7, 0.3, 0.76), cf = CF(0.58 * s, 1.36, 0) * W(0, -PI / 2 * s, 0) * W(PI / 2, 0, 0), ton = 0.2 } end)
	w.setze("Kinn", { form = "c", g = V(0.72, 0.5, 0.4), cf = CF(0, 0.98, -0.4) * W(PI - 0.25, 0, 0), ton = 0.35 })
	Fo.visier(w, "q", V(0.9, 0.36, 0.3), CF(0, 1.44, -0.36))
	Fo.augen(w, "w", V(0.3, 0.16, 0.08), 0.24, 1.44, -0.54, 0.3)
	-- Rumpf: Mittelkante vorn, schräge Flächen
	w.setze("Bauch", { form = "q", g = V(1.16, 1.16, 0.8), ton = -0.12 })
	w.paar(function(s, q)
		w.setze("Brust" .. q, { form = "w", g = V(1.0, 0.34, 0.62), cf = CF(0.31 * s, 0.46, -0.56) * W(-PI / 2, 0, 0) * W(0, -PI / 2 * s, 0), ton = if s < 0 then 0.3 else 0.05 })
	end)
	w.setze("Kragen", { form = "c", g = V(1.2, 0.6, 1.0), cf = CF(0, 1.0, 0.02), ton = 0.25 })
	w.setze("Lampenring", { form = "q", g = V(0.46, 0.46, 0.14), cf = CF(0, 0.42, -0.72) * W(0, 0, PI / 4), farbe = C(236, 238, 255) })
	w.setze("Brustlicht", { form = "q", g = V(0.32, 0.32, 0.14), cf = CF(0, 0.42, -0.77) * W(0, 0, PI / 4) })
	w.setze("Tornister", { form = "q", g = V(0.6, 0.6, 0.66), cf = CF(0, 0.5, 0.7) * W(0, 0, PI / 4) })
	-- Schultern: gefaltete Dreiecke, die Spitze steht nach oben
	w.paar(function(s, q)
		local cf = CF(1.14 * s, 1.0, 0) * W(0, 0, -0.3 * s)
		w.setze("Panzer" .. q, { form = "w", g = V(0.84, 1.1, 0.42), cf = cf * CF(0.21, 0, 0) * W(0, -PI / 2, 0), ton = if s < 0 then 0.05 else 0.4 })
		w.l("arm" .. q, "w", V(0.84, 1.1, 0.42), cf * CF(-0.21, 0, 0) * W(0, PI / 2, 0), if s < 0 then 0.4 else 0.05)
	end)
	Fo.stulpe(w, "w", V(0.52, 0.46, 0.72), 0.36, 0.2)
	-- Beine: Keile, nach außen ausgestellt
	w.paar(function(s, q)
		w.setze("Schenkel" .. q, { form = "w", g = V(0.6, 0.62, 0.5), cf = CF(0.42 * s, -1.02, 0) * W(0, PI / 2 * s, 0) * W(0, 0, PI), ton = 0.1 })
		w.setze("Schiene" .. q, { form = "w", g = V(0.62, 0.8, 0.66), cf = CF(0.48 * s, -1.66, 0) * W(0, -PI / 2 * s, 0) , ton = 0.3 })
	end)
	w.setze("Stiefelkappe", function(s) return { form = "w", g = V(0.6, 0.32, 0.6), cf = CF(0.38 * s, -2.05, -0.46), ton = 0.4 } end)
	w.setze("Schurz", { form = "c", g = V(0.66, 0.7, 0.2), cf = CF(0, -0.9, -0.36) * W(PI + 0.12, 0, 0), ton = 0.35 })
	-- Rücken: Fächer aus neun dreieckigen Folienblättern, geht auf und zu
	local blaetter: { { any } } = {}
	local n = if w.stufe == 1 then 5 else 9
	for i = 1, n do
		local f = (i - 1) / (n - 1) * 2 - 1 -- −1 links bis 1 rechts
		local lang = 1.86 - 0.2 * f * f
		table.insert(blaetter, { w.zn("brust", "c", V(if n == 5 then 1.2 else 0.7, lang, 0.07), w.ton(0.1), M.Foil), f, CF(0, lang / 2, 0.05 * (i % 2)) * W(PI, 0, 0), i })
		if w.stufe >= 3 or w.stufe == 2 and i % 2 == 1 then table.insert(blaetter, { w.zn("brust", "c", V(0.34, lang * 0.6, 0.12), w.ton(0.6), M.Neon), f, CF(0, lang * 0.62, 0.05 * (i % 2)) * W(PI, 0, 0), i + 3 }) end
	end
	w.immer(function(t)
		local auf = 1.36 + 0.22 * sin(t * 0.9)
		local fuss = CF(0, 0.5, 0.98) * W(0.12, 0, 0)
		for _, e in blaetter do
			w.stell(e[1], fuss * W(0, 0, -(e[2] :: number) * auf) * e[3])
			local z = e[1] :: any
			if z then z.teil.Color = if w.team then w.ton(0.1 + 0.45 * (0.5 + 0.5 * sin(t * 1.6 - (e[4] :: number) * 0.9))) else Color3.fromHSV((t * 0.12 + (e[4] :: number) * 0.085) % 1, 0.42, 1) end
		end
	end)
	Werk.regenbogen(w, 0.2, 0.34, 1)
	w.teilchen("funke", C(255, 200, 255), C(190, 240, 255), 12)
	w.schweif(C(255, 170, 240), C(160, 230, 255))
	if w.stufe < 2 then return end
	w.n("brust", "z", V(0.16, 0.6, 0.6), CF(0, 0.5, 1.08) * Fo.VORN, C(236, 238, 255), M.Foil) -- Niete des Fächers
	w.paar(function(s, q)
		w.n("brust", "q", V(0.05, 1.0, 0.05), CF(0.64 * s, 0.46, -0.4), WEISS, M.Neon)
		w.l("huefte", "w", V(0.5, 0.56, 0.34), CF(0.6 * s, -0.86, 0) * W(0, -PI / 2 * s, 0), 0.4)
	end)
	w.n("brust", "q", V(0.05, 1.0, 0.05), CF(0, 0.46, -0.735), WEISS, M.Neon) -- Faltkante in der Mitte
	w.paar(function(s, q)
		w.n("arm" .. q, "q", V(0.05, 1.0, 0.05), CF(1.14 * s, 1.0, 0) * W(0, 0, -0.3 * s) * CF(0, -0.03, -0.43), WEISS, M.Neon)
		if w.stufe < 3 then return end
		w.n("schiene" .. q, "q", V(0.05, 0.05, 0.64), CF(0.8 * s, -2.02, 0), WEISS, M.Neon)
	end)
end

return T
