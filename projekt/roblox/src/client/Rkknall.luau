--!strict
-- Raketenkrieg: die Wucht der Einschläge. Raketenbild.luau ruft hier auf, was zu Feuerball und Erdfontäne dazukommt: Druckwelle, fliegende Trümmer, glühender
-- Krater, Rauch und Glut danach – und die ganz eigenen Explosionen von Koloss, Streurakete, Bunkerbrecher und Störrakete.
-- Alles kommt aus Vorräten mit fester Größe. Rauch, der länger steht, beginnt über Kopfhöhe (KN.UEBER): Dahinter kann sich niemand verstecken, und wer auf
-- „Niedrig“ spielt, sieht nicht mehr als die anderen. Am Boden bleibt nur dünner Staub für höchstens eine Sekunde.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local TweenService = game:GetService("TweenService")
local Leistung = require(script.Parent.Leistung)
local Effekte = require(script.Parent.Effekte)
local Ton = require(script.Parent.Ton)
local Knallbild = require(script.Parent.Knallbild)
local Knallton = require(script.Parent.Knallton)
local W = Effekte.bausteine

local KN = {}
KN.UEBER = 9 -- Studs über dem Boden: Tiefer fängt kein stehender Rauch an (ein Roboter ist 5 hoch, die Wolken reichen 3,5 nach unten)
KN.STUECKE = Knallbild.STUECKE -- so viele Trümmerstücke fliegen höchstens zugleich (derselbe Vorrat wie bei den Granaten)
KN.NACHRAUCH = { 1, 3, 4 } -- so viele Einschläge rauchen höchstens zugleich nach
KN.STREUPAUSE = 0.22 -- Streurakete: so viele Sekunden zündet jeder weitere Sprengkopf später (dazu kommen 0,12 vom Server: gut drei je Sekunde)

local rgb = Color3.fromRGB
local NEON, METALL, STEIN = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Concrete
local SCHWARZ, BETON, STAUB = rgb(34, 32, 34), rgb(150, 146, 138), rgb(188, 176, 158)
local function stufe(): number return math.clamp(Leistung.stufe, 1, 3) end
local function weg(pos: Vector3): number
	local cam = workspace.CurrentCamera
	return if cam then (cam.CFrame.Position - pos).Magnitude else 0
end

-- ---------- Töne: nah und fern verschieden (Knallton.luau) ----------
-- Zusatztöne der großen Raketen kommen wie der Knall selbst mit der Laufzeit des Schalls an; von Weitem ohne Höhen
function KN.spaet(pos: Vector3, tun: (SoundGroup) -> ())
	local d = weg(pos)
	local g = if d > Knallton.FERN then Knallton.wegFern() else Knallton.wegNah()
	local sek = Knallton.laufzeit(d)
	if sek <= 0.01 then tun(g) else task.delay(sek, tun, g) end
end

-- ---------- Trümmer ----------
KN.fliegen = 0 -- so viele Stücke sind gerade zu sehen
-- Glühende Stücke ziehen eine Spur aus Glut und Rauch hinter sich her, prallen auf, rollen aus und bleiben kurz liegen (Knallbild.luau)
function KN.truemmer(pos: Vector3, wucht: number, n0: number, farben: { Color3 }, stoff: Enum.Material?)
	Knallbild.werfen(pos, n0, { wucht = wucht, farben = farben, stoff = stoff, glut = 2 })
	KN.fliegen = Knallbild.fliegen
end

-- ---------- Druckwelle: ein flacher Wall aus Staub, der über den Boden davonjagt ----------
function KN.druckwelle(pos: Vector3, weit: number, farbe: Color3?)
	Knallbild.druckwelle(pos, weit, farbe, if stufe() >= 2 then 22 else 12)
	Effekte.ring(pos + Vector3.new(0, 0.25, 0), (farbe or STAUB):Lerp(Color3.new(1, 1, 1), 0.35), weit, math.clamp(weit / 90, 0.35, 0.8), 0.55)
end

