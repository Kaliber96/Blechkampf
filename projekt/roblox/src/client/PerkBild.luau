--!strict
-- Kleine 3D-Bilder für die Fähigkeiten (Klassik): Jede hat ihr eigenes Modell aus Grundformen – der Winzling ist ein winziger Roboter neben einer
-- großen Schraube, die Raketenstiefel haben Düsen mit Flammen. PB.bild(kasten, id) legt es in einen Kasten; große Bilder schwenken leicht hin und her.
-- Wunsch von Kaliber96: keine einfachen Zeichen (Kreuz, Pfeil, Herz, Stern, Zickzack-Blitz). Strom, Feuer und Tempo sind verästelte Entladungen,
-- Flammen und auslaufende Glutspuren.
-- Achsen: x nach rechts, y nach oben, z zum Betrachter. Jedes Modell passt etwa in einen Würfel von 4,6 Studs um den Nullpunkt.
local RunService = game:GetService("RunService")
local Buehne = require(script.Parent.Buehne)
local Leistung = require(script.Parent.Leistung)
local Raketenbild = require(script.Parent.Raketenbild)

local PB = {}
local C = Color3.fromRGB
local ROT, BLAU, GRUEN, AKZENT, CYAN, GOLD = C(232, 70, 58), C(62, 140, 238), C(84, 220, 104), C(255, 200, 60), C(60, 232, 255), C(226, 168, 58)
local STAHL, HELL, DUNKEL, SCHWARZ, WEISS = C(150, 162, 186), C(206, 216, 232), C(62, 71, 94), C(28, 31, 42), C(244, 247, 255)
local ORANGE, LILA, HOLZ = C(255, 134, 34), C(172, 96, 255), C(150, 98, 58)
local EIS, GLUT, RAUCH = C(168, 226, 255), C(255, 88, 34), C(70, 72, 86)
local NEON, METALL, GLATT = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.SmoothPlastic

export type Bau = { m: Model, q: any, k: any, z: any, w: any, zacke: any, stab: any, reif: any, bogen: any, riss: any, schweif: any, schaedel: any, robo: any, patrone: any, geschoss: any, flamme: any }

local function grad(x: number?, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0))
end
local function werkzeug(m: Model): Bau
	local t: any = { m = m }
	local function teil(klasse: string, form: Enum.PartType?, gr: Vector3, ort: CFrame, farbe: Color3, mat: Enum.Material?, durch: number?): any
		local p: any = Instance.new(klasse)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if form then p.Shape = form end
		p.Size, p.Color, p.Material, p.Transparency, p.CFrame = gr, farbe, mat or GLATT, durch or 0, ort
		p.Parent = m
		return p
	end
	-- q Quader, k Kugel, z Zylinder (achse „x“, „y“ oder „z“), w Keil; r = zusätzliche Drehung
	function t.q(a: number, b: number, c: number, x: number, y: number, z: number, farbe: Color3, mat: Enum.Material?, r: CFrame?, durch: number?)
		return teil("Part", Enum.PartType.Block, Vector3.new(a, b, c), CFrame.new(x, y, z) * (r or CFrame.new()), farbe, mat, durch)
	end
	function t.k(d: number, x: number, y: number, z: number, farbe: Color3, mat: Enum.Material?, durch: number?)
		return teil("Part", Enum.PartType.Ball, Vector3.new(d, d, d), CFrame.new(x, y, z), farbe, mat, durch)
	end
	function t.z(d: number, l: number, x: number, y: number, z: number, farbe: Color3, achse: string?, mat: Enum.Material?, r: CFrame?, durch: number?)
		local a = if achse == "x" then CFrame.new() elseif achse == "z" then grad(0, 90, 0) else grad(0, 0, 90)
		return teil("Part", Enum.PartType.Cylinder, Vector3.new(l, d, d), CFrame.new(x, y, z) * (r or CFrame.new()) * a, farbe, mat, durch)
	end
	function t.w(a: number, b: number, c: number, x: number, y: number, z: number, farbe: Color3, mat: Enum.Material?, r: CFrame?)
		return teil("WedgePart", nil, Vector3.new(a, b, c), CFrame.new(x, y, z) * (r or CFrame.new()), farbe, mat)
	end
	-- Zacke: spitzes Dreieck. Die Mitte der Grundseite sitzt auf (x, y, z), die Spitze zeigt nach „oben“ von r (Dornen, Splitter, Eis, Federn, Feuerzungen)
	function t.zacke(b: number, h: number, dick: number, x: number, y: number, z: number, farbe: Color3, mat: Enum.Material?, r: CFrame?, durch: number?)
		local o = CFrame.new(x, y, z) * (r or CFrame.new())
		for _, s in { -1, 1 } do teil("WedgePart", nil, Vector3.new(dick, h, b / 2), o * CFrame.new(b / 4 * s, h / 2, 0) * grad(0, -90 * s, 0), farbe, mat, durch) end
	end
	-- Stab von a nach b (rund = Walze)
	function t.stab(a: Vector3, b: Vector3, dick: number, farbe: Color3, mat: Enum.Material?, durch: number?, rund: boolean?)
		local d = b - a
		local lang = math.max(0.02, d.Magnitude)
		local ort = CFrame.new((a + b) / 2) * CFrame.Angles(0, -math.atan2(d.Z, d.X), 0) * CFrame.Angles(0, 0, math.asin(math.clamp(d.Y / lang, -1, 1)))
		return teil("Part", if rund then Enum.PartType.Cylinder else Enum.PartType.Block, Vector3.new(lang, dick, dick), ort, farbe, mat, durch)
	end
	-- Reif aus kleinen Klötzen in der Ebene von „ort“ (gekippt um 90 Grad um x liegt er flach): Druckwellen, Energieringe
	function t.reif(ort: CFrame, r: number, dick: number, farbe: Color3, durch: number?, zahl: number?)
		local n = zahl or 14
		for i = 1, n do
			local w = i / n * math.pi * 2
			teil("Part", Enum.PartType.Block, Vector3.new(dick, 2.12 * r * math.tan(math.pi / n), dick), ort * CFrame.Angles(0, 0, w) * CFrame.new(r, 0, 0), farbe, NEON, durch)
		end
	end
	-- Entladung von a nach b: weißer Kern in einer durchscheinenden Hülle, jedes Stück knickt anders, dünne Seitenäste enden im Nichts.
	-- saat = immer dasselbe Bild; hoch = wölbt sich so weit zur Seite
	function t.bogen(a: Vector3, b: Vector3, saat: number, dick: number, farbe: Color3, stuecke: number, aeste: number, hoch: number?)
		local s = saat * 7919 % 2147483647
		local function wurf(): number
			s = s * 16807 % 2147483647
			return s / 2147483647
		end
		local weg = b - a
		local lang = weg.Magnitude
		local quer = Vector3.new(-weg.Y, weg.X, 0) / math.max(0.01, lang)
		local function strecke(p: Vector3, q: Vector3, d: number)
			t.stab(p, q, d, WEISS, NEON)
			t.stab(p, q, d * 2.7, farbe, NEON, 0.62)
		end
		local alt = a
		for i = 1, stuecke do
			local wo = i / stuecke
			local neu = if i == stuecke then b else a + weg * (wo + (wurf() - 0.5) * 0.09) + quer * ((wurf() - 0.5) * lang * 0.3 + (hoch or 0) * 4 * wo * (1 - wo)) + Vector3.new(0, 0, (wurf() - 0.5) * 0.3)
			strecke(alt, neu, dick * (1 - 0.3 * wo))
			if i < stuecke and i <= aeste then
				local seite = if i % 2 == 0 then 1 else -1
				local hin = CFrame.Angles(0, 0, seite * (0.6 + 0.5 * wurf())) * (neu - alt).Unit
				local knick = neu + hin * lang * (0.13 + 0.06 * wurf())
				strecke(neu, knick, dick * 0.55)
				strecke(knick, knick + CFrame.Angles(0, 0, -seite * 0.7) * hin * lang * 0.12, dick * 0.34)
			end
			alt = neu
		end
	end
	-- Riss oder Schweißnaht: Zug aus Stücken durch die Punkte { x, y }, in der Tiefe z
	function t.riss(punkte: { { number } }, z: number, dick: number, farbe: Color3, mat: Enum.Material?)
		for i = 2, #punkte do t.stab(Vector3.new(punkte[i - 1][1], punkte[i - 1][2], z), Vector3.new(punkte[i][1], punkte[i][2], z), dick, farbe, mat or NEON) end
	end
	-- Glutspur: beginnt bei (x, y, z), läuft nach links (−x von r) aus, wird dabei schmaler und durchsichtig
	function t.schweif(x: number, y: number, z: number, l: number, dick: number, farbe: Color3, r: CFrame?)
		local o = CFrame.new(x, y, z) * (r or CFrame.new())
		for i, e in { { 1, 0.05 }, { 0.76, 0.35 }, { 0.5, 0.6 }, { 0.26, 0.8 } } do
			teil("Part", Enum.PartType.Block, Vector3.new(l / 4, dick * e[1], dick * e[1]), o * CFrame.new(-l / 4 * (i - 0.5), 0, 0), farbe, NEON, e[2])
		end
	end
	-- Blechschädel, schaut zum Betrachter: Schädeldach, Backen, Kiefer mit Schlitzen, schräge Augenhöhlen mit Glut darin
	function t.schaedel(x: number, y: number, z: number, g: number, farbe: Color3, augen: Color3, r: CFrame?)
		local o = CFrame.new(x, y, z) * (r or CFrame.new())
		local tief = farbe:Lerp(SCHWARZ, 0.86)
		local function an(b: number, h: number, d: number, px: number, py: number, pz: number, dreh: number, f: Color3, mat: Enum.Material?, form: Enum.PartType?)
			teil("Part", form or Enum.PartType.Block, Vector3.new(b, h, d) * g, o * CFrame.new(px * g, py * g, pz * g) * grad(0, 0, dreh), f, mat)
		end
		an(2.1, 2.1, 2.1, 0, 0.4, 0, 0, farbe, METALL, Enum.PartType.Ball)
		an(1.66, 0.84, 1.5, 0, -0.28, 0.14, 0, farbe, METALL)
		an(1.1, 0.66, 1.2, 0, -0.98, 0.24, 0, farbe:Lerp(SCHWARZ, 0.2), METALL)
		for _, s in { -1, 1 } do
			an(0.68, 0.5, 0.3, 0.42 * s, 0.08, 0.92, 17 * s, tief)
			an(0.44, 0.17, 0.3, 0.42 * s, 0.04, 0.98, 17 * s, augen, NEON)
			an(0.9, 0.19, 0.42, 0.44 * s, 0.42, 0.93, 17 * s, farbe:Lerp(WEISS, 0.35), METALL)
			an(0.16, 0.34, 0.2, 0.09 * s, -0.36, 0.84, 24 * s, tief)
		end
		for i = -2, 2 do an(0.08, 0.46, 0.12, i * 0.2, -0.96, 0.82, 0, tief) end
	end
	-- Patrone; ohne Drehung zeigt sie nach oben
	function t.patrone(x: number, y: number, z: number, g: number, spitze: Color3, r: CFrame?)
		local o = CFrame.new(x, y, z) * (r or CFrame.new())
		local function an(d: number, l: number, hoch: number, f: Color3) teil("Part", Enum.PartType.Cylinder, Vector3.new(l * g, d * g, d * g), o * CFrame.new(0, hoch * g, 0) * grad(0, 0, 90), f, METALL) end
		an(1.12, 0.2, -1, GOLD)
		an(1, 1.3, -0.3, AKZENT)
		an(0.86, 0.5, 0.55, spitze)
		teil("Part", Enum.PartType.Ball, Vector3.new(0.86, 0.86, 0.86) * g, o * CFrame.new(0, 0.8 * g, 0), spitze, METALL)
	end
	-- Geschoss ohne Hülse; ohne Drehung fliegt es nach rechts
	function t.geschoss(x: number, y: number, z: number, g: number, spitze: Color3, r: CFrame?)
		local o = CFrame.new(x, y, z) * (r or CFrame.new())
		local function an(d: number, l: number, hin: number, f: Color3) teil("Part", Enum.PartType.Cylinder, Vector3.new(l, d, d) * g, o * CFrame.new(hin * g, 0, 0), f, METALL) end
		an(0.9, 1.1, -0.35, GOLD)
		an(0.98, 0.16, -0.62, DUNKEL)
		an(0.98, 0.16, -0.2, DUNKEL)
		an(0.78, 0.5, 0.4, spitze)
		teil("Part", Enum.PartType.Ball, Vector3.new(0.78, 0.78, 0.78) * g, o * CFrame.new(0.65 * g, 0, 0), spitze, METALL)
	end
	-- Feuerzunge: drei Tropfen ineinander, außen rot und durchscheinend, innen gelb; ohne Drehung brennt sie nach unten (aus einer Düse)
	function t.flamme(x: number, y: number, z: number, g: number, r: CFrame?)
		local o = CFrame.new(x, y, z) * (r or CFrame.new())
		for i, e: any in { { 0.94, 1.4, ROT, 0.35 }, { 0.68, 1, ORANGE, 0 }, { 0.42, 0.62, AKZENT, 0 } } do
			local d, h = e[1] * g, e[2] * g
			local hier = o * CFrame.new(0, 0, 0.15 * i * g)
			teil("Part", Enum.PartType.Ball, Vector3.new(d, d, d), hier, e[3], NEON, e[4])
			for _, s in { -1, 1 } do teil("WedgePart", nil, Vector3.new(d * 0.6, h, d / 2), hier * grad(180, 0, 0) * CFrame.new(d / 4 * s, h / 2, 0) * grad(0, -90 * s, 0), e[3], NEON, e[4]) end
		end
	end
	-- Roboter: y = Boden. o.dick = breiter, o.zu = Augen zu, o.augen = Augenfarbe, o.arm = Winkel des rechten Arms (180 = hoch)
	function t.robo(x: number, y: number, z: number, g: number, farbe: Color3, o0: any?)
		local o = o0 or {}
		local b = if o.dick then 1.3 else 1
		local function p(gr: Vector3, ort: CFrame, f: Color3, mat: Enum.Material?, form: Enum.PartType?)
			teil("Part", form or Enum.PartType.Block, gr * g, CFrame.new(x, y, z) * CFrame.new(ort.Position * g) * ort.Rotation, f, mat)
		end
		local K, Y = Enum.PartType.Ball, Enum.PartType.Cylinder
		p(Vector3.new(2.3, 2.3, 2.3) * b, CFrame.new(0, 1.75 * b, 0), farbe, o.mat, K)
		p(Vector3.new(0.34, 2.4 * b, 2.4 * b), CFrame.new(0, 1.5 * b, 0) * grad(0, 0, 90), SCHWARZ, nil, Y)
		p(Vector3.new(0.3, 0.62 * b, 0.62 * b), CFrame.new(0, 1.95 * b, 1.06 * b) * grad(0, 90, 0), o.augen or CYAN, NEON, Y)
		local kopf = 2.95 * b
		p(Vector3.new(1.5, 1.5, 1.5), CFrame.new(0, kopf, 0), farbe:Lerp(SCHWARZ, 0.25), o.mat, K)
		p(Vector3.new(1.16, 0.56, 0.5), CFrame.new(0, kopf + 0.08, 0.5), SCHWARZ)
		for _, s in { -1, 1 } do
			p(if o.zu then Vector3.new(0.38, 0.09, 0.12) else Vector3.new(0.34, 0.34, 0.14), CFrame.new(0.28 * s, kopf + 0.08, 0.76), o.augen or CYAN, NEON)
			p(Vector3.new(0.72, 0.72, 0.72) * b, CFrame.new(1.28 * s * b, 2.1 * b, 0), farbe:Lerp(WEISS, 0.2), o.mat, K)
			local hoch = if s == 1 and o.arm then o.arm else 12
			local schulter = CFrame.new(1.38 * s * b, 2.05 * b, 0) * grad(0, 0, hoch * s)
			p(Vector3.new(0.46, 1.2, 0.46) * b, schulter * CFrame.new(0, -0.62 * b, 0), DUNKEL)
			p(Vector3.new(0.66, 0.66, 0.66) * b, schulter * CFrame.new(0, -1.25 * b, 0), farbe, o.mat, K)
			p(Vector3.new(0.5 * b, 0.7, 0.5 * b), CFrame.new(0.58 * s * b, 0.5, 0), DUNKEL)
			p(Vector3.new(0.86 * b, 0.42, 1.2 * b), CFrame.new(0.6 * s * b, 0.2, 0.2), farbe:Lerp(SCHWARZ, 0.15), o.mat)
		end
		p(Vector3.new(0.1, 0.6, 0.1), CFrame.new(0.3, kopf + 0.95, 0), STAHL)
		p(Vector3.new(0.26, 0.26, 0.26), CFrame.new(0.3, kopf + 1.3, 0), o.augen or CYAN, NEON, K)
	end
	return t
end

-- Ring aus kleinen Klötzen in der Bildebene; von/bis in Grad
local function ring(t: Bau, r: number, von: number, bis: number, dick: number, farbe: Color3, z: number?)
	local n = math.max(3, math.floor((bis - von) / 24))
	for i = 0, n do
		local w = math.rad(von + (bis - von) * i / n)
		t.q(dick, r * math.rad((bis - von) / n) * 1.12, 0.3, math.cos(w) * r, math.sin(w) * r, z or 0, farbe, NEON, CFrame.Angles(0, 0, w))
	end
end
local function magazin(t: Bau, x: number, y: number, g: number)
	t.q(1.5 * g, 2.5 * g, 1.1 * g, x, y - 0.3 * g, 0, DUNKEL, METALL, grad(0, 0, 6))
	t.q(1.7 * g, 0.3 * g, 1.3 * g, x + 0.14 * g, y - 1.6 * g, 0, ROT, nil, grad(0, 0, 6))
	for i = 0, 2 do t.q(1.1 * g, 0.16 * g, 0.1, x + 0.05 * i, y + (0.3 - 0.55 * i) * g, 0.58 * g, AKZENT, NEON, grad(0, 0, 6)) end
	t.patrone(x - 0.12 * g, y + 1.35 * g, 0.1, 0.62 * g, ORANGE, grad(0, 0, 90))
end
local function stiefel(t: Bau, x: number, z: number, farbe: Color3)
	t.z(1.15, 1.7, x, 0.75, z - 0.35, farbe, "y")
	t.z(1.35, 0.35, x, 1.65, z - 0.35, WEISS, "y")
	t.q(1.2, 0.8, 2, x, -0.35, z + 0.1, farbe)
	t.k(1.16, x, -0.32, z + 1, farbe)
	t.q(1.3, 0.24, 2.6, x, -0.82, z + 0.25, SCHWARZ)
	t.q(1.22, 0.2, 0.3, x, 0.35, z + 0.2, AKZENT, NEON)
end

-- ---------- Baukasten für große, kantige Bilder ----------
-- alles, was „bauen“ anlegt, wird um o verschoben und gedreht (und mit g vergrößert): so lässt sich ein Stück gerade bauen und dann schräg stellen
local function unter(t: Bau, o: CFrame, bauen: () -> (), g: number?)
	local vorher = #t.m:GetChildren()
	bauen()
	local mass = g or 1
	for i, c: any in t.m:GetChildren() do
		if i > vorher then
			local hier: CFrame = c.CFrame
			if mass ~= 1 then c.Size *= mass end
			c.CFrame = o * (CFrame.new(hier.Position * mass) * hier.Rotation)
		end
	end
