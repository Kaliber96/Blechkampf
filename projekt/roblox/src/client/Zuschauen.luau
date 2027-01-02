--!strict
-- Zuschauen: Wer zerstört ist, sieht den anderen zu. In Klassik (bis zur nächsten Runde) und bei Zombies (bis zur nächsten Welle) geht das von selbst
-- los; in allen anderen Spielarten zeigt die Kamera erst, wer einen erwischt hat, und wechselt, sobald man es will (Knöpfe, Klick, Tippen, Tasten).
-- In Spielarten mit Teams sieht man nur dem eigenen Team zu: Sonst könnte man ihm verraten, wo die Gegner stehen.
-- Nur Anzeige – der Server merkt davon nichts.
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
Z.will = false -- seit dem letzten Tod einmal gewechselt: Dann gilt diese Kamera statt des Blicks auf den Gegner
Z.bereit = false -- zerstört, und es gibt jemanden zum Zusehen: Die Karte mit den Knöpfen steht da
local seite: number? = nil -- das eigene Team (Merkmal „Seite“ der letzten eigenen Figur)
local totSeit = 0
local SCHUSSPAUSE = 0.9 -- so lange nach dem Tod zählen Klick, Tippen und Leertaste nicht: Da schießt oder springt man meist noch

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

-- Knöpfe links und rechts an der Karte: groß genug für den Daumen
local function knopf(name: string, text: string, richtung: number, karte: Frame)
	local b: TextButton = neu("TextButton", { Name = name, AnchorPoint = Vector2.new(if richtung < 0 then 1 else 0, 0.5), Position = UDim2.new(if richtung < 0 then 0 else 1, 8 * richtung, 0.5, 0),
		Size = UDim2.fromOffset(92, 52), Text = text, TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = WEISS, AutoButtonColor = false, Selectable = false }, karte)
	neu("UITextSizeConstraint", { MaxTextSize = 16, MinTextSize = 11 }, b)
	neu("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
	Glas.tafel(b, 16, AKZENT, 0.26)
	b.Activated:Connect(function() Z.wechseln(richtung) end)
end
local function aufbauen(): ScreenGui
	local g: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "Zuschauen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4, Enabled = false })
	local k: Frame = neu("Frame", { Name = "Karte", BackgroundColor3 = Color3.fromRGB(18, 23, 34), BackgroundTransparency = 0.25, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(320, 74) }, g)
	Glas.tafel(k, 18, AKZENT, 0.26)
	neu("TextLabel", { Name = "Kopf", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 14), Text = "DU SCHAUST ZU", TextSize = 12, Font = Enum.Font.GothamBold, TextColor3 = WEISS }, k)
	knopf("Voriger", "Vorige", -1, k)
	knopf("Naechster", "Nächste", 1, k)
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
	local film = Players.LocalPlayer:GetAttribute("Film") == true -- wer filmt, spielt nicht mit und sieht alle
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") then
			local nr = m:GetAttribute("Nr")
			local h = if type(nr) == "number" then m:FindFirstChildOfClass("Humanoid") else nil
			local w = if h then m:FindFirstChild("HumanoidRootPart") else nil
			if type(nr) == "number" and h and h.Health > 0 and w and w:IsA("BasePart") and m ~= Players.LocalPlayer.Character
				and (seite == nil or film or m:GetAttribute("Seite") == nil or m:GetAttribute("Seite") == seite) then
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
	Z.will = true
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

-- Jedes Bild mit eigenem Roboter: Es gibt nichts zuzusehen. Sein Team merken, für den Fall, dass er fällt
function Z.lebt(figur: Model)
	seite = figur:GetAttribute("Seite") :: number?
	totSeit = 0
	Z.will = false
	Z.aus()
end
function Z.aus()
	if not Z.aktiv and not Z.bereit then return end
	Z.aktiv, Z.bereit = false, false
	Z.nr = nil
	blick = nil
	if gui then gui.Enabled = false end
	xpLeiste(true)
end

