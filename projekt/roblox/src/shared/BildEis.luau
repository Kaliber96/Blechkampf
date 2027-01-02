--!strict
-- BildEis: neues Aussehen der Karten Gletscher und Frostfestung. Gesammelt in Kartenbild.luau, die Felder erklärt Bildart.luau, ein Beispiel ist BildPolar.luau.
-- Beide haben dieselbe Welt wie die Polarstation (cremefarbenes Blech in tiefer Wintersonne) und müssen sich doch auf den ersten Blick unterscheiden:
-- Gletscher = blaues, zerklüftetes Eis unter hohem Himmel, dazwischen ein Forschungslager mit orange gestrichenen Hütten und Laufstegen aus Bohlen.
-- Frostfestung = verschneite Burg aus grauem Bruchstein und Holz, Fackeln, klarer Wintermorgen.
-- Keine Zeichen eines Glaubens, keine Wappen, keine Schrift.
local Bildart = require(script.Parent.Bildart)

local c = Color3.fromRGB
local M = Enum.Material
local V = Vector3.new

local B = {} :: { [string]: Bildart.Bild }

type Anstrich = Bildart.Anstrich
local function alle(listen: { { Anstrich } }): { Anstrich }
	local l: { Anstrich } = {}
	for _, teil in listen do
		for _, a in teil do table.insert(l, a) end
	end
	return l
end
local ROT, BLAU = c(255, 90, 78), c(77, 141, 255)
local WARM, FEUER = c(255, 204, 142), c(255, 176, 96)

-- gemalte Fugen, Wimpel, Krallenhiebe, Leuchtlinien: Die Stoffe zeigen Fugen und Schmutz jetzt selbst
local WEG: { Anstrich } = {
	{ namen = { "Eisriss", "Streifen", "Pfuetze", "Schneefleck", "Eingefrorenes" }, fort = true },
	{ namen = { "Lichthof", "Eisplatte" }, fort = true }, -- schräge Platten auf den Wänden: sahen aus wie Krallenspuren
	{ namen = { "Fassade" }, von = c(92, 156, 206), fort = true },
	{ namen = { "Fassade" }, stoff = M.SmoothPlastic, von = c(12, 12, 18), fort = true },
	{ namen = { "Fassade" }, von = c(196, 52, 44), bis = 1, fort = true },
	{ namen = { "Fassade" }, von = c(196, 210, 226), bis = 1.4, fort = true },
	{ namen = { "Fassade" }, von = c(86, 58, 40), ab = 4, fort = true },
	{ namen = { "Fassade" }, stoff = M.Ice, bis = 1.2, fort = true },
	{ namen = { "Detail" }, stoff = M.Leather, von = c(214, 64, 52), bis = 1.16, fort = true },
	{ namen = { "Detail" }, stoff = M.Leather, von = c(58, 116, 206), bis = 1.16, fort = true },
	{ namen = { "Detail" }, stoff = M.Leather, von = c(255, 255, 255), bis = 1.16, fort = true },
	{ namen = { "Detail" }, stoff = M.Ice, von = c(182, 226, 249), bis = 2.2, ueber = 4, fort = true },
}
-- Tribünen, Zuschauer, Fahnen: Die Mannschaften bleiben zu erkennen, aber als Farbe statt als Leuchten
local MANNSCHAFT: { Anstrich } = {
	{ namen = { "Detail", "Pfeilerlicht" }, stoff = M.Neon, von = ROT, zu = M.Metal, farbe = c(158, 70, 56) },
	{ namen = { "Detail", "Pfeilerlicht" }, stoff = M.Neon, von = BLAU, zu = M.Metal, farbe = c(66, 96, 148) },
	{ namen = { "Detail" }, stoff = M.Neon, zu = M.Metal, farbe = c(118, 130, 140) },
	{ namen = { "Teamfahne" }, von = ROT, farbe = c(158, 66, 54), rest = 0.3 },
	{ namen = { "Teamfahne" }, farbe = c(62, 90, 142), rest = 0.3 },
	{ namen = { "Leib", "Kopf", "ArmL", "ArmR", "Tuch" }, matt = 0.55 },
	{ namen = { "Augen" }, matt = 0.4 },
	{ namen = { "Detail" }, stoff = M.Leather, matt = 0.5 },
	{ namen = { "Raum", "Laeufer", "Vogel", "Vogelfluegel", "FluegelL", "FluegelR" }, matt = 0.4 },
	{ namen = { "Fassade" }, stoff = M.Leather, matt = 0.4 },
}

