--!strict
-- Natur (22.12.): gemeinsame Bausteine für alles Gewachsene und Verwitterte – Berge, Hügel, Bäume, Efeu, Gras, Steine, Risse.
-- Benutzt von Weltding.luau (im Spielfeld) und Horizont.luau (Landschaft hinter der Mauer).
-- Alles ist reine Zierde: kein Stoß, keine Kugel, kein Schatten. Nichts davon bewegt sich oder kostet Rechenzeit je Bild.
local N = {}

local PI = math.pi
local M = Enum.Material
local c = Color3.fromRGB
local SCHWARZ, WEISS = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local WALZE, KUGEL, KEIL = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Wedge

type Zufall = () -> number

local function dunkler(f: Color3, t: number): Color3
	return f:Lerp(SCHWARZ, t)
end

local ziel: Instance = nil :: any
local ton = 0 -- Farbabweichung des Dings, das gerade gebaut wird (−0,07 … 0,07)

function N.beginn(o: Instance)
	ziel, ton = o, 0
end

-- Leichte Farbabweichung: Jedes Ding bekommt aus seinem Ort einen eigenen Ton (gleicher Ort = gleicher Ton), alle seine Teile denselben.
-- So sieht keine Kiste genau aus wie die nächste, und am einzelnen Ding entstehen keine Nähte. Ohne Ort: Abweichung aus.
function N.toenen(x: number?, z: number?)
	if not x or not z then
		ton = 0
		return
	end
	local h = math.sin(x * 12.9898 + z * 78.233) * 43758.5453
	ton = (h - math.floor(h) - 0.5) * 0.14
end
function N.abweichung(f: Color3): Color3
	return f:Lerp(if ton > 0 then WEISS else SCHWARZ, math.abs(ton))
end
-- Roblox-Muster färben mit: „LeafyGrass“ macht jede Farbe gut ein Drittel dunkler (in Studio an weißen Platten verglichen). Damit Blätter so
-- frisch aussehen wie gewollt, bekommen sie die hellere Farbe. „Fabric“ schluckt noch mehr und wird im ganzen Spiel nicht benutzt (Stoff = Leather,
-- grobes Gewebe und Fell = Carpet).
local LAUB_HELL = 1.6
function N.farbe(f: Color3, mat: Enum.Material): Color3
	if ton ~= 0 and mat ~= M.Neon then f = N.abweichung(f) end
	if mat ~= M.LeafyGrass then return f end
	return Color3.new(math.min(1, f.R * LAUB_HELL), math.min(1, f.G * LAUB_HELL), math.min(1, f.B * LAUB_HELL))
end
-- Mischfarbe zwischen zwei Tönen, für jedes Teil neu gewürfelt
function N.zwischen(a: Color3, b: Color3, z: Zufall): Color3
	return a:Lerp(b, z())
end

function N.teil(name: string, form: Enum.PartType?, size: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material): Part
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
	p.Color = N.farbe(farbe, mat)
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = ziel
	return p
end
local teil = N.teil

local function kugel(name: string, d: number, ort: Vector3, f: Color3, m: Enum.Material): Part
	return teil(name, KUGEL, Vector3.new(d, d, d), CFrame.new(ort), f, m)
end

-- Rundholz von a nach b (Stämme, Äste, Halme, Kabel)
local function stab(name: string, a: Vector3, b: Vector3, d: number, f: Color3, m: Enum.Material): Part
	local r = b - a
	local lang = r.Magnitude
	r = r / lang
	local q = if math.abs(r.Y) > 0.95 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
	local s = r:Cross(q).Unit
	local u = s:Cross(r)
	local o = (a + b) / 2
	return teil(name, WALZE, Vector3.new(lang, d, d), CFrame.new(o.X, o.Y, o.Z, r.X, u.X, s.X, r.Y, u.Y, s.Y, r.Z, u.Z, s.Z), f, m)
end
N.stab = stab

-- ---------------------------------------------------------------------------------------------------------
-- 1. Berge und Hügel
-- ---------------------------------------------------------------------------------------------------------

