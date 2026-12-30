--!strict
-- Details je Kartenwelt (R-2.0): was eine Arena bewohnt aussehen lässt. Fünf Schichten:
--   1. Dinge am Fuß der Wände (Reifen, Krüge, Kristalle …)       2. Leinen über den Köpfen (Kabel, Wimpel, Lampions, Ranken …)
--   3. Aufbauten auf hohen Dächern (Lüfter, Tanks, Schalen …)
--   4. Das Stadion: Tribünen voller Zuschauer-Roboter hinter der Mauer, zwei große Anzeigetafeln mit dem Spielstand, Masten in den Ecken
--   (dazwischen: Fassaden auf den großen Wänden, siehe Fassade.luau)
--   5. Fliegendes (Vögel, Drohnen, Fledermäuse)
-- Die Teile selbst sind Zierde (kein Stoß, keine Kugel); was mehr als 0,6 Studs vorsteht, macht Huelle.luau danach fest – auch für Kugeln und Bots.
-- Darum fragt jedes Ding am Boden erst HU.gasse, ob davor noch 3,4 Studs Platz bleiben. Am Boden ragt nichts weiter als 1,4 Studs aus der Wand,
-- frei über dem Spielfeld hängt nichts tiefer als 8 Studs. Was sich bewegt (Attribut „Leben“), bewegt nur der eigene Rechner (client/Leben.luau).
-- Gleiche Karte = gleiche Details (der Zufall kommt aus Ku.zufallFuer).
local Takt = require(game:GetService("ReplicatedStorage").Shared.Takt)
local Ho = require(script.Parent.Horizont)
local Ra = require(script.Parent.Raum)
local FA = require(script.Parent.Fassade)
local HU = require(script.Parent.Huelle)

local DT = {}

local PI = math.pi
local M = Enum.Material
local c = Color3.fromRGB
local SCHWARZ, WEISS = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local WALZE, KUGEL, KEIL = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Wedge
type Zufall = () -> number

DT.TIEFE = 1.4 -- so weit darf etwas am Wandfuß ins Feld ragen
DT.UNTEN = 8 -- tiefste Stelle von allem, was frei über dem Feld hängt
DT.MAUER = 14.8 -- Oberkante der Mauerkrone (Karten.luau)

DT.merken = nil :: { BasePart }? -- nur für die Prüfung: alle Teile der zuletzt gebauten Karte
DT.stand = { fuss = 0, leinen = 0, dach = 0, fans = 0, flieger = 0, waende = 0, fassaden = 0, dahinter = 0 }

local ziel: Instance = nil :: any
local akzent = WEISS
local dampfZahl = 0

local function neu(name: string, form: Enum.PartType?, size: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material, eltern: Instance?): Part
	Takt.punkt()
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
	p.Parent = eltern or ziel
	if DT.merken then table.insert(DT.merken, p) end
	return p
end
-- Kasten, stehende Walze, liegende Walze (entlang X), Kugel – Maße zuerst, dann der Ort in der Grundlage b
local function kasten(b: CFrame, sx: number, sy: number, sz: number, x: number, y: number, z: number, f: Color3, m: Enum.Material, rx: number?, ry: number?, rz: number?): Part
	local cf = b * CFrame.new(x, y, z)
	if rx or ry or rz then cf = cf * CFrame.Angles(0, ry or 0, 0) * CFrame.Angles(rx or 0, 0, rz or 0) end
	return neu("Detail", nil, Vector3.new(sx, sy, sz), cf, f, m)
end
local function walze(b: CFrame, h: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material): Part
	return neu("Detail", WALZE, Vector3.new(h, d, d), b * CFrame.new(x, y, z) * CFrame.Angles(0, 0, PI / 2), f, m)
end
local function liegend(b: CFrame, l: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material, ry: number?): Part
	return neu("Detail", WALZE, Vector3.new(l, d, d), b * CFrame.new(x, y, z) * CFrame.Angles(0, ry or 0, 0), f, m)
end
local function kugel(b: CFrame, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material): Part
	return neu("Detail", KUGEL, Vector3.new(d, d, d), b * CFrame.new(x, y, z), f, m)
end
-- Stab von a nach b (Seile, Speere, Äste)
local function stab(a: Vector3, b: Vector3, d: number, f: Color3, m: Enum.Material): Part
	local r = b - a
	return neu("Detail", nil, Vector3.new(d, d, r.Magnitude), CFrame.lookAt((a + b) / 2, b), f, m)
end
local function wahl(liste: { any }, z: Zufall): any
	return liste[1 + math.floor(z() * #liste) % #liste]
end
local function heller(f: Color3, t: number): Color3
	return f:Lerp(WEISS, t)
end
local function dunkler(f: Color3, t: number): Color3
	return f:Lerp(SCHWARZ, t)
end

-- Dampf aus einem Schacht: höchstens fünf je Karte (Leistung.luau schaltet ihn auf „Mittel“ und „Niedrig“ ab)
local function dampf(p: Part, farbe: Color3, dichte: number?)
	if dampfZahl >= 5 then return end
	dampfZahl += 1
	local e = Instance.new("ParticleEmitter")
	e.Name = "Dampf"
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(farbe)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 5) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, dichte or 0.75), NumberSequenceKeypoint.new(1, 1) })
	e.Rate = 3
	e.Lifetime = NumberRange.new(3, 5)
	e.Speed = NumberRange.new(2, 3.5)
	e.SpreadAngle = Vector2.new(12, 12)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-20, 20)
	e.EmissionDirection = Enum.NormalId.Top
	e.Parent = p
end

-- ---------- Farben ----------
local STAHL, DUNKEL, ROST = c(150, 158, 170), c(44, 50, 62), c(150, 84, 48)
local HOLZ, HOLZ2, GUMMI = c(150, 108, 66), c(112, 78, 48), c(34, 36, 42)
local GRUEN, LAUB, MOOS = c(86, 142, 62), c(62, 118, 54), c(96, 128, 66)
local TON, TON2, SAND = c(188, 104, 64), c(150, 76, 48), c(214, 186, 130)
local SCHNEE, EIS = c(240, 247, 252), c(150, 214, 246)
local STEIN, STEIN2 = c(168, 166, 156), c(120, 118, 112)
local CYAN, PINK, GELB, GLUT = c(80, 220, 255), c(255, 70, 230), c(255, 206, 84), c(255, 110, 34)
local ROT, BLAU = c(214, 64, 52), c(58, 116, 206)
local BUNT = { c(222, 72, 60), c(56, 132, 216), c(246, 188, 58), c(74, 172, 96), c(236, 236, 230), c(176, 92, 208) }
local KRISTALL = { c(116, 46, 214), c(20, 150, 178), c(196, 40, 140) } -- kräftig und dunkel: Hellere Farben brennen als Leuchtstoff weiß aus

-- ---------------------------------------------------------------------------------------------------------
-- 1. Dinge am Wandfuß. b: am Boden an der Wand, +Z zeigt ins Feld. Höchstens DT.TIEFE tief und 3,4 breit.
-- ---------------------------------------------------------------------------------------------------------
type Bau = (b: CFrame, z: Zufall) -> ()

local function reifen(b: CFrame, z: Zufall)
	for i = 0, 1 + math.floor(z() * 3) do
		walze(b, 0.42, 1.3, z() * 0.1, 0.22 + i * 0.43, 0.68, GUMMI, M.Rubber)
		walze(b, 0.44, 0.6, 0, 0.22 + i * 0.43, 0.68, STAHL, M.Metal)
	end
end
local function paletten(b: CFrame, z: Zufall)
	for i = 0, 1 + math.floor(z() * 3) do
		local y = i * 0.42
		kasten(b, 2.6, 0.12, 1.2, 0, y + 0.34, 0.68, HOLZ, M.WoodPlanks, nil, (z() - 0.5) * 0.08)
		for _, x in { -1.05, 0, 1.05 } do kasten(b, 0.24, 0.32, 1.15, x, y + 0.16, 0.68, HOLZ2, M.Wood) end
	end
end
local function flaschen(b: CFrame, z: Zufall)
	for i = -1, 1 do
		local f = wahl({ ROT, BLAU, GELB, STAHL }, z)
		walze(b, 2.1, 0.52, i * 0.6, 1.05, 0.4, f, M.Metal)
		walze(b, 0.3, 0.2, i * 0.6, 2.25, 0.4, DUNKEL, M.Metal)
	end
	kasten(b, 2, 0.12, 0.62, 0, 1.4, 0.36, DUNKEL, M.Metal)
end
local function trommel(b: CFrame, z: Zufall)
	local f = wahl({ c(214, 92, 40), c(40, 90, 160), DUNKEL }, z)
	neu("Detail", WALZE, Vector3.new(0.16, 1.7, 1.7), b * CFrame.new(-0.5, 0.85, 0.9) , HOLZ, M.WoodPlanks)
	neu("Detail", WALZE, Vector3.new(0.16, 1.7, 1.7), b * CFrame.new(0.5, 0.85, 0.9), HOLZ, M.WoodPlanks)
	neu("Detail", WALZE, Vector3.new(0.9, 1.25, 1.25), b * CFrame.new(0, 0.85, 0.9), f, M.Rubber)
end
local function saecke(b: CFrame, z: Zufall)
	local f = wahl({ c(40, 44, 52), c(64, 70, 60), c(58, 62, 84) }, z)
	kugel(b, 1.2, -0.6, 0.45, 0.65, f, M.Leather)
	kugel(b, 1.05, 0.4, 0.4, 0.7, dunkler(f, 0.15), M.Leather)
	kugel(b, 0.9, -0.05, 1.05, 0.5, heller(f, 0.08), M.Leather)
end
local function loescher(b: CFrame, _z: Zufall)
	kasten(b, 0.9, 1.7, 0.08, 0, 1.7, 0.05, c(236, 236, 230), M.SmoothPlastic)
	walze(b, 1.1, 0.42, 0, 1.3, 0.34, ROT, M.SmoothPlastic)
	walze(b, 0.22, 0.24, 0, 1.96, 0.34, DUNKEL, M.Metal)
end
local function werkzeugwagen(b: CFrame, z: Zufall)
	local f = wahl({ ROT, BLAU, c(236, 160, 40) }, z)
	kasten(b, 1.9, 1.7, 1, 0, 1.1, 0.62, f, M.Metal)
	for i = 0, 3 do kasten(b, 1.7, 0.06, 0.04, 0, 0.55 + i * 0.38, 1.13, DUNKEL, M.Metal) end
	kasten(b, 2, 0.12, 1.1, 0, 2, 0.62, DUNKEL, M.Metal)
	kasten(b, 0.7, 0.18, 0.18, -0.4, 2.14, 0.6, STAHL, M.Metal, nil, 0.5)
	for _, x in { -0.75, 0.75 } do liegend(b, 0.8, 0.32, x, 0.16, 0.62, GUMMI, M.Rubber, PI / 2) end
