--!strict
-- BildLava: neues Aussehen der Karten Lavagrube und Vulkankrater. Gesammelt in Kartenbild.luau, die Felder erklärt Bildart.luau, ein Beispiel ist BildPolar.luau.
-- Beide haben dieselbe Welt (schwarzer Fels, überall Leuchtstreifen) und müssen sich doch auf den ersten Blick unterscheiden:
-- Lavagrube = alte Gießerei: Mauern aus Ofenziegeln, genietete Kessel, Stahlträger, Gleise, Gussformen, Nachmittagssonne. Von Menschen gebaut.
-- Vulkankrater = wilde Natur: Basaltsäulen, Ascheschichten, Schlacke, Schwefel, dazwischen die Blechhütten eines Forschungspostens unter einem Himmel voller Asche.
-- Was glüht, ist heiß: Alle Lavafälle, Becken, Tiegel und Adern bleiben an ihrem Ort und leuchten weiter. Was nur Leuchtschmuck war, leuchtet nicht mehr – so fällt die Lava mehr auf.
-- Keine Fratzen, keine Krallen, keine Schrift.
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
local WARM = c(255, 196, 128)
local LAVA, HELLE_LAVA = c(255, 112, 34), c(255, 158, 62)

-- gemalte Leuchtlinien, zusammengekniffene Augen, Krallenhiebe, Fratzen
local WEG: { Anstrich } = {
	{ namen = { "Lichthof", "Streifen", "Glutriss", "Horizontglut" }, fort = true },
	{ namen = { "Mond" }, fort = true }, -- riesige orange Kugel: am Tag steht dort die Sonne
	{ namen = { "Fassade" }, stoff = M.Basalt, fort = true }, -- Fratzen
	{ namen = { "Fassade" }, stoff = M.SmoothPlastic, fort = true },
	{ namen = { "Fassade" }, stoff = M.Metal, von = c(134, 120, 120), fort = true }, -- Ränder der Krallenhiebe
	{ namen = { "Fassade" }, stoff = M.Metal, von = c(132, 112, 108), fort = true }, -- Hörner
	{ namen = { "Detail" }, stoff = M.Leather, von = c(214, 64, 52), bis = 1.16, fort = true },
	{ namen = { "Detail" }, stoff = M.Leather, von = c(58, 116, 206), bis = 1.16, fort = true },
	{ namen = { "Detail" }, stoff = M.Leather, von = c(255, 206, 84), bis = 1.16, fort = true },
	{ namen = { "Detail" }, stoff = M.Leather, von = c(255, 255, 255), bis = 1.16, fort = true },
}
-- Lava: gleicher Ort, gleiche Größe, sie leuchtet
local HEISS: { Anstrich } = {
	{ namen = { "Lavafall", "Lavabad", "Lavanase", "Lavaader", "Lavastrom", "Glutstein" }, farbe = LAVA, rest = 0.4 },
	{ namen = { "Schmelze", "Schlotglut", "Essenglut", "Kraterglut" }, farbe = HELLE_LAVA },
}
-- Tribünen, Zuschauer, Fahnen: Die Mannschaften bleiben zu erkennen, aber als Farbe statt als Leuchten
local MANNSCHAFT: { Anstrich } = {
	{ namen = { "Detail", "Pfeilerlicht" }, stoff = M.Neon, von = ROT, zu = M.Metal, farbe = c(158, 70, 56) },
	{ namen = { "Detail", "Pfeilerlicht" }, stoff = M.Neon, von = BLAU, zu = M.Metal, farbe = c(66, 96, 148) },
	{ namen = { "Teamfahne" }, von = ROT, farbe = c(158, 66, 54), rest = 0.3 },
	{ namen = { "Teamfahne" }, farbe = c(62, 90, 142), rest = 0.3 },
	{ namen = { "Leib", "Kopf", "ArmL", "ArmR", "Tuch" }, matt = 0.55 },
	{ namen = { "Augen" }, matt = 0.4 },
	{ namen = { "Detail" }, stoff = M.Leather, matt = 0.5 },
	{ namen = { "Raum", "Laeufer", "Kraterlicht" }, matt = 0.4 },
}

