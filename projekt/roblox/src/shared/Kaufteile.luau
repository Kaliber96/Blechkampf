--!strict
-- Alle Teile, die es nur im Laden gegen Robux gibt: Skins, Hüte, Auren, Schussfarben, Abschuss-Effekte und Schilder.
-- Was davon zusammen verkauft wird und unter welcher Nummer, steht in Verkauf.luau. Preise stehen nirgends, sie kommen von Roblox.
--
-- EIN TEIL EINTRAGEN: unten eine Zeile dazu, mit eigener Kennung (sie steht im Spielstand und in Verkauf.luau: nie wieder ändern).
--   art   „skin“, „hut“, „aura“, „schuss“, „effekt“ oder „schild“
--   nr    ab 1001, je Art fortlaufend. Kleinere Nummern gehören den Teilen, die man erspielt
--   n, d  deutscher Name und ein kurzer Satz. Beides braucht Übersetzungen (tools/sprachen/zusatz.json)
--   wie   das Aussehen, je Art so aufgebaut wie die Zeilen in Daten.SKINS, ModellDaten.HUETE, Zier.AUREN und Zier.SCHUESSE
-- Die Bauanleitungen: Skins nach Name in SkinKauf.luau, Auren nach Name in AuraKauf.luau (VIP) und AuraTeil5.luau (Warnlichter),
-- Hüte nach Nummer in HutBau. Fehlt sie noch, bleibt es bei den Farben aus „wie“ (Skin), beim nackten Kopf (Hut) oder ohne Schein (Aura).
--
-- Nachschlagen geht wie bei jedem anderen Teil: D.SKINS[nr + 1], MD.HUETE[nr], Zier.stueck("a", nr), Zier.stueck("s", nr), Zier.stueck("e", nr).
-- Zählen und Durchgehen sieht diese Teile nicht. So stecken sie in keiner Kiste, in keinem Tagesangebot, bei keinem Bot und in keiner Sammlung.
local D: any = require(script.Parent.Daten)
local MD: any = require(script.Parent.ModellDaten)
local F: any = require(script.Parent.Fortschritt)
local Zier: any = require(script.Parent.Zier)
local C = Color3.fromRGB

export type Teil = { art: string, nr: number, n: string, d: string, wie: any }

local T = {}
T.AB = 1001 -- ab hier beginnen die Nummern der Kaufteile
T.ARTEN = { "skin", "hut", "aura", "schuss", "effekt", "schild" } -- in dieser Reihe zeigt sie auch der Laden
T.WORT = { skin = "Skin", hut = "Hut", aura = "Aura", schuss = "Schussfarbe", effekt = "Abschuss-Effekt", schild = "Namensschild" } :: { [string]: string }

T.TEILE = {
	-- Einsteiger-Satz
	skin_fresh = { art = "skin", nr = 1001, n = "Frische Farbe", d = "Mintgrün und Weiß, noch feucht vom Pinsel.", wie = { c1 = "#7fe3c0", c2 = "#f4faf7", arm = "#dff3ea" } },
	hut_fresh = { art = "hut", nr = 1001, n = "Farbeimer", d = "Ein umgestülpter Eimer, aus dem es tropft.", wie = {} },
	schuss_fresh = { art = "schuss", nr = 1001, n = "Minzspritzer", d = "Mintgrüne Kugeln mit weißen Spritzern.", wie = { f = { C(110, 240, 190), C(244, 255, 250) }, art = "spritzer" } },
	-- VIP
	schild_vip = { art = "schild", nr = 1001, n = "VIP", d = "Goldenes Schild und goldener Name: in der Lobby zwischen den Matches, auf der Punktetafel und bei der Siegerehrung.", wie = { text = "VIP", f = { C(255, 206, 84), C(120, 78, 10) } } },
	aura_vip = { art = "aura", nr = 1001, n = "Goldnieten", d = "Goldene Nieten kreisen um deinen Roboter.", wie = { f = { C(255, 206, 84), C(255, 244, 190), C(150, 96, 16) } } },
	schuss_vip = { art = "schuss", nr = 1002, n = "Goldniete", d = "Goldene Kugeln mit weichem Schein.", wie = { f = { C(255, 200, 66), C(255, 244, 196) }, art = "niete" } },
	-- Skin „Night Shift“ und die Teile, die dazu passen
	skin_night = { art = "skin", nr = 1002, n = "Nachtschicht", d = "Dunkles Blech mit gelbem Lack, Warnstreifen und kleinen leuchtenden Lampen.", wie = { c1 = "#ffd400", c2 = "#2b3070", arm = "#2b3070" } },
	hut_lampe = { art = "hut", nr = 1002, n = "Grubenlampe", d = "Ein Grubenhelm mit Lampe. Sie leuchtet nur selbst und macht nichts hell.", wie = {} },
	aura_warn = { art = "aura", nr = 1002, n = "Warnlichter", d = "Zwei Warnlichter kreisen um deinen Roboter.", wie = { f = { C(255, 176, 46), C(255, 226, 150), C(140, 70, 6) } } },
	schuss_amber = { art = "schuss", nr = 1003, n = "Signalbernstein", d = "Bernsteinfarbene Kugeln, die wie ein Warnlicht pulsieren.", wie = { f = { C(255, 122, 20), C(255, 226, 150) }, art = "warnlicht" } },
	effekt_aus = { art = "effekt", nr = 1001, n = "Licht aus", d = "Besiegte Roboter zerfallen in verglühendes Bernsteinlicht.", wie = { f = { C(255, 176, 46), C(255, 110, 24), C(90, 50, 20) }, art = "glut" } },
	effekt_konfetti = { art = "effekt", nr = 1002, n = "Konfettiknall", d = "Besiegte Roboter zerplatzen zu buntem Konfetti.", wie = { f = { C(255, 84, 110), C(255, 210, 60), C(80, 220, 130), C(70, 170, 255), C(200, 100, 255) }, art = "konfetti" } },
} :: { [string]: Teil }

