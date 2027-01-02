--!strict
-- Aussehen der Skins, Teil 2 von 3: Metalle, Edelsteine, Prestige, Brett, Pixel, Meer, Graffiti.
-- GRUND: Material, Glanz, Leuchtfarbe (baut Bau.luau gleich ein). KOPFSCHMUCK: siehe SkinBild.kroneHoch. BAU[Name](w): alles Übrige, gebaut beim Spieler.
local Werk = require(script.Parent.SkinWerk)
local Fo = require(script.Parent.SkinForm)
type Bauer = Werk.Bauer
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local sin, min, max, abs, floor, PI = math.sin, math.min, math.max, math.abs, math.floor, math.pi
local FA = Werk.FARBE
local WEISS, SCHWARZ, GOLD, ROT, GELB, CYAN, BLAU, LILA, PINK, EIS = FA.WEISS, FA.SCHWARZ, FA.GOLD, FA.ROT, FA.GELB, FA.CYAN, FA.BLAU, FA.LILA, FA.PINK, FA.EIS

local T = Werk.teil()
local BAU = T.BAU
Werk.grund(T, "Gold", M.Foil, 0.28, GELB)
Werk.grund(T, "Goldritter", M.Foil, 0.24, C(255, 220, 110))
Werk.grund(T, "Bronzeveteran", M.Foil, 0.12, C(255, 170, 90))
Werk.grund(T, "Silberwache", M.Metal, 0.34, C(190, 220, 255))
Werk.grund(T, "Chrom", M.Metal, 0.55, EIS)
Werk.grund(T, "Kupfer", M.Metal, 0.18, C(90, 255, 200))
Werk.grund(T, "Titan", M.Metal, 0.16, C(255, 60, 60))
Werk.grund(T, "Smaragdgarde", M.Glass, 0.2, C(80, 255, 160), 0.05)
Werk.grund(T, "Saphirkern", M.Glass, 0.2, C(90, 170, 255), 0.05)
Werk.grund(T, "Amethystmantel", M.Glass, 0.2, C(205, 120, 255), 0.05)
Werk.grund(T, "Rubinfürst", M.Glass, 0.2, C(255, 70, 100), 0.05)
Werk.grund(T, "Diamant", M.Glass, 0.3, C(150, 240, 255), 0.18)
Werk.grund(T, "Frostkaiser", M.Ice, 0.12, C(170, 235, 255))
Werk.grund(T, "Ewige Legende", M.SmoothPlastic, 0.2, C(255, 180, 50))
Werk.grund(T, "Schachbrett", M.Marble, 0.1, C(255, 214, 120))
Werk.grund(T, "Pixel", M.Plastic, 0, GELB)
Werk.grund(T, "Ozean", M.SmoothPlastic, 0.16, CYAN)
Werk.grund(T, "Graffiti", M.Concrete, 0, PINK)
T.KOPFSCHMUCK["Goldritter"] = 2.47
T.KOPFSCHMUCK["Bronzeveteran"] = 2.66
T.KOPFSCHMUCK["Silberwache"] = 2.46
T.KOPFSCHMUCK["Chrom"] = 2.12
T.KOPFSCHMUCK["Kupfer"] = 2.3
T.KOPFSCHMUCK["Smaragdgarde"] = 2.6
T.KOPFSCHMUCK["Saphirkern"] = 2.3
T.KOPFSCHMUCK["Amethystmantel"] = 2.4
T.KOPFSCHMUCK["Rubinfürst"] = 0
T.KOPFSCHMUCK["Diamant"] = 2.18
T.KOPFSCHMUCK["Frostkaiser"] = 0
T.KOPFSCHMUCK["Ewige Legende"] = 2.7
T.KOPFSCHMUCK["Schachbrett"] = 0
T.KOPFSCHMUCK["Pixel"] = 2.5
T.KOPFSCHMUCK["Ozean"] = 2.12
T.KOPFSCHMUCK["Graffiti"] = 2.4
for _, n in { "Gold", "Goldritter", "Bronzeveteran", "Silberwache", "Chrom", "Kupfer", "Titan", "Smaragdgarde", "Saphirkern", "Amethystmantel", "Rubinfürst", "Diamant", "Frostkaiser", "Ewige Legende", "Schachbrett", "Pixel", "Ozean", "Graffiti" } do T.NEU[n] = true end

-- Schmale Prismen, Kanten und Reihen, die mehrere Skins dieser Datei brauchen
local ECK = W(-0.6155, 0, 0) * W(0, 0, PI / 4) -- Würfel, der auf einer Ecke steht
local KANT = W(0, PI / 4, 0) -- Stab, der seine Kante nach vorn dreht
local MECHANIK = { "Ader", "Rippe", "Schulterlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Rueckenlicht", "Finger" }
-- Satte Farbe statt des sehr dunklen Lacks mancher Prestige-Skins; im Team bleibt alles in der Teamfarbe
local function faerben(w: Bauer, farbe: Color3, namen: { string })
	if w.team then return end
	for _, n in namen do w.setze(n, { farbe = farbe }) end
