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

-- ---------- Die Modelle ----------
local M: { [string]: (Bau) -> () } = {}
PB.MODELLE = M
function M.hp(t) -- Panzerplatten: geschichteter Brustpanzer mit glühendem Kern und Dornen auf den Schultern
	t.q(3.1, 2.3, 0.6, 0, 0.6, -0.35, DUNKEL, METALL)
	for _, s in { -1, 1 } do
		t.q(1.5, 1.35, 0.5, 0.8 * s, 0.95, 0.02, HELL, METALL, grad(0, 10 * s, -7 * s))
		t.k(1.3, 1.8 * s, 1.3, -0.15, ROT, METALL)
		t.zacke(0.6, 0.95, 0.5, 1.95 * s, 1.65, -0.15, HELL, METALL, grad(0, 0, -30 * s))
		for _, y in { 0.5, 1.45 } do t.k(0.26, 1.3 * s, y, 0.28, GOLD, METALL) end
	end
	for i = 0, 2 do t.q(2.5 - 0.42 * i, 0.56, 0.5, 0, -0.2 - 0.62 * i, 0.02, if i % 2 == 0 then STAHL else HELL, METALL) end
	t.zacke(1.1, 0.75, 0.4, 0, -1.75, 0, STAHL, METALL, grad(0, 0, 180))
	t.z(1.3, 0.4, 0, 0.85, 0.3, DUNKEL, "z", METALL)
	t.z(0.94, 0.46, 0, 0.85, 0.32, GRUEN, "z", NEON)
	t.z(0.42, 0.52, 0, 0.85, 0.34, WEISS, "z", NEON)
	for i = 0, 2 do t.q(0.07, 0.95 - 0.14 * i, 0.06, -1.1 + 0.2 * i, 0.98, 0.33, SCHWARZ, nil, grad(0, 0, -26)) end
end
function M.rate(t) -- Schnellfeuer: drei Geschosse hintereinander, jedes zieht Glut nach
	for i, y in { 1.4, 0, -1.4 } do
		local x = 1.35 - (i % 2) * 0.75
		t.geschoss(x, y, 0, 1.05, ORANGE)
		t.schweif(x - 0.9, y, 0, 2.6 - 0.75 * (1 - i % 2), 0.7, GLUT)
		t.schweif(x - 0.9, y, 0.22, 1.5, 0.36, AKZENT)
	end
end
function M.dmg(t) -- Großkaliber: riesige neben kleiner Patrone
	t.patrone(0.55, -0.2, 0, 1.95, ROT)
	t.patrone(-1.6, -1.35, 0.5, 0.75, ORANGE)
end
function M.spd(t) -- Turbobeine
	for i, s in { 1, -1 } do
		local z, f = 0.6 * s, if i == 1 then BLAU else BLAU:Lerp(SCHWARZ, 0.25)
		t.k(1, 0.1, 1.5, z, HELL, METALL)
		t.q(0.7, 1.6, 0.7, 0.1 + 0.55 * s, 0.75, z, f, nil, grad(0, 0, 38 * s))
		t.k(0.8, 0.1 + 1.05 * s, 0.05, z, HELL, METALL)
		t.q(0.6, 1.5, 0.6, if s == 1 then 0.95 else -1.5, if s == 1 then -0.75 else -0.25, z, f, nil, grad(0, 0, if s == 1 then -14 else -66))
		t.q(1.3, 0.45, 0.8, if s == 1 then 1.05 else -2.05, if s == 1 then -1.55 else -0.25, z, ROT, nil, grad(0, 0, if s == 1 then 0 else -66))
	end
	for i = 0, 2 do t.schweif(-0.55 - 0.1 * i, 1.75 - 0.6 * i, 0.3, 2.2 - 0.35 * i, 0.3, CYAN) end
	t.flamme(-2.3, -0.7, -0.6, 0.62, grad(0, 0, -66))
end
function M.bspd(t) -- Hochdrucklauf mit Druckanzeige: aus der Mündung schlägt Feuer, davor stehen Druckwellen
	t.z(1.1, 3.2, -0.75, -0.7, 0, STAHL, "x", METALL)
	for i = 0, 3 do t.z(1.4, 0.25, -2 + i * 0.75, -0.7, 0, DUNKEL, "x", METALL) end
	t.z(1.5, 0.6, 0.95, -0.7, 0, ROT, "x", METALL)
	t.z(0.4, 0.9, -0.8, 0.1, 0, GOLD, "y", METALL)
	t.z(1.9, 0.4, -0.8, 1.1, 0.1, GOLD, "z", METALL)
	t.z(1.6, 0.44, -0.8, 1.1, 0.12, WEISS, "z")
	for i = 0, 6 do
		local w = math.rad(210 - i * 40)
		t.q(0.2, 0.07, 0.06, -0.8 + math.cos(w) * 0.62, 1.1 + math.sin(w) * 0.62, 0.36, if i > 4 then ROT else SCHWARZ, nil, CFrame.Angles(0, 0, w))
	end
	t.q(0.13, 0.8, 0.1, -0.56, 1.28, 0.4, ROT, NEON, grad(0, 0, -52))
	t.zacke(1.25, 1.6, 0.9, 1.25, -0.7, 0, GLUT, NEON, grad(0, 0, -90), 0.3)
	t.zacke(0.8, 1.15, 0.7, 1.25, -0.7, 0.3, AKZENT, NEON, grad(0, 0, -90))
	t.reif(CFrame.new(1.75, -0.7, 0) * grad(0, 90, 0), 1.05, 0.1, CYAN, 0.25, 14)
	t.reif(CFrame.new(2.4, -0.7, 0) * grad(0, 90, 0), 0.7, 0.08, CYAN, 0.5, 12)
