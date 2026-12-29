--!strict
-- Ferne (23.12.): alles, was hinter den Mauern liegt und nur zum Ansehen ist. Jeder Rechner baut es sich selbst – der Server weiß nichts davon.
--   1. das Gelände (Gelaende.luau) an Stelle der kantigen Berge vom Server
--   2. was darauf steht: Tannen, Dschungel, Kirschbäume, Felsbrocken, Kristalle in der Höhle
--   3. Fensterreihen an den Hochhäusern der Stadtkarten und rund um die Lobby, dazwischen Straßen mit Verkehr
--   4. am Himmel: die Erde über der Mondbasis, der Ringplanet über der Neonstadt, Glut und Funken über dem Vulkan
-- „Hoch“ zeigt alles, „Mittel“ nur die Hälfte der Kleinteile, „Niedrig“ nichts davon: Dort bleiben die einfachen Berge des Servers stehen.
-- Gebaut wird in kleinen Zeitscheiben, damit kein Bild hängen bleibt.
local RunService = game:GetService("RunService")
local Form = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Form"))
local Kartenbild = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Kartenbild"))
local Gelaende = require(script.Parent.Gelaende)
local Feldland = require(script.Parent.Feldland)
local Leistung = require(script.Parent.Leistung)

local F = {}

local PI = math.pi
local M = Enum.Material
local c = Color3.fromRGB
local WALZE, KUGEL = Enum.PartType.Cylinder, Enum.PartType.Ball
local WEISS, SCHWARZ = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

F.teile = 0 -- so viele eigene Teile stehen gerade (für die Prüfung)
F.fertig = false -- steht alles?
F.sekunden = 0 -- so lange hat der letzte Bau gerechnet

type Weiter = () -> boolean

-- ---------------------------------------------------------------------------------------------------------
-- Bausteine
-- ---------------------------------------------------------------------------------------------------------

local ordner: Folder? = nil
local saat = 1
local function z(): number
	saat = (saat * 48271) % 2147483647
	return saat / 2147483647
end
local function misch(a: Color3, b: Color3): Color3 return a:Lerp(b, z()) end