-- ---------- Lavagrube: Gießerei ----------
local ZIEGEL, STEIN = c(178, 146, 118), c(150, 138, 126)
local STAHL, ROSTROT, BLECH = c(132, 120, 108), c(152, 100, 78), c(138, 127, 110)
B.Lavagrube = {
	anstrich = alle({ WEG, HEISS, {
		{ namen = { "Fassade" }, stoff = M.Neon, walze = true, zu = M.Metal, farbe = c(168, 106, 72) }, -- Muffen an den Rohren
		{ namen = { "Fassade" }, stoff = M.Neon, bis = 2.76, fort = true }, -- Augen, Mäuler, glühende Haken; die Ofentüren bleiben heiß
		{ namen = { "Fassade" }, stoff = M.Neon, farbe = LAVA },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(66, 60, 64), zu = M.CorrodedMetal, farbe = c(128, 104, 88), variante = "BD_Rostblech" },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(74, 66, 70), zu = M.CorrodedMetal, farbe = c(146, 124, 104), variante = "BD_Rostblech" },
		{ namen = { "Fassade" }, stoff = M.Metal, walze = true, farbe = c(140, 116, 98) },
		{ namen = { "Fassade" }, stoff = M.Metal, farbe = c(112, 98, 88), rest = 0.3 },
		-- Boden: Hallenboden aus Beton, Wege aus Riffelblech
		{ namen = { "Boden" }, zu = M.Concrete, farbe = c(142, 129, 116), variante = "BD_BetonFleck" },
		{ namen = { "Teamstreifen" }, zu = M.Concrete, matt = 0.45, variante = "BD_BetonFleck" },
		{ namen = { "Weg", "Schwelle" }, zu = M.DiamondPlate, farbe = c(156, 146, 134), variante = "BD_Riffel" },
		{ namen = { "Mittelfeld" }, zu = M.DiamondPlate, farbe = c(152, 142, 130), variante = "BD_Riffel" },
		{ namen = { "Mittelring" }, zu = M.Metal, farbe = c(172, 116, 74) },
		{ namen = { "Wegrand" }, zu = M.Metal, farbe = c(178, 142, 78) }, -- abgewetzte Warnfarbe am Rand der Stahlplatten
		{ namen = { "Haussockel" }, zu = M.Concrete, farbe = STEIN, variante = "BD_BetonFleck" },
		{ namen = { "Hallenboden" }, farbe = c(158, 147, 134), variante = "BD_Riffel" },
		{ namen = { "Aschefleck" }, zu = M.Concrete, farbe = c(130, 114, 102), rest = 0.4 }, -- Ruß
		{ namen = { "Aschewehe" }, farbe = c(140, 122, 108), rest = 0.4 },
		{ namen = { "Gelaende" }, farbe = c(96, 76, 64) },
		-- Mauer ringsum: Ofenziegel, oben ein Stahlträger; das Leuchtband wird eine Kranschiene
		{ namen = { "Mauer", "RaumHuelle" }, stoff = M.Rock, zu = M.Brick, farbe = ZIEGEL, variante = "BD_Ziegel" },
		{ namen = { "Mauerkrone", "Pfeiler", "Mauerlicht" }, zu = M.CorrodedMetal, farbe = STAHL, rest = 0.2, variante = "BD_Traeger" },
		{ namen = { "Turmlicht", "Dachlicht" }, zu = M.CorrodedMetal, farbe = c(156, 112, 80) },
		{ namen = { "Kante", "Kopfleiste" }, zu = M.CorrodedMetal, farbe = c(136, 122, 108), rest = 0.2, variante = "BD_Traeger" },
		{ namen = { "Basaltpfeiler" }, zu = M.CorrodedMetal, farbe = c(134, 118, 104), rest = 0.2, variante = "BD_Traeger" },
		{ namen = { "Sockel" }, zu = M.Concrete, farbe = c(134, 122, 110), rest = 0.3, variante = "BD_BetonFleck" },
		{ namen = { "Glutfuge" }, fort = true },
		-- Kessel, Ziegelbauten, Hallen aus altem Blech
		{ namen = { "Wand" }, stoff = M.Basalt, walze = true, zu = M.CorrodedMetal, farbe = ROSTROT, variante = "BD_Rostplatte" },
		{ namen = { "Wand" }, stoff = M.Rock, von = c(60, 50, 52), zu = M.CorrodedMetal, farbe = c(142, 128, 112), variante = "BD_Rostblech" }, -- Dächer der Hallen
		{ namen = { "Wand" }, stoff = M.Rock, zu = M.Brick, farbe = c(188, 144, 110), rest = 0.25, streuung = 0.08, variante = "BD_Ziegel" },
		{ namen = { "Wand", "RaumHuelle" }, stoff = M.Basalt, zu = M.CorrodedMetal, farbe = BLECH, streuung = 0.06, variante = "BD_BlechAlt" },
		{ namen = { "Flachdach", "Esse", "Schlotring", "Schlotfuss" }, zu = M.CorrodedMetal, farbe = c(134, 116, 100), rest = 0.3, variante = "BD_Rostblech" },
		{ namen = { "Lavabecken" }, zu = M.Brick, farbe = c(150, 118, 94), variante = "BD_Ziegel" }, -- gemauerte Rinnen unter den Abstichen
		{ namen = { "Kettenanker" }, zu = M.CorrodedMetal, farbe = c(130, 112, 98), variante = "BD_Rostblech" },
		{ namen = { "Kette", "Dachkette", "Riesenkette", "Kettenring" }, farbe = c(142, 130, 118), rest = 0.3 },
		{ namen = { "Kettenpfosten" }, farbe = c(172, 134, 76), rest = 0.3 },
		-- Deckung: Gussblöcke, Schmelztiegel
		{ namen = { "Kiste" }, stoff = M.Metal, walze = true, zu = M.CorrodedMetal, farben = { c(152, 104, 82), c(146, 110, 90), c(156, 114, 88) }, streuung = 0.12, variante = "BD_Rostplatte" },
		{ namen = { "Kiste" }, stoff = M.Basalt, zu = M.CorrodedMetal, farben = { c(152, 132, 114), c(146, 128, 112) }, streuung = 0.12, variante = "BD_Rostblech" },
		{ namen = { "Schlackenkruste" }, zu = M.Leather, farbe = c(160, 140, 112), rest = 0.3 }, -- Plane
		{ namen = { "Tiegelrand", "Riesentiegel" }, farbe = c(128, 112, 100), rest = 0.3 },
		{ namen = { "Glutring" }, zu = M.CorrodedMetal, farbe = c(104, 84, 72) }, -- Reifen
		-- Häuser
		{ namen = { "Eckleiste", "Deckenbalken", "Fensterrahmen", "Fensterpfosten", "Fensterbank", "Fenstersturz", "Tuerrahmen" }, zu = M.Metal, farbe = c(122, 108, 96), rest = 0.2 },
		{ namen = { "Tuer" }, farbe = c(142, 92, 68) },
		{ namen = { "Fenster" }, stoff = M.Neon, farbe = c(255, 202, 134) },
		{ namen = { "Fenster" }, farbe = c(72, 74, 74), spiegel = 0.12 },
		{ namen = { "Tuerlampe", "Hallenlampe" }, farbe = WARM },
		{ namen = { "Turmglut", "Tiegelglut" }, farbe = LAVA },
		-- Kleinzeug
		{ namen = { "Detail" }, stoff = M.Basalt, farbe = c(124, 110, 98), rest = 0.6 },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 90, 24), zu = M.Metal, farbe = c(150, 108, 76) },
		{ namen = { "Detail" }, stoff = M.Metal, farbe = c(118, 104, 94), rest = 0.5 },
		{ namen = { "Detail" }, stoff = M.Slate, farbe = c(132, 124, 116), rest = 0.4 },
		{ namen = { "Stein" }, farbe = c(134, 116, 102), rest = 0.4 },
		{ namen = { "Obsidian" }, zu = M.CorrodedMetal, farbe = c(130, 106, 90), rest = 0.5 }, -- Gussreste
		{ namen = { "Stamm", "Ast" }, farbe = c(104, 84, 68), rest = 0.4 },
		{ namen = { "Berg", "Schlackenhuegel", "Vulkanhang", "Vulkankegel", "Kettenturm" }, farbe = c(124, 98, 82), rest = 0.5 },
	}, MANNSCHAFT }),
	nurHoch = { "BD_Traeger" },
	schatten = { Flachdach = true },
	land = { [M.Sandstone] = c(134, 104, 86), [M.CrackedLava] = c(232, 156, 74) },
	schritt = { [M.DiamondPlate] = { 1.1, 1.1 } },
	lampenAus = { Pfeilerlicht = true, Turmlicht = true },
	treiben = { Rate = 10, LightInfluence = 0, LightEmission = 0.6 }, -- einzelne Funken aus den Tiegeln
	sonne = { richtung = V(-0.713, 0.669, -0.208), uhr = 15.12, breiten = { 35.4, 11.4, -35.4, -11.4 } }, -- Nachmittag, die Sonne steht im Westen über dem Abraum
	licht = {
		hoch = {
			["Lighting.Brightness"] = 2.9,
			["Lighting.ShadowSoftness"] = 0.1,
			["Lighting.Ambient"] = c(134, 128, 120),
			["Lighting.OutdoorAmbient"] = c(166, 159, 150),
			["Lighting.EnvironmentDiffuseScale"] = 0.4,
			["Lighting.ColorShift_Top"] = c(50, 32, 10),
			["Lighting.ExposureCompensation"] = 0,
			["Atmosphere.Density"] = 0.3,
			["Atmosphere.Haze"] = 2,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(206, 180, 148),
			["Atmosphere.Decay"] = c(156, 118, 86),
			["Atmosphere.Glare"] = 0.35,
			["Clouds.Cover"] = 0.5,
			["Clouds.Density"] = 0.4,
			["Clouds.Color"] = c(244, 226, 204),
			["ColorCorrectionEffect.TintColor"] = c(255, 246, 233),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = -0.04,
			["BloomEffect.Intensity"] = 0.6,
			["SunRaysEffect.Intensity"] = 0.1,
		},
		flach = {
			["Lighting.ClockTime"] = 14, -- auf dem Server ist es Nacht: Auch ohne Schatten soll hier Tag sein
			["Lighting.Brightness"] = 2.1,
			["Lighting.Ambient"] = c(156, 149, 140),
			["Lighting.OutdoorAmbient"] = c(156, 149, 140),
			["Lighting.ExposureCompensation"] = 0.1,
			["Atmosphere.Density"] = 0.28,
			["Atmosphere.Haze"] = 1.7,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(206, 182, 152),
			["Atmosphere.Decay"] = c(154, 120, 90),
			["ColorCorrectionEffect.TintColor"] = c(255, 249, 241),
			["ColorCorrectionEffect.Contrast"] = 0.34,
			["ColorCorrectionEffect.Saturation"] = 0.1,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	strahler = {
		{ ort = V(-66, 10.35, -63.04), ziel = V(-66, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(0, 10.35, -63.04), ziel = V(0, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(66, 10.35, -63.04), ziel = V(66, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(-38.1, 8.3, 26.9), ziel = V(-38.1, 0, 27), weit = 22, hell = 1.8, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(38.1, 8.3, 26.9), ziel = V(38.1, 0, 27), weit = 22, hell = 1.8, winkel = 150, farbe = WARM, halle = true },
	},
	rand = { 0, 0, 0.2 },
	anbau = { teile = { 0, 180, 950 }, schatten = 0, netze = 90 },
	fenster = { rahmen = c(122, 108, 96), bank = c(150, 138, 126), stoff = { c(150, 98, 72), c(128, 120, 104), c(170, 142, 98) } },
	mauerwerk = { stil = "lavaGiesserei", teile = { 0, 760, 2780 }, stoffe = { sockel = "BD_Rostblech", traeger = "BD_Traeger", platte = "BD_Rostplatte", ziegel = "BD_Ziegel", tuer = "BD_BlechAlt", blech = "BD_Rostblech" } },
}

-- ---------- Vulkankrater: Basalt, Asche, Forschungsposten ----------
local FELS, KREIDE = c(178, 154, 134), c(141, 131, 114)
local SIGNAL = c(168, 124, 92) -- Farbe des Postens
B.Vulkankrater = {
	anstrich = alle({ {
		-- Von Fratzen, Ofentüren und Eisenplatten bleibt nur die glatte Rückplatte, als Felsplatte: Hinter den Feuerschalen füllt sie die Lücke, sonst stieße man dort an Luft
		{ namen = { "Fassade" }, stoff = M.Basalt, ab = 1.55, bis = 1.65, zu = M.Rock, farbe = c(150, 133, 118), variante = "BD_Fels" },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(66, 60, 64), zu = M.Rock, farbe = c(150, 133, 118), variante = "BD_Fels" },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(74, 66, 70), zu = M.Rock, farbe = c(150, 133, 118), variante = "BD_Fels" },
	}, WEG, HEISS, {
		-- Ketten, Reifen und Anker gehören in die Gießerei, nicht in die Wildnis
		{ namen = { "Kette", "Kettenanker", "Kettenring", "Glutring", "Eisenband", "Glutfuge" }, fort = true },
		-- Was fest ist, bleibt zu sehen (niemand soll an Luft stoßen): Holzbügel an den Kisten, Leitungsrohre auf den Dächern
		{ namen = { "Kettenpfosten" }, zu = M.WoodPlanks, farbe = c(150, 122, 92), variante = "BD_Kistenholz" },
		{ namen = { "Dachkette" }, farbe = c(134, 124, 114) },
		{ namen = { "Fassade" }, stoff = M.Neon, fort = true },
		{ namen = { "Fassade" }, stoff = M.Metal, fort = true }, -- Ofentüren, Eisenplatten, Haken
		-- Boden: festgetretene Asche, Wege aus Lapilli
		{ namen = { "Boden" }, zu = M.Rock, farbe = c(142, 127, 114), variante = "BD_Mond" },
		{ namen = { "Teamstreifen" }, zu = M.Rock, matt = 0.45, variante = "BD_Mond" },
		{ namen = { "Weg", "Schwelle" }, zu = M.Pebble, farbe = c(156, 143, 130), variante = "BD_Kies" },
		{ namen = { "Mittelfeld" }, zu = M.Pebble, farbe = c(138, 120, 104), variante = "BD_Kies" },
		{ namen = { "Mittelring" }, zu = M.Rock, farbe = c(148, 112, 82), variante = "BD_Fels" }, -- Steinkreis
		{ namen = { "Wegrand" }, zu = M.Rock, farbe = c(136, 122, 110) },
		{ namen = { "Haussockel" }, zu = M.Rock, farbe = c(144, 130, 118), variante = "BD_Fels" },
		{ namen = { "Hallenboden" }, zu = M.WoodPlanks, farbe = c(140, 119, 96), variante = "BD_Kistenholz" },
		{ namen = { "Aschefleck" }, zu = M.Rock, farbe = c(132, 118, 108), rest = 0.4 },
		{ namen = { "Aschewehe" }, farbe = c(150, 136, 124), rest = 0.4 },
		{ namen = { "Gelaende" }, farbe = c(98, 84, 76) },
		-- Kraterwand und Felsen
		{ namen = { "Mauer", "RaumHuelle" }, stoff = M.Rock, farbe = FELS, variante = "BD_Fels" },
		{ namen = { "Mauerkrone", "Kopfleiste", "Kante", "Sockel" }, zu = M.Slate, farbe = c(140, 126, 114), rest = 0.3, variante = "BD_Schlacke" },
		{ namen = { "Mauerlicht" }, zu = M.Sandstone, farbe = c(178, 144, 112) }, -- helle Schicht aus Tuff
		{ namen = { "Pfeiler", "Basaltpfeiler" }, zu = M.Rock, farbe = c(150, 133, 118), variante = "BD_Fels" },
		{ namen = { "Turmlicht", "Dachlicht" }, zu = M.Sandstone, farbe = c(178, 148, 116) },
		{ namen = { "Wand" }, stoff = M.Basalt, walze = true, zu = M.Rock, farbe = c(152, 134, 118), variante = "BD_Fels" }, -- erstarrte Lavaröhren
		{ namen = { "Wand" }, stoff = M.Rock, von = c(60, 50, 52), zu = M.Metal, farbe = c(168, 158, 142), variante = "BD_Blech" }, -- Dächer der beiden Hallen
		{ namen = { "Wand" }, stoff = M.Rock, ab = 14.9, bis = 15.1, farbe = c(138, 112, 90), variante = "BD_Fels" }, -- der Fels in der Mitte: dunkler, davor stehen Roboter vor dem hellen Kreis
		{ namen = { "Wand" }, stoff = M.Rock, ab = 19.2, bis = 19.8, farbe = c(196, 121, 84), variante = "BD_Fels" }, -- vier Bänke aus roter Schlacke: Vor ihrer Schattenseite heben sich auch dunkle Roboter ab
		{ namen = { "Wand" }, stoff = M.Rock, farbe = c(186, 154, 122), rest = 0.2, streuung = 0.1, variante = "BD_Fels" },
		-- Forschungsposten: cremefarbene Blechhütten mit orangen Kanten
		{ namen = { "Wand", "RaumHuelle" }, stoff = M.Basalt, zu = M.Metal, farbe = KREIDE, streuung = 0.05, variante = "BD_Blech" },
		{ namen = { "Eckleiste" }, farbe = SIGNAL },
		{ namen = { "Deckenbalken", "Fensterrahmen", "Fensterpfosten", "Fensterbank", "Fenstersturz", "Tuerrahmen" }, zu = M.Metal, farbe = c(164, 154, 138), rest = 0.2 },
		{ namen = { "Flachdach" }, zu = M.Metal, farbe = c(168, 158, 142), rest = 0.3, variante = "BD_Blech" },
		{ namen = { "Esse", "Schlotring", "Schlotfuss" }, zu = M.Rock, farbe = c(142, 126, 112), rest = 0.3, variante = "BD_Fels" },
		{ namen = { "Tuer" }, farbe = SIGNAL },
		{ namen = { "Fenster" }, stoff = M.Neon, farbe = c(255, 214, 158) },
		{ namen = { "Fenster" }, farbe = c(76, 88, 94), spiegel = 0.14 },
		{ namen = { "Tuerlampe", "Hallenlampe" }, farbe = WARM },
		-- Felsbecken mit Lava, kleine Schlote (Hornitos), Vorratskisten
		{ namen = { "Beckenrand", "Lavabecken" }, zu = M.Rock, farbe = c(134, 118, 106), rest = 0.3, variante = "BD_Fels" },
		{ namen = { "Kiste" }, stoff = M.Metal, walze = true, zu = M.Rock, farben = { c(148, 128, 112), c(140, 124, 110) }, streuung = 0.12, variante = "BD_Fels" },
		-- Über der Mitte hängt an zwei Drahtseilen die Messkapsel der Forscher (in der Lavagrube ist es der Gießtiegel)
		{ namen = { "Tiegelrand" }, ab = 13, farbe = SIGNAL },
		{ namen = { "Riesentiegel" }, zu = M.Metal, farbe = c(158, 148, 132), variante = "BD_Blech" },
		{ namen = { "Riesenkette" }, farbe = c(118, 110, 104) },
		{ namen = { "Tiegelrand" }, zu = M.Rock, farbe = c(124, 106, 94), rest = 0.3 },
		{ namen = { "Kiste" }, stoff = M.Basalt, ab = 5, zu = M.Rock, farbe = c(150, 133, 118), variante = "BD_Fels" },
		{ namen = { "Kiste" }, stoff = M.Basalt, zu = M.WoodPlanks, farben = { c(182, 150, 112), c(172, 142, 108) }, streuung = 0.12, variante = "BD_Kistenholz" },
		{ namen = { "Schlackenkruste" }, bis = 4.4, zu = M.Leather, farbe = c(166, 150, 122), rest = 0.3 }, -- Planen auf den Kisten
		{ namen = { "Schlackenkruste" }, zu = M.Slate, farbe = c(132, 116, 104), rest = 0.3, variante = "BD_Schlacke" },
		{ namen = { "Tiegelglut", "Turmglut" }, fort = true }, -- Glut am Tiegel der Gießerei
		-- Kleinzeug
		{ namen = { "Detail" }, stoff = M.Basalt, farbe = c(134, 120, 108), rest = 0.6 },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 90, 24), zu = M.Metal, farbe = c(164, 118, 80) },
		{ namen = { "Detail" }, stoff = M.Metal, farbe = c(130, 120, 110), rest = 0.5 },
		{ namen = { "Detail" }, stoff = M.Slate, farbe = c(142, 130, 120), rest = 0.4 },
		{ namen = { "Stein" }, zu = M.Rock, farbe = c(140, 124, 112), rest = 0.4 },
		{ namen = { "Obsidian" }, farbe = c(86, 78, 80), rest = 0.5 },
		{ namen = { "Stamm", "Ast" }, farbe = c(112, 96, 84), rest = 0.4 }, -- verkohlte Bäume, grau von Asche
		{ namen = { "Berg", "Schlackenhuegel", "Vulkanhang", "Vulkankegel", "Kettenturm" }, farbe = c(112, 98, 90), rest = 0.5 },
	}, MANNSCHAFT }),
	nurHoch = { "BD_Schlacke" },
	schatten = { Flachdach = true },
	land = { [M.Sandstone] = c(116, 102, 94), [M.CrackedLava] = c(232, 156, 74) },
	schritt = { [M.Pebble] = { 1, 1.1 }, [M.Metal] = { 1.1, 1 } },
	lampenAus = { Pfeilerlicht = true, Turmlicht = true },
	treiben = { Rate = 22, LightInfluence = 1, LightEmission = 0, Color = ColorSequence.new(c(128, 120, 114)) }, -- Ascheflocken statt Funken
	sonne = { richtung = V(0.561, 0.801, -0.208), uhr = 9.667, breiten = { 35.4, 11.4, -35.4, -11.4 } }, -- Vormittag, die Sonne kommt durch die Aschewolken
	licht = {
		hoch = {
			["Lighting.Brightness"] = 2.4,
			["Lighting.ShadowSoftness"] = 0.24,
			["Lighting.Ambient"] = c(168, 161, 153),
			["Lighting.OutdoorAmbient"] = c(172, 168, 164),
			["Lighting.EnvironmentDiffuseScale"] = 0.4,
			["Lighting.ColorShift_Top"] = c(36, 26, 14),
			["Lighting.ExposureCompensation"] = 0.2,
			["Atmosphere.Density"] = 0.34,
			["Atmosphere.Haze"] = 2.6,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(188, 178, 168),
			["Atmosphere.Decay"] = c(136, 118, 106),
			["Atmosphere.Glare"] = 0.2,
			["Clouds.Cover"] = 0.72,
			["Clouds.Density"] = 0.6,
			["Clouds.Color"] = c(196, 186, 178),
			["ColorCorrectionEffect.TintColor"] = c(255, 250, 243),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = 0.06,
			["BloomEffect.Intensity"] = 0.6,
			["SunRaysEffect.Intensity"] = 0.05,
		},
		flach = {
			["Lighting.ClockTime"] = 14, -- auf dem Server ist es Nacht: Auch ohne Schatten soll hier Tag sein
			["Lighting.Brightness"] = 2.1,
			["Lighting.Ambient"] = c(156, 152, 148),
			["Lighting.OutdoorAmbient"] = c(156, 152, 148),
			["Lighting.ExposureCompensation"] = 0.1,
			["Atmosphere.Density"] = 0.32,
			["Atmosphere.Haze"] = 2.2,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(190, 180, 170),
			["Atmosphere.Decay"] = c(138, 120, 108),
			["ColorCorrectionEffect.TintColor"] = c(255, 250, 244),
			["ColorCorrectionEffect.Contrast"] = 0.34,
			["ColorCorrectionEffect.Saturation"] = 0.12,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	strahler = {
		{ ort = V(-110, 10.35, -97.66), ziel = V(-110, 0, -88), weit = 44, hell = 4.5, winkel = 115, farbe = WARM },
		{ ort = V(-36, 10.35, -97.66), ziel = V(-36, 0, -88), weit = 44, hell = 4.5, winkel = 115, farbe = WARM },
		{ ort = V(36, 10.35, -97.66), ziel = V(36, 0, -88), weit = 44, hell = 4.5, winkel = 115, farbe = WARM },
		{ ort = V(110, 10.35, -97.66), ziel = V(110, 0, -88), weit = 44, hell = 4.5, winkel = 115, farbe = WARM },
		{ ort = V(-42.5, 8.2, 9.1), ziel = V(-42.5, 0, 9.2), weit = 22, hell = 1.4, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(42.5, 8.2, 9.1), ziel = V(42.5, 0, 9.2), weit = 22, hell = 1.4, winkel = 150, farbe = WARM, halle = true },
	},
	rand = { 0, 0, 0.2 },
	anbau = { teile = { 0, 190, 1000 }, schatten = 0, netze = 200 },
	fenster = { rahmen = c(164, 154, 138), bank = c(186, 176, 160), stoff = { SIGNAL, c(134, 148, 146), c(178, 166, 140) } },
	mauerwerk = { stil = "lavaKrater", teile = { 0, 1050, 3180 }, stoffe = { fels = "BD_Fels", asche = "BD_Schlacke", tuer = "BD_Blech", blech = "BD_Blech" } },
}

return B