end
function M.regen(t) -- Selbstreparatur: Ein Greifarm schweißt den Riss in der Panzerplatte zu
	t.q(3.9, 2.5, 0.4, -0.3, -0.95, -0.1, STAHL, METALL, grad(0, 0, 3))
	for _, e in { { -2, 0 }, { 1.4, 0.18 }, { -1.9, -2 }, { 1.5, -1.8 } } do t.k(0.3, e[1], e[2], 0.14, GOLD, METALL) end
	t.riss({ { 0.35, -0.95 }, { 0.75, -1.35 }, { 1, -1.2 }, { 1.45, -1.75 } }, 0.12, 0.13, SCHWARZ, GLATT) -- noch offen
	t.riss({ { -1.9, -0.55 }, { -1.45, -0.95 }, { -1.1, -0.62 }, { -0.7, -1.05 } }, 0.14, 0.2, ROT) -- kühlt schon ab
	t.riss({ { -0.7, -1.05 }, { -0.35, -0.72 }, { 0, -1.02 }, { 0.35, -0.95 } }, 0.16, 0.24, ORANGE)
	t.k(0.9, 0.35, -0.95, 0.25, CYAN, NEON, 0.5)
	t.k(0.42, 0.35, -0.95, 0.4, WEISS, NEON)
	-- der Arm
	local spitze, hand, knie, schulter = Vector3.new(0.42, -0.72, 0.5), Vector3.new(0.75, 0.15, 0.6), Vector3.new(0.35, 1.55, 0.4), Vector3.new(2.2, 2.1, 0)
	t.stab(spitze, hand, 0.24, HELL, METALL, nil, true)
	t.stab(hand, knie, 0.52, AKZENT, METALL)
	t.stab(knie, schulter, 0.62, AKZENT, METALL)
	t.stab(hand + Vector3.new(0.34, 0.1, 0), knie + Vector3.new(0.42, -0.1, 0), 0.16, HELL, METALL, nil, true)
	for i, p in { hand, knie, schulter } do t.k(({ 0.62, 0.86, 1 })[i], p.X, p.Y, p.Z, DUNKEL, METALL) end
	-- Funken
	for i, w in { 100, 128, 152, 176, 60, 30, 8 } do
		local v = CFrame.Angles(0, 0, math.rad(w)) * Vector3.xAxis
		local p = Vector3.new(0.35, -0.95, 0.6) + v * (0.65 + 0.12 * (i % 3))
		t.stab(p, p + v * (0.34 + 0.14 * (i % 2)), 0.09, if i % 2 == 0 then AKZENT else WEISS, NEON)
	end
end
function M.knock(t) -- Rückstoß: Stahlfaust mit Dornen, aus dem Handgelenk schlägt Feuer, davor stehen Druckwellen
	t.q(1.4, 1.8, 1.4, 0, 0, 0, STAHL, METALL)
	for i = 0, 3 do
		local y = 0.68 - 0.45 * i
		t.q(0.95, 0.4, 1.5, 0.95, y, 0, HELL, METALL)
		t.zacke(0.36, 0.72, 0.36, 1.4, y, 0.2, WEISS, METALL, grad(0, 0, -90))
	end
	t.q(1.3, 0.46, 0.5, 0.55, -0.12, 0.98, HELL, METALL, grad(0, 0, 16))
	t.z(1.45, 0.4, -0.85, 0, 0, ROT, "x", METALL)
	t.z(1.15, 1, -1.35, 0, 0, DUNKEL, "x", METALL)
	for _, s in { -1, 1 } do t.z(0.26, 1.2, -1.3, 0.5 * s, 0.45, GOLD, "x", METALL) end
	t.flamme(-1.95, 0, 0, 1, grad(0, 0, -90))
	t.reif(CFrame.new(2.1, 0, 0) * grad(0, 90, 0), 1.75, 0.13, CYAN, 0.15, 18)
	t.reif(CFrame.new(2.6, 0, 0) * grad(0, 90, 0), 1.15, 0.1, WEISS, 0.45, 14)
