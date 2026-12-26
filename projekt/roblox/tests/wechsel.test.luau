-- ===== Kommen, Gehen, Kartenwechsel: am echten Server mit mehreren Menschen, die Vorschau der XP auch mit dem Spieler-Teil des Ersten =====
-- Ohne das Merkmal „PauseStart“: Nur so wartet die Lobby wie im echten Spiel auf die erste Stimme.
M.studio = true
local Sp = game:GetService("Players")
local D, F = holen("shared/Daten"), holen("shared/Fortschritt")
workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
-- Was der Server jedem Einzelnen schickt
local stand: { [any]: any } = {}
local gemeldet: { [any]: { string } } = {} -- wer hier eine Liste hat, dessen Meldungen werden mitgeschrieben
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, ...)
		if self.Name == "Stand" then stand[sp] = a end
		if self.Name == "Meldung" and gemeldet[sp] then table.insert(gemeldet[sp], tostring(a)) end
		return alt(self, sp, a, ...)
	end
end
local NORMAL, GROSS = 2, 0
for i, k in D.KARTEN do
	if k.big and GROSS == 0 then GROSS = i end
end
-- Welches Match das nächste wird. Die Portale werden am Ende des laufenden gewürfelt, darum vorher aufrufen
local function naechstes(modus: string, karte: number?)
	workspace:SetAttribute("TestModus", modus)
	workspace:SetAttribute("TestKarte", karte or NORMAL)
end
naechstes("kl")
skript("server/Main", sv)
local Kampf, Karten, Lobby, Spielstand, Netz = geladen["server/Kampf"], geladen["server/Karten"], geladen["server/Lobby"], geladen["server/Spielstand"], geladen["shared/Netz"]
M.karte = function() return Karten.ordner end
geladen["server/Klmehr"].WERTE.gold = 0 -- eine Goldkarte gibt zwei Stufen auf einmal; hier wird gezählt, ob alle gleich viele haben
-- Jede Abrechnung am Matchende mitschreiben: was der Server meldet (e) und was gutgeschrieben wird (x)
local lohn: { [string]: any } = {}
do
	local alt = Spielstand.abrechnen
	Spielstand.abrechnen = function(sp: any, e: any)
		local x = alt(sp, e)
		lohn[sp.Name] = { e = e, x = x }
		return x
	end
end
local function tun(sp: any, ...: any) Netz.holen("Aktion").OnServerEvent:Fire(sp, ...) end
local nummer = 4000
local function dazu(name: string, lokal: boolean?): any
	nummer += 1
	local sp = M.spieler(name, nummer, lokal == true)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local function weg(sp: any)
	Sp.PlayerRemoving:Fire(sp)
	sp.Parent = nil
end
local ich = dazu("Eins", true)
-- Bots und Zombies stehen still (außer bei der Wegsuche), kein Mensch fällt von selbst, und niemand gilt als untätig (außer, wer in „faul“ steht)
local faul: { [any]: boolean } = {}
local still = true
local function lauf(sek: number, jeBild: (() -> ())?)
	M.lauf(sek, function()
		for _, k in Kampf.liste do
			if k.spieler then
				if not faul[k.spieler] then k.stillSek = 0 end
				if k.lebt then k.hp = k.maxHp end
			else
				k.stunBis = if still then 1e9 else 0
			end
		end
		if jeBild then jeBild() end
	end)
end
local function bis(b: () -> any, hoechstens: number): boolean
	local ende = M.jetzt() + hoechstens
	while not b() do
		if M.jetzt() >= ende then return false end
		lauf(0.09)
	end
	return true
end
local function phase(): string return stand[ich].phase end
-- Das laufende Match zu Ende bringen (danach gilt, was „naechstes“ sagt), bis alle wieder in der Lobby stehen
local function zurLobby(sieger: any?)
	if phase() == "spiel" then Kampf.beiGGSieg(sieger or Kampf.liste[1]) end
	bis(function() return phase() == "pause" end, 40)
	lauf(0.3)
