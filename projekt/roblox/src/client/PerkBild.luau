--!strict
-- Kleine 3D-Bilder für die Fähigkeiten (Klassik): Jede hat ihr eigenes Modell aus Grundformen – der Winzling ist ein winziger Roboter neben einer
-- großen Schraube, die Raketenstiefel haben Düsen mit Flammen. PB.bild(kasten, id) legt es in einen Kasten; große Bilder schwenken leicht hin und her.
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
local NEON, METALL, GLATT = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.SmoothPlastic

export type Bau = { m: Model, q: any, k: any, z: any, w: any, kreuz: any, blitz: any, pfeil: any, robo: any, patrone: any, flamme: any, strich: any }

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
	function t.kreuz(x: number, y: number, z: number, g: number, farbe: Color3)
		t.q(g, g * 0.32, 0.3, x, y, z, farbe, NEON)
		t.q(g * 0.32, g, 0.3, x, y, z, farbe, NEON)
	end
	function t.blitz(x: number, y: number, z: number, g: number, farbe: Color3, dreh: number?)
		local o = CFrame.new(x, y, z) * grad(0, 0, dreh or 0)
		for _, e: any in { { -0.05, 0.24, -24 }, { 0, 0.01, 90 }, { 0.05, -0.22, -24 } } do
			local lang = if e[3] == 90 then 0.44 else 0.6
			teil("Part", Enum.PartType.Block, Vector3.new(0.17 * g, lang * g, 0.25), o * CFrame.new(e[1] * g, e[2] * g, 0) * grad(0, 0, e[3]), farbe, NEON)
		end
	end
	function t.pfeil(x: number, y: number, z: number, g: number, farbe: Color3)
		for _, s in { -1, 1 } do t.q(g, g * 0.3, 0.4, x + 0.32 * g * s, y, z, farbe, NEON, grad(0, 0, -42 * s)) end
	end
	function t.strich(l: number, x: number, y: number, z: number, farbe: Color3)
		t.q(l, 0.16, 0.16, x, y, z, farbe, NEON)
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
	function t.flamme(x: number, y: number, z: number, g: number, r: CFrame?)
		local o = CFrame.new(x, y, z) * (r or CFrame.new())
		for i, e: any in { { 0.8, ORANGE }, { 0.62, AKZENT }, { 0.4, WEISS } } do
			teil("Part", Enum.PartType.Ball, Vector3.new(e[1], e[1], e[1]) * g, o * CFrame.new(0, -0.1 * i * g, 0.12 * i), e[2], NEON)
		end
		teil("Part", Enum.PartType.Block, Vector3.new(0.4, 0.4, 0.3) * g, o * CFrame.new(0, -0.62 * g, 0) * grad(0, 0, 45), ORANGE, NEON)
		teil("Part", Enum.PartType.Block, Vector3.new(0.22, 0.22, 0.2) * g, o * CFrame.new(0, -0.95 * g, 0) * grad(0, 0, 45), ROT, NEON)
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
local function herz(t: Bau, x: number, y: number, z: number, g: number, farbe: Color3)
	for _, s in { -1, 1 } do t.z(1.3 * g, 0.8, x + 0.46 * g * s, y + 0.36 * g, z, farbe, "z") end
	t.q(1.3 * g, 1.3 * g, 0.8, x, y - 0.1 * g, z, farbe, nil, grad(0, 0, 45))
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
local function sternspitzen(t: Bau, n: number, r: number, g: number, farbe: Color3, z: number?)
	for i = 1, n do
		local w = i / n * math.pi * 2
		t.q(g, g, 0.5, math.cos(w) * r, math.sin(w) * r, z or 0, farbe, NEON, CFrame.Angles(0, 0, w + math.pi / 4))
	end
end

-- ---------- Die Modelle ----------
local M: { [string]: (Bau) -> () } = {}
PB.MODELLE = M
function M.hp(t) -- Panzerplatten
	t.q(3, 2.6, 0.5, 0, 0.4, -0.3, STAHL, METALL)
	t.q(2.3, 1.2, 0.5, 0, -1.3, -0.1, STAHL, METALL)
	t.q(2.4, 1.9, 0.4, 0, 0.45, 0.15, HELL, METALL)
	for _, s in { -1, 1 } do
		t.q(1, 1, 0.9, 1.65 * s, 1.45, -0.2, ROT, METALL, grad(0, 0, -18 * s))
		for _, y in { -0.35, 1.25 } do t.k(0.34, 1 * s, y, 0.38, GOLD, METALL) end
	end
	t.kreuz(0, 0.45, 0.45, 1.25, GRUEN)