end
function M.mag(t) -- Großes Magazin: oben läuft ein ganzer Gurt Patronen heraus
	magazin(t, -1.05, -0.3, 1.2)
	local alt: Vector3? = nil
	for i, e: any in { { 0.02, 1.62, 6 }, { 0.68, 1.55, -20 }, { 1.2, 1.12, -52 }, { 1.44, 0.48, -78 }, { 1.48, -0.2, -90 }, { 1.44, -0.88, -96 }, { 1.3, -1.54, -102 } } do
		t.patrone(e[1], e[2], 0.15, 0.56, if i % 2 == 0 then ROT else ORANGE, grad(0, 0, e[3]))
		local hier = Vector3.new(e[1], e[2], 0.1)
		if alt then t.stab(alt, hier, 0.3, DUNKEL, METALL) end
		alt = hier
	end
end
function M.rel(t) -- Schnelllader: Das Magazin schlägt von unten in die Waffe, seine Nachbilder hängen noch in der Luft
	t.q(4.2, 1.05, 1, 0.1, 1.5, 0, DUNKEL, METALL)
	t.q(3.2, 0.3, 0.9, 0.3, 2.1, 0, STAHL, METALL)
	t.z(0.5, 1, 2.3, 1.55, 0, STAHL, "x", METALL)
	for i = 0, 3 do t.q(0.1, 0.6, 1.06, -1.6 + 0.24 * i, 1.6, 0, SCHWARZ) end
	t.q(1.7, 0.5, 1.2, 0.2, 0.92, 0, SCHWARZ, METALL)
	t.q(1.76, 0.12, 1.26, 0.2, 0.66, 0, CYAN, NEON)
	t.q(1.15, 1.9, 0.85, 0.2, -0.32, 0, STAHL, METALL)
	for i = 0, 2 do t.q(0.8, 0.14, 0.1, 0.2, 0.2 - 0.42 * i, 0.44, AKZENT, NEON) end
	t.q(1.35, 0.26, 1.02, 0.2, -1.36, 0, ROT, METALL)
	for i, e: any in { { -0.12, -1.1, -7, 0.45 }, { -0.5, -1.7, -15, 0.66 } } do
		t.q(1.15, 1.9, 0.8, e[1], e[2], -0.2 * i, CYAN, NEON, grad(0, 0, e[3]), e[4])
	end
	for _, x in { -0.62, 1.02 } do t.schweif(x, 0.2, 0.1, 2.4, 0.2, CYAN, grad(0, 0, 90)) end
	for i, w in { 200, 222, 318, 340 } do
		local v = CFrame.Angles(0, 0, math.rad(w)) * Vector3.xAxis
		local p = Vector3.new(if i <= 2 then -0.7 else 1.1, 0.7, 0.5)
		t.stab(p, p + v * 0.6, 0.09, AKZENT, NEON)
	end
end
function M.jump(t) -- Sprungfedern unter einem Stiefel
	for i = 0, 5 do t.z(1.7 - 0.05 * i, 0.2, 0, -2 + i * 0.38, 0, if i % 2 == 0 then GOLD else AKZENT, "y", METALL, grad(0, 0, if i % 2 == 0 then 9 else -9)) end
	t.z(2.1, 0.3, 0, 0.35, 0, DUNKEL, "y")
	t.q(1.1, 0.8, 1.9, 0, 0.95, 0.2, GRUEN)
	t.z(1.05, 1.1, 0, 1.6, -0.25, GRUEN, "y")
	t.z(1.2, 0.28, 0, 2.1, -0.25, WEISS, "y")
	-- der Boden bricht auf: Druckwelle und Brocken
	t.reif(CFrame.new(0, -2.1, 0) * grad(90, 0, 0), 2, 0.17, CYAN, 0.1, 18)
	t.reif(CFrame.new(0, -1.75, 0) * grad(90, 0, 0), 1.45, 0.1, WEISS, 0.5, 14)
	for i, e in { { -1.75, -1.15 }, { 1.7, -1 }, { -2.15, -0.35 }, { 2.2, -0.2 }, { -1.35, 0.1 } } do t.q(0.42 - 0.04 * i, 0.3, 0.34, e[1], e[2], 0.3, STAHL, nil, grad(31 * i, 47 * i, 23 * i)) end
end
function M.multi(t) -- Doppellauf
	for _, s in { -1, 1 } do
		t.z(1.6, 2.6, 0.88 * s, 0.5, 0.3, STAHL, "z", METALL)
		t.z(1.75, 0.4, 0.88 * s, 0.5, 1.5, HELL, "z", METALL)
		t.z(1.05, 0.12, 0.88 * s, 0.5, 1.72, SCHWARZ, "z")
		t.k(0.62, 0.88 * s, 0.5, 1.75, ORANGE, NEON)
	end
	t.q(3.5, 0.7, 2.2, 0, -0.55, -0.1, ROT)
	t.q(0.9, 1.5, 0.9, 0, -1.5, -0.7, DUNKEL, nil, grad(16))
