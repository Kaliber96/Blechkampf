--!strict
-- Blech-Pass: welcher mythische Skin in welchem Monat am Ende des Pass+ wartet und was es in der freien Reihe auf Stufe 25 dazu gibt. Von Hand gepflegt.
--
-- EINEN MONAT DAZUNEHMEN: unten an P.FOLGE EINE Zeile anhängen, mehr nicht.
--   skin   Nummer in D.SKINS. Sie steht im Spielstand: nie ändern. Neue Skins: unten in P.SKINS eintragen, Aussehen in SkinTeil4.luau
--   ab     Monat „Jahr-Monat“, in dem er zum ersten Mal kommt. Er muss in der Zukunft liegen und später sein als der in der Zeile davor
--   frei   Teil auf Stufe 25 der freien Reihe: art „aura“, „schuss“ oder „hut“ und seine Nummer aus P.TEILE
-- In Monaten ohne eigene Zeile kommt der Skin wieder, der am längsten nicht dran war. Darum ändert eine neue Zeile nie einen Monat, der schon vorbei ist:
-- Wer nach langer Pause wiederkommt, bekommt für seinen alten Pass genau das, was damals darin stand.
--
-- Alles ist reine Zierde. Die Teile hier gibt es nur im Pass: Zählen und Durchgehen sieht sie nicht (wie die aus Kaufteile.luau), darum stecken sie in keiner
-- Kiste, in keinem Tagesangebot, bei keinem Bot und in keiner Sammlung. Nachschlagen geht wie bei jedem anderen Teil.
local D: any = require(script.Parent.Daten)
local FD: any = require(script.Parent.FortschrittDaten)
local MD: any = require(script.Parent.ModellDaten)
local Zier: any = require(script.Parent.Zier)
local C = Color3.fromRGB

local P = {}
export type Frei = { art: string, nr: number }
export type Monat = { skin: number, ab: string, frei: Frei? }

P.FOLGE = {
	{ skin = 54, ab = "2027-01", frei = { art = "schuss", nr = 502 } }, -- Drachenfürst (den Schuss gibt es erst, wenn er wiederkommt, siehe P.ERSTER)
	{ skin = 55, ab = "2027-02", frei = { art = "aura", nr = 501 } }, -- Gletscherfürst
	{ skin = 56, ab = "2027-03", frei = { art = "hut", nr = 501 } }, -- Tiefseetitan
	{ skin = 57, ab = "2027-04", frei = { art = "schuss", nr = 501 } }, -- Skorpionfürst
} :: { Monat }
P.ERSTER = "2027-01" -- bis einschließlich diesem Monat ist alles wie im ersten Pass: Drachenfürst, kein Teil auf Stufe 25
P.STUFE_FREI = 25 -- dort lag in der freien Reihe bisher eine Spur, die es in der Roblox-Fassung nicht gibt (2.000 Coins dafür). Die Coins bleiben dabei
P.ERSATZ_SKIN = { k = "gem", v = 100 } -- wer den Skin des Monats schon hat. Mit den übrigen Juwelen der Reihe bleibt es unter dem Juwelen-Preis des Pass+

-- ---------- Skins ----------
-- Hinten angehängt, denn Skins werden mit ihrer Nummer gespeichert (Daten und FortschrittDaten werden erzeugt, darum hier).
-- ps = nur aus dem Pass+: kein Kauf, keine Kiste, kein Tagesangebot, kein Geschenk, kein Bot und kein Besucher trägt ihn.
P.SKINS = {
	{ nr = 54, n = "Drachenfürst", c1 = "#8a0716", c2 = "#ff4a1c", arm = "#120b0e" },
	{ nr = 55, n = "Gletscherfürst", c1 = "#9cc8de", c2 = "#60ecff", arm = "#141d2a" },
	{ nr = 56, n = "Tiefseetitan", c1 = "#10475a", c2 = "#40ffd6", arm = "#081824" },
	{ nr = 57, n = "Skorpionfürst", c1 = "#24262e", c2 = "#c4ff28", arm = "#101116" },
} :: { { nr: number, n: string, c1: string, c2: string, arm: string } }
for _, x in P.SKINS do
	if x.nr ~= #D.SKINS then error("Passmonat.luau: Der Skin „" .. x.n .. "“ hat eine falsche Nummer (nur hinten anhängen)") end
	D.SKINS[x.nr + 1] = { n = x.n, bp = false, ps = true, c1 = x.c1, c2 = x.c2, arm = x.arm }
	FD.SKIN_PREIS[x.nr + 1] = 0
	FD.SKIN_SELTEN[x.nr + 1] = "m"