end
local function gleiten(l: { any }, a: Color3, b: Color3, tempo: number, w: Bauer) -- Lichtstreif, der über mehrere Teile zieht und dann Pause macht
	w.immer(function(t)
		local k = t * tempo % (#l + 6)
		for i, p in l do p.Color = a:Lerp(b, max(0, 1 - abs(i - k) / 1.6)) end
	end)
end
BAU["Gold"] = function(w: Bauer)
	local SATT, TIEF, HELL = C(222, 150, 32), C(120, 74, 14), C(255, 246, 206)
	w.weg(MECHANIK)
	w.weg({ "Wange", "Brustplatte", "Ohr", "Knieplatte", "Kolben", "Beinlicht" })
	local glanz: { any } = {}
	-- Barren: Lack, oben eine schmalere Prägefläche; über sie läuft der Lichtstreif
	local function praege(glied: string, g: Vector3, cf: CFrame)
		local p = w.n(glied, "q", V(g.X * 0.74, 0.06, g.Z * 0.8), cf * CF(0, g.Y / 2, 0), SATT, M.Foil, nil, 0.2)
		if p then table.insert(glanz, p) end
	end
	-- Kopf: ein aufrechter Barren, unten breiter als oben, mit Stirnplatte
	if not w.hut then
		Fo.kopf(w, "q", V(0.9, 0.96, 1.04), 0.05, { "Ohrfinne", "Ohrlicht" })
		w.paar(function(s) w.l("kopf", "w", V(1.03, 0.96, 0.3), CF(0.6 * s, 1.38, 0) * W(0, -PI / 2 * s, 0), -0.08) end)
		w.setze("Helmkamm", { form = "q", g = V(0.72, 0.12, 0.84), cf = CF(0, 1.89, 0), ton = 0.3 })
		w.setze("Stirn", { g = V(0.74, 0.18, 0.12), cf = CF(0, 1.68, -0.53), ton = 0.35 })
		w.setze("Kinn", { g = V(0.8, 0.16, 0.14), cf = CF(0, 1.07, -0.53), ton = -0.2 })
		Fo.visier(w, "q", V(1.02, 0.32, 0.24), CF(0, 1.42, -0.46))
		Fo.augen(w, "q", V(0.26, 0.15, 0.08), 0.23, 1.42, -0.59)
	end
	-- Schultern: je drei Barren, die nach außen wie eine Treppe ansteigen
	w.paar(function(s, q)
		for i, e in { { V(1.1, 0.3, 1.24), CF(1.22 * s, 0.84, 0) }, { V(0.78, 0.28, 1.06), CF(1.35 * s, 1.13, 0) }, { V(0.44, 0.28, 0.88), CF(1.49 * s, 1.41, 0) } } do
			local g, cf = e[1] :: Vector3, e[2] :: CFrame
			if i == 1 then w.setze("Panzer" .. q, { form = "q", g = g, cf = cf, ton = -0.12 }) else w.l("arm" .. q, "q", g, cf, if i == 2 then 0.06 else 0.22) end
			if w.stufe >= 2 and i > 1 or w.stufe >= 3 then praege("arm" .. q, g, cf) end
		end
	end)
	-- Rumpf: ein Tresor, vorn die runde Tür
	w.setze("Bauch", { form = "q", g = V(1.36, 1.26, 1.0), ton = -0.16 })
	w.setze("Kragen", { form = "q", g = V(1.06, 0.18, 0.84), cf = CF(0, 1.05, 0), ton = 0.1 })
	w.paar(function(s, q) w.setze("Brust" .. q, { g = V(0.17, 1.02, 0.16), cf = CF(0.61 * s, 0.42, -0.5), ton = 0.25 }) end)
	w.setze("Lampenring", { g = V(0.16, 1.02, 1.02), cf = CF(0, 0.44, -0.52) * Fo.VORN, farbe = SATT })
	w.l("brust", "z", V(0.16, 0.82, 0.82), CF(0, 0.44, -0.57) * Fo.VORN, 0.3)
	w.setze("Brustlicht", { g = V(0.16, 0.36, 0.36), cf = CF(0, 0.44, -0.63) * Fo.VORN })
	-- Rücken: Tresorblock, darauf dreht sich das Handrad
	w.setze("Tornister", { g = V(1.24, 1.12, 0.6), cf = CF(0, 0.45, 0.74), ton = -0.1 })
	w.setze("Tornisterdeckel", { g = V(0.98, 0.88, 0.12), cf = CF(0, 0.46, 1.05), ton = 0.25 })
	local speichen: { any } = {}
	for i = 1, if w.stufe >= 2 then 3 else 2 do table.insert(speichen, w.zn("brust", "z", V(0.92, 0.1, 0.1), TIEF, M.Metal)) end
	w.immer(function(t)
		local a = floor(t / 2.6) + min(1, (t / 2.6 % 1) * 2.2) -- dreht ein Stück, rastet ein, dreht weiter
		for i, x in speichen do w.stell(x, CF(0, 0.46, 1.155) * W(0, 0, a * 1.4 + i * PI / #speichen)) end
	end)
	-- Arme und Beine: Barrenstulpen, Münzstapel, Barren als Schuhe
	Fo.stulpe(w, "q", V(0.5, 0.46, 0.6), 0.45, 0, SATT)
	Fo.beine(w, { form = "z", g = V(0.56, 0.54, 0.54), y = -0.02, z = 0.1, dreh = Fo.STEHT }, { form = "z", g = V(0.62, 0.54, 0.54), z = 0.1, dreh = Fo.STEHT }, { form = "w", g = V(0.6, 0.28, 0.46), x = 0.02, z = -0.16 })
	w.paar(function(_, q) w.setze("Stiefel" .. q, { form = "q", g = V(0.58, 0.32, 0.94), ton = -0.2 }) end)
	w.teilchen("funke", C(255, 236, 150), nil, 7)
	w.leuchten(C(255, 214, 110))
	if w.stufe < 2 then return end
	w.n("brust", "z", V(0.08, 0.56, 0.56), CF(0, 0.46, 1.14) * Fo.VORN, SATT, M.Foil, nil, 0.2)
	w.paar(function(s, q)
		for i = 0, 1 do w.n("schiene" .. q, "z", V(0.12, 0.66, 0.66), CF((0.37 + (if i == 0 then 0.035 else -0.03)) * s, -1.5 - 0.28 * i, 0.02 - 0.05 * i) * Fo.STEHT, SATT, M.Foil, nil, 0.2) end
	end)
	for i = 0, if w.stufe >= 3 then 3 else 1 do w.n("brust", "q", V(0.26, 0.13, 0.12), CF(0, 0.44, -0.58) * W(0, 0, PI / 4 + i * PI / 2) * CF(0.46, 0, 0), TIEF, M.Metal) end -- Riegel der Tür
	gleiten(glanz, SATT, HELL, 5, w)
	if w.stufe < 3 then return end
	w.n("brust", "k", V(0.24, 0.24, 0.24), CF(0, 0.46, 1.2), HELL, M.Foil, nil, 0.2)
	w.paar(function(s, q)
		w.n("schenkel" .. q, "z", V(0.12, 0.64, 0.64), CF(0.35 * s, -1.0, 0.03) * Fo.STEHT, SATT, M.Foil, nil, 0.2)
		w.n("schiene" .. q, "z", V(0.1, 0.62, 0.62), CF(0.39 * s, -1.65, -0.02) * Fo.STEHT, HELL, M.Foil, nil, 0.2)
		for _, y in { 0.86, 0.06 } do w.n("brust", "k", V(0.12, 0.12, 0.12), CF(0.4 * s, y, 1.1), TIEF, M.Metal) end
		w.n("brust", "q", V(0.06, 0.8, 0.5), CF(0.67 * s, 0.42, 0), SATT, M.Foil, nil, 0.2)
	end)
	if not w.hut then w.l("kopf", "q", V(0.62, 0.6, 0.08), CF(0, 1.36, 0.53), 0.3) end -- Prägefeld am Hinterkopf
	if not w.hut then for i = -1, 1 do w.n("kopf", "q", V(0.12, 0.04, 0.5), CF(0.2 * i, 1.955, 0), SATT, M.Foil, nil, 0.2) end end
end
BAU["Goldritter"] = function(w: Bauer)
	local GLANZ, TUCH, DUNKEL, STAHL = C(255, 212, 92), w.frei(C(156, 18, 32)), C(66, 36, 8), C(120, 92, 52)
	local mittel, hoch = w.stufe >= 2, w.stufe >= 3
	w.weg({ "Brustplatte", "Ader", "Rippe", "Schulterlicht", "Schurz", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Finger", "Kolben", "Beinlicht" })
	-- Kopf: kantiger Helm mit vorgezogenem Bug, Stirnreif und schmalem Sehschlitz; dahinter weht ein roter Federbusch
	if not w.hut then
		Fo.kopf(w, "q", V(1.0, 1.16, 1.0), 0.25, { "Ohrfinne", "Ohrlicht", "Ohr" })
		w.setze("Helmkamm", { form = "w", g = V(0.9, 0.24, 0.96), cf = CF(0, 2.06, 0.02), ton = 0.1 })
		w.setze("Stirn", { form = "q", g = V(1.1, 0.12, 1.1), cf = CF(0, 1.72, 0), farbe = GLANZ, mat = M.Foil })
		w.setze("Wange", function(s) return { form = "q", g = V(0.5, 0.62, 0.12), cf = CF(0.24 * s, 1.08, -0.58) * W(0.1, -0.5 * s, 0), farbe = w.ton(0.1), mat = w.stoff } end)
		w.setze("Kinn", { form = "q", g = V(0.08, 0.66, 0.1), cf = CF(0, 1.08, -0.72) * W(0.1, 0, 0), farbe = GLANZ, mat = M.Foil })
		local busch: { Fo.Glied } = {}
		for i = 1, 5 do table.insert(busch, { form = if i == 5 then "w" else "q", g = V(0.18, 0.46, 0.5 - i * 0.03), farbe = TUCH:Lerp(w.frei(C(255, 70, 60), 0.2), (i % 2) * 0.4), mat = M.Leather }) end
		Fo.kette(w, "kopf", CF(0, 2.02, 0.02) * W(-2.75, 0, 0), busch, { krumm = -0.5, schwung = 0.07, seit = 0.06, wind = 0.004, tempo = 2.2 })
	else w.weg({ "Stirn", "Kinn", "Wange", "Ohr" }) end
	Fo.visier(w, "q", V(1.02, 0.2, 0.3), CF(0, 1.52, -0.46))
	Fo.augen(w, "q", V(0.32, 0.13, 0.08), 0.24, 1.52, -0.63, -0.12)
	-- Leib: Plattenharnisch
	Fo.kantig(w, { rumpf = V(1.3, 1.16, 1.0), huefte = V(0.96, 0.4, 0.66), schenkel = V(0.52, 0.66, 0.56), schiene = V(0.46, 0.64, 0.42), fuss = V(0.54, 0.3, 0.9), arm = V(0.48, 0.48, 0.6), faust = 0.44, gelenk = STAHL, pfote = GLANZ, mat = M.Metal })
	-- Rücken: Wappenschild, oben gerade, unten spitz
	local schild = CF(0, 0.52, 1.06)
	w.l("brust", "q", V(1.5, 0.94, 0.16), schild * CF(0, 0.26, 0), 0)
	Fo.zacke(w, "brust", schild * CF(0, -0.21, 0) * W(0, 0, PI), 1.5, 0.96, 0.16, nil, nil, -0.12)
	-- Brust: zwei Platten, die in der Mitte einen Kiel bilden, darunter der Waffenrock
	w.paar(function(s, q) w.setze("Brust" .. q, { g = V(0.62, 0.84, 0.2), cf = CF(0.29 * s, 0.58, -0.56) * W(0.12, -0.36 * s, 0), ton = 0.25 }) end)
	w.setze("Lampenring", { form = "q", g = V(0.14, 0.46, 0.46), cf = CF(0, 0.5, -0.74) * Fo.VORN * W(PI / 4, 0, 0), farbe = GLANZ })
	w.setze("Brustlicht", { form = "q", g = V(0.14, 0.32, 0.32), cf = CF(0, 0.5, -0.78) * Fo.VORN * W(PI / 4, 0, 0) })
	local rock: { Fo.Glied } = { { form = "q", g = V(0.58, 0.42, 0.05), farbe = TUCH, mat = M.Leather }, { form = "q", g = V(0.62, 0.42, 0.05), farbe = TUCH, mat = M.Leather } }
	if mittel then table.insert(rock, { form = "q", g = V(0.64, 0.1, 0.06), farbe = GLANZ, mat = M.Foil }) end
	Fo.kette(w, "huefte", CF(0, -0.62, -0.52), rock, { schwung = 0.06, wind = 0.02, tempo = 1.8 })
	-- Schultern: geschobene Platten; spitze Eisenschuhe
	w.paar(function(s, q) w.setze("Panzer" .. q, { form = "q", g = V(0.86, 0.3, 1.08), cf = CF(1.06 * s, 1.04, 0) * W(0, 0, -0.36 * s), ton = 0.25 }) end)
	w.setze("Stiefelkappe", function(s) return { form = "w", g = V(0.5, 0.26, 0.6), cf = CF(0.37 * s, -2.2, -0.82), ton = 0.25 } end)
	w.setze("Knieplatte", function(s) return { form = "q", g = V(0.34, 0.34, 0.24), cf = CF(0.38 * s, -1.34, -0.3) * W(0, 0, PI / 4), farbe = GLANZ, mat = M.Foil } end)
	w.teilchen("funke", C(255, 230, 140), nil, 5)
	w.leuchten(C(255, 210, 110))
	if not mittel then return end
	w.n("brust", "q", V(1.62, 0.12, 0.2), schild * CF(0, 0.76, 0), GLANZ, M.Foil, nil, 0.2)
	w.paar(function(s, q)
		w.l("arm" .. q, "q", V(0.74, 0.26, 0.96), CF(1.32 * s, 0.8, 0) * W(0, 0, -0.74 * s), 0)
		w.n("arm" .. q, "q", V(0.9, 0.08, 1.12), CF(1.03 * s, 0.93, 0) * W(0, 0, -0.36 * s), GLANZ, M.Foil)
		w.l("huefte", "q", V(0.42, 0.5, 0.1), CF(0.46 * s, -0.86, -0.36) * W(0.16, -0.7 * s, 0), 0.25)
	end)
	if not hoch then return end
	-- Schild: goldener Rand, Schrägbalken, Nieten
	w.paar(function(s, q)
		w.n("brust", "q", V(0.1, 0.94, 0.2), schild * CF(0.76 * s, 0.26, 0), GLANZ, M.Foil, nil, 0.2)
		Fo.klinge(w, "brust", V(0, -0.72, 1.06), V(0.8 * s, 0.36, 1.06), V(0, 0, 1), 0.2, 0.12, GLANZ, M.Foil)
		for i = 0, 1 do w.n("brust", "q", V(0.09, 0.09, 0.06), schild * CF(0.6 * s, 0.6 - 0.62 * i, 0.1) * W(0, 0, PI / 4), DUNKEL, M.Metal) end
		w.n("arm" .. q, "q", V(0.78, 0.07, 1.0), CF(1.28 * s, 0.7, 0) * W(0, 0, -0.74 * s), GLANZ, M.Foil)
		w.n("hand" .. q, "q", V(0.56, 0.56, 0.1), Fo.unterarm(s, 0.02) * CF(0, 0.04, 0), GLANZ, M.Foil)
		w.n("brust", "q", V(0.6, 0.06, 0.06), CF(0.29 * s, 0.2, -0.71) * W(0.12, -0.36 * s, 0), GLANZ, M.Foil)
		w.n("schiene" .. q, "q", V(0.08, 0.5, 0.08), CF(0.37 * s, -1.62, -0.34), GLANZ, M.Foil)
		if not w.hut then for i = 0, 1 do w.n("kopf", "q", V(0.22, 0.045, 0.05), CF(0.27 * s, 1.18 - 0.14 * i, -0.64) * W(0.1, -0.5 * s, 0), DUNKEL) end end -- Atemschlitze
	end)
	w.n("brust", "q", V(0.24, 1.46, 0.1), schild * CF(0, 0.22, 0.08) * W(0, 0, -0.9), TUCH, M.Leather)
	w.n("brust", "q", V(0.36, 0.36, 0.16), schild * CF(0, 0.22, 0.12) * W(0, 0, PI / 4), GLANZ, M.Foil, nil, 0.2)
end
BAU["Bronzeveteran"] = function(w: Bauer)
	local BLANK, LEDER, BUERSTE = C(224, 150, 88), C(70, 38, 22), w.frei(C(176, 34, 26), 0.3)
	w.weg(MECHANIK)
	w.weg({ "Brustplatte", "Kolben", "Beinlicht", "Ohr", "Tornisterdeckel", "Schnalle" })
	-- Kopf: Rundhelm mit Querkamm von Ohr zu Ohr, Wangenklappen, Nasenbügel
	if not w.hut then
		Fo.kopf(w, "e", V(1.24, 1.34, 1.3), 0.12, { "Ohrfinne", "Ohrlicht", "Kinn" })
		w.setze("Helmkamm", { form = "z", g = V(0.16, 1.5, 1.5), cf = CF(0, 1.5, 0.1) * Fo.VORN, ton = 0.2 })
		w.setze("Stirn", { form = "q", g = V(0.13, 0.58, 0.16), cf = CF(0, 1.52, -0.68) * W(0.1, 0, 0), farbe = BLANK, mat = M.Foil })
		w.setze("Wange", function(s) return { form = "e", g = V(0.2, 0.78, 0.6), cf = CF(0.52 * s, 1.14, -0.36) * W(0.1, 0.25 * s, 0.08 * s), ton = 0.2 } end)
		-- Bürste: ein hoher Fächer, der beim Laufen federt
		local kamm: { any } = {}
		for i = 1, 5 do table.insert(kamm, { w.zn("kopf", "q", V(0.56, 1.02, 0.26 + (i % 2) * 0.04), if i % 2 == 0 then BUERSTE:Lerp(SCHWARZ, 0.18) else BUERSTE, M.Leather), (i - 3) * 0.52 }) end
		w.immer(function(t, v)
			local kipp = CF(0, 1.5, 0.1) * W(sin(t * 2.4) * 0.03 + min(0.16, v * 0.012) * (1 + 0.3 * sin(t * 11)), 0, 0)
			for _, e in kamm do w.stell(e[1], kipp * W(0, 0, -e[2]) * CF(0, 0.62, 0)) end
		end)
	end
	Fo.augen(w, "e", V(0.28, 0.17, 0.1), 0.24, 1.42, -0.69, -0.12)
	-- Rücken: hoher gewölbter Turmschild bis zu den Knien
	w.setze("Tornister", { g = V(0.8, 0.9, 0.7), cf = CF(0, 0.42, 0.76), farbe = LEDER })
	w.l("brust", "q", V(0.86, 2.5, 0.14), CF(0, 0.12, 1.12), 0.06)
	w.paar(function(s) w.l("brust", "q", V(0.56, 2.44, 0.14), CF(0.66 * s, 0.12, 1.02) * W(0, 0.38 * s, 0), -0.08) end)
	-- Brust: Muskelpanzer
	w.setze("Bauch", { g = V(1.6, 1.42, 1.2), ton = 0.05 })
	w.paar(function(s, q) w.setze("Brust" .. q, { form = "e", g = V(0.72, 0.56, 0.42), cf = CF(0.33 * s, 0.7, -0.42) * W(0.1, -0.25 * s, -0.12 * s), ton = 0.2 }) end)
	-- Schultern: vier schmale Reifen übereinander
	Fo.schultern(w, if w.stufe >= 2 then 4 else 2, "e", V(0.86, 0.34, 1.12), 1.06, 1.02, 0.25, { dx = 0.1, dy = 0.17, dn = 0.12, ton = 0.2, wechsel = -0.3 })
	-- Arme und Beine
	Fo.stulpe(w, "e", V(0.48, 0.46, 0.8), 0.4, 0.15)
	Fo.beine(w, { form = "e", g = V(0.46, 0.6, 0.46), z = 0.1 }, { form = "e", g = V(0.48, 0.9, 0.5), z = 0.06, ton = 0.2 }, { form = "e", g = V(0.52, 0.36, 0.6), z = -0.04 })
	w.setze("Knieplatte", { form = "e", g = V(0.44, 0.44, 0.48), farbe = BLANK, mat = M.Foil })
	w.leuchten(C(255, 190, 120), 0.7)
	if w.stufe < 2 then return end
	-- Rock aus Lederstreifen: die vorderen schwingen
	w.weg({ "Schurz" })
	local rock: { any } = {}
	local n = if w.stufe >= 3 then 9 else 7
	for i = 1, n do
		local a = (i - (n + 1) / 2) * 2 * PI / (n + (if w.stufe >= 3 then 0 else 2))
		table.insert(rock, { w.zn("huefte", "q", V(0.3, 0.66, 0.07), if i % 2 == 0 then LEDER else w.ton(0.05), M.Leather), CF(0, -0.58, 0) * W(0, -a, 0) * CF(0, 0, -0.52), i })
	end
	w.immer(function(t, v) for _, e in rock do w.stell(e[1], e[2] * W(0.24 + sin(t * (2 + v * 0.5) + e[3] * 1.3) * (0.05 + min(0.2, v * 0.014)), 0, 0) * CF(0, -0.33, 0)) end end)
	w.n("brust", "k", V(0.6, 0.6, 0.6), CF(0, 0.1, 1.12), BLANK, M.Foil, nil, 0.2) -- Schildbuckel
	if w.stufe < 3 then return end
	for _, y in { 1.32, -1.06 } do w.n("brust", "q", V(0.92, 0.12, 0.2), CF(0, y, 1.12), BLANK, M.Foil, nil, 0.15) end
	w.paar(function(s)
		w.n("brust", "q", V(0.1, 2.54, 0.2), CF(0.91 * s, 0.12, 0.92) * W(0, 0.38 * s, 0), BLANK, M.Foil, nil, 0.15)
		w.n("brust", "e", V(0.42, 0.24, 0.2), CF(0.2 * s, 0.0, -0.53) * W(-0.15, -0.2 * s, 0), w.ton(0.16), M.Foil) -- Bauchmuskeln
	end)
	for i, farbe in { ROT, GOLD, BLAU } do w.n("brust", "q", V(0.13, 0.2, 0.06), CF(0.28 + 0.14 * (i - 1), 0.84, -0.63 + 0.05 * (i - 1)) * W(0.1, -0.35, 0), farbe, M.Leather) end
	w.n("brust", "q", V(0.46, 0.05, 0.08), CF(0.42, 0.95, -0.56) * W(0.1, -0.35, 0), BLANK, M.Foil)
	for i = 0, 1 do w.n("brust", "q", V(0.04, 0.5, 0.03), CF(-0.2 + 0.36 * i, 0.72 - i * 1.2, 1.2) * W(0, 0, 0.6 + i * 0.3), LEDER) end -- Kratzer
end
BAU["Silberwache"] = function(w: Bauer)
	local HELL, DUNKEL, TUCH = C(206, 214, 228), C(52, 58, 72), w.frei(C(44, 84, 196), 0)
	w.weg(MECHANIK)
	w.weg({ "Brustplatte", "Kolben", "Beinlicht", "Ohr", "Tornisterdeckel" })
	-- Kopf: Spitzhelm, dessen langes Schnabelvisier ab und zu herunterklappt
	if not w.hut then
		Fo.kopf(w, "e", V(1.16, 1.3, 1.26), 0.3, { "Ohrfinne", "Ohrlicht", "Kinn", "Wange" })
		w.setze("Helmkamm", { form = "c", g = V(1.02, 0.86, 1.1), cf = CF(0, 2.02, 0.16) * W(0.32, 0, 0), ton = 0.35 })
		w.setze("Stirn", { form = "q", g = V(0.94, 0.12, 0.3), cf = CF(0, 1.64, -0.56) * W(-0.3, 0, 0), ton = 0.5 })
		Fo.visier(w, "q", V(0.98, 0.24, 0.4), CF(0, 1.48, -0.44))
		Fo.augen(w, "q", V(0.34, 0.1, 0.08), 0.24, 1.49, -0.66, 0.1)
		local schnabel = w.zn("kopf", "c", V(0.98, 1.16, 0.72), w.ton(0.45), w.stoff)
		local kante = if w.stufe >= 3 then w.zn("kopf", "q", V(0.05, 0.06, 1.06), HELL, M.Metal) else nil
		w.immer(function(t)
			local auf = math.clamp(sin(t * 0.8) * 9 - 7.6, 0, 1) * 0.55
			local cf = CF(0, 1.3, -0.1) * W(-auf, 0, 0)
			w.stell(schnabel, cf * CF(0, -0.18, -0.92) * W(-PI / 2 - 0.12, 0, 0))
			w.stell(kante, cf * CF(0, 0.0, -0.9) * W(-0.42, 0, 0))
		end)
	else
		Fo.augen(w, "q", V(0.32, 0.12, 0.08), 0.24, 1.45, -0.7, 0.1)
	end
	-- Schultern: links eine einzige riesige Platte mit Halskragen, rechts fällt ein Umhang über den Arm
	w.setze("PanzerL", { form = "e", g = V(1.3, 1.16, 1.5), cf = CF(-1.24, 0.92, 0) * W(0, 0, 0.35), ton = 0.35 })
	w.l("armL", "q", V(0.16, 0.8, 1.1), CF(-0.94, 1.38, 0.02) * W(0, 0, 0.16), 0.5)
	w.setze("PanzerR", { form = "e", g = V(0.62, 0.5, 0.86), cf = CF(1.0, 0.88, 0) * W(0, 0, -0.25), ton = 0.2 })
	local bahn: { Fo.Glied } = {}
	for i = 1, 4 do table.insert(bahn, { form = "q", g = V(0.94 + 0.07 * i, 0.5, 0.09 + 0.012 * (i % 2)), farbe = TUCH:Lerp(SCHWARZ, 0.09 * (i % 2)), mat = M.Leather }) end
	if w.stufe >= 2 then table.insert(bahn, { form = "q", g = V(1.24, 0.09, 0.12), farbe = HELL, mat = M.Metal }) end
	Fo.kette(w, "brust", CF(1.04, 1.02, 0.12) * W(0, -PI / 2 + 0.25, 0) * W(0.62, 0, 0), bahn, { krumm = 0.17, schwung = 0.06, wind = -0.004, tempo = 1.9 })
	w.l("brust", "e", V(0.7, 0.3, 1.0), CF(0.96, 1.06, 0.1) * W(0, 0, -0.3), 0.1)
	-- Rücken: Hellebarde senkrecht
	Fo.rohr(w, "brust", V(0.34, -1.2, 1.02), V(0.34, 2.7, 1.02), 0.13, C(92, 62, 40), M.Wood)
	w.n("brust", "c", V(0.26, 0.8, 0.12), CF(0.34, 3.05, 1.02), HELL, M.Metal, nil, 0.3)
	w.n("brust", "c", V(1.16, 0.86, 0.1), CF(0.68, 2.3, 1.02) * W(0, 0, PI / 2), HELL, M.Metal, nil, 0.3) -- Beil: wird nach außen breiter
	w.setze("Tornister", { g = V(1.0, 0.94, 0.62), cf = CF(0, 0.46, 0.7), ton = 0 })
	-- Rumpf: Harnisch mit Mittelgrat
	w.setze("Bauch", { g = V(1.5, 1.4, 1.2), ton = 0.1 })
	w.paar(function(s, q) w.setze("Brust" .. q, { form = "q", g = V(0.62, 0.9, 0.2), cf = CF(0.27 * s, 0.5, -0.56) * W(0.06, -0.5 * s, 0), ton = 0.35 }) end)
	w.setze("Lampenring", { g = V(0.14, 0.5, 0.5), cf = CF(0, 0.5, -0.74) * Fo.VORN, farbe = DUNKEL })
	w.setze("Brustlicht", { cf = CF(0, 0.5, -0.78) * Fo.VORN })
	Fo.stulpe(w, "e", V(0.5, 0.5, 0.84), 0.38, 0.3)
	Fo.beine(w, { form = "e", g = V(0.5, 0.68, 0.52), z = 0.1, ton = 0.1 }, { form = "e", g = V(0.42, 0.84, 0.46), z = 0.06, ton = 0.3 }, { form = "c", g = V(0.46, 0.8, 0.3), z = -0.2, y = -0.02, dreh = W(-PI / 2, 0, 0), ton = 0.3 })
	w.leuchten(C(200, 220, 255), 0.7)
	if w.stufe < 2 then return end
	w.n("brust", "q", V(0.5, 0.36, 0.13), CF(0.56, 2.3, 1.02), w.ton(-0.1), M.Metal, nil, 0.1) -- Tülle der Klinge
	w.n("brust", "q", V(0.08, 1.16, 0.06), CF(1.12, 2.3, 1.02), WEISS, M.Metal, nil, 0.35) -- gerade Schneide, gegenüber der Dorn
	w.n("brust", "c", V(0.26, 0.6, 0.1), CF(0.02, 2.3, 1.02) * W(0, 0, PI / 2), HELL, M.Metal, nil, 0.3)
	w.n("armL", "q", V(0.2, 0.1, 1.16), CF(-0.877, 1.79, 0.02) * W(0, 0, 0.16), TUCH, M.Metal)
	w.n("brust", "q", V(0.07, 0.96, 0.08), CF(0, 0.52, -0.7), HELL, M.Metal, nil, 0.3)
	w.n("brust", "q", V(0.74, 0.7, 0.1), CF(-0.1, 0.48, 1.0), w.ton(0.35), w.stoff, nil, w.glanz) -- Rückenplatte mit Saum
	w.n("brust", "q", V(0.06, 0.62, 0.06), CF(-0.22, 0.48, 1.05), TUCH, M.Metal)
	w.paar(function(s, q)
		-- gewölbte Kniescheiben
		w.n("schiene" .. q, "e", V(0.12, 0.62, 0.62), CF(0.64 * s, -1.36, 0.02), HELL, M.Metal, nil, 0.2)
		w.n("huefte", "q", V(0.44, 0.44, 0.1), CF(0.36 * s, -0.86, -0.4) * W(0.2, -0.35 * s, 0), w.ton(0.25), w.stoff)
	end)
	w.n("armL", "e", V(1.36, 0.3, 1.56), CF(-1.36, 0.6, 0) * W(0, 0, 0.35), TUCH, M.Metal)
	if w.stufe < 3 then return end
	for i = -1, 1 do w.n("armL", "k", V(0.12, 0.12, 0.12), CF(-1.36, 1.44 - 0.05 * abs(i), 0.42 * i), HELL, M.Metal) end
	w.paar(function(s, q)
		w.n("schiene" .. q, "e", V(0.12, 0.42, 0.42), CF(0.68 * s, -1.36, 0.02), DUNKEL, M.Metal)
		w.n("schiene" .. q, "k", V(0.2, 0.2, 0.2), CF(0.7 * s, -1.36, 0.02), HELL, M.Metal)
		w.n("schiene" .. q, "q", V(0.05, 0.6, 0.05), CF(0.37 * s, -1.68, -0.27), TUCH, M.Metal)
	end)
	for i = 0, 1 do w.n("brust", "k", V(0.1, 0.1, 0.1), CF(-0.38, 0.24 + 0.48 * i, 1.05), HELL, M.Metal) end
	Fo.rohr(w, "brust", V(0.34, 1.96, 1.02), V(0.34, 2.12, 1.02), 0.2, HELL)
	w.n("brust", "k", V(0.3, 0.3, 0.3), CF(0.78, 1.1, -0.42), HELL, M.Metal, nil, 0.3) -- Spange des Umhangs
end
BAU["Chrom"] = function(w: Bauer)
	local STAHL, NACHT, RUECK = C(120, 132, 152), C(18, 22, 30), w.frei(C(255, 44, 56), 0.4)
	w.weg(MECHANIK)
	w.weg({ "Wange", "Stirn", "Ohr", "Tornisterdeckel", "Kolben", "Beinlicht", "Schnalle" })
	-- Kopf: Fahrgastzelle: schräge Scheibe, Dach nach hinten lang abfallend, in der Mitte ein Grat
	if not w.hut then
		Fo.kopf(w, "q", V(1.08, 0.7, 1.12), 0, { "Ohrfinne", "Ohrlicht" })
		w.setze("Helmkamm", { form = "w", g = V(0.94, 0.34, 1.9), cf = CF(0, 1.9, 0.46) * W(0, PI, 0), ton = 0 })
		w.l("kopf", "w", V(1.0, 0.36, 0.34), CF(0, 1.89, -0.65), -0.12) -- Stirnkeil
		w.l("kopf", "w", V(0.9, 0.62, 0.8), CF(0, 1.4, 0.94) * W(0, PI, 0), -0.12) -- Heck des Helms
		w.setze("Kinn", { form = "w", g = V(0.8, 0.26, 0.5), cf = CF(0, 1.02, -0.5) * W(0, 0, PI), farbe = STAHL })
		Fo.visier(w, "q", V(1.14, 0.26, 0.6), CF(0, 1.46, -0.34))
		Fo.augen(w, "q", V(0.38, 0.13, 0.1), 0.29, 1.46, -0.66, -0.14)
	else w.weg({ "Kinn" }) end
	-- Leib
	Fo.kantig(w, { rumpf = V(1.36, 1.2, 1.06), huefte = V(0.92, 0.36, 0.66), schenkel = V(0.5, 0.66, 0.58), schiene = V(0.46, 0.66, 0.5), fuss = V(0.56, 0.3, 1.04), arm = V(0.46, 0.44, 0.86), faust = 0.42, gelenk = STAHL, mat = M.Metal })
	w.paar(function(s, q)
		-- Schultern: Kotflügel mit eckigen Scheinwerfern
		w.setze("Panzer" .. q, { form = "q", g = V(0.7, 0.52, 1.5), cf = CF(1.16 * s, 0.82, 0.04) * W(0, 0, -0.1 * s) })
		w.n("arm" .. q, "q", V(0.6, 0.36, 0.1), CF(1.15 * s, 0.82, -0.72) * W(0, 0, -0.1 * s), NACHT)
		w.n("arm" .. q, "q", V(0.5, 0.24, 0.12), CF(1.15 * s, 0.84, -0.74) * W(0, 0, -0.1 * s), w.licht1, M.Neon)
		-- Heckflossen: zwei schräge Leitwerke, hinten am höchsten
		w.l("brust", "w", V(0.13, 1.5, 1.44), CF(0.72 * s, 1.18, 1.16) * W(0, 0, -0.42 * s), 0)
		w.setze("Brust" .. q, { form = "w", g = V(0.58, 0.34, 0.84), cf = CF(0.32 * s, 0.96, -0.36) * W(-0.1, 0.12 * s, 0), ton = 0.1 }) -- Haube, zur Mitte hin geknickt
	end)
	-- Rumpf: unten der Kühlergrill
	w.setze("Brustplatte", { form = "q", g = V(0.96, 0.5, 0.2), cf = CF(0, 0.12, -0.5), farbe = NACHT })
	w.setze("Lampenring", { form = "q", g = V(0.14, 0.4, 0.62), cf = CF(0, 0.62, -0.62) * Fo.VORN, farbe = STAHL })
	w.setze("Brustlicht", { form = "q", g = V(0.16, 0.26, 0.46), cf = CF(0, 0.62, -0.65) * Fo.VORN })
	w.setze("Tornister", { form = "w", g = V(1.16, 1.1, 0.7), cf = CF(0, 0.46, 0.84) * W(0, PI, 0), ton = -0.08 })
	-- Stoßstangen an den Füßen, Räder an den Knien
	w.setze("Stiefelkappe", function(s) return { form = "w", g = V(0.54, 0.3, 0.7), cf = CF(0.37 * s, -1.96, -0.3), ton = 0.1 } end)
	w.weg({ "Knieplatte" })
	local z: { any } = {}
	w.paar(function(s, q)
		w.n("schiene" .. q, "z", V(0.16, 0.62, 0.62), CF(0.64 * s, -1.38, 0), NACHT, M.Metal)
		if w.stufe >= 2 then
			for i = 0, 1 do table.insert(z, { w.zn("schiene" .. q, "q", V(0.2, 0.5, 0.12), WEISS, M.Metal), CF(0.65 * s, -1.38, 0), i * PI / 2 }) end
		end
	end)
	w.immer(function(t, v) for _, e in z do w.stell(e[1], e[2] * W(-t * (0.8 + v * 0.3) + e[3], 0, 0)) end end)
	w.leuchten(EIS, 0.7)
	if w.stufe < 2 then return end
	local stab: { any } = {}
	for i = -2, 2 do table.insert(stab, w.n("brust", "q", V(0.08, 0.44, 0.08), CF(0.18 * i, 0.12, -0.61) * KANT, STAHL, M.Metal, nil, 0.3)) end
	w.paar(function(s) w.n("brust", "q", V(0.17, 0.5, 0.12), CF(0.95 * s, 1.62, 1.86) * W(0, 0, -0.42 * s), RUECK, M.Neon) end) -- Rücklichter an den Flossen
	if w.stufe < 3 then return end
	w.n("brust", "q", V(1.08, 0.07, 0.16), CF(0, 0.39, -0.54), WEISS, M.Metal, nil, 0.4)
	w.n("brust", "q", V(1.04, 0.07, 0.16), CF(0, -0.15, -0.54), WEISS, M.Metal, nil, 0.4)
	w.paar(function(s, q)
		for i = 0, 1 do table.insert(stab, w.n("arm" .. q, "q", V(0.05, 0.06, 1.2 - i * 0.3), CF(1.53 * s, 0.86 - i * 0.16, 0.06) * W(0, 0, -0.1 * s), STAHL, M.Metal, nil, 0.3)) end -- Zierleisten
		w.l("arm" .. q, "w", V(0.56, 0.2, 1.3), CF(1.2 * s, 1.16, 0.12) * W(0, 0, -0.1 * s), 0.12) -- Grat auf dem Kotflügel
		w.n("schiene" .. q, "q", V(0.22, 0.16, 0.16), CF(0.65 * s, -1.38, 0), w.licht1, M.Neon)
		w.n("fuss" .. q, "q", V(0.62, 0.12, 0.12), CF(0.37 * s, -2.16, -0.68), STAHL, M.Metal, nil, 0.3)
		w.n("brust", "q", V(0.2, 0.08, 1.2), CF(0.41 * s, 0.52, 1.24) * W(0, 0, -0.42 * s), STAHL, M.Metal, nil, 0.3)
		w.n("brust", "z", V(0.4, 0.22, 0.22), CF(0.24 * s, 0.06, 1.1) * Fo.VORN, STAHL, M.Metal, nil, 0.3) -- Endrohr
		w.n("schenkel" .. q, "q", V(0.4, 0.05, 0.05), CF(0.4 * s, -1.02, -0.43) * W(0, -0.12 * s, 0), STAHL, M.Metal)
	end)
	w.n("brust", "q", V(0.8, 0.12, 0.1), CF(0, 0.3, 1.2), RUECK, M.Neon) -- Leuchtband am Heck
	if not w.hut then w.n("kopf", "q", V(0.08, 0.08, 1.9), CF(0, 1.92, 0.46) * W(0.177, 0, 0), STAHL, M.Metal, nil, 0.3) end
	gleiten(stab, STAHL, WEISS, 6, w)
end
BAU["Kupfer"] = function(w: Bauer)
	if w.hut then w.tief = 0.16 end
	local BLANK, MESSING, RUSS, GRUENSPAN = C(236, 146, 88), C(240, 196, 96), C(58, 34, 26), C(98, 190, 162)
	-- Rumpf: stehender Dampfkessel mit Kuppeldeckel, Feuerloch vorn, Bänder
	w.weg({ "BrustL", "BrustR", "Brustplatte", "Ader", "Rippe", "Tornisterdeckel", "Rueckenlicht", "Auspuff", "Auspuffglut", "Duese", "Duesenglut", "Schulterlicht", "Wange", "Stirn" })
	w.l("brust", "z", V(1.12, 1.46, 1.46), CF(0, 0.34, 0) * Fo.STEHT, 0.08)
	w.setze("Kragen", { form = "e", g = V(1.46, 0.7, 1.46), cf = CF(0, 0.88, 0), ton = 0.08 })
	w.setze("Brustlicht", { g = V(0.16, 0.5, 0.5), cf = CF(0, 0.36, -0.78) * Fo.VORN })
	w.setze("Lampenring", { g = V(0.16, 0.74, 0.74), cf = CF(0, 0.36, -0.74) * Fo.VORN, farbe = BLANK })
	w.setze("Tornister", { form = "z", g = V(1.3, 0.62, 0.62), cf = CF(0, 0.28, 0.9), farbe = MESSING, mat = M.Metal })
	-- Kopf: Kesselhaube mit Flansch, Schutzbrille, Mundgitter
	if not w.hut then
		Fo.kopf(w, "e", V(1.26, 1.24, 1.26), 0.08, { "Ohrfinne", "Ohrlicht" })
		w.setze("Helmkamm", { g = V(0.72, 1.24, 1.24), cf = CF(0, 1.3, 0) * Fo.STEHT })
	end
	w.n("kopf", "z", V(0.11, 1.42, 1.42), CF(0, 1.68, 0) * Fo.STEHT, BLANK, M.Metal)
	Fo.visier(w, "q", V(0.96, 0.36, 0.3), CF(0, 1.42, -0.5))
	Fo.augen(w, "z", V(0.14, 0.32, 0.32), 0.25, 1.43, -0.72)
	w.setze("Kinn", { g = V(0.62, 0.22, 0.2), cf = CF(0, 1.09, -0.55), ton = -0.35 })
	-- Schlot: kommt hinten links aus dem Tank, höher als der Kopf; unter einem Hut kürzer und schräg nach hinten, neben der Krempe
	local tank, oben = V(-0.44, 0.34, 0.9), if w.hut then V(-0.94, 1.5, 1.3) else V(-0.7, 2.42, 0.8)
	Fo.rohr(w, "brust", tank, oben, 0.38, RUSS, M.Metal)
	local rand = CFrame.lookAt(oben, tank)
	w.n("brust", "z", V(0.2, 0.58, 0.58), rand * Fo.VORN, BLANK, M.Metal)
	-- Schultern: halbe Kessel, außen dreht sich ein Zahnrad
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "e", g = V(0.74, 0.8, 0.94), cf = CF(1.04 * s, 0.76, 0) })
		Fo.zahnrad(w, "arm" .. q, CF(1.4 * s, 0.78, 0) * W(0, PI / 2, 0), 0.48, 0.12, if w.stufe >= 2 then 6 else 4, MESSING, BLANK, 1.1 * s)
	end)
	-- Arme und Beine: Kolben und dicke Zylinder
	Fo.stulpe(w, "z", V(0.44, 0.54, 0.54), 0.55, 0, MESSING)
	Fo.beine(w, { form = "z", g = V(0.5, 0.44, 0.44), z = 0.1, dreh = Fo.STEHT }, { form = "z", g = V(0.56, 0.58, 0.58), z = 0.08, dreh = Fo.STEHT }, { form = "e", g = V(0.64, 0.46, 0.7), y = 0.02 })
	w.teilchen("rauch", C(226, 232, 232), nil, 4)
	if w.stufe < 2 then return end
	w.n("brust", "z", V(0.12, 1.54, 1.54), CF(0, 0.82, 0) * Fo.STEHT, BLANK, M.Metal)
	w.n("brust", "z", V(0.12, 1.54, 1.54), CF(0, -0.14, 0) * Fo.STEHT, BLANK, M.Metal)
	w.n("brust", "z", V(0.06, 0.4, 0.4), rand * CF(0, 0, 0.09) * Fo.VORN, C(255, 120, 40), M.Neon)
	w.paar(function(s, q)
		w.n("kopf", "z", V(0.16, 0.48, 0.48), CF(0.25 * s, 1.43, -0.68) * Fo.VORN, MESSING, M.Metal) -- Brille
		w.n("schiene" .. q, "z", V(0.1, 0.66, 0.66), CF(0.38 * s, -1.42, -0.02) * Fo.STEHT, MESSING, M.Metal)
	end)
	-- Druckmesser rechts auf der Brust: Der Zeiger zittert und steigt beim Laufen
	local uhr = CF(0.5, 0.62, -0.6) * W(0.1, -0.7, 0)
	w.n("brust", "z", V(0.1, 0.42, 0.42), uhr * Fo.VORN, MESSING, M.Metal)
	w.n("brust", "z", V(0.12, 0.32, 0.32), uhr * Fo.VORN, C(246, 240, 224))
	local zeiger = w.zn("brust", "q", V(0.035, 0.16, 0.03), C(200, 30, 24))
	w.immer(function(t, v) w.stell(zeiger, uhr * CF(0, 0, -0.07) * W(0, 0, 1.1 - min(1.7, v * 0.1) + sin(t * 7) * 0.08 + sin(t * 1.3) * 0.25) * CF(0, 0.06, 0)) end)
	if w.stufe < 3 then return end
	if not w.hut then -- Handrad oben auf der Haube
		w.n("kopf", "z", V(0.34, 0.12, 0.12), CF(0, 2.08, 0) * Fo.STEHT, RUSS, M.Metal)
		w.n("kopf", "z", V(0.08, 0.5, 0.5), CF(0, 2.24, 0) * Fo.STEHT, GRUENSPAN, M.Metal)
	end
	Fo.kranz(w, "brust", 5, "k", V(0.09, 0.09, 0.09), CF(0, 0.82, 0), 0.77, 0, { MESSING }, M.Metal, -1.1, 1.1) -- Nieten im Band
	Fo.rohr(w, "brust", V(0.4, 0.3, 0.98), V(0.66, 0.98, 0.4), 0.16, GRUENSPAN)
end
BAU["Titan"] = function(w: Bauer)
	local STAHL, HELL, TIEF, GLUT = C(116, 128, 150), C(176, 188, 206), C(16, 18, 24), w.frei(C(255, 52, 48), 0.35)
	local PLATTE = M.DiamondPlate
	-- Kopf: flacher Klotz tief zwischen den Schultern, ein einziger roter Sehschlitz, in dem das Suchlicht wandert
	Fo.kopf(w, "q", V(1.02, 0.86, 1.0), -0.2, { "Ohrfinne", "Ohrlicht", "Ohr" })
	w.weg({ "Schulterlicht", "Brustplatte", "Ader", "Tornisterdeckel", "Finger", "Rippe" })
	if not w.hut then w.setze("Helmkamm", { form = "q", g = V(1.22, 0.24, 1.24), cf = CF(0, 1.76, -0.02), ton = 0.1 }) end
	w.setze("Stirn", { g = V(0.3, 0.34, 0.5), cf = CF(0, 1.78, -0.46), ton = 0.22 })
	w.setze("Wange", function(s) return { g = V(0.2, 0.62, 0.8), cf = CF(0.56 * s, 1.3, -0.26) * W(0, 0.1 * s, 0) } end)
	w.setze("Kinn", { g = V(0.86, 0.34, 0.36), cf = CF(0, 1.08, -0.48) * W(0.2, 0, 0) })
	Fo.visier(w, "q", V(0.98, 0.26, 0.3), CF(0, 1.45, -0.44))
	Fo.augen(w, "q", V(0.36, if w.hut then 0.15 else 0.1, 0.08), 0.21, 1.45, -0.6)
	w.setze("Kragen", { form = "q", g = V(1.5, 0.42, 1.16), cf = CF(0, 0.96, 0.1), ton = -0.15 })
	-- Schultern: drei schwere Schichten
	Fo.schultern(w, if w.stufe >= 2 then 3 else 2, "q", V(0.92, 0.32, 1.24), 1.2, 1.06, 0.14, { dx = 0.13, dy = 0.25, dn = 0.1, ton = 0.08, wechsel = -0.35, kante = STAHL })
	-- Brust: zwei schräge Panzertore, darunter Bauchplatten
	w.setze("Bauch", { form = "q", g = V(1.2, 1.1, 0.9) })
	w.paar(function(s, q)
		w.setze("Brust" .. q, { g = V(0.76, 0.74, 0.34), cf = CF(0.42 * s, 0.68, -0.52) * W(0.2, -0.3 * s, 0.06 * s), ton = 0.08 })
		w.setze("Faust" .. q, { form = "q", g = V(0.54, 0.5, 0.54), farbe = STAHL })
	end)
	w.setze("Brustlicht", { form = "z", g = V(0.16, 0.42, 0.42), cf = CF(0, 0.44, -0.86) * Fo.VORN })
	w.setze("Lampenring", { g = V(0.2, 0.62, 0.62), cf = CF(0, 0.44, -0.8) * Fo.VORN, farbe = HELL })
	w.setze("Schurz", { g = V(0.5, 0.5, 0.2), cf = CF(0, -0.88, -0.42), ton = 0.08 })
	-- Rücken: Kraftwerk mit zwei Kühltürmen
	w.setze("Tornister", { g = V(1.36, 1.06, 0.6), cf = CF(0, 0.5, 0.74), ton = -0.2 })
	w.setze("Auspuff", function(s) return { g = V(1.2, 0.46, 0.46), cf = CF(0.44 * s, 1.0, 0.94) * Fo.STEHT, farbe = STAHL } end)
	w.setze("Auspuffglut", function(s) return { g = V(0.06, 0.34, 0.34), cf = CF(0.44 * s, 1.6, 0.94) * Fo.STEHT, farbe = GLUT } end)
	-- Arme und Beine: Klötze, unten breiter
	Fo.stulpe(w, "q", V(0.66, 0.64, 0.6), 0.42, 0, HELL)
	Fo.beine(w, { form = "q", g = V(0.6, 0.6, 0.6), x = 0.02, z = 0.08 }, { form = "q", g = V(0.66, 0.72, 0.76), x = 0.05, z = 0.02 }, { form = "w", g = V(0.76, 0.34, 0.5), x = 0.05, z = -0.1 })
	w.paar(function(_, q) w.setze("Stiefel" .. q, { form = "q", g = V(0.8, 0.34, 1.02) }) end)
	w.setze("Knieplatte", function(s) return { form = "q", g = V(0.5, 0.34, 0.36), cf = CF(0.4 * s, -1.3, -0.3) * W(-0.2, 0, 0), farbe = STAHL } end)
	local licht = w.zn("kopf", "q", V(0.16, 0.13, 0.06), WEISS, M.Neon)
	w.immer(function(t) w.stell(licht, CF(sin(t * 2.4) * 0.34, 1.45, if w.hut then -0.74 else -0.64)) end)
	w.teilchen("rauch", C(150, 154, 166), nil, 3)
	for i = 0, 1 do w.n("brust", "q", V(0.78 - i * 0.1, 0.18, 0.3), CF(0, 0.06 - i * 0.21, -0.5 + i * 0.06), if i == 0 then STAHL else TIEF, PLATTE) end
	w.paar(function(s, q)
		w.l("huefte", "q", V(0.2, 0.5, 0.62), CF(0.7 * s, -0.84, 0) * W(0, 0, 0.18 * s), 0.08) -- Hüftplatten
		w.n("brust", "q", V(0.5, 0.42, 0.06), CF(0.45 * s, 0.7, -0.71) * W(0.2, -0.3 * s, 0.06 * s), STAHL, PLATTE)
	end)
	if w.stufe < 2 then return end
	w.paar(function(s, q)
		w.n("schiene" .. q, "q", V(0.74, 0.08, 0.8), CF(0.42 * s, -1.9, -0.08), STAHL, M.Metal)
		w.n("kopf", "q", V(0.08, 0.42, 0.08), CF(0.5 * s, 2.0, 0.42) * W(0.2, 0, 0), STAHL, M.Metal) -- Stummelantennen
		w.n("schiene" .. q, "q", V(0.12, 0.56, 0.06), CF(0.42 * s, -1.64, -0.39), HELL, M.Metal)
		w.n("brust", "q", V(0.44, 0.5, 0.06), CF(0.36 * s, 0.66, 1.05), STAHL, PLATTE)
	end)
	if w.stufe < 3 then return end
	local glut = {}
	w.paar(function(s, q)
		for i = -1, 1 do table.insert(glut, w.n("arm" .. q, "q", V(0.5, 0.05, 0.12), CF(1.18 * s, 1.24, 0.34 * i) * W(0, 0, -0.14 * s), GLUT, M.Neon)) end -- Lüftungsschlitze
		table.insert(glut, w.n("brust", "q", V(0.44, 0.06, 0.05), CF(0.36 * s, 0.28, 1.06), GLUT, M.Neon))
	end)
	Werk.pulsen(w, glut, GLUT:Lerp(C(20, 6, 8), 0.55), GLUT:Lerp(WEISS, 0.12), 2.2, 0.5)
end
BAU["Smaragdgarde"] = function(w: Bauer)
	local A, B, GOLDEN = w.frei(C(24, 176, 96), 0.1), w.frei(C(120, 255, 176), 0.5), C(228, 188, 92)
	local S1, S2 = w.frei(C(10, 96, 54), 0), w.frei(C(26, 146, 84), 0.26)
	w.weg(MECHANIK)
	w.weg({ "Brustplatte", "Kolben", "Beinlicht", "Ohr", "Tornisterdeckel" })
	-- Kopf: schmaler Helm mit Mittelspitze, darauf ein verzweigtes Geweih aus Kristall
	if not w.hut then
		Fo.kopf(w, "e", V(1.08, 1.4, 1.16), 0.12, { "Ohrfinne", "Ohrlicht" })
		w.setze("Helmkamm", { form = "c", g = V(0.62, 1.0, 0.5), cf = CF(0, 2.06, -0.16) * W(-0.12, 0, 0), ton = 0.2 })
		w.setze("Stirn", { form = "c", g = V(0.9, 0.5, 0.16), cf = CF(0, 1.76, -0.54) * W(0.22, 0, 0), farbe = GOLDEN, mat = M.Foil })
		w.setze("Wange", function(s) return { form = "e", g = V(0.18, 0.86, 0.5), cf = CF(0.48 * s, 1.2, -0.3) * W(0.3, 0, 0), ton = 0.2 } end)
		w.setze("Kinn", { form = "c", g = V(0.46, 0.42, 0.22), cf = CF(0, 0.98, -0.5) * W(PI, 0, 0) })
		w.paar(function(s)
			Fo.rohr(w, "kopf", V(0.34 * s, 1.72, 0.06), V(0.92 * s, 2.36, 0.24), 0.17, A, M.Glass)
			Fo.rohr(w, "kopf", V(0.9 * s, 2.32, 0.22), V(0.98 * s, 3.08, 0.12), 0.13, A, M.Glass)
			if w.stufe >= 2 then Fo.rohr(w, "kopf", V(0.86 * s, 2.3, 0.22), V(1.44 * s, 2.7, 0.2), 0.11, B, M.Neon) end
			if w.stufe >= 3 then
				Fo.rohr(w, "kopf", V(0.62 * s, 2.02, 0.15), V(0.5 * s, 2.62, 0.0), 0.1, B, M.Neon)
				Fo.rohr(w, "kopf", V(0.94 * s, 2.72, 0.17), V(1.26 * s, 3.1, 0.1), 0.09, B, M.Neon)
			end
		end)
	end
	Fo.augen(w, "e", V(0.32, 0.15, 0.1), 0.23, 1.44, -0.67, 0.28)
	-- Schultern: je drei Blätter übereinander, die Spitzen nach oben außen
	local blatt: { any } = {}
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "e", g = V(0.6, 0.6, 0.8), cf = CF(1.0 * s, 0.72, 0), ton = -0.1 })
		for i = 1, if w.stufe >= 2 then 3 else 2 do
			local lang = 1.5 - i * 0.2
			table.insert(blatt, { w.zn("arm" .. q, "c", V(0.3, lang, 1.06 - i * 0.12), if i == 2 then S2 else S1, M.SmoothPlastic), CF((0.92 + i * 0.12) * s, 0.96 - i * 0.2, 0), CF(0, lang / 2, 0), s, i })
		end
	end)
	w.immer(function(t) for _, e in blatt do w.stell(e[1], e[2] * W(0, 0, -(0.02 + e[5] * 0.34 + sin(t * 1.5 - e[5] * 0.6) * 0.05) * e[4]) * e[3]) end end)
	-- Rücken: Köcher mit Kristallstäben
	w.setze("Tornister", { form = "z", g = V(1.3, 0.62, 0.62), cf = CF(0.1, 0.36, 0.84) * W(0, 0, 0.42) * Fo.STEHT, ton = 0.1 })
	for i = 1, if w.stufe >= 2 then 3 else 1 do
		local k = i - 2
		w.n("brust", "q", V(0.13, 1.3, 0.13), CF(0.1, 0.36, 0.84) * W(0, 0, 0.42) * CF(0.15 * k, 0.8 + 0.12 * (i % 2), 0.09 * (i % 2)) * KANT, if i == 2 then A else B, if i == 2 then M.Glass else M.Neon)
	end
	-- Rumpf: schmal, Blattpanzer
	w.setze("Bauch", { g = V(1.34, 1.42, 1.08), ton = 0 })
	w.paar(function(s, q) w.setze("Brust" .. q, { form = "c", g = V(0.62, 1.1, 0.2), cf = CF(0.36 * s, 0.6, -0.48) * W(0.1, -0.45 * s, 2.7 * s), ton = 0.2 }) end)
	w.setze("Schurz", { form = "c", g = V(0.5, 0.9, 0.14), cf = CF(0, -1.0, -0.42) * W(PI + 0.12, 0, 0), ton = 0.2 })
	w.setze("Lampenring", { farbe = GOLDEN, mat = M.Foil })
	-- Arme und Beine: lange schmale Blätter
	w.paar(function(s, q) w.setze("Armschiene" .. q, { form = "c", g = V(0.5, 1.2, 0.34), cf = Fo.unterarm(s, 0.15) * CF(0, 0.1, 0) * W(PI / 2, 0, 0), ton = 0.2 }) end)
	Fo.beine(w, { form = "e", g = V(0.44, 0.72, 0.46), z = 0.1, ton = 0 }, { form = "c", g = V(0.52, 1.16, 0.3), z = -0.08, y = 0.16, ton = 0.2 }, { form = "c", g = V(0.48, 0.8, 0.3), z = -0.16, dreh = W(-PI / 2, 0, 0), ton = 0.1 })
	w.weg({ "Knieplatte" })
	faerben(w, S2, { "BrustL", "BrustR", "Schurz", "SchieneL", "SchieneR", "ArmschieneL", "ArmschieneR", "Wange", "Helmkamm", "Kragen" })
	faerben(w, S1, { "PanzerL", "PanzerR", "SchenkelL", "SchenkelR", "Stiefelkappe", "Kinn", "Kuppel", "Tornister" })
	w.teilchen("funke", B, A, 6)
	w.leuchten(C(110, 255, 170))
	if w.stufe < 2 then return end
	-- Blattadern: leuchten nacheinander; Goldranken um den Stein
	local adern: { any } = {}
	w.paar(function(s, q)
		table.insert(adern, w.n("schiene" .. q, "q", V(0.045, 0.76, 0.05), CF(0.37 * s, -1.56, -0.32) * W(0.12, 0, 0), B, M.Neon))
		table.insert(adern, w.n("brust", "q", V(0.045, 0.62, 0.05), CF(0.4 * s, 0.68, -0.6) * W(0.1, -0.45 * s, -0.42 * s), B, M.Neon))
		Fo.rohr(w, "brust", V(0.18 * s, 0.22, -0.66), V(0.44 * s, -0.12, -0.52), 0.07, GOLDEN, M.Foil)
	end)
	if w.stufe >= 3 then
		w.paar(function(s, q)
			Fo.rohr(w, "brust", V(0.2 * s, 0.66, -0.66), V(0.14 * s, 1.0, -0.56), 0.07, GOLDEN, M.Foil)
			w.n("brust", "k", V(0.13, 0.13, 0.13), CF(0.45 * s, -0.13, -0.51), B, M.Neon)
			w.n("schiene" .. q, "k", V(0.24, 0.24, 0.24), CF(0.37 * s, -1.3, -0.26), GOLDEN, M.Foil)
			w.n("huefte", "c", V(0.46, 0.8, 0.12), CF(0.5 * s, -0.98, -0.2) * W(PI + 0.1, 0, 0.3 * s), S1, M.SmoothPlastic)
			w.n("hand" .. q, "z", V(0.08, 0.5, 0.5), Fo.unterarm(s, 0.55) * Fo.VORN, GOLDEN, M.Foil)
		end)
		table.insert(adern, w.n("huefte", "q", V(0.045, 0.6, 0.05), CF(0, -0.9, -0.5) * W(0.12, 0, 0), B, M.Neon))
		for i = 0, 1 do w.n("brust", "z", V(0.1, 0.68, 0.68), CF(0.1, 0.36, 0.84) * W(0, 0, 0.42) * CF(0, 0.57 - i * 0.9, 0) * Fo.STEHT, GOLDEN, M.Foil) end
	end
	gleiten(adern, A, WEISS:Lerp(B, 0.4), 4, w)
