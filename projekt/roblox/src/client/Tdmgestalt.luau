--!strict
-- Team-Deathmatch: die Gestalten zu den unsichtbaren Teilen des Servers (Drohne, Wächter, Schildfeld, Orbitalschlag, Marke, Sendemast, Verstärker).
-- Jede Gestalt ist eine Handvoll Gruppen: Eine Gruppe bewegt sich als Ganzes, ihre Teile behalten darin ihren Platz. Vorn ist −Z, unten ist y = 0.
-- güte: 3 Hoch, 2 Mittel, 1 Niedrig (Leistung.stufe). „ab“ an einem Teil: erst ab dieser Stufe. Umriss und Warnfläche gibt es auf jeder Stufe.
-- Freund und Feind unterscheiden sich nie nur an der Farbe: Eigenes ist rund, Fremdes ist eckig und hat Zacken.
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local Bau = require(RS.Shared.Bau)
local T = require(RS.Shared.TdmDaten)

local G = {}
local rgb = Color3.fromRGB
local PI = math.pi
local NEON, GLATT, METALL, RIFFEL, GLAS, FELD = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.Glass, Enum.Material.ForceField
local STAHL, HELL, DUNKEL, SCHWARZ = rgb(128, 136, 152), rgb(196, 203, 214), rgb(62, 68, 84), rgb(28, 31, 40)
local ROT, WEISS, GLUT = rgb(255, 58, 64), Color3.new(1, 1, 1), rgb(255, 150, 44)
local NEUTRAL = rgb(226, 232, 244)
local NULL = CFrame.new()
local V = Vector3.new
G.TEAM = { Bau.farbe(D.TEAMFARBEN[1][1]), Bau.farbe(D.TEAMFARBEN[2][1]) }
G.NEUTRAL = NEUTRAL
function G.farbe(team: any): Color3 return G.TEAM[(tonumber(team) or -9) + 1] or NEUTRAL end
local function dreh(x: number, y: number, z: number): CFrame return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z)) end

-- ---------- Baukasten ----------
export type Wunsch = { r: CFrame?, t: number?, ab: number?, n: string?, form: string? }
export type Gruppe = { teile: { BasePart }, orte: { CFrame }, eltern: Instance, guete: number, vor: CFrame,
	k: (number, number, number, number, number, number, Color3, Enum.Material?, Wunsch?) -> BasePart?,
	w: (number, number, number, number, number, Color3, Enum.Material?, Wunsch?) -> BasePart?,
	setzen: (CFrame) -> () }
local STEHT = CFrame.Angles(0, 0, PI / 2) -- ein Zylinder liegt in Roblox auf der Seite
local function gruppe(eltern: Instance, guete: number): Gruppe
	local g: any = { teile = {}, orte = {}, eltern = eltern, guete = guete, vor = NULL }
	local function teil(form: string, sx: number, sy: number, sz: number, ort: CFrame, farbe: Color3, mat: Enum.Material?, o: Wunsch): BasePart?
		if (o.ab or 1) > guete then return nil end
		local p: any
		if form == "keil" then
			p = Instance.new("WedgePart")
		else
			p = Instance.new("Part")
			if form == "rund" then p.Shape = Enum.PartType.Cylinder elseif form == "kugel" then p.Shape = Enum.PartType.Ball end
		end
		p.Name = o.n or "TdmTeil"
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size = V(sx, sy, sz)
		p.Color, p.Material, p.Transparency = farbe, mat or GLATT, o.t or 0
		p.Parent = eltern
		table.insert(g.teile, p)
		table.insert(g.orte, ort)
		return p
	end
	-- Klotz: Breite, Höhe, Tiefe, Mitte
	g.k = function(sx: number, sy: number, sz: number, x: number, y: number, z: number, farbe: Color3, mat: Enum.Material?, o: Wunsch?): BasePart?
		local w: Wunsch = o or {}
		return teil(w.form or "klotz", sx, sy, sz, g.vor * CFrame.new(x, y, z) * (w.r or NULL), farbe, mat, w)
	end
	-- Walze: Durchmesser, Höhe, Mitte; steht aufrecht
	g.w = function(d: number, h: number, x: number, y: number, z: number, farbe: Color3, mat: Enum.Material?, o: Wunsch?): BasePart?
		local w: Wunsch = o or {}
		return teil("rund", h, d, d, g.vor * CFrame.new(x, y, z) * (w.r or NULL) * STEHT, farbe, mat, w)
	end
	g.setzen = function(cf: CFrame)
		local orte = g.orte
		for i, p in g.teile do p.CFrame = cf * orte[i] end
	end
	return g
end
G.gruppe = gruppe
-- Ring aus geraden Stücken um die Hochachse
local function ring(g: Gruppe, n: number, r: number, hoch: number, dick: number, y: number, farbe: Color3, mat: Enum.Material?, o: Wunsch?, lang: number?): { BasePart }
	local l: { BasePart } = {}
	local alt = g.vor
	for i = 0, n - 1 do
		g.vor = alt * CFrame.Angles(0, i * 2 * PI / n, 0)
		local p = g.k(2 * r * math.tan(PI / n) * (lang or 1.02), hoch, dick, 0, y, -r, farbe, mat, o)
		if p then table.insert(l, p) end
	end
	g.vor = alt
	return l
end
G.ring = ring

export type Gestalt = { modell: Model, bild: (number, number, any) -> (), weg: () -> (), [string]: any }
local function anfang(name: string, eltern: Instance): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = eltern
	return m
end

