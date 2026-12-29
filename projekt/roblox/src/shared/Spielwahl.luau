--!strict
-- Das Menü nach der Wahl einer Spielart: Runden, Rundenlänge, Spielerzahl, Bots. Welche Werte es je Spielart gibt, was sie im Match bedeuten
-- (Regelfelder.luau) und was gilt, wenn mehrere für dieselbe Spielart verschieden gewählt haben. Nur Rechnungen; Menü und Server lesen dieselbe Liste.
-- Der Server prüft jede Wahl mit S.sauber: Etwas anderes als die Knöpfe im Menü kommt nie an.
local RS = game:GetService("ReplicatedStorage")
local Felder = require(RS.Shared.Regelfelder)

local S = {}
-- runden: hintereinander gespielte Runden; in Klassik Rundensiege zum Gewinnen, bei Zombies die letzte Welle (0 = ohne Ende)
-- zeit: Sekunden je Runde, 0 = wie immer. leute: Kämpfer auf dem Feld, Menschen und Bots zusammen
export type Wahl = { runden: number, zeit: number, leute: number, bots: boolean }

S.RUNDEN = { kl = { 3, 5, 7, 10 }, zm = { 0, 10, 20, 30, 50 } } :: { [string]: { number } }
local RUNDEN = { 1, 2, 3, 5 }
S.OFFEN_RUNDEN = 3 -- öffentlich höchstens so viele hintereinander: Wer dazukommt, soll nicht eine halbe Stunde auf die nächste Abstimmung warten
-- Nie kürzer als die halbe gewohnte Zeit: Sonst ließen sich Siege und Kisten im Minutentakt abholen
S.ZEITEN = { dm = { 180, 0, 600, 900 }, tdm = { 240, 0, 600, 900 }, gg = { 240, 0, 600, 900 }, bz = { 90, 0, 300, 600 }, kl = { 90, 0, 240, 300 }, rk = { 180, 0, 600, 900 } } :: { [string]: { number } }
local LEUTE, PAARE, GRUPPE = { 2, 3, 4, 5, 6, 7, 8 }, { 2, 4, 6, 8 }, { 1, 2, 3, 4, 6, 8 }

function S.teams(modus: string): boolean return modus == "tdm" or modus == "rk" end
function S.runden(modus: string, privat: boolean): { number }
	if S.RUNDEN[modus] then return S.RUNDEN[modus] end
	local l = {}
	for _, n in RUNDEN do
		if privat or n <= S.OFFEN_RUNDEN then table.insert(l, n) end
	end
	return l
end
function S.zeiten(modus: string): { number }? return S.ZEITEN[modus] end
-- Zombies: Bots gibt es dort nicht. Öffentlich spielt mit, wer da ist; nur privat lässt sich die Zahl begrenzen
function S.leute(modus: string, privat: boolean): { number }?
	if modus == "zm" then return if privat then GRUPPE else nil end
	return if S.teams(modus) then PAARE else LEUTE
end
function S.botsWaehlbar(modus: string): boolean return modus ~= "zm" end

local function immer(modus: string): number
	return if modus == "zm" then 4 elseif modus == "bz" then Felder.PLAETZE else Felder.FUELLEN
end
function S.normal(modus: string): Wahl
	return { runden = if modus == "kl" then Felder.IMMER.kl.ziel elseif modus == "zm" then 0 else 1, zeit = 0, leute = immer(modus), bots = modus ~= "zm" }
end
-- Aus Unsinn wird die normale Runde, Feld für Feld
function S.sauber(modus: string, roh: any, privat: boolean): Wahl
	local w = S.normal(modus)
	if type(roh) ~= "table" then return w end
	local function aus(l: { number }?, v: any, sonst: number): number
		return if l and type(v) == "number" and table.find(l, v) then v else sonst
	end
	w.runden = aus(S.runden(modus, privat), roh.runden, w.runden)
	w.zeit = aus(S.zeiten(modus), roh.zeit, w.zeit)
	w.leute = aus(S.leute(modus, privat), roh.leute, w.leute)
	if S.botsWaehlbar(modus) and type(roh.bots) == "boolean" then w.bots = roh.bots end
	return w