end
local function automat(b: CFrame, z: Zufall)
	local f = wahl({ CYAN, PINK, GELB }, z)
	kasten(b, 1.9, 3.3, 1.1, 0, 1.65, 0.58, c(38, 34, 64), M.SmoothPlastic)
	kasten(b, 1.15, 2.1, 0.06, -0.25, 1.95, 1.15, f:Lerp(SCHWARZ, 0.15), M.Neon)
	for i = 0, 2 do
		for k = 0, 2 do kasten(b, 0.2, 0.36, 0.08, -0.6 + k * 0.35, 1.3 + i * 0.62, 1.18, BUNT[1 + (i * 3 + k) % #BUNT], M.SmoothPlastic) end
	end
	kasten(b, 0.32, 0.9, 0.06, 0.66, 1.9, 1.15, DUNKEL, M.SmoothPlastic)
	kasten(b, 1.7, 0.3, 0.08, 0, 3.12, 1.13, heller(f, 0.3), M.Neon)
end
local function schaltkasten(b: CFrame, z: Zufall)
	-- so flach, dass er keine Hülle braucht: Man läuft an der Wand entlang, ohne hängen zu bleiben
	kasten(b, 1.7, 2.3, 0.53, 0, 1.15, 0.285, c(92, 100, 116), M.Metal)
	kasten(b, 0.05, 2.1, 0.03, 0, 1.15, 0.56, DUNKEL, M.Metal)
	for i = 0, 2 do kasten(b, 0.16, 0.16, 0.05, -0.55 + i * 0.26, 1.95, 0.57, wahl({ c(90, 255, 120), GELB, c(255, 80, 70) }, z), M.Neon) end
	for i = -1, 1 do kasten(b, 0.6, 0.07, 0.04, 0.42, 1.5 + i * 0.16, 0.57, DUNKEL, M.Metal) end -- Lüftungsschlitze
	walze(b, 1.6, 0.18, 0.6, 3.1, 0.25, DUNKEL, M.Metal)
end
local function sitzwuerfel(b: CFrame, z: Zufall)
	for _, x in { -0.75, 0.75 } do
		local f = wahl({ CYAN, PINK }, z)
		kasten(b, 1.2, 1, 1.1, x, 0.5, 0.7, c(36, 30, 62), M.SmoothPlastic)
		kasten(b, 1.24, 0.1, 1.14, x, 0.96, 0.7, f, M.Neon)
	end
end
local function sauerstoff(b: CFrame, _z: Zufall)
	for _, x in { -0.55, 0.55 } do
		walze(b, 1.7, 0.9, x, 1, 0.6, c(236, 240, 246), M.SmoothPlastic)
		kugel(b, 0.9, x, 1.85, 0.6, c(236, 240, 246), M.SmoothPlastic)
		walze(b, 0.16, 0.94, x, 1.3, 0.6, CYAN, M.Neon)
	end
	kasten(b, 2.2, 0.2, 1.1, 0, 0.1, 0.6, DUNKEL, M.Metal)
end
local function koffer(b: CFrame, z: Zufall)
	local f = wahl({ c(236, 150, 50), c(230, 234, 240), c(92, 120, 160) }, z)
	kasten(b, 2, 1, 1.05, 0, 0.5, 0.66, f, M.SmoothPlastic)
	kasten(b, 1.4, 0.75, 0.9, 0.15, 1.38, 0.6, dunkler(f, 0.2), M.SmoothPlastic, nil, 0.12)
	for _, x in { -0.8, 0.8 } do kasten(b, 0.14, 1.04, 1.09, x, 0.5, 0.66, DUNKEL, M.Metal) end
	kasten(b, 0.5, 0.12, 0.04, 0, 0.7, 1.2, CYAN, M.Neon)
end
local function kristalle(b: CFrame, z: Zufall)
	local f = wahl(KRISTALL, z)
	for i = 1, 4 do
		local h = 1.2 + z() * 0.7
		local n = (i - 2.5) * 0.22
		kasten(b, 0.34, h, 0.34, (i - 2.5) * 0.5, h * 0.42, 0.55 + (z() - 0.5) * 0.4, if i % 2 == 0 then f else heller(f, 0.25), M.Neon, (z() - 0.5) * 0.4, z() * PI, -n)
	end
	kasten(b, 2, 0.4, 1, 0, 0.12, 0.55, c(70, 62, 96), M.Slate)
end
local function pilze(b: CFrame, z: Zufall)
	local f = wahl({ c(90, 255, 190), c(120, 200, 255), c(255, 130, 220) }, z)
	-- ein großer Pilz (sein Hut bekommt eine Hülle) und zwei kleine, die niedrig genug sind, um darüberzulaufen
	for i, h in { 1.2, 0.34, 0.26 } do
		local x, vor, hut = ({ 0, 0.8, -0.75 })[i], ({ 0.6, 0.75, 0.6 })[i], ({ 1.2, 0.66, 0.5 })[i]
		walze(b, h + 0.06, 0.24, x, h / 2 + 0.03, vor, c(226, 222, 206), M.SmoothPlastic) -- reicht bis in den Hut
		walze(b, 0.2, hut, x, h, vor, f, M.Neon)
		walze(b, 0.18, hut * 0.6, x, h + 0.17, vor, dunkler(f, 0.25), M.SmoothPlastic)
	end
end
local function hacke(b: CFrame, _z: Zufall)
	stab((b * CFrame.new(-0.5, 0, 0.44)).Position, (b * CFrame.new(-0.3, 2.4, 0.12)).Position, 0.16, HOLZ, M.Wood)
	kasten(b, 1.5, 0.22, 0.2, -0.3, 2.35, 0.16, STAHL, M.Metal, nil, nil, 0.12)
	walze(b, 0.8, 0.9, 0.8, 0.4, 0.6, ROST, M.CorrodedMetal)
	for i = 0, 2 do kugel(b, 0.42, 0.62 + i * 0.18, 0.86, 0.5 + (i % 2) * 0.2, KRISTALL[1 + i], M.Neon) end
end
local function laterne(b: CFrame, _z: Zufall)
	kasten(b, 0.7, 0.28, 0.7, 0, 0.14, 0.6, DUNKEL, M.Metal) -- höher als jeder Bodenfleck (0,2), sonst flackert es
	kasten(b, 0.46, 0.7, 0.46, 0, 0.5, 0.6, GELB, M.Neon)
	kasten(b, 0.74, 0.14, 0.74, 0, 0.92, 0.6, DUNKEL, M.Metal)
	for _, x in { -0.28, 0.28 } do
		for _, k in { 0.32, 0.88 } do kasten(b, 0.07, 0.8, 0.07, x, 0.5, k, DUNKEL, M.Metal) end
	end
end
local function brocken(b: CFrame, z: Zufall)
	for i = 1, 3 do
		local g = 0.6 + z() * 0.7
		kasten(b, g * 1.2, g, g, (i - 2) * 0.85, g * 0.35, 0.6, c(44, 34, 38), M.Basalt, z() * 0.6, z() * PI, z() * 0.6)
	end
	kasten(b, 1.6, 0.34, 0.16, 0, 0.17, 1.1, GLUT, M.Neon, nil, 0.3)
end
local function feuerschale(b: CFrame, _z: Zufall)
	walze(b, 0.3, 1.1, 0, 0.15, 0.7, STEIN2, M.Slate)
	walze(b, 0.9, 0.4, 0, 0.7, 0.7, STEIN, M.Slate)
	walze(b, 0.34, 1.35, 0, 1.3, 0.7, dunkler(TON2, 0.4), M.Metal)
	walze(b, 0.08, 1.15, 0, 1.49, 0.7, GLUT, M.Neon)
	kasten(b, 0.4, 0.9, 0.4, 0, 1.85, 0.7, c(255, 160, 50), M.Neon, 0.2, 0.7, 0.1)
	kasten(b, 0.26, 0.7, 0.26, 0.2, 1.75, 0.8, GELB, M.Neon, -0.2, 0.2, -0.25)
end
local function amphoren(b: CFrame, z: Zufall)
	for i, g in { 1, 0.75, 0.6 } do
		local x = ({ 0, 0.95, -0.85 })[i]
		local f = wahl({ TON, TON2, c(204, 150, 96) }, z)
		walze(b, 0.9 * g, 0.6 * g, x, 0.45 * g, 0.66, f, M.Sandstone)
		kugel(b, 1.1 * g, x, 0.95 * g, 0.66, f, M.Sandstone)
		walze(b, 0.5 * g, 0.42 * g, x, 1.6 * g, 0.66, f, M.Sandstone)
		walze(b, 0.12 * g, 0.62 * g, x, 1.86 * g, 0.66, dunkler(f, 0.3), M.Sandstone)
		walze(b, 0.14 * g, 1.13 * g, x, 1 * g, 0.66, c(236, 226, 200), M.Sandstone)
	end
end
local function saeulenstumpf(b: CFrame, z: Zufall)
	walze(b, 0.3, 1.35, 0, 0.15, 0.72, STEIN, M.Marble)
	local h = 1 + z() * 1.2
	walze(b, h, 1, 0, 0.3 + h / 2, 0.72, heller(STEIN, 0.25), M.Marble)
	neu("Detail", WALZE, Vector3.new(1.3, 0.85, 0.85), b * CFrame.new(1.35, 0.42, 0.72) * CFrame.Angles(0, 0.35, 0), heller(STEIN, 0.2), M.Marble)
	kugel(b, 0.7, 0.1, 0.3 + h, 0.7, MOOS, M.Grass)
end
local function farn(b: CFrame, z: Zufall)
	for i = 0, 6 do
		local w = i / 7 * PI * 2 + z()
		local l = 1 + z() * 0.4
		local fuss = Vector3.new(0, 0.1, 0.7)
		local spitze = Vector3.new(math.cos(w) * 0.75 * l, 0.8 + z() * 0.7, math.clamp(0.7 + math.sin(w) * 0.6, 0.1, 1.35))
		local a, e = (b * CFrame.new(fuss)).Position, (b * CFrame.new(spitze)).Position
		neu("Farnwedel", nil, Vector3.new(0.34, 0.05, (e - a).Magnitude), CFrame.lookAt((a + e) / 2, e), if i % 2 == 0 then LAUB else GRUEN, M.Grass)
	end
end
local function bambus(b: CFrame, z: Zufall)
	for i = 0, 4 do
		local h = 3 + z() * 2.4
		local x = (i - 2) * 0.42
		local vor = 0.2 + (i % 2) * 0.25 -- dicht an der Wand: braucht keine Hülle (Huelle.luau)
		walze(b, h, 0.22, x, h / 2, vor, c(122, 168, 78), M.SmoothPlastic)
		walze(b, 0.1, 0.28, x, h * 0.45, vor, c(92, 132, 58), M.SmoothPlastic)
		kasten(b, 0.9, 0.05, 0.24, x + 0.3, h * 0.8, vor + 0.1, GRUEN, M.Grass, 0.3, z() * 2, 0.4).Name = "Bambusblatt"
		kasten(b, 0.8, 0.05, 0.22, x - 0.25, h * 0.95, vor + 0.1, LAUB, M.Grass, -0.3, z() * 2, -0.4).Name = "Bambusblatt"
	end
end
local function steinlaterne(b: CFrame, _z: Zufall)
	kasten(b, 1.2, 0.25, 1.2, 0, 0.13, 0.7, STEIN2, M.Granite)
	walze(b, 1.1, 0.5, 0, 0.8, 0.7, STEIN, M.Granite)
	kasten(b, 1.1, 0.2, 1.1, 0, 1.42, 0.7, STEIN, M.Granite)
	kasten(b, 0.62, 0.6, 0.62, 0, 1.82, 0.7, c(255, 220, 150), M.Neon)
	kasten(b, 1.35, 0.22, 1.35, 0, 2.22, 0.7, STEIN2, M.Granite)
	kasten(b, 0.8, 0.24, 0.8, 0, 2.44, 0.7, STEIN2, M.Granite)
	kugel(b, 0.36, 0, 2.68, 0.7, STEIN2, M.Granite)
end
local function bonsai(b: CFrame, z: Zufall)
	kasten(b, 1.5, 0.5, 0.9, 0, 0.9, 0.65, BLAU:Lerp(SCHWARZ, 0.35), M.SmoothPlastic)
	kasten(b, 1.7, 0.65, 1, 0, 0.32, 0.65, HOLZ2, M.WoodPlanks)
	stab((b * CFrame.new(0, 1.1, 0.65)).Position, (b * CFrame.new(0.35, 2, 0.65)).Position, 0.22, HOLZ2, M.Wood)
	local f = wahl({ c(255, 170, 204), LAUB, c(214, 80, 52) }, z)
	kugel(b, 0.95, 0.4, 2.2, 0.68, f, M.Grass)
	kugel(b, 0.7, -0.25, 1.95, 0.7, dunkler(f, 0.12), M.Grass)
end
local function kruege(b: CFrame, z: Zufall)
	amphoren(b, z)
	walze(b, 0.08, 0.5, 0, 1.9, 0.66, dunkler(SAND, 0.5), M.Sand)
end
local function gewuerze(b: CFrame, z: Zufall)
	for i = -1, 1 do
		local f = ({ c(222, 120, 34), c(190, 44, 36), c(226, 186, 52) })[i + 2]
		walze(b, 0.75, 1, i * 1.02, 0.38, 0.66, SAND, M.Carpet)
		walze(b, 0.14, 1.08, i * 1.02, 0.74, 0.66, heller(SAND, 0.25), M.Carpet)
		kugel(b, 0.82, i * 1.02, 0.66 + z() * 0.08, 0.66, f, M.Sand)
	end
end
local function teppiche(b: CFrame, z: Zufall)
	for i = 0, 3 do
		local f = wahl({ c(166, 40, 44), c(40, 86, 130), c(206, 150, 60), c(96, 48, 96) }, z)
		local h = 2.2 + z() * 0.8
		neu("Detail", WALZE, Vector3.new(h, 0.42, 0.42), b * CFrame.new(-0.75 + i * 0.5, h / 2, 0.42) * CFrame.Angles(-0.14, 0, PI / 2), f, M.Leather)
	end
	kasten(b, 1.6, 0.18, 0.9, 0.2, 0.09, 0.85, c(166, 40, 44), M.Leather)
	kasten(b, 1.2, 0.2, 0.6, 0.2, 0.12, 0.85, c(226, 186, 92), M.Leather)
end
local function kaktus(b: CFrame, z: Zufall)
	local h = 2 + z() * 1
	walze(b, h, 0.62, 0, h / 2, 0.7, c(72, 128, 74), M.Grass)
	kugel(b, 0.62, 0, h, 0.7, c(72, 128, 74), M.Grass)
	kasten(b, 0.8, 0.34, 0.34, 0.5, h * 0.45, 0.7, c(80, 138, 82), M.Grass)
	walze(b, 0.9, 0.36, 0.85, h * 0.45 + 0.4, 0.7, c(80, 138, 82), M.Grass)
	kugel(b, 0.3, 0, h + 0.32, 0.7, c(255, 120, 170), M.SmoothPlastic)
	kugel(b, 0.7, -0.6, 0.2, 0.75, c(96, 146, 84), M.Grass)
end
local function schneehaufen(b: CFrame, z: Zufall)
	-- schaut höchstens 0,6 heraus: Man läuft darüber hinweg, es braucht keine Hülle
	kugel(b, 2.3, -0.5, -0.56, 0.45, SCHNEE, M.Snow)
	kugel(b, 1.9, 0.8, -0.45, 0.5, SCHNEE, M.Snow)
	if z() < 0.6 then -- Schaufel, lehnt dicht an der Wand
		stab((b * CFrame.new(0.2, 0.3, 0.12)).Position, (b * CFrame.new(0.45, 3, -0.1)).Position, 0.14, HOLZ, M.Wood)
		kasten(b, 0.8, 0.8, 0.1, 0.15, 0.7, 0.14, ROT, M.Metal, -0.1)
	end
end
local function schneemann(b: CFrame, z: Zufall)
	kugel(b, 1.35, 0, 0.55, 0.7, SCHNEE, M.Snow)
	kugel(b, 1, 0, 1.45, 0.7, SCHNEE, M.Snow)
	kugel(b, 0.74, 0, 2.15, 0.7, SCHNEE, M.Snow)
	for _, x in { -0.14, 0.14 } do kugel(b, 0.12, x, 2.25, 1.04, SCHWARZ, M.SmoothPlastic) end
	kasten(b, 0.12, 0.12, 0.42, 0, 2.12, 1.16, c(240, 130, 40), M.SmoothPlastic)
	walze(b, 0.16, 0.82, 0, 1.86, 0.7, wahl({ ROT, BLAU, GRUEN }, z), M.Leather)
	walze(b, 0.08, 0.95, 0, 2.5, 0.7, DUNKEL, M.Leather)
	walze(b, 0.55, 0.6, 0, 2.8, 0.7, DUNKEL, M.Leather)
end
local function schlitten(b: CFrame, z: Zufall)
	-- lehnt dicht an der Wand: An Häusern und in Hallen bleibt man nicht daran hängen und es braucht keine Hülle
	for _, x in { -0.45, 0.45 } do
		kasten(b, 0.12, 2.8, 0.14, x, 1.4, 0.18, wahl({ ROT, HOLZ2 }, z), M.Wood, -0.07)
	end
	for i = 0, 4 do kasten(b, 1.15, 0.34, 0.08, 0, 0.65 + i * 0.5, 0.33 - i * 0.035, HOLZ, M.WoodPlanks, -0.07) end
	kasten(b, 0.22, 3.4, 0.08, 1, 1.7, 0.17, c(60, 140, 220), M.SmoothPlastic, -0.07)
	kasten(b, 0.22, 3.4, 0.08, 1.3, 1.7, 0.17, c(60, 140, 220), M.SmoothPlastic, -0.07)
end
local function holzstapel(b: CFrame, z: Zufall)
	-- drei Reihen zu drei Scheiten: ein Klotz, also eine Hülle
	for i = 0, 2 do
		for k = -1, 1 do
			liegend(b, 1.2, 0.5, k * 0.52, 0.25 + i * 0.48, 0.65, if (i + k) % 2 == 0 then HOLZ else HOLZ2, M.Wood, PI / 2)
		end
	end
	kasten(b, 1.6, 0.12, 1.24, 0, 1.5, 0.65, SCHNEE, M.Snow, nil, z() * 0.1)
end
local function eisgruppe(b: CFrame, z: Zufall)
	for i = 1, 4 do
		local h = 0.9 + z() * 1.7
		local e = kasten(b, 0.42, h, 0.42, (i - 2.5) * 0.52, h * 0.42, 0.6, if i % 2 == 0 then EIS else heller(EIS, 0.4), M.Ice, (z() - 0.5) * 0.3, z() * PI, (2.5 - i) * 0.24)
		e.Transparency = 0.2
	end
end
local function poller(b: CFrame, z: Zufall)
	walze(b, 0.9, 0.8, -0.6, 0.45, 0.7, DUNKEL, M.Metal)
	walze(b, 0.24, 1.05, -0.6, 1, 0.7, DUNKEL, M.Metal)
	for i = 0, 2 do walze(b, 0.16, 1.05 - i * 0.16, 0.65, 0.13 + i * 0.16, 0.7, c(206, 178, 124), M.Carpet) end
	walze(b, 0.5, 0.36, 0.65, 0.3, 0.7, dunkler(HOLZ2, z() * 0.2), M.Wood)
end
local function fischkisten(b: CFrame, z: Zufall)
	for i = 0, 1 + math.floor(z() * 2) do
		local f = wahl({ BLAU, c(230, 234, 236), c(236, 150, 50) }, z)
		kasten(b, 1.9, 0.6, 1.1, 0, 0.3 + i * 0.64, 0.66, f, M.SmoothPlastic, nil, (z() - 0.5) * 0.12)
		kasten(b, 1.7, 0.1, 0.9, 0, 0.6 + i * 0.64, 0.66, c(220, 238, 246), M.Ice)
	end
	liegend(b, 0.9, 0.24, -0.2, 0.72, 1.28, c(150, 176, 196), M.Metal, 0.2)
end
local function rettungsring(b: CFrame, _z: Zufall)
	kasten(b, 1.7, 2.1, 0.12, 0, 2.1, 0.07, BLAU, M.WoodPlanks)
	for i = 0, 7 do
		local w = i / 8 * PI * 2
		kasten(b, 0.52, 0.3, 0.26, math.cos(w) * 0.6, 2.1 + math.sin(w) * 0.6, 0.24, if i % 2 == 0 then ROT else WEISS, M.SmoothPlastic, nil, nil, w + PI / 2)
	end
	saecke(b, function() return 0.9 end)
end
local function blumenkasten(b: CFrame, z: Zufall)
	kasten(b, 2.8, 0.8, 1, 0, 0.4, 0.62, HOLZ, M.WoodPlanks)
	kasten(b, 2.6, 0.1, 0.8, 0, 0.8, 0.62, c(84, 60, 42), M.Ground)
	for i = 0, 5 do
		local x, h = -1.1 + i * 0.44, 1.1 + z() * 0.5
		kasten(b, 0.08, h - 0.7, 0.08, x, (h + 0.7) / 2, 0.55 + (i % 2) * 0.2, LAUB, M.Grass)
		kugel(b, 0.4, x, h, 0.55 + (i % 2) * 0.2, wahl({ c(255, 120, 170), GELB, WEISS, ROT, c(170, 110, 240) }, z), M.SmoothPlastic)
	end
end
local function klima(b: CFrame, _z: Zufall)
	kasten(b, 2.2, 1.6, 1.1, 0, 1, 0.6, c(222, 226, 230), M.Metal)
	neu("Detail", WALZE, Vector3.new(0.08, 1.2, 1.2), b * CFrame.new(-0.35, 1, 1.17) * CFrame.Angles(0, PI / 2, 0), DUNKEL, M.Metal)
	kasten(b, 1.1, 0.08, 0.06, -0.35, 1, 1.23, STAHL, M.Metal, nil, nil, 0.6)
	kasten(b, 1.1, 0.08, 0.06, -0.35, 1, 1.23, STAHL, M.Metal, nil, nil, -0.97)
	for i = 0, 3 do kasten(b, 0.5, 0.06, 0.05, 0.7, 0.6 + i * 0.26, 1.16, DUNKEL, M.Metal) end
	walze(b, 1.6, 0.16, 0.95, 2.6, 0.2, STAHL, M.Metal)
end
local function liegestuhl(b: CFrame, z: Zufall)
	local f = wahl({ c(240, 120, 60), BLAU, c(90, 190, 120) }, z)
	kasten(b, 2, 0.12, 0.95, 0.2, 0.7, 0.7, f, M.Leather)
	kasten(b, 1.3, 0.12, 0.95, -1.15, 1.15, 0.7, f, M.Leather, nil, nil, -0.8)
	for _, x in { -0.7, 1.1 } do kasten(b, 0.12, 0.7, 0.95, x, 0.35, 0.7, HOLZ, M.Wood) end
end

-- ---------------------------------------------------------------------------------------------------------
-- 2. Leinen über den Köpfen: von a nach b, durchhängend; je Welt andere Anhänger
-- ---------------------------------------------------------------------------------------------------------
type Leine = { d: number, f: Color3, m: Enum.Material, abstand: number, haengt: ((ort: Vector3, richtung: Vector3, i: number, z: Zufall) -> ())? }

local function birne(ort: Vector3, _r: Vector3, _i: number, _z: Zufall)
	neu("Detail", KUGEL, Vector3.new(0.5, 0.5, 0.5), CFrame.new(ort - Vector3.new(0, 0.45, 0)), c(255, 214, 130), M.Neon)
end
local function wimpel(farben: { Color3 }): (Vector3, Vector3, number, Zufall) -> ()
	return function(ort: Vector3, r: Vector3, i: number, _z: Zufall)
		-- ein Dreieck aus zwei Keilen, Spitze nach unten
		local f = farben[1 + i % #farben]
		local flach = Vector3.new(r.X, 0, r.Z).Unit
		local b = CFrame.lookAt(ort - Vector3.new(0, 0.62, 0), ort - Vector3.new(0, 0.62, 0) + flach)
		neu("Detail", KEIL, Vector3.new(0.06, 1.15, 0.5), b * CFrame.new(0, 0, -0.25) * CFrame.Angles(PI, PI, 0), f, M.Leather)
		neu("Detail", KEIL, Vector3.new(0.06, 1.15, 0.5), b * CFrame.new(0, 0, 0.25) * CFrame.Angles(PI, 0, 0), f, M.Leather)
	end
end
local function lampion(ort: Vector3, _r: Vector3, i: number, _z: Zufall)
	local f = if i % 2 == 0 then c(236, 66, 52) else c(255, 176, 92)
	local b = CFrame.new(ort - Vector3.new(0, 1.15, 0))
	neu("Detail", KUGEL, Vector3.new(1.3, 1.3, 1.3), b, f, M.Neon)
	walze(b, 0.16, 0.7, 0, 0.66, 0, DUNKEL, M.Wood)
	walze(b, 0.16, 0.7, 0, -0.66, 0, DUNKEL, M.Wood)
	kasten(b, 0.1, 0.5, 0.1, 0, -0.95, 0, GELB, M.Leather)
end
local function ranke(ort: Vector3, _r: Vector3, i: number, z: Zufall)
	local l = 0.8 + z() * 1.4
	neu("Detail", nil, Vector3.new(0.5, l, 0.16), CFrame.new(ort - Vector3.new(0, l / 2, 0)) * CFrame.Angles(0, z() * PI, 0), if i % 2 == 0 then LAUB else GRUEN, M.Grass)
end
local function zapfen(ort: Vector3, _r: Vector3, _i: number, z: Zufall)
	local l = 0.5 + z() * 1.1
	neu("Detail", nil, Vector3.new(0.16, l, 0.16), CFrame.new(ort - Vector3.new(0, l / 2, 0)) * CFrame.Angles(0, PI / 4, 0), heller(EIS, 0.3), M.Ice)
end
local function tuch(ort: Vector3, r: Vector3, i: number, _z: Zufall)
	local flach = Vector3.new(r.X, 0, r.Z).Unit
	local b = CFrame.lookAt(ort - Vector3.new(0, 0.95, 0), ort - Vector3.new(0, 0.95, 0) + flach)
	kasten(b, 0.06, 1.7, 1.5, 0, 0, 0, ({ c(166, 40, 44), c(40, 110, 140), c(222, 170, 70), c(232, 222, 200) })[1 + i % 4], M.Leather, 0, 0, 0.05)
end
local function neonschild(ort: Vector3, r: Vector3, i: number, _z: Zufall)
	local flach = Vector3.new(r.X, 0, r.Z).Unit
	local b = CFrame.lookAt(ort - Vector3.new(0, 1, 0), ort - Vector3.new(0, 1, 0) + flach)
	local f = if i % 2 == 0 then PINK else CYAN
	kasten(b, 0.16, 1.5, 1.7, 0, 0, 0, c(24, 18, 46), M.SmoothPlastic)
	-- drei Krallenhiebe aus Licht, von beiden Seiten zu sehen
	for k = -1, 1 do
		local l = 1.25 - math.abs(k) * 0.2
		neu("Detail", KEIL, Vector3.new(0.2, 0.26, l), b * CFrame.new(0, 0.04 - k * 0.04, k * 0.42) * CFrame.Angles(PI / 2 + 0.32, 0, 0), if k == 0 then heller(f, 0.4) else f, M.Neon)
	end
end
local function warnlampe(ort: Vector3, _r: Vector3, i: number, _z: Zufall)
	neu("Detail", nil, Vector3.new(0.44, 0.34, 0.44), CFrame.new(ort - Vector3.new(0, 0.2, 0)), DUNKEL, M.Metal)
	neu("Detail", KUGEL, Vector3.new(0.42, 0.42, 0.42), CFrame.new(ort - Vector3.new(0, 0.5, 0)), if i % 2 == 0 then CYAN else c(255, 120, 60), M.Neon)
end
local function kettenlicht(ort: Vector3, _r: Vector3, _i: number, _z: Zufall)
	kasten(CFrame.new(ort), 0.12, 0.7, 0.12, 0, -0.35, 0, DUNKEL, M.Metal)
	kasten(CFrame.new(ort), 0.7, 0.9, 0.7, 0, -1.1, 0, GLUT, M.Neon)
	kasten(CFrame.new(ort), 0.86, 0.14, 0.86, 0, -0.62, 0, DUNKEL, M.Metal)
	kasten(CFrame.new(ort), 0.86, 0.14, 0.86, 0, -1.6, 0, DUNKEL, M.Metal)
end
local function kristallleuchte(ort: Vector3, _r: Vector3, i: number, z: Zufall)
	local l = 0.9 + z() * 0.7
	neu("Detail", nil, Vector3.new(0.34, l, 0.34), CFrame.new(ort - Vector3.new(0, l / 2 + 0.1, 0)) * CFrame.Angles(0, z() * PI, 0.1), KRISTALL[1 + i % 3], M.Neon)
end

local LEINEN: { [string]: { Leine } } = {
	hall = { { d = 0.14, f = GUMMI, m = M.Rubber, abstand = 3.4, haengt = birne }, { d = 0.2, f = GUMMI, m = M.Rubber, abstand = 0 } },
	neon = { { d = 0.14, f = GUMMI, m = M.Rubber, abstand = 5, haengt = neonschild }, { d = 0.16, f = PINK, m = M.Neon, abstand = 0 }, { d = 0.16, f = CYAN, m = M.Neon, abstand = 0 } },
	temple = { { d = 0.3, f = c(92, 82, 48), m = M.Wood, abstand = 1.5, haengt = ranke }, { d = 0.12, f = c(206, 178, 124), m = M.Carpet, abstand = 1.7, haengt = wimpel({ c(214, 82, 52), c(236, 190, 70), c(232, 226, 206) }) } },
	moon = { { d = 0.18, f = c(210, 216, 226), m = M.SmoothPlastic, abstand = 4, haengt = warnlampe } },
	ice = { { d = 0.16, f = c(120, 96, 72), m = M.Carpet, abstand = 1.1, haengt = zapfen }, { d = 0.12, f = c(120, 96, 72), m = M.Carpet, abstand = 1.7, haengt = wimpel({ ROT, WEISS, BLAU }) } },
	desert = { { d = 0.12, f = c(150, 118, 80), m = M.Carpet, abstand = 2, haengt = tuch }, { d = 0.12, f = c(150, 118, 80), m = M.Carpet, abstand = 3.4, haengt = birne } },
	lava = { { d = 0.26, f = DUNKEL, m = M.Metal, abstand = 5.5, haengt = kettenlicht }, { d = 0.3, f = DUNKEL, m = M.Metal, abstand = 0 } },
	port = { { d = 0.14, f = GUMMI, m = M.Rubber, abstand = 3.4, haengt = birne }, { d = 0.12, f = WEISS, m = M.Leather, abstand = 1.7, haengt = wimpel({ ROT, WEISS, BLAU, GELB }) } },
	sakura = { { d = 0.12, f = DUNKEL, m = M.Leather, abstand = 5, haengt = lampion } },
	cave = { { d = 0.2, f = c(96, 74, 52), m = M.Wood, abstand = 4.5, haengt = kristallleuchte }, { d = 0.12, f = c(96, 74, 52), m = M.Carpet, abstand = 3.6, haengt = birne } },
	roof = { { d = 0.12, f = GUMMI, m = M.Rubber, abstand = 2.6, haengt = birne }, { d = 0.12, f = WEISS, m = M.Leather, abstand = 2, haengt = tuch } },
	zmb = { { d = 0.2, f = GUMMI, m = M.Rubber, abstand = 0 } },
}

-- ---------------------------------------------------------------------------------------------------------
-- 3. Aufbauten auf hohen Dächern (niemand kommt dort hinauf). b: Mitte der Oberkante; g: Platz in Studs (3 … 9)
-- ---------------------------------------------------------------------------------------------------------
type Dach = (b: CFrame, g: number, z: Zufall) -> ()
local function luefter(b: CFrame, g: number, _z: Zufall)
	local s = math.min(g * 0.55, 3)
	kasten(b, s, 1.1, s, 0, 0.55, 0, c(168, 176, 186), M.Metal)
	walze(b, 0.16, s * 0.85, 0, 1.16, 0, DUNKEL, M.Metal)
	local rad = Instance.new("Model")
	rad.Name = "Luefterrad"
	rad:SetAttribute("Leben", "dreh")
	for i = 0, 1 do
		neu("Fluegel", nil, Vector3.new(s * 0.8, 0.08, 0.34), b * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, i * PI / 2, 0), STAHL, M.Metal, rad)
	end
	rad.Parent = ziel
	local rohr = walze(b, 1.5, 0.7, s * 0.8, 0.75, s * 0.3, STAHL, M.Metal)
	walze(b, 0.18, 1, s * 0.8, 1.56, s * 0.3, DUNKEL, M.Metal)
	dampf(rohr, c(210, 216, 224))
end
local function tank(b: CFrame, g: number, _z: Zufall)
	local s = math.min(g * 0.6, 3.6)
	for _, x in { -1, 1 } do
		for _, k in { -1, 1 } do kasten(b, 0.24, 1.6, 0.24, x * s * 0.32, 0.8, k * s * 0.32, DUNKEL, M.Metal) end
	end
	walze(b, s * 0.8, s, 0, 1.6 + s * 0.4, 0, HOLZ, M.WoodPlanks)
	for i = 0, 1 do walze(b, 0.12, s + 0.1, 0, 1.9 + i * s * 0.5, 0, DUNKEL, M.Metal) end
	walze(b, 0.3, s + 0.3, 0, 1.75 + s * 0.8, 0, DUNKEL, M.Metal)
	walze(b, 0.5, s * 0.6, 0, 2.1 + s * 0.8, 0, DUNKEL, M.Metal)
end
local function schuessel(b: CFrame, g: number, z: Zufall)
	local s = math.min(g * 0.5, 2.8)
	walze(b, 1.6, 0.3, 0, 0.8, 0, STAHL, M.Metal)
	local r = b * CFrame.new(0, 1.9, 0) * CFrame.Angles(0, z() * PI * 2, 0) * CFrame.Angles(-0.7, 0, 0)
	neu("Detail", WALZE, Vector3.new(0.2, s, s), r * CFrame.Angles(0, PI / 2, 0), c(232, 236, 242), M.SmoothPlastic)
	kasten(r, 0.1, 0.1, s * 0.5, 0, 0, -s * 0.25, STAHL, M.Metal)
	kugel(r, 0.34, 0, 0, -s * 0.5, ROT, M.Neon)
end
local function mast(b: CFrame, _g: number, z: Zufall)
	local h = 5 + z() * 3
	walze(b, h, 0.24, 0, h / 2, 0, STAHL, M.Metal)
	for i = 1, 3 do kasten(b, 1.8 - i * 0.4, 0.1, 0.1, 0, h * (0.5 + i * 0.14), 0, STAHL, M.Metal, nil, i * 0.5) end
	kugel(b, 0.5, 0, h + 0.2, 0, ROT, M.Neon)
end
local function fahne(farbe: () -> Color3): Dach
	return function(b: CFrame, _g: number, z: Zufall)
		local h = 5.5 + z() * 2
		walze(b, h, 0.24, 0, h / 2, 0, c(206, 196, 176), M.Wood)
		kugel(b, 0.46, 0, h + 0.1, 0, GELB, M.Metal)
		local m = Instance.new("Model")
		m.Name = "Fahne"
		m:SetAttribute("Leben", "fahne")
		local f = farbe()
		local dreh = b * CFrame.Angles(0, z() * PI * 2, 0)
		for i = 0, 3 do
			neu("Bahn" .. i, nil, Vector3.new(0.86, 1.9, 0.08), dreh * CFrame.new(0.52 + i * 0.84, h - 1.1, 0), if i % 2 == 0 then f else heller(f, 0.12), M.Leather, m)
		end
		m.Parent = ziel
	end
end
local function solar(b: CFrame, g: number, _z: Zufall)
	local s = math.min(g * 0.7, 4)
	for i = -1, 1, 2 do
		kasten(b, s, 0.12, 1.5, 0, 0.9, i * 0.95, c(30, 62, 130), M.Glass, 0.5)
		kasten(b, s + 0.12, 0.08, 1.6, 0, 0.84, i * 0.95, STAHL, M.Metal, 0.5)
		for _, x in { -0.4, 0.4 } do kasten(b, 0.12, 0.9, 0.12, x * s, 0.4, i * 0.95, DUNKEL, M.Metal) end
	end
end
local function garten(b: CFrame, g: number, z: Zufall)
	local s = math.min(g * 0.7, 5)
	kasten(b, s, 0.6, s * 0.6, 0, 0.3, 0, HOLZ, M.WoodPlanks)
	for _ = 1, 4 do kugel(b, 1 + z() * 0.9, (z() - 0.5) * s * 0.7, 0.9, (z() - 0.5) * s * 0.3, if z() < 0.5 then LAUB else GRUEN, M.Grass) end
	walze(b, 2.6, 0.3, 0, 1.6, 0, HOLZ2, M.Wood)
	kugel(b, 2.3, 0, 3.4, 0, GRUEN, M.Grass)
	kugel(b, 1.5, 0.8, 2.9, 0.3, LAUB, M.Grass)
end
local function kristallkrone(b: CFrame, g: number, z: Zufall)
	for i = 1, 5 do
		local h = 1.4 + z() * 2.6
		local w = i / 5 * PI * 2
		local r = math.min(g * 0.2, 1.2)
		kasten(b, 0.6, h, 0.6, math.cos(w) * r, h * 0.4, math.sin(w) * r, KRISTALL[1 + i % 3], M.Neon, math.sin(w) * 0.35, z() * PI, -math.cos(w) * 0.35)
	end
end
local function schale(b: CFrame, _g: number, _z: Zufall)
	walze(b, 0.7, 0.7, 0, 0.35, 0, STEIN2, M.Slate)
	walze(b, 0.5, 2.2, 0, 0.95, 0, DUNKEL, M.Metal)
	walze(b, 0.1, 1.9, 0, 1.23, 0, GLUT, M.Neon)
	local f = Instance.new("Model")
	f.Name = "Flamme"
	f:SetAttribute("Leben", "flamme")
	neu("F1", nil, Vector3.new(0.8, 1.6, 0.8), b * CFrame.new(0, 1.9, 0) * CFrame.Angles(0, 0.4, 0), c(255, 140, 40), M.Neon, f)
	neu("F2", nil, Vector3.new(0.5, 1.2, 0.5), b * CFrame.new(0.4, 1.7, 0.2) * CFrame.Angles(0, 1, -0.2), GELB, M.Neon, f)
	neu("F3", nil, Vector3.new(0.5, 1, 0.5), b * CFrame.new(-0.4, 1.6, -0.2) * CFrame.Angles(0, 0.2, 0.2), c(255, 180, 60), M.Neon, f)
	f.Parent = ziel
	dampf(f:FindFirstChild("F1") :: Part, c(90, 84, 84), 0.7)
end
local function nest(b: CFrame, _g: number, z: Zufall)
	for i = 0, 6 do kasten(b, 1.7, 0.16, 0.16, 0, 0.2 + (i % 3) * 0.12, 0, if i % 2 == 0 then HOLZ else HOLZ2, M.Wood, 0, i * 0.45, (z() - 0.5) * 0.3) end
	for i = 0, 2 do kugel(b, 0.46, math.cos(i * 2.1) * 0.35, 0.62, math.sin(i * 2.1) * 0.35, c(236, 230, 210), M.SmoothPlastic) end
end
local function schneekappe(b: CFrame, g: number, z: Zufall)
	for i = 0, 2 do kugel(b, math.min(g * 0.5, 2.6) * (1 - i * 0.18), (z() - 0.5) * g * 0.4, -0.2, (z() - 0.5) * g * 0.4, SCHNEE, M.Snow) end
	mast(b, g, z)
end
local function schirm(b: CFrame, _g: number, z: Zufall)
	local f = wahl({ ROT, c(240, 150, 50), c(60, 150, 170) }, z)
	walze(b, 3, 0.2, 0, 1.5, 0, HOLZ2, M.Wood)
	for i = 0, 2 do walze(b, 0.18, 3.6 - i * 1.1, 0, 2.9 + i * 0.2, 0, if i % 2 == 0 then f else c(244, 238, 226), M.Leather) end
end

-- ---------------------------------------------------------------------------------------------------------
-- 4. Das Stadion rund um die Mauer: kleine Zuschauer-Roboter (hüpfen, machen die Welle, jubeln bei Abschüssen), Tribünen, Tafeln, Masten
-- ---------------------------------------------------------------------------------------------------------
local FAN = { c(236, 176, 60), c(96, 180, 232), c(232, 104, 92), c(126, 200, 120), c(196, 140, 226), c(226, 230, 236), c(240, 150, 190) }
local function fan(b: CFrame, z: Zufall, team: Color3?, wink: boolean)
	local m = Instance.new("Model")
	m.Name = "Zuschauer"
	m:SetAttribute("Leben", "fan")
	local f = if team and z() < 0.7 then team:Lerp(WEISS, z() * 0.25) else wahl(FAN, z)
	local g = 1.1 + z() * 0.35
	local function t(n: string, form: Enum.PartType?, sx: number, sy: number, sz: number, x: number, y: number, zz: number, farbe: Color3, mat: Enum.Material, rz: number?)
		neu(n, form, Vector3.new(sx, sy, sz) * g, b * CFrame.new(x * g, y * g, zz * g) * CFrame.Angles(0, 0, rz or 0), farbe, mat, m)
	end
	t("Leib", nil, 1.1, 1.1, 0.8, 0, 0.75, 0, f, M.SmoothPlastic)
	t("Kopf", nil, 0.95, 0.75, 0.8, 0, 1.75, 0, heller(f, 0.2), M.SmoothPlastic)
	t("Augen", nil, 0.7, 0.22, 0.06, 0, 1.8, 0.42, if z() < 0.5 then CYAN else GELB, M.Neon)
	t("ArmL", nil, 0.24, 1, 0.26, -0.82, 1.5, 0, dunkler(f, 0.35), M.SmoothPlastic, 0.45)
	t("ArmR", nil, 0.24, 1, 0.26, 0.82, 1.5, 0, dunkler(f, 0.35), M.SmoothPlastic, -0.45)
	if wink then -- ein Fähnchen in der Hand
		t("Stock", nil, 0.1, 1.9, 0.1, 1.05, 2.5, 0, c(214, 204, 184), M.Wood)
		t("Tuch", nil, 1.1, 0.75, 0.06, 1.6, 3, 0, team or akzent, M.Leather)
	end
	m.Parent = ziel
end

local TRIBUENE: { [string]: { any } } = {
	hall = { c(86, 92, 108), M.Metal }, neon = { c(44, 36, 78), M.Metal }, moon = { c(196, 202, 212), M.Metal }, port = { c(120, 134, 150), M.Metal }, roof = { c(196, 186, 172), M.Concrete },
	temple = { c(204, 190, 152), M.Sandstone }, desert = { c(212, 168, 110), M.Sandstone }, ice = { c(176, 206, 226), M.Ice }, sakura = { c(150, 96, 66), M.WoodPlanks },
	cave = { c(86, 74, 112), M.Slate }, lava = { c(72, 54, 54), M.Basalt }, zmb = { c(92, 92, 88), M.Concrete },
}
-- Tribüne hinter der Mauer. b: Mauermitte am Boden, +Z zeigt ins Feld (die Mauer ist 14,8 hoch und 3 dick)
local function tribuene(b: CFrame, welt: string, lang: number, farbe: Color3, z: Zufall, hoechst: number): number
	local st = TRIBUENE[welt] or TRIBUENE.hall
	local f: Color3, mat: Enum.Material = st[1], st[2]
	for i = 0, 1 do
		local oben = 16.4 + i * 2.2
		kasten(b, lang, oben, 3.4, 0, oben / 2, -3.6 - i * 3.3, if i == 0 then f else dunkler(f, 0.12), mat)
		kasten(b, lang, 0.18, 0.18, 0, oben + 0.02, -1.98 - i * 3.3, farbe, M.Neon)
	end
	kasten(b, lang + 1, 24, 0.8, 0, 12, -9, dunkler(f, 0.3), mat)
	-- Dach: vorn höher, mit Leuchtkante; getragen von drei Stützen
	kasten(b, lang + 2, 0.5, 9.4, 0, 25.6, -5, dunkler(f, 0.42), mat, -0.13)
	kasten(b, lang + 2, 0.4, 0.3, 0, 26.2, -0.3, farbe, M.Neon)
	for _, x in { -0.46, 0, 0.46 } do kasten(b, 0.5, 9, 0.5, x * lang, 21.4, -5.6, dunkler(f, 0.5), M.Metal) end
	-- Banner an der Rückwand
	for _, x in { -0.3, 0, 0.3 } do kasten(b, lang * 0.2, 2.6, 0.1, x * lang, 22, -8.55, if x == 0 then farbe else dunkler(farbe, 0.35), M.Leather) end
	local n = math.floor((lang - 1.5) / 3)
	local da = 0
	for i = 0, 1 do
		for k = 1, n do
			if z() < 0.9 and da < hoechst then
				fan(b * CFrame.new((k - (n + 1) / 2) * 3 + (i - 0.5) * 1.5, 16.4 + i * 2.2, -3.5 - i * 3.3 + (z() - 0.5) * 0.6) * CFrame.Angles(0, (z() - 0.5) * 0.4, 0), z, farbe, da % 5 == 2)
				da += 1
			end
		end
	end
	return da
end

-- Große Anzeigetafel über der Mauer. Die Schrift kommt vom Rechner des Spielers (client/Leben.luau)
local function tafel(b: CFrame, welt: string, farbe: Color3)
	local st = TRIBUENE[welt] or TRIBUENE.hall
	for _, x in { -6, 6 } do kasten(b, 1, 24, 1, x, 12, -2.4, dunkler(st[1], 0.35), M.Metal) end
	kasten(b, 19, 10.6, 1.2, 0, 24.4, -2.4, dunkler(st[1], 0.5), M.Metal)
	kasten(b * CFrame.Angles(0, PI, 0), 17.6, 9.2, 0.2, 0, 24.4, 1.72, c(12, 14, 26), M.SmoothPlastic).Name = "Leinwand"
	for _, y in { -4.95, 4.95 } do kasten(b, 18.4, 0.3, 0.3, 0, 24.4 + y, -1.7, farbe, M.Neon) end
	for _, x in { -9.1, 9.1 } do kasten(b, 0.3, 10.1, 0.3, x, 24.4, -1.7, farbe, M.Neon) end
	for _, x in { -7, 0, 7 } do walze(b, 0.9, 1.1, x, 30.1, -2.4, DUNKEL, M.Metal) end
end

-- Masten in den Ecken, außerhalb der Mauer. b: am Boden, +Z zeigt zur Kartenmitte
local function eckmast(b: CFrame, welt: string, farbe: Color3, nacht: boolean, z: Zufall)
	if welt == "temple" or welt == "desert" or welt == "lava" then
		-- Obelisk mit Feuerschale
		local st = TRIBUENE[welt]
		kasten(b, 6, 2, 6, 0, 1, 0, dunkler(st[1], 0.25), st[2])
		kasten(b, 4.6, 15, 4.6, 0, 9.5, 0, st[1], st[2])
		kasten(b, 3.8, 6, 3.8, 0, 20, 0, heller(st[1], 0.08), st[2])
		for _, y in { 6, 11, 16 } do kasten(b, 4.7, 0.35, 4.7, 0, y, 0, farbe, M.Neon) end
		walze(b, 1.2, 6.4, 0, 23.6, 0, DUNKEL, M.Metal)
		walze(b, 0.2, 5.6, 0, 24.25, 0, GLUT, M.Neon)
		local fl = Instance.new("Model")
		fl.Name = "Flamme"
		fl:SetAttribute("Leben", "flamme")
		neu("F1", nil, Vector3.new(2.4, 4.6, 2.4), b * CFrame.new(0, 26.4, 0), c(255, 130, 36), M.Neon, fl)
		neu("F2", nil, Vector3.new(1.6, 3.4, 1.6), b * CFrame.new(1.2, 25.8, 0.6) * CFrame.Angles(0, 1, -0.2), GELB, M.Neon, fl)
		neu("F3", nil, Vector3.new(1.6, 3, 1.6), b * CFrame.new(-1.2, 25.6, -0.6) * CFrame.Angles(0, 0.2, 0.2), c(255, 180, 60), M.Neon, fl)
		fl.Parent = ziel
	elseif welt == "cave" then
		for i = 1, 6 do
			local h = 12 + z() * 14
			local w = i / 6 * PI * 2
			kasten(b, 2.2, h, 2.2, math.cos(w) * 2.6, h * 0.42, math.sin(w) * 2.6, KRISTALL[1 + i % 3], if i % 2 == 0 then M.Neon else M.Glass, math.sin(w) * 0.22, z() * PI, -math.cos(w) * 0.22)
		end
		kasten(b, 9, 3, 9, 0, 0.6, 0, c(70, 62, 96), M.Slate)
	elseif welt == "sakura" then
		-- Laternenmast mit geschwungenem Balken
		walze(b, 24, 1.3, 0, 12, 0, ROT, M.Wood)
		walze(b, 2, 2.4, 0, 1, 0, STEIN2, M.Granite)
		kasten(b, 11, 0.9, 1.3, 0, 22.4, 0, ROT, M.Wood)
		for _, s in { -1, 1 } do
			kasten(b, 3, 0.8, 1.5, s * 6, 22.9, 0, dunkler(ROT, 0.35), M.Wood, nil, nil, s * 0.3)
			local o = b * CFrame.new(s * 4.2, 18.9, 0)
			kasten(o, 0.16, 1.6, 0.16, 0, 2.6, 0, DUNKEL, M.Metal)
			kugel(o, 3, 0, 0, 0, if s < 0 then c(236, 66, 52) else c(255, 176, 92), M.Neon)
			walze(o, 0.4, 1.6, 0, 1.45, 0, DUNKEL, M.Wood)
			walze(o, 0.4, 1.6, 0, -1.45, 0, DUNKEL, M.Wood)
		end
	else
		-- Flutlicht: Gittermast mit acht Strahlern
		for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do kasten(b, 0.35, 28, 0.35, s[1] * 1.1, 14, s[2] * 1.1, STAHL, M.Metal, -s[2] * 0.03, nil, s[1] * 0.03) end
		for i = 0, 5 do kasten(b, 3, 0.25, 0.25, 0, 3 + i * 4.4, 1.1, STAHL, M.Metal, nil, nil, if i % 2 == 0 then 0.9 else -0.9) end
		local kopf = b * CFrame.new(0, 30, 0.4) * CFrame.Angles(0.42, 0, 0)
		kasten(kopf, 9, 4.6, 0.6, 0, 0, 0, DUNKEL, M.Metal)
		for i = 0, 3 do
			for k = 0, 1 do
				kasten(kopf, 1.7, 1.7, 0.3, -3.2 + i * 2.15, -1.05 + k * 2.1, 0.42, if nacht then c(255, 250, 232) else c(226, 232, 238), if nacht then M.Neon else M.Glass)
			end
		end
		kasten(kopf, 9.2, 0.25, 0.3, 0, 2.5, 0.3, farbe, M.Neon)
		if nacht then
			-- ein sichtbarer Lichtkegel, der zum Feld hin ausläuft
			local halter = kasten(kopf, 0.4, 0.4, 0.4, 0, 0, 0.6, DUNKEL, M.Metal)
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a1.Position = Vector3.new(0, -4, 46)
			a0.Parent, a1.Parent = halter, halter
			local s = Instance.new("Beam")
			s.Name = "Lichtkegel"
			s.Attachment0, s.Attachment1 = a0, a1
			s.Width0, s.Width1 = 7, 30
			s.FaceCamera = true
			s.Segments = 1
			s.LightEmission = 1
			s.LightInfluence = 0
			s.Color = ColorSequence.new(c(255, 246, 224))
			s.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.82), NumberSequenceKeypoint.new(0.5, 0.94), NumberSequenceKeypoint.new(1, 1) })
			s.Parent = halter
		end
	end
