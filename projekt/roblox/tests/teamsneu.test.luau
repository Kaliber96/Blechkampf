-- ===== Team-Deathmatch: Zusätze (server/Tdmmehr, client/Tdmmehrbild, shared/TdmDaten) =====
M.studio = true
workspace:SetAttribute("TestModus", "tdm")
workspace:SetAttribute("TestKarte", 2)
workspace:SetAttribute("PauseStart", 3)
local Sp = game:GetService("Players")
local T = holen("shared/TdmDaten")
local Vector3, CFrame, Instance, Enum, Color3, os = M.Vector3, M.CFrame, M.Instance, M.Enum, M.Color3, { clock = M.jetzt }
local V3 = Vector3.new
local stand: { [any]: any } = {}
local post: { { an: any, art: string, e: any } } = {} -- alles, was als Effekt hinausgeht (an = nil: an alle)
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Stand" then stand[sp] = a end
		if self.Name == "Effekt" and type(a) == "string" then table.insert(post, { an = sp, art = a, e = b }) end
		return alt(self, sp, a, b, ...)
	end
	local alt2 = M.meta.METH.FireAllClients
	M.meta.METH.FireAllClients = function(self: any, a: any, b: any, ...)
		if self.Name == "Effekt" and type(a) == "string" then table.insert(post, { art = a, e = b }) end
		return alt2(self, a, b, ...)
	end
end
local function kam(art: string, an: any?, f: ((any) -> boolean)?): any
	for i = #post, 1, -1 do
		local p = post[i]
		if p.art == art and (an == nil or p.an == an) and (not f or f(p.e)) then return p.e end
	end
	return nil
end

