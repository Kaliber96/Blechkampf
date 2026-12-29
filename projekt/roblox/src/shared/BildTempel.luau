--!strict
-- BildTempel: neues Aussehen der Karten Tempelhof, Kirschgarten und Tempelruinen. Gesammelt in Kartenbild.luau, die Felder erklärt Bildart.luau, ein Beispiel ist BildPolar.luau.
-- Tempelhof und Tempelruinen haben dieselbe Welt und müssen sich doch auf den ersten Blick unterscheiden: hier ein gepflegter, gefegter Hof aus hellem Stein und Ziegelrot,
-- dort verfallene Mauern voller Moos, Schutt und Ranken. Der Kirschgarten ist Frühling: dunkles Holz, helle Papierwände, Kies und Wasser.
-- Keine Zeichen des Glaubens: Das große Tor im Kirschgarten ist ein schlichtes Holztor (Papierstreifen fort, Seil und Tafel sind Balken aus demselben Holz), die Figuren in den Nischen sind Tiere aus Stein.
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

-- ---------- Tempelhof und Tempelruinen: dieselben Teile, zwei Paletten ----------
type Palette = {
	hof: Color3, hofstoff: string, hofmat: Enum.Material, weg: Color3, wegstoff: string, wegmat: Enum.Material, rand: Color3, streifen: Color3,
	mauer: Color3, krone: Color3, band: Color3, -- Mauer rundherum, ihre Krone und das Band darunter
	turm: Color3, haus: Color3, hausstoff: string, hausmat: Enum.Material, tief: Color3, tiefstoff: string, hell: Color3, hellstoff: string, -- Türme, Häuser, dunkle und helle niedrige Mauern
	saeule: Color3, sims: Color3, sockel: Color3, sockelstoff: string, fries: Color3, dach: Color3, kiste: Color3, kistenstoff: string,
	figur: Color3, eisen: Color3, bronze: Color3, laub: { Color3 }, wedel: { Color3 }, wiese: Color3, fels: Color3, wald: Color3, matt: number,
	fenster: { Color3 }?, -- Farben erleuchteter Fenster; ohne Angabe sind sie leer
	fensterdunkel: Color3, tuer: Color3,
}
local function tempel(p: Palette): { Anstrich }
	return {
		{ namen = { "Lichthof", "Turmlicht" }, fort = true }, -- grüner Schein an der Mauer
		{ namen = { "Fassade" }, stoff = M.Neon, fort = true }, -- leuchtende Augen
		{ namen = { "Boden" }, zu = p.hofmat, farbe = p.hof, variante = p.hofstoff },
		{ namen = { "Weg", "Mittelfeld", "Schwelle" }, zu = p.wegmat, farbe = p.weg, variante = p.wegstoff },
		{ namen = { "Hallenboden" }, zu = p.wegmat, farbe = p.weg:Lerp(Color3.new(1, 1, 1), 0.08), variante = p.wegstoff },
		{ namen = { "Wegrand", "Steinfliese", "Mittelring" }, zu = M.Limestone, farbe = p.rand },
		{ namen = { "Streifen" }, zu = M.SmoothPlastic, farbe = p.streifen },
		{ namen = { "Teamstreifen" }, zu = p.wegmat, matt = 0.45, variante = p.wegstoff },
		{ namen = { "Gelaende" }, farbe = p.wiese },
		-- Mauer rundherum
		{ namen = { "Mauer" }, zu = M.Brick, farbe = p.mauer, variante = "BD_Quader" },
		{ namen = { "RaumHuelle" }, stoff = M.Sandstone, von = c(138, 125, 93), zu = M.Brick, farbe = p.mauer, variante = "BD_Quader" },
		{ namen = { "Mauerkrone", "Pfeiler" }, zu = M.Limestone, farbe = p.krone },
		{ namen = { "Mauerlicht" }, zu = M.Limestone, farbe = p.band },
		-- Türme, Hallen, Häuser, niedrige Mauern
		{ namen = { "Wand" }, stoff = M.Sandstone, ab = 14.9, ueber = 7.4, walze = false, zu = M.Brick, farbe = p.turm, streuung = 0.06, variante = "BD_Quader" },
		{ namen = { "Wand", "RaumHuelle" }, stoff = M.Sandstone, von = c(206, 188, 144), zu = p.hausmat, farbe = p.haus, variante = p.hausstoff },
		{ namen = { "Wand" }, stoff = M.Sandstone, von = c(209, 192, 153), zu = p.hausmat, farbe = p.haus, streuung = 0.06, variante = p.hausstoff },
		{ namen = { "Wand" }, stoff = M.Sandstone, von = c(122, 108, 79), zu = M.Brick, farbe = p.tief, streuung = 0.08, variante = p.tiefstoff },
		{ namen = { "Wand", "RaumHuelle" }, stoff = M.Sandstone, zu = M.Brick, farbe = p.hell, streuung = 0.1, variante = p.hellstoff },
		{ namen = { "Wand", "Torsaeule", "Saeulenstumpf", "Halbsaeule" }, stoff = M.Limestone, zu = M.Limestone, farbe = p.saeule, rest = 0.15 },
		{ namen = { "Halbpfeiler", "Gebaelk", "Gesims", "Torbalken" }, zu = M.Limestone, farbe = p.sims, rest = 0.15 },
		{ namen = { "Kapitell", "Torkapitell", "Eckleiste", "Deckenbalken", "Kante" }, zu = M.Limestone, farbe = p.sims, rest = 0.25 },
		{ namen = { "Trommelfuge" }, farbe = p.saeule:Lerp(Color3.new(0.2, 0.18, 0.14), 0.4) },
		{ namen = { "Sockel", "Haussockel", "Saeulenfuss", "Trommelfuss", "Steinfuss", "Kopfsockel" }, zu = M.Concrete, farbe = p.sockel, rest = 0.12, variante = p.sockelstoff },
		{ namen = { "Fackelpfeiler", "Steinplatte" }, zu = M.Limestone, farbe = p.sims, rest = 0.2 },
		{ namen = { "Relief" }, farbe = p.tief:Lerp(Color3.new(0.2, 0.18, 0.14), 0.25) },
		{ namen = { "Fries", "Torfries" }, zu = M.Limestone, farbe = p.fries },
		{ namen = { "Dach" }, farbe = p.dach, rest = 0.2, streuung = 0.08 },
		{ namen = { "Fensterrahmen", "Fensterpfosten", "Fensterbank", "Fenstersturz", "Tuerrahmen" }, zu = M.Limestone, farbe = p.sims, rest = 0.1 },
		(if p.fenster then { namen = { "Fenster" }, stoff = M.Neon, farben = p.fenster } else { namen = { "Fenster" }, stoff = M.Neon, zu = M.SmoothPlastic, farbe = p.fensterdunkel }) :: Anstrich,
		{ namen = { "Fenster" }, farbe = p.fensterdunkel, spiegel = 0.08 },
		{ namen = { "Tuer" }, zu = M.WoodPlanks, farbe = p.tuer, variante = "BD_Kistenholz" },
		{ namen = { "Tuerlampe", "Hallenlampe" }, farbe = WARM },
		-- Deckung
		{ namen = { "Kiste" }, zu = M.Brick, walze = false, farbe = p.kiste, streuung = 0.18, variante = p.kistenstoff },
		{ namen = { "Kiste" }, zu = M.Limestone, walze = true, farbe = p.kiste, rest = 0.2, streuung = 0.18 },
		{ namen = { "Altarpfeiler", "Altarplatte", "Altarstufe" }, zu = M.Limestone, farbe = p.sims, rest = 0.3 },
		-- Figuren und Bilder an den Wänden: gemeißelter Stein statt Gold
		{ namen = { "Fassade" }, von = c(232, 176, 66), zu = M.Limestone, farbe = p.figur },
		{ namen = { "Fassade" }, stoff = M.Limestone, farbe = p.sims, rest = 0.55 },
		{ namen = { "Fassade" }, stoff = M.Slate, farbe = p.tief:Lerp(Color3.new(0.2, 0.18, 0.14), 0.55), rest = 0.2 },
		{ namen = { "Fassade" }, stoff = M.Metal, walze = true, farbe = p.bronze, rest = 0.45 },
		{ namen = { "Fassade" }, stoff = M.Metal, farbe = p.eisen, rest = 0.35 },
		{ namen = { "Fassade" }, stoff = M.SmoothPlastic, von = c(238, 230, 206), farbe = p.sims },
		{ namen = { "Fassade" }, stoff = M.SmoothPlastic, farbe = p.tief:Lerp(Color3.new(0.16, 0.14, 0.11), 0.7) },
		{ namen = { "Fassade" }, matt = 0.4 },
		{ namen = { "Statuenkopf", "Statuennase", "Kolossalkopf", "Kolossalbraue", "Kolossalnase", "Kolossalmund", "Kolossalzahn", "Kolossalhorn" }, zu = M.Limestone, farbe = p.figur, rest = 0.4 },
		{ namen = { "Kolossalauge", "Waechterauge" }, zu = M.SmoothPlastic, farbe = p.eisen },
		{ namen = { "Kopfschmuck" }, matt = 0.6 },
		{ namen = { "Torwaechter", "Waechternase", "Waechterbraue", "Waechterhorn", "Waechterzahn", "Waechterrachen" }, zu = M.Limestone, farbe = p.figur, rest = 0.35 },
		{ namen = { "Feuerschale", "Opferschale" }, farbe = p.bronze, rest = 0.35 },
		{ namen = { "Feuer", "Opferfeuer", "F1", "F2", "F3" }, matt = 0.12 },
		-- Grün
		{ namen = { "Efeu", "Efeuranke", "Hangefeu" }, farben = p.laub, streuung = 0.16 },
		{ namen = { "Gras" }, farbe = p.hof:Lerp(p.wedel[1], 0.5) }, -- flache Moosflecken: nah am Boden, sonst sehen sie aus wie Münzen
		{ namen = { "Farnwedel", "Halm", "Stiel" }, farben = p.wedel, streuung = 0.14 },
		{ namen = { "Detail" }, stoff = M.Grass, farben = p.wedel, streuung = 0.14 },
		{ namen = { "Krone" }, farben = p.laub, streuung = 0.12 },
		{ namen = { "Stamm", "Ast" }, farbe = c(112, 94, 74) },
		{ namen = { "Bluete", "Laubblatt" }, matt = 0.35 },
		{ namen = { "Stein" }, farbe = p.sims:Lerp(p.mauer, 0.5), rest = 0.3 },
	}
