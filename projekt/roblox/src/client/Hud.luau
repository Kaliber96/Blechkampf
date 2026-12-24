--!strict
-- Bausteine der Anzeige im Match: Lebensbalken, Munition mit Nachlade-Ring, Punkteband oben, Abschuss-Liste, Schadensrichtung.
-- Gui.luau hängt sie ein. Alle Orte und Größen stehen in Hud.anordnen – für Handy, kleine Fenster, Tablet und PC an einer Stelle.
-- Aussehen seit R-3.3: durchsichtiges Glas (Glas.luau) statt grauer Kästen.
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local Sprache = require(RS.Shared.Sprache)
local Glas = require(script.Parent.Glas)
local Vollbild = require(script.Parent.Vollbild)

local Hud = {}
Hud.BG = Color3.fromRGB(18, 23, 34)
Hud.BG2 = Color3.fromRGB(32, 40, 58)
Hud.AKZENT = Glas.AKZENT
Hud.WEISS = Color3.fromRGB(240, 244, 252)
Hud.GRAU = Color3.fromRGB(154, 166, 191)
Hud.ROT = Color3.fromRGB(255, 90, 78)
Hud.GRUEN = Color3.fromRGB(110, 226, 110)
Hud.BLAU = Color3.fromRGB(110, 190, 255)
local FETT = Enum.Font.GothamBold
local ZAHL = Enum.Font.GothamBlack -- große Zahlen: Leben, Munition, Uhr, Punkte
local BG, AKZENT, WEISS, GRAU, ROT, GRUEN, BLAU = Hud.BG, Hud.AKZENT, Hud.WEISS, Hud.GRAU, Hud.ROT, Hud.GRUEN, Hud.BLAU
local MITTE, LINKS, RECHTS = Enum.TextXAlignment.Center, Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

function Hud.neu(klasse: string, eigenschaften: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in eigenschaften do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local neu = Hud.neu

-- Namen stehen in der Farbe des Roboters auf Glas: dunkle Farben so weit aufhellen, dass man sie auch vor hellem Himmel lesen kann
local LESBAR = 0.68
function Hud.lesbar(c: Color3?): Color3
	if not c then return WEISS end
	local hell = 0.3 * c.R + 0.59 * c.G + 0.11 * c.B
	return if hell >= LESBAR then c else c:Lerp(WEISS, math.min(1, (LESBAR - hell) / (1.02 - hell)))
end

function Hud.rund(i: Instance, r: number?)
	neu("UICorner", { CornerRadius = UDim.new(0, r or 8) }, i)
end
local rund = Hud.rund

local function rahmen(eltern: Instance, name: string, farbe: Color3, durch: number, mehr: { [string]: any }): Frame
	local f: Frame = neu("Frame", { Name = name, BackgroundColor3 = farbe, BackgroundTransparency = durch, BorderSizePixel = 0 })
	local f1: any = f
	for k, v in mehr do f1[k] = v end
	f.Parent = eltern
	return f
end

local function schrift(eltern: Instance, name: string, groesse: number, farbe: Color3, seite: Enum.TextXAlignment, mehr: { [string]: any }): TextLabel
	local l: TextLabel = neu("TextLabel", { Name = name, BackgroundTransparency = 1, Text = "", TextSize = groesse, Font = FETT, TextColor3 = farbe, TextXAlignment = seite, TextStrokeTransparency = 0.65 })
	local l1: any = l
	for k, v in mehr do l1[k] = v end
	l.Parent = eltern
	return l
end

-- Schrift, die kleiner wird, wenn der Platz nicht reicht
local function passend(l: TextLabel, gross: number, klein: number)
	l.TextScaled = true
	neu("UITextSizeConstraint", { MaxTextSize = gross, MinTextSize = klein }, l)
end

-- Text nur setzen, wenn er sich ändert (in anderen Sprachen steht der deutsche Text im Merkmal „TextDe“, siehe Text.luau)
local function setze(l: TextLabel, t: string)
	if l.Text == t or l:GetAttribute("TextDe") == t then return end
	l.Text = t
end
-- Feld, in dem mal ein übersetzbares Wort steht („Rot“, „Du“) und mal der Name eines Spielers, der bleiben muss
local function setzeName(l: TextLabel, t: string, istName: boolean)
	if (l:GetAttribute("Fest") == true) ~= istName then
		l:SetAttribute("Fest", if istName then true else nil)
		l:SetAttribute("TextDe", nil)
		l:SetAttribute("TextAus", nil)
		l.Text = ""
	end
	setze(l, t)
end

local function zahl(n: number): string
	local aus = string.reverse((string.gsub(string.reverse(tostring(math.floor(n + 0.5))), "(%d%d%d)", "%1.")))
	return (string.gsub(aus, "^%.", ""))
end

Hud.zahl = zahl

-- Alles, was Hud.anordnen verschiebt; Gui.luau trägt hier auch seine eigenen Teile ein (Banner, Hinweise, Knöpfe)
Hud.teile = {} :: { [string]: any }
local T = Hud.teile

-- ---------- Aufbau ----------
local lebenLang: Frame, lebenNach: Frame, lebenZahl: TextLabel, lebenVon: TextLabel, ruestText: TextLabel
local herzMasse: UIScale
local gesicht: Frame
local ruestStufen: { Frame } = {}
local muni: TextLabel, muniVon: TextLabel, muniName: TextLabel
-- Magazin als Reihe kleiner Striche: bis 30 Schuss ein Strich je Schuss, darüber steht jeder Strich für mehrere
local MAGAZIN = 30
local magazin: Frame
local patronen: { Frame } = {}
local ring: Frame
local ringStrich: UIStroke, ringLauf: UIGradient?
local RING = 16
local insel: Frame, kapsel: Frame, uhr: TextLabel, unten: TextLabel
type Seite = { f: Frame, name: TextLabel, wert: TextLabel, balken: Frame }
local seiten: { Seite } = {}
local feed: Frame
local zeilen: { { l: TextLabel, rand: UIStroke, nr: number } } = {}
local pfeile: { { f: Frame, s: UIStroke } } = {}
local HELL_DUNKEL = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 160, 178)) -- Glanz auf farbigen Balken

