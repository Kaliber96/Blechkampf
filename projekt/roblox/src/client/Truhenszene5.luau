--!strict
-- Besondere Filmteile der MYTHISCHEN Truhe (Stufe 5, Drachentruhe). Alles, was hier nicht steht, macht der gemeinsame Film (Truhenfilm.luau).
-- Kammer: eine Drachenhöhle mit Glutspalten im Boden, Felszacken und riesigen Rippen. Spannung: Der Drache schläft und atmet Rauch, zuckt, macht ein Auge
-- auf und sieht sich um, dann das zweite, knurrt und zerrt am Siegel. Das Siegel springt ab, er reißt das Maul auf (Hörner und Augen bleiben daneben zu sehen, die Zähne klappen herunter), Feuer bricht heraus. Wenn der Fund
-- davonfliegt, schnappt er nach ihm und zerfällt zu Glut.
-- Zahlen und Farben: Truhen.luau, Eintrag „mythisch“ (dort „eigen“); was hier stehen darf, erklärt Truhenhilfe.luau („Szene“).
local RS = game:GetService("ReplicatedStorage")
local Truhen = require(RS.Shared.Truhen)
local Truhenbau = require(RS.Shared.Truhenbau)
local H = require(script.Parent.Truhenhilfe)
type Lauf = H.Lauf

local V, CF, W = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, clamp, PI = math.sin, math.cos, math.clamp, math.pi
local WEISS, SCHWARZ = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local NEON, GLATT, FELS = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Slate
local WALZE, KEIL, HALB = Enum.PartType.Cylinder, Enum.PartType.Wedge, Enum.PartType.CornerWedge
local LIEGT, ACHSE_Z = W(0, 0, PI / 2), W(0, PI / 2, 0)
local GLITZER, FLAMME, RAUCH = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/fire_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local WAND_R, WAND_H, BODEN = 17, 17, -0.6 -- Maße der gemeinsamen Kammer (Münzen und Kamera rechnen damit)

local S: H.Szene = {}

-- Felszacke: nur die zwei Seiten, die zur Kamera zeigen; Spitze nach +y
local function zacke(f: Folder, c: CFrame, hoch: number, dick: number, farbe: Color3)
	for i = 0, 1 do H.teil(f, "Zacke", V(dick / 2, hoch, dick / 2), c * W(0, i * PI / 2, 0) * CF(-dick / 4, hoch / 2, dick / 4), farbe:Lerp(SCHWARZ, 0.3 * i), FELS, HALB) end
end

