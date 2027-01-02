-- ===== Rundenregeln, Zusatz und der Haken für private Runden =====
M.studio = true
workspace:SetAttribute("TestModus", "tdm")
workspace:SetAttribute("TestKarte", 2)
workspace:SetAttribute("PauseStart", 3)
local Sp = game:GetService("Players")
local Fe, R, D, RD, F = holen("shared/Regelfelder"), holen("shared/Regeln"), holen("shared/Daten"), holen("shared/RaketenDaten"), holen("shared/Fortschritt")
local stand: { [any]: any } = {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Stand" then stand[sp] = a end
		return alt(self, sp, a, b, ...)
	end
end

-- ---------- 1) Nur Rechnungen ----------
do
	local t = Fe.sauber({ modus = "tdm", leben = 0 / 0, tempo = "viel", schwerkraft = 1, nurKopf = "ja", waffen = { sniper = true, quatsch = true }, erfunden = 5, ziel = 30, startWelle = 50, karte = 999 })
	pruefe("Wunsch voller Unsinn: Nur Erlaubtes bleibt", t.modus == "tdm" and t.leben == 100 and t.tempo == 100 and t.schwerkraft == 100 and t.nurKopf == false and t.erfunden == nil and t.ziel == 30 and t.startWelle == 1 and t.karte == 0
		and t.waffen.sniper == true and t.waffen.quatsch == nil)
	local heil = true
	for _, w in { false, 7, "x", {}, { modus = {} }, { modus = "zm", bots = 3 } } do
		local s = Fe.sauber(w)
		for _, f in Fe.FELDER do if s[f.id] == nil then heil = false end end
	end
	pruefe("Aus jedem Wunsch wird ein vollständiger Satz", heil)
	local pakete = true
	for _, p in Fe.PAKETE do
		for _, m in Fe.MODI do
			local w = table.clone(p.regeln)
			w.modus = w.modus or m
			local s = Fe.sauber(w)
			for id, v in p.regeln do
				if Fe.gilt(Fe.VON[id], s.modus) and type(v) ~= "table" and s[id] ~= v then pakete = false; print("    Paket " .. p.id .. ", " .. m .. ": " .. id) end
			end
		end
	end
	pruefe("Jedes Paket enthält nur einstellbare Werte", pakete)
	pruefe("Gun Game mit zwei Waffen wäre nach zwei Abschüssen vorbei: gilt nicht", Fe.sauber({ modus = "gg", waffen = { ak47 = true, m4 = true } }).waffen == true)
	pruefe("Karte: Klassik nie auf den riesigen, Blitz nur dort", (function()
		for i, k in D.KARTEN do
			if (Fe.sauber({ modus = "kl", karte = i }).karte == i) == (k.big == true) or (Fe.sauber({ modus = "bz", karte = i }).karte == i) ~= (k.big == true) then return false end
		end
		return true
	end)())
	pruefe("Bots, Spielerzahl, Karte und Teams ändern den Kampf nicht, Leben und Ziel schon",
		not Fe.veraendert(Fe.sauber({ modus = "tdm", bots = 2, spieler = 4, karte = 3, teams = "waehlen" })) and Fe.veraendert(Fe.sauber({ modus = "tdm", leben = 150 })) and Fe.veraendert(Fe.sauber({ modus = "tdm", ziel = 10 })))
end

skript("server/Main", sv)
local Kampf, RKs, Netz, Karten, G, Zu, Privat, Spielstand = geladen["server/Kampf"], geladen["server/Raketen"], geladen["shared/Netz"], geladen["server/Karten"], geladen["server/Rundenregeln"], geladen["server/Zusatz"], geladen["server/Privat"], geladen["server/Spielstand"]
M.karte = function() return Karten.ordner end
local function dazu(name: string, id: number): any
	local sp = M.spieler(name, id, false)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local ich, du = dazu("Eins", 3001), dazu("Zwei", 3002)
local function ruhe()
	for _, k in Kampf.liste do
		if k.spieler then k.stillSek = 0 end
		if k.bot then k.stunBis = 1e9 end
	end
end
local function bis(b: () -> any, hoechstens: number): boolean
	local ende = M.jetzt() + hoechstens
	while not b() do
		if M.jetzt() >= ende then return false end
		M.lauf(0.05, ruhe)
	end
	return true
end
local function zahl(f: (any) -> boolean): number
	local n = 0
	for _, k in Kampf.liste do if f(k) then n += 1 end end
	return n
