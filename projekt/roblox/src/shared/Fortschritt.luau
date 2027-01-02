--!strict
-- Fortschritt wie im Browser-Spiel: Belohnung am Matchende, Medaillen, Tages- und Wochenaufgaben, Kisten, Blech-Pass, Prestige.
-- Reine Rechenregeln ohne Roblox-Befehle – damit lassen sie sich außerhalb von Roblox prüfen (tests/regeln.test.luau).
local D: any = require(script.Parent.Daten)
local FD: any = require(script.Parent.FortschrittDaten)
local MD: any = require(script.Parent.ModellDaten)
local Zier = require(script.Parent.Zier)
local Passmonat = require(script.Parent.Passmonat) -- hängt die mythischen Skins an D.SKINS

local F = {}
F.D = FD
F.MD = MD

-- ---------- Die mythischen Skins am Ende des Pass+ (seit 24.12., ab Februar 2027 jeden Monat ein anderer) ----------
-- Der Monatsplan, die Skins und die Teile dazu stehen in Passmonat.luau. Hier nur der erste, der Drachenfürst.
F.PASS_SKIN = 54
F.passSkin, F.passDanach, F.passGezeigt, F.PASS_ERSTER, F.PASS_MITTE = Passmonat.skin, Passmonat.danach, Passmonat.gezeigt, Passmonat.ERSTER, Passmonat.STUFE_FREI
F.PASS_TEILE, F.passTeile = Passmonat.LISTE, Passmonat.teile
FD.PASS_PLUS[FD.PASS.stufen] = Passmonat.lohn("p", FD.PASS.stufen, Passmonat.ERSTER)

local function runden(x: number): number
	return math.floor(x + 0.5)
end

-- ---------- Auswahl der Aufgaben (dieselbe Rechnung wie qPick/wPick im Spiel) ----------
-- Multiplikation zweier Zahlen auf 32 Bit (wie Math.imul … >>>0)
local function mal32(a: number, b: number): number
	local tief, hoch = a % 65536, math.floor(a / 65536)
	return (tief * b + ((hoch * b) % 65536) * 65536) % 4294967296
end
local function streu(text: string): number
	local h = 2166136261
	for i = 1, #text do
		h = mal32(bit32.bxor(h, string.byte(text, i)), 16777619)
	end
	return h
end
local function zufallAus(s: number): () -> number
	return function(): number
		s = (s * 1664525 + 1013904223) % 4294967296
		return s / 4294967296
	end
end
F.streu, F.zufallAus = streu, zufallAus

local function mischung(stufe: number, durchgang: number, liste: { any }, marke: string): { number }
	local L = {}
	for i, q in liste do
		if q.t == stufe then table.insert(L, i - 1) end
	end
	local r = zufallAus(streu(marke .. stufe .. "-" .. string.format("%d", durchgang)))
	for a = #L - 1, 1, -1 do
		local b = math.floor(r() * (a + 1))
		L[a + 1], L[b + 1] = L[b + 1], L[a + 1]
	end
	return L
end
-- Reihenfolge eines Durchgangs; die erste Aufgabe darf nicht die letzte des vorigen sein (sonst käme sie zweimal hintereinander)
local function durchgang(stufe: number, nr: number, liste: { any }, marke: string): { number }
	local L, P = mischung(stufe, nr, liste, marke), mischung(stufe, nr - 1, liste, marke)
	if #L > 1 and L[1] == P[#P] then L[1], L[2] = L[2], L[1] end
	return L
end
-- Je Stufe (leicht, mittel, schwer) eine Aufgabe. Ergebnis: Stellen in der Liste, ab 0 gezählt wie im Spiel.
function F.ziehen(nr: number, liste: { any }, marke: string): { number }
	local ids = {}
	for stufe = 0, 2 do
		local n = 0
		for _, q in liste do
			if q.t == stufe then n += 1 end
		end
		if n > 0 then table.insert(ids, durchgang(stufe, math.floor(nr / n), liste, marke)[nr % n + 1]) end
	end
	return ids
end
-- Zombies: So viele überstandene Wellen verlangen die beiden Aufgaben „zm8“ (im Browser-Spiel 8). Welle 10 ist der erste Boss: Wer ihn übersteht, zählt für die Kiste
-- nach dem Match wie ein Sieger. Das dauert rund so lange wie ein Deathmatch.
F.ZM_AUFGABE = 10
for _, l in { FD.TAGES, FD.WOCHEN } do
	for _, q in l do
		if q.k == "zm8" then q.n = string.gsub(q.n, "8 Zombie", F.ZM_AUFGABE .. " Zombie") end
	end
end
-- Aufgaben für den Raketenkrieg (im Browser-Spiel gibt es keine). Immer hinten anhängen: Der Spielstand merkt sich die Stelle in der Liste.
table.insert(FD.TAGES, { t = 1, k = "m_rak", v = 2, n = "Spiele 2 Matches Raketenkrieg", tk = 350, c = 70 })
table.insert(FD.WOCHEN, { t = 1, k = "m_rak", v = 3, n = "Spiele 3 Matches Raketenkrieg", tk = 2000, c = 1200 })
table.insert(FD.WOCHEN, { t = 2, k = "w_rak", v = 3, n = "Gewinne 3 Matches Raketenkrieg", tk = 3500, c = 2400 })
function F.tagesAufgaben(tag: number): { number }
	return F.ziehen(tag, FD.TAGES, "quest")
end
function F.wochenAufgaben(woche: number): { number }
	return F.ziehen(woche, FD.WOCHEN, "woche")
end
-- Woche als fortlaufende Zahl, Wechsel am Montag (der 5.1.1970 war ein Montag)
function F.wocheNr(tag: number): number
	return math.floor((tag + 3) / 7)
end

-- ---------- Belohnung am Matchende (awardMatch) ----------
function F.zmRunden(r: number): number
	r = math.max(0, math.floor(r))
	return 10 * r + r * (r + 1) // 4 -- Welle n bringt rund 10 + n / 2 (im Browser-Spiel 35 + 2 n: Dort dauerte eine Welle viel länger)
end
-- Entkommen nach Welle r: so viele XP und Coins gibt es fest dazu (außerdem zählt das ganze Match doppelt, siehe Spielstand.abrechnen)
function F.fluchtLohn(r: number): (number, number)
	local n = math.clamp(r, 20, 100) - 20
	return 250 + 20 * n, 300 + 30 * n
end
-- Medaille 1 Bronze … 4 Platin aus der Leistung je Minute
F.ZM_MEDAILLE = { 10, 20, 30 } -- Silber, Gold, Platin ab so vielen Wellen
function F.medaille(modus: string, leistung: number, wellen: number?): number
	local M = FD.MEDAILLE
	if modus == "zm" and wellen then -- Zombies: Es zählt, wie weit man kommt (Wellen, die man selbst überstanden hat)
		local n = 1
		for i, w in F.ZM_MEDAILLE do if wellen >= w then n = i + 1 end end
		return n
	end
	local T = if modus == "zm" or modus == "rk" then M.grenzeZm else M.grenze
	return if leistung >= T[3] then 4 elseif leistung >= T[2] then 3 elseif leistung >= T[1] then 2 else 1
end
F.MIN_SEK_ENDE = 20 -- endet das Match von selbst (st.ende), zählt es schon ab hier; wer selbst geht, braucht FD.MIN_SEK
-- Faktor je Spielart auf alle XP: Vorher brachte Blitz je Minute viermal so viel wie Zombies zu acht. In Zombies zählt jeder weitere Mitspieler dazu,
-- weil sich alle dieselben Gegner teilen.
F.MODUS_XP = { gg = 1.2, bz = 0.8, kl = 1.4, rk = 1.2, zm = 1 } :: { [string]: number }
F.ZM_JE_MENSCH = 0.1
-- Zombies fallen in Massen, und ein Match dauert, solange man steht: kleine Beträge je Zombie und Welle, damit eine Minute hier nicht mehr bringt als im Deathmatch.
-- hoechstens: Deckel für Abschüsse, Köpfe, Schaden und Wellen zusammen, je Minute Spielzeit (ein starker Spieler mit voll verstärkter Waffe räumt sonst alles ab)
-- (Seit dem 26.12. kommen doppelt so viele Zombies mit halb so viel Leben: Darum zählt jeder halb so viel wie vorher, je Minute bleibt es gleich.)
F.ZM_XP = { k = 1, hs = 0.5, schaden = 0.5, hoechstens = 90 }
-- Was davon für die gemeinsamen Zähler gilt (Abschüsse, Kopfschüsse, Schaden: Erfolge, Aufgaben, Wochenrangliste): höchstens so viel je Minute Spielzeit.
-- So viel schaffte man hier auch, als die Zombies noch zäh waren. Der Zombie-Zähler (zmK) nimmt alle.
F.ZM_JE_MIN = { k = 8, hs = 2, d = 1000 }
function F.zmZaehlt(k: number, hs: number, d: number, sek: number): (number, number, number)
	local min = math.max(1, sek / 60)
	return math.min(k, math.floor(F.ZM_JE_MIN.k * min)), math.min(hs, math.floor(F.ZM_JE_MIN.hs * min)), math.min(d, math.floor(F.ZM_JE_MIN.d * min))
