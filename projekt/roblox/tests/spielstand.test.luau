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

-- Neu in R-2.8: Erfolge auf der Belohnungstafel, Ersatz für geschenkte Skins, Bonus-Kisten, Portale
do
	local s = kommt("Erfolg", 1201)
	local p = Spielstand.von(s)
	local e: any = nil
	for _, x in D.ERFOLGE do
		if x.g > 0 and x.k == "kills" and not e then e = x end
	end
	for _, x in D.ERFOLGE do p.ach[x.id] = x ~= e end
	p.ach[e.id] = nil
	p.st.kills = e.v
	local g0 = p.gems
	local a = Spielstand.abrechnen(s, table.clone(MATCH))
	local da = false
	for _, t in a.extras do
		if string.find(t, e.n, 1, true) and string.find(t, " + " .. e.g .. " Juwelen", 1, true) then da = true end
	end
	pruefe("Erfolg am Matchende: steht mit Coins und Juwelen auf der Belohnungstafel", da and p.gems >= g0 + e.g, table.concat(a.extras, " / "))
	-- alle Skins gesammelt: Level 5 bringt 15 Juwelen statt nichts
	for i = 1, #D.SKINS do p.skins[tostring(i - 1)] = true end
	p.xp = 0
	for l = 1, 4 do p.xp += R.xpBedarf(l) end
	p.xp -= 1
	local g1 = p.gems
	local b = Spielstand.abrechnen(s, table.clone(MATCH))
	pruefe("Alle Skins gesammelt: Das Fünfer-Level bringt 15 Juwelen", b.levelVor == 4 and b.levelNach >= 5 and p.gems >= g1 + F.SKIN_ERSATZ and b.lohn.g == F.SKIN_ERSATZ and string.find(table.concat(b.extras, " / "), "15 Juwelen (du hast schon alle Skins)", 1, true) ~= nil, table.concat(b.extras, " / "))
	-- R-3.1: Zwei Ränge in einem Match – beide zahlen (Level 4 → über Level 10 hinaus)
	do
		local s2 = kommt("Rang", 1203)
		local p2 = Spielstand.von(s2)
		p2.xp = 0
		for l = 1, 9 do p2.xp += R.xpBedarf(l) end
		local ziel = p2.xp
		p2.xp = 700
		for _, x in D.ERFOLGE do p2.ach[x.id] = true end
		local g2 = p2.gems
		local m2 = table.clone(MATCH)
		m2.modus, m2.k, m2.d, m2.sieg, m2.online = "dm", 60, 7000, true, true
		local e2 = Spielstand.abrechnen(s2, m2)
		local r0, r1, zeilen = F.rangNr(e2.levelVor), F.rangNr(e2.levelNach), 0
		for _, t in e2.extras do
			if string.find(t, "Neuer Rang: ", 1, true) then zeilen += 1 end
		end
		pruefe("Zwei Ränge in einem Match: Beide stehen auf der Tafel und zahlen je 25 Juwelen", r1 - r0 >= 2 and zeilen == r1 - r0 and p2.gems - g2 >= zeilen * F.D.RANG_JUWELEN,
			string.format("Rang %d → %d, %d Zeilen, +%d Juwelen, XP %d (Level 10 ab %d)", r0, r1, zeilen, p2.gems - g2, p2.xp, ziel))
		-- Pass-Booster (3 Stufen): auf Stufe 48 passen keine drei mehr – kein Kauf, auf Stufe 47 schon
		local angebote0 = F.angebote
		F.angebote = function() return { { id = "pb", n = "Pass-Booster", d = "3 Pass-Stufen sofort", give = { { "tier", 3 } }, cost = { "coin", 14400 } } } end
		local function kauf(stufe: number): (number, number)
			p2.coins, p2.bp.tok, p2.offB = 20000, stufe * F.D.PASS.punkte + 300, { d = -1, l = {} }
			tu(s2, "angebot", "pb")
			return 20000 - p2.coins, F.passStufe(p2.bp.tok)
		end
		local c48, st48 = kauf(48)
		local c47, st47 = kauf(47)
		F.angebote = angebote0
		pruefe("Pass-Booster: Fehlen weniger als drei Stufen, wird nichts abgebucht; auf Stufe 47 kommen alle drei an", c48 == 0 and st48 == 48 and c47 == 14400 and st47 == 50, c48 .. " / " .. st48 .. " / " .. c47 .. " / " .. st47)
		p2.xp, p2.st = 0, {} -- sonst steht er unten in der Bestenliste
		geht(s2)
	end
	-- Pass voll: je 1.000 Punkte eine Blechkiste
	p.bp.tok = 50 * 1000 + 990
	local k0 = p.boxes.b + p.boxes.g + p.boxes.m
	local c = Spielstand.abrechnen(s, table.clone(MATCH))
	local bonus = false
	for _, t in c.extras do
		if string.find(t, "Bonus-Kiste", 1, true) then bonus = true end
	end
	pruefe("Blech-Pass voll: Bonus-Kiste nach 1.000 weiteren Punkten, mit Zeile auf der Tafel", bonus and p.bp.tok > 51000 and p.boxes.b + p.boxes.g + p.boxes.m > k0, p.bp.tok)
	-- offene Aufgaben je Spielart
	local arten = Spielstand.aufgabenArten(s)
	local recht = true
	for art, w in arten do
		if (w ~= 1 and w ~= 2) or not table.find({ "dm", "tdm", "gg", "bz", "kl", "zm" }, art) then recht = false end
	end
	for _, i in p.bpq.ids do p.bpq.done[tostring(i)] = true end
	for _, i in p.bpw.ids do p.bpw.done[tostring(i)] = true end
	pruefe("Offene Aufgaben je Spielart: nur echte Spielarten, Erledigtes zählt nicht", recht and next(Spielstand.aufgabenArten(s)) == nil)
	geht(s)
	fehlerZeigen("Neues im Fortschritt")