end
function M.bounce(t) -- Abpraller: Das Geschoss kommt von oben, hinterlässt eine glühende Delle und schießt nach unten weg
	t.q(0.4, 4.4, 1.9, 2, 0, 0, STAHL, METALL)
	for _, e in { { 1.9, 0.7 }, { 1.9, -0.7 }, { -1.9, 0.7 }, { -1.9, -0.7 } } do t.k(0.26, 1.78, e[1], e[2], GOLD, METALL) end
	t.z(1.15, 0.12, 1.76, 0, 0.25, GLUT, "x", NEON)
	t.z(0.6, 0.18, 1.74, 0, 0.25, AKZENT, "x", NEON)
	t.schweif(1.6, 0.1, 0.25, 4.2, 0.42, GLUT, grad(0, 0, -34))
	t.geschoss(-1, -1.7, 0.25, 1.05, ORANGE, grad(0, 0, 213))
	t.schweif(-0.25, -1.2, 0.25, 2.1, 0.55, GLUT, grad(0, 0, 213))
	t.schweif(-0.25, -1.2, 0.45, 1.3, 0.3, AKZENT, grad(0, 0, 213))
	for i, w in { 100, 125, 170, 192, 240, 262 } do
		local v = CFrame.Angles(0, 0, math.rad(w)) * Vector3.xAxis
		local p = Vector3.new(1.6, 0, 0.5) + v * 0.3
		t.stab(p, p + v * (0.4 + 0.2 * (i % 2)), 0.1, if i % 2 == 0 then WEISS else AKZENT, NEON)
	end
end
function M.leech(t) -- Vampirkern: Fledermausflügel, Augen, Zähne
	t.k(2.3, 0, 0, 0, C(150, 18, 40))
	t.z(1.1, 0.3, 0, -0.35, 1.02, ROT, "z", NEON)
	for _, s in { -1, 1 } do
		t.q(0.5, 0.22, 0.2, 0.45 * s, 0.5, 1.05, AKZENT, NEON, grad(0, 0, 22 * s))
		t.q(0.26, 0.55, 0.2, 0.28 * s, -0.8, 1.16, WEISS)
		t.q(1.7, 0.3, 0.2, 1.7 * s, 1, -0.2, SCHWARZ, nil, grad(0, 0, 24 * s))
		for i = 0, 2 do t.q(0.62, 1.5 - 0.3 * i, 0.12, (1.2 + 0.55 * i) * s, 0.25 + 0.3 * i, -0.2, C(74, 24, 48), nil, grad(0, 0, 10 * s)) end
		t.w(0.4, 0.7, 0.6, 0.6 * s, 1.25, 0, SCHWARZ, nil, grad(0, 90 * s, 0))
	end
end
function M.dodge(t) -- Ausweichchip
	t.q(3.1, 3.1, 0.3, 0, 0, 0, C(28, 120, 76))
	t.q(1.8, 1.8, 0.36, 0, 0, 0.2, SCHWARZ)
	t.q(1.1, 1.1, 0.12, 0, 0, 0.44, CYAN, NEON)
	for i = -2, 2 do
		for _, s in { -1, 1 } do
			t.q(0.26, 0.5, 0.2, i * 0.58, 1.75 * s, 0, GOLD, METALL)
			t.q(0.5, 0.26, 0.2, 1.75 * s, i * 0.58, 0, GOLD, METALL)
		end
	end
end
function M.shield(t) -- Energieschild: Roboter in der Kugel
	t.robo(0, -1.75, 0, 0.82, BLAU)
	t.k(4.4, 0, -0.1, 0, CYAN, GLATT, 0.68)
	ring(t, 2.15, 0, 336, 0.12, CYAN, 0)
end
function M.crit(t) -- Schwachstelle: Blechschädel mit Einschlag in der Stirn, die Risse glühen
	t.schaedel(-0.15, -0.25, 0, 1.55, STAHL, ROT)
	local ort = Vector3.new(0.32, 1.32, 1.42)
	t.riss({ { 0.32, 1.32 }, { -0.2, 1.42 }, { -0.5, 1.2 }, { -1, 1.45 } }, 1.32, 0.1, GLUT)
	t.riss({ { 0.32, 1.32 }, { 0.15, 1.75 }, { 0.4, 2.05 } }, 1.02, 0.1, GLUT)
	t.riss({ { 0.32, 1.32 }, { 0.85, 1.12 }, { 1.15, 1.3 } }, 1.18, 0.1, GLUT)
	t.k(0.95, ort.X, ort.Y, ort.Z - 0.15, GLUT, NEON, 0.45)
	t.geschoss(ort.X + 0.75, ort.Y + 0.55, ort.Z + 0.55, 0.95, ORANGE, grad(0, 28, 0) * grad(0, 0, 216))
	for i, w in { 18, 62, 95, 130, 330 } do
		local v = CFrame.Angles(0, 0, math.rad(w)) * Vector3.xAxis
		t.stab(ort + v * 0.5, ort + v * (0.85 + 0.2 * (i % 2)), 0.09, AKZENT, NEON)
	end