-- ---------- Nachschlagen ----------
local nachNr: { [string]: { [number]: string } } = {}
for _, art in T.ARTEN do nachNr[art] = {} end
for id, x in T.TEILE do
	local da = nachNr[x.art]
	if not da or x.nr < T.AB or da[x.nr] then error("Kaufteile.luau: Art oder Nummer von „" .. id .. "“ geht nicht (doppelt oder zu klein)") end
	da[x.nr] = id
end
-- Kennung zu Art und Nummer; nil bei allem, was es nicht gibt (Nummern kommen auch vom Rechner des Spielers)
function T.kennung(art: any, nr: any): string?
	local da = if type(art) == "string" then nachNr[art] else nil
	return if da and type(nr) == "number" then da[nr] else nil
end
function T.teil(id: any): Teil?
	return if type(id) == "string" then T.TEILE[id] else nil
end
-- Ist das eine Nummer aus dem Laden (auch eine, die es nicht gibt)?
function T.ausLaden(nr: any): boolean
	return type(nr) == "number" and nr >= T.AB
end
-- Bezeichnung für Meldungen und Karten: „Hut „Farbeimer““
function T.name(id: string): string
	local x = T.TEILE[id]
	return if x then T.WORT[x.art] .. " „" .. x.n .. "“" else "?"
end

-- ---------- In die Listen des Spiels einhängen (nur zum Nachschlagen, siehe oben) ----------
-- Der Preis in Coins ist unendlich: Selbst wenn eine Prüfung fehlte, kauft niemand so ein Teil mit Coins oder umsonst.
-- (Manche Listen haben schon einen solchen Anhang: die Teile aus dem Pass, Passmonat.luau. Der bleibt dahinter.)
local function anhaengen(liste: any, was: (number) -> any)
	local mt = getmetatable(liste) :: any
	local vorher = if mt then mt.__index else nil
	setmetatable(liste, { __index = function(_, nr: any): any
		local v = if type(nr) == "number" then was(nr) else nil
		return if v == nil and vorher then vorher(liste, nr) else v
	end })
end
local fertig: { [string]: any } = {}
for id, x in T.TEILE do
	local e = table.clone(x.wie)
	e.n, e.d, e.r, e.p, e.laden = x.n, x.d, "k", math.huge, id
	if x.art == "skin" then e.bp = false elseif x.art == "hut" then e.datei = "Kauf_" .. id end -- (datei: Name einer Blender-Vorlage, falls es je eine gibt)
	fertig[id] = e
end
local function aus(art: string, versatz: number): (number) -> any
	return function(nr: number): any
		local id = nachNr[art][nr - versatz]
		return if id then fertig[id] else nil
	end
end
local function wert(art: string, versatz: number, v: any): (number) -> any
	return function(nr: number): any return if nachNr[art][nr - versatz] then v else nil end
end
anhaengen(D.SKINS, aus("skin", 1))
anhaengen(F.D.SKIN_PREIS, wert("skin", 1, math.huge))
anhaengen(F.D.SKIN_SELTEN, wert("skin", 1, "k"))
anhaengen(MD.HUETE, aus("hut", 0))
anhaengen(MD.HUT_PREIS, wert("hut", 0, math.huge))
anhaengen(MD.HUT_SELTEN, wert("hut", 0, "k"))
anhaengen(Zier.AUREN, aus("aura", 0))
anhaengen(Zier.SCHUESSE, aus("schuss", 0))
anhaengen(Zier.EFFEKTE, aus("effekt", 0))
-- Schilder kennt nur der Laden. Aussehen eines Kaufteils nach Nummer
function T.wie(art: string, nr: any): any
	local id = T.kennung(art, nr)
	return if id then fertig[id] else nil
end

return T
