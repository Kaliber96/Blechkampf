--!strict
-- Gesten-Leiste in der Lobby: Taste G (Controller: Steuerkreuz unten, Handy: Knopf) öffnet acht Kacheln, die Tasten 1 bis 8 gehen auch ohne sie.
-- Die eigene Figur bewegt sich sofort; für die anderen fragt sie den Server (er prüft Level und Ort).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Gesten = require(RS.Shared.Gesten)
local Netz = require(RS.Shared.Netz)
local Ziele = require(RS.Shared.Ziele)
local Buehne = require(script.Parent.Buehne)
local Regung = require(script.Parent.Regung)
local Text = require(script.Parent.Text)
local Glas = require(script.Parent.Glas)

local L = {}
local BG = Color3.fromRGB(18, 23, 34)
local AKZENT, WEISS, GRAU = Glas.AKZENT, Color3.fromRGB(240, 244, 252), Color3.fromRGB(154, 166, 191)
local FETT = Enum.Font.GothamBold
local spieler = Players.LocalPlayer
local Gui: any = nil
local TASTEN: { [Enum.KeyCode]: number } = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6, [Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8,
}
local KACHEL, HOCH = 74, 84

L.offen = false
local knopf: TextButton
local leiste: Frame
local kacheln: { { b: TextButton, name: TextLabel, schloss: TextLabel, rand: UIStroke, bild: Frame? } } = {}
local zuletzt = -9
local erklaert = false -- einmal je Besuch sagen, dass die Geste auch auf dem Siegertreppchen kommt

local function neu(klasse: string, eig: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in eig do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local function schrift(eltern: Instance, t: string, pos: UDim2, gr: UDim2, hoch: number, farbe: Color3, z: number): TextLabel
	local l: TextLabel = neu("TextLabel", { BackgroundTransparency = 1, Text = t, Position = pos, Size = gr, TextScaled = true, Font = FETT, TextColor3 = farbe, ZIndex = z }, eltern)
	neu("UITextSizeConstraint", { MaxTextSize = hoch, MinTextSize = 6 }, l) -- „Уровень 5“ ist doppelt so lang wie „Level 5“
	return l
end

local function level(): number
	return if Gui and Gui.profil then Ziele.gesamt(Gui.profil) else 1
end
-- Steht die eigene Figur in der Lobby? (Dort wartet auch, wer mitten in einem Match dazukommt.)
-- Zweiter Wert: Die Halle steht, nur die Figur fehlt gerade (der Server stellt sie beim Umziehen neu auf)
function L.inLobby(): (boolean, boolean)
	local lobby = workspace:FindFirstChild("Lobby")
	local boden = lobby and lobby:FindFirstChild("Boden")
	local figur = spieler.Character
	local w = figur and figur.PrimaryPart
	if not boden or not boden:IsA("BasePart") then return false, false end
	if not w then return false, true end
	return (w.Position - boden.Position).Magnitude < 180, false
end
local function frei(): boolean
	return L.inLobby() and not Gui.menuOffen and not Gui.modusOffen and not Gui.filmOffen and not (Gui.lohn and Gui.lohn.schau and Gui.lohn.schau.Visible)
end

function L.machen(nr: number): boolean
	local g = Gesten.LISTE[nr]
	local figur = spieler.Character
	if not g or not figur or not frei() then return false end
	if not Gesten.offen(nr, level()) then
		Gui.meldung("Geste „" .. g.n .. "“ gibt es ab Level " .. g.lv, false)
		return false
	end
	local t = os.clock()
	if t - zuletzt < Gesten.PAUSE + 0.05 then return false end -- etwas langsamer als der Server: sonst sähen die anderen nicht alles
	zuletzt = t
	Regung.geste(figur, g.id)
	Netz.holen("Aktion"):FireServer("geste", nr)
	if not erklaert then
		erklaert = true
		Gui.meldung("Deine letzte Geste machst du auch auf dem Siegertreppchen.", true)
	end
	return true
end

local function farben()
	local lv = level()
	for i, k in kacheln do
		local auf = Gesten.offen(i, lv)
		k.name.TextColor3 = if auf then WEISS else GRAU
		k.schloss.Visible = not auf
		k.rand.Color = if auf then AKZENT else GRAU
		k.b.BackgroundTransparency = if auf then 0.87 else 0.93 -- Glas wie beim Anlegen: Auf deckendem Weiß wäre die weiße Schrift weg
	end
end
function L.zeigen(an: boolean)
	an = an and frei()
	if an == L.offen then return end
	L.offen = an
	leiste.Visible = an
	Gui.gestenOffen = an
	if Gui.lohn then Gui.lohn.zielNeu() end -- am Handy macht die Karte „Als Nächstes“ Platz
	-- Die kleinen Roboter gibt es nur, solange die Leiste offen ist: Sonst nähmen sie dem Menü dauernd Plätze für seine 3D-Bilder weg (Buehne.luau)
	for i, k in kacheln do
		if k.bild then k.bild:Destroy() end
		k.bild = nil
		if an then
			local bild: Frame = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 12), Size = UDim2.new(1, -12, 0, 48), ZIndex = 4 }, k.b)
			k.bild = bild
			Buehne.bild(bild, "p", Gesten.BILD + i)
		end
	end
	if an then
		farben()
		if Gui.eingabe() == "pad" then GuiService.SelectedObject = kacheln[1].b end
	elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(leiste) then
		GuiService.SelectedObject = nil
	end