end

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

-- Waffen-Meisterschaft, Level-Straße, Pech-Schutz: Der Server zählt und belohnt, jede Stufe genau einmal; alte und kaputte Stände gehen weiter
do
	M.lager["u1150"] = altStand()
	local a = kommt("Meister", 1150)
	local p = Spielstand.von(a)
	pruefe("Meisterschaft, alter Stand: neue Felder leer, Coins, XP, Waffen und Skins unverändert", next(p.mw) == nil and next(p.ml) == nil and p.pk == 0 and p.coins == 5000 and p.xp == 1000 and p.wf.glock == true and p.skins["3"] == true and p.st.kills == 40)
	local function match(je: any): any
		local e = table.clone(MATCH)
		e.jeWaffe = je
		return Spielstand.abrechnen(a, e)
	end
	-- 4 Abschüsse mit der Glock: noch nichts; dann 72 auf einmal: Bronze, Silber und Gold zusammen
	local e1 = match({ glock = 4, blaster = 2 })
	local null = p.mw.glock == 4 and p.mw.blaster == 2 and e1.waffen[1].i == 2 and #e1.waffen == 2
	local c0, b0 = p.coins, p.boxes.b
	p.boxes.b = 0
	local ohne = { math.random() }
	local _ = ohne
	local e2 = match({ glock = 72 })
	local text = table.concat(e2.extras, " | ")
	local dazu = F.MEISTER[1].c + F.MEISTER[2].c + F.MEISTER[3].c
	pruefe("Meisterschaft: Drei Stufen in einem Match bringen alle drei Belohnungen", null and p.mw.glock == 76 and e2.coins >= dazu and p.coins >= c0 + dazu and p.boxes.b >= 1
		and string.find(text, "Glock: Bronze-Lack", 1, true) ~= nil and string.find(text, "Glock: Gold-Lack", 1, true) ~= nil and Spielstand.lack(a, "glock") == 3, text)
	local e3 = match({ glock = 1 })
	pruefe("Meisterschaft: Jede Stufe wird nur einmal belohnt", e3.coins < dazu and not string.find(table.concat(e3.extras, " | "), "Lack", 1, true) and p.mw.glock == 77, e3.coins)
	-- Unsinn in den Zählern (nur der Server füllt sie; trotzdem darf nichts kaputtgehen)
	match({ glock = 0 / 0, ak47 = -50, mp5 = math.huge, quatsch = 500, m4 = "viele" })
	match("x")
	pruefe("Meisterschaft: Unsinnige Zähler ändern nichts", p.mw.glock == 77 and p.mw.ak47 == nil and p.mw.mp5 == nil and p.mw.quatsch == nil and p.mw.m4 == nil and p.coins == p.coins)
	-- Lack wählen
	tu(a, "lack", 2, 1)
	local eins = Spielstand.lack(a, "glock")
	tu(a, "lack", 2, 5) -- noch nicht geschafft
	tu(a, "lack", 2, -1)
	tu(a, "lack", 2, 0 / 0)
	tu(a, "lack", 2, "x")
	tu(a, "lack", 99, 1)
	tu(a, "lack", {}, {})
	tu(a, "lack")
	tu(a, "lack", 4, 1) -- Pumpgun: keine Stufe
	local bleibt = Spielstand.lack(a, "glock") == 1 and Spielstand.lack(a, "pump") == 0 and p.ml.pump == nil
	tu(a, "lack", 2, 0)
	local original = Spielstand.lack(a, "glock")
	tu(a, "lack", 2, 3)
	pruefe("Lack: wählbar nur, was man geschafft hat; Original geht immer; der beste heißt „immer der beste“", eins == 1 and bleibt and original == 0 and p.ml.glock == nil and Spielstand.lack(a, "glock") == 3 and Spielstand.lack(a, "glock", 1000) == 6,
		eins .. " / " .. tostring(bleibt) .. " / " .. original)
	geht(a)
	local L = M.lager["u1150"]
	pruefe("Meisterschaft: steht im gespeicherten Stand", L.mw.glock == 77 and L.mw.blaster == 2, L.mw.glock)
	-- kaputte Felder
	M.lager["u1151"] = altStand()
	local L1 = M.lager["u1151"]
	L1.mw, L1.ml, L1.pk = { glock = 0 / 0, ak47 = -7, mp5 = "x", blaster = 30 }, { glock = 99, blaster = 1, ak47 = "x", mp5 = 0.5 }, 1e9
	local b = kommt("Kaputt2", 1151)
	local q = Spielstand.von(b)
	pruefe("Meisterschaft: kaputte Felder werden repariert, gute bleiben", q.mw.glock == 0 and q.mw.ak47 == 0 and q.mw.mp5 == 0 and q.mw.blaster == 30 and q.ml.glock == nil and q.ml.ak47 == nil and q.ml.mp5 == nil and q.ml.blaster == 1 and q.pk == F.PECH and q.coins == 5000)
	-- Pech-Schutz: nie mehr als drei Kisten hintereinander ohne Skin oder Hut
	q.pk = 0
	local reihe, laengste, sicher, offen = 0, 0, 0, 0
	local function zahlT(): number
		local n0 = 0
		for _ in q.skins do n0 += 1 end
		for _ in q.huete do n0 += 1 end
		return n0
	end
	for _ = 1, 60 do
		q.boxes.b = 1
		q.kg = 0 -- ohne Glücksleiste: hier zählt nur der Pech-Schutz
		local vorher, vorPk = zahlT(), q.pk
		tu(b, "kiste", "b")
		offen += 1
		if zahlT() == vorher then
			reihe += 1
			laengste = math.max(laengste, reihe)
		else
			if vorPk == F.PECH then sicher += 1 end
			reihe = 0
		end
	end
	pruefe("Pech-Schutz: In 60 Blechkisten nie mehr als drei ohne Skin oder Hut hintereinander", laengste == F.PECH and sicher >= 3, "längste Reihe " .. laengste .. ", " .. sicher .. "-mal gegriffen")
	for i = 1, #D.SKINS do q.skins[tostring(i - 1)] = true end
	for i in F.MD.HUETE do q.huete[tostring(i)] = true end
	q.pk, q.boxes.b = F.PECH, 1
	tu(b, "kiste", "b")
	pruefe("Pech-Schutz: Wer alles hat, öffnet weiter ohne Fehler", q.boxes.b == 0 and q.pk == F.PECH)
	-- Level-Straße: Die Gutschrift ist genau das, was die Anzeige verspricht
	q.xp, q.skins, q.boxes = 0, { ["0"] = true }, { b = 0, g = 0, m = 0, t = 0 }
	for l = 1, 3 do q.xp += R.xpBedarf(l) end
	q.xp += R.xpBedarf(4) - 1
	q.es = R.tagNr(os.time())
	local e5 = Spielstand.abrechnen(b, table.clone(MATCH))
	local soll = 0
	for l = e5.levelVor + 1, e5.levelNach do soll += F.levelLohn(l, F.D.ALLEIN).c end
	pruefe("Level 5: Coins, Blechkiste und Skin wie auf der Level-Straße angezeigt", e5.levelVor == 4 and e5.levelNach >= 5 and e5.lohn.c == soll and e5.lohn.kisten[1] == "b" and #e5.lohn.skins == 1 and q.skins[tostring(e5.lohn.skins[1])] == true and q.boxes.b >= 1 and e5.coins >= soll,
		e5.levelVor .. " → " .. e5.levelNach .. ", " .. e5.lohn.c .. " Coins")
	q.xp = R.xpMax()
	tu(b, "prestige")
	pruefe("Prestige: Level von vorn, die Meisterschaft bleibt", q.pr == 1 and q.xp == 0 and q.mw.blaster == 30 and Spielstand.lack(b, "blaster") == 1)
	geht(b)
	fehlerZeigen("Meisterschaft")
