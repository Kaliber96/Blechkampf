-- ===== Spielarten: Regeln der einzelnen Modi, am echten Server mit mehreren Menschen und dem Spieler-Teil des Ersten =====
M.studio = true
workspace:SetAttribute("PauseStart", 3)
-- Feste Portale: Die Spielart hängt am Portal, nicht mehr am Zufall. Für diese Reihe zeigt jedes die Klassik auf Karte 2
workspace:SetAttribute("TestModus", "kl")
workspace:SetAttribute("TestKarte", 2)
local Sp = game:GetService("Players")
local V3 = M.Vector3
local R, D, RD, F = holen("shared/Regeln"), holen("shared/Daten"), holen("shared/RaketenDaten"), holen("shared/Fortschritt")
workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
-- Was der Server jedem Einzelnen schickt
local stand: { [any]: any } = {}
local blicke: { any } = {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Stand" then stand[sp] = a end
		if self.Name == "Effekt" and a == "blick" then table.insert(blicke, { sp = sp, e = b }) end
		return alt(self, sp, a, b, ...)
	end
end
skript("server/Main", sv)
local Kampf, Spielstand, RKs, Netz, Karten = geladen["server/Kampf"], geladen["server/Spielstand"], geladen["server/Raketen"], geladen["shared/Netz"], geladen["server/Karten"]
M.karte = function() return Karten.ordner end
local Aktion = Netz.holen("Aktion")
local function dazu(name: string, id: number, lokal: boolean?): any
	local sp = M.spieler(name, id, lokal == true)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local function weg(sp: any)
	Sp.PlayerRemoving:Fire(sp)
	sp.Parent = nil
end
local function tun(sp: any, ...: any) Aktion.OnServerEvent:Fire(sp, ...) end
local ich = dazu("Eins", 2001, true)
skript("client/Main", cl)
M.lauf(0.5)
local Gui, Zu = geladen["client/Gui"], geladen["client/Zuschauen"]
local UIS = game:GetService("UserInputService")
local function klick() UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.MouseButton1, KeyCode = M.Enum.KeyCode.Unknown }, false) end
local alle: { any } = { ich }
-- niemand gilt als untätig, Bots und Zombies stehen still
local function ruhe()
	for _, k in Kampf.liste do
		if k.spieler then k.stillSek = 0 end
		if k.bot then k.stunBis = 1e9 end
		if k.bot and k.rk then k.rk.kaufAb = 1e9 end
	end
end
local function lauf(sek: number, jeBild: (() -> ())?)
	M.lauf(sek, function()
		ruhe()
		if jeBild then jeBild() end
	end)
end
local function bis(b: () -> any, hoechstens: number, jeBild: (() -> ())?): boolean
	local ende = M.jetzt() + hoechstens
	while not b() do
		if M.jetzt() >= ende then return false end
		lauf(0.03, jeBild)
	end
	return true