function Hud.bauen(hud: Frame)
	-- Leben: das Gesicht des eigenen Roboters im roten Kreis (es nimmt sichtbar Schaden), große Zahl, darunter der Balken als Glasröhre. Der helle Teil dahinter zieht bei Schaden langsam nach; rechts die Weste
	local leben = rahmen(hud, "Leben", BG, 0, { AnchorPoint = Vector2.new(0, 1) })
	Glas.tafel(leben, 15)
	T.leben = leben
	local herz = rahmen(leben, "Kopf", ROT, 0, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 23, 0.5, 0), Size = UDim2.fromOffset(28, 28), ZIndex = 2 })
	rund(herz, 14)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 120, 130)) }, herz)
	neu("UIStroke", { Color = WEISS, Thickness = 1, Transparency = 0.65 }, herz)
	herzMasse = neu("UIScale", { Scale = 1 }, herz)
	gesicht = Glas.symbol(herz, "kopf", 19, WEISS, 3)
	lebenZahl = schrift(leben, "Zahl", 22, WEISS, LINKS, { Text = "100", Font = ZAHL, Position = UDim2.fromOffset(43, 4), Size = UDim2.fromOffset(56, 22), TextStrokeTransparency = 0.8 })
	lebenVon = schrift(leben, "Von", 12, GRAU, LINKS, { Text = "", Position = UDim2.fromOffset(92, 9), Size = UDim2.fromOffset(40, 15), TextStrokeTransparency = 1 })
	ruestText = schrift(leben, "Ruestung", 11, BLAU, RECHTS, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -13, 0, 5), Size = UDim2.fromOffset(88, 12), TextStrokeTransparency = 1 })
	for i = 1, 3 do
		local s = rahmen(leben, "Weste" .. i, BLAU, 0.8, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -13 - (3 - i) * 15, 0, 19), Size = UDim2.fromOffset(12, 5), Visible = false, ZIndex = 2 })
		rund(s, 3)
		ruestStufen[i] = s
	end
	local spur = rahmen(leben, "Spur", WEISS, 0.84, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 43, 1, -8), Size = UDim2.new(1, -56, 0, 8), ZIndex = 2 })
	rund(spur, 4)
	lebenNach = rahmen(spur, "Nachzug", Color3.fromRGB(255, 225, 205), 0.1, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	rund(lebenNach, 4)
	lebenLang = rahmen(spur, "Balken", GRUEN, 0, { Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	rund(lebenLang, 4)
	neu("UIGradient", { Color = HELL_DUNKEL, Rotation = 90 }, lebenLang)

	-- Munition: Name der Waffe, große Zahl, kleines „/ Magazin“, darunter das Magazin als Striche
	local karte = rahmen(hud, "MunitionKarte", BG, 0, { AnchorPoint = Vector2.new(1, 1) })
	Glas.tafel(karte, 15)
	T.muni = karte
	muniName = schrift(karte, "Name", 13, WEISS, RECHTS, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -13, 0, 5), Size = UDim2.new(1, -24, 0, 14), TextScaled = true, TextStrokeTransparency = 0.85 })
	neu("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 6 }, muniName) -- „Scharfschützengewehr“ passt sonst nicht hinein
	muni = schrift(karte, "Zahl", 34, WEISS, RECHTS, { Font = ZAHL, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -52, 1, -12), Size = UDim2.new(1, -56, 1, -26), TextStrokeTransparency = 0.8 })
	muniVon = schrift(karte, "Von", 14, GRAU, LINKS, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -14), Size = UDim2.fromOffset(41, 16), TextStrokeTransparency = 1 })
	magazin = rahmen(karte, "Magazin", BG, 1, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -26, 0, 4), ZIndex = 2 })
	for i = 1, MAGAZIN do
		local p = rahmen(magazin, "Patrone", WEISS, 0.1, { Visible = false, ZIndex = 2 })
		rund(p, 2)
		patronen[i] = p
	end

	-- Nachlade-Ring um das Fadenkreuz: füllt sich im Uhrzeigersinn
	ring = rahmen(hud, "NachladeRing", BG, 1, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60, 60), Visible = false })
	Vollbild.mitte(ring)
	ringStrich, ringLauf = Glas.ring(ring, 5, Color3.new(1, 1, 1))
	if ringLauf then ringLauf.Rotation = -90 end

	-- Punkteband oben: eine Insel aus Glas. Links man selbst (oder Team Rot), in der Mitte die Uhr, rechts der Gegner (oder Team Blau);
	-- die Farbe dahinter wächst von der Uhr nach außen, je näher das Ziel ist. Darunter Platz und Ziel
	local band = rahmen(hud, "Punkteband", BG, 1, { AnchorPoint = Vector2.new(0.5, 0) })
	T.band = band
	insel = rahmen(band, "Insel", BG, 0, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(1, 0, 1, -20), Visible = false })
	Glas.tafel(insel)
	kapsel = rahmen(band, "Mitte", BG, 0, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), ZIndex = 3 })
	Glas.tafel(kapsel, nil, AKZENT, 0.12)
	uhr = schrift(kapsel, "Uhr", 21, WEISS, MITTE, { Font = ZAHL, Size = UDim2.fromScale(1, 1), ZIndex = 4, TextStrokeTransparency = 0.85 })
	passend(uhr, 21, 11) -- „Pause“ ist in manchen Sprachen länger als die Kapsel
	unten = schrift(band, "Unten", 13, WEISS, MITTE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 0, 0, 15), TextStrokeTransparency = 0.7, ZIndex = 2 })
	passend(unten, 13, 8)
	-- Dunkler Grund hinter der Zeile, genau so breit wie der Text: Sonst liest man sie vor Schildern und hellem Himmel nicht
	local grund = rahmen(band, "UntenGrund", BG, 0.42, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -7), Size = UDim2.fromOffset(0, 18), ZIndex = 1, Visible = false })
	rund(grund, 9)
	local function breite()
		local b = unten.TextBounds.X / math.max(0.1, unten.AbsoluteSize.Y / 15) -- Bildpunkte zurück in Maße dieser Anzeige (sie wird je Bildschirm vergrößert)
		grund.Visible = unten.Text ~= "" and b > 0
		grund.Size = UDim2.fromOffset(b + 22, 18)
	end
	pcall(function() unten:GetPropertyChangedSignal("TextBounds"):Connect(breite) end)
	for i = 1, 2 do
		local links = i == 1
		local innen, aussen = if links then 1 else 0, if links then 0 else 1
		local f = rahmen(band, if links then "Links" else "Rechts", BG, 1, { AnchorPoint = Vector2.new(aussen, 0), Position = UDim2.fromScale(aussen, 0), ZIndex = 2 })
		-- 20 px reichen unter die Kapsel mit der Uhr: Dort sieht man das gerade Ende nicht
		local balken = rahmen(f, "Balken", WEISS, 0.42, { AnchorPoint = Vector2.new(innen, 0.5), Position = UDim2.new(innen, if links then 20 else -20, 0.5, 0), Size = UDim2.new(0, 0, 1, -6), ZIndex = 2 })
		neu("UICorner", { CornerRadius = UDim.new(1, 0) }, balken)
		neu("UIGradient", { Color = HELL_DUNKEL, Rotation = 90 }, balken)
		-- 16 px hoch: So passt immer nur eine Zeile hinein, und ein langer Name wird kleiner statt umgebrochen
		local name = schrift(f, "Name", 13, WEISS, if links then LINKS else RECHTS, { AnchorPoint = Vector2.new(aussen, 0.5), Position = UDim2.new(aussen, if links then 14 else -14, 0.5, 0), Size = UDim2.new(0.6, -14, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 })
		passend(name, 13, 9)
		local wert = schrift(f, "Wert", 20, WEISS, if links then RECHTS else LINKS, { Font = ZAHL, AnchorPoint = Vector2.new(innen, 0.5), Position = UDim2.new(innen, if links then -8 else 8, 0.5, 0), Size = UDim2.new(0.4, -10, 0, 22), ZIndex = 3 })
		passend(wert, 20, 9)
		seiten[i] = { f = f, name = name, wert = wert, balken = balken }
	end

	-- Abschuss-Liste rechts oben: sechs Zeilen aus dem Vorrat
	feed = rahmen(hud, "Abschuesse", BG, 1, { AnchorPoint = Vector2.new(1, 0) })
	T.feed = feed
	neu("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3), HorizontalAlignment = Enum.HorizontalAlignment.Right }, feed)
	for i = 1, 6 do
		local l: TextLabel = neu("TextLabel", { Name = "Zeile", Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, RichText = true, Text = "",
			TextSize = 14, Font = FETT, TextColor3 = WEISS, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false }, feed)
		local rand = Glas.tafel(l, 11, WEISS, 0.4)
		neu("UISizeConstraint", { MaxSize = Vector2.new(380, 22) }, l)
		neu("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, l)
		zeilen[i] = { l = l, nr = 0, rand = rand }
	end

	-- Schadensrichtung: vier Bögen im Wechsel, damit mehrere Schützen gleichzeitig zu sehen sind. Jeder ist ein Ring, von dem nur ein Stück leuchtet
	for i = 1, 4 do
		local f = rahmen(hud, "Woher", BG, 1, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(214, 214), Rotation = 0 })
		Vollbild.mitte(f)
		local s, lauf = Glas.ring(f, 9, ROT)
		s.Transparency = 1
		if lauf then
			lauf.Rotation = 90 -- die Mitte des Verlaufs liegt oben (= vorn)
			lauf.Transparency = Glas.kurve(0, 1, 0.43, 1, 0.485, 0.05, 0.515, 0.05, 0.57, 1, 1, 1)
		end
		pfeile[i] = { f = f, s = s }
	end
	Hud.uhr = uhr
	Hud.woher = pfeile[1].f
end
Hud.uhr = nil :: any
Hud.woher = nil :: any -- der zuletzt benutzte Bogen

-- ---------- Leben ----------
local lebenF = 1
local nachTween: Tween? = nil
local herzTween: Tween? = nil
-- Bei wenig Leben bebt der Kreis mit dem Gesicht
local function herzKlopft(an: boolean)
	if an == (herzTween ~= nil) then return end
	if herzTween then
		herzTween:Cancel()
		herzTween = nil
		herzMasse.Scale = 1
	else
		local t = TweenService:Create(herzMasse, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, true, 0.1), { Scale = 1.16 })
		herzTween = t
		t:Play()
	end
end
function Hud.leben(hp: number, max: number)
	local f = math.clamp(hp / math.max(1, max), 0, 1)
	local farbe = if f > 0.5 then GRUEN elseif f > 0.25 then Glas.ACHTUNG else ROT
	lebenLang.Size = UDim2.fromScale(f, 1)
	lebenLang.BackgroundColor3 = farbe
	lebenZahl.TextColor3 = if f > 0.5 then WEISS else farbe
	lebenZahl.TextStrokeTransparency = if f > 0.25 then 0.8 else 0.3 -- Rot verschwimmt mit hellem Grund hinter dem Glas: dunkler Umriss
	setze(lebenZahl, tostring(math.ceil(hp)))
	setze(lebenVon, if max > 1 then "/ " .. math.floor(max + 0.5) else "")
	if nachTween then
		nachTween:Cancel()
		nachTween = nil
	end
	if f < lebenF then
		-- der helle Balken bleibt kurz stehen und zieht dann nach: So sieht man, wie viel der Treffer gekostet hat
		local t = TweenService:Create(lebenNach, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.22), { Size = UDim2.fromScale(f, 1) })
		nachTween = t
		t:Play()
	else
		lebenNach.Size = UDim2.fromScale(f, 1)
	end
	lebenF = f
	Glas.stufe(gesicht, if f <= 0 then 3 elseif f <= 0.25 then 2 elseif f <= 0.6 then 1 else 0)
	herzKlopft(f > 0 and f <= 0.25)
