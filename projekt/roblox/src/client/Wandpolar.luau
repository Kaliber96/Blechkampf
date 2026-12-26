--!strict
-- Wandpolar: Wandstil der Polarstation. Mauerwerk.luau sammelt ihn ein; welche Karte ihn benutzt, steht im Bild der Karte (BildPolar.luau: mauerwerk.stil).
-- Fugen und Flecken zeigt der Stoff der Wand selbst. Dazu kommt nur, was eine Kante bricht: Sockel, Schienen, Leitung, Handlauf, Türen
local Wandbau = require(script.Parent.Wandbau)

local c = Color3.fromRGB
local GANZ = 99

return function(w: Wandbau.Werkzeug, b: Wandbau.Bausteine): { [string]: Wandbau.Aussehen }
	local D = w.dinge
	local ISOLIERT, SCHNEE = c(150, 152, 150), c(206, 215, 228)
	local LEUCHTE: Wandbau.Ding = { n = "leuchte", f = b.leuchte(), b = 1.1, h = 1.6, B = 1.4, H = 2, oft = 0.7 }
	return {
		polar = {
			leitung = b.leitung({ farbe = ISOLIERT, auflage = SCHNEE, auflageStoff = Enum.Material.Snow }), zuletzt = b.handlauf(),
			welt = { linien = b.tafeln({ farbe = c(80, 95, 88) }), dinge = { D.luefter, D.schaltkasten, LEUCHTE, -- Sockel: alter graugrüner Anstrich
				{ n = "stahltuer", f = b.stahltuer({ c(104, 116, 112), c(116, 78, 64), c(100, 104, 102) }), b = 3.5, h = 6.5, B = 3.5, H = 6.5, boden = true, oft = 1.8 },
				{ n = "rohre", f = b.steigrohre({ w.farben.STAHL, c(112, 70, 54), ISOLIERT }, c(112, 54, 46)), b = 1.9, h = 4.6, B = 3, H = GANZ, oft = 0.9 } } },
			-- Holzhäuser: Bretter und Fugen zeigt der Stoff, unten sitzt schon ein Betonsockel
			haus = { linien = function() end, dinge = { LEUCHTE,
				{ n = "brennholz", f = w.malt.brennholz, b = 2.8, h = 2.6, B = 4.4, H = 2.6, boden = true, oft = 0.8 } } },
		},
	}
end
