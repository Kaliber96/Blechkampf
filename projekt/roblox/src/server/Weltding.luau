--!strict
-- Weltding (22.12.): gibt jeder Kartenwelt ihr eigenes Gesicht – Deckungen, Häuser, Türme, Wände, Boden und Wahrzeichen.
-- Hier entsteht NUR Zierde (kein Stoß, keine Kugel, kein Schatten). Die festen Körper bauen Karten.luau und Kulisse.luau;
-- sie bekommen von hier nur Farbe und Baustoff. Was Zierde mehr als 0,6 Studs weit in den Raum ragt, macht Huelle.luau danach fest (unsichtbare
-- Körper genau in den sichtbaren Teilen) und trägt es ins Wegenetz ein. Was flacher bleibt, stört niemanden: Häufchen am Boden überläuft man.
-- Faire Sicht: Auf niedrigen Deckungen ragt Zierde höchstens rund 1,3 Studs über den festen Körper, zur Seite höchstens 0,4.
local N = require(script.Parent.Natur)
local HU = require(script.Parent.Huelle)

local WD = {}

local PI = math.pi
local M = Enum.Material
local c = Color3.fromRGB
local SCHWARZ, WEISS = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

local NULL = CFrame.new()

type Zufall = () -> number
type Stoff = { any } -- { Farbe, Baustoff, Spiegelung? }

-- Zustand der Karte, die gerade gebaut wird
local welt = "hall"
local nacht = false
local akzent = WEISS
local knapp = false
local lampen: { Vector3 } = {}
local flach: { { number } } = {} -- was schon flach auf dem Boden liegt: x, z, halbe Maße, Drehung, Oberkante

WD.LAMPENMAX = 12 -- zusätzliche PointLights je Nachtkarte
WD.hallen = 0 -- so viele Lampen bleiben für die offenen Hallen der Karte frei (setzt Karten.bauen)
WD.TEAM = { c(255, 90, 78), c(77, 141, 255) } -- links Rot, rechts Blau (wie D.TEAMFARBEN)

-- sparsam: riesige Karte (Raketenfeld) – kleine Zugaben weglassen, damit die Teilezahl nicht steigt
-- Leisten über die ganze Länge (Sockel, Gesims, Leuchtlinie …) laufen als EIN Teil um die ganze Wand herum statt als vier Stücke.
-- Jede Wand hat eine von fünf Stufen (nr): Ihre Leisten sind ein paar Hundertstel höher und tiefer als die der Nachbarwand.
-- So flackert nichts, wo zwei Wände ineinanderstehen, und die Kopfleiste liegt sauber über der Mauerkrone.
local ring = { x = 0, z = 0, sx = 0, sz = 0, offen = false, nr = 0 }

function WD.beginn(o: Instance, w: string, istNacht: boolean, akz: Color3, sparsam: boolean)
	welt, nacht, akzent, knapp = w, istNacht, akz, sparsam
	lampen, flach = {}, {}
	ring.nr = 0
	N.beginn(o)
end

local function dunkler(f: Color3, t: number): Color3
	return f:Lerp(SCHWARZ, t)
end
local function heller(f: Color3, t: number): Color3
	return f:Lerp(WEISS, t)
end

-- Warmes Licht in Fenstern und Lampen. Nachts überstrahlt Neon: Derselbe Ton brannte reinweiß aus, der dunklere leuchtet warm.
local WARM_TAG, WARM_NACHT = c(255, 208, 120), c(190, 128, 76)
-- legt ein Zierteil an (mit der leichten Farbabweichung des Dings, zu dem es gehört)
local function neu(name: string, form: Enum.PartType?, size: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material): Part
	return N.teil(name, form, size, cf, if nacht and mat == Enum.Material.Neon and farbe == WARM_TAG then WARM_NACHT else farbe, mat)
end
local blatt = N.blatt

-- Baukasten in einer Grundlage b: Kasten, stehende Walze, liegende Walze (entlang X; ry dreht), Kugel, Keil (hohe Seite zeigt nach +Z; ry dreht)
local function kasten(b: CFrame, n: string, sx: number, sy: number, sz: number, x: number, y: number, z: number, f: Color3, m: Enum.Material, rx: number?, ry: number?, rz: number?): Part
	local cf = b * CFrame.new(x, y, z)
	if rx or ry or rz then cf = cf * CFrame.Angles(0, ry or 0, 0) * CFrame.Angles(rx or 0, 0, rz or 0) end
	return neu(n, nil, Vector3.new(sx, sy, sz), cf, f, m)
end
local function walze(b: CFrame, n: string, h: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material): Part
	return neu(n, Enum.PartType.Cylinder, Vector3.new(h, d, d), b * CFrame.new(x, y, z) * CFrame.Angles(0, 0, PI / 2), f, m)
end
local function liegend(b: CFrame, n: string, l: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material, ry: number?): Part
	return neu(n, Enum.PartType.Cylinder, Vector3.new(l, d, d), b * CFrame.new(x, y, z) * CFrame.Angles(0, ry or 0, 0), f, m)
end
local function kugel(b: CFrame, n: string, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material): Part
	return neu(n, Enum.PartType.Ball, Vector3.new(d, d, d), b * CFrame.new(x, y, z), f, m)
end
local function keil(b: CFrame, n: string, sx: number, sy: number, sz: number, x: number, y: number, z: number, f: Color3, m: Enum.Material, ry: number?): Part
	return neu(n, Enum.PartType.Wedge, Vector3.new(sx, sy, sz), b * CFrame.new(x, y, z) * CFrame.Angles(0, ry or 0, 0), f, m)
end
-- Dreieck mit rechtem Winkel in der Ebene XY von b (t dick, Mitte bei z): Der Winkel sitzt in (x, y), ein Schenkel zeigt l weit in Richtung w, der andere q weit nach links davon (q < 0: nach rechts)
local function eck(b: CFrame, n: string, t: number, x: number, y: number, z: number, w: number, l: number, q: number, f: Color3, m: Enum.Material): Part
	local a, s = Vector3.new(math.cos(w), math.sin(w), 0), if q < 0 then -1 else 1
	local e = Vector3.new(-a.Y * s, a.X * s, 0)
	return neu(n, Enum.PartType.Wedge, Vector3.new(t, math.abs(q), l), b * CFrame.fromMatrix(Vector3.new(x, y, z) + a * (l / 2) + e * (math.abs(q) / 2), a:Cross(e), e, -a), f, m)
end
-- Fertige Formen (Natur/Form.luau): Blattrosette, offene Blüte (Kelch) und buckliger Klumpen; Maße wie beim Kasten
local function rosette(b: CFrame, n: string, breit: number, hoch: number, x: number, y: number, z: number, f: Color3, rx: number?, ry: number?): Part
	return N.form(n, "blatt", Vector3.new(breit, hoch, breit), b * CFrame.new(x, y, z) * CFrame.Angles(rx or 0, 0, 0) * CFrame.Angles(0, ry or 0, 0), f)
end
local function kelch(b: CFrame, n: string, breit: number, x: number, y: number, z: number, f: Color3, rx: number?): Part
	return N.form(n, "kegel", Vector3.new(breit, breit * 0.42, breit), b * CFrame.new(x, y, z) * CFrame.Angles((rx or 0) + PI, 0, 0), f)
end
local function klumpen(b: CFrame, n: string, sx: number, sy: number, sz: number, x: number, y: number, z: number, f: Color3, ry: number?): Part
	return N.form(n, "fels", Vector3.new(sx, sy, sz), b * CFrame.new(x, y, z) * CFrame.Angles(0, ry or 0, 0), f)
end
-- Satteldach aus zwei Keilen (Unterkante y, First entlang X)
local function sattel(b: CFrame, n: string, l: number, h: number, t: number, y: number, f: Color3, m: Enum.Material)
	keil(b, n, l, h, t / 2, 0, y + h / 2, -t / 4, f, m)
	keil(b, n, l, h, t / 2, 0, y + h / 2, t / 4, f, m, PI)
end

-- Flach auf dem Boden Liegendes. Zwei Flächen fast gleicher Höhe flackern aus der Ferne – darum liegt jede mindestens 0,03 Studs über der darunter:
-- Fugen 0,05 (Karten.luau) · Leuchtstreifen 0,08 · Wege und Teamstreifen 0,11 · Wegrand 0,14 · höchstens 0,2.
local FUGE, STUFE, FLACHMAX = 0.05, 0.03, 0.2
-- höchste Oberkante unter einem Rechteck (halbe Maße hx, hz; um w gedreht)
local function darunter(x: number, z: number, hx: number, hz: number, w: number): number
	local top = FUGE
	local ax, az = math.cos(w), -math.sin(w)
	for _, p in flach do
		if p[6] > top then
			local dx, dz = p[1] - x, p[2] - z
			local bx, bz = math.cos(p[5]), -math.sin(p[5])
			local k, q = math.abs(ax * bx + az * bz), math.abs(ax * bz - az * bx)
			if
				math.abs(dx * ax + dz * az) < hx + p[3] * k + p[4] * q
				and math.abs(dx * -az + dz * ax) < hz + p[3] * q + p[4] * k
				and math.abs(dx * bx + dz * bz) < p[3] + hx * k + hz * q
				and math.abs(dx * -bz + dz * bx) < p[4] + hx * q + hz * k
			then
				top = p[6]
			end
		end
	end
	return top
end
-- Flaches Teil hinlegen (rund: Durchmesser lx). hoehe: feste Oberkante; ohne sie kommt es über alles, was dort schon liegt – oder gar nicht, wenn es zu hoch würde
local function lege(n: string, rund: boolean, lx: number, lz: number, x: number, z: number, w: number, f: Color3, m: Enum.Material, hoehe: number?): Part?
	local top = hoehe or darunter(x, z, lx / 2, lz / 2, w) + STUFE
	if top > FLACHMAX + 0.001 then return nil end
	table.insert(flach, { x, z, lx / 2, lz / 2, w, top })
	local dick = top + 0.04 -- reicht bis in den Boden, damit nichts schwebt
	local cf = CFrame.new(x, top - dick / 2, z) * CFrame.Angles(0, w, 0)
	if rund then return neu(n, Enum.PartType.Cylinder, Vector3.new(dick, lx, lz), cf * CFrame.Angles(0, 0, PI / 2), f, m) end
	return neu(n, nil, Vector3.new(lx, dick, lz), cf, f, m)
end

-- Kleine Lichtquelle: nur nachts, höchstens LAMPENMAX je Karte, mindestens 26 Studs auseinander, nie mit Schatten
local function lampe(teil: Part, farbe: Color3, reichweite: number?, vorrang: boolean?)
	if not nacht or #lampen >= WD.LAMPENMAX - (if vorrang then 0 else WD.hallen) then return end
	if vorrang then WD.hallen = math.max(0, WD.hallen - 1) end
	for _, v in lampen do
		if not vorrang and (v - teil.Position).Magnitude < 26 then return end
	end
	table.insert(lampen, teil.Position)
	local l = Instance.new("PointLight")
	l.Name = "Weltlampe"
	l.Color = farbe
	l.Range = reichweite or 18
	l.Brightness = if vorrang then 0.45 else 1.1 -- drinnen hängt die Lampe dicht über dem Boden
	l.Shadows = false
	l.Parent = teil
end

-- Farben, die mehrfach vorkommen
local SCHNEE, MOOS = c(240, 247, 252), c(84, 122, 58)
local WARM, GLUT, CYAN, PINK = WARM_TAG, c(255, 104, 30), c(80, 220, 255), c(255, 70, 230)
local FEUER = c(255, 150, 40)
local EFEU: { [string]: { Color3 } } = { temple = { c(58, 98, 44), c(124, 158, 72) }, roof = { c(54, 108, 52), c(126, 170, 80) } } -- dunkle und helle Blätter
local STEIN_T, PUTZ_S, HOLZ_S = c(196, 178, 134), c(240, 232, 216), c(92, 58, 44)
local ROT_S, ZIEGEL_S = c(196, 52, 44), c(72, 78, 92)
local TAFELGRUND = c(28, 22, 54) -- Bildschirm ohne Bild
local BUNT = { c(196, 62, 48), c(44, 120, 140), c(214, 156, 46), c(66, 98, 168), c(92, 136, 78), c(208, 206, 196) }
local KRISTALL = { c(116, 46, 214), c(20, 150, 178), c(196, 40, 140) } -- kräftig und dunkel: Hellere Farben brennen als Leuchtstoff weiß aus