end
local gerufen: { [string]: number } = {}
local function lauschen(m: any)
	for _, name in { "beginn", "los", "dazu", "aufgestellt", "schritt", "tot", "runde", "rundeAus", "ende", "weg", "geht", "werte" } do
		local alt = m[name]
		m[name] = function(...)
			gerufen[name] = (gerufen[name] or 0) + 1
			if alt then return alt(...) end
			return nil
		end
	end
end
lauschen(geladen["server/Tdmmehr"])
lauschen(geladen["server/Klmehr"])

-- ---------- 2) Öffentliches Match: alles wie immer ----------
bis(function() return stand[ich] and stand[ich].phase == "pause" end, 30)
pruefe("Normales Team-Deathmatch beginnt", bis(function() return stand[ich].phase == "spiel" and stand[ich].modus == "tdm" end, 90), stand[ich].modus)
M.lauf(1, ruhe)
do
	local k, s = Kampf.von(ich), stand[ich]
	pruefe("Normal: 100 Leben, Tempo 16,9, Schwerkraft 93,75, Ziel 50, 7 Minuten, sechs Kämpfer",
		k.maxHp == 100 and workspace.Gravity == 93.75 and s.ziel == 50 and s.rest > 410 and s.rest <= 420 and #Kampf.liste == 6 and k.werte.dmg == R.waffe(k.wi).dmg and k.werte.mag == R.waffe(k.wi).mag, #Kampf.liste .. " Kämpfer, " .. s.rest .. " s")
	pruefe("Normal: Der Stand trägt keine privaten Regeln", s.regeln == nil and s.privat == nil)
	pruefe("Zusatz: beginn, dazu, aufgestellt, los und schritt kommen an", gerufen.beginn == 1 and gerufen.los == 1 and (gerufen.dazu or 0) == 6 and (gerufen.aufgestellt or 0) >= 6 and (gerufen.schritt or 0) >= 5, gerufen.schritt)
	local gegner, freund = nil, nil
	for _, q in Kampf.liste do
		q.schutzBis = 0
		if q ~= k and q.team ~= k.team then gegner = q elseif q ~= k then freund = q end
	end
	Kampf.schaden(gegner, 20, k, false, nil, { fx = true })
	Kampf.schaden(freund, 20, k, false, nil, { fx = true })
	pruefe("Normal: 20 Schaden sind 20, das eigene Team ist unverwundbar", gegner.hp == 80 and freund.hp == 100, gegner.hp .. " / " .. freund.hp)
	-- ein Fehler im Zusatz hält nichts auf
	geladen["server/Tdmmehr"].treffer = function() error("Absicht") end
	Kampf.schaden(gegner, 20, k, false, nil, { fx = true })
	geladen["server/Tdmmehr"].treffer = nil
	pruefe("Ein Fehler im Zusatz hält den Treffer nicht auf", gegner.hp == 60 and Zu.fehler == 1, gegner.hp)
	table.clear(M.fehler)
end

-- ---------- 3) Private Runde ----------
local naechste: any = nil
Privat.an = true
Privat.warten = function(): any
	local n = naechste
	naechste = nil
	return n
end
local function schluss()
	Kampf.beiGGSieg(Kampf.liste[1])
	M.lauf(0.5)
	local s = stand[ich]
	bis(function() return stand[ich].phase == "pause" end, 60)
	return s
end
schluss()
pruefe("Nach dem Match: weg und ende kamen an", (gerufen.ende or 0) == 1 and (gerufen.weg or 0) >= 1)
M.lauf(30)
pruefe("Warteraum: Ohne den Gastgeber beginnt nichts, auch nach 30 s nicht", stand[ich].phase == "pause")
local function privat(regeln: any): boolean
	naechste = { modus = regeln.modus, karte = 2, regeln = regeln }
	return bis(function() return stand[ich].phase == "spiel" end, 10)
