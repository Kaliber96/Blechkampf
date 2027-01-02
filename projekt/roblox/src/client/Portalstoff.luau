--!strict
-- Portalstoff (25.12., Sog 02.01.): Woran man die Spielart eines Portals erkennt – an Farbe, Stoff und Bewegung. Drei Dinge je Spielart:
--   werfen: das Zeug, das aus dem Riss fliegt (Späne, Hülsen, Eis, Asche, Abgas, Sporen …), schon in der zweiten Fassung der Portale erprobt
--   ziehen: was in den Wirbel gesogen wird. Es hängt an der innersten Scheibe (Portalwirbel.luau): fliegt geradewegs auf die Mitte zu, während sich die Scheibe dreht – Spiralen
--   Bruch: Farben und Material der Randsteine, der Bruchkante und der Splitter, die um den Riss schweben (Portalriss.luau stellt sie auf, Portalbild.luau bewegt sie), dazu der Himmel
--   der Welt dahinter. Die große Form ringsum (Klingen, Patronen, Rippen …) steht in Portalkrone.luau
-- Hier stehen auch die kleinen Helfer für Verläufe, Teilchen und unsichtbare Träger, die alle Portal-Dateien brauchen.
local ST = {}
local BILD = "rbxasset://textures/particles/"
ST.FLECK, ST.WELLE, ST.RAUCH = BILD .. "explosion01_implosion_main.dds", BILD .. "explosion01_shockwave_main.dds", BILD .. "smoke_main.dds"
ST.FLAMME, ST.FEUER, ST.SPLITTER = BILD .. "fire_main.dds", BILD .. "explosion01_core_main.dds", BILD .. "SquareParticle.png"
local FLECK, RAUCH, FLAMME, FEUER, SPLITTER = ST.FLECK, ST.RAUCH, ST.FLAMME, ST.FEUER, ST.SPLITTER
local WEISS = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB

