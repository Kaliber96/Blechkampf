--!strict
-- Horizont (22.12.): die Landschaft hinter der Mauer, je Welt eine eigene – gestaffelt in nah, mittel und fern.
-- Je weiter weg, desto mehr verschwimmt die Farbe im Dunst. Alles ist Zierde und liegt ganz außerhalb des Spielfelds
-- (Kronen dicht hinter der Mauer dürfen in der Höhe hereinragen). Bausteine: Natur.luau.
local N = require(script.Parent.Natur)

local Ho = {}

local PI = math.pi
local M = Enum.Material
local c = Color3.fromRGB
local SCHWARZ, WEISS = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local WALZE, KUGEL, KEIL = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Wedge

type Zufall = () -> number

local W, H = 0, 0 -- Maße des Spielfelds
local GRUND = -0.8 -- Oberkante des Geländes hinter der Mauer
local dunst = WEISS
local z: Zufall = function() return 0.5 end
local gross = false
local rk = false
local meiden: ((x: number, zz: number) -> boolean)? = nil -- hier stehen Räume hinter der Mauer (Raum.luau)

-- Wo über den langen Mauern Tribünen stehen (Mitten entlang x) und wie lang sie sind – Detail.luau baut sie dort, der Horizont lässt den Platz frei
function Ho.tribuenen(breite: number, raketen: boolean?): ({ number }, number)
	local orte = if not raketen and breite > 190 then { -0.4, -0.2, 0.2, 0.4 } else { -0.27, 0.27 }
	local lang = math.clamp(breite * (if #orte > 2 then 0.15 else 0.2), 16, 30)
	local l = {}
	for i, u in orte do l[i] = math.sign(u) * math.max(math.abs(u) * breite, lang / 2 + 37) end
	return l, lang
end

local function dunkler(f: Color3, t: number): Color3
	return f:Lerp(SCHWARZ, t)
end
local function heller(f: Color3, t: number): Color3
	return f:Lerp(WEISS, t)
end
local function wahl(l: { any }): any
	return l[math.min(#l, 1 + math.floor(z() * #l))]
end
-- Farbverlauf in die Ferne: d = Abstand zur Mauer
local function fern(f: Color3, d: number): Color3
	return f:Lerp(dunst, math.clamp(d / 520, 0, 0.62))
end

-- Punkt hinter der Mauer: Richtung a von der Kartenmitte aus, d Studs hinter der Mauer. Dazu die Richtung nach außen (nx, nz).
local function ort(a: number, d: number): (number, number, number, number)
	local cx, cz = math.cos(a), math.sin(a)
	local tx, tz = (W / 2 + d) / math.max(1e-6, math.abs(cx)), (H / 2 + d) / math.max(1e-6, math.abs(cz))
	local t = math.min(tx, tz)
	if tx < tz then return cx * t, cz * t, math.sign(cx), 0 end
	return cx * t, cz * t, 0, math.sign(cz)
end
-- n Punkte rundum, leicht verschoben (nie gleichmäßig)
local function kranz(n: number, d: number, streu: number, ab: number, f: (x: number, zz: number, nx: number, nz: number, d: number, i: number) -> ())
	for i = 1, n do
		local a = ab + (i + (z() - 0.5) * 0.75) / n * PI * 2
		local dd = d + z() * streu
		local x, zz, nx, nz = ort(a, dd)
		-- Hinter einer Tribüne Abstand halten: Sonst wachsen Kronen durch die Stufen und verdecken die Zuschauer
		if nz ~= 0 and dd < 28 then
			local reihe, lang = Ho.tribuenen(W, rk)
			for _, tx in reihe do
				if math.abs(x - tx) < lang / 2 + 9 then
					dd = 28 + dd * 0.4
					zz = nz * (H / 2 + dd)
					break
				end
			end
		end
		local belegt = meiden
		if belegt and belegt(x, zz) then
			dd += 13
			x, zz = x + nx * 13, zz + nz * 13
		end
		f(x, zz, nx, nz, dd, i)
	end
end
-- Grundlage eines Bauwerks: steht am Boden, +Z zeigt zum Spielfeld
local function basis(x: number, zz: number, nx: number, nz: number, gier: number?): CFrame
	return CFrame.new(x, GRUND, zz) * CFrame.Angles(0, math.atan2(-nx, -nz) + (gier or 0), 0)
end
local function kasten(b: CFrame, n: string, sx: number, sy: number, sz: number, x: number, y: number, zz: number, f: Color3, m: Enum.Material, rx: number?, ry: number?, rz: number?): Part
	return N.teil(n, nil, Vector3.new(sx, sy, sz), b * CFrame.new(x, y, zz) * CFrame.Angles(0, ry or 0, 0) * CFrame.Angles(rx or 0, 0, rz or 0), f, m)
end
local function walze(b: CFrame, n: string, h: number, d: number, x: number, y: number, zz: number, f: Color3, m: Enum.Material): Part
	return N.teil(n, WALZE, Vector3.new(h, d, d), b * CFrame.new(x, y, zz) * CFrame.Angles(0, 0, PI / 2), f, m)
end
local function kugel(b: CFrame, n: string, d: number, x: number, y: number, zz: number, f: Color3, m: Enum.Material): Part
	return N.teil(n, KUGEL, Vector3.new(d, d, d), b * CFrame.new(x, y, zz), f, m)
end
-- Keil: hohe Seite nach +Z, ry dreht
local function keil(b: CFrame, n: string, sx: number, sy: number, sz: number, x: number, y: number, zz: number, f: Color3, m: Enum.Material, ry: number?): Part
	return N.teil(n, KEIL, Vector3.new(sx, sy, sz), b * CFrame.new(x, y, zz) * CFrame.Angles(0, ry or 0, 0), f, m)
end

-- Dreieck in der Ebene XY (wie eck in Weltding.luau): Winkel bei (x, y), l lang in Richtung w spitz zu, q breit nach links davon (q < 0: nach rechts)
local function eck(b: CFrame, n: string, t: number, x: number, y: number, zz: number, w: number, l: number, q: number, f: Color3, m: Enum.Material): Part
	local a, s = Vector3.new(math.cos(w), math.sin(w), 0), if q < 0 then -1 else 1
	local e = Vector3.new(-a.Y * s, a.X * s, 0)
	return N.teil(n, KEIL, Vector3.new(t, math.abs(q), l), b * CFrame.fromMatrix(Vector3.new(x, y, zz) + a * (l / 2) + e * (math.abs(q) / 2), a:Cross(e), e, -a), f, m)
end

-- Rauch: wenige große Teilchen. Heißt „Treiben“, damit Leistung.luau ihn auf Mittel und Niedrig abschaltet.
local function rauch(p: Part, f: Color3, groesse: number)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Treiben"
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(f)
	e.LightInfluence = 0.6
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, groesse), NumberSequenceKeypoint.new(1, groesse * 3.4) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.45), NumberSequenceKeypoint.new(1, 1) })
	e.Rate = 0.9
	e.Lifetime = NumberRange.new(9, 13)
	e.Speed = NumberRange.new(groesse * 0.5, groesse * 0.8)
	e.SpreadAngle = Vector2.new(9, 9)
	e.Acceleration = Vector3.new(groesse * 0.09, 0, 0)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-8, 8)
	e.EmissionDirection = Enum.NormalId.Top
	e.Parent = p
end
local function rauchquelle(x: number, y: number, zz: number, f: Color3, groesse: number)
	local p = N.teil("Rauchquelle", nil, Vector3.new(1, 1, 1), CFrame.new(x, y, zz), f, M.SmoothPlastic)
	p.Transparency = 1
	rauch(p, f, groesse)
end

-- Was sich in der Ferne bewegt, bewegt nur der eigene Rechner (src/client/Fernleben.luau). Hier entstehen die Teile (höchstens 18 je Karte);
-- er findet sie im Ordner „Fern“ an ihren Namen: „Vogel“ mit zwei „Vogelfluegel“, „Windfluegel“.
local bewegtes: Instance = nil :: any
local function voegel(n: number, hoch: number, f: Color3)
	for i = 1, n do
		local a = i / n * 0.9 + z() * 0.2
		local r = math.min(W, H) * 0.34
		local o = CFrame.new(math.cos(a) * r, hoch + (i % 3) * 1.6, math.sin(a) * r) * CFrame.Angles(0, -a, 0)
		N.teil("Vogel", nil, Vector3.new(0.4, 0.36, 1.5), o, f, M.SmoothPlastic).Parent = bewegtes
		for _, s in { -1, 1 } do N.teil("Vogelfluegel", nil, Vector3.new(1.7, 0.1, 0.7), o * CFrame.new(s, 0.1, 0), f, M.SmoothPlastic).Parent = bewegtes end
	end
