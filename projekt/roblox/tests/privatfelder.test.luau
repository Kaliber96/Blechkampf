-- ===== Jede Einstellung wirkt, öffentliche Runden bleiben unberührt =====
-- Den Warteraum spielt hier die Prüfung selbst (Privat.warten); geprüft wird, was das Match aus den Einstellungen macht.
M.studio = true
workspace:SetAttribute("TestModus", "dm")
workspace:SetAttribute("PauseStart", 2)
local Sp = game:GetService("Players")
local Fe, R, D, RD = holen("shared/Regelfelder"), holen("shared/Regeln"), holen("shared/Daten"), holen("shared/RaketenDaten")
local stand: { [any]: any } = {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Stand" then stand[sp] = a end
		return alt(self, sp, a, b, ...)
	end
end
skript("server/Main", sv)
local Kampf, RKs, Karten, G, Zu, Privat, Spielstand = geladen["server/Kampf"], geladen["server/Raketen"], geladen["server/Karten"], geladen["server/Rundenregeln"], geladen["server/Zusatz"], geladen["server/Privat"], geladen["server/Spielstand"]
M.karte = function() return Karten.ordner end
local function dazu(name: string, id: number): any
	local sp = M.spieler(name, id, false)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local ich, du = dazu("Eins", 3001), dazu("Zwei", 3002)
local function ruhe()
	for _, k in Kampf.liste do
		if k.spieler then
			k.stillSek = 0
			if k.lebt then k.hp = math.max(k.hp, 1) end
		end
		if k.bot or k.zombie then k.stunBis = 1e9 end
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
local ZEIT = { dm = 300, tdm = 420, gg = 0, bz = 0, kl = 0, rk = 0 } -- (die öffentliche Länge misst die Prüfung gleich selbst)
local naechste: any = nil
local altWarten = Privat.warten
local function warteraum(an: boolean)
	Privat.an = an
	Privat.warten = if an then function(): any
		local n = naechste
		naechste = nil
		return n
	end else altWarten
end
local function schluss()
	for _, k in Kampf.liste do if not k.zombie then Kampf.beiGGSieg(k) break end end
	M.lauf(0.5)
	bis(function() return stand[ich].phase == "pause" end, 60)
end
local function privat(regeln: any): boolean
	warteraum(true)
	naechste = { modus = regeln.modus, karte = if regeln.modus == "bz" then 3 else 2, regeln = regeln }
	return bis(function() return stand[ich].phase == "spiel" and stand[ich].modus == regeln.modus end, 15) and (M.lauf(0.6, ruhe) :: any or true)
end
local function oeffentlich(modus: string): boolean
	warteraum(false)
	workspace:SetAttribute("TestModus", modus)
	-- die Portale wurden mit der alten Spielart gewürfelt: einmal neu, wie nach einem Match
	for _, w in Privat.welt.Z.wahl do w.modus = modus end
	return bis(function() return stand[ich].phase == "spiel" and stand[ich].modus == modus end, 40) and (M.lauf(0.6, ruhe) :: any or true)
end
-- Was ein Match gerade an Zahlen hat; zweimal öffentlich gemessen (vor und nach den privaten) muss es gleich sein
local function messen(): any
	local k, s = Kampf.von(ich), stand[ich]
	local w, roh = k.werte, R.waffe(k.wi, k.att)
	return { leben = k.maxHp, sprung = k.hum.JumpHeight, schwer = workspace.Gravity, ziel = s.ziel, sek = Privat.welt.Z.bis - Privat.welt.Z.start, wieder = Kampf.wiederSek(k), n = zahl(function(q) return not q.zombie end), schrott = RD.START, extra = Zu.jetzt ~= nil,
		regeln = s.regeln, tempo = w.spd / roh.spd, mag = w.mag / roh.mag, laden = w.reload / roh.reload, klSek = Privat.welt.Z.kl.bis - M.jetzt(), kern = if s.modus == "rk" then RKs.seiten[1].mhp else 0 }
end
bis(function() return stand[ich] and stand[ich].phase == "pause" end, 30)
local function gleich(a: any, b: any): string?
	for id, v in a do
		if id == "klSek" then continue end
		if type(v) == "number" and math.abs(v - (b[id] or 0 / 0)) > 1e-6 or type(v) == "boolean" and v ~= b[id] then return id .. ": " .. tostring(v) .. " / " .. tostring(b[id]) end
	end
	return if b.regeln ~= nil or a.regeln ~= nil then "Regeln im Stand" else nil
end

local vorher: { [string]: any } = {}
for _, m in Fe.MODI do
	if oeffentlich(m) then vorher[m] = messen() end
	schluss()
end
do
	local n = 0
	for _ in vorher do n += 1 end
	pruefe("Alle sieben Spielarten laufen öffentlich an", n == 7, n)
end

-- ---------- Was in jeder Spielart gilt ----------
for _, m in Fe.MODI do
	local wunsch = { modus = m, leben = 200, tempo = 130, sprung = 200, schwerkraft = 50, nachladen = 50, munition = "doppelt", schaden = 50, zeit = 120, wieder = if m == "rk" then 8 else 5, bots = 2, botStaerke = 1, extras = false, ziel = 3 }
	local da = privat(wunsch)
	local v = vorher[m]
	pruefe(m .. ": private Runde beginnt", da and v ~= nil)
	if not (da and v) then continue end
	local j = messen()
	pruefe(m .. ": " .. (if m == "bz" then "Leben unverändert" else "doppeltes Leben") .. ", Tempo 130 %, Sprung 200 %, halbe Schwerkraft", math.abs(j.leben - v.leben * (if m == "bz" then 1 else 2)) < 1e-6 and math.abs(j.tempo - v.tempo * 1.3) < 1e-6 and math.abs(j.sprung - v.sprung * 2) < 1e-6 and math.abs(j.schwer - v.schwer / 2) < 1e-6,
		string.format("%g/%g Leben, %g/%g Tempo, %g/%g Sprung", j.leben, v.leben, j.tempo, v.tempo, j.sprung, v.sprung))
	pruefe(m .. ": doppeltes Magazin, halbe Nachladezeit", math.abs(j.mag - v.mag * 2) < 1e-6 and math.abs(j.laden - v.laden / 2) < 1e-6, j.mag .. " / " .. j.laden)
	do
		local k, q = Kampf.von(ich), nil
		for _, x in Kampf.liste do
			if x ~= k and x.lebt and (x.team ~= k.team or m == "dm" or m == "gg" or m == "bz" or m == "kl") then q = x end
		end
		if q then
			q.schutzBis, q.ghostBis = 0, 0
			local vor = q.hp
			Kampf.schaden(q, 20, k, false, nil, { fx = true })
			if m == "bz" then pruefe("bz: Hier reicht immer ein Treffer, Leben und Schaden sind darum nicht einstellbar", not q.lebt) else pruefe(m .. ": halber Schaden", math.abs(vor - q.hp - 10) < 1e-6, vor - q.hp) end
		elseif m ~= "zm" then
			pruefe(m .. ": halber Schaden", false, "kein Gegner da")
		end
	end
	if Fe.gilt(Fe.VON.zeit, m) then pruefe(m .. ": zwei Minuten statt " .. math.floor((if m == "kl" then v.klSek else v.sek) + 0.7) .. " s", if m == "kl" then j.klSek > 110 and j.klSek <= 120 else math.abs(j.sek - 120) < 0.1, if m == "kl" then j.klSek else j.sek) end
	if Fe.gilt(Fe.VON.ziel, m) then pruefe(m .. ": Ziel 3 statt " .. tostring(v.ziel), j.ziel == 3 and v.ziel ~= 3, j.ziel) end
	if Fe.gilt(Fe.VON.wieder, m) then pruefe(m .. ": " .. wunsch.wieder .. " Sekunden bis zum Wiederkommen statt " .. tostring(v.wieder), j.wieder == wunsch.wieder and v.wieder ~= wunsch.wieder, j.wieder) end
	if Fe.gilt(Fe.VON.bots, m) then pruefe(m .. ": genau zwei Bots", j.n == 4 and zahl(function(q) return q.bot == true end) == 2, j.n) end
	if Fe.gilt(Fe.VON.botStaerke, m) then
		local b
		for _, x in Kampf.liste do if x.bot then b = x end end
		local leicht = b and Kampf.botWerte(b, Kampf.von(ich))
		G.satz.botStaerke = 3
		local schwer = b and Kampf.botWerte(b, Kampf.von(ich))
		G.satz.botStaerke = 1
		pruefe(m .. ": leichte Bots rechnen anders als schwere", leicht ~= nil and leicht ~= schwer and G.botKoennen() == 0.3)
	end
	if Fe.gilt(Fe.VON.extras, m) then pruefe(m .. ": ohne Extras ruht alles Neue der Spielart", j.extra == false and v.extra == true) end
	schluss()
end

-- ---------- Nur Kopftreffer ----------
for _, m in { "dm", "tdm", "gg", "bz", "kl", "rk" } do
	if not privat({ modus = m, nurKopf = true, bots = 2 }) then pruefe(m .. ": nur Kopf", false, "beginnt nicht") continue end
	local k, q = Kampf.von(ich), nil
	for _, x in Kampf.liste do if x ~= k and x.lebt and (x.team ~= k.team or (m ~= "tdm" and m ~= "rk")) then q = x end end
	q.schutzBis = 0
	local vor = q.hp
	Kampf.schaden(q, 20, k, false, nil, { fx = true })
	local rumpf = q.hp
	Kampf.schaden(q, 20, k, true, nil, { fx = true })
	pruefe(m .. ": Rumpftreffer zählt nicht, Kopftreffer schon", rumpf == vor and q.hp < vor)
	schluss()
end

-- ---------- Teams ----------
for _, m in { "tdm", "rk" } do
	G.teamWunsch[3001], G.teamWunsch[3002] = 1, 1
	pruefe(m .. ": Teams selbst gewählt – beide zusammen in Rot", privat({ modus = m, teams = "waehlen", teamGroesse = 2 }) and Kampf.von(ich).team == 1 and Kampf.von(du).team == 1)
	pruefe(m .. ": Teamgröße 2 füllt auf zwei gegen zwei auf", zahl(function(q) return q.team == 0 end) == 2 and zahl(function(q) return q.team == 1 end) == 2)
	local k, q = Kampf.von(ich), Kampf.von(du)
	q.schutzBis = 0
	Kampf.schaden(q, 20, k, false, nil, { fx = true })
	pruefe(m .. ": Das eigene Team bleibt unverwundbar", q.hp == q.maxHp)
	schluss()
	privat({ modus = m, teams = "waehlen", teamTreffbar = true })
	k, q = Kampf.von(ich), Kampf.von(du)
	q.schutzBis = 0
	Kampf.schaden(q, 20, k, false, nil, { fx = true })
	pruefe(m .. ": … außer man stellt es ein", q.team == k.team and q.hp == q.maxHp - 20, q.hp)
	schluss()
	table.clear(G.teamWunsch)
	local zusammen, n = 0, 12
	for _ = 1, n do
		privat({ modus = m, teams = "zufall", bots = 2 })
		if Kampf.von(ich).team == 0 then zusammen += 1 end
		schluss()
	end
	pruefe(m .. ": Zufallsteams wechseln von Runde zu Runde", zusammen > 0 and zusammen < n, zusammen .. " von " .. n .. " Mal Team 0")
end

-- ---------- Waffen, feste Karte ----------
for _, m in { "dm", "tdm", "gg", "bz" } do
	local an = { shotgun = true, sniper = true, ak47 = true }
	for id in an do if not table.find(Fe.VON.waffen.liste :: any, id) then an[id] = nil end end
	local l = {}
	for _, id in Fe.VON.waffen.liste :: any do if #l < 3 and id ~= "blaster" then table.insert(l, id) end end
	local w = {}
	for _, id in l do w[id] = true end
	privat({ modus = m, waffen = w, bots = 4 })
	local gut = true
	for _, k in Kampf.liste do if not w[D.WAFFEN[k.wi].id] then gut = false end end
	pruefe(m .. ": Alle tragen nur erlaubte Waffen", gut, table.concat(l, ", "))
	schluss()
end
for _, m in Fe.MODI do
	if not Fe.gilt(Fe.VON.karte, m) then continue end
	local nr
	for i = #D.KARTEN, 1, -1 do if Fe.karteErlaubt(m, i) then nr = i break end end
	warteraum(true)
	naechste = { modus = m, karte = nr, regeln = { modus = m, karte = nr } }
	bis(function() return stand[ich].phase == "spiel" end, 15)
	pruefe(m .. ": spielt auf der gewählten Karte", stand[ich].karte == D.KARTEN[nr].n and G.festeKarte() == nr, stand[ich].karte)
	schluss()
end

-- ---------- Klassik, Raketenkrieg, Zombies ----------
do
	privat({ modus = "kl", karten = 2, startKarten = 5, bots = 1 })
	local k, n = Kampf.von(ich), 0
	for _, x in k.ups do n += x end
	pruefe("kl: fünf Fähigkeiten zum Start", n == 5, n)
	for _, x in table.clone(Kampf.liste) do
		if x ~= Kampf.von(du) and x.lebt then
			x.schutzBis = 0
			x.ups = {}
			-- mehrmals: Ausweichen, Energieschild oder Phönix aus den zufälligen Startkarten fangen sonst den einen Treffer ab
			for _ = 1, 30 do if x.lebt then Kampf.schaden(x, 1e6, Kampf.von(du), true, nil, { fx = true }) end end
		end
	end
	bis(function() return stand[ich].klWahl ~= nil end, 15)
	pruefe("kl: zwei Karten je Wahl", stand[ich].klWahl ~= nil and #stand[ich].klWahl == 2, stand[ich].klWahl and #stand[ich].klWahl)
	schluss()
	privat({ modus = "rk", startSchrott = 1000, einkommen = 200, kern = 200, raketen = { spatz = true } })
	k = Kampf.von(ich)
	pruefe("rk: 1.000 Schrott, doppelter Kern", k.schrott >= 1000 and k.schrott < 1060 and math.abs(RKs.seiten[1].mhp - vorher.rk.kern * 2) <= 1, k.schrott .. ", Kern " .. RKs.seiten[1].mhp .. " statt " .. vorher.rk.kern)
	schluss()
	-- Zombies: gleiche Welle einmal normal, einmal mit Einstellungen
	local function welle(regeln: any): any
		privat(regeln)
		M.lauf(1.2, ruhe)
		local kaufen = { pause = stand[ich].zm.pause, punkte = Kampf.von(ich).punkte } -- vor der ersten Welle: Zeit und Geld zum Einkaufen
		bis(function() return zahl(function(q) return q.zombie == true end) > 0 end, 30)
		local z
		for _, x in Kampf.liste do if x.zombie and not x.istBoss and not z then z = x end end
		local Z, zu = Privat.welt.Z, holen("server/Zombies").zustand
		local b = zu.bosse[1]
		local e = { kaufen = kaufen, r = Z.runde, leben = zu.werte.leben, hieb = zu.werte.hieb, echt = if z then z.hieb else nil, punkte = Kampf.von(ich).punkte, boss = #zu.bosse + #zu.bossOffen, bossHp = b and b.maxHp, bossH = b and b.b and b.b.h, da = z ~= nil }
		schluss()
		return e
	end
	local a, b = welle({ modus = "zm" }), welle({ modus = "zm", haerte = 200 })
	pruefe("zm: normal beginnt es mit Welle 1 und 500 Punkten", a.r == 1 and a.punkte == 500 and a.da, a.r .. " / " .. a.punkte)
	pruefe("zm: Härte 200 % verdoppelt Leben und Hieb der Zombies", math.abs(b.leben - a.leben * 2) < 1e-6 and math.abs(b.hieb - a.hieb * 2) < 1e-6 and b.echt == b.hieb, string.format("%g statt %g, %g statt %g", b.leben, a.leben, b.hieb, a.hieb))
	local c, d = welle({ modus = "zm", startWelle = 10 }), welle({ modus = "zm", startWelle = 10, bosse = "keine" })
	local Wel = holen("server/Wellen")
	pruefe("zm: Start mit Welle 10, dafür das Startgeld, das ein Neuer dort bekäme", c.r == 10 and c.punkte == Wel.startgeld(10) and c.punkte > 2000, c.r .. " / " .. c.punkte)
	pruefe("zm: Vor der späteren ersten Welle ist das Geld schon da und Zeit zum Einkaufen", (c.kaufen.pause or 0) >= 15 and c.kaufen.punkte == c.punkte and a.kaufen.pause == nil, tostring(c.kaufen.pause) .. " s, " .. c.kaufen.punkte)
	pruefe("zm: Welle 10 hat einen Boss, mit „keine“ nicht", c.boss == 1 and d.r == 10 and d.boss == 0, c.boss .. " / " .. d.boss)
	local g = welle({ modus = "zm", startWelle = 10, haerte = 50 })
	pruefe("zm: Härte gilt auch für den Boss (halbes Leben, halbe Wucht)", c.bossHp and g.bossHp and math.abs(g.bossHp * 2 - c.bossHp) < 1e-6 and math.abs(g.bossH * 2 - c.bossH) < 1e-6, tostring(g.bossHp) .. " statt " .. tostring(c.bossHp))
	-- „Viele Bosse“: jede dritte Welle; die Höhepunkte bleiben. Danach (normale Regeln) ist der Plan wieder der alte
	local function plan(): string
		local t = {}
		for r = 1, 100 do if Wel.bosse(r)[1] then table.insert(t, r) end end
		return table.concat(t, " ")
	end
	local normal = plan()
	G.beginn("zm", { bosse = "oft" }, true)
	local oft, drei, titan = plan(), true, Wel.bosse(100)[1] == "titan" and #Wel.bosse(75) == 2
	for r = 1, 100 do drei = drei and (Wel.bosse(r)[1] ~= nil) == (r % 3 == 0 or r == 50 or r == 75 or r == 100) end
	G.beginn("zm", { bosse = "keine" }, true)
	local keine = plan()
	G.ende()
	pruefe("zm: „Viele Bosse“ bringt jede dritte Welle einen, 50, 75 und 100 bleiben; „Ohne Bosse“ gar keinen; danach gilt wieder der gewohnte Plan", drei and titan and keine == "" and plan() == normal and string.sub(normal, 1, 14) == "10 20 30 35 40", string.sub(oft, 1, 30) .. " …")
end

-- ---------- Danach ist öffentlich alles Zahl für Zahl wie vorher ----------
for _, m in Fe.MODI do
	local da = oeffentlich(m)
	local f = if da and vorher[m] then gleich(vorher[m], messen()) else "beginnt nicht"
	pruefe(m .. ": öffentliche Runde nach den privaten unverändert", f == nil, f)
	schluss()
end
-- ---------- Ein Spieler fälscht Eingaben: Im öffentlichen Spiel ändert sich nichts ----------
do
	local da = oeffentlich("dm")
	local vor = messen()
	local Netz = game:GetService("ReplicatedStorage"):FindFirstChild("Aktion", true)
	local boese: { any } = { "regeln", "erstellen", "los", "gast", "raus", "team", "stimme", "beitreten", "oeffnen", "eigene", "heim", 7, true, {} }
	for _, was in boese do
		for _, wert in { { leben = 500, tempo = 150, schaden = 300, nurKopf = true }, 3002, "K7M4R2", 0 / 0, string.rep("x", 5000), false } :: { any } do Netz.OnServerEvent:Fire(ich, "privat", was, wert) end
	end
	M.lauf(1, ruhe)
	local f = if da then gleich(vor, messen()) else "beginnt nicht"
	pruefe("84 gefälschte Eingaben „privat“: Runde, Regeln und Mitspieler bleiben, wie sie sind", f == nil and G.privat == false and Privat.an == false and #Sp:GetPlayers() == 2, f)
	schluss()
end
fehlerZeigen("Einstellungen")
print(if ok then "✓ privatfelder: " .. n .. " Prüfungen" else "✗ privatfelder: Fehler oben (" .. n .. " Prüfungen)")
if not ok then error("privatfelder") end
