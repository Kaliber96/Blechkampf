--!strict
-- Alles rund um die Bildmitte: rundes Zielfernrohr, Trefferzeichen im Fadenkreuz, Windlinien beim Sprinten und Rutschen.
-- Nur Rahmen und Linien, keine Bilddateien; nichts davon nimmt Klicks an.
local Players = game:GetService("Players")
local Leistung = require(script.Parent.Leistung)

local Z = {}
local MITTE = Vector2.new(0.5, 0.5)
local SCHWARZ, WEISS = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local GELB, ROT = Color3.fromRGB(255, 150, 44), Color3.fromRGB(255, 70, 58)

local gui = Instance.new("ScreenGui")
gui.AutoLocalize = false
gui.Name = "Zielbild"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None -- den ganzen Bildschirm, auch neben der Aussparung: Seine Mitte ist die Mitte der Kamera
gui.DisplayOrder = 4 -- unter der Anzeige (5): Leben und Munition bleiben auch im Fernrohr lesbar
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function rahmen(name: string, groesse: UDim2, ort: UDim2, farbe: Color3, durch: number, ebene: number, eltern: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = MITTE
	f.Size = groesse
	f.Position = ort
	f.BackgroundColor3 = farbe
	f.BackgroundTransparency = durch
	f.BorderSizePixel = 0
	f.Active = false
	f.ZIndex = ebene
	f.Parent = eltern
	return f
end
local function rund(f: Instance)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
end
local function rand(f: Instance, farbe: Color3, dick: number, durch: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = farbe
	s.Thickness = dick
	s.Transparency = durch
	s.Parent = f
	return s
end
local VOLL, HALB = UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5)

-- ---------- Zielfernrohr ----------
-- Ein kreisrunder, durchsichtiger Rahmen mit sehr dickem schwarzem Rand: So bleibt nur das runde Fernrohrbild frei
local rohr = rahmen("Fernrohr", VOLL, HALB, SCHWARZ, 1, 1, gui)
rohr.Visible = false
local quadrat = rahmen("Bild", VOLL, HALB, SCHWARZ, 1, 1, rohr)
do
	local a = Instance.new("UIAspectRatioConstraint")
	a.AspectRatio = 1
	a.DominantAxis = Enum.DominantAxis.Height
	a.Parent = quadrat
end
for _, x in { 0, 1 } do -- die Seiten links und rechts vom quadratischen Bild
	local f = rahmen("Seite", UDim2.new(3, 0, 1, 0), UDim2.fromScale(x, 0.5), SCHWARZ, 0, 1, quadrat)
	f.AnchorPoint = Vector2.new(1 - x, 0.5)
end
local loch = rahmen("Loch", UDim2.fromScale(0.94, 0.94), HALB, SCHWARZ, 1, 2, quadrat)
rund(loch)
local maske = rand(loch, SCHWARZ, 400, 0)
for i = 1, 4 do -- weicher Schatten am Rand des Glases
	local f = rahmen("Schatten", UDim2.fromScale(0.94 - i * 0.022, 0.94 - i * 0.022), HALB, SCHWARZ, 1, 2, quadrat)
	rund(f)
	rand(f, SCHWARZ, 8, 0.35 + i * 0.13)
end
local glanz = rahmen("Glasrand", UDim2.fromScale(0.925, 0.925), HALB, SCHWARZ, 1, 3, quadrat)
rund(glanz)
rand(glanz, Color3.fromRGB(120, 170, 220), 2, 0.6)
-- Fadenkreuz: dicke Balken außen, feine Linien innen, Marken für die Entfernung, roter Leuchtpunkt in der Mitte
local strichplatte = rahmen("Strichplatte", VOLL, HALB, SCHWARZ, 1, 4, quadrat)
for _, v in { { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } } do
	local senk = v[1] == 0
	local function stueck(ab: number, bis: number, dick: number)
		local m, l = (ab + bis) / 2, bis - ab
		rahmen("Linie", if senk then UDim2.new(0, dick, l, 0) else UDim2.new(l, 0, 0, dick), UDim2.fromScale(0.5 + v[1] * m, 0.5 + v[2] * m), SCHWARZ, 0, 4, strichplatte)
	end
	stueck(0.2, 0.46, 5)
	stueck(0.012, 0.2, 2)
	for k = 1, 4 do
		local d = k * 0.04
		local lang = if k % 2 == 0 then 0.022 else 0.013
		rahmen("Teilstrich", if senk then UDim2.new(lang, 0, 0, 2) else UDim2.new(0, 2, lang, 0), UDim2.fromScale(0.5 + v[1] * d, 0.5 + v[2] * d), SCHWARZ, 0, 4, strichplatte)
	end
end
local punkt = rahmen("Punkt", UDim2.fromOffset(4, 4), HALB, ROT, 0, 5, strichplatte)
rund(punkt)

local rohrAn, rohrSeit = false, 0
local schubX, schubY = 0, 0
local blickVor: CFrame? = nil
Z.fernrohrRahmen = rohr
-- Jedes Bild. blick: Kamera ohne Rückstoß – das Rohr zieht beim Umsehen leicht nach (das Fadenkreuz bleibt genau in der Mitte: dorthin geht die Kugel)
function Z.fernrohr(an: boolean, dt: number, blick: CFrame)
	if an ~= rohrAn then
		rohrAn = an
		rohrSeit = os.clock()
		rohr.Visible = an
		blickVor = nil
		schubX, schubY = 0, 0
		local cam = workspace.CurrentCamera
		local vp: any = cam and cam.ViewportSize
		maske.Thickness = if vp then math.ceil(vp.Y * 0.5) else 400 -- reicht auch beim kleinsten Bild (Anlegen) bis in die Ecken
	end
	if not an then return end
	local v = blickVor
	if v then
		local r = blick.LookVector
		local f = math.min(1, dt * 9)
		schubX += (math.clamp(r:Dot(v.RightVector) / math.max(dt, 0.004) * -0.02, -0.03, 0.03) - schubX) * f
		schubY += (math.clamp(r:Dot(v.UpVector) / math.max(dt, 0.004) * 0.02, -0.03, 0.03) - schubY) * f
	end
	blickVor = blick
	-- Beim Anlegen geht das Bild kurz auf
	local auf = math.clamp((os.clock() - rohrSeit) / 0.14, 0, 1)
	local g = 0.62 + 0.32 * (1 - (1 - auf) * (1 - auf))
	loch.Size = UDim2.fromScale(g, g)
	loch.Position = UDim2.fromScale(0.5 + schubX, 0.5 + schubY)
	glanz.Position = loch.Position
end

-- ---------- Trefferzeichen ----------
-- Vier Klingen springen nach außen: weiß = Treffer; orange mit vier Splittern dahinter = Kopf; rot, größer, mit Ring und Splittern in alle acht
-- Richtungen = zerstört. Die Mitte bleibt frei, und die drei sind auch ohne Farbe zu unterscheiden
local zeichen = rahmen("Trefferzeichen", UDim2.fromOffset(80, 80), HALB, WEISS, 1, 6, gui)
local balken: { Frame }, splitter: { Frame }, raender: { UIStroke } = {}, {}, {}
for i, w in { 45, -45, -135, 135 } do -- jede zeigt nach außen
	local b = rahmen("Strich", UDim2.fromOffset(14, 3), HALB, WEISS, 1, 6, zeichen)
	b.Rotation = w
	raender[i] = rand(b, SCHWARZ, 1, 1)
	raender[i].Name = "Rand"
	balken[i] = b
	-- innen läuft sie wie ein Messer schräg zu, links und rechts gespiegelt
	pcall(function()
		local c: any = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 0)
		c[if i % 2 == 1 then "TopLeftRadius" else "BottomLeftRadius"] = UDim.new(1, 0)
		c.Parent = b
	end)
	splitter[i] = rahmen("Splitter", UDim2.fromOffset(6, 3), HALB, WEISS, 1, 6, zeichen)
