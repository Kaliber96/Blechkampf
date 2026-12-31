--!strict
-- Zombies: der Fahrplan der Schnellbahn. Wer an einer Station E drückt, sieht alle Stationen untereinander wie auf einem Linienplan und sucht sich das Ziel aus:
-- Klick, Tippen, Zifferntaste oder Controller. Entschieden wird hier nichts: Der Server prüft Ort, Strom, Ziel und Punkte noch einmal (ZmKauf.bahnKaufen).
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Glas = require(script.Parent.Glas)
local Text = require(script.Parent.Text)
local Ton = require(script.Parent.Ton)

local F = {}
local rgb = Color3.fromRGB
local BLAU, WEISS, GRAU, DUNKEL = rgb(80, 190, 255), rgb(248, 250, 255), rgb(176, 188, 208), rgb(52, 58, 72)
local FETT, NORMAL = Enum.Font.GothamBold, Enum.Font.GothamMedium
local ZIFFERN: { [Enum.KeyCode]: number } = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6, [Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8,
}
export type Halt = { nr: number, n: string, etage: number, auf: boolean, hier: boolean }
local ETAGE: { [number]: string } = { [-1] = "Keller", [0] = "Erdgeschoss", [1] = "1. Stock", [2] = "2. Stock" }

F.offen = false
F.nr = 0 -- an dieser Station steht man
F.eingabe = nil :: (() -> string)?
local gui: ScreenGui? = nil
local halte: { Halt } = {}
local knoepfe: { [number]: TextButton } = {}
local fahren: ((ziel: number) -> ())? = nil

