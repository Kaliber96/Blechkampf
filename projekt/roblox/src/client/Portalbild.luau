--!strict
-- Portalbild (24.12.): der Energie-Strudel in den drei Portalen der Lobby. Der Server stellt nur die dunkle Scheibe in den Rahmen („Portaltiefe“ mit Nummer
-- und Farbe, server/Halle.luau); alles Leuchtende baut und bewegt jeder Rechner selbst, in jedem Bild einmal – darum läuft es weich.
-- So entsteht die Tiefe: Hinter der Scheibe ist nichts. Jeder Lichtring und jeder Arm wird aber so gezeichnet, als läge er weit hinten in einer Röhre: Er ist
-- kleiner und rutscht gegen den Blick des Betrachters. Wer am Portal vorbeigeht, sieht die Röhre mitwandern.
-- Bestandteile: Glut in der Tiefe, Nebelwolken, Lichtringe (werden hineingezogen), geschwungene Arme, ein Rand aus verschlungenen Plasma-Fäden, Funken im
-- Sog, Wellen am Boden. Jede Lichtbahn (Beam) kostet rund einen Zeichenbefehl, darum höchstens 90 je Portal; Wolken und Glut sind Bilder und kosten fast nichts.
-- Kommt man näher, dreht es schneller und wird heller; bei der eigenen Stimme schlägt eine Druckwelle heraus.
-- „Mittel“ bekommt weniger Arme und keinen Nebel, „Niedrig“ ein stehendes Bild.
local RunService = game:GetService("RunService")
local Leistung = require(script.Parent.Leistung)

local P = {}
P.AX, P.AY = 7.9, 10.6 -- halbe Breite und halbe Höhe des Ovals (der Rahmen ist innen 17,4 breit und 23,5 hoch)
P.ARME = { 3, 4, 5 } -- Arme je Stufe (Niedrig, Mittel, Hoch)
P.RINGE = { 1, 2, 3 }
P.TIEFEN = { 1, 0.7, 0.44, 0.24, 0.09 } -- so groß erscheint die Röhre an den Punkten eines Arms, von vorn nach hinten
P.WINDUNG = 2.9 -- so weit dreht sich ein Arm von vorn bis hinten (Bogenmaß)
P.RAND = 10 -- Punkte am Rand
P.FAEDEN = { 1, 2, 3 } -- so viele Plasma-Fäden umschlingen sich am Rand
P.WEIT = 150 -- weiter weg steht alles still

local BILD = "rbxasset://textures/particles/"
local FLECK, WELLE, RAUCH = BILD .. "explosion01_implosion_main.dds", BILD .. "explosion01_shockwave_main.dds", BILD .. "smoke_main.dds"
local WEISS = Color3.new(1, 1, 1)
local PI = math.pi

type Punkt = { a: Attachment, x: number, y: number, rx: number?, ry: number? } -- rx, ry: genaue Richtung (Viertelkreise), sonst aus den Nachbarn
type Arm = { punkte: { Punkt }, kern: { Beam }, hof: { Beam }, wolken: { ImageLabel }, winkel: number, dreh: number, weite: number }
type Ring = { punkte: { Punkt }, bahn: { Beam } }
export type Portal = {
	nr: number, tief: BasePart, farbe: Color3, basis: CFrame, ordner: Folder, gui: SurfaceGui, glut: ImageLabel, kernbild: ImageLabel, ringe: { Ring }, arme: { Arm },
	rand: { Ring }, funken: { ParticleEmitter }, boden: { Ring }, stoss: ParticleEmitter, blitz: PointLight?,
	dreh: number, sog: number, puls: number, nah: number, schub: number,
}
P.portale = {} :: { Portal }
P.schritte = 0 -- (für die Prüfung)

local lobby: Instance? = nil
local stufe = 0
local ordner: Folder? = nil
local meine: any = nil

local function reihe(...: number): NumberSequence -- Zeit, Wert, Zeit, Wert …
	local l, w = {}, { ... }
	for i = 1, #w, 2 do table.insert(l, NumberSequenceKeypoint.new(w[i], w[i + 1])) end
	return NumberSequence.new(l)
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

