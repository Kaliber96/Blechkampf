--!strict
-- Neue Teile auf Vorrat: Alle zwei Wochen kommt eines dazu, von selbst, ohne neues Hochladen. Nur hier stehen die Daten, je Teil eines.
--
-- Ab seinem Datum (0 Uhr Weltzeit, der Server prüft es) ist das Teil ein ganz normales: Es liegt im Shop für Coins, steckt in den Kisten,
-- zählt in der Sammlung und BLEIBT für immer. Kein Countdown, kein „nur heute“, keine Vorankündigung.
-- Vorher weiß im Spiel niemand davon: nicht im Menü, nicht in Kisten, nicht im Tagesshop, kaufen geht nicht. Nur nachschlagen lässt es sich
-- (Zier.stueck, MD.HUETE[nr]), damit der Besitzer es im Besitzer-Menü schon anprobieren kann und ein Spielstand es nie verliert.
--
-- EIN TEIL EINTRAGEN: unten eine Zeile dazu.
--   art     „schuss“, „aura“ oder „hut“
--   nr      die nächste Nummer dieser Art (hinten an Zier.SCHUESSE, Zier.AUREN oder ModellDaten.HUETE). Sie steht im Spielstand: nie ändern
--   ab      Datum „Jahr-Monat-Tag“. Verschieben geht, solange es noch nicht da war. Je Art müssen die Daten mit den Nummern steigen
--   stueck  wie die Zeilen in Zier.luau. Ein Hut braucht seine Bauanleitung HUT[nr] in HutBau.luau, eine Aura ihre in AuraTeil6.luau
-- Name und Satz brauchen Übersetzungen (tools/sprachen/zusatz.json).
local MD: any = require(script.Parent.ModellDaten)
local F: any = require(script.Parent.Fortschritt)
local Zier: any = require(script.Parent.Zier)
require(script.Parent.Kaufteile) -- hängt sich in dieselben Listen; Neuheiten kommt danach
local C = Color3.fromRGB

export type Neu = { art: string, nr: number, ab: string, stueck: any }
local N = {}
N.LISTE = {
	{ art = "schuss", nr = 22, ab = "2027-01-09", stueck = { n = "Lichtspirale", r = "e", p = 5200, f = { C(96, 255, 190), C(176, 110, 255) }, d = "Zwei Lichtbänder winden sich umeinander.", art = "helix" } },
	{ art = "hut", nr = 28, ab = "2027-01-23", stueck = { n = "Satellitenschüssel", r = "r", p = 1600, datei = "Neu28_Satellitenschuessel" } },
	{ art = "aura", nr = 37, ab = "2027-02-06", stueck = { n = "Himmelslaternen", r = "l", p = 17000, f = { C(255, 170, 70), C(255, 232, 170), C(220, 60, 40) }, d = "Papierlaternen steigen um dich auf, unter dir liegt stilles Wasser." } },
	{ art = "schuss", nr = 23, ab = "2027-02-20", stueck = { n = "Lichtperlen", r = "r", p = 1900, f = { C(255, 214, 120), C(120, 220, 255) }, d = "Eine Kette aus leuchtenden Perlen.", art = "perlen" } },
} :: { Neu }
N.FRISCH = 14 -- so viele Tage trägt es das Schild „NEU“

