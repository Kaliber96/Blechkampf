--!strict
-- Der Wurf in der Ich-Sicht: Waffe zur Seite, Hand mit Granate hoch, Splint raus, ausholen, werfen, nachschwingen, Waffe zurück.
-- Alles hängt an Federn: Eine Phase setzt nur ein neues Ziel, nie eine Lage. Darum springt nichts, egal in welchem Augenblick jemand abbricht oder neu anfängt.
-- Hier ist nur das Bild. Wann geworfen werden darf und was beim Loslassen geschieht, sagt Wurf.luau über die Rückrufe.
local RS = game:GetService("ReplicatedStorage")
local WB = require(RS.Shared.WaffenBau)
local Mo = require(RS.Shared.ZmMoebel)
local W = require(RS.Shared.ZmWaren)
local Leistung = require(script.Parent.Leistung)
local Glas = require(script.Parent.Glas)
local Haltung = require(script.Parent.Haltung)

local H = {}
local V3 = Vector3.new
H.phase = "ruhe" -- ruhe · holen · ziehen · halten · wurf · nach · zurueck
H.art = ""
H.modell = nil :: Model? -- der Wurfarm (Waffe.luau färbt ihn wie die Arme an der Waffe)
H.darf = nil :: (() -> boolean)? -- fragt vor dem Schwung: jetzt werfen? (Pause zwischen zwei Würfen)
H.senden = nil :: (() -> boolean)? -- der Schwung beginnt: Richtung an den Server; falsch = doch nicht
H.fliegt = nil :: ((Vector3) -> ())? -- die Hand geht auf: Von hier fliegt sie los
H.klang = nil :: ((name: string, tempo: number, laut: number) -> ())?
H.gebaut = nil :: ((Model) -> ())?

-- Dauer der Phasen in Sekunden. Wer nur tippt, bekommt sie schneller (EILE)
H.DAUER = { holen = 0.16, ziehen = 0.11, wurf = 0.085, nach = 0.07 }
H.EILE = 1.4
-- Wo die Hand hin will (Raum der Kamera) und wie sie gedreht ist; w, d = Feder
type Pose = { o: Vector3, r: Vector3, w: number, d: number }
local POSE: { [string]: Pose } = {
	unten = { o = V3(-0.8, -2.05, -1.05), r = V3(0.35, 0.1, 0.3), w = 15, d = 1 },
	holen = { o = V3(-0.4, -0.42, -1.3), r = V3(0.2, -0.3, -0.12), w = 21, d = 0.86 },
	ziehen = { o = V3(-0.34, -0.36, -1.24), r = V3(0.12, -0.5, -0.3), w = 24, d = 0.7 },
	halten = { o = V3(-0.86, -0.3, -1.34), r = V3(0.72, -0.1, 0.24), w = 13, d = 0.8 },
	senken = { o = V3(-0.86, -0.78, -1.15), r = V3(0.45, 0, 0.3), w = 13, d = 0.9 }, -- Handy: Finger weggezogen, Loslassen bräche jetzt ab
	wurf = { o = V3(0.05, -0.1, -2.35), r = V3(-0.3, 0.2, -0.2), w = 31, d = 0.92 },
	nach = { o = V3(0.3, -1.3, -1.9), r = V3(-0.35, 0.35, -0.35), w = 16, d = 0.9 },
}
H.POSE = POSE
local UNTER = -1.5 -- darunter ist die Hand mitsamt der Granate unter dem Bildrand (Sichtfeld 80 Grad)
local GROSS = 0.34 -- Maßstab der Granate in der Hand: So passt sie zwischen Finger und Daumen
local PALM = CFrame.new(0, 0.17, 0.02) -- sie liegt auf der Handfläche
local PARK = CFrame.new(0, 20000, 0)

local ort, dreh, weg, kam = Haltung.feder(15, 1), Haltung.feder(15, 1), Haltung.feder(20, 1), Haltung.feder(12, 0.75)
ort.p, dreh.p = POSE.unten.o, POSE.unten.r
local zeit = 0 -- in dieser Phase
local alter = 0
local eile, will, gesenkt = false, false, false
local bereit = false -- die Hand war unten und hat die Granate geholt
local gezogen = false
local inHand = false

local function ruhigerWunsch(): boolean -- „weniger Bewegung“ in den Einstellungen von Roblox
	local ja = false
	pcall(function() ja = game:GetService("GuiService").ReducedMotionEnabled == true end)
	return ja
