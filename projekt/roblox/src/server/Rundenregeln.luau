--!strict
-- Die Regeln der laufenden Runde. ALLE Stellen auf dem Server, die Zeit, Ziel, Leben, Tempo, Schwerkraft, Bots … brauchen, fragen hier nach und geben
-- ihren gewohnten Wert als „vorgabe“ mit. Ohne eigene Regeln kommt genau diese Vorgabe zurück: Normale Runden laufen Zahl für Zahl wie vorher.
-- Zwei Schichten: „satz“ gilt für das ganze Match (private Runde), „auflage“ legt sich kurz darüber (Sonderrunde in Klassik).
-- Dieses Modul braucht keines der anderen Server-Module; darum dürfen alle es laden.
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local Felder = require(RS.Shared.Regelfelder)

local G = {}
G.SCHWERKRAFT = 93.75
G.SPRUNG = 3.85
G.privat = false -- diese Runde ist eine private (eigener oder gemieteter Server): kein Lernen, keine Erfolge, keine Bestenliste
G.satz = Felder.normal() -- vollständig und geprüft
G.auflage = nil :: Felder.Regeln?
G.teamWunsch = {} :: { [number]: number } -- UserId → Team 0 oder 1 (Privat.luau füllt es, wenn die Teams selbst gewählt werden)

local function anwenden()
	workspace.Gravity = G.SCHWERKRAFT * G.wert("schwerkraft") / 100
end

function G.wert(id: string): any
	local a = G.auflage
	if a and a[id] ~= nil then return a[id] end
	return G.satz[id]
end

function G.vorgabe(id: string): any
	return Felder.VON[id].vorgabe
end

-- Beim Start eines Matches: wunsch = nil im normalen Spiel, sonst die Einstellungen der privaten Runde
function G.beginn(modus: string, wunsch: any?, privat: boolean?)
	G.auflage = nil
	local w: any = if type(wunsch) == "table" then table.clone(wunsch) else {}
	w.modus = modus
	G.satz = Felder.sauber(w)
	-- Öffentlich mit geänderten Kampfregeln (am Portal eingestellt): gewertet wie eine private Runde, also ohne Coins, XP, Erfolge und Lernen
	G.privat = privat == true or Felder.veraendert(G.satz)
	anwenden()
end
-- Nach dem Match: Lobby und Abstimmung laufen immer mit den normalen Werten
function G.ende()
	G.auflage, G.privat = nil, false
	G.satz = Felder.normal()
	anwenden()
end
-- Kurz andere Werte (Klassik: Sonderrunde); nil nimmt sie wieder weg. Erlaubt ist nur, was auch einstellbar ist
function G.auflegen(werte: Felder.Regeln?)
	G.auflage = nil
	if werte then
		local w = table.clone(werte)
		w.modus = G.satz.modus
		local sauber, a = Felder.sauber(w), {}
		for id in werte do
			if Felder.VON[id] and id ~= "modus" then a[id] = sauber[id] end
		end
		G.auflage = a
	end
	anwenden()
end

-- ---------- Ablauf ----------
function G.sek(vorgabe: number): number -- Länge des Matches (Klassik: der Runde) in Sekunden
	local z = G.wert("zeit")
	return if z > 0 then z else vorgabe
end
function G.ziel(vorgabe: number): number
	local z = G.wert("ziel")
	return if z > 0 and vorgabe > 0 then z else vorgabe
end
function G.wiederSek(vorgabe: number?): number?
	local w = G.wert("wieder")
	return if vorgabe and w > 0 then w else vorgabe
end
function G.extras(): boolean
	return G.wert("extras") == true
end
-- Einzelne Extras: In privaten Runden lässt sich jedes für sich abstellen. Ohne eigene Regeln ist alles an
local NEU: { [string]: string } = { tdm = "tdmNeu", kl = "klNeu", rk = "rkNeu" }
function G.neu(id: string): boolean
	local feld = NEU[G.satz.modus]
	local v = if feld then G.wert(feld) else true
	return v == true or v[id] == true
end
-- Für die Anzeige: was abgestellt ist (nil: nichts)
function G.neuAus(): { [string]: boolean }?
	local feld = NEU[G.satz.modus]
	if not feld or G.wert(feld) == true then return nil end
	local aus: { [string]: boolean } = {}
	for _, id in Felder.VON[feld].liste :: { any } do
		if not G.neu(id) then aus[id] = true end
	end
	return aus
end
-- So viele Bots sollen mitspielen (vorgabe = was das normale Spiel täte). Zweiter Wert: Die Zahl ist fest, nichts darf sie mehr nach oben ändern
function G.bots(menschen: number, vorgabe: number): (number, boolean)
	return Felder.bots(G.satz, menschen, vorgabe)
end
function G.team(sp: Player): number?
	return if G.wert("teams") == "waehlen" then G.teamWunsch[sp.UserId] else nil
