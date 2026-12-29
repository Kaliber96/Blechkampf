--!strict
-- Begehbare Räume (29.12.): wo auf welcher Karte ein Haus steht, durch das man laufen kann. Gebaut wird in server/Innen.luau, die Einrichtung steht in
-- server/Innenbild1 bis 3.
--   x, y   linke obere Ecke im Kartenplan (Studs, nach dem Vergrößern in Kulisse.luau); das Haus misst LANG × BREIT
--   quer   Türen nach links und rechts (sonst nach oben und unten)
--   paar   steht rechts gespiegelt noch einmal: gleiche Wege und gleiche Deckung für beide Seiten. Häuser ohne „paar“ stehen genau auf der Mittellinie
--   bild   Name der Einrichtung
-- Wer etwas verschiebt: tests/innen.sh sagt, ob es passt (Wege gleich lang, nichts vom Kartenplan im Weg).
local ID = {}

export type Platz = { x: number, y: number, quer: boolean, paar: boolean, bild: string }

ID.LANG, ID.BREIT = 24, 18 -- außen
ID.WAND = 1
ID.HOCH = 11 -- lichte Höhe; darüber liegt das Dach
ID.DACH = 0.6
ID.TUER, ID.STURZ = 9, 9 -- Breite und Höhe der beiden Türen (Mitte der langen Seiten)
ID.FENSTER = { innen = 6.1, aussen = 10.1, unten = 3.1 } -- links und rechts jeder Tür, bis zum Sturz
ID.STIRN = { halb = 4, unten = 3.1, oben = 8 } -- das Fenster in der Wand gegenüber dem Blickfang
ID.ABSTAND = 5 -- so viel Platz bleibt rundherum: Gewürfelte Deckung, die näher steht, fällt weg
ID.VORPLATZ = 7.5 -- und so viel vor jeder Tür

local function paar(bild: string, x: number, y: number, quer: boolean): Platz return { x = x, y = y, quer = quer, paar = true, bild = bild } end
local function mitte(bild: string, y: number): Platz return { x = -1, y = y, quer = true, paar = false, bild = bild } end

ID.PLAN = {
	["Werkhalle"] = { paar("getriebe", 88.5, 19.5, true), mitte("presse", 84) },
	["Neonkreuzung"] = { paar("greifer", 76.5, 12, false), mitte("rechenkern", 51) },
	["Tempelhof"] = { paar("toepferei", 67.5, 100.5, false), mitte("sternkunde", 51) },
	["Mondbasis"] = { paar("labor", 7.5, 7.5, true), paar("mondauto", 54, 100.5, false) },
	["Gletscher"] = { paar("mammut", 36, 100.5, false), mitte("ofenstube", 51) },
	["Wüstenfort"] = { paar("webstuhl", 7.5, 60, true), mitte("brunnen", 51) },
	["Lavagrube"] = { paar("schmiede", 87, 7.5, true), mitte("glutkern", 51) },
	["Dachgarten"] = { paar("riesenblume", 46.5, 100.5, false), mitte("imkerei", 51) },
	["Containerhafen"] = { paar("fischhalle", 7.5, 7.5, true), mitte("schraube", 85.5) },
	["Kirschgarten"] = { paar("teehaus", 10.5, 52.5, false), mitte("schirme", 28.5) },
	["Kristallhöhle"] = { paar("lore", 36, 94.5, true), paar("druse", 36, 54, false) },
	["Turmarena"] = { paar("uhrwerk", 7.5, 94.5, true), mitte("windrad", 28.5), mitte("kran", 75) },
	["Polarstation"] = { paar("funkraum", 7.5, 7.5, true), mitte("schneemobil", 51) },
	["Schrottplatz"] = { paar("hebebuehne", 7.5, 91.5, false), paar("riesenkopf", 78, 54, false) },
	["Großstadt"] = { paar("waschsalon", 7.5, 7.5, true), mitte("feuerwache", 48), mitte("baeckerei", 118.5) },
	["Neon-Distrikt"] = { paar("schuhladen", 51, 88.5, false), mitte("musikladen", 19.5), mitte("nudelkueche", 129) },
	["Tempelruinen"] = { paar("wurzelhalle", 10.5, 34.5, false), paar("fossil", 9, 139.5, false) },
	["Frostfestung"] = { paar("eisbaer", 102, 82.5, false), mitte("kaminsaal", 52), mitte("schlitten", 129) },
	["Vulkankrater"] = { paar("magmapumpe", 49.5, 84, false), paar("bohrer", 10.5, 105, true) },
	["Atomsiedlung"] = { paar("fernsehzimmer", 70.5, 88.5, false), mitte("eisdiele", 13.5) },
} :: { [string]: { Platz } }

-- Wo früher gewürfelte Deckung stand, steht jetzt ein Haus: Dadurch verteilt sich die Zierde drumherum neu. Auf diesen Karten lag sie danach ungünstig
-- (zu wenige Leinen, ein Bild halb vor einem Fenster …), hier fällt der Würfel darum anders: { Zimmer hinter Fenstern, Zierde und Wandbilder, Bodenschmuck und Horizont, Wandschmuck beim Spieler }
ID.WURF = {
	["Werkhalle"] = { 0, 2, 1, 1 },
	["Neon-Distrikt"] = { 0, 3, 1, 0 },
	["Großstadt"] = { 0, 2, 1, 0 },
	["Turmarena"] = { 0, 7, 0, 0 },
	["Mondbasis"] = { 0, 3, 1, 0 },
	["Neonkreuzung"] = { 0, 2, 1, 0 },
	["Tempelhof"] = { 0, 1, 11, 0 },
	["Lavagrube"] = { 0, 0, 1, 0 },
	["Dachgarten"] = { 0, 0, 2, 0 },
	["Containerhafen"] = { 0, 4, 3, 1 },
	["Polarstation"] = { 0, 3, 0, 1 },
	["Schrottplatz"] = { 0, 1, 0, 13 },
	["Tempelruinen"] = { 0, 0, 3, 0 },
	["Frostfestung"] = { 0, 0, 1, 4 },
	["Wüstenfort"] = { 0, 0, 0, 4 },
	["Atomsiedlung"] = { 0, 0, 1, 0 },
} :: { [string]: { number } }

return ID
