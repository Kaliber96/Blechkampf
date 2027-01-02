--!strict
-- Natur (22.12.): gemeinsame Bausteine für alles Gewachsene und Verwitterte – Berge, Hügel, Bäume, Efeu, Gras, Steine, Risse.
-- Benutzt von Weltding.luau (im Spielfeld) und Horizont.luau (Landschaft hinter der Mauer).
-- Die Teile selbst sind Zierde: kein Stoß, keine Kugel, kein Schatten. Nichts davon bewegt sich oder kostet Rechenzeit je Bild.
-- Stämme, Kronen, Felsen und Kakteen im Spielfeld macht Huelle.luau danach fest; Gras, Blumen, Laub und einzelne Blätter bleiben durchlässig.
local Takt = require(game:GetService("ReplicatedStorage").Shared.Takt)
local Form = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Form"))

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
-- frisch aussehen wie gewollt, bekommen sie die hellere Farbe. „Fabric“ wird fast schwarz (2.1.2027 nachgemessen: ein Viertel der Farbe)
-- und darum im ganzen Spiel nicht benutzt: Stoff = Leather, grobes Gewebe und Fell = Carpet (Prüfung: tests/zeichen.sh).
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
	p.Color = N.farbe(farbe, mat)
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = ziel
	return p
end
local teil = N.teil

-- Fertige Form (Form.luau): Wolke, Fels, Blattschopf, Stachelgruppe, Kegel. Die Größe ist die der Form.
function N.form(name: string, art: Form.Art, size: Vector3, cf: CFrame, f: Color3, mat: Enum.Material?): Part
	local p = teil(name, nil, size, cf, f, mat or M.SmoothPlastic)
	Form.netz(p, art)
	return p
end
-- Zieht n Zufallszahlen, die hier niemand mehr braucht: So würfelt alles danach dasselbe wie bisher, und jede Karte bleibt, wie sie war
local function rest(z: Zufall, n: number)
	for _ = 1, n do z() end
end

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

-- Laubbaum: gebogener Stamm, eine große Krone aus einer Wolke, darum bis zu vier kleinere (oben heller, unten dunkler). laub: dunkel, hell
function N.laubbaum(x: number, zz: number, h: number, stamm: Color3, laub: { Color3 }, n: number, z: Zufall)
	local y0 = -1
	local wd = z() * PI * 2
	local knick = Vector3.new(x + math.cos(wd) * h * 0.07, y0 + h * 0.42, zz + math.sin(wd) * h * 0.07)
	local kopf = Vector3.new(x + math.cos(wd + 1) * h * 0.1, y0 + h * 0.72, zz + math.sin(wd + 1) * h * 0.1)
	stab("Stamm", Vector3.new(x, y0, zz), knick, h * 0.1, stamm, M.Wood)
	stab("Stamm", knick, kopf, h * 0.075, stamm, M.Wood)
	local function wolke(dx: number, dy: number, dz: number, breit: number, t: number, dreh: number)
		local g = breit * h
		N.form("Krone", "wolke", Vector3.new(g, g * 0.68, g * 0.86), CFrame.new(kopf + Vector3.new(dx, dy, dz) * h) * CFrame.Angles(0, dreh, 0), laub[1]:Lerp(laub[2], t))
	end
	wolke(0, 0.05, 0, 0.68, 0.22, wd)
	for i = 1, n do
		local a, b, k, d, e = z(), z(), z(), z(), z()
		if i <= 4 then
			local w = wd + i / math.min(n, 4) * PI * 2 + (a - 0.5) * 0.7
			local oben = i % 2 == 0
			local r = (if oben then 0.1 else 0.25) * (0.8 + k * 0.4)
			wolke(math.cos(w) * r, if oben then 0.2 + d * 0.08 else d * 0.12 - 0.05, math.sin(w) * r, (if oben then 0.38 else 0.42) * (0.88 + b * 0.28), if oben then 0.65 + e * 0.35 else 0.1 + e * 0.4, w + a * 3)
			if i == 1 then stab("Ast", knick, kopf + Vector3.new(math.cos(w) * r, 0, math.sin(w) * r) * h, h * 0.035, stamm, M.Wood) end
		end
	end
end

