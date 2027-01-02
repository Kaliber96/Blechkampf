--!strict
-- Zombies: wie alles aussieht, was man auf der Karte kaufen kann – Automaten, Kiste, Schmiede, Fallen, Geschütz, Hauptschalter, Schnellbahn, Rüstung, Granaten und die Extras.
-- Nur Formen, kein Ablauf. Der Server stellt sie auf (aufstellen), der Spieler-Teil bewegt sie (Modelle „Dreher“) und nimmt die Köpfe der Automaten als kleine Bilder in die Anzeige.
-- Maße: vorn ist −Z, unten ist y = 0. Dinge an der Wand reichen von z = 0 (Wand) nach vorn, alle anderen stehen mittig. So groß wie in ZmKarte.MASS erlaubt, nie größer.
local RS = game:GetService("ReplicatedStorage")
local W = require(RS.Shared.ZmWaren)

local M = {}
local rgb, V3 = Color3.fromRGB, Vector3.new
local PI = math.pi
local NEON, GLATT, METALL, RIFFEL, ROST = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.CorrodedMetal
local GLAS, EIS, STOFF = Enum.Material.Glass, Enum.Material.Ice, Enum.Material.Leather
local STAHL, HELL, DUNKEL, SCHWARZ = rgb(134, 142, 156), rgb(196, 202, 212), rgb(66, 72, 84), rgb(30, 33, 40)
local GELB, KUPFER, ROT, WEISS = rgb(246, 188, 38), rgb(198, 120, 64), rgb(255, 58, 44), rgb(244, 247, 255)
M.AUS = rgb(44, 48, 56) -- so sehen Lampen ohne Strom aus

local function dreh(x: number, y: number, z: number): CFrame return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z)) end
local ACHSE: { [string]: CFrame } = { x = CFrame.new(), y = dreh(0, 0, 90), z = dreh(0, 90, 0) }

-- ---------- Bausteine ----------
-- o: r = Drehung, t = durchsichtig, fest = man stößt an und trifft es, lampe = leuchtet nur mit Strom, licht = { Reichweite, Stärke }
type Zeug = { [string]: any }
local function zeug(m: Instance, basis: CFrame, bild: boolean?): Zeug
	local z: Zeug = { m = m, basis = basis, bild = bild }
	local nummer = 0
	local function fertig(p: BasePart, gr: Vector3, px: number, py: number, pz: number, farbe: Color3, mat: Enum.Material?, o: any?, form: CFrame?): BasePart
		local e = o or {}
		nummer = (nummer + 5) % 13
		p.Size = gr + V3(1, 1, 1) * (nummer * 0.005) -- ein Haar anders groß als die Nachbarn: So liegen nie zwei Flächen genau aufeinander (sonst flimmern sie)
		p.Anchored = true
		p.Color = farbe
		p.Material = mat or METALL
		p.Transparency = e.t or 0
		p.CastShadow = e.fest == true
		p.CanCollide = e.fest == true
		p.CanTouch = false
		p.CanQuery = e.fest == true
		if e.n then p.Name = e.n end
		p.CFrame = basis * CFrame.new(px, py, pz) * (e.r or CFrame.new()) * (form or CFrame.new())
		if e.lampe and not bild then
			p:SetAttribute("Lampe", farbe)
			p.Color, p.Material = M.AUS, GLAS
		end
		if e.licht and not bild then
			local l = Instance.new("PointLight")
			l.Range, l.Brightness, l.Color, l.Shadows = e.licht[1], e.licht[2], farbe, false
			l.Enabled = not e.lampe
			l.Parent = p
		end
		p.Parent = m
		return p
	end
	local function teil(form: Enum.PartType?): BasePart
		local p = Instance.new("Part")
		if form then p.Shape = form end
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		return p
	end
	function z.k(b: number, h: number, t: number, px: number, py: number, pz: number, farbe: Color3, mat: Enum.Material?, o: any?): BasePart
		return fertig(teil(), V3(b, h, t), px, py, pz, farbe, mat, o)
	end
	-- Keil: hinten hoch, vorn (−Z) flach
	function z.w(b: number, h: number, t: number, px: number, py: number, pz: number, farbe: Color3, mat: Enum.Material?, o: any?): BasePart
		return fertig(Instance.new("WedgePart"), V3(b, h, t), px, py, pz, farbe, mat, o)
	end
	-- Rolle: Durchmesser d, Länge l, längs der Achse „x“, „y“ oder „z“
	function z.y(d: number, l: number, achse: string, px: number, py: number, pz: number, farbe: Color3, mat: Enum.Material?, o: any?): BasePart
		return fertig(teil(Enum.PartType.Cylinder), V3(l, d, d), px, py, pz, farbe, mat, o, ACHSE[achse])
	end
	function z.q(d: number, px: number, py: number, pz: number, farbe: Color3, mat: Enum.Material?, o: any?): BasePart
		return fertig(teil(Enum.PartType.Ball), V3(d, d, d), px, py, pz, farbe, mat, o)
	end
	-- Reif aus n Stücken, steht senkrecht zur Achse; von/bis in Grad (0 = rechts, 90 = oben)
	function z.reif(r: number, dick: number, tief: number, n: number, px: number, py: number, pz: number, farbe: Color3, mat: Enum.Material?, o: any?, von: number?, bis: number?)
		local a0, a1 = von or 0, bis or 360
		local s = (a1 - a0) / n
		local lang = 2 * (r + dick / 2) * math.tan(math.rad(s / 2)) + 0.02
		for i = 1, n do
			local a = math.rad(a0 + (i - 0.5) * s)
			local e = table.clone(o or {})
			e.r = (e.lage or CFrame.new()) * CFrame.new(math.cos(a) * r, math.sin(a) * r, 0) * CFrame.Angles(0, 0, a)
			fertig(teil(), V3(dick, lang, tief), px, py, pz, farbe, mat, e)
		end
	end
	-- Gruppe, die sich dreht: Achse durch diesen Punkt, Grad je Sekunde. strom = nur, wenn Strom da ist
	function z.dreher(px: number, py: number, pz: number, achse: string, tempo: number, strom: boolean?): Zeug
		local g = Instance.new("Model")
		g.Name = "Dreher"
		local mitte = basis * CFrame.new(px, py, pz)
		g:SetAttribute("Mitte", mitte)
		g:SetAttribute("Achse", achse)
		g:SetAttribute("Tempo", tempo)
		if strom then g:SetAttribute("Strom", true) end
		g.Parent = m
		return zeug(g, mitte, bild)
	end
	return z
end
M.zeug = zeug
M.FALLE = {} :: { [string]: (Zeug, any) -> () }
M.spule = nil :: any

-- ---------- Köpfe der Automaten (auch die kleinen Bilder) ----------
-- Jeder ist rund 4 breit und 3,6 hoch, die Mitte liegt bei 0/0/0. Daran erkennt man den Automaten von weitem.
local KOPF: { [string]: (Zeug, Color3) -> () } = {}
-- Stahlhaut: ein Brustpanzer mit Schulterstücken
function KOPF.haut(z: Zeug, f: Color3)
	local hell, tief = f:Lerp(WEISS, 0.35), f:Lerp(SCHWARZ, 0.45)
	z.k(2.5, 2.7, 0.9, 0, -0.1, 0.1, tief, METALL, { fest = true })
	for _, s in { -1, 1 } do
		z.k(1.28, 1.5, 0.5, s * 0.66, 0.55, -0.5, f, METALL, { r = dreh(-8, s * -14, 0) })
		z.k(0.9, 0.5, 0.4, s * 0.52, -0.62, -0.48, hell, METALL, { r = dreh(6, s * -10, 0) })
		z.k(0.8, 0.5, 0.4, s * 0.46, -1.18, -0.42, f, METALL, { r = dreh(10, s * -10, 0) })
		z.q(1.35, s * 1.62, 0.95, 0.05, f, METALL)
		z.k(0.95, 0.3, 1.1, s * 1.68, 0.5, 0.05, hell, METALL, { r = dreh(0, 0, s * 16) })
		z.k(0.5, 0.9, 0.9, s * 0.8, 1.45, 0.15, tief, METALL, { r = dreh(0, 0, s * 20) })
		z.q(0.2, s * 1.12, 1.1, -0.72, HELL, METALL)
		z.q(0.2, s * 1.12, 0.1, -0.72, HELL, METALL)
	end
	z.y(0.62, 0.3, "z", 0, 0.25, -0.76, WEISS, NEON, { lampe = true })
end
-- Schrottmagnet: ein Hufeisen, an dem Zahnräder und Schrauben kleben
function KOPF.geld(z: Zeug, f: Color3)
	z.reif(1.25, 0.78, 0.8, 9, 0, 0.45, 0, f, METALL, { fest = true }, 0, 180)
	for _, s in { -1, 1 } do
		z.k(0.78, 0.95, 0.8, s * 1.25, -0.05, 0, f, METALL, { fest = true })
		z.k(0.82, 0.55, 0.84, s * 1.25, -0.8, 0, HELL, METALL)
	end
	local g = z.dreher(0, -0.95, -0.1, "z", 40, true)
	g.y(1.1, 0.34, "z", 0, 0, 0, GELB, METALL)
	for i = 1, 8 do
		local a = i * PI / 4
		g.k(0.3, 0.34, 0.32, math.cos(a) * 0.62, math.sin(a) * 0.62, 0, GELB, METALL, { r = CFrame.Angles(0, 0, a) })
	end
	g.y(0.42, 0.38, "z", 0, 0, 0, DUNKEL, METALL)
	z.y(0.3, 0.7, "x", -1.3, -1.25, -0.15, STAHL, METALL, { r = dreh(0, 0, 24) })
	z.y(0.55, 0.22, "z", 1.32, -1.3, -0.2, KUPFER, METALL)
	z.k(0.6, 0.18, 0.4, 1.05, -1.62, 0.1, STAHL, ROST, { r = dreh(0, 0, -18) })
	z.y(0.26, 0.5, "y", -1.0, -1.62, 0.15, KUPFER, METALL, { r = dreh(0, 0, 40) })
	for _, s in { -1, 1 } do z.k(0.5, 0.14, 0.86, s * 1.25, -0.42, 0, WEISS, NEON, { lampe = true }) end
