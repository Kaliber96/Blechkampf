--!strict
-- Die eine Explosion für alles: Splittergranate, Mine, Raketenwerfer, Zünder-Zombie, Bauwerk – und der Feuerball unter jeder Rakete (Art „rakete“).
--   0,00 s  heller Kern, zwei, drei Bilder lang
--   0,02 s  Feuer in Ballen, jedes Mal anders geformt; reißt bis 0,35 s auf und glüht von Gelb über Orange nach Dunkelrot aus
--   0,10 s  aus dem Feuer wird dunkler Rauch, der aufsteigt (er steht nie länger als der alte und ist dünner)
--   am Boden flacher Staubring, hochgeworfener Dreck in der Farbe des Bodens, ein Brandfleck
--   Splitter mit Glutspur auf echten Bogenbahnen: Sie prallen ab, rollen aus und legen sich hin
--   unter einem Dach: knapper, und von der Decke rieselt Staub
-- Besondere Granaten (Eis, Brand, Magnet, Flick, Stoß) nehmen dieselben Bausteine in ihrer Farbe (KB.sonder).
-- Alles aus Vorräten. Obergrenzen: im Raketenkrieg Effekte.GRENZE, sonst KB.SCHUB (Teilchen aus Explosionen je Sekunde) und KB.STUECKE (fliegende Stücke).
-- Effekte.luau ruft KB.bauen auf und reicht seine Bausteine herein (so braucht keins der beiden das andere zweimal).
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Leistung = require(script.Parent.Leistung)

local KB = {}
KB.STUECKE = { 5, 14, 28 } -- so viele Trümmerstücke und Splitter fliegen höchstens zugleich (Niedrig, Mittel, Hoch) – Granaten und Raketen zusammen
KB.SCHUB = { 46, 190, 380 } -- außerhalb des Raketenkriegs: so viele Teilchen höchstens in einer Sekunde aus Explosionen; danach wird jede weitere dünner
KB.BLITZE = 3 -- so viele helle Kerne mit Licht je Sekunde; weitere Explosionen glimmen nur auf
KB.DECKE = 15 -- so hoch wird nach einem Dach gesucht
KB.fliegen = 0 -- so viele Stücke sind gerade zu sehen
KB.letzte = nil :: Lage?

export type Lage = {
	pos: Vector3, innen: boolean, decke: Vector3?, -- unter einem Dach, und wo es ist
	boden: Vector3?, normale: Vector3, stoff: string, farbe: Color3, -- worauf es knallt (stoff wie Effekte.materialArt)
	fest: boolean, -- ein Brandfleck hält dort (steht fest und ist keine Hülle)
}
export type Wurf = {
	wucht: number, farben: { Color3 }, stoff: Enum.Material?, glut: number?, -- glut: jedes wievielte Stück zieht eine Glutspur
	karte: boolean?, -- den Boden und die Wände der Karte suchen (ohne: flach auf der Höhe des Einschlags)
	lang: number?, -- so viel länger als üblich bleibt es liegen
}

-- Gebaut wird alles in KB.bauen (Effekte.luau ruft es beim Laden auf)
KB.knall = nil :: any -- (pos, radius, art?) -> Lage
KB.sonder = nil :: any -- (pos, radius, art) -> Lage
KB.klein = nil :: any -- (pos, f, n)
KB.lage = nil :: any -- (pos, draussen?) -> Lage
KB.druckwelle = nil :: any -- (pos, weit, farbe?, n?)
KB.tupfer = nil :: any -- (pos, farbe)
KB.werfen = nil :: any -- (pos, n, Wurf)
KB.stueckBild = nil :: any -- ()
KB.leeren = nil :: any -- ()

local rgb = Color3.fromRGB
local WEISS = Color3.new(1, 1, 1)
local function stufe(): number return math.clamp(Leistung.stufe, 1, 3) end
-- Größe oder Durchsichtigkeit über die Zeit, mit Streuung: { Zeit, Wert, Streuung }
local function verlauf(...: { number }): NumberSequence
	local l = {}
	for i, x in { ... } do l[i] = NumberSequenceKeypoint.new(x[1], x[2], x[3] or 0) end
	return NumberSequence.new(l)
end
local function farben(...: any): ColorSequence
	local l = {}
	for i, x in { ... } do l[i] = ColorSequenceKeypoint.new(x[1], x[2]) end
	return ColorSequence.new(l)
end
local FEUER_FARBE = farben({ 0, rgb(255, 250, 232) }, { 0.2, rgb(255, 212, 140) }, { 0.5, rgb(232, 118, 50) }, { 0.78, rgb(128, 52, 30) }, { 1, rgb(52, 34, 30) })
local RAUCH_FARBE = farben({ 0, rgb(104, 62, 40) }, { 0.16, rgb(50, 45, 43) }, { 0.5, rgb(66, 62, 60) }, { 1, rgb(122, 118, 114) })