end
-- Platte mit freiem Umriss: Punkte { x, y } reihum, vom ersten aus gefächert (jedes Dreieck = zwei Keile); z = Tiefe
local function platte(t: Bau, punkte: { { number } }, z: number, dick: number, farbe: Color3, mat: Enum.Material?, durch: number?)
	for i = 2, #punkte - 1 do
		local e = { Vector3.new(punkte[1][1], punkte[1][2], z), Vector3.new(punkte[i][1], punkte[i][2], z), Vector3.new(punkte[i + 1][1], punkte[i + 1][2], z) }
		local n = 1 -- gegenüber der längsten Seite liegt die Spitze
		for k = 2, 3 do
			if (e[k % 3 + 1] - e[(k + 1) % 3 + 1]).Magnitude > (e[n % 3 + 1] - e[(n + 1) % 3 + 1]).Magnitude then n = k end
		end
		local r, p, q = e[n], e[n % 3 + 1], e[(n + 1) % 3 + 1]
		local weg = (q - p).Unit
		local fuss = p + weg * (r - p):Dot(weg)
		local hoch = r - fuss
		for _, ende in { p, q } do
			local l = (fuss - ende).Magnitude
			if l > 0.02 and hoch.Magnitude > 0.02 then
				local hin, auf = (fuss - ende).Unit, hoch.Unit
				local k = t.w(dick, hoch.Magnitude, l, 0, 0, 0, farbe, mat)
				k.CFrame = CFrame.fromMatrix((ende + r) / 2, auf:Cross(hin), auf, hin)
				k.Transparency = durch or 0
			end
		end
	end
end
-- Klinge mit Grat: wie t.zacke, aber eine Hälfte hell und eine dunkel – das gibt auch in 46 Bildpunkten eine Kante
local function grat(t: Bau, b: number, h: number, dick: number, x: number, y: number, z: number, hell: Color3, dunkel: Color3, r: CFrame?, mat: Enum.Material?, durch: number?)
	local o = CFrame.new(x, y, z) * (r or CFrame.new())
	for _, s in { -1, 1 } do
		local k = t.w(dick, h, b / 2, 0, 0, 0, if s < 0 then hell else dunkel, mat or METALL)
		k.CFrame = o * CFrame.new(b / 4 * s, h / 2, 0) * grad(0, -90 * s, 0)
		k.Transparency = durch or 0
	end
end
-- Schein: Leuchten um eine Stelle, zwei durchscheinende Kugeln
local function schein(t: Bau, x: number, y: number, z: number, d: number, farbe: Color3)
	t.k(d, x, y, z, farbe, NEON, 0.84)
	t.k(d * 0.66, x, y, z, farbe, NEON, 0.68)
end
-- Funken: kurze Glutstriche im Kreis; ab/bis = Winkel in Grad, r = innen
local function funken(t: Bau, x: number, y: number, z: number, r: number, l: number, zahl: number, ab: number, bis: number, dick: number?)
	for i = 0, zahl - 1 do
		local v = CFrame.Angles(0, 0, math.rad(ab + (bis - ab) * i / math.max(1, zahl - 1) + 7 * (i % 3 - 1))) * Vector3.xAxis
		local a = Vector3.new(x, y, z) + v * r * (1 + 0.25 * (i % 2))
		t.stab(a, a + v * l * (0.6 + 0.4 * ((i * 2) % 3) / 2), dick or 0.12, if i % 3 == 0 then WEISS elseif i % 3 == 1 then AKZENT else ORANGE, NEON)
	end
end
-- Feuer: zerfranste Zungen, außen dunkelrot, innen weiß; ohne Drehung brennt es nach oben. b, h = Breite und Höhe
local BLUT = C(190, 28, 22)
local function feuer(t: Bau, x: number, y: number, z: number, b: number, h: number, r: CFrame?, kalt: boolean?)
	local f = if kalt then { C(30, 92, 236), C(44, 168, 255), CYAN, WEISS } else { BLUT, GLUT, ORANGE, C(255, 236, 150) }
	unter(t, CFrame.new(x, y, z) * (r or CFrame.new()), function()
		for _, e in { { -0.3, 0.62, 0.5, 17 }, { 0.32, 0.72, 0.5, -15 }, { 0, 1, 0.7, 0 } } do t.zacke(b * e[3], h * e[2], 0.16, b * e[1], 0, 0, f[1], NEON, grad(0, 0, e[4])) end
		for _, e in { { -0.17, 0.55, 0.42, 10 }, { 0.15, 0.74, 0.46, -5 } } do t.zacke(b * e[3], h * e[2], 0.16, b * e[1], 0, 0.14, f[2], NEON, grad(0, 0, e[4])) end
		t.zacke(b * 0.44, h * 0.54, 0.16, 0, 0, 0.28, f[3], NEON)
		t.zacke(b * 0.24, h * 0.34, 0.16, 0, 0, 0.42, f[4], NEON)
	end)
end
local TIEF, MESSING, NACHT = C(38, 44, 62), C(236, 176, 58), C(14, 16, 24)
local BLANK = C(232, 240, 252)
-- ---------- Die Modelle ----------
local M: { [string]: (Bau) -> () } = {}
PB.MODELLE = M
function M.hp(t) -- Panzerplatten: kantiger Brustpanzer, Dornen auf den Schultern, im Brustbein glüht der grüne Kern
	local HE, MI, DU = BLANK, C(158, 172, 202), C(98, 112, 146)
	platte(t, { { 0, 1.95 }, { -1.9, 2.05 }, { -2.3, 0.4 }, { -1.5, -1.6 }, { 0, -2.6 }, { 1.5, -1.6 }, { 2.3, 0.4 }, { 1.9, 2.05 } }, -0.35, 0.5, C(30, 36, 54))
	for _, s in { -1, 1 } do
		-- Brustplatte: oben hell, unten im Schatten, an der Fase eine Lichtkante
		platte(t, { { 0.1 * s, 1.8 }, { 1.85 * s, 1.9 }, { 2.15 * s, 0.6 }, { 0.6 * s, 0.6 } }, 0.05, 0.5, HE, METALL)
		platte(t, { { 0.6 * s, 0.6 }, { 2.15 * s, 0.6 }, { 1.75 * s, -0.55 }, { 0.1 * s, -0.75 } }, 0.05, 0.44, if s < 0 then MI else DU, METALL)
		t.q(1.45, 0.13, 0.3, 1.36 * s, 0.6, 0.22, GRUEN, NEON)
		-- Bauchringe
		for i = 0, 2 do
			t.q(1.62 - 0.36 * i, 0.44, 0.5, (0.84 - 0.18 * i) * s, -0.94 - 0.5 * i, 0.1 - 0.05 * i, if s < 0 then HE else MI, METALL, grad(-8, 0, 11 * s))
			t.q(0.34, 0.16, 0.1, (1.2 - 0.32 * i) * s, -0.87 - 0.5 * i, 0.4 - 0.05 * i, GRUEN, NEON, grad(-8, 0, 11 * s))
		end
		-- Schulter: Kugelpanzer mit Rand und Dornen
		t.k(1.5, 2.15 * s, 1.55, 0, C(255, 74, 58), METALL)
		t.z(1.62, 0.26, 2.12 * s, 1.36, 0.03, C(120, 22, 28), "y", METALL, grad(10, 0, -24 * s))
		grat(t, 0.66, 1.2, 0.5, 2.25 * s, 1.95, 0.05, HE, MI, grad(0, 0, -18 * s))
		grat(t, 0.52, 0.8, 0.45, 2.55 * s, 1.5, 0.2, HE, MI, grad(0, 0, -68 * s))
		for _, e in { { 1.72, 0.25 }, { 0.4, 1.5 } } do t.k(0.26, e[1] * s, e[2], 0.32, MESSING, METALL) end
	end
	-- Kern
	t.z(1.6, 0.44, 0, 0.62, 0.3, TIEF, "z", METALL)
	for i = 0, 5 do t.q(0.32, 0.42, 0.5, math.cos(i * 1.047) * 0.78, 0.62 + math.sin(i * 1.047) * 0.78, 0.36, MESSING, METALL, grad(0, 0, i * 60 + 90)) end
	t.z(1.16, 0.5, 0, 0.62, 0.34, GRUEN, "z", NEON)
	t.z(0.66, 0.56, 0, 0.62, 0.36, C(224, 255, 214), "z", NEON)
	grat(t, 0.95, 0.8, 0.4, 0, -2.25, 0.1, HE, DU, grad(0, 0, 180))
	for i = 0, 2 do t.q(0.09, 0.8 - 0.16 * i, 0.06, -1.36 + 0.24 * i, 1.32, 0.31, C(70, 80, 108), nil, grad(0, 0, -28)) end
end
function M.rate(t) -- Schnellfeuer: Drehrohrwaffe von vorn, sechs glühende Läufe, rundum schlägt das Mündungsfeuer heraus
	unter(t, CFrame.new(0, 0, 0) * grad(12, -14, 0), function()
		-- Feuerkranz hinter den Läufen: breite Zungen, dicht an dicht
		for i = 0, 9 do
			local r = grad(0, 0, i * 36 + 9)
			local p = r * Vector3.new(0, 1.5, 0)
			t.zacke(1.3, if i % 2 == 0 then 1.55 else 1.15, 0.2, p.X, p.Y, -0.1, if i % 2 == 0 then GLUT else C(214, 40, 26), NEON, r)
			t.zacke(0.8, if i % 2 == 0 then 1.1 else 0.85, 0.2, p.X, p.Y, 0.08, if i % 2 == 0 then AKZENT else ORANGE, NEON, r)
		end
		t.z(3.3, 0.5, 0, 0, 0.1, C(52, 60, 84), "z", METALL)
		t.z(2.9, 0.54, 0, 0, 0.16, C(128, 140, 170), "z", METALL)
		for i = 0, 5 do
			local w = math.rad(i * 60 + 30)
			local x, y = math.cos(w) * 1.12, math.sin(w) * 1.12
			t.z(1.02, 1.5, x, y, 0.9, C(150, 162, 192), "z", METALL)
			t.z(1.14, 0.36, x, y, 1.6, C(255, 122, 40), "z", NEON) -- glühende Mündung
			t.z(0.8, 0.42, x, y, 1.6, NACHT, "z")
			t.z(0.38, 0.46, x, y, 1.6, AKZENT, "z", NEON)
		end
		t.z(0.95, 1.5, 0, 0, 1.05, MESSING, "z", METALL)
		t.k(0.8, 0, 0, 1.8, BLANK, METALL)
		t.z(3, 0.2, 0, 0, 1.05, C(52, 60, 84), "z", METALL)
	end)
end
function M.dmg(t) -- Großkaliber: riesige Patrone mit Haifischmaul, daneben zum Vergleich eine gewöhnliche
	local HE, DU = C(255, 212, 100), C(178, 116, 34)
	unter(t, CFrame.new(0.35, -0.1, 0) * grad(0, 0, -13), function()
		t.z(3, 0.42, 0, -2.3, 0, HE, "y", METALL)
		t.z(2.4, 0.24, 0, -2, 0, C(110, 66, 20), "y", METALL)
		t.z(2.8, 1.5, 0, -1.2, 0, MESSING, "y", METALL)
		for _, y in { -1.7, -0.62 } do t.z(2.88, 0.15, 0, y, 0, HE, "y", METALL) end
		t.z(2.6, 0.2, 0, -0.38, 0, DU, "y", METALL)
		-- Geschoss: ineinandergesteckte Kugeln laufen spitz zu
		t.z(2.5, 0.7, 0, 0.02, 0, C(236, 52, 42), "y", METALL)
		for _, e in { { 2.5, 0.38 }, { 2.16, 0.86 }, { 1.72, 1.28 }, { 1.24, 1.66 } } do t.k(e[1], 0, e[2], 0, C(236, 52, 42), METALL) end
		t.k(0.92, 0, 1.92, 0, BLANK, METALL)
		-- Augen und Maul
		for _, s in { -1, 1 } do
			t.q(1.05, 0.5, 0.3, 0.56 * s, 0.86, 0.93, NACHT, nil, grad(-12, 24 * s, 24 * s))
			t.q(0.72, 0.24, 0.3, 0.56 * s, 0.83, 1.02, AKZENT, NEON, grad(-12, 24 * s, 24 * s))
		end
		t.q(1.95, 0.95, 0.3, 0, -0.22, 1.2, C(84, 6, 12))
		t.q(1.45, 0.24, 0.3, 0, -0.34, 1.26, GLUT, NEON)
		for i = -2, 2 do t.zacke(0.46, 0.58, 0.18, i * 0.4, 0.25, 1.4 - 0.06 * math.abs(i), WEISS, nil, grad(0, 0, 180)) end
		for i = -1, 2 do t.zacke(0.42, 0.46, 0.18, i * 0.4 - 0.2, -0.72, 1.4 - 0.05 * math.abs(i), WEISS) end
		t.q(0.2, 1.1, 0.1, -0.9, -1.2, 1.06, C(255, 240, 190), NEON)
		for i = 0, 1 do t.q(0.1, 0.7 - 0.2 * i, 0.08, 0.62 + 0.24 * i, -1.25, 1.27 - 0.08 * i, DU, nil, grad(0, 0, 24)) end
	end)
	t.patrone(-1.95, -1.65, 0.9, 0.82, ORANGE, grad(0, 0, 14))
	t.k(0.2, -2.12, -1.18, 1.28, WEISS, NEON)
	t.k(0.2, -1.8, -1.12, 1.28, WEISS, NEON)
end
function M.spd(t) -- Turbobeine: ein Raubtierbein aus Stahl im Sprung, an der Wade brennt die Turbine
	local HE, MI = C(120, 196, 255), C(36, 112, 240)
	-- das hintere Bein, dunkel
	platte(t, { { -0.9, 1.9 }, { 0.2, 1.7 }, { -0.95, -0.1 }, { -1.75, 0.3 } }, -0.95, 0.6, C(36, 52, 100), METALL)
	platte(t, { { -1.75, 0.3 }, { -1, -0.15 }, { -1.9, -1.5 }, { -2.5, -1.2 } }, -0.95, 0.5, C(50, 70, 126), METALL)
	-- Oberschenkel, Schienbein, Lauf: blaue Panzerung mit heller Oberseite und weißem Schienbein
	platte(t, { { -1.3, 2.35 }, { 0.6, 2.5 }, { 2.1, 0.95 }, { 1.05, 0.1 } }, 0, 0.95, MI, METALL)
	platte(t, { { -0.6, 2.2 }, { 0.6, 2.42 }, { 2, 0.98 }, { 1.62, 0.95 } }, 0.42, 0.34, HE, METALL)
	platte(t, { { 2, 0.7 }, { 1.05, -0.1 }, { -0.85, -1.05 }, { -0.3, -0.15 } }, 0.05, 0.8, BLANK, METALL)
	platte(t, { { 1.5, 0.28 }, { 1.05, -0.1 }, { -0.85, -1.05 }, { -0.55, -0.6 } }, 0.44, 0.2, STAHL, METALL)
	platte(t, { { -1, -0.45 }, { -0.1, -0.85 }, { 1.4, -1.95 }, { 0.6, -2.3 } }, 0, 0.7, MI, METALL)
	platte(t, { { -0.5, -0.55 }, { -0.1, -0.8 }, { 1.36, -1.95 }, { 0.95, -1.95 } }, 0.32, 0.24, HE, METALL)
	-- Gelenke
	for _, e in { { 1.55, 0.45, 1.35 }, { -0.55, -0.72, 1.1 } } do
		t.z(e[3], 1.2, e[1], e[2], 0, C(52, 60, 84), "z", METALL)
		t.z(e[3] * 0.66, 1.3, e[1], e[2], 0, CYAN, "z", NEON)
		t.z(e[3] * 0.34, 1.36, e[1], e[2], 0, WEISS, "z", NEON)
	end
	t.z(1.25, 1.1, -0.85, 1.85, 0.1, C(52, 60, 84), "z", METALL)
	t.z(0.8, 1.2, -0.85, 1.85, 0.1, MESSING, "z", METALL)
	-- Krallenfuß
	t.k(1, 1.05, -2.1, 0, C(52, 60, 84), METALL)
	for i = -1, 1 do grat(t, 0.72, 1.6, 0.44, 1.05, -2.12 - 0.06 * i, 0.44 * i, BLANK, STAHL, grad(0, -18 * i, -98)) end
	grat(t, 0.56, 0.95, 0.4, 0.95, -2.2, 0, BLANK, STAHL, grad(0, 0, 118))
	-- Turbine mit Flamme nach hinten
	unter(t, CFrame.new(-0.5, 0.6, 0.35) * grad(0, 0, 26), function()
		t.z(1.3, 1.2, 0, 0, 0, C(112, 126, 160), "x", METALL)
		t.z(1.46, 0.3, 0.45, 0, 0, MESSING, "x", METALL)
		t.z(1.5, 0.26, -0.6, 0, 0, C(52, 60, 84), "x", METALL)
		feuer(t, -0.7, 0, 0, 1.6, 2, grad(0, 0, 90), true)
	end)
end
function M.bspd(t) -- Hochdrucklauf: Die Nadel steht im Roten, aus der Mündung bricht der Druck
	unter(t, CFrame.new(0, -1, 0) * grad(0, 0, 9), function()
		t.z(1.5, 3.6, -0.75, 0, 0, C(96, 108, 138), "x", METALL)
		for i = 0, 4 do
			t.z(1.86, 0.3, -2.35 + i * 0.7, 0, 0, if i % 2 == 0 then MESSING else TIEF, "x", METALL)
			if i < 4 then t.z(1.58, 0.14, -2 + i * 0.7, 0, 0, CYAN, "x", NEON) end
		end
		t.z(1.95, 0.75, 0.95, 0, 0, C(200, 42, 38), "x", METALL)
		t.z(2.05, 0.2, 1.35, 0, 0, HELL, "x", METALL)
		t.z(1.3, 0.12, 1.42, 0, 0, WEISS, "x", NEON)
		-- Druckstrahl
		for i, e in { { 0, 1.55, 0.95 }, { 24, 1.25, 0.6 }, { -24, 1.25, 0.6 }, { 48, 0.95, 0.5 }, { -48, 0.95, 0.5 } } do
			t.zacke(e[3], e[2], 0.25, 1.42, 0.35 * math.sign(e[1]), 0, if i == 1 then CYAN else C(40, 146, 255), NEON, grad(0, 0, -90 + e[1]))
		end
		t.zacke(0.62, 1.05, 0.3, 1.42, 0, 0.25, WEISS, NEON, grad(0, 0, -90))
	end)
	-- Rohr hinauf zur Uhr
	t.z(0.62, 0.9, -0.55, 0.05, 0, MESSING, "y", METALL)
	t.z(0.9, 0.24, -0.55, -0.1, 0, TIEF, "y", METALL)
	unter(t, CFrame.new(-0.55, 1.15, 0.25), function()
		t.z(3, 0.5, 0, 0, 0, MESSING, "z", METALL)
		t.z(2.66, 0.56, 0, 0, 0, C(120, 72, 20), "z", METALL)
		t.z(2.46, 0.6, 0, 0, 0, C(236, 228, 204), "z", NEON)
		for i = 0, 7 do -- Skala, ab der Mitte rot
			local w = math.rad(205 - i * 33)
			t.q(0.42, if i > 4 then 0.4 else 0.13, 0.1, math.cos(w) * 0.94, math.sin(w) * 0.94, 0.3, if i > 4 then C(226, 30, 30) else NACHT, if i > 4 then NEON else nil, CFrame.Angles(0, 0, w))
		end
		t.zacke(0.34, 1.12, 0.1, 0, 0, 0.42, NACHT, nil, grad(0, 0, -84))
		t.zacke(0.2, 1, 0.1, 0, 0, 0.46, C(236, 34, 30), NEON, grad(0, 0, -84))
		t.z(0.46, 0.3, 0, 0, 0.42, TIEF, "z", METALL)
		-- gesprungenes Glas
		t.riss({ { 0.35, 0.35 }, { 0.62, 0.62 }, { 0.5, 0.95 }, { 0.8, 1.15 } }, 0.4, 0.06, C(120, 130, 150), GLATT)
		funken(t, 1.35, 0.2, 0.3, 0.25, 0.55, 5, -50, 60, 0.11)
	end)