end
-- Turbobeine: zwei Roboterbeine im Lauf, hinten Düsen
function KOPF.lauf(z: Zeug, f: Color3)
	local tief = f:Lerp(SCHWARZ, 0.55)
	local function bein(x: number, vor: number, knie: number)
		local h = z.m
		local b = zeug(h, z.basis * CFrame.new(x, 1.35, 0) * dreh(vor, 0, 0), z.bild)
		b.k(0.86, 1.6, 0.95, 0, -0.75, 0, f, METALL)
		b.k(0.5, 1.2, 0.16, 0, -0.75, -0.52, f:Lerp(WEISS, 0.5), METALL)
		b.y(0.72, 1.0, "x", 0, -1.6, 0, DUNKEL, METALL)
		local u = zeug(h, b.basis * CFrame.new(0, -1.6, 0) * dreh(knie, 0, 0), z.bild)
		u.k(0.66, 1.35, 0.7, 0, -0.75, 0, tief, METALL)
		u.k(0.8, 0.36, 1.35, 0, -1.55, -0.28, f, METALL)
		u.y(0.42, 0.7, "y", 0, -0.7, 0.55, STAHL, METALL)
		u.y(0.34, 0.2, "y", 0, -1.12, 0.55, rgb(255, 120, 40), NEON, { lampe = true })
	end
	z.k(2.4, 0.7, 1.1, 0, 1.45, 0, tief, METALL, { fest = true })
	z.y(0.9, 2.7, "x", 0, 1.45, 0, STAHL, METALL)
	bein(-0.72, 30, -40)
	bein(0.72, -18, -24)
end
-- Schnelllader: eine große Trommel voller Patronen
function KOPF.lader(z: Zeug, f: Color3)
	z.y(3.5, 0.9, "z", 0, 0, 0.35, f:Lerp(SCHWARZ, 0.4), METALL, { fest = true })
	z.reif(1.68, 0.22, 1.1, 14, 0, 0, 0.2, f, METALL)
	local g = z.dreher(0, 0, -0.1, "z", -50, true)
	g.y(3.1, 0.4, "z", 0, 0, 0, STAHL, METALL)
	for i = 1, 7 do
		local a = i * PI * 2 / 7
		local x, y = math.cos(a) * 1.06, math.sin(a) * 1.06
		g.y(0.78, 0.44, "z", x, y, -0.04, SCHWARZ, METALL)
		g.y(0.62, 0.66, "z", x, y, -0.12, GELB, METALL)
		g.y(0.22, 0.86, "z", x, y, -0.15, KUPFER, METALL)
	end
	g.y(0.95, 0.8, "z", 0, 0, -0.1, f, METALL)
	g.y(0.45, 0.86, "z", 0, 0, -0.12, WEISS, NEON, { lampe = true })
end
-- Granatenwerk: Trichter, aus dem Granaten auf eine Rutsche fallen
function KOPF.werk(z: Zeug, f: Color3)
	local tief = f:Lerp(SCHWARZ, 0.45)
	for i, b in { 3.3, 2.5, 1.7 } do z.k(b, 0.52, 1.9 - i * 0.2, 0, 1.75 - i * 0.5, 0.1, if i % 2 == 1 then f else tief, RIFFEL, { fest = true }) end
	for i = -1, 1 do
		local g = z.dreher(i * 0.9, 1.72, -0.05 + math.abs(i) * 0.15, "y", 30 + i * 12, true)
		g.q(0.86, 0, 0, 0, tief, METALL)
		g.k(0.3, 0.24, 0.3, 0, 0.5, 0, STAHL, METALL)
		g.k(0.12, 0.5, 0.2, 0.3, 0.32, 0, GELB, METALL, { r = dreh(0, 0, -28) })
	end
	z.y(1.0, 1.0, "y", 0, -0.35, 0, STAHL, METALL)
	z.k(1.5, 0.22, 2.1, 0, -1.3, -0.35, DUNKEL, RIFFEL, { r = dreh(-22, 0, 0) })
	for _, s in { -1, 1 } do z.k(0.16, 0.5, 2.1, s * 0.8, -1.16, -0.35, f, METALL, { r = dreh(-22, 0, 0) }) end
	z.q(0.95, 0, -0.92, -0.75, f, METALL)
	z.k(0.32, 0.26, 0.32, 0, -0.42, -0.75, STAHL, METALL)
	z.k(3.4, 0.14, 0.12, 0, 0.98, -0.78, GELB, NEON, { lampe = true })
end
-- Rettungsfunk: Funkschüssel mit Strahler auf einem Mast
function KOPF.helfer(z: Zeug, f: Color3)
	z.y(0.4, 1.9, "y", 0, -1.0, 0.4, STAHL, METALL, { fest = true })
	z.k(1.2, 0.35, 1.0, 0, -1.7, 0.3, DUNKEL, METALL)
	local g = z.dreher(0, 0.3, 0.2, "y", 34, true)
	local lage = dreh(24, 0, 0)
	g.y(3.3, 0.16, "z", 0, 0.1, 0.12, HELL, METALL, { r = lage })
	g.reif(1.6, 0.34, 0.5, 14, 0, 0.1, -0.02, f, METALL, { lage = lage })
	g.reif(1.0, 0.16, 0.3, 12, 0, 0.1, -0.02, f:Lerp(WEISS, 0.4), METALL, { lage = lage })
	for i = 1, 3 do
		local a = i * PI * 2 / 3 + PI / 2
		g.k(0.12, 0.12, 1.5, math.cos(a) * 0.6, 0.45 + math.sin(a) * 0.55, -0.72, STAHL, METALL, { r = lage * CFrame.Angles(math.sin(a) * 0.62, -math.cos(a) * 0.62, 0) })
	end
	g.q(0.62, 0, 0.72, -1.3, f, NEON, { lampe = true })
end
-- Tauchpanzer: ein runder Taucherhelm mit vergittertem Fenster und Schläuchen
function KOPF.druck(z: Zeug, f: Color3)
	z.q(3.1, 0, 0.25, 0.1, f, METALL, { fest = true })
	z.y(2.5, 0.6, "y", 0, -1.35, 0.1, KUPFER, METALL)
	z.y(2.8, 0.22, "y", 0, -1.58, 0.1, f:Lerp(SCHWARZ, 0.4), METALL)
	z.y(1.75, 0.5, "z", 0, 0.35, -1.3, KUPFER, METALL)
	z.y(1.35, 0.54, "z", 0, 0.35, -1.34, rgb(120, 230, 255), NEON, { lampe = true })
	for _, x in { -0.4, 0, 0.4 } do z.k(0.12, 1.4, 0.12, x, 0.35, -1.66, KUPFER, METALL) end
	z.k(1.4, 0.12, 0.12, 0, 0.35, -1.66, KUPFER, METALL)
	for i = 1, 8 do
		local a = i * PI / 4
		z.q(0.22, math.cos(a) * 0.78, 0.35 + math.sin(a) * 0.78, -1.5, HELL, METALL)
	end
	for _, s in { -1, 1 } do
		z.y(0.9, 0.5, "x", s * 1.5, 0.3, 0.1, KUPFER, METALL)
		z.y(0.4, 1.7, "y", s * 1.72, -0.6, 0.3, SCHWARZ, STOFF)
	end
	z.y(0.7, 0.5, "y", 0, 1.8, 0.1, KUPFER, METALL)
end
-- Frosthülle: ein Kranz aus Eiszacken um ein Gebläse
function KOPF.frost(z: Zeug, f: Color3)
	z.y(2.2, 0.8, "z", 0, -0.2, 0.2, f:Lerp(SCHWARZ, 0.55), METALL, { fest = true })
	z.reif(1.1, 0.24, 0.95, 12, 0, -0.2, 0.1, HELL, METALL)
	local g = z.dreher(0, -0.2, -0.3, "z", 160, true)
	for i = 1, 4 do g.k(0.42, 0.95, 0.1, math.cos(i * PI / 2) * 0.5, math.sin(i * PI / 2) * 0.5, 0, STAHL, METALL, { r = CFrame.Angles(0, 0, i * PI / 2 - PI / 2) * dreh(0, 28, 0) }) end
	g.y(0.42, 0.3, "z", 0, 0, 0, f, NEON, { lampe = true })
	for i, h in { 0.65, 0.85, 1.05, 0.85, 0.65 } do
		local w = (i - 3) * -30
		local r = 1.15 + h / 2
		local a = math.rad(90 + w)
		z.k(0.62, h, 0.62, math.cos(a) * r, -0.2 + math.sin(a) * r, 0.1, f, EIS, { r = dreh(0, 0, w) * dreh(0, 45, 0), t = 0.12 })
		z.k(0.34, h * 0.7, 0.34, math.cos(a) * (r + h * 0.42), -0.2 + math.sin(a) * (r + h * 0.42), 0.1, WEISS, EIS, { r = dreh(0, 0, w) * dreh(0, 45, 0), t = 0.05 })
	end
	for i, l in { 0.8, 0.5, 0.95, 0.6 } do z.k(0.24, l, 0.24, -1.35 + i * 0.54, -1.25 - l / 2, -0.2, f, EIS, { t = 0.1, r = dreh(0, 45, 0) }) end
	z.k(2.6, 0.24, 1.0, 0, -1.25, 0.1, HELL, METALL)
end
-- Spürnase: der Kopf eines Blechhunds
function KOPF.spuer(z: Zeug, f: Color3)
	local tief, hell = f:Lerp(SCHWARZ, 0.5), f:Lerp(WEISS, 0.4)
	z.k(2.3, 2.0, 1.7, 0, 0.35, 0.3, f, METALL, { fest = true })
	z.k(1.3, 1.0, 1.5, 0, -0.25, -1.0, hell, METALL)
	z.k(1.2, 0.3, 1.3, 0, -0.98, -0.85, tief, METALL, { r = dreh(-8, 0, 0) })
	z.q(0.62, 0, 0.2, -1.78, SCHWARZ, GLATT)
	for _, s in { -1, 1 } do
		z.k(0.62, 1.5, 0.95, s * 1.36, 0.75, 0.35, tief, METALL, { r = dreh(0, 0, s * 16) })
		z.k(0.5, 0.45, 0.8, s * 1.62, -0.02, 0.35, f, METALL, { r = dreh(0, 0, s * 16) })
		z.y(0.72, 0.3, "z", s * 0.62, 0.72, -0.6, SCHWARZ, METALL)
		z.y(0.5, 0.34, "z", s * 0.62, 0.72, -0.64, GELB, NEON, { lampe = true })
		z.k(0.2, 0.2, 0.2, s * 0.32, -0.75, -1.55, WEISS, GLATT)
	end
	z.k(2.36, 0.24, 1.76, 0, 1.36, 0.3, tief, METALL)
	z.y(1.9, 0.4, "y", 0, -1.0, 0.5, STAHL, METALL)
	z.y(0.12, 0.5, "y", 0.7, 1.65, 0.6, STAHL, METALL)
	z.q(0.3, 0.7, 1.95, 0.6, ROT, NEON, { lampe = true })
