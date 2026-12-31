-- ===== Zombies: Kaufhinweis, Granatentaste und Anzeige auf dem Bildschirm (siehe tests/zmorte.sh) =====
M.lauf(0.5)
local Gui, Zo, Wu, HudC, Zb = geladen["client/Gui"], nil, nil, nil, nil
skript("client/Main", cl)
Gui, Zo, Wu, HudC, Zb = geladen["client/Gui"], geladen["client/ZmOrte"], geladen["client/Wurf"], geladen["client/Hud"], geladen["client/Zmbild"]
ZZ.runde = 3
Zm.zustand.werte = Wel.werte(3, 3)
ruhe()
M.lauf(1.5)
local UIS = game:GetService("UserInputService")
local K, T = M.Enum.KeyCode, M.Enum.UserInputType
local pg = A:FindFirstChild("PlayerGui")
local function warte(sek: number) M.lauf(sek) ruhe() end
local function taste(k: any, art: any?) UIS.InputBegan:Fire({ UserInputType = art or T.Keyboard, KeyCode = k, Position = { X = 0, Y = 0 } }, false) end
local function los(k: any, art: any?) UIS.InputEnded:Fire({ UserInputType = art or T.Keyboard, KeyCode = k, Position = { X = 0, Y = 0 } }, false) end
local gesendet: { any } = {}
do
	local alt = M.meta.METH.FireServer
	M.meta.METH.FireServer = function(self: any, ...)
		if self.Name == "Aktion" and (...) ~= "zmHalten" then table.insert(gesendet, { ... }) end -- „zmHalten“ (Arm heben, nur ein Bild) prüft tests/wurf.sh
		return alt(self, ...)
	end
end
local function letzteAktion(was: string): any
	for i = #gesendet, 1, -1 do if gesendet[i][1] == was then return gesendet[i] end end
	return nil
end
local g = pg:FindFirstChild("Zmorte")
pruefe("Die Anzeige steht, sobald das Zombie-Match läuft", g ~= nil and g.Enabled and g.AutoLocalize == false, Gui.stand and Gui.stand.modus)
local hinweis = g:FindFirstChild("Kaufhinweis")
local function text(n: string): string return hinweis:FindFirstChild(n, true).Text end
local k = kampf(A)
local function vor(p: any): any
	if p.art == "falle" then return p.kauf + V3.new(-2.5, 0, -2.5) end
	if p.art == "geschuetz" then return p.pos + W.vorn(p.blick) * 3.4 end
	return p.kauf + W.vorn(p.blick) * 0.5
end
local function hin(p: any)
	steh(A, vor(p))
	warte(0.4)
end

-- ---------- 0) Schnellbahn: Fahrplan ----------
do
	k.punkte = 5000
	Zk.zustand.strom = true
	local ZB = holen("server/ZmBau")
	for _, id in { "treppe", "bahn", "keller" } do ZB.oeffnen(id) end
	local b = nil
	for _, p in Zo.plaetze do if p.art == "bahn" and p.raum == "halle" then b = p end end
	steh(A, b.pos)
	warte(1.4)
	taste(K.E) warte(0.3)
	local fp = pg:FindFirstChild("Fahrplan")
	local offen, zu, hier, ersteOffen = 0, 0, 0, nil
	if fp then
		for i = 1, 9 do
			local h = fp:FindFirstChild("Halt" .. i, true)
			if not h then continue end
			local t = h.Lage.Text
			if t == "Fahren" then offen += 1 ersteOffen = ersteOffen or i elseif t == "Du bist hier" then hier += 1 else zu += 1 end
		end
	end
	pruefe("Fahrplan: E an der Station zeigt alle sechs Stationen, eine davon „Du bist hier“, offene und zugesperrte", fp ~= nil and fp.AutoLocalize == false and offen >= 1 and hier == 1 and zu >= 1 and offen + hier + zu == 6, offen .. "/" .. hier .. "/" .. zu)
	pruefe("Fahrplan: Es ist noch nichts gekauft und nichts gefahren", letzteAktion("zmOrt") == nil and k.punkte == 5000)
	taste(K.E) warte(0.2)
	pruefe("Fahrplan: noch einmal E schließt ihn", pg:FindFirstChild("Fahrplan") == nil)
	taste(K.E) warte(0.2)
	steh(A, b.pos + V3.new(16, 0, 0)) warte(0.5)
	pruefe("Fahrplan: Wer weggeht, dem geht er zu", pg:FindFirstChild("Fahrplan") == nil)
	steh(A, b.pos) warte(0.5)
	taste(K.E) warte(0.2)
	if ersteOffen then taste(({ K.One, K.Two, K.Three, K.Four, K.Five, K.Six })[ersteOffen]) end
	warte(1.8)
	local a = letzteAktion("zmOrt")
	pruefe("Fahrplan: Die Zifferntaste fährt dorthin", a ~= nil and string.match(tostring(a[2]), "^fahrt:" .. b.nr .. "_%d+$") ~= nil and k.punkte == 5000 - W.BAHN.preis and pg:FindFirstChild("Fahrplan") == nil, a and a[2])
	k.zm.kaeufe, k.zm.bahnAb = {}, 0
	Zk.zustand.strom = false