end
function M.slow(t) -- Frostmunition: Das Geschoss steckt in einem Klumpen aus spitzem Eis
	t.geschoss(0, 0, 0.1, 1.5, BLAU, grad(0, 0, 35))
	t.k(2.3, 0, 0, 0, EIS, GLATT, 0.6)
	for i, e in { { 4, 1.9, 0.95 }, { 42, 1.3, 0.7 }, { 74, 1.75, 0.85 }, { 116, 1.35, 0.8 }, { 152, 1.8, 0.9 }, { 196, 1.45, 0.8 }, { 232, 1.8, 0.95 }, { 276, 1.3, 0.7 }, { 318, 1.6, 0.85 } } do
		local o = grad(0, 0, e[1])
		local p = o * Vector3.new(0, 0.68, 0)
		t.zacke(e[3], e[2], 0.62, p.X, p.Y, -0.12 + 0.1 * (i % 3), if i % 2 == 0 then EIS else HELL, GLATT, o, 0.12)
		t.zacke(e[3] * 0.4, e[2] * 0.8, 0.1, p.X, p.Y, 0.32 + 0.1 * (i % 3), WEISS, NEON, o, 0.25)
	end
	for _, s in { -1, 1 } do t.zacke(0.6, 1.1, 0.6, 0.55 * s, -0.3 * s, 0.85, EIS, GLATT, grad(62, 0, -24 * s), 0.15) end
end
function M.poison(t) -- Säurekugeln: Glasgeschoss voll Säure, sie tropft heraus und frisst Löcher in den Stahl
	local saeure, hell = C(120, 240, 50), C(214, 255, 130)
	t.q(4.4, 0.45, 2.6, 0, -2.05, 0, STAHL, METALL)
	for _, e in { { -0.85, 0.3, 1.7 }, { 0.75, 0.55, 1.15 }, { 1.55, -0.45, 0.8 } } do
		t.z(e[3], 0.1, e[1], -1.84, e[2], C(46, 78, 20), "y")
		t.z(e[3] * 0.78, 0.14, e[1], -1.84, e[2], saeure, "y", NEON)
	end
	for _, x in { -1.35, -0.6 } do t.zacke(0.42, 0.85, 0.3, x, -2.25, 1.1, saeure, NEON, grad(0, 0, 180)) end
	local r = grad(0, 0, 212) -- fliegt nach links unten
	local function an(d: number, l: number, hin: number, farbe: Color3, mat: Enum.Material, durch: number?)
		local p = r * Vector3.new(hin, 0, 0)
		t.z(d, l, 0.55 + p.X, 0.95 + p.Y, 0, farbe, "x", mat, r, durch)
	end
	an(1.5, 0.5, -1.25, GOLD, METALL)
	an(1.62, 0.18, -0.95, DUNKEL, METALL)
	an(1.2, 1.7, 0, saeure, NEON)
	an(1.55, 1.75, 0, EIS, GLATT, 0.68)
	an(1.62, 0.16, 0.85, DUNKEL, METALL)
	local kopf = r * Vector3.new(0.95, 0, 0)
	t.k(1.45, 0.55 + kopf.X, 0.95 + kopf.Y, 0, GOLD, METALL)
	for _, e in { { 0.35, 1.35, 0.3 }, { 0.75, 0.75, 0.22 }, { 1, 1.35, 0.26 }, { 0.2, 0.75, 0.16 } } do t.k(e[3], e[1], e[2], 0.72, hell, NEON) end
	for _, e in { { -0.95, -0.75, 0.42 }, { 0.15, -0.95, 0.32 }, { -0.55, -1.35, 0.26 } } do
		t.k(e[3], e[1], e[2], 0.35, saeure, NEON)
		t.zacke(e[3] * 0.92, e[3] * 1.3, e[3] * 0.6, e[1], e[2] + 0.02, 0.35, saeure, NEON)
	end
	for _, e in { { -1.75, -1.1, 0.7, 0.55 }, { -1.5, -0.45, 0.9, 0.75 }, { 1.45, -1.05, 0.6, 0.6 } } do t.k(e[3], e[1], e[2], 0.1, hell, GLATT, e[4]) end
