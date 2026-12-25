--!strict
-- Ausstattung der Lobby-Halle (R-2.0): alles, was die Halle bewohnt aussehen lässt. Lobby.luau baut Boden, Wand, Portale und Geräte;
-- hier kommen dazu: der Boden aus Platten und runden Lichtringen, hinter jedem Gerät eine eingerichtete Koje (Waffenwand, Laufsteg,
-- Kistenlager, Aufgabenbrett, Pokaltreppe, Trophäen), Werkstatt, Ölbar und Spielautomaten an den übrigen Wänden,
-- Lichterketten unter dem Dach, das große Hologramm über der Mitte, die Scheiben der Portale und kreisende Drohnen.
-- Die Teile selbst sind Zierde (kein Stoß, keine Kugel); was man erreicht und mehr als 0,6 Studs vorsteht, macht Lobby.luau mit Huelle.luau fest.
-- Was sich bewegt, liegt im Ordner „Leben“ und wird nur auf dem eigenen Rechner bewegt (client/Leben.luau) – das bleibt durchlässig.
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)
local D = require(RS.Shared.Daten)
local Truhen = require(RS.Shared.Truhen)
local Truhenbau = require(RS.Shared.Truhenbau)

local H = {}

local PI = math.pi
local M = Enum.Material
local c = Color3.fromRGB
local WALZE, KUGEL = Enum.PartType.Cylinder, Enum.PartType.Ball
local SCHWARZ, WEISS = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local CYAN, ROT, GRUEN, MAGENTA = c(61, 252, 255), c(255, 48, 54), c(110, 255, 140), c(255, 90, 220) -- Rot ist die Farbe des Spiels (Glas.AKZENT); bis R-3.2 war es ein Orange, das als Neon gelb aussah
local STAHL, STAHL2, HELL, DUNKEL = c(44, 50, 66), c(30, 35, 48), c(120, 130, 150), c(18, 21, 30)
local HOLZ, HOLZ2, GOLD, SILBER, BRONZE = c(150, 104, 62), c(108, 74, 46), c(255, 200, 74), c(196, 206, 222), c(196, 122, 66)
local WARM = c(255, 226, 170)

local ziel: Instance = nil :: any
local mitte = Vector3.zero

local function neu(name: string, form: Enum.PartType?, size: Vector3, cf: CFrame, f: Color3, m: Enum.Material, eltern: Instance?): Part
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
	p.Color = f
	p.Material = m
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = eltern or ziel
	return p
end
-- Grundlage an einer Stelle der Halle: am Boden, +Z zeigt zur Mitte, +X nach rechts (vom Betrachter in der Mitte aus). 0° = Norden (−Z), im Uhrzeigersinn
local function platz(grad: number, r: number): CFrame
	local w = math.rad(grad)
	local ort = mitte + Vector3.new(math.sin(w) * r, 0, -math.cos(w) * r)
	return CFrame.lookAt(ort, ort + (ort - mitte))
end
local function kasten(b: CFrame, sx: number, sy: number, sz: number, x: number, y: number, z: number, f: Color3, m: Enum.Material, rx: number?, ry: number?, rz: number?): Part
	local cf = b * CFrame.new(x, y, z)
	if rx or ry or rz then cf = cf * CFrame.Angles(0, ry or 0, 0) * CFrame.Angles(rx or 0, 0, rz or 0) end
	return neu("Detail", nil, Vector3.new(sx, sy, sz), cf, f, m)
end
local function walze(b: CFrame, h: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material): Part
	return neu("Detail", WALZE, Vector3.new(h, d, d), b * CFrame.new(x, y, z) * CFrame.Angles(0, 0, PI / 2), f, m)
end
-- Dreieck in der Ebene XY von b (t dick, Mitte bei z): Winkel bei (x, y), l lang in Richtung w spitz zu, q breit nach links davon (q < 0: nach rechts)
local function eck(b: CFrame, t: number, x: number, y: number, z: number, w: number, l: number, q: number, f: Color3, m: Enum.Material): Part
	local a, s = Vector3.new(math.cos(w), math.sin(w), 0), if q < 0 then -1 else 1
	local e = Vector3.new(-a.Y * s, a.X * s, 0)
	return neu("Detail", Enum.PartType.Wedge, Vector3.new(t, math.abs(q), l), b * CFrame.fromMatrix(Vector3.new(x, y, z) + a * (l / 2) + e * (math.abs(q) / 2), a:Cross(e), e, -a), f, m)
end
-- liegende Walze: Achse nach vorn (+Z) oder zur Seite
local function rad(b: CFrame, l: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material): Part
	return neu("Detail", WALZE, Vector3.new(l, d, d), b * CFrame.new(x, y, z) * CFrame.Angles(0, PI / 2, 0), f, m)
end
local function rohr(b: CFrame, l: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material): Part
	return neu("Detail", WALZE, Vector3.new(l, d, d), b * CFrame.new(x, y, z), f, m)
end
local function kugel(b: CFrame, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material): Part
	return neu("Detail", KUGEL, Vector3.new(d, d, d), b * CFrame.new(x, y, z), f, m)
end
local function stab(a: Vector3, b: Vector3, d: number, f: Color3, m: Enum.Material): Part
	return neu("Detail", nil, Vector3.new(d, d, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), f, m)
end
local function dunkler(f: Color3, t: number): Color3
	return f:Lerp(SCHWARZ, t)
end
local function heller(f: Color3, t: number): Color3
	return f:Lerp(WEISS, t)
end
local function licht(p: Part, f: Color3, weit: number, hell: number)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = f, weit, hell, false
	l.Parent = p
end
local function text(p: Part, t: string, f: Color3, y: number, h: number)
	local sg = p:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui?
	if not sg then
		local s = Instance.new("SurfaceGui")
		s.AutoLocalize = false
		s.Face = Enum.NormalId.Back -- zeigt zur Mitte (+Z)
		s.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		s.PixelsPerStud = 40
		s.LightInfluence = 0
		s.Brightness = 1.5
		s.Parent = p
		sg = s
	end
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = UDim2.fromScale(0.03, y), UDim2.fromScale(0.94, h)
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.TextColor3 = f
	l.Text = t
	l.Parent = sg
end
-- Fertiges Modell (Waffe, Roboter) fest hinstellen
local function festmachen(m: Model)
	for _, t in m:GetDescendants() do
		if t:IsA("BasePart") then t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow = true, false, false, false, false end
	end
	m.Name = "Statue" -- unter diesem Namen lässt Leistung.luau auf „Niedrig“ alles Wichtige stehen
	m.Parent = ziel
end
local function waffe(nr: number, akz: Color3, lang: number, ort: CFrame)
	pcall(function()
		local w = Bau.waffe(nr, akz, true)
		local g = w:GetExtentsSize()
		w:ScaleTo(math.clamp(lang / math.max(g.X, g.Y, g.Z), 0.7, 2.4))
		w:PivotTo(ort)
		-- Mitte des Modells auf den Haken rücken (der Griff sitzt nicht in der Mitte)
		local kiste = w:GetBoundingBox()
		w:PivotTo(CFrame.new(ort.Position - kiste.Position) * w:GetPivot())
		festmachen(w)
	end)