local function neu(klasse: string, e: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in e do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local function schrift(eltern: Instance, n: string, t: string, gr: number, font: Enum.Font, farbe: Color3, pos: UDim2, groesse: UDim2): TextLabel
	local l: TextLabel = neu("TextLabel", { Name = n, BackgroundTransparency = 1, Text = t, Font = font, TextColor3 = farbe, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Position = pos, Size = groesse, ZIndex = 4 }, eltern)
	neu("UITextSizeConstraint", { MaxTextSize = gr, MinTextSize = 8 }, l)
	return l
end

function F.zu()
	if not F.offen then return end
	F.offen = false
	local g = gui
	gui = nil
	table.clear(knoepfe)
	if g then
		local wahl = GuiService.SelectedObject
		if wahl and wahl:IsDescendantOf(g) then GuiService.SelectedObject = nil end
		g:Destroy()
	end
end
function F.waehlen(i: number): boolean
	local h = halte[i]
	if not F.offen or not h then return false end
	if h.hier or not h.auf then
		Ton.ton("leer", 0.8, 0.5)
		return false
	end
	Ton.ton("klick", 1.2, 0.6)
	local f = fahren
	F.zu()
	if f then f(h.nr) end
	return true
end
-- Main fragt zuerst hier nach, solange der Plan offen ist. Wahr: verbraucht
function F.taste(k: Enum.KeyCode): boolean
	if not F.offen then return false end
	if ZIFFERN[k] then
		F.waehlen(ZIFFERN[k])
		return true
	end
	if k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonY or k == Enum.KeyCode.ButtonB then
		F.zu()
		return true
	end
	return false
end

function F.zeigen(nr: number, liste: { Halt }, preis: string, los: (ziel: number) -> ())
	F.zu()
	F.offen, F.nr, halte, fahren = true, nr, liste, los
	local cam = workspace.CurrentCamera
	local v = if cam and cam.ViewportSize.X > 1 then cam.ViewportSize else Vector2.new(1280, 720)
	local art = if F.eingabe then F.eingabe() else "tastatur"
	local klein = v.Y < 560 or v.X < 700
	local spalten = if klein and #liste > 3 then 2 else 1
	local zeilen = math.ceil(#liste / spalten)
	local zb, zh = if klein then math.min(250, (v.X - 44) / 2) else 400, if klein then 48 else 54
	local kopf = if klein then 50 else 74
	local b, h = spalten * zb + (spalten + 1) * 8 + 8, kopf + zeilen * (zh + 6) + 10
	local g: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "Fahrplan", ResetOnSpawn = true, IgnoreGuiInset = true, DisplayOrder = 16 })
	gui = g
	-- gibt den Mauszeiger frei, solange der Plan offen ist; ein Klick daneben schließt ihn
	local daneben: TextButton = neu("TextButton", { Name = "MausFrei", Modal = true, Selectable = false, AutoButtonColor = false, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1 }, g)
	daneben.Activated:Connect(F.zu)
	local tafel: Frame = neu("Frame", { Name = "Plan", Active = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(b, h), ZIndex = 2 }, g)
	Glas.tafel(tafel, 16, BLAU, 0.14)
	schrift(tafel, "Titel", "Schnellbahn", if klein then 19 else 26, FETT, WEISS, UDim2.fromOffset(18, if klein then 7 else 12), UDim2.new(1, -70, 0, if klein then 22 else 30))
	schrift(tafel, "Frage", "Wohin willst du?", if klein then 12 else 15, NORMAL, GRAU, UDim2.fromOffset(18, if klein then 29 else 43), UDim2.new(0.5, -20, 0, if klein then 15 else 19))
	local p = schrift(tafel, "Preis", preis, if klein then 13 else 16, FETT, rgb(255, 208, 84), UDim2.new(0.5, 0, 0, if klein then 28 else 42), UDim2.new(0.5, -18, 0, if klein then 16 else 20))
	p.TextXAlignment = Enum.TextXAlignment.Right
	local zu: TextButton = neu("TextButton", { Name = "Zu", Text = "×", Font = FETT, TextSize = 24, TextColor3 = WEISS, BackgroundColor3 = DUNKEL, BackgroundTransparency = 0.3, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(if klein then 30 else 32, if klein then 24 else 30), ZIndex = 5 }, tafel)
	neu("UICorner", { CornerRadius = UDim.new(0, 8) }, zu)
	zu.Activated:Connect(F.zu)
	local erster: TextButton? = nil
	for i, x in liste do
		local sp, ze = (i - 1) // zeilen, (i - 1) % zeilen
		local geht = x.auf and not x.hier
		local k: TextButton = neu("TextButton", { Name = "Halt" .. i, Text = "", AutoButtonColor = geht, Selectable = geht, BackgroundColor3 = if x.hier then BLAU elseif geht then rgb(34, 60, 84) else rgb(24, 28, 38),
			BackgroundTransparency = if x.hier then 0.55 elseif geht then 0.12 else 0.4, BorderSizePixel = 0, Position = UDim2.fromOffset(12 + sp * (zb + 8), kopf + ze * (zh + 6)), Size = UDim2.fromOffset(zb, zh), ZIndex = 3 }, tafel)
		neu("UICorner", { CornerRadius = UDim.new(0, 11) }, k)
		if geht then neu("UIStroke", { Color = BLAU, Transparency = 0.35, Thickness = 1.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, k) end
		-- Linie und Haltepunkt
		if ze < zeilen - 1 and i < #liste then neu("Frame", { Name = "Linie", BackgroundColor3 = BLAU, BackgroundTransparency = 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0, 22, 0.5, 0), Size = UDim2.new(0, 4, 1, 6), ZIndex = 4 }, k) end
		local punkt: TextLabel = neu("TextLabel", { Name = "Punkt", Text = tostring(i), Font = FETT, TextSize = if klein then 13 else 15, TextColor3 = if geht or x.hier then rgb(12, 20, 32) else GRAU, BackgroundColor3 = if x.hier then WEISS elseif geht then BLAU else DUNKEL,
			BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 22, 0.5, 0), Size = UDim2.fromOffset(if klein then 22 else 26, if klein then 22 else 26), ZIndex = 6 }, k)
		punkt:SetAttribute("Fest", true)
		neu("UICorner", { CornerRadius = UDim.new(1, 0) }, punkt)
		schrift(k, "Name", x.n, if klein then 15 else 18, FETT, if geht or x.hier then WEISS else GRAU, UDim2.fromOffset(44, if klein then 5 else 7), UDim2.new(1, -54, 0, if klein then 19 else 22))
		schrift(k, "Etage", ETAGE[x.etage] or "", if klein then 11 else 13, NORMAL, GRAU, UDim2.fromOffset(44, if klein then 25 else 30), UDim2.new(0.45, -44, 0, if klein then 15 else 17))
		local r = schrift(k, "Lage", if x.hier then "Du bist hier" elseif x.auf then "Fahren" else "Noch zugesperrt", if klein then 11 else 13, FETT, if x.hier then WEISS elseif x.auf then BLAU else rgb(255, 150, 130), UDim2.new(0.45, 0, 0, if klein then 25 else 30), UDim2.new(0.55, -12, 0, if klein then 15 else 17))
		r.TextXAlignment = Enum.TextXAlignment.Right
		k.Activated:Connect(function() F.waehlen(i) end)
		knoepfe[i] = k
		if geht and not erster then erster = k end
	end
	local gr: UIScale = neu("UIScale", { Scale = 0.92 }, tafel)
	TweenService:Create(gr, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = math.min(1, (v.Y - 16) / h, (v.X - 16) / b) }):Play()
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Text.beobachten(g)
	if art == "pad" then GuiService.SelectedObject = erster end
	Ton.ton("klick", 0.9, 0.5)
end

return F