-- Beliebiges Dreieck aus zwei Keilen. Die Fläche liegt genau auf a, b, c; die Dicke verschwindet nach hinten (weg von der Kartenmitte).
function N.dreieck(name: string, a: Vector3, b: Vector3, k: Vector3, f: Color3, m: Enum.Material)
	local ab, ak, bk = b - a, k - a, k - b
	local l1, l2, l3 = ab:Dot(ab), ak:Dot(ak), bk:Dot(bk)
	-- längste Seite nach hinten sortieren: Die Höhe auf sie teilt das Dreieck in zwei rechtwinklige
	if l1 > l2 and l1 > l3 then
		k, a = a, k
	elseif l2 > l3 and l2 > l1 then
		a, b = b, a
	end
	ab, ak, bk = b - a, k - a, k - b
	local re = ak:Cross(ab).Unit
	local ho = bk:Cross(re).Unit
	local hi = bk.Unit
	local h = math.abs(ab:Dot(ho))
	local dick = 1
	local s = re * (dick / 2)
	if s.X * a.X + s.Z * a.Z < 0 then s = -s end
	local p, q = (a + b) / 2 + s, (a + k) / 2 + s
	teil(name, KEIL, Vector3.new(dick, h, math.abs(ab:Dot(hi))), CFrame.new(p.X, p.Y, p.Z, re.X, ho.X, hi.X, re.Y, ho.Y, hi.Y, re.Z, ho.Z, hi.Z), f, m)
	teil(name, KEIL, Vector3.new(dick, h, math.abs(ak:Dot(hi))), CFrame.new(q.X, q.Y, q.Z, -re.X, ho.X, -hi.X, -re.Y, ho.Y, -hi.Y, -re.Z, ho.Z, -hi.Z), f, m)
end

-- Berggipfel aus EINEM Quader, der auf der Ecke steht: Drei Grate laufen von der Spitze nach unten, jede Seite fängt das Licht anders.
-- steil: drei Zahlen – je größer, desto steiler fällt dieser Grat. Gibt die Drehung (für die Schneekappe) und die Fußpunkte zurück.
export type Gipfel = { ort: Vector3, lage: CFrame, mass: Vector3, fuss: { Vector3 } }
function N.gipfel(x: number, zz: number, hoehe: number, dreh: number, steil: { number }, boden: number): Gipfel
	local l = math.sqrt(steil[1] ^ 2 + steil[2] ^ 2 + steil[3] ^ 2)
	local u = Vector3.new(steil[1] / l, steil[2] / l, steil[3] / l)
	local p = u:Cross(Vector3.new(0, 0, 1)).Unit
	local q = u:Cross(p)
	local vx = p * math.cos(dreh) + q * math.sin(dreh)
	local vz = vx:Cross(u)
	-- so lang, dass jede Kante bis unter den Boden reicht
	local tief = hoehe * 1.12
	local mass = Vector3.new(tief / u.X, tief / u.Y, tief / u.Z)
	local ort = Vector3.new(x, boden + hoehe, zz)
	local lage = CFrame.new(0, 0, 0, vx.X, vx.Y, vx.Z, u.X, u.Y, u.Z, vz.X, vz.Y, vz.Z)
	local fuss = {}
	for i, v in { Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, 0, 1) } do
		fuss[i] = ort - lage * (v * (hoehe / (if i == 1 then u.X elseif i == 2 then u.Y else u.Z)))
	end
	return { ort = ort, lage = lage, mass = mass, fuss = fuss }
end
function N.gipfelBauen(name: string, g: Gipfel, f: Color3, m: Enum.Material, kappe: Color3?, anteil: number?)
	local mitte = g.ort - g.lage * (g.mass / 2)
	teil(name, nil, g.mass, CFrame.new(mitte) * g.lage, f, m)
	if kappe then
		local k = g.mass * (anteil or 0.42)
		local spitze = g.ort + g.lage * Vector3.new(0.5, 0.5, 0.5)
		teil(name .. "kappe", nil, k, CFrame.new(spitze - g.lage * (k / 2)) * g.lage, kappe, M.Snow)
	end
end

-- Sanfter Hügel oder Düne: eine große Kugel, von der nur die Kuppe aus dem Boden schaut
function N.huegel(name: string, x: number, zz: number, hoehe: number, fuss: number, boden: number, f: Color3, m: Enum.Material): Part
	local r = (fuss * fuss + hoehe * hoehe) / (2 * hoehe)
	return kugel(name, r * 2, Vector3.new(x, boden + hoehe - r, zz), f, m)
end

-- ---------------------------------------------------------------------------------------------------------
-- 2. Bäume
-- ---------------------------------------------------------------------------------------------------------

