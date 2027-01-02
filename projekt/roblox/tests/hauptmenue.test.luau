-- ===== Das große Menü (wird von tests/hauptmenue.sh hinter den Anfang von spiel.test.luau gehängt) =====
-- Wunsch des Besitzers: „Das hauptmenü in der lobby muss auch viel übersichtlicher werden“.
-- Geprüft wird mit echtem Server und echtem Spieler-Teil, was man sieht und mit wie vielen Tipps man hinkommt.
M.studio = true
local UIS, GS, RunS = game:GetService("UserInputService"), game:GetService("GuiService"), game:GetService("RunService")
UIS._p.TouchEnabled, UIS._p.MouseEnabled, UIS._p.KeyboardEnabled = false, true, true
local cam = M.workspace.CurrentCamera
local GROESSEN = { { 1280, 720 }, { 844, 390 }, { 667, 375 }, { 568, 320 } }
cam.ViewportSize = M.Vector2.new(1280, 720)
workspace:SetAttribute("PauseStart", 100000)
local gesendet: { { any } } = {}
local halten: any = nil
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
local Karten = geladen["server/Karten"]
M.karte = function() return Karten.ordner end
skript("client/Main", cl)
geladen["client/Leistung"].setze(1)
local Gui = geladen["client/Gui"]
local pg = ich:WaitForChild("PlayerGui")
local function bilder(sek: number)
	local bis = M.jetzt() + sek
	repeat
		M.lauf(0.05)
		RunS.Heartbeat:Fire(0.05)
	until M.jetzt() >= bis
end
do
	local bis = M.jetzt() + 20
	while not (Gui.stand and Gui.profil) and M.jetzt() < bis do bilder(0.2) end
end
bilder(1)
local function gibt(o: any): boolean -- zu sehen? (samt allem darüber)
	while o do
		if o:IsA("GuiObject") and o.Visible == false then return false end
		o = o.Parent
	end
	return true
end
local function finde(name: string): any
	for _, o in Gui.grund:GetDescendants() do
		if o.Name == name and o:IsA("GuiObject") and gibt(o) then return o end
	end
	return nil
end
local function mitText(t: string): any
	for _, o in Gui.grund:GetDescendants() do
		if (o.ClassName == "TextButton" or o.ClassName == "TextLabel") and string.find(o.Text or "", t, 1, true) and gibt(o) then return o end
	end
	return nil
end
local function druck(b: any)
	bilder(0.35) -- das Menü nimmt 0,3 s lang keinen zweiten Tipp an
	b.Activated:Fire()
	bilder(0.15)
end
local function taste(k: any)
	bilder(0.35)
	UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.Gamepad1, KeyCode = k }, false)
	bilder(0.15)
end
local function groesse(g: { number })
	local finger = g[1] < 1000
	UIS._p.TouchEnabled, UIS._p.MouseEnabled, UIS._p.KeyboardEnabled = finger, not finger, not finger
	cam.ViewportSize = M.Vector2.new(g[1], g[2])
	Gui.anordnen()
	bilder(0.1)
end
-- ein Spieler mitten im Spiel, dem einiges zusteht
local echt = Gui.profil
local function profil(was: { [string]: any })
	local p = table.clone(echt)
	p.coins, p.gems, p.level, p.gesamt, p.cur, p.need = 23450, 320, 14, 14, 620, 1400
	p.st = table.clone(p.st)
	p.st.matches, p.st.kills = 41, 388
	p.besitzer = false
	for k, v in was do p[k] = v end
	Gui.profilNeu(p)
	bilder(0.1)
end
local function pass(stufe: number, geholt: boolean): any
	local b = table.clone(echt.pass)
	b.stufe, b.tok = stufe, stufe * 1000
	b.cf = {}
	if geholt then
		for n = 1, stufe do b.cf[tostring(n)] = true end
	end
	return b
end
local geschenk = table.clone(echt.geschenk)
geschenk.da = true
local keins = table.clone(echt.geschenk)
keins.da = false
local REICH = { boxes = { b = 2, g = 1, m = 0 }, pass = pass(7, false), geschenk = geschenk, daily = "ABC123", dailyDa = false, sammler = 99 }
local LEER = { boxes = { b = 0, g = 0, m = 0 }, pass = pass(7, true), geschenk = keins, daily = nil, dailyDa = true, sammler = 99 }
profil(REICH)
Gui.menu(false)
bilder(0.2)
Gui.menu(true, "spielen")
bilder(0.4)