-- Tanne: vier Kegel, die nach oben schmaler und heller werden, jeder leicht gekippt. schnee: Farbe der Schneehauben oder nil
function N.tanne(x: number, zz: number, h: number, stamm: Color3, nadel: { Color3 }, schnee: Color3?, z: Zufall)
	local y0 = -1
	stab("Stamm", Vector3.new(x, y0, zz), Vector3.new(x, y0 + h * 0.24, zz), h * 0.06, stamm, M.Wood)
	rest(z, 1)
	for i = 0, 3 do
		local a, b, k = z(), z(), z()
		local t = i / 3
		local breit, hoch = h * (0.45 - 0.25 * t) * (0.94 + a * 0.12), h * (0.4 - 0.11 * t)
		local unten = y0 + h * (0.12 + 0.59 * t)
		local g = CFrame.new(x, 0, zz) * CFrame.Angles((b - 0.5) * 0.05, i * 1.3, (a - 0.5) * 0.05)
		N.form("Tannenlage", "kegel", Vector3.new(breit, hoch, breit), g * CFrame.new(0, unten + hoch / 2, 0), nadel[1]:Lerp(nadel[2], t * 0.8 + k * 0.2))
		if schnee and i > 0 then
			local s = 0.5 + 0.12 * t
			N.form("Tannenschnee", "kegel", Vector3.new(breit * s * 1.04, hoch * s, breit * s * 1.04), g * CFrame.new(0, unten + hoch * (1.03 - s / 2), 0), schnee)
		end
	end
end

-- Palme: geschwungener Stamm aus zwei Stücken, zwei Blattschöpfe übereinander (der obere kleiner und heller), Kokosnüsse
function N.palme(x: number, zz: number, h: number, wedel: number, stamm: Color3, blatt: { Color3 }, z: Zufall)
	local y0 = -1
	local wd = z() * PI * 2
	local dx, dz = math.cos(wd), math.sin(wd)
	local mitte = Vector3.new(x + dx * h * 0.05, y0 + h * 0.5, zz + dz * h * 0.05)
	local kopf = Vector3.new(x + dx * h * 0.17, y0 + h, zz + dz * h * 0.17)
	stab("Palmstamm", Vector3.new(x, y0, zz), mitte, h * 0.065, stamm, M.Wood)
	stab("Palmstamm", mitte, kopf, h * 0.05, dunkler(stamm, 0.08), M.Wood)
	local a, b, k = z(), z(), z()
	rest(z, wedel * 5 - 3)
	local g = h * (0.78 + k * 0.12)
	local o = CFrame.new(kopf) * CFrame.Angles((a - 0.5) * 0.24, wd, (b - 0.5) * 0.24)
	N.form("Palmwedel", "blatt", Vector3.new(g, g * 0.36, g), o * CFrame.new(0, -g * 0.1, 0), blatt[1]:Lerp(blatt[2], 0.15))
	N.form("Palmwedel", "blatt", Vector3.new(g * 0.66, g * 0.32, g * 0.66), o * CFrame.new(0, -g * 0.01, 0) * CFrame.Angles(0, 0.5, 0), blatt[1]:Lerp(blatt[2], 0.85))
	for i = 0, 1 do kugel("Kokosnuss", h * 0.055, kopf + Vector3.new(math.cos(wd + i * 2) * h * 0.04, -h * 0.04, math.sin(wd + i * 2) * h * 0.04), c(104, 72, 44), M.Wood) end
end