local function teil(name: string, form: Enum.PartType?, size: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	if form then p.Shape = form end
	p.Size = size
	p.CFrame = cf
	p.Color = farbe
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = ordner
	F.teile += 1
	return p
end
local function kugel(name: string, d: number, ort: Vector3, farbe: Color3, mat: Enum.Material): Part
	return teil(name, KUGEL, Vector3.new(d, d, d), CFrame.new(ort), farbe, mat)
end
-- Fertige Form (Form.luau), glatt
local function form(name: string, art: Form.Art, size: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material?): Part
	local p = teil(name, nil, size, cf, farbe, mat or M.SmoothPlastic)
	Form.netz(p, art)
	return p
end
local function kegel(name: string, breit: number, hoch: number, cf: CFrame, farbe: Color3): Part
	return form(name, "kegel", Vector3.new(breit, hoch, breit), cf, farbe)
end

-- unsichtbarer Träger für Lichtbänder und Teilchen
local function traeger(name: string, ort: Vector3): Part
	local p = teil(name, nil, Vector3.new(1, 1, 1), CFrame.new(ort), WEISS, M.SmoothPlastic)
	p.Transparency = 1
	return p
end
local function ansatz(an: BasePart, cf: CFrame): Attachment
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = an
	return a
end
-- Lichtband zwischen zwei Ansätzen. tempo 0 = das Bild steht still (Roblox lässt es sonst von selbst wandern)
local GLUT = "rbxasset://textures/particles/explosion01_core_main.dds"
local RAUCH = "rbxasset://textures/particles/smoke_main.dds"
local SCHEIN = "rbxasset://textures/particles/explosion01_implosion_main.dds" -- weißer weicher Fleck: nimmt jede Farbe an (GLUT ist von sich aus orange)
local function band(an: BasePart, a: Attachment, b: Attachment, breit0: number, breit1: number, bild: string, laenge: number?, tempo: number, f0: Color3, f1: Color3, durch: { NumberSequenceKeypoint }, zurKamera: boolean): Beam
	local s = Instance.new("Beam")
	s.Attachment0, s.Attachment1 = a, b
	s.FaceCamera = zurKamera
	s.Width0, s.Width1 = breit0, breit1
	s.Segments = 6
	s.LightEmission, s.LightInfluence, s.Brightness = 1, 0, 1
	s.Color = ColorSequence.new(f0, f1)
	s.TextureSpeed = tempo
	s.Texture = bild
	s.TextureMode = if laenge then Enum.TextureMode.Wrap else Enum.TextureMode.Stretch
	s.TextureLength = laenge or 1
	s.Transparency = NumberSequence.new(durch)
	s.Parent = an
	return s
end
local function K(t: number, w: number): NumberSequenceKeypoint return NumberSequenceKeypoint.new(t, w) end

-- Punkte auf dem Gelände: rundum, zwischen d0 und d1 Studs hinter der Mauer, nur wo es nicht zu steil und nicht unter Wasser ist
type Platz = { ort: Vector3, d: number }
local function plaetze(L: Gelaende.Land, W: number, H: number, n: number, d0: number, d1: number, steil: number, tief: number, weiter: Weiter): { Platz }
	local aus: { Platz } = {}
	local versuche = 0
	while #aus < n and versuche < n * 6 do
		versuche += 1
		local a = (versuche + z() * 0.8) * 2.39996 -- goldener Winkel: verteilt sich von selbst
		local d = d0 + (d1 - d0) * z() ^ 1.4
		local x, zz = Gelaende.ort(W, H, a, d)
		local h = Gelaende.hoehe(L, W, H, x, zz)
		local gx, gz = Gelaende.hoehe(L, W, H, x + 4, zz) - h, Gelaende.hoehe(L, W, H, x, zz + 4) - h
		if h > tief and math.sqrt(gx * gx + gz * gz) / 4 < steil then table.insert(aus, { ort = Vector3.new(x, h, zz), d = d }) end
		if versuche % 12 == 0 and not weiter() then return {} end -- abgebrochen: nichts mehr hinstellen, die nächste Karte steht vielleicht schon
	end
	return aus
end

-- ---------------------------------------------------------------------------------------------------------
-- Was auf dem Gelände steht
-- ---------------------------------------------------------------------------------------------------------

-- Tanne aus drei oder vier Kegeln, die nach oben schmaler und heller werden; auf jedem ein Schneehut
local function tanne(p: Platz, h: number, nadel: { Color3 }, schnee: Color3?)
	local nah = p.d < 120
	local lagen = if nah then 4 else 3
	local o = CFrame.new(p.ort) * CFrame.Angles((z() - 0.5) * 0.07, z() * PI, (z() - 0.5) * 0.07)
	if nah then teil("Stamm", WALZE, Vector3.new(h * 0.3, h * 0.055, h * 0.055), o * CFrame.new(0, h * 0.06, 0) * CFrame.Angles(0, 0, PI / 2), c(84, 60, 46), M.Wood) end
	for i = 0, lagen - 1 do
		local t = i / (lagen - 1)
		local breit, hoch = h * (0.47 - 0.27 * t), h * (0.42 - 0.12 * t)
		local unten = h * (0.1 + 0.6 * t)
		kegel("Tanne", breit, hoch, o * CFrame.new(0, unten + hoch / 2, 0), nadel[1]:Lerp(nadel[2], t * 0.8 + z() * 0.2))
		if schnee and (nah or i == lagen - 1) then
			local k = 0.5 + 0.12 * t
			kegel("Tanne", breit * k * 1.04, hoch * k, o * CFrame.new(0, unten + hoch * (1.03 - k / 2), 0), schnee)
		end
	end
end
-- Baum: eine große Krone aus einer Wolke, darauf eine oder zwei kleinere. Weit weg sitzen die Kronen ohne Stamm am Boden, wie ein Waldrand.
local function baum(p: Platz, h: number, laub: { Color3 }, stamm: Color3)
	local nah = p.d < 170
	local y = if nah then 0.62 else 0.27
	if nah then teil("Stamm", WALZE, Vector3.new(h * 0.7, h * 0.09, h * 0.09), CFrame.new(p.ort + Vector3.new(0, h * 0.3, 0)) * CFrame.Angles(0, 0, PI / 2 + (z() - 0.5) * 0.2), stamm, M.Wood) end
	local w = z() * PI * 2
	local function wolke(dx: number, dy: number, dz: number, breit: number, t: number, dreh: number)
		local g = breit * h
		form("Krone", "wolke", Vector3.new(g, g * 0.7, g * 0.86), CFrame.new(p.ort + Vector3.new(dx, dy, dz) * h) * CFrame.Angles(0, dreh, 0), laub[1]:Lerp(laub[2], t))
	end
	wolke(0, y, 0, 0.86, 0.15 + z() * 0.25, w)
	wolke(math.cos(w) * 0.16, y + 0.2, math.sin(w) * 0.16, 0.56, 0.55 + z() * 0.4, w + 1.3)
	if nah then wolke(-math.cos(w) * 0.3, y - 0.04, -math.sin(w) * 0.3, 0.46, 0.2 + z() * 0.3, w + 2.6) end
end
-- Felsbrocken aus demselben Gelände wie die Berge: zwei, drei Beulen, die ineinander übergehen
local function felsen(p: Vector3, r: number, mat: Enum.Material)
	local T = workspace.Terrain
	T:FillBall(p + Vector3.new(0, r * 0.2, 0), r, mat)
	local w = z() * PI * 2
	for i = 1, 2 do
		local s = r * (0.75 - i * 0.12)
		T:FillBall(p + Vector3.new(math.cos(w + i * 2.3) * r * 0.9, s * 0.1, math.sin(w + i * 2.3) * r * 0.9), s, mat)
	end
end

type Bau = (L: Gelaende.Land, W: number, H: number, k: number, weiter: Weiter) -> ()
local BEIWERK: { [string]: Bau } = {}

function BEIWERK.ice(L, W, H, k, weiter)
	for _, p in plaetze(L, W, H, math.floor(52 * k), 32, 230, 0.8, -3, weiter) do
		tanne(p, 15 + z() * 14, { c(34, 78, 70), c(74, 130, 108) }, if z() < 0.75 then c(238, 245, 252) else nil)
		if not weiter() then return end
	end
end

-- Wasserfall: eine Wasserfläche, davor Strähnen, die verschieden schnell fallen, dazu Gischt am Fuß. fuss: +Z zeigt zum Spielfeld
local function wasserfall(fuss: CFrame, breit: number, hoch: number, k: number)
	local t = traeger("Wasserband", fuss.Position)
	t.CFrame = fuss
	local QUER = Vector3.new(1, 0, 0)
	local function bahn(x: number, vor: number, b0: number, b1: number, bild: string, laenge: number?, tempo: number, f0: Color3, f1: Color3, durch: { NumberSequenceKeypoint })
		-- oben schießt das Wasser über die Kante, dann fällt es senkrecht
		local o = ansatz(t, CFrame.fromMatrix(Vector3.new(x, hoch, vor - 9), Vector3.new(0, -0.25, 1).Unit, QUER))
		local u = ansatz(t, CFrame.fromMatrix(Vector3.new(x * 1.1, 0, vor + 2), Vector3.new(0, -1, 0), QUER))
		local s = band(t, o, u, b0, b1, bild, laenge, tempo, f0, f1, durch, false)
		s.CurveSize0, s.CurveSize1 = 12, hoch * 0.45
		s.Segments = 12
		s.LightEmission, s.LightInfluence = 0.15, 1
	end
	bahn(0, 0, breit, breit * 1.15, "", nil, 0, c(120, 178, 196), c(176, 216, 226), { K(0, 0.15), K(1, 0.35) })
	for i = 1, math.floor(7 * k) + 2 do
		local x = (i / (7 * k + 3) - 0.5) * breit * 0.92
		bahn(x, 0.3 + (i % 3) * 0.25, breit * 0.2, breit * 0.3, RAUCH, 20 + (i % 4) * 7, 1 + (i % 3) * 0.25, c(228, 244, 250), WEISS, { K(0, 0.3), K(0.15, 0.05), K(0.8, 0.1), K(1, 0.5) })
	end
	local e = Instance.new("ParticleEmitter")
	e.Name = "Gischt"
	e.Texture = RAUCH
	e.Color = ColorSequence.new(WEISS)
	e.LightInfluence = 0.8
	e.Size = NumberSequence.new({ K(0, 7), K(1, 22) })
	e.Transparency = NumberSequence.new({ K(0, 1), K(0.2, 0.62), K(1, 1) })
	e.Rate = 7 * k
	e.Lifetime = NumberRange.new(2.4, 4)
	e.Speed = NumberRange.new(5, 10)
	e.SpreadAngle = Vector2.new(46, 46)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-14, 14)
	e.EmissionDirection = Enum.NormalId.Top
	e.Parent = t
end
function BEIWERK.temple(L, W, H, k, weiter)
	local x, zz = Gelaende.ort(W, H, PI / 2 - 0.15, 58)
	wasserfall(CFrame.new(x, -1, zz - 11) * CFrame.Angles(0, PI, 0), 16, 75, k)
	for _, p in plaetze(L, W, H, math.floor(64 * k), 30, 240, 1.1, -3, weiter) do
		baum(p, 15 + z() * 13, { c(74, 128, 62), c(150, 190, 92) }, c(104, 80, 56))
		if not weiter() then return end
	end
end
function BEIWERK.sakura(L, W, H, k, weiter)
	for _, p in plaetze(L, W, H, math.floor(64 * k), 34, 250, 0.8, -1, weiter) do
		local weiss = z() < 0.25
		baum(p, 13 + z() * 10, if weiss then { c(232, 226, 234), c(255, 246, 250) } else { c(236, 138, 180), c(255, 206, 224) }, c(98, 66, 52))
		if not weiter() then return end
	end