-- ---------- 1) Die Leiste ----------
local function leiste(): { any }
	local l = {}
	for _, o in Gui.grund:GetDescendants() do
		if o:IsA("GuiButton") and string.sub(o.Name, 1, 8) == "Bereich_" and gibt(o) then table.insert(l, o) end
	end
	table.sort(l, function(a, b) return a.AbsolutePosition.Y < b.AbsolutePosition.Y end)
	return l
end
M.genau = true
local da = leiste()
local mist = ""
for _, b in da do
	local bild = b:FindFirstChild("Bild")
	if not bild or #bild:GetChildren() == 0 then mist ..= b.Name .. " ohne Bild; " end
	if b.Text == "" or string.find(b.Text, " ", 1, true) or utf8.len(b.Text) > 11 then mist ..= b.Name .. " „" .. b.Text .. "“; " end
end
pruefe("Höchstens sechs Hauptpunkte, jeder mit gezeichnetem Bild und einem einzigen Wort", #da >= 4 and #da <= 6 and mist == "", #da .. " Punkte; " .. mist)
if #da == 0 then
	print("✗ hauptmenue: Fehler oben (" .. n .. " Prüfungen)")
	error("hauptmenue")
end
local SEITEN = { "spielen", "abstimmung", "arsenal", "skins", "auren", "schuesse", "effekte", "kisten", "kistenkauf", "tagesshop", "pass", "aufgaben", "mehr", "fortschritt", "erfolge", "einstellungen", "code", "steuerung" }
-- immer am selben Platz, immer genau einer leuchtet, und Schließen und Zurück bleiben, wo sie sind
local function platz(o: any): string return string.format("%d,%d,%d,%d", o.AbsolutePosition.X, o.AbsolutePosition.Y, o.AbsoluteSize.X, o.AbsoluteSize.Y) end
for _, g in GROESSEN do
	groesse(g)
	local soll, zu, zurueck, fehler = nil :: string?, nil :: string?, nil :: string?, ""
	for _, s in SEITEN do
		Gui.menu(true, s)
		bilder(0.05)
		local t, rot = {}, 0
		for _, b in leiste() do
			table.insert(t, platz(b))
			if b.BackgroundColor3.R > 0.9 and b.BackgroundColor3.G < 0.5 then rot += 1 end
			if g[1] < 1000 and (b.AbsoluteSize.X < 60 or b.AbsoluteSize.Y < 40) then fehler ..= b.Name .. " zu klein für einen Finger; " end
		end
		local ort = table.concat(t, " ")
		soll = soll or ort
		zu = zu or platz(finde("Zu"))
		if ort ~= soll or rot ~= 1 or platz(finde("Zu")) ~= zu then fehler ..= s .. " (" .. rot .. " leuchten); " end
		local z = finde("Zurueck")
		if z then
			zurueck = zurueck or platz(z)
			if platz(z) ~= zurueck then fehler ..= s .. ": Zurück steht woanders; " end
		end
		local titel = finde("Titel")
		if not titel or titel.Text == "" then fehler ..= s .. " ohne Namen; " end
	end
	pruefe(string.format("%d × %d: Leiste, „×“ und „Zurück“ stehen auf allen %d Seiten am selben Platz; genau ein Hauptpunkt leuchtet; oben steht, wo man ist", g[1], g[2], #SEITEN), fehler == "", string.sub(fehler, 1, 250))
end
groesse(GROESSEN[1])
M.genau = false

-- ---------- 2) Startseite: nur das Wesentliche ----------
Gui.menu(true, "spielen")
bilder(0.4)
local function zaehlen(): (number, number)
	local k, w = 0, 0
	for _, o in Gui.grund:GetDescendants() do
		if not o:IsA("GuiObject") or not gibt(o) or o.Name == "MausFrei" then continue end
		if o:IsA("GuiButton") and o.Active ~= false and o.Selectable ~= false then k += 1 end
		if o.Name == "Losspielen" then w += 1 end
	end
	return k, w
end
local knoepfe, gross = zaehlen()
pruefe("Startseite: genau ein großer Knopf „Spielen“, die eigene Figur mit Level, Coins und Juwelen, genau eine nächste Sache", gross == 1 and finde("Losspielen").Text == "Spielen" and finde("Vorschau") ~= nil and mitText("Level 14") ~= nil and mitText("23.450") ~= nil and mitText("320") ~= nil
	and (finde("Ziel1") and 1 or 0) + (finde("Ziel2") and 1 or 0) + (finde("Ziel3") and 1 or 0) + (finde("Ziel4") and 1 or 0) == 1)
pruefe("Startseite: höchstens zehn Knöpfe auf einmal (früher 21)", knoepfe <= 10, knoepfe)
local function level(): number
	local a = 0
	for _, o in Gui.grund:GetDescendants() do
		if o.ClassName == "TextLabel" and string.find(o.Text or "", "Level 14", 1, true) and gibt(o) then a += 1 end
	end
	return a
end
pruefe("Nichts steht doppelt da: Das Level gibt es auf der Startseite nur einmal", level() == 1, level())

-- ---------- 3) Zahlen nur, wo es etwas abzuholen gibt ----------
local function zahlen(): string
	local t = {}
	for _, b in leiste() do
		local h = b:FindFirstChild("Hinweis")
		if h and h.Visible then table.insert(t, string.sub(b.Name, 9) .. "=" .. h.Text) end
	end
	return table.concat(t, " ")
end
local voll = zahlen()
pruefe("Zahlen an der Leiste: 4 bei Kisten (3 Kisten und das Geschenk), 7 beim Pass, 1 bei Mehr (Daily-Code)", voll == "kisten=4 pass=7 mehr=1", voll)
pruefe("Die eine nächste Sache ist das, was bereitliegt", finde("Ziel3") ~= nil and mitText("Liegt für dich bereit") ~= nil)
profil(LEER)
bilder(0.2)
pruefe("Gibt es nichts abzuholen, steht nirgends eine Zahl; die nächste Sache ist dann eine Aufgabe", zahlen() == "" and finde("Ziel2") ~= nil and finde("Ziel3") == nil, zahlen())
profil(REICH)

-- ---------- 4) Alles in höchstens drei Tipps ----------
-- { was, { Knöpfe … }, was danach zu sehen sein muss (Name oder Funktion) }. Ein Knopf heißt nach seinem Namen, mit „=“ nach seiner Beschriftung.
local function seite(s: string): () -> boolean return function() return Gui.reiter == s end end
local function sendet(...: any): () -> boolean
	local a = { ... }
	return function()
		local l = gesendet[#gesendet]
		if not l then return false end
		for i, x in a do if l[i] ~= x then return false end end
		return true
	end
end
local WEGE: { { any } } = {
	{ "Spielen (abstimmen)", { "Losspielen" }, sendet("stimme") },
	{ "Andere Spielart", { "Startkarte", "Wahl3" }, function() return Gui.modusmenue.offen end },
	{ "Private Runde mit Code", { "Startkarte", "=Mit Code beitreten" }, function() return Gui.modusmenue.offen end },
	{ "Waffen und Meisterschaft", { "Bereich_ausruestung" }, "Gitter" },
	{ "Waffe ansehen", { "Bereich_ausruestung", "Kachel" }, "Vorschau" },
	{ "Skin wechseln", { "Bereich_ausruestung", "Seite_skins", "Kachel" }, "Info" },
	{ "Hüte", { "Bereich_ausruestung", "Seite_huete" }, "Gitter" },
	{ "Auren", { "Bereich_ausruestung", "Seite_auren" }, seite("auren") },
	{ "Schussfarben", { "Bereich_ausruestung", "Seite_schuesse" }, seite("schuesse") },
	{ "Abschuss-Effekte", { "Bereich_ausruestung", "Seite_effekte" }, seite("effekte") },
	{ "Tagesgeschenk abholen", { "Bereich_kisten", "=Abholen" }, sendet("geschenk") },
	{ "Kiste öffnen", { "Bereich_kisten", "=Öffnen" }, sendet("kiste") },
	{ "Glücksleiste", { "Bereich_kisten" }, "Glueck" },
	{ "Sammlung und Sammler-Belohnung", { "Bereich_kisten" }, "SammlerZeile" },
	{ "Kisten kaufen und Chancen", { "Bereich_kisten", "Seite_kistenkauf" }, "Chance_l" },
	{ "Tagesshop", { "Bereich_kisten", "Seite_tagesshop" }, "ShopKopf" },
	{ "Angebote des Tages", { "Bereich_kisten", "Seite_tagesshop" }, function() return mitText("Angebote heute") ~= nil end },
	{ "Blech-Pass", { "Bereich_pass" }, seite("pass") },
	{ "Pass-Belohnungen abholen", { "Bereich_pass", "=Alles abholen" }, sendet("pass") },
	{ "Tages- und Wochenaufgaben", { "Bereich_pass", "Seite_aufgaben" }, function() return mitText("Tagesaufgaben") ~= nil and mitText("Wochenaufgaben") ~= nil end },
	{ "Tages-Serie und nächstes Ziel", { "Bereich_pass", "Seite_aufgaben" }, "EinstiegKarte" },
	{ "Profil: Level-Straße und Zahlen", { "Bereich_mehr", "Mehr_fortschritt" }, "LevelStrasse" },
	{ "Meisterschaft je Spielart und Erfolge", { "Bereich_mehr", "Mehr_erfolge" }, function() return mitText("Meisterschaft je Spielart") ~= nil and mitText("Erfolge – immer") ~= nil end },
	{ "Fähigkeiten nachlesen", { "Bereich_mehr", "Mehr_faehigkeiten" }, "Faehigkeiten" },
	{ "Grafik, Musik, Effekte", { "Bereich_mehr", "Mehr_einstellungen" }, function() return mitText("Grafik: ") ~= nil and mitText("Musik: ") ~= nil and mitText("Effekte: ") ~= nil and mitText("Abschuss-Effekte: ") ~= nil end },
	{ "Minimap: an, Größe, Platz", { "Bereich_mehr", "Mehr_einstellungen" }, "MinimapPlatz" },
	{ "Sprache", { "Bereich_mehr", "Mehr_sprache" }, "Sprachwahl" },
	{ "Code einlösen", { "Bereich_mehr", "Mehr_code" }, function() return mitText("Einlösen") ~= nil end },
	{ "Steuerung und Version", { "Bereich_mehr", "Mehr_steuerung" }, function() return mitText("WASD laufen") ~= nil and mitText("R-") ~= nil end },
}
local fehlt, laengster = "", 0
for _, w in WEGE do
	Gui.menu(false)
	profil(REICH)
	bilder(0.1)
	Gui.menu(true, "spielen")
	bilder(0.3)
	laengster = math.max(laengster, #w[2])
	local weiter = true
	for i, k in w[2] do
		local b
		if string.sub(k, 1, 1) == "=" then
			for _, o in Gui.grund:GetDescendants() do
				if o.ClassName == "TextButton" and o.Text == string.sub(k, 2) and gibt(o) then b = o break end
			end
		else
			b = finde(k)
		end
		if not b then
			fehlt ..= w[1] .. ": kein „" .. k .. "“; "
			weiter = false
			break
		end
		druck(b)
	end
	if weiter then
		local z = w[3]
		if not (if type(z) == "string" then finde(z) ~= nil else z()) then fehlt ..= w[1] .. ": nicht da; " end
	end
	if Gui.faehigkeiten and Gui.faehigkeiten.offen then Gui.faehigkeiten.zu() end
	Gui.sprachwahl.zu()
	Gui.modusmenue.zu()
	if Gui.filmOffen then
		bilder(1)
		Gui.menu(false)
	end
end
pruefe("Jede Funktion des alten Menüs ist da, mit höchstens drei Tipps: " .. #WEGE .. " Wege", fehlt == "" and laengster <= 3, string.sub(fehlt, 1, 500))

-- ---------- 5) Zurück ----------
local function unten(s: string): string return s end
local wege2 = ""
Gui.menu(true, "spielen")
for s, soll in { fortschritt = "mehr", erfolge = "mehr", einstellungen = "mehr", code = "mehr", steuerung = "mehr", abstimmung = "spielen" } do
	halten = nil
	Gui.menu(true, s)
	bilder(0.1)
	local z = finde("Zurueck")
	if Gui.reiter ~= s or not z then wege2 ..= s .. " ohne Zurück; " continue end
	druck(z)
	if Gui.reiter ~= soll or not Gui.menuOffen then wege2 ..= s .. " → " .. Gui.reiter .. "; " end
	Gui.menu(true, s)
	taste(M.Enum.KeyCode.ButtonB)
	if Gui.reiter ~= soll or not Gui.menuOffen then wege2 ..= s .. " mit B → " .. Gui.reiter .. "; " end
end
Gui.menu(true, "mehr")
taste(M.Enum.KeyCode.ButtonB)
pruefe("„Zurück“ und B am Controller führen von jeder Unterseite eine Ebene hinauf; von einem Hauptpunkt aus schließt B das Menü", wege2 == "" and not Gui.menuOffen, wege2)
Gui.menu(true, "spielen")
local reihe = {}
for _ = 1, #leiste() do
	taste(M.Enum.KeyCode.ButtonR1)
	table.insert(reihe, Gui.reiter)
end
taste(M.Enum.KeyCode.ButtonL1)
pruefe("RB und LB blättern am Controller durch die Hauptpunkte, einmal rundherum", table.concat(reihe, " ") == "arsenal kisten pass mehr spielen" and Gui.reiter == "mehr", table.concat(reihe, " "))

-- ---------- 6) Startkarte ----------
local Haupt = geladen["client/Hauptmenue"]
Haupt.modus = nil -- noch nie eine Spielart angetippt
Gui.menu(true, "mehr")
Gui.menu(true, "spielen")
bilder(0.2)
local function modus(): string return finde("Startkarte"):FindFirstChild("Modus").Text end
local vorher = modus()
local s = table.clone(Gui.stand)
s.stimmen, s.meineStimme = { 0, 3, 0, 0, 0, 0, 0 }, nil
halten = s
Gui.standNeu(s)
bilder(0.1)
local bleibt = modus() == vorher
Gui.menu(true, "mehr")
Gui.menu(true, "spielen")
bilder(0.1)
pruefe("Stimmen andere ab, springt die Karte nicht unter dem Finger weg; beim nächsten Öffnen steht ihre Spielart da", bleibt and vorher ~= s.wahl[2].modusName and modus() == s.wahl[2].modusName, vorher .. " " .. tostring(bleibt) .. " " .. modus())
s = table.clone(s)
s.meineStimme = 6
halten = s
Gui.standNeu(s)
bilder(0.1)
local los = finde("Losspielen")
local zahlDavor = #gesendet
druck(los)
pruefe("Nach der eigenen Stimme zeigt die Karte sie, der Knopf ist grün und sagt es; ein zweiter Tipp schickt nichts mehr", modus() == s.wahl[6].modusName and los.Text == "Abgestimmt" and los.BackgroundColor3.G > 0.8 and #gesendet == zahlDavor, modus() .. " " .. los.Text)
halten = nil
bilder(1.5)
-- Im Fenster der Spielart war „Privat“ gewählt: Der große Knopf öffnet dann erst das Fenster (er macht nicht ungefragt einen eigenen Server auf)
Gui.modusmenue.privat = true
Gui.menu(true, "mehr")
Gui.menu(true, "spielen")
bilder(0.2)
local s2 = table.clone(Gui.stand)
s2.meineStimme = nil
halten = s2
Gui.standNeu(s2)
zahlDavor = #gesendet
druck(finde("Losspielen"))
pruefe("War zuletzt „Privat“ gewählt, fragt der große Knopf erst nach", Gui.modusmenue.offen and #gesendet == zahlDavor)
Gui.modusmenue.zu()
Gui.modusmenue.privat = false
halten = nil

-- ---------- 7) Im Match ----------
local s3 = table.clone(Gui.stand)
s3.phase, s3.modus, s3.modusName, s3.karte, s3.modusText, s3.wahl = "spiel", "dm", "Deathmatch", "Atomsiedlung", "Jeder gegen jeden.", nil
halten = s3
Gui.menu(false)
Gui.standNeu(s3)
Gui.menu(true, "spielen")
bilder(0.3)
local zurueck = finde("ZurueckInsMatch")
pruefe("Im Match steht groß „Zurück ins Match“, darunter die Steuerung; die Abstimmung ist weg", zurueck ~= nil and zurueck.AbsoluteSize.Y >= 60 and finde("ZurSteuerung") ~= nil and finde("Losspielen") == nil and finde("Startkarte") == nil and finde("Vorschau") == nil)
if zurueck then druck(zurueck) end
pruefe("Ein Tipp darauf schließt das Menü", not Gui.menuOffen)
halten = nil
bilder(1.5)

-- ---------- 8) Nichts liegt übereinander ----------
local function pruefeSeiten(g: { number }, sprache: string): string
	local aus = ""
	for _, seiteId in if g[1] < 600 then { "spielen", "abstimmung", "kisten", "mehr", "einstellungen", "code" } else SEITEN do -- (kleiner als jedes heutige Handy: nur die wichtigsten)
		Gui.menu(true, seiteId)
		bilder(0.1)
		local rolle = Gui.grund:FindFirstChild("Inhalt", true)
		for _, y in { 0, 220 } do
			rolle.CanvasPosition = M.Vector2.new(0, y)
			local l = Anzeige.maengel(Gui.grund.Parent, function(q: any): boolean
				if q.name == "Hinweis" or q.name == "Neu" then return true end -- Zahlen sitzen mit Absicht auf der Ecke
				local o = q.o
				while o do
					if o == rolle.Parent.Parent then return false end
					o = o.Parent
				end
				return true
			end)
			if #l > 0 then aus ..= seiteId .. ": " .. l[1] .. (if #l > 1 then " (+" .. #l - 1 .. ")" else "") .. "; " end
			if seiteId == "spielen" or seiteId == "mehr" or seiteId == "abstimmung" then break end
		end
	end
	return aus
end
for _, g in GROESSEN do
	groesse(g)
	profil(REICH)
	local l = pruefeSeiten(g, "de")
	pruefe(string.format("%d × %d: Auf %s liegt etwas übereinander", g[1], g[2], if g[1] < 600 then "keiner der wichtigsten Seiten" else "keiner Seite"), l == "", string.sub(l, 1, 700))
	-- die wichtigsten Seiten passen ohne Rollen auf den Bildschirm
	M.genau = true
	local lang = ""
	for _, x in { "spielen", "abstimmung", "mehr" } do
		Gui.menu(true, x)
		bilder(0.1)
		local rolle = Gui.grund:FindFirstChild("Inhalt", true)
		local unten2 = 0
		for _, o in rolle:GetChildren() do
			if o:IsA("GuiObject") and o.Visible ~= false then unten2 = math.max(unten2, o.AbsolutePosition.Y + o.AbsoluteSize.Y) end
		end
		if unten2 > rolle.AbsolutePosition.Y + rolle.AbsoluteSize.Y + 1 then lang ..= string.format("%s %d zu lang; ", x, unten2 - rolle.AbsolutePosition.Y - rolle.AbsoluteSize.Y) end
	end
	M.genau = false
	if g[1] > 600 then pruefe(string.format("%d × %d: Start, Spielart und „Mehr“ passen ganz auf den Bildschirm, ohne zu rollen", g[1], g[2]), lang == "", lang) end
end
-- lange Sprachen: Die Wörter der Leiste bleiben lesbar
local lesbar = ""
groesse({ 667, 375 })
for _, sp in { "ru", "fr", "vi", "de" } do
	Gui.sprache(sp)
	Gui.menu(true, "mehr")
	bilder(0.3)
	M.genau = true
	for _, b in leiste() do
		local pad = b:FindFirstChildOfClass("UIPadding")
		local gr = Anzeige.schrift(b, b.AbsoluteSize.X - pad.PaddingLeft.Offset - pad.PaddingRight.Offset, b.AbsoluteSize.Y - pad.PaddingTop.Offset - pad.PaddingBottom.Offset, 1)
		if gr < 8.5 then lesbar ..= sp .. " „" .. b.Text .. "“ " .. gr .. "; " end
	end
	M.genau = false
end
pruefe("Auch auf Russisch, Französisch und Vietnamesisch passen die Wörter der Leiste am kleinen Handy", lesbar == "", lesbar)
Gui.sprache("auto")

-- Englisch: Auf keiner Seite bleibt ein deutsches Wort stehen. Englisch wird Wendung für Wendung ersetzt („Maus zielen“ → „Mouse zielen“);
-- übrig ist ein Wort, das aus dem deutschen Text stammt und in keiner einzigen englischen Übersetzung vorkommt
do
	local wortschatz: { [string]: boolean } = {}
	for _, en in geladen["shared/SprachDaten"].EN do
		for w in string.gmatch(en, "[%a\128-\255]+") do wortschatz[string.lower(w)] = true end
	end
	local rest, verdacht, gesehen, zahlEn = {}, {}, {}, 0
	local function lesen(wo: string)
		for _, o in Gui.grund:GetDescendants() do
			if (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and not rawget(o, "_weg") and not o:GetAttribute("Fest") and o.Text ~= "" and not gesehen[o.Text] then
				gesehen[o.Text] = true
				zahlEn += 1
				local de = o:GetAttribute("TextDe")
				for w in string.gmatch((string.gsub(o.Text, "<[^>]*>", "")), "[%a\128-\255]+") do
					if #w >= 3 and de and string.find(de, w, 1, true) and not wortschatz[string.lower(w)] then table.insert(verdacht, { wo = wo, text = o.Text, de = de, wort = w }) end
				end
			end
		end
	end
	for _, art in { "tastatur", "touch", "pad" } do
		local echt = Gui.eingabe
		Gui.eingabe = function(): any return art end
		for _, x in if art == "tastatur" then SEITEN else { "steuerung" } do
			Gui.sprache("en")
			Gui.menu(true, x)
			bilder(0.2)
			lesen(x .. " " .. art)
		end
		Gui.eingabe = echt
	end
	-- Namen heißen überall gleich (Obsidian, Desert Eagle): Lässt auch Französisch das Wort stehen, ist es einer
	local Spr = geladen["shared/Sprache"]
	Gui.sprache("fr")
	for _, v in verdacht do
		-- diese vier schreibt man auf Englisch genauso
		if not table.find({ "Obsidian", "Zebra", "Tiger", "Propeller" }, v.text) and not string.find(Spr.t(v.de), v.wort, 1, true) then table.insert(rest, v.wo .. " „" .. v.text .. "“") end
	end
	Gui.sprache("auto")
	pruefe("Englisch: Auf keiner Seite bleibt ein deutscher Text stehen", #rest == 0 and zahlEn > 200, zahlEn .. " Texte, " .. #rest .. " deutsch: " .. table.concat(rest, ", ", 1, math.min(#rest, 25)))
end

-- ---------- 9) Aufräumen ----------
groesse(GROESSEN[1])
local function rund(): number
	for _, x in SEITEN do
		Gui.menu(true, x)
		bilder(0.1)
	end
	Gui.menu(true, "spielen")
	bilder(0.3)
	return #Gui.grund:GetDescendants()
end
local a = rund()
for _ = 1, 4 do rund() end
local b = rund()
pruefe("Fünfmal durch alle Seiten: Es bleibt nichts übrig", a == b, a .. " → " .. b)
-- Fremde sehen kein Besitzer-Feld
Gui.menu(true, "mehr")
bilder(0.2)
local fremd = finde("Mehr_besitzer")
profil({ besitzer = true })
Gui.menu(true, "mehr")
bilder(0.2)
local eigen = finde("Mehr_besitzer")
if eigen then druck(eigen) end
pruefe("Das Besitzer-Menü steht unter „Mehr“, aber nur beim Besitzer", fremd == nil and eigen ~= nil and Gui.reiter == "besitzer" and finde("BesitzerKopf") ~= nil)
pruefe("Keine Fehler, nichts Verbotenes", #M.fehler == 0 and #M.verboten == 0, tostring(M.fehler[1] or M.verboten[1]))
print(if ok then "✓ hauptmenue: " .. n .. " Prüfungen" else "✗ hauptmenue: Fehler oben (" .. n .. " Prüfungen)")
if not ok then error("hauptmenue") end
