--!strict
-- Fassaden (seit R-2.6): Schmuck für die großen Wandflächen der Karten – Fabrikfenster, Rolltore, Masken, Luftschleusen, Eisblöcke, Leuchtschilder …
-- Gerufen von Detail.luau. Alles ist Zierde: Nichts stößt an, keine Kugel und kein Bot bemerkt es. Es ragt höchstens 1,3 Studs aus der Wand.
-- Jedes Bild bekommt die Mitte seines Wandstücks: b steht am Boden, +Z zeigt aus der Wand heraus; h ist die Höhe der Wand.
-- Was flach auf der Wand liegt, beginnt bei 0,5 Studs: Darunter liegen schon Leisten und Platten aus Weltding.wandseite (bis 0,45).
local FA = {}

local PI = math.pi
local M = Enum.Material
local c = Color3.fromRGB
type Zufall = () -> number
type Bau = (name: string, form: Enum.PartType?, size: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material, eltern: Instance?) -> Part
type Bild = { f: (b: CFrame, h: number, z: Zufall) -> (), breit: number, hoch: number, boden: boolean?, ganz: boolean?, schrift: boolean? }

FA.SCHILDER = 7 -- so viele Schriften je Karte (jede ist eine eigene Fläche für den Bildschirm)

local bau: Bau = nil :: any
local akzent = Color3.new(1, 1, 1)
local schilder = 0

-- Platte auf der Wand: Breite, Höhe, Ort, von Tiefe v bis Tiefe n
local function pl(b: CFrame, sx: number, sy: number, x: number, y: number, v: number, n: number, f: Color3, m: Enum.Material, rz: number?): Part
	return bau("Fassade", nil, Vector3.new(sx, sy, n - v), b * CFrame.new(x, y, (v + n) / 2) * CFrame.Angles(0, 0, rz or 0), f, m)
end
-- Scheibe, die aus der Wand schaut
local function rund(b: CFrame, d: number, x: number, y: number, v: number, n: number, f: Color3, m: Enum.Material): Part
	return bau("Fassade", Enum.PartType.Cylinder, Vector3.new(n - v, d, d), b * CFrame.new(x, y, (v + n) / 2) * CFrame.Angles(0, PI / 2, 0), f, m)
end
-- stehendes und liegendes Rohr vor der Wand
local function rohr(b: CFrame, l: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material): Part
	return bau("Fassade", Enum.PartType.Cylinder, Vector3.new(l, d, d), b * CFrame.new(x, y, z) * CFrame.Angles(0, 0, PI / 2), f, m)
end
local function quer(b: CFrame, l: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material): Part
	return bau("Fassade", Enum.PartType.Cylinder, Vector3.new(l, d, d), b * CFrame.new(x, y, z), f, m)
end
local function ball(b: CFrame, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material): Part
	return bau("Fassade", Enum.PartType.Ball, Vector3.new(d, d, d), b * CFrame.new(x, y, z), f, m)