function S.raum(b: Lauf)
	local f, st, stufe = b.ordner :: Folder, b.st, b.stufe
	local C = st.farben
	local teil = H.teil
	local fels, glut = C.wand, C.licht:Lerp(C.tief, 0.45)
	teil(f, "Boden", V(1, 2 * WAND_R + 3, 2 * WAND_R + 3), CF(0, BODEN - 0.5, 0) * LIEGT, C.boden, FELS, WALZE)
	teil(f, "Decke", V(1, 2 * WAND_R + 3, 2 * WAND_R + 3), CF(0, WAND_H, 0) * LIEGT, fels:Lerp(SCHWARZ, 0.55), GLATT, WALZE).CastShadow = true
	-- Felswände: jede steht ein wenig anders (hinter der Kamera keine)
	for i = 2, 6 do teil(f, "Wand", V(15.4, WAND_H + 2, 1.4), W(0, i * PI / 4, 0) * CF(0, WAND_H / 2 - 0.5, WAND_R + 0.9) * W(0, 0.09 * (if i % 2 == 0 then 1 else -1), 0), fels:Lerp(SCHWARZ, 0.12 * (i % 3)), FELS).CastShadow = true end
	-- Glutsee rund um das Podest. Die Felsschollen liegen zu zweit an einem Riss: Ihre Kanten dort sind fast gleichlaufend, darum glüht nur ein schmaler
	-- Spalt, der nach außen etwas breiter wird. Zum nächsten Paar schieben sie sich übereinander (die eine liegt etwas höher)
	teil(f, "Glutsee", V(0.06, 21, 21), CF(0, BODEN + 0.02, 0) * LIEGT, glut, NEON, WALZE)
	local risse = ({ 3, 4, 5 })[stufe]
	local halb = PI / risse -- Winkel von einem Riss bis zur Mitte zum nächsten
	local breit, innen = 10.6 * sin(halb), 6 * cos(halb)
	for i = 1, risse do
		for _, s in { -1, 1 } do
			local mitte = CF(s * (breit / 2 + 0.05), BODEN + (if s > 0 then 0.1 else 0.06), (innen + 10.8) / 2)
			teil(f, "Scholle", V(breit, 0.16, 10.8 - innen), W(0, 2 * halb * i + 0.24, 0) * CF(0, 0, 6) * W(0, s * 0.045, 0) * CF(0, 0, -6) * mitte, C.boden:Lerp(SCHWARZ, 0.15 * ((i + (if s > 0 then 1 else 0)) % 3)), FELS)
		end
	end
	-- Podest: eine Steinplatte auf glühendem Rand
	teil(f, "Stufe", V(0.3, 13, 13), CF(0, BODEN + 0.15, 0) * LIEGT, C.boden:Lerp(WEISS, 0.05), FELS, WALZE)
	teil(f, "Ring", V(0.12, 9.9, 9.9), CF(0, -0.22, 0) * LIEGT, C.licht, NEON, WALZE)
	teil(f, "Podest", V(0.3, 9.6, 9.6), CF(0, -0.15, 0) * LIEGT, C.stein, FELS, WALZE)
	if stufe >= 2 then
		-- drei tiefe Krallenspuren quer über die Platte, darin glüht es
		for i = -1, 1 do teil(f, "Kralle", V(7.6 - 1.2 * math.abs(i), 0.02, 0.2), CF(i * 0.3, 0.004, i * 1.25) * W(0, 0.5, 0), glut, NEON) end
	end
	-- Lichtkranz an der Rückwand: nimmt im Film die Farbe der Seltenheit an
	b.halo = teil(f, "Kranz", V(0.3, 12.4, 12.4), CF(0, 5.4, -14.5) * ACHSE_Z, C.tief, NEON, WALZE)
	teil(f, "Kranzscheibe", V(0.36, 11.7, 11.7), CF(0, 5.4, -14.4) * ACHSE_Z, fels:Lerp(SCHWARZ, 0.35), GLATT, WALZE)
	-- Rippen eines uralten Drachen: Knochenbögen links und rechts
	local HORN, HORN2 = C.horn2:Lerp(fels, 0.45), C.horn2:Lerp(fels, 0.62)
	for k, z in if stufe >= 3 then { -10.6, -6.2 } elseif stufe >= 2 then { -9.4 } else {} do
		for _, s in { -1, 1 } do
			local c = CF(s * (8.8 + 0.6 * k), BODEN - 0.2, z) * W(0, 0, -s * 0.34)
			for i = 1, 4 do
				local lang, dick = 3.0, 1.1 - 0.2 * i
				teil(f, "Rippe", V(lang * 1.1, dick, dick), c * CF(0, lang / 2, 0) * LIEGT, if i % 2 == 0 then HORN2 else HORN, GLATT, WALZE)
				c = c * CF(0, lang, 0) * W(0, 0, s * 0.38)
			end
		end
	end
	-- Felszacken am Boden und an der Decke
	for i, x in { { -8.2, -3.4, 2.6, 1.7 }, { 8.6, -4.2, 3.3, 1.9 }, { -5.9, -9.6, 3.9, 2.0 }, { 6.6, -9.2, 2.8, 1.8 } } do
		if stufe < 2 and i > 2 then break end
		zacke(f, CF(x[1], BODEN, x[2]) * W(0.08 * (i % 2), PI / 4 + 0.3 * (i % 3 - 1), -0.1 * math.sign(x[1])), x[3], x[4], fels:Lerp(WEISS, 0.07))
	end
	if stufe >= 3 then
		zacke(f, CF(-4.6, WAND_H - 0.4, -8.8) * W(PI, -PI * 0.75, 0), 5.2, 1.9, fels:Lerp(WEISS, 0.04))
	end