end
F.PLATZ_XP = { [2] = 75, [3] = 40 } :: { [number]: number } -- Platz 2 und 3 in Spielarten ohne Teams, nur mit echten Mitspielern
-- st = { modus, k Abschüsse, d Schaden, hs Kopfschüsse, bs beste Serie, t Sekunden, sieg, r Zombie-Runden bzw. Rundensiege (Klassik),
--        online (ein zweiter echter Spieler war dabei), menschen (so viele echte Spieler), platz (Platz in der Tafel, nur ohne Teams), rk = { rl gestartet, rs abgefangen, cd Basis-Schaden, bk Bauwerke, tw Sekunden am Funkturm } }
function F.belohnung(st: any): any
	local zm, rk = st.modus == "zm", st.rk
	local k, d, hs, bs, r = st.k or 0, st.d or 0, st.hs or 0, st.bs or 0, st.r or 0
	local sek = math.max(0, st.t or 0)
	local min = sek / 60
	local ziel = if rk then (rk.rl or 0) + (rk.rs or 0) + (rk.bk or 0) + (if (rk.cd or 0) >= 50 then 1 else 0) else 0
	local zaehlt = sek >= (if st.ende then F.MIN_SEK_ENDE else FD.MIN_SEK) and (k > 0 or d >= 100 or ziel > 0 or (zm and r > 0))
	local mult, cf = if st.online then 1.5 else 1, if st.online then 1 else FD.ALLEIN
	local teile: { { any } } = {}
	local zeitXp = if zaehlt then runden(math.min(20, min) * 12) else 0
	if zeitXp > 0 then table.insert(teile, { string.format("Einsatzzeit %d:%02d", math.floor(sek / 60), math.floor(sek % 60)), zeitXp }) end
	table.insert(teile, { "Abschüsse ×" .. k, k * (if zm then F.ZM_XP.k else 25) })
	if hs > 0 then table.insert(teile, { "Kopfschüsse ×" .. hs, runden(hs * (if zm then F.ZM_XP.hs else 15)) }) end
	if zm then
		table.insert(teile, { "Überlebte Runden ×" .. r, F.zmRunden(r) })
	else
		table.insert(teile, { "Rundensiege ×" .. r, r * 35 })
	end
	table.insert(teile, { "Schaden " .. runden(d), runden(if zm then math.min(d / 80, k * F.ZM_XP.schaden) else d / 12) })
	if rk then
		if (rk.rl or 0) >= 1 then table.insert(teile, { "Raketen gestartet ×" .. rk.rl, math.min(rk.rl, 20) * 12 }) end
		if (rk.rs or 0) >= 1 then table.insert(teile, { "Raketen abgefangen ×" .. rk.rs, math.min(rk.rs, 30) * 15 }) end
		if (rk.cd or 0) >= 1 then table.insert(teile, { "Basis-Schaden " .. runden(rk.cd), runden(math.min(rk.cd, 6000) / 8) }) end
		if (rk.bk or 0) >= 1 then table.insert(teile, { "Bauwerke zerstört ×" .. rk.bk, math.min(rk.bk, 25) * 30 }) end
		if (rk.tw or 0) >= 1 then table.insert(teile, { "Funkturm gehalten " .. math.floor(rk.tw) .. " s", runden(math.min(rk.tw, 180) * 1.5) }) end
	end
	if not zm and bs >= 3 then table.insert(teile, { "Beste Serie: " .. bs, math.min(200, (bs - 2) * 20) }) end
	if st.sieg and zaehlt then table.insert(teile, { "Matchsieg", runden(150 * math.clamp(min / 3, 0.4, 1)) }) end
	if not st.sieg and st.online and zaehlt and F.PLATZ_XP[st.platz or 0] then table.insert(teile, { "Platz " .. st.platz, F.PLATZ_XP[st.platz] }) end
	local f = (F.MODUS_XP[st.modus or "dm"] or 1) + (if zm then F.ZM_JE_MENSCH * math.max(0, (st.menschen or 1) - 1) else 0)
	if zm and sek > 0 then
		local summe = 0
		for _, t in teile do summe += t[2] end
		local darf = F.ZM_XP.hoechstens * min + zeitXp
		if summe * f > darf * math.max(1, f) then f = darf * math.max(1, f) / summe end
	end
	if f ~= 1 then
		for _, t in teile do t[2] = runden(t[2] * f) end
		zeitXp = runden(zeitXp * f)
	end
	local roh = 0
	for i = #teile, 1, -1 do
		if teile[i][2] == 0 and i > 1 then table.remove(teile, i) else roh += teile[i][2] end
	end
	local leistung = runden((roh - zeitXp) / math.max(2, min))
	local med = if zaehlt then F.medaille(st.modus or "dm", leistung, r) else 0
	local xp = runden(roh * mult)
	local coins = if zaehlt then runden((xp * 0.35 + (if st.sieg then 40 else 10)) * FD.COINF * cf * (1 + (FD.MEDAILLE.bonus[med] or 0))) else 0
	return { xp = xp, coins = coins, zaehlt = zaehlt, teile = teile, medaille = med, leistung = leistung, punkte = runden(xp * FD.PASS.anteil), cf = cf }
end
-- XP über dem Level-Deckel werden zu Coins
function F.ueberlauf(xp: number, cf: number): number
	return if xp > 0 then math.max(1, runden(xp * 0.1 * FD.COINF * cf)) else 0
end
function F.levelCoins(l: number, cf: number): number
	return runden((50 + l * 10) * FD.COINF * cf)
end
-- Level-Straße (nur in der Roblox-Fassung): Die Coins aus dem Browser-Spiel sind für die Preise im Arsenal viel zu wenig – das
-- Level für eine Waffe war nach Minuten da, ihre Coins erst nach Stunden (siehe tools/fortschritt-rechnen.luau). Darum bringt jedes
-- Level ein Paket Coins dazu, und auch auf den Fünfer-Stufen ohne eigene Kiste liegt eine.
F.LEVEL_PAKET = { fest = 100, je = 20 }
-- Die Coins eines Matches wachsen mit dem Level (+1 % je Level, höchstens bis Level 100): Sonst stünden auf Level 100 dieselben 22 Coins wie am Anfang
F.LEVEL_LOHN = 0.01
function F.matchCoins(coins: number, level: number): number
	return runden(coins * (1 + F.LEVEL_LOHN * level))
end
F.LEVEL_MEHR = { [5] = "b", [15] = "b", [35] = "g", [45] = "g", [55] = "g", [65] = "g", [85] = "m", [95] = "m" } :: { [number]: string }
-- Auf diesen Leveln liegt ein geschenkter Hut: Sie brachten sonst nur Coins oder etwas, das man sich noch lange nicht leisten kann
F.HUT_LEVEL = { [7] = true, [12] = true, [16] = true, [19] = true, [24] = true, [27] = true, [33] = true, [37] = true } :: { [number]: boolean }
export type LevelLohn = { c: number, b: string?, g: number?, skin: boolean, hut: boolean }
-- Alles, was dieses Level bringt (dieselbe Rechnung für Gutschrift und Anzeige): Coins, Kiste, Juwelen, Skin geschenkt
function F.levelLohn(l: number, cf: number): LevelLohn
	local m = FD.LEVEL_KISTE[l]
	return { c = F.levelCoins(l, cf) + F.LEVEL_PAKET.fest + F.LEVEL_PAKET.je * l, b = if m then m.b else F.LEVEL_MEHR[l], g = if m then m.g else nil, skin = l % 5 == 0, hut = F.HUT_LEVEL[l] == true }
end
-- Vorschuss: 40 % vom Paket des nächsten Levels fließen schon unterwegs, anteilig mit den XP nach jedem Match. Beim Aufstieg kommt der
-- Rest (Paket minus Vorschuss, siehe p.fl im Spielstand) – die Summe je Level bleibt gleich.
F.LEVEL_VORSCHUSS = 0.4
-- l = das Level, auf das man gerade zugeht; anteil = Weg dorthin (0 bis 1). So viel Vorschuss ist bis dahin insgesamt geflossen.
function F.levelVorschuss(l: number, anteil: number): number
	if l > #D.XP or not (anteil > 0) then return 0 end -- auf dem Höchstlevel gibt es kein nächstes Paket
	return math.floor((F.LEVEL_PAKET.fest + F.LEVEL_PAKET.je * l) * F.LEVEL_VORSCHUSS * math.min(1, anteil) + 1e-6)
end
-- Was in einem Match dazukommt: vom Weg `vor` bis zum Weg `nach` (beide im selben Level)
function F.levelFluss(l: number, vor: number, nach: number): number
	return math.max(0, F.levelVorschuss(l, nach) - F.levelVorschuss(l, vor))
end

