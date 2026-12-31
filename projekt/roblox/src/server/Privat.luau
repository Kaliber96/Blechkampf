--!strict
-- Private Runden: eröffnen, mit Code beitreten, Warteraum. Main fragt nur diese Funktionen; solange P.an falsch ist, läuft alles wie im öffentlichen Spiel.
-- Eröffnen: Der Server prüft den Wunsch, legt Code und Einstellungen ab (Privatwechsel.luau), speichert den Spielstand und schickt den Spieler auf einen
-- eigenen Server. Dort liest der neue Server die Einstellungen, zeigt den Code und wartet, bis der Gastgeber startet.
-- Gastgeber ist, wer eröffnet hat; geht er, übernimmt nach 10 s, wer am längsten da ist. Hinauswerfen gibt es nicht.
-- In Studio gibt es keinen Serverwechsel: Dort wird der eigene Test-Server selbst zur privaten Runde, zum Ausprobieren.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local Felder = require(RS.Shared.Regelfelder)
local Spielwahl = require(RS.Shared.Spielwahl)
local Netz = require(RS.Shared.Netz)
local Wechsel = require(script.Parent.Privatwechsel)
local Tor = require(script.Parent.Privattor)
local Regelwerk = require(script.Parent.Rundenregeln)
local Spielstand: any = require(script.Parent.Spielstand)

local P = {}
P.an = false -- dieser Server ist eine private Runde
P.welt = nil :: any -- was Main bereitstellt (siehe dort „local welt“)
P.START_SEK = 5 -- so lange läuft der Start herunter, nachdem der Gastgeber gedrückt hat
P.ERBE_SEK = 10 -- so lange wartet die Runde auf einen Gastgeber, der weg ist
P.ERNEUERN = 600
P.startAb = nil :: number? -- dann beginnt das Match; nil = der Gastgeber hat noch nicht gestartet

local bereit = false -- die Einstellungen sind gelesen
local kennung: any = nil -- Text, solange dieser Server privat ist
local code: any = nil -- Text, solange die Runde steht
local regeln = Felder.normal()
local gast = 0 -- UserId des Gastgebers
local gastWeg: number? = nil -- seit wann er fehlt
local folge: { Player } = {} -- wer da ist, in der Reihenfolge der Ankunft
local karteVor = 0
local karteNeu: number? = nil -- schon ausgewählt, weil die Karte während des Countdowns gebaut wird
local karteFuer = "" -- für diese Einstellungen
local beschaeftigt: { [Player]: boolean } = {} -- eine Bitte ist noch unterwegs
local letzte: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
local schreibAb: number? = nil

local GRUND: { [string]: string } = {
	speicher = "Gerade klappt es nicht. Versuch es gleich noch einmal.",
	fehlt = "Diesen Code gibt es nicht (mehr).",
	voll = "Diese private Runde ist voll.",
	raus = "In diese Runde kannst du nicht zurück.",
	sperre = "Zu oft falsch getippt. Warte zwei Minuten.",
	wechsel = "Der Wechsel hat nicht geklappt. Versuch es gleich noch einmal.",
}
local function sagen(sp: Player, text: string, gut: boolean?)
	P.welt.melden(text, gut == true, sp)
end
local function neuerStand()
	P.welt.senden()
end
local function gastgeber(): Player?
	for _, sp in folge do
		if sp.UserId == gast then return sp end
	end
	return nil
end

