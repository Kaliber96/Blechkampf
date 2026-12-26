--!strict
-- Lobby-Feuerwerk: Jemand hat eines gezündet (Laden.luau, Ladenstand.luau), alle in der Lobby sehen es. Rund zehn Sekunden: Eine Rakete steigt neben
-- dem Spieler auf, dann füllen drei Salven den Himmel über der Halle, zum Schluss ein großes Finale mit goldenen Weiden.
-- Alles nur Bild und Ton: kein Lichtblitz in der Welt, höchstens eines zugleich, und wer im Match ist, sieht und hört nichts davon.
-- Sparsam: ein fester Vorrat aus RAKETEN und STERNE, die Funken kommen aus ParticleEmitter:Emit (Mittel gut die Hälfte, Niedrig ein Viertel).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Netz = require(RS.Shared.Netz)
local Verkauf = require(RS.Shared.Verkauf)
local Leistung = require(script.Parent.Leistung)
local GestenLeiste = require(script.Parent.GestenLeiste)
local Ton = require(script.Parent.Ton)

local F = {}
F.DAUER = 10.9 -- so lange läuft es, bis der letzte Funke verglüht ist
F.RAKETEN, F.STERNE = 6, 12
F.FUNKEN = { 22, 46, 90 } -- so viele Funken hat ein Stern höchstens auf Niedrig, Mittel, Hoch
F.HELL = 0.45 -- Sekunden, die zwischen zwei hellen Scheinen mindestens liegen (nie ein Dauerblitzen)
F.TOENE = { "fw_steigen", "fw_knall", "fw_bass", "fw_fern", "fw_prasseln" }
local HALLE = Vector3.new(4000, 0, 0) -- wie L.MITTE in Lobby.luau
local V, rgb = Vector3.new, Color3.fromRGB
local SCHEIN = "rbxasset://textures/particles/explosion01_implosion_main.dds" -- weicher runder Fleck (wie Effekte.luau)
local FUNKEL = "rbxasset://textures/particles/sparkles_main.dds"

local GOLD, ROT, BLAU, GRUEN, LILA, WEISS = rgb(255, 196, 84), rgb(255, 78, 66), rgb(88, 176, 255), rgb(110, 240, 150), rgb(206, 120, 255), rgb(255, 244, 220)
-- t = wann er platzt; form: kugel rund, ring flach, weide lange Goldfäden, die herabsinken, doppel zwei Schalen in zwei Farben
export type Schuss = { t: number, ort: Vector3, form: string, a: Color3, b: Color3, gross: number, steigt: number }

