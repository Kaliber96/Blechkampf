--!strict
-- Lobby-Feuerwerk: Jemand hat eines gezündet (Laden.luau, Ladenstand.luau), alle in der Lobby sehen es. Rund zehn Sekunden: Eine Rakete steigt beim
-- Spieler auf (wenn über ihm frei ist), dann füllen drei Salven die Luft der großen Halle, zum Schluss ein Finale mit goldenen Weiden.
-- Wo es platzt: in der hohen Mitte unter dem offenen Auge des Dachs, zwischen Portalen und Dach, hinter dem Koloss, draußen vor den Fenstern und über dem
-- Auge (F.PLAETZE, alle Maße aus Hallenmass). Jede Rakete sucht sich beim Aufsteigen den Platz, den ihr Zuschauer gerade gut sieht (F.waehlen).
-- Alles nur Bild und Ton: kein Lichtblitz in der Welt, höchstens eines zugleich, und wer im Match ist, sieht und hört nichts davon.
-- Sparsam: ein fester Vorrat aus RAKETEN und STERNE, die Funken kommen aus ParticleEmitter:Emit (Mittel gut die Hälfte, Niedrig ein Viertel).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Netz = require(RS.Shared.Netz)
local Verkauf = require(RS.Shared.Verkauf)
local HM = require(RS.Shared.Hallenmass)
local Pc = require(RS.Shared.Parcours)
local Leistung = require(script.Parent.Leistung)
local GestenLeiste = require(script.Parent.GestenLeiste)
local Ton = require(script.Parent.Ton)

local F = {}
F.DAUER = 10.9 -- so lange läuft es, bis der letzte Funke verglüht ist
F.RAKETEN, F.STERNE = 6, 12
F.FUNKEN = { 22, 46, 90 } -- so viele Funken hat ein Stern höchstens auf Niedrig, Mittel, Hoch
F.LUECKE = 1 -- Sekunden, die die eigene Figur fehlen darf (neuer Skin, neuer Hut), ohne dass es aufhört
F.HELL = 0.45 -- Sekunden, die zwischen zwei hellen Scheinen mindestens liegen (nie ein Dauerblitzen)
F.TOENE = { "fw_steigen", "fw_knall", "fw_bass", "fw_fern", "fw_prasseln" }
local V, rgb = Vector3.new, Color3.fromRGB
local SCHEIN = "rbxasset://textures/particles/explosion01_implosion_main.dds" -- weicher runder Fleck (wie Effekte.luau)
local SCHRAEG = CFrame.lookAt(V(0, 0, 0), V(1, 1, 1)):Inverse() -- dreht die Raumecke nach vorn: Jede der drei Achsen liegt dann gleich schräg zum Blick
local FUNKEL = "rbxasset://textures/particles/sparkles_main.dds"

local GOLD, ROT, BLAU, GRUEN, LILA, WEISS = rgb(255, 196, 84), rgb(255, 78, 66), rgb(88, 176, 255), rgb(110, 240, 150), rgb(206, 120, 255), rgb(255, 244, 220)
-- t = wann er platzt; form: kugel rund, ring flach, weide lange Goldfäden, die herabsinken, doppel zwei Schalen in zwei Farben;
-- blick = dieser sucht einen Platz im Bild des Zuschauers, die anderen (jeder dritte) platzen rundherum; mitte = am liebsten in der Hallenmitte; los = Zufall für die Wahl
export type Schuss = { t: number, form: string, a: Color3, b: Color3, gross: number, steigt: number, blick: boolean, mitte: boolean, los: number }

-- ---------- Plätze ----------
-- ort = Mitte des Sterns von der Hallenmitte aus, weit = so weit fliegen seine Funken höchstens: Die Kugel ist dort frei von Dach, Koloss, Portalen und Wänden
-- (Strahlen gegen die echte Halle: tests/feuerwerk.sh). von = hier steigt die Rakete auf
export type Platz = { ort: Vector3, weit: number, von: Vector3, zone: string }
F.PLAETZE = {} :: { Platz }
-- Der Parcours hängt mitten in der Luft der Halle: jede Station als Kugel (mit ihrem ganzen Ausschlag)
local STATION: { { o: Vector3, r: number } } = {}
for _, s in Pc.STATIONEN do table.insert(STATION, { o = V(s.x, s.y, s.z), r = math.max(s.b, s.l) / 2 + (s.weit or 0) }) end
-- Kommt die Strecke a–b einer Station näher als luft?
local function anStation(a: Vector3, b: Vector3, luft: number): boolean
	local d = b - a
	local q = math.max(1e-6, d:Dot(d))
	for _, s in STATION do
		local k = math.clamp((s.o - a):Dot(d) / q, 0, 1)
		if (a + d * k - s.o).Magnitude < s.r + luft then return true end
	end
	return false
