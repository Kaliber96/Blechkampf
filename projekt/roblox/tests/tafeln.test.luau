-- ===== Tafeln: Was auf dem Bildschirm steht, stimmt – und was man bedienen will, lässt sich bedienen =====
-- Am echten Server und mit dem echten Spieler-Teil. Texte werden nicht nur gelesen, sondern mit dem verglichen, was der Server wirklich tut.
M.studio = true
workspace:SetAttribute("PauseStart", 3)
local Sp = game:GetService("Players")
local V3 = M.Vector3
local UIS, GS, Lauf = game:GetService("UserInputService"), game:GetService("GuiService"), game:GetService("RunService")
local R, D, F, MD, P, Zier = holen("shared/Regeln"), holen("shared/Daten"), holen("shared/Fortschritt"), holen("shared/ModellDaten"), holen("shared/PerkDaten"), holen("shared/Zier")
local cam = workspace.CurrentCamera
cam.ViewportSize = M.Vector2.new(1280, 720)

-- Bricht ein Abschnitt ab, ist das rot, und die übrigen laufen trotzdem
local function abschnitt(name: string, f: () -> ())
	local gut, warum = xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not gut then pruefe("Abschnitt „" .. name .. "“ läuft durch", false, warum) end
	fehlerZeigen(name)
end

