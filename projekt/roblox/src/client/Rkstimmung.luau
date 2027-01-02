--!strict
-- Raketenkrieg: das Schlachtfeld lebt, auch wenn gerade niemand schießt. Rauch steigt aus den Wracks, Glut und Staub treiben vorbei, am Horizont leuchtet es
-- auf und grollt später. Wer nah hingeht, findet Kleinkram: ein knisterndes Funkgerät, Landkarten, flatternde Planen, eine Feuertonne, Hülsen, müde Lampen.
-- Schaltet außerdem die Obergrenzen aus Effekte.luau an, solange man auf dem Raketenfeld ist.
-- Fairness: Rauch steht nur über Kopfhöhe (Rkknall.UEBER), was in der Luft treibt, ist fast durchsichtig, Planen sind auf jeder Stufe gleich.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local F = require(RS.Shared.RkFeld)
local Leistung = require(script.Parent.Leistung)
local Effekte = require(script.Parent.Effekte)
local K = require(script.Parent.Effektkasten)
local Ton = require(script.Parent.Ton)
local Rkknall = require(script.Parent.Rkknall)
local W = Effekte.bausteine

local St = {}
St.SAEULEN = { 1, 3, 5 } -- so viele Wracks rauchen zugleich (Niedrig, Mittel, Hoch), die nächsten zuerst
St.SAEULENWEIT = 280
St.NAH = { 45, 75, 110 } -- so weit weg entsteht Kleinkram
St.FERNBLITZ = { 6, 14 } -- Sekunden zwischen zwei Lichtern am Horizont
St.FERNWEIT = 620
St.GERAEUSCH = { 8, 17 } -- Sekunden zwischen zwei fernen Geräuschen
St.TOENE = { 12, 20, 26 } -- ab so vielen Tönen der Schlacht zugleich fallen leise weg (Ton.luau: T.deckel)
St.an = false

local rgb, PI = Color3.fromRGB, math.pi
local NEON, GLATT, METALL, STOFF = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Leather
local BEIDE = { -1, 1 }
local ordner: Folder? = nil
local stufe = 0
local function zwischen(a: { number }): number return a[1] + math.random() * (a[2] - a[1]) end

-- ---------- Rauch aus den Wracks ----------
type Saeule = { ort: Vector3, teil: Part?, weit: number }
local saeulen: { Saeule } = {}
for _, d in F.DINGE do
	if d.art == "panzer" or d.art == "laster" or d.art == "rumpf" or d.art == "triebwerk" then
		table.insert(saeulen, { ort = Vector3.new(d.x + (if d.seite == 0 then 1.5 else -1.5), math.max(Rkknall.UEBER, d.h + 2), d.z), teil = nil, weit = 0 })
	end
end
local function saeuleBauen(s: Saeule, eltern: Instance)
	local p = W.teil("Wrackrauch")
	p.Transparency = 1
	p.Size = Vector3.new(2, 0.4, 2)
	p.CFrame = CFrame.new(s.ort)
	local r = W.strahler(p, "Wrackrauch", W.RAUCH, 7, 4.5, 7, W.zahl(1.6, 5, 9), W.zahl(1, 0.5, 0.72, 1), rgb(66, 62, 60), 0)
	r.Color = ColorSequence.new(rgb(58, 54, 52), rgb(128, 122, 116))
	r.EmissionDirection = Enum.NormalId.Top
	r.Acceleration = Vector3.new(1.1, 0.7, 0.3) -- der Wind treibt ihn übers Feld
	r.RotSpeed = NumberRange.new(-14, 14)
	r.Rate = if stufe >= 3 then 3 elseif stufe == 2 then 2 else 1
	r.Enabled = true
	p.Parent = eltern
	s.teil = p
end
local function saeulenBild(auge: Vector3, eltern: Instance)
	for _, s in saeulen do s.weit = (s.ort - auge).Magnitude end
	table.sort(saeulen, function(a: Saeule, b: Saeule) return a.weit < b.weit end)
	for i, s in saeulen do
		local da = i <= St.SAEULEN[stufe] and s.weit < St.SAEULENWEIT
		local t = s.teil
		if da and not t then
			saeuleBauen(s, eltern)
		elseif not da and t then
			-- was schon in der Luft ist, verweht noch
			s.teil = nil;
			(t:FindFirstChild("Wrackrauch") :: ParticleEmitter).Enabled = false
			task.delay(7, function() t:Destroy() end)
		end
	end