end

-- ---------------------------------------------------------------------------------------------------------
-- Boden: Platten in fünf Kränzen, dazwischen runde Lichtringe aus kurzen Stücken (eine große Walze sähe eckig aus)
-- ---------------------------------------------------------------------------------------------------------
function H.boden(o: Instance, m: Vector3)
	ziel, mitte = o, m
	local RINGE = { { 22, 40, ROT }, { 36, 56, CYAN }, { 50, 72, ROT }, { 64, 88, CYAN } }
	for _, r in RINGE do
		local n = r[2] :: number
		local lang = 2 * PI * (r[1] :: number) / n
		for i = 1, n do
			local b = platz(i * 360 / n, r[1] :: number)
			neu("BodenRing", nil, Vector3.new(lang * 1.02, 0.1, 0.34), b * CFrame.new(0, 0.1, 0), r[3] :: Color3, M.Neon)
			if i % 2 == 0 then neu("Fuge", nil, Vector3.new(lang * 2.02, 0.08, 1.1), platz((i - 0.5) * 360 / n, r[1] :: number) * CFrame.new(0, 0.05, 0), DUNKEL, M.Metal) end
		end
	end
	-- Platten: Kranz von … bis, Anzahl, Stoffe im Wechsel
	local KRAENZE = { { 14, 21.2, 18 }, { 22.8, 35.2, 24 }, { 36.8, 49.2, 32 }, { 50.8, 63.2, 40 }, { 64.8, 76.5, 48 } }
	for k, r in KRAENZE do
		local von, bis, n = r[1], r[2], r[3]
		for i = 1, n do
			local rm = (von + bis) / 2
			local breit = 2 * PI * rm / n - 0.1 -- innen überdecken sich die Platten etwas (jede zweite liegt höher), außen bleibt eine schmale Fuge
			local f = if (i + k) % 2 == 0 then c(52, 60, 78) else c(43, 50, 66)
			if (i * 7 + k * 3) % 11 == 0 then f = c(62, 70, 90) end
			neu("Platte", nil, Vector3.new(breit, 0.1, bis - von), platz(i * 360 / n, rm) * CFrame.new(0, 0.02 + (i % 2) * 0.03, 0), f, if (i + k) % 5 == 0 then M.DiamondPlate else M.Metal)
		end
	end
	-- Lichtbahnen zu den drei Portalen: zwei Schienen, dazwischen Schwellen. Auf jedem Rechner läuft ein Lichtschein über die Schwellen zum Portal (Leben.luau)
	for nr, g in { -48, 0, 48 } do
		local f = ({ GRUEN, CYAN, ROT })[nr]
		for _, s in { -1, 1 } do neu("Lichtschiene", nil, Vector3.new(0.16, 0.08, 13.2), platz(g, 29.8) * CFrame.new(s * 1.75, 0.14, 0), f:Lerp(SCHWARZ, 0.3), M.Neon) end
		for i = 0, 5 do
			local q = neu("Lichtschwelle", nil, Vector3.new(2.7, 0.08, 0.34), platz(g, 24 + i * 2.32) * CFrame.new(0, 0.14, 0), f:Lerp(SCHWARZ, 0.55), M.Neon)
			q:SetAttribute("Nr", i)
			q:SetAttribute("Farbe", f)
		end
	end
end

-- ---------------------------------------------------------------------------------------------------------
-- Kojen: 24 Studs breite Nischen an der Wand. b: Mitte der Rückwand am Boden, +Z zeigt zur Halle
-- ---------------------------------------------------------------------------------------------------------
local KOJEN = { 112, 138, 164, 196, 222, 248 } -- Richtung jeder Koje in Grad
local NACH: { { number } } = {}
for i, g in KOJEN do NACH[i] = { math.sin(math.rad(g)), -math.cos(math.rad(g)) } end
-- Liegt dieser Ort (von der Mitte der Halle aus gemessen) hinter der Scheibe einer Koje? Dort kommt niemand hin.
function H.hinterGlas(x: number, z: number): boolean
	for _, n in NACH do
		if x * n[1] + z * n[2] > 66.8 and math.abs(z * n[1] - x * n[2]) < 12 then return true end
	end
	return false
end
local function koje(nr: number, f: Color3, wand: Color3, stoff: Enum.Material, fertig: (b: CFrame) -> ())
	local b = platz(KOJEN[nr], 74.4)
	kasten(b, 23, 16.4, 0.6, 0, 8.2, -0.4, wand, stoff)
	kasten(b, 24.4, 0.5, 8.4, 0, 0.25, 3.8, STAHL2, M.DiamondPlate)
	kasten(b, 24.6, 0.16, 0.16, 0, 0.5, 8, f, M.Neon)
	for _, s in { -1, 1 } do
		kasten(b, 1.3, 17, 4.4, s * 11.9, 8.5, 1.6, STAHL, M.Metal)
		kasten(b, 0.2, 13, 0.2, s * 11.2, 8.4, 3.7, f, M.Neon)
		kasten(b, 1.7, 1, 4.8, s * 11.9, 0.8, 1.6, STAHL2, M.DiamondPlate)
		kasten(b, 1.7, 0.8, 4.8, s * 11.9, 16.6, 1.6, STAHL2, M.Metal)
	end
	kasten(b, 25.4, 1.5, 5, 0, 17.7, 1.6, STAHL2, M.Metal)
	kasten(b, 21.6, 0.2, 0.3, 0, 16.8, 3.6, heller(f, 0.35), M.Neon)
	-- zwei Strahler unter dem Sturz; nur einer leuchtet wirklich
	for _, s in { -1, 1 } do walze(b, 0.4, 1.2, s * 6, 16.8, 2.2, WARM, M.Neon) end
	local l = neu("Kojenlicht", nil, Vector3.new(0.4, 0.4, 0.4), b * CFrame.new(0, 13.5, 5), WARM, M.SmoothPlastic)
	l.Transparency = 1
	licht(l, heller(f, 0.4), 24, 0.6)
	-- Schaufenster: Man sieht hinein, läuft aber nicht hinein
	-- So hoch wie die Hallenwand: Über Geräte, Statuen und Kübel (fest seit Huelle.luau) kam man über 12 Studs hinein und nie wieder heraus
	local sperre = neu("Sperre", nil, Vector3.new(24.6, 34, 0.6), b * CFrame.new(0, 17, 7.6), STAHL, M.SmoothPlastic)
	sperre.Transparency = 1
	sperre.CanCollide = true
	-- auch seitlich zu: Zwischen zwei Kojen kam man sonst durch den Pfeiler hinein
	for _, s in { -1, 1 } do
		local seite = neu("Sperre", nil, Vector3.new(0.6, 34, 8), b * CFrame.new(s * 12, 17, 3.6), STAHL, M.SmoothPlastic)
		seite.Transparency = 1
		seite.CanCollide = true
	end
	fertig(b)
