--!strict
-- Das Tor zu den privaten Runden: ein schweres Schleusentor in der Lobby-Halle, darüber die Tafel mit dem Beitritts-Code.
-- Einbau mit einem Aufruf: Tor.bauen(privat) nach Lobby.bauen(). Es stellt sich in den Ordner „Lobby“ und geht mit ihm wieder weg.
-- Der Platz kommt aus Hallenmass.TOR = { Grad, Radius }, wenn die Halle einen nennt; sonst gilt der freie Platz, der unten steht.
-- Was dick ist, ist fest: Platte, Pfeiler, Bogen, Tür und Pult. Das Rad auf der Tür dreht nur der Spieler-Teil (Privatmenue.luau).
local RS = game:GetService("ReplicatedStorage")
local Lobby: any = require(script.Parent.Lobby)

local T = {}
T.PLATZ = { 84, 56 } -- alte Halle; beide Stellen sind in der gebauten Halle auf freien Platz nachgemessen
T.PLATZ_NEU = { 90, 84 } -- große Halle (Hallenmass.luau)
local ROT = Color3.fromRGB(255, 48, 54)
local STAHL = Color3.fromRGB(52, 59, 77)
local DUNKEL = Color3.fromRGB(26, 30, 42)
local HELL = Color3.fromRGB(132, 142, 164)
local SCHWARZ = Color3.fromRGB(12, 14, 20)
local WARN = Color3.fromRGB(214, 150, 34)
local METALL, RIFFEL, NEON, GLATT = Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.Neon, Enum.Material.SmoothPlastic
local RAD = math.rad

local modell: Model? = nil
local ziffern: { TextLabel } = {}

local function platz(): (number, number)
	local H = RS.Shared:FindFirstChild("Hallenmass")
	if H then
		local ok, m = pcall(require :: any, H)
		if ok and type(m) == "table" and type(m.TOR) == "table" then return m.TOR[1], m.TOR[2] end
		return T.PLATZ_NEU[1], T.PLATZ_NEU[2]
	end
	return T.PLATZ[1], T.PLATZ[2]
end