end
function M.regen(t) -- Selbstreparatur: Eine stählerne Spinne schweißt den Riss im Panzer zu
	-- gewölbte Platte mit glühender Naht
	platte(t, { { -2.45, -0.55 }, { -2, -2.35 }, { 2.1, -2.5 }, { 2.5, -0.7 }, { 1.4, 0.15 }, { -1.5, 0.3 } }, -0.75, 0.5, C(88, 100, 134), METALL)
	platte(t, { { -2.1, -0.75 }, { -1.8, -2.05 }, { 1.85, -2.2 }, { 2.15, -0.85 } }, -0.48, 0.14, C(124, 138, 172), METALL)
	local naht = { { -2, -1.85 }, { -1.45, -1.45 }, { -1, -1.85 }, { -0.45, -1.4 }, { 0, -1.7 } }
	t.riss(naht, -0.36, 0.36, C(22, 150, 64), NEON)
	t.riss(naht, -0.24, 0.18, C(190, 255, 180), NEON)
	t.riss({ { 0, -1.7 }, { 0.6, -1.35 }, { 1.1, -1.8 }, { 1.9, -1.4 } }, -0.38, 0.24, NACHT, GLATT)
	-- Beine: Knie hoch, Spitzen auf der Platte
	for _, s in { -1, 1 } do
		for i, e in { { 1.2, 2.05, 2.45, 0.15 }, { 1.9, 1.35, 2.65, -1 }, { 1.5, 0.35, 1.75, -1.75 } } do
			local huefte, knie = Vector3.new(0.6 * s, 0.85 - 0.25 * i, 0.1 * i), Vector3.new(e[1] * s, e[2], 0.35 * i - 0.2)
			t.stab(huefte, knie, 0.4, C(128, 142, 176), METALL)
			t.k(0.54, knie.X, knie.Y, knie.Z, GRUEN, NEON)
			local weg = Vector3.new(e[3] * s, e[4], 0.3 * i - 0.2) - knie
			grat(t, 0.54, weg.Magnitude, 0.4, knie.X, knie.Y, knie.Z, BLANK, STAHL, grad(0, 0, math.deg(math.atan2(weg.Y, weg.X)) - 90))
		end
	end
	-- Leib und Kopf
	t.k(2.1, 0, 1.3, -0.55, C(84, 98, 134), METALL)
	for i = -1, 1 do t.q(0.22, 1.05, 0.3, i * 0.46, 1.75, 0.3, AKZENT, METALL, grad(-40, 0, -14 * i)) end
	t.k(1.9, 0, 0.4, 0.35, C(160, 174, 206), METALL)
	t.z(1.24, 0.3, 0, 0.46, 1.2, NACHT, "z", METALL)
	t.z(0.94, 0.36, 0, 0.46, 1.22, GRUEN, "z", NEON)
	t.k(0.5, 0, 0.46, 1.42, WEISS, NEON)
	for _, s in { -1, 1 } do t.q(0.6, 0.2, 0.3, 0.62 * s, 1.08, 1.02, C(52, 60, 84), METALL, grad(0, 0, 24 * s)) end
	-- Schweißdüse und Lichtbogen
	t.z(0.4, 0.7, 0, -0.55, 0.55, MESSING, "y", METALL, grad(20))
	grat(t, 0.38, 0.5, 0.3, 0, -0.8, 0.45, HELL, STAHL, grad(200))
	t.k(0.72, 0, -1.5, 0.15, WEISS, NEON)
	schein(t, 0, -1.5, 0.1, 1.7, C(120, 255, 170))
	funken(t, 0, -1.5, 0.3, 0.45, 0.8, 9, -40, 250, 0.13)
end
function M.knock(t) -- Rückstoß: Stahlfaust mit Dornen schlägt dem Betrachter entgegen, dahinter reißt die Luft auf
	for i = 0, 11 do
		local r = grad(0, 0, i * 30 + 6)
		local p = r * Vector3.new(0, 1.7, 0)
		t.zacke(1.05, if i % 3 == 0 then 1.35 elseif i % 3 == 1 then 0.8 else 1.1, 0.16, p.X, p.Y, -1.4, if i % 2 == 0 then ORANGE else GLUT, NEON, r)
	end
	t.z(4, 0.2, 0, 0, -1.5, C(190, 34, 26), "z", NEON)
	unter(t, CFrame.new(0, -0.05, 0) * grad(14, 8, -8), function()
		t.z(2.4, 1.2, 0, -0.1, -1, ROT, "z", METALL)
		t.q(3.3, 2.7, 1, 0, 0, -0.1, C(52, 60, 84), METALL)
		t.q(3.3, 0.3, 0.4, 0, 0.62, 0.72, C(196, 134, 40), METALL)
		for i = 0, 3 do
			local x = -1.29 + 0.86 * i
			local y = if i == 0 or i == 3 then -0.12 else 0.04 -- die mittleren Finger stehen vor
			t.q(0.76, 1, 1.2, x, 0.92 + y, 0.2, C(172, 186, 214), METALL, grad(-14)) -- Knöchel
			t.q(0.76, 1.3, 0.6, x, -0.18 + y, 0.8, BLANK, METALL)
			t.q(0.7, 0.62, 0.7, x, -1.1 + y, 0.55, C(120, 134, 168), METALL, grad(18))
			t.q(0.78, 0.14, 0.62, x, -0.42 + y, 0.82, ROT, METALL)
			-- Schlagring mit Dornen
			t.z(0.94, 0.3, x, 0.62 + y, 1.02, C(255, 200, 70), "z", METALL)
			t.z(0.5, 0.34, x, 0.62 + y, 1.04, C(120, 70, 20), "z", METALL)
			grat(t, 0.62, 1.3, 0.5, x, 0.95 + y, 1.1, WEISS, C(150, 164, 196), grad(-14, 0, 4 - 5 * (i - 1.5)))
		end
		-- Daumen quer davor
		t.q(1.9, 0.78, 0.7, -0.35, -0.92, 1.3, C(206, 218, 240), METALL, grad(0, 0, 12))
		t.k(0.92, 0.7, -0.68, 1.25, C(150, 164, 196), METALL)
		t.q(0.12, 0.6, 0.1, -0.35, -0.92, 1.68, C(70, 82, 112), nil, grad(0, 0, 12))
	end)
end
function M.mag(t) -- Großes Magazin: gebogener Stahlkasten, durch die Fenster glühen die Patronen
	local KA, RA = C(66, 78, 110), C(150, 164, 196)
	local x, y, w = -0.75, 1.15, 0
	for i = 1, 5 do
		unter(t, CFrame.new(x, y, 0) * grad(0, 0, w), function()
			t.q(2.45, 0.86, 1.5, 0, 0, 0, KA, METALL)
			t.q(2.62, 0.16, 1.62, 0, 0.4, 0, RA, METALL)
			for _, s in { -1, 1 } do t.q(0.24, 0.88, 1.6, 1.16 * s, 0, 0, if s < 0 then RA else C(104, 118, 150), METALL) end
			if i < 5 then
				t.q(1.85, 0.52, 0.2, 0, -0.04, 0.72, NACHT)
				t.z(0.42, 1.05, -0.32, -0.04, 0.78, C(255, 206, 84), "x", METALL)
				t.z(0.38, 0.42, 0.42, -0.04, 0.78, C(255, 92, 40), "x", NEON)
				t.k(0.38, 0.64, -0.04, 0.78, C(255, 92, 40), NEON)
			end
		end)
		w += 11
		x, y = x + math.sin(math.rad(w - 4)) * 0.84, y - math.cos(math.rad(w - 4)) * 0.84
	end
	-- Boden
	unter(t, CFrame.new(x - 0.06, y + 0.38, 0) * grad(0, 0, w - 7), function()
		t.q(2.95, 0.42, 1.85, 0, 0, 0, ROT, METALL)
		t.q(2.2, 0.14, 0.1, 0, 0, 0.95, AKZENT, NEON)
	end)
	-- Lippen und die obersten Patronen
	for _, s in { -1, 1 } do t.q(0.95, 0.5, 0.22, -0.75, 1.72, 0.62 * s, RA, METALL) end
	for i, e in { { -0.72, 2, 4, 0.98 }, { -0.35, 2.75, 16, 0.9 } } do t.patrone(e[1], e[2], 0.12 * (i - 1), e[4], if i == 1 then ROT else ORANGE, grad(0, 0, -90 + e[3])) end
end
function M.rel(t) -- Schnelllader: Sechs Patronen rasten auf einen Schlag in die Trommel, sie dreht sich noch
	-- Drall: Sicheln rundum
	for i = 0, 2 do
		for n = 0, 4 do
			local w = i * 120 + n * 15
			local r = grad(0, 0, w)
			local p = r * Vector3.new(0, 2.42 + 0.02 * n, 0)
			t.q(0.78, 0.16 + 0.1 * n, 0.2, p.X, p.Y, -0.2, if n > 2 then CYAN else C(32, 130, 236), NEON, r)
		end
		local r = grad(0, 0, i * 120 + 64)
		local p = r * Vector3.new(0, 2.44, 0)
		t.zacke(0.95, 0.7, 0.2, p.X, p.Y, -0.18, WEISS, NEON, r * grad(0, 0, 82))
	end
	unter(t, grad(10, -16, 14), function()
		t.z(4.3, 1.1, 0, 0, -0.3, C(120, 134, 168), "z", METALL)
		t.z(4.36, 0.3, 0, 0, 0.05, C(62, 72, 100), "z", METALL)
		t.z(4.05, 0.3, 0, 0, 0.2, C(186, 198, 224), "z", METALL)
		for i = 0, 5 do
			local w = math.rad(i * 60 + 90)
			local x, y = math.cos(w) * 1.3, math.sin(w) * 1.3
			t.z(1.34, 0.36, x, y, 0.2, NACHT, "z")
			-- die Patronen stecken bis zum Rand, Boden zum Betrachter
			t.z(1.02, 0.9, x, y, 0.4, C(202, 142, 44), "z", METALL)
			t.z(1.2, 0.24, x, y, 0.88, C(255, 208, 92), "z", METALL)
			t.z(0.56, 0.28, x, y, 0.9, C(140, 84, 24), "z", METALL)
			t.z(0.3, 0.32, x, y, 0.92, ORANGE, "z", NEON)
			-- Kerbe im Rand
			local u = math.rad(i * 60 + 60)
			t.z(0.72, 0.5, math.cos(u) * 2.16, math.sin(u) * 2.16, 0.18, C(40, 48, 70), "z", METALL)
		end
		t.z(1.2, 0.95, 0, 0, 0.5, ROT, "z", METALL)
		for i = 0, 2 do t.q(1.26, 0.2, 0.2, 0, 0, 1, C(120, 20, 26), METALL, grad(0, 0, i * 60)) end
		t.z(0.56, 1.14, 0, 0, 0.56, CYAN, "z", NEON)
	end)
end
function M.jump(t) -- Sprungfedern: gespannte Stahlfeder unter dem Stiefel, der Boden bricht auf
	local vor: Vector3? = nil
	for i = 0, 26 do
		local w = i / 26 * math.pi * 2 * 2.75 + 0.6
		local r = 1.3 - 0.12 * i / 26
		local p = Vector3.new(math.cos(w) * r, -1.9 + 1.95 * i / 26, math.sin(w) * r)
		if vor then
			t.stab(vor, p, 0.36, if math.sin(w - 0.2) > 0 then C(255, 214, 90) else C(172, 104, 24), METALL, nil, true)
		end
		vor = p
	end
	t.z(2.9, 0.3, 0, -2.1, 0, C(74, 86, 116), "y", METALL)
	t.z(2.75, 0.34, 0, 0.2, 0, C(74, 86, 116), "y", METALL)
	t.z(2.8, 0.14, 0, 0.34, 0, GRUEN, "y", NEON)
	-- Stiefel, schaut nach rechts vorn
	unter(t, CFrame.new(0, 0.2, 0) * grad(0, 24, 0), function()
		local HE, MI = C(112, 240, 128), C(44, 170, 74)
		t.q(3.1, 0.34, 1.5, 0.3, 0.42, 0, NACHT, METALL)
		platte(t, { { -1.2, 0.6 }, { 1.85, 0.6 }, { 1.7, 1.15 }, { 0.5, 1.6 }, { -1.2, 1.5 } }, 0, 1.4, MI, METALL)
		platte(t, { { 0.3, 1.1 }, { 1.85, 0.75 }, { 1.7, 1.2 }, { 0.5, 1.65 } }, 0, 1.5, BLANK, METALL)
		platte(t, { { -1.25, 1.4 }, { 0.5, 1.5 }, { 0.6, 2.7 }, { -1.35, 2.7 } }, 0, 1.3, HE, METALL)
		t.q(2.2, 0.36, 1.6, -0.38, 2.62, 0, C(56, 66, 94), METALL)
		for i = 0, 1 do t.q(1.75, 0.2, 1.5, -0.32, 1.72 + 0.42 * i, 0, AKZENT, METALL, grad(0, 0, 4)) end
		for i = 0, 3 do t.zacke(0.42, 0.3, 1.2, -0.85 + 0.75 * i, 0.3, 0, STAHL, METALL, grad(0, 0, 180)) end
		t.z(0.6, 1.5, -0.8, 1.05, 0, AKZENT, "z", METALL)
	end)
	-- Brocken und Druckwelle
	t.reif(CFrame.new(0, -2.2, 0) * grad(90, 0, 0), 2.25, 0.2, CYAN, 0, 14)
	for i, e in { { -2.1, -1.1, 0.6 }, { 2.15, -0.85, 0.55 }, { -2.3, 0.1, 0.42 }, { 2.35, 0.3, 0.36 } } do grat(t, e[3], e[3] * 1.4, e[3], e[1], e[2], 0.3, C(170, 184, 212), C(84, 96, 126), grad(20 * i, 40 * i, 50 * i)) end
end
function M.multi(t) -- Doppellauf: zwei schwarze Mündungen starren einen an, in der Tiefe glüht schon der Schuss
	unter(t, grad(6, -10, 0), function()
		for _, s in { -1, 1 } do
			local x = 1.18 * s
			t.z(2.2, 2.6, x, 0.55, -0.6, C(96, 110, 144), "z", METALL)
			t.z(2.42, 0.5, x, 0.55, 0.85, C(206, 218, 240), "z", METALL)
			t.z(2.5, 0.16, x, 0.55, 0.62, C(255, 120, 40), "z", NEON)
			t.z(1.86, 0.54, x, 0.55, 0.86, C(110, 124, 158), "z", METALL)
			t.z(1.62, 0.58, x, 0.55, 0.88, NACHT, "z")
			-- Züge im Lauf, dann die Glut
			for i = 0, 5 do
				local r = grad(0, 0, i * 60 + 12)
				local p = r * Vector3.new(0, 0.68, 0)
				t.q(0.2, 0.34, 0.1, x + p.X, 0.55 + p.Y, 1.18, C(78, 90, 120), METALL, r * grad(0, 0, 20))
			end
			t.z(1, 0.1, x, 0.55, 1.17, C(206, 40, 22), "z", NEON)
			t.z(0.72, 0.12, x, 0.55, 1.19, ORANGE, "z", NEON)
			t.z(0.36, 0.14, x, 0.55, 1.21, C(255, 244, 190), "z", NEON)
			t.k(0.3, 2.06 * s, 1.52, 0.8, MESSING, METALL)
		end
		-- Schiene mit Korn, darunter Vorderschaft und Bajonett
		t.q(0.62, 0.5, 2.6, 0, 1.4, -0.4, C(62, 72, 100), METALL)
		grat(t, 0.5, 0.62, 0.4, 0, 1.62, 0.7, ROT, C(150, 26, 26))
		t.q(3.5, 0.75, 2.2, 0, -0.78, -0.35, C(158, 88, 44), Enum.Material.Wood)
		for i = -3, 3 do t.q(0.16, 0.6, 0.1, i * 0.46, -0.8, 0.78, C(92, 48, 22), nil, grad(0, 0, 12)) end
		t.q(3.6, 0.2, 2.3, 0, -0.42, -0.33, MESSING, METALL)
		t.q(1.1, 0.4, 0.8, 0, -1.2, 0.4, C(62, 72, 100), METALL)
		grat(t, 1.15, 1.5, 0.4, 0, -1.3, 0.6, BLANK, C(126, 140, 172), grad(0, 0, 180))
	end)
end
function M.bounce(t) -- Abpraller: Das Geschoss prallt von der Stahlwand ab, an der Stelle schmilzt sie
	unter(t, CFrame.new(1.55, 0.2, -0.7) * grad(0, -42, 0), function() -- Vorderseite = z
		t.q(2.6, 5, 0.7, 0, 0, -0.35, C(88, 102, 136), METALL)
		t.q(2.3, 4.7, 0.2, 0, 0, 0.06, C(158, 172, 204), METALL)
		for _, x in { -0.95, 0.95 } do for _, y in { 2.1, 0.95, -0.95, -2.1 } do if y > 0 or x > 0 then t.k(0.34, x, y, 0.16, MESSING, METALL) end end end
		-- Krater: aufgeworfener Rand, Schmelze, Weißglut
		for i = 0, 6 do
			local r = grad(0, 0, i * 51.4)
			local p = r * Vector3.new(0, 0.72, 0)
			grat(t, 0.8, 0.75, 0.3, p.X - 0.1, p.Y, 0.25, ORANGE, C(206, 44, 24), r, NEON)
		end
		t.z(1.7, 0.2, -0.1, 0, 0.3, GLUT, "z", NEON)
		t.z(1.05, 0.26, -0.1, 0, 0.32, C(255, 236, 150), "z", NEON)
		t.riss({ { -0.2, -0.8 }, { 0.1, -1.4 }, { -0.25, -1.75 }, { 0.1, -2.3 } }, 0.2, 0.12, GLUT)
	end)
	-- Weg: herein von oben, hinaus nach unten
	t.schweif(1.2, 0.45, 0.1, 4.3, 0.75, GLUT, grad(0, 0, -30))
	t.schweif(1.2, 0.45, 0.35, 2.8, 0.36, AKZENT, grad(0, 0, -30))
	funken(t, 1, 0.3, 0.6, 0.75, 0.9, 8, 60, 285, 0.13)
	unter(t, CFrame.new(-1.05, -1.2, 0.6) * grad(0, 0, 217), function()
		t.geschoss(0, 0, 0, 1.85, ROT)
		t.q(1.1, 0.14, 0.1, 0.1, -0.35, 0.85, C(255, 240, 200), NEON)
		for _, s in { -1, 0, 1 } do t.zacke(0.6, 1.4 - 0.4 * math.abs(s), 0.2, -1.1, 0.42 * s, -0.1, if s == 0 then AKZENT else GLUT, NEON, grad(0, 0, 90)) end
	end)
end
function M.leech(t) -- Vampirkern: blutroter Kern mit Fledermausschwingen, aus den Fängen tropft es
	local HAUT, HAUT2, KNOCHEN = C(150, 22, 52), C(96, 14, 44), C(58, 50, 74)
	for _, s in { -1, 1 } do
		unter(t, grad(0, -14 * s, 0), function()
			local p = { { 0.5, 0.2 }, { 1.45, 2.2 }, { 2.85, 1.7 }, { 2.65, -0.35 }, { 2.05, 0.1 }, { 1.75, -1.25 }, { 1.2, -0.45 }, { 0.75, -1.35 } }
			for i = 2, #p - 1 do platte(t, { { p[1][1] * s, p[1][2] }, { p[i][1] * s, p[i][2] }, { p[i + 1][1] * s, p[i + 1][2] } }, -0.35, 0.14, if i % 2 == 0 then HAUT else HAUT2) end
			local function punkt(i: number): Vector3 return Vector3.new(p[i][1] * s, p[i][2], -0.22) end
			t.stab(punkt(1), punkt(2), 0.3, KNOCHEN, METALL)
			for _, i in { 3, 4, 6 } do t.stab(punkt(2), punkt(i), 0.18, KNOCHEN, METALL) end
			grat(t, 0.42, 0.75, 0.3, 1.45 * s, 2.1, -0.2, BLANK, STAHL, grad(0, 0, -8 * s))
		end)
		-- Ohren
		grat(t, 0.85, 1.25, 0.6, 0.72 * s, 0.85, 0, C(120, 16, 40), C(70, 10, 28), grad(0, 0, -20 * s))
	end
	t.k(2.7, 0, -0.1, 0, C(196, 20, 46), METALL)
	-- Glut in der Brust hinter dem offenen Maul
	t.q(1.75, 0.95, 0.4, 0, -0.62, 1.1, C(50, 2, 10), nil, grad(14))
	t.q(1.3, 0.34, 0.4, 0, -0.78, 1.16, GLUT, NEON, grad(14))
	for _, s in { -1, 1 } do
		t.q(0.95, 0.42, 0.4, 0.56 * s, 0.32, 1.1, C(50, 2, 10), nil, grad(-10, 20 * s, 24 * s))
		t.q(0.74, 0.24, 0.4, 0.56 * s, 0.3, 1.18, C(255, 224, 70), NEON, grad(-10, 20 * s, 24 * s))
		t.q(0.1, 0.24, 0.1, 0.52 * s, 0.3, 1.42, NACHT, nil, grad(-10, 20 * s, 24 * s))
		grat(t, 0.46, 1.15, 0.34, 0.6 * s, -0.25, 1.38, WEISS, C(196, 206, 226), grad(0, 0, 180), GLATT)
		t.zacke(0.3, 0.5, 0.2, 0.2 * s, -0.22, 1.42, WEISS, nil, grad(0, 0, 180))
		-- Tropfen
		t.k(0.34, 0.6 * s, -1.75 - 0.25 * s, 1.35, C(255, 40, 56), NEON)
		t.zacke(0.3, 0.42, 0.2, 0.6 * s, -1.72 - 0.25 * s, 1.35, C(255, 40, 56), NEON)
	end
	t.q(0.2, 0.75, 0.2, 0, 0.8, 1.1, C(255, 110, 110), NEON, grad(-34))
