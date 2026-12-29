--!strict
-- Zombie-Laden: Was man in einem Zombie-Match für Punkte ausbauen kann. Alles gilt nur dort und nur bis zum Ende dieses Matches.
-- Preise und Wirkung stehen nur hier: Der Server rechnet damit, Werkbank, Schmiede und Rüstung auf der Karte zeigen sie an (ZmWaren.angebot). Die Waffen selbst (Regeln.ZM_PREIS) bleiben, wie sie sind.
local L = {}

export type Ware = { id: string, n: string, d: string, max: number, preis: number, mal: number, plus: number }

-- preis = erste Stufe, jede weitere kostet mal so viel plus „plus“ Punkte mehr
L.WAREN = {
	{ id = "kraft", n = "Waffe verstärken", d = "Jede Stufe: +30 % Schaden gegen Zombies, mit jeder Waffe", max = 60, preis = 500, mal = 1.055, plus = 60 },
	{ id = "panzer", n = "Panzerung", d = "Jede Stufe: +20 Leben", max = 20, preis = 600, mal = 1.08, plus = 60 },
	{ id = "magazin", n = "Mehr Munition", d = "Jede Stufe: +15 % Magazin, schneller nachladen", max = 6, preis = 700, mal = 1.3, plus = 100 },
} :: { Ware }
L.VON = {} :: { [string]: Ware }
for _, w in L.WAREN do L.VON[w.id] = w end

L.KRAFT_JE = 0.3 -- Anteil des Waffenschadens je Stufe
L.PANZER_JE = 20 -- Leben je Stufe
L.MAGAZIN_JE = 0.15 -- Magazin je Stufe
L.LADEN_JE = 0.06 -- so viel kürzer lädt man je Stufe nach
L.REPARATUR = { grund = 200, je = 15, max = 1500 } -- Preis in Welle r: grund + je × r

local function rund(x: number): number return math.floor(x / 50 + 0.5) * 50 end

-- Preis der Stufe `stufe` (1 = die erste); nil, wenn es sie nicht gibt
function L.preis(id: string, stufe: number): number?
	local w = L.VON[id]
	if not w or stufe < 1 or stufe > w.max then return nil end
	return rund(w.preis * w.mal ^ (stufe - 1) + w.plus * (stufe - 1))
end
function L.reparatur(welle: number): number
	return math.min(L.REPARATUR.max, rund(L.REPARATUR.grund + L.REPARATUR.je * math.max(1, welle)))
end
-- Faktor auf den Schaden gegen Zombies
function L.kraft(stufe: number): number return 1 + L.KRAFT_JE * stufe end
function L.leben(stufe: number): number return 100 + L.PANZER_JE * stufe end
function L.magazin(mag: number, stufe: number): number
	return if stufe > 0 then math.max(mag + stufe, math.floor(mag * (1 + L.MAGAZIN_JE * stufe) + 0.5)) else mag -- auch das kleinste Magazin (Raketenwerfer) wächst
end
function L.nachladen(sek: number, stufe: number): number return sek * (1 - L.LADEN_JE * stufe) end

return L