-- ---------- 1) Nur Rechnungen ----------
do
	local n, i = T.bisLohn(0, false)
	local n2, i2 = T.bisLohn(3, false)
	local n3, i3 = T.bisLohn(0, true)
	pruefe("Serienlohn: 3, 5, 7 und 10 Abschüsse; mit Aufholhilfe je einer weniger", n == 3 and i == 1 and n2 == 2 and i2 == 2 and n3 == 2 and i3 == 1 and T.bisLohn(10, false) == nil and T.LOHN[3].ab == 7 and T.LOHN[4].ab == 10)
	pruefe("Orbitalschlag: Mitte 90, Rand 40, außerhalb des gemalten Kreises nichts", T.orbital(0) == 90 and math.abs(T.orbital(8.5) - 40) < 1e-9 and T.orbital(8.6) == 0 and T.orbital(5) < 90 and T.orbital(5) > 40)
	local m = V3(0, 0, 0)
	pruefe("Kuppel: von außen zu, von innen auf, quer hindurch zu, von oben zu, daneben frei",
		T.kuppel(m, 6, V3(20, 2, 0), V3(1, 2, 0)) == true and T.kuppel(m, 6, V3(1, 2, 0), V3(20, 2, 0)) == false and T.kuppel(m, 6, V3(20, 2, 0), V3(-20, 2, 0)) == true
			and T.kuppel(m, 6, V3(0, 30, 0), V3(1, 2, 0)) == true and T.kuppel(m, 6, V3(20, 2, 9), V3(-20, 2, 9)) == false and T.kuppel(m, 6, V3(20, 2, 0), V3(10, 2, 0)) == false)
	pruefe("Schlussphase: bei 50 ab 45, in kurzen Runden kurz vor dem Ziel", T.schlussAb(50) == 45 and T.schlussAb(10) == 9 and T.schlussAb(3) == 2 and T.schlussAb(1) == 1)
	local best, titel = T.bester({ { id = 1, k = 5, t = 3 }, { id = 2, k = 5, t = 1, marken = 0 }, { id = 3, k = 1, marken = 4 }, { id = 4, k = 0, zone = 22 } })
	pruefe("Spieler des Matches: gleich viele Punkte – weniger Tode gewinnt; Titel gehen an andere", best.id == 2 and #titel == 2 and titel[1].wer.id == 3 and titel[1].zahl == 4 and titel[2].wer.id == 4, #titel)
	local nichts = T.bester({ { id = 1, k = 0 } })
	pruefe("Hat keiner etwas geleistet, gibt es keinen", nichts == nil)
end

skript("server/Main", sv)
local Kampf, Netz, Karten, G, Zu, Privat, Tm = geladen["server/Kampf"], geladen["shared/Netz"], geladen["server/Karten"], geladen["server/Rundenregeln"], geladen["server/Zusatz"], geladen["server/Privat"], geladen["server/Tdmmehr"]
M.karte = function() return Karten.ordner end
local function dazu(name: string, id: number): any
	local sp = M.spieler(name, id, false)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local ich, du = dazu("Eins", 3001), dazu("Zwei", 3002)
local still = true -- Bots stehen
local function ruhe()
	for _, k in Kampf.liste do
		if k.spieler and not k.testStill then k.stillSek = 0 end
		if k.bot and still then k.stunBis = 1e9 elseif k.bot and k.stunBis == 1e9 then k.stunBis = 0 end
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
local naechste: any = nil
Privat.an = true
Privat.warten = function(): any
	local n = naechste
	naechste = nil
	return n
end
local function privat(regeln: any): boolean
	bis(function() return stand[ich] and stand[ich].phase == "pause" end, 60)
	regeln.modus = regeln.modus or "tdm"
	naechste = { modus = regeln.modus, karte = regeln.karte or 2, regeln = regeln }
	local da = bis(function() return stand[ich].phase == "spiel" end, 15)
	M.lauf(0.3, ruhe)
	return da
end
local function schluss()
	if stand[ich].phase == "spiel" then Kampf.beiGGSieg(Kampf.liste[1]) end
	return bis(function() return stand[ich].phase == "pause" end, 60)
end
local function mehrVon(sp: any): any
	Tm.welt.senden()
	return stand[sp].mehr
end
local Aktion = Netz.holen("Aktion")
local function drueck(sp: any, wert: any) Aktion.OnServerEvent:Fire(sp, "mehr", "lohn", wert) end
-- freie Stelle nahe der Mitte mit freier Sicht im Umkreis (für Kuppel und Einschlag)
local function freiPlatz(r: number, weg: { Vector3 }?): Vector3
	for ring = 0, 40 do
		for i = 0, 15 do
			local w = i * math.pi / 8
			local p = V3(math.cos(w) * ring * 1.5, 0, math.sin(w) * ring * 1.5)
			local gut = Karten.frei(p.X, p.Z, 3)
			for j = 0, 15 do
				local v = j * math.pi / 8
				if gut and not Karten.geradeFrei(p, p + V3(math.cos(v), 0, math.sin(v)) * r) then gut = false end
			end
			for _, q in weg or {} do if (q - p).Magnitude < 12 then gut = false end end
			if gut then return p end
		end
	end
	error("kein freier Platz")
end
local function hin(k: any, p: Vector3)
	Kampf.versetzen(k, V3(p.X, 2.3, p.Z))
	k.schutzBis = 0
end
local function lebend(k: any)
	if not (k.lebt and k.wurzel ~= nil) then
		bis(function() return k.lebt and k.wurzel ~= nil end, 10)
		M.lauf(0.3, ruhe) -- ganz ankommen lassen: Sonst stellt das Aufstellen ihn einen Takt später wieder an seinen Startplatz
	end
	k.schutzBis = 0
	k.hp = k.maxHp
	Tm.werteVon(k).panzer = 0
end
local function tdmDinge(art: string?): number
	local o = workspace:FindFirstChild("TdmDinge")
	local n = 0
	if o then for _, t in o:GetChildren() do if not art or t:GetAttribute("Art") == art then n += 1 end end end
	return n
end

-- ---------- 2) Aufbau ----------
pruefe("Match zu zweit beginnt", privat({ bots = 0 }), stand[ich].phase)
do
	local a, b = Kampf.von(ich), Kampf.von(du)
	pruefe("Zwei Menschen, zwei Teams", a.team ~= b.team and #Kampf.liste == 2)
	local S = Tm.lage()
	pruefe("Fünf Zonen, drei Verstärker, fünf feste Masten", #S.zonen == 5 and #S.verst == 3 and tdmDinge("zone") == 5 and tdmDinge("verst") == 3, #S.zonen .. " / " .. #S.verst)
	local zu = true
	for _, z in S.zonen do if Karten.geradeFrei(z.pos + V3(3, 0, 0.1), z.pos + V3(-3, 0, 0.1)) then zu = false end end
	pruefe("Ein Mast ist für alle ein Hindernis", zu)
	local s = mehrVon(ich)
	pruefe("Der Stand nennt Serie, nächsten Lohn und Akku", s and s.tdm == true and s.noch == 3 and s.naechster == 1 and s.team == a.team and s.akku[1] == 0 and s.zone == nil)
end

-- ---------- 3) Serienlohn: Drohne ----------
do
	local k, z = Kampf.von(ich), Kampf.von(du)
	for i = 1, 3 do
		lebend(z)
		Kampf.tot(z, k, false, true)
		if i == 2 then pruefe("Zwei Abschüsse: noch kein Lohn", Tm.werteVon(k).vorrat[1] ~= true) end
	end
	pruefe("Drei Abschüsse in Folge: Drohne im Vorrat, nur er erfährt es", Tm.werteVon(k).vorrat[1] == true and kam("tdm_lohn", ich).nr == 1 and kam("tdm_lohn", du) == nil)
	for _, w in { { nr = 99 }, { nr = "1" }, { nr = 0 / 0 }, { nr = 1.5 }, 7, "x", { nr = 3, ort = V3(0 / 0, 0, 0) }, { nr = 2 } } :: { any } do drueck(ich, w) end
	M.lauf(0.2, ruhe)
	pruefe("Unsinn vom Spieler: nichts passiert, kein Fehler", Zu.fehler == 0 and tdmDinge("drohne") == 0 and Tm.werteVon(k).vorrat[1] == true)
	lebend(z)
	hin(k, freiPlatz(9))
	hin(z, k.wurzel.Position + V3(8, 0, 0))
	post = {}
	drueck(ich, { nr = 1 })
	M.lauf(1.5, ruhe)
	pruefe("Drohne steigt auf, Vorrat leer", tdmDinge("drohne") == 1 and Tm.werteVon(k).vorrat[1] == false and kam("tdm_benutzt", ich) ~= nil)
	local sicht = kam("tdm_sicht", ich)
	pruefe("Sie zeigt ihm den Gegner, dem Gegner nichts", sicht ~= nil and sicht.figuren[1] == z.figur and sicht.art == "drohne" and kam("tdm_sicht", du) == nil)
	hin(z, k.wurzel.Position + V3(0, 0, 400))
	M.lauf(0.8, ruhe)
	post = {}
	M.lauf(1, ruhe)
	pruefe("Weiter weg als 45: nicht zu sehen", kam("tdm_sicht") == nil)
	-- abschießen
	local teil: any = nil
	for _, t in workspace:FindFirstChild("TdmDinge"):GetChildren() do if t:GetAttribute("Art") == "drohne" then teil = t end end
	pruefe("Treffkasten so groß wie das Bild, Kugeln treffen ihn", teil.CanQuery == true and teil.CanCollide == false and math.abs(teil.Size.X - T.DROHNE.HALB * 2) < 1e-9)
	Tm.teil(k, teil, teil.Position, 500)
	pruefe("Das eigene Team schießt sie nicht ab", teil.Parent ~= nil and tdmDinge("drohne") == 1)
	Tm.teil(z, teil, teil.Position + V3(30, 0, 0), 500)
	pruefe("Ein gemeldeter Treffer weit daneben zählt nicht", tdmDinge("drohne") == 1)
	Tm.teil(z, teil, teil.Position, T.DROHNE.HP - 1)
	pruefe("59 Schaden: Sie fliegt noch", tdmDinge("drohne") == 1)
	Tm.teil(z, teil, teil.Position, 1)
	pruefe("60 Schaden: Sie fällt", tdmDinge("drohne") == 0 and kam("tdm_flieger").kaputt == true)
	-- höchstens zwei je Team
	local w = Tm.werteVon(k)
	local g = {}
	for i = 1, 3 do
		w.vorrat[1] = true
		g[i] = Tm.benutzen(k, 1, nil)
	end
	pruefe("Höchstens zwei Drohnen je Team, die dritte bleibt im Vorrat", g[1] == nil and g[2] == nil and type(g[3]) == "string" and w.vorrat[1] == true and tdmDinge("drohne") == 2)
	M.lauf(T.DROHNE.SEK + 0.5, ruhe)
	pruefe("Nach 12 Sekunden sind sie weg", tdmDinge("drohne") == 0)
	w.vorrat[1] = false
end

-- ---------- 4) Wächter, Schild, Orbitalschlag ----------
do
	local k, z = Kampf.von(ich), Kampf.von(du)
	local w = Tm.werteVon(k)
	lebend(k)
	lebend(z)
	local p = freiPlatz(9)
	hin(k, p)
	hin(z, p + V3(7, 0, 0))
	k.serie = 4
	w.bekommen = { true }
	w.vorrat[4] = true
	drueck(ich, { nr = 4 })
	M.lauf(2.2, ruhe)
	pruefe("Wächter schießt auf Gegner in Sicht: 6 Schaden je Treffer", tdmDinge("waechter") == 1 and z.hp < 100 and (100 - z.hp) % T.WAECHTER.DMG == 0 and kam("tdm_schuss") ~= nil, z.hp)
	z.hp = 5
	local vor, punkte = k.k, Tm.welt.teamPunkte(k.team)
	bis(function() return not z.lebt end, 5)
	pruefe("Sein Abschuss zählt fürs Team, aber nicht für die Serie", k.k == vor + 1 and Tm.welt.teamPunkte(k.team) == punkte + 1 and k.serie == 4 and not w.vorrat[2], k.serie)
	M.lauf(T.WAECHTER.SEK, ruhe)
	pruefe("Nach 15 Sekunden ist er weg", tdmDinge("waechter") == 0)
	-- Schild
	lebend(z)
	hin(k, p)
	hin(z, p + V3(9, 0, 0))
	M.lauf(11, ruhe) -- niemand ist in den letzten 10 s hier aufgestellt worden
	z.hp, k.hp = 100, 100
	Tm.werteVon(z).panzer, Tm.werteVon(k).panzer = 0, 0 -- je nach Karte steht hier ein Verstärker-Platz: Dessen Panzer finge die Schüsse ab
	w.vorrat[2] = true
	pruefe("Schild lässt sich auf freiem Boden aufstellen", Tm.benutzen(k, 2, nil) == nil and tdmDinge("schild") == 1)
	Kampf.schaden(k, 30, z, false, nil, { fx = true })
	pruefe("Von außen kommt kein Schuss durch", k.hp == 100 and Tm.lage().schilde[1].hp == T.SCHILD.HP - 30, k.hp)
	Kampf.schaden(z, 30, k, false, nil, { fx = true })
	pruefe("Von innen nach außen schießt man frei", z.hp == 70, z.hp)
	hin(z, p + V3(3, 0, 0))
	Kampf.schaden(k, 30, z, false, nil, { fx = true })
	pruefe("Wer hineinläuft, trifft", k.hp == 70, k.hp)
	hin(z, p + V3(9, 0, 0))
	Kampf.schaden(k, 240, z, false, nil, { fx = true })
	M.lauf(0.2, ruhe)
	pruefe("250 Schaden: Die Kuppel bricht, nur der Rest kommt durch", tdmDinge("schild") == 0 and k.hp == 70 - 20 and kam("tdm_schildAus").kaputt == true and Tm.werteVon(k).schutz == 250, k.hp)
	table.insert(Tm.lage().starts, { pos = k.wurzel.Position + V3(5, 0, 0), t = os.clock() })
	w.vorrat[2] = true
	pruefe("Nicht an einem Startplatz, der gerade benutzt wurde", type(Tm.benutzen(k, 2, nil)) == "string" and w.vorrat[2] == true)
	w.vorrat[2] = false
	-- Orbitalschlag
	hin(k, p)
	hin(z, p + V3(9, 0, 0))
	k.hp, z.hp, k.serie = 100, 100, 4
	Tm.werteVon(z).panzer, Tm.werteVon(k).panzer = 0, 0
	w.vorrat[3] = true
	post = {}
	local grund = Tm.benutzen(k, 3, V3(p.X + 9, 0, p.Z))
	M.lauf(2.2, ruhe)
	pruefe("Orbitalschlag: 2,2 Sekunden nur Warnfläche, noch kein Schaden", grund == nil and tdmDinge("orbital") == 1 and z.hp == 100, grund or z.hp)
	hin(z, p + V3(9, 0, 0))
	M.lauf(0.6, ruhe)
	pruefe("Dann trifft er: rund 90 in der Mitte, den Schützen am eigenen Rand nicht", tdmDinge("orbital") == 0 and z.hp <= 14 and z.hp > 5 and k.hp == 100 and kam("tdm_einschlag") ~= nil, z.hp .. " / " .. k.hp)
	w.vorrat[3] = true
	pruefe("Der Satellit braucht 20 Sekunden", Tm.benutzen(k, 3, p) == "Der Satellit lädt noch" and w.vorrat[3] == true)
	Tm.lage().orbitalAb = { 0, 0 }
	Tm.benutzen(k, 3, V3(p.X + 9, 0, p.Z))
	z.hp = 100
	hin(z, p + V3(9, 0, T.ORBITAL.R + 1))
	M.lauf(2.8, ruhe)
	pruefe("Wer aus der Fläche läuft, bekommt nichts ab", z.hp == 100, z.hp)
	-- viel zu weit gezielt: höchstens 120 weit
	Tm.lage().orbitalAb = { 0, 0 }
	w.vorrat[3] = true
	Tm.benutzen(k, 3, V3(p.X + 4000, 0, p.Z))
	local o = Tm.lage().orbital[1]
	pruefe("Weiter als 120 reicht kein Ziel", o == nil or (o.pos - V3(p.X, 0, p.Z)).Magnitude <= T.ORBITAL.WEIT + 1)
	M.lauf(3, ruhe)
	w.vorrat[3] = false