end

function S.kammer(b: Lauf)
	local st, stufe, C = b.st, b.stufe, b.st.farben
	local n = st.teilchen
	for _, s in { -1, 1 } do
		H.emitter(b, "atem" .. (s + 1), H.anker(b, "Nuester", V(0.15, 0.15, 0.1), CF(s * 0.62, 2.6, 2.35) * W(PI / 2 + 0.25, 0, -s * 0.35)), RAUCH, Color3.fromRGB(150, 112, 108), { Size = H.kurve(0, 0.25, 1, 1.5), Transparency = H.kurve(0, 0.5, 0.5, 0.75, 1, 1), Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(2.2, 3.6),
			SpreadAngle = Vector2.new(10, 10), Drag = 2, Acceleration = V(0, 1.6, 0), LightEmission = 0.25, LightInfluence = 0.6, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60) })
	end
	local feuer = H.emitter(b, "feuer", H.anker(b, "Rachen", V(2.4, 0.2, 1.6), CF(0, 2.1, 0.3) * W(0.16, 0, 0)), FLAMME, C.licht, { Size = H.kurve(0, 0.9, 0.35, 2.3, 1, 0.4), Transparency = H.kurve(0, 0.15, 0.6, 0.45, 1, 1), Lifetime = NumberRange.new(0.45, 0.85), Speed = NumberRange.new(8, 15),
		SpreadAngle = Vector2.new(20, 20), Drag = 1.6, Rotation = NumberRange.new(-30, 30), RotSpeed = NumberRange.new(-80, 80) })
	feuer.Color = ColorSequence.new(C.hell, C.licht)
	local glut = H.emitter(b, "glutregen", H.anker(b, "Spalten", V(18, 0.1, 12), CF(0, BODEN + 0.2, -2.5)), GLITZER, C.hell, { Size = H.kurve(0, 0.28, 0.7, 0.2, 1, 0), Lifetime = NumberRange.new(1.6, 2.8), Speed = NumberRange.new(1.4, 3.2), SpreadAngle = Vector2.new(16, 16), Acceleration = V(0.3, 0.5, 0) })
	glut.Color = ColorSequence.new(C.hell, C.licht)
	glut.Rate, glut.Enabled = n.glutregen[stufe], n.glutregen[stufe] > 0
	local asche = H.emitter(b, "asche", H.anker(b, "Asche", V(4.2, 2.8, 3.4), CF(0, 1.7, 0.2)), GLITZER, C.licht, { Size = H.kurve(0, 0.36, 1, 0), Lifetime = NumberRange.new(0.6, 1.3), Speed = NumberRange.new(0.6, 2.4), SpreadAngle = Vector2.new(60, 60), Acceleration = V(0, 5, 0), Drag = 0.6 })
	asche.Color = ColorSequence.new(C.hell, C.licht)
end

-- ---------- Wann geschieht was? ----------
local function ruck(b: Lauf, i: number): number return b.ab.spannung + b.st.rucke[i].ab * b.sek.spannung end
local function auge(b: Lauf, i: number): number
	local e = b.st.eigen :: any
	return b.ab.spannung + (if i == 1 then e.auge1 else e.auge2) * b.sek.spannung
end
-- Atem des Schlafenden: 0 = ausgeatmet, 1 = eingeatmet; wacht er auf, wird er flach
local function atem(b: Lauf, t: number): number
	local e = b.st.eigen :: any
	return (0.5 - 0.5 * cos((t - b.sek.ankunft) * 2 * PI / e.atemzug)) * H.weich((t - b.sek.ankunft * 0.8) / 0.3) * (1 - 0.8 * H.weich((t - auge(b, 1)) / 0.3))
