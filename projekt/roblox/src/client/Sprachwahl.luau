--!strict
-- Sprache wählen: der Knopf mit der Weltkugel oben im Menü und das Glasfenster mit allen Sprachen, jede in ihrem eigenen Namen.
-- Ohne eigene Wahl („auto“) gilt die Einstellung des Spielers in Roblox. Die Wahl merkt sich der Server (Aktion „sprache“, Spielstand.luau).
-- Das Umstellen der Texte selbst macht Text.luau; Gui.luau hängt dieses Fenster ein und meldet die Wahl weiter (G.sprache).
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local Sprache = require(RS.Shared.Sprache)
local Text = require(script.Parent.Text)
local Glas = require(script.Parent.Glas)
local Hud = require(script.Parent.Hud)
local Werk = require(script.Parent.Werk)

local W = {}
W.offen = false
W.wahl = "auto" -- was der Spieler gewählt hat: ein Kürzel oder „auto“
W.HOCH = 40 -- so viele Bildpunkte hoch ist ein Feld mindestens: groß genug für einen Finger

local WEISS = Color3.fromRGB(240, 244, 252)
local KOPF = 58 -- Höhe der Zeile mit Überschrift und „×“
local neu = Werk.neu

local gui: any = nil -- das Menü (Gui.luau), an dem dieses Fenster hängt
local fenster: Frame, rolle: ScrollingFrame, halter: Frame, oeffner: TextButton, auto: TextButton, schluss: TextButton
local masse: UIScale
local sicht = 0 -- so viele Bildpunkte der Liste sieht man auf einmal
local felder: { { code: string, knopf: TextButton } } = {}

-- Sprache nach der Einstellung des Spielers in Roblox; ist sie nicht bekannt, nach dem Gebiet seines Kontos
function W.gebiet(): string
	local ok, g = pcall(function(): any return game:GetService("LocalizationService").RobloxLocaleId end)
	if not ok or type(g) ~= "string" or g == "" then
		ok, g = pcall(function(): any return (Players.LocalPlayer :: any).LocaleId end)
	end
	return Sprache.ausGebiet(if ok and type(g) == "string" then g else nil)
end

-- gewaehlt = kräftig rot; zeigt = bei „Automatisch“ bekommt die Sprache, die dabei herauskommt, einen roten Rand
local function marke(b: TextButton, gewaehlt: boolean, zeigt: boolean)
	b.BackgroundColor3 = if gewaehlt then Glas.AKZENT else WEISS
	b.BackgroundTransparency = if gewaehlt then 0.05 else Glas.KNOPF
	b:SetAttribute("Gewaehlt", if gewaehlt then true else nil)
	local s = b:FindFirstChildOfClass("UIStroke")
	if s then
		s.Color = if zeigt and not gewaehlt then Glas.AKZENT else WEISS
		s.Transparency = if gewaehlt or zeigt then 0.1 else 0.68
		s.Thickness = if gewaehlt or zeigt then 2.2 else 1.4
	end
end
-- Handy: Neben der Weltkugel sind nur 24 bis 37 Bildpunkte frei. Der Name bräche dort mitten im Wort um („Deuts/ch“), darum steht nur das Kürzel da („DE“)
function W.schild()
	if not oeffner then return end
	local code = Text.welche()
	local kurz = if code == "zh-hans" then "简" elseif code == "zh-hant" then "繁" else string.upper(string.match(code, "^%a+") or "") -- beide chinesischen Schriften hießen sonst „ZH“
	oeffner.Text = if Hud.klein then kurz else Sprache.name(code)
end
local function marken()
	W.schild()
	marke(auto, W.wahl == "auto", false)
	for _, f in felder do marke(f.knopf, f.code == W.wahl, f.code == Text.welche()) end
end