end
function M.dodge(t) -- Ausweichchip: Das Auge im Chip sieht die Kugel kommen, sein Nachbild steht noch dort, wo sie einschlagen sollte
	local PLATINE, HELLG = C(18, 116, 92), C(60, 255, 190)
	for i = 1, 2 do t.q(3.2, 3.2, 0.2, -0.55 * i, 0.42 * i, -0.5 - 0.3 * i, C(40, 210, 255), NEON, grad(0, 18, 12), 0.45 + 0.2 * i) end
	unter(t, CFrame.new(0.15, -0.15, 0) * grad(-6, 18, 12), function()
		for i = -2, 2 do
			for _, s in { -1, 1 } do
				t.q(0.36, 0.75, 0.24, i * 0.68, 1.95 * s, -0.05, C(255, 204, 84), METALL)
				t.q(0.75, 0.36, 0.24, 1.95 * s, i * 0.68, -0.05, C(255, 204, 84), METALL)
			end
		end
		t.q(3.6, 3.6, 0.46, 0, 0, 0, PLATINE, METALL)
		t.q(3.25, 3.25, 0.1, 0, 0, 0.24, C(30, 160, 122), METALL)
		-- Leiterbahnen
		for i = 0, 3 do
			unter(t, grad(0, 0, i * 90), function()
				t.q(0.12, 0.75, 0.08, -0.5, 1.25, 0.32, HELLG, NEON)
				t.q(0.7, 0.12, 0.08, 1.25, 0.95, 0.32, HELLG, NEON)
				t.z(0.28, 0.1, 1.3, 1.3, 0.32, C(255, 204, 84), "z", METALL)
			end)
		end
		-- Kern mit Auge
		t.q(2.3, 2.3, 0.4, 0, 0, 0.4, C(44, 52, 74), METALL, grad(0, 0, 45))
		t.q(2.0, 2.0, 0.5, 0, 0, 0.44, NACHT, METALL, grad(0, 0, 45))
		t.zacke(1.3, 1.15, 0.14, 0, 0, 0.72, CYAN, NEON, grad(0, 0, 90))
		t.zacke(1.3, 1.15, 0.14, 0, 0, 0.72, CYAN, NEON, grad(0, 0, -90))
		t.z(0.95, 0.12, 0, 0, 0.78, WEISS, "z", NEON)
		t.zacke(0.3, 0.42, 0.12, 0, 0, 0.88, NACHT, nil)
		t.zacke(0.3, 0.42, 0.12, 0, 0, 0.88, NACHT, nil, grad(0, 0, 180))
	end)
	-- die Kugel geht haarscharf vorbei
	unter(t, CFrame.new(1.35, 1.75, 1.25) * grad(0, 0, 28), function()
		t.geschoss(0, 0, 0, 1.05, ROT)
		t.schweif(-0.8, 0, 0, 3.4, 0.62, GLUT)
		t.schweif(-0.8, 0, 0.2, 2.2, 0.3, AKZENT)
	end)
end
function M.shield(t) -- Energieschild: Stahlklammern spannen das Feld auf, eine Kugel zerplatzt daran, dahinter schaut der Roboter hervor
	-- Kopf im Schatten
	t.k(2.1, 0, 0.35, -1, C(70, 84, 122), METALL)
	t.q(1.9, 0.8, 0.6, 0, 0.55, -0.2, NACHT)
	for _, s in { -1, 1 } do t.q(0.62, 0.32, 0.2, 0.42 * s, 0.55, 0.2, WEISS, NEON, grad(0, 0, 16 * s)) end
	local p = { { 0, 2.45 }, { 1.95, 1.95 }, { 2.25, 0.2 }, { 1.3, -1.6 }, { 0, -2.6 }, { -1.3, -1.6 }, { -2.25, 0.2 }, { -1.95, 1.95 } }
	local m = { 0, -0.1 }
	for i = 1, 8 do
		local a, b = p[i], p[i % 8 + 1]
		platte(t, { m, a, b }, 0.45, 0.1, if i % 2 == 0 then C(30, 120, 255) else C(60, 220, 255), GLATT, if i % 2 == 0 then 0.34 else 0.5)
		t.stab(Vector3.new(a[1], a[2], 0.5), Vector3.new(b[1], b[2], 0.5), 0.26, C(150, 246, 255), NEON)
	end
	for _, i in { 2, 4, 6, 8 } do t.stab(Vector3.new(m[1], m[2], 0.5), Vector3.new(p[i][1], p[i][2], 0.5), 0.09, C(150, 246, 255), NEON) end
	-- Klammern an den Ecken
	for _, i in { 1, 2, 3, 5, 7, 8 } do
		local r = grad(0, 0, math.deg(math.atan2(p[i][2], p[i][1])) - 90)
		local o = CFrame.new(p[i][1], p[i][2], 0.5) * r
		unter(t, o, function()
			t.q(0.95, 0.5, 0.75, 0, -0.02, 0, C(196, 208, 232), METALL)
			t.q(0.5, 0.16, 0.8, 0, -0.06, 0, AKZENT, NEON)
			grat(t, 0.8, 0.5, 0.6, 0, 0.06, 0, BLANK, C(110, 124, 158))
		end)
	end
	-- Einschlag
	t.z(1.7, 0.06, 1, -0.85, 0.62, C(150, 246, 255), "z", NEON, nil, 0.35)
	t.z(1.15, 0.08, 1, -0.85, 0.66, WEISS, "z", NEON)
	for i = 0, 5 do
		local r = grad(0, 0, i * 60 + 20)
		local q = r * Vector3.new(0, 0.42, 0)
		t.zacke(0.4, if i % 2 == 0 then 0.95 else 0.6, 0.1, 1 + q.X, -0.85 + q.Y, 0.72, if i % 2 == 0 then WEISS else ORANGE, NEON, r)
	end
	t.geschoss(1.5, -1.1, 1.35, 0.95, ORANGE, grad(0, 48, 0) * grad(0, 0, 152))
end
function M.crit(t) -- Schwachstelle: Blechschädel, in der Stirn steckt der Treffer, von dort springt er glühend auf
	local HE, MI, DU = C(226, 234, 248), C(160, 174, 206), C(80, 92, 124)
	t.k(3.7, 0, 0.55, -0.2, HE, METALL)
	t.q(3.4, 1.3, 2.4, 0, -0.55, 0.15, MI, METALL)
	t.q(2, 1.15, 1.8, 0, -1.75, 0.35, DU, METALL)
	for _, s in { -1, 1 } do
		-- Augenhöhle, Glut, Brauenplatte, Wange
		t.q(1.24, 0.95, 0.5, 0.76 * s, 0.02, 1.26, NACHT, nil, grad(0, 8 * s, 17 * s))
		t.q(0.86, 0.34, 0.5, 0.76 * s, -0.04, 1.36, C(255, 46, 34), NEON, grad(0, 8 * s, 17 * s))
		t.q(0.4, 0.2, 0.5, 0.62 * s, -0.08, 1.42, C(255, 214, 120), NEON, grad(0, 8 * s, 17 * s))
		t.q(1.5, 0.36, 0.8, 0.8 * s, 0.62, 1.32, WEISS, METALL, grad(-10, 8 * s, 19 * s))
		grat(t, 0.8, 0.85, 0.6, 1.4 * s, -0.75, 1.05, HE, DU, grad(0, 0, 180 + 14 * s))
		t.z(0.8, 0.5, 1.72 * s, 0.05, 0, DU, "x", METALL)
		t.q(0.24, 0.6, 0.3, 0.16 * s, -0.68, 1.3, NACHT, nil, grad(0, 0, 22 * s))
	end
	-- Zähne
	t.q(1.9, 0.86, 0.3, 0, -1.72, 1.2, NACHT)
	for i = -2, 2 do
		t.q(0.32, 0.44, 0.3, i * 0.37, -1.45, 1.3, WEISS, nil)
		t.q(0.32, 0.36, 0.3, i * 0.37, -1.98, 1.28, C(196, 206, 226), nil)
	end
	-- Einschlag mit Rissen, das Geschoss steckt noch
	local x, y, z = 0.42, 1.52, 1.26
	t.riss({ { x, y }, { 0, 1.8 }, { -0.4, 1.4 }, { -0.85, 1.75 }, { -1.3, 1.5 } }, z + 0.05, 0.24, C(255, 92, 30))
	t.riss({ { x, y }, { 0.45, 2 }, { 0.75, 2.25 } }, z - 0.35, 0.2, C(255, 92, 30))
	t.riss({ { x, y }, { 1.15, 1.3 }, { 1.4, 0.95 } }, z - 0.05, 0.18, C(255, 92, 30))
	t.z(1.25, 0.3, x, y, z, C(150, 20, 14), "z", NEON, grad(-24, 14, 0))
	t.z(0.9, 0.36, x, y, z, ORANGE, "z", NEON, grad(-24, 14, 0))
	unter(t, CFrame.new(x + 0.62, y + 0.42, z + 0.5) * grad(0, 30, 0) * grad(0, 0, 212), function() t.geschoss(0, 0, 0, 0.95, ORANGE) end)
	funken(t, x, y, z + 0.35, 0.72, 0.6, 7, 70, 380, 0.12)
end
function M.slow(t) -- Frostmunition: Aus dem Geschoss brechen Eisspieße, die Spitze ist schon zugefroren
	local E1, E2, E3 = C(236, 250, 255), C(96, 190, 255), C(44, 120, 232)
	for i, e in { { 0, 2.1, 1.05 }, { 33, 1.5, 0.8 }, { 62, 2.05, 1 }, { 98, 1.45, 0.85 }, { 130, 2.1, 1.05 }, { 166, 1.5, 0.85 }, { 198, 2.05, 1 }, { 231, 1.45, 0.8 }, { 262, 1.95, 0.95 }, { 297, 1.5, 0.85 }, { 328, 1.85, 0.95 } } do
		local r = grad(0, 0, e[1] - 12)
		local p = r * Vector3.new(0, 0.75, 0)
		grat(t, e[3], e[2], 0.7, p.X, p.Y, -0.5 + 0.16 * (i % 3), if i % 2 == 0 then E1 else EIS, if i % 2 == 0 then E2 else E3, r, GLATT)
	end
	unter(t, CFrame.new(0, 0, 0.45) * grad(0, -24, 0) * grad(0, 0, 38), function()
		t.geschoss(0, 0, 0, 1.75, C(40, 120, 255))
		t.k(1.5, 1.05, 0, 0, C(190, 236, 255), GLATT, 0.35)
	end)
	-- Spieße davor, halb durchsichtig
	for i, e in { { 0.75, -0.55, 200, 1.35, 0.7 }, { -0.6, 0.55, 22, 1.35, 0.72 }, { -0.95, -0.55, 118, 1.2, 0.62 }, { 0.6, 0.75, -52, 1.15, 0.6 } } do
		grat(t, e[5], e[4], 0.4, e[1], e[2], 1.05 + 0.05 * i, C(250, 254, 255), C(130, 208, 255), grad(0, 0, e[3]), GLATT, 0.12)
	end
	for _, e in { { -2.3, 1.05 }, { 2.35, -0.75 }, { 1.1, 2.4 }, { -1.05, -2.45 } } do t.q(0.24, 0.24, 0.24, e[1], e[2], 0.3, WEISS, NEON, grad(35, 20, 45)) end
	schein(t, 0, 0, -0.6, 4.6, C(60, 160, 255))
end
function M.poison(t) -- Säurekugeln: gläsernes Geschoss voll Säure, es tropft aus der Spitze und frisst sich durch den Stahl
	local S1, S2, S3 = C(150, 255, 40), C(226, 255, 130), C(52, 150, 16)
	-- zerfressene Platte
	platte(t, { { -2.5, -1.75 }, { 2.45, -1.75 }, { 2.2, -2.35 }, { 0.9, -2.15 }, { 0.4, -2.6 }, { -0.6, -2.15 }, { -1.5, -2.55 } }, 0.6, 0.5, C(96, 110, 142), METALL)
	t.q(4.9, 0.22, 2.2, 0, -1.72, -0.2, C(156, 170, 202), METALL)
	t.z(3, 0.12, -0.1, -1.6, 0, C(40, 74, 18), "y")
	t.z(2.5, 0.18, -0.1, -1.6, 0, S1, "y", NEON)
	t.z(1.3, 0.24, 0, -1.6, 0.1, S2, "y", NEON)
	for i, x in { -0.95, -0.15, 0.62 } do t.zacke(0.5, 0.7 + 0.25 * (i % 2), 0.2, x, -1.68, 0.95, S1, NEON, grad(0, 0, 180)) end
	unter(t, CFrame.new(0.1, 0.85, 0) * grad(0, 0, -16), function()
		-- Messingboden oben
		t.z(2.5, 0.34, 0, 1.65, 0, C(255, 212, 100), "y", METALL)
		t.z(2.05, 0.2, 0, 1.4, 0, C(120, 72, 20), "y", METALL)
		t.z(2.4, 0.4, 0, 1.12, 0, MESSING, "y", METALL)
		-- Säure hinter Glas, Blasen, Stahlkäfig
		t.z(1.9, 1.9, 0, 0, 0, S1, "y", NEON)
		t.z(1.92, 0.3, 0, 0.8, 0, S3, "y", NEON)
		for _, e in { { -0.4, 0.35, 0.42 }, { 0.3, -0.1, 0.55 }, { -0.2, -0.55, 0.34 }, { 0.5, 0.5, 0.3 }, { -0.6, -0.15, 0.26 } } do t.k(e[3], e[1], e[2], 0.88, S2, NEON) end
		t.z(2.25, 1.95, 0, 0, 0, C(200, 255, 220), "y", GLATT, nil, 0.72)
		t.q(0.2, 1.5, 0.1, -0.62, 0.05, 0.98, WEISS, NEON, nil, 0.15)
		for _, w in { -62, 0, 62, 180 } do
			local r = grad(0, w, 0)
			local p = r * Vector3.new(0, 0, 1.12)
			t.q(0.24, 2.1, 0.2, p.X, 0, p.Z, C(196, 208, 232), METALL, r)
		end
		t.z(2.42, 0.34, 0, -1.02, 0, C(74, 86, 116), "y", METALL)
		-- aufgeplatzte Spitze
		for i = 0, 5 do
			unter(t, grad(0, i * 60, 0) * CFrame.new(0, -1.1, 0.92) * grad(-16), function() grat(t, 0.95, 0.95, 0.24, 0, 0, 0, C(196, 208, 232), C(110, 124, 158), grad(180)) end)
		end
		t.k(1.25, 0, -1.3, 0, S1, NEON)
	end)
	for _, e in { { -0.35, -0.95, 0.42 }, { -1.15, -0.6, 0.32 }, { 0.6, -1, 0.28 } } do
		t.k(e[3], e[1], e[2], 0.6, S1, NEON)
		t.zacke(e[3] * 0.94, e[3] * 1.5, e[3] * 0.6, e[1], e[2] + 0.02, 0.6, S1, NEON)
	end
	for _, e in { { -1.9, -0.7, 1.1 }, { -2.05, 0.15, 0.8 }, { 1.95, -0.85, 1 }, { 2.1, 0, 0.7 } } do t.k(e[3], e[1], e[2], -0.3, S1, GLATT, 0.72) end
end
function M.dbomb(t) -- Letzter Knall: Bombe mit Glutaugen und Reißzähnen, sie platzt schon an allen Nähten
	local EISEN = C(66, 72, 98)
	t.k(4, 0, -0.45, 0, EISEN, METALL)
	t.z(4.08, 0.34, 0, -0.45, 0, C(110, 122, 156), "y", METALL, grad(-24, 0, 12))
	for i = 0, 5 do
		local r = grad(-24, 0, 12) * grad(0, i * 40 - 82, 0)
		local p = r * Vector3.new(0, 0, 2.03)
		t.k(0.28, p.X, p.Y - 0.45, p.Z, MESSING, METALL)
	end
	-- Glut in den Rissen
	t.riss({ { -1.45, 0.45 }, { -1.05, 0.75 }, { -0.75, 0.6 }, { -0.35, 1.05 } }, 1.32, 0.17, C(255, 112, 32))
	t.riss({ { 1.55, -0.75 }, { 1.25, -1.05 }, { 1.4, -1.5 } }, 1.08, 0.16, C(255, 112, 32))
	t.riss({ { -1.6, -1.05 }, { -1.3, -1.35 }, { -1.3, -1.75 } }, 0.98, 0.16, C(255, 112, 32))
	-- Augen
	for _, s in { -1, 1 } do
		t.q(1.25, 0.6, 0.4, 0.78 * s, 0.05, 1.62, NACHT, nil, grad(0, 14 * s, 24 * s))
		t.q(0.95, 0.3, 0.4, 0.78 * s, 0.02, 1.72, C(255, 176, 40), NEON, grad(0, 14 * s, 24 * s))
		t.q(0.22, 0.32, 0.3, 0.66 * s, -0.02, 1.86, WEISS, NEON, grad(0, 14 * s, 24 * s))
	end
	-- Maul: innen Feuer
	t.q(2.6, 1.05, 0.4, 0, -1.28, 1.58, C(70, 4, 8), nil, grad(10))
	t.q(2, 0.36, 0.4, 0, -1.4, 1.66, GLUT, NEON, grad(10))
	t.q(1.2, 0.18, 0.4, 0, -1.42, 1.72, AKZENT, NEON, grad(10))
	for i = -2, 2 do t.zacke(0.52, 0.66, 0.2, i * 0.5, -0.78, 1.86 - 0.07 * math.abs(i), WEISS, nil, grad(0, 0, 180)) end
	for i = -1, 2 do t.zacke(0.5, 0.6, 0.2, i * 0.5 - 0.25, -1.86, 1.8 - 0.06 * math.abs(i), C(226, 232, 246)) end
	-- Hals, Lunte, Feuer
	unter(t, CFrame.new(0.55, 1.45, 0) * grad(0, 0, -20), function()
		t.z(1.35, 0.55, 0, 0, 0, C(110, 122, 156), "y", METALL)
		t.z(1.5, 0.2, 0, 0.24, 0, C(52, 58, 80), "y", METALL)
	end)
	for i, e in { { 0.75, 1.85, 0.98, 2.2 }, { 0.98, 2.2, 1.4, 2.35 } } do t.stab(Vector3.new(e[1], e[2], 0), Vector3.new(e[3], e[4], 0.1 * i), 0.3, HOLZ:Lerp(WEISS, 0.3), nil, nil, true) end
	for i = 0, 6 do
		local r = grad(0, 0, i * 51.4 + 10)
		local p = r * Vector3.new(0, 0.2, 0)
		t.zacke(0.5, if i % 2 == 0 then 0.85 else 0.55, 0.14, 1.6 + p.X, 2.25 + p.Y, 0.25, if i % 2 == 0 then AKZENT else GLUT, NEON, r)
	end
	t.k(0.6, 1.6, 2.25, 0.3, WEISS, NEON)
