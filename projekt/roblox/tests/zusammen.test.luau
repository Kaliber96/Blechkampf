-- ===== Laden, Effekte, Codes und Neuheiten zusammen (wird von tests/zusammen.sh über tests/spielstand.sh gestartet, je Schalterstellung einmal) =====
local D: any, MD: any, Zier: any, F: any = geladen["shared/Daten"], geladen["shared/ModellDaten"], geladen["shared/Zier"], geladen["shared/Fortschritt"]
local Verkauf, Kaufteile, Neu, Codes = geladen["shared/Verkauf"], geladen["shared/Kaufteile"], geladen["shared/Neuheiten"], geladen["shared/Codes"]
local HutBau: any, AuraBau: any, SkinBild: any, Bahn: any = geladen["shared/HutBau"], geladen["shared/AuraBau"], geladen["shared/SkinBild"], geladen["shared/AbgangBahn"]
local Kauf, Beleg, Kampf, Lobby = geladen["server/Kauf"], geladen["server/Kaufbeleg"], geladen["server/Kampf"], geladen["server/Lobby"]
local Gui = geladen["client/Gui"]
local Sp = game:GetService("Players")
local Aktion = geladen["shared/Netz"].holen("Aktion")
local X = M.kauf

local AN: { any } = {}
for _, a in Verkauf.ARTIKEL do
	if Verkauf.an(a.id) then
		table.insert(AN, a)
		local e = { PriceInRobux = 100 + a.nummer - 900, IsForSale = true, Name = a.id };
		(if a.art == "produkt" then X.ware else X.pass)[a.nummer] = e
	end
end
local STELLUNG = if #AN == 0 then "aus" elseif #AN == 1 then AN[1].id else "alle"
local function sag(name: string): string return STELLUNG .. ": " .. name end
local fenster = 0
do
	local echt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(r: any, an: any, a: any, b: any, ...)
		if r._p.Name == "Effekt" and a == "kauf" then fenster += 1 end
		return echt(r, an, a, b, ...)
	end
end
local function schickt(...)
	Aktion.OnServerEvent:Fire(ich, ...)
	M.lauf(0.06)
end
-- Nebenher läuft das Spiel: Für den Laden gilt er als Gast in der Lobby
local kampfVon, lobbyHat, lief = Kampf.von, Lobby.hat, false
Kampf.von = function(s: any): any return if s == ich then nil else kampfVon(s) end
Lobby.hat = function(s: any): boolean return s == ich or lobbyHat(s) end
Kauf.weg(ich)
Kauf.da(ich)
M.lauf(5)
local p = Spielstand.von(ich)
local lobbyStand = table.clone(Gui.stand or {})
lobbyStand.phase = "pause"

-- ---------- 1) Alle Menü-Seiten, nichts verrät einen Laden, der aus ist ----------
local SEITEN = { "spielen", "abstimmung", "arsenal", "skins", "auren", "schuesse", "effekte", "aufgaben", "pass", "kisten", "kistenkauf", "tagesshop", "mehr", "fortschritt", "erfolge", "einstellungen", "steuerung", "code", "laden" }
local function seite(name: string): (string, string)
	Gui.standNeu(lobbyStand)
	Gui.menu(true, name)
	local t = {}
	for _, o in ich.PlayerGui:GetDescendants() do
		if (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) and o.Text ~= "" then table.insert(t, o.Text) end
	end
	return table.concat(t, "\n"), Gui.reiter