end
local function match(modus: string): boolean
	workspace:SetAttribute("TestModus", modus)
	workspace:SetAttribute("TestKarte", if modus == "bz" then nil else 2)
	-- das laufende Match zu Ende bringen
	if stand[ich].phase == "spiel" and stand[ich].modus ~= modus then Kampf.beiGGSieg(Kampf.liste[1]) end
	bis(function() return stand[ich].phase == "pause" end, 90)
	lauf(0.3)
	-- Die Portale für diese Pause wurden vielleicht noch mit der alten Spielart gewürfelt
	return bis(function() return stand[ich].phase == "spiel" and #Kampf.liste > 0 end, 90) and stand[ich].modus == modus
end
local function summe(k: any): number
	local s = 0
	for _, x in k.ups do s += x end
	return s
end
local function mitBot(): { any }
	local l = {}
	for _, k in Kampf.liste do if k.bot then table.insert(l, k) end end
	return l
end
local function tot(k: any, von: any?) Kampf.tot(k, von, false, von ~= nil) end

-- Bricht ein Abschnitt ab, ist das rot, und die übrigen laufen trotzdem
local function abschnitt(name: string, f: () -> ())
	local gut, warum = xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not gut then
		pruefe("Abschnitt „" .. name .. "“ läuft durch", false, warum)
		workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
		Gui.anordnen()
		Gui.menu(false)
	end
end

-- ---------- Klassik: Wer gefallen ist, wählt schon, während die anderen kämpfen ----------
workspace:SetAttribute("TestModus", "kl")
workspace:SetAttribute("TestKarte", 2)
local zwei, drei = dazu("Zwei", 2002), dazu("Drei", 2003)
alle = { ich, zwei, drei }
pruefe("Klassik mit drei Menschen beginnt", match("kl"), stand[ich].modus)
abschnitt("Klassik", function()
	local k1, k2, k3 = Kampf.von(ich), Kampf.von(zwei), Kampf.von(drei)
	local bots = mitBot()
	lauf(1)
	-- 1) Gefallen: vier Karten nach höchstens rund einer Sekunde, während die Runde weiterläuft
	tot(k1, bots[1])
	lauf(1.3)
	local s = stand[ich]
	pruefe("Klassik: Wer gefallen ist, hat nach gut einer Sekunde vier Karten, die Runde läuft weiter", s.klPhase == "kampf" and s.klWahl ~= nil and #s.klWahl == 4, s.klPhase .. ", " .. (if s.klWahl then #s.klWahl else 0) .. " Karten")
	pruefe("Klassik: Wer noch kämpft, sieht keine Karten und kann nichts wählen", stand[zwei].klWahl == nil and (function()
		tun(zwei, "perk", 1)
		return summe(k2) == 0
	end)())
	local w = Gui.wahlFenster
	local titel = ""
	for _, o in w:GetChildren() do if o.ClassName == "TextLabel" then titel = o.Text end end
	pruefe("Klassik: Die Karten stehen auf dem Bildschirm, ohne Uhr, unten und über der Karte „Du schaust zu“", w.Visible and #Gui.wahlKarten() == 4 and titel == "WÄHLE EINE FÄHIGKEIT" and w.AnchorPoint.Y == 1 and w.Position.Y.Offset <= -92, titel)
	-- 2) Zuschauen geht weiter: Klick daneben wechselt
	lauf(3) -- solange zeigt die Kamera noch den Gegner
	local vor = Zu.nr
	klick()
	pruefe("Klassik: Zuschauen bleibt bedienbar, ein Klick neben die Karten wechselt den Roboter, die Karten bleiben", Zu.aktiv and vor ~= nil and Zu.nr ~= vor and w.Visible and summe(k1) == 0, tostring(vor) .. " → " .. tostring(Zu.nr))
	-- 3) Menü blendet aus, Schließen bringt sie sofort zurück
	Gui.menu(true, "spielen")
	local zu1 = w.Visible
	lauf(1.2)
	local zu2 = w.Visible
	Gui.menu(false)
	pruefe("Klassik: Das Menü blendet die Karten aus, beim Schließen sind sie sofort wieder da", not zu1 and not zu2 and w.Visible and #Gui.wahlKarten() == 4)
	-- 4) Handy: Wechseln klappt die Karten zu, ein Tipp auf die Überschrift holt sie zurück
	workspace.CurrentCamera.ViewportSize = M.Vector2.new(812, 375)
	Gui.anordnen()
	Gui.menu(true, "spielen")
	Gui.menu(false)
	klick()
	local reihe = w:FindFirstChild("Karte1", true)
	reihe = reihe and reihe.Parent
	local gefaltet = w.Visible and w.Size.Y.Offset < 60 and reihe ~= nil and not reihe.Visible
	local auf = w:FindFirstChild("Auf")
	if auf then auf.Activated:Fire() end
	pruefe("Klassik, kleiner Bildschirm: Wer beim Zuschauen wechselt, sieht den Roboter; ein Tipp auf die Überschrift holt die Karten zurück", gefaltet and w.Size.Y.Offset > 200 and reihe.Visible, w.Size.Y.Offset)
	workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
	Gui.anordnen()
	Gui.menu(true, "spielen")
	Gui.menu(false)
	-- 5) Wählen: die Karte auf dem Bildschirm; frisch aufgegangen nimmt sie noch nichts an
	Gui.wahlKarten()[2].Activated:Fire()
	local zuFrueh = summe(k1)
	lauf(1.1)
	local id = stand[ich].klWahl and stand[ich].klWahl[2].id
	Gui.wahlKarten()[2].Activated:Fire()
	lauf(0.1)
	pruefe("Klassik: Die Karte wirkt erst nach einer Sekunde, dann ist die Fähigkeit da und das Fenster zu", zuFrueh == 0 and id ~= nil and k1.ups[id] == 1 and summe(k1) == 1 and not w.Visible and stand[ich].klWahl == nil and stand[ich].klPhase == "kampf", id)
	tun(ich, "perk", 1)
	lauf(1.2)
	pruefe("Klassik: Je Runde nur eine Wahl", summe(k1) == 1 and stand[ich].klWahl == nil, summe(k1))
	-- 6) Bots wählen sofort
	tot(bots[1], k2)
	pruefe("Klassik: Ein gefallener Bot wählt sofort", summe(bots[1]) == 1, summe(bots[1]))
	-- 7) Einer kommt mitten in der Runde dazu: keine Karten bis zum Rundenende, und die schon gewählten zählen beim Aufholen nicht mit
	tot(bots[2], k2)
	tot(bots[3], k2)
	lauf(0.3)
	local vier = dazu("Vier", 2004)
	lauf(1.2)
	local k4 = Kampf.von(vier)
	pruefe("Klassik: Wer mitten in der Runde dazukommt, wartet ohne Karten und bekommt nichts doppelt", k4 ~= nil and not k4.lebt and stand[vier].klWahl == nil and summe(k4) == 0, k4 and summe(k4))
	-- 8) Einer fällt, lässt die Karten offen und verlässt das Match; der Letzte gewinnt
	tot(k2, k3)
	lauf(1.2)
	local offen = stand[zwei].klWahl ~= nil
	weg(zwei)
	bis(function() return stand[drei].klPhase == "wahl" end, 5)
	lauf(0.1)
	pruefe("Klassik: Wer in der Wahl steckt und geht, hält niemanden auf", offen and Kampf.von(zwei) == nil and stand[drei].klPhase == "wahl" and #M.fehler == 0, M.fehler[1])
	pruefe("Klassik: Nach der Runde 3 Karten für den Letzten, 4 für den Neuen, keine für den, der schon gewählt hat", stand[drei].klWahl ~= nil and #stand[drei].klWahl == 3 and stand[vier].klWahl ~= nil and #stand[vier].klWahl == 4 and stand[ich].klWahl == nil and k3.punkte == 1)
	local r1 = stand[drei].rest
	tun(vier, "perk", 3)
	lauf(1.2)
	local r2 = stand[drei].rest
	pruefe("Klassik: Hat die Hälfte gewählt, bleiben dem Rest noch 8 Sekunden", r1 > 25 and r2 <= 8 and r2 >= 5, r1 .. " → " .. r2 .. " s")
	bis(function() return stand[ich].klPhase == "kampf" end, 12)
	lauf(0.2)
	local passt, leben = true, 0
	for _, k in Kampf.liste do
		if k.spieler and summe(k) ~= 1 then passt = false end
		if k.lebt then leben += 1 end
	end
	pruefe("Klassik: Runde 2 beginnt, alle leben, jeder Mensch hat genau eine Fähigkeit", stand[ich].runde == 2 and passt and leben == #Kampf.liste, leben .. " von " .. #Kampf.liste)
	-- 9) Die Runde endet, während einer noch wählt: dieselben Karten, jetzt mit Uhr, nichts rückt weg
	tot(k1, k3)
	lauf(1.2)
	local karten = stand[ich].klWahl and stand[ich].klWahl[1].id
	local ort = w.Position.Y.Offset
	for _, k in Kampf.liste do if k ~= k1 and k ~= k3 then tot(k, k3) end end
	lauf(1.2)
	local vorbei = stand[ich].klPhase == "vorbei" and stand[ich].klWahl ~= nil and w.Visible
	bis(function() return stand[ich].klPhase == "wahl" end, 5)
	lauf(0.1)
	titel = ""
	for _, o in w:GetChildren() do if o.ClassName == "TextLabel" then titel = o.Text end end
	pruefe("Klassik: Endet die Runde während der Wahl, bleiben dieselben Karten stehen, jetzt mit Uhr", vorbei and karten ~= nil and stand[ich].klWahl[1].id == karten and #stand[ich].klWahl == 4 and w.Position.Y.Offset == ort and string.find(titel, "noch %d+ s") ~= nil, titel)
	-- 10) Niemand wählt: die erste Karte
	bis(function() return stand[ich].klPhase == "kampf" end, 35)
	pruefe("Klassik: Wer nie wählt, bekommt die erste Karte", summe(k1) == 2 and (k1.ups[karten] or 0) >= 1 and summe(k3) == 2, summe(k1) .. " und " .. summe(k3))
	-- 11) Gewählt, dann untätig in die Lobby und zurück: keine zweite Wahl in derselben Runde
	lauf(0.5)
	tot(k4, k3)
	lauf(0.1)
	tun(vier, "perk", 1)
	local v0 = summe(k4)
	k4.stillSek = 1e4
	M.lauf(0.6)
	local fort = Kampf.von(vier) == nil and stand[vier].untaetig == true
	tun(vier, "laden") -- eine Taste genügt, er ist wieder da
	lauf(0.6)
	k4 = Kampf.von(vier)
	for _, k in Kampf.liste do if k ~= k3 and k.lebt then tot(k, k3) end end
	bis(function() return stand[drei].klPhase == "wahl" end, 6)
	lauf(0.1)
	pruefe("Klassik: Wer nach der Wahl kurz in der Lobby wartete, wählt in derselben Runde nicht noch einmal", fort and k4 ~= nil and stand[vier].klWahl == nil and summe(k4) == v0, k4 and (v0 .. " → " .. summe(k4)))
	-- 12) Matchende während der Wahl
	for _, sp in { ich, vier, drei } do tun(sp, "perk", 1) end
	bis(function() return stand[ich].klPhase == "kampf" end, 35)
	k3.punkte = 4
	tot(k1, k3)
	lauf(1.2)
	local hatte = stand[ich].klWahl ~= nil and w.Visible
	local s1 = summe(k1)
	for _, k in Kampf.liste do if k ~= k3 and k.lebt then tot(k, k3) end end
	lauf(1.1)
	local wegDa = stand[ich].klWahl == nil and not w.Visible and stand[ich].phase == "spiel"
	bis(function() return stand[ich].phase == "ende" end, 5)
	tun(ich, "perk", 1)
	lauf(0.5)
	pruefe("Klassik: Ist das Match entschieden, gehen offene Karten zu, und am Ende zählt kein Tipp mehr", hatte and wegDa and stand[ich].phase == "ende" and stand[ich].klWahl == nil and not w.Visible and summe(k1) == s1 and stand[ich].sieger == "Drei", tostring(stand[ich].sieger))
	weg(vier)
	fehlerZeigen("Klassik")