end

-- ---------- 5) Marken und Akku ----------
do
	local k, z = Kampf.von(ich), Kampf.von(du)
	lebend(k)
	lebend(z)
	local S = Tm.lage()
	for _, m in table.clone(S.marken) do m.bis = 0 end
	M.lauf(0.2, ruhe)
	S.akku = { 0, 0 }
	local p = freiPlatz(6)
	hin(z, p)
	hin(k, p + V3(30, 0, 0))
	M.lauf(0.1, ruhe)
	Kampf.tot(z, k, false, true)
	M.lauf(0.2, ruhe)
	pruefe("Wo einer fällt, liegt eine Marke seines Teams", tdmDinge("marke") == 1 and S.marken[1].team == z.team and (S.marken[1].pos - p).Magnitude < 4)
	k.hp = 50
	hin(k, p)
	M.lauf(0.2, ruhe)
	pruefe("Gegner-Marke: 15 Leben und ein Strich im Team-Akku", k.hp == 65 and S.akku[k.team + 1] == 1 and tdmDinge("marke") == 0, k.hp)
	hin(k, p + V3(30, 0, 0))
	lebend(z)
	hin(z, p)
	M.lauf(0.1, ruhe)
	Kampf.tot(z, k, false, true)
	bis(function() return z.lebt end, 10)
	M.lauf(0.3, ruhe) -- erst ganz ankommen lassen: Sonst stellt das Aufstellen ihn einen Takt später wieder an seinen Startplatz
	z.hp = 50
	hin(z, p)
	M.lauf(0.2, ruhe)
	pruefe("Eigene Marke sichern: 10 Leben, der Akku des Gegners bleibt", z.hp == 60 and S.akku[k.team + 1] == 1 and S.akku[z.team + 1] == 0, z.hp)
	hin(z, p)
	Kampf.tot(z, k, false, true)
	M.lauf(T.MARKE.SEK + 0.3, ruhe)
	pruefe("Nach 12 Sekunden verschwindet sie", tdmDinge("marke") == 0)
	S.akku[k.team + 1] = 9
	lebend(z)
	hin(z, p)
	M.lauf(0.1, ruhe)
	Kampf.tot(z, k, false, true)
	k.hp = 20
	local vor = k.hum.WalkSpeed
	hin(k, p)
	M.lauf(0.2, ruhe)
	local tempo = k.tempoF
	pruefe("Zehnte Marke: Team-Schub – voll repariert, 20 % schneller, Akku leer", k.hp == 100 and k.tempoMehr == T.MARKE.TEMPO and S.akku[k.team + 1] == 0 and kam("tdm_schwung").team == k.team, k.hp)
	pruefe("Nur sein Team ist schneller", z.tempoMehr == nil)
	M.lauf(T.MARKE.SCHWUNG + 0.3, ruhe)
	pruefe("Nach 8 Sekunden wieder normal", k.tempoMehr == nil and (tempo == nil or k.tempoF ~= tempo) and k.hum.WalkSpeed <= vor + 0.01)
end

-- ---------- 6) Sendezone ----------
do
	local k, z = Kampf.von(ich), Kampf.von(du)
	lebend(k)
	lebend(z)
	local S = Tm.lage()
	S.zoneAb = os.clock() + T.ZONE.VORHER
	if S.zone then S.zone.bis = 0 end
	S.zoneBald = nil
	post = {}
	M.lauf(0.3, ruhe)
	local s = mehrVon(ich)
	pruefe("10 Sekunden vorher wird sie angesagt", S.zoneBald ~= nil and kam("tdm_zone").was == "bald" and s.zone ~= nil and s.zone.bald ~= nil and s.zone.bald >= 9)
	hin(k, freiPlatz(3, { S.zonen[S.zoneBald].pos }))
	hin(z, k.wurzel.Position + V3(3, 0, 0))
	M.lauf(10.2, ruhe)
	pruefe("Dann ist sie offen", S.zone ~= nil and kam("tdm_zone").was == "auf")
	local o = S.zone.pos
	local a0, b0 = Tm.welt.teamPunkte(k.team), Tm.welt.teamPunkte(z.team)
	hin(k, o + V3(3, 0, 0))
	M.lauf(5.3, ruhe)
	pruefe("Allein darin: nach 5 Sekunden ein Teampunkt", Tm.welt.teamPunkte(k.team) == a0 + 1 and Tm.welt.teamPunkte(z.team) == b0, Tm.welt.teamPunkte(k.team) - a0)
	local teil = S.zonen[S.zone.nr].teil
	pruefe("Der Mast zeigt, wem sie gehört", teil:GetAttribute("Halter") == k.team and teil:GetAttribute("Zustand") == "an")
	hin(z, o + V3(-3, 0, 0))
	M.lauf(6, ruhe)
	pruefe("Umkämpft: kein Punkt für niemanden", Tm.welt.teamPunkte(k.team) == a0 + 1 and Tm.welt.teamPunkte(z.team) == b0 and teil:GetAttribute("Halter") == 2)
	hin(z, o + V3(-30, 0, 0))
	k.testStill, k.stillSek = true, 30
	M.lauf(6, function() ruhe() k.stillSek = 30 end)
	pruefe("Wer untätig herumsteht, hält keine Zone", Tm.welt.teamPunkte(k.team) == a0 + 1)
	k.testStill, k.stillSek = nil, 0
	S.zone.bis = os.clock() + 60
	M.lauf(45, ruhe)
	pruefe("Höchstens 8 Punkte, dann ist sie zu", S.zone == nil and Tm.welt.teamPunkte(k.team) == a0 + 8 and Tm.welt.teamPunkte(z.team) == b0 and kam("tdm_zone").was == "zu", Tm.welt.teamPunkte(k.team) - a0)
	pruefe("Sekunden in der Zone zählen für die Ehrung", Tm.werteVon(k).zone > 30 and Tm.werteVon(k).zone < 60, Tm.werteVon(k).zone)
	S.zoneAb = os.clock()
	M.lauf(0.4, ruhe)
	pruefe("Nie zweimal nacheinander dieselbe", S.zone ~= nil and S.zone.nr ~= nil)
	hin(k, freiPlatz(3, { S.zone.pos }))
	M.lauf(T.ZONE.DAUER + 0.3, ruhe)
	pruefe("Hält sie niemand, schließt sie nach 40 Sekunden", S.zone == nil)