-- Größe und Raster: am PC vier Spalten, am Handy drei. Reicht die Höhe nicht, lässt sich die Liste rollen.
function W.platz()
	local cam = workspace.CurrentCamera
	local bild = if cam and cam.ViewportSize then cam.ViewportSize else Vector2.new(1280, 720)
	fenster.Size = if Hud.klein then UDim2.new(0.96, 0, 1, -12) else UDim2.new(0.92, 0, 0.86, -12)
	fenster.Position = UDim2.new(0.5, 0, 0.5, if Hud.klein then 0 else 18)
	local hoch = math.min(560, if Hud.klein then bild.Y - 12 else bild.Y * 0.86 - 12)
	sicht = hoch - KOPF - 12
	local spalten = if Hud.klein then 3 else 4
	local luft = if Hud.klein then 6 else 10
	local reihen = math.ceil(#felder / spalten)
	local h = math.clamp(math.floor((sicht - 4 - reihen * luft) / (reihen + 1)), W.HOCH, 58)
	auto.Position, auto.Size = UDim2.new(), UDim2.new(1, 0, 0, h)
	for i, f in felder do
		local s, z = (i - 1) % spalten, (i - 1) // spalten
		f.knopf.Position = UDim2.new(s / spalten, s * luft / spalten, 0, (z + 1) * (h + luft))
		f.knopf.Size = UDim2.new(1 / spalten, -luft * (spalten - 1) / spalten, 0, h)
	end
	local ganz = (reihen + 1) * h + reihen * luft
	halter.Size = UDim2.new(1, -14, 0, ganz)
	rolle.CanvasSize = UDim2.fromOffset(0, ganz + 4) -- oben und unten 2 Bildpunkte für den Rand der Felder
end

local function gewaehlter(): TextButton
	for _, f in felder do
		if f.code == W.wahl then return f.knopf end
	end
	return auto
end

function W.auf()
	if W.offen then return end
	W.offen = true
	W.platz()
	marken()
	gui.deckt("sprache", true) -- das Menü dahinter ist so lange weg
	fenster.Visible = true
	schluss.Text = if gui.eingabe() == "pad" then "× (B)" else "×"
	masse.Scale = 0.95
	TweenService:Create(masse, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	-- am Handy: gleich dorthin rollen, wo die gewählte Sprache steht
	local b = gewaehlter()
	rolle.CanvasPosition = Vector2.new(0, math.max(0, b.Position.Y.Offset + b.Size.Y.Offset + 4 - sicht))
	gui.padWahl(fenster, b)
end
function W.zu()
	if not W.offen then return end
	W.offen = false
	fenster.Visible = false
	gui.deckt("sprache", false)
	-- Controller: zurück auf den Knopf mit der Weltkugel
	local wahl = GuiService.SelectedObject
	if wahl and wahl:IsDescendantOf(fenster) then GuiService.SelectedObject = nil end
	if gui.menuOffen then gui.padWahl(oeffner.Parent, oeffner) end
end

-- Neue Wahl übernehmen; falsch = so eine Sprache gibt es nicht. Alle Beschriftungen wechseln sofort.
function W.setzen(wahl: any): boolean
	if wahl ~= "auto" and not Sprache.gibt(wahl) then return false end
	W.wahl = wahl
	Text.sprache(if wahl == "auto" then W.gebiet() else wahl)
	marken()
	return true
end

-- g = Gui.luau, grund = seine Anzeige, leiste = Reihe der Menü-Knöpfe, knopf = sein Baustein für Glasknöpfe (mit Schutz gegen Doppeltipps)
function W.start(g: any, grund: ScreenGui, leiste: Frame, knopf: (Instance, string, Color3?, () -> ()) -> TextButton, breite: UDim2)
	gui = g
	oeffner = knopf(leiste, "", nil, W.auf)
	oeffner.Name = "Sprache"
	oeffner:SetAttribute("Fest", true) -- der Name einer Sprache wird nie übersetzt
	oeffner.Size = breite
	oeffner.TextScaled = true
	neu("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 8 }, oeffner)
	-- oben und unten weniger Rand als die Reiter: „Bahasa Indonesia“ braucht am Handy zwei Zeilen
	neu("UIPadding", { PaddingLeft = UDim.new(0, 26), PaddingRight = UDim.new(0, 5), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, oeffner)
	-- Weltkugel links im Knopf: Daran findet ihn auch, wer die eingestellte Sprache nicht lesen kann
	local kugel = neu("Frame", { Name = "Weltkugel", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -20, 0.5, 0), Size = UDim2.fromOffset(17, 17), ZIndex = 13 }, oeffner)
	Glas.symbol(kugel, "welt", 17, WEISS, 13)
	oeffner.LayoutOrder = 98
	oeffner.ZIndex = 12

	fenster = neu("Frame", { Name = "Sprachwahl", AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 15 }, grund)
	neu("UISizeConstraint", { MaxSize = Vector2.new(860, 560) }, fenster)
	masse = neu("UIScale", { Scale = 1 }, fenster)
	Glas.tafel(fenster, 20, Glas.AKZENT, Glas.FENSTER)
	neu("TextButton", { Name = "MausFrei", Modal = true, Selectable = false, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1, AutoButtonColor = false }, fenster) -- gibt die Maus frei
	neu("TextLabel", { Name = "Titel", BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 12), Size = UDim2.new(1, -90, 0, 34), Text = "Sprache wählen", TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = Glas.AKZENT, TextStrokeColor3 = Color3.fromRGB(8, 11, 18), TextStrokeTransparency = 0.3, -- Rot nur mit dunklem Umriss
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }, fenster)
	schluss = knopf(fenster, "×", nil, function()
		Werk.klang("klick")
		W.zu()
	end)
	schluss.Name = "Zu"
	schluss.AnchorPoint = Vector2.new(1, 0)
	schluss.Position, schluss.Size = UDim2.new(1, -14, 0, 9), UDim2.fromOffset(58, 40)
	schluss.TextSize = 20
	schluss.ZIndex = 3
	rolle = neu("ScrollingFrame", { Name = "Liste", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(16, KOPF), Size = UDim2.new(1, -26, 1, -KOPF - 12), CanvasSize = UDim2.new(), ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.Y, Selectable = false, ZIndex = 2 }, fenster)
	halter = neu("Frame", { Name = "Raster", BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 2), Size = UDim2.fromScale(1, 1) }, rolle)
	local function feld(name: string, code: string): TextButton
		local b = knopf(halter, name, nil, function()
			Werk.klang("klick")
			gui.sprache(code, true)
			W.zu()
		end)
		b.Name = "Sprache_" .. code
		b.TextScaled = true
		neu("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 9 }, b)
		neu("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, b)
		return b
	end
	auto = feld("Automatisch (wie in Roblox eingestellt)", "auto")
	for _, l in Sprache.LISTE do
		local b = feld(l.name, l.code)
		b:SetAttribute("Fest", true)
		table.insert(felder, { code = l.code, knopf = b })
	end
	W.platz()
	marken()
	-- Stellt jemand Roblox während des Spiels um, geht „Automatisch“ mit
	pcall(function()
		game:GetService("LocalizationService"):GetPropertyChangedSignal("RobloxLocaleId"):Connect(function()
			if W.wahl == "auto" and W.gebiet() ~= Text.welche() then gui.sprache("auto") end
		end)
	end)
end

return W
