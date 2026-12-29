--!strict
-- BildHoehe: neues Aussehen der Karten Turmarena, Mondbasis und Dachgarten. Gesammelt in Kartenbild.luau, die Felder erklärt Bildart.luau, ein Beispiel ist BildPolar.luau.
-- Turmarena ist jetzt ein sonniger Platz zwischen Türmen aus Schalbeton (vorher blaue Neonnacht wie auf der Neonkreuzung), die Mondbasis eine benutzte Station im
-- Mondstaub mit warmem Licht in den Luken, der Dachgarten ein altes Ziegeldach am Abend.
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
-- Was auf allen drei Karten gleich heißt: Die Mannschaften bleiben zu erkennen, aber als alte Farbe statt als Leuchten
local ROT, BLAU = c(255, 90, 78), c(77, 141, 255)
local MANNSCHAFT: { Anstrich } = {
	{ namen = { "Detail", "Pfeilerlicht", "Turmkante" }, stoff = M.Neon, von = ROT, zu = M.Metal, farbe = c(158, 70, 56) },
	{ namen = { "Detail", "Pfeilerlicht", "Turmkante" }, stoff = M.Neon, von = BLAU, zu = M.Metal, farbe = c(66, 96, 148) },
	{ namen = { "Teamfahne" }, von = ROT, farbe = c(158, 66, 54), rest = 0.3 },
	{ namen = { "Teamfahne" }, von = BLAU, farbe = c(62, 90, 142), rest = 0.3 },
	{ namen = { "Leib", "Kopf", "ArmL", "ArmR", "Tuch" }, matt = 0.55 },
	{ namen = { "Detail" }, stoff = M.Leather, matt = 0.5 },
	{ namen = { "Raum", "RaumHuelle", "Pappkarton", "Laeufer" }, matt = 0.5 },
}

-- ---------- Turmarena: heller Platz zwischen Türmen aus Schalbeton, Nachmittagssonne ----------
-- Zum Zurechtfinden hat jeder Bereich seine Farbe: im Norden (z < −15) Ziegelrot, in der Mitte Ocker, im Süden (z > 15) Blaugrün. Häuser, Tonnen, Silos und der Anstrich
-- unten an der Mauer halten sich daran (Wandhoehe.luau: turmSockel); an den hohen Türmen hat dazu jede Ebene ihren eigenen Ton.
local NORD, MITTE, SUED = { -200, 200, -100, -15 }, { -200, 200, -15, 15 }, { -200, 200, 15, 100 }
local ZIEGELROT, OCKER, PETROL = c(152, 100, 80), c(166, 140, 86), c(106, 142, 138)
local STAHL = c(98, 94, 88)
-- dieselbe Regel dreimal, je Bereich mit seiner Farbe
-- grauer: Blech bringt selbst schon Rostrot mit, volle Farbe darauf wird grell
local function bereiche(regel: Anstrich, heller: number?, grauer: number?): { Anstrich }
	local l: { Anstrich } = {}
	for i, ort in { NORD, SUED, MITTE } do
		local a = table.clone(regel)
		a.ort = ort
		a.farbe = ({ ZIEGELROT, PETROL, OCKER })[i]:Lerp(Color3.new(1, 0.96, 0.88), heller or 0):Lerp(c(150, 144, 132), grauer or 0)
		table.insert(l, a)
	end
	return l