end

-- ---------------------------------------------------------------------------------------------------------
-- Berge
-- ---------------------------------------------------------------------------------------------------------

type Fels = { f: { Color3 }, m: Enum.Material, kappe: Color3?, anteil: number? }

-- Ein Gipfel, der mit allen Füßen mindestens 8 Studs hinter der Mauer bleibt
local function berg(x: number, zz: number, nx: number, nz: number, h: number, art: Fels, d: number)
	local steil = { 0.8 + z() * 0.5, 0.8 + z() * 0.5, 0.8 + z() * 0.5 }
	local dreh = z() * PI * 2
	local g = N.gipfel(x, zz, h, dreh, steil, GRUND)
	local rein = 1e9
	for _, p in g.fuss do rein = math.min(rein, if nx ~= 0 then p.X * nx - W / 2 else p.Z * nz - H / 2) end
	if rein < 8 then g = N.gipfel(x + nx * (8 - rein), zz + nz * (8 - rein), h, dreh, steil, GRUND) end
	local kappe = art.kappe
	N.gipfelBauen("Berg", g, fern(N.zwischen(art.f[1], art.f[2], z), d), art.m, if kappe then fern(kappe, d * 0.6) else nil, (art.anteil or 0.42) * (0.8 + z() * 0.4))
end
-- Bergkette: große Gipfel mit kleineren Schultern daneben; Höhen in großen Wellen, damit es Täler und Gruppen gibt
local function kette(n: number, d: number, streu: number, h0: number, h1: number, art: Fels, schultern: number)
	local welle = z() * PI * 2
	kranz(n, d, streu, z(), function(x, zz, nx, nz, dd, i)
		local h = (h0 + z() * (h1 - h0)) * (0.86 + 0.26 * math.sin(i / n * PI * 6 + welle))
		berg(x, zz, nx, nz, h, art, dd)
		for k = 1, schultern do
			local s = (if (k + i) % 2 == 0 then 1 else -1) * h * (0.6 + z() * 0.5)
			berg(x - nz * s + nx * h * (z() - 0.6) * 0.4, zz + nx * s + nz * h * (z() - 0.6) * 0.4, nx, nz, h * (0.46 + z() * 0.26), art, dd)
		end
	end)
end
local function huegelkette(name: string, n: number, d: number, streu: number, h0: number, h1: number, f1: Color3, f2: Color3, m: Enum.Material, breit: number?)
	kranz(n, d, streu, z(), function(x, zz, nx, nz, dd)
		local h = h0 + z() * (h1 - h0)
		local fuss = math.min(h * (breit or 2.6), dd - 6) -- der Fuß bleibt hinter der Mauer
		N.huegel(name, x, zz, h, fuss, GRUND, fern(N.zwischen(f1, f2, z), dd), m)
	end)
end

-- ---------------------------------------------------------------------------------------------------------
-- Häuser der Skyline
-- ---------------------------------------------------------------------------------------------------------

-- Leuchtende Fenster an der Vorderseite: kleine Gruppen statt langer Bänder. n: Zahl der Gruppen
local function lichter(b: CFrame, breit: number, tief: number, h: number, f: Color3, n: number, hoch: number)
	for i = 1, n do
		local l = breit * (0.12 + z() * 0.3)
		local y = 6 + math.floor(z() * math.max(1, (h - 10) / 5)) * 5
		kasten(b, "Fenster", l, hoch, 0.3, (z() - 0.5) * (breit - l - 1), y, tief / 2 + 0.12, if i % 4 == 0 then heller(f, 0.3) else f, M.Neon)
	end
end
-- Hochhaus mit Rücksprüngen: jede Stufe schmaler; oben Schräge, Mast oder Aufbau
local function hochhaus(b: CFrame, breit: number, tief: number, h: number, f: Color3, m: Enum.Material, stufen: number, kopf: number)
	local y, bb, tt = 0, breit, tief
	for i = 1, stufen do
		local hh = h * (if stufen == 1 then 1 elseif i == 1 then 0.55 else 0.45 / (stufen - 1))
		kasten(b, "Hochhaus", bb, hh, tt, 0, y + hh / 2, 0, dunkler(f, (i - 1) * 0.06), m)
		y += hh
		if i < stufen then bb, tt = bb * 0.74, tt * 0.74 end
	end
	if kopf < 0.35 then
		keil(b, "Turmschraege", bb, bb * 0.5, tt, 0, y + bb * 0.25, 0, dunkler(f, 0.12), m, if kopf < 0.18 then 0 else PI)
	elseif kopf < 0.7 then
		kasten(b, "Dachaufbau", bb * 0.5, 3.4, tt * 0.5, bb * 0.12, y + 1.7, 0, dunkler(f, 0.25), m)
	else
		walze(b, "Mast", h * 0.24, 0.9, 0, y + h * 0.12, 0, dunkler(f, 0.3), M.Metal)
	end
	return y, bb, tt
end
local function warnlicht(b: CFrame, y: number)
	kugel(b, "Warnlicht", 1.5, 0, y, 0, c(255, 46, 40), M.Neon)
end

-- ---------------------------------------------------------------------------------------------------------
-- Die Welten
-- ---------------------------------------------------------------------------------------------------------

local WELT: { [string]: { dunst: Color3, bau: () -> () } } = {}

-- Gletscher: Alpen mit Schneekappen, verschneite Vorberge, Tannen hinter der Mauer
WELT.ice = { dunst = c(188, 214, 236), bau = function()
	local fels: Fels = { f = { c(92, 118, 150), c(126, 152, 182) }, m = M.Slate, kappe = c(246, 250, 255), anteil = 0.5 }
	kette(15, 270, 70, 90, 140, fels, 0)
	kette(13, 120, 40, 46, 78, fels, 1)
	-- einzelner hoher Gipfel als Landmarke
	local x, zz, nx, nz = ort(-PI / 2 + 0.35, 250)
	berg(x, zz, nx, nz, 178, { f = { c(84, 108, 142), c(100, 126, 160) }, m = M.Slate, kappe = c(250, 252, 255), anteil = 0.6 }, 200)
	huegelkette("Schneehuegel", 14, 46, 26, 13, 21, c(226, 236, 246), c(244, 249, 253), M.Snow, 2.4)
	kranz(if gross then 24 else 13, 8, 16, 0, function(tx, tz, tnx, tnz, d, i)
		N.tanne(tx, tz, 21 + z() * 13 + d * 0.3, c(84, 62, 48), { c(34, 74, 62), c(58, 104, 82) }, if i % 3 ~= 0 then c(244, 249, 253) else nil, z)
		if i % 3 == 0 then N.tanne(tx + tnz * 8 + tnx * 5, tz + tnx * 8 + tnz * 5, 17 + z() * 8, c(84, 62, 48), { c(38, 80, 66), c(62, 108, 84) }, c(244, 249, 253), z) end
	end)
end }

