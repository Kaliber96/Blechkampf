--!strict
-- Zombie-Wellen: alle Zahlen je Welle (wie viele, wie stark, welche Arten, wie lange Pause, welcher Boss). Nur Rechnungen, kein Ablauf –
-- den macht Zombies.luau. So lassen sich die Kurven ohne ein Match prüfen (tests/zombies.test.luau).
-- Gedacht ist es so: 1–10 leicht (auch mit dem Blaster), bis 25 entspannt, 25–30 spannend, ab 31 bringt jeder Zehnerblock etwas Neues.
-- Gestaltet bis Welle 100, danach geht es mit allem gemischt endlos weiter.
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local Bosse = require(script.Parent.Bosse)
local Regelwerk = require(script.Parent.Rundenregeln) -- private Runden: Härte, Bosse, Startwelle (normal: ändert nichts)

local ZmWaren = require(game:GetService("ReplicatedStorage").Shared.ZmWaren) -- [B] Punkte je Abschuss
local W = {}

-- ---------- Arten ----------
-- 1 bis 4 stehen in Daten.ZOMBIE. Die neuen haben ein Skelett von dort (basis) und eigene Teile (ZombieBau.luau).
-- front: Anteil des Schadens, der von vorn durch den Schild geht (Kopf und Rücken: alles) · rudel: so viele kommen zusammen
W.ARTEN = {
	[5] = { hp = 1.15, dmg = 1.1, sc = 1, pts = 30, n = "Schildträger", basis = 1, tempo = 0.88, front = 0.35 },
	[6] = { hp = 0.5, dmg = 0.7, sc = 0.8, pts = 0, n = "Flitzer", basis = 2, tempo = 1.3, rudel = 4 },
	[7] = { hp = 0.75, dmg = 1, sc = 1, pts = 20, n = "Kettenzünder", basis = 4, tempo = 1, rudel = 3 },
	[8] = { hp = 1.1, dmg = 0.7, sc = 1, pts = 60, n = "Flicker", basis = 1, tempo = 0.85 },
} :: { [number]: any }
W.TEMPO_ART = { [2] = 1.25, [3] = 0.75 } :: { [any]: number }
function W.art(art: any): any
	return W.ARTEN[art] or D.ZOMBIE[art] or D.ZOMBIE[1]
end
function W.tempoArt(art: any): number
	return if W.ARTEN[art] then W.ARTEN[art].tempo else W.TEMPO_ART[art] or 1
end

-- ---------- Mischung ----------
-- Je Block von zehn Wellen: Anteile der Arten (der Rest sind Schlurfer) und wie der Block heißt
W.BLOCK = {
	{ n = "Aufwärmen", mix = { [2] = 0.22, [4] = 0.04 } },
	{ n = "Schrottplatz", mix = { [2] = 0.25, [4] = 0.07, [3] = 0.03 } },
	{ n = "Druck", mix = { [2] = 0.25, [4] = 0.09, [3] = 0.05 } },
	{ n = "Schildträger", mix = { [2] = 0.2, [4] = 0.08, [3] = 0.05, [5] = 0.22 } },
	{ n = "Rudel", mix = { [2] = 0.1, [4] = 0.08, [3] = 0.05, [5] = 0.1, [6] = 0.3 } },
	{ n = "Kettenzünder", mix = { [2] = 0.15, [3] = 0.06, [5] = 0.1, [6] = 0.12, [7] = 0.22 } },
	{ n = "Flicker", mix = { [2] = 0.18, [4] = 0.06, [3] = 0.07, [5] = 0.15, [8] = 0.1 } },
	{ n = "Festung", mix = { [4] = 0.08, [3] = 0.1, [5] = 0.32, [8] = 0.1 } },
	{ n = "Jagd", mix = { [2] = 0.1, [3] = 0.07, [6] = 0.35, [7] = 0.2, [8] = 0.05 } },
	{ n = "Weltuntergang", mix = { [2] = 0.12, [3] = 0.12, [5] = 0.18, [6] = 0.18, [7] = 0.15, [8] = 0.08 } },
} :: { { n: string, mix: { [number]: number } } }
-- ab welcher Welle eine Art überhaupt vorkommt
W.AB = { [2] = 2, [4] = 6, [3] = 13 } :: { [number]: number }
-- Erste Welle mit einer neuen Art: Der Satz sagt, was sie kann und was hilft
W.NEU = {
	[31] = "Neu: Schildträger. Ziel auf den Kopf oder triff sie von hinten!",
	[41] = "Neu: Flitzer. Sie kommen schnell und im Rudel!",
	[51] = "Neu: Kettenzünder. Halte Abstand – einer zündet den nächsten!",
	[61] = "Neu: Flicker. Er repariert die anderen – erledige ihn zuerst!",
} :: { [number]: string }
W.FLICKER_MAX = 3 -- so viele Flicker leben höchstens zugleich
-- Eine neue Art kommt nicht auf einen Schlag: In den ersten drei Wellen ihres Blocks nur gut ein Drittel ihres Anteils (zum Kennenlernen), ab der sechsten der ganze
W.NEUE_ART = { [4] = 5, [5] = 6, [6] = 7, [7] = 8 } :: { [number]: number } -- Block → Art
W.ANLAUF = { { 1, 0.36 }, { 3, 0.36 }, { 6, 1 } }