end

local function arsenal(b: CFrame)
	for i = 1, #D.WAFFEN do
		local sp, ze = (i - 1) % 4, (i - 1) // 4
		local x, y = -7.8 + sp * 5.2, 14.2 - ze * 3.2
		kasten(b, 4.7, 2.7, 0.16, x, y, 0, STAHL, M.Metal)
		kasten(b, 4.3, 0.12, 0.2, x, y - 1.25, 0.12, if ze % 2 == 0 then ROT else heller(ROT, 0.3), M.Neon)
		for _, s in { -0.9, 0.9 } do kasten(b, 0.14, 0.14, 0.6, x + s, y - 0.2, 0.35, HELL, M.Metal) end
		waffe(i, ROT, 4, b * CFrame.new(x, y + 0.1, 0.7) * CFrame.Angles(0, PI / 2, 0))
	end
	-- Werkbank mit Schraubstock, Patronen und Munitionskisten
	kasten(b, 19, 0.4, 3, 0, 3.4, 2.4, HOLZ, M.WoodPlanks)
	for _, x in { -9, 9 } do kasten(b, 0.6, 3.2, 2.6, x, 1.8, 2.4, STAHL2, M.Metal) end
	for i = 0, 2 do
		kasten(b, 4.4, 1.1, 2.6, -5 + i * 5, 2.5, 2.4, STAHL, M.Metal)
		kasten(b, 1.4, 0.16, 0.2, -5 + i * 5, 2.6, 3.8, HELL, M.Metal)
	end
	kasten(b, 1.4, 0.8, 0.9, -7.6, 4, 2.6, c(58, 96, 150), M.Metal)
	kasten(b, 0.3, 1.3, 0.9, -7.9, 4.6, 2.6, HELL, M.Metal)
	kasten(b, 0.3, 1.3, 0.9, -7, 4.6, 2.6, HELL, M.Metal)
	for i = 0, 7 do
		walze(b, 0.8, 0.26, -4.4 + i * 0.42, 4, 2.4 + (i % 2) * 0.35, GOLD, M.Metal)
		kugel(b, 0.25, -4.4 + i * 0.42, 4.4, 2.4 + (i % 2) * 0.35, BRONZE, M.Metal)
	end
	for i = 0, 1 do
		kasten(b, 2.4, 1.3, 1.5, 2.6 + i * 3.3, 4.25, 2.4, c(82, 98, 58), M.Metal, nil, i * 0.2)
		kasten(b, 2.5, 0.2, 1.6, 2.6 + i * 3.3, 4.95, 2.4, c(66, 80, 46), M.Metal, nil, i * 0.2)
		kasten(b, 1.4, 0.4, 0.06, 2.6 + i * 3.3, 4.3, 3.2, GOLD, M.SmoothPlastic, nil, i * 0.2)
	end
	-- Schießblech am Boden angelehnt: eine grinsende Fratze zum Draufhalten
	rad(b, 0.14, 3.1, 10.2, 2.1, 5.25, c(150, 34, 32), M.Metal)
	for _, s in { -1, 1 } do eck(b, 0.1, 10.2 + s * 1.12, 2.2, 5.36, if s > 0 then PI + 0.36 else -0.36, 1, -s * 0.5, c(14, 14, 20), M.SmoothPlastic) end
	eck(b, 0.1, 9.3, 1.3, 5.36, 0.1, 1.9, 0.3, c(14, 14, 20), M.SmoothPlastic)
end

-- Laufsteg: drei Podeste; darauf zeigt der eigene Rechner lebende Roboter in seltenen Skins (client/Besucher.luau)
local function skins(b: CFrame)
	local spiegel = kasten(b, 19, 12.4, 0.2, 0, 8.6, 0, c(44, 34, 74), M.SmoothPlastic)
	spiegel.Reflectance = 0.06
	for i = 0, 1 do kasten(b, 19.4, 0.24, 0.3, 0, 2.3 + i * 12.6, 0.1, MAGENTA, M.Neon) end
	for i = 0, 1 do kasten(b, 0.24, 12.6, 0.3, -9.7 + i * 19.4, 8.6, 0.1, MAGENTA, M.Neon) end
	for i, x in { -6.6, 0, 6.6 } do
		local h = if i == 2 then 3 else 2 -- so hoch, dass man sie über das Pult hinweg sieht
		walze(b, h, 5.4, x, 0.5 + h / 2, 3.6, STAHL2, M.Metal)
		walze(b, 0.14, 5.6, x, 0.5 + h, 3.6, if i == 2 then GOLD else MAGENTA, M.Neon)
		local s = neu("SchauSockel", WALZE, Vector3.new(0.16, 5, 5), b * CFrame.new(x, 0.58 + h, 3.6) * CFrame.Angles(0, 0, PI / 2), STAHL, M.DiamondPlate)
		s:SetAttribute("Nr", i)
	end
	for i = 0, 6 do kugel(b, 0.6, -8.4 + i * 2.8, 15.5, 0.5, WARM, M.Neon) end
end

local MEGA = c(255, 194, 58)
-- Kiste mit eigener Truhe (Truhen.luau): dieselbe wie im Öffnungsfilm, nur einfacher
local function truhe(b: CFrame, g: number, art: string): boolean
	local stufe = Truhen.name(art)
	if not stufe then return false end
	local t = Truhenbau.bauen(stufe, { fein = 0, vorn = true, mass = g * 0.84 })
	t.stell(b)
	for _, s in t.stuecke do
		s.teil.CastShadow = false
		if g < 0.9 then s.teil.Name = "TruheKlein" end -- Leistung.luau: auf „Niedrig“ ganz weg; die größere („Truhe“) behält dort Holz, Rahmen, Ranken und Kristalle
		s.teil.Parent = ziel
	end
	t.modell:Destroy()
	return true
