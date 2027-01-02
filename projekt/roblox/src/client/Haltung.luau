--!strict
-- Haltung der Waffe in der Ich-Sicht: Atmen, Schwingen im Takt der Schritte, Nachziehen, Neigen, Sprint, Rutschen, Springen und Landen, Rückstoß
-- je Waffe, Waffenwechsel, Durchladen, Nachladen (Dauer = echte Nachladezeit) und ab und zu ein Blick auf die Waffe.
-- Rechnet nur Lagen aus – geschossen, gezählt und geladen wird in Waffe.luau.
-- Beim Zielen dreht sich alles um den Visierpunkt: Er bleibt immer genau in der Bildmitte, also dort, wohin die Kugel fliegt.
local H = {}
local PI = math.pi

-- Feder: zieht einen Wert (hier drei auf einmal) weich zum Ziel. w = wie schnell (1/s), d = Dämpfung (1 = ohne Nachschwingen, 0,6 = federt einmal nach).
-- Gerechnet wird mit der genauen Lösung der Schwingung statt in kleinen Schritten: Bei 30, 60 und 240 Bildern je Sekunde ist die
-- Bewegung dieselbe, und nach einem Hänger kann sie sich nicht aufschaukeln.
type Feder = { p: Vector3, v: Vector3, w: number, d: number }
local federn: { Feder } = {}
function H.feder(w: number, d: number): Feder return { p = Vector3.zero, v = Vector3.zero, w = w, d = d } end
local function feder(w: number, d: number): Feder
	local f = H.feder(w, d)
	table.insert(federn, f)
	return f
end
local function schritt(f: Feder, ziel: Vector3, dt: number)
	local a = f.w * f.d
	local e = math.exp(-a * dt)
	local x, v = f.p - ziel, f.v
	if f.d < 1 then
		local q = f.w * math.sqrt(1 - f.d * f.d)
		local c, s = math.cos(q * dt), math.sin(q * dt) / q
		f.p = ziel + (x * (c + a * s) + v * s) * e
		f.v = (v * (c - a * s) - x * (f.w * f.w * s)) * e
	else
		f.p = ziel + (x * (1 + a * dt) + v * dt) * e
		f.v = (v * (1 - a * dt) - x * (a * a * dt)) * e
	end
end
H.schritt = schritt
local function weich(x: number): number
	local c = math.clamp(x, 0, 1)
	return c * c * (3 - 2 * c)
end
-- 0 → 1 zwischen a und b
local function rampe(f: number, a: number, b: number): number return weich((f - a) / (b - a)) end
-- steigt a → b, bleibt oben, fällt c → d
local function tal(f: number, a: number, b: number, c: number, d: number): number return rampe(f, a, b) * (1 - rampe(f, c, d)) end
H.tal = tal
-- große Werte sanft begrenzen statt hart abschneiden
local function sanft(x: number, grenze: number): number return x / (1 + math.abs(x) / grenze) end

-- Rückstoß je Waffe. hoch = Lauf kippt nach oben (Bogenmaß), hinten = Weg zur Schulter (Studs), seit/roll = zufälliges Verreißen (höchstens so viel),
-- w/d = Feder: hoch und straff bei leichten Waffen, langsam und wuchtig bei schweren. Alles sind echte Ausschläge eines einzelnen Schusses.
type Stoss = { hoch: number, hinten: number, seit: number, roll: number, w: number, d: number }
local RUECK: { [string]: Stoss } = {
	blaster = { hoch = 0.075, hinten = 0.1, seit = 0.016, roll = 0.03, w = 19, d = 0.62 },
	pistol = { hoch = 0.14, hinten = 0.07, seit = 0.022, roll = 0.04, w = 22, d = 0.6 },
	deagle = { hoch = 0.32, hinten = 0.15, seit = 0.04, roll = 0.07, w = 14.5, d = 0.58 },
	smg = { hoch = 0.024, hinten = 0.06, seit = 0.012, roll = 0.02, w = 27, d = 0.62 },
	shotgun = { hoch = 0.12, hinten = 0.32, seit = 0.022, roll = 0.055, w = 12.5, d = 0.62 },
	ak = { hoch = 0.042, hinten = 0.115, seit = 0.017, roll = 0.032, w = 21, d = 0.6 },
	m4 = { hoch = 0.028, hinten = 0.085, seit = 0.011, roll = 0.02, w = 23, d = 0.64 },
	sniper = { hoch = 0.14, hinten = 0.36, seit = 0.02, roll = 0.05, w = 10.5, d = 0.62 },
	lmg = { hoch = 0.024, hinten = 0.1, seit = 0.015, roll = 0.024, w = 24, d = 0.55 },
	rpg = { hoch = 0.11, hinten = 0.42, seit = 0.03, roll = 0.08, w = 9.5, d = 0.62 },
	jagd = { hoch = 0.13, hinten = 0.31, seit = 0.02, roll = 0.05, w = 11.5, d = 0.62 },
}
H.RUECK = RUECK
-- So viel Schwung braucht eine Feder, damit sie genau um 1 ausschlägt
local function schwung(w: number, d: number): number
	local q = math.sqrt(1 - d * d)
	return w * math.exp(d / q * math.atan2(q, d))
end

