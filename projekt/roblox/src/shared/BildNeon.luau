--!strict
-- BildNeon: neues Aussehen der Karten Neon-Distrikt und Neonkreuzung. Gesammelt in Kartenbild.luau, die Felder erklärt Bildart.luau.
-- Beide: nasse, schmutzige Großstadtnacht. Statt Leuchtkanten an jedem Block tragen wenige rote Reklamen die Farbe, alles andere ist Stein, Rost und altes Blech.
local Bildart = require(script.Parent.Bildart)

local c = Color3.fromRGB
local M = Enum.Material
local V = Vector3.new

local B = {} :: { [string]: Bildart.Bild }

local ROT = c(255, 64, 58)
local CYAN = c(61, 252, 255)

-- ---------- Neon-Distrikt: altes Ziegelviertel im Dunst, Natriumlampen, rote Reklamen ----------
-- Reklame an der Mauer: Strahler unter der Oberkante, der ihren Schein auf Wand und nassen Boden wirft
local function schein(x: number, z: number, weg: Vector3): Bildart.Strahler
	return { ort = V(x, 9.9, z), ziel = V(x, 0, z) + weg * 9, weit = 26, hell = 3.2, winkel = 110, farbe = ROT }
end
local function lampe(ort: Vector3, weg: Vector3, hoch: number, halle: boolean?): Bildart.Strahler
	return { ort = ort, ziel = V(ort.X, 0, ort.Z) + weg * hoch * 0.7, weit = 36, hell = 7, winkel = 118, farbe = c(255, 178, 96), halle = halle }
end
local HINAUS = { nord = V(0, 0, 1), sued = V(0, 0, -1), west = V(1, 0, 0), ost = V(-1, 0, 0) }