end
local function kiste(b: CFrame, g: number, f: Color3, offen: boolean)
	if f == MEGA and truhe(b, g, "m") then return end
	local dunkel = dunkler(f, 0.35)
	kasten(b, 4 * g, 2.4 * g, 3 * g, 0, 1.2 * g, 0, dunkel, M.Metal)
	kasten(b, 1.6 * g, 1.4 * g, 0.1 * g, 0, 1.1 * g, 1.52 * g, f, M.Metal)
	kasten(b, 4.06 * g, 0.16 * g, 3.06 * g, 0, 2.05 * g, 0, f, M.Neon)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do kasten(b, 0.36 * g, 2.5 * g, 0.36 * g, x * 1.9 * g, 1.22 * g, z * 1.4 * g, HELL, M.Metal) end
		kasten(b, 0.36 * g, 2.44 * g, 3.1 * g, x * 1.05 * g, 1.2 * g, 0, GOLD, M.Metal)
	end
	local d = b * CFrame.new(0, 2.45 * g, -1.5 * g) * CFrame.Angles(if offen then -1.75 else 0, 0, 0) * CFrame.new(0, 0, 1.5 * g)
	kasten(d, 4.2 * g, 0.8 * g, 3.2 * g, 0, 0.4 * g, 0, f, M.Metal)
	kasten(d, 3.6 * g, 0.3 * g, 2.6 * g, 0, 0.92 * g, 0, heller(f, 0.2), M.Metal)
	for _, x in { -1, 1 } do kasten(d, 0.36 * g, 1 * g, 3.28 * g, x * 1.05 * g, 0.44 * g, 0, GOLD, M.Metal) end
	kasten(d, 0.7 * g, 0.8 * g, 0.3 * g, 0, 0.1 * g, 1.66 * g, GOLD, M.Neon)
	if offen then
		kasten(b, 3.5 * g, 0.2 * g, 2.5 * g, 0, 2.36 * g, 0, heller(GOLD, 0.4), M.Neon)
		for i = 0, 9 do walze(b, 0.16 * g, 0.62 * g, math.sin(i * 2.4) * 1.3 * g, (2.5 + (i % 3) * 0.14) * g, math.cos(i * 2.4) * 0.8 * g, GOLD, M.Metal) end
		-- Lichtsäule und Funken
		local s = walze(b, 7 * g, 2.6 * g, 0, 6 * g, 0, heller(GOLD, 0.3), M.Neon)
		s.Name = "Lichthof"
		s.Transparency = 0.86
		local e = Instance.new("ParticleEmitter")
		e.Name = "Treiben"
		e.Color = ColorSequence.new(heller(GOLD, 0.3))
		e.LightEmission = 0.9
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
		e.Rate, e.Lifetime, e.Speed = 9, NumberRange.new(1.4, 2.4), NumberRange.new(2, 5)
		e.SpreadAngle = Vector2.new(14, 14)
		e.EmissionDirection = Enum.NormalId.Right -- die Walze liegt: ihr „rechts“ zeigt nach oben
		e.Parent = s
	end
end
local BLECH, GROSS, TITAN = c(74, 168, 255), c(199, 125, 255), c(255, 96, 84) -- MEGA steht oben bei truhe()
local function kistenlager(b: CFrame)
	-- Regal mit zwei Böden, davor die offene Titan-Kiste
	for _, y in { 6.2, 11 } do
		kasten(b, 21, 0.4, 3.4, 0, y, 1.8, STAHL, M.Metal)
		kasten(b, 21, 0.12, 0.12, 0, y, 3.6, GRUEN, M.Neon)
	end
	for _, x in { -10.4, -3.6, 3.6, 10.4 } do kasten(b, 0.4, 15, 0.4, x, 7.8, 3.2, STAHL2, M.Metal) end
	local reihe = { BLECH, GROSS, BLECH, MEGA, BLECH, GROSS }
	for i, x in { -7, 0, 7 } do
		kiste(b * CFrame.new(x, 11.2, 1.8) * CFrame.Angles(0, (i - 2) * 0.12, 0), 0.92, reihe[i], false)
		if i ~= 2 then kiste(b * CFrame.new(x, 6.4, 1.8) * CFrame.Angles(0, (2 - i) * 0.15, 0), 0.98, reihe[i + 3], false) end
	end
	kiste(b * CFrame.new(-7.4, 0.5, 2.8) * CFrame.Angles(0, 0.2, 0), 1.15, GROSS, false)
	kiste(b * CFrame.new(7.4, 0.5, 2.8) * CFrame.Angles(0, -0.2, 0), 1.15, BLECH, false)
	kiste(b * CFrame.new(0, 0.5, 3.4), 1.55, TITAN, true)
end