-- ---------- Waffen-Meisterschaft (nur in der Roblox-Fassung) ----------
-- Jede Waffe zählt ihre eigenen Abschüsse, in jeder Spielart. Jede Stufe bringt einmal Coins (ab Gold auch eine Kiste) und einen Lack für
-- genau diese Waffe – reines Aussehen, die Werte der Waffe ändern sich nie. ab = Abschüsse insgesamt
F.MEISTER = {
	{ n = "Bronze", ab = 5, c = 150 },
	{ n = "Silber", ab = 25, c = 450 },
	{ n = "Gold", ab = 75, c = 1200, b = "b" },
	{ n = "Rubin", ab = 200, c = 2500, b = "g" },
	{ n = "Obsidian", ab = 450, c = 4000, b = "m" },
	{ n = "Plasma", ab = 1000, c = 8000, b = "m" },
} :: { { n: string, ab: number, c: number, b: string? } }
F.MEISTER_ZOMBIE = 0.0625 -- Zombies kommen in Massen (rund 25 je Minute): sechzehn zählen wie ein Gegner
-- Erreichte Stufe (0 = noch keine)
function F.meisterStufe(zahl: number): number
	local s = 0
	for i, m in F.MEISTER do
		if zahl >= m.ab then s = i end
	end
	return s
end
-- Der Weg zur nächsten Stufe; nil, wenn alle geschafft sind
function F.meisterWeg(zahl: number): { nr: number, n: string, ab: number, fehlt: number, anteil: number }?
	local nr = F.meisterStufe(zahl) + 1
	local m = F.MEISTER[nr]
	if not m then return nil end
	return { nr = nr, n = m.n, ab = m.ab, fehlt = math.max(1, math.ceil(m.ab - zahl)), anteil = math.clamp(zahl / m.ab, 0, 1) }
end
function F.meisterLohn(nr: number): string
	local m = F.MEISTER[nr]
	return F.punkte(m.c) .. " Coins" .. (if m.b then " + " .. FD.KISTEN[m.b].n else "")
end
-- Welcher Lack ist zu sehen? wahl = vom Spieler gewählt (0 = Original, nil = immer der beste)
function F.lack(zahl: number, wahl: any): number
	local s = F.meisterStufe(zahl)
	return if type(wahl) == "number" and wahl == wahl then math.clamp(math.floor(wahl), 0, s) else s
end
function F.meisterSumme(mw: { [string]: number }): number
	local s = 0
	for _, zahl in mw do s += F.meisterStufe(zahl) end
	return s
end
F.GROSSE_KISTE = 10
-- Kiste am Matchende: Chance auf eine Blechkiste; jedes 10. gewertete Match eine Große Kiste. Lange Matches (sek): ab 3 Minuten wächst die
-- Chance mit der Spielzeit, höchstens auf das Dreifache.
-- Matches unter FD.MIN_SEK (sie zählen seit R-3.5, wenn sie bis zum Ende gespielt sind) rücken hier nicht vor: Sonst brächten absichtlich
-- verlorene Zombie-Matches von 20 Sekunden eine Große Kiste nach der anderen
function F.kistenMatches(st: any): number return math.max(0, (tonumber(st.matches) or 0) - (tonumber(st.kurz) or 0)) end
function F.matchKiste(online: boolean, sieg: boolean, matches: number, zufall: number, sek: number?): string?
	local kiste: string? = nil
	local grund = if online then (if sieg then 1 else 0.35) else (if sieg then 0.4 else 0.1)
	if zufall < grund * math.clamp((sek or 0) / 180, 1, 3) then kiste = "b" end
	if matches % F.GROSSE_KISTE == 0 and (sek or FD.MIN_SEK) >= FD.MIN_SEK then kiste = "g" end
	return kiste
end

-- ---------- Skins als Teile für Kisten ----------
function F.skinSelten(i: number): string
	return FD.SKIN_SELTEN[i + 1] or ""
end
function F.skinPreis(i: number): number
	return FD.SKIN_PREIS[i + 1] or 0
end
-- Prestige-Skin der Stufe k (die zehn letzten Skins der Liste, je Stufe einer)
function F.prestigeSkin(k: number): number?
	local n = 0
	for i0, s in D.SKINS do
		if s.bp then
			n += 1
			if n == k then return i0 - 1 end
		end
	end
	return nil
end

-- ---------- Drachentruhe (seit 24.12., nur in der Roblox-Fassung) und Farben der Kisten ----------
-- Alle Kisten vom Gewöhnlichen zum Mythischen. Diese Reihe benutzen Menü, Spielstand und Besitzer-Menü; auch die Nummern der Kleinbilder folgen ihr.
F.KISTEN_ARTEN = { "b", "g", "m", "t", "d" }
-- Drachentruhe = alles aus der Titan-Kiste (ein legendäres Teil sicher, 10 Plätze, Juwelen) und dazu eine sichere mythische Aura, die noch fehlt.
-- Darum der Preis: Titan-Kiste 50.000 Coins + eine mythische Aura im Schnitt 40.000 Coins (einzeln 30.000 bis 50.000) = 90.000 Coins.
-- ersatz: Wer schon alle mythischen Auren hat, bekommt statt der Aura so viele Juwelen – den Wert der günstigsten (30.000 Coins). Mehr darf es nicht sein:
-- Mit den Juwelen für fehlende Teile käme sonst fast der ganze Kaufpreis zurück (Rechnung in tests/regeln.test.luau).
F.DRACHE = { coin = 90000, gem = 400, ersatz = 150 }
FD.KISTEN.d = table.clone(FD.KISTEN.t)
FD.KISTEN.d.n = "Drachentruhe"
FD.KISTEN_TEIL.d, FD.KISTEN_PUNKTE.d, FD.KISTEN_JUWEL.d = FD.KISTEN_TEIL.t, FD.KISTEN_PUNKTE.t, FD.KISTEN_JUWEL.t
-- Farbe und Seltenheit jeder Kiste: dieselben Farben wie bei Skins und Hüten (FortschrittDaten wird erzeugt, darum hier). „m“ ist das Rot aus Werk.seltenFarbe.
F.KISTEN_SELTEN = { b = "c", g = "r", m = "e", t = "l", d = "m" } :: { [string]: string }
for art, farbe in { b = "#a7b4c9", g = "#3ab0ff", m = "#b46bff", t = "#ffb02e", d = "#ff2036" } :: { [string]: string } do FD.KISTEN[art].c1 = farbe end
-- in diesen Kisten steckt ein legendäres Teil sicher, nie etwas Gewöhnliches, und für fehlende Teile gibt es Juwelen
local GROSSE_ART: { [string]: boolean } = { t = true, d = true }

-- ---------- Kisten (boxItem, boxTop, boxRoll) ----------
local RANG = { c = 0, u = 1, r = 2, e = 3, l = 4, m = 5 }
-- Auren (t = "a") und Schussfarben (t = "f") aus Zier.luau stecken auch in den Kisten, die mythischen Auren nur in der Drachentruhe (F.MYTHISCH)
F.ZIER_SORTE = { a = "a", f = "s" } :: { [string]: string }
local ZIER_TEILE: { { t: string, i: number, r: string } } = {}
local MYTHISCH: { { t: string, i: number, r: string } } = {}
for _, t in { "a", "f" } do
	for i, x in Zier.SORTEN[F.ZIER_SORTE[t]].liste do
		if RANG[x.r] then table.insert(if x.r == "m" then MYTHISCH else ZIER_TEILE, { t = t, i = i, r = x.r }) end
	end
end
F.ZIER_TEILE, F.MYTHISCH = ZIER_TEILE, MYTHISCH
export type HatZier = (t: string, i: number) -> boolean
-- Welche Auren und Schussfarben gehören diesem Spieler? p = Spielstand oder Profil
function F.zierBesitz(p: any): HatZier
	return function(t: string, i: number): boolean return Zier.hat(p, F.ZIER_SORTE[t] or "", i) end
end
-- Mythische Auren, die diesem Spieler noch fehlen (für die Drachentruhe und ihren Text im Shop)
function F.mythischFehlt(hatZier: HatZier?): { any }
	local topf = {}
	for _, x in MYTHISCH do
		if not (hatZier and hatZier(x.t, x.i)) then table.insert(topf, { k = "i", t = x.t, i = x.i }) end
	end
	return topf
end
-- alle dieser Seltenheit, die noch fehlen, in den Topf legen
local function zierDazu(topf: { any }, selten: string, hatZier: HatZier?)
	if not hatZier then return end
	for _, x in ZIER_TEILE do
		if x.r == selten and not hatZier(x.t, x.i) then table.insert(topf, { k = "i", t = x.t, i = x.i }) end
	end
end
-- Seltenheit eines Teils aus einer Kiste: Skin (t = "s") oder Hut (t = "h", seit 20.12. – nur in der Roblox-Fassung)
function F.teilSelten(x: any): string
	local z = Zier.stueck(F.ZIER_SORTE[x.t], x.i)
	if z then return z.r end
	if x.t == "h" then return MD.HUT_SELTEN[x.i] or "c" end
	return F.skinSelten(x.i)
