-- ===== Zombies, Ausbau der Karte am Bildschirm eines Spielers: Tafel, Kiste, Sicherungen, Maschinen, Texte in allen Sprachen (siehe tests/zmausbau.sh) =====
M.lauf(0.5)
skript("client/Main", cl)
local Gui, Zo, Ab, Lei, Zi = geladen["client/Gui"], geladen["client/ZmOrte"], geladen["client/ZmAusbau"], geladen["client/Leistung"], geladen["server/ZmZiele"]
local P, S = holen("shared/ZmPlan"), Zk.zustand
ZZ.runde = 2
Zm.zustand.werte = Wel.werte(2, 3)
ruhe()
M.lauf(1.5)
local K, T = M.Enum.KeyCode, M.Enum.UserInputType
local UIS = game:GetService("UserInputService")
local pg = A:FindFirstChild("PlayerGui")
local g = pg:FindFirstChild("Zmorte")
local hinweis = g:FindFirstChild("Kaufhinweis")
local fx = workspace:FindFirstChild("Effekte")
local function text(n: string): string return hinweis:FindFirstChild(n, true).Text end
local function warte(sek: number) M.lauf(sek) ruhe() end
local function druck()
	UIS.InputBegan:Fire({ UserInputType = T.Keyboard, KeyCode = K.E, Position = { X = 0, Y = 0 } }, false)
	M.lauf(0.1)
	UIS.InputEnded:Fire({ UserInputType = T.Keyboard, KeyCode = K.E, Position = { X = 0, Y = 0 } }, false)
end
local function zahl(name: string): number local n = 0 for _, c in fx:GetChildren() do if c.Name == name then n += 1 end end return n end
local function vor(p: any): any
	if p.art == "falle" then return p.kauf + V3.new(-2.5, 0, -2.5) end
	if p.art == "geschuetz" then return p.pos + W.vorn(p.blick) * 3.4 end
	return p.kauf + W.vorn(p.blick) * 0.5
end
for _, t in ZK.TUEREN do ZB.oeffnen(t.id) end
S.strom = true
local function moebel(nr: number): any
	for _, m in Karten.ordner.ZmMoebel:GetChildren() do if m:GetAttribute("Nr") == nr then return m end end
	return nil
end

-- ---------- 1) Tafel ----------
do
	local t = platz("auftrag")
	Zi.neuerAuftrag(3, "kopf")
	steh(A, vor(t)) warte(1.6)
	local tafel = moebel(t.nr):FindFirstChild("Tafel"):FindFirstChild("Text")
	pruefe("Die Tafel zeigt Lohn, Aufgabe und „Hier annehmen“", tafel and tafel.AutoLocalize == false and string.find(tafel.Kopf.Text, "+260") ~= nil and string.find(tafel.Satz.Text, "Kopfschüssen") ~= nil and tafel.Stand.Text == "Hier annehmen", tafel and tafel.Kopf.Text .. " | " .. tafel.Satz.Text)
	pruefe("Davor steht der Hinweis: Auftrag, kostenlos", hinweis.Visible and string.find(text("Name"), "Auftrag") ~= nil and #text("Wirkung") > 10, text("Name") .. " / " .. text("Preis"))
	druck() warte(1.6)
	pruefe("E nimmt ihn an, die Tafel zählt", Zi.zustand.auf.phase == "laeuft" and tafel.Stand.Text == "0 / " .. Zi.zustand.auf.ziel, tafel.Stand.Text)
	local band = false
	for _, l in pg:GetDescendants() do if l:IsA("TextLabel") and string.find(l.Text, "Auftrag: 0/", 1, true) then band = true end end
	pruefe("Der Fortschritt steht auch oben im Bild", band)
end

-- ---------- 2) Versorgungskiste ----------
do
	local ort = V3.new(0, 0, 12)
	steh(A, ort + V3.new(3, 0, 0)) warte(0.5)
	Zi.abwerfen(M.jetzt(), "geld", ort) warte(0.4)
	local m = fx:FindFirstChild("Versorgungskiste")
	local y1 = m and m:GetPivot().Position.Y
	warte(3)
	local y2 = m and m:GetPivot().Position.Y
	pruefe("Kiste, Drohne und Lichtsäule sind da, und die Kiste sinkt", m and fx:FindFirstChild("Drohne") and zahl("Lichtsaeule") == 1 and y2 < y1 - 1, string.format("%.1f → %.1f", y1 or 0, y2 or 0))
	pruefe("In der Luft kein Hinweis zum Öffnen", not string.find(text("Name"), "Kiste mit") or not hinweis.Visible)
	warte(P.ABWURF.fall)
	pruefe("Am Boden: Sie steht still, die Drohne ist weg, der Hinweis nennt den Inhalt", math.abs(m:GetPivot().Position.Y - 1.15) < 0.01 and fx:FindFirstChild("Drohne") == nil and hinweis.Visible and text("Name") == "Kiste mit Punkten", text("Name"))
	local k0 = kampf(A).punkte
	druck() warte(1.5)
	pruefe("E öffnet sie: Punkte da, Bild weg, und der verspätete Stand bringt sie nicht zurück", kampf(A).punkte == k0 + 600 and zahl("Versorgungskiste") == 0 and zahl("Lichtsaeule") == 0)
	-- jemand anders öffnet; danach eine zweite
	Zi.abwerfen(M.jetzt() - 20, "akku", ort) warte(1.4)
	local da = zahl("Versorgungskiste")
	steh(B, ort + V3.new(-2, 0, 0)) tun(B, "zmOrt", "fund:kiste") warte(0.6)
	pruefe("Öffnet sie ein anderer, verschwindet sie auch hier", da == 1 and zahl("Versorgungskiste") == 0)