end

-- Weste: anteil = so viel Schaden kommt noch durch (0,82 = 18 % weniger). Drei Kästchen für die drei Stufen im Arsenal.
local ruestZuletzt = -1
function Hud.ruestung(anteil: number?)
	local weg = math.floor((1 - math.clamp(anteil or 1, 0, 1)) * 100 + 0.5)
	if weg == ruestZuletzt then return end
	ruestZuletzt = weg
	local stufe = 0
	for i = 2, #D.WESTE do
		if weg >= math.floor((1 - D.WESTE[i].a) * 100 + 0.5) then stufe = i - 1 end
	end
	if weg > 0 and stufe == 0 then stufe = 1 end
	ruestText.Text = if weg > 0 then "Weste −" .. weg .. " %" else ""
	for i, s in ruestStufen do
		s.Visible = weg > 0
		s.BackgroundTransparency = if i <= stufe then 0 else 0.78
	end
end

-- ---------- Munition ----------
local muniA, muniM = -1, -1
local magN, magVoll, magFarbe = -1, -1, WEISS
-- Striche des Magazins: n = wie viele es gibt, voll = wie viele leuchten. Geändert wird nur, was sich wirklich ändert (Dauerfeuer!)
local function striche(ammo: number, mag: number, farbe: Color3)
	local n = math.clamp(mag, 1, MAGAZIN)
	local voll = if ammo <= 0 then 0 else math.clamp(math.ceil(ammo / math.max(1, mag) * n - 1e-6), 1, n)
	if n ~= magN then
		for i, p in patronen do
			p.Visible = i <= n
			p.Position = UDim2.fromScale((i - 1) / n, 0)
			p.Size = UDim2.new(1 / n, -math.min(3, 60 / n * 0.4), 1, 0)
		end
		magN, magVoll = n, -1
	end
	if voll == magVoll and farbe == magFarbe then return end
	for i = 1, n do
		local an = i <= voll
		if magVoll < 0 or farbe ~= magFarbe or an ~= (i <= magVoll) then
			patronen[i].BackgroundColor3 = if an then farbe else WEISS
			patronen[i].BackgroundTransparency = if an then 0.05 else 0.82
		end
	end
	magVoll, magFarbe = voll, farbe