end
function F.teilName(x: any): string
	local z = Zier.stueck(F.ZIER_SORTE[x.t], x.i)
	if z then return z.n end
	if x.t == "h" then return (MD.HUETE[x.i] or {} :: any).n or "?" end
	return (D.SKINS[x.i + 1] or {} :: any).n or "?"
end
-- hatHut(i) sagt, ob der Spieler Hut i schon besitzt. Fehlt es, kommen nur Skins (genau wie im Browser-Spiel). Ebenso hatZier(t, i) für Auren und Schussfarben.
local function teil(art: string, hat: (number) -> boolean, zufall: () -> number, hatHut: ((number) -> boolean)?, hatZier: HatZier?): any
	local W = FD.KISTEN_TEIL[art]
	local x, ra = zufall() * 100, "c"
	for _, r in { "l", "e", "r", "u", "c" } do
		if x < W[r] then
			ra = r
			break
		end
		x -= W[r]
	end
	-- Ist die gewürfelte Seltenheit schon vollständig gesammelt: erst die häufigeren der Reihe nach, dann die nächstselteneren.
	-- (Im Browser-Spiel springt die Reihe von „gewöhnlich“ direkt zu „legendär“ – mit Kisten für Coins wäre das hier ein
	-- billiger Weg zu legendären Teilen: wer alle gewöhnlichen hat, bekäme aus der Blechkiste jedes zweite Teil legendär.)
	local alle = { "l", "e", "r", "u", "c" }
	local k0 = table.find(alle, ra) or 5
	local folge: { string } = {}
	for i = k0, #alle do table.insert(folge, alle[i]) end
	for i = k0 - 1, 1, -1 do table.insert(folge, alle[i]) end
	if GROSSE_ART[art] then
		folge = { ra }
		for _, r in { "l", "e", "r" } do
			if r ~= ra then table.insert(folge, r) end
		end
	end
	for _, rr in folge do
		local topf = {}
		for i0, s in D.SKINS do
			local i = i0 - 1
			if i > 0 and not s.bp and F.skinSelten(i) == rr and not hat(i) then table.insert(topf, { k = "i", t = "s", i = i }) end
		end
		if hatHut then
			for i, ra0 in MD.HUT_SELTEN do
				if ra0 == rr and MD.HUETE[i] and not hatHut(i) then table.insert(topf, { k = "i", t = "h", i = i }) end
			end
		end
		zierDazu(topf, rr, hatZier)
		if #topf > 0 then return topf[math.floor(zufall() * #topf) + 1] end
	end
	return nil
end
-- Pech-Schutz: Lagen in so vielen Kisten hintereinander nur Coins oder Punkte, steckt in der nächsten sicher ein Teil –
-- mit denselben Chancen je Seltenheit wie sonst in dieser Kiste. nil: Der Spieler hat schon alle.
F.PECH = 3
function F.sicherTeil(art: string, hat: (number) -> boolean, hatHut: (number) -> boolean, zufall: (() -> number)?, hatZier: HatZier?): any
	return teil(art, hat, zufall or function(): number return math.random() end, hatHut, hatZier)
end
-- Inhalt einer Kiste. hat(i) sagt, ob der Spieler Skin i schon besitzt. Ergebnis: Liste aus {k="c",v}, {k="tok",v}, {k="gem",v}, {k="i",t="s",i}
-- und – wenn hatHut angegeben ist – Hüten {k="i",t="h",i}, ebenso mit hatZier Auren {k="i",t="a",i} und Schussfarben {k="i",t="f",i}.
-- hatMyth sagt der Drachentruhe, welche mythischen Auren es schon gibt (fehlt es, gilt hatZier). Ihr Ersatz steht als eigene Zeile {k="gem",v,myth=true} da.
function F.kiste(art: string, hat: (number) -> boolean, zufall: (() -> number)?, hatHut: ((number) -> boolean)?, hatZier: HatZier?, hatMyth: HatZier?): { any }
	local T = FD.KISTEN[art]
	local z: () -> number = zufall or function(): number return math.random() end
	local function von(a: number, b: number): number
		return a + z() * (b - a)
	end
	local teile: { any } = {}
	local coins, punkte, juwelen = 0, 0, 0
	if GROSSE_ART[art] then
		-- ein legendäres Teil ist sicher (solange es noch eines gibt)
		local topf = {}
		for i0, s in D.SKINS do
			local i = i0 - 1
			if i > 0 and not s.bp and F.skinSelten(i) == "l" and not hat(i) then table.insert(topf, { k = "i", t = "s", i = i }) end
		end
		if hatHut then
			for i, ra0 in MD.HUT_SELTEN do
				if ra0 == "l" and MD.HUETE[i] and not hatHut(i) then table.insert(topf, { k = "i", t = "h", i = i }) end
			end
		end
		zierDazu(topf, "l", hatZier)
		if #topf > 0 then table.insert(teile, topf[math.floor(z() * #topf) + 1]) end
	end
	-- Das sichere Teil gilt für die übrigen Plätze schon als eingesammelt
	local fest = teile[1]
	local function hatS(i: number): boolean
		return hat(i) or (fest ~= nil and fest.t == "s" and fest.i == i)
	end
	local hatH: ((number) -> boolean)? = if hatHut then function(i: number): boolean
		return (hatHut :: any)(i) or (fest ~= nil and fest.t == "h" and fest.i == i)
	end else nil
	local hatZ: HatZier? = if hatZier then function(t: string, i: number): boolean
		return (hatZier :: any)(t, i) or (fest ~= nil and fest.t == t and fest.i == i)
	end else nil
	for _ = 1, T.drops do
		local r = z()
		local fertig = false
		if r < T.item then
			local x = teil(art, hatS, z, hatH, hatZ)
			local doppelt = false
			if x then
				for _, o in teile do
					if o.i == x.i and o.t == x.t then doppelt = true end
				end
			end
			if x and not doppelt then
				table.insert(teile, x)
				fertig = true
			elseif not x and GROSSE_ART[art] then
				juwelen += runden(von(15, 30))
				fertig = true
			end
		end
		if not fertig then
			if r < T.item + 0.15 then
				punkte += runden(von(80, 200) * FD.KISTEN_PUNKTE[art] / 10) * 10
			else
				coins += runden(von(T.coin[1], T.coin[2]))
			end
		end
	end
	local J = FD.KISTEN_JUWEL[art]
	local hatJuwel = z() < J[1] * T.drops
	-- Drachentruhe: eine mythische Aura, die noch fehlt; wer alle hat, bekommt den Ersatz
	local ersatz = false
	if art == "d" then
		local topf = F.mythischFehlt(hatMyth or hatZier)
		if #topf > 0 then table.insert(teile, topf[math.floor(z() * #topf) + 1]) else ersatz = true end
	end
	table.sort(teile, function(a: any, b: any) return (RANG[F.teilSelten(a)] :: number) < (RANG[F.teilSelten(b)] :: number) end)
	local aus: { any } = {}
	if coins > 0 then table.insert(aus, { k = "c", v = coins }) end
	if punkte > 0 then table.insert(aus, { k = "tok", v = punkte }) end
	if hatJuwel then table.insert(aus, { k = "gem", v = runden(von(J[2], J[3])) + juwelen }) end
	for _, x in teile do table.insert(aus, x) end
	if ersatz then table.insert(aus, { k = "gem", v = F.DRACHE.ersatz, myth = true }) end
	return aus
end

-- ---------- Kisten kaufen und Glücksleiste (nur in der Roblox-Fassung) ----------
-- Preise in Coins. Sie liegen etwa beim Durchschnittswert des Inhalts: Kaufen lohnt sich für Skins, vermehrt aber keine Coins.
-- Die Titan-Kiste behält ihren Preis aus FD.TITAN, die Drachentruhe steht in F.DRACHE.
F.KISTEN_PREIS = { b = 400, g = 1200, m = 4000 } :: { [string]: number }
F.PACK = { n = 5, rabatt = 0.1 } -- Fünferpack: 10 % billiger
-- Jede geöffnete Kiste füllt die Glücksleiste (egal ob gekauft oder verdient). Ist sie voll, steckt in dieser Kiste zusätzlich
-- ein episches oder legendäres Teil – so führt auch Pech irgendwann sicher zu einem starken Skin.
F.GLUECK = { voll = 40, punkte = { b = 1, g = 3, m = 8, t = 12, d = 20 } :: { [string]: number } }
function F.kistenPreis(art: any, anzahl: number): number?
	local einzel = type(art) == "string" and F.KISTEN_PREIS[art]
	if not einzel then return nil end
	if anzahl == F.PACK.n then return math.floor(einzel * anzahl * (1 - F.PACK.rabatt) + 0.5) end
	return if anzahl == 1 then einzel else nil
