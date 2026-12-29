--!strict
-- Baukasten für die Effekte überall (Effekthalle.luau in der Lobby, Effektkampf.luau im Match): Funken, Glut, Dampf, Splitter, Lichtschein, Lichtsaum am
-- Bildrand und Töne. Alles kommt aus Vorräten und hat feste Obergrenzen, damit viele kleine Effekte zusammen nie nerven und nie ruckeln:
--   K.TOENE   so viele dieser Töne klingen höchstens gleichzeitig (Schleifen zählen mit)
--   K.GRENZE  so viele dieser Teilchen fliegen höchstens gleichzeitig (Niedrig, Mittel, Hoch)
-- Alle Töne hängen in der Gruppe „Effekte“: Der Regler im Menü gilt auch für sie.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Leistung = require(script.Parent.Leistung)
local Ton = require(script.Parent.Ton)
local Effekte = require(script.Parent.Effekte)
local B = Effekte.bausteine

local K = {}
K.TOENE = 8
K.SCHLEIFEN = 3
K.GRENZE = { 14, 80, 180 }
K.klingt = 0 -- so viele klingen gerade
K.schleifen = 0
K.fliegt = 0 -- so viele Teilchen sind gerade unterwegs
K.meistTon, K.meistTeilchen = 0, 0 -- Höchststände (für die Prüfungen)

local RAUCH, SPAN = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/SquareParticle.png"
local SCHEIN = "rbxasset://textures/particles/explosion01_implosion_main.dds"
local WEISS = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB

-- ---------- Wiederholsperren ----------
local frei: { [string]: number } = {}
-- true, wenn „was“ wieder dran ist; dann gilt die Sperre von neuem
function K.darf(was: string, sek: number): boolean
	local jetzt = os.clock()
	if jetzt < (frei[was] or 0) then return false end
	frei[was] = jetzt + sek
	return true
end
function K.streu(weit: number): number return 1 - weit + math.random() * 2 * weit end -- Tonhöhe: jedes Mal ein wenig anders

-- ---------- Töne ----------
local DAUER: { [string]: number } = { fx_grollen = 3.3, fx_tief = 4.7, fx_servo = 3.4, fx_metallFern = 3.4, fx_sog = 2.4, fx_rausch = 2, fx_knistern = 2, fx_stoss = 2.4, fx_kehrt = 1.7, fx_kraft = 2,
	fx_dampf = 1.5, fx_ping = 0.35, fx_kleid = 1.3, fx_zerfall = 1.6, fx_prasseln = 2.2, fx_graben = 2.4, fx_schwer = 2.4, fx_blech = 1.7, kisteWackeln = 1.2, aufgabe = 2 }
-- Wie Ton.ton, aber mit Obergrenze. ort nil = überall gleich laut (nur für Eigenes)
function K.ton(name: string, tempo: number?, laut: number?, ort: Vector3?, weit: number?): Sound?
	if K.klingt >= K.TOENE then return nil end
	local s = Ton.ton(name, tempo, laut, ort, weit)
	if not s then return nil end
	K.klingt += 1
	K.meistTon = math.max(K.meistTon, K.klingt)
	task.delay(DAUER[name] or 0.7, function() K.klingt -= 1 end)
	return s
end
-- Schleife an einem Teil. Gibt nil, solange die Aufnahme noch lädt oder genug andere laufen
function K.schleife(name: string, teil: Instance, laut: number, weit: number, tempo: number?): Sound?
	if K.schleifen >= K.SCHLEIFEN or K.klingt >= K.TOENE then return nil end
	local s = Ton.anTeil(name, teil, laut, weit, true, tempo)
	if not s then return nil end
	s.Destroying:Connect(function()
		K.schleifen -= 1
		K.klingt -= 1
	end)
	K.schleifen += 1
	K.klingt += 1
	K.meistTon = math.max(K.meistTon, K.klingt)
	return s
end