end

-- ---------- 3) Sicherungen ----------
do
	local kasten = platz("sicherung")
	local fach = moebel(kasten.nr):FindFirstChild("Fach1")
	local function sicht(): number local n = 0 for _, t in fach:GetDescendants() do if t:IsA("BasePart") and t.Transparency < 0.9 then n += 1 end end return n end
	local leer = sicht()
	for i, t in Zi.zustand.teile do
		steh(A, t.pos + V3.new(1.5, 0, 0)) warte(1.6)
		if i == 1 then
			pruefe("In der Nähe schwebt die Sicherung, der Hinweis sagt, wohin damit", zahl("Sicherung") == 1 and text("Name") == "Alte Sicherung" and hinweis.Visible, text("Name"))
		end
		druck() warte(0.6)
	end
	pruefe("Mit E genommen, keine bleibt liegen", Zi.zustand.gefunden == 3 and zahl("Sicherung") == 0, Zi.zustand.gefunden)
	steh(A, vor(kasten)) warte(1.6)
	local zeiger = moebel(kasten.nr):FindFirstChild("Zeiger3").Color
	druck() warte(1.5)
	pruefe("Am Kasten: Anzeigen grün, eingesetzt sieht man sie im Fach", leer == 0 and zeiger.G > zeiger.R and Zi.zustand.fertig and sicht() > 0, sicht())
end

-- ---------- 4) Maschinen ----------
do
	kampf(A).punkte = 50000
	for _, x in { { "falle", "schleuder", "Platte" }, { "falle", "kolben", "Kolben1" }, { "geschuetz", "spule", "" } } do
		for _, stufe in { 3, 1 } do
			local alt = Lei.stufe
			Lei.stufe = stufe
			S.lage = {}
			local p = platz(x[1], x[2])
			steh(A, vor(p)) warte(0.6)
			local teil = if x[3] ~= "" then moebel(p.nr):FindFirstChild(x[3]):FindFirstChildWhichIsA("BasePart") else nil
			local ruhig = teil and teil.CFrame
			local z = zombie(p.pos + (if x[1] == "falle" then V3.new(1, 0, 0) else V3.new(0, 0, 6)))
			z.hp, z.maxHp = 1e6, 1e6
			z.ki.hieb = 1e9
			tun(A, "zmOrt", "platz:" .. p.nr)
			local weit, hell = 0, 0
			for _ = 1, 40 do
				workspace.CurrentCamera.CFrame = M.CFrame.new(p.pos + V3.new(0, 6, 12)) -- hier fährt die Kamera nicht von selbst mit
				M.lauf(0.1) ruhe()
				if teil then weit = math.max(weit, (teil.Position - ruhig.Position).Magnitude) end
				for _, c in fx:GetChildren() do if c.Name == "Spulenfunke" and c.Position.Y > -100 then hell += 1 end end
			end
			weg()
			warte((if x[1] == "falle" then W.FALLE[x[2]].sek else W.SPULE.sek) + 1)
			local still = 0
			for _, c in fx:GetChildren() do if c.Name == "Spulenfunke" and c.Position.Y > -100 then still += 1 end end
			if teil then
				pruefe(x[2] .. ", Bildstufe " .. stufe .. ": bewegt sich und liegt danach genau wie vorher", weit > 1 and (teil.Position - ruhig.Position).Magnitude < 1e-3, string.format("%.2f Studs", weit))
			else
				pruefe(x[2] .. ", Bildstufe " .. stufe .. ": Funken springen über und verlöschen", hell > 0 and still == 0, hell)
			end
			Lei.stufe = alt
		end
	end
	-- Werte der neuen Granaten kommen ohne Fehler an
	for _, id in { "flick", "stoss" } do Gr.wirken(W.GRANATE[id], V3.new(0, 0.3, 20), kampf(A)) M.lauf(0.4) end
	ruhe()
end