end
function M.rate(t) -- Schnellfeuer: drei Geschosse hintereinander
	for i, y in { 1.3, 0, -1.3 } do
		local x = 0.7 - (i % 2) * 0.7
		t.patrone(x + 0.6, y, 0, 0.88, ORANGE, grad(0, 0, -90))
		for j = 0, 1 do t.strich(1.3 - 0.4 * j, x - 1.6 - 0.2 * j, y + 0.25 - 0.5 * j, 0, AKZENT) end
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
	for i = 0, 2 do t.strich(1.5 - 0.3 * i, -1.6, 1.7 - 0.55 * i, 0.4, CYAN) end
end
function M.bspd(t) -- Hochdrucklauf mit Druckanzeige
	t.z(1.1, 3.6, 0.1, -0.7, 0, STAHL, "x", METALL)
	for i = 0, 3 do t.z(1.4, 0.25, -1.3 + i * 0.8, -0.7, 0, DUNKEL, "x") end
	t.z(1.5, 0.6, 2, -0.7, 0, ROT, "x")
	t.z(0.4, 0.9, -0.3, 0.1, 0, GOLD, "y", METALL)
	t.z(1.9, 0.4, -0.3, 1.1, 0.1, GOLD, "z", METALL)
	t.z(1.6, 0.44, -0.3, 1.1, 0.12, WEISS, "z")
	t.q(0.16, 0.8, 0.1, -0.08, 1.3, 0.4, ROT, NEON, grad(0, 0, -45))
	for i, g in { 0.7, 0.5, 0.35 } do t.k(g, 2.3 + i * 0.05, -0.1 + i * 0.5, 0, CYAN, NEON) end
end
local function schluessel(t: Bau, x: number, y: number, dreh: number)
	local o = grad(0, 0, dreh)
	local function an(a: number, b: number, dx: number, dy: number, r: number?)
		local p = o * Vector3.new(dx, dy, 0)
		t.q(a, b, 0.45, x + p.X, y + p.Y, 0, HELL, METALL, o * grad(0, 0, r or 0))
	end
	an(0.62, 2.7, 0, -0.5)
	an(1.3, 0.6, 0, 0.95)
	an(0.45, 1, -0.5, 1.5, 8)
	an(0.45, 1, 0.5, 1.5, -8)
	an(0.95, 0.7, 0, -1.8)
end
function M.regen(t) -- Selbstreparatur
	schluessel(t, 0.5, 0.1, -40)
	t.kreuz(-1.05, 0.95, 0.5, 1.7, GRUEN)
end
function M.knock(t) -- Rückstoß: Boxhandschuh
	t.k(2.5, 0.5, 0.2, 0, ROT)
	t.k(1.5, 1.15, -0.35, 0.3, ROT)
	t.k(1.15, 0.2, 0.75, 1.05, ROT:Lerp(WEISS, 0.12))
	t.z(1.7, 0.9, -1.15, -0.1, 0, WEISS, "x")
	t.z(1.75, 0.22, -1.15, -0.1, 0, GOLD, "x")
	for i = -1, 1 do t.q(0.95, 0.2, 0.2, 2.2, 0.2 + i * 1.05, 0.2, AKZENT, NEON, grad(0, 0, i * 32)) end
end
function M.mag(t) -- Großes Magazin
	magazin(t, -0.4, 0, 1.15)
	t.kreuz(1.6, 0.9, 0.4, 1.3, GRUEN)
end
function M.rel(t) -- Schnelllader: Magazin im Kreispfeil
	magazin(t, 0, 0, 0.72)
	ring(t, 1.95, 35, 320, 0.32, CYAN, -0.2)
	t.pfeil(1.72, 1.25, -0.2, 0.75, CYAN)