end

function L.start(gui: any)
	Gui = gui
	local sg: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "Gesten", ResetOnSpawn = false, DisplayOrder = 15 }, (spieler :: any):WaitForChild("PlayerGui"))
	-- Beide sitzen über der Zeile „Nächstes Ziel“ (Einstieg.luau)
	knopf = neu("TextButton", { Name = "GestenKnopf", Visible = false, Text = "", BackgroundColor3 = BG, BackgroundTransparency = 0.25, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -48), Size = UDim2.fromOffset(112, 30) }, sg)
	Glas.tafel(knopf, 15, AKZENT, 0.3)
	local kt = schrift(knopf, "Gesten", UDim2.fromOffset(34, 5), UDim2.new(1, -44, 1, -10), 15, WEISS, 2)
	local taste = schrift(knopf, "G", UDim2.fromOffset(7, 5), UDim2.fromOffset(20, 20), 14, WEISS, 2)
	taste.BackgroundTransparency, taste.BackgroundColor3 = 0, AKZENT
	neu("UICorner", { CornerRadius = UDim.new(0, 5) }, taste)
	leiste = neu("Frame", { Name = "GestenLeiste", Visible = false, BackgroundColor3 = BG, BackgroundTransparency = 0.12, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -84), Size = UDim2.fromOffset(#Gesten.LISTE * (KACHEL + 4) + 12, HOCH + 14) }, sg)
	Glas.tafel(leiste, 16, AKZENT, 0.2)
	for i, g in Gesten.LISTE do
		local b: TextButton = neu("TextButton", { Name = "Geste" .. i, Text = "", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.87, BorderSizePixel = 0, Position = UDim2.fromOffset(8 + (i - 1) * (KACHEL + 4), 7), Size = UDim2.fromOffset(KACHEL, HOCH), ZIndex = 3 }, leiste)
		neu("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		local rand: UIStroke = neu("UIStroke", { Color = AKZENT, Thickness = 1.2, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		local z = schrift(b, tostring(i), UDim2.fromOffset(4, 3), UDim2.fromOffset(14, 14), 12, WEISS, 6)
		z:SetAttribute("Fest", true)
		local name = schrift(b, g.n, UDim2.fromOffset(3, 60), UDim2.new(1, -6, 0, 20), 12, WEISS, 6)
		local schloss = schrift(b, "Level " .. g.lv, UDim2.fromOffset(22, 3), UDim2.new(1, -26, 0, 14), 11, WEISS, 7)
		schloss.BackgroundTransparency, schloss.BackgroundColor3 = 0.05, AKZENT
		neu("UICorner", { CornerRadius = UDim.new(0, 5) }, schloss)
		b.Activated:Connect(function()
			if L.machen(i) then L.zeigen(false) end
		end)
		kacheln[i] = { b = b, name = name, schloss = schloss, rand = rand }
	end
	-- Schmale und niedrige Bilder (Handy): Leiste passend verkleinern, sonst verdeckt sie die eigene Figur
	local mass: UIScale = neu("UIScale", { Scale = 1 }, leiste)
	knopf.Activated:Connect(function() L.zeigen(not L.offen) end)
	Text.beobachten(sg)
	UIS.InputBegan:Connect(function(ein: InputObject, verarbeitet: boolean)
		local k = ein.KeyCode
		-- Controller: B schließt die Leiste. Das Steuerkreuz wählt darin die Kacheln und gilt darum als „verarbeitet“ – so käme man sonst nur mit einer Geste heraus
		if L.offen and k == Enum.KeyCode.ButtonB then
			L.zeigen(false)
			return
		end
		if verarbeitet or UIS:GetFocusedTextBox() then return end
		if k == Enum.KeyCode.G or k == Enum.KeyCode.DPadDown then
			if L.inLobby() then L.zeigen(not L.offen) end
		elseif TASTEN[k] then
			if L.inLobby() then L.machen(TASTEN[k]) end
		end
	end)
	task.spawn(function()
		while sg.Parent do
			local an = frei()
			if knopf.Visible ~= an then knopf.Visible = an end
			if not an and L.offen then L.zeigen(false) end
			local bild: Vector2? = (sg :: any).AbsoluteSize
			if bild and bild.X > 0 then mass.Scale = math.clamp(math.min((bild.X - 16) / (#Gesten.LISTE * (KACHEL + 4) + 12), math.max(0.76, bild.Y / 560)), 0.4, 1) end
			taste.Visible = Gui.eingabe() == "tastatur"
			kt.Position = if taste.Visible then UDim2.fromOffset(34, 5) else UDim2.fromOffset(10, 5)
			kt.Size = if taste.Visible then UDim2.new(1, -44, 1, -10) else UDim2.new(1, -20, 1, -10)
			if L.offen then farben() end
			task.wait(0.25)
		end
	end)
end

return L
