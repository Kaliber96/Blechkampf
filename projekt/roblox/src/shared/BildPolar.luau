--!strict
-- BildPolar: neues Aussehen der Karte Polarstation. Gesammelt in Kartenbild.luau, die Felder erklärt Bildart.luau.
local Bildart = require(script.Parent.Bildart)

local c = Color3.fromRGB
local M = Enum.Material
local V = Vector3.new

local B = {} :: { [string]: Bildart.Bild }

-- Polarstation: tiefe Wintersonne quer zum Feld, kalter Schatten hinter der langen Mauer, wenige warme Lampen. Matter Stahl statt blauem Eis,
-- Pulverschnee statt Gletscher, geräumte Wege; Farbe tragen nur Holz, Rost und die roten Fahnen.
B.Polarstation = {
	anstrich = {
		-- weg damit: gemalte Fugen, Wappenkram, Risse und Wimpel. Die Stoffe zeigen Fugen und Schmutz jetzt selbst
		{ namen = { "Eisriss", "Streifen", "Pfuetze", "Schneefleck", "Eingefrorenes" }, fort = true },
		{ namen = { "Lichthof" }, von = c(63, 149, 224), fort = true },
		{ namen = { "Fassade" }, von = c(92, 156, 206), fort = true }, -- Fugen
		{ namen = { "Fassade" }, stoff = M.SmoothPlastic, von = c(12, 12, 18), fort = true }, -- Krallenhiebe
		{ namen = { "Fassade" }, von = c(196, 52, 44), bis = 1, fort = true }, -- gekreuzte Äxte
		{ namen = { "Fassade" }, von = c(196, 210, 226), bis = 1.4, fort = true },
		{ namen = { "Fassade" }, von = c(86, 58, 40), ab = 4, fort = true },
		{ namen = { "Fassade" }, stoff = M.Ice, bis = 1.2, fort = true }, -- winzige Zapfen
		{ namen = { "Detail" }, stoff = M.Leather, von = c(214, 64, 52), bis = 1.16, fort = true }, -- Wimpel
		{ namen = { "Detail" }, stoff = M.Leather, von = c(58, 116, 206), bis = 1.16, fort = true },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(255, 255, 255), bis = 1.16, fort = true },
		{ namen = { "Detail" }, stoff = M.Ice, von = c(182, 226, 249), bis = 2.2, ueber = 4, fort = true }, -- Zapfen am Seil; die Eiszacken am Fuß der Mauer bleiben, auf sie sind die Trefferhüllen gerechnet
		-- Boden
		{ namen = { "Boden" }, zu = M.Snow, farbe = c(212, 220, 230), variante = "BD_Schneekorn" },
		{ namen = { "Gelaende" }, zu = M.Snow, farbe = c(178, 192, 210) },
		{ namen = { "Weg" }, zu = M.Concrete, farbe = c(150, 155, 161), variante = "BD_BetonFleck" }, -- geräumt und festgetreten
		{ namen = { "Mittelfeld" }, zu = M.Concrete, farbe = c(154, 158, 164), variante = "BD_BetonFleck" },
		{ namen = { "Haussockel" }, zu = M.Concrete, farbe = c(112, 114, 116), variante = "BD_BetonFleck" },
		{ namen = { "Hallenboden" }, farbe = c(112, 96, 80), variante = "BD_Diele" },
		-- Leuchtlinien werden zu Blechleisten; nur die Teamfarben leuchten weiter
		{ namen = { "Mauerlicht" }, von = c(63, 149, 224), zu = M.Metal, farbe = c(98, 62, 48) },
		{ namen = { "Fenster" }, stoff = M.Neon, farbe = c(255, 190, 112) }, -- warmes Lampenlicht statt Zitronengelb
		{ namen = { "Turmlicht" }, farbe = c(214, 64, 52) },
		{ namen = { "Laternenlicht" }, farbe = c(255, 206, 140) },
		-- Mauern, Türme, Bögen: verwittertes lackiertes Blech
		{ namen = { "Mauer", "RaumHuelle" }, stoff = M.Ice, zu = M.Metal, farbe = c(150, 146, 134), variante = "BD_Blech" }, -- cremefarbener, vergilbter Lack; dunkel genug, dass auch in der Sonne ein weißer Roboter davor auffällt
		{ namen = { "Mauerkrone", "Pfeiler" }, stoff = M.Ice, zu = M.Metal, farbe = c(104, 110, 118), rest = 0.2, variante = "BD_Blech" },
		{ namen = { "Kante" }, stoff = M.Ice, zu = M.Metal, farbe = c(104, 110, 118), rest = 0.2 },
		{ namen = { "Eiszapfen", "Riesenzapfen" }, farbe = c(196, 214, 230), zapfen = true },
		{ namen = { "Wand" }, stoff = M.Ice, walze = true, zu = M.Metal, farbe = c(150, 154, 156), rest = 0.3, variante = "BD_Rostblech" },
		{ namen = { "Wand" }, stoff = M.Ice, zu = M.Metal, farbe = c(150, 147, 136), rest = 0.25, variante = "BD_Blech" },
		{ namen = { "Kiste" }, stoff = M.Snow, farbe = c(206, 215, 228), rest = 0.5, streuung = 0.08, variante = "BD_Schneekorn" },
		{ namen = { "Wand" }, stoff = M.Snow, farbe = c(206, 215, 228), variante = "BD_Schneekorn" },
		{ namen = { "Eisband" }, zu = M.Metal, farbe = c(116, 62, 46) },
		{ namen = { "Eisbogen" }, zu = M.Metal, farbe = c(118, 124, 130), variante = "BD_Blech" },
		{ namen = { "Eispfeiler" }, zu = M.Metal, farbe = c(112, 120, 130), variante = "BD_Blech" },
		{ namen = { "Eisplatte" }, zu = M.Metal, farbe = c(128, 134, 140), variante = "BD_Blech" },
		-- Fässer, Container; kleine Eisblöcke bleiben Eis
		{ namen = { "Kiste" }, stoff = M.Ice, walze = true, zu = M.Metal, farben = { c(134, 78, 60), c(118, 130, 140) }, streuung = 0.18, variante = "BD_Rostblech" },
		{ namen = { "Kiste" }, stoff = M.Ice, ab = 7, zu = M.Metal, farben = { c(128, 76, 60), c(108, 124, 134) }, streuung = 0.18, variante = "BD_Rostblech" },
		{ namen = { "Kiste" }, stoff = M.Ice, ab = 6, zu = M.Metal, farbe = c(108, 122, 126), variante = "BD_Rostblech" },
		{ namen = { "Kiste" }, stoff = M.Ice, ab = 3, zu = M.WoodPlanks, farbe = c(150, 124, 98), streuung = 0.12, variante = "BD_Kistenholz" }, -- Holzkisten mit Schneehaube
		{ namen = { "Kiste", "Eisscholle", "Eissplitter" }, stoff = M.Ice, farbe = c(196, 206, 218), rest = 0.4, streuung = 0.14 },
		-- Tribünen: gedämpft, die Farben der Mannschaften bleiben zu erkennen; Leuchtrahmen werden Blech
		{ namen = { "Detail" }, stoff = M.Neon, von = c(63, 149, 224), zu = M.Metal, farbe = c(92, 104, 120) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 90, 78), ab = 3, zu = M.Metal, farbe = c(116, 58, 50) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(77, 141, 255), ab = 3, zu = M.Metal, farbe = c(56, 78, 118) },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(255, 90, 78), farbe = c(112, 58, 50) },
		{ namen = { "Detail" }, stoff = M.Leather, von = c(77, 141, 255), farbe = c(58, 76, 112) },
		{ namen = { "Detail" }, stoff = M.Ice, ab = 8, zu = M.Metal, farbe = c(112, 120, 126), variante = "BD_Blech" }, -- Körper der Tribünen
		{ namen = { "Leib", "Kopf", "ArmL", "ArmR", "Tuch" }, matt = 0.65 }, -- Zuschauer
		{ namen = { "Detail" }, stoff = M.SmoothPlastic, von = c(60, 140, 220), farbe = c(86, 94, 104) }, -- Ski und Schlitten an der Mauer
		{ namen = { "Detail" }, stoff = M.Wood, von = c(214, 64, 52), farbe = c(134, 66, 54) },
		{ namen = { "Detail" }, stoff = M.Carpet, farbe = c(56, 54, 52) }, -- ohne Wimpel: Kabel
		{ namen = { "Detail" }, stoff = M.WoodPlanks, farbe = c(108, 90, 72) },
		{ namen = { "Teamfahne" }, von = c(255, 90, 78), farbe = c(122, 48, 42), rest = 0.3 }, -- ausgeblichenes Tuch; die Mannschaft bleibt zu erkennen
		{ namen = { "Teamfahne" }, farbe = c(46, 70, 116), rest = 0.3 },
		{ namen = { "Berg" }, matt = 0.5 },
		{ namen = { "Detail" }, stoff = M.Wood, ab = 1, farbe = c(116, 88, 64), rest = 0.5, variante = "BD_Balken" }, -- kleine Holzkisten und Schlitten
		{ namen = { "Laeufer" }, farbe = c(92, 80, 66) },
		{ namen = { "Fassade" }, stoff = M.Leather, matt = 0.4 },
		{ namen = { "Fassade" }, von = c(176, 220, 246), zu = M.SmoothPlastic, farbe = c(54, 66, 82), spiegel = 0.12 }, -- blinde Fenster: dunkles kaltes Glas
		-- Holz: graubraun verwitterte Bretter, Rahmen und Pfosten aus rohem Balken
		{ namen = { "Wand", "RaumHuelle" }, stoff = M.WoodPlanks, ab = 4, farbe = c(126, 103, 85), rest = 0.25, variante = "BD_Bretter" },
		{ namen = { "Eckleiste", "Fensterrahmen", "Fensterpfosten", "Fensterbank", "Fenstersturz", "Tuerrahmen", "Deckenbalken" }, zu = M.Wood, farbe = c(150, 148, 144), variante = "BD_Balken" },
		{ namen = { "RaumHuelle" }, stoff = M.Wood, farbe = c(150, 148, 144), variante = "BD_Balken" },
		{ namen = { "Dachkante" }, farbe = c(98, 80, 66), variante = "BD_Balken" },
		-- Schnee
		{ namen = { "Schneeverwehung", "Schneehaufen" }, farbe = c(204, 214, 228), rest = 0.5 }, -- fertige Formen (Form.luau): Ein Stoff wäre darauf nicht zu sehen
		{ namen = { "Mittelring", "Wegrand", "Schneefuss", "Schneewehe", "Schwelle" }, zu = M.Snow, farbe = c(214, 221, 231), variante = "BD_Schneekorn" },
		{ namen = { "Dach", "First", "Schneekante", "Schneehaube", "Schneekrone", "Bogenschnee" }, farbe = c(206, 215, 228), rest = 0.5, variante = "BD_Schneekorn" },
		{ stoff = M.Snow, farbe = c(206, 215, 228), rest = 0.5 },
		{ stoff = M.Ice, farbe = c(158, 184, 206), rest = 0.5 },
	},
	nurHoch = { "BD_Balken", "BD_Diele", "BD_Kistenholz" }, -- „Mittel“: 5 Stoffe = 15 Bilder statt 24
	schatten = { Dach = true, Eisbogen = true },
	-- Vorher lief man auf Gletschereis (kein eigener Klang) und Eiskisten: dumpfer oder heller darf es klingen, aber nicht leiser – daran hört man Gegner
	schritt = { [M.Snow] = { 0.76, 1 }, [M.Metal] = { 1.2, 1 }, [M.CorrodedMetal] = { 1.2, 1 } },
	lampenAus = { Pfeilerlicht = true, Turmlicht = true }, -- am Tag wirkungslos; dafür kommen vier gezielte Strahler
	treiben = { Rate = 36, LightInfluence = 1, LightEmission = 0 },
	-- von der langen Mauer bei −Z her, 24 Grad hoch: So liegt vor beiden Lagern gleich viel Sonne, und sie scheint durch die Hallentüren.
	-- Welche Breite nach −Z zeigt, sieht Kartenlicht.luau selbst nach; die vier hier sind die möglichen
	sonne = { richtung = Vector3.new(0.127, 0.407, -0.905), uhr = 10.84, breiten = { -41.3, 88.3, 41.3, -88.3 } },
	licht = {
		-- Gemessen an der Kante der Gegner: Draußen muss der Schatten hell sein (heller Grund hinter dunklen Robotern). Das Raumlicht (Ambient) ändert an der
		-- Kante fast nichts (84 bis 140 gemessen); bei 84 waren 30 % des Hallenbilds schwarz, jetzt 15 %
		hoch = {
			["Lighting.Brightness"] = 3.3,
			["Lighting.ShadowSoftness"] = 0.05,
			["Lighting.Ambient"] = c(125, 128, 134),
			["Lighting.OutdoorAmbient"] = c(218, 226, 243),
			["Lighting.EnvironmentDiffuseScale"] = 0.55,
			["Lighting.ColorShift_Top"] = c(31, 26, 20),
			["Lighting.ExposureCompensation"] = 0,
			["Atmosphere.Density"] = 0.3,
			["Atmosphere.Haze"] = 1.4,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(156, 170, 190),
			["Atmosphere.Glare"] = 0.3,
			["ColorCorrectionEffect.Contrast"] = 0.28, -- hebt jede Kante, auch die der Gegner
			["ColorCorrectionEffect.Saturation"] = -0.06, -- die Stoffe sind selbst schon grau; mehr Farbe wegzunehmen, ließ rote und blaue Roboter verblassen
			["BloomEffect.Intensity"] = 0.55,
			["SunRaysEffect.Intensity"] = 0.1,
		},
		flach = {
			["Lighting.Ambient"] = c(120, 124, 132), -- ohne Schatten zählt nur dieser Wert: heller als bisher, weil Blech dunkler ist als Eis
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(176, 192, 212),
			["ColorCorrectionEffect.Contrast"] = 0.2,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.55,
		},
	},
	strahler = {
		-- Wandstrahler an der langen Mauer, die im eigenen Schatten steht: leuchten in die Gasse hinter den Häusern
		{ ort = V(-22, 10.35, -63.04), ziel = V(-26, 0, -53), weit = 40, hell = 12, winkel = 100, farbe = c(255, 196, 128) },
		{ ort = V(22, 10.35, -63.04), ziel = V(26, 0, -53), weit = 40, hell = 12, winkel = 100, farbe = c(255, 196, 128) },
		{ ort = V(-74.1, 9.2, 44.5), ziel = V(-81.1, 3, 44.6), weit = 16, hell = 4, winkel = 120, farbe = c(255, 196, 128), halle = true },
		{ ort = V(-74.1, 9.2, 44.5), ziel = V(-67.1, 3, 44.6), weit = 16, hell = 4, winkel = 120, farbe = c(255, 196, 128), halle = true },
		{ ort = V(74.1, 9.2, 44.5), ziel = V(67.1, 3, 44.6), weit = 16, hell = 4, winkel = 120, farbe = c(255, 196, 128), halle = true },
		{ ort = V(74.1, 9.2, 44.5), ziel = V(81.1, 3, 44.6), weit = 16, hell = 4, winkel = 120, farbe = c(255, 196, 128), halle = true },
	},
	baender = {
		-- Sonne durch die Hallentüren, schräg bis auf den Boden
		{ von = V(-74.8, 6.2, 40), nach = V(-73.0, 0.6, 52), breit0 = 4.6, breit1 = 6, durch = 0.86, farbe = c(255, 226, 186), art = "sonne" },
		{ von = V(73.4, 6.2, 40), nach = V(75.2, 0.6, 52), breit0 = 4.6, breit1 = 6, durch = 0.86, farbe = c(255, 226, 186), art = "sonne" },
		-- Kegel der Wandstrahler
		{ von = V(-22, 10.3, -62.7), nach = V(-25, 1, -54.5), breit0 = 1, breit1 = 9, durch = 0.88, farbe = c(255, 196, 128), art = "lampe" },
		{ von = V(22, 10.3, -62.7), nach = V(25, 1, -54.5), breit0 = 1, breit1 = 9, durch = 0.88, farbe = c(255, 196, 128), art = "lampe" },
	},
	staub = {
		{ ort = V(-74.1, 3.4, 44.5), groesse = V(5, 5, 8), rate = 6 },
		{ ort = V(74.1, 3.4, 44.5), groesse = V(5, 5, 8), rate = 6 },
	},
	rand = { 0, 0, 0.25 }, -- nur in den Ecken; am Handy keine: Eine durchsichtige Fläche über dem ganzen Bild kostet dort am meisten
	tal = { 278, 16, 15 },
	anbau = { schneefarbe = c(196, 204, 216), teile = { 0, 45, 340 }, schatten = 16, netze = 230,
		platten = {
			{ x0 = -104, x1 = 104, z0 = -60.6, z1 = -53.4, lang = 7, breit = 3.6, farbe = c(236, 238, 240), stoff = "BD_BetonFleck" },
		} },
	fenster = { rahmen = c(120, 116, 108), bank = c(196, 204, 214), stoff = { c(96, 56, 46), c(58, 68, 62), c(112, 86, 60) } },
	mauerwerk = { stil = "polar", teile = { 0, 560, 1900 }, stoffe = { sockel = "BD_Blech", schiene = "BD_Blech", tuer = "BD_Blech", holz = "BD_Balken" } },
}

return B