end
BAU["Saphirkern"] = function(w: Bauer)
	local TIEF, HELL, EISEN = w.frei(C(34, 92, 226), 0.05), C(140, 208, 255), C(150, 170, 204)
	local S1, S2 = w.frei(C(20, 58, 160), 0), w.frei(C(44, 104, 226), 0.2)
	w.weg(MECHANIK)
	w.weg({ "Wange", "Stirn", "Kinn", "Ohr", "Kolben", "Beinlicht", "Tornisterdeckel", "Knieplatte", "Brustplatte", "Schnalle" })
	-- Kopf: ein geschliffener Kristall, senkrecht gespalten; im Spalt blaues Licht
	if not w.hut then
		Fo.kopf(w, "q", V(0.9, 0.9, 1.0), -0.3, { "Ohrfinne", "Ohrlicht" })
		w.setze("Helmkamm", { form = "q", g = V(0.1, 1.24, 1.22), cf = CF(0, 1.5, 0.05), ton = 0 })
		w.paar(function(s)
			w.n("kopf", "q", V(0.48, 1.0, 1.14), CF(0.32 * s, 1.42, 0.05) * W(0, 0, -0.1 * s), S1, w.stoff, w.durch, w.glanz)
			if w.stufe >= 2 then w.n("kopf", "w", V(1.1, 0.36, 0.42), CF(0.27 * s, 2.06, 0.05) * W(0, PI / 2 * -s, 0), S2, w.stoff, w.durch, w.glanz) end -- Schliff oben
		end)
		if not w.team then w.setze("Helmkamm", { farbe = w.licht1, mat = M.Neon, glanz = 0 }) end
		Fo.visier(w, "q", V(1.0, 0.32, 0.24), CF(0, 1.44, -0.48))
		Fo.augen(w, "q", V(0.28, 0.2, 0.1), 0.26, 1.44, -0.62, -0.3)
	end
	Fo.kantig(w, { rumpf = V(1.02, 1.2, 0.76), huefte = V(0.84, 0.36, 0.6), schenkel = V(0.56, 0.7, 0.56), schiene = V(0.46, 0.6, 0.44), fuss = V(0.54, 0.32, 0.92), arm = V(0.48, 0.46, 0.7), faust = 0.4, gelenk = C(24, 44, 96), mat = M.Metal, raute = true })
	-- Schultern: abgelöste Kristallsplitter, dazwischen bleibt eine Lücke; sie schweben auf und ab
	local halb: { any } = {}
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "q", g = V(0.42, 0.5, 0.5), cf = CF(0.9 * s, 0.68, 0) * W(PI / 4, 0, 0), ton = -0.2 })
		table.insert(halb, { w.zn("arm" .. q, "q", V(0.42, 0.84, 0.84), S2, M.Glass, 0.05), CF(1.56 * s, 0.98, 0) * W(0, 0, -0.5 * s) * W(PI / 4, 0, 0), s })
		if w.stufe >= 2 then table.insert(halb, { w.zn("arm" .. q, "q", V(0.06, 0.62, 0.62), HELL, M.Neon), CF(1.3 * s, 0.84, 0) * W(0, 0, -0.5 * s) * W(PI / 4, 0, 0), s }) end
	end)
	w.immer(function(t) for _, e in halb do w.stell(e[1], CF(0, sin(t * 1.6 + e[3]) * 0.07, 0) * e[2]) end end)
	-- Rumpf: offener Brustkorb, darin der Kern, gehalten von vier Klammern
	w.setze("Bauch", { ton = -0.45 })
	w.setze("Lampenring", { form = "q", g = V(0.1, 0.8, 0.8), cf = CF(0, 0.42, -0.38) * Fo.VORN * W(PI / 4, 0, 0), farbe = EISEN })
	w.setze("Brustlicht", { form = "q", g = V(0.5, 0.5, 0.5), cf = CF(0, 0.42, -0.46) * ECK })
	w.paar(function(s, q)
		w.setze("Brust" .. q, { form = "q", g = V(0.26, 1.24, 0.8), cf = CF(0.64 * s, 0.5, -0.16) * W(0, 0.3 * s, 0.1 * s), ton = 0.1 })
		for _, y in { 1, -1 } do
			if w.stufe < 2 then continue end
			w.n("brust", "q", V(0.46, 0.13, 0.2), CF(0.46 * s, 0.42 + 0.34 * y, -0.66) * W(0, -0.6 * s, 0.7 * s * y), EISEN, M.Metal)
		end
	end)
	w.setze("Tornister", { form = "q", g = V(0.66, 0.66, 0.4), cf = CF(0, 0.5, 0.56) * W(0, 0, PI / 4), ton = 0 })
	-- Zwei schwebende Sicheln aus Saphir, links und rechts, oben und unten spitz: Zwischen ihnen hängt der Kern
	local sichel: { any } = {}
	local n = if w.stufe >= 3 then 7 elseif w.stufe == 2 then 5 else 3
	local R, WEIT = 1.72, if n == 3 then 0.94 else 1.12
	for i = 1, n do
		local h = (i - (n + 1) / 2) / ((n - 1) / 2) -- −1 unten, 0 Mitte, 1 oben
		local lang = 2 * WEIT / (n - 1) * R
		local spitze = abs(h) > 0.99
		local breit = 0.62 - (if n == 3 then 0.2 else 0.44) * h * h * (if spitze then 0.9 else 1)
		local hell = h == 0
		for _, s in { -1, 1 } do
			local z = w.zn("brust", if spitze then "w" else "q", V(if spitze then breit * 1.25 else breit, lang * (if n == 3 then (if spitze then 1.12 else 0.94) elseif spitze then 1.5 else 1.08), if hell then 0.24 else 0.15 + 0.045 * (i % 2)), if hell then HELL elseif i % 2 == 0 then S2 else TIEF, if hell then M.Neon else M.Glass)
			table.insert(sichel, { z, W(0, 0, if s > 0 then h * WEIT else PI - h * WEIT) * CF(R, 0, 0) * (if h * s < 0 then W(PI, 0, 0) else CF()) * CF(0, if spitze and n > 3 then lang * 0.12 else 0, 0), s })
		end
	end
	w.immer(function(t)
		for _, s in { -1, 1 } do
			local lage = CF(0.06 * s, 0.98 + sin(t * 1.3 + s) * 0.08, 0.62) * W(0, -0.32 * s + sin(t * 0.8) * 0.1 * s, sin(t * 1.1 + s) * 0.04)
			for _, e in sichel do if e[3] == s then w.stell(e[1], lage * e[2]) end end
		end
	end)
	-- Arme und Beine: unter den Knien schweben Segmente mit Lichtspalten
	w.weg({ "SchienbeinL", "SchienbeinR" })
	w.paar(function(s, q) w.setze("Schiene" .. q, { form = "q", g = V(0.4, 0.24, 0.4), cf = CF(0.37 * s, -1.62, 0) * W(0, PI / 4, 0), ton = 0.12 }) end)
	w.setze("Stiefelkappe", function(s) return { form = "w", g = V(0.5, 0.36, 0.7), cf = CF(0.37 * s, -2.02, -0.26), ton = 0.12 } end)
	faerben(w, S2, { "BrustL", "BrustR", "ArmschieneL", "ArmschieneR", "SchieneL", "SchieneR", "Stiefelkappe" })
	faerben(w, S1, { "PanzerL", "PanzerR", "SchenkelL", "SchenkelR", "Tornister", "Kragen", "Schurz" })
	w.leuchten(C(130, 200, 255), 1.2)
	w.teilchen("funke", HELL, C(60, 130, 255), 6)
	if w.stufe < 2 then return end
	local licht: { any } = {}
	w.paar(function(_, q)
		local s = if q == "L" then -1 else 1
		for i = 0, if w.stufe >= 3 then 1 else 0 do table.insert(licht, w.n("schiene" .. q, "q", V(0.36, 0.05, 0.36), CF(0.37 * s, -1.43 - 0.39 * i, 0) * W(0, PI / 4, 0), HELL, M.Neon)) end
	end)
	if w.stufe < 3 then return end
	w.paar(function(s, q)
		table.insert(licht, w.n("schenkel" .. q, "q", V(0.05, 0.3, 0.3), CF(0.65 * s, -1.02, 0) * W(PI / 4, 0, 0), HELL, M.Neon))
		table.insert(licht, w.n("hand" .. q, "q", V(0.53, 0.51, 0.05), Fo.unterarm(s, 0.5) * CF(0, 0.04, 0), HELL, M.Neon))
		table.insert(licht, w.n("brust", "q", V(0.05, 0.7, 0.06), CF(0.24 * s, 0.52, 0.89) * W(0, 0.3 * s, 0.16 * s), HELL, M.Neon))
	end)
	-- kleine Kristalle wachsen aus Unterarm, Knie und Rücken
	w.paar(function(s, q)
		Fo.klinge(w, "hand" .. q, V(1.3 * s, -0.12, -0.3), V(1.5 * s, 0.1, 0.34), V(0, 1, 0), 0.2, 0.16, S2, w.stoff)
		Fo.klinge(w, "schiene" .. q, V(0.4 * s, -1.4, -0.24), V(0.46 * s, -1.02, -0.52), V(0, 0, -1), 0.24, 0.2, S2, w.stoff)
		Fo.klinge(w, "brust", V(0.3 * s, 0.76, 0.6), V(0.6 * s, 1.3, 1.0), V(0, 0, 1), 0.3, 0.2, S2, w.stoff)
	end)
	w.n("brust", "q", V(0.24, 0.24, 0.24), CF(0, 0.5, 0.78) * ECK, EISEN, M.Metal)
	Werk.pulsen(w, licht, TIEF:Lerp(HELL, 0.35), WEISS:Lerp(HELL, 0.5), 2.2, 0.7)