end
-- Welcher Teil der Funken eines Sterns flöge gegen Stationen? (Anteil am Rundumblick)
local function gegenStationen(o: Vector3, weit: number): number
	local n = 0
	for _, s in STATION do
		local d = (s.o - o).Magnitude
		if d < weit + s.r then n += math.min(1, s.r * s.r / (4 * d * d + 0.01)) end
	end
	return n
end
local function platz(zone: string, grad: number, r: number, hoch: number, weit: number)
	local o = HM.ort(grad, r)
	-- hängt dort der Parcours, rückt der Stern ein Stück zur Seite, und die Rakete steigt neben den Stationen auf
	local ort, wert = o + V(0, hoch, 0), math.huge
	for i = 0, 36 do
		local w, seite = i * 2.4, i * 0.45
		local c = o + V(math.cos(w) * seite, hoch, math.sin(w) * seite)
		local n = gegenStationen(c, weit) + i * 0.0005
		if n < wert - 0.01 then ort, wert = c, n end
		if wert < 0.03 then break end
	end
	local von = V(ort.X, 1, ort.Z)
	for i = 0, 40 do
		local c = V(ort.X + math.cos(i * 2.4) * i * 0.6, 1, ort.Z + math.sin(i * 2.4) * i * 0.6)
		if not anStation(c, ort, 1.5) then von = c break end
	end
	table.insert(F.PLAETZE, { ort = ort, weit = weit, von = von, zone = zone })
end
do
	local R, UNTER = HM.RADIUS, HM.AUGE_HOCH - 22 -- so viel Luft bleibt bis zum Rand des Auges und zur Kranbahn darin
	local NAH = UNTER * 0.72 -- tiefere Reihe: aus der Nähe noch im Bild, die Funken bleiben über den Köpfen
	local TIEF = UNTER * 0.58 -- kleine Sterne zwischen den Portalen, für alle, die die Kamera nach unten neigen
	for _, g in { 0, 90, -90 } do platz("mitte", g, HM.AUGE * 0.57, UNTER, 21) end
	platz("mitte", 180, R * 0.06, NAH, 24)
	platz("dach", 0, R * 0.45, UNTER, 15)
	platz("tief", 0, R * 0.6, TIEF, 14)
	platz("tief", 0, R * 0.38, TIEF, 14)
	platz("sued", 180, R * 0.62, UNTER - 9, 18)
	for _, s in { 1, -1 } do
		-- in der Mitte vor dem Koloss: von überall in der Halle zu sehen
		platz("mitte", s * 45, HM.AUGE * 0.57, UNTER, 21)
		platz("mitte", s * 135, HM.AUGE * 0.4, UNTER - 10, 20)
		platz("mitte", s * 72, R * 0.19, NAH, 23)
		platz("mitte", s * 27, R * 0.28, NAH, 21)
		platz("mitte", s * 108, R * 0.39, NAH, 24)
		platz("mitte", s * 124, R * 0.44, NAH, 24)
		-- über und zwischen den Portalen: vom Startplatz aus geradeaus
		platz("dach", s * 13, R * 0.57, UNTER - 10, 23)
		platz("dach", s * 24, R * 0.61, NAH, 23)
		platz("dach", s * 40, R * 0.48, NAH, 16)
		platz("dach", s * 45, R * 0.6, UNTER - 5, 18)
		platz("dach", s * 65, R * 0.65, UNTER - 5, 18)
		platz("tief", s * 40, R * 0.6, TIEF, 14)
		-- an den Seiten, neben und hinter dem Koloss, über den Geräten
		platz("seite", s * 85, R * 0.74, UNTER - 10, 23)
		platz("seite", s * 95, R * 0.76, UNTER - 10, 19)
		platz("sued", s * 125, R * 0.46, UNTER - 7, 16)
		platz("sued", s * 144, R * 0.53, NAH, 21)
		platz("sued", s * 130, R * 0.74, UNTER - 10, 16)
		platz("sued", s * 170, R * 0.78, UNTER - 10, 18)
		-- draußen vor der Fensterfront und über dem Auge
		for _, g in { 11, 32 } do platz("fenster", s * g, R + 34, HM.HOCH * 0.6, 24) end
		platz("oben", s * 90, HM.AUGE * 0.45, HM.AUGE_HOCH + 18, 21)
	end