-- Tempel: Kegelfelsen im Dschungel, Stufenpyramide, Wasserfall
WELT.temple = { dunst = c(176, 212, 206), bau = function()
	kette(14, 280, 60, 70, 120, { f = { c(82, 122, 112), c(104, 142, 124) }, m = M.Grass }, 0)
	huegelkette("Dschungelhuegel", 15, 62, 60, 20, 34, c(58, 104, 52), c(94, 138, 66), M.LeafyGrass, 2)
	-- Kalkfelsen mit grünem Schopf
	kranz(7, 115, 70, 0.4, function(x, zz, _nx, _nz, d)
		local h, b = 46 + z() * 44, 20 + z() * 12
		local f = fern(c(170, 166, 140), d)
		local g = CFrame.new(x, GRUND, zz) * CFrame.Angles(0, z() * PI, 0)
		kasten(g, "Kalkfels", b, h, b * 0.8, 0, h / 2, 0, f, M.Limestone, 0.05, 0, 0.06)
		kasten(g, "Kalkfels", b * 0.8, h * 0.8, b * 0.9, b * 0.2, h * 0.4, b * 0.1, dunkler(f, 0.1), M.Limestone, -0.06, 0.7, 0.05)
		kugel(g, "Felsschopf", b * 1.2, 0, h - b * 0.34, 0, fern(c(78, 126, 60), d), M.LeafyGrass)
		kugel(g, "Felsschopf", b * 1.05, b * 0.3, h * 0.8 - b * 0.3, b * 0.12, fern(c(98, 146, 70), d), M.LeafyGrass)
	end)
	-- Stufenpyramide hinter der langen Mauer
	local x, zz, nx, nz = ort(-PI / 2 + 0.3, 74)
	local b = basis(x, zz, nx, nz, 0.12)
	local st = c(196, 180, 138)
	for i = 0, 6 do
		local g = 84 - i * 10.5
		kasten(b, "Pyramidenstufe", g, 8.4, g, 0, 4 + i * 8, 0, fern(dunkler(st, (i % 2) * 0.07), 70), M.Sandstone)
	end
	kasten(b, "Pyramidentreppe", 13, 2.4, 66, 0, 28.5, 29, fern(heller(st, 0.18), 70), M.Limestone, 0.995)
	kasten(b, "Pyramidentempel", 15, 9, 12, 0, 64, 0, fern(st, 70), M.Sandstone)
	kasten(b, "Pyramidentor", 5, 6, 0.6, 0, 62.6, 6.1, c(58, 48, 38), M.SmoothPlastic)
	kasten(b, "Pyramidenkamm", 13, 7, 3, 0, 72, -1, fern(c(178, 96, 64), 70), M.Sandstone)
	-- Wasserfall auf der anderen Seite
	local wx, wz, wnx, wnz = ort(PI / 2 + 0.25, 58)
	local w = basis(wx, wz, wnx, wnz, -0.1)
	for i = -1, 1 do kasten(w, "Kalkfels", 26, 50 - math.abs(i) * 12, 22, i * 21, 25 - math.abs(i) * 6, -math.abs(i) * 4, fern(dunkler(c(150, 148, 124), math.abs(i) * 0.1), 50), M.Limestone, 0, i * -0.3, 0) end
	for i = 0, 2 do kasten(w, "Wasserfall", 7 - i * 1.8, 48 - i * 3, 0.6, i * 1.2 - 1, 24, 11.4 + i * 0.4, heller(c(150, 206, 220), i * 0.3), M.SmoothPlastic).Reflectance = 0.1 end
	for i = -1, 1 do kugel(w, "Felsschopf", 25, i * 22, 43 - math.abs(i) * 11, -2, fern(N.zwischen(c(70, 118, 56), c(104, 150, 72), z), 50), M.LeafyGrass) end
	-- Dschungelbäume dicht hinter der Mauer
	kranz(if gross then 19 else 13, 9, 14, 0.2, function(tx, tz)
		N.laubbaum(tx, tz, 23 + z() * 10, c(104, 80, 56), { c(48, 96, 44), c(126, 168, 74) }, 5, z)
	end)
	voegel(5, 38, c(220, 70, 60))
end }

-- Wüste: Dünen mit scharfem Grat, Tafelberge mit Schichten, Pyramiden im Dunst, Palmen
WELT.desert = { dunst = c(242, 212, 170), bau = function()
	local sand, sand2 = c(230, 184, 120), c(214, 160, 98)
	huegelkette("Duene", 15, 60, 70, 13, 23, sand, sand2, M.Sand, 3.4)
	huegelkette("Duene", 11, 230, 60, 50, 74, sand, c(232, 190, 134), M.Sand, 3)
	-- Sicheldünen: helle Luvseite, dunkle Leeseite
	kranz(8, 92, 40, 0.7, function(x, zz, nx, nz, d)
		local h, b = 24 + z() * 14, 46 + z() * 24
		local tx, tz = -nz, nx
		local s = if z() < 0.5 then 1 else -1
		local spitze = Vector3.new(x, GRUND + h, zz)
		local links = Vector3.new(x - tx * b, GRUND - 1, zz - tz * b)
		local rechts = Vector3.new(x + tx * b, GRUND - 1, zz + tz * b)
		local vorn = Vector3.new(x + tx * b * 0.3 * s - nx * h * 1.5, GRUND - 1, zz + tz * b * 0.3 * s - nz * h * 1.5)
		N.dreieck("Duenenhang", spitze, links, vorn, fern(if s > 0 then heller(sand, 0.12) else dunkler(sand2, 0.14), d), M.Sand)
		N.dreieck("Duenenhang", spitze, vorn, rechts, fern(if s > 0 then dunkler(sand2, 0.14) else heller(sand, 0.12), d), M.Sand)
	end)
	-- Tafelberge: Schutthang, Wand aus zwei verdrehten Blöcken, Deckschicht
	kranz(7, 150, 70, 0.2, function(x, zz, _nx, _nz, d)
		local b, h = 34 + z() * 34, 40 + z() * 34
		local g = CFrame.new(x, GRUND, zz) * CFrame.Angles(0, z() * PI, 0)
		local f = N.zwischen(c(186, 98, 62), c(204, 124, 78), z)
		for i = 0, 1 do
			local bb = b * (1 - i * 0.12)
			kasten(g, "Tafelberg", bb, h, bb * 0.66, 0, h / 2, 0, fern(dunkler(f, i * 0.08), d), M.Sandstone, 0, i * 0.8, 0)
			kasten(g, "Felsband", bb * 1.03, h * 0.13, bb * 0.69, 0, h * (0.56 + i * 0.02), 0, fern(heller(f, 0.22), d), M.Sandstone, 0, i * 0.8, 0)
			kasten(g, "Deckschicht", bb * 1.05, h * 0.1, bb * 0.71, 0, h * (0.98 + i * 0.012), 0, fern(dunkler(f, 0.2), d), M.Sandstone, 0, i * 0.8, 0)
		end
		N.huegel("Schutthang", x, zz, h * 0.34, b * 0.95, GRUND, fern(c(214, 152, 98), d), M.Sand)
	end)
	-- drei Pyramiden auf einer Seite, ein Felsbogen auf der anderen
	for i = 0, 2 do
		local x, zz, nx, nz = ort(-PI / 2 - 0.5 + i * 0.32, 210 + i * 26)
		local h = 96 - i * 22
		if rk then -- Raketenfeld: keine Pyramiden, sondern verwitterte Felsen (auf „Mittel“ und „Hoch“ steht dort Gelände: client/Feldland.luau)
			local g, f = CFrame.new(x, GRUND, zz) * CFrame.Angles(0, i * 1.1 + 0.4, 0), c(176, 116, 82)
			kasten(g, "Tafelberg", h * 0.9, h * 0.62, h * 0.6, 0, h * 0.31, 0, fern(f, 190), M.Sandstone, 0, 0.3, 0.05)
			kasten(g, "Felsband", h * 0.95, h * 0.1, h * 0.66, h * 0.02, h * 0.4, 0, fern(heller(f, 0.22), 190), M.Sandstone, 0, 0.3, 0.05)
			kasten(g, "Tafelberg", h * 0.44, h * 0.96, h * 0.4, -h * 0.16, h * 0.46, h * 0.05, fern(dunkler(f, 0.1), 190), M.Sandstone, 0.04, -0.5, 0.06)
			N.huegel("Schutthang", x, zz, h * 0.26, h * 0.85, GRUND, fern(c(214, 152, 98), 190), M.Sand)
			continue
		end
		local r = h * 0.9
		local o = Vector3.new(x, GRUND + h, zz)
		local function ecke(w: number): Vector3
			local a = math.atan2(-nz, -nx) + w
			return Vector3.new(x + math.cos(a) * r, GRUND - 1, zz + math.sin(a) * r)
		end
		N.dreieck("Pyramide", o, ecke(-1.35), ecke(0.22), fern(c(236, 198, 138), 190), M.Sandstone)
		N.dreieck("Pyramide", o, ecke(0.22), ecke(1.79), fern(c(190, 144, 94), 190), M.Sandstone)
	end
	local x, zz, nx, nz = ort(PI / 2 - 0.3, 76)
	local b = basis(x, zz, nx, nz, 0.25)
	local fels = fern(c(196, 108, 68), 70)
	kasten(b, "Felsbogen", 15, 40, 16, -21, 18, 0, fels, M.Sandstone, 0, 0.2, -0.16)
	kasten(b, "Felsbogen", 13, 36, 15, 20, 16, 0, dunkler(fels, 0.08), M.Sandstone, 0, -0.2, 0.2)
	kasten(b, "Felsbogen", 30, 10, 14, -9, 40, 0, heller(fels, 0.06), M.Sandstone, 0, 0.1, 0.22)
	kasten(b, "Felsbogen", 26, 9, 13, 10, 39.6, 0, fels, M.Sandstone, 0, -0.1, -0.3)
	N.huegel("Schutthang", x, zz, 9, 40, GRUND, fern(sand2, 60), M.Sand)
	kranz(if gross then 11 else 8, 9, 12, 0.5, function(tx, tz)
		if rk then -- Raketenfeld: dürre Dornbäume statt Palmen
			N.dornbaum(tx, tz, 24 + z() * 8, c(98, 80, 62), { c(106, 112, 74), c(124, 124, 84), c(90, 100, 68) }, z)
			return
		end
		N.palme(tx, tz, 24 + z() * 8, 6, c(150, 112, 74), { c(86, 134, 62), c(132, 168, 82) }, z)
	end)
	voegel(3, 46, c(60, 48, 44))
end }