end
function M.jump(t) -- Sprungfedern unter einem Stiefel
	for i = 0, 5 do t.z(1.7 - 0.05 * i, 0.2, 0, -2 + i * 0.38, 0, if i % 2 == 0 then GOLD else AKZENT, "y", METALL, grad(0, 0, if i % 2 == 0 then 9 else -9)) end
	t.z(2.1, 0.3, 0, 0.35, 0, DUNKEL, "y")
	t.q(1.1, 0.8, 1.9, 0, 0.95, 0.2, GRUEN)
	t.z(1.05, 1.1, 0, 1.6, -0.25, GRUEN, "y")
	t.z(1.2, 0.28, 0, 2.1, -0.25, WEISS, "y")
	for _, s in { -1, 1 } do t.pfeil(1.65 * s, 0.7, 0, 0.7, CYAN) end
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
function M.bounce(t) -- Abpraller
	t.q(0.4, 4.2, 1.6, 2, 0, 0, STAHL, METALL)
	t.k(1, -1.3, -1.3, 0.2, ORANGE, NEON)
	for i = 0, 3 do t.k(0.34, -0.4 + i * 0.6, -0.75 + i * 0.3, 0.2, AKZENT, NEON) end
	for i = 0, 3 do t.k(0.4 + 0.05 * i, 1.2 - i * 0.7, 0.55 + i * 0.4, 0.2, AKZENT, NEON) end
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
function M.crit(t) -- Schwachstelle: Zielscheibe mit Treffer
	for i, e: any in { { 3.9, ROT }, { 2.9, WEISS }, { 1.9, ROT }, { 0.95, AKZENT } } do t.z(e[1], 0.25, 0, 0, i * 0.12, e[2], "z", if i == 4 then NEON else nil) end
	t.patrone(1.1, 0.95, 1.3, 0.72, ORANGE, grad(0, 0, 130) * grad(0, 40, 0))
	t.q(0.8, 0.16, 0.2, -0.75, 0.5, 0.7, AKZENT, NEON, grad(0, 0, -35))
	t.q(0.8, 0.16, 0.2, 0.4, -0.85, 0.7, AKZENT, NEON, grad(0, 0, -65))
end
function M.slow(t) -- Frostmunition: Schneeflocke
	for i = 0, 5 do
		local w = math.rad(i * 60 + 30)
		local o = CFrame.Angles(0, 0, w)
		local function an(l: number, d: number, hin: number, quer: number, dreh: number, f: Color3)
			local p = o * Vector3.new(hin, quer, 0)
			t.q(l, d, d, p.X, p.Y, 0, f, NEON, o * grad(0, 0, dreh))
		end
		an(1.9, 0.3, 1.05, 0, 0, HELL)
		for _, s in { -1, 1 } do
			an(0.8, 0.22, 1.55, 0.26 * s, 45 * s, CYAN)
			an(0.5, 0.2, 0.95, 0.18 * s, 45 * s, CYAN)
		end
	end
	t.k(0.85, 0, 0, 0.1, WEISS, NEON)
end
function M.poison(t) -- Säurekugeln: Kolben mit grüner Brühe
	t.k(2.9, 0, -0.65, 0, C(110, 235, 60))
	t.k(3.1, 0, -0.65, 0, HELL, GLATT, 0.75)
	t.z(0.95, 1.5, 0, 1.2, 0, HELL, "y", GLATT, nil, 0.45)
	t.z(1.3, 0.3, 0, 1.95, 0, HOLZ, "y")
	for i, e: any in { { -0.5, -0.2, 0.5 }, { 0.5, -0.9, 0.4 }, { 0.1, 0.2, 0.32 }, { -0.4, -1.2, 0.3 } } do t.k(e[3], e[1], e[2], 1.3, C(200, 255, 130), NEON) end
	t.k(0.5, 1.3, 1.5, 0, GRUEN, NEON)
	t.k(0.34, 1.65, 2, 0, GRUEN, NEON)
end
function M.dbomb(t) -- Letzter Knall: Bombe mit Gesicht und Lunte
	t.k(3.1, 0, -0.5, 0, SCHWARZ)
	t.z(1, 0.5, 0.45, 1, 0, DUNKEL, "y", METALL, grad(0, 0, -22))
	for i = 0, 2 do t.q(0.2, 0.5, 0.2, 0.75 + 0.25 * i, 1.4 + 0.22 * i, 0, HOLZ, nil, grad(0, 0, -30 - 18 * i)) end
	sternspitzen(t, 4, 0.36, 0.42, ORANGE, 0)
	for _, c in t.m:GetChildren() do if (c :: any).Color == ORANGE then (c :: any).CFrame += Vector3.new(1.65, 2, 0) end end
	t.k(0.6, 1.65, 2, 0.1, AKZENT, NEON)
	for _, s in { -1, 1 } do t.q(0.75, 0.3, 0.2, 0.55 * s, -0.2, 1.48, ROT, NEON, grad(0, 0, 20 * s)) end
	for i = -2, 2 do t.q(0.26, 0.3, 0.2, i * 0.34, -1.05 + 0.06 * math.abs(i), 1.36, WEISS) end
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
	t.strich(0.8, -2.2, -0.6, 0.4, CYAN)
	t.strich(0.6, -2.3, -1, 0.4, CYAN)