function W.block(r: number): number
	return math.clamp(math.floor((r - 1) / 10) + 1, 1, #W.BLOCK)
end

-- ---------- Besondere Wellen ----------
-- „regen“: nur Krabbler, doppelte Punkte (7, 17, 27 …) · „atem“: kurze Welle zum Durchatmen gleich nach einem Boss
function W.besonders(r: number): string?
	if W.bosse(r)[1] then return "boss" end
	if r % 10 == 7 then return "regen" end
	if r > 10 and W.bosse(r - 1)[1] and Bosse.fuerWelle(r - 1) then return "atem" end -- („Viele Bosse“ in privaten Runden: nur nach den gewohnten Bossen)
	return nil
end

-- ---------- Kurven ----------
-- Stützpunkte { Welle, Wert }, dazwischen gerade Linien; nach dem letzten wächst der Wert je Welle um den Faktor `danach`
local function kurve(punkte: { { number } }, r: number, danach: number?): number
	if r <= punkte[1][1] then return punkte[1][2] end
	for i = 2, #punkte do
		local a, b = punkte[i - 1], punkte[i]
		if r <= b[1] then return a[2] + (b[2] - a[2]) * (r - a[1]) / (b[1] - a[1]) end
	end
	local l = punkte[#punkte]
	return l[2] * (danach or 1) ^ (r - l[1])
end
W.kurve = kurve
-- Seit der Karte „Sperrwerk“ (Wunsch vom 26.12.2026): doppelt so viele Zombies, jeder mit halb so viel Leben. Zu zerlegen ist insgesamt gleich viel
W.ZAHL = { { 1, 8 }, { 10, 22 }, { 20, 36 }, { 30, 50 }, { 50, 64 }, { 100, 80 } }
W.HALB = 0.5 -- Leben eines Zombies als Anteil von W.LEBEN (die Bosse rechnen mit der ganzen Kurve)
W.LEBEN = { { 1, 22 }, { 10, 50 }, { 20, 110 }, { 30, 215 }, { 34, 305 }, { 40, 440 }, { 60, 1050 }, { 80, 2000 }, { 100, 3600 } }
W.TEMPO = { { 1, 8 }, { 10, 9.3 }, { 25, 11.5 }, { 30, 12.2 }, { 34, 13.4 }, { 40, 14 } }
W.HIEB = { { 1, 2 }, { 10, 3.2 }, { 20, 4.7 }, { 25, 6 }, { 30, 8 }, { 33, 9.5 }, { 36, 11 }, { 40, 14 }, { 45, 19 }, { 50, 27 }, { 60, 45 }, { 100, 85 } } -- (doppelt so viele stehen um einen herum: Darum schlägt jeder später nur etwa halb so fest wie vor dem Umbau)
W.ZUGLEICH = { { 1, 5 }, { 7, 7 }, { 10, 9 }, { 20, 15 }, { 25, 18 }, { 30, 22 }, { 33, 24 } } -- allein; mehr als 24 gibt es allein nie
W.ZUGLEICH_MAX = { allein = 24, je = 4, alle = 36 } -- je weiterem Spieler so viele mehr, höchstens „alle“ (gemessen: Rechenzeit des Servers, Teile auf dem Handy)
W.ZAHL_JE = { { 30, 0.6 }, { 40, 0.45 } } -- je weiterem Spieler so viel mehr Zombies (Anteil); später weniger, sonst dauert eine Welle zu viert über zwei Minuten
-- Mindestens so viele Sekunden liegen zwischen zwei Hieben auf denselben Spieler, egal wie viele Zombies um ihn stehen: Sonst ist in ein paar Sekunden alles vorbei,
-- wer einmal eingekreist ist. Am Anfang ist es am längsten; ab 31 wird es weniger, ab 60 schützt es nicht mehr
W.GNADE = { { 1, 0.9 }, { 10, 0.7 }, { 25, 0.4 }, { 30, 0.35 }, { 36, 0.3 }, { 45, 0.2 }, { 60, 0 } }
W.ATEM = { zahl = 0.65, zugleich = 0.6, hieb = 0.75 } -- die ruhige Welle nach einem Boss: weniger Zombies, weniger zugleich, schwächere Hiebe
W.DANACH = 1.035 -- nach Welle 100 wächst das Leben je Welle um diesen Faktor
W.LEBEN_JE = 0.12 -- je weiterem Spieler so viel mehr Leben
W.ZAHL_MAX = 200

function W.leben(r: number, np: number): number
	return W.HALB * kurve(W.LEBEN, r, W.DANACH) * (1 + W.LEBEN_JE * (np - 1))
end
-- So viele Zombies sind höchstens zugleich da: allein 24, zu zweit 28, zu dritt 32, ab vier Spielern 36 – am Anfang weniger
function W.zugleich(r: number, np: number): number
	local m = W.ZUGLEICH_MAX
	local voll = math.min(m.alle, m.allein + m.je * (np - 1))
	return math.min(voll, math.floor(kurve(W.ZUGLEICH, r) * voll / m.allein + 0.5))
end

-- Härte einer privaten Runde als Faktor auf Leben und Hiebe (auch der Bosse); im normalen Spiel 1
local function haerte(): number return Regelwerk.wert("haerte") / 100 end

-- ---------- Bosse ----------
-- Wer kommt und was er kann, steht in Bosse.luau. Private Runden: „keine“ – nie einer; „oft“ – jede dritte Welle einer, die Höhepunkte (50, 75, 100) bleiben
function W.bosse(r: number): { string }
	local l: { string } = {}
	local plan: string = Regelwerk.wert("bosse")
	if plan == "keine" then return l end
	local a, b = Bosse.fuerWelle(r)
	if plan == "oft" and not W.GROSS[r] then
		if r % 3 ~= 0 then return l end
		if not a then a = if r < 30 then "koenig" else Bosse.REIHE[r // 3 % #Bosse.REIHE + 1] end
	end
	if a then table.insert(l, a) end
	if b then table.insert(l, b) end
	return l
end
-- Leben des Bosses: Bosse.leben mal diese Kurve, je weiterem Spieler 60 % mehr. Bis Welle 50 ist es die Kurve W.LEBEN, danach wächst es langsamer:
-- Die Verstärkung der Waffen wird dann teuer, und ein Kampf soll trotzdem nicht länger als rund zwei Minuten dauern
W.BOSS_JE = 0.6
W.BOSS_LEBEN = { { 50, W.kurve(W.LEBEN, 50) }, { 75, 1100 }, { 100, 1250 } }
W.GROSS = { [50] = 1.25, [75] = 1.25, [100] = 1.15 } :: { [number]: number } -- die drei Höhepunkte halten länger durch
function W.bossLeben(id: string, r: number, np: number): number
	return haerte() * (if r <= 50 then kurve(W.LEBEN, r) else kurve(W.BOSS_LEBEN, r, 1.02)) * Bosse.leben(id, r, #W.bosse(r) > 1) * (W.GROSS[r] or 1) * (1 + W.BOSS_JE * (np - 1))
end

export type Werte = { zahl: number, leben: number, tempo: number, hieb: number, zugleich: number, besonders: string?, bosse: { string }, punkteMal: number, pause: number, gnade: number }
function W.werte(r: number, np: number): Werte
	np = math.max(1, np)
	local b = W.besonders(r)
	local zahl = kurve(W.ZAHL, r) * (1 + kurve(W.ZAHL_JE, r) * (np - 1))
	local leben, tempo, hieb, zugleich = W.leben(r, np), kurve(W.TEMPO, r), kurve(W.HIEB, r, 1.012), W.zugleich(r, np)
	leben *= haerte()
	hieb *= haerte()
	if b == "boss" then
		zahl *= 0.4
	elseif b == "atem" then
		zahl = math.min(zahl, W.ZAHL_MAX) * W.ATEM.zahl
		hieb *= W.ATEM.hieb
		zugleich = math.max(4, math.floor(zugleich * W.ATEM.zugleich + 0.5))
	elseif b == "regen" then
		zahl *= 1.25
	end
	return { zahl = math.min(W.ZAHL_MAX, math.floor(zahl + 0.5)), leben = leben, tempo = tempo, hieb = hieb, zugleich = zugleich, besonders = b, bosse = W.bosse(r),
		punkteMal = if b == "regen" then 2 else 1, pause = W.pause(r), gnade = kurve(W.GNADE, r) }
end

-- Pause vor Welle r (Sekunden): anfangs kurz, vor einem Boss Zeit zum Einkaufen. Sind alle bereit, geht es nach W.BEREIT los.
W.BEREIT = 1.5
W.VORSPRUNG = 20 -- private Runde mit späterem Anfang: mindestens so viele Sekunden zum Einkaufen vor der ersten Welle
function W.pause(r: number): number
	if r <= 1 then return 3 end
	if W.bosse(r)[1] then return 15 end
	return if r <= 10 then 6 elseif r <= 30 then 8 else 10
end

-- Art des nächsten Zombies; zufall 0 bis 1
function W.wahl(r: number, zufall: number, besonders: string?): number
	if besonders == "regen" then return 2 end
	local block = W.block(r)
	local mix = W.BLOCK[block].mix
	for art = 2, 8 do
		local a = mix[art]
		if a and r >= (W.AB[art] or 0) then
			if W.NEUE_ART[block] == art then a *= kurve(W.ANLAUF, r - (block - 1) * 10) end
			zufall -= a
			if zufall < 0 then return art end
		end
	end
	return 1
end

-- ---------- Ersatz-Akkus und Geld ----------
-- Fällt der letzte Stehende, springt ein Akku ein: Er steht an Ort und Stelle wieder auf. Alle teilen sich den Vorrat.
W.AKKU = { start = 3, max = 3, jeBoss = 1, schutz = 3, stoss = 16, sek = 1.2 } -- sek: so lange liegt man, bevor er einspringt; schutz: so lange ist man danach unverwundbar
-- Bonus für jede geschaffte Welle
function W.bonus(r: number): number return 100 + 10 * r end
local function bossLohn(l: { string }): number
	local s = 0
	for _, id in l do s += Bosse.ARTEN[id].belohnung end
	return s
end
-- Startgeld für alle, die in Welle r dazukommen: rund drei Viertel von dem, was jemand bis dahin verdient hat
W.START = 500
function W.startgeld(r: number): number
	local s = 0
	for i = 1, r - 1 do
		local w = W.werte(i, 1)
		s += (w.zahl * (95 * ZmWaren.ABSCHUSS) * w.punkteMal + W.bonus(i) + bossLohn(w.bosse)) * 0.75
	end
	return W.START + math.floor(s / 100 + 0.5) * 100
end

-- ---------- Meilensteine ----------
W.MEILEN = { 10, 20, 30, 50, 75, 100 }
function W.meilenstein(r: number): boolean return table.find(W.MEILEN, r) ~= nil end

return W
