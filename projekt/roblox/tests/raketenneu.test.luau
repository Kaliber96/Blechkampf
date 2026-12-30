-- ===== Raketenkrieg: alles Neue, am echten Server mit zwei Menschen und dem Spieler-Teil des Ersten =====
M.studio = true
workspace:SetAttribute("PauseStart", 3)
workspace:SetAttribute("TestModus", "rk")
local Sp, UIS, Licht = game:GetService("Players"), game:GetService("UserInputService"), game:GetService("Lighting")
local V3 = M.Vector3
local X, RD, D, R = holen("shared/RkZusatz"), holen("shared/RaketenDaten"), holen("shared/Daten"), holen("shared/Regeln")
workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
local stand: { [any]: any } = {}
local post: { { an: any, name: string, a: any, b: any } } = {} -- alles, was der Server als Ereignis oder Meldung schickt (an = nil: an alle)
do
	local eins, alle = M.meta.METH.FireClient, M.meta.METH.FireAllClients
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Stand" then stand[sp] = a elseif self.Name == "Effekt" or self.Name == "Meldung" then table.insert(post, { an = sp, name = self.Name, a = a, b = b }) end
		return eins(self, sp, a, b, ...)
	end
	M.meta.METH.FireAllClients = function(self: any, a: any, b: any, ...)
		if self.Name == "Effekt" then table.insert(post, { an = nil, name = self.Name, a = a, b = b }) end
		return alle(self, a, b, ...)
	end
end
local function kam(art: string, frage: ((any) -> any)?, an: any?): any
	for _, p in post do
		if p.a == art and (an == nil or p.an == an) and (not frage or frage(p.b)) then return p.b end
	end
	return nil
end
local function kamen(art: string): number
	local z = 0
	for _, p in post do if p.a == art then z += 1 end end
	return z
end
skript("server/Main", sv)
local Kampf, RKs, Netz, Karten, Regelwerk, RM, Zusatz = geladen["server/Kampf"], geladen["server/Raketen"], geladen["shared/Netz"], geladen["server/Karten"], geladen["server/Rundenregeln"], geladen["server/Rkmehr"], geladen["server/Zusatz"]
M.karte = function() return Karten.ordner end
local Aktion = Netz.holen("Aktion")
local function dazu(name: string, id: number, lokal: boolean?): any
	local sp = M.spieler(name, id, lokal == true)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local ich = dazu("Eins", 3001, true)
skript("client/Main", cl)
local gast = dazu("Zwei", 3002)
local function tun(sp: any, ...: any) Aktion.OnServerEvent:Fire(sp, ...) end
local function ruhe()
	for _, k in Kampf.liste do
		if k.spieler then
			k.stillSek = 0
			if k.lebt then k.hp = math.max(k.hp, 1) end
		end
		if k.bot then k.stunBis = 1e9 end
		if k.bot and k.rk then k.rk.kaufAb = 1e9 end
		if k.bot then k.komAb = 1e9 end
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
		lauf(0.05, jeBild)
	end
	return true
end
local Mehr: any = nil
local function abschnitt(name: string, f: () -> ())
	local gut, warum = xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not gut then pruefe("Abschnitt „" .. name .. "“ läuft durch", false, string.sub(tostring(warum), 1, 900)) end
	if Mehr and Mehr.fehler > 0 then
		for i = #M.warnungen, 1, -1 do
			local w = tostring(M.warnungen[i])
			if string.find(w, "Mehr", 1, true) then print("    zuletzt: " .. string.sub(w, 1, 500)) break end
		end
	end
	fehlerZeigen(name)
end
local function nah(a: number, b: number, um: number?): boolean return math.abs(a - b) <= (um or 0.01) end
local Bild, Gui, Hud, Glas, Ton, Leistung, Lenk, Menue = geladen["client/Rkmehrbild"], geladen["client/Gui"], geladen["client/Hud"], geladen["client/Glas"], geladen["client/Ton"], geladen["client/Leistung"], geladen["client/Lenkbild"], geladen["client/Basismenue"]
Mehr = geladen["client/Mehr"]
local gemeldet: { { t: string, bereit: boolean } } = {}
do
	local alt = Gui.meldung
	Gui.meldung = function(t: any, ...)
		local k = Kampf.von(ich)
		table.insert(gemeldet, { t = tostring(t), bereit = k ~= nil and (k.komAb or 0) <= M.jetzt() + 1.1 })
		return alt(t, ...)
	end
end

-- Licht der Karte, bevor irgendein Wetter kommt
local function licht(): { [string]: any }
	local a = Licht:FindFirstChildOfClass("Atmosphere")
	return { dicht = a and a.Density, dunst = a and a.Haze, farbe = a and a.Color, fern = a and tostring(a.Decay), blende = a and a.Glare, filter = Licht:FindFirstChild("RkWetter") ~= nil, g = workspace.Gravity, sicht = Kampf.sichtWeit }
end
local function gleichesLicht(a: any, b: any): boolean
	return (a.dicht == b.dicht or nah(a.dicht, b.dicht, 1e-4)) and (a.dunst == b.dunst or nah(a.dunst, b.dunst, 1e-3)) and tostring(a.farbe) == tostring(b.farbe) and a.fern == b.fern and (a.blende == b.blende or nah(a.blende, b.blende, 1e-3)) and not a.filter and not b.filter and a.g == b.g and a.sicht == b.sicht
end