end
-- Zweiter Kern: eine schwebende Kugel zwischen drei Ringen
function KOPF.chance(z: Zeug, f: Color3)
	z.q(1.35, 0, 0, 0, rgb(120, 220, 255), NEON, { lampe = true, licht = { 14, 1.4 } })
	z.q(1.75, 0, 0, 0, f, GLAS, { t = 0.6 })
	local a = z.dreher(0, 0, 0, "y", 60, true)
	a.reif(1.5, 0.2, 0.34, 16, 0, 0, 0, f, METALL)
	local b = z.dreher(0, 0, 0, "x", 44, true)
	b.reif(1.22, 0.16, 0.28, 16, 0, 0, 0, KUPFER, METALL, { lage = dreh(90, 0, 0) })
	for _, s in { -1, 1 } do
		z.k(0.5, 3.5, 0.6, s * 1.9, 0, 0.3, HELL, METALL, { fest = true })
		z.k(0.9, 0.3, 0.4, s * 1.6, 1.5, 0.2, STAHL, METALL, { r = dreh(0, 0, s * -22) })
		z.k(0.9, 0.3, 0.4, s * 1.6, -1.5, 0.2, STAHL, METALL, { r = dreh(0, 0, s * 22) })
	end
end
M.KOPF = KOPF

-- ---------- Körper der Automaten ----------
-- z = 0 ist die Wand. Jeder hat unten Sockel, vorn Ausgabe und Bedienfeld, sonst eine eigene Form
local RUMPF: { [string]: (Zeug, Color3) -> number } = {} -- gibt zurück, wie hoch die Mitte des Kopfs sitzt
local function fuss(z: Zeug, b: number, t: number)
	z.k(b, 0.5, t, 0, 0.25, -t / 2, SCHWARZ, RIFFEL, { fest = true })
end
local function feld(z: Zeug, y: number, tief: number, f: Color3, b: number?) -- Bedienfeld, Einwurf, Ausgabefach
	local x = b or 2.2
	z.k(x, 1.15, 0.14, 0, y, tief - 0.05, SCHWARZ, GLATT)
	z.k(x * 0.52, 0.72, 0.1, -x * 0.17, y + 0.08, tief - 0.12, f:Lerp(WEISS, 0.25), NEON, { lampe = true, licht = { 9, 0.7 } })
	for i = 0, 2 do z.k(0.24, 0.18, 0.12, x * 0.33, y + 0.34 - i * 0.3, tief - 0.12, if i == 0 then f else HELL, METALL) end
	z.k(x * 0.9, 0.75, 0.16, 0, y - 1.5, tief - 0.04, SCHWARZ, METALL)
	z.k(x * 0.98, 0.14, 0.4, 0, y - 1.92, tief - 0.16, HELL, METALL)
end
local function kasten(z: Zeug, f: Color3, b: number, t: number, h: number)
	fuss(z, b + 0.3, t + 0.2)
	z.k(b, h, t, 0, 0.5 + h / 2, -t / 2, f:Lerp(SCHWARZ, 0.25), METALL, { fest = true })
end
function RUMPF.haut(z: Zeug, f: Color3)
	kasten(z, f, 3.6, 2.2, 4.4)
	for _, s in { -1, 1 } do
		z.k(0.5, 4.7, 2.5, s * 1.85, 2.75, -1.25, f, METALL, { fest = true })
		for i = 0, 3 do z.q(0.24, s * 1.85, 1.1 + i * 1.1, -2.5, HELL, METALL) end
	end
	feld(z, 3.6, -2.25, f)
	return 6.9
end
function RUMPF.geld(z: Zeug, f: Color3)
	kasten(z, f, 3.2, 2.0, 3.6)
	z.w(3.2, 1.0, 2.0, 0, 4.6, -1.0, f, METALL)
	feld(z, 3.0, -2.05, f)
	for _, s in { -1, 1 } do z.y(0.4, 4.4, "y", s * 1.85, 2.6, -0.6, KUPFER, METALL) end
	z.k(0.7, 1.6, 0.6, 0, 5.4, -0.5, STAHL, METALL)
	return 6.75
end
function RUMPF.lauf(z: Zeug, f: Color3)
	fuss(z, 4.3, 2.9)
	z.k(3.0, 3.4, 1.4, 0, 2.2, -0.7, f:Lerp(SCHWARZ, 0.3), METALL, { fest = true })
	z.k(2.6, 0.35, 2.5, 0, 0.68, -1.5, DUNKEL, STOFF)
	for i = 0, 3 do z.y(0.4, 2.8, "x", 0, 0.62, -0.7 - i * 0.6, STAHL, METALL) end
	for _, s in { -1, 1 } do z.k(0.36, 7.8, 0.6, s * 1.75, 4.3, -0.8, f, METALL, { fest = true }) end
	feld(z, 3.2, -1.45, f, 2.0)
	return 6.75
end
function RUMPF.lader(z: Zeug, f: Color3)
	fuss(z, 3.4, 2.6)
	z.k(2.2, 4.4, 1.9, 0, 2.7, -0.95, f:Lerp(SCHWARZ, 0.25), METALL, { fest = true })
	for _, s in { -1, 1 } do
		z.w(1.9, 2.2, 0.7, s * 1.42, 1.6, -0.95, f, METALL, { r = dreh(0, s * -90, 0), fest = true })
		for i = 0, 4 do z.y(0.34, 0.7, "x", s * 1.3, 3.0 + i * 0.4, -1.4, GELB, METALL) end
	end
	feld(z, 3.6, -1.95, f, 1.8)
	return 6.85
end
function RUMPF.werk(z: Zeug, f: Color3)
	kasten(z, f, 3.9, 2.3, 3.4)
	z.k(4.2, 0.3, 2.6, 0, 4.0, -1.3, f, RIFFEL)
	for _, s in { -1, 1 } do z.k(0.3, 1.9, 0.3, s * 1.5, 5.0, -0.5, STAHL, METALL, { r = dreh(0, 0, s * -8) }) end
	feld(z, 2.9, -2.35, f, 2.6)
	return 6.35
end
function RUMPF.helfer(z: Zeug, f: Color3)
	fuss(z, 3.6, 2.6)
	z.y(2.7, 4.2, "y", 0, 2.6, -1.35, f:Lerp(SCHWARZ, 0.25), METALL, { fest = true })
	for _, y in { 0.9, 4.5 } do z.y(2.95, 0.3, "y", 0, y, -1.35, f, METALL) end
	feld(z, 3.5, -2.62, f, 1.7)
	z.y(0.22, 1.5, "y", 1.5, 3.2, -1.5, SCHWARZ, STOFF)
	z.k(0.4, 0.9, 0.5, 1.6, 3.9, -1.6, DUNKEL, METALL)
	return 6.7
end
function RUMPF.druck(z: Zeug, f: Color3)
	fuss(z, 4.2, 2.9)
	z.k(3.3, 4.2, 2.3, 0, 2.6, -1.15, f:Lerp(SCHWARZ, 0.3), METALL, { fest = true })
	for _, s in { -1, 1 } do
		z.y(0.9, 3.4, "y", s * 1.75, 2.4, -1.4, f, METALL, { fest = true })
		z.q(0.9, s * 1.75, 4.1, -1.4, f, METALL)
	end
	feld(z, 3.5, -2.35, f, 2.0)
	return 6.75
end
function RUMPF.frost(z: Zeug, f: Color3)
	kasten(z, f, 3.4, 2.2, 4.3)
	for i = 0, 5 do z.k(3.7, 0.16, 2.4, 0, 1.1 + i * 0.68, -1.15, HELL, METALL) end
	for i, h in { 0.9, 0.5, 0.7 } do z.k(0.6, h, 0.6, -2.05 + i * 0.3 + (if i == 3 then 2.9 else 0), 0.5 + h / 2, -2.3, f, EIS, { t = 0.1, r = dreh(8, i * 30, 6) }) end
	feld(z, 3.4, -2.4, f, 2.0)
	return 6.75
end
function RUMPF.spuer(z: Zeug, f: Color3)
	fuss(z, 3.8, 2.8)
	z.k(3.0, 3.2, 1.9, 0, 3.2, -1.0, f:Lerp(SCHWARZ, 0.25), METALL, { fest = true })
	for _, s in { -1, 1 } do
		z.k(0.8, 1.5, 1.0, s * 1.1, 1.2, -1.0, f, METALL, { fest = true })
		z.k(0.9, 0.45, 1.5, s * 1.1, 0.7, -1.4, f:Lerp(WEISS, 0.35), METALL)
	end
	z.y(1.9, 0.5, "y", 0, 5.0, -1.1, ROT, STOFF)
	z.y(0.6, 0.16, "z", 0, 4.75, -2.1, GELB, METALL)
	feld(z, 3.75, -1.95, f, 2.0)
	return 6.75
end
function RUMPF.chance(z: Zeug, f: Color3)
	fuss(z, 4.4, 2.9)
	z.k(4.0, 1.6, 2.4, 0, 1.3, -1.2, DUNKEL, METALL, { fest = true })
	z.k(3.2, 2.6, 1.8, 0, 3.4, -0.9, f:Lerp(STAHL, 0.3), METALL, { fest = true })
	for _, s in { -1, 1 } do z.w(1.8, 1.4, 0.55, s * 1.86, 2.8, -0.9, HELL, METALL, { r = dreh(0, s * -90, 0) }) end
	z.k(4.0, 0.12, 0.12, 0, 2.05, -2.42, rgb(120, 220, 255), NEON, { lampe = true })
	feld(z, 3.7, -1.85, rgb(120, 220, 255), 2.0)
	return 6.85
end