type Gelenk = { weld: Weld, ruhe: CFrame, bewegt: boolean }
local gelenke: { [string]: Gelenk } = {}
local patronen: { BasePart } = {}
local patroneSichtbar = false
-- Rückstoß (Ort, Drehung) · Nachziehen beim Umsehen (Ort, Drehung) · Stöße beim Landen und Laden (Ort, Drehung) · Neigen beim Laufen (seitlich, vor)
local stoss, dreh = feder(20, 0.6), feder(20, 0.6)
local zugO, zugW = feder(11, 0.78), feder(14, 0.62)
local last, kipp = feder(12.5, 0.55), feder(13.5, 0.55)
local neig = feder(8.5, 0.72)
-- Stärke des Schwingens und „in der Luft“ · Sprint · Rutschen und Ducken · Hervorholen (1 = unten) · Waffe ansehen · Nicken der Kamera
local gangF, sprintF, poseF = feder(9, 1), feder(12, 1), feder(12, 0.85)
local ziehF, schauF, nickF = feder(14, 0.8), feder(9, 1), feder(9, 1)

local art, ladeArt, repetierer, kurz = "blaster", "mag", false, false
local zielPos = Vector3.new(0, 0.45, 0)
local huefte = Vector3.new(0.56, -0.98, -1.25)
local schulter = Vector3.zero -- Drehpunkt für Rückstoß und Nachziehen: Kolben an der Schulter, bei Pistolen das Handgelenk
local schussZeit, schussTakt = -9, 1
local ausgeworfen = true
local ladeAb, ladeDauer, ladeStueck, ladeLeer = -1, 1, 1, false
type Marke = { bei: number, ton: string?, tempo: number, laut: number, kraft: number }
local marken: { Marke } = {}
local markeNr = 1
local pumpMarke = 0 -- Durchladen nach dem Schuss: wie viele der beiden Klicks schon klangen
local zeit, atemP, puste = 0, 0, 0
local phase, steht = 0, 0 -- Takt der Schritte: Bei jedem Vielfachen von π setzt ein Fuß auf
local luftVor = false
local still, schauZeit = 0, -1 -- so lange schon ruhig (s) · läuft gerade das Ansehen? (Sekunden, −1 = nein)
local schauAb = 14
local letzter: CFrame? = nil
local letzteLage = CFrame.new(0.56, -0.98, -1.25)
H.auswerfen = nil :: (() -> ())? -- Rückruf: jetzt fliegt die Hülse
H.klang = nil :: ((name: string, tempo: number, laut: number) -> ())? -- Rückruf: jetzt klickt etwas an der Waffe
H.tritt = nil :: ((tempo: number) -> ())? -- Rückruf: jetzt setzt ein Fuß auf
H.WECHSEL = 0.3 -- so lange kommt eine neue Waffe hoch (Sekunden)
H.SCHRITT = 5.6 -- Studs je Schritt (gleich viel wie in Ton.luau)
H.seitlich = nil :: ((CFrame) -> CFrame)? -- Granatenwurf: schiebt die Waffe zur Seite (Wurfhand.luau)
H.links = 0 -- so weit hat die linke Hand die Waffe losgelassen (0 … 1), dann wirft sie
H.schaut = false -- sieht sich der Roboter gerade seine Waffe an?

local function klang(name: string, tempo: number, laut: number)
	if H.klang then H.klang(name, tempo, laut) end
end

-- Neues Waffenmodell in der Hand
function H.neu(modell: Model, waffenArt: string)
	table.clear(gelenke)
	table.clear(patronen)
	patroneSichtbar = false
	for _, t in modell:GetDescendants() do
		if t:IsA("Weld") then
			local g = t:GetAttribute("Gruppe")
			if type(g) == "string" then gelenke[g] = { weld = t, ruhe = t.C0, bewegt = false } end
		elseif t:IsA("BasePart") and (t.Name == "Patrone" or t.Name == "Patronenfuss" or t.Name == "Patronenspitze") then
			table.insert(patronen, t)
		end
	end
	local griff = modell.PrimaryPart
	local za = griff and griff:FindFirstChild("Ziel")
	zielPos = if za and za:IsA("Attachment") then za.Position else Vector3.new(0, 0.45, 0)
	art = waffenArt
	local la = griff and griff:GetAttribute("Laden")
	ladeArt = if type(la) == "string" then la else "mag"
	repetierer = griff ~= nil and griff:GetAttribute("Repetierer") == true
	kurz = art == "pistol" or art == "deagle" or art == "blaster"
	huefte = if kurz then Vector3.new(0.55, -0.9, -1.5) elseif art == "rpg" then Vector3.new(0.62, -1.12, -1.3) else Vector3.new(0.56, -0.98, -1.25)
	schulter = if art == "pistol" or art == "deagle" then Vector3.new(0, -0.15, 0.2) elseif art == "blaster" then Vector3.new(0, 0.1, 0.35) else Vector3.new(0, 0.35, 0.95)
	local r = RUECK[art] or RUECK.blaster
	stoss.w, stoss.d, dreh.w, dreh.d = r.w, r.d, r.w, r.d
	stoss.p, stoss.v, dreh.p, dreh.v = Vector3.zero, Vector3.zero, Vector3.zero, Vector3.zero
	schussZeit = -9
	ausgeworfen = true
	ladeAb = -1
	still, schauZeit = 0, -1