end
function M.boom(t) -- Sprenggeschosse
	sternspitzen(t, 9, 1.55, 1.05, ROT, -0.3)
	sternspitzen(t, 8, 1.05, 0.95, ORANGE, 0)
	t.k(2, 0, 0, 0.1, AKZENT, NEON)
	t.k(1.1, 0, 0, 0.8, WEISS, NEON)
	t.patrone(-1.5, 1.45, 1.1, 0.7, DUNKEL, grad(0, 0, -135))
end
function M.home(t) -- Zielsuchkopf
	local r = grad(0, 0, 25)
	t.z(1.2, 2.4, -0.4, -0.2, 0, WEISS, "x", nil, r)
	t.k(1.2, 0.7, 0.3, 0, ROT)
	for _, s in { -1, 1 } do t.q(0.8, 0.9, 0.2, -1.4 - 0.3 * s, -0.7 + 0.75 * s, 0, ROT, nil, r) end
	t.k(0.7, -1.9, -0.95, 0, ORANGE, NEON)
	ring(t, 1.05, 0, 336, 0.2, CYAN, 0.7)
	for _, c in t.m:GetChildren() do if (c :: any).Color == CYAN then (c :: any).CFrame += Vector3.new(0.95, 0.75, 0) end end
	t.strich(0.7, 2.1, 0.75, 0.7, CYAN)
	t.strich(0.7, -0.2, 0.75, 0.9, CYAN)
end
function M.ghost(t) -- Geisterkugeln
	t.k(2.7, 0, 0.6, 0, WEISS, GLATT, 0.15)
	t.z(2.7, 1.7, 0, -0.3, 0, WEISS, "y", GLATT, nil, 0.15)
	for i = -1, 1 do t.k(0.9, 0.9 * i, -1.2, 0.2, WEISS, GLATT, 0.15) end
	for _, s in { -1, 1 } do t.k(0.62, 0.5 * s, 0.75, 1.15, SCHWARZ) end
	t.k(0.5, 0, 0, 1.3, SCHWARZ)
	for i = 0, 2 do t.strich(0.8, -2, 1 - 0.7 * i, 0, LILA) end
end
function M.split(t) -- Splitter
	t.k(1.5, 0, 0, 0, ORANGE, NEON)
	for i = 0, 6 do
		local w = i / 7 * math.pi * 2
		t.w(0.35, 0.6, 1.2, math.cos(w) * 1.6, math.sin(w) * 1.6, 0.1, if i % 2 == 0 then HELL else AKZENT, METALL, CFrame.Angles(0, 0, w - math.pi / 2) * grad(-90, 0, 0))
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
	ring(t, 1.7, 0, 336, 0.08, CYAN, 0)
end
function M.shotgun(t) -- Schrotflinte: rote Hülse, fünf Kugeln im Fächer
	local r = grad(0, 0, -90)
	t.z(1.5, 2, -1.1, 0, 0, ROT, "x")
	t.z(1.6, 0.6, -2.1, 0, 0, GOLD, "x", METALL)
	for i = 0, 1 do t.z(1.54, 0.12, -0.9 + i * 0.5, 0, 0, ROT:Lerp(SCHWARZ, 0.4), "x") end
	for i = -2, 2 do
		local w = math.rad(i * 22)
		t.k(0.62, 0.35 + math.cos(w) * 1.5, math.sin(w) * 2.3, 0.2, HELL, METALL)
		t.q(0.7, 0.12, 0.12, 0.2 + math.cos(w) * 0.75, math.sin(w) * 1.3, 0.2, AKZENT, NEON, CFrame.Angles(0, 0, w))
	end
	local _ = r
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
function M.adren(t) -- Adrenalin: Herz unter Strom
	herz(t, 0, 0, 0, 1.75, ROT)
	t.k(0.5, -1.05, 1, 0.5, C(255, 170, 160))
	t.blitz(0.1, -0.1, 0.65, 2.9, AKZENT)
	t.strich(0.8, -2.2, 1.4, 0, CYAN)
	t.strich(0.6, -2.3, 0.9, 0, CYAN)
