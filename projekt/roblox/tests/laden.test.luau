-- ===== Laden gegen Robux: alle Artikel außer Pass+ (wird von tests/kauf.sh über tests/spielstand.sh gestartet) =====
local F = geladen["shared/Fortschritt"]
local D: any, MD: any, Zier: any = geladen["shared/Daten"], geladen["shared/ModellDaten"], geladen["shared/Zier"]
local Verkauf, Kaufteile = geladen["shared/Verkauf"], geladen["shared/Kaufteile"]
local Kauf, Beleg, Ladenstand = geladen["server/Kauf"], geladen["server/Kaufbeleg"], geladen["server/Ladenstand"]
local Besitzer: any = geladen["server/Besitzer"]
local Kampf, Lobby = geladen["server/Kampf"], geladen["server/Lobby"]
local Gui, Fenster, Laden = geladen["client/Gui"], geladen["client/Kauffenster"], geladen["client/Laden"]
local Sp = game:GetService("Players")
local Aktion = geladen["shared/Netz"].holen("Aktion")
local X = M.kauf

local function teil(nr: number): boolean return TEILE == "" or string.find(" " .. TEILE .. " ", " " .. nr .. " ", 1, true) ~= nil end
-- Was der Server wem schickt
local profile: { [any]: any }, meldungen: { [any]: { string } }, fensterAn: { [any]: { string } }, werke: { any } = {}, {}, {}, {}
do
	local echt, alle = M.meta.METH.FireClient, M.meta.METH.FireAllClients
	M.meta.METH.FireClient = function(r: any, an: any, a: any, b: any, ...)
		local name = r._p.Name
		if name == "Profil" then profile[an] = a end
		if name == "Meldung" then
			meldungen[an] = meldungen[an] or {}
			table.insert(meldungen[an], a)
		end
		if name == "Effekt" and a == "kauf" then
			fensterAn[an] = fensterAn[an] or {}
			table.insert(fensterAn[an], b.id)
		end
		return echt(r, an, a, b, ...)
	end
	M.meta.METH.FireAllClients = function(r: any, a: any, b: any, ...)
		if r._p.Name == "Effekt" and a == "feuerwerk" then table.insert(werke, b) end
		return alle(r, a, b, ...)
	end
end
local function gesagt(s: any, teil: string): number
	local n = 0
	for _, t in meldungen[s] or {} do
		if string.find(t, teil, 1, true) then n += 1 end
	end
	return n
end
-- Alles, was er rund um den Laden gesagt bekam ("" = nichts). Meldungen über Runden und Fähigkeiten zählen nicht: Nebenher läuft das Spiel
local function kaufwort(s: any): string
	local l = {}
	for _, t in meldungen[s] or {} do
		for _, w in { "Danke", "Gekauft", "gekauft", "gehör", "Probe", "Roblox", "verkauft", "Vorrat", "Spielstand", "Laden", "verfügbar" } do
			if string.find(t, w, 1, true) then
				table.insert(l, t)
				break
			end
		end
	end
	return table.concat(l, " / ")
end
local function kommt(name: string, id: number, warte: number?): any
	local s = M.spieler(name, id)
	Sp.PlayerAdded:Fire(s)
	M.lauf(warte or 4)
	return s
end
local function geht(s: any, warte: number?)
	Sp.PlayerRemoving:Fire(s)
	s.Parent = nil
	M.lauf(warte or 0.3)
end
-- Genau der Weg, den auch ein Schummler nähme: die Leitung vom Spieler zum Server
local function schickt(s: any, ...)
	Aktion.OnServerEvent:Fire(s, ...)
	M.lauf(0.06)
end
local function texte(wo: any): string
	local t = {}
	for _, o in wo:GetDescendants() do
		if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" and o.Visible ~= false then table.insert(t, o.Text) end
	end
	return table.concat(t, "\n")
end
local function hat(t: string, teil: string): boolean return string.find(t, teil, 1, true) ~= nil end
local function eigenes(uid: number): { [number]: string }
	X.paesse[uid] = X.paesse[uid] or {}
	return X.paesse[uid]
end
-- Steht irgendwo im gespeicherten Stand, dass ihm ein Kaufteil gehört? (nur der Trage-Wunsch p.kw ist erlaubt)
local function besitzImStand(p: any): boolean
	for _, feld in { "skins", "huete", "auren", "schuesse" } do
		for k in p[feld] do
			if tonumber(k) and tonumber(k) :: number >= 1001 then return true end
		end
	end
	return p.skin >= 1001 or p.hut >= 1001 or p.aura >= 1001 or p.schuss >= 1001
end
-- Nebenher laufen Matches. Für alles in der Lobby: Kämpft er gerade, gilt er kurz als Lobby-Gast
local kampfVon, lobbyHat = Kampf.von, Lobby.hat
local ladenLobby, ladenRest, lobbyRest = Ladenstand.inLobby, Ladenstand.rest, math.huge
local function inLobby(an: boolean)
	Kampf.von = if an then function(s: any): any return if s._c == "Player" and s.UserId >= 6000 then nil else kampfVon(s) end else kampfVon
	Lobby.hat = if an then function(s: any): boolean return s.UserId >= 6000 or lobbyHat(s) end else lobbyHat
	-- (das Feuerwerk fragt dazu nach der Phase und der Uhr der Lobby; mit der echten Uhr prüft tests/ladenstart.test.luau)
	Ladenstand.inLobby = if an then Lobby.hat else ladenLobby
	Ladenstand.rest = if an then function(): number return lobbyRest end else ladenRest
end
inLobby(true)
for _, a in Verkauf.ARTIKEL do
	local e = { PriceInRobux = 100 + a.nummer - 900, IsForSale = true, Name = a.id }
	if a.nummer > 0 then (if a.art == "produkt" then X.ware else X.pass)[a.nummer] = e end
end
-- Beim Start der Nachbildung gab es diese Pässe noch nicht: der Spieler kommt noch einmal an
Kauf.weg(ich)
Kauf.da(ich)
M.lauf(5)
local PAESSE = {}
for _, a in Verkauf.ARTIKEL do
	if a.art == "pass" and Verkauf.an(a.id) then table.insert(PAESSE, a) end
end

