-- ===== Spielstand, Einstieg, Bestenliste (wird von tests/spielstand.sh hinter den Anfang von spiel.test.luau gehängt) =====
local F, R, D = geladen["shared/Fortschritt"], geladen["shared/Regeln"], geladen["shared/Daten"]
local Gui, Einstieg, Bestenliste = geladen["client/Gui"], geladen["client/Einstieg"], geladen["server/Bestenliste"]
local Sprache = geladen["shared/Sprache"]
local Zier = geladen["shared/Zier"]
local Sp = game:GetService("Players")
local TAG = 86400
local ERFOLGE = F.ALLE_ERFOLGE or D.ERFOLGE -- mit den feinen Stufen (R-3.3)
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
	for _, x in ERFOLGE do
		if x.g > 0 and x.k == "kills" and not e then e = x end
	end
	for _, x in ERFOLGE do p.ach[x.id] = x ~= e end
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
		for _, x in ERFOLGE do p2.ach[x.id] = true end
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

-- A2) Der echte Stand kommt verspätet: Bis dahin trägt die Figur, was im leeren Ersatz-Stand steht. Danach zieht sie sich um – in der Halle gleich,
--     im laufenden Match gelten Aura und Schussfarbe sofort, Skin und Hut ab dem nächsten Leben (Teil F).
local function schickerStand(nr: number)
	local L = altStand()
	L.skin, L.hut, L.huete, L.aura, L.auren, L.schuss, L.schuesse = 3, 7, { ["7"] = true }, 5, { ["5"] = true }, 4, { ["4"] = true }
	M.lager["u" .. nr] = L
end
local function traegt(f: any): string
	if not f then return "keine Figur" end
	return string.format("Skin %d, Hut %d, Aura %d", f:GetAttribute("Skin") or 0, f:GetAttribute("HutNr") or 0, f:GetAttribute("Aura") or 0)
end
do
	local nachAlt = Spielstand.NACHLADEN
	Spielstand.NACHLADEN = { 1 }
	schickerStand(1191)
	M.ladenFehler = true
	local a = kommt("Umzieher1", 1191, 5)
	local vorher = traegt(a.Character)
	M.ladenFehler = false
	M.lauf(2)
	local nachher = traegt(a.Character)
	pruefe("Der echte Stand kommt verspätet: In der Halle zieht sich die Figur gleich um (Skin, Hut, Aura)", vorher == "Skin 0, Hut 0, Aura 0" and nachher == "Skin 3, Hut 7, Aura 5", vorher .. " → " .. nachher)
	geht(a)
	Spielstand.NACHLADEN = nachAlt
	fehlerZeigen("Verspäteter Stand")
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
	-- Stärke „meister“: Können bis 3 bleibt gespeichert, mehr gibt es nicht
	do
		local L = altStand()
		L.kn = 2.7
		M.lager["u1115"] = L
		local e = kommt("Meister", 1115)
		local eins = Kampf.koennen(e)
		geht(e)
		M.lager["u1115"].kn = 9
		e = kommt("Meister", 1115)
		pruefe("Können gegen Bots: bis 3 („meister“) bleibt gespeichert, ein größerer Wert zählt als 3", eins == 2.7 and Kampf.koennen(e) == 3, eins .. ", 9 → " .. Kampf.koennen(e))
		geht(e)
	end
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
	-- Kurz-Aufgaben: ab jetzt läuft eine; geschafft zahlt sie einmal, die ersten sechs am Tag voll, danach ein Drittel
	local nr, n0 = p.ka.nr, p.ka.n
	local q = F.KURZ[nr]
	local cV = p.coins
	local e2 = Spielstand.abrechnen(a, { modus = "dm", k = 20, d = 2500, hs = 5, bs = 2, t = 300, tode = 6, sieg = false, online = false, r = 0 })
	local mehr = p.ka.n == n0 + 1 or q.k == "matches"
	-- genau nachgerechnet: Erfolge und Wochenaufgaben gelten als erledigt, dann bringt die Kurz-Aufgabe genau ihre Coins
	for _, x in ERFOLGE do p.ach[x.id] = true end
	for _, id in p.bpw and p.bpw.ids or {} do p.bpw.done[tostring(id)] = true; p.bpw.done[id] = true end
	p.ka.nr, p.ka.n, p.ka.b = 1, 5, p.st[({ kills = "kills" })[F.KURZ[1].k] or F.KURZ[1].k] or 0
	local c0 = p.coins
	local e3 = Spielstand.abrechnen(a, { modus = "dm", k = 20, d = 2500, hs = 5, bs = 2, t = 300, tode = 6, sieg = false, online = false, r = 0 })
	local genau = e3 ~= nil and p.coins - c0 - e3.coins == F.KURZ[1].c
	local genauText = e3 and (p.coins - c0 - e3.coins) .. " statt " .. F.KURZ[1].c or "keine Abrechnung"
	for _ = 1, 20 do Spielstand.abrechnen(a, { modus = "dm", k = 20, d = 2500, hs = 5, bs = 2, t = 300, tode = 6, sieg = false, online = false, r = 0 }) end
	local weiter = p.ka.n > F.KURZ_MAX -- R-3.3: Nach der sechsten geht es weiter (ein Drittel der Coins, siehe unten)
	M.zeitPlus = TAG
	Spielstand.senden(a)
	local morgen = p.ka.n == 0
	M.zeitPlus = 0
	pruefe("Kurz-Aufgaben: laufen ab dem 2. Match, zahlen beim Schaffen, gehen nach der sechsten weiter, am nächsten Tag von vorn", mehr and weiter and morgen and genau, q.n .. ", " .. p.ka.n .. ", " .. genauText)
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
		and kills["1130"] == 1150 and (M.sortiert["Blechduell_Best_woche_v2"] or {})["1130"] == w * 10000000 + 33 and woche[1].id == 1130, #l .. " Einträge")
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
	-- Pech-Schutz: nie mehr als drei Kisten hintereinander ohne Teil (Skin, Hut, Aura oder Schussfarbe)
	q.pk = 0
	local reihe, laengste, sicher, offen = 0, 0, 0, 0
	local function zahlT(): number
		local n0 = 0
		for _ in q.skins do n0 += 1 end
		for _ in q.huete do n0 += 1 end
		for _ in q.auren do n0 += 1 end
		for _ in q.schuesse do n0 += 1 end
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
	pruefe("Pech-Schutz: In 60 Blechkisten nie mehr als drei ohne ein Teil hintereinander", laengste == F.PECH and sicher >= 3, "längste Reihe " .. laengste .. ", " .. sicher .. "-mal gegriffen")
	for i = 1, #D.SKINS do q.skins[tostring(i - 1)] = true end
	for i in F.MD.HUETE do q.huete[tostring(i)] = true end
	for i in Zier.AUREN do q.auren[tostring(i)] = true end
	for i in Zier.SCHUESSE do q.schuesse[tostring(i)] = true end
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