-- ---------- 0. Zahlen ----------
abschnitt("Zahlen", function()
	pruefe("Drei neue Raketen hinten angehängt, die alten behalten ihre Nummern", X.NEU ~= nil and X.NEU.bohrer == 11 and X.NEU.nebel == 12 and X.NEU.doppel == 13 and #RD.RAKETEN == 17 and RD.RAKETEN[10].id ~= "bohrer")
	pruefe("Jeder Warnkreis lässt sich gehend verlassen", X.WETTER.strom.r <= X.fluchtWeit(X.WETTER.strom.warn) and X.WETTER.regen.r <= X.fluchtWeit(X.WETTER.regen.warn), string.format("EMP %.1f von höchstens %.1f, Schrott %.1f von höchstens %.1f", X.WETTER.strom.r, X.fluchtWeit(X.WETTER.strom.warn), X.WETTER.regen.r, X.fluchtWeit(X.WETTER.regen.warn)))
	local z6, z2 = X.wetterZeiten(360), X.wetterZeiten(120)
	pruefe("Sechs Minuten: drei Wetter, zwei Minuten: zwei – und keines überschneidet das nächste", #z6 == 3 and #z2 == 2 and z6[2] - z6[1] > 40 and z6[3] - z6[2] > 40 and z6[3] + 30 < 360, table.concat(z6, ", "))
	local fehlt = {}
	for name, e in Ton.NEU do
		if string.sub(name, 1, 3) == "rk_" and not (e.ersatz or #e.id > 0) then table.insert(fehlt, name) end
	end
	for _, name in { "rk_sturm", "rk_schlag", "rk_knistern", "rk_kistelandung", "rk_servo", "rk_summen" } do
		if not Ton.NEU[name] or not Ton.NEU[name].ersatz then table.insert(fehlt, name) end
	end
	pruefe("Jeder neue Ton hat einen Ersatz, falls Roblox ihn nicht lädt", #fehlt == 0, table.concat(fehlt, ", "))
	for _, name in { "rk_duese", "rk_feld", "rk_blick", "rk_sturm", "rk_strom", "rk_regen", "rk_kiste", "rk_ueber", "rk_not" } do
		if not Glas.ZEICHEN[name] or #Glas.ZEICHEN[name] < 10 then table.insert(fehlt, name) end
	end
	pruefe("Neun neue Zeichen, jedes aus mindestens zehn Teilen", #fehlt == 0, table.concat(fehlt, ", "))
end)

pruefe("Raketenkrieg beginnt mit zwei Menschen", bis(function() return stand[ich] and stand[ich].phase == "spiel" and stand[gast] and stand[gast].phase == "spiel" and #Kampf.liste >= 6 end, 60) and stand[ich].modus == "rk")
local k1, k2 = Kampf.von(ich), Kampf.von(gast)
local A, B = RKs.seiten[k1.team + 1], RKs.seiten[2 - k1.team]
local vorher = licht()
local function z(): any return RM.zustand() end
local function helfer(team: number): any
	for _, k in Kampf.liste do if k.bot and k.team == team then return k end end
	return nil
end
local function hin(k: any, p: any)
	if k.lebt then Kampf.versetzen(k, V3.new(p.X, 3.2, p.Z)) end
end
local function kernFrei(s: any) -- gleiches Leben für alle, kein Schild
	s.hp, s.sh, s.extra, s.emp = s.mhp, 0, 0, 0
end
local function wetterAus() if z() then z().plan = {} end end
wetterAus()
z().kisteAb = 1e9

-- ---------- 1. Stand und Kommando ----------
abschnitt("Kommando", function()
	lauf(1.2)
	local m = stand[ich].mehr
	pruefe("Der Stand bringt das Zubehör mit: Kommando, Basis-Stufe, Netz", m ~= nil and m.art == "rk" and m.kom ~= nil and m.kom.nr == 1 and m.stufe ~= nil and m.stufe.n == 1 and m.netz ~= nil and not m.netz.an)
	pruefe("Am Anfang lädt das Kommando noch", m.kom.laden > 10 and m.kom.laden <= X.KOM.erst, m.kom.laden)
	local w = k1.wurzel.Position
	tun(ich, "mehr", "kom", 0)
	pruefe("Vor Ablauf der Ladezeit passiert nichts, der Spieler hört warum", kam("rk_nicht", function(e) return e.grund == "warte" end, ich) ~= nil and kam("rk_kom") == nil)
	-- Unsinn vom Rechner des Spielers
	k1.komAb = 0
	for _, x in { {}, "x", 0 / 0, 1 / 0, 1e9, true } :: { any } do tun(ich, "mehr", "kom", x) k1.komAb = 0 end
	tun(ich, "mehr", "komWahl", 7) tun(ich, "mehr", "komWahl", 1.5) tun(ich, "mehr", "komWahl", "2") tun(ich, "mehr", nil, nil)
	pruefe("Unsinnige Eingaben ändern nichts und werfen keinen Fehler", k1.kommando == 1 and Zusatz.fehler == 0, Zusatz.fehler)
	table.clear(post)
	hin(k1, A.pos + (V3.new(0, 0, 0) - A.pos).Unit * 60)
	lauf(0.3)
	tun(ich, "mehr", "komWahl", 2)
	pruefe("Weit weg von der Basis lässt sich das Kommando nicht wechseln", k1.kommando == 1)
	-- Sprungdüse
	k1.komAb = 0
	local von = k1.wurzel.Position
	local win, ziel
	for i = 0, 15 do
		local d = V3.new(math.sin(i * math.pi / 8), 0, math.cos(i * math.pi / 8))
		local p = RM.duesenZiel(von, d)
		if p and (p - von).Magnitude > 20 then win, ziel = i * math.pi / 8, p break end
	end
	tun(ich, "mehr", "kom", win)
	local s = kam("rk_schub", nil, ich)
	pruefe("Sprungdüse: Nur der eigene Rechner bekommt den Schub, alle sehen die Flammen", s ~= nil and s.hoch > 20 and s.v.Y == 0 and kam("rk_schub", nil, gast) == nil and kam("rk_kom", function(e) return e.art == "duese" end) ~= nil)
	pruefe("… der Schub trägt genau bis zum freien Landeplatz", s ~= nil and ziel ~= nil and nah(s.v.Magnitude * s.sek, V3.new(ziel.X - von.X, 0, ziel.Z - von.Z).Magnitude, 0.6), s and s.v.Magnitude * s.sek)
	pruefe("… danach lädt sie 45 Sekunden", nah(k1.komAb - M.jetzt(), X.KOM.laden, 0.5))
	pruefe("… und der eigene Roboter fliegt wirklich los", k1.wurzel.AssemblyLinearVelocity.Y > 5 or k1.wurzel.Position.Y > 4, tostring(k1.wurzel.AssemblyLinearVelocity))
	lauf(0.4)
	local fl = workspace:FindFirstChild("RkZusatzbild") and workspace.RkZusatzbild:FindFirstChild("Duesenflammen")
	pruefe("… mit zwei Flammen am Rücken", fl ~= nil and fl:FindFirstChild("Duesenflamme") ~= nil)
	lauf(2)
	pruefe("… die nach der Landung weg sind", workspace.RkZusatzbild:FindFirstChild("Duesenflammen") == nil)
	do
		local halb, drin, geprueft = RD.KERNBREITE / 16 / 2 + 0.5, 0, 0
		for _, s2 in { A, B } do
			for j = 0, 7 do
				local start = s2.pos + V3.new(math.sin(j * math.pi / 4), 0, math.cos(j * math.pi / 4)) * 26 + V3.new(0, 3, 0)
				for i = 0, 63 do
					local p2 = RM.duesenZiel(start, V3.new(math.sin(i * math.pi / 32), 0, math.cos(i * math.pi / 32)))
					if p2 then
						geprueft += 1
						for _, s3 in { A, B } do if math.max(math.abs(p2.X - s3.pos.X), math.abs(p2.Z - s3.pos.Z)) < halb then drin += 1 end end
					end
				end
			end
		end
		pruefe("Sprungdüse landet nie im Kern (1 024 Richtungen rund um beide Kerne)", drin == 0 and geprueft > 300, drin .. " von " .. geprueft)
	end
	do -- Die Bahn führt durch keine Mauer (Körpermitte, unabhängig nachgerechnet)
		local durch, spruenge = 0, 0
		for i = 1, 500 do
			local start = Karten.endpunkt(V3.new(math.random(-90, 90), 0, math.random(-45, 45)))
			if not start or not Karten.frei(start.X, start.Z, 2) then continue end
			start = V3.new(start.X, 3, start.Z)
			local w = math.random() * 6.283
			local p2 = RM.duesenZiel(start, V3.new(math.sin(w), 0, math.cos(w)))
			if not p2 then continue end
			spruenge += 1
			local vorher = false -- erst zwei Proben hintereinander sind eine Mauer im Weg; eine allein streift nur eine Kante (unter 0,7 Studs)
			for j = 1, 39 do
				local u = j / 40
				local q = V3.new(start.X + (p2.X - start.X) * u, 3 + 4 * X.KOM[1].hoch * u * (1 - u), start.Z + (p2.Z - start.Z) * u)
				local jetzt = Karten.imMauerwerk(q)
				if jetzt and vorher then durch += 1 break end
				vorher = jetzt
			end
		end
		local geduckt = 0
		for i = 0, 63 do
			local w = V3.new(math.sin(i * math.pi / 32), 0, math.cos(i * math.pi / 32))
			local mitte = Karten.endpunkt(B.pos + (V3.new(0, 0, 0) - B.pos).Unit * 45)
			if RM.duesenZiel(V3.new(mitte.X, 1.2, mitte.Z), w) then geduckt += 1 end
		end
		pruefe("Sprungdüse: geht auch aus dem Ducken und Rutschen", geduckt > 20, geduckt .. " von 64 Richtungen")
		pruefe("Sprungdüse: Bei 500 Versuchen führt keine Bahn durch eine Mauer", durch == 0 and spruenge > 200, durch .. " von " .. spruenge)
	end
	do -- Die Düse schaltet den Schummel-Schutz nicht ab: Wer sich beim Sprung weit versetzt, wird zurückgestellt
		local S2 = Kampf.SCHUTZ
		local function zuendeln(): (any, any)
			hin(k2, B.pos + (V3.new(0, 0, 0) - B.pos).Unit * 45)
			lauf(1.5)
			k2.kommando, k2.komAb, k2.schutzBis = 1, 0, 0
			local von2 = k2.wurzel.Position
			for i = 0, 15 do
				local d = V3.new(math.sin(i * math.pi / 8), 0, math.cos(i * math.pi / 8))
				local p2 = RM.duesenZiel(von2, d)
				if p2 and (p2 - von2).Magnitude > 20 and RM.kommando(k2, i * math.pi / 8) == "" then return von2, p2 end
			end
			return von2, nil
		end
		local von2, ziel2 = zuendeln()
		local vor = S2.zaehler.zurueck
		for i = 1, 20 do
			local u = i / 20
			if k2.wurzel then k2.wurzel.CFrame = M.CFrame.new(V3.new(von2.X + (ziel2.X - von2.X) * u, von2.Y + 32 * u * (1 - u), von2.Z + (ziel2.Z - von2.Z) * u)) end
			lauf(0.04)
		end
		lauf(1.5)
		pruefe("Ehrlicher Düsensprung: bleibt stehen, wo er landet, kein Alarm", ziel2 ~= nil and S2.zaehler.zurueck == vor and (k2.wurzel.Position - ziel2).Magnitude < 4, S2.zaehler.zurueck - vor)
		local von3, ziel3 = zuendeln()
		local weitWeg = A.pos + (V3.new(0, 0, 0) - A.pos).Unit * 24
		k2.wurzel.CFrame = M.CFrame.new(V3.new(weitWeg.X, von3.Y, weitWeg.Z))
		lauf(1)
		local weit = (k2.wurzel.Position - von3).Magnitude
		pruefe("Schummler: Mit der Düse quer über das Feld geht nicht", ziel3 ~= nil and weit < 41, string.format("%.0f Studs weit (versucht: %.0f)", weit, (weitWeg - von3).Magnitude))
		lauf(1.5)
	end
	do -- Flut von Unsinn
		local zahl = 0
		local altF = M.meta.METH.FireClient
		M.meta.METH.FireClient = function(self: any, sp: any, ...) if self.Name == "Stand" and sp == gast then zahl += 1 end return altF(self, sp, ...) end
		local ende = M.jetzt() + 2
		while M.jetzt() < ende do
			for _ = 1, 20 do tun(gast, "mehr", "quatsch", 1) end
			lauf(0.03)
		end
		M.meta.METH.FireClient = altF
		pruefe("Über tausend unsinnige Eingaben in 2 s: höchstens acht große Nachrichten zurück", zahl >= 2 and zahl <= 8, zahl)
	end
	-- Reparaturfeld
	hin(k1, A.pos + (V3.new(0, 0, 0) - A.pos).Unit * 14)
	lauf(0.3)
	tun(ich, "mehr", "komWahl", 2)
	pruefe("An der eigenen Basis lässt es sich wechseln", k1.kommando == 2)
	k1.komAb = 0
	k1.hp = 20
	k1.schutzBis = 0
	tun(ich, "mehr", "kom")
	lauf(2)
	pruefe("Reparaturfeld heilt den eigenen Roboter: rund 15 Leben je Sekunde", k1.hp > 40 and k1.hp < 62, k1.hp)
	local feld = workspace.RkZusatzbild:FindFirstChild("Reparaturfeld")
	pruefe("… man sieht Kasten, vier Schweißarme und einen Rand mit 10 Studs", feld ~= nil and #(function() local l = {} for _, p in feld:GetChildren() do if p.Name == "Schweissglut" then table.insert(l, p) end end return l end)() == 4 and nah(feld.Flaeche.Size.Y, 20))
	lauf(4)
	-- Aufklärer
	tun(ich, "mehr", "komWahl", 3)
	k1.komAb = 0
	table.clear(post)
	local g = helfer(B.i)
	hin(g, k1.wurzel.Position + (V3.new(0, 0, 0) - A.pos).Unit * 30)
	lauf(0.2)
	tun(ich, "mehr", "kom")
	local e = kam("rk_sehen", nil, ich)
	pruefe("Aufklärer zeigt Gegner im Umkreis nur dem eigenen Team", e ~= nil and table.find(e.wer, g.figur) ~= nil and kam("rk_sehen", nil, if k2.team == k1.team then "niemand" else gast) == nil)
	lauf(0.3)
	local h
	for _, x in workspace.RkZusatzbild:GetChildren() do if x.Name == "Gesehen" and x.Adornee == g.figur then h = x end end
	pruefe("… die Umrandung leuchtet durch Wände", h ~= nil and h.DepthMode == M.Enum.HighlightDepthMode.AlwaysOnTop)
	lauf(7)
	pruefe("… und ist nach sechs Sekunden weg", workspace.RkZusatzbild:FindFirstChild("Gesehen") == nil and workspace.RkZusatzbild:FindFirstChild("Aufklaerer") == nil)
end)

-- ---------- 2. Knopf ----------
abschnitt("Knopf", function()
	k1.komAb = 0
	lauf(1.3)
	local b = Hud.teile.kommando
	pruefe("Der Kommando-Knopf ist im Match zu sehen", b ~= nil and b.Visible)
	table.clear(post)
	k1.kommando = 3
	UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.Keyboard, KeyCode = M.Enum.KeyCode.F }, false)
	lauf(0.2)
	pruefe("Taste F löst es aus", kam("rk_kom", function(e) return e.art == "blick" end) ~= nil)
	table.clear(post)
	k1.komAb = 0
	lauf(1.3)
	UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.Gamepad1, KeyCode = M.Enum.KeyCode.DPadRight }, false)
	lauf(0.2)
	pruefe("Steuerkreuz rechts löst es aus", kam("rk_kom") ~= nil)
	table.clear(post)
	k1.komAb = 0
	lauf(1.3)
	Gui.menu(true)
	lauf(0.2)
	UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.Keyboard, KeyCode = M.Enum.KeyCode.F }, false)
	lauf(0.2)
	pruefe("Bei offenem Menü ist der Knopf weg und die Taste still", not b.Visible and kam("rk_kom") == nil)
	Gui.menu(false)
	lauf(0.3)
	pruefe("Menü zu: Der Knopf ist wieder da", b.Visible)
	do -- Der Hinweis zum Knopf kommt erst, wenn er geladen ist, und sagt, was er tut
		local e: any = nil
		k1.kommando, k1.komAb = 1, M.jetzt() + 5
		for i = 1, 20 do
			geladen["client/Ansage"].karte.Visible = false
			lauf(0.4)
		end
		for _, x in gemeldet do if string.find(x.t, "Sprungdüse bereit", 1, true) then e = e or x end end
		pruefe("Der erste Hinweis zum Kommando: erst geladen, mit Wirkung", e ~= nil and e.bereit and string.find(e.t, "weit nach vorn", 1, true) ~= nil, e and e.t)
	end
	do -- Tafeln: „in“ oder „noch“, nicht nur die Farbe; am Handy nicht auf dem Basis-Menü
		local v0, t0 = workspace.CurrentCamera.ViewportSize, Gui.touch
		workspace.CurrentCamera.ViewportSize = M.Vector2.new(568, 320)
		Gui.touch = true
		Gui.anordnen()
		local s2 = table.clone(stand[ich])
		s2.mehr = table.clone(s2.mehr)
		s2.mehr.wetter, s2.mehr.kiste, s2.mehr.ueber = { art = "sturm", in_ = 20 }, { zustand = "da", rest = 40 }, nil
		local reihe: any, da, weg, worte = nil, false, false, ""
		for i = 1, 40 do
			geladen["client/Ansage"].slot.Visible, geladen["client/Ansage"].karte.Visible = false, false
			Bild.stand(nil, s2)
			lauf(0.03)
			reihe = Gui.schrottText.Parent:FindFirstChild("Lage")
			if reihe and reihe.Visible then
				da = true
				worte = reihe.Tafel1:FindFirstChildOfClass("Frame") and "" or ""
				for _, x in reihe:GetDescendants() do if x:IsA("TextLabel") and x:GetAttribute("Fest") then worte ..= x.Text .. "|" end end
				break
			end
		end
		pruefe("Tafeln: Was kommt, heißt „in … s“, was läuft, „noch … s“", da and string.find(worte, "in %d+ s|") ~= nil and string.find(worte, "noch %d+ s|") ~= nil, worte)
		Menue.zeigen(true, 1)
		Bild.stand(nil, s2)
		lauf(0.1)
		weg = Menue.offen and reihe ~= nil and not reihe.Visible
		Menue.zeigen(false)
		pruefe("Handy: Bei offenem Basis-Menü liegt keine Tafel auf dem Schließen-Knopf", weg)
		workspace.CurrentCamera.ViewportSize = v0
		Gui.touch = t0
		Gui.anordnen()
	end
	-- liegt er auf irgendeinem anderen Knopf?
	local function rahmen(o: any): (number, number, number, number)
		local v = workspace.CurrentCamera.ViewportSize
		local s, a = o.Size, o.AnchorPoint or M.Vector2.new(0, 0)
		local w, h = s.X.Scale * v.X + s.X.Offset, s.Y.Scale * v.Y + s.Y.Offset
		return o.Position.X.Scale * v.X + o.Position.X.Offset - a.X * w, o.Position.Y.Scale * v.Y + o.Position.Y.Offset - a.Y * h, w, h
	end
	local war = { Gui.touch, Hud.klein }
	for _, g in { { "Handy", 812, 375, true }, { "Tablet", 1180, 820, true }, { "PC", 1280, 720, false } } :: { any } do
		workspace.CurrentCamera.ViewportSize = M.Vector2.new(g[2], g[3])
		Gui.touch = g[4]
		Gui.anordnen()
		b.Visible = false
		lauf(0.2)
		local x, y, w, h = rahmen(b)
		local drauf = {}
		for name, o in Hud.teile do
			if typeof(o) == "Instance" and o ~= b and o.Visible and o:IsA("GuiButton") and o.Parent == b.Parent then
				local x2, y2, w2, h2 = rahmen(o)
				if x < x2 + w2 and x2 < x + w and y < y2 + h2 and y2 < y + h then table.insert(drauf, name) end
			end
		end
		pruefe(g[1] .. ": Der Knopf liegt auf dem Bildschirm und auf keinem anderen", #drauf == 0 and x >= 0 and y >= 0 and x + w <= g[2] and y + h <= g[3] and w >= (if g[4] then 48 else 40), string.format("%d, %d, %d px%s", x, y, w, if #drauf > 0 then " auf " .. table.concat(drauf, ", ") else ""))
	end
	Gui.touch = war[1]
	workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
	Gui.anordnen()
	lauf(0.2)
end)

-- ---------- 3. Neue Raketen, Störsender, Fangnetz ----------
local WZ = RKs.werkzeug
local function schuss(von: any, nach: any, id: string): { any }
	local vor = #RKs.raketen
	WZ.starten(helfer(von.i), von, nach, X.NEU[id] or (function() for i, q in RD.RAKETEN do if q.id == id then return i end end return 1 end)())
	local l = {}
	for i = vor + 1, #RKs.raketen do
		local r = RKs.raketen[i]
		r.neben, r.p1 = V3.new(0, 0, 0), V3.new(nach.pos.X, 0, nach.pos.Z)
		table.insert(l, r)
	end
	return l
end
local function unten(l: { any }, extra: number?)
	bis(function()
		for _, r in l do if table.find(RKs.raketen, r) then return false end end
		return true
	end, 30, extra and function() end or nil)
end
abschnitt("Raketen", function()
	hin(k1, A.pos + (V3.new(0, 0, 0) - A.pos).Unit * 20)
	kernFrei(A) kernFrei(B)
	B.extra, B.extraBis = 500, M.jetzt() + 60 -- wie der Schild aus der Versorgungskiste
	unten(schuss(A, B, "bohrer"))
	pruefe("Bohrer: geht durch den Schild, der Kern verliert 500", nah(B.mhp - B.hp, 500, 1) and B.extra == 500, "Kern −" .. B.mhp - B.hp .. ", Schild " .. B.extra)
	kernFrei(B)
	unten(schuss(A, B, "doppel"))
	pruefe("Zwilling: zweimal 420 auf dieselbe Stelle", nah(B.mhp - B.hp, 840, 2), B.mhp - B.hp)
	-- Nebel: Türme sehen nichts, die Abwehr trifft halb so oft
	kernFrei(B)
	table.clear(post)
	WZ.hinstellen(B, #B.slots, 1, helfer(B.i))
	local turm
	for _, q in B.alle do if q.b and q.b.art == 1 then turm = q.b end end
	pruefe("Ohne Rauch hat der Turm seine volle Reichweite", turm ~= nil and RM.rkSicht(B, turm) == nil and RM.rkTreff(B, turm) == 1)
	unten(schuss(A, B, "nebel"))
	pruefe("Nebelwerfer: kein Schaden, Türme in der Basis blind, Abwehr halb so gut", B.hp == B.mhp and turm ~= nil and RM.rkSicht(B, turm) == 0 and nah(RM.rkTreff(B, turm), 0.5))
	local e = kam("rk_nebel")
	pruefe("… der Rauch ist so groß, wie er wirkt, und für alle gleich", e ~= nil and nah(e.r, RD.RAKETEN[12].r / 16) and nah(e.sek, 12, 0.1))
	lauf(12.5)
	pruefe("… nach zwölf Sekunden ist er vorbei", turm ~= nil and RM.rkSicht(B, turm) == nil)
	-- Fangnetz
	local gk = helfer(B.i)
	gk.schrott = 5000
	pruefe("Fangnetz kaufen: 200 Schrott, zweites gibt es nicht", RKs.kaufen(gk, X.KAUF.netz) == "" and gk.schrott == 4800 and RKs.warum(gk, X.KAUF.netz) == "voll", gk.schrott)
	pruefe("… es hängt sichtbar über dem Kern", B.modell:GetAttribute("Netz") == true)
	unten(schuss(A, B, "titan"))
	local nachTitan = B.mhp - B.hp
	pruefe("… Titan reißt durch, das Netz bleibt", nachTitan > 1000 and B.modell:GetAttribute("Netz") == true, nachTitan)
	kernFrei(B)
	unten(schuss(A, B, "bohrer"))
	pruefe("… der Bohrer auch", nah(B.mhp - B.hp, 500, 1) and B.modell:GetAttribute("Netz") == true)
	kernFrei(B)
	unten(schuss(A, B, "doppel"))
	pruefe("… der Zwilling verliert nur den ersten Sprengkopf", nah(B.mhp - B.hp, 420, 1) and B.modell:GetAttribute("Netz") == false and kam("rk_netz") ~= nil, B.mhp - B.hp)
	pruefe("… danach 60 Sekunden Pause", RKs.warum(gk, X.KAUF.netz) == "warte")
	-- Störsender
	gk.schrott = 5000
	pruefe("Störsender kaufen: 400 Schrott, steht an seinem Platz", RKs.kaufen(gk, X.KAUF.stoer) == "" and gk.schrott == 4600 and B.sonder.b ~= nil and RKs.warum(gk, X.KAUF.stoer) == "voll", gk.schrott)
	local frei = true
	for _, s in RKs.seiten do
		for _, q in s.alle do
			if s.sonder and q ~= s.sonder and math.max(math.abs(q.pos.X - s.sonder.pos.X), math.abs(q.pos.Z - s.sonder.pos.Z)) < 4 then frei = false end
		end
		for _, p in s.sp do if s.sonder and (V3.new(p.X, 0, p.Z) - V3.new(s.sonder.pos.X, 0, s.sonder.pos.Z)).Magnitude < 4 then frei = false end end
	end
	pruefe("… der Platz ist frei: kein Bauplatz, kein Startpunkt darunter", frei and B.sonder ~= nil and nah(A.sonder.pos.X, -B.sonder.pos.X) and nah(A.sonder.pos.Z, B.sonder.pos.Z), tostring(B.sonder and B.sonder.pos))
	local r = schuss(A, B, "bohrer")[1]
	pruefe("… Raketen auf diese Basis brauchen 2 Sekunden länger, zurück nicht", nah(r.T, RD.RAKETEN[11].T + 2) and nah(schuss(B, A, "bohrer")[1].T, RD.RAKETEN[11].T), r.T)
	RKs.bauSchaden(B.sonder.b, 1e6, k1, false)
	pruefe("… zerstört stört er nicht mehr", B.sonder.b == nil and RM.rkFlug(B) == nil)
	bis(function() return #RKs.raketen == 0 end, 20)
	kernFrei(A) kernFrei(B)
	-- Bots: erst der Nebel, dann der Hammer
	local bot = helfer(A.i)
	for i, art in { 1, 2, 4, 1, 2, 3 } do WZ.hinstellen(A, i, art, bot) end
	if WZ.zahl(B, 2) == 0 then WZ.hinstellen(B, 2, 2, helfer(B.i)) end
	local function fliegt(nr: number): boolean
		for _, q in RKs.raketen do if q.eigner == bot and q.art == nr then return true end end
		return false
	end
	local function denken()
		bot.rk.kaufAb = 0
		RKs.botKauf(bot)
	end
	for _ = 1, 40 do -- zwischendurch darf er auch etwas anderes kaufen
		if fliegt(X.NEU.nebel) then break end
		bot.hp, bot.schrott = bot.maxHp, RD.RAKETEN[2].p + RD.RAKETEN[X.NEU.nebel].p + 10
		bot.rk.wunsch, bot.rk.wunschSeit, bot.rk.mitNebel = 2, M.jetzt(), true
		denken()
	end
	local erst = fliegt(X.NEU.nebel) and not fliegt(2)
	denken()
	local wartet = not fliegt(2)
	lauf(3.2)
	denken()
	pruefe("Bots schießen erst Nebel über die Abwehr und drei Sekunden später den Hammer", RKs.t >= 40 and erst and wartet and fliegt(2), tostring(erst) .. " / " .. tostring(wartet) .. " / " .. tostring(fliegt(2)) .. " / Schrott " .. tostring(bot.schrott))
	bot.rk.danach, bot.rk.wunsch, bot.rk.mitNebel = nil, nil, nil
	bis(function() return #RKs.raketen == 0 end, 25)
	for _, s in { A, B } do
		for _, q in s.slots do if q.b then RKs.bauSchaden(q.b, 1e6, nil, false) end end
	end
	kernFrei(A) kernFrei(B)
end)

-- ---------- 4. Preise und Basis-Stufen ----------
abschnitt("Preise", function()
	local gk = helfer(A.i)
	local p = RKs.preis(gk, 11)
	RKs.funk.o = A.i
	pruefe("Funkturm: Raketen 10 % billiger, nur für den Besitzer", RKs.preis(gk, 11) == math.floor(p * 0.9) and RKs.preis(helfer(B.i), 11) == p, RKs.preis(gk, 11))
	table.clear(post)
	z().funkAb = 0
	hin(helfer(B.i), V3.new(0, 0, 0) + (B.pos.Unit * 30))
	lauf(0.4)
	pruefe("… er zeigt alle 20 Sekunden Gegner in seiner Nähe", kam("rk_sehen", function(e) return e.art == "funk" and #e.wer > 0 end) ~= nil)
	RKs.funk.o = -1
	gk.rkHalb = true
	pruefe("Kisten-Gutschein: halber Preis, höchstens 500 gespart", RKs.preis(gk, 11) == 350 and RKs.preis(gk, 4) >= RD.RAKETEN[4].p - 500, RKs.preis(gk, 11))
	gk.schrott = 9000
	pruefe("… gilt für genau eine Rakete", RKs.kaufen(gk, 4 + 11) == "" and gk.schrott == 9000 - 350 and RKs.preis(gk, 11) == 700, gk.schrott)
	local aus = z().seiten[A.i + 1].aus
	pruefe("Ausgaben zählen für die Stufe der Basis", aus >= 350, aus)
	local vor = RKs.einkommen(gk)
	RM.rkGekauft(gk, 5, 2500 - aus)
	pruefe("2 500 ausgegeben: Stufe 2, +1 Schrott je Sekunde für jeden", z().seiten[A.i + 1].stufe == 2 and nah(RKs.einkommen(gk) - vor, 1) and A.modell:GetAttribute("Ausbau") == 2 and kam("rk_stufe") ~= nil)
	RM.rkGekauft(gk, 5, 3500)
	pruefe("6 000: Stufe 3, mehr gibt es nicht", z().seiten[A.i + 1].stufe == 3 and nah(RKs.einkommen(gk) - vor, 2))
	RM.rkGekauft(gk, 5, 99999)
	pruefe("… auch nicht mit viel mehr Schrott", z().seiten[A.i + 1].stufe == 3)
	bis(function() return #RKs.raketen == 0 end, 20)
	kernFrei(A) kernFrei(B)
end)

-- ---------- 5. Wetter ----------
local function wetter(art: string)
	z().plan = { { ab = RKs.t + 10.2, art = art } }
	z().angesagt = false
	table.clear(post)
end
abschnitt("Wetter", function()
	vorher = licht() -- erst hier: Seit dem 29.12. hat das Raketenfeld ein eigenes Kartenlicht, das kurz nach dem Start aufs Licht des Servers folgt
	hin(k1, A.pos + (V3.new(0, 0, 0) - A.pos).Unit * 20)
	-- Sandsturm
	wetter("sturm")
	lauf(1)
	local e = kam("rk_wetter")
	pruefe("Zehn Sekunden vorher kommt die Ansage mit Erklärung", e ~= nil and e.in_ ~= nil and e.in_ > 8 and Kampf.sichtWeit == 160)
	lauf(1)
	pruefe("… und oben steht, wie lange noch", stand[ich].mehr.wetter ~= nil and stand[ich].mehr.wetter.in_ > 5 and #Bild.zeigt >= 1 and Bild.zeigt[1].art == "rk_sturm")
	lauf(9)
	pruefe("Sandsturm: Bots sehen 90 statt 160 Studs weit, Türme 60 %, Abwehr 70 %", Kampf.sichtWeit == 90 and nah(RM.rkSicht(B, { pos = B.pos }), 0.6) and nah(RM.rkTreff(B, { pos = B.pos }), 0.7), Kampf.sichtWeit)
	lauf(4)
	local at = Licht:FindFirstChildOfClass("Atmosphere")
	pruefe("… der Spieler sieht ihn: Dunst, Farbfilter, Wolke", Licht:FindFirstChild("RkWetter") ~= nil and (not at or at.Haze > vorher.dunst + 1) and workspace.RkZusatzbild:FindFirstChild("Wetterwolke") ~= nil, at and at.Haze)
	-- Das Kartenlicht schreibt mitten im Sturm einen neuen Grundwert
	if at then at.Haze = vorher.dunst end
	lauf(0.3)
	pruefe("… auch wenn das Kartenlicht dazwischen schreibt", not at or at.Haze > vorher.dunst + 1)
	lauf(29) -- der Übergang zurück dauert zweieinhalb Sekunden
	pruefe("Nach 30 Sekunden ist alles wieder wie vorher", gleichesLicht(licht(), vorher), Kampf.sichtWeit)
	lauf(3)
	pruefe("… die Wolke ist weg", workspace.RkZusatzbild:FindFirstChild("Wetterwolke") == nil)
	-- EMP-Gewitter
	wetter("strom")
	local gk = helfer(B.i)
	WZ.hinstellen(B, #B.slots, 1, gk)
	lauf(10.4)
	local ks = {}
	for _, p in post do if p.a == "rk_kreis" then table.insert(ks, p.b) end end
	pruefe("EMP-Gewitter: zwei Kreise zugleich, spiegelgleich für beide Teams", #ks == 2 and nah(ks[1].pos.X, -ks[2].pos.X) and nah(ks[1].pos.Z, ks[2].pos.Z) and ks[1].sek == 2 and ks[1].r == 10, #ks)
	local w = workspace.RkZusatzbild:FindFirstChild("Warnkreis")
	pruefe("… der Kreis am Boden ist genau so groß wie die Regel", w ~= nil and w:GetAttribute("Art") == "strom" and nah(w.Flaeche.Size.Y, 20) and w:FindFirstChild("Streifen") ~= nil and w:FindFirstChild("Rand") ~= nil and w:FindFirstChild("Fuellung") ~= nil)
	-- ein eigener Kreis genau auf mich und auf den Turm
	local turm
	for _, q in B.alle do if q.b and q.b.art == 1 then turm = q.b end end
	z().jetzt.takt = 1e9
	table.clear(z().kreise)
	k1.schutzBis = 0
	k1.hp = k1.maxHp
	local alle = {}
	bis(function() return false end, 0.1)
	z().jetzt.takt = 0
	local echt = math.random
	-- der nächste Schlag: Kreis von Hand auf den Spieler schieben
	lauf(0.2)
	local q = z().kreise[1]
	q.pos = V3.new(k1.wurzel.Position.X, 0, k1.wurzel.Position.Z)
	local q2 = z().kreise[2]
	q2.pos = V3.new(turm.pos.X, 0, turm.pos.Z)
	z().jetzt.takt = 1e9 -- fast jeder zweite Schlag sucht sich ein Bauwerk: Hier soll kein weiterer den Turm noch einmal treffen
	local hp, lm = k1.hp, k1.langsamBis or 0
	bis(function() return kamen("rk_strom") >= 2 and #z().kreise == 0 end, 3)
	pruefe("… der Schlag lähmt, tut aber nicht weh", k1.hp == hp and (k1.langsamBis or 0) > M.jetzt() + 1, k1.hp)
	pruefe("… wer getroffen ist, geht mit 60 % Tempo", k1.tempoF == 0.6 and k1.figur:GetAttribute("Tempo") == 0.6, k1.tempoF)
	pruefe("… der getroffene Turm schweigt sechs Sekunden", turm.still ~= nil and nah(turm.still - M.jetzt(), 6, 0.4) and turm.modell:GetAttribute("Still") == true)
	lauf(6.5)
	pruefe("… nach zwei Sekunden geht jeder wieder normal", (k1.tempoF or 1) == 1 and k1.figur:GetAttribute("Tempo") == 1, k1.tempoF)
	-- wer gelähmt zerstört wird, ist im nächsten Leben nicht mehr langsam
	local wo = k1.wurzel.Position
	k1.langsamBis = M.jetzt() + 9
	Kampf.tempo(k1)
	Kampf.tot(k1, nil, false)
	lauf(0.2)
	Kampf.aufstellen(k1, wo)
	lauf(0.2)
	pruefe("… auch im nächsten Leben", k1.lebt and (k1.tempoF or 1) == 1 and (k1.figur:GetAttribute("Tempo") or 1) == 1, k1.tempoF)
	pruefe("… und arbeitet danach wieder", not (turm.still and turm.still > M.jetzt()) and turm.modell:GetAttribute("Still") ~= true)
	z().jetzt.bis = RKs.t
	lauf(4)
	pruefe("… Licht und Luft sind wieder normal", gleichesLicht(licht(), vorher))
	-- Schrottregen
	wetter("regen")
	local haufen = #RKs.haufen
	lauf(10.5)
	local r = z().kreise[1]
	pruefe("Schrottregen: rote Kreise, ein Klumpen stürzt sichtbar herab", r ~= nil and r.art == "regen" and workspace.RkZusatzbild:FindFirstChild("Schrottklumpen") ~= nil)
	r.pos = V3.new(k1.wurzel.Position.X, 0, k1.wurzel.Position.Z)
	k1.hp, k1.schutzBis = 3, 0
	bis(function() return kamen("rk_fall") >= 2 end, 3)
	pruefe("… er tut ein wenig weh, tötet aber nie", k1.lebt and k1.hp >= 1 and k1.hp <= 3, k1.hp)
	lauf(20)
	local dazuH = kamen("rk_fall")
	pruefe("… zehn Haufen Schrott fallen, für beide Seiten gleich viele", dazuH >= 6 and dazuH <= 10 and dazuH % 2 == 0, dazuH)
	lauf(8)
	k1.hp = k1.maxHp
	pruefe("… danach ist nichts mehr da", z().jetzt == nil and gleichesLicht(licht(), vorher) and workspace.RkZusatzbild:FindFirstChild("Warnkreis") == nil)
end)

-- ---------- 6. Versorgungskiste ----------
abschnitt("Kiste", function()
	pruefe("Jeder Kistenplatz ist frei und zu Fuß erreichbar", (function()
		for _, o in X.KISTE.orte do
			if not Karten.frei(o[1], o[2], X.KISTE.b / 2 + 1.5) or not Karten.erreichbar(o[1] + X.KISTE.b / 2 + 2, o[2]) then return false end
		end
		return #X.KISTE.orte >= 2
	end)(), #X.KISTE.orte)
	local RkWege = holen("server/RkWege") -- (das große Feld rechnet seine Wege mit Höhe)
	local worst = 0
	for _, o in X.KISTE.orte do
		local p = V3.new(o[1], 0, o[2])
		local fa, fb = RkWege.entfernung(A.sp[1], p), RkWege.entfernung(B.sp[1], p)
		-- Paarweise gleich: Jeder Platz hat einen gespiegelten, der dem anderen Team genauso nah ist
		local best = 1
		for _, u in X.KISTE.orte do best = math.min(best, math.abs(RkWege.entfernung(B.sp[1], V3.new(u[1], 0, u[2])) - fa) / fa + math.abs(RkWege.entfernung(A.sp[1], V3.new(u[1], 0, u[2])) - fb) / fb) end
		worst = math.max(worst, best)
	end
	pruefe("… und für beide Teams gibt es gleich weite Plätze (höchstens 8 % Unterschied)", worst <= 0.08, string.format("%.1f %%", worst * 100))
	table.clear(post)
	z().kisteAb = RKs.t
	lauf(0.3)
	pruefe("Die Kiste wird acht Sekunden vorher angesagt", z().kiste ~= nil and z().kiste.zustand == "ansage" and kam("rk_kiste", function(e) return e.zustand == "ansage" end) ~= nil and workspace.RkZusatzbild:FindFirstChild("Kistenziel") ~= nil)
	local q = z().kiste
	q.inhalt = "schrott"
	hin(k1, q.pos)
	lauf(9)
	pruefe("… dann fällt sie sichtbar, mit Bremsraketen", q.zustand == "fall" and workspace.RkZusatzbild:FindFirstChild("Fallkiste") ~= nil)
	bis(function() return q.zustand == "da" end, 6)
	lauf(0.2)
	local p = k1.wurzel.Position
	pruefe("Wer darunter steht, wird zur Seite geschoben, nicht zerquetscht", k1.lebt and math.max(math.abs(p.X - q.pos.X), math.abs(p.Z - q.pos.Z)) > X.KISTE.b / 2, tostring(p))
	pruefe("Sie steht als fester Block, die Wege wissen es", q.modell ~= nil and q.modell.CanCollide and not RM.platzFrei(q.pos.X, q.pos.Z, 1), tostring(q.modell and q.modell.CanCollide))
	-- Beide im Kreis: nichts geht voran
	local am = q.pos + V3.new(X.KISTE.b / 2 + 2, 0, 0)
	local an = q.pos - V3.new(X.KISTE.b / 2 + 2, 0, 0)
	hin(k1, am)
	local g = helfer(B.i)
	hin(g, an)
	q.p, q.c = 0, -1
	lauf(3)
	pruefe("Stehen beide Teams im Kreis, geht nichts voran", q.p == 0 and q.modell:GetAttribute("Streit") == true, q.p)
	hin(g, B.sp[1])
	hin(k1, am)
	local freund = {}
	for _, k in Kampf.liste do if k.team == k1.team then freund[k] = k.schrott end end
	lauf(2)
	pruefe("Allein im Kreis: nach zwei Sekunden halb offen", nah(q.p, 0.5, 0.12), q.p)
	bis(function() return z().kiste == nil end, 4, function() hin(k1, am) end)
	local jeder, wer = true, ""
	for k, c in freund do
		if k.schrott < math.min(9999, c + X.KISTE.schrott) then jeder = false end -- (9999 ist das Höchste, was jemand haben kann)
		wer ..= string.format("%s%s %d→%d ", if k.bot then "Bot" else "Mensch", tostring(table.find(Kampf.liste, k) ~= nil), c, k.schrott)
	end
	pruefe("Nach vier Sekunden offen: 120 Schrott für jeden im Team", jeder and kam("rk_kiste", function(e) return e.zustand == "auf" and e.team == k1.team end) ~= nil, wer)
	lauf(1) -- das Hauptgebiet rechnet der Server über einige Takte verteilt neu
	pruefe("… der Platz ist wieder frei", RM.platzFrei(q.pos.X, q.pos.Z, 1) and q.modell.Parent == nil, tostring(q.modell.Parent) .. " " .. tostring(RM.platzFrei(q.pos.X, q.pos.Z, 1)) .. " " .. tostring(Karten.frei(q.pos.X, q.pos.Z, 1)))
	-- keiner holt sie
	z().kisteAb = RKs.t
	lauf(0.3)
	q = z().kiste
	hin(k1, A.sp[1])
	z().kisteAb = 1e9
	bis(function() return z().kiste == nil end, X.KISTE.ansage + X.KISTE.fall + X.KISTE.bleibt + 2)
	pruefe("Holt sie keiner, verschwindet sie nach 45 Sekunden", z().kiste == nil and kam("rk_kiste", function(e) return e.zustand == "weg" end) ~= nil)
end)

-- ---------- 7. Notstrom, Überstunde ----------
abschnitt("Aufholen", function()
	kernFrei(A) kernFrei(B)
	lauf(1.2)
	local gk = helfer(A.i)
	local vor = RKs.einkommen(gk)
	A.hp = A.mhp * 0.7
	lauf(1.3)
	pruefe("Notstrom: Wer 25 Punkte hinten liegt, bekommt +4 Schrott", nah(RKs.einkommen(gk) - vor, 4) and A.modell:GetAttribute("Notstrom") == true, RKs.einkommen(gk) - vor)
	pruefe("… und kommt nach vier Sekunden zurück", RM.wiederSek({ team = A.i }) == 4 and RM.wiederSek({ team = B.i }) == nil)
	B.hp = B.mhp * 0.8
	lauf(1.3)
	pruefe("… ist der Rückstand kleiner als 15 Punkte, ist Schluss damit", A.modell:GetAttribute("Notstrom") ~= true and RKs.einkommen(gk) == vor)
end)

-- ---------- 8. Niedrige Grafik ----------
abschnitt("Grafik", function()
	local war = Leistung.stufe
	Leistung.stufe = 1
	Bild.effekt("rk_kreis", { art = "strom", pos = V3.new(0, 0, 0), r = 10, sek = 2 })
	Bild.effekt("rk_kreis", { art = "regen", pos = V3.new(9, 0, 0), r = 3, sek = 1.5 })
	Bild.effekt("rk_strom", { pos = V3.new(0, 0, 0), r = 10 })
	local n, w, teilchen, uhr = 0, 0, 0, 0
	for _, m in workspace.RkZusatzbild:GetChildren() do
		if m.Name == "Warnkreis" then w += 1 end
		for _, x in m:GetDescendants() do
			if x:IsA("BasePart") then n += 1 end
			if x:IsA("ParticleEmitter") then teilchen += 1 end
		end
	end
	pruefe("Niedrig: Warnkreise vollständig, aber keine Teilchen", w == 2 and teilchen == 0 and n < 110, n .. " Teile")
	Leistung.stufe = 3
	lauf(3)
	pruefe("Alles Kurze räumt sich selbst weg", #Bild.dinge == 0, #Bild.dinge)
	Leistung.stufe = war
end)

-- ---------- 9. Mitten im Wetter: Spieler geht, Match endet, andere Spielart ----------
abschnitt("Mittendrin", function()
	RKs.bis = math.max(RKs.bis, M.jetzt() + 150) -- die Prüfungen davor haben fast die ganze Matchzeit gebraucht
	kernFrei(A) kernFrei(B)
	wetter("strom")
	lauf(10.6)
	z().kisteAb = RKs.t
	lauf(0.5)
	pruefe("Gewitter und Kiste laufen zugleich", z().jetzt ~= nil and z().kiste ~= nil, string.format("Wetter %s, Kiste %s, Rest %.0f s, vorbei %s", tostring(z().jetzt), tostring(z().kiste), RKs.rest(), tostring(RKs.vorbei)))
	-- ein Dritter kommt mitten hinein
	table.clear(post)
	local neu = dazu("Drei", 3003)
	bis(function() return stand[neu] ~= nil end, 15)
	tun(neu, "stand") -- meldet der Spieler-Teil, sobald er fertig geladen ist
	pruefe("Wer mitten hineinkommt, bekommt Wetter und Kiste nachgereicht", bis(function() return kam("rk_wetter", nil, neu) ~= nil and kam("rk_kiste", nil, neu) ~= nil end, 15))
	Sp.PlayerRemoving:Fire(gast)
	gast.Parent = nil
	lauf(1)
	pruefe("Ein Spieler geht mitten im Gewitter: kein Fehler", Zusatz.fehler == 0 and Mehr.fehler == 0, Zusatz.fehler .. " / " .. Mehr.fehler)
	-- Zeit um, fast gleich: Überstunde
	A.hp, B.hp = A.mhp * 0.6, B.mhp * 0.55
	B.sh = 500
	table.clear(post)
	local sek = RM.nachspiel()
	pruefe("Fast gleich bei Ablauf der Zeit: 60 Sekunden Überstunde", sek == 60 and RKs.ueber == true and kam("rk_ueber") ~= nil and RM.nachspiel() == nil, sek)
	pruefe("… Wetter, Kiste und Schilde sind weg", z().jetzt == nil and z().kiste == nil and B.sh == 0)
	local hp = B.hp
	RKs.kernSchaden(B, 100, k1)
	pruefe("… Treffer am Kern zählen anderthalbfach", nah(hp - B.hp, 150), hp - B.hp)
	pruefe("… ein Fangnetz gibt es jetzt nicht", (function() local g = helfer(A.i) g.schrott = 999 return RKs.warum(g, X.KAUF.netz) == "ueber" end)())
	lauf(1.5)
	-- Ende mitten in der Überstunde
	k1.start, k1.k = M.jetzt() - 300, 6
	RKs.kernSchaden(B, 1e9, k1)
	pruefe("Der Kern fällt: Das Match endet", bis(function() return stand[ich].phase == "ende" end, 20))
	workspace:SetAttribute("TestModus", "tdm")
	workspace:SetAttribute("TestKarte", 2)
	pruefe("In der Pause ist nichts mehr übrig", bis(function() return stand[ich].phase == "pause" end, 60) and (function() lauf(3.5) return #Bild.dinge == 0 and Licht:FindFirstChild("RkWetter") == nil and Kampf.sichtWeit == 160 end)(), #Bild.dinge)
	pruefe("Danach Team-Deathmatch: Knopf weg, Schwerkraft und Sicht wie immer", bis(function() return stand[ich].phase == "spiel" and stand[ich].modus == "tdm" end, 90) and (function() lauf(1) return not Hud.teile.kommando.Visible and workspace.Gravity == vorher.g and Kampf.sichtWeit == 160 and Licht:FindFirstChild("RkWetter") == nil end)())
	table.clear(post)
	UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.Keyboard, KeyCode = M.Enum.KeyCode.F }, false)
	lauf(0.2)
	tun(ich, "mehr", "kom", 0)
	pruefe("… die Taste F tut dort nichts vom Raketenkrieg", kam("rk_kom") == nil and kam("rk_schub") == nil)
end)
pruefe("Kein Zusatz-Fehler auf dem Server und beim Spieler", Zusatz.fehler == 0 and Mehr.fehler == 0, Zusatz.fehler .. " / " .. Mehr.fehler)
fehlerZeigen("raketenneu")
print(if ok then "raketenneu: alle " .. n .. " Prüfungen bestanden" else "raketenneu: FEHLER")
if not ok then error("raketenneu: nicht alle Prüfungen bestanden", 0) end
