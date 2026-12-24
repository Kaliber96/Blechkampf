--!strict
-- Portalbild (24.12., zweite Fassung): die drei Portale der Lobby als Maschinen, die einen Strudel festhalten. Der Server stellt nur die dunkle Scheibe
-- in den Rahmen („Portaltiefe“ mit Nummer und Farbe, server/Halle.luau); alles andere baut und bewegt jeder Rechner selbst. Niemand stößt daran.
-- Tiefe: Hinter der Scheibe ist nichts. Feuerwolken und Ringe stürzen aber endlos in die Mitte, werden dabei kleiner und rutschen gegen den Blick des
-- Betrachters (Schichten). Jede blendet weich ein und aus, darum sieht man nie, wo die Schleife von vorn beginnt.
-- Teilchen: Die Quellen sitzen auf den kreisenden Armen – so ziehen die Funken von selbst Spiralen in den Schlund, ohne eine Zeile Rechnung je Teilchen.
-- Jede Spielart wirft ihr eigenes Zeug heraus (STOFFE): Späne, Hülsen, Eis, Asche, Abgas, Sporen …
-- Maschine: ein Kranz aus Stahl, darin eine Kette aus Reißzähnen, die ruckweise weiterklackt, und vier Klauen an Kolben. Alle neun Sekunden holt das Portal
-- Luft, die Klauen gehen auf, schlagen zu, und eine Welle rollt heraus.
-- Es antwortet auf Nähe, auf jede Stimme (eigene stark, fremde schwächer), auf Führung, aufs Hineinlaufen und auf die letzten Sekunden vor dem Start.
-- Flüssig: Teilchen, Randflammen und Lichtlauf bewegt Roblox selbst. Je Bild rechnet nur, was sich wirklich ändert; Farb- und Größenverläufe stehen fest.
-- Höchstens gleichzeitig über alle drei Portale: 450 Teilchen („Hoch“), 200 („Mittel“), 60 („Niedrig“, dort steht alles andere still).
local RunService = game:GetService("RunService")
local Leistung = require(script.Parent.Leistung)

local P = {}
P.AX, P.AY = 7.9, 10.6 -- halbe Breite und halbe Höhe des Ovals (der Rahmen ist innen 17,4 breit und 23,5 hoch)
P.ARME = { 3, 4, 4 } -- Arme je Stufe (Niedrig, Mittel, Hoch)
P.WOLKEN, P.RINGE = { 3, 4, 5 }, { 1, 2, 3 } -- Schichten im Schlund: Feuerwolken und Ringe
P.ZAEHNE = 16
P.TIEFEN = { 1, 0.7, 0.44, 0.24, 0.09 } -- so groß erscheint die Röhre an den Punkten eines Arms, von vorn nach hinten
P.WINDUNG = 2.9 -- so weit dreht sich ein Arm von vorn bis hinten (Bogenmaß)
P.RAND = 8 -- Punkte des zuckenden Fadens am Rand
P.WEIT = 150 -- weiter weg steht alles still
P.HOECHSTENS = { 60, 200, 450 } -- so viele Teilchen gleichzeitig über alle Portale zusammen, auch wenn es überall kracht
P.JE = { 15, 39, 88 } -- davon in Ruhe je Portal, egal welche Spielart; der Rest ist Luft für Schläge
P.STOSS = { 0, 0.45, 1 } -- Stärke eines Schlags je Stufe

local BILD = "rbxasset://textures/particles/"
local FLECK, WELLE, RAUCH = BILD .. "explosion01_implosion_main.dds", BILD .. "explosion01_shockwave_main.dds", BILD .. "smoke_main.dds"
local FLAMME, WIRBEL, FEUER, SPLITTER = BILD .. "fire_main.dds", BILD .. "forcefield_vortex_main.dds", BILD .. "explosion01_core_main.dds", BILD .. "SquareParticle.png"
local WEISS, SCHWARZ = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local STAHL, STAHL2, BLANK = Color3.fromRGB(58, 64, 80), Color3.fromRGB(34, 38, 50), Color3.fromRGB(150, 158, 176)
local PI = math.pi
local rgb = Color3.fromRGB

type Punkt = { a: Attachment, x: number, y: number, rx: number?, ry: number? } -- rx, ry: genaue Richtung (Viertelkreise), sonst aus den Nachbarn
type Arm = { punkte: { Punkt }, kern: { Beam }, hof: { Beam }, winkel: number, dreh: number, weite: number, zweit: boolean }
type Ring = { punkte: { Punkt }, bahn: { Beam } }
type Schicht = { bild: ImageLabel, phase: number, tempo: number, gross: number, dreh: number, schnell: number, dicht: number, u: number, ton: number }
type Quelle = { e: ParticleEmitter, rate: number, leben: number, stoss: number, nur: string? } -- leben: im Mittel; stoss: so viele bei einer Druckwelle; nur: „fuehrt“
type Klaue = { teile: { BasePart }, lage: { CFrame }, basis: CFrame, hub: number, tempo: number, stand: number, warte: number, funken: ParticleEmitter? }
export type Portal = {
	nr: number, tief: BasePart, farbe: Color3, basis: CFrame, ordner: Folder, gui: SurfaceGui, kernbild: ImageLabel, auge: ImageLabel, schichten: { Schicht }, arme: { Arm },
	rand: { Ring }, flammen: { Beam }, quellen: { Quelle }, stoffe: { Quelle }, modus: string?, mund: Part, boden: Part, stoss: ParticleEmitter?,
	riss: ParticleEmitter?, blitz: PointLight?, schein: Beam?, lauf: { Beam }, zaehne: { BasePart }, fugen: { BasePart }, fugenstand: { number }, klauen: { Klaue },
	dreh: number, sog: number, puls: number, nah: number, schub: number, hell: number, fuehrung: number, laden: number, ruhe: number, kette: number, kettenstand: number,
	zeit: number, runde: number, u: number, drin: boolean, zuletzt: number, menge: number, fliegen: number, ebene: number, glut: number, zahn: { CFrame },
}
P.portale = {} :: { Portal }
P.schritte = 0 -- (für die Prüfung)

local lobby: Instance? = nil
local stufe = 0
local ordner: Folder? = nil
local meine: any = nil
local offen: { BasePart } = {} -- Scheiben, deren Portal noch gebaut werden muss
local stimmen: { [number]: number }? = nil -- letzter Stand der Abstimmung
local fuehrend: { [number]: boolean } = {}
local wahl: { [number]: string } = {} -- Spielart je Portal
local countdown = 0 -- 0 = kein Start in Sicht … 1 = gleich geht es los

local function reihe(...: number): NumberSequence -- Zeit, Wert, Zeit, Wert …
	local l, w = {}, { ... }
	for i = 1, #w, 2 do table.insert(l, NumberSequenceKeypoint.new(w[i], w[i + 1])) end
	return NumberSequence.new(l)