end
function M.glass(t) -- Glaskanone: Durch das gesprungene Rohr sieht man die Ladung brennen, vorn splittert es schon
	local G1, G2 = C(120, 214, 255), C(222, 246, 255)
	unter(t, CFrame.new(0.05, 0.35, 0) * grad(0, 0, 24), function()
		-- Ladung und Strahl im Rohr
		t.k(1.35, -1.35, 0, 0, GLUT, NEON)
		t.k(0.95, -1.2, 0.05, 0.3, C(255, 206, 80), NEON)
		t.z(0.66, 2.2, 0.1, 0, 0, ORANGE, "x", NEON)
		t.z(0.3, 2.9, 0.35, 0, 0.25, C(255, 240, 180), "x", NEON)
		-- Rohr aus Glas mit hellen Reifen
		t.z(2, 3.1, -0.1, 0, 0, G1, "x", GLATT, nil, 0.52)
		t.k(2.2, -1.55, 0, 0, G1, GLATT, 0.52)
		for i, e in { { -1.45, 2.24, 0.26 }, { -0.35, 2.14, 0.2 }, { 0.75, 2.14, 0.2 } } do t.z(e[2], e[3], e[1], 0, 0, if i == 1 then MESSING else G2, "x", if i == 1 then METALL else GLATT, nil, if i == 1 then 0 else 0.1) end
		t.z(2.55, 0.45, 1.55, 0, 0, G2, "x", GLATT, nil, 0.12)
		t.z(1.7, 0.1, 1.8, 0, 0, C(34, 74, 130), "x")
		t.z(1.2, 0.14, 1.82, 0, 0, ORANGE, "x", NEON)
		t.k(0.62, -2.75, 0, 0, MESSING, METALL)
		-- Lichtkante und Sprünge
		t.q(2.7, 0.16, 0.1, -0.2, 0.62, 0.85, WEISS, NEON)
		t.riss({ { 1.35, 0.35 }, { 0.95, 0.05 }, { 1.1, -0.3 }, { 0.5, -0.45 }, { 0.3, -0.05 }, { -0.2, -0.25 } }, 1.06, 0.12, WEISS)
		t.riss({ { 0.5, -0.45 }, { 0.35, -0.85 } }, 1, 0.1, WEISS)
		-- Splitter fliegen aus der Mündung
		for i, e in { { 2.15, 1.05, 62, 1 }, { 2.45, 0.35, -78, 0.85 }, { 2.3, -0.5, -110, 0.95 }, { 1.75, -1.2, -160, 0.7 }, { 1.55, 1.55, 20, 0.7 } } do
			grat(t, 0.55, e[4], 0.16, e[1], e[2], 0.3 * (i % 3), WEISS, G1, grad(0, 0, e[3]), GLATT)
		end
	end)
	-- Lafette und Räder
	t.stab(Vector3.new(-0.5, -0.8, 0), Vector3.new(-2.5, -2.2, 0), 0.6, C(150, 84, 44), Enum.Material.Wood)
	for _, z in { -0.95, 1 } do
		t.z(2.6, 0.32, -0.15, -1.25, z, if z > 0 then MESSING else C(150, 96, 30), "z", METALL)
		if z > 0 then
			t.z(2.05, 0.36, -0.15, -1.25, z, C(74, 38, 20), "z")
			for i = 0, 3 do t.q(2.1, 0.26, 0.4, -0.15, -1.25, z, C(216, 140, 70), Enum.Material.Wood, grad(0, 0, i * 45 + 10)) end
			t.z(0.8, 0.6, -0.15, -1.25, z, C(255, 212, 100), "z", METALL)
			t.z(0.36, 0.7, -0.15, -1.25, z, C(120, 72, 20), "z", METALL)
		end
	end
end
function M.giant(t) -- Koloss: ein Berg aus Stahl, die Fäuste so groß wie der ganze blaue Roboter vor ihm
	local HE, MI, DU, GR = C(255, 104, 78), C(214, 48, 42), C(128, 24, 32), C(74, 84, 112)
	-- Beine
	for _, s in { -1, 1 } do
		t.q(1.05, 1.3, 1, 0.72 * s, -1.6, -0.2, GR, METALL)
		t.q(1.35, 0.55, 1.5, 0.8 * s, -2.3, 0, DU, METALL)
	end
	-- Rumpf
	platte(t, { { 0, -1.35 }, { -1.05, -1.2 }, { -1.9, 0.9 }, { -1.5, 1.85 }, { 1.5, 1.85 }, { 1.9, 0.9 }, { 1.05, -1.2 } }, 0, 1.6, DU, METALL)
	for _, s in { -1, 1 } do
		platte(t, { { 0.08 * s, 1.7 }, { 1.5 * s, 1.75 }, { 1.75 * s, 0.75 }, { 0.08 * s, 0.25 } }, 0.82, 0.3, if s < 0 then HE else MI, METALL)
		for i = 0, 1 do t.q(0.9 - 0.12 * i, 0.4, 0.3, 0.5 * s, -0.25 - 0.5 * i, 0.85, if i == 0 then GR else C(104, 118, 150), METALL, grad(0, 0, 10 * s)) end
		-- Schulter, Arm, Faust
		t.k(2, 2.05 * s, 1.35, -0.1, MI, METALL)
		t.q(1.5, 0.3, 1.9, 2.15 * s, 1.75, -0.05, C(255, 200, 70), METALL, grad(0, 0, -24 * s))
		grat(t, 0.6, 0.85, 0.5, 2.3 * s, 2, 0.1, BLANK, STAHL, grad(0, 0, -20 * s))
		t.q(0.9, 1.4, 0.95, 2.3 * s, 0.05, 0.2, GR, METALL, grad(0, 0, 6 * s))
		t.q(1.45, 1.35, 1.5, 2.25 * s, -1.05, 0.5, if s < 0 then HE else MI, METALL)
		for i = 0, 2 do t.q(0.4, 0.62, 0.3, (2.25 + (i - 1) * 0.46) * s, -1.32, 1.3, BLANK, METALL) end
		t.q(1.5, 0.2, 1.55, 2.25 * s, -0.5, 0.5, C(255, 200, 70), METALL)
		-- Schlote
		t.z(0.5, 1, 0.95 * s, 2.35, -0.75, C(104, 118, 150), "y", METALL, grad(0, 0, -8 * s))
		t.k(0.44, 1.02 * s, 2.86, -0.75, ORANGE, NEON)
	end
	-- kleiner Kopf, tief zwischen den Schultern
	t.q(1.15, 0.85, 1, 0, 2.05, 0.45, GR, METALL)
	t.q(1, 0.4, 0.3, 0, 2.02, 0.92, NACHT)
	for _, s in { -1, 1 } do t.q(0.34, 0.2, 0.2, 0.24 * s, 2.02, 1.04, C(255, 220, 70), NEON, grad(0, 0, 18 * s)) end
	-- Ofen in der Brust
	t.z(1.15, 0.3, 0, 0.75, 0.95, C(58, 20, 26), "z", METALL)
	t.z(0.86, 0.36, 0, 0.75, 0.97, ORANGE, "z", NEON)
	for i = -1, 1 do t.q(0.12, 0.95, 0.1, i * 0.27, 0.75, 1.2, C(58, 20, 26), METALL) end
	-- der Kleine
	t.k(0.62, 0, -1.95, 1.5, BLAU, METALL)
	t.k(0.44, 0, -1.52, 1.5, C(120, 190, 255), METALL)
	t.q(0.34, 0.13, 0.1, 0, -1.5, 1.72, CYAN, NEON)
	for _, s in { -1, 1 } do t.q(0.2, 0.3, 0.26, 0.17 * s, -2.38, 1.5, C(40, 90, 180)) end
end
function M.tiny(t) -- Winzling: Er flitzt durch eine Schraubenmutter, die für ihn ein Tor ist
	local HE, MI, DU = C(206, 218, 240), C(140, 154, 188), C(78, 90, 122)
	unter(t, CFrame.new(0, 0, -0.3) * grad(0, -10, 0), function()
		-- Mutter: sechs Flanken, Fase vorn, Gewinde innen
		for i = 0, 5 do
			unter(t, grad(0, 0, i * 60 + 6), function()
				t.q(3.02, 0.85, 1.7, 0, 2.05, 0, MI, METALL)
				t.q(2.7, 0.5, 0.2, 0, 2.05, 0.88, HE, METALL)
				t.q(1.95, 0.24, 1.5, 0, 1.58, 0, DU, METALL)
				t.q(1.7, 0.12, 0.2, 0, 1.5, 0.62, C(255, 178, 60), METALL)
			end)
		end
		for i = 0, 2 do t.q(0.12, 0.7, 0.1, 1.6 + 0.24 * i, 1.35 - 0.1 * i, 1, DU, nil, grad(0, 0, -34)) end
	end)
	-- Tempo: Glutspuren in Türkis aus dem Loch heraus
	for i, e in { { -0.75, 0.75, 2.2 }, { -0.95, 0, 2.4 }, { -0.7, -0.8, 2 } } do t.schweif(e[1], e[2], 0.75 + 0.1 * i, e[3], 0.26, CYAN, grad(0, 24, 0)) end
	unter(t, CFrame.new(0.1, 0, 0.8) * grad(6, 6, -12), function() t.robo(0, -1.5, 0, 0.78, C(70, 232, 96), { arm = 118 }) end)
	schein(t, 0, 0, -0.9, 3, CYAN)
end
function M.boom(t) -- Sprenggeschosse: Feuerball mit Rauch, Panzersplitter fliegen heraus
	for _, e in { { -1.25, 0.75, 1.5 }, { 1.25, 0.85, 1.5 }, { 0.1, 1.45, 1.4 }, { -1.05, -1, 1.4 }, { 1.05, -0.95, 1.5 }, { 0, -1.4, 1.2 } } do t.k(e[3], e[1], e[2], -0.8, RAUCH) end
	for _, e in { { -0.95, 0.3, 1.5 }, { 0.9, 0.35, 1.5 }, { 0.05, 1, 1.4 }, { -0.5, -0.85, 1.4 }, { 0.65, -0.75, 1.4 } } do t.k(e[3], e[1], e[2], -0.25, GLUT, NEON) end
	for _, e in { { -0.5, 0.35, 1.3 }, { 0.5, 0.3, 1.3 }, { 0, -0.4, 1.4 } } do t.k(e[3], e[1], e[2], 0.25, ORANGE, NEON) end
	t.k(1.35, 0, 0.1, 0.65, AKZENT, NEON)
	t.k(0.8, 0, 0.1, 1.05, WEISS, NEON)
	for i, w in { 22, 74, 128, 172, 222, 292, 338 } do
		local r = grad(0, 0, w)
		local p = r * Vector3.new(2 + 0.12 * (i % 2), 0, 0)
		t.zacke(0.5, 0.75, 0.24, p.X, p.Y, 0.5, if i % 2 == 0 then HELL else STAHL, METALL, r * grad(0, 0, -90))
		t.schweif(p.X, p.Y, 0.45, 1, 0.26, AKZENT, r)
	end
end
function M.home(t) -- Zielsuchkopf: Die Rakete zieht eine Kurve, ihr rotes Auge hat das Ziel schon im Strahl
	for i = 0, 8 do
		local a = i / 8 -- vom Heck nach links und dann nach oben: Dort kam sie her
		local x0, y0 = (1 - a) ^ 2 * -1.05 + 2 * a * (1 - a) * -2.7 + a * a * -2.15, (1 - a) ^ 2 * -1.75 + 2 * a * (1 - a) * -1.9 + a * a * 1.7
		t.k(0.5 + 0.06 * i, x0, y0, -0.45, WEISS:Lerp(RAUCH, a), GLATT, 0.08 * i)
	end
	local r = grad(0, 0, 32)
	local o = CFrame.new(0.55, -0.75, 0) * r
	local function an(x: number, y: number): (number, number)
		local p = o * Vector3.new(x, y, 0)
		return p.X, p.Y
	end
	local x, y = an(-0.1, 0)
	t.z(1.05, 1.9, x, y, 0, WEISS, "x", METALL, r)
	x, y = an(0.45, 0)
	t.z(1.1, 0.24, x, y, 0, ROT, "x", METALL, r)
	x, y = an(0.95, 0)
	t.z(0.94, 0.4, x, y, 0, DUNKEL, "x", METALL, r)
	x, y = an(1.2, 0)
	t.k(0.8, x, y, 0, GLUT, NEON)
	x, y = an(-1.15, 0)
	t.z(0.8, 0.4, x, y, 0, DUNKEL, "x", METALL, r)
	for _, s in { -1, 1 } do
		x, y = an(-0.75, 0.42 * s)
		t.zacke(0.95, 0.85, 0.16, x, y, 0, ROT, METALL, r * grad(0, 0, if s == 1 then 24 else 156))
	end
	x, y = an(-1.35, 0)
	t.flamme(x, y, 0, 0.8, r * grad(0, 0, -90))
	-- der Strahl zum Ziel
	local ax, ay = an(1.5, 0)
	t.stab(Vector3.new(ax, ay, 0), Vector3.new(1.75, 1.45, 0), 0.08, ROT, NEON, 0.2)
	t.robo(1.75, 0.95, -0.2, 0.36, LILA)
	t.reif(CFrame.new(1.75, 1.7, 0.4), 0.85, 0.07, ROT, 0.25, 12)
end
function M.ghost(t) -- Geisterkugeln: Das Geschoss gleitet mit Totengesicht durch die Mauer, ohne sie zu berühren
	for i = 0, 4 do
		local y = -1.9 + 0.95 * i
		for j = 0, 1 do t.q(0.7, 0.88, 1.2, -0.75, y, -0.62 + 1.24 * j - (i % 2) * 0.3, if (i + j) % 2 == 0 then C(128, 92, 80) else C(150, 112, 96)) end
	end
	t.z(1.9, 1.6, 0.35, 0, 0.35, WEISS, "x", GLATT, nil, 0.2)
	t.k(1.9, 1.15, 0, 0.35, WEISS, GLATT, 0.2)
	t.z(2.3, 1.7, 0.35, 0, 0.3, LILA, "x", NEON, nil, 0.8)
	t.k(2.4, 1.15, 0, 0.3, LILA, NEON, 0.8)
	for _, s in { -1, 1 } do
		t.q(0.5, 0.62, 0.3, 1.12 + 0.36 * s, 0.24, 1.28 - 0.1 * s, SCHWARZ, nil, grad(0, 18, 14 * s))
		t.k(0.24, 1.14 + 0.36 * s, 0.2, 1.46 - 0.1 * s, LILA, NEON)
	end
	t.zacke(0.26, 0.3, 0.16, 1.16, -0.2, 1.38, SCHWARZ, nil, grad(0, 18, 0))
	for i = -1, 1 do t.q(0.13, 0.4, 0.14, 1.14 + 0.24 * i, -0.52, 1.24 - 0.08 * i, SCHWARZ, nil, grad(0, 18, 0)) end
	for i = -1, 1 do t.schweif(-0.5, 0.62 * i, 0.35, 2.7 - 0.5 * math.abs(i), 0.62, if i == 0 then WEISS else LILA) end
end
function M.split(t) -- Splitter: Das Geschoss ist aufgeplatzt, sein Mantel klafft auf, scharfe Scherben fliegen davon
	t.geschoss(-1.45, -1.2, 0, 1.15, GOLD, grad(0, 0, 40))
	t.schweif(-2.1, -1.75, -0.1, 0.9, 0.7, GLUT, grad(0, 0, 40))
	t.k(1.9, -0.3, -0.2, -0.3, GLUT, NEON, 0.4)
	t.k(1.25, -0.3, -0.2, 0.1, ORANGE, NEON)
	t.k(0.7, -0.25, -0.15, 0.6, WEISS, NEON)
	for _, w in { -38, 6, 78, 118 } do -- aufgerissener Mantel
		local r = grad(0, 0, w)
		local p = r * Vector3.new(0.75, 0, 0)
		t.zacke(0.62, 0.72, 0.3, p.X - 0.3, p.Y - 0.2, 0.3, GOLD, METALL, r * grad(0, 0, -90))
	end
	for i, e in { { -52, 1.75, 0.95, 24 }, { -20, 2.4, 1.2, -18 }, { 14, 1.75, 0.8, 32 }, { 31, 2.75, 1.05, -12 }, { 55, 2, 1.25, 20 }, { 84, 2.35, 0.9, -28 }, { 112, 1.8, 1.1, 14 }, { 139, 2.3, 0.75, 38 } } do
		local r = grad(0, 0, e[1])
		local p = r * Vector3.new(e[2], 0, 0) + Vector3.new(-0.45, -0.35, 0)
		local dreh = r * grad(24 * (i % 3 - 1), 0, -90 + e[4])
		t.zacke(0.44 + 0.08 * (i % 3), e[3], 0.22, p.X, p.Y, 0.3 * (i % 3), if i % 3 == 0 then STAHL else HELL, METALL, dreh)
		t.schweif(p.X - math.cos(math.rad(e[1])) * 0.1, p.Y - math.sin(math.rad(e[1])) * 0.1, 0.05, 1, 0.2, AKZENT, r)
	end
end
function M.gren(t) -- Granatwerfer: Handgranate
	t.k(2.7, 0, -0.7, 0, C(72, 128, 62))
	for i = -1, 1 do t.z(2.72 - 0.5 * math.abs(i), 0.14, 0, -0.7 + 0.75 * i, 0, C(38, 74, 36), "y") end
	for i = 0, 2 do t.q(0.14, 2.3, 2.62, 0, -0.7, 0, C(38, 74, 36), nil, grad(0, i * 60, 0)) end
	t.z(1.1, 0.6, 0, 0.85, 0, STAHL, "y", METALL)
	t.q(1.7, 0.26, 0.5, 0.45, 1.25, 0, HELL, METALL, grad(0, 0, -8))
	t.q(0.26, 1.7, 0.5, 1.4, 0.45, 0, HELL, METALL, grad(0, 0, 14))
	ring(t, 0.5, 0, 336, 0.14, AKZENT, 0)
	for _, c in t.m:GetChildren() do if (c :: any).Color == AKZENT then (c :: any).CFrame += Vector3.new(-1.05, 1.3, 0) end end
end
function M.orbit(t) -- Kreiselklingen
	t.robo(0, -1.4, 0, 0.62, LILA)
	for i = 0, 2 do
		local w = math.rad(i * 120 + 90)
		t.w(0.2, 0.9, 1.5, math.cos(w) * 1.7, math.sin(w) * 1.7, 0.4, HELL, METALL, CFrame.Angles(0, 0, w) * grad(0, 90, 0))
	end
	for i = 0, 2 do -- jede Klinge zieht einen Lichtbogen nach
		for n = 1, 6 do
			local w = math.rad(i * 120 + 90 - 9 - 12 * n)
			t.q(0.3 - 0.035 * n, 0.38, 0.1, math.cos(w) * 1.7, math.sin(w) * 1.7, 0.38, CYAN, NEON, CFrame.Angles(0, 0, w), 0.1 + 0.13 * n)
		end
	end
end
function M.shotgun(t) -- Schrotflinte: rote Hülse, Mündungsfeuer, fünf Kugeln im Fächer mit Glutspur
	t.z(1.5, 2, -1.45, 0, 0, ROT, "x")
	t.z(1.6, 0.6, -2.45, 0, 0, GOLD, "x", METALL)
	for i = 0, 1 do t.z(1.54, 0.12, -1.25 + i * 0.5, 0, 0, ROT:Lerp(SCHWARZ, 0.4), "x") end
	t.zacke(1.5, 1.5, 0.8, -0.45, 0, 0, GLUT, NEON, grad(0, 0, -90), 0.3)
	t.zacke(0.95, 1.05, 0.7, -0.45, 0, 0.25, AKZENT, NEON, grad(0, 0, -90))
	for i = -2, 2 do
		local w = math.rad(i * 21)
		local x, y = -0.5 + math.cos(w) * 2.75, math.sin(w) * 2.75
		t.k(0.62, x, y, 0.2, HELL, METALL)
		t.schweif(x - math.cos(w) * 0.25, y - math.sin(w) * 0.25, 0.2, 1.5, 0.4, ORANGE, CFrame.Angles(0, 0, w))
	end
