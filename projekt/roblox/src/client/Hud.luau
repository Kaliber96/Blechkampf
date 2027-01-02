--!strict
-- Bausteine der Anzeige im Match: Lebensbalken, Munition mit Nachlade-Ring, Punkteband oben, Abschuss-Liste, Schadensrichtung.
-- Gui.luau hängt sie ein. Alle Orte und Größen stehen in Hud.anordnen – für Handy, kleine Fenster, Tablet und PC an einer Stelle.
-- Aussehen seit R-3.3: durchsichtiges Glas (Glas.luau) statt grauer Kästen.
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local RkAlle = require(RS.Shared.RkAlle)
local Sprache = require(RS.Shared.Sprache)
local R = require(RS.Shared.Regeln)
local Glas = require(script.Parent.Glas)
local Vollbild = require(script.Parent.Vollbild)
local HudBild = require(script.Parent.HudBild) -- Zeichnungen: Waffen, Roboterkopf, Kopftreffer
local Leistung = require(script.Parent.Leistung)

local Hud = {}
Hud.BG = Color3.fromRGB(18, 23, 34)
Hud.BG2 = Color3.fromRGB(32, 40, 58)
Hud.AKZENT = Glas.AKZENT
Hud.WEISS = Color3.fromRGB(240, 244, 252)
Hud.GRAU = Color3.fromRGB(154, 166, 191)
Hud.BLASS = Color3.fromRGB(214, 223, 241) -- Nebensächliches auf klarem Glas: GRAU verschwindet dort vor hellem Grund
Hud.ROT = Color3.fromRGB(255, 90, 78)
Hud.GRUEN = Color3.fromRGB(110, 226, 110)
Hud.BLAU = Color3.fromRGB(110, 190, 255)
local FETT = Enum.Font.GothamBold
local ZAHL = Enum.Font.GothamBlack -- große Zahlen: Leben, Munition, Uhr, Punkte
local BG, AKZENT, WEISS, ROT, GRUEN, BLAU = Hud.BG, Hud.AKZENT, Hud.WEISS, Hud.ROT, Hud.GRUEN, Hud.BLAU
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

-- Bewegung gibt es nur als Antwort auf ein Ereignis (Schuss, Treffer, Abschuss, Sekunde der Schlussuhr) und nie auf „Niedrig“
local function regt(): boolean return Leistung.stufe >= 2 end
-- Springt auf den Wert von und federt in den Ruhewert zurück
local function stoss(o: any, sek: number, von: { [string]: any }, ruhe: { [string]: any }, stil: Enum.EasingStyle?)
	if not regt() then return end
	for k, v in von do o[k] = v end
	TweenService:Create(o, TweenInfo.new(sek, stil or Enum.EasingStyle.Back, Enum.EasingDirection.Out), ruhe):Play()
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
local kopfKreis: Frame, kopfRand: UIStroke, kopfSchein: any, lebenRand: UIStroke
local gesicht: any -- der eigene Roboter (HudBild.kopf)
local westeTraeger: { Frame } = {}
local ruestStufen: { Frame } = {}
local muni: TextLabel, muniVon: TextLabel, muniName: TextLabel
local muniSprung: UIScale
-- Magazin als Reihe kleiner Striche: bis 30 Schuss ein Strich je Schuss, darüber steht jeder Strich für mehrere
local MAGAZIN = 30
local magazin: Frame
local patronen: { Frame } = {}
local magazinBreit = 138 -- Bildpunkte (Hud.anordnen)
local muniRand: UIStroke, waffenBild: any
local bildB, bildH = 78, 28 -- Kasten für das Waffenbild
local ring: Frame
local ringStrich: UIStroke, ringLauf: UIGradient?
local RING = 16
local insel: Frame, kapsel: Frame, uhr: TextLabel, unten: TextLabel
local untenNeu: (() -> ())? = nil -- Grund hinter der Zeile „Platz 3 von 6“ neu messen
type Seite = { f: Frame, name: TextLabel, wert: TextLabel, balken: Frame, platte: Frame, sprung: UIScale, stand: string, zahl: number?, knapp: boolean }
local kapselRand: UIStroke, kapselSprung: UIScale, uhrRest: Frame
local seiten: { Seite } = {}
local feed: Frame
local zeilen: { { l: TextLabel, rand: UIStroke, nr: number, mass: TextLabel, bild: any, kopf: Frame?, sprung: UIScale } } = {}
local pfeile: { { f: Frame, s: UIStroke } } = {}
local HELL_DUNKEL = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 160, 178)) -- Glanz auf farbigen Balken
local ROEHRE = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.36, Color3.fromRGB(236, 238, 244)), ColorSequenceKeypoint.new(0.42, Color3.fromRGB(196, 200, 212)), ColorSequenceKeypoint.new(1, Color3.fromRGB(118, 122, 142)) }) -- Lichtkante wie auf Glas
-- Eine Patrone von oben nach unten: rote Spitze, Rille, Hülse aus Stahl
local PATRONE = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 96, 84)), ColorSequenceKeypoint.new(0.36, Color3.fromRGB(255, 70, 66)), ColorSequenceKeypoint.new(0.38, Color3.fromRGB(70, 74, 92)), ColorSequenceKeypoint.new(0.46, Color3.fromRGB(70, 74, 92)), ColorSequenceKeypoint.new(0.48, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, Color3.fromRGB(176, 184, 204)) })

