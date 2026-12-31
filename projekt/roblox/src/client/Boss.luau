--!strict
-- Bosse der Zombies: Lebensbalken oben (zwei, wenn zwei da sind). Leben und Name liest er am Workspace ab (BossName, BossLeben, BossMax und Boss2…).
-- „warnkreis“ ist die alte, einfache Warnung; die Bosse von heute malen ihre Flächen in Bossflaeche.luau. Setzt jemand B.balkenAn auf false, zeichnet die Anzeige den Balken selbst.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Netz = require(RS.Shared.Netz)
local BB = require(RS.Shared.BossBau)
local Text = require(script.Parent.Text)
local Glas = require(script.Parent.Glas)
local Regung = require(script.Parent.Regung)
local Hud = require(script.Parent.Hud)
local Bossbild = require(script.Parent.Bossbild)

local B = {}
B.balkenAn = true
local ROT = Color3.fromRGB(255, 72, 56)

-- Ein Balken je Boss (höchstens zwei zugleich): Angaben am Workspace, Vorsilbe „Boss“ für den ersten, „Boss2“ für den zweiten
type Balken = { vor: string, karte: Frame, mass: UISizeConstraint, fuell: Frame, spur: Frame, nameL: TextLabel, zahlL: TextLabel, striche: { Frame }, anteil: number, letzter: number, phasen: { number }? }
local gui: ScreenGui? = nil
local balken: { Balken } = {}

-- Am Handy weichen Meldungen und Ansagen den Balken aus (Hud.frei)
Hud.imWeg.boss = { rang = 1, o = function(): (number?, number, number, number)
	if not gui or not gui.Enabled or not Hud.handy then return nil, 0, 0, 0 end
	local links: number = math.huge
	local rechts: number = 0
	for _, b in balken do
		if b.karte.Visible then
			local m, halb = b.karte.Position.X.Offset, b.karte.Size.X.Offset / 2
			links = math.min(links, m - halb)
			rechts = math.max(rechts, m + halb)
		end
	end
	if rechts <= 0 then return nil, 0, 0, 0 end
	return links, 68, rechts, 104
end }
-- PC und Tablet: untereinander in der Mitte. Handy: in der Lücke über den Knöpfen, zwei nebeneinander – untereinander läge der zweite auf GRANATE und den Extras
local function legen()
	local n = 0
	for _, b in balken do if b.karte.Visible then n += 1 end end
	local l, r = 0, 0
	if Hud.handy then l, r = Hud.frei(68, 104, 1) end
	local breit = if n > 1 then math.min(300, (r - l - 12) / 2) else math.min(420, r - l)
	local mitte = Hud.mitteIn(l, r, if n > 1 then breit * 2 + 12 else breit)
	for i, b in balken do
		if Hud.handy then
			b.mass.MinSize = Vector2.new(100, 36)
			b.karte.Position, b.karte.Size = UDim2.fromOffset(math.floor(mitte + (if n > 1 then (i - 1.5) * (breit + 12) else 0)), 68), UDim2.fromOffset(math.floor(breit), 36)
		else
			b.mass.MinSize = Vector2.new(240, 36)
			b.karte.Position, b.karte.Size = UDim2.new(0.5, 0, 0, 68 + (i - 1) * 42), UDim2.new(0.46, 0, 0, 36)
		end
	end
end
table.insert(Hud.beiPlatz, 1, legen)