-- ---------- Glühender Krater ----------
-- In der Mitte glimmt der aufgerissene Boden, ringsum liegt ein weicher Schein, der langsam dunkel wird
local krater = W.reihum(6, function(): Part
	local p = W.teil("Glutkrater", Enum.PartType.Cylinder, NEON)
	p.Transparency = 1
	p.Parent = W.ordner()
	return p
end, W.da)
local schein = W.reihum(6, function(): Part
	local p = W.teil("Glutschein")
	p.Transparency = 1
	local d = Instance.new("Decal")
	d.Name = "Bild"
	d.Face = Enum.NormalId.Top
	d.Texture = W.SCHEIN
	d.Transparency = 1
	d.Parent = p
	p.Parent = W.ordner()
	return p
end, W.da)
function KN.krater(pos: Vector3, weit: number, sek: number, farbe: Color3?)
	local p = krater()
	local f = farbe or rgb(255, 116, 36)
	p.Color = f
	p.Size = Vector3.new(0.1, weit * 0.42, weit * 0.36)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, math.random() * 6.28, 0) * CFrame.Angles(0, 0, math.pi / 2)
	p.Transparency = 0.35
	-- glüht aus: erst dunkelrot, dann weg
	TweenService:Create(p, TweenInfo.new(sek, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Color = f:Lerp(rgb(70, 10, 4), 0.85), Size = Vector3.new(0.1, weit * 0.24, weit * 0.2) }):Play()
	local s = schein()
	s.Size = Vector3.new(weit * 1.5, 0.05, weit * 1.35)
	s.CFrame = CFrame.new(pos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, math.random() * 6.28, 0)
	local b = s:FindFirstChild("Bild") :: Decal
	b.Color3 = f
	b.Transparency = 0.25
	TweenService:Create(b, TweenInfo.new(sek * 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Color3 = f:Lerp(rgb(70, 10, 4), 0.7) }):Play()
end

-- ---------- Rauch und Glut danach ----------
type Nach = { teil: Part, bis: number }
local nach: { Nach } = {}
local nachOrt = W.reihum(4, function(): Part
	local p = W.teil("Nachbrand")
	p.Transparency = 1
	p.Size = Vector3.new(2, 0.4, 2)
	local r = W.strahler(p, "Nachrauch", W.RAUCH, 3.6, 5, 9, W.zahl(2, 5, 7), W.zahl(1, 0.45, 0.65, 1), rgb(78, 72, 70), 0)
	r.EmissionDirection = Enum.NormalId.Top
	r.Acceleration = Vector3.new(0.9, 1.8, 0.3)
	r.RotSpeed = NumberRange.new(-24, 24)
	local g = W.strahler(p, "Nachglut", W.SCHEIN, 2.4, 6, 60, W.zahl(0.24, 0.3, 0.05), W.zahl(0.3, 0, 1), rgb(255, 150, 60), 1)
	g.Color = ColorSequence.new(rgb(255, 206, 120), rgb(214, 54, 18))
	g.Acceleration = Vector3.new(1.4, -4, 0.4)
	g.Drag = 0.8
	-- Unten im Krater: kleine Flammen und ein dünner Faden Rauch, der bis zur Wolke hinaufzieht. Fast durchsichtig und schmal – dahinter steht niemand versteckt
	local a = Instance.new("Attachment")
	a.Name = "Grund"
	a.Position = Vector3.new(0, 0.3 - KN.UEBER, 0)
	a.Parent = p
	local f = W.strahler(a, "Kraterflammen", W.FEUER, 0.6, 4, 26, W.zahl(0.9, 1.3, 0.2), W.zahl(0.25, 0.4, 1), rgb(255, 176, 80), 0.9)
	f.Color = ColorSequence.new(rgb(255, 214, 130), rgb(214, 66, 22))
	f.Acceleration = Vector3.new(0, 4, 0)
	local d = W.strahler(a, "Kraterdunst", W.RAUCH, 1.5, 8, 7, W.zahl(0.5, 1.2, 1.9), W.zahl(0.86, 0.74, 1), rgb(96, 90, 86), 0)
	d.Speed = NumberRange.new(6, 8)
	d.Acceleration = Vector3.new(0.4, 1, 0.1)
	d.RotSpeed = NumberRange.new(-40, 40)
	p.Parent = W.ordner()
	return p
end, W.da)
local function aus(p: Part)
	for _, e in p:GetDescendants() do if e:IsA("ParticleEmitter") then e.Enabled = false end end