-- ---------- 1) Die Tabelle ----------
if teil(1) then
	pruefe("Tabelle: neun Pässe und ein Produkt an, Pass+ aus", #PAESSE == 9 and Verkauf.an("feuerwerk") and not Verkauf.an() and not Verkauf.an("passplus") and #Verkauf.fehler == 0, #PAESSE)
	local function mit(id: string, nr: any): string
		local a = Verkauf.artikel(id)
		local alt = a.nummer
		a.nummer = nr
		Verkauf.pruefen()
		local s = (if Verkauf.an(id) then "an" else "aus") .. " " .. #Verkauf.fehler .. " " .. (if Verkauf.an("vip") then "vip" else "-")
		a.nummer = alt
		Verkauf.pruefen()
		return s
	end
	pruefe("Nummer 0: aus, ohne Meldung", mit("fresh", 0) == "aus 0 vip", mit("fresh", 0))
	pruefe("Doppelte Nummer: beide Artikel aus, zwei Meldungen", mit("fresh", 902) == "aus 2 -", mit("fresh", 902))
	pruefe("Doppelte Nummer bei Pass und Produkt: beide aus", mit("feuerwerk", 902) == "aus 2 -", mit("feuerwerk", 902))
	local krumm = true
	for _, nr in { -5, 1.5, 0 / 0, math.huge, 2 ^ 60, "901", {}, true } :: { any } do krumm = krumm and mit("fresh", nr) == "aus 1 vip" end
	pruefe("Unsinnige Nummern (negativ, krumm, Text, unendlich …): nur dieser Artikel aus, eine Meldung", krumm)
	pruefe("Danach ist alles wieder an", Verkauf.an("fresh") and Verkauf.an("vip") and #Verkauf.fehler == 0)
	Verkauf.artikel("vip").angebot = false
	Verkauf.pruefen()
	pruefe("Nicht mehr angeboten: Käufer behalten alles (an, Nummer bekannt), nur kaufen geht nicht", Verkauf.an("vip") and Verkauf.vonNummer("pass", 902) == "vip" and not Verkauf.angeboten("vip") and #Verkauf.fehler == 0)
	Verkauf.artikel("vip").angebot = true
	Verkauf.pruefen()
	local a = Verkauf.artikel("passplus")
	a.nummer = 777
	Verkauf.pruefen()
	pruefe("Pass+ für immer: Nummer da, aber die Sperre hält ihn aus", not Verkauf.an() and Verkauf.PASS_PLUS == 0 and Verkauf.vonNummer("pass", 777) == nil)
	a.nummer = 0
	Verkauf.pruefen()
	for _, x in Verkauf.ARTIKEL do
		for _, t in x.teile do
			if not Kaufteile.teil(t) then pruefe("Teil „" .. t .. "“ gibt es", false) end
		end
	end
	-- Regel: nur feste Teile
	local rein = true
	for _, x in Verkauf.ARTIKEL do
		if x.id ~= "passplus" and (x.coins or x.gems or x.kiste or x.xp or (#x.teile == 0) == (x.ware == nil)) then rein = false end
	end
	pruefe("Kein Artikel enthält Coins, Juwelen, XP oder Kisten", rein)
	pruefe("Der Satz „Nachtschicht“ hat genau vier Teile, ohne den Skin", #Verkauf.artikel("gear").teile == 4 and not table.find(Verkauf.artikel("gear").teile, "skin_night"))
end

-- ---------- 2) Kaufteile stecken nirgends drin, wo man etwas erspielt ----------
if teil(2) then
	local z = { #D.SKINS, #MD.HUETE, #Zier.AUREN, #Zier.SCHUESSE }
	pruefe("Nachschlagen geht, Zählen sieht die Teile nicht", z[1] == 54 + #geladen["shared/Passmonat"].SKINS and z[2] == 27 and z[3] == 36 and z[4] == 21 and D.SKINS[1002].n == "Frische Farbe" and MD.HUETE[1002].n == "Grubenlampe" and Zier.stueck("a", 1002).n == "Warnlichter" and D.SKINS[1500] == nil and Zier.stueck("s", 1999) == nil, table.concat(z, "/"))
	local drin = false
	for _, liste in { D.SKINS, MD.HUETE, Zier.AUREN, Zier.SCHUESSE } do
		for i in liste do
			if i >= 1001 then drin = true end
		end
	end
	local function alles(): boolean return true end
	for art in F.D.KISTEN do
		for _ = 1, 60 do
			for _, r in F.kiste(art, function() return false end, nil, function() return false end, function() return false end, function() return false end) do
				if r.k == "i" and r.i >= 1001 then drin = true end
			end
		end
	end
	for tag = 0, 200 do
		for _, t in F.tagesShop(20000 + tag) do
			if t.i >= 1001 then drin = true end
		end
	end
	pruefe("Keine Schleife, keine Kiste (300 geöffnet) und kein Tagesangebot (201 Tage) enthält ein Kaufteil", not drin and alles())
end

-- ---------- 3) Jeder Pass: Erfolg, Abbruch, doppelte Meldung, Verlassen, Speicherfehler, ausgeschaltet ----------
for n, a in PAESSE do
	if not teil(3) then break end
	local uid = 6000 + n
	local s = kommt("P" .. a.id, uid)
	local p = Spielstand.von(s)
	local function gehoert(): boolean
		local alle = true
		for _, t in a.teile do alle = alle and Kauf.hat(s, t) and profile[s].laden.hat[t] == true end
		return alle
	end
	local function traegt(): boolean
		local k: any = Spielstand.kleid(s)
		for _, t in a.teile do
			local x = Kaufteile.teil(t)
			if k[x.art] ~= x.nr then return false end
		end
		return true
	end
	-- Abbruch
	schickt(s, "kaufWunsch", a.id)
	M.lauf(0.6)
	local auf = #(fensterAn[s] or {})
	X.fertig(s, "nein", nil, a.nummer)
	M.lauf(0.5)
	pruefe(a.id .. ", Abbruch: ein Fenster, danach gehört ihm nichts, kein Wort", auf == 1 and fensterAn[s][1] == a.id and not gehoert() and kaufwort(s) == "" and profile[s].laden.stand[a.id].s == "kaufen", auf .. " " .. kaufwort(s))
	-- Erfolg, dreimal gemeldet
	M.lauf(2.1)
	schickt(s, "kaufWunsch", a.id)
	M.lauf(0.6)
	X.fertig(s, "ja", nil, a.nummer)
	X.fertig(s, "ja", nil, a.nummer)
	M.lauf(0.7)
	X.fertig(s, "ja", nil, a.nummer)
	M.lauf(0.7)
	pruefe(a.id .. ", Erfolg und doppelte Meldung: alle Teile da und angelegt, ein Dank je Kaufsignal-Runde", gehoert() and traegt() and gesagt(s, "Danke!") >= 1 and gesagt(s, "Danke!") <= 2 and profile[s].laden.stand[a.id].s == "gehoert", gesagt(s, "Danke!"))
	pruefe(a.id .. ": Im Spielstand steht nicht, dass es ihm gehört", not besitzImStand(p))
	pruefe(a.id .. ": fremde Artikel sind davon nicht berührt", Kauf.hat(s, "effekt_konfetti") == (a.id == "confetti") and Kauf.hat(s, "skin_night") == (a.id == "night"))
	M.lauf(2.1)
	auf = #fensterAn[s]
	schickt(s, "kaufWunsch", a.id)
	M.lauf(0.6)
	pruefe(a.id .. ": Wer es hat, bekommt kein zweites Kauffenster", #fensterAn[s] == auf and gesagt(s, "gehört dir schon") == 1)
	geht(s)
	-- Verlassen mitten im Kauf, dazu fällt der Speicher aus: Der Besitz liegt bei Roblox, verloren geht nichts
	s = kommt("Q" .. a.id, uid + 100)
	X.dauer = 1
	schickt(s, "kaufWunsch", a.id)
	M.lauf(1.5)
	X.fertig(s, "ja", 3, a.nummer)
	M.ladenFehler = true
	geht(s, 20)
	M.ladenFehler = false
	X.dauer = 0.2
	local fehlerfrei = #M.fehler == 0
	s = kommt("Q" .. a.id, uid + 100)
	pruefe(a.id .. ", mitten im Kauf gegangen und Speicher ausgefallen: beim nächsten Besuch ist alles da", fehlerfrei and gehoert())
	geht(s)
	-- ausgeschaltet
	a.nummer = 0
	Verkauf.pruefen()
	X.fertig({ UserId = uid + 200 }, "nein", nil, 1)
	local s2 = kommt("R" .. a.id, uid + 200)
	eigenes(uid + 200)[900 + n] = "ja"
	schickt(s2, "kaufWunsch", a.id)
	X.fertig(s2, "ja", nil, 900 + n)
	M.lauf(1)
	local da = false
	for _, t in a.teile do da = da or (Kauf.hat(s2, t) and #Verkauf.artikel(a.id).teile > 0) end
	pruefe(a.id .. ", ausgeschaltet: kein Fenster, kein Besitz, keine Karte", not da and fensterAn[s2] == nil and profile[s2].laden.stand[a.id] == nil and kaufwort(s2) == "", kaufwort(s2))
	geht(s2)
	a.nummer = 900 + n
	Verkauf.pruefen()
end
fehlerZeigen("Alle Pässe")

-- ---------- 4) Sparsam fragen, Ausfall, falsche Nummer ----------
if teil(4) then
	local s = kommt("Sparsam", 6300, 0)
	M.lauf(6)
	-- (nur seine Fragen: Andere Spieler auf dem Server werden nebenher geprüft)
	pruefe("Beim Betreten: jeder Pass genau einmal gefragt, nie zwei Fragen zugleich", X.fragenVon[6300] == 9 and X.zugleichMax == 1 and profile[s].laden.stand.confetti.s == "kaufen", X.fragenVon[6300] .. " Fragen, " .. X.zugleichMax .. " zugleich")
	local f = X.fragenVon[6300]
	for _ = 1, 40 do schickt(s, "ladenSchau") end
	M.lauf(3)
	pruefe("Laden vierzigmal geöffnet: höchstens eine Runde Fragen", X.fragenVon[6300] - f <= 9, X.fragenVon[6300] - f)
	-- auf der Webseite gekauft
	eigenes(6300)[904] = "ja"
	M.lauf(62)
	schickt(s, "ladenSchau")
	M.lauf(4)
	pruefe("Auf der Webseite gekauft: da, sobald man den Laden öffnet; der Satz bringt alle vier Teile", Kauf.hat(s, "hut_lampe") and Kauf.hat(s, "aura_warn") and Kauf.hat(s, "schuss_amber") and Kauf.hat(s, "effekt_aus") and not Kauf.hat(s, "skin_night"))
	-- Ausfall: die letzte Antwort bleibt
	X.ausfall = true
	Kauf.pruefen(s, nil, "gear")
	M.lauf(1)
	pruefe("Ausfall mitten im Besuch: Er behält, was er hat", Kauf.hat(s, "hut_lampe") and profile[s].laden.stand.gear.s == "gehoert")
	geht(s)
	f = X.fragen
	s = kommt("Sparsam", 6300, 4)
	pruefe("Ausfall beim Betreten: Die übrigen Fragen werden gar nicht erst gestellt", X.fragen - f <= 3, X.fragen - f)
	M.lauf(45)
	pruefe("… der Laden zeigt „nicht verfügbar“, nichts gehört ihm", profile[s].laden.stand.gear.s == "aus" and not Kauf.hat(s, "hut_lampe"), profile[s].laden.stand.gear.s)
	schickt(s, "kaufWunsch", "gear")
	M.lauf(1)
	pruefe("… und es geht kein Kauffenster auf", fensterAn[s] == nil)
	X.ausfall = false
	M.lauf(85)
	pruefe("Wiederkehr: von selbst wieder da", Kauf.hat(s, "hut_lampe") and Kauf.hat(s, "effekt_aus"))
	geht(s)
	-- Eine Nummer, die es bei Roblox nicht gibt, hält die anderen nicht auf
	X.ausfallNr[901] = true
	eigenes(6301)[909] = "ja"
	s = kommt("Tippfehler", 6301, 30)
	pruefe("Falsche Nummer bei einem Artikel: Alle anderen gehen trotzdem", Kauf.hat(s, "effekt_konfetti") and profile[s].laden.stand.fresh.s == "aus" and profile[s].laden.stand.vip.s == "kaufen", profile[s].laden.stand.fresh.s)
	X.ausfallNr[901] = nil
	geht(s)
	-- Gratis-Probe
	s = kommt("Probe", 6302)
	X.fertig(s, "probe", nil, 902)
	M.lauf(1)
	pruefe("Gratis-Probe: gehört ihm nicht, wird nicht angelegt, freundlicher Satz", not Kauf.hat(s, "aura_vip") and Spielstand.kleid(s).aura == 0 and gesagt(s, "Gratis-Probe") == 1 and profile[s].laden.stand.vip.probe == true)
	geht(s)
	-- Roblox zeigt den Kauf erst später: Bis dahin gehört ihm nichts, auch wenn das Signal schon da ist
	s = kommt("Spaet", 6304)
	X.fertig(s, "ja", 5, 902)
	M.lauf(0.06)
	local sofort = Kauf.hat(s, "aura_vip")
	M.lauf(2)
	pruefe("Signal „gekauft“, Roblox zeigt ihn noch nicht: „wird geprüft“, kein Teil", not sofort and not Kauf.hat(s, "aura_vip") and profile[s].laden.stand.vip.s == "prueft", profile[s].laden.stand.vip.s)
	M.lauf(12)
	pruefe("… dann ist er da, ein einziges „Danke“", Kauf.hat(s, "aura_vip") and profile[s].laden.stand.vip.s == "gehoert" and gesagt(s, "Danke! Gekauft") == 1)
	geht(s)
	-- zwei Pässe mit demselben Teil: Fällt einer weg, bleibt das Teil
	eigenes(6303)[904], eigenes(6303)[906] = "ja", "ja"
	s = kommt("Doppelt", 6303, 5)
	schickt(s, "kaufTeil", "hut_lampe", true)
	eigenes(6303)[904] = nil
	Kauf.pruefen(s, nil, "gear")
	M.lauf(1)
	pruefe("Satz zurückgegeben, Hut noch einzeln gekauft: Der Hut bleibt, die Aura geht", Kauf.hat(s, "hut_lampe") and Spielstand.kleid(s).hut == 1002 and not Kauf.hat(s, "aura_warn"))
	geht(s)
	fehlerZeigen("Fragen und Ausfall")
end

-- ---------- 5) Tragen, Ablegen, Rückgabe ----------
if teil(5) then
	local s = kommt("Mode", 6400)
	local p = Spielstand.von(s)
	p.skins["3"], p.huete["2"], p.auren["1"] = true, true, true
	schickt(s, "skin", 3)
	schickt(s, "hut", 2)
	schickt(s, "zier", "a", 1)
	local coins = p.coins
	X.fertig(s, "ja", nil, 901)
	M.lauf(1)
	local k = Spielstand.kleid(s)
	pruefe("Gekaufter Satz liegt über den erspielten Sachen, die bleiben gemerkt", k.skin == 1001 and k.hut == 1001 and k.schuss == 1001 and k.aura == 1 and p.skin == 3 and p.hut == 2)
	pruefe("Menü sieht dasselbe: getragen und besessen, aber nur in der Kopie", profile[s].skin == 1001 and profile[s].skins["1001"] == true and profile[s].huete["1001"] == true and p.skins["1001"] == nil)
	schickt(s, "skin", 3)
	pruefe("Erspielten Skin angetippt: Der gilt wieder, der gekaufte Hut bleibt auf", Spielstand.kleid(s).skin == 3 and Spielstand.kleid(s).hut == 1001)
	schickt(s, "skin", 1001)
	pruefe("Gekauften Skin auf der Skin-Seite angelegt: ohne Coins", Spielstand.kleid(s).skin == 1001 and p.coins == coins)
	schickt(s, "kaufTeil", "hut_fresh", false)
	pruefe("Ablegen: der erspielte Hut ist wieder auf", Spielstand.kleid(s).hut == 2)
	schickt(s, "hut", 0)
	schickt(s, "kaufTeil", "hut_fresh", true)
	schickt(s, "hut", 0)
	pruefe("„Ohne Hut“ nimmt auch den gekauften ab", Spielstand.kleid(s).hut == 0)
	schickt(s, "zier", "s", 1001)
	schickt(s, "zier", "s", 0)
	pruefe("„Normaler Schuss“ nimmt auch die gekaufte Farbe weg", Spielstand.kleid(s).schuss == 0)
	-- Sammler und Kisten
	local gesamt = F.sammlungVon(p)
	schickt(s, "kaufTeil", "hut_fresh", true)
	pruefe("Gekaufte Teile zählen nicht für die Sammlung, auch nicht im Menü", F.sammlungVon(p) == gesamt and F.sammlungVon(profile[s]) == gesamt, gesamt)
	-- Speichern und Wiederkommen
	geht(s, 1)
	pruefe("Gespeichert ist nur der Wunsch", not besitzImStand(M.lager.u6400) and M.lager.u6400.kw.hut == 1001 and M.lager.u6400.kw.skin == 1001)
	s = kommt("Mode", 6400)
	p = Spielstand.von(s)
	pruefe("Wiedergekommen: trägt es wieder", Spielstand.kleid(s).skin == 1001 and Spielstand.kleid(s).hut == 1001)
	-- Mitten im Match gekauft
	inLobby(false)
	local figur = { skin = 3, id = 1 }
	Kampf.von = function(x: any): any return if x == s then figur else kampfVon(x) end
	eigenes(6400)[903] = "ja"
	X.fertig(s, "ja", nil, 903)
	M.lauf(1.5)
	pruefe("Mitten im Match gekauft (Laden von Roblox): sein nächstes Leben trägt den Skin", figur.skin == 1002 and Spielstand.kleid(s).skin == 1002, figur.skin)
	inLobby(true)
	-- Rückgabe
	schickt(s, "kaufTeil", "skin_fresh", true)
	eigenes(6400)[901], eigenes(6400)[903] = nil, nil
	Kauf.RUECKGABE, Kauf.RUNDGANG = 1, 5
	M.lauf(80)
	k = Spielstand.kleid(s)
	pruefe("Rückgabe: Der Rundgang merkt es, alle Teile sind weg, der erspielte Skin ist wieder da", not Kauf.hat(s, "skin_fresh") and not Kauf.hat(s, "skin_night") and k.skin == 3 and k.hut == 0 and k.schuss == 0 and p.kw == nil and profile[s].skin == 3 and profile[s].skins["1001"] == nil, k.skin .. "/" .. k.hut)
	Kauf.RUECKGABE, Kauf.RUNDGANG = 600, 60
	geht(s)
	-- Schild und Effekt: Merkmale für alle
	s = kommt("Star", 6401)
	pruefe("Ohne Kauf kein Merkmal", s:GetAttribute("KaufSchild") == nil and s:GetAttribute("KaufEffekt") == nil)
	X.fertig(s, "ja", nil, 902)
	M.lauf(1)
	X.fertig(s, "ja", nil, 909)
	M.lauf(1)
	pruefe("VIP und Effekt: Merkmale KaufSchild und KaufEffekt stehen am Spieler", s:GetAttribute("KaufSchild") == 1001 and s:GetAttribute("KaufEffekt") == 1002)
	schickt(s, "kaufTeil", "schild_vip", false)
	schickt(s, "kaufTeil", "effekt_konfetti", false)
	pruefe("Schild und Effekt lassen sich abschalten", s:GetAttribute("KaufSchild") == nil and s:GetAttribute("KaufEffekt") == nil)
	geht(s, 1)
	s = kommt("Star", 6401)
	pruefe("… das bleibt beim nächsten Besuch so, und wieder einschalten geht", s:GetAttribute("KaufSchild") == nil)
	schickt(s, "kaufTeil", "schild_vip", true)
	pruefe("… wieder an", s:GetAttribute("KaufSchild") == 1001)
	geht(s)
	-- Beschädigter Stand
	local st = M.lager.u6401
	st.skin, st.hut, st.skins["1002"], st.huete["1001"], st.kw, st.kv, st.kb = 1002, 1001, true, true, { skin = "ja", hut = 7, aura = 1999, schild = 0 }, { feuerwerk = "viel", [3] = 1 }, { ["kauf-alt"] = "kaputt" }
	s = kommt("Star", 6401)
	p = Spielstand.von(s)
	pruefe("Beschädigter Stand: kein geschenktes Kaufteil, nur der gültige Rest bleibt, Kaufnummern gehen nie verloren", not besitzImStand(p) and Spielstand.kleid(s).skin == 0 and p.kw.skin == nil and p.kw.hut == nil and p.kw.schild == 0 and p.kv.feuerwerk == 0 and type(p.kb["kauf-alt"]) == "table")
	geht(s)
	-- Während er weg war, wurde der Kauf zurückgegeben: Im Stand steht noch der Wunsch, Roblox antwortet noch nicht
	M.lager.u6401.kw = { skin = 1002, effekt = 1001 }
	X.dauer = 2
	s = kommt("Star", 6401, 0)
	local kl = Spielstand.kleid(s)
	local vorher = kl.skin == 0 and kl.effekt == 0 and s:GetAttribute("KaufEffekt") == nil
	X.dauer = 0.2
	M.lauf(12)
	p = Spielstand.von(s)
	pruefe("Rückgabe zwischen zwei Besuchen: Er trägt es keinen Augenblick, danach ist auch der Wunsch weg", vorher and Spielstand.kleid(s).skin == 0 and (p.kw == nil or (p.kw.skin == nil and p.kw.effekt == nil)))
	geht(s)
	fehlerZeigen("Tragen und Rückgabe")
end

-- ---------- 6) Gefälschte Aktionen ----------
if teil(6) then
	local s = kommt("Schummler", 6500)
	local p = Spielstand.von(s)
	p.coins, p.gems = 1e9, 1e6
	for _, a in { { "skin", 1001 }, { "skin", 1002 }, { "skin", 1999 }, { "hut", 1001 }, { "hut", 1002 }, { "zier", "a", 1001 }, { "zier", "s", 1002 }, { "zier", "s", 1001.5 }, { "skin", math.huge }, { "hut", 0 / 0 }, { "kaufTeil", "skin_night", true }, { "kaufTeil", "schild_vip", true }, { "kaufTeil", 1001, true },
		{ "kaufTeil", { "skin_night" }, true }, { "kaufTeil", "skin_night", "ja" }, { "feuerwerk", 5 }, { "feuerwerk" }, { "kaufWunsch", "passplus" }, { "kaufWunsch", "gibtsnicht" }, { "kaufWunsch", 901 }, { "kaufWunsch", { id = "vip" } }, { "kauf", "vip" }, { "geliefert", "feuerwerk" }, { "ladenSchau", { Owned = true } } } :: { { any } } do
		schickt(s, table.unpack(a))
	end
	M.lauf(1)
	local k: any = Spielstand.kleid(s)
	local nichts = true
	for _, v in k do nichts = nichts and v == 0 end
	pruefe("Gefälschte Aktionen: kein Teil, kein Feuerwerk, keine Coins weg, kein Fenster", nichts and p.coins == 1e9 and p.gems == 1e6 and p.kw == nil and p.kv == nil and #werke == 0 and fensterAn[s] == nil and not besitzImStand(p))
	local f = X.fragen
	for _ = 1, 300 do Aktion.OnServerEvent:Fire(s, "kaufWunsch", "vip") Aktion.OnServerEvent:Fire(s, "ladenSchau") end
	M.lauf(5)
	pruefe("600 Anfragen auf einmal: höchstens zehn Fragen an Roblox und zwei Fenster", X.fragen - f <= 10 and #(fensterAn[s] or {}) <= 2, (X.fragen - f) .. " Fragen, " .. #(fensterAn[s] or {}) .. " Fenster")
	-- im laufenden Kampf
	inLobby(false)
	Kampf.von = function(x: any): any return if x == s then { lebt = false, id = 1 } else kampfVon(x) end
	local phase = Gui.stand and Gui.stand.phase
	local vor = #(fensterAn[s] or {})
	M.lauf(3)
	-- (Z.phase ist im Server verborgen: gewartet wird, bis wirklich ein Match läuft)
	for _ = 1, 200 do
		if Gui.stand and Gui.stand.phase == "spiel" then break end
		Aktion.OnServerEvent:Fire(ich, "stimme", 1)
		M.lauf(1)
	end
	phase = Gui.stand.phase
	schickt(s, "kaufWunsch", "vip")
	schickt(s, "kaufWunsch", "feuerwerk")
	M.lauf(1)
	pruefe("Im Kampf und ausgeschieden: Der Server öffnet kein Kauffenster", phase == "spiel" and #(fensterAn[s] or {}) == vor, phase)
	inLobby(true)
	geht(s)
	fehlerZeigen("Gefälschte Aktionen")
end

-- ---------- 7) Feuerwerk: jeder Kauf genau einmal ----------
local FW = 950 -- Nummer des Feuerwerks (siehe tests/kauf.sh)
local function vorrat(s: any): number return Beleg.vorrat(Spielstand.von(s), "feuerwerk") end
local function gelagert(uid: number): number
	local st = M.lager["u" .. uid]
	return if st and st.kv then st.kv.feuerwerk or 0 else 0
end
if teil(7) then
	pruefe("Eine Funktion nimmt alle Kaufbestätigungen an (BindReceiptHandler), der alte Weg bleibt leer", X.handlerZahl == 1 and X.handler ~= nil and game:GetService("MarketplaceService")._p.ProcessReceipt == nil)
	local s = kommt("Fest", 6600)
	-- Abbruch
	schickt(s, "kaufWunsch", "feuerwerk")
	M.lauf(0.3)
	game:GetService("MarketplaceService").PromptProductPurchaseFinished:Fire(6600, FW, false)
	M.lauf(0.5)
	pruefe("Feuerwerk, Abbruch: ein Fenster, kein Stück", #(fensterAn[s] or {}) == 1 and vorrat(s) == 0 and kaufwort(s) == "")
	-- Erfolg
	local b = X.bezahlt(s, FW, 5)
	M.lauf(1)
	pruefe("Feuerwerk, Erfolg: fünf Stück im Speicher, dann erst bestätigt, ein Dank", X.antworten[b.PurchaseId] == "ja" and vorrat(s) == 5 and gelagert(6600) == 5 and gesagt(s, "Danke!") == 1 and profile[s].laden.vorrat.feuerwerk == 5)
	local e = M.lager.u6600.kb[b.PurchaseId]
	pruefe("Kauf-Protokoll: Artikel, Menge, Robux, Zeit", e.a == "feuerwerk" and e.n == 5 and e.r == 5 and e.t > 1e9)
	-- doppelte Meldung
	for _ = 1, 3 do X.melden(b) end
	M.lauf(1)
	pruefe("Feuerwerk, doppelte Meldung: bestätigt, aber nichts noch einmal", X.antworten[b.PurchaseId] == "ja" and vorrat(s) == 5 and gelagert(6600) == 5 and gesagt(s, "Danke!") == 1)
	-- zweimal im selben Augenblick
	M.lagerWarten = { u6600 = 1 }
	local b2 = X.bezahlt(s, FW, 5)
	X.melden(b2)
	M.lauf(0.5)
	pruefe("Solange nicht gespeichert ist: keine Bestätigung und keine benutzbare Ware", X.antworten[b2.PurchaseId] ~= "ja" and vorrat(s) == 5 and gelagert(6600) == 5, X.antworten[b2.PurchaseId])
	M.lauf(3)
	M.lagerWarten = nil
	X.melden(b2)
	M.lauf(1)
	pruefe("Zwei Meldungen im selben Augenblick: ein Mal fünf Stück", vorrat(s) == 10 and gelagert(6600) == 10 and X.antworten[b2.PurchaseId] == "ja", vorrat(s))
	-- Speicher aus
	M.ladenFehler = true
	local b3 = X.bezahlt(s, FW, 5)
	M.lauf(12)
	pruefe("Feuerwerk, Fehler beim Speichern: nicht bestätigt, nicht benutzbar", X.antworten[b3.PurchaseId] == "nein" and vorrat(s) == 10 and gelagert(6600) == 10, X.antworten[b3.PurchaseId])
	X.melden(b3)
	M.lauf(12)
	pruefe("… auch die zweite Meldung wird nicht bestätigt und nichts verdoppelt", X.antworten[b3.PurchaseId] == "nein" and Spielstand.von(s).kv.feuerwerk == 15)
	M.ladenFehler = false
	X.melden(b3)
	M.lauf(2)
	pruefe("… Speicher wieder da: genau einmal geliefert", X.antworten[b3.PurchaseId] == "ja" and vorrat(s) == 15 and gelagert(6600) == 15, vorrat(s))
	-- voller Vorrat
	M.lauf(2.1)
	local auf = #fensterAn[s]
	schickt(s, "kaufWunsch", "feuerwerk")
	pruefe("Vorrat voll (15): kein Kauffenster mehr", #fensterAn[s] == auf and gesagt(s, "Vorrat ist voll") == 1)
	local b4 = X.bezahlt(s, FW, 5)
	M.lauf(1)
	pruefe("… wer trotzdem bezahlt hat (zweites Gerät), bekommt seine Ware", X.antworten[b4.PurchaseId] == "ja" and vorrat(s) == 20)
	geht(s, 1)
	-- Spieler nicht da
	local b5 = X.bezahlt({ UserId = 6600 }, FW, 5)
	M.lauf(1)
	pruefe("Spieler nicht auf diesem Server: nicht bestätigt, nichts gebucht", X.antworten[b5.PurchaseId] == "nein" and gelagert(6600) == 20)
	s = kommt("Fest", 6600)
	X.melden(b5)
	M.lauf(1)
	pruefe("… beim nächsten Besuch kommt sie an", X.antworten[b5.PurchaseId] == "ja" and vorrat(s) == 25)
	geht(s, 1)
	-- unbekannte Nummer
	s = kommt("Fremd", 6601)
	X.ware[951] = { PriceInRobux = 5, IsForSale = true }
	local b6 = X.bezahlt(s, 951, 5)
	M.lauf(1)
	pruefe("Unbekannte Produkt-Nummer: nie bestätigt, nichts gebucht", X.antworten[b6.PurchaseId] == "nein" and Spielstand.von(s).kb == nil and Spielstand.von(s).kv == nil)
	for _, x in { {}, { PurchaseId = "" }, { PurchaseId = 5, ProductId = FW, PlayerId = 6601 }, { PurchaseId = "x1", ProductId = "950", PlayerId = 6601 } } :: { any } do
		if Beleg.annehmen(x) then pruefe("Kaputter Beleg abgelehnt", false) end
	end
	M.lauf(1)
	pruefe("Kaputte Belege: abgelehnt", Spielstand.von(s).kb == nil)
	-- ausgeschaltet und „nicht mehr anbieten“
	local art = Verkauf.artikel("feuerwerk")
	art.angebot = false
	schickt(s, "kaufWunsch", "feuerwerk")
	local b7 = X.bezahlt(s, FW, 5)
	M.lauf(1)
	pruefe("Nicht mehr im Angebot: kein Fenster, aber ein schon bezahlter Kauf wird geliefert", fensterAn[s] == nil and X.antworten[b7.PurchaseId] == "ja" and vorrat(s) == 5)
	art.angebot = true
	art.nummer = 0
	Verkauf.pruefen()
	local b8 = X.bezahlt(s, FW, 5)
	schickt(s, "kaufWunsch", "feuerwerk")
	M.lauf(1)
	pruefe("Feuerwerk, ausgeschaltet: kein Fenster, keine Bestätigung", fensterAn[s] == nil and X.antworten[b8.PurchaseId] == "nein" and Spielstand.von(s).kv.feuerwerk == 5)
	art.nummer = FW
	Verkauf.pruefen()
	X.melden(b8)
	M.lauf(1)
	pruefe("… Nummer wieder da: Der offene Kauf kommt an", X.antworten[b8.PurchaseId] == "ja" and vorrat(s) == 10)
	geht(s, 1)
	fehlerZeigen("Feuerwerk kaufen")
end

-- ---------- 8) Absturz, Verlassen, zwei Server ----------
if teil(8) then
	-- Absturz zwischen Speichern und Bestätigen: Roblox hat die Antwort nie bekommen und meldet auf einem anderen Server noch einmal
	local s = kommt("Absturz", 6700)
	local b = X.bezahlt(s, FW, 5)
	M.lauf(1)
	X.belege[b.PurchaseId] = b
	geht(s, 1)
	s = kommt("Absturz", 6700)
	X.melden(b)
	M.lauf(1)
	pruefe("Absturz nach dem Speichern, vor dem Bestätigen: nur noch bestätigt, nichts doppelt", X.antworten[b.PurchaseId] == "ja" and vorrat(s) == 5 and gelagert(6700) == 5)
	-- Absturz vor dem Speichern: Der Server ist weg, im Speicher steht der alte Stand
	M.ladenFehler = true
	local b2 = X.bezahlt(s, FW, 5)
	M.lauf(12)
	geht(s, 25)
	M.ladenFehler = false
	pruefe("Absturz vor dem Speichern: im Speicher weder Ware noch Kaufnummer", gelagert(6700) == 5 and M.lager.u6700.kb[b2.PurchaseId] == nil and X.antworten[b2.PurchaseId] == "nein")
	M.lager.u6700.sitz = nil
	s = kommt("Absturz", 6700)
	X.melden(b2)
	M.lauf(1)
	pruefe("… die nächste Meldung liefert, genau einmal", X.antworten[b2.PurchaseId] == "ja" and vorrat(s) == 10 and gelagert(6700) == 10)
	-- Verlassen, während gespeichert wird
	M.lagerWarten = { u6700 = 2 }
	local b3 = X.bezahlt(s, FW, 5)
	M.lauf(0.3)
	geht(s, 12)
	M.lagerWarten = nil
	local nachher = gelagert(6700)
	s = kommt("Absturz", 6700)
	X.melden(b3)
	M.lauf(1)
	pruefe("Feuerwerk, mitten im Kauf gegangen: nach dem Wiederkommen genau fünf mehr", X.antworten[b3.PurchaseId] == "ja" and vorrat(s) == 15 and gelagert(6700) == 15, nachher .. " → " .. vorrat(s))
	-- Zwei Server: Ein anderer hat den Stand übernommen
	M.lager.u6700.sitz = { id = "anderer-server", t = M.os.time() }
	M.lager.u6700.sn += 1
	local b4 = X.bezahlt(s, FW, 5)
	M.lauf(2)
	pruefe("Zwei Server: Der alte bestätigt nicht und schreibt nicht", X.antworten[b4.PurchaseId] == "nein" and gelagert(6700) == 15 and M.lager.u6700.kb[b4.PurchaseId] == nil)
	schickt(s, "kaufWunsch", "feuerwerk")
	M.lauf(0.5)
	pruefe("… und öffnet kein Fenster für etwas, das er nicht speichern kann", fensterAn[s] == nil)
	X.melden(b4)
	M.lauf(7)
	pruefe("… auch später nicht", X.antworten[b4.PurchaseId] == "nein" and gelagert(6700) == 15)
	geht(s, 1)
	M.lager.u6700.sitz = nil
	s = kommt("Absturz", 6700)
	X.melden(b4)
	M.lauf(1)
	pruefe("… der Server mit dem gültigen Stand liefert", X.antworten[b4.PurchaseId] == "ja" and vorrat(s) == 20 and gelagert(6700) == 20)
	-- Der Stand lädt noch
	geht(s, 1)
	M.leseWarten, M.lagerWarten = { u6700 = 3 }, { u6700 = 3 }
	s = kommt("Absturz", 6700, 0.2)
	local b5 = X.bezahlt(s, FW, 5)
	M.lauf(1)
	local frueh = X.antworten[b5.PurchaseId]
	M.lauf(12)
	M.leseWarten, M.lagerWarten = nil, nil
	X.melden(b5)
	M.lauf(1)
	pruefe("Kauf, bevor der Stand geladen ist: gewartet, dann genau einmal geliefert", frueh == "" and X.antworten[b5.PurchaseId] == "ja" and vorrat(s) == 25, frueh)
	-- Der Server geht zu
	local b6 = X.bezahlt(s, FW, 5, true)
	X.melden(b6)
	M.lauf(0.1)
	Spielstand.verabschieden(s, true)
	M.lauf(3)
	pruefe("Server geht zu: Ware und Kaufnummer stehen beide da oder beide nicht", (gelagert(6700) == 30) == (M.lager.u6700.kb[b6.PurchaseId] ~= nil), gelagert(6700))
	geht(s, 1)
	-- Besitzer-Menü: Kaufnummern und Vorrat bleiben beim Tausch stehen
	s = kommt("Chef", 6701)
	local b7 = X.bezahlt(s, FW, 5)
	M.lauf(1)
	local p = Spielstand.von(s)
	local istEcht = Besitzer.ist
	Besitzer.ist = function(x: any): boolean return x == s or istEcht(x) end
	schickt(s, "besitzer", "neuling")
	local waehrend = Beleg.vorrat(p, "feuerwerk")
	local b8 = X.bezahlt(s, FW, 5)
	M.lauf(1)
	schickt(s, "besitzer", "zurueck")
	Besitzer.ist = istEcht
	X.melden(b7)
	X.melden(b8)
	M.lauf(1)
	pruefe("Besitzer-Menü hin und zurück: kein Kauf verloren, keiner doppelt", waehrend == 5 and vorrat(s) == 10 and X.antworten[b7.PurchaseId] == "ja" and X.antworten[b8.PurchaseId] == "ja", waehrend .. "/" .. vorrat(s))
	geht(s, 1)
	fehlerZeigen("Absturz und zwei Server")
end

-- ---------- 9) Alte Kaufnummern, alter Empfangsweg ----------
if teil(9) then
	local jetzt = M.os.time()
	local function stand(anzahl: number, alter: number, besuch: number): any
		local kb = {}
		for i = 1, anzahl do kb["alt-" .. i] = { a = "feuerwerk", n = 5, r = 5, t = jetzt - alter * 86400 + i, s = besuch } end
		return { sn = 10, kb = kb }
	end
	local function rest(p: any): number
		Beleg.flicken(p)
		local n = 0
		for _ in p.kb do n += 1 end
		return n
	end
	pruefe("Kaufnummern: 200 alte bleiben alle", rest(stand(200, 400, 1)) == 200)
	local p = stand(260, 400, 1)
	pruefe("… über 200 gehen nur die ältesten", rest(p) == 200 and p.kb["alt-60"] == nil and p.kb["alt-61"] ~= nil)
	pruefe("… jünger als ein halbes Jahr: keine einzige", rest(stand(260, 170, 1)) == 260)
	pruefe("… seither nicht dreimal wieder da gewesen: keine einzige", rest(stand(260, 400, 8)) == 260)
	-- Rückfall auf ProcessReceipt
	local alt = X.handler
	X.handler, X.ohneBinder = nil, true
	Beleg.start({ von = Spielstand.von, gespeichert = Spielstand.gespeichert, speichern = Spielstand.speichern, geliefert = function(sp: any) Spielstand.senden(sp) end })
	local s = kommt("AlterWeg", 6800)
	local b = X.bezahlt(s, FW, 5)
	M.lauf(1)
	X.melden(b)
	M.lauf(1)
	pruefe("Ohne BindReceiptHandler nimmt der alte Weg (ProcessReceipt) an, genauso genau einmal", type(game:GetService("MarketplaceService")._p.ProcessReceipt) == "function" and X.antworten[b.PurchaseId] == "ja" and gelagert(6800) == 5)
	game:GetService("MarketplaceService")._p.ProcessReceipt = nil
	X.handler, X.ohneBinder = alt, false
	geht(s, 1)
	fehlerZeigen("Alte Nummern")
end

-- ---------- 10) Feuerwerk zünden ----------
if teil(10) then
	local s, s2 = kommt("Zuender", 6900), kommt("Zweiter", 6901)
	X.bezahlt(s, FW, 5)
	X.bezahlt(s2, FW, 5)
	M.lauf(1)
	inLobby(false)
	Lobby.hat = function(): boolean return false end
	schickt(s, "feuerwerk")
	pruefe("Nicht in der Lobby: kein Feuerwerk, kein Stück weg", #werke == 0 and vorrat(s) == 5 and gesagt(s, "nur in der Lobby") == 1)
	inLobby(true)
	lobbyRest = 8
	schickt(s, "feuerwerk")
	pruefe("Das Match beginnt in 8 s: kein Feuerwerk, das mittendrin abbricht, kein Stück weg", #werke == 0 and vorrat(s) == 5 and gesagt(s, "Das Match beginnt gleich") == 1)
	lobbyRest = 30
	schickt(s, "feuerwerk")
	pruefe("In der Lobby: Nachricht an alle, ein Stück weniger", #werke == 1 and werke[1].u == 6900 and vorrat(s) == 4)
	schickt(s, "feuerwerk")
	schickt(s2, "feuerwerk")
	pruefe("Höchstens eines je Minute und Server, auch von einem anderen Spieler; es geht kein Stück verloren", #werke == 1 and vorrat(s) == 4 and vorrat(s2) == 5 and gesagt(s2, "Gerade war schon") == 1)
	M.lauf(60)
	schickt(s2, "feuerwerk")
	pruefe("Nach einer Minute geht das nächste", #werke == 2 and vorrat(s2) == 4)
	geht(s, 1)
	geht(s2, 1)
	pruefe("Verbrauchtes ist gespeichert", gelagert(6900) == 4 and gelagert(6901) == 4)
	fehlerZeigen("Feuerwerk zünden")
end

-- ---------- 11) Die Seite ----------
if teil(11) then
	inLobby(false)
	local pg = ich:WaitForChild("PlayerGui")
	local function karte(id: string): any return pg:FindFirstChild("Laden_" .. id, true) end
	local reiter: any = nil
	for _, o in pg:GetDescendants() do
		if o:IsA("TextButton") and o.Text == "Laden" then reiter = o end
	end
	-- Warten, bis er wirklich in der Lobby steht
	local function pause()
		for _ = 1, 700 do
			if Gui.stand and Gui.stand.phase == "pause" and (Gui.stand.wartet or Gui.stand.rest > 12) then return end
			M.lauf(1)
		end
	end
	pause()
	M.lauf(3)
	pruefe("Reiter „Laden“ ist da, die Seite ging nie von selbst auf", reiter ~= nil and reiter.Visible == true and Gui.reiter ~= "laden" and karte("fresh") == nil)
	pruefe("Laden von Roblox ist in der Lobby sichtbar", M.coreGui.ExperienceShop == true, tostring(M.coreGui.ExperienceShop))
	Gui.menu(true, "laden")
	M.lauf(2)
	local alleDa = true
	for _, a in PAESSE do
		local da = 0
		for _, o in pg:GetDescendants() do
			if o.Name == "Laden_" .. a.id then da += 1 end
		end
		alleDa = alleDa and da == 1
	end
	pruefe("Alle zehn Karten stehen da, Pass+ nicht", alleDa and karte("feuerwerk") ~= nil and karte("passplus") == nil)
	local t = texte(karte("fresh"))
	pruefe("Karte: Preis von Roblox, genauer Inhalt, „nur Aussehen“, „einmal kaufen, behalten“", hat(t, "Kaufen · 101 Robux") and hat(t, "Frische Farbe") and hat(t, "Farbeimer") and hat(t, "Minzspritzer") and hat(t, "Nur Aussehen") and hat(t, "Einmal kaufen, behalten"), t)
	local alles = texte(pg)
	pruefe("Kein Druck: kein „nur noch“, kein „heute“, kein Rabatt, kein Ausrufezeichen auf der Seite", not hat(texte(karte("gear")), "!") and not hat(t, "nur noch") and not hat(t, "heute") and not hat(string.lower(alles), "rabatt") and not hat(t, "%"))
	pruefe("Satz: Der Vergleich ist aus den echten Einzelpreisen gerechnet (106 + 107 + 105 + 108)", hat(texte(karte("gear")), "Einzeln kosten diese Teile zusammen 426 Robux"), texte(karte("gear")))
	pruefe("Einsteiger-Satz: Teile, die es nicht einzeln gibt, bekommen keinen erfundenen Vergleich", not hat(t, "Einzeln kosten"))
	pruefe("Der Satz „nie mit echtem Geld“ steht nirgends mehr", (function(): boolean
		local ok2 = true
		for _, r in { "kisten", "pass", "laden" } do
			Gui.menu(true, r)
			M.lauf(0.1)
			ok2 = ok2 and not hat(texte(pg), "nie mit echtem Geld")
		end
		return ok2
	end)())
	-- kaufen
	Gui.menu(true, "laden")
	M.lauf(0.6)
	local k = pg:FindFirstChild("LadenKaufen_lamp", true)
	pruefe("Kaufknopf: für den Controller wählbar, hoch genug", k ~= nil and k.Selectable ~= false and k.Size.Y.Offset >= 40)
	k.Activated:Fire()
	M.lauf(1)
	pruefe("Tipp auf „Kaufen“: genau ein Fenster von Roblox, mit der richtigen Nummer", #X.fenster >= 1 and X.fenster[#X.fenster].id == 906 and X.fenster[#X.fenster].sp == ich and Gui.kaufOffen == true)
	X.fertig(ich, "ja", nil, 906)
	M.lauf(1)
	pruefe("Gekauft: Fenster-Zustand vorbei, Karte zeigt „Gehört dir“, kein Kaufknopf mehr", Gui.kaufOffen == false and hat(texte(karte("lamp")), "Gehört dir") and pg:FindFirstChild("LadenKaufen_lamp", true) == nil)
	t = texte(karte("gear"))
	local satzKnopf = pg:FindFirstChild("LadenKaufen_gear", true)
	pruefe("… kostet der Satz weniger als der Rest einzeln, bleibt sein Kaufknopf", satzKnopf ~= nil and satzKnopf.Visible ~= false and not hat(t, "Einzeln ist es für dich billiger"))
	X.pass[904].PriceInRobux = 400
	Fenster.vergessen("gear")
	Gui.menu(true, "laden")
	M.lauf(0.6)
	satzKnopf = pg:FindFirstChild("LadenKaufen_gear", true)
	pruefe("… kostet der Rest einzeln weniger (320 gegen 400): kein Kaufknopf beim Satz, dafür der Rat", (satzKnopf == nil or satzKnopf.Visible == false) and hat(texte(karte("gear")), "Einzeln ist es für dich billiger"), texte(karte("gear")))
	X.pass[904].PriceInRobux = 104
	Fenster.vergessen("gear")
	Gui.menu(true, "laden")
	M.lauf(0.6)
	pruefe("Satz: sagt vor dem Kauf, was man davon schon hat und was der Rest einzeln kostet", hat(t, "Davon hast du schon 1 von 4 Teilen") and hat(t, "kostet einzeln zusammen 320 Robux"), t)
	local teil = pg:FindFirstChild("Teil_hut_lampe", true)
	pruefe("Er trägt den Hut, die Kachel sagt „Ausgewählt“", profile[ich].hut == 1002 and hat(texte(teil), "Ausgewählt"))
	teil.Activated:Fire()
	M.lauf(0.3)
	pruefe("Tipp auf die Kachel legt ihn ab", profile[ich].hut == 0 and hat(texte(pg:FindFirstChild("Teil_hut_lampe", true)), "Anziehen"))
	Gui.menu(true, "skins")
	M.lauf(0.2)
	pruefe("Auf der Seite „Skins“ steht der gekaufte Hut, die anderen Kaufteile nicht", hat(texte(pg), "Grubenlampe") and not hat(texte(pg), "Farbeimer") and not hat(texte(pg), "Nachtschicht"))
	-- Produkt (die Pause kann inzwischen vorbei sein: dann erst die nächste abwarten)
	pause()
	M.lauf(1)
	Gui.menu(true, "laden")
	M.lauf(0.6)
	pg:FindFirstChild("LadenKaufen_feuerwerk", true).Activated:Fire()
	M.lauf(0.5)
	pruefe("Feuerwerk: Produkt-Fenster mit der richtigen Nummer", #X.warenFenster == 1 and X.warenFenster[1].id == FW)
	X.bezahlt(ich, FW, 5)
	M.lauf(1)
	pruefe("Feuerwerk: Vorrat steht auf der Karte, Knopf zum Zünden ist da", Gui.kaufOffen == false and hat(texte(karte("feuerwerk")), "Dein Vorrat: 5 von 15") and (Gui.stand.phase ~= "pause" or pg:FindFirstChild("FeuerwerkZuenden", true) ~= nil), texte(karte("feuerwerk")))
	-- Der Satz an die Kinder steht über dem ersten Kaufknopf
	local eltern: any = nil
	for _, o in pg:GetDescendants() do
		if o:IsA("TextLabel") and hat(o.Text, "Frag vor jedem Kauf deine Eltern") then eltern = o end
	end
	pruefe("„Frag vor jedem Kauf deine Eltern“ steht über der ersten Karte", eltern ~= nil and eltern.LayoutOrder < karte("fresh").LayoutOrder)
	pruefe("Abschuss-Effekte: Die Karte sagt, dass sie bei Zombies nicht gelten", hat(texte(karte("confetti")), "Gilt nicht bei Zombies") and hat(texte(karte("gear")), "Gilt nicht bei Zombies") and not hat(texte(karte("vip")), "Zombies"))
	-- Zustände
	local q = table.clone(profile[ich])
	q.laden = table.clone(q.laden)
	q.laden.stand = table.clone(q.laden.stand)
	for z, satz in { prueft = "Wird gerade geprüft", aus = "Gerade nicht verfügbar" } do
		q.laden.stand.vip = { s = z }
		Gui.menu(true, "laden")
		Gui.profilNeu(q)
		pruefe("Karte im Zustand „" .. z .. "“: Satz da, kein Kaufknopf", hat(texte(karte("vip")), satz) and pg:FindFirstChild("LadenKaufen_vip", true) == nil)
	end
	Spielstand.senden(ich)
	pause()
	-- Alle Teile des Satzes einzeln gekauft: Die Karte bietet ihn nicht mehr an
	for _, nr in { 905, 907, 908 } do X.fertig(ich, "ja", nil, nr) end
	M.lauf(3)
	Gui.menu(true, "laden")
	M.lauf(0.6)
	pruefe("Alle vier Teile einzeln gekauft: Der Satz zeigt „Gehört dir“, keinen Knopf und keinen Vergleich", hat(texte(karte("gear")), "Gehört dir") and pg:FindFirstChild("LadenKaufen_gear", true) == nil and not hat(texte(karte("gear")), "Robux"), texte(karte("gear")))
	for _, nr in { 905, 907, 908 } do
		eigenes(ich.UserId)[nr] = nil
		Kauf.pruefen(ich, nil, Verkauf.vonNummer("pass", nr))
	end
	M.lauf(3)
	-- Preis
	X.preisAusfall = true
	for _, a in Verkauf.ARTIKEL do Fenster.vergessen(a.id) end
	Gui.menu(true, "laden")
	M.lauf(0.6)
	k = pg:FindFirstChild("LadenKaufen_vip", true)
	pruefe("Preis nicht abrufbar: neutraler Knopf „Preis ansehen“, keine Zahl, kein Vergleich", k.Text == "Preis ansehen" and not hat(texte(karte("gear")), "Robux"), k.Text)
	X.preisAusfall = false
	X.pass[903].IsForSale = false
	M.lauf(7)
	k = pg:FindFirstChild("LadenKaufen_vip", true)
	pruefe("Preis kommt nach", k ~= nil and k.Text == "Kaufen · 102 Robux", k and k.Text)
	pruefe("Bei Roblox nicht im Verkauf: kein Knopf, ruhiger Satz", pg:FindFirstChild("LadenKaufen_night", true).Visible == false and hat(texte(karte("night")), "Gerade nicht im Verkauf"))
	X.pass[903].IsForSale = true
	-- nicht mehr angeboten
	Verkauf.artikel("confetti").angebot, Verkauf.artikel("lamp").angebot = false, false
	Gui.menu(true, "laden")
	M.lauf(0.2)
	pruefe("Nicht mehr angeboten: Karte weg; wer es hat, sieht seine noch", karte("confetti") == nil and karte("lamp") ~= nil)
	Verkauf.artikel("confetti").angebot, Verkauf.artikel("lamp").angebot = true, true
	-- Handy
	local kam = M.workspace.CurrentCamera
	local altB = kam.ViewportSize
	kam.ViewportSize = M.Vector2.new(568, 320)
	Gui.menu(true, "laden")
	M.lauf(0.6)
	k = pg:FindFirstChild("LadenKaufen_vip", true)
	pruefe("Handy: Knopf über die volle Breite, 44 hoch", k.Size.X.Scale == 1 and k.Size.Y.Offset >= 44)
	-- Mit „Laden“ stehen sechs Hauptpunkte in der Leiste. Die Abstimmung mit ihren sieben Kacheln (25.12.) muss daneben auch auf dem kleinsten Handy ganz zu sehen sein
	do
		local s0 = table.clone(Gui.stand)
		s0.phase, s0.wartet, s0.rest = "pause", false, 15
		Gui.standNeu(s0)
		Gui.menu(true, "abstimmung")
		M.lauf(0.6)
		local feld = pg:FindFirstChild("Abstimmung", true)
		local fenster = feld and feld:FindFirstAncestorOfClass("ScrollingFrame")
		local n, raus = 0, 0
		for i = 1, 7 do
			local b = feld and feld:FindFirstChild("Wahl" .. i)
			if not b then continue end
			n += 1
			local p, g, q, w = b.AbsolutePosition, b.AbsoluteSize, fenster.AbsolutePosition, fenster.AbsoluteSize
			if p.X < q.X - 0.5 or p.Y < q.Y - 0.5 or p.X + g.X > q.X + w.X + 0.5 or p.Y + g.Y > q.Y + w.Y + 0.5 or math.min(g.X, g.Y) < 44 then raus += 1 end
		end
		local leiste, knoepfe, eng, bis = reiter.Parent, 0, 999, 0
		for _, b in leiste:GetChildren() do
			if not b:IsA("TextButton") or not b.Visible then continue end
			knoepfe += 1
			eng = math.min(eng, b.AbsoluteSize.X, b.AbsoluteSize.Y)
			bis = math.max(bis, b.AbsolutePosition.Y + b.AbsoluteSize.Y)
		end
		pruefe("Handy 568 × 320 mit Laden: sechs Hauptpunkte passen in die Leiste, die sieben Kacheln der Abstimmung sind ganz zu sehen", n == 7 and raus == 0 and knoepfe == 6 and eng >= 36 and bis <= leiste.AbsolutePosition.Y + leiste.AbsoluteSize.Y + 0.5,
			n .. " Kacheln, " .. raus .. " draußen; " .. knoepfe .. " Knöpfe, schmalster " .. math.floor(eng) .. " px, Leiste bis " .. math.floor(bis) .. " von " .. math.floor(leiste.AbsolutePosition.Y + leiste.AbsoluteSize.Y))
	end
	kam.ViewportSize = altB
	-- Fenster-Anfrage unterwegs, Menü zu
	Gui.menu(true, "laden")
	M.lauf(5)
	X.dauer = 1
	local vor = #X.fenster
	pg:FindFirstChild("LadenKaufen_vip", true).Activated:Fire()
	M.lauf(0.1)
	Gui.menu(false)
	M.lauf(3)
	X.dauer = 0.2
	pruefe("Menü geschlossen, bevor die Antwort da ist: kein Fenster mitten im Spiel", #X.fenster == vor and Gui.kaufOffen == false)
	-- Match (der Server der Nachbildung spielt weiter: erst sicher in die Pause, damit der Wechsel wirklich hier geschieht)
	local s2 = table.clone(Gui.stand)
	s2.phase = "pause"
	Gui.standNeu(s2)
	s2 = table.clone(s2)
	Gui.menu(true, "laden")
	s2.phase, s2.untaetig = "spiel", nil
	Gui.standNeu(s2)
	pruefe("Match beginnt: Menü zu, Reiter weg, Laden von Roblox ausgeblendet", Gui.menuOffen == false and reiter.Visible == false and M.coreGui.ExperienceShop == false)
	Gui.menu(true, "laden")
	pruefe("Im Kampf und ausgeschieden: Der Laden lässt sich nicht öffnen", Gui.reiter == "spielen" and karte("fresh") == nil)
	Gui.menu(false)
	s2 = table.clone(s2)
	s2.phase = "pause"
	Gui.standNeu(s2)
	pruefe("Danach ist der Reiter wieder da", reiter.Visible == true and M.coreGui.ExperienceShop == true)
	-- Einstellung fehlt
	local echt = M.meta.METH.SetCoreGuiEnabled
	M.meta.METH.SetCoreGuiEnabled = function() error("gibt es nicht") end
	s2 = table.clone(s2)
	s2.phase = "spiel"
	local ok3 = pcall(Gui.standNeu, s2)
	M.meta.METH.SetCoreGuiEnabled = echt
	pruefe("Fehlt die Einstellung für den Laden von Roblox, läuft alles weiter", ok3)
	Gui.menu(false)
	fehlerZeigen("Laden-Seite")
end

-- ---------- 12) Niemand bezahlt etwas, das er schon hat ----------
if teil(12) then
	inLobby(true)
	-- Satz, dann Einzelteil
	eigenes(7000)[904] = "ja"
	local s = kommt("SatzDa", 7000, 5)
	for _, id in { "lamp", "warn", "amber", "lightsout" } do
		schickt(s, "kaufWunsch", id)
		M.lauf(0.6)
	end
	local st = profile[s].laden.stand
	pruefe("Er hat den Satz: kein Kauffenster für eines der vier Einzelteile, die Karten sagen „gehört dir“", fensterAn[s] == nil and gesagt(s, "gehört dir schon") == 4 and st.lamp.s == "gehoert" and st.warn.s == "gehoert" and st.amber.s == "gehoert" and st.lightsout.s == "gehoert", kaufwort(s))
	schickt(s, "kaufWunsch", "night")
	M.lauf(0.6)
	pruefe("… der Skin, der nicht im Satz steckt, lässt sich weiter kaufen", #(fensterAn[s] or {}) == 1 and fensterAn[s][1] == "night" and st.night.s == "kaufen")
	-- Rückgabe des Satzes: Die Einzelteile gibt es wieder zu kaufen
	eigenes(7000)[904] = nil
	Kauf.pruefen(s, nil, "gear")
	M.lauf(1)
	schickt(s, "kaufWunsch", "lamp")
	M.lauf(0.6)
	pruefe("… nach der Rückgabe des Satzes gibt es sie wieder zu kaufen", profile[s].laden.stand.lamp.s == "kaufen" and #fensterAn[s] == 2 and fensterAn[s][2] == "lamp")
	geht(s)
	-- alle vier Einzelteile, dann Satz
	for _, nr in { 905, 906, 907, 908 } do eigenes(7001)[nr] = "ja" end
	s = kommt("TeileDa", 7001, 5)
	schickt(s, "kaufWunsch", "gear")
	M.lauf(1)
	pruefe("Er hat alle vier Teile einzeln: kein Kauffenster für den Satz", fensterAn[s] == nil and gesagt(s, "gehört dir schon") == 1 and profile[s].laden.stand.gear.s == "gehoert", kaufwort(s))
	eigenes(7001)[905] = nil
	Kauf.pruefen(s, nil, "amber")
	M.lauf(2.2)
	schickt(s, "kaufWunsch", "gear")
	M.lauf(1)
	pruefe("… fehlt eines davon, geht es", fensterAn[s] ~= nil and #fensterAn[s] == 1 and profile[s].laden.stand.gear.s == "kaufen")
	geht(s)
	-- Satz eben bezahlt, Roblox zeigt ihn noch nicht
	s = kommt("Unterwegs", 7002)
	X.fertig(s, "ja", 8, 904)
	M.lauf(0.5)
	schickt(s, "kaufWunsch", "lamp")
	M.lauf(1)
	pruefe("Satz eben bezahlt, Roblox zeigt ihn noch nicht: kein Fenster für ein Einzelteil, „wird geprüft“", fensterAn[s] == nil and profile[s].laden.stand.lamp.s == "prueft" and profile[s].laden.stand.vip.s == "kaufen", profile[s].laden.stand.lamp.s)
	M.lauf(14)
	pruefe("… danach gehört es ihm", profile[s].laden.stand.lamp.s == "gehoert")
	geht(s)
	-- Während des Besuchs auf der Webseite gekauft: Vor dem Fenster wird auch der verwandte Pass neu gefragt
	s = kommt("Webseite", 7003, 5)
	eigenes(7003)[904] = "ja"
	M.lauf(61)
	schickt(s, "kaufWunsch", "lamp")
	M.lauf(1.5)
	pruefe("Satz inzwischen auf der Webseite gekauft: Der Tipp auf ein Einzelteil merkt es und öffnet nichts", fensterAn[s] == nil and gesagt(s, "gehört dir schon") == 1, kaufwort(s))
	geht(s)
	-- Nummer des Satzes falsch: Die Einzelteile gehen trotzdem
	X.ausfallNr[904] = true
	s = kommt("SatzFalsch", 7004, 12)
	schickt(s, "kaufWunsch", "lamp")
	M.lauf(1.5)
	pruefe("Falsche Nummer beim Satz: hält die Einzelteile nicht auf", fensterAn[s] ~= nil and fensterAn[s][1] == "lamp", kaufwort(s))
	X.ausfallNr[904] = nil
	geht(s)
	fehlerZeigen("Doppelt bezahlen")
end

-- ---------- 13) Belege: immer ein Empfänger, später Spielstand, Bescheid ----------
if teil(13) then
	-- Empfänger auch bei Nummer 0 oder doppelter Nummer
	local art, kasse = Verkauf.artikel("feuerwerk"), { von = Spielstand.von, gespeichert = Spielstand.gespeichert, speichern = function(x: any): boolean return Spielstand.speichern(x) end, geliefert = function(x: any)
		meldungen[x] = meldungen[x] or {}
		table.insert(meldungen[x], "Danke! Gekauft (Prüfung)")
		Spielstand.senden(x)
	end }
	local s = kommt("Ohne", 7100)
	for name, nr in { ["Nummer 0"] = 0, ["Nummer doppelt vergeben"] = 902 } do
		X.handler = nil
		art.nummer = nr
		Verkauf.pruefen()
		Beleg.start(kasse)
		local b = X.bezahlt(s, FW, 5)
		M.lauf(1)
		pruefe(name .. ": Der Empfänger ist trotzdem da und bestätigt nichts – sonst hakte Roblox den Kauf von selbst ab", X.antworten[b.PurchaseId] == "nein" and X.belege[b.PurchaseId] ~= nil and vorrat(s) == 0, X.antworten[b.PurchaseId])
		art.nummer = FW
		Verkauf.pruefen()
		X.melden(b)
		M.lauf(1)
		pruefe("… stimmt die Nummer wieder, kommt die Ware an", X.antworten[b.PurchaseId] == "ja" and vorrat(s) >= 5)
		Spielstand.von(s).kv = nil
	end
	geht(s, 1)
	-- Absturz: Die Sperre des toten Servers steht noch, der Stand kommt erst nach rund 18 s
	s = kommt("Absturz2", 7101)
	geht(s, 1)
	M.lager.u7101.sitz = { id = "toter-server", t = M.os.time() }
	s = kommt("Absturz2", 7101, 0.1)
	local b = X.bezahlt(s, FW, 5)
	M.lauf(8)
	local frueh = X.antworten[b.PurchaseId]
	M.lauf(16)
	pruefe("Nach einem Absturz lädt der Stand 18 s, die Meldung wird vorher abgelehnt: Die Ware kommt trotzdem in diesem Besuch, ein Dank", frueh == "nein" and vorrat(s) == 5 and gelagert(7101) == 5 and gesagt(s, "Danke!") == 1, frueh .. " " .. vorrat(s) .. " " .. gesagt(s, "Danke!"))
	X.melden(b)
	M.lauf(1)
	pruefe("… meldet Roblox denselben Kauf wieder, wird nur bestätigt", X.antworten[b.PurchaseId] == "ja" and vorrat(s) == 5 and gesagt(s, "Danke!") == 1)
	geht(s, 1)
	-- wieder gegangen, bevor der Stand da war: nichts wird gebucht, nichts geht verloren
	M.lager.u7101.sitz = { id = "toter-server", t = M.os.time() }
	s = kommt("Absturz2", 7101, 0.1)
	local b2 = X.bezahlt(s, FW, 5)
	M.lauf(8)
	geht(s, 15)
	M.lager.u7101.sitz = nil
	local vorher = gelagert(7101)
	s = kommt("Absturz2", 7101)
	X.melden(b2)
	M.lauf(1)
	pruefe("… wieder gegangen, bevor der Stand da war: beim nächsten Besuch genau einmal", vorher == 5 and X.antworten[b2.PurchaseId] == "ja" and vorrat(s) == 10, vorher .. "/" .. vorrat(s))
	geht(s, 1)
	-- Laden schlägt ganz fehl, der Stand wird später nachgeholt
	M.ladenFehler = true
	s = kommt("Nachgeholt", 7102, 8)
	local b3 = X.bezahlt(s, FW, 5)
	M.lauf(8)
	local nein = X.antworten[b3.PurchaseId]
	M.ladenFehler = false
	for _ = 1, 40 do
		if Spielstand.gespeichert(s) then break end
		M.lauf(5)
	end
	M.lauf(3)
	pruefe("Spielstand erst spät nachgeladen: Der Kauf von vorher kommt dann an", nein == "nein" and vorrat(s) == 5 and gelagert(7102) == 5 and gesagt(s, "Danke!") == 1, nein .. " " .. vorrat(s))
	geht(s, 1)
	-- Das Speichern dauert länger als die Antwortfrist
	s = kommt("Langsam", 7103)
	M.lagerWarten = { u7103 = 11 }
	local b4 = X.bezahlt(s, FW, 5)
	M.lauf(10)
	local spaet = X.antworten[b4.PurchaseId]
	profile[s] = nil
	M.lauf(6)
	M.lagerWarten = nil
	pruefe("Speichern dauert 11 s: erst „noch nicht“, dann trotzdem Bescheid und neues Profil, ein einziges „Danke“", spaet == "nein" and gesagt(s, "Danke!") == 1 and profile[s] ~= nil and profile[s].laden.vorrat.feuerwerk == 5, spaet .. " " .. gesagt(s, "Danke!"))
	X.melden(b4)
	M.lauf(1)
	pruefe("… die zweite Meldung dankt nicht noch einmal", X.antworten[b4.PurchaseId] == "ja" and gesagt(s, "Danke!") == 1 and vorrat(s) == 5)
	-- Speichern gescheitert, ein späteres Zwischenspeichern nimmt den Kauf mit
	M.lauf(12) -- das Zwischenspeichern alle 120 s kann noch mit den 11 s von eben unterwegs sein: Es nähme den Kauf sonst schon mit
	M.ladenFehler = true
	local b5 = X.bezahlt(s, FW, 5)
	M.lauf(12)
	M.ladenFehler = false
	local vor5 = gesagt(s, "Danke!")
	Spielstand.speichern(s)
	M.lauf(1)
	pruefe("Erst das Zwischenspeichern klappt: Auch dann kommt der Bescheid", X.antworten[b5.PurchaseId] == "nein" and vor5 == 1 and gesagt(s, "Danke!") == 2 and profile[s].laden.vorrat.feuerwerk == 10, gesagt(s, "Danke!"))
	geht(s, 1)
	fehlerZeigen("Belege")
end

-- ---------- 14) Gefälschtes Signal „gekauft“ ----------
if teil(14) then
	local MPS = game:GetService("MarketplaceService")
	local s = kommt("Flut", 7200, 5)
	local f = X.fragenVon[7200]
	M.lauf(30, function() MPS.PromptGamePassPurchaseFinished:Fire(s, 901, true) end)
	local gefragt = X.fragenVon[7200] - f
	pruefe("Gefälschtes Signal in jedem Bild, 30 s lang: höchstens 25 Fragen an Roblox, nichts verschenkt", gefragt <= 25 and not Kauf.hat(s, "skin_fresh"), gefragt)
	-- Rückgabe lässt sich mit einer Flut nicht aufhalten
	X.fertig(s, "ja", nil, 902)
	M.lauf(35)
	X.fertig(s, "ja", nil, 902)
	M.lauf(3)
	local da = Kauf.hat(s, "aura_vip")
	eigenes(7200)[902] = nil
	Kauf.RUNDGANG, Kauf.RUECKGABE = 5, 10
	M.lauf(70)
	M.lauf(30, function() for _, nr in { 901, 903, 904, 905, 906 } do MPS.PromptGamePassPurchaseFinished:Fire(s, nr, true) end end)
	pruefe("Rückgabe von VIP trotz Flut für andere Pässe: nach spätestens 100 s weg", da and not Kauf.hat(s, "aura_vip"))
	Kauf.RUNDGANG, Kauf.RUECKGABE = 60, 600
	-- Ein echter Kauf mitten in der Flut geht nicht verloren
	M.lauf(65)
	eigenes(7200)[903] = "ja"
	M.lauf(20, function() MPS.PromptGamePassPurchaseFinished:Fire(s, 903, true) end)
	pruefe("Echter Kauf mitten in der Flut: Er bekommt seinen Skin, höchstens zwei Mal „Danke“ je Minute und Pass", Kauf.hat(s, "skin_night") and gesagt(s, "Nachtschicht") <= 12)
	geht(s)
	fehlerZeigen("Falsches Signal")
end

print(if ok then "Alle " .. n .. " Laden-Prüfungen bestanden" else "FEHLER in den Laden-Prüfungen")
if not ok then error("Laden-Prüfungen fehlgeschlagen") end