-- Lava: schwarze Zacken mit glühenden Graten, ein großer Vulkan mit Rauchfahne
WELT.lava = { dunst = c(92, 34, 22), bau = function()
	local fels: Fels = { f = { c(74, 60, 62), c(96, 78, 76) }, m = M.Basalt }
	kette(14, 250, 70, 80, 130, { f = { c(66, 50, 54), c(82, 60, 60) }, m = M.Basalt }, 0)
	kette(14, 100, 50, 38, 72, fels, 1)
	-- der große Vulkan: Kegel aus Flächen, Lavaströme in den Falten, Glut im Krater
	local x, zz, nx, nz = ort(-PI / 2 + 0.3, 190)
	local h, r, k = 132, 150, 30
	local n = 7
	local function rand(i: number, radius: number, y: number): Vector3
		local a = math.atan2(-nz, -nx) + (i / n - 0.5) * PI * 1.15
		local wackel = 1 + math.sin(i * 2.7) * 0.07
		return Vector3.new(x + math.cos(a) * radius * wackel, GRUND + y + math.sin(i * 4.1) * (if y > 50 then 5 else 0), zz + math.sin(a) * radius * wackel)
	end
	for i = 0, n - 1 do
		local a, b, u, v = rand(i, k, h), rand(i + 1, k, h), rand(i, r * (0.8 + (i % 2) * 0.12), -1), rand(i + 1, r * (0.8 + ((i + 1) % 2) * 0.12), -1)
		local f = fern(if i % 2 == 0 then c(98, 78, 76) else c(70, 54, 56), 120)
		N.dreieck("Vulkanhang", a, u, b, f, M.Basalt)
		N.dreieck("Vulkanhang", b, u, v, dunkler(f, 0.1), M.Basalt)
		if i % 2 == 1 or i == 2 then
			local halb = a:Lerp(u, 0.45 + z() * 0.3)
			N.stab("Lavastrom", a, halb, 4.4, c(255, 104, 30), M.Neon)
			N.stab("Lavastrom", halb, halb:Lerp(u, 0.45) + Vector3.new(4, 1, 0), 2.8, c(255, 140, 50), M.Neon)
		end
	end
	for i = 0, 3 do kasten(CFrame.new(x, GRUND + h - 6, zz) * CFrame.Angles(0, i * PI / 4, 0), "Kraterglut", 50, 2.8, 2.8, 0, 0, 0, c(255, 150, 60), M.Neon) end
	rauchquelle(x, h + 4, zz, c(120, 74, 64), 26)
	-- glühende Risse an einigen Zacken, verkohlte Bäume hinter der Mauer
	kranz(9, 40, 22, 0.3, function(tx, tz, _a, _b, d)
		N.huegel("Schlackenhuegel", tx, tz, 13 + z() * 9, 30, GRUND, fern(c(70, 56, 58), d), M.Basalt)
		N.stab("Glutriss", Vector3.new(tx - 9, GRUND + 13, tz - 5), Vector3.new(tx + 5 + z() * 5, GRUND + 20 + z() * 4, tz + 3), 1.1, c(255, 110, 34), M.Neon)
	end)
	kranz(if gross then 13 else 9, 8, 12, 0.1, function(tx, tz) N.kahlbaum(tx, tz, 22 + z() * 8, c(64, 50, 48), z) end)
end }

-- Kirschgarten: der große Schneeberg, blaue Hügelketten, Kirschbäume
WELT.sakura = { dunst = c(214, 214, 236), bau = function()
	huegelkette("Blauer Huegel", 13, 260, 50, 48, 76, c(108, 134, 172), c(128, 152, 188), M.Grass, 2.8)
	huegelkette("Gruener Huegel", 14, 70, 60, 19, 32, c(98, 142, 92), c(140, 172, 108), M.LeafyGrass, 2.4)
	-- der Berg: geschwungene Flanke aus zwei Stufen, oben Schnee mit gezackter Kante
	local x, zz, nx, nz = ort(-PI / 2 + 0.28, 300)
	local n = 8
	local function rand(i: number, radius: number, y: number): Vector3
		local a = math.atan2(-nz, -nx) + (i / n - 0.5) * PI * 1.1
		return Vector3.new(x + math.cos(a) * radius, GRUND + y, zz + math.sin(a) * radius)
	end
	for i = 0, n - 1 do
		local f = fern(if i % 2 == 0 then c(92, 112, 158) else c(78, 98, 144), 130)
		local s = fern(if i % 2 == 0 then c(250, 251, 255) else c(226, 232, 246), 60)
		local y0, y1 = 108 + (i % 2) * 17, 108 + ((i + 1) % 2) * 17
		local a0, a1 = rand(i, 15, 172), rand(i + 1, 15, 172)
		local b0, b1 = rand(i, 15 + (172 - y0) * 0.82, y0), rand(i + 1, 15 + (172 - y1) * 0.82, y1)
		N.dreieck("Schneegipfel", a0, b0, a1, s, M.Snow)
		N.dreieck("Schneegipfel", a1, b0, b1, dunkler(s, 0.04), M.Snow)
		local u0, u1 = rand(i, 200, -1), rand(i + 1, 200, -1)
		N.dreieck("Schneeberg", b0, u0, b1, f, M.Slate)
		N.dreieck("Schneeberg", b1, u0, u1, dunkler(f, 0.05), M.Slate)
	end
	-- kleines Dorf am Hang gegenüber
	for i = 0, 3 do
		local vx, vz, vnx, vnz = ort(PI / 2 - 0.5 + i * 0.23, 60 + (i % 2) * 16)
		local b = basis(vx, vz, vnx, vnz, z() * 0.6 - 0.3) * CFrame.new(0, 14 + (i % 3) * 5, 0)
		kasten(b, "Dorfhaus", 13, 9, 9, 0, 0, 0, fern(c(244, 236, 220), 50), M.Plaster)
		for _, s in { 0, PI } do keil(b * CFrame.Angles(0, s, 0), "Dorfdach", 16, 5, 6.4, 0, 7, -3.2, fern(c(74, 88, 108), 50), M.Slate) end
		N.huegel("Gruener Huegel", vx, vz, 16 + (i % 3) * 5, 40, GRUND, fern(N.zwischen(c(104, 148, 96), c(134, 170, 106), z), 50), M.LeafyGrass)
	end
	kranz(if gross then 20 else 14, 8, 15, 0, function(tx, tz, _a, _b, _d, i)
		local rosa = i % 4 == 0
		N.laubbaum(tx, tz, 21 + z() * 9, c(98, 66, 52), if rosa then { c(226, 226, 232), c(255, 246, 250) } else { c(236, 138, 180), c(255, 206, 224) }, 6, z)
	end)
	voegel(4, 40, c(246, 246, 250))
end }