end

-- ---------------------------------------------------------------------------------------------------------
-- 5. Fliegendes: Leib und zwei Flügel (Vogel, Fledermaus) oder Leib und Lichter (Drohne)
-- ---------------------------------------------------------------------------------------------------------
local FLUG: { [string]: any } = {
	hall = { art = "drohne", f = c(70, 78, 92), licht = c(255, 90, 70), zahl = 4 },
	neon = { art = "drohne", f = c(40, 32, 70), licht = PINK, zahl = 6 },
	moon = { art = "drohne", f = c(230, 234, 242), licht = CYAN, zahl = 4 },
	temple = { art = "vogel", f = c(40, 150, 120), g = 0.8, zahl = 6 },
	sakura = { art = "vogel", f = c(244, 244, 240), g = 1.1, zahl = 6 },
	desert = { art = "vogel", f = c(74, 56, 46), g = 1.5, zahl = 4 },
	port = { art = "vogel", f = c(242, 244, 246), g = 1, zahl = 7 },
	roof = { art = "vogel", f = c(130, 138, 154), g = 0.8, zahl = 8 },
	ice = { art = "vogel", f = c(60, 66, 80), g = 1, zahl = 4 },
	cave = { art = "vogel", f = c(60, 44, 84), g = 0.8, zahl = 7 },
	lava = { art = "vogel", f = c(255, 110, 40), g = 0.9, zahl = 5, glut = true },
	zmb = { art = "vogel", f = c(30, 32, 36), g = 1, zahl = 6 },
}
local function flieger(w: any, i: number, W: number, H: number, z: Zufall)
	local m = Instance.new("Model")
	m.Name = "Flieger"
	m:SetAttribute("Leben", w.art)
	-- Bahn: Ellipse über der Karte (Mitte, Halbmesser, Höhe, Tempo, Startwinkel) – liest client/Leben.luau
	m:SetAttribute("BahnX", (z() - 0.5) * W * 0.4)
	m:SetAttribute("BahnZ", (z() - 0.5) * H * 0.4)
	m:SetAttribute("BahnR", math.min(W, H) * (0.18 + z() * 0.22))
	m:SetAttribute("BahnS", 0.6 + z() * 0.5)
	m:SetAttribute("BahnY", 21 + z() * 14)
	m:SetAttribute("BahnT", (if z() < 0.5 then -1 else 1) * (0.16 + z() * 0.12))
	m:SetAttribute("BahnW", i * 0.7 + z() * 2)
	local b = CFrame.new((z() - 0.5) * W * 0.6, 24 + z() * 8, (z() - 0.5) * H * 0.6)
	local mat = if w.glut then M.Neon else M.SmoothPlastic
	if w.art == "vogel" then
		local g: number = w.g
		neu("Leib", nil, Vector3.new(0.5, 0.45, 1.5) * g, b, w.f, mat, m)
		neu("FluegelL", nil, Vector3.new(1.7, 0.08, 0.8) * g, b * CFrame.new(-1.05 * g, 0.1, 0), dunkler(w.f, 0.18), mat, m)
		neu("FluegelR", nil, Vector3.new(1.7, 0.08, 0.8) * g, b * CFrame.new(1.05 * g, 0.1, 0), dunkler(w.f, 0.18), mat, m)
	else
		neu("Leib", nil, Vector3.new(1.3, 0.4, 1.3), b, w.f, M.Metal, m)
		neu("FluegelL", nil, Vector3.new(3, 0.12, 0.2), b * CFrame.Angles(0, PI / 4, 0), DUNKEL, M.Metal, m)
		neu("FluegelR", nil, Vector3.new(3, 0.12, 0.2), b * CFrame.Angles(0, -PI / 4, 0), DUNKEL, M.Metal, m)
		neu("Licht", nil, Vector3.new(0.6, 0.22, 0.6), b * CFrame.new(0, -0.3, 0), w.licht, M.Neon, m)
	end
	m.Parent = ziel