end
-- Wie weit ist ein Auge offen? 0 = zu, 1 = auf. Das erste (rechts im Bild) blinzelt erst und geht dann ganz auf
local function offen(b: Lauf, t: number, i: number): number
	local s = t - auge(b, i)
	if i == 1 then return 0.45 * H.aus(s / 0.18) + 0.55 * H.weich((s - 0.34) / 0.2) end
	return H.aus(s / 0.16)
end

-- Offenes Maul (auf = 0 zu, 1 ganz offen): Der Oberkopf kippt nach hinten, dort sähe niemand mehr seine Hörner. Darum richten sie sich dabei wieder auf und
-- spreizen sich links und rechts neben das Maul, die Augen spähen über seinen Rand; die oberen Zähne klappen nach unten vor den Gaumen
local KIEFER = CF(Truhenbau.form("mythisch").scharnier)
local AUGE = V(1.3, 2.74, 1.36) -- Mitte der Augen
local HORN, ZAHN_V, ZAHN_S = V(1.12, 2.98, -0.35), V(0, 2.0, 2.18), V(0, 2.0, 1.36) -- Fuß der Hörner, Drehachsen der Zähne (wie in Truhenform5)
local function maul(b: Lauf, auf: number, eigen: { [string]: CFrame })
	local e = b.st.eigen :: any
	local kopf = KIEFER * W(-auf * math.rad(b.st.deckel.winkel), 0, 0) * KIEFER:Inverse()
	local k = H.weich((auf - 0.15) / 0.75)
	for _, s in { -1, 1 } do
		local fuss = V(s * HORN.X, HORN.Y, HORN.Z)
		local dreh = kopf.Rotation:Lerp(W(0, 0, -s * 0.1), k)
		eigen[if s < 0 then "hornL" else "hornR"] = kopf:Inverse() * CF(kopf * fuss + V(s * e.hornWeit, e.hornHoch, 0) * k) * dreh * CF(-fuss)
	end
	for _, s in { -1, 1 } do
		local seite = if s < 0 then "L" else "R"
		local mitte = V(s * AUGE.X, AUGE.Y, AUGE.Z)
		local auge = kopf:Inverse() * CF(kopf * mitte + V(s * e.augeWeit, e.augeHoch, 0) * k) * kopf.Rotation:Lerp(CF(), k) * CF(-mitte)
		for _, name in { "auge", "braue", "pupille", "lid" } do eigen[name .. seite] = auge * (eigen[name .. seite] or CF()) end
	end
	eigen.zahnV = CF(ZAHN_V) * W(e.zahnKlapp * k, 0, 0) * CF(-ZAHN_V)
	eigen.zahnS = CF(ZAHN_S) * W(e.zahnKlapp * k, 0, 0) * CF(-ZAHN_S)
end

-- Zunge: schnellt mit dem Feuer heraus und züngelt, solange das Maul offen ist (auf = 1); schnappt er zu, ist sie rechtzeitig wieder drin
local function zunge(b: Lauf, t: number, auf: number): CFrame
	local z = t - b.ab.enthuellung
	local raus = H.feder(z - 0.35, 9, 0.5) * clamp(auf, 0, 1)
	return CF(0.1 * sin(z * 3.1) * raus, -0.04 * raus, 0.42 * raus) * CF(0, 1.9, 0.6) * W(0.1 * raus + 0.05 * sin(z * 5.3) * raus, 0.07 * sin(z * 2.3) * raus, 0) * CF(0, -1.9, -0.6)
end
local ZU = 0.16 -- Sekunden, bis das Maul zugeschnappt ist