-- Laubbaum: gebogener Stamm, zwei Äste, Krone aus vielen Polstern (oben heller, unten dunkler). laub: dunkel, hell; n: Zahl der Polster
function N.laubbaum(x: number, zz: number, h: number, stamm: Color3, laub: { Color3 }, n: number, z: Zufall)
	local y0 = -1
	local wd = z() * PI * 2
	local knick = Vector3.new(x + math.cos(wd) * h * 0.07, y0 + h * 0.42, zz + math.sin(wd) * h * 0.07)
	local kopf = Vector3.new(x + math.cos(wd + 1) * h * 0.1, y0 + h * 0.72, zz + math.sin(wd + 1) * h * 0.1)
	stab("Stamm", Vector3.new(x, y0, zz), knick, h * 0.1, stamm, M.Wood)
	stab("Stamm", knick, kopf, h * 0.075, stamm, M.Wood)
	-- Das Laub-Muster von Roblox ist grün: rosa und weiße Blüten würden darin grau-lila. Sie bekommen das feine, helle Schnee-Muster.
	local blatt = if laub[1].G > laub[1].R then M.LeafyGrass else M.Snow
	kugel("Krone", h * 0.46, kopf + Vector3.new(0, h * 0.1, 0), laub[1]:Lerp(laub[2], 0.5), blatt)
	for i = 1, n do
		local w = wd + i / n * PI * 2 + (z() - 0.5) * 0.7
		local oben = i % 3 == 0
		local d = h * (if oben then 0.26 else 0.3) * (0.85 + z() * 0.35)
		local r = h * (if oben then 0.12 else 0.25) * (0.8 + z() * 0.4)
		local ort = kopf + Vector3.new(math.cos(w) * r, if oben then h * (0.24 + z() * 0.08) else h * (z() * 0.16 - 0.02), math.sin(w) * r)
		kugel("Krone", d, ort, laub[1]:Lerp(laub[2], if oben then 0.75 + z() * 0.25 else z() * 0.5), blatt)
		if i == 1 then stab("Ast", knick, ort, h * 0.035, stamm, M.Wood) end
	end
end

-- Tanne: Lagen aus Würfeln, die auf der Ecke stehen – die Äste hängen nach außen herunter, jede Lage ist anders gedreht.
-- schnee: Farbe der Schneehauben oder nil
local LAGEN = { { 0.52, 0.25 }, { 0.71, 0.2 }, { 0.87, 0.145 }, { 1, 0.085 } } -- Spitze der Lage, Halbmesser (Anteil der Höhe)
function N.tanne(x: number, zz: number, h: number, stamm: Color3, nadel: { Color3 }, schnee: Color3?, z: Zufall)
	local y0 = -1
	stab("Stamm", Vector3.new(x, y0, zz), Vector3.new(x, y0 + h * 0.3, zz), h * 0.06, stamm, M.Wood)
	local dreh = z() * PI
	for i, l in LAGEN do
		local ht = l[2] * h * 0.72
		local g = N.gipfel(x, zz, ht, dreh + i * 0.8, { 1 + z() * 0.25, 1, 1 + z() * 0.2 }, y0 + h * l[1] - ht)
		local s = g.mass / 1.12
		teil("Tannenlage", nil, s, CFrame.new(g.ort - g.lage * (s / 2)) * g.lage, nadel[1]:Lerp(nadel[2], z()), M.LeafyGrass)
		if schnee and i ~= 2 then
			local k = s * 0.55
			teil("Tannenschnee", nil, k, CFrame.new(g.ort + g.lage * Vector3.new(0.12, 0.12, 0.12) - g.lage * (k / 2)) * g.lage, schnee, M.Snow)
		end
	end
end

-- Palme: geschwungener Stamm aus zwei Stücken, Wedel erst hoch, dann hängend
function N.palme(x: number, zz: number, h: number, wedel: number, stamm: Color3, blatt: { Color3 }, z: Zufall)
	local y0 = -1
	local wd = z() * PI * 2
	local dx, dz = math.cos(wd), math.sin(wd)
	local mitte = Vector3.new(x + dx * h * 0.05, y0 + h * 0.5, zz + dz * h * 0.05)
	local kopf = Vector3.new(x + dx * h * 0.17, y0 + h, zz + dz * h * 0.17)
	stab("Palmstamm", Vector3.new(x, y0, zz), mitte, h * 0.065, stamm, M.Wood)
	stab("Palmstamm", mitte, kopf, h * 0.05, dunkler(stamm, 0.08), M.Wood)
	for i = 1, wedel do
		local w = wd + i / wedel * PI * 2 + (z() - 0.5) * 0.4
		local b = CFrame.new(kopf) * CFrame.Angles(0, w, 0)
		local lang = h * (0.2 + z() * 0.05)
		local f = N.zwischen(blatt[1], blatt[2], z)
		local steig, fall = 0.3 + z() * 0.25, 0.55 + z() * 0.35
		teil("Palmwedel", nil, Vector3.new(lang, 0.14, h * 0.075), b * CFrame.Angles(0, 0, steig) * CFrame.new(lang / 2, 0, 0), f, M.LeafyGrass)
		local ende = b * Vector3.new(math.cos(steig) * lang * 0.97, math.sin(steig) * lang * 0.97, 0)
		teil("Palmwedel", nil, Vector3.new(lang * 1.1, 0.12, h * 0.055), CFrame.new(ende) * CFrame.Angles(0, w, 0) * CFrame.Angles(0, 0, -fall) * CFrame.new(lang * 0.53, 0, 0), dunkler(f, 0.1), M.LeafyGrass)
	end
	kugel("Kokosnuss", h * 0.05, kopf + Vector3.new(0.4, -0.5, 0.3), c(104, 72, 44), M.Wood)