end
-- Steht zwischen Auge und Stern etwas Großes? Gerechnet mit Koloss, Portalen, Wand und Dach (Lage aus Hallenmass): Die Zierteile der Halle trifft kein Strahl
local KOLOSS_R = HM.SOCKEL_R - 3
-- Ein Portal in zwei Kästen: breit mit Steinen und Armen, darüber der Bogen (halbe Breite, halbe Tiefe, Höhe)
local PORTAL: { { number } } = { { 15, 5, 21 }, { 11, 6, 31 } }
local TORE: { CFrame } = {}
for nr in HM.PORTALE do TORE[nr] = HM.portal(V(0, 0, 0), nr) end
-- Strecke a–b durch einen Kasten? Rechnet in den Maßen des Kastens, Achse für Achse (ohne Tabellen: Je Rakete läuft das ein paar tausend Mal)
local function achse(o: number, d: number, von: number, bis: number, a: number, b: number): (number, number)
	if math.abs(d) < 1e-6 then
		if o < a or o > b then return 1, 0 end
		return von, bis
	end
	local x, y = (a - o) / d, (b - o) / d
	return math.max(von, math.min(x, y)), math.min(bis, math.max(x, y))
end
local function durch(a: Vector3, d: Vector3, breit: number, tief: number, hoch: number): boolean
	local von, bis = achse(a.Z, d.Z, 0, 1, -tief, tief)
	if von >= bis then return false end
	von, bis = achse(a.X, d.X, von, bis, -breit, breit)
	if von >= bis then return false end
	von, bis = achse(a.Y, d.Y, von, bis, 0, hoch)
	return von < bis
end
local function verdeckt(a: Vector3, b: Vector3, zone: string): boolean
	local dx, dy, dz = b.X - a.X, b.Y - a.Y, b.Z - a.Z
	local q = dx * dx + dz * dz
	if q < 1 then return false end
	-- wer zwischen den Beinen des Kolosses steht, schaut hinaus
	local kx, kz = a.X - HM.KOLOSS.X, a.Z - HM.KOLOSS.Z
	if kx * kx + kz * kz > (KOLOSS_R + 1) ^ 2 then
		local t = math.clamp(-(kx * dx + kz * dz) / q, 0, 1)
		if (kx + dx * t) ^ 2 + (kz + dz * t) ^ 2 < KOLOSS_R * KOLOSS_R and a.Y + dy * t < HM.HOCH then return true end
	end
	for _, c in TORE do
		local x, d = c:PointToObjectSpace(a), c:VectorToObjectSpace(b - a)
		for _, m in PORTAL do if durch(x, d, m[1], m[2], m[3]) then return true end end
	end
	-- eine Station des Parcours genau davor (Kugeln sind größer als die flachen Stationen, darum enger gerechnet)
	local qq = q + dy * dy
	for _, s in STATION do
		local x, y, z = s.o.X - a.X, s.o.Y - a.Y, s.o.Z - a.Z
		local k = (x * dx + y * dy + z * dz) / qq
		if k > 0 and k < 1 then
			local r = s.r * 0.6
			if (x - dx * k) ^ 2 + (y - dy * k) ^ 2 + (z - dz * k) ^ 2 < r * r then return true end
		end
	end
	if zone == "fenster" then
		-- durch die Scheibe: Wo der Blick die Wand kreuzt, muss sie Fenster sein (unten Brüstung, oben Stirnwand)
		local ab = a.X * dx + a.Z * dz
		local t = (-ab + math.sqrt(math.max(0, ab * ab - q * (a.X * a.X + a.Z * a.Z - HM.RADIUS * HM.RADIUS)))) / q
		local y, grad = a.Y + dy * t, HM.richtung(a.X + dx * t, a.Z + dz * t)
		if y > HM.HOCH - 20 or y < 6 or math.abs((grad + 180) % 360 - 180) > HM.FENSTER then return true end
	elseif zone == "oben" then
		local t = (HM.AUGE_HOCH - 4 - a.Y) / dy
		if (Vector2.new(a.X + dx * t, a.Z + dz * t)).Magnitude > HM.AUGE - 4 then return true end
	end
	return false
