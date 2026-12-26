--!strict
-- Laden-Seite im Menü: alles, was es gegen Robux gibt (Verkauf.luau). Ist dort nichts eingeschaltet, gibt es weder Reiter noch Seite.
-- Sie geht nie von selbst auf. Im laufenden Kampf und solange man ausgeschieden ist, sind Reiter und Seite weg.
-- Links steht der eigene Roboter mit den Teilen des gewählten Artikels, rechts je Artikel eine Karte: Inhalt mit Bildern, was man davon schon hat,
-- der Preis von Roblox. Kauf und Besitz prüft allein der Server; hier wird nichts freigeschaltet.
local RS = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local Verkauf = require(RS.Shared.Verkauf)
local Kaufteile = require(RS.Shared.Kaufteile)
local Buehne = require(script.Parent.Buehne)
local Glas = require(script.Parent.Glas)
local Kauffenster = require(script.Parent.Kauffenster)
local Kaufbild = require(script.Parent.Kaufbild)
local W = require(script.Parent.Werk)
local neu = W.neu
local AN = Color3.fromRGB(64, 214, 190) -- Farbe der Kaufteile (Werk.seltenFarbe "k")

local L = {}
L.wahl = nil :: string? -- gerade angesehener Artikel
L.teil = nil :: string? -- … und das einzelne Teil daraus (nil = alle zusammen)
local G: any, B: any = nil, nil -- B: Bausteine des Menüs, dazu seiten (Seiten.luau: Bühne und Tafel links)
local schauUm = -1e9
local karten: { [string]: any } = {} -- je Artikel die gerade gezeigten Teile der Karte, die ein neuer Preis ändert
local extra: { any } = {} -- gezeichnete Bilder über der Bühne (Schuss, Effekt, Schild)

-- ---------- Wann es den Laden gibt ----------
-- Kämpft er gerade (oder liegt ausgeschieden am Boden)?
local function kampf(): boolean
	local s = G and G.stand
	return s ~= nil and s.phase == "spiel" and not s.untaetig
end
function L.offen(): boolean
	return Verkauf.laden() and not kampf()
end
local function inLobby(): boolean
	local s = G.stand
	return s ~= nil and s.phase == "pause"
end

-- Roblox blendet im Spielmenü einen eigenen Laden mit denselben Pässen ein. In der Runde bleibt er weg, in der Lobby darf er da sein.
-- Fehlt die Einstellung (ältere App), geschieht nichts. Verkaufen wir nichts, fasst das hier niemand an.
local ladenAn: boolean? = nil
local versuche = 0
local function robloxLaden()
	if not Verkauf.verkauft() then return end
	local soll = not kampf()
	if soll == ladenAn or versuche > 20 then return end
	local ok = pcall(function() StarterGui:SetCoreGuiEnabled((Enum :: any).CoreGuiType.ExperienceShop, soll) end)
	if ok then ladenAn, versuche = soll, 0 else versuche += 1 end
end

-- ---------- Bühne links ----------
local function extraWeg()
	for _, x in extra do x.rahmen:Destroy() end
	table.clear(extra)
end
local function lebt(x: any)
	Buehne.schleifen += 1
	task.spawn(function()
		local ab = os.clock()
		while x.rahmen.Parent and Buehne.sichtbar(x.rahmen) do
			x.takt(os.clock() - ab)
			task.wait()
		end
		Buehne.schleifen -= 1
	end)
end
local function niedrig(): boolean
	local kam = workspace.CurrentCamera
	local v = kam and kam.ViewportSize
	return v ~= nil and v.Y < 410
