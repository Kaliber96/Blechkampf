-- ===== Spielstand, Einstieg, Bestenliste (wird von tests/spielstand.sh hinter den Anfang von spiel.test.luau gehängt) =====
local F, R, D = geladen["shared/Fortschritt"], geladen["shared/Regeln"], geladen["shared/Daten"]
local Gui, Einstieg, Bestenliste = geladen["client/Gui"], geladen["client/Einstieg"], geladen["server/Bestenliste"]
local Sprache = geladen["shared/Sprache"]
local Sp = game:GetService("Players")
local TAG = 86400
local function kommt(name: string, id: number, warte: number?): any
	local s = M.spieler(name, id)
	Sp.PlayerAdded:Fire(s)
	M.lauf(warte or 0.06)
	return s
end
local function geht(s: any, warte: number?)
	Sp.PlayerRemoving:Fire(s)
	s.Parent = nil
	M.lauf(warte or 0.06)
end
local function tu(sp: any, ...) Spielstand.aktion(sp, ...) end
local function altStand(): any
	return { v = 1, coins = 5000, gems = 4, xp = 1000, wf = { blaster = true, glock = true }, auf = {}, wp = { 1, 0, 0, 0, 0, 0, 0 }, weste = {}, helm = {}, skins = { ["0"] = true, ["3"] = true }, skin = 3,
		st = { kills = 40, wins = 2, matches = 5, hs = 1, dmg = 900, zmK = 0, zmBest = 0, bestS = 3, tode = 4 }, ach = { k1 = true, w1 = true }, dly = -1 }
end
local MATCH = { modus = "dm", k = 6, d = 700, hs = 1, bs = 2, t = 240, tode = 3, sieg = false, online = false, r = 0 }

