--!strict
-- Was man in einer privaten Runde einstellen kann: Felder, erlaubte Werte, Vorgaben, fertige Pakete. Nur Daten und Rechnungen, keine Texte
-- (Namen und Erklärungen stehen beim Menü). Server und Menü lesen dieselbe Liste; geprüft wird jeder Wunsch auf dem Server (R.sauber).
-- Die Vorgabe jedes Feldes heißt „wie im normalen Spiel“. 0 bedeutet bei Zahlen „wie immer“, wo es unten so steht.
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local RD: any = require(RS.Shared.RaketenDaten)
require(RS.Shared.Regeln) -- setzt die Spielzeit des Raketenkriegs auf 6 Minuten: muss vor R.IMMER geschehen, sonst stünden dort die 12 aus dem Browser-Spiel
require(RS.Shared.RkZusatz)
require(RS.Shared.RkWaren) -- hängen neue Raketen und Fähigkeiten an die erzeugten Listen an, bevor jemand sie liest
require(RS.Shared.KlPerks)

local R = {}
R.FASSUNG = 1 -- steht im gemerkten Stand; ändert sich die Bedeutung eines Feldes, zählt sie hoch
R.PLAETZE = 8 -- mehr Kämpfer (Menschen und Bots zusammen) gibt es nie, Zombies zählen nicht

export type Feld = {
	id: string, gruppe: string,
	art: string, -- „wahl“ (einer der Werte in liste), „schalter“ (an/aus), „mehrere“ (Kennung → true; alle an = Vorgabe)
	vorgabe: any, liste: { any }?,
	modi: { [string]: boolean }?, -- nur in diesen Spielarten zu sehen (nil: in allen)
	frei: boolean?, -- true: ändert am Kampf nichts, Coins und XP bleiben möglich
	extra: boolean?, -- gehört zu den Extras der Spielart: ohne sie ohne Wirkung (und dann immer auf der Vorgabe)
}

local function nur(...: string): { [string]: boolean }
	local t: { [string]: boolean } = {}
	for _, m in { ... } do t[m] = true end
	return t
end

R.MODI = { "dm", "tdm", "gg", "bz", "kl", "rk", "zm" }
local waffen: { string } = {}
for _, w in D.WAFFEN do table.insert(waffen, w.id) end
local raketen: { string } = {}
for _, r in RD.RAKETEN do
	if not r.rb then table.insert(raketen, r.id) end -- die Robo-Kapsel gibt es in Roblox nicht
end
local karten: { any } = { 0 } -- 0 = jedes Mal Zufall, sonst die Nummer der Karte
for i = 1, #D.KARTEN do table.insert(karten, i) end