-- ---------- Drohne: flacher, kantiger Jäger mit vier Mantelrotoren und Suchauge ----------
local function drohneBauen(m: Instance, F: Color3, eigen: boolean, guete: number): { rumpf: Gruppe, rotoren: { Gruppe }, auge: Gruppe }
	local z = gruppe(m, guete)
	-- Rumpf: zwei Keile, Rückenpanzer, Kielblech
	z.k(0.78, 0.34, 0.9, 0, 0.02, -0.42, SCHWARZ, METALL, { form = "keil", r = dreh(0, 180, 0) })
	z.k(0.86, 0.36, 0.72, 0, 0.03, 0.34, DUNKEL, METALL)
	z.k(0.62, 0.2, 0.82, 0, 0.26, 0.22, STAHL, METALL, { r = dreh(-7, 0, 0) })
	z.k(0.2, 0.12, 0.92, 0, 0.38, 0.16, F, NEON, { r = dreh(-7, 0, 0) })
	z.k(0.16, 0.34, 0.6, 0, -0.26, 0.2, SCHWARZ, METALL, { ab = 2 })
	for _, s in { -1, 1 } do
		-- Backen mit Lufteinlass und Zähnen
		z.k(0.2, 0.3, 0.74, s * 0.5, 0.04, -0.1, STAHL, METALL, { r = dreh(0, s * 14, 0) })
		z.k(0.08, 0.14, 0.4, s * 0.62, 0.06, -0.06, F, NEON, { r = dreh(0, s * 14, 0), ab = 2 })
		z.k(0.1, 0.24, 0.26, s * 0.22, -0.14, -0.86, HELL, METALL, { form = "keil", r = dreh(180, 0, 0), ab = 2 })
		z.k(0.08, 0.3, 0.3, s * 0.34, 0.46, 0.62, F, GLATT, { form = "keil", r = dreh(0, 0, s * -18), ab = 2 })
		-- Krallen
		z.k(0.07, 0.42, 0.07, s * 0.36, -0.36, -0.2, HELL, METALL, { r = dreh(18, 0, s * 16), ab = 2 })
		z.k(0.07, 0.42, 0.07, s * 0.36, -0.36, 0.46, HELL, METALL, { r = dreh(-18, 0, s * 16), ab = 2 })
	end
	z.k(0.04, 0.5, 0.04, 0.2, 0.6, 0.52, HELL, METALL, { r = dreh(-16, 0, 0), ab = 3 })
	z.k(0.08, 0.08, 0.08, 0.2, 0.86, 0.6, ROT, NEON, { ab = 3 })
	-- vier Arme; an jedem ein Mantelring
	local rotoren: { Gruppe } = {}
	for i = 0, 3 do
		local a = PI / 4 + i * PI / 2
		local dx, dz = math.sin(a), math.cos(a)
		z.vor = CFrame.Angles(0, a, 0)
		z.k(0.17, 0.12, 0.66, 0, 0.08, 0.7, DUNKEL, METALL)
		z.k(0.07, 0.05, 0.52, 0, 0.16, 0.7, F, NEON, { ab = 2 })
		z.vor = CFrame.new(dx * 0.98, 0.12, dz * 0.98)
		ring(z, if guete >= 3 then 10 elseif guete == 2 then 8 else 6, 0.36, 0.17, 0.06, 0, SCHWARZ, METALL)
		z.w(0.16, 0.22, 0, 0, 0, STAHL, METALL)
		z.vor = NULL
		local r = gruppe(m, guete)
		r.k(0.64, 0.03, 0.09, 0, 0, 0, HELL, METALL)
		r.k(0.09, 0.03, 0.64, 0, 0, 0, HELL, METALL, { ab = 2 })
		r.w(0.66, 0.015, 0, 0.02, 0, HELL, GLATT, { t = 0.82, ab = 2 })
		table.insert(rotoren, r)
	end
	-- Suchauge unter der Nase: dreht sich zu dem, was sie sucht
	local auge = gruppe(m, guete)
	auge.k(0.36, 0.36, 0.36, 0, 0, 0, SCHWARZ, METALL, { form = "kugel" })
	auge.w(0.24, 0.1, 0, 0, -0.16, F, NEON, { r = dreh(90, 0, 0) })
	auge.w(0.1, 0.12, 0, 0, -0.18, WEISS, NEON, { r = dreh(90, 0, 0), ab = 2 })
	-- Erkennung: eigene mit rundem Lichtkranz, fremde mit eckigem Rahmen aus Dornen
	if eigen then
		ring(z, if guete >= 3 then 20 else 12, 1.36, 0.05, 0.05, 0.12, F, NEON, { t = 0.15 })
	else
		for i = 0, 3 do
			z.vor = CFrame.Angles(0, i * PI / 2, 0)
			z.k(2.5, 0.05, 0.05, 0, 0.12, -1.27, F, NEON, { t = 0.1 })
			z.vor = CFrame.Angles(0, i * PI / 2 + PI / 4, 0)
			z.k(0.14, 0.14, 0.5, 0, 0.12, -1.72, F, GLATT, { form = "keil", r = dreh(0, 0, 0) })
		end
		z.vor = NULL
	end
	return { rumpf = z, rotoren = rotoren, auge = auge }
end
local function rotorOrt(i: number): CFrame
	local a = PI / 4 + (i - 1) * PI / 2
	return CFrame.new(math.sin(a) * 0.98, 0.2, math.cos(a) * 0.98)
end
function G.drohne(eltern: Instance, F: Color3, eigen: boolean, guete: number): Gestalt
	local m = anfang("Drohne", eltern)
	local d = drohneBauen(m, F, eigen, guete)
	-- Suchkegel nach unten
	local kegel: Gruppe? = nil
	if guete >= 3 then
		local k = gruppe(m, guete)
		for i = 0, 5 do
			k.vor = CFrame.Angles(0, i * PI / 3, 0) * CFrame.Angles(math.rad(24), 0, 0)
			k.k(0.05, 5.2, 0.05, 0, -2.7, 0, F, NEON, { t = 0.72 })
		end
		k.vor = NULL
		ring(k, 18, 2.3, 0.05, 0.05, -4.9, F, NEON, { t = 0.5 })
		kegel = k
	end
	local bank, richt, pos = 0, 0, nil :: Vector3?
	return { modell = m, weg = function() m:Destroy() end, bild = function(dt: number, jetzt: number, ort: any)
		local p: Vector3 = ort
		local v = if pos then p - pos else Vector3.zero
		pos = p
		local flach = V(v.X, 0, v.Z)
		if flach.Magnitude > 0.002 then
			local soll = math.atan2(-flach.X, -flach.Z)
			local ab = (soll - richt + PI) % (2 * PI) - PI
			richt += ab * math.min(1, dt * 5)
			bank += (math.clamp(ab, -1, 1) * 0.5 - bank) * math.min(1, dt * 4)
		end
		local wipp = math.sin(jetzt * 2.6) * 0.12
		local cf = CFrame.new(p + V(0, wipp, 0)) * CFrame.Angles(0, richt, 0) * CFrame.Angles(math.rad(-9), 0, bank)
		d.rumpf.setzen(cf)
		for i, r in d.rotoren do r.setzen(cf * rotorOrt(i) * CFrame.Angles(0, jetzt * 26 * (if i % 2 == 0 then 1 else -1), 0)) end
		d.auge.setzen(cf * CFrame.new(0, -0.2, -0.62) * CFrame.Angles(math.rad(-34), math.sin(jetzt * 1.7) * 0.8, 0))
		if kegel then kegel.setzen(CFrame.new(p + V(0, wipp - 0.3, 0)) * CFrame.Angles(0, jetzt * 0.8, 0)) end
	end }