end
function M.dbomb(t) -- Letzter Knall: Bombe mit Glutaugen und Reißzähnen, die Lunte sprüht
	t.k(3.1, 0, -0.5, 0, SCHWARZ, METALL)
	t.z(3.16, 0.3, 0, -0.5, 0, DUNKEL, "y", METALL, grad(14, 0, 10))
	t.z(1, 0.5, 0.45, 1, 0, DUNKEL, "y", METALL, grad(0, 0, -22))
	for i = 0, 2 do t.q(0.2, 0.5, 0.2, 0.75 + 0.25 * i, 1.4 + 0.22 * i, 0, HOLZ, nil, grad(0, 0, -30 - 18 * i)) end
	t.k(0.95, 1.65, 2, 0, GLUT, NEON, 0.45)
	t.k(0.5, 1.65, 2, 0.15, AKZENT, NEON)
	for i = 0, 7 do
		local v = CFrame.Angles(0, 0, i * 0.785 + 0.3) * Vector3.xAxis
		local p = Vector3.new(1.65, 2, 0.1) + v * 0.4
		t.stab(p, p + v * (0.28 + 0.2 * (i % 2)), 0.09, if i % 2 == 0 then WEISS else AKZENT, NEON)
	end
	for _, s in { -1, 1 } do
		t.q(0.92, 0.42, 0.2, 0.58 * s, -0.12, 1.42, C(70, 8, 10), nil, grad(0, 0, 22 * s))
		t.q(0.7, 0.2, 0.2, 0.58 * s, -0.14, 1.52, GLUT, NEON, grad(0, 0, 22 * s))
	end
	t.q(1.9, 0.66, 0.2, 0, -1.02, 1.3, C(96, 10, 12))
	for i = -2, 2 do t.zacke(0.36, 0.44, 0.16, i * 0.36, -0.72, 1.42, WEISS, nil, grad(0, 0, 180)) end
	for i = -1, 2 do t.zacke(0.34, 0.4, 0.16, i * 0.36 - 0.18, -1.32, 1.38, WEISS) end
end
function M.glass(t) -- Glaskanone mit Rissen
	local r = grad(0, 0, 18)
	t.z(1.7, 3.1, 0.2, 0.5, 0, C(150, 222, 255), "x", GLATT, r, 0.35)
	t.z(2, 0.4, 1.7, 1, 0, C(200, 240, 255), "x", GLATT, r, 0.15)
	t.k(1.8, -1.3, 0, 0, C(150, 222, 255), GLATT, 0.35)
	t.k(0.9, 0, 0.45, 0, ORANGE, NEON)
	for i, e: any in { { 0.7, 0.7, 40 }, { 0.95, 0.3, -30 }, { 0.6, -0.05, 35 } } do t.q(0.1, 0.65, 0.1, e[1], e[2] + 0.1, 0.9, WEISS, NEON, grad(0, 0, e[3])) end
	for _, z in { -0.9, 0.9 } do
		t.z(1.9, 0.3, -0.5, -1.1, z, HOLZ, "z")
		t.z(0.6, 0.4, -0.5, -1.1, z, GOLD, "z", METALL)
	end
end
function M.giant(t) -- Koloss: dicker Riese, daneben ein kleiner
	t.robo(0.2, -2.2, -0.4, 0.96, ROT, { dick = true, augen = AKZENT })
	t.robo(-2, -2.2, 1.1, 0.34, BLAU)
end
function M.tiny(t) -- Winzling: kleiner Roboter neben einer riesigen Schraube
	t.z(1.25, 3.2, 1.1, 0, -0.6, STAHL, "y", METALL)
	for i = 0, 5 do t.z(1.5, 0.16, 1.1, -1.4 + i * 0.42, -0.6, HELL, "y", METALL, grad(0, 0, 7)) end
	t.z(2.5, 0.8, 1.1, 1.75, -0.6, STAHL, "y", METALL)
	t.q(1.5, 0.2, 0.35, 1.1, 2.16, -0.6, SCHWARZ)
	t.robo(-1.05, -1.8, 0.7, 0.62, GRUEN)
	t.schweif(-1.75, -0.35, 0.4, 1.3, 0.22, CYAN)
	t.schweif(-1.6, -0.95, 0.4, 1.5, 0.22, CYAN)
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
local SCHIENE = C(44, 50, 66)
-- Lauf schräg im Bild: jedes Stück = { Ort auf der Achse, Dicke, Länge, Farbe, Material }
local function rohr(t: Bau, stuecke: { any })
	local w = math.rad(24)
	for _, s in stuecke do t.z(s[2], s[3], math.cos(w) * s[1], math.sin(w) * s[1], 0, s[4], "x", s[5] or METALL, grad(0, 0, 24)) end