end
-- So viel eines Sterns (0 bis 1) sieht man: Mitte, links, rechts, oben und unten einzeln gerechnet. bild = Lage der Kamera von der Hallenmitte aus,
-- hoch und breit = Tangens des halben Bildwinkels; imBild = nur zählen, was der Zuschauer sieht, ohne sich zu drehen
local FUENF = { V(0, 0, 0), V(0.75, 0, 0), V(-0.75, 0, 0), V(0, 0.75, 0), V(0, -0.75, 0) }
function F.sicht(p: Platz, bild: CFrame, hoch: number, breit: number, imBild: boolean): number
	local n = 0
	for _, f in FUENF do
		local o = bild:PointToObjectSpace(p.ort) + f * p.weit
		if imBild and (o.Z > -1 or math.abs(o.X / o.Z) > breit or math.abs(o.Y / o.Z) > hoch * 0.92) then continue end -- eine Mitte genau am oberen Rand wäre ein halber Stern
		if not verdeckt(bild.Position, bild:PointToWorldSpace(o), p.zone) then n += 0.2 end
	end
	return n
end
-- Kann die erste Rakete hier aufsteigen (o = Ort von der Hallenmitte aus)? Nur unter dem offenen Auge: Unter dem Dach hängen Lampen und Bildschirme,
-- und die trifft kein Strahl (CanQuery ist dort aus)
function F.freiNachOben(o: Vector3): boolean
	if Vector2.new(o.X, o.Z).Magnitude > HM.AUGE - 6 or (o - HM.KOLOSS).Magnitude < HM.SOCKEL_R + 3 then return false end
	for _, c in TORE do
		local x = c:PointToObjectSpace(o)
		if math.abs(x.X) < PORTAL[1][1] + 2 and math.abs(x.Z) < PORTAL[2][2] + 4 then return false end
	end
	if anStation(o + V(0, 3, 0), V(o.X, HM.AUGE_HOCH - 28, o.Z), 2) then return false end
	return true
end
-- Wer selbst zündet, steht oft an einem Gerät und schaut auf eine Wand. kopf = Ort seines Kopfs von der Hallenmitte aus, bild = Lage der Kamera:
-- die Richtung mit den meisten freien Plätzen im Bild, leicht nach oben. nil = Er sieht schon GENUG Plätze, die Kamera bleibt, wie sie ist
local GENUG = 8
function F.blick(kopf: Vector3, bild: CFrame, hoch: number, breit: number): Vector3?
	local frei: { Vector3 }, jetzt = {}, 0
	local function drin(o: Vector3): boolean return o.Z < -1 and math.abs(o.X / o.Z) < breit * 0.9 and math.abs(o.Y / o.Z) < hoch * 0.8 end
	for _, p in F.PLAETZE do
		if not verdeckt(kopf, p.ort, p.zone) then table.insert(frei, p.ort) end
		if F.sicht(p, bild, hoch, breit, true) > 0.5 then jetzt += 1 end
	end
	if jetzt >= GENUG then return nil end
	local best, wert = nil :: Vector3?, -9
	for i = 0, 23 do
		local d = (HM.ort(i * 15, 1) + V(0, 0.12, 0)).Unit
		local c, n = CFrame.lookAt(kopf, kopf + d), 0
		for _, o in frei do if drin(c:PointToObjectSpace(o)) then n += 1 end end
		-- bei fast gleich vielen: eher zur Hallenmitte (am Gerät stünde sonst dessen Wange im Bild), dann die kleinere Drehung
		local w = n - 4 * d:Dot(kopf) / HM.RADIUS + 0.5 * d:Dot(bild.LookVector)
		if w > wert then best, wert = d, w end
	end
	return best
