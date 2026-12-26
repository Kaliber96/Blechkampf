--!strict
-- Zuschauen: Wer in Klassik (bis zur nächsten Runde) oder bei Zombies (bis zur nächsten Welle) raus ist, sieht den anderen zu.
-- Die Kamera folgt einem lebenden Roboter; Klick, Tippen oder eine Taste wechselt zum nächsten. Nur Anzeige – der Server merkt davon nichts.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Text = require(script.Parent.Text)
local Gui: any = require(script.Parent.Gui)
local Hud: any = require(script.Parent.Hud)
local Glas = require(script.Parent.Glas)
local Leistung = require(script.Parent.Leistung)
local Werk: any = require(script.Parent.Werk)

local Z = {}
Z.aktiv = false
Z.nr = nil :: number? -- Nummer des Roboters, dem man zusieht (Merkmal „Nr“ an der Figur)
Z.name = ""

local ABSTAND, HOCH = 10, 4.2 -- so weit hinter und über dem Roboter
local AKZENT = Glas.AKZENT
local WEISS = Color3.fromRGB(240, 244, 252)

local gui: ScreenGui? = nil
local nameL: TextLabel
local tippL: TextLabel
local balken: Frame
local blick: Vector3? = nil
local suchAb = 0
type Eintrag = { nr: number, m: Model, w: BasePart, h: Humanoid }
local liste: { Eintrag } = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include

local function neu(klasse: string, e: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in e do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end

local function aufbauen(): ScreenGui
	local g: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "Zuschauen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4, Enabled = false })
	local k: Frame = neu("Frame", { Name = "Karte", BackgroundColor3 = Color3.fromRGB(18, 23, 34), BackgroundTransparency = 0.25, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(320, 74) }, g)
	Glas.tafel(k, 18, AKZENT, 0.26)
	neu("TextLabel", { Name = "Kopf", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 14), Text = "DU SCHAUST ZU", TextSize = 12, Font = Enum.Font.GothamBold, TextColor3 = WEISS }, k)
	nameL = neu("TextLabel", { Name = "Wer", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 19), Size = UDim2.new(1, -20, 0, 24), Text = "", TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = WEISS }, k)
	nameL:SetAttribute("Fest", true) -- Namen werden nie übersetzt
	local rahmen: Frame = neu("Frame", { BackgroundColor3 = WEISS, BackgroundTransparency = 0.84, BorderSizePixel = 0, Position = UDim2.fromOffset(40, 46), Size = UDim2.new(1, -80, 0, 5) }, k)
	neu("UICorner", { CornerRadius = UDim.new(1, 0) }, rahmen)
	balken = neu("Frame", { Name = "Leben", BackgroundColor3 = Color3.fromRGB(110, 226, 110), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, rahmen)
	neu("UICorner", { CornerRadius = UDim.new(1, 0) }, balken)
	tippL = neu("TextLabel", { Name = "Tipp", BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 54), Size = UDim2.new(1, -12, 0, 15), Text = "", TextScaled = true, Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(154, 166, 191) }, k)
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Text.beobachten(g)
	return g
end

-- Wem kann man zusehen? Alle lebenden Roboter mit Nummer (Zombies haben keine), nach Nummer sortiert
local function suchen()
	table.clear(liste)
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") then
			local nr = m:GetAttribute("Nr")
			local h = if type(nr) == "number" then m:FindFirstChildOfClass("Humanoid") else nil
			local w = if h then m:FindFirstChild("HumanoidRootPart") else nil
			if type(nr) == "number" and h and h.Health > 0 and w and w:IsA("BasePart") and m ~= Players.LocalPlayer.Character then
				table.insert(liste, { nr = nr, m = m, w = w, h = h })
			end
		end
	end
	table.sort(liste, function(a: Eintrag, b: Eintrag): boolean return a.nr < b.nr end)
end