end
local function schiene(t: Bau, y: number, zahn: number)
	t.q(3.6, 0.36, 1, 0, y, 0, SCHIENE, METALL)
	for i = -2, 2 do t.q(0.34, 0.22, 1.1, i * 0.74, y + zahn, 0, STAHL, METALL) end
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
	for _, s in { -1, 1 } do kugel(0.2, kopf * ort(0.19 * s, 0, 0.44), CYAN, NEON) end
	quader(0.07, 0.36, 0.07, kopf * ort(0.26, 0.5, 0), STAHL)
	kugel(0.2, kopf * ort(0.26, 0.72, 0), ORANGE, NEON)
	for i, s in { -1, 1 } do
		local arm = (o.arm or { 20, 20 })[i]
		local knick = (o.unterarm or { 0, 0 })[i]
		local schulter = rumpf * ort(0.62 * s, 0.72, 0) * grad(0, 0, arm * s)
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
end
T[85] = function(t: Bau) -- Roboter-Tanz: alles im rechten Winkel, an den Gelenken glühen die Servos
	kerl(t, { arm = { 90, 90 }, unterarm = { 90, -90 }, bein = { 14, 14 }, knie = { 14, 14 }, farbe = STAHL })
	for _, s in { -1, 1 } do
		t.z(0.44, 0.44, 1.3 * s, 0.47, 0.02, ORANGE, "z", NEON)
		t.z(0.4, 0.5, 0.62 * s, 0.47, 0.02, ORANGE, "z", NEON)
		t.z(0.36, 0.48, 0.46 * s, -1.1, 0.02, ORANGE, "z", NEON)
	end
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
T[10] = function(t: Bau) -- Kimme und Korn
	schiene(t, -1, -0.26)
	t.q(0.3, 1.5, 0.3, 1.45, -0.1, 0, STAHL, METALL)
	t.k(0.42, 1.45, 0.75, 0, GRUEN, NEON)
	for _, z in { -0.42, 0.42 } do
		t.q(0.34, 1.2, 0.3, -1.45, -0.25, z, STAHL, METALL)
		t.k(0.32, -1.45, 0.45, z, GRUEN, NEON)
	end
end
T[11] = function(t: Bau) -- Rotpunkt
	schiene(t, -1.75, -0.24)
	t.q(2.4, 0.5, 1.2, 0, -1.35, 0, DUNKEL, METALL)
	for _, s in { -1, 1 } do t.q(0.3, 2.4, 0.9, 1.1 * s, 0, 0, SCHWARZ, METALL) end
	t.q(2.5, 0.3, 0.9, 0, 1.25, 0, SCHWARZ, METALL)
	t.q(1.9, 2.2, 0.08, 0, 0, 0, CYAN, GLATT, nil, 0.62)
	t.k(0.5, 0, 0, 0.2, ROT, NEON)
	t.z(0.6, 0.4, 1.4, -1.2, 0, STAHL, "x", METALL)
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
T[20] = function(t: Bau) -- kurzer Lauf
	rohr(t, { { 0, 0.62, 2.2, STAHL }, { -1.2, 1.15, 0.8, DUNKEL }, { 1.05, 0.8, 0.4, DUNKEL }, { -0.3, 0.74, 0.18, SCHWARZ }, { 0.3, 0.74, 0.18, SCHWARZ } })
end
T[21] = function(t: Bau) -- Langer Lauf: Kühlrippen über die ganze Länge, vorn eine Mündungsbremse
	rohr(t, { { 0.1, 0.6, 4.2, STAHL }, { -1.95, 1.15, 0.8, DUNKEL }, { 2, 0.95, 0.75, DUNKEL }, { 1.86, 1, 0.12, GLUT, NEON }, { 2.14, 1, 0.12, GLUT, NEON }, { 2.4, 0.5, 0.06, SCHWARZ } })
	local w = math.rad(24)
	for i = 0, 6 do t.z(0.86, 0.12, math.cos(w) * (-1.25 + 0.4 * i), math.sin(w) * (-1.25 + 0.4 * i), 0, if i % 2 == 0 then HELL else DUNKEL, "x", METALL, grad(0, 0, 24)) end
end
T[22] = function(t: Bau) -- Kompensator: Schlitze, aus denen es glüht
	rohr(t, { { -1, 0.6, 2.2, STAHL }, { -1.95, 1.1, 0.6, DUNKEL }, { 1, 1.35, 2, DUNKEL }, { 0.45, 1.4, 0.2, ORANGE, NEON }, { 1, 1.4, 0.2, ORANGE, NEON }, { 1.55, 1.4, 0.2, ORANGE, NEON }, { 2.02, 0.8, 0.1, SCHWARZ } })
end
T[23] = function(t: Bau) -- Schalldämpfer
	rohr(t, { { -1.6, 0.6, 1.3, STAHL }, { 0.55, 1.45, 3, SCHWARZ, GLATT }, { -0.95, 1.5, 0.22, STAHL }, { 2.05, 1.2, 0.2, DUNKEL }, { 0.1, 1.49, 0.12, DUNKEL }, { 1.2, 1.49, 0.12, DUNKEL }, { 2.12, 0.55, 0.16, CYAN, NEON } })
end
T[30] = function(t: Bau) magazin(t, 0, 0.1, 0.95) end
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
T[40] = function(t: Bau) schiene(t, 0, -0.28) end
T[41] = function(t: Bau) -- Vordergriff
	schiene(t, 1.55, -0.26)
	t.q(1.4, 0.5, 1.2, 0, 1.05, 0, DUNKEL, METALL)
	t.z(1.05, 2.4, 0, -0.35, 0, SCHWARZ, "y")
	t.k(1.12, 0, -1.55, 0, SCHWARZ)
	for i = 0, 2 do t.z(1.18, 0.18, 0, 0.35 - i * 0.6, 0, STAHL, "y", METALL) end