end

-- ---------- Teile auf Stufe 25 ----------
-- nr ab 501, je Art fortlaufend: So stoßen sie nie mit den Nummern aus Zier.luau und Neuheiten.luau zusammen, und im Spielstand bleiben sie stehen
-- (über 1000 gehört alles dem Laden und fliegt dort hinaus). stueck wie die Zeilen in Zier.luau; Hüte: Bauanleitung HUT[nr] in HutBau.luau
P.AB = 501
P.TEILE = {
	{ art = "aura", nr = 501, stueck = { n = "Eisbruch", r = "l", f = { C(150, 236, 255), C(240, 252, 255), C(40, 120, 200) }, d = "Unter dir bricht das Eis, Schollen heben sich und sinken wieder." } },
	{ art = "hut", nr = 501, stueck = { n = "Anglerlaterne", r = "l" } },
	{ art = "schuss", nr = 501, stueck = { n = "Giftstachel", r = "l", f = { C(214, 255, 70), C(60, 190, 40) }, d = "Ein Stachel aus Gift, von dem es tropft.", art = "stachel" } },
	{ art = "schuss", nr = 502, stueck = { n = "Drachenatem", r = "l", f = { C(255, 222, 130), C(255, 44, 16) }, d = "Ein Feuerstoß mit langem, rotem Schweif.", art = "komet" } },
} :: { { art: string, nr: number, stueck: any } }
local LISTEN: { [string]: any } = { schuss = Zier.SCHUESSE, aura = Zier.AUREN, hut = MD.HUETE }
local KURZ: { [string]: string } = { schuss = "f", aura = "a", hut = "h" } -- so heißen die Arten in einer Belohnung
-- Nachschlagen über den Listen: Der Preis ist unendlich, selbst wenn eine Prüfung fehlte, kauft es niemand
local function rueckfall(liste: any, wert: { [number]: any })
	local mt = getmetatable(liste) :: any
	local vorher = if mt then mt.__index else nil
	setmetatable(liste, { __index = function(_, nr: any): any
		local v = wert[nr]
		if v ~= nil then return v end
		return if vorher then vorher(liste, nr) else nil
	end })
end
local nachNr: { [string]: { [number]: any } } = { schuss = {}, aura = {}, hut = {} }
do
	local zahl: { [string]: number } = {}
	for _, x in P.TEILE do
		zahl[x.art] = (zahl[x.art] or P.AB - 1) + 1
		if not LISTEN[x.art] or x.nr ~= zahl[x.art] then error("Passmonat.luau: „" .. x.stueck.n .. "“ passt nicht (Nummern je Art fortlaufend ab " .. P.AB .. ")") end
		local e = table.clone(x.stueck)
		e.p, e.pass = math.huge, true
		if x.art == "hut" then e.datei = "Pass_" .. x.nr end -- (Name einer Blender-Vorlage, falls es je eine gibt)
		nachNr[x.art][x.nr] = e
	end
	for art, liste in LISTEN do rueckfall(liste, nachNr[art]) end
	local preis: { [number]: any }, selten: { [number]: any } = {}, {}
	for nr, e in nachNr.hut do preis[nr], selten[nr] = math.huge, e.r end
	rueckfall(MD.HUT_PREIS, preis)
	rueckfall(MD.HUT_SELTEN, selten)
end
P.LISTE = {} :: { { t: string, i: number } } -- alle Pass-Teile, wie sie in einer Belohnung stehen
for _, x in P.TEILE do table.insert(P.LISTE, { t = KURZ[x.art], i = x.nr }) end
-- Alle Pass-Teile einer Art, Nummer → Aussehen (für die Seite „Skins“)
function P.teile(art: string): { [number]: any }
	return nachNr[art] or {}