-- ---------- Granaten ----------
local GRANATE: { [string]: (Zeug, Color3) -> () } = {}
function GRANATE.splitter(z: Zeug, f: Color3) -- gerippter Körper, Bügel, Ring
	for i = -2, 2 do z.y(1.16 - math.abs(i) * 0.17, 0.27, "y", 0, i * 0.27, 0, if i % 2 == 0 then rgb(86, 96, 62) else rgb(66, 74, 48), METALL) end
	for i = 1, 6 do z.k(0.1, 1.05, 0.1, math.cos(i * PI / 3) * 0.55, 0, math.sin(i * PI / 3) * 0.55, rgb(52, 58, 38), METALL, { r = CFrame.Angles(0, -i * PI / 3, 0) }) end
	z.y(0.5, 0.36, "y", 0, 0.82, 0, STAHL, METALL)
	z.k(0.2, 0.95, 0.26, 0.55, 0.5, 0, HELL, METALL, { r = dreh(0, 0, 14) })
	z.k(0.62, 0.14, 0.26, 0.2, 1.02, 0, HELL, METALL)
	z.reif(0.24, 0.08, 0.08, 10, -0.5, 0.86, 0, GELB, METALL)
	z.y(1.2, 0.1, "y", 0, 0, 0, f, NEON)
end
function GRANATE.kaelte(z: Zeug, f: Color3) -- Metallkäfig, darin ein Eisblock
	z.k(0.72, 1.0, 0.72, 0, 0, 0, f, EIS, { r = dreh(0, 45, 0) })
	z.k(0.5, 0.7, 0.5, 0, 0, 0, WEISS, NEON, { r = dreh(0, 20, 0) })
	for _, y in { -0.62, 0.62 } do z.y(1.2, 0.22, "y", 0, y, 0, STAHL, METALL) end
	for i = 1, 4 do z.k(0.16, 1.1, 0.16, math.cos(i * PI / 2) * 0.5, 0, math.sin(i * PI / 2) * 0.5, HELL, METALL) end
	z.y(0.52, 0.24, "y", 0, 0.84, 0, DUNKEL, METALL)
	z.k(0.7, 0.14, 0.24, 0.14, 1.02, 0, f, METALL)
	for i = 1, 3 do z.k(0.24, 0.5, 0.24, math.cos(i * 2.1) * 0.62, -0.2 + i * 0.12, math.sin(i * 2.1) * 0.62, f, EIS, { r = dreh(20 * i, 45, 24) }) end
end
function GRANATE.brand(z: Zeug, f: Color3) -- flacher Kessel mit Glutschlitzen und Handrad
	z.y(1.35, 0.8, "y", 0, -0.1, 0, rgb(120, 46, 34), METALL)
	z.y(1.42, 0.14, "y", 0, 0.28, 0, DUNKEL, METALL)
	z.y(1.42, 0.14, "y", 0, -0.48, 0, DUNKEL, METALL)
	for i = 1, 8 do z.k(0.16, 0.42, 0.1, math.cos(i * PI / 4) * 0.68, -0.1, math.sin(i * PI / 4) * 0.68, f, NEON, { r = CFrame.Angles(0, -i * PI / 4 + PI / 2, 0) }) end
	z.y(0.4, 0.4, "y", 0, 0.52, 0, STAHL, METALL)
	z.reif(0.42, 0.13, 0.13, 10, 0, 0.78, 0, GELB, METALL, { lage = dreh(90, 0, 0) })
	z.k(0.8, 0.09, 0.1, 0, 0.78, 0, GELB, METALL)
end
function GRANATE.magnet(z: Zeug, f: Color3) -- Kugel zwischen zwei Hufeisen
	z.q(0.86, 0, 0, 0, f, NEON)
	for _, s in { -1, 1 } do
		z.reif(0.66, 0.26, 0.3, 7, 0, s * 0.12, 0, if s > 0 then rgb(196, 44, 52) else rgb(70, 96, 190), METALL, { lage = dreh(0, if s > 0 then 0 else 90, if s > 0 then 0 else 180) }, 0, 180)
	end
	for i = 0, 3 do
		local a = i * PI / 2
		z.k(0.3, 0.24, 0.32, math.cos(a) * 0.66, 0, math.sin(a) * 0.66, HELL, METALL, { r = CFrame.Angles(0, -a, 0) })
	end
	z.y(0.3, 0.3, "y", 0, 0.98, 0, STAHL, METALL)
end
M.GRANATE = GRANATE

-- ---------- Stationen ----------
local STATION: { [string]: (Zeug, string) -> () } = {}
-- Leuchtschild über einer Station: dunkle Tafel im farbigen Rahmen. Name und Preis schreibt der Spieler-Teil darauf, in seiner Sprache (ZmOrte).
-- y = Mitte der Tafel, tief = wie weit sie vor der Wand hängt, stab = wie weit ihre Halter nach unten reichen
local function schild(z: Zeug, b: number, h: number, y: number, tief: number, f: Color3, stab: number?)
	if stab then
		for _, s in { -1, 1 } do z.k(0.18, stab, 0.18, s * (b / 2 - 0.5), y - h / 2 - stab / 2, -tief + 0.1, STAHL, METALL) end
	end
	z.k(b, h, 0.16, 0, y, -tief, rgb(18, 21, 28), GLATT, { n = "Schild" })
	for _, s in { -1, 1 } do
		z.k(b + 0.16, 0.12, 0.26, 0, y + s * (h / 2 + 0.03), -tief, f, NEON)
		z.k(0.12, h + 0.1, 0.26, s * (b / 2 + 0.03), y, -tief, f, NEON)
	end
end
function STATION.automat(z: Zeug, ware: string)
	local f = W.PERK[ware].farbe
	local y = RUMPF[ware](z, f)
	if ware ~= "lauf" then z.k(1.3, 1.9, 0.9, 0, y - 1.9, -0.75, DUNKEL, METALL, { fest = true }) end -- Hals: Körper und Kopf hängen zusammen
	KOPF[ware](zeug(z.m, z.basis * CFrame.new(0, y, if ware == "lauf" then -1.5 elseif ware == "druck" then -1.4 else -1.15), z.bild), f)
	z.k(4.2, 0.08, 0.9, 0, 0.06, -2.55, f, NEON, { lampe = true })
	schild(z, 4.2, 1.1, 10.0, 0.35, f)
end
-- Waffe an der Wand: Lochblech im Rahmen; die Waffe selbst hängt der Spieler-Teil hinein (ZmOrte)
function STATION.waffe(z: Zeug, _ware: string)
	if z.dach then
		-- auf dem Dach reicht die Brüstung nur bis zum Knie: Die Tafel hat dort ihre eigene Rückwand auf zwei Pfosten
		z.k(6, 3.8, 0.3, 0, 5.1, 0.2, STAHL, METALL, { fest = true })
		for _, s in { -1, 1 } do z.k(0.4, 7.2, 0.42, s * 2.8, 3.6, 0.2, DUNKEL, METALL, { fest = true }) end
	end
	z.k(5.8, 3.2, 0.2, 0, 4.6, -0.1, DUNKEL, RIFFEL)
	for _, s in { -1, 1 } do
		z.k(5.9, 0.22, 0.34, 0, 4.6 + s * 1.6, -0.17, GELB, METALL)
		z.k(0.22, 3.4, 0.34, s * 2.85, 4.6, -0.17, GELB, METALL)
		z.k(0.24, 0.5, 0.4, s * 1.1, 4.1, -0.3, STAHL, METALL)
	end
	z.k(5.0, 0.12, 0.16, 0, 6.0, -0.4, rgb(255, 236, 190), NEON, { licht = { 10, 0.8 } })
	schild(z, 4.6, 0.9, 2.4, 0.12, GELB)
end
function STATION.granaten(z: Zeug, ware: string)
	local g = W.GRANATE[ware]
	z.k(4.3, 2.3, 2.6, 0, 1.15, -1.3, rgb(84, 92, 62), METALL, { fest = true })
	for _, s in { -1, 1 } do z.k(0.24, 2.4, 2.75, s * 1.6, 1.2, -1.3, DUNKEL, METALL) end
	z.k(4.3, 0.24, 2.7, 0, 2.36, -1.35, g.farbe:Lerp(SCHWARZ, 0.35), METALL)
	z.k(3.8, 0.2, 2.1, 0, 2.46, -1.4, SCHWARZ, STOFF)
	z.k(4.3, 2.0, 0.2, 0, 3.6, -0.2, rgb(84, 92, 62), METALL, { r = dreh(-10, 0, 0) })
	z.k(3.7, 0.12, 0.1, 0, 4.3, -0.5, g.farbe, NEON, { licht = { 9, 0.9 } })
	for i = 0, 2 do GRANATE[ware](zeug(z.m, z.basis * CFrame.new(-1.25 + i * 1.25, 3.2, -1.5) * dreh(0, i * 40, 0), true), g.farbe) end
	z.k(2.2, 0.8, 0.1, 0, 1.2, -2.64, g.farbe, METALL)
	schild(z, 4.1, 0.95, 5.2, 0.3, g.farbe, 0.4)