end
function M.sniper(t) -- Scharfschütze: Fernrohr mit Fadenkreuz
	t.z(3.6, 0.7, 0, 0, 0, SCHWARZ, "z")
	t.z(3, 0.76, 0, 0, 0, C(120, 196, 232), "z")
	t.z(3.9, 0.3, 0, 0, -0.3, DUNKEL, "z", METALL)
	for _, s in { -1, 1 } do
		t.q(1.15, 0.12, 0.1, 0.9 * s, 0, 0.44, SCHWARZ)
		t.q(0.12, 1.15, 0.1, 0, 0.9 * s, 0.44, SCHWARZ)
	end
	t.k(0.34, 0, 0, 0.45, ROT, NEON)
	t.q(0.9, 0.7, 0.8, 0, 2.05, -0.1, DUNKEL, METALL)
	t.q(0.7, 0.9, 0.8, 2.05, 0, -0.1, DUNKEL, METALL)
end
function M.adren(t) -- Adrenalin: Herzmotor aus Stahl unter Volldampf, aus den Rohren schlagen Flammen
	local blut = C(168, 26, 34)
	t.k(2.5, -0.1, -0.85, 0, blut, METALL)
	t.k(1.7, 0.72, -0.2, 0.2, blut:Lerp(WEISS, 0.08), METALL)
	t.k(1.6, -0.85, -0.15, 0.1, blut:Lerp(SCHWARZ, 0.15), METALL)
	t.k(1.35, 0.25, -1.75, 0.1, blut:Lerp(SCHWARZ, 0.1), METALL)
	t.z(2.62, 0.26, -0.1, -0.85, 0, STAHL, "y", METALL, grad(8, 0, 24))
	t.z(1.8, 0.2, 0.72, -0.2, 0.2, STAHL, "x", METALL, grad(0, 0, 40))
	for i, e in { { -0.75, 0.65, 14, 0.62 }, { 0.12, 0.85, 0, 0.74 }, { 0.95, 0.65, -16, 0.6 } } do
		local r = grad(0, 0, e[3])
		t.z(e[4], 1, e[1], e[2], 0, STAHL, "y", METALL, r)
		local kopf = CFrame.new(e[1], e[2], 0) * r * Vector3.new(0, 0.55, 0)
		t.z(e[4] + 0.18, 0.22, kopf.X, kopf.Y, 0, DUNKEL, "y", METALL, r)
		t.flamme(kopf.X, kopf.Y + 0.12, 0, 0.62, r * grad(0, 0, 180))
		if i == 2 then t.k(0.4, e[1], e[2] - 0.2, 0.42, AKZENT, NEON) end
	end
	t.riss({ { -0.9, -0.75 }, { -0.5, -1.05 }, { -0.25, -0.75 }, { 0.15, -1.25 }, { 0.55, -1 } }, 1.18, 0.13, GLUT)
	t.riss({ { 0.15, -1.25 }, { 0, -1.65 }, { 0.3, -2 } }, 0.98, 0.11, GLUT)
	t.riss({ { -0.25, -0.75 }, { -0.15, -0.3 } }, 1.18, 0.1, GLUT)
	for _, s in { -1, 1 } do t.k(0.28, -0.1 + 1.02 * s, -0.9 + 0.42 * s, 0.75, GOLD, METALL) end
end
function M.thorns(t) -- Stachelpanzer: Kugel aus Stahl, rundum Klingen, dazwischen glühen Augen
	t.k(2.4, 0, 0, 0, C(84, 62, 128), METALL)
	for i = 0, 7 do
		local o = grad(0, 0, i * 45)
		local p = o * Vector3.new(0, 1, 0)
		t.zacke(0.86, if i % 2 == 0 then 1.55 else 1.15, 0.34, p.X, p.Y, 0, HELL, METALL, o)
		t.zacke(0.86, if i % 2 == 0 then 1.55 else 1.15, 0.34, p.X, p.Y, 0, STAHL, METALL, o * grad(0, 90, 0))
	end
	for _, e in { { 0, 0.72 }, { -0.72, -0.35 }, { 0.72, -0.35 }, { 0, -0.75 } } do
		local o = CFrame.Angles(math.rad(90 - e[2] * 38), 0, math.rad(-e[1] * 38))
		t.zacke(0.5, 0.95, 0.3, e[1], e[2], 0.88, HELL, METALL, o)
		t.zacke(0.5, 0.95, 0.3, e[1], e[2], 0.88, STAHL, METALL, o * grad(0, 90, 0))
	end
	for _, s in { -1, 1 } do t.q(0.56, 0.2, 0.2, 0.46 * s, 0.14, 1.1, GLUT, NEON, grad(0, 0, 20 * s)) end
end
function M.lastst(t) -- Letztes Aufbäumen: Der Panzer ist gerissen und glüht, die Faust geht trotzdem hoch
	for i, e in { { -1.25, -0.5, 1 }, { 1.25, -0.55, 0.95 }, { -0.75, 0.75, 0.9 }, { 0.55, 1.1, 0.95 } } do t.flamme(e[1], e[2], -0.9, e[3] * 1.25, grad(0, 0, 180 + (if i % 2 == 0 then -8 else 8))) end
	t.robo(0, -2.3, 0, 0.92, C(150, 62, 52), { augen = GLUT, arm = 172 })
	t.riss({ { -0.75, 0.05 }, { -0.45, -0.3 }, { -0.62, -0.62 }, { -0.25, -0.95 } }, 1.02, 0.11, GLUT)
	t.riss({ { -0.45, -0.3 }, { -0.1, -0.2 } }, 1.06, 0.09, GLUT)
	t.riss({ { 0.7, -0.05 }, { 0.5, -0.4 }, { 0.72, -0.7 } }, 0.92, 0.1, GLUT)
	t.riss({ { -0.35, 0.95 }, { -0.1, 0.72 } }, 0.66, 0.08, SCHWARZ, GLATT)
	for i, e in { { -1.9, 0.6 }, { -1.55, 1.75 }, { 1.95, 0.95 }, { 1.85, 1.95 } } do t.q(0.26, 0.2, 0.2, e[1], e[2], 0.2, if i % 2 == 0 then DUNKEL else C(150, 62, 52), METALL, grad(28 * i, 40 * i, 33 * i)) end
end
function M.pierce(t) -- Durchschlag: Kugel durch die Platte
	t.q(0.4, 3.9, 2.4, 0, 0, 0, STAHL, METALL)
	for i = 0, 5 do
		local w = i / 6 * math.pi * 2
		t.q(0.5, 0.45, 0.45, 0.35, math.sin(w) * 0.75, math.cos(w) * 0.75, HELL, METALL, grad(20, 0, 25))
	end
	t.patrone(1.3, 0, 0, 1.05, ORANGE, grad(0, 0, -90))
	t.z(1.7, 0.1, 0.24, 0, 0, GLUT, "x", NEON)
	t.schweif(-0.25, 0, 0.2, 2.5, 0.95, GLUT)
	t.schweif(-0.25, 0, 0.5, 1.7, 0.5, AKZENT)
end
function M.stun(t) -- Schockkugeln: Spulenkern hinter Glas, ringsum schlagen verästelte Entladungen heraus
	for i, w in { 40, 118, 163, 236, 317 } do
		local v = CFrame.Angles(0, 0, math.rad(w)) * Vector3.xAxis
		t.bogen(v * 0.95 + Vector3.new(0, 0, 0.35), v * (2.6 - 0.15 * (i % 2)) + Vector3.new(0, 0, 0.35), 11 + 7 * i, 0.13, CYAN, 4, 1)
	end
	t.k(1.15, 0, 0, 0, C(210, 240, 255), NEON)
	for i = -1, 1 do t.z(1.72 - 0.3 * math.abs(i), 0.16, 0, 0.48 * i, 0, GOLD, "y", METALL, grad(12, 0, 16)) end
	t.k(2.3, 0, 0, 0, C(52, 120, 255), GLATT, 0.55)
	t.bogen(Vector3.new(-0.75, 0.55, 1.12), Vector3.new(0.75, -0.5, 1.12), 5, 0.1, CYAN, 5, 1)
end
function M.medkit(t) -- Sanitäter: gepanzerter Reparaturkoffer mit leuchtender Energiezelle und zwei Nachfüll-Patronen
	local kasten = C(58, 68, 78)
	t.q(3.8, 2.3, 1.5, 0, -0.75, 0, kasten, METALL)
	t.q(3.9, 0.3, 1.6, 0, 0.42, 0, STAHL, METALL)
	for _, s in { -1, 1 } do
		for _, y in { 0.15, -1.65 } do t.q(0.6, 0.6, 1.64, 1.68 * s, y, 0, AKZENT, METALL) end
		t.z(0.62, 1.3, 1.15 * s, 1.15, 0, GRUEN, "y", NEON, nil, 0.1)
		t.z(0.8, 0.24, 1.15 * s, 0.62, 0, DUNKEL, "y", METALL)
		t.z(0.8, 0.3, 1.15 * s, 1.85, 0, HELL, "y", METALL)
		t.z(1.25, 0.34, 1.2 * s, -0.75, 0.75, HELL, "x", METALL)
		t.q(0.26, 0.55, 0.32, 0.52 * s, 0.85, 0, DUNKEL, METALL)
	end
	t.q(1.3, 0.26, 0.34, 0, 1.22, 0, DUNKEL, METALL)
	t.z(0.95, 2.1, 0, -0.75, 0.75, GRUEN, "x", NEON)
	t.z(0.45, 2.16, 0, -0.55, 1.05, C(226, 255, 232), "x", NEON)
	for i = -1, 1 do t.z(1.08, 0.12, 0.55 * i, -0.75, 0.75, DUNKEL, "x", METALL) end
end
function M.boots(t) -- Raketenstiefel: Düsen an der Ferse, Flammen nach unten
	for i, x in { -1.05, 1.05 } do
		stiefel(t, x, 0.1, ROT)
		for _, s in { -1, 1 } do
			t.z(0.5, 1.5, x + 0.72 * s, 0.2, -0.65, HELL, "y", METALL)
			t.k(0.5, x + 0.72 * s, 0.98, -0.65, ORANGE)
			t.z(0.66, 0.3, x + 0.72 * s, -0.65, -0.65, DUNKEL, "y", METALL)
		end
		t.flamme(x, -1.3, 0.3, 1)
		t.flamme(x + 0.72 * (if i == 1 then -1 else 1), -1.15, -0.65, 0.75)
	end
end
function M.triple(t) -- Dreifachsprung: Er stößt sich dreimal in der Luft ab, jeder Tritt lässt eine Druckwelle stehen
	t.robo(0.15, 0.35, 0, 0.55, ORANGE, { arm = 165 })
	for _, s in { -1, 1 } do t.flamme(0.15 + 0.33 * s, 0.3, 0.1, 0.42) end
	for i = 0, 2 do
		local farbe = ({ CYAN, BLAU, LILA })[i + 1]
		local y = -0.55 - 0.8 * i
		t.reif(CFrame.new(0.1 - 0.12 * i, y, 0) * grad(90, 0, 0), 1.75 - 0.32 * i, 0.16, farbe, 0.05 + 0.2 * i, 14)
		t.z(2.7 - 0.55 * i, 0.06, 0.1 - 0.12 * i, y, 0, farbe, "y", NEON, nil, 0.72 + 0.07 * i)
	end
end
function M.tank(t) -- Stahlhaut: Roboter ganz aus Stahl, auf seinem Schild ein Blechschädel
	t.robo(-0.55, -2.1, -0.5, 0.95, HELL, { mat = METALL, augen = AKZENT })
	t.q(2.1, 1.8, 0.35, 1, -0.2, 1.1, DUNKEL, METALL)
	t.zacke(2.1, 1.2, 0.35, 1, -1.1, 1.1, DUNKEL, METALL, grad(0, 0, 180))
	t.q(2.3, 0.24, 0.45, 1, 0.7, 1.1, HELL, METALL)
	for _, s in { -1, 1 } do
		t.q(0.2, 1.7, 0.45, 1 + 1.05 * s, -0.25, 1.1, HELL, METALL)
		t.stab(Vector3.new(1 + 1.05 * s, -1.05, 1.1), Vector3.new(1, -2.28, 1.1), 0.24, HELL, METALL)
		t.k(0.24, 1 + 0.8 * s, 0.4, 1.32, GOLD, METALL)
	end
	t.schaedel(1, -0.45, 1.08, 0.62, HELL, GLUT)
end
function M.chain(t) -- Kettenblitz: verästelte Entladung springt von einem Roboter auf den nächsten
	t.robo(-1.75, -2, 0, 0.58, ROT)
	t.robo(1.75, -2, 0, 0.58, LILA)
	t.bogen(Vector3.new(-1.6, 0.35, 0.3), Vector3.new(1.9, 0.35, 0.3), 23, 0.2, CYAN, 7, 5, 1.15)
	for _, x in { -1.6, 1.9 } do
		t.k(0.9, x, 0.35, 0.3, CYAN, NEON, 0.6)
		t.k(0.42, x, 0.35, 0.45, WEISS, NEON)
	end
end
function M.mines(t) -- Minenleger: Stachelmine mit rotem Auge, ihre Laserfäden tasten die Umgebung ab
	t.z(3.4, 0.6, 0, -1.35, 0, DUNKEL, "y", METALL)
	t.z(2.7, 0.55, 0, -0.9, 0, STAHL, "y", METALL)
	t.z(1.8, 0.5, 0, -0.5, 0, DUNKEL, "y", METALL)
	t.k(1.25, 0, -0.15, 0, SCHWARZ, METALL)
	t.k(0.95, 0.12, -0.02, 0.28, GLUT, NEON)
	t.k(0.4, 0.2, 0.05, 0.68, WEISS, NEON)
	for i = 0, 7 do
		local o = CFrame.Angles(0, i * math.pi / 4, 0) * grad(0, 0, -62)
		local p = CFrame.Angles(0, i * math.pi / 4, 0) * Vector3.new(1.3, -1.05, 0)
		t.zacke(0.62, 1.3, 0.34, p.X, p.Y, p.Z, HELL, METALL, o)
	end
	for _, e in { { -2.7, 1.5, 0.6 }, { 2.7, 1.25, 0.8 }, { 0.75, 2.6, 0 }, { -1.1, 2.4, 0.4 } } do
		local a, b = Vector3.new(0.12, 0.05, 0.3), Vector3.new(e[1], e[2], e[3])
		t.stab(a, b, 0.07, C(255, 190, 180), NEON)
		t.stab(a, b, 0.24, ROT, NEON, 0.65)
		t.k(0.2, e[1], e[2], e[3], ROT, NEON)
	end
end
function M.camper(t) -- Ruhepuls: Er steht reglos auf der Ladeplatte, grüne Ringe steigen an ihm hoch
	t.z(4.3, 0.42, 0, -2.25, 0, DUNKEL, "y", METALL)
	t.z(3.5, 0.46, 0, -2.25, 0, GRUEN, "y", NEON)
	t.z(3.1, 0.5, 0, -2.25, 0, SCHWARZ, "y", METALL)
	t.robo(0, -2, 0, 0.88, BLAU, { zu = true, augen = GRUEN })
	for i = 0, 2 do t.reif(CFrame.new(0, -1.35 + 1.15 * i, 0) * grad(90, 0, 0), 1.85 - 0.2 * i, 0.15 - 0.02 * i, GRUEN, 0.05 + 0.27 * i, 16) end
end
function M.bigshot(t) -- Kanonenkugel: glühend heiß, mit einem Feuerschweif wie ein Komet
	local hin = grad(0, 0, 127)
	for _, e: any in { { 2.5, 3.1, ROT, -0.5, 0.3 }, { 1.9, 2.5, GLUT, -0.1, 0.1 }, { 1.35, 1.9, ORANGE, 0.35, 0 }, { 0.8, 1.35, AKZENT, 0.75, 0 } } do
		t.zacke(e[1], e[2], 0.9, 0.45, 0.2, e[4], e[3], NEON, hin, e[5])
	end
	for _, w in { 100, 152 } do
		local r = grad(0, 0, w)
		local p = r * Vector3.new(0, 1.1, 0)
		t.zacke(0.7, 1.5, 0.5, 0.75 + p.X, 0.45 + p.Y, -0.3, GLUT, NEON, r * grad(0, 0, if w == 100 then 14 else -14), 0.15)
	end
	t.k(2.6, 0.85, 0.55, 0, SCHWARZ, METALL)
	t.k(0.5, 1.35, 1.3, 0.85, HELL, METALL)
	t.riss({ { 0, 0.35 }, { 0.4, 0.05 }, { 0.7, 0.35 }, { 1.05, -0.1 } }, 1.24, 0.12, GLUT)
	t.riss({ { 0.4, 0.05 }, { 0.35, -0.35 } }, 1.2, 0.1, GLUT)
	t.riss({ { 0.7, 0.35 }, { 0.85, 0.75 } }, 1.26, 0.09, GLUT)
end
function M.phoenix(t) -- Phönix: Feuervogel, die Schwingen bestehen aus Flammenfedern
	t.k(1.35, 0, 0.1, 0, GLUT)
	t.k(1, 0, -0.55, 0, ROT)
	t.k(0.95, 0, 1.15, 0.15, ORANGE)
	t.zacke(0.4, 0.66, 0.4, 0, 1.12, 0.5, AKZENT, METALL, grad(118, 0, 0))
	for _, s in { -1, 1 } do
		t.q(0.3, 0.13, 0.12, 0.22 * s, 1.28, 0.58, WEISS, NEON, grad(0, 0, 26 * s))
		t.stab(Vector3.new(0.4 * s, 0.3, -0.1), Vector3.new(1.3 * s, 0.95, -0.1), 0.44, GLUT, NEON)
		t.stab(Vector3.new(1.3 * s, 0.95, -0.1), Vector3.new(1.9 * s, 1.8, -0.1), 0.32, ORANGE, NEON)
		for i, e in { { 0.6, 0.35, 164, 1.3 }, { 0.95, 0.65, 150, 1.6 }, { 1.28, 0.95, 132, 1.65 }, { 1.52, 1.25, 111, 1.45 }, { 1.72, 1.55, 86, 1.15 }, { 1.9, 1.8, 44, 0.95 } } do
			local r = grad(0, 0, -e[3] * s)
			t.zacke(0.62, e[4], 0.18, e[1] * s, e[2], -0.12 - 0.05 * i, ({ ROT, ROT, GLUT, GLUT, ORANGE, AKZENT })[i], NEON, r)
			t.zacke(0.26, e[4] * 0.66, 0.1, e[1] * s, e[2], 0.06 - 0.05 * i, ({ ORANGE, ORANGE, AKZENT, AKZENT, WEISS, WEISS })[i], NEON, r)
		end
		t.zacke(0.46, 1.5, 0.18, 0.2 * s, -0.85, -0.1, ROT, NEON, grad(0, 0, 180 + 20 * s))
	end
	t.zacke(0.56, 1.85, 0.2, 0, -0.8, 0.02, ORANGE, NEON, grad(0, 0, 180))
	t.zacke(0.24, 1.2, 0.12, 0, -0.8, 0.16, AKZENT, NEON, grad(0, 0, 180))
	for i = -1, 1 do t.zacke(0.26, 0.85 - 0.18 * math.abs(i), 0.16, 0.15 * i, 1.5, 0, AKZENT, NEON, grad(0, 0, -26 * i)) end
end

-- ---------- Aufsätze, Rüstung, Münzen und Geschenk: Bilder für Level-Straße, Belohnung und Arsenal ----------
-- Jedes hat eine Nummer für Buehne.bild(kasten, "p", nr): Aufsatz = Platz × 10 + Stufe, Weste 50 + Stufe, Helm 60 + Stufe (Ziele.bildNr)
local SCHIENE, STAHLBLAU = C(74, 84, 110), C(50, 58, 80)
-- Lauf schräg im Bild: jedes Stück = { Ort auf der Achse, Dicke, Länge, Farbe, Material }
local function rohr(t: Bau, stuecke: { any })
	local w = math.rad(24)
	for _, s in stuecke do t.z(s[2], s[3], math.cos(w) * s[1], math.sin(w) * s[1], 0, s[4], "x", s[5] or METALL, grad(0, 0, 24)) end