end
function Hud.magazin(): (number, number) return magVoll, magN end
function Hud.munition(ammo: number, mag: number, name: string)
	T.muni.Visible = true
	if ammo ~= muniA or mag ~= muniM then -- läuft jedes Bild: nur neu setzen, wenn sich die Zahl ändert
		muniA, muniM = ammo, mag
		muni.Text = tostring(ammo)
		muniVon.Text = "/ " .. mag
		local farbe = if ammo == 0 then ROT elseif ammo <= mag * 0.25 then Glas.ACHTUNG else WEISS
		muni.TextColor3 = farbe
		muni.TextStrokeTransparency = if ammo == 0 then 0.3 else 0.8
		striche(ammo, mag, farbe)
	end
	setze(muniName, name)
end
function Hud.keineWaffe()
	T.muni.Visible = false
	Hud.laden(nil)
	muniA, muniM = -1, -1
	muni.Text, muniVon.Text, muniName.Text = "", "", ""
end
-- Nachlade-Ring: anteil 0 … 1, nil = weg. Der Ring läuft in 64 feinen Schritten, gezählt wird in sechzehnteln
local ringAn, ringFein = -1, -1
function Hud.laden(anteil: number?)
	local a = if anteil then math.clamp(anteil, 0, 1) else -1
	local fein = if anteil then math.floor(a * 64) else -1
	if fein == ringFein then return end
	ringFein = fein
	ringAn = if anteil then math.floor(a * RING) else -1
	ring.Visible = fein >= 0
	if fein < 0 then return end
	local l = ringLauf
	if l then
		local x = math.clamp(fein / 64, 0.004, 0.99)
		l.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, AKZENT), ColorSequenceKeypoint.new(x, AKZENT), ColorSequenceKeypoint.new(x + 0.004, WEISS), ColorSequenceKeypoint.new(1, WEISS) })
		l.Transparency = Glas.kurve(0, 0.05, x, 0.05, x + 0.004, 0.8, 1, 0.8)
	else
		ringStrich.Color = WEISS:Lerp(AKZENT, a)
	end