end
local ruhig = false

-- ---------- Teile ----------
local function stumm(p: BasePart)
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
end
local function wurzel(m: Model): BasePart
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency, p.Anchored = "Griff", V3(0.05, 0.05, 0.05), 1, true
	stumm(p)
	p.CFrame = CFrame.new()
	p.Parent = m
	m.PrimaryPart = p
	return p
end
local DAEMPF = 0.62 -- wie Waffe.luau: Was dicht vor der Kamera steht, überstrahlt sonst
local function gedaempft(p: BasePart)
	if p.Material ~= Enum.Material.Neon then p.Color = Color3.new(p.Color.R * DAEMPF, p.Color.G * DAEMPF, p.Color.B * DAEMPF) end
end
local armStufe = 0
local function arm(): Model
	local einfach = Leistung.stufe <= 1
	local m = H.modell
	if m and m.Parent and armStufe == (if einfach then 1 else 2) then return m end
	if m then m:Destroy() end
	m = Instance.new("Model")
	local neu = m :: Model
	neu.Name = "Wurfarm"
	local griff = wurzel(neu)
	WB.arm(neu, griff, -1, Vector3.zero, V3(-0.84, -1.28, 2.1), Color3.fromRGB(70, 130, 180), Color3.fromRGB(50, 56, 70), Glas.AKZENT, einfach)
	for _, t in neu:GetDescendants() do
		if t:IsA("BasePart") then gedaempft(t) end
	end
	armStufe = if einfach then 1 else 2
	H.modell = neu
	if H.gebaut then H.gebaut(neu) end
	return neu
end
-- Granate in der Hand, je Sorte einmal gebaut. Ihre Teile hängen fest an einem Griff: Bewegt wird je Bild nur einer.
-- Der Splint (gelber Ring) ist ein eigenes Teil: Er fliegt weg, und beim nächsten Mal ist er wieder dran.
local granaten: { [string]: Model } = {}
local function istRing(art: string, p: BasePart): boolean
	return art == "splitter" and p.Color.R > 0.9 and p.Color.G > 0.6 and p.Color.B < 0.3
end
function H.fest(m: Model): BasePart -- alle Teile an einen Griff in der Mitte hängen
	local griff = wurzel(m)
	for _, t in m:GetDescendants() do
		if t:IsA("BasePart") and t ~= griff then
			stumm(t)
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.C0 = griff, t, t.CFrame
			w.Parent = t
			t.Massless = true
			t.Anchored = false
		end
	end
	return griff
end
local function granate(art: string): Model
	local m = granaten[art]
	if m and m.Parent then return m end
	local neu = Mo.bild("granate", art)
	neu.Name = "Wurfgranate"
	for _, t in neu:GetDescendants() do
		if t:IsA("BasePart") and istRing(art, t) then t:Destroy() end
	end
	neu:ScaleTo(GROSS)
	for _, t in neu:GetDescendants() do
		if t:IsA("BasePart") then gedaempft(t) end
	end
	H.fest(neu)
	granaten[art] = neu
	return neu
end
local splint: Model? = nil
local splintV, splintO, splintW, splintBis = Vector3.zero, Vector3.zero, 0, -1 -- im Raum der Kamera
local SPLINT = CFrame.new(-0.05, 0.4, 0.17) -- am Kopf der Granate
local function splintBauen(): Model
	local s = splint
	if s and s.Parent then return s end
	local m = Instance.new("Model")
	m.Name = "Splint"
	local griff = wurzel(m)
	local n = if Leistung.stufe <= 1 then 5 else 8
	for i = 1, n + 1 do
		local p = Instance.new("Part")
		p.Size = if i > n then V3(0.13, 0.022, 0.022) else V3(0.075 * 6 / n + 0.012, 0.022, 0.022)
		p.Color, p.Material = Color3.fromRGB(214, 164, 40), Enum.Material.Metal
		stumm(p)
		local a = (i - 1) / n * math.pi * 2
		local lage = if i > n then CFrame.new(0.13, 0, 0) else CFrame.Angles(0, 0, a) * CFrame.new(0, 0.07, 0)
		p.CFrame = lage
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = griff, p, lage
		w.Parent = p
		p.Massless = true
		p.Parent = m
	end
	splint = m
	return m
end

local da = false -- etwas davon ist zu sehen
local function verstecken()
	if not da then return end
	da = false
	if H.modell then H.modell:PivotTo(PARK) end
	for _, g in granaten do g:PivotTo(PARK) end
	if splint then splint:PivotTo(PARK) end
