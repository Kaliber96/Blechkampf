--!strict
-- Erzeugt von tools/stoffe.py aus tools/stoffe.json – nicht von Hand ändern.
-- VARIANTEN: Name → Material, zu dem der Stoff gehört, die mittlere Farbe seines Farbbilds, dann die Nummern von Farbbild, Relief und Rauheit. EINGEBAUT: dasselbe für die Materialien von Roblox.
-- Kartenbild.luau rechnet damit die Farbe eines Teils so um, dass es mit Bild ungefähr so hell bleibt wie ohne.
local c = Color3.fromRGB
local M = Enum.Material
return {
	VARIANTEN = {
		BD_Balken = { M.Wood :: Enum.Material, c(150, 124, 110), 13062742897, 13062749942, 13062737028 },
		BD_BetonFleck = { M.Concrete :: Enum.Material, c(195, 194, 194), 10443938843, 10443939759, 10443936610 },
		BD_Blech = { M.Metal :: Enum.Material, c(180, 190, 203), 10444111917, 10444111846, 10444111090 },
		BD_Bretter = { M.WoodPlanks :: Enum.Material, c(170, 180, 170), 10411292759, 10411293766, 10411293139 },
		BD_Diele = { M.WoodPlanks :: Enum.Material, c(104, 104, 96), 10411236587, 10411235421, 10411235514 },
		BD_Kistenholz = { M.WoodPlanks :: Enum.Material, c(137, 131, 134), 11256616157, 11256618279, 11256618836 },
		BD_Rostblech = { M.CorrodedMetal :: Enum.Material, c(155, 144, 139), 10434573604, 10434572369, 10434572374 },
		BD_Schneekorn = { M.Snow :: Enum.Material, c(203, 205, 218), 14193598756, 14193599757, 14193600412 },
	} :: { [string]: { any } },
	EINGEBAUT = {
		[M.Asphalt] = c(226, 227, 228),
		[M.Basalt] = c(158, 159, 157),
		[M.Brick] = c(220, 204, 196),
		[M.ClayRoofTiles] = c(171, 171, 171),
		[M.Cobblestone] = c(214, 214, 215),
		[M.Concrete] = c(224, 224, 224),
		[M.CorrodedMetal] = c(202, 168, 149),
		[M.DiamondPlate] = c(208, 209, 208),
		[M.Glacier] = c(224, 228, 229),
		[M.Granite] = c(205, 201, 194),
		[M.Grass] = c(191, 187, 182),
		[M.Ice] = c(234, 238, 241),
		[M.LeafyGrass] = c(179, 169, 170),
		[M.Limestone] = c(249, 247, 243),
		[M.Marble] = c(180, 183, 192),
		[M.Metal] = c(227, 227, 227),
		[M.Pebble] = c(200, 200, 197),
		[M.Plaster] = c(220, 220, 220),
		[M.Rock] = c(204, 203, 202),
		[M.RoofShingles] = c(199, 199, 192),
		[M.Sand] = c(218, 215, 208),
		[M.Sandstone] = c(240, 232, 228),
		[M.Slate] = c(234, 233, 234),
		[M.Snow] = c(239, 240, 240),
		[M.Wood] = c(212, 202, 201),
		[M.WoodPlanks] = c(206, 206, 205),
	} :: { [Enum.Material]: Color3 },
}