end
function BEIWERK.port(L, W, H, k, weiter)
	for _, p in plaetze(L, W, H, math.floor(40 * k), 130, 300, 0.8, 2, weiter) do
		baum(p, 12 + z() * 9, { c(84, 128, 70), c(140, 172, 96) }, c(104, 80, 56))
		if not weiter() then return end
	end
	for _, p in plaetze(L, W, H, math.floor(16 * k), 235, 320, 0.45, 2, weiter) do -- Häuser an der Küste
		local b = CFrame.new(p.ort) * CFrame.Angles(0, z() * PI, 0)
		teil("Kuestenhaus", nil, Vector3.new(16, 11, 11), b * CFrame.new(0, 5, 0), misch(c(244, 236, 220), c(222, 206, 190)), M.Plaster)
		for _, s in { 0, PI } do teil("Kuestendach", Enum.PartType.Wedge, Vector3.new(17.4, 6, 6.6), b * CFrame.Angles(0, s, 0) * CFrame.new(0, 13.4, -3.3), c(172, 84, 62), M.RoofShingles) end
	end
end
function BEIWERK.desert(L, W, H, k, weiter)
	for _, p in plaetze(L, W, H, math.floor(30 * k), 46, 240, 0.7, -3, weiter) do felsen(p.ort, 3 + z() * 5, M.Sandstone) end
end
function BEIWERK.moon(L, W, H, k, weiter)
	for _, p in plaetze(L, W, H, math.floor(36 * k), 32, 220, 0.6, -6, weiter) do felsen(p.ort, 2.6 + z() * 4.6, if z() < 0.5 then M.Slate else M.Sand) end
end
function BEIWERK.roof(L, W, H, k, weiter)
	for _, p in plaetze(L, W, H, math.floor(64 * k), 320, 420, 0.9, 6, weiter) do
		baum(p, 19 + z() * 14, { c(92, 130, 84), c(146, 172, 110) }, c(104, 80, 56))
		if not weiter() then return end
	end
end

-- Vulkan: Rauchsäule, von unten rot beleuchtet, Glutschein über dem Krater und eine Lavafontäne
function BEIWERK.lava(L, W, H, k, weiter)
	local x, zz = Gelaende.ort(W, H, -PI / 2 + 0.2, 226)
	local y = Gelaende.hoehe(L, W, H, x, zz)
	local t = traeger("Krater", Vector3.new(x, y, zz))
	local s = band(t, ansatz(t, CFrame.new(0, -70, 0) * CFrame.Angles(0, 0, PI / 2)), ansatz(t, CFrame.new(0, 150, 0) * CFrame.Angles(0, 0, PI / 2)), 150, 230, GLUT, nil, 0, c(255, 120, 40), c(230, 60, 24), { K(0, 0.1), K(0.55, 0.3), K(1, 1) }, true)
	s.Name = "Glutschein"
	s.Brightness = 2.2
	local f = Instance.new("ParticleEmitter")
	f.Name = "Lavafontaene"
	f.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	f.Color = ColorSequence.new(c(255, 220, 120), c(255, 70, 20))
	f.LightEmission, f.LightInfluence, f.Brightness = 1, 0, 5
	f.Size = NumberSequence.new({ K(0, 12), K(1, 4) })
	f.Transparency = NumberSequence.new({ K(0, 0), K(0.7, 0.2), K(1, 1) })
	f.Rate = 34 * k
	f.Lifetime = NumberRange.new(2.4, 3.8)
	f.Speed = NumberRange.new(56, 96)
	f.SpreadAngle = Vector2.new(20, 20)
	f.Acceleration = Vector3.new(0, -38, 0)
	f.EmissionDirection = Enum.NormalId.Top
	f.Parent = t
	local r = Instance.new("ParticleEmitter")
	r.Name = "Vulkanrauch"
	r.Texture = RAUCH
	r.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c(255, 110, 50)), ColorSequenceKeypoint.new(0.25, c(150, 60, 44)), ColorSequenceKeypoint.new(1, c(58, 34, 40)) })
	r.LightInfluence, r.LightEmission = 0, 0.25
	r.Size = NumberSequence.new({ K(0, 40), K(1, 150) })
	r.Transparency = NumberSequence.new({ K(0, 1), K(0.1, 0.35), K(0.6, 0.6), K(1, 1) })
	r.Rate = 2.6 * k
	r.Lifetime = NumberRange.new(10, 14)
	r.Speed = NumberRange.new(20, 30)
	r.SpreadAngle = Vector2.new(10, 10)
	r.Acceleration = Vector3.new(2.4, 0, 0)
	r.Rotation = NumberRange.new(0, 360)
	r.RotSpeed = NumberRange.new(-8, 8)
	r.EmissionDirection = Enum.NormalId.Top
	r.Parent = t
	for _, p in plaetze(L, W, H, math.floor(26 * k), 34, 160, 0.9, -3, weiter) do felsen(p.ort, 3 + z() * 4.5, M.Rock) end
end

-- Höhle: Kristallnester an Wänden und Decke, Lichtbahnen durch die Öffnungen
local KRISTALL = { c(150, 80, 255), c(40, 210, 240), c(240, 70, 190) }
-- Ein Nest: ein hoher Kristall, drei kleinere lehnen sich schräg nach außen. Die Flächen sind matt, nur die Kanten leuchten – ganz aus Licht sahen sie aus wie Federn
local NEST = { { 1.05, 0.2, 0.06 }, { 0.74, 0.16, 0.5 }, { 0.56, 0.14, 0.72 }, { 0.42, 0.12, 0.9 } } -- Höhe, Dicke, Neigung
local function nest(fuss: CFrame, h: number, farbe: Color3)
	local ton, satt = farbe:ToHSV()
	local grund = Color3.fromHSV(ton, satt, 0.72)
	for j, q in NEST do
		local hh, w = h * q[1], h * q[2]
		local cf = fuss * CFrame.Angles(0, j * 2.2 + z() * 0.6, 0) * CFrame.Angles(0, 0, q[3]) * CFrame.Angles(0, z() * 1.5, 0) * CFrame.new(0, hh * 0.42, 0)
		teil("Kristall", nil, Vector3.new(w, hh, w), cf, if j % 2 == 0 then grund:Lerp(WEISS, 0.18) else grund, M.SmoothPlastic).Reflectance = 0.06
		if j < 3 then
			for s = -1, 1, 2 do teil("Kristallkante", nil, Vector3.new(w * 0.12, hh, w * 0.12), cf * CFrame.new(s * w / 2, 0, w / 2), farbe, M.Neon) end
		end
	end