function Hud.bauen(hud: Frame)
	-- Leben: der Kopf des eigenen Roboters in seiner Farbe (er nimmt sichtbar Schaden und trägt seinen Helm), große Zahl, darunter der Balken als Glasröhre
	-- mit feinen Marken je Zehntel. Der helle Teil dahinter zeigt, was der letzte Treffer gekostet hat, und läuft dann nach; rechts die Weste
	local leben = rahmen(hud, "Leben", BG, 0, { AnchorPoint = Vector2.new(0, 1) })
	lebenRand = Glas.tafel(leben, 15)
	T.leben = leben
	kopfKreis = rahmen(leben, "Kopf", BG, 0.1, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 27, 0.5, 0), Size = UDim2.fromOffset(44, 44), ZIndex = 2 })
	neu("UICorner", { CornerRadius = UDim.new(1, 0) }, kopfKreis)
	kopfRand = neu("UIStroke", { Color = ROT, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, kopfKreis)
	pcall(function() kopfSchein = neu("UIShadow", { Color = ROT, Transparency = 1, BlurRadius = UDim.new(0, 16), ShowBehindParent = false }, kopfKreis) end) -- glüht bei wenig Leben
	gesicht = HudBild.kopf(kopfKreis, 3)
	HudBild.kopfFarbe(gesicht, ROT)
	Glas.stufe(gesicht.k, 0)
	lebenZahl = schrift(leben, "Zahl", 22, WEISS, LINKS, { Text = "100", Font = ZAHL, Position = UDim2.fromOffset(43, 4), Size = UDim2.fromOffset(56, 22), TextStrokeTransparency = 0.8 })
	lebenVon = schrift(leben, "Von", 12, Hud.BLASS, LINKS, { Text = "", Position = UDim2.fromOffset(92, 9), Size = UDim2.fromOffset(40, 15) })
	ruestText = schrift(leben, "Ruestung", 11, BLAU, RECHTS, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -31, 0, 8), Size = UDim2.fromOffset(88, 12), TextStrokeTransparency = 1 })
	-- die Weste als Zeichnung: zwei Träger und drei Panzerplatten übereinander, so viele leuchten, wie sie Stufen hat
	for i, x in { -21, -14 } do
		westeTraeger[i] = rahmen(leben, "Traeger", BLAU, 0, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(1, x, 0, 3), Size = UDim2.fromOffset(4, 5), Visible = false, ZIndex = 2 })
	end
	for i = 1, 3 do
		local s = rahmen(leben, "Weste" .. i, BLAU, 0.65, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(1, -17.5, 0, 2 + i * 5), Size = UDim2.fromOffset(if i == 1 then 15 elseif i == 2 then 13 else 11, 4), Visible = false, ZIndex = 2 })
		rund(s, 1)
		ruestStufen[i] = s
	end
	local spur = rahmen(leben, "Spur", Color3.fromRGB(8, 11, 20), 0.3, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 43, 1, -8), Size = UDim2.new(1, -56, 0, 8), ZIndex = 2 })
	T.lebenSpur = spur
	rund(spur, 4)
	lebenNach = rahmen(spur, "Nachzug", Color3.fromRGB(255, 225, 205), 0.05, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	rund(lebenNach, 4)
	lebenLang = rahmen(spur, "Balken", GRUEN, 0, { Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	rund(lebenLang, 4)
	neu("UIGradient", { Color = ROEHRE, Rotation = 90 }, lebenLang)
	for i = 1, 9 do rahmen(spur, "Marke", Color3.fromRGB(8, 11, 20), if i == 5 then 0.25 else 0.6, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(i / 10, 0), Size = UDim2.new(0, 1, 1, 0), ZIndex = 4 }) end

	-- Munition: Name der Waffe, große Zahl, kleines „/ Magazin“, darunter das Magazin als Striche
	local karte = rahmen(hud, "MunitionKarte", BG, 0, { AnchorPoint = Vector2.new(1, 1) })
	muniRand = Glas.tafel(karte, 15)
	T.muni = karte
	-- links die Waffe von der Seite; der Halter bekommt den Rückstoß (Hud.schuss)
	waffenBild = HudBild.waffeNeu(karte, 1)
	muniName = schrift(karte, "Name", 13, WEISS, RECHTS, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -13, 0, 5), Size = UDim2.new(1, -24, 0, 14), TextScaled = true, TextStrokeTransparency = 0.85 })
	neu("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 6 }, muniName) -- „Scharfschützengewehr“ passt sonst nicht hinein
	muni = schrift(karte, "Zahl", 34, WEISS, RECHTS, { Font = ZAHL, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -52, 1, -12), Size = UDim2.new(1, -56, 1, -26), TextStrokeTransparency = 0.8 })
	muniSprung = neu("UIScale", { Scale = 1 }, muni)
	muniVon = schrift(karte, "Von", 14, Hud.BLASS, LINKS, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -14), Size = UDim2.fromOffset(41, 16) })
	magazin = rahmen(karte, "Magazin", BG, 1, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -26, 0, 4), ZIndex = 2 })
	table.clear(patronen) -- sie entstehen in striche, so viele wie die Waffe braucht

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
	kapselRand = Glas.tafel(kapsel, nil, AKZENT)
	kapselSprung = neu("UIScale", { Scale = 1 }, kapsel)
	-- die letzten 30 Sekunden: ein Strich unter der Uhr brennt von beiden Seiten ab
	uhrRest = rahmen(kapsel, "Rest", Glas.ACHTUNG, 0, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.new(0.6, 0, 0, 2), Visible = false, ZIndex = 4 })
	uhr = schrift(kapsel, "Uhr", 21, WEISS, MITTE, { Font = ZAHL, Size = UDim2.fromScale(1, 1), ZIndex = 4, TextStrokeTransparency = 0.85 })
	passend(uhr, 21, 11) -- „Pause“ ist in manchen Sprachen länger als die Kapsel
	unten = schrift(band, "Unten", 13, WEISS, MITTE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 0, 0, 15), TextStrokeTransparency = Glas.UMRISS, ZIndex = 2 })
	passend(unten, 13, 8)
	-- Glas hinter der Zeile, genau so breit wie der Text: Sonst liest man sie vor Schildern und hellem Himmel nicht
	local grund = rahmen(band, "UntenGrund", Glas.GRUND, 0.86, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -7), Size = UDim2.fromOffset(0, 18), ZIndex = 1, Visible = false })
	rund(grund, 9)
	local function breite()
		local b = unten.TextBounds.X / math.max(0.1, unten.AbsoluteSize.Y / 15) -- Bildpunkte zurück in Maße dieser Anzeige (sie wird je Bildschirm vergrößert)
		grund.Visible = unten.Text ~= "" and b > 0 and unten.Visible
		grund.Size = UDim2.fromOffset(b + 22, 18)
	end
	pcall(function() unten:GetPropertyChangedSignal("TextBounds"):Connect(breite) end)
	untenNeu = breite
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
		wert.TextXAlignment = MITTE
		-- Wer führt, dessen Zahl steht dunkel auf einer hellen Platte in seiner Farbe
		local platte = rahmen(f, "Vorn", WEISS, 0, { AnchorPoint = Vector2.new(innen, 0.5), Position = UDim2.new(innen, if links then -6 else 6, 0.5, 0), Size = UDim2.fromOffset(30, 21), Visible = false, ZIndex = 2 })
		rund(platte, 7)
		seiten[i] = { f = f, name = name, wert = wert, balken = balken, platte = platte, sprung = neu("UIScale", { Scale = 1 }, wert), stand = "?", zahl = nil, knapp = false }
	end

	-- Abschuss-Liste rechts oben: fünf Zeilen aus dem Vorrat. Das Waffenbild einer Zeile entsteht erst mit dem ersten Abschuss
	feed = rahmen(hud, "Abschuesse", BG, 1, { AnchorPoint = Vector2.new(1, 0) })
	T.feed = feed
	neu("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3), HorizontalAlignment = Enum.HorizontalAlignment.Right }, feed)
	for i = 1, 5 do
		local l: TextLabel = neu("TextLabel", { Name = "Zeile", Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, RichText = true, Text = "",
			TextSize = 14, Font = FETT, TextColor3 = WEISS, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false }, feed)
		local rand = Glas.tafel(l, 11, WEISS, 0.4)
		neu("UISizeConstraint", { MaxSize = Vector2.new(380, 22) }, l)
		neu("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, l)
		-- unsichtbar, aber genau so breit wie der Name des Schützen: Rechts daran hängt das Waffenbild, ohne dass jemand Schrift ausmessen muss
		local mass = schrift(l, "Mass", 14, WEISS, LINKS, { Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, TextTransparency = 1, TextStrokeTransparency = 1 })
		mass:SetAttribute("Fest", true)
		zeilen[i] = { l = l, nr = 0, rand = rand, mass = mass, bild = nil, kopf = nil, sprung = neu("UIScale", { Scale = 1 }, l) }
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
local fuellTween: Tween? = nil
local lebenArt, lebenMax, lebenStellen = -1, -1, 0
local HEIL, WUND = Color3.fromRGB(214, 255, 206), Color3.fromRGB(255, 225, 205)
function Hud.leben(hp: number, max: number)
	local f = math.clamp(hp / math.max(1, max), 0, 1)
	local art = if f > 0.5 then 3 elseif f > 0.25 then 2 elseif f > 0 then 1 else 0
	if art ~= lebenArt then -- heilt man langsam, ändert sich sonst jedes Bild nur die Länge
		lebenArt = art
		local farbe = if art == 3 then GRUEN elseif art == 2 then Glas.ACHTUNG else ROT
		lebenLang.BackgroundColor3 = farbe
		lebenZahl.TextColor3 = if art == 3 then WEISS else farbe
		lebenZahl.TextStrokeTransparency = if art >= 2 then Glas.UMRISS else 0.2 -- Rot verschwimmt mit hellem Grund hinter dem Glas: dunkler Umriss
		-- ein Viertel oder weniger: Der Kopf glüht, die Tafel bekommt einen dicken roten Rand (auch ohne Farbe zu sehen)
		local knapp = art == 1
		lebenRand.Color, lebenRand.Thickness = if knapp then ROT else WEISS, if knapp then 2.4 else 1.3
		kopfRand.Color, kopfRand.Thickness = if knapp then ROT else Hud.eigen, if knapp then 3 else 2
		if kopfSchein then kopfSchein.Transparency = if knapp then 0.1 else 1 end
	end
	local stellen = if hp > 99 then 3 elseif hp > 9 then 2 else 1
	if stellen ~= lebenStellen then -- „/ 100“ steht dicht hinter der Zahl
		lebenStellen = stellen
		lebenVon.Position = UDim2.fromOffset(lebenZahl.Position.X.Offset + 8 + lebenZahl.TextSize * 0.64 * stellen, lebenZahl.TextSize - 12)
	end
	setze(lebenZahl, tostring(math.ceil(hp)))
	if max ~= lebenMax then
		lebenMax = max
		setze(lebenVon, if max > 1 then "/ " .. math.floor(max + 0.5) else "")
	end
	if f == lebenF then return end
	if nachTween then
		nachTween:Cancel()
		nachTween = nil
	end
	if fuellTween then
		fuellTween:Cancel()
		fuellTween = nil
	end
	local ziel = UDim2.fromScale(f, 1)
	if f < lebenF then
		-- der helle Balken bleibt kurz stehen und zieht dann nach: So sieht man, wie viel der Treffer gekostet hat
		lebenLang.Size = ziel
		lebenNach.BackgroundColor3 = WUND
		local t = TweenService:Create(lebenNach, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.3), { Size = ziel })
		nachTween = t
		t:Play()
		if f > 0 then stoss(kopfKreis, 0.4, { Rotation = -14 * math.min(1, 0.4 + (lebenF - f) * 3) }, { Rotation = 0 }, Enum.EasingStyle.Elastic) end
	elseif f - lebenF > 0.04 and regt() then
		-- Heilung: Der helle Teil zeigt gleich, wie weit es geht, die Farbe läuft hinterher
		lebenNach.BackgroundColor3 = HEIL
		lebenNach.Size = ziel
		local t = TweenService:Create(lebenLang, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = ziel })
		fuellTween = t
		t:Play()
	else
		lebenLang.Size, lebenNach.Size = ziel, ziel
	end
	lebenF = f
	Glas.stufe(gesicht.k, if f <= 0 then 3 elseif f <= 0.25 then 2 elseif f <= 0.6 then 1 else 0)