end
pruefe("Private Runde startet mit eigenen Regeln", privat({ modus = "tdm", leben = 200, tempo = 130, schwerkraft = 50, sprung = 200, schaden = 50, ziel = 3, zeit = 120, bots = 1, munition = "endlos", teamTreffbar = true, nachladen = 50, waffen = { sniper = true }, wieder = 1 }))
M.lauf(1, ruhe)
do
	local k, s = Kampf.von(ich), stand[ich]
	pruefe("Privat: Leben 200, Schwerkraft halb, Ziel 3, 2 Minuten; ein Bot bestellt, bei zwei Menschen kommen zwei, damit kein Team einen mehr hat", k.maxHp == 200 and k.hp == 200 and workspace.Gravity == 93.75 * 0.5 and s.ziel == 3 and s.rest <= 120 and s.rest > 110 and zahl(function(q) return q.bot end) == 2 and zahl(function(q) return q.team == 0 end) == 2,
		k.maxHp .. ", " .. zahl(function(q) return q.bot end) .. " Bot, " .. s.rest .. " s")
	local w = R.waffe(k.wi)
	pruefe("Privat: Alle tragen die erlaubte Waffe, Tempo, Sprung und Nachladen stimmen", D.WAFFEN[k.wi].id == "sniper" and math.abs(k.werte.spd - w.spd * 1.3) < 1e-9 and math.abs(k.hum.JumpHeight - 7.7) < 1e-9 and math.abs(k.werte.reload - w.reload / 2) < 1e-9)
	pruefe("Privat: Schaden und Feuerrate der Waffe selbst bleiben", k.werte.dmg == w.dmg and k.werte.rate == w.rate)
	pruefe("Privat: Der Stand nennt die Abweichungen", s.regeln ~= nil and s.regeln.leben == 200 and s.regeln.nurKopf == nil)
	local freund = nil
	for _, q in Kampf.liste do
		q.schutzBis = 0
		if q ~= k and q.team == k.team then freund = q end
	end
	local gegner: any = nil
	for _, q in Kampf.liste do if q.team ~= k.team then gegner = q end end
	Kampf.schaden(gegner, 40, k, false, nil, { fx = true })
	pruefe("Privat: halber Schaden", gegner.hp == 180, gegner.hp)
	if freund then
		local vor = k.k
		Kampf.schaden(freund, 1000, k, false, nil, { fx = true })
		pruefe("Privat: Das eigene Team ist treffbar, zählt aber nicht als Abschuss", not freund.lebt and k.k == vor)
	end
	local kn = Spielstand.von(ich).kn
	for _ = 1, 3 do
		gegner.lebt = true
		Kampf.tot(gegner, k, false, true)
	end
	pruefe("Privat: Das Ziel 3 beendet das Match", stand[ich].phase == "ende", stand[ich].phase)
	pruefe("Privat: Das Können (für die Stärke der Bots) bleibt unberührt", Spielstand.von(ich).kn == kn)
	local e = stand[ich].ergebnis
	pruefe("Privat mit geänderten Regeln: kein Lohn", e ~= nil and e.privat == 0 and e.xp == 0 and e.coins == 0, e and e.coins)
end
bis(function() return stand[ich].phase == "pause" end, 60)
pruefe("Danach ist die Lobby wieder normal", workspace.Gravity == 93.75 and G.privat == false and not Fe.veraendert(G.satz))