end

-- ---------- 7) Verstärker ----------
do
	local k, z = Kampf.von(ich), Kampf.von(du)
	lebend(k)
	lebend(z)
	local S = Tm.lage()
	S.zoneAb = os.clock() + 1e5
	local v = S.verst[1]
	local fern = freiPlatz(3, { v.pos, S.verst[2].pos, S.verst[3].pos })
	hin(z, fern)
	local function nimm(sorte: number)
		hin(k, fern)
		v.sorte, v.bereit = sorte, true
		hin(k, v.pos + V3(1.5, 0, 0))
		M.lauf(0.2, ruhe)
	end
	nimm(1)
	pruefe("Tempo: 25 % schneller, der Platz ist leer, danach kommt die nächste Sorte", k.tempoMehr == 1.25 and v.bereit == false and v.sorte == 2 and v.teil:GetAttribute("Bereit") == false)
	hin(k, fern)
	M.lauf(10.3, ruhe)
	pruefe("Nach 10 Sekunden wieder normal", k.tempoMehr == nil)
	nimm(2)
	k.hp = 100
	Kampf.schaden(k, 30, z, false, nil, { fx = true })
	pruefe("Panzer: fängt 50 Schaden ab", k.hp == 100 and k.figur:GetAttribute("TdmPanzer") == 20, k.hp)
	Kampf.schaden(k, 30, z, false, nil, { fx = true })
	pruefe("Danach geht der Rest durch", k.hp == 90 and k.figur:GetAttribute("TdmPanzer") == nil, k.hp)
	k.hp = 100
	hin(k, fern)
	v.sorte, v.bereit = 3, true
	hin(k, v.pos + V3(1.5, 0, 0))
	M.lauf(0.3, ruhe)
	pruefe("Reparatur bleibt liegen, wenn nichts fehlt", v.bereit == true)
	k.hp = 10
	M.lauf(0.2, ruhe)
	pruefe("Reparatur: voll", k.hp == 100 and v.bereit == false)
	hin(z, v.pos + V3(12, 0, 0))
	post = {}
	nimm(4)
	M.lauf(0.6, ruhe)
	local e = kam("tdm_sicht", ich)
	pruefe("Späher: zeigt nur ihm die Gegner in der Nähe", e ~= nil and e.art == "spaeher" and kam("tdm_sicht", du) == nil)
	M.lauf(T.VPLATZ.PAUSE + 0.5, function() ruhe() hin(k, fern) end)
	pruefe("Nach 25 Sekunden ist wieder etwas da", v.bereit == true)
end

