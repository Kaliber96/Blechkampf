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
local W = Effekte.bausteine

local KN = {}
KN.UEBER = 9 -- Studs über dem Boden: Tiefer fängt kein stehender Rauch an (ein Roboter ist 5 hoch, die Wolken reichen 3,5 nach unten)
KN.STUECKE = { 5, 14, 28 } -- so viele Trümmerstücke fliegen höchstens zugleich (Niedrig, Mittel, Hoch)
KN.NACHRAUCH = { 1, 3, 4 } -- so viele Einschläge rauchen höchstens zugleich nach
KN.STREUPAUSE = 0.22 -- Streurakete: so viele Sekunden zündet jeder weitere Sprengkopf später (dazu kommen 0,12 vom Server: gut drei je Sekunde)
KN.NAH, KN.FERN = 55, 150 -- bis hierher drückt es in der Brust, ab hier klingt es dumpf

local rgb = Color3.fromRGB
local NEON, GLATT, METALL, STEIN = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Concrete
local SCHWARZ, BETON = rgb(34, 32, 34), rgb(150, 146, 138)
local function stufe(): number return math.clamp(Leistung.stufe, 1, 3) end
local function weg(pos: Vector3): number
	local cam = workspace.CurrentCamera
	return if cam then (cam.CFrame.Position - pos).Magnitude else 0
end

-- ---------- Töne: nah und fern verschieden ----------
local druckAb = 0
-- Nah: Knall und ein Schlag Bass. Fern: tiefer und leiser, den Rest macht der Donner (Raketenbild.luau), der später ankommt
function KN.ton(name: string, tempo: number, laut: number, pos: Vector3, weit: number)
	local d = weg(pos)
	if d > KN.FERN then
		Ton.ton(name, tempo * 0.8, laut * 0.7, pos, weit)
		return
	end
	Ton.ton(name, tempo, laut, pos, weit)
	local jetzt = os.clock()
	if d < KN.NAH and jetzt >= druckAb then
		druckAb = jetzt + 0.6
		Ton.ton("rk_druck", 1.3, 0.35, pos, 90)
	end
end