-- Dachgarten: Stadt am Abend – Backsteinhäuser mit Giebeln, Glastürme, Fernsehturm und Dom
WELT.roof = { dunst = c(226, 206, 204), bau = function()
	huegelkette("Stadthuegel", 9, 330, 40, 50, 74, c(118, 142, 150), c(134, 156, 156), M.Grass, 3)
	-- ferne Türme
	kranz(18, 170, 90, 0, function(x, zz, nx, nz, d)
		local f = fern(N.zwischen(c(150, 168, 190), c(206, 186, 172), z), d)
		local b = basis(x, zz, nx, nz, z() - 0.5)
		hochhaus(b, 18 + z() * 14, 16 + z() * 10, 62 + z() * 74, f, M.Concrete, 1 + math.floor(z() * 3), z())
	end)
	-- nahe Häuser, drei Arten
	kranz(17, 22, 34, 0.3, function(x, zz, nx, nz, d, i)
		local b = basis(x, zz, nx, nz, (z() - 0.5) * 0.3)
		local breit, tief = 19 + z() * 9, 15 + z() * 5
		if i % 3 == 0 then
			-- Glasturm mit Bändern
			local h = 46 + z() * 26
			local f = fern(N.zwischen(c(120, 170, 200), c(150, 190, 206), z), d)
			hochhaus(b, breit, tief, h, f, M.SmoothPlastic, 2, z())
			for e = 1, 5 do kasten(b, "Fensterband", breit + 0.3, 0.9, tief + 0.3, 0, h * 0.55 * e / 5.4, 0, fern(c(226, 232, 236), d), M.Concrete) end
		else
			-- Wohnhaus: Giebel- oder Flachdach, Fensterreihen, Schornstein
			local h = 24 + z() * 15
			local f = fern(wahl({ c(186, 104, 82), c(214, 184, 144), c(172, 92, 78), c(226, 206, 180), c(150, 118, 108) }), d)
			kasten(b, "Stadthaus", breit, h, tief, 0, h / 2, 0, f, M.Brick)
			local dach = fern(wahl({ c(112, 70, 62), c(92, 98, 112), c(134, 82, 64) }), d)
			if i % 3 == 1 then
				for _, s in { 0, PI } do keil(b * CFrame.Angles(0, s, 0), "Stadtdach", breit + 1.4, 8, tief / 2 + 0.8, 0, h + 4, -tief / 4 - 0.4, dach, M.RoofShingles) end
			else
				kasten(b, "Dachkante", breit + 1, 1.2, tief + 1, 0, h + 0.5, 0, fern(c(232, 224, 208), d), M.Concrete)
				walze(b, "Wassertank", 5, 5.4, breit * 0.2, h + 4.6, 0, fern(c(150, 108, 74), d), M.WoodPlanks)
				kugel(b, "Dachbaum", 6 + z() * 2, -breit * 0.26, h + 3, 1, fern(c(96, 148, 78), d), M.LeafyGrass)
			end
			kasten(b, "Schornstein", 2, 5, 2, -breit * 0.36, h + 5.4, -2, dunkler(f, 0.2), M.Brick)
			for e = 0, 2 do
				if h - 3 - e * 6 > 12 then kasten(b, "Fensterreihe", breit * 0.8, 2.6, 0.3, 0, h - 4 - e * 6, tief / 2 + 0.1, fern(c(92, 126, 152), d), M.SmoothPlastic) end
			end
			for s = -1, 1 do kasten(b, "Lisene", 1.2, h, 0.5, s * breit * 0.27, h / 2, tief / 2 + 0.2, heller(f, 0.12), M.Brick) end
		end
	end)
	-- Fernsehturm
	local x, zz, nx, nz = ort(-PI / 2 + 0.4, 130)
	local b = basis(x, zz, nx, nz)
	local grau = fern(c(224, 222, 218), 90)
	walze(b, "Fernsehturm", 70, 12, 0, 34, 0, grau, M.Concrete)
	walze(b, "Fernsehturm", 70, 8, 0, 96, 0, grau, M.Concrete)
	kugel(b, "Turmkugel", 26, 0, 128, 0, fern(c(196, 208, 218), 90), M.Metal)
	walze(b, "Kugelband", 3.4, 26.8, 0, 128, 0, fern(c(110, 130, 150), 90), M.SmoothPlastic)
	for i = 0, 2 do walze(b, "Turmantenne", 16, 4 - i * 1.2, 0, 148 + i * 15, 0, if i % 2 == 0 then fern(c(214, 74, 60), 60) else grau, M.Metal) end
	warnlicht(b, 188)
	-- Dom
	local dx, dz, dnx, dnz = ort(PI / 2 + 0.35, 66)
	local dom = basis(dx, dz, dnx, dnz, 0.1)
	local putz, kupfer = fern(c(226, 208, 176), 60), fern(c(112, 170, 150), 60)
	kasten(dom, "Dom", 44, 30, 28, 0, 15, 0, putz, M.Limestone)
	walze(dom, "Domtrommel", 13, 25, 0, 35, 0, heller(putz, 0.1), M.Limestone)
	kugel(dom, "Domkuppel", 27, 0, 42, 0, kupfer, M.Metal)
	walze(dom, "Domlaterne", 10, 4.6, 0, 58, 0, c(236, 190, 92), M.Metal)
	for _, s in { -1, 1 } do
		kasten(dom, "Domturm", 9, 50, 9, s * 24, 25, 6, putz, M.Limestone)
		kugel(dom, "Turmhaube", 10.4, s * 24, 50.5, 6, kupfer, M.Metal)
		walze(dom, "Turmspitze", 9, 1, s * 24, 59, 6, c(236, 190, 92), M.Metal)
	end
	voegel(5, 34, c(84, 86, 96))
end }

-- Werkhallen: Sheddächer, Schlote mit Rauch, Kühlturm, Gasometer, dahinter die Stadt bei Nacht
WELT.hall = { dunst = c(34, 42, 74), bau = function()
	kranz(20, 190, 90, 0, function(x, zz, nx, nz, d, i)
		local b = basis(x, zz, nx, nz, z() - 0.5)
		local h, breit, tief = 50 + z() * 70, 20 + z() * 16, 16 + z() * 8
		local y, bb, tt = hochhaus(b, breit, tief, h, fern(N.zwischen(c(94, 100, 128), c(116, 98, 104), z), d), M.Concrete, 1 + math.floor(z() * 2.4), z())
		lichter(b, breit, tief, h * 0.55, c(255, 206, 130), 2, 1.6)
		if i % 4 == 0 then lichter(b, bb, tt, y, c(150, 200, 255), 1, 1.6) end
		if i % 5 == 0 then warnlicht(b, y + 4) end
	end)
	local ziegel = { c(142, 98, 84), c(112, 112, 128), c(128, 112, 104) }
	kranz(15, 22, 30, 0.2, function(x, zz, nx, nz, d, i)
		local b = basis(x, zz, nx, nz, (z() - 0.5) * 0.24)
		local breit, tief = 26 + z() * 14, 18
		local f = fern(wahl(ziegel), d)
		if i % 3 ~= 2 then
			-- Halle mit Sägezahndach, Glasflächen leuchten
			local h = 21 + z() * 9
			kasten(b, "Fabrikhalle", breit, h, tief, 0, h / 2, 0, f, M.Brick)
			for s = 0, 2 do keil(b * CFrame.new((s - 1) * breit / 3, h + 3, 0) * CFrame.Angles(0, PI / 2, 0), "Sheddach", tief, 6, breit / 3 - 0.3, 0, 0, 0, dunkler(f, 0.25), M.Metal) end
			for s = 0, 2 do
				if z() < 0.75 then kasten(b, "Hallenfenster", breit * 0.22, 2.8, 0.3, (s - 1) * breit / 3, h - 3.4, tief / 2 + 0.12, wahl({ c(255, 196, 110), c(255, 222, 160), c(150, 190, 220) }), M.Neon) end
			end
			if i % 2 == 0 then
				-- Schlot: nach oben schlanker, rot-weißer Kopf
				local hs = 52 + z() * 24
				local sx = breit * 0.34
				walze(b, "Schornstein", hs * 0.5, 6, sx, hs * 0.25, -tief * 0.7, fern(c(132, 100, 90), d), M.Brick)
				walze(b, "Schornstein", hs * 0.5, 4.6, sx, hs * 0.75, -tief * 0.7, fern(c(150, 112, 100), d), M.Brick)
				walze(b, "Schornsteinring", hs * 0.08, 4.9, sx, hs * 0.92, -tief * 0.7, c(206, 60, 48), M.Concrete)
				walze(b, "Schornsteinring", hs * 0.08, 4.9, sx, hs * 0.76, -tief * 0.7, c(226, 222, 214), M.Concrete)
				if i % 4 == 0 then
					local o = (b * CFrame.new(sx, hs + 1, -tief * 0.7)).Position
					rauchquelle(o.X, o.Y, o.Z, c(120, 126, 150), 9)
				end
			end
		else
			-- Tanklager: zwei Kugeltanks auf Beinen, Rohrbrücke
			for s = -1, 1, 2 do
				kugel(b, "Kugeltank", 16, s * 10, 21, 0, fern(c(150, 158, 178), d), M.Metal)
				walze(b, "Tankring", 0.8, 16.6, s * 10, 21, 0, fern(c(96, 104, 126), d), M.Metal)
				for t = -1, 1, 2 do walze(b, "Tankbein", 21, 1, s * 10 + t * 5.5, 10, 3, fern(c(96, 104, 126), d), M.Metal) end
			end
			kasten(b, "Rohrbruecke", 40, 1.4, 1.4, 0, 28, -2, c(206, 118, 52), M.Metal)
			kugel(b, "Warnlicht", 1.2, 10, 29.6, 0, c(255, 170, 60), M.Neon)
		end
	end)
	-- Kühlturm und Gasometer als Landmarken
	local x, zz, nx, nz = ort(-PI / 2 - 0.35, 92)
	local b = basis(x, zz, nx, nz)
	for i, d in { 54, 46, 40, 38, 41 } do walze(b, "Kuehlturm", 15, d, 0, -7 + i * 14.6, 0, fern(dunkler(c(160, 160, 172), (i % 2) * 0.05), 60), M.Concrete) end
	walze(b, "Kuehlturmrand", 2, 42.4, 0, 73, 0, fern(c(206, 70, 56), 30), M.Concrete)
	for i = 0, 2 do warnlicht(b * CFrame.Angles(0, i * 0.9 - 0.9, 0) * CFrame.new(0, 0, 20.6), 70) end
	rauchquelle(x, 78, zz, c(150, 158, 184), 26)
	local gx, gz, gnx, gnz = ort(PI / 2 - 0.3, 48)
	local g = basis(gx, gz, gnx, gnz)
	walze(g, "Gasometer", 46, 42, 0, 23, 0, fern(c(108, 118, 146), 40), M.Metal)
	kugel(g, "Gasometerdach", 60, 0, 22, 0, fern(c(88, 98, 126), 40), M.Metal)
	for i = -2, 2 do kasten(g * CFrame.Angles(0, i * 0.5, 0), "Gasometerpfeiler", 1.6, 54, 1.6, 0, 27, 21.4, fern(c(150, 158, 178), 30), M.Metal) end
	for i = 0, 2 do walze(g, "Gasometerring", 1.2, 43.4, 0, 12 + i * 16, 0, fern(c(150, 158, 178), 30), M.Metal) end
end }