-- ---------- 8) Kopfgeld ----------
do
	local k, z = Kampf.von(ich), Kampf.von(du)
	lebend(k)
	lebend(z)
	local S = Tm.lage()
	local p = freiPlatz(4)
	hin(k, p)
	hin(z, p + V3(6, 0, 0))
	S.gesuchtAb = os.clock()
	k.k, z.k = 6, 3
	M.lauf(0.2, ruhe)
	pruefe("Kein Kopfgeld, solange nicht in beiden Teams einer vier Abschüsse hat", #S.gesucht == 0 or k.k < 4)
	S.gesuchtAb = os.clock()
	z.k = 5
	post = {}
	M.lauf(1.4, ruhe)
	pruefe("Der Beste jedes Teams wird gesucht, mit Bild für den Steckbrief", #S.gesucht == 2 and z.figur:GetAttribute("TdmGesucht") == true and kam("tdm_gesucht").was == "neu" and kam("tdm_gesucht").bild.farbe ~= nil and #mehrVon(ich).gesucht == 2)
	pruefe("Sein Ort blitzt nur beim Gegner auf", kam("tdm_sicht", ich, function(e) return e.art == "gesucht" and e.figuren[1] == z.figur end) ~= nil and kam("tdm_sicht", du, function(e) return e.figuren[1] == z.figur end) == nil)
	local vor = Tm.welt.teamPunkte(k.team)
	Kampf.tot(z, k, false, true)
	pruefe("Gefasst: 1 Punkt für den Abschuss, 2 dazu", Tm.welt.teamPunkte(k.team) == vor + 3 and kam("tdm_gesucht").was == "gefasst", Tm.welt.teamPunkte(k.team) - vor)
	local serie = k.serie
	M.lauf(30, ruhe)
	pruefe("Wer 30 Sekunden übersteht, bekommt einen in der Serie gutgeschrieben", #S.gesucht == 0 and k.serie == serie + 1 and k.figur:GetAttribute("TdmGesucht") == nil, k.serie - serie)
end

-- ---------- 9) Aufholhilfe ----------
do
	local k, z = Kampf.von(ich), Kampf.von(du)
	local S = Tm.lage()
	S.gesuchtAb = os.clock() + 1e5
	local diff = Tm.welt.teamPunkte(k.team) - Tm.welt.teamPunkte(z.team)
	S.punkte[z.team + 1] += diff
	M.lauf(0.7, ruhe) -- Gleichstand: Eine laufende Hilfe endet
	S.punkte[z.team + 1] -= 11
	M.lauf(0.7, ruhe)
	pruefe("11 Punkte zurück: noch keine Hilfe", S.hilfe == nil and Tm.wiederSek(z) == nil)
	S.punkte[z.team + 1] -= 1
	M.lauf(0.7, ruhe)
	pruefe("12 Punkte zurück: schneller wieder da (2 s), Serienlohn einen früher", S.hilfe == z.team and Tm.wiederSek(z) == 2 and Tm.wiederSek(k) == nil and Kampf.wiederSek(z) == 2)
	lebend(z)
	Tm.werteVon(z).bekommen, Tm.werteVon(z).vorrat = {}, {}
	z.serie = 1
	lebend(k)
	Kampf.tot(k, z, false, true)
	pruefe("Der Zweite in Folge bringt schon die Drohne", Tm.werteVon(z).vorrat[1] == true and z.serie == 2, z.serie)
	-- setzt die Hilfe mitten in der Serie ein, geht keine Stufe verloren
	z.serie = 5
	Tm.werteVon(z).bekommen = { true }
	lebend(k)
	Kampf.tot(k, z, false, true)
	pruefe("Keine Stufe geht verloren, wenn die Hilfe mitten in der Serie beginnt", Tm.werteVon(z).vorrat[2] == true and Tm.werteVon(z).vorrat[3] == true, z.serie)
	S.punkte[z.team + 1] += 6
	M.lauf(0.7, ruhe)
	pruefe("Unter 7 Punkten Rückstand endet sie", S.hilfe == nil and Kampf.wiederSek(z) ~= 2)
end

-- ---------- 10) Schlussphase und goldener Punkt ----------
do
	local k, z = Kampf.von(ich), Kampf.von(du)
	local S = Tm.lage()
	pruefe("Vorher keine Schlussphase", S.schluss == false)
	Tm.welt.Z.bis = os.clock() + 59
	post = {}
	M.lauf(0.7, ruhe)
	pruefe("Letzte Minute: Zone in der Mitte offen", S.schluss == true and S.zone ~= nil and S.zone.nr == 3 and kam("tdm_schluss").gold == false and mehrVon(ich).schluss == true)
	lebend(k)
	lebend(z)
	local p = freiPlatz(5, { S.zone.pos })
	S.akku = { 0, 0 }
	hin(z, p)
	hin(k, p + V3(20, 0, 0))
	M.lauf(0.1, ruhe)
	Kampf.tot(z, k, false, true)
	hin(k, p)
	M.lauf(0.2, ruhe)
	pruefe("Marken zählen doppelt", S.akku[k.team + 1] == 2, S.akku[k.team + 1])
	-- Gleichstand
	S.punkte[k.team + 1] += Tm.welt.teamPunkte(z.team) - Tm.welt.teamPunkte(k.team)
	pruefe("Gleichstand", Tm.welt.teamPunkte(0) == Tm.welt.teamPunkte(1))
	Tm.welt.Z.bis = os.clock() + 0.2
	lebend(z)
	hin(z, p + V3(12, 0, 0))
	M.lauf(1, ruhe)
	pruefe("Gleichstand am Ende: 60 Sekunden, der nächste Punkt gewinnt", stand[ich].phase == "spiel" and S.gold == true and kam("tdm_schluss").gold == true and Tm.welt.Z.bis - os.clock() > 55)
	Kampf.tot(z, k, false, true)
	M.lauf(0.6, ruhe)
	pruefe("Ein Abschuss entscheidet", stand[ich].phase == "ende" and stand[ich].siegerTeam == k.team, stand[ich].phase)
	local e = kam("tdm_held")
	pruefe("Spieler des Matches mit Bild und echten Zahlen", e ~= nil and e.name == (if e.team == k.team then k.name else z.name) and e.k > 0 and e.bild.farbe ~= nil and e.bot == false, e and e.k)
	pruefe("Am Ende liegt und fliegt nichts mehr herum", tdmDinge("marke") == 0 and tdmDinge("drohne") == 0 and tdmDinge("schild") == 0 and k.tempoMehr == nil)
end
do
	-- Zusatz.weg() allein muss reichen, auch wenn die Karte stehen bleibt
	bis(function() return stand[ich].phase == "ende" end, 5)
	local function mastenDa(): number
		local n2 = 0
		for _, t in if Karten.ordner then Karten.ordner:GetDescendants() else {} do if t.Name == "TdmMast" then n2 += 1 end end
		return n2
	end
	local vor = mastenDa()
	local mast = Tm.lage().zonen[3].pos
	local zu = not Karten.geradeFrei(mast + V3(3, 0, 0.1), mast + V3(-3, 0, 0.1))
	Tm.weg()
	pruefe("Abräumen nimmt die Masten mit, der Platz ist wieder frei", vor == 5 and zu and mastenDa() == 0 and Karten.geradeFrei(mast + V3(3, 0, 0.1), mast + V3(-3, 0, 0.1)), vor .. " → " .. mastenDa())
end
schluss()
pruefe("Nach dem Match ist alles weg", workspace:FindFirstChild("TdmDinge") == nil and Tm.lage() == nil)

-- ---------- 11) Gleichstand ohne Entscheidung, Ausstieg mitten im Ereignis, andere Spielart danach ----------
do
	pruefe("Kurzes Match: 60 Sekunden", privat({ bots = 0, zeit = 60, karte = 9 })) -- Containerhafen: In der Mitte steht alles voll
	do
		-- nachgemessen mit dem Wegenetz der Bots, von je drei Startstellen
		local w, h = Karten.aktuell.w, Karten.aktuell.h
		local schlimm = 0
		for _, l in { Tm.lage().zonen, Tm.lage().verst } do
			for _, o in l do
				local s = { 0, 0 }
				for seite = 1, 2 do
					for _, fz in { 0.2, 0.5, 0.8 } do
						local _, d = Karten.wegpunkt(Karten.feld(V3((if seite == 1 then -0.34 else 0.34) * w, 0, (fz - 0.5) * h)), o.pos + V3(0, 0, 1.6))
						s[seite] += d / 3
					end
				end
				schlimm = math.max(schlimm, math.abs(s[1] - s[2]))
			end
		end
		pruefe("Beide Teams laufen zu jeder Zone und jedem Verstärker gleich weit (höchstens 8 Studs Unterschied)", #Tm.lage().zonen == 5 and #Tm.lage().verst == 3 and schlimm <= 8, string.format("%.1f", schlimm))
	end
	local ab = M.jetzt()
	local a, b = freiPlatz(3), nil
	hin(Kampf.von(ich), a)
	hin(Kampf.von(du), a + V3(3, 0, 0)) -- beide am selben Fleck: Niemand hält allein
	bis(function() return stand[ich].phase ~= "spiel" end, 200)
	pruefe("Trifft in der Verlängerung niemand, endet es unentschieden – genau einmal verlängert", stand[ich].siegerTeam == nil and M.jetzt() - ab > 115 and M.jetzt() - ab < 125, M.jetzt() - ab)
	b = nil
	schluss()
	pruefe("Nächstes Match, mit Bots", privat({ bots = 4 }))
	local k = Kampf.von(du)
	local S = Tm.lage()
	hin(k, freiPlatz(6))
	local w = Tm.werteVon(k)
	w.vorrat = { true, false, true, false }
	Tm.benutzen(k, 1, nil)
	Tm.benutzen(k, 3, k.wurzel.Position + V3(10, 0, 0))
	table.insert(S.gesucht, { k = k, bis = os.clock() + 20, ab = 0 })
	k.figur:SetAttribute("TdmGesucht", true)
	pruefe("Drohne, Einschlag und Kopfgeld laufen", tdmDinge("drohne") == 1 and tdmDinge("orbital") == 1 and #S.gesucht == 1)
	Sp.PlayerRemoving:Fire(du)
	du.Parent = nil
	M.lauf(4, ruhe)
	pruefe("Er geht mittendrin: Drohne weg, Einschlag ohne Folgen, kein Kopfgeld, kein Fehler", tdmDinge("drohne") == 0 and tdmDinge("orbital") == 0 and #S.gesucht == 0 and Zu.fehler == 0, Zu.fehler)
	schluss()
	pruefe("Danach Klassik auf derselben Karte", privat({ modus = "kl", bots = 1 }))
	local rest = 0
	for _, t in Karten.ordner:GetDescendants() do if t.Name == "TdmMast" then rest += 1 end end
	pruefe("Nichts bleibt zurück: kein Mast, kein Ding, kein Tempo", rest == 0 and workspace:FindFirstChild("TdmDinge") == nil and Kampf.von(ich).tempoMehr == nil and workspace.Gravity == 93.75 and stand[ich].mehr == nil or (stand[ich].mehr and stand[ich].mehr.tdm == nil and rest == 0))
	schluss()
	pruefe("Private Runde ohne Extras", privat({ bots = 2, extras = false }))
	local z: any = nil
	for _, q in Kampf.liste do if q.team ~= Kampf.von(ich).team then z = q end end
	for _ = 1, 3 do
		lebend(z)
		Kampf.tot(z, Kampf.von(ich), false, true)
	end
	pruefe("Extras aus: keine Zone, keine Marke, kein Lohn, 3 Abschüsse sind 3 Punkte", workspace:FindFirstChild("TdmDinge") == nil and stand[ich].mehr == nil and Tm.welt.teamPunkte(Kampf.von(ich).team) == 3)
	schluss()
end

-- ---------- 12) Bots benutzen es ----------
do
	pruefe("Match mit sieben Bots", privat({ bots = 7 }))
	still = false
	local S = Tm.lage()
	S.zoneAb = os.clock() + 9
	local k: any = nil
	for _, q in Kampf.liste do if q.bot then k = q end end
	Tm.werteVon(k).vorrat[1] = true
	M.lauf(4, ruhe)
	pruefe("Ein Bot setzt seine Drohne selbst ein", Tm.zahlen.benutzt_drohne ~= nil)
	bis(function() return S.zone ~= nil end, 20)
	local da = bis(function() return (Tm.zahlen.zonenpunkt or 0) >= 1 end, 120) -- zwei Zonen lang: In der ersten kämpfen sie manchmal nur um den Rand
	pruefe("Bots gehen in die Zone und holen Punkte", da, Tm.zahlen.zonenpunkt)
	-- Warnfläche unter einem Bot: Er läuft hinaus
	local gut, alle, plan, plaene = 0, 0, 0, 0
	for _ = 1, 6 do
		local ziel: any = nil
		for _, q in Kampf.liste do if q.bot and q.lebt and q.wurzel then ziel = q end end
		if not ziel then M.lauf(1, ruhe) continue end
		local wer: any = nil
		for _, q in Kampf.liste do if q.team ~= ziel.team then wer = q end end
		local p = ziel.wurzel.Position
		local g = V3(p.X, 0, p.Z)
		local teil = Instance.new("Part")
		teil.Parent = workspace:FindFirstChild("TdmDinge")
		table.insert(S.orbital, { k = wer, team = wer.team, pos = g, ab = os.clock(), bis = os.clock() + T.ORBITAL.WARN, teil = teil })
		M.lauf(1.2, ruhe)
		if ziel.lebt then
			-- sein Vorhaben führt aus dem Kreis hinaus (oder er ist schon draußen)
			plaene += 1
			local v = Tm.botPlan(ziel)
			local da: Vector3 = ziel.wurzel.Position
			local draussen = V3(da.X - g.X, 0, da.Z - g.Z).Magnitude > T.ORBITAL.R
			if draussen or (v and v.eilig and v.wp and V3(v.wp.X - g.X, 0, v.wp.Z - g.Z).Magnitude > T.ORBITAL.R and ziel.ki.deck == v.wp) then plan += 1 end
		end
		M.lauf(T.ORBITAL.WARN - 1.3, ruhe)
		if ziel.lebt then
			alle += 1
			if V3(ziel.wurzel.Position.X - g.X, 0, ziel.wurzel.Position.Z - g.Z).Magnitude > T.ORBITAL.R - T.ORBITAL.INNEN - 0.5 then gut += 1 end
		end
		M.lauf(0.4, ruhe)
	end
	pruefe("Bots laufen aus der Warnfläche (die meisten schaffen es)", alle >= 3 and gut >= alle * 0.6, gut .. " von " .. alle)
	pruefe("Jeder von ihnen hat den Weg hinaus als Vorhaben", plaene >= 3 and plan == plaene, plan .. " von " .. plaene)
	do
		-- stehender Bot, damit nicht der Zufall des Gefechts entscheidet
		local q: any = nil
		bis(function() for _, x in Kampf.liste do if x.bot and x.lebt and x.wurzel then q = x end end return q ~= nil end, 10)
		local p: Vector3 = q.wurzel.Position
		local teil = Instance.new("Part")
		teil.Parent = workspace:FindFirstChild("TdmDinge")
		local gegner: any = nil
		for _, x in Kampf.liste do if x.team ~= q.team then gegner = x end end
		local o = { k = gegner, team = gegner.team, pos = V3(p.X + 2, 0, p.Z), ab = os.clock() - 1.5, bis = os.clock() + 9, teil = teil }
		table.insert(S.orbital, o)
		local v = Tm.botPlan(q)
		pruefe("Warnfläche: Der Bot will auf dem kürzesten Weg hinaus", v ~= nil and v.eilig == true and V3(v.wp.X - o.pos.X, 0, v.wp.Z - o.pos.Z).Magnitude > T.ORBITAL.R and (V3(v.wp.X, 0, v.wp.Z) - V3(p.X, 0, p.Z)).Magnitude < T.ORBITAL.R * 2, v and v.wp and tostring((v.wp - p).Magnitude))
		o.team = q.team
		local v2 = Tm.botPlan(q)
		pruefe("Vor dem eigenen Einschlag läuft niemand davon", not (v2 and v2.wp == v.wp))
		table.remove(S.orbital, table.find(S.orbital, o))
		teil:Destroy()
	end
	bis(function() return stand[ich].phase ~= "spiel" end, 480)
	local z = Tm.zahlen
	pruefe("Ein ganzes Match: Marken, Verstärker, Zonen und Lohn werden benutzt", (z.markeGegner or 0) > 3 and ((z.verst_tempo or 0) + (z.verst_panzer or 0) + (z.verst_reparatur or 0) + (z.verst_spaeher or 0)) > 2 and (z.zone or 0) >= 1, z.markeGegner)
	pruefe("Ohne einen einzigen Fehler im Zusatz", Zu.fehler == 0, Zu.fehler)
	still = true
	schluss()
end
-- ---------- 12b) Ein Bot ohne Gegner in Sicht holt die fremde Drohne herunter ----------
do
	pruefe("Match gegen einen Bot", privat({ bots = 1 }))
	-- die Nachbildung kennt für Strahlen nur Wände und Roboter: hier treffen sie auch die Teile in TdmDinge, die CanQuery haben (wie in Roblox)
	local alt = M.meta.METH.Raycast
	M.meta.METH.Raycast = function(s: any, von: any, weg: any, params: any)
		local r = alt(s, von, weg, params)
		local d = workspace:FindFirstChild("TdmDinge")
		if not d or not params or params.FilterType == Enum.RaycastFilterType.Include then return r end
		local l = weg.Magnitude
		if l < 1e-6 then return r end
		local e = weg / l
		local best, bt = nil, if r then r.Distance else l
		for _, x in d:GetChildren() do
			if x.CanQuery ~= true then continue end
			local c = x.Position - von
			local q = c:Dot(e)
			if q > 0 and q < bt and c:Dot(c) - q * q < 1.21 then best, bt = x, q end
		end
		return if best then { Instance = best, Position = von + e * bt, Normal = -e, Distance = bt } else r
	end
	local k = Kampf.von(ich)
	local b: any = nil
	for _, q in Kampf.liste do if q.bot then b = q end end
	lebend(k)
	lebend(b)
	local p = freiPlatz(9)
	hin(k, p)
	hin(b, p + V3(8, 0, 0))
	Kampf.waffeSetzen(b, 6) -- eine Waffe ohne Explosion (mit Raketen schießt kein Bot auf Drohnen)
	Tm.werteVon(k).vorrat[1] = true
	Tm.benutzen(k, 1, nil)
	M.lauf(0.7, ruhe)
	Kampf.tot(k, nil, false, true) -- er selbst ist weg, die Drohne kreist weiter
	still = false
	local da = tdmDinge("drohne")
	local flug: any = nil
	for _, x in workspace:FindFirstChild("TdmDinge"):GetChildren() do if x:GetAttribute("Art") == "drohne" then flug = x end end
	local function rest(): number return if tdmDinge("drohne") == 0 then 0 else tonumber(flug:GetAttribute("Leben")) or T.DROHNE.HP end
	bis(function() return rest() < T.DROHNE.HP end, 3)
	pruefe("Der Bot schießt auf die Drohne und trifft sie", da == 1 and rest() < T.DROHNE.HP, da .. " / noch " .. rest() .. " Leben")
	M.meta.METH.Raycast = alt
	still = true
	schluss()
end
fehlerZeigen("Team-Zusätze Server")

-- ---------- 13) Spieler-Teil: Anzeige, Gestalten, Bedienung ----------
do
	local lokal = M.spieler("Ich", 4001, true)
	local pg = Instance.new("Folder")
	pg.Name = "PlayerGui"
	pg.Parent = lokal
	local Bild, Leistung, Ansage = holen("client/Tdmmehrbild"), holen("client/Leistung"), holen("client/Ansage")
	local UIS = game:GetService("UserInputService")
	local meld: { string } = {}
	local art = "tastatur"
	local Gui: any = { touch = true, menuOffen = false, eingabe = function() return art end, meldung = function(t: string) table.insert(meld, t) end, banner = function() end }
	Bild.start(Gui)
	local mensch: any = lokal
	mensch.Character = Instance.new("Model")
	local cam = workspace.CurrentCamera
	cam.CFrame = CFrame.lookAt(V3(0, 8, -40), V3(0, 2, 0))
	local o = Instance.new("Folder")
	o.Name = "TdmDinge"
	o.Parent = workspace
	local function ding(a: string, p: Vector3, w: any): any
		local t = Instance.new("Part")
		t.Anchored, t.Position, t.CanQuery = true, p, a == "drohne" or a == "waechter"
		t:SetAttribute("Art", a)
		for n2, v in w do t:SetAttribute(n2, v) end
		t.Parent = o
		return t
	end
	local eigen = ding("drohne", V3(0, 9, 0), { Team = 0, Id = 1, Sek = 12 })
	local fremd = ding("waechter", V3(5, 5, 0), { Team = 1, Id = 2, Sek = 15, U = 0 })
	ding("marke", V3(-5, 1.7, 0), { Team = 1, Id = 3, Sek = 12 })
	local zone = ding("zone", V3(10, 0, 10), { Nr = 2, Id = 4, Zustand = "bald", Halter = -1, Anteil = 0 })
	ding("verst", V3(-10, 0, 10), { Id = 5, Sorte = 2, Bereit = true, Pause = 25 })
	ding("schild", V3(20, 0, 0), { Team = 0, Id = 6, Sek = 10, Anteil = 0.6 })
	ding("orbital", V3(-20, 0, 0), { Team = 1, Id = 7, Sek = 2.5 })
	local function st(m: any): any
		m.tdm = true
		m.team = m.team or 0
		m.akku = m.akku or { 4, 9 }
		return { modus = "tdm", phase = "spiel", rest = 200, mehr = m }
	end
	local wurzel = Instance.new("Part")
	local s = st({ vorrat = { false, false, false, false }, noch = 2, naechster = 1, serie = 1, zone = { nr = 2, bald = 7, pos = zone.Position } })
	local function bilder(k: number) for _ = 1, k do M.lauf(0.03) Bild.bild(0.03, cam, wurzel) end end
	for stufe = 1, 3 do
		Leistung.stufe = stufe
		Bild.stand(nil, s)
		bilder(20)
		local n0 = 0
		for _ in Bild.dinge do n0 += 1 end
		pruefe("Stufe " .. stufe .. ": Jedes Ding hat seine Gestalt", n0 == 7, n0)
		if stufe < 3 then
			Bild.aufraeumen()
			local n1 = 0
			for _ in Bild.dinge do n1 += 1 end
			pruefe("Aufräumen lässt nichts stehen", n1 == 0 and Bild.anzeige.Enabled == false)
		end
	end
	local function gesagt(was: string): number
		local z = 0
		for _, t in meld do if string.find(t, was, 1, true) then z += 1 end end
		return z
	end
	art = "touch"
	local meldVor = gesagt("Abschüsse")
	Bild.stand(nil, s)
	bilder(40)
	pruefe("Serienlohn: Lebend und erst mit einem Abschuss gibt es noch keine Erklärung", gesagt("Abschüsse") == 0 and meldVor == 0, table.concat(meld, " | "))
	local leer = 0
	for _, l in T.LOHN do local b = Bild.anzeige:FindFirstChild(l.id, true) if b and b.Active == false then leer += 1 end end
	pruefe("Handy: Leere Lohn-Kacheln halten den Daumen nicht auf", leer == #T.LOHN, leer)
	Bild.stand(nil, st({ vorrat = { true, false, false, false }, noch = 1, naechster = 2, serie = 2 }))
	bilder(40)
	pruefe("… beim zweiten in Folge kommt sie, einmal und kurz (höchstens 70 Zeichen)", gesagt("Abschüsse") == 1 and (function() for _, t in meld do if (string.find(t, "Abschüsse", 1, true) or string.find(t, "Sammle", 1, true)) and #t > 70 then return false end end return true end)(), table.concat(meld, " | "))
	pruefe("… eine Kachel mit Vorrat lässt sich antippen", Bild.anzeige:FindFirstChild(T.LOHN[1].id, true).Active == true)
	art = "tastatur"
	Bild.stand(nil, s)
	bilder(2)
	pruefe("Durch die eigene Drohne schießt man hindurch, die fremde ist ein Ziel", eigen.CanQuery == false and fremd.CanQuery == true)
	pruefe("Anzeige sichtbar, Knopf am Handy nur mit Vorrat", Bild.anzeige.Enabled == true and Bild.handy ~= nil and Bild.handy.Visible == false)
	pruefe("Ohne Vorrat tut die Taste nichts", Bild.taste(Enum.KeyCode.E) == false)
	-- Aufträge an den Server mitlesen
	local los: { any } = {}
	local alt = M.meta.METH.FireServer
	M.meta.METH.FireServer = function(self: any, a: any, b: any, c: any, ...)
		if self.Name == "Aktion" and a == "mehr" then table.insert(los, c) end
		return if alt then alt(self, a, b, c, ...) else nil
	end
	local s2 = st({ vorrat = { true, false, true, false }, noch = 1, naechster = 4, serie = 9, satellit = 0, panzer = 30, zone = { nr = 2, rest = 20, pos = zone.Position }, gesucht = { { name = "Bolzen", team = 1, u = 0, rest = 12 } } })
	zone:SetAttribute("Zustand", "an")
	zone:SetAttribute("Halter", 0)
	zone:SetAttribute("Anteil", 0.4)
	Bild.stand(s, s2)
	bilder(8)
	pruefe("Mit Vorrat: Knopf da", Bild.handy.Visible == true)
	-- F wechselt, E setzt ein; der Orbitalschlag wartet aufs Loslassen
	pruefe("E: gewählt ist der wertvollste, der Orbitalschlag zielt erst", Bild.taste(Enum.KeyCode.E) == true and #los == 0)
	bilder(3)
	UIS.InputEnded:Fire({ KeyCode = Enum.KeyCode.E, UserInputType = Enum.UserInputType.Keyboard })
	pruefe("Loslassen feuert mit Ziel", #los == 1 and los[1].nr == 3 and (los[1].ort == nil or typeof(los[1].ort) == "Vector3"), #los)
	pruefe("F wechselt zur Drohne, E setzt sie sofort ein", Bild.taste(Enum.KeyCode.F) == true and Bild.taste(Enum.KeyCode.E) == true and #los == 2 and los[2].nr == 1, #los)
	art = "pad"
	pruefe("Controller: Steuerkreuz rechts und Y", Bild.taste(Enum.KeyCode.DPadRight) == true and Bild.taste(Enum.KeyCode.ButtonY) == true)
	UIS.InputEnded:Fire({ KeyCode = Enum.KeyCode.ButtonY, UserInputType = Enum.UserInputType.Gamepad1 })
	pruefe("Y loslassen feuert", #los == 3 and los[3].nr == 3, #los)
	Bild.handy.InputBegan:Fire({ UserInputType = Enum.UserInputType.Touch, KeyCode = Enum.KeyCode.Unknown })
	bilder(2)
	Bild.loslassen()
	pruefe("Handy-Knopf: antippen und loslassen feuert", #los == 4, #los)
	-- jedes Ereignis einmal, auf jeder Stufe
	local figur = Instance.new("Model")
	figur.Name = "Gegner"
	local fw = Instance.new("Part")
	fw.Name = "HumanoidRootPart"
	fw.Parent = figur
	figur.PrimaryPart = fw
	figur.Parent = workspace
	figur:SetAttribute("TdmPanzer", 30)
	figur:SetAttribute("TdmGesucht", true)
	local e0 = #M.fehler
	local aussehen = { farbe = Color3.fromRGB(200, 60, 50), akzent = Color3.fromRGB(40, 40, 50), arm = Color3.fromRGB(90, 90, 90), hut = 0, skin = 0, wi = 3 }
	local alles: { { any } } = {
		{ "tdm_sicht", { figuren = { figur }, sek = 0.6, art = "drohne" } }, { "tdm_lohn", { nr = 2 } }, { "tdm_benutzt", { nr = 2 } }, { "tdm_flieger", { pos = V3(0, 5, 0), kaputt = true, art = "drohne" } }, { "tdm_flieger", { pos = V3(0, 5, 0), kaputt = false, art = "drohne" } },
		{ "tdm_schuss", { id = 2, von = V3(5, 5, 0), nach = V3(0, 2, 5), team = 1 } }, { "tdm_schildTreffer", { pos = V3(20, 4, 0), mitte = V3(20, 0, 0), team = 0 } }, { "tdm_schildAus", { pos = V3(20, 0, 0), kaputt = true, team = 0 } }, { "tdm_einschlag", { pos = V3(-20, 0, 0) } },
		{ "tdm_marke", { pos = V3(-5, 1.7, 0), wer = 1, u = 4001, fremd = true, team = 0, akku = 5 } }, { "tdm_marke", { pos = V3(-5, 1.7, 0), wer = 1, fremd = false, team = 1, akku = 5 } }, { "tdm_schwung", { team = 0, sek = 8 } }, { "tdm_schwung", { team = 1, sek = 8 } },
		{ "tdm_verst", { pos = V3(-10, 0, 10), sorte = 1, wer = 1, u = 4001, sek = 10 } }, { "tdm_verst", { pos = V3(-10, 0, 10), sorte = 4, wer = 2, sek = 8 } }, { "tdm_panzer", { figur = figur, leer = false, u = 4001, rest = 20 } },
		{ "tdm_zone", { nr = 2, was = "bald" } }, { "tdm_zone", { nr = 2, was = "auf" } }, { "tdm_zone", { nr = 2, was = "punkt", team = 0 } }, { "tdm_zone", { nr = 2, was = "zu", punkte = { 3, 1 } } },
		{ "tdm_gesucht", { was = "neu", name = "Bolzen", id = 5, team = 1, bild = aussehen, sek = 30 } }, { "tdm_gesucht", { was = "neu", name = "Ich", id = 1, u = 4001, team = 0, bild = aussehen, sek = 30 } }, { "tdm_gesucht", { was = "gefasst", name = "Ich", u = 4001, team = 0 } }, { "tdm_gesucht", { was = "ueberlebt", name = "Ich", u = 4001, team = 0 } },
		{ "tdm_hilfe", { team = 0, an = true } }, { "tdm_hilfe", { team = 1, an = true } }, { "tdm_hilfe", { team = 0, an = false } }, { "tdm_schluss", { gold = false } }, { "tdm_schluss", { gold = true } },
		{ "tdm_sicht", 7 }, { "tdm_marke", {} }, { "tdm_quatsch", {} }, { "rk_x", {} },
	}
	local heil = true
	for _, x in alles do
		local gut, f = pcall(Bild.effekt, x[1], x[2])
		if not gut then heil = false; print("    " .. x[1], f) end
		bilder(3)
	end
	pruefe("Jedes Ereignis läuft durch, auch verstümmelte", heil and #M.fehler == e0)
	pruefe("Der Steckbrief hängt", Bild.anzeige:FindFirstChild("Steckbrief") ~= nil)
	pruefe("Kurze Erklärung kommt beim ersten Mal", (function()
		M.lauf(22)
		local ser, mar = 0, 0
		for _, t in meld do
			if string.find(t, "3 Abschüsse ohne Tod", 1, true) == 1 then ser += 1 end
			if string.find(t, "Sammle 10 Marken der Gegner", 1, true) then mar += 1 end
		end
		return ser == 1 and mar == 1
	end)())
	Gui.menuOffen = true
	bilder(2)
	pruefe("Bei offenem Menü ist die Anzeige weg", Bild.anzeige.Enabled == false)
	Gui.menuOffen = false
	bilder(2)
	s2.mehr.schluss = true
	Bild.stand(s2, s2)
	pruefe("Schlussphase: Das Licht wird rötlich", game:GetService("Lighting"):FindFirstChild("TdmSchluss") ~= nil)
	Bild.stand(s2, { modus = "tdm", phase = "ende", rest = 10, mehr = s2.mehr })
	pruefe("Nach dem Match ist das Licht wieder normal", game:GetService("Lighting"):FindFirstChild("TdmSchluss") == nil)
	Bild.effekt("tdm_held", { name = "Bolzen", bot = true, team = 1, wert = 120, k = 9, t = 3, vorlagen = 2, zone = 21, marken = 5, schutz = 80, bild = aussehen, titel = { { titel = "Markenjäger", zahl = 7, name = "Ich", team = 0 } } })
	M.lauf(1.6)
	pruefe("Spieler des Matches: Karte erscheint kurz nach dem Ende", Bild.heldGui:FindFirstChild("Held") ~= nil and Bild.anzeige.Enabled == false)
	M.lauf(6)
	pruefe("Und geht, bevor die Rangliste kommt", Bild.heldGui:FindFirstChild("Held") == nil)
	Bild.stand(nil, { modus = "kl", phase = "spiel", rest = 100 })
	bilder(3)
	local light = game:GetService("Lighting"):FindFirstChild("TdmSchluss")
	local rest2 = 0
	for _ in Bild.dinge do rest2 += 1 end
	pruefe("Andere Spielart: nichts bleibt, auch kein rötliches Licht", rest2 == 0 and light == nil and Bild.anzeige.Enabled == false and Bild.taste(Enum.KeyCode.E) == false)
	M.meta.METH.FireServer = alt
end
fehlerZeigen("Team-Zusätze Spieler")
print(if ok then "\nTeam-Zusätze: alles in Ordnung (" .. n .. " Prüfungen)" else "\nTeam-Zusätze: FEHLER")
if not ok then error("Team-Zusätze: rot") end
