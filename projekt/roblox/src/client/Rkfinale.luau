--!strict
-- Raketenkrieg: das Ende einer Basis. Ein Kern fällt, und alle sehen zu (beide Teams). Der Ablauf in Sekunden (RF.HAUPT = der große Schlag):
--   0,0    Sirene; der Reaktor geht durch: Ein heller Ton steigt an, Stahl ächzt, aus Wänden und Boden brechen Risse aus Licht und werden immer heller
--   0,35   eine Kette von Explosionen wandert von außen auf den Kern zu, ein Bauwerk nach dem anderen bricht auseinander (Basenbild.luau)
--   1,4    einen Augenblick wird es still: Funken werden hineingesogen
--   1,75   der große Schlag: kurzer warmer Blitz, Feuerball, Druckwelle aus Staub über den Boden, Trümmer, dann Pilz und Rauchsäule
--   2,6    drei Nachzünder in den Trümmern, dazu regnen Glut und Asche; es brennt noch, wenn die Siegerehrung beginnt
-- Alle gegen alle (weiter = true): Das Match läuft weiter, darum die kurze Fassung: ohne Ascheregen, ohne Farbschleier, der Schlag kommt nach 0,7 s.
-- Nur Bild und Ton. Wann ein Kern fällt und wann das Match zu Ende ist, entscheidet der Server (server/Raketen.luau, RK.NACHSPIEL).
-- Alles läuft über eine Liste mit Zeiten, nicht über lose Timer: Geht die Karte weg, ist sofort alles vorbei (RF.alleWeg).
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Lighting = game:GetService("Lighting")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Leistung = require(script.Parent.Leistung)
local Effekte = require(script.Parent.Effekte)
local Ton = require(script.Parent.Ton)
local Knallbild = require(script.Parent.Knallbild)
local Knallton = require(script.Parent.Knallton)
local Rkknall = require(script.Parent.Rkknall)
local W = Effekte.bausteine

local RF = {}
RF.HAUPT, RF.HAUPT_KURZ = 1.75, 0.7 -- so viele Sekunden nach dem letzten Treffer kommt der große Schlag
RF.KETTE = { 0.35, 1.42 } -- in dieser Zeit fallen die Bauwerke der Seite, von außen nach innen
RF.KETTE_KURZ = { 0.08, 0.58 }
RF.NACH = { 0.85, 1.55, 2.3 } -- Nachzünder, gezählt ab dem großen Schlag
RF.DAUER, RF.DAUER_KURZ = 7.6, 4 -- danach ist das Letzte verglüht
RF.RISSE = { 3, 8, 14 } -- so viele Risse (Niedrig, Mittel, Hoch); jeder hat drei Stücke
RF.VOLL = { 2, 5, 7 } -- so viele ganze Explosionen hat die Kette; die übrigen Bauwerke bersten nur mit Staub und Funken
RF.SPAREN = 0.4 -- so viel ihrer Teilchen dürfen die Kette und alles andere bis zum großen Schlag benutzen: Er soll nicht verhungern
RF.beiFall = nil :: ((Vector3) -> ())? -- Basenbild.luau: Dieses Bauwerk bricht jetzt auseinander

type Ort = { pos: Vector3, ab: number, echt: boolean, steht: boolean } -- steht: bis das Finale es umwirft (nicht nach der Uhr: Sonst räumte Basenbild es ein Bild zu früh weg, ganz ohne Trümmer)
type Schritt = { t: number, tun: () -> () }
type Fall = { pos: Vector3, ab: number, kurz: boolean, haupt: number, orte: { Ort }, plan: { Schritt }, nr: number, risse: { Part }, wolke: Part?, sirene: Sound?, ruhig: boolean, steht: boolean }
RF.faelle = {} :: { Fall }
RF.nachricht = {} :: { Ort } -- Bauwerke, die mit dem Kern fallen: Der Server nennt sie kurz vor ihm
local hilfe: any = nil -- { pilz, fontaene, stoss } aus Raketenbild.luau

local rgb = Color3.fromRGB
local RISS_KALT, RISS_HEISS = rgb(214, 74, 24), rgb(255, 226, 168)
local STAUB, BETON = rgb(178, 164, 144), rgb(150, 146, 138)
local TRUEMMER = { rgb(70, 76, 90), rgb(118, 116, 112), rgb(52, 50, 54), rgb(134, 142, 156), rgb(96, 88, 80) }
local function stufe(): number return math.clamp(Leistung.stufe, 1, 3) end
local function weg(pos: Vector3): number
	local cam = workspace.CurrentCamera
	return if cam then (cam.CFrame.Position - pos).Magnitude else 999