end
local function tempelfern(p: Palette): { Anstrich }
	return {
		{ namen = { "Detail" }, stoff = M.Neon, farbe = WARM },
		{ namen = { "Detail" }, stoff = M.Sandstone, zu = M.Limestone, farbe = p.sims, rest = 0.4 },
		{ namen = { "Detail" }, stoff = M.Metal, farbe = p.eisen, rest = 0.45 },
		{ namen = { "Detail" }, stoff = M.Carpet, farbe = c(176, 152, 112) },
		{ namen = { "Detail" }, matt = 0.45 },
		{ namen = { "FluegelL", "FluegelR" }, matt = 0.4 },
		-- Berge ringsum
		{ namen = { "Kalkfels" }, farbe = p.fels, rest = 0.35 },
		{ namen = { "Berg" }, farbe = p.fels:Lerp(c(176, 190, 192), 0.55), rest = 0.3 },
		{ namen = { "Dschungelhuegel", "Felsschopf" }, farbe = p.wald, rest = 0.4 },
		{ namen = { "Pyramidenstufe", "Pyramidentempel", "Pyramidentreppe" }, zu = M.Limestone, farbe = p.sims, rest = 0.35 },
		{ namen = { "Pyramidenkamm" }, farbe = p.fries },
		{ namen = { "Wasserfall" }, farbe = c(206, 220, 222), rest = 0.4 },
	}
