--!strict
-- BildLobby (25.12.): die Stoffe mit echten Bildern in der Lobby-Halle. Welches Teil welchen Stoff trägt, legt der Server beim Bauen fest (Hallenzeug.luau: W.S,
-- Attribut „Stoff“). Hier steht nur, welche davon ein Gerät lädt: neun auf „Hoch“, sechs auf „Mittel“, keinen auf „Niedrig“ (client/Kartenstoff.luau).
local Bildart = require(script.Parent.Bildart)

local ALLE = { "BD_BetonFleck", "BD_Beton", "BD_Blech", "BD_Platten", "BD_Riffel", "BD_Rostblech", "BD_Maschine", "BD_Traeger", "BD_Bretter" }
local anstrich: { Bildart.Anstrich } = {}
for _, name in ALLE do table.insert(anstrich, { variante = name }) end

return {
	Lobby = {
		anstrich = anstrich,
		nurHoch = { "BD_Maschine", "BD_Traeger", "BD_Bretter" }, -- die kleineren Flächen
		licht = { hoch = {}, flach = {} },
	},
} :: { [string]: Bildart.Bild }