end
-- Die Waffe kommt von unten hoch
function H.ziehen()
	ziehF.p, ziehF.v = Vector3.xAxis, Vector3.zero
	ziehF.w = 14
	still, schauZeit = 0, -1
end
-- Lage der vorigen Waffe, während sie wegsinkt (f = 0 … 1): beginnt genau da, wo sie zuletzt stand
function H.weg(f: number): CFrame
	return CFrame.new(0.04 * f, -1.05 * f * f, 0.1 * f) * letzteLage * CFrame.Angles(-0.75 * f * f, 0, 0.25 * f * f)
end
function H.teile(): number -- bewegliche Gruppen, für die Prüfungen
	local n = 0
	for _ in gelenke do n += 1 end
	return n
end
function H.gelenk(name: string): Weld?
	local g = gelenke[name]
	return if g then g.weld else nil
end

-- takt = Sekunden bis zum nächsten möglichen Schuss, ruhig = 1 oder weniger (geduckt)
function H.schuss(takt: number, ruhig: number)
	schussZeit = os.clock()
	schussTakt = takt
	ausgeworfen = false
	pumpMarke = 0
	still, schauZeit = 0, -1
	if ziehF.p.X > 0.02 then ziehF.w = 34 end -- kaum gezogen und schon geschossen: sofort ganz hoch
	local r = RUECK[art] or RUECK.blaster
	local k = schwung(r.w, r.d) * ruhig * (0.92 + math.random() * 0.16)
	-- Verreißt mal nach links, mal nach rechts, ein wenig öfter nach rechts oben (rechte Hand)
	local seit = math.random() * 1.7 - 1
	stoss.v += Vector3.new(seit * r.seit * 0.6, r.hinten * 0.12, r.hinten) * k
	dreh.v += Vector3.new(r.hoch, seit * r.seit, (math.random() * 1.7 - 1) * r.roll) * k
end
-- Abzug gedrückt, Magazin leer: Es klickt, die Waffe zuckt kaum merklich
function H.klick()
	kipp.v += Vector3.new(-0.16, 0, 0.1)
	last.v += Vector3.new(0, -0.12, 0)
	still, schauZeit = 0, -1
end

local function marke(bei: number, kraft: number, ton: string?, tempo: number?, laut: number?)
	table.insert(marken, { bei = bei, kraft = kraft, ton = ton, tempo = tempo or 1, laut = laut or 0.4 })
end
-- leer = das Magazin war ganz leer: Dann wird am Ende auch durchgeladen
function H.laden(dauer: number, stueck: number, leer: boolean)
	ladeAb = os.clock()
	ladeDauer = math.max(0.1, dauer)
	ladeStueck = math.clamp(stueck, 1, 8)
	ladeLeer = leer
	still, schauZeit = 0, -1
	-- Was wann klickt und wie stark es die Waffe dabei rückt
	table.clear(marken)
	markeNr = 1
	if ladeArt == "einzeln" then
		for i = 1, ladeStueck do marke(0.12 + 0.7 * (i - 0.25) / ladeStueck, 0.7, if i == 1 then "laden" else "patrone", 0.96 + i * 0.02, 0.4) end
		marke(0.895, 0.9, "pumpe", if art == "shotgun" then 0.9 else 1.1, 0.45)
		marke(0.935, -0.8, "pumpe", if art == "shotgun" then 1.1 else 1.3, 0.45)
	elseif ladeArt == "rakete" then
		marke(0.2, 0.3, "laden", 0.8, 0.45)
		marke(0.72, 1.5, "magRein", 0.7, 0.6)
	else
		if ladeArt == "gurt" then marke(0.13, 0.7, "pumpe", 0.8, 0.4) end
		marke(if leer then 0.17 else 0.2, -0.8, "laden", 1, 0.5)
		marke(if leer then 0.6 else 0.7, 1.4, "magRein", if kurz then 1.1 else 0.95, 0.55)
		if ladeArt == "gurt" then marke(0.7, -0.9, "pumpe", 0.7, 0.5) end
		if leer then
			marke(0.8, 0.8, if kurz and art ~= "blaster" then nil else "durchladen", 0.95, 0.4)
			marke(0.86, -1.1, "durchladen", if kurz then 1.3 else 1.15, 0.5)
		end
	end
end
function H.ladenEnde() ladeAb = -1 end
function H.landen(stark: number)
	last.v += Vector3.new(0, -6.8 * stark, 0.6 * stark)
	kipp.v += Vector3.new(-2.1 * stark, 0, 0.75 * stark)
	nickF.v += Vector3.new(0.3 * stark, 0, 0)
	still, schauZeit = 0, -1
end
-- Landestoß für die Kamera (Bogenmaß nach unten): sehr klein, einmal hinunter und zurück, ohne Nachschwingen
function H.nicken(): number return -nickF.p.X end

local function setze(name: string, versatz: CFrame?)
	local g = gelenke[name]
	if not g then return end
	if versatz then
		g.weld.C0 = versatz * g.ruhe
		g.bewegt = true
	elseif g.bewegt then
		g.weld.C0 = g.ruhe
		g.bewegt = false
	end
end
local function zeigePatrone(an: boolean)
	if an == patroneSichtbar then return end
	patroneSichtbar = an
	for _, p in patronen do p.Transparency = if an then 0 else 1 end