-- ---------- 1) Kleine Zierteile (Kleinkram.luau): Schrauben und Lämpchen verschwinden in der Ferne und kommen immer wieder ----------
-- Vor dem Spieler-Teil: Am Herzschlag hängt hier nur Kleinkram selbst
abschnitt("Kleine Zierteile", function()
	local Lei, K = holen("client/Leistung"), holen("client/Kleinkram")
	local altBauzeit, altSparen = Lei.bauzeit, Lei.sparen
	-- Echte Rechenzeit gibt es hier nicht: Nach je 100 Teilen ist ein Bild um. panne: Beim nächsten Stück geht etwas schief
	local panne, stuecke = false, 0
	Lei.bauzeit = function(gilt: () -> boolean): any
		return {
			weiter = function(): boolean
				if panne then
					panne = false
					error("Prüfung: Panne beim Sammeln")
				end
				stuecke += 1
				M.task.wait()
				return gilt()
			end,
			warten = function(f: () -> ()) f() end,
			sekunden = function(): number return 0 end,
		}
	end
	local ordner = M.Instance.new("Folder")
	ordner.Name = "Mauerwerk"
	ordner.Parent = workspace
	local alle: { any } = {}
	local function schraube(i: number)
		local t = M.Instance.new("Part")
		t.Name, t.Anchored, t.CanCollide, t.CanQuery = "Mauerwerk", true, false, false
		t.Size, t.CFrame = V3.new(0.4, 0.4, 0.4), M.CFrame.new(200 + i % 60, 5, i // 60)
		t.Parent = ordner
		table.insert(alle, t)
	end
	for i = 1, 3000 do schraube(i) end
	local function weg(): number
		local n = 0
		for _, t in alle do if t.LocalTransparencyModifier == 1 then n += 1 end end
		return n
	end
	local function sek(s: number)
		for _ = 1, math.floor(s * 60 + 0.5) do
			Lauf.Heartbeat:Fire(1 / 60)
			M.lauf(1 / 60)
		end
	end
	local nah, fern = M.CFrame.new(230, 10, 25), M.CFrame.new(-100, 10, 25)
	Lei.sparen = 1
	cam.CFrame = nah
	K.start()
	sek(4)
	local bekannt, amAnfang = K.zahl, weg()
	-- Bleibt man fern, verschwinden sie (dafür ist das da)
	cam.CFrame = fern
	sek(3)
	local fernWeg = weg()
	cam.CFrame = nah
	sek(3)
	-- An der Karte wird weitergebaut, und genau während des neuen Zählens läuft man weg und kommt gleich zurück
	schraube(3001)
	stuecke = 0
	for _ = 1, 200 do
		if stuecke >= 3 then break end
		sek(1 / 60)
	end
	local mittendrin = stuecke >= 3 and stuecke < 20
	cam.CFrame = fern
	sek(0.6)
	cam.CFrame = nah
	sek(4)
	local zurueck = weg()
	Lei.sparen = 0
	sek(4)
	local ohne = weg()
	pruefe("Kleine Zierteile: Läuft man weg, während die Karte noch wächst, und kommt zurück, sind alle Schrauben wieder da", bekannt == 3000 and mittendrin and amAnfang == 0 and fernWeg >= 1000 and zurueck == 0,
		zurueck .. " von " .. #alle .. " fehlen direkt vor der Kamera (aus der Ferne ausgeblendet: " .. fernWeg .. ")")
	pruefe("Kleine Zierteile: Endet danach die Entlastung für schwache Geräte, ist jede Schraube wieder zu sehen", ohne == 0, ohne .. " bleiben für immer weg")
	-- Eine Panne beim Zählen: gemeldet, und danach geht es weiter
	for _, t in alle do t.LocalTransparencyModifier = 0 end
	cam.CFrame = nah
	Lei.sparen = 1
	sek(4)
	local warnungen, fehler = #M.warnungen, #M.fehler
	panne = true
	schraube(3002)
	sek(3)
	local gemeldet = not panne and #M.warnungen + #M.fehler > warnungen + fehler
	while #M.fehler > fehler do table.remove(M.fehler) end -- die gewollte Panne ist kein Fehler des Spiels
	for i = 3003, 3100 do schraube(i) end
	sek(5)
	pruefe("Kleine Zierteile: Geht beim Zählen einmal etwas schief, wird es gemeldet, und neue Teile kommen danach trotzdem dazu", gemeldet and K.zahl == #alle, K.zahl .. " von " .. #alle .. " Teilen bekannt" .. (if gemeldet then "" else ", nichts gemeldet"))
	Lei.sparen = 0
	sek(3)
	Lei.bauzeit, Lei.sparen = altBauzeit, altSparen
	ordner:Destroy()
end)

-- ---------- Server und Spieler-Teil ----------
local stand: { [any]: any } = {} -- was der Server jedem Einzelnen schickt
local kisten: { any } = {} -- geöffnete Kisten; der Film dazu läuft hier nicht
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, ...)
		if self.Name == "Stand" then stand[sp] = a end
		if self.Name == "Kiste" then
			table.insert(kisten, a)
			return nil
		end
		return alt(self, sp, a, ...)
	end
end
workspace:SetAttribute("TestModus", "kl") -- vor dem Server: Die Portale der ersten Pause stehen fest, sobald er läuft
workspace:SetAttribute("TestKarte", 2)
skript("server/Main", sv)
local Kampf, Spielstand, Netz, Karten = geladen["server/Kampf"], geladen["server/Spielstand"], geladen["shared/Netz"], geladen["server/Karten"]
M.karte = function() return Karten.ordner end
local Aktion = Netz.holen("Aktion")
local function dazu(name: string, id: number, lokal: boolean?): any
	local sp = M.spieler(name, id, lokal == true)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local function tun(sp: any, ...: any) Aktion.OnServerEvent:Fire(sp, ...) end
local ich = dazu("Eins", 2001, true)
skript("client/Main", cl)
M.lauf(0.5)
local zwei, drei = dazu("Zwei", 2002), dazu("Drei", 2003)
local Gui, Hud, Lohn = geladen["client/Gui"], geladen["client/Hud"], geladen["client/Lohn"]
-- niemand gilt als untätig, Bots und Zombies stehen still
local function lauf(sek: number, jeBild: (() -> ())?)
	M.lauf(sek, function()
		for _, k in Kampf.liste do
			if k.spieler then k.stillSek = 0 end
			if k.bot then
				k.stunBis = 1e9
				if k.rk then k.rk.kaufAb = 1e9 end
			end
		end
		if jeBild then jeBild() end
	end)
end
local function bis(b: () -> any, hoechstens: number): boolean
	local ende = M.jetzt() + hoechstens
	while not b() do
		if M.jetzt() >= ende then return false end
		lauf(0.03)
	end
	return true
end
local function match(modus: string): boolean
	workspace:SetAttribute("TestModus", modus)
	if stand[ich].phase == "spiel" and stand[ich].modus ~= modus then Kampf.beiGGSieg(Kampf.liste[1]) end
	bis(function() return stand[ich].phase == "pause" end, 90)
	lauf(0.3)
	return bis(function() return stand[ich].phase == "spiel" and #Kampf.liste > 0 end, 90) and stand[ich].modus == modus
end
local function tot(k: any, von: any?) Kampf.tot(k, von, false, von ~= nil) end
local function einBot(): any
	for _, k in Kampf.liste do if k.bot and k.lebt then return k end end
	return nil
end
local function summe(k: any): number
	local s = 0
	for _, x in k.ups do s += x end
	return s
end
local function bild(b: number, h: number)
	cam.ViewportSize = M.Vector2.new(b, h)
	Gui.anordnen()
end
-- Womit der Spieler gerade spielt
local function eingabe(art: string)
	Gui.touch = art == "touch"
	UIS.GetLastInputType = function(): any return { Name = if art == "pad" then "Gamepad1" elseif art == "touch" then "Touch" else "Keyboard" } end
end
local function taste(name: string) UIS.InputBegan:Fire({ UserInputType = { Name = "Gamepad1" }, KeyCode = M.Enum.KeyCode[name] }, false) end
-- Alle Texte einer Menüseite. Deutsch, solange nicht englisch verlangt ist
local function seite(reiter: string, wieAngezeigt: boolean?): { string }
	Gui.menu(false)
	Gui.menu(true, reiter)
	local l = {}
	for _, o in ich:FindFirstChild("PlayerGui"):GetDescendants() do
		if (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and not rawget(o, "_weg") then table.insert(l, if wieAngezeigt then o.Text else o:GetAttribute("TextDe") or o.Text) end
	end
	return l
end
local function finde(l: { string }, anfang: string): string?
	for _, t in l do if string.sub(t, 1, #anfang) == anfang then return t end end
	return nil
end
local function hat(t: string?, was: string): boolean return t ~= nil and string.find(t, was, 1, true) ~= nil end

-- ---------- 2) Aufgaben: „Ein Match zählt ab … Sekunden“ ----------
abschnitt("Aufgaben-Seite", function()
	bis(function() return Gui.profil ~= nil and Gui.profil.aufgaben ~= nil and Spielstand.von(zwei) ~= nil end, 5)
	local satz = finde(seite("aufgaben"), "Gezählt wird am Ende eines Matches")
	local sek = tonumber(string.match(satz or "", "(%d+) Sekunden"))
	local p2 = Spielstand.von(zwei)
	-- Dasselbe Match beim Server abgerechnet: einmal genau so lang, wie der Satz sagt, einmal eine Sekunde kürzer
	local function zaehlt(t: number): boolean
		local vor = p2.st.matches
		Spielstand.abrechnen(zwei, { ende = true, modus = "dm", k = 1, d = 150, hs = 0, bs = 1, t = t, tode = 1, sieg = false, online = false, menschen = 1, r = 0, jeWaffe = {} })
		return p2.st.matches == vor + 1
	end
	local genau, kuerzer = sek ~= nil and zaehlt(sek), sek ~= nil and zaehlt(sek - 1)
	pruefe("Aufgaben-Seite: Ein Match zählt wirklich ab der Zahl von Sekunden, die dort steht, und eine Sekunde weniger reicht nicht", genau and not kuerzer,
		"dort stehen " .. tostring(sek) .. " Sekunden; genau so lang: " .. (if genau then "zählt" else "zählt nicht") .. ", eine Sekunde kürzer: " .. (if kuerzer then "zählt auch" else "zählt nicht"))
	Gui.menu(false)
end)

-- ---------- 3) Kisten: Kauftext der Titan-Kiste und Glücksleiste gegen das, was der Server in die Kisten legt ----------
abschnitt("Kisten-Seite", function()
	local p = Spielstand.von(ich)
	for _, s in F.SCHRITTE do p.ew[s.id] = true end -- die ersten Schritte schenken sonst zwischendurch etwas
	local function besitz(menge: string)
		local function dabei(r: string?): boolean return r ~= nil and string.find(menge, r, 1, true) ~= nil end
		p.skins, p.huete, p.auren, p.schuesse = { ["0"] = true }, {}, {}, {}
		for i0, s in D.SKINS do
			local i = i0 - 1
			if i > 0 and not s.bp and dabei(F.skinSelten(i)) then p.skins[tostring(i)] = true end
		end
		for i in MD.HUETE do if dabei(MD.HUT_SELTEN[i]) then p.huete[tostring(i)] = true end end
		for i, x in Zier.AUREN do if dabei(x.r) then p.auren[tostring(i)] = true end end
		for i, x in Zier.SCHUESSE do if dabei(x.r) then p.schuesse[tostring(i)] = true end end
	end
	local KISTEN = 12
	-- Seite ansehen, dann zwölf Titan-Kisten kaufen; vor jeder ist die Sammlung wieder dieselbe und die Glücksleiste fast voll
	local function lage(menge: string): any
		besitz(menge)
		p.st.kisten, p.pk, p.kg = 5, 0, 0
		Spielstand.senden(ich)
		M.lauf(0.05)
		local l = seite("kisten")
		for _, x in seite("kistenkauf") do table.insert(l, x) end -- dort steht, was die Titan-Kiste verspricht
		local e = { titan = finde(l, "10 Plätze") or "", glueck = finde(l, "Jede geöffnete Kiste füllt") or finde(l, "Du hast alle Teile der Sammlung") or finde(l, "Du hast schon alle Teile") or "", leg = 0, teil = 0, coins = nil :: string?, n = 0 }
		for _ = 1, KISTEN do
			besitz(menge)
			p.gems, p.kg, p.pk = 1e6, F.GLUECK.voll - 1, 0
			table.clear(kisten)
			Spielstand.aktion(ich, "titan", "gem")
			Spielstand.aktion(ich, "kiste", "t")
			local k = kisten[1]
			if not k or not k.bonus then continue end
			e.n += 1
			local leg = false
			for _, z in k.inhalt do
				if z.bonus and z.art == "i" then e.teil += 1 end
				if z.bonus and z.art == "c" then e.coins = z.text end
				if not z.bonus and z.art == "i" and z.selten == "l" then leg = true end
			end
			if leg then e.leg += 1 end
		end
		-- Versprechen
		e.vLeg = hat(e.titan, "legendäres Teil") -- steht dort eins, muss in jeder eins sein
		e.vTeil = hat(e.glueck, "zusätzlich ein episches oder legendäres Teil")
		e.vCoins = string.match(e.glueck, "gibt es ([%d%.]+) Coins dazu")
		e.ehrlichTitan = e.n == KISTEN and e.titan ~= "" and (not e.vLeg or e.leg == KISTEN)
		e.ehrlichGlueck = e.n == KISTEN and e.glueck ~= "" and (not e.vTeil or e.teil == KISTEN) and (e.vCoins == nil or (e.teil == 0 and string.match(e.coins or "", "^%d+") == string.gsub(e.vCoins, "%.", "")))
		return e
	end
	local function sagt(e: any): string
		return "„" .. e.titan .. "“, legendär in " .. e.leg .. " von " .. e.n .. " Kisten"
	end
	local function sagtGlueck(e: any): string
		return "Leiste verspricht " .. (if e.vTeil then "ein Teil" elseif e.vCoins then e.vCoins .. " Coins" else "nichts Bestimmtes") .. ", es kam " .. e.teil .. "-mal ein Teil" .. (if e.coins then ", sonst " .. e.coins else "")
	end
	local l, le, ler = lage("l"), lage("le"), lage("ler")
	pruefe("Titan-Kiste, alle legendären Teile schon da: Der Kauftext verspricht kein legendäres Teil mehr", l.ehrlichTitan and l.leg == 0, sagt(l))
	pruefe("Titan-Kiste, alle legendären und epischen Teile da: Der Kauftext verspricht kein legendäres Teil mehr", le.ehrlichTitan and le.leg == 0, sagt(le))
	pruefe("Glücksleiste, alle legendären und epischen Teile da: Sie verspricht genau die Coins, die der Server dann gibt, und kein Teil", le.ehrlichGlueck and le.vCoins ~= nil, sagtGlueck(le))
	pruefe("Es fehlen nur noch gewöhnliche und ungewöhnliche Teile: Titan-Kiste und Glücksleiste versprechen beide nichts Falsches", ler.ehrlichTitan and ler.ehrlichGlueck and ler.vCoins ~= nil, sagt(ler) .. "; " .. sagtGlueck(ler))
	-- Die Gegenseite war auch vorher richtig: Wer noch nichts hat, soll das Versprechen lesen (und bekommen); wer alles hat, keines.
	local nichts, alles = lage("-"), lage("cuerl")
	pruefe("Noch nichts gesammelt: Das legendäre Teil und das Teil der vollen Leiste stehen da und kommen auch jedes Mal (war schon immer so)", nichts.vLeg and nichts.ehrlichTitan and nichts.vTeil and nichts.ehrlichGlueck, sagt(nichts) .. "; " .. sagtGlueck(nichts))
	pruefe("Nur legendäre da: Die volle Leiste verspricht weiter ein Teil, und es kommt auch (war schon immer so)", l.vTeil and l.ehrlichGlueck, sagtGlueck(l))
	pruefe("Alles gesammelt: kein Teil mehr versprochen, weder in der Titan-Kiste noch in der Leiste (war schon immer so)", not alles.vLeg and not alles.vTeil and alles.leg == 0 and alles.teil == 0 and alles.n == KISTEN and hat(alles.glueck, "alle Teile der Sammlung"), sagt(alles))
	besitz("-")
	p.gems = 0
	Spielstand.senden(ich)
	Gui.menu(false)
end)

-- ---------- 4) Klassik mit Controller: Menü zu, Karten da – dann muss auch wieder eine gewählt sein ----------
abschnitt("Klassik mit Controller", function()
	pruefe("Klassik mit drei Menschen beginnt", match("kl"), stand[ich].modus)
	eingabe("pad")
	local k1, w = Kampf.von(ich), Gui.wahlFenster
	lauf(1)
	local function gewaehlt(): string return if GS.SelectedObject then GS.SelectedObject.Name else "nichts" end
	-- a) Menü ist offen, während man ausscheidet; B schließt es
	Gui.menu(true, "spielen")
	lauf(0.2)
	local imMenue = GS.SelectedObject ~= nil
	tot(k1, einBot())
	lauf(1.5)
	local verdeckt = not w.Visible and stand[ich].klWahl ~= nil
	taste("ButtonB")
	local a1 = w.Visible and GS.SelectedObject == Gui.wahlKarten()[1]
	local text = gewaehlt()
	lauf(3)
	local a2 = w.Visible and GS.SelectedObject == Gui.wahlKarten()[1]
	pruefe("Controller: Scheidet man mit offenem Menü aus und schließt es mit B, ist sofort die erste Fähigkeiten-Karte gewählt und bleibt es", imMenue and verdeckt and not Gui.menuOffen and #Gui.wahlKarten() == 4 and a1 and a2, "gewählt: " .. text .. ", nach 3 s: " .. gewaehlt())
	-- b) Karten sind offen, Menü auf und wieder zu
	Gui.menu(true, "spielen")
	lauf(0.3)
	taste("ButtonB")
	lauf(1.2)
	local karte = GS.SelectedObject
	pruefe("Controller: Menü auf und wieder zu, während die Karten schon offen sind – die erste Karte ist wieder gewählt", w.Visible and karte ~= nil and karte == Gui.wahlKarten()[1], "gewählt: " .. gewaehlt())
	-- c) Die Taste A drückt, was gewählt ist: Damit kommt die Fähigkeit wirklich an
	local id = stand[ich].klWahl and stand[ich].klWahl[1].id
	if karte then karte.Activated:Fire() end
	lauf(0.2)
	pruefe("Controller: Ein Druck auf A nimmt danach wirklich die erste Fähigkeit", id ~= nil and k1.ups[id] == 1 and not w.Visible and GS.SelectedObject == nil, "Fähigkeiten: " .. summe(k1))
end)