-- ---------- Trümmer ----------
type Stueck = { teil: Part, v: Vector3, achse: Vector3, dreh: number, lage: CFrame, boden: number, bis: number, halb: number, fliegt: boolean, dicht: boolean }
local stuecke: { Stueck } = {}
local stueckNr = 0
KN.fliegen = 0 -- so viele Stücke sind gerade zu sehen
function KN.truemmer(pos: Vector3, wucht: number, n0: number, farben: { Color3 }, stoff: Enum.Material?)
	local hoechstens = KN.STUECKE[stufe()]
	for i = 1, math.max(1, W.menge(n0)) do
		stueckNr = stueckNr % hoechstens + 1
		local x = stuecke[stueckNr]
		if not x or not x.teil.Parent then
			local p = W.teil("Truemmer")
			p.Transparency = 1
			p.Parent = W.ordner()
			x = { teil = p, v = Vector3.zero, achse = Vector3.yAxis, dreh = 0, lage = CFrame.new(), boden = 0, bis = 0, halb = 0.2, fliegt = false, dicht = false }
			stuecke[stueckNr] = x
		end
		if not x.fliegt then KN.fliegen += 1 end
		local g = (0.4 + math.random() * 0.75) * math.min(1.25, wucht)
		x.teil.Size = Vector3.new(g * 1.5, g * 0.5, g)
		x.teil.Color = farben[i % #farben + 1]
		x.teil.Material = stoff or METALL
		x.teil.Transparency = 0
		local w = math.random() * 6.28
		local seite = 9 + math.random() * 17 * wucht
		x.v = Vector3.new(math.cos(w) * seite, 24 + math.random() * 24 * wucht, math.sin(w) * seite)
		x.achse = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit
		x.dreh = 4 + math.random() * 9
		x.halb = g * 0.25
		x.boden = pos.Y + x.halb
		x.lage = CFrame.new(pos + Vector3.new(0, 0.8, 0))
		x.bis = os.clock() + 1.9 + math.random() * 0.9
		x.fliegt = true
	end
end
local function stueckBild(dt: number, jetzt: number)
	local cam = workspace.CurrentCamera
	local auge = if cam then cam.CFrame.Position else Vector3.zero
	local fall = Vector3.new(0, -70 * dt, 0)
	for _, x in stuecke do
		if not x.fliegt then continue end
		local p = x.lage.Position
		local rest = x.bis - jetzt
		if rest <= 0 then
			x.fliegt = false
			KN.fliegen -= 1
			x.teil.Transparency = 1
			continue
		end
		if rest < 0.4 then x.teil.Transparency = 1 - rest / 0.4 end
		if x.dreh > 0 then
			x.v += fall
			p += x.v * dt
			if p.Y < x.boden and x.v.Y < 0 then
				p = Vector3.new(p.X, x.boden, p.Z)
				if x.v.Y < -14 then
					x.v = Vector3.new(x.v.X * 0.5, -x.v.Y * 0.3, x.v.Z * 0.5)
					x.dreh *= 0.6
				else
					x.dreh = 0
				end
			end
			x.lage = if x.dreh > 0 then CFrame.new(p) * CFrame.fromAxisAngle(x.achse, x.dreh * dt) * x.lage.Rotation else CFrame.new(p) * CFrame.Angles(0, x.achse.X * 9, 0)
			x.teil.CFrame = x.lage
			local dicht = (auge - p).Magnitude < 7 -- dicht vor der Kamera verdeckte eine Platte alles
			if dicht ~= x.dicht then
				x.dicht = dicht
				x.teil.LocalTransparencyModifier = if dicht then 1 else 0
			end
		end
	end
end

-- ---------- Druckwelle: eine Blase aus Luft, die in einem Augenblick durch ist ----------
local blase = W.reihum(3, function(): Part
	local p = W.teil("Druckwelle", Enum.PartType.Ball, GLATT)
	p.Transparency = 1
	p.Parent = W.ordner()
	return p
end, W.da)
function KN.druckwelle(pos: Vector3, weit: number, sek: number, farbe: Color3?)
	if Leistung.stufe <= 1 then return end
	local p = blase()
	p.Color = farbe or rgb(255, 232, 206)
	p.Size = Vector3.new(3, 3, 3)
	p.CFrame = CFrame.new(pos)
	p.Transparency = 0.78
	TweenService:Create(p, TweenInfo.new(sek, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(weit, weit, weit) }):Play()
	TweenService:Create(p, TweenInfo.new(sek, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Transparency = 1 }):Play()
end

-- ---------- Glühender Krater ----------
local krater = W.reihum(6, function(): Part
	local p = W.teil("Glutkrater", Enum.PartType.Cylinder, NEON)
	p.Transparency = 1
	p.Parent = W.ordner()
	return p
end, W.da)
function KN.krater(pos: Vector3, weit: number, sek: number, farbe: Color3?)
	local p = krater()
	local f = farbe or rgb(255, 116, 36)
	p.Color = f
	p.Size = Vector3.new(0.1, weit, weit)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	p.Transparency = 0.3
	-- glüht aus: erst dunkelrot, dann weg
	TweenService:Create(p, TweenInfo.new(sek, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Color = f:Lerp(rgb(70, 10, 4), 0.85), Size = Vector3.new(0.1, weit * 0.55, weit * 0.55) }):Play()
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
	p.Parent = W.ordner()
	return p
end, W.da)
function KN.nachbrand(pos: Vector3, f: number, sek: number, farbe: Color3?)
	while #nach >= KN.NACHRAUCH[stufe()] do -- der älteste geht aus
		local alt = table.remove(nach, 1) :: Nach
		for _, e in alt.teil:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false end end
	end
	local p = nachOrt()
	p.CFrame = CFrame.new(pos + Vector3.new(0, KN.UEBER, 0))
	local r, g = p:FindFirstChild("Nachrauch") :: ParticleEmitter, p:FindFirstChild("Nachglut") :: ParticleEmitter
	r.Size = W.zahl(1.6 * f, 3.6 * f, 5 * f)
	r.Color = ColorSequence.new(farbe or rgb(78, 72, 70), rgb(132, 126, 122))
	r.Rate, g.Rate = W.menge(5), W.menge(6)
	r.Enabled, g.Enabled = true, true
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
			Effekte.ring(pos + Vector3.new(0, 0.4, 0), rgb(255, 176, 60), radius * 2, 0.4)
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
		Effekte.ring(pos + Vector3.new(0, 0.3, 0), rgb(206, 212, 224), radius, 0.25)
		Ton.ton("rk_klack", 0.62, 1, pos, 260)
		task.delay(0.26, function()
			h.gross(pos, radius * 1.15, boden or BETON, 1.25)
			W.ausstossen(p, "Betonstaub", 22)
			KN.truemmer(pos, 1.5, 14, PLATTEN, STEIN)
			Effekte.ring(pos + Vector3.new(0, 0.4, 0), rgb(206, 212, 224), radius * 2.8, 0.5)
			Ton.ton("rk_presse", 0.95, 0.8, pos, 280) -- Beton reißt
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
		KN.druckwelle(pos, radius * 4.4, 0.7)
		KN.truemmer(pos, 2, 22, { SCHWARZ, rgb(84, 76, 70), rgb(120, 104, 86), rgb(58, 60, 70) })
		KN.krater(pos, radius * 1.1, 9)
		Ton.ton("rk_titan", 0.85, 1.2, pos, 620)
		Ton.ton("rk_druck", 0.7, 1, pos, 460)
		for i = 1, 3 do
			task.delay(i * 0.14, function() Effekte.ring(pos + Vector3.new(0, 0.3 + i * 0.25, 0), if i == 2 then rgb(255, 150, 70) else rgb(255, 234, 200), radius * (2.2 + i * 0.9), 0.8) end)
		end
		for i = 1, if Leistung.stufe >= 2 then 5 else 2 do
			task.delay(0.55 + i * 0.17, function()
				local w = i * 2.51
				local da = pos + Vector3.new(math.cos(w) * radius * 0.75, 1.2, math.sin(w) * radius * 0.75)
				Effekte.explosion(da, 6)
				Ton.ton("rk_klein", 0.62 + i * 0.05, 0.5, da, 320)
			end)
		end
		task.delay(0.9, function() KN.druckwelle(pos + Vector3.new(0, 14, 0), radius * 3, 0.9, rgb(255, 178, 110)) end)
		local r = regen()
		r.Size = Vector3.new(radius * 2.2, 2, radius * 2.2)
		r.CFrame = CFrame.new(pos + Vector3.new(0, 26, 0))
		for i = 1, 6 do task.delay(0.8 + i * 0.5, function() W.ausstossen(r, "Glutfall", 7) end) end
		task.delay(1.3, function() Ton.ton("rk_fern", 0.7, 0.6, pos, 620) end)
		-- Auch wer weit weg steht, spürt ihn
		Effekte.beben = math.min(1, Effekte.beben + 0.12 + math.clamp(1 - weg(pos) / 460, 0, 1) * 0.5)
	end
	return { streu = streu, bunker = bunker, stoerung = stoerung, koloss = koloss }
end

-- Jedes Bild (Raketenbild.luau)
local zuletzt = 0
function KN.bild(jetzt: number)
	local dt = math.clamp(jetzt - zuletzt, 0, 0.05)
	zuletzt = jetzt
	if KN.fliegen > 0 then stueckBild(dt, jetzt) end
	local erste = nach[1]
	if erste and jetzt >= erste.bis then
		table.remove(nach, 1)
		for _, e in erste.teil:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false end end
	end
end
-- Match vorbei
function KN.alleWeg()
	for _, x in stuecke do
		x.fliegt = false
		x.teil.Transparency = 1
	end
	KN.fliegen = 0
	for _, x in nach do
		for _, e in x.teil:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false end end
	end
	table.clear(nach)
end

return KN