-- ---------- 5) Texte in allen Sprachen ----------
do
	local Sp_ = holen("shared/Sprache")
	local texte: { [string]: boolean } = {}
	local function rein(t: string) texte[t] = true end
	for _, a in P.AUFTRAEGE do
		for _, z in { 3, 12 } do
			for _, r in { "halle", "kraft", "dacho" } do
				local x = { art = a.art, ziel = z, lohn = 260, n = ZK.RAEUME[r].n }
				rein(P.satz(x)) rein("Neuer Auftrag: " .. P.satz(x))
			end
		end
	end
	for _, phase in { "offen", "laeuft", "fertig", "vorbei" } do
		for _, art in { "kopf", "heil" } do
			for _, x in { { n = 0, wo = -1 }, { n = 2, wo = 2 }, { n = 1, wo = 1 }, { n = 1, wo = 0 }, { n = 3, wo = 0 }, { n = 3, wo = 0, fertig = true } } do
				local z = { strom = true, halb = false, runde = 3, wi = 1, stufen = {}, perks = {}, plaetze = 4, chanceN = 0, art = "", n = 0, heil = true, bahnWarte = 0, ziele = { auf = { art = art, ziel = 9, hat = 4, lohn = 260, phase = phase }, such = x } }
				for _, o in { "auftrag", "sicherung" } do local a = W.angebot(o, o, z, nil) rein(a.n) if a.d ~= "" then rein(a.d) end if a.grund then rein(a.grund) end end
			end
		end
	end
	for _, x in P.INHALT do rein(x.n) rein(x.d) end
	for _, r in ZK.RAEUME do rein("Versorgungskiste im Anflug: " .. r.n) end
	for _, t in { "Auftrag geschafft: +260 Punkte für alle!", "Der Auftrag hat nicht geklappt. In der Pause hängt ein neuer.", "+600 Punkte aus der Versorgungskiste", "Eine Stufe Panzerung geschenkt", "+1 Ersatz-Akku", "Volles Leben, volles Magazin, volle Granaten", "Zusatzstrom! Alle bekommen einen Perk-Platz und 1.000 Punkte.",
		"Du hast schon alle Perk-Plätze und bekommst dafür noch einmal 1.000 Punkte.", "Rosti hat die Versorgungskiste geöffnet.", "Alle drei Sicherungen gefunden! Bringt sie zum Sicherungskasten in der Start-Halle.", "Sicherung gefunden: 2 von 3", "Hier annehmen", "Geschafft!", "Gleich gibt es einen neuen", "Auftrag geschafft!", "Zusatzstrom!",
		"Alte Sicherung", "Drei davon gehören in den Sicherungskasten in der Start-Halle", "Auftragstafel", "Auftrag", "Suche", "Versorgung", "Annehmen", "Einsetzen", "Öffnen", "Für alle", "Zombies übrig: 12 · Auftrag: 3/9" } do rein(t) end
	Sp_.nameMerken("Rosti")
	local n, offen = 0, {}
	for _ in texte do n += 1 end
	for _, l in Sp_.LISTE do
		if l.code == "de" then continue end
		Sp_.setzen(l.code)
		for t in texte do
			local aus, lose = Sp_.untersuchen(t)
			local rest = false
			if l.code == "en" then
				for w in string.gmatch(t, "[%aäöüßÄÖÜ-]+") do if #w >= 4 and w ~= "Rosti" and w ~= "Zombies" and w ~= "Perk" and w ~= "Tunnel" then for v in string.gmatch(aus, "[%aäöüßÄÖÜ-]+") do if v == w then rest = true end end end end
			end
			if #lose > 0 or aus == "" or rest or (l.code ~= "en" and aus == t and #t > 12) then table.insert(offen, l.code .. ": " .. t .. " → " .. aus) end
		end
	end
	Sp_.setzen("de")
	pruefe("Alle " .. n .. " neuen Sätze gibt es in allen Sprachen", #offen == 0, if #offen > 0 then #offen .. ": " .. table.concat(offen, " | ", 1, math.min(10, #offen)) else "")
end

-- ---------- 6) Ende ----------
do
	Zi.abwerfen(M.jetzt() - 20, "geld", V3.new(0, 0, 12)) warte(1.4)
	local da = zahl("Versorgungskiste")
	ZZ.modus = "dm"
	Ab.stand(nil)
	ZZ.modus = "zm"
	pruefe("Ohne Zombie-Stand ist alles weg", da == 1 and zahl("Versorgungskiste") + zahl("Sicherung") + zahl("Lichtsaeule") + zahl("Drohne") == 0)
	local cf = {}
	for _, f in M.fehler or {} do table.insert(cf, tostring(f)) end
	pruefe("Kein Fehler im Spieler-Teil", #cf == 0, cf[1])
end
print(string.format("zmausbaubild: %d gut, %d schlecht", gut, schlecht))
if schlecht > 0 then error("zmausbaubild: " .. schlecht .. " Prüfungen schlugen fehl", 0) end