end
local function beginn(modus: string)
	for _, sp in Sp:GetPlayers() do tun(sp, "stimme", 1) end
	local da = bis(function() return phase() == "spiel" and Kampf.von(ich) ~= nil end, 30)
	assert(da and stand[ich].modus == modus, "Match „" .. modus .. "“ beginnt nicht: " .. phase() .. ", " .. tostring(stand[ich].modus))
end
-- Tut im Match zwei Minuten lang nichts (die Uhr dafür wird vorgestellt) und steht dann in der Lobby
local function untaetig(sp: any): boolean
	faul[sp] = true
	Kampf.von(sp).stillSek = 1000
	lauf(0.6)
	return Lobby.hat(sp) and Kampf.von(sp) == nil
end
local function zurueck(sp: any)
	faul[sp] = nil
	tun(sp, "laden")
	lauf(0.3)
end
local function stufen(sp: any): number
	local k, s = Kampf.von(sp), 0
	if not k then return -1 end
	for _, x in k.ups do s += x end
	return s
end
local function onlineZahl(sp: any): number return Spielstand.von(sp).st.onl or 0 end

-- Bricht ein Abschnitt ab, ist das rot, und die übrigen laufen trotzdem
local function abschnitt(name: string, f: () -> ())
	local gut, warum = xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not gut then pruefe("Abschnitt „" .. name .. "“ läuft durch", false, warum) end
	still = true
	table.clear(faul)
	fehlerZeigen(name)
end

-- ---------- Lobby: Geht der einzige Wähler, wartet sie wieder auf die erste Stimme ----------
abschnitt("Lobby", function()
	local b, c = dazu("Berta"), dazu("Carl")
	lauf(1)
	local vorher = stand[ich].wartet
	-- Zwei haben gewählt, einer davon geht: Der Start läuft weiter
	tun(b, "stimme", 1)
	tun(c, "stimme", 2)
	lauf(1)
	weg(b)
	lauf(1)
	local laeuftWeiter = stand[ich].wartet == false and stand[ich].rest > 0
	-- Jetzt geht auch der letzte Wähler
	weg(c)
	lauf(1)
	local s = stand[ich]
	pruefe("Lobby: Geht der Letzte, der gewählt hatte, hält der Start an und die Lobby wartet wieder auf eine Stimme (vorher, mit einer übrigen Stimme, läuft er weiter)", vorher == true and laeuftWeiter and s.phase == "pause" and s.wartet == true and s.rest == 0,
		"Uhr läuft mit einer Stimme " .. tostring(laeuftWeiter) .. ", ohne Stimme wartet " .. tostring(s.wartet) .. ", noch " .. tostring(s.rest) .. " s")
	lauf(22)
	local ohneStimme = phase()
	tun(ich, "stimme", 1)
	local los = bis(function() return phase() == "spiel" end, 21)
	pruefe("Lobby: Wer nie gewählt hat, wird nicht in ein gewürfeltes Match geworfen; mit seiner Stimme geht es los", ohneStimme == "pause" and los, "nach 22 s ohne Stimme: " .. ohneStimme)
end)