end
function Hud.ladeStriche(): number return ringAn end

-- ---------- Punkteband ----------
local TEAM_ROT, TEAM_BLAU = Color3.fromHex(D.TEAMFARBEN[1][1]), Color3.fromHex(D.TEAMFARBEN[2][1])
Hud.TEAM = { TEAM_ROT, TEAM_BLAU }

-- Eigener Platz in der Tafel (der Server schickt sie schon sortiert)
function Hud.platz(s: any, uid: number): (number?, any)
	for i, e in s.tafel or {} do
		if e.uid == uid then return i, e end
	end
	return nil, nil
end

export type BandSeite = { name: string, spieler: boolean?, wert: string, anteil: number, farbe: Color3 } -- spieler = name ist der Name eines Mitspielers
-- Was steht im Band? (reine Rechnung, damit die Prüfungen sie ansehen können)
function Hud.bandBild(s: any, uid: number): (BandSeite?, BandSeite?, string)
	if s.phase == "pause" then return nil, nil, "Tritt auf ein Portal und stimm ab" end
	local tafel = s.tafel or {}
	local platz, ich = Hud.platz(s, uid)
	local platzText = if platz and #tafel > 1 then "Platz " .. platz .. " von " .. #tafel else ""
	local function mit(...: string): string
		local l = {}
		for _, t in { ... } do
			if t ~= "" then table.insert(l, t) end
		end
		return table.concat(l, "  ·  ")
	end
	if s.modus == "rk" and s.rk and s.rk.seiten and s.rk.seiten[1] then
		local function basis(i: number): BandSeite
			local x = s.rk.seiten[i]
			return { name = if i == 1 then "Rot" else "Blau", farbe = Hud.TEAM[i], anteil = x.hp / math.max(1, x.mhp or x.hp), wert = zahl(x.hp) .. (if x.sh > 0 then " +" .. zahl(x.sh) else "") .. (if x.emp > 0 then " EMP" else "") }
		end
		return basis(1), basis(2), mit(platzText, if s.rk.endspurt then "ENDSPURT" else "", if s.rk.funk and s.rk.funk.o >= 0 then "Funkturm: " .. (if s.rk.funk.o == 0 then "Rot" else "Blau") else "")
	elseif s.modus == "tdm" then
		local ziel = math.max(1, tonumber(s.ziel) or 1)
		return { name = "Rot", wert = tostring(s.teams[1]), anteil = s.teams[1] / ziel, farbe = TEAM_ROT }, { name = "Blau", wert = tostring(s.teams[2]), anteil = s.teams[2] / ziel, farbe = TEAM_BLAU }, mit(platzText, "Ziel: " .. s.ziel)
	elseif s.modus == "zm" then
		return nil, nil, "Zombies übrig: " .. tostring(s.zombies)
	end
	-- Jeder gegen jeden: links man selbst, rechts der Beste der anderen
	local gegner: any = nil
	for _, e in tafel do
		if e ~= ich then
			gegner = e
			break
		end
	end
	local function wert(e: any): number
		if s.modus == "gg" then return math.min(e.stufe, s.stufen) end
		return if s.modus == "dm" then e.k else e.punkte
	end
	local ziel = math.max(1, tonumber(if s.modus == "gg" then s.stufen else s.ziel) or 1)
	local function seite(e: any, name: string, spieler: boolean): BandSeite
		return { name = name, spieler = spieler, wert = tostring(wert(e)), anteil = wert(e) / ziel, farbe = e.farbe or WEISS }
	end
	return if ich then seite(ich, "Du", false) else nil, if gegner then seite(gegner, tostring(gegner.name), true) else nil,
		if s.modus == "kl" then mit("Runde " .. tostring(s.runde), platzText, if s.klPhase == "wahl" then "Fähigkeit wählen" else "Ziel: " .. ziel)
		elseif s.modus == "gg" then mit(platzText, "Ziel: Stufe " .. ziel)
		elseif s.modus == "bz" then mit(platzText, "Ziel: " .. ziel, "ein Treffer reicht")
		else mit(platzText, "Ziel: " .. ziel)
end

-- Am Handy ist die Zeile schmal: Namen auf zehn Zeichen kürzen, damit immer beide dastehen (Umlaute und Emojis nicht zerschneiden)
local KURZ = 10
function Hud.kurzName(t: any): string
	local s = tostring(t)
	if not Hud.klein or Sprache.figur(s) then return s end -- „Schrottkönig“ bleibt ganz, sonst fände ihn der Übersetzer nicht
	local n = utf8.len(s)
	if not n or n <= KURZ then return s end
	local kurz = string.sub(s, 1, (utf8.offset(s, KURZ) :: number) - 1) .. "…"
	Sprache.nameMerken(kurz) -- auch gekürzt ist es ein Name: nie übersetzen
	return kurz
end