end

-- ---------- Wächter: gepanzerter Schädel mit zwei Läufen und Rückstoß ----------
function G.waechter(eltern: Instance, F: Color3, eigen: boolean, guete: number): Gestalt
	local m = anfang("Waechter", eltern)
	local z = gruppe(m, guete)
	z.k(0.9, 0.62, 0.9, 0, 0.08, 0.1, DUNKEL, METALL)
	z.k(0.98, 0.26, 0.7, 0, 0.42, -0.06, STAHL, METALL, { r = dreh(-12, 0, 0) })
	z.k(0.86, 0.3, 0.5, 0, -0.26, -0.3, SCHWARZ, METALL, { form = "keil", r = dreh(180, 180, 0) })
	-- schräge Augen unter schwerer Braue
	z.k(0.94, 0.14, 0.2, 0, 0.26, -0.42, SCHWARZ, METALL)
	for _, s in { -1, 1 } do
		z.k(0.34, 0.12, 0.06, s * 0.23, 0.13, -0.38, F, NEON, { r = dreh(0, 0, s * 20) })
		z.k(0.4, 0.09, 0.2, s * 0.24, 0.25, -0.44, HELL, METALL, { r = dreh(0, 0, s * 20) })
		z.k(0.14, 0.26, 0.12, s * 0.12, -0.24, -0.5, HELL, METALL, { form = "keil", r = dreh(180, 0, 0), ab = 2 })
		-- Schulterpanzer mit Hörnern
		z.k(0.26, 0.5, 0.84, s * 0.62, 0.16, 0.12, STAHL, METALL, { r = dreh(0, 0, s * -14) })
		z.k(0.28, 0.08, 0.6, s * 0.66, 0.36, 0.1, F, NEON, { r = dreh(0, 0, s * -14), ab = 2 })
		z.k(0.14, 0.5, 0.3, s * 0.72, 0.62, 0.2, SCHWARZ, METALL, { form = "keil", r = dreh(0, 0, s * -26) })
		-- Triebwerk
		z.w(0.34, 0.5, s * 0.46, -0.06, 0.66, SCHWARZ, METALL, { r = dreh(66, 0, 0) })
		z.w(0.22, 0.52, s * 0.46, -0.08, 0.7, GLUT, NEON, { r = dreh(66, 0, 0) })
	end
	local laeufe: { Gruppe } = {}
	for _, s in { -1, 1 } do
		local l = gruppe(m, guete)
		l.k(0.2, 0.22, 0.6, 0, 0, 0, SCHWARZ, METALL)
		l.w(0.1, 0.8, 0, 0, -0.56, STAHL, METALL, { r = dreh(90, 0, 0) })
		l.w(0.16, 0.16, 0, 0, -0.9, HELL, METALL, { r = dreh(90, 0, 0), ab = 2 })
		l.k(0.06, 0.06, 0.4, 0, 0.13, -0.1, F, NEON, { ab = 2 })
		table.insert(laeufe, l)
	end
	local kranz = gruppe(m, guete)
	if eigen then
		ring(kranz, if guete >= 3 then 16 else 10, 1.05, 0.05, 0.06, 0, F, NEON, { t = 0.15 })
	else
		for i = 0, 3 do
			kranz.vor = CFrame.Angles(0, i * PI / 2, 0)
			kranz.k(1.9, 0.05, 0.06, 0, 0, -0.98, F, NEON, { t = 0.1 })
			kranz.vor = CFrame.Angles(0, i * PI / 2 + PI / 4, 0)
			kranz.k(0.12, 0.12, 0.42, 0, 0, -1.34, F, GLATT, { form = "keil" })
		end
		kranz.vor = NULL
	end
	local rueck, blick, blickBis = { 0, 0 }, nil :: Vector3?, 0
	local richt = 0
	local g: any
	g = { modell = m, weg = function() m:Destroy() end, schuss = function(nach: Vector3, jetzt: number): Vector3
		g.nr = (g.nr or 0) % 2 + 1
		rueck[g.nr] = 1
		blick, blickBis = nach, jetzt + 0.9
		return (g.muendung and g.muendung[g.nr]) or nach
	end, bild = function(dt: number, jetzt: number, ort: any, vorn: any)
		local p: Vector3 = ort + V(0, math.sin(jetzt * 3.1) * 0.08, 0)
		local hin: Vector3 = if blick and jetzt < blickBis then blick - p elseif typeof(vorn) == "Vector3" then vorn else V(0, 0, -1)
		local soll = math.atan2(-hin.X, -hin.Z)
		richt += ((soll - richt + PI) % (2 * PI) - PI) * math.min(1, dt * 12)
		local neig = math.atan2(hin.Y, math.max(0.1, math.sqrt(hin.X ^ 2 + hin.Z ^ 2)))
		local cf = CFrame.new(p) * CFrame.Angles(0, richt, 0) * CFrame.Angles(math.clamp(neig, -0.6, 0.6), 0, 0)
		z.setzen(cf)
		g.muendung = g.muendung or {}
		for i, l in laeufe do
			rueck[i] = math.max(0, rueck[i] - dt * 9)
			local lf = cf * CFrame.new((i * 2 - 3) * 0.52, -0.16, -0.5 + rueck[i] * 0.22)
			l.setzen(lf)
			g.muendung[i] = (lf * CFrame.new(0, 0, -1)).Position
		end
		kranz.setzen(CFrame.new(p) * CFrame.Angles(0, jetzt * 1.1, 0))
	end }
	return g
end