end
function S.gleich(a: Wahl, b: Wahl): boolean
	return a.runden == b.runden and a.zeit == b.zeit and a.leute == b.leute and a.bots == b.bots
end

-- Längere Runden brauchen ein höheres Ziel (sonst wäre bei 20 Abschüssen Schluss, lange vor der Zeit), kürzere ein kleineres
function S.ziel(modus: string, zeit: number): number
	local n = Felder.IMMER[modus]
	if zeit <= 0 or not n or not n.ziel or modus == "kl" then return 0 end
	local soll = (n.ziel :: number) * zeit / n.zeit
	local best, ab = 0, math.huge
	for _, v in Felder.VON.ziel.liste :: { any } do
		if v > 0 and math.abs(v - soll) <= ab then best, ab = v, math.abs(v - soll) end
	end
	return best
end
-- Die Wahl als Satz für das Match
function S.satz(modus: string, w: Wahl, privat: boolean): Felder.Regeln
	local r: any = { modus = modus, zeit = w.zeit, ziel = S.ziel(modus, w.zeit) }
	if modus == "kl" then r.ziel = if w.runden == Felder.IMMER.kl.ziel then 0 else w.runden
	elseif modus == "zm" then r.wellen = w.runden
	else r.runden = w.runden end
	if privat then r.spieler = w.leute end
	if modus ~= "zm" then
		if w.leute ~= immer(modus) or privat then r.kaempfer = w.leute end
		if not w.bots then r.bots = 0 end
	end
	return Felder.sauber(r)
end
-- Zurück: Was zeigt das Menü zu einem Satz? (Der Gastgeber kann dort mehr drehen, als es hier Knöpfe gibt: Dann steht die normale Wahl da)
function S.vonSatz(r: Felder.Regeln): Wahl
	return S.sauber(r.modus, {
		runden = if r.modus == "kl" then (if r.ziel == 0 then Felder.IMMER.kl.ziel else r.ziel) elseif r.modus == "zm" then r.wellen else r.runden,
		zeit = r.zeit, leute = if r.modus == "zm" or r.kaempfer == 0 then r.spieler else r.kaempfer, bots = r.bots ~= 0,
	}, true)
end

-- Mehrere haben dieselbe Spielart gewählt: Bei jeder Einstellung gilt, was die meisten wollen; bei Gleichstand, wer zuerst gewählt hat
function S.mehrheit(modus: string, l: { Wahl }): Wahl
	if #l == 0 then return S.normal(modus) end
	local aus: any = {}
	for _, feld in { "runden", "zeit", "leute", "bots" } do
		local zahl: { [any]: number } = {}
		for _, w in l do
			local v = (w :: any)[feld]
			zahl[v] = (zahl[v] or 0) + 1
		end
		local best = 0
		for _, w in l do
			local v = (w :: any)[feld]
			if zahl[v] > best then best, aus[feld] = zahl[v], v end
		end
	end
	return aus
end

-- ---------- Texte (deutsch, übersetzt wird beim Anzeigen) ----------
function S.uhr(sek: number): string return string.format("%d:%02d", sek // 60, sek % 60) end
function S.rundenKopf(modus: string): string
	return if modus == "kl" then "Rundensiege" elseif modus == "zm" then "Letzte Welle" else "Runden"
end
function S.rundenText(n: number): string return if n == 0 then "Ohne Ende" else tostring(n) end
function S.zeitText(modus: string, z: number): string
	return S.uhr(if z > 0 then z else Felder.IMMER[modus].zeit)
end
-- Eine Zeile mit allem, was anders ist als sonst; nil = normale Runde
function S.kurzText(modus: string, w: Wahl): string?
	local n, t = S.normal(modus), {}
	if w.runden ~= n.runden then table.insert(t, S.rundenKopf(modus) .. ": " .. S.rundenText(w.runden)) end
	if w.zeit ~= 0 then table.insert(t, "Rundenlänge: " .. S.zeitText(modus, w.zeit)) end
	if w.leute ~= n.leute then table.insert(t, "Spielerzahl: " .. w.leute) end
	if w.bots ~= n.bots then table.insert(t, "Ohne Bots") end
	return if #t > 0 then table.concat(t, " · ") else nil
end

return S