-- ---------- Teilchen ----------
local ort = B.reihum(12, function(): Part
	local p = B.teil("EffektOrt")
	p.Transparency = 1
	local fu = B.strahler(p, "FxFunken", SCHEIN, 0.55, 22, 34, B.zahl(0.34, 0.08), B.zahl(0, 0.2, 1), WEISS, 1)
	B.striche(fu, 1.5)
	fu.Drag = 1.5
	fu.Acceleration = Vector3.new(0, -46, 0)
	local gl = B.strahler(p, "FxGlut", SCHEIN, 1.5, 5, 22, B.zahl(0.2, 0.46, 0), B.zahl(0.4, 0, 1), WEISS, 1)
	gl.Drag = 0.6
	local da = B.strahler(p, "FxDampf", RAUCH, 1.3, 9, 13, B.zahl(0.6, 2.1, 3.3), B.zahl(0.3, 0.55, 1), WEISS, 0.15)
	da.Drag = 3.2
	da.RotSpeed = NumberRange.new(-50, 50)
	local sp = B.strahler(p, "FxSplitter", SPAN, 0.8, 16, 48, B.zahl(0.28, 0.14), B.zahl(0, 0, 1), WEISS, 0.3)
	sp.Acceleration = Vector3.new(0, -60, 0)
	sp.RotSpeed = NumberRange.new(-420, 420)
	p.Parent = B.ordner()
	return p
end, B.da)
local LEBEN = { FxFunken = 0.55, FxGlut = 1.5, FxDampf = 1.3, FxSplitter = 0.8 }

-- so viele davon passen noch unter die Grenze
local function passt(n: number): number
	local grenze = K.GRENZE[math.clamp(Leistung.stufe, 1, 3)]
	return math.clamp(B.menge(n), 0, math.max(0, grenze - K.fliegt))
end
local function sprueh(name: string, cf: CFrame, n0: number, farbe: ColorSequence, flaeche: number?)
	local n = passt(n0)
	if n <= 0 then return end
	local p = ort()
	local f = flaeche or 0.2
	p.Size = Vector3.new(f, 0.2, f)
	p.CFrame = cf
	local e = p:FindFirstChild(name) :: ParticleEmitter
	e.Color = farbe
	B.strahlen(e, n) -- zählt im Raketenkrieg auch zur gemeinsamen Grenze
	K.fliegt += n
	K.meistTeilchen = math.max(K.meistTeilchen, K.fliegt)
	task.delay((LEBEN :: any)[name], function() K.fliegt -= n end)
