--!strict
-- Effekte beim Schießen und Bewegen: Mündungsfeuer, Rauch, Leuchtspuren, Hülsen, Einschläge nach Material, Einschusslöcher,
-- Explosionen, Raketenschweif, Staub. Alles kommt aus Vorräten: Beim Schießen entsteht nichts Neues, es wird nur wieder benutzt.
-- Teilchen laufen über ParticleEmitter:Emit mit den Bildern, die Roblox selbst mitbringt. Grafik-Stufen: „Mittel“ gut die Hälfte
-- der Teilchen, „Niedrig“ ein Viertel, dazu kein Rauch, keine Löcher, kein Blitzlicht.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RS = game:GetService("ReplicatedStorage")
local Form = require(RS.Shared.Form)
local Zier = require(RS.Shared.Zier)
local Leistung = require(script.Parent.Leistung)

local E = {}
E.beben = 0 -- so stark wackelt das Bild gerade (Explosionen, eigener Abschuss); die Ich-Sicht rechnet es in die Kamera ein
E.HUELSEN = 20 -- höchstens so viele Hülsen auf einmal

local RAUCH, FEUER = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/fire_main.dds"
local SPAN = "rbxasset://textures/particles/SquareParticle.png"
local SCHEIN = "rbxasset://textures/particles/explosion01_implosion_main.dds" -- weicher runder Fleck: Lichtschein, Glut, Funken, Brandfleck
local FEUERBALL = "rbxasset://textures/particles/explosion01_core_main.dds"
local WELLE = "rbxasset://textures/particles/explosion01_shockwave_main.dds" -- weicher Ring
local NEON, GLATT = Enum.Material.Neon, Enum.Material.SmoothPlastic
local rgb = Color3.fromRGB
local WEISS = Color3.new(1, 1, 1)

local function ordner(): Instance
	return workspace:FindFirstChild("Effekte") or workspace
end

-- so viele Teilchen auf dieser Grafik-Stufe
local function menge(n: number): number
	return if Leistung.stufe >= 3 then math.ceil(n * Leistung.je(1, 0.85, 0.7, 0.6)) elseif Leistung.stufe == 2 then math.ceil(n * 0.55) else math.ceil(n * 0.25)
end