end
BAU["Amethystmantel"] = function(w: Bauer)
	local A, B, SPANGE = w.frei(C(146, 66, 226), 0.2), C(228, 176, 255), C(226, 196, 120)
	local STOFF, SAMT, HELLER = w.frei(C(84, 34, 146), 0), w.frei(C(62, 22, 112), -0.14), w.frei(C(120, 62, 190), 0.2)
	w.weg(MECHANIK)
	w.weg({ "Wange", "Ohr", "Kinn", "Kolben", "Beinlicht", "Tornister", "Tornisterdeckel", "Brustplatte", "Schurz", "Schnalle" })
	-- Kopf: Kapuze mit langer Spitze nach hinten, das Gesicht liegt im Schatten
	if not w.hut then
		Fo.kopf(w, "e", V(1.04, 1.16, 1.1), -0.4, { "Ohrfinne", "Ohrlicht" })
		w.setze("Helmkamm", { form = "e", g = V(1.42, 1.52, 1.34), cf = CF(0, 1.48, 0.14), ton = 0.1 })
		w.n("kopf", "c", V(1.24, 1.5, 1.14), CF(0, 1.9, 0.78) * W(1.05, 0, 0), STOFF, M.Leather)
		w.setze("Stirn", { form = "e", g = V(1.22, 0.3, 0.8), cf = CF(0, 1.82, -0.36) * W(-0.3, 0, 0), ton = 0.2 })
		Fo.visier(w, "e", V(1.02, 0.84, 0.5), CF(0, 1.38, -0.4))
		Fo.augen(w, "e", V(0.3, 0.15, 0.1), 0.22, 1.44, -0.66, -0.2)
	end
	-- Stehkragen: hoch bis über die Ohren, vorn offen
	local kn = if w.stufe >= 2 then 5 else 3
	for i = 1, kn do
		local a = PI + (i - (kn + 1) / 2) * (if kn == 5 then 0.62 else 1.0)
		w.n("brust", "q", V(if kn == 5 then 0.66 else 0.98, 1.0, 0.1), CF(0, 1.32 - 0.05 * abs(i - (kn + 1) / 2), 0.02) * W(0, -a, 0) * CF(0, 0, -0.84) * W(-0.24, 0, 0), if i % 2 == 0 then STOFF else SAMT, M.Leather)
	end
	-- Mantel: Bahnen rundum, unten weit ausgestellt; sie wehen nacheinander, vorn bleibt ein Spalt
	w.setze("Bauch", { form = "e", g = V(1.6, 1.6, 1.24), ton = 0 })
	w.setze("Guertelring", { g = V(0.2, 1.12, 1.12), farbe = SPANGE })
	w.setze("Taille", { form = "e", g = V(0.9, 1.16, 1.0), farbe = SAMT, mat = M.Leather })
	w.weg({ "Balg" })
	local bahnen: { any } = {}
	local n = if w.stufe >= 2 then 8 else 4
	for i = 1, n do
		local a = 0.42 + (i - 0.5) / n * (2 * PI - 0.84)
		local z = w.zn("huefte", "q", V(if n == 8 then 0.98 else 1.5, 1.72, 0.09), if i % 2 == 0 then STOFF else SAMT, M.Leather)
		table.insert(bahnen, { z, CF(0, -0.44, 0) * W(0, -a, 0) * CF(0, 0, -0.46), i, math.cos(a), if w.stufe >= 3 then w.zn("huefte", "q", V(0.92, 0.1, 0.13), A, M.Neon) else nil })
	end
	w.immer(function(t, v)
		for _, e in bahnen do
			local k: number, c: number = e[3], e[4]
			local cf = e[2] * W(0.4 + (k % 2) * 0.05 + sin(t * 1.7 - k * 0.9) * 0.05 + min(0.3, v * 0.022) * max(0, -c), 0, 0)
			w.stell(e[1], cf * CF(0, -0.86, 0))
			if e[5] then w.stell(e[5], cf * CF(0, -1.66, 0)) end
		end
	end)
	-- Schultern: kurze dicke Kristallbüschel
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "e", g = V(0.92, 0.6, 1.12), cf = CF(1.0 * s, 0.82, 0) * W(0, 0, -0.3 * s), ton = 0.1 })
		for i = 1, if w.stufe >= 2 then 3 else 1 do
			w.n("arm" .. q, "q", V(0.32 - i * 0.03, 0.86 - i * 0.12, 0.32 - i * 0.03), CF((1.0 + (if i == 1 then 0.12 else 0)) * s, 0.96, (if i == 1 then 0 elseif i == 2 then -0.28 else 0.3)) * W(if i == 1 then 0 elseif i == 2 then -0.5 else 0.5, 0, -0.42 * s) * CF(0, 0.28, 0) * KANT, if i == 1 then B else A, if i == 1 then M.Neon else M.Glass)
		end
	end)
	-- Brust: Aufschläge und Spange
	w.paar(function(s, q) w.setze("Brust" .. q, { form = "q", g = V(0.42, 1.2, 0.12), cf = CF(0.34 * s, 0.48, -0.56) * W(0.02, -0.4 * s, 0.24 * s), ton = 0.26 }) end)
	w.setze("Lampenring", { farbe = SPANGE, mat = M.Foil })
	w.paar(function(s, q) w.setze("Armschiene" .. q, { form = "c", g = V(0.66, 1.2, 0.66), cf = Fo.unterarm(s, 0.2) * W(PI / 2, 0, 0) }) end)
	Fo.beine(w, nil, nil, { form = "c", g = V(0.48, 0.8, 0.32), z = -0.2, dreh = W(-PI / 2, 0, 0), ton = 0.2 })
	faerben(w, STOFF, { "Helmkamm", "PanzerL", "PanzerR", "ArmschieneL", "ArmschieneR", "Bauch" })
	faerben(w, HELLER, { "BrustL", "BrustR", "Stirn", "Kragen", "Stiefelkappe" })
	w.teilchen("funke", B, LILA, 7)
	w.leuchten(C(200, 120, 255))
	if w.stufe < 2 then return end
	w.n("brust", "q", V(0.9, 0.3, 0.14), CF(0, 0.1, 0.66), SPANGE, M.Foil)
	if w.stufe < 3 then return end
	local splitter: { any } = {}
	w.paar(function(s, q)
		table.insert(splitter, w.n("brust", "q", V(0.16, 0.42, 0.16), CF(0.3 * s, 0.86, 0.7) * W(0.3, 0, -0.5 * s) * KANT, A, M.Neon))
		table.insert(splitter, w.n("brust", "q", V(0.05, 1.1, 0.06), CF(0.16 * s, 0.46, -0.64) * W(0.02, -0.4 * s, 0.24 * s), B, M.Neon))
		w.n("hand" .. q, "z", V(0.09, 0.7, 0.7), Fo.unterarm(s, 0.2) * CF(0, 0, -0.53) * Fo.VORN, SPANGE, M.Foil)
	end)
	table.insert(splitter, w.n("brust", "q", V(0.24, 0.24, 0.24), CF(0, 0.1, 0.74) * ECK, B, M.Neon))
	Werk.pulsen(w, splitter, A, WEISS:Lerp(B, 0.6), 2.0, 1.1)
