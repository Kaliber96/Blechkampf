--!strict
-- Raketenkrieg: was über die erzeugte Datei RaketenDaten hinausgeht (neue Raketen, Störsender, Zahlen der Ereignisse). Neue Raketen hängt dieses Modul
-- hinten an RaketenDaten.RAKETEN an (Kauf-Nummern 15 bis 17). Regelfelder.luau lädt es als Erstes, damit Server und Spieler dieselbe Liste sehen.
-- Längen bei den Raketen und Bauwerken in Spiel-Einheiten (16 = 1 Stud) wie dort, alles andere in Studs und Sekunden.
local RD: any = require(script.Parent.RaketenDaten)
local F = require(script.Parent.RkFeld) -- stellt Größe, Basen und Plätze der Karte um

local X = {}

-- ---------- Neue Raketen und Bauten ----------
X.RAKETEN = {
	{ id = "bohrer", n = "Bohrer", p = 700, dmg = 500, r = 160, T = 9, hp = 3, bohrt = 1, d = "Geht durch den Schild, direkt in den Kern" },
	{ id = "nebel", n = "Nebelwerfer", p = 250, dmg = 0, r = 420, T = 6, hp = 2, nebel = 12, d = "12 s Rauch: Türme blind, Abwehr trifft halb so oft" },
	{ id = "doppel", n = "Zwilling", p = 800, dmg = 420, r = 280, T = 8, hp = 2, k = 2, streu = 0, abst = 2, d = "Zwei Sprengköpfe auf dieselbe Stelle, 2 s nacheinander" },
} :: { any }
X.NEU = {} :: { [string]: number } -- Kennung → Nummer in RaketenDaten.RAKETEN; diese drei gibt es nur mit „Extras“
for _, q in X.RAKETEN do
	local da = 0
	for i, r in RD.RAKETEN do
		if r.id == q.id then da = i end
	end
	if da == 0 then
		table.insert(RD.RAKETEN, q)
		da = #RD.RAKETEN
	end
	X.NEU[q.id] = da
end

X.STOER = 6 -- Art des Störsenders (5 ist die Reparatur). Er hat seinen eigenen Platz neben dem Raketenlager
RD.BAUWERKE[X.STOER] = RD.BAUWERKE[X.STOER] or { id = "stoer", n = "Störsender", p = 400, hp = 350, max = 1, w = 64, h = 208, d = "Raketen auf deine Basis brauchen 2 s länger" }
RD.STUFEN[X.STOER] = RD.STUFEN[X.STOER] or { p = {}, hp = { 350, 350, 350 } }
X.STOER_SEK = 2
X.STOER_ORT = F.STOER -- in der linken Basis (Studs, Kartenmitte = 0/0); die rechte hat den gespiegelten Ort
-- Kauf-Nummern (30 bis 59 gehören dem Zusatz)
X.KAUF = { stoer = 30, netz = 31 }
X.NETZ = { p = 200, bis = 800, pause = 60 } -- fängt die nächste Rakete bis zu diesem Schaden

-- ---------- Wetter ----------
X.WETTER_AB = { 0.21, 0.46, 0.71 } -- Anteile der Spielzeit
X.WETTER_KURZ = { 0.3, 0.65 } -- unter drei Minuten nur zwei
X.WARNEN = 10
X.WETTER = {
	sturm = { sek = 30, sicht = 90, turm = 0.6, abwehr = 0.7 },
	strom = { sek = 24, takt = 4, warn = 2, r = 10, still = 6, lahm = 2 },
	regen = { sek = 25, zahl = 10, v = { 80, 120 }, warn = 1.5, r = 3, schaden = 5, weit = 62 },
} :: { [string]: any }
X.WETTER_NAMEN = { sturm = "Sandsturm", strom = "EMP-Gewitter", regen = "Schrottregen" } :: { [string]: string }

-- ---------- Versorgungskiste ----------
X.KISTE = { ab = 60, takt = 75, ansage = 8, fall = 4, sek = 4, r = 6.5, bleibt = 45, b = 5, h = 3.6,
	schrott = 120, schild = 500, schildSek = 40, halb = 500, -- halb: so viel spart die nächste Rakete höchstens
	orte = F.KISTEN }
X.KISTE_NAMEN = { schrott = "120 Schrott für jeden", schild = "500 Schild für den Kern", halb = "Nächste Rakete zum halben Preis" } :: { [string]: string }

-- ---------- Funkturm ----------
X.FUNK = { rabatt = 0.9, takt = 20, weit = 90, sek = 5, hoechstens = 5 }

-- ---------- Basis-Stufen ----------
X.STUFE = { 2500, 6000 } -- so viel Schrott hat das Team dafür ausgegeben; je Stufe +1 Schrott je Sekunde

-- ---------- Kommando ----------
X.KOM = {
	laden = 45, erst = 20,
	{ id = "duese", n = "Sprungdüse", d = "Ein weiter Satz nach vorn – auch über Mauern", weit = 28, hoch = 8 },
	{ id = "feld", n = "Reparaturfeld", d = "5 s lang heilen Bauwerke und Mitspieler im Kreis", r = 10, sek = 5, bau = 60, leute = 15 },
	{ id = "blick", n = "Aufklärer", d = "Zeigt deinem Team Gegner im Umkreis, 6 s lang", weit = 60, sek = 6 },
} :: any

-- ---------- Aufholhilfe und Überstunde ----------
X.NOT = { ab = 0.25, aus = 0.15, plus = 4, wieder = 4 }
X.UEBER = { bis = 0.10, sek = 60, mal = 1.5 }

-- Zeiten der Wetter für ein Match dieser Länge (Sekunden seit Beginn)
function X.wetterZeiten(zeit: number): { number }
	local l = {}
	if zeit <= 0 then return l end
	for _, a in if zeit < 180 then X.WETTER_KURZ else X.WETTER_AB do table.insert(l, a * zeit) end
	return l
end
-- Fluchtweg: So weit darf ein Warnkreis höchstens reichen, damit man ihn gehend noch verlässt (entwurf.md, Teil 0)
function X.fluchtWeit(warn: number): number
	return 12.5 * (warn - 0.5)
end

return X