-- Woraus der Boden ist, bestimmt, was hochfliegt: Staub, Dreck, und die Farben und der Stoff der Brocken
local GRUND: { [string]: { staub: Color3, dreck: Color3, brocken: { Color3 }, stoff: Enum.Material } } = {
	metall = { staub = rgb(156, 156, 160), dreck = rgb(96, 96, 102), brocken = { rgb(122, 128, 140), rgb(74, 78, 88), rgb(150, 156, 168) }, stoff = Enum.Material.Metal },
	stein = { staub = rgb(184, 178, 168), dreck = rgb(132, 126, 118), brocken = { rgb(150, 146, 138), rgb(112, 108, 102), rgb(92, 88, 84) }, stoff = Enum.Material.Concrete },
	erde = { staub = rgb(138, 118, 92), dreck = rgb(82, 64, 46), brocken = { rgb(74, 58, 42), rgb(98, 78, 56), rgb(58, 48, 38) }, stoff = Enum.Material.Slate },
	holz = { staub = rgb(176, 154, 124), dreck = rgb(120, 92, 62), brocken = { rgb(150, 112, 70), rgb(112, 80, 48), rgb(182, 142, 94) }, stoff = Enum.Material.Wood },
	schnee = { staub = rgb(238, 244, 252), dreck = rgb(216, 226, 236), brocken = { rgb(226, 236, 246), rgb(190, 212, 230), rgb(120, 116, 112) }, stoff = Enum.Material.Snow },
	sand = { staub = rgb(216, 194, 150), dreck = rgb(178, 150, 106), brocken = { rgb(168, 140, 98), rgb(140, 114, 78), rgb(194, 166, 120) }, stoff = Enum.Material.Slate },
	glas = { staub = rgb(206, 216, 222), dreck = rgb(150, 160, 166), brocken = { rgb(204, 226, 236), rgb(160, 190, 204) }, stoff = Enum.Material.Glass },
}
KB.GRUND = GRUND
local STAHL = { rgb(58, 60, 66), rgb(86, 84, 82), rgb(40, 38, 38) } -- die Hülle der Granate selbst

-- Besondere Granaten: dieselbe Explosion in ihrer Farbe. ballen = Wolke in der Mitte, schwall = flach über den Boden
type Sonder = {
	kern: Color3, licht: Color3, hell: number, ballen: ColorSequence, ballenZahl: number, steigt: number, schwall: Color3?, schwallZahl: number,
	funken: ColorSequence, funkenZahl: number, glimmer: number, brocken: { Color3 }?, stoff: Enum.Material?, feuer: number?, beben: number,
}
KB.SONDER = {
	kaelte = { kern = rgb(224, 245, 255), licht = rgb(150, 226, 255), hell = 0.35, ballen = farben({ 0, rgb(250, 254, 255) }, { 0.3, rgb(190, 232, 252) }, { 1, rgb(206, 222, 232) }), ballenZahl = 9, steigt = 1.2, schwall = rgb(226, 242, 252), schwallZahl = 20,
		funken = farben({ 0, rgb(246, 254, 255) }, { 1, rgb(118, 204, 255) }), funkenZahl = 16, glimmer = 14, brocken = { rgb(206, 238, 255), rgb(168, 220, 248), rgb(232, 248, 255) }, stoff = Enum.Material.Ice, beben = 0.6 },
	brand = { kern = rgb(255, 236, 190), licht = rgb(255, 140, 50), hell = 0.8, ballen = farben({ 0, rgb(255, 226, 150) }, { 0.35, rgb(246, 130, 44) }, { 0.7, rgb(120, 48, 28) }, { 1, rgb(60, 44, 40) }), ballenZahl = 7, steigt = 8, schwall = rgb(150, 120, 96), schwallZahl = 10,
		funken = farben({ 0, rgb(255, 232, 160) }, { 1, rgb(240, 84, 20) }), funkenZahl = 22, glimmer = 18, feuer = 1.1, beben = 0.7 },
	magnet = { kern = rgb(234, 214, 255), licht = rgb(178, 92, 255), hell = 0.7, ballen = farben({ 0, rgb(226, 190, 255) }, { 0.4, rgb(140, 70, 226) }, { 1, rgb(92, 74, 120) }), ballenZahl = 5, steigt = 1, schwall = rgb(190, 180, 206), schwallZahl = 12,
		funken = farben({ 0, rgb(244, 224, 255) }, { 1, rgb(132, 56, 236) }), funkenZahl = 22, glimmer = 10, brocken = { rgb(122, 128, 140), rgb(84, 88, 100) }, stoff = Enum.Material.Metal, beben = 0.5 },
	flick = { kern = rgb(220, 255, 236), licht = rgb(80, 232, 160), hell = 0.35, ballen = farben({ 0, rgb(206, 255, 228) }, { 0.4, rgb(110, 220, 168) }, { 1, rgb(150, 196, 176) }), ballenZahl = 7, steigt = 6, schwall = rgb(168, 216, 192), schwallZahl = 12,
		funken = farben({ 0, rgb(226, 255, 240) }, { 1, rgb(60, 210, 140) }), funkenZahl = 8, glimmer = 18, beben = 0.25 },
	stoss = { kern = rgb(236, 243, 255), licht = rgb(110, 160, 255), hell = 0.1, ballen = farben({ 0, rgb(214, 222, 236) }, { 1, rgb(178, 182, 190) }), ballenZahl = 4, steigt = 2, schwall = nil, schwallZahl = 30,
		funken = farben({ 0, rgb(232, 240, 255) }, { 1, rgb(90, 140, 255) }), funkenZahl = 8, glimmer = 0, beben = 1.3 },
} :: { [string]: Sonder }