-- Neonstadt: dichte Türme mit Rücksprüngen, Leuchtkanten, Nadelturm
WELT.neon = { dunst = c(64, 30, 104), bau = function()
	local FARBEN = { c(255, 70, 220), c(70, 226, 255), c(150, 110, 255), c(255, 180, 80) }
	kranz(20, 200, 90, 0, function(x, zz, nx, nz, d, i)
		local b = basis(x, zz, nx, nz, z() - 0.5)
		local breit, tief, h = 20 + z() * 12, 16, 80 + z() * 90
		hochhaus(b, breit, tief, h, fern(N.zwischen(c(70, 60, 116), c(52, 58, 108), z), d), M.Metal, 1 + math.floor(z() * 2.6), z())
		lichter(b, breit, tief, h * 0.55, wahl(FARBEN), if i % 2 == 0 then 2 else 1, 1.4)
	end)
	kranz(17, 24, 46, 0.15, function(x, zz, nx, nz, d, i)
		if nx ~= 0 and math.abs(zz) < 26 then x = nx * (W / 2 + math.max(d, 54)) end -- dort steht der Wolkenkratzer mit dem großen Tier des Teams (Weltding.wahrzeichen): kein Haus davor oder darin
		local b = basis(x, zz, nx, nz, (z() - 0.5) * 0.4)
		local breit, tief, h = 17 + z() * 11, 15 + z() * 5, 48 + z() * 46
		local f = fern(N.zwischen(c(86, 72, 138), c(62, 68, 126), z), d)
		local licht = wahl(FARBEN)
		local y, bb, tt = hochhaus(b, breit, tief, h, f, M.Metal, 2 + i % 2, z())
		lichter(b, breit, tief, h * 0.55, if i % 2 == 0 then c(255, 222, 170) else c(170, 220, 255), 4, 1.3)
		-- Leuchtkanten vorn, Lichtring am ersten Rücksprung
		for _, s in { -1, 1 } do kasten(b, "Neonkante", 0.5, h * 0.55, 0.5, s * breit / 2, h * 0.275, tief / 2, licht, M.Neon) end
		kasten(b, "Neonsims", breit + 0.4, 0.5, tief + 0.4, 0, h * 0.55, 0, licht, M.Neon)
		if i % 3 == 0 then
			-- Leuchtreklame hochkant
			kasten(b, "Reklame", 5, h * 0.3, 0.8, breit * 0.3, h * 0.34, tief / 2 + 1, fern(c(44, 34, 80), 0), M.Metal)
			for k = 0, 2 do eck(b, "Reklameschrift", 1, breit * 0.3 + 2.35 - k * 1.05, h * 0.47, tief / 2 + 1, -PI / 2 - 0.12, h * (0.24 - math.abs(k - 1) * 0.05), 0.95, FARBEN[i % 4 + 1], M.Neon) end -- drei Krallenhiebe
		elseif i % 3 == 1 then
			kasten(b, "Neonsims", bb + 0.4, 0.5, tt + 0.4, 0, y, 0, wahl(FARBEN), M.Neon)
		end
	end)
	-- Nadelturm mit Aussichtsring
	local x, zz, nx, nz = ort(-PI / 2 + 0.32, 100)
	local b = basis(x, zz, nx, nz)
	for i = 0, 2 do walze(b, "Nadelturm", 46, 11 - i * 3, 0, 22 + i * 44, 0, c(84, 74, 138), M.Metal) end
	walze(b, "Aussichtsring", 5, 32, 0, 112, 0, c(66, 58, 112), M.Metal)
	walze(b, "Aussichtsring", 4, 24, 0, 117, 0, c(90, 80, 146), M.Metal)
	for i = 0, 7 do kasten(b * CFrame.Angles(0, i * PI / 4, 0), "Ringlicht", 12.4, 0.9, 0.6, 0, 112, 15.2, c(70, 226, 255), M.Neon) end
	for i = -1, 1 do kasten(b * CFrame.Angles(0, i * 0.9, 0), "Turmlinie", 0.7, 100, 0.7, 0, 54, 5.2, c(255, 70, 220), M.Neon) end
	walze(b, "Nadelspitze", 40, 1.6, 0, 150, 0, c(120, 110, 180), M.Metal)
	warnlicht(b, 171)
	-- Hochbahn hinter der anderen Mauer
	local gx, gz, gnx, gnz = ort(PI / 2, 15)
	local g = basis(gx, gz, gnx, gnz)
	kasten(g, "Hochbahn", W * 0.86, 2.2, 5, 0, 24, 0, c(70, 62, 118), M.Metal)
	kasten(g, "Bahnlicht", W * 0.86, 0.4, 0.4, 0, 23.4, 2.7, c(70, 226, 255), M.Neon)
	for i = -2, 2 do walze(g, "Bahnpfeiler", 24, 2.6, i * W * 0.2, 11.5, 0, c(58, 52, 98), M.Metal) end
	for i = 0, 3 do
		kasten(g, "Bahnwagen", 17, 5, 4, i * 18 - 30, 27.8, 0, c(214, 210, 236), M.Metal)
		kasten(g, "Bahnfenster", 14, 1.5, 4.2, i * 18 - 30, 28.6, 0, c(255, 226, 170), M.Neon)
	end
end }