end
local ECKEN = { { 1, 1 }, { 1, -1 }, { -1, -1 }, { -1, 1 } }
local ACHSEN = { { 1, 0 }, { 0, -1 }, { -1, 0 }, { 0, 1 } }
local ring = rahmen("Ring", UDim2.fromOffset(30, 30), HALB, WEISS, 1, 6, zeichen)
rund(ring)
local ringRand = rand(ring, ROT, 3, 1)
local zAb, zDauer, zKraft, zTot, zSplitter = -9, 0.2, 1, false, false
Z.zeichenArt = "" -- zuletzt gezeigt: "treffer" | "kopf" | "tot" (für die Prüfungen)
function Z.treffer(kopf: boolean, tot: boolean)
	local jetzt = os.clock()
	if not tot and zTot and jetzt - zAb < 0.25 then return end -- das Abschusszeichen nicht gleich wieder überdecken
	zAb, zTot = jetzt, tot
	zDauer = if tot then 0.5 elseif kopf then 0.28 else 0.2
	zKraft = if tot then 1.75 elseif kopf then 1.35 else 1.1
	Z.zeichenArt = if tot then "tot" elseif kopf then "kopf" else "treffer"
	local farbe = if tot then ROT elseif kopf then GELB else WEISS
	zSplitter = tot or kopf
	for i, b in balken do
		b.BackgroundColor3 = farbe
		b.Size = UDim2.fromOffset(14 * zKraft, 4.5 * math.min(zKraft, 1.3))
		local s = splitter[i]
		if zSplitter then
			s.BackgroundColor3 = if tot and kopf then GELB else farbe
			s.Rotation = b.Rotation + (if tot then -45 else 0)
			s.Size = if tot then UDim2.fromOffset(10, 3) else UDim2.fromOffset(5, 5)
		else
			s.BackgroundTransparency = 1
		end
	end
	ringRand.Color = if kopf then GELB else ROT
