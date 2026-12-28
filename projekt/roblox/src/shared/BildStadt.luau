--!strict
-- BildStadt: neues Aussehen der Karten Großstadt und Werkhalle. Gesammelt in Kartenbild.luau, die Felder erklärt Bildart.luau, ein Beispiel ist BildPolar.luau.
-- Beide Karten gehören zur selben Welt („hall“): Ihre Teile heißen gleich und hatten dieselben Farben. Darum steht hier zuerst, was für beide gilt (fabrik), und
-- jede Karte gibt ihre eigenen Farben und Stoffe hinein. Vorher war es Nacht mit gelben Leuchtlinien; jetzt ist es Tag, und warm leuchtet nur noch, was drinnen brennt.
local Bildart = require(script.Parent.Bildart)

local c = Color3.fromRGB
local M = Enum.Material
local V = Vector3.new

local B = {} :: { [string]: Bildart.Bild }

type Anstrich = Bildart.Anstrich
type Farben = {
	eigen: { Anstrich }, -- gilt zuerst: Boden, Mauern, Häuser, Kisten
	metall: Color3, -- dunkler Stahl: Dachkanten, Schienen, Fensterrahmen
	rost: Color3, -- was vorher orange war: Kabelkanäle, Rohre
	rohr: Color3, -- was vorher hellgrau war
	gelb: Color3, -- abgeblätterter gelber Lack: Kran, Roboterarme, Gurte
	linie: Color3, -- aufgemalte Striche am Boden
	matte: Color3, -- Läufer in den Hallen
	warm: Color3, scheiben: { Color3 }, -- Licht hinter den Fenstern: Lampen, und die Scheiben ungleich hell
	stadt: Color3, stadtziegel: Color3, -- Häuser und Fabriken hinter der Mauer
	blech: string, stein: string, ziegel: string, krone: Color3, kroneStoff: string, kroneMat: Enum.Material,
	fleck: Color3, boden: string, bodenMat: Enum.Material, -- feuchte und ölige Stellen: derselbe Belag, nur dunkler -- Stoffe für große Metallteile, Beton und Ziegel
}
-- Was auf beiden Karten gleich heißt
local function fabrik(f: Farben): { Anstrich }
	local l: { Anstrich } = {
		-- weg damit: rote Zacken am Fuß jeder Wand, Schein um Leuchtlinien, Krallenhiebe, der orange Nachtschein rundherum
		{ namen = { "Warnstreifen", "Lichthof", "Horizontglut" }, fort = true },
		{ namen = { "Fassade" }, stoff = M.SmoothPlastic, von = c(12, 12, 16), fort = true },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(195, 198, 204), bis = 2.4, fort = true },
		{ namen = { "Fassade" }, stoff = M.SmoothPlastic, von = c(196, 52, 44), fort = true },
	}
	for _, a in f.eigen do table.insert(l, a) end
	for _, a in {
		-- Leuchtlinien werden zu Blechkanten; nur die Teamfarben an den Stirnseiten leuchten weiter
		{ namen = { "Leuchtlinie", "Dachlicht", "Kranlicht", "Kante" }, zu = M.CorrodedMetal, farbe = f.metall, variante = f.blech },
		{ namen = { "Mauerlicht" }, von = c(255, 194, 58), zu = M.CorrodedMetal, farbe = f.metall, variante = f.blech },
		{ namen = { "Kopfleiste" }, zu = f.kroneMat, farbe = f.krone, streuung = 0.2, variante = f.kroneStoff }, -- Mauerkronen der Hallen
		{ namen = { "Streifen" }, zu = M.SmoothPlastic, farbe = f.linie },
		{ namen = { "Wegrand" }, farbe = f.linie },
		{ namen = { "Teamstreifen" }, zu = f.bodenMat, matt = 0.5, variante = f.boden }, -- abgefahrene Farbe auf dem Belag, die Mannschaft bleibt zu erkennen
		{ namen = { "Mittelring" }, farbe = f.gelb },
		{ namen = { "Turmlicht" }, farbe = c(214, 74, 54) },
		-- Fenster: warmes Licht drinnen, blindes kaltes Glas, dunkler Stahl
		{ namen = { "Fassade", "Fenster", "Hallenfenster" }, stoff = M.Neon, farben = f.scheiben },
		{ namen = { "Fassade", "Fenster" }, stoff = M.SmoothPlastic, farbe = c(52, 60, 66), spiegel = 0.12 },
		{ namen = { "Hallenlampe", "Tuerlampe", "Wandlampe" }, farbe = f.warm },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(36, 40, 50), farbe = c(52, 54, 54) },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(126, 134, 150), zu = M.CorrodedMetal, farbe = c(116, 120, 114), variante = f.blech }, -- Rolltor
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(104, 112, 128), zu = M.CorrodedMetal, farbe = c(112, 114, 108), variante = f.blech },
		{ namen = { "Fassade", "Rohr" }, stoff = M.Metal, von = c(196, 202, 212), farbe = f.rohr },
		{ namen = { "Fassade", "Rohr" }, stoff = M.Metal, von = c(206, 118, 52), farbe = f.rost, streuung = 0.2 },
		{ namen = { "Rohr" }, farbe = f.rohr, streuung = 0.2 },
		{ namen = { "Fassade" }, stoff = M.Metal, von = c(196, 52, 44), farbe = c(122, 58, 46) },
		{ namen = { "Fassade", "Halter", "Lampenschirm" }, stoff = M.Metal, farbe = f.metall },
		{ namen = { "Fensterrahmen", "Fensterpfosten", "Tuerrahmen", "Deckenbalken" }, farbe = f.metall },
		{ namen = { "RaumHuelle" }, von = c(232, 184, 62), farbe = f.metall }, -- Schaufenster
		{ namen = { "Kabelkanal" }, farbe = f.rost, streuung = 0.3 },
		{ namen = { "Lueftung" }, farbe = c(46, 48, 50) },
		{ namen = { "Lamelle" }, farbe = c(118, 120, 116) },
		{ namen = { "Tuer" }, farbe = c(122, 100, 82), rest = 0.25, variante = f.blech, zu = M.CorrodedMetal },
		-- Drinnen: Möbel und Tapeten ohne Bonbonfarben
		{ namen = { "Laeufer" }, farbe = f.matte }, -- alte Gummimatte
		{ namen = { "Raum", "RaumHuelle" }, matt = 0.55 },
		-- Maschinen, Kisten, Bänder
		{ namen = { "Kranstreifen", "Kranseil" }, zu = M.CorrodedMetal, farbe = c(96, 92, 84), variante = f.blech },
		{ namen = { "Roboterarm", "Kranbruecke", "Kranbein", "Kranlast" }, zu = M.CorrodedMetal, farbe = f.gelb, rest = 0.3, variante = f.blech },
		{ namen = { "Gurt" }, zu = M.Metal, farbe = c(98, 92, 80) },
		{ namen = { "Bandkante", "Warnkante", "Siloband" }, farbe = f.gelb },
		{ namen = { "Bandrolle", "Presskolben" }, farbe = c(124, 126, 124) },
		{ namen = { "Fassring", "Fassdeckel" }, matt = 0.6 },
		{ namen = { "Silodach", "Siloring", "Siloleiter", "Flachdach", "Deckel", "Pressenrahmen", "Laufkatze", "Armfuss", "Greifer" }, zu = M.CorrodedMetal, farbe = c(100, 98, 92), rest = 0.12, variante = f.blech },
		{ namen = { "Paket", "Pappkarton", "Pappdeckel" }, matt = 0.35 },
		{ namen = { "Bedienfeld" }, matt = 0.3 },
		{ namen = { "Altrohr" }, farbe = c(120, 84, 64) },
		-- Boden: Flecken nur einen Ton dunkler als der Belag, keine schwarzen Löcher
		{ namen = { "Oelfleck", "Russ", "Brandfleck" }, farbe = f.fleck, rest = 0.08, variante = f.boden, zu = f.bodenMat, spiegel = 0 },
		{ namen = { "Betonriss" }, farbe = c(66, 66, 66) },
		{ namen = { "Fuge" }, farbe = c(84, 85, 86) },
		{ namen = { "Halm" }, farbe = c(98, 106, 74), rest = 0.5 },
		{ namen = { "Kanaldeckel" }, farbe = c(92, 90, 86) },
		-- Tribünen: rostige Gerüste, die Mannschaft bleibt zu erkennen
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 90, 78), ab = 3, zu = M.Metal, farbe = c(134, 62, 52) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(77, 141, 255), ab = 3, zu = M.Metal, farbe = c(60, 84, 126) },
		{ namen = { "Detail" }, stoff = M.Neon, von = c(255, 194, 58), ab = 3, zu = M.Metal, farbe = f.metall },
		{ namen = { "Detail" }, stoff = M.Metal, ab = 8, zu = M.CorrodedMetal, farbe = c(112, 114, 112), rest = 0.35, variante = f.blech },
		{ namen = { "Detail" }, stoff = M.Metal, von = c(214, 64, 52), farbe = c(126, 66, 54) },
		{ namen = { "Detail" }, stoff = M.Metal, von = c(58, 116, 206), farbe = c(72, 90, 112) },
		{ namen = { "Detail", "Leib", "Kopf", "ArmL", "ArmR", "Tuch" }, matt = 0.55 },
		{ namen = { "Teamfahne" }, von = c(255, 90, 78), farbe = c(142, 58, 48), rest = 0.3 },
		{ namen = { "Teamfahne" }, von = c(77, 141, 255), farbe = c(58, 82, 128), rest = 0.3 },
		{ namen = { "Teamfahne" }, farbe = c(140, 118, 74), rest = 0.3 },
		-- Hinter der Mauer: Stadt und Fabriken im Dunst statt Nachtblau
		{ namen = { "Hochhaus", "Turmschraege", "Dachaufbau" }, farbe = f.stadt, streuung = 0.35 },
		{ namen = { "Fabrikhalle" }, farbe = f.stadtziegel, streuung = 0.25, variante = f.ziegel },
		{ namen = { "Schornstein", "Fabrikschlot", "Uhrturm" }, farbe = f.stadtziegel, streuung = 0.2, variante = f.ziegel },
		{ namen = { "Schornsteinring", "Kuehlturmrand", "Schlotring" }, matt = 0.55 },
		{ namen = { "Turmfenster" }, zu = M.SmoothPlastic, farbe = c(74, 84, 92), streuung = 0.3 },
		{ namen = { "Stadtboden", "Strasse" }, farbe = c(92, 92, 90) },
		{ namen = { "Stadtblock" }, farbe = c(112, 110, 106), streuung = 0.3 },
		{ namen = { "Mast" }, farbe = f.metall },
		{ namen = { "Pressenoeffnung" }, farbe = c(44, 43, 41) },
		{ namen = { "Sheddach" }, farbe = c(96, 98, 98), streuung = 0.2 },
		{ namen = { "Kuehlturm" }, farbe = c(150, 149, 144), variante = f.stein },
		{ namen = { "Uhrturmkopf" }, matt = 0.3 },
		{ namen = { "Uhrturmdach" }, matt = 0.55 },
		{ namen = { "Gasometer", "Gasometerdach" }, zu = M.CorrodedMetal, farbe = c(124, 130, 128), variante = f.blech },
		{ namen = { "Gasometerring", "Gasometerpfeiler", "Tankring", "Tankbein" }, farbe = c(92, 98, 98) },
		{ namen = { "Kugeltank" }, farbe = c(142, 146, 144) },
		{ namen = { "Rohrbruecke" }, farbe = f.rost },
		{ namen = { "Gelaende" }, farbe = c(86, 87, 84) },
	} :: { Anstrich } do table.insert(l, a) end
	return l