end

local HOF: Palette = {
	hof = c(140, 132, 118), hofstoff = "BD_Quader", hofmat = M.Brick, weg = c(158, 146, 122), wegstoff = "BD_Beton", wegmat = M.Concrete, rand = c(176, 162, 134), streifen = c(200, 188, 160),
	mauer = c(180, 176, 159), krone = c(198, 188, 168), band = c(174, 128, 104),
	turm = c(188, 181, 161), haus = c(208, 194, 166), hausstoff = "BD_Beton", hausmat = M.Concrete, tief = c(156, 150, 134), tiefstoff = "BD_Bruchstein", hell = c(186, 183, 167), hellstoff = "BD_Bruchstein",
	saeule = c(208, 194, 164), sims = c(204, 190, 160), sockel = c(150, 138, 116), sockelstoff = "BD_BetonFleck", fries = c(172, 112, 82), dach = c(170, 106, 78), kiste = c(189, 185, 168), kistenstoff = "BD_Bruchstein",
	figur = c(180, 164, 134), eisen = c(98, 88, 74), bronze = c(146, 112, 76), laub = { c(104, 122, 68), c(118, 132, 76), c(92, 110, 62) }, wedel = { c(110, 128, 70), c(98, 116, 62), c(126, 138, 82) },
	wiese = c(132, 132, 92), fels = c(168, 164, 150), wald = c(126, 142, 96), matt = 0.4,
	fenster = { c(226, 174, 106), c(204, 152, 92), c(178, 136, 88) }, fensterdunkel = c(76, 70, 60), tuer = c(158, 122, 84),
}
local RUINE: Palette = {
	hof = c(156, 152, 132), hofstoff = "BD_Pflaster", hofmat = M.Cobblestone, weg = c(144, 138, 116), wegstoff = "BD_BetonFleck", wegmat = M.Concrete, rand = c(142, 138, 112), streifen = c(156, 152, 124),
	mauer = c(162, 160, 141), krone = c(132, 134, 104), band = c(118, 124, 90),
	turm = c(170, 166, 147), haus = c(166, 172, 154), hausstoff = "BD_Bruchputz", hausmat = M.Concrete, tief = c(156, 153, 134), tiefstoff = "BD_Quader", hell = c(162, 167, 150), hellstoff = "BD_Bruchputz",
	saeule = c(166, 160, 138), sims = c(156, 150, 126), sockel = c(122, 120, 98), sockelstoff = "BD_BetonFleck", fries = c(142, 118, 94), dach = c(136, 118, 90), kiste = c(166, 162, 144), kistenstoff = "BD_Quader",
	figur = c(150, 148, 126), eisen = c(92, 88, 76), bronze = c(116, 112, 84), laub = { c(98, 116, 60), c(112, 126, 66), c(84, 102, 54), c(126, 134, 78) }, wedel = { c(104, 124, 62), c(90, 110, 54), c(122, 134, 74) },
	wiese = c(116, 122, 78), fels = c(140, 144, 130), wald = c(104, 124, 80), matt = 0.45,
	fensterdunkel = c(62, 60, 50), tuer = c(126, 110, 84),
}