local bandBreit, uhrBreit = 420, 84
function Hud.band(s: any, uid: number)
	local l, r, u = Hud.bandBild(s, uid)
	local mitSeiten = l ~= nil or r ~= nil
	insel.Visible = mitSeiten
	kapsel.Size = UDim2.new(0, if mitSeiten then uhrBreit elseif bandBreit > 350 then 200 else 160, 1, -20)
	for i, b in { l or false, r or false } :: { any } do
		local x = seiten[i]
		x.f.Visible = b ~= false
		if b then
			setzeName(x.name, Hud.kurzName(b.name), b.spieler == true)
			setze(x.wert, b.wert)
			local farbe = Hud.lesbar(b.farbe)
			x.name.TextColor3 = farbe
			x.balken.BackgroundColor3 = farbe
			-- Die Zahl bekommt so viel Platz, wie sie braucht, der Name den Rest („1.250 +300“ im Raketenkrieg, sonst eine oder zwei Ziffern)
			local platz = (bandBreit - uhrBreit) / 2
			local wb = math.clamp(utf8.len(b.wert) :: number * 12.5 + 4, 26, platz * 0.56)
			x.wert.Size = UDim2.new(0, wb, 0, 22)
			x.name.Size = UDim2.new(1, -wb - 26, 0, 16)
			-- Zu schmal für das Wort (am Handy im Raketenkrieg; „Rot“ heißt woanders „Vermelho“): Lieber keins als ein abgeschnittenes, die Farbe sagt, wer es ist
			x.name.Visible = b.spieler == true or Sprache.breite(Sprache.t(b.name)) * 5 <= platz - wb - 26
			local a = math.clamp(b.anteil, 0, 1)
			x.balken.Visible = a > 0
			x.balken.Size = UDim2.new(a, if a > 0 then 17 else 0, 1, -6)
		end
	end
	setze(unten, u)
end

-- ---------- Abschuss-Liste ----------
local feedNr = 0
local function hex(c: Color3?): string return "#" .. Hud.lesbar(c):ToHex() end
-- „<“ und „&“ in Namen dürfen die farbige Schrift nicht zerlegen
local function sauber(t: any): string
	return (string.gsub(string.gsub(tostring(t), "&", "&amp;"), "<", "&lt;"))