function S.planen(b: Lauf, am: (number, () -> ()) -> ())
	local ab, sek, st = b.ab, b.sek, b.st
	local e, n = st.eigen :: any, st.teilchen
	local function schnauben(mal: number)
		for _, s in { 0, 2 } do
			local q = b.spruehen["atem" .. s]
			if q and n.atem[b.stufe] > 0 then q:Emit(math.floor(n.atem[b.stufe] * mal + 0.5)) end
		end
	end
	-- Atemzüge, bis das erste Auge aufgeht: Rauch, wenn er ausatmet
	local t = sek.ankunft + e.atemzug * 0.5
	while t < auge(b, 1) do
		am(t, function()
			H.klang(b, "atem")
			schnauben(1)
		end)
		t += e.atemzug
	end
	am(auge(b, 1), function() H.klang(b, "auge") end)
	am(auge(b, 2), function() H.klang(b, "auge", 1.2, 0.8) end)
	am(ruck(b, #st.rucke), function()
		H.klang(b, "knurren")
		schnauben(3)
	end)
	am(ab.enthuellung, function()
		H.spruehen(b, "feuer")
		local q = b.spruehen.feuer
		if q then q.Rate, q.Enabled = n.flammen[b.stufe], n.flammen[b.stufe] > 0 end
	end)
	am(ab.enthuellung + e.feuerSek, function()
		local q = b.spruehen.feuer
		if q then q.Rate, q.Enabled = 0, false end
	end)
	-- Abschluss: Der Oberkopf wurde nach dem Öffnen zum größten Teil weggenommen (Truhe.entlasten). Zum Zuschnappen kommt ein frischer, ganzer Kopf. Auch er hat
	-- Gaumen, Zunge und Gold: Sie bleiben zu sehen, bis das Maul zu ist
	am(ab.abschluss + e.schnapp * sek.abschluss, function()
		local alt = b.truhe
		if not alt then return end
		local neu = Truhenbau.bauen(st.modell, { fein = math.min(2, b.stufe), vorn = true, innen = true })
		-- Siegel und Spangen liegen längst am Boden, die kreisenden Platten sind verglüht: Hier zählt nur der Kopf. Am Körper und an den Augen fehlt weiter,
		-- was schon seit dem Öffnen fehlt; so bleibt es auch mit dem Gold im Maul bei höchstens 350 Teilen
		for _, s in neu.stuecke do
			local g = s.gruppe
			s.aussen = g == "s" or g == "l" or g == "r" or string.sub(g, 1, 7) == "platten" or (s.aussen and (g == "k" or string.sub(g, 1, 3) == "lid"))
		end
		neu.entlasten()
		local eigen = { zunge = zunge(b, b.t, 1) }
		maul(b, 1, eigen)
		neu.stell(CF(Truhen.ORT), { auf = 1, eigen = eigen })
		neu.leuchten(math.max(0.85, b.glutAlt), b.farbe, 0.85) -- so hell und in derselben Farbe wie der alte
		neu.modell.Parent = b.ordner
		b.truhe = neu
		alt.modell:Destroy()
		b.eigen.kopf = neu
		H.klang(b, "schnapp")
	end)
	-- Das Maul ist zu: Was darin liegt, sieht niemand mehr. Weg damit, bevor er zu Glut zerfällt
	am(ab.abschluss + e.schnapp * sek.abschluss + ZU + 0.02, function()
		local kopf = b.eigen.kopf :: Truhenbau.Truhe?
		if not kopf then return end
		for _, s in kopf.stuecke do s.aussen = s.gruppe == "schatz" or s.gruppe == "gaumen" or s.gruppe == "zunge" end
		kopf.entlasten()
		kopf.leuchten(1, b.farbe, 0)
	end)
	am(ab.abschluss + (e.schnapp + 0.1) * sek.abschluss, function()
		b.beben = math.max(b.beben, 0.8)
		H.spruehen(b, "staub", 0.7)
		H.spruehen(b, "ruckfunken", 1.5)
	end)
	am(ab.abschluss + e.glut * sek.abschluss, function()
		H.klang(b, "asche")
		H.spruehen(b, "asche", 0.6)
	end)
	am(ab.abschluss + (e.glut + 0.16) * sek.abschluss, function() H.spruehen(b, "asche", 0.4) end)
end

-- Augen: Ort der Lider und Pupillen, aus den gebauten Teilen gelesen
local function augen(b: Lauf): any
	local a = b.eigen.augen
	if a then return a end
	a = {}
	for _, s in (b.truhe :: Truhenbau.Truhe).stuecke do
		if s.gruppe == "augeL" or s.gruppe == "augeR" or s.gruppe == "lidL" or s.gruppe == "lidR" then a[s.gruppe] = a[s.gruppe] or s.ort end
	end
	b.eigen.augen = a
	return a
end

function S.lage(b: Lauf, t: number, c: CFrame, lage: Truhenbau.Lage): (CFrame, Truhenbau.Lage)
	local e, ab = b.st.eigen :: any, b.ab
	local eigen: { [string]: CFrame } = {}
	-- Atmen: Der Kopf hebt und senkt sich, das Maul öffnet sich einen Hauch
	local h = atem(b, t)
	if t < ab.schloss then lage.auf = math.max(lage.auf or 0, 0.018 * h) end
	c = c * CF(0, 0, -1.3) * W(-0.022 * h, 0, 0) * CF(0, 0, 1.3)
	-- Knurren und Zerren am Siegel: ein feines, schnelles Beben
	local k = t - ruck(b, #b.st.rucke)
	if k > 0 and t < ab.oeffnen then
		local m = H.weich(k / 0.15)
		if not b.ruhig then c = c * CF(0.022 * m * sin(t * 71), 0, 0) * W(0, 0.006 * m * sin(t * 57), 0) end
		lage.auf = math.max(lage.auf or 0, (0.035 + 0.02 * sin(t * 38)) * m)
	end
	-- Lider und Pupillen
	if t < ab.enthuellung + 0.15 then
		local a = augen(b)
		for i, seite in { "R", "L" } do
			local mitte, lid = a["auge" .. seite], a["lid" .. seite]
			if not mitte or not lid then continue end
			local auf = offen(b, t, i)
			local weg = (mitte:Inverse() * lid).Position
			eigen["lid" .. seite] = mitte * CF(V(0, 0, 0.03):Lerp(weg, auf)) * W(0, 0, 0) * lid.Rotation:Inverse() * CF(-lid.Position)
			-- der Blick: erst zur Seite, dann zur anderen, dann starr auf den Spieler
			local s = t - auge(b, 1) - 0.5
			local x = -0.17 * H.weich(s / 0.14) + 0.32 * H.weich((s - 0.3) / 0.16) - 0.11 * H.weich((s - 0.62) / 0.14)
			eigen["pupille" .. seite] = mitte * CF(x, 0, -0.18 * math.abs(x)) * mitte:Inverse()
		end
	end
	local z = t - ab.enthuellung
	if z > 0 then eigen.zunge = zunge(b, t, 1) end
	-- Platten: kreisen auf ihrer schrägen Bahn; nach dem Feuerstoß schneller und höher um den Fund
	local hoch = 1.3 * H.weich(z / 1.2)
	local w = t * e.kreisen + 0.9 * H.weich((k + 0.1) / 0.9) + 2.2 * (1 - math.exp(-math.max(0, z) * 1.4))
	local bahn = CF(0, e.bahnHoch, 0) * W(e.bahnKipp, 0, 0)
	for i, name in { "plattenA", "plattenB" } do
		eigen[name] = CF(0, hoch * (if i == 1 then 1 else 0.75), 0) * bahn * W(0, w * (if i == 1 then 1 else 1.12), 0) * bahn:Inverse()
	end
	maul(b, lage.auf or 0, eigen)
	lage.eigen = eigen
	return c, lage
end

-- Er schläft fast dunkel und glimmt mit dem Atem; mit dem Knurren kommt die Glut
function S.glut(b: Lauf, t: number, g: number): number
	local ab, truhe = b.ab, b.truhe
	if t < ab.schloss then
		local ruhe = 0.22 + 0.2 * atem(b, t) + 0.14 * H.weich((t - auge(b, 1)) / 0.5)
		g = ruhe + (1 - ruhe) * H.weich((t - ruck(b, #b.st.rucke)) / 0.3)
	end
	-- Seine Augen leuchten für sich: dunkel hinter den Lidern, voll, sobald sie aufgehen
	if truhe and t < ab.enthuellung + 0.1 then
		truhe.hell("augeR", (0.3 + 0.72 * offen(b, t, 1)) / math.max(0.2, g))
		truhe.hell("augeL", (0.3 + 0.72 * offen(b, t, 2)) / math.max(0.2, g))
		if t > auge(b, 1) then b.glutAlt = -1 end -- jedes Bild neu färben, sonst springt die Helligkeit in Stufen
	end
	return g
end

-- Die Kamera blickt dem ersten Auge entgegen und weicht beim Knurren zurück
function S.kamera(b: Lauf, t: number, p: Vector3, n: Vector3, w: number): (Vector3, Vector3, number)
	local x = (b.st.eigen :: any).augeNah :: Truhen.Blick
	if b.ruhig or not x then return p, n, w end
	local k = H.weich((t - auge(b, 1) - 0.05) / 0.42) * (1 - H.weich((t - ruck(b, #b.st.rucke) + 0.08) / 0.4))
	if k <= 0 then return p, n, w end
	return p:Lerp(x.von, k), n:Lerp(x.nach, k), w + (x.weite - w) * k
end

-- Zerfall: Er schnappt zu, hält einen Augenblick inne und verglüht dann von den Hörnern bis zu den Krallen
function S.zerfall(b: Lauf, k: number): boolean
	local truhe = b.truhe
	if not truhe then return true end
	local st, C, e = b.st.splitter, b.st.farben, b.st.eigen :: any
	local sek = b.sek.abschluss
	if not b.eigen.kopf then
		-- noch offen: Er sieht dem Fund nach und reckt sich
		local auf = 1 + 0.05 * H.weich(k / e.schnapp)
		local eigen = { plattenA = CF(0, -50, 0), plattenB = CF(0, -50, 0), zunge = zunge(b, b.t, 1) }
		maul(b, auf, eigen)
		truhe.stell(CF(Truhen.ORT), { auf = auf, schloss = CF(0, -50, 0), riegel = 1, eigen = eigen })
		return true
	end
	if k < e.glut then
		local s = (k - e.schnapp) * sek
		local zu = clamp(s / ZU, 0, 1)
		local auf = (1 - zu * zu * zu) + (if s > ZU then 0.05 * math.exp(-(s - ZU) * 14) * math.abs(sin((s - ZU) * 30)) else 0)
		local satz = 0.5 * sin(clamp(s / 0.2, 0, 1) * PI) -- er springt ihm ein Stück entgegen
		local eigen = { zunge = zunge(b, b.t, 1 - zu) }
		maul(b, auf, eigen)
		truhe.stell(CF(Truhen.ORT + V(0, satz, 0)) * W(-0.1 * satz, 0, 0), { auf = auf, eigen = eigen })
		return true
	end
	local z: any = b.zerfall
	if not z then
		z = {}
		for i, s in truhe.stuecke do
			local c, g = s.teil.CFrame, s.teil.Size
			local ort = c.Position - Truhen.ORT
			table.insert(z, { s = s, ab = 0.5 * clamp(1 - ort.Y / 5.2, 0, 1) + 0.1 * ((i * 0.618) % 1), g = g, cf = c, farbe = s.teil.Color, w = V(sin(i * 2.4) * 0.7, 1.4 + 1.8 * ((i * 0.377) % 1), cos(i * 1.7) * 0.6), gross = math.max(g.X, g.Y, g.Z) > st.ab, sagt = false })
		end
		b.zerfall = z
	end
	local u = (k - e.glut) / (1 - e.glut) -- 0 bis 1 während des Verglühens
	for i = #z, 1, -1 do
		local x = z[i]
		local r = (u - x.ab) / 0.36
		if r <= 0 then continue end
		local p: Part = x.s.teil
		if r >= 1 then
			p:Destroy()
			z[i] = z[#z]
			table.remove(z)
			continue
		end
		-- erst schwarz wie Kohle, dann Glut
		if r < 0.35 then
			p.Color = x.farbe:Lerp(C.stahl:Lerp(SCHWARZ, 0.5), r / 0.35)
			continue
		end
		local q = (r - 0.35) / 0.65
		if not x.sagt then
			x.sagt = true
			p.Material = NEON
			if x.gross then
				for j = 1, 2 + math.min(4, math.ceil(math.max(x.g.X, x.g.Y, x.g.Z))) do
					if b.splitterZahl >= st.zahl[b.stufe] then break end
					b.splitterZahl += 1
					local n = b.splitterZahl
					local z1, z2, z3 = (n * 0.618) % 1, (n * 0.377 + i * 0.21) % 1, (n * 0.271 + 0.4) % 1
					local ort = (x.cf * V((z1 - 0.5) * x.g.X, (z2 - 0.5) * x.g.Y, (z3 - 0.5) * x.g.Z)) - Truhen.ORT
					local d = st.klein + (st.gross - st.klein) * z2 * z2
					local t2 = H.teil(b.ordner :: Folder, "Splitter", V(d, d * (0.5 + 0.5 * z1), d * (0.6 + 0.6 * z3)), CF(ort) * W(z1 * 6, z2 * 6, z3 * 6), if n % 3 == 0 then C.stahl else (if n % 3 == 1 then C.licht else C.hell), if n % 3 == 0 then FELS else NEON, if n % 2 == 0 then KEIL else nil)
					table.insert(b.splitter, { teil = t2, ab = b.t, ort = ort, v = V((z3 - 0.5) * 2.4, 1.2 + 3.6 * z1, (z2 - 0.4) * 2), g = t2.Size, cf = t2.CFrame.Rotation, w = V(z1 - 0.5, z2 - 0.5, z3 - 0.5) * 12 })
				end
			end
		end
		p.Color = C.hell:Lerp(C.licht, math.min(1, q * 1.6)):Lerp(C.tief, math.max(0, q - 0.6) * 2)
		if x.gross then
			p.Transparency = math.min(1, q * 1.5)
		else
			local g = x.g * (1 - q * q)
			p.Size = V(math.max(0.05, g.X), math.max(0.05, g.Y), math.max(0.05, g.Z))
			p.CFrame = CF(x.w * q * q) * x.cf * W(q * x.w.Z, q * x.w.X, 0)
		end
	end
	-- Glutstücke steigen auf wie Funken über einem Feuer
	for i = #b.splitter, 1, -1 do
		local x = b.splitter[i]
		local s = b.t - x.ab
		local r = s / st.sek
		if r >= 1 then
			x.teil:Destroy()
			table.remove(b.splitter, i)
			continue
		end
		local g = x.g * (1 - r * r)
		x.teil.Size = V(math.max(0.05, g.X), math.max(0.05, g.Y), math.max(0.05, g.Z))
		x.teil.CFrame = CF(Truhen.ORT + x.ort + x.v * s + V(0.25 * sin(s * 6 + x.w.X), 1.5 * s * s, 0)) * W(x.w.X * s, x.w.Y * s, x.w.Z * s) * x.cf
	end
	for i, m in b.muenzen do
		local r = clamp((u - 0.05 - 0.02 * i) / 0.4, 0, 1)
		if r >= 1 then m.teil.Transparency = 1 elseif r > 0 then m.teil.Size = V(0.1, 0.58, 0.58) * (1 - r * 0.9) end
	end
	return true
end

return S