end

-- ---------- Was an einem vorbeitreibt ----------
local luft: Part? = nil
local function luftBauen(eltern: Instance): Part
	local p = W.teil("Treibluft")
	p.Transparency = 1
	p.Size = Vector3.new(70, 6, 70)
	local g = W.strahler(p, "Treibglut", W.SCHEIN, 5, 3, 180, W.zahl(0, 0.2, 0.16, 0), W.zahl(0.4, 0.1, 0.3, 1), rgb(255, 150, 70), 1)
	g.Color = ColorSequence.new(rgb(255, 190, 110), rgb(214, 70, 24))
	g.Acceleration = Vector3.new(1.6, 0.4, 0.5)
	g.Shape = Enum.ParticleEmitterShape.Box
	g.Rate = if stufe >= 3 then 6 else 3
	local s = W.strahler(p, "Treibstaub", W.RAUCH, 7, 2.5, 20, W.zahl(5, 9, 12), W.zahl(1, 0.93, 0.95, 1), rgb(204, 184, 152), 0)
	s.Acceleration = Vector3.new(1.4, 0, 0.5)
	s.Shape = Enum.ParticleEmitterShape.Box
	s.RotSpeed = NumberRange.new(-10, 10)
	s.Rate = if stufe >= 3 then 2 else 1
	g.Enabled, s.Enabled = true, true
	p.Parent = eltern
	return p
end

-- ---------- Aufleuchten am Horizont ----------
local fernOrt = W.reihum(2, function(): Part
	local p = W.teil("Fernblitz")
	p.Transparency = 1
	local g = Instance.new("BillboardGui")
	g.AutoLocalize = false
	g.Name = "Schein"
	g.Size = UDim2.fromScale(230, 120)
	g.LightInfluence = 0
	g.AlwaysOnTop = false -- Berge und Mauern verdecken ihn
	g.MaxDistance = 4000
	local b = Instance.new("ImageLabel")
	b.Name = "Bild"
	b.BackgroundTransparency = 1
	b.Size = UDim2.fromScale(1, 1)
	b.Image = W.SCHEIN
	b.ImageTransparency = 1
	b.Parent = g
	g.Parent = p
	p.Parent = ordner or W.ordner()
	return p
end, W.da)
St.ferne = 0 -- so viele waren es bisher (für die Prüfungen)
function St.fernblitz(auge: Vector3): boolean
	if not Effekte.blitzFrei(true) then return false end
	St.ferne += 1
	local p = fernOrt()
	local w = math.random() * 2 * PI
	p.CFrame = CFrame.new(auge.X + math.cos(w) * St.FERNWEIT, 34 + math.random() * 26, auge.Z + math.sin(w) * St.FERNWEIT)
	local b = (p:FindFirstChild("Schein") :: BillboardGui):FindFirstChild("Bild") :: ImageLabel
	b.ImageColor3 = if math.random() < 0.7 then rgb(255, 176, 104) else rgb(255, 226, 190)
	-- schwillt an und verglüht: Es blitzt nicht, es leuchtet auf
	TweenService:Create(b, TweenInfo.new(0.22, Enum.EasingStyle.Sine), { ImageTransparency = 0.45 }):Play()
	task.delay(0.24, function() TweenService:Create(b, TweenInfo.new(1.3, Enum.EasingStyle.Quad), { ImageTransparency = 1 }):Play() end)
	local wo = p.Position
	task.delay(1.4 + math.random() * 1.2, function()
		if St.an then K.ton("fx_grollen", 0.75 + math.random() * 0.25, 0.3, auge + (wo - auge).Unit * 60, 220) end
	end)
	return true
end