-- Zum nächsten (1) oder vorigen (-1) Roboter wechseln
function Z.wechseln(richtung: number)
	suchen()
	if #liste == 0 then return end
	local i = 0
	for j, e in liste do
		if e.nr == Z.nr then i = j end
	end
	if i == 0 then i = if richtung > 0 then 0 else 1 end
	Z.nr = liste[(i - 1 + richtung) % #liste + 1].nr
	blick = nil -- hart umschalten statt quer über die Karte zu fliegen
end

-- Beim Zuschauen steht unten die Karte „Du schaust zu“ – dort sind sonst der XP-Balken und (am Handy) Leben und Munition
local function xpLeiste(da: boolean)
	if Hud.teile.leben then Hud.teile.leben.Visible = da and not Hud.wahlDeckt and not (Gui.stand and Gui.stand.phase == "pause") end
	if not da and Hud.teile.muni then Hud.teile.muni.Visible = false end -- mit der nächsten Waffe zeigt Hud.munition sie wieder
	local l = Gui.lohn
	if not l or not l.leiste then return end
	l.zuschauen = not da
	l.leiste.Visible = da and Gui.stand ~= nil and Gui.stand.phase ~= "pause"
end

function Z.aus()
	if not Z.aktiv then return end
	Z.aktiv = false
	Z.nr = nil
	blick = nil
	if gui then gui.Enabled = false end
	xpLeiste(true)
end

-- Film drehen (Besitzer-Menü): Solange das Match läuft und kein Menü offen ist, sind alle Anzeigen und der Mauszeiger weg.
Z.filmt = false
local versteckt: { [ScreenGui]: boolean } = {}
function Z.film(stand: any): boolean
	local ich = Players.LocalPlayer
	local an = ich:GetAttribute("Film") == true and stand ~= nil and stand.phase == "spiel" and not Gui.menuOffen
	if an then
		local pg = ich:FindFirstChild("PlayerGui")
		for _, g in if pg then pg:GetChildren() else {} do
			if g:IsA("ScreenGui") and g.Enabled then
				versteckt[g] = true
				g.Enabled = false
			end
		end
	end
	if an ~= Z.filmt then
		Z.filmt = an
		Werk.chat("film", an)
		if not an then
			for g in versteckt do
				if g.Parent ~= nil and (g ~= gui or Z.aktiv) then g.Enabled = true end
			end
			table.clear(versteckt)
		end
	end
	return an
end

-- Jedes Bild, solange man keinen eigenen Roboter hat. Gibt zurück, ob die Kamera jemandem folgt.
function Z.bild(cam: Camera, dt: number, stand: any): boolean
	if not stand or stand.phase ~= "spiel" or stand.untaetig or not (stand.modus == "zm" or (stand.modus == "kl" and stand.klPhase == "kampf") or Players.LocalPlayer:GetAttribute("Film") == true) then
		Z.aus()
		return false
	end
	local jetzt = os.clock()
	local gefunden: Eintrag? = nil
	for _, e in liste do
		if e.nr == Z.nr and e.m.Parent ~= nil and e.h.Health > 0 then gefunden = e end
	end
	if not gefunden then
		if jetzt < suchAb and Z.aktiv == false then return false end
		suchAb = jetzt + 0.3
		Z.wechseln(1) -- der Bisherige ist gefallen: der Nächste
		for _, e in liste do
			if e.nr == Z.nr then gefunden = e end
		end
		if not gefunden then
			Z.aus()
			return false
		end
	end
	local ziel: Eintrag = gefunden :: Eintrag
	if not gui then gui = aufbauen() end
	if not Z.aktiv then
		Z.aktiv = true
		if gui then gui.Enabled = true end
		xpLeiste(false)
	end
	-- Anzeige (nur bei Änderung setzen: sonst übersetzt sie jedes Bild neu)
	local name = if ziel.h.DisplayName ~= nil and ziel.h.DisplayName ~= "" then ziel.h.DisplayName else ziel.m.Name
	if Z.name ~= name then
		Z.name = name
		nameL.Text = name
	end
	local eingabe = Gui.eingabe()
	local tipp = if eingabe == "touch" then "Tippen: nächster" elseif eingabe == "pad" then "R1 / L1: nächster / voriger" else "Klick oder Leertaste: nächster"
	if tippL.Text ~= tipp and tippL:GetAttribute("TextDe") ~= tipp then tippL.Text = tipp end
	balken.Size = UDim2.fromScale(math.clamp(ziel.h.Health / math.max(1, ziel.h.MaxHealth), 0, 1), 1)
	-- Kamera schräg hinter dem Roboter; vor Wänden bleibt sie stehen
	local v = ziel.w.CFrame.LookVector
	v = Vector3.new(v.X, 0, v.Z)
	v = if v.Magnitude > 0.05 then v.Unit else Vector3.new(0, 0, -1)
	local hart = blick == nil
	local b: Vector3 = if blick then (blick :: Vector3):Lerp(v, 1 - math.exp(-dt * 4)) else v
	if b.Magnitude < 0.05 then b = v end
	blick = b.Unit
	local mitte = ziel.w.Position + Vector3.new(0, 1.8, 0)
	local weg = (blick :: Vector3) * -ABSTAND + Vector3.new(0, HOCH, 0)
	local karte = workspace:FindFirstChild("Karte")
	if karte then
		params.FilterDescendantsInstances = { karte }
		local t = Leistung.mauer(mitte, weg, params)
		if t then weg = weg.Unit * math.max(0.5, (t.Position - mitte).Magnitude - 0.8) end
	end
	local soll = CFrame.lookAt(mitte + weg, mitte + (blick :: Vector3) * 6)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 80
	cam.CFrame = if hart then soll else cam.CFrame:Lerp(soll, 1 - math.exp(-dt * 10))
	return true
end

UIS.InputBegan:Connect(function(ein: InputObject, verarbeitet: boolean)
	if not Z.aktiv or verarbeitet or Gui.menuOffen then return end
	local t, k = ein.UserInputType, ein.KeyCode
	if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or k == Enum.KeyCode.Space or k == Enum.KeyCode.Right or k == Enum.KeyCode.ButtonR1 or k == Enum.KeyCode.ButtonA then
		Z.wechseln(1)
		Gui.wahlFalten() -- kleiner Bildschirm: Die Karten zur Wahl lagen vor dem Roboter
	elseif t == Enum.UserInputType.MouseButton2 or k == Enum.KeyCode.Left or k == Enum.KeyCode.ButtonL1 then
		Z.wechseln(-1)
		Gui.wahlFalten()
	end
end)

return Z