end

-- ---------- Risse aus Licht ----------
-- Je drei dünne Leuchtstreifen im Zickzack: abwechselnd an den Ecktürmen des Kerns empor und über den Boden davon. Sie liegen dicht auf der Fläche
local streifen: { Part } = {}
local function streifenTeil(nr: number): Part
	local p = streifen[nr]
	if not p or not p.Parent then
		p = W.teil("Lichtriss", nil, Enum.Material.Neon)
		p.Parent = W.ordner()
		streifen[nr] = p
	end
	return p
end
local function zickzack(liste: { Part }, lage: CFrame, lang: number, dick: number)
	-- lage: Anfang; nach oben (Y) wächst der Riss, Z zeigt aus der Fläche heraus
	local p0 = lage
	for k = 1, 3 do
		local l = lang * (0.44 - 0.08 * k) * (0.85 + math.random() * 0.3)
		local w = (if k % 2 == 0 then -1 else 1) * (0.28 + math.random() * 0.4)
		local p = streifenTeil(#liste + 1)
		p.Size = Vector3.new(dick * (1.15 - 0.27 * k), l, 0.1)
		p.CFrame = p0 * CFrame.Angles(0, 0, w) * CFrame.new(0, l / 2, 0)
		p.Color = RISS_KALT
		p.Transparency = 1
		table.insert(liste, p)
		p0 = p0 * CFrame.Angles(0, 0, w) * CFrame.new(0, l * 0.97, 0) * CFrame.Angles(0, 0, -w)
	end
end
local function risseBauen(f: Fall)
	local n = RF.RISSE[stufe()]
	for _, a in RF.faelle do if a ~= f and #a.risse > 0 then return end end -- die Streifen gibt es nur einmal
	for i = 0, n - 1 do
		if i % 2 == 0 then
			-- an einem der vier Ecktürme, 6,9 Studs von der Mitte
			local seite, ecke = math.floor(i / 2) % 4, if math.floor(i / 8) % 2 == 0 then 1 else -1
			zickzack(f.risse, CFrame.new(f.pos) * CFrame.Angles(0, seite * math.pi / 2, 0) * CFrame.new(ecke * (4.2 + math.random() * 2), 1 + math.random() * 1.5, 6.94), 7 + math.random() * 3, 0.34)
		else
			-- über den Beton rings um den Kern: Der Riss kommt unter dem Sockel hervor und läuft nach außen (der Boden liegt bei 0,1)
			local a = i * 2.4 + math.random() * 0.5
			zickzack(f.risse, CFrame.new(f.pos + Vector3.new(0, 0.16, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -7.4) * CFrame.Angles(-math.pi / 2, 0, 0), 9 + math.random() * 7, 0.5)
		end
	end
end
local function risseBild(f: Fall, t: number)
	if #f.risse == 0 then return end
	local x = math.clamp(t / f.haupt, 0, 1)
	-- Zwei ruhige Wellen je Sekunde: Es pulst, es blitzt nicht
	local puls = 0.5 + 0.5 * math.sin(t * 12.5)
	local glut = x * x * (0.8 + 0.2 * puls)
	local farbe = RISS_KALT:Lerp(RISS_HEISS, glut)
	for i, p in f.risse do
		-- einer nach dem anderen bricht auf, jedes Stück nach dem vorigen
		local da = math.clamp((x - 0.55 * (i - 1) / #f.risse) * 7, 0, 1)
		p.Transparency = 1 - da * (0.55 + 0.45 * glut)
		p.Color = farbe
	end
	local licht = f.wolke and f.wolke:FindFirstChild("Glutlicht") :: PointLight?
	if licht then
		licht.Brightness = 3.2 * glut
		licht.Color = farbe
	end
end
local function risseWeg(f: Fall)
	for _, p in f.risse do p.Transparency = 1 end
	table.clear(f.risse)
end

-- ---------- Was über den Trümmern steht ----------
-- Eine Wolke je Fall: Sog vor dem Schlag, danach Rauchsäule (beginnt über Kopfhöhe), Glut- und Ascheregen und ein Feuerschein, der langsam ausgeht
local wolkeOrt = W.reihum(2, function(): Part
	local p = W.teil("Finalwolke")
	p.Transparency = 1
	p.Size = Vector3.new(16, 1, 16)
	local l = Instance.new("PointLight")
	l.Name = "Glutlicht"
	l.Range = 46
	l.Brightness = 0
	l.Shadows = false
	l.Parent = p
	local sog = W.strahler(p, "Kernsog", W.SCHEIN, 0.55, 30, 0, W.zahl(0.2, 0.7), W.zahl(1, 0.2, 0), rgb(255, 196, 110), 1)
	W.striche(sog, 2.6)
	sog.Shape = Enum.ParticleEmitterShape.Sphere
	sog.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	sog.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	local a = Instance.new("Attachment")
	a.Name = "Hoehe"
	a.Position = Vector3.new(0, 12, 0)
	a.Parent = p
	local s = W.strahler(a, "Rauchsaeule", W.RAUCH, 5, 17, 9, W.zahl(5, 11, 17), W.zahl(0.55, 0.45, 0.7, 1), rgb(70, 64, 62), 0)
	s.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(226, 112, 46)), ColorSequenceKeypoint.new(0.14, rgb(74, 58, 52)), ColorSequenceKeypoint.new(1, rgb(112, 108, 106)) })
	s.Acceleration = Vector3.new(1.2, 1, 0.5)
	s.Drag = 0.5
	s.RotSpeed = NumberRange.new(-18, 18)
	p.Parent = W.ordner()
	return p
end, W.da)
local regenOrt = W.reihum(1, function(): Part
	local p = W.teil("Ascheregen")
	p.Transparency = 1
	p.Size = Vector3.new(84, 1, 84)
	local a = W.strahler(p, "Asche", W.SPAN, 5, 6, 8, W.zahl(0.16, 0.22, 0.14), W.zahl(1, 0.25, 0.3, 1), rgb(122, 116, 112), 0)
	local g = W.strahler(p, "Glutregen", W.SCHEIN, 4, 8, 14, W.zahl(0.34, 0.26, 0.06), W.zahl(0.6, 0.05, 0.2, 1), rgb(255, 160, 70), 1)
	g.Color = ColorSequence.new(rgb(255, 206, 120), rgb(214, 64, 20))
	for _, e in { a, g } do
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Acceleration = Vector3.new(1.6, -2.4, 0.8)
		e.Drag = 0.4
		e.RotSpeed = NumberRange.new(-160, 160)
	end
	p.Parent = W.ordner()
	return p
end, W.da)
local function dauer(p: Instance?, name: string, rate: number)
	local e = p and p:FindFirstChild(name, true)
	if e and e:IsA("ParticleEmitter") then
		e.Rate = rate
		e.Enabled = rate > 0
	end
end

-- ---------- Farbschleier beim großen Schlag ----------
-- Warm und gedämpft, nie weiß: höchstens ein Achtel heller, in einer halben Sekunde wieder weg
-- Danach kommt er ganz weg: Ein zweiter Farbfilter über dem ganzen Bild kostet auch dann Zeit, wenn er nichts tut
local schleier: ColorCorrectionEffect? = nil
local function schleierWeg()
	if schleier then schleier:Destroy() end
	schleier = nil
end
local function aufhellen()
	schleierWeg()
	local e = Instance.new("ColorCorrectionEffect")
	e.Name = "Kernblitz"
	e.Brightness, e.TintColor = 0.12, rgb(255, 226, 188)
	e.Parent = Lighting
	schleier = e
	task.delay(0.55, function() if schleier == e then schleierWeg() end end)
	TweenService:Create(e, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0, TintColor = Color3.new(1, 1, 1) }):Play()