B.Tempelhof = {
	anstrich = alle({ tempel(HOF), MANNSCHAFT, tempelfern(HOF) }),
	nurHoch = { "BD_Kistenholz" },
	schatten = { Dach = true, Mauerkrone = true, Gesims = true },
	ferne = true,
	schritt = { [M.Concrete] = { 1, 1.05 } },
	lampenAus = { Attachment = true, Turmlicht = true, Tuerlampe = true, Pfeilerlicht = true },
	treiben = { Rate = 6, LightInfluence = 1, LightEmission = 0, Color = ColorSequence.new(c(226, 208, 172)) }, -- Blütenstaub in der Sonne
	sonne = { richtung = V(-0.417, 0.642, -0.643), uhr = 14.2, breiten = { 63.4, -16.6, -63.4, 16.6 } }, -- hoch am Himmel: kurze Schatten, heller Hof
	licht = {
		hoch = {
			["Lighting.Brightness"] = 2.8,
			["Lighting.ShadowSoftness"] = 0.12,
			["Lighting.Ambient"] = c(133, 130, 125),
			["Lighting.OutdoorAmbient"] = c(164, 162, 161),
			["Lighting.EnvironmentDiffuseScale"] = 0.4,
			["Lighting.ColorShift_Top"] = c(58, 38, 8),
			["Lighting.ExposureCompensation"] = -0.1,
			["Atmosphere.Density"] = 0.28,
			["Atmosphere.Haze"] = 1.5,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(210, 200, 178),
			["Atmosphere.Decay"] = c(150, 136, 116),
			["Atmosphere.Glare"] = 0.3,
			["ColorCorrectionEffect.TintColor"] = c(255, 248, 236),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = -0.08,
			["BloomEffect.Intensity"] = 0.6,
			["SunRaysEffect.Intensity"] = 0.08,
		},
		flach = {
			["Lighting.Ambient"] = c(118, 113, 107),
			["Lighting.OutdoorAmbient"] = c(140, 136, 131),
			["Lighting.ExposureCompensation"] = 0,
			["Atmosphere.Density"] = 0.28,
			["Atmosphere.Haze"] = 1.5,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(206, 196, 176),
			["Atmosphere.Decay"] = c(150, 136, 118),
			["ColorCorrectionEffect.TintColor"] = c(255, 248, 238),
			["ColorCorrectionEffect.Contrast"] = 0.22,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	strahler = {
		{ ort = V(-78.6, 7.85, -6.3), ziel = V(-78.6, 0, -6.2), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(78.6, 7.85, -6.3), ziel = V(78.6, 0, -6.2), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
	},
	anbau = { teile = { 0, 170, 800 }, schatten = 0, netze = 260, laub = { krone = 4, palme = 0 } },
	fenster = { rahmen = c(204, 190, 160), bank = c(196, 180, 148), stoff = { c(172, 112, 82), c(196, 172, 130), c(126, 134, 96) } },
	mauerwerk = { stil = "tempelHof", teile = { 0, 700, 2475 }, stoffe = { sockel = "BD_BetonFleck", stein = "BD_Quader", bruch = "BD_Bruchstein", holz = "BD_Kistenholz", putz = "BD_Beton" } },
}

B.Tempelruinen = {
	anstrich = alle({ tempel(RUINE), MANNSCHAFT, tempelfern(RUINE) }),
	nurHoch = { "BD_Kistenholz" },
	schatten = { Dach = true, Mauerkrone = true },
	ferne = true,
	schritt = { [M.Concrete] = { 1, 1.05 } },
	lampenAus = { Attachment = true, Turmlicht = true, Tuerlampe = true, Pfeilerlicht = true },
	treiben = { Rate = 9, LightInfluence = 1, LightEmission = 0, Color = ColorSequence.new(c(206, 208, 160)) }, -- Pollen
	sonne = { richtung = V(-0.482, 0.595, -0.643), uhr = 14.6, breiten = { 63.4, -16.6, -63.4, 16.6 } },
	licht = {
		hoch = {
			["Lighting.Brightness"] = 2.6,
			["Lighting.ShadowSoftness"] = 0.2,
			["Lighting.Ambient"] = c(134, 134, 126),
			["Lighting.OutdoorAmbient"] = c(167, 168, 160),
			["Lighting.EnvironmentDiffuseScale"] = 0.4,
			["Lighting.ColorShift_Top"] = c(60, 44, 6),
			["Lighting.ExposureCompensation"] = -0.1,
			["Atmosphere.Density"] = 0.34,
			["Atmosphere.Haze"] = 2.2,
			["Atmosphere.StartDistance"] = 55,
			["Atmosphere.Color"] = c(196, 200, 172),
			["Atmosphere.Decay"] = c(130, 138, 108),
			["Atmosphere.Glare"] = 0.5,
			["ColorCorrectionEffect.TintColor"] = c(252, 252, 238),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = -0.08,
			["BloomEffect.Intensity"] = 0.6,
			["SunRaysEffect.Intensity"] = 0.12,
		},
		flach = {
			["Lighting.Ambient"] = c(120, 120, 110),
			["Lighting.OutdoorAmbient"] = c(136, 138, 128),
			["Lighting.ExposureCompensation"] = 0,
			["Atmosphere.Density"] = 0.32,
			["Atmosphere.Haze"] = 2,
			["Atmosphere.StartDistance"] = 55,
			["Atmosphere.Color"] = c(190, 194, 168),
			["Atmosphere.Decay"] = c(130, 136, 110),
			["ColorCorrectionEffect.TintColor"] = c(252, 252, 240),
			["ColorCorrectionEffect.Contrast"] = 0.22,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	strahler = {
		{ ort = V(-140.8, 9.95, 20.5), ziel = V(-140.8, 0, 20.6), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(140.8, 9.95, 20.5), ziel = V(140.8, 0, 20.6), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(-141.2, 7.95, -31.4), ziel = V(-141.2, 0, -31.3), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(141.2, 7.95, -31.4), ziel = V(141.2, 0, -31.3), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
		-- die Mauer im Norden steht im eigenen Schatten
		{ ort = V(-66, 10.35, -97.66), ziel = V(-66, 0, -89), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(0, 10.35, -97.66), ziel = V(0, 0, -89), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(66, 10.35, -97.66), ziel = V(66, 0, -89), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		-- unter den zwei großen Dächern
		{ ort = V(-84.7, 7.9, 58), ziel = V(-84.7, 0, 58.1), weit = 30, hell = 5, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(84.7, 7.9, -58), ziel = V(84.7, 0, -57.9), weit = 30, hell = 5, winkel = 150, farbe = WARM, halle = true },
	},
	anbau = { teile = { 0, 190, 1150 }, schatten = 0, netze = 380, laub = { krone = 3, palme = 0 } },
	fenster = { rahmen = c(166, 162, 138), bank = c(152, 150, 126), stoff = { c(120, 116, 92), c(134, 124, 98), c(104, 112, 80) } },
	mauerwerk = { stil = "tempelRuine", teile = { 0, 780, 2475 }, stoffe = { sockel = "BD_BetonFleck", stein = "BD_Quader", bruch = "BD_Bruchputz", holz = "BD_Kistenholz", putz = "BD_Bruchputz" } },
}

-- ---------- Kirschgarten: Frühlingsnachmittag zwischen Holz, Papier und Wasser ----------
local HOLZ, HOLZHELL, PAPIER = c(124, 94, 72), c(164, 134, 102), c(222, 210, 184)
B.Kirschgarten = {
	anstrich = alle({
		{
			{ namen = { "Lichthof", "Turmlicht", "Papierstreifen" }, fort = true }, -- rosa Schein; Papierstreifen am Tor sind Zeichen eines Glaubens
			{ namen = { "Detail" }, stoff = M.SmoothPlastic, von = c(92, 132, 58), walze = true, bis = 0.3, fort = true }, -- 65 Ringe am Wandbambus, 0,03 Studs dicker als der Stab: Dafür haben die Teiche Ufersteine
			{ namen = { "Boden" }, farbe = c(146, 152, 117) }, -- Rasen, von vielen Füßen abgelaufen: matter als frisches Gras, aber genauso hell (davor müssen dunkle Roboter auffallen); die Farbflecken darin malt client/Anbautempel.luau
			{ namen = { "Weg", "Mittelfeld" }, zu = M.Pebble, farbe = c(196, 186, 166), variante = "BD_Kies" },
			{ namen = { "Wegrand", "Mauersockel", "Haussockel", "Turmsockel", "Schwelle" }, zu = M.Concrete, farbe = c(142, 137, 128), rest = 0.2, variante = "BD_BetonFleck" },
			{ namen = { "Mittelring" }, zu = M.Slate, farbe = c(164, 158, 144) },
			{ namen = { "Streifen" }, zu = M.SmoothPlastic, farbe = c(196, 186, 164) },
			{ namen = { "Teamstreifen" }, matt = 0.45 },
			{ namen = { "Trittstein", "Stein" }, farbe = c(158, 152, 142), rest = 0.3 },
			{ namen = { "Gelaende" }, farbe = c(130, 138, 100) },
			-- Mauer: verwitterte Bretter zwischen dunklen Pfosten
			{ namen = { "Mauer" }, zu = M.WoodPlanks, farbe = c(187, 163, 132), variante = "BD_Bretter" },
			{ namen = { "RaumHuelle" }, stoff = M.Wood, von = c(178, 171, 158), zu = M.WoodPlanks, farbe = c(187, 163, 132), variante = "BD_Bretter" },
			{ namen = { "Mauerkrone", "Pfeiler" }, farbe = c(104, 98, 92) },
			{ namen = { "Mauerlicht" }, zu = M.Wood, farbe = HOLZ },
			-- Türme und Häuser: Lehmputz in Creme, dazwischen Holz
			{ namen = { "Wand" }, stoff = M.Wood, von = c(92, 58, 44), zu = M.Wood, farbe = HOLZ, variante = "BD_Balken" },
			{ namen = { "Wand", "RaumHuelle" }, stoff = M.Wood, ab = 14.9, ueber = 7.4, zu = M.Concrete, farbe = c(226, 211, 182), streuung = 0.04, variante = "BD_Beton" },
			{ namen = { "Wand", "RaumHuelle" }, stoff = M.Wood, zu = M.WoodPlanks, farbe = c(204, 180, 146), streuung = 0.08, variante = "BD_Bretter" },
			{ namen = { "Wand", "RaumHuelle" }, stoff = M.Plaster, walze = true, zu = M.Concrete, farbe = c(228, 215, 188), variante = "BD_Beton" },
			{ namen = { "Wand", "RaumHuelle", "Pagode", "Dorfhaus" }, stoff = M.Plaster, zu = M.Concrete, farbe = c(230, 216, 188), rest = 0.1, variante = "BD_Beton" },
			{ namen = { "Holzpfosten", "Holzbalken", "Eckleiste", "Fensterrahmen", "Tuerrahmen", "Papiergitter", "Pagodenbalken" }, zu = M.Wood, farbe = HOLZ, variante = "BD_Balken" },
			{ namen = { "Kante" }, farbe = c(120, 108, 94) },
			{ namen = { "Papierwand" }, farbe = PAPIER, rest = 0.2 },
			{ namen = { "Dach", "Dachkante", "Dachspitze", "Ziegelkante" }, farbe = c(116, 120, 122), rest = 0.5 },
			{ namen = { "First" }, zu = M.Slate, farbe = c(124, 122, 116) },
			{ namen = { "Fenster" }, stoff = M.Neon, farben = { c(244, 214, 160), c(228, 192, 138), c(212, 178, 130) } },
			{ namen = { "Fenster" }, farbe = c(206, 194, 168), rest = 0.3 },
			{ namen = { "Tuer" }, zu = M.WoodPlanks, farbe = c(148, 116, 84), variante = "BD_Kistenholz" },
			{ namen = { "Tuervorhang" }, matt = 0.4 },
			{ namen = { "Tuerlampe", "Laternenlicht" }, farbe = WARM },
			{ namen = { "Papierlaterne" }, von = c(232, 60, 56), farbe = c(214, 116, 84) },
			{ namen = { "Papierlaterne" }, farbe = c(250, 216, 160) },
			{ namen = { "Laternenpfosten", "Laternenarm" }, zu = M.Wood, farbe = HOLZ, variante = "BD_Balken" },
			{ namen = { "Laternendach", "Laternenknauf" }, farbe = c(142, 138, 130), rest = 0.4 },
			{ namen = { "Matte" }, farbe = c(196, 184, 136) },
			-- Deckung
			{ namen = { "Kiste" }, stoff = M.LeafyGrass, farbe = c(118, 134, 76), streuung = 0.14 },
			{ namen = { "Heckentrieb" }, farbe = c(134, 150, 86), streuung = 0.2 },
			{ namen = { "Heckenrahmen" }, zu = M.WoodPlanks, farbe = c(132, 102, 74), variante = "BD_Kistenholz" },
			{ namen = { "Kiste" }, stoff = M.Granite, farbe = c(168, 163, 152), rest = 0.3, streuung = 0.14 },
			-- Grün und Blüten
			{ namen = { "Bambus" }, farbe = c(142, 154, 92), rest = 0.4 },
			{ namen = { "Bambusblatt", "Farnwedel", "Halm", "Rasen", "Stiel" }, farben = { c(112, 132, 70), c(126, 142, 80), c(98, 118, 62) }, streuung = 0.14 },
			{ namen = { "Mooskissen" }, farbe = c(116, 128, 76) },
			{ namen = { "Krone" }, von = c(236, 150, 192), farben = { c(236, 184, 198), c(228, 168, 186), c(242, 202, 210) }, streuung = 0.1 },
			{ namen = { "Krone" }, von = c(120, 160, 90), matt = 0.4 },
			{ namen = { "Krone" }, farben = { c(244, 214, 220), c(238, 196, 206), c(246, 226, 228) }, streuung = 0.08 },
			{ namen = { "Bluete", "Bluetenschnee" }, matt = 0.2 },
			{ namen = { "Stamm", "Ast" }, farbe = c(98, 78, 68) },
			-- Das große Tor: naturbelassenes, dunkles Holz
			{ namen = { "Torii" }, farbe = c(128, 94, 68) },
			{ namen = { "Strohseil", "Toriitafel" }, zu = M.Wood, farbe = c(116, 88, 66) }, -- Seil und Tafel haben eine Hülle, darum bleiben sie: als Rundholz und Stützbrett zwischen den Balken
			{ namen = { "Toriidach", "Toriischwinge" }, zu = M.Wood, farbe = c(104, 84, 68) },
			{ namen = { "Toriifuss" }, farbe = c(142, 138, 130) },
			-- Bilder an den Wänden
			{ namen = { "Fassade" }, stoff = M.Neon, von = c(236, 72, 48), farbe = c(224, 128, 92) },
			{ namen = { "Fassade" }, stoff = M.Neon, matt = 0.5 },
			{ namen = { "Fassade" }, stoff = M.Wood, farbe = HOLZ, rest = 0.2 },
			{ namen = { "Fassade" }, stoff = M.SmoothPlastic, walze = true, von = c(190, 48, 40), farbe = c(214, 156, 166) }, -- Rollbilder: rosa Mond statt roter Scheibe auf Weiß (das wäre eine Flagge)
			{ namen = { "Fassade" }, stoff = M.SmoothPlastic, matt = 0.35 },
		},
		{ { namen = { "Teamfahne" }, von = c(212, 108, 140), farbe = c(196, 146, 154) } :: Anstrich },
		MANNSCHAFT,
		{
			{ namen = { "Detail" }, stoff = M.Neon, farbe = WARM },
			{ namen = { "Detail" }, stoff = M.WoodPlanks, farbe = HOLZHELL, rest = 0.5 },
			{ namen = { "Detail" }, stoff = M.Wood, farbe = HOLZ, rest = 0.4 },
			{ namen = { "Detail" }, stoff = M.Grass, matt = 0.35 },
			{ namen = { "Detail" }, stoff = M.Metal, farbe = c(110, 100, 88), rest = 0.45 },
			{ namen = { "Detail" }, stoff = M.Granite, farbe = c(150, 146, 136), rest = 0.4 },
			{ namen = { "Detail" }, stoff = M.SmoothPlastic, matt = 0.45 },
			{ namen = { "FluegelL", "FluegelR" }, matt = 0.4 },
			-- Ferne: Pagoden, Dorf, Hügel, Schneeberg
			{ namen = { "Pagodendach" }, farbe = c(98, 102, 106), rest = 0.35 },
			{ namen = { "Pagodenspitze" }, farbe = c(150, 132, 98) },
			{ namen = { "Dorfdach" }, farbe = c(106, 110, 112) },
			{ namen = { "Gruener Huegel" }, farbe = c(142, 156, 112), rest = 0.4 },
			{ namen = { "Blauer Huegel" }, farbe = c(150, 164, 164), rest = 0.4 },
			{ namen = { "Schneeberg" }, matt = 0.45 },
		},
	}),
	nurHoch = { "BD_Kistenholz", "BD_Balken" },
	schatten = { Dach = true, Mauerkrone = true },
	ferne = true,
	schritt = { [M.Concrete] = { 1, 1 }, [M.WoodPlanks] = { 1, 1 }, [M.Pebble] = { 1, 1.05 } },
	lampenAus = { Attachment = true, Turmlicht = true, Tuerlampe = true, Pfeilerlicht = true },
	sonne = { richtung = V(0.561, 0.801, -0.208), uhr = 9.667, breiten = { 35.4, 11.4, -35.4, -11.4 } }, -- Vormittag, die Sonne steht hoch im Osten
	licht = {
		hoch = {
			["Lighting.Brightness"] = 2.7,
			["Lighting.ShadowSoftness"] = 0.16,
			["Lighting.Ambient"] = c(134, 131, 131),
			["Lighting.OutdoorAmbient"] = c(166, 164, 166),
			["Lighting.EnvironmentDiffuseScale"] = 0.4,
			["Lighting.ColorShift_Top"] = c(50, 34, 14),
			["Lighting.ExposureCompensation"] = -0.1,
			["Atmosphere.Density"] = 0.28,
			["Atmosphere.Haze"] = 1.5,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(214, 206, 204),
			["Atmosphere.Decay"] = c(158, 146, 146),
			["Atmosphere.Glare"] = 0.3,
			["ColorCorrectionEffect.TintColor"] = c(255, 249, 243),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.6,
			["SunRaysEffect.Intensity"] = 0.08,
		},
		flach = {
			["Lighting.Ambient"] = c(120, 117, 115),
			["Lighting.OutdoorAmbient"] = c(140, 137, 137),
			["Lighting.ExposureCompensation"] = 0,
			["Atmosphere.Density"] = 0.28,
			["Atmosphere.Haze"] = 1.5,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(208, 202, 200),
			["Atmosphere.Decay"] = c(156, 146, 146),
			["ColorCorrectionEffect.TintColor"] = c(255, 250, 245),
			["ColorCorrectionEffect.Contrast"] = 0.22,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	strahler = {
		{ ort = V(-70, 10.35, -63.04), ziel = V(-68, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM }, -- die Mauer im Norden steht im eigenen Schatten
		{ ort = V(0, 10.35, -63.04), ziel = V(0, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(70, 10.35, -63.04), ziel = V(68, 0, -55), weit = 40, hell = 5, winkel = 115, farbe = WARM },
		{ ort = V(-34, 9.4, 4.5), ziel = V(-34, 0, 4.6), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
		{ ort = V(34, 9.4, 4.5), ziel = V(34, 0, 4.6), weit = 26, hell = 5, winkel = 150, farbe = WARM, halle = true },
	},
	anbau = { teile = { 0, 190, 690 }, schatten = 0, netze = 444, laub = { krone = 4, palme = 0 } },
	fenster = { rahmen = HOLZ, bank = c(140, 110, 82), stoff = { c(206, 170, 170), c(196, 184, 156), c(148, 160, 128) } },
	mauerwerk = { stil = "tempelGarten", teile = { 0, 800, 2900 }, stoffe = { holz = "BD_Balken", latten = "BD_Kistenholz", putz = "BD_Beton" } },
}

return B