-- ---------- Klassik: Wer untätig war, steht danach nicht schlechter da ----------
abschnitt("Klassik", function()
	naechstes("kl")
	zurLobby()
	local b, c = dazu("Dora"), dazu("Emil")
	lauf(0.3)
	beginn("kl")
	-- Alle außer Dora fallen; wer Karten hat, nimmt die erste. Zurück, sobald die nächste Runde läuft
	local function fallen()
		for _, k in table.clone(Kampf.liste) do
			if k.lebt and k.spieler ~= b then Kampf.tot(k, nil, false) end
		end
	end
	local function waehlen(wer: { any })
		local r = stand[b].runde
		bis(function()
			for _, sp in wer do
				if stand[sp].klWahl then tun(sp, "perk", 1) end
			end
			return stand[b].runde > r
		end, 40)
		lauf(0.3)
	end
	-- 1) Emil hat seine Karten offen und ist gerade nicht am Gerät
	fallen()
	bis(function() return stand[b].klPhase == "wahl" and stand[c].klWahl ~= nil end, 10)
	local offen = stand[c].klWahl ~= nil and stufen(c) == 0
	local inLobby = untaetig(c)
	zurueck(c)
	waehlen({ ich, b, c })
	pruefe("Klassik: Wer mit offenen Karten in die Lobby gestellt wird, verliert sie nicht – in der nächsten Runde hat er wie alle genau eine Fähigkeit", offen and inLobby and stufen(ich) == 1 and stufen(b) == 1 and stufen(c) == 1,
		string.format("Eins %d, Dora %d, Emil (war untätig) %d", stufen(ich), stufen(b), stufen(c)))
	-- 2) Emil verpasst zwei Runden, dann kommt er zurück; im selben Augenblick kommt ein Fremder neu dazu
	inLobby = untaetig(c)
	for _ = 1, 2 do
		fallen()
		waehlen({ ich, b })
	end
	zurueck(c)
	local neu = dazu("Frieda")
	lauf(0.3)
	pruefe("Klassik: Wer zwei Runden untätig in der Lobby war, bekommt die verpassten Fähigkeiten nach – so viele wie die anderen, nicht mehr und nicht weniger als jemand, der ganz neu kommt", inLobby and stufen(ich) == 3 and stufen(c) == 3 and stufen(neu) == 3,
		string.format("Eins %d, Dora %d, Emil (war untätig) %d, Frieda (neu) %d", stufen(ich), stufen(b), stufen(c), stufen(neu)))
	-- 3) Emil ist wieder untätig und meldet sich, während die anderen gerade überlegen: Eigene Karten bekommt er in dieser Wahl nicht mehr
	-- Dora hat bis hier jede Runde gewonnen: Mit vier Siegen käme die Entscheidungsrunde, und dort bekommen Zurückliegende eine Karte mehr
	Kampf.von(b).punkte = 1
	inLobby = untaetig(c)
	fallen()
	bis(function() return stand[b].klPhase == "wahl" and stand[b].klWahl ~= nil end, 10)
	local ueberlegen = stand[b].klWahl ~= nil
	zurueck(c)
	waehlen({ ich, b, c, neu })
	pruefe("Klassik: Auch wer mitten in der Wahl der anderen zurückkommt, hat in der nächsten Runde so viele Fähigkeiten wie sie", inLobby and ueberlegen and stufen(ich) == 4 and stufen(b) == 4 and stufen(c) == 4,
		string.format("Eins %d, Dora %d, Emil (war untätig) %d", stufen(ich), stufen(b), stufen(c)))
	naechstes("dm")
	weg(b)
	weg(c)
	weg(neu)
end)

