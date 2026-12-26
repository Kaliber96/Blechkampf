--!strict
-- Wandrost: Wandstile der Karten Containerhafen und Schrottplatz. Mauerwerk.luau sammelt sie ein; welche Karte welchen Stil benutzt, steht in ihrem Bild
-- (BildRost.luau: mauerwerk.stil). Beispiel: Wandpolar.luau, Bausteine und Werkzeug: Wandbau.luau. Eigene Dinge als Funktion (x, y, b, h) hier hineinschreiben:
--   local function schild(x: number, y: number, b: number, h: number) local F = w.flaeche() … w.k(x, y, b, h, 0.1, farbe, stoff) end
-- Nichts ragt weiter als 0,6 Studs von der Wand ab, und zwei Platten übereinander brauchen mindestens 0,006 Studs Abstand (sonst flimmert es).
local Wandbau = require(script.Parent.Wandbau)

return function(_w: Wandbau.Werkzeug, _b: Wandbau.Bausteine): { [string]: Wandbau.Aussehen }
	return {}
end
