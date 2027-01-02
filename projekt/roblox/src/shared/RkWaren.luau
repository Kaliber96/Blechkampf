--!strict
-- Raketenkrieg: alles, was man zusätzlich kaufen kann (Schritt 3). Eine Liste für Server, Bots, Aussehen und Menü.
-- Gekauft wird nur mit Schrott aus dem laufenden Match, nie mit Robux. Jede Ware hat drei Stufen. Kauf-Nummern: 100 + Platz in der Liste = kaufen,
-- 200 + Platz = ausbauen. Hängt die vier neuen Raketen an RaketenDaten.RAKETEN und die Bauten an RaketenDaten.BAUWERKE an.
-- Maße der Bauten in Studs (gr = Breite quer, Höhe, Tiefe nach vorn), bei Raketen wie in RaketenDaten in Spiel-Einheiten.
local RD: any = require(script.Parent.RaketenDaten)
local X = require(script.Parent.RkZusatz) -- zuerst: Er hängt seine Raketen vorher an
local F = require(script.Parent.RkFeld)
local D: any = require(script.Parent.Daten)

local W = {}
W.KAUF, W.AUSBAU = 100, 200
W.EILE = 0.15 -- so schnell hintereinander nimmt der Server Käufe eines Spielers an (Sekunden)

-- art: bau = steht auf einem eigenen Platz und kann zerstört werden · hof = Kasten am Kern, wirkt für das ganze Team, unzerstörbar · rakete
-- gruppe: Seite im Menü (1 Raketen, 2 Verteidigung, 3 Luftabwehr, 4 Versorgung, 5 Verbesserungen)
-- p = Preise: kaufen, auf Stufe 2, auf Stufe 3 · hp = Leben je Stufe · egal = Bots schießen nicht eigens darauf · flach = man läuft darüber
-- z = Zeilen für das Menü: Satz mit {1} (und {2}), dahinter die Zahlen je Stufe
export type Ware = { id: string, n: string, d: string, gruppe: number, art: string, p: { number }, z: { any }, max: number, hp: { number }?, gr: Vector3?, orte: { string }?, egal: boolean?, flach: boolean?, luft: number?, nr: number?, bau: number?, rk: number?, [string]: any }
local V = Vector3.new
W.LISTE = {
	-- ---------- Luftabwehr ----------
	{ id = "abfang", n = "Abfangrakete", d = "Holt große Raketen vom Himmel, lädt aber lange", gruppe = 3, art = "bau", p = { 350, 300, 450 }, max = 2, hp = { 320, 420, 520 }, gr = V(5.4, 6, 5.4), orte = { "abfang_1", "abfang_2" },
		takt = { 22, 18, 14 }, treff = { 0.7, 0.78, 0.86 }, nimmt = { 3, 4, 6 }, z = { { "Trifft {1} %, lädt {2} s", { 70, 78, 86 }, { 22, 18, 14 } } } },
	{ id = "schnellflak", n = "Flak", d = "Schießt schnell, am besten gegen viele kleine Raketen", gruppe = 3, art = "bau", p = { 200, 200, 320 }, max = 2, hp = { 280, 360, 440 }, gr = V(4.6, 5.4, 4.6), orte = { "flak_1", "flak_2" },
		takt = { 0.6, 0.5, 0.42 }, treff = { 0.15, 0.18, 0.21 }, weit = 80, z = { { "{1} Schüsse in der Minute, trifft {2} %", { 100, 120, 143 }, { 15, 18, 21 } } } },
	{ id = "kuppel", n = "Schutzkuppel", d = "Fängt Schaden an deinen Bauten ab, nicht am Kern", gruppe = 3, art = "bau", p = { 300, 250, 400 }, max = 1, hp = { 300, 400, 500 }, gr = V(4.6, 5.6, 4.6), orte = { "schild" },
		halt = { 400, 600, 800 }, laden = { 12, 18, 25 }, pause = 8, z = { { "Hält {1}, lädt {2} je Sekunde", { 400, 600, 800 }, { 12, 18, 25 } } } },
	{ id = "radar", n = "Radar", d = "Sieht die Tarnkappe früh und zeigt Gegner nahe der Basis", gruppe = 3, art = "bau", p = { 180, 150, 250 }, max = 1, hp = { 250, 340, 430 }, gr = V(5.4, 8.4, 5.4), orte = { "radar" },
		weit = { 70, 90, 110 }, takt = { 14, 11, 8 }, sek = 3, plus = { 0.05, 0.08, 0.12 }, z = { { "Umkreis {1}, alle {2} s", { 70, 90, 110 }, { 14, 11, 8 } } } },
	{ id = "taeusch", n = "Täuschziel", d = "Ein Kern aus Blech: Manche Rakete fällt darauf herein", gruppe = 3, art = "bau", p = { 200, 150, 250 }, max = 3, hp = { 400, 600, 800 }, gr = V(7.6, 6, 7.6), orte = { "taeusch_1", "taeusch_2", "taeusch_3" },
		lockt = { 0.12, 0.15, 0.18 }, z = { { "Lockt {1} % der Raketen an, Leben {2}", { 12, 15, 18 }, { 400, 600, 800 } } } },
	-- ---------- Verteidigung am Boden ----------
	{ id = "mg", n = "MG-Turm", d = "Feuert schnell auf alles, was nahe kommt", gruppe = 2, art = "bau", p = { 200, 250, 400 }, max = 2, hp = { 250, 340, 430 }, gr = V(3.8, 5.2, 3.8), orte = { "mg_turm_1", "mg_turm_2" },
		takt = { 0.2, 0.17, 0.14 }, schaden = 3, weit = { 28, 32, 36 }, z = { { "{1} Schaden je Sekunde, Umkreis {2}", { 15, 18, 21 }, { 28, 32, 36 } } } },
	{ id = "moerser", n = "Mörser", d = "Trifft weit entfernte Gegner, auch hinter Deckung", gruppe = 2, art = "bau", p = { 200, 200, 300 }, max = 2, hp = { 260, 350, 440 }, gr = V(4, 4.4, 4), orte = { "moerser_1", "moerser_2" },
		takt = { 7, 6, 5 }, schaden = { 36, 42, 48 }, von = 34, weit = 120, r = 5, warn = 1.9, z = { { "{1} Schaden, alle {2} s", { 36, 42, 48 }, { 7, 6, 5 } } } },
	{ id = "flammen", n = "Flammenwerfer-Turm", d = "Sehr stark, aber nur ganz nah", gruppe = 2, art = "bau", p = { 120, 120, 200 }, max = 2, hp = { 350, 450, 550 }, gr = V(3.4, 4.6, 3.4), orte = { "flammen_1", "flammen_2" },
		sek = { 22, 28, 34 }, weit = { 15, 17, 19 }, z = { { "{1} Schaden je Sekunde, Umkreis {2}", { 22, 28, 34 }, { 15, 17, 19 } } } },
	{ id = "sandsack", n = "Sandsäcke", d = "Deckung vor der Basis, hält Kugeln auf", gruppe = 2, art = "bau", p = { 80, 80, 120 }, max = 3, hp = { 500, 800, 1200 }, gr = V(9, 3, 2.4), orte = { "sandsack_1", "sandsack_2", "sandsack_3" }, egal = true,
		z = { { "Leben {1}", { 500, 800, 1200 } } } },
	{ id = "draht", n = "Stacheldraht", d = "Bremst Gegner und kratzt sie an", gruppe = 2, art = "bau", p = { 100, 100, 150 }, max = 3, hp = { 300, 450, 600 }, gr = V(12, 0.5, 3), orte = { "draht_1", "draht_2", "draht_3" }, egal = true, flach = true,
		sek = { 4, 6, 8 }, z = { { "{1} Schaden je Sekunde, Leben {2}", { 4, 6, 8 }, { 300, 450, 600 } } } },
	{ id = "minen", n = "Minen", d = "Gehen hoch, wenn ein Gegner darauf tritt", gruppe = 2, art = "bau", p = { 150, 150, 200 }, max = 3, hp = { 200, 240, 280 }, gr = V(10, 0.3, 10), orte = { "minen_1", "minen_2", "minen_3" }, flach = true, nah = 24,
		zahl = { 5, 6, 7 }, schaden = { 40, 48, 56 }, r = 5, tritt = 1.7, z = { { "{1} Minen, je {2} Schaden", { 5, 6, 7 }, { 40, 48, 56 } } } },
	-- ---------- Versorgung ----------
	{ id = "repstation", n = "Reparatur-Station", d = "Repariert immer den am stärksten beschädigten Bau", gruppe = 4, art = "bau", p = { 300, 250, 400 }, max = 1, hp = { 280, 370, 460 }, gr = V(4.8, 5, 4.8), orte = { "reparatur" },
		sek = { 8, 12, 16 }, z = { { "{1} Leben je Sekunde", { 8, 12, 16 } } } },
	{ id = "munition", n = "Munitionskiste", d = "Füllt dein Magazin sofort, wenn du daneben stehst", gruppe = 4, art = "bau", p = { 120, 120, 180 }, max = 2, hp = { 200, 280, 360 }, gr = V(3, 2.6, 3), orte = { "munition_vorn", "munition" },
		pause = { 20, 14, 8 }, r = 6, z = { { "Alle {1} s", { 20, 14, 8 } } } },
	{ id = "heilung", n = "Heilstation", d = "Heilt dich und dein Team im Umkreis", gruppe = 4, art = "bau", p = { 150, 150, 250 }, max = 2, hp = { 220, 300, 380 }, gr = V(3, 4, 3), orte = { "heilung", "heilung_vorn" },
		sek = { 6, 9, 12 }, r = 7, ruhe = 4, z = { { "{1} Leben je Sekunde", { 6, 9, 12 } } } },
	{ id = "drohne", n = "Aufklärungsdrohne", d = "Schwebt über dem Feld und zeigt deinem Team Gegner", gruppe = 4, art = "bau", p = { 200, 150, 250 }, max = 1, hp = { 120, 180, 240 }, gr = V(4, 1.8, 4), luft = 24, egal = true,
		dauer = { 50, 65, 80 }, weit = { 60, 75, 90 }, takt = 6, sek = 3, pause = 30, z = { { "Bleibt {1} s, Umkreis {2}", { 50, 65, 80 }, { 60, 75, 90 } } } },
	-- ---------- Verbesserungen für das ganze Team ----------
	{ id = "mauer", n = "Stärkere Mauern", d = "Alle deine Bauten halten mehr aus", gruppe = 5, art = "hof", p = { 250, 350, 500 }, max = 1, gr = V(2.6, 3, 2.6), weniger = { 0.1, 0.18, 0.25 }, z = { { "{1} % weniger Schaden an Bauten", { 10, 18, 25 } } } },
	{ id = "nachladen", n = "Schnelleres Nachladen", d = "Dein Team lädt seine Waffen schneller", gruppe = 5, art = "hof", p = { 200, 300, 450 }, max = 1, gr = V(2.6, 3, 2.6), mal = { 0.92, 0.86, 0.8 }, z = { { "Nachladen {1} % kürzer", { 8, 14, 20 } } } },
	{ id = "schrott", n = "Mehr Schrott", d = "Jeder im Team bekommt laufend mehr Schrott", gruppe = 5, art = "hof", p = { 350, 500, 700 }, max = 1, gr = V(2.6, 3, 2.6), plus = { 1, 2, 3 }, z = { { "+{1} Schrott je Sekunde für jeden", { 1, 2, 3 } } } },
	{ id = "hoflager", n = "Größeres Lager", d = "Aufgesammelte Schrotthaufen bringen mehr", gruppe = 5, art = "hof", p = { 200, 250, 350 }, max = 1, gr = V(2.6, 3, 2.6), mehr = { 0.25, 0.5, 0.75 }, z = { { "Haufen bringen {1} % mehr", { 25, 50, 75 } } } },
	-- ---------- Raketen (p: Startpreis, dann der Ausbau für alle Raketen dieser Art) ----------
	{ id = "streu", n = "Streurakete", d = "5 Sprengköpfe fächern auf und treffen verschiedene Bauten", gruppe = 1, art = "rakete", p = { 400, 200, 300 }, max = 1, mal = { 1, 1.2, 1.4 }, z = { { "Schaden {1} × 5", { 240, 288, 336 } } } },
	{ id = "bunker", n = "Bunkerbrecher", d = "Zerschlägt den stärksten Bau, am Kern nur halb so stark", gruppe = 1, art = "rakete", p = { 400, 200, 300 }, max = 1, mal = { 1, 1.2, 1.4 }, z = { { "Schaden {1}", { 700, 840, 980 } } } },
	{ id = "stoerung", n = "Störrakete", d = "Schaltet Radar, Kuppel, Täuschziele und Stationen aus", gruppe = 1, art = "rakete", p = { 200, 150, 200 }, max = 1, mal = { 1, 1.25, 1.5 }, z = { { "Wirkt {1} s", { 16, 20, 24 } } } },
	{ id = "koloss", n = "Koloss", d = "Die größte Rakete von allen. Jeder hört sie kommen", gruppe = 1, art = "rakete", p = { 2800, 500, 700 }, max = 1, mal = { 1, 1.1, 1.2 }, z = { { "Schaden {1}", { 2300, 2530, 2760 } } } },
	-- steht am Ende, damit die Kauf-Nummern darüber bleiben (im Menü bei den Verbesserungen)
	{ id = "reichweite", n = "Größere Reichweite", d = "Die Waffen deines Teams schießen weiter", gruppe = 5, art = "hof", p = { 200, 300, 450 }, max = 1, gr = V(2.6, 3, 2.6), mal = { 1.5, 2, 2.5 }, z = { { "Schüsse fliegen {1} % weiter", { 50, 100, 150 } } } },
} :: { any }