-- Film drehen (Besitzer-Menü): Solange das Match läuft und kein Menü offen ist, sind alle Anzeigen und der Mauszeiger weg.
-- Der Leistungstest fährt ebenso ohne Anzeigen; steht seine Tafel da, kommen sie und der Mauszeiger zurück.
Z.filmt = false
local versteckt: { [ScreenGui]: boolean } = {}
function Z.film(stand: any): boolean
	local ich = Players.LocalPlayer
	local pg = ich:FindFirstChild("PlayerGui")
	local an = ich:GetAttribute("Film") == true and stand ~= nil and stand.phase == "spiel" and not Gui.menuOffen and not (pg and pg:FindFirstChild("LeistungsTafel"))
	if an then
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

local function tipp()
	local eingabe = Gui.eingabe()
	local t = if eingabe == "touch" then "Tippen: nächster" elseif eingabe == "pad" then "R1 / L1: nächster / voriger" else "Klick oder Leertaste: nächster"
	if tippL.Text ~= t and tippL:GetAttribute("TextDe") ~= t then tippL.Text = t end
end
local function moeglich(stand: any): boolean
	if not stand or stand.phase ~= "spiel" or stand.untaetig then return false end
	return stand.modus ~= "kl" or stand.klPhase == "kampf" or Players.LocalPlayer:GetAttribute("Film") == true
end
local function zeigen()
	if not gui then gui = aufbauen() end
	if gui then gui.Enabled = true end
	xpLeiste(false)
end
-- Die Kamera blickt noch auf den, der einen erwischt hat: Die Karte steht schon da, damit man wechseln kann
function Z.warten(stand: any)
	if not moeglich(stand) then return Z.aus() end
	if totSeit == 0 then totSeit = os.clock() end
	if os.clock() >= suchAb then
		suchAb = os.clock() + 0.3
		suchen()
		if #liste == 0 then return Z.aus() end
	end
	if #liste == 0 or Z.bereit then return end
	Z.bereit = true
	zeigen()
	Z.name = ""
	nameL.Text = ""
	balken.Size = UDim2.fromScale(0, 1)
	tipp()
end
-- Jedes Bild, solange man keinen eigenen Roboter hat. Gibt zurück, ob die Kamera jemandem folgt.
function Z.bild(cam: Camera, dt: number, stand: any): boolean
	if not moeglich(stand) then
		Z.aus()
		return false
	end
	if totSeit == 0 then totSeit = os.clock() end
	local jetzt = os.clock()
	local gefunden: Eintrag? = nil
	for _, e in liste do
		if e.nr == Z.nr and e.m.Parent ~= nil and e.h.Health > 0 then gefunden = e end
	end
	if not gefunden then
		if jetzt < suchAb and Z.aktiv == false then return false end
		suchAb = jetzt + 0.3
		local will = Z.will
		Z.wechseln(1) -- der Bisherige ist gefallen: der Nächste
		Z.will = will
		for _, e in liste do
			if e.nr == Z.nr then gefunden = e end
		end
		if not gefunden then
			Z.aus()
			return false
		end
	end
	local ziel: Eintrag = gefunden :: Eintrag
	if not Z.aktiv then
		Z.aktiv, Z.bereit = true, true
		zeigen()
	end
	-- Anzeige (nur bei Änderung setzen: sonst übersetzt sie jedes Bild neu)
	local name = if ziel.h.DisplayName ~= nil and ziel.h.DisplayName ~= "" then ziel.h.DisplayName else ziel.m.Name
	if Z.name ~= name then
		Z.name = name
		nameL.Text = name
	end
	tipp()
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
	if not (Z.aktiv or Z.bereit) or verarbeitet or Gui.menuOffen then return end
	local t, k = ein.UserInputType, ein.KeyCode
	local schuss = t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseButton2 or t == Enum.UserInputType.Touch or k == Enum.KeyCode.Space or k == Enum.KeyCode.ButtonA
	if schuss and totSeit > 0 and os.clock() - totSeit < SCHUSSPAUSE then return end
	if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or k == Enum.KeyCode.Space or k == Enum.KeyCode.Right or k == Enum.KeyCode.ButtonR1 or k == Enum.KeyCode.ButtonA then
		Z.wechseln(1)
		Gui.wahlFalten() -- kleiner Bildschirm: Die Karten zur Wahl lagen vor dem Roboter
	elseif t == Enum.UserInputType.MouseButton2 or k == Enum.KeyCode.Left or k == Enum.KeyCode.ButtonL1 then
		Z.wechseln(-1)
		Gui.wahlFalten()
	end
end)

return Z
