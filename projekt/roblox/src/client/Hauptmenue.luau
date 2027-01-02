--!strict
-- Gerüst des großen Menüs (Wunsch von Kaliber96: „viel übersichtlicher“): links eine Leiste mit höchstens sechs Hauptpunkten, jeder mit gezeichnetem Bild und
-- einem Wort, immer am selben Platz. Alles andere liegt thematisch darunter: verwandte Seiten als Reiter oben, Seltenes unter „Mehr“ mit „Zurück“ an derselben Stelle.
-- Hier stehen die Ordnung, die Leiste und die Seiten „Start“ (große Karte und großer Knopf), „Spielart“, „Mehr“ und „Steuerung“.
-- Die übrigen Seiten zeichnen Gui.luau und Seiten.luau; ihre Kennungen (G.reiter) sind dieselben geblieben.
local RS = game:GetService("ReplicatedStorage")
local Sprache = require(RS.Shared.Sprache)
local Glas = require(script.Parent.Glas)
local Hud = require(script.Parent.Hud)
local Text = require(script.Parent.Text)
local Buehne = require(script.Parent.Buehne)
local Wahlfeld = require(script.Parent.Wahlfeld)
local W = require(script.Parent.Werk)
local neu, rund = W.neu, W.rund

local H = {}
local DUNKEL, REIN = Color3.fromRGB(13, 16, 26), Color3.new(1, 1, 1)
local function ecke(b: Instance, r: number) -- G.knopf bringt schon eine Rundung mit
	local c = b:FindFirstChildOfClass("UICorner")
	if c then c.CornerRadius = UDim.new(0, r) end
end

-- ---------- Ordnung ----------
export type Bereich = { id: string, wort: string, zeichen: string, seite: string }
H.BEREICHE = {
	{ id = "spielen", wort = "Spielen", zeichen = "hm_spielen", seite = "spielen" },
	{ id = "ausruestung", wort = "Ausrüstung", zeichen = "shop", seite = "arsenal" },
	{ id = "kisten", wort = "Kisten", zeichen = "hm_kiste", seite = "kisten" },
	{ id = "pass", wort = "Pass", zeichen = "hm_pass", seite = "pass" },
	{ id = "laden", wort = "Laden", zeichen = "hm_laden", seite = "laden" }, -- nur, wenn es etwas gegen Robux gibt
	{ id = "mehr", wort = "Mehr", zeichen = "hm_mehr", seite = "mehr" }, -- sitzt immer ganz unten
} :: { Bereich }
-- Seiten, die sich einen Hauptpunkt teilen: Reiter oben auf der Seite
H.REITER = {
	ausruestung = { { "arsenal", "Arsenal" }, { "skins", "Skins" }, { "huete", "Hüte" }, { "auren", "Auren" }, { "schuesse", "Schüsse" }, { "effekte", "Effekte" } },
	kisten = { { "kisten", "Deine Kisten" }, { "kistenkauf", "Kaufen" }, { "tagesshop", "Tagesshop" } },
	pass = { { "pass", "Blech-Pass" }, { "aufgaben", "Aufgaben" } },
} :: { [string]: { { string } } }
-- Unterseiten: wohin „Zurück“ führt und wie die Seite heißt
H.UNTER = {
	abstimmung = { "spielen", "Spielart" }, privat = { "spielen", "Private Runde" },
	fortschritt = { "mehr", "Profil" }, erfolge = { "mehr", "Erfolge" }, einstellungen = { "mehr", "Einstellungen" }, code = { "mehr", "Code" }, steuerung = { "mehr", "Steuerung" }, besitzer = { "mehr", "Mehr" },
} :: { [string]: { string } }
local WO: { [string]: string } = { laden = "laden", mehr = "mehr", spielen = "spielen" }
for id, liste in H.REITER do
	for _, r in liste do WO[r[1]] = id end
end
for seite, x in H.UNTER do WO[seite] = x[1] end
-- Zu welchem Hauptpunkt gehört eine Seite?
function H.bereich(seite: string): string
	return WO[seite] or "spielen"
end
function H.titel(seite: string): string
	if seite == "spielen" then return "BLECHDUELL" end
	local u = H.UNTER[seite]
	if u then return u[2] end
	for _, b in H.BEREICHE do
		if b.id == WO[seite] then return b.wort end
	end
	return "BLECHDUELL"