end
-- Farbe des eigenen Roboters (im Team die des Teams)
Hud.eigen = ROT
function Hud.eigeneFarbe(c: Color3?)
	local farbe = c or ROT
	if farbe == Hud.eigen then return end
	Hud.eigen = farbe
	HudBild.kopfFarbe(gesicht, farbe:Lerp(WEISS, 0.12)) -- auch ein schwarzer Roboter hebt sich vom dunklen Glas ab
	if lebenArt ~= 1 then kopfRand.Color = farbe end
end

-- Weste: anteil = so viel Schaden kommt noch durch (0,82 = 18 % weniger). Drei Kästchen für die drei Stufen im Arsenal.
-- kopf = so stark wirken Kopftreffer (weniger als sonst: Man trägt einen Helm, dann sitzt er auch auf dem Kopf neben dem Balken)
local ruestZuletzt, ruestKlein, helmAn = -1, false, false
function Hud.ruestung(anteil: number?, kopf: number?)
	local helm = kopf ~= nil and kopf < R.KOPF
	if helm ~= helmAn then
		helmAn = helm
		HudBild.kopfHelm(gesicht, helm)
	end
	local weg = math.floor((1 - math.clamp(anteil or 1, 0, 1)) * 100 + 0.5)
	if weg == ruestZuletzt and ruestKlein == Hud.klein then return end
	ruestZuletzt, ruestKlein = weg, Hud.klein
	for _, t in westeTraeger do t.Visible = weg > 0 end
	local stufe = 0
	for i = 2, #D.WESTE do
		if weg >= math.floor((1 - D.WESTE[i].a) * 100 + 0.5) then stufe = i - 1 end
	end
	if weg > 0 and stufe == 0 then stufe = 1 end
	ruestText.Text = if weg <= 0 then "" elseif Hud.klein then "−" .. weg .. " %" else "Weste −" .. weg .. " %" -- auf kleinen Bildern sagt es die Zeichnung
	for i, s in ruestStufen do
		s.Visible = weg > 0
		s.BackgroundTransparency = if i <= stufe then 0 else 0.78
	end
end

-- ---------- Munition ----------
local muniA, muniM = -1, -1
local magN, magVoll, magFarbe = -1, -1, WEISS
-- Patronen im Magazin: n = wie viele es gibt, voll = wie viele leuchten. Geändert wird nur, was sich wirklich ändert (Dauerfeuer!)
local function fuellen(voll: number, farbe: Color3)
	if voll == magVoll and farbe == magFarbe then return end
	for i = 1, magN do
		local an = i <= voll
		if magVoll < 0 or farbe ~= magFarbe or an ~= (i <= magVoll) then
			patronen[i].BackgroundColor3 = if an then farbe else WEISS
			patronen[i].BackgroundTransparency = if an then 0 else 0.8
		end
	end
	magVoll, magFarbe = voll, farbe
end
local function rest(ammo: number, mag: number): number
	return if ammo <= 0 then 0 else math.clamp(math.ceil(ammo / math.max(1, mag) * magN - 1e-6), 1, magN)
end
local function striche(ammo: number, mag: number, farbe: Color3)
	local n = math.clamp(mag, 1, MAGAZIN)
	if n ~= magN then
		-- rechtsbündig unter der Zahl; wenige Patronen sind dicker, aber nie breite Balken
		local schritt = math.min(magazinBreit / n, if magazin.Size.Y.Offset > 8 then 8.5 else 6.5)
		for i = 1, math.max(n, #patronen) do
			local p = patronen[i]
			if not p then -- erst anlegen, wenn eine Waffe so viele braucht
				p = rahmen(magazin, "Patrone", WEISS, 0, { ZIndex = 2 })
				local c: any = neu("UICorner", { CornerRadius = UDim.new(0, 3) }, p) -- oben rund, unten der flache Boden der Hülse
				pcall(function() c.BottomLeftRadius, c.BottomRightRadius = UDim.new(0, 1), UDim.new(0, 1) end)
				neu("UIGradient", { Color = PATRONE, Rotation = 90 }, p)
				patronen[i] = p
			end
			p.Visible = i <= n
			p.Position = UDim2.new(1, -(n - i + 1) * schritt, 0, 0)
			p.Size = UDim2.new(0, schritt - math.min(3, schritt * 0.34), 1, 0)
		end
		magN, magVoll = n, -1
	end
	fuellen(rest(ammo, mag), farbe)
end
-- Rückstoß am Waffenbild: ein kurzer Ruck je Schuss, immer dieselbe Bewegung (bei Dauerfeuer keine neuen Objekte)
local ruckTween: Tween? = nil
local bildOrt, bildTief = UDim2.new(), false
local function bildSetzen()
	bildOrt = UDim2.new(0, 10 + bildB / 2, 0, 5 + (if bildTief then 12 else 0) + (if bildTief then bildH - 12 else bildH) / 2)
	waffenBild.k.Position, waffenBild.k.Rotation = bildOrt, 0
	ruckTween = TweenService:Create(waffenBild.k, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = bildOrt, Rotation = 0 })
end
local function ruck(stark: number)
	local t = ruckTween
	if not regt() or not t then return end
	waffenBild.k.Position = bildOrt + UDim2.fromOffset(5 * stark, 0)
	waffenBild.k.Rotation = 7 * stark
	t:Play()
