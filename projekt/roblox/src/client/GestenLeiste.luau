--!strict
-- Gesten-Leiste in der Lobby: Taste G (Controller: Steuerkreuz unten, Handy: Knopf) öffnet acht Kacheln je Seite; auf jeder führt ein kleiner Roboter in den eigenen
-- Farben die Geste vor. Blättern: Knöpfe, Punkte, Wischen, Pfeiltasten, L1 und R1. Die Tasten 1 bis 8 gehen auch ohne offene Leiste, sie gelten für die zuletzt gezeigte Seite.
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
local Gestenbild = require(script.Parent.Gestenbild)
local Leistung = require(script.Parent.Leistung)
local Text = require(script.Parent.Text)
local Glas = require(script.Parent.Glas)

local L = {}
local BG = Color3.fromRGB(18, 23, 34)
local AKZENT, WEISS, GRAU = Glas.AKZENT, Color3.fromRGB(240, 244, 252), Color3.fromRGB(154, 166, 191)
local BLASS = Color3.fromRGB(214, 223, 241) -- Namen gesperrter Gesten: GRAU verschwindet auf klarem Glas
local FETT = Enum.Font.GothamBold
local spieler = Players.LocalPlayer
local Gui: any = nil
local TASTEN: { [Enum.KeyCode]: number } = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6, [Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8,
}
local KACHEL, HOCH, BILD, FUSS = 82, 100, 64, 38 -- Kachel, Bild darin, Zeile zum Blättern
local JE = 8 -- Kacheln je Seite
local BREIT = JE * (KACHEL + 4) + 12
local WISCH = 42 -- so weit muss ein Finger wandern, damit er blättert statt auszuwählen