end

-- ---------- Zeichnungen (Bauweise wie in Glas.luau: Art, x, y, Breite, Höhe, Drehung, Rundung) ----------
local Z: any = Glas.ZEICHEN
Z.hm_spielen = { { "b", 0.2, 0.62, 0.32, 0.56, 16, 0.5, k = true }, { "b", 0.8, 0.62, 0.32, 0.56, -16, 0.5, k = true }, { "b", 0.5, 0.48, 0.86, 0.46, 0, 0.4, k = true }, -- Spielgerät
	{ "x", 0.27, 0.47, 0.27, 0.09, 0, 0.3 }, { "x", 0.27, 0.47, 0.09, 0.27, 0, 0.3 }, { "b", 0.66, 0.55, 0.13, 0.13, 0, 0.5, ton = "g" }, { "b", 0.81, 0.41, 0.13, 0.13, 0, 0.5, ton = "g" }, { "x", 0.5, 0.36, 0.12, 0.05, 0, 0.5 } }
Z.hm_kiste = { { "b", 0.5, 0.3, 0.92, 0.38, 0, 0.5, 0.05, k = true }, { "b", 0.5, 0.7, 0.92, 0.44, 0, 0.08, k = true }, { "b", 0.2, 0.52, 0.09, 0.76, 0, 0.1, ton = "n" }, { "b", 0.8, 0.52, 0.09, 0.76, 0, 0.1, ton = "n" },
	{ "x", 0.5, 0.48, 0.92, 0.06 }, { "b", 0.5, 0.53, 0.24, 0.27, 0, 0.25, ton = "g" }, { "x", 0.5, 0.54, 0.07, 0.13, 0, 0.5 } }
Z.hm_pass = { dreh = -12, { "b", 0.5, 0.5, 1, 0.62, 0, 0.14, k = true }, { "x", 0.7, 0.29, 0.045, 0.1 }, { "x", 0.7, 0.43, 0.045, 0.1 }, { "x", 0.7, 0.57, 0.045, 0.1 }, { "x", 0.7, 0.71, 0.045, 0.1 }, -- Eintrittskarte
	{ "x", 0.35, 0.4, 0.44, 0.09, 0, 0.4 }, { "x", 0.28, 0.6, 0.3, 0.09, 0, 0.4 }, { "b", 0.85, 0.5, 0.14, 0.34, 0, 0.2, ton = "g" } }
Z.hm_laden = { { "r", 0.5, 0.26, 0.42, 0.44, d = 0.08 }, { "b", 0.5, 0.63, 0.86, 0.7, 0, 0.12, k = true }, { "x", 0.5, 0.36, 0.86, 0.045 }, { "x", 0.33, 0.56, 0.17, 0.1, 18, 0.3 }, { "x", 0.67, 0.56, 0.17, 0.1, -18, 0.3 }, { "b", 0.5, 0.78, 0.36, 0.1, 0, 0.4, ton = "g" } }
Z.hm_mehr = { { "b", 0.25, 0.25, 0.42, 0.42, 0, 0.28, k = true }, { "b", 0.75, 0.25, 0.42, 0.42, 0, 0.28, k = true }, { "b", 0.25, 0.75, 0.42, 0.42, 0, 0.28, k = true }, { "b", 0.75, 0.75, 0.42, 0.42, 0, 0.28, ton = "g" } }
Z.hm_karten = { { "b", 0.27, 0.55, 0.42, 0.66, -15, 0.12, ton = "n", k = true }, { "b", 0.73, 0.55, 0.42, 0.66, 15, 0.12, ton = "n", k = true }, { "b", 0.5, 0.5, 0.5, 0.8, 0, 0.12, k = true }, -- Karten der Fähigkeiten
	{ "b", 0.5, 0.42, 0.26, 0.26, 45, 0.18, ton = "g" }, { "x", 0.5, 0.42, 0.1, 0.1, 45, 0.2 }, { "x", 0.5, 0.74, 0.3, 0.06, 0, 0.5 } }