export type Quelle = { e: ParticleEmitter, rate: number, leben: number, bis: number, stoss: number, nur: string? } -- leben: im Mittel, bis: höchstens; stoss: so viele bei einer Druckwelle; nur: „fuehrt“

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
local function traeger(name: string, cf: CFrame, groesse: Vector3, eltern: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size, p.CFrame = groesse, cf
	p.Parent = eltern
	return p
end

local function quelle(liste: { Quelle }, name: string, an: Instance, textur: string, rate: number, leben0: number, leben1: number, stoss: number, setzen: (ParticleEmitter) -> (), nur: string?): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = textur
	e.LightEmission, e.LightInfluence = 1, 0
	e.EmissionDirection = Enum.NormalId.Back -- aus dem Riss heraus, auf den Betrachter zu
	e.Rotation = NumberRange.new(0, 360)
	e.Lifetime = NumberRange.new(leben0, leben1)
	e.Rate = 0 -- setzt Portalbild.mengen
	setzen(e)
	e.Parent = an
	table.insert(liste, { e = e, rate = rate, leben = (leben0 + leben1) / 2, bis = leben1, stoss = stoss, nur = nur })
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

-- Ein Sog: entsteht rings um die Öffnung und läuft nach innen, erst langsam, dann immer schneller. Klein anfangen, in der Mitte verlöschen: So blitzt nichts auf
local function sog(l: { Quelle }, name: string, an: Instance, textur: string, rate: number, stoss: number, setzen: (ParticleEmitter) -> ())
	quelle(l, name, an, textur, rate, 1.5, 2.2, stoss, function(e)
		e.Shape, e.ShapeStyle, e.ShapeInOut = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Inward
		e.LockedToPart = true
		wurf(e, 2.8, 3.8, 5, Vector3.zero, -0.55, 0)
		e.Size, e.Transparency = reihe(0, 0, 0.3, 1, 0.8, 0.55, 1, 0), reihe(0, 1, 0.22, 0.1, 0.8, 0.15, 1, 1)
		e.Brightness = 1.7
		setzen(e)
	end)
end

-- kante: Farbe des Randes (kante2: rechts eine andere) · kern: der gleißende Faden darin · farben: Bruchstücke · glut: die wenigen, die glühen · gang: wie sie sich bewegen (Portalbild.luau)
-- fels: Randsteine und Bruchkante (zwei Töne) aus felsstoff · himmel: oben, Mitte, am Horizont · schatten: so dunkel sind die nächsten Schattenrisse der Welt
-- rund: Hülsen statt Keile · platte: flache Bleche statt Keile · zweit: zweite Farbe in der Tiefe · werfen(Liste, Fläche, aus der es kommt, Farbe) · ziehen(Liste, Scheibe des Wirbels, beide Stoffe (nur „Hoch“), Düse der Rakete)
-- arm: zweite Farbe für die Lichtbahnen des Wirbels (sonst kante2 oder kante)
export type Stoff = { kante: Color3, kante2: Color3?, arm: Color3?, kern: Color3, farben: { Color3 }, stoff: Enum.Material, glanz: number, durch: number?, glut: Color3, gang: string, rund: boolean?, platte: boolean?,
	fels: { Color3 }, felsstoff: Enum.Material, felsglanz: number?, himmel: { Color3 }, schatten: Color3, zweit: Color3, werfen: (l: { Quelle }, mund: Part, f: Color3) -> (), ziehen: (l: { Quelle }, an: Instance, zwei: boolean, duese: Instance?) -> () }
local ALLE: { [string]: Stoff } = {
	-- Deathmatch: glühende Metallspäne regnen heraus, Glut steigt auf
	-- (Der Himmel ist fast schwarz und jede zweite Bahn orange: Rot auf Rot war in echtem Roblox eine platte Fläche, vom Wirbel sah man nichts)
	dm = { kante = rgb(255, 44, 48), arm = rgb(255, 132, 44), kern = rgb(255, 206, 170), farben = { rgb(86, 62, 56), rgb(58, 56, 62), rgb(112, 66, 46) }, stoff = Enum.Material.CorrodedMetal, glanz = 0, glut = rgb(255, 96, 24), gang = "ruckt",
		fels = { rgb(92, 72, 76), rgb(62, 50, 56) }, felsstoff = Enum.Material.CorrodedMetal, himmel = { rgb(14, 2, 8), rgb(98, 14, 20), rgb(255, 160, 84) }, schatten = rgb(26, 5, 12),
		zweit = rgb(255, 116, 26), werfen = function(l, mund, _)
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
	end, ziehen = function(l, an, zwei)
		sog(l, "Glutsog", an, FLECK, 15, 14, function(e)
			e.Squash, e.RotSpeed = reihe(0, 0.2, 1, 1.1), NumberRange.new(-60, 60)
			e.Color = farben(rgb(255, 120, 40), rgb(255, 196, 120), rgb(255, 70, 30))
		end)
		if zwei then
			sog(l, "Blechsog", an, SPLITTER, 6, 8, function(e) -- Blechfetzen, matt: Sie fangen nur wenig Licht
				e.RotSpeed, e.Squash, e.LightEmission, e.Brightness = NumberRange.new(-420, 420), reihe(0, 0.6, 0.5, -0.4, 1, 0.6), 0.1, 1
				e.Size, e.Color = reihe(0, 0, 0.3, 0.6, 1, 0.1), farben(rgb(150, 84, 64), rgb(255, 110, 50))
			end)
			quelle(l, "Glutnebel", (an.Parent :: Instance):FindFirstChild("Portalboden") or an, RAUCH, 3, 2.8, 4, 2, function(e) -- rot angeleuchteter Rauch kriecht über die Schwelle (die anderen Spielarten haben schon ihren eigenen Dampf)
				wurf(e, 0.3, 1.2, 55, Vector3.new(0, -0.15, 0), 0.5, 14)
				e.Size, e.Transparency = reihe(0, 3, 1, 8), reihe(0, 1, 0.25, 0.45, 0.6, 0.6, 1, 1)
				e.Color = farben(rgb(190, 46, 40), rgb(110, 34, 38))
				e.LightEmission, e.Brightness = 0.25, 0.8
			end)
		end
	end },
	-- Team-Deathmatch: Von links stürmt Rot, von rechts Blau, vor dem Schlund prallen sie aufeinander
	tdm = { kante = rgb(255, 58, 52), kante2 = rgb(64, 124, 255), kern = rgb(236, 236, 255), farben = { rgb(196, 36, 34), rgb(34, 82, 214), rgb(150, 24, 26) }, stoff = Enum.Material.Metal, glanz = 0.12, glut = rgb(255, 60, 52), gang = "prallt",
		fels = { rgb(96, 98, 112), rgb(70, 72, 86) }, felsstoff = Enum.Material.Metal, himmel = { rgb(18, 10, 44), rgb(122, 50, 170), rgb(246, 206, 255) }, schatten = rgb(14, 8, 30),
		zweit = rgb(64, 124, 255), werfen = function(l, mund, _)
		for i, s in { -1, 1 } do
			local a = Instance.new("Attachment")
			a.Name = "Seite"
			a.CFrame = CFrame.lookAt(Vector3.new(s * 7.6, -3, 0.4), Vector3.new(-s * 3, 0, 5))
			a:SetAttribute("Heer", s) -- Rot gehört an die rote Hälfte des Rahmens, von beiden Seiten gesehen (Portalbild.richten)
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
	end, ziehen = function(l, an, zwei)
		local rot, blau = rgb(255, 62, 52), rgb(70, 130, 255)
		for i, ton in if zwei then { rot, blau } else { rot } do -- beide Heere stürzen in denselben Schlund (sparsam: eine Quelle, die von Rot nach Blau umschlägt)
			sog(l, if i == 1 then "Rotsog" else "Blausog", an, FLECK, 10, 11, function(e)
				e.Squash = reihe(0, 0.3, 1, 1)
				e.Color = if zwei then farben(ton, ton:Lerp(WEISS, 0.3), ton) else farben(rot, blau)
			end)
		end
	end },
	-- Gun Game: Hülsen fliegen heraus und fallen, dazwischen zieht Pulverdampf
	gg = { kante = rgb(255, 200, 56), kern = rgb(255, 244, 200), farben = { rgb(224, 178, 82), rgb(74, 74, 82), rgb(206, 152, 58) }, stoff = Enum.Material.Metal, glanz = 0.25, glut = rgb(255, 176, 60), gang = "laedt", rund = true,
		fels = { rgb(118, 100, 66), rgb(80, 70, 52) }, felsstoff = Enum.Material.Metal, felsglanz = 0.08, himmel = { rgb(52, 34, 8), rgb(176, 108, 18), rgb(255, 226, 140) }, schatten = rgb(36, 22, 6),
		zweit = rgb(255, 186, 62), werfen = function(l, mund, _)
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
	end, ziehen = function(l, an, zwei)
		sog(l, "Messingsog", an, SPLITTER, 11, 10, function(e) -- Hülsen taumeln hinein
			e.RotSpeed, e.Squash, e.LightEmission, e.Brightness = NumberRange.new(-520, 520), reihe(0, 1.5, 1, 1.5), 0.3, 1.3
			e.Size, e.Color = reihe(0, 0, 0.3, 0.85, 1, 0.2), farben(rgb(190, 132, 48), rgb(255, 222, 130), rgb(210, 140, 44))
		end)
		if zwei then
			sog(l, "Pulversog", an, FLECK, 8, 9, function(e)
				e.Size, e.Color = reihe(0, 0, 0.3, 0.7, 1, 0), farben(rgb(255, 190, 70), rgb(255, 150, 40))
			end)
		end
	end },
	-- Blitz (schnelle Runde): Eissplitter schießen heraus und bremsen in der Luft, Frostnebel kriecht nach unten
	bz = { kante = rgb(110, 196, 255), kern = rgb(236, 250, 255), farben = { rgb(168, 214, 246), rgb(120, 176, 232), rgb(212, 236, 252) }, stoff = Enum.Material.Glass, glanz = 0.2, durch = 0.28, glut = rgb(120, 214, 255), gang = "friert",
		fels = { rgb(160, 204, 236), rgb(106, 158, 208) }, felsstoff = Enum.Material.Ice, felsglanz = 0.1, himmel = { rgb(8, 28, 82), rgb(38, 128, 220), rgb(220, 250, 255) }, schatten = rgb(8, 30, 70),
		zweit = rgb(104, 170, 255), werfen = function(l, mund, _)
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
	end, ziehen = function(l, an, zwei)
		sog(l, "Nadelsog", an, FLECK, 17, 15, function(e) -- Eisnadeln, lang und dünn
			e.Squash, e.RotSpeed = reihe(0, 2.6, 1, 1.4), NumberRange.new(-90, 90)
			e.Size, e.Color = reihe(0, 0, 0.3, 1.25, 1, 0.1), farben(rgb(120, 196, 255), rgb(214, 244, 255), rgb(90, 170, 255))
		end)
		if zwei then
			sog(l, "Schneesog", an, FLECK, 7, 6, function(e)
				e.Size, e.Color, e.Brightness = reihe(0, 0, 0.3, 0.55, 1, 0), farben(rgb(220, 240, 255), rgb(150, 210, 255)), 1.3
			end)
		end
	end },
	-- Klassik (Runden mit Fähigkeiten): glimmende Asche steigt, violette Schleier wehen
	kl = { kante = rgb(176, 86, 255), kern = rgb(244, 224, 255), farben = { rgb(46, 34, 66), rgb(30, 24, 44), rgb(74, 46, 112) }, stoff = Enum.Material.SmoothPlastic, glanz = 0.22, glut = rgb(190, 96, 255), gang = "schwebt",
		fels = { rgb(76, 58, 108), rgb(50, 38, 74) }, felsstoff = Enum.Material.Basalt, felsglanz = 0.06, himmel = { rgb(24, 6, 58), rgb(122, 40, 214), rgb(240, 190, 255) }, schatten = rgb(20, 7, 44),
		zweit = rgb(158, 72, 255), werfen = function(l, mund, _)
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
	end, ziehen = function(l, an, zwei)
		sog(l, "Zaubersog", an, FLECK, 14, 14, function(e)
			e.Size, e.Color = reihe(0, 0, 0.25, 1.1, 0.5, 0.6, 0.75, 1, 1, 0), farben(rgb(150, 90, 255), rgb(226, 160, 255), rgb(150, 60, 255)) -- sie glimmen im Flug auf und ab
		end)
		if zwei then
			sog(l, "Kristallsog", an, FLECK, 7, 7, function(e)
				e.Squash, e.RotSpeed = reihe(0, 1.6, 1, 1.6), NumberRange.new(-180, 180)
				e.Size, e.Color = reihe(0, 0, 0.3, 0.9, 1, 0), farben(rgb(120, 220, 255), rgb(170, 110, 255))
			end)
		end
	end },
	-- Raketenkrieg: Triebwerksfeuer schlägt unten heraus, dicker Rauch wälzt sich über den Boden
	rk = { kante = rgb(255, 122, 24), kern = rgb(255, 240, 206), farben = { rgb(106, 106, 112), rgb(64, 64, 70), rgb(178, 84, 36) }, stoff = Enum.Material.DiamondPlate, glanz = 0.05, glut = rgb(255, 150, 60), gang = "faucht", platte = true,
		fels = { rgb(116, 114, 120), rgb(80, 76, 82) }, felsstoff = Enum.Material.DiamondPlate, himmel = { rgb(26, 24, 58), rgb(214, 86, 24), rgb(255, 214, 130) }, schatten = rgb(30, 14, 18),
		zweit = rgb(255, 128, 36), werfen = function(l, mund, _)
		local a = traeger("Duese", mund.CFrame * CFrame.new(0, -4.1, 0) * CFrame.Angles(0.5, 0, 0), Vector3.new(8, 1.2, 0.2), mund) -- schräg nach unten
		quelle(l, "Abgas", a, RAUCH, 15, 1.8, 2.6, 7, function(e)
			wurf(e, 9, 14, 38, Vector3.new(0, 2.2, 0), 1.7, 60)
			e.Size, e.Transparency = reihe(0, 1.6, 0.3, 4.4, 1, 8), reihe(0, 0.5, 0.15, 0, 0.6, 0.3, 1, 1)
			e.Color = farben(rgb(236, 140, 70), rgb(176, 112, 88), rgb(120, 106, 112), rgb(96, 90, 100))
			e.LightEmission, e.Brightness = 0.15, 1.1
		end)
		quelle(l, "Funken", a, FLECK, 14, 0.7, 1.2, 12, function(e)
			wurf(e, 14, 26, 42, Vector3.new(0, -16, 0), 0.6, 0)
			striche(e, 2)
			e.Size = reihe(0, 0.7, 1, 0.1)
			e.Color = farben(rgb(255, 240, 190), rgb(255, 120, 30))
			e.Brightness = 2
		end)
	end, ziehen = function(l, an, zwei, duese)
		if duese then -- das Feuer der Rakete kommt aus ihrer Düse und wandert mit ihr
			quelle(l, "Triebwerk", duese, FEUER, 24, 0.3, 0.55, 8, function(e)
				e.EmissionDirection = Enum.NormalId.Bottom
				wurf(e, 10, 15, 7, Vector3.zero, 0.8, 120)
				e.Size, e.Transparency = reihe(0, 1.5, 0.3, 2.3, 1, 3.4), reihe(0, 0.15, 0.5, 0.25, 1, 1)
				e.Color = farben(rgb(255, 226, 160), rgb(255, 150, 60), rgb(206, 62, 26))
				e.LightEmission, e.Brightness, e.ZOffset = 0.9, 2.2, 0.4 -- farbig statt gleißend: Die Flammen liegen übereinander und wurden zusammen weiß
			end)
		end
		sog(l, "Funkensog", an, FLECK, 15, 14, function(e)
			e.Squash = reihe(0, 0.4, 1, 1.4)
			e.Color = farben(rgb(255, 110, 24), rgb(255, 190, 90), rgb(255, 90, 20))
		end)
		if zwei then
			sog(l, "Rauchsog", an, RAUCH, 3, 2, function(e) -- Rauchfetzen werden vom Wirbel geholt
				e.RotSpeed, e.LightEmission, e.Brightness = NumberRange.new(20, 60), 0.15, 0.9
				e.Size, e.Transparency, e.Color = reihe(0, 1.5, 0.5, 4.4, 1, 1.6), reihe(0, 1, 0.35, 0.35, 1, 1), farben(rgb(210, 140, 96), rgb(120, 84, 84))
			end)
		end
	end },
	-- Zombies: Sporen schweben träge in die Halle, giftiger Nebel sinkt aus dem Schlund
	zm = { kante = rgb(156, 240, 50), kern = rgb(238, 255, 186), farben = { rgb(74, 88, 54), rgb(56, 60, 46), rgb(96, 116, 58) }, stoff = Enum.Material.Slate, glanz = 0, glut = rgb(140, 236, 40), gang = "pumpt",
		fels = { rgb(86, 104, 66), rgb(60, 72, 50) }, felsstoff = Enum.Material.Slate, himmel = { rgb(6, 24, 12), rgb(74, 172, 36), rgb(222, 255, 130) }, schatten = rgb(6, 20, 10),
		zweit = rgb(150, 255, 40), werfen = function(l, mund, _)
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
	end, ziehen = function(l, an, zwei)
		sog(l, "Sporensog", an, FLECK, 13, 13, function(e)
			e.Size, e.Color = reihe(0, 0, 0.2, 0.8, 0.4, 1.3, 0.55, 0.8, 0.7, 1.2, 1, 0), farben(rgb(120, 220, 40), rgb(220, 255, 130), rgb(90, 190, 30))
		end)
		if zwei then
			sog(l, "Giftsog", an, RAUCH, 3, 2, function(e)
				e.RotSpeed, e.LightEmission, e.Brightness = NumberRange.new(20, 60), 0.4, 0.8
				e.Size, e.Transparency, e.Color = reihe(0, 1.5, 0.5, 4.6, 1, 1.6), reihe(0, 1, 0.35, 0.4, 1, 1), farben(rgb(130, 200, 50), rgb(40, 110, 34))
			end)
		end
	end },
}

ST.STOFFE = ALLE
-- Will der Spieler weniger Bewegung (Einstellung von Roblox)? Dann kein Beben, kein Ruck im Sichtfeld, keine Entladungen
function ST.ruhig(): boolean
	local ok, an = pcall(function(): boolean return (game:GetService("GuiService") :: any).ReducedMotionEnabled == true end)
	return ok and an
end
ST.reihe, ST.farben, ST.glutton, ST.traeger, ST.quelle, ST.striche, ST.wurf = reihe, farben, glutton, traeger, quelle, striche, wurf
return ST