end
function STATION.schmiede(z: Zeug, ware: string)
	local f = if ware == "kraft" then rgb(255, 120, 34) else rgb(90, 200, 255)
	z.k(9, 0.4, 6, 0, 0.2, -3, SCHWARZ, RIFFEL, { fest = true })
	-- Ofen links, Presse in der Mitte, Greifarm rechts
	z.k(3.0, 5.2, 3.0, -2.9, 3.0, -1.6, rgb(112, 62, 48), Enum.Material.Brick, { fest = true })
	z.k(1.9, 1.5, 0.3, -2.9, 2.4, -3.05, SCHWARZ, METALL)
	z.k(1.6, 1.2, 0.2, -2.9, 2.3, -3.16, f, NEON, { lampe = true, licht = { 18, 1.8 } })
	for i = -1, 1 do z.k(0.14, 1.4, 0.16, -2.9 + i * 0.5, 2.4, -3.3, DUNKEL, METALL) end
	z.y(1.3, 3.0, "y", -2.9, 7.0, -1.4, DUNKEL, ROST, { fest = true })
	z.y(1.7, 0.4, "y", -2.9, 8.4, -1.4, STAHL, METALL)
	for _, s in { -1, 1 } do z.k(0.6, 7.6, 0.9, 0.5 + s * 1.5, 4.2, -1.8, STAHL, METALL, { fest = true }) end
	z.k(4.2, 1.1, 1.5, 0.5, 8.0, -1.8, GELB, METALL, { fest = true })
	z.y(0.9, 2.2, "y", 0.5, 6.5, -1.8, HELL, METALL)
	z.k(1.9, 1.2, 1.6, 0.5, 5.0, -1.8, DUNKEL, METALL, { n = "Stempel" })
	z.k(2.0, 1.4, 1.8, 0.5, 1.1, -2.0, DUNKEL, METALL, { fest = true })
	z.k(2.8, 0.7, 1.9, 0.5, 2.1, -2.0, STAHL, METALL, { fest = true })
	z.k(1.7, 0.2, 0.5, 0.5, 2.55, -2.0, f, NEON, { lampe = true })
	z.y(1.7, 1.0, "y", 3.3, 0.9, -2.2, GELB, METALL, { fest = true })
	z.k(0.7, 3.2, 0.8, 3.2, 2.9, -2.1, GELB, METALL, { r = dreh(0, 0, -8), fest = true })
	z.q(1.1, 3.0, 4.5, -2.1, DUNKEL, METALL)
	z.k(2.0, 0.55, 0.6, 2.2, 4.8, -2.1, GELB, METALL, { r = dreh(0, 0, -20) })
	for _, s in { -1, 1 } do z.k(0.5, 0.16, 0.16, 1.05, 5.0, -2.1 + s * 0.25, STAHL, METALL) end
	z.k(2.6, 1.5, 0.3, 3.0, 1.6, -5.2, SCHWARZ, METALL, { r = dreh(-30, 0, 0) })
	z.k(2.2, 1.0, 0.2, 3.0, 1.72, -5.36, f, NEON, { r = dreh(-30, 0, 0), lampe = true })
	z.k(0.5, 1.3, 0.5, 3.0, 0.9, -5.0, STAHL, METALL, { fest = true })
	schild(z, 6.6, 1.1, 9.35, 0.9, f)
end
function STATION.ruestung(z: Zeug, ware: string)
	z.k(5.8, 0.4, 2.9, 0, 0.2, -1.45, SCHWARZ, RIFFEL, { fest = true })
	z.k(5.4, 7.2, 0.5, 0, 4.0, -0.25, DUNKEL, METALL, { fest = true })
	if ware == "panzer" then
		local f = rgb(110, 150, 210)
		for _, s in { -1, 1 } do z.k(0.4, 7.2, 1.2, s * 2.6, 4.0, -0.7, STAHL, METALL, { fest = true }) end
		z.y(0.3, 5.0, "x", 0, 6.9, -1.0, HELL, METALL)
		for i = -1, 1 do
			local x = i * 1.65
			z.k(0.12, 0.8, 0.12, x, 6.5, -1.0, HELL, METALL)
			z.k(1.35, 1.5, 0.5, x, 5.3, -1.0, if i == 0 then f:Lerp(WEISS, 0.3) else f, METALL)
			z.k(1.0, 0.45, 0.45, x, 4.3, -0.98, f, METALL)
			z.k(0.9, 0.4, 0.42, x, 3.8, -0.95, f:Lerp(SCHWARZ, 0.3), METALL)
			for _, s in { -1, 1 } do z.q(0.6, x + s * 0.62, 5.95, -1.0, f, METALL) end
		end
		z.k(5.0, 1.8, 1.8, 0, 1.3, -1.4, f:Lerp(SCHWARZ, 0.5), METALL, { fest = true })
		for i = -1, 1 do z.k(1.4, 1.2, 0.12, i * 1.6, 1.35, -2.34, STAHL, METALL) end
		z.k(5.0, 0.12, 0.2, 0, 7.5, -0.7, f:Lerp(WEISS, 0.4), NEON, { licht = { 10, 0.8 } })
		schild(z, 5.2, 0.95, 8.25, 0.45, f)
	else
		local f = rgb(80, 220, 130)
		-- Reparaturbucht: zwei Schweißarme über einem Standplatz
		z.y(2.6, 0.3, "y", 0, 0.5, -1.5, STAHL, RIFFEL)
		z.y(2.8, 0.12, "y", 0, 0.46, -1.5, f, NEON, { licht = { 10, 0.9 } })
		z.k(1.6, 4.4, 0.4, 0, 3.2, -0.6, f:Lerp(SCHWARZ, 0.45), METALL, { fest = true })
		for _, s in { -1, 1 } do
			z.k(0.9, 6.6, 0.9, s * 2.3, 3.7, -0.9, HELL, METALL, { fest = true })
			z.q(1.0, s * 2.1, 6.3, -1.2, DUNKEL, METALL)
			z.k(0.42, 0.42, 1.5, s * 1.95, 6.25, -1.7, f, METALL, { r = dreh(12, s * -14, 0) })
			z.q(0.6, s * 1.8, 6.1, -2.3, DUNKEL, METALL)
			z.k(0.26, 1.0, 0.26, s * 1.42, 5.92, -2.25, STAHL, METALL, { r = dreh(0, 0, s * -64) }) -- hoch über dem Kopf: Wer in der Bucht steht, hat freie Sicht
			z.q(0.3, s * 0.98, 5.7, -2.2, rgb(190, 240, 255), NEON)
		end
		z.k(5.4, 0.7, 1.4, 0, 7.4, -0.8, f:Lerp(SCHWARZ, 0.3), METALL)
		schild(z, 5.2, 0.95, 8.35, 0.8, f)
	end
end
function STATION.strom(z: Zeug, _ware: string)
	z.k(4.4, 7.6, 1.0, 0, 3.8, -0.5, rgb(74, 88, 84), METALL, { fest = true })
	for _, s in { -1, 1 } do
		z.k(0.2, 7.7, 1.15, s * 2.14, 3.85, -0.6, GELB, METALL)
		z.y(0.34, 1.2, "y", s * 1.2, 7.4, -0.5, SCHWARZ, STOFF)
	end
	z.k(3.4, 0.9, 0.12, 0, 6.6, -1.02, SCHWARZ, METALL)
	for i = 0, 4 do z.y(0.42, 0.16, "z", -1.2 + i * 0.6, 6.6, -1.1, rgb(90, 255, 130), NEON, { lampe = true }) end
	for i = 0, 2 do
		z.y(0.9, 0.2, "z", -1.15 + i * 1.15, 5.3, -1.05, HELL, METALL)
		z.y(0.7, 0.24, "z", -1.15 + i * 1.15, 5.3, -1.07, WEISS, GLATT)
		z.k(0.06, 0.32, 0.1, -1.15 + i * 1.15, 5.36, -1.2, ROT, GLATT, { r = dreh(0, 0, 40 - i * 30) })
	end
	z.k(1.7, 2.9, 0.2, 0, 2.9, -1.05, SCHWARZ, RIFFEL)
	for i = 0, 5 do z.k(0.28, 0.5, 0.06, -0.72 + i * 0.29, 4.5, -1.16, if i % 2 == 0 then GELB else SCHWARZ, GLATT, { r = dreh(0, 0, 24) }) end
	z.y(0.7, 0.5, "x", 0, 2.7, -1.2, STAHL, METALL)
	local h = Instance.new("Model") -- der Hebel: oben = aus, unten = an (M.strom klappt ihn um)
	h.Name = "Hebel"
	h.Parent = z.m
	local g = zeug(h, z.basis * CFrame.new(0, 2.7, -1.2) * dreh(-28, 0, 0), true)
	h:SetAttribute("Mitte", z.basis * CFrame.new(0, 2.7, -1.2))
	g.k(0.3, 1.5, 0.3, 0, 0.75, 0, STAHL, METALL)
	g.y(0.46, 1.2, "x", 0, 1.5, 0, ROT, GLATT)
	z.y(0.7, 0.16, "z", 1.55, 2.6, -1.08, ROT, NEON, { n = "Rot", licht = { 14, 1.4 } })
	schild(z, 4.2, 0.85, 8.3, 0.4, GELB)