end
B.Turmarena = {
	anstrich = alle({
		{
			-- weg damit: Schein, Leuchtlinien, tote Reklame, der große Mond
			{ namen = { "Lichthof", "Leuchtlinie", "Leuchtkante", "Mauerlinie", "Bodenlinie", "Dachschrift", "Tafelschrift", "Reklameschrift", "Horizontglut", "Mond", "Bildkante", "Turmlinie", "Ringlicht", "Bahnlicht" }, fort = true },
			{ namen = { "Fassade" }, stoff = M.Neon, fort = true }, -- Fratzen aus Neonröhren: am Tag bleiben nur ihre Blechtafeln
			{ namen = { "Fassade" }, stoff = M.SmoothPlastic, walze = true, fort = true },
			-- Boden: altes Pflaster mit Sand und Moos, die Wege abgelaufene Betonplatten
			{ namen = { "Boden" }, zu = M.Cobblestone, farbe = c(118, 110, 96), variante = "BD_Pflaster" },
			{ namen = { "Weg", "Mittelfeld", "Schwelle" }, zu = M.Concrete, farbe = c(134, 128, 116), variante = "BD_BetonFleck" },
			{ namen = { "Hallenboden" }, zu = M.Concrete, farbe = c(142, 135, 122), variante = "BD_BetonFleck" },
			{ namen = { "Wegrand" }, zu = M.Concrete, farbe = c(146, 138, 122) }, -- Bordsteine
			{ namen = { "Streifen" }, zu = M.SmoothPlastic, farbe = c(196, 186, 162) },
			{ namen = { "Teamstreifen" }, zu = M.Cobblestone, matt = 0.45, variante = "BD_Pflaster" },
			{ namen = { "Mittelring" }, zu = M.Concrete, farbe = c(186, 156, 104) },
			{ namen = { "Fuge" }, farbe = c(98, 90, 75) },
			{ namen = { "Pfuetze" }, farbe = c(104, 106, 104), spiegel = 0.2 },
			{ namen = { "Bodenplatte" }, zu = M.Metal, farbe = c(122, 118, 108) },
			{ namen = { "Gelaende" }, zu = M.Ground, farbe = c(150, 138, 116) },
			-- Mauern und Türme: heller Schalbeton
			{ namen = { "Mauer" }, zu = M.Concrete, farbe = c(168, 158, 138), variante = "BD_Beton" },
			{ namen = { "Mauerkrone", "Pfeiler" }, zu = M.Concrete, farbe = c(158, 148, 130), variante = "BD_Beton" },
			{ namen = { "Mauerlicht" }, von = c(61, 252, 255), zu = M.Metal, farbe = STAHL },
			{ namen = { "Wand" }, stoff = M.Metal, ab = 13, ueber = 7.4, walze = false, zu = M.Concrete, farbe = c(166, 156, 136), variante = "BD_Beton" }, -- die vier Türme, dazu die Hallendächer
		},
		bereiche({ namen = { "Wand" }, stoff = M.Metal, walze = true, zu = M.CorrodedMetal, streuung = 0.06, variante = "BD_BlechAlt" }, 0.2, 0.75), -- Silos
		bereiche({ namen = { "Wand" }, stoff = M.Metal, von = c(88, 84, 106), zu = M.Brick, streuung = 0.08, variante = "BD_Backstein" }, 0.3), -- kurze Schenkel der Winkel
		{
			{ namen = { "Wand" }, stoff = M.Metal, von = c(40, 34, 66), zu = M.Concrete, farbe = c(150, 142, 126), variante = "BD_BetonFleck" },
		},
		bereiche({ namen = { "Wand" }, stoff = M.Metal, zu = M.Concrete, streuung = 0.08, variante = "BD_PutzBlatt" }, 0.12),
		{
			{ namen = { "RaumHuelle" }, stoff = M.Metal, von = c(102, 96, 122), zu = M.Concrete, farbe = c(168, 158, 138), variante = "BD_Beton" }, -- Mauer im Westen und Osten
			{ namen = { "RaumHuelle" }, stoff = M.Metal, von = c(168, 138, 240), zu = M.Metal, farbe = STAHL },
		},
		bereiche({ namen = { "RaumHuelle" }, stoff = M.Metal, zu = M.Concrete, streuung = 0.08, variante = "BD_PutzBlatt" }, 0.12),
		{
			{ namen = { "Sockel", "Haussockel" }, zu = M.Concrete, farbe = c(146, 138, 122), variante = "BD_BetonFleck" },
			{ namen = { "Flachdach" }, zu = M.Concrete, farbe = c(142, 136, 122), variante = "BD_BetonFleck" },
			{ namen = { "Eckleiste", "Fensterbank", "Fenstersturz", "Turmkappe", "Aussichtsring" }, zu = M.Concrete, farbe = c(176, 166, 146), variante = "BD_Beton" },
			{ namen = { "Dachlicht", "Kante", "Leuchtring", "Kopfleiste" }, zu = M.CorrodedMetal, farbe = STAHL, variante = "BD_Traeger" }, -- Stahlkanten statt Leuchten
			{ namen = { "Fensterrahmen", "Fensterpfosten", "Tuerrahmen", "Deckenbalken", "Deckel" }, farbe = c(92, 88, 82) },
			-- Fenster: unten brennt noch Licht, oben spiegelt sich der Himmel
			{ namen = { "Fenster" }, stoff = M.Neon, ueber = 16, zu = M.SmoothPlastic, farbe = c(122, 138, 148), streuung = 0.3 },
			{ namen = { "Fenster" }, stoff = M.Neon, farben = { c(196, 146, 88), c(168, 124, 80), c(140, 112, 80) } },
			{ namen = { "Fenster" }, stoff = M.SmoothPlastic, farbe = c(64, 74, 80), spiegel = 0.14 },
			{ namen = { "Tuerlampe", "Hallenlampe" }, farbe = c(255, 206, 140) },
			{ namen = { "Turmlicht" }, farbe = c(230, 150, 90) },
			{ namen = { "Tuer" }, zu = M.WoodPlanks, farbe = c(168, 136, 98), variante = "BD_Kistenholz" },
			-- Tafeln: abgenommene Reklame, übrig ist der Kasten aus Blech
			{ namen = { "Werbetafel" }, fort = true },
			{ namen = { "Dachbild" }, zu = M.CorrodedMetal, farbe = c(150, 134, 112), variante = "BD_BlechAlt" },
			{ namen = { "Grossbild", "Reklame" }, zu = M.CorrodedMetal, farbe = c(158, 142, 118), variante = "BD_BlechAlt" },
			{ namen = { "Tafelrahmen" }, zu = M.CorrodedMetal, farben = { c(168, 150, 122), c(150, 156, 146), c(172, 136, 110) }, streuung = 0.14, variante = "BD_BlechAlt" },
			{ namen = { "Dachtafel", "Dachschild" }, zu = M.CorrodedMetal, farbe = c(128, 120, 108), variante = "BD_BlechAlt" },
			{ namen = { "Fassade" }, stoff = M.Metal, von = c(16, 13, 30), zu = M.CorrodedMetal, farbe = c(150, 142, 126), variante = "BD_BlechAlt" },
			{ namen = { "Fassade" }, stoff = M.Metal, farbe = c(118, 114, 106), rest = 0.4 },
			-- Kisten: Container in der Farbe des Bereichs, kleine aus Holz, Tonnen aus Blech
			{ namen = { "Kiste" }, stoff = M.Metal, walze = false, ab = 9.2, bis = 9.6, zu = M.Concrete, farbe = OCKER:Lerp(Color3.new(1, 0.96, 0.88), 0.12), variante = "BD_PutzBlatt" }, -- der Block in der Mitte
			{ namen = { "Kiste" }, stoff = M.Metal, walze = false, ab = 17, zu = M.Concrete, farbe = c(168, 158, 138), variante = "BD_BetonFleck" }, -- Schwelle in den Torbögen
			{ namen = { "Kiste" }, stoff = M.Metal, walze = false, bis = 5, zu = M.WoodPlanks, farbe = c(172, 142, 102), streuung = 0.14, variante = "BD_Kistenholz" },
		},
		bereiche({ namen = { "Kiste" }, stoff = M.Metal, zu = M.CorrodedMetal, streuung = 0.12, variante = "BD_BlechAlt" }, 0.1, 0.72),
		{
			{ namen = { "Automatenscheibe" }, ab = 5, zu = M.Metal, farbe = c(214, 164, 72) }, -- große Tafel am Block in der Mitte: Vor verblichenem Gelb sieht man jeden Gegner, den dunklen und den blauen auch
			{ namen = { "Automatenscheibe" }, farben = { c(98, 110, 112), c(148, 132, 104) }, spiegel = 0.1 },
			{ namen = { "Laufschrift", "Theke" }, matt = 0.75 },
			{ namen = { "Kabel" }, farbe = c(136, 126, 108) }, -- liegt im Zickzack am Boden: unauffällig, sonst sieht es aus wie ein Zeichen
			{ namen = { "Dose" }, farbe = c(152, 146, 134), rest = 0.25 },
			{ namen = { "Licht" }, stoff = M.Neon, farbe = c(255, 176, 112) }, -- Drohnen
			{ namen = { "FluegelL", "FluegelR" }, farbe = c(104, 100, 94) },
			{ namen = { "Muellsack" }, farbe = c(86, 88, 84) },
			{ namen = { "Neonkante", "Neonsims" }, zu = M.Concrete, farbe = c(168, 160, 144) },
			-- Tribünen und Geländer
		},
		MANNSCHAFT,
		{
			{ namen = { "Detail" }, stoff = M.Neon, von = c(253, 246, 228), farbe = c(255, 236, 200) }, -- Flutlicht
			{ namen = { "Detail" }, stoff = M.Neon, zu = M.Metal, farbe = STAHL },
			{ namen = { "Detail" }, stoff = M.Metal, ab = 8, zu = M.CorrodedMetal, farbe = c(142, 136, 124), rest = 0.35, variante = "BD_Traeger" },
			{ namen = { "Detail" }, stoff = M.Metal, farbe = c(128, 122, 112), rest = 0.5 },
			{ namen = { "Detail" }, stoff = M.SmoothPlastic, von = c(40, 32, 64), farbe = c(120, 114, 102) }, -- Lüfter, Kästen und Kabel waren nachtblau
			{ namen = { "Detail" }, stoff = M.SmoothPlastic, von = c(24, 16, 48), farbe = c(128, 118, 100) },
			{ namen = { "Detail" }, stoff = M.SmoothPlastic, matt = 0.7 },
			{ namen = { "Detail", "Raum" }, matt = 0.55 },
			-- Stadt hinter der Mauer: helle Hochhäuser im Dunst
			{ namen = { "Hochhaus", "Turmschraege", "Wolkenkratzer", "Nadelturm" }, zu = M.Concrete, farben = { c(172, 164, 150), c(158, 140, 122), c(150, 154, 154) }, rest = 0.2, streuung = 0.16, variante = "BD_Beton" },
			{ namen = { "Dachaufbau", "Mast", "Nadelspitze", "Hochbahn", "Bahnpfeiler" }, zu = M.Metal, farbe = c(134, 130, 122) },
			{ namen = { "Bahnwagen" }, farbe = c(176, 160, 128) },
			{ namen = { "Bahnfenster" }, zu = M.SmoothPlastic, farbe = c(86, 98, 106) },
			{ namen = { "Hologrammband" }, zu = M.Metal, farbe = c(124, 108, 82) }, -- Reifen um die Kugel
			{ namen = { "Hologramm" }, farbe = c(255, 206, 140) }, -- kleine warme Kugellampe auf den Kisten
			{ namen = { "Hologrammkern" }, zu = M.Metal, farbe = c(150, 134, 104) }, -- die Kugel über dem Platz ist jetzt aus Bronze
			{ namen = { "Hologrammring" }, zu = M.Metal, farbe = c(134, 116, 88) },
			{ namen = { "Planet", "Planetband", "Planetring" }, fort = true },
			{ namen = { "Lichterkette" }, ueber = 12, fort = true },
			{ namen = { "Stadtblock" }, zu = M.Concrete, farbe = c(164, 156, 142), streuung = 0.3 },
			{ namen = { "Stadtboden", "Strasse" }, farbe = c(138, 132, 120) },
			{ namen = { "Strassenkante" }, zu = M.Concrete, farbe = c(150, 144, 130) },
			{ namen = { "Turmfenster" }, spiegel = 0.14 },
		},
	}),
	nurHoch = { "BD_Kistenholz", "BD_Traeger", "BD_Backstein" },
	schatten = { Flachdach = true, Mauerkrone = true },
	ferne = true,
	turm = { glas = { c(74, 90, 104), c(84, 96, 100), c(66, 80, 98) }, sims = c(134, 128, 118), pfeiler = c(178, 170, 156) },
	schritt = { [M.Concrete] = { 1, 1.05 }, [M.CorrodedMetal] = { 1.2, 1.05 }, [M.WoodPlanks] = { 1, 1.1 }, [M.Brick] = { 1, 1.05 } },
	lampenAus = { Attachment = true, Turmlicht = true, Tuerlampe = true, Pfeilerlicht = true },
	treiben = { Rate = 5, LightInfluence = 1, LightEmission = 0, Color = ColorSequence.new(c(206, 192, 164)) }, -- Staub in der Sonne statt Funken
	sonne = { richtung = V(-0.42, 0.5, -0.757), uhr = 14.6, breiten = { 72.6, -25.8, -72.6, 25.8 } },
	licht = {
		hoch = {
			["Clouds.Cover"] = 0.5,
			["Clouds.Density"] = 0.42,
			["Clouds.Color"] = c(250, 244, 234),
			["Lighting.Brightness"] = 2.7,
			["Lighting.ShadowSoftness"] = 0.12,
			["Lighting.Ambient"] = c(133, 130, 125),
			["Lighting.OutdoorAmbient"] = c(163, 162, 162),
			["Lighting.EnvironmentDiffuseScale"] = 0.4,
			["Lighting.ColorShift_Top"] = c(56, 38, 10),
			["Lighting.ExposureCompensation"] = -0.1,
			["Atmosphere.Density"] = 0.3,
			["Atmosphere.Haze"] = 1.7,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(204, 192, 170),
			["Atmosphere.Decay"] = c(150, 138, 122),
			["Atmosphere.Glare"] = 0.3,
			["ColorCorrectionEffect.TintColor"] = c(255, 250, 241),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = -0.02,
			["BloomEffect.Intensity"] = 0.6,
			["SunRaysEffect.Intensity"] = 0.08,
		},
		flach = {
			["Clouds.Cover"] = 0.5,
			["Clouds.Density"] = 0.42,
			["Clouds.Color"] = c(250, 244, 234),
			["Lighting.ClockTime"] = 14,
			["Lighting.Brightness"] = 2.1,
			["Lighting.Ambient"] = c(142, 139, 134),
			["Lighting.OutdoorAmbient"] = c(142, 139, 134),
			["Lighting.ExposureCompensation"] = 0.55, -- vorher 0,7: ohne Schatten hebt nur mehr Licht helle UND dunkle Gegner vom Grund ab
			["Atmosphere.Density"] = 0.3,
			["Atmosphere.Haze"] = 1.6,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(196, 188, 170),
			["Atmosphere.Decay"] = c(146, 136, 122),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	strahler = {
		-- die Mauer im Norden steht im eigenen Schatten
		{ ort = V(-84, 10.35, -63.04), ziel = V(-82, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = c(255, 200, 136) },
		{ ort = V(-28, 10.35, -63.04), ziel = V(-26, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = c(255, 200, 136) },
		{ ort = V(28, 10.35, -63.04), ziel = V(26, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = c(255, 200, 136) },
		{ ort = V(84, 10.35, -63.04), ziel = V(82, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = c(255, 200, 136) },
		-- Licht in den zwei offenen Hallen
		{ ort = V(-22.5, 9.6, 27.3), ziel = V(-22.5, 0, 27.4), weit = 26, hell = 5, winkel = 150, farbe = c(255, 200, 136), halle = true },
		{ ort = V(22.5, 9.6, 27.3), ziel = V(22.5, 0, 27.4), weit = 26, hell = 5, winkel = 150, farbe = c(255, 200, 136), halle = true },
	},
	baender = {
		{ von = V(-28.2, 6, 24), nach = V(-19, 0.6, 29), breit0 = 4, breit1 = 6, durch = 0.88, farbe = c(255, 226, 180), art = "sonne" },
		{ von = V(28.2, 6, 24), nach = V(19, 0.6, 29), breit0 = 4, breit1 = 6, durch = 0.88, farbe = c(255, 226, 180), art = "sonne" },
	},
	anbau = { teile = { 0, 150, 1100 }, schatten = 0, netze = 0 },
	fenster = { rahmen = c(104, 98, 88), bank = c(168, 158, 140), stoff = { c(150, 96, 76), c(112, 128, 122), c(170, 146, 104) } },
	mauerwerk = { stil = "hoeheTurm", teile = { 0, 700, 2700 }, stoffe = { sockel = "BD_BetonFleck", putz = "BD_PutzBlatt", ziegel = "BD_Backstein", holz = "BD_Kistenholz", tuer = "BD_BlechAlt", schiene = "BD_Traeger" } },
}

-- ---------- Mondbasis: benutzte Station im Mondstaub, warmes Licht in den Luken, über allem der Sternenhimmel ----------
local WARM = c(255, 208, 146)
local function flutlicht(x: number, z: number, weg: Vector3): Bildart.Strahler
	return { ort = V(x, 10.35, z), ziel = V(x, 0, z) + weg * 9, weit = 38, hell = 7, winkel = 116, farbe = WARM }
end
B.Mondbasis = {
	anstrich = alle({
		{
			{ namen = { "Lichthof", "Leuchtlinie", "Leuchtkante", "Leuchtring", "Mauerlinie" }, fort = true },
			{ namen = { "Fassade" }, stoff = M.Neon, fort = true }, -- Fratzen und Krallenspuren
			{ namen = { "Fassade" }, stoff = M.SmoothPlastic, walze = true, fort = true },
			{ namen = { "Fassade" }, stoff = M.SmoothPlastic, von = c(216, 48, 40), fort = true },
			{ namen = { "Fassade" }, stoff = M.Metal, von = c(240, 240, 248), walze = false, fort = true }, -- Zähne
			-- Boden: Mondstaub, die Wege aus verschraubten Platten
			{ namen = { "Boden" }, zu = M.Rock, farbe = c(125, 124, 122), variante = "BD_Mond" },
			{ namen = { "Weg", "Mittelfeld" }, zu = M.Metal, farbe = c(160, 157, 150), variante = "BD_Platten" },
			{ namen = { "Wegrand" }, zu = M.Metal, farbe = c(172, 160, 130) },
			{ namen = { "Streifen" }, zu = M.SmoothPlastic, farbe = c(188, 180, 162) },
			{ namen = { "Mittelring" }, zu = M.Metal, farbe = c(176, 164, 136) },
			{ namen = { "Teamstreifen" }, zu = M.Rock, matt = 0.4, variante = "BD_Mond" },
			{ namen = { "Hallenboden" }, zu = M.DiamondPlate, farbe = c(158, 154, 146), variante = "BD_Riffel" },
			{ namen = { "Laeufer" }, farbe = c(166, 122, 88) },
			{ namen = { "Kratergrund" }, zu = M.Rock, farbe = c(122, 117, 109) },
			{ namen = { "Kraterrand" }, zu = M.Rock, farbe = c(168, 163, 153) },
			{ namen = { "Reifenspur", "Stiefelspur" }, farbe = c(112, 107, 99) },
			{ namen = { "Stein" }, zu = M.Rock, farbe = c(142, 137, 128), rest = 0.2 },
			{ namen = { "Staubwehe" }, farbe = c(164, 158, 148) },
			{ namen = { "Berg", "Gelaende" }, zu = M.Rock, farbe = c(112, 108, 102), rest = 0.25 },
			{ namen = { "Mondhuegel" }, zu = M.Rock, farbe = c(140, 135, 127), rest = 0.2 },
			-- Mauer und Module: gealterte Verkleidung, dazwischen glatte Tafeln
			{ namen = { "Mauer" }, zu = M.Metal, farbe = c(188, 184, 174), variante = "BD_Maschine" },
			{ namen = { "RaumHuelle" }, stoff = M.Metal, von = c(168, 176, 176), zu = M.Metal, farbe = c(188, 184, 174), variante = "BD_Maschine" },
			{ namen = { "RaumHuelle" }, stoff = M.Metal, von = c(240, 144, 64), farbe = c(176, 124, 84) },
			{ namen = { "RaumHuelle" }, stoff = M.Metal, farbe = c(208, 204, 194), variante = "BD_Blech" },
			{ namen = { "Mauerkrone", "Pfeiler" }, zu = M.Metal, farbe = c(150, 146, 138), variante = "BD_Platten" },
			{ namen = { "Mauerlicht" }, von = c(80, 192, 255), zu = M.Metal, farbe = c(150, 146, 138) },
			{ namen = { "Wand" }, stoff = M.Metal, von = c(96, 112, 128), farbe = c(142, 140, 134), variante = "BD_Platten" }, -- Hallendächer
			{ namen = { "Wand" }, stoff = M.Metal, von = c(155, 164, 180), zu = M.Concrete, farbe = c(198, 193, 184), streuung = 0.06, variante = "BD_BetonFleck" }, -- aus Mondstaub gegossen
			{ namen = { "Wand" }, stoff = M.Metal, von = c(192, 196, 204), zu = M.Concrete, farbe = c(204, 199, 188), variante = "BD_BetonFleck" },
			{ namen = { "Wand" }, stoff = M.Metal, farbe = c(210, 206, 196), streuung = 0.05, variante = "BD_Blech" },
			{ namen = { "Platte" }, zu = M.Metal, farbe = c(198, 193, 182), streuung = 0.08, variante = "BD_Blech" },
			{ namen = { "Tonnendach", "Stationskuppel", "Stationsroehre", "Roehre", "Roehrenturm", "Schuesselturm" }, zu = M.Metal, farbe = c(198, 193, 183), variante = "BD_Blech" },
			{ namen = { "Rakete", "Startstufe", "Raketenhals" }, stoff = M.Metal, farbe = c(210, 205, 194), variante = "BD_Blech" },
			{ namen = { "Grossschuessel", "Kapsel", "Schuessel" }, zu = M.Metal, farbe = c(206, 201, 190) },
			{ namen = { "Roehrenlicht", "Dachlicht" }, zu = M.Metal, farbe = c(140, 137, 130) },
			{ namen = { "Sockel", "Haussockel", "Schwelle" }, zu = M.Metal, farbe = c(134, 131, 124), variante = "BD_Platten" },
			{ namen = { "Flachdach" }, zu = M.Metal, farbe = c(168, 164, 155), variante = "BD_Platten" },
			{ namen = { "Eckleiste", "Dachring", "Kuppelring", "Roehrenring", "Modulring" }, zu = M.Metal, farbe = c(158, 154, 146) },
			{ namen = { "Kopfleiste", "Kante", "Frachtrahmen", "Fensterrahmen", "Fensterpfosten", "Fensterbank", "Fenstersturz", "Tuerrahmen", "Deckenbalken" }, zu = M.Metal, farbe = c(124, 121, 115), rest = 0.15 },
			{ namen = { "Rohr" }, farbe = c(184, 176, 162) },
			-- Orange bleibt die Farbe der Technik, aber ausgeblichen
			{ namen = { "Tankring", "Modulstreifen", "Kapselring", "Schlauch", "Tuer", "Raketenband", "Raketenspitze", "Raketennase", "Startarm", "Startturm", "Turmstrebe" }, zu = M.Metal, farbe = c(180, 112, 72), rest = 0.2 },
			{ namen = { "Startstufe" }, stoff = M.SmoothPlastic, zu = M.Metal, farbe = c(180, 112, 72) },
			{ namen = { "Tankkuppel" }, farbe = c(204, 199, 188) },
			{ namen = { "Raketenduese" }, farbe = c(112, 106, 100) },
			{ namen = { "Frachtschild" }, farbe = c(156, 150, 138), rest = 0.12 },
			{ namen = { "Farbfeld" }, farbe = c(176, 170, 158) },
			{ namen = { "Schuesselrand", "Empfaengerlicht" }, matt = 0.45 },
			-- Luken und Fenster: innen brennt warmes Licht
			{ namen = { "Bullauge", "Fenster", "Kuppelfenster" }, stoff = M.Neon, farben = { c(255, 206, 140), c(236, 178, 112), c(214, 158, 100) } },
			{ namen = { "Fenster" }, farbe = c(56, 60, 64), spiegel = 0.15 },
			{ namen = { "Panoramafenster" }, farbe = c(52, 58, 64), spiegel = 0.2 },
			{ namen = { "Tuerlampe", "Hallenlampe", "Rampenlicht", "Licht" }, stoff = M.Neon, farbe = c(255, 214, 156) },
			{ namen = { "Turmlicht" }, farbe = c(255, 160, 96) },
			{ namen = { "Solarfluegel" }, farbe = c(54, 66, 92), spiegel = 0.12 },
			{ namen = { "Fassade" }, stoff = M.SmoothPlastic, farbe = c(66, 72, 80), spiegel = 0.1 },
			{ namen = { "Fassade" }, stoff = M.Metal, walze = true, farbe = c(150, 146, 138), rest = 0.2 },
			{ namen = { "Fassade" }, stoff = M.Metal, farbe = c(172, 167, 157), rest = 0.35 },
			-- Kisten und Tonnen
			{ namen = { "Kiste" }, stoff = M.Metal, walze = true, farbe = c(206, 200, 188), streuung = 0.08, variante = "BD_Blech" },
			{ namen = { "Kiste" }, stoff = M.Metal, zu = M.Concrete, farben = { c(176, 174, 166), c(188, 178, 160), c(166, 170, 168), c(182, 170, 150) }, streuung = 0.16, variante = "BD_BetonFleck" },
			-- Himmel
			{ namen = { "Erde", "Wolken" }, matt = 0.2 },
			{ namen = { "Erdteil" }, farbe = c(122, 132, 98) },
		},
		{ { namen = { "Teamfahne" }, von = c(80, 192, 255), farbe = c(196, 190, 176) } :: Anstrich },
		MANNSCHAFT,
		{
			{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 248, 232), farbe = c(255, 236, 200) }, -- Flutlicht
			{ namen = { "Detail" }, stoff = M.Neon, zu = M.SmoothPlastic, farbe = c(226, 178, 118) },
			{ namen = { "Detail" }, stoff = M.Metal, ab = 8, zu = M.CorrodedMetal, farbe = c(146, 150, 150), rest = 0.35, variante = "BD_BlechAlt" },
			{ namen = { "Detail" }, stoff = M.Metal, farbe = c(150, 146, 137), rest = 0.45 },
			{ namen = { "Detail" }, stoff = M.SmoothPlastic, matt = 0.55 },
		},
	}),
	nurHoch = { "BD_Riffel", "BD_BlechAlt" },
	schritt = { [M.Concrete] = { 1, 1.05 } },
	ferne = true,
	glut = { c(74, 66, 58), c(30, 29, 34) },
	lampenAus = { Turmlicht = true, Tuerlampe = true },
	treiben = { Rate = 4, LightInfluence = 1, LightEmission = 0, Color = ColorSequence.new(c(190, 182, 168)) },
	licht = {
		hoch = {
			["Lighting.Brightness"] = 5,
			["Lighting.ShadowSoftness"] = 0.1,
			["Lighting.Ambient"] = c(130, 127, 122),
			["Lighting.OutdoorAmbient"] = c(143, 140, 135),
			["Lighting.ColorShift_Top"] = c(30, 22, 10),
			["Lighting.ExposureCompensation"] = 0.38,
			["Atmosphere.Density"] = 0.22,
			["Atmosphere.Haze"] = 0.6,
			["Atmosphere.StartDistance"] = 80,
			["Atmosphere.Color"] = c(84, 78, 72),
			["Atmosphere.Decay"] = c(56, 50, 46),
			["ColorCorrectionEffect.TintColor"] = c(255, 249, 240),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.6,
		},
		flach = {
			["Lighting.Ambient"] = c(122, 117, 110),
			["Lighting.OutdoorAmbient"] = c(122, 117, 110),
			["Lighting.ExposureCompensation"] = 0.2,
			["Atmosphere.Density"] = 0.22,
			["Atmosphere.StartDistance"] = 80,
			["Atmosphere.Color"] = c(84, 78, 72),
			["ColorCorrectionEffect.TintColor"] = c(255, 249, 240),
			["ColorCorrectionEffect.Contrast"] = 0.28,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	rand = { 0, 0, 0.2 },
	strahler = {
		flutlicht(-70, -63.04, V(0, 0, 1)), flutlicht(-14, -63.04, V(0, 0, 1)), flutlicht(48, -63.04, V(0, 0, 1)),
		flutlicht(70, 63.04, V(0, 0, -1)), flutlicht(14, 63.04, V(0, 0, -1)), flutlicht(-48, 63.04, V(0, 0, -1)),
		flutlicht(-112.24, 20, V(1, 0, 0)), flutlicht(112.24, -20, V(-1, 0, 0)),
		{ ort = V(-30.4, 9.4, 19.3), ziel = V(-30.4, 0, 19.4), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(30.4, 9.4, 19.3), ziel = V(30.4, 0, 19.4), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
	},
	anbau = { teile = { 0, 170, 1000 }, schatten = 0, netze = 120 },
	fenster = { rahmen = c(124, 120, 112), bank = c(168, 164, 154), stoff = { c(172, 120, 82), c(150, 150, 144), c(186, 176, 152) } },
	mauerwerk = { stil = "hoeheMond", teile = { 0, 700, 2600 }, stoffe = { sockel = "BD_Platten", tuer = "BD_Blech", schiene = "BD_Blech" } },
}

-- ---------- Dachgarten: altes Ziegeldach mit Holzstegen, Moos in den Fugen, tiefe warme Sonne ----------
B.Dachgarten = {
	anstrich = alle({
		{
			{ namen = { "Lichthof" }, fort = true },
			{ namen = { "Fassade" }, stoff = M.SmoothPlastic, walze = true, fort = true }, -- bunte Leuchtröhren
			-- Boden: fleckiger alter Beton, moosige Fugen, darüber Stege aus grauem Holz
			{ namen = { "Boden" }, zu = M.Concrete, farbe = c(128, 122, 111), variante = "BD_BetonFleck" },
			{ namen = { "Weg", "Mittelfeld" }, zu = M.WoodPlanks, farbe = c(162, 136, 103), variante = "BD_Bretter" },
			{ namen = { "Hallenboden" }, zu = M.WoodPlanks, farbe = c(196, 170, 134), variante = "BD_Bretter" },
			{ namen = { "Wegrand" }, zu = M.WoodPlanks, farbe = c(150, 122, 90) },
			{ namen = { "Fuge" }, farbe = c(92, 93, 70) },
			{ namen = { "Dachriss" }, farbe = c(120, 112, 98) },
			{ namen = { "Dachplatte" }, zu = M.Concrete, farbe = c(172, 163, 146), variante = "BD_BetonFleck" },
			{ namen = { "Streifen" }, zu = M.SmoothPlastic, farbe = c(204, 193, 168) },
			{ namen = { "Teamstreifen" }, zu = M.Concrete, matt = 0.4, variante = "BD_BetonFleck" },
			{ namen = { "Mittelring" }, zu = M.Concrete, farbe = c(186, 174, 150) },
			{ namen = { "Pfuetze" }, farbe = c(128, 123, 112), spiegel = 0.24 },
			{ namen = { "Rasenmatte" }, farbe = c(128, 138, 90), rest = 0.15 },
			{ namen = { "Gelaende" }, farbe = c(128, 122, 112) },
			-- Mauern und Häuser: alter Backstein, die hellen verputzt
			{ namen = { "Mauer" }, zu = M.Brick, farbe = c(164, 134, 118), variante = "BD_Backstein" },
			{ namen = { "RaumHuelle" }, stoff = M.Brick, zu = M.Brick, farbe = c(164, 134, 118), rest = 0.1, variante = "BD_Backstein" },
			{ namen = { "Mauerkrone", "Pfeiler" }, zu = M.Concrete, farbe = c(182, 168, 146), variante = "BD_Beton" },
			{ namen = { "Mauerlicht" }, von = c(232, 224, 208), zu = M.Concrete, farbe = c(196, 184, 160) },
			{ namen = { "Wand" }, stoff = M.Brick, von = c(196, 170, 136), zu = M.Concrete, farbe = c(208, 187, 152), variante = "BD_PutzBlatt" },
			{ namen = { "Wand" }, stoff = M.Brick, zu = M.Brick, farben = { c(172, 148, 132), c(166, 146, 132), c(170, 150, 134) }, streuung = 0.06, variante = "BD_Backstein" },
			{ namen = { "Wand" }, stoff = M.Concrete, zu = M.Concrete, farbe = c(166, 156, 138), variante = "BD_BetonFleck" },
			{ namen = { "Wand" }, stoff = M.WoodPlanks, zu = M.WoodPlanks, farbe = c(178, 144, 104), streuung = 0.06, variante = "BD_Kistenholz" }, -- Wassertanks
			{ namen = { "Sockel", "Haussockel", "Tanksockel", "Schwelle" }, zu = M.Concrete, farbe = c(152, 143, 126), variante = "BD_BetonFleck" },
			{ namen = { "Kopfleiste" }, zu = M.Concrete, farbe = c(198, 184, 158), variante = "BD_Beton" },
			{ namen = { "Kante" }, zu = M.Concrete, farbe = c(150, 128, 108) },
			{ namen = { "Eckleiste", "Fensterbank", "Fensterpfosten", "Fensterrahmen", "Fenstersturz", "Tuerrahmen", "Deckenbalken" }, zu = M.Concrete, farbe = c(206, 193, 168) },
			{ namen = { "Lisene" }, matt = 0.3 },
			{ namen = { "Tuer" }, zu = M.WoodPlanks, farbe = c(150, 160, 134), variante = "BD_Kistenholz" },
			{ namen = { "Tuerlampe", "Hallenlampe", "Lichterkette" }, farbe = c(255, 210, 148) },
			{ namen = { "Fenster" }, von = c(144, 192, 216), zu = M.Neon, farbe = c(226, 172, 108) }, -- hier ist schon jemand zu Hause
			{ namen = { "Fenster" }, farbe = c(84, 98, 104), spiegel = 0.15 },
			{ namen = { "Fensterreihe" }, farbe = c(120, 132, 138), rest = 0.2 },
			-- Kisten, Kübel, Geräte
			{ namen = { "Kiste" }, stoff = M.Metal, zu = M.Metal, farbe = c(198, 193, 180), variante = "BD_Blech" },
			{ namen = { "Kiste" }, stoff = M.WoodPlanks, zu = M.WoodPlanks, farbe = c(178, 148, 108), streuung = 0.08, variante = "BD_Kistenholz" },
			{ namen = { "Kiste", "Kuebelrand", "Blumentopf" }, stoff = M.Slate, zu = M.Concrete, farbe = c(188, 134, 106), streuung = 0.08, variante = "BD_BetonFleck" }, -- Terrakotta
			{ namen = { "Blumenkasten" }, zu = M.WoodPlanks, farbe = c(168, 138, 100), variante = "BD_Kistenholz" },
			{ namen = { "Lamellen", "Geraetefuss", "Luefterrad", "Luefterblatt", "Tankreifen", "Tankleiter" }, farbe = c(126, 121, 111), rest = 0.15 },
			{ namen = { "Tankdach" }, farbe = c(126, 134, 124) },
			-- Grün: trockener, dunkler, jeder Busch ein wenig anders
			{ namen = { "Efeu", "Efeuranke", "Kletterbusch" }, farben = { c(112, 120, 82), c(98, 110, 74), c(128, 130, 90) }, streuung = 0.16 },
			{ namen = { "Dachbusch", "Kuebelbusch", "Beetpflanze", "Topfbusch", "Halm" }, zu = M.LeafyGrass, farben = { c(116, 128, 76), c(134, 138, 86), c(102, 116, 68) }, streuung = 0.14 },
			{ namen = { "Dachrasen", "Dachbaum" }, farbe = c(126, 136, 84), streuung = 0.1 },
			{ namen = { "Beetblume", "Topfbluete", "Laubblatt" }, matt = 0.3 },
			{ namen = { "Fassade" }, stoff = M.Grass, farbe = c(114, 126, 74), streuung = 0.12 },
			{ namen = { "Fassade" }, stoff = M.WoodPlanks, farbe = c(164, 134, 98), variante = "BD_Kistenholz" },
			{ namen = { "Fassade" }, stoff = M.Wood, von = c(240, 240, 224), farbe = c(208, 196, 172) },
			{ namen = { "Fassade" }, stoff = M.Wood, matt = 0.5 },
			{ namen = { "Fassade" }, stoff = M.SmoothPlastic, von = c(136, 192, 224), farbe = c(92, 106, 112), spiegel = 0.12 },
			{ namen = { "Fassade" }, stoff = M.Metal, von = c(112, 112, 144), farbe = c(150, 145, 133) },
			{ namen = { "Fassade" }, matt = 0.4 },
			{ namen = { "Tankband" }, matt = 0.45 },
		},
		{ { namen = { "Teamfahne" }, von = c(232, 224, 208), farbe = c(206, 194, 170) } :: Anstrich },
		MANNSCHAFT,
		{
			{ namen = { "Detail" }, stoff = M.Neon, farbe = c(255, 224, 176) },
			{ namen = { "Detail" }, stoff = M.Grass, matt = 0.35 },
			{ namen = { "Detail" }, stoff = M.Concrete, farbe = c(164, 154, 136), rest = 0.35 },
			{ namen = { "Detail" }, stoff = M.WoodPlanks, farbe = c(158, 130, 96) },
			{ namen = { "Detail" }, stoff = M.Metal, farbe = c(130, 124, 114), rest = 0.45 },
			{ namen = { "Detail" }, stoff = M.SmoothPlastic, matt = 0.45 },
			-- Stadt ringsum im Abenddunst
			{ namen = { "Hochhaus", "Dachaufbau", "Turmschraege" }, zu = M.Concrete, farbe = c(184, 172, 156), rest = 0.4, streuung = 0.16 },
			{ namen = { "Fernsehturm", "Turmkugel", "Fensterband" }, farbe = c(198, 180, 156), rest = 0.2 },
			{ namen = { "Stadthaus" }, farbe = c(178, 144, 120), rest = 0.35 },
			{ namen = { "Dachkante" }, farbe = c(196, 180, 156) },
			{ namen = { "Stadtdach" }, farbe = c(148, 110, 92), rest = 0.3 },
			{ namen = { "Schornstein" }, matt = 0.3 },
			{ namen = { "Stadthuegel" }, farbe = c(142, 142, 118) },
			{ namen = { "Wassertank" }, farbe = c(168, 134, 98) },
			{ namen = { "Dom", "Domtrommel", "Domturm" }, farbe = c(204, 186, 156) },
			{ namen = { "Domkuppel", "Turmhaube" }, farbe = c(132, 154, 140) },
			{ namen = { "Luftschiff", "Luftschiffband", "Leitwerk", "Gondel" }, matt = 0.35 },
		},
	}),
	nurHoch = { "BD_Kistenholz", "BD_Blech" },
	schatten = { Kopfleiste = true, Mauerkrone = true },
	ferne = true,
	schritt = { [M.Concrete] = { 1, 1 }, [M.WoodPlanks] = { 1, 1 } },
	lampenAus = { Attachment = true, Turmlicht = true, Tuerlampe = true, Pfeilerlicht = true },
	treiben = { Rate = 6, LightInfluence = 1, LightEmission = 0 },
	sonne = { richtung = V(-0.4056, 0.4056, -0.819), uhr = 15, breiten = { 78.4, -31.6, -78.4, 31.6 } },
	licht = {
		hoch = {
			["Lighting.Brightness"] = 3,
			["Lighting.ShadowSoftness"] = 0.14,
			["Lighting.Ambient"] = c(134, 130, 126),
			["Lighting.OutdoorAmbient"] = c(165, 162, 162),
			["Lighting.EnvironmentDiffuseScale"] = 0.4,
			["Lighting.ColorShift_Top"] = c(76, 44, 6),
			["Lighting.ExposureCompensation"] = -0.1,
			["Atmosphere.Density"] = 0.32,
			["Atmosphere.Haze"] = 1.9,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(222, 194, 160),
			["Atmosphere.Decay"] = c(164, 130, 104),
			["Atmosphere.Glare"] = 0.4,
			["ColorCorrectionEffect.TintColor"] = c(255, 247, 234),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = -0.02,
			["BloomEffect.Intensity"] = 0.6,
			["SunRaysEffect.Intensity"] = 0.1,
		},
		flach = {
			["Lighting.Ambient"] = c(118, 112, 106),
			["Lighting.OutdoorAmbient"] = c(140, 135, 130),
			["Lighting.ExposureCompensation"] = 0,
			["Atmosphere.Density"] = 0.3,
			["Atmosphere.Haze"] = 1.7,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(214, 192, 164),
			["Atmosphere.Decay"] = c(156, 130, 108),
			["ColorCorrectionEffect.TintColor"] = c(255, 248, 238),
			["ColorCorrectionEffect.Contrast"] = 0.18,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	strahler = {
		{ ort = V(-70, 10.35, -63.04), ziel = V(-68, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(0, 10.35, -63.04), ziel = V(0, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(70, 10.35, -63.04), ziel = V(68, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(-56.4, 9.7, 0), ziel = V(-56.4, 0, 0.1), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(56.4, 9.7, 0), ziel = V(56.4, 0, 0.1), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
	},
	anbau = { teile = { 0, 170, 700 }, schatten = 0, netze = 0 },
	fenster = { rahmen = c(206, 193, 168), bank = c(196, 182, 156), stoff = { c(126, 142, 120), c(168, 128, 96), c(186, 168, 134) } },
	mauerwerk = { stil = "hoeheDach", teile = { 0, 700, 2700 }, stoffe = { sockel = "BD_BetonFleck", putz = "BD_PutzBlatt", ziegel = "BD_Backstein", holz = "BD_Kistenholz", tuer = "BD_Blech", schiene = "BD_Blech" } },
}

return B