-- ---------- Lohn: Ob man mit echten Mitspielern gespielt hat, entscheidet das ganze Match, nicht sein letzter Augenblick ----------
-- Ein Match zählt ab 20 Sekunden
abschnitt("Untätige am Matchende", function()
	naechstes("dm")
	zurLobby()
	local b = dazu("Gustav")
	lauf(0.3)
	beginn("dm")
	-- 1) Der Mitspieler war untätig, kommt zurück und geht erst dann: Die gemeinsame Zeit vor der Lobby zählt weiter
	lauf(20)
	local war = untaetig(ich)
	zurueck(ich)
	weg(b)
	lauf(4)
	local k = Kampf.von(ich)
	k.k, k.d = 10, 1500
	local vor = onlineZahl(ich)
	naechstes("dm")
	zurLobby(k)
	local l = lohn.Eins
	pruefe("Lohn: 20 Sekunden zu zweit, dann kurz untätig in der Lobby und den Rest allein – das Match zählt trotzdem als eines mit echten Mitspielern", war and l.x.zaehlt and l.e.online == true and onlineZahl(ich) == vor + 1,
		string.format("Mitspieler %s, Aufgabe „online“ +%d, %d XP", tostring(l.e.online), onlineZahl(ich) - vor, l.x.xp))
	-- 2) Der Mitspieler wartet beim Abpfiff untätig in der Lobby
	b = dazu("Hanna")
	lauf(0.3)
	beginn("dm")
	lauf(21)
	Kampf.von(ich).k = 5
	k = Kampf.von(b)
	k.k, k.d = 10, 1500
	war = untaetig(ich)
	vor = onlineZahl(b)
	naechstes("dm")
	zurLobby(k)
	pruefe("Lohn: Wartet der Mitspieler beim Abpfiff gerade untätig in der Lobby, bekommen beide den Lohn für ein Match mit echten Mitspielern", war and onlineZahl(b) == vor + 1 and lohn.Hanna.e.online == true and lohn.Eins.e.online == true,
		string.format("Sieger %s, Wartender %s", tostring(lohn.Hanna.e.online), tostring(lohn.Eins.e.online)))
	-- 3) Nur noch der Untätige ist da: kein Match ganz ohne Menschen
	tun(b, "stimme", 1)
	lauf(1)
	weg(b)
	local gestartet = bis(function() return phase() ~= "pause" end, 22)
	pruefe("Lobby: Bleibt nur jemand übrig, der gerade nicht am Gerät ist, beginnt kein Match ganz ohne Menschen", stand[ich].untaetig == true and not gestartet, phase())
	bis(function() return phase() == "pause" end, 40)
	faul[ich] = nil
	tun(ich, "laden")
	lauf(0.3)
end)

-- ---------- Untätig: Was der Spieler gekauft hat, bleibt ihm, und die Meldung verspricht nur, was auch geht ----------
abschnitt("Untätig: Kauf und Meldung", function()
	local Raketen = geladen["server/Raketen"]
	local WIEDER = "Beweg dich, dann spielst du wieder mit."
	local function versprochen(sp: any): number
		local zahl = 0
		for _, t in gemeldet[sp] do
			if string.find(t, WIEDER, 1, true) then zahl += 1 end
		end
		return zahl
	end
	local function pause() bis(function() return phase() == "pause" end, 40) end
	-- 1) Zwei legen im selben Augenblick das Gerät weg
	local b = dazu("Ida")
	lauf(0.3)
	beginn("dm")
	lauf(1)
	naechstes("rk")
	gemeldet[ich], gemeldet[b] = {}, {}
	faul[ich], faul[b] = true, true
	Kampf.von(ich).stillSek, Kampf.von(b).stillSek = 1000, 1000
	lauf(0.6)
	pruefe("Untätig: Gehen die letzten beiden im selben Augenblick, endet das Match, und keiner bekommt das falsche Versprechen", phase() == "ende" and versprochen(ich) == 0 and versprochen(b) == 0, phase() .. ", " .. versprochen(ich) .. " und " .. versprochen(b))
	pause()
	zurueck(ich)
	zurueck(b)
	-- 2) Raketenkrieg: Waffe am Ständer gekauft, untätig in der Lobby, wieder da
	beginn("rk")
	lauf(1)
	local k = Kampf.von(ich)
	local q = Raketen.staender[1]
	k.schrott = 1000
	Kampf.versetzen(k, q.pos + M.Vector3.new(3, 3, 0))
	Raketen.benutzen(k)
	local gekauft, bezahlt = k.wi, k.schrott <= 1000 - q.p + 20
	lauf(0.5) -- (der Sprung zum Ständer zählt als Regung)
	gemeldet[ich] = {}
	local war = untaetig(ich)
	local meldungen = versprochen(ich)
	zurueck(ich)
	local neu = Kampf.von(ich)
	pruefe("Raketenkrieg: Die am Ständer gekaufte Waffe ist nach dem Warten in der Lobby noch da", war and bezahlt and gekauft == q.wi and neu ~= nil and neu ~= k and neu.wi == q.wi and neu.rkWaffe == q.wi,
		string.format("gekauft Waffe %d für %d Schrott, danach %s", gekauft, q.p, tostring(neu and neu.wi)))
	pruefe("Untätig: Spielt noch jemand mit, sagt die Meldung einmal, wie man zurückkommt – und es geht", war and meldungen == 1 and neu ~= nil, meldungen)
	-- Wer fällt, verliert sie wie bisher – auch wenn er danach in der Lobby wartet
	Kampf.tot(neu, nil, false)
	lauf(0.2)
	war = untaetig(ich)
	zurueck(ich)
	neu = Kampf.von(ich)
	pruefe("Raketenkrieg: Wer mit der gekauften Waffe fällt, hat sie auch nach dem Warten nicht mehr", war and neu ~= nil and neu.rkWaffe == nil and neu.wi ~= q.wi, tostring(neu and neu.wi))
	-- 3) Allein: Das Match ist mit ihm zu Ende, also steht auch nichts anderes da
	weg(b)
	naechstes("dm")
	for _, modus in { "rk", "dm" } do
		if modus == "dm" then beginn("dm") end
		lauf(1)
		gemeldet[ich] = {}
		untaetig(ich)
		local zahl, danach = versprochen(ich), phase()
		pruefe("Untätig und allein (" .. modus .. "): Das Match endet, und keine Meldung verspricht, dass man wieder mitspielt", danach == "ende" and zahl == 0, danach .. ", " .. zahl .. " Meldungen")
		pause()
		zurueck(ich)
	end
	table.clear(gemeldet)