end
-- ich: 1 = man hat selbst abgeschossen, -1 = man wurde abgeschossen, 0 = andere
function Hud.abschuss(e: any, ich: number)
	feedNr += 1
	local z = zeilen[(feedNr - 1) % #zeilen + 1]
	z.nr = feedNr
	z.l.LayoutOrder = feedNr
	local taeter, opfer = sauber(Hud.kurzName(e.taeter)), sauber(Hud.kurzName(e.opfer))
	-- Dazwischen drei Hiebe. Kopfschuss: am PC ausgeschrieben, am Handy sind nur die Hiebe golden (der Rand dann auch)
	z.l.Text = if e.taeter then string.format(if Hud.klein then '<font color="%s">%s</font> %s <font color="%s">%s</font>' else '<font color="%s">%s</font>  %s  <font color="%s">%s</font>', hex(e.tf), taeter, if not e.kopf then '<font color="#ff5a5a">///</font>' elseif Hud.klein then '<font color="#ffc23a">///</font>' else '<font color="#ffc23a">KOPFSCHUSS!</font>', hex(e.of), opfer)
		else string.format('<font color="%s">%s</font> ist zerstört', hex(e.of), opfer)
	-- Arabisch läuft von rechts nach links: Beginnt die Zeile mit einem arabischen Zombie-Namen, stünden Täter und Opfer vertauscht, der Pfeil zeigte aber weiter nach rechts
	z.l.TextDirection = if e.taeter then Enum.TextDirection.LeftToRight else Enum.TextDirection.Auto
	z.l.BackgroundColor3 = if ich > 0 then Color3.fromRGB(24, 66, 44) elseif ich < 0 then Color3.fromRGB(88, 26, 30) else Glas.GRUND
	z.rand.Color = if ich > 0 then GRUEN elseif ich < 0 then ROT elseif e.kopf then AKZENT else WEISS
	z.l.Visible = true
	-- nur so viele Zeilen zeigen, wie Platz haben
	for _, a in zeilen do
		if a.nr <= feedNr - (T.feedZeilen or 5) then a.l.Visible = false end
	end
	local nr = feedNr
	task.delay(5, function()
		if z.nr == nr then
			z.l.Visible = false
			z.l.Text = ""
		end
	end)
end
function Hud.feedZeilen(): { TextLabel }
	local l = {}
	for _, z in zeilen do
		if z.l.Visible then table.insert(l, z.l) end
	end
	return l
end

-- ---------- Schadensrichtung ----------
local pfeilNr = 0
function Hud.richtung(winkel: number)
	pfeilNr = pfeilNr % #pfeile + 1
	local p = pfeile[pfeilNr]
	Hud.woher = p.f
	p.f.Rotation = winkel
	p.s.Transparency = 0.05
	TweenService:Create(p.s, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
end

-- ---------- Anordnung ----------
-- Handy quer (812×375), kleines Fenster (810×444), Tablet, PC. Die Laufzone (links unten) und der Sprungknopf (rechts unten) gehören am Handy Roblox:
-- Sprungknopf bis 500 px Höhe 70 px groß bei x −95 … −25, y −90 … −20, darüber 120 px bei x −170 … −50, y −210 … −90.
Hud.klein = false
Hud.perkB = 48 -- Kantenlänge der eigenen Fähigkeiten im Kampf
-- Meldungen stehen unter dem Platz der Ansagen; solange die (höhere) Startkarte da ist, rutschen sie darunter
local karteDa = false
Hud.bossDa = false -- Zombies: Der Lebensbalken des Bosses steht direkt unter dem Punkteband, Ansagen und Meldungen rücken darunter
Hud.menuAuf = false -- Gui.menu
local bildHoch = 720 -- Höhe des Bildschirms (Hud.anordnen)
local function toastOben(): number
	if Hud.klein and Hud.menuAuf then return 6 end -- über der Titelzeile des Menüs, nicht über der Abstimmung
	if Hud.menuAuf then return math.max(6, math.floor(bildHoch / 2 + 18 - math.min(560, bildHoch * 0.86 - 12) / 2) - 40) end -- PC, Tablet: über dem Menü (Gui.menuPlatz), nicht auf seinen Reitern
	return (if Hud.klein then (if karteDa then 168 else 112) else (if karteDa then 242 else 158)) + (if Hud.bossDa then 44 else 0)
end
function Hud.toasts(tief: boolean?)
	if tief ~= nil then karteDa = tief end
	if T.meldungen then T.meldungen.Position = UDim2.new(0.5, 0, 0, toastOben()) end
end
function Hud.anordnen(breite: number, hoehe: number, touch: boolean)
	local klein = hoehe < 560 or breite < 900
	Hud.klein = klein
	bildHoch = hoehe
	local tablet = touch and math.min(breite, hoehe) > 500
	local function setzen(name: string, pos: UDim2, groesse: UDim2?, schriftGr: number?)
		local o = T[name]
		if not o then return end
		o.Position = pos
		if groesse then o.Size = groesse end
		if schriftGr then o.TextSize = schriftGr end
	end
	bandBreit = if breite < 760 then 284 elseif klein then 330 else 420
	uhrBreit = if klein then 74 else 88
	local uhrMass = uhr:FindFirstChildOfClass("UITextSizeConstraint")
	if uhrMass then uhrMass.MaxTextSize = if klein then 18 else 21 end
	local feedB = math.floor(math.min(380, (breite - bandBreit) / 2 - 24)) -- nie bis unter das Punkteband
	setzen("band", UDim2.new(0.5, 0, 0, if klein then 6 else 12), UDim2.fromOffset(bandBreit, if klein then 48 else 54))
	for _, x in seiten do x.f.Size = UDim2.new(0, (bandBreit - uhrBreit) / 2, 1, -20) end
	T.feedZeilen = if touch and not tablet then 2 elseif klein then 4 else 5
	setzen("feed", UDim2.new(1, -16, 0, 6), UDim2.fromOffset(feedB, T.feedZeilen * 25))
	for _, z in zeilen do
		z.l.TextSize = if klein then 12 else 14;
		(z.l:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint).MaxSize = Vector2.new(feedB, 22)
	end
	setzen("meldungen", UDim2.new(0.5, 0, 0, toastOben()), UDim2.fromOffset(math.min(600, breite - 40), 70))
	-- Leben und Munition: am PC in den Ecken, am Handy nebeneinander links der Knöpfe (die Ecken gehören Daumen und Sprungknopf)
	local rand = if tablet then -376 elseif touch then -270 else -16
	local mb, lb = if klein then 128 else 164, if klein then 170 else 236
	setzen("muni", UDim2.new(1, rand, 1, -12), UDim2.fromOffset(mb, if klein then 42 else 58))
	setzen("leben", if touch then UDim2.new(1, rand - mb - 8 - lb, 1, -12) else UDim2.new(0, 16, 1, -12), UDim2.fromOffset(lb, if klein then 42 else 46))
	-- XP-Balken: am PC unten in der Mitte; am Handy nur als schmaler Strich unter Leben und Munition (Rahmen ragt absichtlich über den Rand)
	setzen("xp", if touch then UDim2.new(1, rand - (mb + 8 + lb) / 2, 1, 6) else UDim2.new(0.5, 0, 1, -4), if touch then UDim2.fromOffset(mb + 8 + lb, 34) else UDim2.new(0.24, 0, 0, 34))
	if T.xp then
		for _, o in T.xp:GetChildren() do
			if o:IsA("TextLabel") then o.Visible = not touch end
		end
	end
	lebenVon.Visible = not klein -- dort steht die Weste
	muni.TextSize = if klein then 21 else 32
	muniName.Size = UDim2.new(1, -24, 0, if klein then 11 else 14)
	muniVon.TextSize = if klein then 12 else 14
	-- Texte um das Fadenkreuz
	local textB = if touch and not tablet then 268 elseif klein then 420 else 600
	local mx = if touch and not tablet then math.min(0, breite / 2 - 272 - textB / 2) else 0 -- auf schmalen Handys rücken sie nach links, weg von den Knöpfen
	if tablet then textB = math.floor(math.min(600, breite - 2 * 390)) end
	setzen("zustand", UDim2.new(0.5, mx, 0.5, 42), UDim2.fromOffset(textB, 16))
	setzen("hinweis", UDim2.new(0.5, mx, 0.5, 70), UDim2.fromOffset(textB, 24))
	-- „ZERSTÖRT von …“: so breit wie der Text. Mit Fingern bedient: feste Breite zwischen den Knöpfen, lange Namen laufen in die zweite Zeile
	setzen("zerstoert", UDim2.new(0.5, mx, 0.5, if klein then 67 else 72), if touch then UDim2.fromOffset(textB, if klein then 34 else 38) else UDim2.fromOffset(0, if klein then 32 else 38))
	local todText = T.zerstoert and T.zerstoert:FindFirstChild("Text")
	if todText then
		local art = if touch then Enum.AutomaticSize.None else Enum.AutomaticSize.X
		T.zerstoert.AutomaticSize, todText.AutomaticSize = art, art
		todText.Size = if touch then UDim2.new(1, 0, 1, -6) else UDim2.new(0, 0, 1, -5)
		todText.TextWrapped, todText.TextScaled = touch, touch
		todText.TextSize = if klein then 15 else 18
	end
	setzen("banner", UDim2.new(0.5, mx, 0.5, if klein then 84 else 96), UDim2.fromOffset(textB, if klein then 26 else 34))
	setzen("eHinweis", UDim2.new(0.5, mx, 1, if klein then -56 else -120), UDim2.fromOffset(textB, if klein then 20 else 26))
	-- Schrott und eigene Fähigkeiten: über dem Leben; am Handy auf halber Höhe links (unten liegt der Daumen)
	local links = if touch then UDim2.new(0, 18, 0.5, 24) else UDim2.new(0, 18, 1, if klein then -84 else -64)
	setzen("schrott", links, UDim2.fromOffset(if klein then 240 else 420, if klein then 22 else 26))
	-- Fähigkeiten in Klassik: große Bilder, höchstens zwei Reihen (Gui.eigeneBilder), darüber ihre Namen
	Hud.perkB = if klein then 38 else 48
	setzen("eigene", links, UDim2.new(0.3, 0, 0, if klein then 126 else 160))
	if tablet then
		setzen("feuer", UDim2.new(1, -190, 1, -80), UDim2.fromOffset(104, 104))
		setzen("zielen", UDim2.new(1, -76, 1, -222), UDim2.fromOffset(70, 70))
		setzen("laden", UDim2.new(1, -208, 1, -196), UDim2.fromOffset(64, 64))
		setzen("ducken", UDim2.new(1, -304, 1, -80), UDim2.fromOffset(64, 64))
		setzen("sprint", UDim2.new(1, -304, 1, -154), UDim2.fromOffset(64, 64))
		setzen("nutzen", UDim2.new(1, -208, 1, -270), UDim2.fromOffset(64, 64))
		setzen("menue", UDim2.new(1, -16, 0, 200), UDim2.fromOffset(56, 56))
		setzen("tafel", UDim2.new(1, -80, 0, 200), UDim2.fromOffset(56, 56))
		setzen("basis", UDim2.new(1, -16, 0, 264), UDim2.fromOffset(56, 56))
	else
		setzen("feuer", UDim2.new(1, -112, 1, -30), UDim2.fromOffset(84, 84))
		setzen("zielen", UDim2.new(1, -30, 1, -102), UDim2.fromOffset(60, 60))
		setzen("laden", UDim2.new(1, -116, 1, -124), UDim2.fromOffset(56, 56))
		setzen("ducken", UDim2.new(1, -206, 1, -30), UDim2.fromOffset(56, 56))
		setzen("sprint", UDim2.new(1, -206, 1, -96), UDim2.fromOffset(56, 56))
		setzen("nutzen", UDim2.new(1, -116, 1, -190), UDim2.fromOffset(56, 56))
		setzen("menue", UDim2.new(1, -16, 0, 108), UDim2.fromOffset(46, 46))
		setzen("tafel", UDim2.new(1, -68, 0, 108), UDim2.fromOffset(46, 46))
		setzen("basis", UDim2.new(1, -16, 0, 160), UDim2.fromOffset(46, 46))
	end
	for _, name in { "feuer", "zielen", "laden", "ducken", "sprint", "nutzen", "menue", "tafel", "basis" } do
		local b = T[name]
		if b then Glas.groesse(b, b.Size.X.Offset) end
	end
end

-- ---------- Roblox-Chat ----------
-- Der Chat liegt über jeder eigenen Anzeige. Solange ein Menü oder ein Vollbild offen ist (Gründe), ist er weg, danach wieder da.
local chatGruende: { [string]: boolean } = {}
Hud.chatAn = true
local function chatSetzen(an: boolean)
	pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Chat, an) end)
	local tcs = game:GetService("TextChatService")
	for _, klasse in { "ChatWindowConfiguration", "ChatInputBarConfiguration" } do
		pcall(function()
			local c: any = tcs:FindFirstChildOfClass(klasse)
			if c then c.Enabled = an end
		end)
	end