end
local function schau(p: any)
	extraWeg()
	local a = Verkauf.artikel(L.wahl)
	if not a then
		B.seiten.buehne.setze("", 0)
		return
	end
	local zeigen = if L.teil then { L.teil :: string } else a.teile
	local kleid = { skin = p.skin or 0, hut = p.hut or 0, aura = p.aura or 0, waffe = p.wp[1] }
	local mitRoboter, streifen = false, {}
	for _, id in zeigen do
		local t = Kaufteile.teil(id) :: Kaufteile.Teil
		if t.art == "skin" or t.art == "hut" or t.art == "aura" then
			(kleid :: any)[t.art] = t.nr
			mitRoboter = true
		else
			table.insert(streifen, t)
		end
	end
	local kasten = B.seiten.kasten
	-- Text unter der Bühne
	local klein = niedrig()
	local f = B.seiten.infoNeu(if klein then 58 else 76)
	local eins = if #zeigen == 1 then Kaufteile.teil(zeigen[1]) else nil
	W.text(f, if eins then eins.n else a.n, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, if klein then 18 else 22), 18, W.WEISS, 13).Name = "Name"
	W.text(f, if eins then eins.d else a.d, UDim2.fromOffset(0, if klein then 20 else 25), UDim2.new(1, 0, 0, if klein then 36 else 48), if klein then 12 else 13, W.GRAU, 13).Name = "Satz"
	B.seiten.randfarbe(AN)
	-- Der Roboter trägt alles, was man anziehen kann; Schussfarbe, Effekt und Schild liegen als kleine Felder darüber. Gibt es nur so eines, füllt es die Bühne
	if not mitRoboter and (#streifen == 1 or a.ware) then
		B.seiten.buehne.setze("", 0)
		local t = streifen[1]
		local x: any
		if not t then
			x = Kaufbild.buehne(kasten, "feuerwerk", 1, 12)
		elseif t.art == "schuss" then
			x = W.schuss(kasten, t.wie.f, t.wie.art, 12, true)
		else
			x = Kaufbild.buehne(kasten, t.art, t.nr, 12)
		end
		table.insert(extra, x)
		lebt(x)
		return
	end
	B.seiten.buehne.setze("r", 0, kleid)
	for i, t in streifen do
		local breit = 1 / #streifen
		local feld = neu("Frame", { Name = "Streifen", BackgroundColor3 = W.BG, BackgroundTransparency = 0.45, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new((i - 1) * breit, 4, 1, -2),
			Size = UDim2.new(breit, -8, 0, if klein then 32 else 46), ClipsDescendants = true, ZIndex = 14 }, kasten)
		W.rund(feld, 7)
		W.strich(feld, AN, 1, 0.5)
		local x: any = if t.art == "schuss" then W.schuss(feld, t.wie.f, t.wie.art, 15) else Kaufbild.buehne(feld, t.art, t.nr, 15, true)
		table.insert(extra, { rahmen = feld, takt = x.takt })
		lebt(extra[#extra])
	end
end

-- ---------- Karten ----------
local function besitzt(p: any, id: string): boolean
	return p.laden ~= nil and p.laden.hat[id] == true
end
local function traegt(p: any, t: Kaufteile.Teil): boolean
	return (if t.art == "effekt" or t.art == "schild" then p.laden[t.art] else p[t.art]) == t.nr
end
-- Zeigt die Karte diesen Artikel? Was nicht mehr angeboten wird, sieht nur noch, wer es hat
local function sichtbar(p: any, a: any): boolean
	if a.id == "passplus" or not Verkauf.an(a.id) then return false end
	if Verkauf.angeboten(a.id) then return true end
	if a.ware then return (p.laden.vorrat[a.ware.vorrat] or 0) > 0 end
	local s = p.laden.stand[a.id]
	return s ~= nil and s.s == "gehoert"
end

-- Der Artikel, der genau dieses eine Teil verkauft
local function alsEinzelnes(teil: string): any
	for _, x in Verkauf.ARTIKEL do
		if #x.teile == 1 and x.teile[1] == teil and Verkauf.angeboten(x.id) then return x end
	end
	return nil
end
-- Was die Teile einzeln kosten, die ihm noch fehlen (nil: ein Preis ist nicht bekannt oder ein Teil gibt es nicht einzeln). Nie geschätzt
local function einzeln(p: any, a: any): (number?, number)
	local summe, fehlt = 0, 0
	for _, id in a.teile do
		if besitzt(p, id) then continue end
		fehlt += 1
		local x = alsEinzelnes(id)
		local q = if x then Kauffenster.preis(x.id) else nil
		local preis = if q and q.verkauft then q.zahl else nil
		if not preis then return nil, fehlt end
		summe += preis
	end
	return summe, fehlt
end

-- Preis da oder geändert: nur Knopf und Sätze ändern. Ein neuer Aufbau der Seite nähme dem Controller die Auswahl weg
local function anpassen(id: string)
	for aid, k in karten do
		if not k.karte.Parent then continue end
		if k.knopf and (aid == id or k.vergleich) then
			local q = Kauffenster.preis(aid)
			-- Hat er schon einen Teil des Satzes und kostet der Rest einzeln weniger, gibt es hier keinen Kaufknopf, sondern den Rat
			local summe, fehlt = nil :: number?, 0
			if k.vergleich and G.profil then summe, fehlt = einzeln(G.profil, k.a) end
			local lieberEinzeln = summe ~= nil and q.zahl ~= nil and fehlt < #k.a.teile and (summe :: number) < (q.zahl :: number)
			k.knopf.Visible = q.verkauft and not lieberEinzeln
			k.knopf.Text = if q.zahl then "Kaufen · " .. B.zahl(q.zahl) .. " Robux" else "Preis ansehen"
			k.nichtDa.Visible = not q.verkauft
			if k.rat then k.rat.Visible = q.verkauft and lieberEinzeln end
		end
		if k.vergleich and G.profil then
			local summe, fehlt = einzeln(G.profil, k.a)
			k.vergleich.Visible = summe ~= nil
			if summe then
				k.vergleich.Text = if fehlt == #k.a.teile then "Einzeln kosten diese Teile zusammen " .. B.zahl(summe) .. " Robux." else "Was dir davon fehlt, kostet einzeln zusammen " .. B.zahl(summe) .. " Robux."
			end
		end
	end
end

local function waehlen(id: string, teil: string?)
	L.wahl, L.teil = id, teil
	for aid, k in karten do
		if k.karte.Parent then
			k.rand.Color = if aid == id then W.WEISS else k.farbe
			k.rand.Thickness = if aid == id then 2.6 else 1.4
			k.rand.Transparency = if aid == id then 0.1 else 0.45
		end
	end
	if G.profil and G.profil.laden then schau(G.profil) end
end

L.zeigen = waehlen

local function kachel(eltern: any, p: any, a: any, id: string, nr: number)
	local t = Kaufteile.teil(id) :: Kaufteile.Teil
	local hat = besitzt(p, id)
	local an = hat and traegt(p, t)
	local b = neu("TextButton", { Name = "Teil_" .. id, Text = "", BackgroundColor3 = W.BG, BackgroundTransparency = 0.35, BorderSizePixel = 0, AutoButtonColor = true, LayoutOrder = nr, Size = UDim2.fromScale(1, 1), ZIndex = 12 }, eltern)
	W.rund(b, 8)
	W.strich(b, if hat then W.GRUEN else AN, if an then 2.2 else 1.2, if hat then 0.1 else 0.45)
	-- (am Handy darf die Art des Teils in zwei Zeilen stehen: „Effet d'élimination“ wäre sonst zu klein)
	local fuss = if niedrig() then 24 else 14
	local bild = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -22 - fuss), ClipsDescendants = true, ZIndex = 12 }, b)
	if t.art == "skin" then
		Buehne.bild(bild, "s", t.nr, B.inhalt)
	elseif t.art == "hut" then
		Buehne.bild(bild, "h", t.nr, B.inhalt)
	elseif t.art == "aura" then
		W.licht(bild, t.wie.f, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.96, 1.16), 11, 0.18)
		Buehne.bild(bild, "a", t.nr, B.inhalt)
	elseif t.art == "schuss" then
		W.schuss(bild, t.wie.f, t.wie.art, 12)
	else
		Kaufbild.kachel(bild, t.art, t.nr, 12)
	end
	W.text(b, t.n, UDim2.new(0, 3, 1, -20 - fuss), UDim2.new(1, -6, 0, 17), 13, W.WEISS, 13).Name = "Name"
	W.text(b, if an then "Ausgewählt" elseif hat then "Anziehen" else Kaufteile.WORT[t.art], UDim2.new(0, 3, 1, -3 - fuss), UDim2.new(1, -6, 0, fuss), 11, if hat then W.GRUEN else W.GRAU, 13).Name = "Unten"
	if an then W.lampe(b, UDim2.new(1, -12, 0, 12), 15, W.GRUEN, 16) end
	b.Activated:Connect(function()
		W.klang("klick")
		waehlen(a.id, id)
		if hat then B.senden("kaufTeil", id, not an) end
	end)