R.FELDER = {
	-- Runde
	{ id = "modus", gruppe = "runde", art = "wahl", vorgabe = "dm", liste = R.MODI, frei = true },
	{ id = "karte", gruppe = "runde", art = "wahl", vorgabe = 0, liste = karten, modi = nur("dm", "tdm", "gg", "bz", "kl"), frei = true }, -- (Raketenkrieg und Zombies haben ihre eigene Karte)
	{ id = "spieler", gruppe = "runde", art = "wahl", vorgabe = 8, liste = { 1, 2, 3, 4, 5, 6, 7, 8 }, frei = true },
	{ id = "bots", gruppe = "runde", art = "wahl", vorgabe = -1, liste = { -1, 0, 1, 2, 3, 4, 5, 6, 7 }, modi = nur("dm", "tdm", "gg", "bz", "kl", "rk"), frei = true }, -- -1 = auffüllen wie immer
	{ id = "kaempfer", gruppe = "runde", art = "wahl", vorgabe = 0, liste = { 0, 2, 3, 4, 5, 6, 7, 8 }, modi = nur("dm", "tdm", "gg", "bz", "kl", "rk"), frei = true }, -- so viele stehen auf dem Feld, Menschen und Bots zusammen; 0 = wie immer
	{ id = "runden", gruppe = "runde", art = "wahl", vorgabe = 1, liste = { 1, 2, 3, 5 }, modi = nur("dm", "tdm", "gg", "bz", "rk"), frei = true }, -- so viele Matches hintereinander (Klassik zählt Rundensiege: „ziel“)
	{ id = "botStaerke", gruppe = "runde", art = "wahl", vorgabe = 0, liste = { 0, 1, 2, 3 }, modi = nur("dm", "tdm", "gg", "bz", "kl", "rk"), frei = true }, -- 0 = passend zu den Spielern, 1 leicht, 2 normal, 3 schwer
	{ id = "zeit", gruppe = "runde", art = "wahl", vorgabe = 0, liste = { 0, 60, 90, 120, 180, 240, 300, 360, 420, 480, 600, 900, 1200 }, modi = nur("dm", "tdm", "gg", "bz", "kl", "rk") }, -- Sekunden; in Klassik je Runde
	{ id = "ziel", gruppe = "runde", art = "wahl", vorgabe = 0, liste = { 0, 1, 2, 3, 5, 7, 10, 15, 20, 25, 30, 40, 50, 75, 100, 150, 200 }, modi = nur("dm", "tdm", "bz", "kl") },
	{ id = "extras", gruppe = "runde", art = "schalter", vorgabe = true, modi = nur("tdm", "kl", "rk") }, -- alles Neue der Spielart (Ereignisse, Belohnungen, Sonderrunden)
	-- Teams
	{ id = "teams", gruppe = "teams", art = "wahl", vorgabe = "koennen", liste = { "koennen", "zufall", "waehlen" }, modi = nur("tdm", "rk"), frei = true },
	{ id = "teamGroesse", gruppe = "teams", art = "wahl", vorgabe = 0, liste = { 0, 1, 2, 3, 4 }, modi = nur("tdm", "rk"), frei = true }, -- Kämpfer je Team, 0 = wie immer (Bots füllen genau auf diese Größe auf)
	{ id = "teamTreffbar", gruppe = "teams", art = "schalter", vorgabe = false, modi = nur("tdm", "rk") },
	-- Team-Deathmatch: welche Extras einzeln an sind (server/Tdmmehr.luau)
	{ id = "tdmNeu", gruppe = "tdm", art = "mehrere", vorgabe = true, liste = { "lohn", "marken", "zone", "verst", "gesucht", "hilfe", "schluss" }, modi = nur("tdm"), extra = true },
	-- Kampf
	{ id = "waffen", gruppe = "kampf", art = "mehrere", vorgabe = true, liste = waffen, modi = nur("dm", "tdm", "gg", "bz") }, -- true = alle
	{ id = "waffenArt", gruppe = "kampf", art = "wahl", vorgabe = "alle", liste = { "alle", "leicht", "sturm", "schrot", "scharf", "rakete" }, modi = nur("dm", "tdm", "bz") }, -- alle kämpfen nur mit dieser Sorte (R.WAFFENART); „waffen“ gilt vor ihr
	{ id = "leben", gruppe = "kampf", art = "wahl", vorgabe = 100, liste = { 25, 50, 75, 100, 150, 200, 300, 500 }, modi = nur("dm", "tdm", "gg", "kl", "rk", "zm") }, -- ab hier Prozent. Nicht in Blitz: Dort reicht immer ein Treffer
	{ id = "heilen", gruppe = "kampf", art = "wahl", vorgabe = "normal", liste = { "normal", "keine", "langsam", "schnell" }, modi = nur("dm", "tdm", "gg", "kl", "rk", "zm") }, -- von selbst heilen nach ein paar Sekunden ohne Treffer; normal: nur bei Zombies
	{ id = "tempo", gruppe = "kampf", art = "wahl", vorgabe = 100, liste = { 75, 90, 100, 115, 130, 150 } },
	{ id = "sprung", gruppe = "kampf", art = "wahl", vorgabe = 100, liste = { 50, 100, 150, 200, 300 } },
	{ id = "schwerkraft", gruppe = "kampf", art = "wahl", vorgabe = 100, liste = { 35, 50, 75, 100, 130 } },
	{ id = "schaden", gruppe = "kampf", art = "wahl", vorgabe = 100, liste = { 25, 50, 75, 100, 150, 200, 300 }, modi = nur("dm", "tdm", "gg", "kl", "rk", "zm") },
	{ id = "nachladen", gruppe = "kampf", art = "wahl", vorgabe = 100, liste = { 25, 50, 100, 150, 200 } }, -- Dauer des Nachladens
	{ id = "munition", gruppe = "kampf", art = "wahl", vorgabe = "normal", liste = { "normal", "halb", "doppelt", "endlos" } },
	{ id = "nurKopf", gruppe = "kampf", art = "schalter", vorgabe = false },
	{ id = "wieder", gruppe = "kampf", art = "wahl", vorgabe = 0, liste = { 0, 1, 2, 3, 5, 8, 12 }, modi = nur("dm", "tdm", "gg", "bz", "rk") }, -- Sekunden bis zum Wiederkommen
	-- Klassik
	{ id = "karten", gruppe = "kl", art = "wahl", vorgabe = 0, liste = { 0, 2, 3, 4 }, modi = nur("kl") }, -- Karten je Wahl; 0 = Sieger 3, alle anderen 4
	{ id = "startKarten", gruppe = "kl", art = "wahl", vorgabe = 0, liste = { 0, 1, 2, 3, 5, 8 }, modi = nur("kl") }, -- so viele zufällige Fähigkeiten hat jeder schon in Runde 1
	{ id = "besonders", gruppe = "kl", art = "wahl", vorgabe = "manchmal", liste = { "nie", "manchmal", "immer" }, modi = nur("kl"), extra = true }, -- Sonderrunden
	{ id = "ring", gruppe = "kl", art = "schalter", vorgabe = true, modi = nur("kl"), extra = true }, -- der Schrottring gegen Verstecken
	{ id = "klNeu", gruppe = "kl", art = "mehrere", vorgabe = true, liste = { "perks", "kombos", "mischen", "gold", "entsch", "zwei" }, modi = nur("kl"), extra = true }, -- die übrigen Extras einzeln (server/Klmehr.luau)
	-- Raketenkrieg
	{ id = "rkArt", gruppe = "rk", art = "wahl", vorgabe = "team", liste = { "team", "alle" }, modi = nur("rk"), frei = true }, -- zwei Basen oder jeder für sich mit eigener Stellung (shared/RkAlle.luau): eine gewöhnliche Spielart mit vollem Lohn
	{ id = "startSchrott", gruppe = "rk", art = "wahl", vorgabe = RD.START, liste = { 0, RD.START, 600, 1000, 2000, 4000 }, modi = nur("rk") },
	{ id = "einkommen", gruppe = "rk", art = "wahl", vorgabe = 100, liste = { 50, 100, 150, 200, 300 }, modi = nur("rk") },
	{ id = "kern", gruppe = "rk", art = "wahl", vorgabe = 100, liste = { 50, 75, 100, 150, 200 }, modi = nur("rk") },
	{ id = "rkPreis", gruppe = "rk", art = "wahl", vorgabe = 100, liste = { 50, 75, 100, 150, 200 }, modi = nur("rk") }, -- Preis aller Raketen
	{ id = "wetter", gruppe = "rk", art = "schalter", vorgabe = true, modi = nur("rk"), extra = true }, -- Sandsturm, EMP-Gewitter, Schrottregen
	{ id = "raketen", gruppe = "rk", art = "mehrere", vorgabe = true, liste = raketen, modi = nur("rk") },
	{ id = "rkNeu", gruppe = "rk", art = "mehrere", vorgabe = true, liste = { "wetter", "kiste", "kom", "stoer", "netz", "stufen", "funk", "not", "ueber" }, modi = nur("rk"), extra = true }, -- Extras einzeln (server/Rkmehr.luau); die neuen Raketen stehen in „raketen“
	-- Zombies
	-- Zombies: seit R-4.14 nirgends mehr wählbar (gilt() unten), es gelten immer diese Vorgaben: Welle 1, normale Härte, ohne Ende
	{ id = "startWelle", gruppe = "zm", art = "wahl", vorgabe = 1, liste = { 1, 5, 10, 20, 30, 40, 50, 75, 100 }, modi = nur("zm") },
	{ id = "haerte", gruppe = "zm", art = "wahl", vorgabe = 100, liste = { 50, 75, 100, 125, 150, 200 }, modi = nur("zm") },
	{ id = "bosse", gruppe = "zm", art = "wahl", vorgabe = "normal", liste = { "normal", "keine", "oft" }, modi = nur("zm") },
	{ id = "zmTempo", gruppe = "zm", art = "wahl", vorgabe = 100, liste = { 50, 75, 100, 125, 150 }, modi = nur("zm") }, -- wie schnell Zombies und Bosse laufen
	{ id = "zmStart", gruppe = "zm", art = "wahl", vorgabe = 0, liste = { 0, 1000, 2500, 5000, 10000 }, modi = nur("zm") }, -- so viele Punkte bekommt jeder zu Beginn obendrauf
	{ id = "zmPreise", gruppe = "zm", art = "wahl", vorgabe = 100, liste = { 50, 75, 100, 150, 200 }, modi = nur("zm") },
	{ id = "zmStrom", gruppe = "zm", art = "schalter", vorgabe = false, modi = nur("zm") }, -- der Strom ist von Anfang an da
} :: { Feld }
R.WAFFENART = { leicht = { glock = true, mp5 = true, deagle = true }, sturm = { ak47 = true, m4 = true, lmg = true }, schrot = { pump = true }, scharf = { sniper = true, jagd = true }, rakete = { rpg = true } } :: { [string]: { [string]: boolean } }