end)

-- ---------- Klassik: Säurekugeln ätzen auch unter Dauerfeuer ----------
abschnitt("Säure", function()
	pruefe("Zweites Klassik-Match beginnt", match("kl"))
	local k1, k3 = Kampf.von(ich), Kampf.von(drei)
	k1.ups = { poison = 1 }
	k1.werte = R.perkWerte(k1.ups)
	k3.hp, k3.maxHp, k3.schutzBis = 1e5, 1e5, 0
	local p, ab, gift = k1.werte.p.poison, M.jetzt(), 0
	local alt = Kampf.schaden
	Kampf.schaden = function(ziel: any, d: number, von: any, kopf: any, pos: any, o: any)
		if ziel == k3 and o and o.neben and o.quelle == false then gift += d end
		return alt(ziel, d, von, kopf, pos, o)
	end
	local naechst = 0
	lauf(6, function()
		if M.jetzt() >= naechst then
			naechst = M.jetzt() + 1 / 3.2
			alt(k3, 1, k1, false, nil, { fx = true })
		end
	end)
	local im = gift
	lauf(4)
	Kampf.schaden = alt
	pruefe("Klassik: Säurekugeln ätzen auch, während man weiter trifft (6 s im Blaster-Takt)", im >= p * 0.5 * 10 and im <= p * 0.5 * 12, string.format("%.1f während des Feuerns, %.1f danach", im, gift - im))
	pruefe("Klassik: Hört das Feuer auf, ist nach 3 Sekunden Schluss", gift - im <= p * 0.5 * 6 and k3.gift == nil, string.format("%.1f", gift - im))
	k1.punkte = 5
	for _, k in Kampf.liste do if k ~= k1 and k.lebt then tot(k, k1) end end
	bis(function() return stand[ich].phase == "ende" end, 6)
	fehlerZeigen("Säure")
end)

