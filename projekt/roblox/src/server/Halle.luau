--!strict
-- Ausstattung der Lobby-Halle (R-2.0, umgebaut am 25.12.): hinter jedem Gerät eine eingerichtete Koje (Waffenwand, Laufsteg, Kistenlager, Aufgabenbrett,
-- Pokaltreppe, Trophäen), dazu Werkstatt und Ersatzteil-Theke, die Scheiben der Portale und kreisende Drohnen. Der Rohbau steht in Hallenbau.luau, der Koloss in
-- Hallenkoloss.luau, die übrige Einrichtung in Hallenzier.luau, alle Maße in shared/Hallenmass.luau.
-- Die Teile selbst sind Zierde (kein Stoß, keine Kugel); was man erreicht und mehr als 0,6 Studs vorsteht, macht Lobby.luau mit Huelle.luau fest.
-- Was sich bewegt, liegt im Ordner „Leben“ und wird nur auf dem eigenen Rechner bewegt (client/Leben.luau) – das bleibt durchlässig.
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)
local D = require(RS.Shared.Daten)
local Truhen = require(RS.Shared.Truhen)
local Truhenbau = require(RS.Shared.Truhenbau)
local HM = require(RS.Shared.Hallenmass)
local W = require(script.Parent.Hallenzeug)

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
-- Kojen: 24 Studs breite Nischen an der Wand. b: Mitte der Rückwand am Boden, +Z zeigt zur Halle
-- ---------------------------------------------------------------------------------------------------------
local KOJEN = HM.KOJEN -- Richtung jeder Koje in Grad
local NACH: { { number } } = {}
for i, g in KOJEN do NACH[i] = { math.sin(math.rad(g)), -math.cos(math.rad(g)) } end
H.GLAS = HM.KOJE_R - 7.6 -- so weit von der Mitte steht die Scheibe
-- Liegt dieser Ort (von der Mitte der Halle aus gemessen) hinter der Scheibe einer Koje? Dort kommt niemand hin. Gilt nur unten: Oben läuft man darüber weg
function H.hinterGlas(x: number, z: number): boolean
	for _, n in NACH do
		if x * n[1] + z * n[2] > H.GLAS and math.abs(z * n[1] - x * n[2]) < 12.2 then return true end
	end
	return false
end
local KOJE_HOCH = HM.GANG_HOCH - 0.6 -- bis unter den Laufgang: Über Geräte und Kübel kam man früher über 12 Studs hinein und nie wieder heraus
local function sperre(b: CFrame, sx: number, sz: number, x: number, z: number)
	local p = neu("Sperre", nil, Vector3.new(sx, KOJE_HOCH, sz), b * CFrame.new(x, KOJE_HOCH / 2, z), STAHL, M.SmoothPlastic)
	p.Transparency = 1
	p.CanCollide = true