end
function BEIWERK.cave(L, W, H, k, weiter)
	-- an den Wänden: von innen nach außen gehen, bis der Fels hoch genug ist
	local n = math.floor(20 * k)
	for i = 1, n do
		local a = (i + z() * 0.7) / n * PI * 2
		local ziel = 16 + z() * 52
		for d = 34, 150, 4 do
			local x, zz = Gelaende.ort(W, H, a, d)
			local h = Gelaende.hoehe(L, W, H, x, zz)
			if h > ziel then
				local gx, gz = Gelaende.hoehe(L, W, H, x + 4, zz) - h, Gelaende.hoehe(L, W, H, x, zz + 4) - h
				local raus = Vector3.new(-gx, 4, -gz).Unit
				local p = Vector3.new(x, h - 1, zz)
				nest(CFrame.lookAt(p, p + raus) * CFrame.Angles(-PI / 2, 0, 0), 24 + z() * 20, KRISTALL[i % 3 + 1])
				break
			end
		end
		if not weiter() then return end
	end
	local decke = L.decke
	if not decke then return end
	local haengt, strahl = 0, 0
	for i = 1, 90 do
		local x, zz = (z() - 0.5) * (W + 60), (z() - 0.5) * (H + 60)
		local dx, dz = math.max(math.abs(x) - W / 2, 0), math.max(math.abs(zz) - H / 2, 0)
		local y = decke(x, zz, math.sqrt(dx * dx + dz * dz))
		if y and haengt < 12 * k then
			haengt += 1
			nest(CFrame.new(x, y + 2, zz) * CFrame.Angles(PI + (z() - 0.5) * 0.5, 0, (z() - 0.5) * 0.5), 14 + z() * 14, KRISTALL[haengt % 3 + 1])
		elseif not y and strahl < 5 and math.abs(x) < W / 2 - 10 and math.abs(zz) < H / 2 - 8 then
			strahl += 1
			local t = traeger("Lichtbahn", Vector3.new(x, 0, zz))
			local b = band(t, ansatz(t, CFrame.new(-34, 118, 10) * CFrame.Angles(0, 0, PI / 2)), ansatz(t, CFrame.new(16, -2, -4) * CFrame.Angles(0, 0, PI / 2)), 16, 34, SCHEIN, nil, 0, c(150, 170, 255), c(110, 90, 220), { K(0, 1), K(0.2, 0.72), K(0.75, 0.86), K(1, 1) }, true)
			b.Brightness = 0.8
		end
		if not weiter() then return end
	end
end

-- ---------------------------------------------------------------------------------------------------------
-- Städte: Boden, Straßen und Verkehr zwischen den Häusern
-- ---------------------------------------------------------------------------------------------------------

-- Lichterkette von a nach b: lauter helle Striche, die mit „tempo“ wandern (Autos auf der Straße, Lufttaxis zwischen den Türmen)
local function lichterkette(a: Vector3, b: Vector3, breit: number, laenge: number, tempo: number, f: Color3, hell: number)
	local t = traeger("Lichterkette", (a + b) / 2)
	local r = CFrame.lookAt(Vector3.zero, b - a) * CFrame.Angles(0, PI / 2, 0)
	local s = band(t, ansatz(t, r + (a - t.Position)), ansatz(t, r + (b - t.Position)), breit, breit, SCHEIN, laenge, tempo, f, f, { K(0, 1), K(0.12, 0.1), K(0.88, 0.1), K(1, 1) }, true)
	s.Brightness = hell