local function teil(o: Instance, name: string, g: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material, fest: boolean?, form: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name, p.Anchored = name, true
	if form then p.Shape = form end
	p.Size, p.CFrame, p.Color, p.Material = g, cf, farbe, mat
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if not fest then p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false end
	p.Parent = o
	return p
end
-- Scheibe, deren Achse zur Mitte zeigt (Roblox-Zylinder liegen auf der x-Achse)
local function scheibe(o: Instance, name: string, d: number, dick: number, cf: CFrame, farbe: Color3, mat: Enum.Material, fest: boolean?): Part
	return teil(o, name, Vector3.new(dick, d, d), cf * CFrame.Angles(0, RAD(90), 0), farbe, mat, fest, Enum.PartType.Cylinder)
end
local function keil(o: Instance, g: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material): WedgePart
	local p = Instance.new("WedgePart")
	p.Name, p.Anchored, p.Size, p.CFrame, p.Color, p.Material = "TorZahn", true, g, cf, farbe, mat
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = o
	return p
end
local function schrift(eltern: Instance, text: string, pos: UDim2, groesse: UDim2, gross: number, farbe: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size, l.Text = 1, pos, groesse, text
	l.TextScaled, l.TextWrapped, l.Font, l.TextColor3 = true, true, Enum.Font.GothamBold, farbe
	local u = Instance.new("UITextSizeConstraint")
	u.MaxTextSize = gross
	u.Parent = l
	l.Parent = eltern
	return l
end

local function pfeiler(m: Model, cf: CFrame, x: number)
	local s = if x > 0 then 1 else -1
	teil(m, "TorPfeiler", Vector3.new(2.8, 12.4, 4.4), cf * CFrame.new(x, 6.7, 0.4), STAHL, METALL, true)
	teil(m, "TorFuss", Vector3.new(3.8, 1.6, 5.4), cf * CFrame.new(x, 1.3, 0.4), DUNKEL, RIFFEL, true)
	-- Panzerplatten: schräg übereinander wie Schuppen
	for i = 0, 2 do
		teil(m, "TorPanzer", Vector3.new(2.5, 2.7, 0.5), cf * CFrame.new(x, 4.2 + i * 3.1, -1.95) * CFrame.Angles(RAD(9), 0, 0), if i == 1 then DUNKEL else HELL:Lerp(STAHL, 0.45), METALL)
		for _, b in { -0.9, 0.9 } do scheibe(m, "TorNiete", 0.42, 0.3, cf * CFrame.new(x + b, 4.9 + i * 3.1, -2.1), HELL, METALL) end
	end
	-- Lichtspalt innen und Schlauch außen
	teil(m, "TorSpalt", Vector3.new(0.22, 9.6, 0.3), cf * CFrame.new(x - s * 1.5, 6.6, -1.2), ROT, NEON)
	teil(m, "TorSchlauch", Vector3.new(9.4, 0.7, 0.7), cf * CFrame.new(x + s * 1.75, 6.4, 0.6) * CFrame.Angles(0, 0, RAD(90)), SCHWARZ, Enum.Material.Rubber, false, Enum.PartType.Cylinder)
	for _, h in { 3.4, 6.4, 9.4 } do teil(m, "TorSchelle", Vector3.new(0.4, 1, 1), cf * CFrame.new(x + s * 1.75, h, 0.6) * CFrame.Angles(0, 0, RAD(90)), HELL, METALL, false, Enum.PartType.Cylinder) end
	-- Schulter: Die Ecke zum Bogen
	teil(m, "TorSchulter", Vector3.new(4.6, 2.6, 4.2), cf * CFrame.new(x - s * 1.1, 13.2, 0.4) * CFrame.Angles(0, 0, RAD(s * 38)), STAHL, METALL, true)
end

-- Die Tür: ein Tresordeckel mit Gesicht – Sehschlitze, darunter ein Gebiss aus Stahlkeilen
local function tuer(m: Model, cf: CFrame)
	local c = cf * CFrame.new(0, 6.5, 0.2)
	scheibe(m, "TorRahmen", 10.4, 2.4, c * CFrame.new(0, 0, 0.6), DUNKEL, METALL, true)
	scheibe(m, "TorGlut", 9.5, 0.3, c * CFrame.new(0, 0, -0.68), ROT, NEON)
	scheibe(m, "TorTuer", 9, 1.3, c * CFrame.new(0, 0, -0.75), STAHL, METALL, true)
	scheibe(m, "TorRille", 7.4, 0.2, c * CFrame.new(0, 0, -1.45), DUNKEL, METALL)
	scheibe(m, "TorPlatte", 6.9, 0.3, c * CFrame.new(0, 0, -1.5), STAHL:Lerp(HELL, 0.25), RIFFEL)
	-- Riegel: acht dicke Bolzen, die in den Rahmen greifen
	for i = 0, 7 do
		local w = CFrame.Angles(0, 0, RAD(i * 45 + 22.5))
		teil(m, "TorRiegel", Vector3.new(0.95, 1.9, 0.8), c * w * CFrame.new(0, 4.2, -1.45), HELL, METALL)
		teil(m, "TorRiegelkopf", Vector3.new(1.25, 0.5, 1), c * w * CFrame.new(0, 3.3, -1.5), SCHWARZ, METALL)
	end
	-- Sehschlitze, zur Nase hin abfallend
	for _, s in { -1, 1 } do
		teil(m, "TorBraue", Vector3.new(2.5, 0.7, 0.7), c * CFrame.new(s * 1.45, 1.75, -1.85) * CFrame.Angles(0, 0, RAD(s * 20)), DUNKEL, METALL)
		teil(m, "TorAuge", Vector3.new(1.9, 0.42, 0.3), c * CFrame.new(s * 1.4, 1.2, -1.8) * CFrame.Angles(0, 0, RAD(s * 20)), ROT, NEON)
	end
	-- Maul: offen, in der Tiefe glüht es
	teil(m, "TorMaul", Vector3.new(4.7, 2, 0.3), c * CFrame.new(0, -1.95, -1.7), SCHWARZ, GLATT)
	teil(m, "TorSchlund", Vector3.new(3.6, 0.24, 0.1), c * CFrame.new(0, -1.95, -1.86), ROT, NEON)
	for i = -2, 2 do
		keil(m, Vector3.new(0.35, 0.75, 0.42), c * CFrame.new(i * 0.88 - 0.21, -1.32, -1.9) * CFrame.Angles(0, RAD(90), RAD(180)), HELL, METALL)
		keil(m, Vector3.new(0.35, 0.75, 0.42), c * CFrame.new(i * 0.88 + 0.21, -1.32, -1.9) * CFrame.Angles(0, RAD(-90), RAD(180)), HELL, METALL)
		if i < 2 then
			keil(m, Vector3.new(0.35, 0.7, 0.42), c * CFrame.new(i * 0.88 + 0.23, -2.62, -1.9) * CFrame.Angles(0, RAD(-90), 0), HELL, METALL)
			keil(m, Vector3.new(0.35, 0.7, 0.42), c * CFrame.new(i * 0.88 + 0.65, -2.62, -1.9) * CFrame.Angles(0, RAD(90), 0), HELL, METALL)
		end
	end
	-- Drehrad in der Mitte (dreht sich beim Spieler)
	local rad = Instance.new("Model")
	rad.Name = "TorRad"
	local nabe = scheibe(rad, "Nabe", 0.9, 0.9, c * CFrame.new(0, -0.1, -2), SCHWARZ, METALL)
	for i = 0, 2 do teil(rad, "Speiche", Vector3.new(2, 0.26, 0.3), c * CFrame.new(0, -0.1, -2.15) * CFrame.Angles(0, 0, RAD(i * 60)), WARN, METALL) end
	rad.PrimaryPart = nabe
	rad.Parent = m
end

-- Tafel über dem Bogen: Überschrift, sechs Felder für den Code, eine Zeile darunter
local function tafel(m: Model, cf: CFrame, privat: boolean)
	teil(m, "TorTafel", Vector3.new(11.6, 4.8, 1), cf * CFrame.new(0, 17.4, 0.1), DUNKEL, METALL)
	for _, x in { -4.4, 4.4 } do teil(m, "TorHalter", Vector3.new(0.7, 1.4, 0.7), cf * CFrame.new(x, 14.8, 0.2), HELL, METALL) end
	teil(m, "TorTafelrand", Vector3.new(11.9, 0.2, 0.4), cf * CFrame.new(0, 19.9, -0.3), ROT, NEON)
	local bild = teil(m, "TorBild", Vector3.new(11, 4.2, 0.2), cf * CFrame.new(0, 17.4, -0.5), SCHWARZ, GLATT)
	local sg = Instance.new("SurfaceGui")
	sg.AutoLocalize = false
	sg.Face, sg.SizingMode, sg.PixelsPerStud, sg.LightInfluence, sg.Brightness = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 0, 1.3
	schrift(sg, "PRIVATE RUNDE", UDim2.fromScale(0.04, 0.04), UDim2.fromScale(0.92, 0.26), 44, ROT)
	table.clear(ziffern)
	if privat then
		for i = 1, 6 do
			local k = Instance.new("Frame")
			k.BackgroundColor3, k.BackgroundTransparency, k.BorderSizePixel = Color3.fromRGB(44, 50, 66), 0.25, 0
			k.Position, k.Size = UDim2.fromScale(0.05 + (i - 1) * 0.153, 0.33), UDim2.fromScale(0.137, 0.42)
			local e = Instance.new("UICorner")
			e.CornerRadius = UDim.new(0, 8)
			e.Parent = k
			local l = schrift(k, "", UDim2.fromScale(0.05, 0.02), UDim2.fromScale(0.9, 0.96), 74, Color3.fromRGB(255, 244, 226))
			l:SetAttribute("Fest", true) -- ein Code wird nie übersetzt
			k.Parent = sg
			ziffern[i] = l
		end
		schrift(sg, "Mit diesem Code kommen deine Freunde dazu", UDim2.fromScale(0.04, 0.79), UDim2.fromScale(0.92, 0.17), 26, Color3.fromRGB(215, 224, 240))
	else
		schrift(sg, "Eigene Regeln, eigener Server, nur mit deinen Freunden", UDim2.fromScale(0.05, 0.36), UDim2.fromScale(0.9, 0.5), 44, Color3.fromRGB(225, 232, 246))
	end
	sg.Parent = bild
end

-- Pult mit Tastenfeld rechts neben dem Tor: hier hängt der Hinweis zum Öffnen
local function pult(m: Model, cf: CFrame)
	local p = cf * CFrame.new(-3.9, 0, -4.2) * CFrame.Angles(0, RAD(-16), 0)
	teil(m, "TorPult", Vector3.new(1.5, 3.4, 1.3), p * CFrame.new(0, 1.9, 0), STAHL, METALL, true)
	local kopf = p * CFrame.new(0, 3.9, -0.1) * CFrame.Angles(RAD(-32), 0, 0)
	teil(m, "TorPultkopf", Vector3.new(2.5, 1.9, 0.6), kopf, DUNKEL, METALL, true)
	for y = 0, 3 do
		for x = 0, 2 do
			teil(m, "TorTaste", Vector3.new(0.5, 0.3, 0.16), kopf * CFrame.new((x - 1) * 0.66, 0.6 - y * 0.4, -0.35), if y == 3 and x == 1 then ROT else HELL, if y == 3 and x == 1 then NEON else GLATT)
		end
	end
	local pr = Instance.new("ProximityPrompt")
	pr.AutoLocalize = false
	pr.ActionText, pr.ObjectText = "Öffnen", "PRIVATE RUNDE"
	pr:SetAttribute("AktionDe", pr.ActionText)
	pr:SetAttribute("DingDe", pr.ObjectText)
	pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = 0, 14, false
	pr:SetAttribute("Reiter", "privat")
	pr.Parent = m:FindFirstChild("TorPultkopf")
end

-- Stellt das Tor in die Halle. privat = true: in der privaten Runde, die Tafel zeigt dann den Code
function T.bauen(privat: boolean): Model?
	local halle = workspace:FindFirstChild("Lobby")
	if not halle then return nil end
	if modell and modell.Parent == halle then return modell end
	local grad, r = platz()
	local w = RAD(grad)
	local mitte: Vector3 = Lobby.MITTE
	local ort = mitte + Vector3.new(math.sin(w) * r, 0, -math.cos(w) * r)
	local cf = CFrame.lookAt(ort, mitte) -- −Z zeigt zur Hallenmitte
	local m = Instance.new("Model")
	m.Name = "Privattor"
	teil(m, "TorSockel", Vector3.new(13.6, 0.55, 7.4), cf * CFrame.new(0, 0.27, -0.2), DUNKEL, RIFFEL, true)
	teil(m, "TorSchwelle", Vector3.new(8.4, 0.12, 0.5), cf * CFrame.new(0, 0.6, -3.4), ROT, NEON)
	for i = -3, 3 do -- schwarz-gelbe Warnkante
		teil(m, "TorWarn", Vector3.new(0.9, 0.1, 0.7), cf * CFrame.new(i * 1.8, 0.58, -2.6) * CFrame.Angles(0, RAD(28), 0), WARN, GLATT)
	end
	pfeiler(m, cf, -5.4)
	pfeiler(m, cf, 5.4)
	teil(m, "TorBogen", Vector3.new(8.2, 2.4, 4.4), cf * CFrame.new(0, 14, 0.4), STAHL, METALL, true)
	teil(m, "TorBogenlicht", Vector3.new(6.6, 0.22, 0.3), cf * CFrame.new(0, 12.7, -1.7), ROT, NEON)
	tuer(m, cf)
	tafel(m, cf, privat)
	pult(m, cf)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = ROT, 20, 1.1, false
	l.Parent = m:FindFirstChild("TorPlatte")
	m.Parent = halle
	modell = m
	return m
end
-- Code auf die Tafel; nil = noch keiner da
function T.zeigen(code: string?)
	for i, l in ziffern do
		if l.Parent then l.Text = if code then string.sub(code, i, i) else "–" end
	end
	if modell then modell:SetAttribute("Code", code) end -- der Spieler-Teil lässt die Tafel dazu klicken
end

return T