end
local function schiene(t: Bau, y: number, zahn: number)
	t.q(4, 0.4, 1.1, 0, y, 0, SCHIENE, METALL)
	t.q(4.04, 0.1, 1.14, 0, y - zahn * 0.5, 0, GLUT, NEON) -- glühende Fuge
	for i = -2, 2 do t.q(0.42, 0.26, 1.2, i * 0.82, y + zahn, 0, HELL, METALL) end
end
local T: { [number]: (Bau) -> () } = {}
PB.TEILE = T
-- Gesten (81 bis 88, Reihenfolge wie shared/Gesten.luau): kleiner Roboter von vorn. Winkel in Grad: Arme 0 = hängt, 90 = zur Seite, 180 = hoch;
-- unterarm = Knick im Ellbogen; bein = Spreizung; kipp = der ganze Kerl gedreht; r = Größe
local function kerl(t: Bau, o: any)
	local r = o.r or 1
	local ganz = CFrame.new(o.x or 0, o.y or 0, 0) * grad(0, 0, o.kipp or 0)
	local function an(cf: CFrame): (number, number, number, CFrame)
		local w = ganz * cf
		return w.X, w.Y, w.Z, w.Rotation
	end
	local function quader(a: number, b: number, c: number, cf: CFrame, farbe: Color3, mat: Enum.Material?)
		local x, y, z, d = an(cf)
		t.q(a * r, b * r, c * r, x, y, z, farbe, mat, d)
	end
	local function kugel(d: number, cf: CFrame, farbe: Color3, mat: Enum.Material?)
		local x, y, z = an(cf)
		t.k(d * r, x, y, z, farbe, mat)
	end
	local function ort(x: number, y: number, z: number): CFrame return CFrame.new(x * r, y * r, z * r) end
	local neig = grad(0, 0, o.neig or 0) -- Oberkörper kippt zur Seite
	local rumpf = ort(0, -0.25, 0) * neig
	quader(1, 1.05, 0.7, rumpf * ort(0, 0.35, 0), o.farbe or CYAN)
	kugel(0.3, rumpf * ort(0, 0.42, 0.36), AKZENT, NEON)
	local kopf = rumpf * ort(0, 1.3, 0) * grad(0, 0, o.kopf or 0)
	quader(0.95, 0.72, 0.75, kopf, WEISS)
	quader(0.76, 0.34, 0.1, kopf * ort(0, 0, 0.38), DUNKEL)
	for _, s in { -1, 1 } do quader(0.27, 0.13, 0.08, kopf * ort(0.19 * s, 0.01, 0.44) * grad(0, 0, 20 * s), GLUT, NEON) end -- böser Blick
	quader(0.62, 0.16, 0.12, kopf * ort(0, -0.35, 0.36), STAHL, METALL)
	for i = -1, 1 do quader(0.06, 0.16, 0.04, kopf * ort(0.17 * i, -0.35, 0.43), DUNKEL) end
	quader(0.07, 0.36, 0.07, kopf * ort(0.26, 0.5, 0), STAHL)
	kugel(0.2, kopf * ort(0.26, 0.72, 0), ORANGE, NEON)
	for i, s in { -1, 1 } do
		local arm = (o.arm or { 20, 20 })[i]
		local knick = (o.unterarm or { 0, 0 })[i]
		local schulter = rumpf * ort(0.62 * s, 0.72, 0) * grad(0, 0, arm * s)
		quader(0.46, 0.34, 0.56, schulter * ort(0, 0, 0), ((o.farbe or CYAN) :: Color3):Lerp(SCHWARZ, 0.35), METALL)
		quader(0.26, 0.7, 0.26, schulter * ort(0, -0.35, 0), STAHL, METALL)
		local ell = schulter * ort(0, -0.68, 0) * grad(0, 0, knick * s)
		quader(0.3, 0.6, 0.3, ell * ort(0, -0.28, 0.02), o.farbe or CYAN)
		kugel(0.36, ell * ort(0, -0.62, 0.02), WEISS)
		local huefte = ort(0.28 * s, -0.42, 0) * grad(0, 0, (o.bein or { 6, 6 })[i] * s)
		quader(0.3, 0.72, 0.3, huefte * ort(0, -0.36, 0), STAHL, METALL)
		local knie = huefte * ort(0, -0.72, 0) * grad(0, 0, -(o.knie or { 6, 6 })[i] * s)
		quader(0.36, 0.62, 0.36, knie * ort(0, -0.26, 0), o.farbe or CYAN)
		quader(0.42, 0.2, 0.6, knie * ort(0, -0.62, 0.1), DUNKEL)
	end
end
T[81] = function(t: Bau) -- Winken: Unterarm und Hand ziehen zwei Nachbilder
	kerl(t, { arm = { 15, 150 }, unterarm = { 0, 25 }, neig = 4, kopf = 8, y = 0.05 })
	for i = 1, 2 do
		local r = grad(0, 0, -20 * i)
		local o = CFrame.new(0.86, 1.18, -0.1 * i) * r
		local hand = o * Vector3.new(-0.02, 0.72, 0)
		t.q(0.3, 0.62, 0.3, (o * Vector3.new(0, 0.32, 0)).X, (o * Vector3.new(0, 0.32, 0)).Y, -0.1 * i, CYAN, GLATT, r, 0.35 + 0.25 * i)
		t.k(0.36, hand.X, hand.Y, -0.1 * i, WEISS, GLATT, 0.35 + 0.25 * i)
	end
end
T[82] = function(t: Bau) -- Tanzen: auf der Leuchtfläche zwischen zwei Lautsprechern
	kerl(t, { arm = { 125, 60 }, unterarm = { 40, -70 }, neig = -12, kopf = 14, bein = { 24, 4 }, knie = { 30, 4 }, farbe = LILA, y = 0.12 })
	for i = 0, 5 do t.q(0.86, 0.12, 0.86, -1.1 + 0.55 * (i % 3) * 2 - (if i > 2 then 0.1 else 0), -1.95, if i > 2 then 0.45 else -0.45, ({ ROT, CYAN, AKZENT, LILA, GRUEN, ORANGE })[i + 1], NEON) end
	for _, s in { -1, 1 } do
		t.q(0.9, 2.3, 0.8, 2.05 * s, -0.8, -0.5, SCHWARZ, METALL)
		t.z(0.74, 0.12, 2.05 * s, -1.3, -0.08, STAHL, "z", METALL)
		t.z(0.46, 0.18, 2.05 * s, -1.3, -0.06, if s < 0 then ROT else CYAN, "z", NEON)
		t.z(0.52, 0.12, 2.05 * s, -0.2, -0.08, STAHL, "z", METALL)
		t.z(0.28, 0.18, 2.05 * s, -0.2, -0.06, if s < 0 then ROT else CYAN, "z", NEON)
	end
end
T[83] = function(t: Bau) -- Jubeln
	kerl(t, { arm = { 155, 155 }, bein = { 20, 20 }, knie = { 10, 10 }, farbe = GRUEN, y = 0.1 })
	for i, p: any in { { -1.7, 1.7 }, { 1.7, 1.75 }, { -1.9, 0.6 }, { 1.95, 0.55 }, { 0, 2.35 } } do t.q(0.22, 0.22, 0.1, p[1], p[2], 0, ({ AKZENT, ROT, CYAN, ORANGE, LILA })[i], NEON, grad(0, 0, i * 25)) end
end
T[84] = function(t: Bau) -- Verbeugen
	kerl(t, { neig = -52, kopf = -14, arm = { 60, -20 }, unterarm = { 0, -60 }, x = -0.35, y = 0.1, farbe = GOLD })
	-- den Zylinder in der Hand, im Licht zweier Scheinwerfer
	t.z(1.15, 0.12, -1.72, 1.4, 0.1, SCHWARZ, "y", METALL, grad(0, 0, 30))
	t.z(0.76, 0.8, -1.92, 1.76, 0.1, SCHWARZ, "y", METALL, grad(0, 0, 30))
	t.z(0.8, 0.16, -1.8, 1.54, 0.1, ROT, "y", NEON, grad(0, 0, 30))
	t.z(3.6, 0.16, -0.2, -2.1, 0, STAHLBLAU, "y", METALL)
	t.reif(CFrame.new(-0.2, -2.02, 0) * grad(90, 0, 0), 1.7, 0.1, ROT, 0.1, 14)
end
T[85] = function(t: Bau) -- Roboter-Tanz: alles im rechten Winkel, an den Gelenken glühen die Servos
	kerl(t, { arm = { 90, 90 }, unterarm = { 90, -90 }, bein = { 14, 14 }, knie = { 14, 14 }, farbe = STAHL })
	for _, s in { -1, 1 } do
		t.z(0.44, 0.44, 1.3 * s, 0.47, 0.02, ORANGE, "z", NEON)
		t.z(0.4, 0.5, 0.62 * s, 0.47, 0.02, ORANGE, "z", NEON)
		t.z(0.36, 0.48, 0.46 * s, -1.1, 0.02, ORANGE, "z", NEON)
		for i, e in { { 28, 1.1 }, { 58, 0.8 }, { 96, 1 }, { 132, 0.7 } } do t.zacke(0.2, e[2], 0.12, (1.55 + 0.1 * (i % 2)) * s, 0.5, 0, if i % 2 == 0 then AKZENT else ORANGE, NEON, grad(0, 0, -e[1] * s)) end -- Funken sprühen aus den Gelenken
	end
	t.z(2.8, 0.16, 0, -2, 0, STAHLBLAU, "y", METALL)
	t.reif(CFrame.new(0, -1.92, 0) * grad(90, 0, 0), 1.3, 0.1, ORANGE, 0.1, 12)
end
T[86] = function(t: Bau) -- Wirbelwind: Er dreht sich in einem Trichter aus Luftringen
	kerl(t, { arm = { 90, 90 }, bein = { 2, 2 }, knie = { 2, 2 }, farbe = CYAN, r = 0.9 })
	for i = 0, 4 do t.reif(CFrame.new(0.12 * math.sin(i * 1.9), -1.75 + 0.72 * i, 0) * grad(90 + 5 * (i % 2), 0, 6 * (i % 3 - 1)), 0.85 + 0.33 * i, 0.11, if i % 2 == 0 then CYAN else WEISS, 0.15 + 0.1 * i, 14) end
end
T[87] = function(t: Bau) -- Luftgitarre: zackige Gitarre, durchscheinend, weil sie nur in der Luft ist
	kerl(t, { arm = { 78, 28 }, unterarm = { 40, -75 }, neig = 10, kopf = -16, bein = { 22, 16 }, knie = { 14, 6 }, farbe = ROT })
	local r = grad(0, 0, -24)
	t.q(2.3, 0.2, 0.14, -0.75, 0.24, 0.6, AKZENT, NEON, r, 0.3)
	t.q(0.42, 0.36, 0.14, -1.98, 0.79, 0.6, ORANGE, NEON, r, 0.3)
	for _, s in { -1, 1 } do t.zacke(0.85, 1.55, 0.2, 0.28, -0.22, 0.62, GLUT, NEON, r * grad(0, 0, -90 + 27 * s), 0.35) end
	t.q(0.5, 0.36, 0.1, 0.42, -0.28, 0.76, WEISS, NEON, r, 0.2)
end
T[88] = function(t: Bau) -- Rückwärts-Salto: kopfüber in der Luft, die Flugbahn verglüht hinter ihm
	kerl(t, { kipp = 155, arm = { 60, 60 }, unterarm = { 40, 40 }, bein = { 40, 40 }, knie = { 80, 80 }, farbe = ORANGE, r = 0.85, y = 0.5 })
	for i = 0, 11 do
		local w = math.rad(262 + 15 * i)
		t.q(0.1 + 0.022 * i, 0.56, 0.1 + 0.022 * i, math.cos(w) * 2.05, math.sin(w) * 2.05, -0.5, if i < 6 then GLUT else AKZENT, NEON, CFrame.Angles(0, 0, w), 0.86 - 0.07 * i)
	end
	t.z(2.4, 0.16, 0.1, -2.25, 0, STAHL, "y", METALL)
	t.reif(CFrame.new(0.1, -2.1, 0) * grad(90, 0, 0), 1, 0.08, AKZENT, 0.35, 12)
end
T[10] = function(t: Bau) -- Kimme und Korn: schwere Klötze mit Leuchtpunkten
	schiene(t, -1.4, -0.28)
	t.q(1, 0.7, 1, 1.35, -0.9, 0, STAHLBLAU, METALL)
	t.zacke(0.8, 2.3, 0.34, 1.35, -0.6, 0, HELL, METALL)
	t.k(0.56, 1.35, 1.05, 0.1, ROT, NEON)
	for _, z in { -0.6, 0.6 } do t.q(0.7, 1.5, 0.16, 1.35, 0, z, STAHL, METALL, grad(0, 0, -8)) end
	t.q(1.1, 0.9, 1.7, -1.25, -0.8, 0, STAHLBLAU, METALL)
	for _, z in { -0.58, 0.58 } do
		t.q(0.8, 1.5, 0.5, -1.25, 0.3, z, STAHL, METALL)
		t.q(0.84, 0.16, 0.54, -1.25, 1.06, z, HELL, METALL)
		t.k(0.44, -1.25, 0.6, z + 0.2, ROT, NEON)
	end
end
T[11] = function(t: Bau) -- Rotpunkt: gepanzertes Fenster, darin glüht der Punkt
	schiene(t, -1.95, -0.24)
	t.q(2.9, 0.6, 1.4, 0, -1.45, 0, STAHLBLAU, METALL)
	for _, s in { -1, 1 } do
		t.q(0.4, 2.7, 1.1, 1.3 * s, 0, 0, C(58, 66, 90), METALL)
		t.q(0.7, 0.4, 1.1, 1.1 * s, 1.2, 0, C(58, 66, 90), METALL, grad(0, 0, -45 * s))
		t.k(0.26, 1.3 * s, -0.95, 0.58, HELL, METALL)
	end
	t.q(2.1, 0.4, 1.1, 0, 1.45, 0, C(58, 66, 90), METALL)
	t.q(1.7, 0.12, 1.14, 0, 1.45, 0, GLUT, NEON)
	t.q(2.3, 2.6, 0.08, 0, 0, 0, CYAN, GLATT, nil, 0.6)
	t.z(0.95, 0.06, 0, 0.05, 0.16, ROT, "z", NEON, nil, 0.55)
	t.k(0.56, 0, 0.05, 0.24, ROT, NEON)
	t.k(0.24, 0, 0.05, 0.46, WEISS, NEON)
	t.z(0.8, 0.5, 1.75, -1.3, 0, HELL, "x", METALL)
end
T[12] = function(t: Bau) -- Holo-Visier: Ring mit Punkt im großen Fenster
	schiene(t, -1.85, -0.2)
	t.q(3.2, 0.8, 1.6, 0, -1.4, 0, DUNKEL, METALL)
	for _, s in { -1, 1 } do t.q(0.34, 2.4, 1.3, 1.4 * s, 0.1, 0, SCHWARZ, METALL) end
	t.q(3.14, 0.34, 1.3, 0, 1.4, 0, SCHWARZ, METALL)
	t.q(2.5, 2.3, 0.08, 0, 0.1, 0, CYAN, GLATT, nil, 0.7)
	ring(t, 0.75, 0, 360, 0.14, ROT, 0.2)
	t.k(0.3, 0, 0.1, 0.2, ROT, NEON)
	for i, f in { GRUEN, AKZENT } do t.q(0.36, 0.24, 0.12, -1.1 + i * 0.55, -1.4, 0.84, f, NEON) end
end
T[13] = function(t: Bau) -- Zielfernrohr
	schiene(t, -1.35, -0.24)
	for _, s in { -1, 1 } do t.q(0.4, 1, 1.1, 0.75 * s, -0.75, 0, STAHL, METALL) end
	t.z(1.05, 3.2, 0, 0.2, 0, DUNKEL, "x", METALL)
	t.z(1.75, 1, 1.75, 0.2, 0, SCHWARZ, "x", METALL)
	t.z(1.4, 0.8, -1.8, 0.2, 0, SCHWARZ, "x", METALL)
	t.z(1.5, 0.1, 2.27, 0.2, 0, CYAN, "x", NEON)
	t.z(0.66, 0.6, 0, 0.95, 0, STAHL, "y", METALL)
	t.z(0.66, 0.6, 0, 0.2, 0.75, STAHL, "z", METALL)
	t.z(1.79, 0.14, 1.45, 0.2, 0, GOLD, "x", METALL)
end
T[20] = function(t: Bau) -- kurzer Lauf: bulliger Stummel, an der Mündung glüht es
	rohr(t, { { -0.1, 1.05, 2.8, STAHL }, { -1.6, 1.7, 1, STAHLBLAU }, { -1.02, 1.76, 0.14, HELL }, { 1.4, 1.5, 0.9, STAHLBLAU }, { 1.24, 1.56, 0.14, GLUT, NEON }, { 1.6, 1.56, 0.14, GLUT, NEON }, { 1.86, 0.86, 0.08, SCHWARZ },
		{ -0.55, 1.2, 0.2, SCHWARZ }, { -0.1, 1.2, 0.2, SCHWARZ }, { 0.35, 1.2, 0.2, SCHWARZ } })
	t.zacke(0.4, 0.55, 0.2, 1.05, 1.18, 0, HELL, METALL, grad(0, 0, 24))
end
T[21] = function(t: Bau) -- Langer Lauf: Kühlrippen über die ganze Länge, vorn eine Mündungsbremse
	rohr(t, { { 0.1, 0.6, 4.2, STAHL }, { -1.95, 1.15, 0.8, DUNKEL }, { 2, 0.95, 0.75, DUNKEL }, { 1.86, 1, 0.12, GLUT, NEON }, { 2.14, 1, 0.12, GLUT, NEON }, { 2.4, 0.5, 0.06, SCHWARZ } })
	local w = math.rad(24)
	for i = 0, 6 do t.z(0.86, 0.12, math.cos(w) * (-1.25 + 0.4 * i), math.sin(w) * (-1.25 + 0.4 * i), 0, if i % 2 == 0 then HELL else DUNKEL, "x", METALL, grad(0, 0, 24)) end
end
T[22] = function(t: Bau) -- Kompensator: Schlitze, aus denen es glüht
	rohr(t, { { -1, 0.6, 2.2, STAHL }, { -1.95, 1.1, 0.6, DUNKEL }, { 1, 1.35, 2, DUNKEL }, { 0.45, 1.4, 0.2, ORANGE, NEON }, { 1, 1.4, 0.2, ORANGE, NEON }, { 1.55, 1.4, 0.2, ORANGE, NEON }, { 2.02, 0.8, 0.1, SCHWARZ } })
end
T[23] = function(t: Bau) -- Schalldämpfer: dickes Rohr mit Riffeln, zwei roten Ringen und dunkler Mündung
	rohr(t, { { -1.95, 0.75, 1.1, STAHL }, { 0.45, 1.7, 3.5, C(44, 50, 70), METALL }, { -1.36, 1.8, 0.26, HELL }, { 2.25, 1.8, 0.26, HELL }, { -0.7, 1.76, 0.14, GLUT, NEON }, { 1.55, 1.76, 0.14, GLUT, NEON },
		{ -0.15, 1.78, 0.12, STAHL }, { 0.25, 1.78, 0.12, STAHL }, { 0.65, 1.78, 0.12, STAHL }, { 1.05, 1.78, 0.12, STAHL }, { 2.4, 0.8, 0.06, SCHWARZ } })
end
T[30] = function(t: Bau) -- Magazin, davor zwei lose Patronen
	magazin(t, -0.35, 0, 1.25)
	t.patrone(1.35, -1.15, 0.5, 0.72, ORANGE, grad(0, 0, -10))
	t.patrone(1.95, -1.5, 0.9, 0.6, ORANGE, grad(0, 0, -68))