-- Tagesnummer (Tage seit 1.1.1970) zu „Jahr-Monat-Tag“
local function tagNr(text: string): number
	local j0, m0, t0 = string.match(text, "^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	local j, m, t = tonumber(j0), tonumber(m0), tonumber(t0)
	if not j or not m or not t or m < 1 or m > 12 or t < 1 or t > 31 then error("Neuheiten.luau: Das Datum „" .. text .. "“ geht nicht") end
	if m <= 2 then j -= 1 end -- das Jahr beginnt hier im März: So liegt der Schalttag am Ende
	local jahr = j % 400
	return (j // 400) * 146097 + jahr * 365 + jahr // 4 - jahr // 100 + (153 * ((m + 9) % 12) + 2) // 5 + t - 1 - 719468
end
-- Ab wann es das Teil gibt (Unix-Zeit)
function N.zeit(x: Neu): number
	return tagNr(x.ab) * 86400
end

local LISTEN: { [string]: any } = { schuss = Zier.SCHUESSE, aura = Zier.AUREN, hut = MD.HUETE }
local da: { [Neu]: boolean } = {}
local nachNr: { [string]: { [number]: Neu } } = { schuss = {}, aura = {}, hut = {} }
do
	local letzte: { [string]: { nr: number, zeit: number } } = {}
	for _, x in N.LISTE do
		local l = LISTEN[x.art]
		local vor = letzte[x.art]
		local zeit = N.zeit(x)
		if not l or x.nr ~= (if vor then vor.nr else #l) + 1 or (vor and zeit < vor.zeit) then
			error("Neuheiten.luau: „" .. x.stueck.n .. "“ passt nicht (Nummern je Art fortlaufend, Daten steigend)")
		end
		letzte[x.art] = { nr = x.nr, zeit = zeit }
		nachNr[x.art][x.nr] = x
	end
end

-- Nachschlagen vor dem Datum: Der Preis ist unendlich, selbst wenn eine Prüfung fehlte, kauft es niemand
local function rueckfall(liste: any, wert: { [number]: any })
	local mt = getmetatable(liste) :: any
	local vorher = if mt then mt.__index else nil
	setmetatable(liste, { __index = function(_, nr: any): any
		local v = wert[nr]
		if v ~= nil then return v end
		return if vorher then vorher(liste, nr) else nil
	end })
end
for art, liste in LISTEN do
	local stueck: { [number]: any }, preis: { [number]: any }, selten: { [number]: any } = {}, {}, {}
	for nr, x in nachNr[art] do
		local e = table.clone(x.stueck)
		e.p, e.vorrat = math.huge, true
		stueck[nr], preis[nr], selten[nr] = e, math.huge, x.stueck.r
	end
	rueckfall(liste, stueck)
	if art == "hut" then
		rueckfall(MD.HUT_PREIS, preis)
		rueckfall(MD.HUT_SELTEN, selten)
	end
end

-- Alles einräumen, dessen Datum da ist. jetzt = Uhr des Servers (beim Spieler kommt sie mit dem Profil). Sehr billig, wenn nichts ansteht.
-- Zurück geht es nie: Was einmal da ist, bleibt.
local naechste = 0
function N.einraeumen(jetzt: any)
	if type(jetzt) ~= "number" or jetzt < naechste then return end
	naechste = math.huge
	for _, x in N.LISTE do
		if da[x] then continue end
		local zeit = N.zeit(x)
		if jetzt < zeit then
			naechste = math.min(naechste, zeit)
			continue
		end
		da[x] = true
		local s = x.stueck
		rawset(LISTEN[x.art], x.nr, s)
		if x.art == "hut" then
			rawset(MD.HUT_PREIS, x.nr, s.p)
			rawset(MD.HUT_SELTEN, x.nr, s.r)
		else
			table.insert(if s.r == "m" then F.MYTHISCH else F.ZIER_TEILE, { t = if x.art == "aura" then "a" else "f", i = x.nr, r = s.r })
		end
	end
end
-- Darf man das schon kaufen? Alles, was nicht hier steht: ja
local ART: { [any]: string } = { a = "aura", s = "schuss", h = "hut" }
function N.offen(sorte: any, nr: any): boolean
	local x = if type(nr) == "number" and ART[sorte] then nachNr[ART[sorte]][nr] else nil
	return x == nil or da[x] == true
end
-- Schild „NEU“: die ersten zwei Wochen
function N.neu(sorte: string, nr: number, jetzt: any): boolean
	local x = if ART[sorte] then nachNr[ART[sorte]][nr] else nil -- Abschuss-Effekte haben hier keine Liste
	return x ~= nil and da[x] == true and type(jetzt) == "number" and jetzt < N.zeit(x) + N.FRISCH * 86400
end
-- So viele sind schon da
function N.zahl(): number
	local n = 0
	for _, x in N.LISTE do
		if da[x] then n += 1 end
	end
	return n
end

-- Sammler-Stufen gehen nach dem Anteil an allen Teilen: Mit jedem neuen Teil braucht eine Stufe manchmal eines mehr. Wer eine Stufe schon
-- erreicht, aber noch nicht abgeholt hatte, verlöre sie. Dann werden die erreichten Stufen hier ausgezahlt (p.nz = so viele neue Teile
-- kennt dieser Spielstand schon)
local function besitzt(p: any, x: Neu): boolean
	if x.art == "hut" then return p.huete[tostring(x.nr)] == true end
	return Zier.hat(p, if x.art == "aura" then "a" else "s", x.nr)
end
function N.sammler(p: any)
	local zahl = N.zahl()
	local kennt = if type(p.nz) == "number" and p.nz == p.nz then p.nz else 0
	if kennt == zahl and (zahl == 0 or p.nz ~= nil) then return end
	p.nz = zahl
	if kennt > zahl then return end
	local hat, alle = F.sammlungVon(p)
	local altHat, altAlle, i = hat, alle, 0
	for _, x in N.nachDatum() do
		if not da[x] then continue end
		i += 1
		if i > kennt and x.stueck.r ~= "m" then
			altAlle -= 1
			if besitzt(p, x) then altHat -= 1 end
		end
	end
	local sm, stufen, verlust = p.sm, {}, false
	while true do
		local s = F.sammlerStufe(altHat, altAlle, sm)
		if not s or not s.da then break end
		local n = F.sammlerStufe(hat, alle, sm)
		if not (n and n.da) then verlust = true end
		table.insert(stufen, s)
		sm = s.nr
	end
	if not verlust then return end
	for _, s in stufen do
		p.sm = s.nr
		p.boxes[s.art] += 1
	end
end
function N.nachDatum(): { Neu }
	local l = table.clone(N.LISTE)
	table.sort(l, function(x: Neu, y: Neu) return N.zeit(x) < N.zeit(y) end)
	return l
end

return N