-- Aufgabenbrett: Kork, Zettel, Fäden, erledigte zerkratzt; davor ein Schreibtisch
local function brett(b: CFrame)
	kasten(b, 19, 9.6, 0.3, 0, 10.6, 0.1, c(176, 126, 78), M.Leather)
	for _, s in { -1, 1 } do
		kasten(b, 20, 0.6, 0.6, 0, 10.6 + s * 4.9, 0.2, HOLZ2, M.Wood)
		kasten(b, 0.6, 10.4, 0.6, s * 9.7, 10.6, 0.2, HOLZ2, M.Wood)
	end
	local nadeln: { Vector3 } = {}
	local ZETTEL = { c(196, 188, 164), c(204, 172, 78), c(116, 166, 196), c(128, 182, 122), c(200, 132, 152) } -- gedeckt: helles Papier überstrahlt unter den Lampen
	for i = 0, 11 do
		local x, y = -7.6 + (i % 6) * 3.05, 12.9 - (i // 6) * 4.3 + math.sin(i * 2.1) * 0.4
		local dreh = math.sin(i * 3.7) * 0.12
		local f = ZETTEL[1 + (i * 3) % 5]
		local z = b * CFrame.new(x, y, 0.34) * CFrame.Angles(0, 0, dreh)
		kasten(z, 2.3, 2.9, 0.06, 0, 0, 0, f, M.SmoothPlastic)
		for k = 0, 2 do kasten(z, 1.5 - k * 0.3, 0.14, 0.04, -0.1 - k * 0.12, 0.7 - k * 0.5, 0.05, dunkler(f, 0.5), M.SmoothPlastic) end
		if i % 3 == 0 then -- erledigt: mit zwei Krallenhieben durchgestrichen
			eck(z, 0.08, 0.98, 1.05, 0.07, -PI / 2 - 0.5, 2.5, 0.3, c(206, 24, 34), M.Neon)
			eck(z, 0.08, 0.42, 1.0, 0.07, -PI / 2 - 0.5, 2, 0.26, c(206, 24, 34), M.Neon)
		end
		kugel(z, 0.34, 0, 1.3, 0.14, if i % 2 == 0 then c(226, 58, 52) else c(52, 116, 226), M.SmoothPlastic)
		table.insert(nadeln, (z * CFrame.new(0, 1.3, 0.2)).Position)
	end
	for _, p in { { 1, 8 }, { 8, 3 }, { 3, 10 }, { 10, 5 }, { 5, 12 } } do stab(nadeln[p[1]], nadeln[p[2]], 0.07, c(226, 58, 52), M.Leather) end
	-- Schreibtisch mit Lampe, Akten, Becher
	kasten(b, 12, 0.4, 3.4, 0, 3.6, 3.4, HOLZ, M.WoodPlanks)
	for _, x in { -4.6, 4.6 } do kasten(b, 2.4, 3, 3, x, 2, 3.4, STAHL, M.Metal) end
	for i = 0, 2 do kasten(b, 1.2, 0.14, 0.12, -4.6, 1.2 + i * 0.9, 5, HELL, M.Metal) end
	for i = 0, 3 do kasten(b, 1.9, 0.16, 2.3, 3.6 + i * 0.04, 3.9 + i * 0.17, 3.4, ZETTEL[1 + i], M.SmoothPlastic, nil, i * 0.13) end
	kasten(b, 2.2, 0.05, 2.8, -0.6, 3.84, 3.5, c(196, 192, 180), M.SmoothPlastic, nil, 0.2)
	kasten(b, 0.12, 0.12, 1.6, 0.3, 3.92, 3.6, c(255, 196, 60), M.SmoothPlastic, nil, 0.7)
	walze(b, 0.2, 1.2, -4.8, 3.9, 3, STAHL2, M.Metal)
	kasten(b, 0.16, 2.4, 0.16, -4.8, 5, 3, HELL, M.Metal, nil, nil, 0.3)
	kasten(b, 0.16, 1.8, 0.16, -4.6, 6.7, 3, HELL, M.Metal, nil, nil, -0.9)
	walze(b, 0.7, 1.4, -3.8, 7, 3, CYAN, M.Metal)
	walze(b, 0.1, 1.2, -3.8, 6.62, 3, WARM, M.Neon)
	walze(b, 0.8, 0.7, 1.7, 4.2, 2.7, c(220, 70, 60), M.SmoothPlastic)
end

local function pokal(b: CFrame, g: number, f: Color3)
	walze(b, 0.4 * g, 1.7 * g, 0, 0.2 * g, 0, dunkler(f, 0.65), M.Metal)
	walze(b, 0.3 * g, 1.2 * g, 0, 0.55 * g, 0, f, M.Metal)
	walze(b, 0.9 * g, 0.36 * g, 0, 1.1 * g, 0, f, M.Metal)
	kugel(b, 1.5 * g, 0, 2 * g, 0, f, M.Metal)
	walze(b, 1 * g, 1.7 * g, 0, 2.5 * g, 0, f, M.Metal)
	walze(b, 0.12 * g, 1.9 * g, 0, 3 * g, 0, heller(f, 0.35), M.Metal)
	for _, s in { -1, 1 } do
		kasten(b, 0.7 * g, 0.18 * g, 0.2 * g, s * 1.05 * g, 2.8 * g, 0, f, M.Metal)
		kasten(b, 0.18 * g, 0.9 * g, 0.2 * g, s * 1.35 * g, 2.4 * g, 0, f, M.Metal)
		kasten(b, 0.7 * g, 0.18 * g, 0.2 * g, s * 1.05 * g, 1.95 * g, 0, f, M.Metal)
	end
end

-- Pass-Treppe: Stufen von links nach rechts, auf jeder eine Belohnung, dahinter Lichtsäulen, die mit jeder Stufe höher werden (die letzte in Gold)
local function treppe(b: CFrame)
	for i = 0, 5 do
		local x, h = -8.9 + i * 3.55, 1 + i * 1.15
		kasten(b, 3.4, h, 4, x, 0.5 + h / 2, 2.6, if i == 5 then c(92, 74, 30) else STAHL, M.Metal)
		kasten(b, 3.5, 0.16, 4.1, x, 0.5 + h, 2.6, if i == 5 then GOLD else ROT:Lerp(SCHWARZ, 0.5 - i * 0.1), M.Neon)
		local tafel = kasten(b, 2.2, math.min(h - 0.1, 1.5), 0.1, x, 0.5 + h * 0.5, 4.64, DUNKEL, M.SmoothPlastic)
		text(tafel, tostring(i * 10 + (if i == 0 then 1 else 0)), if i == 5 then GOLD else ROT, 0.05, 0.9)
		local s = b * CFrame.new(x, 0.6 + h, 2.6)
		if i == 0 then
			for k = 0, 8 do walze(s, 0.2, 1.1, math.sin(k * 2.2) * 0.45, 0.12 + k * 0.17, math.cos(k * 2.2) * 0.35, GOLD, M.Metal) end
		elseif i == 1 then
			kiste(s, 0.58, BLECH, false)
		elseif i == 2 then -- Zylinderhut
			walze(s, 0.2, 2.5, 0, 0.5, 0, c(40, 34, 60), M.Leather)
			walze(s, 1.7, 1.6, 0, 1.4, 0, c(40, 34, 60), M.Leather)
			walze(s, 0.4, 1.7, 0, 0.85, 0, MAGENTA, M.Neon)
		elseif i == 3 then
			for k, f in { CYAN, MAGENTA, GRUEN } do
				kasten(s, 0.75, 1.7, 0.75, (k - 2) * 0.85, 1 + (k % 2) * 0.35, 0, f, M.Neon, 0.1, k * 0.8, (k - 2) * -0.25)
			end
		elseif i == 4 then
			kiste(s, 0.66, MEGA, false)
		else
			-- Krone
			walze(s, 0.7, 2.5, 0, 1.1, 0, GOLD, M.Metal)
			for k = 0, 5 do
				local w = k * PI / 3
				kasten(s, 0.5, 1.1, 0.2, math.sin(w) * 1.1, 1.9, math.cos(w) * 1.1, GOLD, M.Metal, nil, w)
				kugel(s, 0.36, math.sin(w) * 1.1, 2.6, math.cos(w) * 1.1, if k % 2 == 0 then c(255, 80, 90) else CYAN, M.Neon)
			end
		end
		local lang = 3.4 + i * 1.35
		kasten(b, 0.42, lang, 0.3, x, 1.5 + h + lang / 2, 0.2, if i == 5 then GOLD else ROT:Lerp(SCHWARZ, 0.4 - i * 0.08), M.Neon)
	end
end

-- Trophäen: Regal mit Pokalen, Medaillen und Bildern
local function trophaeen(b: CFrame)
	for i, y in { 5.4, 10.4 } do
		kasten(b, 20.6, 0.4, 2.6, 0, y, 1.3, HOLZ2, M.Wood)
		kasten(b, 20.6, 0.12, 0.12, 0, y - 0.1, 2.65, CYAN, M.Neon)
		for k = 0, 4 do
			local x = -8 + k * 4
			local f = ({ GOLD, SILBER, BRONZE })[1 + (k + i) % 3]
			if k ~= 2 then
				if (k + i) % 2 == 0 then pokal(b * CFrame.new(x, y + 0.2, 1.3), 0.95, f) else
					-- Medaille am Band auf einem Ständer
					kasten(b, 1.9, 2.8, 0.2, x, y + 1.6, 1, DUNKEL, M.Leather, -0.12)
					kasten(b, 0.3, 1.1, 0.12, x - 0.2, y + 2.3, 1.25, c(214, 58, 62), M.Leather, -0.12, nil, 0.3)
					kasten(b, 0.3, 1.1, 0.12, x + 0.2, y + 2.3, 1.25, c(52, 104, 214), M.Leather, -0.12, nil, -0.3)
					rad(b, 0.16, 1.2, x, y + 1.3, 1.35, f, M.Metal)
					rad(b, 0.2, 0.7, x, y + 1.3, 1.36, heller(f, 0.35), M.Metal)
				end
			end
		end
	end
	-- großer Pokal in der Mitte auf einem Sockel, darüber ein gesprühter Schädel (client/Wappen.luau)
	walze(b, 2.2, 4.4, 0, 1.6, 3.6, STAHL2, M.Metal)
	walze(b, 0.14, 4.6, 0, 2.7, 3.6, GOLD, M.Neon)
	pokal(b * CFrame.new(0, 2.8, 3.6), 1.9, GOLD)
	local bild = kasten(b, 5, 5, 0.1, 0, 13.4, 0, DUNKEL, M.SmoothPlastic)
	bild.Transparency = 1
	bild:SetAttribute("Wappen", "Blechschaedel feuer 0 hinten")
	-- gerahmte Bilder unten
	for i, x in { -7.6, 7.6 } do
		kasten(b, 5, 3.4, 0.2, x, 3, 0.1, HOLZ2, M.Wood)
		kasten(b, 4.4, 2.8, 0.1, x, 3, 0.22, if i == 1 then c(18, 34, 66) else c(66, 14, 20), M.SmoothPlastic)
		kasten(b, 4.4, 0.9, 0.12, x, 2.05, 0.24, if i == 1 then c(8, 14, 30) else c(24, 6, 10), M.SmoothPlastic)
		-- Nachtbild: Unter dem Mond glühen zwei Augen aus dem Dunkel
		kugel(b, 0.66, x + 1.5, 3.94, 0.2, if i == 1 then c(150, 214, 255) else c(255, 74, 50), M.Neon)
		for _, s in { -1, 1 } do eck(b, 0.14, x + s * 1.3, 2.74, 0.26, if s > 0 then PI + 0.3 else -0.3, 1.15, -s * 0.52, if i == 1 then CYAN else c(255, 60, 44), M.Neon) end
	end
end

-- ---------------------------------------------------------------------------------------------------------
-- Werkstatt (Osten), Ölbar (Westen) und Spielautomaten
-- ---------------------------------------------------------------------------------------------------------
local function werkstatt(b: CFrame)
	-- Hebebühne mit halb fertigem Roboter, zwei Greifarme, Werkzeugwand
	walze(b, 0.5, 8, 0, 0.25, 3, STAHL, M.DiamondPlate)
	walze(b, 0.12, 8.2, 0, 0.54, 3, ROT, M.Neon) -- oben bei 0,6: so hoch darf man noch darübergehen (Huelle.luau)
	pcall(function()
		local f = Bau.roboter({ name = "Statue", farbe = c(150, 156, 168), akzent = ROT, mass = 1.25, schlicht = true })
		local hum = f:FindFirstChildOfClass("Humanoid")
		if hum then hum:Destroy() end
		f:PivotTo(b * CFrame.new(0, 0.6 + 2.3 * 1.25, 3) * CFrame.Angles(0, PI, 0))
		for _, n in { "ArmL", "SchulterL", "SchieneL", "Kuppel" } do -- noch nicht fertig: ein Arm und die Haube fehlen
			local t = f:FindFirstChild(n)
			if t and t:IsA("BasePart") then t.Transparency = 1 end
		end
		festmachen(f)
	end)
	for _, s in { -1, 1 } do
		local fuss = b * CFrame.new(s * 7.4, 0, 2.4)
		walze(fuss, 1.4, 3, 0, 0.7, 0, c(232, 148, 36), M.Metal)
		walze(fuss, 1, 2, 0, 1.8, 0, STAHL2, M.Metal)
		local schulter = (fuss * CFrame.new(0, 2.8, 0)).Position
		local ellbogen = (fuss * CFrame.new(s * 0.9, 8.4, 0.4)).Position
		local hand = (fuss * CFrame.new(s * -4.2, 6.4 + s * 0.8, 0.8)).Position
		stab(schulter, ellbogen, 1, c(232, 148, 36), M.Metal)
		stab(ellbogen, hand, 0.75, c(232, 148, 36), M.Metal)
		for _, p in { schulter, ellbogen, hand } do neu("Detail", KUGEL, Vector3.new(1.5, 1.5, 1.5), CFrame.new(p), STAHL2, M.Metal) end
		kasten(CFrame.new(hand), 0.3, 1.1, 0.3, s * -0.4, -0.8, 0, HELL, M.Metal, nil, nil, 0.3)
		kasten(CFrame.new(hand), 0.3, 1.1, 0.3, s * 0.4, -0.8, 0, HELL, M.Metal, nil, nil, -0.3)
		if s > 0 then
			local e = Instance.new("ParticleEmitter") -- Schweißfunken
			e.Name = "Treiben"
			e.Color = ColorSequence.new(c(255, 236, 170), c(255, 130, 40))
			e.LightEmission = 1
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) })
			e.Rate, e.Lifetime, e.Speed = 22, NumberRange.new(0.3, 0.7), NumberRange.new(6, 12)
			e.Acceleration = Vector3.new(0, -34, 0)
			e.SpreadAngle = Vector2.new(50, 50)
			e.Parent = kasten(CFrame.new(hand), 0.3, 0.3, 0.3, -0.2, -1.5, 0, c(255, 240, 200), M.Neon)
		end
	end
	-- Lochwand mit Werkzeug (unter der Bestenliste)
	kasten(b, 19, 5.6, 0.3, 0, 7.4, -4.4, c(58, 66, 86), M.Metal)
	kasten(b, 19.2, 0.14, 0.2, 0, 10.2, -4.2, ROT, M.Neon)
	for i = 0, 8 do
		local x = -8.2 + i * 2.05
		local f = ({ c(196, 58, 46), HELL, c(46, 100, 180), c(206, 158, 50) })[1 + i % 4]
		kasten(b, 0.34, 1.7, 0.3, x, 6.5, -4.1, f, M.SmoothPlastic)
		kasten(b, 0.2, 1.8, 0.2, x, 8.1, -4.1, HELL, M.Metal)
		if i % 2 == 0 then kasten(b, 1.2, 0.5, 0.34, x, 9, -4.1, STAHL2, M.Metal) else rad(b, 0.24, 0.9, x, 9, -4.1, HELL, M.Metal) end
	end
	-- Werkzeugschrank und Reifenstapel
	for _, s in { -1, 1 } do
		kasten(b, 3.4, 3.6, 2, s * 11.6, 1.8, -2.6, c(176, 52, 44), M.Metal)
		for k = 0, 3 do kasten(b, 3, 0.1, 0.1, s * 11.6, 0.8 + k * 0.8, -1.58, HELL, M.Metal) end
	end
	-- Warnstreifen am Boden
	for i = 0, 9 do kasten(b, 1.1, 0.06, 0.7, -9.9 + i * 2.2, 0.16, 8, if i % 2 == 0 then GOLD else DUNKEL, M.SmoothPlastic, nil, 0.5) end
