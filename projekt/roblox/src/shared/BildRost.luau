--!strict
-- BildRost: neues Aussehen der Karten Containerhafen und Schrottplatz. Gesammelt in Kartenbild.luau, die Felder erklärt Bildart.luau; Vorbild ist BildPolar.luau.
-- Dazu gehören client/Wandrost.luau (was an den Wänden hängt) und client/Anbaurost.luau (was dazukommt).
local Bildart = require(script.Parent.Bildart)

local c = Color3.fromRGB
local M = Enum.Material
local V = Vector3.new

local B = {} :: { [string]: Bildart.Bild }

-- Containerhafen: dunstiger Morgen am Kai. Die Sonne steht tief über dem Wasser und wirft lange Schatten übers Feld. Ausgeblichener Lack, Rostnasen, ölfleckiger Beton;
-- die lange Mauer ist eine Wand aus gestapelten Containern (Wandrost: rostHafen).
B.Containerhafen = {
	anstrich = {
		-- weg damit: gemalte Fugen, gekreuzte Harpunen, aufgeschlitzte Türen, Wimpel, aufgesetzte Rippen und weiße Streifen auf den Hallen (dort zeigt der Wandstil jetzt Container)
		{ namen = { "Fuge" }, fort = true },
		{ namen = { "Brueckendeck", "Brueckenpfeiler", "Brueckenseil", "Wasserlinie" }, matt = 0.62 }, -- weit weg im Dunst: Kräftiges Rot sah aus wie Spielzeug
		{ namen = { "Lichthof", "Mauerlicht" }, von = c(255, 138, 42), fort = true },
		{ namen = { "Fassade" }, stoff = M.Wood, von = c(120, 80, 50), fort = true },
		{ namen = { "Fassade" }, stoff = M.Leather, von = c(186, 152, 100), bis = 1.6, fort = true },
		{ namen = { "Fassade" }, stoff = M.Leather, von = c(150, 118, 74), bis = 1.6, fort = true },
		{ namen = { "Fassade" }, stoff = M.Metal, walze = false, von = c(196, 202, 212), bis = 1, fort = true },
		{ namen = { "Fassade" }, stoff = M.SmoothPlastic, von = c(20, 24, 32), fort = true },
		{ namen = { "Containerschild" }, fort = true },
		{ namen = { "Netz", "Kistenfuge" }, fort = true }, -- grüne Teppichflächen an Mauer und Kisten: Dort kommen Leisten und Planen hin (Anbaurost)
		{ namen = { "Farbstreifen" }, fort = true },
		{ namen = { "Rippe" }, stoff = M.Metal, von = c(37, 82, 91), bis = 18, fort = true },
		{ namen = { "Rippe" }, stoff = M.Metal, von = c(47, 98, 107), bis = 18, fort = true },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(214, 64, 52), bis = 1.16, fort = true },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(58, 116, 206), bis = 1.16, fort = true },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(255, 206, 84), bis = 1.16, fort = true },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(255, 255, 255), bis = 1.16, fort = true },
		-- Boden
		{ namen = { "Boden" }, zu = M.Concrete, farbe = c(109, 109, 106), variante = "BD_BetonFleck" },
		{ namen = { "Teamstreifen" }, zu = M.Concrete, matt = 0.45, variante = "BD_BetonFleck" }, -- abgefahrene Farbe auf dem Beton
		{ namen = { "Weg" }, zu = M.Asphalt, farbe = c(98, 98, 98), variante = "BD_Asphalt" },
		{ namen = { "Mittelfeld" }, zu = M.Concrete, farbe = c(112, 110, 105), variante = "BD_BetonFleck" },
		{ namen = { "Haussockel" }, zu = M.Concrete, farbe = c(118, 117, 113), variante = "BD_BetonFleck" },
		{ namen = { "Hallenboden" }, farbe = c(130, 118, 102), variante = "BD_Diele" },
		{ namen = { "Wegrand" }, farbe = c(158, 152, 134) }, -- abgefahrene Farbe
		{ namen = { "Mittelring" }, farbe = c(142, 137, 122) },
		{ namen = { "Streifen" }, stoff = M.Neon, zu = M.SmoothPlastic, farbe = c(142, 112, 62) },
		{ namen = { "Pfuetze" }, farbe = c(94, 95, 92), rest = 0.3, spiegel = 0.14 },
		{ namen = { "Reifenfender", "Fender" }, farbe = c(92, 88, 83), rest = 0.4 }, -- alter Gummi, sonst schwarze Löcher in der Mauer
		{ namen = { "Asphaltriss" }, farbe = c(66, 66, 66) },
		{ namen = { "Stellplatz" }, farbe = c(158, 132, 74) },
		{ namen = { "Gelaende" }, farbe = c(84, 104, 110) },
		-- Leuchtlinien werden zu rostigen Blechleisten; nur die Teamfarben leuchten weiter
		{ namen = { "Fenster" }, stoff = M.Neon, farbe = c(236, 190, 124) },
		-- Außenmauer und Hallen
		{ namen = { "Mauer" }, zu = M.CorrodedMetal, farbe = c(88, 106, 108), variante = "BD_Rippenblech" },
		{ namen = { "RaumHuelle" }, stoff = M.Metal, von = c(35, 95, 107), zu = M.CorrodedMetal, farbe = c(88, 106, 108), variante = "BD_Rippenblech" },
		{ namen = { "RaumHuelle" }, stoff = M.Metal, von = c(52, 116, 129), zu = M.CorrodedMetal, farbe = c(104, 122, 122), rest = 0.3, variante = "BD_Rippenblech" },
		{ namen = { "Mauerkrone", "Pfeiler" }, zu = M.CorrodedMetal, farbe = c(92, 88, 82), rest = 0.2, variante = "BD_Rostlauf" },
		{ namen = { "Sockel", "Kopfleiste", "Kante" }, stoff = M.Metal, farbe = c(88, 80, 72), rest = 0.2 },
		{ namen = { "Wand" }, stoff = M.Metal, zu = M.Metal, farben = { c(108, 122, 118), c(146, 98, 80), c(150, 136, 106), c(112, 118, 124) }, streuung = 0.08, variante = "BD_Rippenblech" },
		{ namen = { "Wand" }, stoff = M.Concrete, walze = true, zu = M.Concrete, farbe = c(178, 172, 158), rest = 0.3, variante = "BD_PutzBlatt" }, -- Leuchttürme: abgeblätterter Kalk
		{ namen = { "Wand" }, stoff = M.Concrete, farbe = c(128, 126, 121), variante = "BD_BetonFleck" },
		{ namen = { "Turmstreifen", "Turmdach" }, von = c(206, 60, 47), farbe = c(140, 90, 76), rest = 0.3 },
		{ namen = { "Leuchtturm" }, matt = 0.6 },
		-- Container und Kisten
		{ namen = { "Riegel" }, farbe = c(124, 112, 94), matt = 0.3, rest = 0.3, variante = "BD_Rippenblech" },
		{ namen = { "Kiste" }, stoff = M.Metal, von = c(74, 105, 172), zu = M.CorrodedMetal, farbe = c(108, 114, 122), variante = "BD_Rippenblech" },
		{ namen = { "Kiste" }, stoff = M.Metal, von = c(208, 206, 196), zu = M.Metal, farbe = c(154, 149, 136), variante = "BD_Rippenblech" },
		{ namen = { "Kiste" }, stoff = M.Metal, von = c(215, 158, 51), zu = M.CorrodedMetal, farbe = c(150, 142, 116), variante = "BD_Rippenblech" },
		{ namen = { "Kiste" }, stoff = M.Metal, zu = M.CorrodedMetal, farbe = c(146, 98, 80), variante = "BD_Rippenblech" },
		{ namen = { "Rippe", "Containerrahmen" }, stoff = M.Metal, von = c(55, 77, 124), farbe = c(90, 96, 104) },
		{ namen = { "Rippe", "Containerrahmen" }, stoff = M.Metal, von = c(146, 144, 137), farbe = c(128, 122, 110) },
		{ namen = { "Rippe", "Containerrahmen" }, stoff = M.Metal, von = c(152, 112, 37), farbe = c(132, 106, 68) },
		{ namen = { "Rippe", "Containerrahmen" }, stoff = M.Metal, von = c(144, 55, 46), farbe = c(120, 72, 58) },
		{ namen = { "Kiste" }, stoff = M.SmoothPlastic, walze = true, zu = M.CorrodedMetal, farben = { c(140, 94, 78), c(108, 112, 110), c(126, 120, 106) }, streuung = 0.16, variante = "BD_Rostlauf" },
		{ namen = { "Kiste" }, stoff = M.SmoothPlastic, zu = M.WoodPlanks, farben = { c(144, 120, 94), c(130, 116, 100), c(150, 122, 88) }, streuung = 0.12, variante = "BD_Kistenholz" },
		{ namen = { "Kiste" }, stoff = M.Wood, farbe = c(126, 104, 82), rest = 0.4, variante = "BD_Balken" },
		{ namen = { "Kiste" }, stoff = M.WoodPlanks, farbe = c(144, 120, 94), rest = 0.4, variante = "BD_Kistenholz" },
		{ namen = { "Kiste" }, stoff = M.Concrete, farbe = c(142, 140, 134), rest = 0.3, variante = "BD_BetonFleck" },
		-- Holzhäuser: verwitterte Farbe auf Brettern
		{ namen = { "Wand", "RaumHuelle" }, stoff = M.WoodPlanks, von = c(66, 128, 146), farbe = c(100, 118, 120), rest = 0.25, variante = "BD_Bretter" },
		{ namen = { "Wand", "RaumHuelle" }, stoff = M.WoodPlanks, von = c(68, 97, 145), farbe = c(136, 136, 130), rest = 0.25, variante = "BD_Bretter" },
		{ namen = { "Wand", "RaumHuelle" }, stoff = M.WoodPlanks, von = c(220, 212, 196), farbe = c(196, 204, 198), rest = 0.25, variante = "BD_Bretter" },
		{ namen = { "Eckleiste", "Fensterrahmen", "Fensterpfosten", "Fensterbank", "Fenstersturz", "Tuerrahmen" }, zu = M.Wood, farbe = c(164, 158, 146), variante = "BD_Balken" },
		{ namen = { "Dach", "First" }, stoff = M.Metal, von = c(118, 65, 53), zu = M.CorrodedMetal, farbe = c(128, 82, 66), rest = 0.3, variante = "BD_Rostlauf" },
		{ namen = { "Dach", "First" }, stoff = M.Metal, zu = M.CorrodedMetal, farbe = c(118, 112, 104), rest = 0.3, variante = "BD_Rostlauf" },
		{ namen = { "RaumHuelle", "Raum" }, stoff = M.SmoothPlastic, matt = 0.6 },
		{ namen = { "Tuer" }, matt = 0.5 },
		-- Fassade: Containertüren, Haigebiss, Schiffslampen – alles bleibt, nur alt und stumpf
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(60, 92, 118), farbe = c(96, 106, 110) },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(196, 202, 212), farbe = c(132, 130, 124) },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(168, 124, 60), farbe = c(128, 102, 68) },
		{ namen = { "Fassade" }, stoff = M.Limestone, farbe = c(164, 152, 130), rest = 0.5 },
		{ namen = { "Fassade" }, stoff = M.SmoothPlastic, von = c(248, 246, 236), farbe = c(196, 188, 168) },
		-- Tribünen, Ladung an der Mauer
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 138, 42), zu = M.Metal, farbe = c(108, 72, 54) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 90, 78), ab = 3, zu = M.Metal, farbe = c(124, 62, 52) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(77, 141, 255), ab = 3, zu = M.Metal, farbe = c(60, 82, 118) },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(255, 90, 78), farbe = c(132, 66, 56) },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(77, 141, 255), farbe = c(66, 88, 124) },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(166, 59, 51), farbe = c(116, 62, 54) },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(50, 92, 166), farbe = c(62, 80, 108) },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(255, 255, 255), farbe = c(150, 138, 116) }, -- Leinen
		{ namen = { "Detail" }, stoff = M.Leather, matt = 0.6 }, -- Säcke
		{ namen = { "Detail" }, stoff = M.Metal, ab = 9, farbe = c(110, 108, 104), rest = 0.6, variante = "BD_Rippenblech" },
		{ namen = { "Detail" }, stoff = M.WoodPlanks, von = c(150, 108, 66), farbe = c(134, 112, 88), streuung = 0.14 },
		{ namen = { "Detail" }, stoff = M.WoodPlanks, farbe = c(112, 104, 92) },
		{ namen = { "Detail" }, stoff = M.Wood, farbe = c(106, 88, 68), rest = 0.4 },
		{ namen = { "Detail" }, stoff = M.SmoothPlastic, von = c(58, 116, 206), farbe = c(88, 108, 128) },
		{ namen = { "Detail" }, stoff = M.SmoothPlastic, von = c(236, 150, 50), farbe = c(160, 118, 72) },
		{ namen = { "Detail" }, stoff = M.SmoothPlastic, von = c(214, 64, 52), farbe = c(146, 74, 60) },
		{ namen = { "Detail" }, stoff = M.SmoothPlastic, farbe = c(186, 182, 170) },
		{ namen = { "Detail" }, stoff = M.Ice, farbe = c(176, 186, 186) },
		{ namen = { "Detail" }, stoff = M.Rubber, matt = 0.6 },
		{ namen = { "Leib", "Kopf", "ArmL", "ArmR", "Tuch" }, matt = 0.6 }, -- Zuschauer
		{ namen = { "Teamfahne" }, von = c(255, 90, 78), farbe = c(138, 58, 48), rest = 0.3 },
		{ namen = { "Teamfahne" }, farbe = c(54, 80, 124), rest = 0.3 },
		{ namen = { "Tau" }, farbe = c(118, 104, 82), rest = 0.3 },
		{ namen = { "Boje", "Bojenspitze" }, farbe = c(150, 82, 64), rest = 0.3 },
		{ namen = { "Rettungsring" }, von = c(236, 96, 48), farbe = c(158, 86, 62) },
		{ namen = { "Rettungsring", "Bojenband" }, farbe = c(178, 174, 162) },
		{ namen = { "Laeufer" }, farbe = c(174, 178, 168) },
		-- draußen: Kräne, Schiffe, gestapelte Container im Dunst
		{ namen = { "Kranbein", "Kranbalken", "Kranstrebe", "Kranspitze" }, zu = M.CorrodedMetal, farbe = c(112, 100, 88), rest = 0.3, variante = "BD_Rostlauf" },
		{ namen = { "Container", "Hakencontainer" }, matt = 0.65 },
		{ namen = { "Rippe" }, matt = 0.5 },
		{ namen = { "Schiffscontainer", "Schiffsrumpf", "Schiffsbug", "Schiffsbruecke", "Schiffsschlot", "Boje", "Segel" }, matt = 0.65 },
		{ namen = { "Kuestenberg" }, matt = 0.4 },
	},
	nurHoch = { "BD_Balken", "BD_Diele", "BD_PutzBlatt" }, -- „Mittel“: 6 Stoffe
	schatten = { Dach = true },
	lampenAus = { Pfeilerlicht = true, Turmlicht = true }, -- am Tag wirkungslos; dafür leuchten Wandlampen in den Schatten unter der Mauer
	-- von der langen Mauer bei +Z her, 21 Grad hoch, leicht schräg: vor beiden Lagern liegt gleich viel Sonne
	sonne = { richtung = V(0.33, 0.358, 0.8735), uhr = 9.155, breiten = { -37.46, 84.26, 37.46, -84.26 } },
	licht = {
		hoch = {
			["Lighting.Brightness"] = 3.2,
			["Lighting.ShadowSoftness"] = 0.08,
			["Lighting.Ambient"] = c(150, 147, 143),
			["Lighting.OutdoorAmbient"] = c(240, 238, 238),
			["Lighting.EnvironmentDiffuseScale"] = 0.55,
			["Lighting.ColorShift_Top"] = c(44, 30, 12),
			["Lighting.ExposureCompensation"] = 0,
			["Atmosphere.Density"] = 0.45,
			["Atmosphere.Haze"] = 3,
			["Atmosphere.StartDistance"] = 55,
			["Atmosphere.Color"] = c(204, 190, 168),
			["Atmosphere.Decay"] = c(140, 132, 122),
			["Atmosphere.Glare"] = 0.35,
			["ColorCorrectionEffect.TintColor"] = c(255, 250, 242),
			["ColorCorrectionEffect.Contrast"] = 0.23,
			["ColorCorrectionEffect.Saturation"] = -0.12,
			["BloomEffect.Intensity"] = 0.55,
			["SunRaysEffect.Intensity"] = 0.14,
		},
		flach = {
			["Lighting.Ambient"] = c(112, 112, 110),
			["Atmosphere.StartDistance"] = 55,
			["Atmosphere.Color"] = c(196, 188, 174),
			["ColorCorrectionEffect.Contrast"] = 0.2,
			["ColorCorrectionEffect.Saturation"] = -0.05,
			["BloomEffect.Intensity"] = 0.5,
		},
	},
	strahler = {
		{ ort = V(-22, 10.35, 63.04), ziel = V(-26, 0, 53), weit = 40, hell = 8.8, winkel = 100, farbe = c(255, 196, 128) },
		{ ort = V(22, 10.35, 63.04), ziel = V(26, 0, 53), weit = 40, hell = 8.8, winkel = 100, farbe = c(255, 196, 128) },
		-- unter der Decke der beiden offenen Hallen: Dort stand ein dunkler Gegner sonst im Dunkeln
		{ ort = V(-85.9, 7.75, 9.9), ziel = V(-85.9, 0, 6), weit = 18, hell = 4, winkel = 130, farbe = c(255, 206, 146), halle = true },
		{ ort = V(85.9, 7.75, 9.9), ziel = V(85.9, 0, 6), weit = 18, hell = 4, winkel = 130, farbe = c(255, 206, 146), halle = true },
	},
	baender = {
		{ von = V(-22, 10.3, 62.7), nach = V(-25, 1, 54.5), breit0 = 1, breit1 = 9, durch = 0.89, farbe = c(255, 200, 136), art = "lampe" },
		{ von = V(22, 10.3, 62.7), nach = V(25, 1, 54.5), breit0 = 1, breit1 = 9, durch = 0.89, farbe = c(255, 200, 136), art = "lampe" },
	},
	rand = { 0, 0, 0.22 },
	anbau = { teile = { 0, 70, 640 }, schatten = 24, netze = 90 },
	fenster = { rahmen = c(128, 122, 110), bank = c(140, 134, 120), stoff = { c(104, 74, 60), c(82, 92, 92), c(128, 114, 88) } },
	mauerwerk = { stil = "rostHafen", teile = { 0, 640, 3440 }, stoffe = { container = "BD_Rippenblech", sicke = "BD_Rippenblech", rost = "BD_Rostlauf", tuer = "BD_Rippenblech", holz = "BD_Kistenholz" } },
}