local function flaeche(an: BasePart, seite: Enum.NormalId, hell: number): SurfaceGui
	local g = Instance.new("SurfaceGui")
	g.Name = "Schein"
	g.AutoLocalize = false
	g.Face = seite
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 20
	g.LightInfluence, g.Brightness = 0, hell
	g.ClipsDescendants = true
	g.Parent = an
	return g
end

local function punkt(an: BasePart, z: number): Punkt
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(0, 0, z)
	a.Parent = an
	return { a = a, x = 0, y = 0 }
end

local function strahl(an: BasePart, a: Punkt, b: Punkt, breit0: number, breit1: number, farbe: ColorSequence, durch: NumberSequence, textur: string?, laenge: number?, tempo: number?): Beam
	local s = Instance.new("Beam")
	s.Attachment0, s.Attachment1 = a.a, b.a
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
local function legen(l: { Punkt }, z: number, rund: boolean, bahnen: { { Beam } })
	local n = #l
	for i, p in l do
		local rx, ry = p.rx, p.ry
		if not rx or not ry then
			local vor = l[if i > 1 then i - 1 elseif rund then n else 1]
			local nach = l[if i < n then i + 1 elseif rund then 1 else n]
			rx, ry = nach.x - vor.x, nach.y - vor.y
		end
		p.a.CFrame = CFrame.new(p.x, p.y, z) * CFrame.Angles(0, 0, math.atan2(ry :: number, rx :: number))
	end
	for _, b in bahnen do
		for i, s in b do
			local a, e = l[i], l[i % n + 1]
			-- Viertelkreis: Die Griffe sind 0,5523 mal so lang wie der Halbmesser an dieser Stelle; sonst ein Drittel des Wegs
			if a.rx then
				s.CurveSize0 = 0.5523 * math.sqrt((a.rx :: number) ^ 2 + (a.ry :: number) ^ 2)
				s.CurveSize1 = 0.5523 * math.sqrt((e.rx :: number) ^ 2 + (e.ry :: number) ^ 2)
			else
				local w = math.sqrt((e.x - a.x) ^ 2 + (e.y - a.y) ^ 2) * 0.36
				s.CurveSize0, s.CurveSize1 = w, w
			end
		end
	end
end

-- ---------- Bauen ----------
-- Zweite Farbe je Portal: Arme und Wolken wechseln zwischen beiden, das gibt dem Strudel Tiefe
local function nachbar(f: Color3): Color3
	local h, s, v = f:ToHSV()
	-- Grün zieht ins Gelbe, Türkis ins Violette, Rot ins Orange
	return Color3.fromHSV((h + (if h < 0.05 or h > 0.95 then 0.085 elseif h < 0.45 then -0.17 else 0.27)) % 1, s * 0.92, v)
end