end

-- ---------- Welcher Monat bringt was? ----------
local function monatNr(saison: any): number? -- fortlaufende Zahl zu „Jahr-Monat“
	if type(saison) ~= "string" then return nil end
	local j, m = string.match(saison, "^(%d%d%d%d)%-(%d%d)$")
	local jahr, monat = tonumber(j), tonumber(m)
	return if jahr and monat and monat >= 1 and monat <= 12 then jahr * 12 + monat - 1 else nil
end
-- Plan einer Folge: gibt zu jedem Monat die Zeile. Eigene Funktion, damit die Prüfung auch eine längere Folge ausprobieren kann
function P.plan(folge: { Monat }): (any) -> Monat
	local erst: { [number]: Monat } = {}
	local letzte = -1
	for _, x in folge do
		local nr = monatNr(x.ab)
		if not nr or nr <= letzte then error("Passmonat.luau: Der Monat „" .. tostring(x.ab) .. "“ passt nicht (Jahr-Monat, jede Zeile später als die davor)") end
		erst[nr], letzte = x, nr
	end
	local anfang = monatNr(folge[1].ab) :: number
	local fertig: { Monat } = {} -- ab dem ersten Monat, lückenlos
	local zuletzt: { [Monat]: number } = {}
	return function(saison: any): Monat
		local nr = monatNr(saison)
		if not nr or nr <= anfang then return folge[1] end -- auch ein leerer oder beschädigter Eintrag: der erste Pass
		local n = math.min(nr - anfang, 2400) + 1
		while #fertig < n do
			local jetzt = anfang + #fertig
			local zeile: Monat = folge[1]
			if erst[jetzt] then
				zeile = erst[jetzt]
			else
				for _, x in folge do -- der am längsten nicht dran war
					if zuletzt[x] and zuletzt[x] < zuletzt[zeile] then zeile = x end
				end
			end
			zuletzt[zeile] = jetzt
			table.insert(fertig, zeile)
		end
		return fertig[n]
	end
end
P.monat = P.plan(P.FOLGE)
-- Nummer des mythischen Skins dieser Saison
function P.skin(saison: any): number
	return P.monat(saison).skin
end
-- War dieser Skin bis zu dieser Saison schon dran? Was erst noch kommt, zeigt die Seite „Skins“ nicht
function P.gezeigt(skin: number, saison: any): boolean
	local jetzt = math.max(monatNr(saison) or 0, monatNr(P.ERSTER) :: number)
	for _, x in P.FOLGE do
		if x.skin == skin then return (monatNr(x.ab) :: number) <= jetzt end
	end
	return false
end
-- Der Monat danach, „2027-12“ → „2028-01“
function P.danach(saison: any): string
	local nr = (monatNr(saison) or monatNr(P.ERSTER) :: number) + 1
	return string.format("%04d-%02d", nr // 12, nr % 12 + 1)
end
-- Belohnung, die in dieser Saison eine andere ist als in den Listen aus FortschrittDaten; nil = wie dort.
-- dazu: gibt es obendrauf, solange man das Teil noch nicht hat. ersatz: gibt es, wenn man es schon hat. Beide gleich: So ist der Pass jeden Monat gleich viel wert.
local ende: { [number]: any }, mitte: { [Frei]: any } = {}, {}
function P.lohn(spur: string, stufe: number, saison: any): any
	local m = P.monat(saison)
	if spur == "p" and stufe == FD.PASS.stufen then
		local r = ende[m.skin]
		if not r then
			r = { k = "i", t = "s", i = m.skin, ersatz = P.ERSATZ_SKIN }
			ende[m.skin] = r
		end
		return r
	end
	local frei = m.frei
	if spur ~= "f" or stufe ~= P.STUFE_FREI or not frei or (monatNr(saison) or 0) <= (monatNr(P.ERSTER) :: number) then return nil end
	local r = mitte[frei]
	if not r then
		local coins = { k = "c", v = FD.PASS.ersatz }
		r = { k = "i", t = KURZ[frei.art], i = frei.nr, dazu = coins, ersatz = coins }
		mitte[frei] = r
	end
	return r
end

return P