-- ---------- Marke: Blechmarke des Gefallenen. Eigene: runde Scheibe, fremde: sechseckige Platte mit Zacken ----------
function G.marke(eltern: Instance, F: Color3, eigen: boolean, guete: number): Gestalt
	local m = anfang("Marke", eltern)
	local z = gruppe(m, guete)
	local kante = rgb(214, 220, 230)
	if eigen then
		z.w(1.3, 0.14, 0, 0, 0, kante, METALL, { r = dreh(90, 0, 0) })
		z.w(1.08, 0.18, 0, 0, 0, F, GLATT, { r = dreh(90, 0, 0) })
		z.w(0.9, 0.2, 0, 0, 0, DUNKEL, METALL, { r = dreh(90, 0, 0) })
	else
		for i = 0, 2 do z.k(0.74, 1.28, 0.14, 0, 0, 0, kante, METALL, { r = dreh(0, 0, i * 60) }) end
		for i = 0, 2 do z.k(0.6, 1.06, 0.18, 0, 0, 0, F, GLATT, { r = dreh(0, 0, i * 60) }) end
		for i = 0, 2 do z.k(0.5, 0.88, 0.2, 0, 0, 0, SCHWARZ, METALL, { r = dreh(0, 0, i * 60) }) end
		for i = 0, 5 do
			z.vor = CFrame.Angles(0, 0, i * PI / 3)
			z.k(0.1, 0.3, 0.2, 0, 0.74, 0, F, GLATT, { form = "keil", r = dreh(0, 90, 0), ab = 2 })
		end
		z.vor = NULL
	end
	-- eingeprägter Roboterkopf, vorn und hinten
	for _, s in { -1, 1 } do
		z.k(0.44, 0.34, 0.06, 0, 0.02, s * 0.1, STAHL, METALL)
		z.k(0.13, 0.08, 0.07, -0.11, 0.06, s * 0.12, F, NEON, { r = dreh(0, 0, -14) })
		z.k(0.13, 0.08, 0.07, 0.11, 0.06, s * 0.12, F, NEON, { r = dreh(0, 0, 14) })
		z.k(0.26, 0.05, 0.07, 0, -0.1, s * 0.12, SCHWARZ, METALL, { ab = 2 })
		z.k(0.3, 0.1, 0.05, 0, -0.24, s * 0.1, STAHL, METALL, { ab = 2 })
		z.k(0.05, 0.16, 0.05, 0.13, 0.25, s * 0.1, STAHL, METALL, { ab = 3 })
	end
	-- Öse und Kette
	ring(z, 6, 0.1, 0.05, 0.05, 0, kante, METALL, { ab = 2 })
	for i = 0, 3 do z.k(0.12, 0.07, 0.07, -0.1 - i * 0.1, 0.72 + i * 0.09, 0, kante, METALL, { r = dreh(0, 0, -44 + i * 20), ab = 3 }) end
	-- Lichtschein am Boden: rund oder eckig, wie die Marke
	local b = gruppe(m, guete)
	if eigen then ring(b, 14, 0.95, 0.04, 0.09, 0, F, NEON, { t = 0.2 }) else ring(b, 4, 0.9, 0.04, 0.1, 0, F, NEON, { t = 0.1 }) end
	b.k(0.05, 2.1, 0.05, 0, 1.05, 0, F, NEON, { t = 0.65, ab = 2 })
	return { modell = m, weg = function() m:Destroy() end, bild = function(_dt: number, jetzt: number, ort: any, rest: any)
		local r: number = rest or 9
		local s = if r < 3 then 0.35 * (0.5 + 0.5 * math.sin(r * 2 * PI)) else 0 -- die letzten 3 s atmet sie (einmal je Sekunde)
		z.setzen(CFrame.new(ort + V(0, math.sin(jetzt * 2.4) * 0.14 - s, 0)) * CFrame.Angles(0, jetzt * 1.9, 0) * CFrame.Angles(0, 0, 0.12))
		b.setzen(CFrame.new(ort - V(0, 1.62, 0)) * CFrame.Angles(0, -jetzt * 0.5, 0))
	end }
end