-- ---------- Ferne Geräusche ----------
local function geraeusch(auge: Vector3)
	local w = math.random() * 2 * PI
	local da = auge + Vector3.new(math.cos(w) * 70, 4, math.sin(w) * 70)
	local n = math.random(4)
	if n == 1 then
		K.ton("fx_metallFern", K.streu(0.15), 0.32, da, 160)
	elseif n == 2 then
		K.ton("fx_rausch", 0.6, 0.18, da, 160) -- eine Bö
	elseif n == 3 then
		-- irgendwo rattert ein Geschütz: fünf dumpfe Schläge
		for i = 0, 4 do task.delay(i * 0.13, function() if St.an then K.ton("fx_schwer", 1.5, 0.09, da, 160) end end) end
	else
		K.ton("fx_tief", 0.8, 0.25, da, 160)
	end
end

-- ---------- Kleinkram zum Entdecken ----------
-- Jeder Ort wird erst gebaut, wenn man in die Nähe kommt, und danach wieder abgeräumt. takt läuft nur, solange er da ist
type Klein = (m: Model, b: number, h: number, t: number, cf: CFrame, farbe: any, stoff: Enum.Material?) -> any
type Bild = { modell: Model, takt: ((number) -> ())?, ton: Sound? }
local taktet: { (number) -> () } = {} -- nur was sich gerade bewegt (alle anderen Orte kosten im Bild nichts)
type Ort = { mitte: Vector3, bauen: (Model, Klein) -> ((number) -> ())?, ton: { any }?, hoert: BasePart?, bild: Bild?, tonAb: number }
local orte: { Ort } = {}
local function dazu(mitte: Vector3, bauen: (Model, Klein) -> ((number) -> ())?, ton: { any }?)
	table.insert(orte, { mitte = mitte, bauen = bauen, ton = ton, hoert = nil, bild = nil, tonAb = 0 })
end
local PAPIER, TINTE, WARNROT, GRUEN, MESSING, PLANE = rgb(214, 202, 172), rgb(92, 84, 70), rgb(214, 60, 44), rgb(112, 226, 134), rgb(214, 168, 78), rgb(118, 116, 82)
-- Landkarte auf einem Tisch: Höhenlinien, Fluss, Nadeln
local function landkarte(m: Model, k: Klein, x: number, y: number, z: number, dreh: number)
	local o = CFrame.new(x, y, z) * CFrame.Angles(0, dreh, 0)
	k(m, 1.7, 0.03, 1.2, o, PAPIER)
	k(m, 1.5, 0.02, 0.05, o * CFrame.new(0, 0.025, 0.1) * CFrame.Angles(0, 0.3, 0), rgb(86, 128, 160))
	for i = 0, 2 do
		k(m, 0.5 - i * 0.12, 0.02, 0.04, o * CFrame.new(-0.45, 0.025, -0.3 + i * 0.12) * CFrame.Angles(0, -0.2, 0), TINTE)
		k(m, 0.44 - i * 0.1, 0.02, 0.04, o * CFrame.new(0.4, 0.025, 0.42 - i * 0.12) * CFrame.Angles(0, 0.25, 0), TINTE)
	end
	for i, q in { { -0.6, -0.2, WARNROT }, { 0.1, 0.25, WARNROT }, { 0.55, -0.3, rgb(70, 120, 220) } } do
		k(m, 0.05, 0.22, 0.05, o * CFrame.new(q[1] :: number, 0.12, q[2] :: number) * CFrame.Angles(0.1 * i, 0, 0.12), rgb(196, 200, 206), METALL)
		k(m, 0.11, 0.11, 0.11, o * CFrame.new(q[1] :: number, 0.25, q[2] :: number), q[3])
	end
	k(m, 0.7, 0.06, 0.07, o * CFrame.new(0.9, 0.04, 0.5) * CFrame.Angles(0, 0.8, 0), rgb(196, 150, 60)) -- Bleistift
