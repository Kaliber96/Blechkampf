--!strict
-- BildRost: neues Aussehen der Karten Containerhafen und Schrottplatz. Gesammelt in Kartenbild.luau, die Felder erklärt Bildart.luau, ein Beispiel ist BildPolar.luau.
-- Eintragen als  B.Containerhafen = { anstrich = { … }, licht = { hoch = { … }, flach = { … } }, … }  – Schlüssel ist der Name der Karte in Daten.luau.
-- Solange eine Karte hier fehlt, bleibt sie, wie sie ist. Danach tools/stoffe.py laufen lassen.
local Bildart = require(script.Parent.Bildart)

local B = {} :: { [string]: Bildart.Bild }

return B