end
function KN.nachbrand(pos: Vector3, f: number, sek: number, farbe: Color3?)
	while #nach >= KN.NACHRAUCH[stufe()] do -- der älteste geht aus
		local alt = table.remove(nach, 1) :: Nach
		aus(alt.teil)
	end
	local p = nachOrt()
	p.CFrame = CFrame.new(pos + Vector3.new(0, KN.UEBER, 0))
	local r, g = p:FindFirstChild("Nachrauch") :: ParticleEmitter, p:FindFirstChild("Nachglut") :: ParticleEmitter
	r.Size = W.zahl(1.6 * f, 3.6 * f, 5 * f)
	r.Color = ColorSequence.new(farbe or rgb(78, 72, 70), rgb(132, 126, 122))
	r.Rate, g.Rate = W.menge(5), W.menge(6)
	r.Enabled, g.Enabled = true, true
	local fl, d = p:FindFirstChild("Kraterflammen", true) :: ParticleEmitter, p:FindFirstChild("Kraterdunst", true) :: ParticleEmitter
	fl.Size = W.zahl(0.7 * f, 1.1 * f, 0.15)
	fl.Rate, d.Rate = W.menge(6), W.menge(4)
	fl.Enabled, d.Enabled = true, Leistung.stufe >= 2
	table.insert(nach, { teil = p, bis = os.clock() + sek })
end
function KN.nachZahl(): number return #nach end

-- ---------- Die vier eigenen ----------
type Werk = { gross: (Vector3, number, Color3?, number) -> (), klein: (Vector3, number, Color3?) -> (), pilz: (Vector3) -> (), ringsum: (ParticleEmitter) -> () }