end
function Hud.magazin(): (number, number) return magVoll, magN end
local laedtGerade, muniFarbe = false, WEISS
local muniArt = -1 -- 0 leer, 1 wenig, 2 genug
function Hud.munition(ammo: number, mag: number, name: string, art: string?)
	if not T.muni.Visible and not Hud.wahlDeckt then T.muni.Visible = true end
	if ammo ~= muniA or mag ~= muniM then -- läuft jedes Bild: nur neu setzen, wenn sich die Zahl ändert
		local schuss = mag == muniM and ammo < muniA
		muniA, muniM = ammo, mag
		muni.Text = tostring(ammo)
		muniVon.Text = "/ " .. mag
		local stufe = if ammo == 0 then 0 elseif ammo <= mag * 0.25 then 1 else 2
		local farbe = if stufe == 0 then ROT elseif stufe == 1 then Glas.ACHTUNG else WEISS
		if stufe ~= muniArt then
			muniArt, muniFarbe = stufe, farbe
			muni.TextColor3 = farbe
			muni.TextStrokeTransparency = if stufe == 0 then 0.2 else Glas.UMRISS -- wie die Lebenszahl
			-- wenig oder leer: dicker Rand in der Farbe der Zahl
			muniRand.Color, muniRand.Thickness = farbe, if stufe == 2 then 1.3 else 2.4
			for _, f in waffenBild.teile do f.BackgroundTransparency = if stufe == 0 then 0.55 else 0 end
			if schuss and stufe < 2 then stoss(muniSprung, 0.3, { Scale = 1.35 }, { Scale = 1 }) end
		end
		if not laedtGerade or math.clamp(mag, 1, MAGAZIN) ~= magN then striche(ammo, mag, farbe) end
		if schuss then ruck(if stufe == 0 then 1.4 else 1) end
	end
	if art then
		-- Unter einem langen Namen liegt das Bild tiefer; drei Ziffern brauchen auf kleinen Bildern den ganzen Platz
		local tief = #name > 13
		local breit = if mag >= 100 and Hud.klein then bildB - 16 else bildB
		HudBild.waffeZeigen(waffenBild, if breit < 22 then "" else art, breit, if tief then bildH - 12 else bildH, false, true)
		if tief ~= bildTief then
			bildTief = tief
			bildSetzen()
		end
	end
	setze(muniName, name)
end
function Hud.keineWaffe()
	Hud.laden(nil)
	if not T.muni.Visible and muniA == -1 then return end -- läuft in der Lobby jedes Bild
	T.muni.Visible = false
	muniA, muniM = -1, -1
	muniArt = -1
	if muniName.Text == "" then return end -- läuft in der Lobby jedes Bild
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
	-- In der Tafel füllt sich das Magazin mit: Patrone für Patrone, die Zahl tritt so lange zurück
	if laedtGerade ~= (fein >= 0) then
		laedtGerade = fein >= 0
		ring.Visible = laedtGerade
		muni.TextTransparency = if laedtGerade then 0.5 else 0
	end
	if muniM > 0 then
		if fein < 0 then striche(muniA, muniM, muniFarbe) else fuellen(math.max(rest(muniA, muniM), math.floor(a * magN)), WEISS) end
	end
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
for i = 3, RkAlle.ZAHL do Hud.TEAM[i] = Color3.fromHex(D.TEAMFARBEN[i][1]) end -- Raketenkrieg „Alle gegen alle“: je Stellung eine Farbe
-- Gibt es zwei Teams? (im Raketenkrieg nur ohne „Alle gegen alle“)
function Hud.zweiTeams(s: any): boolean return s.modus == "tdm" or (s.modus == "rk" and not s.alle) end

-- Eigener Platz in der Tafel (der Server schickt sie schon sortiert)
function Hud.platz(s: any, uid: number): (number?, any)
	for i, e in s.tafel or {} do
		if e.uid == uid then return i, e end
	end
	return nil, nil
end

-- spieler = name ist der Name eines Mitspielers; zahl = Punkte als Zahl (nur, wo man sie einzeln sammelt); vorn = führt allein; knapp = es fehlt nur noch ein Punkt (Raketenkrieg: der Kern ist fast zerstört)
export type BandSeite = { name: string, spieler: boolean?, wert: string, anteil: number, farbe: Color3, zahl: number?, vorn: boolean?, knapp: boolean? }
-- Trägt ein, wer führt und wem nur noch ein Punkt fehlt
local function spannung(l: BandSeite?, r: BandSeite?, ziel: number?)
	for i, b in { l or false, r or false } :: { any } do
		local gegen: any = if i == 1 then r else l
		if b then
			b.vorn = gegen ~= nil and b.anteil > gegen.anteil
			b.knapp = if ziel then ziel > 1 and b.zahl == ziel - 1 else b.anteil <= 0.25
		end
	end
	return l, r
