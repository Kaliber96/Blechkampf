--!strict
-- Boss der Zombies: Lebensbalken oben und Warnkreis am Boden. Leben und Name liest er am Workspace ab (BossName, BossLeben, BossMax),
-- den Warnkreis meldet der Server als Effekt „warnkreis“. Liegt er weiter weg, springt der Boss dorthin (Regung.sprung zeigt den Bogen). Setzt jemand B.balkenAn auf false, zeichnet die Anzeige den Balken selbst.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Netz = require(RS.Shared.Netz)
local Text = require(script.Parent.Text)
local Glas = require(script.Parent.Glas)
local Regung = require(script.Parent.Regung)

local B = {}
B.balkenAn = true
local ROT = Color3.fromRGB(255, 72, 56)

local gui: ScreenGui? = nil
local fuell: Frame
local spur: Frame
local nameL: TextLabel
local zahlL: TextLabel
local anteilSpur = 1
local letzter = -1

local function neu(klasse: string, e: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in e do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end

local function aufbauen(): ScreenGui
	local g: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "Boss", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4, Enabled = false })
	-- unter der Anzeige oben (die reicht bis 64 Pixel) und schmal genug fürs Handy
	local k: Frame = neu("Frame", { Name = "Karte", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 68), Size = UDim2.new(0.46, 0, 0, 36) }, g)
	neu("UISizeConstraint", { MaxSize = Vector2.new(520, 36), MinSize = Vector2.new(240, 36) }, k)
	nameL = neu("TextLabel", { Name = "Wer", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Text = "", TextSize = 16, Font = Enum.Font.GothamBold, TextColor3 = ROT, TextStrokeTransparency = 0.4 }, k)
	local rahmen: Frame = neu("Frame", { BorderSizePixel = 0, Position = UDim2.fromOffset(0, 19), Size = UDim2.new(1, 0, 0, 16) }, k)
	Glas.tafel(rahmen, 8, ROT, 0.25)
	spur = neu("Frame", { Name = "Spur", BackgroundColor3 = Color3.fromRGB(255, 214, 140), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, rahmen)
	neu("UICorner", { CornerRadius = UDim.new(0, 8) }, spur)
	fuell = neu("Frame", { Name = "Leben", BackgroundColor3 = ROT, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, rahmen)
	neu("UICorner", { CornerRadius = UDim.new(0, 8) }, fuell)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 120, 120)) }, fuell)
	zahlL = neu("TextLabel", { Name = "Zahl", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", TextSize = 12, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5, ZIndex = 3 }, rahmen)
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Text.beobachten(g)
	return g
end

-- Warnkreise: zwei aus dem Vorrat (Scheibe am Boden, darin eine zweite, die bis zum Einschlag wächst)
type Kreis = { rand: Part, kern: Part, von: number, bis: number, pos: Vector3, r: number }
local kreise: { Kreis } = {}
local kreisNr = 0
local WEG = CFrame.new(0, -500, 0)
local LIEGEND = CFrame.Angles(0, 0, math.pi / 2)
local function scheibe(name: string, durchsicht: number): Part
	return neu("Part", { Name = name, Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = ROT, Transparency = durchsicht, Anchored = true, CanCollide = false,
		CanQuery = false, CanTouch = false, CastShadow = false, Size = Vector3.new(0.1, 1, 1), CFrame = WEG }, workspace:FindFirstChild("Effekte") or workspace)
end

function B.warnen(pos: Vector3, r: number, sek: number)
	kreisNr = kreisNr % 2 + 1
	local k = kreise[kreisNr]
	if not k or not k.rand.Parent or not k.kern.Parent then
		k = { rand = scheibe("Warnkreis", 0.75), kern = scheibe("Warnkern", 0.5), von = 0, bis = 0, pos = pos, r = r }
		kreise[kreisNr] = k
	end
	k.von, k.bis, k.pos, k.r = os.clock(), os.clock() + sek, pos, r
	k.rand.Size = Vector3.new(0.1, r * 2, r * 2)
	k.rand.CFrame = CFrame.new(pos + Vector3.new(0, 0.12, 0)) * LIEGEND
end

local function bild(dt: number)
	local jetzt = os.clock()
	for _, k in kreise do
		if k.bis > 0 then
			if jetzt >= k.bis then
				k.bis = 0
				k.rand.CFrame, k.kern.CFrame = WEG, WEG
			else
				local t = math.clamp((jetzt - k.von) / (k.bis - k.von), 0.02, 1)
				k.kern.Size = Vector3.new(0.12, k.r * 2 * t, k.r * 2 * t)
				k.kern.CFrame = CFrame.new(k.pos + Vector3.new(0, 0.18, 0)) * LIEGEND
			end
		end
	end
	local name, leben, max = workspace:GetAttribute("BossName"), workspace:GetAttribute("BossLeben"), workspace:GetAttribute("BossMax")
	if type(name) ~= "string" or type(leben) ~= "number" or type(max) ~= "number" or not B.balkenAn then
		if gui and gui.Enabled then gui.Enabled = false end
		letzter = -1
		return
	end
	if not gui then gui = aufbauen() end
	if gui and not gui.Enabled then
		gui.Enabled = true
		anteilSpur = 1
		nameL.Text = name
	end
	local anteil = math.clamp(leben / math.max(1, max), 0, 1)
	if leben ~= letzter then
		letzter = leben
		fuell.Size = UDim2.fromScale(anteil, 1)
		zahlL.Text = math.ceil(leben) .. " / " .. math.ceil(max)
	end
	if anteilSpur > anteil then
		-- helle Spur: zeigt kurz, wie viel der letzte Treffer gekostet hat
		anteilSpur = math.max(anteil, anteilSpur - dt * 0.35)
		spur.Size = UDim2.fromScale(anteilSpur, 1)
	elseif anteilSpur < anteil then
		anteilSpur = anteil
	end
end

function B.start()
	Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any)
		if art == "warnkreis" and typeof(e.pos) == "Vector3" then
			local sek = math.clamp(tonumber(e.sek) or 1.4, 0.2, 5)
			B.warnen(e.pos, tonumber(e.r) or 15, sek)
			Regung.sprung(e.pos, sek)
		end
	end)
	RunService:BindToRenderStep("BlechduellBoss", Enum.RenderPriority.Last.Value, bild)
end

return B