end
BAU["Rubinfürst"] = function(w: Bauer)
	local GOLDEN, PELZ, TUPF, STEIN, TUCH = C(255, 204, 92), C(240, 232, 220), C(44, 28, 30), C(255, 52, 84), w.frei(C(150, 14, 38), 0)
	local HELLER = w.frei(C(196, 28, 56), 0.2)
	w.weg(MECHANIK)
	w.weg({ "Wange", "Ohr", "Kolben", "Beinlicht", "Brustplatte" })
	local steine: { any } = {}
	-- Kopf: hohe Krone mit fünf Zacken auf geschliffenem Reif, Bart aus Rubinstäben
	if not w.hut then
		Fo.kopf(w, "q", V(1.06, 0.96, 1.02), 0.12, { "Ohrfinne", "Ohrlicht" })
		w.setze("Helmkamm", { form = "q", g = V(1.06, 0.34, 1.06), cf = CF(0, 1.98, 0), farbe = GOLDEN, mat = M.Foil })
		w.setze("Stirn", { form = "q", g = V(1.02, 0.3, 1.02), cf = CF(0, 1.98, 0) * W(0, PI / 4, 0), farbe = GOLDEN, mat = M.Foil })
		for i = 0, 4 do
			local cf = CF(0, 2.1, 0) * W(0, -i * 2 * PI / 5, 0) * CF(0, 0, -0.55) * W(-0.16, 0, 0)
			if w.stufe >= 3 then
				Fo.zacke(w, "kopf", cf, 0.44, if i == 0 then 0.8 else 0.64, 0.12, GOLDEN, M.Foil)
				table.insert(steine, w.n("kopf", "q", V(0.15, 0.15, 0.15), cf * CF(0, 0.16, -0.05) * W(0, 0, PI / 4), STEIN, M.Neon))
			else w.n("kopf", "q", V(0.38, 0.38, 0.12), cf * CF(0, 0.1, 0) * W(0, 0, PI / 4), GOLDEN, M.Foil, nil, 0.2) end
		end
	end
	Fo.visier(w, "q", V(0.9, 0.3, 0.2), CF(0, 1.5, -0.48))
	Fo.augen(w, "q", V(0.32, 0.15, 0.1), 0.24, 1.5, -0.61, -0.3)
	w.setze("Kinn", { form = "q", g = V(0.7, 0.2, 0.3), cf = CF(0, 1.16, -0.5), ton = 0.25 })
	for i = -2, 2 do
		if abs(i) == 1 and w.stufe < 3 or w.stufe < 2 then continue end
		local lang = 0.62 - 0.1 * abs(i)
		Fo.klinge(w, "kopf", V(0.15 * i, 1.12, -0.6 + 0.03 * abs(i)), V(0.17 * i, 1.12 - lang, -0.76 + 0.05 * abs(i)), V(0, 0, -1), 0.2, 0.15, if i % 2 == 0 then w.frei(C(214, 26, 56), 0.3) else w.frei(C(255, 96, 122), 0.5), M.Glass)
	end
	Fo.kantig(w, { rumpf = V(1.36, 1.2, 1.04), huefte = V(0.96, 0.42, 0.7), schenkel = V(0.66, 0.66, 0.64), schiene = V(0.48, 0.66, 0.44), fuss = V(0.56, 0.34, 0.92), arm = V(0.5, 0.48, 0.66), faust = 0.44, gelenk = C(96, 14, 30), mat = M.Metal, raute = true })
	-- Pelzkragen: zottige Lagen, unten in Spitzen geschnitten
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "q", g = V(1.0, 0.4, 1.2), cf = CF(1.04 * s, 0.94, 0) * W(0, 0, -0.32 * s), farbe = PELZ, mat = M.Leather, glanz = 0 })
		if w.stufe >= 2 then
			w.n("brust", "q", V(0.8, 0.4, 0.5), CF(0.38 * s, 1.02, 0.5) * W(0.3, 0.24 * s, 0), PELZ, M.Leather)
			w.n("brust", "w", V(0.5, 0.34, 0.6), CF(0.5 * s, 0.98, -0.4) * W(-0.1, 0.5 * s, 0), PELZ, M.Leather)
		end
	end)
	if w.stufe < 2 then w.n("brust", "q", V(1.5, 0.4, 0.5), CF(0, 1.0, 0.5) * W(0.3, 0, 0), PELZ, M.Leather) end
	-- Rücken: kurzer Königsmantel, quer dahinter das Zepter
	w.setze("Tornisterdeckel", { g = V(0.3, 0.22, 0.56), cf = CF(0.2, 1.03, 0.98), farbe = GOLDEN, mat = M.Foil })
	w.setze("Tornister", { g = V(1.0, 0.8, 0.4), cf = CF(0, 0.44, 0.6), ton = 0.1 })
	-- schmale Bahnen im Bogen um den Rücken, nach unten weiter; jede schwingt für sich
	local bahnen, breit = if w.stufe >= 2 then 4 else 2, if w.stufe >= 2 then 0.48 else 0.84
	for i = 1, bahnen do
		local k = i - (bahnen + 1) / 2
		local ton = TUCH:Lerp(SCHWARZ, 0.22 * (i % 2))
		local bahn: { Fo.Glied } = { { form = "q", g = V(breit, 1.12, 0.09), farbe = ton, mat = M.Leather } }
		if w.stufe >= 3 then 
			bahn[1].g = V(breit, 0.54, 0.09)
			table.insert(bahn, { form = "q", g = V(breit + 0.03, 0.54, 0.1), farbe = ton, mat = M.Leather })
			table.insert(bahn, { form = "q", g = V(breit + 0.04, 0.1, 0.12), farbe = GOLDEN, mat = M.Foil })
		end
		Fo.kette(w, "brust", CF(k * breit * 0.9, 0.88, 0.94 - abs(k) * 0.12) * W(0, k * 0.24, 0) * W(-0.14, 0, k * 0.09), bahn, { schwung = 0.05, wind = 0.02, tempo = 1.8, versatz = i * 0.5 })
	end
	-- mit Hut liegt das Zepter flacher, unter der Krempe
	local z1, z2 = V(-0.9, -0.5, 1.3), if w.hut then V(1.5, 1.16, 1.24) else V(1.0, 2.1, 1.16)
	local knauf = z2 + (z2 - z1).Unit * 0.2
	Fo.rohr(w, "brust", z1, z2, 0.14, GOLDEN, M.Foil)
	w.n("brust", "q", V(0.38, 0.38, 0.38), CF(knauf) * ECK, STEIN, M.Glass, nil, 0.2)
	-- Rumpf: geschliffene Platten, goldene Fassung ums Licht
	w.setze("Bauch", { ton = 0.12 })
	w.paar(function(s, q)
		w.setze("Brust" .. q, { form = "q", g = V(0.6, 0.86, 0.2), cf = CF(0.31 * s, 0.5, -0.52) * W(0.08, -0.26 * s, 0), ton = 0.2 })
		w.setze("Faust" .. q, { farbe = GOLDEN, mat = M.Foil })
	end)
	w.setze("Lampenring", { form = "q", g = V(0.14, 0.5, 0.5), cf = CF(0, 0.42, -0.66) * Fo.VORN * W(PI / 4, 0, 0), farbe = GOLDEN, mat = M.Foil })
	w.setze("Brustlicht", { form = "q", g = V(0.16, 0.34, 0.34), cf = CF(0, 0.42, -0.7) * Fo.VORN * W(PI / 4, 0, 0) })
	w.setze("Guertelring", { farbe = GOLDEN, mat = M.Foil })
	w.setze("Knieplatte", { farbe = GOLDEN, mat = M.Foil })
	w.setze("Schurz", { form = "w", g = V(0.5, 0.5, 0.2), cf = CF(0, -0.84, -0.4) * W(0, 0, PI), farbe = HELLER })
	faerben(w, HELLER, { "Bauch", "BrustL", "BrustR", "SchenkelL", "SchenkelR", "SchieneL", "SchieneR", "ArmschieneL", "ArmschieneR", "Stiefelkappe", "Kragen" })
	faerben(w, HELLER, { "Kinn" })
	faerben(w, TUCH, { "Kuppel", "Tornister" })
	w.teilchen("funke", C(255, 130, 150), C(255, 211, 106), 6)
	w.leuchten(C(255, 90, 110))
	if w.stufe < 2 then return end
	-- Troddeln unter dem Pelz
	w.paar(function(s, q)
		Fo.kette(w, "arm" .. q, CF(1.36 * s, 0.56, -0.3), { { form = "q", g = V(0.06, 0.24, 0.06), farbe = GOLDEN, mat = M.Foil }, { form = "w", g = V(0.2, 0.34, 0.2), farbe = GOLDEN, mat = M.Foil } }, { schwung = 0.12, seit = 0.1, wind = 0.03, tempo = 2.6, versatz = s })
		w.n("schiene" .. q, "q", V(0.54, 0.1, 0.56), CF(0.37 * s, -1.5, -0.04), GOLDEN, M.Foil, nil, 0.2)
	end)
	if w.stufe < 3 then return end
	-- Tupfen im Pelz, Schärpe
	w.paar(function(s, q)
		w.n("arm" .. q, "q", V(0.2, 0.05, 0.1), CF(1.2 * s, 1.09, -0.3) * W(0, 0, -0.32 * s), TUPF, M.Leather)
	end)
	Fo.rohr(w, "brust", z1:Lerp(z2, 0.92), z1:Lerp(z2, 0.97), 0.3, GOLDEN, M.Foil)
	table.insert(steine, w.n("huefte", "q", V(0.17, 0.17, 0.17), CF(0, -0.56, -0.58) * ECK, STEIN, M.Neon))
	w.n("brust", "q", V(0.2, 1.16, 0.08), CF(-0.38, 0.4, -0.63) * W(0, 0.25, -0.5), GOLDEN, M.Leather)
	gleiten(steine, C(190, 20, 50), WEISS:Lerp(STEIN, 0.4), 5, w)