-- Schrottplatz: Nacht unter Natriumlampen. Staub hängt in der Luft und nimmt das Lampenlicht auf, der Boden ist festgefahrene Schlacke, die Mauer aus Blechtafeln
-- zusammengeflickt (Wandrost: rostPlatz). Alles Neongelb ist weg: Es leuchten nur noch Lampen, Fenster und die Teamfarben.
B.Schrottplatz = {
	anstrich = {
		{ namen = { "Fuge" }, fort = true },
		{ namen = { "Kuehlturmrand", "Schornsteinring" }, matt = 0.55 },
		{ namen = { "Kranmast", "Kranausleger" }, matt = 0.45 }, -- die Farbe der Mannschaft bleibt zu erkennen
		{ namen = { "Lichthof", "Mauerlicht" }, von = c(255, 194, 58), fort = true },
		{ namen = { "Leuchtlinie", "Dachlicht" }, stoff = M.Neon, zu = M.Metal, farbe = c(98, 76, 58) },
		{ namen = { "Fassade" }, stoff = M.SmoothPlastic, von = c(12, 12, 16), fort = true }, -- Krallenhiebe
		{ namen = { "Fassade" }, stoff = M.Metal, walze = false, von = c(195, 198, 204), fort = true }, -- ihre hellen Ränder
		{ namen = { "Detail" }, stoff = M.Leather, von = c(214, 64, 52), bis = 1.16, fort = true },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(58, 116, 206), bis = 1.16, fort = true },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(255, 206, 84), bis = 1.16, fort = true },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(255, 255, 255), bis = 1.16, fort = true },
		-- Boden
		{ namen = { "Boden" }, zu = M.Slate, farbe = c(129, 119, 106), variante = "BD_Schlacke" },
		{ namen = { "Teamstreifen" }, zu = M.Slate, matt = 0.45, variante = "BD_Schlacke" }, -- abgefahrene Farbe am Boden
		{ namen = { "Weg" }, zu = M.Concrete, farbe = c(132, 122, 108), variante = "BD_BetonFleck" },
		{ namen = { "Mittelfeld" }, zu = M.Concrete, farbe = c(126, 116, 102), variante = "BD_BetonFleck" },
		{ namen = { "Haussockel" }, zu = M.Concrete, farbe = c(110, 104, 94), variante = "BD_BetonFleck" },
		{ namen = { "Hallenboden" }, farbe = c(148, 140, 128), variante = "BD_Riffel" },
		{ namen = { "Wegrand" }, farbe = c(146, 122, 74) },
		{ namen = { "Mittelring" }, farbe = c(144, 124, 86) },
		{ namen = { "Streifen" }, stoff = M.Neon, zu = M.SmoothPlastic, farbe = c(140, 112, 64) },
		{ namen = { "Oelfleck" }, farbe = c(84, 74, 64), rest = 0.3, spiegel = 0.12 },
		{ namen = { "Kanaldeckel" }, farbe = c(98, 88, 78) },
		{ namen = { "Gelaende" }, farbe = c(46, 40, 36) },
		{ namen = { "Laeufer" }, farbe = c(156, 138, 106) },
		-- Lampen bleiben warm, Leuchtlinien werden Blech
		-- Mauer, Hallen, Presswerk
		{ namen = { "Mauer" }, zu = M.Metal, farbe = c(146, 138, 126), variante = "BD_Blech" },
		{ namen = { "RaumHuelle" }, stoff = M.Metal, von = c(100, 106, 122), zu = M.Metal, farbe = c(146, 138, 126), variante = "BD_Blech" },
		{ namen = { "RaumHuelle" }, stoff = M.Metal, von = c(94, 122, 126), zu = M.Metal, farbe = c(130, 134, 124), rest = 0.3, variante = "BD_Blech" },
		{ namen = { "RaumHuelle" }, stoff = M.Metal, von = c(122, 136, 157), zu = M.Metal, farbe = c(156, 146, 130), rest = 0.3, variante = "BD_Blech" },
		{ namen = { "RaumHuelle" }, stoff = M.Metal, von = c(232, 184, 62), farbe = c(140, 112, 66) },
		{ namen = { "Mauerkrone", "Pfeiler" }, zu = M.CorrodedMetal, farbe = c(98, 82, 70), rest = 0.2, variante = "BD_Rostlauf" },
		{ namen = { "Wand" }, stoff = M.Metal, walze = true, zu = M.CorrodedMetal, farbe = c(160, 150, 136), rest = 0.3, variante = "BD_Rostlauf" }, -- Tanks
		{ namen = { "Wand" }, stoff = M.Metal, von = c(96, 101, 115), zu = M.CorrodedMetal, farbe = c(128, 120, 110), rest = 0.3, variante = "BD_Traeger" }, -- die hohen Türme
		{ namen = { "Wand" }, stoff = M.Metal, von = c(122, 136, 158), zu = M.Metal, farbe = c(152, 154, 142), rest = 0.3, variante = "BD_Blech" },
		{ namen = { "Wand" }, stoff = M.Metal, von = c(95, 124, 128), zu = M.CorrodedMetal, farbe = c(136, 138, 126), rest = 0.3, variante = "BD_BlechAlt" },
		{ namen = { "Wand" }, stoff = M.Metal, von = c(156, 127, 101), zu = M.CorrodedMetal, farbe = c(158, 134, 112), rest = 0.3, variante = "BD_BlechAlt" },
		{ namen = { "Wand" }, stoff = M.Metal, zu = M.CorrodedMetal, farben = { c(166, 148, 132), c(164, 154, 134), c(150, 152, 138) }, streuung = 0.08, variante = "BD_BlechAlt" },
		{ namen = { "Wand" }, stoff = M.Concrete, farbe = c(112, 106, 96), variante = "BD_BetonFleck" },
		{ namen = { "Platte" }, stoff = M.Metal, zu = M.CorrodedMetal, farben = { c(166, 154, 138), c(160, 156, 144) }, streuung = 0.1, variante = "BD_BlechAlt" }, -- helles Blech: davor sieht man dunkle Roboter (BD_Rostlauf ist zu dunkel, um es aufzuhellen)
		{ namen = { "Flachdach" }, farbe = c(98, 90, 80), rest = 0.4 },
		{ namen = { "Sockel", "Kante", "Eckleiste", "Deckenbalken", "Siloring", "Siloleiter", "Silodach" }, stoff = M.Metal, farbe = c(118, 106, 92), rest = 0.4 },
		{ namen = { "Fensterrahmen", "Fensterbank", "Fenstersturz", "Fensterpfosten", "Tuerrahmen" }, stoff = M.Metal, farbe = c(118, 106, 94), rest = 0.3 },
		{ namen = { "Siloband", "Gurt", "Warnkante" }, farbe = c(150, 120, 64), rest = 0.3 },
		{ namen = { "Warnstreifen" }, farbe = c(134, 72, 54), rest = 0.3 },
		{ namen = { "Kabelkanal" }, fort = true },
		-- Pressen, gepresste Ballen, Fässer
		{ namen = { "Kiste" }, stoff = M.Metal, walze = true, zu = M.CorrodedMetal, farben = { c(150, 126, 110), c(130, 134, 120), c(154, 140, 114) }, streuung = 0.14, variante = "BD_Rostlauf" },
		{ namen = { "Kiste" }, stoff = M.Metal, ab = 9, zu = M.CorrodedMetal, farbe = c(134, 136, 124), variante = "BD_BlechAlt" },
		{ namen = { "Kiste" }, stoff = M.Metal, zu = M.CorrodedMetal, farbe = c(124, 110, 94), streuung = 0.1, variante = "BD_BlechAlt" },
		{ namen = { "Kiste" }, stoff = M.DiamondPlate, zu = M.CorrodedMetal, farben = { c(152, 130, 116), c(146, 134, 118), c(144, 124, 112) }, streuung = 0.12, variante = "BD_Rostlauf" },
		{ namen = { "Pressenrahmen", "Deckel" }, stoff = M.Metal, farbe = c(96, 80, 66), rest = 0.3 },
		{ namen = { "Fassring" }, farbe = c(92, 78, 64), rest = 0.4 },
		{ namen = { "Rohr" }, stoff = M.Metal, von = c(206, 118, 52), farbe = c(132, 98, 78) },
		{ namen = { "Rohr" }, stoff = M.Metal, farbe = c(130, 122, 110) },
		{ namen = { "Raum", "RaumHuelle" }, stoff = M.SmoothPlastic, matt = 0.6 },
		-- Fassade: Tore, Bullaugen, Panzerplatten – alt und stumpf; die gesprühten Bilder bleiben, wie sie sind
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(36, 40, 50), farbe = c(62, 54, 48) },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(104, 112, 128), farbe = c(120, 106, 90) },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(126, 134, 150), farbe = c(134, 118, 98) },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(66, 72, 83), farbe = c(94, 80, 68) },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(196, 202, 212), farbe = c(136, 126, 112) },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(206, 118, 52), farbe = c(146, 118, 96) },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(196, 52, 44), farbe = c(142, 104, 90) },
		-- Tribünen und Ladung
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 194, 58), zu = M.Metal, farbe = c(98, 76, 58) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 90, 78), ab = 3, zu = M.Metal, farbe = c(132, 62, 50) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(77, 141, 255), ab = 3, zu = M.Metal, farbe = c(62, 84, 122) },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(255, 90, 78), farbe = c(138, 66, 54) },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(77, 141, 255), farbe = c(68, 90, 128) },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(166, 59, 51), farbe = c(122, 62, 52) },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(50, 92, 166), farbe = c(64, 82, 112) },
		{ namen = { "Detail" }, stoff = M.Leather, matt = 0.6 },
		{ namen = { "Detail" }, stoff = M.Metal, von = c(150, 158, 170), farbe = c(134, 124, 110), rest = 0.4 },
		{ namen = { "Detail" }, stoff = M.Metal, ab = 9, farbe = c(96, 86, 76), rest = 0.6 },
		{ namen = { "Detail" }, stoff = M.Metal, matt = 0.55 },
		{ namen = { "Detail" }, stoff = M.WoodPlanks, farbe = c(134, 110, 84), streuung = 0.14 },
		{ namen = { "Detail" }, stoff = M.Wood, farbe = c(110, 90, 68), rest = 0.4 },
		{ namen = { "Detail" }, stoff = M.SmoothPlastic, matt = 0.55 },
		{ namen = { "Leib", "Kopf", "ArmL", "ArmR", "Tuch" }, matt = 0.6 },
		{ namen = { "Teamfahne" }, von = c(255, 90, 78), farbe = c(146, 60, 48), rest = 0.3 },
		{ namen = { "Teamfahne" }, farbe = c(58, 84, 130), rest = 0.3 },
		-- draußen
		{ namen = { "Kranbruecke", "Kranbein" }, zu = M.CorrodedMetal, farbe = c(150, 122, 84), rest = 0.3, variante = "BD_Traeger" },
		{ namen = { "Kranstreifen" }, zu = M.Metal, farbe = c(72, 64, 56) },
		{ namen = { "Kranlast" }, zu = M.CorrodedMetal, farbe = c(150, 118, 94), variante = "BD_Rostlauf" },
		{ namen = { "Schrott" }, matt = 0.35 },
		{ namen = { "Gasometer", "Gasometerdach", "Gasometerring", "Gasometerpfeiler", "Kugeltank", "Tankring", "Tankbein" }, matt = 0.7 },
		{ namen = { "Hochhaus", "Turmschraege", "Dachaufbau", "Kuehlturm" }, matt = 0.7 },
		{ namen = { "Rohrbruecke" }, farbe = c(134, 92, 66) },
	},
	kran = true,
	nurHoch = { "BD_Traeger", "BD_Riffel" }, -- „Mittel“: 5 Stoffe
	schatten = { Flachdach = true },
	schritt = { [M.Slate] = { 1, 1.05 } }, -- vorher Riffelblech: gleich laut, aber nicht mehr blechern
	lampenAus = { Pfeilerlicht = true },
	licht = {
		hoch = {
			["Lighting.ExposureCompensation"] = 0.35,
			["Lighting.Ambient"] = c(126, 120, 115),
			["Lighting.OutdoorAmbient"] = c(149, 142, 134),
			["Lighting.EnvironmentDiffuseScale"] = 0.45,
			["Lighting.ColorShift_Top"] = c(36, 25, 12),
			["Lighting.ShadowSoftness"] = 0.12,
			["Atmosphere.Density"] = 0.36,
			["Atmosphere.Haze"] = 1.8,
			["Atmosphere.StartDistance"] = 55,
			["Atmosphere.Color"] = c(122, 88, 58),
			["Atmosphere.Decay"] = c(84, 56, 38),
			["ColorCorrectionEffect.TintColor"] = c(255, 246, 232),
			["ColorCorrectionEffect.Contrast"] = 0.19,
			["ColorCorrectionEffect.Saturation"] = -0.15,
			["BloomEffect.Intensity"] = 0.6,
		},
		flach = {
			["Lighting.Ambient"] = c(161, 153, 143),
			["Lighting.OutdoorAmbient"] = c(161, 153, 143),
			["Atmosphere.Density"] = 0.32,
			["Atmosphere.Haze"] = 1.4,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(112, 82, 56),
			["Atmosphere.Decay"] = c(76, 52, 36),
			["ColorCorrectionEffect.TintColor"] = c(255, 246, 234),
			["ColorCorrectionEffect.Contrast"] = 0.16,
			["ColorCorrectionEffect.Saturation"] = -0.08,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	strahler = {
		{ ort = V(-30, 10.35, -63.04), ziel = V(-32, 0, -50), weit = 44, hell = 3.6, winkel = 100, farbe = c(255, 172, 84) },
		{ ort = V(30, 10.35, -63.04), ziel = V(32, 0, -50), weit = 44, hell = 3.6, winkel = 100, farbe = c(255, 172, 84) },
		{ ort = V(-30, 10.35, 63.04), ziel = V(-32, 0, 50), weit = 44, hell = 3.6, winkel = 100, farbe = c(255, 172, 84) },
		{ ort = V(30, 10.35, 63.04), ziel = V(32, 0, 50), weit = 44, hell = 3.6, winkel = 100, farbe = c(255, 172, 84) },
	},
	baender = {
		{ von = V(-30, 10.3, -62.7), nach = V(-31.6, 0.6, -52.5), breit0 = 1, breit1 = 11, durch = 0.86, farbe = c(255, 178, 96), art = "lampe" },
		{ von = V(30, 10.3, -62.7), nach = V(31.6, 0.6, -52.5), breit0 = 1, breit1 = 11, durch = 0.86, farbe = c(255, 178, 96), art = "lampe" },
		{ von = V(-30, 10.3, 62.7), nach = V(-31.6, 0.6, 52.5), breit0 = 1, breit1 = 11, durch = 0.86, farbe = c(255, 178, 96), art = "lampe" },
		{ von = V(30, 10.3, 62.7), nach = V(31.6, 0.6, 52.5), breit0 = 1, breit1 = 11, durch = 0.86, farbe = c(255, 178, 96), art = "lampe" },
	},
	rand = { 0, 0, 0.24 },
	anbau = { teile = { 0, 70, 560 }, schatten = 24, netze = 110 },
	fenster = { rahmen = c(104, 90, 76), bank = c(112, 98, 82), stoff = { c(110, 76, 54), c(96, 92, 74), c(128, 104, 68) } },
	mauerwerk = { stil = "rostPlatz", teile = { 0, 640, 2850 }, stoffe = { tafel = "BD_BlechAlt", rost = "BD_Rostlauf", tuer = "BD_BlechAlt" } },
}

return B