end
-- Werkbank: schwerer Tisch mit Schraubstock, Werkzeugwand und Arbeitslampe. Obendrauf liegt die eigene Waffe (legt der Spieler-Teil hin, ZmOrte).
-- Verstärken: orange, mit Schleifstein und Bohrer. Munition: blau, mit Patronenpresse und Munitionskisten
function STATION.werkbank(z: Zeug, ware: string)
	local kraft = ware == "kraft"
	local f = if kraft then rgb(255, 120, 34) else rgb(70, 170, 255)
	local HOLZ, BRETT = rgb(150, 104, 62), Enum.Material.WoodPlanks
	-- Gestell, Platte, Schubladen
	for _, s in { -1, 1 } do
		z.k(0.5, 2.5, 2.4, s * 3.3, 1.25, -1.45, DUNKEL, METALL, { fest = true })
		z.k(0.7, 0.16, 2.7, s * 3.3, 0.08, -1.45, SCHWARZ, RIFFEL)
		z.k(0.62, 0.3, 0.3, s * 3.3, 2.3, -2.72, f, METALL)
	end
	z.k(7.4, 0.36, 2.9, 0, 2.68, -1.5, HOLZ, BRETT, { fest = true })
	z.k(7.5, 0.4, 0.14, 0, 2.66, -2.93, f:Lerp(SCHWARZ, 0.25), METALL)
	z.k(6.1, 0.14, 2.2, 0, 0.55, -1.4, STAHL, RIFFEL, { fest = true })
	for i = 0, 2 do
		z.k(2.3, 0.56, 2.2, -2.0, 2.18 - i * 0.6, -1.5, if i == 1 then f:Lerp(SCHWARZ, 0.2) else rgb(92, 100, 114), METALL)
		z.k(1.0, 0.1, 0.16, -2.0, 2.24 - i * 0.6, -2.68, HELL, METALL)
	end
	-- Werkzeugwand
	z.k(7.3, 4.0, 0.2, 0, 5.1, -0.12, rgb(62, 70, 84), RIFFEL, { fest = true })
	for _, s in { -1, 1 } do z.k(0.24, 4.4, 0.4, s * 3.6, 5.0, -0.2, STAHL, METALL) end
	z.k(7.3, 0.2, 0.7, 0, 3.2, -0.4, STAHL, METALL)
	local function schluessel(x: number, y: number, l: number, w: number) -- Schraubenschlüssel: Stiel, Maul, Ringende
		local c = CFrame.new(x, y, -0.3) * dreh(0, 0, w)
		local k = zeug(z.m, z.basis * c, z.bild)
		k.k(0.2, l, 0.12, 0, 0, 0, HELL, METALL)
		k.y(0.5, 0.14, "z", 0, -l / 2, 0, HELL, METALL)
		k.y(0.24, 0.16, "z", 0, -l / 2, -0.01, SCHWARZ, METALL)
		for _, s in { -1, 1 } do k.k(0.16, 0.44, 0.14, s * 0.2, l / 2 + 0.12, 0, HELL, METALL, { r = dreh(0, 0, s * -12) }) end
	end
	schluessel(-3.0, 5.4, 1.5, 0)
	schluessel(-2.45, 5.5, 1.2, 4)
	schluessel(-1.95, 5.6, 0.95, -3)
	z.k(0.2, 1.7, 0.2, -1.2, 5.2, -0.36, HOLZ, Enum.Material.Wood) -- Hammer
	z.k(0.95, 0.42, 0.42, -1.2, 6.1, -0.4, STAHL, METALL)
	z.k(1.5, 0.5, 0.06, 2.55, 6.2, -0.3, HELL, METALL, { r = dreh(0, 0, -8) }) -- Säge
	z.k(0.5, 0.66, 0.2, 1.6, 6.32, -0.32, f:Lerp(SCHWARZ, 0.2), GLATT, { r = dreh(0, 0, -8) })
	-- Arbeitslampe über der Mitte
	z.k(0.14, 0.14, 1.5, 0, 6.9, -0.8, STAHL, METALL, { r = dreh(-10, 0, 0) })
	z.k(2.6, 0.22, 0.7, 0, 6.72, -1.5, DUNKEL, METALL)
	z.k(2.3, 0.1, 0.5, 0, 6.6, -1.5, rgb(255, 238, 200), NEON, { licht = { 13, 1.1 } })
	-- Auflage für die Waffe: Filzmatte und zwei Gabeln
	z.k(4.0, 0.06, 1.5, 0.2, 2.89, -1.75, rgb(40, 54, 48), STOFF)
	for _, s in { -1, 1 } do
		z.k(0.22, 0.46, 0.5, 0.2 + s * 1.1, 3.12, -1.75, DUNKEL, METALL)
		for _, q in { -1, 1 } do z.k(0.22, 0.34, 0.12, 0.2 + s * 1.1, 3.46, -1.75 + q * 0.2, f, METALL, { r = dreh(q * -16, 0, 0) }) end
	end
	-- Schraubstock vorn links
	z.y(0.8, 0.2, "y", -3.0, 2.95, -2.1, DUNKEL, METALL)
	z.k(0.7, 0.6, 0.5, -3.0, 3.3, -1.85, f:Lerp(SCHWARZ, 0.35), METALL)
	z.k(0.7, 0.6, 0.3, -3.0, 3.3, -2.5, f:Lerp(SCHWARZ, 0.35), METALL)
	z.y(0.16, 1.0, "z", -3.0, 3.2, -2.5, HELL, METALL)
	z.y(0.1, 0.8, "x", -3.0, 3.2, -2.96, HELL, METALL)
	if kraft then
		-- Schleifstein rechts: dreht sich, dahinter glüht ein Lauf
		z.k(1.0, 0.7, 0.9, 3.0, 3.2, -1.3, DUNKEL, METALL)
		for _, s in { -1, 1 } do
			local g = z.dreher(3.0 + s * 0.68, 3.55, -1.4, "x", 520)
			g.y(1.2, 0.24, "x", 0, 0, 0, if s > 0 then rgb(150, 150, 146) else rgb(196, 150, 96), Enum.Material.Slate)
			g.k(0.28, 0.2, 0.3, 0, 0, 0, HELL, METALL)
			g.k(0.27, 0.9, 0.06, 0, 0, 0, rgb(96, 96, 94), Enum.Material.Slate)
		end
		z.y(0.4, 1.1, "x", 3.0, 3.55, -1.4, STAHL, METALL)
		z.y(0.26, 2.3, "x", 0.9, 4.0, -0.62, f, NEON, { licht = { 8, 0.8 } })
		for _, s in { -1, 1 } do z.k(0.16, 0.8, 0.3, 0.9 + s * 0.9, 3.6, -0.6, DUNKEL, METALL) end
		z.k(2.4, 0.9, 1.6, 1.7, 1.08, -1.5, rgb(104, 60, 40), ROST, { fest = true }) -- Kiste voll Laufrohre
		for i = 0, 4 do z.y(0.24, 1.5, "y", 0.9 + i * 0.4, 1.7, -1.7 + (i % 2) * 0.4, if i % 2 == 0 then STAHL else HELL, METALL, { r = dreh(0, 0, i * 5 - 10) }) end
	else
		-- Patronenpresse rechts mit Hebel, davor eine Reihe Patronen
		z.k(1.0, 0.2, 1.1, 3.0, 2.96, -1.4, DUNKEL, METALL)
		for _, s in { -1, 1 } do z.y(0.18, 1.7, "y", 3.0 + s * 0.36, 3.85, -1.2, HELL, METALL) end
		z.k(1.1, 0.36, 0.7, 3.0, 4.75, -1.2, f, METALL)
		z.k(0.6, 0.4, 0.6, 3.0, 4.1, -1.25, STAHL, METALL)
		z.y(0.13, 1.5, "y", 3.6, 5.2, -1.4, HELL, METALL, { r = dreh(0, 0, -22) })
		z.q(0.34, 3.3, 5.9, -1.4, ROT, GLATT)
		for i = 0, 6 do
			z.y(0.24, 0.5, "y", 1.0 + i * 0.3 - 2.0, 3.55, -0.5, GELB, METALL)
			z.q(0.23, 1.0 + i * 0.3 - 2.0, 3.8, -0.5, KUPFER, METALL)
		end
		for i, x in { 0.9, 2.3 } do -- Munitionskisten im Fach
			z.k(1.2, 1.0, 1.7, x, 1.13, -1.5, rgb(74, 88, 58), METALL, { fest = true })
			z.k(1.26, 0.18, 1.76, x, 1.66, -1.5, rgb(92, 106, 72), METALL)
			z.k(0.6, 0.12, 0.2, x, 1.82, -1.5, STAHL, METALL)
			z.k(0.5, 0.4, 0.06, x, 1.2, -2.37, if i == 1 then f else GELB, NEON)
		end
	end
	schild(z, 6.9, 1.05, 8.1, 0.35, f, 0.5)
end
local function streifen(z: Zeug, b: number, t: number) -- gelb-schwarzer Rand am Boden
	for _, s in { -1, 1 } do
		z.k(b, 0.1, 0.5, 0, 0.06, s * (t / 2 - 0.25), GELB, RIFFEL)
		z.k(0.5, 0.1, t - 1, s * (b / 2 - 0.25), 0.06, 0, GELB, RIFFEL)
		for i = 0, math.floor(b / 1.5) - 1 do z.k(0.6, 0.04, 0.5, -b / 2 + 0.9 + i * 1.5, 0.12, s * (t / 2 - 0.25), SCHWARZ, GLATT) end
	end
end
function STATION.falle(z: Zeug, ware: string)
	local f = W.FALLE[ware]
	streifen(z, f.b, f.t)
	z.k(f.b - 1, 0.06, f.t - 1, 0, 0.03, 0, DUNKEL, RIFFEL)
	if ware == "gitter" then
		for i = 0, 8 do z.k(f.b - 1.4, 0.1, 0.14, 0, 0.16, -f.t / 2 + 1 + i * (f.t - 2) / 8, STAHL, METALL) end
		for i = 0, 5 do z.k(0.2, 0.08, f.t - 1.4, -f.b / 2 + 1.4 + i * (f.b - 2.8) / 5, 0.12, 0, f.farbe, NEON, { lampe = true, n = "Glut" }) end
	elseif ware == "saege" then
		z.k(f.b - 1.2, 0.1, 2.2, 0, 0.1, 0, SCHWARZ, METALL)
		local g = z.dreher(0, -0.25, 0, "x", 700)
		g.m.Name = "Walze"
		g.y(0.9, f.b - 1.6, "x", 0, 0, 0, STAHL, METALL)
		for i = 0, 8 do
			for j = 0, 2 do g.k(0.12, 2.0, 0.5, -4.6 + i * 1.15, 0, 0, if j == 0 then HELL else STAHL, METALL, { r = dreh(i * 14 + j * 60, 0, 0) }) end
		end
	elseif M.FALLE[ware] then -- die neueren (ZmFormen.luau)
		M.FALLE[ware](z, f)
	else
		for x = -1, 1 do
			for y = -1, 1 do
				z.y(1.5, 0.14, "y", x * 3.4, 0.1, y * 3.4, STAHL, METALL)
				z.y(1.0, 0.24, "y", x * 3.4, 0.15, y * 3.4, SCHWARZ, METALL)
				z.k(1.3, 0.12, 0.14, x * 3.4, 0.3, y * 3.4, f.farbe, METALL)
			end
		end
		for x = -1, 1 do z.y(0.3, 8, "z", x * 3.4, 0.1, 0, KUPFER, METALL) end
	end
	-- Schaltpult an der Ecke
	local p = W.FALLEN_PULT
	z.k(0.7, 3.0, 0.6, p.X, 1.5, p.Z, DUNKEL, METALL, { fest = true })
	z.k(1.0, 0.7, 0.8, p.X, 3.2, p.Z, GELB, METALL, { fest = true })
	z.y(0.5, 0.2, "y", p.X, 3.62, p.Z, f.farbe, NEON, { lampe = true, licht = { 9, 1 } })