-- Ablauf eines Feuerwerks. Fester Zufall aus saat: Alle sehen dieselben Sterne zur selben Zeit. Orte vom Boden der Halle aus.
-- blick = Winkel von der Mitte zu der Stelle am Hallenrand, auf die der Zuschauer schaut: Zwei von drei Sternen platzen in diesem Teil des
-- Himmels, der Rest rundherum
function F.plan(saat: number, blick: number?): { Schuss }
	local n = saat % 997
	local function r(): number
		n += 1
		local x = math.sin(n * 127.1) * 43758.5453
		return x - math.floor(x)
	end
	-- Alles platzt vor den Hochhäusern (sie stehen gleich hinter der Wand und würden es verdecken): am Rand rundherum tief über der Mauer,
	-- da sieht man es quer durch die Halle, ohne nach oben zu schauen; dazwischen hoch über der Mitte
	local function innen(): Vector3
		local w, d = r() * 2 * math.pi, 6 + 16 * r()
		return V(math.cos(w) * d, 50 + 8 * r(), math.sin(w) * d)
	end
	local function aussen(w: number): Vector3
		local d = 44 + 14 * r()
		return V(math.cos(w) * d, 48 + 11 * r(), math.sin(w) * d)
	end
	local l: { Schuss } = {}
	local function schuss(t: number, ort: Vector3, form: string, a: Color3, b: Color3, gross: number)
		table.insert(l, { t = t, ort = ort, form = form, a = a, b = b, gross = gross, steigt = 0.9 })
	end
	schuss(1, V(0, 50, 0), "doppel", GOLD, ROT, 1.2) -- die erste, vom Spieler aus
	local FARBEN = { { BLAU, WEISS }, { ROT, GOLD }, { GRUEN, WEISS }, { LILA, BLAU }, { GOLD, ROT }, { WEISS, LILA } }
	local FORMEN = { "kugel", "ring", "doppel", "kugel", "weide", "doppel" }
	local drehung = r() * 2 * math.pi
	-- Winkel des Sterns nr: Zufall, aber zwei von drei im Blickfeld (rund 50 Grad nach jeder Seite) und nie zwei nacheinander an derselben Stelle
	local function seite(nr: number): number
		if not blick or nr % 3 == 0 then return drehung + nr * 2.4 end
		return blick + (if nr % 2 == 0 then 1 else -1) * (0.12 + 0.75 * r())
	end
	-- drei Salven, jede etwas dichter
	local wo = 0
	for salve, zeiten in { { 2.3, 2.75, 3.2 }, { 4.1, 4.45, 4.8, 5.15 }, { 5.9, 6.2, 6.5, 6.8 } } do
		for i, t in zeiten do
			wo += 1
			local f = FARBEN[(wo + salve) % #FARBEN + 1]
			schuss(t, if i % 4 == 2 then innen() else aussen(seite(wo)), FORMEN[wo % #FORMEN + 1], f[1], f[2], 1.3 + 0.3 * r())
		end
	end
	-- Finale: rundherum Weiden aus Gold, in der Mitte der größte Stern
	for i = 1, 5 do schuss(7.3 + i * 0.18, aussen(if blick then blick + (i - 3) * 0.42 else drehung + i * 2 * math.pi / 5), if i % 2 == 0 then "kugel" else "weide", if i % 2 == 0 then ROT else GOLD, GOLD, 1.5) end
	schuss(8.5, V(0, 56, 0), "doppel", GOLD, WEISS, 1.7)
	return l
end

local function ordner(): Instance return workspace:FindFirstChild("Effekte") or workspace end
local function folge(...: number): NumberSequence
	local l, w = {}, { ... }
	for i, x in w do l[i] = NumberSequenceKeypoint.new((i - 1) / (#w - 1), x) end
	return NumberSequence.new(l)
end
local function anker(name: string, gross: number): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Transparency = 1
	p.Size = V(gross, gross, gross)
	p.CFrame = CFrame.new(HALLE + V(0, 60, 0))
	return p
end
local function strahler(p: Part, name: string, bild: string): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Enabled = false
	e.Rate = 0
	e.Texture = bild
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Parent = p
	return e
end

type Rakete = { p: Part, schweif: ParticleEmitter }
-- p = kleiner Anker für die Schalen, um = großer für alles, was überall dazwischen glitzert
type Stern = { p: Part, um: Part, schale: ParticleEmitter, kern: ParticleEmitter, glut: ParticleEmitter, schein: ParticleEmitter }
local raketen: { Rakete }, sterne: { Stern } = {}, {}
local function rakete(nr: number): Rakete
	local x = raketen[nr]
	if x and x.p.Parent then return x end
	local p = anker("FwRakete", 1)
	p.Size = V(0.4, 1.6, 0.4)
	p.Material = Enum.Material.Neon
	p.Color = WEISS
	local s = strahler(p, "Schweif", SCHEIN)
	s.Lifetime = NumberRange.new(0.35, 0.7)
	s.Speed = NumberRange.new(2, 7)
	s.EmissionDirection = Enum.NormalId.Bottom
	s.SpreadAngle = Vector2.new(9, 9)
	s.Size = folge(1.5, 0.7, 0)
	s.Transparency = folge(0.1, 0.4, 1)
	s.Color = ColorSequence.new(rgb(255, 236, 190), rgb(255, 140, 50))
	p.Parent = ordner()
	x = { p = p, schweif = s }
	raketen[nr] = x
	return x
end
local function stern(nr: number): Stern
	local x = sterne[nr]
	if x and x.p.Parent and x.um.Parent then return x end
	local p, um = anker("FwStern", 1), anker("FwGlitzern", 20)
	local schale, kern = strahler(p, "Schale", SCHEIN), strahler(p, "Kern", SCHEIN)
	for _, e in { schale, kern } do
		e.Orientation = Enum.ParticleOrientation.VelocityParallel -- kurze Striche in Flugrichtung
		e.Squash = folge(1.1, 0.5, 0)
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	end
	local glut = strahler(um, "Glitzern", FUNKEL)
	glut.Shape = Enum.ParticleEmitterShape.Sphere
	glut.Lifetime = NumberRange.new(0.5, 1.1)
	glut.Speed = NumberRange.new(0, 3)
	glut.Acceleration = V(0, -5, 0)
	glut.Size = folge(0, 1.5, 0)
	glut.Transparency = folge(0.1, 0.1, 0.6)
	glut.RotSpeed = NumberRange.new(-60, 60)
	glut.Color = ColorSequence.new(WEISS, GOLD)
	local s = strahler(p, "Schein", SCHEIN)
	s.Lifetime = NumberRange.new(0.7)
	s.Speed = NumberRange.new(0)
	s.Transparency = folge(1, 0.62, 0.86, 1) -- blendet weich ein, kein harter Blitz
	p.Parent = ordner()
	um.Parent = ordner()
	x = { p = p, um = um, schale = schale, kern = kern, glut = glut, schein = s }
	sterne[nr] = x
	return x
end

-- Funken eines Sterns auf dieser Grafik-Stufe
function F.funken(gross: number): number
	return math.floor(F.FUNKEN[Leistung.stufe] * math.min(1, gross / 1.6) * (if Leistung.stufe >= 3 then Leistung.je(1, 0.85, 0.7, 0.6) else 1) + 0.5)
end
local function einstellen(e: ParticleEmitter, form: string, farbe: Color3, weite: number)
	local weide = form == "weide"
	e.Shape = if form == "ring" then Enum.ParticleEmitterShape.Cylinder else Enum.ParticleEmitterShape.Sphere
	local bremse = if weide then 1.5 else 2.4
	local tempo = weite * bremse
	e.Drag = bremse
	e.Speed = NumberRange.new(tempo * (if weide then 0.55 else 0.92), tempo)
	e.Acceleration = V(0, if weide then -13 else -7, 0)
	e.Lifetime = if weide then NumberRange.new(1.7, 2.3) else NumberRange.new(1.2, 1.8)
	e.Size = folge(2.9, 2.3, 1.3, 0)
	e.Transparency = folge(0, 0, 0.25, 1)
	e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, farbe:Lerp(WEISS, 0.55)), ColorSequenceKeypoint.new(0.25, farbe), ColorSequenceKeypoint.new(1, farbe:Lerp(rgb(90, 30, 20), 0.5)) })
end

-- ---------- Ablauf ----------
type Lauf = {
	ab: number, plan: { Schuss }, start: Vector3, los: { [number]: boolean }, platzt: { [number]: boolean },
	sternNr: number, schein: number, prasselt: { { t: number, nr: number, x: Stern, zahl: number } }, geprueft: number, blass: number,
}
local lauf: Lauf? = nil
F.gezeigt = 0 -- wie viele Feuerwerke liefen hier schon (für die Prüfungen)
F.melden = nil :: ((string, boolean?) -> ())? -- Gui.meldung, sagt den anderen, von wem es kommt
function F.laeuft(): boolean return lauf ~= nil end

-- Die acht Dachträger der Halle liegen quer vor dem Himmel. Solange es knallt, sind sie auf diesem Bildschirm fast durchsichtig
F.TRAEGER = 0.82
local traeger: { BasePart } = {}
local function traegerBlass(k: number)
	if k > 0 and #traeger == 0 then
		local lobby = workspace:FindFirstChild("Lobby")
		for _, p in if lobby then lobby:GetDescendants() else {} do
			if p.Name == "Traeger" and p:IsA("BasePart") then table.insert(traeger, p) end
		end
	end
	for _, p in traeger do p.LocalTransparencyModifier = k * F.TRAEGER end
	if k <= 0 then table.clear(traeger) end
end
function F.aus()
	lauf = nil
	traegerBlass(0)
	for _, x in raketen do
		x.p.Transparency = 1
		x.schweif.Enabled = false
		x.schweif.Rate = 0
		x.schweif:Clear()
	end
	for _, x in sterne do
		for _, e in { x.schale, x.kern, x.glut, x.schein } do e:Clear() end
	end
end

-- Wohin schaut der Zuschauer? Winkel der Stelle am Rand der Halle, 58 Studs von der Mitte
function F.blickwinkel(): number?
	local cam = workspace.CurrentCamera
	if not cam then return nil end
	local p, d = cam.CFrame.Position - HALLE, cam.CFrame.LookVector
	local lang = math.sqrt(d.X * d.X + d.Z * d.Z)
	if lang < 0.05 or p.X * p.X + p.Z * p.Z > 57 * 57 then
		return if lang < 0.05 then nil else math.atan2(d.Z, d.X)
	end
	local x, z = d.X / lang, d.Z / lang
	local b = p.X * x + p.Z * z
	local s = -b + math.sqrt(b * b - (p.X * p.X + p.Z * p.Z) + 58 * 58)
	return math.atan2(p.Z + z * s, p.X + x * s)
end

-- Ein Feuerwerk beginnen. u = UserId des Spielers, der es gezündet hat. false = nicht hier (Match) oder es läuft schon eines
function F.los(u: any): boolean
	if lauf or not GestenLeiste.inLobby() then return false end
	local sp = if type(u) == "number" then Players:GetPlayerByUserId(u) else nil
	local figur = sp and sp.Character
	local w = figur and figur.PrimaryPart
	local start = HALLE + V(0, 4, 0)
	if w and (w.Position - HALLE).Magnitude < 90 then start = w.Position + V(0, 3, 0) end
	task.spawn(Ton.nameVorladen, F.TOENE)
	F.gezeigt += 1
	if sp and sp ~= Players.LocalPlayer and F.melden then F.melden(sp.DisplayName .. " zündet ein Feuerwerk!", true) end
	lauf = { ab = os.clock(), plan = F.plan(if type(u) == "number" then u else 1, F.blickwinkel()), start = start, los = {}, platzt = {}, sternNr = 0, schein = -9, prasselt = {}, geprueft = 0, blass = -1 }
	return true
end

local function platzen(l: Lauf, nr: number, s: Schuss, t: number)
	l.sternNr = l.sternNr % F.STERNE + 1
	local x = stern(l.sternNr)
	local ort = HALLE + s.ort
	-- Ringe liegen schräg, sonst sähe man sie von unten nur als Strich oder Kreis
	x.p.CFrame = CFrame.new(ort) * CFrame.Angles(0.5 * math.sin(s.t * 7), s.t * 3, 0.5 * math.cos(s.t * 5))
	x.um.CFrame = CFrame.new(ort + V(0, -3, 0)) -- glitzert dort, wo die Funken bald sind
	local weite = 19 * s.gross
	local zahl = F.funken(s.gross)
	einstellen(x.schale, s.form, s.a, weite)
	if s.form == "doppel" then
		einstellen(x.kern, "kugel", s.b, weite * 0.52)
		x.schale:Emit(math.ceil(zahl * 0.62))
		x.kern:Emit(math.floor(zahl * 0.38))
	else
		x.schale:Emit(zahl)
	end
	if t - l.schein >= F.HELL then
		l.schein = t
		x.schein.Size = folge(weite * 0.7, weite * 1.7, weite * 2)
		x.schein.Color = ColorSequence.new(s.a:Lerp(s.b, 0.3))
		x.schein:Emit(1)
	end
	-- Ton in Schichten: Knall und Bass sofort, dann prasselt es, dazwischen der Nachhall aus der Ferne
	Ton.ton("fw_knall", 1.12 - 0.22 * s.gross + 0.08 * math.sin(s.t * 9), 0.5, ort, 460)
	if s.gross > 1.05 then Ton.ton("fw_bass", 1, 0.5, ort, 460) end
	table.insert(l.prasselt, { t = t + 0.5, nr = nr, x = x, zahl = math.ceil(zahl * (if s.form == "weide" then 0.35 else 0.22)) })
end

function F.bild()
	local l = lauf
	if not l then return end
	local t = os.clock() - l.ab
	if t >= F.DAUER then return F.aus() end
	-- weich aus- und wieder einblenden, sonst wird nichts mehr gestellt
	local blass = math.clamp(math.min(t / 0.6, (F.DAUER - t) / 0.8), 0, 1)
	if blass ~= l.blass then
		l.blass = blass
		traegerBlass(math.max(blass, 0.01))
	end
	-- Beginnt das Match, ist es sofort vorbei
	if t - l.geprueft >= 0.2 then
		l.geprueft = t
		if not GestenLeiste.inLobby() then return F.aus() end
	end
	for i, s in l.plan do
		if l.platzt[i] then continue end
		local u = 1 + (t - s.t) / s.steigt -- 0 Start, 1 platzt
		if u < 0 then continue end
		local x = rakete((i - 1) % F.RAKETEN + 1)
		if u < 1 then
			if not l.los[i] then
				l.los[i] = true
				x.p.Transparency = 0
				x.schweif.Rate = if Leistung.stufe >= 3 then 60 elseif Leistung.stufe == 2 then 34 else 16
				x.schweif.Enabled = true
				Ton.ton("fw_steigen", 0.95 + 0.1 * math.sin(i * 5), 0.35, if i == 1 then l.start else HALLE + s.ort * V(1, 0.6, 1), 330)
			end
			local von = if i == 1 then l.start else HALLE + V(s.ort.X * 1.02, 20, s.ort.Z * 1.02)
			x.p.CFrame = CFrame.new(von:Lerp(HALLE + s.ort, math.sin(u * math.pi / 2)) + V(math.sin(u * 9 + i) * 0.5, 0, math.cos(u * 8 + i) * 0.5))
		else
			l.platzt[i] = true
			x.p.Transparency = 1
			x.schweif.Enabled = false
			x.schweif.Rate = 0
			if u < 1.6 then platzen(l, i, s, t) end -- nach einem langen Hänger nicht alles auf einmal nachholen
		end
	end
	for i = #l.prasselt, 1, -1 do
		local x = l.prasselt[i]
		if t >= x.t then
			x.x.glut:Emit(x.zahl)
			-- abwechselnd, sonst würde es ein Rauschen
			if x.nr % 2 == 1 then Ton.ton("fw_prasseln", 1, 0.3, x.x.p.Position, 380) else Ton.ton("fw_fern", 0.8, 0.3, x.x.p.Position, 460) end
			table.remove(l.prasselt, i)
		end
	end
end

function F.start(melden: ((string, boolean?) -> ())?)
	F.melden = melden
	RunService.RenderStepped:Connect(F.bild)
	Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any)
		if art == "feuerwerk" and type(e) == "table" then F.los(e.u) end
	end)
	-- Töne erst holen, wenn der Artikel überhaupt eingeschaltet ist, und nicht mitten im Laden der Lobby
	if Verkauf.an("feuerwerk") then
		task.delay(25, function() Ton.nameVorladen(F.TOENE) end)
	end
end

return F
