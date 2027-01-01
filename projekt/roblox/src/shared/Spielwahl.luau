--!strict
-- Das Menü nach der Wahl einer Spielart: Runden, Rundenlänge, Spielerzahl, Bots. Welche Werte es je Spielart gibt, was sie im Match bedeuten
-- (Regelfelder.luau) und was gilt, wenn mehrere für dieselbe Spielart verschieden gewählt haben. Nur Rechnungen; Menü und Server lesen dieselbe Liste.
-- Der Server prüft jede Wahl mit S.sauber: Etwas anderes als die Knöpfe im Menü kommt nie an.
local RS = game:GetService("ReplicatedStorage")
local Felder = require(RS.Shared.Regelfelder)
local Namen = require(RS.Shared.Regelnamen)

local S = {}
-- runden: hintereinander gespielte Runden; in Klassik Rundensiege zum Gewinnen, bei Zombies die letzte Welle (0 = ohne Ende)
-- zeit: Sekunden je Runde, 0 = wie immer. leute: Kämpfer auf dem Feld, Menschen und Bots zusammen
-- mehr: was auf den weiteren Seiten anders ist als sonst (Kennung aus Regelfelder → Wert); fehlt etwas, gilt es wie immer
export type Wahl = { runden: number, zeit: number, leute: number, bots: boolean, mehr: { [string]: any }? }

S.RUNDEN = { kl = { 3, 5, 7, 10 }, zm = { 0, 10, 20, 30, 50 } } :: { [string]: { number } }
local RUNDEN = { 1, 2, 3, 5 }
S.OFFEN_RUNDEN = 3 -- öffentlich höchstens so viele hintereinander: Wer dazukommt, soll nicht eine halbe Stunde auf die nächste Abstimmung warten
-- Nie kürzer als die halbe gewohnte Zeit: Sonst ließen sich Siege und Kisten im Minutentakt abholen
S.ZEITEN = { dm = { 180, 0, 600, 900 }, tdm = { 240, 0, 600, 900 }, gg = { 240, 0, 600, 900 }, bz = { 90, 0, 300, 600 }, kl = { 90, 0, 240, 300 }, rk = { 180, 0, 600, 900 } } :: { [string]: { number } }
local LEUTE, PAARE, GRUPPE = { 2, 3, 4, 5, 6, 7, 8 }, { 2, 4, 6, 8 }, { 1, 2, 3, 4, 6, 8 }

-- ---------- Weitere Seiten: je Spielart das, was dort am meisten ändert ----------
-- Werte ohne Liste: die Karte (alle, die in der Spielart erlaubt sind)
local BOTS, LEBEN, TEMPO, MAGAZIN, NEIN = { 0, 1, 2, 3 }, { 50, 100, 150, 200, 300 }, { 75, 100, 115, 130, 150 }, { "normal", "halb", "doppelt", "endlos" }, { false, true }
local LAUF, SPRUNG, SCHWER, SCHADEN, LADEN, WARTEN = "Bewegung", { 100, 150, 200, 300 }, { 35, 50, 75, 100 }, { 50, 100, 150, 200, 300 }, { 50, 100, 150, 200 }, { 0, 1, 3, 5, 8 }
local WAFFEN, HEILEN, HEILEN_ZM = { "alle", "leicht", "sturm", "schrot", "scharf" }, { "normal", "langsam", "schnell" }, { "normal", "keine", "schnell" }
-- seite: der Reiter, auf dem die Zeile steht. Höchstens vier Zeilen je Reiter: So viele passen auch auf das kleinste Handy
type Reihe = { id: string, werte: { any }?, seite: string }
local function seiten(l: { { any } }): { Reihe }
	local aus: { Reihe } = {}
	for _, s in l do
		for i = 2, #s do
			local q = s[i]
			table.insert(aus, { id = q[1], werte = q[2], seite = s[1] })
		end
	end
	return aus