end
function M.thorns(t) -- Stachelpanzer
	t.k(2.5, 0, 0, 0, C(96, 74, 140), METALL)
	for i = 0, 7 do
		local w = i / 8 * math.pi * 2
		local o = CFrame.Angles(0, 0, w - math.pi / 2)
		for n, d in { 0.62, 0.42, 0.22 } do
			local p = o * Vector3.new(0, 1 + n * 0.36, 0)
			t.q(d, 0.4, d, p.X, p.Y, 0, HELL, METALL, o)
		end
	end
	for _, e: any in { { 0, 0 }, { -0.6, 0.55 }, { 0.6, 0.55 }, { -0.6, -0.55 }, { 0.6, -0.55 } } do
		t.z(0.5, 0.5, e[1], e[2], 1.15, HELL, "z", METALL)
		t.k(0.3, e[1], e[2], 1.5, WEISS, METALL)
	end
end
function M.lastst(t) -- Letztes Aufbäumen: angeschlagen, Faust hoch, Lebensbalken fast leer
	t.robo(0, -2.2, 0, 0.92, C(150, 70, 60), { augen = ROT, arm = 172 })
	t.q(0.12, 0.8, 0.1, -0.5, -0.2, 1.1, SCHWARZ, nil, grad(0, 0, 30))
	t.q(0.12, 0.6, 0.1, -0.3, -0.7, 1.05, SCHWARZ, nil, grad(0, 0, -35))
	t.q(1.7, 0.36, 0.2, -1.2, 1.95, 0.3, SCHWARZ)
	t.q(0.42, 0.24, 0.26, -1.78, 1.95, 0.32, ROT, NEON)
	for _, s in { -1, 0, 1 } do t.q(0.14, 0.6, 0.14, 1.35 + 0.55 * s, 2.25 - 0.12 * math.abs(s), 0, AKZENT, NEON, grad(0, 0, -30 * s)) end
end
function M.pierce(t) -- Durchschlag: Kugel durch die Platte
	t.q(0.4, 3.9, 2.4, 0, 0, 0, STAHL, METALL)
	for i = 0, 5 do
		local w = i / 6 * math.pi * 2
		t.q(0.5, 0.45, 0.45, 0.35, math.sin(w) * 0.75, math.cos(w) * 0.75, HELL, METALL, grad(20, 0, 25))
	end
	t.patrone(1.3, 0, 0, 1.05, ORANGE, grad(0, 0, -90))
	for i = -1, 1 do t.strich(1.4, -1.3, 0.4 * i, 0.2, AKZENT) end
end
function M.stun(t) -- Schockkugeln
	t.k(2.1, 0, 0, 0, C(48, 96, 220))
	t.k(2.5, 0, 0, 0, CYAN, GLATT, 0.75)
	for i = 0, 3 do
		local w = math.rad(45 + i * 90)
		t.blitz(math.cos(w) * 1.7, math.sin(w) * 1.7, 0.3, 1.5, AKZENT, i * 90 - 45)
	end
	t.blitz(0, 0, 1.15, 1.5, WEISS)
end
function M.medkit(t) -- Sanitäter: Koffer
	t.q(3.6, 2.6, 1.3, 0, -0.4, 0, WEISS)
	t.q(3.7, 0.16, 1.4, 0, 0.25, 0, STAHL, METALL)
	for _, s in { -1, 1 } do
		t.q(0.3, 0.7, 0.4, 0.75 * s, 1.2, 0, DUNKEL)
		t.q(0.4, 0.5, 0.2, 1.2 * s, 0.25, 0.68, GOLD, METALL)
	end
	t.q(1.8, 0.3, 0.4, 0, 1.55, 0, DUNKEL)
	t.kreuz(0, -0.5, 0.72, 1.7, GRUEN)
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
function M.triple(t) -- Dreifachsprung
	t.robo(0.2, 0.1, 0, 0.55, ORANGE, { arm = 165 })
	for i = 0, 2 do t.pfeil(0.2 - 0.0 * i, -0.45 - i * 0.68, 0, 1.25 - 0.2 * i, ({ CYAN, BLAU, LILA })[i + 1]) end
end
function M.tank(t) -- Stahlhaut: Roboter ganz aus Stahl mit Schild
	t.robo(-0.4, -2.1, -0.4, 0.95, HELL, { mat = METALL, augen = AKZENT })
	t.q(1.9, 1.9, 0.35, 1, -0.45, 1.1, STAHL, METALL)
	t.q(1.34, 1.34, 0.34, 1, -1.35, 1.1, STAHL, METALL, grad(0, 0, 45))
	t.q(0.3, 2.4, 0.2, 1, -0.75, 1.32, GOLD, METALL)
	t.q(1.7, 0.3, 0.2, 1, -0.3, 1.32, GOLD, METALL)