end
function STATION.geschuetz(z: Zeug, ware: string)
	if ware == "spule" then
		M.spule(z)
		return
	end
	z.y(2.9, 0.5, "y", 0, 0.25, 0, SCHWARZ, RIFFEL, { fest = true })
	z.y(1.5, 2.6, "y", 0, 1.7, 0, DUNKEL, METALL, { fest = true })
	for i = 1, 3 do z.k(0.4, 2.2, 0.8, math.cos(i * PI * 2 / 3) * 0.95, 1.2, math.sin(i * PI * 2 / 3) * 0.95, GELB, METALL, { r = CFrame.Angles(0, -i * PI * 2 / 3 + PI / 2, 0) }) end
	z.y(1.9, 0.4, "y", 0, 3.2, 0, STAHL, METALL)
	local h = Instance.new("Model") -- der Kopf: ZmOrte dreht ihn zum Ziel
	h.Name = "Kopf"
	h:SetAttribute("Mitte", z.basis * CFrame.new(0, 4.5, 0))
	h.Parent = z.m
	local g = zeug(h, z.basis * CFrame.new(0, 4.5, 0), z.bild)
	g.k(1.7, 1.5, 1.9, 0, 0, 0.2, GELB, METALL, { fest = true })
	g.k(1.2, 0.3, 1.5, 0, 0.88, 0.2, DUNKEL, METALL)
	for _, s in { -1, 1 } do
		g.y(0.46, 1.9, "z", s * 0.42, -0.1, -1.0, DUNKEL, METALL)
		g.y(0.6, 0.4, "z", s * 0.42, -0.1, -1.7, STAHL, METALL)
		g.y(0.9, 0.5, "x", s * 1.0, -0.1, 0.4, DUNKEL, METALL)
	end
	g.y(0.4, 0.2, "z", 0, 0.42, -0.8, ROT, NEON, { lampe = true, licht = { 8, 0.9 } })
end
function STATION.bahn(z: Zeug, _ware: string)
	local f = rgb(80, 190, 255)
	z.y(8.8, 0.24, "y", 0, 0.12, 0, DUNKEL, RIFFEL)
	z.reif(4.15, 0.4, 0.12, 20, 0, 0.26, 0, HELL, METALL, { lage = dreh(90, 0, 0) })
	z.reif(3.2, 0.3, 0.1, 18, 0, 0.27, 0, f, NEON, { lage = dreh(90, 0, 0), lampe = true })
	z.reif(1.6, 0.24, 0.1, 12, 0, 0.27, 0, f, NEON, { lage = dreh(90, 0, 0), lampe = true })
	for i = 0, 3 do
		local a = i * PI / 2 + PI / 4
		local x, y = math.cos(a) * 4.2, math.sin(a) * 4.2
		z.k(0.5, 9.4, 0.5, x, 4.7, y, STAHL, METALL, { r = CFrame.Angles(0, -a, 0), fest = true })
		z.k(0.16, 6.0, 0.2, x * 0.93, 4.6, y * 0.93, f, NEON, { r = CFrame.Angles(0, -a, 0), lampe = true })
	end
	local g = z.dreher(0, 9.3, 0, "y", 50, true)
	g.reif(4.0, 0.5, 0.4, 20, 0, 0, 0, HELL, METALL, { lage = dreh(90, 0, 0) })
	for i = 1, 5 do g.k(0.9, 0.5, 0.6, math.cos(i * PI * 0.4) * 4.0, -0.15, math.sin(i * PI * 0.4) * 4.0, f, NEON, { r = CFrame.Angles(0, -i * PI * 0.4 + PI / 2, 0), lampe = true }) end
end
-- Sockel, auf dem die Zufallskiste stehen kann: niedrige Bühne mit Leuchtrand
function STATION.kiste(z: Zeug, _ware: string)
	z.k(7.4, 0.5, 4.4, 0, 0.25, -2.2, DUNKEL, RIFFEL, { fest = true })
	z.k(6.8, 0.06, 3.8, 0, 0.53, -2.2, SCHWARZ, METALL)
	for _, s in { -1, 1 } do z.k(0.3, 0.3, 4.4, s * 3.5, 0.6, -2.2, GELB, METALL) end
end
M.STATION = STATION
-- Die Kiste selbst (es gibt nur eine; der Server stellt sie um)
function M.kiste(z: Zeug)
	local f = rgb(66, 74, 108)
	z.k(6.2, 2.0, 3.2, 0, 1.55, -2.2, f, METALL, { fest = true })
	for _, s in { -1, 1 } do
		z.k(0.5, 2.2, 3.4, s * 2.6, 1.6, -2.2, GELB, METALL)
		z.k(0.4, 0.5, 0.6, s * 3.2, 1.7, -2.2, STAHL, METALL)
	end
	z.k(6.4, 0.24, 3.4, 0, 0.7, -2.2, SCHWARZ, METALL)
	for i = 0, 4 do z.k(0.5, 0.9, 0.1, -1.8 + i * 0.9, 1.6, -3.84, ({ rgb(90, 220, 120), rgb(80, 170, 255), rgb(190, 110, 255), rgb(255, 170, 60), rgb(255, 80, 70) })[i + 1], NEON) end
	z.k(5.4, 0.1, 2.5, 0, 2.52, -2.2, rgb(255, 226, 150), NEON, { licht = { 14, 1.2 } })
	local h = Instance.new("Model") -- Deckel: klappt um die Kante hinten auf (ZmOrte)
	h.Name = "Deckel"
	h:SetAttribute("Mitte", z.basis * CFrame.new(0, 2.6, -0.6))
	h.Parent = z.m
	local g = zeug(h, z.basis * CFrame.new(0, 2.6, -0.6), z.bild)
	g.k(6.2, 0.5, 3.2, 0, 0.25, -1.6, f, METALL, { fest = true })
	g.k(5.2, 0.5, 2.2, 0, 0.7, -1.6, f:Lerp(WEISS, 0.15), METALL)
	for _, s in { -1, 1 } do g.k(0.5, 0.7, 3.4, s * 2.6, 0.3, -1.6, GELB, METALL) end
	g.k(1.0, 0.9, 0.3, 0, 0.05, -3.3, GELB, METALL)
	g.y(0.5, 0.34, "z", 0, 0.05, -3.36, SCHWARZ, METALL)
	if z.bild then return end
	-- Leuchttafel darüber: Dort stehen Name und Chancen (ZmOrte), hoch genug für den offenen Deckel und die schwebende Waffe
	for _, s in { -1, 1 } do z.k(0.3, 6.2, 0.3, s * 3.45, 3.6, -0.2, STAHL, METALL) end
	schild(z, 7.0, 3.5, 7.9, 0.3, rgb(255, 200, 80))
end

-- ---------- Extras ----------
local EXTRA: { [string]: (Zeug, Color3) -> () } = {}
function EXTRA.doppelt(z: Zeug, f: Color3) -- zwei Zahnrad-Münzen
	for i, x in { -0.45, 0.45 } do
		z.y(1.5, 0.3, "z", x, (i - 1.5) * 0.5, (i - 1.5) * 0.5, f, METALL)
		for j = 1, 10 do z.k(0.24, 0.26, 0.28, x + math.cos(j * PI / 5) * 0.8, (i - 1.5) * 0.5 + math.sin(j * PI / 5) * 0.8, (i - 1.5) * 0.5, f:Lerp(SCHWARZ, 0.2), METALL, { r = CFrame.Angles(0, 0, j * PI / 5) }) end
		z.y(0.8, 0.36, "z", x, (i - 1.5) * 0.5, (i - 1.5) * 0.5, f:Lerp(WEISS, 0.5), NEON)
	end
end
function EXTRA.voll(z: Zeug, f: Color3) -- offene Munitionskiste
	z.k(1.9, 1.0, 1.1, 0, -0.4, 0, f:Lerp(SCHWARZ, 0.45), METALL)
	z.k(2.0, 0.18, 1.2, 0, 0.06, 0, f, METALL)
	for i = 0, 3 do
		z.y(0.34, 0.9, "y", -0.66 + i * 0.44, 0.4, 0, GELB, METALL)
		z.q(0.34, -0.66 + i * 0.44, 0.86, 0, KUPFER, METALL)
	end
	z.k(0.9, 0.4, 0.08, 0, -0.42, -0.58, f, NEON)
end
function EXTRA.kaputt(z: Zeug, f: Color3) -- runde Sprengladung mit Zünder
	z.q(1.6, 0, -0.1, 0, SCHWARZ, METALL)
	z.reif(0.82, 0.18, 0.4, 14, 0, -0.1, 0, STAHL, METALL, { lage = dreh(90, 0, 0) })
	for i = 1, 6 do z.q(0.34, math.cos(i * PI / 3) * 0.72, -0.1 + math.sin(i * PI / 3) * 0.72, -0.2, f, NEON) end
	z.y(0.6, 0.34, "y", 0, 0.8, 0, STAHL, METALL)
	z.y(0.12, 0.5, "y", 0.1, 1.15, 0, KUPFER, METALL, { r = dreh(0, 0, -22) })
	z.q(0.3, 0.2, 1.4, 0, GELB, NEON)
end
function EXTRA.schutz(z: Zeug, f: Color3) -- Kern unter einer Kuppel aus Platten
	z.q(0.9, 0, 0, 0, f, NEON)
	for i = 1, 6 do
		local a = i * PI / 3
		z.k(0.16, 1.2, 0.8, math.cos(a) * 0.9, 0, math.sin(a) * 0.9, f:Lerp(WEISS, 0.3), GLAS, { t = 0.35, r = CFrame.Angles(0, -a, 0) })
		z.k(0.2, 0.16, 0.9, math.cos(a) * 0.9, 0.64, math.sin(a) * 0.9, HELL, METALL, { r = CFrame.Angles(0, -a, 0) })
		z.k(0.2, 0.16, 0.9, math.cos(a) * 0.9, -0.64, math.sin(a) * 0.9, HELL, METALL, { r = CFrame.Angles(0, -a, 0) })
	end
end
function EXTRA.halb(z: Zeug, f: Color3) -- durchgeschnittenes Preisschild
	for _, s in { -1, 1 } do
		z.k(0.9, 1.3, 0.24, s * 0.62, s * 0.16, 0, if s < 0 then f else f:Lerp(WEISS, 0.35), METALL, { r = dreh(0, 0, s * -10) })
		z.k(0.5, 0.14, 0.28, s * 0.64, s * 0.16 + 0.2, 0, WEISS, NEON, { r = dreh(0, 0, s * -10) })
		z.k(0.5, 0.14, 0.28, s * 0.64, s * 0.16 - 0.16, 0, WEISS, NEON, { r = dreh(0, 0, s * -10) })
	end
	z.y(0.36, 0.3, "z", -0.72, 0.5, 0, SCHWARZ, METALL)
	z.reif(0.26, 0.07, 0.07, 9, -0.86, 0.84, 0, HELL, METALL)