end
BAU["Diamant"] = function(w: Bauer)
	local A, B, TIEF = C(244, 253, 255), C(150, 226, 255), C(84, 168, 224)
	local function stein(i: number): Color3 return w.frei(if i % 3 == 0 then A elseif i % 3 == 1 then B else TIEF, 0.5 - (i % 3) * 0.3) end
	w.weg(MECHANIK)
	w.weg({ "Wange", "Ohr", "Brustplatte", "Kolben", "Beinlicht" })
	local funkel: { any } = {}
	-- Kopf: ein geschliffener Stein – unten spitz, darüber zwei achteckige Stufen und die flache Tafel
	if not w.hut then
		Fo.kopf(w, "e", V(0.9, 0.86, 0.9), -0.2, { "Helmkamm", "Ohrfinne", "Ohrlicht", "Stirn", "Kinn" })
		w.n("kopf", "c", V(1.96, 1.16, 1.96), CF(0, 1.27, 0) * W(PI, 0, 0), w.frei(C(120, 200, 240), -0.1), M.Glass, 0.04, 0.2)
		for i = 0, 1 do w.n("kopf", "q", V(1.5, 0.2, 1.5), CF(0, 1.89 + 0.03 * i, 0) * W(0, PI / 8 + i * PI / 4, 0), w.frei(if i == 0 then A else C(186, 236, 255), -0.12 * i), M.Glass, 0, 0.25) end
		Fo.visier(w, "e", V(1.06, 0.34, 0.6), CF(0, 1.47, -0.42))
		Fo.augen(w, "q", V(0.2, 0.2, 0.08), 0.24, 1.48, -0.75, 0.3)
		if w.stufe >= 2 then w.n("kopf", "q", V(1.06, 0.18, 1.06), CF(0, 2.06, 0) * W(0, PI / 8, 0), stein(0), M.Glass, 0, 0.25) end
		if w.stufe >= 3 then
			w.n("kopf", "q", V(1.06, 0.18, 1.06), CF(0, 2.03, 0) * W(0, PI * 3 / 8, 0), stein(1), M.Glass, 0, 0.25)
			for _, a in { 0.95, 1.9, 2.8, 3.48, 4.38, 5.33 } do -- Schliffkanten
				local r = W(0, a, 0)
				table.insert(funkel, Fo.rohr(w, "kopf", r * V(0, 1.8, -0.96), r * V(0, 0.95, -0.2), 0.045, B, M.Neon))
			end
		end
	end
	-- Schultern: Würfel, die auf der Spitze stehen und sich langsam drehen
	local z: { any } = {}
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "e", g = V(0.62, 0.5, 0.7), cf = CF(1.02 * s, 0.66, 0), ton = -0.2 })
		table.insert(z, { w.zn("arm" .. q, "q", V(0.8, 0.8, 0.8), w.ton(0.05), M.Glass, 0.08), CF(1.34 * s, 1.16, 0), s, 0 })
		if w.stufe >= 2 then table.insert(z, { w.zn("arm" .. q, "q", V(0.74, 0.74, 0.74), stein(1), M.Glass), CF(1.34 * s, 1.16, 0), -s, 1 }) end
	end)
	w.immer(function(t) for _, e in z do w.stell(e[1], e[2] * W(0, t * 0.7 * e[3] + e[4], 0) * ECK) end end)
	-- Rücken: Kranz aus sieben kurzen Kristallstäben
	local reihe = if w.stufe >= 2 then { 0, 1, -1, 2, -2, 3, -3 } else { 0, 1, -1 }
	for _, i in reihe do
		local lang = 1.9 - abs(i) * 0.24
		w.n("brust", "q", V(0.24, lang, 0.24), CF(0, 0.45, 0.98 + 0.03 * abs(i)) * W(0, 0, -i * 0.47) * CF(0, lang / 2, 0) * KANT, if i == 0 then w.ton(0.1) else stein(abs(i)), M.Glass, 0, 0.2)
	end
	w.setze("Tornister", { form = "q", g = V(0.86, 0.86, 0.5), cf = CF(0, 0.42, 0.7) * W(0, 0, PI / 4), ton = -0.2 })
	w.setze("Tornisterdeckel", { g = V(0.56, 0.56, 0.14), cf = CF(0, 0.42, 1.12) * W(0, 0, PI / 4), ton = 0 })
	-- Brust: Facetten in fünf Winkeln
	w.setze("Bauch", { form = "q", g = V(1.2, 1.1, 0.84), ton = -0.25 })
	w.paar(function(s, q)
		w.setze("Brust" .. q, { g = V(0.66, 0.6, 0.3), cf = CF(0.38 * s, 0.72, -0.42) * W(0.3, -0.5 * s, 0.3 * s), ton = 0 })
		w.n("brust", "q", V(0.56, 0.6, 0.26), CF(0.34 * s, 0.18, -0.4) * W(-0.35, -0.5 * s, -0.35 * s), w.frei(C(120, 200, 240), -0.18), M.Glass, 0, 0.2)
	end)
	w.setze("Lampenring", { form = "q", g = V(0.16, 0.5, 0.5), cf = CF(0, 0.44, -0.66) * Fo.VORN * W(PI / 8, 0, 0), farbe = stein(1) })
	w.setze("Brustlicht", { g = V(0.16, 0.4, 0.4), cf = CF(0, 0.44, -0.7) * Fo.VORN })
	-- Arme und Beine: Prismen
	w.paar(function(s, q) w.setze("Armschiene" .. q, { form = "q", g = V(0.42, 0.42, 0.66), cf = Fo.unterarm(s, 0.42) * W(0, 0, PI / 4), ton = 0 }) end)
	Fo.beine(w, { form = "q", g = V(0.42, 0.58, 0.42), z = 0.1, dreh = KANT, ton = -0.1 }, { form = "q", g = V(0.46, 0.7, 0.46), z = 0.1, y = 0.02, dreh = KANT }, { form = "w", g = V(0.54, 0.3, 0.6), z = -0.14 })
	w.setze("Knieplatte", { form = "q", g = V(0.34, 0.34, 0.34), farbe = stein(1), mat = M.Glass })
	w.teilchen("funke", WEISS, C(150, 230, 255), 9)
	w.leuchten(C(170, 236, 255))
	if w.stufe < 2 then return end
	w.paar(function(s, q) table.insert(funkel, w.n("schiene" .. q, "q", V(0.05, 0.62, 0.05), CF(0.37 * s, -1.61, -0.33), B, M.Neon)) end)
	w.paar(function(s, q)
		for i = 1, if w.stufe >= 3 then 3 else 2 do -- Spitzen der äußeren Stäbe
			local lang = 1.9 - i * 0.24
			table.insert(funkel, w.n("brust", "q", V(0.17, 0.17, 0.17), CF(0, 0.45, 0.98 + 0.03 * i) * W(0, 0, -i * 0.47 * s) * CF(0, lang + 0.03, 0) * ECK, A, M.Neon))
		end
		if w.stufe < 3 then return end
		w.n("schenkel" .. q, "q", V(0.24, 0.24, 0.12), CF(0.38 * s, -1.02, -0.27) * W(0, 0, PI / 4), stein(0), M.Glass, 0, 0.3)
		w.n("hand" .. q, "q", V(0.3, 0.3, 0.72), Fo.unterarm(s, 0.42) * CF(0, 0.02, 0), stein(1), M.Glass, 0, 0.2)
	end)
	if w.stufe < 3 then return end
	Werk.pulsen(w, funkel, TIEF, WEISS, 2.6, 0.9)
end
BAU["Frostkaiser"] = function(w: Bauer)
	local EISIG, REIF, TIEF = C(196, 238, 255), C(246, 252, 255), w.frei(C(70, 150, 214), 0.2)
	w.weg(MECHANIK)
	w.weg({ "Wange", "Ohr", "Kolben", "Beinlicht", "Brustplatte", "Tornisterdeckel", "Knieplatte" })
	-- Kopf: kantiger Eisblock, hohe Krone aus Eiszapfen, Bart aus hängenden Zapfen
	if not w.hut then
		Fo.kopf(w, "q", V(1.06, 1.04, 1.0), 0.14, { "Ohrfinne", "Ohrlicht" })
		w.setze("Helmkamm", { form = "q", g = V(1.2, 0.26, 1.14), cf = CF(0, 1.88, 0), ton = 0.35 })
		w.setze("Stirn", { form = "q", g = V(1.12, 0.16, 0.2), cf = CF(0, 1.69, -0.52) * W(-0.2, 0, 0), farbe = REIF })
		w.setze("Kinn", { form = "q", g = V(0.9, 0.3, 0.3), cf = CF(0, 1.02, -0.42), ton = 0.35 })
		Fo.visier(w, "q", V(0.94, 0.32, 0.2), CF(0, 1.42, -0.44))
		Fo.augen(w, "q", V(0.28, 0.13, 0.08), 0.23, 1.43, -0.56, -0.2)
		local hoch = { 1.12, 0.7, 0.92, 0.6, 0.66, 0.86, 0.74 }
		for i = 1, if w.stufe >= 2 then 7 else 3 do
			local k = if w.stufe >= 2 then i else ({ 1, 3, 6 })[i]
			local h = hoch[k]
			w.n("kopf", "c", V(0.36, h, 0.36), CF(0, 1.94, 0) * W(0, -(k - 1) * 2 * PI / 7, 0) * CF(0, h / 2, -0.44) * W(-0.12, 0, 0), if k % 2 == 1 then EISIG else TIEF, M.Glass, 0, 0.15)
		end
	end
	for i = -2, 2 do
		if abs(i) == 1 and w.stufe < 3 or i ~= 0 and w.stufe < 2 then continue end
		w.n("kopf", "c", V(0.22, 0.72 - 0.12 * abs(i), 0.2), CF(0.18 * i, 0.68 + 0.07 * abs(i), -0.62 + (if w.hut then 0 else 0.04 * abs(i))) * W(PI - 0.1, 0, 0), if i % 2 == 0 then REIF else EISIG, M.Glass, 0, 0.15)
	end
	-- Schultern: Schneewächten, darunter lange Zapfen
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "q", g = V(0.84, 0.46, 0.96), cf = CF(1.16 * s, 0.78, 0) * W(0, 0, -0.16 * s), ton = 0.1 })
		w.n("arm" .. q, "e", V(1.12, 0.5, 1.26), CF(1.18 * s, 1.06, 0) * W(0, 0, -0.16 * s), REIF, M.Sand)
		for i = 1, if w.stufe >= 2 then 3 else 1 do
			local h = if i == 1 then 1.0 elseif i == 2 then 0.66 else 0.8
			w.n("arm" .. q, "c", V(0.28, h, 0.26), CF((1.5 - (if i == 1 then 0 else 0.06)) * s, 0.62 - h / 2, if i == 1 then 0.04 elseif i == 2 then -0.34 else 0.38) * W(PI, 0, 0), if i == 1 then EISIG else TIEF, M.Glass, 0, 0.15)
		end
	end)
	-- Rücken: Fächer aus fünf Eisklingen, öffnet und schließt sich langsam
	w.setze("Tornister", { form = "q", g = V(0.9, 0.9, 0.5), cf = CF(0, 0.44, 0.7), ton = 0.1 })
	local f: { any } = {}
	for _, i in if w.stufe >= 2 then { 0, 1, -1, 2, -2 } else { 1, -1 } do
		local lang = 2.0 - abs(i) * 0.22
		table.insert(f, { w.zn("brust", "c", V(0.5, lang, 0.12), if i % 2 == 0 then w.ton(0.3) else EISIG, M.Glass, 0.05), CF(0, 0.36, 0.93 + 0.06 * abs(i)), CF(0, lang / 2 - 0.12, 0), i })
	end
	w.immer(function(t) for _, e in f do w.stell(e[1], e[2] * W(0, 0, -e[4] * (0.5 + 0.12 * sin(t * 0.9))) * e[3]) end end)
	if w.stufe >= 2 then w.n("brust", "q", V(0.66, 0.66, 0.22), CF(0, 0.4, 1.12) * W(0, 0, PI / 4), REIF, M.Ice) end -- Eisplatte über den Füßen der Klingen
	-- Rumpf: Eisplatten mit Rissen
	w.setze("Bauch", { form = "q", g = V(1.24, 1.16, 0.92), ton = 0.05 })
	w.paar(function(s, q) w.setze("Brust" .. q, { g = V(0.68, 0.72, 0.26), cf = CF(0.36 * s, 0.62, -0.5) * W(0.12, -0.3 * s, 0.16 * s), ton = 0.26 }) end)
	w.setze("Schurz", { g = V(0.62, 0.5, 0.18), cf = CF(0, -0.86, -0.4) * W(0.1, 0, 0), ton = 0.26 })
	w.setze("Brustlicht", { cf = CF(0, 0.44, -0.72) * Fo.VORN })
	w.setze("Lampenring", { cf = CF(0, 0.44, -0.68) * Fo.VORN, farbe = REIF })
	-- Arme und Beine: Kristallstiefel in Eisschollen
	Fo.stulpe(w, "q", V(0.54, 0.46, 0.62), 0.4, 0.2)
	Fo.beine(w, { form = "q", g = V(0.5, 0.56, 0.5), y = -0.02, z = 0.1, ton = 0.05 }, { form = "q", g = V(0.58, 0.7, 0.58), z = 0.1, ton = 0.2 }, { form = "q", g = V(0.52, 0.34, 0.62), z = -0.02, y = 0.06, ton = 0.3 })
	w.setze("Sohle", function(s) return { form = "q", g = V(0.82, 0.2, 1.36), cf = CF(0.5 * s, -2.2, -0.12) * W(0, 0.12 * s, 0), farbe = REIF, mat = M.Ice } end)
	w.teilchen("quadrat", WEISS, EIS, 9, { fall = true })
	w.leuchten(C(150, 225, 255))
	if w.stufe < 3 then return end
	if not w.hut then
		w.n("kopf", "q", V(0.8, 0.5, 0.12), CF(-0.08, 1.36, 0.5) * W(0, 0, 0.12), EISIG, M.Ice)
		w.n("kopf", "q", V(0.04, 0.5, 0.04), CF(0.06, 1.36, 0.57) * W(0, 0, 0.5), TIEF, M.Neon)
	end
	w.paar(function(s, q)
		for i = 0, 1 do w.n("hand" .. q, "c", V(0.2, 0.56 - 0.16 * i, 0.2), Fo.unterarm(s, 0.2 + 0.36 * i) * CF(0, -0.44 + 0.06 * i, 0) * W(PI, 0, 0), if i == 0 then EISIG else REIF, M.Glass, 0, 0.15) end
		-- Risse
		w.n("brust", "q", V(0.04, 0.4, 0.04), CF(0.44 * s, 0.68, -0.64) * W(0.12, -0.3 * s, 0.7 * s), TIEF, M.Neon)
		w.n("brust", "q", V(0.04, 0.26, 0.04), CF(0.5 * s, 0.5, -0.61) * W(0.12, -0.3 * s, -0.5 * s), TIEF, M.Neon)
		w.n("schiene" .. q, "q", V(0.04, 0.44, 0.04), CF(0.4 * s, -1.6, -0.28) * W(0, 0, 0.4 * s), TIEF, M.Neon)
		w.n("schiene" .. q, "c", V(0.24, 0.5, 0.24), CF(0.66 * s, -1.5, 0.06) * W(0, 0, -0.5 * s), EISIG, M.Glass, 0, 0.15)
	end)