end
T[31] = function(t: Bau) -- Erweitertes Magazin: lang und gebogen, durch die Schlitze sieht man die Patronen
	local x, y = -0.75, 1.35
	for i = 0, 4 do
		local w = math.rad(4 + 9 * i)
		local r = CFrame.Angles(0, 0, w)
		t.q(1.45, 0.86, 1, x, y, 0, if i % 2 == 0 then DUNKEL else DUNKEL:Lerp(STAHL, 0.2), METALL, r)
		t.q(0.9, 0.34, 0.1, x, y, 0.52, SCHWARZ, nil, r)
		t.q(0.8, 0.2, 0.1, x, y, 0.56, AKZENT, NEON, r)
		x, y = x + math.sin(w + 0.08) * 0.8, y - math.cos(w + 0.08) * 0.8
	end
	t.q(1.7, 0.3, 1.24, x - 0.12, y + 0.24, 0, ROT, METALL, grad(0, 0, 44))
	t.patrone(-0.78, 2.02, 0.1, 0.6, ORANGE, grad(0, 0, 90))
end
T[32] = function(t: Bau) -- Schnellmagazin: zwei Magazine zusammengeklebt
	magazin(t, -0.85, 0.35, 0.85)
	magazin(t, 0.75, -0.25, 0.85)
	t.q(3, 0.5, 1.2, -0.05, -0.35, 0, AKZENT, nil, grad(0, 0, 6))
end
T[33] = function(t: Bau) -- Trommelmagazin
	t.q(1.1, 1.4, 1, 0, 1.45, 0, DUNKEL, METALL)
	t.z(3.3, 1.1, 0, -0.45, 0, DUNKEL, "z", METALL)
	t.z(2.6, 1.2, 0, -0.45, 0, STAHL, "z", METALL)
	for i = 1, 8 do
		local w = i / 8 * math.pi * 2
		t.z(0.46, 1.32, math.cos(w) * 0.92, -0.45 + math.sin(w) * 0.92, 0, GOLD, "z", METALL)
	end
	t.z(0.7, 1.36, 0, -0.45, 0, ROT, "z")
	t.patrone(0, 2.15, 0, 0.5, ORANGE, grad(0, 0, 90))
end
T[40] = function(t: Bau) -- blanke Schiene: zwei Lagen Stahl, von vier Bolzen gehalten
	t.q(4.4, 0.5, 1.5, 0, 0.55, 0, STAHLBLAU, METALL)
	t.q(3.6, 0.3, 1.7, 0, 0.95, 0, SCHIENE, METALL)
	t.q(4.44, 0.14, 1.54, 0, 0.32, 0, GLUT, NEON)
	for i = -2, 2 do
		t.q(0.52, 0.5, 1.5, i * 0.92, 0, 0, HELL, METALL)
		t.q(0.52, 0.2, 1.7, i * 0.92, -0.3, 0, STAHL, METALL)
	end
	for _, s in { -1, 1 } do
		t.z(0.5, 0.2, 1.2 * s, 0.95, 0.86, HELL, "z", METALL)
		t.z(0.24, 0.24, 1.2 * s, 0.95, 0.88, SCHWARZ, "z", METALL)
	end
end
T[41] = function(t: Bau) -- Vordergriff: Rillen für die Finger, unten ein Dorn
	schiene(t, 1.65, -0.28)
	t.q(1.8, 0.6, 1.3, 0, 1.1, 0, STAHLBLAU, METALL)
	t.z(1.25, 2.4, 0, -0.25, 0, C(52, 58, 80), "y")
	for i = 0, 3 do t.z(1.42, 0.24, 0, 0.6 - i * 0.56, 0, if i % 2 == 0 then STAHL else ROT, "y", METALL) end
	t.z(1.5, 0.34, 0, -1.5, 0, STAHLBLAU, "y", METALL)
	t.zacke(0.9, 0.85, 0.5, 0, -1.66, 0, HELL, METALL, grad(0, 0, 180))
	for _, s in { -1, 1 } do t.k(0.26, 0.6 * s, 1.1, 0.68, HELL, METALL) end
end
T[42] = function(t: Bau) -- Laser: brennt ein Loch in die Luft
	schiene(t, 1.25, 0.26)
	t.q(2.4, 1.4, 1.3, -1, 0.3, 0, STAHLBLAU, METALL)
	t.q(1.5, 0.16, 1.34, -1.2, 0.72, 0, GLUT, NEON)
	for i = 0, 2 do t.q(0.16, 0.7, 0.1, -1.7 + i * 0.32, 0.1, 0.66, SCHWARZ) end
	t.z(0.94, 0.5, 0.4, 0.3, 0, HELL, "x", METALL)
	t.z(0.56, 1.8, 1.35, 0.3, 0, ROT, "x", NEON, nil, 0.6)
	t.z(0.24, 1.8, 1.35, 0.3, 0.1, WEISS, "x", NEON)
	t.k(1, 2.1, 0.3, 0, ROT, NEON, 0.35)
	t.k(0.5, 2.1, 0.3, 0.3, WEISS, NEON)
	for i, e in { { 40, 0.95 }, { 118, 0.75 }, { 200, 0.9 }, { 262, 0.65 }, { -28, 0.8 } } do t.zacke(0.3, e[2], 0.12, 2.1, 0.3, 0.05, if i % 2 == 0 then ORANGE else ROT, NEON, grad(0, 0, e[1])) end
	t.q(0.4, 0.3, 0.12, -0.3, 0.1, 0.67, GRUEN, NEON)
end
T[43] = function(t: Bau) -- Leichtgriff: Gerippe aus Streben, innen leuchtet der Kern
	schiene(t, 1.6, -0.26)
	t.q(2.1, 0.3, 0.9, -0.1, 1.15, 0, STAHL, METALL)
	for _, x in { -0.85, 0.65 } do t.q(0.32, 3, 0.75, x - 0.36, -0.35, 0, HELL, METALL, grad(0, 0, -13)) end
	for i = 0, 3 do t.stab(Vector3.new(-1.02 - 0.17 * i, 0.72 - 0.72 * i, 0), Vector3.new(0.18 - 0.17 * i, 0.12 - 0.72 * i, 0), 0.2, if i % 2 == 0 then STAHL else HELL, METALL) end
	t.q(1.9, 0.34, 0.85, -0.82, -1.85, 0, DUNKEL, METALL, grad(0, 0, 0))
	t.stab(Vector3.new(-0.2, 0.95, -0.2), Vector3.new(-0.85, -1.7, -0.2), 0.3, CYAN, NEON)
end
-- Westen: gleicher Schnitt, je Stufe mehr Panzer
local function weste(t: Bau, stoff: Color3, platte: Color3, mat: Enum.Material?)
	t.q(2.6, 2.7, 1.1, 0, -0.35, 0, stoff, Enum.Material.Leather)
	for _, s in { -1, 1 } do
		t.q(0.75, 1, 1.12, 0.92 * s, 1.35, 0, stoff:Lerp(SCHWARZ, 0.3), Enum.Material.Leather)
		t.q(0.3, 2, 1.16, 1.32 * s, -0.5, 0, stoff:Lerp(SCHWARZ, 0.45))
	end
	t.q(1.9, 1.25, 0.36, 0, 0.25, 0.6, platte, mat)
	t.q(2.7, 0.3, 1.2, 0, -1.5, 0, SCHWARZ)
	t.q(0.5, 0.4, 0.2, 0, -1.5, 0.62, GOLD, METALL)
end
T[51] = function(t: Bau) -- Leichte Weste: Stoff mit Taschen voller Patronen, Kratzer quer über die Brust
	weste(t, C(104, 128, 92), C(140, 166, 122))
	for i = -1, 1 do
		t.q(0.76, 0.72, 0.4, i * 0.84, -0.9, 0.7, C(74, 94, 64), Enum.Material.Leather)
		t.patrone(i * 0.84, -0.42, 0.72, 0.42, ORANGE)
		t.zacke(0.16, 1.05, 0.08, i * 0.4 + 0.24, 0.84, 0.8, SCHWARZ, nil, grad(0, 0, 155))
	end
end
T[52] = function(t: Bau) -- Schwere Weste: Stahlplatten
	weste(t, C(70, 90, 132), HELL, METALL)
	for _, s in { -1, 1 } do t.q(1.15, 0.8, 0.4, 0.62 * s, -0.85, 0.66, STAHL, METALL) end
	for _, x in { -0.75, 0.75 } do for _, y in { -0.15, 0.65 } do t.k(0.24, x, y, 0.8, GOLD, METALL) end end
	for _, s in { -1, 1 } do -- Schulterplatten mit Dorn, auf der Brust ein kalter Blick
		t.q(1.15, 0.42, 1.4, 1.2 * s, 1.72, 0, STAHL, METALL, grad(0, 0, -18 * s))
		t.zacke(0.42, 0.8, 0.4, 1.4 * s, 1.84, 0, HELL, METALL, grad(0, 0, -28 * s))
		t.q(0.62, 0.2, 0.1, 0.36 * s, 0.25, 0.82, CYAN, NEON, grad(0, 0, 20 * s))
	end
end
T[53] = function(t: Bau) -- Kampfpanzer: Schulterpanzer, Kern
	weste(t, C(96, 40, 44), C(196, 58, 54), METALL)
	for _, s in { -1, 1 } do
		t.k(1.5, 1.6 * s, 1.35, 0, C(196, 58, 54), METALL)
		t.q(0.26, 1.3, 1.5, 1.6 * s, 1.5, 0, GOLD, METALL)
		t.q(1.15, 0.8, 0.44, 0.62 * s, -0.85, 0.66, DUNKEL, METALL)
	end
	t.z(1, 0.3, 0, 0.3, 0.74, GOLD, "z", METALL)
	t.z(0.7, 0.36, 0, 0.3, 0.76, ORANGE, "z", NEON)
end
T[61] = function(t: Bau) -- Gefechtshelm mit Visier
	t.k(3.3, 0, 0.1, 0, C(104, 128, 92), METALL)
	t.q(3.1, 0.9, 2.6, 0, -1.05, -0.2, C(84, 106, 74), METALL)
	t.q(2.5, 0.85, 0.5, 0, -0.2, 1.45, SCHWARZ)
	t.q(2.2, 0.55, 0.2, 0, -0.2, 1.72, CYAN, NEON)
	t.q(0.5, 0.3, 2.6, 0, 1.68, 0, DUNKEL, METALL)
	for _, s in { -1, 1 } do t.z(1, 0.4, 1.6 * s, -0.4, 0, DUNKEL, "x", METALL) end
	t.z(0.5, 0.6, 1.25, 0.95, 0.9, HELL, "z", METALL)
	t.z(0.4, 0.1, 1.25, 0.95, 1.22, AKZENT, "z", NEON)
end
T[70] = function(t: Bau) -- Münzen: knallgelb mit orangem Rand
	local AKZENT, GOLD = C(255, 214, 0), C(255, 132, 0)
	for i = 0, 3 do t.z(2, 0.34, -0.75 + (i % 2) * 0.12, -1.7 + i * 0.4, 0, if i % 2 == 0 then GOLD else AKZENT, "y", METALL) end
	t.z(1.7, 0.34, 1, -1.7, 0.7, AKZENT, "y", METALL)
	t.z(2.5, 0.36, 0.55, 0.65, 0.3, GOLD, "z", METALL)
	t.z(2, 0.42, 0.55, 0.65, 0.3, AKZENT, "z", METALL)
	t.schaedel(0.55, 0.62, 0.34, 0.6, GOLD, ROT) -- der Schädel von der Münze (wie in Werk.wert)
end
T[71] = function(t: Bau) -- Geschenk: Die Panzerkiste beißt – Deckel mit Zähnen, darin glüht es und lauert
	local kante = C(38, 26, 62)
	t.q(3.2, 1.7, 2.4, 0, -1.2, 0, C(112, 62, 190), METALL)
	t.q(3, 0.5, 2.2, 0, -0.2, 0, GLUT, NEON)
	t.q(3.4, 0.24, 2.6, 0, -0.42, 0, kante, METALL)
	t.q(3.4, 0.24, 2.6, 0, -2, 0, kante, METALL)
	for _, s in { -1, 1 } do
		t.q(0.5, 1.8, 2.6, 1.05 * s, -1.2, 0, ROT, METALL)
		t.q(0.56, 1.0, 2.7, 1.05 * s, 0.98 + 0.1 * s, -0.1, ROT, METALL, grad(-10, 0, 5))
		t.q(0.62, 0.26, 0.1, 0.42 * s, 0.98, 1.2, AKZENT, NEON, grad(-10, 0, 5 + 20 * s)) -- Augen
		t.zacke(0.62, 1, 0.3, 0.42 * s, 1.5, 0, ROT, METALL, grad(0, 0, -34 * s)) -- Schleife aus Klingen
	end
	t.q(3.4, 0.9, 2.5, 0, 0.98, -0.1, C(146, 88, 232), METALL, grad(-10, 0, 5))
	for i = -2, 2 do
		t.zacke(0.42, 0.52, 0.2, i * 0.6, 0.5 + i * 0.05, 1.06, WEISS, nil, grad(0, 0, 180))
		if i % 2 == 0 then t.zacke(0.36, 0.4, 0.2, i * 0.6 + 0.3, -0.36, 1.16, WEISS) end
	end
	t.z(0.7, 0.3, 0, -1.1, 1.26, GOLD, "z", METALL)
	t.z(0.3, 0.36, 0, -1.1, 1.28, SCHWARZ, "z", METALL)
end
T[72] = function(t: Bau) -- Abzeichen: neuer Rang (Schädel aus Stahl auf goldenem Zackenrad, am Band)
	for _, s in { -1, 1 } do t.q(0.95, 2.2, 0.3, 0.55 * s, 1.25, -0.25, if s < 0 then ROT else C(38, 42, 58), nil, grad(0, 0, 24 * s)) end
	for i = 0, 11 do
		local r = grad(0, 0, i * 30)
		local p = r * Vector3.new(0, 1.3, 0)
		t.zacke(0.62, 0.42, 0.34, p.X, p.Y - 0.6, 0, AKZENT, METALL, r)
	end
	t.z(2.75, 0.4, 0, -0.6, 0, GOLD, "z", METALL)
	t.z(2.25, 0.5, 0, -0.6, 0, C(70, 40, 14), "z", METALL)
	t.schaedel(0, -0.5, 0.05, 0.82, HELL, GLUT)
end
PB.RAKETE = 100 -- Bild 101, 102 …: die Raketen des Raketenkriegs (Nummern wie in RaketenDaten)
function PB.gibt(nr: number): boolean return T[nr] ~= nil or nr > PB.RAKETE end
Buehne.teil = function(vp: any, nr: number): any
	if nr > PB.RAKETE then return Raketenbild.zeichnen(vp, nr - PB.RAKETE) end
	local bauen = T[nr]
	if not bauen then return nil end
	local m = Instance.new("Model")
	bauen(werkzeug(m))
	m.Parent = vp
	return { mitte = Vector3.zero, weit = 12.4, winkel = math.pi - 0.38, hoch = 2.6 }
end

-- ---------- Ins Bild bringen ----------
local WEIT, HOCH, WINKEL = 12, 2.6, 0.38
type Sicht = { ziel: Vector3, fov: number }
type Lage = { kam: Camera, vp: any, ab: number, ziel: Vector3 }
local schwenkt: { Lage } = {}
local lauf: RBXScriptConnection? = nil
local function blick(winkel: number, ziel: Vector3): CFrame
	return CFrame.lookAt(ziel + Vector3.new(math.sin(winkel) * WEIT, HOCH, math.cos(winkel) * WEIT), ziel)
end
local function kamera(kam: Camera, winkel: number, ziel: Vector3)
	kam.CFrame = blick(winkel, ziel)
end
-- Einpassen: Die Kamera rückt und zoomt, bis das Modell den Kasten zu gut neun Zehnteln füllt (früher blieb oft die Hälfte leer).
-- Schein und Rauch (durchscheinend) dürfen über den Rand laufen. Bei schwenkenden Bildern zählen beide Enden des Schwenks mit.
PB.FUELLT = 0.92
local function einpassen(m: Model, winkel: { number }): Sicht
	local punkte: { Vector3 } = {}
	for _, p: any in m:GetChildren() do
		if p.Transparency >= 0.5 then continue end
		local g: Vector3 = p.Size / 2
		if p:IsA("WedgePart") or p.Shape == Enum.PartType.Block then
			for i = 0, 7 do
				local y, z = if i % 4 < 2 then -1 else 1, if i < 4 then -1 else 1
				if not (y == 1 and z == -1 and p:IsA("WedgePart")) then table.insert(punkte, p.CFrame * Vector3.new(if i % 2 == 0 then -g.X else g.X, g.Y * y, g.Z * z)) end
			end
		else -- Kugel oder Walze: acht Punkte auf dem Rand je Ende
			local rund = p.Shape == Enum.PartType.Ball
			for i = 0, 7 do
				local y, z = math.cos(i * math.pi / 4) * g.Y, math.sin(i * math.pi / 4) * g.Z
				if rund then
					table.insert(punkte, p.Position + Vector3.new(y, z, 0))
				else
					for _, x in { -g.X, g.X } do table.insert(punkte, p.CFrame * Vector3.new(x, y, z)) end
				end
			end
		end
	end
	local ziel, fov = Vector3.zero, 26
	if #punkte == 0 then return { ziel = ziel, fov = fov } end
	for _ = 1, 3 do
		local x0, x1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge
		for _, w in winkel do
			local kam = blick(w, ziel):Inverse()
			for _, p in punkte do
				local s = kam * p
				local x, y = s.X / -s.Z, s.Y / -s.Z
				x0, x1, y0, y1 = math.min(x0, x), math.max(x1, x), math.min(y0, y), math.max(y1, y)
			end
		end
		local mitte = blick(if #winkel > 1 then 0 else winkel[1], ziel)
		ziel += (mitte.RightVector * (x0 + x1) + mitte.UpVector * (y0 + y1)) / 2 * WEIT
		fov = math.clamp(math.deg(2 * math.atan(math.max(x1 - x0, y1 - y0) / 2 / PB.FUELLT)), 14, 34)
	end
	return { ziel = ziel, fov = fov }
end
-- Jedes Bild wird nur einmal gerechnet und danach kopiert: Karte, Anzeige und Menü bauen dasselbe Modell sonst jedes Mal neu
type Fertig = { m: Model, ruhig: Sicht?, bewegt: Sicht? }
local fertig: { [string]: Fertig } = {}
local function schwenken()
	local jetzt = os.clock()
	for i = #schwenkt, 1, -1 do
		local l = schwenkt[i]
		if not l.vp.Parent or not l.vp:IsDescendantOf(game) then
			table.remove(schwenkt, i)
		else
			kamera(l.kam, WINKEL * math.cos((jetzt - l.ab) * 1.3), l.ziel)
		end
	end
	if #schwenkt == 0 and lauf then
		lauf:Disconnect()
		lauf = nil
	end
end
-- Legt das Bild der Fähigkeit in den Kasten. bewegt = leicht hin und her schwenken (nicht auf „Niedrig“). Unbekannte Fähigkeit: kein Bild.
function PB.bild(kasten: any, id: string, bewegt: boolean?): any
	local bauen = M[id]
	if not bauen then return nil end
	local vp, kam = Buehne.viewport(nil, kasten.ZIndex)
	vp.Name = "PerkBild"
	-- weniger Grundlicht als im Menü und das Licht von links vorn: helle Vorderseiten, dunkle Flanken, die Kanten stehen heraus
	vp.Ambient, vp.LightColor, vp.LightDirection = C(120, 128, 152), C(255, 246, 228), Vector3.new(0.5, -0.8, -1)
	local f: Fertig = fertig[id]
	if not f then
		local m = Instance.new("Model")
		bauen(werkzeug(m))
		local neues: Fertig = { m = m, ruhig = nil, bewegt = nil }
		fertig[id] = neues
		f = neues
	end
	f.m:Clone().Parent = vp
	local lebt = bewegt == true and Leistung.stufe > 1
	local sicht = if lebt then f.bewegt or einpassen(f.m, { -WINKEL, 0, WINKEL }) else f.ruhig or einpassen(f.m, { WINKEL })
	if lebt then f.bewegt = sicht else f.ruhig = sicht end
	kam.FieldOfView = sicht.fov
	kamera(kam, WINKEL, sicht.ziel)
	vp.Parent = kasten
	if lebt then
		table.insert(schwenkt, { kam = kam, vp = vp, ab = os.clock(), ziel = sicht.ziel })
		if not lauf then lauf = RunService.RenderStepped:Connect(schwenken) end
	end
	return vp
end

return PB