-- ---------- 5) Klassik am Handy ----------
abschnitt("Klassik am Handy", function()
	-- nächste Runde: alle bis auf einen fallen, jeder wählt
	for _, k in table.clone(Kampf.liste) do if k ~= Kampf.von(drei) and k.lebt then tot(k) end end
	bis(function() return stand[ich].klPhase == "wahl" end, 8)
	bis(function()
		for _, sp in { ich, zwei, drei } do if stand[sp].klWahl then tun(sp, "perk", 1) end end
		return stand[ich].klPhase == "kampf"
	end, 40)
	local nichts = function() end
	Gui.touchKnoepfe({ feuer = nichts, ziehen = nichts, zielen = nichts, laden = nichts, ducken = nichts, sprint = function() return true end, tafel = nichts, menue = nichts, basis = nichts, nutzen = nichts } :: any)
	local k1 = Kampf.von(ich)
	-- a) Einblendung links („LEVEL 2 geschafft!“) und die eigenen Fähigkeiten. Acht Stück: zwei Reihen Bilder
	k1.ups = {}
	for i = 1, 8 do k1.ups[P.LISTE[i].id] = 1 end
	local eigene, tafel = Hud.teile.eigene, Lohn.tafel
	local function flaeche(o: any): (number, number, number, number)
		local a, g = o.AbsolutePosition, o.AbsoluteSize
		return a.X, a.Y, a.X + g.X, a.Y + g.Y
	end
	local function schneiden(a: any, b: any): boolean
		local ax, ay, bx, by = flaeche(a)
		local cx, cy, dx, dy = flaeche(b)
		return math.min(bx, dx) - math.max(ax, cx) > 1 and math.min(by, dy) - math.max(ay, cy) > 1
	end
	local function zuSehen(o: any): boolean
		while o and o:IsA("GuiObject") do
			if not o.Visible then return false end
			o = o.Parent
		end
		return true
	end
	local function verdeckteBilder(): number
		local n = 0
		for _, f in eigene:GetDescendants() do
			if string.sub(f.Name, 1, 6) == "Eigen_" and zuSehen(f) and schneiden(f, tafel) then n += 1 end
		end
		return n
	end
	-- XP bis kurz vor das nächste Level, dann ein Abschuss: Links fährt die Tafel herein
	local function aufstieg(): (boolean, number, boolean, string)
		lauf(1.2)
		local p = Gui.profil
		p.xp += R.xpBedarf((R.level(p.xp + Lohn.vorschauXp())))
		tot(einBot(), k1)
		local gesehen, meist, weg, kopf = false, 0, false, ""
		for _ = 1, 90 do -- oft kommen zwei nacheinander (Level und Waffen-Lack), je 2,9 Sekunden
			lauf(0.1, function()
				if not tafel.Visible then return end
				if not gesehen then kopf = Lohn.tafelKopf.Text end
				gesehen = true
				meist = math.max(meist, verdeckteBilder())
				if not zuSehen(eigene) then weg = true end
			end)
			if gesehen and not tafel.Visible then break end
		end
		return gesehen and not tafel.Visible, meist, weg, kopf
	end
	eingabe("tastatur")
	bild(1280, 720)
	local pc, pcVerdeckt, pcWeg = aufstieg()
	eingabe("touch")
	for _, g in { { 844, 390 }, { 568, 320 } } do
		bild(g[1], g[2])
		local da, verdeckt, _, kopf = aufstieg()
		local bilder = 0
		for _, f in eigene:GetDescendants() do if string.sub(f.Name, 1, 6) == "Eigen_" and zuSehen(f) then bilder += 1 end end
		pruefe("Handy " .. g[1] .. " × " .. g[2] .. ": Die Einblendung „Level geschafft“ liegt auf keinem Bild der eigenen Fähigkeiten, danach sind alle acht wieder da (am PC bleiben sie immer stehen)",
			da and verdeckt == 0 and bilder == 8 and pc and pcVerdeckt == 0 and not pcWeg, (if da then "„" .. kopf .. "“ " else "keine Einblendung, ") .. "verdeckt " .. verdeckt .. " Bilder, danach zu sehen: " .. bilder)
	end
	-- b) Kampf-Knöpfe hinter den Karten
	bild(844, 390)
	lauf(1.2)
	local KNOEPFE = { "feuer", "zielen", "laden", "ducken", "sprint" }
	local function offen(): number
		local n = 0
		for _, x in KNOEPFE do if zuSehen(Hud.teile[x]) then n += 1 end end
		return n
	end
	local imKampf = offen()
	k1.ups = {}
	tot(k1, einBot())
	bis(function() return Gui.wahlFenster.Visible end, 3)
	local bilderMit, dahinter = 0, {}
	lauf(2.5, function()
		if not Gui.wahlFenster.Visible or offen() == 0 then return end
		bilderMit += 1
		for _, x in KNOEPFE do
			for _, b in Gui.wahlKarten() do if zuSehen(Hud.teile[x]) and schneiden(Hud.teile[x], b) then dahinter[x] = true end end
		end
	end)
	local namen = {}
	for _, x in KNOEPFE do if dahinter[x] then table.insert(namen, x) end end
	local karteDa = Gui.wahlFenster.Visible
	Gui.wahlKarten()[1].Activated:Fire()
	lauf(1.2)
	pruefe("Handy: Solange man eine Fähigkeit wählt, sind Feuer, Zielen, Laden, Ducken und Sprint weg, davor und danach da", imKampf == 5 and karteDa and bilderMit == 0 and not Gui.wahlFenster.Visible and offen() == 5,
		"im Kampf " .. imKampf .. ", während der Wahl in " .. bilderMit .. " Bildern zu sehen" .. (if #namen > 0 then " (hinter den Karten: " .. table.concat(namen, ", ") .. ")" else "") .. ", danach " .. offen())
end)

-- ---------- 6) Spielart-Text im Menü: keine Taste, die es hier nicht gibt ----------
for _, fall in { { "zm", "Zombies" }, { "rk", "Raketenkrieg" } } do
	abschnitt(fall[2], function()
		local da = match(fall[1])
		local falsch, gelesen = {}, 0
		for _, art in { "touch", "pad" } do
			eingabe(art)
			lauf(0.3)
			for _, sprache in { "de", "en" } do
				Gui.sprache(sprache)
				local text = table.concat(seite("spielen", true), "\n") .. "\n" .. table.concat(seite("steuerung", true), "\n") -- die Tasten stehen seit dem Umbau auf ihrer eigenen Seite
				if hat(text, if sprache == "de" then "Schrott" else "crap") then gelesen += 1 end
				if hat(text, "Taste B") or hat(text, "key B") then table.insert(falsch, (if art == "touch" then "Handy" else "Controller") .. " " .. sprache) end
			end
			Gui.sprache("de")
		end
		Gui.menu(false)
		pruefe(fall[2] .. ": Am Handy und mit Controller nennt das Menü keine „Taste B“, auf Deutsch und auf Englisch", da and gelesen == 4 and #falsch == 0, if #falsch > 0 then "steht da: " .. table.concat(falsch, ", ") else gelesen .. " Seiten gelesen")
	end)
end

-- ---------- 7) Vor dem Veröffentlichen (25.12.): Controller am Handy, alle Tasten im Text, Bots als Bots, FEUER ohne Loslassen ----------
abschnitt("Eingabe und Tafel", function()
	local da = match("dm")
	-- a) Controller am Handy: Das Menü wählt einen Knopf und nennt die Tasten des Controllers
	Gui.menu(false)
	GS.SelectedObject = nil
	eingabe("pad")
	Gui.touch = true
	local text = table.concat(seite("steuerung"), "\n")
	local knopf = GS.SelectedObject
	Gui.menu(false)
	pruefe("Handy mit Controller: Auf der Seite „Steuerung“ ist gleich ein Knopf gewählt, und sie nennt die Tasten des Controllers", da and knopf ~= nil and hat(text, "linker Stick laufen") and not hat(text, "linker Daumen"), "gewählt: " .. (if knopf then knopf.Name else "nichts"))
	-- b) Steuerung im Menü: Ducken am PC, Sprint am Handy, im Match und auf Englisch
	eingabe("tastatur")
	local pc = table.concat(seite("steuerung"), "\n")
	eingabe("touch")
	local handy = table.concat(seite("steuerung"), "\n")
	Gui.sprache("en")
	local handyEn = table.concat(seite("steuerung", true), "\n")
	eingabe("tastatur")
	local pcEn = table.concat(seite("steuerung", true), "\n")
	Gui.sprache("de")
	Gui.menu(false)
	pruefe("Steuerung im Menü: Am PC steht das Ducken dabei, am Handy der Sprint, auf Deutsch und Englisch", hat(pc, "C ducken") and hat(handy, "DUCKEN und SPRINT") and hat(pcEn, "C crouch") and hat(handyEn, "CROUCH and SPRINT"), tostring(hat(pc, "C ducken")) .. " " .. tostring(hat(handy, "DUCKEN und SPRINT")) .. " " .. tostring(hat(pcEn, "C crouch")) .. " " .. tostring(hat(handyEn, "CROUCH and SPRINT")) .. " | " .. string.gsub(string.match(pcEn, "WASD.-Tab[^\n]*") or "keine Tasten", "\n", " / "))
	-- c) Punktetafel: hinter jedem Bot steht „Bot“, hinter keinem Menschen
	Gui.tafelNeu()
	local bots, menschen, falsch = 0, 0, 0
	for _, e in stand[ich].tafel do
		if e.bot then bots += 1 else menschen += 1 end
		local da = false
		for _, z in geladen["client/Punktetafel"].zeilen() do
			if string.find(z.name.Text, ">" .. e.name .. "</font>", 1, true) then
				da = true
				if ((z.marke:GetAttribute("TextDe") or z.marke.Text) == "Bot") ~= (e.bot == true) then falsch += 1 end
			end
		end
		if not da then falsch += 1 end
	end
	pruefe("Punktetafel: Hinter jedem Bot steht „Bot“, hinter keinem Menschen", bots > 0 and menschen > 0 and falsch == 0, bots .. " Bots, " .. menschen .. " Menschen, " .. falsch .. " falsch")
	-- Offen läuft sie mit; wer zerstört ist, dessen Gesicht ist kaputt; in Team-Spielarten stehen Rot und Blau getrennt; das Fadenkreuz weicht
	do
		local P = geladen["client/Punktetafel"]
		local s = table.clone(stand[ich])
		s.phase, s.modus, s.tafel = "spiel", "dm", {}
		for i, n in { "Alpha", "Beta", "Gamma", "Delta" } do
			table.insert(s.tafel, { id = i, name = n, k = 10 - i, t = i, team = i % 2, farbe = M.Color3.fromRGB(90 + i * 30, 120, 200), bot = i > 1, stufe = 1, punkte = 0, lebt = true, uid = if i == 1 then ich.UserId else nil })
		end
		Gui.standNeu(s)
		Gui.tafelZeigen(true)
		Gui.tafelNeu()
		local z = P.zeilen()
		local vorher = z[2].werte[1]
		local s2 = table.clone(s)
		s2.tafel = table.clone(s.tafel)
		s2.tafel[2] = table.clone(s.tafel[2])
		s2.tafel[2].k, s2.tafel[2].lebt = 9, false
		local teile0 = #Gui.tafel:GetDescendants()
		Gui.standNeu(s2)
		z = P.zeilen()
		pruefe("Punktetafel: Offen zählt sie mit, ohne neue Teile anzulegen, und zeigt den Zerstörten matt", vorher == "8" and z[2].werte[1] == "9" and z[2].name.TextTransparency > 0 and z[1].name.TextTransparency == 0 and #Gui.tafel:GetDescendants() <= teile0 + 40, vorher .. " / " .. z[2].werte[1])
		pruefe("Punktetafel: Nur die eigene Zeile ist hervorgehoben", z[1].kante.Visible and not z[2].kante.Visible and not z[3].kante.Visible)
		s2.modus = "tdm"
		Gui.standNeu(s2)
		local links, rechts, falsch = 0, 0, 0
		for _, q in P.zeilen() do
			local spalte = if q.rahmen.Parent.Name == "Liste1" then 0 else 1
			if spalte == 0 then links += 1 else rechts += 1 end
			if q.e.team ~= spalte then falsch += 1 end
		end
		pruefe("Punktetafel: Im Team-Spiel steht Rot links und Blau rechts", links == 2 and rechts == 2 and falsch == 0, links .. " / " .. rechts)
		Gui.tafelZeigen(false)
		Gui.standNeu(stand[ich])
	end
	-- d) PC: Fenster gewechselt, während die Maustaste unten ist – danach schießt und zielt nichts von allein
	local W = geladen["client/Waffe"]
	bis(function() return W.figur() ~= nil and W.w ~= nil end, 10)
	lauf(0.5)
	local function maus(nr: number) return { UserInputType = M.Enum.UserInputType["MouseButton" .. nr], KeyCode = M.Enum.KeyCode.Unknown, Position = V3.zero } end
	UIS.InputBegan:Fire(maus(1), false)
	UIS.InputBegan:Fire(maus(2), false)
	lauf(0.1)
	local vor = W.feuert and W.zielt
	UIS.WindowFocusReleased:Fire()
	lauf(0.3)
	pruefe("PC: Wechselt man beim Schießen das Fenster, schießt und zielt die Figur nicht von allein weiter", vor and not W.feuert and not W.zielt, "vorher " .. tostring(vor) .. ", danach schießt " .. tostring(W.feuert) .. ", zielt " .. tostring(W.zielt))
	UIS.WindowFocused:Fire()
	-- e) Handy: Das Loslassen von FEUER geht verloren (Anruf, App gewechselt, Roblox-Menü). Zuletzt, denn die Knöpfe werden neu angelegt
	eingabe("touch")
	local an, wechsel = false, 0
	local function nichts() end
	Gui.touchKnoepfe({ feuer = function(x: boolean) an = x wechsel += 1 end, ziehen = nichts, zielen = nichts, laden = nichts, ducken = nichts, sprint = function() return false end, tafel = nichts, menue = nichts, basis = nichts, nutzen = nichts })
	local f = Hud.teile.feuer
	local function finger() return { UserInputType = M.Enum.UserInputType.Touch, KeyCode = M.Enum.KeyCode.Unknown, Position = V3.new(700, 300, 0) } end
	local info = {}
	for i, weg in { GS.MenuOpened, UIS.WindowFocusReleased } do
		f.InputBegan:Fire(finger())
		local gedrueckt = an
		weg:Fire()
		info[i] = gedrueckt and not an
	end
	-- ohne jedes Zeichen verloren: Der nächste Finger übernimmt, sein Loslassen gilt
	f.InputBegan:Fire(finger())
	local neu = finger()
	f.InputBegan:Fire(neu)
	local beide = an
	UIS.InputEnded:Fire(neu, false)
	local aus = not an
	local letzter = finger()
	f.InputBegan:Fire(letzter)
	local wieder = an
	UIS.InputEnded:Fire(letzter, false)
	pruefe("Handy: Geht das Loslassen von FEUER verloren, hört das Schießen auf, und der Knopf reagiert auf den nächsten Finger", info[1] and info[2] and beide and aus and wieder and not an,
		"Roblox-Menü " .. tostring(info[1]) .. ", App gewechselt " .. tostring(info[2]) .. ", neuer Finger " .. tostring(aus) .. " / " .. tostring(wieder))
end)
UIS.GetLastInputType = nil

print(if ok then "tafeln: alle " .. n .. " Prüfungen bestanden" else "tafeln: FEHLER")
if not ok then error("tafeln: nicht alle Prüfungen bestanden", 0) end