end
function Hud.chat(grund: string, weg: boolean)
	chatGruende[grund] = if weg then true else nil
	local an = next(chatGruende) == nil
	if an == Hud.chatAn then return end
	Hud.chatAn = an
	chatSetzen(an)
end
-- Chatfenster klein und durchsichtig, und Roblox' Begrüßung („Gib /? ein …“) bleibt leer. Schreiben und Lesen gehen wie immer.
function Hud.chatRichten()
	local tcs: any = game:GetService("TextChatService")
	pcall(function()
		local c: any = tcs:FindFirstChildOfClass("ChatWindowConfiguration")
		if c then
			c.HeightScale, c.WidthScale, c.TextSize, c.BackgroundTransparency = 0.6, 0.75, 14, 0.6
		end
	end)
	pcall(function()
		tcs.OnIncomingMessage = function(m: any): any
			if m.TextSource == nil and string.find(tostring(m.Text), "/?", 1, true) then
				local e: any = Instance.new("TextChatMessageProperties")
				e.Text = " "
				return e
			end
			return nil
		end
	end)
	chatSetzen(Hud.chatAn)
	-- Allein mit Bots gibt es niemanden zum Schreiben: Chat weg, bis ein zweiter Mensch da ist
	local Sp = game:GetService("Players")
	local function zaehlen(weg: number) Hud.chat("allein", #Sp:GetPlayers() - weg < 2) end
	Sp.PlayerAdded:Connect(function() zaehlen(0) end)
	Sp.PlayerRemoving:Connect(function() zaehlen(1) end) -- der Gehende zählt in der Liste noch mit
	zaehlen(0)
	-- Das Chatfenster kommt manchmal erst nach unserem Ausschalten und zeigt dann doch seine Begrüßung: noch einmal aus- und einschalten
	for _, nach in { 3, 10 } do
		task.delay(nach, function()
			if Hud.chatAn then return end
			chatSetzen(true)
			task.wait()
			chatSetzen(Hud.chatAn)
		end)
	end
end

return Hud