local function funkenflug(p: Portal, eltern: Folder, s: number)
	local function quelle(name: string, an: BasePart, textur: string, setzen: (ParticleEmitter) -> ()): ParticleEmitter
		local e = Instance.new("ParticleEmitter")
		e.Name = name
		e.Texture = textur
		e.LightEmission, e.LightInfluence = 1, 0
		setzen(e)
		e.Parent = an
		return e
	end
	local mund = traeger("Portalmund", p.basis * CFrame.new(0, 0, 0.5), Vector3.new(P.AX * 2, P.AY * 2, 0.2), eltern)
	-- Funken starten am Rand und werden als Striche in die Mitte gesaugt
	table.insert(p.funken, quelle("Sog", mund, FLECK, function(e)
		e.Shape, e.ShapeStyle, e.ShapeInOut = Enum.ParticleEmitterShape.Disc, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Inward
		e.EmissionDirection = Enum.NormalId.Back
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Color = ColorSequence.new(p.farbe:Lerp(WEISS, 0.65), p.farbe)
		e.Size = reihe(0, 0, 0.2, 0.55, 1, 0.05)
		e.Squash = reihe(0, 1.2, 1, 2.4)
		e.Transparency = reihe(0, 1, 0.15, 0.1, 1, 0.6)
		e.Speed, e.Lifetime, e.Rate = NumberRange.new(5, 9), NumberRange.new(0.8, 1.2), if s >= 3 then 26 else 12
	end))
	-- einzelne Glutpunkte treiben in den Raum
	table.insert(p.funken, quelle("Glut", mund, FLECK, function(e)
		e.EmissionDirection = Enum.NormalId.Back
		e.Color = ColorSequence.new(p.farbe:Lerp(WEISS, 0.4), p.farbe)
		e.Size = reihe(0, 0, 0.15, 0.34, 1, 0)
		e.Transparency = reihe(0, 0.1, 0.7, 0.3, 1, 1)
		e.Speed, e.Lifetime, e.Rate = NumberRange.new(1, 4), NumberRange.new(1.6, 3), if s >= 3 then 9 else 4
		e.SpreadAngle, e.Acceleration, e.Drag = Vector2.new(35, 35), Vector3.new(0, 1.2, 0), 0.4
	end))
	if s >= 3 then
		table.insert(p.funken, quelle("Dunst", mund, RAUCH, function(e) -- weicher Dunst quillt über den Rand
			e.Shape, e.ShapeStyle, e.ShapeInOut = Enum.ParticleEmitterShape.Disc, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Outward
			e.EmissionDirection = Enum.NormalId.Back
			e.Color = ColorSequence.new(p.farbe:Lerp(nachbar(p.farbe), 0.3))
			e.Size = reihe(0, 1.4, 1, 3.4)
			e.Transparency = reihe(0, 1, 0.3, 0.72, 1, 1)
			e.Speed, e.Lifetime, e.Rate = NumberRange.new(0.3, 1), NumberRange.new(1.4, 2.2), 24
			e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-50, 50)
		end))
	end
	p.stoss = quelle("Stoss", mund, WELLE, function(e) -- Druckwelle bei der eigenen Stimme
		e.Color = ColorSequence.new(p.farbe:Lerp(WEISS, 0.5), p.farbe)
		e.Size = reihe(0, 5, 0.4, 26, 1, 36)
		e.Transparency = reihe(0, 0.1, 0.5, 0.5, 1, 1)
		e.Speed, e.Lifetime, e.Rate = NumberRange.new(0.01), NumberRange.new(0.7), 0
		e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
		e.EmissionDirection = Enum.NormalId.Back
		e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	end)
end

local function ring(an: BasePart, zahl: number, z: number, breit: number, farbe: Color3, durch: number): Ring
	local r: Ring = { punkte = {}, bahn = {} }
	for i = 1, zahl do r.punkte[i] = punkt(an, z) end
	for i = 1, zahl do r.bahn[i] = strahl(an, r.punkte[i], r.punkte[i % zahl + 1], breit, breit, ColorSequence.new(farbe), NumberSequence.new(durch)) end
	return r
end