end
local function ruheOrt(name: string, sonst: Vector3): Vector3
	local g = gelenke[name]
	return if g then g.ruhe.Position else sonst
end

-- Takt der Schritte: läuft mit dem echten Weg mit. Bei jedem Aufsetzen sinkt die Waffe ab – und genau dann klingt der Schritt (H.tritt).
function H.takt(dt: number, tempo: number, boden: boolean)
	if tempo < 1.5 then
		steht += dt
		-- Nach einer Pause kommt der erste Schritt bald (die Waffe schwingt dann nicht mehr, der Sprung ist unsichtbar)
		if steht > 0.6 then phase = 0.45 * PI end
		return
	end
	steht = 0
	if not boden then return end
	local vor = phase // PI
	phase += tempo * dt / H.SCHRITT * PI
	if phase // PI > vor and H.tritt then H.tritt(tempo) end
	if phase > 1000 * PI then phase -= 1000 * PI end
end
function H.phase(): number return phase end

-- t = Zielen (0 … 1), tempo in Studs je Sekunde, seit/vor = Tempo zur Seite und nach vorn (−1 … 1), fall = Tempo nach oben, luft = kein Boden unter den Füßen
export type Lage = { t: number, tempo: number, fall: number, seit: number, vor: number, luft: boolean, sprint: boolean, rutscht: boolean, duckt: boolean, leer: boolean, fern: boolean }