Z.hm_code = { { "b", 0.5, 0.5, 1, 0.52, 0, 0.2, k = true }, { "x", 0.2, 0.5, 0.13, 0.13, 0, 0.5 }, { "x", 0.41, 0.5, 0.13, 0.13, 0, 0.5 }, { "x", 0.62, 0.5, 0.13, 0.13, 0, 0.5 }, { "b", 0.83, 0.5, 0.07, 0.34, 0, 0.4, ton = "g" } }
Z.hm_tasten = { { "b", 0.5, 0.28, 0.3, 0.34, 0, 0.2, ton = "g" }, { "b", 0.16, 0.69, 0.3, 0.34, 0, 0.2, k = true }, { "b", 0.5, 0.69, 0.3, 0.34, 0, 0.2, k = true }, { "b", 0.84, 0.69, 0.3, 0.34, 0, 0.2, k = true }, -- vier Tasten
	{ "x", 0.5, 0.27, 0.13, 0.05, 0, 0.5 }, { "x", 0.16, 0.68, 0.13, 0.05, 0, 0.5 }, { "x", 0.5, 0.68, 0.13, 0.05, 0, 0.5 }, { "x", 0.84, 0.68, 0.13, 0.05, 0, 0.5 } }
Z.hm_krone = { { "s", 0.16, 0.42, 0.34, 0.52 }, { "s", 0.84, 0.42, 0.34, 0.52 }, { "s", 0.5, 0.35, 0.4, 0.66 }, { "b", 0.5, 0.76, 0.9, 0.3, 0, 0.12, k = true }, { "b", 0.5, 0.76, 0.17, 0.15, 0, 0.5, ton = "g" } }

-- ---------- Leiste ----------
local G: any = nil
local inhalt: any = nil
local leiste: Frame, flaeche: Frame
H.knoepfe = {} :: { [string]: TextButton }
H.modus = nil :: string? -- zuletzt ausgesuchte Spielart (gilt, bis man eine andere nimmt)
H.zeigt = nil :: string? -- die Spielart auf der Startkarte, solange die Seite offen ist: Sie springt nicht unter dem Finger weg, wenn andere abstimmen

-- Zahl an einem Knopf: nur dort, wo etwas abzuholen ist. x, y = Abstand von der oberen rechten Ecke des Knopfs (der Innenrand ist eingerechnet)
function H.marke(b: any, t: string)
	if not b then return end
	local m = b:FindFirstChild("Hinweis") :: TextLabel?
	if not m then
		if t == "" then return end
		local pad = b:FindFirstChildOfClass("UIPadding")
		local px, py = if pad then pad.PaddingRight.Offset else 0, if pad then pad.PaddingTop.Offset else 0
		local eck = b:GetAttribute("Eck") or 4 -- so weit ragt sie über die Ecke
		local neuM: TextLabel = neu("TextLabel", { Name = "Hinweis", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, px + eck - 9, 0, 9 - eck - py), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = W.GRUEN,
			BorderSizePixel = 0, TextColor3 = W.BG, TextSize = 12, Font = W.FETT, Text = "", ZIndex = 16 }, b)
		neuM:SetAttribute("Fest", true)
		rund(neuM, 10)
		W.puls(neuM)
		m = neuM
	end
	local m1 = m :: TextLabel
	m1.Visible = t ~= ""
	if t ~= "" and m1.Text ~= t then
		m1.Text = t
		m1.Size = UDim2.fromOffset(if #t > 2 then 30 elseif #t > 1 then 24 else 20, 20)
	end
end

-- Aussehen eines Knopfs in Leiste oder Reitern: gewählt = kräftig rot mit hellem Rand
function H.faerben(b: any, an: boolean)
	b.BackgroundColor3 = if an then W.AKZENT else REIN
	b.BackgroundTransparency = if an then 0.05 else Glas.KNOPF
	b.TextColor3 = W.WEISS
	local st = b:FindFirstChildOfClass("UIStroke")
	if st then
		st.Color = W.WEISS
		st.Transparency = if an then 0.1 else 0.68
		st.Thickness = if an then 2.2 else 1.4
	end
end
function H.waehlen(seite: string)
	local an = H.bereich(seite)
	for id, b in H.knoepfe do H.faerben(b, id == an) end
end

-- Maße: Am Handy steht das Bild über dem Wort, am PC daneben. hoch = Höhe des Menüs in Bildpunkten
function H.platz(breit: number, hoch: number)
	local kl = Hud.klein
	local oben, unten = if kl then 52 else 62, if kl then 8 else 16
	local lb = if kl then 78 else 158
	leiste.Position, leiste.Size = UDim2.fromOffset(if kl then 8 else 16, oben), UDim2.new(0, lb, 1, -oben - unten)
	local x = (if kl then 8 else 16) + lb + (if kl then 8 else 16)
	flaeche.Position, flaeche.Size = UDim2.fromOffset(x, oben), UDim2.new(1, -x - (if kl then 8 else 14), 1, -oben - unten)
	local n, da = 0, hoch - oben - unten
	for _ in H.knoepfe do n += 1 end
	local luft = if kl then 5 else 10
	local h = math.floor(math.min(if kl then 64 else 62, (da - luft * (n - 1)) / n))
	local nr = 0
	for _, e in H.BEREICHE do
		local b = H.knoepfe[e.id]
		if not b then continue end
		b.Size = UDim2.new(1, 0, 0, h)
		b.Position = if e.id == "mehr" then UDim2.new(0, 0, 1, -h) else UDim2.fromOffset(0, nr * (h + luft))
		nr += 1
		local bild = b:FindFirstChild("Bild") :: Frame
		local pad = b:FindFirstChildOfClass("UIPadding") :: UIPadding
		local mass = b:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint
		local seite = if kl then math.min(26, h - 21) else 30
		if kl then
			pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 2), UDim.new(0, 2), UDim.new(0, h - 18), UDim.new(0, 3)
			bild.AnchorPoint, bild.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 0, -1)
		else
			pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 54), UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 8)
			bild.AnchorPoint, bild.Position = Vector2.new(0, 0.5), UDim2.new(0, -41, 0.5, 0)
		end
		mass.MaxTextSize = if kl then 13 else 17
		b.TextXAlignment = if kl then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
		if bild:GetAttribute("Seite") ~= seite then
			bild:SetAttribute("Seite", seite)
			bild:ClearAllChildren()
			bild.Size = UDim2.fromOffset(seite, seite)
			Glas.symbol(bild, e.zeichen, seite, W.WEISS, 13)
		end
		b:SetAttribute("Eck", if kl then 0 else 2)
		local m = b:FindFirstChild("Hinweis")
		if m then m:Destroy() end -- sitzt je nach Innenrand anders: Gui setzt sie gleich neu
	end