-- ---------- Ablage ----------
local function ablegen()
	local k, c = kennung, code
	if not k or not c then return end
	Wechsel.schreiben(k, { c = c, w = Felder.kurz(regeln), h = gast, n = #folge, m = regeln.spieler, v = Wechsel.FASSUNG })
end
-- Mehrere Änderungen kurz hintereinander (Gastgeber tippt sich durch) ergeben nur ein Schreiben
local function baldAblegen()
	if schreibAb then return end
	schreibAb = os.clock() + 2
	os.spaeter(2, function()
		schreibAb = nil
		ablegen()
	end)
end
local function merken(sp: Player, r: Felder.Regeln)
	local p = Spielstand.von(sp)
	if p then p.pe = Felder.kurz(r) end
end

-- ---------- Diesen Server zur privaten Runde machen ----------
local function einlesen()
	local k = kennung :: string
	for versuch = 1, 5 do
		local ok, r = Wechsel.lesen(k)
		if ok and r then
			code, regeln, gast = r.c, Felder.sauber(r.w), r.h
			break
		end
		-- (der Eintrag kann eine Sekunde nach dem Spieler ankommen)
		if versuch < 5 then task.wait(1) end
	end
	if not code then
		-- Nichts gefunden: normale Einstellungen, wer zuerst da war, ist Gastgeber, und es gibt einen neuen Code
		if folge[1] then gast = folge[1].UserId end
		code = Wechsel.anlegen(k, regeln, gast)
	end
	if gast == 0 and folge[1] then gast = folge[1].UserId end
	bereit = true
	Tor.zeigen(code)
	baldAblegen()
	neuerStand()
end
local function auf(k: string)
	P.an, kennung = true, k
	bereit, code, P.startAb = false, nil, nil
	task.spawn(einlesen)
	task.spawn(function()
		while P.an and kennung == k do
			task.wait(P.ERNEUERN)
			if P.an and kennung == k and code then
				Wechsel.erneuern(k, code)
				ablegen()
			end
		end
	end)
end

function P.start(welt: any)
	P.welt = welt
	Wechsel.gescheitert = function(sp: Player, grund: string)
		sagen(sp, GRUND[grund] or GRUND.wechsel)
	end
	Wechsel.dauert = function(sp: Player)
		sagen(sp, "Der Wechsel dauert länger als sonst. Bitte warte noch.", true)
	end
	Wechsel.start()
	if Wechsel.lage() == "privat" then auf(game.PrivateServerId) end
end

-- ---------- Kommen und gehen ----------
-- Spieler ist da und sein Stand ist geladen. Falsch: Er darf nicht mitspielen (voll) und wird schon zurückgeschickt
function P.dazu(sp: Player): boolean
	if not table.find(folge, sp) then table.insert(folge, sp) end
	if not P.an then
		-- Über die Einladung eines Freundes gekommen: Der Code steht in den Startdaten. Er wird wie ein getippter geprüft
		local ok, d = pcall(function(): any return (sp :: any):GetJoinData() end)
		local c = if ok and type(d) == "table" and type(d.LaunchData) == "string" then Wechsel.lesbar(string.match(d.LaunchData, "^p:(%w+)$")) else nil
		if c then Netz.holen("Effekt"):FireClient(sp, "pr_einladung", { code = c }) end
		return true
	end
	if kennung then task.spawn(Wechsel.platzFrei, kennung :: any, sp.UserId) end -- der zugesagte Platz ist eingelöst
	if bereit and #folge > regeln.spieler and sp.UserId ~= gast then
		table.remove(folge, table.find(folge, sp) :: number)
		sagen(sp, GRUND.voll)
		Wechsel.bringen(sp, nil)
		return false
	end
	if gast == 0 and bereit then gast = sp.UserId end
	baldAblegen()
	return true
end
function P.geht(sp: Player)
	local i = table.find(folge, sp)
	if i then table.remove(folge, i) end
	beschaeftigt[sp] = nil
	Regelwerk.teamWunsch[sp.UserId] = nil
	if P.an then baldAblegen() end
end
-- Fehlt der Gastgeber, übernimmt nach einer kurzen Frist, wer am längsten da ist
local function erben(jetzt: number)
	if not bereit or gastgeber() then
		gastWeg = nil
		return
	end
	gastWeg = gastWeg or jetzt
	local naechster = folge[1]
	if naechster and jetzt - (gastWeg :: number) >= P.ERBE_SEK then
		gast, gastWeg = naechster.UserId, nil
		sagen(naechster, "Du bist jetzt Gastgeber dieser Runde.", true)
		baldAblegen()
		neuerStand()
	end
end

-- ---------- Warteraum ----------
local function karteWaehlen(): number
	if regeln.karte > 0 then return regeln.karte end
	local l: { number } = {}
	for i in D.KARTEN do
		if i ~= karteVor and (Felder.karteErlaubt(regeln.modus, i) or regeln.modus == "rk" or regeln.modus == "zm") then table.insert(l, i) end
	end
	return l[math.random(1, #l)]
end
-- Alle 0,25 s, solange der Warteraum offen ist (Phase „pause“ und P.an). Ergebnis: nil = weiter warten, sonst der Start { modus, karte, regeln }
local function naechsteKarte(): number
	local fuer = regeln.modus .. "/" .. tostring(regeln.karte)
	if not karteNeu or karteFuer ~= fuer then karteNeu, karteFuer = karteWaehlen(), fuer end
	return karteNeu :: number
end
-- Der Start läuft herunter: Was kommt gleich? (nil: noch nichts)
function P.naechste(): any
	return if P.startAb then { modus = regeln.modus, karte = naechsteKarte() } else nil
end
function P.warten(): any
	local jetzt = os.clock()
	erben(jetzt)
	if P.startAb and (not bereit or #folge == 0) then P.startAb = nil end
	if not P.startAb or jetzt < P.startAb then return nil end
	P.startAb = nil
	karteVor = naechsteKarte()
	karteNeu = nil
	return { modus = regeln.modus, karte = karteVor, regeln = table.clone(regeln) }
end
-- Die Halle steht: das Tor dazustellen (in jeder Lobby, auch der öffentlichen)
function P.halle()
	Tor.bauen(P.an)
	if P.an then Tor.zeigen(code) end
end
-- Das Match ist vorbei, der Warteraum geht wieder auf
function P.zurueck()
	P.startAb = nil
end
-- Was auf den Bildschirmen der Halle steht
function P.schild(): (string, string)
	local s = P.startAb
	if s then return "Start in " .. math.max(0, math.ceil(s - os.clock())) .. " s", "Gleich geht es los" end
	return "Warteraum", "Der Gastgeber startet die Runde im Menü"
end
-- Teil des Standes nur für diesen Spieler (s.privat); nil im öffentlichen Spiel
function P.stand(sp: Player): any
	if not P.an then return nil end
	local leute: { any } = {}
	for i, x in folge do
		leute[i] = { n = x.DisplayName, u = x.UserId, g = x.UserId == gast or nil, t = if regeln.teams == "waehlen" then Regelwerk.teamWunsch[x.UserId] else nil }
	end
	return { code = code, bereit = bereit, gast = sp.UserId == gast, leute = leute, max = regeln.spieler, regeln = Felder.kurz(regeln), start = P.startAb ~= nil }
end

-- ---------- Bitten der Spieler ----------
-- Wunsch aus dem Menü: entweder { modus, wahl } (die Knöpfe nach der Wahl der Spielart) oder { regeln } (Seite „Eigene Regeln“)
local function gelesen(wert: any): Felder.Regeln?
	if type(wert) ~= "table" then return nil end
	if type(wert.regeln) == "table" then return Felder.sauber(wert.regeln) end
	if type(wert.modus) ~= "string" or not table.find(Felder.MODI, wert.modus) then return nil end
	return Spielwahl.satz(wert.modus, Spielwahl.sauber(wert.modus, wert.wahl, true), true)
end
local function imKampf(sp: Player): boolean
	if P.welt.Z.phase ~= "spiel" then return false end
	for _, k in P.welt.menschen() do
		if k.spieler == sp then return true end
	end
	return false
end
-- Auf den anderen Server: vorher speichern, sonst fände der neue Server einen alten Stand
local function hinueber(sp: Player, ziel: string?)
	if not Spielstand.speichern(sp) then
		if ziel then task.spawn(Wechsel.platzFrei, ziel, sp.UserId) end
		sagen(sp, GRUND.speicher)
		return
	end
	if not sp.Parent then return end
	sagen(sp, if ziel then "Du wechselst jetzt in die private Runde …" else "Du wechselst jetzt ins öffentliche Spiel …", true)
	Wechsel.bringen(sp, ziel)
end

local BITTE: { [string]: (Player, any) -> () } = {}
function BITTE.eroeffnen(sp: Player, wert: any)
	local r = gelesen(wert)
	if not r then return end
	merken(sp, r)
	if Wechsel.lage() == "studio" then
		P.an, bereit, kennung, code = true, true, nil, "K7M4R2" -- (zum Ausprobieren: Beitreten kann damit niemand)
		regeln, gast, P.startAb = r, sp.UserId, nil
		sagen(sp, "In Studio gibt es keinen eigenen Server: Der Warteraum ist hier.", true)
		P.welt.lobbyNeu()
		neuerStand()
		return
	end
	local k = Wechsel.kennung()
	local c = Wechsel.anlegen(k, r, sp.UserId)
	if not c then
		sagen(sp, GRUND.speicher)
		return
	end
	hinueber(sp, k)
end
function BITTE.beitreten(sp: Player, wert: any)
	local c = Wechsel.lesbar(wert)
	if not c then
		sagen(sp, GRUND.fehlt)
		return
	end
	if Wechsel.lage() == "studio" then
		sagen(sp, "Private Runden gehen erst im veröffentlichten Spiel.")
		return
	end
	local k, grund = Wechsel.finden(c, sp.UserId)
	if not k then
		sagen(sp, GRUND[grund or "speicher"] or GRUND.speicher)
		return
	end
	if sp.Parent then hinueber(sp, k) end
end
local RAUM: { [string]: (Player, any) -> () } = {}
function RAUM.regeln(sp: Player, wert: any)
	local r = gelesen(wert)
	if sp.UserId ~= gast or not r then return end
	-- Niemand fliegt hinaus, weil der Gastgeber die Zahl senkt: Es zählt erst für den Nächsten, der kommt
	if P.startAb then sagen(sp, "Start angehalten: Die Einstellungen sind neu.", true) end
	regeln, P.startAb = r, nil
	merken(sp, r)
	baldAblegen()
end
function RAUM.los(sp: Player)
	if sp.UserId ~= gast or not bereit or P.startAb then return end
	P.startAb = os.clock() + P.START_SEK
end
function RAUM.halt(sp: Player)
	if sp.UserId == gast then P.startAb = nil end
end
function RAUM.team(sp: Player, wert: any)
	if regeln.teams ~= "waehlen" or not (wert == 0 or wert == 1) then return end
	Regelwerk.teamWunsch[sp.UserId] = wert
end

-- Eingabe: Aktion:FireServer("privat", was, wert)
function P.aktion(sp: Player, was: any, wert: any)
	if type(was) ~= "string" or beschaeftigt[sp] or Wechsel.wechselt[sp] or not Spielstand.von(sp) then return end
	if P.an and was == "heim" then
		if Wechsel.lage() == "studio" then
			P.an, P.startAb = false, nil
			P.welt.lobbyNeu()
			neuerStand()
			return
		end
	elseif P.an then
		local f = RAUM[was]
		if not f or P.welt.Z.phase ~= "pause" or P.welt.Z.serie then return end -- (zwischen zwei Runden einer Serie steht alles fest)
		f(sp, wert)
		neuerStand()
		return
	elseif not BITTE[was] then
		return
	end
	if was == "eroeffnen" and imKampf(sp) then
		sagen(sp, "Das geht nach dem Match in der Lobby.")
		return
	end
	-- Speicher und Wechsel dauern: eine Bitte zur Zeit, und höchstens alle zwei Sekunden eine
	local jetzt = os.clock()
	if jetzt - (letzte[sp] or -9) < 2 then return end
	letzte[sp], beschaeftigt[sp] = jetzt, true
	task.spawn(function()
		local ok, f = pcall(function()
			if was == "heim" then hinueber(sp, nil) else BITTE[was](sp, wert) end
		end)
		beschaeftigt[sp] = nil
		if not ok then warn("[Blechduell] Private Runde:", f) end
	end)
end

return P