end
local function wahl(l: { any }, z: Zufall): any
	return l[1 + math.floor(z() * #l) % #l]
end
-- Große Schrift auf der Wand (Zahlen und Namen, die in jeder Sprache gleich sind)
local function schrift(b: CFrame, text: string, sx: number, sy: number, y: number, tief: number, f: Color3, hell: boolean?)
	if schilder >= FA.SCHILDER then return end
	schilder += 1
	local p = bau("Fassade", nil, Vector3.new(sx, sy, 0.05), b * CFrame.new(0, y, tief), f, M.SmoothPlastic)
	p.Transparency = 1
	local g = Instance.new("SurfaceGui")
	g.Name = "Wandschrift"
	g.Face = Enum.NormalId.Back -- +Z zeigt aus der Wand
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 24
	g.MaxDistance = 130
	g.LightInfluence = if hell then 0 else 1
	g.Brightness = if hell then 2.2 else 1
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.GothamBlack
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = f
	t.TextTransparency = if hell then 0 else 0.12
	t:SetAttribute("Fest", true) -- nie übersetzen
	t.Parent = g
	g.Parent = p
end

local STAHL, DUNKEL, HELL = c(112, 120, 136), c(36, 40, 50), c(196, 202, 212)
local WARM, GELB, ROT = c(226, 160, 84), c(236, 186, 48), c(196, 52, 44)
local HOLZ, HOLZ2, GOLD = c(120, 80, 50), c(86, 58, 40), c(228, 176, 62)
local STEIN, STEIN2, SCHNEE = c(196, 186, 156), c(120, 114, 96), c(240, 246, 252)
local GLUT, TUERKIS, SAND = c(255, 112, 28), c(40, 150, 158), c(224, 188, 134)

-- ---------- Werkhalle, Schrottplatz, Großstadt ----------
local function fabrikfenster(b: CFrame, h: number, z: Zufall)
	local y = math.min(h - 2.7, h * 0.62)
	pl(b, 5.2, 3.5, 0, y, 0, 0.5, DUNKEL, M.Metal)
	local an = z() < 0.75
	for i = 0, 3 do
		local hell = an and z() < 0.85
		pl(b, 2.3, 1.45, if i % 2 == 0 then -1.25 else 1.25, y + (if i < 2 then 0.8 else -0.8), 0.4, 0.56, if hell then WARM else c(70, 92, 124), if hell then M.Neon else M.SmoothPlastic)
	end
	pl(b, 5.6, 0.3, 0, y - 1.9, 0, 0.9, STAHL, M.Metal)
	pl(b, 5.5, 0.24, 0, y + 1.85, 0, 0.8, STAHL, M.Metal)
end
local function rolltor(b: CFrame, _h: number, _z: Zufall)
	pl(b, 4.8, 4, 0, 2, 0, 0.5, c(126, 134, 150), M.Metal)
	for i = 1, 4 do pl(b, 4.8, 0.09, 0, i * 0.8, 0.4, 0.55, DUNKEL, M.Metal) end
	pl(b, 5.4, 0.7, 0, 4.2, 0, 1, STAHL, M.Metal)
	for _, x in { -2.55, 2.55 } do pl(b, 0.34, 4, x, 2, 0, 0.7, GELB, M.Metal) end
	pl(b, 4.8, 0.34, 0, 0.2, 0.4, 0.6, GELB, M.SmoothPlastic)
	pl(b, 0.9, 0.24, 0, 4.7, 0, 0.8, c(255, 214, 140), M.Neon)
end
local function rohrbuendel(b: CFrame, h: number, z: Zufall)
	for i = 1, 3 do rohr(b, h - 0.6, 0.42 + (i % 2) * 0.2, (i - 2) * 0.85, (h - 0.6) / 2, 0.72, if i == 2 then c(206, 118, 52) else HELL, M.Metal) end
	for _, y in { h * 0.28, h * 0.78 } do pl(b, 2.7, 0.3, 0, y, 0, 1.08, DUNKEL, M.Metal) end
	local y = 2.2 + z() * 0.6
	rund(b, 1.3, 0, y, 1, 1.16, ROT, M.Metal)
	rund(b, 0.5, 0, y, 1.1, 1.26, DUNKEL, M.Metal)
end
local function nummer(b: CFrame, h: number, z: Zufall)
	schrift(b, wahl({ "07", "12", "A3", "B7", "04", "C9" }, z), 4.6, math.min(3.6, h * 0.5), h * 0.55, 0.5, if z() < 0.5 then GELB else c(232, 236, 244))
end

-- ---------- Neon ----------
local NEONFARBEN = { c(255, 70, 210), c(60, 210, 255), c(255, 176, 60), c(140, 96, 255) }
local function leuchtschild(b: CFrame, h: number, z: Zufall)
	local f, g = wahl(NEONFARBEN, z), wahl(NEONFARBEN, z)
	local y, l = h * 0.6, math.min(5, h * 0.6)
	pl(b, 0.5, l, 0, y, 0.3, 1.3, c(28, 24, 50), M.Metal)
	for _, x in { -0.29, 0.29 } do pl(b, 0.08, l - 0.3, x, y, 0.42, 1.18, f, M.Neon) end
	for i = 1, 3 do pl(b, 0.76, 0.22, 0, y + (i - 2) * l * 0.27, 0.55, 1.05, g, M.Neon) end
	for _, s in { -1, 1 } do pl(b, 0.3, 0.2, 0, y + s * l * 0.36, 0, 0.4, STAHL, M.Metal) end
end
local function neonbild(b: CFrame, h: number, z: Zufall)
	-- Herz, Blitz, Krone oder Pfeil aus Leuchtstäben
	local f, y = wahl(NEONFARBEN, z), h * 0.6
	local art = math.floor(z() * 4)
	pl(b, 3.6, 3.2, 0, y, 0, 0.46, c(24, 20, 44), M.Metal)
	local function stab(x1: number, y1: number, x2: number, y2: number, farbe: Color3?)
		local dx, dy = x2 - x1, y2 - y1
		pl(b, math.sqrt(dx * dx + dy * dy) + 0.16, 0.2, (x1 + x2) / 2, y + (y1 + y2) / 2, 0.44, 0.62, farbe or f, M.Neon, math.atan2(dy, dx))
	end
	if art == 0 then
		stab(0, -1.1, -1.2, 0.3); stab(0, -1.1, 1.2, 0.3); stab(-1.2, 0.3, -0.6, 1); stab(1.2, 0.3, 0.6, 1); stab(-0.6, 1, 0, 0.4); stab(0.6, 1, 0, 0.4)
	elseif art == 1 then
		stab(0.5, 1.2, -0.6, 0); stab(-0.6, 0, 0.5, 0.1); stab(0.5, 0.1, -0.5, -1.2)
	elseif art == 2 then
		stab(-1.2, -0.8, 1.2, -0.8); stab(-1.2, -0.8, -1.2, 0.8); stab(1.2, -0.8, 1.2, 0.8); stab(-1.2, 0.8, -0.5, 0); stab(1.2, 0.8, 0.5, 0); stab(-0.5, 0, 0, 1); stab(0.5, 0, 0, 1)
	else
		for i = 0, 2 do stab(-1.2 + i * 0.9, -0.8, -0.4 + i * 0.9, 0); stab(-0.4 + i * 0.9, 0, -1.2 + i * 0.9, 0.8) end
	end
end
local function neonwort(b: CFrame, h: number, z: Zufall)
	schrift(b, wahl({ "24H", "ARENA", "BAR", "GO!", "ROBO", "MAX" }, z), 5, math.min(2.6, h * 0.42), h * 0.62, 0.5, wahl(NEONFARBEN, z), true)
end
local function klimageraete(b: CFrame, h: number, z: Zufall)
	for i = 0, 1 do
		local y = h * (0.42 + i * 0.28)
		pl(b, 2, 1.4, -0.4 + i * 0.7, y, 0, 1, c(108, 112, 140), M.Metal)
		rund(b, 1.1, -0.4 + i * 0.7, y, 1, 1.05, DUNKEL, M.Metal)
	end
	rohr(b, h * 0.6, 0.2, 1.7, h * 0.35, 0.3, wahl(NEONFARBEN, z), M.SmoothPlastic)
end

-- ---------- Mondbasis ----------
local function bullauge(b: CFrame, h: number, z: Zufall)
	local y = h * 0.58
	rund(b, 3.2, 0, y, 0, 0.62, c(120, 130, 152), M.Metal)
	rund(b, 2.4, 0, y, 0.5, 0.7, if z() < 0.6 then c(78, 170, 214) else c(24, 40, 78), if z() < 0.6 then M.Neon else M.SmoothPlastic)
	for i = 0, 3 do
		local a = PI / 4 + i * PI / 2
		rund(b, 0.34, math.cos(a) * 1.42, y + math.sin(a) * 1.42, 0.6, 0.76, c(232, 236, 244), M.Metal)
	end
end
local function luftschleuse(b: CFrame, _h: number, _z: Zufall)
	pl(b, 4, 4.3, 0, 2.15, 0, 0.6, c(112, 122, 144), M.Metal)
	for _, s in { -1, 1 } do pl(b, 1.44, 3.6, s * 0.75, 1.85, 0.4, 0.7, c(196, 202, 216), M.Metal) end
	for _, s in { -1, 1 } do pl(b, 1.44, 0.3, s * 0.75, 1.1, 0.6, 0.76, c(236, 130, 48), M.SmoothPlastic) end
	pl(b, 0.09, 3.6, 0, 1.85, 0.6, 0.74, akzent, M.Neon)
	pl(b, 2.8, 0.2, 0, 3.95, 0.5, 0.72, akzent, M.Neon)
	pl(b, 0.5, 0.8, 2.4, 2, 0, 0.5, DUNKEL, M.Metal)
	pl(b, 0.3, 0.3, 2.4, 2.1, 0.45, 0.56, c(90, 230, 130), M.Neon)
end
local function sonnensegel(b: CFrame, h: number, _z: Zufall)
	local y = h * 0.62
	for _, s in { -1, 1 } do
		pl(b, 2.2, 2.6, s * 1.25, y, 0.5, 0.66, c(28, 46, 104), M.SmoothPlastic)
		for i = -1, 1 do pl(b, 2.2, 0.07, s * 1.25, y + i * 0.65, 0.6, 0.7, c(150, 176, 226), M.Metal) end
	end
	pl(b, 0.3, 3, 0, y, 0, 0.72, HELL, M.Metal)
end
local function mondnummer(b: CFrame, h: number, z: Zufall)
	schrift(b, wahl({ "M-1", "M-4", "LUNA", "07", "X2" }, z), 4.4, math.min(2.8, h * 0.45), h * 0.56, 0.5, c(52, 66, 98))
end

-- ---------- Eis ----------
local function eisbloecke(b: CFrame, h: number, z: Zufall)
	-- Fugen wie bei einem Iglu: Reihen versetzter Blöcke
	local reihen = math.clamp(math.floor(h / 2.1), 2, 5)
	local rh = (h - 1) / reihen
	local f = c(92, 156, 206)
	for i = 1, reihen - 1 do pl(b, 6, 0.09, 0, 0.6 + i * rh, 0, 0.2, f, M.Ice) end
	for i = 0, reihen - 1 do
		for k = 0, 1 do pl(b, 0.09, rh, (k - 0.5) * 3 + (if i % 2 == 0 then 0.75 else -0.75), 0.6 + (i + 0.5) * rh, 0, 0.2, f, M.Ice) end
	end
	pl(b, 2.6, rh - 0.12, 0.75 * (if z() < 0.5 then -1 else 1), 0.6 + 1.5 * rh, 0, 0.18, c(176, 220, 246), M.Ice)
end
local function huettenfenster(b: CFrame, h: number, z: Zufall)
	local y = math.max(2.6, h * 0.55)
	pl(b, 3, 2.6, 0, y, 0, 0.5, c(108, 70, 48), M.Wood)
	for _, s in { -1, 1 } do pl(b, 1.15, 2, s * 0.66, y, 0.4, 0.56, WARM, M.Neon) end
	pl(b, 3.4, 0.4, 0, y - 1.4, 0, 0.95, SCHNEE, M.Snow)
	pl(b, 3.5, 0.45, 0, y + 1.45, 0, 1, SCHNEE, M.Snow)
	for i = 1, 3 do pl(b, 0.16, 0.5 + z() * 0.6, i - 2, y + 1, 0.7, 0.86, c(214, 240, 252), M.Ice) end
end
local function ski(b: CFrame, _h: number, _z: Zufall)
	for _, s in { -1, 1 } do
		pl(b, 0.34, 4.2, s * 0.25, 2.2, 0.55 + s * 0.08, 0.67 + s * 0.08, if s < 0 then ROT else c(236, 186, 48), M.SmoothPlastic, s * 0.16)
		pl(b, 0.1, 3.4, s * 1.2, 1.8, 0.5, 0.6, DUNKEL, M.Metal, s * -0.1)
	end
	pl(b, 1.4, 1.1, 0, 4.4, 0, 0.46, c(108, 70, 48), M.Wood)
end
local function eisfahne(b: CFrame, h: number, z: Zufall)
	local y, l = h * 0.6, math.min(4, h * 0.55)
	local f = wahl({ ROT, c(40, 88, 168), c(34, 120, 104) }, z)
	quer(b, 2.8, 0.22, 0, y + l / 2, 0.62, HOLZ2, M.Wood)
	pl(b, 2.2, l, 0, y, 0.5, 0.62, f, M.Leather)
	pl(b, 0.5, l, 0, y, 0.5, 0.66, SCHNEE, M.Leather)
	pl(b, 2.2, 0.5, 0, y + l * 0.15, 0.5, 0.65, SCHNEE, M.Leather)
end

-- ---------- Tempel ----------
local function maske(b: CFrame, h: number, z: Zufall)
	local y = h * 0.55
	local f = if z() < 0.5 then c(176, 150, 104) else c(150, 146, 124)
	pl(b, 3.4, 4, 0, y, 0, 0.7, f, M.Limestone)
	pl(b, 3.8, 0.7, 0, y + 1.1, 0, 1.05, f:Lerp(STEIN2, 0.3), M.Limestone)
	pl(b, 0.8, 1.5, 0, y + 0.1, 0.6, 1.15, f:Lerp(STEIN, 0.3), M.Limestone)
	for _, s in { -1, 1 } do
		pl(b, 0.8, 0.45, s * 0.95, y + 0.45, 0.6, 0.78, c(120, 255, 140), M.Neon)
		pl(b, 0.6, 2.4, s * 2, y - 0.1, 0, 0.6, c(170, 92, 60), M.Slate)
	end
	pl(b, 2, 0.7, 0, y - 1.25, 0.6, 0.76, c(46, 40, 34), M.Slate)
	for _, i in { -1, 1 } do pl(b, 0.4, 0.4, i * 0.5, y - 1.1, 0.7, 0.86, c(236, 228, 204), M.Limestone) end
	for i = -1, 1 do pl(b, 0.6, 1.3, i * 1.1, y + 2.4 - math.abs(i) * 0.25, 0.1, 0.5, ({ c(170, 60, 48), c(60, 140, 112), c(214, 160, 60) })[i + 2], M.Slate, i * -0.3) end
end
local function nische(b: CFrame, _h: number, _z: Zufall)
	pl(b, 2.6, 4.2, 0, 2.5, 0, 0.48, c(52, 50, 44), M.Slate)
	for _, s in { -1, 1 } do pl(b, 0.5, 4.4, s * 1.5, 2.4, 0, 0.75, STEIN, M.Limestone) end
	pl(b, 3.8, 0.55, 0, 4.8, 0, 0.9, STEIN, M.Limestone)
	pl(b, 2.4, 0.7, 0, 0.6, 0, 1.1, STEIN2, M.Limestone)
	pl(b, 1.1, 1.6, 0, 1.8, 0.48, 1, GOLD, M.Metal)
	ball(b, 1.1, 0, 3, 0.75, GOLD, M.Metal)
	for _, s in { -1, 1 } do pl(b, 0.2, 0.2, s * 0.24, 3.1, 1.15, 1.32, c(120, 255, 140), M.Neon) end
end
local function schild(b: CFrame, h: number, z: Zufall)
	local y = h * 0.56
	for _, s in { -1, 1 } do pl(b, 0.16, 4.6, 0, y, 0.5, 0.62, HOLZ, M.Wood, s * 0.7) end
	rund(b, 2.6, 0, y, 0.5, 0.78, wahl({ c(168, 60, 44), c(48, 116, 104), c(208, 150, 52) }, z), M.Wood)
	rund(b, 1.7, 0, y, 0.7, 0.86, c(236, 220, 178), M.Wood)
	rund(b, 0.8, 0, y, 0.8, 1.05, GOLD, M.Metal)
end
local function glyphen(b: CFrame, h: number, z: Zufall)
	local n = math.clamp(math.floor(h / 2.4), 1, 4)
	for i = 1, n do
		local y = (i - 0.5) * (h - 1.6) / n + 1
		pl(b, 1.9, 1.7, 0, y, 0, 0.56, STEIN, M.Limestone)
		if z() < 0.5 then rund(b, 1, 0, y, 0.5, 0.64, c(86, 118, 72), M.Slate) else pl(b, 0.9, 0.9, 0, y, 0.5, 0.64, c(170, 92, 60), M.Slate, PI / 4) end
	end
end

-- ---------- Wüste ----------
local function erker(b: CFrame, h: number, _z: Zufall)
	local y = h * 0.62
	pl(b, 3, 3, 0, y, 0, 1.1, HOLZ, M.Wood)
	pl(b, 2.4, 2.1, 0, y, 1, 1.14, c(56, 38, 30), M.Wood)
	for i = -1, 1 do
		pl(b, 0.14, 2.1, i * 0.7, y, 1.1, 1.22, c(176, 124, 76), M.Wood)
		pl(b, 2.4, 0.14, 0, y + i * 0.6, 1.1, 1.2, c(176, 124, 76), M.Wood)
	end
	pl(b, 3.4, 0.4, 0, y + 1.7, 0, 1.3, TUERKIS, M.Slate)
	pl(b, 2.2, 0.5, 0, y - 1.7, 0, 0.8, HOLZ2, M.Wood)
end
local function bogentuer(b: CFrame, _h: number, z: Zufall)
	pl(b, 3.4, 4, 0, 2, 0, 0.5, SAND, M.Sandstone)
	rund(b, 3.4, 0, 4, 0, 0.49, SAND, M.Sandstone)
	local f = wahl({ c(40, 104, 168), TUERKIS, c(168, 72, 48) }, z)
	pl(b, 2.4, 3.8, 0, 1.9, 0.4, 0.6, f, M.Wood)
	rund(b, 2.4, 0, 3.8, 0.4, 0.59, f, M.Wood)
	pl(b, 0.09, 4.6, 0, 2.4, 0.5, 0.64, HOLZ2, M.Wood)
	for _, s in { -1, 1 } do rund(b, 0.34, s * 0.4, 2, 0.6, 0.74, GOLD, M.Metal) end
end
local function kacheln(b: CFrame, h: number, z: Zufall)
	local y = h * 0.56
	pl(b, 5, 1.9, 0, y, 0, 0.48, c(238, 226, 200), M.Limestone)
	for i = -1, 1 do
		pl(b, 1.1, 1.1, i * 1.6, y, 0.4, 0.55, if i == 0 then c(214, 120, 48) else TUERKIS, M.Slate, PI / 4)
		pl(b, 0.46, 0.46, i * 1.6, y, 0.5, 0.62, if z() < 0.5 then c(238, 226, 200) else GOLD, M.Slate, PI / 4)
	end
end
local function markise(b: CFrame, _h: number, z: Zufall)
	local f = wahl({ c(200, 62, 48), c(44, 128, 138), c(220, 150, 44) }, z)
	for i = -2, 2 do pl(b * CFrame.new(0, 5.4, 0.62) * CFrame.Angles(0.55, 0, 0), 0.96, 0.12, i * 0.96, 0, -0.62, 0.62, if i % 2 == 0 then f else c(244, 234, 210), M.Leather) end
	pl(b, 4.9, 0.2, 0, 5.75, 0, 0.3, HOLZ, M.Wood)
	pl(b, 3.6, 0.8, 0, 2.6, 0, 1, HOLZ, M.WoodPlanks)
	for i = -1, 1 do ball(b, 0.6, i * 0.9, 3.15, 0.6, ({ c(214, 120, 40), c(150, 178, 60), c(196, 52, 44) })[i + 2], M.SmoothPlastic) end
end
local function balkon(b: CFrame, h: number, z: Zufall)
	local y = h * 0.55
	pl(b, 4.4, 0.35, 0, y, 0, 1.3, HOLZ, M.WoodPlanks)
	pl(b, 4.4, 0.2, 0, y + 1.5, 1.12, 1.3, HOLZ2, M.Wood)
	for i = -2, 2 do pl(b, 0.18, 1.4, i * 1.02, y + 0.8, 1.12, 1.28, HOLZ2, M.Wood) end
	pl(b, 1.8, 2.8, 0, y + 1.6, 0, 0.5, c(56, 38, 30), M.Wood)
	pl(b, 1.3, 1.6, -1.5, y + 0.7, 1.28, 1.36, wahl({ c(196, 64, 48), c(214, 146, 44), c(120, 58, 110) }, z), M.Carpet)
end

-- ---------- Lava ----------
local function fratze(b: CFrame, h: number, _z: Zufall)
	local y, f = h * 0.55, c(84, 72, 74)
	pl(b, 3.6, 3.8, 0, y, 0, 0.7, f, M.Basalt)
	for _, s in { -1, 1 } do
		pl(b, 1.4, 0.5, s * 0.85, y + 1.05, 0.5, 1.1, c(60, 50, 52), M.Basalt, s * 0.32)
		pl(b, 0.9, 0.42, s * 0.85, y + 0.5, 0.6, 0.8, GLUT, M.Neon, s * 0.32)
		pl(b, 0.5, 1.8, s * 1.9, y + 1.9, 0.1, 0.6, c(60, 50, 52), M.Basalt, s * -0.4)
	end
	pl(b, 2.3, 0.8, 0, y - 1, 0.6, 0.76, GLUT, M.Neon)
	for i = -1, 1 do pl(b, 0.34, 0.8, i * 0.68, y - 1, 0.7, 0.9, c(60, 50, 52), M.Basalt) end
end
local function ofentor(b: CFrame, _h: number, _z: Zufall)
	pl(b, 4, 4, 0, 2, 0, 0.6, c(66, 60, 64), M.Metal)
	pl(b, 2.8, 2.7, 0, 1.9, 0.4, 0.66, GLUT, M.Neon)
	for i = -1, 1 do pl(b, 0.28, 2.9, i * 0.8, 1.9, 0.6, 0.84, c(44, 40, 44), M.Metal) end
	pl(b, 3.2, 0.3, 0, 1.9, 0.6, 0.9, c(44, 40, 44), M.Metal)
	for _, s in { -1, 1 } do rund(b, 0.4, s * 1.7, 3.6, 0.6, 0.8, c(150, 132, 128), M.Metal) end
end
local function eisenplatte(b: CFrame, h: number, z: Zufall)
	-- genietete Platte, unter der die Glut durchscheint
	local y, l = h * 0.52, math.min(3.4, h - 1.6)
	pl(b, 4, l, 0, y, 0, 0.5, c(74, 66, 70), M.Metal)
	for _, s in { -1, 1 } do rund(b, 0.36, s * 1.6, y + s * (l / 2 - 0.4), 0.45, 0.62, c(150, 132, 128), M.Metal) end
	for i = -1, 1 do pl(b, 0.26, l * (0.45 + z() * 0.25), i * 0.85, y, 0.4, 0.58, GLUT, M.Neon, 0.35) end
end
local function glutrohr(b: CFrame, h: number, _z: Zufall)
	for _, s in { -1, 1 } do
		rohr(b, h - 0.8, 0.7, s * 0.7, (h - 0.8) / 2, 0.75, c(92, 80, 82), M.Metal)
		for i = 1, 2 do rohr(b, 0.24, 0.8, s * 0.7, h * (0.2 + i * 0.25), 0.75, GLUT, M.Neon) end
	end
	pl(b, 2.4, 0.4, 0, h * 0.86, 0, 1.15, c(60, 50, 52), M.Metal)
end
local function haken(b: CFrame, h: number, z: Zufall)
	for i = -1, 1 do
		local l = h * (0.35 + z() * 0.25)
		pl(b, 0.22, l, i * 1.1, h - 0.6 - l / 2, 0.5, 0.72, c(130, 122, 124), M.Metal)
		pl(b, 0.7, 0.24, i * 1.1 + 0.2, h - 0.7 - l, 0.5, 0.74, c(130, 122, 124), M.Metal, 0.5)
	end
	quer(b, 3.4, 0.3, 0, h - 0.8, 0.6, c(60, 50, 52), M.Metal)
end

-- ---------- Kirschgarten ----------
local ROT_S, HOLZ_S = c(190, 48, 40), c(88, 58, 44)
local function mondfenster(b: CFrame, h: number, _z: Zufall)
	local y = h * 0.55
	rund(b, 3.5, 0, y, 0, 0.6, HOLZ_S, M.Wood)
	rund(b, 2.9, 0, y, 0.4, 0.66, c(255, 236, 196), M.SmoothPlastic)
	for i = -1, 1, 2 do
		pl(b, 0.12, 2.6, i * 0.5, y, 0.6, 0.74, HOLZ_S, M.Wood)
		pl(b, 2.6, 0.12, 0, y + i * 0.5, 0.6, 0.72, HOLZ_S, M.Wood)
	end
end
local function rollbild(b: CFrame, h: number, z: Zufall)
	local y, l = h * 0.54, math.min(4.4, h * 0.62)
	pl(b, 1.9, l, 0, y, 0.45, 0.56, c(250, 242, 222), M.SmoothPlastic)
	for _, s in { -1, 1 } do quer(b, 2.4, 0.26, 0, y + s * l / 2, 0.58, HOLZ_S, M.Wood) end
	rund(b, 1, 0.2, y + l * 0.2, 0.5, 0.62, ROT_S, M.SmoothPlastic)
	pl(b, 0.18, l * 0.4, -0.35, y - l * 0.16, 0.5, 0.62, c(40, 36, 40), M.SmoothPlastic, 0.12)
	for i = 0, 1 do pl(b, 0.9, 0.16, 0.05, y - l * (0.06 + i * 0.14), 0.5, 0.63, c(40, 36, 40), M.SmoothPlastic, (z() - 0.5) * 0.7) end
end
local function faecher(b: CFrame, h: number, z: Zufall)
	local y = h * 0.44
	local f = wahl({ ROT_S, c(214, 110, 150), c(52, 84, 140) }, z)
	for i = -2, 2 do
		local a = i * 0.42
		pl(b, 0.86, 2.4, math.sin(a) * 1.4, y + math.cos(a) * 1.4, 0.46 + (i + 2) * 0.02, 0.56 + (i + 2) * 0.02, if i % 2 == 0 then f else c(250, 242, 222), M.SmoothPlastic, -a)
	end
	rund(b, 0.6, 0, y + 0.1, 0.5, 0.76, GOLD, M.Metal)
end
local function laternenpaar(b: CFrame, h: number, _z: Zufall)
	local y = math.min(h - 1, 7)
	quer(b, 4, 0.24, 0, y, 0.7, HOLZ_S, M.Wood)
	pl(b, 0.3, 0.3, 0, y, 0, 0.7, HOLZ_S, M.Wood)
	for _, s in { -1, 1 } do
		rohr(b, 1.2, 1, s * 1.5, y - 1, 0.7, c(236, 72, 48), M.Neon)
		for _, k in { -0.4, -1.6 } do rohr(b, 0.16, 0.7, s * 1.5, y + k, 0.7, c(40, 34, 36), M.Wood) end
	end
end

-- ---------- Kristallhöhle ----------
local function stollen(b: CFrame, _h: number, _z: Zufall)
	pl(b, 3.2, 3.9, 0, 1.95, 0, 0.48, c(20, 16, 26), M.Slate)
	for _, s in { -1, 1 } do pl(b, 0.6, 4.2, s * 1.8, 2.1, 0, 0.95, c(128, 92, 62), M.Wood, s * 0.05) end
	pl(b, 4.6, 0.7, 0, 4.3, 0, 1.1, c(140, 102, 70), M.Wood)
	pl(b, 1.6, 0.6, 0, 3.4, 0.5, 0.62, c(176, 134, 90), M.WoodPlanks, 0.08)
	pl(b, 0.5, 0.6, 1.2, 3.55, 0.6, 1.05, c(230, 160, 66), M.Neon)
	-- mit Brettern vernagelt: Man sieht von Weitem, dass es hier nicht weitergeht
	for _, s in { -1, 1 } do pl(b, 4, 0.5, 0, 1.8, 0.5, 0.58 + s * 0.05, c(140, 102, 70), M.WoodPlanks, s * 0.7) end
end
local function erzader(b: CFrame, h: number, z: Zufall)
	-- eine Ader im Zickzack mit eckigen Klumpen an den Knicken
	local f = wahl({ GOLD, c(112, 206, 222), c(214, 128, 236) }, z)
	local x, y = -2.5, h * (0.3 + z() * 0.15)
	for i = 1, 5 do
		local nx, ny = x + 1, math.clamp(y + (if i % 2 == 0 then -0.6 else 1) * (0.5 + z() * 0.7), 1, h - 1)
		local dx, dy = nx - x, ny - y
		pl(b, math.sqrt(dx * dx + dy * dy) + 0.1, 0.24 + z() * 0.16, (x + nx) / 2, (y + ny) / 2, 0, 0.5, f:Lerp(c(30, 24, 40), 0.35), M.Metal, math.atan2(dy, dx))
		local g = 0.35 + z() * 0.45
		pl(b, g, g * (0.7 + z() * 0.5), nx + (z() - 0.5) * 0.3, ny + (z() - 0.5) * 0.3, 0, 0.55 + z() * 0.25, f, M.Metal, z() * PI)
		x, y = nx, ny
	end
end
local function pilzbank(b: CFrame, h: number, z: Zufall)
	for i = 1, 5 do
		local y = 1.2 + (i - 1) * math.min(1.1, (h - 2) / 5)
		rohr(b, 0.22, 1.1 + z() * 0.9, (i % 2 - 0.5) * 1.6 + z() * 0.4, y, 0.42, if i % 2 == 0 then c(66, 176, 168) else c(168, 88, 176), if i % 3 == 0 then M.Neon else M.SmoothPlastic)
	end
end

-- ---------- Dachgarten ----------
local function blumenfenster(b: CFrame, h: number, z: Zufall)
	local y = math.max(2.9, h * 0.58)
	pl(b, 3, 2.7, 0, y, 0, 0.5, c(240, 236, 226), M.Wood)
	for _, s in { -1, 1 } do
		pl(b, 1.2, 2.2, s * 0.68, y, 0.4, 0.55, c(132, 188, 222), M.SmoothPlastic)
		pl(b, 0.9, 2.7, s * 2, y, 0, 0.52, wahl({ c(52, 112, 92), c(60, 96, 150) }, function() return if h % 2 < 1 then 0 else 0.6 end), M.Wood)
	end
	pl(b, 3.2, 0.7, 0, y - 1.7, 0, 1.1, c(150, 92, 60), M.WoodPlanks)
	for i = -1, 1 do ball(b, 0.8, i * 0.95, y - 1.2, 0.65, c(92, 146, 70), M.Grass) end
	for i = 1, 4 do ball(b, 0.34, (i - 2.5) * 0.7, y - 0.86 + (i % 2) * 0.16, 0.95, wahl({ c(236, 84, 96), c(250, 200, 70), c(236, 236, 246) }, z), M.SmoothPlastic) end
end
local function feuertreppe(b: CFrame, h: number, _z: Zufall)
	local f = c(58, 62, 72)
	for i = 1, 2 do
		local y = h * (0.3 + (i - 1) * 0.36)
		pl(b, 4.4, 0.2, 0, y, 0, 1.3, f, M.DiamondPlate)
		pl(b, 4.4, 0.12, 0, y + 1.3, 1.16, 1.28, f, M.Metal)
		for k = -1, 1 do pl(b, 0.12, 1.3, k * 2.1, y + 0.65, 1.16, 1.28, f, M.Metal) end
		pl(b, 0.2, math.sqrt((h * 0.36) ^ 2 + 9), if i == 1 then 0 else 0, y + h * 0.18, 0.5, 0.9, f, M.Metal, if i == 1 then 0.75 else -0.75)
	end
end
local function wandbild(b: CFrame, h: number, z: Zufall)
	-- gemalter Roboterkopf
	local y = h * 0.55
	local f = wahl({ c(236, 110, 66), c(58, 150, 190), c(236, 184, 64), c(150, 96, 190) }, z)
	pl(b, 5, 4.2, 0, y, 0, 0.49, c(238, 230, 212), M.Plaster)
	pl(b, 2.8, 2.2, 0, y - 0.2, 0.4, 0.53, f, M.SmoothPlastic)
	pl(b, 2.1, 0.9, 0, y - 0.05, 0.5, 0.57, c(34, 40, 58), M.SmoothPlastic)
	for _, s in { -1, 1 } do pl(b, 0.46, 0.46, s * 0.5, y - 0.05, 0.5, 0.61, c(120, 240, 255), M.SmoothPlastic) end
	pl(b, 0.16, 0.8, 0, y + 1.3, 0.4, 0.55, f, M.SmoothPlastic)
	rund(b, 0.5, 0, y + 1.7, 0.4, 0.57, c(236, 72, 60), M.SmoothPlastic)
end
local function reklame(b: CFrame, h: number, z: Zufall)
	schrift(b, wahl({ "BLECH-COLA", "ROBO-PIZZA", "BLECHDUELL" }, z), 6, math.min(2.6, h * 0.36), h * 0.62, 0.52, wahl({ c(250, 240, 214), c(255, 214, 90) }, z))
end

-- ---------- Hafen ----------
local function containertuer(b: CFrame, h: number, _z: Zufall)
	local hh = math.min(h - 1.4, 7)
	for _, s in { -1, 1 } do
		pl(b, 2.3, hh, s * 1.2, 0.7 + hh / 2, 0, 0.5, c(60, 92, 118), M.Metal)
		for _, k in { 0.65, 1.7 } do rohr(b, hh, 0.16, s * k, 0.7 + hh / 2, 0.58, HELL, M.Metal) end
		pl(b, 0.8, 0.14, s * 0.9, 2.4, 0.5, 0.74, HELL, M.Metal, s * 0.2)
	end
	pl(b, 0.9, 0.6, 1.2, 0.7 + hh * 0.8, 0.4, 0.55, GELB, M.SmoothPlastic)
end
local function hafennummer(b: CFrame, h: number, z: Zufall)
	schrift(b, wahl({ "DOCK 3", "407", "BLD 12", "PIER 9", "88" }, z), 5.4, math.min(2.6, h * 0.4), h * 0.6, 0.5, c(244, 240, 226))
end
local function rettungsring(b: CFrame, _h: number, _z: Zufall)
	pl(b, 2.8, 3, 0, 3, 0, 0.48, c(238, 236, 226), M.WoodPlanks)
	rund(b, 2.2, 0, 3, 0.45, 0.75, c(226, 74, 44), M.SmoothPlastic)
	rund(b, 1.1, 0, 3, 0.6, 0.78, c(238, 236, 226), M.SmoothPlastic)
	for _, s in { 0, PI / 2 } do pl(b, 2.24, 0.36, 0, 3, 0.5, 0.77, c(244, 242, 236), M.SmoothPlastic, s + PI / 4) end
end
local function schiffslampe(b: CFrame, h: number, _z: Zufall)
	local y = math.min(h - 1.2, 7)
	pl(b, 0.3, 0.3, 0, y + 0.9, 0, 0.9, DUNKEL, M.Metal)
	rohr(b, 0.9, 0.8, 0, y, 0.75, c(255, 208, 120), M.Neon)
	for _, k in { 0.55, -0.55 } do rohr(b, 0.2, 1.1, 0, y + k, 0.75, c(168, 124, 60), M.Metal) end
end

-- Je Welt eine Liste. breit: so viel Wand braucht es, hoch: ab dieser Wandhöhe, boden: steht unten (davor muss Platz sein), ganz: geht über die ganze Wandhöhe, schrift: nichts als Schrift (gibt es nur FA.SCHILDER-mal je Karte)
local BILDER: { [string]: { Bild } } = {
	hall = { { f = fabrikfenster, breit = 5.8, hoch = 7 }, { f = rolltor, breit = 5.8, hoch = 5.2, boden = true }, { f = rohrbuendel, breit = 3.2, hoch = 5, boden = true, ganz = true }, { f = nummer, schrift = true, breit = 5, hoch = 5 } },
	neon = { { f = leuchtschild, breit = 1.6, hoch = 6 }, { f = neonbild, breit = 4, hoch = 5 }, { f = neonwort, schrift = true, breit = 5.4, hoch = 6 }, { f = klimageraete, breit = 4, hoch = 6 } },
	moon = { { f = bullauge, breit = 3.6, hoch = 5 }, { f = luftschleuse, breit = 5.6, hoch = 5, boden = true }, { f = sonnensegel, breit = 5, hoch = 6 }, { f = mondnummer, schrift = true, breit = 5, hoch = 5 } },
	ice = { { f = eisbloecke, breit = 6.2, hoch = 4.5 }, { f = huettenfenster, breit = 3.8, hoch = 5 }, { f = eisbloecke, breit = 6.2, hoch = 4.5 }, { f = eisfahne, breit = 3, hoch = 7 }, { f = ski, breit = 3, hoch = 5.4, boden = true } },
	temple = { { f = maske, breit = 5, hoch = 7.5 }, { f = nische, breit = 4.4, hoch = 5.4, boden = true }, { f = schild, breit = 4, hoch = 6 }, { f = glyphen, breit = 2.4, hoch = 5 } },
	desert = { { f = erker, breit = 3.8, hoch = 8 }, { f = bogentuer, breit = 4, hoch = 6.4, boden = true }, { f = kacheln, breit = 5.4, hoch = 4.5 }, { f = balkon, breit = 4.8, hoch = 9 }, { f = markise, breit = 5.4, hoch = 6.4, boden = true } },
	lava = { { f = fratze, breit = 5, hoch = 7.5 }, { f = ofentor, breit = 4.6, hoch = 5, boden = true }, { f = eisenplatte, breit = 4.4, hoch = 4.5 }, { f = glutrohr, breit = 3, hoch = 6, boden = true, ganz = true }, { f = haken, breit = 4, hoch = 6, ganz = true } },
	sakura = { { f = mondfenster, breit = 4, hoch = 5 }, { f = rollbild, breit = 2.8, hoch = 5 }, { f = faecher, breit = 4.6, hoch = 6 }, { f = laternenpaar, breit = 4.6, hoch = 6 } },
	cave = { { f = stollen, breit = 5, hoch = 5.2, boden = true }, { f = erzader, breit = 6, hoch = 4.5 }, { f = pilzbank, breit = 3.4, hoch = 5 } },
	roof = { { f = blumenfenster, breit = 5.2, hoch = 5.4 }, { f = feuertreppe, breit = 5.6, hoch = 9 }, { f = wandbild, breit = 5.6, hoch = 6 }, { f = reklame, schrift = true, breit = 6.4, hoch = 7 }, { f = klimageraete, breit = 4, hoch = 6 } },
	port = { { f = containertuer, breit = 5.2, hoch = 5, boden = true }, { f = hafennummer, schrift = true, breit = 5.8, hoch = 5 }, { f = rettungsring, breit = 3.2, hoch = 5 }, { f = schiffslampe, breit = 2, hoch = 5 } },
}
BILDER.zmb = BILDER.hall
FA.BILDER = BILDER

FA.stellen = {} :: { { b: CFrame, breit: number, von: number, bis: number, steht: boolean } } -- wo beim letzten Bauen Bilder hinkamen (Detail nimmt dort alte Fenster weg)
FA.leer = 0 -- Plätze der letzten Karte, an denen trotz Bild nichts hängt (muss 0 sein)
FA.PLAETZE = 8 -- höchstens so viele Bilder auf einer Wandfläche
FA.GROSS = 40 -- ab so vielen Quadrat-Studs gilt eine Wandfläche als groß (für die Zählung)
FA.MAX = 600 -- seit R-2.9 mehr: Hinter den Bildern verschwindet alter Wandschmuck (Detail.dahinterWeg), die Karte bleibt gleich groß
FA.MAX_GROSS = 770
FA.MAX_FELD = 260

type Flaeche = { b: CFrame, L: number, h: number, i: number, p: any }

-- parts: Kartenteile; frei(x, z, rand, ausser): Höhe des höchsten Teils an dieser Stelle; stehen: Orte der Dinge am Wandfuß. Gibt die Zahl der großen Flächen zurück und wie viele davon ein Bild tragen.
function FA.bauen(neu: Bau, m: any, welt: string, akz: Color3, z: Zufall, hoehe: (x: number, zz: number, r: number, ausser: any?) -> number, stehen: { Vector3 }): (number, number)
	bau, akzent, schilder = neu, akz, 0
	FA.leer = 0
	FA.stellen = {}
	local liste = BILDER[welt] or BILDER.hall
	local W, H = m.w :: number, m.h :: number
	local zahl = 0
	local teile: { Part } = {} -- die Teile des Bildes, das gerade entsteht
	bau = function(name, form, size, cf, farbe, mat, eltern)
		zahl += 1
		local t = neu(name, form, size, cf, farbe, mat, eltern)
		table.insert(teile, t)
		return t
	end
	local max = if m.rk then FA.MAX_FELD elseif m.big then FA.MAX_GROSS else FA.MAX
	-- Alle Seiten der glatten Wände, große zuerst (dort sieht man die Leere am meisten)
	local flaechen: { Flaeche } = {}
	for i, p in m.parts :: { { any } } do
		if p[5] == 0 and p[6] >= 4.5 and not p[7] then
			local cx, cz = p[1] + p[3] / 2 - W / 2, p[2] + p[4] / 2 - H / 2
			for s = 1, 4 do
				local L = if s < 3 then p[3] else p[4]
				local tief = if s < 3 then p[4] else p[3]
				if L >= 2.4 then
					local b = CFrame.new(cx, 0, cz) * CFrame.Angles(0, ({ 0, PI, PI / 2, -PI / 2 })[s], 0) * CFrame.new(0, 0, tief / 2)
					local v = (b * CFrame.new(0, 0, 1)).Position
					if math.abs(v.X) < W / 2 - 1.5 and math.abs(v.Z) < H / 2 - 1.5 then table.insert(flaechen, { b = b, L = L, h = p[6], i = i * 4 + s, p = p }) end
				end
			end
		end
	end
	table.sort(flaechen, function(a: Flaeche, b: Flaeche)
		local u, v = a.L * a.h, b.L * b.h
		if math.abs(u - v) > 0.01 then return u > v end
		return a.i < b.i
	end)
	local geschmueckt: { [number]: boolean } = {}
	local da = 0
	local nr = math.floor(z() * #liste)
	-- Jede Fläche hat Plätze: nebeneinander je 6,4 Studs, übereinander je 7,5. In der ersten Runde bekommt jede Fläche ein Bild, dann die großen noch mehr.
	-- Ist an dieser Stelle der Wand Platz? Nichts davor, und was unten steht, kommt keinem Ding am Wandfuß in die Quere
	local function platz(b: CFrame, bild: Bild, unten: number, p: any): boolean
		for _, x in { -bild.breit / 2 + 0.4, 0, bild.breit / 2 - 0.4 } do
			local v = (b * CFrame.new(x, 0, 0.7)).Position
			local w = (b * CFrame.new(x, 0, 2.4)).Position
			if hoehe(v.X, v.Z, 0.1, p) > unten or (bild.boden and hoehe(w.X, w.Z, 0.6, p) > 0) then return false end
		end
		if bild.boden then
			local v = (b * CFrame.new(0, 0, 0.8)).Position
			for _, s in stehen do
				if (s - v).Magnitude < bild.breit / 2 + 1.7 then return false end
			end
		end
		return true
	end
	local reihen: { [number]: { any } } = {} -- je Wandfläche und Ebene die Bilder, die dort hängen
	local belegt: { [number]: boolean } = {} -- Spalten, in denen etwas über die ganze Höhe geht (Rohre, Leitern)
	for runde = 1, FA.PLAETZE do
		for _, fl in flaechen do
			if zahl >= max then break end
			local spalten = math.clamp(math.floor(fl.L / 6.4), 1, 4)
			local stock = math.clamp(math.floor(fl.h / 7.5), 1, 3)
			if runde > spalten * stock then continue end
			local ebene = (runde - 1) % stock
			local spalte = (math.floor((runde - 1) / stock) + fl.i) % spalten
			if belegt[fl.i * 8 + spalte] then continue end
			local breit = fl.L / spalten - 0.3
			local hoch = fl.h / stock
			local b = fl.b * CFrame.new(((spalte + 0.5) / spalten - 0.5) * fl.L, 0, 0)
			for versuch = 1, #liste do
				local bild = liste[1 + (nr + versuch) % #liste]
				if bild.schrift and schilder >= FA.SCHILDER then continue end -- sonst bliebe der Platz leer
				local h = if bild.ganz then fl.h else hoch
				if bild.breit <= breit and bild.hoch <= h and not (ebene > 0 and (bild.boden or bild.ganz)) and not (bild.ganz and stock > 1 and runde == 1 and spalten == 1) then
					if platz(b, bild, ebene * hoch, fl.p) then
						teile = {}
						bild.f(b * CFrame.new(0, ebene * hoch, 0), h, z)
						if #teile == 0 then FA.leer += 1 end
						local stelle = { b = b, breit = bild.breit, von = ebene * hoch, bis = ebene * hoch + h, steht = (bild.boden or bild.ganz) == true }
						table.insert(FA.stellen, stelle)
						local reihe = reihen[fl.i * 8 + ebene] or {}
						reihen[fl.i * 8 + ebene] = reihe
						table.insert(reihe, { fl = fl, bild = bild, stelle = stelle, teile = teile })
						nr += versuch
						if bild.ganz then belegt[fl.i * 8 + spalte] = true end
						if fl.L * fl.h >= FA.GROSS and not geschmueckt[fl.i] then
							geschmueckt[fl.i] = true
							da += 1
						end
						break
					end
				end
			end
		end
	end
	-- Hängt in einer Reihe nur ein Bild, rückt es in die Mitte der Wand (die Plätze daneben blieben leer, es hinge sonst schief)
	for _, reihe in reihen do
		local e = reihe[1]
		if #reihe > 1 or e.bild.ganz then continue end
		local imWeg = false -- ein Rohr oder eine Kette über die ganze Höhe bliebe sonst im Weg
		for s = 0, 3 do imWeg = imWeg or belegt[e.fl.i * 8 + s] == true end
		if imWeg then continue end
		local weg = e.fl.b.Position - e.stelle.b.Position
		if weg.Magnitude > 0.05 and platz(e.fl.b, e.bild, e.stelle.von, e.fl.p) then
			for _, t in e.teile do t.CFrame += weg end
			e.stelle.b = e.fl.b
		end
	end
	local grosse = 0
	for _, fl in flaechen do
		if fl.L * fl.h >= FA.GROSS then grosse += 1 end
	end
	return grosse, da
end

return FA