end
function G.festeKarte(): number?
	local k = G.wert("karte")
	return if k > 0 then k else nil
end
-- Karten je Wahl in Klassik
function G.karten(vorgabe: number): number
	local k = G.wert("karten")
	return if k > 0 then k else vorgabe
end

-- ---------- Kämpfer ----------
local STAERKE = { 0.3, 1.2, 2.6 } -- leicht, mittel, schwer: Können, gegen das die Bots spielen (Kampf.koennen: 0 bis 3)
function G.botKoennen(): number?
	return STAERKE[G.wert("botStaerke")]
end
function G.leben(vorgabe: number): number
	return vorgabe * G.wert("leben") / 100
end
-- Welche Waffen sind erlaubt? true = alle. Einzeln gewählte (private Runde) gehen vor der Waffenart
local function erlaubt(): any
	local an = G.wert("waffen")
	return if an ~= true then an else Felder.WAFFENART[G.wert("waffenArt")] or true
end
-- Von selbst heilen: Leben je Sekunde und wie lange man dafür nicht getroffen worden sein darf. vorgabe = was die Spielart sonst tut
local HEILEN: { [string]: { number } } = { keine = { 0, 0 }, langsam = { 4, 4 }, schnell = { 15, 3 } }
function G.heilen(je: number, pause: number): (number, number)
	local h = HEILEN[G.wert("heilen")]
	if h then return h[1], h[2] end
	return je, pause
end
-- Waffe, die man wirklich in die Hand bekommt: die eigene, wenn sie erlaubt ist, sonst die erste erlaubte
function G.waffe(wi: number): number
	local an = erlaubt()
	if an == true or (D.WAFFEN[wi] and an[D.WAFFEN[wi].id]) then return wi end
	for i, w in D.WAFFEN do
		if an[w.id] then return i end
	end
	return wi
end
-- Aus einer Liste von Waffen-Nummern die erlaubten (Gun Game, Blitz). Bleibt nichts übrig, gelten alle erlaubten Waffen überhaupt
function G.waffenliste(l: { number }): { number }
	local an = erlaubt()
	if an == true then return l end
	local aus: { number } = {}
	for _, i in l do
		if an[D.WAFFEN[i].id] then table.insert(aus, i) end
	end
	if #aus == 0 then
		for i, w in D.WAFFEN do
			if an[w.id] then table.insert(aus, i) end
		end
	end
	return aus
end
-- Werte einer Waffe (frisch aus R.waffe oder R.perkWerte) nach den Regeln ändern. Der Spieler bekommt genau diese Werte geschickt, und der
-- Schummel-Schutz rechnet mit ihnen: Mehr Tempo gilt darum nirgends als Schummeln.
function G.werte(w: any): any
	local tempo, sprung, laden, mun = G.wert("tempo"), G.wert("sprung"), G.wert("nachladen"), G.wert("munition")
	if tempo ~= 100 then w.spd *= tempo / 100 end
	if sprung ~= 100 then w.sprung *= sprung / 100 end
	if laden ~= 100 then w.reload *= laden / 100 end
	if mun == "doppelt" then
		w.mag *= 2
	elseif mun == "halb" then
		w.mag = math.max(1, math.floor(w.mag / 2 + 0.5))
	elseif mun == "endlos" then
		w.endlos = true -- jeder Schuss lässt das Magazin voll (Kampf.luau und Waffe.luau)
	end
	return w
end
-- Schaden eines Kämpfers an einem anderen, bevor irgendetwas ihn mindert. 0 = zählt nicht (nur Kopftreffer).
-- explosiv: Raketenwerfer trifft nie „den Kopf“, darum gilt sein Volltreffer
function G.treffer(betrag: number, kopf: boolean, explosiv: boolean): number
	if G.wert("nurKopf") and not kopf and not explosiv then return 0 end
	local mal = G.wert("schaden")
	return if mal == 100 then betrag else betrag * mal / 100
end

-- ---------- Lohn ----------
-- Anteil an Coins und XP: 1 im normalen Spiel; privat höchstens die Hälfte, und das nur mit normalen Regeln und einem zweiten echten Spieler
G.LOHN_PRIVAT = 0.5
function G.lohn(mitEchten: boolean): number
	if not G.privat then return 1 end
	return if mitEchten and not Felder.veraendert(G.satz) then G.LOHN_PRIVAT else 0
end
-- Für die Anzeige beim Spieler: die Abweichungen; nil in einer Runde wie immer
function G.kurz(): Felder.Regeln?
	if G.privat then return Felder.kurz(G.satz) end
	local k = Felder.kurz(G.satz) -- öffentlich nur, wenn an den Portalen etwas anderes eingestellt wurde (Spielwahl.luau)
	k.modus = nil
	return if next(k) then k else nil
end

return G