-- Der mythische Skin am Ende des Pass+: nur dort, genau einmal, auch rückwirkend (fehlt er ganz, sind die Prüfungen rot statt abzubrechen)
do
	local NR = tostring((F :: any).PASS_SKIN or 54)
	local name = if D.SKINS[55] then D.SKINS[55].n else "(fehlt)"
	local letzte, voll = tostring(F.D.PASS.stufen), F.D.PASS.stufen * F.D.PASS.punkte
	local filme: { any } = {}
	local echt = M.meta.METH.FireClient
	local Kiste = game:GetService("ReplicatedStorage"):FindFirstChild("Kiste", true)
	M.meta.METH.FireClient = function(e: any, an: any, a: any, ...)
		if e == Kiste then table.insert(filme, a) end
		return echt(e, an, a, ...)
	end
	local function frisch(p: any, own: boolean, stufen: number)
		p.bp = { s = F.saison(os.time()), own = own, tok = stufen * F.D.PASS.punkte, cf = {}, cp = {} }
		p.skins, p.skin, p.coins, p.gems = { ["0"] = true }, 0, 5000, 10
		table.clear(filme)
	end
	local s = kommt("Drache", 1501)
	local p = Spielstand.von(s)
	-- kein anderer Weg
	frisch(p, false, 50)
	p.coins = 1e6
	tu(s, "skin", 54)
	local kauf = p.skins[NR] == nil and p.skin == 0 and p.coins == 1e6
	tu(s, "pass", "p", 50)
	tu(s, "pass", "f", 0)
	local ohnePlus = p.skins[NR] == nil and #filme == 0
	frisch(p, true, 49)
	tu(s, "pass", "p", 50)
	tu(s, "pass", "f", 0)
	pruefe("Mythischer Skin: nicht zu kaufen, nicht ohne Pass+ und nicht vor Stufe 50", D.SKINS[55] ~= nil and kauf and ohnePlus and p.skins[NR] == nil and #filme == 0)
	-- einzeln und mit „Alles abholen“, jeweils genau einmal und mit großem Auftritt
	local function abgeholt(n: number): boolean
		frisch(p, true, 50)
		tu(s, "pass", if n == 0 then "f" else "p", n)
		local da = p.skins[NR] == true and p.bp.cp[letzte] ~= nil and #filme == 1 and filme[1].inhalt[1].i == 54 and filme[1].inhalt[1].selten == "m" and filme[1].preis == nil and filme[1].rest == nil
		local g, c = p.gems, p.coins
		tu(s, "pass", "p", 50)
		tu(s, "pass", "f", 0)
		return da and #filme == 1 and (n == 0 and p.gems == g and p.coins == c or n > 0)
	end
	pruefe("Mythischer Skin: Stufe 50 im Pass+ gibt ihn genau einmal, einzeln und mit „Alles abholen“, mit Film", abgeholt(50) and abgeholt(0), #filme .. " Filme")
	tu(s, "skin", 54)
	pruefe("Mythischer Skin: anlegen geht, sobald er einem gehört", p.skins[NR] == true and p.skin == 54)
	-- wer ihn schon hat
	frisch(p, true, 50)
	p.skins[NR] = true
	tu(s, "pass", "p", 50)
	local g1 = p.gems
	tu(s, "pass", "p", 50)
	pruefe("Mythischer Skin: In der nächsten Saison gibt es dafür 100 Juwelen, einmal und ohne Film", g1 == 110 and p.gems == 110 and p.coins == 5000 and #filme == 0, g1)
	-- Stufe 50 war schon abgeholt, bevor es den Skin gab
	local function nachtrag(own: boolean, geholt: boolean, vorigerMonat: boolean): (boolean, number, string)
		local id = 1510 + (if own then 1 else 0) + (if geholt then 2 else 0) + (if vorigerMonat then 4 else 0)
		local L = altStand()
		L.bp = { s = if vorigerMonat then "2020-01" else F.saison(os.time()), own = own, tok = if geholt then voll else 3000, cf = {}, cp = if geholt then {} else {} }
		if geholt then for n = 1, 50 do L.bp.cf[tostring(n)] = true if own then L.bp.cp[tostring(n)] = true end end else L.bp.cf = { ["1"] = true, ["2"] = true, ["3"] = true } L.bp.cp = { ["1"] = true, ["2"] = true, ["3"] = true } end
		M.lager["u" .. id] = L
		local a = kommt("Nachtrag" .. id, id, 1)
		Spielstand.senden(a)
		local q = Spielstand.von(a)
		local hat, coins, gems = q.skins[NR] == true, q.coins, q.gems
		Spielstand.senden(a)
		Spielstand.senden(a)
		if q.coins ~= coins or q.gems ~= gems or q.gems ~= 4 or q.coins ~= 5000 then coins = -1 end
		geht(a)
		local b = kommt("Nachtrag" .. id, id, 1) -- noch einmal laden: nichts kommt doppelt
		Spielstand.senden(b)
		local r = Spielstand.von(b)
		if r.coins ~= 5000 or r.gems ~= 4 or (r.skins[NR] == true) ~= hat or r.skins["3"] ~= true or r.skin ~= 3 then coins = -1 end
		geht(b)
		return hat, coins, ""
	end
	local h1, c1 = nachtrag(true, true, false)
	local h2, c2 = nachtrag(false, true, false)
	local h3, c3 = nachtrag(true, false, false)
	local h4, c4 = nachtrag(true, true, true)
	pruefe("Mythischer Skin: Wer Stufe 50 im Pass+ schon abgeholt hatte, bekommt ihn nachträglich genau einmal (auch über den Monatswechsel), sonst niemand",
		h1 and h4 and not h2 and not h3 and c1 == 5000 and c2 == 5000 and c3 == 5000 and c4 == 5000, string.format("%s %s %s %s / %d %d %d %d", tostring(h1), tostring(h2), tostring(h3), tostring(h4), c1, c2, c3, c4))
	-- am Monatsende noch offen: Er kommt von selbst, steht beim Namen in der Meldung; wer ihn hat, bekommt die Juwelen
	local function wechsel(hat: boolean): any
		frisch(p, true, 50)
		for n = 1, 49 do p.bp.cp[tostring(n)] = true end
		for n = 1, 50 do p.bp.cf[tostring(n)] = true end
		p.bp.s = "2020-01"
		if hat then p.skins[NR] = true end
		Spielstand.senden(s)
		return p
	end
	local e1 = wechsel(false).skins[NR] == true and p.gems == 10 and p.coins == 5000
	local e2 = wechsel(true).gems == 110 and p.coins == 5000
	pruefe("Mythischer Skin: Am Monatsende kommt er von selbst (oder die 100 Juwelen)", e1 and e2, p.gems)
	geht(s)
	-- beim Spieler: das Ziel steht von Anfang an groß auf der Pass-Seite, die Skins-Seite zeigt ihn gesperrt mit dem Weg dorthin, das Abholen spielt den Film
	local ichP = Spielstand.von(ich)
	local vor = { bp = ichP.bp, skins = ichP.skins, skin = ichP.skin, gems = ichP.gems, coins = ichP.coins }
	local pg: any = ich:FindFirstChild("PlayerGui") or Gui.gui
	local function such(n: string): any
		for _, d in pg:GetDescendants() do if d.Name == n and not rawget(d, "_weg") then return d end end
		return nil
	end
	local function steht(wurzel: any, t: string): boolean
		if not wurzel then return false end
		for _, d in wurzel:GetDescendants() do
			if (d.ClassName == "TextLabel" or d.ClassName == "TextButton") and string.find(d:GetAttribute("TextDe") or d.Text, t, 1, true) then return true end
		end
		return false
	end
	frisch(ichP, false, 1)
	Spielstand.senden(ich)
	Gui.menu(true, "pass")
	M.lauf(0.3)
	local ziel, schiene = such("PassZiel"), such("Lohn_p50")
	pruefe("Pass-Seite: Der mythische Skin steht schon auf Stufe 1 groß obenan und am Ende der Pass+-Reihe", steht(ziel, name) and steht(ziel, "Mythisch") and steht(ziel, "Stufe 1 von 50") and steht(schiene, name))
	Gui.menu(true, "skins")
	M.lauf(0.3)
	local kachelDa = false
	for _, d in pg:GetDescendants() do if d.Name == "Kachel" and steht(d, name) and steht(d, "Pass+ Stufe 50") and steht(d, "Mythisch") then kachelDa = true end end
	pruefe("Skins-Seite: gesperrt mit „Pass+ Stufe 50“, „Mythisch“ steht in der Reihe der Seltenheiten", kachelDa and steht(such("Seltenheiten"), "Mythisch"))
	frisch(ichP, true, 50)
	Spielstand.senden(ich)
	Gui.menu(true, "pass")
	M.lauf(0.3)
	local knopf = such("ZielKnopf")
	Gui.kistenTempo = 0.05
	Gui.klickZeit = -1
	if knopf then knopf.Activated:Fire() end
	M.lauf(0.4)
	local lief = Gui.filmOffen
	M.lauf(3)
	local anlegen = such("Anlegen")
	pruefe("Abholen auf der Pass-Seite: großer Film, danach „Anlegen“; „Aus der Kiste“ bleibt unberührt", ichP.skins[NR] == true and lief == true and anlegen ~= nil and steht(such("KistenFilm"), name) and (Gui.kisteLetzte == nil or Gui.kisteLetzte.art ~= "pass"))
	if anlegen then
		Gui.klickZeit = -1
		anlegen.Activated:Fire()
		M.lauf(0.2)
	end
	pruefe("Film: „Anlegen“ zieht den mythischen Skin an", ichP.skin == 54 and Gui.filmOffen == false, ichP.skin)
	Gui.kistenTempo = 1
	Gui.menu(false)
	for k, v in vor do ichP[k] = v end
	Spielstand.senden(ich)
	M.lauf(0.1)
	M.meta.METH.FireClient = echt
	fehlerZeigen("Mythischer Skin")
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
		and hat(alle(str, "Stufe5")[1], "Skin geschenkt") and not hat(alle(str, "Stufe5")[1], "Coins") and hat(alle(str, "Stufe6")[1], "Coins"), str and #str:GetChildren())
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
		-- Der echte Stand kommt erst mitten im Match an (siehe A2)
		do
			local nachAlt = Spielstand.NACHLADEN
			Spielstand.NACHLADEN = { 1 }
			schickerStand(1192)
			M.ladenFehler = true
			local c = kommt("Umzieher2", 1192, 4.5)
			for _ = 1, 30 do
				if Kampf.von(c) then break end
				M.lauf(0.1)
			end
			local kc = Kampf.von(c)
			if kc and not kc.figur then Kampf.aufstellen(kc, geladen["server/Karten"].startpunkt()) end -- Klassik und Zombies stellen ihn erst zur nächsten Runde auf
			local vorher = traegt(kc and kc.figur)
			M.ladenFehler = false
			M.lauf(2, function()
				if kc then kc.hp, kc.maxHp = 1e6, 1e6 end -- kein Bot erwischt ihn dabei
			end)
			local gleich, schuss = traegt(kc and kc.figur), kc and kc.sf
			if kc then
				Kampf.aufstellen(kc, geladen["server/Karten"].startpunkt()) -- das nächste Leben
			end
			local danach = traegt(kc and kc.figur)
			pruefe("Der echte Stand kommt mitten im Match: Aura und Schussfarbe gelten sofort, Skin und Hut ab dem nächsten Leben",
				vorher == "Skin 0, Hut 0, Aura 0" and gleich == "Skin 0, Hut 0, Aura 5" and schuss == 4 and danach == "Skin 3, Hut 7, Aura 5", vorher .. " → " .. gleich .. ", Schuss " .. tostring(schuss) .. " → " .. danach)
			geht(c)
			Spielstand.NACHLADEN = nachAlt
		end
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
			-- Zombies zählen ein Sechzehntel, Bots tragen keinen Lack
			i0.jeWaffe = {}
			if not gegner.lebt then Kampf.aufstellen(gegner, ort) end
			local botRoh = LackM.TOENE ~= nil and gegner.figur:FindFirstChild("Waffe") ~= nil
			gegner.schutzBis = 0
			gegner.zombie = true
			Kampf.modus = "zm"
			Kampf.schaden(gegner, 1e4, i0, false, nil, { fx = true })
			pruefe("Meisterschaft: Sechzehn Zombies zählen wie ein Gegner", i0.jeWaffe.blaster == 0.0625 and botRoh, i0.jeWaffe.blaster)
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

-- G) R-3.3: Jedes Match und jedes Level bringt etwas, die Aufgaben gehen nicht aus
do
	local FD, MD, Z = F.D, F.MD, geladen["shared/Ziele"]
	local Lohn = geladen["client/Lohn"]
	-- Jede Prüfung für sich: Fehlt am alten Stand eine Funktion, ist nur diese eine rot
	local function probe(name: string, f: () -> (boolean, any))
		local lief, gut, text = pcall(f)
		pruefe(name, lief and gut == true, if lief then tostring(text) else "Fehler: " .. tostring(gut))
	end
	local function still(p: any) -- Erfolge, erste Schritte, Tages- und Wochenaufgaben: alles schon erledigt, damit nur das Geprüfte zahlt
		for _, s in F.SCHRITTE do p.ew[s.id] = true end
		for _, x in ERFOLGE do p.ach[x.id] = true end
		for _, Q in { p.bpq, p.bpw } do
			for _, i in Q.ids do Q.done[tostring(i)] = true end
		end
	end
	local function bisLevel(l: number): number
		local x = 0
		for i = 1, l - 1 do x += R.xpBedarf(i) end
		return x
	end
	local function match(modus: string?, k: number?, d: number?): any
		return { modus = modus or "dm", k = k or 5, d = d or 650, hs = 1, bs = 2, t = 300, tode = 7, sieg = false, online = false, r = 0 }
	end
	local function hutZahl(p: any): number
		local n0 = 0
		for _ in p.huete do n0 += 1 end
		return n0
	end

	local a = kommt("Fluss", 1301)
	local p = Spielstand.von(a)
	probe("Vorschuss: Ein Match ohne Aufstieg bringt einen Teil vom Paket des nächsten Levels, beim Aufstieg kommt genau der Rest", function()
		still(p)
		p.xp = bisLevel(20)
		local summe, ohne, kleinstes, letztes = 0, 0, math.huge, nil :: any
		for _ = 1, 60 do
			letztes = Spielstand.abrechnen(a, match())
			if letztes.levelNach > letztes.levelVor then break end
			summe += letztes.fluss
			ohne += 1
			kleinstes = math.min(kleinstes, letztes.fluss)
		end
		local soll = F.levelLohn(21, FD.ALLEIN).c
		return ohne >= 2 and kleinstes > 0 and letztes.levelNach == 21 and summe + letztes.lohn.c == soll and summe <= (F.LEVEL_PAKET.fest + F.LEVEL_PAKET.je * 21) * 0.4 and p.fl == letztes.fluss,
			ohne .. " Matches mit zusammen " .. summe .. " + Aufstieg " .. letztes.lohn.c .. " = " .. soll
	end)
	probe("Vorschuss und Hüte: Von Level 1 bis 100 ist die Summe der Pakete gleich, die Hüte kommen genau auf ihren Leveln", function()
		still(p)
		p.xp, p.fl, p.huete = 0, 0, {}
		local summe, soll, falsch, spiele = 0, 0, "", 0
		for l = 2, R.MAXLEVEL do soll += F.levelLohn(l, FD.ALLEIN).c end
		while p.xp < R.xpMax() and spiele < 20000 do
			spiele += 1
			local h0 = hutZahl(p)
			local e = Spielstand.abrechnen(a, match("dm", spiele % 13 + 5, spiele % 7 * 300 + 200))
			summe += e.fluss + e.lohn.c
			local h = 0
			for l = e.levelVor + 1, e.levelNach do
				if table.find({ 7, 12, 16, 19, 24, 27, 33, 37 }, l) then h += 1 end
			end
			if hutZahl(p) - h0 ~= h or #e.lohn.huete ~= h then falsch ..= " " .. e.levelNach end
		end
		local oben = Spielstand.abrechnen(a, match())
		return summe == soll and falsch == "" and hutZahl(p) == 8 and p.fl == 0 and oben.fluss == 0, summe .. " von " .. soll .. " Coins, " .. hutZahl(p) .. " Hüte in " .. spiele .. " Matches" .. falsch
	end)
	probe("Geschenkter Hut: einer der drei billigsten, die man nicht hat; wer alle hat, bekommt 15 Juwelen", function()
		still(p)
		local preise = {}
		for i in MD.HUETE do
			if MD.HUT_PREIS[i] then table.insert(preise, MD.HUT_PREIS[i]) end
		end
		table.sort(preise)
		p.huete, p.xp, p.fl = {}, bisLevel(7) - 1, 0
		local e = Spielstand.abrechnen(a, match())
		local hut = e.lohn.huete[1]
		local gut = #e.lohn.huete == 1 and p.huete[tostring(hut)] == true and MD.HUT_PREIS[hut] <= preise[3]
		for i in MD.HUETE do p.huete[tostring(i)] = true end
		p.xp, p.fl = bisLevel(7) - 1, 0
		local e2 = Spielstand.abrechnen(a, match())
		return gut and #e2.lohn.huete == 0 and e2.lohn.g == 15, MD.HUETE[hut].n .. " für " .. MD.HUT_PREIS[hut] .. ", danach " .. e2.lohn.g .. " Juwelen"
	end)
	probe("Alter Stand ohne die neuen Felder: nichts geht verloren, nichts wird nachgezahlt; kaputte Werte werden begrenzt", function()
		local alt = altStand()
		alt.xp, alt.huete, alt.ew = bisLevel(30), { ["1"] = true }, {}
		for _, s in F.SCHRITTE do alt.ew[s.id] = true end
		M.lager["u1302"] = alt
		local b = kommt("Alt", 1302)
		local q = Spielstand.von(b)
		local gut = q.fl == 0 and q.zsa == "" and q.coins == 5000 and q.gems == 4 and q.xp == bisLevel(30) and hutZahl(q) == 1
		geht(b)
		local kaputt = altStand()
		kaputt.xp, kaputt.fl, kaputt.zsa = bisLevel(30), 1e12, "geld"
		M.lager["u1303"] = kaputt
		local c = kommt("Kaputt", 1303)
		local w = Spielstand.von(c)
		local gut2 = w.fl == math.floor((100 + 20 * 31) * 0.4) and w.zsa == ""
		geht(c)
		return gut and gut2, "fl " .. q.fl .. " / " .. w.fl
	end)
	probe("Kurz-Aufgaben: ab dem 2. Match; die siebte und alle weiteren zahlen ein Drittel und keine Pass-Punkte", function()
		local b = kommt("Kurz", 1304)
		local q = Spielstand.von(b)
		Spielstand.senden(b)
		local vorher = q.ka.d
		Spielstand.abrechnen(b, match())
		Spielstand.senden(b)
		local ab2 = vorher == -1 and q.st.matches == 1 and q.ka.d == R.tagNr(M.os.time())
		still(q)
		local texte = {}
		for _, fall in { { 5, 80, F.KURZ_PUNKTE }, { 6, 26, 0 }, { 40, 26, 0 } } do
			q.ka.nr, q.ka.n, q.ka.b = 1, fall[1], q.st[F.KURZ[1].k] - 7
			local c0, tok0 = q.coins, q.bp.tok
			local e = Spielstand.abrechnen(b, match())
			local c, t = q.coins - c0 - e.coins, q.bp.tok - tok0 - e.punkte
			table.insert(texte, c .. " Coins/" .. t .. " Punkte")
			if c ~= fall[2] or t ~= fall[3] or q.ka.n ~= fall[1] + 1 then ab2 = false end
		end
		geht(b)
		return ab2, table.concat(texte, ", ")
	end)
	probe("Tausch: einmal am Tag eine offene Tagesaufgabe gegen eine, die zur gespielten Spielart passt – der Server entscheidet", function()
		local b = kommt("Tausch", 1305)
		local q = Spielstand.von(b)
		q.st.matches = 5
		Spielstand.abrechnen(b, match("bz"))
		q.bpq.ids, q.bpq.done, q.bpq.t = { 1, 10, 18 }, {}, nil -- Zombies-Partie, 40 Zombies, 8 Zombie-Runden
		for _, Q in FD.TAGES do q.bpq.b[Q.k] = q.st[Q.k] or 0 end
		-- Unsinn vom Spielerrechner und eine erledigte Aufgabe ändern nichts
		q.bpq.done["18"] = true
		for _, x in { 0 / 0, 1e300, -1, 3.5, 2, 18, "1", {} } :: { any } do tu(b, "tausch", x) end
		tu(b, "tausch")
		local ruhe = table.concat(q.bpq.ids, ",") == "1,10,18" and not q.bpq.t
		local c0 = q.coins
		tu(b, "tausch", 1)
		local neu1 = q.bpq.ids[1]
		tu(b, "tausch", 10)
		local x = FD.TAGES[neu1 + 1]
		local einmal = q.bpq.ids[2] == 10 and q.bpq.ids[3] == 18 and neu1 ~= 1 and x.t == 0 and F.aufgabePasst(x.k, "bz") and q.coins == c0 and q.bpq.t == true
		-- der Lohn der neuen Aufgabe kommt genau einmal
		for _, y in D.ERFOLGE do q.ach[y.id] = true end
		for _, s in F.SCHRITTE do q.ew[s.id] = true end
		for _, i in q.bpw.ids do q.bpw.done[tostring(i)] = true end
		q.ka.n, q.ka.b = 0, 1e9
		q.bpq.b[x.k] = (q.st[x.k] or 0) - x.v
		local c1 = q.coins
		local e = Spielstand.abrechnen(b, match("bz", 0, 150))
		local lohn = q.coins - c1 - e.coins
		local c2 = q.coins
		local e2 = Spielstand.abrechnen(b, match("bz", 0, 150))
		local genau = lohn == x.c and lohn > 0 and q.coins - c2 == e2.coins
		-- morgen ist der Tausch wieder frei
		M.zeitPlus = TAG
		Spielstand.senden(b)
		local frei = q.bpq.t == nil
		M.zeitPlus = 0
		geht(b)
		return ruhe and einmal and genau and frei, x.n .. ", Lohn " .. lohn .. " / " .. tostring(ruhe) .. tostring(einmal) .. tostring(genau) .. tostring(frei)
	end)
	probe("Tausch: In jeder Spielart gibt es für jede unpassende Aufgabe Ersatz, der dort auch zu schaffen ist", function()
		local b = kommt("Tausch2", 1306)
		local q = Spielstand.von(b)
		q.st.matches = 5
		local falsch, geprueft = "", 0
		for _, modus in { "dm", "tdm", "gg", "bz", "kl", "rk", "zm" } do
			for i, alt in FD.TAGES do
				if alt.k ~= "hardWins" and not F.aufgabePasst(alt.k, modus) then
					q.zsa = modus
					Spielstand.senden(b)
					q.bpq.ids, q.bpq.done, q.bpq.t = { i - 1 }, {}, nil
					for _, Q in FD.TAGES do q.bpq.b[Q.k] = q.st[Q.k] or 0 end
					tu(b, "tausch", i - 1)
					geprueft += 1
					local x = FD.TAGES[q.bpq.ids[1] + 1]
					local passt = x.k == "matches" or x.k == "kills" or x.k == "dmg" or (x.k == "wins" and modus ~= "zm") or F.AUFGABE_ART[x.k] == modus
					if not passt or x.t ~= alt.t then falsch ..= " " .. modus .. ":" .. alt.k end
				end
			end
		end
		geht(b)
		return falsch == "" and geprueft > 60, geprueft .. " Fälle" .. falsch
	end)
	geht(a)
	fehlerZeigen("Vorschuss, Hüte, Aufgaben")

	-- Anzeige
	local pi = Spielstand.von(ich)
	local alt = {}
	for _, k in { "xp", "pr", "coins", "gems", "fl", "zsa", "huete", "skins", "boxes", "st", "ka", "bp", "bpq", "bpw", "ew", "ach", "gt", "sa" } do
		local v = pi[k]
		alt[k] = if type(v) == "table" then table.clone(v) else v
	end
	local function texte(wurzel: any, liste: any)
		for _, d in wurzel:GetDescendants() do
			if not rawget(d, "_weg") and (d.ClassName == "TextLabel" or d.ClassName == "TextButton") then
				local t = d:GetAttribute("TextDe") or d.Text
				if t ~= "" then liste[t] = true end
			end
		end
	end
	local function hat(liste: any, t: string): boolean
		for x in liste do
			if string.find(x, t, 1, true) then return true end
		end
		return false
	end
	local function name(wurzel: any, n0: string): any
		for _, d in wurzel:GetDescendants() do
			if d.Name == n0 and not rawget(d, "_weg") then return d end
		end
		return nil
	end
	local alleTexte: any = {}
	local stand0, echt = Gui.stand, Lohn.stand
	Lohn.stand = function() end -- der echte Server läuft weiter: hier gilt nur der gestellte Stand
	local function tafel(e: any): any
		local gesehen: any = {}
		e.sieg, e.k, e.t = false, 2, 7
		Gui.stand = { phase = "ende", modus = "dm", modusName = "Deathmatch", rest = 12, mitte = { 100, 100 }, tafel = {}, ergebnis = e }
		local fest = Gui.stand
		Lohn.tempo = 0.2
		Lohn.zeigen(e)
		for _ = 1, 300 do
			M.lauf(0.03)
			Gui.stand = fest
			texte(Lohn.schau, gesehen)
			if Lohn.fertig then break end
		end
		for t in gesehen do alleTexte[t] = true end
		return gesehen
	end
	for _, s in F.SCHRITTE do pi.ew[s.id] = true end
	probe("Tafel: meldet neue Blech-Pass-Stufe, neue Geste und Vorschuss; ohne Kiste führt der Knopf zur Pass-Belohnung", function()
		still(pi)
		pi.pr, pi.xp, pi.fl, pi.coins = 0, bisLevel(2) - 1, 0, 1000
		pi.sa = { dm = 5000 } -- keine neue Stufe der Spielart: Mit ihr wäre die Zeile voll und der Vorschuss nur noch „+ 1 mehr“
		pi.gt.d = R.tagNr(M.os.time())
		pi.bp.tok, pi.bp.cf, pi.bp.cp = FD.PASS.punkte - 10, {}, {}
		local e = Spielstand.abrechnen(ich, { modus = "dm", k = 2, d = 250, hs = 0, bs = 1, t = 300, tode = 7, sieg = false, online = false, r = 0 })
		pi.boxes = { b = 0, g = 0, m = 0, t = 0 }
		e.kiste = nil
		Spielstand.senden(ich)
		M.lauf(0.2)
		local t = tafel(e)
		local knopf = name(Lohn.schau, "ZumPass")
		local da = { hat(t, "Blech-Pass: Stufe 1 erreicht"), hat(t, "Neue Geste: Verbeugen"), hat(t, "Geste: Verbeugen"), hat(t, "Unterwegs zu Level 3: +"), knopf ~= nil and hat(t, "Abholen") }
		if knopf then
			Gui.klickZeit = -1
			knopf.Activated:Fire()
			M.lauf(0.1)
		end
		local hin = Gui.reiter == "pass" and Gui.menuOffen
		Gui.menu(false)
		Lohn.zu()
		-- Gegenprobe: ohne Aufstieg und ohne neue Stufe steht nichts davon da
		pi.boxes = { b = 0, g = 0, m = 0, t = 0 }
		pi.xp, pi.fl, pi.bp.cf["1"] = bisLevel(9), 0, true
		local e2 = Spielstand.abrechnen(ich, match())
		pi.boxes = { b = 0, g = 0, m = 0, t = 0 }
		e2.kiste = nil
		Spielstand.senden(ich)
		M.lauf(0.2)
		local t2 = tafel(e2)
		local leer = not hat(t2, "Neue Geste") and not hat(t2, "erreicht") and hat(t2, "Unterwegs zu Level 10: +") and name(Lohn.schau, "ZumPass") == nil
		Lohn.zu()
		return da[1] and da[2] and da[3] and da[4] and da[5] and hin and leer, string.format("%s %s %s %s %s, Seite %s, sonst still: %s", tostring(da[1]), tostring(da[2]), tostring(da[3]), tostring(da[4]), tostring(da[5]), tostring(hin), tostring(leer))
	end)
	probe("Tafel: Der geschenkte Hut hat eine eigene Kachel", function()
		pi.xp, pi.fl, pi.huete = bisLevel(7) - 1, 0, {}
		local e = Spielstand.abrechnen(ich, match())
		Spielstand.senden(ich)
		M.lauf(0.2)
		local hutName = "Hut „" .. MD.HUETE[e.lohn.huete[1]].n .. "“"
		local t = tafel(e)
		Lohn.zu()
		return t[hutName] == true, hutName
	end)
	probe("Level-Straße: zeigt geschenkte Hüte und neue Ränge; das nächste Level nennt den vollen Betrag und dahinter den Vorschuss", function()
		pi.xp, pi.fl, pi.huete = bisLevel(5), 0, {}
		local e = Spielstand.abrechnen(ich, match())
		Spielstand.senden(ich)
		M.lauf(0.1)
		Gui.menu(true, "fortschritt")
		M.lauf(0.2)
		local str = name(ich.PlayerGui, "LevelStrasse")
		local s7, s22, s6 = {}, {}, {}
		texte(name(str, "Stufe7"), s7)
		texte(name(str, "Stufe6"), s6)
		texte(str, alleTexte)
		pi.xp = bisLevel(20)
		Spielstand.senden(ich)
		local stufe22: any = nil
		for _ = 1, 3 do -- geht genau jetzt ein Match zu Ende, springt das Menü auf „Spielen“ zurück: dann noch einmal
			Gui.menu(true, "fortschritt")
			M.lauf(0.2)
			stufe22 = name(ich.PlayerGui, "Stufe22")
			if stufe22 then break end
		end
		texte(stufe22, s22)
		local raenge, da = 0, 0
		for i, x in D.RAENGE do
			if i > 1 and x.l > 6 and x.l <= R.MAXLEVEL then
				raenge += 1
				for _, w in Z.levelPreise(Gui.profil, x.l) do
					if w.art == "rang" and w.n == "Rang: " .. x.n then da += 1 end
				end
			end
		end
		Gui.menu(false)
		local rest = F.punkte(F.levelLohn(6, FD.ALLEIN).c) .. " Coins (" .. e.fluss .. " schon da)"
		return e.fluss > 0 and hat(s7, "Hut geschenkt") and hat(s22, "Rang: Laserlegende") and raenge > 3 and da == raenge and hat(s6, rest), da .. " von " .. raenge .. " Rängen, Level 6: " .. rest
	end)
	probe("Aufgaben-Seite: Die laufende Kurz-Aufgabe steht oben, der Tausch-Knopf tauscht genau einmal", function()
		pi.zsa = "bz"
		pi.st.matches = math.max(5, pi.st.matches)
		pi.ka = { d = R.tagNr(M.os.time()), nr = 1, n = 6, b = pi.st[F.KURZ[1].k] - 2 }
		pi.bpq.ids, pi.bpq.done, pi.bpq.t = { 1, 10, 18 }, {}, nil
		for _, Q in FD.TAGES do pi.bpq.b[Q.k] = pi.st[Q.k] or 0 end
		Spielstand.senden(ich)
		M.lauf(0.1)
		Gui.menu(true, "aufgaben")
		M.lauf(0.2)
		local kurz = name(ich.PlayerGui, "KurzZeile")
		local vor = {}
		texte(kurz, vor)
		local erste = true
		for _, z in kurz.Parent:GetChildren() do
			if z ~= kurz and not rawget(z, "_weg") and type(z.LayoutOrder) == "number" and z.ClassName ~= "UIListLayout" and z.LayoutOrder < kurz.LayoutOrder then erste = false end
		end
		local zeile = name(ich.PlayerGui, "TauschZeile")
		texte(kurz.Parent, alleTexte)
		local HINWEIS = "Tagesaufgaben – neue um 0 Uhr (Weltzeit) · eine pro Tag darfst du gratis tauschen"
		local hinweis = hat(alleTexte, HINWEIS)
		local knopf: any = nil
		for _, d in zeile:GetDescendants() do
			if d.ClassName == "TextButton" then knopf = d end
		end
		for _ = 1, 2 do
			Gui.klickZeit = -1
			knopf.Activated:Fire()
		end
		M.lauf(0.2)
		local geaendert = 0
		for i, x in { 1, 10, 18 } do
			if pi.bpq.ids[i] ~= x then geaendert += 1 end
		end
		local weg = name(ich.PlayerGui, "TauschZeile") == nil
		-- Der Hinweis steht in der Überschrift, nicht auf dem Knopf – und nur, solange der Tausch frei ist
		local danach = {}
		texte(name(ich.PlayerGui, "KurzZeile").Parent, danach)
		hinweis = hinweis and (knopf:GetAttribute("TextDe") or knopf.Text) == "Tauschen" and not hat(danach, "gratis tauschen") and hat(danach, "Tagesaufgaben – neue um 0 Uhr (Weltzeit)")
		Gui.menu(false)
		return hinweis and erste and hat(vor, "Zusatz-Aufgabe") and hat(vor, "26 Coins") and hat(vor, "2 / 8") and geaendert == 1 and weg, "Hinweis " .. tostring(hinweis) .. ", " .. tostring(erste) .. ", getauscht " .. geaendert .. ", Knopf weg " .. tostring(weg)
	end)
	probe("Start-Karte: Nach sechs Kurz-Aufgaben steht dort die offene Tages- oder Wochenaufgabe, nie „alles geschafft“", function()
		local ziel, art = Einstieg.ziel(Gui.profil)
		local offen = false
		for _, x in Gui.profil.aufgaben do
			if x.n == ziel and not x.fertig then offen = true end
		end
		local rahmen = M.inst("Frame", "Probe") -- nur die Karte: Je nach Zufall läuft auf dem Server gerade ein Match, dann steht sie nicht im Menü
		Gui.startKarte(rahmen, 1)
		local t = {}
		texte(rahmen, t)
		for x in t do alleTexte[x] = true end
		-- alle Tages- und Wochenaufgaben geschafft: dann die Zusatz-Aufgabe
		still(pi)
		Spielstand.senden(ich)
		M.lauf(0.1)
		local z2, art2 = Einstieg.ziel(Gui.profil)
		return offen and (art == "Tagesaufgabe" or art == "Wochenaufgabe") and hat(t, "Nächstes Ziel: " .. tostring(ziel)) and not hat(t, "alles geschafft") and z2 == F.KURZ[1].n and art2 == "Zusatz-Aufgabe", tostring(ziel) .. " (" .. tostring(art) .. "), danach " .. tostring(z2)
	end)
	probe("Im Match: je 100 Schaden und je Minute eine Zeile mit XP – nicht im Raketenkrieg und nicht gegen Zombies", function()
		local function lauf(modus: string): string
			echt({ phase = "pause", modus = modus, rest = 1, tafel = {} }, { phase = "pause", modus = modus, rest = 1, tafel = {} })
			local st = { phase = "spiel", modus = modus, modusName = modus, runde = 0, rest = 100, tafel = {} }
			echt({ phase = "pause", modus = modus, rest = 1, tafel = {} }, st)
			table.clear(Lohn.letzte)
			Lohn.live.seit -= 61
			echt(st, st) -- noch ohne Beteiligung: keine Zeile
			local ohne = #Lohn.letzte
			for _, d in { 60, 30, 20, 0 / 0, -50, 250 } do Lohn.treffer(d) end
			Lohn.live.k = 1
			echt(st, st)
			echt(st, st)
			local s = ohne .. ": " .. table.concat(Lohn.letzte, ", ")
			echt(st, { phase = "pause", modus = modus, rest = 1, tafel = {} })
			return s
		end
		-- Der Server schreibt die Zahl der Menschen an den Spieler; jeder weitere bringt bei Zombies 10 % mehr XP
		local menschen = ich:GetAttribute("Menschen")
		ich:SetAttribute("Menschen", 1)
		local dm, rk, zm = lauf("dm"), lauf("rk"), lauf("zm")
		ich:SetAttribute("Menschen", 2)
		local zm2 = lauf("zm")
		ich:SetAttribute("Menschen", menschen)
		for _, t in { "+8 XP Schaden", "+12 XP Einsatz" } do alleTexte[t] = true end
		return dm == "0: +8 XP Schaden, +16 XP Schaden, +12 XP Einsatz" and rk == "0: +14 XP Einsatz" and zm == "0: +12 XP Einsatz" and zm2 == "0: +13 XP Einsatz", dm .. " | " .. rk .. " | " .. zm .. " | zu zweit " .. zm2
	end)
	probe("Im Match: Wer untätig in der Lobby wartet, sammelt keine Einsatzzeit; ist er zurück, läuft die Uhr dort weiter, wo sie stand", function()
		local st = { phase = "spiel", modus = "dm", modusName = "dm", runde = 0, rest = 100, tafel = {} }
		local weg: any = table.clone(st)
		weg.untaetig = true
		echt({ phase = "pause", modus = "dm", rest = 1, tafel = {} }, st)
		table.clear(Lohn.letzte)
		Lohn.live.k = 1
		Lohn.live.seit -= 58.5
		local l = Lohn.live
		for _ = 1, 6 do -- 3 s in der Lobby: Mit der eigenen Uhr wären es 61,5 s
			M.lauf(0.5)
			Lohn.live = l -- ein Profil vom echten Server räumt das gestellte Match sonst weg
			echt(st, weg)
		end
		local gewartet = #Lohn.letzte
		for _ = 1, 2 do
			M.lauf(0.5)
			Lohn.live = l
			echt(st, st)
		end
		local zuFrueh = #Lohn.letzte -- 59,5 s im Spiel
		M.lauf(0.7)
		Lohn.live = l
		echt(st, st)
		local danach = table.concat(Lohn.letzte, ", ")
		echt(st, { phase = "pause", modus = "dm", rest = 1, tafel = {} })
		return gewartet == 0 and zuFrueh == 0 and danach == "+12 XP Einsatz", gewartet .. " / " .. zuFrueh .. " / " .. danach
	end)
	probe("Im Match: Im Raketenkrieg reichen 50 Schaden am Kern für die Einsatzzeit – ein Abschuss muss nicht sein, und der XP-Balken zählt sie mit", function()
		local st = { phase = "spiel", modus = "rk", modusName = "rk", runde = 0, rest = 100, tafel = {} }
		echt({ phase = "pause", modus = "rk", rest = 1, tafel = {} }, st)
		table.clear(Lohn.letzte)
		Lohn.live.seit -= 61
		Lohn.treffer(0)
		Lohn.treffer(0 / 0)
		echt(st, st)
		local ohne = #Lohn.letzte
		-- 40 Schaden am Kern und eine angekratzte Mauer wertet der Server noch nicht; ab 50 zählt die Zeit – in der Zeile und im XP-Balken
		Lohn.treffer(40, { ziel = "kern" })
		Lohn.treffer(300, { ziel = "bau", tot = false })
		echt(st, st)
		local wenig, balken0 = #Lohn.letzte, Lohn.vorschauXp()
		Lohn.treffer(10, { ziel = "kern" })
		echt(st, st)
		echt(st, st)
		local mit, xp, balken = table.concat(Lohn.letzte, ", "), Lohn.live.d, Lohn.vorschauXp()
		echt(st, { phase = "pause", modus = "rk", rest = 1, tafel = {} })
		return ohne == 0 and wenig == 0 and balken0 == 0 and mit == "+14 XP Einsatz" and balken >= 14 and xp == 0, ohne .. "/" .. wenig .. ": " .. mit .. ", Balken " .. balken0 .. " → " .. balken
	end)
	probe("Im Match: Ab der siebten heißt die kurze Aufgabe auch in der Einblendung „Zusatz-Aufgabe“", function()
		local function kopf(geschafft: number): string
			still(pi)
			pi.st.matches = math.max(5, pi.st.matches)
			pi.ka = { d = R.tagNr(M.os.time()), nr = 1, n = geschafft, b = pi.st[F.KURZ[1].k] - 2 }
			Spielstand.senden(ich)
			for _ = 1, 60 do -- erst die Einblendungen der Prüfungen davor zu Ende laufen lassen
				M.lauf(0.2)
				if not Lohn.tafel.Visible then break end
			end
			local st = { phase = "spiel", modus = "dm", modusName = "dm", runde = 0, rest = 100, tafel = {} }
			echt({ phase = "pause", modus = "dm", rest = 1, tafel = {} }, st)
			Lohn.live.k = 1
			echt(st, st)
			M.lauf(0.1)
			local t = Lohn.tafelKopf:GetAttribute("TextDe") or Lohn.tafelKopf.Text
			alleTexte[t] = true
			echt(st, { phase = "pause", modus = "dm", rest = 1, tafel = {} })
			return t
		end
		local a, b = kopf(5), kopf(6)
		return a == "Kurz-Aufgabe 3/8" and b == "Zusatz-Aufgabe 3/8", a .. " / " .. b
	end)
	probe("Level-Straße: Der Betrag schrumpft nicht mit dem Vorschuss, und unter einem Level stehen höchstens drei weitere Dinge – die Coins fallen zuerst weg", function()
		local q = { level = 20, pr = 0, fl = 0, skins = {}, huete = {} }
		local ohne, bringt = Z.levelBringt(q, 21), {}
		for _, fl in { 60, 180 } do
			q.fl = fl
			table.insert(bringt, Z.levelBringt(q, 21))
		end
		local karte = Z.levelPreise(q, 21)
		local voll = ohne == "bringt 546 Coins" and bringt[1] == "bringt 546 Coins (60 schon da)" and bringt[2] == "bringt 546 Coins (180 schon da)" and karte[#karte].n == "546 Coins (180 schon da)" and Z.levelBringt(q, 22) == "bringt den Rang „Laserlegende“"
		pi.xp, pi.pr, pi.fl = 0, 0, 0
		Spielstand.senden(ich)
		Gui.menu(true, "fortschritt")
		M.lauf(0.2)
		local str = name(ich.PlayerGui, "LevelStrasse")
		local viele, falsch = 0, ""
		for lv = 2, R.MAXLEVEL - 1 do
			local stufe = name(str, "Stufe" .. lv)
			local preise = Z.levelPreise(Gui.profil, lv)
			if stufe and #preise > 4 then
				local t = {}
				texte(stufe, t)
				viele += 1
				for x in t do
					if string.sub(x, 1, 2) == "+ " and (#string.split(x, ", ") > 3 or string.find(x, "Coins", 1, true)) then falsch ..= " " .. lv .. ": " .. x end
				end
			end
		end
		Gui.menu(false)
		return voll and viele > 0 and falsch == "", tostring(voll) .. ", " .. viele .. " volle Level" .. falsch
	end)
	probe("Englisch: Von den neuen Texten bleibt nichts deutsch", function()
		for _, t in { "Getauscht! Neue Aufgabe: " .. FD.TAGES[8].n, "Heute hast du schon getauscht. Morgen geht es wieder.", "Diese Aufgabe lässt sich nicht tauschen.", "Level 7: 15 Juwelen (du hast schon alle Hüte)", "schenkt dir einen Hut", "bringt den Rang „Laserlegende“",
			"Spiel ein Match – danach gibt es neue Ziele.", "Level 7: Hut „" .. MD.HUETE[1].n .. "“ geschenkt" } do alleTexte[t] = true end
		local vor = Sprache.sprache
		Sprache.sprache = "en"
		local zahl, fund = 0, ""
		for t in alleTexte do
			local en = Sprache.t(t)
			zahl += 1
			for w in string.gmatch(en, "[A-Za-z\128-\255]+") do
				if string.find(w, "\195[\164\182\188\159\132\150\156]") or table.find({ "der", "die", "das", "und", "ist", "für", "von", "zu", "Aufgabe", "Stufe", "erreicht", "Geste", "Hut", "Rang", "Unterwegs", "Einsatz", "Schaden", "Tauschen", "Belohnung", "Kiste", "bringt", "geschenkt", "Abholen", "heute" }, w) then
					fund ..= en .. " | "
					break
				end
			end
		end
		Sprache.sprache = vor
		return fund == "" and zahl > 60 and alleTexte["Tauschen"] == true, zahl .. " Texte  " .. fund
	end)
	Lohn.zu()
	Lohn.tempo = 1
	Lohn.stand = echt
	Lohn.stand({ phase = "spiel", modus = "dm", rest = 1, tafel = {} }, { phase = "pause", modus = "dm", rest = 10, tafel = {} })
	Gui.stand = stand0
	Gui.menu(false)
	for k, v in alt do pi[k] = v end
	Spielstand.senden(ich)
	fehlerZeigen("Anzeige der neuen Belohnungen")
end

-- G) Erfolge in feinen Stufen und Meisterschaft je Spielart: Der Server zählt und zahlt, jede Stufe genau einmal; alte Stände ohne Verlust und ohne Flut
do
	local Z, Lohn, Rang = geladen["shared/Ziele"], geladen["client/Lohn"], geladen["client/Rang"]
	-- Am Stand vor dieser Neuerung fehlen die Tabellen: Dann ist die Prüfung rot, statt den ganzen Lauf abzubrechen
	local function probe(name: string, f: () -> (any, any?))
		local gut, b, mehr = pcall(f)
		pruefe(name, gut and b, if gut then mehr else string.sub(tostring(b), -160))
	end
	local function anz(t: any): number
		local z = 0
		for _ in t do z += 1 end
		return z
	end
	local function kisten(p: any): string return p.boxes.b .. "/" .. p.boxes.g .. "/" .. p.boxes.m .. "/" .. p.boxes.t end
	local function stand(id: number, was: any?): any
		local x = altStand()
		for k, v in was or {} do x[k] = v end
		M.lager["u" .. id] = x
		return kommt("Stufe" .. id, id)
	end
	local function ruhig(p: any) -- alles, was am Matchende sonst noch zahlt, gilt als erledigt
		for _, q in { p.bpq, p.bpw } do
			for _, i in q.ids do q.done[tostring(i)] = true end
		end
		for _, s in F.SCHRITTE do p.ew[s.id] = true end
		p.ka.n, p.ka.d, p.ka.b = F.KURZ_MAX, R.tagNr(M.os.time()), 1e9 -- auch die Zusatz-Aufgabe bleibt bei 0
		p.es = R.tagNr(M.os.time())
	end
	local function match(was: any): any
		local e = table.clone(MATCH)
		for k, v in was do e[k] = v end
		return e
	end

	probe("Feine Erfolgs-Stufen: alle 40 alten mit Kennung und Lohn (nur drei Zombie-Ziele anders: 20, 30, 50), 33 neue dazwischen, je Familie steigen Ziel und Lohn, kein Name doppelt", function()
		local da, namen, gut = {}, {}, #F.ALLE_ERFOLGE == #D.ERFOLGE + 33
		for _, fam in F.ERFOLG_FAMILIE do
			local vor: any = nil
			for _, a in F.ERFOLG_STUFEN[fam.k] do
				if da[a.id] or namen[a.n] or (vor and (a.v <= vor.v or a.c < vor.c)) then gut = false end
				da[a.id], namen[a.n], vor = a, true, a
			end
		end
		for _, a in D.ERFOLGE do
			local b = da[a.id]
			local ziel = ({ zmBest_15 = 20, zmBest_20 = 30, zmBest_30 = 50 } :: any)[a.id] or a.v
			if not b or b.v ~= ziel or b.c ~= a.c or b.g ~= a.g or b.k ~= a.k then gut = false end
		end
		return gut and anz(da) == #F.ALLE_ERFOLGE, #F.ALLE_ERFOLGE
	end)

	probe("Alter Stand: längst übertroffene neue Stufen sind abgehakt, ohne Coins; die nächste zahlt beim nächsten Match genau ihren Lohn, danach nie wieder", function()
		local s = stand(1301) -- 40 Abschüsse, 2 Siege, 5 Matches, 1 Kopfschuss, 900 Schaden, Serie 3
		local p = Spielstand.von(s)
		local still = p.coins == 5000 and p.gems == 4 and p.xp == 1000 and p.ach.kills_10 and p.ach.kills_25 and p.ach.matches_5 and p.ach.bestS_3 and not p.ach.kills_50 and not p.ach.wins_3 and not p.ach.dmg_1000 and next(p.sa) == nil
		ruhig(p)
		local c0 = p.coins
		local a = Spielstand.abrechnen(s, match({ k = 10, d = 50, hs = 0, bs = 1, jeWaffe = {} }))
		local mehr = p.coins - c0 - a.coins
		local zeile = table.find(a.extras, "Erfolg: " .. F.ERFOLG_STUFEN.kills[4].n .. "  (+50 Coins)") ~= nil
		local c1 = p.coins
		local b = Spielstand.abrechnen(s, match({ k = 1, d = 10, hs = 0, bs = 1, jeWaffe = {} }))
		local rest = p.coins - c1 - b.coins
		geht(s)
		return still and mehr == 50 and zeile and rest == 0 and M.lager["u1301"].ach.kills_50 == true, tostring(still) .. " / +" .. mehr .. " / dann +" .. rest
	end)

	probe("Neuer Stand geladen: Eine erreichte, noch nicht bezahlte Stufe geht beim Laden nicht verloren; mehrere Erfolge stehen zusammen in einer Zeile mit der Summe", function()
		local s = stand(1302, { ev = 1, sa = {} }) -- schon mit den feinen Stufen gespeichert: nichts wird still abgehakt
		local p = Spielstand.von(s)
		local offen = not p.ach.kills_10 and not p.ach.kills_25
		ruhig(p)
		local c0 = p.coins
		local a = Spielstand.abrechnen(s, match({ k = 1, d = 10, hs = 0, bs = 1, jeWaffe = {} }))
		local mehr, zeilen = p.coins - c0 - a.coins, 0
		for _, t in a.extras do
			if t == "4 Erfolge geschafft  (+140 Coins)" then zeilen += 1 end
		end
		geht(s)
		-- 10 + 25 Abschüsse = 70, 5 Matches = 30, Serie 3 = 40: vier Stufen, mehr als zwei Namen – darum nur die Zahl
		return offen and mehr == 140 and zeilen == 1, "+" .. mehr .. " Coins: " .. table.concat(a.extras, " | ")
	end)

	probe("Meisterschaft je Spielart: Ein Match zählt nach Medaille, Sieg und Minuten; Blitz und Gun Game steigen je Minute gleich schnell", function()
		local gut = F.spielartPunkte(1, false, 180) == 3 and F.spielartPunkte(1, true, 180) == 9 and F.spielartPunkte(4, true, 480) == 48 and F.spielartPunkte(2, false, 180) / 3 == F.spielartPunkte(2, false, 480) / 8 and F.spielartPunkte(4, false, 9e9) == 80
		local s = kommt("Punkte", 1303)
		local p = Spielstand.von(s)
		local a = Spielstand.abrechnen(s, match({ modus = "bz", t = 180, sieg = true }))
		local soll = (a.medaille + 2) * 3
		gut = gut and p.sa.bz == soll and anz(p.sa) == 1
		-- zu kurz oder ohne Beteiligung: kein Punkt
		Spielstand.abrechnen(s, match({ modus = "bz", t = 20 }))
		Spielstand.abrechnen(s, match({ modus = "bz", k = 0, d = 0, hs = 0 }))
		geht(s)
		return gut and p.sa.bz == soll, p.sa.bz .. " Punkte"
	end)

	local function leiter(id: number, xp: number, soll: number, achte: string): (boolean, string)
		local s = kommt("Leiter" .. id, id)
		local p = Spielstand.von(s)
		local vorKiste = F.matchKiste
		F.matchKiste = function() return nil end
		p.st.matches = 1
		for _, x in ERFOLGE do p.ach[x.id] = true end
		p.boxes = { b = 0, g = 0, m = 0, t = 0 }
		local summe, zeilen, matches, kb, kg, richtig = 0, {}, 0, nil, nil, true
		while (p.sa.gg or 0) < 1200 and matches < 200 do
			ruhig(p)
			p.xp = xp -- immer am selben Level: So zahlt hier kein Aufstieg mit
			matches += 1
			local c0 = p.coins
			local a = Spielstand.abrechnen(s, match({ modus = "gg", t = 480, sieg = true, jeWaffe = {} }))
			local grund = p.coins - c0
			if a.spielart.c > 0 then
				-- dasselbe Match ohne neue Stufe: Der Unterschied ist genau die Belohnung
				local sa0, c1 = p.sa.gg, p.coins
				p.sa.gg = 5000
				p.xp = xp
				Spielstand.abrechnen(s, match({ modus = "gg", t = 480, sieg = true, jeWaffe = {} }))
				if grund - (p.coins - c1) ~= a.spielart.c then richtig = false end
				p.sa.gg = sa0
			end
			summe += a.spielart.c
			for _, z in a.spielart.zeilen do table.insert(zeilen, z) end
			if p.boxes.b == 1 and not kb then kb = F.spielartStufe(p.sa.gg) end
			if p.boxes.g == 1 and not kg then kg = F.spielartStufe(p.sa.gg) end
		end
		F.matchKiste = vorKiste
		local kk = kisten(p)
		geht(s)
		return richtig and summe == soll and #zeilen == 10 and kk == "1/1/0/0" and kb == 4 and kg == 8 and string.find(zeilen[8], "Gun Game: Stufe 8 erreicht  (+" .. achte .. " Coins + Große Kiste)", 1, true) ~= nil,
			summe .. " Coins, " .. #zeilen .. " Zeilen, Kisten " .. kk .. ", nach " .. matches .. " Matches, " .. tostring(richtig)
	end
	probe("Meisterschaft je Spielart: Von Stufe 0 bis 10 zahlt jede Stufe genau einmal – 2.790 Coins, eine Blechkiste (Stufe 4), eine Große Kiste (Stufe 8), keine Mega-Kiste", function()
		return leiter(1304, R.xpMax() - 9000, 2790, "400") -- Level 99
	end)
	probe("Meisterschaft je Spielart: Auf dem Höchstlevel zahlt jede Stufe ein Drittel – zusammen 927 Coins, die Kisten bleiben", function()
		return leiter(1311, R.xpMax(), 927, "133")
	end)
	probe("Abzeichen: Unbekannte Schlüssel im Stand zählen nicht, nur die sieben Spielarten", function()
		local s = stand(1309, { sa = { dm = 80, zm = 21, geheim = 5000, DM = 900 } })
		Spielstand.senden(s)
		local m = s:GetAttribute("Meister")
		geht(s)
		return m == 4 and F.spielartBeste({ geheim = 1e9 }) == 0 and F.spielartBeste({ rk = 1000 }) == 10, "Stufe " .. tostring(m)
	end)

	probe("Meisterschaft je Spielart: steht im Spielstand, übersteht Prestige und Neuladen ohne zweite Belohnung; kaputte Werte werden repariert", function()
		local s = stand(1305, { sa = { dm = 41, tdm = 0 / 0, gg = "viel", bz = -7, kl = 12.6, zm = math.huge } })
		local p = Spielstand.von(s)
		local ganz = p.sa.dm == 41 and p.sa.tdm == 0 and p.sa.gg == 0 and p.sa.bz == 0 and p.sa.kl == 12 and p.sa.zm == 0 and p.coins == 5000
		p.xp = R.xpMax()
		tu(s, "prestige")
		local bleibt = p.pr == 1 and p.sa.dm == 41
		geht(s)
		local s2 = kommt("Stufe1305", 1305)
		local p2 = Spielstand.von(s2)
		local a = Spielstand.abrechnen(s2, match({ modus = "dm", t = 60, k = 1, d = 10 }))
		geht(s2)
		local kaputt = stand(1306, { sa = "nichts", ev = "x" })
		local leer = type(Spielstand.von(kaputt).sa) == "table" and next(Spielstand.von(kaputt).sa) == nil
		geht(kaputt)
		return ganz and bleibt and a.spielart.vor == 41 and a.spielart.c == 0 and #a.spielart.zeilen == 0 and p2.sa.dm > 41 and leer, tostring(ganz) .. " / " .. tostring(bleibt) .. " / " .. tostring(leer)
	end)

	probe("Laden misslungen: Die Punkte der Spielart kommen beim Nachtragen genau einmal auf den echten Stand", function()
		local nachAlt = Spielstand.NACHLADEN
		Spielstand.NACHLADEN = { 1 }
		local x = altStand()
		x.sa = { dm = 19 }
		M.lager["u1307"] = x
		M.ladenFehler = true
		local s = kommt("Spaet", 1307, 5)
		local a = Spielstand.abrechnen(s, match({ t = 240 }))
		M.ladenFehler = false
		M.lauf(1.3)
		local p = Spielstand.von(s)
		local ist = p.sa.dm
		geht(s)
		Spielstand.NACHLADEN = nachAlt
		return ist == 19 + a.spielart.plus and M.lager["u1307"].sa.dm == ist, "19 + " .. a.spielart.plus .. " = " .. tostring(ist)
	end)

	probe("Abzeichen: Die höchste Stufe schwebt als Blechschädel mit Zahl über dem Namen, ohne Stufe ist dort nichts", function()
		local s = stand(1308)
		local p = Spielstand.von(s)
		local ohne = s:GetAttribute("Meister")
		p.sa = { dm = 80, zm = 21 }
		Spielstand.senden(s)
		local mit = s:GetAttribute("Meister")
		local t, zahl, schaedel, weg = "", "", false, false
		local figur = M.inst("Model", "Stufe1308")
		M.inst("Part", "HumanoidRootPart").Parent = figur
		M.inst("Humanoid", "Humanoid").Parent = figur
		figur.Parent = workspace
		s.Character = figur
		M.lauf(1.2)
		local b = figur:FindFirstChild("Rangschild")
		local k = b and b:FindFirstChild("Meister")
		if b then t = b.Rang.Text end
		if k then zahl, schaedel = k.Zahl.Text, k:FindFirstChild("Wert_schaedel", true) ~= nil end
		s:SetAttribute("Meister", 0)
		M.lauf(1.2)
		if b then weg = b:FindFirstChild("Meister") == nil end
		s.Character = nil
		figur:Destroy()
		geht(s)
		return ohne == 0 and mit == 4 and Rang ~= nil and string.sub(t, 1, 3) == "Lv " and zahl == "4" and schaedel and weg, tostring(ohne) .. " → " .. tostring(mit) .. ", Schild „" .. t .. "“, Stufe „" .. zahl .. "“"
	end)

	-- ---------- Anzeige ----------
	local p = Spielstand.von(ich)
	local alt = { ach = p.ach, sa = p.sa, st = p.st, xp = p.xp, pr = p.pr }
	local function finde(wurzel: any, name: string): { any }
		local l = {}
		for _, d in wurzel:GetDescendants() do
			if d.Name == name and not rawget(d, "_weg") then table.insert(l, d) end
		end
		return l
	end
	local function texte(wurzel: any): string
		local l = {}
		for _, d in wurzel:GetDescendants() do
			if not rawget(d, "_weg") and (d.ClassName == "TextLabel" or d.ClassName == "TextButton") then table.insert(l, d:GetAttribute("TextDe") or d.Text) end
		end
		return table.concat(l, " | ")
	end
	local pg = ich.PlayerGui
	probe("Profil: sieben Spielarten mit Stufe, Balken und nächster Belohnung; volle Leiter ist grün abgehakt", function()
		p.sa = { dm = 21, gg = 1000 }
		Spielstand.senden(ich)
		Gui.menu(true, "fortschritt")
		M.lauf(0.2)
		local block = finde(pg, "Spielarten")[1]
		local zahl = 0
		for _, x in F.SPIELARTEN do zahl += #finde(block, "Weg_" .. x.id) end
		local dm, gg, tdm = finde(block, "Weg_dm")[1], finde(block, "Weg_gg")[1], finde(block, "Weg_tdm")[1]
		local td, tg, tt = texte(dm), texte(gg), texte(tdm)
		local f = finde(dm, "Fuellung")[1]
		return zahl == 7 and string.find(td, "Deathmatch | Stufe 2 von 10 | Noch 19 Punkte bis Stufe 3 | 21 / 40 Punkte | +60 Coins", 1, true) ~= nil and math.abs(f.Size.X.Scale - 21 / 40) < 0.001
			and string.find(tg, "Stufe 10 von 10 | Alle Stufen geschafft!", 1, true) ~= nil and string.find(tt, "Stufe 0 von 10", 1, true) ~= nil, zahl .. " Karten: " .. td
	end)
	probe("Höchstlevel: Die Karte im Profil, das Ziel am Matchende und die Gutschrift nennen dieselbe Zahl – ein Drittel", function()
		p.xp, p.sa = R.xpMax(), { dm = 39 }
		Spielstand.senden(ich)
		Gui.menu(true, "fortschritt")
		M.lauf(0.2)
		local karte = texte(finde(finde(pg, "Spielarten")[1], "Weg_dm")[1])
		local nah = ""
		for _, x in Z.nahe({ level = R.MAXLEVEL, need = 0, cur = 0, pr = 5, coins = 0, aufgaben = {} }, { spielart = { id = "dm", n = "Deathmatch", plus = 10, vor = 29, nach = 39, c = 0, zeilen = {} } }) do nah = x.text end
		local s = stand(1310, { sa = { dm = 39 }, xp = R.xpMax() })
		local a = Spielstand.abrechnen(s, match({ t = 240 }))
		geht(s)
		return string.find(karte, "39 / 40 Punkte | +20 Coins", 1, true) ~= nil and nah == "Noch 1 Punkt in Deathmatch · 20 Coins" and a.spielart.c == 20 and a.spielart.zeilen[1] == "Deathmatch: Stufe 3 erreicht  (+20 Coins)",
			karte .. " // " .. nah .. " // " .. tostring(a.spielart.zeilen[1])
	end)
	probe("Profil: Erfolge zeigen je Familie nur die nächste offene Stufe; ganze Familien stehen am Ende, darunter die Zahl der geschafften", function()
		p.st = table.clone(p.st)
		p.st.kills, p.st.matches, p.st.kisten = 120, 7, 3
		p.ach = {}
		for _, a in F.ERFOLG_STUFEN.kills do
			if a.v <= 100 then p.ach[a.id] = true end
		end
		for _, a in F.ERFOLG_STUFEN.hs do p.ach[a.id] = true end
		Spielstand.senden(ich)
		Gui.menu(true, "fortschritt")
		M.lauf(0.2)
		local block = finde(pg, "Erfolge")[1]
		local zahl, letzte, letzteId = 0, -1, ""
		for _, fam in F.ERFOLG_FAMILIE do
			local k = finde(block, "Weg_" .. fam.k)
			zahl += #k
			if k[1].LayoutOrder > letzte then letzte, letzteId = k[1].LayoutOrder, fam.k end
		end
		local tk, th = texte(finde(block, "Weg_kills")[1]), texte(finde(block, "Weg_hs")[1])
		local z = finde(pg, "ErfolgeZahl")[1]
		local zt = z:GetAttribute("TextDe") or z.Text
		return zahl == #F.ERFOLG_FAMILIE and letzteId == "hs" and string.find(tk, "Abschüsse | Stufe 6 von 12 | 250 Abschüsse | 120 / 250 | +120 Coins", 1, true) ~= nil and string.find(th, "Geschafft", 1, true) ~= nil
			and zt == "Geschafft: " .. (5 + #F.ERFOLG_STUFEN.hs) .. " von " .. #F.ALLE_ERFOLGE .. " Erfolgen", tk .. " // " .. zt
	end)
	-- Belohnungstafel und Ziele
	local function lohnEnde(was: any): any
		local e = { teile = { { "Abschüsse ×6", 150 } }, xp = 150, coins = 400, zaehlt = true, medaille = 2, punkte = 90, levelVor = 4, levelNach = 4, sieg = false, k = 6, t = 2, aufgaben = {}, extras = { "Glock: Bronze-Lack  (+150 Coins)" }, waffen = {} } :: any
		for k, v in was do e[k] = v end
		return e
	end
	local function kurzFamilie() -- Erfolg fast geschafft: 9 von 10 Kopfschüssen, alles andere weit weg
		p.st = table.clone(p.st)
		for _, fam in F.ERFOLG_FAMILIE do p.st[fam.k] = 0 end
		p.st.hs, p.st.matches = 9, 6
		p.ach = {}
		for _, a in F.ALLE_ERFOLGE do
			if a.k ~= "hs" or a.v < 10 then p.ach[a.id] = true end
		end
		p.xp, p.pr = 0, 0
		Spielstand.senden(ich)
		M.lauf(0.1)
	end
	probe("Ziele: Ein fast geschaffter Erfolg und die nächste Stufe der gespielten Spielart stehen unter „Das schaffst du als Nächstes“ – die Spielart mit Namen und nie als „Gleich geschafft!“; der Erfolg auch als „Fast geschafft“", function()
		kurzFamilie()
		local e = lohnEnde({ xp = 10, punkte = 1, coins = 1, k = 0, spielart = { id = "dm", n = "Deathmatch", plus = 10, vor = 25, nach = 35, c = 0, zeilen = {} } })
		local da: any = {}
		for _, x in Z.nahe(profilLetzt, e) do da[x.art] = x end
		local fern = table.clone(profilLetzt)
		fern.st = table.clone(fern.st)
		fern.st.hs = 6 -- nur 60 %: noch kein Ziel am Matchende
		local zuFrueh = false
		for _, x in Z.nahe(fern, e) do
			if x.art == "erfolg" then zuFrueh = true end
		end
		local fast = Z.fast(profilLetzt)
		return da.erfolg and da.erfolg.titel == "Erfolg: 10 Kopfschüsse" and da.erfolg.wohin == "fortschritt" and da.spielart and da.spielart.titel == "Deathmatch: Stufe 3" and da.spielart.matches == 1.5 and da.spielart.text == "Noch 5 Punkte in Deathmatch · 60 Coins" and not zuFrueh and string.find(fast, "10 Kopfschüsse  (9 / 10", 1, true) ~= nil, tostring(fast) .. " / " .. tostring(da.spielart and da.spielart.text)
	end)
	local function mehrZeile(e: any): string
		local gui0, echt = Gui.stand, Lohn.stand
		Lohn.stand = function() end
		local st = { phase = "ende", modus = "gg", modusName = "Gun Game", rest = 12, tafel = {}, mitte = { 100, 100 }, ergebnis = e }
		Gui.stand, Lohn.tempo = st, 0.2
		Lohn.zeigen(e)
		for _ = 1, 200 do
			M.lauf(0.02)
			Gui.stand = st
			if Lohn.fertig then break end
		end
		local m = finde(Lohn.schau, "Mehr")[1]
		local t = m and (m:GetAttribute("TextDe") or m.Text) or ""
		Lohn.zu()
		Lohn.tempo, Lohn.stand, Gui.stand = 1, echt, gui0
		return t
	end
	probe("Belohnungstafel: Neue Stufen der Spielart stehen in eigenen Zeilen über den übrigen Meldungen – höchstens zwei, die höchsten", function()
		local e = lohnEnde({ spielart = { id = "gg", n = "Gun Game", plus = 40, vor = 0, nach = 40, c = 150, zeilen = { "Gun Game: Stufe 1 erreicht  (+40 Coins)", "Gun Game: Stufe 2 erreicht  (+50 Coins)", "Gun Game: Stufe 3 erreicht  (+60 Coins)" } } })
		local zeilen = string.split(mehrZeile(e), "\n")
		return #zeilen == 3 and string.find(zeilen[1], "Gun Game: Stufe 2 erreicht", 1, true) ~= nil and string.find(zeilen[2], "Stufe 3 erreicht", 1, true) ~= nil and string.find(zeilen[3], "Bronze-Lack", 1, true) ~= nil and string.find(zeilen[3], "+ 1 mehr", 1, true) ~= nil, #zeilen .. " Zeilen: " .. table.concat(zeilen, " / ")
	end)
	probe("Belohnungstafel: Auch nach einem extremen Match bleibt die grüne Zeile kurz genug fürs Handy – höchstens vier Dinge, der Rest als Zahl, zusammen rund 150 Zeichen", function()
		local function extrem(stufen: { string }): any
			local auf = {}
			for i = 1, 7 do auf[i] = (if i > 4 then "Woche: " else "") .. "Gewinne " .. i .. " Matches in Team-Deathmatch  (+2500 Coins + 20 Juwelen)" end
			return lohnEnde({ kiste = "g", passStufen = 2, passStufe = 12, levelVor = 1, levelNach = 4, lohn = {}, fluss = 212, aufgaben = auf,
				extras = { "5 Erfolge geschafft  (+640 Coins + 10 Juwelen)", "Level 3: Skin „Zuckerwatte“ geschenkt", "Glock: Bronze-Lack  (+150 Coins)", "Neuer Rang: Schrottsammler  (+300 Coins, +25 Juwelen)", "Blech-Pass voll: Bonus-Kiste" },
				spielart = { id = "tdm", n = "Team-Deathmatch", plus = 120, vor = 0, nach = 120, c = 0, zeilen = stufen } })
		end
		local function dinge(zeile: string): number return #string.split(zeile, "   ·   ") end
		p.pr = 0
		Spielstand.senden(ich)
		M.lauf(0.1)
		-- 1 Kiste, 1 Pass-Stufe, Gesten der Level 2 bis 4, 7 Aufgaben, 5 Extras, 1 Vorschuss
		local gesten = 0
		for lv = 2, 4 do
			if geladen["shared/Gesten"].beiLevel(lv) then gesten += 1 end
		end
		local alle = 15 + gesten
		local a = mehrZeile(extrem({}))
		local rest = tonumber(string.match(a, "%+ (%d+) mehr$"))
		local gut = not string.find(a, "\n", 1, true) and string.find(a, "^%+ Große Kiste   ·   Blech%-Pass: Stufe 12 erreicht   ·   ") ~= nil and rest ~= nil and dinge(a) <= 5 and dinge(a) - 1 + rest == alle
		local l: { string } = {}
		for i = 1, 4 do l[i] = "Team-Deathmatch: Stufe " .. i .. " erreicht  (+80 Coins + Blechkiste)" end
		local b = mehrZeile(extrem(l))
		local z = string.split(b, "\n")
		local rest2 = tonumber(string.match(b, "%+ (%d+) mehr$"))
		local gut2 = #z == 3 and string.find(z[1], "Stufe 3 erreicht", 1, true) ~= nil and string.find(z[2], "Stufe 4 erreicht", 1, true) ~= nil and rest2 ~= nil and dinge(z[3]) - 1 + rest2 == alle + 2
		local za, zb = utf8.len(a) or 0, utf8.len(b) or 0
		return gut and gut2 and za <= 155 and zb <= 155, za .. " und " .. zb .. " Zeichen: " .. a .. " // " .. b
	end)
	probe("Englisch: In den neuen Blöcken und Meldungen bleibt kein deutsches Wort stehen", function()
		local l = { "Deathmatch: Stufe 3 erreicht  (+60 Coins)", "Klassik: Stufe 8 erreicht  (+400 Coins + Große Kiste)", "Raketenkrieg: Stufe 4", "Noch 1 Punkt in Gun Game · 60 Coins", "Noch 12 Punkte in Klassik · 80 Coins + Blechkiste", "5 Erfolge geschafft  (+640 Coins + 10 Juwelen)   ·   + 3 mehr", "Noch 90 XP – bringt 546 Coins (180 schon da)", "Noch 1 Punkt bis Stufe 3", "Alle Stufen geschafft!",
			"10 Abschüsse – zählt am Ende des nächsten Matches", "Erfolge: Abschüsse Stufe 3, Matches Stufe 2, Schrottpresse  (+140 Coins)" }
		for _, a in F.ALLE_ERFOLGE do
			table.insert(l, "Erfolg: " .. a.n .. "  (+" .. F.erfolgLohn(a.c, a.g) .. ")")
			table.insert(l, "Fast geschafft: " .. a.d .. "  (1 / 2  ·  " .. F.erfolgLohn(a.c, a.g) .. ")")
		end
		Gui.menu(true, "fortschritt")
		M.lauf(0.2)
		for _, block in { finde(pg, "Spielarten")[1], finde(pg, "Erfolge")[1] } do
			for _, t in string.split(texte(block), " | ") do table.insert(l, t) end
		end
		for _, d in finde(pg, "Spielarten")[1].Parent:GetChildren() do
			if d.ClassName == "TextLabel" and d.LayoutOrder >= 8 then table.insert(l, d:GetAttribute("TextDe") or d.Text) end
		end
		local fund = {}
		local vor = Sprache.sprache
		Sprache.sprache = "en"
		for _, t in l do
			local e = Sprache.t(t)
			for w in string.gmatch(e, "[A-Za-z\128-\255]+") do
				if string.find(w, "\195[\164\182\188\159\132\150\156]") or table.find({ "stufe", "von", "noch", "punkte", "punkt", "bis", "erreicht", "abschuss", "erfolg", "erfolge", "siege", "kiste", "kisten", "schaden", "verteile", "spiele", "gewinne", "erledige", "einer", "partie", "runden", "zombie-runden", "in folge", "ohne", "selbst", "mal", "die", "dazu", "bei", "am", "ende", "geschafft", "gesamtlevel", "erreiche", "klassik", "raketenkrieg", "juwelen", "immer", "beste", "serie", "ein", "einen", "match geschafft" }, string.lower(w)) then
					table.insert(fund, e)
					break
				end
			end
		end
		Sprache.sprache = vor
		return #fund == 0 and #l > 150, #l .. " Texte  " .. table.concat(fund, " || ")
	end)
	Gui.menu(false)
	for k, v in alt do p[k] = v end
	Spielstand.senden(ich)
	fehlerZeigen("Erfolge und Meisterschaft je Spielart")
end

-- Tagesshop: vier Einzelteile je Tag, für alle gleich, Kauf nur zum Tag, der gerade gilt
do
	local MD = geladen["shared/ModellDaten"]
	local shop: (number) -> { any } = (F :: any).tagesShop or function() return {} end
	local PLATZ: { any } = (F :: any).SHOP or {}
	local function heute(): number return R.tagNr(M.os.time()) end
	local zeitEcht = M.zeitPlus or 0
	M.zeitPlus = zeitEcht + (TAG / 2 - M.os.time() % TAG) % TAG -- immer 12 Uhr Weltzeit: Die Prüfung hängt nicht davon ab, wann sie läuft
	-- 1) Regeln über ein ganzes Jahr
	local tage, doppelt, falsch, krumm, gesehen, verschieden = 0, 0, 0, 0, {} :: { [string]: boolean }, 0
	for t = heute(), heute() + 364 do
		local da: { [string]: boolean } = {}
		local s = shop(t)
		if #s == 4 then tage += 1 end
		for n, x in s do
			local k = x.t .. x.i
			if da[k] then doppelt += 1 end
			da[k] = true
			if not gesehen[k] then verschieden += 1 end
			gesehen[k] = true
			if not table.find(PLATZ[n].s, F.teilSelten(x)) or (x.t == "s" and (x.i == 0 or D.SKINS[x.i + 1].bp)) then falsch += 1 end
			local voll = if x.t == "h" then MD.HUT_PREIS[x.i] else F.skinPreis(x.i)
			if x.alt ~= voll or x.neu ~= math.floor(x.neu) or x.neu <= 0 or x.neu * 100 > voll * (100 - PLATZ[n].r) then krumm += 1 end
		end
	end
	pruefe("Tagesshop über 365 Tage: immer vier verschiedene Teile, jeder Platz mit seinen Seltenheiten, ganze Preise mit mindestens dem angeschriebenen Nachlass",
		tage == 365 and doppelt == 0 and falsch == 0 and krumm == 0 and verschieden == 70, string.format("%d Tage, %d doppelt, %d falsche Seltenheit, %d krumme Preise, %d Teile", tage, doppelt, falsch, krumm, verschieden))
	-- 2) Kauf auf dem Server
	local s = kommt("Kauf", 1401)
	local p = Spielstand.von(s)
	for _, x in F.SCHRITTE do p.ew[x.id] = true end -- sonst zahlt der Schritt „Lege einen Skin oder Hut an“ mitten in die Rechnung
	local function frisch(coins: number)
		p.coins, p.skins, p.skin, p.huete, p.hut = coins, { ["0"] = true }, 0, {}, 0
	end
	local function hatTeil(x: any): boolean return (if x.t == "h" then p.huete else p.skins)[tostring(x.i)] == true end
	local function an(x: any): boolean return (if x.t == "h" then p.hut else p.skin) == x.i end
	local function leer(): boolean return next(p.huete) == nil and next(p.skins, "0") == nil and p.skin == 0 and p.hut == 0 end
	local arten, gut, einmal = {} :: { [string]: boolean }, 0, 0
	local zeit0 = M.zeitPlus or 0
	for tag = 0, 5 do -- sechs Tage: Skins und Hüte
		M.zeitPlus = zeit0 + tag * TAG
		for n, x in shop(heute()) do
			frisch(x.neu + 7)
			tu(s, "shop", n, heute())
			if p.coins == 7 and hatTeil(x) and an(x) then gut += 1 end
			p.coins = 50000
			tu(s, "shop", n, heute())
			if p.coins == 50000 then einmal += 1 end
			arten[x.t] = true
		end
	end
	M.zeitPlus = zeit0
	pruefe("Tagesshop: Skin und Hut kosten genau den Tagespreis, gehören einem und sind angelegt; ein zweiter Kauf nimmt nichts", gut == 24 and einmal == 24 and arten.s and arten.h, gut .. " / " .. einmal)
	frisch(50000)
	tu(s, "shop", 1, heute() - 1)
	tu(s, "shop", 1, heute() + 1)
	tu(s, "shop", 1)
	tu(s, "shop", 1, tostring(heute()))
	for _, unsinn in { 0, 5, -1, 0 / 0, math.huge, "1", {}, true } :: { any } do tu(s, "shop", unsinn, heute()) end
	local nichts = p.coins == 50000 and leer()
	local x1 = shop(heute())[1]
	frisch(if x1 then x1.neu - 1 else 0)
	local vor = p.coins
	tu(s, "shop", 1, heute())
	pruefe("Tagesshop: falscher Tag, falscher Platz, Unsinn oder ein Coin zu wenig – kein Kauf und nichts abgezogen", x1 ~= nil and nichts and p.coins == vor and leer(), tostring(nichts) .. " / " .. p.coins)
	geht(s)
	-- 3) Anzeige auf der Seite „Kisten“
	local ichP = Spielstand.von(ich)
	local alt = { coins = ichP.coins, skins = ichP.skins, skin = ichP.skin, huete = ichP.huete, hut = ichP.hut, gt = ichP.gt, ew = ichP.ew, boxes = ichP.boxes }
	ichP.ew = {}
	for _, x in F.SCHRITTE do ichP.ew[x.id] = true end
	ichP.coins, ichP.skins, ichP.skin, ichP.huete, ichP.hut = 50000, { ["0"] = true }, 0, {}, 0
	local pg = ich.PlayerGui
	local function finde(wurzel: any, name: string): any
		for _, d in (if wurzel then wurzel:GetDescendants() else {}) do
			if d.Name == name and not rawget(d, "_weg") then return d end
		end
		return nil
	end
	local function t0(o: any): string return if o then o:GetAttribute("TextDe") or o.Text else "–" end
	local cam = workspace.CurrentCamera
	local bild0 = cam.ViewportSize
	cam.ViewportSize = M.Vector2.new(1280, 720)
	Spielstand.senden(ich)
	Gui.menu(true, "kisten")
	M.lauf(0.1)
	local heuteTeile = shop(heute())
	local stimmt = 0
	for n, x in heuteTeile do
		local k = finde(pg, "Shop" .. n)
		if t0(finde(k, "Name")) == F.teilName(x) and t0(finde(k, "Alt")) == "<s>" .. F.punkte(x.alt) .. "</s>" and t0(finde(k, "Kaufen")) == F.punkte(x.neu) .. " Coins" and t0(finde(k, "Rabatt")) == "−" .. x.rabatt .. " %" then stimmt += 1 end
	end
	local rest = TAG - M.os.time() % TAG
	local kopf = t0(finde(pg, "ShopKopf"))
	local h, m = string.match(kopf, "^Tagesshop – neue Teile in (%d+) h (%d+) min$")
	local uhr = h ~= nil and math.abs(tonumber(h) :: number * 3600 + (tonumber(m) :: number) * 60 - rest) <= 61
	local breit = finde(pg, "Tagesshop")
	local vier = breit ~= nil and breit:FindFirstChildOfClass("UIGridLayout").CellSize.X.Scale == 0.25
	cam.ViewportSize = M.Vector2.new(667, 375)
	Spielstand.senden(ich)
	M.lauf(0.1)
	local eng = finde(pg, "Tagesshop")
	local zwei = eng ~= nil and eng:FindFirstChildOfClass("UIGridLayout").CellSize.X.Scale == 0.5
	cam.ViewportSize = bild0
	pruefe("Tagesshop im Menü: vier Kacheln mit Name, altem und neuem Preis und Restzeit; am Handy zwei Reihen zu zwei", stimmt == 4 and uhr and vier and zwei, stimmt .. " Kacheln, " .. kopf .. ", " .. tostring(vier) .. " / " .. tostring(zwei))
	-- Am Handy: Solange das Tagesgeschenk wartet, steht es über dem Shop, sonst wäre „Abholen“ erst nach dem Schieben zu sehen
	local function folge(breite: number, hoehe: number, da: boolean, bleiben: boolean?): string
		cam.ViewportSize = M.Vector2.new(breite, hoehe)
		ichP.gt = if da then { d = -1, s = 0 } else { d = heute(), s = 1 }
		Spielstand.senden(ich)
		if not bleiben then Gui.menu(false) end
		Gui.menu(true, "kisten")
		M.lauf(0.1)
		local l = {}
		for _, n in { "ShopKopf", "Tagesshop", "Geschenk", "GeschenkZeile", "Sammlung" } do
			local d = finde(pg, n)
			if d then table.insert(l, { n = n, o = d.LayoutOrder }) end
		end
		table.sort(l, function(x: any, y: any) return x.o < y.o end)
		local namen: { string } = {}
		for _, x in l do table.insert(namen, x.n) end
		return table.concat(namen, " ")
	end
	local SHOP, GESCHENK = "ShopKopf Tagesshop", "Geschenk GeschenkZeile"
	ichP.boxes = { b = 0, g = 0, m = 0, t = 0 } -- ohne wartende Kisten (sonst stehen sie und das Geschenk ganz oben: sprachen.test.luau, 7c)
	local handyDa, gleich, handyWeg, pcDa = folge(667, 375, true), folge(667, 375, false, true), folge(667, 375, false), folge(1280, 720, true)
	ichP.gt, ichP.boxes = alt.gt, alt.boxes
	cam.ViewportSize = bild0
	Spielstand.senden(ich)
	M.lauf(0.1)
	pruefe("Seite „Kisten“ am Handy: Solange das Tagesgeschenk wartet, steht es über dem Tagesshop; abgeholt oder am PC steht der Shop oben; nach dem Abholen verrutscht nichts, bis man die Seite neu öffnet",
		gleich == handyDa and handyDa == GESCHENK .. " " .. SHOP .. " Sammlung" and handyWeg == SHOP .. " " .. GESCHENK .. " Sammlung" and pcDa == handyWeg, handyDa .. " | " .. handyWeg .. " | " .. pcDa)
	-- Dasselbe Teil auf demselben Platz nach 1, 2 und 3 Tagen: nicht öfter, als es der Zufall täte (3 bis 4 %)
	local oft, tabelle, jeTag = 0, {}, {}
	for t = 1, 3653 do jeTag[t] = shop(20000 + t) end
	for ab = 1, 3 do
		for platz = 1, #PLATZ do
			local g = 0
			for t = 1, 3650 do
				local x, y = jeTag[t][platz], jeTag[t + ab][platz]
				if x.t == y.t and x.i == y.i then g += 1 end
			end
			oft = math.max(oft, g / 3650)
			table.insert(tabelle, string.format("%.1f", g / 36.5))
		end
	end
	pruefe("Tagesshop: Über zehn Jahre kommt ein Teil nach 1, 2 oder 3 Tagen nicht öfter wieder als zufällig (höchstens 5,5 %)", #PLATZ == 4 and oft > 0 and oft <= 0.055, table.concat(tabelle, " ") .. " %")
	-- Englisch: kein deutsches Wort in Überschrift, Meldung und Hinweis
	local en = Sprache.uebersetzen("Tagesshop – neue Teile in 5 h 3 min") .. " | " .. Sprache.uebersetzen("Heute im Tagesshop: Skin „Panda“ für 1.335 Coins – Menü „Kisten“") .. " | " .. Sprache.uebersetzen("Heute im Tagesshop: 335 Coins (Seite „Kisten“)")
		.. " | " .. Sprache.uebersetzen("Der Tagesshop hat gerade gewechselt – schau dir die neuen Teile an.") .. " | " .. Sprache.uebersetzen("Das gehört dir schon.")
	pruefe("Tagesshop auf Englisch", en == "Daily shop – new items in 5 h 3 min | In today's daily shop: Skin “Panda” for 1,335 coins – “Boxes” menu | In today's daily shop: 335 coins (“Boxes” page) | The daily shop has just changed – take a look at the new items. | You already own this.", en)
	-- Kauf mit dem Knopf
	Gui.klickZeit = -1
	local kn = finde(finde(pg, "Shop1"), "Kaufen")
	if kn then kn.Activated:Fire() end
	M.lauf(0.1)
	local kn2 = finde(finde(pg, "Shop1"), "Kaufen")
	pruefe("Tagesshop: Der Knopf kauft, danach steht dort „gehört dir“", x1 ~= nil and ichP.coins == 50000 - heuteTeile[1].neu and t0(kn2) == "gehört dir" and kn2.Active == false and finde(finde(pg, "Shop1"), "Rabatt") == nil, ichP.coins .. " / " .. t0(kn2))
	-- Seite „Skins“: Wer dort dasselbe Teil ansieht, erfährt vom Tagespreis
	local x2 = heuteTeile[2]
	local seiten: any = geladen["client/Seiten"]
	if x2 then
		if x2.t == "h" then seiten.hut, seiten.zuletzt = x2.i, "h" else seiten.skin, seiten.zuletzt = x2.i, "s" end
	end
	Gui.menu(true, "skins")
	local hin = t0(finde(pg, "ShopHinweis"))
	seiten.hut, seiten.skin, seiten.zuletzt = nil, nil, "s"
	Gui.menu(true, "skins")
	pruefe("Seite „Skins“: Beim Teil aus dem Tagesshop steht der Tagespreis, sonst nichts", x2 ~= nil and hin == "Heute im Tagesshop: " .. F.punkte(x2.neu) .. " Coins (Seite „Kisten“)" and finde(pg, "ShopHinweis") == nil, hin)
	-- Mitternacht bei offenem Menü: Der alte Knopf kauft nichts, die Seite holt sich von selbst die neuen Teile
	Gui.menu(true, "kisten")
	local morgen = shop(heute() + 1)
	M.zeitPlus = zeit0 + TAG - M.os.time() % TAG
	local c0 = ichP.coins
	Gui.klickZeit = -1
	local kn3 = finde(finde(pg, "Shop2"), "Kaufen")
	if kn3 then kn3.Activated:Fire() end
	M.lauf(0.1)
	local sicher = ichP.coins == c0 and x2 ~= nil and t0(finde(finde(pg, "Shop2"), "Name")) == F.teilName(morgen[2])
	-- und ohne Klick: eine halbe Minute vor Mitternacht gezeichnet, dann nur gewartet
	-- (beginnt in diesen Sekunden ein Match, schließt sich das Menü – dann noch einmal, mit wieder offenem Menü)
	local kurz = ""
	for _ = 1, 3 do
		Gui.menu(true, "kisten")
		M.zeitPlus = (M.zeitPlus or 0) + TAG - M.os.time() % TAG - 5
		Spielstand.senden(ich)
		M.lauf(0.1)
		kurz = t0(finde(pg, "ShopKopf"))
		M.lauf(8)
		if Gui.menuOffen then break end
	end
	local dann = shop(heute())
	pruefe("Tageswechsel bei offenem Menü: Der alte Knopf kauft nicht das neue Teil, und die Seite wechselt um 0 Uhr von selbst",
		sicher and kurz == "Tagesshop – neue Teile in 1 min" and #dann == 4 and t0(finde(finde(pg, "Shop1"), "Name")) == F.teilName(dann[1]) and string.find(t0(finde(pg, "ShopKopf")), " 24 h 0 min", 1, true) ~= nil, tostring(sicher) .. ", " .. kurz .. " → " .. t0(finde(pg, "ShopKopf")))
	-- Lobby: einmal am Tag ein Hinweis, solange das Tagesgeschenk wartet
	local gesagt = {}
	local meldung0 = Gui.meldung
	Gui.meldung = function(t: string)
		if string.find(t, "Tagesshop", 1, true) then table.insert(gesagt, t) end
	end
	-- Der echte Server meldet jede Sekunde seinen Stand: hier gilt nur die gestellte Pause
	local stand0, echt = Gui.stand, Gui.standNeu
	Gui.standNeu = function() end
	Gui.menu(false)
	ichP.st.matches = math.max(1, ichP.st.matches)
	M.zeitPlus = (M.zeitPlus or 0) + TAG
	ichP.gt = { d = -1, s = 0 }
	Spielstand.senden(ich)
	local pause = table.clone(stand0)
	pause.phase, pause.rest, pause.wartet = "pause", 20, true
	local spielt = table.clone(pause)
	spielt.phase = "spiel"
	echt(spielt) -- im Match kommt nichts
	M.lauf(12)
	local imMatch = #gesagt
	echt(pause)
	echt(pause)
	M.lauf(12)
	echt(pause)
	M.lauf(12)
	pruefe("Lobby: Der Tagesshop meldet sich einmal am Tag mit einem Teil, das man noch nicht hat", imMatch == 0 and #gesagt == 1 and string.find(gesagt[1], "^Heute im Tagesshop: .+ für [%d.]+ Coins – Menü „Kisten“$") ~= nil, #gesagt .. " " .. tostring(gesagt[1]))
	-- Am nächsten Tag: Das Match beginnt, bevor die 9 s um sind – dann kommt der Hinweis erst in der nächsten Pause. Genannt wird, was dann noch fehlt.
	table.clear(gesagt)
	M.zeitPlus = (M.zeitPlus or 0) + TAG
	Spielstand.senden(ich)
	local teile = shop(heute())
	echt(pause)
	M.lauf(5)
	echt(spielt)
	M.lauf(12)
	local mitten = #gesagt
	echt(pause)
	M.lauf(5)
	Gui.filmOffen = true -- in der Wartezeit geht eine Kiste auf: auch dann nicht
	M.lauf(6)
	mitten += #gesagt
	Gui.filmOffen = false
	echt(pause)
	M.lauf(5)
	for _, x in { teile[1], teile[2] } do (if x.t == "h" then ichP.huete else ichP.skins)[tostring(x.i)] = true end -- in der Wartezeit gekauft
	for _, x in { teile[3], teile[4] } do (if x.t == "h" then ichP.huete else ichP.skins)[tostring(x.i)] = nil end
	Spielstand.senden(ich)
	M.lauf(5)
	echt(pause)
	M.lauf(12)
	pruefe("Lobby: Beginnt in der Wartezeit ein Match oder ein Kisten-Film, kommt der Hinweis später – mit einem Teil, das man dann noch nicht hat",
		mitten == 0 and #gesagt == 1 and string.find(gesagt[1], "Heute im Tagesshop: " .. F.lohnText({ k = "i", t = teile[3].t, i = teile[3].i }) .. " für ", 1, true) == 1, mitten .. " / " .. #gesagt .. " " .. tostring(gesagt[1]))
	Gui.meldung, Gui.standNeu, Gui.stand = meldung0, echt, stand0
	M.zeitPlus = zeitEcht
	for k, v in alt do ichP[k] = v end
	Spielstand.senden(ich)
	fehlerZeigen("Tagesshop")
end

-- Auren und Schussfarben (Zier.luau): kaufen, anlegen und ablegen nur mit Coins; gefälschte Aufrufe, alte und kaputte Stände, Prestige
do
	local Zi = req(sh:FindFirstChild("Zier"))
	local pi = Spielstand.von(ich)
	local alt = { coins = pi.coins, auren = pi.auren, aura = pi.aura, schuesse = pi.schuesse, schuss = pi.schuss, effekte = pi.effekte, effekt = pi.effekt }
	local function leer(t: any): boolean return type(t) == "table" and next(t) == nil end
	local function anzahl(t: any): number
		local z = 0
		for _ in if type(t) == "table" then t else {} do z += 1 end
		return z
	end
	local gesagt: { string } = {}
	local hoer = Netz.holen("Meldung").OnClientEvent:Connect(function(t, gut) table.insert(gesagt, (if gut then "+" else "-") .. tostring(t)) end)
	local A, SF = Zi.AUREN, Zi.SCHUESSE
	pi.auren, pi.aura, pi.schuesse, pi.schuss = {}, 0, {}, 0
	for _, s in F.SCHRITTE do pi.ew[s.id] = true end -- ein noch offener erster Schritt zahlte sonst mitten in die Preis-Prüfung hinein
	-- ein Coin zu wenig: nichts ändert sich, dieselbe Meldung wie beim Skin
	pi.coins = A[3].p - 1
	tu(ich, "zier", "a", 3)
	local armA = pi.coins == A[3].p - 1 and leer(pi.auren) and pi.aura == 0 and gesagt[#gesagt] == "-Zu wenig Coins (" .. A[3].p .. " nötig)."
	pi.coins = SF[17].p - 1
	tu(ich, "zier", "s", 17)
	local armS = pi.coins == SF[17].p - 1 and leer(pi.schuesse) and pi.schuss == 0 and gesagt[#gesagt] == "-Zu wenig Coins (" .. SF[17].p .. " nötig)."
	pruefe("Zierde: Fehlt ein Coin, gibt es keine Aura und keine Schussfarbe, nur die Meldung mit dem Preis", armA and armS, tostring(armA) .. " / " .. tostring(armS) .. ", " .. table.concat(gesagt, " | "))
	-- genau genug Coins: bezahlt, gekauft, gleich angelegt, und der Spieler sieht es in seinem Profil
	pi.coins = A[3].p + SF[17].p
	tu(ich, "zier", "a", 3)
	local kaufA = pi.coins == SF[17].p and pi.auren["3"] == true and pi.aura == 3 and gesagt[#gesagt] == "+Aura „" .. A[3].n .. "“ gekauft."
	tu(ich, "zier", "s", 17)
	local kaufS = pi.coins == 0 and pi.schuesse["17"] == true and pi.schuss == 17 and gesagt[#gesagt] == "+Schussfarbe „" .. SF[17].n .. "“ gekauft."
	local pl: any = profilLetzt
	local imProfil = pl.aura == 3 and pl.schuss == 17 and type(pl.auren) == "table" and pl.auren["3"] == true and type(pl.schuesse) == "table" and pl.schuesse["17"] == true and pl.coins == 0
	pruefe("Zierde: Kaufen kostet genau den Preis aus Zier.luau, das Stück ist gleich angelegt und steht im Profil", kaufA and kaufS and imProfil, tostring(kaufA) .. " / " .. tostring(kaufS) .. " / " .. tostring(imProfil))
	-- ablegen, wieder anlegen, noch einmal „kaufen“: alles ohne Coins und ohne Kauf-Meldung
	pi.coins = 50000
	local vorher = #gesagt
	tu(ich, "zier", "a", 0)
	tu(ich, "zier", "s", 0)
	local ab = pi.aura == 0 and pi.schuss == 0 and pi.auren["3"] == true and pi.schuesse["17"] == true
	for _ = 1, 3 do
		tu(ich, "zier", "a", 3)
		tu(ich, "zier", "s", 17)
	end
	pruefe("Zierde: Ablegen und wieder Anlegen kosten nichts, doppelt kaufen geht nicht", ab and pi.aura == 3 and pi.schuss == 17 and pi.coins == 50000 and #gesagt == vorher and anzahl(pi.auren) == 1 and anzahl(pi.schuesse) == 1,
		tostring(ab) .. ", noch " .. pi.coins .. " Coins, " .. (#gesagt - vorher) .. " Meldungen")
	-- gefälschte Aufrufe: krumme, negative, riesige Nummern, Text statt Zahl, erfundene Sorten. Auch krumm heißt nein, nicht „abgerundet“
	pi.coins = 1e6
	local warn0, durch = #M.warnungen, ""
	local faelle: { any } = { { "a", 2.9 }, { "a", 3.5 }, { "a", 0.4 }, { "a", -1 }, { "a", -3 }, { "a", #A + 1 }, { "a", 1e9 }, { "a", 1e300 }, { "a", 0 / 0 }, { "a", math.huge }, { "a", -math.huge }, { "a", "4" }, { "a", {} }, { "a", true }, { "a", nil },
		{ "s", #SF + 1 }, { "s", 16.5 }, { "s", "2" }, { "s", { 2 } }, { "x", 1 }, { "A", 1 }, { "auren", 1 }, { "", 1 }, { 1, 1 }, { true, 1 }, { {}, 1 }, { 0 / 0, 1 }, { nil, 1 }, { nil, nil } }
	for i, x in faelle do
		tu(ich, "zier", x[1], x[2])
		if pi.coins ~= 1e6 or pi.aura ~= 3 or pi.schuss ~= 17 or anzahl(pi.auren) ~= 1 or anzahl(pi.schuesse) ~= 1 then
			durch ..= i .. " (" .. tostring(x[1]) .. ", " .. tostring(x[2]) .. ") "
			pi.coins, pi.auren, pi.aura, pi.schuesse, pi.schuss = 1e6, { ["3"] = true }, 3, { ["17"] = true }, 17
		end
	end
	-- (Damit diese Prüfung nicht auch dann grün ist, wenn es die Aktion gar nicht gibt: Der echte Aufruf dazwischen muss gehen)
	tu(ich, "zier", "a", 1)
	local echt = pi.aura == 1 and pi.coins == 1e6 - A[1].p
	pruefe("Zierde: Gefälschte Aufrufe ändern nichts und werfen keinen Fehler", durch == "" and echt and #M.warnungen == warn0, #faelle .. " Fälle, durchgekommen: " .. (if durch == "" then "keiner" else durch) .. ", Warnungen " .. (#M.warnungen - warn0))
	-- jedes Stück einmal: zusammen genau die Summe der Preise, beim zweiten Durchgang nichts mehr
	local summe, falsch = 0, ""
	for _, s in Zi.SORTEN do
		for _, x in s.liste do
			if not x.ab then summe += x.p end -- „ab“: nur erspielt, nicht zu kaufen
		end
	end
	pi.auren, pi.aura, pi.schuesse, pi.schuss, pi.effekte, pi.effekt, pi.coins = {}, 0, {}, 0, {}, 0, summe
	for lauf = 1, 2 do
		for sorte, s in Zi.SORTEN do
			for nr, x in s.liste do
				if x.ab then continue end
				local c0 = pi.coins
				tu(ich, "zier", sorte, nr)
				if c0 - pi.coins ~= (if lauf == 1 then x.p else 0) or pi[s.wahl] ~= nr or Zi.traegt(pi, sorte) ~= nr then falsch ..= x.n .. " " end
			end
		end
	end
	pruefe("Zierde: Alle Auren, Schussfarben und Abschuss-Effekte lassen sich kaufen, jede genau einmal zu ihrem Preis", falsch == "" and pi.coins == 0 and anzahl(pi.auren) == #A and anzahl(pi.schuesse) == #SF and anzahl(pi.effekte) == 2,
		anzahl(pi.auren) .. " Auren, " .. anzahl(pi.schuesse) .. " Schussfarben, " .. summe .. " Coins " .. falsch)
	hoer:Disconnect()
	for k, v in alt do pi[k] = v end
	Spielstand.senden(ich)

	-- Laden: ein alter Stand ohne die Felder läuft weiter, ein kaputter wird gesäubert, ein guter bleibt, wie er ist
	local function stand(id: number, felder: any): (any, any)
		M.lager["u" .. id] = altStand()
		for k, v in felder do M.lager["u" .. id][k] = v end
		local s = kommt("Zier" .. id, id)
		return s, Spielstand.von(s)
	end
	local s1, q1 = stand(1301, {})
	local altGut = q1.coins == 5000 and q1.xp == 1000 and q1.skin == 3 and leer(q1.auren) and q1.aura == 0 and leer(q1.schuesse) and q1.schuss == 0
	q1.coins = 9000
	tu(s1, "zier", "a", 25)
	tu(s1, "zier", "a", 20)
	pruefe("Zierde: Ein alter Spielstand läuft weiter und kann gleich kaufen", altGut and q1.aura == 20 and q1.coins == 9000 - A[20].p, tostring(altGut) .. ", trägt " .. tostring(q1.aura))
	-- gespeichert und nach dem Wiederkommen noch da
	geht(s1)
	local lager = M.lager["u1301"]
	local s1b = kommt("Zier1301", 1301)
	local q1b = Spielstand.von(s1b)
	pruefe("Zierde: Gekauftes und Getragenes steht im Speicher und ist nach dem Wiederkommen noch da", type(lager.auren) == "table" and lager.auren["20"] == true and lager.aura == 20 and Zi.traegt(q1b, "a") == 20 and q1b.coins == 9000 - A[20].p, tostring(lager.aura) .. " / " .. tostring(q1b.aura))
	geht(s1b)
	local s2, q2 = stand(1302, { auren = "x", aura = {}, schuesse = 5, schuss = "2" })
	local typen = leer(q2.auren) and q2.aura == 0 and leer(q2.schuesse) and q2.schuss == 0
	geht(s2)
	local s3, q3 = stand(1303, { auren = { ["3"] = true, ["99"] = true, ["0"] = true, ["-1"] = true, ["2.5"] = true, ["04"] = true, ["x"] = true, ["nan"] = true, ["inf"] = true, ["1e300"] = true, ["5"] = "ja", ["6"] = 1, ["7"] = false, [8] = true }, aura = 5,
		schuesse = { ["21"] = true, ["99"] = true }, schuss = 21 })
	-- 99 gibt es (noch) nicht, ist aber eine saubere Nummer: Sie stammt von einem neueren Server und bleibt Besitz, getragen wird sie nicht
	local inhalt = anzahl(q3.auren) == 2 and q3.auren["3"] == true and q3.auren["99"] == true and q3.aura == 0 and anzahl(q3.schuesse) == 2 and q3.schuesse["21"] == true and q3.schuesse["99"] == true and q3.schuss == 21
	geht(s3)
	local nummern = ""
	for i, x in { 0 / 0, 2.5, -2, 1e300, math.huge, 37, 4 } :: { any } do
		local s, q = stand(1304, { auren = { ["2"] = true }, aura = x, schuesse = { ["2"] = true }, schuss = x })
		if q.aura ~= 0 or q.schuss ~= 0 or q.auren["2"] ~= true then nummern ..= i .. " " end
		geht(s)
	end
	pruefe("Zierde: Kaputte Stände werden beim Laden gesäubert – Unsinn fliegt hinaus, und getragen wird nur, was einem gehört", typen and inhalt and nummern == "", tostring(typen) .. " / " .. tostring(inhalt) .. " / " .. nummern)

	-- Nach einem Update laufen alte Server weiter: Wer auf einem neuen Server eine neue Aura kauft und dann auf einen alten geht, behält sie
	do
		local s4, q4 = stand(1306, { auren = { ["2"] = true, ["937"] = true }, aura = 937, schuesse = { ["822"] = true }, schuss = 822, skins = { ["0"] = true, ["3"] = true, ["77"] = true }, skin = 77, huete = { ["77"] = true }, hut = 77 })
		local traegt4 = q4.aura == 0 and q4.schuss == 0 and q4.skin == 0 and q4.hut == 0
		geht(s4, 1)
		local L = M.lager["u1306"]
		pruefe("Zierde: Aura, Schussfarbe, Skin und Hut, die erst ein neuerer Server kennt, bleiben auf einem alten Server Besitz, getragen werden sie dort nicht", traegt4 and L.sitz == nil and L.sn ~= nil and L.auren["937"] == true and L.auren["2"] == true and L.schuesse["822"] == true
			and L.skins["77"] == true and L.skins["3"] == true and L.huete["77"] == true,
			"Aura " .. tostring(L.auren["937"]) .. ", Schussfarbe " .. tostring(L.schuesse["822"]) .. ", Skin " .. tostring(L.skins["77"]) .. " (trägt " .. tostring(q4.skin) .. "), Hut " .. tostring(L.huete["77"]))
	end

	-- Prestige setzt Level und XP zurück, die Zierde bleibt wie Skins und Hüte
	local s5, q5 = stand(1305, { coins = 99999 })
	for _, x in { { "a", 12 }, { "a", 28 }, { "s", 18 } } :: { any } do tu(s5, "zier", x[1], x[2]) end
	q5.xp = R.xpMax()
	tu(s5, "prestige")
	pruefe("Zierde: Nach dem Prestige gehören einem Auren und Schussfarben noch", q5.pr == 1 and q5.xp == 0 and anzahl(q5.auren) == 2 and Zi.traegt(q5, "a") == 28 and anzahl(q5.schuesse) == 1 and Zi.traegt(q5, "s") == 18 and q5.skin == 3, "Prestige " .. q5.pr .. ", Aura " .. tostring(q5.aura))
	q5.xp, q5.pr, q5.st = 0, 0, {} -- sonst steht er in der Bestenliste
	geht(s5)
	fehlerZeigen("Zierde kaufen und laden")
end

-- Auren und Schussfarben an der Figur: Lobby, Match (auch in jedem neuen Leben), Ereignis „spur“, Bots, Treppchen, Laufsteg
do
	local Zi, Lob, Kar = req(sh:FindFirstChild("Zier")), geladen["server/Lobby"], geladen["server/Karten"]
	local V = M.Vector3.new
	local pi = Spielstand.von(ich)
	local alt = { coins = pi.coins, auren = pi.auren, aura = pi.aura, schuesse = pi.schuesse, schuss = pi.schuss, skin = pi.skin, hut = pi.hut, s5 = pi.skins["5"] }
	local function aktion(sp: any, ...) Netz.holen("Aktion").OnServerEvent:Fire(sp, ...) end
	local function aura(f: any): any return f and f:GetAttribute("Aura") end
	local function warten(sek: number, bis: () -> boolean): boolean
		for _ = 1, sek * 2 do
			if bis() then return true end
			M.lauf(0.5)
		end
		return bis()
	end
	-- Läuft noch ein Match, endet es hier; danach stehen alle wieder in der Halle
	if Kampf.von(ich) then Kampf.beiGGSieg(Kampf.von(ich)) end
	warten(40, function() return standLetzt.phase == "pause" and Lob.hat(ich) end)
	pi.coins, pi.auren, pi.aura, pi.schuesse, pi.schuss = 99999, { ["27"] = true }, 0, {}, 0
	-- a) Lobby: anlegen ändert nur das Attribut; ein neuer Skin baut die Figur neu, die Aura bleibt; ablegen nimmt sie weg; „Reset“ behält sie
	local f0 = ich.Character
	aktion(ich, "zier", "a", 27)
	local sofort = aura(f0) == 27 and ich.Character == f0
	M.lauf(0.6)
	local ohneBau = ich.Character == f0 and aura(f0) == 27
	aktion(ich, "skin", if pi.skin == 5 then 6 else 5)
	aktion(ich, "zier", "a", 8)
	local gleich8 = aura(ich.Character) == 8
	M.lauf(0.6)
	local f1 = ich.Character
	local neuerSkin = f1 ~= f0 and aura(f1) == 8 and f1:GetAttribute("Skin") == pi.skin
	f1:FindFirstChildOfClass("Humanoid").Died:Fire()
	M.lauf(1.8)
	local f2 = ich.Character
	local reset = f2 ~= f1 and aura(f2) == 8
	aktion(ich, "zier", "a", 0)
	local ab = ich.Character == f2 and aura(f2) == nil
	pruefe("Zierde in der Lobby: Die Aura sitzt sofort an der Figur (ohne neue Figur), bleibt bei neuem Skin und nach „Reset“ und geht beim Ablegen weg", sofort and ohneBau and gleich8 and neuerSkin and reset and ab,
		table.concat({ tostring(sofort), tostring(ohneBau), tostring(gleich8), tostring(neuerSkin), tostring(reset), tostring(ab) }, " / "))
	-- b) Laufsteg: reihum zeigt er jede Aura
	do
		local Be = geladen["client/Besucher"]
		local zeit0, cam = Be.SCHAUZEIT, workspace.CurrentCamera
		local cam0 = cam.CFrame
		Be.SCHAUZEIT = 0.06
		for _, s in Be.schau do s.bis = 0 end -- wer schon dort steht, soll nicht noch 11 s bleiben
		cam.CFrame = M.CFrame.new(Lob.MITTE + V(0, 8, 0))
		local gesehen, zahl, ohne = {} :: { [number]: boolean }, 0, 0
		M.lauf(9, function()
			cam.CFrame = M.CFrame.new(Lob.MITTE + V(0, 8, 0))
			for _, s in Be.schau do
				local nr = aura(s.figur)
				if not nr then ohne += 1 elseif not gesehen[nr] and Zi.stueck("a", nr) then
					gesehen[nr] = true
					zahl += 1
				end
			end
		end)
		Be.SCHAUZEIT, cam.CFrame = zeit0, cam0
		pruefe("Laufsteg in der Lobby: Die Schau-Roboter führen reihum alle Auren vor", zahl == #Zi.AUREN and ohne == 0, zahl .. " von " .. #Zi.AUREN .. ", ohne Aura " .. ohne)
	end
	-- c) Match: Deathmatch erzwingen, dazu Bots, die alle Aura 4 und Schussfarbe 6 würfeln
	local wurf0 = Kampf.botZier
	Kampf.botZier = function(sorte: string): number return if sorte == "a" then 4 else 6 end
	aktion(ich, "zier", "a", 14)
	aktion(ich, "zier", "s", 9)
	for _, w in standLetzt.wahl do
		w.modus = "dm"
		if D.KARTEN[w.karte].big then w.karte = 1 end
	end
	M.lager["u1310"] = altStand()
	local L = M.lager["u1310"]
	L.auren, L.aura, L.schuesse, L.schuss = { ["25"] = true }, 25, { ["18"] = true }, 18
	warten(130, function() return Kampf.laeuft and Kampf.von(ich) ~= nil end)
	Kampf.botZier = wurf0
	local i0 = Kampf.von(ich)
	if not i0 or Kampf.modus ~= "dm" then
		pruefe("Zierde im Match: Es läuft ein Deathmatch", false, Kampf.modus)
	else
		local start = aura(i0.figur) == 14 and i0.sf == 9
		local bots, botGut = 0, true
		for _, k in Kampf.liste do
			if k.bot then
				bots += 1
				botGut = botGut and k.sf == 6 and aura(k.figur) == 4
			end
		end
		pruefe("Zierde im Match: Der Spieler trägt seine Aura vom ersten Augenblick an, die Bots ihre gewürfelte", start and bots >= 3 and botGut, tostring(start) .. ", " .. bots .. " Bots " .. tostring(botGut))
		Kampf.aufstellen(i0, i0.wurzel.Position)
		local leben2 = aura(i0.figur) == 14
		local fig = i0.figur
		aktion(ich, "zier", "a", 27)
		local mitten = i0.figur == fig and aura(fig) == 27
		Kampf.aufstellen(i0, i0.wurzel.Position)
		local leben3 = i0.figur ~= fig and aura(i0.figur) == 27
		aktion(ich, "zier", "a", 0)
		local weg = aura(i0.figur) == nil
		Kampf.aufstellen(i0, i0.wurzel.Position)
		pruefe("Zierde im Match: Jedes neue Leben trägt sie wieder; gewechselt oder abgelegt gilt es sofort, ohne neue Figur", leben2 and mitten and leben3 and weg and aura(i0.figur) == nil,
			table.concat({ tostring(leben2), tostring(mitten), tostring(leben3), tostring(weg) }, " / "))
		-- d) Schussfarbe im Ereignis „spur“: Die anderen sehen die Farbe des Schützen
		local spuren: { any } = {}
		local bot: any = nil
		local hoer = Netz.holen("Effekt").OnClientEvent:Connect(function(art, d)
			if art == "spur" then table.insert(spuren, { sf = d.sf, vomBot = bot ~= nil and bot.wurzel ~= nil and (d.von - bot.wurzel.Position).Magnitude < 1.5 }) end
		end)
		local s = kommt("Traeger", 1310)
		local k = Kampf.von(s)
		local dabei = k ~= nil and aura(k.figur) == 25
		local function schuss(): any
			table.clear(spuren)
			k.ammo, k.letzterSchuss, k.ladenBis = 10, 0, 0
			Netz.holen("Schuss").OnServerEvent:Fire(s, { { pos = k.wurzel.Position + V(0, 1.6, 0) + k.wurzel.CFrame.LookVector * 9 } })
			return #spuren == 1 and spuren[1]
		end
		local bunt, schlicht = schuss(), nil :: any
		aktion(s, "zier", "s", 0)
		schlicht = schuss()
		pruefe("Schussfarbe: Beim Schuss eines Spielers sehen die anderen seine Farbe; abgelegt fehlt das Feld", dabei and bunt and bunt.sf == 18 and schlicht and schlicht.sf == nil,
			"dabei " .. tostring(dabei) .. ", " .. tostring(bunt and bunt.sf) .. " → " .. tostring(schlicht and schlicht.sf))
		-- ein Bot mit Farbe 7, alle anderen ohne: Er sieht den Spieler und schießt
		for _, x in Kampf.liste do x.sf = nil end
		bot = Kampf.neu({ name = "Schuetze", bot = true, stufe = "schwer", botWaffe = 2, aura = 9, schuss = 7 })
		bot.ups = {}
		local a, b = nil :: any, nil :: any
		for _ = 1, 400 do
			local x, y = Kar.startpunkt(), Kar.startpunkt()
			local d = (x - y).Magnitude
			if d > 12 and d < 60 and Kampf.sicht(x + V(0, 1.5, 0), y + V(0, 1.5, 0)) then a, b = x, y break end
		end
		if a then Kampf.aufstellen(i0, a) end
		Kampf.aufstellen(bot, b or i0.wurzel.Position + V(12, 0, 0))
		local botAura = aura(bot.figur) == 9
		table.clear(spuren)
		local seine, fremde = 0, 0
		warten(25, function()
			seine, fremde = 0, 0
			for _, x in spuren do
				if x.sf == 7 and x.vomBot then seine += 1 elseif x.sf ~= nil then fremde += 1 end
			end
			return seine >= 3
		end)
		pruefe("Schussfarbe: Beim Schuss eines Bots steht seine Farbe im Ereignis, bei allen anderen fehlt sie", botAura and seine >= 1 and fremde == 0, seine .. " eigene, " .. fremde .. " falsche von " .. #spuren)
		hoer:Disconnect()
		-- e) Zombies tragen nie etwas, auch wenn jemand es ihnen mitgibt
		local z = Kampf.neu({ name = "Rost", zombie = true, art = 1, aura = 9, schuss = 7 })
		Kampf.aufstellen(z, i0.wurzel.Position + V(6, 0, 0))
		local zombieOhne = aura(z.figur) == nil and z.figur:GetAttribute("Zombie") == true and Zi.stueck("a", 9) ~= nil
		Kampf.entfernen(z)
		-- f) Bots würfeln: rund 35 % Aura, rund 40 % Schussfarbe, Häufiges öfter als Legendäres
		local text, gutVerteilt = "", type(wurf0) == "function"
		for sorte, soll in { a = 0.35, s = 0.4 } do
			local WUERFE, mit = 20000, 0
			local je = { c = 0, u = 0, r = 0, e = 0, l = 0, m = 0 } :: { [string]: number }
			for _ = 1, if gutVerteilt then WUERFE else 0 do
				local nr = wurf0(sorte)
				local x = Zi.stueck(sorte, nr)
				if nr ~= 0 then
					mit += 1
					if x then je[x.r] += 1 else gutVerteilt = false end
				end
			end
			if math.abs(mit / WUERFE - soll) > 0.02 or not (je.c > je.u and je.u > je.r and je.r > je.e and je.e > je.l and je.l > 0) or (sorte == "a") ~= (je.m > 0) or je.m >= je.l then gutVerteilt = false end
			text ..= string.format("%s %.1f %% (%d/%d/%d/%d/%d/%d)  ", sorte, mit / WUERFE * 100, je.c, je.u, je.r, je.e, je.l, je.m)
		end
		pruefe("Bots tragen oft eine Aura (35 %) oder Schussfarbe (40 %), Häufiges öfter als Legendäres; Zombies tragen nie etwas", gutVerteilt and zombieOhne, text .. "Zombie ohne: " .. tostring(zombieOhne))
		-- g) Treppchen: Die Endmeldung nennt die Auren der Sieger, und die Roboter dort tragen sie
		aktion(ich, "zier", "a", 14)
		i0.k, i0.d = 19, 5000
		if k then k.k, k.d = 18, 4000 end
		bot.k = 17
		local endeVor = endeZahl
		Kampf.beiGGSieg(i0)
		local auf = if endeZahl > endeVor and endeStand then endeStand.podest else {}
		local namen = {} :: { [any]: any }
		for _, e in auf do namen[e.id] = e end
		local meldung = #auf == 3 and namen[i0.id] and namen[i0.id].au == 14 and k and namen[k.id] and namen[k.id].au == 25 and namen[bot.id] and namen[bot.id].au == 9
		local oben: { [number]: boolean } = {}
		warten(6, function()
			for _, f in workspace:GetChildren() do
				if f.Name == "Sieger" and aura(f) then oben[aura(f)] = true end
			end
			return (oben[14] and oben[25] and oben[9]) == true
		end)
		pruefe("Treppchen: Die drei Sieger tragen dort ihre Auren", meldung == true and (oben[14] and oben[25] and oben[9]) == true, #auf .. " auf dem Treppchen, gemeldet " .. tostring(meldung) .. ", zu sehen " .. tostring(oben[14]) .. " " .. tostring(oben[25]) .. " " .. tostring(oben[9]))
		geht(s)
	end
	Kampf.botZier = wurf0
	for name, v in alt do
		if name ~= "s5" then pi[name] = v end
	end
	pi.skins["5"] = alt.s5
	Spielstand.senden(ich)
	fehlerZeigen("Zierde an der Figur")
end

-- Belohnung und Kisten-Film leeren sich beim Schließen; der Saum (Hintergrund neben Aussparung und Home-Balken, Vollbild.luau) muss dabei stehen bleiben
do (function()
	local pg = ich:WaitForChild("PlayerGui")
	local film: any = nil
	for _, o in pg:GetDescendants() do if o.Name == "KistenFilm" then film = o end end
	local lohn = geladen["client/Gui"].lohn
	lohn.zu()
	local a, b = lohn.schau:FindFirstChild("Saum"), film and film:FindFirstChild("Saum")
	pruefe("Vollbild: Belohnung und Kisten-Film behalten den Saum neben der Aussparung, auch nach dem Schließen", a ~= nil and b ~= nil, tostring(a) .. " / " .. tostring(b))
	fehlerZeigen("Saum")
end)() end

-- Zombies: Am Ende steht vorn, wer am meisten verdient hat. Was man für Waffen ausgibt, kostet keinen Platz (im Spiel zeigt die Tafel weiter das Geld für den Laden)
do (function()
	local studio0, modus0 = M.studio, workspace:GetAttribute("TestModus")
	M.studio = true
	workspace:SetAttribute("TestModus", "zm") M.portalZwang = "zm"
	local gast = kommt("Zweiter", 990001, 3)
	local function bis(f: () -> boolean, sek: number): boolean
		local s = 0
		while not f() and s < sek do M.lauf(0.12) s += 0.12 end
		return f()
	end
	for _ = 1, 14 do
		if standLetzt.phase == "spiel" and standLetzt.modus == "zm" then break end
		if standLetzt.phase == "spiel" then
			if standLetzt.modus == "kl" then for _, k in Kampf.liste do k.punkte = 4 end end
			if standLetzt.modus == "rk" then geladen["server/Raketen"].vorbei = true end
			local erster = Kampf.liste[1]
			if erster then
				erster.k, erster.punkte = 40, 40
				if standLetzt.modus == "gg" then Kampf.beiGGSieg(erster) end
			end
			bis(function() return standLetzt.phase ~= "spiel" end, 60)
		end
		if standLetzt.phase == "ende" then bis(function() return standLetzt.phase == "pause" end, 20) end
		if standLetzt.phase == "pause" then bis(function() return standLetzt.phase == "spiel" end, 130) end
	end
	M.lauf(3)
	local a, b = Kampf.von(ich), Kampf.von(gast)
	local imSpiel, info, gut = 0, string.format("kein Zombie-Match: %s %s, %s und %s", tostring(standLetzt.phase), tostring(standLetzt.modus), tostring(a ~= nil), tostring(b ~= nil)), false
	if standLetzt.modus == "zm" and a and b then
		a.k, a.punkte, b.k, b.punkte = 40, 4500, 12, 1700
		local lmg = 0
		for i, w in geladen["shared/Daten"].WAFFEN do if w.id == "lmg" then lmg = i end end
		Kampf.zmKauf(ich, lmg)
		M.lauf(1.5)
		for _, z in standLetzt.tafel do if z.id == a.id then imSpiel = z.punkte end end
		local alt = endeZahl
		geladen["server/Zombies"].zustand.akkus = 0 -- ohne Ersatz-Akku ist mit dem Letzten Schluss
		for _, k in table.clone(Kampf.liste) do if k.spieler and k.lebt then Kampf.tot(k, nil) end end
		bis(function() return endeZahl > alt end, 12)
		local l = if endeZahl > alt then endeStand.tafel else {}
		if #l >= 2 then
			gut = l[1].id == a.id and l[1].punkte >= 4500 and imSpiel < 4500 - 3000
			info = string.format("am Ende %d vor %d, im Spiel nach dem Kauf %d", l[1].punkte, l[2].punkte, imSpiel)
		end
	end
	pruefe("Zombies: Am Ende steht vorn, wer am meisten verdient hat – Waffenkäufe kosten keinen Platz; im Spiel zeigt die Tafel das Geld für den Laden", gut, info)
	M.studio = studio0
	workspace:SetAttribute("TestModus", modus0)
	geht(gast)
	fehlerZeigen("Zombies am Ende")
end)() end

-- Laufendes Match beenden und bis zur nächsten Abstimmung vorspulen
M.bis = function(f: () -> boolean, sek: number)
	local s = 0
	while not f() and s < sek do M.lauf(0.12) s += 0.12 end
end
M.zurPause = function()
	if standLetzt.phase == "spiel" then
		for _, k in table.clone(Kampf.liste) do
			if standLetzt.modus == "zm" and k.spieler and k.lebt then Kampf.tot(k, nil) end
			k.k, k.punkte = 40, 40
		end
		if standLetzt.modus == "rk" then geladen["server/Raketen"].vorbei = true end
		if standLetzt.modus == "gg" then Kampf.beiGGSieg(Kampf.liste[1]) end
		M.bis(function() return standLetzt.phase ~= "spiel" end, 60)
	end
	M.bis(function() return standLetzt.phase == "pause" end, 20)
	M.lauf(1)
end

-- Kisten-Film: Wer ihn antippt, um ihn zu überspringen, und gleich noch einmal tippt, trifft „Noch eine“ – das darf keine Kiste kaufen
do (function()
	local pi = Spielstand.von(ich)
	local alt = { coins = pi.coins, boxes = pi.boxes, tempo = Gui.kistenTempo }
	local function druecke(name: string): boolean
		for _, o in ich:WaitForChild("PlayerGui"):GetDescendants() do
			if o.ClassName == "TextButton" and o.Name == name and not rawget(o, "_weg") then
				Gui.klickZeit = -1
				o.Activated:Fire()
				M.lauf(0.1)
				return true
			end
		end
		return false
	end
	pi.coins, pi.boxes, Gui.kistenTempo = 50000, { b = 0, g = 0, m = 0, t = 0 }, 1
	Netz.holen("Aktion"):FireServer("kisteJetzt", "m")
	M.lauf(0.6)
	local vor = pi.st.kisten
	local da = druecke("Ueberspringen") -- Mega-Kiste (Truhenfilm): der erste Tipp beschleunigt, erst der zweite überspringt
	da = druecke("Ueberspringen") and da
	M.lauf(0.1)
	da = druecke("Nochmal") and da
	local doppelt = pi.st.kisten - vor
	M.lauf(0.8)
	da = druecke("Nochmal") and da
	pruefe("Kisten-Film: Ein Doppeltipp zum Überspringen kauft keine zweite Kiste, ein Tipp nach 0,6 s Ruhe schon", da and doppelt == 0 and pi.st.kisten - vor == 1, doppelt .. " durch den Doppeltipp, danach " .. (pi.st.kisten - vor))
	M.lauf(1)
	druecke("Ueberspringen")
	druecke("Ueberspringen")
	M.lauf(0.3)
	druecke("Weiter")
	pi.coins, pi.boxes, Gui.kistenTempo = alt.coins, alt.boxes, alt.tempo
	Spielstand.senden(ich)
	fehlerZeigen("Doppeltipp im Kisten-Film")
end)() end

-- Lobby: Wer im Portal steht und im Menü anders abstimmt, behält die Stimme aus dem Menü; ein anderes Portal zählt wieder
do (function()
	M.zurPause()
	local Lob = geladen["server/Lobby"]
	local function stimme(portal: number): number?
		ich.Character:PivotTo(M.CFrame.new(Lob.portal(portal)))
		M.lauf(0.6)
		return standLetzt.meineStimme
	end
	local a = stimme(2)
	Netz.holen("Aktion"):FireServer("stimme", 1)
	M.lauf(1.2)
	local b = standLetzt.meineStimme
	local c = stimme(3)
	pruefe("Lobby: Im Portal 2 stehen und im Menü für 1 stimmen: Die Stimme bleibt bei 1; Portal 3 betreten zählt wieder", a == 2 and b == 1 and c == 3, tostring(a) .. " → " .. tostring(b) .. " → " .. tostring(c))
	fehlerZeigen("Stimme im Menü")
end)() end

-- Zombie-Shop: Die Waffe, die man schon trägt, kostet nicht noch einmal Punkte, und die eigene Startwaffe behält ihre Aufsätze
do (function()
	local s = kommt("Kaeufer", 990013, 1)
	local p, modus0 = Spielstand.von(s), Kampf.modus
	local glock, ak = 0, 0
	for i, w in D.WAFFEN do if w.id == "glock" then glock = i elseif w.id == "ak47" then ak = i end end
	local alt = Kampf.von(s)
	if alt then Kampf.entfernen(alt) end
	p.wf.ak47, p.auf.ak47, p.wp = true, { l = { ["2"] = true } }, { ak, 2, 2, 2, 2, 0, 0 }
	Kampf.modus = "zm"
	local k = Kampf.neu({ name = "Kaeufer", spieler = s })
	Kampf.aufstellen(k, Karten.startpunkt())
	k.punkte = 9000
	local streuung = k.werte.inacc
	Kampf.zmKauf(s, ak)
	local nachher = k.werte.inacc
	local eigene = k.punkte == 9000 and nachher == streuung
	Kampf.zmKauf(s, glock)
	local einmal = k.punkte
	Kampf.zmKauf(s, glock)
	Kampf.zmKauf(s, glock)
	pruefe("Zombie-Shop: Die Waffe in der Hand kostet nicht noch einmal Punkte, die eigene Startwaffe behält ihre Aufsätze", eigene and einmal == 9000 - Kampf.ZM_PREIS.glock and k.punkte == einmal,
		string.format("eigene AK-47: Streuung %.3f → %.3f; Glock einmal %d, dreimal %d Punkte übrig", streuung, nachher, einmal, k.punkte))
	Kampf.entfernen(k)
	Kampf.modus = modus0
	geht(s)
	fehlerZeigen("Zombie-Shop doppelt")
end)() end

-- Sitzungssperre: Ist beim Gehen noch ein Zwischenspeichern unterwegs (Matchende, alle 2 min), darf es die Sperre nicht wieder eintragen
do (function()
	local s = kommt("Wechsler", 990014, 1)
	Spielstand.von(s).coins = 777
	M.lagerWarten = { u990014 = 0.6 } -- dieses Zwischenspeichern ist langsam …
	M.task.spawn(Spielstand.speichern, s)
	M.lagerWarten = { u990014 = 0.1 } -- … und der Abschied überholt es
	geht(s, 2)
	M.lagerWarten = nil
	local l = M.lager["u990014"]
	pruefe("Sperre: Ein verspätetes Zwischenspeichern trägt den Server nach dem Gehen nicht wieder ein", l ~= nil and l.coins == 777 and l.sitz == nil, "Coins " .. tostring(l and l.coins) .. ", Sperre " .. (if l and l.sitz then "steht noch" else "frei"))
	fehlerZeigen("Sperre nach dem Gehen")
end)() end

-- Sperre: Wer noch beim Laden wieder geht (oder wessen Server dabei zugeht), lässt sie nicht stehen – sonst wartet der nächste Server 18 s auf niemanden
do (function()
	for nr, fall in { "geht beim Laden, der Server schließt", "ist noch da, der Server schließt", "geht, während der Server schon schließt" } do
		local id = 990020 + nr
		local key = "u" .. id
		M.lager[key] = { v = 1, coins = 777, sn = 3 }
		M.lagerWarten = { [key] = 2 } -- jede Anfrage braucht 2 s
		local s = M.spieler("Kurz" .. nr, id)
		Sp.PlayerAdded:Fire(s)
		M.lauf(1.5)
		if nr == 1 then geht(s, 0.1) end
		local zu, ab = nil :: number?, M.jetzt()
		M.task.spawn(function()
			M.schliessen()
			zu = M.jetzt() - ab
		end)
		if nr == 3 then
			M.lauf(0.2)
			geht(s, 0.1)
		end
		local beimSchliessen: any = nil
		M.lauf(12, function()
			if zu and not beimSchliessen then beimSchliessen = { sitz = M.lager[key].sitz, sn = M.lager[key].sn } end
		end)
		M.lagerWarten = nil
		local frei = beimSchliessen ~= nil and beimSchliessen.sn == 4 and beimSchliessen.sitz == nil
		pruefe("Sperre: Der Spieler " .. fall .. " – die Sperre ist weg, bevor der Server zu ist, und der Stand bleibt", frei and (zu :: number) < 6 and M.lager[key].coins == 777,
			string.format("zu nach %.1f s, Sperre %s", zu or -1, if frei then "frei" else "steht noch oder kommt erst danach"))
		if s.Parent then geht(s, 1) end
	end
	-- Danach geht alles weiter wie immer: laden, Sperre halten, gehen, Sperre frei
	local s = kommt("Danach", 990024, 1)
	local haelt = Spielstand.von(s) ~= nil and M.lager["u990024"].sitz ~= nil
	geht(s, 1)
	pruefe("Sperre: Danach hält und löst der Server sie wie immer, nichts bleibt als „unterwegs“ gezählt", haelt and M.lager["u990024"].sitz == nil and Spielstand.unterwegs() == 0, Spielstand.unterwegs())
	fehlerZeigen("Sperre beim Laden")
end)() end

-- Abstimmen zählt erst, wenn der eigene Spielstand da ist: Sonst begänne allein ein Match ohne Kämpfer, das sofort vorbei ist
do (function()
	M.zurPause()
	M.lagerWarten = { u990011 = 4 }
	local s = M.spieler("Langsam", 990011)
	Sp.PlayerAdded:Fire(s)
	M.lauf(0.3)
	local function stimmen(): number
		Netz.holen("Aktion").OnServerEvent:Fire(s, "stimme", 1)
		M.lauf(1.2)
		return standLetzt.stimmen[1]
	end
	local vor = standLetzt.stimmen[1]
	local ohne = stimmen()
	M.lauf(4)
	local mit = stimmen()
	M.lagerWarten = nil
	pruefe("Abstimmen: zählt erst, wenn der Spielstand geladen ist", standLetzt.phase == "pause" and ohne == vor and mit == vor + 1, vor .. " → " .. ohne .. " → " .. mit)
	geht(s)
	fehlerZeigen("Abstimmen ohne Spielstand")
end)() end

-- „Wer zuerst … hat, gewinnt“: auch wenn der Zweite im selben Augenblick ankommt und in der Liste weiter unten steht
do (function()
	for modus, ziel in { dm = 20, bz = 25, tdm = 50 } do
		for _ = 1, 4 do
			M.zurPause()
			for _, w in standLetzt.wahl do w.modus = modus end -- (in der Nachbildung dieselbe Tabelle wie auf dem Server)
			M.bis(function() return standLetzt.phase == "spiel" end, 130)
			if standLetzt.modus == modus then break end
		end
		M.lauf(1.5)
		local gut, info = false, "kein Match " .. modus
		if standLetzt.phase == "spiel" and standLetzt.modus == modus then
			local a, b, opfer = Kampf.liste[1], nil :: any, {} :: { any }
			for _, k in Kampf.liste do
				k.k, k.punkte, k.schutzBis = 0, 0, 0
				if not b and Kampf.feind(a, k) then b = k end
			end
			a.k, a.punkte, b.k, b.punkte = ziel - 1, ziel - 1, ziel - 1, ziel - 1
			for _, wer in { a, b } do
				for _, k in Kampf.liste do
					if k ~= a and k ~= b and not table.find(opfer, k) and Kampf.feind(wer, k) then table.insert(opfer, k) break end
				end
			end
			for _, k in opfer do if not k.lebt then Kampf.aufstellen(k, Karten.startpunkt()) end end
			Kampf.tot(opfer[1], a, false)
			Kampf.tot(opfer[2], b, false)
			M.lauf(0.6)
			local soll = if modus == "tdm" then (if a.team == 0 then "Team Rot" else "Team Blau") else a.name
			gut = standLetzt.phase == "ende" and standLetzt.sieger == soll
			info = string.format("Phase %s, zuerst am Ziel: %s, Sieger laut Spiel: %s", standLetzt.phase, soll, tostring(standLetzt.sieger))
		end
		pruefe("Sieg " .. modus .. ": Wer zuerst " .. ziel .. " hat, gewinnt – auch wenn einen Augenblick später noch einer ankommt", gut, info)
	end
	fehlerZeigen("Zwei zugleich am Ziel")
end)() end

-- Abstimmung: Wer ständig umstimmt, löst nicht jedes Mal eine Nachricht an alle aus (bis R-3.3 bis zu 17 je Sekunde an jeden)
do (function()
	local Aktion, Stand = geladen["shared/Netz"].holen("Aktion"), geladen["shared/Netz"].holen("Stand")
	local zappler, dritter = kommt("Zappler", 990011, 1), kommt("Dritter", 990012, 1)
	for _ = 1, 60 do
		if standLetzt.phase == "pause" and standLetzt.rest > 8 then break end
		if standLetzt.phase == "spiel" then
			for _, k in table.clone(Kampf.liste) do
				k.k, k.punkte = 40, 40
				if k.spieler and k.lebt and standLetzt.modus == "zm" then Kampf.tot(k, nil) end
			end
			if standLetzt.modus == "gg" and Kampf.liste[1] then Kampf.beiGGSieg(Kampf.liste[1]) end
			if standLetzt.modus == "rk" then geladen["server/Raketen"].vorbei = true end
		end
		M.lauf(2)
	end
	local echt = M.meta.METH.FireClient
	local anIhn, anDritten, letzte = 0, 0, {} :: any
	M.meta.METH.FireClient = function(s: any, an: any, a: any, ...)
		if s == Stand then
			if an == zappler then anIhn += 1 elseif an == dritter then
				anDritten += 1
				letzte = a.stimmen
			end
		end
		return echt(s, an, a, ...)
	end
	local pause, schritt = standLetzt.phase == "pause", 0
	M.lauf(5, function()
		schritt += 1
		if schritt % 2 == 0 then Aktion.OnServerEvent:Fire(zappler, "stimme", schritt // 2 % 2 + 1) end
	end)
	Aktion.OnServerEvent:Fire(zappler, "stimme", 3)
	M.lauf(0.3)
	M.meta.METH.FireClient = echt
	pruefe("Abstimmung: Stimmt jemand 5 s lang ständig um, bekommen die anderen höchstens 5 Nachrichten je Sekunde; die letzte Stimme kommt bei ihnen an", pause and anDritten >= 5 and anDritten <= 27 and anIhn > 60 and letzte[3] == 1 and letzte[1] + letzte[2] == 0,
		string.format("%d Nachrichten an die anderen, %d an ihn selbst", anDritten, anIhn))
	geht(zappler)
	geht(dritter)
	fehlerZeigen("Umstimmen")
end)() end

-- ---------- Wirtschaft (24.12.): Was der Server wirklich gutschreibt ----------
do (function()
	local FD = F.D
	local MD: any = F.MD
	local function probe(name: string, f0: () -> (any, any))
		local lief, gut, info = pcall(f0)
		pruefe(name, lief and gut == true, if lief then info else "Abbruch: " .. tostring(gut))
	end
	local function zahl(t: any): number
		local c = 0
		for _ in t do c += 1 end
		return c
	end
	-- Letzte Meldung über eine geöffnete Kiste an diesen Spieler
	local kisteLetzt: any = nil
	local KisteEv = Netz.holen("Kiste")
	local echtFire = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(s: any, an: any, a: any, ...)
		if s == KisteEv then kisteLetzt = a end
		return echtFire(s, an, a, ...)
	end
	local function alleTeile(p: any, ohneZier: boolean?)
		for i, s in D.SKINS do if not s.bp then p.skins[tostring(i - 1)] = true end end
		for i in MD.HUETE do p.huete[tostring(i)] = true end
		if ohneZier then return end
		for i in Zier.AUREN do p.auren[tostring(i)] = true end
		for i in Zier.SCHUESSE do p.schuesse[tostring(i)] = true end
	end
	local function erledigt(p: any) -- keine Belohnung nebenher
		for _, x in F.SCHRITTE do p.ew[x.id] = true end
		for _, x in ERFOLGE do p.ach[x.id] = true end
	end

	probe("Pass+: 34.000 Coins werden abgebucht, Stufe 2 bringt 600 Coins; ein alter Spielstand mit Pass+ bekommt weiter 1.700, auch beim Saisonwechsel", function()
		local a = kommt("PassNeu", 995001)
		local p = Spielstand.von(a)
		erledigt(p)
		p.coins, p.bp.tok = 40000, 2 * FD.PASS.punkte
		tu(a, "passPlus", "coin")
		local kauf = 40000 - p.coins
		tu(a, "pass", "p", 2)
		local neu2 = p.coins - (40000 - kauf)
		geht(a)
		local wieder = Spielstand.von(kommt("PassNeu", 995001)) -- nach dem Wiederkommen immer noch ein neuer Pass+
		local L = altStand()
		L.bp = { s = F.saison(M.os.time()), own = true, tok = 3 * FD.PASS.punkte, cf = { ["1"] = true, ["2"] = true, ["3"] = true }, cp = { ["1"] = true } }
		M.lager["u995002"] = L
		local b = kommt("PassAlt", 995002)
		local q = Spielstand.von(b)
		erledigt(q)
		local c0 = q.coins
		tu(b, "pass", "p", 2)
		local alt2 = q.coins - c0
		local offen = F.passLohn("p", 3, true)
		c0 = q.coins
		M.zeitPlus = 31 * TAG
		Spielstand.senden(b)
		local wechsel = q.coins - c0
		M.zeitPlus = 0
		return kauf == 34000 and neu2 == 600 and wieder.bp.own == true and not F.passAlt(wieder.bp) and alt2 == 1700 and wechsel == (if offen.k == "c" then offen.v else 0) and q.bp.own == false, kauf .. " / " .. neu2 .. " / alt " .. alt2 .. " / Wechsel " .. wechsel
	end)

	probe("Glücksleiste: Wer schon alles hat, bekommt 2.000 Coins statt 40 Juwelen", function()
		local a = kommt("Voll", 995003)
		local p = Spielstand.von(a)
		erledigt(p)
		alleTeile(p)
		p.st.kisten, p.kg, p.boxes.b = 5, F.GLUECK.voll - 1, 1
		tu(a, "kiste", "b")
		local z: any = nil
		for _, x in kisteLetzt.inhalt do if x.bonus then z = x end end
		return z ~= nil and z.text == "2000 Coins" and p.coins >= 2500 and p.kg == 0, z and z.text
	end)

	probe("Kisten: Fehlen nur noch Auren und Schussfarben, kommen genau die – gespeichert, nach dem Wiederkommen da, keine mythische", function()
		local a = kommt("Zierkiste", 995004)
		local p = Spielstand.von(a)
		erledigt(p)
		alleTeile(p, true)
		p.st.kisten = 5
		local s0, h0, kisten = zahl(p.skins), zahl(p.huete), 0
		-- so viele stecken gerade in den Kisten: Neue Teile (Neuheiten.luau) kommen an ihrem Datum dazu, und eine Prüfung weiter oben stellt die Uhr einen Monat vor
		local alleA, alleS = 0, 0
		for _, x in F.ZIER_TEILE do
			if x.t == "a" then alleA += 1 else alleS += 1 end
		end
		while zahl(p.auren) + zahl(p.schuesse) < alleA + alleS and kisten < 400 do
			kisten += 1
			local art = if kisten % 2 == 0 then "t" else "m" -- in der Titan-Kiste stecken nur seltene, epische und legendäre
			p.boxes[art] = 1
			tu(a, "kiste", art)
		end
		local mythisch = 0
		for nr in p.auren do if Zier.AUREN[tonumber(nr) :: number].r == "m" then mythisch += 1 end end
		local n1, n2 = zahl(p.auren), zahl(p.schuesse)
		local voll = F.sammlungVon(p)
		geht(a)
		local q = Spielstand.von(kommt("Zierkiste", 995004))
		return alleA >= 30 and alleS >= 21 and n1 == alleA and n2 == alleS and mythisch == 0 and zahl(p.skins) == s0 and zahl(p.huete) == h0 and voll == 71 + alleA + alleS and zahl(q.auren) == alleA and zahl(q.schuesse) == alleS, n1 .. " Auren, " .. n2 .. " Schussfarben nach " .. kisten .. " Mega- und Titan-Kisten, mythisch " .. mythisch .. ", Sammlung " .. tostring(voll)
	end)

	probe("Sammlung: Ein alter Stand bekommt schon erreichte, nicht abgeholte Sammler-Kisten genau einmal; ein neuer Spieler nichts", function()
		local L: any = altStand()
		L.boxes = { b = 0, g = 0, m = 0, t = 0 }
		L.huete = {}
		for i in MD.HUETE do L.huete[tostring(i)] = true end -- 27 Hüte und 9 Skins: 36 von 70, Stufe 3 ist erreicht
		local da = 0
		for i0, s in D.SKINS do
			if i0 > 1 and not s.bp and da < 9 then
				L.skins[tostring(i0 - 1)] = true
				da = 0
				for nr in L.skins do if nr ~= "0" then da += 1 end end
			end
		end
		L.sm = 1 -- Stufe 1 hatte er schon
		M.lager["u995005"] = L
		local a = kommt("Sammler", 995005)
		local p = Spielstand.von(a)
		local g, m, sm = p.boxes.g, p.boxes.m, p.sm
		geht(a)
		local q = Spielstand.von(kommt("Sammler", 995005))
		local n = Spielstand.von(kommt("SammlerNeu", 995006))
		return g == 1 and m == 1 and p.boxes.t == 0 and p.boxes.b == 0 and sm == 3 and q.boxes.g == 1 and q.boxes.m == 1 and q.sm == 3 and n.sm == 0 and zahl(n.auren) == 0 and n.boxes.b + n.boxes.g + n.boxes.m + n.boxes.t == 0, "Große " .. g .. ", Mega " .. m .. ", Stufe " .. sm
	end)

	probe("Erste Kiste: Bei 300 neuen Spielern steckt immer ein Skin oder Hut darin (nie nur Aura oder Schussfarbe); die zweite ist wieder Glück", function()
		local a = kommt("Erstekiste", 995007)
		local p = Spielstand.von(a)
		erledigt(p)
		local function versuch(vorher: number): number
			local mit = 0
			for _ = 1, 300 do
				table.clear(p.skins)
				table.clear(p.huete)
				p.kg, p.pk, p.st.kisten, p.boxes.b = 0, 0, vorher, 1
				tu(a, "kiste", "b")
				if zahl(p.skins) + zahl(p.huete) > 0 then mit += 1 end
			end
			return mit
		end
		local eins, zwei = versuch(0), versuch(1)
		return eins == 300 and zwei > 10 and zwei < 150, eins .. " von 300, bei der zweiten Kiste " .. zwei
	end)

	probe("Match-Coins wachsen mit dem Level: dasselbe Match auf Level 1 und auf Level 60", function()
		local function match(id: number, level: number): (number, number)
			local a = kommt("Lohn" .. id, id)
			local p = Spielstand.von(a)
			erledigt(p)
			p.st.matches, p.xp = 7, 0
			for l = 1, level - 1 do p.xp += R.xpBedarf(l) end
			local e = { modus = "dm", k = 0, d = 1200, hs = 0, bs = 0, t = 200, tode = 3, sieg = false, online = false, r = 0 }
			local x = Spielstand.abrechnen(a, e)
			return x.coins - x.fluss - x.lohn.c - (if x.spielart then x.spielart.c else 0), F.matchCoins(F.belohnung(e).coins, level)
		end
		local a, sa = match(995008, 1)
		local b, sb = match(995009, 60)
		return a == sa and b == sb and b > a * 1.4, a .. " → " .. b
	end)

	probe("Zombies: Ab 10 überstandenen Wellen zählt die Aufgabe, und zu zweit ist die Kiste sicher wie nach einem Sieg; mit 9 Wellen nicht", function()
		local a = kommt("Wellen", 995010)
		local p = Spielstand.von(a)
		erledigt(p)
		local function spiele(r: number): (number, number)
			local z0, kisten = p.st.zm8 or 0, 0
			for _ = 1, 40 do
				p.st.matches = 1 -- nie das 10. Match (Große Kiste)
				local x = Spielstand.abrechnen(a, { modus = "zm", k = 30, d = 3000, hs = 0, bs = 0, t = 200, tode = 1, sieg = false, online = true, menschen = 2, r = r })
				if x.kiste == "b" then kisten += 1 end
			end
			return (p.st.zm8 or 0) - z0, kisten
		end
		local z5, k5 = spiele(10)
		local z4, k4 = spiele(9)
		return z5 == 40 and k5 == 40 and z4 == 0 and k4 < 35, "10 Wellen: " .. z5 .. " gezählt, " .. k5 .. " Kisten; 9 Wellen: " .. z4 .. " und " .. k4
	end)

	probe("Raketenkrieg-Aufgabe: Zwei gespielte Matches erfüllen „Spiele 2 Matches Raketenkrieg“ und zahlen einmal", function()
		local a = kommt("Rakete", 995011)
		local p = Spielstand.von(a)
		erledigt(p)
		Spielstand.senden(a)
		local nr = 0
		for i, q in FD.TAGES do if q.k == "m_rak" then nr = i - 1 end end
		p.bpq.ids, p.bpq.done = { nr }, {}
		p.bpw.ids = {}
		local e = { modus = "rk", k = 3, d = 300, hs = 0, bs = 0, t = 300, tode = 3, sieg = false, online = false, r = 0, rk = { rl = 1, rs = 0, cd = 100, bk = 0, tw = 0 } }
		local x1, x2 = Spielstand.abrechnen(a, table.clone(e)), Spielstand.abrechnen(a, table.clone(e))
		local x3 = Spielstand.abrechnen(a, table.clone(e))
		return nr > 0 and #x1.aufgaben == 0 and #x2.aufgaben == 1 and #x3.aufgaben == 0 and string.find(x2.aufgaben[1], "Spiele 2 Matches Raketenkrieg", 1, true) ~= nil, tostring(x2.aufgaben[1])
	end)

	probe("Kisten-Film: Eine gefundene Aura und eine Schussfarbe bekommen ihr Bild, „Anlegen“ zieht sie an", function()
		local pi = Spielstand.von(ich)
		local alt = { au = pi.auren, sc = pi.schuesse, a = pi.aura, s = pi.schuss, tempo = Gui.kistenTempo }
		pi.auren, pi.schuesse, pi.aura, pi.schuss = { ["4"] = true }, { ["6"] = true }, 0, 0
		Gui.kistenTempo = 0.3
		local function film(teil: any): (boolean, boolean)
			Gui.kisteNeu({ art = "b", name = "Blechkiste", inhalt = { { text = F.lohnText(teil), art = "i", selten = F.teilSelten(teil) } }, rest = 0, coins = 0, preis = 400, glueckVor = 1, glueck = 2, glueckVoll = 40, bonus = false })
			local schuss = false
			local knopf: any = nil
			for _ = 1, 200 do
				M.lauf(0.02)
				for _, o in Gui.kistenFilm:GetDescendants() do
					if rawget(o, "_weg") then continue end
					if o.Name == "Schuss" then schuss = true end
					if o.ClassName == "TextButton" and o.Name == "Anlegen" then knopf = o end
				end
				if knopf then break end
			end
			if knopf then
				Gui.klickZeit = -1
				knopf.Activated:Fire()
				M.lauf(0.1)
			end
			return knopf ~= nil, schuss
		end
		local a1, s1 = film({ k = "i", t = "a", i = 4 })
		local a2, s2 = film({ k = "i", t = "f", i = 6 })
		local aura, schuss = pi.aura, pi.schuss
		pi.auren, pi.schuesse, pi.aura, pi.schuss, Gui.kistenTempo = alt.au, alt.sc, alt.a, alt.s, alt.tempo
		Spielstand.senden(ich)
		return a1 and a2 and not s1 and s2 and aura == 4 and schuss == 6, "trägt Aura " .. aura .. " und Schussfarbe " .. schuss
	end)

	probe("Kisten-Seite: Vor der allerersten Kiste steht dort, dass sicher ein Skin oder Hut darin ist; danach die Chance", function()
		local pi = Spielstand.von(ich)
		local k0 = pi.st.kisten
		local function satz(kisten: number): boolean
			pi.st.kisten = kisten
			Spielstand.senden(ich)
			M.lauf(0.1)
			Gui.menu(true, "kisten")
			M.lauf(0.1)
			local da = false
			for _, o in ich.PlayerGui:GetDescendants() do
				if o.ClassName == "TextLabel" and not rawget(o, "_weg") and (o:GetAttribute("TextDe") or o.Text) == "In deiner ersten Kiste steckt sicher ein Skin oder Hut." and o.Parent and string.sub(o.Parent.Name, 1, 8) == "Chancen_" then da = true end
			end
			Gui.menu(false)
			return da
		end
		local a, b = satz(0), satz(3)
		pi.st.kisten = k0
		Spielstand.senden(ich)
		return a and not b, tostring(a) .. " / " .. tostring(b)
	end)
	M.meta.METH.FireClient = echtFire

	-- Echtes Matchende mit zwei Menschen: Die Abrechnung bekommt Platz und Zahl der Menschen
	probe("Matchende: Der Zweite von zwei echten Spielern bekommt „Platz 2“ mit 75 XP, der Sieger „Matchsieg“ ohne Platz; die Zahl der Menschen kommt mit", function()
		local studio0, modus0 = M.studio, workspace:GetAttribute("TestModus")
		M.studio = true
		workspace:SetAttribute("TestModus", "dm") M.portalZwang = "dm"
		-- Gäste früherer Prüfungen gehen, sonst ist kein Platz im Match. Dann zwei frische: „ich“ steht hier schon lange still und wartet vielleicht untätig in der Lobby
		for _, s in Sp:GetPlayers() do if s ~= ich then geht(s) end end
		local erster, gast = kommt("Platzeins", 995021, 1), kommt("Platzzwei", 995020, 3)
		local menschen = 0
		local gesehen: { [any]: any } = {}
		local echtA = Spielstand.abrechnen
		Spielstand.abrechnen = function(sp: any, e: any): any
			local x = echtA(sp, e)
			gesehen[sp] = { e = e, x = x }
			return x
		end
		local lief, fehler = pcall(function()
			for _ = 1, 8 do
				M.zurPause()
				-- Die Portale dieser Pause standen vielleicht schon fest (sieben Spielarten): alle auf Deathmatch. Sonst kommen erst lange Klassik-Matches, in denen
				-- einer der beiden nach zwei Minuten Stillstehen als untätig in der Lobby landet
				for _, w in standLetzt.wahl do w.modus = "dm" end
				M.bis(function() return standLetzt.phase == "spiel" end, 130)
				M.lauf(3)
				if standLetzt.modus == "dm" and Kampf.von(erster) and Kampf.von(gast) then break end
			end
			local a, b = Kampf.von(erster), Kampf.von(gast)
			assert(a and b and standLetzt.modus == "dm", "kein Deathmatch: " .. tostring(standLetzt.modus) .. " " .. tostring(a ~= nil) .. " " .. tostring(b ~= nil))
			for _, k in Kampf.liste do if k.spieler then menschen += 1 end end
			a.start, b.start = a.start - 120, b.start - 120
			for _, k in Kampf.liste do k.k, k.punkte = 0, 0 end
			b.k, b.punkte, b.d = 10, 10, 900
			a.k, a.punkte, a.d = 60, 60, 5000
			M.bis(function() return standLetzt.phase ~= "spiel" end, 60)
			M.lauf(0.5)
		end)
		Spielstand.abrechnen = echtA
		M.studio = studio0
		workspace:SetAttribute("TestModus", modus0)
		geht(erster)
		geht(gast)
		if not lief then error(fehler) end
		local function platz(x: any): number
			for _, t in x.x.teile do if t[1] == "Platz 2" then return t[2] end end
			return 0
		end
		local A, B2 = gesehen[erster], gesehen[gast]
		return A ~= nil and B2 ~= nil and A.e.platz == 1 and B2.e.platz == 2 and menschen >= 2 and A.e.menschen == menschen and platz(A) == 0 and platz(B2) == 75 and A.e.sieg == true,
			if A and B2 then "Platz " .. tostring(A.e.platz) .. " und " .. tostring(B2.e.platz) .. ", Menschen " .. tostring(A.e.menschen) .. ", XP für Platz " .. platz(A) .. " / " .. platz(B2) else "nicht beide abgerechnet"
	end)
	fehlerZeigen("Wirtschaft")
end)() end

-- Drachentruhe (Kistenart „d“): Kauf, sichere mythische Aura, Ersatz, alte Stände, Zähler, Rückgabe, ehrliche Texte, Farben
do (function()
	local function probe(name: string, f0: () -> (any, any))
		local lief, gut, info = pcall(f0)
		pruefe("Drachentruhe: " .. name, lief and gut == true, if lief then info else "Abbruch: " .. tostring(gut))
	end
	local function zahl(t: any): number
		local c = 0
		for _ in t do c += 1 end
		return c
	end
	local letzt: any = nil
	local KisteEv = Netz.holen("Kiste")
	local echtFire = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(s: any, an: any, a: any, ...)
		if s == KisteEv then letzt = a end
		return echtFire(s, an, a, ...)
	end
	local MYTH = {}
	for i, x in Zier.AUREN do if x.r == "m" then table.insert(MYTH, i) end end
	local function myth(p: any): number
		local c = 0
		for _, i in MYTH do if p.auren[tostring(i)] then c += 1 end end
		return c
	end
	local function erledigt(p: any) -- keine Belohnung nebenher
		for _, x in F.SCHRITTE do p.ew[x.id] = true end
		for _, x in ERFOLGE do p.ach[x.id] = true end
	end
	local function frisch(name: string, id: number): (any, any)
		local a = kommt(name, id)
		local p = Spielstand.von(a)
		erledigt(p)
		p.st.kisten = 5
		return a, p
	end
	local function alles(p: any, ohneMyth: boolean?)
		for i, s in D.SKINS do if not s.bp then p.skins[tostring(i - 1)] = true end end
		for i in geladen["shared/ModellDaten"].HUETE do p.huete[tostring(i)] = true end
		for i, x in Zier.AUREN do if not (ohneMyth and x.r == "m") then p.auren[tostring(i)] = true end end
		for i in Zier.SCHUESSE do p.schuesse[tostring(i)] = true end
	end
	local PREIS = F.DRACHE or { coin = 0, gem = 0, ersatz = 0 }

	probe("Kauf mit Coins und mit Juwelen bucht genau den Preis ab, zu wenig Geld oder Unsinn kauft nichts", function()
		local a, p = frisch("Drachekauf", 995101)
		p.coins, p.gems = PREIS.coin + 7, PREIS.gem + 3
		tu(a, "drache", "coin")
		local eins = p.coins == 7 and p.gems == PREIS.gem + 3 and p.boxes.d == 1
		tu(a, "drache", "coin")
		tu(a, "drache")
		tu(a, "drache", "echtgeld")
		tu(a, "drache", 5)
		local arm = p.coins == 7 and p.boxes.d == 1
		tu(a, "drache", "gem")
		tu(a, "drache", "gem")
		return eins and arm and p.gems == 3 and p.boxes.d == 2 and PREIS.coin == 90000 and PREIS.gem == 400, "Coins " .. p.coins .. ", Juwelen " .. p.gems .. ", Truhen " .. tostring(p.boxes.d)
	end)

	probe("Jede bringt genau eine mythische Aura, die noch fehlt; nach sechs hat man alle, dann kommen " .. PREIS.ersatz .. " Juwelen", function()
		local a, p = frisch("Drachensammler", 995102)
		alles(p, true)
		local text, gut = {}, #MYTH == 6
		for i = 1, 6 do
			p.boxes.d = 1
			tu(a, "kiste", "d")
			local n = 0
			for _, x in letzt.inhalt do if x.art == "i" and x.selten == "m" then n += 1 if x.t ~= "a" or not table.find(MYTH, x.i) then gut = false end end end
			table.insert(text, myth(p))
			if n ~= 1 or myth(p) ~= i or p.boxes.d ~= 0 then gut = false end
		end
		p.boxes.d, p.kg = 1, 0
		local g0, summe, ersatz = p.gems, 0, 0
		tu(a, "kiste", "d")
		for _, x in letzt.inhalt do
			if x.art == "gem" then summe += tonumber(string.match(x.text, "^%d+")) or 0 end
			if x.text == PREIS.ersatz .. " Juwelen statt einer mythischen Aura" then ersatz += 1 end
			if x.selten == "m" then gut = false end
		end
		return gut and ersatz == 1 and p.gems - g0 == summe and summe >= PREIS.ersatz, table.concat(text, " ") .. ", dann +" .. (p.gems - g0) .. " Juwelen"
	end)

	probe("Welche mythische Aura kommt, ist gleich verteilt; sie steckt auch in der allerersten Kiste und zusätzlich zum Inhalt der Titan-Kiste", function()
		local a, p = frisch("Drachenglueck", 995103)
		local wie, legendaer, zeilen = {}, 0, 0
		for i = 1, 300 do
			table.clear(p.auren)
			table.clear(p.skins)
			table.clear(p.huete)
			table.clear(p.schuesse)
			p.kg, p.pk, p.st.kisten, p.boxes.d = 0, 0, if i <= 40 then 0 else 9, 1
			tu(a, "kiste", "d")
			local m = 0
			for _, x in letzt.inhalt do
				if x.selten == "m" then m += 1 wie[x.i] = (wie[x.i] or 0) + 1 end
			end
			for _, x in letzt.inhalt do if x.art == "i" and x.selten == "l" then legendaer += 1 break end end
			if m ~= 1 then return false, m .. " mythische in Truhe " .. i end
			zeilen += #letzt.inhalt
		end
		local wenig, viel = 999, 0
		for _, i in MYTH do wenig, viel = math.min(wenig, wie[i] or 0), math.max(viel, wie[i] or 0) end
		return wenig >= 28 and viel <= 76 and legendaer == 300 and zeilen >= 300 * 9, wenig .. " bis " .. viel .. " von 300, legendäres Teil in " .. legendaer .. ", im Schnitt " .. string.format("%.1f", zeilen / 300) .. " Gewinne"
	end)

	probe("Alte Stände ohne „d“ und kaputte Zahlen werden geflickt, nichts geht verloren", function()
		local function laden(id: number, boxes: any): any
			local L: any = altStand()
			L.boxes, L.gems, L.auren = boxes, 77, { ["5"] = true }
			M.lager["u" .. id] = L
			return Spielstand.von(kommt("Alt" .. id, id))
		end
		local p = laden(995104, { b = 3, g = 2, m = 1, t = 4 })
		local gut = p.boxes.b == 3 and p.boxes.g == 2 and p.boxes.m == 1 and p.boxes.t == 4 and p.boxes.d == 0 and p.coins >= 5000 and p.gems >= 77 and p.skins["3"] and p.auren["5"] == true
		local text = {}
		for i, x in { 0 / 0, 1 / 0, -4, 2.7, "viele" } :: { any } do
			local q = laden(995110 + i, { b = 1, g = 0, m = 0, t = 0, d = x })
			table.insert(text, tostring(x) .. " → " .. tostring(q.boxes.d))
			if q.boxes.d ~= (if x == 2.7 then 2 else 0) or q.boxes.b ~= 1 then gut = false end
		end
		return gut, table.concat(text, ", ")
	end)

	probe("Wer mitten im Kauf oder im Film geht, hat danach alles genau einmal", function()
		local a, p = frisch("Drachegeht", 995120)
		p.coins, p.gems = PREIS.coin, 5
		tu(a, "drache", "coin")
		geht(a)
		local b = kommt("Drachegeht", 995120)
		local q = Spielstand.von(b)
		local gekauft = q.coins == 0 and q.boxes.d == 1
		tu(b, "kiste", "d") -- der Server schreibt gut, bevor der Film läuft
		local soll = { q.coins, q.gems, q.bp.tok, zahl(q.auren), zahl(q.skins), zahl(q.huete) }
		geht(b)
		local r = Spielstand.von(kommt("Drachegeht", 995120))
		local ist = { r.coins, r.gems, r.bp.tok, zahl(r.auren), zahl(r.skins), zahl(r.huete) }
		return gekauft and r.boxes.d == 0 and myth(r) == 1 and table.concat(soll, " ") == table.concat(ist, " "), table.concat(soll, " ") .. " / " .. table.concat(ist, " ")
	end)

	probe("zählt für Glücksleiste, „Geöffnete Kisten“ und Tagesaufgaben; ohne Truhe geht keine auf", function()
		local a, p = frisch("Drachezaehlt", 995121)
		p.kg, p.boxes.d = 0, 2
		local k0 = p.st.kisten
		tu(a, "kiste", "d")
		local eins = p.kg
		tu(a, "kiste", "d")
		local bonus = letzt.bonus
		tu(a, "kiste", "d")
		return eins == 20 and F.GLUECK.punkte.d == 20 and p.st.kisten == k0 + 2 and p.boxes.d == 0 and bonus == (2 * eins >= F.GLUECK.voll) and p.kg == (2 * eins) % F.GLUECK.voll, "Leiste +" .. eins .. ", Zähler +" .. (p.st.kisten - k0)
	end)

	probe("keine Geldmaschine: Im Schnitt kommt weniger zurück, als sie kostet – auch wenn man schon alles hat", function()
		local text, gut = {}, true
		for nr, fall in { "nichts", "alles außer mythisch", "alles" } do
			local a, p = frisch("Tausch" .. nr, 995130 + nr)
			local c, g, n = 0, 0, 250
			for _ = 1, n do
				table.clear(p.auren)
				table.clear(p.skins)
				table.clear(p.huete)
				table.clear(p.schuesse)
				if nr > 1 then alles(p, nr == 2) end
				p.coins, p.gems, p.boxes.d = 0, 0, 1
				tu(a, "kiste", "d")
				c += p.coins
				g += p.gems
			end
			local juwelen = (g + c / F.JUWEL_WERT) / n
			table.insert(text, fall .. " " .. math.floor(juwelen + 0.5))
			if juwelen > PREIS.gem * 0.9 or juwelen * F.JUWEL_WERT > PREIS.coin * 0.9 then gut = false end
		end
		return gut, "zurück in Juwelen (von " .. PREIS.gem .. "): " .. table.concat(text, ", ")
	end)

	probe("Der Shop sagt vorher ehrlich, was drin ist, wer schon alle Auren hat, liest den Ersatz; gesperrt ohne Geld", function()
		local pi = Spielstand.von(ich)
		local alt = { pi.auren, pi.coins, pi.gems, pi.boxes }
		local pg = ich:WaitForChild("PlayerGui")
		local function lesen(): string
			Gui.menu(true, "kisten")
			Spielstand.senden(ich)
			M.lauf(0.6)
			local l = {}
			for _, o in pg:GetDescendants() do if (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and not rawget(o, "_weg") then table.insert(l, o.Text) end end
			return table.concat(l, "\n")
		end
		pi.auren, pi.coins, pi.gems, pi.boxes = {}, 100000, 0, { b = 0, g = 0, m = 0, t = 0, d = 0 }
		pi.auren[tostring(MYTH[1])] = true
		local eins = lesen()
		pi.auren = {}
		for _, i in MYTH do pi.auren[tostring(i)] = true end
		local zwei = lesen()
		pi.auren, pi.coins, pi.gems, pi.boxes = alt[1], alt[2], alt[3], alt[4]
		Gui.menu(false)
		local fehlt = {}
		for _, x in { { eins, "Drachentruhe" }, { eins, "Sicher eine mythische Aura, dazu der Inhalt der Titan-Kiste" }, { eins, "(5 von 6)" }, { eins, "Eine mythische Aura ist sicher dabei." }, { eins, "400 Juwelen" },
			{ zwei, "150 Juwelen statt der Aura, dazu der Inhalt der Titan-Kiste" }, { zwei, "Du hast alle 6 mythischen Auren" }, { zwei, "150 Juwelen statt einer mythischen Aura" } } do
			if not string.find(x[1], x[2], 1, true) then table.insert(fehlt, x[2]) end
		end
		if string.find(zwei, "Sicher eine mythische", 1, true) or string.find(zwei, "ist sicher dabei", 1, true) then table.insert(fehlt, "verspricht eine Aura, die es nicht mehr gibt") end
		return #fehlt == 0, table.concat(fehlt, "; ")
	end)

	probe("Der Shop bleibt ehrlich, wenn nur noch mythische Auren fehlen", function()
		local pi = Spielstand.von(ich)
		local alt = { pi.auren, pi.coins, pi.gems, pi.boxes, pi.skins, pi.huete, pi.schuesse, pi.pech }
		local pg = ich:WaitForChild("PlayerGui")
		pi.auren, pi.skins, pi.huete, pi.schuesse, pi.boxes, pi.pech = {}, {}, {}, {}, { b = 0, g = 0, m = 0, t = 0, d = 0 }, 99
		alles(pi, true)
		local function lesen(): (string, string)
			Gui.menu(true, "kisten")
			Spielstand.senden(ich)
			M.lauf(0.6)
			local l, zeile = {}, {}
			for _, o in pg:GetDescendants() do if (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and not rawget(o, "_weg") then
				table.insert(l, o.Text)
				if o:FindFirstAncestor("Chancen_d") then table.insert(zeile, o.Text) end
			end end
			return table.concat(l, "\n"), table.concat(zeile, " | ")
		end
		local eins, zeile = lesen()
		for _, i in MYTH do pi.auren[tostring(i)] = true end
		local zwei = lesen()
		pi.auren, pi.coins, pi.gems, pi.boxes, pi.skins, pi.huete, pi.schuesse, pi.pech = alt[1], alt[2], alt[3], alt[4], alt[5], alt[6], alt[7], alt[8]
		Gui.menu(false)
		local schlecht = {}
		local neu = "Von den Kisten bringt nur noch die Drachentruhe Neues: mythische Auren."
		if not string.find(eins, neu, 1, true) or string.find(eins, "Du hast schon alle Teile", 1, true) then table.insert(schlecht, "Hinweis bei fehlenden Auren") end
		if not string.find(zwei, "Du hast schon alle Teile", 1, true) or string.find(zwei, neu, 1, true) then table.insert(schlecht, "Hinweis, wenn wirklich alles da ist") end
		if not string.find(zeile, "Eine mythische Aura ist sicher dabei.", 1, true) or not string.find(zeile, "Sonst nur Coins, Pass-Punkte und Juwelen.", 1, true) or string.find(zeile, "Mindestens", 1, true) or string.find(zeile, "Pech-Schutz", 1, true) then table.insert(schlecht, "Zeile der Drachentruhe: " .. zeile) end
		return #schlecht == 0, table.concat(schlecht, "; ")
	end)

	probe("Schutz vor Doppeltippen: Eine andere Bitte dazwischen hebt ihn nicht auf, auch nicht das andere Geld", function()
		local s = M.spieler("Wechsler", 995171)
		game:GetService("Players").PlayerAdded:Fire(s)
		M.lauf(0.1)
		local p = Spielstand.von(s)
		local A = Netz.holen("Aktion").OnServerEvent
		p.boxes, p.coins, p.gems = { b = 9, g = 9, m = 0, t = 0, d = 0 }, 1e6, 1e4
		for _ = 1, 3 do
			A:Fire(s, "kiste", "b")
			A:Fire(s, "kiste", "g")
		end
		local b1, g1 = 9 - p.boxes.b, 9 - p.boxes.g
		p.boxes.d, p.boxes.t = 0, 0
		for _ = 1, 3 do
			A:Fire(s, "drache", "coin")
			A:Fire(s, "titan", "gem")
			A:Fire(s, "drache", "gem")
			A:Fire(s, "titan", "coin")
		end
		local d1, t1 = p.boxes.d, p.boxes.t
		M.lauf(geladen["shared/Truhen"].SPERRE + 0.1)
		A:Fire(s, "kiste", "b")
		A:Fire(s, "drache", "gem")
		local b2, d2 = 9 - p.boxes.b, p.boxes.d
		A:Fire(s, "kiste", {})
		A:Fire(s, "kiste", nil)
		game:GetService("Players").PlayerRemoving:Fire(s)
		return b1 == 1 and g1 == 1 and d1 == 1 and t1 == 1 and b2 == 2 and d2 == 2, string.format("geöffnet %d und %d, gekauft %d Drachentruhen und %d Titan-Kisten; nach der Sperre %d und %d", b1, g1, d1, t1, b2, d2)
	end)

	probe("Farben: Jeder Kistenname hat die Farbe seiner Seltenheit", function()
		local W, Bau = geladen["client/Werk"], geladen["shared/Bau"]
		local schlecht = {}
		for i, art in F.KISTEN_ARTEN do
			local s = F.KISTEN_SELTEN[art]
			local a, b = Bau.farbe(F.D.KISTEN[art].c1), W.seltenFarbe(s)
			if s ~= ({ "c", "r", "e", "l", "m" })[i] or math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) > 0.03 then table.insert(schlecht, art) end
		end
		return #schlecht == 0 and #F.KISTEN_ARTEN == 5, table.concat(schlecht, " ")
	end)
	M.meta.METH.FireClient = echtFire
	fehlerZeigen("Drachentruhe")
end)() end

-- ---------- Vor dem Veröffentlichen (25.12.) ----------
-- Alle Meldungen an einen Spieler mitlesen
local function meldungen(an: any): ({ string }, () -> ())
	local Meldung = Netz.holen("Meldung")
	local echt, l = M.meta.METH.FireClient, {}
	M.meta.METH.FireClient = function(s: any, wer: any, a: any, ...)
		if s == Meldung and wer.UserId == an then table.insert(l, a) end
		return echt(s, wer, a, ...)
	end
	return l, function() M.meta.METH.FireClient = echt end
end

-- Der Speicher antwortet lange gar nicht (kein Fehler, nur Stille): Bis R-4.1 blieb man so lange ohne Figur, ohne Stimme und ohne Meldung
do (function()
	M.zurPause()
	local nachAlt = Spielstand.NACHLADEN
	local LANGSAM, WARTE = "Dein Spielstand lädt noch. Einen Moment bitte …", "Dein Spielstand lädt gerade nicht."
	M.lager["u990101"] = altStand()
	M.lagerWarten = { u990101 = 60 }
	local texte, aus = meldungen(990101)
	local s = kommt("Zaeh", 990101, 9)
	M.lagerWarten = nil -- nur diese eine Anfrage ist zäh
	local hinweis = table.find(texte, LANGSAM) ~= nil and Spielstand.von(s) == nil
	M.lauf(5)
	local p = Spielstand.von(s)
	local ersatz = p ~= nil and p.coins == 500 and not Spielstand.gespeichert(s) and (standLetzt.phase ~= "pause" or s.Character ~= nil)
	local gesagt = false
	for _, x in texte do if string.sub(x, 1, #WARTE) == WARTE then gesagt = true end end
	pruefe("Zäher Speicher: Nach 8 s sagt das Spiel, dass der Stand noch lädt; nach 12 s geht es mit Ersatz-Stand und Figur los", hinweis and ersatz and gesagt, "Hinweis " .. tostring(hinweis) .. ", Ersatz " .. tostring(ersatz) .. ", Meldungen " .. #texte)
	if p then Spielstand.abrechnen(s, table.clone(MATCH)) end
	Spielstand.speichern(s)
	local ruhig = M.lager["u990101"].coins == 5000 and M.lager["u990101"].sn == nil -- kein zweiter Versuch, nichts überschrieben
	M.lauf(50)
	local q = Spielstand.von(s)
	local L = M.lager["u990101"]
	pruefe("Zäher Speicher: Die späte Antwort wird übernommen, das Match nachgetragen und gespeichert, geladen wurde nur einmal", ruhig and q ~= nil and q.coins >= 5000 and q.st.kills == 46 and q.st.matches == 6 and q.skins["3"] == true and Spielstand.gespeichert(s) and L.st.kills == 46 and L.sn == 1,
		"unberührt " .. tostring(ruhig) .. ", Abschüsse " .. tostring(q and q.st.kills) .. ", im Speicher " .. L.st.kills .. ", Sitzung " .. tostring(L.sn))
	aus()
	geht(s, 1)
	pruefe("Zäher Speicher: Beim Gehen ist die Sperre wieder frei", M.lager["u990101"].sitz == nil and Spielstand.unterwegs() == 0)

	-- Die späte Antwort ist ein Fehler: Dann wird ganz normal nachgeladen
	Spielstand.NACHLADEN = { 1 }
	M.lager["u990102"] = altStand()
	local echtUpdate, erste = M.meta.METH.UpdateAsync, true
	M.meta.METH.UpdateAsync = function(d: any, key: any, f: any)
		if key == "u990102" and erste then
			erste = false
			M.task.wait(20)
			error("503 zu spät")
		end
		return echtUpdate(d, key, f)
	end
	local b = kommt("Zaeh2", 990102, 14)
	local da = Spielstand.von(b) ~= nil and not Spielstand.gespeichert(b)
	M.lauf(8)
	pruefe("Zäher Speicher, dann ein Fehler: Danach lädt das Spiel wie sonst nach", da and Spielstand.gespeichert(b) and Spielstand.von(b).coins >= 5000, tostring(da) .. " / " .. tostring(Spielstand.gespeichert(b)))
	M.meta.METH.UpdateAsync = echtUpdate
	geht(b, 1)

	-- Er geht, bevor die Antwort da ist: Die Sperre bleibt nicht stehen, der Stand ist unberührt
	M.lager["u990103"] = altStand()
	M.lagerWarten = { u990103 = 30 }
	local c = kommt("Zaeh3", 990103, 14)
	M.lagerWarten = nil
	geht(c, 25)
	local L3 = M.lager["u990103"]
	pruefe("Zäher Speicher: Geht der Spieler vor der Antwort, bleibt der Stand, wie er war, und die Sperre ist frei", L3.coins == 5000 and L3.st.kills == 40 and L3.sitz == nil and Spielstand.unterwegs() == 0, "Sperre " .. tostring(L3.sitz ~= nil))

	-- Er geht und kommt auf denselben Server zurück, während die alte Anfrage noch hängt: Sie darf der neuen Sitzung nicht die Nummer wegnehmen (sonst speicherte die nie mehr)
	M.lager["u990105"] = altStand()
	M.lagerWarten = { u990105 = 30 }
	local e1 = kommt("Zaeh4", 990105, 5)
	geht(e1, 1)
	M.lagerWarten = nil
	local e2 = kommt("Zaeh4", 990105, 1)
	local gleichDa = Spielstand.von(e2) ~= nil and Spielstand.gespeichert(e2)
	Spielstand.abrechnen(e2, table.clone(MATCH))
	M.lauf(30)
	Spielstand.speichern(e2)
	M.lauf(0.2)
	local L5 = M.lager["u990105"]
	local gezaehlt = L5.st.kills == 46 and L5.sn == 1
	geht(e2, 1)
	pruefe("Zäher Speicher: Wer geht und gleich auf denselben Server zurückkommt, speichert weiter, auch wenn die alte Anfrage erst danach drankommt", gleichDa and gezaehlt and M.lager["u990105"].sitz == nil and Spielstand.unterwegs() == 0,
		"Abschüsse im Speicher " .. L5.st.kills .. ", Sitzung " .. tostring(L5.sn))

	-- Ein anderer Server hält den Stand (abgestürzt): kein Ersatz-Stand, aber ein Hinweis statt 18 s Stille
	M.lager["u990104"] = altStand()
	M.lager["u990104"].sitz = { id = "anderer", t = M.os.time() }
	local texte4, aus4 = meldungen(990104)
	local d = kommt("Besetzt", 990104, 10)
	local still = Spielstand.von(d) == nil and #texte4 == 1 and texte4[1] == LANGSAM
	M.lauf(10)
	local zumStand = 0 -- andere Meldungen dürfen kommen (läuft gerade Klassik: „Du steigst mit der nächsten Runde ein.“)
	for _, x in texte4 do if string.sub(x, 1, 16) == "Dein Spielstand " then zumStand += 1 end end
	pruefe("Der alte Server ist abgestürzt: Nach 8 s kommt ein Hinweis, nach 18 s der echte Stand", still and Spielstand.von(d) ~= nil and Spielstand.von(d).coins == 5000 and Spielstand.gespeichert(d) and zumStand == 1, #texte4 .. " Meldungen: " .. table.concat(texte4, " / "))
	aus4()
	geht(d, 1)
	Spielstand.NACHLADEN = nachAlt
	fehlerZeigen("Zäher Speicher")
end)() end

-- Bestenliste: Testspieler aus Studio (Konto-Nummern unter 0) kommen weder hinein noch heraus; alle Wochen liegen in einem Speicher mit festem Namen
do (function()
	local B = Bestenliste
	local w = F.wocheNr(R.tagNr(M.os.time()))
	local vorher = table.clone(M.sortiert)
	-- Gäste früherer Prüfungen gehen: Lief zuletzt noch ein Match, haben sie von M.zurPause 40 Abschüsse und stünden mit Recht in der Wochenliste
	for _, s in Sp:GetPlayers() do if s ~= ich then geht(s) end end
	for name in M.sortiert do M.sortiert[name] = {} end
	local kills = M.sortiert["Blechduell_Best_kills_v1"]
	for i = 1, 11 do kills[tostring(6000 + i)] = i * 100 end
	kills["-1"], kills["-2"] = 90000, 80000 -- von einem früheren Test
	M.sortiert["Blechduell_Best_woche_v2"] = { ["6001"] = w * 10000000 + 7, ["6002"] = (w - 1) * 10000000 + 900, ["6003"] = w * 10000000 + 12 }
	M.studio = true
	local t1 = kommt("Player1", -3)
	Spielstand.von(t1).st.kills = 70000
	Spielstand.von(t1).wk = { w = w, k = 70 }
	local echt1, echt2 = kommt("Woche1", 990111), kommt("Woche2", 990112)
	Spielstand.von(echt1).wk = { w = w, k = 9 }
	Spielstand.von(echt2).wk = { w = w - 1, k = 500 } -- letzte Woche gespielt, diese noch nicht
	B.runde()
	M.studio = false
	local eingetragen = 0
	for _, l in M.sortiert do if l["-3"] then eingetragen += 1 end end
	geht(t1)
	local l, falsch = B.liste("kills"), 0
	for _, z in l do if z.id < 0 then falsch += 1 end end
	pruefe("Bestenliste: Testspieler aus Studio werden nicht eingetragen, und alte Einträge von ihnen zeigt sie nicht – es bleiben zehn echte", eingetragen == 0 and falsch == 0 and #l == 10 and l[1].id == 6011, eingetragen .. " eingetragen, " .. falsch .. " von " .. #l .. " zu sehen")
	local wo, text = B.liste("woche"), ""
	for _, z in wo do if z.id ~= 1001 then text ..= z.id .. "=" .. z.wert .. " " end end -- 1001 spielt hier selbst mit
	pruefe("Wochenliste: nur diese Woche, mit den Abschüssen ohne die Wochennummer; wer diese Woche nichts hat, wird nicht eingetragen", text == "6003=12 990111=9 6001=7 " and M.sortiert["Blechduell_Best_woche_v2"]["990112"] == nil, text)
	-- Löschvorlagen von Roblox brauchen feste Namen: nächste Woche derselbe Speicher
	M.zeitPlus = (M.zeitPlus or 0) + 7 * TAG
	Spielstand.von(echt1).wk = { w = w + 1, k = 4 }
	B.runde()
	local namen = {}
	for name in M.sortiert do table.insert(namen, name) end
	table.sort(namen)
	local neu = M.sortiert["Blechduell_Best_woche_v2"]["990111"]
	M.zeitPlus -= 7 * TAG
	pruefe("Bestenliste: Auch in der nächsten Woche nur die drei festen Speichernamen (für die Löschvorlagen in ROBLOX-SEITE.md)", table.concat(namen, " ") == "Blechduell_Best_kills_v1 Blechduell_Best_level_v1 Blechduell_Best_woche_v2" and neu == (w + 1) * 10000000 + 4, table.concat(namen, " ") .. ", Wert " .. tostring(neu))
	geht(echt1)
	geht(echt2)
	table.clear(M.sortiert)
	for name, x in vorher do M.sortiert[name] = x end
	fehlerZeigen("Bestenliste vor dem Veröffentlichen")
end)() end

-- Matchende: Geht das Senden bei einem Spieler schief, bekommen die anderen ihren Lohn trotzdem
do (function()
	M.zurPause()
	local a, b = kommt("Kaputter", 990121, 1), kommt("Heiler", 990122, 1)
	for _, w in standLetzt.wahl do w.modus = "dm" end
	M.bis(function() return standLetzt.phase == "spiel" end, 130)
	M.lauf(1)
	for _, k in Kampf.liste do
		if k.spieler then
			k.k, k.start, k.stillSek = 5, M.jetzt() - 200, 0
			k.dmg = 500
		end
	end
	local echt, geworfen = Spielstand.senden, 0
	Spielstand.senden = function(sp: any)
		if standLetzt and sp ~= b then
			geworfen += 1
			error("Prüfung: Senden misslingt")
		end
		return echt(sp)
	end
	local wVor = #M.warnungen
	local mVor = { [a] = Spielstand.von(a).st.matches, [b] = Spielstand.von(b).st.matches }
	for _, k in Kampf.liste do if k.spieler == a then k.k = 20 end end -- Ziel erreicht
	-- Das Treppchen kommt nur in der ersten Endmeldung mit, die nächste kann im selben Augenblick folgen: darum jede Meldung ansehen
	local ehrung, Stand, echtFire = false, Netz.holen("Stand"), M.meta.METH.FireClient
	M.meta.METH.FireClient = function(e: any, an: any, a: any, ...)
		if e == Stand and an == b and a.phase == "ende" and a.podest and #a.podest > 0 then ehrung = true end
		return echtFire(e, an, a, ...)
	end
	M.lauf(1)
	M.meta.METH.FireClient = echtFire
	local phase = standLetzt.phase
	Spielstand.senden = echt
	local da = Spielstand.von(a).st.matches - mVor[a] + Spielstand.von(b).st.matches - mVor[b]
	pruefe("Matchende: Misslingt das Senden bei einem Spieler, wird es gemeldet, alle bekommen ihren Lohn, und die Siegerehrung kommt", phase == "ende" and geworfen > 0 and da == 2 and #M.warnungen > wVor and ehrung,
		"Phase " .. phase .. ", abgerechnet " .. da .. " von 2, misslungen " .. geworfen .. ", Siegerehrung " .. tostring(ehrung))
	while #M.fehler > 0 do table.remove(M.fehler) end
	geht(a)
	geht(b)
	fehlerZeigen("Matchende mit Panne")
end)() end

-- Der Ablauf-Faden: Ein Fehler in der Meldung je Sekunde hielt bis R-4.1 den ganzen Server an (kein Match begann oder endete mehr). Zuletzt prüfen: Schlägt es fehl, steht alles
do (function()
	M.zurPause()
	local Lobby, Stand = geladen["server/Lobby"], Netz.holen("Stand")
	local s = kommt("Ablauf", 990131, 1)
	local echtFire, empf = M.meta.METH.FireClient, 0
	local kaputtFuer: any = nil
	M.meta.METH.FireClient = function(e: any, an: any, a: any, ...)
		if e == Stand then
			if an == kaputtFuer then error("Prüfung: Stand senden misslingt") end
			if an == s then empf += 1 end
		end
		return echtFire(e, an, a, ...)
	end
	local anzeigen, n1 = Lobby.anzeigen, 0
	local wVor = #M.warnungen
	Lobby.anzeigen = function() n1 += 1 error("Prüfung: Anzeige misslingt") end
	M.lauf(5)
	local mit = empf
	Lobby.anzeigen = anzeigen
	pruefe("Ablauf: Misslingt die Anzeige in der Lobby, bekommen trotzdem alle weiter jede Sekunde ihren Stand, und es steht im Protokoll (höchstens einmal je Sekunde)", mit >= 4 and n1 >= 4 and n1 <= 6 and #M.warnungen - wVor >= n1, mit .. " Stände in 5 s, " .. n1 .. " Fehler, " .. #M.warnungen - wVor .. " Warnungen")
	kaputtFuer, empf = ich, 0
	M.lauf(5)
	kaputtFuer = nil
	pruefe("Ablauf: Misslingt das Senden an einen Spieler, bekommen die anderen ihren Stand weiter", empf >= 4, empf .. " Stände in 5 s")
	-- Mitternacht: auch dort hält ein Fehler nichts an
	local senden = Spielstand.senden
	Spielstand.senden = function() error("Prüfung: Mitternacht misslingt") end
	M.zeitPlus = (M.zeitPlus or 0) + TAG
	M.lauf(2)
	Spielstand.senden = senden
	M.bis(function() return standLetzt.phase == "spiel" end, 150)
	-- Zombies spielt man auch allein, in allen anderen Spielarten füllen Bots auf
	pruefe("Ablauf: Nach all dem beginnt das nächste Match wie immer", standLetzt.phase == "spiel" and #Kampf.liste >= (if standLetzt.modus == "zm" then 1 else 2), "Phase " .. standLetzt.phase .. ", " .. standLetzt.modus .. ", " .. #Kampf.liste .. " Kämpfer")
	M.meta.METH.FireClient = echtFire
	while #M.fehler > 0 do table.remove(M.fehler) end
	geht(s)
	fehlerZeigen("Ablauf")
end)() end

print(if ok then "Alle " .. n .. " Spielstand-Prüfungen bestanden" else "FEHLER in den Spielstand-Prüfungen")
if not ok then error("Spielstand-Prüfungen fehlgeschlagen") end