local function neu(klasse: string, e: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in e do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end

local function aufbauen(): ScreenGui
	local g: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "Boss", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4, Enabled = false })
	for i, vor in { "Boss", "Boss2" } do
		-- unter der Anzeige oben (die reicht bis 64 Pixel) und schmal genug fürs Handy
		local k: Frame = neu("Frame", { Name = if i == 1 then "Karte" else "Karte2", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 68 + (i - 1) * 42), Size = UDim2.new(0.46, 0, 0, 36), Visible = false }, g)
		local mass: UISizeConstraint = neu("UISizeConstraint", { MaxSize = Vector2.new(520, 36), MinSize = Vector2.new(240, 36) }, k)
		local nameL: TextLabel = neu("TextLabel", { Name = "Wer", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Text = "", TextSize = 16, Font = Enum.Font.GothamBold, TextColor3 = ROT, TextStrokeTransparency = 0.4 }, k)
		local rahmen: Frame = neu("Frame", { BorderSizePixel = 0, Position = UDim2.fromOffset(0, 19), Size = UDim2.new(1, 0, 0, 16) }, k)
		Glas.tafel(rahmen, 8, ROT, 0.25)
		local spur: Frame = neu("Frame", { Name = "Spur", BackgroundColor3 = Color3.fromRGB(255, 214, 140), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, rahmen)
		neu("UICorner", { CornerRadius = UDim.new(0, 8) }, spur)
		local fuell: Frame = neu("Frame", { Name = "Leben", BackgroundColor3 = ROT, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, rahmen)
		neu("UICorner", { CornerRadius = UDim.new(0, 8) }, fuell)
		neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 120, 120)) }, fuell)
		-- Striche, wo sich der Boss umbaut: einer bei der Hälfte, beim Haldentitan zwei
		local striche: { Frame } = {}
		for n = 1, 2 do striche[n] = neu("Frame", { Name = if n == 1 then "Haelfte" else "Strich2", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.45, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 2, 1, 0), ZIndex = 3, Visible = n == 1 }, rahmen) end
		local zahlL: TextLabel = neu("TextLabel", { Name = "Zahl", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", TextSize = 12, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5, ZIndex = 4 }, rahmen)
		balken[i] = { vor = vor, karte = k, mass = mass, fuell = fuell, spur = spur, nameL = nameL, zahlL = zahlL, striche = striche, anteil = 1, letzter = -1 }
	end
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Text.beobachten(g)
	return g
end

local function zeigen(b: Balken, dt: number)
	local name, leben, max = workspace:GetAttribute(b.vor .. "Name"), workspace:GetAttribute(b.vor .. "Leben"), workspace:GetAttribute(b.vor .. "Max")
	if type(name) ~= "string" or type(leben) ~= "number" or type(max) ~= "number" then
		if b.karte.Visible then
			b.karte.Visible = false
			legen()
			Hud.platzNeu()
		end
		b.letzter = -1
		return
	end
	if not b.karte.Visible or b.nameL.Text ~= name then
		b.karte.Visible = true
		legen()
		Hud.platzNeu()
		b.anteil = 1
		b.phasen = nil
		b.nameL.Text = name
	end
	if not b.phasen then
		-- welcher Boss das ist, weiß seine Figur (sie kann etwas später ankommen als der Name)
		for _, x in Bossbild.liste do
			if x.figur.Name == name then
				local ph: { number } = BB.phasen(x.id)
				b.phasen = ph
				for n, s in b.striche do
					s.Visible = ph[n] ~= nil
					if ph[n] then s.Position = UDim2.fromScale(ph[n], 0) end
				end
			end
		end
	end
	local anteil = math.clamp(leben / math.max(1, max), 0, 1)
	if leben ~= b.letzter then
		b.letzter = leben
		b.fuell.Size = UDim2.fromScale(anteil, 1)
		b.zahlL.Text = math.ceil(leben) .. " / " .. math.ceil(max)
	end
	if b.anteil > anteil then
		-- helle Spur: zeigt kurz, wie viel der letzte Treffer gekostet hat
		b.anteil = math.max(anteil, b.anteil - dt * 0.35)
		b.spur.Size = UDim2.fromScale(b.anteil, 1)
	elseif b.anteil < anteil then
		b.anteil = anteil
	end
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
	local da = B.balkenAn and type(workspace:GetAttribute("BossName")) == "string"
	if da and not gui then gui = aufbauen() end
	if gui and gui.Enabled ~= da then gui.Enabled = da end
	if da then
		for _, b in balken do zeigen(b, dt) end
	end
end

function B.start()
	Bossbild.start() -- Gestalt, Bewegung, Warnflächen und Töne der Bosse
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