-- ---------- Gletscher: blaues Eis, Forschungslager ----------
-- Türkises statt dunkelblaues Eis: Vor Dunkelblau verschwände der Skin „Nachtschicht“ (tests/ware)
local EIS, EISHELL, ORANGE = c(112, 172, 188), c(178, 212, 224), c(206, 112, 66)
local FIRN = c(240, 234, 220) -- Schnee in der Sonne: warmweiß gegen das blaue Eis
B.Gletscher = {
	anstrich = alle({ WEG, {
		{ namen = { "Boden" }, zu = M.Glacier, farbe = c(204, 222, 234), variante = "BD_Schnee" }, -- windgepresster Firn
		{ namen = { "Gelaende" }, zu = M.Snow, farbe = c(240, 233, 218) },
		{ namen = { "Weg", "Mittelfeld", "Schwelle" }, zu = M.WoodPlanks, farbe = c(204, 164, 114), variante = "BD_Bretter" }, -- Laufstege aus Bohlen zwischen den Hütten
		{ namen = { "Mittelring" }, zu = M.Metal, farbe = c(204, 128, 76) },
		{ namen = { "Haussockel" }, zu = M.Metal, farbe = c(120, 130, 136), variante = "BD_Blech" },
		{ namen = { "Hallenboden" }, farbe = c(186, 148, 104), variante = "BD_Bretter" },
		-- Mauer rundherum: die Abbruchkante des Gletschers; das Leuchtband wird eine Schicht aus Staub und Geröll, die das Eis mitgenommen hat
		{ namen = { "Mauer", "RaumHuelle" }, stoff = M.Ice, farbe = EIS, variante = "BD_Eis" },
		{ namen = { "Mauerkrone" }, zu = M.Snow, farbe = FIRN, variante = "BD_Schneekorn" },
		{ namen = { "Pfeiler", "Eispfeiler" }, farbe = c(142, 194, 210), rest = 0.3, variante = "BD_Eis" },
		{ namen = { "Mauerlicht" }, zu = M.Sandstone, farbe = c(200, 162, 116) },
		{ namen = { "Kante" }, zu = M.Glacier, farbe = c(190, 216, 226), rest = 0.2 },
		{ namen = { "Turmlicht" }, farbe = c(255, 170, 96) },
		{ namen = { "Laternenlicht" }, farbe = c(255, 226, 184) },
		{ namen = { "Eiszapfen", "Riesenzapfen" }, farbe = c(206, 228, 240), zapfen = true },
		-- Eisblöcke
		{ namen = { "Wand" }, stoff = M.Ice, walze = true, zu = M.Metal, farbe = c(208, 212, 208), variante = "BD_Blech" }, -- Tanks
		{ namen = { "Eisband" }, zu = M.Metal, farbe = ORANGE },
		{ namen = { "Wand" }, stoff = M.Ice, farbe = c(152, 198, 214), rest = 0.42, streuung = 0.08, variante = "BD_Eis" },
		{ namen = { "Eisbogen", "Eiszacke" }, farbe = c(160, 206, 222), rest = 0.4, variante = "BD_Eis" },
		-- Lager: Frachtkisten, Fässer, Schneemauern
		{ namen = { "Kiste" }, stoff = M.Snow, farbe = c(232, 228, 218), rest = 0.5, variante = "BD_Schneekorn" },
		{ namen = { "Wand" }, stoff = M.Snow, farbe = FIRN, variante = "BD_Schneekorn" },
		{ namen = { "Kiste" }, stoff = M.Ice, walze = true, zu = M.CorrodedMetal, farben = { c(204, 116, 76), c(112, 160, 178), c(206, 168, 96) }, streuung = 0.12, variante = "BD_BlechAlt" },
		{ namen = { "Kiste" }, stoff = M.Ice, ab = 10, farbe = c(152, 198, 214), rest = 0.4, variante = "BD_Eis" },
		{ namen = { "Kiste" }, stoff = M.Ice, ab = 8, farbe = c(152, 198, 214), rest = 0.4, variante = "BD_Eis" }, -- Brüstung in den Eistoren
		{ namen = { "Kiste" }, stoff = M.Ice, ab = 5, zu = M.Metal, farbe = c(226, 178, 112), variante = "BD_Blech" }, -- Frachtcontainer
		{ namen = { "Kiste" }, stoff = M.Ice, ab = 3, zu = M.Metal, farbe = c(190, 196, 198), variante = "BD_Blech" }, -- Alukisten
		{ namen = { "Kiste", "Eisscholle", "Eissplitter" }, stoff = M.Ice, farbe = EISHELL, rest = 0.4, streuung = 0.14 },
		-- Hütten des Lagers: orange gestrichene Bretter wie auf alten Polarstationen, die beiden Hallen heller
		{ namen = { "Wand", "RaumHuelle" }, stoff = M.WoodPlanks, ort = { -41, 41, 28, 45 }, farbe = c(212, 204, 188), variante = "BD_Bretter" },
		{ namen = { "Wand", "RaumHuelle" }, stoff = M.WoodPlanks, farbe = ORANGE, streuung = 0.08, variante = "BD_Bretter" },
		{ namen = { "RaumHuelle" }, stoff = M.Wood, zu = M.Metal, farbe = c(206, 206, 198) },
		{ namen = { "Eckleiste", "Fensterrahmen", "Fensterpfosten", "Fensterbank", "Fenstersturz", "Tuerrahmen", "Deckenbalken" }, zu = M.Metal, farbe = c(214, 214, 206), rest = 0.1 },
		{ namen = { "Dachkante" }, farbe = c(196, 156, 110) },
		{ namen = { "Tuer" }, zu = M.Metal, farbe = c(96, 134, 146) },
		{ namen = { "Fenster" }, stoff = M.Neon, farbe = c(255, 206, 136) },
		{ namen = { "Fenster" }, farbe = c(70, 92, 104), spiegel = 0.16 },
		{ namen = { "Tuerlampe", "Hallenlampe" }, farbe = WARM },
		{ namen = { "Kamin" }, zu = M.Metal, farbe = c(150, 156, 158) },
		{ namen = { "Fassade" }, von = c(176, 220, 246), zu = M.SmoothPlastic, farbe = c(74, 98, 112), spiegel = 0.14 }, -- Fenster
		{ namen = { "Fassade" }, stoff = M.Neon, farbe = c(255, 206, 136) },
		{ namen = { "Fassade" }, stoff = M.Wood, zu = M.Metal, farbe = c(186, 190, 188) },
		{ namen = { "Fassade" }, stoff = M.Metal, farbe = c(150, 158, 162) },
		-- Kleinzeug
		{ namen = { "Detail" }, stoff = M.Ice, ab = 8, zu = M.WoodPlanks, farbe = c(196, 156, 110) }, -- Tribünen
		{ namen = { "Detail" }, stoff = M.SmoothPlastic, von = c(60, 140, 220), farbe = c(120, 136, 144) },
		{ namen = { "Detail" }, stoff = M.Wood, farbe = c(168, 134, 98), rest = 0.4 },
		{ namen = { "Detail" }, stoff = M.WoodPlanks, farbe = c(168, 134, 98), variante = "BD_Kistenholz" },
		{ namen = { "Detail" }, stoff = M.Carpet, farbe = c(92, 96, 98) },
		{ namen = { "Berg" }, zu = M.Slate, farbe = c(142, 164, 178), rest = 0.5 },
		{ namen = { "Stein" }, farbe = c(120, 134, 142), rest = 0.4 },
		-- Schnee
		{ namen = { "Schneeverwehung", "Schneehaufen" }, farbe = c(236, 232, 222), rest = 0.5 },
		{ namen = { "Wegrand", "Schneefuss", "Schneewehe" }, zu = M.Snow, farbe = c(240, 234, 222), variante = "BD_Schneekorn" },
		{ namen = { "Dach", "First", "Schneekante", "Schneehaube", "Schneekrone", "Bogenschnee" }, farbe = FIRN, rest = 0.5, variante = "BD_Schneekorn" },
		{ stoff = M.Snow, farbe = FIRN, rest = 0.5 },
		{ stoff = M.Ice, farbe = c(160, 206, 222), rest = 0.4 },
	}, MANNSCHAFT }),
	nurHoch = { "BD_Kistenholz", "BD_BlechAlt" },
	schatten = { Dach = true, Eisbogen = true },
	land = { [M.Rock] = c(112, 128, 144), [M.Glacier] = c(132, 188, 210), [M.Snow] = c(240, 238, 232) },
	schritt = { [M.Snow] = { 0.76, 1 }, [M.Metal] = { 1.2, 1 }, [M.CorrodedMetal] = { 1.2, 1 } },
	lampenAus = { Pfeilerlicht = true, Turmlicht = true, Laternenlicht = true },
	treiben = { Rate = 14, LightInfluence = 1, LightEmission = 0 },
	sonne = { richtung = V(0.561, 0.801, -0.208), uhr = 9.667, breiten = { 35.4, 11.4, -35.4, -11.4 } }, -- klarer Vormittag; längs der langen Mauern, damit die Gassen in der Sonne liegen
	licht = {
		hoch = {
			["Lighting.Brightness"] = 2.7,
			["Lighting.ShadowSoftness"] = 0.08,
			["Lighting.Ambient"] = c(126, 131, 138),
			["Lighting.OutdoorAmbient"] = c(168, 178, 188),
			["Lighting.EnvironmentDiffuseScale"] = 0.4,
			["Lighting.ColorShift_Top"] = c(40, 32, 20),
			["Lighting.ExposureCompensation"] = -0.1,
			["Atmosphere.Density"] = 0.26,
			["Atmosphere.Haze"] = 1,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(172, 204, 226),
			["Atmosphere.Glare"] = 0.3,
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = -0.08,
			["BloomEffect.Intensity"] = 0.5,
			["SunRaysEffect.Intensity"] = 0.1,
		},
		flach = {
			["Lighting.Ambient"] = c(118, 124, 132),
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(176, 204, 224),
			["ColorCorrectionEffect.Contrast"] = 0.2,
			["ColorCorrectionEffect.Saturation"] = 0.02,
			["BloomEffect.Intensity"] = 0.5,
		},
	},
	strahler = {
		{ ort = V(-66, 10.35, -63.04), ziel = V(-66, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(0, 10.35, -63.04), ziel = V(0, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(66, 10.35, -63.04), ziel = V(66, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(-35.2, 9.6, 36.4), ziel = V(-35.2, 0, 36.5), weit = 24, hell = 5, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(35.2, 9.6, 36.4), ziel = V(35.2, 0, 36.5), weit = 24, hell = 5, winkel = 150, farbe = WARM, halle = true },
	},
	anbau = { schneefarbe = c(228, 226, 220), teile = { 0, 190, 980 }, schatten = 0, netze = 200 },
	fenster = { rahmen = c(206, 206, 198), bank = c(206, 218, 226), stoff = { c(96, 134, 146), c(196, 120, 76), c(178, 176, 160) } },
	mauerwerk = { stil = "eisGletscher", teile = { 0, 800, 2900 }, stoffe = { eis = "BD_Eis", blech = "BD_Blech", tuer = "BD_Blech" } },
}

-- ---------- Frostfestung: Burg aus Bruchstein und Holz ----------
local BRUCH, QUADER, HOLZ = c(206, 219, 226), c(182, 186, 194), c(146, 112, 80)
local SCHNEE = c(238, 232, 220) -- leicht warm: auf kühlem Weiß wäre ein blauschwarzer Roboter schlechter zu sehen
B.Frostfestung = {
	anstrich = alle({ WEG, {
		{ namen = { "Boden" }, zu = M.Snow, farbe = c(228, 225, 220), variante = "BD_Pulverschnee" },
		{ namen = { "Gelaende" }, zu = M.Snow, farbe = c(238, 230, 214) },
		{ namen = { "Weg", "Mittelfeld", "Schwelle" }, zu = M.Brick, farbe = c(194, 196, 200), variante = "BD_Quader" }, -- freigeschaufelte Steinplatten
		{ namen = { "Mittelring" }, zu = M.Brick, farbe = QUADER, variante = "BD_Quader" },
		{ namen = { "Haussockel" }, zu = M.Brick, farbe = c(168, 171, 176), variante = "BD_Bruchstein" },
		{ namen = { "Hallenboden" }, farbe = c(150, 118, 86), variante = "BD_Kistenholz" },
		-- Ringmauer aus Quadern; wo das Leuchtband lief, sitzt jetzt ein Balken, darüber die Holzbrüstung
		{ namen = { "Mauer", "RaumHuelle" }, stoff = M.Ice, zu = M.Brick, farbe = c(160, 164, 172), variante = "BD_Quader" },
		{ namen = { "Mauerkrone" }, zu = M.Wood, farbe = HOLZ, variante = "BD_Balken" },
		{ namen = { "Mauerlicht" }, zu = M.Wood, farbe = c(126, 96, 70), variante = "BD_Balken" },
		{ namen = { "Pfeiler", "Eispfeiler" }, zu = M.Brick, farbe = c(172, 176, 184), rest = 0.2, variante = "BD_Quader" },
		{ namen = { "Kante" }, zu = M.Wood, farbe = c(128, 98, 72), rest = 0.2, variante = "BD_Balken" },
		{ namen = { "Turmlicht" }, farbe = FEUER },
		{ namen = { "Laternenlicht" }, farbe = FEUER },
		{ namen = { "Eiszapfen", "Riesenzapfen" }, farbe = c(204, 220, 232), zapfen = true },
		-- Türme aus Quadern, Häuser und Winkel aus Bruchstein, Rundtürme ebenso
		{ namen = { "Wand" }, stoff = M.Ice, walze = true, zu = M.Brick, farbe = c(200, 211, 218), variante = "BD_Bruchstein" },
		{ namen = { "Eisband" }, zu = M.Metal, farbe = c(92, 88, 86) }, -- eiserne Reifen
		{ namen = { "Wand" }, stoff = M.Ice, ab = 14.9, ueber = 7.4, zu = M.Brick, farbe = QUADER, streuung = 0.06, variante = "BD_Quader" },
		{ namen = { "Wand" }, stoff = M.Ice, farben = { BRUCH, c(196, 208, 215) }, zu = M.Brick, streuung = 0.08, variante = "BD_Bruchstein" },
		{ namen = { "Eisbogen" }, zu = M.Brick, farbe = c(176, 180, 188), variante = "BD_Quader" },
		{ namen = { "Eiszacke" }, zu = M.Slate, farbe = c(150, 152, 158), rest = 0.3 }, -- Felsnadeln
		-- Deckung: Steinblöcke, Holzkisten, aufgestellte Baumstämme, Schneemauern
		{ namen = { "Kiste" }, stoff = M.Snow, farbe = SCHNEE, rest = 0.5, variante = "BD_Pulverschnee" },
		{ namen = { "Wand" }, stoff = M.Snow, farbe = SCHNEE, variante = "BD_Pulverschnee" },
		{ namen = { "Kiste" }, stoff = M.Ice, walze = true, zu = M.Wood, farben = { c(170, 134, 98), c(150, 120, 90), c(180, 146, 110) }, streuung = 0.14, variante = "BD_Balken" },
		{ namen = { "Kiste" }, stoff = M.Ice, ab = 6, zu = M.Brick, farbe = BRUCH, streuung = 0.06, variante = "BD_Bruchstein" },
		{ namen = { "Kiste" }, stoff = M.Ice, ab = 2.5, zu = M.WoodPlanks, farbe = c(176, 140, 104), streuung = 0.14, variante = "BD_Kistenholz" },
		{ namen = { "Kiste", "Eisscholle", "Eissplitter" }, stoff = M.Ice, farbe = c(196, 212, 224), rest = 0.4, streuung = 0.14 },
		-- Holzhäuser
		{ namen = { "Wand", "RaumHuelle" }, stoff = M.WoodPlanks, farbe = c(162, 124, 88), rest = 0.2, streuung = 0.08, variante = "BD_Kistenholz" },
		{ namen = { "Eckleiste", "Fensterrahmen", "Fensterpfosten", "Fensterbank", "Fenstersturz", "Tuerrahmen", "Deckenbalken" }, zu = M.Wood, farbe = HOLZ, variante = "BD_Balken" },
		{ namen = { "RaumHuelle" }, stoff = M.Wood, farbe = HOLZ, variante = "BD_Balken" },
		{ namen = { "Dachkante" }, farbe = c(116, 88, 64), variante = "BD_Balken" },
		{ namen = { "Tuer" }, zu = M.WoodPlanks, farbe = c(142, 104, 74), variante = "BD_Kistenholz" },
		{ namen = { "Fenster" }, stoff = M.Neon, farbe = c(255, 190, 112) },
		{ namen = { "Fenster" }, farbe = c(70, 66, 64), spiegel = 0.08 },
		{ namen = { "Tuerlampe", "Hallenlampe" }, farbe = FEUER },
		{ namen = { "Kamin" }, zu = M.Brick, farbe = c(150, 149, 150), variante = "BD_Bruchstein" },
		{ namen = { "Fassade" }, von = c(176, 220, 246), zu = M.WoodPlanks, farbe = c(132, 98, 70) }, -- hölzerne Luken
		{ namen = { "Fassade" }, stoff = M.Neon, farbe = c(255, 190, 112) },
		{ namen = { "Fassade" }, stoff = M.Wood, matt = 0.2 },
		{ namen = { "Fassade" }, stoff = M.Metal, farbe = c(104, 100, 98) },
		-- Kleinzeug
		{ namen = { "Detail" }, stoff = M.Ice, ab = 8, zu = M.WoodPlanks, farbe = c(150, 120, 92) }, -- Tribünen aus Holz
		{ namen = { "Detail" }, stoff = M.SmoothPlastic, von = c(60, 140, 220), farbe = c(120, 96, 76) },
		{ namen = { "Detail" }, stoff = M.Wood, farbe = c(142, 110, 80), rest = 0.4 },
		{ namen = { "Detail" }, stoff = M.WoodPlanks, farbe = c(150, 116, 84) },
		{ namen = { "Detail" }, stoff = M.Carpet, farbe = c(112, 94, 76) },
		{ namen = { "Berg" }, zu = M.Slate, farbe = c(138, 142, 152), rest = 0.5 },
		{ namen = { "Stein" }, farbe = c(150, 144, 138), rest = 0.4 },
		{ namen = { "Schneeverwehung", "Schneehaufen" }, farbe = c(234, 229, 220), rest = 0.5 },
		{ namen = { "Wegrand", "Schneefuss", "Schneewehe" }, zu = M.Snow, farbe = c(236, 230, 220), variante = "BD_Pulverschnee" },
		{ namen = { "Dach", "First", "Schneekante", "Schneehaube", "Schneekrone", "Bogenschnee" }, farbe = SCHNEE, rest = 0.5, variante = "BD_Pulverschnee" },
		{ stoff = M.Snow, farbe = SCHNEE, rest = 0.5 },
		{ stoff = M.Ice, farbe = c(188, 204, 216), rest = 0.4 },
	}, MANNSCHAFT }),
	nurHoch = { "BD_Balken" },
	schatten = { Dach = true, Eisbogen = true },
	land = { [M.Rock] = c(112, 114, 124), [M.Glacier] = c(196, 204, 214), [M.Snow] = c(232, 232, 236) },
	schritt = { [M.Snow] = { 0.76, 1 }, [M.Brick] = { 1, 1 } },
	lampenAus = { Pfeilerlicht = true, Turmlicht = true },
	treiben = { Rate = 26, LightInfluence = 1, LightEmission = 0 },
	sonne = { richtung = V(0.561, 0.801, -0.208), uhr = 9.667, breiten = { 35.4, 11.4, -35.4, -11.4 } }, -- Wintermorgen; längs der langen Mauern und so hoch, dass die Gassen in der Sonne liegen
	licht = {
		hoch = {
			["Lighting.Brightness"] = 2.3,
			["Lighting.ShadowSoftness"] = 0.12,
			["Lighting.Ambient"] = c(132, 129, 128),
			["Lighting.OutdoorAmbient"] = c(184, 184, 192),
			["Lighting.EnvironmentDiffuseScale"] = 0.4,
			["Lighting.ColorShift_Top"] = c(44, 30, 12),
			["Lighting.ExposureCompensation"] = -0.1,
			["Atmosphere.Density"] = 0.3,
			["Atmosphere.Haze"] = 1.8,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(194, 196, 206),
			["Atmosphere.Decay"] = c(168, 156, 156),
			["Atmosphere.Glare"] = 0.35,
			["ColorCorrectionEffect.TintColor"] = c(255, 249, 240),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = -0.02,
			["BloomEffect.Intensity"] = 0.6,
			["SunRaysEffect.Intensity"] = 0.12,
		},
		flach = {
			["Lighting.Ambient"] = c(124, 122, 122),
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(198, 200, 208),
			["ColorCorrectionEffect.TintColor"] = c(255, 249, 241),
			["ColorCorrectionEffect.Contrast"] = 0.2,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	strahler = {
		{ ort = V(-110, 10.35, -97.66), ziel = V(-110, 0, -88), weit = 44, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(-36, 10.35, -97.66), ziel = V(-36, 0, -88), weit = 44, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(36, 10.35, -97.66), ziel = V(36, 0, -88), weit = 44, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(110, 10.35, -97.66), ziel = V(110, 0, -88), weit = 44, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(-35.2, 7.9, 31.9), ziel = V(-35.2, 0, 32), weit = 26, hell = 3.2, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(35.2, 7.9, -31.9), ziel = V(35.2, 0, -31.8), weit = 26, hell = 3.2, winkel = 150, farbe = WARM, halle = true },
	},
	anbau = { schneefarbe = c(224, 220, 214), teile = { 0, 190, 1100 }, schatten = 0, netze = 220 },
	fenster = { rahmen = HOLZ, bank = c(214, 217, 222), stoff = { c(150, 78, 62), c(108, 122, 96), c(176, 144, 100) } },
	mauerwerk = { stil = "eisBurg", teile = { 0, 1050, 3500 }, stoffe = { sockel = "BD_Quader", stein = "BD_Quader", bruch = "BD_Bruchstein", holz = "BD_Balken", bretter = "BD_Kistenholz" } },
}

return B
