--!strict
-- BildFeld (29.12.): neues Aussehen des Raketenfelds. Gesammelt in Kartenbild.luau, die Felder erklärt Bildart.luau, Vorbild ist das Wüstenfort (BildWueste.luau).
-- Die meisten Teile baut RkBau.luau und fragt dabei BildFeldstoff.luau nach dem Stoff. Hier stehen die Mauer ringsum, das Licht, die Farben der Felsen
-- und die Liste der Stoffe je Stufe: „Hoch“ neun, „Mittel“ sechs, „Niedrig“ keinen.
local Bildart = require(script.Parent.Bildart)
local S = require(script.Parent.BildFeldstoff)

local c = Color3.fromRGB
local M = Enum.Material

local B = {} :: { [string]: Bildart.Bild }

-- Nur damit Kartenstoff.luau weiß, was zu laden ist: Kein Teil heißt so
local function nennen(namen: { string }): { Bildart.Anstrich }
	local l: { Bildart.Anstrich } = {}
	for _, n in namen do table.insert(l, { namen = { "(BildFeldstoff)" }, variante = n }) end
	return l
end
local ANSTRICH: { Bildart.Anstrich } = {
	{ namen = { "Mauer" }, variante = S.PUTZ },
	{ namen = { "Mauerpfeiler" }, variante = S.BETON },
	{ namen = { "Mauerband" }, stoff = M.Concrete, variante = S.BETON },
	{ namen = { "Mauerband" }, stoff = M.CorrodedMetal, variante = S.ALTBLECH },
	{ namen = { "Mauerkrone" }, variante = S.BLECH },
}
for _, a in nennen({ S.ERDE, S.KIES, S.ZIEGEL, S.BRETTER, S.BALKEN }) do table.insert(ANSTRICH, a) end

B["Raketenfeld"] = {
	anstrich = ANSTRICH,
	nurHoch = { S.ERDE, S.BALKEN, S.BLECH },
	treiben = { LightInfluence = 1, LightEmission = 0, Color = ColorSequence.new(c(220, 196, 152)) }, -- Sandstaub
	-- Licht wie auf dem Wüstenfort, das im echten Studio eingestellt ist. Nur Ambient bleibt heller: In den Räumen und Gräben muss man Gegner gut sehen
	licht = {
		hoch = {
			["Lighting.Brightness"] = 2.8,
			["Lighting.Ambient"] = c(146, 142, 134),
			["Lighting.OutdoorAmbient"] = c(166, 162, 156),
			["Lighting.EnvironmentDiffuseScale"] = 0.4,
			["Lighting.ColorShift_Top"] = c(40, 28, 12),
			["Lighting.ExposureCompensation"] = 0,
			["Atmosphere.Density"] = 0.28,
			["Atmosphere.Haze"] = 1.6,
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(214, 198, 168),
			["Atmosphere.Decay"] = c(160, 138, 108),
			["ColorCorrectionEffect.TintColor"] = c(255, 248, 236),
			["ColorCorrectionEffect.Contrast"] = 0.18,
			["ColorCorrectionEffect.Saturation"] = -0.04,
			["BloomEffect.Intensity"] = 0.6,
		},
		flach = {
			["Atmosphere.StartDistance"] = 60,
			["Atmosphere.Color"] = c(212, 196, 166),
			["Atmosphere.Decay"] = c(158, 138, 108),
			["ColorCorrectionEffect.TintColor"] = c(255, 248, 238),
		},
	},
}

return B