end
local function alleSeiten(): ({ [string]: string }, { string })
	local texte, kaputt = {}, {}
	for _, name in SEITEN do
		local vor = #M.fehler
		local gut, t, wo = pcall(seite, name)
		if not gut or #M.fehler > vor then
			table.insert(kaputt, name .. ": " .. tostring(if gut then M.fehler[#M.fehler] else t))
		else
			texte[name] = t
			if (wo == name) ~= (name ~= "laden" or #AN > 0) then table.insert(kaputt, name .. " → " .. tostring(wo)) end
		end
		M.lauf(0.1)
	end
	return texte, kaputt
end
local texte, kaputt = alleSeiten()
pruefe(sag("alle Menü-Seiten gehen auf, „Laden“ nur, wenn etwas an ist"), #kaputt == 0, table.concat(kaputt, " | "))
-- Namen der Artikel, die aus sind, stehen nirgends (Gegenprobe: die eingeschalteten stehen auf der Laden-Seite)
local function namen(an: boolean): { string }
	local l, dabei = {}, {}
	for _, a in AN do
		for _, t in a.teile do dabei[t] = true end
	end
	for id, x in Kaufteile.TEILE do
		-- „VIP“ und „Nachtschicht“ stecken auch in anderen Wörtern: hier zählen nur eindeutige Namen
		if (dabei[id] == true) == an and x.n ~= "VIP" and x.n ~= "Nachtschicht" then table.insert(l, x.n) end
	end
	return l
end
local ganz = ""
for _, t in texte do ganz ..= "\n" .. t end
local verraten = {}
for _, n in namen(false) do
	if string.find(ganz, n, 1, true) then table.insert(verraten, n) end
end
pruefe(sag("Teile, die gerade nicht verkauft werden, stehen auf keiner Seite"), #verraten == 0, table.concat(verraten, ", "))
if #AN == 0 then
	pruefe(sag("auf keiner Seite steht „Robux“ und kein Knopf „Preis ansehen“"), not string.find(ganz, "Robux", 1, true) and not string.find(ganz, "Preis ansehen", 1, true))
else
	local fehlt = {}
	for _, n in namen(true) do
		if not string.find(texte.laden or "", n, 1, true) then table.insert(fehlt, n) end
	end
	pruefe(sag("alles Eingeschaltete steht auf der Laden-Seite"), #fehlt == 0, table.concat(fehlt, ", "))
	pruefe(sag("nirgends steht „nie mit echtem Geld“"), not string.find(ganz, "echtem Geld", 1, true) and not string.find(ganz, "echtes Geld", 1, true))
end
-- Die drei Effekte ohne Robux gibt es immer
pruefe(sag("Frostbruch, Schaumparty und Goldschrauben stehen auf der Seite „Effekte“"), texte.effekte ~= nil and string.find(texte.effekte, "Frostbruch", 1, true) ~= nil and string.find(texte.effekte, "Schaumparty", 1, true) ~= nil and string.find(texte.effekte, "Goldschrauben", 1, true) ~= nil)

-- ---------- 2) Kaufen: genau das Eingeschaltete, sonst nichts ----------
Gui.menu(false)
for _, a in Verkauf.ARTIKEL do
	local vor = fenster
	schickt("kaufWunsch", a.id)
	M.lauf(2.4)
	if fenster > vor and a.nummer == 0 then lief = true end
	if a.nummer > 0 and a.art == "pass" then
		X.fertig(ich, "ja", nil, a.nummer)
		M.lauf(1)
	end
	for _, t in a.teile do schickt("kaufTeil", t, true) end
end
pruefe(sag("ausgeschaltete Artikel öffnen nie ein Kauffenster"), not lief)
local soll: { [string]: boolean } = {}
for _, a in AN do
	for _, t in a.teile do soll[t] = true end
end
local falsch = {}
for id in Kaufteile.TEILE do
	if Kauf.hat(ich, id) ~= (soll[id] == true) then table.insert(falsch, id) end
end
pruefe(sag("Es gehören ihm genau die gekauften Teile"), #falsch == 0, table.concat(falsch, ", "))
-- Jedes gekaufte Teil lässt sich tragen, keines ist mehr ein Platzhalter
for id, x in Kaufteile.TEILE do
	if soll[id] then
		schickt("kaufTeil", id, true)
		if (Spielstand.kleid(ich) :: any)[x.art] ~= x.nr then table.insert(falsch, id) end
	end
end
pruefe(sag("jedes gekaufte Teil lässt sich anlegen"), #falsch == 0, table.concat(falsch, ", "))
local kleid: any = Spielstand.kleid(ich)
pruefe(sag("getragen wird kein Kaufteil, das nicht gekauft ist"), (function(): boolean
	for art, nr in kleid do
		local id = Kaufteile.kennung(art, nr)
		if id and not soll[id] then return false end
	end
	return true
end)())

-- ---------- 3) Neuheiten kommen dazu, während er Kaufteile trägt ----------
local letzte = Neu.nachDatum()[#Neu.LISTE]
M.zeitPlus = (M.zeitPlus or 0) + math.max(0, Neu.zeit(letzte) + 60 - M.os.time())
p.coins, p.st.kills = 1e6, 100
Spielstand.senden(ich)
M.lauf(0.3)
texte, kaputt = alleSeiten()
pruefe(sag("nach dem 20.2.2027: alle Menü-Seiten gehen auf"), #kaputt == 0, table.concat(kaputt, " | "))
pruefe(sag("… und das neueste Teil trägt „NEU“, die Effekte nicht"), string.find(texte.schuesse or "", "NEU", 1, true) ~= nil and string.find(texte.schuesse or "", letzte.stueck.n, 1, true) ~= nil and not string.find("\n" .. (texte.effekte or "NEU") .. "\n", "\nNEU\n", 1, true))
Gui.menu(false)
local vorKleid: any = Spielstand.kleid(ich)
schickt("zier", "s", 23)
schickt("hut", 28)
schickt("zier", "a", 37)
schickt("zier", "e", 2)
local nach: any = Spielstand.kleid(ich)
pruefe(sag("neue Teile und „Schaumparty“ für Coins gekauft und angelegt, der Skin bleibt"), nach.schuss == 23 and nach.hut == 28 and nach.aura == 37 and nach.effekt == 2 and nach.skin == vorKleid.skin and p.coins == 1e6 - 1900 - 1600 - 17000 - 1800 and ich:GetAttribute("KaufEffekt") == 2, p.coins)
-- Nummern: keine zwei Teile einer Art haben dieselbe Nummer oder denselben Namen
local doppelt = {}
for art, l in { skin = D.SKINS, hut = MD.HUETE, aura = Zier.AUREN, schuss = Zier.SCHUESSE, effekt = Zier.EFFEKTE } :: { [string]: any } do
	local da = {}
	for nr, x in l do
		if da[x.n] or nr >= 1001 then table.insert(doppelt, art .. " " .. x.n) end
		da[x.n] = true
	end
	for _, x in Kaufteile.TEILE do
		if x.art == art then
			if da[x.n] or l[if art == "skin" then x.nr + 1 else x.nr].n ~= x.n then table.insert(doppelt, art .. " " .. x.n) end
			da[x.n] = true
		end
	end
end
pruefe(sag("jede Nummer und jeder Name nur einmal je Art, Neuheiten und Kaufteile kommen sich nicht in die Quere"), #doppelt == 0 and #Zier.SCHUESSE == 23 and #MD.HUETE == 28 and #Zier.AUREN == 37 and #Zier.EFFEKTE == 3, table.concat(doppelt, ", "))
local vorSammlung = { F.sammlungVon(p) }
pruefe(sag("Kaufteile und Abschuss-Effekte zählen nicht in der Sammlung"), (function(): boolean
	local q = table.clone(p)
	q.effekte = {}
	local h, a = F.sammlungVon(q)
	return h == vorSammlung[1] and a == vorSammlung[2]
end)())
-- Kaufteile wieder anlegen: liegt über dem Erspielten
for id, x in Kaufteile.TEILE do
	if soll[id] then
		schickt("kaufTeil", id, true)
		if (Spielstand.kleid(ich) :: any)[x.art] ~= x.nr then table.insert(falsch, id) end
	end
end
pruefe(sag("Kaufteile gehen auch danach wieder an"), #falsch == 0, table.concat(falsch, ", "))
-- Ein Code gibt fest Erspieltes, nie ein Kaufteil
local kaufInCode = false
for _, l in Codes.LOHN do
	if l.r.i and l.r.i >= 1001 then kaufInCode = true end
end
pruefe(sag("kein Code verschenkt ein Laden-Teil"), not kaufInCode and #Codes.LOHN > 0)

-- ---------- 4) Bauanleitungen: kein Platzhalter mehr ----------
local leer = {}
for id, x in Kaufteile.TEILE do
	local da = if x.art == "hut" then HutBau.plan(x.nr) ~= nil
		elseif x.art == "aura" then AuraBau.BAU[x.n] ~= nil
		elseif x.art == "skin" then SkinBild.BAU[x.n] ~= nil
		elseif x.art == "effekt" then Bahn.ARTEN[x.wie.art] ~= nil
		else true
	if not da then table.insert(leer, id) end
end
pruefe(sag("jedes Laden-Teil hat seine Bauanleitung"), #leer == 0, table.concat(leer, ", "))

-- ---------- 5) Alles zurückgegeben: das Erspielte sitzt wieder ----------
X.paesse[ich.UserId] = {}
for _, a in AN do
	if a.art == "pass" then Kauf.pruefen(ich, nil, a.id) end
end
M.lauf(4)
nach = Spielstand.kleid(ich)
pruefe(sag("Rückgabe: neue Schussfarbe, Hut, Aura und Effekt aus Coins sitzen wieder, kein Kaufteil bleibt"), nach.schuss == 23 and nach.hut == 28 and nach.aura == 37 and nach.effekt == 2 and nach.schild == 0 and nach.skin < 1001 and ich:GetAttribute("KaufEffekt") == 2 and ich:GetAttribute("KaufSchild") == nil, nach.schuss .. "/" .. nach.hut .. "/" .. nach.aura .. "/" .. nach.effekt .. "/" .. nach.skin)
if Verkauf.an("feuerwerk") then
	pruefe(sag("Feuerwerk ohne Kauf: Vorrat 0"), Beleg.vorrat(p, "feuerwerk") == 0)
end
texte, kaputt = alleSeiten()
pruefe(sag("auch danach gehen alle Seiten auf"), #kaputt == 0, table.concat(kaputt, " | "))
fehlerZeigen(sag("Zusammen"))

print(if ok then "Alle " .. n .. " Zusammen-Prüfungen bestanden (" .. STELLUNG .. ")" else "FEHLER in den Zusammen-Prüfungen (" .. STELLUNG .. ")")
if not ok then error("Zusammen-Prüfungen fehlgeschlagen") end