end
local function koje(nr: number, f: Color3, wand: Color3, stoff: Enum.Material, fertig: (b: CFrame) -> ())
	local b = platz(KOJEN[nr], HM.KOJE_R)
	W.beginn(ziel, mitte)
	kasten(b, 23, 16.4, 0.6, 0, 8.2, -0.4, wand, stoff)
	W.kasten(b, 24.4, 0.5, 8.4, 0, 0.25, 3.8, W.F.riffel, M.DiamondPlate, W.S.riffel)
	-- Rahmen aus Stahlträgern mit Rostkante; die Farbe des Geräts kommt nur aus einer schmalen Leiste unter dem Sturz
	for _, s in { -1, 1 } do
		W.kasten(b, 1.3, 17, 4.4, s * 11.9, 8.5, 1.6, W.F.traeger, M.Metal, W.S.traeger)
		W.kasten(b, 1.8, 1.4, 4.9, s * 11.9, 0.9, 1.6, W.F.rost, M.CorrodedMetal, W.S.rost)
		W.kasten(b, 1.8, 0.9, 4.9, s * 11.9, 15.4, 1.6, W.F.rost, M.CorrodedMetal, W.S.rost)
		for k = 0, 1 do W.kasten(b, 1.5, 0.5, 0.4, s * 11.9, 5 + k * 6.8, 3.85, W.F.dunkel, M.Metal, nil, false, nil, nil, nil, "Feinheit") end
		-- Seitenwand bis zur Hallenwand: Der Raum hinter der Koje ist zu
		W.kasten(b, 0.8, KOJE_HOCH - 0.4, 9.6, s * 12, (KOJE_HOCH - 0.4) / 2, -4.9, W.F.blech, M.Metal, W.S.blech, true, nil, nil, nil, "Seitenwand")
	end
	W.kasten(b, 25.4, 2.6, 5, 0, 17.4, 1.6, W.F.blech2, M.Metal, W.S.platten)
	W.kasten(b, 25.6, 0.5, 0.5, 0, 16.2, 4.1, W.F.rost, M.CorrodedMetal, W.S.rost)
	kasten(b, 20, 0.2, 0.3, 0, 15.95, 3.4, heller(f, 0.35), M.Neon)
	-- zwei Strahler unter dem Sturz; nur einer leuchtet wirklich
	for _, s in { -1, 1 } do walze(b, 0.4, 1.2, s * 6, 15.9, 2.2, WARM, M.Neon) end
	local l = neu("Kojenlicht", nil, Vector3.new(0.4, 0.4, 0.4), b * CFrame.new(0, 13.5, 5), WARM, M.SmoothPlastic)
	l.Transparency = 1
	licht(l, heller(f, 0.4), 26, 0.75)
	-- Schaufenster: Man sieht hinein, läuft aber nicht hinein – auch nicht seitlich durch den Pfeiler
	sperre(b, 24.6, 0.6, 0, 7.6)
	for _, s in { -1, 1 } do sperre(b, 0.6, 8, s * 12, 3.6) end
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

-- Kiste der Lobby: dieselbe Truhe wie im Öffnungsfilm und im Menü (Truhenform1 bis Truhenform5), nur einfacher. art = b, g, m, t oder d; g = Größe.
-- offen: der Deckel steht auf, darüber eine Lichtsäule mit Funken
local function kiste(b: CFrame, g: number, art: string, offen: boolean?)
	local stufe = Truhen.name(art) :: string
	local t = Truhenbau.bauen(stufe, { fein = 0, vorn = true, innen = offen == true, mass = g * 0.84 * Truhenbau.form(stufe).lobby })
	t.stell(b, if offen then { auf = 1 } else nil)
	for _, s in t.stuecke do
		local p = s.teil
		p.CastShadow = false
		if g < 0.9 then p.Name = "TruheKlein" end -- Leistung.luau: auf „Niedrig“ ganz weg; die größere („Truhe“) behält dort Holz, Rahmen, Ranken und Kristalle
		if p.Material == M.Neon and stufe ~= "episch" then p:SetAttribute("Stufe", stufe) end -- Truhenfilm.luau: So atmet sie in ihrer Ruhe (Truhen.luau, „ruhe“)
		p.Parent = ziel
	end
	t.modell:Destroy()
	if not offen then return end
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
local function kistenlager(b: CFrame)
	-- Regal mit zwei Böden, davor die offene Titan-Kiste. Der untere Boden hat in der Mitte eine Lücke: Dort steht ihr Deckel. Links ist er schmaler (vierte Zahl = Tiefe):
	-- Davor ragen die Hörner der Drachentruhe hoch
	for _, r in { { 21, 0, 11, 3.4 }, { 6.9, -7.05, 6.2, 2.5 }, { 6.9, 7.05, 6.2, 3.4 } } do
		kasten(b, r[1], 0.4, r[4], r[2], r[3], 0.1 + r[4] / 2, STAHL, M.Metal)
		kasten(b, r[1], 0.12, 0.12, r[2], r[3], 0.2 + r[4], GRUEN, M.Neon)
	end
	for _, x in { -10.4, -3.6, 3.6, 10.4 } do kasten(b, 0.4, 15, 0.4, x, 7.8, 3.2, STAHL2, M.Metal) end
	local reihe = { "b", "g", "b", "m", "b", "g" }
	for i, x in { -7, 0, 7 } do
		kiste(b * CFrame.new(x, 11.2, 1.8) * CFrame.Angles(0, (i - 2) * 0.12, 0), 0.92, reihe[i])
		if i ~= 2 then kiste(b * CFrame.new(x, 6.4, if i == 1 then 1.35 else 1.8) * CFrame.Angles(0, (2 - i) * 0.15, 0), 0.98, reihe[i + 3]) end
	end
	-- Die höchste Stufe: so breit wie die Titan-Kiste und am weitesten vorn, genau zwischen den Pfosten. Sie steht links, denn rechts verdeckt ein Pflanzenkübel (Lobby.luau) die Ecke
	kiste(b * CFrame.new(-7, 0.5, 4.35), 1.5, "d")
	kiste(b * CFrame.new(5.75, 0.5, 2.2) * CFrame.Angles(0, -0.1, 0), 1.05, "g")
	kiste(b * CFrame.new(0, 0.5, 3.4), 1.55, "t", true)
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
			kiste(s, 0.58, "b")
		elseif i == 2 then -- Zylinderhut
			walze(s, 0.2, 2.5, 0, 0.5, 0, c(40, 34, 60), M.Leather)
			walze(s, 1.7, 1.6, 0, 1.4, 0, c(40, 34, 60), M.Leather)
			walze(s, 0.4, 1.7, 0, 0.85, 0, MAGENTA, M.Neon)
		elseif i == 3 then
			for k, f in { CYAN, MAGENTA, GRUEN } do
				kasten(s, 0.75, 1.7, 0.75, (k - 2) * 0.85, 1 + (k % 2) * 0.35, 0, f, M.Neon, 0.1, k * 0.8, (k - 2) * -0.25)
			end
		elseif i == 4 then
			kiste(s, 0.66, "m")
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
-- Werkstatt (Osten), Ersatzteil-Theke (Westen) und Spielautomaten
-- ---------------------------------------------------------------------------------------------------------
local function werkstatt(b: CFrame)
	-- Hebebühne mit halb fertigem Roboter, zwei Greifarme, Werkzeugwand
	walze(b, 0.5, 8, 0, 0.25, 3, STAHL, M.DiamondPlate):SetAttribute("Klang", "maschine") -- hört client/Effekthalle.luau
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

