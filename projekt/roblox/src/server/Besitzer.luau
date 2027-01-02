--!strict
-- Besitzer-Menü: Coins, Juwelen, Level, Kisten und alle Sachen für das Konto, dem das Spiel bei Roblox gehört. Für niemanden sonst.
-- Es gibt bewusst kein geheimes Wort: Der Quelltext ist öffentlich, ein Wort könnte jeder lesen. Der Server vergleicht die Konto-Nummer
-- des Spielers mit der des Besitzers (game.CreatorId) – beides kommt von Roblox, der Spieler kann es nicht fälschen.
-- Beim ersten Benutzen wird der echte Stand beiseitegelegt (p.bsv). Solange er dort liegt (p.bs), steht man in keiner Bestenliste.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local F: any = require(RS.Shared.Fortschritt)
local MD: any = require(RS.Shared.ModellDaten)
local Zier: any = require(RS.Shared.Zier)
local FD: any = F.D
local Neuheiten = require(RS.Shared.Neuheiten)
local Lernen = require(script.Parent.Lernen)

local B = {}
B.HOECHSTENS = 100000000 -- mehr Coins oder Juwelen gibt es nicht

-- Nur diese Beträge nimmt der Server an (das Menü zeigt genau sie)
B.WERTE = {
	coins = { 10000, 100000, 1000000 },
	juwelen = { 100, 1000, 10000 },
	level = { 1, 25, 50, 100 },
	kisten = F.KISTEN_ARTEN,
	film = { "tdm", "kl", "dm", "aus" },
	messen = { "stadt", "neon", "tempel", "rakete", "zombie", "aus" },
} :: { [string]: { any } }
B.KISTEN = 10 -- so viele Kisten je Tipp

-- Gehört diesem Spieler das Spiel? In Roblox Studio darf es jeder: Wer dort testet, hat ohnehin die ganze Datei vor sich.
function B.ist(sp: any): boolean
	if RunService:IsStudio() then return true end
	return game.CreatorType == Enum.CreatorType.User and game.CreatorId > 0 and sp.UserId == game.CreatorId
end

-- Anzeige „Lernende Bots“: aus wie vielen Matches gelernt, wie viele Stile gelten
function B.lernen(): any
	return Lernen.uebersicht()
end

local function kopie(t: any): any
	if type(t) ~= "table" then return t end
	local n: any = {}
	for k, v in t do n[k] = kopie(v) end
	return n
end

-- Diese Felder gehören zur laufenden Sitzung bzw. zum Menü selbst, nie zum beiseitegelegten Stand
-- (kv und kb = gegen Robux gekaufter Vorrat und die Kaufnummern: Lägen sie beiseite, käme ein Kauf doppelt an oder ginge verloren)
local NICHT = { sitz = true, sn = true, bs = true, bsv = true, lz = true, kv = true, kb = true }
local function sichern(p: any)
	if type(p.bsv) == "table" then return end
	local alt: any = {}
	for k, v in p do
		if not NICHT[k] then alt[k] = kopie(v) end
	end
	p.bsv = alt
	p.bs = true
end
-- Den Inhalt austauschen, nicht die Tabelle: Speichern und Match halten sich an genau dieser Tabelle fest
local function ersetzen(p: any, inhalt: any)
	for k in table.clone(p) do
		if not NICHT[k] then p[k] = nil end
	end
	for k, v in inhalt do
		if not NICHT[k] then p[k] = v end
	end
end

local function xpFuer(level: number): number
	local s = 0
	for l = 1, level - 1 do s += R.xpBedarf(l) end
	return math.min(math.ceil(s), R.xpMax())
end

local function allesFrei(p: any)
	for i = 1, #D.SKINS do p.skins[tostring(i - 1)] = true end
	for i in MD.HUETE do p.huete[tostring(i)] = true end
	for _, x in Neuheiten.LISTE do -- auch, was erst noch kommt: So kann er es vorher anprobieren
		if x.art == "hut" then p.huete[tostring(x.nr)] = true end
	end
	for _, x in F.PASS_TEILE do -- die Teile aus dem Pass stehen außerhalb der Listen
		local feld = ({ h = "huete", a = "auren", f = "schuesse" } :: { [string]: string })[x.t]
		p[feld][tostring(x.i)] = true
	end
	for sorte, s in Zier.SORTEN do
		local nr = 1
		while Zier.stueck(sorte, nr) do
			p[s.besitz][tostring(nr)] = true
			nr += 1
		end
	end
	for _, W in D.WAFFEN do
		if not W.gg then
			p.wf[W.id] = true
			if W.m ~= "blaster" then
				local a = p.auf[W.id] or {}
				p.auf[W.id] = a
				for _, platz in D.AUFSATZ_PLATZ do
					a[platz] = a[platz] or {}
					for stufe = 1, #D.AUFSATZ[platz] - 1 do a[platz][tostring(stufe)] = true end
				end
			end
		end
	end
	for feld, liste in { weste = D.WESTE, helm = D.HELM } :: { [string]: any } do
		for stufe = 1, #liste - 1 do p[feld][tostring(stufe)] = true end
	end
	p.bp.own = true -- Pass+