end
-- Der Reiter „Bots“ steht in jeder Spielart mit Bots an zweiter Stelle: wie stark und wie viele (-1 = auffüllen wie immer; „Ohne Bots“ steht auf der ersten Seite)
local BOT: { any }, KARTE, KOPF = { "Bots", { "botStaerke", BOTS }, { "bots", { -1, 1, 2, 3, 4, 5, 6, 7 } } }, { "karte" }, { "nurKopf", NEIN }
S.MEHR = {
	dm = seiten({ BOT, { "Regeln", KARTE, { "wieder", WARTEN }, KOPF }, { "Kampf", { "leben", LEBEN }, { "heilen", HEILEN }, { "schaden", SCHADEN } },
		{ "Waffen", { "waffenArt", WAFFEN }, { "munition", MAGAZIN }, { "nachladen", LADEN } }, { LAUF, { "tempo", TEMPO }, { "sprung", SPRUNG }, { "schwerkraft", SCHWER } } }),
	tdm = seiten({ BOT, { "Regeln", KARTE, { "teams", { "koennen", "zufall" } }, { "extras", { true, false } } }, { "Kampf", { "leben", LEBEN }, { "heilen", HEILEN }, { "schaden", SCHADEN }, { "wieder", WARTEN } },
		{ "Waffen", { "waffenArt", WAFFEN }, { "munition", MAGAZIN }, KOPF, { "teamTreffbar", NEIN } }, { LAUF, { "tempo", TEMPO }, { "schwerkraft", SCHWER } } }),
	gg = seiten({ BOT, { "Regeln", KARTE, { "wieder", WARTEN }, KOPF }, { "Kampf", { "leben", LEBEN }, { "heilen", HEILEN }, { "schaden", SCHADEN } },
		{ "Waffen", { "munition", MAGAZIN }, { "nachladen", LADEN } }, { LAUF, { "tempo", TEMPO }, { "sprung", SPRUNG }, { "schwerkraft", SCHWER } } }),
	bz = seiten({ BOT, { "Regeln", KARTE, { "wieder", WARTEN }, KOPF }, { "Waffen", { "waffenArt", WAFFEN }, { "munition", MAGAZIN }, { "nachladen", LADEN } },
		{ LAUF, { "tempo", TEMPO }, { "sprung", SPRUNG }, { "schwerkraft", SCHWER } } }),
	kl = seiten({ BOT, { "Regeln", KARTE, { "extras", { true, false } } }, { "Fähigkeiten", { "startKarten", { 0, 1, 2, 3, 5 } }, { "karten", { 0, 2, 3, 4 } }, { "besonders", { "nie", "manchmal", "immer" } }, { "ring", { true, false } } },
		{ "Kampf", { "leben", LEBEN }, { "heilen", HEILEN }, { "schaden", SCHADEN }, { "munition", MAGAZIN } }, { LAUF, { "tempo", TEMPO }, { "sprung", SPRUNG }, { "schwerkraft", SCHWER } } }),
	rk = seiten({ BOT, { "Regeln", { "rkArt", { "team", "alle" } }, { "extras", { true, false } }, { "wetter", { true, false } } },
		{ "Basis", { "startSchrott", { 300, 600, 1000, 2000, 4000 } }, { "einkommen", { 50, 100, 150, 200, 300 } }, { "rkPreis", { 50, 75, 100, 150, 200 } }, { "kern", { 50, 100, 150, 200 } } },
		{ "Kampf", { "leben", LEBEN }, { "heilen", HEILEN }, { "wieder", WARTEN }, { "teamTreffbar", NEIN } }, { LAUF, { "tempo", TEMPO }, { "schwerkraft", SCHWER } } }),
	zm = seiten({ { "Wellen", { "startWelle", { 1, 10, 20, 30, 50 } }, { "haerte", { 50, 75, 100, 150, 200 } }, { "zmTempo", { 50, 75, 100, 125, 150 } }, { "bosse", { "normal", "keine", "oft" } } },
		{ "Kaufen", { "zmStart", { 0, 1000, 2500, 5000, 10000 } }, { "zmPreise", { 50, 75, 100, 150, 200 } }, { "zmStrom", NEIN } },
		{ "Kampf", { "leben", LEBEN }, { "heilen", HEILEN_ZM }, { "schaden", SCHADEN }, { "munition", MAGAZIN } }, { LAUF, { "tempo", TEMPO }, { "sprung", SPRUNG }, { "schwerkraft", SCHWER } } }),
} :: { [string]: { Reihe } }
-- Die Reiter einer Spielart in ihrer Reihenfolge
function S.reiter(modus: string): { string }
	local l: { string } = {}
	for _, q in S.MEHR[modus] or {} do
		if l[#l] ~= q.seite then table.insert(l, q.seite) end
	end
	return l
end
function S.mehrWerte(modus: string, reihe: Reihe): { any }
	if reihe.werte then return reihe.werte end
	local l = {}
	for _, v in Felder.VON[reihe.id].liste :: { any } do
		if v <= 0 or Felder.karteErlaubt(modus, v) then table.insert(l, v) end
	end
	return l
end
function S.mehrWert(w: Wahl, id: string): any
	local v = if w.mehr then w.mehr[id] else nil
	if v == nil then return Felder.VON[id].vorgabe end
	return v
end

-- Wirkt diese Zeile bei dieser Wahl überhaupt? (Ohne Extras gibt es weder Wetter noch Sonderrunden, bei „Alle gegen alle“ kein eigenes Team)
function S.wirkt(w: Wahl, id: string): boolean
	if Felder.VON[id].extra and S.mehrWert(w, "extras") == false then return false end
	return not (id == "teamTreffbar" and S.mehrWert(w, "rkArt") == "alle")
end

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
	return { runden = if modus == "kl" then Felder.IMMER.kl.ziel elseif modus == "zm" then 0 else 1, zeit = 0, leute = immer(modus), bots = modus ~= "zm", mehr = {} }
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
	if type(roh.mehr) == "table" then
		local mehr = {}
		for _, reihe in S.MEHR[modus] or {} do
			local v = roh.mehr[reihe.id]
			if reihe.id == "bots" and not w.bots then continue end -- „Ohne Bots“ gilt vor jeder Zahl
			if v ~= nil and v ~= Felder.VON[reihe.id].vorgabe and table.find(S.mehrWerte(modus, reihe), v) then mehr[reihe.id] = v end
		end
		w.mehr = mehr
	end
	return w
end
function S.gleich(a: Wahl, b: Wahl): boolean
	for _, w in { a, b } do
		for id in w.mehr or {} do
			if S.mehrWert(a, id) ~= S.mehrWert(b, id) then return false end
		end
	end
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
	if modus ~= "zm" and w.bots and S.mehrWert(w, "bots") > 0 then
		-- feste Zahl der Bots: Sie gilt statt der Spielerzahl. Kommen Freunde dazu, bleiben es so viele (Regelfelder.bots); alle Plätze stehen offen
		if privat then r.spieler = Felder.PLAETZE end
	elseif modus ~= "zm" then
		if w.leute ~= immer(modus) or privat then r.kaempfer = w.leute end
		if not w.bots then r.bots = 0 end
		if S.mehrWert(w, "rkArt") == "alle" then r.kaempfer = w.leute end -- (dort sind sonst acht dabei, im Menü steht aber diese Zahl)
	end
	for id, v in w.mehr or {} do r[id] = v end
	return Felder.sauber(r)
end
-- Ändert die Wahl etwas am Kampf? Dann gibt es für die Runde keine Coins und XP (sonst ließen sie sich mit 300 % Leben im Schlaf verdienen)
function S.spass(modus: string, w: Wahl): boolean
	return Felder.veraendert(S.satz(modus, w, false))
end
-- Zurück: Was zeigt das Menü zu einem Satz? (Der Gastgeber kann dort mehr drehen, als es hier Knöpfe gibt: Dann steht die normale Wahl da)
function S.vonSatz(r: Felder.Regeln): Wahl
	local mehr = {}
	for _, reihe in S.MEHR[r.modus] or {} do mehr[reihe.id] = r[reihe.id] end
	local leute: number? = if r.modus == "zm" or r.kaempfer == 0 then r.spieler else r.kaempfer
	if r.modus ~= "zm" and r.bots > 0 then leute = if r.rkArt == "alle" then Felder.PLAETZE else nil end -- feste Zahl der Bots: keine eigene Spielerzahl
	return S.sauber(r.modus, {
		mehr = mehr,
		runden = if r.modus == "kl" then (if r.ziel == 0 then Felder.IMMER.kl.ziel else r.ziel) elseif r.modus == "zm" then r.wellen else r.runden,
		zeit = r.zeit, leute = leute, bots = r.bots ~= 0,
	}, true)
end

-- Mehrere haben dieselbe Spielart gewählt: Bei jeder Einstellung gilt, was die meisten wollen; bei Gleichstand, wer zuerst gewählt hat.
-- Was am Kampf etwas ändert (und damit Coins und XP kostet), gilt nur, wenn alle auf dem Server es genauso eingestellt haben: Niemand verliert
-- seinen Lohn, weil ein anderer es so wollte. menschen = so viele spielen mit (nil: nur die, die gewählt haben)
function S.mehrheit(modus: string, l: { Wahl }, menschen: number?): Wahl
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
	aus.mehr = {}
	for _, reihe in S.MEHR[modus] or {} do
		local id, zahl, best, wert = reihe.id, {} :: { [any]: number }, 0, nil :: any
		for _, w in l do
			local v = S.mehrWert(w, id)
			zahl[v] = (zahl[v] or 0) + 1
		end
		for _, w in l do
			local v = S.mehrWert(w, id)
			if zahl[v] > best then best, wert = zahl[v], v end
		end
		-- Raketenkrieg: „Alle gegen alle“ nur, wenn es mehr wollen als das Team-Spiel
		if id == "rkArt" and (zahl.alle or 0) <= (zahl.team or 0) then wert = "team" end
		if wert ~= Felder.VON[id].vorgabe and (Felder.VON[id].frei or best >= math.max(#l, menschen or 0)) then aus.mehr[id] = wert end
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
	if w.leute ~= n.leute and not (w.bots and S.mehrWert(w, "bots") > 0) then table.insert(t, "Spielerzahl: " .. w.leute) end
	if w.bots ~= n.bots then table.insert(t, "Ohne Bots") end
	for _, reihe in S.MEHR[modus] or {} do
		local v = S.mehrWert(w, reihe.id)
		if v ~= Felder.VON[reihe.id].vorgabe and S.wirkt(w, reihe.id) then table.insert(t, Namen.NAMEN[reihe.id] .. ": " .. Namen.wertName(reihe.id, v)) end
	end
	return if #t > 0 then table.concat(t, " · ") else nil
end

return S