end
type Stadt = { boden: Color3, block: { Color3 }, strasse: Color3, hin: Color3, her: Color3, hell: number, luft: { Color3 }?, kante: { Color3 }? }
local STADT: { [string]: Stadt } = {
	roof = { boden = c(96, 104, 112), block = { c(150, 152, 150), c(112, 140, 92), c(168, 160, 150) }, strasse = c(72, 78, 88), hin = c(255, 250, 236), her = c(220, 90, 70), hell = 0.5 },
	hall = { boden = c(44, 46, 58), block = { c(62, 64, 78), c(54, 56, 66), c(70, 66, 74) }, strasse = c(34, 36, 46), hin = c(255, 226, 170), her = c(255, 70, 50), hell = 1.4 },
	neon = { boden = c(38, 28, 84), block = { c(54, 40, 110), c(46, 36, 98), c(64, 40, 106) }, strasse = c(24, 20, 52), kante = { c(255, 60, 190), c(60, 210, 255) }, hin = c(150, 236, 255), her = c(255, 70, 200), hell = 2, luft = { c(150, 236, 255), c(255, 90, 210), c(255, 214, 140), c(170, 130, 255) } },
}
local function stadt(S: Stadt, W: number, H: number, k: number, weiter: Weiter)
	local REIHEN = if k >= 1 then 4 else 2
	teil("Stadtboden", nil, Vector3.new(1300, 0.1, 1200), CFrame.new(0, -0.74, 0), S.boden, M.Concrete)
	for i = 0, REIHEN - 1 do
		local d = 26 + i * 60
		for s = -1, 1, 2 do
			for quer = 0, 1 do
				local lang = (if quer == 0 then W else H) + 460
				local weg = s * ((if quer == 0 then H else W) / 2 + d)
				local o = CFrame.Angles(0, quer * PI / 2, 0) * CFrame.new(0, 0, weg)
				teil("Strasse", nil, Vector3.new(lang, 0.1, 13), o * CFrame.new(0, -0.68 + quer * 0.02, 0), S.strasse, M.Asphalt)
				local kante = S.kante
				if kante then
					for seite = 1, 2 do teil("Strassenkante", nil, Vector3.new(lang, 0.16, 0.5), o * CFrame.new(0, -0.6 + quer * 0.02, seite * 13.6 - 20.4), kante[1 + (seite + quer + i) % 2], M.Neon) end
				end
				for seite = -1, 1, 2 do
					local a, b = o * Vector3.new(-lang / 2, 0.9, seite * 2.8), o * Vector3.new(lang / 2, 0.9, seite * 2.8)
					if seite < 0 then a, b = b, a end
					lichterkette(a, b, 1.5, 24 + ((i + quer) % 3) * 9, 0.5 + z() * 0.35, if seite < 0 then S.hin else S.her, S.hell)
				end
				-- Häuserblöcke zwischen dieser und der nächsten Straße, unterbrochen von Querstraßen
				local felder = 4
				for j = 1, felder do
					local breite = (lang - 300) / felder
					teil("Stadtblock", nil, Vector3.new(breite - 12, 0.5, 40), o * CFrame.new((j - 0.5 - felder / 2) * breite, -0.5, s * 30 * (if quer == 0 then 1 else 1)), S.block[1 + math.floor(z() * #S.block)], M.Concrete)
				end
			end
		end
		if not weiter() then return end
	end
	local luft = S.luft
	if not luft then return end
	-- Lufttaxis: Bahnen quer durch die Türme, in verschiedenen Höhen
	for i = 1, math.floor(9 * k) do
		local a = i * 2.39996
		local mx, mz = Gelaende.ort(W, H, a, 46 + (i % 3) * 44)
		local r = Vector3.new(-math.sin(a + (z() - 0.5) * 0.7), 0, math.cos(a + (z() - 0.5) * 0.7)).Unit
		local m = Vector3.new(mx, 34 + (i % 4) * 15 + z() * 6, mz)
		local f = luft[1 + i % #luft]
		lichterkette(m - r * 230, m + r * 230 + Vector3.new(0, (z() - 0.5) * 24, 0), 1.8, 30 + z() * 16, (0.35 + z() * 0.4) * (if i % 2 == 0 then 1 else -1), f, 3)
	end
end

-- ---------------------------------------------------------------------------------------------------------
-- Am Himmel
-- ---------------------------------------------------------------------------------------------------------

-- Kugelkappe: eine etwas kleinere Kugel, die nur in Richtung v knapp aus der großen herausschaut (weit: halber Öffnungswinkel)
local function kappe(name: string, o: CFrame, R: number, v: Vector3, weit: number, vor: number, f: Color3): Part
	local s = (vor * vor - 1) / 2 * R / (vor - math.cos(weit))
	return kugel(name, (vor * R - s) * 2, (o * CFrame.new(v.Unit * s)).Position, f, M.SmoothPlastic)
end
local LANDMASSEN = { -- Richtung, Öffnungswinkel in Grad, Farbe (1 grün, 2 braun)
	{ -0.45, 0.42, 0.8, 24, 1 }, { -0.68, 0.18, 0.7, 19, 1 }, { -0.3, 0.12, 0.95, 13, 2 }, { -0.5, 0.62, 0.55, 17, 2 },
	{ -0.36, -0.35, 0.86, 18, 1 }, { -0.3, -0.62, 0.72, 13, 1 }, { 0.5, 0.36, 0.78, 25, 2 }, { 0.72, 0.5, 0.48, 20, 1 },
	{ 0.42, -0.02, 0.92, 20, 1 }, { 0.5, -0.34, 0.8, 16, 2 }, { 0.86, 0.1, 0.5, 16, 1 }, { 0.84, -0.45, 0.3, 14, 2 },
}
local WOLKEN = { { -0.1, 0.3, 0.95, 17 }, { 0.16, 0.22, 0.96, 12 }, { -0.6, -0.12, 0.8, 15 }, { 0.62, -0.62, 0.5, 18 }, { 0.3, 0.66, 0.68, 14 }, { -0.2, -0.8, 0.55, 16 } }
local HIMMEL: { [string]: (W: number, H: number) -> () } = {}
function HIMMEL.moon(W, H)
	local R = 62
	local ort = Vector3.new(-W * 0.3, 205, -H / 2 - 260)
	local o = CFrame.lookAt(ort, Vector3.new(0, 6, 0)) * CFrame.Angles(0, PI, 0) * CFrame.Angles(0.35, 0, 0.3) -- +Z zeigt zum Spielfeld
	kugel("Erde", R * 2, ort, c(30, 84, 176), M.SmoothPlastic)
	for _, l in LANDMASSEN do kappe("Erdteil", o, R, Vector3.new(l[1], l[2], l[3]), math.rad(l[4]), 1.03, if l[5] == 1 then c(76, 134, 66) else c(158, 134, 86)) end
	for _, s in { 1, -1 } do kappe("Erdteil", o, R, Vector3.new(0, s, 0.1), math.rad(22), 1.035, c(240, 246, 252)) end
	for _, w in WOLKEN do kappe("Erdwolke", o, R, Vector3.new(w[1], w[2], w[3]), math.rad(w[4]), 1.06, WEISS).Transparency = 0.45 end
	local luft = kugel("Erdluft", R * 2.2, ort, c(120, 180, 255), M.ForceField)
	luft.Transparency = 0.2
end
function HIMMEL.neon(W, H)
	-- Ringplanet: eine gestreifte Kugel und ein flacher Ring aus Lichtbändern
	local R = 96
	local ort = Vector3.new(W * 0.5 + 130, 330, H / 2 + 560)
	local o = CFrame.lookAt(ort, Vector3.new(0, 6, 0)) * CFrame.Angles(0, PI, 0) * CFrame.Angles(0.42, 0, 0.36)
	kugel("Planet", R * 2, ort, c(196, 84, 206), M.SmoothPlastic)
	for i, b in { { 0.5, c(120, 60, 190) }, { 0.16, c(238, 132, 214) }, { -0.2, c(130, 70, 200) }, { -0.55, c(226, 110, 190) } } do
		local h = b[1] :: number
		local r = math.sqrt(1 - h * h) * R * 1.006
		teil("Planetband", WALZE, Vector3.new(R * (0.13 + (i % 2) * 0.05), r * 2, r * 2), o * CFrame.new(0, h * R, 0) * CFrame.Angles(0, 0, PI / 2), b[2] :: Color3, M.SmoothPlastic)
	end
	local t = traeger("Planetring", ort)
	local n = 28
	for _, ring in { { 1.62, 0.34, 0.25, c(255, 190, 240) }, { 2.0, 0.24, 0.5, c(150, 220, 255) } } do
		local mitte, breit = R * (ring[1] :: number), R * (ring[2] :: number)
		local letzter: Attachment? = nil
		for i = 0, n do
			local w = i / n * PI * 2
			-- Ansatz: X zeigt den Ring entlang, Y nach außen
			local a = ansatz(t, (o - ort) * CFrame.Angles(0, -w, 0) * CFrame.new(mitte, 0, 0) * CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, 1), Vector3.new(1, 0, 0)))
			if letzter then
				local b = Instance.new("Beam")
				b.Attachment0, b.Attachment1 = letzter, a
				b.FaceCamera = false
				b.Width0, b.Width1 = breit, breit
				b.Segments = 1
				b.LightEmission, b.LightInfluence, b.Brightness = 0.6, 0, 1
				b.Color = ColorSequence.new(ring[4] :: Color3)
				b.Transparency = NumberSequence.new(ring[3] :: number)
				b.Parent = t
			end
			letzter = a
		end
	end
end

-- ---------------------------------------------------------------------------------------------------------
-- Fenster an den Hochhäusern
-- ---------------------------------------------------------------------------------------------------------

local LICHTER: { [string]: { Color3 } } = {
	hall = { c(214, 160, 88), c(196, 150, 96), c(120, 150, 190), c(224, 186, 126) },
	neon = { c(196, 70, 180), c(60, 170, 200), c(210, 170, 120), c(120, 96, 210) },
	lobby = { c(60, 170, 200), c(210, 170, 120), c(196, 70, 90), c(120, 130, 210) },
}
-- mitte: dorthin schauen die Leute; von: die Türme; hoechstens: so viele Fensterteile
function F.fenster(tuerme: { BasePart }, mitte: Vector3, welt: string, hoechstens: number, weiter: Weiter): number
	local farben = LICHTER[welt]
	local n = 0
	local jeTurm = math.ceil(hoechstens / math.max(1, #tuerme) * 1.6) -- sonst nähmen die ersten Türme den anderen alle Fenster weg
	local function seite(t: BasePart, nr: number, hin: Vector3, quer: boolean, grenze: number)
		local s = t.Size
		local breit, tief = if quer then s.Z else s.X, if quer then s.X else s.Z
		local vorn = t.CFrame * CFrame.Angles(0, if quer then (if hin.X > 0 then PI / 2 else -PI / 2) else (if hin.Z > 0 then 0 else PI), 0)
		if s.Y > 10 and breit > 6 then
			local reihe = if farben then 6 else 7.5
			local reihen = math.floor((s.Y - 4) / reihe)
			local spalte = 4.4
			local spalten = math.max(1, math.floor((breit - 2) / spalte))
			for r = 1, reihen do
				if n >= grenze then break end
				local y = -s.Y / 2 + 2.4 + (r - 0.5) * reihe
				if farben then
					-- nachts: nur manche Fenster sind hell, oft zwei oder drei nebeneinander
					local i = math.floor(z() * 3)
					while i < spalten do
						local lang = math.min(1 + math.floor(z() * 3), spalten - i)
						if z() < 0.6 then
							local x = -breit / 2 + 1 + (breit - 2 - spalten * spalte) / 2 + (i + lang / 2) * spalte
							teil("Turmfenster", nil, Vector3.new(lang * spalte - 1.1, reihe * 0.42, 0.3), vorn * CFrame.new(x, y, tief / 2 + 0.05), farben[1 + (nr + math.floor(z() * 2.6)) % #farben]:Lerp(SCHWARZ, z() * 0.4), M.Neon)
							n += 1
						end
						i += lang + 1 + math.floor(z() * 2)
					end
				else
					-- am Tag: durchgehende dunkle Glasbänder, die den Himmel spiegeln
					local g = teil("Turmfenster", nil, Vector3.new(breit * 0.88, reihe * 0.46, 0.3), vorn * CFrame.new(0, y, tief / 2 + 0.05), c(84, 112, 140), M.Glass)
					g.Reflectance = 0.25
					n += 1
				end
			end
			if not farben then
				-- schmale Pfeiler teilen die Bänder in einzelne Fenster
				local felder = math.max(2, math.floor(breit / 6))
				for i = 1, felder - 1 do
					teil("Turmpfeiler", nil, Vector3.new(0.8, s.Y - 2, 0.5), vorn * CFrame.new(-breit * 0.44 + i / felder * breit * 0.88, 0, tief / 2 + 0.1), t.Color:Lerp(WEISS, 0.1), t.Material)
					n += 1
				end
			end
		end
	end
	for nr, t in tuerme do
		if n >= hoechstens then break end
		local s = t.Size
		local hin = t.CFrame:VectorToObjectSpace(mitte - t.Position)
		local vx, vz = math.abs(hin.X) * s.Z, math.abs(hin.Z) * s.X -- so viel sieht man von der Seite in Richtung X und der in Richtung Z
		local quer = vx > vz
		seite(t, nr, hin, quer, math.min(hoechstens, n + jeTurm))
		-- nachts leuchtet auch die zweite sichtbare Seite, wenn man genug von ihr sieht
		if farben and math.min(vx, vz) > 0.3 * (vx + vz) then seite(t, nr, hin, not quer, math.min(hoechstens, n + math.ceil(jeTurm / 2))) end
		if not weiter() then break end
	end
	return n
end

-- Hochhäuser am Tag (Bild: turm). Nahe Häuser bekommen Fensterbänder auf beiden sichtbaren Seiten, Pfeiler davor, ein Gesims auf jedem Rücksprung und Geräte auf dem Dach,
-- die im Dunst nur Bänder. Gezählt wird mit: Mehr als „hoechstens“ Teile werden es nie, die nächsten Häuser kommen zuerst dran
function F.fassaden(tuerme: { BasePart }, mitte: Vector3, art: { glas: { Color3 }, sims: Color3, pfeiler: Color3 }, hoechstens: number, weiter: Weiter): number
	local vorher = F.teile
	local liste = table.clone(tuerme)
	local function weg(t: BasePart): number return ((t.Position - mitte) * Vector3.new(1, 0, 1)).Magnitude end
	table.sort(liste, function(a: BasePart, b: BasePart): boolean
		local x, y = math.floor(weg(a) + 0.5), math.floor(weg(b) + 0.5)
		if x ~= y then return x < y end
		return a.Position.Y < b.Position.Y
	end)
	local schraegen: { Vector3 } = {} -- wo das Dach schräg ist, steht nichts darauf
	local bei = if tuerme[1] then tuerme[1].Parent else nil
	for _, t in if bei then bei:GetChildren() else {} do
		if t.Name == "Turmschraege" and t:IsA("BasePart") then table.insert(schraegen, t.Position) end
	end
	for nr, t in liste do
		if F.teile - vorher > hoechstens - 26 then break end
		local s, nah = t.Size, weg(t) < 210
		local hin = t.CFrame:VectorToObjectSpace(mitte - t.Position)
		local vx, vz = math.abs(hin.X) * s.Z, math.abs(hin.Z) * s.X
		local oben, unten = t.Position.Y + s.Y / 2, t.Position.Y - s.Y / 2
		local glas = art.glas[1 + (math.floor(weg(t)) % #art.glas)]
		local reihe = if nah then 5.2 + (math.floor(weg(t)) % 3) * 0.8 else 9.5
		for seite = 1, 2 do
			local quer = (vx > vz) == (seite == 1)
			if seite == 2 and math.min(vx, vz) < 0.22 * (vx + vz) then continue end
			local breit, tief = if quer then s.Z else s.X, if quer then s.X else s.Z
			local vorn = t.CFrame * CFrame.Angles(0, if quer then (if hin.X > 0 then PI / 2 else -PI / 2) else (if hin.Z > 0 then 0 else PI), 0)
			-- was hinter der Mauer verschwindet, bekommt keine Fenster
			local von = math.max(unten + 1.6, 9)
			local n = math.clamp(math.floor((oben - 2 - von) / reihe), 0, 9)
			local je = (oben - 2 - von) / math.max(1, n)
			for r = 1, n do
				local y = von + (r - 0.5) * je - t.Position.Y
				teil("Turmfenster", nil, Vector3.new(breit - 2.6, je * 0.5, 0.3), vorn * CFrame.new(0, y, tief / 2 + 0.06), glas:Lerp(SCHWARZ, z() * 0.16), M.SmoothPlastic)
			end
			if nah and n > 0 then
				local felder = math.clamp(math.floor(breit / 5), 2, 5)
				for i = 1, felder - 1 do
					teil("Turmpfeiler", nil, Vector3.new(0.9, oben - 1.6 - von, 0.8), vorn * CFrame.new((i / felder - 0.5) * (breit - 2.6), (oben - 1.6 + von) / 2 - t.Position.Y, tief / 2 + 0.12), art.pfeiler, M.Concrete)
				end
			end
		end
		teil("Turmsims", nil, Vector3.new(s.X + 1.1, 1.3, s.Z + 1.1), t.CFrame * CFrame.new(0, s.Y / 2 - 0.55, 0), art.sims, M.Concrete)
		if nah then
			-- oberster Teil des Turms: Lüftung, Treppenhaus und ein Wassertank
			local spitze = true
			for _, a in tuerme do
				if a ~= t and math.abs(a.Position.X - t.Position.X) < 1 and math.abs(a.Position.Z - t.Position.Z) < 1 and a.Position.Y > t.Position.Y then spitze = false end
			end
			local dach = t.CFrame * CFrame.new(0, s.Y / 2, 0)
			local schraeg = false
			for _, o in schraegen do schraeg = schraeg or (math.abs(o.X - t.Position.X) < 1 and math.abs(o.Z - t.Position.Z) < 1) end
			if spitze and schraeg then
				-- nichts
			elseif spitze then
				teil("Turmgeraet", nil, Vector3.new(s.X * 0.3, 2.2, s.Z * 0.34), dach * CFrame.new(-s.X * 0.27, 1.2, s.Z * 0.24), art.sims:Lerp(SCHWARZ, 0.25), M.Metal)
				if nr % 2 == 0 then teil("Turmgeraet", WALZE, Vector3.new(3.4, 3, 3), dach * CFrame.new(s.X * 0.3, 1.8, -s.Z * 0.24) * CFrame.Angles(0, 0, PI / 2), art.pfeiler:Lerp(SCHWARZ, 0.3), M.Metal) end
			else
				teil("Turmgeraet", nil, Vector3.new(1.5, 1.3, 1.5), dach * CFrame.new(s.X * 0.43, 0.7, s.Z * 0.43), art.sims:Lerp(SCHWARZ, 0.3), M.Metal)
			end
		end
		if nr % 8 == 0 and not weiter() then break end
	end
	return F.teile - vorher
end

-- Portalkran über dem Schrottplatz: Aus glatten Kästen werden geschweißte Träger mit Gurten, Rippen, Laufsteg und Leiter. Nur „Hoch“
local KRAN: { [string]: boolean } = { Kranbruecke = true, Kranbein = true, Kranmast = true, Kranausleger = true }
function F.kran(k: Instance, weiter: Weiter): number
	local vorher = F.teile
	for _, t in k:GetDescendants() do
		if not t:IsA("BasePart") or not KRAN[t.Name] then continue end
		if not weiter() then break end
		local s = t.Size
		local lang = math.max(s.X, s.Y, s.Z)
		-- in das Maß des Trägers drehen: X läuft die Länge entlang
		local cf = t.CFrame * (if lang == s.X then CFrame.new() elseif lang == s.Y then CFrame.Angles(0, 0, PI / 2) else CFrame.Angles(0, PI / 2, 0))
		local hoch, tief = if lang == s.Y then s.X else s.Y, if lang == s.Z then s.X else s.Z
		local f = t.Color
		for _, q in { -1, 1 } do
			teil("Krangurt", nil, Vector3.new(lang - 0.2, 0.34, tief + 0.7), cf * CFrame.new(0, q * (hoch / 2 - 0.1), 0), f:Lerp(SCHWARZ, 0.22), M.Metal)
		end
		local n = math.clamp(math.floor(lang / 5.4), 3, 26)
		for i = 0, n do
			teil("Kranrippe", nil, Vector3.new(0.34, hoch - 0.3, tief + 0.44), cf * CFrame.new((i / n - 0.5) * (lang - 1.4), 0, 0), f:Lerp(SCHWARZ, 0.34), M.Metal)
		end
		if t.Name == "Kranbruecke" then -- Laufsteg mit Geländer an einer Seite
			local z0 = tief / 2 + 0.9
			teil("Kransteg", nil, Vector3.new(lang - 6, 0.16, 1.3), cf * CFrame.new(0, hoch / 2 - 0.5, z0), c(84, 78, 72), M.DiamondPlate)
			for j = 1, 2 do teil("Krangelaender", nil, Vector3.new(lang - 6, 0.12, 0.12), cf * CFrame.new(0, hoch / 2 - 0.4 + j * 1.05, z0 + 0.6), c(170, 136, 66), M.Metal) end
			for i = 0, 14 do teil("Krangelaender", nil, Vector3.new(0.12, 2.2, 0.12), cf * CFrame.new((i / 14 - 0.5) * (lang - 6.2), hoch / 2 + 0.66, z0 + 0.6), c(150, 120, 62), M.Metal) end
		elseif t.Name == "Kranbein" then -- Leiter
			for _, q in { -0.5, 0.5 } do teil("Kranleiter", nil, Vector3.new(lang - 3, 0.14, 0.14), cf * CFrame.new(0, q, tief / 2 + 0.6), c(112, 104, 94), M.Metal) end
			for i = 1, 14 do teil("Kranleiter", nil, Vector3.new(0.12, 0.9, 0.12), cf * CFrame.new((i / 15 - 0.5) * (lang - 3), 0, tief / 2 + 0.6), c(112, 104, 94), M.Metal) end
		end
	end
	return F.teile - vorher
end

-- ---------------------------------------------------------------------------------------------------------
-- Ablauf
-- ---------------------------------------------------------------------------------------------------------

local lauf = 0 -- jeder neue Bau bekommt eine Nummer; ein älterer merkt daran, dass er aufhören soll
local karte: Instance? = nil -- für diese Karte steht (oder entsteht) die Ferne
local stufe = 0
local steht = "" -- Welt und Maße des Geländes, das schon da ist (Klassik baut je Runde neu – das Gelände darf bleiben)
local versteckt: { [BasePart]: boolean } = {}
local still: { [ParticleEmitter]: boolean } = {} -- abgeschalteter Rauch des Servers
local lauscher: RBXScriptConnection? = nil

local function zeigen()
	for t in versteckt do
		if t.Parent then t.LocalTransparencyModifier = 0 end
	end
	table.clear(versteckt)
	for e in still do
		if e.Parent then e.Enabled = true end
	end
	table.clear(still)
	if lauscher then lauscher:Disconnect() end
	lauscher = nil
end
-- Berge und Hügel des Servers unsichtbar stellen (auch solche, die noch kommen: Zwischen zwei Runden liefert der Server die Zierde in Häppchen)
local function verstecken(zier: Instance, L: Gelaende.Land)
	local function eins(t: Instance)
		if t:IsA("BasePart") and (L.verdeckt[t.Name] or (t.Name == "Gelaende" and not L.platte)) then
			t.LocalTransparencyModifier = 1
			versteckt[t] = true
			local e = t:FindFirstChildWhichIsA("ParticleEmitter")
			if e and e.Enabled then
				e.Enabled = false
				still[e] = true
			end
		end
	end
	for _, t in zier:GetChildren() do eins(t) end
	lauscher = zier.ChildAdded:Connect(eins)
end
local function abbauen()
	lauf += 1
	zeigen()
	if ordner then ordner:Destroy() end
	ordner = nil
	F.teile = 0
	F.fertig = false
end
local function leeren()
	if steht ~= "" then
		steht = ""
		Gelaende.weg()
	end
end

-- Die Karte kommt über viele Bilder verteilt an. Erst wenn eine halbe Sekunde nichts mehr dazukommt, sind alle Türme da.
local function abwarten(o: Instance, gilt: () -> boolean)
	local n, seit, ende = #o:GetChildren(), os.clock(), os.clock() + 15
	while os.clock() < ende and gilt() do
		-- Stockt die Übertragung, fehlt noch etwas (Zahl: server/Karten.luau): dann bis zu 4 Sekunden Geduld
		local fehlt = n < (tonumber(o:GetAttribute("Zahl")) or 0)
		if os.clock() - seit >= (if fehlt then 4 else 0.5) then break end
		task.wait(0.1)
		local m = #o:GetChildren()
		if m ~= n then n, seit = m, os.clock() end
	end
end

local function bauen(k: Instance, welt: string, W: number, H: number)
	local meiner = lauf
	local function gilt(): boolean return lauf == meiner and k.Parent ~= nil end
	local zeit = Leistung.bauzeit(gilt)
	local weiter = zeit.weiter
	local f = Instance.new("Folder")
	f.Name = "Ferne"
	f.Parent = workspace
	ordner = f
	saat = 7
	local menge = if stufe >= 3 then 1 else 0.5
	local L = Gelaende.land(welt, W, H)
	if L and k:GetAttribute("Feld") then Feldland.machen(L) end -- Raketenfeld: echte Felsen statt der Plätze für die Pyramiden
	local bild = Kartenbild.fuer(k:GetAttribute("Bild") :: string?)
	local tal = bild and bild.tal
	if L and tal then
		Gelaende.tal(L, W, H, tal)
		L.schattenlos = true -- ein Berg vor der tiefen Sonne legte sonst das halbe Feld in Schatten
	end
	local zier: Instance? = nil
	zeit.warten(function() zier = k:WaitForChild("Zierde", 10) end)
	if lauf ~= meiner then return end
	if L and zier then
		local kennung = `{welt}/{W}/{H}` .. (if tal then "/" .. table.concat(tal, "/") else "") -- gleiche Welt und Größe, aber mit Tal: anderes Gelände
		if steht ~= kennung then
			leeren()
			steht = "im Bau" -- ein abgebrochener Bau darf nie als fertig gelten
			workspace.Terrain.CastShadow = not L.schattenlos
			if not Gelaende.bauen(L, W, H, weiter) then
				if lauf == meiner then leeren() end
				return
			end
			-- Raketenfeld: Unter dem Boden liegen Gräben und ein Tunnel, dort darf kein Gelände stehen
			if k:GetAttribute("Feld") then workspace.Terrain:FillBlock(CFrame.new(0, -9, 0), Vector3.new(W + 4, 18, H + 4), Enum.Material.Air) end
			steht = kennung
		end
		local land = bild and bild.land
		for m, farbe in L.farben do workspace.Terrain:SetMaterialColor(m, if land and land[m] then land[m] else farbe) end -- jedes Mal: Zwei Karten einer Welt teilen sich das Gelände, nicht die Farben
		verstecken(zier, L)
		local b = BEIWERK[welt]
		if b then b(L, W, H, menge, weiter) end
		if lauf ~= meiner then return end
	elseif zier then
		leeren()
	end
	local h = HIMMEL[welt]
	if h then h(W, H) end
	local s = STADT[welt]
	if s then
		stadt(s, W, H, menge, weiter)
		if lauf ~= meiner then return end
	end
	if zier and (LICHTER[welt] or welt == "roof") then
		zeit.warten(function() abwarten(zier :: Instance, gilt) end)
		local tuerme: { BasePart } = {}
		for _, t in zier:GetChildren() do
			if t.Name == "Hochhaus" and t:IsA("BasePart") then table.insert(tuerme, t) end
		end
		if bild and bild.turm then
			F.fassaden(tuerme, Vector3.zero, bild.turm, if menge >= 1 then 728 else 228, weiter)
		else
			F.fenster(tuerme, Vector3.zero, welt, math.floor(460 * menge), weiter)
		end
		if lauf ~= meiner then return end
	end
	if bild and bild.kran and stufe >= 3 then
		zeit.warten(function() abwarten(k, gilt) end)
		F.kran(k, weiter)
		if lauf ~= meiner then return end
	end
	if bild and bild.ferne and ordner then Kartenbild.anstreichen(ordner, bild) end
	F.sekunden = zeit.sekunden()
	F.fertig = true
end

-- Die Hochhäuser rund um die Lobby bekommen einmal ihre Fenster (und noch einmal, wenn sich die Grafikstufe ändert)
local lobby: Instance? = nil
local lobbyStufe = 0
local lobbyZahl = 0 -- so viele Hochhäuser waren beim letzten Nachsehen da
local lobbyOrdner: Folder? = nil
F.lobbyTeile = 0
local function lobbyPruefen()
	local l, s = workspace:FindFirstChild("Lobby"), Leistung.stufe
	if l == lobby and s == lobbyStufe then return end
	if lobbyOrdner then lobbyOrdner:Destroy() end
	lobbyOrdner = nil
	F.lobbyTeile = 0
	-- Die Stadt kommt in Häppchen (Lobby.bauen: 60 Teile je Bild): erst anfangen, wenn seit dem letzten Nachsehen kein Hochhaus mehr dazukam
	if l and s >= 2 then
		local vorher = lobbyZahl
		lobbyZahl = 0
		for _, t in l:GetChildren() do
			if t.Name == "Hochhaus" then lobbyZahl += 1 end
		end
		if lobbyZahl == 0 or lobbyZahl ~= vorher then
			lobby = nil -- gleich noch einmal nachsehen
			return
		end
	end
	lobby, lobbyStufe, lobbyZahl = l, s, 0
	if not l or s < 2 then return end
	local f = Instance.new("Folder")
	f.Name = "LobbyFerne"
	f.Parent = workspace
	lobbyOrdner = f
	task.spawn(function()
		local tuerme: { BasePart } = {}
		local mitte = Vector3.zero
		for _, t in l:GetChildren() do
			if t.Name == "Hochhaus" and t:IsA("BasePart") then
				table.insert(tuerme, t)
				mitte += t.Position
			end
		end
		if #tuerme == 0 then
			lobby = nil -- kommt gleich noch
			return
		end
		mitte = Vector3.new(mitte.X / #tuerme, 20, mitte.Z / #tuerme)
		local meine = 91
		for i = 1, #tuerme, 3 do
			-- Bausteine und Zufall gehören eigentlich der Karte: nur für diesen Augenblick ausleihen
			local o, zahl, alt = ordner, F.teile, saat
			ordner, saat = f, meine
			F.fenster({ tuerme[i], tuerme[i + 1], tuerme[i + 2] }, mitte, "lobby", if s >= 3 then 30 else 14, function() return true end)
			F.lobbyTeile += F.teile - zahl
			meine = saat
			ordner, F.teile, saat = o, zahl, alt
			task.wait()
			if lobbyOrdner ~= f then return end
		end
	end)
end

-- Nachsehen, ob sich Karte oder Grafikstufe geändert haben
function F.pruefen()
	lobbyPruefen()
	local k = workspace:FindFirstChild("Karte")
	local s = Leistung.stufe
	if k == karte and s == stufe then return end
	local welt = k and k:GetAttribute("Welt")
	local W, H = k and tonumber(k:GetAttribute("Breite")), k and tonumber(k:GetAttribute("Tiefe"))
	if k and not (type(welt) == "string" and W and H) then return end -- die Angaben kommen gleich
	karte, stufe = k, s
	abbauen()
	if k and k:GetAttribute("Ebenen") and not k:GetAttribute("Feld") then -- mit Keller: Das Gelände füllte ihn auf. Rundherum steht eigene Kulisse (server/ZmBau.luau)
		leeren()
		return
	end
	if not k or s <= 1 then leeren() end -- „Hoch“ und „Mittel“ haben dasselbe Gelände: Beim Umschalten bleibt es stehen
	if k and s >= 2 and type(welt) == "string" and W and H then task.spawn(bauen, k, welt, W, H) end
end

function F.start()
	local zeit = 0
	RunService.Heartbeat:Connect(function(dt: number)
		zeit += dt
		if zeit < 0.25 then return end
		zeit = 0
		F.pruefen()
	end)
end

return F