local RAKETEN: { [string]: any } = {
	streu = { dmg = 240, r = 110, T = 8, hp = 1, k = 5, abst = 0.12, streu = 0, bauten = 1 }, -- bauten: Jeder Sprengkopf sucht sich einen Bau
	bunker = { dmg = 700, r = 130, T = 9, hp = 3, bunker = 1 },
	stoerung = { dmg = 0, r = 520, T = 6, hp = 2, stoert = 16 },
	koloss = { dmg = 2300, r = 600, T = 14, hp = 9, sp = 95, lohn = 150, kernTeil = 0.6 },
}
-- Der Titan war zu stark (seit R-4.14): teurer und schwächer als in RaketenDaten. kernTeil: Mehr als diesen Anteil eines vollen Kerns nimmt ein Treffer
-- nie weg – sonst wäre bei „Alle gegen alle“ (kleine Kerne) mit einer einzigen Rakete Schluss
for _, r in RD.RAKETEN do
	if r.id == "titan" then r.p, r.dmg, r.kernTeil = 1900, 1600, 0.5 end
end

W.VON = {} :: { [string]: any } -- Kennung → Ware
W.BAU = {} :: { [number]: any } -- Nummer des Bauwerks → Ware
W.RAKETE = {} :: { [number]: any } -- Nummer der Rakete → Ware
for i, q in W.LISTE do
	q.nr = i
	W.VON[q.id] = q
	if q.art == "bau" then
		local art = X.STOER + i
		q.bau = art
		RD.BAUWERKE[art] = { id = q.id, n = q.n, p = q.p[1], hp = q.hp[1], max = q.max, w = math.min(q.gr.X, 8) * D.MASS, h = q.gr.Y * D.MASS, gr = q.gr, d = q.d, egal = q.egal, flach = q.flach, luft = q.luft, nah = q.nah, ware = i }
		if q.id == "sandsack" or q.id == "draht" then RD.BAUWERKE[art].w = 5 * D.MASS end -- lang und schmal: im Mittel so groß
		RD.STUFEN[art] = { p = { q.p[2], q.p[3] }, hp = q.hp }
		W.BAU[art] = q
	elseif q.art == "rakete" then
		local nr = 0
		for j, r in RD.RAKETEN do if r.id == q.id then nr = j end end
		if nr == 0 then
			local r = RAKETEN[q.id]
			r.id, r.n, r.d, r.p, r.ware = q.id, q.n, q.d, q.p[1], i
			table.insert(RD.RAKETEN, r)
			nr = #RD.RAKETEN
			X.NEU[q.id] = nr -- gibt es nur mit „Extras“
		end
		q.rk = nr
		W.RAKETE[nr] = q
	end