end
-- klick(seite): eine Seite öffnen. Gibt die Fläche zurück, in die alle Seiten gezeichnet werden
function H.bauen(g: any, menu: any, knopf: any, laden: boolean, klick: (string) -> ()): Frame
	G = g
	leiste = neu("Frame", { Name = "Leiste", BackgroundTransparency = 1, ZIndex = 11 }, menu)
	flaeche = neu("Frame", { Name = "Flaeche", BackgroundTransparency = 1, ZIndex = 11 }, menu)
	for i, e in H.BEREICHE do
		if e.id == "laden" and not laden then continue end
		local b: TextButton = knopf(leiste, e.wort, nil, function()
			W.klang("klick")
			klick(e.seite)
		end)
		b.Name, b.LayoutOrder, b.ZIndex, b.TextScaled = "Bereich_" .. e.id, i, 12, true
		neu("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 8 }, b)
		neu("UIPadding", {}, b)
		neu("Frame", { Name = "Bild", BackgroundTransparency = 1, ZIndex = 13 }, b)
		H.knoepfe[e.id] = b
	end
	return flaeche
end
-- Was in der Zeile über einer Seite steht: Reiter der verwandten Seiten oder „Zurück“ (nil = nichts)
-- So viel Platz nimmt sie ein (mit dem Abstand darunter)
function H.kopfHoch(): number return if Hud.klein then 40 else 48 end
export type Kopf = { id: string, liste: { { string } }?, zurueck: string? }
function H.kopf(seite: string): Kopf?
	local u = H.UNTER[seite]
	if u then return { id = "zurueck_" .. seite, zurueck = u[1] } end
	local b = WO[seite]
	return if b and H.REITER[b] then { id = b, liste = H.REITER[b] } else nil
end

-- ---------- Bausteine der Seiten ----------
-- Der eine große Knopf einer Seite
function H.gross(nr: number, name: string, t: string, farbe: Color3?, klick: (() -> ())?): TextButton
	local b: TextButton = G.knopf(inhalt, t, farbe, klick or function() end)
	b.Name, b.LayoutOrder, b.ZIndex = name, nr, 12
	b.Size = UDim2.new(1, 0, 0, if Hud.klein then 52 else 68)
	b.Font, b.TextScaled = W.TITEL, true
	neu("UITextSizeConstraint", { MaxTextSize = if Hud.klein then 26 else 34, MinTextSize = 12 }, b)
	neu("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, b)
	return b
end
-- Reihe gleich breiter Knöpfe: { Name, Wort, Klick }
function H.reihe(nr: number, liste: { { any } }): Frame
	local r: Frame = neu("Frame", { Name = "Reihe", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if Hud.klein then 42 else 44), LayoutOrder = nr, ZIndex = 12 }, inhalt)
	local luft = if Hud.klein then 6 else 10
	for i, x in liste do
		local b: TextButton
		b = G.knopf(r, x[2], nil, function()
			W.klang("klick")
			x[3](b)
		end)
		b.Name, b.ZIndex, b.TextScaled = x[1], 13, true
		b.Position, b.Size = UDim2.new((i - 1) / #liste, (i - 1) * luft / #liste, 0, 0), UDim2.new(1 / #liste, -luft * (#liste - 1) / #liste, 1, 0)
		neu("UITextSizeConstraint", { MaxTextSize = 16, MinTextSize = 9 }, b)
		neu("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
	end
	return r
end

-- ---------- Start in der Lobby: eine große Karte mit der Spielart, darunter der große Knopf ----------
local function nummer(s: any): number
	local meine = tonumber(s.meineStimme)
	if meine and s.wahl[meine] then return meine end
	local function von(m: string?): number?
		for i, w in s.wahl do
			if m ~= nil and w.modus == m then return i end
		end
		return nil
	end
	local da = von(H.zeigt) or von(H.modus)
	if da then return da end
	local best, meiste = 1, 0
	for i in s.wahl do
		local n = tonumber((s.stimmen or {})[i]) or 0
		if n > meiste then best, meiste = i, n end
	end
	if meiste == 0 then -- noch keine Stimme: am liebsten eine, die eine offene Aufgabe voranbringt
		for i, w in s.wahl do
			if G.passtZurAufgabe(w.modus) then return i end
		end
	end
	return best
end
-- Ein Druck stimmt ab, mit dem, was man für diese Spielart zuletzt eingestellt hat. War dort „Privat“ gewählt, kommt erst das Fenster (das öffnet einen eigenen Server)
local function abstimmen(i: number)
	local mm = G.modusmenue
	H.modus = G.stand.wahl[i].modus
	if mm.privat then
		mm.auf(i)
		return
	end
	mm.nr = i
	mm.los()
end
-- Baut Karte und Knopf und gibt zurück, womit man sie auf einen neuen Stand bringt
-- hoch = so viel Platz hat die Seite: Die Karte nimmt, was Uhrzeile, Knopf und die Karte darunter übrig lassen
function H.startKarte(nr: number, erster: any, hoch: number): (any) -> ()
	local kl = Hud.klein
	local karte: TextButton = G.knopf(inhalt, "", nil, function()
		W.klang("klick")
		G.menu(true, "abstimmung")
	end)
	karte.Name, karte.LayoutOrder, karte.ZIndex, karte.ClipsDescendants = "Startkarte", nr, 12, true
	karte.Size = UDim2.new(1, 0, 0, if kl then math.clamp(hoch - 172, 92, 150) else math.clamp(hoch - 214, 150, 290))
	karte.BackgroundTransparency = 0.06
	ecke(karte, 14)
	local farben: UIGradient = neu("UIGradient", { Rotation = 24 }, karte)
	local rand = karte:FindFirstChildOfClass("UIStroke") :: UIStroke
	rand.Thickness, rand.Transparency = 2, 0.15
	local kasten: Frame = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, if kl then -6 else -14, 0.5, if kl then -6 else -10), Size = UDim2.new(0.56, 0, 0.84, 0), ZIndex = 12 }, karte)
	local name = W.text(karte, "", UDim2.fromOffset(if kl then 12 else 20, if kl then 8 else 16), UDim2.new(0.58, 0, 0, if kl then 28 else 42), if kl then 24 else 36, REIN, 14, true)
	name.Name, name.Font, name.TextStrokeColor3, name.TextStrokeTransparency = "Modus", W.TITEL, Color3.new(), 0.4
	local ort = W.text(karte, "", UDim2.fromOffset(if kl then 12 else 20, if kl then 37 else 60), UDim2.new(0.5, 0, 0, if kl then 16 else 21), if kl then 13 else 17, Color3.fromRGB(224, 230, 244), 14, true)
	ort.Name, ort.TextStrokeColor3, ort.TextStrokeTransparency = "Karte", Color3.new(), 0.5
	local zahl = W.text(karte, "", UDim2.new(0, if kl then 12 else 20, 1, if kl then -28 else -42), UDim2.fromOffset(if kl then 76 else 104, if kl then 19 else 26), if kl then 13 else 17, DUNKEL, 14)
	zahl.Name, zahl.BackgroundTransparency = "Stimmen", 0.05
	rund(zahl, 7)
	neu("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }, zahl)
	local aendern = W.text(karte, "Ändern", UDim2.new(1, if kl then -92 else -130, 1, if kl then -32 else -46), UDim2.fromOffset(if kl then 84 else 116, if kl then 25 else 34), if kl then 13 else 16, W.WEISS, 15) -- (die ganze Karte ist der Knopf)
	aendern.Name, aendern.BackgroundTransparency, aendern.BackgroundColor3 = "Aendern", 0.45, DUNKEL
	rund(aendern, 9)
	W.strich(aendern, REIN, 1.2, 0.55)
	neu("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, aendern)
	local s, i = erster, 0
	local los: TextButton
	los = H.gross(nr + 1, "Losspielen", "Spielen", W.AKZENT, function()
		if s.meineStimme == i then return end
		W.klang("klick")
		abstimmen(i)
		if G.menuOffen then G.padWahl(los.Parent, los) end
	end)
	local function setzen(stand: any)
		s = stand
		local n = nummer(s)
		local w = s.wahl[n]
		if not w then return end
		if n ~= i or name:GetAttribute("Art") ~= w.modus then
			i = n
			name:SetAttribute("Art", w.modus)
			H.zeigt = w.modus
			local farbe = Wahlfeld.farbe(w.modus)
			farben.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, farbe:Lerp(DUNKEL, 0.3)), ColorSequenceKeypoint.new(0.5, farbe:Lerp(DUNKEL, 0.72)), ColorSequenceKeypoint.new(1, farbe:Lerp(DUNKEL, 0.5)) })
			rand.Color, zahl.BackgroundColor3 = farbe:Lerp(REIN, 0.3), farbe:Lerp(REIN, 0.45)
			name.Text = tostring(w.modusName)
			kasten:ClearAllChildren()
			local bild = Wahlfeld.BILD[w.modus]
			if bild then Buehne.bild(kasten, bild[1], bild[2], inhalt) end
		end
		local karteName = tostring(w.karteName)
		if ort.Text ~= karteName and ort:GetAttribute("TextDe") ~= karteName then ort.Text = karteName end
		local stimmen = tonumber((s.stimmen or {})[i]) or 0
		zahl.Visible = stimmen > 0
		if zahl:GetAttribute("N") ~= stimmen then
			zahl:SetAttribute("N", stimmen)
			zahl.Text = Wahlfeld.stimmenText(stimmen)
		end
		local meine = s.meineStimme == i
		if los:GetAttribute("Meine") ~= meine then
			los:SetAttribute("Meine", meine)
			los.Text = if meine then "Abgestimmt" else "Spielen"
			los.BackgroundColor3, los.TextColor3, los.AutoButtonColor = if meine then W.GRUEN else W.AKZENT, if meine then W.BG else W.WEISS, not meine
		end
	end
	setzen(s)
	return setzen