end

local function oelbar(b: CFrame)
	-- Theke mit Hockern, dahinter das Flaschenregal
	kasten(b, 18, 3.4, 1.8, 0, 1.9, 4.6, c(84, 52, 40), M.WoodPlanks)
	kasten(b, 18.8, 0.4, 2.8, 0, 3.8, 4.7, c(52, 58, 76), M.Marble)
	kasten(b, 18, 0.14, 0.14, 0, 0.5, 5.6, MAGENTA, M.Neon)
	kasten(b, 18, 0.14, 0.14, 0, 3.4, 5.6, MAGENTA, M.Neon)
	for i, x in { -7.4, -4.6, 4.6, 7.4 } do -- die Mitte bleibt frei für den Namen
		walze(b, 2.2, 0.3, x, 1.2, 7.4, HELL, M.Metal)
		walze(b, 0.4, 1.7, x, 2.5, 7.4, if i % 2 == 0 then c(214, 60, 70) else CYAN:Lerp(SCHWARZ, 0.35), M.Leather)
		walze(b, 0.16, 1.3, x, 0.12, 7.4, STAHL2, M.Metal)
	end
	kasten(b, 18.4, 10.6, 0.4, 0, 5.3, -2, c(46, 34, 40), M.WoodPlanks) -- Rückwand unter der Bestenliste
	for k, y in { 4.4, 6.6, 8.8 } do
		kasten(b, 17, 0.3, 1.6, 0, y, -1.2, HOLZ2, M.Wood)
		kasten(b, 17, 0.1, 0.1, 0, y - 0.1, -0.35, if k == 2 then CYAN else MAGENTA, M.Neon)
		for i = 0, 10 do
			local x = -7.6 + i * 1.52
			local f = ({ c(255, 190, 60), c(70, 220, 150), c(236, 84, 84), c(94, 160, 255), c(220, 130, 255) })[1 + (i * 2 + k) % 5]
			local h = 0.8 + ((i * 5 + k) % 4) * 0.16
			walze(b, h, 0.66, x, y + 0.15 + h / 2, -1.2, dunkler(f, 0.18), if (i + k) % 3 == 0 then M.Metal else M.Glass)
			walze(b, 0.36, 0.28, x, y + 0.33 + h, -1.2, DUNKEL, M.Metal)
		end
	end
	-- Zapfhahn, Gläser, Barkeeper
	walze(b, 1.7, 0.5, -4, 4.8, 4.4, GOLD, M.Metal)
	rohr(b, 1.5, 0.4, -4, 5.6, 4.4, GOLD, M.Metal)
	for _, s in { -0.6, 0.6 } do kasten(b, 0.2, 0.9, 0.2, -4 + s, 5.2, 4.9, c(214, 60, 70), M.SmoothPlastic) end
	for i = 0, 3 do
		walze(b, 0.9, 0.6, 1.4 + i * 1.9, 4.45, 5 - (i % 2) * 0.5, c(190, 216, 232), M.Glass).Transparency = 0.45
		walze(b, 0.55, 0.5, 1.4 + i * 1.9, 4.3, 5 - (i % 2) * 0.5, if i % 2 == 0 then GOLD else c(70, 220, 150), M.Neon)
	end
	pcall(function()
		local f = Bau.roboter({ name = "Statue", farbe = c(196, 84, 60), akzent = MAGENTA, hut = 3, mass = 1.1, schlicht = true })
		local hum = f:FindFirstChildOfClass("Humanoid")
		if hum then hum:Destroy() end
		f:PivotTo(b * CFrame.new(3.4, 1.3 + 2.3 * 1.1, 2.2) * CFrame.Angles(0, PI, 0))
		festmachen(f)
	end)
	kasten(b, 4, 1.2, 2.2, 3.4, 0.6, 2.2, STAHL2, M.DiamondPlate) -- Tritt für den Barkeeper
	local tafel = kasten(b, 6, 1.8, 0.12, 0, 2, 5.56, DUNKEL, M.SmoothPlastic)
	text(tafel, "ÖLBAR", MAGENTA, 0.08, 0.84)
