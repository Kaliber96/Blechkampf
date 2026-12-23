--!strict
-- Gesten für die Lobby (seit R-3.1): Tasten 1 bis 8 oder die Leiste (Taste G). Drei hat jeder, die übrigen kommen mit dem Level.
-- Nur Bewegung auf den Bildschirmen, keine Wirkung im Kampf. Der Server prüft Level und Ort, bevor die anderen sie sehen (Main.server.luau),
-- die Bewegung selbst steht in client/Regung.luau. lv = Gesamtlevel (bleibt nach einem Prestige offen).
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
} :: { Geste }
G.BILD = 80 -- Bild einer Geste = 80 + Nummer (PerkBild.TEILE)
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
