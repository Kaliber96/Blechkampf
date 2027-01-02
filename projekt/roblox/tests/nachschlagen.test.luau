-- ===== Nachschlagewerk „Fähigkeiten“ (wird von tests/nachschlagen.sh hinter den Anfang von spiel.test.luau gehängt) =====
-- Wunsch des Besitzers: „dass die fähigkeiten aus dem klassik modus irgendwo alle nachlesebar sind mit dem icon dazu“.
-- Echter Server, echter Spieler-Teil: erst in der Lobby über das Menü, dann in einem Klassik-Match über das Menü und von den Karten der Wahl aus.
M.studio = true
local UIS, GS, RunS = game:GetService("UserInputService"), game:GetService("GuiService"), game:GetService("RunService")
UIS._p.TouchEnabled, UIS._p.MouseEnabled, UIS._p.KeyboardEnabled = false, true, true
local cam = M.workspace.CurrentCamera
local GROESSEN = { { 1280, 720 }, { 844, 390 }, { 667, 375 } }
cam.ViewportSize = M.Vector2.new(1280, 720)
workspace:SetAttribute("TestModus", "kl")
workspace:SetAttribute("TestKarte", 2)
local P = holen("shared/PerkDaten")
local halten: any = nil -- dieser Stand gilt statt dem des Servers
local gesendet: { { any } } = {}
do
	local alt, alt2 = M.meta.METH.FireClient, M.meta.METH.FireServer
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, ...)
		if self.Name == "Stand" and halten then a = halten end
		return alt(self, sp, a, ...)
	end
	M.meta.METH.FireServer = function(self: any, ...)
		table.insert(gesendet, { ... })
		return alt2(self, ...)
	end
end
skript("server/Main", sv)
local ich = M.spieler("Tester", 1001, true)
game:GetService("Players").PlayerAdded:Fire(ich)
M.lauf(1)
local Kampf, Karten = geladen["server/Kampf"], geladen["server/Karten"]
M.karte = function() return Karten.ordner end
skript("client/Main", cl)
geladen["client/Leistung"].setze(2)
local Gui = geladen["client/Gui"]
local PB = geladen["client/PerkBild"]
local pg = ich:WaitForChild("PlayerGui")
local function bilder(sek: number)
	local bis = M.jetzt() + sek
	repeat
		M.lauf(0.03)
		RunS.Heartbeat:Fire(0.03)
	until M.jetzt() >= bis
end
local function warten(f: () -> any, t: number): any
	local bis = M.jetzt() + t
	while not f() and M.jetzt() < bis do bilder(0.2) end
	return f()
end
warten(function() return Gui.stand and Gui.profil end, 20)
bilder(1)
local function finde(name: string, in_: any?): any return (in_ or Gui.grund):FindFirstChild(name, true) end
local function druck(b: any)
	bilder(0.35) -- das Menü nimmt 0,3 s lang keinen zweiten Tipp an
	b.Activated:Fire()
	bilder(0.1)
end
local function taste(k: any, pad: boolean?)
	UIS.InputBegan:Fire({ UserInputType = if pad then M.Enum.UserInputType.Gamepad1 else M.Enum.UserInputType.Keyboard, KeyCode = k }, false)
	bilder(0.1)
end
local function groesse(g: { number }, finger: boolean)
	UIS._p.TouchEnabled, UIS._p.MouseEnabled, UIS._p.KeyboardEnabled = finger, not finger, not finger
	cam.ViewportSize = M.Vector2.new(g[1], g[2])
	Gui.anordnen()
	bilder(0.1)
end
local function zahlVp(o: any): number
	local n = 0
	for _, x in o:GetDescendants() do
		if x.ClassName == "ViewportFrame" then n += 1 end
	end
	return n
end