end

-- ---------- Spielart wählen: alle sieben groß, darunter die Beschreibung ----------
function H.abstimmung(s: any, hoch: number): (any) -> ()
	local kl = Hud.klein
	local unten = (if kl then 40 else 58) + (if kl then 66 else 60) + 24 -- Beschreibung und „Mit Code beitreten“
	return Wahlfeld.kacheln({ eltern = inhalt, nr = 1, klein = kl, hoch = math.clamp(math.floor((hoch - unten - 6) / 2), 57, 150), knopf = G.knopf, passt = G.passtZurAufgabe, waehlen = function(i: number)
		W.klang("klick")
		H.modus = G.stand.wahl[i].modus
		G.modusmenue.auf(i) -- erst einstellen, dann stimmen
	end }, s)
end

-- ---------- Mehr: große Felder mit Bild und Wort ----------
function H.mehr()
	local p = G.profil
	local function zu(seite: string): (TextButton) -> () return function() G.menu(true, seite) end end
	local liste: { { any } } = {
		{ "fortschritt", "Profil", "kopf", zu("fortschritt") },
		{ "erfolge", "Erfolge", "tafel", zu("erfolge") },
		{ "faehigkeiten", "Fähigkeiten", "hm_karten", function(b: TextButton) G.faehigkeiten.auf(b) end },
		{ "einstellungen", "Einstellungen", "menue", zu("einstellungen") },
		{ "sprache", "Sprache", "welt", function(b: TextButton) G.sprachwahl.auf(b) end },
		{ "code", "Code", "hm_code", zu("code") },
		{ "steuerung", "Steuerung", "hm_tasten", zu("steuerung") },
	}
	if p and p.besitzer then table.insert(liste, { "besitzer", "Besitzer", "hm_krone", zu("besitzer"), true }) end
	local kl = Hud.klein
	local luft = if kl then 8 else 14
	local g: Frame = neu("Frame", { Name = "MehrFelder", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = 12 }, inhalt)
	neu("UIGridLayout", { CellSize = UDim2.new(0.25, -luft, 0, if kl then 112 else 168), CellPadding = UDim2.fromOffset(luft, luft), SortOrder = Enum.SortOrder.LayoutOrder }, g)
	for i, x in liste do
		local b: TextButton
		b = G.knopf(g, x[2], nil, function()
			W.klang("klick")
			x[4](b)
		end)
		b.Name, b.LayoutOrder, b.ZIndex, b.TextScaled = "Mehr_" .. x[1], i, 12, true
		ecke(b, 16)
		if x[5] then
			b:SetAttribute("Fest", true) -- liest nur der Besitzer
			b.Text = x[2]
		end
		local seite = if kl then 46 else 72
		neu("UITextSizeConstraint", { MaxTextSize = if kl then 15 else 19, MinTextSize = 9 }, b)
		neu("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, if kl then 68 else 106), PaddingBottom = UDim.new(0, if x[1] == "sprache" then (if kl then 22 else 32) else (if kl then 14 else 24)) }, b)
		local bild: Frame = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, if kl then -8 else -12), Size = UDim2.fromOffset(seite, seite), ZIndex = 13 }, b)
		Glas.symbol(bild, x[3], seite, W.WEISS, 13)
		b:SetAttribute("Eck", -4)
		if x[1] == "sprache" then -- darunter die eingestellte, in ihrem eigenen Namen
			local l = W.text(b, "", UDim2.new(0, 0, 1, 0), UDim2.new(1, 0, 0, if kl then 15 else 18), if kl then 12 else 14, W.GRAU, 13)
			l.Name = "Eingestellt"
			l:SetAttribute("Fest", true)
			l.Text = Sprache.name(Text.welche())
		end
	end
end

-- ---------- Steuerung: jede Taste ein eigenes Feld ----------
function H.steuerung(satz: string)
	local kl = Hud.klein
	local luft = if kl then 6 else 10
	local g: Frame = neu("Frame", { Name = "Tasten", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = 12 }, inhalt)
	neu("UIGridLayout", { CellSize = UDim2.new(0.5, -luft, 0, if kl then 36 else 48), CellPadding = UDim2.fromOffset(luft, luft), SortOrder = Enum.SortOrder.LayoutOrder }, g)
	local i = 0
	for teil in string.gmatch(satz .. " · ", "(.-) · ") do
		i += 1
		local f: Frame = neu("Frame", { Name = "Taste" .. i, BackgroundColor3 = REIN, BackgroundTransparency = Glas.KARTE, BorderSizePixel = 0, LayoutOrder = i, ZIndex = 12 }, g)
		rund(f, 10)
		W.strich(f, REIN, 1, 0.8)
		W.text(f, teil, UDim2.fromOffset(12, 6), UDim2.new(1, -24, 1, -12), if kl then 14 else 17, W.WEISS, 13, true)
	end
end

function H.start(rolle: any)
	inhalt = rolle
end
return H