end
function M.chain(t) -- Kettenblitz zwischen zwei Robotern
	t.robo(-1.55, -1.7, 0, 0.55, ROT)
	t.robo(1.55, -1.7, 0, 0.55, LILA)
	local alt = Vector3.new(-1.4, 0.7, 0.4)
	for i, p in { Vector3.new(-0.7, 1.6, 0.4), Vector3.new(-0.25, 0.6, 0.4), Vector3.new(0.35, 1.7, 0.4), Vector3.new(0.75, 0.7, 0.4), Vector3.new(1.4, 1.1, 0.4) } do
		local d = p - alt
		local mitte = (p + alt) / 2
		t.q(d.Magnitude + 0.12, 0.24, 0.24, mitte.X, mitte.Y, mitte.Z, if i % 2 == 0 then WEISS else AKZENT, NEON, CFrame.Angles(0, 0, math.atan2(d.Y, d.X)))
		alt = p
	end
end
function M.mines(t) -- Minenleger
	t.z(3.6, 0.7, 0, -1, 0, DUNKEL, "y", METALL)
	t.z(2.6, 0.5, 0, -0.5, 0, STAHL, "y", METALL)
	t.z(1.2, 0.5, 0, -0.1, 0, SCHWARZ, "y")
	t.k(0.95, 0, 0.25, 0, ROT, NEON)
	for i = 0, 7 do
		local w = i / 8 * math.pi * 2
		t.q(0.4, 0.3, 0.5, math.cos(w) * 1.72, -0.75, math.sin(w) * 1.72, AKZENT, nil, CFrame.Angles(0, -w, 0))
	end
	for i = 1, 2 do ring(t, 0.7 + 0.5 * i, 50, 130, 0.16, ROT, 0) end
	for _, c in t.m:GetChildren() do if (c :: any).Color == ROT and (c :: any).Shape == Enum.PartType.Block then (c :: any).CFrame += Vector3.new(0, 0.3, 0) end end
end
function M.camper(t) -- Ruhepuls: schlafender Roboter auf dem Kissen
	t.q(3.3, 0.6, 2, -0.3, -1.9, 0, LILA)
	for _, s in { -1, 1 } do t.z(0.6, 2, -0.3 + 1.65 * s, -1.9, 0, LILA, "z") end
	t.robo(-0.4, -1.65, 0, 0.72, BLAU, { zu = true, augen = GRUEN })
	for i, e: any in { { 1.05, 0.7, 0.55 }, { 1.6, 1.4, 0.75 } } do
		local x, y, g = e[1], e[2], e[3]
		t.q(g, 0.15, 0.2, x, y + g / 2, 0.3, WEISS, NEON)
		t.q(g, 0.15, 0.2, x, y - g / 2, 0.3, WEISS, NEON)
		t.q(g * 1.3, 0.15, 0.2, x, y, 0.3, WEISS, NEON, grad(0, 0, 45))
	end
	t.kreuz(1.75, -0.6, 0.6, 0.9, GRUEN)
end
function M.bigshot(t) -- Kanonenkugel mit Schweif
	t.k(2.7, 0.75, 0.45, 0, SCHWARZ, METALL)
	t.k(0.6, 1.2, 1.15, 0.95, HELL)
	for i, e: any in { { 2, ROT }, { 1.6, ORANGE }, { 1.15, AKZENT }, { 0.75, WEISS } } do
		local weg = ({ 1.35, 1.05, 0.95, 0.75 })[i]
		t.k(e[1] :: number, 0.75 - weg, 0.45 - weg * 0.75, -0.35 + 0.25 * i, e[2] :: Color3, NEON)
	end
	for i, e: any in { { -1.7, -0.6 }, { -0.9, -1.6 }, { -1.75, -1.55 } } do t.q(1, 0.24, 0.24, e[1], e[2], 0, if i == 3 then AKZENT else ORANGE, NEON, grad(0, 0, 38)) end