end

local function spielautomat(b: CFrame, f: Color3, nr: number)
	kasten(b, 3.4, 3.8, 3, 0, 1.9, 0, dunkler(f, 0.55), M.Metal)
	kasten(b, 3.4, 4.6, 1.9, 0, 6.1, -0.55, dunkler(f, 0.55), M.Metal)
	kasten(b, 3.5, 1.1, 2.5, 0, 8.6, -0.25, f, M.Neon)
	kasten(b, 3.3, 0.3, 1.7, 0, 3.95, 0.8, STAHL2, M.Metal, 0.2)
	local bild = kasten(b, 2.8, 2.5, 0.1, 0, 6.2, 0.45, c(10, 14, 34), M.SmoothPlastic, -0.12)
	-- auf dem Bildschirm: der Endgegner – Augen, Fangzähne, und unten der eigene Jäger, der auf ihn feuert
	local boss = ({ GRUEN, MAGENTA, CYAN, ROT })[1 + nr % 4]
	for _, s in { -1, 1 } do
		eck(bild.CFrame, 0.06, s * 1.12, 0.5, 0.06, if s > 0 then PI + 0.36 else -0.36, 0.96, -s * 0.46, boss, M.Neon)
		eck(bild.CFrame, 0.06, s * 0.62, 0.08, 0.06, -PI / 2 - s * 0.1, 0.62, -s * 0.3, WEISS, M.Neon)
	end
	eck(bild.CFrame, 0.06, 0.2, -1.1, 0.06, PI / 2, 0.52, 0.4, WEISS, M.Neon)
	kasten(bild.CFrame, 0.08, 0.36, 0.06, 0.1, -0.36, 0.06, ROT, M.Neon)
	kasten(b, 0.16, 0.7, 0.16, -0.8, 4.4, 0.9, HELL, M.Metal)
	kugel(b, 0.42, -0.8, 4.85, 0.9, c(226, 58, 52), M.SmoothPlastic)
	for i = 0, 2 do walze(b, 0.16, 0.36, 0.3 + i * 0.5, 4.2, 0.9, ({ GOLD, CYAN, MAGENTA })[1 + i], M.Neon) end
	for _, s in { -1, 1 } do kasten(b, 0.12, 8.4, 0.12, s * 1.74, 4.4, 0.4, f, M.Neon) end
	kasten(b, 0.7, 0.9, 0.06, 0, 1.6, 1.52, DUNKEL, M.Metal)
	kasten(b, 0.1, 0.4, 0.08, 0, 1.7, 1.55, GOLD, M.Neon)
end