-- ---------- Sendezone: Mast (der Kern ist fest und steht schon da) und Kreis am Boden ----------
local TEILE = { 16, 24, 36 }
function G.zone(eltern: Instance, guete: number): Gestalt
	local m = anfang("Sendezone", eltern)
	local z = gruppe(m, guete)
	local h, b = T.ZONE.HOCH, T.ZONE.BREIT
	-- Fuß und Panzerung des Masts (liegt dicht am festen Kern)
	z.w(3, 0.24, 0, 0.12, 0, DUNKEL, METALL)
	z.w(2.5, 0.16, 0, 0.3, 0, SCHWARZ, RIFFEL, { ab = 2 })
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		z.k(b * 0.72, h * 0.5, 0.12, 0, h * 0.3, -b / 2 - 0.05, STAHL, METALL)
		z.k(b * 0.56, 0.2, 0.08, 0, h * 0.17, -b / 2 - 0.13, SCHWARZ, METALL, { ab = 2 })
		z.k(b * 0.5, 0.5, 0.1, 0, h * 0.66, -b / 2 - 0.05, SCHWARZ, METALL, { ab = 2 })
		for j = 0, 2 do z.k(b * 0.44, 0.06, 0.06, 0, h * 0.63 + j * 0.16, -b / 2 - 0.12, HELL, METALL, { ab = 3 }) end
		z.vor = CFrame.Angles(0, i * PI / 2 + PI / 4, 0)
		-- Streben
		z.k(0.2, 2.3, 0.2, 0, 1.15, -1.25, DUNKEL, METALL, { r = dreh(17, 0, 0) })
		z.k(0.14, h * 0.78, 0.14, 0, h * 0.5, -b * 0.7, HELL, METALL, { ab = 2 })
		-- Querzacken oben
		z.k(0.12, 0.7, 0.4, 0, h - 0.4, -b * 0.74, STAHL, METALL, { form = "keil", ab = 2 })
	end
	z.vor = NULL
	z.w(b * 1.5, 0.3, 0, h + 0.1, 0, SCHWARZ, METALL)
	-- Leuchtbänder: zeigen, wem sie gehört
	local leucht: { BasePart } = {}
	local function licht(p: BasePart?) if p then table.insert(leucht, p) end end
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		licht(z.k(0.14, h * 0.44, 0.06, 0, h * 0.3, -b / 2 - 0.14, NEUTRAL, NEON))
		licht(z.k(b * 0.9, 0.1, 0.08, 0, h * 0.82, -b / 2 - 0.05, NEUTRAL, NEON))
	end
	z.vor = NULL
	-- Drei Schüsseln: angelegt, solange nicht gesendet wird, sonst aufgeklappt und in Bewegung
	local schuesseln: { Gruppe } = {}
	for _ = 1, 3 do
		local s = gruppe(m, guete)
		s.k(0.12, 0.12, 0.9, 0, 0, -0.4, HELL, METALL)
		s.w(1.7, 0.1, 0, 0.1, -1, STAHL, METALL, { r = dreh(90, 0, 0) })
		s.vor = CFrame.new(0, 0.1, -1.08) * dreh(90, 0, 0)
		ring(s, if guete >= 3 then 12 else 8, 0.86, 0.22, 0.09, 0.06, HELL, METALL)
		s.vor = NULL
		s.k(0.06, 0.06, 0.6, 0, 0.1, -1.36, DUNKEL, METALL, { ab = 2 })
		licht(s.k(0.18, 0.18, 0.18, 0, 0.1, -1.68, NEUTRAL, NEON))
		table.insert(schuesseln, s)
	end
	local spitze = gruppe(m, guete)
	spitze.k(0.1, 2.2, 0.1, 0, 1.1, 0, HELL, METALL)
	licht(spitze.k(0.26, 0.26, 0.26, 0, 2.2, 0, NEUTRAL, NEON, { r = dreh(45, 0, 45) }))
	for i = 0, 2 do ring(spitze, 8, 0.5 - i * 0.12, 0.05, 0.05, 0.7 + i * 0.45, HELL, METALL, { ab = 3 }) end
	-- Kreis: heller Rand, dunkler Zwischenraum; er füllt sich mit der Farbe dessen, der sie hält
	local n = TEILE[guete]
	local kreis = gruppe(m, guete)
	local rand = ring(kreis, n, T.ZONE.R, 0.07, 0.34, 0.05, NEUTRAL, NEON, { t = 0.25 }, 0.86)
	local innen = ring(kreis, n, T.ZONE.R - 0.42, 0.05, 0.16, 0.04, SCHWARZ, GLATT, { t = 0.35, ab = 2 })
	-- Zacken nach innen, damit man auch ohne Farbe sieht: Hier ist die Grenze
	for i = 0, 7 do
		kreis.vor = CFrame.Angles(0, i * PI / 4, 0)
		kreis.k(0.5, 0.05, 1.3, 0, 0.045, -T.ZONE.R + 1.1, NEUTRAL, GLATT, { t = 0.35 })
		kreis.k(0.9, 0.05, 0.3, 0, 0.046, -T.ZONE.R + 1.95, NEUTRAL, GLATT, { t = 0.35, ab = 2 })
	end
	kreis.vor = NULL
	local saeule = gruppe(m, guete)
	local strahl = saeule.w(1.1, 60, 0, 30 + h, 0, NEUTRAL, NEON, { t = 0.86, ab = 2, n = "Strahl" })
	local auf, halterF = 0, NEUTRAL
	local zuletzt = ""
	z.setzen(NULL)
	local fest = false
	return { modell = m, weg = function() m:Destroy() end, bild = function(dt: number, jetzt: number, ort: any, wie: any)
		local cf = CFrame.new(ort)
		if not fest then
			fest = true
			z.setzen(cf)
			kreis.setzen(cf)
			saeule.setzen(cf)
		end
		local an = wie.zustand == "an"
		local soll = if an then 1 elseif wie.zustand == "bald" then 0.35 else 0
		local alt = auf
		auf += (soll - auf) * math.min(1, dt * 2.2)
		if math.abs(soll - auf) < 0.002 then auf = soll end
		if auf > 0 or alt > 0 or zuletzt == "" then
			for i, s in schuesseln do
				local w = i * 2 * PI / 3 + jetzt * 0.5 * auf
				-- angelegt hängen sie flach am Mast, aufgeklappt schauen sie nach oben hinaus
				s.setzen(cf * CFrame.new(0, h - 0.9 + auf * 0.6, 0) * CFrame.Angles(0, w, 0) * CFrame.Angles(math.rad(-78 + 104 * auf), 0, 0))
			end
			spitze.setzen(cf * CFrame.new(0, h - 1.7 + auf * 1.8, 0) * CFrame.Angles(0, jetzt * auf, 0))
		end
		-- Farben nur anfassen, wenn sich etwas ändert
		local voll = math.floor((wie.anteil or 0) * n + 0.5)
		local blink = if wie.zustand == "bald" then math.floor((math.sin(jetzt * 3) * 0.5 + 0.5) * 4) else 0
		local key = tostring(wie.zustand) .. "|" .. tostring(wie.halter) .. "|" .. voll .. "|" .. blink
		if key == zuletzt then return end
		zuletzt = key
		halterF = if an and (wie.halter == 0 or wie.halter == 1) then G.farbe(wie.halter) elseif an and wie.halter == 2 then GLUT else NEUTRAL
		for _, p in leucht do
			p.Color = if wie.zustand == "aus" then DUNKEL else halterF
			p.Material = if wie.zustand == "aus" then GLATT else NEON
		end
		for i, p in rand do
			local gefuellt = an and i <= voll
			p.Color = if gefuellt then G.farbe(wie.team) elseif an and wie.halter == 2 then GLUT else NEUTRAL
			p.Transparency = if wie.zustand == "aus" then 1 elseif an then (if gefuellt then 0 else 0.45) else 0.4 + blink * 0.12
		end
		for _, p in innen do p.Transparency = if wie.zustand == "aus" then 1 else 0.35 end
		for i, p in kreis.teile do
			if i > #rand + #innen then
				p.Color = halterF
				p.Transparency = if wie.zustand == "aus" then 1 else 0.35
			end
		end
		if strahl then
			strahl.Color = halterF
			strahl.Transparency = if an then 0.84 elseif wie.zustand == "bald" then 0.93 else 1
		end
	end }
end