end
function M.phoenix(t) -- Phönix: Feuervogel
	t.k(1.5, 0, 0, 0, ORANGE)
	t.k(1, 0, 1.05, 0.15, ORANGE)
	t.w(0.4, 0.4, 0.6, 0, 1, 0.8, AKZENT, nil, grad(0, 180, 0))
	for _, s in { -1, 1 } do
		t.k(0.24, 0.25 * s, 1.2, 0.56, SCHWARZ)
		for i = 0, 3 do t.q(0.46, 1.9 - 0.3 * i, 0.2, (0.85 + 0.45 * i) * s, 0.55 + 0.22 * i, -0.1, ({ ROT, ORANGE, AKZENT, AKZENT })[i + 1], NEON, grad(0, 0, -24 * s - 9 * i * s)) end
		t.q(0.4, 1.5, 0.2, 0.4 * s, -1.35, -0.1, ROT, NEON, grad(0, 0, 18 * s))
	end
	t.q(0.4, 1.9, 0.2, 0, -1.4, 0, AKZENT, NEON)
	for i = -1, 1 do t.q(0.16, 0.6, 0.16, 0.2 * i, 1.75 - 0.08 * math.abs(i), 0, AKZENT, NEON, grad(0, 0, -22 * i)) end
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
T[81] = function(t: Bau) -- Winken
	kerl(t, { arm = { 15, 150 }, unterarm = { 0, 25 }, neig = 4, kopf = 8, y = 0.05 })
	for i = 0, 1 do t.q(0.12, 0.55, 0.12, 1.95 + 0.3 * i, 1.55 - 0.1 * i, 0, AKZENT, NEON, grad(0, 0, -24)) end
end
T[82] = function(t: Bau) -- Tanzen
	kerl(t, { arm = { 125, 60 }, unterarm = { 40, -70 }, neig = -12, kopf = 14, bein = { 24, 4 }, knie = { 30, 4 }, farbe = LILA })
	for _, n: any in { { -1.9, -0.4, AKZENT }, { 1.85, 1.2, CYAN } } do
		t.k(0.34, n[1], n[2], 0, n[3], NEON)
		t.q(0.1, 0.8, 0.1, n[1] + 0.14, n[2] + 0.4, 0, n[3], NEON)
	end
end
T[83] = function(t: Bau) -- Jubeln
	kerl(t, { arm = { 155, 155 }, bein = { 20, 20 }, knie = { 10, 10 }, farbe = GRUEN, y = 0.1 })
	for i, p: any in { { -1.7, 1.7 }, { 1.7, 1.75 }, { -1.9, 0.6 }, { 1.95, 0.55 }, { 0, 2.35 } } do t.q(0.22, 0.22, 0.1, p[1], p[2], 0, ({ AKZENT, ROT, CYAN, ORANGE, LILA })[i], NEON, grad(0, 0, i * 25)) end
end
T[84] = function(t: Bau) -- Verbeugen
	kerl(t, { neig = -52, kopf = -14, arm = { 60, -20 }, unterarm = { 0, -60 }, x = -0.35, y = 0.1, farbe = GOLD })
end
T[85] = function(t: Bau) -- Roboter-Tanz: alles im rechten Winkel
	kerl(t, { arm = { 90, 90 }, unterarm = { 90, -90 }, bein = { 14, 14 }, knie = { 14, 14 }, farbe = STAHL })
	for _, s in { -1, 1 } do t.q(0.12, 0.7, 0.12, 2.05 * s, 0.35, 0, ORANGE, NEON) end
end
T[86] = function(t: Bau) -- Wirbelwind: Arme zur Seite, Ringe ringsum
	kerl(t, { arm = { 90, 90 }, bein = { 2, 2 }, knie = { 2, 2 }, farbe = CYAN, r = 0.9 })
	ring(t, 2, 200, 340, 0.16, CYAN, 0.5)
	ring(t, 1.55, 215, 325, 0.12, WEISS, 0.6)
	ring(t, 2, 20, 160, 0.16, CYAN, -0.6)
end
T[87] = function(t: Bau) -- Luftgitarre
	kerl(t, { arm = { 78, 28 }, unterarm = { 40, -75 }, neig = 10, kopf = -16, bein = { 22, 16 }, knie = { 14, 6 }, farbe = ROT })
	t.q(2.5, 0.2, 0.14, -0.55, 0.2, 0.6, AKZENT, NEON, grad(0, 0, -24), 0.35)
	t.k(0.95, 0.5, -0.3, 0.55, ORANGE, NEON, 0.45)