end
-- Glücksteil: ein episches oder legendäres Teil, das der Spieler noch nicht hat (30 % legendär, wenn es beides noch gibt)
-- Tages-Serie (Tagesgeschenk seit R-1.1): jeden Tag eine Kiste und Coins gratis. Wer Tag für Tag wiederkommt, klettert die Serie hoch –
-- am 7. Tag gibt es die Mega-Kiste, danach beginnt die Serie von vorn. Jeder ausgelassene Tag kostet nur eine Stufe (nicht die ganze Serie);
-- nach einem vollen Durchgang geht es immer bei Tag 1 weiter (sonst gäbe es mit Absicht-Pausen jeden zweiten Tag eine Mega-Kiste).
F.TAGESKISTE = { "b", "b", "g", "b", "b", "g", "m" }
F.SERIE_COINS = { 50, 75, 100, 150, 200, 250, 400 }
-- letzter = Tag der letzten Abholung (-1 = noch nie), serie = zuletzt abgeholter Serientag (0–7), heute = heutige Tagesnummer
-- Ergebnis: da (heute noch nichts abgeholt), tag (1–7: heute fälliger bzw. heute schon abgeholter Serientag), art (Kiste dieses Tages)
function F.tagesKiste(letzter: number, serie: number, heute: number): { da: boolean, tag: number, art: string }
	local n = #F.TAGESKISTE
	serie = if serie == serie then math.clamp(math.floor(serie), 0, n) else 0
	if letzter >= heute then
		local tag = math.max(1, serie)
		return { da = false, tag = tag, art = F.TAGESKISTE[tag] }
	end
	local verpasst = heute - letzter - 1
	local tag = if letzter < 0 or serie >= n then 1 else math.max(1, serie + 1 - verpasst)
	return { da = true, tag = tag, art = F.TAGESKISTE[tag] }
end

-- Sammler-Stufen (seit R-1.1): Wer seine Sammlung füllt, bekommt Kisten dazu – jede Stufe genau einmal.
-- anteil = so viel von allen Teilen aus Kisten (Skins, Hüte, Auren, Schussfarben) muss man haben, art = Kiste der Belohnung
F.SAMMLER = { { anteil = 0.1, art = "b" }, { anteil = 0.25, art = "g" }, { anteil = 0.5, art = "m" }, { anteil = 0.75, art = "m" }, { anteil = 1, art = "t" } }
local SAMMEL_SELTEN: { [string]: boolean } = { c = true, u = true, r = true, e = true, l = true }
-- Zählt die Teile aus Kisten – Skins (ohne Start-Skin, ohne reine Belohnungs-Skins), seit 20.12. auch die Hüte und mit hatZier
-- die Auren und Schussfarben: gesamt und je Seltenheit, jeweils „hat“ und „gibt es“
function F.sammlung(hatSkin: (number) -> boolean, hatHut: (number) -> boolean, hatZier: HatZier?): (number, number, { [string]: number }, { [string]: number })
	local hat: { [string]: number }, alle: { [string]: number } = {}, {}
	local hatAlle, alleAlle = 0, 0
	for i0, sk in D.SKINS do
		local i = i0 - 1
		local ra = F.skinSelten(i)
		if i > 0 and not sk.bp and (SAMMEL_SELTEN[ra] or (sk.ps and hatSkin(i))) then -- der Skin aus dem Pass+ zählt, sobald man ihn hat: Ohne ihn fehlt niemandem ein Teil
			alle[ra] = (alle[ra] or 0) + 1
			alleAlle += 1
			if hatSkin(i) then
				hat[ra] = (hat[ra] or 0) + 1
				hatAlle += 1
			end
		end
	end
	for i in MD.HUETE do
		local ra = MD.HUT_SELTEN[i]
		if SAMMEL_SELTEN[ra] then
			alle[ra] = (alle[ra] or 0) + 1
			alleAlle += 1
			if hatHut(i) then
				hat[ra] = (hat[ra] or 0) + 1
				hatAlle += 1
			end
		end
	end
	for _, x in if hatZier then ZIER_TEILE else {} do
		alle[x.r] = (alle[x.r] or 0) + 1
		alleAlle += 1
		if (hatZier :: any)(x.t, x.i) then
			hat[x.r] = (hat[x.r] or 0) + 1
			hatAlle += 1
		end
	end
	return hatAlle, alleAlle, hat, alle
end
-- Dasselbe für einen Spielstand oder ein Profil: Skins, Hüte, Auren und Schussfarben
function F.sammlungVon(p: any): (number, number, { [string]: number }, { [string]: number })
	return F.sammlung(function(i: number) return p.skins[tostring(i)] == true end,
		function(i: number) return type(p.huete) == "table" and p.huete[tostring(i)] == true end, F.zierBesitz(p))