-- Theke für Ersatzteile (bis zum 26.12. stand hier eine Bar mit Flaschen und Gläsern – so etwas gehört nicht in ein Spiel für Kinder):
-- Werkbank mit Schraubstock, Zahnrädern und Lötlampe, dahinter das Regal, bedient von einem Roboter. Maße und Zahl der Teile wie vorher
local ROST, EISEN, LACK = c(126, 78, 54), c(92, 98, 110), c(176, 52, 44)
-- stehendes Zahnrad, die Achse zeigt nach vorn: Scheibe, zwei gedrehte Vierecke als Zähne, dunkle Nabe
local function zahnrad(b: CFrame, d: number, x: number, y: number, z: number, f: Color3, dreh: number)
	for i = 0, 1 do kasten(b, d * 0.8, d * 0.8, 0.26, x, y, z, f, M.Metal, nil, nil, dreh + i * PI / 4) end
	rad(b, 0.34, d * 0.62, x, y, z, dunkler(f, 0.3), M.Metal)
	rad(b, 0.44, d * 0.24, x, y, z, DUNKEL, M.Metal).Name = "Feinheit"
end
local REGAL: { (b: CFrame, x: number, y: number, k: number) -> () } = {
	function(b, x, y, k) zahnrad(b, 1.5, x, y + 0.72, -1.1, if k % 2 == 0 then EISEN else ROST, k * 0.4) end,
	function(b, x, y, k) -- Druckfeder: Windungen auf einem dunklen Dorn
		walze(b, 1.5, 0.5, x, y + 0.75, -1.2, DUNKEL, M.Metal)
		for i = 0, 2 do walze(b, 0.2, 0.95, x, y + 0.24 + i * 0.5, -1.2, if k % 2 == 0 then HELL else ROST, M.Metal) end
	end,
	function(b, x, y, k) -- Akku: Block mit zwei Polen und Ladestreifen
		kasten(b, 1.3, 1.15, 1, x, y + 0.58, -1.2, STAHL2, M.Metal)
		kasten(b, 0.9, 0.16, 0.06, x, y + 0.75, -0.68, if k % 2 == 0 then GRUEN else c(255, 200, 74), M.Neon)
		kasten(b, 0.9, 0.2, 0.3, x, y + 1.24, -1.2, c(196, 122, 66), M.Metal).Name = "Feinheit"
	end,
	function(b, x, y, k) -- Kanister mit Griff und Einfüllstutzen
		kasten(b, 1.35, 1.2, 0.8, x, y + 0.6, -1.2, if k % 2 == 0 then LACK else c(92, 98, 66), M.Metal)
		kasten(b, 0.8, 0.16, 0.26, x - 0.15, y + 1.5, -1.2, DUNKEL, M.Metal)
		walze(b, 0.36, 0.34, x + 0.45, y + 1.34, -1.2, DUNKEL, M.Metal).Name = "Feinheit"
	end,
	function(b, x, y, k) -- offene Blechdose voll Schrauben
		walze(b, 0.9, 1.15, x, y + 0.45, -1.2, EISEN, M.Metal)
		walze(b, 0.34, 1.2, x, y + 0.42, -1.2, if k % 2 == 0 then LACK else c(206, 158, 50), M.Metal)
		kasten(b, 0.7, 0.26, 0.6, x, y + 0.98, -1.2, HELL, M.Metal, 0.3, 0.6, 0.2).Name = "Feinheit"
	end,
}
local function ersatzteile(b: CFrame)
	-- Werkbank mit Stahlplatte; davor zwei Reifenstapel und zwei Stapel schräger Kisten (nichts, worauf man sitzt)
	kasten(b, 18, 3.4, 1.8, 0, 1.9, 4.6, c(66, 72, 84), M.DiamondPlate)
	kasten(b, 18.8, 0.4, 2.8, 0, 3.8, 4.7, c(108, 114, 126), M.Metal)
	kasten(b, 18.4, 0.3, 0.2, 0, 0.5, 5.55, ROST, M.CorrodedMetal).Name = "Feinheit"
	kasten(b, 18, 0.14, 0.14, 0, 3.4, 5.6, c(255, 150, 60), M.Neon)
	for i, x in { -7.4, -4.6, 4.6, 7.4 } do -- die Mitte bleibt frei für den Namen
		if i == 1 or i == 4 then
			for k = 0, 2 do walze(b, 0.72, 2, x + k % 2 * 0.14, 0.41 + k * 0.76, 7.4, if k == 1 then c(44, 46, 52) else c(26, 27, 31), M.Rubber) end
		else
			kasten(b, 1.9, 1.1, 1.6, x, 0.6, 7.4, c(82, 92, 58), M.Metal, nil, 0.12)
			kasten(b, 1.5, 0.9, 1.3, x + 0.1, 1.6, 7.4, ROST, M.CorrodedMetal, nil, -0.3)
			kasten(b, 1.56, 0.16, 0.5, x + 0.1, 1.7, 7.4, c(255, 176, 60), M.Metal, nil, -0.3).Name = "Feinheit"
		end
	end
	kasten(b, 18.4, 10.6, 0.4, 0, 5.3, -2, c(58, 64, 74), M.Metal) -- Rückwand unter der Bestenliste
	for k, y in { 4.4, 6.6, 8.8 } do
		kasten(b, 17, 0.3, 1.6, 0, y, -1.2, c(82, 88, 98), M.Metal)
		kasten(b, 17, 0.1, 0.1, 0, y - 0.1, -0.35, c(255, 170, 84), M.Neon)
		for i = 0, 6 do
			local x = -7.5 + i * 2.5
			if k == 1 and i > 2 and i < 5 then continue end -- hier steht der Roboter davor
			REGAL[1 + (i * 2 + k * 3) % 5](b, x, y + 0.15, i + k)
		end
	end
	-- Schraubstock: fester Backen, loser Backen, Spindel mit Knebel
	kasten(b, 1.5, 0.5, 1.7, -4, 4.25, 4.7, c(52, 82, 112), M.Metal):SetAttribute("Klang", "theke") -- hört client/Effekthalle.luau
	for i = 0, 1 do kasten(b, 1.7, 1, 0.5, -4, 4.95, 4.35 + i * 0.95, c(52, 82, 112), M.Metal) end
	rad(b, 1.2, 0.34, -4, 4.75, 6, HELL, M.Metal)
	kasten(b, 1.6, 0.16, 0.16, -4, 4.75, 6.5, HELL, M.Metal, nil, nil, 0.4).Name = "Feinheit"
	-- drei Zahnräder, aufeinandergelegt
	for i = 0, 2 do
		local d = 1.9 - i * 0.45
		for q = 0, 1 do kasten(b, d * 0.8, 0.3, d * 0.8, 0.9, 4.15 + i * 0.32, 4.8, ({ EISEN, ROST, HELL })[1 + i], M.Metal, nil, i * 0.3 + q * PI / 4) end
	end
	-- Lötlampe: Messingtank, gebogenes Rohr, kleine blaue Flamme
	walze(b, 0.9, 0.9, 7, 4.45, 4.7, c(190, 140, 62), M.Metal)
	rohr(b, 1.1, 0.26, 6.6, 5.1, 4.7, HELL, M.Metal).Name = "Feinheit"
	kasten(b, 0.6, 0.14, 0.14, 5.8, 5.1, 4.7, c(120, 190, 255), M.Neon).Name = "Feinheit"
	pcall(function()
		local f = Bau.roboter({ name = "Statue", farbe = c(196, 84, 60), akzent = c(255, 150, 60), hut = 3, mass = 1.1, schlicht = true })
		local hum = f:FindFirstChildOfClass("Humanoid")
		if hum then hum:Destroy() end
		f:PivotTo(b * CFrame.new(3.4, 1.3 + 2.3 * 1.1, 2.2) * CFrame.Angles(0, PI, 0))
		festmachen(f)
	end)
	kasten(b, 4, 1.2, 2.2, 3.4, 0.6, 2.2, STAHL2, M.DiamondPlate) -- Tritt für den Roboter hinter der Theke
	local tafel = kasten(b, 8, 1.8, 0.12, 0, 2, 5.56, DUNKEL, M.SmoothPlastic)
	text(tafel, "ERSATZTEILE", c(255, 170, 84), 0.08, 0.84)
