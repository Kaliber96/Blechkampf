--!strict
-- BildWueste: neues Aussehen der Karten Wüstenfort, Atomsiedlung und Kristallhöhle. Gesammelt in Kartenbild.luau, die Felder erklärt Bildart.luau, ein Beispiel ist BildPolar.luau.
-- Wüstenfort und Atomsiedlung haben dieselbe Welt und müssen sich doch auf den ersten Blick unterscheiden: hier eine Festung aus Sandstein und Lehmputz in der Nachmittagssonne,
-- dort eine verlassene Vorstadt mit gestrichenen Holzhäusern, rissigem Asphalt und Staub. Die Kristallhöhle ist dunkler, nasser Fels mit Grubenholz und leuchtenden Kristallen.
-- Keine Strahlenzeichen, keine Zeichen eines Glaubens, keine Schrift.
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
-- Die Mannschaften bleiben zu erkennen, aber als alte Farbe statt als Leuchten
local ROT, BLAU = c(255, 90, 78), c(77, 141, 255)
local MANNSCHAFT: { Anstrich } = {
	{ namen = { "Detail", "Pfeilerlicht" }, stoff = M.Neon, von = ROT, zu = M.Metal, farbe = c(158, 70, 56) },
	{ namen = { "Detail", "Pfeilerlicht" }, stoff = M.Neon, von = BLAU, zu = M.Metal, farbe = c(66, 96, 148) },
	{ namen = { "Teamfahne" }, von = ROT, farbe = c(158, 66, 54), rest = 0.3 },
	{ namen = { "Teamfahne" }, von = BLAU, farbe = c(62, 90, 142), rest = 0.3 },
	{ namen = { "Leib", "Kopf", "ArmL", "ArmR", "Tuch" }, matt = 0.55 },
	{ namen = { "Augen" }, matt = 0.4 },
	{ namen = { "Detail" }, stoff = M.Leather, matt = 0.5 },
	{ namen = { "Raum", "Laeufer", "Vogel", "Vogelfluegel" }, matt = 0.5 },
}
local WARM = c(255, 204, 142)