end

-- Kahler Baum: Stamm und drei Äste
function N.kahlbaum(x: number, zz: number, h: number, stamm: Color3, z: Zufall)
	local y0 = -1
	local wd = z() * PI * 2
	local knick = Vector3.new(x + math.cos(wd) * h * 0.08, y0 + h * 0.5, zz + math.sin(wd) * h * 0.08)
	stab("Stamm", Vector3.new(x, y0, zz), knick, h * 0.08, stamm, M.Wood)
	for i = 0, 2 do
		local w = wd + i * 2.1 + z() * 0.6
		local ende = knick + Vector3.new(math.cos(w) * h * (0.16 + z() * 0.12), h * (0.3 + z() * 0.2), math.sin(w) * h * (0.16 + z() * 0.12))
		stab("Ast", knick, ende, h * (0.05 - i * 0.008), dunkler(stamm, i * 0.06), M.Wood)
	end
end

-- ---------------------------------------------------------------------------------------------------------
-- 3. Kleines am Boden und an Mauern (b: Punkt am Boden oder an der Wand, y = 0 ist der Boden)
-- ---------------------------------------------------------------------------------------------------------

-- Grasbüschel: breite Halme (Keile), die von einem Punkt aus nach außen kippen; die äußeren liegen flacher
function N.gras(x: number, zz: number, h: number, n: number, farben: { Color3 }, z: Zufall)
	local w0 = z() * PI * 2
	for i = 1, n do
		local w = w0 + i / n * PI * 2 + (z() - 0.5) * 0.7
		local innen = i % 2 == 1
		local hh = h * (if innen then 0.85 + z() * 0.3 else 0.6 + z() * 0.25)
		teil("Halm", KEIL, Vector3.new(0.1, hh, 0.2 + h * 0.2), CFrame.new(x, -0.04, zz) * CFrame.Angles(0, w, 0) * CFrame.Angles(if innen then 0.12 + z() * 0.2 else 0.5 + z() * 0.3, 0, 0) * CFrame.new(0, hh / 2, 0.06), N.zwischen(farben[1], farben[2], z), M.Grass)
	end
end

-- Farn: Wedel im Kreis, erst hoch, dann überhängend
function N.farn(x: number, zz: number, r: number, n: number, farben: { Color3 }, z: Zufall)
	local w0 = z() * PI * 2
	for i = 1, n do
		local b = CFrame.new(x, 0.02, zz) * CFrame.Angles(0, w0 + i / n * PI * 2 + (z() - 0.5) * 0.5, 0)
		local lang = r * (0.8 + z() * 0.3)
		local steil = 0.55 + z() * 0.35
		teil("Farnwedel", nil, Vector3.new(lang, 0.06, r * 0.36), b * CFrame.Angles(0, 0, steil) * CFrame.new(lang / 2, 0, 0), N.zwischen(farben[1], farben[2], z), M.LeafyGrass)
	end
end

function N.blume(x: number, zz: number, h: number, bluete: Color3, z: Zufall)
	local kopf = Vector3.new(x + (z() - 0.5) * 0.24, h, zz + (z() - 0.5) * 0.24)
	stab("Stiel", Vector3.new(x, -0.02, zz), kopf, 0.06, c(96, 146, 70), M.Grass)
	kugel("Bluete", 0.22 + z() * 0.14, kopf, bluete, M.SmoothPlastic)
end