-- Mond: Kraterränder, graue Gipfel vor schwarzem Himmel, Station mit Kuppeln und Startrampe
WELT.moon = { dunst = c(44, 50, 70), bau = function()
	local fels: Fels = { f = { c(120, 124, 136), c(148, 152, 164) }, m = M.Slate }
	kette(14, 260, 60, 60, 105, { f = { c(104, 108, 122), c(128, 132, 146) }, m = M.Slate }, 0)
	kette(12, 100, 50, 32, 58, fels, 1)
	huegelkette("Mondhuegel", 13, 42, 26, 13, 20, c(128, 132, 144), c(152, 156, 168), M.Slate, 2.4)
	-- Station: Kuppeln, Röhren, Solarfelder
	for i = 0, 3 do
		local x, zz, nx, nz = ort(PI / 2 - 0.55 + i * 0.36, 26 + (i % 2) * 10)
		local b = basis(x, zz, nx, nz)
		local d = 32 - (i % 3) * 5
		kugel(b, "Stationskuppel", d, 0, 7, 0, c(214, 220, 232), M.Metal)
		walze(b, "Kuppelring", 1.4, d + 0.8, 0, 8, 0, c(110, 120, 142), M.Metal)
		for k = -1, 1 do kasten(b * CFrame.new(0, 7, 0) * CFrame.Angles(-0.75, k * 0.5, 0), "Kuppelfenster", 3, 1.8, 0.4, 0, 0, d / 2, c(255, 220, 150), M.Neon) end
		if i < 3 then
			local q = N.teil("Stationsroehre", WALZE, Vector3.new(34, 6, 6), b * CFrame.new(20, 17, 2), c(190, 196, 210), M.Metal)
			q.Reflectance = 0.05
		end
	end
	-- Startrampe
	local x, zz, nx, nz = ort(-PI / 2 + 0.35, 64)
	local b = basis(x, zz, nx, nz)
	walze(b, "Rakete", 58, 12, 0, 36, 0, c(232, 236, 244), M.Metal)
	walze(b, "Raketenband", 5, 12.3, 0, 52, 0, c(222, 84, 60), M.SmoothPlastic)
	walze(b, "Raketennase", 7, 9.4, 0, 68, 0, c(222, 84, 60), M.SmoothPlastic)
	kugel(b, "Raketennase", 9.4, 0, 71.5, 0, c(222, 84, 60), M.SmoothPlastic)
	for _, s in { -1, 1 } do
		walze(b, "Startstufe", 34, 6, s * 9, 22, 0, c(206, 212, 224), M.Metal)
		kugel(b, "Startstufe", 6, s * 9, 39, 0, c(222, 84, 60), M.SmoothPlastic)
		kasten(b, "Startturm", 1.6, 78, 1.6, -22 + s * 4, 38, 0, c(200, 104, 56), M.Metal)
	end
	for i = 0, 6 do kasten(b, "Turmstrebe", 11.4, 1, 1, -22, 7 + i * 11, 0, c(200, 104, 56), M.Metal, 0, 0, if i % 2 == 0 then 0.6 else -0.6) end
	kasten(b, "Startarm", 16, 1.4, 2, -12, 60, 0, c(200, 104, 56), M.Metal)
	warnlicht(b * CFrame.new(-22, 0, 0), 79)
	for i = 0, 2 do kugel(b, "Rampenlicht", 1.6, -14 + i * 14, 3, 12, c(180, 220, 255), M.Neon) end
end }

-- Höhle: Felswände, Tropfsteine, Kristallnadeln und Riesenpilze im Dunkeln
WELT.cave = { dunst = c(52, 36, 86), bau = function()
	local fels: Fels = { f = { c(92, 74, 118), c(114, 92, 140) }, m = M.Rock }
	kette(15, 230, 60, 90, 140, { f = { c(78, 60, 106), c(94, 76, 124) }, m = M.Rock }, 0)
	kette(13, 88, 40, 40, 70, fels, 1)
	local KRISTALL = { c(116, 46, 214), c(20, 150, 178), c(196, 40, 140) } -- kräftig und dunkel: Hellere Farben brennen als Leuchtstoff weiß aus
	-- Tropfsteine: nach oben immer dünner
	kranz(12, 24, 40, 0.3, function(x, zz, _a, _b, d)
		local h = 28 + z() * 26
		local f = fern(N.zwischen(c(112, 90, 138), c(136, 110, 158), z), d)
		local s = (z() - 0.5) * 0.12
		for i = 0, 3 do walze(CFrame.new(x, GRUND, zz) * CFrame.Angles(s, 0, s), "Tropfstein", h * 0.3, h * (0.26 - i * 0.062), 0, h * (0.14 + i * 0.25), 0, dunkler(f, (i % 2) * 0.07), M.Rock) end
	end)
	-- Kristallbündel: schlanke Säulen aus einem Punkt, eine große und zwei kleine
	kranz(13, 14, 36, 0, function(x, zz, _a, _b, _d, i)
		local f = KRISTALL[i % 3 + 1]
		local b = CFrame.new(x, GRUND - 1, zz) * CFrame.Angles(0, z() * PI, 0)
		for k = 0, 2 do
			local h = (27 + z() * 13) * (1 - k * 0.24)
			kasten(b * CFrame.Angles((k - 1) * 0.28 + z() * 0.1, 0, (k % 2) * 0.34 - 0.1), "Kristallnadel", 2.9 - k * 0.5, h, 2.9 - k * 0.5, 0, h / 2, 0, if k == 2 then heller(f, 0.3) else f, M.Neon, 0, PI / 4)
		end
	end)
	-- Riesenpilze
	kranz(7, 16, 18, 0.5, function(x, zz)
		local h = 24 + z() * 12
		local f = wahl({ c(206, 96, 226), c(78, 196, 216), c(232, 104, 140) })
		local kopf = Vector3.new(x + z() * 4 - 2, h, zz + z() * 4 - 2)
		N.stab("Pilzstamm", Vector3.new(x, GRUND, zz), kopf, 2.8, c(220, 208, 214), M.SmoothPlastic)
		local b = CFrame.new(kopf)
		walze(b, "Pilzkappe", 1.6, h * 0.62, 0, 0.2, 0, f, M.SmoothPlastic)
		walze(b, "Pilzkappe", 1.8, h * 0.48, 0, 1.7, 0, heller(f, 0.08), M.SmoothPlastic)
		walze(b, "Pilzkappe", 1.6, h * 0.28, 0, 3.2, 0, heller(f, 0.16), M.SmoothPlastic)
		for i = 0, 3 do kugel(b * CFrame.Angles(0, i * PI / 2 + 0.4, 0), "Pilzpunkt", 2, h * 0.19, 2.4, 0, c(255, 244, 214), M.Neon) end
	end)
	-- großer Kristall als Landmarke
	local x, zz, nx, nz = ort(-PI / 2 + 0.3, 80)
	local b = basis(x, zz, nx, nz)
	for i = -2, 2 do
		local h = 92 - math.abs(i) * 20
		kasten(b * CFrame.new(i * 9, -4, math.abs(i) * -3) * CFrame.Angles(0, 0, i * -0.17), "Riesenkristall", 12 - math.abs(i) * 2, h, 12 - math.abs(i) * 2, 0, h / 2, 0, fern(c(128, 82, 206), 20 + math.abs(i) * 30), M.Glass, 0, PI / 4)
		for _, s in { -1, 1 } do kasten(b * CFrame.new(i * 9, -4, math.abs(i) * -3) * CFrame.Angles(0, 0, i * -0.17), "Kristallkante", 0.8, h, 0.8, s * (8.4 - math.abs(i) * 1.4), h / 2, 0.2, KRISTALL[(i + 2) % 3 + 1], M.Neon) end
	end
end }