end
local function farben(...: Color3): ColorSequence -- gleichmäßig verteilt
	local l, w = {}, { ... }
	for i, f in w do table.insert(l, ColorSequenceKeypoint.new((i - 1) / (#w - 1), f)) end
	return ColorSequence.new(l)
end
-- Das Flammenbild ist von Haus aus gelbbraun: Damit Blau blau bleibt und Grün nicht gelb wird, bekommt es die Gegenfarbe
local function glutton(f: Color3): Color3
	return Color3.new(f.R * 0.68, f.G * 0.82, f.B)
end
local function weich(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function traeger(name: string, cf: CFrame, groesse: Vector3, eltern: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size, p.CFrame = groesse, cf
	p.Parent = eltern
	return p
end
local function eisen(name: string, cf: CFrame, groesse: Vector3, farbe: Color3, stoff: Enum.Material, eltern: Instance, form: Enum.PartType?): Part
	local p = traeger(name, cf, groesse, eltern)
	p.Transparency = 0
	p.Color, p.Material = farbe, stoff
	if form then p.Shape = form end
	return p
end

local function bild(eltern: Instance, name: string, textur: string, farbe: Color3, durch: number, ebene: number): ImageLabel
	local b = Instance.new("ImageLabel")
	b.Name = name
	b.BackgroundTransparency = 1
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromScale(0.5, 0.5)
	b.Image, b.ImageColor3, b.ImageTransparency = textur, farbe, durch
	b.ZIndex = ebene
	b.Parent = eltern
	return b
end

local function punkt(an: BasePart, z: number): Punkt
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(0, 0, z)
	a.Parent = an
	return { a = a, x = 0, y = 0 }
end

local function strahl(an: BasePart, a: Attachment, b: Attachment, breit0: number, breit1: number, farbe: ColorSequence, durch: NumberSequence, textur: string?, laenge: number?, tempo: number?): Beam
	local s = Instance.new("Beam")
	s.Attachment0, s.Attachment1 = a, b
	s.Width0, s.Width1 = breit0, breit1
	s.Color, s.Transparency = farbe, durch
	s.LightEmission, s.LightInfluence = 1, 0
	s.FaceCamera = false -- flach in der Ebene des Portals: Zur Kamera gedreht klafften an jeder Nahtstelle Kerben
	s.Segments = 10
	s.Brightness = 1.35
	if textur then
		s.Texture, s.TextureMode, s.TextureLength, s.TextureSpeed = textur, Enum.TextureMode.Wrap, laenge or 4, if Leistung.stufe > 1 then tempo or 1 else 0
	end
	s.Parent = an
	return s
end

-- Alle Punkte stehen fest: Lage und Richtung in einem Rutsch setzen. Die Richtung zeigt zum Nachbarn, so geht eine Bahn ohne Knick in die nächste über.
local ZACHSE = Vector3.new(0, 0, 1)
local function legen(l: { Punkt }, z: number, rund: boolean, bahnen: { { Beam } })
	local n = #l
	for i, p in l do
		local rx, ry = p.rx, p.ry
		if not rx or not ry then
			local vor = l[if i > 1 then i - 1 elseif rund then n else 1]
			local nach = l[if i < n then i + 1 elseif rund then 1 else n]
			rx, ry = nach.x - vor.x, nach.y - vor.y
		end
		local w = math.sqrt(rx :: number * rx :: number + ry :: number * ry :: number)
		local c, s = 1, 0
		if w > 1e-6 then c, s = rx :: number / w, ry :: number / w end
		p.a.CFrame = CFrame.fromMatrix(Vector3.new(p.x, p.y, z), Vector3.new(c, s, 0), Vector3.new(-s, c, 0), ZACHSE)
	end
	for i = 1, #bahnen[1] do
		local a, e = l[i], l[i % n + 1]
		-- Viertelkreis: Die Griffe sind 0,5523 mal so lang wie der Halbmesser an dieser Stelle; sonst ein gutes Drittel des Wegs
		local g0, g1
		if a.rx then
			g0 = 0.5523 * math.sqrt((a.rx :: number) ^ 2 + (a.ry :: number) ^ 2)
			g1 = 0.5523 * math.sqrt((e.rx :: number) ^ 2 + (e.ry :: number) ^ 2)
		else
			g0 = math.sqrt((e.x - a.x) ^ 2 + (e.y - a.y) ^ 2) * 0.36
			g1 = g0
		end
		for _, b in bahnen do
			local s = b[i]
			s.CurveSize0, s.CurveSize1 = g0, g1
		end
	end
end

-- ---------- Teilchen ----------
-- Zweite Farbe eines Portals, solange seine Spielart unbekannt ist
local function nachbar(f: Color3): Color3
	local h, s, v = f:ToHSV()
	-- Grün zieht ins Gelbe, Türkis ins Violette, Rot ins Orange
	return Color3.fromHSV((h + (if h < 0.05 or h > 0.95 then 0.085 elseif h < 0.45 then -0.17 else 0.27)) % 1, s * 0.92, v)
end

local function quelle(liste: { Quelle }, name: string, an: Instance, textur: string, rate: number, leben0: number, leben1: number, stoss: number, setzen: (ParticleEmitter) -> (), nur: string?): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = textur
	e.LightEmission, e.LightInfluence = 1, 0
	e.EmissionDirection = Enum.NormalId.Back -- heraus, zur Mitte der Halle
	e.Rotation = NumberRange.new(0, 360)
	e.Lifetime = NumberRange.new(leben0, leben1)
	e.Rate = 0 -- setzt P.mengen
	setzen(e)
	e.Parent = an
	table.insert(liste, { e = e, rate = rate, leben = (leben0 + leben1) / 2, stoss = stoss, nur = nur })
	return e
end
-- kurze Striche in Flugrichtung
local function striche(e: ParticleEmitter, lang: number)
	e.Orientation = Enum.ParticleOrientation.VelocityParallel
	e.Rotation, e.Squash = NumberRange.new(0), reihe(0, lang, 1, lang * 0.6)
end
local function wurf(e: ParticleEmitter, v0: number, v1: number, streu: number, zug: Vector3, bremse: number, dreh: number)
	e.Speed, e.SpreadAngle, e.Acceleration, e.Drag, e.RotSpeed = NumberRange.new(v0, v1), Vector2.new(streu, streu), zug, bremse, NumberRange.new(-dreh, dreh)
end

-- Was jede Spielart aus dem Portal wirft. f: Farbe des Portals; mund: Fläche, aus der es kommt
type Stoff = { zweit: Color3, werfen: (l: { Quelle }, mund: Part, f: Color3) -> () }
local STOFFE: { [string]: Stoff } = {
	-- Deathmatch: glühende Metallspäne regnen heraus, Glut steigt auf
	dm = { zweit = rgb(255, 116, 26), werfen = function(l, mund, _)
		quelle(l, "Spaene", mund, FLECK, 24, 1, 1.7, 12, function(e)
			wurf(e, 9, 18, 42, Vector3.new(0, -15, 0), 0.6, 0)
			striche(e, 1.9)
			e.Size, e.Transparency = reihe(0, 0, 0.08, 1.5, 0.7, 1, 1, 0.15), reihe(0, 0, 0.8, 0.1, 1, 1)
			e.Color = farben(rgb(255, 238, 190), rgb(255, 150, 50), rgb(170, 40, 16))
			e.Brightness = 2
		end)
		quelle(l, "Glut", mund, FLECK, 10, 1.8, 2.8, 6, function(e)
			wurf(e, 3, 8, 36, Vector3.new(0, 1.3, 0), 0.7, 0)
			e.Size, e.Transparency = reihe(0, 0, 0.15, 1.5, 0.6, 1, 1, 0), reihe(0, 0, 0.7, 0.15, 1, 1)
			e.Color = farben(rgb(255, 214, 130), rgb(255, 92, 20))
			e.Brightness = 1.6
		end)
	end },
	-- Team-Deathmatch: Von links stürmt Rot, von rechts Blau, vor dem Schlund prallen sie aufeinander
	tdm = { zweit = rgb(64, 124, 255), werfen = function(l, mund, _)
		for i, s in { -1, 1 } do
			local a = Instance.new("Attachment")
			a.Name = "Seite"
			a.CFrame = CFrame.lookAt(Vector3.new(s * 7.4, -2.5, 0.4), Vector3.new(-s * 3, 0, 4.5))
			a.Parent = mund
			local ton = if i == 1 then rgb(255, 46, 40) else rgb(60, 120, 255)
			quelle(l, if i == 1 then "Rot" else "Blau", a, FLECK, 26, 0.8, 1.3, 9, function(e)
				e.EmissionDirection = Enum.NormalId.Front
				wurf(e, 9, 14, 24, Vector3.new(0, -3.5, 0), 0.5, 0)
				striche(e, 1.5)
				e.Size, e.Transparency = reihe(0, 0, 0.12, 1.8, 1, 0.3), reihe(0, 0, 0.7, 0.2, 1, 1)
				e.Color = farben(ton:Lerp(WEISS, 0.35), ton)
				e.Brightness = 1.8
			end)
			quelle(l, "Pulver", a, RAUCH, 5, 1.4, 2, 2, function(e)
				e.EmissionDirection = Enum.NormalId.Front
				wurf(e, 6, 10, 30, Vector3.zero, 1, 40)
				e.Size, e.Transparency = reihe(0, 1.4, 1, 6), reihe(0, 1, 0.2, 0, 1, 1)
				e.Color = ColorSequence.new(ton)
			end)
		end
	end },
	-- Gun Game: Hülsen fliegen heraus und fallen, dazwischen zieht Pulverdampf
	gg = { zweit = rgb(255, 186, 62), werfen = function(l, mund, _)
		quelle(l, "Huelsen", mund, SPLITTER, 11, 0.9, 1.4, 9, function(e)
			wurf(e, 9, 16, 34, Vector3.new(0, -26, 0), 0.3, 620)
			e.Size, e.Squash = reihe(0, 0, 0.05, 0.85, 1, 0.7), reihe(0, 1.9, 1, 1.9)
			e.Color = farben(rgb(255, 236, 160), rgb(236, 168, 56), rgb(150, 92, 28))
			e.LightEmission, e.Brightness = 0.35, 1.5
		end)
		quelle(l, "Muendungsfunken", mund, FLECK, 19, 0.5, 0.9, 12, function(e)
			wurf(e, 14, 26, 30, Vector3.new(0, -9, 0), 1.2, 0)
			striche(e, 2.2)
			e.Size, e.Transparency = reihe(0, 0, 0.1, 1.5, 1, 0.2), reihe(0, 0, 0.7, 0.2, 1, 1)
			e.Color = farben(rgb(255, 246, 200), rgb(255, 176, 48))
			e.Brightness = 2
		end)
		quelle(l, "Pulverdampf", mund, RAUCH, 10, 1.6, 2.4, 5, function(e)
			wurf(e, 3, 6, 30, Vector3.new(0, 1.2, 0), 1.1, 36)
			e.Size, e.Transparency = reihe(0, 1.6, 1, 6.5), reihe(0, 1, 0.2, 0, 1, 1)
			e.Color = farben(rgb(255, 214, 140), rgb(150, 140, 128))
			e.LightEmission = 0.5
		end)
	end },
	-- Blitz (schnelle Runde): Eissplitter schießen heraus und bremsen in der Luft, Frostnebel kriecht nach unten
	bz = { zweit = rgb(104, 170, 255), werfen = function(l, mund, _)
		quelle(l, "Eissplitter", mund, FLECK, 28, 0.9, 1.6, 16, function(e)
			wurf(e, 16, 28, 38, Vector3.new(0, -2, 0), 2.6, 0)
			striche(e, 2.4) -- lange Nadeln, die in der Luft stehen bleiben und schmelzen
			e.Size, e.Transparency = reihe(0, 0, 0.06, 1.9, 0.6, 1.3, 1, 0.1), reihe(0, 0, 0.7, 0.1, 1, 1)
			e.Color = farben(WEISS, rgb(150, 220, 255), rgb(70, 150, 255))
			e.Brightness = 1.7
		end)
		quelle(l, "Frostnebel", mund, RAUCH, 9, 2, 2.8, 4, function(e)
			wurf(e, 3, 6, 26, Vector3.new(0, -3.4, 0), 1, 30)
			e.Size, e.Transparency = reihe(0, 1.6, 1, 6.5), reihe(0, 1, 0.2, 0.1, 1, 1)
			e.Color = farben(rgb(200, 232, 255), rgb(96, 160, 235))
		end)
	end },
	-- Klassik (Runden mit Fähigkeiten): glimmende Asche steigt, violette Schleier wehen
	kl = { zweit = rgb(158, 72, 255), werfen = function(l, mund, _)
		quelle(l, "Asche", mund, FLECK, 17, 2, 3, 12, function(e)
			wurf(e, 4, 9, 38, Vector3.new(0.6, 0.8, 0), 0.8, 240)
			e.Size, e.Squash = reihe(0, 0, 0.1, 1.5, 0.35, 0.8, 0.6, 1.3, 0.8, 0.6, 1, 0), reihe(0, 1.4, 0.35, -0.8, 0.6, 1.4, 1, -0.8) -- Flocken, die im Fallen kippen
			e.Color = farben(rgb(238, 206, 255), rgb(176, 84, 255), rgb(96, 24, 190))
			e.Brightness = 1.8
		end)
		quelle(l, "Schleier", mund, FLAMME, 9, 1.4, 2.2, 5, function(e)
			wurf(e, 4, 7, 24, Vector3.new(0, 1.4, 0), 0.6, 50)
			e.Size, e.Transparency = reihe(0, 1.6, 1, 6.4), reihe(0, 1, 0.25, 0.35, 1, 1)
			e.Color = farben(rgb(170, 140, 255), rgb(96, 34, 255))
			e.Brightness = 4
		end)
	end },
	-- Raketenkrieg: Triebwerksfeuer schlägt unten heraus, dicker Rauch wälzt sich über den Boden
	rk = { zweit = rgb(255, 128, 36), werfen = function(l, mund, _)
		local a = traeger("Duese", mund.CFrame * CFrame.new(0, -4.1, 0) * CFrame.Angles(0.5, 0, 0), Vector3.new(8, 1.2, 0.2), mund) -- schräg nach unten
		quelle(l, "Abgas", a, RAUCH, 15, 1.8, 2.6, 7, function(e)
			wurf(e, 9, 14, 38, Vector3.new(0, 2.2, 0), 1.7, 60)
			e.Size, e.Transparency = reihe(0, 1.6, 0.3, 4.4, 1, 8), reihe(0, 0.5, 0.15, 0, 0.6, 0.3, 1, 1)
			e.Color = farben(rgb(255, 176, 84), rgb(214, 150, 112), rgb(150, 138, 144), rgb(112, 108, 120))
			e.LightEmission, e.Brightness = 0.25, 1.5
		end)
		quelle(l, "Triebwerk", a, FEUER, 26, 0.35, 0.65, 10, function(e)
			wurf(e, 12, 19, 26, Vector3.zero, 1.2, 200)
			e.Size, e.Transparency = reihe(0, 2, 0.25, 4.6, 1, 1), reihe(0, 0, 0.6, 0.15, 1, 1)
			e.Color = farben(rgb(255, 250, 220), rgb(255, 190, 110), rgb(255, 96, 40))
			e.Brightness = 2.4
		end)
		quelle(l, "Funken", a, FLECK, 14, 0.7, 1.2, 12, function(e)
			wurf(e, 14, 26, 42, Vector3.new(0, -16, 0), 0.6, 0)
			striche(e, 2)
			e.Size = reihe(0, 0.7, 1, 0.1)
			e.Color = farben(rgb(255, 240, 190), rgb(255, 120, 30))
			e.Brightness = 2
		end)
	end },
	-- Zombies: Sporen schweben träge in die Halle, giftiger Nebel sinkt aus dem Schlund
	zm = { zweit = rgb(150, 255, 40), werfen = function(l, mund, _)
		quelle(l, "Sporen", mund, FLECK, 10.5, 3, 4.6, 12, function(e)
			wurf(e, 4, 10, 44, Vector3.new(0, 0.5, 0), 1, 0)
			e.Size = reihe(0, 0, 0.12, 1, 0.4, 1.7, 0.55, 1.1, 0.75, 1.8, 1, 0) -- sie pumpen im Flug
			e.Transparency = reihe(0, 0.2, 0.8, 0.2, 1, 1)
			e.Color = farben(rgb(236, 255, 150), rgb(134, 236, 40), rgb(40, 130, 24))
			e.Brightness = 1.7
		end)
		quelle(l, "Giftnebel", mund, RAUCH, 7, 2.4, 3.4, 4, function(e)
			wurf(e, 2, 5, 26, Vector3.new(0, -1.9, 0), 0.8, 26)
			e.Size, e.Transparency = reihe(0, 1.8, 1, 7.5), reihe(0, 1, 0.2, 0, 1, 1)
			e.Color = farben(rgb(168, 255, 60), rgb(40, 120, 30))
			e.LightEmission = 0.8
		end)
	end },
}

-- Farben des Schlunds: die des Portals (sie steht auch auf seinem Schild) und die der Spielart
local function toenen(p: Portal, zweit: Color3)
	for _, s in p.schichten do
		s.bild.ImageColor3 = if s.ton == 0 then glutton(p.farbe:Lerp(WEISS, 0.12)) elseif s.ton == 1 then glutton(zweit:Lerp(WEISS, 0.12)) else p.farbe:Lerp(zweit, 0.25):Lerp(WEISS, 0.3):Lerp(SCHWARZ, 0.4)
	end
	for _, arm in p.arme do
		local f = if arm.zweit then zweit else p.farbe
		for k, b in arm.kern do b.Color = ColorSequence.new(f:Lerp(WEISS, 0.15 + (k - 1) * 0.15), f:Lerp(WEISS, 0.15 + k * 0.15)) end
		for _, b in arm.hof do b.Color = ColorSequence.new(glutton(f:Lerp(WEISS, 0.12))) end
	end
	for i, b in p.flammen do b.Color = ColorSequence.new(glutton((if i <= 4 then p.farbe else zweit):Lerp(WEISS, 0.15))) end
	p.kernbild.ImageColor3 = p.farbe:Lerp(zweit, 0.3):Lerp(WEISS, 0.25):Lerp(SCHWARZ, 0.5)
	for _, q in p.quellen do
		local n = q.e.Name
		if n == "Sog" then q.e.Color = farben(p.farbe:Lerp(WEISS, 0.8), p.farbe:Lerp(zweit, 0.4):Lerp(WEISS, 0.3), zweit)
		elseif n == "Lohe" then q.e.Color = farben(glutton(p.farbe:Lerp(WEISS, 0.4)), glutton(zweit))
		elseif n == "Bodennebel" then q.e.Color = farben(p.farbe, zweit:Lerp(SCHWARZ, 0.3)) end
	end
end

-- Spielart dieses Portals: Alte Quellen versiegen (was noch fliegt, fliegt zu Ende), neue springen an
local function themaSetzen(p: Portal, modus: string?)
	if p.modus == modus and #p.stoffe > 0 then return end
	p.modus = modus
	for _, q in p.stoffe do
		q.e.Enabled = false
		task.delay(5, function() q.e:Destroy() end)
	end
	table.clear(p.stoffe)
	local st = if modus then STOFFE[modus] else nil
	toenen(p, if st then st.zweit else nachbar(p.farbe))
	local w = st or STOFFE.dm
	w.werfen(p.stoffe, p.mund, p.farbe)
	if Leistung.stufe <= 1 then -- „Niedrig“: nur das Kennzeichen der Spielart
		for i = #p.stoffe, 1, -1 do if i > 2 then p.stoffe[i].e:Destroy(); table.remove(p.stoffe, i) end end
	end
	p.menge = -1
end

-- ---------- Bauen ----------
local function ring(an: BasePart, zahl: number, z: number, breit: number, farbe: Color3, durch: number, textur: string?, laenge: number?, tempo: number?): Ring
	local r: Ring = { punkte = {}, bahn = {} }
	for i = 1, zahl do r.punkte[i] = punkt(an, z) end
	for i = 1, zahl do r.bahn[i] = strahl(an, r.punkte[i].a, r.punkte[i % zahl + 1].a, breit, breit, ColorSequence.new(farbe), NumberSequence.new(durch), textur, laenge, tempo) end
	return r
end
-- genaues Oval aus vier Vierteln, liegt für immer fest
local function oval(r: Ring, z: number, ax: number, ay: number)
	for k, q in r.punkte do
		local w = k * PI / 2
		q.x, q.y, q.rx, q.ry = math.cos(w) * ax, math.sin(w) * ay, -math.sin(w) * ax, math.cos(w) * ay
	end
	legen(r.punkte, z, true, { r.bahn })
	for _, b in r.bahn do b.Segments = 16 end
end

-- Die Maschine um das Oval: Kranz, Zahnkette, vier Klauen an Kolben. Lokale Achsen wie basis: X rechts, Y hoch, +Z zur Halle
local function maschine(p: Portal, eltern: Instance, s: number)
	local ganz = s >= 2 -- „Niedrig“: nur, was die Form ausmacht
	local n = 16
	for i = 0, n - 1 do
		local w0, w1 = (i + 0.04) * 2 * PI / n, (i + 0.96) * 2 * PI / n
		local a, b = Vector3.new(math.cos(w0) * 8.75, math.sin(w0) * 11.4, 0), Vector3.new(math.cos(w1) * 8.75, math.sin(w1) * 11.4, 0)
		local laengs = (b - a).Unit
		local aussen = laengs:Cross(ZACHSE)
		local cf = p.basis * CFrame.fromMatrix((a + b) / 2 + Vector3.new(0, 0, 0.55), laengs, -aussen, ZACHSE)
		local lang = (b - a).Magnitude
		eisen("Kranz", cf, Vector3.new(lang, 1.5, if i % 2 == 0 then 1.5 else 1.15), if i % 2 == 0 then STAHL else STAHL2, if i % 2 == 0 then Enum.Material.Metal else Enum.Material.DiamondPlate, eltern)
		-- Fuge, in der die Ladung um den Kranz läuft
		if ganz and (i % 4 == 1 or i % 4 == 2) then
			table.insert(p.fugen, eisen("Fuge", cf * CFrame.new(0, -0.1, if i % 2 == 0 then 0.78 else 0.6), Vector3.new(lang * 0.62, 0.26, 0.1), p.farbe, Enum.Material.Neon, eltern))
		end
	end
	for i = 1, P.ZAEHNE do
		p.zaehne[i] = eisen("Zahn", p.basis, Vector3.new(0.7, 1.6, 1.8), BLANK:Lerp(STAHL, 0.25), Enum.Material.Metal, eltern, Enum.PartType.Wedge)
		p.zahn[i] = CFrame.new()
	end
	for i, e in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do
		local fuss = Vector3.new(e[1] * 7.9 * math.cos(0.9), e[2] * 10.6 * math.sin(0.9), 1.5) -- hier greift die Klaue über den Kranz
		local weg = (Vector3.new(e[1] * 8.3, e[2] * 11.1, 1.5) - fuss)
		local d = weg.Unit
		local quer = d:Cross(ZACHSE)
		local cf = p.basis * CFrame.fromMatrix(fuss, quer, d, quer:Cross(d)) -- Y zeigt hinaus zur Ecke
		local lang = weg.Magnitude
		if ganz then
			eisen("Lager", cf * CFrame.new(0, lang, -0.3), Vector3.new(2.6, 1.5, 2), STAHL2, Enum.Material.DiamondPlate, eltern)
			eisen("Huelse", cf * CFrame.new(0, lang - 1.1, 0) * CFrame.Angles(0, 0, PI / 2), Vector3.new(1.5, 1.25, 1.25), STAHL, Enum.Material.Metal, eltern, Enum.PartType.Cylinder)
		end
		local k: Klaue = { teile = {}, lage = {}, basis = cf, hub = 0.25, tempo = 0, stand = -9, warte = 0 }
		local function dran(name: string, lage: CFrame, g: Vector3, f: Color3, m: Enum.Material, form: Enum.PartType?)
			table.insert(k.teile, eisen(name, cf * lage, g, f, m, eltern, form))
			table.insert(k.lage, lage)
		end
		if ganz then dran("Kolben", CFrame.new(0, 1.9, 0) * CFrame.Angles(0, 0, PI / 2), Vector3.new(2.2, 0.62, 0.62), BLANK, Enum.Material.Metal, Enum.PartType.Cylinder) end
		dran("Klaue", CFrame.new(0, 0.75, 0), Vector3.new(3.1, 1.15, 1.7), STAHL, Enum.Material.Metal)
		for _, q in { -1, 1 } do -- Zinken: spitz nach innen
			dran("Zinke", CFrame.fromMatrix(Vector3.new(q * 1.05, -0.95, 0.35), Vector3.new(0, 0, q), Vector3.new(-q, 0, 0), Vector3.new(0, 1, 0)), Vector3.new(0.9, 1, 2.4), BLANK, Enum.Material.Metal, Enum.PartType.Wedge)
		end
		if ganz then dran("Klauenlicht", CFrame.new(0, 0.75, 0.9), Vector3.new(1.9, 0.24, 0.1), p.farbe, Enum.Material.Neon) end
		if ganz then -- Metall auf Metall: Funken beim Zuschlagen
			local a = Instance.new("Attachment")
			a.CFrame = CFrame.new(fuss)
			a.Parent = p.mund
			local l: { Quelle } = {}
			k.funken = quelle(l, "Schlagfunken", a, FLECK, 0, 0.4, 0.8, 0, function(q)
				wurf(q, 9, 22, 70, Vector3.new(0, -26, 0), 0.8, 0)
				striche(q, 2)
				q.Size, q.Color, q.Brightness = reihe(0, 0.75, 1, 0.08), farben(rgb(255, 246, 214), rgb(255, 140, 40)), 2
			end)
		end
		p.klauen[i] = k
	end
end

local function bauen(tief: BasePart, nr: number, farbe: Color3, eltern: Folder): Portal
	local s = Leistung.stufe
	local o = Instance.new("Folder")
	o.Name = "Portal" .. nr
	-- die Vorderseite der Scheibe zeigt zur Mitte der Halle (+Z der Scheibe)
	local basis = tief.CFrame * CFrame.new(0, 0, tief.Size.Z / 2 + 0.05)
	local p: Portal = { nr = nr, tief = tief, farbe = farbe, basis = basis, ordner = o, schichten = {}, arme = {}, rand = {}, flammen = {}, quellen = {}, stoffe = {}, lauf = {},
		zaehne = {}, fugen = {}, fugenstand = {}, klauen = {}, zahn = {}, dreh = nr * 2.1, sog = nr * 0.37, puls = nr * 1.3, nah = 0, schub = 0, hell = 0, fuehrung = 0, laden = 0, ruhe = 0,
		kette = nr * 0.3, kettenstand = -9, zeit = nr * 3.1, runde = 8.2 + nr * 0.9, u = -1, drin = false, zuletzt = -9, menge = -1, fliegen = 0, ebene = 1000000, glut = -1 } :: any

	-- Schlund: Bilder auf einer quadratischen Leinwand, die Fläche zieht sie zum Oval
	local wand = traeger("Portalgrund", basis, Vector3.new(P.AX * 2, P.AY * 2, 0.05), o)
	local g = Instance.new("SurfaceGui")
	g.Name = "Schein"
	g.AutoLocalize = false
	g.Face = Enum.NormalId.Back
	g.SizingMode, g.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(512, 512)
	g.LightInfluence, g.Brightness = 0, 3.2
	g.ClipsDescendants = true
	g.Parent = wand
	p.gui = g
	local grund = bild(g, "Grund", FLECK, farbe:Lerp(SCHWARZ, 0.8), 0.2, 1)
	grund.Size = UDim2.fromScale(0.98, 0.98)
	local function schicht(textur: string, i: number, zahl: number, tempo: number, gross: number, schnell: number, dicht: number, ton: number)
		p.ebene -= 1
		local b = bild(g, "Schicht", textur, farbe, 1, p.ebene)
		table.insert(p.schichten, { bild = b, phase = i / zahl + tempo * 0.13, tempo = tempo, gross = gross, dreh = i * 137, schnell = schnell, dicht = dicht, u = -1, ton = ton })
	end
	for i = 1, P.WOLKEN[s] do schicht(FLAMME, i, P.WOLKEN[s], 1, 0.94, -1, 0.95, i % 2) end
	for i = 1, P.RINGE[s] do schicht(WIRBEL, i, P.RINGE[s], 1.35, 0.98, -1.6, 0.9, 2) end
	for _, x in p.schichten do x.bild.ZIndex = 1000001 + math.floor((p.sog * x.tempo + x.phase) % 1 * 1000) end -- was tiefer steckt, liegt von Anfang an oben (auf „Niedrig“ bleibt es so)
	p.kernbild = bild(g, "Kern", FLECK, WEISS, 0, 2000000)
	p.auge = bild(g, "Auge", FLECK, SCHWARZ, 0, 2000001) -- mitten im Glühen ein schwarzes Loch

	p.mund = traeger("Portalmund", basis * CFrame.new(0, -3, 0.6), Vector3.new(8.5, 10, 0.2), o)
	local netz = traeger("Portalarme", basis, Vector3.new(1, 1, 0.1), o)
	-- Arme: ein glühender Faden, um den Flammen in die Tiefe strömen
	local zahl = P.ARME[s]
	for i = 1, zahl do
		local zweit = i % 2 == 0
		local breit = if zweit then 0.7 else 1
		local arm: Arm = { punkte = {}, kern = {}, hof = {}, winkel = i * 2 * PI / zahl, dreh = if zweit then 0.3 else 0, weite = if zweit then 0.9 else 0.98, zweit = zweit }
		local z = 0.12 + i * 0.03
		for k = 1, #P.TIEFEN do arm.punkte[k] = punkt(netz, z) end
		for k = 1, #P.TIEFEN - 1 do
			local t0, t1 = P.TIEFEN[k], P.TIEFEN[k + 1]
			-- außen läuft der Arm dünn aus, in der Mitte ist er am kräftigsten, nach hinten wird er wieder schmal
			local function dick(gr: number): number return (0.06 + math.sin(math.min(1, (1.02 - gr) * 1.5) * PI) * 0.46 + gr * 0.08) * breit end
			local a, e = arm.punkte[k].a, arm.punkte[k + 1].a
			arm.kern[k] = strahl(netz, a, e, dick(t0), dick(t1), ColorSequence.new(farbe), if k == 1 then reihe(0, 1, 0.6, 0.5, 1, 0.3) elseif k == #P.TIEFEN - 1 then reihe(0, 0.3, 1, 1) else NumberSequence.new(0.3))
			local h = strahl(netz, a, e, (0.9 + 4.7 * t0) * breit, (0.9 + 4.7 * t1) * breit, ColorSequence.new(farbe), if k == 1 then reihe(0, 1, 0.55, 0.1, 1, 0) else reihe(0, (k - 2) * 0.28, 1, (k - 1) * 0.28), FLAMME, 1, 0.9)
			h.TextureMode = Enum.TextureMode.Stretch -- genau eine Bildlänge je Stück: Sonst reißt die Flamme an jeder Nahtstelle hart ab (jede Bahn fängt ihr Bild von vorn an)
			h.Brightness = 6
			arm.hof[k] = h
		end
		p.arme[i] = arm
		if s >= 2 then
			-- Funken: Die Quelle kreist mit dem Arm, jeder Funke fliegt geradeaus nach innen – zusammen ergibt das den Wirbel
			quelle(p.quellen, "Sog", arm.punkte[1].a, FLECK, 8.5, 0.75, 1.1, 6, function(q)
				q.EmissionDirection = Enum.NormalId.Right
				wurf(q, 7, 11, 13, Vector3.zero, 0.2, 0)
				striche(q, 2)
				q.Size, q.Transparency = reihe(0, 0, 0.12, 1.7, 1, 0.2), reihe(0, 0.5, 0.15, 0, 0.8, 0.1, 1, 1)
				q.Brightness = 2.4
			end)
			if s >= 3 then
				quelle(p.quellen, "Lohe", arm.punkte[2].a, FLAMME, 3.4, 0.5, 0.8, 3, function(q) -- Flammenballen, die sich vom Arm lösen
					q.EmissionDirection = Enum.NormalId.Right
					wurf(q, 3, 6, 20, Vector3.zero, 0, 90)
					q.Size, q.Transparency = reihe(0, 2, 0.4, 4, 1, 1.2), reihe(0, 1, 0.3, 0.1, 1, 1)
					q.Brightness = 3
				end)
			end
		elseif i == 1 then
			quelle(p.quellen, "Sog", p.mund, FLECK, 24, 0.9, 1.3, 0, function(q)
				wurf(q, 1, 3, 40, Vector3.zero, 0, 0)
				q.Size, q.Transparency = reihe(0, 0, 0.3, 0.8, 1, 0), reihe(0, 0.1, 1, 0.6)
			end)
		end
	end

	-- Rand: eine weiße Naht, zwei Flammenkränze, die gegeneinander laufen, und ein Faden, der ständig zuckt
	local kranz = traeger("Portalrand", basis, Vector3.new(1, 1, 0.1), o)
	oval(ring(kranz, 4, 0.3, 0.2, farbe:Lerp(WEISS, 0.75), 0), 0.3, P.AX, P.AY)
	for i = 1, if s >= 2 then 2 else 1 do
		local r = ring(kranz, 4, 0.3 + i * 0.03, if i == 1 then 3.4 else 2.3, farbe, 0, FLAMME, 1, if i == 1 then 0.35 else -0.5)
		oval(r, 0.3 + i * 0.03, P.AX - 0.25, P.AY - 0.25)
		local viertel = PI / 2 * math.sqrt(((P.AX - 0.25) ^ 2 + (P.AY - 0.25) ^ 2) / 2) * 0.9943 -- Länge eines Viertels: zwei bzw. drei ganze Bilder, sonst eine harte Kante oben, unten und an den Seiten
		for _, b in r.bahn do
			b.TextureLength = viertel / (i + 1)
			b.Brightness = 4
			table.insert(p.flammen, b)
		end
	end
	if s >= 3 then p.rand[1] = ring(kranz, P.RAND, 0.4, 0.13, farbe:Lerp(WEISS, 0.8), 0.05) end

	-- Licht läuft in den Leuchtkanten des Rahmens hoch und trifft sich oben in der Mitte
	local function kante(x0: number, y0: number, x1: number, y1: number)
		local a, b = punkt(kranz, 0).a, punkt(kranz, 0).a
		a.CFrame, b.CFrame = CFrame.new(x0, y0, 2.4), CFrame.new(x1, y1, 2.4)
		local l = strahl(kranz, a, b, 1.5, 1.5, ColorSequence.new(farbe:Lerp(WEISS, 0.7)), NumberSequence.new(0), FLECK, 7.5, 1.1)
		l.FaceCamera, l.Brightness, l.Segments = true, 2.2, 1
		table.insert(p.lauf, l)
	end
	if s >= 2 then
		for _, x in { -9, 9 } do
			kante(x, -11, x, 11)
			kante(x, 11.5, 0, 11.5)
		end
	end

	-- Boden: Der Schein fällt aus dem Schlund auf die Trittfläche (Punkte in der Ebene des Trägers, darum ist er flach gekippt)
	p.boden = traeger("Portalboden", tief.CFrame * CFrame.new(0, -12 + 0.68, 6.6) * CFrame.Angles(-PI / 2, 0, 0), Vector3.new(11, 11, 0.05), o)
	local a, b = punkt(p.boden, 0.03).a, punkt(p.boden, 0.03).a
	a.CFrame, b.CFrame = CFrame.new(0, 6.4, 0.03) * CFrame.Angles(0, 0, -PI / 2), CFrame.new(0, -13, 0.03) * CFrame.Angles(0, 0, -PI / 2)
	local licht = strahl(p.boden, a, b, 15, 26, ColorSequence.new(farbe:Lerp(WEISS, 0.15)), reihe(0, 0.55, 0.35, 0.82, 1, 1), nil)
	licht.Segments, licht.Brightness = 6, 0.9
	p.schein = licht

	maschine(p, o, s)
	if s >= 2 then
		quelle(p.quellen, "Bodennebel", p.boden, RAUCH, 2.4, 2.4, 3.6, 5, function(q)
			wurf(q, 0.3, 1.2, 60, Vector3.zero, 0, 24)
			q.Size, q.Transparency = reihe(0, 5, 1, 11), reihe(0, 1, 0.3, 0.45, 1, 1)
			q.LightEmission = 0.8
		end)
		if s >= 3 then
			-- flache Feuerblätter stürzen kreisend in die Mitte
			quelle(p.quellen, "Blatt", netz, FLAMME, 1.7, 2, 2.6, 1, function(q)
				q.Orientation, q.Speed = Enum.ParticleOrientation.VelocityPerpendicular, NumberRange.new(0.02)
				q.RotSpeed = NumberRange.new(-190, -120)
				q.Size, q.Transparency = reihe(0, 15.5, 0.5, 7, 1, 0.6), reihe(0, 1, 0.3, 0.4, 0.7, 0.65, 1, 1)
				q.Color, q.Brightness = ColorSequence.new(glutton(farbe:Lerp(WEISS, 0.3))), 3
			end)
		end
		local mitte = Instance.new("Attachment")
		mitte.Parent = p.boden
		quelle(p.quellen, "Bodenwelle", mitte, WELLE, 0.8, 2, 2.4, 1, function(q) -- Ringe laufen auf der Trittfläche nach innen
			q.Orientation, q.Speed = Enum.ParticleOrientation.VelocityPerpendicular, NumberRange.new(0.02)
			q.Size, q.Transparency = reihe(0, 27, 1, 2), reihe(0, 1, 0.3, 0.2, 0.8, 0.1, 1, 1)
			q.Color, q.Brightness = ColorSequence.new(farbe:Lerp(WEISS, 0.4)), 2.4
		end)
		-- nur beim führenden Portal: Licht steigt rings um die Trittfläche auf
		quelle(p.quellen, "Saeule", p.boden, FLECK, 11, 1, 1.6, 0, function(q)
			wurf(q, 4, 8, 0, Vector3.zero, 0.3, 0)
			striche(q, 2.4)
			q.Size, q.Transparency = reihe(0, 0, 0.2, 1.9, 1, 0.3), reihe(0, 0, 0.6, 0.15, 1, 1)
			q.Color, q.Brightness = farben(farbe:Lerp(WEISS, 0.7), farbe), 1.8
		end, "fuehrt")
		local hier: { Quelle } = {}
		p.stoss = quelle(hier, "Stoss", netz, WELLE, 0, 0.7, 0.7, 0, function(q) -- Druckwelle
			q.Color = ColorSequence.new(farbe:Lerp(WEISS, 0.5), farbe)
			q.Size, q.Transparency = reihe(0, 5, 0.4, 26, 1, 38), reihe(0, 0, 0.5, 0.4, 1, 1)
			q.Speed, q.Orientation, q.Brightness = NumberRange.new(0.02), Enum.ParticleOrientation.VelocityPerpendicular, 1.4
		end)
		local am = Instance.new("Attachment") -- sitzt beim Hineinlaufen an der eigenen Figur und zeigt in den Schlund
		am.Name = "Riss"
		am.Parent = netz
		p.riss = quelle(hier, "Riss", am, FLECK, 0, 0.3, 0.5, 0, function(q)
			q.EmissionDirection = Enum.NormalId.Front
			wurf(q, 16, 30, 34, Vector3.zero, 0, 0)
			striche(q, 2.6)
			q.Size, q.Transparency = reihe(0, 0.4, 0.3, 1.2, 1, 0.1), reihe(0, 0, 0.7, 0.1, 1, 1)
			q.Color, q.Brightness = farben(WEISS, farbe:Lerp(WEISS, 0.3), farbe), 2.2
		end)
		local l = Instance.new("PointLight") -- vor dem Schlund: So bekommen Zähne, Klauen und Boden sein Licht ab
		l.Color, l.Range, l.Brightness, l.Shadows = farbe, 26, 1.4, false
		l.Parent = traeger("Portallicht", basis * CFrame.new(0, -3, 4.5), Vector3.new(0.2, 0.2, 0.2), o)
		p.blitz = l
	end
	themaSetzen(p, wahl[nr])
	o.Parent = eltern
	return p
end

-- ---------- Bewegen ----------
-- Ein Schwall Teilchen nur, solange Platz ist: Was gerade fliegt (Dauerlauf und frühere Schwälle), zählt mit. So bleibt es auch dann unter
-- P.HOECHSTENS, wenn acht Leute im selben Augenblick abstimmen.
local schwall: { { bis: number, n: number } } = {}
local uhr, dauerlauf = 0, 0
local function ausstossen(e: ParticleEmitter, n: number, leben: number)
	local da = dauerlauf
	for i = #schwall, 1, -1 do
		if schwall[i].bis <= uhr then table.remove(schwall, i) else da += schwall[i].n end
	end
	n = math.min(math.floor(n + 0.5), math.floor(P.HOECHSTENS[math.clamp(Leistung.stufe, 1, 3)] * 0.82 - da)) -- (0,82: was beim Umschalten noch ausfliegt)
	if n <= 0 then return end
	table.insert(schwall, { bis = uhr + leben, n = n })
	e:Emit(n)
end

-- Schlag: Klauen zu, Strudel rast, Licht flammt auf. kraft 1 = eigene Stimme, darunter fremde Stimme, Durchgang, eigener Takt
local function schlagen(p: Portal, kraft: number)
	p.schub = math.max(p.schub, kraft)
	for i, k in p.klauen do k.warte = -0.03 * i - 0.001 end -- kurz nacheinander
	if Leistung.stufe <= 1 then return end
	local m = P.STOSS[Leistung.stufe] * kraft
	if p.stoss then ausstossen(p.stoss, if kraft > 0.8 then 2 else 1, 0.7) end
	for _, l in { p.stoffe, p.quellen } do -- das Eigene der Spielart zuerst
		for _, q in l do
			if q.stoss > 0 then ausstossen(q.e, q.stoss * m, q.leben * 1.25) end
		end
	end
end

-- Wo steht Zahn i, wenn die Kette w Schritte weit ist?
local function zahnort(p: Portal, i: number, w: number): CFrame
	local wi = (i + w) * 2 * PI / #p.zaehne
	local c, s = math.cos(wi), math.sin(wi)
	local nx, ny = c / P.AX, s / P.AY -- nach außen
	local l = math.sqrt(nx * nx + ny * ny)
	nx, ny = nx / l, ny / l
	return p.basis * CFrame.fromMatrix(Vector3.new(c * P.AX - nx * 0.45, s * P.AY - ny * 0.45, 0.95), ZACHSE, Vector3.new(ny, -nx, 0), Vector3.new(nx, ny, 0))
end

local teile: { BasePart }, orte: { CFrame } = {}, {}
-- Ein Bild weiter; auge = Kamera, figur = eigene Figur (oder nil)
function P.bewegen(p: Portal, dt: number, auge: Vector3, figur: Vector3?)
	dt = math.min(dt, 0.1) -- nach einem Hänger nicht springen
	p.zeit += dt
	local rel = p.basis:PointToObjectSpace(auge)
	local fern, drin = 99, false
	if figur then
		local f = p.basis:PointToObjectSpace(figur)
		fern = f.Magnitude
		drin = f.X * f.X + (f.Z - 6.4) ^ 2 < 8.2 ^ 2 and f.Y < -3 -- dieselbe Fläche wie die Abstimmung (server/Lobby.luau)
		if drin and not p.drin and p.zeit - p.zuletzt > 1.2 then -- Durchgang: Der Schlund reißt an der Figur
			p.zuletzt = p.zeit
			local r = p.riss
			if r and r.Parent then
				(r.Parent :: Attachment).CFrame = CFrame.lookAt(f + Vector3.new(0, 1, 0), Vector3.new(0, -2, 0))
				ausstossen(r, 22 * P.STOSS[Leistung.stufe], 0.5)
			end
			if p.schub < 0.5 then schlagen(p, 0.6) end
		end
	end
	p.drin = drin
	local zug = 1 - math.exp(-dt * 3)
	p.nah += (math.clamp((26 - fern) / 16, 0, 1) - p.nah) * zug
	local vorn = fuehrend[p.nr] == true
	p.fuehrung += ((if vorn then 1 else 0) - p.fuehrung) * zug
	p.laden += ((if vorn then countdown else 0) - p.laden) * zug
	p.ruhe += ((if vorn then 0 else math.min(1, countdown * 2)) - p.ruhe) * zug -- kurz vor dem Start treten die anderen zurück
	p.schub *= math.exp(-dt * 1.8)
	-- Helligkeit folgt weich: So flackert auch bei vielen Stimmen nichts
	local soll = p.schub + p.laden * 0.5
	p.hell += (soll - p.hell) * (1 - math.exp(-dt * (if soll > p.hell then 14 else 2.5)))

	-- eigener Takt: ruhen, Luft holen (62 bis 82 %), zuschlagen
	local u = (p.zeit / p.runde) % 1
	local luft = weich(0.62, 0.8, u) * (1 - weich(0.82, 0.85, u)) * (1 - p.ruhe)
	if p.u >= 0 and p.u < 0.82 and u >= 0.82 and p.ruhe < 0.3 and p.schub < 0.2 then schlagen(p, 0.35) end
	p.u = u

	local kraft = math.min(6, 1 + p.nah * 0.9 + p.schub * 3 + luft * 1.3 + p.fuehrung * 0.4 + p.laden * 2 - p.ruhe * 0.6)
	p.dreh += dt * 0.75 * kraft
	p.sog += dt * 0.15 * kraft
	p.puls += dt * (1.6 + p.nah * 1.4)
	-- wohin die Tiefe rutscht: gegen den Blick, höchstens bis kurz vor den Rand
	local weit = math.max(rel.Z, 5)
	local cx, cy = 5.2 * math.tanh(rel.X / weit * 0.9), 6.5 * math.tanh((rel.Y + 3) / weit * 0.9)
	local atem = math.sin(p.puls) * 0.5 + 0.5
	local macht = (0.78 + p.nah * 0.12 + p.hell * 0.1 + p.fuehrung * 0.08) * (1 - p.ruhe * 0.55)

	-- Schichten stürzen in die Tiefe; ist eine hinten angekommen, fängt sie vorn unter allen anderen wieder an
	for _, s in p.schichten do
		local t = (p.sog * s.tempo + s.phase) % 1
		if t < s.u then
			p.ebene -= 1
			s.bild.ZIndex = p.ebene
		end
		s.u = t
		local g = math.exp(-2.8 * t)
		local b = s.bild
		b.Size = UDim2.fromScale(s.gross * g, s.gross * g)
		b.Position = UDim2.fromScale(0.5 + cx * (1 - g) / (2 * P.AX), 0.5 - cy * (1 - g) / (2 * P.AY))
		b.Rotation = (s.dreh + math.deg(p.dreh) * s.schnell - t * 160) % 360
		b.ImageTransparency = 1 - math.min(1, t * 7) * math.min(1, (1 - t) * 5) * math.min(1, s.dicht * macht)
	end
	-- Mitte: Glut um ein schwarzes Auge. Es weitet sich in der Nähe und beim Luftholen; ein Schlag überstrahlt es
	local kern = 0.34 + atem * 0.04 + p.nah * 0.08 + p.hell * 0.16 + luft * 0.08
	local loch = (0.2 + p.nah * 0.08 + luft * 0.1) * (1 - math.min(1, p.hell * 1.3))
	local mitte = UDim2.fromScale(0.5 + cx * 0.93 / (2 * P.AX), 0.5 - cy * 0.93 / (2 * P.AY))
	p.kernbild.Size, p.kernbild.Position = UDim2.fromScale(kern, kern), mitte
	p.auge.Size, p.auge.Position = UDim2.fromScale(loch, loch), mitte

	local tiefen = #P.TIEFEN
	for i, arm in p.arme do
		local w0 = arm.winkel - p.dreh + arm.dreh * math.sin(p.puls * 0.23) -- die schmalen Arme pendeln zwischen den breiten
		for k, g in P.TIEFEN do
			local w = w0 + P.WINDUNG * (k - 1) / (tiefen - 1) + math.sin(p.puls * 0.7 + k * 0.9 + i) * 0.08
			local q = arm.punkte[k]
			q.x = math.cos(w) * P.AX * g * arm.weite + cx * (1 - g)
			q.y = math.sin(w) * P.AY * g * arm.weite + cy * (1 - g)
		end
		legen(arm.punkte, 0.12 + i * 0.03, false, { arm.kern, arm.hof })
	end

	-- Rand: Der Faden schwingt in zwei Takten zugleich, darum wiederholt sich seine Form nie sichtbar
	local wild = 0.022 + p.nah * 0.014 + p.hell * 0.018
	for i, r in p.rand do
		for k, q in r.punkte do
			local w = (k - 1) * 2 * PI / P.RAND + p.dreh * 0.1
			local weite = 0.99 + wild * (math.sin(w * 3 + p.puls * 2.1 + i * 2.4) + math.sin(w * 4 - p.puls * 3.1 + i * 1.7 + p.nr))
			q.x, q.y = math.cos(w) * P.AX * weite, math.sin(w) * P.AY * weite
		end
		legen(r.punkte, 0.4, true, { r.bahn })
	end

	-- Zahnkette: klackt einen Zahn weiter, federt kurz über, ruht. In der Ruhe wird nichts gesetzt.
	table.clear(teile)
	table.clear(orte)
	p.kette += dt * (0.7 + p.schub * 1.2 + luft * 0.4 + p.laden * 0.8) * (1 - p.ruhe * 0.7)
	local ganz = math.floor(p.kette)
	local t = math.min(1, (p.kette - ganz) / 0.5)
	local weg = ganz + weich(0, 0.7, t) + 0.07 * math.sin(PI * math.max(0, t - 0.6) / 0.4) -- schwer an, ein wenig zu weit, zurück in die Raste
	if math.abs(weg - p.kettenstand) > 0.0005 then
		p.kettenstand = weg
		for i, z in p.zaehne do
			table.insert(teile, z)
			table.insert(orte, zahnort(p, i, weg))
		end
	end
	-- Klauen: Feder mit Gewicht. Offen beim Luftholen und in der Nähe, zu beim Schlag
	for _, k in p.klauen do
		local ziel = 0.2 + p.nah * 0.35 + luft * 0.75 + p.laden * 0.3
		if k.warte ~= 0 then
			k.warte += dt
			if k.warte > 0.4 then k.warte = 0 elseif k.warte > 0 then ziel = -0.55 end
		end
		k.tempo += ((ziel - k.hub) * 95 - k.tempo * 9) * math.min(dt, 0.04)
		local vor = k.hub
		k.hub = math.clamp(k.hub + k.tempo * math.min(dt, 0.04), -0.22, 1.3)
		if k.hub <= -0.22 and vor > -0.22 then
			k.tempo = 0
			if k.funken then ausstossen(k.funken, 5 * P.STOSS[Leistung.stufe], 0.8) end
		end
		if math.abs(k.hub - k.stand) > 0.004 then
			k.stand = k.hub
			local da = k.basis * CFrame.new(0, k.hub, 0)
			for i, x in k.teile do
				table.insert(teile, x)
				table.insert(orte, da * k.lage[i])
			end
		end
	end
	if #teile > 0 then workspace:BulkMoveTo(teile, orte, Enum.BulkMoveMode.FireCFrameChanged) end

	-- Ladung läuft um den Kranz (in Stufen, damit nur wenige Farben je Bild neu gesetzt werden)
	local lauf = p.sog * 5
	for i, f in p.fugen do
		local h = math.max(math.min(1, p.hell), (0.5 + 0.5 * math.cos((i / #p.fugen - lauf / 4) * 2 * PI)) ^ 3) * (1 - p.ruhe * 0.6)
		h = math.floor(h * 7 + 0.5) / 7
		if p.fugenstand[i] ~= h then
			p.fugenstand[i] = h
			f.Color = p.farbe:Lerp(SCHWARZ, 0.86 * (1 - h)):Lerp(WEISS, h * 0.35)
		end
	end
	local glut = math.floor(math.clamp((0.72 + atem * 0.12 + p.nah * 0.1 + p.hell * 0.3 + p.fuehrung * 0.1) * (1 - p.ruhe * 0.6), 0, 1) * 25 + 0.5) / 25
	if p.glut ~= glut then
		p.glut = glut
		for _, b in p.flammen do b.LocalTransparencyModifier = 1 - glut end
		for _, b in p.lauf do b.LocalTransparencyModifier = 1 - glut end
		local s = p.schein
		if s then s.LocalTransparencyModifier = 1 - glut end
	end
	local l = p.blitz
	if l then l.Brightness = (1.5 + atem * 0.3 + p.nah * 0.7 + p.fuehrung * 0.6 + math.min(1.2, p.hell) * 4) * (1 - p.ruhe * 0.5) end
	P.schritte += 1
end

-- So viele Teilchen, wie man sieht: hinter dem Rücken und in der Ferne weniger. Gesetzt wird nur bei Änderung.
function P.mengen(p: Portal, anteil: number)
	local vorn = p.fuehrung > 0.5
	local neu = anteil + (if vorn then 1000 else 0)
	if p.menge == neu then return end
	p.menge = neu
	-- Alle Spielarten bekommen gleich viele: Was die Quellen im Dauerlauf in der Luft hätten, auf die erlaubte Zahl gebracht
	local summe = 0
	for _, l in { p.quellen, p.stoffe } do
		for _, q in l do if vorn or not q.nur then summe += q.rate * q.leben end end
	end
	local vorher = p.fliegen
	p.fliegen = P.JE[math.clamp(Leistung.stufe, 1, 3)] * anteil
	-- Wird es weniger, ist das Alte noch eine Weile in der Luft: Es zählt weiter mit, sonst schlüge ein Schwall über die Grenze
	if vorher > p.fliegen and Leistung.stufe > 1 then -- („Niedrig“ kennt keine Schwälle)
		local halb = (vorher - p.fliegen) / 2
		table.insert(schwall, { bis = uhr + 1.2, n = halb })
		table.insert(schwall, { bis = uhr + 3, n = halb })
	end
	local m = if summe > 0 then p.fliegen / summe else 0
	for _, l in { p.quellen, p.stoffe } do
		for _, q in l do q.e.Rate = if q.nur and not vorn then 0 else q.rate * m end
	end
	dauerlauf = 0
	for _, x in P.portale do dauerlauf += x.fliegen end
end
-- Alle Viertelsekunde: Wer ist wie wichtig?
local takt = 0
function P.takt(dt: number, auge: Vector3, blick: Vector3?, figur: Vector3?)
	takt += dt
	uhr += dt
	if takt < 0.25 then return end
	takt = 0
	local spar = tonumber((Leistung :: any).sparen) or 0 -- weiche Entlastung der Grafik-Automatik, falls es sie gibt
	for _, p in P.portale do
		local r = p.basis.Position - auge
		local weit = r.Magnitude
		local a = if weit > P.WEIT then 0 elseif blick and weit > 22 and r:Dot(blick) < weit * 0.2 then 0.35 elseif weit > 85 then 0.7 elseif weit < 32 then 1.25 else 1
		if spar >= 2 then a *= 0.6 end
		a *= 1 - 0.5 * math.floor(p.ruhe + 0.5)
		P.mengen(p, a)
	end
end

-- Druckwelle: Die eigene Stimme ist angekommen
function P.schlag(nr: number)
	for _, p in P.portale do
		if p.nr == nr then schlagen(p, 1) end
	end
end

function P.stand(s: any)
	if type(s) ~= "table" then return end
	local pause = s.phase == "pause"
	-- Spielart je Portal
	table.clear(wahl)
	for i, w in if pause and type(s.wahl) == "table" then s.wahl else {} do
		if type(w) == "table" and type(w.modus) == "string" then wahl[i] = w.modus end
	end
	if next(wahl) ~= nil then
		for _, p in P.portale do themaSetzen(p, wahl[p.nr]) end
	end
	-- letzte Sekunden vor dem Start: Das führende Portal lädt sich auf
	local rest = if pause and not s.wartet then tonumber(s.rest) else nil
	local lade = if rest and rest <= 3 then math.clamp(1.2 - rest * 0.3, 0, 1) else 0
	local zuendet = lade > 0.8 and countdown <= 0.8
	countdown = lade
	-- eigene Stimme
	local neu = if pause then s.meineStimme else nil
	local eigen = 0
	if neu ~= meine then
		meine = neu
		if type(neu) == "number" and Leistung.stufe > 1 then
			eigen = neu
			P.schlag(neu)
		end
	end
	-- Stimmen aller: Wer führt, und wo ist eine dazugekommen?
	local vorher = stimmen
	stimmen = nil
	table.clear(fuehrend)
	if pause and type(s.stimmen) == "table" then
		local jetzt, best = {} :: { [number]: number }, 0
		for i, n in s.stimmen do
			jetzt[i] = tonumber(n) or 0
			best = math.max(best, jetzt[i])
		end
		stimmen = jetzt
		for i, n in jetzt do fuehrend[i] = best > 0 and n == best end
		for _, p in P.portale do
			local n = jetzt[p.nr] or 0
			if Leistung.stufe > 1 and p.nr ~= eigen then
				if vorher and n > (vorher[p.nr] or 0) and p.schub < 0.25 then schlagen(p, 0.5) end
				if zuendet and fuehrend[p.nr] then schlagen(p, 1) end -- gleich geht es los
			end
		end
	end
	if not pause and #P.portale > 0 then P.pruefen() end -- Matchstart: nicht erst auf den nächsten Takt warten
end

-- Steht eine (andere) Lobby da, oder wurde die Grafik umgestellt? Dann neu bauen. stueckweise: je Bild ein Portal (kein Ruckler)
function P.pruefen(stueckweise: boolean?)
	local l = workspace:FindFirstChild("Lobby")
	local leben = l and l:FindFirstChild("Leben")
	local scheiben = {}
	for _, t in if leben then leben:GetChildren() else {} do
		if t.Name == "Portaltiefe" and t:IsA("BasePart") and type(t:GetAttribute("Nr")) == "number" then table.insert(scheiben, t) end
	end
	if leben ~= lobby or stufe ~= Leistung.stufe or #scheiben ~= #P.portale + #offen then
		lobby, stufe = leben, Leistung.stufe
		if ordner then ordner:Destroy() end
		ordner = nil
		table.clear(P.portale)
		offen = scheiben
		if #scheiben == 0 then return end
		local o = Instance.new("Folder")
		o.Name = "Portalbild"
		o.Parent = workspace
		ordner = o
	end
	while #offen > 0 and ordner do
		local t = table.remove(offen, 1) :: BasePart
		local p = bauen(t, t:GetAttribute("Nr") :: number, t:GetAttribute("Farbe") :: Color3, ordner)
		table.insert(P.portale, p)
		local cam = workspace.CurrentCamera
		P.bewegen(p, 0, if cam then cam.CFrame.Position else p.basis * Vector3.new(0, 0, 40), nil) -- gleich richtig hinstellen („Niedrig“ bleibt so)
		P.mengen(p, 1)
		if stueckweise then return end
	end
end

function P.start()
	local spieler = game:GetService("Players").LocalPlayer
	local zeit, bilder = 1, 0
	RunService.RenderStepped:Connect(function(dt: number)
		zeit += dt
		if zeit > 0.5 or #offen > 0 then
			if zeit > 0.5 then zeit = 0 end
			P.pruefen(true)
		end
		if #P.portale == 0 then return end
		local cam = workspace.CurrentCamera
		if not cam then return end
		bilder += 1
		local auge, blick = cam.CFrame.Position, cam.CFrame.LookVector
		local c = spieler and spieler.Character
		local w = c and c.PrimaryPart
		P.takt(dt, auge, blick, w and w.Position)
		if Leistung.stufe <= 1 then return end
		local spar = tonumber((Leistung :: any).sparen) or 0
		for i, p in P.portale do
			local r = p.basis.Position - auge
			local weit = r.Magnitude
			-- nur, was man sieht; auf „Mittel“ und wenn gespart wird, sind weit entfernte Portale jedes zweite Bild dran
			if weit < P.WEIT and (weit < 20 or r:Dot(blick) > weit * 0.2) and p.tief.Parent then
				if weit < 35 or Leistung.stufe >= 3 and spar < 2 then P.bewegen(p, dt, auge, w and w.Position)
				elseif (bilder + i) % 2 == 0 then P.bewegen(p, dt * 2, auge, w and w.Position) end
			end
		end
	end)
end

return P