end

-- ---------- Der Ablauf ----------
function RF.bauen(h: any) hilfe = h end
local function beben(pos: Vector3, stark: number, weit: number)
	Effekte.beben = math.min(1, math.max(Effekte.beben, stark * math.clamp(1.15 - weg(pos) / weit, 0, 1)))
end
-- Ein Bauwerk (oder ein Fleck in der Basis) geht hoch. voll: mit Feuerball, sonst nur Staub und Funken
local function bersten(o: Ort, voll: boolean, i: number)
	local p = o.pos + Vector3.new(0, 2.5, 0)
	if voll then
		Effekte.explosion(p, 6.5, "rakete")
		Rkknall.truemmer(o.pos, 1.1, 3, TRUEMMER)
		if i % 2 == 1 then
			Rkknall.spaet(p, function(g) Ton.ton("rk_kette", 0.9 + math.random() * 0.25, 0.75, p, 420, g) end)
		else
			Rkknall.spaet(p, function(g) Ton.ton("rk_klein", 0.6 + math.random() * 0.15, 0.8, p, 420, g) end)
		end
		beben(o.pos, 0.35, 150)
	else
		Knallbild.klein(p, 0.8, 0.5)
		Knallbild.druckwelle(o.pos, 12, STAUB, 5)
	end
	o.steht = false
	if o.echt and RF.beiFall then RF.beiFall(o.pos) end