end

-- ---------- Bedienung ----------
local function phase(name: string)
	H.phase, zeit = name, 0
end
-- Neuer Wurf. Geht auch, während die Hand vom letzten noch unterwegs ist
function H.start(art: string): boolean
	if not W.GRANATE[art] or H.halt() then return false end
	H.art = art
	eile, will, gesenkt, bereit, gezogen, inHand = false, false, false, false, false, false
	ruhig = ruhigerWunsch()
	phase("holen")
	return true
end
-- Loslassen: Sobald die Granate scharf ist, wird geworfen
function H.los()
	if not H.halt() then return end
	will, gesenkt = true, false
	eile = H.phase ~= "halten"
end
function H.senken(ja: boolean) gesenkt = ja and not will end
-- Abbrechen: Die Granate geht wieder hinunter. Ist sie schon geworfen, läuft der Schwung zu Ende
function H.ab()
	if H.halt() then phase("zurueck") end
end
-- Hält die Hand gerade eine Granate, die noch nicht geworfen ist?
function H.halt(): boolean return H.phase == "holen" or H.phase == "ziehen" or H.phase == "halten" end
function H.aktiv(): boolean return H.phase ~= "ruhe" end
-- Solange die Waffe weg ist, schießt sie nicht. Kurz bevor sie ganz steht, darf sie wieder
H.FREI = 0.2
function H.sperrt(): boolean return H.phase ~= "ruhe" and (H.phase ~= "zurueck" or weg.p.X > H.FREI) end
function H.weg(): number return math.clamp(weg.p.X, 0, 1.2) end
-- Alles sofort weg: Menü, Tod, Rundenende (die Waffe verschwindet dort im selben Bild). Die Kamera schwingt weich aus
function H.aus()
	if H.phase == "ruhe" and not da then return end
	phase("ruhe")
	H.art = ""
	will, eile, gesenkt, inHand = false, false, false, false
	ort.p, ort.v, dreh.p, dreh.v = POSE.unten.o, Vector3.zero, POSE.unten.r, Vector3.zero
	weg.p, weg.v = Vector3.zero, Vector3.zero
	splintBis = -1
	verstecken()
end

-- ---------- Jedes Bild ----------
local function klang(name: string, tempo: number, laut: number)
	if H.klang then H.klang(name, tempo, laut) end