end
-- „oben“ der Quelle zeigt in die Flugrichtung
local function nach(pos: Vector3, richtung: Vector3?): CFrame
	local r = richtung
	if not r or r.Y > 0.99 then return CFrame.new(pos) end
	return CFrame.lookAt(pos, pos + r, if math.abs(r.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(-math.pi / 2, 0, 0)
end
-- Sprühende Funken, die hell anfangen und in ihrer Farbe verglühen
function K.funken(pos: Vector3, richtung: Vector3?, n: number, farbe: Color3?)
	local f = farbe or rgb(255, 140, 48)
	sprueh("FxFunken", nach(pos, richtung), n, ColorSequence.new(f:Lerp(WEISS, 0.7), f))
end
-- Glühende Punkte, die aus einer Fläche am Boden langsam aufsteigen (breit = Kantenlänge)
function K.glut(pos: Vector3, n: number, farbe: Color3, breit: number?)
	sprueh("FxGlut", CFrame.new(pos), n, ColorSequence.new(farbe:Lerp(WEISS, 0.35), farbe), breit or 4)
end
function K.dampf(pos: Vector3, richtung: Vector3?, n: number, farbe: Color3?)
	if Leistung.stufe <= 1 then return end
	sprueh("FxDampf", nach(pos, richtung), n, ColorSequence.new(farbe or rgb(206, 214, 226)))
end
function K.splitter(pos: Vector3, richtung: Vector3?, n: number, farbe: Color3)
	sprueh("FxSplitter", nach(pos, richtung), n, ColorSequence.new(farbe))
end
K.ring = Effekte.ring
-- Lichtsäule: wächst aus dem Boden, unten am hellsten, und wird wieder schmal (nur in der Lobby – im Match stünde sie vor einem Gegner)
local saeulen = B.reihum(4, function(): Part
	local p = B.teil("EffektSaeule")
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Name, b.Name = "Unten", "Oben"
	a.Parent, b.Parent = p, p
	local s = Instance.new("Beam")
	s.Name = "Saeule"
	s.Attachment0, s.Attachment1 = a, b
	s.FaceCamera = true
	s.Texture = SCHEIN
	s.TextureMode = Enum.TextureMode.Stretch
	s.TextureLength = 1
	s.TextureSpeed = 0
	s.LightEmission = 1
	s.LightInfluence = 0
	s.Segments = 1
	s.Transparency = NumberSequence.new(0.25)
	s.Width0, s.Width1 = 0, 0
	s.Enabled = false
	s.Parent = p
	p.Parent = B.ordner()
	return p
end, B.da)
function K.saeule(fuss: Vector3, farbe: Color3, breit: number, hoch: number, sek: number)
	if Leistung.stufe <= 1 then return end
	local p = saeulen()
	p.CFrame = CFrame.new(fuss);
	(p:FindFirstChild("Unten") :: Attachment).Position = Vector3.new(0, -hoch, 0); -- die helle Mitte des Bildes liegt so genau am Boden
	(p:FindFirstChild("Oben") :: Attachment).Position = Vector3.new(0, hoch, 0)
	local s = p:FindFirstChild("Saeule") :: Beam
	s.Color = ColorSequence.new(farbe)
	s.Width0, s.Width1 = breit * 0.3, breit * 0.3
	s.Enabled = true
	TweenService:Create(s, TweenInfo.new(sek * 0.3, Enum.EasingStyle.Quad), { Width0 = breit, Width1 = breit }):Play()
	task.delay(sek * 0.35, function()
		TweenService:Create(s, TweenInfo.new(sek * 0.6, Enum.EasingStyle.Sine), { Width0 = 0, Width1 = 0 }):Play()
	end)
	task.delay(sek, function() s.Enabled = false end)
end

-- ---------- Lichtschein ----------
-- Zwei eigene Lampen: Das Mündungsfeuer behält seine vier. Ein Schein schwillt weich an und ab, er blitzt nie
local lampe = B.reihum(2, function(): Part
	local p = B.teil("EffektLicht")
	p.Transparency = 1
	local l = Instance.new("PointLight")
	l.Name = "Licht"
	l.Shadows = false
	l.Brightness = 0
	l.Parent = p
	p.Parent = B.ordner()
	return p
end, B.da)
function K.licht(pos: Vector3, farbe: Color3, weit: number, hell: number, sek: number)
	if Leistung.stufe <= 1 then return end
	local p = lampe()
	p.Position = pos
	local l = p:FindFirstChild("Licht") :: PointLight
	l.Color, l.Range = farbe, weit
	l.Brightness = hell * 0.35
	TweenService:Create(l, TweenInfo.new(sek * 0.25, Enum.EasingStyle.Sine), { Brightness = hell }):Play()
	task.delay(sek * 0.27, function()
		TweenService:Create(l, TweenInfo.new(sek * 0.75, Enum.EasingStyle.Sine), { Brightness = 0 }):Play()
	end)
end

-- ---------- Lichtsaum am Bildrand ----------
-- Im Match schaut man durch die Augen des Roboters und sieht sich selbst nicht: Was ihm geschieht (wieder da, neue Kraft, Schild gebrochen), leuchtet
-- darum kurz links und rechts am Rand auf. Die Mitte bleibt immer frei, höchstens zweimal je Sekunde.
K.RAND_BREIT = 0.13
local saum: { Frame } = {}
local function saumBauen(): boolean
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	if not pg then return false end
	if saum[1] and saum[1]:IsDescendantOf(pg) then return true end
	local g = Instance.new("ScreenGui")
	g.AutoLocalize = false
	g.Name = "Effektsaum"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 1 -- unter allen Anzeigen
	for i = 0, 1 do
		local f = Instance.new("Frame")
		f.Name = "Saum"
		f.BorderSizePixel = 0
		f.Active = false
		f.BackgroundTransparency = 1
		f.AnchorPoint = Vector2.new(i, 0)
		f.Position = UDim2.fromScale(i, 0)
		f.Size = UDim2.fromScale(K.RAND_BREIT, 1)
		local v = Instance.new("UIGradient")
		v.Transparency = if i == 0 then B.zahl(0, 0.6, 1) else B.zahl(1, 0.6, 0)
		v.Parent = f
		f.Parent = g
		saum[i + 1] = f
	end
	g.Parent = pg
	return true
end
function K.saum(farbe: Color3, stark: number, sek: number)
	if not K.darf("saum", 0.5) or not saumBauen() then return end
	for _, f in saum do
		f.BackgroundColor3 = farbe
		f.BackgroundTransparency = 1 - math.clamp(stark, 0, 0.5)
		TweenService:Create(f, TweenInfo.new(sek, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	end
end

return K