-- Stein: schräg gedrehter Brocken, halb im Boden
function N.stein(x: number, zz: number, d: number, f: Color3, m: Enum.Material, z: Zufall)
	teil("Stein", nil, Vector3.new(d, d * (0.55 + z() * 0.3), d * (0.7 + z() * 0.3)), CFrame.new(x, d * 0.12, zz) * CFrame.Angles(z() * 0.9 - 0.45, z() * PI, z() * 0.9 - 0.45), dunkler(f, z() * 0.18), m)
end

-- Einzelnes Blatt oder Blütenblatt am Boden: leicht verkantet, damit es nie bündig auf einer anderen Fläche liegt
function N.blatt(name: string, x: number, zz: number, f: Color3, z: Zufall)
	teil(name, nil, Vector3.new(0.4 + z() * 0.14, 0.05, 0.26), CFrame.new(x, 0.13, zz) * CFrame.Angles(0, z() * PI * 2, 0) * CFrame.Angles(z() * 0.2 + 0.1, 0, z() * 0.3 - 0.15), dunkler(f, z() * 0.16), M.LeafyGrass)
end

-- Splitter aus Eis, Kristall oder Obsidian: spitze Scherben, die aus einem Punkt schräg nach außen wachsen
function N.splitter(name: string, x: number, zz: number, h: number, n: number, farben: { Color3 }, m: Enum.Material, z: Zufall)
	local w0 = z() * PI * 2
	for i = 1, n do
		local hh = h * (1 - (i - 1) * 0.22) * (0.8 + z() * 0.3)
		local d = 0.24 + hh * 0.16
		teil(name, KEIL, Vector3.new(d, hh, d * 1.5), CFrame.new(x, -0.1, zz) * CFrame.Angles(0, w0 + i / n * PI * 2, 0) * CFrame.Angles(0.1 + z() * 0.35, 0, 0) * CFrame.new(0, hh / 2, d * 0.3), farben[1]:Lerp(farben[2], z() * 0.6), m)
	end
end

-- Kaktus mit zwei Armen (Arme liegen in der Richtung w)
function N.kaktus(x: number, zz: number, h: number, w: number, farben: { Color3 }, bluete: Color3, z: Zufall)
	local f = N.zwischen(farben[1], farben[2], z)
	local kopf = Vector3.new(x, h, zz)
	stab("Kaktus", Vector3.new(x, -0.05, zz), kopf, 0.56, f, M.Grass)
	kugel("Kaktuskopf", 0.56, kopf, f, M.Grass)
	for i, s in { 1, -1 } do
		if i == 2 and z() < 0.5 then break end
		local y = h * (0.34 + i * 0.12)
		local knie = Vector3.new(x + math.cos(w) * 0.62 * s, y, zz + math.sin(w) * 0.62 * s)
		local ende = knie + Vector3.new(0, h * (0.2 + z() * 0.2), 0)
		stab("Kaktusarm", Vector3.new(x, y, zz), knie, 0.34, f, M.Grass)
		stab("Kaktusarm", knie - Vector3.new(0, 0.17, 0), ende, 0.34, f, M.Grass)
		kugel("Kaktuskopf", 0.34, ende, f, M.Grass)
	end
	kugel("Kaktusbluete", 0.3, kopf + Vector3.new(0.1, 0.26, 0), bluete, M.SmoothPlastic)
end

-- Wehe am Mauerfuß (Schnee, Sand, Asche): flache Kuppe
function N.wehe(name: string, x: number, zz: number, hoehe: number, fuss: number, f: Color3, m: Enum.Material)
	N.huegel(name, x, zz, hoehe, fuss, 0, f, m)
end

-- Gezackte Linie flach auf dem Boden (Risse, Lavaadern, Kabel). y: Oberkante
function N.linie(name: string, x: number, zz: number, lang: number, glieder: number, breit: number, y: number, f: Color3, m: Enum.Material, z: Zufall)
	local w = z() * PI * 2
	local px, pz = x - math.cos(w) * lang / 2, zz - math.sin(w) * lang / 2
	local l = lang / glieder
	for i = 1, glieder do
		local ww = w + (if i % 2 == 0 then 1 else -1) * (0.25 + z() * 0.4)
		local qx, qz = px + math.cos(ww) * l, pz + math.sin(ww) * l
		-- alle Glieder gleich hoch: gleiche Farbe, darum flackert nichts
		teil(name, nil, Vector3.new(l + breit * 0.6, y + 0.02, breit * (1 - math.abs(i - (glieder + 1) / 2) / glieder * 0.9)), CFrame.new((px + qx) / 2, (y - 0.02) / 2, (pz + qz) / 2) * CFrame.Angles(0, -ww, 0), f, m)
		px, pz = qx, qz
	end