end
-- Lose Planenstücke, die im Wind schlagen: hängen an einer Kante (cf: Mitte der Kante, X entlang)
local function flattern(m: Model, k: Klein, cf: CFrame, n: number, breit: number, hoch: number, farbe: Color3, saat: number): (number) -> ()
	local l: { { p: BasePart, c: CFrame, s: number } } = {}
	for i = 1, n do
		local h = hoch * (0.75 + (i * 37 % 10) * 0.05)
		local p = k(m, breit / n - 0.12, h, 0.06, cf, farbe:Lerp(Color3.new(0, 0, 0), (i % 3) * 0.07), STOFF)
		table.insert(l, { p = p, c = cf * CFrame.new((i - (n + 1) / 2) * breit / n, 0, 0), s = saat + i * 0.9 })
		;(p :: any).Name = "Planenstueck"
	end
	return function(jetzt: number)
		local boe = 0.5 + 0.5 * math.sin(jetzt * 0.37 + saat)
		for _, q in l do
			local w = 0.12 + boe * 0.3 + math.sin(jetzt * (2.4 + boe) + q.s) * (0.1 + boe * 0.2)
			q.p.CFrame = q.c * CFrame.Angles(w, 0, math.sin(jetzt * 1.7 + q.s) * 0.05) * CFrame.new(0, -q.p.Size.Y / 2, 0)
		end
	end
end
for _, s in BEIDE do -- s = −1: linke Hälfte, 1: gespiegelt
	local function x(v: number): number return -v * s end
	-- Feldlager: Funktisch (shared/RkBau.luau, „Feldlager zwischen den Zelten“)
	dazu(Vector3.new(x(-238), 3, -99), function(m, k)
		landkarte(m, k, x(-236.9), 2.52, -98.8, 0.1 * s)
		local lampe = k(m, 0.12, 0.12, 0.06, CFrame.new(x(-239.1), 3.2, -98.46), GRUEN, NEON)
		local zeiger = k(m, 0.03, 0.2, 0.03, CFrame.new(x(-238.35), 3.1, -98.46), WARNROT)
		k(m, 0.7, 0.14, 0.16, CFrame.new(x(-239.9), 2.55, -98.6) * CFrame.Angles(0, 0.5, 0), rgb(34, 36, 40)) -- Hörer
		for i = 0, 4 do k(m, 0.2, 0.05, 0.05, CFrame.new(x(-239.6 + i * 0.16), 2.5, -98.5 + math.sin(i * 1.6) * 0.12) * CFrame.Angles(0, i * 0.9, 0), rgb(34, 36, 40)) end
		local dach = CFrame.new(x(-238), 7, -99) * CFrame.Angles(-0.4, 0, 0)
		local a, b = dach * CFrame.new(0, 0, 3.5), dach * CFrame.new(0, 0, -3.5)
		local weht = flattern(m, k, CFrame.new((if a.Position.Y < b.Position.Y then a else b).Position), 5, 11, 1.2, PLANE, s)
		return function(jetzt: number)
			weht(jetzt)
			local spricht = math.sin(jetzt * 0.8) + math.sin(jetzt * 1.9 + 1) > 0.2 -- mal rauscht es nur, mal spricht jemand
			lampe.Color = if spricht then GRUEN else rgb(40, 74, 48)
			zeiger.CFrame = CFrame.new(x(-238.35), 3.02, -98.46) * CFrame.Angles(0, 0, if spricht then math.sin(jetzt * 7) * 0.5 else -0.7) * CFrame.new(0, 0.08, 0)
		end
	end, { "fx_knistern", 0.22, 36, 0.85 })
	-- Tisch im Dorf
	dazu(Vector3.new(x(-61), 3, 186), function(m, k)
		landkarte(m, k, x(-61.6), 2.93, 186.1, -0.15 * s)
		return nil
	end)
	-- Feuertonne im Feldlager
	dazu(Vector3.new(x(-214), 3, -154.5), function(m, k)
		local p = k(m, 1.2, 0.1, 1.2, CFrame.new(x(-214), 2.7, -154.5), rgb(255, 150, 60), NEON)
		p.Transparency = 1
		local f = W.strahler(p, "Tonnenfeuer", W.FEUER, 0.7, 4, 10, W.zahl(1, 1.5, 0.3), W.zahl(0.1, 0.35, 1), rgb(255, 176, 90), 0.9)
		f.Rate, f.Enabled = if stufe >= 2 then 9 else 4, true
		local g = W.strahler(p, "Tonnenglut", W.SCHEIN, 1.8, 5, 24, W.zahl(0.18, 0.14, 0), W.zahl(0, 0.2, 1), rgb(255, 160, 70), 1)
		g.Acceleration = Vector3.new(0.8, 1.5, 0.2)
		g.Rate, g.Enabled = if stufe >= 2 then 4 else 1, true
		return nil
	end, { "rk_brand", 0.14, 30, 1.6 })