end
BAU["Ewige Legende"] = function(w: Bauer)
	local GOLDEN, GLUT, HELL = C(255, 196, 84), C(255, 140, 36), C(255, 240, 190)
	w.weg(MECHANIK)
	w.weg({ "Wange", "Kinn", "Ohr", "Kolben", "Beinlicht", "Brustplatte", "Tornisterdeckel", "Schnalle" })
	-- Kopf: glatte Maske ohne Kinn, darüber die Stirn in drei Stufen
	if not w.hut then
		Fo.kopf(w, "e", V(1.1, 1.36, 1.18), 0.06, { "Ohrfinne", "Ohrlicht" })
		w.setze("Helmkamm", { form = "e", g = V(0.98, 1.02, 0.8), cf = CF(0, 1.36, -0.32), ton = 0.1 })
		w.setze("Stirn", { form = "q", g = V(1.0, 0.44, 0.2), cf = CF(0, 1.86, -0.5) * W(0.1, 0, 0), ton = 0.14 })
		if w.stufe >= 2 then w.l("kopf", "q", V(0.7, 0.44, 0.18), CF(0, 2.16, -0.42) * W(0.1, 0, 0), 0.06) end
		if w.stufe >= 2 then w.l("kopf", "q", V(0.4, 0.46, 0.16), CF(0, 2.46, -0.34) * W(0.1, 0, 0), 0.14) end
		Fo.visier(w, "e", V(1.0, 0.3, 0.4), CF(0, 1.44, -0.56), C(6, 5, 4))
		Fo.augen(w, "e", V(0.36, 0.11, 0.1), 0.23, 1.45, -0.75, 0.16)
	end
	-- Rücken: Strahlenkranz, dreht sich; auf „Hoch“ zwischen den langen goldenen Strahlen kurze glühende
	local kranz: { any } = {}
	local n = if w.stufe >= 3 then 14 elseif w.stufe == 2 then 8 else 6 -- gerade Zahl: links steht immer so viel wie rechts
	local function kurz(i: number): boolean return w.stufe >= 3 and i % 2 == 0 end
	for i = 1, n do table.insert(kranz, w.zn("brust", "c", V(if w.stufe >= 3 then 0.24 else 0.34, if kurz(i) then 1.0 else 1.34, 0.1), if kurz(i) then GLUT else GOLDEN, if kurz(i) then M.Neon else M.Foil)) end
	local nabe = CF(0, 1.2, 1.02)
	w.immer(function(t) for i, x in kranz do w.stell(x, nabe * W(0, 0, t * 0.35 + i * 2 * PI / n) * CF(0, if kurz(i) then 1.48 else 1.65, 0)) end end)
	w.n("brust", "z", V(0.1, 2.14, 2.14), nabe * Fo.VORN, GOLDEN, M.Foil, nil, 0.2)
	local mitte = if w.stufe >= 2 then 1.9 else 1.5
	w.l("brust", "z", V(0.16, mitte, mitte), nabe * Fo.VORN, 0.08)
	local glutring = if w.stufe >= 2 then w.n("brust", "z", V(0.19, 1.2, 1.2), nabe * Fo.VORN, GLUT, M.Neon) else nil
	if w.stufe >= 2 then w.n("brust", "z", V(0.28, 0.44, 0.44), nabe * Fo.VORN, GOLDEN, M.Foil, nil, 0.2) end
	w.setze("Tornister", { form = "z", g = V(0.5, 0.8, 0.8), cf = CF(0, 0.7, 0.74) * Fo.VORN, ton = 0 })
	-- Sechs schwebende Klingen als Mantel
	if w.stufe >= 2 then
		local klingen: { any } = {}
		for i = 1, if w.stufe >= 3 then 6 else 3 do
			local k = if w.stufe >= 3 then i - 3.5 else (i - 2) * 1.6
			table.insert(klingen, { w.zn("brust", "c", V(0.34, 1.9 - abs(k) * 0.14, 0.09), if i % 2 == 0 then GOLDEN else w.ton(0.2), M.Foil), k })
		end
		w.immer(function(t)
			for i, e in klingen do
				local k = e[2] :: number
				w.stell(e[1], CF(k * 0.42, -0.1 - abs(k) * 0.06 + sin(t * 1.1 + i * 1.05) * 0.1, 1.3 + 0.08 * (i % 2)) * W(PI - 0.12, 0, k * (0.13 + 0.03 * sin(t * 0.7))) * CF(0, 0.75, 0))
			end
		end)
	end
	-- Schultern: gestufte Dächer mit aufgebogenen Enden
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "q", g = V(1.0, 0.2, 1.24), cf = CF(1.22 * s, 0.76, 0) * W(0, 0, -0.12 * s), ton = 0.06 })
		w.l("arm" .. q, "q", V(0.76, 0.22, 0.96), CF(1.15 * s, 0.95, 0) * W(0, 0, -0.12 * s), 0.14)
		if w.stufe >= 2 then
			w.n("arm" .. q, "q", V(0.5, 0.12, 1.26), CF(1.84 * s, 0.86, 0) * W(0, 0, 0.75 * s), GOLDEN, M.Foil, nil, 0.2)
			w.n("arm" .. q, "q", V(0.4, 0.1, 0.98), CF(1.58 * s, 1.05, 0) * W(0, 0, 0.75 * s), GOLDEN, M.Foil, nil, 0.2)
			if w.stufe >= 3 then w.l("arm" .. q, "q", V(0.46, 0.26, 0.62), CF(1.05 * s, 1.16, 0) * W(0, 0, -0.12 * s), 0.06) end
		end
	end)
	-- Brust: Kern in drei Ringen
	w.setze("Bauch", { g = V(1.5, 1.42, 1.18), ton = 0.04 })
	w.paar(function(s, q) w.setze("Brust" .. q, { form = "q", g = V(0.6, 0.62, 0.2), cf = CF(0.42 * s, 0.66, -0.47) * W(0.14, -0.4 * s, 0.12 * s), ton = 0.1 }) end)
	w.setze("Lampenring", { g = V(0.16, 0.86, 0.86), cf = CF(0, 0.44, -0.58) * Fo.VORN, farbe = GOLDEN, mat = M.Foil })
	w.setze("Brustlicht", { g = V(0.16, 0.36, 0.36), cf = CF(0, 0.44, -0.72) * Fo.VORN })
	Fo.stulpe(w, "q", V(0.5, 0.48, 0.62), 0.42, 0.08, if w.stufe >= 3 then GOLDEN else nil)
	-- Beine: gestufte Säulen mit Goldkanten
	Fo.beine(w, { form = "q", g = V(0.46, 0.6, 0.46), z = 0.1, ton = 0.04 }, { form = "q", g = V(0.56, 0.5, 0.56), z = 0.1, y = 0.06, ton = 0.1 }, { form = "w", g = V(0.62, 0.32, 0.56), z = -0.1, ton = 0.1 })
	w.paar(function(_, q) w.setze("Stiefel" .. q, { form = "q", g = V(0.64, 0.36, 0.96), ton = 0.04 }) end)
	w.setze("Knieplatte", { form = "q", g = V(0.66, 0.14, 0.68), farbe = GOLDEN, mat = M.Foil })
	w.teilchen("feuer", C(255, 200, 80), C(255, 90, 10), 7)
	w.leuchten(C(255, 190, 70), 1.3)
	w.schweif(C(255, 230, 140), C(255, 90, 10))
	if w.stufe < 3 then return end
	-- Goldadern: pulsieren von der Mitte nach außen
	local adern: { any } = {}
	table.insert(adern, w.n("brust", "z", V(0.18, 0.7, 0.7), CF(0, 0.44, -0.59) * Fo.VORN, w.ton(-0.2), M.SmoothPlastic))
	table.insert(adern, w.n("brust", "z", V(0.18, 0.52, 0.52), CF(0, 0.44, -0.62) * Fo.VORN, GLUT, M.Neon))
	table.remove(adern, 1)
	table.insert(adern, glutring)
	w.l("brust", "z", V(0.22, 1.08, 1.08), nabe * Fo.VORN, 0.14)
	w.paar(function(s, q)
		table.insert(adern, w.n("brust", "q", V(0.05, 0.42, 0.05), CF(0.52 * s, 0.74, -0.56) * W(0.14, -0.4 * s, -0.7 * s), GLUT, M.Neon))
		table.insert(adern, w.n("schiene" .. q, "q", V(0.05, 0.44, 0.05), CF(0.37 * s, -1.57, -0.29), GLUT, M.Neon))
		w.n("schiene" .. q, "q", V(0.7, 0.1, 0.7), CF(0.38 * s, -1.84, 0), GOLDEN, M.Foil, nil, 0.2)
	end)
	if not w.hut then for i = 0, 1 do table.insert(adern, w.n("kopf", "q", V(0.72 - 0.3 * i, 0.05, 0.08), CF(0, 2.07 + 0.3 * i, -0.52 + 0.08 * i) * W(0.1, 0, 0), GLUT, M.Neon)) end end
	gleiten(adern, GLUT, HELL, 5, w)
end
BAU["Schachbrett"] = function(w: Bauer)
	local EBEN, RAND = C(26, 24, 28), C(226, 176, 92)
	w.weg(MECHANIK)
	w.weg({ "Wange", "Brustplatte", "Kolben", "Beinlicht", "Ohr", "Kinn", "Schurz", "Schnalle" })
	-- Kopf: ein Turm mit vier Zinnen
	if not w.hut then
		Fo.kopf(w, "e", V(1.0, 1.2, 1.0), 0, { "Ohrfinne", "Ohrlicht", "Stirn" })
		w.setze("Helmkamm", { form = "z", g = V(1.0, 1.12, 1.12), cf = CF(0, 1.42, 0) * Fo.STEHT, ton = 0 })
		w.l("kopf", "z", V(0.24, 1.54, 1.54), CF(0, 1.98, 0) * Fo.STEHT, 0)
		Fo.kranz(w, "kopf", 4, "q", V(0.58, 0.36, 0.28), CF(0, 2.26, 0), 0.6, 0, nil)
		Fo.visier(w, "q", V(0.94, 0.36, 0.3), CF(0, 1.44, -0.44))
		Fo.augen(w, "z", V(0.12, 0.24, 0.24), 0.22, 1.44, -0.6)
	end
	-- Rumpf: oben breit, Taille stark eingezogen, unten glockiger Sockel wie bei einer gedrechselten Figur
	w.setze("Bauch", { g = V(1.0, 1.2, 0.86), ton = -0.1 })
	w.l("brust", "c", V(1.62, 1.6, 1.62), CF(0, 0.2, 0) * W(PI, 0, 0), 0)
	w.setze("Kragen", { g = V(0.14, 1.34, 1.34), cf = CF(0, 1.02, 0) * Fo.STEHT, farbe = EBEN })
	w.l("huefte", "c", V(2.16, 1.66, 2.16), CF(0, -0.54, 0), 0) -- endet über den Schienbeinen: Beim Laufen schwingen die Beine darunter hervor
	w.setze("Guertelring", { g = V(0.16, 1.0, 1.0) })
	-- Brust: Feld aus drei mal drei, die Mitte ist das Brustlicht
	local feld = CF(0, 0.46, -0.66) * W(-0.2, 0, 0)
	local platte = if w.stufe >= 2 then w.l("brust", "q", V(1.0, 1.0, 0.14), feld, 0) else nil
	w.setze("Lampenring", { form = "q", g = V(0.14, 0.38, 0.38), cf = CF(0, 0.46, -0.74) * W(-0.2, 0, 0) * Fo.VORN, farbe = RAND })
	w.setze("Brustlicht", { form = "q", g = V(0.14, 0.28, 0.28), cf = CF(0, 0.46, -0.77) * W(-0.2, 0, 0) * Fo.VORN })
	w.setze("BrustL", { form = "q", g = V(1.12, 1.12, 0.1), cf = feld * CF(0, 0, 0.05), ton = -0.35 })
	w.setze("BrustR", { form = "q", g = V(0.7, 0.7, 0.7), cf = CF(0, 0.5, 0.64), ton = -0.1 })
	-- Rücken: das Brett
	w.setze("Tornister", { g = V(1.44, 1.44, 0.14), cf = CF(0, 0.44, 0.98), farbe = EBEN })
	w.setze("Tornisterdeckel", { g = V(1.26, 1.26, 0.12), cf = CF(0, 0.44, 1.03), ton = 0 })
	w.weg({ "Rueckenlicht" })
	-- Schultern: links ein Springer, rechts ein Läufer
	w.paar(function(s, q) w.setze("Panzer" .. q, { form = "z", g = V(0.22, 0.8, 0.8), cf = CF(1.14 * s, 0.86, 0) * Fo.STEHT, ton = 0 }) end)
	w.n("armL", "e", V(0.42, 0.98, 0.52), CF(-1.16, 1.32, 0.06) * W(0.3, 0, 0), EBEN, M.Marble)
	w.n("armL", "e", V(0.36, 0.38, 0.8), CF(-1.16, 1.68, -0.24) * W(-0.35, 0, 0), EBEN, M.Marble)
	w.l("armR", "c", V(0.62, 1.1, 0.62), CF(1.16, 1.42, 0), 0)
	if w.stufe >= 2 then w.l("armR", "e", V(0.42, 0.54, 0.42), CF(1.16, 1.88, 0), 0) end
	-- Arme und Beine: gedrechselte Ringe
	Fo.stulpe(w, "z", V(0.4, 0.5, 0.5), 0.45, 0, if w.stufe >= 3 then EBEN else nil)
	Fo.beine(w, { form = "z", g = V(0.5, 0.4, 0.4), z = 0.1, dreh = Fo.STEHT }, { form = "c", g = V(0.62, 1.1, 0.62), y = 0.1, z = 0.1 }, { form = "z", g = V(0.22, 0.78, 0.78), z = 0.24, y = 0.02, dreh = Fo.STEHT })
	w.paar(function(_, q) w.setze("Stiefel" .. q, { form = "e", g = V(0.72, 0.34, 0.98), ton = -0.12 }) end)
	w.setze("Knieplatte", { g = V(0.3, 0.3, 0.3), ton = 0 }) -- beim Laufen kommen die Knie vorn aus dem Sockel
	if w.stufe < 2 then return end
	w.n("huefte", "z", V(0.14, 2.24, 2.24), CF(0, -1.36, 0) * Fo.STEHT, EBEN, M.Marble)
	if w.stufe >= 3 and not w.hut then w.n("kopf", "z", V(0.14, 1.3, 1.3), CF(0, 0.98, 0) * Fo.STEHT, EBEN, M.Marble) end
	local dunkel: { any } = {}
	for _, x in { -1, 1 } do for _, y in { -1, 1 } do table.insert(dunkel, w.n("brust", "q", V(0.32, 0.32, 0.06), feld * CF(0.33 * x, 0.33 * y, -0.07), EBEN, M.Marble)) end end
	-- Ohren des Springers, Knauf des Läufers
	w.n("armL", "c", V(0.2, 0.3, 0.2), CF(-1.16, 1.94, 0.08), EBEN, M.Marble)
	w.n("armR", "z", V(0.08, 0.54, 0.54), CF(1.16, 1.62, 0) * Fo.STEHT, EBEN, M.Marble)
	for i = -1, 1 do for j = -1, 1 do if (i + j) % 2 == 0 then w.n("brust", "q", V(0.4, 0.4, 0.06), CF(0.41 * i, 0.44 + 0.41 * j, 1.08), EBEN, M.Marble) end end end
	if w.stufe >= 3 then
		w.n("armR", "k", V(0.16, 0.16, 0.16), CF(1.16, 2.18, 0), RAND, M.Metal)
	end
	-- Die Felder tauschen alle paar Sekunden die Farbe (im Team bleibt die Platte in der Teamfarbe)
	w.immer(function(t)
		local k = math.clamp(sin(t * 1.1) * 4 + 0.5, 0, 1)
		if platte and not w.team then platte.Color = WEISS:Lerp(EBEN, k) end
		for _, p in dunkel do p.Color = EBEN:Lerp(if w.team then RAND else WEISS, k) end
	end)