function KN.bauen(h: Werk): { [string]: (Vector3, number, Color3?, number?) -> () }
	-- Streurakete: Die fünf Sprengköpfe bohren sich nacheinander hinein, bleiben glühend stecken und gehen der Reihe nach hoch – fünf einzelne, scharfe Schläge.
	-- Der Server zählt den Schaden schon beim Aufschlag; die Zündung kommt für die hinteren bis zu KN.STREUPAUSE × 4 später
	local nest = W.reihum(6, function(): Part
		local p = W.teil("Streunest")
		p.Transparency = 1
		local k = W.strahler(p, "Streukugeln", W.SCHEIN, 0.75, 34, 62, W.zahl(0.9, 0.7, 0.3), W.zahl(0, 0, 1), rgb(255, 190, 80), 1)
		k.Color = ColorSequence.new(rgb(255, 236, 170), rgb(255, 128, 30))
		k.Acceleration = Vector3.new(0, -86, 0)
		local s = W.strahler(p, "Einstich", W.RAUCH, 0.5, 16, 40, W.zahl(0.5, 1.4, 1.8), W.zahl(0.3, 0.6, 1), rgb(168, 150, 128), 0)
		s.Drag = 3
		-- schlanke Stichflamme: So ist jeder einzelne Schlag auch von weitem zu zählen
		local f = W.strahler(p, "Stichflamme", W.FEUER, 0.6, 44, 11, W.zahl(2.4, 4.4, 1.4), W.zahl(0, 0.2, 1), rgb(255, 186, 90), 0.9)
		f.EmissionDirection = Enum.NormalId.Top
		f.Drag = 2.6
		p.Parent = W.ordner()
		return p
	end, W.da)
	local kopf = W.reihum(4, function(): Part
		local p = W.teil("Streukopf", nil, METALL)
		p.Size = Vector3.new(0.6, 1.5, 0.6)
		p.Color = rgb(232, 96, 34)
		p.Transparency = 1
		p.Parent = W.ordner()
		return p
	end, W.da)
	local function streu(pos: Vector3, radius: number, boden: Color3?, i: number?)
		local p = nest()
		p.CFrame = CFrame.new(pos + Vector3.new(0, 0.8, 0))
		local function zuenden()
			h.klein(pos, radius * 1.4, boden)
			W.ausstossen(p, "Stichflamme", 9)
			W.ausstossen(p, "Streukugeln", 9)
			KN.truemmer(pos, 0.8, 3, { SCHWARZ, boden or BETON })
			Effekte.ring(pos + Vector3.new(0, 0.3, 0), rgb(224, 196, 160), radius * 2, 0.4, 0.5)
		end
		local spaet = (i or 0) * KN.STREUPAUSE
		if spaet <= 0 then
			zuenden()
			return
		end
		W.ausstossen(p, "Einstich", 4)
		local k = kopf()
		k.CFrame = CFrame.new(pos + Vector3.new(0, 0.35, 0)) * CFrame.Angles(0.35, (i or 0) * 1.3, 0.2)
		k.Transparency = 0
		task.delay(spaet, function()
			k.Transparency = 1
			zuenden()
		end)
	end

	-- Bunkerbrecher: Er schlägt erst ein – ein dünner Strahl aus Betonstaub –, dann sprengt er von innen: Platten fliegen, Staub jagt flach davon
	local bohrung = W.reihum(2, function(): Part
		local p = W.teil("Bunkerloch")
		p.Transparency = 1
		p.Size = Vector3.new(3, 0.4, 3)
		local s = W.strahler(p, "Betonstrahl", W.RAUCH, 0.9, 66, 5, W.zahl(0.8, 2.2, 3.4), W.zahl(0.25, 0.55, 1), rgb(176, 170, 160), 0)
		s.Drag = 1.4
		local b = W.strahler(p, "Betonstaub", W.RAUCH, 0.95, 46, 3, W.zahl(1.6, 3.4, 4.2), W.zahl(0.62, 0.72, 1), rgb(188, 180, 166), 0)
		h.ringsum(b)
		b.Drag = 2.4
		p.Parent = W.ordner()
		return p
	end, W.da)
	local PLATTEN = { BETON, rgb(118, 114, 108), rgb(172, 166, 156), rgb(92, 88, 86) }
	local function bunker(pos: Vector3, radius: number, boden: Color3?)
		local p = bohrung()
		p.CFrame = CFrame.new(pos + Vector3.new(0, 0.4, 0))
		W.ausstossen(p, "Betonstrahl", 14)
		Effekte.funken(pos + Vector3.new(0, 0.6, 0), rgb(255, 226, 170), 3)
		Effekte.ring(pos + Vector3.new(0, 0.3, 0), rgb(206, 212, 224), radius, 0.25, 0.4)
		KN.spaet(pos, function(g) Ton.ton("rk_klack", 0.62, 1, pos, 260, g) end)
		task.delay(0.26, function()
			h.gross(pos, radius * 1.15, boden or BETON, 1.25)
			W.ausstossen(p, "Betonstaub", 22)
			KN.truemmer(pos, 1.5, 14, PLATTEN, STEIN)
			KN.druckwelle(pos, radius * 2.8, rgb(198, 194, 186))
			KN.spaet(pos, function(g) Ton.ton("rk_presse", 0.95, 0.8, pos, 280, g) end) -- Beton reißt
		end)
	end

	-- Störrakete: kaum Feuer. Die Luft zieht sich zu einer violetten Kugel zusammen und schnellt wieder auf, danach flirren Störflocken herab
	local kugel = W.reihum(2, function(): Part
		local p = W.teil("Stoerkugel", Enum.PartType.Ball, Enum.Material.ForceField)
		p.Color = rgb(178, 96, 255)
		p.Transparency = 1
		local s = W.strahler(p, "Stoerflocken", W.SPAN, 1.9, 24, 180, W.zahl(0.5, 0.42, 0.3), W.zahl(0, 0.2, 0.2, 1), rgb(196, 130, 255), 1)
		s.Color = ColorSequence.new(rgb(240, 222, 255), rgb(150, 60, 240))
		s.Drag = 2.6
		s.Acceleration = Vector3.new(0, -5, 0)
		s.RotSpeed = NumberRange.new(0)
		s.Rotation = NumberRange.new(0)
		p.Parent = W.ordner()
		return p
	end, W.da)
	local function stoerung(pos: Vector3, radius: number, boden: Color3?)
		h.gross(pos, 7, boden, 0.5)
		local p = kugel()
		local mitte = pos + Vector3.new(0, 3, 0)
		p.CFrame = CFrame.new(mitte)
		p.Size = Vector3.new(radius, radius, radius)
		p.Transparency = 0.35
		TweenService:Create(p, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(1.5, 1.5, 1.5), Transparency = 0 }):Play()
		Ton.ton("rk_emp", 1.25, 0.8, pos, 320)
		task.delay(0.3, function()
			p.Transparency = 0.1
			TweenService:Create(p, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(radius * 2.2, radius * 2.2, radius * 2.2) }):Play()
			TweenService:Create(p, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Transparency = 1 }):Play()
			W.ausstossen(p, "Stoerflocken", 34)
			Effekte.blitzlicht(mitte, rgb(180, 110, 255), 40, 0.7)
			Ton.ton("rk_blitz", 0.6, 0.8, pos, 300)
		end)
		for i = 0, 2 do
			task.delay(0.3 + i * 0.16, function() Effekte.ring(pos + Vector3.new(0, 0.5 + i * 1.6, 0), rgb(190, 120, 255), radius * (1.4 + i * 0.5), 0.6) end)
		end
	end

	-- Koloss: der größte Knall im Spiel – Pilz, zwei Druckwellen, Nachexplosionen im Kreis, ein Krater, der lange glüht, und Glutregen
	local regen = W.reihum(1, function(): Part
		local p = W.teil("Kolossregen")
		p.Transparency = 1
		local g = W.strahler(p, "Glutfall", W.SCHEIN, 3.2, 9, 180, W.zahl(0.5, 0.42, 0.1), W.zahl(0.2, 0, 0.1, 1), rgb(255, 160, 70), 1)
		g.Color = ColorSequence.new(rgb(255, 220, 140), rgb(220, 58, 20))
		g.Shape = Enum.ParticleEmitterShape.Box
		g.Acceleration = Vector3.new(1.5, -11, 0.5)
		g.Drag = 0.5
		p.Parent = W.ordner()
		return p
	end, W.da)
	local function koloss(pos: Vector3, radius: number, boden: Color3?)
		h.gross(pos, radius, boden, 2.6)
		h.pilz(pos)
		Effekte.blitzlicht(pos + Vector3.new(0, 8, 0), rgb(255, 214, 150), 60, 1.4)
		KN.druckwelle(pos, radius * 4.4)
		KN.truemmer(pos, 2, 22, { SCHWARZ, rgb(84, 76, 70), rgb(120, 104, 86), rgb(58, 60, 70) })
		KN.krater(pos, radius * 1.1, 9)
		KN.spaet(pos, function(g)
			Ton.ton("rk_titan", 0.85, 1.2, pos, 620, g)
			Ton.ton("rk_druck", 0.7, 1, pos, 460)
			Ton.ton("rk_kette", 0.7, 0.6, pos, 560, g)
		end)
		task.delay(0.16, function() KN.druckwelle(pos, radius * 3, rgb(150, 132, 112)) end)
		for i = 1, if Leistung.stufe >= 2 then 5 else 2 do
			task.delay(0.55 + i * 0.17, function()
				local w = i * 2.51
				local da = pos + Vector3.new(math.cos(w) * radius * 0.75, 1.2, math.sin(w) * radius * 0.75)
				Effekte.explosion(da, 6, "rakete")
				KN.spaet(da, function(g) Ton.ton("rk_klein", 0.62 + i * 0.05, 0.5, da, 320, g) end)
			end)
		end
		local r = regen()
		r.Size = Vector3.new(radius * 2.2, 2, radius * 2.2)
		r.CFrame = CFrame.new(pos + Vector3.new(0, 26, 0))
		for i = 1, 6 do task.delay(0.8 + i * 0.5, function() W.ausstossen(r, "Glutfall", 7) end) end
		task.delay(1.3, function() KN.spaet(pos, function() Ton.ton("rk_grollen", 0.8, 0.8, pos, 760, Knallton.wegFern()) end) end)
		-- Auch wer weit weg steht, spürt ihn
		Effekte.beben = math.min(1, Effekte.beben + 0.12 + math.clamp(1 - weg(pos) / 460, 0, 1) * 0.5)
	end
	return { streu = streu, bunker = bunker, stoerung = stoerung, koloss = koloss }
end

-- Jedes Bild (Raketenbild.luau)
function KN.bild(jetzt: number)
	Knallbild.stueckBild()
	KN.fliegen = Knallbild.fliegen
	local erste = nach[1]
	if erste and jetzt >= erste.bis then
		table.remove(nach, 1)
		aus(erste.teil)
	end
end
-- Match vorbei
function KN.alleWeg()
	Knallbild.leeren()
	KN.fliegen = 0
	for _, x in nach do
		aus(x.teil)
	end
	table.clear(nach)
end

return KN