end
T[42] = function(t: Bau) -- Laser
	schiene(t, 1.05, 0.24)
	t.q(2.1, 1.1, 1.1, -0.9, 0.3, 0, DUNKEL, METALL)
	t.z(0.62, 0.36, 0.25, 0.3, 0, STAHL, "x", METALL)
	t.z(0.16, 1.9, 1.3, 0.3, 0, ROT, "x", NEON)
	t.k(0.56, 2.2, 0.3, 0, ROT, NEON)
	t.k(0.26, 2.2, 0.3, 0.24, WEISS, NEON)
	t.q(0.5, 0.26, 0.12, -1.3, 0.3, 0.58, GRUEN, NEON)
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
T[51] = function(t: Bau) -- Leichte Weste: Stoff mit Taschen
	weste(t, C(104, 128, 92), C(128, 152, 112))
	for i = -1, 1 do t.q(0.7, 0.72, 0.36, i * 0.82, -0.85, 0.68, C(84, 106, 74), Enum.Material.Leather) end
end
T[52] = function(t: Bau) -- Schwere Weste: Stahlplatten
	weste(t, C(70, 90, 132), HELL, METALL)
	for _, s in { -1, 1 } do t.q(1.15, 0.8, 0.4, 0.62 * s, -0.85, 0.66, STAHL, METALL) end
	for _, x in { -0.75, 0.75 } do for _, y in { -0.15, 0.65 } do t.k(0.24, x, y, 0.8, GOLD, METALL) end end
	t.q(1.1, 0.2, 0.1, 0, 0.25, 0.82, CYAN, NEON)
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
T[70] = function(t: Bau) -- Münzen
	for i = 0, 3 do t.z(2, 0.34, -0.75 + (i % 2) * 0.12, -1.7 + i * 0.4, 0, if i % 2 == 0 then GOLD else AKZENT, "y", METALL) end
	t.z(1.7, 0.34, 1, -1.7, 0.7, AKZENT, "y", METALL)
	t.z(2.5, 0.36, 0.55, 0.65, 0.3, GOLD, "z", METALL)
	t.z(2, 0.42, 0.55, 0.65, 0.3, AKZENT, "z", METALL)
	-- eingeprägtes Robotergesicht
	t.q(1.1, 0.8, 0.16, 0.55, 0.6, 0.5, GOLD:Lerp(SCHWARZ, 0.42), METALL)
	for _, s in { -1, 1 } do
		t.z(0.26, 0.2, 0.55 + 0.26 * s, 0.66, 0.52, WEISS, "z", NEON)
		t.q(0.36, 0.1, 0.18, 0.55 + 0.27 * s, 0.86, 0.54, AKZENT, METALL, grad(0, 0, 14 * s))
	end
	for i = -1, 1 do t.q(0.1, 0.2, 0.18, 0.55 + 0.22 * i, 0.32, 0.52, AKZENT, METALL) end
end
T[71] = function(t: Bau) -- Geschenk: Skin in der Schachtel
	t.q(2.8, 2, 2.4, 0, -1, 0, LILA)
	t.q(3.1, 0.6, 2.7, 0, 0.25, 0, C(196, 130, 255))
	t.q(0.6, 2.04, 2.5, 0, -1, 0, AKZENT)
	t.q(0.64, 0.66, 2.8, 0, 0.25, 0, AKZENT)
	for _, s in { -1, 1 } do t.q(1.1, 0.7, 0.5, 0.62 * s, 0.95, 0, AKZENT, nil, grad(0, 0, 28 * s)) end
	t.k(0.6, 0, 0.75, 0, GOLD)
	t.k(0.5, 1.7, 1.7, 0, CYAN, NEON)
	t.k(0.34, -1.7, 1.4, 0.3, ROT, NEON)
	t.k(0.3, 0.1, 2, 0, GRUEN, NEON)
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
type Lage = { kam: Camera, vp: any, ab: number }
local schwenkt: { Lage } = {}
local lauf: RBXScriptConnection? = nil
local function kamera(kam: Camera, winkel: number)
	kam.CFrame = CFrame.lookAt(Vector3.new(math.sin(winkel) * WEIT, HOCH, math.cos(winkel) * WEIT), Vector3.zero)
end
local function schwenken()
	local jetzt = os.clock()
	for i = #schwenkt, 1, -1 do
		local l = schwenkt[i]
		if not l.vp.Parent or not l.vp:IsDescendantOf(game) then
			table.remove(schwenkt, i)
		else
			kamera(l.kam, WINKEL * math.cos((jetzt - l.ab) * 1.3))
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
	local m = Instance.new("Model")
	bauen(werkzeug(m))
	m.Parent = vp
	kamera(kam, WINKEL)
	vp.Parent = kasten
	if bewegt and Leistung.stufe > 1 then
		table.insert(schwenkt, { kam = kam, vp = vp, ab = os.clock() })
		if not lauf then lauf = RunService.RenderStepped:Connect(schwenken) end
	end
	return vp
end

return PB