local function wahl(liste: { any }, z: Zufall): any
	return liste[math.min(#liste, 1 + math.floor(z() * #liste))]
end

-- ---------------------------------------------------------------------------------------------------------
-- 1. Niedrige Deckungen
-- ---------------------------------------------------------------------------------------------------------
-- b: Mitte am Boden, X = lange Seite; L, B, h: Maße des festen Körpers; k: der feste Körper (bekommt Farbe und Baustoff)

local function anstrich(k: Part, f: Color3, m: Enum.Material, spiegel: number?)
	k.Color, k.Material = N.farbe(f, m), m
	if spiegel then k.Reflectance = spiegel end
end

type Deckung = (b: CFrame, L: number, h: number, B: number, k: Part, z: Zufall) -> ()

local KISTE: { [string]: Deckung } = {
	-- Stahlkiste mit Spanngurten
	hall = function(b, L, h, B, k, z)
		anstrich(k, wahl({ c(104, 118, 142), c(150, 106, 58), c(88, 112, 104) }, z), M.DiamondPlate)
		kasten(b, "Deckel", L + 0.16, 0.24, B + 0.16, 0, h, 0, c(56, 62, 74), M.Metal)
		for _, s in { -1, 1 } do kasten(b, "Gurt", 0.32, h - 0.1, B + 0.12, s * L * 0.28, h / 2, 0, c(226, 178, 44), M.SmoothPlastic) end
	end,
	-- Getränke-Automat: bunte Scheibe, Leuchtrahmen
	neon = function(b, L, h, B, k, z)
		anstrich(k, c(58, 48, 92), M.Metal)
		local f = if z() < 0.5 then PINK else CYAN
		for _, s in { -1, 1 } do
			kasten(b, "Automatenscheibe", L * 0.7, h * 0.62, 0.08, 0, h * 0.56, s * (B / 2 + 0.03), f:Lerp(c(40, 30, 80), 0.45), M.SmoothPlastic)
			kasten(b, "Leuchtkante", L * 0.8, 0.12, 0.12, 0, h * 0.9, s * (B / 2 + 0.05), f, M.Neon)
		end
		kasten(b, "Deckel", L + 0.1, 0.14, B + 0.1, 0, h + 0.05, 0, c(34, 28, 58), M.Metal)
	end,
	-- Behauener Steinblock mit Moos und Rundrelief
	temple = function(b, L, h, B, k, z)
		anstrich(k, heller(STEIN_T, z() * 0.15), M.Limestone)
		kasten(b, "Steinplatte", L + 0.3, 0.35, B + 0.3, 0, h - 0.05, 0, dunkler(STEIN_T, 0.12), M.Sandstone)
		kasten(b, "Steinfuss", L + 0.3, 0.5, B + 0.3, 0, 0.25, 0, dunkler(STEIN_T, 0.25), M.Sandstone)
		N.efeu(b * CFrame.Angles(0, if z() < 0.5 then 0 else PI, 0) * CFrame.new(0, h + 0.1, B / 2), L, (z() - 0.5) * L * 0.7, 2.2, h * 0.75, B, EFEU.temple, 3, 0, z)
		eck(b, "Relief", B + 0.12, -math.min(L, h) * 0.3, h * 0.82, 0, -0.95, math.min(L, h) * 0.86, math.min(L, h) * 0.15, dunkler(STEIN_T, 0.55), M.Sandstone) -- Prankenhieb quer durch den Stein
	end,
	-- Fracht der Mondfähre
	moon = function(b, L, h, B, k, z)
		anstrich(k, c(222, 227, 236), M.Metal)
		kasten(b, "Frachtrahmen", L + 0.18, 0.3, B + 0.18, 0, h - 0.05, 0, c(92, 102, 122), M.Metal)
		kasten(b, "Frachtrahmen", L + 0.18, 0.3, B + 0.18, 0, 0.15, 0, c(92, 102, 122), M.Metal)
		kasten(b, "Leuchtkante", L + 0.1, 0.1, B + 0.1, 0, h * 0.72, 0, c(79, 195, 255), M.Neon)
		eck(b, "Frachtschild", B + 0.12, L * 0.2, h * 0.68, 0, -PI / 2 - 0.5, h * 0.62, math.min(L, h) * 0.13, if z() < 0.5 then c(206, 44, 40) else c(44, 62, 112), M.SmoothPlastic) -- Kratzer im Lack
	end,
	-- Eisblock mit Schneehaube
	ice = function(b, L, h, B, k, z)
		anstrich(k, c(142, 200, 236), M.Ice, 0.08)
		kasten(b, "Schneehaube", L + 0.35, 0.5, B + 0.35, 0, h + 0.05, 0, SCHNEE, M.Snow)
		local tief = 0.3 + z() * 0.25 -- überall verschieden hoch eingeschneit
		kasten(b, "Schneefuss", L + 0.7, tief, B + 0.7, 0, tief / 2 - 0.03, 0, SCHNEE, M.Snow)
		kasten(b, "Eiszapfen", 0.3, 1 + z(), B + 0.24, (z() - 0.5) * L * 0.7, h - 0.7, 0, c(208, 236, 250), M.Ice)
	end,
	-- Handelsware unter einem Tuch
	desert = function(b, L, h, B, k, z)
		anstrich(k, c(166, 116, 66), M.WoodPlanks)
		local f = wahl({ c(196, 68, 48), c(40, 128, 140), c(222, 160, 48), c(140, 66, 120) }, z)
		kasten(b, "Tuch", L + 0.14, 0.14, B + 0.14, 0, h + 0.05, 0, f, M.Leather)
		kasten(b, "Tuchbahn", L * 0.62, h * 0.45, B + 0.2, 0, h * 0.78, 0, f, M.Leather)
		if not knapp then kasten(b, "Tuchborte", L * 0.62, 0.2, B + 0.26, 0, h * 0.56, 0, c(244, 220, 160), M.Carpet) end
		if not knapp and z() < 0.5 then walze(b, "Tonkrug", 0.9, 0.9, L * 0.2, h + 0.5, 0, c(178, 94, 58), M.Slate) end
	end,
	-- Obsidian mit glühenden Rissen
	lava = function(b, L, h, B, k, z)
		anstrich(k, c(66, 56, 66), M.Basalt, 0.12)
		for i = 1, 2 do
			local w = 0.5 + z() * 0.7
			local s = i * 2 - 3 -- zwei Risse wie zusammengekniffene Augen
			eck(b, "Glutriss", B + 0.08, s * L * 0.4, h * 0.5, 0, if s > 0 then PI + w * 0.45 else -w * 0.45, L * 0.36, -s * h * 0.2, GLUT, M.Neon)
		end
		kasten(b, "Glutriss", L + 0.08, h * 0.4, 0.14, 0, h * 0.4, (z() - 0.5) * B * 0.5, GLUT, M.Neon)
		kasten(b, "Schlackenkruste", L * 0.8, 0.3, B * 0.8, 0, h + 0.1, 0, c(48, 40, 44), M.Rock, nil, 0.2)
	end,
	-- Fischkisten mit Netz
	port = function(b, L, h, B, k, z)
		anstrich(k, wahl({ c(58, 122, 176), c(226, 120, 52), c(224, 226, 220) }, z), M.SmoothPlastic)
		for _, y in { 0.36, 0.7 } do kasten(b, "Kistenfuge", L + 0.1, 0.16, B + 0.1, 0, h * y, 0, c(36, 48, 62), M.SmoothPlastic) end
		kasten(b, "Netz", L * 0.75, 0.3, B + 0.3, 0, h + 0.08, 0, c(62, 106, 92), M.Carpet)
		kasten(b, "Netz", L * 0.5, h * 0.5, B + 0.24, L * 0.05, h * 0.75, 0, c(62, 106, 92), M.Carpet)
		kugel(b, "Schwimmer", 0.7, -L * 0.25, h + 0.4, B * 0.2, c(240, 112, 40), M.SmoothPlastic)
	end,
	-- Geschnittene Hecke mit Blüten
	sakura = function(b, L, h, B, k, z)
		anstrich(k, c(82, 128, 70), M.LeafyGrass)
		for i = 0, 2 do -- die Schere war länger nicht da: struppige Triebe an den Kanten
			local g = 1.1 + z() * 0.7
			kasten(b, "Heckentrieb", g * 0.62, g * 0.62, g * 0.62, (i - 1) * L * 0.34, h + 0.32 - g / 2 + z() * 0.2, (if i % 2 == 0 then 1 else -1) * (B / 2 + 0.24 - g / 2), c(70, 118, 58):Lerp(c(128, 168, 84), z()), M.LeafyGrass, 0.62, i * 1.3 + g, 0.7)
		end
		kasten(b, "Heckenrahmen", L + 0.3, 0.6, B + 0.3, 0, 0.3, 0, HOLZ_S, M.WoodPlanks)
		for i = 1, 4 do
			local s = if i % 2 == 0 then 1 else -1
			local g, x, y = 0.55 + z() * 0.4, (z() - 0.5) * L * 0.8, h * (0.45 + z() * 0.55)
			if i < 3 then rosette(b, "Bluete", g * 1.25, g * 0.5, x, y, s * (B * 0.5 + 0.04), c(255, 176, 206), s * PI / 2, x) else kelch(b, "Bluete", g, x, y, s * (B * 0.5 + 0.06), c(255, 226, 238), s * PI / 2) end
		end
	end,
	-- Lore voller Erz und Kristalle
	cave = function(b, L, h, B, k, z)
		anstrich(k, c(134, 98, 74), M.CorrodedMetal)
		kasten(b, "Lorenrand", L + 0.24, 0.3, B + 0.24, 0, h - 0.1, 0, c(86, 78, 84), M.Metal)
		for _, s in { -1, 1 } do liegend(b, "Lorenrad", B + 0.3, math.min(1.3, h * 0.4), s * L * 0.28, 0.6, 0, c(70, 66, 76), M.Metal, PI / 2) end
		local f = wahl(KRISTALL, z)
		kasten(b, "Erz", L * 0.75, 0.6, B * 0.75, 0, h + 0.15, 0, c(92, 80, 104), M.Rock, 0.1, 0.4)
		kasten(b, "Kristallstueck", 0.5, 1.1, 0.5, L * 0.12, h - 0.1, 0, f, M.Neon, 0.3, 0.5, 0.3) -- schaut 0,6 heraus: braucht keine eigene Hülle
	end,
	-- Hochbeet
	roof = function(b, L, h, B, k, z)
		anstrich(k, c(156, 110, 72), M.WoodPlanks)
		kasten(b, "Erde", L - 0.4, 0.16, B - 0.4, 0, h + 0.06, 0, c(74, 54, 40), M.Ground)
		for i = 1, 3 do
			local g = 0.9 + z() * 0.5
			rosette(b, "Beetpflanze", g * 1.4, g * 0.9, (i - 2) * L * 0.28, h + 0.32, (z() - 0.5) * B * 0.4, if i == 2 then c(120, 168, 72) else c(76, 138, 66), nil, i + g * 5)
		end
		kelch(b, "Beetblume", 0.6, (z() - 0.5) * L * 0.5, h + 0.95, 0, wahl({ c(255, 214, 70), c(255, 96, 96), c(240, 240, 250) }, z))
	end,
	zmb = function(b, L, h, B, k, _z)
		anstrich(k, c(124, 100, 80), M.WoodPlanks)
		kasten(b, "Deckel", L + 0.1, 0.2, B + 0.1, 0, h, 0, c(74, 62, 54), M.WoodPlanks)
		kasten(b, "Brett", 0.4, h * 1.05, B + 0.1, 0, h / 2, 0, c(80, 66, 56), M.WoodPlanks, nil, nil, 0.5)
	end,
}

local SPERRE: { [string]: Deckung } = {
	-- Fließband mit Paketen
	hall = function(b, L, h, B, k, z)
		anstrich(k, c(92, 102, 120), M.Metal)
		kasten(b, "Foerderband", L + 0.1, 0.16, B - 0.3, 0, h + 0.04, 0, c(38, 40, 46), M.SmoothPlastic)
		for _, s in { -1, 1 } do
			kasten(b, "Bandkante", L + 0.12, 0.3, 0.2, 0, h - 0.1, s * (B / 2 + 0.02), c(232, 184, 44), M.SmoothPlastic)
			liegend(b, "Bandrolle", B + 0.2, 0.9, s * (L / 2 - 0.4), h - 0.7, 0, c(150, 156, 168), M.Metal, PI / 2)
		end
		for i = 1, 2 do kasten(b, "Paket", 1 + z() * 0.4, 0.8, 0.9, (i - 1.5) * L * 0.45, h + 0.5, 0, c(188, 142, 88), M.Cardboard, nil, z() - 0.5) end
	end,
	neon = function(b, L, h, B, k, z)
		anstrich(k, c(56, 46, 90), M.Metal)
		local f = if z() < 0.5 then PINK else CYAN
		kasten(b, "Leuchtkante", L + 0.1, 0.14, B + 0.1, 0, h * 0.82, 0, f, M.Neon)
		kasten(b, "Leuchtkante", L + 0.1, 0.14, B + 0.1, 0, h * 0.22, 0, if f == PINK then CYAN else PINK, M.Neon)
		eck(b, "Laufschrift", B + 0.08, -L * 0.42, h * 0.34, 0, 0.05, L * 0.84, h * 0.24, f:Lerp(c(30, 22, 60), 0.45), M.SmoothPlastic)
	end,
	-- Mauerrest zwischen zwei Säulenstümpfen
	temple = function(b, L, h, B, k, z)
		anstrich(k, STEIN_T, M.Sandstone)
		for _, s in { -1, 1 } do walze(b, "Saeulenstumpf", h + 0.3 + z() * 0.7, B + 0.3, s * (L / 2 - 0.8), h / 2 + 0.2, 0, heller(STEIN_T, 0.2), M.Limestone) end
		N.efeu(b * CFrame.Angles(0, if z() < 0.5 then 0 else PI, 0) * CFrame.new(0, h + 0.1, B / 2), L, (z() - 0.5) * L * 0.5, 2.4, h * 0.8, B, EFEU.temple, 3, 1, z)
		kasten(b, "Steinplatte", L * 0.7, 0.3, B + 0.2, 0, h - 0.05, 0, dunkler(STEIN_T, 0.15), M.Sandstone)
	end,
	-- Solarflügel auf einem Sockel
	moon = function(b, L, h, B, k, _z)
		anstrich(k, c(206, 212, 224), M.Metal)
		local p = kasten(b, "Solarfluegel", L - 0.2, 0.14, B + 0.5, 0, h + 0.4, 0, c(36, 62, 140), M.SmoothPlastic, 0.35)
		p.Reflectance = 0.25
		for _, s in { -1, 1 } do kasten(b, "Solarrahmen", 0.2, 0.18, B + 0.6, s * L * 0.25, h + 0.42, 0, c(226, 230, 238), M.Metal, 0.35) end
		kasten(b, "Leuchtkante", L + 0.06, 0.1, B + 0.06, 0, h * 0.7, 0, c(79, 195, 255), M.Neon)
	end,
	-- Schneewall
	ice = function(b, L, h, B, k, z)
		anstrich(k, c(226, 238, 248), M.Snow)
		liegend(b, "Schneekrone", L - 0.2, B + 0.1, 0, h - 0.2, 0, SCHNEE, M.Snow)
		kasten(b, "Schneefuss", L + 0.7, 0.7, B + 0.7, 0, 0.35, 0, SCHNEE, M.Snow)
		kasten(b, "Eisscholle", 1.6, h * 0.8, B + 0.3, (z() - 0.5) * L * 0.5, h * 0.42, 0, c(150, 206, 240), M.Ice, nil, nil, 0.2)
	end,
	-- Sandsäcke
	desert = function(b, L, h, B, k, _z)
		anstrich(k, c(206, 164, 108), M.Sand)
		for i = 1, 3 do liegend(b, "Sandsack", L / 3 - 0.15, 1.1, (i - 2) * L / 3, h - 0.05, 0, c(222, 184, 128), M.Carpet) end
		for _, y in { 0.33, 0.66 } do kasten(b, "Sackfuge", L + 0.06, 0.12, B + 0.06, 0, h * y, 0, c(150, 112, 70), M.Carpet) end
	end,
	-- Basaltriegel mit Kette
	lava = function(b, L, h, B, k, z)
		anstrich(k, c(74, 62, 62), M.Basalt)
		for _, s in { -1, 1 } do kasten(b, "Kettenpfosten", 0.7, h + 0.7, B + 0.3, s * (L / 2 - 0.4), h / 2 + 0.3, 0, c(96, 88, 92), M.Metal) end
		liegend(b, "Kette", L - 1.4, 0.3, 0, h + 0.25, 0, c(130, 122, 124), M.Metal)
		eck(b, "Glutriss", B + 0.08, (z() - 0.5) * L * 0.2 - L * 0.34, h * 0.34, 0, 0.16, L * 0.68, 0.42, GLUT, M.Neon)
	end,
	-- Kaimauer mit Tau und Bojen
	port = function(b, L, h, B, k, z)
		anstrich(k, c(142, 148, 150), M.Concrete)
		for _, y in { 0.55, 0.75 } do kasten(b, "Tau", L + 0.12, 0.22, B + 0.2, 0, h * y, 0, c(204, 168, 104), M.Carpet) end
		for _, s in { -1, 1 } do
			walze(b, "Poller", 0.9, 0.9, s * L * 0.36, h + 0.3, 0, c(52, 56, 66), M.Metal)
		end
		kugel(b, "Boje", 1.2, (z() - 0.5) * L * 0.4, h + 0.45, 0, c(238, 96, 44), M.SmoothPlastic)
	end,
	-- Gartenmauer mit Ziegeldach
	sakura = function(b, L, h, B, k, _z)
		anstrich(k, PUTZ_S, M.Plaster)
		kasten(b, "Mauersockel", L + 0.2, 0.7, B + 0.2, 0, 0.35, 0, c(140, 138, 134), M.Cobblestone)
		sattel(b, "Ziegeldach", L + 0.5, 0.8, B + 0.7, h - 0.05, ZIEGEL_S, M.Slate)
		for _, s in { -1, 1 } do kasten(b, "Pfosten", 0.4, h, B + 0.14, s * L * 0.34, h / 2, 0, HOLZ_S, M.Wood) end
	end,
	-- Verschlag aus Stützbalken mit Grubenlampe
	cave = function(b, L, h, B, k, _z)
		anstrich(k, c(136, 98, 66), M.WoodPlanks)
		for i = -1, 1 do kasten(b, "Stuetzbalken", 0.6, h + 0.5, B + 0.3, i * L * 0.42, h / 2 + 0.2, 0, c(104, 74, 54), M.Wood) end
		kasten(b, "Strebe", L * 0.45, 0.4, B + 0.16, -L * 0.21, h * 0.5, 0, c(116, 84, 60), M.Wood, nil, nil, 0.5)
		local g = kugel(b, "Grubenlampe", 0.6, 0, h + 0.75, 0, WARM, M.Neon)
		lampe(g, WARM)
	end,
	-- Brüstung mit Blumenkasten
	roof = function(b, L, h, B, k, z)
		anstrich(k, c(176, 98, 76), M.Brick)
		kasten(b, "Blumenkasten", L + 0.1, 0.5, B + 0.24, 0, h - 0.1, 0, c(226, 220, 206), M.Concrete)
		liegend(b, "Blumenpolster", L - 0.8, 1.1, 0, h + 0.2, 0, c(88, 148, 70), M.LeafyGrass)
		for i = 1, 3 do kelch(b, "Beetblume", 0.62, (i - 2) * L * 0.3, h + 0.78, (z() - 0.5) * 0.6, wahl({ c(255, 214, 70), c(255, 96, 96), c(220, 130, 240) }, z)) end
	end,
	zmb = function(b, L, h, B, k, _z)
		anstrich(k, c(134, 134, 130), M.Concrete)
		for i = -1, 1 do eck(b, "Warnstreifen", B + 0.1, i * L * 0.13 + 0.5, h * 0.94, 0, -PI / 2 - 0.42, h * (0.86 - math.abs(i) * 0.18), 0.34, c(150, 26, 24), M.SmoothPlastic) end
	end,
}

local function raeder(b: CFrame, L: number, B: number, d: number, f: Color3)
	for _, s in { -1, 1 } do liegend(b, "Rad", B + 0.3, d, s * L * 0.32, d / 2, 0, f, M.SmoothPlastic, PI / 2) end
end

local BLOCK: { [string]: Deckung } = {
	-- Stanzpresse
	hall = function(b, L, h, B, k, _z)
		anstrich(k, c(62, 128, 122), M.Metal)
		kasten(b, "Pressenrahmen", L + 0.24, 0.5, B + 0.24, 0, h - 0.1, 0, c(48, 54, 66), M.Metal)
		kasten(b, "Pressenrahmen", L + 0.24, 0.6, B + 0.24, 0, 0.3, 0, c(48, 54, 66), M.Metal)
		for _, s in { -1, 1 } do
			walze(b, "Presskolben", 1.2, 1.6, s * L * 0.28, h + 0.5, 0, c(196, 202, 212), M.Metal)
			kasten(b, "Pressenoeffnung", L * 0.28, h * 0.4, B + 0.1, s * L * 0.28, h * 0.5, 0, c(30, 34, 42), M.SmoothPlastic)
			kasten(b, "Warnkante", L * 0.3, 0.24, B + 0.16, s * L * 0.28, h * 0.26, 0, c(232, 184, 44), M.SmoothPlastic)
		end
		kasten(b, "Bedienfeld", 1.2, 0.9, B + 0.2, 0, h * 0.58, 0, c(255, 176, 60), M.Neon)
	end,
	-- Imbisswagen
	neon = function(b, L, h, B, k, z)
		local f = if z() < 0.5 then PINK else CYAN
		anstrich(k, f:Lerp(c(60, 48, 100), 0.62), M.Metal)
		raeder(b, L, B, 1.5, c(30, 28, 44))
		for _, s in { -1, 1 } do kasten(b, "Theke", L * 0.55, h * 0.36, 0.1, -L * 0.08, h * 0.62, s * (B / 2 + 0.04), c(255, 226, 160), M.SmoothPlastic) end
		kasten(b, "Leuchtkante", L * 0.62, 0.16, B + 0.3, -L * 0.08, h * 0.84, 0, f, M.Neon)
		kasten(b, "Leuchtkante", L + 0.1, 0.12, B + 0.1, 0, h * 0.4, 0, if f == PINK then CYAN else PINK, M.Neon)
		kasten(b, "Dachschild", L * 0.5, 0.9, 0.3, 0, h + 0.5, 0, c(40, 32, 66), M.Metal)
		eck(b, "Dachschrift", 0.4, -L * 0.22, h + 0.24, 0, 0.05, L * 0.44, 0.5, f, M.Neon)
	end,
	-- Altar mit Opferfeuer
	temple = function(b, L, h, B, k, _z)
		anstrich(k, STEIN_T, M.Sandstone)
		kasten(b, "Altarstufe", L + 0.7, 0.7, B + 0.7, 0, 0.35, 0, dunkler(STEIN_T, 0.2), M.Sandstone)
		kasten(b, "Altarplatte", L + 0.5, 0.45, B + 0.5, 0, h - 0.1, 0, heller(STEIN_T, 0.25), M.Limestone)
		for i = -1, 1 do kasten(b, "Altarpfeiler", 0.8, h - 1, B + 0.3, i * L * 0.36, h / 2, 0, heller(STEIN_T, 0.15), M.Limestone) end
		walze(b, "Opferschale", 0.5, 2, 0, h + 0.35, 0, c(146, 104, 52), M.Metal)
		kugel(b, "Opferfeuer", 1.1, 0, h + 0.75, 0, FEUER, M.Neon)
		for _, s in { -1, 1 } do kugel(b, "Statuenkopf", 1.3, s * L * 0.34, h + 0.6, 0, c(150, 146, 128), M.Slate) end
	end,
	-- Wohnmodul mit Bullaugen
	moon = function(b, L, h, B, k, _z)
		anstrich(k, c(226, 230, 238), M.Metal)
		for _, s in { -1, 1 } do
			kasten(b, "Modulring", 0.5, h + 0.24, B + 0.24, s * (L / 2 - 0.5), h / 2, 0, c(104, 114, 134), M.Metal)
			liegend(b, "Bullauge", B + 0.18, 1.5, s * L * 0.2, h * 0.6, 0, c(110, 204, 255), M.Neon, PI / 2)
		end
		local p = kasten(b, "Solarfluegel", L * 0.6, 0.12, B - 0.5, 0, h + 0.5, 0, c(36, 62, 140), M.SmoothPlastic)
		p.Reflectance = 0.25
		kasten(b, "Modulstreifen", L * 0.8, 0.4, B + 0.08, 0, h * 0.25, 0, c(236, 130, 48), M.SmoothPlastic)
		walze(b, "Antenne", 1.2, 0.14, L * 0.4, h + 0.6, B * 0.3, c(190, 196, 208), M.Metal)
	end,
	-- Großer Eisblock, in dem etwas eingefroren ist
	ice = function(b, L, h, B, k, z)
		anstrich(k, c(128, 192, 234), M.Ice, 0.1)
		kasten(b, "Schneehaube", L + 0.5, 0.6, B + 0.5, 0, h + 0.05, 0, SCHNEE, M.Snow)
		kasten(b, "Schneefuss", L + 0.8, 0.6, B + 0.8, 0, 0.3, 0, SCHNEE, M.Snow)
		kasten(b, "Eingefrorenes", L * 0.34, h * 0.4, B + 0.06, -L * 0.1, h * 0.52, 0, c(70, 116, 160), M.Ice, nil, nil, 0.25)
		for i = 1, 3 do kasten(b, "Eiszapfen", 0.35, 0.9 + z(), B + 0.3, (i - 2) * L * 0.33, h - 0.7, 0, c(212, 238, 250), M.Ice) end
	end,
	-- Marktkarren mit gestreiftem Tuch
	desert = function(b, L, h, B, k, z)
		anstrich(k, c(158, 108, 62), M.WoodPlanks)
		raeder(b, L, B, 1.8, c(92, 62, 40))
		local f = wahl({ c(200, 66, 48), c(38, 124, 138), c(214, 140, 40) }, z)
		for i = 1, 5 do kasten(b, "Markise", (L + 0.1) / 5, 0.7, B + 0.4, (i - 3) * (L + 0.1) / 5, h - 0.2, 0, if i % 2 == 1 then f else c(248, 234, 204), M.Leather) end
		for i = 1, 2 do walze(b, "Tonkrug", 1, 1, (i - 1.5) * L * 0.4, h + 0.6, 0, c(182, 96, 58), M.Slate) end
	end,
	-- Schmelzbecken
	lava = function(b, L, h, B, k, _z)
		anstrich(k, c(76, 64, 64), M.Basalt)
		kasten(b, "Lavabad", L - 1.6, 0.14, math.min(2.8, B - 1.4), 0, h + 0.05, 0, GLUT, M.Neon)
		for _, s in { -1, 1 } do
			kasten(b, "Beckenrand", L + 0.2, 0.6, 0.7, 0, h + 0.05, s * (B / 2 - 0.25), c(98, 84, 82), M.Rock)
			kasten(b, "Beckenrand", 0.7, 0.6, B + 0.2, s * (L / 2 - 0.25), h + 0.05, 0, c(98, 84, 82), M.Rock)
			kasten(b, "Lavanase", 0.5, h * 0.5, B + 0.12, s * L * 0.24, h * 0.72, 0, GLUT, M.Neon)
		end
		kasten(b, "Eisenband", L + 0.12, 0.4, B + 0.2, 0, h * 0.3, 0, c(112, 104, 106), M.Metal)
	end,
	-- Seecontainer
	port = function(b, L, h, B, k, z)
		local f = wahl(BUNT, z)
		anstrich(k, f, M.Metal)
		local d = dunkler(f, 0.3)
		for i = -3, 3 do kasten(b, "Rippe", 0.4, h - 0.5, B + 0.2, i * L * 0.135, h / 2, 0, d, M.Metal) end
		for _, y in { 0.12, h + 0.02 } do kasten(b, "Containerrahmen", L + 0.2, 0.26, B + 0.2, 0, y, 0, d, M.Metal) end
		kasten(b, "Riegel", 0.2, h - 0.8, B * 0.4, L / 2 + 0.04, h / 2, 0, c(204, 206, 210), M.Metal)
		eck(b, "Containerschild", B + 0.26, -L * 0.16, h - 0.35, 0, -PI / 2 - 0.4, h * 0.66, 0.46, c(18, 20, 28), M.SmoothPlastic) -- aufgeschlitzt
	end,
	-- Steinbecken mit Teich und roter Brücke
	sakura = function(b, L, h, B, k, z)
		anstrich(k, c(150, 146, 138), M.Cobblestone)
		local w = kasten(b, "Teich", L - 1, 0.12, B - 1, 0, h + 0.04, 0, c(74, 146, 168), M.SmoothPlastic)
		w.Reflectance = 0.3
		for _, s in { -1, 1 } do kasten(b, "Teichrand", L + 0.3, 0.5, 0.6, 0, h, s * (B / 2 - 0.2), c(188, 182, 170), M.Limestone) end
		kasten(b, "Bruecke", 1.6, 0.2, B + 0.2, 0, h + 0.65, 0, ROT_S, M.Wood)
		for _, s in { -1, 1 } do kasten(b, "Brueckengelaender", 0.16, 0.5, B + 0.2, s * 0.75, h + 0.95, 0, dunkler(ROT_S, 0.15), M.Wood) end
		for i = 1, 3 do walze(b, "Seerose", 0.08, 0.8 + z() * 0.4, (i - 2) * L * 0.32 + 0.6, h + 0.14, (z() - 0.5) * B * 0.4, if i == 2 then c(255, 180, 210) else c(94, 150, 78), M.SmoothPlastic) end
	end,
	-- Erzzug: zwei Loren
	cave = function(b, L, h, B, k, z)
		anstrich(k, c(126, 92, 72), M.CorrodedMetal)
		kasten(b, "Lorenspalt", 0.8, h - 0.4, B + 0.06, 0, h / 2 + 0.15, 0, c(40, 34, 50), M.SmoothPlastic)
		raeder(b, L, B, 1.4, c(74, 70, 80))
		for _, s in { -1, 1 } do
			kasten(b, "Lorenrand", L * 0.44, 0.35, B + 0.26, s * L * 0.26, h - 0.1, 0, c(92, 84, 92), M.Metal)
			kasten(b, "Erz", L * 0.34, 0.8, B * 0.7, s * L * 0.26, h + 0.2, 0, c(96, 84, 108), M.Rock, 0.1, s * 0.3)
			local f = wahl(KRISTALL, z)
			local p = kasten(b, "Kristallstueck", 0.6, 1.5, 0.6, s * L * 0.22, h + 0.6, (z() - 0.5) * B * 0.4, f, M.Neon, 0.35 * s, 0.6, 0.25)
			if s == 1 then lampe(p, f) end
		end
	end,
	-- Klimagerät
	roof = function(b, L, h, B, k, _z)
		anstrich(k, c(206, 210, 214), M.Metal)
		for _, s in { -1, 1 } do
			walze(b, "Luefterrad", 0.5, B * 0.72, s * L * 0.25, h + 0.15, 0, c(66, 72, 82), M.Metal)
			kasten(b, "Luefterblatt", B * 0.64, 0.08, 0.5, s * L * 0.25, h + 0.44, 0, c(168, 174, 184), M.Metal, nil, 0.6)
			kasten(b, "Luefterblatt", B * 0.64, 0.08, 0.5, s * L * 0.25, h + 0.45, 0, c(168, 174, 184), M.Metal, nil, 0.6 + PI / 2)
			kasten(b, "Lamellen", L * 0.36, h * 0.55, B + 0.1, s * L * 0.25, h * 0.52, 0, c(118, 126, 138), M.Metal)
		end
		kasten(b, "Geraetefuss", L + 0.2, 0.4, B + 0.2, 0, 0.2, 0, c(90, 96, 106), M.Metal)
	end,
	zmb = function(b, L, h, B, k, _z)
		anstrich(k, c(116, 88, 72), M.CorrodedMetal)
		for i = -2, 2 do kasten(b, "Rippe", 0.4, h - 0.5, B + 0.2, i * L * 0.19, h / 2, 0, c(84, 66, 58), M.CorrodedMetal) end
	end,
}

local FASS: { [string]: Deckung } = {
	hall = function(b, L, h, _B, k, z)
		local f = wahl({ c(176, 66, 48), c(56, 104, 158), c(206, 158, 48), c(84, 134, 92) }, z)
		anstrich(k, f, M.Metal)
		for _, y in { 0.3, 0.7 } do walze(b, "Fassring", 0.2, L + 0.14, 0, h * y, 0, dunkler(f, 0.4), M.Metal) end
		walze(b, "Fassdeckel", 0.12, L * 0.84, 0, h + 0.04, 0, dunkler(f, 0.3), M.Metal)
	end,
	-- Hologramm-Säule
	neon = function(b, L, h, _B, k, z)
		local f = if z() < 0.5 then PINK else CYAN
		anstrich(k, c(62, 52, 98), M.Metal)
		walze(b, "Leuchtring", 0.16, L + 0.1, 0, h * 0.86, 0, f, M.Neon)
		walze(b, "Leuchtring", 0.16, L + 0.1, 0, h * 0.2, 0, if f == PINK then CYAN else PINK, M.Neon)
		local p = kasten(b, "Hologramm", 0.8, 0.8, 0.8, 0, h + 0.75, 0, f, M.Neon, PI / 4, PI / 4)
		p.Transparency = 0.35
		lampe(p, f)
	end,
	-- Säulentrommel, manche mit Statuenkopf
	temple = function(b, L, h, _B, k, z)
		anstrich(k, heller(STEIN_T, 0.2), M.Limestone)
		kasten(b, "Trommelfuss", L + 0.25, 0.45, L + 0.25, 0, 0.22, 0, dunkler(STEIN_T, 0.15), M.Sandstone)
		if z() < 0.4 then
			kugel(b, "Statuenkopf", 1.7, 0, h + 0.4, 0, c(158, 152, 132), M.Slate)
			kasten(b, "Statuennase", 0.3, 0.6, 1.9, 0, h + 0.4, 0, c(140, 134, 116), M.Slate)
		else
			kasten(b, "Kapitell", L + 0.04, 0.4, L + 0.04, 0, h - 0.1, 0, STEIN_T, M.Sandstone, nil, z() * 0.4)
			N.efeuRund(b, L, h * 0.3, h, EFEU.temple, 2, z)
		end
	end,
	-- Sauerstofftank
	moon = function(b, L, h, _B, k, _z)
		anstrich(k, c(228, 232, 240), M.Metal)
		kugel(b, "Tankkuppel", L * 0.92, 0, h, 0, c(214, 220, 230), M.Metal)
		walze(b, "Leuchtring", 0.12, L + 0.08, 0, h * 0.8, 0, c(79, 195, 255), M.Neon)
		walze(b, "Tankring", 0.6, L + 0.12, 0, h * 0.4, 0, c(236, 130, 48), M.SmoothPlastic)
	end,
	-- Eissäule mit Schneekugel
	ice = function(b, L, h, _B, k, _z)
		anstrich(k, c(160, 212, 242), M.Ice, 0.08)
		kugel(b, "Schneekugel", L, 0, h + 0.55 - L / 2, 0, SCHNEE, M.Snow) -- schaut nur 0,55 über den Rand: braucht keine Hülle
		walze(b, "Schneefuss", 0.5, L + 0.7, 0, 0.25, 0, SCHNEE, M.Snow)
	end,
	-- Tonkrug
	desert = function(b, L, h, _B, k, z)
		local f = wahl({ c(188, 98, 58), c(206, 128, 76), c(162, 80, 52) }, z)
		anstrich(k, f, M.Slate)
		walze(b, "Krughals", 0.5, L * 0.6, 0, h + 0.2, 0, dunkler(f, 0.15), M.Slate)
		walze(b, "Krugrand", 0.2, L * 0.8, 0, h + 0.48, 0, heller(f, 0.15), M.Slate)
		walze(b, "Krugmuster", 0.5, L + 0.06, 0, h * 0.68, 0, c(246, 226, 178), M.Slate)
	end,
	-- Schmelztiegel
	lava = function(b, L, h, _B, k, _z)
		anstrich(k, c(88, 78, 80), M.Metal)
		walze(b, "Tiegelrand", 0.5, L + 0.36, 0, h - 0.15, 0, c(116, 106, 108), M.Metal)
		local g = walze(b, "Schmelze", 0.12, L * 0.78, 0, h + 0.12, 0, c(255, 142, 40), M.Neon)
		walze(b, "Glutring", 0.14, L + 0.08, 0, h * 0.36, 0, GLUT, M.Neon)
		lampe(g, GLUT)
	end,
	-- Boje oder Möwenpfahl
	port = function(b, L, h, _B, k, z)
		if z() < 0.6 then
			anstrich(k, c(222, 74, 48), M.SmoothPlastic)
			walze(b, "Bojenband", h * 0.3, L + 0.08, 0, h * 0.6, 0, c(242, 242, 236), M.SmoothPlastic)
			walze(b, "Bojenspitze", 0.8, L * 0.5, 0, h + 0.4, 0, c(222, 74, 48), M.SmoothPlastic)
			kugel(b, "Bojenlicht", 0.6, 0, h + 0.95, 0, c(255, 220, 90), M.Neon)
		else
			anstrich(k, c(126, 96, 70), M.Wood)
			walze(b, "Tau", 0.7, L + 0.24, 0, h * 0.7, 0, c(210, 176, 112), M.Carpet)
			kugel(b, "Moewe", 0.8, 0, h + 0.45, 0, c(246, 246, 246), M.SmoothPlastic)
			kasten(b, "Moewenfluegel", 0.5, 0.14, 1.3, -0.1, h + 0.6, 0, c(150, 158, 170), M.SmoothPlastic)
			kasten(b, "Moewenschnabel", 0.4, 0.14, 0.14, 0.5, h + 0.5, 0, c(244, 170, 40), M.SmoothPlastic)
		end
	end,
	-- Steinlaterne
	sakura = function(b, L, h, _B, k, _z)
		anstrich(k, c(172, 170, 162), M.Granite)
		kasten(b, "Laternenlicht", L * 0.82, 0.7, L * 0.82, 0, h * 0.78, 0, WARM, M.Neon)
		walze(b, "Laternendach", 0.35, L + 0.7, 0, h + 0.1, 0, c(120, 120, 116), M.Slate)
		walze(b, "Laternendach", 0.36, L * 0.7, 0, h + 0.4, 0, c(120, 120, 116), M.Slate)
		kugel(b, "Laternenknauf", 0.55, 0, h + 0.7, 0, c(150, 150, 144), M.Slate)
	end,
	-- Riesenpilz
	cave = function(b, L, h, _B, k, z)
		local f = wahl({ c(196, 88, 220), c(72, 190, 210), c(226, 96, 130) }, z)
		anstrich(k, c(104, 90, 100), M.SmoothPlastic) -- dunkel anmalen: Unter der eigenen Lampe wird er von allein hell (mit 158 war er noch fast weiß)
		walze(b, "Pilzkrempe", 0.5, L + 0.9, 0, h, 0, f, M.SmoothPlastic)
		local hut = kasten(b, "Pilzhut", L + 1.05, 1.5, L + 1.05, 0, h - 0.02, 0, heller(f, 0.12), M.SmoothPlastic) -- schaut 0,73 über den Stamm
		local kuppel = Instance.new("SpecialMesh")
		kuppel.MeshType = Enum.MeshType.Sphere
		kuppel.Parent = hut
		local p = walze(b, "Pilzleuchten", 0.14, L + 0.6, 0, h - 0.3, 0, heller(f, 0.4), M.Neon)
		lampe(p, heller(f, 0.3))
	end,
	-- Pflanzkübel
	roof = function(b, L, h, _B, k, z)
		anstrich(k, c(196, 112, 78), M.Slate)
		walze(b, "Kuebelrand", 0.4, L + 0.3, 0, h - 0.1, 0, c(214, 132, 96), M.Slate)
		rosette(b, "Kuebelbusch", L * 1.12, 1.1, 0, h + 0.04, 0, c(82, 146, 72), nil, L)
		kelch(b, "Beetblume", 0.6, 0.1, h + 0.5, 0.1, wahl({ c(255, 214, 70), c(255, 110, 120), c(236, 236, 250) }, z))
	end,
	zmb = function(b, L, h, _B, k, _z)
		anstrich(k, c(106, 122, 72), M.CorrodedMetal)
		walze(b, "Giftring", 0.2, L + 0.1, 0, h * 0.7, 0, c(150, 255, 80), M.Neon)
	end,
}

-- Niedrige Deckung einkleiden. art: „kiste“ (auch die Kisten aus dem Kartenplan), „sperre“, „cont“, „fass“
function WD.deckung(art: string, x: number, zz: number, sx: number, h: number, sz: number, k: Part, z: Zufall)
	local L, B = math.max(sx, sz), math.min(sx, sz)
	local b = CFrame.new(x, 0, zz)
	if sz > sx then b = b * CFrame.Angles(0, PI / 2, 0) end
	-- Lange, schmale Kisten aus dem Kartenplan sehen als Mauer/Fließband/Kaimauer besser aus denn als gestreckte Kiste
	local tab = KISTE
	if art == "fass" then
		tab = FASS
	elseif art == "cont" then
		tab = BLOCK
	elseif art == "sperre" then
		tab = SPERRE
	elseif L > B * 2.4 and L <= 13 then
		tab = if B < 3 then SPERRE else BLOCK
	end
	local f = tab[welt] or tab.zmb
	N.toenen(x, zz)
	f(b, L, h, B, k, z)
	N.toenen()
end

-- Farbe einer hohen Wand am Ort x/z: leicht anders als die der nächsten
function WD.wandton(x: number, z: number, f: Color3): Color3
	N.toenen(x, z)
	local r = N.abweichung(f)
	N.toenen()
	return r
end

-- ---------------------------------------------------------------------------------------------------------
-- 2. Rundtürme
-- ---------------------------------------------------------------------------------------------------------

type Turm = (b: CFrame, d: number, h: number, k: Part, z: Zufall) -> ()
local TURM: { [string]: Turm } = {
	-- Silo
	hall = function(b, d, h, k)
		anstrich(k, c(168, 176, 190), M.Metal)
		for _, y in { 0.3, 0.6 } do walze(b, "Siloring", 0.4, d + 0.3, 0, h * y, 0, c(90, 98, 114), M.Metal) end
		walze(b, "Siloband", 1.2, d + 0.12, 0, h * 0.8, 0, c(232, 184, 44), M.SmoothPlastic)
		walze(b, "Silodach", 0.9, d * 0.8, 0, h + 0.4, 0, c(120, 128, 144), M.Metal)
		walze(b, "Silodach", 0.8, d * 0.4, 0, h + 1.2, 0, c(90, 98, 114), M.Metal)
		kasten(b, "Siloleiter", 0.9, h, 0.2, 0, h / 2, d / 2 + 0.12, c(70, 76, 90), M.Metal)
		local g = kugel(b, "Warnlicht", 0.8, 0, h + 1.9, 0, c(255, 90, 60), M.Neon)
		lampe(g, c(255, 170, 90))
	end,
	-- Werbesäule
	neon = function(b, d, h, k)
		anstrich(k, c(60, 50, 96), M.Metal)
		for i, y in { 0.08, 0.36, 0.64, 0.95 } do walze(b, "Leuchtring", 0.2, d + 0.2, 0, h * y, 0, if i % 2 == 0 then PINK else CYAN, M.Neon) end
		for i = 0, 3 do
			local w = b * CFrame.Angles(0, i * PI / 2, 0)
			kasten(w, "Werbetafel", d * 0.55, h * 0.22, 0.24, 0, h * (if i % 2 == 0 then 0.5 else 0.78), d / 2, if i % 2 == 0 then c(255, 48, 58) else c(120, 90, 255), M.SmoothPlastic)
		end
		local g = walze(b, "Hologrammring", 0.3, math.min(2.9, d * 0.5), 0, h + 1.4, 0, PINK, M.Neon)
		g.Transparency = 0.3
		walze(b, "Turmkappe", 0.5, d + 0.8, 0, h + 0.2, 0, c(40, 32, 68), M.Metal)
	end,
	-- Riesensäule mit Feuerschale
	temple = function(b, d, h, k, z)
		anstrich(k, heller(STEIN_T, 0.18), M.Limestone)
		kasten(b, "Saeulenfuss", d + 0.5, 1.2, d + 0.5, 0, 0.6, 0, dunkler(STEIN_T, 0.15), M.Sandstone)
		for _, y in { 0.34, 0.67 } do walze(b, "Trommelfuge", 0.25, d + 0.12, 0, h * y, 0, dunkler(STEIN_T, 0.3), M.Sandstone) end
		walze(b, "Kapitell", 0.8, d + 0.9, 0, h - 0.4, 0, STEIN_T, M.Sandstone)
		kasten(b, "Kapitell", d + 1.6, 0.8, d + 1.6, 0, h + 0.4, 0, heller(STEIN_T, 0.1), M.Sandstone)
		N.efeuRund(b, d, h * 0.3, h - 1, EFEU.temple, 6, z)
		walze(b, "Feuerschale", 0.6, d * 0.7, 0, h + 1.1, 0, c(146, 104, 52), M.Metal)
		kugel(b, "Feuer", d * 0.4, 0, h + 1.8, 0, FEUER, M.Neon)
	end,
	-- Startbereite Rakete
	moon = function(b, d, h, k)
		anstrich(k, c(232, 236, 244), M.Metal)
		walze(b, "Raketenduese", 1, d + 0.4, 0, 0.5, 0, c(84, 92, 110), M.Metal)
		walze(b, "Raketenband", 1.4, d + 0.1, 0, h * 0.8, 0, c(228, 84, 60), M.SmoothPlastic)
		walze(b, "Leuchtring", 0.16, d + 0.14, 0, h * 0.45, 0, c(79, 195, 255), M.Neon)
		walze(b, "Raketenhals", 2, d * 0.78, 0, h + 1, 0, c(232, 236, 244), M.Metal)
		kugel(b, "Raketenspitze", d * 0.78, 0, h + 2, 0, c(228, 84, 60), M.SmoothPlastic)
		for i = 0, 1 do liegend(b, "Bullauge", d + 0.12, 1.3, 0, h * 0.63, 0, c(110, 204, 255), M.Neon, i * PI / 2) end
		local g = kugel(b, "Warnlicht", 0.6, 0, h + 2.2 + d * 0.39, 0, c(255, 80, 70), M.Neon)
		lampe(g, c(150, 210, 255))
	end,
	-- Eisturm
	ice = function(b, d, h, k, z)
		anstrich(k, c(134, 198, 238), M.Ice, 0.1)
		walze(b, "Schneefuss", 0.8, d + 0.8, 0, 0.4, 0, SCHNEE, M.Snow)
		walze(b, "Schneehaube", 0.7, d + 0.8, 0, h + 0.2, 0, SCHNEE, M.Snow)
		kugel(b, "Schneehaube", d * 0.95, 0, h + 0.3, 0, SCHNEE, M.Snow)
		for i = 0, 4 do
			local w = b * CFrame.Angles(0, i * PI * 0.4, 0)
			kasten(w, "Eiszapfen", 0.4, 1.4 + z() * 2, 0.4, 0, h - 1.2, d / 2 + 0.2, c(214, 240, 252), M.Ice)
		end
		walze(b, "Eisband", 0.5, d + 0.2, 0, h * 0.45, 0, c(96, 160, 214), M.Ice)
	end,
	-- Minarett
	desert = function(b, d, h, k)
		anstrich(k, c(226, 176, 118), M.Sandstone)
		walze(b, "Turmsockel", 1.2, d + 0.6, 0, 0.6, 0, c(178, 122, 74), M.Sandstone)
		walze(b, "Musterband", 0.9, d + 0.1, 0, h * 0.55, 0, c(40, 132, 142), M.Slate)
		walze(b, "Balkon", 0.5, d + 1.6, 0, h * 0.8, 0, c(178, 122, 74), M.Sandstone)
		for i = 0, 3 do kasten(b * CFrame.Angles(0, i * PI / 2, 0), "Turmschlitz", 0.7, 1.8, 0.2, 0, h * 0.9, d / 2, c(74, 48, 40), M.SmoothPlastic) end
		walze(b, "Kuppelring", 0.5, d + 0.5, 0, h + 0.1, 0, c(178, 122, 74), M.Sandstone)
		kugel(b, "Goldkuppel", d * 0.92, 0, h + 0.5, 0, c(236, 178, 62), M.Metal)
		walze(b, "Kuppelspitze", 1.6, 0.25, 0, h + 0.5 + d * 0.5, 0, c(236, 178, 62), M.Metal)
	end,
	-- Schlot
	lava = function(b, d, h, k)
		anstrich(k, c(82, 68, 68), M.Basalt)
		walze(b, "Schlotfuss", 1.6, d + 0.7, 0, 0.8, 0, c(64, 54, 56), M.Rock)
		walze(b, "Schlotring", 1, d + 0.5, 0, h - 0.4, 0, c(104, 90, 88), M.Rock)
		for i = 0, 2 do kasten(b * CFrame.Angles(0, i * PI * 0.67, 0), "Glutriss", 0.22, h * 0.6, 0.2, 0, h * 0.5, d / 2, GLUT, M.Neon, nil, nil, 0.12 * (i - 1)) end
		local g = walze(b, "Schlotglut", 0.4, math.min(2.9, d * 0.6), 0, h + 0.2, 0, c(255, 150, 50), M.Neon)
		walze(b, "Kettenring", 0.3, d + 0.24, 0, h * 0.7, 0, c(134, 126, 128), M.Metal)
		lampe(g, GLUT, 24)
	end,
	-- Leuchtturm
	port = function(b, d, h, k)
		anstrich(k, c(240, 238, 230), M.Concrete)
		for _, y in { 0.2, 0.52, 0.84 } do walze(b, "Turmstreifen", h * 0.16, d + 0.08, 0, h * y, 0, c(212, 62, 48), M.Concrete) end
		walze(b, "Galerie", 0.4, d + 1.4, 0, h + 0.15, 0, c(52, 60, 74), M.Metal)
		walze(b, "Leuchtfeuer", 1.8, math.min(2.9, d * 0.5), 0, h + 1.2, 0, c(255, 226, 130), M.Neon)
		walze(b, "Turmdach", 0.5, d * 0.8, 0, h + 2.3, 0, c(212, 62, 48), M.Metal)
		kugel(b, "Turmknauf", d * 0.34, 0, h + 2.6, 0, c(212, 62, 48), M.Metal)
	end,
	-- Pagodenturm
	sakura = function(b, d, h, k)
		anstrich(k, PUTZ_S, M.Plaster)
		walze(b, "Turmsockel", 1, d + 0.6, 0, 0.5, 0, c(140, 138, 134), M.Cobblestone)
		for i, y in { 0.5, 0.75, 1 } do
			kasten(b, "Pagodendach", d + 2.8 - i * 0.4, 0.4, d + 2.8 - i * 0.4, 0, h * y, 0, ZIEGEL_S, M.Slate)
			kasten(b, "Pagodenbalken", d + 1 - i * 0.1, 0.4, d + 1 - i * 0.1, 0, h * y - 0.4, 0, ROT_S, M.Wood)
		end
		walze(b, "Pagodendach", 0.6, d * 0.7, 0, h + 0.5, 0, ZIEGEL_S, M.Slate)
		walze(b, "Pagodenspitze", 2.4, 0.35, 0, h + 1.8, 0, c(226, 178, 70), M.Metal)
	end,
	-- Tropfsteinsäule mit Kristallen
	cave = function(b, d, h, k, z)
		anstrich(k, c(108, 88, 132), M.Rock)
		walze(b, "Tropfsteinfuss", 1.4, d + 0.7, 0, 0.7, 0, c(92, 74, 114), M.Rock)
		walze(b, "Tropfsteinkopf", 1.6, d + 1.2, 0, h - 0.6, 0, c(92, 74, 114), M.Rock)
		local f = wahl(KRISTALL, z)
		for i = 0, 3 do
			local p = kasten(b * CFrame.Angles(0, i * PI * 0.5 + z() * 0.4, 0), "Kristall", 0.8, 2.6 + z() * 1.6, 0.8, 0, h * 0.62 + (i % 2) * 2, d / 2 + 0.1, if i % 2 == 0 then f else KRISTALL[2], M.Neon, 0.5)
			if i == 0 then lampe(p, f, 22) end
		end
	end,
	-- Wassertank
	roof = function(b, d, h, k)
		anstrich(k, c(160, 112, 72), M.WoodPlanks)
		walze(b, "Tanksockel", 1.2, d + 0.6, 0, 0.6, 0, c(140, 144, 150), M.Concrete)
		for _, y in { 0.3, 0.55, 0.8 } do walze(b, "Tankreifen", 0.24, d + 0.16, 0, h * y, 0, c(84, 90, 100), M.Metal) end
		walze(b, "Tankdach", 0.6, d + 0.9, 0, h + 0.2, 0, c(74, 106, 116), M.Slate)
		walze(b, "Tankdach", 0.7, d * 0.66, 0, h + 0.8, 0, c(74, 106, 116), M.Slate)
		walze(b, "Tankdach", 0.7, d * 0.3, 0, h + 1.4, 0, c(74, 106, 116), M.Slate)
		kasten(b, "Tankleiter", 0.8, h, 0.2, 0, h / 2, d / 2 + 0.12, c(84, 90, 100), M.Metal)
	end,
	zmb = function(b, d, h, k)
		anstrich(k, c(116, 104, 98), M.Concrete)
		walze(b, "Turmkappe", 0.6, d + 0.8, 0, h + 0.2, 0, c(80, 72, 70), M.CorrodedMetal)
	end,
}

function WD.rundturm(x: number, zz: number, d: number, h: number, k: Part, z: Zufall)
	N.toenen(x, zz)
	local f = TURM[welt] or TURM.zmb
	f(CFrame.new(x, 0, zz), d, h, k, z)
	N.toenen()
end

-- ---------------------------------------------------------------------------------------------------------
-- 3. Häuser und Hütten
-- ---------------------------------------------------------------------------------------------------------

type Haus = {
	farben: { Color3 }, mat: Enum.Material,
	sockel: Stoff, ecke: Stoff?,
	dach: string, dachfarben: { Color3 }, dachmat: Enum.Material,
	rahmen: Color3, glas: { Color3 }, leucht: number, -- Fensterrahmen, Scheibenfarben (hell, dunkel), Anteil leuchtender Fenster
	fb: number, fh: number, rund: boolean?, -- Fenstermaße; runde Bullaugen
	tuer: Stoff,
}
local DUNKELGLAS = c(40, 54, 74)
local GLASGLANZ = 0.34 -- so stark spiegelt eine dunkle Scheibe den Nachthimmel (kostet nichts, anders als durchsichtiges Glas); am Tag weniger, sonst wird sie hellblau
local HAUS: { [string]: Haus } = {
	hall = { farben = { c(122, 136, 158), c(150, 120, 92), c(98, 128, 132) }, mat = M.Metal, sockel = { c(66, 72, 86), M.Concrete }, ecke = { c(78, 86, 104), M.Metal }, dach = "flach", dachfarben = { c(70, 78, 94) }, dachmat = M.Metal,
		rahmen = c(58, 64, 78), glas = { WARM, DUNKELGLAS }, leucht = 0.55, fb = 2, fh = 1.6, tuer = { c(214, 160, 50), M.Metal } },
	neon = { farben = { c(74, 60, 118), c(58, 66, 122), c(98, 58, 112) }, mat = M.Metal, sockel = { c(40, 34, 66), M.Metal }, dach = "flach", dachfarben = { c(42, 36, 70) }, dachmat = M.Metal,
		rahmen = c(36, 30, 60), glas = { CYAN, c(74, 40, 108) }, leucht = 0.6, fb = 2.2, fh = 1, tuer = { c(110, 230, 255), M.SmoothPlastic } },
	temple = { farben = { c(206, 188, 144), c(190, 172, 128), c(214, 200, 164) }, mat = M.Sandstone, sockel = { c(160, 144, 104), M.Sandstone }, dach = "tempel", dachfarben = { c(176, 92, 62), c(190, 108, 70) }, dachmat = M.ClayRoofTiles,
		rahmen = c(160, 144, 104), glas = { WARM, c(66, 56, 42) }, leucht = 0.2, fb = 1.1, fh = 2.4, tuer = { c(94, 68, 42), M.Wood } },
	moon = { farben = { c(226, 230, 238), c(204, 212, 224) }, mat = M.Metal, sockel = { c(98, 108, 128), M.Metal }, ecke = { c(140, 150, 170), M.Metal }, dach = "tonne", dachfarben = { c(214, 220, 230) }, dachmat = M.Metal,
		rahmen = c(98, 108, 128), glas = { c(110, 204, 255), DUNKELGLAS }, leucht = 0.6, fb = 1.7, fh = 1.7, rund = true, tuer = { c(236, 130, 48), M.Metal } },
	ice = { farben = { c(136, 100, 72), c(120, 88, 66), c(170, 62, 52) }, mat = M.WoodPlanks, sockel = { SCHNEE, M.Snow }, ecke = { c(236, 240, 244), M.Wood }, dach = "schnee", dachfarben = { SCHNEE }, dachmat = M.Snow,
		rahmen = c(236, 240, 244), glas = { WARM, c(86, 120, 150) }, leucht = 0.8, fb = 1.6, fh = 1.7, tuer = { c(60, 100, 86), M.Wood } },
	desert = { farben = { c(222, 172, 116), c(236, 196, 146), c(206, 150, 98) }, mat = M.Sandstone, sockel = { c(176, 122, 76), M.Sandstone }, dach = "lehm", dachfarben = { c(196, 144, 92) }, dachmat = M.Sandstone,
		rahmen = c(120, 78, 48), glas = { WARM, c(70, 46, 38) }, leucht = 0.15, fb = 1.1, fh = 1.5, tuer = { c(40, 118, 132), M.Wood } },
	lava = { farben = { c(88, 74, 74), c(76, 66, 72) }, mat = M.Basalt, sockel = { c(60, 50, 52), M.Rock }, ecke = { c(112, 104, 108), M.Metal }, dach = "flach", dachfarben = { c(62, 54, 58) }, dachmat = M.Rock,
		rahmen = c(56, 48, 50), glas = { GLUT, c(255, 150, 50) }, leucht = 0.9, fb = 1.8, fh = 0.6, tuer = { c(112, 104, 108), M.Metal } },
	port = { farben = { c(66, 130, 148), c(186, 84, 62), c(226, 218, 200), c(70, 100, 150) }, mat = M.WoodPlanks, sockel = { c(128, 132, 134), M.Concrete }, ecke = { c(238, 236, 228), M.Wood }, dach = "sattel", dachfarben = { c(84, 94, 108), c(120, 66, 54) }, dachmat = M.Metal,
		rahmen = c(238, 236, 228), glas = { WARM, c(60, 82, 104) }, leucht = 0.4, fb = 1.5, fh = 1.7, tuer = { c(238, 236, 228), M.Wood } },
	sakura = { farben = { c(242, 234, 218), c(236, 224, 204) }, mat = M.Plaster, sockel = { c(140, 138, 134), M.Cobblestone }, ecke = { HOLZ_S, M.Wood }, dach = "pagode", dachfarben = { ZIEGEL_S, c(64, 84, 92) }, dachmat = M.RoofShingles,
		rahmen = HOLZ_S, glas = { c(255, 240, 206), c(250, 246, 236) }, leucht = 0.35, fb = 2.5, fh = 2.3, tuer = { c(112, 72, 52), M.Wood } },
	cave = { farben = { c(128, 94, 68), c(112, 86, 70) }, mat = M.WoodPlanks, sockel = { c(96, 82, 112), M.Rock }, ecke = { c(94, 68, 52), M.Wood }, dach = "sattel", dachfarben = { c(98, 80, 118), c(86, 64, 54) }, dachmat = M.Rock,
		rahmen = c(94, 68, 52), glas = { WARM, c(60, 48, 80) }, leucht = 0.6, fb = 1.5, fh = 1.6, tuer = { c(90, 64, 48), M.Wood } },
	roof = { farben = { c(182, 104, 80), c(204, 176, 140), c(158, 92, 76) }, mat = M.Brick, sockel = { c(150, 152, 154), M.Concrete }, dach = "garten", dachfarben = { c(106, 160, 84) }, dachmat = M.Grass,
		rahmen = c(238, 234, 224), glas = { c(180, 218, 240), c(94, 134, 164) }, leucht = 0, fb = 1.6, fh = 1.9, tuer = { c(58, 112, 98), M.Metal } },
}
HAUS.zmb = HAUS.hall

-- raum (letzter Wert): nur bei Häusern mit eingerichteten Räumen (Raum.luau). Sie sind hohl – nichts darf durch das ganze Haus gehen –, und die
-- Frage sagt, ob an einer Stelle der Wand ein echtes Fenster sitzt.
type Raumfrage = (cf: CFrame, hb: number, hh: number) -> boolean
local ZUSATZ: { [string]: (b: CFrame, L: number, B: number, h: number, klein: boolean, z: Zufall, raum: Raumfrage?) -> () } = {
	hall = function(b, L, B, h, klein, z)
		-- Roboterarm auf dem Dach, Rohrbogen
		local x = if klein then 0 else L * 0.2
		walze(b, "Armfuss", 0.8, 1.8, x, h + 0.8, 0, c(70, 78, 94), M.Metal)
		kasten(b, "Roboterarm", 0.7, 3.6, 0.7, x - 0.7, h + 2.6, 0, c(240, 150, 44), M.Metal, nil, nil, 0.4)
		kasten(b, "Roboterarm", 3, 0.6, 0.6, x - 2.6, h + 3.8, 0, c(240, 150, 44), M.Metal, nil, nil, 0.35)
		kasten(b, "Greifer", 0.5, 0.9, 1.1, x - 3.9, h + 3, 0, c(70, 78, 94), M.Metal)
		if not klein then walze(b, "Abluftrohr", 2.4, 1.2, -L * 0.32, h + 1.4, z() * B * 0.2, c(150, 158, 172), M.Metal) end
	end,
	neon = function(b, L, B, h, klein, z, raum)
		-- hochkantes Ladenschild an der Vorderseite und Leuchtkanten
		local f = if z() < 0.5 then PINK else CYAN
		local g = if f == PINK then CYAN else PINK
		for _, s in { -1, 1 } do kasten(b, "Leuchtkante", 0.16, h, 0.16, s * L / 2, h / 2, B / 2, f, M.Neon) end
		kasten(b, "Dachtafel", L * 0.6, 2.2, 0.4, 0, h + 1.8, B * 0.3, c(40, 32, 66), M.Metal)
		kasten(b, "Dachbild", L * 0.54, 1.8, 0.5, 0, h + 1.8, B * 0.3, f:Lerp(TAFELGRUND, 0.66), M.SmoothPlastic)
		for _, s in { -1, 1 } do eck(b, "Dachschrift", 0.6, s * L * 0.23, h + 1.86, B * 0.3, if s > 0 then PI + 0.2 else -0.2, L * 0.19, -s * 0.56, g, M.Neon) end -- eine Fratze lauert über der Straße
		eck(b, "Dachschrift", 0.6, -L * 0.2, h + 1.26, B * 0.3, 0.03, L * 0.4, 0.26, WEISS, M.Neon)
		if raum then -- rundherum statt mitten durch das Haus, und über den Fenstern
			for s = -1, 1, 2 do
				kasten(b, "Leuchtkante", L + 0.1, 0.14, 0.2, 0, h - 1.2, s * (B / 2 - 0.05), g, M.Neon)
				kasten(b, "Leuchtkante", 0.2, 0.14, B - 0.3, s * (L / 2 - 0.05), h - 1.2, 0, g, M.Neon)
			end
		elseif not klein then
			kasten(b, "Leuchtkante", L + 0.1, 0.14, B + 0.1, 0, h * 0.5, 0, g, M.Neon)
		end
	end,
	moon = function(b, L, B, h, klein, _z)
		-- Schüssel und Solarflügel
		local y = h + B / 2
		walze(b, "Schuesselmast", 1.6, 0.4, L * 0.25, y + 0.6, 0, c(140, 150, 170), M.Metal)
		neu("Schuessel", Enum.PartType.Cylinder, Vector3.new(0.3, 3, 3), b * CFrame.new(L * 0.25, y + 1.8, 0) * CFrame.Angles(0, 0.5, 0.7), c(236, 240, 246), M.Metal)
		if not klein then
			for _, s in { -1, 1 } do
				local p = kasten(b, "Solarfluegel", L * 0.34, 0.14, 3, -L * 0.22, y + 0.2, s * 1.9, c(36, 62, 140), M.SmoothPlastic, s * 0.3)
				p.Reflectance = 0.25
			end
		end
	end,
	ice = function(b, L, B, h, _klein, z)
		for i = 1, 5 do
			local l = 0.3 + z() * 0.28 -- höchstens 0,6 lang: hängt sonst auf Kopfhöhe frei im Raum
			kasten(b, "Eiszapfen", 0.22, l, 0.22, (i - 3) * L * 0.2, h - 0.05 - l / 2, B / 2 + 0.7, c(214, 240, 252), M.Ice)
		end
		kasten(b, "Kamin", 1.2, 2.6, 1.2, L * 0.28, h + B * 0.3, -B * 0.2, c(130, 126, 128), M.Cobblestone)
		kasten(b, "Kaminschnee", 1.5, 0.35, 1.5, L * 0.28, h + B * 0.3 + 1.4, -B * 0.2, SCHNEE, M.Snow)
	end,
	desert = function(b, L, B, h, _klein, z)
		-- Markise über der Tür, Balkenköpfe, Krüge auf dem Dach
		local f = wahl({ c(204, 66, 48), c(38, 124, 138), c(222, 150, 44) }, z)
		kasten(b, "Markise", 4.5, 0.12, 2, 0, 4.3, B / 2 + 0.9, f, M.Leather, 0.3)
		for i = -1, 1, 2 do kasten(b, "Markisenstreifen", 0.9, 0.16, 2.02, i * 0.9, 4.3, B / 2 + 0.9, c(250, 238, 210), M.Leather, 0.3) end
		for i = -2, 2 do liegend(b, "Balkenkopf", B + 1.1, 0.42, i * L * 0.2, h - 0.9, 0, c(116, 78, 48), M.Wood, PI / 2) end
		walze(b, "Tonkrug", 1.5, 1.2, L * 0.3, h + 1.2, -B * 0.2, c(186, 98, 60), M.Slate)
	end,
	lava = function(b, L, B, h, klein, z, raum)
		walze(b, "Esse", 3.4, 1.8, L * 0.26, h + 2, -B * 0.15, c(84, 72, 74), M.Rock)
		walze(b, "Essenglut", 0.3, 1.3, L * 0.26, h + 3.8, -B * 0.15, c(255, 150, 50), M.Neon)
		for i = 1, if klein then 1 else 3 do
			local x, rz = (i - 2) * L * 0.3 + z(), (z() - 0.5) * 0.7
			if raum then
				for s = 0, 1 do
					local w = b * CFrame.Angles(0, s * PI, 0)
					if not raum(w * CFrame.new(x, h * 0.4, B / 2), 0.8, h * 0.275) then eck(w, "Glutriss", 0.2, x, h * 0.66, B / 2 - 0.06, -PI / 2 + rz, h * 0.55, 0.42, GLUT, M.Neon) end
				end
			else
				eck(b, "Glutriss", B + 0.08, x, h * 0.66, 0, -PI / 2 + rz, h * 0.55, 0.42, GLUT, M.Neon)
			end
		end
		liegend(b, "Dachkette", L * 0.7, 0.35, 0, h + 0.8, B * 0.3, c(130, 122, 124), M.Metal)
	end,
	port = function(b, L, B, h, _klein, z, raum)
		-- Rettungsring, Netz an der Wand, Möwe auf dem First
		neu("Rettungsring", Enum.PartType.Cylinder, Vector3.new(0.24, 1.6, 1.6), b * CFrame.new(-1.9, 2.6, B / 2 + 0.16) * CFrame.Angles(0, PI / 2, 0), c(236, 96, 48), M.SmoothPlastic)
		neu("Rettungsring", Enum.PartType.Cylinder, Vector3.new(0.28, 0.8, 0.8), b * CFrame.new(-1.9, 2.6, B / 2 + 0.17) * CFrame.Angles(0, PI / 2, 0), c(240, 240, 232), M.SmoothPlastic)
		local tief = if raum and raum(b * CFrame.new(L * 0.1, h * 0.62, -B / 2) * CFrame.Angles(0, PI, 0), L * 0.2, h * 0.225) then 6.5 else h * 0.395 -- über den Fenstern hängt es höher
		kasten(b, "Netz", L * 0.4, h * 0.845 - tief, 0.16, L * 0.1, (h * 0.845 + tief) / 2, -B / 2 - 0.2, c(62, 106, 92), M.Carpet)
		local x = (z() - 0.5) * L * 0.6
		kugel(b, "Moewe", 0.9, x, h + B * 0.32 + 0.4, 0, c(246, 246, 246), M.SmoothPlastic)
		kasten(b, "Moewenfluegel", 0.5, 0.14, 1.5, x - 0.1, h + B * 0.32 + 0.6, 0, c(150, 158, 170), M.SmoothPlastic)
	end,
	sakura = function(b, L, B, h, _klein, _z)
		-- rote Papierlaternen und Türvorhang
		for _, s in { -1, 1 } do
			walze(b, "Papierlaterne", 1, 0.9, s * L * 0.36, h - 1.3, B / 2 + 0.95, c(232, 66, 52), M.Neon)
			walze(b, "Laternenkappe", 0.16, 0.6, s * L * 0.36, h - 0.74, B / 2 + 0.95, c(50, 40, 40), M.Wood)
		end
		for i = -1, 1 do kasten(b, "Tuervorhang", 0.7, 1, 0.1, i * 0.74, 3.3, B / 2 + 0.5, c(58, 74, 128), M.Leather) end
	end,
	cave = function(b, L, B, h, _klein, z)
		kasten(b, "Dachbrocken", 2.2, 1.4, 1.8, -L * 0.2, h + B * 0.22, B * 0.12, c(98, 82, 116), M.Rock, 0.3, 0.6, 0.2)
		local f = wahl(KRISTALL, z)
		for i = 0, 1 do kasten(b, "Kristall", 0.7, 2.6 - i * 0.8, 0.7, L * 0.25 + i * 0.7, h + B * 0.3, -B * 0.08, f, M.Neon, nil, 0.6, 0.25 - i * 0.7) end
		for _, s in { -1, 1 } do kasten(b, "Stuetzbalken", 0.5, 5, 0.5, s * 1.7, 2.5, B / 2 + 0.25, c(94, 68, 52), M.Wood) end
	end,
	roof = function(b, L, B, h, klein, z)
		-- Dachgarten: Büsche, Antenne; große Häuser mit Wäscheleine
		for i = 1, 3 do
			local d = 1.5 + z()
			N.form("Dachbusch", "wolke", Vector3.new(d * 1.2, d * 0.74, d), b * CFrame.new((i - 2) * L * 0.3, h + 0.62, -B * 0.25) * CFrame.Angles(0, d * 7, 0), if i == 2 then c(126, 176, 80) else c(78, 142, 70))
		end
		walze(b, "Antenne", 4, 0.16, L * 0.4, h + 2.4, B * 0.3, c(170, 176, 186), M.Metal)
		kasten(b, "Antenne", 1.8, 0.12, 0.12, L * 0.4, h + 3.9, B * 0.3, c(170, 176, 186), M.Metal)
		if not klein then
			for _, s in { -1, 1 } do kasten(b, "Leinenpfahl", 0.2, 3, 0.2, s * L * 0.3, h + 1.8, B * 0.12, c(130, 96, 68), M.Wood) end
			kasten(b, "Waescheleine", L * 0.6, 0.06, 0.06, 0, h + 3.1, B * 0.12, c(230, 230, 224), M.SmoothPlastic)
			for i = 1, 4 do kasten(b, "Waesche", 1.1, 1.4, 0.08, (i - 2.5) * L * 0.14, h + 2.4, B * 0.12, BUNT[(i - 1) % 5 + 1]:Lerp(WEISS, 0.3), M.Leather) end
		end
	end,
}

-- Dach: gibt es in acht Formen
local function dach(art: string, b: CFrame, L: number, B: number, h: number, f: Color3, m: Enum.Material, klein: boolean, hohl: boolean?)
	local d = dunkler(f, 0.25)
	if art == "sattel" then
		sattel(b, "Dach", L + 1.4, B * 0.34, B + 1.6, h - 0.1, f, m)
		kasten(b, "First", L + 1.6, 0.4, 0.7, 0, h + B * 0.34 - 0.1, 0, d, m)
	elseif art == "schnee" then
		kasten(b, "Dachkante", L + 1.5, 0.35, B + 1.7, 0, h + 0.05, 0, c(104, 76, 56), M.Wood)
		sattel(b, "Dach", L + 1.5, B * 0.42, B + 1.7, h + 0.2, f, m)
		liegend(b, "First", L + 1.6, 1, 0, h + B * 0.42, 0, f, m)
	elseif art == "pagode" then
		kasten(b, "Dachkante", L + 2.2, 0.35, B + 2.2, 0, h + 0.1, 0, d, m)
		sattel(b, "Dach", L + 1.2, B * 0.34, B + 1.6, h + 0.25, f, m)
		kasten(b, "First", L + 1.6, 0.5, 0.6, 0, h + B * 0.34 + 0.3, 0, c(214, 168, 70), M.Metal)
		for _, s in { -1, 1 } do
			for _, t in { -1, 1 } do keil(b, "Dachspitze", 0.8, 0.7, 1.4, s * (L / 2 + 0.7), h + 0.6, t * (B / 2 + 0.7), d, m, if t == 1 then 0 else PI) end
		end
	elseif art == "tempel" then
		kasten(b, "Gebaelk", L + 1.4, 0.8, B + 1.4, 0, h + 0.3, 0, c(214, 200, 164), M.Limestone)
		sattel(b, "Dach", L + 1.2, B * 0.28, B + 1.2, h + 0.7, f, m)
		-- Säulen vor der Vorderseite (Halbsäulen: ragen 0,35 aus der Wand)
		local n = if klein then 2 else 4
		for i = 1, n do
			local x = (i - (n + 1) / 2) * (L - 0.8) / math.max(1, n - 1)
			if hohl then -- flache Pfeiler: Runde Säulen stünden halb im Raum
				for _, s in { -1, 1 } do kasten(b, "Halbsaeule", 0.7, h, 0.46, x, h / 2, s * (B / 2 + 0.1), c(226, 214, 182), M.Limestone) end
				continue
			end
			walze(b, "Halbsaeule", h, 1.1, x, h / 2, B / 2 - 0.2, c(226, 214, 182), M.Limestone)
			walze(b, "Halbsaeule", h, 1.1, x, h / 2, -B / 2 + 0.2, c(226, 214, 182), M.Limestone)
		end
	elseif art == "tonne" and hohl then
		-- dieselbe Tonne aus drei Quadern und sechs Keilen, die auf dem Haus liegen: Die runde Walze hinge in den Raum
		local r = B / 2 + 0.15
		local rand, hoehe = { 1, 0.901, 0.623, 0.2225 }, { 0, 0.434, 0.782, 0.975 }
		for i = 1, 3 do
			local y, hh = h + hoehe[i] * r, (hoehe[i + 1] - hoehe[i]) * r
			kasten(b, "Tonnendach", L + 0.3, hh, rand[i + 1] * r * 2, 0, y + hh / 2, 0, f, m)
			local breit = (rand[i] - rand[i + 1]) * r
			for s = 0, 1 do keil(b, "Tonnendach", L + 0.3, hh, breit, 0, y + hh / 2, (s * 2 - 1) * (rand[i + 1] * r + breit / 2), f, m, s * PI) end
		end
	elseif art == "tonne" then
		liegend(b, "Tonnendach", L + 0.3, B + 0.3, 0, h, 0, f, m)
		for _, s in { -1, 1 } do liegend(b, "Dachring", 0.5, B + 0.8, s * L * 0.36, h, 0, d, m) end
	elseif art == "lehm" then
		kasten(b, "Flachdach", L + 0.3, 0.4, B + 0.3, 0, h + 0.1, 0, f, m)
		for _, s in { -1, 1 } do
			kasten(b, "Bruestung", L + 0.4, 0.9, 0.5, 0, h + 0.6, s * (B / 2 - 0.05), f, m)
			kasten(b, "Bruestung", 0.5, 0.9, B + 0.4, s * (L / 2 - 0.05), h + 0.6, 0, f, m)
			for _, t in { -1, 1 } do kasten(b, "Zinne", 0.9, 1.6, 0.9, s * (L / 2 - 0.1), h + 0.9, t * (B / 2 - 0.1), heller(f, 0.12), m) end
		end
	elseif art == "garten" then
		kasten(b, "Dachkante", L + 0.8, 0.8, B + 0.8, 0, h + 0.1, 0, c(226, 220, 206), M.Concrete)
		kasten(b, "Dachrasen", L - 0.4, 0.2, B - 0.4, 0, h + 0.5, 0, f, m)
	else -- flach
		kasten(b, "Flachdach", L + 0.8, 0.5, B + 0.8, 0, h + 0.25, 0, f, m)
		kasten(b, "Dachlicht", L + 0.9, 0.14, B + 0.9, 0, h + 0.05, 0, akzent, M.Neon)
	end
end

-- Haus einkleiden. b: Mitte am Boden, X = lange Seite, Vorderseite = +Z
function WD.haus(b: CFrame, L: number, B: number, h: number, klein: boolean, k: Part, z: Zufall, raum: Raumfrage?)
	local s = HAUS[welt] or HAUS.hall
	N.toenen(b.Position.X, b.Position.Z)
	anstrich(k, wahl(s.farben, z), s.mat)
	kasten(b, "Haussockel", L + 0.5, 1, B + 0.5, 0, 0.5, 0, s.sockel[1], s.sockel[2])
	local e = s.ecke
	if e then
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do kasten(b, "Eckleiste", 0.5, h + 0.04, 0.5, sx * (L / 2 + 0.04), h / 2 + 0.02, sz * (B / 2 + 0.04), e[1], e[2]) end
		end
	end
	dach(s.dach, b, L, B, h, wahl(s.dachfarben, z), s.dachmat, klein, raum ~= nil)
	-- Fenster: Rahmen und Scheibe, an großen Häusern zwei Reihen
	local reihen = if h > 8 then 2 else 1
	local function fenster(x: number, zz: number, nach: number)
		for r = 1, reihen do
			local w = b * CFrame.new(x, if reihen == 2 then h * (0.3 + (r - 1) * 0.36) else h * 0.55, zz) * CFrame.Angles(0, nach, 0)
			local an = z() < s.leucht
			local echt = raum
			if echt then
				-- Wand mit echten Fenstern: Die obere Reihe rückt darüber; wo ein echtes sitzt, fällt das gemalte weg
				if r == 2 and echt(w, L, 1) then w = w * CFrame.new(0, math.max(0, math.min(6.8 + s.fh / 2, h - 0.7 - s.fh / 2) - h * 0.66), 0) end
				if echt(w, s.fb / 2 + 0.2, s.fh / 2 + 0.2) then continue end
			end
			local f = if an then s.glas[1] else s.glas[2]
			local mat = if an then M.Neon else M.SmoothPlastic
			local g: Part
			-- (Sprossen, Vorhänge und Fensterbank baut jeder Rechner selbst dazu: client/Zierwerk.luau)
			if s.rund then
				neu("Fensterrahmen", Enum.PartType.Cylinder, Vector3.new(0.24, s.fb + 0.5, s.fb + 0.5), w * CFrame.new(0, 0, 0.06) * CFrame.Angles(0, PI / 2, 0), s.rahmen, M.Metal)
				g = neu("Fenster", Enum.PartType.Cylinder, Vector3.new(0.2, s.fb, s.fb), w * CFrame.new(0, 0, 0.14) * CFrame.Angles(0, PI / 2, 0), f, mat)
			else
				kasten(w, "Fensterrahmen", s.fb + 0.4, s.fh + 0.4, 0.2, 0, 0, 0.06, s.rahmen, s.mat)
				g = kasten(w, "Fenster", s.fb, s.fh, 0.16, 0, 0, 0.12, f, mat)
			end
			if not an then g.Reflectance = if nacht then GLASGLANZ else GLASGLANZ * 0.65 end
		end
	end
	local nL = math.max(1, math.floor(L / 4.6))
	for i = 1, nL do
		local x = -L / 2 + (i - 0.5) * L / nL
		if math.abs(x) > 1.6 + s.fb / 2 then fenster(x, B / 2, 0) end -- Mitte der Vorderseite gehört der Tür
		fenster(-x, -B / 2, PI)
	end
	for i = 1, math.floor(B / 5) do
		local n = math.floor(B / 5)
		local zz = -B / 2 + (i - 0.5) * B / n
		fenster(L / 2, zz, PI / 2)
		fenster(-L / 2, -zz, -PI / 2)
	end
	-- Tür mit Rahmen, Schwelle und Lampe
	kasten(b, "Tuerrahmen", 2.5, 3.8, 0.44, 0, 1.9, B / 2 + 0.1, s.rahmen, s.mat)
	kasten(b, "Tuer", 2, 3.4, 0.2, 0, 1.7, B / 2 + 0.26, s.tuer[1], s.tuer[2])
	kasten(b, "Schwelle", 3, 0.24, 1, 0, 0.12, B / 2 + 0.6, s.sockel[1], s.sockel[2])
	local l = kasten(b, "Tuerlampe", 0.4, 0.5, 0.3, 1.7, 3.3, B / 2 + 0.25, if welt == "neon" or welt == "moon" then akzent elseif welt == "lava" then GLUT else WARM, M.Neon)
	lampe(l, l.Color)
	local zu = ZUSATZ[welt]
	if zu then zu(b, L, B, h, klein, z, raum) end
	N.toenen()
end

-- Teehalle (begehbar, nur Kirschgarten): Wandstück aus Papierfeldern zwischen Holzpfosten …
function WD.teewand(b: CFrame, L: number, B: number, h: number, k: Part)
	anstrich(k, PUTZ_S, M.Plaster)
	kasten(b, "Mauersockel", L + 0.1, 0.8, B + 0.2, 0, 0.4, 0, c(140, 138, 134), M.Cobblestone)
	kasten(b, "Holzbalken", L + 0.1, 0.4, B + 0.24, 0, h - 1.2, 0, HOLZ_S, M.Wood)
	for _, s in { -1, 1 } do kasten(b, "Holzpfosten", 0.5, h, B + 0.24, s * (L / 2 - 0.175), h / 2, 0, HOLZ_S, M.Wood) end -- 0,175: steht ein kleines Stück vor, sonst flackert er mit der Stirnseite der Wand
	kasten(b, "Papierwand", L * 0.66, h * 0.44, B + 0.14, 0, h * 0.46, 0, c(255, 244, 214), M.SmoothPlastic)
	kasten(b, "Papiergitter", L * 0.66, 0.12, B + 0.2, 0, h * 0.46, 0, HOLZ_S, M.Wood)
end

-- … und Dach mit Laternen, Türvorhang und Matten auf dem Boden (Türen in der Mitte der beiden langen Seiten)
function WD.teedach(b: CFrame, L: number, B: number, h0: number, h1: number, k: Part)
	anstrich(k, HOLZ_S, M.Wood)
	dach("pagode", b, L, B, h1, c(64, 84, 92), M.RoofShingles, false)
	-- (über Weg und Wegrand hinweg)
	local w = math.atan2(-b.RightVector.Z, b.RightVector.X)
	lege("Matte", false, L - 2.4, B - 2.4, b.Position.X, b.Position.Z, w, c(206, 196, 134), M.Carpet, 0.17)
	for i = -1, 1 do
		local o = b * Vector3.new(i * L * 0.28, 0, 0)
		lege("Mattensaum", false, 0.3, B - 2.4, o.X, o.Z, w, c(72, 104, 74), M.Carpet, 0.2)
	end
	for _, s in { -1, 1 } do
		walze(b, "Papierlaterne", 1, 0.9, s * L * 0.26, h0 - 0.7, 0, WARM, M.Neon)
		kasten(b, "Tuervorhang", 5.8, 1, 0.12, 0, h0 - 0.5, s * (B / 2 - 0.5), c(176, 48, 52), M.Leather)
		for _, t in { -1, 1 } do walze(b, "Papierlaterne", 1, 0.9, t * 3.6, h0 - 0.9, s * (B / 2 + 0.9), c(232, 66, 52), M.Neon) end
	end
end

-- Begehbare Halle (alle anderen Welten): Aussehen wie die Häuser der Welt, aber offen.
-- Ein Wandstück: "arm" neben der Tür, "unten" und "oben" am Schießfenster der kurzen Seite, "sturz" über der Tür. fu: Unterkante des Fensters
function WD.hallenwand(b: CFrame, L: number, B: number, h0: number, h1: number, k: Part, was: string, paar: number, fu: number)
	local s = HAUS[welt] or HAUS.hall
	anstrich(k, s.farben[1 + (paar - 1) % #s.farben], s.mat)
	local e = s.ecke or { s.rahmen, s.mat }
	local h = h1 - h0
	if was == "arm" or was == "unten" then kasten(b, "Haussockel", L + 0.1, 0.9, B + 0.36, 0, 0.45, 0, s.sockel[1], s.sockel[2]) end
	if was == "arm" then
		for _, t in { -1, 1 } do kasten(b, "Eckleiste", 0.5, h, B + 0.26, t * (L / 2 - 0.175), h / 2, 0, e[1], e[2]) end -- 0,175: wie bei der Teehalle, sonst flackert die Stirnseite
		if L >= 4 then
			local w = b * CFrame.new(0, 4.5, 0)
			local an = s.leucht > 0.3
			local f, mat = if an then s.glas[1] else s.glas[2], if an then M.Neon else M.SmoothPlastic
			local g: Part
			if s.rund then
				neu("Fensterrahmen", Enum.PartType.Cylinder, Vector3.new(B + 0.2, s.fb + 0.5, s.fb + 0.5), w * CFrame.Angles(0, PI / 2, 0), s.rahmen, M.Metal)
				g = neu("Fenster", Enum.PartType.Cylinder, Vector3.new(B + 0.32, s.fb, s.fb), w * CFrame.Angles(0, PI / 2, 0), f, mat)
			else
				kasten(w, "Fensterrahmen", s.fb + 0.4, s.fh + 0.4, B + 0.2, 0, 0, 0, s.rahmen, s.mat)
				g = kasten(w, "Fenster", s.fb, s.fh, B + 0.32, 0, 0, 0, f, mat)
			end
			if not an then g.Reflectance = if nacht then GLASGLANZ else GLASGLANZ * 0.65 end
		end
	elseif was == "unten" then
		kasten(b, "Fensterbank", L - 0.06, 0.3, B + 0.7, 0, h1 - 0.09, 0, s.rahmen, s.mat)
	elseif was == "oben" then
		kasten(b, "Fenstersturz", L - 0.06, 0.32, B + 0.44, 0, h0 + 0.1, 0, s.rahmen, s.mat)
		-- Pfosten nur an den Rändern: Stäbe mitten im Schießfenster hielten Kugeln auf (alles Sichtbare hat eine Hülle, siehe Huelle.luau)
		for _, t in { -1, 1 } do kasten(b, "Fensterpfosten", 0.3, h0 - fu + 0.1, B + 0.3, t * (L / 2 - 0.12), (h0 + fu) / 2, 0, s.rahmen, s.mat) end
	else
		kasten(b, "Tuerrahmen", L + 0.3, 0.4, B + 0.44, 0, h0 + 0.1, 0, s.rahmen, s.mat)
		kasten(b, "Tuerlampe", 1.6, 0.3, B + 0.5, 0, h0 + 0.75, 0, if welt == "neon" or welt == "moon" then akzent elseif welt == "lava" then GLUT else WARM, M.Neon)
	end
end

local HALLENBODEN: { [string]: { any } } = {
	hall = { c(92, 98, 112), M.DiamondPlate }, neon = { c(48, 40, 84), M.SmoothPlastic }, temple = { c(196, 184, 150), M.Limestone }, moon = { c(150, 158, 174), M.DiamondPlate },
	ice = { c(142, 104, 74), M.WoodPlanks }, desert = { c(214, 176, 124), M.Limestone }, lava = { c(84, 76, 82), M.DiamondPlate }, port = { c(150, 120, 88), M.WoodPlanks },
	cave = { c(120, 90, 66), M.WoodPlanks }, roof = { c(170, 124, 84), M.WoodPlanks },
}
-- … und das Dach mit Balken, Deckenlampe, Boden und Läufer von Tür zu Tür
function WD.hallendach(b: CFrame, L: number, B: number, h0: number, h1: number, k: Part, paar: number)
	local s = HAUS[welt] or HAUS.hall
	anstrich(k, s.sockel[1], s.sockel[2])
	dach(if s.dach == "tonne" then "flach" else s.dach, b, L, B, h1, s.dachfarben[1 + (paar - 1) % #s.dachfarben], s.dachmat, true) -- die Tonne hinge in den Raum
	local e = s.ecke or { s.rahmen, s.mat }
	for i = -1, 1, 2 do kasten(b, "Deckenbalken", 0.5, 0.5, B - 2.02, i * L * 0.3, h0 - 0.2, 0, e[1], e[2]) end
	local licht = if welt == "neon" or welt == "moon" then akzent elseif welt == "lava" then GLUT else WARM
	lampe(kasten(b, "Hallenlampe", L * 0.36, 0.2, 0.5, 0, h0 - 0.08, 0, licht, M.Neon), licht, nil, true)
	local w = math.atan2(-b.RightVector.Z, b.RightVector.X)
	local bo = HALLENBODEN[welt] or HALLENBODEN.hall
	lege("Hallenboden", false, L - 2.2, B - 2.2, b.Position.X, b.Position.Z, w, bo[1], bo[2], 0.17)
	lege("Laeufer", false, 3.6, B - 2.4, b.Position.X, b.Position.Z, w, s.tuer[1], if welt == "hall" or welt == "moon" or welt == "lava" or welt == "zmb" then M.SmoothPlastic else M.Carpet, 0.2)
end

-- ---------------------------------------------------------------------------------------------------------
-- 4. Hohe Wände der Karte: eine Seite schmücken
-- ---------------------------------------------------------------------------------------------------------
-- b: Mitte der Seite am Boden, +Z zeigt aus der Wand; L: Länge; ragt höchstens 0,4 Studs heraus. Gibt die Zahl der Teile zurück.

-- Bodenfarbe: im Garten und am Tempel wächst Gras, am Eis liegt Schnee
function WD.bodenfarbe(w: string, roh: Color3): Color3
	if w == "sakura" then return c(138, 166, 100) end
	if w == "temple" then return c(134, 142, 92) end
	if w == "ice" then return c(206, 222, 236) end
	if w == "neon" then return c(66, 58, 116) end -- nasser Asphalt; dunkler nicht: Sonst verschwinden dunkle Roboter in der Mitte der Karte
	return roh
end
WD.NASS = 0.12 -- Neonstadt: So stark spiegelt der Boden (wie nach dem Regen)

function WD.wandfarbe(roh: Color3): Color3
	-- manche Wandfarben des Browser-Spiels wirken in Roblox fremd: Kirschgarten = heller Putz, Lava und Höhle = wärmerer Fels
	if welt == "sakura" then return PUTZ_S:Lerp(roh, 0.2) end
	if welt == "neon" then return c(78, 64, 132):Lerp(roh, 0.35) end
	if welt == "lava" then return c(92, 76, 74):Lerp(roh, 0.2) end
	if welt == "cave" then return c(112, 90, 140):Lerp(roh, 0.12) end
	if welt == "roof" then return c(178, 104, 82):Lerp(roh, 0.05) end
	return roh
end

function WD.wandbeginn(x: number, z: number, sx: number, sz: number)
	ring.nr = (ring.nr + 1) % 5
	ring.x, ring.z, ring.sx, ring.sz, ring.offen = x, z, sx, sz, true
end

function WD.wandseite(b: CFrame, L: number, h0: number, h1: number, farbe: Color3, mat: Enum.Material, z: Zufall): number
	local zahl = 0
	N.toenen(ring.x, ring.z) -- alle vier Seiten einer Wand im selben Ton
	local function q(n: string, sx: number, sy: number, tiefe: number, x: number, y: number, f: Color3, m: Enum.Material, rz: number?)
		if sx == L then
			if not ring.offen then return end
			zahl += 1
			if sy > 0.3 then
				local mehr = 0.03 + ring.nr * 0.025
				sy += mehr
				y += mehr / 2
				if tiefe >= 0.3 then tiefe += 0.012 + ring.nr * 0.008 end
			end
			kasten(NULL, n, ring.sx + tiefe * 2, sy, ring.sz + tiefe * 2, ring.x, y, ring.z, f, m)
			return
		end
		zahl += 1
		kasten(b, n, sx, sy, tiefe, x, y, tiefe / 2, f, m, nil, nil, rz)
	end
	-- spitz zulaufende Fläche auf der Wand (Hieb, Scherbe, Auge): Winkel bei (x, y), l lang in Richtung w, q breit (siehe eck)
	local function hieb(n: string, tiefe: number, x: number, y: number, w: number, l: number, q2: number, f: Color3, m: Enum.Material)
		zahl += 1
		eck(b, n, tiefe, x, y, tiefe / 2, w, l, q2, f, m)
	end
	-- dasselbe von oben nach unten, um w gekippt, mit der MITTE bei (x, y): so groß wie früher ein Balken an dieser Stelle
	local function spalt(n: string, tiefe: number, x: number, y: number, w: number, l: number, breit: number, f: Color3, m: Enum.Material)
		local s, k = math.sin(w), math.cos(w)
		hieb(n, tiefe, x - s * l / 2 - k * breit / 2, y + k * l / 2 - s * breit / 2, w - PI / 2, l, breit, f, m)
	end
	local hoch = h1 - h0
	local d, hl = dunkler(farbe, 0.4), heller(farbe, 0.25)
	-- niedrige Winkelmauern bekommen größere Felder – so reicht der Vorrat an Teilen auch auf großen Karten für jede Wand
	local n = if hoch < 6 then math.clamp(math.floor(L / 12), 1, 3) else math.clamp(math.floor(L / 8), 1, 5)
	local mb = L / n
	local ym = h0 + hoch / 2
	local function feld(i: number): number
		return -L / 2 + (i - 0.5) * mb
	end
	local function pfosten(name: string, breit: number, tiefe: number, hh: number, f: Color3, m: Enum.Material)
		for i = 0, n do q(name, breit, hh, tiefe, math.clamp(-L / 2 + i * mb, -L / 2 + breit / 2, L / 2 - breit / 2), h0 + hh / 2, f, m) end
	end
	if welt == "neon" then
		q("Sockel", L, 0.8, 0.3, 0, h0 + 0.4, d, mat)
		q("Leuchtlinie", L, 0.14, 0.14, 0, h1 - 0.7, PINK, M.Neon)
		q("Leuchtlinie", L, 0.14, 0.4, 0, h0 + 0.9, CYAN, M.Neon)
		for i = 1, n do
			local f = wahl({ c(255, 92, 210), c(70, 196, 255), c(255, 48, 58), c(130, 96, 255) }, z)
			local bb, bh = mb * (0.4 + z() * 0.3), math.max(1.4, hoch * (0.3 + z() * 0.2))
			q("Tafelrahmen", bb + 0.4, bh + 0.4, 0.16, feld(i), ym + 0.2, c(34, 28, 58), M.Metal)
			q("Werbetafel", bb, bh, 0.24, feld(i), ym + 0.2, f:Lerp(TAFELGRUND, 0.6), M.SmoothPlastic)
			hieb("Tafelschrift", 0.3, feld(i) + math.min(bb, bh) * 0.32, ym + 0.2 + bh * 0.42, -PI / 2 - 0.62, bh * 0.98, math.min(bb, bh) * 0.17, f:Lerp(WEISS, 0.35), M.Neon) -- ein Krallenhieb quer durchs Bild
		end
	elseif welt == "temple" then
		q("Sockel", L, 1.1, 0.4, 0, h0 + 0.55, d, mat)
		q("Gesims", L, 0.7, 0.4, 0, h1 - 0.35, hl, M.Limestone)
		q("Fries", L, 0.5, 0.2, 0, h1 - 1.3, c(170, 92, 60), M.Slate)
		if hoch > 6 then pfosten("Halbpfeiler", 1, 0.26, hoch - 0.4, hl, M.Limestone) end -- niedrige Mauern überlässt der Tempel dem Efeu
		for i = 1, n do
			if z() < (if hoch > 6 then 0.14 else 0.24) then
				zahl += N.efeu(b * CFrame.new(0, h1 - 0.1, 0), L, feld(i) + (z() - 0.5) * mb * 0.5, 3 + z() * 1.4, hoch * (0.5 + z() * 0.35), 1.4, EFEU.temple, 4, 1, z)
			end
		end
	elseif welt == "moon" then
		q("Sockel", L, 0.9, 0.3, 0, h0 + 0.45, c(92, 102, 122), mat)
		q("Kopfleiste", L, 0.5, 0.36, 0, h1 - 0.25, c(92, 102, 122), mat)
		q("Leuchtlinie", L, 0.12, 0.12, 0, h1 - 0.8, akzent, M.Neon)
		for i = 1, n do
			q("Platte", mb - 0.6, math.max(1.2, hoch - 2.8), 0.16, feld(i), ym - 0.1, heller(farbe, 0.35), mat)
			if i % 2 == 1 then hieb("Farbfeld", 0.24, feld(i) - mb * 0.2 + 0.6, ym + 1.3, -PI / 2 - 0.36, 3, 0.72, c(206, 44, 40), M.SmoothPlastic) end
		end
	elseif welt == "ice" then
		q("Schneekante", L, 0.8, 0.4, 0, h1 - 0.35, SCHNEE, M.Snow)
		q("Schneewehe", L, 0.7, 0.4, 0, h0 + 0.35, SCHNEE, M.Snow)
		for i = 1, n do
			-- zwei lange Scherben im Eis, wie von einer Pranke gerissen
			local wo, lang = feld(i) + (z() - 0.5) * 2, math.min(hoch * 0.62, mb * 1.1)
			local eis = farbe:Lerp(c(214, 240, 252), 0.55)
			spalt("Eisplatte", 0.12, wo - mb * 0.07, ym, -0.5 - z() * 0.1, lang, mb * 0.16, eis, M.Ice)
			spalt("Eisplatte", 0.12, wo + mb * 0.12, ym - hoch * 0.03, -0.55, lang * 0.8, mb * 0.08, eis, M.Ice)
			for j = 1, 2 do
				local l = 0.8 + z() * 1.4
				q("Eiszapfen", 0.26, l, 0.26, feld(i) + (j - 1.5) * mb * 0.4 + z(), h1 - 0.7 - l / 2, c(214, 240, 252), M.Ice)
			end
		end
	elseif welt == "desert" then
		q("Sockel", L, 0.9, 0.35, 0, h0 + 0.45, d, mat)
		q("Kopfleiste", L, 0.5, 0.3, 0, h1 - 0.25, hl, mat)
		q("Musterband", L, 0.5, 0.12, 0, h1 - 1.7, c(44, 128, 138), M.Slate)
		for i = 1, n do
			q("Balkenkopf", 0.5, 0.5, 0.4, feld(i) - mb * 0.3, h1 - 0.95, c(112, 74, 46), M.Wood)
			if z() < (if knapp then 0.15 else 0.4) then hieb("Wandteppich", 0.14, feld(i) - 0.9, ym - 0.2 + math.min(3, hoch * 0.45) / 2, -PI / 2, math.min(4, hoch * 0.55), 1.8, wahl({ c(196, 64, 48), c(214, 146, 44), c(120, 58, 110) }, z), M.Carpet) end
		end
	elseif welt == "lava" then
		q("Sockel", L, 1, 0.4, 0, h0 + 0.5, d, M.Rock)
		q("Kopfleiste", L, 0.6, 0.4, 0, h1 - 0.3, c(112, 96, 94), M.Rock)
		q("Glutfuge", L, 0.12, 0.14, 0, h0 + 1.1, GLUT, M.Neon)
		pfosten("Basaltpfeiler", 0.9, 0.3, hoch - 0.6, c(76, 64, 64), M.Basalt)
		for i = 1, n do
			local l, x, w = hoch * (0.3 + z() * 0.25), feld(i) + (z() - 0.5) * mb * 0.4, (z() - 0.5) * 1.2
			spalt("Glutriss", 0.1, x, ym, w, l, 0.44, GLUT, M.Neon)
		end
	elseif welt == "sakura" then
		q("Mauersockel", L, 0.9, 0.35, 0, h0 + 0.45, c(140, 138, 134), M.Cobblestone)
		q("Ziegelkante", L, 0.5, 0.4, 0, h1 - 0.25, ZIEGEL_S, M.Slate)
		q("Holzbalken", L, 0.35, 0.24, 0, h1 - 1.3, HOLZ_S, M.Wood)
		pfosten("Holzpfosten", 0.5, 0.26, hoch - 0.4, HOLZ_S, M.Wood)
		for i = 1, n do
			q("Papierwand", mb * 0.62, math.max(1.2, hoch * 0.42), 0.14, feld(i), ym, c(252, 246, 230), M.SmoothPlastic)
			if n < 4 then q("Papiergitter", mb * 0.62, 0.12, 0.2, feld(i), ym, HOLZ_S, M.Wood) end
		end
	elseif welt == "cave" then
		q("Felsfuss", L, 1.2, 0.4, 0, h0 + 0.6, dunkler(farbe, 0.25), M.Rock)
		q("Querbalken", L, 0.6, 0.36, 0, h1 - 0.5, c(112, 82, 60), M.Wood)
		pfosten("Stuetzbalken", 0.7, 0.36, hoch - 0.3, c(104, 76, 56), M.Wood)
		for i = 1, n do
			local f = wahl(KRISTALL, z)
			q("Wandkristall", 0.5, 1.2 + z() * 1.2, 0.36, feld(i) + (z() - 0.5) * mb * 0.4, h0 + 1.6 + z() * hoch * 0.4, f, M.Neon, (z() - 0.5) * 1.2)
		end
	elseif welt == "roof" then
		q("Sockel", L, 0.8, 0.35, 0, h0 + 0.4, c(160, 162, 164), M.Concrete)
		q("Kopfleiste", L, 0.5, 0.4, 0, h1 - 0.25, c(226, 220, 206), M.Concrete)
		for i = 1, n do
			if z() < 0.3 then
				zahl += N.efeu(b * CFrame.new(0, h1 - 0.3, 0), L, feld(i) - mb * 0.16 + (z() - 0.5) * 1.4, 3.2 + z() * 1.6, hoch * (0.5 + z() * 0.4), 1.4, EFEU.roof, 4, 1, z)
			end
			if i % 2 == 1 then
				q("Fensterrahmen", 2.2, 2.2, 0.14, feld(i) + mb * 0.28, ym + 0.4, c(238, 234, 224), M.Concrete)
				q("Fenster", 1.8, 1.8, 0.2, feld(i) + mb * 0.28, ym + 0.4, c(150, 200, 228), M.SmoothPlastic)
			end
		end
	elseif welt == "port" then
		q("Sockel", L, 0.7, 0.3, 0, h0 + 0.35, d, mat)
		q("Kopfleiste", L, 0.4, 0.36, 0, h1 - 0.2, d, mat)
		q("Farbstreifen", L, 0.8, 0.1, 0, h1 - 1.4, c(240, 236, 224), M.SmoothPlastic)
		for i = 1, n do
			for j = -1, 1 do q("Rippe", 0.4, hoch - 1.2, 0.22, feld(i) + j * mb / 3, ym, d, mat) end
			if i % 2 == 0 then -- ein alter Reifen als Fender
				zahl += 1
				liegend(b, "Fender", 0.4, 1.7, feld(i) + mb / 6, h0 + 1.5, 0.2, c(44, 46, 54), M.SmoothPlastic, PI / 2)
			end
		end
	else -- hall, zmb: Werkhallen-Blech mit Warnstreifen, Lüftern und Kabelkanal
		q("Sockel", L, 1, 0.3, 0, h0 + 0.5, d, mat)
		q("Kopfleiste", L, 0.5, 0.4, 0, h1 - 0.25, d, mat)
		q("Leuchtlinie", L, 0.12, 0.1, 0, h1 - 0.7, akzent, M.Neon)
		local ph = math.max(1.4, hoch - 3)
		for i = 1, n do
			q("Platte", mb - 0.7, ph, 0.14, feld(i), h0 + 1.2 + ph / 2, hl, mat)
			hieb("Warnstreifen", 0.36, feld(i) - mb * 0.22, h0 + 0.2, 0.02, mb * 0.44, 0.62, c(176, 38, 34), M.SmoothPlastic)
			if i % 2 == 0 then
				q("Lueftung", mb * 0.4, math.min(1.6, ph * 0.5), 0.2, feld(i), h0 + 1.2 + ph * 0.55, c(34, 38, 46), M.SmoothPlastic)
				q("Lamelle", mb * 0.4, 0.14, 0.28, feld(i), h0 + 1.2 + ph * 0.55, c(120, 128, 142), M.Metal)
			else
				q("Kabelkanal", 0.4, ph + 0.6, 0.26, feld(i) + mb * 0.26, h0 + 1.2 + ph / 2, c(206, 118, 52), M.Metal)
			end
		end
	end
	N.toenen()
	ring.offen = false -- die Leisten sind jetzt da, die übrigen Seiten bekommen nur noch ihre Felder
	return zahl
end

-- ---------------------------------------------------------------------------------------------------------
-- 5. Boden: Wege, Mittelzeichen, Flecken (alles flach, siehe lege) und Bodenleben an Mauern und Ecken
-- ---------------------------------------------------------------------------------------------------------

type Weg = { any } -- Farbe, Baustoff, Randfarbe, Randstoff, Breite
local WEG: { [string]: Weg } = {
	hall = { c(108, 116, 134), M.Concrete, c(232, 184, 44), M.SmoothPlastic, 8 },
	neon = { c(60, 54, 94), M.SmoothPlastic, CYAN, M.Neon, 7 },
	temple = { c(178, 164, 126), M.Cobblestone, c(132, 120, 88), M.Sandstone, 8 },
	moon = { c(126, 130, 144), M.Slate, c(226, 230, 238), M.SmoothPlastic, 7 },
	ice = { c(150, 206, 238), M.Ice, SCHNEE, M.Snow, 8 },
	desert = { c(196, 146, 92), M.Sandstone, c(236, 196, 140), M.Sand, 8 },
	lava = { c(134, 116, 110), M.Basalt, GLUT, M.Neon, 7 },
	port = { c(76, 82, 92), M.Asphalt, c(240, 238, 226), M.SmoothPlastic, 9 },
	sakura = { c(214, 202, 178), M.Pebble, c(150, 146, 138), M.Cobblestone, 7 },
	cave = { c(118, 96, 82), M.WoodPlanks, c(170, 172, 186), M.Metal, 5 },
	roof = { c(172, 126, 86), M.WoodPlanks, c(222, 216, 202), M.Concrete, 7 },
	zmb = { c(96, 98, 102), M.Asphalt, c(180, 170, 120), M.SmoothPlastic, 8 },
}

-- Die Mitte: ein großer Ring. Hinein sprüht jeder Rechner selbst die Bestie dieser Welt (client/Mittelbild.luau)
local function mittelzeichen(boden: Color3)
	local w = WEG[welt] or WEG.zmb
	lege("Mittelring", true, 26, 26, 0, 0, 0, (w[3] :: Color3):Lerp(boden, 0.25), M.SmoothPlastic, 0.11)
	local mf = lege("Mittelfeld", true, 24.6, 24.6, 0, 0, 0, boden:Lerp(w[1] :: Color3, 0.6), if welt == "neon" then M.SmoothPlastic else w[2] :: Enum.Material, 0.14)
	if mf and welt == "neon" then mf.Reflectance = WD.NASS end
	table.insert(flach, { 0, 0, 13, 13, 0, FLACHMAX }) -- Flecken bleiben draußen
end

-- Wege: zwei längs, zwei quer (Hindernisse stehen einfach darauf). Die Querwege enden an den Längswegen – so liegt nie Weg auf Weg.
local function wege(W: number, H: number)
	local w = WEG[welt] or WEG.zmb
	local breit = w[5] :: number
	local rand = if w[4] == M.Neon then 0.16 else 0.4
	local lz = H * 0.27
	local innen, aussen = lz - (breit + rand) / 2, lz + (breit + rand) / 2
	for _, s in { -1, 1 } do
		local laengs = lege("Weg", false, W - 6, breit, 0, s * lz, 0, w[1], w[2], 0.11)
		if laengs and welt == "neon" then laengs.Reflectance = WD.NASS end
		for _, t in { -1, 1 } do lege("Wegrand", false, W - 6, rand, 0, s * lz + t * breit / 2, 0, w[3], w[4], 0.14) end
		for k = -1, 1 do
			local lang = if k == 0 then innen * 2 else H / 2 - 3 - aussen
			local mitte = k * (aussen + lang / 2)
			local quer = lege("Weg", false, breit, lang, s * W * 0.25, mitte, 0, w[1], w[2], 0.11)
			if quer and welt == "neon" then quer.Reflectance = WD.NASS end
			for _, t in { -1, 1 } do lege("Wegrand", false, rand, lang, s * W * 0.25 + t * breit / 2, mitte, 0, w[3], w[4], 0.14) end
		end
	end
end

-- Unregelmäßiger Fleck aus zwei bis drei Scheiben (Pfütze, Moos, Asche …) – nie ein glatter Kreis
local function klecks(n: string, x: number, z: number, d: number, f: Color3, f2: Color3, m: Enum.Material, zu: Zufall, spiegel: number?)
	local w = zu() * PI * 2
	-- glatte Flecken (Pfützen, Öl): alle Scheiben gleich hoch und gleich gefärbt – so sieht man die Ränder dazwischen nicht
	local glatt = m == M.SmoothPlastic
	local top = darunter(x, z, d * 0.85, d * 0.85, 0) + STUFE
	if glatt and top > FLACHMAX + 0.001 then return end
	for i = 0, if m == M.Grass then 1 else 2 do
		local dd = if i == 0 then d else d * (0.45 + zu() * 0.3)
		local a, r = w + i * 2.3 + zu(), if i == 0 then 0 else d * 0.45
		local p = lege(n, true, dd, dd, x + math.cos(a) * r, z + math.sin(a) * r, 0, if glatt or i == 0 then f else f:Lerp(f2, zu()), m, if glatt then top else nil)
		if p and spiegel then p.Reflectance = spiegel end
	end
	if glatt then -- noch zwei kleine in die Lücke am Rand: So sieht man nicht mehr drei Kreise (ohne neue Zufallszahlen, der Rest der Karte bleibt gleich)
		for i = 1, 2 do
			local dd, a = d * (0.36 + 0.22 * ((w * 7.3 + i * 0.37) % 1)), w - 0.35 + i * 0.95
			local p = lege(n, true, dd, dd, x + math.cos(a) * d * 0.42, z + math.sin(a) * d * 0.42, 0, f, m, top)
			if p and spiegel then p.Reflectance = spiegel end
		end
	end
end
local function pfuetze(x: number, z: number, d: number, f: Color3, spiegel: number, zu: Zufall)
	klecks("Pfuetze", x, z, d, f, f, M.SmoothPlastic, zu, spiegel)
end
-- Gezackte Linie (Riss, Lavaader, Kabel), über alles hinweg, was dort schon liegt
local function ader(n: string, x: number, z: number, lang: number, glieder: number, breit: number, f: Color3, m: Enum.Material, zu: Zufall)
	local r = lang * 0.5
	local top = darunter(x, z, r, r, 0) + STUFE
	if top > FLACHMAX + 0.001 then return end
	N.linie(n, x, z, lang, glieder, breit, top, f, m, zu)
	table.insert(flach, { x, z, r, r, 0, top })
end

local function fleck(x: number, z: number, boden: Color3, zu: Zufall)
	local r, d, w = zu(), 2 + zu() * 4, zu() * PI
	local cw, sw = math.cos(w), -math.sin(w)
	-- Stück an der Stelle u/v (örtlich, um w gedreht)
	local function stueck(n: string, rund: boolean, lx: number, lz: number, u: number, v: number, f: Color3, m: Enum.Material, dreh: number?): Part?
		return lege(n, rund, lx, lz, x + cw * u - sw * v, z + sw * u + cw * v, w + (dreh or 0), f, m)
	end
	local riss = dunkler(boden, 0.55)
	if welt == "neon" then
		if r < 0.4 then
			pfuetze(x, z, d, wahl({ c(66, 36, 92), c(28, 54, 92) }, zu), 0.5, zu)
		elseif r < 0.6 then
			stueck("Bodenlinie", false, 3 + zu() * 4, 0.16, 0, 0, if zu() < 0.5 then PINK else CYAN, M.Neon)
		elseif r < 0.8 then
			ader("Kabel", x, z, 5 + zu() * 4, 4, 0.16, c(26, 22, 40), M.SmoothPlastic, zu)
		else
			stueck("Bodenplatte", false, d, d, 0, 0, dunkler(boden, 0.3), M.DiamondPlate)
		end
	elseif welt == "temple" then
		if r < 0.5 then
			klecks("Gras", x, z, d, MOOS, MOOS:Lerp(boden, 0.6), M.Grass, zu)
		elseif r < 0.75 then
			-- alte Platten, vom Gras auseinandergedrückt
			for i = 0, 1 do stueck("Steinfliese", false, 1.3 + zu() * 1.1, 1.3 + zu() * 0.8, i * 2.1 - 2, zu() * 1.2 - 0.6, heller(STEIN_T, zu() * 0.25), M.Limestone, zu() * 0.5 - 0.25) end
		else
			for _ = 1, 3 do blatt("Laubblatt", x + zu() * d - d / 2, z + zu() * d - d / 2, wahl({ c(168, 122, 52), c(140, 92, 44), c(112, 132, 58) }, zu), zu) end
		end
	elseif welt == "sakura" then
		if r < 0.5 then
			for i = 1, 5 do
				local a, s = zu() * PI * 2, zu() * d * 0.7
				blatt("Bluetenschnee", x + math.cos(a) * s, z + math.sin(a) * s, if i % 2 == 0 then c(255, 176, 208) else c(255, 216, 232), zu)
			end
		elseif r < 0.8 then
			klecks("Rasen", x, z, d + 1, c(116, 158, 84), c(142, 178, 96), M.Grass, zu)
		else
			for i = 0, 3 do stueck("Trittstein", true, 1.2 + zu() * 0.7, 1.2 + zu() * 0.4, i * 1.9 - 2.8, math.sin(i * 1.4 + r * 9) * 0.7, dunkler(c(168, 166, 158), zu() * 0.16), M.Slate) end
		end
	elseif welt == "desert" then
		if r < 0.6 then
			for i = 0, 1 do stueck("Sandwelle", false, (4 + zu() * 5) * (1 - i * 0.18), 0.34, zu() * 1.4, i * 1.1 - 1, heller(boden, 0.1 + zu() * 0.12), M.Sand, zu() * 0.16 - 0.08) end
		elseif r < 0.8 then
			klecks("Lehmfleck", x, z, d, dunkler(boden, 0.16), dunkler(boden, 0.08), M.Mud, zu)
		else
			for _ = 1, 3 do N.stein(x + zu() * d - d / 2, z + zu() * d - d / 2, 0.3 + zu() * 0.25, c(176, 126, 84), M.Sandstone, zu) end
		end
	elseif welt == "ice" then
		if r < 0.45 then
			klecks("Schneefleck", x, z, d + 1, SCHNEE, SCHNEE, M.Snow, zu)
		elseif r < 0.75 then
			pfuetze(x, z, d, c(122, 180, 218), 0.42, zu)
			ader("Eisriss", x, z, d, 4, 0.1, c(236, 248, 255), M.SmoothPlastic, zu)
		else
			-- Fußspuren im Schnee
			for i = 0, 4 do stueck("Fussspur", true, 0.62, 0.44, i * 1.5 - 3, (i % 2) * 0.7, dunkler(boden, 0.14), M.Snow) end
		end
	elseif welt == "lava" then
		if r < 0.6 then
			ader("Lavaader", x, z, 5 + zu() * 5, 4, 0.34, if zu() < 0.5 then GLUT else c(255, 150, 54), M.Neon, zu)
		else
			klecks("Aschefleck", x, z, d + 1, dunkler(boden, 0.35), dunkler(boden, 0.2), M.Basalt, zu)
		end
	elseif welt == "cave" then
		if r < 0.45 then
			klecks("Moos", x, z, d, c(70, 150, 130), c(92, 126, 150), M.Grass, zu)
		elseif r < 0.7 then
			pfuetze(x, z, d, c(36, 48, 96), 0.5, zu)
		elseif r < 0.85 then
			ader("Felsriss", x, z, 4 + zu() * 4, 4, 0.2, riss, M.Rock, zu)
		else
			for i = 1, 3 do stueck("Kristallstaub", false, 0.4 + zu() * 0.5, 0.24, i * 0.9 - 2, zu() * 1.6 - 0.8, KRISTALL[i], M.Neon, zu() * PI) end
		end
	elseif welt == "moon" then
		if r < 0.6 then
			-- flacher Krater: heller Rand, dunkler Grund, dazu ein kleiner daneben
			stueck("Kraterrand", true, d + 1.2, d + 1.2, 0, 0, heller(boden, 0.22), M.Slate)
			stueck("Kratergrund", true, d, d, 0.2, 0, dunkler(boden, 0.3), M.Slate)
			stueck("Kratergrund", true, d * 0.3, d * 0.3, d * 0.8, d * 0.3, dunkler(boden, 0.24), M.Slate)
		elseif r < 0.85 then
			for _, s in { -1, 1 } do stueck("Reifenspur", false, 7, 0.5, 0, s * 0.9, dunkler(boden, 0.28), M.Slate) end
		else
			for i = 0, 4 do stueck("Stiefelspur", true, 0.7, 0.44, i * 1.7 - 3.4, (i % 2) * 0.8, dunkler(boden, 0.3), M.Slate) end
		end
	elseif welt == "roof" then
		if r < 0.3 then
			klecks("Rasenmatte", x, z, d + 1, c(110, 164, 84), c(136, 176, 92), M.Grass, zu)
		elseif r < 0.5 then
			pfuetze(x, z, d, c(74, 98, 120), 0.5, zu)
		elseif r < 0.68 then
			ader("Dachriss", x, z, 4 + zu() * 4, 4, 0.12, riss, M.SmoothPlastic, zu)
		elseif r < 0.84 then
			for _ = 1, 4 do blatt("Laubblatt", x + zu() * d - d / 2, z + zu() * d - d / 2, wahl({ c(214, 132, 52), c(186, 84, 46), c(196, 164, 66) }, zu), zu) end
		else
			stueck("Dachplatte", false, 3, 3, 0, 0, heller(boden, 0.16), M.Concrete)
			stueck("Abfluss", true, 1, 1, 0, 0, c(70, 74, 82), M.Metal)
		end
	elseif welt == "port" then
		if r < 0.4 then
			pfuetze(x, z, d + 0.5, c(48, 64, 80), 0.52, zu)
		elseif r < 0.6 then
			for _, s in { -1, 1 } do stueck("Stellplatz", false, 6, 0.3, 0, s * 1.6, c(236, 200, 60), M.SmoothPlastic) end
		elseif r < 0.8 then
			ader("Seil", x, z, 5 + zu() * 4, 5, 0.2, c(206, 170, 106), M.Carpet, zu)
		else
			ader("Asphaltriss", x, z, 4 + zu() * 5, 4, 0.14, riss, M.SmoothPlastic, zu)
		end
	else
		if r < 0.35 then
			klecks("Oelfleck", x, z, d, c(28, 30, 40), c(28, 30, 40), M.SmoothPlastic, zu, 0.36)
		elseif r < 0.55 then
			stueck("Kanaldeckel", true, 2.8, 2.8, 0, 0, c(110, 116, 130), M.DiamondPlate)
		elseif r < 0.8 then
			ader("Betonriss", x, z, 4 + zu() * 5, 4, 0.14, riss, M.SmoothPlastic, zu)
		else
			-- Hier ist etwas explodiert: verkohlte Mitte, Rußstrahlen in alle Richtungen, jeder anders lang
			local russ = c(26, 24, 26)
			for i = 0, 7 do
				local a, lang = i * PI / 4 + math.sin(i * 2.7) * 0.2, 1.5 + 0.8 * math.abs(math.sin(i * 1.9 + w))
				local weg = 1.05 + lang / 2
				stueck("Russ", false, lang, 0.5 - lang * 0.12, math.cos(a) * weg, math.sin(a) * weg, russ:Lerp(boden, 0.3 + (i % 3) * 0.14), M.SmoothPlastic, -a)
			end
			stueck("Brandfleck", true, 2.5, 2.5, 0, 0, russ, M.SmoothPlastic)
		end
	end
end

-- Bodenleben: kleine Gruppen am Fuß von Mauern und Häusern, am liebsten in den Ecken, wo Wind und Zeit alles hintragen.
-- o(u, v): Punkt u Studs die Wand entlang und v Studs davor (höchstens 1,4 – der Laufweg bleibt frei); r: Zufallszahl für die Auswahl
type Stelle = (u: number, v: number) -> (number, number)
local GRUEN: { [string]: { Color3 } } = {
	temple = { c(74, 118, 48), c(142, 172, 78) }, sakura = { c(84, 136, 62), c(150, 188, 90) }, roof = { c(92, 134, 64), c(158, 176, 92) },
	desert = { c(168, 146, 82), c(214, 190, 118) }, hall = { c(84, 116, 78), c(120, 142, 86) }, port = { c(96, 126, 76), c(148, 158, 96) },
}
local function gras(o: Stelle, u: number, v: number, h: number, n: number, zu: Zufall)
	local x, z = o(u, v)
	N.gras(x, z, h * (0.8 + zu() * 0.5), n, GRUEN[welt] or GRUEN.hall, zu)
end
local function steine(o: Stelle, n: number, f: Color3, m: Enum.Material, zu: Zufall)
	for i = 1, n do
		local x, z = o((zu() - 0.5) * 3.2, 0.3 + zu() * 0.8)
		N.stein(x, z, (0.9 - i * 0.16) * (0.7 + zu() * 0.5), f, m, zu)
	end
end
local GRUPPE: { [string]: (o: Stelle, r: number, zu: Zufall) -> () } = {
	temple = function(o, r, zu)
		gras(o, -0.3, 0.5, 1.5, 5, zu)
		if r < 0.42 then
			local x, z = o(0.9, 0.7)
			N.farn(x, z, 1 + zu() * 0.4, 4, { c(52, 104, 46), c(98, 150, 66) }, zu)
		elseif r < 0.75 then
			steine(o, 2, c(156, 148, 118), M.Slate, zu)
			gras(o, 1.1, 0.5, 1, 3, zu)
		else
			for i = 0, 1 do
				local x, z = o(0.6 + i * 0.5, 0.5 + i * 0.4)
				N.blume(x, z, 0.6 + zu() * 0.4, if i == 0 then c(250, 214, 92) else c(232, 104, 88), zu)
			end
		end
	end,
	sakura = function(o, r, zu)
		gras(o, 0.4, 0.5, 1.4, 5, zu)
		if r < 0.35 then
			-- Bambus: Halme mit ein paar Blättern
			for i = 0, 2 do
				local x, z = o(-0.9 + i * 0.5, 0.35 + (i % 2) * 0.3)
				local h = 3.4 + zu() * 2.4
				local kopf = Vector3.new(x + zu() * 0.4 - 0.2, h, z + zu() * 0.4 - 0.2)
				N.stab("Bambus", Vector3.new(x, -0.05, z), kopf, 0.2, N.zwischen(c(106, 150, 70), c(160, 184, 96), zu), M.SmoothPlastic)
				neu("Bambusblatt", nil, Vector3.new(1.1, 0.05, 0.3), CFrame.new(kopf - Vector3.new(0, 0.3 + zu() * 0.8, 0)) * CFrame.Angles(0, zu() * PI * 2, 0) * CFrame.Angles(0, 0, -0.5) * CFrame.new(0.4, 0, 0), c(118, 166, 78), M.LeafyGrass)
			end
		elseif r < 0.7 then
			steine(o, 2, c(150, 148, 142), M.Slate, zu)
			local x, z = o(-0.5, 0.2)
			local d = 1.1 + zu() * 0.4
			klumpen(NULL, "Mooskissen", d * 1.1, d * 0.8, d * 0.95, x, -0.04, z, c(92, 138, 70), d * 9)
		else
			for i = 0, 1 do
				local x, z = o(-0.6 - i * 0.5, 0.5 + i * 0.4)
				N.blume(x, z, 0.5 + zu() * 0.5, if i == 0 then c(255, 150, 190) else c(250, 246, 252), zu)
			end
		end
	end,
	roof = function(o, r, zu)
		if r < 0.4 then
			local x, z = o(0, 0.8)
			walze(NULL, "Blumentopf", 0.8, 0.9, x, 0.4, z, c(188, 104, 70), M.Slate)
			local g = 1.1 + zu() * 0.4
			rosette(NULL, "Topfbusch", g * 1.25, g * 0.9, x, 1.08, z, N.zwischen(EFEU.roof[1], EFEU.roof[2], zu), nil, g * 9)
			kelch(NULL, "Topfbluete", 0.46, x + 0.05, 1.66, z + 0.05, wahl({ c(255, 214, 70), c(255, 110, 110), c(240, 240, 250) }, zu))
			gras(o, 1.2, 0.4, 0.9, 3, zu)
		else
			gras(o, -0.4, 0.4, 1.3, 5, zu)
			for _ = 1, 2 do
				local x, z = o(zu() * 3 - 1, 0.3 + zu() * 0.9)
				blatt("Laubblatt", x, z, wahl({ c(214, 132, 52), c(186, 84, 46), c(196, 164, 66) }, zu), zu)
			end
		end
	end,
	desert = function(o, r, zu)
		local x, z = o(zu() - 0.5, 0)
		N.wehe("Sandwehe", x, z, 0.36 + zu() * 0.22, 1.6, c(232, 190, 130), M.Sand)
		if r < 0.36 then
			local kx, kz = o(0.9, 0.9)
			local qx, qz = o(1.9, 0.9)
			N.kaktus(kx, kz, 1.9 + zu() * 0.9, math.atan2(qz - kz, qx - kx), { c(82, 128, 70), c(112, 156, 86) }, c(255, 120, 140), zu)
		elseif r < 0.56 then
			-- Gerippe, halb verweht
			local ax, az = o(-1.4, 0.8)
			local bx, bz = o(0.7, 0.8)
			local bein = c(236, 226, 200)
			N.stab("Wirbel", Vector3.new(ax, 0.7, az), Vector3.new(bx, 0.5, bz), 0.16, bein, M.SmoothPlastic)
			for i = 0, 2 do
				local px, pz = o(-1.1 + i * 0.7, 0.8)
				local qx, qz = o(-1.1 + i * 0.7, 1.35)
				N.stab("Rippe", Vector3.new(px, 0.66 - i * 0.06, pz), Vector3.new(qx, -0.05, qz), 0.1, bein, M.SmoothPlastic)
			end
		else
			gras(o, 0.6, 0.6, 1.5, 5, zu)
			steine(o, 2, c(182, 130, 86), M.Sandstone, zu)
		end
	end,
	ice = function(o, r, zu)
		for i = 0, 1 do
			local x, z = o(-0.6 + i * 1.2, 0)
			N.wehe("Schneeverwehung", x, z, 0.36 + zu() * 0.22, 1.1 + zu() * 0.5, SCHNEE, M.Snow)
		end
		if r < 0.5 then
			local x, z = o(0.4, 0.8)
			N.splitter("Eissplitter", x, z, 1.3 + zu(), 3, { c(168, 218, 246), c(214, 240, 252) }, M.Ice, zu)
		elseif r < 0.75 then
			steine(o, 2, c(120, 140, 164), M.Slate, zu)
		end
	end,
	lava = function(o, r, zu)
		steine(o, 2, c(84, 70, 72), M.Basalt, zu)
		if r < 0.55 then
			local x, z = o(0.3, 0.5)
			N.splitter("Obsidian", x, z, 1.1 + zu() * 0.8, 2, { c(44, 36, 48), c(70, 58, 72) }, M.Glass, zu)
			local gx, gz = o(-0.7, 0.8)
			neu("Glutstein", nil, Vector3.new(0.4, 0.3, 0.36), CFrame.new(gx, 0.14, gz) * CFrame.Angles(0.4, zu() * PI, 0.3), c(255, 120, 40), M.Neon)
		else
			local x, z = o(-0.4, 0)
			N.wehe("Aschewehe", x, z, 0.36 + zu() * 0.22, 1.7, c(70, 62, 66), M.Sand)
		end
	end,
	cave = function(o, r, zu)
		if r < 0.55 then
			local f = wahl({ c(206, 96, 226), c(78, 196, 216), c(232, 104, 140) }, zu)
			for i = 0, 2 do
				local x, z = o(-0.8 + i * 0.7, 0.45 + (i % 2) * 0.5)
				local h = if i == 1 then 0.8 + zu() * 0.6 else 0.26 + zu() * 0.2 -- ein großer Pilz (mit Hülle), zwei ganz kleine (über die läuft man hinweg)
				local kopf = Vector3.new(x + zu() * 0.2 - 0.1, h, z)
				N.stab("Pilzstiel", Vector3.new(x, -0.03, z), kopf, 0.16, c(172, 156, 150), M.SmoothPlastic)
				N.form("Pilzhut", "kegel", Vector3.new(0.4 + h * 0.52, 0.16 + h * 0.24, 0.4 + h * 0.52), CFrame.new(kopf), heller(f, i * 0.14), if i == 0 then M.Neon else M.SmoothPlastic)
			end
		else
			local x, z = o(0.2, 0.5)
			-- ein großer Kristall (mit Hülle) und zwei kleine, über die man hinwegläuft
			local farben = { wahl(KRISTALL, zu), WEISS }
			N.splitter("Kristallspross", x, z, 1.1 + zu() * 0.9, 1, farben, M.Neon, zu)
			N.splitter("Kristallspross", x, z, 0.6, 2, farben, M.Neon, zu)
			steine(o, 2, c(96, 80, 116), M.Rock, zu)
		end
		local x, z = o(0.9, 0.1)
		local d = 0.9 + zu() * 0.4
		klumpen(NULL, "Hoehlenmoos", d * 1.15, d * 0.8, d, x, -0.04, z, c(74, 142, 126), d * 9)
	end,
	moon = function(o, r, zu)
		steine(o, 3, c(150, 154, 166), M.Slate, zu)
		if r < 0.6 then
			local x, z = o(-0.3, 0)
			N.wehe("Staubwehe", x, z, 0.36 + zu() * 0.22, 1.6, c(158, 160, 170), M.Sand)
		else
			local ax, az = o(-1.3, 0.3)
			local bx, bz = o(1.2, 0.9)
			N.stab("Schlauch", Vector3.new(ax, 0.1, az), Vector3.new(bx, 0.1, bz), 0.22, c(236, 130, 48), M.SmoothPlastic)
		end
	end,
	port = function(o, r, zu)
		gras(o, -0.7, 0.3, 1, 3, zu)
		if r < 0.35 then
			-- aufgeschossenes Tau
			local x, z = o(0.4, 0.8)
			for i = 0, 2 do walze(NULL, "Tauring", 0.24, 1.3 - i * 0.24, x, 0.12 + i * 0.2, z, dunkler(c(212, 176, 112), (i % 2) * 0.1), M.Carpet) end
		elseif r < 0.7 then
			for i = 0, 2 do
				local x, z = o(zu() * 2 - 0.8, 0.4 + zu() * 0.7)
				neu("Treibholz", nil, Vector3.new(1.3 + zu(), 0.14, 0.34), CFrame.new(x, 0.12 + i * 0.12, z) * CFrame.Angles(0, zu() * PI, 0) * CFrame.Angles(0.06, 0, 0.05), N.zwischen(c(150, 116, 82), c(178, 150, 118), zu), M.WoodPlanks)
			end
		else
			steine(o, 3, c(130, 136, 140), M.Concrete, zu)
		end
	end,
	neon = function(o, r, zu)
		if r < 0.5 then
			for i = 0, 1 do
				local x, z = o(-0.4 + i * 1.1, 0.7)
				-- pralle Säcke, breit aufgesessen; der Zipfel hängt zur Seite
				local d = 1.9 - i * 0.4 + zu() * 0.2
				local f = N.zwischen(c(70, 64, 92), c(58, 78, 88), zu)
				klumpen(NULL, "Muellsack", d * 1.08, d, d * 0.98, x, d * 0.18, z, f, x * 3 + z).Reflectance = 0.06
				keil(CFrame.new(x, d * 0.68, z) * CFrame.Angles(0, zu() * PI * 2, 0) * CFrame.Angles(0.7, 0, 0), "Sackzipfel", 0.36, 0.5, 0.3, 0, 0.1, 0, heller(f, 0.12), M.Leather)
			end
		else
			for i = 0, 2 do
				local x, z = o(i * 0.8 - 1, 0.4 + zu() * 0.8)
				neu("Dose", Enum.PartType.Cylinder, Vector3.new(0.44, 0.26, 0.26), CFrame.new(x, 0.14, z) * CFrame.Angles(0, zu() * PI, 0), wahl({ PINK, CYAN, c(255, 200, 80) }, zu):Lerp(c(90, 84, 120), 0.3), M.Metal)
			end
			local x, z = o(1, 0.6)
			neu("Pappkarton", nil, Vector3.new(1.1, 0.7, 0.9), CFrame.new(x, 0.35, z) * CFrame.Angles(0, zu() * PI, 0), c(150, 116, 92), M.Cardboard)
		end
	end,
	hall = function(o, r, zu)
		if r < 0.4 then
			for i = 0, 3 do
				local x, z = o(zu() * 2.4 - 1.2, 0.3 + zu() * 0.8)
				neu("Ziegelbrocken", nil, Vector3.new(0.4 + zu() * 0.4, 0.28, 0.32), CFrame.new(x, 0.12 + (i % 2) * 0.12, z) * CFrame.Angles(0, zu() * PI, 0) * CFrame.Angles(zu() * 0.5, 0, zu() * 0.5), N.zwischen(c(150, 86, 70), c(176, 116, 92), zu), M.Brick)
			end
			gras(o, 1.2, 0.3, 1, 3, zu)
		elseif r < 0.75 then
			for i = 0, 2 do
				local ax, az = o(-1.5, 0.35 + i * 0.3)
				local bx, bz = o(1 + zu() * 0.6, 0.4 + i * 0.26)
				N.stab("Altrohr", Vector3.new(ax, 0.14, az), Vector3.new(bx, 0.14, bz), 0.26, if i == 1 then c(196, 112, 54) else c(138, 146, 162), M.CorrodedMetal)
			end
		else
			local x, z = o(0.3, 0.7)
			neu("Pappkarton", nil, Vector3.new(1.3, 0.9, 1), CFrame.new(x, 0.45, z) * CFrame.Angles(0, zu() * 0.6, 0), c(178, 138, 94), M.Cardboard)
			neu("Pappdeckel", nil, Vector3.new(1.3, 0.05, 0.55), CFrame.new(x, 1, z) * CFrame.Angles(0.5, zu() * 0.6, 0), c(196, 156, 110), M.Cardboard)
			gras(o, -1, 0.3, 1, 3, zu)
		end
	end,
}

-- Hohes Bodenleben (Bambus, Kaktus, Eis- und Kristallsplitter) verdeckte die Fenster der Räume (Raum.luau): Dort steht diese niedrige Fassung
local NIEDRIG: { [string]: number } = { sakura = 0.5, desert = 0.7, ice = 0.6, lava = 0.8, cave = 0.3 }

-- boden: Farbe des Bodens; platz(x, z, r): steht dort nichts?; parts: Kartenteile (für das Bodenleben am Mauerfuß); fenster(x, z, r): schaut dort jemand in einen Raum?
function WD.boden(W: number, H: number, boden: Color3, zu: Zufall, platz: (number, number, number) -> boolean, parts: { { any } }, fenster: (number, number, number) -> boolean)
	for _, z in { -H / 2 + 0.5, 0, H / 2 - 0.5 } do table.insert(flach, { 0, z, W / 2, 0.25, 0, 0.08 }) end -- Leuchtstreifen aus Karten.luau
	wege(W, H)
	mittelzeichen(boden)
	-- Teamseiten: gefärbter Streifen vor der linken (Rot) und rechten Mauer (Blau). Davor sprüht jeder Rechner das Tier des Teams (client/Wappen.luau)
	for i, s in { -1, 1 } do
		local f = WD.TEAM[i]
		lege("Teamstreifen", false, 2.4, H - 1, s * (W / 2 - 1.5), 0, 0, f:Lerp(boden, 0.4), M.SmoothPlastic, 0.11)
	end
	local anzahl = math.clamp(math.floor(W * H / 720), 12, 60)
	for _ = 1, anzahl do
		local x, z = (zu() - 0.5) * (W - 12), (zu() - 0.5) * (H - 10)
		if platz(x, z, 1) and x * x + z * z > 240 and darunter(x, z, 2, 2, 0) < 0.15 then
			N.toenen(x, z)
			fleck(x, z, boden, zu)
		end
	end
	local gruppe = GRUPPE[welt] or GRUPPE.hall
	-- eine Gruppe an der Stelle x/z; nx/nz zeigt von der Wand weg
	local stellen: { { number } } = {}
	local function setzen(x: number, z: number, nx: number, nz: number): boolean
		if not platz(x + nx * 0.8, z + nz * 0.8, 0.2) then return false end
		-- Steine, Kisten und Splitter sind fest (Huelle.luau): Davor muss eine Gasse frei bleiben
		if not HU.gasse(CFrame.new(x, 0, z) * CFrame.Angles(0, math.atan2(nx, nz), 0), 3.6, 1.6) then return false end
		-- nie zwei Gruppen ineinander (zwei aneinanderstoßende Wände teilen sich eine Ecke)
		for _, s in stellen do
			if math.abs(s[1] - x) < 2.8 and math.abs(s[2] - z) < 2.8 then return false end
		end
		table.insert(stellen, { x, z })
		HU.gasse(CFrame.new(x, 0, z) * CFrame.Angles(0, math.atan2(nx, nz), 0), 3.6, 1.6, true)
		N.toenen(x, z)
		local r = zu()
		if fenster(x + nx * 0.8, z + nz * 0.8, 0.9) then r = NIEDRIG[welt] or r end
		gruppe(function(u, v) return x - nz * u + nx * v, z + nx * u + nz * v end, r, zu)
		return true
	end
	local gruen = welt == "temple" or welt == "sakura" or welt == "roof" -- hier wächst schon viel an Wänden und Hecken: etwas weniger Gruppen
	local ecken = if knapp then 0 elseif gruen then 1 else 2
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			for k = 1, ecken do
				if k == 1 then setzen(sx * (W / 2 - 1.8), sz * H / 2, 0, -sz) else setzen(sx * W / 2, sz * (H / 2 - 7.4), -sx, 0) end -- so weit weg, dass man zwischen beiden in die Ecke kommt
			end
		end
	end
	local soll = if knapp then 14 else math.clamp(math.floor(W * H / (if gruen then 2100 else 1500)), 12, 34)
	local da = 0
	for i = 1, soll * 8 do
		if da >= soll then break end
		if i % 4 == 0 then
			-- irgendwo an der Außenmauer
			local u = zu() - 0.5
			local lang = zu() < W / (W + H)
			local s = if zu() < 0.5 then -1 else 1
			if setzen(if lang then u * (W - 10) else s * W / 2, if lang then s * H / 2 else u * (H - 10), if lang then 0 else -s, if lang then -s else 0) then da += 1 end
		else
			local p = parts[1 + math.floor(zu() * #parts)]
			if p and p[5] == 0 and p[3] > 1.4 and p[4] > 1.4 and p[7] ~= "fass" and p[7] ~= "rund" then
				local x0, z0 = p[1] - W / 2, p[2] - H / 2
				-- meist dicht an einer Ecke, selten mitten vor der Wand
				local u = zu()
				if zu() < 0.75 then u = if u < 0.5 then u * 0.24 else 1 - (1 - u) * 0.24 end
				local seite = math.floor(zu() * 4)
				local gut = false
				if seite == 0 then gut = setzen(x0 + p[3] * u, z0, 0, -1)
				elseif seite == 1 then gut = setzen(x0 + p[3] * u, z0 + p[4], 0, 1)
				elseif seite == 2 then gut = setzen(x0, z0 + p[4] * u, -1, 0)
				else gut = setzen(x0 + p[3], z0 + p[4] * u, 1, 0) end
				if gut then da += 1 end
			end
		end
	end
	N.toenen()
end

-- ---------------------------------------------------------------------------------------------------------
-- 6. Innenseite der Außenmauer: je Feld ein Schmuckstück (ragt höchstens 0,95 Studs ins Feld)
-- ---------------------------------------------------------------------------------------------------------
-- b: am Boden an der Mauer, +Z zeigt ins Feld; mb: Feldbreite; team: Farbe der Teamseite oder nil (Mitte)

function WD.mauerfeld(b: CFrame, mb: number, i: number, team: Color3?, z: Zufall)
	local fahne = team or akzent
	N.toenen(b.Position.X, b.Position.Z)
	if welt == "hall" or welt == "zmb" then
		liegend(b, "Rohr", mb - 0.5, 0.55, 0, 2.4, 0.3, c(150, 158, 174), M.Metal)
		liegend(b, "Rohr", mb - 0.5, 0.4, 0, 3.4, 0.38, c(206, 118, 52), M.Metal)
		kasten(b, "Halter", 0.4, 4, 0.5, mb * 0.42, 2, 0.3, c(74, 82, 98), M.Metal)
		kasten(b, "Lampenschirm", 2.4, 0.3, 0.6, 0, 9.4, 0.29, c(74, 82, 98), M.Metal)
		kasten(b, "Wandlampe", 2, 0.24, 0.5, 0, 9.15, 0.26, c(255, 236, 196), M.Neon)
	elseif welt == "neon" then
		kasten(b, "Tafelrahmen", mb * 0.62, 4.6, 0.3, 0, 7, 0.2, c(34, 28, 58), M.Metal)
		kasten(b, "Werbetafel", mb * 0.58, 4.2, 0.4, 0, 7, 0.2, wahl({ c(92, 32, 100), c(30, 66, 116), c(104, 20, 30), c(56, 40, 118) }, z), M.SmoothPlastic)
		for _, s in { -1, 1 } do eck(b, "Tafelschrift", 0.5, s * mb * 0.25, 7.1, 0.2, if s > 0 then PI + 0.3 else -0.3, mb * 0.21, -s * 1.5, if i % 2 == 0 then CYAN else PINK, M.Neon) end -- böser Blick
		kasten(b, "Mauerlinie", mb - 1, 0.16, 0.2, 0, 2.4, 0.1, if i % 2 == 0 then PINK else CYAN, M.Neon)
	elseif welt == "moon" then
		neu("Fensterrahmen", Enum.PartType.Cylinder, Vector3.new(0.4, 5.6, 5.6), b * CFrame.new(0, 7, 0.2) * CFrame.Angles(0, PI / 2, 0), c(104, 114, 134), M.Metal)
		neu("Panoramafenster", Enum.PartType.Cylinder, Vector3.new(0.5, 4.8, 4.8), b * CFrame.new(0, 7, 0.2) * CFrame.Angles(0, PI / 2, 0), c(28, 44, 88), M.SmoothPlastic).Reflectance = 0.2
		liegend(b, "Rohr", mb - 1, 0.5, 0, 2.2, 0.33, c(206, 212, 224), M.Metal)
		kasten(b, "Mauerlinie", mb - 1, 0.14, 0.2, 0, 3, 0.1, akzent, M.Neon)
	elseif welt == "port" then
		for k = -1, 1 do liegend(b, "Reifenfender", 0.6, 2.2, k * mb * 0.3, 2.6, 0.28, c(40, 42, 50), M.SmoothPlastic, PI / 2) end
		liegend(b, "Tau", mb, 0.3, 0, 4.4, 0.3, c(206, 170, 106), M.Carpet)
		kasten(b, "Netz", mb * 0.4, 4, 0.2, 0, 8, 0.12, c(62, 106, 92), M.Carpet)
	elseif welt == "sakura" then
		kasten(b, "Laternenpfosten", 0.5, 7, 0.5, 0, 3.5, 0.33, ROT_S, M.Wood)
		kasten(b, "Laternenarm", 2.6, 0.3, 0.4, 0, 6.8, 0.35, dunkler(ROT_S, 0.2), M.Wood)
		for _, s in { -1, 1 } do walze(b, "Papierlaterne", 1.2, 1, s * 1, 5.9, 0.08, c(255, 226, 170), M.Neon) end
		kasten(b, "Papierwand", mb * 0.36, 5, 0.16, mb * 0.5, 5.4, 0.08, c(252, 246, 230), M.SmoothPlastic)
		kasten(b, "Papiergitter", mb * 0.36, 0.2, 0.24, mb * 0.5, 5.4, 0.1, HOLZ_S, M.Wood)
	elseif welt == "ice" then
		kasten(b, "Eispfeiler", 1.4, 9 + z() * 3, 1, 0, 5, 0.07, c(150, 208, 242), M.Ice, nil, nil, (z() - 0.5) * 0.12)
		klumpen(b, "Schneehaufen", 2.6, 1.5, 1.7, mb * 0.3, -0.2, 0, SCHNEE, i)
		walze(b, "Laternenlicht", 1, 0.8, 0, 6, 0.2, c(170, 226, 255), M.Neon)
		for k = 0, 2 do kasten(b, "Eiszapfen", 0.4, 1.6 + z() * 2, 0.4, mb * (0.2 + k * 0.12), 12.6, 0.2, c(214, 240, 252), M.Ice) end
	elseif welt == "lava" then
		for k = -1, 1, 2 do liegend(b, "Kette", mb * 0.52, 0.35, k * mb * 0.25, 7.6, 0.4, c(130, 122, 124), M.Metal).CFrame *= CFrame.Angles(0, 0, k * 0.16) end
		kasten(b, "Kettenanker", 1.2, 1.6, 0.58, mb * 0.5, 9, 0.29, c(98, 88, 90), M.Metal)
		kasten(b, "Lavafall", 0.9, 9, 0.3, 0, 5.4, 0.1, GLUT, M.Neon)
		kasten(b, "Lavabecken", 2.6, 1, 0.58, 0, 0.5, 0.29, c(86, 72, 72), M.Rock)
	elseif welt == "cave" then
		for k = 0, 2 do kasten(b, "Kristall", 0.9 - k * 0.15, 4.5 - k * 1.2, 0.8 - k * 0.08, (k - 1) * 0.9, 1.8 - k * 0.3, 0.18, KRISTALL[(i + k) % 3 + 1], M.Neon, nil, nil, (1 - k) * 0.35) end
		kasten(b, "Stuetzbalken", 0.8, 13, 0.58, mb * 0.5, 6.5, 0.29, c(112, 82, 60), M.Wood)
		kasten(b, "Querbalken", mb, 0.8, 0.54, 0, 12.4, 0.27, c(104, 76, 56), M.Wood)
	elseif welt == "roof" then
		kasten(b, "Blumenkasten", mb * 0.5, 1, 0.58, 0, 0.5, 0.29, c(172, 126, 86), M.WoodPlanks)
		for k = -1, 1 do
			local d = 1.4 + z() * 0.8
			local x, y, vorn = (k + z() * 0.5 - 0.25) * mb * 0.17, 1 + z() * 0.5, 0.58 - z() * 0.1
			kasten(b, "Kletterbusch", d * 0.92, d * 0.86, 0.6, x, y, vorn - 0.3, EFEU.roof[1]:Lerp(EFEU.roof[2], z()), M.LeafyGrass, nil, nil, 0.4 + (k + 1) * 0.5)
		end
		if z() < 0.45 then N.efeu(b * CFrame.new(0, 14.5, 0), mb, mb * (z() * 0.5 - 0.2), 4.4 + z() * 2, 7 + z() * 5, 2.8, EFEU.roof, 4, 1, z) end
		kugel(b, "Lichterkette", 0.58, -mb * 0.25, 9.6, 0.28, c(255, 224, 150), M.Neon)
		kugel(b, "Lichterkette", 0.58, mb * 0.25, 9.6, 0.28, c(255, 224, 150), M.Neon)
	else -- temple, desert: Feuerschale auf einem Pfeiler
		local f = if welt == "temple" then c(150, 134, 96) else c(166, 112, 68)
		if welt == "temple" or mb > 12 or i % 2 == 0 then
			kasten(b, "Fackelpfeiler", 1.1, 5.4, 0.56, 0, 2.7, 0.28, f, M.Sandstone)
			walze(b, "Feuerschale", 0.5, 1.5, 0, 5.6, -0.16, c(146, 104, 52), M.Metal)
			kugel(b, "Feuer", 1, 0, 6.1, 0.06, FEUER, M.Neon)
		end
		if welt == "temple" then
			if z() < 0.36 then
				N.efeu(b * CFrame.new(0, 14.6, 0), mb, mb * (0.18 + z() * 0.2), 4.4 + z() * 2, 7 + z() * 5, 2.8, EFEU.temple, 4, 1, z)
			end
		else
			if mb > 12 then kasten(b, "Nische", 2.4, 3.4, 0.14, mb * 0.28, 5, 0.06, c(120, 78, 52), M.Sandstone) end
		end
	end
	-- Fahne in der Farbe der Seite
	if i % 2 == 1 and welt ~= "neon" then
		eck(b, "Teamfahne", 0.12, -mb * 0.42 - 1.1, 10.7, 0.12, -PI / 2, 5.6, 2.3, fahne, M.Leather) -- zerrissene Standarte
	end
	N.toenen()
end

-- ---------------------------------------------------------------------------------------------------------
-- 7. Wahrzeichen: eins hoch über der Mitte (ab 20 Studs), je eins hinter der linken und rechten Mauer
-- ---------------------------------------------------------------------------------------------------------

local MITTE: { [string]: (H: number) -> () } = {
	-- Brückenkran
	hall = function(H)
		local s = H + 22
		for _, t in { -1, 1 } do kasten(NULL, "Kranbein", 5, 38, 4, 0, 18, t * s / 2, c(226, 158, 44), M.Metal) end
		kasten(NULL, "Kranbruecke", 5, 3.4, s, 0, 37, 0, c(240, 174, 48), M.Metal)
		for i = -2, 2 do kasten(NULL, "Kranstreifen", 5.2, 3.5, 4, 0, 37, i * s * 0.2, c(44, 46, 54), M.Metal) end
		kasten(NULL, "Laufkatze", 7, 2.4, 7, 0, 34.4, 0, c(80, 90, 108), M.Metal)
		walze(NULL, "Kranseil", 7, 0.4, 0, 30, 0, c(60, 64, 74), M.Metal)
		kasten(NULL, "Kranlast", 9, 3, 3, 0, 25.4, 0, c(176, 104, 62), M.CorrodedMetal)
		kasten(NULL, "Kranlicht", 0.5, 0.4, s * 0.9, 2.4, 35.1, 0, c(255, 206, 120), M.Neon)
	end,
	-- Hologramm-Kugel
	neon = function(_H)
		for r = 0, 1 do
			for i = 1, 10 do
				local w = i / 10 * PI * 2
				kasten(CFrame.new(0, 34, 0) * CFrame.Angles(0.35 - r * 0.8, 0, 0.2 + r * 0.3) * CFrame.Angles(0, w, 0), "Hologrammring", 0.5, 0.5, 6.4, 10 + r * 2, 0, 0, if r == 0 then PINK else CYAN, M.Neon)
			end
		end
		local k = kugel(NULL, "Hologrammkern", 11, 0, 34, 0, c(150, 110, 255), M.SmoothPlastic)
		k.Transparency = 0.35
		for i = -1, 1 do kasten(NULL, "Hologrammband", 11.4 - math.abs(i) * 1.6, 0.3, 11.4 - math.abs(i) * 1.6, 0, 34 + i * 3, 0, c(190, 170, 255), M.SmoothPlastic, nil, PI / 4 * i) end
	end,
	-- Tor, auf dem der Wächter hockt: ein gehörnter Dämonenschädel aus Bronze. Er ist so dick, dass er nach beiden Seiten starrt
	temple = function(H)
		local s = H + 24
		for _, t in { -1, 1 } do
			walze(NULL, "Torsaeule", 40, 8, 0, 19, t * s / 2, c(214, 198, 156), M.Limestone)
			kasten(NULL, "Torkapitell", 11, 3, 11, 0, 39.5, t * s / 2, c(196, 178, 134), M.Sandstone)
		end
		kasten(NULL, "Torbalken", 8, 4.6, s + 14, 0, 43, 0, c(206, 190, 148), M.Sandstone)
		kasten(NULL, "Torfries", 8.4, 1, s + 14, 0, 43, 0, c(178, 94, 60), M.Slate)
		local k = CFrame.new(0, 53.6, 0) * CFrame.Angles(0, PI / 2, 0)
		local bronze, tief, hell, bein = c(176, 126, 58), c(62, 44, 32), c(214, 164, 82), c(238, 226, 192)
		kasten(k, "Torwaechter", 9.4, 7, 4, 0, 1.7, 0, bronze, M.Metal)
		kasten(k, "Torwaechter", 6.2, 6.4, 4, 0, -5, 0, bronze:Lerp(tief, 0.25), M.Metal)
		kasten(k, "Waechternase", 1.5, 5.6, 5.4, 0, 0.6, 0, hell, M.Metal)
		kasten(k, "Waechterrachen", 5.8, 3.6, 4.4, 0, -4.7, 0, c(34, 24, 22), M.Slate)
		for _, q in { -1, 1 } do
			local aus = if q > 0 then 0 else PI
			eck(k, "Torwaechter", 3.8, q * 4.7, 5.2, 0, aus, 2.3, -q * 7.6, bronze, M.Metal)
			eck(k, "Torwaechter", 4.2, q * 3.1, -1.8, 0, aus, 3.2, -q * 6, hell, M.Metal)
			kasten(k, "Waechterhorn", 4.6, 2.4, 3, q * 5.5, 5.6, 0, bein:Lerp(tief, 0.35), M.Limestone, nil, nil, q * 0.5)
			eck(k, "Waechterhorn", 2.4, q * 8, 6, 0, PI / 2 - q * 0.12, 7.4, q * 2.2, bein, M.Limestone)
			kasten(k, "Waechterbraue", 5.5, 1.4, 5, q * 3, 2.6, 0, tief, M.Metal, nil, nil, q * 0.44)
			eck(k, "Waechterauge", 4.5, q * 1, 1, 0, if q > 0 then 0.44 else PI - 0.44, 4.4, -q * 1.8, c(120, 255, 140), M.Neon)
			eck(k, "Waechterzahn", 4.9, q * 3, -2.9, 0, -PI / 2, 2.6, -q * 1.5, bein, M.Limestone)
			eck(k, "Waechterzahn", 4.9, q * 3.1, -7, 0, PI / 2, 4, q * 1.5, bein, M.Limestone)
		end
		-- Efeu, der vom Balken herabhängt: fünf Teppiche, abwechselnd auf beiden Seiten
		for i = -2, 2 do
			local x, zz, lang = if i % 2 == 0 then 4.05 else -4.05, i * s * 0.16 + 6, 10 + (i % 2) * 5
			local n = i * 0.37 + 1
			local function wurf(): number -- feste Zahlenfolge: Das Tor sieht auf jeder Karte gleich aus
				n = (n * 7.31 + 0.137) % 1
				return n
			end
			N.efeu(CFrame.new(x, 45, zz) * CFrame.Angles(0, if x > 0 then PI / 2 else -PI / 2, 0), 30, 0, 7, lang, 8, EFEU.temple, 5, 2, wurf, "Hangefeu")
		end
	end,
	-- Verbindungsröhre mit Kapsel
	moon = function(H)
		local s = H + 22
		for _, t in { -1, 1 } do walze(NULL, "Roehrenturm", 34, 7, 0, 16, t * s / 2, c(206, 212, 224), M.Metal) end
		liegend(NULL, "Roehre", s, 5, 0, 32, 0, c(226, 230, 238), M.Metal, PI / 2)
		for _, x in { -2.5, 2.5 } do kasten(NULL, "Roehrenlicht", 0.3, 0.6, s * 0.92, x, 32, 0, c(79, 195, 255), M.Neon) end
		kugel(NULL, "Kapsel", 11, 0, 32, 0, c(232, 236, 244), M.Metal)
		liegend(NULL, "Kapselring", 2.2, 11.6, 0, 32, 0, c(236, 130, 48), M.Metal, PI / 2)
		for i = -2, 2 do liegend(NULL, "Roehrenring", 1, 5.8, 0, 32, i * s * 0.19, c(110, 120, 140), M.Metal, PI / 2) end
	end,
	-- Eisbogen
	ice = function(H)
		local s = H + 24
		for _, t in { -1, 1 } do
			kasten(NULL, "Eisbogen", 8, 32, 8, 0, 14, t * s / 2, c(150, 208, 242), M.Ice, t * -0.08)
			kasten(NULL, "Eisbogen", 7, 6, s * 0.4, 0, 35, t * s * 0.33, c(168, 218, 246), M.Ice, t * 0.24)
		end
		kasten(NULL, "Eisbogen", 7.4, 5.6, s * 0.36, 0, 40.4, 0, c(186, 226, 248), M.Ice)
		kasten(NULL, "Bogenschnee", 7.6, 1.2, s * 0.38, 0, 43.4, 0, SCHNEE, M.Snow)
		for i = -3, 3 do kasten(NULL, "Riesenzapfen", 1.3, 7 - math.abs(i), 1.3, (i % 2) * 2, 35 + math.abs(i) * 0.4, i * s * 0.048, c(214, 240, 252), M.Ice, nil, 0.6) end
	end,
	-- Sonnensegel
	desert = function(H)
		local s = H + 18
		for _, t in { -1, 1 } do
			for _, u in { -1, 1 } do walze(NULL, "Segelmast", 32, 1.4, u * 13, 15, t * s / 2, c(116, 78, 48), M.Wood) end
		end
		for i = 1, 5 do
			kasten(NULL, "Sonnensegel", 22 - (i % 2) * 5, 0.2, s / 5 - 2, 0, 27 + (i % 2) * 2, (i - 3) * s / 5, if i % 2 == 1 then c(214, 84, 54) else c(250, 230, 190), M.Leather, (i % 2 - 0.5) * 0.2, nil, (i - 3) * 0.05)
		end
		for _, u in { -1, 1 } do kasten(NULL, "Segelseil", 0.3, 0.3, s, u * 12, 30, 0, c(210, 176, 112), M.Carpet) end
	end,
	-- Schmelztiegel an Ketten
	lava = function(H)
		local s = H + 22
		for _, t in { -1, 1 } do
			kasten(NULL, "Kettenturm", 8, 44, 8, 0, 20, t * s / 2, c(84, 70, 70), M.Basalt)
			kasten(NULL, "Turmglut", 8.4, 1, 8.4, 0, 38, t * s / 2, GLUT, M.Neon)
			local lang = math.sqrt((s / 2 - 7) ^ 2 + 11 ^ 2)
			kasten(NULL, "Riesenkette", 1.2, 1.2, lang, 0, 35.4, t * (s / 4 + 2.5), c(134, 126, 128), M.Metal, t * -math.atan2(11, s / 2 - 7))
		end
		walze(NULL, "Riesentiegel", 9, 13, 0, 27, 0, c(96, 86, 88), M.Metal)
		walze(NULL, "Tiegelrand", 1.6, 14.6, 0, 31, 0, c(122, 112, 114), M.Metal)
		for i = 0, 5 do kasten(CFrame.Angles(0, i / 6 * PI * 2, 0), "Tiegelglut", 0.7, 6 - (i % 3), 0.4, 0, 28, 6.5, GLUT, M.Neon) end
	end,
	-- Portalkran mit Container am Haken
	port = function(H)
		local s = H + 22
		for _, t in { -1, 1 } do
			for _, u in { -1, 1 } do kasten(NULL, "Kranbein", 2.4, 40, 2.4, u * 8, 18.5, t * s / 2, c(232, 122, 44), M.Metal) end
			kasten(NULL, "Kranstrebe", 16, 1.6, 1.6, 0, 20, t * s / 2, c(232, 122, 44), M.Metal)
		end
		for _, u in { -1, 1 } do kasten(NULL, "Kranbalken", 2.4, 3.4, s + 20, u * 8, 40, 0, c(240, 136, 52), M.Metal) end
		kasten(NULL, "Laufkatze", 18, 2.6, 8, 0, 38, 0, c(70, 80, 98), M.Metal)
		for _, t in { -1, 1 } do walze(NULL, "Kranseil", 9, 0.35, 0, 32.4, t * 4, c(60, 64, 74), M.Metal) end
		kasten(NULL, "Hakencontainer", 5.6, 5.6, 16, 0, 25.4, 0, c(52, 124, 146), M.Metal)
		for i = -2, 2 do kasten(NULL, "Rippe", 5.9, 5.2, 0.6, 0, 25.4, i * 3, c(38, 96, 116), M.Metal) end
		kasten(NULL, "Krankabine", 4, 4, 4, 5, 34.8, 10, c(240, 236, 224), M.Metal)
	end,
	-- Großes Torii
	sakura = function(H)
		local s = H + 24
		for _, t in { -1, 1 } do
			walze(NULL, "Torii", 40, 5, 0, 19, t * s / 2, ROT_S, M.Wood)
			walze(NULL, "Toriifuss", 5, 6.4, 0, 2, t * s / 2, c(48, 44, 48), M.Slate)
			kasten(NULL, "Toriischwinge", 6.4, 2.6, 16, 0, 42.6, t * (s / 2 + 9), c(48, 44, 48), M.Wood, t * -0.16)
		end
		kasten(NULL, "Torii", 5, 3.4, s + 20, 0, 39, 0, ROT_S, M.Wood)
		kasten(NULL, "Toriidach", 6.4, 1.4, s + 6, 0, 41.4, 0, c(48, 44, 48), M.Wood)
		kasten(NULL, "Torii", 3.4, 3, s + 8, 0, 31, 0, ROT_S, M.Wood)
		kasten(NULL, "Toriitafel", 4, 6, 5, 0, 35.2, 0, c(236, 186, 74), M.Metal)
		liegend(NULL, "Strohseil", s * 0.5, 1.6, 0, 28.4, 0, c(226, 200, 138), M.Carpet, PI / 2)
		for i = -2, 2 do kasten(NULL, "Papierstreifen", 0.2, 3.4, 1.4, 0, 25.8, i * s * 0.1, c(252, 250, 244), M.Leather) end
	end,
	-- Deckenfels mit hängenden Kristallen
	cave = function(_H)
		-- Die Decke hat hier ein Loch: Darin hängt ein Felsbrocken, unten voller Kristalle. Verkeilte Quader (kein Netz): So passt die feste Hülle genau
		local fels = { c(150, 122, 188), c(128, 104, 164), c(140, 114, 178) }
		local function brocken(n: string, sx: number, sy: number, sz: number, x: number, y: number, zz: number, rx: number, ry: number, rz: number, i: number)
			kasten(CFrame.new(x, y, zz) * CFrame.Angles(rx, ry, rz), n, sx, sy, sz, 0, 0, 0, fels[i % 3 + 1], M.Rock)
		end
		brocken("Deckenfels", 25, 11, 22, 0, 50.5, 0, 0.08, 0.5, 0.06, 0)
		brocken("Deckenfels", 17, 9, 15, 1, 44.8, -0.5, 0.16, 1.3, -0.12, 1)
		for i = 0, 6 do
			local w = i / 7 * PI * 2
			brocken("Deckenfels", 17 - i % 3 * 2.4, 10 + i % 2 * 3, 14 + i % 3, math.cos(w) * 13.5, 50.4 + i % 3 * 1.3, math.sin(w) * 12, 0.36 * math.sin(i * 2.1), i * 0.7 - w, 0.36 * math.cos(i * 1.7), i)
		end
		for i = 0, 4 do -- Tropfsteine zwischen den Kristallen
			local w = i / 5 * PI * 2 + 0.35
			local x, zz, tief = math.cos(w) * 8, math.sin(w) * 7, i % 3 * 1.6
			brocken("Tropfstein", 4, 9, 4, x, 41 - tief, zz, 0.07, i * 0.9, 0.06, i)
			brocken("Tropfstein", 2.2, 7, 2.2, x * 0.98, 36 - tief, zz * 0.98, 0.05, i * 0.9 + 0.7, 0.04, i + 1)
		end
		for i = 0, 8 do
			local w = i / 9 * PI * 2
			local r = if i % 3 == 0 then 4 else 11
			kasten(CFrame.Angles(0, w, 0), "Haengekristall", 2.6 - (i % 3) * 0.5, 13 - (i % 3) * 3, 2.6 - (i % 3) * 0.5, r, 37 + (i % 3) * 2, 0, KRISTALL[i % 3 + 1], M.Neon, 0.12, 0.7, 0.16)
		end
	end,
	-- Luftschiff
	roof = function(_H)
		local b = CFrame.new(0, 44, 0) * CFrame.Angles(0, 0.5, 0)
		liegend(b, "Luftschiff", 22, 12, 0, 0, 0, c(244, 240, 230), M.Leather)
		for _, s in { -1, 1 } do kugel(b, "Luftschiff", 12, s * 11, 0, 0, if s == 1 then c(228, 96, 70) else c(244, 240, 230), M.Leather) end
		liegend(b, "Luftschiffband", 5, 12.3, 0, 0, 0, c(228, 96, 70), M.Leather)
		for i = 0, 3 do kasten(b * CFrame.Angles(i * PI / 2, 0, 0), "Leitwerk", 5, 5, 0.6, -14.5, 5.5, 0, c(58, 112, 98), M.Leather) end
		kasten(b, "Gondel", 8, 2.6, 3.4, 0, -7, 0, c(150, 104, 68), M.WoodPlanks)
		kasten(b, "Gondelfenster", 7, 0.8, 3.6, 0, -6.7, 0, c(255, 226, 150), M.Neon)
	end,
}

-- Wahrzeichen einer Seite: b steht hinter der Mauer, +X zeigt zum Spielfeld; f = Teamfarbe
local SEITE: { [string]: (b: CFrame, f: Color3) -> () } = {
	hall = function(b, f)
		for i = -1, 1 do
			local h = 46 - math.abs(i) * 10
			walze(b, "Fabrikschlot", h, 6, 0, h / 2 - 1, i * 12, c(150, 96, 80), M.Brick)
			walze(b, "Schlotring", 3, 6.5, 0, h - 5, i * 12, f, M.Metal)
		end
	end,
	neon = function(b, f)
		kasten(b, "Wolkenkratzer", 16, 70, 18, 0, 34, 0, c(56, 48, 98), M.Metal)
		for _, t in { -1, 1 } do kasten(b, "Turmkante", 0.8, 70, 0.8, 8, 34, t * 9, f, M.Neon) end
		kasten(b, "Grossbild", 0.6, 20, 14, 8.2, 44, 0, f:Lerp(c(26, 18, 52), 0.72), M.SmoothPlastic)
		for _, s in { -1, 1 } do kasten(b, "Bildkante", 0.9, 0.5, 14.6, 8.2, 44 + s * 10.2, 0, WEISS, M.Neon) end -- was darauf zu sehen ist, malt jeder Rechner selbst (client/Zierwerk.luau): die Bestie des Teams
	end,
	-- Kolossalkopf
	temple = function(b, f)
		kasten(b, "Kopfsockel", 20, 14, 24, 0, 6, 0, c(182, 166, 124), M.Sandstone)
		kasten(b, "Kolossalkopf", 14, 20, 14, 0, 23, 0, c(170, 162, 134), M.Slate)
		kasten(b, "Kolossalbraue", 2, 2, 14.4, 7, 28, 0, c(140, 132, 108), M.Slate)
		keil(b, "Kolossalnase", 3, 7, 3, 8, 23.5, 0, c(150, 142, 116), M.Slate, -PI / 2)
		kasten(b, "Kolossalmund", 1.4, 1.2, 7, 7, 17, 0, c(110, 102, 84), M.Slate)
		for _, t in { -1, 1 } do kasten(b, "Kolossalauge", 0.6, 1.6, 2.6, 7, 25.6, t * 3.6, f, M.Neon) end
		kasten(b, "Kopfschmuck", 15, 4, 17, 0, 34, 0, f:Lerp(c(190, 150, 80), 0.4), M.Sandstone)
		local v = b * CFrame.new(5, 0, 0) * CFrame.Angles(0, PI / 2, 0) -- von vorn gesehen
		for _, s in { -1, 1 } do
			eck(v, "Kolossalhorn", 5, s * 8.5, 33, 0, PI / 2 - s * 0.3, 13, s * 5, c(232, 220, 186), M.Limestone)
			eck(v, "Kolossalzahn", 6, s * 3.4, 17.4, 0, PI / 2, 5, s * 1.8, c(236, 226, 196), M.Limestone)
		end
	end,
	-- Funkschüssel
	moon = function(b, f)
		walze(b, "Schuesselturm", 26, 7, 0, 12, 0, c(206, 212, 224), M.Metal)
		neu("Grossschuessel", Enum.PartType.Cylinder, Vector3.new(2, 30, 30), b * CFrame.new(2, 34, 0) * CFrame.Angles(0, 0, 0.5), c(232, 236, 244), M.Metal)
		neu("Schuesselrand", Enum.PartType.Cylinder, Vector3.new(1.4, 32, 32), b * CFrame.new(1.4, 33.7, 0) * CFrame.Angles(0, 0, 0.5), f, M.Metal)
		kasten(b, "Empfaenger", 12, 0.8, 0.8, 7.5, 37, 0, c(140, 150, 170), M.Metal, nil, nil, 0.5)
		kugel(b, "Empfaengerlicht", 2, 13, 40, 0, f, M.Neon)
	end,
	ice = function(b, f)
		for i = -1, 1 do kasten(b, "Eiszacke", 9, 50 - math.abs(i) * 16, 9, math.abs(i) * -4, 18 - math.abs(i) * 6, i * 11, c(160, 212, 244), M.Ice, i * 0.18, 0.7) end
		walze(b, "Leuchtfeuer", 3, 2.8, 0, 45, 0, f, M.Neon)
	end,
	-- Obelisk
	desert = function(b, f)
		kasten(b, "Obelisksockel", 14, 6, 14, 0, 2, 0, c(196, 144, 92), M.Sandstone)
		kasten(b, "Obelisk", 7, 38, 7, 0, 23, 0, c(228, 180, 122), M.Sandstone)
		kasten(b, "Obeliskband", 7.4, 4, 7.4, 0, 36, 0, f, M.Slate)
		keil(b, "Obeliskspitze", 7, 7, 3.5, 0, 45.4, -1.75, c(238, 184, 70), M.Metal)
		keil(b, "Obeliskspitze", 7, 7, 3.5, 0, 45.4, 1.75, c(238, 184, 70), M.Metal, PI)
	end,
	-- Feuerspeiender Kegel
	lava = function(b, f)
		for i = 0, 3 do walze(b, "Vulkankegel", 12, 44 - i * 10, 0, 5 + i * 11, 0, c(84 - i * 6, 68 - i * 5, 66 - i * 5), M.Basalt) end
		for i = -1, 1 do kasten(b, "Lavastrom", 1.6, 34, 1.6, 15, 22, i * 6, GLUT, M.Neon, nil, nil, 0.5) end
		walze(b, "Kraterlicht", 2, 14.6, 0, 43, 0, f, M.Metal)
	end,
	-- Leuchtturm
	port = function(b, f)
		for i = 0, 4 do walze(b, "Leuchtturm", 9, 11 - i, 0, 4 + i * 9, 0, if i % 2 == 0 then c(242, 240, 232) else f, M.Concrete) end
		walze(b, "Galerie", 1, 11, 0, 45, 0, c(52, 60, 74), M.Metal)
		walze(b, "Leuchtfeuer", 5, 3, 0, 48, 0, c(255, 230, 140), M.Neon)
		walze(b, "Turmdach", 2, 8, 0, 51.4, 0, f, M.Metal)
	end,
	-- Pagode mit Dächern in der Teamfarbe
	sakura = function(b, f)
		for i = 0, 4 do
			local g = 17 - i * 2.2
			kasten(b, "Pagode", g, 6, g, 0, 3 + i * 8, 0, PUTZ_S, M.Plaster)
			kasten(b, "Pagodenbalken", g + 0.6, 0.8, g + 0.6, 0, 5.4 + i * 8, 0, HOLZ_S, M.Wood)
			kasten(b, "Pagodendach", g + 9, 1, g + 9, 0, 6.6 + i * 8, 0, f:Lerp(ZIEGEL_S, 0.25), M.Slate)
			kasten(b, "Pagodendach", g + 4, 1.4, g + 4, 0, 7.6 + i * 8, 0, f:Lerp(ZIEGEL_S, 0.5), M.Slate)
		end
		walze(b, "Pagodenspitze", 10, 0.9, 0, 45, 0, c(236, 186, 74), M.Metal)
	end,
	-- Riesenpilz mit Hut in der Teamfarbe
	cave = function(b, f)
		walze(b, "Riesenstiel", 34, 8, 0, 16, 0, c(226, 214, 200), M.SmoothPlastic)
		walze(b, "Riesenkrempe", 3, 32, 0, 33, 0, f:Lerp(WEISS, 0.15), M.SmoothPlastic)
		walze(b, "Riesenhut", 4, 26, 0, 36, 0, f, M.SmoothPlastic)
		walze(b, "Riesenhut", 4, 16, 0, 39.6, 0, f:Lerp(WEISS, 0.1), M.SmoothPlastic)
		for i = 0, 5 do kugel(b * CFrame.Angles(0, i / 6 * PI * 2, 0), "Pilzpunkt", 2.6, 13.4, 35, 0, c(255, 246, 220), M.Neon) end
	end,
	-- Wasserturm
	roof = function(b, f)
		for _, s in { -1, 1 } do
			for _, t in { -1, 1 } do kasten(b, "Turmbein", 1.4, 26, 1.4, s * 6, 12, t * 6, c(84, 92, 104), M.Metal) end
		end
		walze(b, "Wassertank", 15, 18, 0, 32, 0, c(166, 118, 78), M.WoodPlanks)
		walze(b, "Tankband", 4, 18.5, 0, 33, 0, f, M.Metal)
		walze(b, "Tankdach", 2, 20, 0, 40.4, 0, c(74, 106, 116), M.Slate)
		walze(b, "Tankdach", 2.4, 13, 0, 42.4, 0, c(74, 106, 116), M.Slate)
		walze(b, "Tankdach", 2.4, 6, 0, 44.6, 0, c(74, 106, 116), M.Slate)
	end,
}
SEITE.zmb = SEITE.hall

-- Karten, die sich eine Welt teilen, bekommen ein eigenes Wahrzeichen
local EIGEN: { [string]: (b: CFrame, f: Color3) -> () } = {
	-- Kühltürme
	Atomsiedlung = function(b, f)
		for _, t in { -1, 1 } do
			for i, d in { 26, 21, 19, 21 } do walze(b, "Kuehlturm", 11, d, 0, 4 + (i - 1) * 10.6, t * 16, c(222, 214, 200), M.Concrete) end
			walze(b, "Kuehlturmband", 3, 21.8, 0, 36, t * 16, f, M.Concrete)
			for i = 0, 1 do kugel(b, "Dampf", 16 + i * 6, i * -5, 46 + i * 11, t * 16, c(250, 246, 240), M.SmoothPlastic).Transparency = 0.3 end
		end
	end,
	-- Radarkuppel
	Polarstation = function(b, f)
		kasten(b, "Stationssockel", 22, 12, 26, 0, 5, 0, c(196, 74, 58), M.Metal)
		kasten(b, "Stationsband", 22.4, 2.4, 26.4, 0, 8, 0, f, M.Metal)
		kugel(b, "Radarkuppel", 24, 0, 18, 0, c(240, 246, 252), M.SmoothPlastic)
		walze(b, "Funkmast", 42, 1, -6, 20, 16, c(210, 90, 70), M.Metal)
		kugel(b, "Funklicht", 2, -6, 42, 16, c(255, 90, 70), M.Neon)
	end,
	-- Schrottberg mit Magnetkran
	Schrottplatz = function(b, f)
		for i = 0, 8 do
			kasten(b, "Schrott", 9 - i * 0.5, 5, 7, math.sin(i * 2.1) * (9 - i), 2 + i * 2.4, math.cos(i * 1.7) * (13 - i * 1.3), BUNT[i % 6 + 1]:Lerp(c(120, 90, 70), 0.45), M.CorrodedMetal, i * 0.3, i * 0.9, i * 0.2)
		end
		kasten(b, "Kranmast", 3, 52, 3, -4, 25, 0, f, M.Metal)
		kasten(b, "Kranausleger", 24, 2, 2, 6, 50, 0, f, M.Metal)
		walze(b, "Magnetseil", 14, 0.4, 14, 43, 0, c(60, 64, 74), M.Metal)
		walze(b, "Magnet", 2, 8, 14, 35.5, 0, c(80, 88, 104), M.Metal)
	end,
	-- Uhrturm
	["Großstadt"] = function(b, f)
		kasten(b, "Uhrturm", 14, 56, 14, 0, 27, 0, c(150, 118, 96), M.Brick)
		kasten(b, "Uhrturmkopf", 17, 14, 17, 0, 60, 0, c(196, 180, 150), M.Limestone)
		liegend(b, "Zifferblatt", 0.8, 11, 8.6, 60, 0, c(255, 244, 214), M.SmoothPlastic)
		kasten(b, "Zeiger", 0.6, 4.6, 0.7, 9.1, 62, 0, c(40, 40, 48), M.Metal)
		kasten(b, "Zeiger", 0.6, 0.7, 3.6, 9.1, 60, 1.6, c(40, 40, 48), M.Metal)
		sattel(b, "Uhrturmdach", 18, 12, 18, 67, f, M.Slate)
	end,
}

-- name: Name der Karte (für eigene Wahrzeichen); mitte = false lässt das Wahrzeichen über der Mitte weg (Raketenfeld)
function WD.wahrzeichen(W: number, H: number, name: string, mitte: boolean)
	local m = MITTE[welt]
	if m and mitte then m(H) end
	local s = EIGEN[name] or SEITE[welt] or SEITE.hall
	for i, sx in { -1, 1 } do
		s(CFrame.new(sx * (W / 2 + 30), 0, 0) * CFrame.Angles(0, if sx == 1 then PI else 0, 0), WD.TEAM[i])
	end
end

return WD