end
M.EXTRA = EXTRA

-- ---------- Fertige Modelle ----------
local function modell(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	return m
end
-- Ein Platz mit seiner Ware
function M.platz(p: W.Platz, bild: boolean?): Model
	local m = modell("Platz" .. p.nr)
	m:SetAttribute("Nr", p.nr)
	m:SetAttribute("Art", p.art)
	m:SetAttribute("Ware", p.ware)
	local z = zeug(m, CFrame.new(p.pos) * CFrame.Angles(0, math.rad(p.blick), 0), bild)
	z.dach = p.pos.Y > 30 -- draußen auf dem Dach
	STATION[p.art](z, p.ware)
	return m
end
-- Waren ohne eigenen Kopf, nur für die Kaufkarte (Warenkarte.luau)
local WARE: { [string]: (Zeug) -> () } = {}
function WARE.munition(z: Zeug) -- drei dicke Patronen
	for i = -1, 1 do
		local h = if i == 0 then 0.35 else 0
		z.y(0.95, 1.9, "y", i * 1.1, h, i * i * 0.3, GELB, METALL)
		z.y(1.05, 0.22, "y", i * 1.1, h - 1.0, i * i * 0.3, KUPFER, METALL)
		z.y(0.8, 0.5, "y", i * 1.1, h + 1.15, i * i * 0.3, rgb(70, 170, 255), METALL)
		z.q(0.8, i * 1.1, h + 1.4, i * i * 0.3, rgb(70, 170, 255), METALL)
	end
end
function WARE.panzer(z: Zeug) -- Brustpanzer mit Schulterplatten
	local f = rgb(110, 150, 210)
	z.k(2.4, 1.5, 0.8, 0, 0.45, 0, f, METALL)
	z.k(1.9, 1.0, 0.7, 0, -0.75, 0, f:Lerp(SCHWARZ, 0.3), METALL)
	for _, s in { -1, 1 } do
		z.k(1.05, 1.1, 0.3, s * 0.58, 0.5, -0.5, f:Lerp(WEISS, 0.25), METALL, { r = dreh(0, s * -10, 0) })
		z.k(1.1, 0.4, 1.2, s * 1.5, 1.15, 0, f:Lerp(WEISS, 0.1), METALL, { r = dreh(0, 0, s * -16) })
		z.k(1.0, 0.4, 1.0, s * 1.7, 0.8, 0, f:Lerp(SCHWARZ, 0.25), METALL, { r = dreh(0, 0, s * -24) })
		z.k(0.7, 0.3, 0.26, s * 0.4, -0.55, -0.42, STAHL, METALL)
		z.k(0.7, 0.3, 0.26, s * 0.4, -0.95, -0.42, STAHL, METALL)
	end
	z.y(0.5, 0.2, "z", 0, 0.35, -0.68, rgb(120, 220, 255), NEON)
end
function WARE.repar(z: Zeug) -- Schraubenschlüssel vor einem Zahnrad
	z.y(2.0, 0.4, "z", 0, 0, 0.3, rgb(60, 220, 140), METALL)
	for i = 0, 7 do z.k(0.5, 2.7, 0.36, 0, 0, 0.3, rgb(50, 190, 120), METALL, { r = dreh(0, 0, i * 22.5) }) end
	z.y(0.8, 0.5, "z", 0, 0, 0.28, DUNKEL, METALL)
	local k = zeug(z.m, z.basis * CFrame.new(0, 0, -0.25) * dreh(0, 0, 38), z.bild)
	k.k(0.5, 2.4, 0.3, 0, 0, 0, HELL, METALL)
	for _, y in { -1.4, 1.4 } do
		k.y(1.1, 0.34, "z", 0, y, 0, HELL, METALL)
		k.k(0.44, 0.7, 0.4, 0, y + (if y > 0 then 0.35 else -0.35), 0, DUNKEL, METALL)
	end
end
function WARE.hilf(z: Zeug) -- Ersatzbatterie
	z.y(1.7, 2.6, "y", 0, 0, 0, DUNKEL, METALL)
	z.y(1.78, 0.4, "y", 0, 1.2, 0, HELL, METALL)
	z.y(1.78, 0.4, "y", 0, -1.2, 0, HELL, METALL)
	z.y(0.7, 0.4, "y", 0, 1.6, 0, KUPFER, METALL)
	for i = 0, 3 do z.y(1.8, 0.3, "y", 0, -0.75 + i * 0.5, 0, rgb(80, 232, 160), NEON) end
end
local function rahmen(z: Zeug)
	for _, s in { -1, 1 } do z.k(0.5, 4.4, 0.9, s * 2.0, 0, 0, STAHL, METALL) end
	z.k(4.9, 0.6, 1.0, 0, 2.3, 0, STAHL, METALL)
	z.k(3.2, 0.16, 0.1, 0, 2.3, -0.54, GELB, NEON)
end
function WARE.tor(z: Zeug) -- Stahltor, einen Spalt offen
	rahmen(z)
	z.k(3.5, 4.0, 0.1, 0, 0, 0.35, rgb(255, 214, 120), NEON)
	for _, s in { -1, 1 } do
		z.k(1.45, 4.1, 0.4, s * 1.1, 0, -0.05, rgb(92, 104, 126), METALL)
		z.k(1.2, 0.3, 0.12, s * 1.1, -1.2, -0.3, GELB, METALL)
		z.k(1.1, 1.3, 0.12, s * 1.1, 0.7, -0.3, DUNKEL, RIFFEL)
	end
end
function WARE.gitter(z: Zeug)
	rahmen(z)
	for i = -2, 2 do z.y(0.24, 3.4, "y", i * 0.7, 0.5, 0, HELL, METALL) end
	for _, y in { -0.8, 0.6, 1.7 } do z.k(3.5, 0.22, 0.26, 0, y, 0, HELL, METALL) end
	z.k(3.5, 0.3, 0.8, 0, -2.1, 0, GELB, METALL)
end
function WARE.schutt(z: Zeug) -- Geröll mit Balken
	for i, t in { { -1.3, -1.2, 1.7, 12 }, { 0.4, -1.3, 1.9, -20 }, { 1.7, -1.4, 1.4, 34 }, { -0.5, 0, 1.5, 28 }, { 0.9, -0.1, 1.2, -9 }, { 0.1, 0.9, 0.9, 40 } } do
		z.k(t[3], t[3] * 0.8, t[3], t[1], t[2], (i % 2) * 0.5, if i % 2 == 0 then rgb(128, 122, 114) else rgb(156, 148, 136), Enum.Material.Concrete, { r = dreh(t[4], t[4] * 2, t[4]) })
	end
	z.k(4.4, 0.4, 0.4, 0, 0.2, -1.0, rgb(150, 104, 62), Enum.Material.Wood, { r = dreh(0, 10, 24) })
	z.y(0.2, 2.6, "y", 1.4, 0.9, 0, rgb(140, 78, 48), ROST, { r = dreh(0, 0, -18) })
end
require(RS.Shared.ZmFormen).dazu({ KOPF = KOPF, RUMPF = RUMPF, GRANATE = GRANATE, STATION = STATION, WARE = WARE, FALLE = M.FALLE, M = M, schild = schild, fuss = fuss, feld = feld, kasten = kasten })
-- Kleine Bilder: Kopf eines Automaten, Granate, Extra oder eine andere Ware um den Ursprung
function M.bild(gruppe: string, id: string): Model
	local m = modell(id)
	local z = zeug(m, CFrame.new(), true)
	if gruppe == "perk" then
		KOPF[id](z, W.PERK[id].farbe)
	elseif gruppe == "granate" then
		GRANATE[id](z, W.GRANATE[id].farbe)
	elseif gruppe == "ware" then
		if WARE[id] then
			WARE[id](z)
		elseif id == "kiste" then
			STATION.kiste(z, "")
			M.kiste(z)
		elseif id == "falle" then
			STATION.falle(z, "gitter")
		elseif string.find(id, ":", 1, true) then -- „falle:kolben“
			local t = string.split(id, ":")
			STATION[t[1]](z, t[2])
		else
			STATION[id](z, "")
		end
	else
		EXTRA[id](z, W.EXTRA[id].farbe)
	end
	return m
end

-- ---------- Server ----------
-- Alles aufstellen: eigener Ordner in der Karte, damit Schüsse, Sicht und Schritte die Möbel wie Wände behandeln
function M.aufstellen(plaetze: { W.Platz }, karte: Instance): Folder
	local alt = karte:FindFirstChild("ZmMoebel")
	if alt then alt:Destroy() end
	local o = Instance.new("Folder")
	o.Name = "ZmMoebel"
	for _, p in plaetze do
		if p.ware ~= "" and STATION[p.art] then M.platz(p).Parent = o end
	end
	o.Parent = karte
	return o
end
function M.kisteHin(karte: Instance, p: W.Platz)
	local o = karte:FindFirstChild("ZmMoebel")
	if not o then return end
	local alt = o:FindFirstChild("Zufallskiste")
	if alt then alt:Destroy() end
	local m = modell("Zufallskiste")
	m:SetAttribute("Nr", p.nr)
	M.kiste(zeug(m, CFrame.new(p.pos) * CFrame.Angles(0, math.rad(p.blick), 0)))
	m.Parent = o
end
-- Strom an: Lampen leuchten, der Hebel klappt nach unten, Dreher dürfen laufen (das macht jeder Spieler-Rechner selbst)
function M.strom(karte: Instance)
	local o = karte:FindFirstChild("ZmMoebel")
	if not o then return end
	o:SetAttribute("Strom", true)
	for _, p in o:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		local f = p:GetAttribute("Lampe")
		if f then
			p.Color, p.Material = f :: Color3, NEON
			local l = p:FindFirstChildOfClass("PointLight")
			if l then l.Enabled = true end
		elseif p.Name == "Rot" then
			p.Color = rgb(90, 255, 130)
			local l = p:FindFirstChildOfClass("PointLight")
			if l then l.Color = p.Color end
		elseif p.Parent and p.Parent.Name == "Hebel" then
			local mitte = p.Parent:GetAttribute("Mitte") :: CFrame
			p.CFrame = mitte * dreh(-124, 0, 0) * mitte:ToObjectSpace(p.CFrame)
		end
	end
end

return M
