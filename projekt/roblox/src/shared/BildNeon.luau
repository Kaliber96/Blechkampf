--!strict
-- BildNeon: neues Aussehen der Karten Neon-Distrikt und Neonkreuzung. Gesammelt in Kartenbild.luau, die Felder erklärt Bildart.luau, ein Beispiel ist BildPolar.luau.
-- Eintragen als  B["Neon-Distrikt"] = { anstrich = { … }, licht = { hoch = { … }, flach = { … } }, … }  – Schlüssel ist der Name der Karte in Daten.luau.
-- Solange eine Karte hier fehlt, bleibt sie, wie sie ist. Danach tools/stoffe.py laufen lassen.
local Bildart = require(script.Parent.Bildart)

local B = {} :: { [string]: Bildart.Bild }

return B