-- A) Laden misslingt: spielen geht, der echte Stand bleibt unberührt, später wird nachgeladen und das Gespielte nachgetragen
do
	local nachAlt = Spielstand.NACHLADEN
	Spielstand.NACHLADEN = { 1 }
	-- Eine Störung, in deren Text zufällig „API Services“ steht: im echten Spiel trotzdem nachladen, nur in Studio nicht
	do
		local versuche = {}
		for i, studio in { false, true } do
			M.studio, M.ladenFehler, M.ladenText = studio, true, "502: API Services error (studio)"
			local vor = M.gesendet.Meldung or 0
			local s = kommt("Text" .. i, 1190 + i, 5)
			versuche[i] = (M.gesendet.Meldung or 0) > vor
			M.studio, M.ladenFehler, M.ladenText = false, false, nil
			geht(s)
		end
		pruefe("Speicher-Störung mit „API Services“ im Text: im echten Spiel wird nachgeladen, nur in Studio nicht", versuche[1] == true and versuche[2] == false, tostring(versuche[1]) .. " / " .. tostring(versuche[2]))
	end
	M.lager["u1101"] = altStand()
	M.ladenFehler = true
	local meldVor = M.gesendet.Meldung or 0
	local a = kommt("Pech1", 1101, 5)
	local pa = Spielstand.von(a)
	local ersatz = pa ~= nil and pa.coins == 500 and not Spielstand.gespeichert(a) and (M.gesendet.Meldung or 0) > meldVor
	Spielstand.abrechnen(a, table.clone(MATCH))
	Spielstand.speichern(a)
	M.ladenFehler = false
	Spielstand.speichern(a) -- Dienst wieder da, aber der Stand hier ist nur der Ersatz: darf nicht geschrieben werden
	local unberuehrt = M.lager["u1101"].coins == 5000 and M.lager["u1101"].st.kills == 40
	M.lauf(1.3)
	local neu = Spielstand.von(a)
	local da = neu ~= nil and neu.coins >= 5000 and neu.skins["3"] == true and neu.st.kills == 46 and neu.st.matches == 6 and neu.xp > 1000 and Spielstand.gespeichert(a)
	geht(a)
	pruefe("Laden misslingt: Der Spieler spielt mit Ersatz-Stand und bekommt Bescheid, der echte Stand wird nicht überschrieben, später nachgeladen, das Match nachgetragen und gespeichert",
		ersatz and unberuehrt and da and M.lager["u1101"].st.kills == 46 and M.lager["u1101"].sitz == nil, tostring(ersatz) .. " / " .. tostring(unberuehrt) .. " / " .. tostring(da) .. " / " .. M.lager["u1101"].st.kills .. " Abschüsse")
	-- geht der Spieler, bevor nachgeladen wurde, holt der Abschied den Stand noch und trägt ein
	Spielstand.NACHLADEN = { 60 }
	M.lager["u1102"] = altStand()
	M.ladenFehler = true
	local b = kommt("Pech2", 1102, 5)
	Spielstand.abrechnen(b, table.clone(MATCH))
	M.ladenFehler = false
	geht(b)
	local bleibt = M.lager["u1102"]
	pruefe("Laden misslingt und der Spieler geht vor dem nächsten Versuch: Das Gespielte kommt trotzdem auf den echten Stand", bleibt.st.kills == 46 and bleibt.coins >= 5000 and bleibt.sitz == nil, bleibt.st.kills .. " Abschüsse, " .. bleibt.coins .. " Coins")
	-- bleibt der Dienst weg, wird auch beim Gehen nichts geschrieben
	M.lager["u1103"] = altStand()
	M.ladenFehler = true
	local c = kommt("Pech3", 1103, 5)
	Spielstand.abrechnen(c, table.clone(MATCH))
	geht(c, 20)
	M.ladenFehler = false
	pruefe("Bleibt der Speicher weg, bleibt der echte Stand, wie er war", M.lager["u1103"].st.kills == 40 and M.lager["u1103"].coins == 5000 and M.lager["u1103"].sn == nil)
	Spielstand.NACHLADEN = nachAlt
	-- sofort auf denselben Server zurück, während das letzte Speichern noch läuft
	M.lager["u1104"] = altStand()
	local d = kommt("Schnell", 1104)
	Spielstand.von(d).coins = 7777
	M.lagerWarten = { u1104 = 1 }
	Sp.PlayerRemoving:Fire(d)
	d.Parent = nil
	M.lagerWarten = nil -- nur das Speichern ist langsam, das Laden danach antwortet sofort
	local d2 = kommt("Schnell", 1104, 4)
	local pd = Spielstand.von(d2)
	pruefe("Sofort zurück auf denselben Server: Das Laden wartet auf das letzte Speichern, nichts geht verloren", pd ~= nil and pd.coins == 7777, pd and pd.coins)
	geht(d2)
	fehlerZeigen("Laden und Speichern")
end