end

-- Anzeige: Lacke im Arsenal, Level-Straße im Profil, nächste Ziele und Kacheln am Matchende
do
	local Lohn, Lack, Buehne = geladen["client/Lohn"], geladen["shared/Lack"], geladen["client/Buehne"]
	local p = Spielstand.von(ich)
	local alt = { xp = p.xp, pr = p.pr, coins = p.coins, wf = p.wf, wp = p.wp, mw = p.mw, ml = p.ml }
	local function alle(wurzel: any, name: string): { any }
		local l = {}
		for _, d in wurzel:GetDescendants() do
			if d.Name == name and not rawget(d, "_weg") then table.insert(l, d) end
		end
		return l
	end
	local function hat(wurzel: any, t: string): boolean
		for _, d in wurzel:GetDescendants() do
			if not rawget(d, "_weg") and (d.ClassName == "TextLabel" or d.ClassName == "TextButton") and string.find(d:GetAttribute("TextDe") or d.Text, t, 1, true) then return true end
		end
		return false
	end
	local function druecke(k: any)
		Gui.klickZeit = -1
		k.Activated:Fire()
		M.lauf(0.05)
	end
	-- Englisch: In den neuen Anzeigen bleibt kein deutsches Wort stehen
	local deutsch: { [string]: boolean } = {}
	for w in string.gmatch("der das und oder mit ohne ist sind nicht ein eine einen einem du dein deine dir auf aus noch nur wird gibt beim zum zur vom im als wer jeder jedes alle hast kein keine schon nach jetzt dann je bis ab mehr gegen wieder statt dem den sie wie zu vor heute von es für gekauft gewonnen neue neuer um uhr gemeinsam wellen geben taste ins angelegt schuss keine deines deinem am montag beste bester basis kiste kisten stufe treffer abschuss waffe waffen spiel schaden leben runde welle ziel farbe punkte hut ohne abschuss abschüsse stufe kiste lack meisterschaft gemeistert belohnung schaffst silber rubin", "%S+") do deutsch[w] = true end
	local enZahl, enFund = 0, ""
	local function englisch(wurzel: any)
		if not wurzel then enFund ..= "Anzeige fehlt | " return end
		for _, d in wurzel:GetDescendants() do
			if not rawget(d, "_weg") and (d.ClassName == "TextLabel" or d.ClassName == "TextButton") and not d:GetAttribute("Fest") and d.Text ~= "" then
				local t = Sprache.t(d:GetAttribute("TextDe") or d.Text)
				enZahl += 1
				for w in string.gmatch(t, "[A-Za-z\128-\255]+") do
					if deutsch[string.lower(w)] or string.find(w, "\195[\164\182\188\159\132\150\156]") then
						enFund ..= t .. " | "
						break
					end
				end
			end
		end
	end
	local function aufEnglisch(f: () -> ())
		local vor = Sprache.sprache
		Sprache.sprache = "en"
		f()
		Sprache.sprache = vor
	end
	p.pr, p.xp, p.coins, p.wf, p.wp = 0, R.xpBedarf(1) + R.xpBedarf(2) + 1, 0, { blaster = true, glock = true }, { 2, 0, 0, 0, 0, 0, 0 }
	p.mw, p.ml = { glock = 30 }, {}
	Spielstand.senden(ich)
	local pg = ich.PlayerGui
	Gui.menu(true, "arsenal")
	M.lauf(0.2)
	local tafel = alle(pg, "Meister")[1]
	local da = tafel ~= nil and hat(tafel, "Glock-Meisterschaft") and hat(tafel, "30 / 75 Abschüsse") and hat(tafel, "Gold-Lack nach 75 Abschüssen") and #alle(tafel, "Lack0") == 1 and #alle(tafel, "Lack6") == 1
	pruefe("Arsenal: Meisterschaft der Waffe mit Balken, nächster Belohnung und sieben Lacken", da and Gui.seiten.buehne.schluessel() == "w2|nil|nil|nil|l2", Gui.seiten.buehne.schluessel())
	aufEnglisch(function() englisch(tafel) end)
	-- Gesperrten Lack nur ansehen
	druecke(alle(tafel, "Lack6")[1])
	local schau = Gui.seiten.buehne.schluessel() == "w2|nil|nil|nil|l6" and p.ml.glock == nil and hat(tafel, "Plasma-Lack nach 1.000 Abschüssen")
	-- geschafften Lack tragen
	druecke(alle(alle(pg, "Meister")[1], "Lack1")[1])
	M.lauf(0.1)
	local traegt = p.ml.glock == 1 and Gui.seiten.buehne.schluessel() == "w2|nil|nil|nil|l1"
	druecke(alle(alle(pg, "Meister")[1], "Lack0")[1])
	M.lauf(0.1)
	pruefe("Arsenal: Ein gesperrter Lack wird nur gezeigt, ein geschaffter angelegt, „Original“ nimmt ihn ab", schau and traegt and p.ml.glock == 0 and Gui.seiten.buehne.schluessel() == "w2", tostring(schau) .. " / " .. tostring(traegt) .. " / " .. Gui.seiten.buehne.schluessel())
	p.ml = {}
	Spielstand.senden(ich)
	Gui.menu(true, "fortschritt")
	M.lauf(0.2)
	local str = alle(pg, "LevelStrasse")[1]
	local lv = Gui.profil.level
	pruefe("Profil: Level-Straße zeigt die nächsten Level mit Bild und Belohnung bis zum Höchstlevel", str ~= nil and lv == 3 and #alle(str, "Stufe4") == 1 and #alle(str, "Stufe8") == 1 and hat(alle(str, "Stufe8")[1], "MP5") and #alle(str, "Stufe100") == 1 and #alle(str, "Stufe3") == 0
		and hat(alle(str, "Stufe5")[1], "Coins"), str and #str:GetChildren())
	aufEnglisch(function() englisch(str) end)
	druecke(alle(str, "Stufe8")[1])
	M.lauf(0.1)
	pruefe("Level-Straße: Tipp auf eine Waffe führt zu ihr ins Arsenal", Gui.reiter == "arsenal" and Gui.seiten.buehne.schluessel() == "w3", Gui.reiter .. " / " .. Gui.seiten.buehne.schluessel())
	p.pk = 2
	Spielstand.senden(ich)
	Gui.menu(true, "kisten")
	M.lauf(0.2)
	local pech: any = nil
	for _, d in pg:GetDescendants() do
		if d.ClassName == "TextLabel" and not rawget(d, "_weg") and string.find(d:GetAttribute("TextDe") or d.Text, "Pech-Schutz", 1, true) then pech = d end
	end
	local pechText = if pech then pech:GetAttribute("TextDe") or pech.Text else ""
	pruefe("Kisten-Seite: Pech-Schutz erklärt und mit eigenem Stand", string.find(pechText, "Dein Stand: 2 / " .. F.PECH, 1, true) ~= nil, string.sub(pechText, -40))
	aufEnglisch(function()
		local probe = M.inst("Frame", "Probe")
		local l = M.inst("TextLabel", "T")
		l.Text = pechText
		l.Parent = probe
		englisch(probe)
	end)
	p.pk = 0
	Gui.menu(false)
	fehlerZeigen("Arsenal und Level-Straße")
	-- Einblendung im Match
	local spiel = { phase = "spiel", modus = "dm", modusName = "Deathmatch", runde = 0, rest = 100, tafel = {} }
	local stand = Gui.stand
	-- Der echte Server läuft weiter und meldet jede Sekunde seinen Stand: hier gilt nur der gestellte
	local echt = Lohn.stand
	echt({ phase = "pause", modus = "dm", rest = 10, tafel = {} }, spiel)
	Lohn.stand = function() end
	local function kill(mz: any): string
		Lohn.kill({ taeterId = ich.UserId, opferId = 5, opfer = "Bot", serie = 1, wi = 2, mz = mz })
		M.lauf(0.05)
		local t = Lohn.tafelKopf:GetAttribute("TextDe") or Lohn.tafelKopf.Text
		return if Lohn.tafel.Visible and string.find(t, "Lack", 1, true) then t else ""
	end
	local still = kill(8)
	local noch3 = kill(22)
	M.lauf(3.4)
	local stufe = kill(25)
	M.lauf(3.4)
	pruefe("Im Match: Einblendung kurz vor der nächsten Stufe und beim Erreichen, sonst Ruhe", still == "" and noch3 == "Glock: Silber-Lack" and stufe == "Glock: Silber-Lack!", still .. " / " .. noch3 .. " / " .. stufe)
	kill(nil)
	kill(0 / 0)
	-- Matchende
	local function ende(lohn: any): any
		return { teile = { { "Abschüsse ×6", 150 } }, xp = 150, coins = 400, zaehlt = true, medaille = 2, punkte = 90, levelVor = 4, levelNach = 5, sieg = false, k = 6, t = 2, aufgaben = {}, extras = {}, lohn = lohn, waffen = { { i = 2, n = 6, vor = 64, nach = 70 } } }
	end
	local e = ende({ c = 220, g = 0, kisten = { "b" }, skins = { 5 } })
	Gui.stand = { phase = "ende", modus = "dm", modusName = "Deathmatch", rest = 12, tafel = {}, ergebnis = e }
	Lohn.tempo = 0.2
	Lohn.zeigen(e)
	local kacheln = 0
	local auf = ""
	local ende0 = Gui.stand
	for _ = 1, 200 do
		M.lauf(0.02)
		Gui.stand = ende0
		local n0 = alle(Lohn.schau, "Neues")[1]
		if n0 and hat(n0, "Coins") then
			kacheln = 0
			for _, x in n0:GetChildren() do
				if x.ClassName == "Frame" then kacheln += 1 end
			end
			auf = (if hat(n0, F.D.KISTEN.b.n) then "Kiste " else "") .. (if hat(n0, "Skin „") then "Skin " else "") .. (if hat(n0, "220 Coins") then "Coins" else "")
		end
		if Lohn.fertig then break end
	end
	pruefe("Aufstieg: Kiste, Skin und Coins des neuen Levels als Kacheln", auf == "Kiste Skin Coins" and kacheln >= 3 and kacheln <= 4, auf .. ", " .. kacheln .. " Kacheln")
	local eins, drei = alle(Lohn.schau, "Nah1")[1], alle(Lohn.schau, "Nah3")[1]
	pruefe("Matchende: drei nächste Ziele mit Balken ersetzen die Posten, das naheste ist als „Gleich geschafft!“ markiert", eins ~= nil and drei ~= nil and #alle(Lohn.schau, "Posten") == 0 and #alle(eins, "Gleich") == 1 and #alle(eins, "Fuellung") == 1 and hat(Lohn.schau, "Glock: Gold-Lack") and hat(eins, "Gleich geschafft!") and hat(Lohn.schau, "Nächstes Match"),
		eins and #alle(Lohn.schau, "Posten"))
	aufEnglisch(function()
		englisch(Lohn.schau)
		-- was die Karten sonst noch sagen können, dazu die Meldungen des Servers
		for _, t in { "Im nächsten Match", "Noch 3 Matches", "Noch 1.200 Coins bis zum Kauf", "Noch 1 Abschuss · 150 Coins", "Noch 7 Abschüsse · 8.000 Coins + Mega-Kiste", "Glock: Rubin-Lack!", "AK-47-Meisterschaft", "Gemeistert!  1.200 Abschüsse",
			"Alle Lacke gehören dir – tippe einen an.", "Plasma-Lack: erst 1.000 Abschüsse mit dieser Waffe.", "Glock: Silber-Lack  (+450 Coins)", "bringt: Große Kiste + Skin", "bringt 378 Coins", "danach: Prestige", "wählen", "Skin geschenkt",
			"Pech-Schutz: In der nächsten Kiste steckt sicher ein Skin oder Hut, und zwar zu:" } do
			local probe = M.inst("Frame", "Probe")
			local l = M.inst("TextLabel", "T")
			l.Text = t
			l.Parent = probe
			englisch(probe)
		end
	end)
	pruefe("Englisch: Meisterschaft, Level-Straße und nächste Ziele ohne ein deutsches Wort", enFund == "" and enZahl > 60, enZahl .. " Texte  " .. enFund)
	local ziel
	for i = 1, 3 do
		local k = alle(Lohn.schau, "Nah" .. i)[1]
		if k and hat(k, "Gold-Lack") then ziel = k end
	end
	druecke(ziel)
	pruefe("Matchende: Tipp auf ein Ziel öffnet die passende Seite", not Lohn.schau.Visible and Gui.menuOffen and Gui.reiter == "arsenal", tostring(Gui.reiter))
	-- alter Server-Stand ohne die neuen Felder: Tafel geht trotzdem
	local e0 = ende(nil)
	e0.waffen, e0.levelNach = nil, 4
	Gui.stand.ergebnis = e0
	Lohn.zeigen(e0)
	M.lauf(3)
	pruefe("Matchende: geht auch ohne die neuen Angaben", Lohn.fertig)
	Lohn.zu()
	Lohn.tempo = 1
	Lohn.stand = echt
	Lohn.stand(spiel, { phase = "pause", modus = "dm", rest = 10, tafel = {} })
	Gui.stand = stand
	Gui.menu(false)
	for k, v in alt do p[k] = v end
	Spielstand.senden(ich)
	local _ = Buehne.aktiv() + #Lack.TOENE
	fehlerZeigen("Matchende mit nächsten Zielen")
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
		-- Waffen-Meisterschaft im Kampf: Der Server zählt nur, was die Waffe selbst getroffen hat, und gibt den Lack sofort auf die Waffe
		do
			local WK, LackM = geladen["client/Waffe"], geladen["shared/Lack"]
			local i0 = Kampf.von(ich)
			local pi = Spielstand.von(ich)
			local modus = Kampf.modus
			Kampf.modus = "dm"
			-- ein eigener Gegner: je nach ausgeloster Spielart (Zombies) gibt es zu Beginn keinen Bot
			local gegner: any = Kampf.neu({ name = "Ziel", bot = true, stufe = "normal", botWaffe = 2 })
			gegner.ups = {}
			local ort = M.Vector3.new(0, 3, 0)
			local function schuss(o: any)
				if not gegner.lebt then Kampf.aufstellen(gegner, ort) end
				gegner.schutzBis = 0
				Kampf.schaden(gegner, 1e4, i0, false, nil, o)
			end
			local function waffenFarbe(): any
				local w = i0.figur and i0.figur:FindFirstChild("Waffe")
				local t = w and w:FindFirstChild("Gehaeuse")
				return t and string.format("%.3f %.3f %.3f", t.Color.R, t.Color.G, t.Color.B)
			end
			local mw0, ml0, wp0 = pi.mw, pi.ml, pi.wp
			pi.mw, pi.ml, pi.wp = { blaster = 3 }, {}, { 1, 0, 0, 0, 0, 0, 0 }
			i0.jeWaffe, i0.zmWaffe = {}, nil
			Kampf.aufstellen(i0, ort)
			M.lauf(0.01)
			local roh, lack0, k0 = waffenFarbe(), WK.lack, i0.k
			schuss({ fx = true }) -- 4
			local vier = i0.jeWaffe.blaster == 1 and waffenFarbe() == roh
			schuss({ quelle = ort }) -- Mine oder Turm: zählt als Abschuss, nicht für die Waffe
			schuss(nil)
			local fremd = i0.k == k0 + 3 and i0.jeWaffe.blaster == 1
			schuss({ fx = true }) -- 5 = Bronze
			local bronze = waffenFarbe()
			M.lauf(0.01)
			pruefe("Meisterschaft im Kampf: Gezielte Abschüsse zählen für die Waffe, Mine und Turm nicht; der 5. färbt die Waffe sofort – bei allen und in der eigenen Hand",
				roh ~= nil and lack0 == 0 and vier and fremd and bronze ~= roh and WK.lack == 1, tostring(roh) .. " → " .. tostring(bronze) .. ", " .. tostring(vier) .. " / " .. tostring(fremd) .. " / in der Hand " .. WK.lack)
			Kampf.aufstellen(i0, ort)
			M.lauf(0.01)
			local neuesLeben = waffenFarbe() == bronze and WK.lack == 1
			pi.ml.blaster = 0
			i0.jeWaffe.blaster = 21
			schuss({ fx = true }) -- 25 = Silber, aber „Original“ gewählt
			M.lauf(0.01)
			Kampf.aufstellen(i0, ort)
			M.lauf(0.01)
			pruefe("Lack bleibt im nächsten Leben; wer „Original“ gewählt hat, behält es auch nach der nächsten Stufe", neuesLeben and waffenFarbe() == roh and WK.lack == 0, tostring(neuesLeben) .. " / " .. WK.lack)
			-- Zombies zählen ein Viertel, Bots tragen keinen Lack
			i0.jeWaffe = {}
			if not gegner.lebt then Kampf.aufstellen(gegner, ort) end
			local botRoh = LackM.TOENE ~= nil and gegner.figur:FindFirstChild("Waffe") ~= nil
			gegner.schutzBis = 0
			gegner.zombie = true
			Kampf.modus = "zm"
			Kampf.schaden(gegner, 1e4, i0, false, nil, { fx = true })
			pruefe("Meisterschaft: Vier Zombies zählen wie ein Gegner", i0.jeWaffe.blaster == 0.25 and botRoh, i0.jeWaffe.blaster)
			Kampf.modus = modus
			pi.mw, pi.ml, pi.wp = mw0, ml0, wp0
			Kampf.entfernen(gegner)
			k.jeWaffe = { blaster = 6 }
			fehlerZeigen("Meisterschaft im Kampf")
		end
		for _, x in { k, k2 } do
			x.k, x.d, x.hs, x.bs = 7, 900, 1, 3
			x.start -= 200
		end
		geht(a)
		local L = M.lager["u1140"]
		pruefe("Mitten im Match gegangen: Abschüsse, XP und Coins sind gespeichert, kein Sieg, genau einmal, Eintrag frei",
			L.st.kills == 47 and L.st.matches == 6 and L.st.wins == 2 and L.xp > 1000 and L.coins > 5000 and L.sitz == nil and Kampf.von(a) == nil and L.mw.blaster == 6, L.st.kills .. " Abschüsse, " .. L.xp .. " XP, " .. L.coins .. " Coins")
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