end

-- Großstadt: Hinterhöfe am Morgen nach dem Regen. Kühles, fahles Tageslicht über die Mauer, abgeblätterter Putz mit dunklem Anstrich, Ziegelhäuser, Hallen aus Schalbeton mit
-- Putzfeldern; warm sind nur die Fenster und Hallen.
local PUTZ, ZIEGEL, BETON = c(156, 151, 138), c(142, 116, 102), c(140, 138, 131)
B["Großstadt"] = {
	anstrich = fabrik({
		metall = c(86, 85, 80), rost = c(112, 88, 74), rohr = c(134, 134, 128), gelb = c(142, 129, 98), linie = c(150, 144, 128), matte = c(142, 128, 92), warm = c(212, 150, 86), scheiben = { c(178, 122, 70), c(156, 108, 66), c(128, 96, 66), c(190, 134, 78) },
		stadt = c(112, 118, 124), stadtziegel = c(124, 104, 94), blech = "BD_Rostlauf", stein = "BD_Beton", ziegel = "BD_Backstein", krone = c(120, 116, 106), kroneStoff = "BD_Beton", kroneMat = M.Concrete,
		fleck = c(80, 79, 77), boden = "BD_Asphalt", bodenMat = M.Asphalt,
		eigen = {
			{ namen = { "Boden" }, zu = M.Asphalt, farbe = c(110, 105, 98), variante = "BD_Asphalt" },
			{ namen = { "Weg" }, farbe = c(122, 117, 108), variante = "BD_BetonFleck" }, -- Gehwegplatten
			{ namen = { "Mittelfeld", "Schwelle" }, farbe = c(118, 118, 114), variante = "BD_BetonFleck" },
			{ namen = { "Hallenboden" }, zu = M.Concrete, farbe = c(130, 125, 115), variante = "BD_BetonFleck" },
			{ namen = { "Mauer", "RaumHuelle" }, stoff = M.Metal, von = c(100, 106, 122), zu = M.Concrete, farbe = PUTZ, variante = "BD_PutzBlatt" },
			{ namen = { "Mauerkrone", "Pfeiler" }, zu = M.Concrete, farbe = c(98, 98, 94), variante = "BD_Beton" },
			-- Häuser: graue Hütten aus Ziegel, ockerfarbene und grüne mit altem Putz
			{ namen = { "Wand" }, stoff = M.Metal, walze = true, zu = M.Concrete, farbe = c(212, 205, 187), streuung = 0.06, variante = "BD_BetonFleck" }, -- Silos
			{ namen = { "Wand" }, stoff = M.Metal, von = c(122, 136, 158), zu = M.Brick, farbe = ZIEGEL, streuung = 0.12, variante = "BD_Backstein" },
			{ namen = { "Wand", "RaumHuelle" }, stoff = M.Metal, von = c(152, 123, 95), zu = M.Concrete, farbe = c(150, 130, 100), variante = "BD_PutzBlatt" },
			{ namen = { "Wand", "RaumHuelle" }, stoff = M.Metal, von = c(100, 130, 134), zu = M.Concrete, farbe = c(132, 139, 127), variante = "BD_PutzBlatt" },
			{ namen = { "RaumHuelle" }, stoff = M.Metal, zu = M.Brick, farbe = c(140, 116, 103), variante = "BD_Backstein" }, -- der Turm in der Mitte
			{ namen = { "Wand" }, stoff = M.Metal, zu = M.Concrete, farbe = BETON, streuung = 0.1, variante = "BD_Beton" },
			{ namen = { "Wand" }, stoff = M.Concrete, farbe = c(108, 108, 104), variante = "BD_BetonFleck" },
			{ namen = { "Platte" }, zu = M.Concrete, farben = { c(158, 150, 132), c(134, 142, 131), c(150, 142, 128) }, variante = "BD_PutzBlatt" }, -- Putzfelder zwischen Betonrahmen
			{ namen = { "Sockel" }, zu = M.Concrete, farbe = c(86, 86, 84), variante = "BD_BetonFleck" },
			{ namen = { "Haussockel" }, farbe = c(92, 92, 88), variante = "BD_BetonFleck" },
			{ namen = { "Eckleiste", "Fensterbank", "Fenstersturz" }, zu = M.Concrete, farbe = c(138, 134, 124), variante = "BD_Beton" },
			-- Fässer und Kisten
			{ namen = { "Kiste" }, stoff = M.Metal, von = c(80, 128, 88), zu = M.CorrodedMetal, farbe = c(84, 100, 82), streuung = 0.14, variante = "BD_Rostlauf" },
			{ namen = { "Kiste" }, stoff = M.Metal, von = c(166, 63, 46), zu = M.CorrodedMetal, farbe = c(120, 86, 62), streuung = 0.14, variante = "BD_Rostlauf" },
			{ namen = { "Kiste" }, stoff = M.Metal, von = c(208, 161, 55), zu = M.CorrodedMetal, farbe = c(152, 122, 68), streuung = 0.14, variante = "BD_Rostlauf" },
			{ namen = { "Kiste" }, stoff = M.Metal, walze = true, zu = M.CorrodedMetal, farbe = c(82, 98, 112), streuung = 0.14, variante = "BD_Rostlauf" },
			{ namen = { "Kiste" }, stoff = M.DiamondPlate, von = c(150, 108, 61), zu = M.WoodPlanks, farbe = c(142, 116, 86), streuung = 0.14, variante = "BD_Kistenholz" },
			{ namen = { "Kiste" }, stoff = M.DiamondPlate, zu = M.CorrodedMetal, farben = { c(104, 116, 112), c(112, 92, 68) }, streuung = 0.14, variante = "BD_Rostlauf" },
			{ namen = { "Kiste" }, ab = 9, ueber = 2.2, zu = M.Concrete, farben = { c(130, 148, 142), c(150, 145, 130) }, streuung = 0.1, variante = "BD_PutzBlatt" }, -- Kioske: hell genug, dass ein dunkler Roboter davor auffällt
			{ namen = { "Kiste" }, zu = M.CorrodedMetal, farben = { c(126, 132, 130), c(114, 126, 120) }, streuung = 0.16, variante = "BD_Rostlauf" },
		},
	}),
	nurHoch = { "BD_Kistenholz", "BD_Beton" },
	schatten = { Flachdach = true, Kranbruecke = true, Kranbein = true, Mauerkrone = true },
	schritt = { [M.Asphalt] = { 0.94, 1.05 }, [M.Concrete] = { 1, 1.05 }, [M.CorrodedMetal] = { 1.2, 1.05 }, [M.WoodPlanks] = { 1, 1.1 }, [M.Brick] = { 1, 1.05 } },
	lampenAus = { Attachment = true, Turmlicht = true, Pfeilerlicht = true },
	treiben = { Rate = 6, LightInfluence = 1, LightEmission = 0, Color = ColorSequence.new(c(150, 148, 142)) }, -- Ruß und Staub statt Funken
	sonne = { richtung = V(0.196, 0.5, 0.843), uhr = 10.57, breiten = { -34.1, 80.9, 34.1, -80.9 } },
	licht = {
		hoch = {
			["Clouds.Cover"] = 0.62,
			["Clouds.Density"] = 0.55,
			["Clouds.Color"] = c(238, 236, 232),
			["Lighting.Brightness"] = 2.9,
			["Lighting.ShadowSoftness"] = 0.12,
			["Lighting.Ambient"] = c(130, 130, 130),
			["Lighting.OutdoorAmbient"] = c(162, 164, 168),
			["Lighting.EnvironmentDiffuseScale"] = 0.42,
			["Lighting.ColorShift_Top"] = c(74, 46, 8), -- warme Morgensonne gegen kühle Schatten
			["Lighting.ExposureCompensation"] = -0.1,
			["Atmosphere.Density"] = 0.32,
			["Atmosphere.Haze"] = 1.9,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(192, 184, 170),
			["Atmosphere.Decay"] = c(136, 132, 128),
			["Atmosphere.Glare"] = 0.3,
			["ColorCorrectionEffect.TintColor"] = c(255, 251, 244),
			["ColorCorrectionEffect.Contrast"] = 0.24,
			["ColorCorrectionEffect.Saturation"] = -0.04,
			["BloomEffect.Intensity"] = 0.6,
			["SunRaysEffect.Intensity"] = 0.08,
		},
		flach = {
			["Clouds.Cover"] = 0.62,
			["Clouds.Density"] = 0.55,
			["Clouds.Color"] = c(238, 236, 232),
			["Lighting.ClockTime"] = 14,
			["Lighting.Brightness"] = 2.2,
			["Lighting.Ambient"] = c(172, 175, 181),
			["Lighting.OutdoorAmbient"] = c(172, 175, 181),
			["Lighting.ExposureCompensation"] = 0,
			["Atmosphere.Density"] = 0.3,
			["Atmosphere.Haze"] = 1.6,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(168, 178, 188),
			["Atmosphere.Decay"] = c(120, 130, 142),
			["ColorCorrectionEffect.Contrast"] = 0.2,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	strahler = {
		-- Wandstrahler: einer an der Sonnenseite, die anderen an der langen Mauer, die im eigenen Schatten steht
		{ ort = V(2, 10.35, -97.66), ziel = V(2, 0, -88), weit = 36, hell = 1.7, winkel = 110, farbe = c(255, 192, 122) },
		{ ort = V(-128, 10.35, 97.66), ziel = V(-124, 0, 86), weit = 40, hell = 3.9, winkel = 100, farbe = c(255, 192, 122) },
		{ ort = V(-52, 10.35, 97.66), ziel = V(-48, 0, 86), weit = 40, hell = 3.9, winkel = 100, farbe = c(255, 192, 122) },
		{ ort = V(52, 10.35, 97.66), ziel = V(48, 0, 86), weit = 40, hell = 3.9, winkel = 100, farbe = c(255, 192, 122) },
		{ ort = V(128, 10.35, 97.66), ziel = V(124, 0, 86), weit = 40, hell = 3.9, winkel = 100, farbe = c(255, 192, 122) },
		{ ort = V(-90, 10.35, 97.66), ziel = V(-90, 0, 90), weit = 40, hell = 3.4, winkel = 120, farbe = c(255, 192, 122) },
		{ ort = V(2, 10.35, 97.66), ziel = V(2, 0, 88), weit = 40, hell = 2, winkel = 120, farbe = c(255, 192, 122) },
		{ ort = V(90, 10.35, 97.66), ziel = V(90, 0, 90), weit = 40, hell = 3.4, winkel = 120, farbe = c(255, 192, 122) },
		-- warmes Licht in allen acht Hallen, je eine Lampe unter der Decke: Es fällt auch vor die Tore. Die vier offenen Hallen an den langen Wegen hatten vorher keine
		{ ort = V(-151.9, 8.8, 33.5), ziel = V(-151.9, 0, 33.6), weit = 26, hell = 2.5, winkel = 150, farbe = c(255, 188, 116), halle = true },
		{ ort = V(151.9, 8.8, 33.5), ziel = V(151.9, 0, 33.6), weit = 26, hell = 2.5, winkel = 150, farbe = c(255, 188, 116), halle = true },
		{ ort = V(-156.2, 10.1, -48.7), ziel = V(-156.2, 0, -48.6), weit = 26, hell = 2.5, winkel = 150, farbe = c(255, 188, 116), halle = true },
		{ ort = V(156.2, 10.1, -48.7), ziel = V(156.2, 0, -48.6), weit = 26, hell = 2.5, winkel = 150, farbe = c(255, 188, 116), halle = true },
		{ ort = V(100.3, 7.9, -63.3), ziel = V(100.3, 0, -63.2), weit = 28, hell = 3.1, winkel = 150, farbe = c(255, 188, 116), halle = true },
		{ ort = V(-100.3, 7.9, 63.3), ziel = V(-100.3, 0, 63.4), weit = 28, hell = 3.1, winkel = 150, farbe = c(255, 188, 116), halle = true },
		{ ort = V(-41.4, 7.9, -19.2), ziel = V(-41.4, 0, -19.1), weit = 28, hell = 3.1, winkel = 150, farbe = c(255, 188, 116), halle = true },
		{ ort = V(41.4, 7.9, 19.2), ziel = V(41.4, 0, 19.3), weit = 28, hell = 3.1, winkel = 150, farbe = c(255, 188, 116), halle = true },
	},
	baender = {
		-- Schein der Wandstrahler und Tageslicht, das schräg in die Hallen fällt
		{ von = V(-128, 10.3, 97.3), nach = V(-125, 1, 89.5), breit0 = 1, breit1 = 9, durch = 0.89, farbe = c(255, 192, 122), art = "lampe" },
		{ von = V(-52, 10.3, 97.3), nach = V(-49, 1, 89.5), breit0 = 1, breit1 = 9, durch = 0.89, farbe = c(255, 192, 122), art = "lampe" },
		{ von = V(52, 10.3, 97.3), nach = V(49, 1, 89.5), breit0 = 1, breit1 = 9, durch = 0.89, farbe = c(255, 192, 122), art = "lampe" },
		{ von = V(128, 10.3, 97.3), nach = V(125, 1, 89.5), breit0 = 1, breit1 = 9, durch = 0.89, farbe = c(255, 192, 122), art = "lampe" },
	},
	anbau = { teile = { 0, 168, 1200 }, schatten = 0, netze = 0 },
	fenster = { rahmen = c(84, 88, 86), bank = c(134, 130, 120), stoff = { c(104, 70, 56), c(74, 84, 78), c(126, 106, 78) } },
	mauerwerk = { stil = "stadtHof", teile = { 0, 700, 2700 }, stoffe = { sockel = "BD_BetonFleck", ziegel = "BD_Backstein", holz = "BD_Kistenholz", tuer = "BD_Rostlauf", putz = "BD_PutzBlatt" } },
}

-- Werkhalle: alte Ziegelfabrik am späten Nachmittag. Die Sonne steht tief und staubig hinter den Hallen, die Mauer ist rußiger Ziegel mit Stahlstützen und Betonsockel,
-- der Boden abgelaufener Beton mit gelben Strichen; die Hütten sind aus Blech.
local RUSS, HALLE = c(145, 129, 115), c(134, 147, 142)
B.Werkhalle = {
	anstrich = fabrik({
		metall = c(88, 86, 81), rost = c(116, 88, 72), rohr = c(128, 122, 110), gelb = c(150, 134, 94), linie = c(164, 136, 80), matte = c(146, 128, 98), warm = c(216, 152, 86), scheiben = { c(164, 104, 54), c(140, 90, 50), c(110, 80, 54), c(176, 116, 60) },
		stadt = c(128, 118, 108), stadtziegel = c(128, 108, 96), blech = "BD_Rostlauf", stein = "BD_Beton", ziegel = "BD_Backstein", krone = c(104, 101, 95), kroneStoff = "BD_Rostlauf", kroneMat = M.CorrodedMetal,
		fleck = c(84, 79, 72), boden = "BD_BetonFleck", bodenMat = M.Concrete,
		eigen = {
			{ namen = { "Boden" }, zu = M.Concrete, farbe = c(124, 117, 107), variante = "BD_BetonFleck" },
			{ namen = { "Weg" }, zu = M.DiamondPlate, farbe = c(134, 130, 121), variante = "BD_Riffel" }, -- Fahrwege aus Riffelblech
			{ namen = { "Mittelfeld", "Schwelle" }, zu = M.DiamondPlate, farbe = c(138, 133, 122), variante = "BD_Riffel" },
			{ namen = { "Hallenboden" }, zu = M.WoodPlanks, farbe = c(172, 150, 126), variante = "BD_Diele" },
			{ namen = { "Mauer", "RaumHuelle" }, stoff = M.Metal, von = c(100, 106, 122), zu = M.Brick, farbe = RUSS, variante = "BD_Backstein" },
			{ namen = { "Mauerkrone", "Pfeiler" }, zu = M.Concrete, farbe = c(108, 102, 94), variante = "BD_BetonFleck" },
			{ namen = { "Wand" }, stoff = M.Metal, walze = true, zu = M.Concrete, farbe = c(216, 204, 181), streuung = 0.06, variante = "BD_BetonFleck" }, -- Silos: fleckiger heller Beton, davor steht jeder Gegner frei
			{ namen = { "Wand" }, stoff = M.Metal, von = c(122, 136, 158), farbe = c(130, 138, 130), streuung = 0.12, variante = "BD_Blech" },
			{ namen = { "Wand", "RaumHuelle" }, stoff = M.Metal, von = c(152, 123, 95), zu = M.Brick, farbe = c(148, 130, 114), variante = "BD_Backstein" },
			{ namen = { "Wand", "RaumHuelle" }, stoff = M.Metal, von = c(100, 130, 134), farbe = c(104, 124, 114), variante = "BD_Blech" },
			{ namen = { "RaumHuelle" }, stoff = M.Metal, zu = M.Brick, farbe = c(158, 142, 128), variante = "BD_Backstein" },
			{ namen = { "Wand" }, stoff = M.Metal, zu = M.Brick, farbe = c(149, 133, 119), streuung = 0.1, variante = "BD_Backstein" },
			{ namen = { "Wand" }, stoff = M.Concrete, farbe = c(112, 106, 98), variante = "BD_BetonFleck" },
			{ namen = { "Platte" }, zu = M.Metal, farben = { HALLE, c(130, 146, 138), c(138, 130, 112) }, variante = "BD_Blech" }, -- lackierte Blechfelder zwischen Ziegelpfeilern
			{ namen = { "Tuer" }, zu = M.Metal, farbe = c(160, 142, 94), variante = "BD_Blech" }, -- alter gelber Lack: Vor den dunkelroten Türen verschwanden dunkle Roboter
			{ namen = { "Sockel" }, zu = M.Concrete, farbe = c(108, 103, 95), variante = "BD_BetonFleck" },
			{ namen = { "Haussockel" }, farbe = c(114, 109, 101), variante = "BD_BetonFleck" },
			{ namen = { "Eckleiste", "Fensterbank", "Fenstersturz" }, zu = M.CorrodedMetal, farbe = c(134, 126, 114), variante = "BD_Rostlauf" },
			{ namen = { "Kiste" }, stoff = M.Metal, von = c(80, 128, 88), zu = M.CorrodedMetal, farbe = c(92, 104, 78), streuung = 0.14, variante = "BD_Rostlauf" },
			{ namen = { "Kiste" }, stoff = M.Metal, von = c(166, 63, 46), zu = M.CorrodedMetal, farbe = c(126, 84, 72), streuung = 0.14, variante = "BD_Rostlauf" },
			{ namen = { "Kiste" }, stoff = M.Metal, von = c(208, 161, 55), zu = M.CorrodedMetal, farbe = c(150, 130, 88), streuung = 0.14, variante = "BD_Rostlauf" },
			{ namen = { "Kiste" }, stoff = M.Metal, walze = true, zu = M.CorrodedMetal, farbe = c(88, 100, 110), streuung = 0.14, variante = "BD_Rostlauf" },
			{ namen = { "Kiste" }, stoff = M.DiamondPlate, von = c(150, 108, 61), zu = M.WoodPlanks, farbe = c(174, 146, 108), streuung = 0.14, variante = "BD_Kistenholz" },
			{ namen = { "Kiste" }, zu = M.CorrodedMetal, farben = { c(118, 92, 78), c(106, 114, 108), c(120, 116, 106) }, streuung = 0.14, variante = "BD_Traeger" },
		},
	}),
	nurHoch = { "BD_Kistenholz", "BD_Traeger", "BD_Diele", "BD_Beton" },
	schatten = { Flachdach = true, Kranbruecke = true, Kranbein = true, Mauerkrone = true, Eckleiste = true },
	schritt = { [M.Concrete] = { 1, 1.05 }, [M.CorrodedMetal] = { 1.2, 1.05 }, [M.WoodPlanks] = { 0.9, 1.1 }, [M.Brick] = { 1, 1.05 } },
	lampenAus = { Attachment = true, Turmlicht = true, Pfeilerlicht = true },
	treiben = { Rate = 5, LightInfluence = 1, LightEmission = 0, Color = ColorSequence.new(c(196, 180, 150)) }, -- Staub in der Sonne statt Funken
	sonne = { richtung = V(0.42, 0.42, -0.805), uhr = 9, breiten = { 77, -30.2, -77, 30.2 } },
	licht = {
		hoch = {
			["Clouds.Cover"] = 0.54,
			["Clouds.Density"] = 0.5,
			["Clouds.Color"] = c(246, 236, 220),
			["Lighting.Brightness"] = 2.55,
			["Lighting.ShadowSoftness"] = 0.1,
			["Lighting.Ambient"] = c(135, 131, 126),
			["Lighting.OutdoorAmbient"] = c(162, 159, 155),
			["Lighting.EnvironmentDiffuseScale"] = 0.4,
			["Lighting.ColorShift_Top"] = c(40, 28, 10),
			["Lighting.ExposureCompensation"] = -0.08,
			["Atmosphere.Density"] = 0.3,
			["Atmosphere.Haze"] = 1.9,
			["Atmosphere.StartDistance"] = 55,
			["Atmosphere.Color"] = c(196, 182, 160),
			["Atmosphere.Decay"] = c(156, 132, 106),
			["Atmosphere.Glare"] = 0.35,
			["ColorCorrectionEffect.TintColor"] = c(255, 250, 240),
			["ColorCorrectionEffect.Contrast"] = 0.28,
			["ColorCorrectionEffect.Saturation"] = -0.12,
			["BloomEffect.Intensity"] = 0.6,
			["SunRaysEffect.Intensity"] = 0.08,
		},
		flach = {
			["Clouds.Cover"] = 0.54,
			["Clouds.Density"] = 0.5,
			["Clouds.Color"] = c(246, 236, 220),
			["Lighting.ClockTime"] = 14,
			["Lighting.Brightness"] = 2.2,
			["Lighting.Ambient"] = c(182, 179, 175),
			["Lighting.OutdoorAmbient"] = c(182, 179, 175),
			["Lighting.ExposureCompensation"] = 0,
			["Atmosphere.Density"] = 0.3,
			["Atmosphere.Haze"] = 1.8,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(196, 182, 160),
			["Atmosphere.Decay"] = c(156, 132, 106),
			["ColorCorrectionEffect.Contrast"] = 0.31,
			["ColorCorrectionEffect.Saturation"] = 0,
			["BloomEffect.Intensity"] = 0.6,
		},
	},
	strahler = {
		-- die Mauer im Süden steht im eigenen Schatten
		{ ort = V(-84, 10.35, -63.04), ziel = V(-82, 0, -55), weit = 40, hell = 3.2, winkel = 115, farbe = c(255, 190, 116) },
		{ ort = V(-28, 10.35, -63.04), ziel = V(-26, 0, -55), weit = 40, hell = 3.2, winkel = 115, farbe = c(255, 190, 116) },
		{ ort = V(28, 10.35, -63.04), ziel = V(26, 0, -55), weit = 40, hell = 3.2, winkel = 115, farbe = c(255, 190, 116) },
		{ ort = V(84, 10.35, -63.04), ziel = V(82, 0, -55), weit = 40, hell = 3.2, winkel = 115, farbe = c(255, 190, 116) },
		{ ort = V(-90.2, 8.5, 38.9), ziel = V(-90.2, 2, 45), weit = 20, hell = 1.2, winkel = 130, farbe = c(255, 186, 112), halle = true },
		{ ort = V(-90.2, 8.5, 38.9), ziel = V(-90.2, 2, 33), weit = 20, hell = 1.2, winkel = 130, farbe = c(255, 186, 112), halle = true },
		{ ort = V(90.2, 8.5, 38.9), ziel = V(90.2, 2, 45), weit = 20, hell = 1.2, winkel = 130, farbe = c(255, 186, 112), halle = true },
		{ ort = V(90.2, 8.5, 38.9), ziel = V(90.2, 2, 33), weit = 20, hell = 1.2, winkel = 130, farbe = c(255, 186, 112), halle = true },
	},
	baender = {
		-- tiefe Sonne durch die Hallentore, Schein der Wandstrahler
		{ von = V(-91.6, 6.4, 33), nach = V(-89, 0.6, 45), breit0 = 4.4, breit1 = 6, durch = 0.86, farbe = c(255, 220, 170), art = "sonne" },
		{ von = V(88.8, 6.4, 33), nach = V(91.4, 0.6, 45), breit0 = 4.4, breit1 = 6, durch = 0.86, farbe = c(255, 220, 170), art = "sonne" },
		{ von = V(-28, 10.3, -62.7), nach = V(-26, 1, -54.5), breit0 = 1, breit1 = 9, durch = 0.89, farbe = c(255, 190, 116), art = "lampe" },
		{ von = V(28, 10.3, -62.7), nach = V(26, 1, -54.5), breit0 = 1, breit1 = 9, durch = 0.89, farbe = c(255, 190, 116), art = "lampe" },
	},
	staub = {
		{ ort = V(-90.2, 3.4, 39), groesse = V(5, 5, 8), rate = 6 },
		{ ort = V(90.2, 3.4, 39), groesse = V(5, 5, 8), rate = 6 },
	},
	anbau = { teile = { 0, 120, 900 }, schatten = 0, netze = 0 },
	fenster = { rahmen = c(76, 86, 78), bank = c(126, 120, 108), stoff = { c(120, 80, 58), c(86, 96, 80), c(136, 114, 78) } },
	mauerwerk = { stil = "stadtWerk", teile = { 0, 560, 2700 }, stoffe = { sockel = "BD_BetonFleck", ziegel = "BD_Backstein", holz = "BD_Kistenholz", tuer = "BD_Rostlauf", schiene = "BD_Rostlauf" } },
}

return B