-- ---------- Team-Deathmatch bis 50 ----------
abschnitt("Team-Deathmatch bis 50", function()
	pruefe("Team-Deathmatch beginnt", match("tdm"))
	local k1 = Kampf.von(ich)
	local feind
	for _, k in Kampf.liste do if k.team ~= k1.team then feind = k end end
	k1.k = 48
	lauf(0.1)
	tot(feind, k1)
	lauf(1.1)
	local laeuft = stand[ich].phase == "spiel" and stand[ich].ziel == 50
	bis(function() return feind.lebt end, 5)
	tot(feind, k1)
	pruefe("Team-Deathmatch: 49 Abschüsse reichen nicht, der 50. gewinnt", laeuft and stand[ich].phase == "ende" and stand[ich].siegerTeam == k1.team and string.find(stand[ich].modusText, "50 Abschüssen", 1, true) ~= nil, stand[ich].modusText)
	fehlerZeigen("Team-Deathmatch")
end)

-- ---------- Blitz: 8 Kämpfer, ohne Schrotflinte und Scharfschützengewehr ----------
abschnitt("Blitz", function()
	pruefe("Blitz beginnt", match("bz"))
	local da: { [string]: number } = {}
	for _ = 1, 400 do
		Kampf.bzWaffe(Kampf.liste[1])
		local id = D.WAFFEN[Kampf.liste[1].wi].id
		da[id] = (da[id] or 0) + 1
	end
	local arten = 0
	for _ in da do arten += 1 end
	pruefe("Blitz: acht Kämpfer", #Kampf.liste == 8, #Kampf.liste)
	pruefe("Blitz: verlost werden sechs Waffen, ohne Schrotflinte und Scharfschützengewehr", arten == 6 and not da.pump and not da.sniper and not da.blaster, arten)
	Kampf.beiGGSieg(Kampf.von(ich))
	fehlerZeigen("Blitz")
end)

-- ---------- Kurzes Match: zu Ende gespielt zählt ab 20 s, wer geht, braucht 60 s ----------
abschnitt("Kurzes Match", function()
	pruefe("Gun Game beginnt", match("gg"))
	local k1, k3 = Kampf.von(ich), Kampf.von(drei)
	lauf(29)
	k1.k, k1.d, k3.k, k3.d = 11, 1200, 6, 700
	local p1, p3 = Spielstand.von(ich), Spielstand.von(drei)
	local siege, matches, m3 = p1.st.wins, p1.st.matches, p3.st.matches
	weg(drei)
	Kampf.beiGGSieg(k1)
	lauf(0.3)
	pruefe("Kurzes Match (30 s) bis zum Ende gespielt: Der Sieg zählt, es gibt Coins", p1.st.wins == siege + 1 and p1.st.matches == matches + 1 and stand[ich].ergebnis ~= nil and stand[ich].ergebnis.coins > 0, stand[ich].ergebnis and stand[ich].ergebnis.coins)
	pruefe("Wer nach 30 s selbst geht, bekommt weiter keine Wertung", p3.st.matches == m3)
	fehlerZeigen("Gun Game")
end)

-- ---------- Raketenkrieg ----------
abschnitt("Raketenkrieg", function()
	pruefe("Raketenkrieg beginnt mit 6 Minuten", match("rk") and RKs.zeit == 360 and stand[ich].rest > 350, stand[ich].rest)
	local k1 = Kampf.von(ich)
	pruefe("Raketenkrieg: Der Endspurt beginnt nach 4 Minuten", R.rkEndspurt(119, RKs.zeit) and not R.rkEndspurt(121, RKs.zeit) and not RKs.endspurt(), RKs.zeit)
	-- Startschrott
	local start = k1.schrott
	RKs.t = 100
	local fuenf = dazu("Fuenf", 2005)
	local k5 = Kampf.von(fuenf)
	local erst = k5 and k5.schrott
	k5.schrott = 0
	weg(fuenf)
	fuenf = dazu("Fuenf", 2005)
	local noch = Kampf.von(fuenf) and Kampf.von(fuenf).schrott
	RKs.t = 2000
	local sechs = dazu("Sechs", 2006)
	local viel = Kampf.von(sechs) and Kampf.von(sechs).schrott
	pruefe("Raketenkrieg: Wer spät kommt, hat 2 Schrott je Sekunde mehr, höchstens 1.200", start < 330 and erst == 500 and viel == 1200, tostring(erst) .. " nach 100 s, " .. tostring(viel) .. " nach 2.000 s")
	pruefe("Raketenkrieg: Gehen und wiederkommen bringt nur den festen Startwert", noch == RD.START, noch)
	weg(fuenf)
	weg(sechs)
	-- Ein Schuss nimmt höchstens ein Leben
	local titan
	for i, r in RD.RAKETEN do if r.id == "titan" then titan = i end end
	local s = RKs.seiten[2 - k1.team]
	local r: any = { id = 990, art = titan, von = 1 - k1.team, nach = k1.team, p0 = s.silo, p1 = RKs.seiten[k1.team + 1].pos, T = 10, t = 0.5, hp = RD.RAKETEN[titan].hp, tot = false, salve = { zahl = 1, offen = 1, schaden = 0, abgefangen = 0 } }
	local altRaketen = RKs.raketen
	RKs.raketen = { r }
	local function schuss()
		k1.letzterSchuss += 0.5
		for _ = 1, 8 do RKs.treffer(k1, nil, R.rkOrt(r.p0, r.p1, r.T, r.t), 10, { rak = 990 }) end
	end
	schuss()
	local nach1 = r.hp
	schuss()
	local nach2 = r.hp
	-- ein Zweiter im selben Augenblick zählt für sich
	local anderer
	for _, k in Kampf.liste do if k ~= k1 and k.team == k1.team then anderer = k end end
	if anderer then
		anderer.letzterSchuss = k1.letzterSchuss
		RKs.treffer(anderer, nil, R.rkOrt(r.p0, r.p1, r.T, r.t), 10, { rak = 990 })
	end
	pruefe("Raketenkrieg: Eine Schrotladung (8 Kugeln) nimmt dem Titan ein Leben, jeder neue Schuss und jeder andere Schütze wieder eins", nach1 == 5 and nach2 == 4 and (not anderer or r.hp == 3), nach1 .. ", " .. nach2 .. ", " .. r.hp)
	RKs.raketen = altRaketen
	-- Hinweis am Waffenständer
	local q = RD.STAENDER[1]
	local W = RD.STAENDER_WAFFEN[q.k + 1]
	local m = D.RAKETENKARTE
	local ort = V3.new(q.x / D.MASS - m.w / 2, 3.2, q.y / D.MASS - m.h / 2)
	local function hinweis(schrott: number): string
		k1.schrott = schrott
		for _ = 1, 50 do
			k1.figur:PivotTo(M.CFrame.new(ort))
			k1.schrott = schrott
			lauf(0.03)
		end
		return Gui.hinweisText.Text
	end
	local genug, wenig = hinweis(900), hinweis(20)
	k1.rkWaffe = W.wi + 1
	Kampf.ausruestung(k1)
	local hat = hinweis(900)
	pruefe("Raketenkrieg: Der Ständer sagt, was los ist: kaufen, zu wenig Schrott, hast du schon", string.find(genug, "kaufen", 1, true) ~= nil and wenig == "Zu wenig Schrott" and hat == "Diese Waffe hast du schon", genug .. " | " .. wenig .. " | " .. hat)
	RKs.kernSchaden(RKs.seiten[2 - k1.team], 1e9, k1)
	bis(function() return stand[ich].phase == "ende" end, 8)
	fehlerZeigen("Raketenkrieg")
end)

-- ---------- Zombies ----------
abschnitt("Zombies", function()
	pruefe("Zombies beginnen", match("zm"))
	local W, Zm = geladen["server/Wellen"], geladen["server/Zombies"]
	Zm.zustand.akkus = 0 -- Ersatz-Akkus prüft tests/zombies.test.luau
	local k1 = Kampf.von(ich)
	local function lebendig(): (number, any)
		local z, einer = 0, nil
		for _, k in Kampf.liste do
			if k.zombie and k.lebt then
				z += 1
				if k.art == 1 then einer = k end
			end
		end
		return z, einer
	end
	local function stark() -- die Menschen halten alles aus
		for _, k in Kampf.liste do if k.spieler and k.lebt then k.hp = 1e6 end end
	end
	local function raeumen()
		stark()
		for _, k in table.clone(Kampf.liste) do if k.zombie and k.lebt then Kampf.tot(k, k1, false) end end
	end
	-- Ruf des Bosses: so viele Krabbler, wie Menschen da sind
	local function ruf(): number
		raeumen()
		local vor = lebendig()
		Kampf.beiRuf({ wurzel = k1.wurzel }, 3)
		local n = lebendig() - vor
		raeumen()
		return n
	end
	bis(function() return stand[ich].runde == 1 end, 10)
	local rufe = { ruf() }
	-- bis Welle 7 durchräumen; dort nichts mehr abschießen und zählen, wie viele zugleich kommen
	bis(function() return stand[ich].runde == 7 end, 240, raeumen)
	local meiste = 0
	lauf(14, function()
		stark()
		meiste = math.max(meiste, (lebendig()))
	end)
	local soll7 = W.werte(7, 1)
	pruefe("Zombies allein: In Welle 7 sind so viele zugleich da wie erlaubt, höchstens 8", meiste == math.min(soll7.zugleich, soll7.zahl) and meiste <= 8, meiste)
	bis(function() return stand[ich].runde == 8 end, 60, raeumen)
	bis(function() local _, z = lebendig() return z ~= nil end, 10, stark)
	local _, z8 = lebendig()
	local soll8 = W.werte(8, 1)
	pruefe("Zombies, Welle 8 allein: Tempo und Leben wie in Wellen.luau, langsamer als 10 Studs/s und höchstens 60 Leben", z8 ~= nil and math.abs(z8.tempo - soll8.tempo) < 1e-6 and math.abs(z8.maxHp - soll8.leben) < 0.01 and z8.tempo < 10 and z8.maxHp <= 60, z8 and string.format("%.2f Studs/s, %.0f Leben", z8.tempo, z8.maxHp))
	-- Später Einstieg: Punkte je Welle und eine Figur nach höchstens 30 s
	local sieben = dazu("Sieben", 2007)
	local k7, ab = Kampf.von(sieben), M.jetzt()
	pruefe("Zombies: Wer in Welle 8 dazukommt, hat das Startgeld für Welle 8 (mehr als 2.000 Punkte)", k7 ~= nil and k7.punkte == W.startgeld(8) and k7.punkte > 2000 and not k7.lebt, k7 and k7.punkte)
	bis(function() return k7.lebt end, 40, stark)
	local dauer = M.jetzt() - ab
	pruefe("Zombies: … und steht nach 30 Sekunden auf dem Feld, auch wenn die Welle noch läuft", k7.lebt and stand[ich].runde == 8 and dauer >= 29 and dauer <= 31, string.format("%.1f s", dauer))
	table.insert(rufe, ruf())
	-- Gefallen, einer kämpft weiter: nach 30 s zurück, der Countdown läuft bis zum Schluss
	bis(function() return lebendig() > 0 end, 15, stark)
	local z = select(2, lebendig()) or (function() for _, k in Kampf.liste do if k.zombie and k.lebt then return k end end return nil end)()
	table.clear(blicke)
	ab = M.jetzt()
	tot(k1, z)
	lauf(20, stark)
	local text = Gui.totText.Text
	local zuFrueh = k1.lebt
	pruefe("Zombies: Nach 20 Sekunden zählt der Text zum Tod noch", string.find(text, "weiter in 1%d$") ~= nil or string.find(text, "weiter in 9$") ~= nil, text)
	pruefe("Zombies: Die Kamera ist dann längst beim Zuschauen", Zu.aktiv)
	bis(function() return k1.lebt end, 20, stark)
	dauer = M.jetzt() - ab
	pruefe("Zombies zu zweit: Wer fällt, ist nach 30 Sekunden wieder da", not zuFrueh and k1.lebt and dauer >= 29.5 and dauer <= 31, string.format("%.1f s", dauer))
	-- Die neue Welle ist schneller: zurück mit ihr; fällt er gleich wieder, gilt die Zeit ab dem neuen Tod
	bis(function() return lebendig() > 0 end, 15, stark)
	ab = M.jetzt()
	tot(k1, nil)
	bis(function() return k1.lebt end, 25, raeumen)
	local mitWelle = M.jetzt() - ab
	bis(function() return lebendig() > 0 end, 15, stark)
	local ab2 = M.jetzt()
	tot(k1, nil)
	bis(function() return k1.lebt end, 40, stark)
	local zweiter = M.jetzt() - ab2
	pruefe("Zombies: Die nächste Welle holt früher zurück, und der alte Countdown gilt nicht für den nächsten Tod", mitWelle < 25 and zweiter >= 29.5 and zweiter <= 31, string.format("%.1f s, dann %.1f s", mitWelle, zweiter))
	local acht = dazu("Acht", 2008)
	bis(function() return Kampf.von(acht).lebt end, 40, stark)
	table.insert(rufe, ruf())
	pruefe("Schrottkönig: Er ruft allein 1, zu zweit 2, zu dritt 3 Krabbler", table.concat(rufe, " ") == "1 2 3", table.concat(rufe, " "))
	-- Zombie-Shop: die Waffe in der Hand
	k1.punkte = 9000
	local ak
	for i, x in D.WAFFEN do if x.id == "ak47" then ak = i end end
	holen("shared/ZmWaren").MENUE_NUR_PAUSE = false -- [B] Hier geht es um die Knöpfe; dass der Laden im Menü während der Welle zu ist, prüft tests/zmkauf.sh
	tun(ich, "zmKauf", ak)
	lauf(1.2, stark)
	Gui.menu(true, "zmshop")
	local knoepfe = {}
	local gui = ich.PlayerGui:FindFirstChild("Blechduell")
	for _, o in gui:FindFirstChild("Menue"):GetDescendants() do
		if o.ClassName == "TextButton" and (string.find(o.Text, " Punkte", 1, true) or o.Text == "Ausgerüstet") then
			local kopf = o.Parent:FindFirstChildOfClass("TextLabel")
			knoepfe[kopf.Text] = o
		end
	end
	local a, w = knoepfe[D.WAFFEN[ak].n], nil
	for i, x in D.WAFFEN do if x.id == "rpg" then w = knoepfe[x.n] end end
	pruefe("Zombie-Shop: Die Waffe in der Hand heißt „Ausgerüstet“ und lässt sich nicht drücken, der Raketenwerfer kostet 3.000", a ~= nil and a.Text == "Ausgerüstet" and a.Active == false and w ~= nil and string.find(w.Text, "3.000 Punkte", 1, true) ~= nil, (a and a.Text or "–") .. ", " .. (w and w.Text or "–"))
	Gui.menu(false)
	-- Alle am Boden: Das Match ist aus, die geschenkten Punkte zählen am Ende nicht als Leistung
	local verdient = k7.punkte + (k7.ausgegeben or 0)
	for _, sp in { ich, sieben, acht } do tot(Kampf.von(sp), nil) end
	bis(function() return stand[ich].phase == "ende" end, 3)
	local zeile
	for _, e in stand[ich].tafel do if e.uid == 2007 then zeile = e end end
	pruefe("Zombies: Fallen alle, ist das Match aus; die Startpunkte des Späten zählen dort nicht als Leistung", stand[ich].phase == "ende" and zeile ~= nil and zeile.punkte == verdient and verdient < W.startgeld(8), zeile and zeile.punkte)
	fehlerZeigen("Zombies")
end)

print(if ok then "modi: alle " .. n .. " Prüfungen bestanden" else "modi: FEHLER")
if not ok then error("modi: nicht alle Prüfungen bestanden", 0) end