-- ---------- Verstärker: Sockel mit Zeitring, darüber schwebt das Teil ----------
local SORTENFARBE = { rgb(255, 122, 40), rgb(150, 178, 214), rgb(110, 226, 130), rgb(214, 120, 255) }
G.SORTENFARBE = SORTENFARBE
local function sorteBauen(g: Gruppe, nr: number)
	local F = SORTENFARBE[nr]
	if nr == 1 then
		-- Tempo: zwei Schubflaschen mit Düsen in einem Käfig
		for _, s in { -1, 1 } do
			g.w(0.5, 1.1, s * 0.32, 0.05, 0, F, METALL)
			g.w(0.36, 0.2, s * 0.32, 0.68, 0, HELL, METALL)
			g.w(0.52, 0.1, s * 0.32, 0.3, 0, SCHWARZ, METALL, { ab = 2 })
			g.w(0.52, 0.1, s * 0.32, -0.2, 0, SCHWARZ, METALL, { ab = 2 })
			g.w(0.4, 0.22, s * 0.32, -0.6, 0, SCHWARZ, METALL)
			g.w(0.28, 0.4, s * 0.32, -0.82, 0, rgb(255, 214, 120), NEON)
			g.w(0.14, 0.7, s * 0.32, -1.0, 0, WEISS, NEON, { ab = 2, t = 0.3 })
		end
		g.k(0.3, 0.5, 0.36, 0, 0.1, 0, DUNKEL, METALL)
		g.k(0.7, 0.12, 0.6, 0, 0.44, 0, STAHL, METALL, { ab = 2 })
		g.k(0.16, 0.16, 0.66, 0, 0.1, 0, F, NEON, { ab = 2 })
	elseif nr == 2 then
		-- Panzer: gestaffelte Brustplatten mit Nieten
		g.k(1.2, 0.5, 0.2, 0, 0.4, 0, F, METALL, { r = dreh(-8, 0, 0) })
		g.k(1.0, 0.44, 0.2, 0, 0.02, -0.08, STAHL, METALL, { r = dreh(-4, 0, 0) })
		g.k(0.74, 0.4, 0.2, 0, -0.34, -0.12, F, METALL)
		g.k(0.36, 0.34, 0.2, 0, -0.66, -0.08, STAHL, METALL, { r = dreh(0, 0, 45) })
		for _, s in { -1, 1 } do
			g.k(0.4, 0.34, 0.56, s * 0.74, 0.56, 0.06, DUNKEL, METALL, { r = dreh(0, 0, s * -20) })
			g.k(0.12, 0.34, 0.3, s * 0.86, 0.86, 0.06, HELL, METALL, { form = "keil", r = dreh(0, 0, s * -20), ab = 2 })
			for i = 0, 2 do g.k(0.09, 0.09, 0.08, s * (0.48 - i * 0.12), 0.42 - i * 0.38, -0.16, HELL, METALL, { ab = 3 }) end
		end
		g.k(0.12, 0.9, 0.12, 0, 0.1, -0.16, rgb(120, 220, 255), NEON)
	elseif nr == 3 then
		-- Reparatur: schwerer Schraubenschlüssel vor einem Zahnrad
		g.vor = CFrame.new(0, 0, 0.14) * dreh(90, 0, 0)
		g.w(1.1, 0.16, 0, 0, 0, DUNKEL, METALL)
		ring(g, 8, 0.6, 0.18, 0.2, 0, DUNKEL, METALL, nil, 0.5)
		g.w(0.42, 0.2, 0, 0, 0, F, NEON)
		g.vor = dreh(0, 0, -38)
		g.k(0.24, 1.15, 0.16, 0, 0, -0.06, HELL, METALL)
		g.k(0.12, 0.8, 0.2, 0, 0, -0.06, F, NEON, { ab = 2 })
		for _, s in { -1, 1 } do
			g.k(0.18, 0.44, 0.2, s * 0.2, 0.74, -0.06, HELL, METALL, { r = dreh(0, 0, s * 14) })
		end
		g.k(0.5, 0.2, 0.2, 0, 0.54, -0.06, HELL, METALL)
		g.w(0.5, 0.2, 0, -0.66, -0.06, HELL, METALL, { r = dreh(90, 0, 0) })
		g.w(0.24, 0.22, 0, -0.66, -0.06, SCHWARZ, METALL, { r = dreh(90, 0, 0) })
		g.vor = NULL
	else
		-- Späher: gepanzertes Doppelglas mit kleiner Schüssel
		for _, s in { -1, 1 } do
			g.w(0.46, 0.9, s * 0.3, 0, -0.06, DUNKEL, METALL, { r = dreh(90, 0, 0) })
			g.w(0.56, 0.24, s * 0.3, 0, -0.5, SCHWARZ, METALL, { r = dreh(90, 0, 0) })
			g.w(0.42, 0.06, s * 0.3, 0, -0.63, F, NEON, { r = dreh(90, 0, 0) })
			g.w(0.18, 0.08, s * 0.3, 0, -0.65, WEISS, NEON, { r = dreh(90, 0, 0), ab = 2 })
			g.w(0.3, 0.2, s * 0.3, 0, 0.46, HELL, METALL, { r = dreh(90, 0, 0), ab = 2 })
		end
		g.k(0.26, 0.24, 0.5, 0, 0.06, 0, STAHL, METALL)
		g.k(0.08, 0.5, 0.08, 0, 0.4, 0.1, HELL, METALL)
		g.w(0.56, 0.07, 0, 0.66, 0.02, HELL, METALL, { r = dreh(62, 0, 0) })
		g.k(0.12, 0.12, 0.12, 0, 0.76, -0.14, F, NEON)
	end
end
function G.sorte(eltern: Instance, nr: number, guete: number): Gruppe
	local g = gruppe(eltern, guete)
	sorteBauen(g, nr)
	return g
end
function G.verst(eltern: Instance, guete: number): Gestalt
	local m = anfang("Verstaerker", eltern)
	local z = gruppe(m, guete)
	z.w(3.2, 0.16, 0, 0.08, 0, DUNKEL, METALL)
	z.w(2.7, 0.14, 0, 0.2, 0, SCHWARZ, RIFFEL)
	for i = 0, 5 do
		z.vor = CFrame.Angles(0, i * PI / 3, 0)
		z.k(0.62, 0.34, 0.5, 0, 0.2, -1.42, STAHL, METALL, { form = "keil" })
		z.k(0.2, 0.06, 0.3, 0, 0.36, -1.5, ROT, NEON, { r = dreh(-34, 0, 0), ab = 2 })
	end
	z.vor = NULL
	z.w(1.2, 0.12, 0, 0.3, 0, STAHL, METALL, { ab = 2 })
	local n = 12
	local zeit = ring(z, n, 1.12, 0.06, 0.16, 0.3, NEUTRAL, NEON, nil, 0.8)
	local topf = z.w(0.8, 0.08, 0, 0.36, 0, NEUTRAL, NEON)
	local schein = z.w(1.5, 1.9, 0, 1.3, 0, NEUTRAL, NEON, { t = 0.93, ab = 3 })
	local figur: Gruppe? = nil
	local halter: Model? = nil
	local sorte, key, fest = 0, "", false
	return { modell = m, weg = function() m:Destroy() end, bild = function(_dt: number, jetzt: number, ort: any, wie: any)
		local cf = CFrame.new(ort)
		if not fest then
			fest = true
			z.setzen(cf)
		end
		if wie.sorte ~= sorte then
			sorte = wie.sorte
			if halter then halter:Destroy() end
			local h = anfang("Sorte", m)
			halter = h
			figur = G.sorte(h, sorte, guete)
			key = ""
		end
		local F = SORTENFARBE[sorte] or NEUTRAL
		local voll = if wie.bereit then n else math.clamp(math.floor((1 - (wie.rest or 0) / math.max(1, wie.pause or 25)) * n), 0, n)
		local k = tostring(wie.bereit) .. voll
		if k ~= key then
			key = k
			for i, p in zeit do
				p.Color = if i <= voll then F else SCHWARZ
				p.Material = if i <= voll then NEON else GLATT
			end
			if topf then topf.Color, topf.Material = if wie.bereit then F else SCHWARZ, if wie.bereit then NEON else GLATT end
			if schein then schein.Color, schein.Transparency = F, if wie.bereit then 0.92 else 1 end
			for _, p in if figur then figur.teile else {} do
				if p:GetAttribute("T0") == nil then p:SetAttribute("T0", p.Transparency) end
				p.Transparency = if wie.bereit then (p:GetAttribute("T0") :: any) else 1 -- in der Pause ist es ganz weg (nur der Ring zählt)
			end
		end
		if figur and wie.bereit then figur.setzen(cf * CFrame.new(0, 1.75 + math.sin(jetzt * 2) * 0.12, 0) * CFrame.Angles(0, jetzt * 1.3, 0)) end
	end }