end
local function grosserSchlag(f: Fall)
	local pos = f.pos
	local gross = if f.kurz then 0.75 else 1
	risseWeg(f)
	Effekte.sparen, Effekte.blitzPause = 1, 0
	local s = f.sirene
	if s then
		f.sirene = nil
		TweenService:Create(s, TweenInfo.new(0.35), { Volume = 0 }):Play() -- der Strom ist weg: Die Sirene stirbt
	end
	f.steht = false
	if RF.beiFall then RF.beiFall(pos) end -- der Kern bricht auseinander, die Ruine kommt zum Vorschein, solange der Feuerball sie verdeckt
	Effekte.blitzlicht(pos + Vector3.new(0, 9, 0), rgb(255, 200, 130), 60, 1.3)
	if not f.kurz and not f.ruhig and stufe() >= 2 then aufhellen() end
	hilfe.pilz(pos) -- zuerst: Ist die Grenze der Teilchen nah, soll eher Staub fehlen als der Pilz
	Effekte.explosion(pos + Vector3.new(0, 4, 0), 24 * gross, "rakete")
	hilfe.fontaene(pos, 2.6 * gross, BETON)
	-- Die Druckwelle: ein Wall aus Staub jagt über den Boden, ein zweiter hinterher
	Rkknall.druckwelle(pos, 96 * gross, STAUB)
	Rkknall.truemmer(pos + Vector3.new(0, 3, 0), 2.4 * gross, 28, TRUEMMER)
	Rkknall.krater(pos + Vector3.new(0, 0.78, 0), 8, 6.5) -- auf dem Sockel der Ruine …
	Rkknall.krater(pos + Vector3.new(0, 0.1, 0), 22, 6.5) -- … und ringsum: Glutschein auf dem Beton
	Rkknall.nachbrand(pos, 1.7 * gross, if f.kurz then 3 else 5.5)
	hilfe.stoss(pos, 30)
	beben(pos, 1, if f.kurz then 300 else 520)
	local w = f.wolke
	local licht = w and w:FindFirstChild("Glutlicht") :: PointLight?
	if licht then
		-- Feuerschein auf den Trümmern: geht in vier Sekunden aus
		licht.Color, licht.Brightness = rgb(255, 140, 62), if stufe() >= 2 then 3.4 else 0
		TweenService:Create(licht, TweenInfo.new(4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
	end
	dauer(w, "Kernsog", 0)
	dauer(w, "Rauchsaeule", W.menge(if f.kurz then 4 else 8))
	-- Ton: trockener Schlag, Druck im Bauch, dann stürzt die Festung ein, und der Donner rollt davon
	Rkknall.spaet(pos, function(g)
		Ton.ton("rk_titan", 0.82, 1.2 * gross, pos, 760, g)
		Ton.ton("rk_einschlag", 0.72, 0.9 * gross, pos, 560, g)
		Ton.ton("rk_druck", 0.62, 1, pos, 460)
		local d = weg(pos)
		if d < 34 then Knallton.betaeuben(1 - d / 48, true) end
	end)
end

-- Ein Bauwerk fällt mit seinem Kern. Es bleibt noch stehen, bis es an der Reihe ist
function RF.dazu(pos: any)
	if typeof(pos) ~= "Vector3" then return end
	table.insert(RF.nachricht, { pos = pos, ab = os.clock() + 1, echt = true, steht = true })
end
-- Steht hier noch etwas, obwohl der Server es schon weggeräumt hat? (Basenbild.luau fragt danach)
function RF.haelt(pos: Vector3): boolean
	local function hier(p: Vector3): boolean return Vector3.new(p.X - pos.X, 0, p.Z - pos.Z).Magnitude < 2 end
	for _, o in RF.nachricht do if hier(o.pos) then return true end end
	for _, f in RF.faelle do
		if f.steht and hier(f.pos) then return true end
		for _, o in f.orte do if o.echt and o.steht and hier(o.pos) then return true end end
	end
	return false
end
-- Zählt für die Kamera (Basenbild.luau): Sekunden seit dem großen Schlag, davor negativ; nil = nichts los
function RF.seitHaupt(pos: Vector3): number?
	for _, f in RF.faelle do if (f.pos - pos).Magnitude < 2 then return os.clock() - f.ab - f.haupt end end
	return nil
end

function RF.start(pos: Vector3, kurz: boolean?)
	local ruhig = false
	pcall(function() ruhig = GuiService.ReducedMotionEnabled == true end)
	local k = kurz == true
	local f: Fall = { pos = Vector3.new(pos.X, 0, pos.Z), ab = os.clock(), kurz = k, haupt = if k then RF.HAUPT_KURZ else RF.HAUPT, orte = {}, plan = {}, nr = 1, risse = {}, wolke = nil, sirene = nil, ruhig = ruhig, steht = true }
	local p0 = f.pos
	for _, o in RF.nachricht do table.insert(f.orte, o) end
	table.clear(RF.nachricht)
	table.sort(f.orte, function(a: Ort, b: Ort): boolean return (a.pos - p0).Magnitude > (b.pos - p0).Magnitude end)
	-- Eine fast leere Basis geht auch nicht still unter: Dann zündet es an Stellen rings um den Kern
	for i = #f.orte + 1, if k then 2 else 5 do
		local a, r = i * 2.4 + p0.X, 19 - i * 1.8
		table.insert(f.orte, { pos = p0 + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), ab = 0, echt = false, steht = false })
	end
	table.insert(RF.faelle, f)
	local plan = f.plan
	local function zu(t: number, tun: () -> ()) table.insert(plan, { t = t, tun = tun }) end
	local oben = p0 + Vector3.new(0, 14, 0)
	-- (die Töne einen Augenblick später: Bis dahin steht die Kamera vor dem Kern, sonst hörte sie niemand, der weit weg war)
	zu(0.1, function()
		if not k then f.sirene = Ton.ton("rk_sirene", 1, 0.8, oben, 460, Ton.effekte) end
		Ton.ton("rk_ueberlast", if k then 1.5 else 1, 0.7, p0 + Vector3.new(0, 6, 0), 260)
	end)
	zu(0, function()
		risseBauen(f)
		local w = wolkeOrt()
		w.CFrame = CFrame.new(p0 + Vector3.new(0, 5, 0))
		f.wolke = w
	end)
	zu(0.2, function() Ton.ton("rk_aechzen", if k then 1.3 else 1, 0.8, p0 + Vector3.new(0, 4, 0), 240) end)
	-- Die Kette
	local n = #f.orte
	local kette = if k then RF.KETTE_KURZ else RF.KETTE
	local voll = math.min(n, RF.VOLL[stufe()])
	local gezuendet = 0
	for i, o in f.orte do
		local t = kette[1] + (kette[2] - kette[1]) * (if n > 1 then (i - 1) / (n - 1) else 1) ^ 0.85 -- zum Kern hin immer schneller
		o.ab = t
		local ganz = math.floor(i * voll / n) > gezuendet
		if ganz then gezuendet += 1 end
		local nr = gezuendet
		zu(t, function() bersten(o, ganz, nr) end)
	end
	zu(math.max(0, f.haupt - 1.05), function() Effekte.blitzPause = f.ab + f.haupt end) -- ab jetzt blitzt nichts mehr: Der eine, große Blitz gehört dem Kern
	zu(f.haupt - 0.34, function()
		local w = f.wolke
		if w then W.strahlen(w:FindFirstChild("Kernsog") :: ParticleEmitter, W.menge(if k then 30 else 60), 3) end
	end)
	zu(f.haupt, function() grosserSchlag(f) end)
	-- Der Feuerball ist keine Kugel: Zwei weitere Ballen quellen versetzt aus ihm heraus
	for i, d in { 0.09, 0.22 } do
		zu(f.haupt + d, function()
			local a = math.random() * 6.28
			Effekte.explosion(p0 + Vector3.new(math.cos(a) * 7, 3 + 5 * i, math.sin(a) * 7), if k then 13 else 20 - 2 * i, "rakete")
		end)
	end
	zu(f.haupt + 0.3, function() Rkknall.spaet(p0, function(g) Ton.ton("rk_einsturz", if k then 1.15 else 0.95, 0.85, p0, 420, g) end) end)
	zu(f.haupt + 0.55, function() Knallbild.druckwelle(p0, if k then 60 else 120, rgb(150, 138, 122), 16) end)
	zu(f.haupt + 0.9, function() Rkknall.spaet(p0, function() Ton.ton("rk_grollen", 0.85, if k then 0.5 else 0.8, p0, 820, Knallton.wegFern()) end) end)
	if not k then
		zu(f.haupt + 0.7, function()
			local r = regenOrt()
			r.CFrame = CFrame.new(p0 + Vector3.new(0, 30, 0))
			dauer(r, "Glutregen", W.menge(20))
			dauer(r, "Asche", if stufe() >= 2 then W.menge(22) else 0)
		end)
		zu(f.haupt + 3.4, function()
			local r = regenOrt()
			dauer(r, "Glutregen", 0)
			dauer(r, "Asche", 0)
		end)
	end
	for i, t in RF.NACH do
		if k and i > 1 then break end
		zu(f.haupt + t, function()
			-- In den Trümmern geht noch etwas hoch: jedes Mal woanders, jedes Mal kleiner
			local o = f.orte[(i * 7) % n + 1]
			local p = o.pos + Vector3.new(0, 1.2, 0)
			Effekte.explosion(p, 7 - i, "rakete")
			hilfe.fontaene(o.pos, 0.9, BETON)
			Rkknall.truemmer(o.pos, 1, 4, TRUEMMER)
			if i <= 2 then Rkknall.nachbrand(o.pos, 0.8, 3) end
			Rkknall.spaet(p, function(g) Ton.ton(if i == 2 then "rk_kette" else "rk_klein", 0.62 + 0.1 * i, 0.8 - 0.12 * i, p, 420, g) end)
			beben(o.pos, 0.4 - 0.07 * i, 200)
		end)
	end
	zu(f.haupt + (if k then 1.6 else 3.3), function() dauer(f.wolke, "Rauchsaeule", 0) end)
	table.sort(plan, function(a: Schritt, b: Schritt): boolean return a.t < b.t end)
	RF.bild()
end

-- In jedem Bild (Raketenbild.bild)
function RF.bild()
	if #RF.faelle == 0 and #RF.nachricht == 0 then return end
	local jetzt = os.clock()
	-- Kam die Nachricht vom Kern nie an (Verbindung weg), fällt das Bauwerk eben allein
	for i = #RF.nachricht, 1, -1 do
		local o = RF.nachricht[i]
		if jetzt > o.ab then
			table.remove(RF.nachricht, i)
			bersten(o, true, 1)
		end
	end
	local vorher = false
	for i = #RF.faelle, 1, -1 do
		local f = RF.faelle[i]
		local t = jetzt - f.ab
		if t < f.haupt then
			vorher = true
			Effekte.sparen = RF.SPAREN
			risseBild(f, t)
		end
		while f.nr <= #f.plan and f.plan[f.nr].t <= t do
			local s = f.plan[f.nr]
			f.nr += 1
			s.tun()
		end
		if t > (if f.kurz then RF.DAUER_KURZ else RF.DAUER) then table.remove(RF.faelle, i) end
	end
	if not vorher then Effekte.sparen = 1 end
end

function RF.alleWeg()
	if #RF.faelle == 0 and #RF.nachricht == 0 then return end
	for _, f in RF.faelle do
		risseWeg(f)
		if f.sirene then f.sirene:Stop() end
		local w = f.wolke
		if w then
			dauer(w, "Rauchsaeule", 0)
			dauer(w, "Kernsog", 0);
			(w:FindFirstChild("Glutlicht") :: PointLight).Brightness = 0
		end
		if not f.kurz then
			local r = regenOrt()
			dauer(r, "Glutregen", 0)
			dauer(r, "Asche", 0)
		end
	end
	table.clear(RF.faelle)
	table.clear(RF.nachricht)
	Effekte.sparen, Effekte.blitzPause = 1, 0
	schleierWeg()
end

return RF