local function bauen(tief: BasePart, nr: number, farbe: Color3, eltern: Folder): Portal
	local s = Leistung.stufe
	local o = Instance.new("Folder")
	o.Name = "Portal" .. nr
	-- die Vorderseite der Scheibe zeigt zur Mitte der Halle (+Z der Scheibe)
	local basis = tief.CFrame * CFrame.new(0, 0, tief.Size.Z / 2 + 0.05)
	local p: Portal = { nr = nr, tief = tief, farbe = farbe, basis = basis, ordner = o, ringe = {}, arme = {}, rand = {}, funken = {}, boden = {},
		dreh = nr * 2.1, sog = nr * 0.37, puls = nr * 1.3, nah = 0, schub = 0 } :: any
	local zweit = nachbar(farbe)

	-- Tiefe: Glut auf der Scheibe, davor die Wolken
	local wand = traeger("Portalgrund", basis, Vector3.new(P.AX * 2, P.AY * 2, 0.05), o)
	p.gui = flaeche(wand, Enum.NormalId.Back, 1.7)
	p.glut = bild(p.gui, "Glut", FLECK, farbe:Lerp(zweit, 0.4), 0.6, 1)
	p.glut.Size = UDim2.fromScale(0.95, 0.95)
	p.kernbild = bild(p.gui, "Kern", FLECK, farbe:Lerp(WEISS, 0.8), 0, 9)

	local netz = traeger("Portalarme", basis, Vector3.new(1, 1, 0.1), o)
	for i = 1, P.RINGE[s] do p.ringe[i] = ring(netz, 4, 0.1, 0.3, farbe:Lerp(WEISS, 0.35), 0.1) end

	-- Arme: Lichtbahnen, die sich in die Tiefe winden, breit und schmal im Wechsel
	local zahl = P.ARME[s]
	for i = 1, zahl do
		local f = if i % 2 == 0 then zweit else farbe
		local breit = if i % 2 == 0 then 0.7 else 1
		local arm: Arm = { punkte = {}, kern = {}, hof = {}, wolken = {}, winkel = i * 2 * PI / zahl, dreh = if i % 2 == 0 then 1.12 else 1, weite = if i % 2 == 0 then 0.9 else 0.98 }
		for k = 1, #P.TIEFEN do arm.punkte[k] = punkt(netz, 0.12 + i * 0.03) end
		for k = 1, #P.TIEFEN - 1 do
			local t0, t1 = P.TIEFEN[k], P.TIEFEN[k + 1]
			-- außen läuft der Arm dünn und durchsichtig aus, in der Mitte ist er am kräftigsten, nach hinten wird er wieder schmal
			local function dick(g: number): number return (0.05 + math.sin(math.min(1, (1.02 - g) * 1.5) * PI) * 0.55 + g * 0.12) * breit end
			local hell0, hell1 = f:Lerp(WEISS, 0.1 + (k - 1) * 0.17), f:Lerp(WEISS, 0.1 + k * 0.17)
			arm.kern[k] = strahl(netz, arm.punkte[k], arm.punkte[k + 1], dick(t0), dick(t1), ColorSequence.new(hell0, hell1), if k == 1 then reihe(0, 1, 0.5, 0.25, 1, 0.05) else NumberSequence.new(0.05))
			if s >= 2 then
				arm.hof[k] = strahl(netz, arm.punkte[k], arm.punkte[k + 1], dick(t0) * 2 + 1.3 * t0, dick(t1) * 2 + 1.3 * t1, ColorSequence.new(f), if k == 1 then reihe(0, 1, 0.6, 0.76, 1, 0.7) else NumberSequence.new(0.7))
			end
		end
		if s >= 2 then
			for k = 1, 3 do
				local w = bild(p.gui, "Wolke", RAUCH, if (i + k) % 2 == 0 then zweit else farbe, 0.5, 2 + k)
				w.Size = UDim2.fromScale(0.62 * P.TIEFEN[k] * P.AY / P.AX, 0.62 * P.TIEFEN[k])
				arm.wolken[k] = w
			end
		end
		p.arme[i] = arm
	end

	-- Rand: mehrere Fäden, die sich umschlingen, davor ein weicher Schein
	local kranz = traeger("Portalrand", basis, Vector3.new(1, 1, 0.1), o)
	for i = 1, P.FAEDEN[s] do
		p.rand[i] = ring(kranz, P.RAND, 0.3 + i * 0.03, ({ 0.24, 0.17, 1.5 })[i], ({ farbe:Lerp(WEISS, 0.7), zweit:Lerp(WEISS, 0.35), farbe })[i], ({ 0, 0.05, 0.72 })[i])
	end

	-- Boden: Wellen laufen auf der Trittfläche nach innen. Die Punkte liegen in der Ebene des Trägers, darum ist er flach gekippt
	local unten = traeger("Portalboden", tief.CFrame * CFrame.new(0, -12 + 0.68, 6.6) * CFrame.Angles(-PI / 2, 0, 0), Vector3.new(1, 1, 0.05), o)
	for i = 1, 2 do p.boden[i] = ring(unten, 4, 0.04, 0.34, (if i == 1 then farbe else zweit):Lerp(WEISS, 0.4), 0.1) end

	if s >= 2 then
		funkenflug(p, o, s)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = farbe, 26, 1.4, false
		l.Parent = netz
		p.blitz = l
	end
	o.Parent = eltern
	return p
end

