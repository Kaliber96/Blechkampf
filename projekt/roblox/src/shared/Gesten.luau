--!strict
-- Gesten (Emotes) für die Lobby: Leiste mit vier Seiten (Taste G) oder die Tasten 1 bis 8 für die Seite, die zuletzt offen war. Die Hälfte hat jeder, die übrigen kommen
-- mit dem Level. Die Nummer einer Geste steht in Spielständen und Nachrichten: neue nur hinten anhängen. Jedes Level bringt höchstens eine (beiLevel);
-- nicht auf Leveln mit Hut oder Rang und nicht auf 21 (shared/Ziele.luau nennt dort, was es sonst gibt).
-- Nur Bewegung auf den Bildschirmen, keine Wirkung im Kampf. Der Server prüft Level und Ort, bevor die anderen sie sehen (Main.server.luau),
-- die Bewegung selbst steht in client/Gestenhaltung.luau. lv = Gesamtlevel (bleibt nach einem Prestige offen).
local G = {}

export type Geste = { id: string, n: string, lv: number }
G.LISTE = {
	{ id = "winken", n = "Winken", lv = 1 },
	{ id = "tanz", n = "Tanzen", lv = 1 },
	{ id = "jubel", n = "Jubeln", lv = 1 },
	{ id = "verbeugen", n = "Verbeugen", lv = 2 },
	{ id = "robo", n = "Roboter-Tanz", lv = 13 },
	{ id = "wirbel", n = "Wirbelwind", lv = 17 },
	{ id = "gitarre", n = "Luftgitarre", lv = 23 },
	{ id = "salto", n = "Salto", lv = 28 },
	{ id = "applaus", n = "Applaus", lv = 1 },
	{ id = "salut", n = "Salutieren", lv = 1 },
	{ id = "lachen", n = "Lachen", lv = 1 },
	{ id = "stirn", n = "Oh nein!", lv = 1 },
	{ id = "sitzen", n = "Hinsetzen", lv = 1 },
	{ id = "schlafen", n = "Schlafen", lv = 1 },
	{ id = "liegestuetze", n = "Liegestütze", lv = 1 },
	{ id = "boxen", n = "Schattenboxen", lv = 1 },
	{ id = "wellen", n = "Wellen-Arme", lv = 1 },
	{ id = "hula", n = "Leuchtreifen", lv = 1 },
	{ id = "zombie", n = "Zombie-Gang", lv = 1 },
	{ id = "muskeln", n = "Muskeln", lv = 1 },
	{ id = "dj", n = "DJ-Pult", lv = 1 },
	{ id = "spagat", n = "Spagatsprung", lv = 9 },
	{ id = "gleiten", n = "Gleitschritt", lv = 11 },
	{ id = "akku", n = "Akku leer", lv = 18 },
	{ id = "karate", n = "Karate", lv = 14 },
	{ id = "schlagzeug", n = "Luftschlagzeug", lv = 26 },
	{ id = "kreisel", n = "Rückenkreisel", lv = 29 },
	{ id = "zerfallen", n = "In Einzelteilen", lv = 31 },
	{ id = "kopfstand", n = "Kopfstand", lv = 34 },
	{ id = "sieger", n = "Siegerpose", lv = 36 },
	{ id = "schweben", n = "Schweben", lv = 38 },
	{ id = "rakete", n = "Raketenstart", lv = 39 },
} :: { Geste }
G.BILD = 900 -- Bild einer Geste = 900 + Nummer (client/Gestenbild.luau; 1 bis 100 sind Teile, ab 101 Raketen)
G.PAUSE = 0.6 -- so lange wartet der Server zwischen zwei Gesten eines Spielers (Sekunden)

function G.offen(nr: number, level: number): boolean
	local g = G.LISTE[nr]
	return g ~= nil and level >= g.lv
end
-- Welche Geste bringt genau dieses Level?
function G.beiLevel(lv: number): number?
	if lv <= 1 then return nil end
	for i, g in G.LISTE do
		if g.lv == lv then return i end
	end
	return nil
end

return G
