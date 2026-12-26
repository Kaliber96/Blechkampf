--!strict
-- BildSperr: Aussehen der Zombie-Karte „Sperrwerk“ (shared/ZmKarte.luau). Gesammelt in Kartenbild.luau, die Felder erklärt Bildart.luau.
-- Hier ist nichts anzustreichen: server/ZmBau.luau gibt jedem Teil Farbe und Stoff schon beim Bauen. Die Liste sagt nur, welche Stoffe das Gerät laden soll.
-- Nach einer Änderung an den Stoffen tools/stoffe.py laufen lassen.
local Bildart = require(script.Parent.Bildart)

local B = {} :: { [string]: Bildart.Bild }
local c = Color3.fromRGB

B.Sperrwerk = {
	anstrich = {
		{ namen = { "-" }, variante = "BD_BetonFleck" }, -- Böden
		{ namen = { "-" }, variante = "BD_Beton" }, -- Wände
		{ namen = { "-" }, variante = "BD_Ziegel" },
		{ namen = { "-" }, variante = "BD_Blech" },
		{ namen = { "-" }, variante = "BD_Riffel" },
		{ namen = { "-" }, variante = "BD_Diele" },
		{ namen = { "-" }, variante = "BD_Kistenholz" },
		{ namen = { "-" }, variante = "BD_Rostblech" },
	},
	nurHoch = { "BD_Kistenholz", "BD_Rostblech" },
	-- Drinnen zählt nur Grundlicht und die Lampen (client/ZmLicht.luau); draußen auf Hof und Dach steht der Mond
	licht = {
		hoch = {
			["Lighting.Ambient"] = c(146, 147, 152), ["Lighting.OutdoorAmbient"] = c(112, 120, 138), ["Lighting.Brightness"] = 3, ["Lighting.ExposureCompensation"] = 0.35,
			["Atmosphere.Density"] = 0.22, ["ColorCorrectionEffect.TintColor"] = c(246, 246, 240), ["ColorCorrectionEffect.Saturation"] = 0.02, ["ColorCorrectionEffect.Contrast"] = 0.1,
		},
		flach = {
			["Lighting.Ambient"] = c(168, 169, 174), ["Lighting.OutdoorAmbient"] = c(136, 142, 158), ["Lighting.ExposureCompensation"] = 0.4,
			["ColorCorrectionEffect.TintColor"] = c(246, 246, 240), ["ColorCorrectionEffect.Saturation"] = 0, ["ColorCorrectionEffect.Contrast"] = 0.08,
		},
	},
	rand = { 0, 0, 0.35 },
}

return B