end
for i, d in F.DINGE do
	if d.art == "laster" then -- das zerrissene Ende der Plane über der Ladefläche
		local s = if d.seite == 0 then 1 else -1
		dazu(Vector3.new(d.x, 6, d.z), function(m, k) return flattern(m, k, CFrame.new(d.x - 1.5 * s, 6.5, d.z) * CFrame.Angles(0, PI / 2 * s, 0), 4, 5.2, 1.6, PLANE, i) end)
	end
end
for i, w in F.WACHEN do -- wo gewacht wird, liegen Hülsen
	local p: any = w
	local wx, wz = tonumber(p.x or p[1]), tonumber(p.z or p[2])
	if wx and wz then
		dazu(Vector3.new(wx, 0, wz), function(m, k)
			local oben = Effekte.bodenUnter(Vector3.new(wx, 5, wz), 14)
			if not oben then return nil end
			for j = 1, if stufe >= 3 then 9 elseif stufe == 2 then 4 else 0 do
				local a, weit = j * 2.4 + i, 0.6 + (j * 53 % 10) * 0.24
				local t = k(m, 0.44, 0.16, 0.16, CFrame.new(wx + math.cos(a) * weit, oben.Y + 0.08, wz + math.sin(a) * weit) * CFrame.Angles(0, a * 3, 0), MESSING, METALL);
				(t :: Part).Shape = Enum.PartType.Cylinder
			end
			return nil
		end)
	end
end
St.orte = orte
local function klein(m: Model, b: number, h: number, t: number, cf: CFrame, farbe: Color3, stoff: Enum.Material?): Part
	local p = W.teil("Kleinkram", nil, stoff or GLATT)
	p.Size = Vector3.new(b, h, t)
	p.CFrame = cf
	p.Color = farbe
	p.Parent = m
	return p
end
local function ortWeg(o: Ort)
	local b = o.bild
	if not b then return end
	if b.ton then b.ton:Destroy() end
	b.modell:Destroy()
	o.bild = nil
	local i = if b.takt then table.find(taktet, b.takt) else nil
	if i then table.remove(taktet, i) end
end
local function orteBild(auge: Vector3, eltern: Instance, jetzt: number)
	local nah = St.NAH[stufe]
	local gebaut = false
	for _, o in orte do
		local d = (o.mitte - auge).Magnitude
		local b = o.bild
		if not b and d < nah and not gebaut then
			gebaut = true -- höchstens einer je Durchgang
			local m = Instance.new("Model")
			m.Name = "Fundstueck"
			local takt = o.bauen(m, klein)
			m.Parent = eltern
			o.bild = { modell = m, takt = takt, ton = nil }
			if takt then table.insert(taktet, takt) end
		elseif b and d > nah + 15 then
			ortWeg(o)
		elseif b and o.ton then
			local t = o.ton
			if not b.ton and d < t[3] and jetzt >= o.tonAb then
				o.tonAb = jetzt + 2
				local an = b.modell:FindFirstChildWhichIsA("BasePart")
				if an then b.ton = K.schleife(t[1], an, t[2], t[3], t[4]) end
			elseif b.ton and d > t[3] + 6 then
				b.ton:Destroy()
				b.ton = nil
			end
		end
	end
end

-- ---------- Müde Lampen ----------
-- Lampen mit dem Merkmal „Flackern“ (shared/RkBau.luau: B.licht): Alle paar Sekunden gibt eine von ihnen kurz nach. Sie wird dunkler, nie heller
type Lampe = { teil: BasePart, licht: PointLight, hell: number, farbe: Color3 }
local lampen: { Lampe } = {}
local lampenAb = 0
local function lampenSuchen()
	local alt: { [PointLight]: Lampe } = {} -- bekannte behalten ihre volle Helligkeit: Wer gerade zuckt, gälte sonst für immer als dunkel
	for _, l in lampen do alt[l.licht] = l end
	table.clear(lampen)
	local o = workspace:FindFirstChild("Feldzierde")
	for _, t in if o then o:GetDescendants() else {} do
		if t:IsA("BasePart") and t:GetAttribute("Flackern") then
			local l = t:FindFirstChildOfClass("PointLight")
			if l then table.insert(lampen, alt[l] or { teil = t, licht = l, hell = l.Brightness, farbe = t.Color }) end
		end
	end