end
BAU["Pixel"] = function(w: Bauer)
	local ROT1, DUNKEL, HELL, BLAU1, NACHT = w.frei(C(255, 90, 78), 0.35), w.ton(-0.38), w.ton(0.42), w.frei(C(80, 160, 255), -0.5), C(24, 28, 40)
	-- Alles Runde am Roboter wird eckig
	w.weg(MECHANIK)
	w.weg({ "Wange", "Brustplatte", "Lampenring", "Balg", "Hals", "Kolben", "Beinlicht", "Schnalle", "Ohr", "Guertelstreifen", "Handgelenk" })
	for _, n in { "Taille", "Guertelring", "Kugelgelenk", "Oberarm", "Ellbogen", "Unterarm", "Oberschenkel", "Schienbein", "Knieplatte" } do
		for _, q in if n == "Unterarm" or n == "Oberschenkel" or n == "Schienbein" then { "L", "R" } else { "" } do w.setze(n .. q, { form = "q" }) end
	end
	w.setze("Taille", { g = V(0.72, 0.5, 0.5) })
	w.setze("Guertelring", { g = V(0.2, 0.84, 0.62) })
	w.setze("Becken", { form = "q", g = V(0.84, 0.36, 0.46) })
	-- Kopf: riesiger Würfel mit einem Bildschirm als Gesicht, oben Stufen
	if not w.hut then
		Fo.kopf(w, "q", V(1.5, 1.26, 1.36), 0, { "Ohrfinne", "Ohrlicht", "Kinn" })
		w.setze("Helmkamm", { form = "q", g = V(1.0, 0.25, 1.0), cf = CF(0.12, 2.12, 0.06), ton = -0.38 })
		w.setze("Stirn", { g = V(1.54, 0.25, 1.4), cf = CF(0, 1.89, 0), ton = -0.2 })
		w.n("kopf", "q", V(0.5, 0.25, 0.5), CF(0.34, 2.35, 0.08), ROT1)
		Fo.visier(w, "q", V(1.25, 0.75, 0.12), CF(0, 1.36, -0.67), NACHT)
		Fo.augen(w, "q", V(0.25, 0.25, 0.08), 0.31, 1.44, -0.74)
		if w.stufe >= 2 then
			for i = -1, 1 do w.n("kopf", "q", V(if i == 0 then 0.375 else 0.125, 0.125, 0.06), CF(0.25 * i, 1.185 - (if i == 0 then 0.125 else 0), -0.74), HELL, M.Neon) end -- Mund aus drei Punkten
		end
	end
	-- Schmaler Rumpf, dem Ecken fehlen
	w.setze("Bauch", { form = "q", g = V(0.97, 0.86, 0.72), ton = -0.2 })
	w.setze("Kragen", { form = "q", g = V(0.25, 1.4, 0.56), cf = CF(0, 0.84, 0) * Fo.STEHT })
	w.setze("BrustL", { form = "q", g = V(0.5, 0.5, 0.25), cf = CF(-0.25, 0.62, -0.44), ton = 0 })
	w.setze("BrustR", { form = "q", g = V(0.25, 0.75, 0.25), cf = CF(0.375, 0.5, -0.44), ton = 0.2 })
	w.setze("Brustlicht", { form = "q", g = V(0.14, 0.375, 0.375), cf = CF(0.0, 0.44, -0.6) * Fo.VORN })
	-- Schultern: je vier Würfel als Treppe
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "q", g = V(0.625, 0.5, 0.875), cf = CF(1.06 * s, 0.75, 0), ton = 0 })
		w.l("arm" .. q, "q", V(0.5, 0.5, 0.625), CF(1.5 * s, 0.94, 0.06), -0.2)
		w.n("arm" .. q, "q", V(0.375, 0.375, 0.375), CF(1.7 * s, 1.31, 0.06), if s < 0 then ROT1 else BLAU1)
		w.setze("Faust" .. q, { form = "q", g = V(0.44, 0.44, 0.44) })
	end)
	-- Beine: L-förmige Blöcke
	Fo.stulpe(w, "q", V(0.5, 0.5, 0.5), 0.45, 0)
	Fo.beine(w, { form = "q", g = V(0.5, 0.44, 0.5), z = 0.1 }, { form = "q", g = V(0.44, 0.5, 0.44), z = 0.1, ton = -0.2 }, { form = "q", g = V(0.62, 0.25, 0.375), x = 0.06, y = 0.0, z = -0.24 })
	w.paar(function(_, q) w.setze("Stiefel" .. q, { form = "q", g = V(0.56, 0.34, 0.94), ton = -0.38 }) end)
	w.setze("Schurz", { g = V(0.375, 0.375, 0.125), cf = CF(0, -0.86, -0.32), ton = 0.2 })
	w.setze("Tornister", { form = "q", g = V(0.875, 0.75, 0.375), cf = CF(-0.06, 0.5, 0.56), ton = -0.38 })
	w.setze("Tornisterdeckel", { g = V(0.625, 0.375, 0.25), cf = CF(0.06, 0.62, 0.78), ton = 0.2 })
	-- Rücken: lose Bausteine springen in Schritten um eine freie Lücke
	local bunt = { ROT1, HELL, BLAU1, w.frei(GELB, 0.2), DUNKEL }
	local z: { any } = {}
	local n = if w.stufe >= 3 then 6 elseif w.stufe == 2 then 5 else 3
	for i = 1, n do table.insert(z, w.zn("brust", "q", V(0.375, 0.375, 0.375), bunt[(i - 1) % 5 + 1])) end
	local ORT = {}
	for i, e in { { 0, 1.75 }, { 0.875, 1.5 }, { 1.25, 0.75 }, { 0.75, 0 }, { -0.25, -0.25 }, { -1, 0.25 }, { -1, 1.125 } } do
		if n == 6 or n == 5 and i ~= 4 or i % 2 == 1 then table.insert(ORT, CF(e[1], e[2], 1.3)) end
	end
	w.immer(function(t)
		local k = floor(t * 3)
		for i, x in z do w.stell(x, ORT[(i - 1 + (k + i - 1) // n) % (n + 1) + 1]) end
	end)
	if w.stufe < 2 then return end
	w.paar(function(s, q)
		w.l("arm" .. q, "q", V(0.375, 0.375, 0.375), CF(1.16 * s, 1.12, -0.2 * s), 0.42)
		w.n("schiene" .. q, "q", V(0.25, 0.25, 0.14), CF(0.43 * s, -1.6, -0.18), if s < 0 then BLAU1 else ROT1)
	end)
	w.n("brust", "q", V(0.25, 0.25, 0.16), CF(-0.375, 0.24, -0.4), HELL)
	if not w.hut then
		w.paar(function(s) w.n("kopf", "q", V(0.16, 0.5, 0.5), CF(0.8 * s, 1.38, 0.06), DUNKEL) end)
	end
	if w.stufe < 3 then return end
	-- Raster: einzelne Kästchen in anderen Tönen
	for _, e in { { "kopf", 0.5, 1.75, 0.72, HELL }, { "kopf", -0.375, 1.375, 0.72, DUNKEL }, { "kopf", 0.125, 1.0, 0.72, DUNKEL }, { "brust", 0.25, 0.25, 0.44, DUNKEL } } do
		if e[1] == "brust" or not w.hut then w.n(e[1] :: string, "q", V(0.25, 0.25, if e[1] == "brust" then 0.2 else 0.12), CF(e[2] :: number, e[3] :: number, (e[4] :: number) - 0.02), e[5] :: Color3) end
	end
	w.paar(function(s, q)
		w.n("arm" .. q, "q", V(0.25, 0.25, 0.1), CF(1.0 * s, 0.75, -0.43), if s < 0 then DUNKEL else HELL)
		w.n("schenkel" .. q, "q", V(0.25, 0.22, 0.1), CF(0.3 * s, -0.94, -0.24), if s < 0 then HELL else DUNKEL)
		w.n("fuss" .. q, "q", V(0.25, 0.12, 0.25), CF(0.5 * s, -1.9, -0.55), HELL)
	end)
end
BAU["Ozean"] = function(w: Bauer)
	local MESSING, HELL, TIEF, KORALLE = C(222, 164, 76), C(96, 214, 255), C(10, 34, 84), C(255, 126, 120)
	w.weg(MECHANIK)
	w.weg({ "Brustplatte", "Wange", "Kolben", "Beinlicht", "Tornisterdeckel" })
	-- Kopf: runde Taucherglocke mit Bullauge
	if not w.hut then
		Fo.kopf(w, "e", V(1.48, 1.42, 1.48), 0, { "Helmkamm", "Ohrfinne", "Ohrlicht", "Stirn", "Kinn" })
		w.n("kopf", "z", V(0.3, 1.08, 1.08), CF(0, 1.42, -0.56) * Fo.VORN, MESSING, M.Metal, nil, 0.15)
		Fo.visier(w, "z", V(0.34, 0.84, 0.84), CF(0, 1.42, -0.57) * Fo.VORN, TIEF)
		Fo.augen(w, "z", V(0.12, 0.26, 0.26), 0.2, 1.46, -0.73)
		w.setze("Ohr", function(s) return { g = V(0.2, 0.52, 0.52), cf = CF(0.7 * s, 1.42, 0.04), farbe = MESSING } end)
	end
	w.setze("Kragen", { g = V(0.2, 1.46, 1.46), cf = CF(0, 0.86, 0) * Fo.STEHT, farbe = MESSING, mat = M.Metal })
	-- Schultern: je drei gefächerte Flossen
	local fl: { any } = {}
	w.paar(function(s, q)
		w.setze("Panzer" .. q, { form = "e", g = V(0.62, 0.66, 0.82), cf = CF(1.02 * s, 0.72, 0) })
		for i = 1, 3 do
			if i == 3 and w.stufe < 2 then continue end
			local lang = 1.46 - i * 0.12
			table.insert(fl, { w.zn("arm" .. q, "c", V(0.52, lang, 0.14), if i == 2 then w.frei(HELL, 0.4) else w.ton(-0.1 * i), M.SmoothPlastic), CF(1.02 * s, 0.86 - i * 0.05, 0.1 * i - 0.1), CF(0, lang / 2 + 0.1, 0), s, i })
		end
	end)
	w.immer(function(t)
		for _, e in fl do w.stell(e[1], e[2] * W(0, 0, -(0.35 + e[5] * (0.42 + sin(t * 1.7) * 0.07)) * e[4]) * e[3]) end
	end)
	-- Rücken: hohe Rückenflosse; an der Hüfte ein waagrechter Fischschwanz
	w.setze("Tornister", { form = "e", g = V(1.0, 1.2, 0.8), cf = CF(0, 0.44, 0.62), ton = -0.15 })
	-- (unter einem Hut niedriger und flacher, damit die Krempe Platz hat)
	if w.hut then w.l("brust", "c", V(0.24, 1.5, 1.3), CF(0, 0.92, 1.4) * W(0.8, 0, 0), 0) else w.l("brust", "c", V(0.24, 2.1, 1.5), CF(0, 1.3, 1.36) * W(0.62, 0, 0), 0) end
	w.l("huefte", "e", V(0.46, 0.42, 1.2), CF(0, -0.78, 0.78) * W(0.1, 0, 0), -0.1)
	local faecher: { any } = {}
	w.paar(function(s) table.insert(faecher, { w.zn("huefte", "c", V(1.0, 1.4, 0.26), w.frei(HELL, 0.25), M.SmoothPlastic), W(0, 0.95 * s, 0) * W(PI / 2 - 0.3, 0, 0) * CF(0, 0.55, 0) }) end)
	w.immer(function(t, v)
		local cf = CF(0, -0.84, 1.3) * W(sin(t * (2.2 + v * 0.1)) * 0.28, 0, 0)
		for _, e in faecher do w.stell(e[1], cf * e[2]) end
	end)
	-- Rumpf und Beine
	w.setze("Lampenring", { farbe = MESSING })
	Fo.stulpe(w, "e", V(0.46, 0.44, 0.76), 0.45, 0)
	Fo.beine(w, { form = "e", g = V(0.5, 0.7, 0.52), z = 0.1 }, { form = "e", g = V(0.44, 0.76, 0.46), z = 0.08, ton = -0.15 }, { form = "w", g = V(0.8, 0.22, 0.98), x = 0.06, y = -0.05, z = -0.12, ton = 0.1 })
	w.teilchen("funke", C(190, 240, 255), CYAN, 6)
	if w.stufe < 2 then return end
	-- Wellenband um die Brust: läuft
	local welle: { any } = {}
	local n = if w.stufe >= 3 then 8 else 6
	for i = 1, n do
		table.insert(welle, { w.zn("brust", "e", V(0.66, 0.2, 0.2), if i % 2 == 0 then WEISS else HELL, M.SmoothPlastic), W(0, i * 2 * PI / n, 0) * CF(0, 0.02, -0.56), i })
	end
	w.immer(function(t) for _, e in welle do w.stell(e[1], e[2] * CF(0, sin(t * 2.6 + e[3] * PI / 2) * 0.09, 0)) end end)
	if not w.hut then Fo.rohr(w, "brust", V(0.5, 0.7, 0.86), V(0.42, 1.72, 0.66), 0.16, MESSING) end
	w.n("brust", "z", V(0.9, 0.36, 0.36), CF(0.5, 0.34, 0.9) * Fo.STEHT, MESSING, M.Metal, nil, 0.15) -- Luftflasche
	if w.stufe < 3 then return end
	if not w.hut then
		Fo.rohr(w, "kopf", V(0.42, 1.72, 0.7), V(0.3, 1.84, 0.4), 0.18, MESSING)
		for i = 0, 5 do w.n("kopf", "k", V(0.1, 0.1, 0.1), CF(0, 1.42, -0.71) * W(0, 0, i * PI / 3 + PI / 6) * CF(0, 0.48, 0), TIEF, M.Metal) end
	end
	-- Strahlen der Rückenflosse, Korallenast links am Rücken
	if w.hut then w.n("brust", "c", V(0.3, 1.2, 0.4), CF(0, 0.82, 1.36) * W(0.8, 0, 0), HELL) else w.n("brust", "c", V(0.3, 1.7, 0.42), CF(0, 1.12, 1.3) * W(0.62, 0, 0), HELL) end
	Fo.rohr(w, "brust", V(-0.42, 0.5, 0.92), V(-0.62, 1.3, 1.06), 0.16, KORALLE, M.SmoothPlastic)
	Fo.rohr(w, "brust", V(-0.53, 0.96, 1.0), V(-0.86, 1.24, 1.12), 0.12, KORALLE, M.SmoothPlastic)
	w.n("brust", "k", V(0.2, 0.2, 0.2), CF(-0.62, 1.32, 1.06), KORALLE)
end
BAU["Graffiti"] = function(w: Bauer)
	local f = { C(255, 60, 122), C(60, 236, 255), C(255, 226, 60), C(120, 255, 90), C(180, 90, 255) }
	local GUMMI, BLECH, SOHLE = C(20, 20, 24), C(176, 182, 194), C(240, 240, 236)
	w.weg(MECHANIK)
	w.weg({ "Ohr", "Kolben", "Beinlicht", "Tornisterdeckel", "Brustplatte" })
	-- Kopf: weite Kapuze, schräger Mützenschirm, Atemmaske mit zwei Filtern
	if not w.hut then
		Fo.kopf(w, "q", V(1.0, 1.04, 1.0), -0.3, { "Ohrfinne", "Ohrlicht" })
		w.setze("Helmkamm", { form = "q", g = V(1.42, 1.3, 1.0), cf = CF(0, 1.44, 0.3), ton = 0.12 })
		w.l("kopf", "w", V(1.36, 0.5, 1.3), CF(0, 2.24, 0.36) * W(-0.1, 0, 0), 0.12) -- Kapuze läuft hinten in eine Kante aus
		w.l("kopf", "q", V(1.56, 0.2, 0.5), CF(0, 2.0, -0.3) * W(0.24, 0, 0), 0.26) -- Saum oben
		w.setze("Wange", function(s) return { form = "q", g = V(0.2, 1.12, 0.46), cf = CF(0.68 * s, 1.42, -0.32) * W(0.1, 0, 0.1 * s), farbe = w.ton(0.26), mat = w.stoff } end) -- Saum links und rechts
		w.setze("Stirn", { form = "q", g = V(1.02, 0.08, 0.7), cf = CF(0.06, 1.76, -0.72) * W(-0.16, 0.3, 0.08), farbe = w.frei(f[1], 0.35) })
	else w.weg({ "Wange" }) end
	Fo.visier(w, "q", V(0.94, 0.36, 0.2), CF(0, 1.5, -0.46))
	Fo.augen(w, "q", V(0.3, 0.2, 0.1), 0.24, 1.5, -0.6, -0.2)
	w.setze("Kinn", { form = "q", g = V(0.5, 0.44, 0.36), cf = CF(0, 1.12, -0.6) * W(0.2, 0, 0), farbe = BLECH })
	w.paar(function(s) w.n("kopf", "q", V(0.26, 0.26, 0.22), CF(0.34 * s, 1.08, -0.7) * W(0, -0.5 * s, 0) * W(0, 0, PI / 4), BLECH, M.Metal) end)
	Fo.kantig(w, { rumpf = V(1.42, 1.22, 1.06), huefte = V(1.0, 0.44, 0.72), schenkel = V(0.66, 0.78, 0.72), schiene = V(0.58, 0.62, 0.6), fuss = V(0.64, 0.38, 1.02), arm = V(0.56, 0.54, 0.66), faust = 0.42, gelenk = C(58, 60, 70), mat = M.Leather })
	-- Rücken: zwei große Sprühdosen, weit nach außen gespreizt: Sie ragen links und rechts über die Schultern
	local function dose(s: number, h: number): CFrame return CF(0.98 * s, 1.16, 0.96) * W(0, 0, -0.5 * s) * CF(0, h, 0) * Fo.STEHT end
	local kappen: { any } = {}
	w.paar(function(s)
		w.n("brust", "z", V(1.6, 0.66, 0.66), dose(s, 0), BLECH, M.Metal, nil, 0.15)
		table.insert(kappen, w.n("brust", "z", V(0.36, 0.42, 0.42), dose(s, 0.97), f[if s < 0 then 1 else 2]))
	end)
	w.setze("Tornister", { form = "q", g = V(1.1, 0.7, 0.46), cf = CF(0, 0.42, 0.72), ton = 0.1 })
	-- Schultern: links ein Farbklecks als Kappe, rechts ein Reifen
	w.setze("PanzerL", { form = "q", g = V(0.84, 0.36, 1.06), cf = CF(-1.08, 0.94, 0) * W(0, 0, 0.3), farbe = f[3] })
	w.setze("PanzerR", { form = "z", g = V(0.4, 1.06, 1.06), cf = CF(1.24, 0.78, 0) * W(0, 0, -0.15), ton = -0.4 })
	w.n("armR", "z", V(0.44, 0.6, 0.6), CF(1.25, 0.78, 0) * W(0, 0, -0.15), BLECH, M.Metal)
	-- Rumpf: Pullover mit Bauchtasche; Hosen oben weit, klobige Turnschuhe
	w.setze("Bauch", { ton = 0.06 })
	w.setze("Schurz", { form = "q", g = V(0.86, 0.36, 0.2), cf = CF(0, -0.82, -0.36), ton = 0.12 })
	w.paar(function(s, q) w.setze("Brust" .. q, { form = "q", g = V(0.62, 0.56, 0.14), cf = CF(0.35 * s, 0.7, -0.54) * W(0.1, -0.14 * s, 0), ton = 0.1 }) end)
	w.setze("Stiefelkappe", function(s) return { form = "w", g = V(0.66, 0.34, 0.5), cf = CF(0.37 * s, -2.12, -0.62), farbe = SOHLE, mat = M.SmoothPlastic } end)
	w.paar(function(_, q) w.setze("Stiefel" .. q, { form = "q", g = V(0.62, 0.36, 1.02), farbe = w.frei(f[if q == "L" then 5 else 4], 0.3) }) end)
	w.teilchen("rauch", PINK, CYAN, 3)
	if w.stufe < 2 then return end
	w.paar(function(s)
		w.n("brust", "z", V(0.5, 0.7, 0.7), dose(s, 0.1), f[if s < 0 then 1 else 2]) -- Banderole
	end)
	-- Kleckse: flach auf dem Stoff, darunter eine Farbnase, die langsam herabläuft
	local farbig: { any } = {}
	local nasen: { any } = {}
	local function klecks(glied: string, cf: CFrame, gr: number, i: number)
		table.insert(farbig, { w.n(glied, "q", V(gr, gr * 0.6, 0.06), cf * W(0, 0, 0.16 * (i % 3 - 1)), f[i % 5 + 1], M.Neon), i })
		if w.stufe >= 3 or i <= 2 then
			local z = w.zn(glied, "q", V(0.09, 0.46, 0.07), f[i % 5 + 1], M.Neon)
			table.insert(farbig, { if z then z.teil else nil, i })
			table.insert(nasen, { z, cf * CF((if i % 2 == 0 then 0.32 else -0.32) * gr, -gr * 0.25, 0), i })
		end
	end
	klecks("armL", CF(-1.14, 0.78, -0.5) * W(0.1, 0.35, 0), 0.5, 1)
	klecks("brust", CF(0.42, 0.72, -0.62) * W(0.1, -0.35, 0), 0.4, 2)
	klecks("brust", CF(-0.3, 0.3, 0.98) * W(0, PI, 0), 0.5, 3)
	klecks("schenkelR", CF(0.42, -0.96, -0.5), 0.4, 4)
	klecks("schieneL", CF(-0.4, -1.56, -0.5), 0.34, 5)
	w.immer(function(t)
		for _, e in nasen do w.stell(e[1], e[2] * CF(0, -0.1 - 0.12 * (0.5 + 0.5 * sin(t * 0.9 + e[3] * 1.7)), 0)) end
		for _, e in farbig do
			local k = t * 0.5 + (e[2] :: number)
			if e[1] then e[1].Color = f[floor(k) % 5 + 1]:Lerp(f[floor(k + 1) % 5 + 1], math.clamp(k % 1 * 4 - 3, 0, 1)) end
		end
		for i, p in kappen do p.Color = f[(floor(t * 0.5) + i * 2) % 5 + 1] end
	end)
	w.paar(function(s) w.n("kopf", "q", V(0.17, 0.17, 0.06), CF(0.385 * s, 1.08, -0.79) * W(0, -0.5 * s, 0) * W(0, 0, PI / 4), GUMMI) end)
	if w.stufe < 3 then return end
	w.paar(function(s, q)
		w.n("brust", "z", V(0.14, 0.18, 0.18), dose(s, 1.21), SOHLE) -- Düse
		w.n("fuss" .. q, "q", V(0.66, 0.1, 1.08), CF(0.4 * s, -2.22, -0.13), SOHLE)
	end)
	Fo.rohr(w, "brust", V(-0.72, 0.42, 1.22), V(0.6, 0.98, 1.22), 0.13, GUMMI, M.Leather) -- Gurt um die Dosen, schräg
	w.paar(function(s) Fo.rohr(w, "brust", V(0.3 * s, 0.86, -0.62), V(0.32 * s, 0.3 - 0.06 * s, -0.7), 0.06, SOHLE, M.Leather) end) -- Kordeln
	if not w.hut then
		-- Kleckse auf der Kapuze: ein großer oben auf einer Seite, ein kleiner tief auf der anderen. Nie zwei gleiche nebeneinander, das sähe von hinten wie Augen aus
		w.n("kopf", "q", V(0.74, 0.3, 0.06), CF(0.16, 1.5, 0.81) * W(0, 0, 0.3), w.frei(f[4], 0.4))
		w.n("kopf", "q", V(0.06, 0.5, 0.26), CF(-0.73, 1.4, 0.34) * W(0.5, 0, 0), w.frei(f[5], -0.2))
	end
	w.n("armR", "z", V(0.42, 0.84, 0.84), CF(1.245, 0.78, 0) * W(0, 0, -0.15), GUMMI)
end

return T