R.VON = {} :: { [string]: Feld }
for _, f in R.FELDER do R.VON[f.id] = f end

-- Was „wie immer“ heißt (für die Anzeige; die Zahlen selbst stehen in Main, Tabelle MODI, und tests/regelwahl vergleicht beide). Klassik: Sekunden je Runde
R.IMMER = { dm = { zeit = 360, ziel = 20 }, tdm = { zeit = 420, ziel = 50 }, gg = { zeit = 480 }, bz = { zeit = 180, ziel = 25 }, kl = { zeit = 150, ziel = 5 }, rk = { zeit = RD.ZEIT }, zm = {} } :: { [string]: { [string]: number } }
R.FUELLEN = 6 -- so viele Kämpfer stehen ohne eigene Regeln mindestens auf dem Feld (Blitz: R.PLAETZE)
-- So viele Bots sollen mitspielen (vorgabe = was das normale Spiel täte). Zweiter Wert: Die Zahl ist fest, nichts darf sie mehr nach oben ändern
function R.bots(satz: any, menschen: number, vorgabe: number): (number, boolean)
	local n, gr = satz.bots, satz.teamGroesse
	if gr > 0 then return math.max(0, gr * 2 - menschen), true end
	local k = satz.kaempfer
	if n ~= 0 and k > 0 then
		local soll = math.max(if menschen < 2 then 1 else 0, k - menschen)
		return if n < 0 then soll else math.min(soll, n), true
	end
	if n < 0 then return vorgabe, false end
	-- Zwei Teams: nie einer mehr auf einer Seite (ein Mensch und zwei Bots → drei Bots)
	if n > 0 and menschen > 0 and (satz.modus == "tdm" or satz.modus == "rk" and satz.rkArt ~= "alle") and (menschen + n) % 2 == 1 then n += 1 end
	return math.clamp(n, if menschen < 2 then 1 else 0, math.max(0, R.PLAETZE - menschen)), true -- allein gegen niemanden gäbe es kein Match