end
-- Lobby: Wo stimmen die anderen? Die beliebtesten Spielarten, damit sich acht Leute auf sieben Portale einigen; leer, solange niemand gestimmt hat
function Hud.wahlZeile(s: any, hoechstens: number): string
	type Eintrag = { n: number, i: number, name: string }
	local l: { Eintrag } = {}
	for i, w in s.wahl or {} do
		local n = tonumber((s.stimmen or {})[i]) or 0
		if n > 0 then table.insert(l, { n = n, i = i, name = tostring(w.modusName) }) end
	end
	table.sort(l, function(a: Eintrag, b: Eintrag) return if a.n ~= b.n then a.n > b.n else a.i < b.i end)
	local t: { string } = {}
	if s.meineStimme == nil and #l > 0 then t[1] = "Stimm ab" end -- er selbst fehlt noch
	for i = 1, math.min(hoechstens - #t, #l) do table.insert(t, l[i].name .. ": " .. l[i].n) end
	return table.concat(t, "  ·  ")
end
-- Was steht im Band? (reine Rechnung, damit die Prüfungen sie ansehen können)
function Hud.bandBild(s: any, uid: number): (BandSeite?, BandSeite?, string)
	if s.phase == "pause" then
		local stand = Hud.wahlZeile(s, if Hud.klein then 2 else 3)
		if s.serie then return nil, nil, "Runde " .. s.serie.nr + 1 .. " von " .. s.serie.von end
		if s.privat then return nil, nil, if s.privat.gast then "Starte die Runde im Menü" else "Der Gastgeber startet die Runde" end
		return nil, nil, if stand == "" then "Tritt auf ein Portal und stimm ab" else stand
	end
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
	if s.modus == "rk" and s.alle then
		-- links der eigene Kern, rechts der, auf den die eigenen Raketen gehen
		local function kern(i: any, name: string, spieler: boolean): BandSeite?
			local x = if type(i) == "number" and s.rk and s.rk.seiten then s.rk.seiten[i + 1] else nil
			if not x or x.leer then return nil end
			return { name = name, spieler = spieler, farbe = Hud.TEAM[i + 1], anteil = x.hp / math.max(1, x.mhp or x.hp),
				wert = if x.neu then "neu in " .. x.neu .. " s" else zahl(x.hp) .. (if x.sh > 0 then " +" .. zahl(x.sh) else "") .. (if x.emp > 0 then " EMP" else "") }
		end
		local wen = s.rk and s.rk.ziel
		local l, r = spannung(kern(s.rk and s.rk.team, "Dein Kern", false), kern(wen, if wen then tostring(s.rk.seiten[wen + 1].name) else "", true))
		return l, r, mit(platzText, if ich then "Punkte: " .. ich.punkte else "", if s.rk and s.rk.endspurt then "ENDSPURT" else "")
	elseif s.modus == "rk" and s.rk and s.rk.seiten and s.rk.seiten[1] then
		local function basis(i: number): BandSeite
			local x = s.rk.seiten[i]
			return { name = if i == 1 then "Rot" else "Blau", farbe = Hud.TEAM[i], anteil = x.hp / math.max(1, x.mhp or x.hp), wert = zahl(x.hp) .. (if x.sh > 0 then " +" .. zahl(x.sh) else "") .. (if x.emp > 0 then " EMP" else "") }
		end
		local rot, blau = spannung(basis(1), basis(2))
		return rot, blau, mit(platzText, if s.rk.endspurt then "ENDSPURT" else "", if s.rk.funk and s.rk.funk.o >= 0 then "Funkturm: " .. (if s.rk.funk.o == 0 then "Rot" else "Blau") else "")
	elseif s.modus == "tdm" then
		local ziel = math.max(1, tonumber(s.ziel) or 1)
		local function team(i: number, name: string): BandSeite
			return { name = name, wert = tostring(s.teams[i]), anteil = s.teams[i] / ziel, farbe = Hud.TEAM[i], zahl = tonumber(s.teams[i]) }
		end
		local rot, blau = spannung(team(1, "Rot"), team(2, "Blau"), ziel)
		return rot, blau, mit(platzText, "Ziel: " .. s.ziel)
	elseif s.modus == "zm" then
		local ziele = s.zm and s.zm.kauf and s.zm.kauf.ziele
		local auf = ziele and ziele.auf -- läuft gerade ein Auftrag? (ZmZiele)
		return nil, nil, mit(if s.zm and s.zm.pause then "" else "Zombies übrig: " .. tostring(s.zombies), if s.zm then "Ersatz-Akkus: " .. tostring(s.zm.akkus) else "", if auf and auf.phase == "laeuft" and auf.art ~= "heil" then "Auftrag: " .. auf.hat .. "/" .. auf.ziel else "")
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
		return { name = name, spieler = spieler, wert = tostring(wert(e)), anteil = wert(e) / ziel, farbe = e.farbe or WEISS, zahl = wert(e) }
	end
	local links, rechts = spannung(if ich then seite(ich, "Du", false) else nil, if gegner then seite(gegner, tostring(gegner.name), true) else nil, ziel)
	return links, rechts,
		if s.modus == "kl" then mit("Runde " .. tostring(s.runde), platzText, if s.klPhase == "wahl" then "Fähigkeit wählen" else "Ziel: " .. ziel)
		elseif s.modus == "gg" then mit(platzText, "Ziel: Stufe " .. ziel)
		elseif s.modus == "bz" then mit(platzText, "Ziel: " .. ziel, "ein Treffer reicht")
		else mit(platzText, "Ziel: " .. ziel)
end

-- Am Handy ist die Zeile schmal: Namen auf zehn Zeichen kürzen, damit immer beide dastehen (Umlaute und Emojis nicht zerschneiden)
local KURZ = 10
function Hud.kurzName(t: any, zeichen: number?): string
	local KURZ = zeichen or KURZ
	local s = tostring(t)
	if not Hud.klein or Sprache.figur(s) then return s end -- „Schrottkönig“ bleibt ganz, sonst fände ihn der Übersetzer nicht
	local n = utf8.len(s)
	if not n or n <= KURZ then return s end
	local kurz = string.sub(s, 1, (utf8.offset(s, KURZ) :: number) - 1) .. "…"
	Sprache.nameMerken(kurz) -- auch gekürzt ist es ein Name: nie übersetzen
	return kurz
end

local bandBreit, uhrBreit = 420, 84
local TINTE = Color3.fromRGB(16, 20, 32)
local bandKey, uhrArt, uhrSek = "", 0, -1
-- Uhr: in den letzten 30 Sekunden ein dicker Rand und ein Strich, der abbrennt; in den letzten 10 glüht sie. Jede Sekunde schlägt sie einmal
local function uhrSpannung(rest: number?)
	local art = if not rest or rest > 30 or rest <= 0 then 0 elseif rest > 10 then 1 else 2
	if art ~= uhrArt then
		uhrArt = art
		kapselRand.Color, kapselRand.Thickness = if art == 1 then Glas.ACHTUNG else AKZENT, if art == 0 then 1.3 elseif art == 1 then 2 else 3
		kapsel.BackgroundColor3, kapsel.BackgroundTransparency = if art == 2 then ROT else WEISS, if art == 2 then 0.45 else Glas.KLAR
		uhrRest.Visible = art > 0
		uhrRest.BackgroundColor3 = if art == 2 then ROT else Glas.ACHTUNG
	end
	local sek = if art > 0 then math.ceil(rest :: number) else -1
	if sek == uhrSek then return end
	uhrSek = sek
	if art > 0 then
		uhrRest.Size = UDim2.new(0.6 * sek / 30, 0, 0, 2)
		local gross = if art == 2 then 1.16 else 1.05
		stoss(kapselSprung, 0.35, { Scale = gross }, { Scale = 1 }, Enum.EasingStyle.Quad)
	end
end
function Hud.band(s: any, uid: number)
	local l, r, u = Hud.bandBild(s, uid)
	local _, ich = Hud.platz(s, uid)
	if s.phase == "spiel" then Hud.eigeneFarbe(ich and ich.farbe) end
	uhrSpannung(if s.phase == "spiel" and not s.ohneUhr and type(s.rest) == "number" and (s.modus ~= "kl" or s.klPhase == "kampf") then s.rest else nil)
	local mitSeiten = l ~= nil or r ~= nil
	local key = tostring(mitSeiten) .. bandBreit
	if key ~= bandKey then
		bandKey = key
		insel.Visible = mitSeiten
		kapsel.Size = UDim2.new(0, if mitSeiten then uhrBreit elseif bandBreit > 350 then 200 else 160, 1, -20)
	end
	local meine = if s.modus == "tdm" and ich and ich.team == 1 then 2 else 1 -- auf dieser Seite steht die eigene Zahl
	for i, b in { l or false, r or false } :: { any } do
		local x = seiten[i]
		local stand = if b then table.concat({ b.name, b.wert, string.format("%.4f", b.anteil), b.farbe:ToHex(), tostring(b.vorn), tostring(b.knapp), tostring(Hud.klein), bandBreit, Sprache.sprache }, "|") else ""
		-- der letzte Punkt: Seine Zahl schlägt mit jeder Sekunde
		if b and b.knapp and x.knapp and uhrArt < 2 then stoss(x.sprung, 0.4, { Scale = 1.14 }, { Scale = 1 }, Enum.EasingStyle.Quad) end
		if stand == x.stand then continue end -- der Stand kommt jede Sekunde, meist ohne etwas Neues
		x.stand = stand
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
			-- Führung: helle Platte unter der Zahl. Fehlt nur noch ein Punkt, wird sie rot (Raketenkrieg: bei dem, dessen Kern fast zerstört ist)
			x.platte.Visible = b.vorn == true or b.knapp == true
			x.platte.BackgroundColor3 = if b.knapp then AKZENT else farbe:Lerp(WEISS, 0.35)
			x.platte.Size = UDim2.fromOffset(wb + 4, 21)
			x.wert.TextColor3 = if b.vorn and not b.knapp then TINTE else WEISS
			x.wert.TextStrokeTransparency = if b.vorn and not b.knapp then 1 else 0.65
			-- ein Punkt mehr: Die Zahl springt, die eigene kräftig
			if b.zahl and x.zahl and b.zahl > x.zahl then stoss(x.sprung, if i == meine then 0.45 else 0.3, { Scale = if i == meine then 1.7 else 1.3 }, { Scale = 1 }) end
			x.zahl, x.knapp = b.zahl, b.knapp == true
		else
			x.zahl, x.knapp = nil, false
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
-- Platz für das Waffenbild in der Zeile: Leerzeichen (jedes 0,232 der Schriftgröße breit), das Bild liegt genau darüber
local LEER = 0.232
local feedBild, feedHoch, feedLuft = 34, 14, 6
-- Geschätzte Breite eines Namens bei Schriftgröße 1: „WWW“ braucht dreimal so viel wie „ili“
local function schaetze(s: string): number
	local n = 0
	for c in string.gmatch(s, utf8.charpattern) do
		n += if #c > 2 and c ~= "…" then 1 elseif string.find(c, "[MWmw]") then 0.95 elseif string.find(c, "[%u%d]") then 0.72 elseif string.find(c, "[ilj.'|]") then 0.3 else 0.6
	end
	return n
end
-- Kürzt auf kleinen Bildern so weit, dass der Name in platz passt (mindestens drei Zeichen bleiben)
local function nameFuer(t: any, platz: number): string
	local name = Hud.kurzName(t)
	for n = 9, 4, -1 do
		if schaetze(name) <= platz then break end
		name = Hud.kurzName(t, n)
	end
	return name
end
-- ich: 1 = man hat selbst abgeschossen, -1 = man wurde abgeschossen, 0 = andere
function Hud.abschuss(e: any, ich: number)
	feedNr += 1
	local z = zeilen[(feedNr - 1) % #zeilen + 1]
	z.nr = feedNr
	z.l.LayoutOrder = feedNr
	local waffe = D.WAFFEN[tonumber(e.wi) or 0]
	local art = if waffe then waffe.m else "blaster"
	local feedBild = HudBild.waffeBreit(art, feedBild, feedHoch)
	local bildBreit = feedLuft * 2 + feedBild + (if e.kopf then feedHoch + 2 else 0)
	-- Beide Namen teilen sich den Rest der Zeile: Lieber zwei kurze als einer, der den anderen hinausschiebt
	local platz = (T.feed.Size.X.Offset - 24 - bildBreit) / z.l.TextSize
	local opferName = nameFuer(e.opfer, if e.taeter then platz * 0.5 else platz)
	local wer = nameFuer(e.taeter, platz - schaetze(opferName))
	local taeter, opfer = sauber(wer), sauber(opferName)
	-- Dazwischen die Waffe des Schützen, der Lauf zeigt auf das Opfer. Kopftreffer: daneben ein durchschossener Blechschädel
	z.l.Text = if e.taeter then string.format('<font color="%s">%s</font>%s<font color="%s">%s</font>', hex(e.tf), taeter, string.rep(" ", math.ceil(bildBreit / (LEER * z.l.TextSize))), hex(e.of), opfer)
		else string.format('<font color="%s">%s</font> ist zerstört', hex(e.of), opfer)
	-- Arabisch läuft von rechts nach links: Beginnt die Zeile mit einem arabischen Zombie-Namen, stünden Täter und Opfer vertauscht, der Pfeil zeigte aber weiter nach rechts
	z.l.TextDirection = if e.taeter then Enum.TextDirection.LeftToRight else Enum.TextDirection.Auto
	z.l.BackgroundColor3 = if ich > 0 then Color3.fromRGB(96, 255, 160) elseif ich < 0 then Color3.fromRGB(255, 84, 88) else Glas.GRUND
	z.rand.Color = if ich > 0 then GRUEN elseif ich < 0 then ROT else WEISS
	z.rand.Thickness = if ich ~= 0 then 2.4 else 1.3 -- was einen selbst betrifft, hat einen dicken Rand
	if e.taeter then
		z.l.TextXAlignment = LINKS
		z.mass.TextSize = z.l.TextSize
		z.mass.Text = wer
		if not z.bild then z.bild = HudBild.waffeNeu(z.mass, 2, HudBild.KLEIN) end
		HudBild.waffeZeigen(z.bild, art, feedBild, feedHoch, true)
		z.bild.k.Position = UDim2.new(1, feedLuft + feedBild / 2, 0.5, 0)
		if e.kopf then
			local k = z.kopf or HudBild.kopftreffer(z.mass, 2, feedHoch)
			z.kopf = k
			k.Size = UDim2.fromOffset(feedHoch, feedHoch)
			k.Position = UDim2.new(1, feedLuft + feedBild + 2 + feedHoch / 2, 0.5, 0)
		end
	else
		z.l.TextXAlignment = MITTE
	end
	z.mass.Visible = e.taeter ~= nil
	if z.kopf then z.kopf.Visible = e.kopf == true end
	z.l.Visible = true
	if ich ~= 0 then stoss(z.sprung, 0.3, { Scale = 1.18 }, { Scale = 1 }) end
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
Hud.bossZahl = 1 -- so viele Lebensbalken stehen dort untereinander
Hud.menuAuf = false -- Gui.menu
local bildHoch, bildBreit = 720, 1280 -- Größe des Bildschirms (Hud.anordnen)
Hud.wahlUnten = nil :: number? -- Handy, Klassik: Unterkante des Kartenfensters (Gui.kartenLegen); Meldungen stehen darunter, nicht auf den Karten
Hud.wahlDeckt = false -- Handy: Die Karten (oder die Meldung darunter) liegen auf Leben und Munition; so lange sind die weg
Hud.MENU_KLEIN = 34 -- Handy: so groß steht MENÜ während der Kartenwahl in der Titelzeile
Hud.wahlOben = math.huge -- Handy: Oberkante des Kartenfensters
Hud.wahlTief = nil :: number? -- PC, Tablet: Fenster in der Mitte, Meldungen darunter
Hud.tafelUnten = 0 -- PC, Tablet, Klassik: Unterkante der Tafel „Zweikampf“ und Co. (Klmehrbild), Meldungen darunter
Hud.fluchtKarte = false -- Zombies: die Leiste der Flucht, darunter oder an derselben Stelle (Fluchtbild)
Hud.pauseKarte = false -- Zombies: Die Karte „Nächste Welle in …“ steht dort, wo sonst der Balken des Bosses ist (Zmbild)
-- So viel tiefer beginnen Ansagen und Meldungen, solange oben ein Balken oder diese Karte steht
Hud.punkteZu = false -- Handy, Zombies: Der Kaufhinweis steht dort, wo sonst Schaden und XP stehen (ZmOrte)
function Hud.obenBelegt(): number return if Hud.bossDa then (if Hud.handy then 44 else 44 * Hud.bossZahl) else (if Hud.pauseKarte then 54 else 0) + (if Hud.fluchtKarte then 54 else 0) end
local function toastOben(): number
	if Hud.wahlUnten and not Hud.menuAuf then return Hud.wahlUnten end
	if Hud.klein and Hud.menuAuf then return 6 end -- über der Titelzeile des Menüs, nicht über der Abstimmung
	if Hud.wahlTief and not Hud.menuAuf then return Hud.wahlTief end
	if Hud.menuAuf then return math.max(6, math.floor(bildHoch / 2 + 18 - math.min(560, bildHoch * 0.86 - 12) / 2) - 40) end -- PC, Tablet: über dem Menü (Gui.menuPlatz), nicht auf seinen Reitern
	return math.max((if Hud.klein then (if karteDa then 168 else 112) else (if karteDa then 242 else 158)) + Hud.obenBelegt(), if Hud.klein then 0 else Hud.tafelUnten)
end
Hud.menueLinks = nil :: (() -> number)? -- Basismenue.luau: linke Kante des offenen Menüs (PC), sonst sehr groß
function Hud.toasts(tief: boolean?)
	if tief ~= nil then karteDa = tief end
	if T.meldungen then
		local b = math.min(600, bildBreit - 40)
		-- mit der Maus: links neben dem offenen Basis-Menü, nicht auf seinen Zeilen
		local weg = if Hud.menueLinks and not Hud.menuAuf then math.min(0, Hud.menueLinks() - 8 - b / 2 - bildBreit / 2) else 0
		T.meldungen.Position, T.meldungen.Size = UDim2.new(0.5, math.floor(weg), 0, toastOben()), UDim2.fromOffset(b, 70)
	end
	Hud.platzNeu()
end

-- ---------- Handy: Wo ist gerade Platz? ----------
-- Auf kleinen Bildschirmen mit Fingern liegen rechts die Knöpfe und links die Leiste der Spielart. Wer dazwischen etwas zeigen will, fragt nach der breitesten Lücke.
-- Rang: 1 Knöpfe und feste Leisten, 2 Ansage und Startkarte, 3 Tafeln darunter, 4 kleine Zeichen und Fadenkreuz, 5 Meldungen. Jeder weicht nur dem kleineren Rang aus.
Hud.handy = false
-- o: ein Rahmen direkt im Vollbild oder eine Funktion, die links, oben, rechts, unten nennt (nil = gerade nicht da)
Hud.imWeg = {} :: { [string]: { rang: number, o: any, rund: boolean?, start: boolean? } }
local KNOEPFE = { "feuer", "zielen", "laden", "ducken", "sprint", "nutzen", "menue", "tafel", "basis", "kommando", "granate" }
local function kasten(o: any): (number?, number, number, number)
	if type(o) == "function" then return (o :: () -> (number?, number, number, number))() end
	if not o.Visible or not o.Parent then return nil, 0, 0, 0 end
	local b, h = o.Size.X.Scale * bildBreit + o.Size.X.Offset, o.Size.Y.Scale * bildHoch + o.Size.Y.Offset
	local x, y = o.Position.X.Scale * bildBreit + o.Position.X.Offset - o.AnchorPoint.X * b, o.Position.Y.Scale * bildHoch + o.Position.Y.Offset - o.AnchorPoint.Y * h
	return x, y, x + b, y + h
end
-- start: für die Startkarte. Das Kommando und alles mit start = true macht ihr so lange Platz
function Hud.frei(oben: number, unten_: number, rang: number, start: boolean?): (number, number)
	local zu: { { number } } = {}
	local function dazu(o: any, rund_: boolean?)
		if not o then return end
		local x1, y1, x2, y2 = kasten(o)
		if not x1 or y1 >= unten_ or y2 <= oben then return end
		if rund_ then -- ein runder Knopf ist oben und unten schmaler
			local r, my = (x2 - x1) / 2, (y1 + y2) / 2
			local d = my - math.clamp(my, oben, unten_)
			local halb = math.sqrt(math.max(0, r * r - d * d))
			x1, x2 = x1 + r - halb, x2 - r + halb
		end
		table.insert(zu, { x1 - 4, x2 + 4 })
	end
	for _, n in KNOEPFE do
		if not (start and n == "kommando") then dazu(T[n], true) end
	end
	dazu(T.leben)
	dazu(T.muni)
	for _, e in Hud.imWeg do
		if e.rang < rang and not (start and e.start) then dazu(e.o, e.rund) end
	end
	table.sort(zu, function(a: { number }, b: { number }) return a[1] < b[1] end)
	local ab, l, r = 8, 8, 8
	for i = 1, #zu + 1 do
		local bis = if zu[i] then zu[i][1] else bildBreit - 8
		if bis - ab > r - l then l, r = ab, bis end
		if zu[i] then ab = math.max(ab, zu[i][2]) end
	end
	return l, r
end
-- Mitte für etwas, das b breit ist: die Bildmitte, wenn es dort hineinpasst, sonst so nah wie möglich daran
function Hud.mitteIn(l: number, r: number, b: number): number
	return if r - l <= b then (l + r) / 2 else math.clamp(bildBreit / 2, l + b / 2, r - b / 2)
end
-- Gar keine Lücke (offenes Basis-Menü am kleinsten Handy): eine Zeile gleich unter dem Punktestand, dort, wo sonst „Platz 3 von 6“ steht
Hud.ZEILE_OBEN, Hud.ZEILE_HOCH = 34, 23
local zeile: { [string]: boolean } = {}
function Hud.zeile(wer: string, an: boolean)
	if (zeile[wer] == true) == an then return end
	zeile[wer] = if an then true else nil
	local frei_ = next(zeile) == nil
	if unten.Visible ~= frei_ then
		unten.Visible = frei_
		if untenNeu then untenNeu() end
	end
	-- Es ist nur eine Zeile: Die Ansage geht vor der Meldung, die Meldung vor „ZERSTÖRT – weiter in 3“
	if T.meldungen then T.meldungen.Visible = not (zeile.meldung and zeile.ansage) end
	Hud.texteLegen()
end
function Hud.zeileMass(): (UDim2, UDim2) return UDim2.new(0.5, 0, 0, Hud.ZEILE_OBEN), UDim2.fromOffset(bandBreit, Hud.ZEILE_HOCH) end
-- Texte unter dem Fadenkreuz (Startschutz, Nachladen, ZERSTÖRT, KOPFSCHUSS, NUTZEN): am Handy zwischen Leiste und Knöpfen
Hud.texteEng = false -- kein Platz unter dem Fadenkreuz
Hud.textZu = {} :: { [string]: boolean } -- dort steht gerade etwas Wichtigeres (Zombies: der Kaufhinweis)
function Hud.texteLegen()
	if not Hud.handy or not T.zerstoert then return end
	local l, r = Hud.frei(bildHoch / 2 + 40, bildHoch / 2 + 98, 2)
	local eng = r - l < 200
	Hud.texteEng = eng
	local b = math.min(268, r - l)
	local mitte = if eng then bildBreit / 2 else math.clamp(bildBreit / 2 + math.min(0, bildBreit / 2 - 272 - 134), l + b / 2, r - b / 2)
	for _, n in { "zustand", "hinweis", "banner", "eHinweis", "zerstoert" } do
		local o = T[n]
		if not o then continue end
		if n == "zerstoert" and eng then
			local ort, mass = Hud.zeileMass()
			o.Position = if zeile.ansage or zeile.meldung then UDim2.new(0.5, 0, 0, -80) else ort + UDim2.fromOffset(0, Hud.ZEILE_HOCH / 2)
			o.Size = mass
			continue
		end
		if n ~= "zerstoert" then o.Visible = not eng and not Hud.textZu[n] else o.Size = UDim2.fromOffset(b, 34) end
		local p = o.Position
		o.Position = UDim2.new(0, mitte, if n == "eHinweis" then 1 else 0.5, if n == "zerstoert" then 67 else p.Y.Offset)
		if n ~= "zerstoert" then o.Size = UDim2.fromOffset(b, o.Size.Y.Offset) end
	end
end
-- Etwas ist gekommen oder gegangen (Knopf, Menü, Steckbrief …): Alle, die sich danach richten, legen sich neu
Hud.beiPlatz = {} :: { () -> () }
Hud.beiMeldung = nil :: (() -> ())? -- eine neue Meldung ist da (Lohn schiebt seine Zeilen darunter)
function Hud.platzNeu()
	if not Hud.handy then return end
	Hud.texteLegen()
	for _, f in Hud.beiPlatz do f() end
end
for _, n in { "zustand", "hinweis", "banner", "eHinweis" } do -- stehen immer da, zu sehen sind sie nur mit Text
	Hud.imWeg[n] = { rang = 4, o = function(): (number?, number, number, number)
		local o = T[n]
		if not o or o.Text == "" or o.TextTransparency > 0.9 then return nil, 0, 0, 0 end
		return kasten(o)
	end }
end
Hud.imWeg.kreuz = { rang = 4, o = function(): (number?, number, number, number) return bildBreit / 2 - 12, bildHoch / 2 - 12, bildBreit / 2 + 12, bildHoch / 2 + 12 end }
-- Innenleben der beiden Tafeln unten: lh = Höhe der Lebenstafel, mb × mh = Munitionstafel
function Hud.masse(lh: number, mb: number, mh: number)
	local kopf = lh - 6
	kopfKreis.Size, kopfKreis.Position = UDim2.fromOffset(kopf, kopf), UDim2.new(0, 4 + kopf / 2, 0.5, 0)
	local g = math.floor(kopf * 0.82)
	gesicht.k.Size = UDim2.fromOffset(g, g)
	gesicht.k.Position = UDim2.fromScale(0.5, 0.47)
	local x = kopf + 12
	local gr = math.floor(lh * 0.52)
	lebenZahl.Position, lebenZahl.Size, lebenZahl.TextSize = UDim2.fromOffset(x, 3), UDim2.fromOffset(gr * 2.4, gr), gr
	lebenStellen = 0
	T.lebenSpur.Position, T.lebenSpur.Size = UDim2.new(0, x, 1, -7), UDim2.new(1, -x - 12, 0, math.floor(lh * 0.22))
	-- Waffe links, Zahl rechts, Patronen darunter
	local ph = if mh >= 58 then 12 elseif mh >= 50 then 10 else 8
	magazin.Size, magazin.Position = UDim2.new(1, -24, 0, ph), UDim2.new(0.5, 0, 1, -5)
	magazinBreit = mb - 24
	magN = -1
	bildB, bildH = mb - (if mh >= 58 then 102 else 84), mh - ph - 13
	bildSetzen()
	muni.Position, muniVon.Position = UDim2.new(1, if mh >= 58 then -52 else -46, 1, -ph - 5), UDim2.new(1, if mh >= 58 then -8 else -2, 1, if mh >= 50 then -ph - 7 else -ph - 4)
	muni.Size = UDim2.new(1, -56, 1, -ph - 20)
	if muniM > 0 then striche(muniA, muniM, magFarbe) end
end
function Hud.anordnen(breite: number, hoehe: number, touch: boolean)
	local klein = hoehe < 560 or breite < 900
	Hud.klein = klein
	bildHoch, bildBreit = hoehe, breite
	local tablet = touch and math.min(breite, hoehe) > 500
	Hud.handy = klein and touch and not tablet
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
	feedBild, feedHoch, feedLuft = if feedB < 150 then 20 elseif feedB < 200 then 26 elseif klein then 38 else 44, if feedB < 150 then 11 elseif feedB < 200 then 13 else 15, if feedB < 200 then 4 else 6
	setzen("feed", UDim2.new(1, -16, 0, 6), UDim2.fromOffset(feedB, T.feedZeilen * 25))
	for _, z in zeilen do
		z.l.TextSize = if klein then 12 else 14
		z.mass.TextSize = z.l.TextSize;
		(z.l:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint).MaxSize = Vector2.new(feedB, 22)
	end
	setzen("meldungen", UDim2.new(0.5, 0, 0, toastOben()), UDim2.fromOffset(math.min(600, breite - 40), 70))
	-- Leben und Munition: am PC in den Ecken, am Handy nebeneinander links der Knöpfe (die Ecken gehören Daumen und Sprungknopf)
	local rand = if tablet then -376 elseif touch then -270 else -16
	-- mit der Maus ist in den Ecken etwas mehr Platz; auf dem schmalsten Handy (568 px) ragte die Tafel sonst links hinaus
	local eng = touch and breite < 600
	local mb, lb = if eng then 118 elseif not touch then (if klein then 156 else 194) elseif klein then 128 else 164, if eng then 148 elseif not touch then (if klein then 196 else 252) elseif klein then 170 else 236
	local mh, lh = if not touch then (if klein then 50 else 62) elseif klein then 42 else 58, if not touch then (if klein then 50 else 54) elseif klein then 42 else 46
	setzen("muni", UDim2.new(1, rand, 1, -12), UDim2.fromOffset(mb, mh))
	setzen("leben", if touch then UDim2.new(1, rand - mb - 8 - lb, 1, -12) else UDim2.new(0, 16, 1, -12), UDim2.fromOffset(lb, lh))
	Hud.masse(lh, mb, mh)
	-- XP-Balken: am PC unten in der Mitte; am Handy nur als schmaler Strich unter Leben und Munition (Rahmen ragt absichtlich über den Rand)
	setzen("xp", if touch then UDim2.new(1, rand - (mb + 8 + lb) / 2, 1, 6) else UDim2.new(0.5, 0, 1, -4), if touch then UDim2.fromOffset(mb + 8 + lb, 34) else UDim2.new(0.24, 0, 0, 34))
	if T.xp then
		for _, o in T.xp:GetChildren() do
			if o:IsA("TextLabel") or o.Name == "Abzeichen" then o.Visible = not touch end
		end
	end
	lebenVon.Visible = not klein -- dort steht die Weste
	muni.TextSize = if klein then (if touch then 21 else 25) else 32
	muniName.Size = UDim2.new(1, -24, 0, if klein then 11 else 14)
	muniVon.TextSize = if klein then 12 else 14
	-- alles Gemerkte einmal neu eintragen
	bandKey, uhrArt, uhrSek, lebenArt, lebenMax, muniA, muniArt = "", -1, -1, -1, -1, -1, -1
	for _, x in seiten do x.stand = "?" end
	helmAn = false
	HudBild.kopfHelm(gesicht, false)
	ruestZuletzt = -1 -- „Weste“ steht nur auf großen Bildern dabei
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
	setzen("eHinweis", UDim2.new(0.5, mx, 1, if klein then (if touch then -56 else -88) else -120), UDim2.fromOffset(if klein and not touch then 320 else textB, if klein then 20 else 26))
	-- Schrott und eigene Fähigkeiten: über dem Leben; am Handy auf halber Höhe links (unten liegt der Daumen)
	local links = if touch then UDim2.new(0, 18, 0.5, 24) else UDim2.new(0, 18, 1, if klein then -84 else -72)
	setzen("schrott", links, UDim2.fromOffset(if klein then 220 else 420, if klein then 22 else 26))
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
		setzen("granate", UDim2.new(1, -304, 1, -228), UDim2.fromOffset(64, 64)) -- [B]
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
		local gk = if hoehe < 340 then 48 else 56 -- [B] auf den flachsten Handys bleibt er unter der Karte „Nächste Welle“
		setzen("granate", UDim2.new(1, -206, 1, if hoehe < 340 then -153 else -162), UDim2.fromOffset(gk, gk)) -- [B]
		setzen("menue", UDim2.new(1, -16, 0, 108), UDim2.fromOffset(46, 46))
		setzen("tafel", UDim2.new(1, -68, 0, 108), UDim2.fromOffset(46, 46))
		setzen("basis", UDim2.new(1, -16, 0, 160), UDim2.fromOffset(46, 46))
	end
	for _, name in { "feuer", "zielen", "laden", "ducken", "sprint", "nutzen", "menue", "tafel", "basis", "granate" } do
		local b = T[name]
		if b then Glas.groesse(b, b.Size.X.Offset) end
	end
	-- Schaden neben dem Fadenkreuz: Am Handy läge er auf den Knöpfen oder den Meldungen und steht darum links darunter
	local summe: any = T.summe
	if summe then
		summe.AnchorPoint = Vector2.new(if Hud.handy then 1 else 0, 0.5)
		summe.Position = if Hud.handy then UDim2.new(0.5, -8, 0.5, 19) else UDim2.new(0.5, 34, 0.5, -18)
		summe.TextXAlignment = if Hud.handy then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
	end
	for _, n in { "zustand", "hinweis", "banner", "eHinweis" } do
		if T[n] then T[n].Visible = true end
	end
	Hud.texteEng = false
	Hud.platzNeu()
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