-- ---------- Bewegen ----------
-- Ein Bild weiter; auge = Kamera, figur = eigene Figur (oder nil)
function P.bewegen(p: Portal, dt: number, auge: Vector3, figur: Vector3?)
	dt = math.min(dt, 0.1) -- nach einem Hänger nicht springen
	local rel = p.basis:PointToObjectSpace(auge)
	local fern = if figur then (figur - p.basis.Position).Magnitude else 99
	local soll = math.clamp((26 - fern) / 16, 0, 1)
	p.nah += (soll - p.nah) * (1 - math.exp(-dt * 3))
	p.schub *= math.exp(-dt * 1.8)
	local kraft = 1 + p.nah * 0.9 + p.schub * 3
	p.dreh += dt * 0.75 * kraft
	p.sog += dt * 0.2 * kraft
	p.puls += dt * (1.6 + p.nah * 1.4)
	-- wohin die Tiefe rutscht: gegen den Blick, höchstens bis kurz vor den Rand
	local weit = math.max(rel.Z, 5)
	local cx, cy = 5.2 * math.tanh(rel.X / weit * 0.9), 6.5 * math.tanh((rel.Y + 3) / weit * 0.9)

	local atem = math.sin(p.puls) * 0.5 + 0.5
	-- Lichtringe rasen in die Tiefe: vorn groß und schnell, hinten klein und langsam
	for i, r in p.ringe do
		local u = (p.sog + i / #p.ringe) % 1
		local g = 0.97 * math.exp(-2.8 * u)
		for k, q in r.punkte do
			local w = k * PI / 2 + p.dreh * 0.3
			q.x, q.y = math.cos(w) * P.AX * g + cx * (1 - g), math.sin(w) * P.AY * g + cy * (1 - g)
			q.rx, q.ry = -math.sin(w) * P.AX * g, math.cos(w) * P.AY * g
		end
		legen(r.punkte, 0.1, true, { r.bahn })
		local durch = 1 - math.min(1, u * 5) * math.min(1, (1 - u) * 4) * (0.55 + p.nah * 0.3)
		for _, b in r.bahn do
			b.LocalTransparencyModifier = durch
			b.Width0, b.Width1 = 0.08 + 0.42 * g, 0.08 + 0.42 * g
		end
	end
	local kern = 0.26 + atem * 0.05 + p.nah * 0.08 + p.schub * 0.35
	p.kernbild.Size = UDim2.fromScale(kern * 1.35, kern)
	p.kernbild.Position = UDim2.fromScale(0.5 + cx * 0.93 / (2 * P.AX), 0.5 - cy * 0.93 / (2 * P.AY))
	p.glut.Position = UDim2.fromScale(0.5 + cx * 0.6 / (2 * P.AX), 0.5 - cy * 0.6 / (2 * P.AY))
	p.glut.ImageTransparency = 0.64 - atem * 0.1 - p.nah * 0.14

	local tiefen = #P.TIEFEN
	for i, arm in p.arme do
		local w0 = arm.winkel - p.dreh * arm.dreh
		for k, g in P.TIEFEN do
			local w = w0 + P.WINDUNG * (k - 1) / (tiefen - 1) + math.sin(p.puls * 0.7 + k * 0.9 + i) * 0.08
			local q = arm.punkte[k]
			q.x = math.cos(w) * P.AX * g * arm.weite + cx * (1 - g)
			q.y = math.sin(w) * P.AY * g * arm.weite + cy * (1 - g)
			local wolke = arm.wolken[k]
			if wolke then -- die Wolke hängt etwas hinter dem Arm
				local wx, wy = math.cos(w - 0.45) * 0.72 * g + cx * (1 - g) / P.AX, math.sin(w - 0.45) * 0.72 * g + cy * (1 - g) / P.AY
				wolke.Position = UDim2.fromScale(0.5 + wx / 2, 0.5 - wy / 2)
				wolke.Rotation = math.deg(-w) % 360
				wolke.ImageTransparency = 0.52 - atem * 0.08 - p.nah * 0.1
			end
		end
		legen(arm.punkte, 0.12 + i * 0.03, false, { arm.kern, arm.hof })
	end

	-- Rand: Jeder Faden schwingt in seinem eigenen Takt, darum kreuzen sie sich ständig
	local wild = 0.02 + p.nah * 0.014 + p.schub * 0.016
	for i, r in p.rand do
		for k, q in r.punkte do
			local w = (k - 1) * 2 * PI / P.RAND + (if i == 2 then 0.3 else 0) + p.dreh * (if i == 2 then -0.12 else 0.1)
			local weite = if i == 3 then 1 else 1 + wild * (math.sin(w * 3 + p.puls * 2.1 + i * 2.4) + math.sin(w * 4 - p.puls * 3.1 + i * 1.7 + p.nr))
			q.x, q.y = math.cos(w) * P.AX * weite, math.sin(w) * P.AY * weite
		end
		legen(r.punkte, 0.3 + i * 0.03, true, { r.bahn })
	end

	for i, r in p.boden do
		local u = (p.sog * 1.3 + i / 2) % 1
		local g = 6.3 * (1 - u) + 0.3
		for k, q in r.punkte do
			local w = k * PI / 2
			q.x, q.y, q.rx, q.ry = math.cos(w) * g, math.sin(w) * g, -math.sin(w) * g, math.cos(w) * g
		end
		legen(r.punkte, 0.04, true, { r.bahn })
		for _, b in r.bahn do b.LocalTransparencyModifier = 1 - math.min(1, u * 5) * math.min(1, (1 - u) * 2.5) * (0.75 + p.nah * 0.25) end
	end
	local l = p.blitz
	if l then l.Brightness = 1.2 + atem * 0.4 + p.nah * 0.8 + p.schub * 5 end
	P.schritte += 1
end

-- Druckwelle: Die eigene Stimme ist angekommen
function P.schlag(nr: number)
	for _, p in P.portale do
		if p.nr == nr then
			p.schub = 1
			if p.stoss then
				p.stoss:Emit(2)
				for _, e in p.funken do e:Emit(30) end
			end
		end
	end
end

function P.stand(s: any)
	if type(s) ~= "table" then return end
	local neu = if s.phase == "pause" then s.meineStimme else nil
	if neu ~= meine then
		meine = neu
		if type(neu) == "number" and Leistung.stufe > 1 then P.schlag(neu) end
	end
end

-- Steht eine (andere) Lobby da, oder wurde die Grafik umgestellt? Dann neu bauen.
function P.pruefen()
	local l = workspace:FindFirstChild("Lobby")
	local leben = l and l:FindFirstChild("Leben")
	local scheiben = {}
	for _, t in if leben then leben:GetChildren() else {} do
		if t.Name == "Portaltiefe" and t:IsA("BasePart") and type(t:GetAttribute("Nr")) == "number" then table.insert(scheiben, t) end
	end
	if leben == lobby and stufe == Leistung.stufe and #scheiben == #P.portale then return end
	lobby, stufe = leben, Leistung.stufe
	if ordner then ordner:Destroy() end
	ordner = nil
	table.clear(P.portale)
	if #scheiben == 0 then return end
	local o = Instance.new("Folder")
	o.Name = "Portalbild"
	for _, t in scheiben do table.insert(P.portale, bauen(t, t:GetAttribute("Nr") :: number, t:GetAttribute("Farbe") :: Color3, o)) end
	o.Parent = workspace
	ordner = o
	local cam = workspace.CurrentCamera
	for _, p in P.portale do P.bewegen(p, 0, if cam then cam.CFrame.Position else p.basis * Vector3.new(0, 0, 40), nil) end -- gleich richtig hinstellen („Niedrig“ bleibt so)
end

function P.start()
	local spieler = game:GetService("Players").LocalPlayer
	local zeit, bilder = 1, 0
	RunService.RenderStepped:Connect(function(dt: number)
		zeit += dt
		if zeit > 0.5 then
			zeit = 0
			P.pruefen()
		end
		if #P.portale == 0 or Leistung.stufe <= 1 then return end
		local cam = workspace.CurrentCamera
		if not cam then return end
		bilder += 1
		local auge, blick = cam.CFrame.Position, cam.CFrame.LookVector
		local c = spieler and spieler.Character
		local w = c and c.PrimaryPart
		for i, p in P.portale do
			local r = p.basis.Position - auge
			local weit = r.Magnitude
			-- nur, was man sieht; auf „Mittel“ sind weit entfernte Portale jedes zweite Bild dran
			if weit < P.WEIT and (weit < 20 or r:Dot(blick) > weit * 0.2) and p.tief.Parent then
				if Leistung.stufe >= 3 or weit < 35 then P.bewegen(p, dt, auge, w and w.Position)
				elseif (bilder + i) % 2 == 0 then P.bewegen(p, dt * 2, auge, w and w.Position) end
			end
		end
	end)
end

return P