-- Hafen: Meer mit Schiffen, Küste mit Häusern, Hängebrücke, Kräne, Windräder
WELT.port = { dunst = c(180, 206, 220), bau = function()
	huegelkette("Kuestenberg", 12, 290, 60, 36, 66, c(104, 138, 132), c(132, 158, 142), M.Grass, 3)
	huegelkette("Insel", 6, 130, 60, 15, 26, c(118, 152, 104), c(146, 166, 120), M.Grass, 2.4)
	-- Frachter: Rumpf mit spitzem Bug, Aufbau, Containerreihen
	local BUNT = { c(186, 72, 52), c(44, 122, 146), c(212, 154, 46), c(66, 98, 168), c(98, 138, 82), c(214, 210, 198) }
	kranz(5, 62, 70, 0.5, function(x, zz, nx, nz, d, i)
		local s = 0.9 + d / 180
		local b = basis(x, zz, nx, nz, (if i % 2 == 0 then 0 else PI) + (z() - 0.5) * 0.3)
		local r = fern(if i % 2 == 0 then c(160, 56, 46) else c(46, 72, 112), d)
		kasten(b, "Schiffsrumpf", 58 * s, 12 * s, 13 * s, 0, 5 * s, 0, r, M.Metal)
		kasten(b, "Wasserlinie", 58.4 * s, 2.4 * s, 13.4 * s, 0, 0.6 * s, 0, fern(c(222, 90, 70), d), M.Metal)
		N.teil("Schiffsbug", KEIL, Vector3.new(12 * s, 13 * s, 16 * s), b * CFrame.new(35.5 * s, 4.6 * s, 0) * CFrame.Angles(0, -PI / 2, 0) * CFrame.Angles(0, 0, PI), r, M.Metal)
		kasten(b, "Schiffsbruecke", 9 * s, 15 * s, 11.6 * s, -22 * s, 18 * s, 0, fern(c(242, 240, 232), d), M.Metal)
		kasten(b, "Brueckenfenster", 9.3 * s, 1.8 * s, 11.9 * s, -22 * s, 22.4 * s, 0, fern(c(52, 72, 96), d), M.SmoothPlastic)
		walze(b, "Schiffsschlot", 8 * s, 3.6 * s, -25 * s, 28 * s, 0, fern(c(222, 96, 52), d), M.Metal)
		for k = 0, 4 do kasten(b, "Schiffscontainer", 7.4 * s, (5 + (k * 7 % 3) * 4.6) * s, 11 * s, (-11 + k * 8) * s, (13 + (k * 7 % 3) * 2.3) * s, 0, fern(BUNT[(k + i) % 6 + 1], d), M.Metal) end
	end)
	-- Containerstapel und Hafenkräne gleich hinter der Mauer
	kranz(8, 12, 12, 0.9, function(x, zz, nx, nz, d, i)
		local b = basis(x, zz, nx, nz, (z() - 0.5) * 0.12)
		if i % 2 == 0 then
			for a = 0, 2 do
				local stapel = 4 + math.floor(z() * 2.4)
				for h = 0, stapel - 1 do kasten(b, "Container", 12, 5, 5, a * 12.8 - 12.8 + (z() - 0.5) * 0.6, 2.5 + h * 5.05, 0, N.zwischen(wahl(BUNT), c(150, 130, 120), function() return z() * 0.25 end), M.Metal) end
			end
		else
			local o = c(222, 128, 44)
			for _, s in { -1, 1 } do
				kasten(b, "Kranbein", 1.8, 44, 1.8, s * 10, 22, 0, o, M.Metal, 0, 0, s * 0.05)
				kasten(b, "Kranstrebe", 23, 1.1, 1.1, 0, 26, s * 0.2, dunkler(o, 0.1), M.Metal, 0, 0, s * 0.72)
			end
			kasten(b, "Kranbalken", 62, 2.6, 3, 12, 45, 0, o, M.Metal)
			kasten(b, "Kranspitze", 1.6, 16, 1.6, -6, 53, 0, dunkler(o, 0.1), M.Metal)
			N.stab("Kranseil", (b * CFrame.new(-6, 60.6, 0)).Position, (b * CFrame.new(40, 46, 0)).Position, 0.6, c(70, 76, 90), M.Metal)
			N.stab("Kranseil", (b * CFrame.new(-6, 60.6, 0)).Position, (b * CFrame.new(-18, 46, 0)).Position, 0.6, c(70, 76, 90), M.Metal)
			kasten(b, "Krankabine", 4.4, 4, 4, 4, 41.6, 0, c(236, 232, 222), M.Metal)
			kugel(b, "Warnlicht", 1.2, -6, 61.6, 0, c(255, 60, 44), M.Neon)
		end
		local _ = d
	end)
	-- Hängebrücke
	local x, zz, nx, nz = ort(-PI / 2, 190)
	local b = basis(x, zz, nx, nz, 0.1)
	local rot = fern(c(196, 74, 56), 120)
	kasten(b, "Brueckendeck", 420, 3, 9, 0, 26, 0, dunkler(rot, 0.2), M.Metal)
	for _, s in { -1, 1 } do
		kasten(b, "Brueckenpfeiler", 7, 96, 8, s * 92, 46, 0, rot, M.Metal)
		kasten(b, "Brueckenpfeiler", 9, 4, 11, s * 92, 88, 0, dunkler(rot, 0.1), M.Metal)
		local function seil(xa: number, ya: number, xb: number, yb: number)
			N.stab("Brueckenseil", (b * CFrame.new(xa, ya, 3)).Position, (b * CFrame.new(xb, yb, 3)).Position, 1.6, rot, M.Metal)
		end
		seil(s * 92, 92, s * 58, 58)
		seil(s * 58, 58, s * 26, 38)
		seil(s * 26, 38, 0, 32)
		seil(s * 92, 92, s * 136, 56)
		seil(s * 136, 56, s * 196, 28)
	end
	-- Windräder draußen auf dem Meer (die Flügel dreht der eigene Rechner)
	for i = 0, 2 do
		local wx, wz, wnx, wnz = ort(PI / 2 - 0.5 + i * 0.42, 110 + (i % 2) * 40)
		local w = basis(wx, wz, wnx, wnz)
		local weiss = fern(c(240, 244, 248), 90)
		walze(w, "Windmast", 60, 2.6, 0, 29, 0, weiss, M.Metal)
		kugel(w, "Windnabe", 4, 0, 59, 2, weiss, M.Metal)
		local start = z() * 2
		for k = 0, 2 do kasten(w * CFrame.new(0, 59, 3) * CFrame.Angles(0, 0, start + k * PI * 2 / 3), "Windfluegel", 2, 25, 0.5, 0, 13, 0, weiss, M.SmoothPlastic).Parent = bewegtes end
	end
	-- Segelboote
	for i = 0, 3 do
		local sx, sz, snx, snz = ort(0.5 + i * 1.7, 44 + i * 9)
		local s = basis(sx, sz, snx, snz, z())
		kasten(s, "Bootsrumpf", 13, 3, 4, 0, 1.4, 0, c(240, 238, 230), M.WoodPlanks)
		keil(s * CFrame.new(1.4, 16, 0) * CFrame.Angles(0, PI / 2, 0), "Segel", 0.3, 26, 10, 0, 0, -4, c(250, 248, 240), M.Leather)
		keil(s * CFrame.new(1.4, 14, 0) * CFrame.Angles(0, -PI / 2, 0), "Segel", 0.3, 20, 7, 0, 0, -3, wahl({ c(222, 84, 60), c(66, 128, 170), c(236, 188, 70) }), M.Leather)
		walze(s, "Bootsmast", 30, 0.5, 1.4, 15, 0, c(150, 112, 78), M.Wood)
	end
	voegel(3, 32, c(248, 248, 250))
end }

-- zerfallene Häuser und kahle Bäume
WELT.zmb = { dunst = c(26, 22, 26), bau = function()
	kranz(18, 26, 40, 0, function(x, zz, nx, nz, d)
		local h, b = 20 + z() * 22, 18 + z() * 10
		hochhaus(basis(x, zz, nx, nz, (z() - 0.5) * 0.3), b, 15, h, fern(c(116, 104, 98), d), M.Concrete, 1, 0.1 + z() * 0.2)
	end)
	kranz(12, 8, 12, 0.2, function(x, zz) N.kahlbaum(x, zz, 20 + z() * 8, c(70, 58, 52), z) end)
end }

-- ---------------------------------------------------------------------------------------------------------

-- Himmelskörper: Erde über dem Mond, sonst der Mond
local function himmel(welt: string)
	if welt == "moon" then
		local o = CFrame.new(-W * 0.3, 210, -H / 2 - 260)
		kugel(o, "Erde", 120, 0, 0, 0, c(70, 140, 236), M.SmoothPlastic)
		kugel(o, "Wolken", 124, 0, 0, 0, c(240, 244, 252), M.SmoothPlastic).Transparency = 0.7
		for k, v in { Vector3.new(24, 26, 44), Vector3.new(-26, -8, 44), Vector3.new(14, -30, 40) } do kugel(o, "Erdteil", 34 + k * 6, v.X, v.Y, v.Z, c(96, 176, 104), M.SmoothPlastic) end
	elseif welt == "lava" or welt == "neon" or welt == "cave" then
		kugel(CFrame.new(W * 0.3, 170, H / 2 + 330), "Mond", 46, 0, 0, 0, if welt == "lava" then c(255, 160, 90) else c(236, 240, 255), M.SmoothPlastic)
	end
end

function Ho.bauen(deko: Instance, welt: string, breite: number, tiefe: number, zufall: Zufall, raketen: boolean?, frei: ((x: number, zz: number) -> boolean)?)
	rk, meiden = raketen == true, frei
	W, H, z = breite, tiefe, zufall
	gross = breite > 300
	local w = WELT[welt] or WELT.zmb
	dunst = w.dunst
	bewegtes = Instance.new("Model")
	bewegtes.Name = "Fern"
	bewegtes.Parent = deko
	N.toenen() -- hier mischt jede Welt ihre Farben selbst
	w.bau()
	himmel(welt)
end

return Ho