end

-- ---------- Was gehört in welche Welt ----------
local bunt = 0
local FAHNEN = { ROT, BLAU, GELB, GRUEN }
local bunteFahne = fahne(function(): Color3
	bunt += 1
	return FAHNEN[1 + bunt % #FAHNEN]
end)
local FUSS: { [string]: { Bau } } = {
	hall = { reifen, paletten, flaschen, trommel, saecke, loescher, werkzeugwagen, schaltkasten },
	neon = { automat, schaltkasten, sitzwuerfel, saecke, trommel, automat },
	moon = { sauerstoff, koffer, schaltkasten, koffer, flaschen },
	cave = { kristalle, pilze, hacke, laterne, pilze, kristalle },
	lava = { brocken, feuerschale, brocken, laterne, hacke },
	temple = { amphoren, saeulenstumpf, feuerschale, farn, farn, amphoren },
	sakura = { bambus, steinlaterne, bonsai, bambus, paletten, farn },
	desert = { kruege, gewuerze, teppiche, kaktus, kaktus, laterne },
	ice = { schneehaufen, schneemann, schlitten, holzstapel, eisgruppe, schneehaufen },
	port = { poller, fischkisten, rettungsring, paletten, trommel, saecke },
	roof = { blumenkasten, klima, liegestuhl, blumenkasten, bonsai, klima },
	zmb = { saecke, reifen, paletten, brocken },
}
-- In den offenen Hallen steht nur, was in ein Haus gehört
local INNEN: { [string]: { Bau } } = {
	hall = { werkzeugwagen, reifen, schaltkasten, paletten }, neon = { automat, sitzwuerfel, automat, schaltkasten }, moon = { sauerstoff, schaltkasten, koffer, flaschen },
	cave = { hacke, kristalle, laterne, pilze }, lava = { hacke, feuerschale, laterne, brocken }, temple = { amphoren, saeulenstumpf, feuerschale, amphoren },
	ice = { holzstapel, schlitten, holzstapel, saecke }, desert = { kruege, teppiche, gewuerze, laterne }, port = { fischkisten, rettungsring, trommel, paletten },
	roof = { liegestuhl, bonsai, blumenkasten, klima }, zmb = { saecke, paletten, reifen, trommel },
}
local DACH: { [string]: { Dach } } = {
	hall = { luefter, tank, mast, luefter }, neon = { luefter, mast, schuessel }, moon = { schuessel, solar, mast }, cave = { kristallkrone, kristallkrone, schale },
	lava = { schale, schale, kristallkrone }, temple = { schale, nest, bunteFahne, garten }, sakura = { garten, bunteFahne, nest }, desert = { bunteFahne, schirm, nest, schirm },
	ice = { schneekappe, bunteFahne, schneekappe }, port = { luefter, mast, bunteFahne, schuessel }, roof = { garten, solar, tank, luefter }, zmb = { nest, mast },
}

-- Bauteile eines Dings begrenzen den Platz: höchstens so viele Teile je Karte (Leinen, Fuß, Dach zusammen)
DT.MAX = 600
DT.MAX_GROSS = 770
DT.MAX_FELD = 420 -- Raketenfeld
DT.FANS_GROSS = 138 -- so viele Zuschauer sitzen höchstens auf großen Karten (jeder hat neun Teile)

-- Alles aufbauen. deko: Zierde-Modell der Karte, m: Karte mit Teilen, welt: Name der Kartenwelt, team: Farben { links, rechts }
-- Alter Wandschmuck, der einem neuen Bild (Fassade) weicht
DT.WEICHT = {
	Fenster = true, Fensterrahmen = true, Papierwand = true, Papiergitter = true, Werbetafel = true, Tafelrahmen = true, Tafelschrift = true,
	Eisplatte = true, Wandteppich = true, Glutriss = true, Wandkristall = true, Farbfeld = true,
}

-- Wo jetzt ein Bild hängt, verschwindet der alte Schmuck dahinter – sonst schaute ein halbes Fenster oder eine halbe Tafel daneben heraus.
-- Verschwindet ein großes Stück (Tafel), geht auch mit, was darauf sitzt (Schrift, Gitter). Gibt die Zahl der entfernten Teile zurück.
function DT.dahinterWeg(ziel: Instance): number
	local offen: { BasePart } = {}
	for _, t in ziel:GetChildren() do
		if DT.WEICHT[t.Name] and t:IsA("BasePart") then table.insert(offen, t) end
	end
	local flaechen: { { b: CFrame, breit: number, von: number, bis: number } } = {}
	for _, s in FA.stellen do table.insert(flaechen, { b = s.b, breit = s.breit, von = s.von, bis = s.bis }) end
	local weg = 0
	for _ = 1, 2 do
		local neue = {}
		for i = #offen, 1, -1 do
			local t = offen[i]
			for _, s in flaechen do
				local ort = s.b:PointToObjectSpace(t.Position)
				if math.abs(ort.Z) > 0.5 then continue end
				local r, u, v = s.b:VectorToObjectSpace(t.CFrame.RightVector), s.b:VectorToObjectSpace(t.CFrame.UpVector), s.b:VectorToObjectSpace(t.CFrame.LookVector)
				local hx = (math.abs(r.X) * t.Size.X + math.abs(u.X) * t.Size.Y + math.abs(v.X) * t.Size.Z) / 2
				local hy = (math.abs(r.Y) * t.Size.X + math.abs(u.Y) * t.Size.Y + math.abs(v.Y) * t.Size.Z) / 2
				local x, y = ort.X, ort.Y
				if math.abs(x) < s.breit / 2 + hx - 0.1 and y + hy > s.von + 0.1 and y - hy < s.bis - 0.1 then
					table.insert(neue, { b = s.b * CFrame.new(x, 0, 0), breit = hx * 2, von = y - hy, bis = y + hy })
					table.remove(offen, i)
					t:Destroy()
					weg += 1
					break
				end
			end
		end
		flaechen = neue
	end
	return weg
end

function DT.bauen(deko: Instance, m: any, welt: string, nacht: boolean, akz: Color3, z: Zufall, team: { Color3 })
	bunt = 0 -- gleiche Karte = gleiche Fahnen
	ziel, akzent, dampfZahl = deko, akz, 0
	local stand = { fuss = 0, leinen = 0, dach = 0, fans = 0, flieger = 0, waende = 0, fassaden = 0, dahinter = 0 }
	DT.stand = stand
	local W, H = m.w :: number, m.h :: number
	local parts: { { any } } = m.parts
	local function zahl(): number return #deko:GetChildren() end
	local anfang = zahl()
	local max = if m.rk then DT.MAX_FELD elseif m.big then DT.MAX_GROSS else DT.MAX
	-- Höchste Oberkante aller Teile, die an diesem Punkt (mit Rand r) stehen
	local function hoehe(x: number, zz: number, r: number, ausser1: any?, ausser2: any?): number
		local px, pz, h = x + W / 2, zz + H / 2, if Ra.imWeg(x, zz, r) then 5.4 else 0 -- vor den Fenstern der Räume steht und hängt nichts
		for _, p in parts do
			if p ~= ausser1 and p ~= ausser2 and px > p[1] - r and px < p[1] + p[3] + r and pz > p[2] - r and pz < p[2] + p[4] + r then h = math.max(h, p[6]) end
		end
		return h
	end

	-- 3. Dächer (nur, was höher ist als jeder Sprung, und nur glatte Oberseiten ohne eigenes Dach)
	local tuerme: { { any } } = {}
	for _, p in parts do
		if p[6] >= 9 and p[5] < 1 and not p[7] and math.min(p[3], p[4]) >= 2 then table.insert(tuerme, p) end
	end
	local dachListe = DACH[welt] or DACH.hall
	for i, p in tuerme do
		local g = math.min(p[3], p[4])
		if g >= 3 and i % 2 == 1 and zahl() - anfang < max * 0.3 then
			stand.dach += 1
			dachListe[1 + ((i - 1) // 2) % #dachListe](CFrame.new(p[1] + p[3] / 2 - W / 2, p[6] + 0.25, p[2] + p[4] / 2 - H / 2), g, z)
		end
	end

	-- 2. Leinen: von hohen Wänden zu hohen Wänden oder zur Arenamauer, nie durch etwas hindurch
	type Punkt = { x: number, z: number, h: number, p: any, n: number }
	local punkte: { Punkt } = {}
	for _, p in tuerme do
		table.insert(punkte, { x = p[1] + p[3] / 2 - W / 2, z = p[2] + p[4] / 2 - H / 2, h = math.min(p[6] - 0.6, 15), p = p, n = 0 })
	end
	for _, u in { -0.36, -0.12, 0.12, 0.36 } do
		table.insert(punkte, { x = u * W, z = -H / 2 - 0.2, h = 13.4, p = nil, n = 0 })
		table.insert(punkte, { x = u * W, z = H / 2 + 0.2, h = 13.4, p = nil, n = 0 })
	end
	for _, u in { -0.28, 0.28 } do
		table.insert(punkte, { x = -W / 2 - 0.2, z = u * H, h = 13.4, p = nil, n = 0 })
		table.insert(punkte, { x = W / 2 + 0.2, z = u * H, h = 13.4, p = nil, n = 0 })
	end
	local leinen = LEINEN[welt] or LEINEN.hall
	local gespannt = 0
	local paare: { [number]: boolean } = {}
	local soll = if m.rk then 6 elseif m.big then 16 else 10
	for versuch = 1, 160 do
		if gespannt >= soll or zahl() - anfang >= max * 0.72 then break end
		local a, b = punkte[1 + math.floor(z() * #punkte)], punkte[1 + math.floor(z() * #punkte)]
		if a and b and a ~= b and a.n < 2 and b.n < 2 and (a.p or b.p or versuch > 60) then
			local va, vb = Vector3.new(a.x, a.h, a.z), Vector3.new(b.x, b.h, b.z)
			local ia, ib = table.find(punkte, a) :: number, table.find(punkte, b) :: number
			local paar = math.min(ia, ib) * 1000 + math.max(ia, ib)
			local weit = (vb - va).Magnitude
			local eben = Vector3.new(vb.X - va.X, 0, vb.Z - va.Z)
			if weit > 13 and weit < 46 and eben.Magnitude > 10 then
				-- Ansatz an die Außenseite des Turms rücken, damit die Leine nicht in der Wand beginnt
				local hang = math.min(weit * 0.09, (math.min(va.Y, vb.Y) - DT.UNTEN - 2) * 0.9)
				if paare[paar] then hang *= 0.5 end -- zweite Leine zwischen denselben Punkten: flacher, sonst lägen beide ineinander
				local frei = hang > 0.5
				local stuecke = math.clamp(math.ceil(weit / 5), 4, 9)
				local function ort(t: number): Vector3
					return va:Lerp(vb, t) - Vector3.new(0, 4 * hang * t * (1 - t), 0)
				end
				for i = 1, stuecke * 3 - 1 do
					local o = ort(i / (stuecke * 3))
					if hoehe(o.X, o.Z, 0.4, a.p, b.p) > o.Y - 2.6 then
						frei = false
						break
					end
				end
				if frei then
					local art = leinen[1 + gespannt % #leinen]
					for i = 1, stuecke do stab(ort((i - 1) / stuecke), ort(i / stuecke), art.d, art.f, art.m) end
					if art.haengt then
						local n = math.floor(weit / art.abstand)
						for i = 1, n - 1 do
							local o = ort(i / n)
							if hoehe(o.X, o.Z, 0.3) < o.Y - 2.4 then art.haengt(o, vb - va, i, z) end
						end
					end
					a.n += 1
					b.n += 1
					gespannt += 1
					paare[paar] = true
					stand.leinen = gespannt
				end
			end
		end
	end

	-- 1. Dinge am Wandfuß: an hohen Wänden und Häusern, nie vor einer Tür (Hausmitte bleibt frei) und nie in einem engen Gang
	local fuesse = FUSS[welt] or FUSS.hall
	local plaetze: { Vector3 } = {}
	local gesetzt = 0
	local function setzen(b: CFrame, v: Vector3)
		table.insert(plaetze, v)
		gesetzt += 1
		stand.fuss = gesetzt
		HU.gasse(b, 3.4, DT.TIEFE, true)
		fuesse[1 + gesetzt % #fuesse](b, z)
	end
	-- an der Arenamauer entlang (dort stehen schon Rohre und Geländer: ein kleines Stück davor)
	for _, k in { { 0, -H / 2, W, 0 }, { 0, H / 2, W, PI }, { -W / 2, 0, H, PI / 2 }, { W / 2, 0, H, -PI / 2 } } do
		local basis = CFrame.new(k[1], 0, k[2]) * CFrame.Angles(0, k[4], 0)
		local n = math.floor((k[3] - 16) / (if m.big or m.rk then 22 else 13))
		for i = 1, n do
			local b = basis * CFrame.new(((i - 0.5) / n - 0.5) * (k[3] - 16) + (z() - 0.5) * 5, 0, 0.4)
			local v = (b * CFrame.new(0, 0, 0.8)).Position
			local weg = (b * CFrame.new(0, 0, 3.6)).Position
			if z() < 0.85 and hoehe(v.X, v.Z, 1.6) == 0 and hoehe(weg.X, weg.Z, 1.2) == 0 and HU.gasse(b, 3.4, DT.TIEFE) then setzen(b, v) end
		end
	end
	local drinnen = 0
	-- in den offenen Hallen: an der Innenseite jedes Wandstücks neben den Türen
	for _, p in parts do
		if p[7] == "hallenwand" and p[8] == "arm" then
			local quer = p[3] < p[4]
			local mitte = CFrame.new(p[1] + p[3] / 2 - W / 2, 0, p[2] + p[4] / 2 - H / 2) * CFrame.Angles(0, (if quer then PI / 2 else 0) + (if p[9] > 0 then 0 else PI), 0)
			local b = mitte * CFrame.new(0, 0.2, math.min(p[3], p[4]) / 2 + 0.2)
			table.insert(plaetze, (b * CFrame.new(0, 0, 0.8)).Position)
			drinnen += 1
			local wahlen = INNEN[welt] or INNEN.hall
			wahlen[1 + drinnen % #wahlen](b, z)
		end
	end
	for _ = 1, 900 do
		if zahl() - anfang >= max or #parts == 0 then break end
		local p = parts[1 + math.floor(z() * #parts)]
		local art = p[7]
		if p[5] == 0 and p[6] >= 4.5 and (not art or art == "haus" or art == "huette") and math.max(p[3], p[4]) >= 4.5 then
			local cx, cz = p[1] + p[3] / 2 - W / 2, p[2] + p[4] / 2 - H / 2
			local seite = math.floor(z() * 4)
			local L = if seite < 2 then p[3] else p[4]
			local tief = if seite < 2 then p[4] else p[3]
			if L >= 4.5 then
				local rand = L / 2 - 1.8
				local u = if art then (if z() < 0.5 then -rand else rand) else (z() - 0.5) * 2 * rand
				local b = CFrame.new(cx, 0, cz) * CFrame.Angles(0, ({ 0, PI, PI / 2, -PI / 2 })[seite + 1], 0) * CFrame.new(u, 0, tief / 2)
				local v = (b * CFrame.new(0, 0, 0.8)).Position
				local weg = (b * CFrame.new(0, 0, 3.6)).Position -- davor muss ein Roboter bequem vorbeikommen
				local ok = math.abs(v.X) < W / 2 - 2 and math.abs(v.Z) < H / 2 - 2 and (not art or L >= 6.5)
				ok = ok and hoehe(v.X, v.Z, 0, p) == 0 and hoehe((b * CFrame.new(-1.3, 0, 0.8)).Position.X, (b * CFrame.new(-1.3, 0, 0.8)).Position.Z, 0.1, p) == 0
				ok = ok and hoehe((b * CFrame.new(1.3, 0, 0.8)).Position.X, (b * CFrame.new(1.3, 0, 0.8)).Position.Z, 0.1, p) == 0 and hoehe(weg.X, weg.Z, 1.2) == 0
				if ok then
					for _, s in plaetze do
						if (s - v).Magnitude < 7 then
							ok = false
							break
						end
					end
				end
				if ok and HU.gasse(b, 3.4, DT.TIEFE) then setzen(b, v) end
			end
		end
	end

	-- 1b. Fassaden: Fenster, Tore, Masken, Schilder auf den großen Wandflächen (Fassade.luau)
	stand.waende, stand.fassaden = FA.bauen(neu, m, welt, akz, z, hoehe, plaetze)
	stand.dahinter = DT.dahinterWeg(ziel)

	-- 4. Das Stadion: an jeder langen Mauer eine Tafel (neben der Mitte: dort stehen die Wahrzeichen) und Tribünen (links Rot, rechts Blau), kleine Gruppen auf den kurzen Mauern
	local orte, lang = Ho.tribuenen(W, m.rk)
	local jeTribuene = if m.big then (DT.FANS_GROSS - 16) // (2 * #orte) else 99 -- 16 stehen auf den kurzen Mauern
	for _, k in { { -H / 2 - 1.5, 0 }, { H / 2 + 1.5, PI } } do
		local basis = CFrame.new(0, 0, k[1]) * CFrame.Angles(0, k[2], 0)
		tafel(basis * CFrame.new(25.5, 0, -2.4) * CFrame.Angles(0, -0.28, 0) * CFrame.new(0, 0, 2.4), welt, akz) -- leicht zur Mitte gedreht
		for _, x in orte do
			local b = basis * CFrame.new(x, 0, 0)
			stand.fans += tribuene(b, welt, lang, if b.Position.X < 0 then team[1] else team[2], z, jeTribuene)
		end
	end
	for _, k in { { -W / 2 - 1.5, PI / 2 }, { W / 2 + 1.5, -PI / 2 } } do
		for g = 1, 2 do
			local basis = CFrame.new(k[1], DT.MAUER, (g - 1.5) * H * 0.5) * CFrame.Angles(0, k[2], 0)
			for i = 1, 4 do
				fan(basis * CFrame.new((i - 2.5) * 2.7, 0, (z() - 0.5) * 0.7) * CFrame.Angles(0, (z() - 0.5) * 0.5, 0), z, if k[1] < 0 then team[1] else team[2], i == 2)
				stand.fans += 1
			end
		end
	end
	for _, e in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local x, zz = e[1] * (W / 2 + 9), e[2] * (H / 2 + 9)
		eckmast(CFrame.lookAt(Vector3.new(x, 0, zz), Vector3.new(0, 0, 0)) * CFrame.Angles(0, PI, 0), welt, if e[1] < 0 then team[1] else team[2], nacht, z)
	end

	-- 5. Fliegendes
	local fl = FLUG[welt]
	if fl then
		for i = 1, fl.zahl do flieger(fl, i, W, H, z) end
		stand.flieger = fl.zahl
	end
end

return DT