end
T[88] = function(t: Bau) -- Rückwärts-Salto: kopfüber in der Luft
	kerl(t, { kipp = 155, arm = { 60, 60 }, unterarm = { 40, 40 }, bein = { 40, 40 }, knie = { 80, 80 }, farbe = ORANGE, r = 0.85, y = 0.5 })
	ring(t, 2, 250, 420, 0.16, AKZENT, -0.5)
	t.pfeil(1.05, 1.75, -0.4, 0.7, AKZENT)
	t.q(2.6, 0.12, 0.3, 0, -2.1, 0, STAHL)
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
T[21] = function(t: Bau) -- Langer Lauf: mit Maßpfeilen darunter
	rohr(t, { { 0.1, 0.6, 4.2, STAHL }, { -1.95, 1.15, 0.8, DUNKEL }, { 2.1, 0.8, 0.45, DUNKEL }, { -0.9, 0.74, 0.18, SCHWARZ }, { -0.2, 0.74, 0.18, SCHWARZ }, { 0.5, 0.74, 0.18, SCHWARZ }, { 1.2, 0.74, 0.18, SCHWARZ } })
	t.q(2.6, 0.18, 0.18, 0.55, -1.05, 0.2, GRUEN, NEON, grad(0, 0, 24))
	for _, s in { -1, 1 } do t.q(0.18, 0.7, 0.18, 0.55 + 1.24 * s, -1.05 + 0.55 * s, 0.2, GRUEN, NEON, grad(0, 0, 24)) end
end
T[22] = function(t: Bau) -- Kompensator: Schlitze, aus denen es glüht
	rohr(t, { { -1, 0.6, 2.2, STAHL }, { -1.95, 1.1, 0.6, DUNKEL }, { 1, 1.35, 2, DUNKEL }, { 0.45, 1.4, 0.2, ORANGE, NEON }, { 1, 1.4, 0.2, ORANGE, NEON }, { 1.55, 1.4, 0.2, ORANGE, NEON }, { 2.02, 0.8, 0.1, SCHWARZ } })
end
T[23] = function(t: Bau) -- Schalldämpfer
	rohr(t, { { -1.6, 0.6, 1.3, STAHL }, { 0.55, 1.45, 3, SCHWARZ, GLATT }, { -0.95, 1.5, 0.22, STAHL }, { 2.05, 1.2, 0.2, DUNKEL }, { 0.1, 1.49, 0.12, DUNKEL }, { 1.2, 1.49, 0.12, DUNKEL }, { 2.12, 0.55, 0.16, CYAN, NEON } })
end
T[30] = function(t: Bau) magazin(t, 0, 0.1, 0.95) end
T[31] = function(t: Bau) -- Erweitertes Magazin: länger, grüner Pfeil
	magazin(t, -0.55, 0.15, 1.05)
	t.q(1.35, 0.8, 1.1, -0.38, -2, 0, DUNKEL, METALL, grad(0, 0, 6))
	t.pfeil(1.35, 0.5, 0.3, 1, GRUEN)
	t.q(0.34, 1.7, 0.34, 1.35, -0.6, 0.3, GRUEN, NEON)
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
T[43] = function(t: Bau) -- Leichtgriff: Gerippe mit Blitz
	schiene(t, 1.55, -0.26)
	for _, x in { -0.95, 0.15 } do t.q(0.36, 2.6, 0.7, x, -0.05, 0, HELL, METALL, grad(0, 0, -14)) end
	t.q(1.5, 0.36, 0.7, -0.7, -1.35, 0, HELL, METALL)
	t.q(1.2, 0.26, 0.6, -0.4, 0.1, 0, CYAN, NEON)
	t.blitz(1.6, -0.3, 0.3, 1.9, AKZENT)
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
	for _, w in { 0, 45 } do t.q(0.85, 0.85, 0.2, 0.55, 0.65, 0.48, WEISS, NEON, grad(0, 0, w)) end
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
T[72] = function(t: Bau) -- Abzeichen: neuer Rang (Orden am Band)
	for _, s in { -1, 1 } do t.q(0.95, 2.2, 0.3, 0.55 * s, 1.15, -0.2, if s < 0 then ROT else CYAN, nil, grad(0, 0, 24 * s)) end
	t.z(3, 0.4, 0, -0.75, 0, GOLD, "z", METALL)
	t.z(2.4, 0.5, 0, -0.75, 0, AKZENT, "z", METALL)
	for _, w in { 0, 45 } do t.q(1.05, 1.05, 0.2, 0, -0.75, 0.24, WEISS, NEON, grad(0, 0, w)) end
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