-- ---------- Obergrenzen außerhalb des Raketenkriegs ----------
local schubAb, schubZahl = 0, 0
local blitze: { number } = { -9, -9, -9 }

function KB.bauen(E: any)
	local W = E.bausteine
	local zahl, strahler, strahlen, menge = W.zahl, W.strahler, W.strahlen, W.menge

	-- Anteil der Teilchen, den diese Explosion bekommt (braucht = so viele hätte sie gern)
	local function anteil(braucht: number): number
		if E.grenzeAn then return 1 end -- im Raketenkrieg zählt Effekte.GRENZE
		local jetzt = os.clock()
		if jetzt - schubAb > 1 then schubAb, schubZahl = jetzt, 0 end
		local a = math.clamp((KB.SCHUB[stufe()] - schubZahl) / math.max(1, braucht), 0, 1)
		schubZahl += braucht * a
		return a
	end
	-- Darf diese Explosion aufblitzen? Dann mit Licht und hellem Kern, sonst glimmt nur der Kern (im Raketenkrieg zählt Effekte.blitzFrei mit)
	local function hell(pos: Vector3, weit: number, farbe: Color3?, sek: number?): boolean
		local f, d = farbe or rgb(255, 176, 92), sek or 0.42
		if E.grenzeAn then return if Leistung.stufe <= 1 then E.blitzFrei() else E.blitzlicht(pos, f, weit, d) end
		local jetzt = os.clock()
		if jetzt - blitze[1] < 1 then return false end
		table.remove(blitze, 1)
		table.insert(blitze, jetzt)
		E.blitzlicht(pos, f, weit, d)
		return true
	end
	local function raus(p: Instance, name: string, n: number, rang: number?)
		if n <= 0 then return end
		strahlen(p:FindFirstChild(name) :: ParticleEmitter, menge(n), rang)
	end
	local function kern(p: Part, name: string): ParticleEmitter
		local k = strahler(p, name, W.SCHEIN, 0.085, 0, 0, zahl(3, 4.4), zahl(0, 0.35, 1), rgb(255, 240, 212), 1)
		k.Lifetime = NumberRange.new(0.06, 0.085)
		return k
	end

	-- ---------- In der Luft ----------
	local luftOrt = W.reihum(5, function(): Part
		local p = W.teil("Knall")
		p.Transparency = 1
		kern(p, "Kern")
		local b = strahler(p, "Feuer", W.FEUERBALL, 0.46, 20, 180, zahl(2, 5, 6), verlauf({ 0, 0 }, { 0.3, 0.06, 0.05 }, { 0.62, 0.45, 0.15 }, { 1, 1 }), WEISS, 0.62)
		b.Lifetime = NumberRange.new(0.24, 0.46)
		b.Color = FEUER_FARBE
		b.Drag = 7
		b.Acceleration = Vector3.new(0, 5, 0)
		b.RotSpeed = NumberRange.new(-150, 150)
		local f = strahler(p, "Flammen", W.FEUER, 0.5, 24, 180, zahl(2, 5, 1), verlauf({ 0, 0.1 }, { 0.5, 0.35, 0.1 }, { 1, 1 }), WEISS, 0.85)
		f.Color = farben({ 0, rgb(255, 226, 160) }, { 0.5, rgb(240, 124, 44) }, { 1, rgb(150, 44, 18) })
		f.Drag = 5
		f.Acceleration = Vector3.new(0, 10, 0)
		-- Rauch: erst unsichtbar, er kommt aus dem ausgehenden Feuer heraus und steigt
		local r = strahler(p, "Rauch", W.RAUCH, 1.8, 13, 180, zahl(2.5, 6, 8), verlauf({ 0, 1 }, { 0.08, 0.5, 0.1 }, { 0.2, 0.22, 0.08 }, { 0.5, 0.58, 0.08 }, { 1, 1 }), WEISS, 0)
		r.Color = RAUCH_FARBE
		r.Drag = 4
		r.Acceleration = Vector3.new(0, 8, 0)
		r.RotSpeed = NumberRange.new(-50, 50)
		-- Schwaden: ziehen nach oben weg, wenn das Feuer längst aus ist
		local w = strahler(p, "Schwaden", W.RAUCH, 3.4, 5, 60, zahl(3, 7, 9), verlauf({ 0, 1 }, { 0.16, 0.62, 0.06 }, { 0.55, 0.8 }, { 1, 1 }), rgb(112, 108, 104), 0)
		w.EmissionDirection = Enum.NormalId.Top
		w.Drag = 1
		w.Acceleration = Vector3.new(0.4, 3.4, 0.2)
		w.RotSpeed = NumberRange.new(-18, 18)
		local s = strahler(p, "Funken", W.SCHEIN, 0.75, 66, 180, zahl(0.4, 0.3, 0.08), zahl(0, 0.1, 1), WEISS, 1)
		W.striche(s, 2.6)
		s.Drag = 1.6
		s.Acceleration = Vector3.new(0, -58, 0)
		-- Glut: glimmende Punkte, die langsam herabsinken und ausgehen
		local g = strahler(p, "Glut", W.SCHEIN, 2.1, 24, 180, verlauf({ 0, 0.26, 0.1 }, { 0.6, 0.2, 0.08 }, { 1, 0.05 }), zahl(0, 0.2, 1), WEISS, 1)
		g.Color = farben({ 0, rgb(255, 204, 116) }, { 0.5, rgb(238, 96, 28) }, { 1, rgb(150, 28, 10) })
		g.Drag = 2.6
		g.Acceleration = Vector3.new(0.6, -7, 0.2)
		p.Parent = W.ordner()
		return p
	end, W.da)
	-- f = Größe gegenüber einer normalen Explosion, n = Anteil der Teilchen, h = blitzt der Kern hell auf?
	local function luft(pos: Vector3, f: number, n: number, h: boolean, innen: boolean)
		local k = luftOrt()
		-- Jedes Mal eine andere Form: Der Ort, aus dem das Feuer kommt, ist flach, schief und gedreht
		k.Size = Vector3.new((0.6 + math.random() * 1.8) * f, (0.3 + math.random() * 0.9) * f, (0.6 + math.random() * 1.8) * f)
		k.CFrame = CFrame.new(pos) * CFrame.Angles((math.random() - 0.5) * 0.5, math.random() * 6.28, (math.random() - 0.5) * 0.5)
		local ke, feuer, flammen, rauch = k:FindFirstChild("Kern") :: ParticleEmitter, k:FindFirstChild("Feuer") :: ParticleEmitter, k:FindFirstChild("Flammen") :: ParticleEmitter, k:FindFirstChild("Rauch") :: ParticleEmitter
		ke.Size = if h then zahl(2.6 * f, 4.4 * f) else zahl(1.4 * f, 2.2 * f)
		ke.Transparency = if h then zahl(0, 0.35, 1) else zahl(0.5, 0.7, 1)
		strahlen(ke, 1, 3)
		local eng = if innen then 0.75 else 1
		feuer.Size = verlauf({ 0, 1.1 * f, 0.4 * f }, { 0.22, 3.5 * f * eng, 1.1 * f }, { 0.6, 4.7 * f * eng, 1.3 * f }, { 1, 5 * f * eng, 1.1 * f })
		feuer.Speed = NumberRange.new(4 * f, 21 * f * eng)
		flammen.Size = verlauf({ 0, 1.2 * f }, { 0.4, 3.2 * f * eng, 0.9 * f }, { 1, 0.5 * f })
		-- Auch wenn die Sekunde schon voll ist, sieht man jede Explosion (auf Niedrig dann nur ein Ballen)
		local wenig = if stufe() <= 1 then 1 else 2
		strahlen(feuer, math.max(wenig, menge(9 * n)), 3)
		strahlen(flammen, math.max(wenig - 1, menge(8 * n)))
		if Leistung.stufe >= 2 then
			rauch.Size = verlauf({ 0, 1.6 * f }, { 0.3, 4.4 * f * eng, 0.9 * f }, { 1, 6.4 * f * eng, 1.2 * f })
			strahlen(rauch, menge((if innen then 7 else 10) * n))
		end
		raus(k, "Funken", 20 * n)
		raus(k, "Glut", 13 * n)
		return k
	end
	-- Ein Roboter platzt (E.truemmer): dieselbe Explosion in klein
	KB.klein = function(pos: Vector3, f: number, n: number) luft(pos, f, n, false, false) end

	-- ---------- Am Boden ----------
	local bodenOrt = W.reihum(5, function(): Part
		local p = W.teil("Bodenknall")
		p.Transparency = 1
		-- flach nach allen Seiten; kein Ballen reicht über drei Studs (ein Roboter ist fünf hoch)
		local r = strahler(p, "Staubring", W.RAUCH, 0.85, 46, 3, zahl(0.6, 2, 2.9), verlauf({ 0, 0.35 }, { 0.3, 0.55, 0.1 }, { 1, 1 }), rgb(184, 178, 168), 0)
		r.Shape = Enum.ParticleEmitterShape.Cylinder
		r.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		r.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		r.EmissionDirection = Enum.NormalId.Top
		r.Lifetime = NumberRange.new(0.45, 0.85)
		r.Drag = 4.5
		r.RotSpeed = NumberRange.new(-110, 110)
		local a = strahler(p, "Auswurf", W.RAUCH, 0.85, 34, 24, zahl(0.6, 1.9, 2.8), verlauf({ 0, 0.1 }, { 0.35, 0.3, 0.1 }, { 1, 1 }), rgb(120, 100, 80), 0)
		a.EmissionDirection = Enum.NormalId.Top
		a.Acceleration = Vector3.new(0, -44, 0)
		a.Drag = 1.2
		a.RotSpeed = NumberRange.new(-80, 80)
		local d = strahler(p, "Brocken", W.SPAN, 0.95, 46, 58, verlauf({ 0, 0.34, 0.16 }, { 1, 0.24, 0.1 }), zahl(0, 0, 1), rgb(60, 54, 50), 0)
		d.EmissionDirection = Enum.NormalId.Top
		d.Acceleration = Vector3.new(0, -82, 0)
		d.RotSpeed = NumberRange.new(-420, 420)
		p.Parent = W.ordner()
		return p
	end, W.da)
	local function staubring(pos: Vector3, radius: number, n: number, farbe: Color3): Part
		local p = bodenOrt()
		local f = math.clamp(radius / 9, 0.6, 2.4)
		p.Size = Vector3.new(1.6 * f, 0.3, 1.6 * f)
		p.CFrame = CFrame.new(pos + Vector3.new(0, 0.35, 0))
		local r = p:FindFirstChild("Staubring") :: ParticleEmitter
		r.Color = ColorSequence.new(farbe)
		r.Speed = NumberRange.new(radius * 2.6, radius * 5.2)
		r.Size = zahl(0.5 * f ^ 0.5, 1.9 * f ^ 0.5, 2.8 * f ^ 0.5)
		raus(p, "Staubring", n)
		return p
	end
	-- Druckwelle über den Boden, für die großen Einschläge: derselbe flache Ring in Groß (weit = so weit kommt er)
	KB.druckwelle = function(pos: Vector3, weit: number, farbe: Color3?, n: number?)
		staubring(pos, weit / 1.15, n or 16, farbe or rgb(184, 174, 158))
	end

	-- ---------- Von der Decke ----------
	local deckeOrt = W.reihum(2, function(): Part
		local p = W.teil("Deckenriesel")
		p.Transparency = 1
		local s = strahler(p, "Deckenstaub", W.RAUCH, 1.3, 4, 20, zahl(0.5, 1.4, 2), verlauf({ 0, 0.5 }, { 0.4, 0.66, 0.1 }, { 1, 1 }), rgb(176, 170, 160), 0)
		s.EmissionDirection = Enum.NormalId.Bottom
		s.Acceleration = Vector3.new(0, -6, 0)
		s.Drag = 0.8
		local k = strahler(p, "Deckenkrumen", W.SPAN, 0.9, 3, 20, verlauf({ 0, 0.16, 0.08 }, { 1, 0.12, 0.06 }), zahl(0, 0, 1), rgb(140, 134, 126), 0)
		k.EmissionDirection = Enum.NormalId.Bottom
		k.Acceleration = Vector3.new(0, -60, 0)
		k.RotSpeed = NumberRange.new(-300, 300)
		p.Parent = W.ordner()
		return p
	end, W.da)

	-- ---------- Wo knallt es? ----------
	local strahl = RaycastParams.new()
	strahl.FilterType = Enum.RaycastFilterType.Include
	KB.lage = function(pos: Vector3, draussen: boolean?): Lage
		local l: Lage = { pos = pos, innen = false, decke = nil, boden = nil, normale = Vector3.yAxis, stoff = "stein", farbe = rgb(150, 146, 138), fest = false }
		local karte = workspace:FindFirstChild("Karte")
		if karte then
			strahl.FilterDescendantsInstances = { karte }
			local hit = workspace:Raycast(pos + Vector3.new(0, 0.5, 0), Vector3.new(0, -4.5, 0), strahl)
			if hit then
				l.boden, l.normale, l.stoff, l.farbe = hit.Position, hit.Normal, E.materialArt(hit.Material), hit.Instance.Color
				l.fest = hit.Instance.Anchored and hit.Instance.Name ~= "Huelle" -- auf einer Baumkrone oder Laterne schwebte die Scheibe
			end
			if not draussen then
				local oben = workspace:Raycast(pos + Vector3.new(0, 0.5, 0), Vector3.new(0, KB.DECKE, 0), strahl)
				if oben then l.innen, l.decke = true, oben.Position end
			end
		end
		return l
	end
	-- Das Bild wackelt, je näher desto mehr (Effekte.beben klingt weich aus)
	local function ruetteln(pos: Vector3, radius: number, stark: number)
		local cam = workspace.CurrentCamera
		local nah = if cam then math.clamp(1 - (cam.CFrame.Position - pos).Magnitude / (35 + radius * 4), 0, 1) else 0
		E.beben = math.min(1, E.beben + nah * nah * stark)
	end
	local function decke(l: Lage, radius: number, n: number)
		local o = l.decke
		if not o or Leistung.stufe <= 1 then return end
		local p = deckeOrt()
		p.Size = Vector3.new(radius * 0.9, 0.2, radius * 0.9)
		p.CFrame = CFrame.new(o - Vector3.new(0, 0.3, 0))
		task.delay(0.09, function() -- erst kommt der Druck oben an
			raus(p, "Deckenstaub", 9 * n, 1)
			raus(p, "Deckenkrumen", 7 * n, 1)
		end)
	end

	-- ---------- Die Explosion ----------
	local schwadenAb = 0
	-- art: nil = Granate, Mine, Werfer … · „rakete“ = Feuerball unter einem Einschlag im Raketenkrieg (Dreck und Trümmer macht dort Raketenbild/Rkknall)
	KB.knall = function(pos: Vector3, radius: number, art: string?): Lage
		local rakete = art == "rakete"
		local f = math.clamp(radius / 9, 0.6, 2.4)
		local l = KB.lage(pos, rakete)
		KB.letzte = l
		local cam = workspace.CurrentCamera
		local weg = if cam then (cam.CFrame.Position - pos).Magnitude else 0
		local n = anteil(menge(if weg > 130 and not rakete then 54 else 92)) * (if weg > 130 and not rakete then 0.6 else 1)
		local h = hell(pos, math.min(radius * 2.5, 30))
		local k = luft(pos, f, n, h, l.innen)
		local jetzt = os.clock()
		if Leistung.stufe >= 3 and jetzt >= schwadenAb and not l.innen then
			schwadenAb = jetzt + 0.8 -- im Hagel nicht bei jedem Einschlag: große, lange stehende Wolken kosten am meisten
			local w = k:FindFirstChild("Schwaden") :: ParticleEmitter
			w.Size = verlauf({ 0, 2.4 * f }, { 0.5, 5.6 * f, f }, { 1, 7.6 * f, f })
			raus(k, "Schwaden", 4)
		end
		local g = GRUND[l.stoff] or GRUND.stein
		local staub = g.staub:Lerp(l.farbe, 0.35)
		local b = l.boden
		if b then
			E.ring(b + Vector3.new(0, 0.12, 0), staub:Lerp(WEISS, 0.3), radius * 2.6, 0.36, 0.5)
			local p = staubring(b, radius, (if rakete then 10 else 14) * n, staub)
			if not rakete then
				if Leistung.stufe >= 2 then
					local a = p:FindFirstChild("Auswurf") :: ParticleEmitter
					a.Color = ColorSequence.new(g.dreck:Lerp(l.farbe, 0.3))
					a.Size = zahl(0.6 * f, 1.9 * f, 2.8 * f)
					raus(p, "Auswurf", 7 * n)
				end
				(p:FindFirstChild("Brocken") :: ParticleEmitter).Color = ColorSequence.new(g.brocken[1]:Lerp(g.dreck, 0.5))
				raus(p, "Brocken", 10 * n)
			end
			if l.fest and Leistung.stufe >= 2 then E.brandfleck(b, l.normale, radius * 1.3) end
		else
			E.ring(pos - Vector3.new(0, 0.6, 0), rgb(224, 214, 200), radius * 2.2, 0.35, 0.55)
		end
		if not rakete then
			-- Splitter der Hülle mit Glutspur, dazu Brocken vom Boden
			local w: Wurf = { wucht = 0.55 + 0.35 * f, farben = { STAHL[1], g.brocken[1], STAHL[2], g.brocken[2], STAHL[3], g.brocken[3] or g.brocken[1] }, stoff = g.stoff, glut = 2, karte = true }
			KB.werfen(b or pos, math.ceil(5 * math.min(1.6, f) * math.max(0.4, n)), w)
			decke(l, radius, n)
		end
		ruetteln(pos, radius, math.clamp(f, 0.7, 1.4))
		return l
	end

	-- ---------- Besondere Granaten ----------
	local sonderOrt = W.reihum(3, function(): Part
		local p = W.teil("Sonderknall")
		p.Transparency = 1
		kern(p, "Sonderkern")
		local b = strahler(p, "Ballen", W.RAUCH, 1.25, 20, 180, zahl(1, 3, 4), verlauf({ 0, 0.1 }, { 0.3, 0.4, 0.1 }, { 1, 1 }), WEISS, 0.4)
		b.Drag = 5
		b.RotSpeed = NumberRange.new(-70, 70)
		local s = strahler(p, "Sonderfunken", W.SCHEIN, 0.7, 54, 180, zahl(0.36, 0.26, 0.06), zahl(0, 0.1, 1), WEISS, 1)
		W.striche(s, 2.4)
		s.Drag = 1.8
		s.Acceleration = Vector3.new(0, -50, 0)
		local g = strahler(p, "Glimmer", W.SCHEIN, 1.7, 14, 180, verlauf({ 0, 0.22, 0.1 }, { 0.6, 0.18, 0.08 }, { 1, 0.04 }), zahl(0, 0.25, 1), WEISS, 1)
		g.Drag = 2.2
		p.Parent = W.ordner()
		return p
	end, W.da)
	KB.sonder = function(pos: Vector3, radius: number, art: string): Lage
		local a = KB.SONDER[art]
		local l = KB.lage(pos)
		KB.letzte = l
		if not a then return l end
		local f = math.clamp(radius / 10, 0.6, 1.8)
		local n = anteil(menge(a.ballenZahl + a.schwallZahl + a.funkenZahl + a.glimmer + 8))
		local h = hell(pos + Vector3.new(0, 1, 0), 26, a.licht, 0.5)
		local p = sonderOrt()
		p.Size = Vector3.new(1.4 * f, 0.6 * f, 1.4 * f)
		p.CFrame = CFrame.new(pos + Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, math.random() * 6.28, 0)
		local ke = p:FindFirstChild("Sonderkern") :: ParticleEmitter
		ke.Color = ColorSequence.new(a.kern)
		ke.Size = if h then zahl(2.4 * f, 4 * f) else zahl(1.2 * f, 2 * f)
		ke.Transparency = if h then zahl(0, 0.4, 1) else zahl(0.5, 0.7, 1)
		strahlen(ke, 1, 3)
		local b = p:FindFirstChild("Ballen") :: ParticleEmitter
		b.Color, b.LightEmission, b.LightInfluence = a.ballen, a.hell, if a.hell > 0.5 then 0 else 1
		b.Acceleration = Vector3.new(0, a.steigt, 0)
		b.Size = verlauf({ 0, 0.9 * f }, { 0.3, 2.9 * f, 0.7 * f }, { 1, 4.2 * f, 0.9 * f })
		raus(p, "Ballen", a.ballenZahl * n, 3)
		local s, g = p:FindFirstChild("Sonderfunken") :: ParticleEmitter, p:FindFirstChild("Glimmer") :: ParticleEmitter
		s.Color, g.Color = a.funken, a.funken
		g.Acceleration = Vector3.new(0, if a.steigt > 4 then 5 else -5, 0)
		raus(p, "Sonderfunken", a.funkenZahl * n)
		raus(p, "Glimmer", a.glimmer * n, 1)
		local grund = GRUND[l.stoff] or GRUND.stein
		local o = l.boden or pos
		staubring(o, radius, a.schwallZahl * n, (a.schwall or grund.staub):Lerp(l.farbe, if a.schwall then 0.1 else 0.35))
		if a.feuer then luft(pos + Vector3.new(0, 0.6, 0), 0.8 * f * a.feuer, 0.5 * n, false, l.innen) end
		if a.brocken then KB.werfen(o, math.ceil(5 * n), { wucht = 0.7, farben = a.brocken, stoff = a.stoff, glut = nil, karte = true }) end
		decke(l, radius, n * math.min(1, a.beben))
		ruetteln(pos, radius, a.beben * 0.7)
		return l
	end
	-- Ein Stoß an derselben Stelle (Aufprall einer Granate): ein Hauch Staub
	KB.tupfer = function(pos: Vector3, farbe: Color3)
		if Leistung.stufe <= 1 then return end
		staubring(pos, 2.2, 3, farbe)
	end

	-- ---------- Stücke ----------
	type Stueck = {
		teil: Part, spur: Trail?, v: Vector3, achse: Vector3, dreh: number, lage: CFrame, boden: number, bis: number, halb: number, fliegt: boolean, dicht: boolean,
		sucht: boolean, wand: number, liegtAb: number, ausLage: CFrame, zuLage: CFrame,
	}
	local stuecke: { Stueck } = {}
	local stueckNr = 0
	local LIEGEZEIT = 0.16 -- so lange kippt ein Stück, das ausgerollt ist, auf seine flache Seite
	local function neu(): Stueck
		local p = W.teil("Truemmer")
		p.Transparency = 1
		local spur: Trail? = nil
		if stueckNr % 2 == 0 then -- jedes zweite kann eine Glutspur ziehen
			local t = Instance.new("Trail")
			t.Name = "Glutspur"
			for i, s in { -1, 1 } do
				local a = Instance.new("Attachment")
				a.Position = Vector3.new(0, 0.16 * s, 0)
				a.Parent = p
				if i == 1 then t.Attachment0 = a else t.Attachment1 = a end
			end
			t.FaceCamera = true
			t.Lifetime = 0.5
			t.MinLength = 0.3
			t.LightEmission = 0.35
			t.LightInfluence = 0.4
			t.Color = farben({ 0, rgb(255, 196, 104) }, { 0.14, rgb(222, 104, 44) }, { 0.34, rgb(88, 74, 68) }, { 1, rgb(128, 122, 116) })
			t.Transparency = zahl(0.1, 0.45, 0.72, 1)
			t.WidthScale = zahl(0.6, 1.6, 3)
			t.Enabled = false
			t.Parent = p
			spur = t
		end
		p.Parent = W.ordner()
		return { teil = p, spur = spur, v = Vector3.zero, achse = Vector3.yAxis, dreh = 0, lage = CFrame.new(), boden = 0, bis = 0, halb = 0.2, fliegt = false, dicht = false, sucht = false, wand = math.huge, liegtAb = 0, ausLage = CFrame.new(), zuLage = CFrame.new() }
	end
	KB.werfen = function(pos: Vector3, n0: number, w: Wurf)
		local hoechstens = KB.STUECKE[stufe()]
		local karte = if w.karte then workspace:FindFirstChild("Karte") else nil
		if karte then strahl.FilterDescendantsInstances = { karte } end
		for i = 1, math.max(1, menge(n0)) do
			stueckNr = stueckNr % hoechstens + 1
			local x = stuecke[stueckNr]
			if not x or not x.teil.Parent then
				x = neu()
				stuecke[stueckNr] = x
			end
			if not x.fliegt then KB.fliegen += 1 end
			local g = (0.3 + math.random() ^ 1.6 * 0.85) * math.min(1.25, w.wucht) -- viele kleine, wenige große
			x.teil.Size = Vector3.new(g * (1.1 + math.random() * 0.7), g * (0.4 + math.random() * 0.3), g * (0.8 + math.random() * 0.4))
			x.teil.Color = w.farben[i % #w.farben + 1]
			x.teil.Material = w.stoff or Enum.Material.Metal
			x.teil.Transparency = 0
			local a = math.random() * 6.28
			local seite = 8 + math.random() * 18 * w.wucht
			local r = Vector3.new(math.cos(a), 0, math.sin(a))
			x.v = r * seite + Vector3.new(0, 20 + math.random() * 26 * w.wucht, 0)
			x.achse = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5 + 0.01).Unit
			x.dreh = 5 + math.random() * 11
			x.halb = x.teil.Size.Y / 2
			x.boden = pos.Y + x.halb
			x.lage = CFrame.new(pos + Vector3.new(0, 0.8, 0)) * CFrame.Angles(a, a * 2, 0)
			x.bis = os.clock() + 1.9 + math.random() * 0.9 + (w.lang or 0)
			x.fliegt, x.liegtAb = true, 0
			x.sucht, x.wand = karte ~= nil, math.huge
			if karte then
				-- Ein Strahl zur Seite: An der Wand prallt es ab, statt hindurchzufliegen
				local hit = workspace:Raycast(pos + Vector3.new(0, 1.2, 0), r * (seite * 0.9), strahl)
				if hit then x.wand = math.max(0, (hit.Position - pos).Magnitude - 0.5) end
			end
			x.teil.CFrame = x.lage
			local t = x.spur
			if t then
				t.Enabled = false
				t:Clear()
				t.Enabled = w.glut ~= nil and stueckNr % (w.glut :: number) == 0 and Leistung.stufe >= 2 -- (nach der Nummer im Vorrat: Nur jedes zweite Stück hat eine Spur)
			end
		end
	end
	local function weg(x: Stueck)
		x.fliegt = false
		KB.fliegen -= 1
		x.teil.Transparency = 1
		if x.spur then x.spur.Enabled = false end
	end
	-- Jedes Bild. Darf zweimal kommen (Effekte.bild und im Raketenkrieg Rkknall.bild): Beim zweiten Mal ist keine Zeit vergangen
	local zuletzt = 0
	KB.stueckBild = function()
		local jetzt = os.clock()
		local dt = math.clamp(jetzt - zuletzt, 0, 0.05)
		zuletzt = jetzt
		if KB.fliegen <= 0 or dt <= 0 then return end
		local cam = workspace.CurrentCamera
		local auge = if cam then cam.CFrame.Position else Vector3.zero
		local fall = Vector3.new(0, -70 * dt, 0)
		for _, x in stuecke do
			if not x.fliegt then continue end
			local rest = x.bis - jetzt
			if rest <= 0 then
				weg(x)
				continue
			end
			if rest < 0.4 then x.teil.Transparency = 1 - rest / 0.4 end
			if x.dreh > 0 then
				local p = x.lage.Position
				if x.sucht and x.v.Y < 0 then
					-- Ab dem höchsten Punkt: Wo ist unter ihm der Boden? (ein Strahl je Stück)
					x.sucht = false
					local karte = workspace:FindFirstChild("Karte")
					if karte then
						strahl.FilterDescendantsInstances = { karte }
						local hit = workspace:Raycast(p, Vector3.new(0, -60, 0), strahl)
						x.boden = if hit then hit.Position.Y + x.halb else -1e4
					end
				end
				x.v += fall
				local schritt = x.v * dt
				p += schritt
				if x.wand < math.huge then
					x.wand -= Vector3.new(schritt.X, 0, schritt.Z).Magnitude
					if x.wand <= 0 then
						x.v = Vector3.new(x.v.X * -0.35, x.v.Y, x.v.Z * -0.35)
						x.wand = math.huge
					end
				end
				if p.Y < x.boden and x.v.Y < 0 and not x.sucht then
					p = Vector3.new(p.X, x.boden, p.Z)
					if x.spur then x.spur.Enabled = false end
					local flach = Vector3.new(x.v.X, 0, x.v.Z)
					if x.v.Y < -12 then
						x.v = flach * 0.55 + Vector3.new(0, -x.v.Y * 0.32, 0)
						x.dreh *= 0.65
					elseif flach.Magnitude > 2.5 then
						-- rollt aus: Die Drehachse liegt quer zur Richtung
						x.v = flach * math.exp(-5 * dt)
						x.achse = Vector3.yAxis:Cross(flach.Unit)
						x.dreh = math.min(x.dreh, flach.Magnitude / math.max(0.2, x.halb * 2))
						if x.dreh <= 0 then x.dreh = 0.1 end
					else
						x.dreh = 0
						x.liegtAb = jetzt
						x.ausLage = CFrame.new(p) * x.lage.Rotation
						x.zuLage = CFrame.new(p) * CFrame.Angles(0, x.achse.X * 9 + x.achse.Z * 5, 0)
					end
				end
				x.lage = CFrame.new(p) * CFrame.fromAxisAngle(x.achse, x.dreh * dt) * x.lage.Rotation
				x.teil.CFrame = x.lage
				local dicht = (auge - p).Magnitude < 7 -- dicht vor der Kamera verdeckte eine Platte alles
				if dicht ~= x.dicht then
					x.dicht = dicht
					x.teil.LocalTransparencyModifier = if dicht then 1 else 0
				end
			elseif x.liegtAb > 0 then
				local t = math.clamp((jetzt - x.liegtAb) / LIEGEZEIT, 0, 1)
				x.lage = x.ausLage:Lerp(x.zuLage, t * (2 - t))
				x.teil.CFrame = x.lage
				if t >= 1 then x.liegtAb = 0 end
			end
		end
	end
	-- Match vorbei: nichts bleibt liegen
	KB.leeren = function()
		for _, x in stuecke do
			if x.fliegt then weg(x) end
			if x.spur then x.spur:Clear() end
		end
		KB.fliegen = 0
		schubAb, schubZahl = 0, 0
	end
end

return KB