end
-- Bester Platz für einen Schuss: gut zu sehen und nicht dort, wo es gerade geknallt hat. zuletzt = Nummern der letzten Plätze (der jüngste vorn);
-- von = die Rakete steigt hier auf statt unter ihrem Platz: Dann muss auch der Weg dorthin frei sein und in der Halle bleiben
function F.waehlen(s: Schuss, bild: CFrame?, hoch: number, breit: number, zuletzt: { number }, von: Vector3?): number
	local best, wert = 1, math.huge
	for i, p in F.PLAETZE do
		-- ein fester, nach dem Schuss verschiedener Zufall: Alle guten Plätze kommen dran
		local w = 22 * ((s.los * 97 + i * 0.618) % 1)
		if s.mitte and p.zone == "mitte" then w -= 25 end
		if p.zone == "tief" then w += 60 end -- klein und unten: nur, wenn oben nichts zu sehen ist
		local da = table.find(zuletzt, i)
		if da then w += 70 / da end
		if bild then
			-- lieber nah und groß als ein ferner Punkt
			local gross = math.min(1, p.weit / math.max(1, (p.ort - bild.Position).Magnitude) / 0.3)
			w += 200 * (1 - F.sicht(p, bild, hoch, breit, s.blick) * (0.6 + 0.4 * gross))
		end
		if von and (p.zone == "fenster" or p.zone == "oben" or p.zone == "seite" or verdeckt(V(von.X, p.ort.Y - 6, von.Z), p.ort, p.zone) or anStation(von, p.ort, 1.5)) then w += 1000 end
		if w < wert then best, wert = i, w end
	end
	return best
end