end

-- ---------- Schildfeld: Kuppel mit Rippen. Eigene: runder Kranz, fremde: gezackter ----------
function G.schild(eltern: Instance, F: Color3, eigen: boolean, guete: number): Gestalt
	local m = anfang("Schildfeld", eltern)
	local r = T.SCHILD.R
	local z = gruppe(m, guete)
	local haut = z.k(r * 2, r * 2, r * 2, 0, 0, 0, F, FELD, { form = "kugel", t = 0.2, n = "Haut" })
	local glas = z.k(r * 1.98, r * 1.98, r * 1.98, 0, 0, 0, F, GLAS, { form = "kugel", t = 0.86, n = "Glas", ab = 2 })
	-- Rippen: Bögen aus geraden Stücken, dazwischen ein Querring
	local rippen: { BasePart } = {}
	local boegen, stuecke = if guete >= 3 then 8 elseif guete == 2 then 6 else 4, if guete >= 3 then 7 else 5
	for i = 0, boegen - 1 do
		for j = 0, stuecke - 1 do
			local a = (j + 0.5) / stuecke * PI / 2 * 0.94
			z.vor = CFrame.Angles(0, i * 2 * PI / boegen, 0) * CFrame.Angles(a, 0, 0)
			local p = z.k(0.1, 0.1, r * PI / 2 * 0.94 / stuecke * 1.02, 0, 0, -r, F, NEON, { t = 0.25, r = dreh(90, 0, 0) })
			if p then table.insert(rippen, p) end
		end
	end
	z.vor = NULL
	if guete >= 2 then
		for _, a in { 0.36, 0.76 } do
			for _, p in ring(z, 24, r * math.cos(a), 0.07, 0.07, r * math.sin(a), F, NEON, { t = 0.45 }) do table.insert(rippen, p) end
		end
	end
	ring(z, if guete >= 2 then 28 else 16, r, 0.16, 0.26, 0.08, F, NEON, { t = 0.05 })
	if not eigen then
		for i = 0, 11 do
			z.vor = CFrame.Angles(0, i * PI / 6, 0)
			z.k(0.5, 0.9, 0.5, 0, 0.45, -r - 0.16, F, METALL, { form = "keil", r = dreh(0, 0, 0) })
		end
		z.vor = NULL
	end
	-- Werfer in der Mitte
	local w = gruppe(m, guete)
	w.w(1.4, 0.24, 0, 0.12, 0, DUNKEL, METALL)
	w.w(0.9, 0.4, 0, 0.4, 0, STAHL, METALL)
	for i = 0, 2 do
		w.vor = CFrame.Angles(0, i * 2 * PI / 3, 0)
		w.k(0.2, 0.7, 0.3, 0, 0.5, -0.66, SCHWARZ, METALL, { form = "keil", ab = 2 })
	end
	w.vor = NULL
	w.w(0.4, 0.5, 0, 0.7, 0, F, NEON)
	local fest, start, blitzBis = false, nil :: number?, 0
	local g: Gestalt
	g = { modell = m, weg = function() m:Destroy() end, treffer = function(jetzt: number) blitzBis = jetzt + 0.18 end, bild = function(_dt: number, jetzt: number, ort: any, anteil: any)
		local s0 = start or jetzt
		start = s0
		local auf = math.min(1, (jetzt - s0) / 0.35)
		if not fest then
			-- sie wächst aus dem Boden
			local cf = CFrame.new(ort - V(0, (1 - auf) ^ 2 * r, 0))
			z.setzen(cf)
			w.setzen(CFrame.new(ort))
			if auf >= 1 then fest = true end
		end
		local a: number = anteil or 1
		local hell = if jetzt < blitzBis then (blitzBis - jetzt) / 0.18 else 0
		-- je weniger sie noch hält, desto dünner wird sie, und unter einem Viertel flackern die Rippen langsam
		local matt = (1 - a) * 0.5 + (if a < 0.25 then 0.2 * (0.5 + 0.5 * math.sin(jetzt * 7)) else 0)
		if haut then haut.Transparency = math.clamp(0.2 + matt * 0.8 - hell * 0.2, 0, 0.95) end
		if glas then glas.Transparency = math.clamp(0.86 + matt * 0.12 - hell * 0.2, 0, 1) end
		for _, p in rippen do p.Transparency = math.clamp(0.25 + matt - hell * 0.25, 0, 0.95) end
	end }
	return g
end