end
-- Sind alle Plätze besetzt: wie viele Bots stehen dann dabei? (wenigstens, höchstens – solange Neulinge mitspielen, bleiben bis zu drei)
function R.botsVoll(satz: any): (number, number)
	local m = satz.spieler
	local n, fest = R.bots(satz, m, math.max(0, (if satz.modus == "bz" then R.PLAETZE else R.FUELLEN) - m))
	return n, if fest or satz.modus == "bz" or satz.modus == "kl" or satz.modus == "rk" then n else math.max(n, 3)
end

-- Fertige Pakete: nur, was vom normalen Spiel abweicht. „modus“ fehlt, wo das Paket zu jeder Spielart passt.
R.PAKETE = {
	{ id = "normal", regeln = {} },
	{ id = "chaos", regeln = { tempo = 130, sprung = 200, schwerkraft = 50, munition = "doppelt", nachladen = 50, wieder = 1, startKarten = 3, besonders = "immer", einkommen = 300, startSchrott = 2000 } },
	{ id = "scharf", regeln = { modus = "dm", waffen = { sniper = true, jagd = true }, ziel = 15, leben = 100 } },
	{ id = "kopf", regeln = { modus = "tdm", nurKopf = true, ziel = 30 } },
	{ id = "mond", regeln = { schwerkraft = 35, sprung = 200, tempo = 90 } },
	{ id = "panzer", regeln = { leben = 300, tempo = 75, munition = "doppelt" } },
	{ id = "duell", regeln = { modus = "dm", spieler = 2, bots = 0, ziel = 10, zeit = 300 } },
	{ id = "ruhig", regeln = { leben = 200, botStaerke = 1, wieder = 2 } },
	{ id = "karten", regeln = { modus = "kl", startKarten = 5, ziel = 3, karten = 4 } },
	{ id = "raketen", regeln = { modus = "rk", kern = 200, startSchrott = 2000, einkommen = 300, zeit = 300 } }, -- doppelter Kern: Mit normalem war nach 82 bis 90 s schon Schluss (Bot-Runden), so sind es rund 150 bis 230 s
} :: { { id: string, regeln: { [string]: any } } }