end)

-- ---------- Wegsuche: Ein Match endet, während Bots noch auf ihren Weg warten, und das nächste läuft auf einer großen Karte ----------
abschnitt("Wegsuche", function()
	beginn("dm")
	still = false
	lauf(1)
	-- Studs, die ein Bot in dieser Zeit im Mittel läuft (Sprünge an einen neuen Startpunkt zählen nicht mit)
	local function strecke(sek: number): number
		local summe, zahl, ort = 0, 0, {}
		lauf(sek, function()
			for _, k in Kampf.liste do
				if not k.bot or not k.lebt or not k.wurzel then continue end
				local p = k.wurzel.Position
				if ort[k] then summe += math.min(1, (p - ort[k]).Magnitude) else zahl += 1 end
				ort[k] = p
			end
		end)
		return summe / math.max(1, zahl)
	end
	local wege: { any } = {}
	local function einWeg(): number
		local von, ziel = Karten.startpunkt(), Karten.startpunkt()
		local f = Karten.feld(ziel, von)
		local _, laenge = Karten.wegpunkt(f, von, 1.3, true)
		if laenge == -1 then table.insert(wege, f) end
		return laenge
	end
	local function warten(zahl: number): boolean
		table.clear(wege)
		for _ = 1, 200 do
			if #wege >= zahl then return true end
			einWeg()
		end
		return false
	end
	local takte, takt = 0, Karten.takt
	Karten.takt = function()
		takte += 1
		takt()
	end
	local function schleifeLaeuft(): boolean
		local vor = takte
		lauf(0.3)
		return takte > vor
	end
	-- Hinterlässt eine Prüfung die Schleife der Figuren stehend oder die Reihe der Wartenden kaputt, beginnt die nächste trotzdem frisch
	local function frisch()
		Karten.freigeben(Karten.sperren(0, 1, 0, 1))
		if not schleifeLaeuft() then Kampf.start() end
		lauf(0.3)
	end
	local vorher = strecke(2)
	local warnungen = #M.warnungen
	local wartet = warten(4)
	naechstes("dm", GROSS)
	zurLobby()
	beginn("dm")
	lauf(1)
	local nachher = strecke(3)
	local gewarnt = 0
	for i = warnungen + 1, #M.warnungen do
		if string.find(tostring(M.warnungen[i]), "Wegsuche", 1, true) then gewarnt += 1 end
	end
	pruefe("Wegsuche: Warten beim Abpfiff noch Bots auf ihren Weg, laufen im nächsten Match auf einer großen Karte trotzdem alle los, und der Server meldet keinen Fehler", wartet and gewarnt == 0 and stand[ich].karte == D.KARTEN[GROSS].n and vorher > 5 and nachher > 5,
		string.format("je Bot %.0f Studs in 2 s auf der normalen, %.0f Studs in 3 s auf der großen Karte, %d Warnungen", vorher, nachher, gewarnt))
	fehlerZeigen("Wegsuche nach dem Kartenwechsel")
	frisch()
	-- Ein einzelner kaputter Weg in der Reihe der Wartenden hält die anderen nicht auf
	local kaputt = warten(1)
	local schrott = { d = { [1] = 0 }, schlange = { 1 }, kopf = 1, ende = 1, zeit = M.jetzt(), ziel = 1 }
	setmetatable(schrott.d, { __index = function(_, c) return if c > 1 and rawget(schrott, "scharf") then nil else -1 end })
	Karten.wegpunkt(schrott, Karten.startpunkt(), 1.3, true)
	;(schrott :: any).scharf = true
	wege = { wege[1] }
	for _ = 1, 200 do
		if #wege >= 4 then break end
		einWeg()
	end
	local gebrochen = 0
	for _ = 1, 40 do
		if not pcall(Karten.takt) then gebrochen += 1 end
	end
	local fertig = 0
	for _, f in wege do
		if f.d[(f :: any).bis] >= 0 then fertig += 1 end
	end
	pruefe("Wegsuche: Ein einziger kaputter Weg hält die Wege der anderen Bots nicht auf", kaputt and #wege == 4 and gebrochen >= 1 and fertig == #wege, string.format("%d von %d Wegen fertig, %d von 40 Takten abgebrochen", fertig, #wege, gebrochen))
	frisch()
	-- Ein Fehler mitten in der Wegsuche: Die Bots bleiben nicht für immer stehen
	local echt = Karten.takt
	Karten.takt = function()
		Karten.takt = echt
		error("Probe: Fehler in der Wegsuche", 0)
	end
	lauf(0.5)
	local kam = Karten.takt == echt
	-- Ein Laufbefehl gilt, bis der nächste kommt: Erst wer neu aufgestellt ist, zeigt, ob noch jemand für ihn denkt
	for _, k in table.clone(Kampf.liste) do
		if k.bot and k.lebt then Kampf.tot(k, nil, false) end
	end
	lauf(3.5)
	local danach = strecke(2)
	Karten.takt = takt
	pruefe("Wegsuche: Geht dort einmal etwas schief, laufen die Bots weiter (an dieser Schleife hängen alle Figuren)", kam and danach > 3, string.format("Fehler kam an: %s, danach je Bot %.0f Studs in 2 s", if kam then "ja" else "nein", danach))
end)

-- ---------- Lohn mit dem Spieler-Teil: Auch die Vorschau der XP springt nicht ----------
abschnitt("Lohn und Vorschau", function()
	naechstes("dm")
	zurLobby()
	skript("client/Main", cl)
	lauf(0.5)
	local Lohn = geladen["client/Lohn"]
	local function merkmale(): string return tostring(ich:GetAttribute("Mitspieler")) .. "/" .. tostring(ich:GetAttribute("Menschen")) end
	-- Was dieselbe Leistung allein und mit Mitspielern wert ist
	local function wert(online: boolean, menschen: number): number
		local e = table.clone(lohn.Eins.e)
		e.online, e.menschen = online, menschen
		return F.belohnung(e).xp
	end
	-- Ein Match: erst „vorn“ Leute zusätzlich, am Schluss (letzte 1,5 Sekunden) „hinten“
	local function match(modus: string, vorn: number, hinten: number, danach: string): any
		local leute = {}
		for i = 1, vorn do table.insert(leute, dazu("Gast" .. nummer)) end
		lauf(0.3)
		beginn(modus)
		lauf(21)
		local k = Kampf.von(ich)
		k.k, k.d = 10, if modus == "zm" then 1500 else 0
		lauf(1.2)
		local erg: any = { vor = Lohn.vorschauXp(), merkVor = merkmale(), onl = onlineZahl(ich) }
		while #leute > hinten do weg(table.remove(leute)) end
		while #leute < hinten do table.insert(leute, dazu("Gast" .. nummer)) end
		lauf(1.5)
		erg.nach, erg.merkNach = Lohn.vorschauXp(), merkmale()
		naechstes(danach)
		zurLobby(k)
		erg.onl = onlineZahl(ich) - erg.onl
		erg.e, erg.x = lohn.Eins.e, lohn.Eins.x
		for _, sp in leute do weg(sp) end
		lauf(0.3)
		return erg
	end
	-- 1) Zu zweit gespielt, der andere geht kurz vor Schluss
	local a = match("dm", 1, 0, "dm")
	pruefe("Lohn: Geht der einzige Mitspieler kurz vor Schluss, bleiben volle XP, und die Aufgabe „mit echten Mitspielern“ zählt", a.x.zaehlt and a.onl == 1 and a.x.xp == wert(true, 2) and a.x.xp > wert(false, 1),
		string.format("%d XP (allein wären es %d), Aufgabe +%d", a.x.xp, wert(false, 1), a.onl))
	pruefe("Vorschau: Geht der einzige Mitspieler kurz vor Schluss, fällt die Anzeige „XP in diesem Match“ nicht", a.vor > 0 and a.nach >= a.vor and a.merkVor == "true/2" and a.merkNach == "true/2", string.format("%d → %d XP, Merkmale Mitspieler/Menschen %s → %s", a.vor, a.nach, a.merkVor, a.merkNach))
	-- 2) Gegenprobe: allein gespielt, in den letzten Sekunden kommt jemand dazu
	local b = match("dm", 0, 1, "zm")
	pruefe("Lohn: Kommt erst kurz vor Schluss jemand dazu, bleibt es ein allein gespieltes Match", b.x.zaehlt and b.onl == 0 and b.x.xp == wert(false, 1) and b.x.xp < wert(true, 2), string.format("%d XP (mit Mitspielern wären es %d), Aufgabe +%d", b.x.xp, wert(true, 2), b.onl))
	pruefe("Vorschau: Kommt erst kurz vor Schluss jemand dazu, springt die Anzeige „XP in diesem Match“ nicht nach oben", b.vor > 0 and b.nach == b.vor and b.merkVor == "false/1" and b.merkNach == "false/1", string.format("%d → %d XP, Merkmale Mitspieler/Menschen %s → %s", b.vor, b.nach, b.merkVor, b.merkNach))
	-- 3) Zombies: Dort zählt auch, wie viele Menschen es waren
	local c = match("zm", 3, 0, "zm")
	pruefe("Zombies: Zu viert gespielt, drei gehen kurz vor Schluss – Lohn und Vorschau rechnen weiter mit vier Menschen", c.x.zaehlt and c.e.menschen == 4 and c.x.xp == wert(true, 4) and c.nach >= c.vor and c.vor > 0 and c.merkNach == "true/4",
		string.format("%d Menschen, %d XP (allein wären es %d), Vorschau %d → %d, Merkmale %s", c.e.menschen, c.x.xp, wert(false, 1), c.vor, c.nach, c.merkNach))
	local d = match("zm", 0, 3, "dm")
	pruefe("Zombies: Allein gespielt, drei kommen erst kurz vor Schluss – Lohn und Vorschau rechnen weiter mit einem Menschen", d.x.zaehlt and d.e.menschen == 1 and d.x.xp == wert(false, 1) and d.nach == d.vor and d.vor > 0 and d.merkNach == "false/1",
		string.format("%d Menschen, %d XP (zu viert wären es %d), Vorschau %d → %d, Merkmale %s", d.e.menschen, d.x.xp, wert(true, 4), d.vor, d.nach, d.merkNach))
end)

print(if ok then "wechsel: alle " .. n .. " Prüfungen bestanden" else "wechsel: FEHLER")
if not ok then error("wechsel: nicht alle Prüfungen bestanden", 0) end