end

-- Efeu an einer Wand. b: Mitte der Wandseite an der Oberkante des Bewuchses, +Z zeigt heraus; wand: Länge der Seite, u: Stelle darauf;
-- breit, hoch: Maß des Bewuchses; dick: Stärke der Wand.
-- Ein Laubteppich, der von der Mauerkrone herunterwächst: runde und verdrehte eckige Polster überlappen sich wie Schuppen, oben groß,
-- nach unten kleiner und dunkler, am Ende einzelne Ranken. Ragt höchstens 0,4 Studs heraus. Gibt die Zahl der Teile zurück.
function N.efeu(b: CFrame, wand: number, u: number, breit: number, hoch: number, dick: number, farben: { Color3 }, polster: number, ranken: number, z: Zufall): number
	local x, y = u, 0
	local seite = if z() < 0.5 then 1 else -1
	-- so große Polster, dass die Kette von oben bis unten reicht
	local d = math.min(breit, wand, hoch / (0.62 + 0.4 * (polster - 1) * 0.8))
	for i = 1, polster do
		local g = d * (1 - (i - 1) / polster * 0.5) * (0.88 + z() * 0.24)
		if i == 1 then y = -g * 0.38 else
			y -= g * 0.5
			x += seite * g * (0.18 + z() * 0.22)
			seite = -seite
			if z() < 0.25 then seite = -seite end
		end
		x = math.clamp(x, math.min(0, g / 2 - wand / 2), math.max(0, wand / 2 - g / 2)) -- nie über das Ende der Wand hinaus
		local f = farben[1]:Lerp(farben[2], math.clamp(0.85 - i / polster * 0.6 + (z() - 0.5) * 0.5, 0, 1))
		if g <= dick then
			kugel("Efeu", g, (b * CFrame.new(x, y, 0.24 + z() * 0.14 - g / 2)).Position, f, M.LeafyGrass) -- steckt in der Wand: weiches Polster
		else
			local vor = 0.12 + ((i * 2) % 5) * 0.055 -- jedes Polster in eigener Tiefe
			if i % 2 == 1 or i == polster then
				teil("Efeu", WALZE, Vector3.new(vor, g, g), b * CFrame.new(x, y, vor / 2) * CFrame.Angles(0, PI / 2, 0), f, M.LeafyGrass)
			else
				teil("Efeu", nil, Vector3.new(g * 0.75, g * 0.75, vor), b * CFrame.new(x, y, vor / 2) * CFrame.Angles(0, 0, z() * PI), f, M.LeafyGrass)
			end
		end
	end
	for i = 1, ranken do
		local lang = hoch * (0.3 + z() * 0.3)
		local o = b * CFrame.new(math.clamp(u + (if i % 2 == 0 then 1 else -1) * d * (0.12 + z() * 0.26), -wand / 2 + 0.3, wand / 2 - 0.3), -d * 0.5 - lang / 2, 0.07)
		teil("Efeuranke", nil, Vector3.new(0.3, lang, 0.14), o * CFrame.Angles(0, 0, (z() - 0.5) * 0.2), dunkler(farben[1], 0.1), M.LeafyGrass)
	end
	return polster + ranken
end

-- Efeu an einem runden Turm (Mitte b am Boden, Durchmesser d): Eine Laubzunge windet sich von y1 herunter bis y0
function N.efeuRund(b: CFrame, d: number, y0: number, y1: number, farben: { Color3 }, polster: number, z: Zufall)
	local w, y = z() * PI * 2, y1
	local gross = math.min((y1 - y0) / (0.4 * polster), d * 0.66)
	local schritt = (y1 - y0 - gross * 0.5) / math.max(1, polster - 1)
	for i = 1, polster do
		local g = gross * (1 - (i - 1) / polster * 0.42) * (0.88 + z() * 0.24)
		local r = d / 2 + 0.34 - g / 2
		kugel("Efeu", g, (b * CFrame.new(math.cos(w) * r, y - g * 0.3, math.sin(w) * r)).Position, farben[1]:Lerp(farben[2], math.clamp(0.85 - i / polster * 0.6 + (z() - 0.5) * 0.5, 0, 1)), M.LeafyGrass)
		y -= schritt
		w += (0.1 + z() * 0.3) * (if z() < 0.75 then 1 else -1) * g / d * 2
	end
end

return N