-- Gibt die Lage der Waffe im Raum der Kamera zurück und stellt die beweglichen Teile
function H.bild(dt: number, blick: CFrame, l: Lage): CFrame
	local jetzt = os.clock()
	local t = l.t
	local frei = 1 - t -- beim Zielen ist fast alles ruhig
	zeit += dt
	local laedt = ladeAb >= 0
	local seitSchuss = jetzt - schussZeit
	-- Durchladen von Hand nach jedem Schuss (Pumpe, Kammerstengel); fertig, bevor der nächste Schuss möglich ist
	local pr = if repetierer and not laedt then (seitSchuss - 0.14) / math.clamp(schussTakt * 0.62, 0.25, 0.8) else -1
	local repetiert = pr > 0 and pr < 1

	-- 1) Nachziehen: Wie schnell dreht sich der Blick? (Bogenmaß je Sekunde)
	local dx, dy = 0, 0
	local vor = letzter
	if vor then
		local v = blick.LookVector
		dx = math.clamp(v:Dot(vor.RightVector), -0.25, 0.25) / math.max(dt, 0.001)
		dy = math.clamp(v:Dot(vor.UpVector), -0.25, 0.25) / math.max(dt, 0.001)
	end
	letzter = blick
	local zx, zy = sanft(-dx * 0.018, 0.15), sanft(-dy * 0.018, 0.12)
	schritt(zugO, Vector3.new(zx, zy, 0), dt)
	schritt(zugW, Vector3.new(zy, -zx, zx), dt)

	-- 2) Federn, die von selbst zur Ruhe kommen
	schritt(stoss, Vector3.zero, dt)
	schritt(dreh, Vector3.zero, dt)
	schritt(kipp, Vector3.zero, dt)
	schritt(nickF, Vector3.zero, dt)
	-- Sprung: Beim Absprung bleibt die Waffe kurz zurück, in der Luft schwebt sie höher, je schneller es hinuntergeht
	if l.luft and not luftVor and l.fall > 8 then
		last.v += Vector3.new(0, -1.6 - 2 * frei, 0.5 * frei)
		kipp.v += Vector3.new(-0.6 - 0.9 * frei, 0.25 * frei * math.clamp(l.seit, -1, 1), -0.6 * frei * math.clamp(l.seit, -1, 1))
	end
	luftVor = l.luft
	schritt(last, Vector3.new(0, if l.luft then 0.03 + sanft(-l.fall * 0.0026, 0.07 + 0.05 * frei) else 0, 0), dt)

	-- 3) Haltungen gleiten ineinander
	schritt(neig, Vector3.new(math.clamp(l.seit, -1.4, 1.4), math.clamp(l.vor, -1.4, 1.4), 0), dt)
	local boden = not l.luft and not l.rutscht
	schritt(gangF, Vector3.new(if boden then math.clamp(l.tempo / 17, 0, 1.35) else 0, if l.luft then 1 else 0, 0), dt)
	local rennt = l.sprint and not laedt and not repetiert
	sprintF.w = if rennt then 11 elseif seitSchuss < 0.4 or t > 0 or laedt then 34 else 13 -- beim Schießen und Zielen sofort wieder oben
	schritt(sprintF, Vector3.new(if rennt then 1 else 0, 0, 0), dt)
	schritt(poseF, Vector3.new(if l.rutscht then 1 else 0, if l.duckt then 1 else 0, 0), dt)
	schritt(ziehF, Vector3.zero, dt)
	local sprint, rutsch, duck, luft = sprintF.p.X, poseF.p.X, poseF.p.Y, gangF.p.Y
	local hoch = ziehF.p.X

	-- 4) Atmen (nach einem Sprint eine Weile schneller und tiefer) und Schwingen im Takt der Schritte: eine liegende Acht
	puste += ((if l.sprint then 1 else 0) - puste) * (1 - math.exp(-dt * (if l.sprint then 0.4 else 0.25)))
	atemP += dt * (1.45 + 1.9 * puste)
	local at = 1 + 1.7 * puste
	local a1, a2 = math.sin(atemP + 0.4 * math.sin(atemP)), math.sin(zeit * 0.83) + 0.6 * math.sin(zeit * 1.37 + 1)
	local g = gangF.p.X
	local ga = g * (1 + 0.75 * sprint) * (1 + 0.4 * frei) -- aus der Hüfte schwingt sie kräftig mit, beim Zielen bleibt sie ruhig
	local s1, s2 = math.sin(phase), math.sin(phase - 0.6)
	local c2 = math.cos(2 * phase - 0.75) + 0.22 * math.cos(4 * phase - 1.2) -- am tiefsten kurz nach dem Aufsetzen, danach langsamer hinauf als hinunter
	local leb = 1 + 0.1 * math.sin(zeit * 1.3) + 0.07 * math.sin(zeit * 2.17 + 2) -- kein Schritt ist genau wie der andere
	ga *= leb
	local ort = Vector3.new(s1 * 0.04 * ga + a2 * 0.0028, -c2 * 0.0225 * ga + a1 * 0.0062 * at, math.sin(2 * phase) * 0.011 * ga)
	-- Drehungen: r… um die Schulter (Stöße, Nachziehen, Schwingen), h… um den Griff (Haltungen)
	local ruhig = 1 - 0.86 * t
	local rx = (math.sin(2 * phase - 1.3) * 0.0125 * ga + a1 * 0.0045 * at) * ruhig
	local ry = (s2 * 0.017 * ga + a2 * 0.003) * ruhig
	local rz = (math.sin(phase - 0.35) * 0.029 * ga + a2 * 0.0035) * ruhig
	local hx, hy, hz = 0, 0, 0

	-- 5) Nachziehen, Landen, Neigen beim Laufen
	local z = 1 - 0.8 * t
	ort += zugO.p + last.p + Vector3.new(-0.014 * neig.p.X, 0, 0.024 * neig.p.Y)
	rx += (zugW.p.X * 0.85 + kipp.p.X + last.p.Y * 0.35) * z + 0.045 * luft * frei
	ry += (zugW.p.Y * 1.05 + kipp.p.Y) * z
	rz += (zugW.p.Z * 1.25 + kipp.p.Z) * z - neig.p.X * (0.012 + 0.05 * frei)
	-- 6) Rückstoß
	local rk = 1 - 0.55 * t
	ort += stoss.p * rk
	rx += dreh.p.X * rk
	ry += dreh.p.Y * rk
	rz += dreh.p.Z * rk

	-- 7) Sprint: Waffe schräg vor die Brust · Rutschen: weit gekippt · Ducken: leicht angelegt · auf dem Weg ans Auge: kleiner Bogen
	if kurz then
		ort += Vector3.new(-0.2, -0.13, 0.12) * sprint
		hx += 0.16 * sprint
		hy += 0.7 * sprint
		hz += 0.3 * sprint
	else
		ort += Vector3.new(-0.13, -0.2, 0.2) * sprint
		hx += -0.1 * sprint
		hy += 0.82 * sprint
		hz += 0.34 * sprint
	end
	ort += Vector3.new(-0.1, -0.04, 0.06) * rutsch + Vector3.new(-0.05, 0.03, 0.05) * duck
	hx += 0.06 * rutsch
	hz += 0.4 * rutsch + 0.09 * duck
	local bogen = 4 * t * frei
	ort += Vector3.new(0, -0.045 * bogen, 0.05 * bogen)
	hz += -0.07 * bogen

	-- 8) Ab und zu ein Blick auf die eigene Waffe, wenn sonst nichts los ist
	local ruhe = l.tempo < 1 and t == 0 and not laedt and not repetiert and not l.luft and not l.duckt and not l.rutscht and hoch < 0.01 and math.abs(dx) + math.abs(dy) < 0.6
	if ruhe then
		still += dt
		if schauZeit < 0 and still > schauAb then
			schauZeit = 0
			schauAb = 26 + math.random() * 22
		end
	else
		still, schauZeit = 0, -1
	end
	local prueft = 0 -- Verschluss einen Spalt auf
	if schauZeit >= 0 then
		schauZeit += dt
		if schauZeit > 3.1 then still, schauZeit = 0, -1 end
	end
	schauF.w = if schauZeit >= 0 then 8 else 22 -- sobald etwas passiert, ist die Waffe sofort wieder vorn
	schritt(schauF, Vector3.new(if schauZeit >= 0 and schauZeit < 2.5 then 1 else 0, if schauZeit > 1.3 and schauZeit < 2.5 then 1 else 0, 0), dt)
	H.schaut = schauZeit >= 0
	local s, sr = schauF.p.X, schauF.p.Y -- ansehen · von der rechten Seite
	if s > 0.001 then
		local gr = if kurz then 1 else 0.72
		local sl = s - sr
		ort += (Vector3.new(-0.2, 0.14, 0.05) * sl + Vector3.new(-0.42, 0.12, -0.15) * sr) * gr
		hx += (0.1 * sl + 0.16 * sr) * gr
		hy += (0.75 * sl - 0.62 * sr) * gr
		hz += (-0.38 * sl + 0.5 * sr) * gr
		if kurz and not l.leer and schauZeit >= 0 then prueft = 0.45 * tal(schauZeit, 1.75, 1.87, 2.1, 2.17) end
	end

	-- 9) Bewegliche Teile: Verschluss, Pumpe, Magazin, Hände …
	local zurueck = prueft -- Verschluss (0 vorn … 1 hinten)
	local heben = 0 -- Kammerstengel
	local pumpe = 0
	local handR: Vector3? = nil -- Versatz der rechten Hand (greift zum Verschluss)
	local greift = 0
	if repetierer then
		if repetiert then
			if art == "shotgun" then
				pumpe = tal(pr, 0.05, 0.36, 0.5, 0.84)
				zurueck = pumpe
			else
				heben = tal(pr, 0.14, 0.28, 0.78, 0.9)
				zurueck = tal(pr, 0.28, 0.45, 0.55, 0.77)
				greift = tal(pr, 0, 0.16, 0.88, 1)
			end
			local k = math.sin(pr * PI) * frei
			hz += -0.13 * k
			hx += 0.05 * k
			ort += Vector3.new(-0.02, -0.03, 0.05 + 0.06 * zurueck) * k
			local bei1, bei2 = if art == "shotgun" then 0.3 else 0.4, if art == "shotgun" then 0.76 else 0.74
			if pumpMarke == 0 and pr >= bei1 then
				pumpMarke = 1
				kipp.v += Vector3.new(0.35, 0, -0.3) * ruhig
				klang("pumpe", if art == "shotgun" then 0.9 else 1.15, 0.4)
			elseif pumpMarke == 1 and pr >= bei2 then
				pumpMarke = 2
				kipp.v += Vector3.new(-0.4, 0, 0.25) * ruhig
				klang("pumpe", if art == "shotgun" then 1.1 else 1.35, 0.4)
			end
		end
		if pr >= 0.42 and not ausgeworfen then
			ausgeworfen = true
			if H.auswerfen then H.auswerfen() end
		end
	else
		-- Selbstlader: schlagartig zurück, etwas langsamer wieder vor
		local lang = math.min(0.095, schussTakt * 0.85)
		if seitSchuss < lang then zurueck = if seitSchuss < lang * 0.35 then math.sin(seitSchuss / (lang * 0.35) * PI / 2) else 1 - weich((seitSchuss / lang - 0.35) / 0.65) end
		if not ausgeworfen then
			ausgeworfen = true
			if H.auswerfen then H.auswerfen() end
		end
		if l.leer and (art == "pistol" or art == "deagle") and not laedt and seitSchuss > lang * 0.35 then zurueck = 1 end -- leer geschossen: Schlitten bleibt hinten
	end

	local hand: Vector3? = nil -- Versatz der linken Hand
	local handW = 0
	local mag: Vector3? = nil
	local magX, magZ = 0, 0
	local deckel = 0
	local rakete: Vector3? = if l.leer and not laedt and seitSchuss > 0.02 then Vector3.new(0, -60, 0) else nil -- abgefeuert: Der Gefechtskopf ist weg
	local patrone: Vector3? = nil
	if laedt then
		local f = math.clamp((jetzt - ladeAb) / ladeDauer, 0, 1)
		local hR = ruheOrt("HandL", Vector3.new(0, 0.3, -1))
		-- Was gerade klickt oder einrastet (nach einer Pause im Menü wird nichts nachgeholt)
		while marken[markeNr] and f >= marken[markeNr].bei do
			local m = marken[markeNr]
			markeNr += 1
			if (f - m.bei) * ladeDauer < 0.15 then
				last.v += Vector3.new(0, m.kraft, 0)
				kipp.v += Vector3.new(m.kraft * 0.75, m.kraft * 0.15, -m.kraft * 0.7)
				if m.ton then klang(m.ton, m.tempo, m.laut) end
			end
		end
		-- Waffe hebt und kippt sich, damit man das Magazin sieht; dabei steht sie nie ganz still
		local k = tal(f, 0, 0.13, 0.86, 1)
		local w1, w2 = math.sin(f * 7.5), math.sin(f * 11 + 1)
		local pistole = art == "pistol" or art == "deagle" -- kurzer Griff: höher und weiter gekippt, sonst bliebe das Magazin unter dem Bildrand
		ort += Vector3.new((if pistole then -0.2 else -0.12) + 0.012 * w2, (if pistole then 0.4 else 0.2) + 0.014 * w1, 0.05) * k
		hx += (0.2 + 0.025 * w2) * k
		hy += (0.12 + 0.03 * w1) * k
		hz += ((if pistole then -0.62 else -0.44) + 0.035 * w2) * k
		if ladeArt == "einzeln" then
			-- Patrone für Patrone von unten einschieben, dann durchladen
			local von, bis = 0.12, 0.82
			local gz = (f - von) / (bis - von) * ladeStueck
			local anteil = tal(f, 0.05, von, bis, 0.88)
			local pR = ruheOrt("Patrone", Vector3.new(0, 0.14, -0.4))
			local tief = Vector3.new(-0.25, -0.75, 0.25)
			if f > von and f < bis then
				local q = gz % 1
				local weg = tief * (1 - rampe(q, 0.05, 0.6)) -- hoch zur Ladeöffnung …
				local rein = Vector3.new(0, 0.14, -0.12) * rampe(q, 0.6, 0.8) -- … und hinein
				patrone = weg + rein
				if q > 0.82 then
					patrone = nil
					weg = tief * rampe(q, 0.84, 1) -- nächste Patrone holen
					rein *= 1 - rampe(q, 0.84, 1)
				end
				hand = (pR + Vector3.new(0, -0.1, 0.05) - hR) * anteil + weg + rein
			else
				hand = (pR + tief - hR) * anteil
			end
			if art == "shotgun" then
				pumpe = tal(f, 0.875, 0.91, 0.92, 0.965)
				zurueck = pumpe
			else
				greift = tal(f, 0.8, 0.86, 0.95, 1)
				heben = tal(f, 0.85, 0.88, 0.94, 0.965)
				zurueck = tal(f, 0.875, 0.905, 0.915, 0.945)
			end
		elseif ladeArt == "rakete" then
			-- Neuer Gefechtskopf von unten vor das Rohr und hinein
			local rR = ruheOrt("Rakete", Vector3.new(0, 0.62, -1.7))
			local unten, davor = Vector3.new(-0.35, -1.7, 0.1), Vector3.new(0, 0, -0.75)
			local wo = if f < 0.22 then Vector3.new(0, -60, 0) else unten:Lerp(davor, rampe(f, 0.24, 0.55)) * (1 - rampe(f, 0.58, 0.74))
			rakete = wo
			local an = tal(f, 0.08, 0.22, 0.76, 0.88)
			hand = (rR + Vector3.new(0, -0.3, -0.3) + (if f < 0.22 then unten else wo) - hR) * an
			hx += -0.12 * k
		else
			-- Magazin raus, neues rein; war es leer geschossen, wird danach durchgeladen – sonst genügt ein Schlag von unten
			local mR = ruheOrt("Magazin", Vector3.new(0, 0, -0.5))
			local weit = if pistole then Vector3.new(-0.3, -1.25, 0.15) else Vector3.new(-0.18, -1.55, 0.3)
			local r0, r1, e0, e1 = 0.18, 0.34, 0.5, 0.7
			if ladeLeer then r0, r1, e0, e1 = 0.15, 0.29, 0.43, 0.6 end
			local raus = (f - r0) / (r1 - r0)
			raus = math.clamp(raus, 0, 1)
			raus *= raus -- fällt heraus: erst langsam, dann schnell
			-- hinein: hoch bis kurz vor den Anschlag, kleiner Halt, dann rastet es ein
			local rein = 0.93 * rampe(f, e0, e0 + (e1 - e0) * 0.72) + 0.07 * rampe(f, e0 + (e1 - e0) * 0.82, e1)
			local drau = raus * (1 - rein)
			mag = weit * drau
			magZ = drau * 0.15
			-- AK: Das Magazin hängt vorn ein und kippt hinten heraus
			magX = if art == "ak" then 0.42 * (tal(f, r0 - 0.03, r0 + 0.04, r1, r1 + 0.05) + tal(f, e0, e0 + 0.05, e0 + (e1 - e0) * 0.7, e1)) else drau * 0.18
			hx += 0.05 * raus * (1 - rampe(f, e0, e1))
			ort += Vector3.new(0.015, -0.03, 0.02) * (raus * (1 - rampe(f, e0, e1)))
			-- Pistolen: Der Schlitten schnappt von selbst vor. M4 und Blaster: Die linke Hand schlägt nur seitlich auf den Verschlussfang –
			-- der Hebel sitzt hinten am Gehäuse, der Arm verdeckte sonst das halbe Bild
			local fang = ladeLeer and (art == "m4" or art == "blaster")
			local mitHand = ladeLeer and not pistole and not fang
			local zumMag = tal(f, 0.03, r0 - 0.01, if fang then 0.84 elseif ladeLeer then 0.63 else 0.76, if fang then 0.94 elseif mitHand then 0.72 elseif ladeLeer then 0.8 else 0.9)
			hand = (mR + Vector3.new(0, -0.32, 0) + mag - hR) * zumMag
			if not ladeLeer then hand += Vector3.new(0, -0.16, 0) * tal(f, 0.705, 0.735, 0.74, 0.765) end -- Schlag auf den Boden des Magazins
			if ladeLeer then
				if pistole then
					zurueck = 1 - rampe(f, 0.845, 0.86)
				else
					zurueck = tal(f, 0.775, 0.815, 0.835, 0.86)
					if fang then
						hand = (hand :: Vector3) + Vector3.new(-0.05, 0.42, 0.1) * tal(f, 0.68, 0.78, 0.82, 0.88)
					elseif art == "ak" or art == "lmg" or art == "sniper" then
						greift = tal(f, 0.68, 0.765, 0.875, 0.96) -- Hebel rechts: Das macht die rechte Hand, die linke hält vorn
						if art == "sniper" then heben = tal(f, 0.745, 0.775, 0.86, 0.885) end
					else
						local vR = ruheOrt("Verschluss", Vector3.new(0, 0.55, -0.2))
						local zumHebel = tal(f, 0.66, 0.765, 0.87, 0.96)
						hand = (hand :: Vector3) * (1 - zumHebel) + (vR + Vector3.new(-0.12, -0.02, 0.05 + 0.22 * zurueck) - hR) * zumHebel
						handW = zumHebel * -0.5
					end
				end
			end
			if ladeArt == "gurt" then deckel = tal(f, 0.05, 0.14, 0.63, 0.7) end
		end
	end
	if greift > 0 then
		-- rechte Hand vom Griff zum Hebel: im Bogen außen herum, dort geht sie mit dem Verschluss zurück und vor
		local g0 = gelenke.HandR
		if g0 then
			local hebel = ruheOrt("Verschluss", Vector3.new(0.1, 0.56, 0)) + (if art == "ak" or art == "lmg" then Vector3.new(0.14, -0.06, 0.02) else Vector3.new(0.34, -0.1 + 0.16 * heben, 0))
			handR = (hebel + Vector3.new(0, 0, 0.3 * zurueck) - g0.ruhe.Position) * greift + Vector3.new(0.14, -0.03, 0.02) * (4 * greift * (1 - greift))
		end
	end
	if pumpe > 0 then hand = (hand or Vector3.zero) + Vector3.new(0, 0, 0.42 * pumpe) end
	-- Beim Hervorholen greift die linke Hand erst zum Schluss an den Vorderschaft
	if hoch > 0.01 and not hand then hand = Vector3.new(-0.3, -0.55, 0.35) * weich(hoch * 1.5) end
	if H.links > 0.001 then hand = (hand or Vector3.zero) + Vector3.new(-0.35, -0.8, 0.5) * weich(H.links * 1.4) end
	setze("Pumpe", if pumpe > 0 then CFrame.new(0, 0, 0.42 * pumpe) else nil)
	if zurueck > 0 or heben > 0 then
		local v = Vector3.new(0, 0, zurueck * (if repetierer then 0.34 elseif art == "pistol" or art == "deagle" then 0.27 elseif art == "blaster" then 0.14 else 0.22))
		if heben > 0 then
			-- um die Achse des Verschlusses drehen: Der Stengel klappt hoch
			local a = ruheOrt("Verschluss", Vector3.zero)
			setze("Verschluss", CFrame.new(v + Vector3.new(a.X, a.Y, 0)) * CFrame.Angles(0, 0, 0.95 * heben) * CFrame.new(-a.X, -a.Y, 0))
		else
			setze("Verschluss", CFrame.new(v))
		end
	else
		setze("Verschluss", nil)
	end
	if mag then
		local a = ruheOrt("Magazin", Vector3.zero) + Vector3.new(0, 0.16, -0.16) -- vordere Oberkante
		setze("Magazin", CFrame.new(mag + a) * CFrame.Angles(magX, 0, magZ) * CFrame.new(-a))
	else
		setze("Magazin", nil)
	end
	if deckel > 0 then
		local a = Vector3.new(0, 0.63, -0.18) -- Scharnier hinten
		setze("Deckel", CFrame.new(a) * CFrame.Angles(1.15 * deckel, 0, 0) * CFrame.new(-a))
	else
		setze("Deckel", nil)
	end
	setze("Rakete", if rakete then CFrame.new(rakete) else nil)
	setze("Patrone", if patrone then CFrame.new(patrone) else nil)
	zeigePatrone(patrone ~= nil)
	setze("HandL", if hand then CFrame.new(hand) * CFrame.Angles(0, handW, 0) else nil)
	setze("HandR", if handR then CFrame.new(handR) else nil)

	-- 10) Waffenwechsel: Die neue Waffe kommt von unten hoch und schwingt sich ein
	local fest = Vector3.new(0.05, -0.98, 0.12) * hoch

	-- 11) Von der Hüfte vor das Auge: Der Punkt „Ziel“ rückt genau in die Bildmitte, und gedreht wird dann um ihn.
	-- Seitlich und in der Höhe verschiebt sich beim Zielen nichts mehr – der rote Punkt zeigt immer dahin, wohin man schießt.
	local ziel = Vector3.new(0, 0, if l.fern then -1 else -1.25) - zielPos
	local punkt = zielPos * t
	local achse = schulter:Lerp(zielPos, t)
	letzteLage = CFrame.new(fest + Vector3.new(ort.X * frei, ort.Y * frei, ort.Z) + huefte:Lerp(ziel, t)) * CFrame.Angles(0, 0.055 * frei, 0)
		* CFrame.new(achse) * CFrame.Angles(rx, ry, rz) * CFrame.new(punkt - achse)
		* CFrame.Angles(hx * frei - 0.85 * hoch, hy * frei + 0.12 * hoch, hz * frei + 0.32 * hoch) * CFrame.new(-punkt)
	if H.seitlich then letzteLage = H.seitlich(letzteLage) end
	return letzteLage
end

-- Neues Leben, Fernrohr am Auge oder Kamera umgesetzt: alles beruhigen (der Takt der Schritte läuft weiter)
function H.ruhe()
	letzter = nil
	for _, f in federn do
		if f ~= ziehF then f.p, f.v = Vector3.zero, Vector3.zero end
	end
	zeit, atemP, puste = 0, 0, 0
	still, schauZeit = 0, -1
	H.schaut = false
	if os.clock() - schussZeit > schussTakt then ausgeworfen = true end -- keine verspätete Hülse
end

return H