end

local function karte(nr: number, p: any, a: any)
	local eng, klein = G.schmal(), niedrig()
	local stand = p.laden.stand[a.id] or { s = "prueft" }
	local gehoert = stand.s == "gehoert"
	local farbe = if gehoert then W.GRUEN else AN
	-- Der äußere Rahmen lässt dem Rand der Karte Platz, sonst schnitte ihn die Seite links ab
	local aussen = neu("Frame", { Name = "Laden_" .. a.id, BackgroundTransparency = 1, LayoutOrder = nr, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 11 }, B.inhalt)
	neu("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }, aussen)
	neu("UIListLayout", {}, aussen)
	local k = neu("Frame", { Name = "Karte", BackgroundColor3 = W.WEISS, BackgroundTransparency = Glas.KARTE, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 11 }, aussen)
	W.rund(k, 10)
	local rand = W.strich(k, farbe, 1.4, 0.45)
	neu("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 11) }, k)
	-- Mehrere Teile: Bilder nebeneinander, Texte darüber und darunter. Ein Teil: Bild links, alles andere rechts daneben (halb so hohe Karte)
	local neben = #a.teile <= 1
	local hoch = if klein then 92 elseif eng then 104 else 120
	local breit = if klein then 84 elseif eng then 96 else 132
	local wo: any = k
	if neben then
		neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) }, k)
		wo = neu("Frame", { Name = "Spalte", BackgroundTransparency = 1, LayoutOrder = 100, Size = UDim2.new(1, -breit - 12, 0, hoch), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 12 }, k)
	end
	neu("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, if neben then 4 else 6) }, wo)
	local platz = 0
	local gross = if eng then 13 else 14
	local function satz(name: string, t: string, farbe2: Color3?, fett: boolean?): any
		platz += 1
		return neu("TextLabel", { Name = name, BackgroundTransparency = 1, Text = t, TextSize = gross, Font = if fett then W.FETT else W.NORMAL, TextColor3 = farbe2 or W.WEISS, TextStrokeColor3 = W.BG, TextStrokeTransparency = W.umriss(farbe2),
			Size = UDim2.new(1, 0, 0, gross + 3), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = platz, ZIndex = 12 }, wo)
	end
	-- Kopf: Name, rechts der Zustand
	platz += 1
	local kopf = neu("Frame", { Name = "Kopf", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = platz, ZIndex = 12 }, wo)
	W.text(kopf, a.n, UDim2.new(), UDim2.new(if gehoert then 0.68 else 1, 0, 1, 0), if eng then 17 else 20, W.WEISS, 12, true).Name = "Name"
	if gehoert then W.text(kopf, "Gehört dir", UDim2.fromScale(0.7, 0), UDim2.fromScale(0.3, 1), 15, W.GRUEN, 12).Name = "Gehoert" end
	local eins = if #a.teile == 1 then Kaufteile.teil(a.teile[1]) else nil
	satz("Was", if eins then eins.d else a.d) -- (welche Art Teil es ist, steht unter dem Bild)
	-- Inhalt: jedes Teil mit Bild. Antippen zeigt es links; gehört es ihm, legt derselbe Tipp es an oder ab
	platz += 1
	local reihe = neu("Frame", { Name = "Inhalt", BackgroundTransparency = 1, Size = if neben then UDim2.fromOffset(breit, hoch) else UDim2.new(1, 0, 0, hoch), LayoutOrder = platz, ZIndex = 12 }, k)
	if not neben then
		neu("UIGridLayout", { CellSize = UDim2.new(1 / math.max(if eng then 3 else 4, #a.teile), -6, 1, 0), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, reihe)
	end
	local hatZahl = 0
	for i, id in a.teile do
		kachel(reihe, p, a, id, i)
		if besitzt(p, id) then hatZahl += 1 end
	end
	local da: any = { karte = aussen, rand = rand, farbe = farbe, a = a }
	local ware = a.ware
	local vorrat = if ware then p.laden.vorrat[ware.vorrat] or 0 else 0
	if ware then
		local b = neu("TextButton", { Name = "Ware", Text = "", BackgroundColor3 = W.BG, BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 12 }, reihe)
		W.rund(b, 8)
		W.strich(b, AN, 1.2, 0.45)
		Kaufbild.kachel(b, "feuerwerk", 1, 12)
		b.Activated:Connect(function()
			W.klang("klick")
			waehlen(a.id, nil)
		end)
		satz("Vorrat", "Dein Vorrat: " .. vorrat .. " von " .. ware.hoechstens, if vorrat > 0 then W.GRUEN else W.GRAU, true)
		satz("Regel", "Jedes Stück geht einmal. Höchstens ein Feuerwerk je Minute, nur in der Lobby.", W.GRAU)
	elseif #a.teile > 1 and not gehoert then
		if hatZahl > 0 then satz("Schon", "Davon hast du schon " .. hatZahl .. " von " .. #a.teile .. " Teilen.", W.GRUEN, true) end
		da.vergleich = satz("Vergleich", "", W.GRAU)
		da.vergleich.Visible = false
		da.rat = satz("Rat", "Einzeln ist es für dich billiger. Kauf nur, was dir noch fehlt.", W.WEISS, true)
		da.rat.Visible = false
		for _, id in a.teile do
			local x = alsEinzelnes(id)
			if x and not besitzt(p, id) then Kauffenster.preisLaden(x.id) end
		end
	end
	if hatZahl > 0 then satz("Tipp", "Tipp auf ein Teil, um es anzuziehen oder abzulegen.", W.GRAU) end
	for _, id in a.teile do
		if (Kaufteile.teil(id) :: Kaufteile.Teil).art == "effekt" then satz("Zombies", "Gilt nicht bei Zombies: Sie zerfallen wie immer.", W.GRAU) end
	end
	if stand.probe == true then satz("Probe", "Eine Gratis-Probe zählt hier nicht. Die Teile kommen, sobald sie dir gehören.", W.GRAU) end
	if not gehoert then satz("Regel2", if ware then "Nur zum Anschauen, kein Vorteil im Kampf." else "Nur Aussehen, kein Vorteil im Kampf. Einmal kaufen, behalten.", W.GRAU) end
	if stand.s == "prueft" then satz("Stand", "Wird gerade geprüft …", W.GRAU, true) elseif stand.s == "aus" then satz("Stand", "Gerade nicht verfügbar. Es wird von selbst weiter geprüft.", W.GRAU, true) end
	-- Knöpfe: am Handy hoch genug für den Daumen und über die volle Breite
	local function taste(name: string, t: string, farbe2: Color3?, klick: () -> ()): any
		platz += 1
		local b: any = B.knopf(wo, t, farbe2, klick)
		b.Name, b.LayoutOrder, b.ZIndex = name, platz, 13
		b.Size = if eng then UDim2.new(1, 0, 0, 44) else UDim2.fromOffset(250, 40)
		b.TextScaled = true
		neu("UITextSizeConstraint", { MaxTextSize = 16, MinTextSize = 9 }, b)
		neu("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9) }, b)
		return b
	end
	if ware and vorrat > 0 and inLobby() then
		taste("FeuerwerkZuenden", "Feuerwerk zünden", W.BG, function() B.senden("feuerwerk") end)
	end
	if ware and vorrat + ware.menge > ware.hoechstens then
		satz("Voll", "Mehr passt gerade nicht in deinen Vorrat.", W.GRAU, true)
	elseif stand.s == "kaufen" and Verkauf.angeboten(a.id) then
		da.nichtDa = satz("NichtDa", "Gerade nicht im Verkauf.", W.GRAU, true)
		da.nichtDa.Visible = false
		da.knopf = taste("LadenKaufen_" .. a.id, "Preis ansehen", W.AKZENT, function()
			W.klang("klick")
			waehlen(a.id, nil)
			B.senden("kaufWunsch", a.id)
		end)
		Kauffenster.preisLaden(a.id)
	end
	karten[a.id] = da
end

function L.seite()
	table.clear(karten)
	local p = G.profil
	if not p or not p.laden then return B.absatz(1, "Wird gerade geprüft …") end
	if kampf() then return B.absatz(1, "Den Laden gibt es in der Lobby und nach dem Match.") end
	if os.clock() - schauUm > 60 then
		schauUm = os.clock()
		task.defer(B.senden, "ladenSchau") -- vielleicht hat er inzwischen etwas auf der Webseite gekauft (erst nach dem Zeichnen: Die Antwort zeichnet neu)
	end
	B.ueberschrift(1, "Laden: nur Aussehen, für Robux")
	B.absatz(2, "Kein Teil hier macht dich stärker. Den Preis zeigt dir Roblox, bevor du etwas kaufst.")
	B.absatz(3, "Du bist noch ein Kind? Frag vor jedem Kauf deine Eltern.", W.WEISS) -- vor dem ersten Kaufknopf, nicht darunter
	local erster: string? = nil
	for i, a in Verkauf.ARTIKEL do
		if not sichtbar(p, a) then continue end
		erster = erster or a.id
		karte(10 + i, p, a)
	end
	local w = L.wahl
	if not w or not karten[w] then L.wahl, L.teil = erster, nil end
	for id in karten do anpassen(id) end
	if L.wahl then waehlen(L.wahl :: string, L.teil) end
end
-- Seite verlassen oder Menü zu
function L.weg()
	extraWeg()
end
function L.zu()
	extraWeg()
	L.wahl, L.teil = nil, nil
end

-- Jeder neue Stand vom Server: Reiter zeigen oder verstecken, den Laden von Roblox ein- oder ausblenden
function L.stand()
	robloxLaden()
	local b = B and B.reiter
	if b then
		local an = L.offen()
		if b.Visible ~= an then b.Visible = an end
	end
end

-- reiter = der Knopf in der Leiste (nil, wenn nichts verkauft wird)
function L.start(g: any, bausteine: any)
	G, B = g, bausteine
	if not Verkauf.laden() then return end
	Kauffenster.beiPreis(anpassen)
end

return L