end

-- ---------- Windlinien ----------
type Linie = { f: Frame, ab: number, dauer: number, w: number, r: number }
local wind: { Linie } = {}
for i = 1, 12 do
	local f = rahmen("Wind", UDim2.fromOffset(60, 2), HALB, WEISS, 1, 1, gui)
	f.Visible = false
	wind[i] = { f = f, ab = -9, dauer = 0.25, w = 0, r = 0 }
end
local windAn, windNr, windAb = false, 0, 0

-- Jedes Bild. tempo: 0 = keine Windlinien, 1 = Sprint, darüber = Rutschen
function Z.bild(tempo: number)
	local jetzt = os.clock()
	-- Trefferzeichen
	local p = (jetzt - zAb) / zDauer
	if p < 1 then
		local raus = 1 - (1 - math.min(1, p * 2.2)) ^ 2
		local d = (9 + 7 * raus) * zKraft
		local durch = math.max(0, p * 1.6 - 0.6)
		for i, b in balken do
			b.Position = UDim2.new(0.5, ECKEN[i][1] * d, 0.5, ECKEN[i][2] * d)
			b.BackgroundTransparency = durch
			raender[i].Transparency = 0.4 + 0.6 * p
		end
		if zSplitter then
			local wo = if zTot then ACHSEN else ECKEN
			local w = if zTot then 20 + 26 * raus else d + 11 -- beim Abschuss fliegen sie weiter hinaus
			for i, s in splitter do
				s.Position = UDim2.new(0.5, wo[i][1] * w, 0.5, wo[i][2] * w)
				s.BackgroundTransparency = durch
			end
		end
		if zTot then
			local g = 26 + 52 * raus
			ring.Size = UDim2.fromOffset(g, g)
			ringRand.Transparency = 0.15 + 0.85 * p
		end
	elseif zAb > 0 then
		zAb = -9
		zTot = false
		for i, b in balken do
			b.BackgroundTransparency, splitter[i].BackgroundTransparency = 1, 1
			raender[i].Transparency = 1
		end
		ringRand.Transparency = 1
	end
	-- Windlinien: am Bildrand, laufen nach außen; auf „Niedrig“ aus
	local soll = tempo > 0 and Leistung.stufe >= 2
	if soll and jetzt >= windAb then
		windAb = jetzt + 0.05 / math.max(0.6, tempo)
		windNr = windNr % #wind + 1
		local l = wind[windNr]
		l.ab, l.dauer = jetzt, 0.2 + math.random() * 0.12
		l.w, l.r = math.random() * math.pi * 2, 0.44 + math.random() * 0.12
		l.f.Rotation = math.deg(l.w)
		l.f.Visible = true
		windAn = true
	end
	if windAn then
		local lebt = false
		local cam = workspace.CurrentCamera
		local vp: any = cam and cam.ViewportSize
		local h = if vp then vp.Y else 720
		for _, l in wind do
			if l.f.Visible then
				local q = (jetzt - l.ab) / l.dauer
				if q >= 1 then
					l.f.Visible = false
				else
					lebt = true
					local r = (l.r + q * 0.2) * h
					l.f.Position = UDim2.new(0.5, math.cos(l.w) * r * 1.35, 0.5, math.sin(l.w) * r)
					l.f.Size = UDim2.fromOffset(h * (0.05 + 0.09 * q), 2)
					l.f.BackgroundTransparency = 1 - 0.3 * math.sin(q * math.pi)
				end
			end
		end
		windAn = lebt
	end
end

return Z