-- Nur Kopftreffer
pruefe("Zweite private Runde", privat({ modus = "dm", nurKopf = true, bots = 0 }))
M.lauf(1, ruhe)
do
	local k, q = Kampf.von(ich), Kampf.von(du)
	q.schutzBis = 0
	Kampf.schaden(q, 30, k, false, nil, { fx = true })
	local rumpf = q.hp
	Kampf.schaden(q, 30, k, true, nil, { fx = true })
	pruefe("Nur Kopftreffer: Rumpf zählt nicht, Kopf schon; ohne Bots stehen nur die beiden da", rumpf == 100 and q.hp == 70 and #Kampf.liste == 2, #Kampf.liste)
end
schluss()

-- Lohn: normale Regeln und ein zweiter echter Spieler: die Hälfte, höchstens die Tagesgrenze, und nichts für Erfolge
pruefe("Dritte private Runde mit normalen Regeln", privat({ modus = "dm", bots = 2 }))
M.lauf(70, ruhe)
do
	local k, p = Kampf.von(ich), Spielstand.von(ich)
	k.k, k.d = 8, 900
	local matches, kills, xp = p.st.matches, p.st.kills, p.xp
	local voll = F.belohnung({ modus = "dm", k = 8, d = 900, hs = k.hs, bs = k.bs, t = M.jetzt() - k.start, sieg = false, online = true, menschen = 2, ende = true })
	Kampf.beiGGSieg(Kampf.von(du))
	M.lauf(0.3)
	local e = stand[ich].ergebnis
	pruefe("Halber Lohn, nichts für Statistik und Erfolge", e ~= nil and e.privat == 0.5 and e.xp > 0 and e.xp <= voll.xp / 2 + 60 and p.xp == xp + e.xp and p.st.matches == matches and p.st.kills == kills and e.kiste == nil and #e.waffen == 0, e and (e.xp .. " von " .. voll.xp))
	local summe = 0
	for _ = 1, 60 do summe += Spielstand.abrechnen(ich, { anteil = 0.5, modus = "dm", k = 20, d = 3000, hs = 5, bs = 5, t = 360, sieg = true, online = true, menschen = 2, ende = true, jeWaffe = {} }).xp end
	pruefe("Tagesgrenze: 60 weitere Matches bringen zusammen höchstens 2.000 XP", summe + e.xp == Spielstand.PRIVAT_TAG.x and p.pv.c == Spielstand.PRIVAT_TAG.c, summe .. " XP, " .. p.pv.c .. " Coins")
end
bis(function() return stand[ich].phase == "pause" end, 60)

-- Verlängerung und Wartezeit aus dem Zusatz (Überstunde, goldener Abschuss, Aufholhilfe)
do
	local T = geladen["server/Tdmmehr"]
	local rufe = 0
	T.nachspiel = function(): number?
		rufe += 1
		return if rufe == 1 then 10 else nil
	end
	T.wiederSek = function(): number? return 2 end
	pruefe("Vierte private Runde: 60 s", privat({ modus = "tdm", zeit = 60, bots = 2 }))
	local ab = M.jetzt()
	pruefe("Zusatz bestimmt die Wartezeit, Bots sehen normal weit", Kampf.wiederSek(Kampf.liste[1]) == 2 and Kampf.sichtWeit == 160)
	bis(function() return stand[ich].phase ~= "spiel" end, 90)
	local lang = M.jetzt() - ab
	pruefe("Verlängerung: einmal 10 s dazu, dann ist Schluss", rufe == 2 and lang > 67 and lang < 73, lang)
	T.nachspiel, T.wiederSek = nil, nil
end
bis(function() return stand[ich].phase == "pause" end, 60)

-- Klassik: Startkarten, Rundensiege, Auflage einer Sonderrunde
gerufen = {}
geladen["server/Klmehr"].runde = function(nr) gerufen.runde = nr; G.auflegen({ schwerkraft = 35, leben = 50, schaden = 7 }) end
pruefe("Klassik privat", privat({ modus = "kl", startKarten = 3, ziel = 1, bots = 1 }))
M.lauf(0.5, ruhe)
do
	local k = Kampf.von(ich)
	local n = 0
	for _, x in k.ups do n += x end
	pruefe("Klassik: Jeder beginnt mit drei Fähigkeiten, die Auflage gilt schon in Runde 1", n == 3 and gerufen.runde == 1 and math.abs(workspace.Gravity - 93.75 * 0.35) < 1e-9 and k.maxHp == R.perkWerte(k.ups).maxHp / 2, n)
	pruefe("Auflage: Was es nicht als Einstellung gibt, wird zur Vorgabe", G.wert("schaden") == 100)
end
geladen["server/Klmehr"].runde = nil
for _, k in table.clone(Kampf.liste) do if k ~= Kampf.von(ich) and k.lebt then Kampf.tot(k, nil, false) end end
pruefe("Klassik: Ein Rundensieg reicht, danach ist die Auflage weg", bis(function() return stand[ich].phase == "ende" end, 15) and bis(function() return stand[ich].phase == "pause" end, 60) and workspace.Gravity == 93.75)

-- Raketenkrieg
pruefe("Raketenkrieg privat", privat({ modus = "rk", startSchrott = 2000, kern = 50, einkommen = 200, raketen = { spatz = true }, teamGroesse = 1 }))
M.lauf(0.3, ruhe)
do
	local k = Kampf.von(ich)
	pruefe("Raketenkrieg: eins gegen eins, halber Kern, 2.000 Schrott, doppeltes Einkommen, nur der Spatz", #Kampf.liste == 2 and RKs.seiten[1].mhp == R.rkKern(3) / 2 and k.schrott >= 2000 and k.schrott < 2100 and RKs.einkommen(k) == 2 * RD.EINKOMMEN and RKs.warum(k, 5) == "" and RKs.warum(k, 6) == "aus",
		#Kampf.liste .. ", " .. RKs.seiten[1].mhp .. ", " .. k.schrott)
	pruefe("Raketenkrieg: Nummern 30 bis 59 gehören dem Zusatz – 30 ist der Störsender, unbekannte sind aus", RKs.warum(k, 30) == "" and RKs.kaufen(k, 45) == "aus")
end
fehlerZeigen("Rundenregeln")
print(if ok then "\nRundenregeln: alles in Ordnung (" .. n .. " Prüfungen)" else "\nRundenregeln: FEHLER")
if not ok then error("Rundenregeln: rot") end