local function zahl(...: number): NumberSequence
	local l = {}
	local w = { ... }
	for i, x in w do l[i] = NumberSequenceKeypoint.new((i - 1) / (#w - 1), x) end
	return NumberSequence.new(l)
end

local function teil(name: string, form: Enum.PartType?, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	if form then p.Shape = form end
	p.Material = mat or GLATT
	return p
end

local function strahler(eltern: Instance, name: string, bild: string, leben: number, tempo: number, streu: number, groesse: NumberSequence, durch: NumberSequence, farbe: Color3, glut: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Enabled = false
	e.Texture = bild
	e.Lifetime = NumberRange.new(leben * 0.6, leben)
	e.Speed = NumberRange.new(tempo * 0.4, tempo)
	e.SpreadAngle = Vector2.new(streu, streu)
	e.Size = groesse
	e.Transparency = durch
	e.Color = ColorSequence.new(farbe)
	e.LightEmission = glut
	e.LightInfluence = if glut > 0.5 then 0 else 1
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-90, 90)
	e.Rate = 0
	e.Parent = eltern
	return e
end
-- Funken sind kurze Striche in Flugrichtung, die von hellgelb nach orange verglühen
local function striche(e: ParticleEmitter, lang: number)
	e.Orientation = Enum.ParticleOrientation.VelocityParallel
	e.Rotation = NumberRange.new(0)
	e.RotSpeed = NumberRange.new(0)
	e.Squash = zahl(lang, lang * 0.4)
	e.Color = ColorSequence.new(rgb(255, 240, 196), rgb(255, 138, 48))
end

-- Vorrat, der reihum benutzt wird: `bauen` macht ein Stück, gebaut wird erst beim ersten Gebrauch
local function reihum<T>(anzahl: number, bauen: () -> T, lebt: (T) -> boolean): () -> T
	local liste: { T } = {}
	local nr = 0
	return function(): T
		nr = nr % anzahl + 1
		local x = liste[nr]
		if x == nil or not lebt(x) then
			x = bauen()
			liste[nr] = x
		end
		return x
	end
end
local function da(p: Part): boolean return p.Parent ~= nil end

-- Lage an einer Fläche: Achse „oben“ zeigt von der Fläche weg
local function anFlaeche(pos: Vector3, normale: Vector3): CFrame
	return CFrame.lookAt(pos, pos + normale, if math.abs(normale.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis)
end
local HOCH = CFrame.Angles(-math.pi / 2, 0, 0)
local SEITE = CFrame.Angles(0, math.pi / 2, 0)

-- ---------- Schussfarben ----------
-- nr = Nummer aus Zier.SCHUESSE. nil, 0 und alles, was es nicht gibt, heißt „ohne“: Dann sieht der Schuss aus wie immer.
-- Bei diesen Arten gibt die zweite Farbe den Ton an (die erste ist fast weiß, fast schwarz oder sieht aus wie ein Schuss ohne Farbe)
local HAUPT: { [string]: number } = { verlauf = 2, dunkel = 2, komet = 2, zacken = 2 }
local zuletzt: { [number]: Color3 } = {} -- bunte Arten: Farbe der letzten Kugel, damit Feuer und Funken dazu passen
-- Farbe, in der Mündungsfeuer, Licht und Funken mitleuchten; nil = ohne
local function tonVon(nr: number?): Color3?
	local st = Zier.stueck("s", nr)
	if not st then return nil end
	return zuletzt[nr :: number] or st.f[HAUPT[st.art or ""] or 1]
end
local function mischen(grund: Color3, ton: Color3?, wieviel: number?): Color3
	return if ton then grund:Lerp(ton, wieviel or 0.6) else grund
end
-- Funken verglühen von hell nach dunkel; das Ende braucht mehr Farbe, sonst mischt sich Orange mit Blau zu Grau
local function funkenFarbe(ton: Color3?): ColorSequence
	return ColorSequence.new(mischen(rgb(255, 240, 196), ton), mischen(rgb(255, 138, 48), ton, 0.85))
end
-- Farbe für E.blitzlicht; nil = wie immer
function E.lichtFarbe(nr: number?): Color3?
	local ton = tonVon(nr)
	return if ton then mischen(rgb(255, 214, 140), ton) else nil
end

-- ---------- Blitzlicht ----------
-- Obergrenzen im Raketenkrieg (dort kommen Salven, Türme und Feuer zusammen; client/Rkstimmung.luau schaltet sie an und aus):
--   E.GRENZE  so viele ausgestoßene Teilchen fliegen höchstens zugleich (Niedrig, Mittel, Hoch). Zierde nimmt nur den unteren Teil, das Feuer eines
--             Einschlags bekommt auch den letzten Rest: So fällt im dichtesten Hagel zuerst weg, was am wenigsten sagt.
--   E.BLITZE  so viele Lichtblitze gibt es höchstens je Sekunde im ganzen Bild, kleine (Mündungsfeuer, Zucken) davon nur einen.
E.GRENZE = { 110, 420, 760 }
E.BLITZE = 3
E.grenzeAn = false
E.fliegt, E.meistTeilchen, E.blitzZahl = 0, 0, 0 -- gerade unterwegs, Höchststand, gezeigte Blitze (für die Prüfungen)
local FACH, FAECHER = 0.25, 32 -- gezählt wird in Fächern von einer Viertelsekunde: billiger als ein Wecker je Ausstoß
local faecher: { number } = table.create(FAECHER, 0)
local fachNr = 0
local function zaehlerWeiter(jetzt: number)
	local nr = jetzt // FACH
	if nr == fachNr then return end
	for i = math.max(fachNr + 1, nr - FAECHER + 1), nr do
		local f = i % FAECHER + 1
		E.fliegt -= faecher[f]
		faecher[f] = 0
	end
	fachNr = nr
end
-- rang: 1 = Zierde, 2 = üblich, 3 = wichtig
local RANG = { 0.55, 0.85, 1 }
local function strahlen(e: ParticleEmitter, n0: number, rang: number?)
	local n = n0
	if E.grenzeAn then
		zaehlerWeiter(os.clock())
		n = math.min(n, math.floor(E.GRENZE[math.clamp(Leistung.stufe, 1, 3)] * RANG[rang or 2]) - E.fliegt)
		if n <= 0 then return end
		local f = (fachNr + math.clamp(math.ceil(e.Lifetime.Max / FACH) + 1, 1, FAECHER - 1)) % FAECHER + 1
		faecher[f] += n
		E.fliegt += n
		E.meistTeilchen = math.max(E.meistTeilchen, E.fliegt)
	end
	e:Emit(n)
end
E.strahlen = strahlen
local blitze: { number } = table.create(E.BLITZE, -9) -- wann die letzten waren, der älteste zuerst
local kleinAb = -9
-- Darf jetzt etwas aufblitzen? Wer „ja“ hört, hat seinen Blitz damit schon verbraucht
function E.blitzFrei(klein: boolean?): boolean
	if not E.grenzeAn then return true end
	local jetzt = os.clock()
	if jetzt - blitze[1] < 1.02 or (klein and jetzt < kleinAb) then return false end
	if klein then kleinAb = jetzt + 1.02 end
	table.remove(blitze, 1)
	table.insert(blitze, jetzt)
	E.blitzZahl += 1
	return true
end
-- Vier Lampen reihum statt bei jedem Schuss eine neue: neue Lichter sind für die Grafik das Teuerste am Schuss
local lampe = reihum(4, function(): Part
	local p = teil("Blitzlicht")
	p.Transparency = 1
	local l = Instance.new("PointLight")
	l.Name = "Licht"
	l.Shadows = false
	l.Brightness = 0
	l.Parent = p
	p.Parent = ordner()
	return p
end, da)
function E.blitzlicht(pos: Vector3, farbe: Color3?, weit: number?, dauer: number?)
	if Leistung.stufe <= 1 or not E.blitzFrei((weit or 12) <= 16) then return end
	local p = lampe()
	p.Position = pos
	local l = p:FindFirstChild("Licht") :: PointLight
	l.Color = farbe or rgb(255, 214, 140)
	l.Range = weit or 12
	l.Brightness = 2.2 + math.random() * 0.8
	TweenService:Create(l, TweenInfo.new(dauer or 0.07), { Brightness = 0 }):Play()
end

-- ---------- Mündungsfeuer ----------
-- Eigene Waffe: eine Stichflamme nach vorn mit hellem Kern, vier kurze Flammen zur Seite und ein Lichtball. Alle sind spitz, hängen fest am Lauf
-- (sie wandern mit der Waffe mit) und bekommen bei jedem Schuss eine andere Drehung und Länge; darum liegt ein weicher Schein, dazu Funken und
-- Rauch. Alles verglüht in drei, vier Bildern, statt an- und auszuspringen. Wird einmal je Waffenmodell gebaut.
type Zunge = { teil: Part, gelenk: Weld, netz: SpecialMesh?, durch: number } -- durch: so durchsichtig im Augenblick des Schusses
export type Muendung = { zungen: { Zunge }, ort: CFrame, bis: number, funken: ParticleEmitter, glut: ParticleEmitter, schein: ParticleEmitter, rauch: ParticleEmitter, fahne: ParticleEmitter, hitze: number, ton: Color3? }
local FEUER_DAUER = 0.07
local KERN, ZUNGE = rgb(255, 250, 220), rgb(255, 196, 92)
local ZUNGEN = { 0.3, 0.4, 0.4, 0.4, 0.4, 0.05, 0 } -- vorn, vier zur Seite, heller Kern der vorderen, Lichtball
local VORN, ZU_KEGEL = CFrame.Angles(-math.pi / 2, 0, 0), Form.NETZE.kegel
function E.muendungBauen(modell: Model, griff: BasePart, a: Attachment): Muendung
	local ort = CFrame.new(a.Position)
	local zungen: { Zunge } = {}
	for i, durch in ZUNGEN do
		local ball = i == #ZUNGEN
		local p = teil("Feuerzunge", if ball then Enum.PartType.Ball else nil, NEON)
		p.Anchored = false
		p.Massless = true
		p.Transparency = 1
		p.Color = if i >= 6 then KERN else ZUNGE
		p.Size = Vector3.new(0.2, 0.2, 0.2)
		p.CFrame = griff.CFrame * ort
		local netz = if ball then nil else Form.netz(p, "kegel")
		p.Parent = modell
		local g = Instance.new("Weld")
		g.Part0 = griff
		g.Part1 = p
		g.C0 = ort
		g.Parent = p
		zungen[i] = { teil = p, gelenk = g, netz = netz, durch = durch }
	end
	-- Der Anhang zeigt mit „oben“ nach vorn aus dem Lauf
	local vorn = Instance.new("Attachment")
	vorn.Name = "Feuer"
	vorn.CFrame = ort * HOCH
	vorn.Parent = griff
	local fu = strahler(vorn, "Funken", SCHEIN, 0.15, 30, 22, zahl(0.14, 0.04), zahl(0, 0.4), rgb(255, 220, 140), 1)
	striche(fu, 1.8)
	local si = strahler(vorn, "Schein", SCHEIN, 0.1, 0, 0, zahl(0.9, 1.25), zahl(0.45, 1), rgb(255, 164, 72), 1)
	si.LockedToPart = true
	local gl = strahler(vorn, "Glut", FEUER, 0.1, 9, 14, zahl(0.4, 0.85, 0.3), zahl(0.05, 1), rgb(255, 190, 90), 1)
	gl.LockedToPart = true
	local ra = strahler(vorn, "Rauch", RAUCH, 0.75, 6, 12, zahl(0.12, 0.5, 0.85), zahl(0.45, 0.7, 1), rgb(200, 204, 212), 0.1)
	ra.Drag = 5
	ra.Acceleration = Vector3.new(0, 1.2, 0)
	-- Fahne: nach längerem Schießen raucht der Lauf nach
	local fa = strahler(vorn, "Fahne", RAUCH, 1.1, 0.4, 20, zahl(0.05, 0.3), zahl(1, 0.45, 1), rgb(215, 218, 225), 0.1)
	fa.Acceleration = Vector3.new(0, 2.2, 0)
	return { zungen = zungen, ort = ort, bis = 0, funken = fu, glut = gl, schein = si, rauch = ra, fahne = fa, hitze = 0, ton = nil }
end
-- Mündungsfeuer in der Schussfarbe; stellt nur um, wenn sich die Farbe ändert
local function feuerToenen(m: Muendung, ton: Color3?)
	if m.ton == ton then return end
	m.ton = ton
	for i, z in m.zungen do z.teil.Color = mischen(if i >= 6 then KERN else ZUNGE, ton) end
	m.funken.Color = funkenFarbe(ton)
	m.schein.Color = ColorSequence.new(mischen(rgb(255, 164, 72), ton))
	m.glut.Color = ColorSequence.new(mischen(rgb(255, 190, 90), ton))
end
local eigene: Muendung? = nil -- die Mündung der Waffe, die man gerade hält
function E.muendungSetzen(m: Muendung?) eigene = m end

-- stark: 1 = normale Waffe, 2 = Schrotflinte, Scharfschütze … ; leise = Schalldämpfer (nur etwas Rauch); gezielt = man schaut durchs
-- Visier: Dann liegt die Mündung genau vor dem Gegner, darum ohne Schein und mit kleinerer Flamme; nr = Schussfarbe
function E.muendung(stark: number, leise: boolean?, gezielt: boolean?, nr: number?)
	local m = eigene
	if not m then return end
	m.hitze = math.min(1, m.hitze + 0.16 * stark)
	if Leistung.stufe >= 2 and (not gezielt or stark > 1.4) then strahlen(m.rauch, menge(if stark > 1.4 and not gezielt then 4 else 1), 3) end
	if leise then return end
	feuerToenen(m, tonVon(nr))
	local g = (0.75 + 0.45 * math.min(stark, 2.4)) * (if gezielt then 0.6 else 1)
	local dreh, weit = math.random() * math.pi, (0.65 + math.random() * 0.5) * g -- jedes Mal ein anderer Stern
	for i, z in m.zungen do
		local netz = z.netz
		if not netz then
			local d = (0.17 + math.random() * 0.08) * g
			z.teil.Size = Vector3.new(d, d, d)
			z.gelenk.C0 = m.ort * CFrame.new(0, 0, -0.04)
		else
			-- Die Spitze der Kegel zeigt nach „oben“: nach vorn gekippt die Stichflamme samt Kern, rundum und schräg nach vorn die vier kurzen
			local quer = i >= 2 and i <= 5
			local lang = if i == 1 then weit elseif quer then (0.26 + math.random() * 0.26) * g else weit * 0.6
			local dick = if i == 1 then 0.21 * g elseif quer then 0.1 * g else 0.12 * g
			z.teil.Size = Vector3.new(dick, lang, dick)
			netz.Scale = Vector3.new(dick / ZU_KEGEL.x, lang / ZU_KEGEL.y, dick / ZU_KEGEL.z)
			z.gelenk.C0 = (if quer then m.ort * CFrame.new(0, 0, -0.03) * CFrame.Angles(0, 0, dreh + i * math.pi / 2 + (math.random() - 0.5) * 0.6) * CFrame.Angles(-0.55, 0, 0) else m.ort * VORN)
				* CFrame.new(0, lang / 2, 0)
		end
		z.teil.Transparency = z.durch
	end
	m.bis = os.clock() + FEUER_DAUER
	strahlen(m.funken, menge(if stark > 1.4 then 9 else 4), 3)
	if gezielt then return end
	strahlen(m.glut, menge(2), 3)
	strahlen(m.schein, if stark > 1.4 then 2 else 1, 3)
end

-- Mündungsfeuer eines anderen Roboters (nur in der Nähe aufrufen)
local fernFeuer = reihum(5, function(): Part
	local p = teil("FernFeuer")
	p.Transparency = 1
	strahler(p, "Glut", FEUER, 0.09, 8, 14, zahl(0.5, 0.9, 0.2), zahl(0.05, 1), rgb(255, 196, 100), 1)
	strahler(p, "Rauch", RAUCH, 0.7, 4, 16, zahl(0.25, 1.1), zahl(0.7, 1), rgb(200, 204, 212), 0.1)
	p.Parent = ordner()
	return p
end, da)
local fernTon: { [Part]: Color3? } = {} -- in dieser Farbe brennt es dort gerade (nichts eingetragen = wie immer)
function E.muendungFern(pos: Vector3, nach: Vector3, nr: number?)
	if (nach - pos).Magnitude < 0.5 then return end
	local p = fernFeuer()
	local ton = tonVon(nr)
	if fernTon[p] ~= ton then
		fernTon[p] = ton;
		(p:FindFirstChild("Glut") :: ParticleEmitter).Color = ColorSequence.new(mischen(rgb(255, 196, 100), ton))
	end
	p.CFrame = anFlaeche(pos, (nach - pos).Unit) * HOCH
	strahlen(p:FindFirstChild("Glut") :: ParticleEmitter, menge(3), 3)
	if Leistung.stufe >= 3 then strahlen(p:FindFirstChild("Rauch") :: ParticleEmitter, 1) end
end

-- ---------- Leuchtspur ----------
-- Ein heller Strich: Er wächst aus der Mündung, saust zum Einschlag und verschwindet darin. Auf langen Wegen ist er länger, und mit dem
-- Abstand zur Kamera wird er dicker – sonst wäre er nach wenigen Metern schmaler als ein Bildpunkt und nicht zu sehen.
-- Mit Schussfarbe (Zier.SCHUESSE) kommen je nach art weitere Leuchtteile dazu; art, f, zus, takt, streu gehören nur dazu.
type Spur = {
	teil: Part, bahn: CFrame, l: number, weg: number, v: number, fliegt: boolean, lang: number, alter: number,
	art: string?, f: { Color3 }, zus: { Part }, takt: number, matt: boolean, streu: Part?, gestreut: number,
}
local SPUR_KURZ, SPUR_LANG = 7, 34
-- Ohne Schussfarbe: heller Kern in kräftigem Schein, eigene Schüsse orange, fremde rot (Waffe.fremderSchuss). Ein blasser Strich allein ging auf hellem Sand unter.
local KERN_EIGEN, SCHEIN_EIGEN = Color3.fromRGB(255, 214, 104), Color3.fromRGB(255, 112, 20)
local function satt(c: Color3): Color3 return Color3.new(c.R ^ 2.4, c.G ^ 2.4, c.B ^ 2.4) end -- dieselbe Farbe, viel kräftiger
local spuren: { Spur } = {}
local unterwegs = 0
local SPUREN = 40
local spurNr = 0
-- eine freie Spur; nur wenn alle fliegen, kommt eine neue dazu oder (ab 40) wird die älteste weiterbenutzt
local function freieSpur(): Spur
	for _, s in spuren do
		if not s.fliegt and s.teil.Parent then return s end
	end
	local function neu(): Part
		local p = teil("Spur", nil, NEON)
		p.Parent = ordner()
		return p
	end
	if #spuren < SPUREN then
		local s: Spur = { teil = neu(), bahn = CFrame.new(), l = 0, weg = 0, v = 0, fliegt = false, lang = SPUR_KURZ, alter = 0, art = nil, f = {}, zus = {}, takt = 0, matt = false, streu = nil, gestreut = 0 }
		table.insert(spuren, s)
		return s
	end
	spurNr = spurNr % SPUREN + 1
	local s = spuren[spurNr]
	if not s.teil.Parent then
		s.teil = neu()
		s.matt = false
	end
	return s
end

-- Vorrat zum Ausleihen: Das erste Ergebnis nimmt ein freies Stück (nil, wenn alle unterwegs sind), das zweite legt es unsichtbar zurück
local function leihe(anzahl: number, bauen: () -> Part): (() -> Part?, (Part) -> ())
	local frei: { Part } = {}
	local gebaut = 0
	return function(): Part?
		local p = table.remove(frei)
		while p and not p.Parent do -- mit seinem Ordner verschwunden: Platz für ein neues
			gebaut -= 1
			p = table.remove(frei)
		end
		if p then return p end
		if gebaut >= anzahl then return nil end
		gebaut += 1
		return bauen()
	end, function(p: Part)
		p.Transparency = 1
		table.insert(frei, p)
	end
end
-- Alle Zusätze zusammen: höchstens 80 Leuchtteile und 8 Funkensprüher. Ist nichts mehr frei, fliegt der Kern eben allein in seiner Farbe.
E.ZUSATZ, E.SPRUEHER = 80, 8
local zusatzNehmen, zusatzZurueck = leihe(E.ZUSATZ, function(): Part
	local p = teil("SpurZusatz", nil, NEON)
	p.Transparency = 1
	p.Parent = ordner()
	return p
end)
local sprueherNehmen, sprueherZurueck = leihe(E.SPRUEHER, function(): Part
	local p = teil("SpurFunken")
	p.Transparency = 1
	local e = strahler(p, "Goldfunken", SCHEIN, 0.5, 11, 65, zahl(0.24, 0.05), zahl(0, 0.15, 1), WEISS, 1)
	striche(e, 0.9)
	e.Drag = 1.5
	e.Acceleration = Vector3.new(0, -26, 0)
	p.Parent = ordner()
	return p
end)

-- Dicke nach Abstand: ab etwa zehn Studs immer gut zwei Bildpunkte, auch quer über das Raketenfeld
function E.strichDicke(abstand: number): number return 0.045 + math.min(0.56, abstand * 0.0048) end
local function strichDicke(ort: Vector3): number
	local cam = workspace.CurrentCamera
	return E.strichDicke(if cam then (cam.CFrame.Position - ort).Magnitude else 0)
end
local function spurStellen(s: Spur)
	local vorn, hinten = math.min(s.l, s.weg), math.max(0, s.weg - s.lang)
	local lang = math.max(0.1, vorn - hinten)
	local mitte = s.bahn * CFrame.new(0, 0, -(hinten + lang / 2))
	local dick = strichDicke(mitte.Position)
	s.teil.Size = Vector3.new(dick, dick, lang)
	s.teil.CFrame = mitte
	s.teil.Transparency = 0.05 + 0.3 * vorn / s.l
end

-- Ein Stück der Bahn zeigen: von … bis in Studs ab der Mündung
local function stueckStellen(p: Part, bahn: CFrame, von: number, bis: number, dick: number, durch: number)
	local lang = math.max(0.05, bis - von)
	p.Size = Vector3.new(dick, dick, lang)
	p.CFrame = bahn * CFrame.new(0, 0, -(von + lang / 2))
	p.Transparency = durch
end
-- Arten mit einem Schein um den Kern: Dicke von Kern und Schein (mal dem normalen Strich), Durchsichtigkeit des Scheins, wie stark er pulsiert.
-- Nie dicker als mal zwei (Kern) und mal vier (Schein): Der Schuss darf keinen Gegner verdecken.
local MANTEL: { [string]: { kern: number, dick: number, durch: number, puls: number } } = {
	glut = { kern = 1, dick = 2.1, durch = 0.55, puls = 0 }, -- der gewöhnliche Schuss
	schein = { kern = 1.1, dick = 3.2, durch = 0.68, puls = 0 },
	wechsel = { kern = 1.3, dick = 3.2, durch = 0.72, puls = 0 },
	funken = { kern = 1.3, dick = 3.2, durch = 0.72, puls = 0 },
	plasma = { kern = 1.4, dick = 3.2, durch = 0.66, puls = 1 },
	warnlicht = { kern = 1.3, dick = 3.2, durch = 0.68, puls = 0 }, -- schwillt mit der Uhr an, siehe warnlicht()
	dunkel = { kern = 1.7, dick = 4, durch = 0.58, puls = 0 }, -- der helle Rand macht den schwarzen Kern auch vor dunklen Wänden sichtbar
}
-- Komet: Kopf und drei Stücke Schweif. Ende des Stücks (Anteil der Länge ab der Spitze), Dicke, Durchsichtigkeit
local KOMET = { { 0.2, 1.9, 0.02 }, { 0.45, 1.4, 0.2 }, { 0.72, 1, 0.38 }, { 1, 0.6, 0.55 } }
-- Laden (Kaufteile.luau): Minzspritzer = Kern, um den weiße Tropfen taumeln; Goldniete = dicker Kopf, dünner Schaft und Perlen im Schlepp.
-- Je Zusatz: Anfang und Ende (Anteil der Länge ab der Spitze), Dicke, Abstand vom Kern (in Strichdicken), Durchsichtigkeit
local SPRITZER = { { 0, 0.16, 1.7, 0, 0 }, { 0.2, 0.3, 0.9, 1.5, 0.05 }, { 0.38, 0.46, 0.8, 1.9, 0.15 }, { 0.56, 0.62, 0.7, 2.2, 0.25 }, { 0.76, 0.8, 0.6, 2.4, 0.4 } }
-- Giftstachel: Spitze, zwei dickere Ringe, dahinter drei Tropfen, die unter dem Strich herabhängen
local STACHEL = { { 0, 0.12, 0.8, 0, 0 }, { 0.12, 0.3, 2, 0, 0.05 }, { 0.42, 0.47, 1.5, 1.2, 0.1 }, { 0.6, 0.64, 1.2, 2.1, 0.2 }, { 0.78, 0.81, 0.9, 3, 0.35 } }
local NIETE = { { 0, 0.14, 2, 0, 0 }, { 0.3, 0.36, 1.7, 0, 0.05 }, { 0.52, 0.57, 1.5, 0, 0.15 }, { 0.72, 0.76, 1.3, 0, 0.25 } }
local ZACK_DAUER, ZACK_SPRUNG = 0.12, 0.03
-- Blitz: springt alle 0,03 s in eine neue Form; dazwischen bewegt sich nichts
local function zackenStellen(s: Spur)
	local n = #s.zus + 1
	local takt = math.floor(s.alter / ZACK_SPRUNG)
	if takt ~= s.takt then
		s.takt = takt
		local weit = math.clamp(s.l * 0.03, 0.25, 1.5)
		local von = s.bahn.Position
		for i = 1, n do
			local t = if i == n then 1 elseif n == 2 then math.min(0.5, 14 / s.l) else (i + math.random() * 0.5 - 0.25) / n -- „Mittel“ hat nur zwei Stücke: das nahe kurz, sonst läge ein dicker Balken vor der Mündung
			-- Anfang und Ende sitzen fest an Mündung und Einschlag; dicht vor dem Auge zackt er weniger, dort sähe er sonst riesig aus
			local w = if i == n then 0 else weit * math.min(1, t * 3)
			local seite = if i % 2 == 0 then 1 else -1
			local nach = (s.bahn * CFrame.new(seite * w * (0.4 + math.random() * 0.6), (math.random() - 0.5) * 1.6 * w, -s.l * t)).Position
			local l = (nach - von).Magnitude
			local dick = strichDicke((von + nach) / 2) * 1.5
			local p = if i == 1 then s.teil else s.zus[i - 1]
			p.Color = s.f[(i + takt) % #s.f + 1]
			p.Size = Vector3.new(dick, dick, l)
			p.CFrame = CFrame.lookAt(von, nach) * CFrame.new(0, 0, -l / 2)
			von = nach
		end
	end
	local durch = 0.02 + 0.6 * math.clamp((s.alter - ZACK_DAUER / 2) / (ZACK_DAUER / 2), 0, 1)
	s.teil.Transparency = durch
	for _, p in s.zus do p.Transparency = durch end
end
-- „helix“: zwei Lichtbänder winden sich umeinander und drehen sich im Flug; dick aufgetragen wird nie, der Blick auf den Gegner bleibt frei.
-- „Mittel“ hat nur ein Stück je Band: zwei Striche, die sich umkreisen
local HELIX_KURVE, HELIX_DREHT = 1.9, 26 -- Bogenmaß je Stück, Bogenmaß je Sekunde
local function helixStellen(s: Spur, hinten: number, lang: number, dick: number, blass: number)
	local n = (#s.zus + 1) // 2
	local r = dick * 1.7
	for band = 0, 1 do
		local vor: Vector3? = nil
		for i = 0, n do
			local w = band * math.pi - i * HELIX_KURVE + s.alter * HELIX_DREHT
			local eng = if n > 1 and (i == 0 or i == n) then 0.35 else 1 -- vorn und hinten laufen beide zusammen
			local p = (s.bahn * CFrame.new(math.cos(w) * r * eng, math.sin(w) * r * eng, -(hinten + lang * (1 - i / n)))).Position
			local nr = (i - 1) * 2 + band
			if vor then
				local teil = if nr == 0 then s.teil else s.zus[nr]
				teil.Size = Vector3.new(dick, dick, (p - vor).Magnitude)
				teil.CFrame = CFrame.lookAt(vor, p) * CFrame.new(0, 0, -(p - vor).Magnitude / 2)
				teil.Transparency = math.min(0.95, 0.03 + 0.4 * (i - 1) / n + blass)
			end
			vor = p
		end
	end
end
-- „perlen“: eine Kette kurzer, heller Stücke, vorn groß, nach hinten kleiner
local function perlenStellen(s: Spur, vorn: number, lang: number, dick: number, blass: number)
	local n = #s.zus + 1
	for i = 1, n do
		local ab = vorn - lang * (i - 1) / n
		stueckStellen(if i == 1 then s.teil else s.zus[i - 1], s.bahn, math.max(0, ab - lang / n * 0.5), math.max(0.05, ab), dick * (2 - 1.1 * (i - 1) / n), 0.02 + 0.3 * (i - 1) / n + blass)
	end
end
local function farbigStellen(s: Spur)
	local vorn, hinten = math.min(s.l, s.weg), math.max(0, s.weg - s.lang)
	local lang = math.max(0.1, vorn - hinten)
	local dick = strichDicke((s.bahn * CFrame.new(0, 0, -(hinten + lang / 2))).Position)
	local blass = 0.3 * vorn / s.l
	local art, zus = s.art or "", s.zus
	local mantel = MANTEL[art]
	if art == "zacken" then
		zackenStellen(s)
	elseif art == "helix" then
		helixStellen(s, hinten, lang, dick, blass)
	elseif art == "perlen" then
		perlenStellen(s, vorn, lang, dick, blass)
	elseif mantel then
		stueckStellen(s.teil, s.bahn, hinten, vorn, dick * mantel.kern, if s.matt then 0 else 0.03 + blass)
		local puls = if mantel.puls > 0 then math.sin(s.alter * 100) * mantel.puls else 0 -- rund 16-mal je Sekunde: Der Schuss fliegt nur ein, zwei Zehntel lang
		local mehr = if art == "warnlicht" then s.takt else 0
		stueckStellen(zus[1], s.bahn, hinten, vorn, dick * (mantel.dick + 0.8 * puls + 0.7 * mehr), math.min(0.95, mantel.durch - 0.12 * puls - 0.16 * mehr + blass * 0.4))
		-- Warnlicht: ein heller Abschnitt läuft einmal von hinten nach vorn durch den Strich, wie das Licht in einer Rundumleuchte
		if art == "warnlicht" and zus[2] then
			local k = s.alter * 7 % 1
			stueckStellen(zus[2], s.bahn, hinten + lang * 0.72 * k, hinten + lang * (0.72 * k + 0.28), dick * (mantel.kern + 0.5), 0.02 + blass * 0.5)
		end
	elseif art == "komet" then
		local ab = 0
		for i = 1, 4 do
			local p = if i == 1 then s.teil else zus[i - 1]
			if not p then break end
			-- „Mittel“ hat nur ein Stück Schweif: das reicht dann bis ans Ende
			local k = if i == 2 and #zus == 1 then KOMET[3] else KOMET[i]
			local bis = if i == #zus + 1 then 1 else k[1]
			stueckStellen(p, s.bahn, vorn - lang * bis, vorn - lang * ab, dick * k[2], math.min(0.95, k[3] + blass * 0.5))
			ab = bis
		end
		if zus[4] then stueckStellen(zus[4], s.bahn, vorn - lang * 0.16, vorn, dick * 4, 0.7) end -- Glut um den Kopf
	elseif art == "spritzer" or art == "niete" or art == "stachel" then
		stueckStellen(s.teil, s.bahn, hinten, vorn, dick * (if art == "niete" then 1.1 elseif art == "stachel" then 1.2 else 1.35), 0.03 + blass)
		local plan = if art == "niete" then NIETE elseif art == "stachel" then STACHEL else SPRITZER
		for i, p in zus do
			local k = plan[i]
			if not k then -- der letzte Zusatz der Goldniete: weicher Schein um den Kopf
				stueckStellen(p, s.bahn, vorn - lang * 0.2, vorn, dick * 3.8, 0.7)
				break
			end
			local ab = k[4] * dick
			local dreh = i * 2.4 + s.alter * 34 -- die Tropfen kreisen im Flug um den Kern
			stueckStellen(p, if ab <= 0 then s.bahn elseif art == "stachel" then s.bahn * CFrame.new(0, -ab, 0) else s.bahn * CFrame.new(math.cos(dreh) * ab, math.sin(dreh) * ab, 0), vorn - lang * k[2], vorn - lang * k[1], dick * k[3], math.min(0.95, k[5] + blass * 0.5))
		end
	else
		-- Verlauf und Regenbogen: gleich lange Stücke hintereinander; beim Regenbogen laufen die Farben durch
		local n = #zus + 1
		local lauf = if art == "regenbogen" then s.takt + math.floor(s.alter / 0.03) else 0
		for i = 1, n do
			local p = if i == 1 then s.teil else zus[i - 1]
			if art == "regenbogen" then p.Color = s.f[(i - 1 + lauf) % #s.f + 1] end
			stueckStellen(p, s.bahn, vorn - lang * i / n, vorn - lang * (i - 1) / n, dick * (if art == "regenbogen" then 1.6 else 1.4), 0.05 + blass)
		end
	end
end

-- Nachglühen (art „nach“): dünner Strich, der mit der Kugel wächst und danach 0,35 s lang verblasst
type Linie = { teil: Part, bahn: CFrame, von: number, bis: number, weg: number, v: number, alter: number, dauer: number }
local NACH = 0.35
local linien: { Linie } = {}
local function linieStellen(x: Linie)
	local da = x.weg > x.von + 0.05
	if da then
		local mitte = (x.bahn * CFrame.new(0, 0, -(x.von + x.weg) / 2)).Position
		stueckStellen(x.teil, x.bahn, x.von, x.weg, strichDicke(mitte) * 0.6, 0)
	end
	x.teil.Transparency = if da then math.min(1, 0.3 + 0.7 * x.alter / x.dauer) else 1
end
local function linienBild(dt: number)
	for i = #linien, 1, -1 do
		local x = linien[i]
		x.alter += dt
		if x.alter >= x.dauer then
			zusatzZurueck(x.teil)
			linien[i] = linien[#linien]
			linien[#linien] = nil
		elseif x.weg < x.bis then
			x.weg = math.min(x.bis, x.weg + x.v * dt)
			linieStellen(x)
		else
			x.teil.Transparency = math.min(1, 0.3 + 0.7 * x.alter / x.dauer) -- steht: nur noch verblassen
		end
	end
end
local function linie(s: Spur, von: number, bis: number, farbe: Color3): boolean
	local p = zusatzNehmen()
	if not p then return false end
	p.Color = farbe
	local x = { teil = p, bahn = s.bahn, von = von, bis = bis, weg = math.min(bis, s.weg), v = s.v, alter = 0, dauer = s.l / s.v + NACH }
	table.insert(linien, x)
	linieStellen(x)
	return true
end

-- Funken unterwegs (alle 9 Studs einer) und ein Schwung beim Einschlag
local FUNKEN_ABSTAND = 9
local NACH_HINTEN = CFrame.Angles(math.pi / 2, 0, 0)
local function streuen(s: Spur)
	local p = s.streu
	if not p then return end
	local vorn = math.min(s.l, s.weg)
	p.CFrame = s.bahn * CFrame.new(0, 0, -math.max(0, vorn - 0.3)) * NACH_HINTEN
	local e = p:FindFirstChild("Goldfunken") :: ParticleEmitter
	if s.weg >= s.l then
		strahlen(e, menge(8), 1)
		s.streu = nil
		sprueherZurueck(p)
	else
		local n = math.floor((vorn - s.gestreut) / FUNKEN_ABSTAND)
		if n > 0 then
			s.gestreut += n * FUNKEN_ABSTAND
			strahlen(e, menge(math.min(n, 4)), 1)
		end
	end
end
local function sprueher(s: Spur, hell: Color3, dunkel: Color3)
	local p = sprueherNehmen()
	if not p then return end
	(p:FindFirstChild("Goldfunken") :: ParticleEmitter).Color = ColorSequence.new(hell, dunkel)
	s.streu, s.gestreut = p, 0
end

-- ein weiteres Leuchtteil für diese Spur; false, wenn keins mehr frei ist
local function dazu(s: Spur, farbe: Color3): boolean
	local p = zusatzNehmen()
	if not p then return false end
	p.Color = farbe
	table.insert(s.zus, p)
	return true
end
-- alles Geliehene zurückgeben
local function ablegen(s: Spur)
	for i = #s.zus, 1, -1 do
		zusatzZurueck(s.zus[i])
		s.zus[i] = nil
	end
	if s.streu then
		sprueherZurueck(s.streu)
		s.streu = nil
	end
	s.art = nil
end
-- Warnlicht: 0 = Ruhe (genau so hell wie ein Schuss mit weichem Schein), 1 = ganz angeschwollen. Rund einmal je Sekunde, weich, nie dunkler als Ruhe
E.WARNTAKT = 1.1
function E.warnlicht(t: number): number return (0.5 - 0.5 * math.cos(t * 2 * math.pi / E.WARNTAKT)) end
local reihe: { [number]: number } = {} -- bunte Arten: welche Farbe zuletzt dran war
-- Einer Spur ihre Schussfarbe geben. Grafik „Niedrig“ und einfach (Schrot ab der vierten Kugel): nur der Kern; „Mittel“: höchstens ein Zusatz
local function einkleiden(s: Spur, st: Zier.Stueck, nr: number, eigen: boolean, einfach: boolean?)
	local f, art = st.f, st.art
	local haupt = f[HAUPT[art or ""] or 1]
	if math.max(haupt.R, haupt.G, haupt.B) < 0.7 then haupt = f[1] end -- allein, ohne Schein, wäre ein dunkler Strich im Kampf kaum zu sehen
	if art == "wechsel" or art == "regenbogen" then
		-- Eigene und fremde Schüsse zählen getrennt: Sonst sähe man bei zwei Schützen immer nur jede zweite Farbe
		local wer = if eigen then nr else -nr
		reihe[wer] = (reihe[wer] or 0) % #f + 1
		haupt = f[reihe[wer]]
		zuletzt[nr] = haupt
		s.takt = reihe[wer] - 1
	end
	s.f = f
	s.teil.Color = haupt
	if einfach or Leistung.stufe <= 1 then return end
	if not art then -- einfarbig: derselbe kräftige Schein wie ohne Schussfarbe, sonst wäre der gekaufte Schuss der blassere
		if dazu(s, satt(haupt)) then s.art = "glut" end
		return
	end
	local viel = Leistung.stufe >= 3
	if art == "verlauf" then
		if not dazu(s, f[2]) then return end
		s.teil.Color = f[1]
	elseif art == "nach" then
		-- zwei Stücke: Das nahe ist dünner, sonst läge vor der Mündung ein dicker Balken im Bild
		local teilung = math.min(s.l * 0.25, 14) -- auf „Mittel“ fehlt das nahe Stück ganz
		if not linie(s, teilung, s.l, f[1]) then return end
		if viel then linie(s, 0, teilung, f[1]) end
		s.teil.Color = f[2]
		return -- die Kugel selbst fliegt wie eine einfarbige; die Linien leben für sich
	elseif art == "komet" then
		if not dazu(s, f[2]) then return end
		if viel then
			local _ = dazu(s, f[2]:Lerp(Color3.new(0.25, 0, 0), 0.35)) and dazu(s, f[2]:Lerp(Color3.new(0.2, 0, 0), 0.5)) and dazu(s, f[2])
			sprueher(s, f[1], f[2])
		end
		s.teil.Color = f[1]
		s.lang = math.min(s.lang * 2, math.max(SPUR_KURZ, s.l)) -- doppelt so lang, aber nie länger als der Weg
	elseif art == "spritzer" or art == "niete" or art == "stachel" then
		if not dazu(s, f[2]) then return end -- „Mittel“: nur die helle Spitze
		if viel then
			for _ = 2, if art == "niete" then #NIETE else #SPRITZER do -- (#STACHEL = #SPRITZER)
				if not dazu(s, f[2]) then break end
			end
			if art == "niete" and #s.zus == #NIETE then
				local _ = dazu(s, f[1])
			end
			sprueher(s, f[2], f[1])
		end
	elseif art == "regenbogen" or art == "zacken" then
		local stuecke = if not viel then 2 elseif art == "zacken" then math.clamp(math.ceil(s.l / 8), 5, 8) else #f
		for _ = 2, stuecke do
			if not dazu(s, haupt) then break end
		end
		if #s.zus == 0 then return end
		if art == "zacken" then s.takt = -1 end -- noch keine Form
	elseif art == "helix" or art == "perlen" then
		-- abwechselnd in beiden Farben; die Helix braucht je Band gleich viele Stücke
		for i = 2, if not viel then 2 elseif art == "helix" then 8 else 5 do
			if not dazu(s, f[(i - 1) % #f + 1]) then break end
		end
		if art == "helix" and #s.zus % 2 == 0 and #s.zus > 0 then zusatzZurueck(table.remove(s.zus) :: Part) end
		if #s.zus == 0 then return end
		s.teil.Color = f[1]
	elseif art == "funken" and not viel then
		sprueher(s, f[2], f[1]) -- „Mittel“: lieber die Funken als der Schein
		return
	elseif MANTEL[art] then
		if not dazu(s, if art == "plasma" or art == "dunkel" then f[2] else haupt) then return end
		if art == "warnlicht" then
			s.takt = E.warnlicht(os.clock())
			s.teil.Color = haupt:Lerp(f[2], 0.25 + 0.5 * s.takt)
			if viel then dazu(s, f[2]) end
		elseif art == "schein" then
			s.teil.Color = haupt:Lerp(WEISS, 0.35) -- heller als der Schein, aber vor hellen Wänden noch farbig
		elseif art == "funken" then
			sprueher(s, f[2], f[1])
		elseif art == "dunkel" then
			s.teil.Color = f[1]
			s.teil.Material = GLATT -- Schwarz leuchtet nicht
			s.matt = true
		end
	else
		return -- eine Art, die es hier noch nicht gibt: Kern in der Farbe
	end
	s.art = art
end

-- nr = Schussfarbe (Zier.SCHUESSE; nil = keine), einfach = nur der Kern in der Farbe
function E.spur(a: Vector3, b: Vector3, farbe: Color3?, nr: number?, einfach: boolean?)
	local l = (b - a).Magnitude
	if l < 0.5 then return end
	local s = freieSpur()
	if s.fliegt then ablegen(s) else unterwegs += 1 end
	s.bahn, s.l = CFrame.lookAt(a, b), l
	s.lang = math.clamp(l * 0.35, SPUR_KURZ, SPUR_LANG)
	s.v = l / math.clamp(l / 520, 0.08, 0.24)
	s.weg = math.min(l, 3)
	s.alter = 0
	s.fliegt = true
	if s.matt then
		s.teil.Material = NEON
		s.matt = false
	end
	local st = if nr then Zier.stueck("s", nr) else nil
	if st then
		einkleiden(s, st, nr :: number, farbe == nil, einfach)
	else
		s.teil.Color = farbe or KERN_EIGEN
		if not einfach and Leistung.stufe >= 2 and dazu(s, if farbe then satt(farbe) else SCHEIN_EIGEN) then s.art = "glut" end
	end
	if s.art then farbigStellen(s) else spurStellen(s) end
end
function E.spurZahl(): number return unterwegs end -- fliegende Spuren, für die Prüfungen
local function spurenBild(dt: number)
	for _, s in spuren do
		if s.fliegt then
			s.weg += s.v * dt
			s.alter += dt
			if s.streu then streuen(s) end
			local vorbei = if s.art == "zacken" then s.alter >= ZACK_DAUER else s.weg - s.lang >= s.l - 0.1
			if vorbei then
				s.fliegt = false
				s.teil.Transparency = 1
				unterwegs -= 1
				ablegen(s)
			elseif s.art then
				farbigStellen(s)
			else
				spurStellen(s)
			end
		end
	end
end

-- Kurz aufleuchtender weicher Lichtfleck (Zerstörung, Volltreffer, Explosion)
local lichtfleck = reihum(6, function(): Part
	local p = teil("Lichtfleck")
	p.Transparency = 1
	strahler(p, "Schein", SCHEIN, 0.16, 0, 0, zahl(1, 1), zahl(0.05, 0.5, 1), WEISS, 1)
	p.Parent = ordner()
	return p
end, da)
function E.funken(pos: Vector3, farbe: Color3?, gross: number?)
	local p = lichtfleck()
	p.Position = pos
	local g = gross or 0.5
	local e = p:FindFirstChild("Schein") :: ParticleEmitter
	e.Size = zahl(g * 1.8, g * 3.4)
	e.Color = ColorSequence.new(farbe or rgb(255, 200, 90))
	strahlen(e, 1, 3)
end

-- ---------- Einschläge ----------
-- Woraus die Fläche ist, entscheidet, was wegspritzt. Alles, was hier nicht steht, gilt als Stein.
local ART: { [string]: string } = {
	Metal = "metall", DiamondPlate = "metall", CorrodedMetal = "metall", Foil = "metall", Neon = "metall",
	Wood = "holz", WoodPlanks = "holz", Snow = "schnee", Ice = "schnee", Glacier = "schnee", Glass = "glas",
	Grass = "erde", LeafyGrass = "erde", Ground = "erde", Mud = "erde", Sand = "sand", Leather = "sand", Carpet = "sand",
}
function E.materialArt(m: any): string
	return ART[if m then m.Name else ""] or "stein"
end
-- Staub, den Füße, Landung und Rutschen vom Boden aufwirbeln
local BODENSTAUB: { [string]: Color3 } = {
	metall = rgb(168, 170, 176), holz = rgb(184, 160, 128), schnee = rgb(240, 246, 255), glas = rgb(214, 224, 230),
	erde = rgb(136, 116, 86), sand = rgb(224, 200, 148), stein = rgb(200, 192, 178),
}
local LOCH: { [string]: Color3 } = { holz = rgb(44, 26, 16), schnee = rgb(150, 170, 190), glas = rgb(226, 236, 242), erde = rgb(46, 36, 26), sand = rgb(150, 124, 84) }
local einschlagOrt = reihum(10, function(): Part
	local p = teil("Einschlag")
	p.Transparency = 1
	local f = strahler(p, "Funken", SCHEIN, 0.36, 30, 48, zahl(0.2, 0.06), zahl(0, 0.15, 1), WEISS, 1)
	striche(f, 2)
	f.Drag = 2
	f.Acceleration = Vector3.new(0, -60, 0)
	strahler(p, "Punkt", SCHEIN, 0.09, 0, 0, zahl(0.85, 0.3), zahl(0.1, 1), rgb(255, 222, 160), 1)
	local s = strahler(p, "Staub", RAUCH, 0.85, 7, 24, zahl(0.25, 0.95, 1.4), zahl(0.05, 0.5, 1), rgb(190, 182, 168), 0)
	s.Drag = 5
	s.RotSpeed = NumberRange.new(-50, 50)
	local k = strahler(p, "Splitter", SPAN, 0.6, 19, 42, zahl(0.11, 0.07), zahl(0, 0, 1), rgb(120, 90, 60), 0)
	k.Acceleration = Vector3.new(0, -70, 0)
	k.RotSpeed = NumberRange.new(-500, 500)
	p.Parent = ordner()
	return p
end, da)
local function ausstossen(p: Part, name: string, n: number, farbe: Color3?)
	if n <= 0 then return end
	local e = p:FindFirstChild(name) :: ParticleEmitter
	if farbe then e.Color = ColorSequence.new(farbe) end
	strahlen(e, menge(n))
end
-- Funken und Lichtpunkt des Einschlags in der Schussfarbe; die Orte sind für alle da, darum merkt sich jeder seine Farbe
local ortTon: { [Part]: Color3? } = {}
local function funkenToenen(p: Part, ton: Color3?)
	if ortTon[p] == ton then return end
	ortTon[p] = ton;
	(p:FindFirstChild("Funken") :: ParticleEmitter).Color = funkenFarbe(ton);
	(p:FindFirstChild("Punkt") :: ParticleEmitter).Color = ColorSequence.new(mischen(rgb(255, 222, 160), ton))
end
-- Einschusslöcher: dunkle Scheibchen auf der Wand, reihum; nach 14 Sekunden verschwinden sie
local LOECHER = 26
local loecher: { { teil: Part, bis: number } } = {}
local lochNr = 0
local function loch(pos: Vector3, normale: Vector3, art: string)
	if Leistung.stufe <= 1 then return end
	lochNr = lochNr % (if Leistung.stufe >= 3 then LOECHER else 12) + 1
	local x = loecher[lochNr]
	if not x or not x.teil.Parent then
		local p = teil("Einschussloch", Enum.PartType.Cylinder, GLATT)
		p.Parent = ordner()
		x = { teil = p, bis = 0 }
		loecher[lochNr] = x
	end
	local g = 0.15 + math.random() * 0.07
	x.teil.Size = Vector3.new(0.02, g, g)
	x.teil.Color = LOCH[art] or rgb(20, 20, 24)
	x.teil.Transparency = if art == "schnee" or art == "sand" then 0.35 elseif art == "erde" or art == "glas" then 0.25 else 0.1
	x.teil.CFrame = anFlaeche(pos, normale) * SEITE
	x.bis = os.clock() + 14
end
-- Eingerichtete Räume (server/Raum.luau): Der Strahl trifft den unsichtbaren Körper des Hauses, zu sehen ist dort aber ein Fenster. Gibt Ort und Stoff
-- des Einschlags zurück: in der Fensteröffnung Glas, und zwar 0,1 Studs tiefer auf der Scheibe (sonst schwebte das Loch davor)
function E.scheibe(hit: RaycastResult): (Vector3, Enum.Material)
	local p = hit.Position
	if p.Y > 2.05 and p.Y < 5.8 and math.abs(hit.Normal.Y) < 0.5 then
		local i = 1
		local f = hit.Instance:GetAttribute("Fenster1")
		while typeof(f) == "Vector3" do -- X und Z: Mitte des Fensters, Y: seine Breite
			local dx, dz, halb = p.X - f.X, p.Z - f.Z, f.Y / 2 - 0.25
			if dx * dx + dz * dz < halb * halb then return p - hit.Normal * 0.1, Enum.Material.Glass end
			i += 1
			f = hit.Instance:GetAttribute("Fenster" .. i)
		end
	end
	return p, hit.Material
end
-- Kugel trifft Wand oder Boden. farbe = Farbe der getroffenen Fläche; ohneLoch bei beweglichen Dingen und bei Zierde (ihre Hülle liegt bis zu
-- 0,25 Studs vor dem Sichtbaren, ein Loch darauf schwebte; Funken, Splitter und Staub passen auch so);
-- flug = Richtung der Kugel: Schräg getroffen, spritzt es in Flugrichtung weiter statt gerade von der Wand weg; nr = Schussfarbe
function E.einschlag(pos: Vector3, normale: Vector3, material: any, farbe: Color3?, ohneLoch: boolean?, flug: Vector3?, nr: number?)
	local art = E.materialArt(material)
	local p = einschlagOrt()
	local ton = tonVon(nr)
	funkenToenen(p, ton)
	local weg = normale
	if flug then
		local mix = normale * 0.8 + (flug - normale * (2 * flug:Dot(normale))) * 0.45
		if mix.Magnitude > 0.1 then weg = mix.Unit end
	end
	p.CFrame = anFlaeche(pos + normale * 0.05, weg) * HOCH
	local f = farbe or rgb(170, 165, 155)
	if art == "metall" then
		ausstossen(p, "Funken", 9)
		ausstossen(p, "Punkt", 1)
		if Leistung.stufe >= 3 then ausstossen(p, "Staub", 1, rgb(150, 152, 160)) end
	elseif art == "holz" then
		ausstossen(p, "Splitter", 8, f:Lerp(rgb(214, 160, 96), 0.35))
		if Leistung.stufe >= 2 then ausstossen(p, "Staub", 2, f:Lerp(WEISS, 0.3)) end
	elseif art == "schnee" then
		ausstossen(p, "Staub", 5, rgb(236, 244, 255))
		ausstossen(p, "Splitter", 4, rgb(240, 248, 255))
	elseif art == "glas" then
		ausstossen(p, "Splitter", 9, rgb(222, 240, 250))
		ausstossen(p, "Punkt", 1)
	elseif art == "erde" then
		-- Rasen und Erde: brauner Staub und Krümel, keine Funken
		ausstossen(p, "Staub", 3, f:Lerp(rgb(120, 96, 66), 0.65))
		ausstossen(p, "Splitter", 6, f:Lerp(rgb(70, 52, 34), 0.6))
	elseif art == "sand" then
		ausstossen(p, "Staub", 6, f:Lerp(WEISS, 0.12))
	else
		ausstossen(p, "Staub", 4, f:Lerp(WEISS, 0.25))
		ausstossen(p, "Splitter", 4, f:Lerp(Color3.new(0, 0, 0), 0.25))
		if math.random() < 0.4 then ausstossen(p, "Funken", 2) end
	end
	if ton and art ~= "metall" and art ~= "glas" then ausstossen(p, "Punkt", 1) end -- farbige Kugeln leuchten auch auf Stein und Rasen kurz auf
	if not ohneLoch then loch(pos, normale, art) end
end
-- Kugel trifft einen Roboter: Funken spritzen vom Blech, beim Kopftreffer mehr und goldener (das Gold bleibt auch mit Schussfarbe: Man soll den Kopftreffer erkennen)
function E.treffer(pos: Vector3, normale: Vector3, kopf: boolean?, nr: number?)
	local p = einschlagOrt()
	local ton = tonVon(nr)
	funkenToenen(p, ton)
	p.CFrame = anFlaeche(pos, normale) * HOCH
	ausstossen(p, "Funken", if kopf then 16 else 10)
	ausstossen(p, "Splitter", if kopf then 5 else 3, if kopf then rgb(255, 210, 90) else rgb(190, 198, 212))
	E.funken(pos, if kopf then rgb(255, 214, 90) else mischen(rgb(255, 236, 200), ton), if kopf then 0.5 else 0.3)
end

-- Der getroffene Roboter leuchtet kurz auf: weiß, bei Kopftreffern golden. Ein einziges Highlight wandert von Ziel zu Ziel und ist nur
-- an, solange es leuchtet (es kostet einen eigenen Durchgang der Grafik, darum nicht auf „Niedrig“). Nie durch Wände zu sehen.
local BLITZ_DAUER = 0.13
local blitz: Highlight? = nil
local blitzBis = 0
function E.aufblitzen(figur: Instance?, kopf: boolean?)
	if not figur or not figur.Parent or Leistung.stufe <= 1 or figur:GetAttribute("Boss") ~= nil then return end -- ein Boss zuckt selbst (Bossbild.luau): So groß hell aufzublitzen, flackerte
	if not blitz or not (blitz :: Highlight).Parent then
		local h = Instance.new("Highlight")
		h.Name = "Trefferblitz"
		h.OutlineTransparency = 1
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = ordner()
		blitz = h
	end
	local b = blitz :: Highlight
	b.Adornee = figur
	b.FillColor = if kopf then rgb(255, 205, 70) else WEISS
	b.FillTransparency = 0.35
	b.Enabled = true
	blitzBis = os.clock() + BLITZ_DAUER
end
local function blitzBild(jetzt: number)
	local b = blitz
	if not b then
		blitzBis = 0
		return
	end
	local rest = math.clamp((blitzBis - jetzt) / BLITZ_DAUER, 0, 1)
	b.FillTransparency = 1 - 0.65 * rest
	if rest == 0 then
		blitzBis = 0
		b.Enabled = false
		b.Adornee = nil
	end
end

-- Kleine glühende Splitter, die vom Einschlag wegspritzen
function E.splitter(pos: Vector3, farbe: Color3?, anzahl: number?)
	if Leistung.stufe <= 1 then return end
	local p = einschlagOrt()
	p.CFrame = CFrame.new(pos)
	ausstossen(p, "Splitter", (anzahl or 3) * 2, farbe or rgb(255, 190, 90))
end

-- ---------- Hülsen ----------
-- Einfache eigene Flugbahn statt Physik (kein Anstoßen an Figuren, kaum Rechenzeit): fliegen, einmal aufhüpfen, liegen bleiben, verschwinden
type Huelse = { teil: Part, pos: Vector3, v: Vector3, dreh: CFrame, w: Vector3, boden: number, bis: number, liegt: boolean, hart: boolean }
local huelsen: { Huelse } = {}
E.klimpern = nil :: (() -> ())? -- Rückruf: Eine Hülse ist auf harten Boden gefallen
local klimperAb = 0
local huelseNr = 0
local fliegend = 0
local bodenStrahl = RaycastParams.new()
bodenStrahl.FilterType = Enum.RaycastFilterType.Include
function E.huelse(ort: CFrame, stoss: Vector3, art: string)
	if Leistung.stufe <= 1 then return end
	local hoechstens = if Leistung.stufe >= 3 then E.HUELSEN else 8
	huelseNr = huelseNr % hoechstens + 1
	local h = huelsen[huelseNr]
	if not h or not h.teil.Parent then
		local p = teil("Huelse", Enum.PartType.Cylinder, Enum.Material.Metal)
		p.Parent = ordner()
		h = { teil = p, pos = ort.Position, v = stoss, dreh = CFrame.new(), w = Vector3.zero, boden = 0, bis = 0, liegt = true, hart = false }
		huelsen[huelseNr] = h
	end
	local schwer = art == "turm" -- aus einem Geschützturm: so groß, dass man sie von Weitem fallen sieht
	local schrot, gross = art == "shotgun", art == "sniper" or art == "jagd" or art == "lmg" or art == "deagle"
	h.teil.Size = if schwer then Vector3.new(0.5, 0.18, 0.18) elseif schrot then Vector3.new(0.26, 0.12, 0.12) elseif gross then Vector3.new(0.24, 0.075, 0.075) else Vector3.new(0.15, 0.055, 0.055)
	h.teil.Color = if schrot then rgb(196, 48, 40) else rgb(222, 176, 82)
	h.teil.Reflectance = if schrot then 0 else 0.15
	h.teil.Transparency = 0
	h.pos = ort.Position
	h.v = stoss
	h.dreh = ort.Rotation
	h.w = Vector3.new(math.random() * 16 - 8, math.random() * 26 - 13, math.random() * 26 - 13)
	h.teil.CFrame = ort
	-- Boden einmal beim Auswerfen suchen (nur gegen die Karte)
	local karte = workspace:FindFirstChild("Karte")
	bodenStrahl.FilterDescendantsInstances = if karte then { karte } else {}
	local hit = if karte then workspace:Raycast(h.pos, Vector3.new(0, -30, 0), bodenStrahl) else nil
	h.boden = (if hit then hit.Position.Y else h.pos.Y - 3.5) + 0.05
	local boden = E.materialArt(if hit then hit.Material else nil)
	h.hart = hit ~= nil and boden ~= "erde" and boden ~= "sand" and boden ~= "schnee"
	h.bis = os.clock() + 2.6
	if h.liegt then fliegend += 1 end
	h.liegt = false
end
function E.huelsenZahl(): number -- sichtbare Hülsen, für die Prüfungen
	local n = 0
	for _, h in huelsen do
		if h.teil.Transparency < 1 then n += 1 end
	end
	return n
end
function E.lochZahl(): number
	local n = 0
	for _, x in loecher do
		if x.teil.Transparency < 1 then n += 1 end
	end
	return n
end

-- ---------- Druckwelle, Explosion, Trümmer ----------
-- Flache Platte, auf der nur ein Bild zu sehen ist
local function platte(name: string, bild: string): Part
	local p = teil(name)
	p.Transparency = 1
	local d = Instance.new("Decal")
	d.Name = "Bild"
	d.Face = Enum.NormalId.Top
	d.Texture = bild
	d.Transparency = 1
	d.Parent = p
	p.Parent = ordner()
	return p
end
local function bildVon(p: Part): Decal return p:FindFirstChild("Bild") :: Decal end
-- Weicher Ring, der sich flach über den Boden ausbreitet. weite = Durchmesser am Ende (im Bild sitzt der Ring auf halber Breite)
local ringe = reihum(8, function(): Part return platte("Ring", WELLE) end, da)
function E.ring(pos: Vector3, farbe: Color3?, weite: number?, dauer: number?)
	local p = ringe()
	local b, w = bildVon(p), 2 * (weite or 11)
	b.Color3 = farbe or rgb(61, 252, 255)
	b.Transparency = 0
	p.Size = Vector3.new(w * 0.15, 0.05, w * 0.15)
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.random() * 6.28, 0)
	local zeit = TweenInfo.new(dauer or 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(p, zeit, { Size = Vector3.new(w, 0.05, w) }):Play()
	TweenService:Create(b, TweenInfo.new(dauer or 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
end
-- Dunkler Brandfleck am Boden: bleibt eine Weile und verblasst
local FLECK_ZEIT = 9
local fleckWeg: { [Part]: Tween } = {}
local flecken = reihum(5, function(): Part return platte("Brandfleck", SCHEIN) end, da)
local function brandfleck(pos: Vector3, normale: Vector3, weite: number)
	local p = flecken()
	p.Size = Vector3.new(weite, 0.05, weite)
	p.CFrame = anFlaeche(pos + normale * 0.02, normale) * HOCH * CFrame.Angles(0, math.random() * 6.28, 0)
	local b = bildVon(p)
	b.Color3 = rgb(18, 15, 13)
	b.Transparency = 0.2
	local t = TweenService:Create(b, TweenInfo.new(FLECK_ZEIT, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
	fleckWeg[p] = t
	t:Play()
end

local knallOrt = reihum(4, function(): Part
	local p = teil("Knall")
	p.Transparency = 1
	-- Feuerball aus weichen Ballen, dazwischen züngelnde Flammen
	local b = strahler(p, "Feuer", FEUERBALL, 0.42, 14, 180, zahl(2, 5, 6), zahl(0, 0.25, 1), WEISS, 0.6)
	b.Drag = 6
	local f = strahler(p, "Flammen", FEUER, 0.55, 20, 180, zahl(2, 5, 1), zahl(0.1, 0.4, 1), WEISS, 0.8)
	f.Color = ColorSequence.new(rgb(255, 206, 130), rgb(226, 84, 30))
	f.Drag = 5
	f.Acceleration = Vector3.new(0, 6, 0)
	local r = strahler(p, "Rauch", RAUCH, 1.9, 15, 180, zahl(2.5, 6, 8), zahl(0.15, 0.35, 0.7, 1), WEISS, 0)
	r.Color = ColorSequence.new(rgb(58, 52, 48), rgb(128, 124, 120))
	r.Drag = 4
	r.Acceleration = Vector3.new(0, 5, 0)
	r.RotSpeed = NumberRange.new(-40, 40)
	-- Schwaden: hängen noch in der Luft, wenn das Feuer längst aus ist
	local w = strahler(p, "Schwaden", RAUCH, 3.6, 4, 180, zahl(3, 7, 9), zahl(1, 0.55, 0.75, 1), rgb(120, 116, 112), 0)
	w.Drag = 1.5
	w.Acceleration = Vector3.new(0, 1.6, 0)
	w.RotSpeed = NumberRange.new(-18, 18)
	local s = strahler(p, "Funken", SCHEIN, 0.7, 60, 180, zahl(0.42, 0.12), zahl(0, 0.1, 1), WEISS, 1)
	striche(s, 2.2)
	s.Drag = 1.5
	s.Acceleration = Vector3.new(0, -55, 0)
	-- Glut: glimmende Punkte, die langsam herabsinken und ausgehen
	local g = strahler(p, "Glut", SCHEIN, 2.2, 26, 180, zahl(0.3, 0.22, 0.08), zahl(0, 0.2, 1), WEISS, 1)
	g.Color = ColorSequence.new(rgb(255, 190, 96), rgb(210, 52, 18))
	g.Drag = 2.6
	g.Acceleration = Vector3.new(0, -7, 0)
	local d = strahler(p, "Brocken", SPAN, 0.9, 42, 70, zahl(0.4, 0.25), zahl(0, 0, 1), rgb(60, 54, 50), 0)
	d.Acceleration = Vector3.new(0, -80, 0)
	d.RotSpeed = NumberRange.new(-400, 400)
	p.Parent = ordner()
	return p
end, da)
-- f = Größe gegenüber einer normalen Explosion, n = Anteil der Teilchen
local function knall(pos: Vector3, f: number, n: number): Part
	local k = knallOrt()
	k.CFrame = CFrame.new(pos)
	local feuer, flammen, rauch = k:FindFirstChild("Feuer") :: ParticleEmitter, k:FindFirstChild("Flammen") :: ParticleEmitter, k:FindFirstChild("Rauch") :: ParticleEmitter
	feuer.Size = zahl(1.8 * f, 4.4 * f, 5 * f)
	flammen.Size = zahl(1.4 * f, 3.4 * f, 0.6 * f)
	strahlen(feuer, math.max(2, menge(7 * n)), 3)
	strahlen(flammen, menge(9 * n))
	if Leistung.stufe >= 2 then
		rauch.Size = zahl(2 * f, 4.8 * f, 6.4 * f)
		strahlen(rauch, menge(10 * n))
	end
	ausstossen(k, "Funken", math.ceil(22 * n))
	ausstossen(k, "Glut", math.ceil(16 * n))
	return k
end
-- Dieselben Bausteine für Raketenbild.luau (Raketenkrieg)
E.bausteine = { ordner = ordner, menge = menge, zahl = zahl, teil = teil, strahler = strahler, striche = striche, reihum = reihum, da = da, ausstossen = ausstossen, strahlen = strahlen,
	RAUCH = RAUCH, FEUER = FEUER, SCHEIN = SCHEIN, FEUERBALL = FEUERBALL, SPAN = SPAN, WELLE = WELLE }
local brandStrahl = RaycastParams.new()
brandStrahl.FilterType = Enum.RaycastFilterType.Include
-- Der Boden unter einem Punkt (nur gegen die Karte), nil = da ist keiner
function E.bodenUnter(pos: Vector3, tief: number): Vector3?
	local karte = workspace:FindFirstChild("Karte")
	if not karte then return nil end
	brandStrahl.FilterDescendantsInstances = { karte }
	local hit = workspace:Raycast(pos, Vector3.new(0, -tief, 0), brandStrahl)
	return if hit then hit.Position else nil
end
local schwadenAb = 0
function E.explosion(pos: Vector3, radius: number)
	local f = math.clamp(radius / 9, 0.6, 2.4)
	-- 1. kurzer weicher Blitz und Licht, 2. Feuer, Rauch, Funken, Glut und Brocken
	E.funken(pos, rgb(255, 232, 186), radius * 0.55)
	E.blitzlicht(pos, rgb(255, 170, 80), math.min(radius * 2.5, 30), 0.35)
	local k = knall(pos, f, 1)
	ausstossen(k, "Brocken", 10)
	local jetzt = os.clock()
	if Leistung.stufe >= 3 and jetzt >= schwadenAb then
		schwadenAb = jetzt + 0.8 -- im Raketenhagel nicht bei jedem Einschlag: große, lange stehende Wolken kosten am meisten
		local w = k:FindFirstChild("Schwaden") :: ParticleEmitter
		w.Size = zahl(2.4 * f, 6 * f, 8 * f)
		ausstossen(k, "Schwaden", 5)
	end
	-- 3. Druckwelle über den Boden, darunter ein Brandfleck
	local karte = workspace:FindFirstChild("Karte")
	local hit: RaycastResult? = nil
	if karte then
		brandStrahl.FilterDescendantsInstances = { karte }
		hit = workspace:Raycast(pos + Vector3.new(0, 0.5, 0), Vector3.new(0, -4.5, 0), brandStrahl)
	end
	if hit then
		E.ring(hit.Position + Vector3.new(0, 0.12, 0), rgb(255, 238, 214), radius * 2.6, 0.38)
		if Leistung.stufe >= 2 and hit.Instance.Anchored and hit.Instance.Name ~= "Huelle" then brandfleck(hit.Position, hit.Normal, radius * 1.3) end -- auf einer Baumkrone oder Laterne schwebte die Scheibe
	else
		E.ring(pos - Vector3.new(0, 0.6, 0), rgb(255, 238, 214), radius * 2.2, 0.35)
	end
	-- 4. Das Bild wackelt, je näher desto mehr
	local cam = workspace.CurrentCamera
	local nah = if cam then math.clamp(1 - (cam.CFrame.Position - pos).Magnitude / (35 + radius * 4), 0, 1) else 0
	E.beben = math.min(1, E.beben + nah * nah * math.clamp(f, 0.7, 1.4))
end

-- Trümmer, wenn ein Roboter zerstört wird
local truemmerDa = 0 -- so viele Brocken liegen gerade herum (jeder rechnet 2,5 s lang Physik mit)
local TRUEMMER_MAX = 18
function E.truemmer(pos: Vector3, farbe: Color3?, ohneBrocken: boolean?) -- ohneBrocken: Der Roboter zerfällt schon in seine eigenen Teile (Regung.luau)
	E.funken(pos, rgb(255, 206, 120), 1.8)
	E.ring(pos - Vector3.new(0, 1.8, 0), farbe)
	E.blitzlicht(pos, rgb(255, 200, 120), 22, 0.25)
	knall(pos, 0.55, 0.6)
	if ohneBrocken then return end
	for _ = 1, if Leistung.stufe >= 3 then 7 elseif Leistung.stufe == 2 then 4 else 2 do
		if truemmerDa >= TRUEMMER_MAX then break end -- Mehrfach-Abschüsse: nicht noch mehr Brocken auf einmal
		truemmerDa += 1
		task.delay(2.5, function() truemmerDa -= 1 end)
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.5 + math.random() * 0.5, 0.3 + math.random() * 0.4, 0.5 + math.random() * 0.5)
		p.Material = Enum.Material.Metal
		p.Color = farbe or rgb(120, 128, 145)
		p.CanQuery = false
		p.CanTouch = false
		p.CustomPhysicalProperties = PhysicalProperties.new(0.01, 0.3, 0.2, 1, 1) -- fast ohne Gewicht: schiebt die eigene Figur nicht
		p.CFrame = CFrame.new(pos + Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		p.AssemblyLinearVelocity = Vector3.new((math.random() - 0.5) * 30, 18 + math.random() * 18, (math.random() - 0.5) * 30)
		p.Parent = ordner()
		Debris:AddItem(p, 2.5)
	end
end

-- ---------- Raketen ----------
-- Rauchschweif hinter einer fliegenden Rakete (Raketenkrieg)
function E.schweif(rakete: BasePart, gross: number)
	if Leistung.stufe <= 1 then return end
	local a = Instance.new("Attachment")
	a.Name = "Schweif"
	a.CFrame = CFrame.new(0, 0, rakete.Size.Z / 2) * CFrame.Angles(math.pi / 2, 0, 0)
	a.Parent = rakete
	local r = strahler(a, "Rauch", RAUCH, 1.5, 3, 12, zahl(0.9 * gross, 3 * gross), zahl(0.3, 0.7, 1), rgb(205, 208, 214), 0.1)
	r.Rate = if Leistung.stufe >= 3 then 26 else 12
	r.Enabled = true
	local g = strahler(a, "Glut", FEUER, 0.22, 9, 8, zahl(1.1 * gross, 0.3 * gross), zahl(0, 1), rgb(255, 180, 80), 1)
	g.Rate = if Leistung.stufe >= 3 then 30 else 14
	g.Enabled = true
end
-- Geschoss des Raketenwerfers: saust sichtbar zum Einschlag und zieht Rauch hinter sich her
local geschosse = reihum(4, function(): Part
	local p = teil("Geschoss", nil, Enum.Material.Metal)
	p.Size = Vector3.new(0.34, 0.34, 1.1)
	p.Color = rgb(66, 100, 58)
	p.Transparency = 1
	E.schweif(p, 0.5)
	for _, e in p:GetDescendants() do
		if e:IsA("ParticleEmitter") then
			e.Rate *= 4
			e.Enabled = false
		end
	end
	p.Parent = ordner()
	return p
end, da)
function E.geschoss(a: Vector3, b: Vector3)
	local l = (b - a).Magnitude
	if l < 1 then return end
	local p = geschosse()
	local bahn = CFrame.lookAt(a, b)
	local dauer = math.clamp(l / 420, 0.05, 0.3)
	p.CFrame = bahn
	p.Transparency = 0
	local function an(ja: boolean)
		for _, e in p:GetDescendants() do
			if e:IsA("ParticleEmitter") then e.Enabled = ja end
		end
	end
	an(true)
	TweenService:Create(p, TweenInfo.new(dauer, Enum.EasingStyle.Linear), { CFrame = bahn * CFrame.new(0, 0, -l) }):Play()
	task.delay(dauer, function()
		if not p.Parent then return end
		p.Transparency = 1
		an(false)
	end)
end

-- ---------- Staub unter den Füßen ----------
local rutschTeil: Part? = nil
local rutschAn = false
local rutschArt = ""
-- pos = Stelle am Boden, solange man rutscht; nil = vorbei. material = worauf man rutscht: gibt dem Staub die Farbe, Funken nur auf hartem Boden
function E.rutschen(pos: Vector3?, material: any)
	if not pos and not rutschAn then return end
	local p = rutschTeil
	if not p or not p.Parent then
		p = teil("Rutschstaub")
		p.Transparency = 1
		p.Size = Vector3.new(1.4, 0.2, 1.4)
		local s = strahler(p, "Staub", RAUCH, 0.8, 6, 50, zahl(0.5, 2), zahl(0.3, 0.7, 1), rgb(200, 192, 178), 0)
		s.Drag = 3
		local f = strahler(p, "Funken", SCHEIN, 0.3, 18, 50, zahl(0.13, 0.04), zahl(0, 1), WEISS, 1)
		striche(f, 1.8)
		f.Acceleration = Vector3.new(0, -50, 0)
		p.Parent = ordner()
		rutschTeil = p
	end
	local q = p :: Part
	if pos then q.Position = pos end
	local an = pos ~= nil and Leistung.stufe >= 2
	local art = if an then E.materialArt(material) else rutschArt
	if an ~= rutschAn or art ~= rutschArt then
		rutschAn, rutschArt = an, art
		local hart = art == "metall" or art == "stein"
		for _, e in q:GetChildren() do
			if e:IsA("ParticleEmitter") then
				e.Rate = menge(if e.Name == "Staub" then 26 else 30)
				e.Enabled = an and (e.Name == "Staub" or hart)
				if e.Name == "Staub" then e.Color = ColorSequence.new(BODENSTAUB[art] or BODENSTAUB.stein) end
			end
		end
	end
end
-- Staubwolke bei einer Landung (stark 0 … 1)
function E.landung(pos: Vector3, stark: number, material: any)
	if Leistung.stufe <= 1 then return end
	local p = einschlagOrt()
	p.CFrame = CFrame.new(pos)
	ausstossen(p, "Staub", math.ceil(3 + 7 * stark), BODENSTAUB[E.materialArt(material)])
end

-- ---------- Jedes Bild ----------
local naechstesAufraeumen = 0
function E.bild(dt: number)
	local jetzt = os.clock()
	E.beben = if E.beben > 0.002 then E.beben * math.exp(-5 * dt) else 0
	if unterwegs > 0 then spurenBild(dt) end
	if #linien > 0 then linienBild(dt) end
	if blitzBis > 0 then blitzBild(jetzt) end
	local m = eigene
	if m then
		if m.bis > 0 then
			local rest = math.clamp((m.bis - jetzt) / FEUER_DAUER, 0, 1)
			for _, z in m.zungen do z.teil.Transparency = 1 - (1 - z.durch) * rest end
			if rest == 0 then m.bis = 0 end
		end
		if m.hitze > 0 then
			m.hitze = math.max(0, m.hitze - dt * 0.45)
			-- Der Lauf raucht nach, wenn er heiß geschossen ist
			local an = m.hitze > 0.35 and m.hitze < 0.9 and Leistung.stufe >= 2
			if m.fahne.Enabled ~= an then
				m.fahne.Rate = menge(14)
				m.fahne.Enabled = an
			end
		end
	end
	if fliegend > 0 then
		local d = math.min(dt, 0.05)
		for _, h in huelsen do
			if not h.liegt then
				if jetzt >= h.bis then
					h.liegt = true
					h.teil.Transparency = 1
					fliegend -= 1
				elseif h.v ~= Vector3.zero then
					h.v += Vector3.new(0, -80 * d, 0)
					h.pos += h.v * d
					if h.pos.Y <= h.boden and h.v.Y < 0 then
						h.pos = Vector3.new(h.pos.X, h.boden, h.pos.Z)
						if h.hart and h.v.Y < -9 and jetzt >= klimperAb then
							klimperAb = jetzt + 0.12
							if E.klimpern then E.klimpern() end
						end
						if h.v.Y < -9 and h.hart then
							h.v = Vector3.new(h.v.X * 0.45, -h.v.Y * 0.32, h.v.Z * 0.45) -- hüpft noch einmal
							h.w *= 0.6
						else
							h.v, h.w = Vector3.zero, Vector3.zero -- liegt flach auf der Seite
							h.dreh = CFrame.Angles(0, math.random() * 6.28, 0)
						end
					end
					h.dreh *= CFrame.Angles(h.w.X * d, h.w.Y * d, h.w.Z * d)
					h.teil.CFrame = CFrame.new(h.pos) * h.dreh
				end
			end
		end
	end
	if jetzt >= naechstesAufraeumen then
		naechstesAufraeumen = jetzt + 1
		for _, x in loecher do
			if x.bis > 0 and jetzt >= x.bis then
				x.bis = 0
				x.teil.Transparency = 1
			end
		end
	end
end

-- Match vorbei: Löcher, Hülsen und Brandflecken weg (die Karte verschwindet, sie hingen sonst in der Luft)
function E.leeren()
	for p, t in fleckWeg do
		t:Cancel()
		bildVon(p).Transparency = 1
	end
	table.clear(fleckWeg)
	for _, x in loecher do
		x.bis = 0
		x.teil.Transparency = 1
	end
	for _, h in huelsen do
		if not h.liegt then
			h.liegt = true
			fliegend -= 1
		end
		h.teil.Transparency = 1
	end
	E.rutschen(nil)
	E.beben = 0
end

return E