end

-- ---------- 1) Kaufhinweis ----------
local fern = V3.new(0, 0, 0)
for x = -20, 20, 5 do -- eine Stelle, an der es nichts gibt
	steh(A, V3.new(x, 0, 0))
	if not Zo.suchen() then fern = V3.new(x, 0, 0) break end
end
warte(0.4)
pruefe("Ohne etwas in der Nähe gibt es keinen Hinweis", not hinweis.Visible)
k.punkte = 5000
Zk.zustand.strom = true
warte(1.2)
local alle, arm = {}, {}
local gleich = true
for _, p in Zo.plaetze do
	hin(p)
	local f = Zo.jetzt()
	if not f or f.id ~= W.platzId(p.nr) then
		if p.ware ~= "" then table.insert(arm, p.nr .. ":" .. p.art .. (if f then "→" .. f.id else "")) end
	else
		alle[p.art] = true
		if text("Name") == "" or #text("Wirkung") < 4 then gleich = false end
		if f.a.preis > 0 and string.gsub(text("Preis"), "%.", "") ~= f.a.preis .. " Punkte" then gleich = false end
	end
end
pruefe("Vor jedem Platz der Karte steht der passende Hinweis", #arm == 0, table.concat(arm, " "))
pruefe("Jeder Hinweis hat Name, Preis und einen Satz", gleich)
do
	local w = platz("waffe")
	hin(w)
	k.punkte = 5000
	warte(1.2)
	local vorher = k.punkte
	local f = Zo.jetzt()
	taste(K.E)
	warte(1.2)
	pruefe("Taste E kauft, was im Hinweis steht, zu genau diesem Preis", letzteAktion("zmOrt") and letzteAktion("zmOrt")[2] == W.platzId(w.nr) and k.punkte == vorher - f.a.preis, vorher .. " → " .. k.punkte)
	local bereit0 = letzteAktion("zmBereit")
	pruefe("Vor einem Ort heißt E nicht zugleich „Bereit“", bereit0 == nil)
	k.punkte = 0
	warte(1.2)
	local rot = hinweis:FindFirstChild("Preis", true).TextColor3
	k.punkte = 5000
	warte(1.2)
	pruefe("Zu wenig Punkte: Der Preis wird rot", rot.G < 0.6 and hinweis:FindFirstChild("Preis", true).TextColor3.G > 0.7)
end
do
	local a = platz("automat")
	Zk.zustand.strom = false
	hin(a)
	warte(1.1)
	pruefe("Ohne Strom steht am Automaten, was fehlt", string.find(text("Wirkung"), "Strom") ~= nil, text("Wirkung"))
	local n = #gesendet
	taste(K.E)
	pruefe("Ein Druck darauf schickt nichts an den Server", #gesendet == n)
	Zk.zustand.strom = true
	warte(1.1)
	k.punkte = 9000
	taste(K.E)
	warte(1.3)
	local l = g:FindFirstChild("Perks")
	pruefe("Gekaufter Perk steht mit Bild in der Leiste, daneben die freien Plätze", l:FindFirstChild("Perk_" .. a.ware) and l:FindFirstChild("Perk_" .. a.ware):FindFirstChild("Bild") and #l:GetChildren() == 5, #l:GetChildren())
end
do
	local t = ZK.TUEREN[1]
	local gefunden = false
	for _, off in { V3.new(3, 0, 0), V3.new(-3, 0, 0), V3.new(0, 0, 3), V3.new(0, 0, -3) } do
		steh(A, t.pos + off)
		warte(0.3)
		local f = Zo.jetzt()
		if f and f.id == W.tuerId(t.id) then gefunden = true break end
	end
	pruefe("Vor einer Tür nennt der Hinweis den Raum und den Preis", gefunden and string.gsub(text("Preis"), "%.", "") == t.preis .. " Punkte", text("Name") .. " · " .. text("Wirkung"))
	k.punkte = 9000
	taste(K.E)
	warte(1.2)
	local f = Zo.jetzt()
	pruefe("Ist sie offen, ist der Hinweis weg", not f or f.id ~= W.tuerId(t.id))
end
do
	local kiste: any = nil
	for _, p in Zo.plaetze do if p.art == "kiste" and Zk.stand(A).kiste and Zk.stand(A).kiste.nr == p.nr then kiste = p end end
	hin(kiste)
	warte(1.1)
	local tafel = Karten.ordner:FindFirstChild("ZmMoebel"):FindFirstChild("Zufallskiste"):FindFirstChild("Schild"):FindFirstChild("Text")
	local pr, zeilen, unlesbar = 0, 0, 0
	for _, o in tafel:GetDescendants() do
		if o.Name == "Chance" then
			pr += tonumber(string.match(o.Text, "%d+")) or 0
			zeilen += 1
			if #o.Parent:FindFirstChild("Waffe").Text < 2 then unlesbar += 1 end
		end
	end
	pruefe("Auf der Tafel über der Zufallskiste stehen alle Waffen mit ihrer Chance (zusammen 100 %)", pr == 100 and zeilen == #W.CHANCEN and unlesbar == 0 and hinweis:FindFirstChild("Chancen") == nil, pr .. " % in " .. zeilen .. " Zeilen")
	k.punkte = 5000
	taste(K.E)
	warte(0.5)
	pruefe("Während sie dreht, schwebt eine Waffe darüber", workspace:FindFirstChild("Effekte") and workspace.Effekte:FindFirstChild("Kistenwaffe") ~= nil)
	warte(W.KISTE.dreht + 0.4)
	pruefe("Danach bietet der Hinweis genau diese Waffe zum Nehmen an", Zo.jetzt() and Zo.jetzt().a.n == D.WAFFEN[Zk.stand(A).kiste.wi or 1].n and text("Preis") == "Kostenlos", text("Name"))
	taste(K.E)
	warte(1)
end
Gui.menu(true, "spielen")
M.lauf(0.3)
pruefe("Ist das Menü offen, ist der Hinweis weg", not hinweis.Visible)
Gui.menu(false)

-- ---------- 2) Granate ----------
steh(A, fern)
k.zm.art, k.zm.n = "splitter", 3
warte(1.3)
local kasten = g:FindFirstChild("Granaten")
pruefe("PC: Vorrat und Taste stehen neben der Munition", kasten.Visible and kasten:FindFirstChild("Zahl").Text == "3" and kasten:FindFirstChild("Taste").Text == "G" and kasten:FindFirstChild("Kasten"):FindFirstChild("Bild") ~= nil)
workspace.CurrentCamera.CFrame = M.CFrame.lookAt(k.wurzel.Position + V3.new(0, 1.5, 0), k.wurzel.Position + V3.new(4, 2, 10))
taste(K.G)
M.lauf(0.2)
local fx = workspace:FindFirstChild("Effekte") or workspace
M.lauf(0.3) -- ausholen
local sicht = holen("client/Wurfziel").zahlen()
local kreis = fx:FindFirstChild("Wurfkreis")
pruefe("Halten zeigt den Bogen und den Kreis am Ziel", Wu.zielt and sicht >= 1 and kreis and kreis.Position.Y > -100, sicht)
pruefe("Solange gehalten wird, fliegt noch nichts", letzteAktion("zmWurf") == nil)
local ziel = Wu.bahn()
los(K.G)
M.lauf(0.35)
local wurf = letzteAktion("zmWurf")
local e = effekt("zmGranate")
pruefe("Loslassen wirft: Nur die Richtung geht an den Server", wurf ~= nil and #wurf == 2 and wurf[2].Y ~= nil, wurf and typeof(wurf[2]) .. " " .. #wurf)
pruefe("Die Granate landet dort, wo der Bogen es zeigte", e ~= nil and (e.punkte[#e.punkte] - ziel[#ziel]).Magnitude < 1.5, e and (e.punkte[#e.punkte] - ziel[#ziel]).Magnitude)
pruefe("Man sieht sie fliegen, der Bogen ist weg", Wu.zahlen() == 1 and kreis.Position.Y < -100)
warte(3)
pruefe("Nach dem Knall ist sie weg, der Vorrat stimmt", Wu.zahlen() == 0 and kasten:FindFirstChild("Zahl").Text == "2", kasten:FindFirstChild("Zahl").Text)
k.zm.n = 0
warte(1.2)
local m0 = #gesendet
taste(K.G)
M.lauf(0.2)
los(K.G)
pruefe("Ohne Vorrat passiert nichts", #gesendet == m0 and not Wu.zielt)
k.zm.n = 4
warte(1.2)
taste(K.G)
M.lauf(0.1)
Gui.menu(true, "spielen")
M.lauf(0.2)
Gui.menu(false)
M.lauf(0.1)
los(K.G)
pruefe("Geht beim Zielen das Menü auf, wird nicht geworfen", #gesendet == m0 and not Wu.zielt)
-- PC: Fenster gewechselt, während G unten ist – sonst zielte man danach ohne Taste weiter, und der nächste Druck auf G täte nichts
taste(K.G)
M.lauf(0.1)
local vorWechsel = Wu.zielt
UIS.WindowFocusReleased:Fire()
M.lauf(0.1)
local nachWechsel = Wu.zielt
taste(K.G)
M.lauf(0.1)
local neuGezielt = Wu.zielt
Wu.abbrechen()
pruefe("PC: Wechselt man beim Zielen das Fenster, bleibt die Granate in der Hand, und G geht danach wieder", vorWechsel and not nachWechsel and neuGezielt and #gesendet == m0)
UIS.WindowFocused:Fire()
-- Jede Taste tut in Zombies genau eins: F aus den anderen Spielarten tut hier nichts, Steuerkreuz rechts öffnet und schließt nur die große Minimap (dort wechseln L1 und R1 die Etage)
do
	local vor = #gesendet
	local Mk = geladen["client/Minikarte"]
	local karteAuf = {}
	for _, t in { K.F, K.DPadRight, K.DPadRight } do
		taste(t)
		M.lauf(0.05)
		los(t)
		table.insert(karteAuf, tostring(Mk.gross))
	end
	local still = table.concat(karteAuf, " ") == "false true false" and #gesendet == vor and not Gui.menuOffen and not Wu.zielt
	taste(K.DPadDown, T.Gamepad1)
	M.lauf(0.1)
	local pad = Gui.menuOffen
	taste(K.B)
	M.lauf(0.1)
	pruefe("Tasten: F, B und Steuerkreuz unten tun in Zombies nichts, Steuerkreuz rechts öffnet und schließt die große Minimap, einen Laden im Menü gibt es nicht mehr", still and not pad and not Gui.menuOffen and #gesendet == vor)
	taste(K.ButtonR1, T.Gamepad1)
	M.lauf(0.1)
	local zielt = Wu.zielt
	Wu.abbrechen()
	pruefe("Tasten: R1 zielt mit der Granate, sonst passiert dabei nichts", zielt and #gesendet == vor)
end
for _, art in { "kaelte", "brand", "magnet" } do
	k.zm.art, k.zm.n = art, 4
	warte(1.2)
	taste(K.G)
	M.lauf(0.1)
	los(K.G)
	warte(2.2)
end
local _, zeit0 = Wu.zahlen()
warte(12)
local _, zeit1 = Wu.zahlen()
pruefe("Eiszacken und Magnet verschwinden wieder", zeit0 > 0 and zeit1 == 0, zeit0 .. " → " .. zeit1)

-- ---------- 3) Eis, Extras, Stationen ----------
do
	local z = zombie(fern + V3.new(6, 0, 6))
	Gr.frieren(z, 2)
	warte(0.5)
	local h: any = nil
	for _, p in fx:GetChildren() do if p.Name == "Eishuelle" and p.Position.Y > -100 then h = p end end
	pruefe("Ein eingefrorener Zombie steckt sichtbar in Eis", h ~= nil and (h.Position - z.wurzel.Position).Magnitude < 1)
	warte(2.4)
	local weg2 = h == nil or h.Position.Y < -100
	pruefe("Taut er auf, ist die Hülle weg", weg2)
	weg()
	Zk.extraHin("doppelt", fern + V3.new(12, 1, 0))
	warte(0.4)
	pruefe("Ein Extra liegt sichtbar mit Namen am Boden", fx:FindFirstChild("Extra") ~= nil and g:FindFirstChild("Schild") ~= nil)
	steh(A, fern + V3.new(12, 0, 0))
	warte(1.4)
	pruefe("Aufgesammelt: Es ist weg und läuft als Zeit in der Anzeige", fx:FindFirstChild("Extra") == nil and g:FindFirstChild("Schild") == nil and g:FindFirstChild("Extras"):FindFirstChild("Extra_doppelt") ~= nil)
end
do
	local m = Karten.ordner:FindFirstChild("ZmMoebel")
	local a: any, d: any = nil, nil
	for _, p in Zo.plaetze do
		if p.art ~= "automat" then continue end
		for _, x in m:FindFirstChild("Platz" .. p.nr):GetDescendants() do if x.Name == "Dreher" then a, d = p, x end end
	end
	hin(a)
	warte(1)
	workspace.CurrentCamera.CFrame = M.CFrame.new(k.wurzel.Position)
	local t: any = nil
	for _, x in if d then d:GetDescendants() else {} do if x:IsA("BasePart") then t = x end end
	local v = t and t.CFrame
	M.lauf(0.4)
	local steht = 0
	pruefe("Der Automat bewegt sich, wenn man davorsteht", t ~= nil and v ~= t.CFrame)
	workspace.CurrentCamera.CFrame = M.CFrame.new(V3.new(0, 300, 0))
	M.lauf(0.2)
	v = t and t.CFrame
	M.lauf(0.4)
	pruefe("Aus der Ferne steht er still (spart Rechenzeit)", t ~= nil and v == t.CFrame, steht)
	local w = platz("waffe")
	workspace.CurrentCamera.CFrame = M.CFrame.new(w.pos + V3.new(0, 5, 0))
	M.lauf(0.8)
	local n = 0
	for _, x in fx:GetChildren() do if x.Name == "Wandwaffe" then n += 1 end end
	workspace.CurrentCamera.CFrame = M.CFrame.new(V3.new(0, 300, 0))
	M.lauf(0.8)
	pruefe("An der Wand hängt die echte Waffe, aber nur in der Nähe", n >= 1 and fx:FindFirstChild("Wandwaffe") == nil, n)
end

-- ---------- 4) Handy: Orte der Knöpfe ----------
Gui.touchKnoepfe({ feuer = function() end, ziehen = function() end, zielen = function() end, laden = function() end, ducken = function() end, sprint = function() return true end, tafel = function() end, menue = function() end, basis = function() end,
	nutzen = function() end, granate = function(an: boolean) table.insert(gesendet, { if an then "halten" else "lassen" }) end })
Zo.granatenKnopf = HudC.teile.granate
k.zm.art, k.zm.n = "kaelte", 3
local alt = Zo.eingabe
Zo.eingabe = function() return "touch" end
warte(1.4)
local kn = HudC.teile.granate
pruefe("Handy: Der Knopf zeigt Bild und Zahl der eigenen Granaten", kn.Visible and kn:FindFirstChild("Bild") ~= nil and kn:FindFirstChild("Zahl") and kn:FindFirstChild("Zahl").Text == "3")
pruefe("Handy: Der Kasten für PC ist weg", not kasten.Visible)
do
	local finger = { UserInputType = T.Touch, KeyCode = K.Unknown, Position = { X = 10, Y = 10 } }
	kn.InputBegan:Fire(finger)
	local a = gesendet[#gesendet][1]
	UIS.InputEnded:Fire(finger, false)
	pruefe("Handy: Drücken zielt, Loslassen wirft – auch neben dem Knopf", a == "halten" and gesendet[#gesendet][1] == "lassen")
end
local w = platz("waffe")
hin(w)
warte(1)
pruefe("Handy: NUTZEN steht nur da, wo es etwas gibt", HudC.teile.nutzen.Visible)
steh(A, fern)
warte(1.2)
pruefe("Handy: … und verschwindet wieder", not HudC.teile.nutzen.Visible)
local maengel = {}
local function eck(o: any, b: number, h: number): { number }
	local bw, hh = o.Size.X.Scale * b + o.Size.X.Offset, o.Size.Y.Scale * h + o.Size.Y.Offset
	local x, y = o.Position.X.Scale * b + o.Position.X.Offset - o.AnchorPoint.X * bw, o.Position.Y.Scale * h + o.Position.Y.Offset - o.AnchorPoint.Y * hh
	return { x, y, x + bw, y + hh }
end
for _, gr in { { 568, 320, true }, { 640, 360, true }, { 667, 375, true }, { 812, 375, true }, { 844, 390, true }, { 1024, 768, true }, { 768, 1024, true }, { 700, 460, false }, { 810, 444, false }, { 1280, 720, false }, { 1920, 1080, false } } do
	local b, h, touch = gr[1] :: number, gr[2] :: number, gr[3] :: boolean
	HudC.anordnen(b, h, touch)
	do
		Zo.anordnen(b, h, touch)
		local neu: { [string]: { number } } = { Kaufhinweis = eck(hinweis, b, h), Perks = eck(g:FindFirstChild("Perks"), b, h), Extras = eck(g:FindFirstChild("Extras"), b, h) }
		neu.Extras[3] = neu.Extras[3]
		if touch then neu.granate = eck(kn, b, h) else neu.Granaten = eck(kasten, b, h) end
		local da: { [string]: { number } } = {}
		for _, n in if touch then { "leben", "muni", "band", "schrott", "feuer", "zielen", "laden", "ducken", "sprint", "nutzen", "menue", "tafel", "basis" } else { "leben", "muni", "band", "schrott" } do da[n] = eck(HudC.teile[n], b, h) end
		if touch then
			local kl = math.min(b, h) <= 500
			da.sprung = if kl then { b - 95, h - 90, b - 25, h - 20 } else { b - 170, h - 210, b - 50, h - 90 }
			da.zmkarte = { b / 2 - math.min(440, b - 16) / 2, 68, b / 2 + math.min(440, b - 16) / 2, 116 }
		end
		for n, x in neu do
			if x[1] < 0 or x[2] < 0 or x[3] > b or x[4] > h then table.insert(maengel, b .. "×" .. h .. ": " .. n .. " ragt hinaus") end
			if n == "granate" and x[3] - x[1] < 44 then table.insert(maengel, "Knopf zu klein") end
			for m, y in neu do if n < m and x[1] < y[3] and y[1] < x[3] and x[2] < y[4] and y[2] < x[4] then table.insert(maengel, b .. "×" .. h .. ": " .. n .. " auf " .. m) end end
			for m, y in da do if x[1] < y[3] and y[1] < x[3] and x[2] < y[4] and y[2] < x[4] then table.insert(maengel, b .. "×" .. h .. ": " .. n .. " auf " .. m) end end
		end
	end
end
pruefe("Elf Bildgrößen (ab 568×320): Hinweis, Perks, Extras und Granatenknopf verdecken nichts und ragen nirgends hinaus", #maengel == 0, table.concat(maengel, " | "))
Zo.eingabe = alt

-- ---------- 5) Sprachen ----------
do
	local S = holen("shared/Sprache")
	local texte: { [string]: boolean } = {}
	local function rein(t: any) if type(t) == "string" and t ~= "" then texte[t] = true end end
	for _, strom in { true, false } do
		for _, voll in { true, false } do
			local z = { strom = strom, halb = false, runde = 5, wi = if voll then W.nummer("ak47") else 1, stufen = if voll then { kraft = 99, magazin = 99, panzer = 99 } else {}, perks = {}, plaetze = 4, chanceN = 0, art = "splitter", n = if voll then 4 else 1, heil = voll, bahnWarte = if voll then 5 else 0 }
			if voll then for i = 1, 4 do z.perks[W.PERKS[i].id] = true end end
			for _, p in Zo.plaetze do
				for _, lage in { "", "an", "ruht", "besetzt", "leer", "zu" } do
					local a = W.angebot(p.art, p.ware, z, if lage == "" then nil else lage)
					rein(a.n) rein(a.d) rein(a.grund)
					if p.art == "automat" then rein(a.n .. ": " .. a.d) end
					rein(a.n .. " gekauft.")
				end
			end
			for _, t in ZK.TUEREN do
				local a = W.tuer(t, z, ZK, t.von)
				rein(a.n) rein(a.d) rein(a.grund)
			end
		end
	end
	for _, e in W.EXTRAS do rein(e.n) end
	for _, r in ZK.RAEUME do rein(r.n) rein("Schnellbahn: " .. r.n) rein("Die Zufallskiste ist umgezogen: " .. r.n) rein("Rosti hat den Weg geöffnet: " .. r.n) end
	for _, t in { "Hilf auf und bleib daneben stehen", "Nimm die Waffe, bevor die Kiste zugeht", "Aufhelfen", "Kostenlos", "1.500 Punkte", "GRANATE", "Rosti hat dir aufgeholfen.", "Aufgeholfen: Rosti", "Dein Zweiter Kern ist angesprungen.",
		"Du bekommst deine Punkte für die Kiste zurück.", "Diese Waffe hast du schon. Du bekommst deine Punkte zurück.", "Zu weit weg von der Bahn. Es kostet nichts.", "Zu weit weg. Bleib beim Aufhelfen daneben stehen.",
		"Du hast jetzt einen Perk-Platz mehr.", "Der Strom ist an! Automaten, Fallen, Schmiede und Schnellbahn laufen.", "Während der Welle kaufst du an den Orten auf der Karte.",
		"Treffer geben 10 Punkte, Abschüsse 30 (Kopfschuss 50). Alles hier gilt nur in diesem Match.", "Perks, Granaten, Fallen und die Zufallskiste stehen auf der Karte. Während der Welle kaufst du nur dort." } do rein(t) end
	S.nameMerken("Rosti")
	local GLEICH = { Rosti = true, Glock = true, Zombies = true, Perks = true, Tunnel = true, Labor = true, ["Perk"] = true, Uzi = true, Blaster = true, Desert = true, Eagle = true, Granate = false, Archiv = true, Extras = true }
	local n, offen = 0, {}
	for _ in texte do n += 1 end
	for _, l in S.LISTE do
		if l.code == "de" then continue end
		S.setzen(l.code)
		for t in texte do
			local aus, lose = S.untersuchen(t)
			local rest = false -- Englisch ersetzt nur Wendungen und meldet nichts: Dort darf kein deutsches Wort stehen bleiben
			if l.code == "en" then
				for w in string.gmatch(t, "[%aäöüßÄÖÜ-]+") do if #w >= 4 and not GLEICH[w] then for v in string.gmatch(aus, "[%aäöüßÄÖÜ-]+") do if v == w then rest = true end end end end
			end
			if #lose > 0 or aus == "" or rest or (l.code ~= "en" and aus == t and #t > 12) then table.insert(offen, l.code .. ": " .. t .. " → " .. aus) end
		end
	end
	S.setzen("es")
	local _, probe = S.untersuchen("Diesen Satz kennt niemand hier")
	S.setzen("fr")
	pruefe("Die Sprachtabellen sind wirklich geladen", #probe > 0 and S.t("Kraftwerk") == "Centrale", S.t("Kraftwerk"))
	S.setzen("de")
	pruefe("Alle " .. n .. " Texte der Orte, Räume und Meldungen gibt es in allen Sprachen", #offen == 0, if #offen > 0 then #offen .. ": " .. table.concat(offen, " | ", 1, math.min(12, #offen)) else (#S.LISTE - 1) .. " Sprachen neben Deutsch")
end

-- ---------- Handy: Das Loslassen der Granatentaste geht verloren (Anruf, App gewechselt, Roblox-Menü) ----------
do
	local GS = game:GetService("GuiService")
	local an, geworfen = false, 0
	local function nichts() end
	Gui.touchKnoepfe({ feuer = nichts, ziehen = nichts, zielen = nichts, laden = nichts, ducken = nichts, sprint = function() return false end, tafel = nichts, menue = nichts, basis = nichts, nutzen = nichts,
		granate = function(ja: boolean, abbruch: boolean?)
			if an and not ja and not abbruch then geworfen += 1 end
			an = ja
		end })
	local kn = HudC.teile.granate
	local function finger() return { UserInputType = T.Touch, KeyCode = K.Unknown, Position = V3.new(700, 300, 0) } end
	local info = {}
	for i, weg in { GS.MenuOpened, UIS.WindowFocusReleased } do
		kn.InputBegan:Fire(finger())
		local gedrueckt = an
		weg:Fire()
		info[i] = gedrueckt and not an
	end
	kn.InputBegan:Fire(finger()) -- ohne jedes Zeichen verloren
	local neu = finger()
	kn.InputBegan:Fire(neu)
	local wieder = an
	UIS.InputEnded:Fire(neu, false)
	pruefe("Handy: Geht das Loslassen von GRANATE verloren, wird nicht geworfen, und der Knopf reagiert auf den nächsten Finger", info[1] and info[2] and wieder and not an and geworfen == 1, tostring(info[1]) .. " " .. tostring(info[2]) .. " " .. tostring(wieder) .. " " .. geworfen)
end

-- ---------- 6) Ende ----------
ZZ.phase = "ende"
Zo.stand({ modus = "dm", phase = "spiel", tafel = {} })
M.lauf(0.6)
pruefe("Außerhalb von Zombies ist alles weg", not g.Enabled and fx:FindFirstChild("Wandwaffe") == nil and Zo.suchen() == nil and not Zo.druck())
local cf = {}
for _, f in M.fehler or {} do table.insert(cf, tostring(f)) end
pruefe("Kein Fehler im Spieler-Teil", #cf == 0, cf[1])
print(string.format("zmorte: %d gut, %d schlecht", gut, schlecht))
if schlecht > 0 then error("zmorte: " .. schlecht .. " Prüfungen schlugen fehl", 0) end