-- ---------- 1) Lobby: über das Menü ----------
Gui.menu(true, "mehr")
bilder(0.4)
local ein = finde("Mehr_faehigkeiten")
pruefe("Hauptmenü: Unter „Mehr“ steht „Fähigkeiten“ als eigenes Feld mit Bild (zwei Klicks)", ein ~= nil and ein.Text == "Fähigkeiten" and ein:FindFirstChild("Bild") ~= nil and #ein:FindFirstChild("Bild"):GetChildren() > 0)
local F = Gui.faehigkeiten
pruefe("Das Nachschlagewerk gibt es", F ~= nil and ein ~= nil)
if not F or not ein then
	print("✗ nachschlagen: Fehler oben (" .. n .. " Prüfungen)")
	error("nachschlagen")
end
local vorher = #Gui.grund:GetDescendants()
druck(ein)
local function fenster(): any return finde("Faehigkeiten") end
pruefe("Ein Tipp öffnet es; das Menü dahinter ist so lange weg, bleibt aber offen", F.offen and fenster() ~= nil and Gui.menuOffen and ein:FindFirstAncestorOfClass("ScreenGui") ~= nil)
bilder(3)
-- jede Fähigkeit: Feld mit Bild und Name, Tafel mit Bild, Text, Seltenheit, Art
local fehltFeld, fehltTafel, fehltBild, gezaehlt, mitArt = "", "", "", 0, {}
local rolle = finde("Raster", fenster())
M.genau = true
for _, u in P.LISTE do
	gezaehlt += 1
	mitArt[F.ART[u.id] or "keine"] = (mitArt[F.ART[u.id] or "keine"] or 0) + 1
	local b = finde("Feld_" .. u.id, rolle)
	if not b or not b.Name or b:FindFirstChild("Name") == nil or b:FindFirstChild("Name").Text ~= u.n then
		fehltFeld ..= u.id .. " "
		continue
	end
	rolle.CanvasPosition = M.Vector2.new(0, math.max(0, b.Position.Y.Offset - 40))
	bilder(0.5)
	local k = b:FindFirstChild("Bild")
	if not k or zahlVp(k) ~= 1 then fehltBild ..= u.id .. " " end
	b.Activated:Fire()
	bilder(0.06)
	local t = finde("Tafel", fenster())
	local function steht(name: string): string return finde(name, t).Text end
	local s = P.SELTEN[u.r]
	if steht("Name") ~= u.n or steht("Text") ~= u.d or string.lower(steht("Seltenheit")) ~= string.lower(s.n) or steht("Art") == "" or zahlVp(finde("Bild", t)) ~= 1 then
		fehltTafel ..= u.id .. " "
	elseif not F.RUHT[u.id] and not string.find(steht("Stufe"), tostring(u.max), 1, true) then
		fehltTafel ..= u.id .. " (Stufen: " .. steht("Stufe") .. ") "
	elseif F.RUHT[u.id] and steht("Stufe") ~= "Zurzeit nicht im Spiel" then
		fehltTafel ..= u.id .. " (ruht nicht) "
	end
end
pruefe("Alle Fähigkeiten aus den Daten sind da, jede mit ihrem Namen", fehltFeld == "" and gezaehlt >= 44 and gezaehlt == #P.LISTE, gezaehlt .. " Stück " .. fehltFeld)
pruefe("Jedes Feld zeigt das gezeichnete 3D-Bild der Auswahl", fehltBild == "", fehltBild)
pruefe("Die Tafel zeigt Bild, Name, genau den Text der Auswahl, Seltenheit, Art und wie oft man sie nehmen kann", fehltTafel == "", string.sub(fehltTafel, 1, 200))
pruefe("Jede gehört zu einer der vier Arten", mitArt.keine == nil and mitArt.waffe and mitArt.angriff and mitArt.schutz and mitArt.lauf, string.format("%s/%s/%s/%s", tostring(mitArt.waffe), tostring(mitArt.angriff), tostring(mitArt.schutz), tostring(mitArt.lauf)))
-- Filter
local falsch = ""
for _, a in F.ARTEN do
	local knopf = finde("Art_" .. a[1], fenster())
	druck(knopf)
	bilder(0.4)
	local da = 0
	for _, u in P.LISTE do
		local b = finde("Feld_" .. u.id, rolle)
		local soll = a[1] == "alle" or F.ART[u.id] == a[1]
		if b and b.Visible == soll then da += 1 end
	end
	if da ~= #P.LISTE or knopf:GetAttribute("Gewaehlt") ~= true then falsch ..= a[1] .. " " end
end
pruefe("Filter „Alle, Waffe, Angriff, Verteidigung, Bewegung“: Es bleiben genau die passenden stehen", falsch == "", falsch)
-- höchstens so viele 3D-Bilder, wie man sieht
local meiste, zuviel = 0, ""
F.filtern("alle")
for y = 0, 1400, 140 do
	rolle.CanvasPosition = M.Vector2.new(0, math.min(y, math.max(0, rolle.CanvasSize.Y.Offset - rolle.AbsoluteSize.Y)))
	bilder(0.7)
	local sicht = 0
	for _, b in rolle:GetChildren() do
		if b:IsA("GuiObject") and b.Visible then
			local o = b.AbsolutePosition.Y - rolle.AbsolutePosition.Y
			if o < rolle.AbsoluteSize.Y and o + b.AbsoluteSize.Y > 0 then sicht += 1 end
		end
	end
	local vp = zahlVp(rolle)
	meiste = math.max(meiste, vp)
	if vp > sicht + 10 then zuviel ..= string.format("bei %d: %d Bilder, %d Felder zu sehen; ", y, vp, sicht) end
end
pruefe("Es gibt nur 3D-Bilder für das, was man sieht (höchstens je eine Reihe darüber und darunter)", zuviel == "" and meiste < 44, if zuviel ~= "" then zuviel else meiste .. " zugleich")
M.genau = false
druck(finde("Zu", fenster()))
pruefe("„×“ schließt es, das Menü steht wieder da", not F.offen and fenster() == nil and Gui.menuOffen and Gui.reiter == "mehr")
-- Öffnen und Schließen lässt nichts übrig
for _ = 1, 10 do
	F.auf()
	bilder(0.5)
	F.zu()
	bilder(0.1)
end
Gui.menu(true, "mehr")
bilder(0.3)
pruefe("Zehnmal auf und zu: Es bleibt nichts übrig", #Gui.grund:GetDescendants() == vorher, #Gui.grund:GetDescendants() .. " statt " .. vorher)

-- ---------- 2) Nichts liegt übereinander, nichts ist zu klein ----------
local function mangel(g: { number }): string
	local f = fenster()
	local l = Anzeige.maengel(pg, function(q: any): boolean
		if string.find(q.name, "Hinweis", 1, true) then return true end
		local o = q.o
		while o do
			if o == f then return false end
			o = o.Parent
		end
		return true
	end)
	M.genau = true
	for _, o in f:GetDescendants() do
		if (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and string.find(o.Text or "", "%S") and o.Visible ~= false then
			local s = o.AbsoluteSize
			if Anzeige.schrift(o, s.X, s.Y, 1) < 10.9 then table.insert(l, "„" .. o.Text .. "“ zu klein: " .. Anzeige.schrift(o, s.X, s.Y, 1)) end
		end
		if o.ClassName == "TextButton" and o.Name ~= "MausFrei" and g[2] < 500 and (o.AbsoluteSize.X < 40 or o.AbsoluteSize.Y < 30) then table.insert(l, o.Name .. " ist zu klein für einen Finger") end
	end
	M.genau = false
	return table.concat(l, "; ")
end
for _, g in GROESSEN do
	Gui.menu(false)
	groesse(g, g[1] < 1000)
	Gui.menu(true, "mehr")
	bilder(0.2)
	F.auf()
	bilder(1)
	local l = ""
	for _, id in { "hp", "sniper", "koeder", "chain", "gren" } do
		F.waehlen(id)
		bilder(0.1)
		l ..= mangel(g)
	end
	pruefe(string.format("%d × %d: nichts übereinander, kein Text unter 11, Knöpfe groß genug", g[1], g[2]), l == "", string.sub(l, 1, 300))
	F.zu()
end
-- Controller: B schließt nur das Nachschlagewerk
groesse({ 1280, 720 }, false)
Gui.menu(true, "mehr")
bilder(0.3)
F.auf(finde("Mehr_faehigkeiten"))
bilder(0.3)
taste(M.Enum.KeyCode.ButtonB, true)
local b1 = not F.offen and Gui.menuOffen and Gui.reiter == "mehr"
F.auf()
bilder(0.3)
taste(M.Enum.KeyCode.Escape)
pruefe("B am Controller und Escape schließen nur das Nachschlagewerk, nicht das Menü", b1 and not F.offen and Gui.menuOffen)

-- ---------- 3) Im Klassik-Match ----------
Gui.menu(false)
game:GetService("ReplicatedStorage"):FindFirstChild("Aktion", true):FireServer("stimme", 5)
local function spiel(sek: number)
	local bis = M.jetzt() + sek
	repeat
		for _, k in Kampf.liste do
			if k.bot then k.stunBis = 1e9 end
			if k.spieler then
				k.stillSek = 0
				if k.lebt then k.hp, k.schutzBis = k.maxHp, os.clock() + 1 end
			end
		end
		M.lauf(0.05)
	until M.jetzt() >= bis
end
do
	local bis = M.jetzt() + 120
	while not (Gui.stand.phase == "spiel" and Gui.stand.klPhase == "kampf") and M.jetzt() < bis do spiel(0.5) end
end
spiel(1)
pruefe("Ein Klassik-Match läuft", Gui.stand.phase == "spiel" and Gui.stand.modus == "kl")
local function karten(ids: { string }): { any }
	local l = {}
	for i, id in ids do
		local u = P.VON[id]
		local s = P.SELTEN[u.r]
		l[i] = { id = id, n = u.n, d = u.d, r = u.r, farbe = s.farbe, selten = s.n, stufe = 1, max = u.max }
	end
	return l
end
local function stelle(art: string, rest: number)
	local s = table.clone(Gui.stand)
	s.ups = { hp = 2, dmg = 1, chain = 1 }
	s.klPhase, s.klWahl, s.rest = art, if art == "wahl" then karten({ "gren", "tank", "rate" }) else nil, rest
	halten = s
	Gui.standNeu(s)
	geladen["client/Mehr"].stand(nil, s) -- wie in Main.client: Jeder Stand geht auch an die nachgeladenen Module
	bilder(0.3)
end
stelle("kampf", 60)
Gui.menu(true, "spielen")
bilder(0.3)
local nach = finde("Nachlesen", finde("Inhalt"))
pruefe("Im Spielmenü des Matches steht „Fähigkeiten“", nach ~= nil and nach.Text == "Fähigkeiten")
druck(nach)
bilder(1)
local function marke(id: string): any
	local b = finde("Feld_" .. id, fenster())
	return b and b:FindFirstChild("Stufe")
end
local m1, m2, m3 = marke("hp"), marke("chain"), marke("boom")
pruefe("Im Match sieht man, welche man selbst gerade hat und wie oft", m1 and m1.Visible and m1.Text == "2" and m2.Visible and m2.Text == "1" and m3 and not m3.Visible)
F.zu()
Gui.menu(false)
-- von den Karten der Wahl aus
stelle("wahl", 17)
bilder(0.6)
local wahlF = Gui.wahlFenster
local lesen = wahlF:FindFirstChild("Nachlesen", true)
local karte1 = Gui.wahlKarten()[1]
pruefe("Auf dem Bildschirm der Karten-Wahl gibt es den Knopf zum Nachlesen; er liegt auf keiner Karte", lesen ~= nil and lesen.Visible and wahlF.Visible and karte1 ~= nil)
druck(lesen)
bilder(0.6)
local uhr = finde("Uhr", fenster())
local u1 = uhr and uhr.Visible and uhr.Text
stelle("wahl", 13)
local u2 = uhr.Text
pruefe("Die Uhr der Wahl läuft sichtbar weiter, nichts hält an", F.offen and u1 and u2 ~= u1 and string.find(u1, "17", 1, true) ~= nil and string.find(u2, "13", 1, true) ~= nil, tostring(u1) .. " → " .. tostring(u2))
local n0 = #gesendet
druck(finde("Zu", fenster()))
bilder(0.3)
local still = #gesendet
pruefe("Zurück stehen sofort wieder die Karten da, das Menü ist zu; der Server hat davon nichts erfahren", not F.offen and not Gui.menuOffen and wahlF.Visible and #Gui.wahlKarten() == 3 and still == n0)
druck(Gui.wahlKarten()[2])
local letzte = gesendet[#gesendet]
pruefe("Die Auswahl bleibt bedienbar: Ein Tipp auf eine Karte wählt sie", letzte ~= nil and #gesendet > still and letzte[1] == "perk" and letzte[2] == 2 and not wahlF.Visible, if letzte then tostring(letzte[1]) .. " " .. tostring(letzte[2]) else "nichts gesendet")
stelle("wahl", 15)
bilder(0.4)
F.auf()
bilder(0.4)
stelle("wahl", 8)
local offen8 = F.offen
stelle("wahl", 5)
pruefe("Wird die Zeit knapp (5 s), kommen die Karten von selbst zurück", offen8 and not F.offen and not Gui.menuOffen and wahlF.Visible)
stelle("wahl", 15)
F.auf()
bilder(0.3)
stelle("kampf", 60)
pruefe("Beginnt die nächste Runde, ist das Nachschlagewerk zu und man kann sofort spielen", not F.offen and not Gui.menuOffen and fenster() == nil)
for _, g in GROESSEN do
	groesse(g, g[1] < 1000)
	stelle("wahl", 15)
	bilder(1)
	M.genau = true
	local x, l = lesen, ""
	local p, s = x.AbsolutePosition, x.AbsoluteSize
	for _, o in wahlF:GetDescendants() do
		if o ~= x and o:IsA("GuiButton") and o.Visible ~= false and o.Name ~= "MausFrei" and not o:IsDescendantOf(x) then
			local q, t = o.AbsolutePosition, o.AbsoluteSize
			if t.X > 1 and p.X < q.X + t.X - 1 and q.X < p.X + s.X - 1 and p.Y < q.Y + t.Y - 1 and q.Y < p.Y + s.Y - 1 then l ..= o.Name .. " " end
		end
	end
	if p.X < 0 or p.Y < 0 or p.X + s.X > g[1] or p.Y + s.Y > g[2] then l ..= "ragt hinaus " end
	M.genau = false
	pruefe(string.format("%d × %d: Der Knopf zum Nachlesen liegt auf keiner Karte und keinem anderen Knopf", g[1], g[2]), l == "" and s.Y >= 30, l)
	stelle("kampf", 60)
end
pruefe("Keine Fehler, nichts Verbotenes", #M.fehler == 0 and #M.verboten == 0, tostring(M.fehler[1] or M.verboten[1]))
print(if ok then "✓ nachschlagen: " .. n .. " Prüfungen" else "✗ nachschlagen: Fehler oben (" .. n .. " Prüfungen)")
if not ok then error("nachschlagen") end