-- B) Alter Stand (vor R-1.2): nichts geht verloren, Geschafftes gilt ohne Belohnungs-Flut als erledigt, Fehlendes bleibt Ziel
do
	M.lager["u1110"] = altStand()
	local a = kommt("Alt", 1110)
	local p = Spielstand.von(a)
	pruefe("Alter Spielstand: Coins, XP, Waffen, Skins bleiben; erledigte Schritte zählen ohne Belohnung, offen bleiben nur Geschenk und Kiste",
		p.coins == 5000 and p.xp == 1000 and p.wf.glock and p.skins["3"] and p.ew.match and p.ew.waffe and p.ew.level and p.ew.aussehen and not p.ew.geschenk and not p.ew.kiste and p.es == -1 and p.st.kisten == 0,
		p.coins .. " Coins")
	tu(a, "geschenk")
	pruefe("Alter Spielstand: ein noch offener Schritt wird normal belohnt", p.ew.geschenk == true and p.coins == 5000 + F.SERIE_COINS[1] + 100, p.coins)
	geht(a)
	M.lager["u1111"] = altStand()
	local L = M.lager["u1111"]
	L.ew, L.ka, L.wk, L.es = "x", { d = 0 / 0, nr = 99, n = "x" }, { w = "x", k = -5 }, 0 / 0
	local b = kommt("Kaputt", 1111)
	local q = Spielstand.von(b)
	Spielstand.abrechnen(b, table.clone(MATCH))
	pruefe("Kaputte neue Felder werden repariert", type(q.ew) == "table" and q.ka.nr >= 1 and q.ka.nr <= #F.KURZ and q.wk.k == 6 and q.es == q.es and q.coins >= 5000, q.ka.nr .. " / " .. q.wk.k)
	geht(b)
	-- Können gegen Bots: bleibt nach dem Wiederkommen
	M.lager["u1113"] = altStand()
	local d = kommt("Koenner", 1113)
	local anfang = Kampf.koennen(d)
	Kampf.koennenSetzen(d, 0.23)
	geht(d)
	d = kommt("Koenner", 1113)
	local wieder = Kampf.koennen(d)
	geht(d)
	M.lager["u1113"].kn = 0 / 0
	d = kommt("Koenner", 1113)
	pruefe("Können gegen Bots: bleibt gespeichert, ein kaputter Wert gilt als unbekannt", wieder == 0.23 and Kampf.koennen(d) == anfang and anfang ~= 0.23, anfang .. " → " .. wieder .. " → " .. Kampf.koennen(d))
	geht(d)
	-- Können: Der Stand gilt immer zuerst – auch wenn er erst nachgeladen wird, nachdem hier schon ein anderer Wert entstanden ist
	do
		local nachAlt = Spielstand.NACHLADEN
		Spielstand.NACHLADEN = { 1 }
		local L = altStand()
		L.xp, L.kn = 60000, 1.4
		M.lager["u1114"] = L
		M.ladenFehler = true
		local e = kommt("Spaetlader", 1114, 5)
		local ersatz = not Spielstand.gespeichert(e)
		Kampf.koennenSetzen(e, 0.2) -- auf dem Ersatz-Stand ein paar Mal verloren
		local vorher = Kampf.koennen(e)
		M.ladenFehler = false
		M.lauf(1.3)
		local q = Spielstand.von(e)
		local nachher = Kampf.koennen(e)
		q.kn = 0.9
		local direkt = Kampf.koennen(e)
		pruefe("Können gegen Bots: der nachgeladene Spielstand gilt vor dem Wert, der bis dahin entstanden ist", ersatz and vorher == 0.2 and Spielstand.gespeichert(e) and nachher == 1.4 and direkt == 0.9,
			tostring(ersatz) .. ", " .. vorher .. " → " .. nachher .. " → " .. direkt)
		geht(e)
		Spielstand.NACHLADEN = nachAlt
	end
	-- Lautstärke und Grafik: bleiben nach dem Wiederkommen, Unsinn wird nicht gemerkt, ein kaputter Wert wird zum Startwert
	M.lager["u1112"] = altStand()
	local c = kommt("Leise", 1112)
	local e0 = Spielstand.von(c).ein
	local start = e0.mu == 2 and e0.ef == 4 and e0.gr == 0
	tu(c, "einstellung", "mu", 0)
	tu(c, "einstellung", "ef", 1)
	tu(c, "einstellung", "gr", 3)
	for _, x in { { "mu", 9 }, { "mu", -1 }, { "mu", 0 / 0 }, { "ef", "x" }, { "nix", 1 }, { {}, 1 } } do tu(c, "einstellung", x[1], x[2]) end
	geht(c)
	c = kommt("Leise", 1112)
	local e1 = Spielstand.von(c).ein
	local da = e1.mu == 0 and e1.ef == 1 and e1.gr == 3 and e1.nix == nil
	geht(c)
	M.lager["u1112"].ein = { mu = 0 / 0, ef = 77, gr = "x" }
	c = kommt("Leise", 1112)
	local e2 = Spielstand.von(c).ein
	pruefe("Einstellungen: Lautstärke und Grafik bleiben gespeichert, Unsinn nie", start and da and e2.mu == 2 and e2.ef == 4 and e2.gr == 0, e1.mu .. "/" .. e1.ef .. "/" .. e1.gr .. " → " .. tostring(e2.mu) .. "/" .. tostring(e2.ef) .. "/" .. tostring(e2.gr))
	geht(c)
	fehlerZeigen("Alte Stände")
end

-- C) Neuer Spieler, schwache Leistung: nach dem 1. Match ein Aufstieg, nach drei Matches die erste Waffe – mit echten Aktionen
do
	local a = kommt("Neuling", 1120)
	local p = Spielstand.von(a)
	local anfang = p.coins
	Spielstand.ereignis(a, "stimme")
	Spielstand.ereignis(a, "stimme")
	local einmal = p.coins == anfang + 50
	Spielstand.ereignis(a, "abschuss")
	local sofort = p.coins == anfang + 150 and p.st.kills == 0
	Spielstand.ereignis(a, "gibtsnicht")
	local e1 = Spielstand.abrechnen(a, { modus = "dm", k = 1, d = 150, hs = 0, bs = 1, t = 180, tode = 6, sieg = false, online = false, r = 0 })
	local auf = e1.levelNach >= 2
	tu(a, "geschenk")
	tu(a, "kiste", "b")
	tu(a, "skin", 1)
	Spielstand.abrechnen(a, { modus = "dm", k = 3, d = 450, hs = 0, bs = 1, t = 280, tode = 6, sieg = false, online = false, r = 0 })
	Spielstand.abrechnen(a, { modus = "dm", k = 5, d = 700, hs = 1, bs = 2, t = 300, tode = 6, sieg = false, online = false, r = 0 })
	local coins, level = p.coins, Spielstand.level(a)
	tu(a, "waffeKaufen", 2)
	local alle = true
	for _, s in F.SCHRITTE do
		if not p.ew[s.id] then alle = false end
	end
	pruefe("Neuling: Schritte zählen sofort und genau einmal, Level 2 schon nach einem schwachen ersten Match", einmal and sofort and auf, e1.xp .. " XP → Level " .. e1.levelNach)
	pruefe("Neuling: nach drei schwachen Matches reicht es für die erste Waffe, dann sind alle Schritte geschafft", coins >= 2500 and level >= 3 and p.wf.glock == true and alle, coins .. " Coins, Level " .. level)
	pruefe("Merkmale am Spieler: Level, Rang, Prestige und leaderstats", a:GetAttribute("Level") == (R.level(p.xp)) and a:GetAttribute("Prestige") == 0 and a:GetAttribute("Rang") == R.rang(level).n
		and a.leaderstats.Level.Value == (R.level(p.xp)) and a.leaderstats["Abschüsse"].Value == p.st.kills and p.st.kills == 9, tostring(a:GetAttribute("Rang")) .. ", " .. p.st.kills .. " Abschüsse")
	-- Kurz-Aufgaben: ab jetzt läuft eine; geschafft zahlt sie einmal, höchstens sechs am Tag
	local nr, n0 = p.ka.nr, p.ka.n
	local q = F.KURZ[nr]
	local cV = p.coins
	local e2 = Spielstand.abrechnen(a, { modus = "dm", k = 20, d = 2500, hs = 5, bs = 2, t = 300, tode = 6, sieg = false, online = false, r = 0 })
	local mehr = p.ka.n == n0 + 1 or q.k == "matches"
	-- genau nachgerechnet: Erfolge und Wochenaufgaben gelten als erledigt, dann bringt die Kurz-Aufgabe genau ihre Coins
	for _, x in D.ERFOLGE or {} do p.ach[x.id] = true end
	for _, id in p.bpw and p.bpw.ids or {} do p.bpw.done[tostring(id)] = true; p.bpw.done[id] = true end
	p.ka.nr, p.ka.n, p.ka.b = 1, 5, p.st[({ kills = "kills" })[F.KURZ[1].k] or F.KURZ[1].k] or 0
	local c0 = p.coins
	local e3 = Spielstand.abrechnen(a, { modus = "dm", k = 20, d = 2500, hs = 5, bs = 2, t = 300, tode = 6, sieg = false, online = false, r = 0 })
	local genau = e3 ~= nil and p.coins - c0 - e3.coins == F.KURZ[1].c
	local genauText = e3 and (p.coins - c0 - e3.coins) .. " statt " .. F.KURZ[1].c or "keine Abrechnung"
	for _ = 1, 20 do Spielstand.abrechnen(a, { modus = "dm", k = 20, d = 2500, hs = 5, bs = 2, t = 300, tode = 6, sieg = false, online = false, r = 0 }) end
	local deckel = p.ka.n == F.KURZ_MAX
	M.zeitPlus = TAG
	Spielstand.senden(a)
	local morgen = p.ka.n == 0
	M.zeitPlus = 0
	pruefe("Kurz-Aufgaben: laufen ab dem 4. Match, zahlen beim Schaffen, höchstens sechs am Tag, am nächsten Tag neu", mehr and deckel and morgen and genau, q.n .. ", " .. p.ka.n .. ", " .. genauText)
	-- erster Sieg des Tages
	local sieg = { modus = "dm", k = 10, d = 1200, hs = 1, bs = 2, t = 300, tode = 2, sieg = true, online = false, r = 0 }
	Spielstand.senden(a)
	local xp0 = F.belohnung(sieg).xp
	local s1, s2 = Spielstand.abrechnen(a, table.clone(sieg)), Spielstand.abrechnen(a, table.clone(sieg))
	M.zeitPlus = TAG
	local s3 = Spielstand.abrechnen(a, table.clone(sieg))
	M.zeitPlus = 0
	pruefe("Erster Sieg des Tages: +50 % XP genau einmal am Tag", s1.xp == xp0 + math.floor(xp0 * 0.5 + 0.5) and s2.xp == xp0 and s3.xp == s1.xp, s1.xp .. " / " .. s2.xp .. " / " .. s3.xp)
	geht(a)
	fehlerZeigen("Neuling")