end
-- Nächste Sammler-Stufe: geholt = Zahl der schon abgeholten Stufen. nil, wenn alle abgeholt sind.
-- nr = Stufe, ab = so viele Teile braucht sie, art = Kiste, da = jetzt abholbar
function F.sammlerStufe(hat: number, alle: number, geholt: number): { nr: number, ab: number, art: string, da: boolean }?
	local nr = (if geholt == geholt then math.clamp(math.floor(geholt), 0, #F.SAMMLER) else 0) + 1
	local S0 = F.SAMMLER[nr]
	if not S0 or alle <= 0 then return nil end
	local ab = math.max(1, math.ceil(alle * S0.anteil - 1e-9))
	return { nr = nr, ab = ab, art = S0.art, da = hat >= ab }
end

function F.glueckTeil(hat: (number) -> boolean, zufall: (() -> number)?): number?
	local z: () -> number = zufall or function(): number return math.random() end
	local topf: { [string]: { number } } = { e = {}, l = {} }
	for i0, s in D.SKINS do
		local i = i0 - 1
		local ra = F.skinSelten(i)
		if i > 0 and not s.bp and topf[ra] and not hat(i) then table.insert(topf[ra], i) end
	end
	local wahl = if #topf.l > 0 and (#topf.e == 0 or z() < 0.3) then topf.l else topf.e
	if #wahl == 0 then return nil end
	return wahl[math.floor(z() * #wahl) + 1]
end
-- Bonus der vollen Glücksleiste als Teil: ein episches oder legendäres, das man noch nicht hat (nil: es gibt keins mehr, dann F.GLUECK_ERSATZ).
-- Der Ersatz sind Coins, keine Juwelen: Mit Juwelen ließen sich gekaufte Kisten über den Münz-Sack mit Gewinn zurücktauschen.
F.GLUECK_ERSATZ = { k = "c", v = 2000 }
function F.glueckGewinn(hat: (number) -> boolean, hatHut: (number) -> boolean, zufall: (() -> number)?, hatZier: HatZier?): any
	local z: () -> number = zufall or function(): number return math.random() end
	local topf: { [string]: { any } } = { e = {}, l = {} }
	for i0, s in D.SKINS do
		local i = i0 - 1
		local ra = F.skinSelten(i)
		if i > 0 and not s.bp and topf[ra] and not hat(i) then table.insert(topf[ra], { k = "i", t = "s", i = i }) end
	end
	for i, ra in MD.HUT_SELTEN do
		if topf[ra] and MD.HUETE[i] and not hatHut(i) then table.insert(topf[ra], { k = "i", t = "h", i = i }) end
	end
	for ra, t in topf do zierDazu(t, ra, hatZier) end
	local wahl = if #topf.l > 0 and (#topf.e == 0 or z() < 0.3) then topf.l else topf.e
	if #wahl == 0 then return nil end
	return wahl[math.floor(z() * #wahl) + 1]
end

-- ---------- Blech-Pass ----------
function F.passStufe(punkte: number): number
	return math.min(FD.PASS.stufen, math.floor(punkte / FD.PASS.punkte))
end
-- Über der letzten Stufe geht es weiter: Je 1.000 Punkte gibt es eine Blechkiste. So viele waren es bisher.
F.PASS_BONUS = "b"
function F.passBonus(punkte: number): number
	return math.max(0, math.floor(punkte / FD.PASS.punkte) - FD.PASS.stufen)
end
-- Belohnung einer Stufe. spur "f" = frei, "p" = Pass+. Teile, die es in der Roblox-Fassung nicht gibt (Waffenskins, Spuren, Tänze),
-- werden wie im Spiel bei einem fehlenden Teil zu 2.000 Coins.
-- Pass+ kostet seit 24.12. in Coins so viel wie in Juwelen, dafür gibt die Reihe nur noch gut ein Drittel der Coins (F.PASS_COINS).
-- alt = true: Pass+ noch zum alten Preis gekauft – bis zum Ende dieser Saison gelten die alten Belohnungen.
-- saison = welche Saison gemeint ist (Feld s im Pass): Skin und Teil des Monats wechseln (Passmonat.luau), auch beim Nachholen zählt der Monat von damals. Fehlt sie: heute.
F.PASS_COINS = 0.35
function F.passLohn(spur: string, n: number, alt: boolean?, saison: string?): any
	local eigen = Passmonat.lohn(spur, n, saison or F.saison(os.time())) -- der mythische Skin und das Teil des Monats
	if eigen then return eigen end
	local r = (if spur == "f" then FD.PASS_FREI else FD.PASS_PLUS)[n]
	if not r then return nil end
	if r.k == "i" then r = { k = "c", v = FD.PASS.ersatz, statt = r.i.n } end
	if spur == "p" and r.k == "c" and not alt then return { k = "c", v = runden(r.v * F.PASS_COINS / 10) * 10, statt = r.statt } end
	return r
end
-- Gehört der Pass+ dieses Spielstands noch zum alten Preis? (Feld v setzt der Server beim Kauf)
F.PASS_FASSUNG = 2
function F.passAlt(bp: any): boolean
	return bp.own == true and bp.v ~= F.PASS_FASSUNG
end
function F.lohnText(r: any): string
	if r.k == "c" then return r.v .. " Coins" .. (if r.statt then " (statt „" .. r.statt .. "“)" else "") end
	if r.k == "gem" then return r.v .. (if r.myth then " Juwelen statt einer mythischen Aura" else " Juwelen") end
	if r.k == "tok" then return r.v .. " Pass-Punkte" end
	if r.k == "box" then return FD.KISTEN[r.b].n end
	if r.k == "i" then return (if r.t == "h" then "Hut „" elseif r.t == "a" then "Aura „" elseif r.t == "f" then "Schussfarbe „" else "Skin „") .. F.teilName(r) .. "“" .. (if r.dazu then " · " .. F.lohnText(r.dazu) else "") end
	return "?"
end
-- Was es wirklich gibt: Wer das Teil einer Stufe schon hat, bekommt den Ersatz. hat(Nummer, Art) siehe F.passBesitz
function F.passGewinn(r: any, hat: (number, string) -> boolean): any
	return if r.ersatz and hat(r.i, r.t) then r.ersatz else r
end
-- Hat dieser Spielstand (oder dieses Profil) das Teil schon? Skin „s“, Hut „h“, Aura „a“, Schussfarbe „f“
function F.passBesitz(p: any): (number, string) -> boolean
	return function(i: number, t: string): boolean
		if F.ZIER_SORTE[t] then return Zier.hat(p, F.ZIER_SORTE[t], i) end
		local meine = if t == "h" then p.huete else p.skins
		return type(meine) == "table" and meine[tostring(i)] == true
	end
end
-- Saison = Kalendermonat
function F.saison(unix: number): string
	return os.date("!%Y-%m", unix) :: string
end
-- So viele Tage läuft die Saison noch, der heutige zählt mit (letzter Tag des Monats = 1)
function F.saisonTage(unix: number): number
	local n = 1
	while n < 32 and F.saison(unix + n * 86400) == F.saison(unix) do n += 1 end
	return n
end

-- Preise, die in der Roblox-Fassung anders sind als im Browser-Spiel (FortschrittDaten wird erzeugt, darum hier): Dort kosteten der
-- Mega-Deal und die Juwelen-Truhe mehr als das Drei- bis Vierfache derselben Ware auf derselben Seite. Jetzt ist jedes Angebot höchstens
-- so teuer wie sein Inhalt einzeln, und die Ersparnis auf dem Schild ist ausgerechnet, nicht behauptet.
F.JUWEL_WERT = 200 -- so viele Coins ist ein Juwel wert (Münz-Sack: 60 Juwelen für 12.000 Coins; eine Pass-Stufe: 30 Juwelen oder 6.000 Coins)
FD.PASS.stufePreis = 6000
FD.PASS.preis = 34000 -- so viel wie die 169 Juwelen auf dem anderen Knopf
FD.TITAN.coin = 50000 -- ebenso: 250 Juwelen
-- Mega-Deal und Juwelen-Truhe sind gerade so teuer, dass man den Inhalt nicht mit Gewinn in Coins zurücktauschen kann (Münz-Sack)
local ANGEBOT_PREIS: { [string]: number } = { kp = 14, md = 12000, ms = 60, pb = 14400, jb = 15200, sb = 20 }
-- Was der Inhalt eines Angebots einzeln kostet, in Coins
function F.angebotWert(o: any): number
	local w = 0
	for _, g in o.give do
		if g[1] == "box" then
			w += F.KISTEN_PREIS[g[2]] * g[3]
		elseif g[1] == "gem" then
			w += g[2] * F.JUWEL_WERT
		elseif g[1] == "coin" then
			w += g[2]
		elseif g[1] == "tier" then
			w += g[2] * FD.PASS.stufePreis
		end
	end
	return w
end
for _, o in FD.ANGEBOTE do
	o.cost[2] = ANGEBOT_PREIS[o.id] or o.cost[2]
	local einzeln = F.angebotWert(o) / (if o.cost[1] == "gem" then F.JUWEL_WERT else 1)
	local spart = math.floor((1 - o.cost[2] / einzeln) * 100 + 0.5)
	o.old = if spart >= 5 then math.floor(einzeln + 0.5) else nil
	o.tag = if spart >= 5 then "−" .. spart .. " %" else "TAUSCH"
end

-- ---------- Angebote des Tages: 3 von 6, jeden Tag andere (im Spiel hängt die Auswahl am Datum als Text, hier an der Tagesnummer) ----------
function F.angebote(tag: number): { any }
	local r = zufallAus(streu("offer" .. string.format("%d", tag)))
	local topf = table.clone(FD.ANGEBOTE)
	local aus = {}
	while #aus < 3 and #topf > 0 do
		table.insert(aus, table.remove(topf, math.floor(r() * #topf) + 1))
	end
	return aus
end

-- ---------- Tagesshop (nur in der Roblox-Fassung): vier einzelne Skins oder Hüte, für alle gleich, Wechsel um 0 Uhr Weltzeit, nur gegen Coins ----------
-- Je Platz: welche Seltenheiten dort liegen und wie viel Prozent billiger als auf der Seite „Skins“
F.SHOP = { { s = { "c", "u" }, r = 30 }, { s = { "u", "r" }, r = 25 }, { s = { "r", "e" }, r = 20 }, { s = { "e", "l" }, r = 20 } } :: { { s: { string }, r: number } }
export type ShopTeil = { t: string, i: number, alt: number, neu: number, rabatt: number }
-- Auf volle 5 Coins nach unten: Der Nachlass ist nie kleiner als angeschrieben
function F.shopPreis(alt: number, rabatt: number): number
	return math.floor(alt * (100 - rabatt) / 500) * 5
end
local shopTag, shopListe = nil :: number?, {} :: { ShopTeil }
function F.tagesShop(tag: number): { ShopTeil }
	if shopTag == tag then return shopListe end
	-- zweimal gestreut: Die Startwerte benachbarter Tage liegen sonst so nah beieinander, dass teure Teile oft nach genau zwei Tagen wiederkamen
	local z = zufallAus(streu("shop" .. string.format("%d", streu("shop" .. string.format("%d", tag)))))
	local aus: { ShopTeil } = {}
	for _, platz in F.SHOP do
		local topf: { ShopTeil } = {}
		local function dazu(t: string, i: number, ra: string, preis: number)
			if preis <= 0 or not table.find(platz.s, ra) then return end
			for _, x in aus do
				if x.t == t and x.i == i then return end -- liegt heute schon auf einem anderen Platz
			end
			table.insert(topf, { t = t, i = i, alt = preis, neu = F.shopPreis(preis, platz.r), rabatt = platz.r })
		end
		for i0, s in D.SKINS do
			if i0 > 1 and not s.bp then dazu("s", i0 - 1, F.skinSelten(i0 - 1), F.skinPreis(i0 - 1)) end
		end
		for i, ra in MD.HUT_SELTEN do
			if MD.HUETE[i] then dazu("h", i, ra, MD.HUT_PREIS[i]) end
		end
		table.insert(aus, topf[math.floor(z() * #topf) + 1])
	end
	shopTag, shopListe = tag, aus
	return aus
end

-- Zu welcher Spielart eine Aufgabe gehört (nil: geht in jeder)
F.AUFGABE_ART = { m_dm = "dm", w_dm = "dm", m_tdm = "tdm", w_tdm = "tdm", m_gg = "gg", w_gg = "gg", m_bz = "bz", w_bz = "bz", m_rounds = "kl", w_rounds = "kl", rw = "kl",
	m_zm = "zm", zmK = "zm", zm8 = "zm", m_rak = "rk", w_rak = "rk" } :: { [string]: string }
-- Die Spielarten und wie sie in den Zählern des Spielstands heißen (m_dm, w_rounds …)
F.ART_ZAEHLER = { dm = "dm", tdm = "tdm", gg = "gg", bz = "bz", kl = "rounds", rk = "rak", zm = "zm" } :: { [string]: string }
-- Aufgaben, die in jeder Spielart vorankommen
local UEBERALL: { [string]: boolean } = { matches = true, kills = true, dmg = true, wins = true }
-- Kommt man mit dieser Aufgabe in dieser Spielart voran? (modus "" = noch keine gespielt: nur, was überall geht)
function F.aufgabePasst(k: string, modus: string): boolean
	if k == "wins" and modus == "zm" then return false end -- gegen Zombies gibt es keinen Sieg
	return UEBERALL[k] == true or (modus ~= "" and F.AUFGABE_ART[k] == modus)
end
F.SKIN_ERSATZ = 15 -- Juwelen statt des geschenkten Skins, wenn man schon alle hat
-- Geschenk bei jedem 5. Level: einer der drei billigsten Skins, die man noch nicht hat
function F.geschenk(hat: (number) -> boolean, zufall: number): number?
	local c: { number } = {}
	for i0, s in D.SKINS do
		local i: number = i0 - 1
		if i > 0 and not s.bp and not s.ps and not hat(i) then table.insert(c, i) end
	end
	if #c == 0 then return nil end
	table.sort(c, function(x: number, y: number)
		local px, py = F.skinPreis(x), F.skinPreis(y)
		return if px == py then x < y else px < py
	end)
	return c[math.floor(zufall * math.min(3, #c)) + 1]
end
-- Geschenkter Hut (F.HUT_LEVEL): einer der drei billigsten, die man noch nicht hat. nil = man hat schon alle (dann F.SKIN_ERSATZ Juwelen)
function F.geschenkHut(hatHut: (number) -> boolean, zufall: number): number?
	local c: { number } = {}
	for i in MD.HUETE do
		if MD.HUT_PREIS[i] and not hatHut(i) then table.insert(c, i) end
	end
	if #c == 0 then return nil end
	table.sort(c, function(x: number, y: number)
		local px, py = MD.HUT_PREIS[x], MD.HUT_PREIS[y]
		return if px == py then x < y else px < py
	end)
	return c[math.min(#c, math.floor(zufall * math.min(3, #c)) + 1)]
end
-- Rang als Nummer (1 = erster Rang) zum Gesamtlevel (Prestige × 100 + Level)
function F.rangNr(gesamt: number): number
	local nr = 1
	for i, x in D.RAENGE do
		if gesamt >= x.l then nr = i end
	end
	return nr
end

-- ---------- Prestige ----------
function F.prestigeLohn(k: number): any
	local P = FD.PRESTIGE
	return { g = if k >= P.max then P.juwelenMax else P.juwelen, b = P.kiste, skin = F.prestigeSkin(k) }
end

-- ---------- Einstieg und tägliche Anreize (nur in der Roblox-Fassung) ----------
-- Erster gewerteter Sieg des Tages: so viel XP (und damit Pass-Punkte) gibt es zusätzlich
F.ERSTER_SIEG = 0.5

-- Erste Schritte: jeder genau einmal, die Reihenfolge ist nur die der Anzeige. n = Ziel, t = wie es geht, c = Coins, b = Kiste.
-- Zusammen mit den 500 Start-Coins reichen die Belohnungen nach drei Matches für die erste Waffe (Glock, 2.500 Coins).
F.SCHRITTE = {
	{ id = "stimme", n = "Wähle dein erstes Match", t = "Tritt in der Halle auf ein leuchtendes Portal.", c = 50 },
	{ id = "abschuss", n = "Zerstöre deinen ersten Gegner", t = "Zielen und schießen – Kopftreffer zählen mehr.", c = 100 },
	{ id = "match", n = "Spiele ein Match zu Ende", t = "Am Ende gibt es XP und Coins.", c = 200 },
	{ id = "geschenk", n = "Hol dein Tagesgeschenk ab", t = "Es wartet jeden Tag im Menü unter „Kisten“.", c = 100 },
	{ id = "kiste", n = "Öffne eine Kiste", t = "In deiner ersten Kiste steckt sicher ein Skin oder Hut.", c = 150 },
	{ id = "aussehen", n = "Lege einen Skin oder Hut an", t = "Menü „Ausrüstung: Skins“ – den ersten gibt es schon für 150 Coins.", c = 200 },
	{ id = "level", n = "Erreiche Level 3", t = "Abschüsse, Treffer und Spielzeit bringen XP.", c = 500 },
	{ id = "matches", n = "Spiele 3 Matches", t = "Jede Spielart zählt.", c = 800 },
	{ id = "waffe", n = "Kaufe deine erste Waffe", t = "Menü „Ausrüstung: Arsenal“ – die Glock gibt es ab Level 3 für 2.500 Coins.", c = 200, b = "b" },
} :: { any }
-- Ist der Schritt laut Spielstand schon geschafft? level = Gesamtlevel
function F.schrittGeschafft(id: string, p: any, level: number): boolean
	local st = p.st
	if id == "stimme" or id == "match" then return st.matches >= 1 end
	if id == "abschuss" then return st.kills >= 1 end
	if id == "geschenk" then return p.gt.d >= 0 end
	if id == "kiste" then return (st.kisten or 0) >= 1 or p.kg > 0 end
	if id == "aussehen" then return p.skin ~= 0 or p.hut ~= 0 end
	if id == "level" then return level >= 3 end
	if id == "matches" then return st.matches >= 3 end
	if id == "waffe" then
		local n = 0
		for _ in p.wf do n += 1 end
		return n >= 2
	end
	return false
end

-- Kurz-Aufgaben: ab dem 2. Match läuft immer genau eine, geschafft in ein bis drei Matches; danach kommt die nächste. Die ersten KURZ_MAX
-- am Tag zahlen voll, danach geht es als Zusatz-Aufgabe ohne Ende weiter: ein Drittel der Coins, keine Pass-Punkte.
F.KURZ_AB, F.KURZ_MAX, F.KURZ_PUNKTE = 1, 6, 150
-- Lohn der Kurz-Aufgabe q, wenn heute schon `geschafft` viele erledigt sind: Coins, Pass-Punkte
function F.kurzLohn(q: any, geschafft: number): (number, number)
	if geschafft < F.KURZ_MAX then return q.c, F.KURZ_PUNKTE end
	return math.floor(q.c / 3), 0
end
F.KURZ = {
	{ k = "kills", v = 8, n = "Zerstöre 8 Gegner", c = 80 },
	{ k = "dmg", v = 1500, n = "Mache 1.500 Schaden", c = 80 },
	{ k = "matches", v = 2, n = "Spiele 2 Matches", c = 80 },
	{ k = "hs", v = 2, n = "Lande 2 Kopfschüsse", c = 100 },
	{ k = "kills", v = 15, n = "Zerstöre 15 Gegner", c = 120 },
} :: { any }

-- Zahl mit Tausenderpunkten (1.240), ganze Zahl aufgerundet
function F.punkte(x: number): string
	local s = string.format("%d", math.ceil(x - 1e-6))
	local aus = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1.")))
	return (string.gsub(aus, "^%.", ""))
end

-- ---------- Erfolge in feinen Stufen (nur in der Roblox-Fassung) ----------
-- Die 40 Erfolge aus dem Browser-Spiel (D.ERFOLGE) haben große Sprünge (1, 100, 500 Abschüsse …). F.ERFOLGE legt Stufen dazwischen und eine
-- eigene Familie für geöffnete Kisten. Gezählt, ausgezahlt und angezeigt wird immer aus F.ALLE_ERFOLGE bzw. F.ERFOLG_STUFEN (je Zähler, nach Ziel sortiert).
F.ERFOLG_FAMILIE = {
	{ k = "kills", n = "Abschüsse" },
	{ k = "wins", n = "Siege" },
	{ k = "matches", n = "Matches" },
	{ k = "hs", n = "Kopfschüsse" },
	{ k = "dmg", n = "Schaden" },
	{ k = "bestS", n = "Beste Serie" },
	{ k = "zmBest", n = "Zombie-Runden" },
	{ k = "zmK", n = "Zombie-Jäger" },
	{ k = "zmFl", n = "Fluchten" },
	{ k = "kisten", n = "Geöffnete Kisten" },
	{ k = "lvl", n = "Gesamtlevel" },
	{ k = "parcours", n = "Schrott-Parcours" },
} :: { { k: string, n: string } }
F.ERFOLGE = {
	{ id = "kills_10", d = "10 Abschüsse", k = "kills", v = 10, c = 30, g = 0 },
	{ id = "kills_25", d = "25 Abschüsse", k = "kills", v = 25, c = 40, g = 0 },
	{ id = "kills_50", d = "50 Abschüsse", k = "kills", v = 50, c = 50, g = 0 },
	{ id = "kills_250", d = "250 Abschüsse", k = "kills", v = 250, c = 120, g = 0 },
	{ id = "kills_1000", d = "1.000 Abschüsse", k = "kills", v = 1000, c = 400, g = 0 },
	{ id = "hs_5", d = "5 Kopfschüsse", k = "hs", v = 5, c = 30, g = 0 },
	{ id = "hs_10", d = "10 Kopfschüsse", k = "hs", v = 10, c = 50, g = 0 },
	{ id = "hs_50", d = "50 Kopfschüsse", k = "hs", v = 50, c = 120, g = 0 },
	{ id = "hs_100", d = "100 Kopfschüsse", k = "hs", v = 100, c = 200, g = 0 },
	{ id = "matches_5", d = "Spiele 5 Matches", k = "matches", v = 5, c = 30, g = 0 },
	{ id = "matches_25", d = "Spiele 25 Matches", k = "matches", v = 25, c = 60, g = 0 },
	{ id = "matches_100", d = "Spiele 100 Matches", k = "matches", v = 100, c = 250, g = 0 },
	{ id = "wins_3", d = "Gewinne 3 Matches", k = "wins", v = 3, c = 40, g = 0 },
	{ id = "wins_5", d = "Gewinne 5 Matches", k = "wins", v = 5, c = 50, g = 0 },
	{ id = "wins_25", d = "Gewinne 25 Matches", k = "wins", v = 25, c = 120, g = 0 },
	{ id = "dmg_1000", d = "Verteile 1.000 Schaden", k = "dmg", v = 1000, c = 20, g = 0 },
	{ id = "dmg_3000", d = "Verteile 3.000 Schaden", k = "dmg", v = 3000, c = 30, g = 0 },
	{ id = "dmg_25000", d = "Verteile 25.000 Schaden", k = "dmg", v = 25000, c = 80, g = 0 },
	{ id = "dmg_50000", d = "Verteile 50.000 Schaden", k = "dmg", v = 50000, c = 120, g = 0 },
	{ id = "dmg_100000", d = "Verteile 100.000 Schaden", k = "dmg", v = 100000, c = 250, g = 0 },
	{ id = "bestS_3", d = "3 Abschüsse in Folge, ohne selbst zu sterben", k = "bestS", v = 3, c = 40, g = 0 },
	{ id = "bestS_7", d = "7 Abschüsse in Folge, ohne selbst zu sterben", k = "bestS", v = 7, c = 250, g = 0 },
	{ id = "zmBest_3", d = "Überstehe 3 Zombie-Runden in einer Partie", k = "zmBest", v = 3, c = 40, g = 0 },
	{ id = "zmBest_5", d = "Überstehe 5 Zombie-Runden in einer Partie", k = "zmBest", v = 5, c = 80, g = 0 },
	{ id = "zmBest_7", d = "Überstehe 7 Zombie-Runden in einer Partie", k = "zmBest", v = 7, c = 150, g = 0 },
	{ id = "zmBest_75", d = "Überstehe 75 Zombie-Runden in einer Partie", k = "zmBest", v = 75, c = 12000, g = 70 },
	{ id = "zmBest_100", d = "Überstehe 100 Zombie-Runden in einer Partie", k = "zmBest", v = 100, c = 15000, g = 80 },
	{ id = "zmK_50", d = "Erledige 50 Zombies", k = "zmK", v = 50, c = 40, g = 0 },
	{ id = "zmK_150", d = "Erledige 150 Zombies", k = "zmK", v = 150, c = 80, g = 0 },
	{ id = "zmK_1500", d = "Erledige 1.500 Zombies", k = "zmK", v = 1500, c = 500, g = 0 },
	{ id = "zmFl_1", d = "Entkomme einmal mit dem Hubschrauber", k = "zmFl", v = 1, c = 1000, g = 10 },
	{ id = "zmFl_5", d = "Entkomme 5-mal mit dem Hubschrauber", k = "zmFl", v = 5, c = 3000, g = 20 },
	{ id = "zmFl_20", d = "Entkomme 20-mal mit dem Hubschrauber", k = "zmFl", v = 20, c = 8000, g = 50 },
	{ id = "kisten_5", d = "Öffne 5 Kisten", k = "kisten", v = 5, c = 40, g = 0 },
	{ id = "kisten_25", d = "Öffne 25 Kisten", k = "kisten", v = 25, c = 100, g = 0 },
	{ id = "parcours_1", n = "Dachläufer", d = "Schaffe den Schrott-Parcours in der Lobby", k = "parcours", v = 1, c = 300, g = 0 }, -- (derselbe Betrag wie Parcours.ERSTES)
	{ id = "kisten_75", d = "Öffne 75 Kisten", k = "kisten", v = 75, c = 300, g = 0 },
} :: { any }
-- Andere Ziele als im Browser-Spiel: die Meilensteine der Zombies (Wellen.MEILEN: 10, 20, 30, 50, 75, 100). Kennung und Lohn bleiben, wer einen Erfolg schon hat, behält ihn
F.ERFOLG_ZIEL = { zmBest_15 = 20, zmBest_20 = 30, zmBest_30 = 50 } :: { [string]: number }
F.ALLE_ERFOLGE = {} :: { any }
F.ERFOLG_STUFEN = {} :: { [string]: { any } }
for _, fam in F.ERFOLG_FAMILIE do
	local l: { any } = {}
	for _, quelle in { D.ERFOLGE, F.ERFOLGE } :: { any } do
		for _, a in quelle do
			if a.k == fam.k then table.insert(l, table.clone(a)) end
		end
	end
	for _, a in l do
		local v = F.ERFOLG_ZIEL[a.id]
		if v then a.d, a.v = string.gsub(a.d, "%d+", tostring(v), 1), v end
	end
	table.sort(l, function(x: any, y: any) return x.v < y.v end)
	for nr, a in l do
		a.nr = nr
		-- Eigene Namen („Schrottpresse“) bleiben; „Abschüsse IV“ hieße jetzt falsch und zählt darum neu
		if not a.n or string.find(a.n, " [IVX]+$") then a.n = fam.n .. " Stufe " .. nr end
		table.insert(F.ALLE_ERFOLGE, a)
	end
	F.ERFOLG_STUFEN[fam.k] = l
end
-- Zählerstand hinter einem Erfolg; level = Gesamtlevel
function F.erfolgWert(k: string, st: any, level: number): number
	return if k == "lvl" then level else tonumber(st[k]) or 0
end
-- Nächste offene Stufe einer Familie; nil, wenn alle geschafft sind
function F.erfolgOffen(k: string, ach: any): any?
	for _, a in F.ERFOLG_STUFEN[k] do
		if not ach[a.id] then return a end
	end
	return nil
end
function F.erfolgLohn(c: number, g: number): string
	return F.punkte(c) .. " Coins" .. (if g > 0 then " + " .. g .. " Juwelen" else "")
end

-- ---------- Meisterschaft je Spielart (nur in der Roblox-Fassung) ----------
-- Punkte je gewertetem Match: (Medaille 1 bis 4, dazu 2 für einen Sieg) mal gespielte Minuten. Die Minuten gleichen aus, dass Blitz 3 und
-- Gun Game bis zu 8 Minuten dauert – sonst stiege man in Blitz doppelt so schnell auf. ab = Punkte insgesamt, jede Stufe zahlt genau einmal.
F.SPIELARTEN = { { id = "dm", n = "Deathmatch" }, { id = "tdm", n = "Team-Deathmatch" }, { id = "gg", n = "Gun Game" }, { id = "bz", n = "Blitz" }, { id = "kl", n = "Klassik" }, { id = "rk", n = "Raketenkrieg" }, { id = "zm", n = "Zombies" } }
F.SPIELART = {
	{ ab = 3, c = 40 },
	{ ab = 20, c = 50 },
	{ ab = 40, c = 60 },
	{ ab = 75, c = 80, b = "b" },
	{ ab = 125, c = 120 },
	{ ab = 200, c = 180 },
	{ ab = 300, c = 260 },
	{ ab = 450, c = 400, b = "g" },
	{ ab = 650, c = 600 },
	{ ab = 1000, c = 1000 },
} :: { { ab: number, c: number, b: string? } }
function F.spielartPunkte(medaille: number, sieg: boolean, sek: number): number
	return (medaille + (if sieg then 2 else 0)) * math.clamp(runden(sek / 60), 1, 20) -- 20 min: derselbe Deckel wie bei der Einsatzzeit
end
-- Erreichte Stufe (0 = noch keine)
function F.spielartStufe(punkte: number): number
	local s = 0
	for i, m in F.SPIELART do
		if punkte >= m.ab then s = i end
	end
	return s
end
-- Der Weg zur nächsten Stufe; nil, wenn alle geschafft sind
function F.spielartWeg(punkte: number): { nr: number, ab: number, fehlt: number, anteil: number }?
	local nr = F.spielartStufe(punkte) + 1
	local m = F.SPIELART[nr]
	if not m then return nil end
	return { nr = nr, ab = m.ab, fehlt = m.ab - punkte, anteil = math.clamp(punkte / m.ab, 0, 1) }
end
-- Coins einer Stufe. Auf dem Höchstlevel (hoechst) nur ein Drittel: Dort gibt es keine Level-Coins mehr, volle Stufen trieben den Lohn je Stunde zu hoch.
function F.spielartCoins(nr: number, hoechst: boolean?): number
	local c = F.SPIELART[nr].c
	return if hoechst then math.floor(c / 3) else c
end
function F.spielartLohn(nr: number, hoechst: boolean?): string
	local m = F.SPIELART[nr]
	return F.punkte(F.spielartCoins(nr, hoechst)) .. " Coins" .. (if m.b then " + " .. FD.KISTEN[m.b].n else "")
end
-- Höchste eigene Stufe über die sieben Spielarten (Abzeichen am Namen); was sonst im Stand steht, zählt nicht
function F.spielartBeste(sa: { [string]: number }): number
	local s = 0
	for _, x in F.SPIELARTEN do s = math.max(s, F.spielartStufe(tonumber(sa[x.id]) or 0)) end
	return s
end

return F