end

-- ---------------------------------------------------------------------------------------------------------
-- Portale: Scheiben; Luft: Drohnen
-- ---------------------------------------------------------------------------------------------------------
local function drohne(leben: Instance, i: number)
	local m = W.lebend(leben, "drohne", 1)
	m.Name = "Flieger"
	local bahn: { [string]: number } = { BahnX = mitte.X, BahnZ = mitte.Z - 8, BahnR = 20 + i * 5, BahnS = 0.9, BahnY = 27 + i * 3.4, BahnT = (if i % 2 == 0 then -0.2 else 0.24), BahnW = i * 2.1 }
	for n, v in bahn do m:SetAttribute(n, v) end
	local b = CFrame.new(mitte + Vector3.new(20, 20, i * 6))
	local f = ({ ROT, CYAN, MAGENTA })[i]
	neu("Leib", nil, Vector3.new(1.5, 0.5, 1.5), b, c(70, 78, 96), M.Metal, m)
	neu("FluegelL", nil, Vector3.new(3.2, 0.12, 0.22), b, HELL, M.Metal, m)
	neu("FluegelR", nil, Vector3.new(3.2, 0.12, 0.22), b, HELL, M.Metal, m)
	neu("Licht", nil, Vector3.new(0.8, 0.26, 0.8), b, f, M.Neon, m)
end

-- Kojen, Werkstatt und Ersatzteil-Theke; o: das Lager, aus dem Lobby.luau die Teile in Häppchen in die Halle holt
function H.bauen(o: Instance, m: Vector3)
	ziel, mitte = o, m
	koje(1, ROT, c(38, 42, 56), M.Metal, arsenal)
	koje(2, MAGENTA, c(48, 34, 58), M.SmoothPlastic, skins)
	koje(3, GRUEN, c(30, 46, 46), M.Metal, kistenlager)
	koje(4, CYAN, c(52, 44, 42), M.WoodPlanks, brett)
	koje(5, ROT, c(50, 42, 34), M.Metal, treppe)
	koje(6, CYAN, c(40, 48, 66), M.WoodPlanks, trophaeen)
	werkstatt(platz(HM.WERKSTATT, HM.RADIUS - 6))
	ersatzteile(platz(360 - HM.WERKSTATT, HM.RADIUS - 3.6))
end
-- Was sich in der Luft und in den Portalen bewegt, kommt in den Ordner „Leben“
function H.beleben(leben: Instance, m: Vector3)
	mitte = m
	for i = 1, 3 do drohne(leben, i) end
end

return H