end
local function handLage(): CFrame return CFrame.new(ort.p) * CFrame.Angles(dreh.p.X, dreh.p.Y, dreh.p.Z) end
H.handLage = handLage
-- Rechnet dt Sekunden weiter. cam = Kamera, wie sie in diesem Bild steht
function H.takt(dt: number, cam: CFrame, eltern: Instance?)
	if H.phase == "ruhe" then
		verstecken()
		return
	end
	alter += dt
	zeit += dt * (if eile then H.EILE else 1)
	local ziel = POSE.unten
	if H.phase == "holen" then
		-- Von einem früheren Wurf noch oben: erst hinunter, dort die neue Granate greifen
		if not bereit then
			zeit = 0
			if ort.p.Y <= UNTER then bereit, inHand = true, true end
		end
		if bereit then
			ziel = POSE.holen
			if zeit >= H.DAUER.holen then phase("ziehen") end
		end
	end
	if H.phase == "ziehen" then
		ziel = POSE.ziehen
		if not gezogen and zeit >= 0.03 then
			-- Der Splint springt heraus: kleiner Ruck der Hand, Klick, der Ring fliegt nach rechts weg
			gezogen = true
			ort.v += V3(-0.9, 0.5, 0.3)
			dreh.v += V3(0.4, 1.6, 1.8)
			splintO = (handLage() * SPLINT).Position
			splintV, splintW, splintBis = V3(2.3, 1.5, 0.35), 0, alter + 0.75
			klang("fx_relais", 1.5, 0.5)
			klang("patrone", 1.7, 0.3)
		end
		if zeit >= H.DAUER.ziehen then phase("halten") end
	end
	if H.phase == "halten" then
		ziel = if gesenkt then POSE.senken else POSE.halten
		if will and (not H.darf or H.darf()) then
			-- Nach einem Tipp erst kurz ausholen, sonst sähe man den Schwung nicht
			if not eile or zeit >= 0.07 then
				if not H.senden or H.senden() then
					phase("wurf")
					klang("vorbei", 0.62, 0.5)
				else
					phase("zurueck")
				end
			end
		end
	end
	if H.phase == "wurf" then
		ziel = POSE.wurf
		if zeit >= H.DAUER.wurf * (if eile then H.EILE else 1) then
			inHand = false
			if H.fliegt then H.fliegt((cam * handLage() * PALM).Position) end
			phase("nach")
		end
	end
	if H.phase == "nach" then
		ziel = POSE.nach
		if zeit >= H.DAUER.nach * (if eile then H.EILE else 1) then phase("zurueck") end
	end
	if H.phase == "zurueck" then
		ziel = if inHand then POSE.unten else POSE.nach
		if ort.p.Y <= UNTER + 0.3 then ziel = POSE.unten end
	end
	-- Beim Zielen steht die Hand nie ganz still
	local o, r = ziel.o, ziel.r
	if H.phase == "halten" then
		o += V3(math.sin(alter * 1.7) * 0.012, math.sin(alter * 2.3 + 1) * 0.014, 0)
		r += V3(math.sin(alter * 2.1) * 0.02, 0, math.sin(alter * 1.4) * 0.02)
	end
	ort.w, ort.d, dreh.w, dreh.d = ziel.w, ziel.d, ziel.w, ziel.d
	Haltung.schritt(ort, o, dt)
	Haltung.schritt(dreh, r, dt)
	-- Waffe: weg, solange die Hand zu tun hat
	local soll = if H.phase == "zurueck" or H.phase == "nach" then 0 else 1
	weg.w = if soll == 1 then 21 else 23
	Haltung.schritt(weg, V3(soll, 0, 0), dt)
	if H.phase == "zurueck" and weg.p.X < 0.004 and math.abs(weg.v.X) < 0.05 and ort.p.Y <= UNTER then
		H.aus()
		return
	end
	-- Zeichnen
	if not da and (ort.p.Y > UNTER - 0.4 or inHand) then da = true end
	if not da then return end
	local a = arm()
	if eltern and a.Parent ~= eltern then a.Parent = eltern end
	local hand = cam * handLage()
	a:PivotTo(hand)
	local g = if H.art ~= "" then granate(H.art) else nil
	if g then
		if eltern and g.Parent ~= eltern then g.Parent = eltern end
		g:PivotTo(if inHand then hand * PALM else PARK)
	end
	if splintBis > alter or (inHand and not gezogen) then
		local s = splintBauen()
		if eltern and s.Parent ~= eltern then s.Parent = eltern end
		if gezogen then
			splintV += V3(0, -9.5 * dt, 0)
			splintO += splintV * dt
			splintW += dt * 17
			s:PivotTo(cam * CFrame.new(splintO) * CFrame.Angles(splintW, splintW * 0.7, 0))
		else
			s:PivotTo(hand * SPLINT)
		end
	elseif splint then
		splint:PivotTo(PARK)
	end
end
-- Lage der Waffe, während die Hand wirft: zur Seite hinunter und weggekippt. Haltung.luau rechnet das in ihre letzte Lage ein
function H.waffe(lage: CFrame): CFrame
	local s = weg.p.X
	if s == 0 then return lage end
	return CFrame.new(0.62 * s, -1.25 * s, 0.35 * s) * lage * CFrame.Angles(-0.35 * s, -0.5 * s, -0.7 * s)
end
-- Schwung der Kamera (Bogenmaß), klein: beim Ausholen ein wenig zurück, beim Wurf nach vorn, dann aus. Nie im Ziel eingerechnet
local KAMERA: { [string]: Vector3 } = { ziehen = V3(0.004, 0, 0), halten = V3(0.013, 0.008, 0.011), wurf = V3(-0.034, -0.02, -0.02), nach = V3(-0.02, -0.012, -0.012) }
function H.kamera(dt: number): CFrame?
	local soll = if ruhig then Vector3.zero else KAMERA[H.phase] or Vector3.zero
	kam.w = if H.phase == "wurf" then 26 elseif H.phase == "halten" then 9 else 13
	Haltung.schritt(kam, soll, dt)
	if soll == Vector3.zero and kam.p.Magnitude < 0.0001 and kam.v.Magnitude < 0.002 then
		kam.p, kam.v = Vector3.zero, Vector3.zero
		return nil
	end
	return CFrame.Angles(kam.p.X, kam.p.Y, kam.p.Z)
end

return H