B["Neon-Distrikt"] = {
	anstrich = {
		-- Boden
		{ namen = { "Boden" }, zu = M.Asphalt, farbe = c(70, 76, 74), spiegel = 0.12, variante = "BD_Asphalt" },
		{ namen = { "Weg", "Mittelfeld", "Mittelring" }, zu = M.Concrete, farbe = c(82, 91, 89), spiegel = 0.06, variante = "BD_BetonFleck" },
		{ namen = { "Teamstreifen" }, zu = M.Asphalt, matt = 0.35, variante = "BD_Asphalt" }, -- abgefahrene Farbe auf dem Asphalt
		{ namen = { "Haussockel", "Schwelle" }, zu = M.Concrete, farbe = c(78, 78, 78), variante = "BD_BetonFleck" },
		{ namen = { "Gelaende" }, farbe = c(38, 39, 44) },
		{ namen = { "Hallenboden" }, zu = M.Concrete, farbe = c(110, 112, 110), variante = "BD_BetonFleck" },
		{ namen = { "Laeufer" }, farbe = c(106, 134, 132) },
		{ namen = { "Pfuetze" }, zu = M.SmoothPlastic, farbe = c(66, 66, 68), spiegel = 0.22 },
		{ namen = { "Fuge", "Bodenlinie", "Lichthof" }, fort = true },
		{ namen = { "Wegrand" }, zu = M.Concrete, farbe = c(98, 98, 96) }, -- Bordstein
		{ namen = { "Streifen" }, zu = M.SmoothPlastic, farbe = c(126, 120, 98) }, -- abgefahrene Markierung
		{ namen = { "RaumHuelle" }, stoff = M.Carpet, matt = 0.6 },
		{ namen = { "RaumHuelle" }, stoff = M.Metal, von = c(94, 56, 107), ab = 17, ueber = 8.4, zu = M.Concrete, farbe = c(112, 109, 104), variante = "BD_BetonFleck" }, -- Decke der offenen Halle: Beton statt Ziegel
		{ namen = { "Automatenscheibe", "Laufschrift" }, matt = 0.75 }, -- trübes, zerkratztes Glas statt leuchtendem Blau und Pink
		{ namen = { "Muellsack" }, farbe = c(50, 48, 46) },
		{ namen = { "Bodenplatte" }, farbe = c(122, 120, 116), variante = "BD_Riffel" },
		-- Leuchtkanten: werden Blechleisten oder fallen weg. Nur die Teamfarben leuchten weiter
		{ namen = { "Mauerlicht" }, von = CYAN, zu = M.Metal, farbe = c(66, 62, 58) },
		{ namen = { "Leuchtlinie", "Mauerlinie", "Neonsims", "Leuchtkante" }, fort = true },
		{ namen = { "Dachlicht" }, zu = M.Metal, farbe = c(62, 58, 56) },
		{ namen = { "Leuchtring" }, zu = M.Metal, farbe = c(94, 70, 54) },
		{ namen = { "Aussichtsring", "Bahnpfeiler" }, farbe = c(92, 76, 66), rest = 0.3 }, -- waren lila
		{ namen = { "Bahnwagen" }, matt = 0.7 },
		{ namen = { "Neonkante" }, zu = M.Metal, farbe = c(44, 44, 50) },
		{ namen = { "Kante" }, stoff = M.Neon, zu = M.Metal, farbe = c(64, 60, 58) },
		{ namen = { "Kante" }, farbe = c(62, 60, 60) },
		{ namen = { "Tuerlampe", "Hallenlampe" }, farbe = c(255, 206, 146) },
		{ namen = { "Turmlicht" }, farbe = c(255, 96, 70) },
		{ namen = { "Fenster" }, stoff = M.Neon, farbe = c(255, 186, 104) },
		{ namen = { "Fenster" }, zu = M.SmoothPlastic, farbe = c(30, 34, 40), spiegel = 0.2 },
		{ namen = { "Tuer" }, zu = M.Metal, farbe = c(136, 112, 98), variante = "BD_Rostlauf" },
		-- Mauern und Häuser
		{ namen = { "Mauer" }, zu = M.Concrete, farbe = c(132, 129, 124), variante = "BD_BetonFleck" },
		{ namen = { "Mauerkrone", "Pfeiler" }, zu = M.Concrete, farbe = c(92, 90, 88), variante = "BD_BetonFleck" },
		{ namen = { "Wand" }, stoff = M.Metal, ab = 22, ueber = 8.4, zu = M.Concrete, farbe = c(124, 121, 115), variante = "BD_BetonFleck" }, -- Dach und Decke der zwei offenen Hallen: Beton statt Ziegel
		{ namen = { "Wand" }, stoff = M.Metal, walze = true, zu = M.CorrodedMetal, farben = { c(148, 134, 122), c(136, 142, 137) }, variante = "BD_Rostlauf" },
		{ namen = { "Wand" }, stoff = M.Metal, von = c(142, 67, 172), zu = M.Concrete, farbe = c(122, 143, 138), streuung = 0.1, variante = "BD_PutzBlatt" },
		{ namen = { "Wand", "RaumHuelle" }, stoff = M.Metal, von = c(59, 66, 120), zu = M.Concrete, farbe = c(124, 130, 124), streuung = 0.1, variante = "BD_PutzBlatt" },
		{ namen = { "Wand" }, stoff = M.Metal, zu = M.Brick, farben = { c(130, 117, 106), c(126, 120, 112) }, streuung = 0.12, variante = "BD_Backstein" },
		{ namen = { "RaumHuelle" }, stoff = M.Metal, von = c(168, 138, 240), zu = M.Metal, farbe = c(86, 80, 74) },
		{ namen = { "RaumHuelle" }, stoff = M.Metal, zu = M.Brick, farbe = c(128, 116, 106), streuung = 0.1, variante = "BD_Backstein" },
		{ namen = { "RaumHuelle" }, zu = M.Concrete, farbe = c(124, 118, 106), variante = "BD_PutzBlatt" },
		{ namen = { "Eckleiste", "Dachkante" }, zu = M.Concrete, farbe = c(92, 88, 84) },
		{ namen = { "Fensterrahmen", "Tuerrahmen", "Deckenbalken" }, zu = M.Metal, farbe = c(70, 66, 62) },
		{ namen = { "Flachdach" }, zu = M.Concrete, farbe = c(66, 66, 68), variante = "BD_BetonFleck" },
		{ namen = { "Sockel" }, zu = M.Concrete, farbe = c(84, 84, 82), variante = "BD_BetonFleck" },
		-- Reklamen: Die roten bleiben, die übrigen Kästen sind tot – vor ihnen hängt ein rostiger Laden
		{ namen = { "Werbetafel" }, von = c(104, 26, 36), ab = 12, zu = M.Neon, farbe = c(156, 30, 40) },
		{ namen = { "Werbetafel" }, von = c(116, 32, 54), ab = 4.2, zu = M.Neon, farbe = c(156, 30, 40) },
		{ namen = { "Werbetafel", "Tafelschrift", "Dachschrift" }, fort = true },
		{ namen = { "Dachbild" }, zu = M.SmoothPlastic, farbe = c(74, 28, 32) },
		{ namen = { "Tafelrahmen" }, zu = M.CorrodedMetal, farben = { c(128, 140, 132), c(136, 136, 140), c(150, 120, 100) }, streuung = 0.14, variante = "BD_Rostlauf" },
		{ namen = { "Dachtafel", "Dachschild" }, zu = M.CorrodedMetal, farbe = c(124, 112, 102), variante = "BD_Rostlauf" },
		-- Kisten und Kleinkram
		{ namen = { "Kiste" }, stoff = M.Metal, von = c(131, 55, 146), zu = M.WoodPlanks, farbe = c(128, 104, 80), streuung = 0.14, variante = "BD_Kistenholz" },
		{ namen = { "Kiste" }, stoff = M.Metal, zu = M.CorrodedMetal, farben = { c(126, 138, 130), c(144, 126, 110), c(130, 136, 140) }, streuung = 0.16, variante = "BD_Rostlauf" },
		{ namen = { "Deckel" }, zu = M.Metal, farbe = c(78, 74, 70) },
		-- Lauernde Fratzen aus Neonröhren (Fassade.luau): Alle hängen jetzt auf rostigen Tafeln, aber nur die roten brennen noch
		{ namen = { "Fassade" }, stoff = M.Neon, von = c(255, 48, 58), ab = 1.15, farbe = c(212, 46, 40) },
		{ namen = { "Fassade" }, stoff = M.Neon, von = c(255, 162, 166), farbe = c(216, 150, 128) },
		{ namen = { "Fassade" }, stoff = M.Neon, zu = M.SmoothPlastic, farbe = c(84, 44, 36), spiegel = 0.08 }, -- ausgefallene Röhren: rußiges braunrotes Glas
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(16, 13, 30), zu = M.CorrodedMetal, farbe = c(134, 140, 132), variante = "BD_Rostlauf" }, -- die schwarzen Tafeln der Fratzen: rostiges Blech
		{ namen = { "Fassade" }, stoff = M.Metal, matt = 0.75 },
		{ namen = { "Fassade" }, stoff = M.SmoothPlastic, matt = 0.7 },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(77, 141, 255), matt = 0.15 },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 90, 78), matt = 0.15 },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(72, 216, 252), zu = M.SmoothPlastic, farbe = c(30, 31, 34) }, -- Neonrohre über den Gassen werden Kabel
		{ namen = { "Detail" }, stoff = M.Neon, von = c(252, 60, 228), zu = M.SmoothPlastic, farbe = c(34, 32, 32) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(80, 220, 255), zu = M.Metal, farbe = c(64, 60, 56) }, -- Krallenschilder an den Seilen: nur eine Farbe leuchtet noch
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 70, 230), zu = M.Neon, farbe = c(168, 44, 38) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(150, 234, 255), zu = M.Metal, farbe = c(64, 60, 56) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 144, 240), zu = M.Neon, farbe = c(168, 44, 38) },
		{ namen = { "Detail" }, stoff = M.Neon, von = CYAN, zu = M.Metal, farbe = c(48, 48, 50) }, -- Rahmen der großen Anzeige
		{ namen = { "Detail", "Raum" }, stoff = M.Neon, matt = 0.55 },
		-- Schaustücke auf den Automaten, die große Lichtgestalt über der Mitte, Lichter am Fernsehturm
		{ namen = { "Hologramm" }, farben = { c(176, 104, 48), c(46, 44, 42), c(46, 44, 42) } },
		{ namen = { "Hologrammring" }, farbe = c(168, 104, 44) },
		{ namen = { "Hologrammkern", "Hologrammband" }, farbe = c(70, 52, 38) },
		{ namen = { "Turmlinie", "Ringlicht", "Bahnlicht", "Licht" }, stoff = M.Neon, farbe = c(150, 60, 40) },
		{ namen = { "Reklameschrift" }, farbe = c(170, 74, 46) },
		{ namen = { "Detail" }, stoff = M.Metal, matt = 0.8 },
		{ namen = { "Detail" }, stoff = M.SmoothPlastic, matt = 0.55 },
		{ namen = { "Leib", "Kopf", "ArmL", "ArmR", "Tuch" }, matt = 0.6 },
		-- Stadt hinter der Mauer
		{ namen = { "Hochhaus", "Turmschraege", "Dachaufbau", "Wolkenkratzer", "Nadelturm", "Hochbahn" }, stoff = M.Metal, zu = M.Concrete, farbe = c(56, 58, 66), rest = 0.3 },
		-- Ferne (client/Ferne.luau): keine Planeten über der Stadt, die Lufttaxis bleiben weg, unten rollt der Verkehr
		{ namen = { "Planet", "Planetband", "Planetring" }, fort = true },
		{ namen = { "Lichterkette" }, ueber = 12, fort = true },
		{ namen = { "Stadtblock" }, zu = M.Concrete, farbe = c(44, 44, 50), rest = 0.4 },
		{ namen = { "Stadtboden", "Strasse" }, farbe = c(30, 30, 34) },
		{ namen = { "Strassenkante" }, zu = M.Concrete, farbe = c(56, 54, 54) },
		{ namen = { "Turmfenster" }, farben = { c(214, 160, 96), c(176, 132, 84), c(150, 150, 146) }, streuung = 0.3 },
	},
	nurHoch = { "BD_Kistenholz", "BD_Riffel", "BD_Pflaster" },
	schritt = { [M.Concrete] = { 1, 1.05 }, [M.Brick] = { 1, 1.05 } }, -- vorher lief man dort auf Blech: so laut wie bisher
	ferne = true,
	glut = { c(150, 116, 86), c(58, 54, 62) }, -- Dunst über der Stadt, von unten durch Straßenlampen gelbbraun
	lampenAus = { Turmlicht = true, Tuerlampe = true }, -- dafür kommen gezielte Strahler in Rot und Natriumgelb
	licht = {
		hoch = {
			["Lighting.Brightness"] = 5,
			["Lighting.ShadowSoftness"] = 0.2,
			["Lighting.Ambient"] = c(172, 168, 168),
			["Lighting.OutdoorAmbient"] = c(186, 182, 182),
			["Lighting.ColorShift_Top"] = c(10, 14, 22),
			["Atmosphere.Density"] = 0.36,
			["Atmosphere.Haze"] = 2,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(70, 66, 74),
			["Atmosphere.Decay"] = c(60, 48, 48),
			["Lighting.ExposureCompensation"] = 0.82,
			["ColorCorrectionEffect.TintColor"] = c(255, 244, 232),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = -0.04,
			["BloomEffect.Intensity"] = 0.7,
		},
		flach = {
			["Lighting.Ambient"] = c(170, 167, 168),
			["Atmosphere.Density"] = 0.34,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(70, 66, 74),
			["Lighting.ExposureCompensation"] = 1,
			["ColorCorrectionEffect.TintColor"] = c(255, 244, 232),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = -0.02,
			["BloomEffect.Intensity"] = 0.7,
		},
	},
	baender = {
		-- Dampf aus den Gullys, Lichtkegel unter den Lampen am Turm
		{ von = V(-87, 0.2, -30), nach = V(-86.2, 7.5, -29.6), breit0 = 1.2, breit1 = 4.2, durch = 0.86, farbe = c(176, 166, 158), art = "lampe" },
		{ von = V(87, 0.2, 30), nach = V(86.2, 7.5, 29.6), breit0 = 1.2, breit1 = 4.2, durch = 0.86, farbe = c(176, 166, 158), art = "lampe" },
		{ von = V(-30, 0.2, 53), nach = V(-29.4, 7, 53.6), breit0 = 1.2, breit1 = 4, durch = 0.87, farbe = c(176, 166, 158), art = "lampe" },
		{ von = V(30, 0.2, -53), nach = V(29.4, 7, -53.6), breit0 = 1.2, breit1 = 4, durch = 0.87, farbe = c(176, 166, 158), art = "lampe" },
		{ von = V(0, 12.3, 5.9), nach = V(0, 0.6, 12), breit0 = 1, breit1 = 9, durch = 0.9, farbe = c(255, 178, 96), art = "lampe" },
		{ von = V(0, 12.3, -5.9), nach = V(0, 0.6, -12), breit0 = 1, breit1 = 9, durch = 0.9, farbe = c(255, 178, 96), art = "lampe" },
	},
	rand = { 0, 0, 0.25 },
	strahler = {
		schein(-155.8, -97.6, HINAUS.nord), schein(14.2, -97.6, HINAUS.nord), schein(42.5, -97.6, HINAUS.nord),
		schein(-155.8, 97.6, HINAUS.sued), schein(70.8, 97.6, HINAUS.sued), schein(99.2, 97.6, HINAUS.sued),
		schein(-173.7, -15.7, HINAUS.west), schein(173.7, -15.7, HINAUS.ost),
		-- Natriumlampen: Turm in der Mitte, die langen Mauern im Feld, eine dunkle Ecke
		lampe(V(0, 12, 5.5), HINAUS.nord, 12, true), lampe(V(0, 12, -5.4), HINAUS.sued, 12, true),
		lampe(V(-77, 7, -8.6), HINAUS.west, 9, true), lampe(V(77, 7, 8.6), HINAUS.ost, 9, true),
		lampe(V(-42.5, 9.9, 97.6), HINAUS.sued, 11),
		-- Deckenlampen der zwei offenen Hallen
		{ ort = V(112, 8, -29.5), ziel = V(112, 0, -28), weit = 30, hell = 4.5, winkel = 126, farbe = c(255, 206, 152), halle = true },
		{ ort = V(-112, 8, 29.5), ziel = V(-112, 0, 28), weit = 30, hell = 4.5, winkel = 126, farbe = c(255, 206, 152), halle = true },
	},
	anbau = { teile = { 0, 170, 1310 }, schatten = 0, netze = 0 },
	fenster = { rahmen = c(74, 70, 66), bank = c(96, 94, 90), stoff = { c(94, 62, 50), c(66, 70, 72), c(108, 94, 70) } },
	mauerwerk = { stil = "neonGasse", teile = { 0, 900, 2600 }, stoffe = { pflaster = "BD_Pflaster", sockel = "BD_BetonFleck", schiene = "BD_Rostlauf", tuer = "BD_Rostlauf", rohr = "BD_Rostlauf", holz = "BD_Kistenholz" } },
}