end
-- (für tests/rkeffekte.test.luau) neu nachsehen und sagen, welche volle Helligkeit für dieses Licht gemerkt ist
function St.lampeHell(licht: PointLight): number?
	lampenSuchen()
	for _, l in lampen do if l.licht == licht then return l.hell end end
	return nil
end
local function lampeZuckt(auge: Vector3)
	local nah: Lampe?, weit = nil, 60
	for _, l in lampen do
		local d = (l.teil.Position - auge).Magnitude
		if l.teil.Parent and d < weit and math.random() < 0.7 then nah, weit = l, d end
	end
	local l = nah
	if not l or not Effekte.blitzFrei(true) then return end
	l.licht.Brightness = l.hell * 0.3
	l.teil.Color = l.farbe:Lerp(Color3.new(0, 0, 0), 0.5)
	K.ton("fx_funke", K.streu(0.2), 0.18, l.teil.Position, 32)
	task.delay(0.12, function()
		l.teil.Color = l.farbe
		TweenService:Create(l.licht, TweenInfo.new(0.5, Enum.EasingStyle.Sine), { Brightness = l.hell }):Play()
	end)
end

-- ---------- Jedes Bild ----------
local pruefAb, blitzAb, tonAb, zuckAb = 0, 0, 0, 0
local karte: Instance? = nil
local function aus()
	St.an, Effekte.grenzeAn, Ton.deckel = false, false, nil
	for _, o in orte do ortWeg(o) end
	for _, s in saeulen do s.teil = nil end
	luft = nil
	table.clear(lampen)
	if ordner then ordner:Destroy() end
	ordner = nil
end
function St.bild()
	local jetzt = os.clock()
	if jetzt >= pruefAb then
		pruefAb = jetzt + 0.25
		local k = workspace:FindFirstChild("Karte")
		local s = math.clamp(Leistung.stufe, 1, 3)
		if k ~= karte or s ~= stufe then
			aus()
			karte, stufe = k, s
			if k and k:GetAttribute("Feld") then
				local o = Instance.new("Folder")
				o.Name = "Rkstimmung"
				o.Parent = workspace
				ordner = o
				St.an, Effekte.grenzeAn, Ton.deckel = true, true, St.TOENE[s]
				blitzAb, tonAb, zuckAb, lampenAb = jetzt + 5, jetzt + 6, jetzt + 4, jetzt + 3
			end
		end
		local o, cam = ordner, workspace.CurrentCamera
		if not St.an or not o or not cam then return end
		local auge = cam.CFrame.Position
		saeulenBild(auge, o)
		orteBild(auge, o, jetzt)
		if stufe >= 2 then
			local l = luft or luftBauen(o)
			luft = l
			l.CFrame = CFrame.new(auge.X, math.max(auge.Y, 0) + 9, auge.Z)
			if jetzt >= blitzAb then blitzAb = if St.fernblitz(auge) then jetzt + zwischen(St.FERNBLITZ) else jetzt + 1 end
		end
		if jetzt >= tonAb then
			tonAb = jetzt + zwischen(St.GERAEUSCH)
			geraeusch(auge)
		end
		if jetzt >= lampenAb then -- die Zierde kommt nach und nach: ab und zu neu nachsehen
			lampenAb = jetzt + 12
			lampenSuchen()
		end
		if jetzt >= zuckAb then
			zuckAb = jetzt + 2.5 + math.random() * 4
			lampeZuckt(auge)
		end
	end
	if not St.an then return end
	for _, takt in taktet do takt(jetzt) end
end
function St.start() RunService.Heartbeat:Connect(St.bild) end

return St