-- ---------- Warnfläche: weißer Rand, rote Füllung, dunkle Querstreifen und eine zweite Füllung, die bis zum Einschlag wächst ----------
function G.warnung(eltern: Instance, r: number, guete: number, vorschau: boolean?): Gestalt
	local m = anfang("Warnflaeche", eltern)
	local z = gruppe(m, guete)
	ring(z, if guete >= 2 then 36 else 20, r - 0.15, 0.09, 0.3, 0.09, WEISS, NEON)
	z.w(r * 2, 0.04, 0, 0.05, 0, ROT, NEON, { t = if vorschau then 0.8 else 0.62 })
	local breit = r * 2 / 9
	for i = -4, 4 do
		if i % 2 ~= 0 then continue end
		local x = i * breit
		local lang = 2 * math.sqrt(math.max(0, (r - 0.4) ^ 2 - x * x))
		if lang > 0.5 then z.k(breit * 0.62, 0.05, lang * 0.98, 0, 0.075, 0, rgb(52, 8, 12), GLATT, { t = if vorschau then 0.6 else 0.3, r = dreh(0, 45, 0) * CFrame.new(x, 0, 0) }) end
	end
	local fuell = gruppe(m, guete)
	local f = if vorschau then nil else fuell.w(1, 0.05, 0, 0.11, 0, rgb(255, 96, 70), NEON, { t = 0.35 })
	-- Ziellicht aus dem Himmel und drei Klauen, die sich zuziehen
	local oben = gruppe(m, guete)
	oben.w(0.16, 160, 0, 80, 0, ROT, NEON, { t = 0.25 })
	local klauen: { Gruppe } = {}
	for _ = 1, 3 do
		local k = gruppe(m, guete)
		k.k(0.34, 0.1, 2, 0, 0.14, 0, WEISS, NEON)
		k.k(1.5, 0.1, 0.34, 0, 0.14, -1, WEISS, NEON)
		table.insert(klauen, k)
	end
	return { modell = m, weg = function() m:Destroy() end, bild = function(_dt: number, jetzt: number, ort: any, anteil: any)
		local cf = CFrame.new(ort)
		local a: number = math.clamp(anteil or 0, 0, 1)
		z.setzen(cf)
		oben.setzen(cf)
		if f then
			f.Size = V(0.05, math.max(0.3, r * 2 * a), math.max(0.3, r * 2 * a))
			fuell.setzen(cf)
		end
		for i, k in klauen do
			k.setzen(cf * CFrame.Angles(0, i * 2 * PI / 3 + jetzt * 0.9, 0) * CFrame.new(0, 0, -(r + 1.4 - a * (r - 1.2))))
		end
	end }
end
-- Der Einschlag selbst: eine Lichtsäule, die in einer halben Sekunde dünn wird, und Splitter aus Licht
function G.einschlag(eltern: Instance, guete: number): Gestalt
	local m = anfang("Einschlag", eltern)
	local z = gruppe(m, guete)
	local aussen, kern = z.w(T.ORBITAL.R * 1.5, 160, 0, 80, 0, ROT, NEON, { t = 0.5 }), z.w(T.ORBITAL.R * 0.7, 160, 0, 80, 0, rgb(255, 236, 214), NEON, { t = 0.1 })
	local zacken = gruppe(m, guete)
	for i = 0, 9 do
		zacken.vor = CFrame.Angles(0, i * PI / 5, 0) * CFrame.new(0, 0, -T.ORBITAL.R * 0.62) * CFrame.Angles(math.rad(-34), 0, 0)
		zacken.k(0.9, 5, 0.9, 0, 1.6, 0, rgb(255, 170, 110), NEON, { form = "keil", t = 0.2, ab = 2 })
	end
	zacken.vor = NULL
	local seit = 0
	return { modell = m, weg = function() m:Destroy() end, bild = function(dt: number, _jetzt: number, ort: any)
		seit += dt
		local a = math.clamp(seit / 0.55, 0, 1)
		local cf = CFrame.new(ort)
		if aussen then
			local d = T.ORBITAL.R * 1.5 * (1 - a) + 0.2
			aussen.Size, aussen.Transparency = V(160, d, d), 0.5 + 0.5 * a
		end
		if kern then
			local d = T.ORBITAL.R * 0.7 * (1 - a) ^ 2 + 0.1
			kern.Size, kern.Transparency = V(160, d, d), 0.1 + 0.9 * a
		end
		z.setzen(cf)
		for _, p in zacken.teile do p.Transparency = 0.2 + 0.8 * a end
		zacken.setzen(cf * CFrame.new(0, -a * 2, 0))
	end, dauer = 0.6 }
end

-- ---------- Panzerung am Roboter: vier Platten kreisen um den Rumpf · GESUCHT: Kranz aus Zielwinkeln über dem Kopf ----------
function G.panzer(eltern: Instance, guete: number): Gestalt
	local m = anfang("Panzerplatten", eltern)
	local platten: { Gruppe } = {}
	for i = 1, 4 do
		local g = gruppe(m, guete)
		g.k(1.0, 1.2, 0.14, 0, 0, 0, SORTENFARBE[2], METALL, { r = dreh(-8, 0, 0) })
		g.k(0.74, 0.12, 0.18, 0, 0.34, 0, rgb(120, 220, 255), NEON, { r = dreh(-8, 0, 0) })
		g.k(0.5, 0.4, 0.14, 0, -0.62, -0.02, DUNKEL, METALL, { r = dreh(0, 0, 45), ab = 2 })
		for _, s in { -1, 1 } do g.k(0.1, 0.1, 0.18, s * 0.38, -0.3, 0, HELL, METALL, { ab = 3 }) end
		platten[i] = g
	end
	return { modell = m, weg = function() m:Destroy() end, bild = function(_dt: number, jetzt: number, ort: any, anteil: any)
		local zahl = math.max(1, math.ceil((anteil or 1) * 4)) -- je 12,5 Schaden fällt eine Platte weg
		for i, g in platten do
			g.setzen(if i <= zahl then CFrame.new(ort + V(0, 0.1, 0)) * CFrame.Angles(0, i * PI / 2 + jetzt * 1.4, 0) * CFrame.new(0, 0, -1.75) else CFrame.new(0, -500, 0))
		end
	end }
end
function G.gesucht(eltern: Instance, guete: number): Gestalt
	local m = anfang("Gesucht", eltern)
	local g = gruppe(m, guete)
	for i = 0, 3 do
		g.vor = CFrame.Angles(0, i * PI / 2, 0)
		g.k(0.5, 0.12, 0.12, 0.42, 0, -0.78, ROT, NEON)
		g.k(0.5, 0.12, 0.12, -0.42, 0, -0.78, ROT, NEON)
		g.k(0.12, 0.34, 0.24, 0, -0.18, -0.78, WEISS, NEON, { form = "keil", r = dreh(180, 0, 0) })
	end
	g.vor = NULL
	return { modell = m, weg = function() m:Destroy() end, bild = function(_dt: number, jetzt: number, ort: any)
		g.setzen(CFrame.new(ort + V(0, 2.9 + math.sin(jetzt * 2.2) * 0.08, 0)) * CFrame.Angles(0, jetzt * 1.2, 0))
	end }
end

return G