end

-- Mit welcher Kauf-Nummer startet man diese Rakete?
function W.nummer(rakete: number): number
	local q = W.RAKETE[rakete]
	return if q then W.KAUF + q.nr else 4 + rakete
end
-- Die Zeile fürs Menü auf dieser Stufe
function W.zeile(q: any, stufe: number): string
	local z = q.z[1]
	local function zahl(v: number): string return (string.gsub(tostring(v), "%.", ",")) end
	local t = string.gsub(z[1], "{1}", zahl(z[2][stufe]))
	if z[3] then t = string.gsub(t, "{2}", zahl(z[3][stufe])) end
	return t
end

-- Wo liegt die i-te von n Minen eines Feldes? Eine in der Mitte, die anderen im Kreis
function W.mineOrt(i: number, n: number): Vector3
	if i == 1 then return Vector3.zero end
	local w = (i - 2) / (n - 1) * 2 * math.pi + 0.5
	return Vector3.new(math.cos(w) * 3.9, 0, math.sin(w) * 3.9)
end

-- ---------- Plätze ----------
-- Wo steht der j-te Bau dieser Ware auf dieser Seite? quer: Der Platz liegt längs statt quer (Breite und Tiefe tauschen)
function W.ort(q: any, j: number, seite: number): (Vector3?, boolean)
	if q.luft then -- die Drohne schwebt über der Hälfte der Gegner
		return Vector3.new(if seite == 0 then 70 else -70, q.luft, -12), false
	end
	local such = (q.orte :: { string })[j] .. (if seite == 0 then "_rot" else "_blau")
	for _, p in F.PLAETZE do
		-- gr.X zeigt im Modell quer zur Blickrichtung, die Basen schauen entlang x: Die Breite liegt also in z, wenn der Platz tief ist
		if p.id == such then return Vector3.new(p.x, p.y, p.z), p.b > p.t end
	end
	return nil, false
end
-- Die fünf Kästen am Kern (Verbesserungen): dicht an seinen Seitenwänden, so bleibt kein Spalt
W.HOF = { mauer = { -3.6, -1 }, nachladen = { 3.6, -1 }, schrott = { -3.6, 1 }, hoflager = { 3.6, 1 }, reichweite = { 0, 1 } } :: { [string]: { number } }
function W.hofOrt(q: any, kern: Vector3): Vector3
	local o = W.HOF[q.id]
	local halb = RD.KERNBREITE / D.MASS / 2
	return Vector3.new(kern.X + o[1], 0, kern.Z + o[2] * (halb + q.gr.Z / 2))
end

return W