-- Dornbaum der Trockensteppe (Raketenfeld): kurzer Stamm, dünne Äste, versetzte Laubbüschel in matten Grüntönen. Würfelt aus z genau so oft wie N.palme mit sechs
-- Wedeln, damit alles danach stehen bleibt, und braucht genau so viele Teile (sechs)
function N.dornbaum(x: number, zz: number, h: number, stamm: Color3, laub: { Color3 }, z: Zufall)
	local wd = z() * PI * 2
	rest(z, 30)
	local saat = math.floor(math.abs(x) * 31 + math.abs(zz) * 17) + 1
	local function von(a: number, b: number): number -- eigener Zufall, für jeden Ort immer gleich
		saat = saat * 48271 % 2147483647
		return a + (b - a) * saat / 2147483647
	end
	local gabel = Vector3.new(x + math.cos(wd) * h * 0.05, h * 0.42, zz + math.sin(wd) * h * 0.05)
	for i = 0, 3 do
		local w = wd + i * 2.1 + von(-0.3, 0.3)
		local weit = h * (if i == 0 then 0.1 else von(0.2, 0.32))
		local ende = Vector3.new(gabel.X + math.cos(w) * weit, h * (if i == 0 then 0.93 else von(0.68, 0.86)), gabel.Z + math.sin(w) * weit)
		-- der Stamm läuft bis in das oberste Büschel durch, ein dünner Ast trägt das erste seitliche; die anderen hängen mit am obersten
		if i == 0 then stab("Stamm", Vector3.new(x, -1, zz), ende, h * 0.04, stamm, M.Wood) elseif i == 1 then stab("Ast", gabel, ende, h * 0.022, dunkler(stamm, 0.06), M.Wood) end
		local g = h * von(0.36, 0.5)
		N.form("Krone", "wolke", Vector3.new(g * 1.15, g * 0.5, g), CFrame.new(ende) * CFrame.Angles(von(-0.14, 0.14), w, von(-0.14, 0.14)), laub[i % #laub + 1])
	end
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

-- Grasbüschel: eine Gruppe spitzer Halme, dichte Büschel bekommen eine zweite daneben. Der Ring am Fuß der Form steckt im Boden.
local function buesch(name: string, x: number, zz: number, breit: number, hoch: number, w: number, kipp: number, f: Color3, mat: Enum.Material?)
	N.form(name, "stachel", Vector3.new(breit, hoch, breit), CFrame.new(x, hoch * 0.33 - 0.04, zz) * CFrame.Angles(0, w, 0) * CFrame.Angles(kipp, 0, 0), f, mat)
end
function N.gras(x: number, zz: number, h: number, n: number, farben: { Color3 }, z: Zufall)
	local w = z() * PI * 2
	local a, b = z(), z()
	rest(z, n * 4 - 2)
	buesch("Halm", x, zz, h * 1.05, h * (1.15 + a * 0.4), w, 0, farben[1]:Lerp(farben[2], b))
	if n >= 5 then buesch("Halm", x + math.cos(w) * h * 0.5, zz + math.sin(w) * h * 0.5, h * 0.7, h * (0.8 + b * 0.3), w + 1, 0.12, farben[1]:Lerp(farben[2], a)) end
end

-- Farn: ein Blattschopf dicht am Boden, darin ein kleinerer, hellerer
function N.farn(x: number, zz: number, r: number, n: number, farben: { Color3 }, z: Zufall)
	local w = z() * PI * 2
	local a = z()
	rest(z, n * 4 - 1)
	N.form("Farnwedel", "blatt", Vector3.new(r * 2, r * 0.8, r * 2), CFrame.new(x, r * 0.3, zz) * CFrame.Angles(0, w, 0), farben[1]:Lerp(farben[2], a * 0.4))
	N.form("Farnwedel", "blatt", Vector3.new(r * 1.2, r * 0.8, r * 1.2), CFrame.new(x, r * 0.46, zz) * CFrame.Angles(0, w + 0.5, 0), farben[1]:Lerp(farben[2], 0.6 + a * 0.4))
end

function N.blume(x: number, zz: number, h: number, bluete: Color3, z: Zufall)
	local a, b = z() - 0.5, z() - 0.5
	local kopf = Vector3.new(x + a * 0.24, h, zz + b * 0.24)
	stab("Stiel", Vector3.new(x, -0.02, zz), kopf, 0.07, c(96, 146, 70), M.Grass)
	local d = 0.46 + z() * 0.26
	N.form("Bluete", "kegel", Vector3.new(d, d * 0.42, d), CFrame.new(kopf) * CFrame.Angles(b * 0.9 + PI, a * 6, -a * 0.9), bluete) -- offener Kelch: ein Kegel auf der Spitze
end

-- Stein: schräg gedrehter Brocken, halb im Boden
function N.stein(x: number, zz: number, d: number, f: Color3, _m: Enum.Material, z: Zufall)
	N.form("Stein", "fels", Vector3.new(d, d * (0.6 + z() * 0.3), d * (0.74 + z() * 0.3)) * 1.12, CFrame.new(x, d * 0.14, zz) * CFrame.Angles(z() * 0.9 - 0.45, z() * PI, z() * 0.9 - 0.45), dunkler(f, z() * 0.18))
end

-- Einzelnes Blatt oder Blütenblatt am Boden: leicht verkantet, damit es nie bündig auf einer anderen Fläche liegt
function N.blatt(name: string, x: number, zz: number, f: Color3, z: Zufall)
	teil(name, nil, Vector3.new(0.4 + z() * 0.14, 0.05, 0.26), CFrame.new(x, 0.13, zz) * CFrame.Angles(0, z() * PI * 2, 0) * CFrame.Angles(z() * 0.2 + 0.1, 0, z() * 0.3 - 0.15), dunkler(f, z() * 0.16), M.LeafyGrass)
end

-- Splitter aus Eis, Kristall oder Obsidian: eine Gruppe spitzer Scherben, ab drei Scherben eine zweite, kleinere in der anderen Farbe daneben
function N.splitter(name: string, x: number, zz: number, h: number, n: number, farben: { Color3 }, m: Enum.Material, z: Zufall)
	local w = z() * PI * 2
	local a, b, k = z(), z(), z()
	rest(z, n * 3 - 3)
	local hh = h * (1.05 + a * 0.25)
	buesch(name, x, zz, hh * 0.62, hh, w, (b - 0.5) * 0.4, farben[1]:Lerp(farben[2], k * 0.25), m)
	if n >= 3 then
		local g = hh * (0.5 + k * 0.14)
		buesch(name, x + math.cos(w) * hh * 0.28, zz + math.sin(w) * hh * 0.28, g * 0.66, g, w + 0.6, 0.22, farben[1]:Lerp(farben[2], 0.45 + b * 0.3), m)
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

-- Wehe am Mauerfuß: Schnee als weicher, buckliger Haufen, Sand und Asche als flache Kuppe (die Form zeigt kein Muster, Sand sähe darauf nach Plastik aus)
function N.wehe(name: string, x: number, zz: number, hoehe: number, fuss: number, f: Color3, m: Enum.Material)
	if m == M.Snow then
		N.form(name, "wolke", Vector3.new(fuss * 2.16, hoehe * 1.9, fuss * 1.75), CFrame.new(x, hoehe * 0.05, zz) * CFrame.Angles(0, x * 1.7 + zz, 0), f)
	else
		N.huegel(name, x, zz, hoehe, fuss, 0, f, m)
	end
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
-- Ein Laubteppich, der von der Mauerkrone herunterwächst: flache Platten mit Laubmuster, jede anders gedreht und verschieden tief, so bekommt der Teppich
-- einen gezackten Rand wie echter Efeu. Oben groß (dort liegen zwei übereinander, dazu ein Blattschopf), nach unten kleiner und dunkler, am Ende einzelne
-- Ranken. Ragt höchstens 0,42 Studs heraus. Eine Platte hat 12 Dreiecke, ein Blattschopf 1.200 – darum davon nur einer je Teppich.
-- Gibt die Zahl der Teile zurück.
function N.efeu(b: CFrame, wand: number, u: number, breit: number, hoch: number, dick: number, farben: { Color3 }, polster: number, ranken: number, z: Zufall, name: string?): number
	local x, y = u, 0
	local n0 = name or "Efeu"
	local seite = if z() < 0.5 then 1 else -1
	-- so große Polster, dass die Kette von oben bis unten reicht
	local d = math.min(breit, wand * 0.71 + 0.4, hoch / (0.62 + 0.4 * (polster - 1) * 0.8))
	local n = 0
	for i = 1, polster do
		local g = d * (1 - (i - 1) / polster * 0.5) * (0.88 + z() * 0.24)
		if i == 1 then y = -g * 0.38 else
			y -= g * 0.5
			x += seite * g * (0.18 + z() * 0.22)
			seite = -seite
			if z() < 0.25 then seite = -seite end
		end
		x = math.clamp(x, math.min(0, g * 0.62 - 0.2 - wand / 2), math.max(0, wand / 2 + 0.2 - g * 0.62)) -- kaum über das Ende der Wand hinaus
		local hell = math.clamp(0.85 - i / polster * 0.6 + (z() - 0.5) * 0.5, 0, 1)
		local f = farben[1]:Lerp(farben[2], hell)
		local wurf = if g <= dick or not (i % 2 == 1 or i == polster) then z() else (g * 7.3) % 1
		local vor = 0.02 + ((i * 2) % 5) * 0.04 -- jede Platte in eigener Tiefe
		local dreh = 0.3 + (i % 3) * 0.45 + wurf * 0.2 -- nie waagerecht, nie senkrecht: Eine gerade Kante sähe nach Matte aus
		teil(n0, nil, Vector3.new(g * 0.92, g * 0.84, 0.3), b * CFrame.new(x, y, vor) * CFrame.Angles(0, 0, dreh), f, M.LeafyGrass)
		n += 1
		if i <= 2 then
			local k = math.min(g, 3.6) -- bleibt unter 3,2 Studs: So lässt „Niedrig“ diese zweite Lage weg
			teil(n0, nil, Vector3.new(k * 0.86, k * 0.78, 0.3), b * CFrame.new(x, y, vor - 0.02) * CFrame.Angles(0, 0, dreh + PI / 4 + 0.25), farben[1]:Lerp(farben[2], hell * 0.8), M.LeafyGrass)
			n += 1
		end
		if i == 2 and polster >= 4 then
			local r = math.min(g * 0.74, 3.1)
			N.form(n0, "blatt", Vector3.new(r, 0.5, r), b * CFrame.new(x + seite * g * 0.14, y + g * 0.1, 0.16) * CFrame.Angles(PI / 2, 0, 0) * CFrame.Angles(0, wurf * 6, 0), farben[1]:Lerp(farben[2], 0.75))
			n += 1
		end
	end
	for i = 1, ranken do
		local lang = hoch * (0.3 + z() * 0.3)
		local o = b * CFrame.new(math.clamp(u + (if i % 2 == 0 then 1 else -1) * d * (0.12 + z() * 0.26), -wand / 2 + 0.3, wand / 2 - 0.3), -d * 0.5 - lang / 2, 0.07)
		teil("Efeuranke", nil, Vector3.new(0.3, lang, 0.14), o * CFrame.Angles(0, 0, (z() - 0.5) * 0.2), dunkler(farben[1], 0.1), M.LeafyGrass)
	end
	return n + ranken
end

-- Efeu an einem runden Turm (Mitte b am Boden, Durchmesser d): Eine Laubzunge windet sich von y1 herunter bis y0. Die Platten sind so dick, dass
-- auch ihre Ränder noch an der Rundung anliegen
function N.efeuRund(b: CFrame, d: number, y0: number, y1: number, farben: { Color3 }, polster: number, z: Zufall)
	local w, y = z() * PI * 2, y1
	local gross = math.min((y1 - y0) / (0.4 * polster), d * 0.48) -- größere Platten stünden mit den Ecken von der Rundung ab
	local schritt = (y1 - y0 - gross * 0.5) / math.max(1, polster - 1)
	for i = 1, polster do
		local g = gross * (1 - (i - 1) / polster * 0.42) * (0.88 + z() * 0.24)
		local hell = math.clamp(0.85 - i / polster * 0.6 + (z() - 0.5) * 0.5, 0, 1)
		local vorn = 0.12 + ((i * 2) % 5) * 0.03 -- so weit steht die Platte vor
		local halb = math.min(g * 0.6, d * 0.45)
		local dick = vorn + 0.04 + d / 2 - math.sqrt(d * d / 4 - halb * halb)
		local o = b * CFrame.Angles(0, -w, 0) * CFrame.new(0, y - g * 0.3, 0) * CFrame.Angles(0, PI / 2, 0)
		local dreh = 0.3 + (i % 3) * 0.45
		teil("Efeu", nil, Vector3.new(g * 0.92, g * 0.86, dick), o * CFrame.new(0, 0, d / 2 + vorn - dick / 2) * CFrame.Angles(0, 0, dreh), farben[1]:Lerp(farben[2], hell), M.LeafyGrass)
		if i <= 2 and polster >= 4 then
			local k = math.min(g, 3.6)
			teil("Efeu", nil, Vector3.new(k * 0.86, k * 0.8, dick), o * CFrame.new(0, 0, d / 2 + vorn - 0.02 - dick / 2) * CFrame.Angles(0, 0, dreh + PI / 4 + 0.25), farben[1]:Lerp(farben[2], hell * 0.8), M.LeafyGrass)
			local r = math.min(g * 0.8, 3.1)
			if i == 1 then N.form("Efeu", "blatt", Vector3.new(r, 0.5, r), o * CFrame.new(0, -g * 0.08, d / 2 + 0.16) * CFrame.Angles(PI / 2, 0, 0) * CFrame.Angles(0, w * 3, 0), farben[1]:Lerp(farben[2], 0.75)) end
		end
		y -= schritt
		w += (0.1 + z() * 0.3) * (if z() < 0.75 then 1 else -1) * g / d * 2
	end
end

return N