L.offen = false
L.seite = 1
L.seiten = math.ceil(#Gesten.LISTE / JE)
local knopf: TextButton
local leiste: Frame
local kacheln: { { b: TextButton, name: TextLabel, schloss: TextLabel, rand: UIStroke, bild: Frame, puppe: Gestenbild.Puppe? } } = {}
local punkte: { Frame } = {}
local kleid = "" -- Farben, in denen die kleinen Roboter gebaut sind
local offenSeit = 0
local wisch: Vector3? = nil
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

-- Nummer der Geste auf Kachel i der gezeigten Seite (nil = die Kachel bleibt leer)
local function nummer(i: number): number?
	local nr = (L.seite - 1) * JE + i
	return if Gesten.LISTE[nr] then nr else nil
end
local function farben()
	local lv = level()
	for i, k in kacheln do
		local nr = nummer(i)
		if not nr then continue end
		local auf = Gesten.offen(nr, lv)
		k.name.TextColor3 = if auf then WEISS else BLASS
		k.schloss.Visible = not auf
		k.rand.Color = if auf then AKZENT else GRAU
		k.b.BackgroundTransparency = if auf then 0.87 else 0.93 -- Glas wie beim Anlegen: Auf deckendem Weiß wäre die weiße Schrift weg
		local p = k.puppe
		if p then p.vp.ImageColor3, p.vp.ImageTransparency = if auf then Color3.new(1, 1, 1) else Color3.fromRGB(120, 128, 146), if auf then 0 else 0.25 end
	end
end
-- Kacheln für die gezeigte Seite beschriften
local function beschriften()
	for i, k in kacheln do
		local nr = nummer(i)
		k.b.Visible = nr ~= nil
		if not nr then continue end
		local g = Gesten.LISTE[nr]
		k.name.Text, k.schloss.Text = g.n, "Level " .. g.lv
		local p = k.puppe
		if p then p.setzen(g.id) end
	end
	for i, p in punkte do
		local da = i == L.seite
		p.Size = UDim2.fromOffset(if da then 24 else 10, 10)
		p.BackgroundColor3, p.BackgroundTransparency = if da then AKZENT else WEISS, if da then 0 else 0.55
	end
	farben()
end
-- Die kleinen Roboter gibt es nur, solange die Leiste offen ist. Gebaut werden sie einmal, danach hängen sie nur noch ein und aus
local function puppen(an: boolean)
	if an then
		local f = Gestenbild.farben(spieler.Character)
		local neuesKleid = f.haupt:ToHex() .. f.licht:ToHex()
		for _, k in kacheln do
			if k.puppe and neuesKleid ~= kleid then
				k.puppe.weg()
				k.puppe = nil
			end
			local p = k.puppe
			if not p then
				local vp, kam = Buehne.viewport(nil, 4)
				p = Gestenbild.puppe(vp, kam, f)
				k.puppe = p
			end
			(p :: Gestenbild.Puppe).vp.Parent = k.bild
		end
		kleid = neuesKleid
	else
		for _, k in kacheln do
			if k.puppe then k.puppe.vp.Parent = nil end
		end
	end
end
-- Solange die Leiste offen ist: reihum bewegen, je Bild nur ein paar (Hoch: 4, Mittel: 2, Niedrig: Sie stehen)
local function vorfuehren()
	local lauf = offenSeit
	task.spawn(function()
		local i = 0
		while L.offen and offenSeit == lauf do
			local n = if Leistung.stufe >= 3 then 4 elseif Leistung.stufe == 2 then 2 else 0
			local t = os.clock() - offenSeit
			for _ = 1, n do
				i = i % #kacheln + 1
				local p = kacheln[i].puppe
				if p and kacheln[i].b.Visible then p.bild(t + 0.3 * i) end -- versetzt: sonst fingen alle im selben Augenblick an
			end
			task.wait(if n == 0 then 0.5 else 0)
		end
	end)
end
local function stillstehen()
	for _, k in kacheln do
		if k.puppe then k.puppe.bild(-1) end
	end
end
function L.blaettern(seite: number)
	L.seite = (seite - 1) % L.seiten + 1
	beschriften()
	if L.offen then
		stillstehen()
		if Gui.eingabe() == "pad" and not kacheln[1].b.Visible then GuiService.SelectedObject = nil end
	end
end
function L.zeigen(an: boolean)
	an = an and frei()
	if an == L.offen then return end
	L.offen = an
	leiste.Visible = an
	Gui.gestenOffen = an
	if Gui.lohn then Gui.lohn.zielNeu() end -- am Handy macht die Karte „Als Nächstes“ Platz
	puppen(an)
	wisch = nil
	if an then
		offenSeit = os.clock()
		beschriften()
		stillstehen()
		vorfuehren()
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
	leiste = neu("Frame", { Name = "GestenLeiste", Visible = false, BackgroundColor3 = BG, BackgroundTransparency = 0.12, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -84), Size = UDim2.fromOffset(BREIT, HOCH + FUSS + 14) }, sg)
	Glas.tafel(leiste, 16, AKZENT, 0.2)
	for i = 1, JE do
		local b: TextButton = neu("TextButton", { Name = "Geste" .. i, Text = "", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.87, BorderSizePixel = 0, Position = UDim2.fromOffset(8 + (i - 1) * (KACHEL + 4), 7), Size = UDim2.fromOffset(KACHEL, HOCH), ZIndex = 3 }, leiste)
		neu("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		local rand: UIStroke = neu("UIStroke", { Color = AKZENT, Thickness = 1.2, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		local bild: Frame = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 12), Size = UDim2.new(1, -4, 0, BILD), ZIndex = 4 }, b)
		local z = schrift(b, tostring(i), UDim2.fromOffset(4, 3), UDim2.fromOffset(14, 14), 12, WEISS, 6)
		z:SetAttribute("Fest", true)
		local name = schrift(b, "", UDim2.fromOffset(3, HOCH - 23), UDim2.new(1, -6, 0, 20), 13, WEISS, 6)
		local schloss = schrift(b, "", UDim2.fromOffset(24, 3), UDim2.new(1, -28, 0, 15), 11, WEISS, 7)
		schloss.BackgroundTransparency, schloss.BackgroundColor3 = 0.05, AKZENT
		neu("UICorner", { CornerRadius = UDim.new(0, 5) }, schloss)
		b.Activated:Connect(function(ein: InputObject?)
			if ein and wisch and math.abs(ein.Position.X - wisch.X) > WISCH then return end -- das war ein Wischen
			local nr = nummer(i)
			if nr and L.machen(nr) then L.zeigen(false) end
		end)
		kacheln[i] = { b = b, name = name, schloss = schloss, rand = rand, bild = bild, puppe = nil }
	end
	-- Blättern: links zurück, rechts weiter, dazwischen ein Punkt je Seite (alles groß genug für den Daumen)
	local function blatt(name: string, text: string, x: number, breit: number, tun: () -> ()): TextButton
		local b: TextButton = neu("TextButton", { Name = name, Text = text, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.87, BorderSizePixel = 0, AutoButtonColor = text ~= "", Font = FETT, TextColor3 = WEISS, TextScaled = true, Position = UDim2.fromOffset(x, HOCH + 11), Size = UDim2.fromOffset(breit, FUSS - 4), ZIndex = 3 }, leiste)
		neu("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		neu("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 6 }, b)
		neu("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b)
		b.Activated:Connect(function() tun() end)
		return b
	end
	blatt("Zurueck", "Zurück", 8, 168, function() L.blaettern(L.seite - 1) end)
	blatt("Weiter", "Weiter", BREIT - 176, 168, function() L.blaettern(L.seite + 1) end)
	local je = 56
	for i = 1, L.seiten do
		local b = blatt("Seite" .. i, "", BREIT / 2 + (i - 1 - L.seiten / 2) * je + 2, je - 4, function() L.blaettern(i) end)
		b.BackgroundTransparency = 1
		local p: Frame = neu("Frame", { Name = "Punkt", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BorderSizePixel = 0, ZIndex = 4 }, b)
		neu("UICorner", { CornerRadius = UDim.new(1, 0) }, p)
		punkte[i] = p
	end
	beschriften()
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
		if L.offen and ein.UserInputType == Enum.UserInputType.Touch then
			local p, o, g = ein.Position, leiste.AbsolutePosition, leiste.AbsoluteSize
			wisch = if p.X >= o.X and p.X <= o.X + g.X and p.Y >= o.Y and p.Y <= o.Y + g.Y then p else nil
			return
		end
		if L.offen and not UIS:GetFocusedTextBox() then
			-- L1 und R1 gelten auch, wenn das Steuerkreuz gerade eine Kachel gewählt hat
			if k == Enum.KeyCode.Right or k == Enum.KeyCode.ButtonR1 then
				L.blaettern(L.seite + 1)
				return
			elseif k == Enum.KeyCode.Left or k == Enum.KeyCode.ButtonL1 then
				L.blaettern(L.seite - 1)
				return
			end
		end
		if verarbeitet or UIS:GetFocusedTextBox() then return end
		if k == Enum.KeyCode.G or k == Enum.KeyCode.DPadDown then
			if L.inLobby() then L.zeigen(not L.offen) end
		elseif TASTEN[k] then
			local nr = nummer(TASTEN[k])
			if nr and L.inLobby() then L.machen(nr) end
		end
	end)
	UIS.InputEnded:Connect(function(ein: InputObject)
		local von = wisch
		if not von or ein.UserInputType ~= Enum.UserInputType.Touch then return end
		local weg = ein.Position - von
		if L.offen and math.abs(weg.X) > WISCH and math.abs(weg.X) > math.abs(weg.Y) * 1.3 then L.blaettern(L.seite + (if weg.X < 0 then 1 else -1)) end
		task.defer(function() wisch = nil end) -- erst nach dem Loslassen der Kachel vergessen: Sonst wählte das Wischen sie aus
	end)
	task.spawn(function()
		while sg.Parent do
			local an = frei()
			if knopf.Visible ~= an then knopf.Visible = an end
			if not an and L.offen then L.zeigen(false) end
			local bild: Vector2? = (sg :: any).AbsoluteSize
			if bild and bild.X > 0 then mass.Scale = math.clamp(math.min((bild.X - 16) / BREIT, math.max(0.84, bild.Y / 560)), 0.4, 1) end
			taste.Visible = Gui.eingabe() == "tastatur"
			kt.Position = if taste.Visible then UDim2.fromOffset(34, 5) else UDim2.fromOffset(10, 5)
			kt.Size = if taste.Visible then UDim2.new(1, -44, 1, -10) else UDim2.new(1, -20, 1, -10)
			if L.offen then farben() end
			task.wait(0.25)
		end
	end)
end

return L