-- ---------------------------------------------------------------------------------------------------------
-- Oben: Lichterketten, Träger; Mitte: Hologramm; Portale: Scheiben; Luft: Drohnen
-- ---------------------------------------------------------------------------------------------------------
local BUNT = { c(255, 210, 120), c(255, 120, 110), c(120, 220, 255), c(170, 255, 150), c(230, 150, 255) }
local function kette(a: Vector3, b: Vector3, hang: number, nr: number)
	local n = 7
	local vor = a
	for i = 1, n do
		local t = i / n
		local p = a:Lerp(b, t) - Vector3.new(0, 4 * hang * t * (1 - t), 0)
		stab(vor, p, 0.12, DUNKEL, M.Leather)
		if i < n then
			neu("Detail", KUGEL, Vector3.new(0.8, 0.8, 0.8), CFrame.new(p - Vector3.new(0, 0.55, 0)), BUNT[1 + (i + nr) % #BUNT], M.Neon)
			neu("Detail", nil, Vector3.new(0.3, 0.36, 0.3), CFrame.new(p - Vector3.new(0, 0.1, 0)), DUNKEL, M.Metal)
		end
		vor = p
	end
end

local function lebend(art: string, tempo: number, eltern: Instance): Model
	local m = Instance.new("Model")
	m.Name = "Beweglich"
	m:SetAttribute("Leben", art)
	m:SetAttribute("Tempo", tempo)
	m.Parent = eltern
	return m
end

local function hologramm(leben: Instance)
	-- Ringe aus einzelnen Bögen drehen sich gegeneinander
	for i, r in { { 6.6, 14, CYAN, 0.5 }, { 8.2, 18, ROT, -0.32 }, { 5, 10, CYAN, -0.75 } } do
		local radius, n = r[1] :: number, r[2] :: number
		local y = ({ 4.6, 15.5, 20.5 })[i]
		local m = lebend("ring", r[4] :: number, leben)
		neu("Nabe", nil, Vector3.new(0.2, 0.2, 0.2), CFrame.new(mitte + Vector3.new(0, y, 0)), STAHL, M.SmoothPlastic, m).Transparency = 1
		for k = 1, n do
			local w = k * 2 * PI / n
			if k % (n / 2) ~= 0 then -- zwei Lücken: so sieht man die Drehung
				neu("Bogen", nil, Vector3.new(2 * PI * radius / n * 1.03, 0.26, 0.5), CFrame.new(mitte + Vector3.new(math.sin(w) * radius, y, math.cos(w) * radius)) * CFrame.Angles(0, w, 0), r[3] :: Color3, M.Neon, m)
			end
		end
	end
	-- der große Roboter aus Licht
	pcall(function()
		local f = Bau.roboter({ name = "Hologramm", farbe = c(90, 220, 255), akzent = WEISS, arm = c(60, 170, 255), waffe = 1, mass = 2.6, schlicht = true })
		local hum = f:FindFirstChildOfClass("Humanoid")
		if hum then hum:Destroy() end
		for _, t in f:GetDescendants() do
			if t:IsA("BasePart") then
				t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow, t.Massless = false, false, false, false, true
				if t.Transparency < 1 then
					local auge = t.Material == M.Neon
					t.Material = if auge then M.Neon else M.ForceField
					t.Transparency = if auge then 0.35 else 0.1
					t.Color = if auge then c(210, 250, 255) else c(70, 200, 255)
				end
			end
		end
		local wurzel = f.PrimaryPart :: BasePart
		f:PivotTo(CFrame.new(mitte + Vector3.new(0, 2 + 2.3 * 2.6, 0)))
		wurzel.Anchored = true
		f:SetAttribute("Leben", "holo")
		f:SetAttribute("Tempo", 0.45)
		f.Parent = leben
	end)
	-- Lichtkegel vom Podest
	local k = neu("Lichthof", WALZE, Vector3.new(17, 11, 11), CFrame.new(mitte + Vector3.new(0, 10.4, 0)) * CFrame.Angles(0, 0, PI / 2), CYAN, M.Neon)
	k.Transparency = 0.95
	for i = 0, 5 do -- Projektoren am Rand
		local b = platz(i * 60 + 30, 9.4) * CFrame.new(0, 1.9, 0)
		kasten(b, 1.3, 0.9, 1.6, 0, 0.45, 0, STAHL2, M.Metal, 0.35)
		kasten(b, 0.9, 0.5, 0.2, 0, 0.8, -0.8, CYAN, M.Neon, 0.35)
	end
end

-- Portale: Der Server stellt nur die dunkle, ovale Scheibe in den Rahmen. Den Strudel darin zeichnet jeder Rechner selbst (client/Portalbild.luau)
local function portaltiefe(leben: Instance, nr: number, grad: number, f: Color3)
	-- platz schaut nach außen, die Scheibe schaut mit +Z zur Mitte der Halle
	local tief = neu("Portaltiefe", nil, Vector3.new(16.4, 21.8, 0.3), platz(grad, 50) * CFrame.new(0, 12, -6.6), f:Lerp(SCHWARZ, 0.9), M.SmoothPlastic, leben)
	local oval = Instance.new("SpecialMesh")
	oval.MeshType = Enum.MeshType.Sphere
	oval.Parent = tief
	tief:SetAttribute("Nr", nr)
	tief:SetAttribute("Farbe", f)
end

local function drohne(leben: Instance, i: number)
	local m = lebend("drohne", 1, leben)
	m.Name = "Flieger"
	local bahn: { [string]: number } = { BahnX = mitte.X, BahnZ = mitte.Z, BahnR = 24 + i * 9, BahnS = 0.9, BahnY = 19 + i * 2.4, BahnT = (if i % 2 == 0 then -0.2 else 0.24), BahnW = i * 2.1 }
	for n, v in bahn do m:SetAttribute(n, v) end
	local b = CFrame.new(mitte + Vector3.new(20, 20, i * 6))
	local f = ({ ROT, CYAN, MAGENTA })[i]
	neu("Leib", nil, Vector3.new(1.5, 0.5, 1.5), b, c(70, 78, 96), M.Metal, m)
	neu("FluegelL", nil, Vector3.new(3.2, 0.12, 0.22), b, HELL, M.Metal, m)
	neu("FluegelR", nil, Vector3.new(3.2, 0.12, 0.22), b, HELL, M.Metal, m)
	neu("Licht", nil, Vector3.new(0.8, 0.26, 0.8), b, f, M.Neon, m)
end

-- Alles aufbauen; o: das Lager, aus dem Lobby.luau die Teile in Häppchen in die Halle holt
function H.bauen(o: Instance, m: Vector3)
	ziel, mitte = o, m
	koje(1, ROT, c(38, 42, 56), M.Metal, arsenal)
	koje(2, MAGENTA, c(48, 34, 58), M.SmoothPlastic, skins)
	koje(3, GRUEN, c(30, 46, 46), M.Metal, kistenlager)
	koje(4, CYAN, c(52, 44, 42), M.WoodPlanks, brett)
	koje(5, ROT, c(50, 42, 34), M.Metal, treppe)
	koje(6, CYAN, c(40, 48, 66), M.WoodPlanks, trophaeen)
	werkstatt(platz(90, 70))
	oelbar(platz(270, 70.5))
	for i, g in { 23, 26.5, 30, -23, -26.5, -30 } do spielautomat(platz(g, 73.4), ({ MAGENTA, CYAN, GOLD })[1 + i % 3], i) end
	-- Lichterketten von der Mitte der Decke zu den Pfeilern
	for i = 0, 11 do
		local g = i * 30 + 7.5
		local a, b = platz(g, 14).Position + Vector3.new(0, 35.5, 0), platz(g, 75).Position + Vector3.new(0, 29, 0)
		kette(a, b, 4.5, i)
	end
	local leben = Instance.new("Folder")
	leben.Name = "Leben"
	hologramm(leben)
	for i, g in { -48, 0, 48 } do portaltiefe(leben, i, g, ({ GRUEN, CYAN, ROT })[i]) end
	for i = 1, 3 do drohne(leben, i) end
	leben.Parent = o
end

return H