-- ---------- Wüstenfort: Festung aus Sandsteinquadern und Lehmputz, Boden aus festgetretener Erde ----------
local FHELL, FTUERKIS = c(214, 190, 150), c(88, 134, 132)
local FORT: { Anstrich } = {
	{ namen = { "Lichthof", "Turmlicht" }, fort = true }, -- farbiger Schein an der Mauer
	{ namen = { "Fassade" }, stoff = M.Neon, fort = true }, -- leuchtende Augen
	{ namen = { "Boden" }, zu = M.Concrete, farbe = c(204, 169, 122), variante = "BD_BetonFleck" }, -- festgetretener Sand
	{ namen = { "Weg", "Mittelfeld", "Schwelle" }, zu = M.Brick, farbe = c(204, 182, 146), variante = "BD_Quader" },
	{ namen = { "Hallenboden" }, zu = M.Concrete, farbe = c(204, 182, 146), variante = "BD_BetonFleck" },
	{ namen = { "Teamstreifen" }, zu = M.Concrete, matt = 0.45, variante = "BD_BetonFleck" },
	{ namen = { "Wegrand" }, zu = M.Limestone, farbe = c(178, 154, 116) },
	{ namen = { "Mittelring" }, zu = M.Limestone, farbe = c(176, 132, 98) },
	{ namen = { "Streifen" }, zu = M.SmoothPlastic, farbe = c(204, 184, 146) },
	{ namen = { "Sandwelle", "Sandwehe", "Lehmfleck" }, farbe = c(188, 162, 120), rest = 0.15 },
	{ namen = { "Gelaende" }, farbe = c(198, 168, 120) },
	-- Mauer rundherum: große Quader
	{ namen = { "RaumHuelle" }, stoff = M.Sandstone, von = c(152, 104, 64), zu = M.Brick, farbe = c(196, 172, 136), variante = "BD_Quader" },
	{ namen = { "Mauerkrone", "Pfeiler" }, zu = M.Limestone, farbe = c(204, 180, 140) },
	{ namen = { "Mauerlicht" }, zu = M.Limestone, farbe = c(166, 112, 80) },
	-- Türme aus Quadern, Häuser verputzt, die dunklen Schenkel der Winkel aus Bruchstein
	{ namen = { "Wand" }, stoff = M.Sandstone, ab = 14.9, ueber = 7.4, walze = false, zu = M.Brick, farbe = c(200, 176, 140), streuung = 0.06, variante = "BD_Quader" },
	{ namen = { "Wand" }, stoff = M.Sandstone, walze = true, zu = M.Concrete, farbe = c(218, 182, 136), variante = "BD_Beton" },
	{ namen = { "Wand" }, stoff = M.Sandstone, von = c(195, 134, 79), zu = M.Brick, farbe = c(200, 174, 138), streuung = 0.08, variante = "BD_Bruchstein" },
	{ namen = { "Wand", "RaumHuelle" }, stoff = M.Sandstone, zu = M.Concrete, farbe = c(216, 180, 134), streuung = 0.08, variante = "BD_Beton" },
	{ namen = { "Sockel", "Haussockel", "Turmsockel", "Obelisksockel" }, zu = M.Brick, farbe = c(168, 144, 110), rest = 0.1, variante = "BD_Bruchstein" },
	{ namen = { "Bruestung", "Flachdach", "Balkon", "Fackelpfeiler" }, zu = M.Limestone, farbe = FHELL, rest = 0.2 },
	{ namen = { "Kopfleiste", "Zinne" }, zu = M.Limestone, farbe = c(208, 184, 144), rest = 0.2 },
	{ namen = { "Kante", "Eckleiste", "Deckenbalken", "Kuppelring" }, zu = M.Limestone, farbe = c(178, 146, 106), rest = 0.2 },
	{ namen = { "Musterband" }, zu = M.Slate, farbe = c(172, 104, 74), rest = 0.15 }, -- gebrannter Ton statt Türkis: Das Fort bleibt in Erdfarben
	{ namen = { "Goldkuppel" }, zu = M.Concrete, farbe = c(196, 142, 102), rest = 0.3 }, -- Kuppel aus Lehm; ihr goldener Knauf wird ein Tonknauf
	{ namen = { "Kuppelspitze" }, zu = M.Slate, farbe = c(168, 112, 80) },
	{ namen = { "Nische" }, zu = M.SmoothPlastic, farbe = c(112, 86, 62), rest = 0.2 },
	{ namen = { "Turmschlitz" }, farbe = c(74, 58, 44) },
	{ namen = { "Fensterrahmen", "Fensterpfosten", "Fensterbank", "Fenstersturz", "Tuerrahmen" }, zu = M.Wood, farbe = c(142, 106, 72), rest = 0.1, variante = "BD_Balken" },
	{ namen = { "Fenster" }, stoff = M.Neon, farben = { c(226, 174, 106), c(204, 152, 92) } },
	{ namen = { "Fenster" }, farbe = c(74, 60, 46), spiegel = 0.06 },
	{ namen = { "Tuer" }, zu = M.WoodPlanks, farbe = c(150, 114, 78), variante = "BD_Kistenholz" },
	{ namen = { "Tuerlampe", "Hallenlampe" }, farbe = WARM },
	{ namen = { "Balkenkopf", "Segelmast", "Stock" }, zu = M.Wood, farbe = c(140, 106, 74), rest = 0.2, variante = "BD_Balken" },
	-- Deckung
	{ namen = { "Kiste" }, stoff = M.WoodPlanks, farbe = c(208, 168, 128), streuung = 0.2, variante = "BD_Kistenholz" },
	{ namen = { "Kiste", "Sandsack" }, stoff = M.Sand, zu = M.Leather, farbe = c(196, 172, 128), streuung = 0.18 },
	{ namen = { "Sandsack", "Sackfuge" }, farbe = c(172, 148, 108), rest = 0.3 },
	{ namen = { "Kiste" }, stoff = M.Slate, zu = M.Slate, farben = { c(184, 124, 92), c(196, 142, 104), c(170, 110, 82) }, streuung = 0.18 }, -- Tonkrüge
	{ namen = { "Krughals", "Krugrand", "Tonkrug" }, farbe = c(178, 118, 88), rest = 0.4 },
	{ namen = { "Krugmuster" }, farbe = c(218, 196, 156) },
	-- Stoffe: ausgeblichen
	{ namen = { "Tuchbahn", "Wandteppich", "Markise" }, matt = 0.45 },
	{ namen = { "Sonnensegel" }, von = c(216, 88, 56), farbe = c(196, 120, 88) },
	{ namen = { "Sonnensegel" }, farbe = c(226, 210, 174) },
	{ namen = { "Tuchborte", "Markisenstreifen", "Segelseil" }, farbe = c(214, 196, 160) },
	{ namen = { "Detail" }, stoff = M.Leather, von = c(96, 48, 96), farbe = c(152, 102, 108) },
	-- Bilder an den Wänden
	{ namen = { "Fassade" }, stoff = M.Slate, farbe = FTUERKIS },
	{ namen = { "Fassade" }, stoff = M.Carpet, farbe = c(172, 106, 82) },
	{ namen = { "Fassade" }, stoff = M.Sandstone, zu = M.Limestone, farbe = FHELL },
	{ namen = { "Fassade" }, stoff = M.WoodPlanks, farbe = c(150, 114, 78) },
	{ namen = { "Fassade" }, stoff = M.Wood, matt = 0.4 },
	{ namen = { "Fassade" }, matt = 0.45 },
	{ namen = { "Feuerschale" }, farbe = c(134, 106, 76), rest = 0.3 },
	{ namen = { "Feuer", "F1", "F2", "F3" }, matt = 0.12 },
	{ namen = { "Kaktus", "Kaktusarm", "Kaktuskopf" }, farbe = c(122, 138, 94), rest = 0.4 },
	{ namen = { "Halm" }, farbe = c(188, 166, 112), rest = 0.4 },
	{ namen = { "Detail" }, stoff = M.Grass, farbe = c(128, 138, 88), rest = 0.4 },
	{ namen = { "Stein" }, farbe = c(168, 142, 106), rest = 0.3 },
	{ namen = { "Palmstamm" }, farbe = c(142, 116, 86), rest = 0.3 },
	{ namen = { "Palmwedel" }, farbe = c(126, 140, 86), rest = 0.5 },
}
local WUESTENFERNE: { Anstrich } = {
	{ namen = { "Detail" }, stoff = M.Neon, farbe = WARM },
	{ namen = { "Detail" }, stoff = M.Sandstone, zu = M.Limestone, farbe = c(196, 170, 130), rest = 0.4 },
	{ namen = { "Detail" }, stoff = M.Metal, farbe = c(112, 98, 80), rest = 0.45 },
	{ namen = { "Detail" }, stoff = M.Carpet, farbe = c(168, 146, 112) },
	{ namen = { "Detail" }, matt = 0.45 },
	{ namen = { "FluegelL", "FluegelR" }, matt = 0.4 },
	{ namen = { "Duene", "Duenenhang", "Schutthang" }, farbe = c(206, 178, 132), rest = 0.4 },
	{ namen = { "Tafelberg", "Deckschicht", "Felsband", "Felsbogen" }, farbe = c(190, 146, 112), rest = 0.4 },
	{ namen = { "Pyramide" }, zu = M.Limestone, farbe = c(202, 174, 130), rest = 0.4 },
	{ namen = { "Obelisk" }, zu = M.Limestone, farbe = c(208, 182, 138) },
	{ namen = { "Obeliskspitze" }, zu = M.Limestone, farbe = c(196, 152, 104) },
	{ namen = { "Obeliskband" }, matt = 0.45 },
}
B["Wüstenfort"] = {
	anstrich = alle({ FORT, MANNSCHAFT, WUESTENFERNE }),
	nurHoch = { "BD_Kistenholz", "BD_Balken" },
	schatten = { Mauerkrone = true, Flachdach = true, Zinne = true },
	ferne = true,
	land = { [M.Sand] = c(212, 180, 130), [M.Sandstone] = c(178, 128, 94), [M.Limestone] = c(196, 154, 120) },
	lampenAus = { Attachment = true, Turmlicht = true, Tuerlampe = true, Pfeilerlicht = true },
	treiben = { Rate = 8, LightInfluence = 1, LightEmission = 0, Color = ColorSequence.new(c(226, 202, 156)) }, -- Sandstaub
	sonne = { richtung = V(-0.561, 0.801, -0.208), uhr = 14.333, breiten = { 35.4, 11.4, -35.4, -11.4 } },
	licht = {
		hoch = {
			["Lighting.Brightness"] = 2.8,
			["Lighting.ShadowSoftness"] = 0.12,
			["Lighting.Ambient"] = c(134, 130, 122),
			["Lighting.OutdoorAmbient"] = c(166, 162, 156),
			["Lighting.EnvironmentDiffuseScale"] = 0.4,
			["Lighting.ColorShift_Top"] = c(62, 40, 6),
			["Lighting.ExposureCompensation"] = -0.1,
			["Atmosphere.Density"] = 0.28,
			["Atmosphere.Haze"] = 1.7,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(216, 196, 160),
			["Atmosphere.Decay"] = c(160, 134, 100),
			["Atmosphere.Glare"] = 0.35,
			["ColorCorrectionEffect.TintColor"] = c(255, 247, 233),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = -0.08,
			["BloomEffect.Intensity"] = 0.6,
			["SunRaysEffect.Intensity"] = 0.1,
		},
		flach = {
			["Lighting.Ambient"] = c(119, 113, 104),
			["Lighting.OutdoorAmbient"] = c(140, 134, 126),
			["Lighting.ExposureCompensation"] = 0,
			["Atmosphere.Density"] = 0.28,
			["Atmosphere.Haze"] = 1.7,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(212, 192, 158),
			["Atmosphere.Decay"] = c(158, 134, 104),
			["ColorCorrectionEffect.TintColor"] = c(255, 247, 235),
			["ColorCorrectionEffect.Contrast"] = 0.22,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	strahler = {
		{ ort = V(-66, 10.35, -63.04), ziel = V(-66, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM }, -- die Mauer im Norden steht im eigenen Schatten
		{ ort = V(0, 10.35, -63.04), ziel = V(0, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(66, 10.35, -63.04), ziel = V(66, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(-41.5, 8.45, -44.6), ziel = V(-41.5, 0, -44.5), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(41.5, 8.45, -44.6), ziel = V(41.5, 0, -44.5), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
	},
	anbau = { teile = { 0, 190, 1000 }, schatten = 0, netze = 100, laub = { krone = 0, palme = 3 } },
	fenster = { rahmen = c(142, 106, 72), bank = c(196, 170, 130), stoff = { c(176, 112, 84), c(204, 176, 128), c(104, 138, 132) } },
	mauerwerk = { stil = "wuesteFort", teile = { 0, 750, 2480 }, stoffe = { sockel = "BD_Bruchstein", stein = "BD_Bruchstein", holz = "BD_Balken", bretter = "BD_Kistenholz" } },
}

-- ---------- Atomsiedlung: verlassene Vorstadt. Gestrichene Bretterhäuser, Schornsteine aus Ziegeln, Asphalt mit Rissen, über allem heller Staub ----------
-- blasse Hausfarben: Mintgrün, Creme, Taubenblau, Altrosa
local LATTEN = { c(186, 200, 178), c(204, 184, 142), c(178, 194, 202), c(208, 182, 166) }
local WEISS, GRAUHOLZ, STAHL = c(218, 212, 196), c(150, 138, 120), c(150, 148, 142)
-- Jedes Haus hat eine Farbe: Die Siedlung ist in Felder geteilt, Nachbarfelder sind verschieden gestrichen
local function haeuser(): { Anstrich }
	local l: { Anstrich } = {}
	for i, x in { { -200, -82 }, { -82, -40 }, { -40, 40 }, { 40, 82 }, { 82, 200 } } do
		for j, zz in { { -100, -22 }, { -22, 12 }, { 12, 100 } } do
			table.insert(l, { namen = { "Wand" }, stoff = M.Sandstone, ort = { x[1], x[2], zz[1], zz[2] }, zu = M.WoodPlanks, farbe = LATTEN[(i + j * 2) % 4 + 1], streuung = 0.03, variante = "BD_Bretter" })
		end
	end
	return l
end
B.Atomsiedlung = {
	anstrich = alle({
		{
			{ namen = { "Lichthof", "Turmlicht" }, fort = true },
			{ namen = { "Fassade" }, stoff = M.Neon, fort = true },
			{ namen = { "Fassade" }, stoff = M.Carpet, farbe = c(176, 158, 138) },
			{ namen = { "Fassade" }, stoff = M.Metal, bis = 1.6, matt = 0.7 },
			{ namen = { "Pyramide", "Felsbogen" }, farbe = c(178, 162, 138), rest = 0.4 }, -- Abraumhalden am Horizont
			-- Straße und Gehwege
			{ namen = { "Boden" }, zu = M.Concrete, farbe = c(222, 202, 166), variante = "BD_Lehmputz" }, -- heller, festgefahrener Kies unter Staub (gröberer Schotter war zu dunkel): Asphalt überall wäre zu dunkel, Gegner heben sich darauf schlechter ab
			{ namen = { "Weg", "Mittelfeld", "Schwelle" }, zu = M.Asphalt, farbe = c(180, 168, 148), variante = "BD_Asphalt" }, -- die Straßen
			{ namen = { "Hallenboden" }, zu = M.Concrete, farbe = c(190, 172, 142), variante = "BD_BetonFleck" },
			{ namen = { "Teamstreifen" }, zu = M.Concrete, matt = 0.45, variante = "BD_BetonFleck" },
			{ namen = { "Wegrand", "Mittelring" }, zu = M.Concrete, farbe = c(188, 180, 162) }, -- Bordstein
			{ namen = { "Streifen" }, zu = M.SmoothPlastic, farbe = c(206, 186, 130) }, -- alte gelbe Mittellinie
			{ namen = { "Sandwelle", "Sandwehe", "Lehmfleck" }, farbe = c(172, 158, 134), rest = 0.15 }, -- angewehter Staub
			{ namen = { "Gelaende" }, farbe = c(200, 172, 126) },
			-- Mauer rundherum: abblätternder Putz auf Betonsteinen
			{ namen = { "Mauer" }, zu = M.Concrete, farbe = c(184, 165, 132), variante = "BD_PutzBlatt" },
			-- die drei begehbaren Häuser in der Mitte: zwei aus Brettern, eines aus Ziegeln
			{ namen = { "RaumHuelle" }, stoff = M.Sandstone, ort = { -100, -40, -60, 60 }, zu = M.WoodPlanks, farbe = LATTEN[2], variante = "BD_Bretter" },
			{ namen = { "RaumHuelle" }, stoff = M.Sandstone, ort = { 40, 100, -60, 60 }, zu = M.WoodPlanks, farbe = LATTEN[1], variante = "BD_Bretter" },
			{ namen = { "RaumHuelle" }, stoff = M.Sandstone, ort = { -40, 40, -60, 60 }, zu = M.Brick, farbe = c(178, 154, 136), variante = "BD_Backstein" },
			{ namen = { "RaumHuelle" }, stoff = M.Sandstone, zu = M.Concrete, farbe = c(184, 165, 132), variante = "BD_PutzBlatt" },
			{ namen = { "Mauerkrone", "Pfeiler" }, zu = M.Concrete, farbe = c(176, 168, 150) },
			{ namen = { "Mauerlicht" }, zu = M.Metal, farbe = c(142, 132, 116) },
			-- Häuser
			{ namen = { "Wand" }, stoff = M.Sandstone, ab = 14.9, ueber = 7.4, walze = false, zu = M.Brick, farbe = c(178, 154, 136), streuung = 0.06, variante = "BD_Backstein" },
			{ namen = { "Wand" }, stoff = M.Sandstone, walze = true, zu = M.CorrodedMetal, farbe = c(228, 212, 174), variante = "BD_BlechAlt" }, -- Wassertanks
			{ namen = { "Wand" }, stoff = M.Sandstone, von = c(195, 134, 79), zu = M.Brick, farbe = c(178, 154, 136), streuung = 0.06, variante = "BD_Backstein" },
		},
		haeuser(),
		{
			{ namen = { "Sockel", "Haussockel", "Turmsockel" }, zu = M.Concrete, farbe = c(156, 150, 136), rest = 0.1, variante = "BD_BetonFleck" },
			{ namen = { "Bruestung", "Balkon", "Kopfleiste", "Zinne", "Musterband", "Eckleiste", "Kante" }, zu = M.Wood, farbe = WEISS, rest = 0.12 }, -- weiß gestrichene Leisten
			{ namen = { "Flachdach", "Deckenbalken" }, zu = M.Wood, farbe = GRAUHOLZ, rest = 0.2 },
			{ namen = { "Goldkuppel" }, zu = M.CorrodedMetal, farbe = c(176, 174, 164), rest = 0.2, variante = "BD_BlechAlt" },
			{ namen = { "Kuppelspitze", "Kuppelring" }, zu = M.Metal, farbe = STAHL },
			{ namen = { "Nische" }, zu = M.SmoothPlastic, farbe = c(92, 90, 84), rest = 0.2 },
			{ namen = { "Turmschlitz" }, farbe = c(70, 68, 64) },
			{ namen = { "Fensterrahmen", "Fensterpfosten", "Fensterbank", "Fenstersturz", "Tuerrahmen" }, zu = M.Wood, farbe = WEISS, rest = 0.1 },
			{ namen = { "Fenster" }, stoff = M.Neon, zu = M.SmoothPlastic, farbe = c(92, 104, 108), spiegel = 0.12 }, -- hier wohnt niemand mehr
			{ namen = { "Fenster" }, farbe = c(78, 86, 88), spiegel = 0.12 },
			{ namen = { "Tuer" }, zu = M.WoodPlanks, farbe = c(150, 122, 98), variante = "BD_Kistenholz" },
			{ namen = { "Tuerlampe", "Hallenlampe" }, farbe = WARM },
			{ namen = { "Balkenkopf", "Segelmast", "Stock" }, zu = M.Wood, farbe = GRAUHOLZ, rest = 0.2 },
			{ namen = { "Fackelpfeiler" }, zu = M.Concrete, farbe = c(164, 158, 144), rest = 0.15, variante = "BD_BetonFleck" },
			{ namen = { "Feuerschale" }, farbe = c(120, 112, 100), rest = 0.3 },
			{ namen = { "Feuer", "F1", "F2", "F3" }, matt = 0.12 },
			-- Deckung: Umzugskisten, Säcke, Blechtonnen
			{ namen = { "Kiste" }, stoff = M.WoodPlanks, farbe = c(182, 166, 142), streuung = 0.2, variante = "BD_Kistenholz" },
			{ namen = { "Kiste" }, stoff = M.Sand, zu = M.Leather, farbe = c(178, 168, 146), streuung = 0.18 },
			{ namen = { "Sandsack", "Sackfuge" }, farbe = c(158, 148, 126), rest = 0.3 },
			{ namen = { "Kiste" }, stoff = M.Slate, zu = M.CorrodedMetal, farben = { c(176, 174, 164), c(166, 178, 170), c(186, 170, 150) }, streuung = 0.18, variante = "BD_BlechAlt" },
			{ namen = { "Krughals", "Krugrand", "Krugmuster", "Tonkrug" }, zu = M.Metal, farbe = STAHL, rest = 0.2 },
			{ namen = { "Tuchbahn", "Wandteppich", "Markise" }, matt = 0.6 },
			{ namen = { "Sonnensegel" }, von = c(216, 88, 56), farbe = c(170, 150, 134) },
			{ namen = { "Sonnensegel" }, farbe = c(208, 202, 186) },
			{ namen = { "Detail" }, stoff = M.Leather, von = c(96, 48, 96), farbe = c(132, 122, 128) },
			{ namen = { "Tuchborte", "Markisenstreifen", "Segelseil" }, farbe = c(206, 200, 184) },
			-- Bilder an den Wänden: Erker, Türen, Balkone in Weiß und grauem Holz
			{ namen = { "Fassade" }, stoff = M.Slate, zu = M.Wood, farbe = c(146, 160, 154) },
			{ namen = { "Fassade" }, stoff = M.Sandstone, zu = M.Wood, farbe = WEISS },
			{ namen = { "Fassade" }, stoff = M.WoodPlanks, farbe = GRAUHOLZ },
			{ namen = { "Fassade" }, stoff = M.Wood, von = c(120, 80, 48), farbe = WEISS },
			{ namen = { "Fassade" }, stoff = M.Wood, matt = 0.5 },
			{ namen = { "Fassade" }, matt = 0.5 },
			-- was noch wächst, ist vertrocknet
			{ namen = { "Kaktus", "Kaktusarm", "Kaktuskopf" }, farbe = c(134, 140, 108), rest = 0.4 },
			{ namen = { "Halm" }, farbe = c(180, 166, 122), rest = 0.4 },
			{ namen = { "Detail" }, stoff = M.Grass, farbe = c(146, 142, 100), rest = 0.4 },
			{ namen = { "Stein" }, ort = { -35, -34.2, 10.8, 11.6 }, fort = true }, -- lehnte vor der Leiste einer Kiste und verdeckte sie
			{ namen = { "Stein" }, farbe = c(152, 146, 134), rest = 0.3 },
			{ namen = { "Palmstamm" }, farbe = c(138, 124, 106), rest = 0.3 },
			{ namen = { "Palmwedel" }, farbe = c(158, 146, 98), rest = 0.5 },
			{ namen = { "Kuehlturm" }, farbe = c(196, 188, 174) },
			{ namen = { "Kuehlturmband" }, matt = 0.5 },
			{ namen = { "Duene", "Duenenhang", "Schutthang" }, farbe = c(188, 172, 144), rest = 0.4 },
			{ namen = { "Tafelberg", "Deckschicht", "Felsband" }, farbe = c(172, 152, 132), rest = 0.35 },
		},
		MANNSCHAFT,
		{
			{ namen = { "Detail" }, stoff = M.Neon, farbe = WARM },
			{ namen = { "Detail" }, stoff = M.Sandstone, zu = M.Concrete, farbe = c(176, 168, 152), rest = 0.4 },
			{ namen = { "Detail" }, stoff = M.Metal, farbe = c(118, 114, 106), rest = 0.45 },
			{ namen = { "Detail" }, stoff = M.Carpet, farbe = c(150, 142, 126) },
			{ namen = { "Detail" }, matt = 0.55 },
			{ namen = { "FluegelL", "FluegelR" }, matt = 0.4 },
		},
	}),
	nurHoch = { "BD_Kistenholz", "BD_BlechAlt" },
	schatten = { Mauerkrone = true, Flachdach = true },
	ferne = true,
	land = { [M.Sand] = c(188, 172, 142), [M.Sandstone] = c(150, 132, 114), [M.Limestone] = c(178, 162, 138) }, -- grauer Staub statt rotem Fels
	lampenAus = { Attachment = true, Turmlicht = true, Tuerlampe = true, Pfeilerlicht = true },
	treiben = { Rate = 12, LightInfluence = 1, LightEmission = 0, Color = ColorSequence.new(c(206, 194, 168)) }, -- Staub in der Luft
	sonne = { richtung = V(0.561, 0.801, -0.208), uhr = 9.667, breiten = { 35.4, 11.4, -35.4, -11.4 } }, -- Vormittag, die Sonne steht hoch im Osten
	licht = {
		hoch = {
			["Lighting.Brightness"] = 2.7,
			["Lighting.ShadowSoftness"] = 0.22,
			["Lighting.Ambient"] = c(133, 131, 126),
			["Lighting.OutdoorAmbient"] = c(165, 163, 158),
			["Lighting.EnvironmentDiffuseScale"] = 0.4,
			["Lighting.ColorShift_Top"] = c(58, 40, 10),
			["Lighting.ExposureCompensation"] = -0.1,
			["Atmosphere.Density"] = 0.36,
			["Atmosphere.Haze"] = 2.6,
			["Atmosphere.StartDistance"] = 55,
			["Atmosphere.Color"] = c(206, 196, 174),
			["Atmosphere.Decay"] = c(154, 142, 118),
			["Atmosphere.Glare"] = 0.5,
			["ColorCorrectionEffect.TintColor"] = c(254, 249, 238),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = -0.12,
			["BloomEffect.Intensity"] = 0.6,
			["SunRaysEffect.Intensity"] = 0.06,
		},
		flach = {
			["Lighting.Ambient"] = c(119, 116, 109),
			["Lighting.OutdoorAmbient"] = c(139, 136, 129),
			["Lighting.ExposureCompensation"] = 0,
			["Atmosphere.Density"] = 0.34,
			["Atmosphere.Haze"] = 2.4,
			["Atmosphere.StartDistance"] = 55,
			["Atmosphere.Color"] = c(202, 192, 172),
			["Atmosphere.Decay"] = c(152, 140, 120),
			["ColorCorrectionEffect.TintColor"] = c(254, 249, 239),
			["ColorCorrectionEffect.Contrast"] = 0.22,
			["ColorCorrectionEffect.Saturation"] = -0.04,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	strahler = {
		{ ort = V(-66, 10.35, -63.04), ziel = V(-66, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(0, 10.35, -63.04), ziel = V(0, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(66, 10.35, -63.04), ziel = V(66, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(-89.5, 9.25, 21.5), ziel = V(-89.5, 0, 21.6), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(89.5, 9.25, 21.5), ziel = V(89.5, 0, 21.6), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
	},
	anbau = { teile = { 0, 190, 1086 }, schatten = 0, netze = 48, laub = { krone = 0, palme = 3 } },
	fenster = { rahmen = WEISS, bank = c(196, 188, 170), stoff = { c(176, 160, 140), c(150, 162, 152), c(186, 176, 152) } },
	mauerwerk = { stil = "wuesteSiedlung", teile = { 0, 750, 2348 }, stoffe = { sockel = "BD_BetonFleck", latten = "BD_Bretter", bretter = "BD_Kistenholz", rohr = "BD_BlechAlt" } },
}

-- ---------- Kristallhöhle: nasser Fels, Stollen aus Grubenholz, Lampen und leuchtende Kristalle ----------
local GRUBE, GRUBEHELL = c(147, 119, 91), c(172, 142, 107)
local FELS, FELSHELL = c(130, 127, 139), c(141, 137, 148)
local function grubenlicht(x: number, z: number, weg: Vector3): Bildart.Strahler
	return { ort = V(x, 10.35, z), ziel = V(x, 0, z) + weg * 9, weit = 38, hell = 4.4, winkel = 116, farbe = WARM }
end
B["Kristallhöhle"] = {
	anstrich = alle({
		{
			{ namen = { "Lichthof", "Mond", "Kristallkante" }, fort = true }, -- in einer Höhle scheint kein Mond; die Leuchtkanten der fernen Kristalle sahen aus wie Pfeile
			{ namen = { "Fassade" }, stoff = M.Neon, von = c(255, 60, 44), fort = true }, -- rote Augen im Stollen
			-- Boden: dunkler, glatt gelaufener Fels mit Pfützen; die Wege sind Bohlen zwischen Schienen
			{ namen = { "Boden" }, zu = M.Slate, farbe = c(134, 130, 134), variante = "BD_Schlacke" },
			{ namen = { "Kristall" }, stoff = M.SmoothPlastic, ueber = 20, fort = true }, -- ferne Büschel aus einem großen und zwei schrägen Kristallen: von unten sahen sie aus wie Pfeile
			{ namen = { "Weg", "Mittelfeld" }, zu = M.WoodPlanks, farbe = c(140, 118, 94), variante = "BD_Diele" },
			{ namen = { "Hallenboden" }, zu = M.WoodPlanks, farbe = c(164, 140, 112), variante = "BD_Diele" },
			{ namen = { "Teamstreifen" }, zu = M.WoodPlanks, matt = 0.4 },
			{ namen = { "Wegrand" }, zu = M.Metal, farbe = c(142, 134, 126) }, -- Schienen
			{ namen = { "Streifen" }, zu = M.SmoothPlastic, farbe = c(174, 160, 136) },
			{ namen = { "Mittelring" }, zu = M.Metal, farbe = c(136, 124, 112) },
			{ namen = { "Pfuetze" }, farbe = c(74, 88, 100), spiegel = 0.3 },
			{ namen = { "Felsriss" }, farbe = c(78, 76, 82) },
			{ namen = { "Hoehlenmoos", "Moos" }, farbe = c(96, 122, 104), rest = 0.3 },
			{ namen = { "Stein", "Schwelle" }, zu = M.Slate, farbe = c(120, 116, 122), rest = 0.3 },
			{ namen = { "Gelaende", "Berg" }, farbe = c(74, 72, 82), rest = 0.3 },
			-- Fels
			{ namen = { "Mauer" }, zu = M.Rock, farbe = c(136, 132, 142), variante = "BD_Mond" },
			{ namen = { "RaumHuelle" }, stoff = M.Slate, zu = M.Rock, farbe = c(136, 132, 142), variante = "BD_Mond" },
			{ namen = { "Mauerkrone", "Pfeiler", "Kante" }, zu = M.Slate, farbe = c(116, 112, 120), rest = 0.2 },
			{ namen = { "Mauerlicht" }, von = c(200, 128, 255), zu = M.Wood, farbe = GRUBE },
			{ namen = { "Wand" }, stoff = M.Rock, zu = M.Rock, farbe = FELS, streuung = 0.08, spiegel = 0.03, variante = "BD_Mond" },
			{ namen = { "Wand" }, stoff = M.Slate, zu = M.Rock, farbe = FELSHELL, streuung = 0.1, spiegel = 0.03, variante = "BD_Mond" },
			{ namen = { "Haussockel", "Sockel", "Tropfsteinfuss", "Felsfuss" }, zu = M.Slate, farbe = c(116, 112, 118), rest = 0.25, variante = "BD_Schlacke" },
			{ namen = { "Tropfstein", "Tropfsteinkopf", "Dachbrocken", "Deckenfels" }, zu = M.Slate, farbe = c(128, 122, 134), rest = 0.35, spiegel = 0.04 },
			{ namen = { "Dach", "First" }, zu = M.Slate, farbe = c(110, 104, 112), rest = 0.3 },
			-- Hütten der Bergleute und Grubenholz
			{ namen = { "Wand" }, stoff = M.WoodPlanks, zu = M.WoodPlanks, farbe = c(174, 144, 122), streuung = 0.08, variante = "BD_Kistenholz" },
			{ namen = { "RaumHuelle" }, stoff = M.WoodPlanks, farbe = c(150, 126, 100), rest = 0.3, variante = "BD_Kistenholz" },
			{ namen = { "Stuetzbalken", "Querbalken", "Strebe" }, zu = M.Wood, farbe = GRUBEHELL, rest = 0.3, variante = "BD_Balken" },
			{ namen = { "Eckleiste", "Deckenbalken", "Fensterrahmen", "Fensterpfosten", "Fensterbank", "Fenstersturz", "Tuerrahmen" }, zu = M.Wood, farbe = GRUBE, rest = 0.1, variante = "BD_Balken" },
			{ namen = { "Fenster" }, stoff = M.Neon, farben = { c(240, 186, 116), c(214, 158, 96) } },
			{ namen = { "Fenster" }, farbe = c(62, 58, 60), spiegel = 0.12 },
			{ namen = { "Tuer" }, zu = M.WoodPlanks, farbe = c(134, 108, 82), variante = "BD_Kistenholz" },
			{ namen = { "Tuerlampe", "Hallenlampe", "Grubenlampe" }, farbe = c(255, 208, 146) },
			{ namen = { "Turmlicht" }, farbe = c(255, 178, 110) },
			-- Loren, Kisten, Pilze
			{ namen = { "Kiste" }, stoff = M.CorrodedMetal, farbe = c(174, 132, 92), streuung = 0.18, variante = "BD_BlechAlt" },
			{ namen = { "Kiste" }, stoff = M.WoodPlanks, farbe = c(176, 148, 126), streuung = 0.18, variante = "BD_Kistenholz" },
			{ namen = { "Kiste" }, stoff = M.SmoothPlastic, zu = M.Slate, farbe = c(142, 134, 130), streuung = 0.14 },
			{ namen = { "Lorenrand", "Lorenrad", "Rad" }, zu = M.Metal, farbe = c(112, 104, 98), rest = 0.2 },
			{ namen = { "Lorenspalt" }, farbe = c(62, 58, 58) },
			{ namen = { "Erz" }, zu = M.Slate, farbe = c(122, 114, 118), rest = 0.3 },
			{ namen = { "Pilzkappe" }, stoff = M.SmoothPlastic, zu = M.Sandstone, matt = 0.4, streuung = 0.16 }, -- die Riesenpilze in der Ferne: raue Haut, jede Stufe des Huts ein wenig anders
			{ namen = { "Pilzstamm" }, zu = M.Limestone, farbe = c(206, 194, 190), rest = 0.3, streuung = 0.1 },
			{ namen = { "Pilzhut", "Pilzkrempe", "Pilzleuchten", "Pilzkappe", "Riesenhut", "Riesenkrempe" }, matt = 0.35 },
			-- Kristalle: Sie leuchten weiter, nur weniger grell
			{ namen = { "Riesenkristall" }, matt = 0.15 },
			{ namen = { "Kristall", "Kristallnadel", "Kristallspross", "Kristallstueck", "Wandkristall", "Haengekristall" }, matt = 0.15 },
			{ namen = { "Fassade" }, stoff = M.WoodPlanks, farbe = GRUBEHELL },
			{ namen = { "Fassade" }, stoff = M.Metal, ort = { -72, -51, 12, 28 }, zu = M.Slate, farbe = c(150, 138, 122), rest = 0.22 }, -- auf den zwei Loren bleibt das Erz heller, sonst heben sich Gegner davor schlechter ab
			{ namen = { "Fassade" }, stoff = M.Metal, ort = { 51, 70, -28, -14 }, zu = M.Slate, farbe = c(150, 138, 122), rest = 0.22 },
			{ namen = { "Fassade" }, stoff = M.Metal, zu = M.Rock, farbe = c(124, 120, 130), rest = 0.05 }, -- Erzader, fast in der Farbe der Wand: In kräftigem Gold sah sie mit ihrer Spitze aus wie ein Pfeil
			{ namen = { "Fassade" }, stoff = M.Wood, farbe = GRUBE, rest = 0.3 },
			{ namen = { "Fassade" }, matt = 0.35 },
		},
		MANNSCHAFT,
		{
			{ namen = { "Detail" }, stoff = M.Neon, matt = 0.25 },
			{ namen = { "Detail" }, stoff = M.Slate, farbe = c(98, 94, 102), rest = 0.45 },
			{ namen = { "Detail" }, stoff = M.Metal, farbe = c(108, 102, 98), rest = 0.45 },
			{ namen = { "Detail" }, stoff = M.Wood, farbe = GRUBE, rest = 0.3 },
			{ namen = { "Detail" }, matt = 0.35 },
			{ namen = { "FluegelL", "FluegelR" }, matt = 0.4 },
		},
	}),
	nurHoch = { "BD_Balken", "BD_BlechAlt" },
	ferne = true,
	land = { [M.Rock] = c(94, 88, 100), [M.Basalt] = c(66, 60, 74), [M.Limestone] = c(119, 107, 112) }, -- Lagen in der Höhlenwand: dunkel, mittel, hell
	glut = { c(66, 62, 74), c(26, 25, 34) },
	lampenAus = { Turmlicht = true, Tuerlampe = true, Pfeilerlicht = true },
	treiben = { Rate = 6, LightInfluence = 0.6, LightEmission = 0.2, Color = ColorSequence.new(c(168, 190, 200)) }, -- feiner Wasserdunst
	licht = {
		hoch = {
			["Sky.StarCount"] = 0, -- über der Höhle ist Fels, kein Himmel
			["Sky.MoonAngularSize"] = 0,
			["Lighting.Brightness"] = 5,
			["Lighting.ShadowSoftness"] = 0.1,
			["Lighting.Ambient"] = c(130, 127, 130),
			["Lighting.OutdoorAmbient"] = c(143, 140, 143),
			["Lighting.ColorShift_Top"] = c(24, 20, 16),
			["Lighting.ExposureCompensation"] = 0.55,
			["Atmosphere.Density"] = 0.26,
			["Atmosphere.Haze"] = 0.8,
			["Atmosphere.StartDistance"] = 75,
			["Atmosphere.Color"] = c(78, 76, 88),
			["Atmosphere.Decay"] = c(50, 48, 60),
			["ColorCorrectionEffect.TintColor"] = c(253, 249, 245),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.6,
		},
		flach = {
			["Sky.StarCount"] = 0,
			["Sky.MoonAngularSize"] = 0,
			["Lighting.Ambient"] = c(138, 134, 136),
			["Lighting.OutdoorAmbient"] = c(138, 134, 136),
			["Lighting.ExposureCompensation"] = 0.6, -- vorher 0,7: ohne Schatten hebt nur Licht die Gegner vom Fels ab
			["Atmosphere.Density"] = 0.24,
			["Atmosphere.StartDistance"] = 75,
			["Atmosphere.Color"] = c(78, 76, 88),
			["ColorCorrectionEffect.TintColor"] = c(253, 249, 245),
			["ColorCorrectionEffect.Contrast"] = 0.28,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	rand = { 0, 0, 0.2 },
	strahler = {
		grubenlicht(-70, -63.04, V(0, 0, 1)), grubenlicht(-10, -63.04, V(0, 0, 1)), grubenlicht(48, -63.04, V(0, 0, 1)),
		grubenlicht(70, 63.04, V(0, 0, -1)), grubenlicht(10, 63.04, V(0, 0, -1)), grubenlicht(-48, 63.04, V(0, 0, -1)),
		grubenlicht(-112.24, -20, V(1, 0, 0)), grubenlicht(112.24, -20, V(-1, 0, 0)),
		{ ort = V(-92, 7.65, 6), ziel = V(-92, 0, 6.1), weit = 26, hell = 3.6, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(92, 7.65, 6), ziel = V(92, 0, 6.1), weit = 26, hell = 3.6, winkel = 150, farbe = WARM, halle = true },
	},
	anbau = { teile = { 0, 170, 1330 }, schatten = 0, netze = 90 },
	fenster = { rahmen = GRUBE, bank = GRUBEHELL, stoff = { c(150, 104, 82), c(112, 126, 130), c(166, 146, 116) } },
	mauerwerk = { stil = "wuesteHoehle", teile = { 0, 760, 2900 }, stoffe = { holz = "BD_Balken", bretter = "BD_Kistenholz", fels = "BD_Mond" } },
}

return B