end

local function erlaubt(was: string, wert: any): boolean
	return table.find(B.WERTE[was], wert) ~= nil
end

-- Film drehen: Der Besitzer hat keinen eigenen Roboter, die Bots kämpfen allein, seine Kamera folgt ihnen ohne Anzeigen (Zuschauen.luau).
-- Am Spielstand ändert das nichts. Das Merkmal „Film“ setzt nur der Server; Main.server.luau hängt sich in B.filmen ein.
B.filmen = nil :: ((sp: any, modus: string?) -> string)?
function B.film(sp: any, wert: any): (string?, boolean)
	if not erlaubt("film", wert) or not B.filmen then return nil, false end
	return (B.filmen :: any)(sp, if wert == "aus" then nil else wert), true
end

-- Leistungstest: ein Match auf einer festen Karte, die Messung und die Tafel macht das Gerät des Besitzers (client/Leistungstest.luau).
B.messfahrt = nil :: ((sp: any, platz: string?) -> (string, boolean))?
function B.messen(sp: any, wert: any): (string?, boolean)
	if not erlaubt("messen", wert) or not B.messfahrt then return nil, false end
	return (B.messfahrt :: any)(sp, if wert == "aus" then nil else wert)
end

-- Einen Befehl ausführen. neu() = leerer Stand, flicken(p) = Stand prüfen und ergänzen (beides aus Spielstand.luau).
-- Zurück kommt der Satz für den Spieler und ob es geklappt hat; nil = unbekannter Befehl oder Betrag, dann geschieht nichts.
function B.befehl(p: any, was: any, wert: any, neu: () -> any, flicken: (any) -> any): (string?, boolean)
	if was == "zurueck" then
		if type(p.bsv) ~= "table" then return "Du spielst schon mit deinem echten Stand.", false end
		local alt = flicken(p.bsv)
		p.bsv, p.bs = nil, false
		ersetzen(p, alt)
		return "Dein echter Stand ist wieder da. Du zählst wieder für die Bestenliste.", true
	elseif was == "neuling" then
		sichern(p)
		local ein, sprache = p.ein, p.sprache
		ersetzen(p, neu())
		p.ein, p.sprache = ein, sprache -- Lautstärke, Grafik und Sprache bleiben
		return "Du bist jetzt ein Neuling. Dein echter Stand ist gesichert.", true
	elseif was == "lernen" and type(wert) == "boolean" then
		-- Lernende Bots: gilt für alle Server und hat mit dem eigenen Spielstand nichts zu tun, darum kein sichern()
		Lernen.schalten(wert)
		return if wert then "Lernen ist an: Die Bots schauen sich wieder ab, wie Menschen spielen." else "Lernen ist aus: Es wird nichts mehr mitgeschrieben. Gelerntes gilt weiter.", true
	elseif was == "lernenWeg" then
		Lernen.loeschen()
		return "Gelerntes gelöscht. Die Bots spielen wieder mit den Grundstilen.", true
	elseif was == "alles" then
		sichern(p)
		allesFrei(p)
		return "Alle Waffen, Aufsätze, Skins, Hüte, Auren, Schussfarben und Pass+ gehören dir.", true
	elseif was == "coins" and erlaubt("coins", wert) then
		sichern(p)
		p.coins = math.min(p.coins + wert, math.max(p.coins, B.HOECHSTENS))
		return "Coins gutgeschrieben.", true
	elseif was == "juwelen" and erlaubt("juwelen", wert) then
		sichern(p)
		p.gems = math.min(p.gems + wert, math.max(p.gems, B.HOECHSTENS))
		return "Juwelen gutgeschrieben.", true
	elseif was == "level" and erlaubt("level", wert) then
		sichern(p)
		p.xp = xpFuer(wert)
		p.fl = 0
		return "Du bist jetzt Level " .. wert .. ".", true
	elseif was == "kisten" and erlaubt("kisten", wert) then
		sichern(p)
		p.boxes[wert] = math.min(p.boxes[wert] + B.KISTEN, math.max(p.boxes[wert], 9999))
		return B.KISTEN .. " × " .. FD.KISTEN[wert].n .. " bekommen.", true
	end
	return nil, false
end

return B