end

-- D) Anzeige: Karte im Menü, Ziel in der Lobby, Einblendung – deutsch und englisch
do
	local p = Spielstand.von(ich)
	p.ew = {}
	p.gt.d, p.gt.s = -1, 0
	Spielstand.senden(ich)
	local pg = Gui.kistenFilm.Parent
	local function finde(wurzel: any, name: string): any
		for _, x in wurzel:GetDescendants() do
			if x.Name == name and not rawget(x, "_weg") then return x end
		end
		return nil
	end
	local function texte(z: any): string
		local t = {}
		if z then
			for _, x in z:GetDescendants() do
				if x.ClassName == "TextLabel" or x.ClassName == "TextButton" then table.insert(t, x.Text) end
			end
		end
		return table.concat(t, " | ")
	end
	Gui.menu(true, "spielen")
	local karte = finde(pg, "EinstiegKarte")
	local de = texte(karte)
	local gut = karte ~= nil and string.find(de, "Nächstes Ziel: Wähle dein erstes Match", 1, true) ~= nil and string.find(de, "Tag 1 von 7", 1, true) ~= nil and string.find(de, "Abholen", 1, true) ~= nil
	Gui.sprache("en", false)
	Gui.menu(true, "spielen")
	local en = texte(finde(pg, "EinstiegKarte"))
	local enGut = string.find(en, "Next goal: Choose your first match", 1, true) ~= nil and string.find(en, "Daily streak – day 1 of 7", 1, true) ~= nil and string.find(en, "[\195]") == nil
	Gui.sprache("de", false)
	Gui.menu(true, "spielen")
	local knopf = finde(pg, "SerieHolen")
	local cV, bV, n0 = p.coins, p.boxes.b, #Einstieg.gezeigt
	if knopf then
		knopf.Activated:Fire()
		knopf.Activated:Fire()
	end
	M.lauf(0.1)
	local geholt = p.coins == cV + F.SERIE_COINS[1] + 100 and p.boxes.b == bV + 1 and Gui.profil.serie.geholt == true
	local ruf = finde(ich.PlayerGui, "SchrittGeschafft")
	local gezeigt = #Einstieg.gezeigt == n0 + 1 and ruf ~= nil and ruf.Visible == true and string.find(Einstieg.gezeigt[#Einstieg.gezeigt], "Hol dein Tagesgeschenk ab   +100 Coins", 1, true) ~= nil
	Gui.menu(false)
	M.lauf(4)
	local pille = finde(ich.PlayerGui, "NaechstesZiel")
	pruefe("Karte „Serie & erste Schritte“ auf der Startseite: nächstes Ziel, Serie, Abholen-Knopf; auf Englisch ohne deutschen Text", gut and enGut, de .. "  //  " .. en)
	pruefe("„Abholen“ auf der Karte zahlt einmal; Einblendung „Schritt geschafft … +100 Coins“ erscheint und geht wieder", geholt and gezeigt and ruf.Visible == false, Einstieg.gezeigt[#Einstieg.gezeigt])
	pruefe("Lobby bei geschlossenem Menü: unten steht das nächste Ziel", pille ~= nil and pille.Visible == true and string.find(texte(pille), "Nächstes Ziel: ", 1, true) ~= nil, texte(pille))
	Gui.menu(true, "spielen")
	M.lauf(0.6)
	pruefe("Bei offenem Menü ist das Ziel unten weg", pille ~= nil and pille.Visible == false)
	fehlerZeigen("Anzeige")
end

-- E) Bestenliste
do
	local B = Bestenliste
	local w = F.wocheNr(R.tagNr(M.os.time()))
	local kills = M.sortiert["Blechduell_Best_kills_v1"] or {}
	M.sortiert["Blechduell_Best_kills_v1"] = kills
	for _, l in M.sortiert do table.clear(l) end -- frühere Prüfungen haben schon Werte hinterlassen
	for i = 1, 12 do kills[tostring(5000 + i)] = i * 100 end
	M.lager["u1130"] = altStand()
	M.lager["u1130"].st.kills = 1150
	local a = kommt("Bester", 1130)
	Spielstand.von(a).wk = { w = w, k = 33 }
	M.namenAnfragen = 0
	B.runde()
	local l = B.liste("kills")
	local woche = B.liste("woche")
	local namen1, anf1 = M.namenAnfragen, M.sortiertAnfragen
	B.runde()
	local anf2 = M.sortiertAnfragen - anf1
	pruefe("Bestenliste: die besten 10 der Reihe nach, der Spieler auf diesem Server frisch einsortiert und gespeichert", #l == 10 and l[1].id == 5012 and l[2].id == 1130 and l[2].wert == 1150 and l[3].id == 5011
		and kills["1130"] == 1150 and M.sortiert["Blechduell_Best_woche" .. w .. "_v1"]["1130"] == 33 and woche[1].id == 1130, #l .. " Einträge")
	pruefe("Bestenliste sparsam: Unverändertes wird nicht noch einmal geschrieben (2. Runde nur 3 Lese-Anfragen), jeder Name wird einmal geholt", anf2 == 3 and namen1 == 9 and M.namenAnfragen == namen1, anf2 .. " Anfragen, " .. namen1 .. " Namen")
	local halle = M.inst("Model", "Probe")
	B.bauen(halle, M.Vector3.new(4000, 0, 0))
	local alles, teile, lichter = "", 0, 0
	for _, x in halle:GetDescendants() do
		if x.ClassName == "TextLabel" then alles ..= x.Text .. "\n" end
		if x.ClassName == "Part" then teile += 1 end
		if x.ClassName == "PointLight" then lichter += 1 end
	end
	pruefe("Bestenliste: zwei Tafeln mit Namen und Werten", string.find(alles, "Fremd5012", 1, true) ~= nil and string.find(alles, "Bester", 1, true) ~= nil and string.find(alles, "1.200", 1, true) ~= nil and string.find(alles, "DIESE WOCHE", 1, true) ~= nil and teile == 10 and lichter == 0,
		teile .. " Teile, " .. lichter .. " Lichter")
	pruefe("Bestenliste: Level und Prestige überstehen den Weg durch eine einzige Zahl", B.levelText(B.levelWert(0, 0)) == "1" and B.levelText(B.levelWert(0, R.xpMax())) == "100" and B.levelText(B.levelWert(3, 0)) == "P3 · 1" and B.levelWert(1, 0) > B.levelWert(0, R.xpMax()))
	-- leere Liste: Hinweis statt schwarzer Fläche; stehen Namen da, ist er weg
	local hinweise, sichtbar = 0, 0
	for _, x in halle:GetDescendants() do
		if x.ClassName == "TextLabel" and string.find(x.Text, "Noch leer", 1, true) then
			hinweise += 1
			if x.Visible then sichtbar += 1 end
		end
	end
	local echt = B.liste
	B.liste = function() return {} end
	B.zeigen()
	local leer = 0
	for _, x in halle:GetDescendants() do
		if x.ClassName == "TextLabel" and x.Visible and string.find(x.Text, "Noch leer", 1, true) then leer += 1 end
	end
	B.liste = echt
	B.zeigen()
	pruefe("Bestenliste: leere Listen laden zum Mitspielen ein, gefüllte zeigen den Hinweis nicht", hinweise == 4 and sichtbar < 4 and leer == 4, hinweise .. " Hinweise, gefüllt sichtbar " .. sichtbar .. ", leer sichtbar " .. leer)
	-- letzte Werte beim Gehen, und wer nicht geladen ist, kommt nicht hinein
	Spielstand.von(a).st.kills = 1250
	geht(a)
	local nachAlt = Spielstand.NACHLADEN
	Spielstand.NACHLADEN = { 600 }
	M.ladenFehler = true
	local b = kommt("Ohne", 1131, 5)
	M.ladenFehler = false
	Spielstand.abrechnen(b, table.clone(MATCH))
	Spielstand.von(b).st.kills = 99999
	B.runde()
	local drin = false
	for _, z in B.liste("kills") do
		if z.id == 1131 then drin = true end
	end
	pruefe("Bestenliste: beim Gehen zählt der letzte Wert; wer seinen Stand nicht laden konnte, wird nicht eingetragen", kills["1130"] == 1250 and not drin and kills["1131"] == nil, kills["1130"])
	geht(b)
	Spielstand.NACHLADEN = nachAlt
	M.ladenFehler = true
	local wVor = #M.warnungen
	B.runde()
	M.ladenFehler = false
	pruefe("Bestenliste: fällt der Speicher aus, bleibt die alte Liste stehen", #B.liste("kills") == 10 and #M.warnungen > wVor)
	fehlerZeigen("Bestenliste")
end

-- F) Mitten im Match gehen: Das Erspielte kommt auf den Stand – ohne Sieg, genau einmal
do
	M.lager["u1140"] = altStand()
	M.lager["u1141"] = altStand()
	local a, b = kommt("Frueh", 1140), kommt("Frueh2", 1141)
	for _ = 1, 400 do
		if Kampf.von(a) and Kampf.von(b) and Kampf.laeuft then break end
		M.lauf(0.5)
	end
	local k, k2 = Kampf.von(a), Kampf.von(b)
	pruefe("Match läuft mit beiden Spielern", k ~= nil and k2 ~= nil)
	if k and k2 then
		for _, x in { k, k2 } do
			x.k, x.d, x.hs, x.bs = 7, 900, 1, 3
			x.start -= 200
		end
		geht(a)
		local L = M.lager["u1140"]
		pruefe("Mitten im Match gegangen: Abschüsse, XP und Coins sind gespeichert, kein Sieg, genau einmal, Eintrag frei",
			L.st.kills == 47 and L.st.matches == 6 and L.st.wins == 2 and L.xp > 1000 and L.coins > 5000 and L.sitz == nil and Kampf.von(a) == nil, L.st.kills .. " Abschüsse, " .. L.xp .. " XP, " .. L.coins .. " Coins")
		-- der Server schließt mitten im Match; danach meldet Roblox noch das Gehen
		M.lagerWarten = { u1141 = 0.5 } -- das Speichern läuft noch, wenn das Gehen gemeldet wird
		M.task.spawn(M.schliessen)
		M.lauf(0.2)
		geht(b, 1)
		M.lagerWarten = nil
		local L2 = M.lager["u1141"]
		pruefe("Server schließt mitten im Match: Das Erspielte ist gespeichert, genau einmal", L2.st.kills == 47 and L2.st.matches == 6 and L2.xp > 1000 and L2.sitz == nil, L2.st.kills .. " Abschüsse, " .. L2.xp .. " XP")
	end
	fehlerZeigen("Mitten im Match gehen")
end

print(if ok then "Alle " .. n .. " Spielstand-Prüfungen bestanden" else "FEHLER in den Spielstand-Prüfungen")
if not ok then error("Spielstand-Prüfungen fehlgeschlagen") end