-- Ablauf eines Feuerwerks. Fester Zufall aus saat: Bei allen platzen dieselben Sterne zur selben Zeit; den Ort wählt jeder Rechner für seinen Zuschauer
function F.plan(saat: number): { Schuss }
	local n = saat % 997
	local function r(): number
		n += 1
		local x = math.sin(n * 127.1) * 43758.5453
		return x - math.floor(x)
	end
	local l: { Schuss } = {}
	local function schuss(t: number, form: string, a: Color3, b: Color3, gross: number, mitte: boolean?)
		table.insert(l, { t = t, form = form, a = a, b = b, gross = gross, steigt = 0.9, blick = #l % 3 ~= 2 or mitte == true, mitte = mitte == true, los = r() })
	end
	schuss(1, "doppel", GOLD, ROT, 1.3, true) -- die erste, vom Spieler aus
	local FARBEN = { { BLAU, WEISS }, { ROT, GOLD }, { GRUEN, WEISS }, { LILA, BLAU }, { GOLD, ROT }, { WEISS, LILA } }
	local FORMEN = { "kugel", "ring", "doppel", "kugel", "weide", "doppel" }
	-- drei Salven, jede etwas dichter
	local wo = 0
	for salve, zeiten in { { 2.3, 2.75, 3.2 }, { 4.1, 4.45, 4.8, 5.15 }, { 5.9, 6.2, 6.5, 6.8 } } do
		for _, t in zeiten do
			wo += 1
			local f = FARBEN[(wo + salve) % #FARBEN + 1]
			schuss(t, FORMEN[wo % #FORMEN + 1], f[1], f[2], 1.3 + 0.3 * r())
		end
	end
	-- Finale: Weiden aus Gold, dazwischen rote Kugeln, zuletzt in der Mitte der größte Stern
	for i = 1, 5 do schuss(7.3 + i * 0.18, if i % 2 == 0 then "kugel" else "weide", if i % 2 == 0 then ROT else GOLD, GOLD, 1.5) end
	schuss(8.5, "doppel", GOLD, WEISS, 1.7, true)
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
	p.CFrame = CFrame.new(HM.MITTE + V(0, HM.HOCH, 0))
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
		e.LightEmission, e.Brightness = 0.75, 2.2 -- hell, aber nicht nur Licht: Vor heller Wand und Tageshimmel bliebe von reinem Licht kaum Farbe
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
	local tempo = weite * bremse * 0.75 -- Drag = so viele Halbierungen je Sekunde: Damit kommen die Funken genau „weite“ Studs weit
	e.Drag = bremse
	e.Speed = NumberRange.new(tempo * (if weide then 0.55 else 0.92), tempo)
	e.Acceleration = V(0, if weide then -13 else -7, 0)
	e.Lifetime = if weide then NumberRange.new(1.7, 2.3) else NumberRange.new(1.2, 1.8)
	-- große Sterne haben große Funken (die Zahl bleibt): Sonst zerfiele einer in der weiten Halle zu Pünktchen
	local dick = math.clamp(weite / 15, 0.8, 1.6)
	e.Size = folge(4.4 * dick, 3.4 * dick, 2 * dick, 0)
	e.Transparency = folge(0, 0, 0.25, 1)
	e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, farbe:Lerp(WEISS, 0.55)), ColorSequenceKeypoint.new(0.25, farbe), ColorSequenceKeypoint.new(1, farbe:Lerp(rgb(90, 30, 20), 0.5)) })
end

-- ---------- Ablauf ----------
type Lauf = {
	ab: number, plan: { Schuss }, start: Vector3?, los: { [number]: boolean }, platzt: { [number]: boolean },
	sternNr: number, schein: number, prasselt: { { t: number, nr: number, x: Stern, zahl: number } }, geprueft: number, da: number,
	wo: { [number]: Platz }, zuletzt: { number },
}
local lauf: Lauf? = nil
F.gezeigt = 0 -- wie viele Feuerwerke liefen hier schon (für die Prüfungen)
F.melden = nil :: ((string, boolean?) -> ())? -- Gui.meldung, sagt den anderen, von wem es kommt
F.eigenes = nil :: (() -> ())? -- es ist das eigene: das Menü geht zu (Main.client.luau), dann schaut die Kamera hin
function F.laeuft(): boolean return lauf ~= nil end

function F.aus()
	lauf = nil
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

-- Tangens des halben Bildwinkels, hoch und breit
local function winkel(cam: Camera): (number, number)
	local g, hoch = cam.ViewportSize, math.tan(math.rad(cam.FieldOfView / 2))
	return hoch, hoch * (if g.Y > 0 then g.X / g.Y else 16 / 9)
end
-- Die Kamera einmal dorthin drehen, wo das eigene Feuerwerk zu sehen ist. Danach schaut der Spieler, wohin er will (die Kamera von Roblox macht von dort weiter)
local function hinsehen(w: BasePart)
	local cam = workspace.CurrentCamera
	if not cam or cam.CameraType == Enum.CameraType.Scriptable then return end
	local kopf = w.Position + V(0, 2, 0)
	local hoch, breit = winkel(cam)
	local d = F.blick(kopf - HM.MITTE, cam.CFrame - HM.MITTE, hoch, breit)
	if not d then return end
	local ort = kopf - d * math.min(HM.BLICK_WEIT, (cam.CFrame.Position - kopf).Magnitude)
	cam.CFrame = CFrame.lookAt(ort, ort + d)
end

-- Der Platz für diesen Schuss, nach dem, was der Zuschauer jetzt sieht (wer sich umdreht, bekommt die nächsten Sterne dort)
local function platzFuer(l: Lauf, s: Schuss, nr: number): Platz
	local cam = workspace.CurrentCamera
	local hoch, breit = 0.7, 1.2
	if cam then hoch, breit = winkel(cam) end
	local wo = F.waehlen(s, if cam then cam.CFrame - HM.MITTE else nil, hoch, breit, l.zuletzt, if nr == 1 and l.start then l.start - HM.MITTE else nil)
	table.insert(l.zuletzt, 1, wo)
	l.zuletzt[6] = nil
	return F.PLAETZE[wo]
end

-- Ein Feuerwerk beginnen. u = UserId des Spielers, der es gezündet hat. false = nicht hier (Match) oder es läuft schon eines
function F.los(u: any): boolean
	local hier, ohneFigur = GestenLeiste.inLobby()
	if lauf or not (hier or ohneFigur) then return false end
	local sp = if type(u) == "number" then Players:GetPlayerByUserId(u) else nil
	local figur = sp and sp.Character
	local w = figur and figur.PrimaryPart
	local start: Vector3? = nil -- nil = die erste steigt wie alle anderen unter ihrem Platz auf
	if w and F.freiNachOben(w.Position - HM.MITTE) then start = w.Position + V(0, 3, 0) end
	task.spawn(Ton.nameVorladen, F.TOENE)
	F.gezeigt += 1
	if sp and sp ~= Players.LocalPlayer and F.melden then F.melden(sp.DisplayName .. " zündet ein Feuerwerk!", true) end
	if sp and sp == Players.LocalPlayer then
		if F.eigenes then F.eigenes() end
		if w and hier then hinsehen(w) end
	end
	lauf = { ab = os.clock(), plan = F.plan(if type(u) == "number" then u else 1), start = start, los = {}, platzt = {}, sternNr = 0, schein = -9, prasselt = {}, geprueft = 0, da = 0, wo = {}, zuletzt = {} }
	return true
end

local function platzen(l: Lauf, nr: number, s: Schuss, p: Platz, t: number)
	l.sternNr = l.sternNr % F.STERNE + 1
	local x = stern(l.sternNr)
	local ort = HM.MITTE + p.ort
	-- Ringe öffnen sich schräg zum Zuschauer: Von der Seite sähe man nur einen Strich
	local cam = workspace.CurrentCamera
	local auge = if cam then cam.CFrame.Position else ort + V(0, 0, 1)
	x.p.CFrame = (if (auge - ort).Magnitude > 1 then CFrame.lookAt(ort, auge) else CFrame.new(ort)) * CFrame.Angles(0, 0, s.t * 3) * SCHRAEG
	x.um.CFrame = CFrame.new(ort + V(0, -3, 0)) -- glitzert dort, wo die Funken bald sind
	local weite = math.min(p.weit, 16 * s.gross)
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
	-- Beginnt das Match, ist es sofort vorbei. Fehlt nur die eigene Figur, läuft es weiter: Beim Umziehen stellt der Server eine neue hin
	if t - l.geprueft >= 0.2 then
		l.geprueft = t
		local hier, ohneFigur = GestenLeiste.inLobby()
		if hier then l.da = t elseif not ohneFigur or t - l.da > F.LUECKE then return F.aus() end
	end
	for i, s in l.plan do
		if l.platzt[i] then continue end
		local u = 1 + (t - s.t) / s.steigt -- 0 Start, 1 platzt
		if u < 0 then continue end
		local x = rakete((i - 1) % F.RAKETEN + 1)
		if u < 1 then
			if not l.los[i] then
				l.los[i] = true
				l.wo[i] = platzFuer(l, s, i)
				x.p.Transparency = 0
				x.schweif.Rate = if Leistung.stufe >= 3 then 60 elseif Leistung.stufe == 2 then 34 else 16
				x.schweif.Enabled = true
				Ton.ton("fw_steigen", 0.95 + 0.1 * math.sin(i * 5), 0.35, if i == 1 and l.start then l.start else HM.MITTE + l.wo[i].von:Lerp(l.wo[i].ort, 0.5), 330)
			end
			local wo = l.wo[i]
			local start = if i == 1 then l.start else nil
			local von, nach, w = start or HM.MITTE + wo.von, HM.MITTE + wo.ort, math.sin(u * math.pi / 2)
			local hier = von:Lerp(nach, w)
			-- die erste kommt vom Spieler und steigt im Bogen: erst hinauf, dann hinüber, damit sie nicht durch ein Portal fliegt
			if start then hier = von:Lerp(V(von.X, nach.Y, von.Z), w):Lerp(V(von.X, nach.Y, von.Z):Lerp(nach, w), w) end
			x.p.CFrame = CFrame.new(hier + V(math.sin(u * 9 + i) * 0.5, 0, math.cos(u * 8 + i) * 0.5))
		else
			l.platzt[i] = true
			x.p.Transparency = 1
			x.schweif.Enabled = false
			x.schweif.Rate = 0
			if u < 1.6 then platzen(l, i, s, l.wo[i] or platzFuer(l, s, i), t) end -- nach einem langen Hänger nicht alles auf einmal nachholen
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

function F.start(melden: ((string, boolean?) -> ())?, eigenes: (() -> ())?)
	F.melden, F.eigenes = melden, eigenes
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