-- ---------- Neonkreuzung: verkleidete Technikfronten, Beton, kaltes Quecksilberlicht und Bernstein ----------
local BERNSTEIN, KALT = c(255, 168, 60), c(196, 236, 218)
local function kalt(x: number, z: number, weg: Vector3): Bildart.Strahler
	return { ort = V(x, 9.9, z), ziel = V(x, 0, z) + weg * 9, weit = 30, hell = 4, winkel = 112, farbe = KALT }
end

B.Neonkreuzung = {
	anstrich = {
		-- Boden: dunkler Asphalt, die Wege helle Betonplatten mit gelbem Randstrich
		{ namen = { "Boden" }, zu = M.Asphalt, farbe = c(70, 78, 83), spiegel = 0.1, variante = "BD_Asphalt" },
		{ namen = { "Weg" }, zu = M.Concrete, farbe = c(82, 91, 94), spiegel = 0.06, variante = "BD_Beton" },
		{ namen = { "Mittelfeld", "Mittelring" }, zu = M.Concrete, farbe = c(88, 93, 94), spiegel = 0.06, variante = "BD_BetonFleck" },
		{ namen = { "Teamstreifen" }, zu = M.Asphalt, matt = 0.35, variante = "BD_Asphalt" }, -- abgefahrene Farbe auf dem Asphalt
		{ namen = { "Haussockel", "Schwelle" }, zu = M.Concrete, farbe = c(80, 82, 80), variante = "BD_BetonFleck" },
		{ namen = { "Innenwand" }, stoff = M.Metal, matt = 0.5 }, -- begehbare Häuser: verblichenes Blech; die Tafeln davor setzt Anbauneon
		{ namen = { "Gelaende" }, farbe = c(36, 40, 44) },
		{ namen = { "Hallenboden" }, zu = M.DiamondPlate, farbe = c(116, 120, 120), variante = "BD_Riffel" },
		{ namen = { "Laeufer" }, farbe = c(104, 112, 110) },
		{ namen = { "Pfuetze" }, zu = M.SmoothPlastic, farbe = c(62, 70, 73), spiegel = 0.22 },
		{ namen = { "Bodenlinie", "Lichthof", "Fuge" }, fort = true }, -- eine Straße hat keine Fugen im Raster: Anbauneon legt Asphaltbahnen
		{ namen = { "Streifen" }, ab = 220, zu = M.SmoothPlastic, farbe = c(134, 134, 124) }, -- weiße Mittellinie, abgefahren
		{ namen = { "Wegrand", "Streifen" }, zu = M.SmoothPlastic, farbe = c(146, 116, 48) }, -- gelber Randstrich
		{ namen = { "RaumHuelle" }, stoff = M.Carpet, matt = 0.6 },
		{ namen = { "Automatenscheibe", "Laufschrift" }, matt = 0.75 }, -- trübes, zerkratztes Glas statt leuchtendem Blau und Pink
		{ namen = { "Muellsack" }, farbe = c(44, 50, 50) },
		{ namen = { "Bodenplatte" }, farbe = c(116, 120, 120), variante = "BD_Riffel" },
		-- Leuchtkanten
		{ namen = { "Mauerlicht" }, von = CYAN, zu = M.Metal, farbe = c(120, 94, 44) }, -- gelb lackiertes Band an der Mauer
		{ namen = { "Leuchtlinie", "Mauerlinie", "Neonsims", "Leuchtkante" }, fort = true },
		{ namen = { "Dachlicht" }, zu = M.Metal, farbe = c(52, 60, 62) },
		{ namen = { "Leuchtring" }, zu = M.Metal, farbe = c(116, 102, 70) },
		{ namen = { "Aussichtsring", "Bahnpfeiler" }, farbe = c(70, 82, 86), rest = 0.3 }, -- waren lila
		{ namen = { "Bahnwagen" }, matt = 0.7 },
		{ namen = { "Neonkante" }, fort = true },
		{ namen = { "Kante" }, stoff = M.Neon, zu = M.Metal, farbe = c(56, 62, 64) },
		{ namen = { "Kante" }, farbe = c(56, 62, 64) },
		{ namen = { "Tuerlampe", "Hallenlampe" }, farbe = c(214, 244, 228) },
		{ namen = { "Turmlicht" }, farbe = BERNSTEIN },
		{ namen = { "Fenster" }, stoff = M.Neon, farbe = c(170, 150, 98) },
		{ namen = { "Fenster" }, zu = M.SmoothPlastic, farbe = c(26, 34, 38), spiegel = 0.25 },
		{ namen = { "Tuer" }, zu = M.CorrodedMetal, farbe = c(150, 122, 74), variante = "BD_Rostlauf" },
		-- Mauern und Häuser
		{ namen = { "Mauer" }, zu = M.Metal, farbe = c(150, 158, 156), variante = "BD_Platten" },
		{ namen = { "Mauerkrone", "Pfeiler" }, zu = M.Concrete, farbe = c(86, 90, 90), variante = "BD_Beton" },
		{ namen = { "Wand" }, stoff = M.Metal, walze = true, farben = { c(92, 124, 130), c(88, 114, 124) }, variante = "BD_Blech" },
		{ namen = { "Wand" }, stoff = M.Metal, von = c(142, 67, 172), farbe = c(140, 160, 156), streuung = 0.1, variante = "BD_Platten" },
		{ namen = { "Wand", "RaumHuelle" }, stoff = M.Metal, von = c(59, 66, 120), zu = M.Concrete, farbe = c(126, 134, 130), streuung = 0.1, variante = "BD_Beton" },
		{ namen = { "Wand" }, stoff = M.Metal, von = c(72, 60, 117), farbe = c(138, 150, 152), streuung = 0.08, variante = "BD_Blech" },
		{ namen = { "Wand" }, stoff = M.Metal, von = c(100, 62, 114), farbe = c(156, 146, 126), streuung = 0.08, variante = "BD_Blech" },
		{ namen = { "Wand" }, stoff = M.Metal, zu = M.Concrete, farbe = c(130, 134, 130), streuung = 0.12, variante = "BD_Beton" },
		{ namen = { "RaumHuelle" }, stoff = M.Metal, von = c(168, 138, 240), farbe = c(74, 84, 86) },
		{ namen = { "RaumHuelle" }, stoff = M.Metal, farbe = c(128, 136, 132), streuung = 0.1, variante = "BD_Blech" },
		{ namen = { "RaumHuelle" }, stoff = M.SmoothPlastic, matt = 0.6 },
		{ namen = { "Eckleiste", "Dachkante", "Fensterrahmen", "Tuerrahmen", "Deckenbalken" }, zu = M.Metal, farbe = c(64, 72, 74) },
		{ namen = { "Flachdach" }, zu = M.Concrete, farbe = c(62, 66, 68), variante = "BD_BetonFleck" },
		{ namen = { "Sockel" }, zu = M.Concrete, farbe = c(80, 84, 84), variante = "BD_BetonFleck" },
		-- Reklamen: grünblaue und bernsteingelbe Tafeln bleiben, der Rest ist abgeschaltet und verblecht
		{ namen = { "Werbetafel" }, von = c(34, 70, 118), ab = 12, zu = M.Neon, farbe = c(26, 116, 124) },
		{ namen = { "Werbetafel" }, von = c(104, 24, 34), ab = 12, zu = M.Neon, farbe = c(160, 88, 22) },
		{ namen = { "Werbetafel", "Tafelschrift", "Dachschrift" }, fort = true },
		{ namen = { "Dachbild" }, zu = M.SmoothPlastic, farbe = c(24, 60, 66) },
		{ namen = { "Tafelrahmen" }, zu = M.CorrodedMetal, farben = { c(122, 146, 146), c(150, 140, 118), c(118, 134, 140) }, streuung = 0.14, variante = "BD_Rostlauf" },
		{ namen = { "Dachtafel", "Dachschild" }, zu = M.CorrodedMetal, farbe = c(118, 130, 130), variante = "BD_Rostlauf" },
		-- Kisten und Kleinkram
		{ namen = { "Kiste" }, stoff = M.Metal, ab = 7.5, farbe = c(128, 142, 140), streuung = 0.1, variante = "BD_Platten" },
		{ namen = { "Kiste" }, stoff = M.Metal, farben = { c(126, 145, 147), c(141, 147, 131), c(137, 149, 149) }, streuung = 0.14, variante = "BD_Maschine" },
		{ namen = { "Deckel" }, farbe = c(68, 76, 78) },
		-- Lauernde Fratzen aus Neonröhren (Fassade.luau): Die blauen und roten brennen noch, jetzt türkis und bernsteingelb auf rostigen Tafeln, die übrigen sind ausgefallen
		{ namen = { "Fassade" }, stoff = M.Neon, von = c(60, 210, 255), farbe = c(44, 160, 160) },
		{ namen = { "Fassade" }, stoff = M.Neon, von = c(167, 235, 255), farbe = c(140, 196, 186) },
		{ namen = { "Fassade" }, stoff = M.Neon, von = c(255, 48, 58), ab = 1.15, farbe = c(204, 124, 40) },
		{ namen = { "Fassade" }, stoff = M.Neon, von = c(255, 162, 166), farbe = c(214, 178, 120) },
		{ namen = { "Fassade" }, stoff = M.Neon, zu = M.SmoothPlastic, farbe = c(28, 70, 72), spiegel = 0.08 }, -- ausgefallene Röhren: dunkles Glas
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(16, 13, 30), zu = M.CorrodedMetal, farbe = c(126, 144, 142), variante = "BD_Rostlauf" }, -- die schwarzen Tafeln der Fratzen: rostiges Blech
		{ namen = { "Fassade" }, matt = 0.75 },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(77, 141, 255), matt = 0.15 },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 90, 78), matt = 0.15 },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(72, 216, 252), zu = M.SmoothPlastic, farbe = c(28, 31, 33) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(252, 60, 228), zu = M.SmoothPlastic, farbe = c(32, 33, 34) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(80, 220, 255), zu = M.Neon, farbe = c(40, 128, 128) }, -- Krallenschilder an den Seilen: nur eine Farbe leuchtet noch
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 70, 230), zu = M.Metal, farbe = c(56, 64, 66) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(150, 234, 255), zu = M.Neon, farbe = c(40, 128, 128) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 144, 240), zu = M.Metal, farbe = c(56, 64, 66) },
		{ namen = { "Detail" }, stoff = M.Neon, von = CYAN, zu = M.Metal, farbe = c(48, 48, 50) }, -- Rahmen der großen Anzeige
		{ namen = { "Detail", "Raum" }, stoff = M.Neon, matt = 0.55 },
		-- Schaustücke auf den Automaten, die große Lichtgestalt über der Mitte, Lichter am Fernsehturm
		{ namen = { "Hologramm" }, farben = { c(70, 132, 124), c(46, 44, 42), c(46, 44, 42) } },
		{ namen = { "Hologrammring" }, farbe = c(44, 116, 118) },
		{ namen = { "Hologrammkern", "Hologrammband" }, farbe = c(36, 58, 62) },
		{ namen = { "Turmlinie", "Ringlicht", "Bahnlicht", "Licht" }, stoff = M.Neon, farbe = c(56, 116, 118) },
		{ namen = { "Reklameschrift" }, farbe = c(150, 96, 44) },
		{ namen = { "Detail" }, stoff = M.Metal, matt = 0.8 },
		{ namen = { "Detail" }, stoff = M.SmoothPlastic, matt = 0.55 },
		{ namen = { "Leib", "Kopf", "ArmL", "ArmR", "Tuch" }, matt = 0.6 },
		{ namen = { "Hochhaus", "Turmschraege", "Dachaufbau", "Wolkenkratzer", "Nadelturm", "Hochbahn" }, stoff = M.Metal, zu = M.Concrete, farbe = c(50, 58, 64), rest = 0.3 },
		-- Ferne (client/Ferne.luau): keine Planeten über der Stadt, die Lufttaxis bleiben weg, unten rollt der Verkehr
		{ namen = { "Planet", "Planetband", "Planetring" }, fort = true },
		{ namen = { "Lichterkette" }, ueber = 12, fort = true },
		{ namen = { "Stadtblock" }, zu = M.Concrete, farbe = c(38, 46, 50), rest = 0.4 },
		{ namen = { "Stadtboden", "Strasse" }, farbe = c(26, 31, 34) },
		{ namen = { "Strassenkante" }, zu = M.Concrete, farbe = c(48, 56, 58) },
		{ namen = { "Turmfenster" }, farben = { c(150, 190, 178), c(110, 142, 138), c(206, 160, 92) }, streuung = 0.3 },
	},
	nurHoch = { "BD_Maschine", "BD_Riffel" },
	schritt = { [M.Concrete] = { 1, 1.05 }, [M.Brick] = { 1, 1.05 } }, -- Schwellen, Sockel, Dächer waren Blech: so laut wie bisher
	ferne = true,
	glut = { c(92, 124, 122), c(46, 58, 66) }, -- kalter Dunst
	lampenAus = { Turmlicht = true, Tuerlampe = true },
	licht = {
		hoch = {
			["Lighting.Brightness"] = 5,
			["Lighting.ShadowSoftness"] = 0.12,
			["Lighting.Ambient"] = c(127, 135, 135),
			["Lighting.OutdoorAmbient"] = c(138, 147, 147),
			["Lighting.ColorShift_Top"] = c(8, 20, 22),
			["Atmosphere.Density"] = 0.36,
			["Atmosphere.Haze"] = 2,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(52, 70, 76),
			["Atmosphere.Decay"] = c(40, 56, 60),
			["Lighting.ExposureCompensation"] = 0.55,
			["ColorCorrectionEffect.TintColor"] = c(246, 250, 246),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = -0.02,
			["BloomEffect.Intensity"] = 0.7,
		},
		flach = {
			["Lighting.Ambient"] = c(156, 166, 166),
			["Atmosphere.Density"] = 0.34,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(52, 70, 76),
			["Lighting.ExposureCompensation"] = 1.05,
			["ColorCorrectionEffect.TintColor"] = c(246, 250, 246),
			["ColorCorrectionEffect.Contrast"] = 0.3,
			["ColorCorrectionEffect.Saturation"] = 0.05,
			["BloomEffect.Intensity"] = 0.7,
		},
	},
	baender = {
		{ von = V(-56, 0.2, -14), nach = V(-55.2, 7.5, -13.6), breit0 = 1.2, breit1 = 4.2, durch = 0.86, farbe = c(168, 180, 178), art = "lampe" },
		{ von = V(56, 0.2, 14), nach = V(55.2, 7.5, 13.6), breit0 = 1.2, breit1 = 4.2, durch = 0.86, farbe = c(168, 180, 178), art = "lampe" },
		{ von = V(-14, 0.2, 34), nach = V(-13.4, 7, 34.6), breit0 = 1.2, breit1 = 4, durch = 0.87, farbe = c(168, 180, 178), art = "lampe" },
		{ von = V(14, 0.2, -34), nach = V(13.4, 7, -34.6), breit0 = 1.2, breit1 = 4, durch = 0.87, farbe = c(168, 180, 178), art = "lampe" },
	},
	rand = { 0, 0, 0.25 },
	strahler = {
		kalt(27, -63, HINAUS.nord), kalt(-54, -63, HINAUS.nord), kalt(-27, 63, HINAUS.sued), kalt(54, 63, HINAUS.sued),
		kalt(-112.2, -29.6, HINAUS.west), kalt(112.2, 29.6, HINAUS.ost), kalt(81, -63, HINAUS.nord), kalt(-67, 63, HINAUS.sued),
	},
	anbau = { teile = { 0, 160, 1080 }, schatten = 0, netze = 0 },
	fenster = { rahmen = c(64, 72, 74), bank = c(90, 94, 94), stoff = { c(60, 76, 78), c(96, 88, 66), c(70, 74, 76) } },
	mauerwerk = { stil = "neonKreuzung", teile = { 0, 800, 2780 }, stoffe = { sockel = "BD_BetonFleck", schiene = "BD_Rostlauf", tuer = "BD_Rostlauf", rohr = "BD_Blech", holz = "BD_Blech" } },
}

return B