export type Regeln = { [string]: any }

-- Alle Felder mit ihrer Vorgabe
function R.normal(modus: string?): Regeln
	local t: Regeln = {}
	for _, f in R.FELDER do t[f.id] = f.vorgabe end
	if modus and table.find(R.MODI, modus) then t.modus = modus end
	return t
end

local function gilt(f: Feld, modus: string): boolean
	if modus == "zm" and f.gruppe ~= "runde" then return false end -- Zombies: immer ohne Ende und für alle gleich. Nur, wie viele mitspielen, ist wählbar
	return f.modi == nil or f.modi[modus] == true
end
R.gilt = gilt

-- Darf man diese Karte in dieser Spielart fest einstellen? (dieselbe Regel wie bei der Abstimmung: Klassik nie auf den riesigen, Blitz nur dort)
function R.karteErlaubt(modus: string, nr: number): boolean
	if modus == "rk" or modus == "zm" then return false end -- haben ihre eigene Karte
	local k = D.KARTEN[nr]
	if not k then return false end
	if modus == "kl" then return not k.big end
	if modus == "bz" then return k.big == true end
	return true
end

-- Aus einem beliebigen Wunsch (kommt vom Spieler, aus dem Speicher oder ist Unsinn) wird immer ein vollständiger, erlaubter Satz.
-- Unbekannte Felder fallen weg, falsche Werte werden zur Vorgabe. Was in der gewählten Spielart nicht gilt, steht danach auf der Vorgabe.
function R.sauber(wunsch: any): Regeln
	local w: any = if type(wunsch) == "table" then wunsch else {}
	local t = R.normal(if type(w.modus) == "string" then w.modus else nil)
	for _, f in R.FELDER do
		local v = w[f.id]
		if v == nil or f.id == "modus" or not gilt(f, t.modus) then continue end
		if f.art == "schalter" then
			if type(v) == "boolean" then t[f.id] = v end
		elseif f.art == "wahl" then
			if (type(v) == "number" or type(v) == "string") and table.find(f.liste :: { any }, v) then t[f.id] = v end
		elseif type(v) == "table" then
			local an, n = {}, 0
			for _, id in f.liste :: { any } do
				if v[id] == true then
					an[id] = true
					n += 1
				end
			end
			if n > 0 and n < #(f.liste :: { any }) then t[f.id] = an end -- keine oder alle: wie immer
		end
	end
	if not t.extras then
		for _, f in R.FELDER do
			if f.extra then t[f.id] = f.vorgabe end
		end
	end
	if t.rkArt == "alle" then -- dort gibt es keine Teams
		t.teams, t.teamGroesse, t.teamTreffbar = R.VON.teams.vorgabe, 0, false
	end
	if t.karte > 0 and not R.karteErlaubt(t.modus, t.karte) then t.karte = 0 end
	-- Gun Game braucht mindestens drei verschiedene Waffen, sonst ist es nach zwei Abschüssen vorbei
	if t.modus == "gg" and type(t.waffen) == "table" then
		local n = 0
		for _ in t.waffen do n += 1 end
		if n < 3 then t.waffen = true end
	end
	return t
end

-- Weicht ein Feld ab, das den Kampf verändert?
function R.veraendert(t: Regeln): boolean
	for _, f in R.FELDER do
		if f.frei or not gilt(f, t.modus) or t[f.id] == f.vorgabe then continue end
		-- Länge und Ziel der Runde ändern am Kampf nichts. Nur sehr kurze Runden zählen: Dort kämen Siege im Minutentakt
		local wie = R.IMMER[t.modus]
		if (f.id == "zeit" or f.id == "ziel") and wie and wie[f.id] and t[f.id] >= wie[f.id] / 2 then continue end
		return true
	end
	return false
end

-- Nur die Abweichungen (klein genug für Speicher und Nachricht)
function R.kurz(t: Regeln): Regeln
	local k: Regeln = { modus = t.modus }
	for _, f in R.FELDER do
		if t[f.id] ~= f.vorgabe then k[f.id] = t[f.id] end
	end
	return k
end

return R
