--!strict
-- Haltung der Waffe in der Ich-Sicht: Schwanken, Nachziehen, Sprint, Rutschen, Landen, Rückstoß, Waffenwechsel, Durchladen und die
-- Nachlade-Bewegung (Dauer = echte Nachladezeit). Rechnet nur Lagen aus – geschossen, gezählt und geladen wird in Waffe.luau.
local H = {}

-- Feder: zieht einen Wert (hier drei auf einmal) weich zum Ziel, schwingt kurz nach
type Feder = { p: Vector3, v: Vector3, hart: number, daempf: number }
local function feder(hart: number, daempf: number): Feder
	return { p = Vector3.zero, v = Vector3.zero, hart = hart, daempf = daempf }
end
local function schritt(f: Feder, ziel: Vector3, dt: number)
	local n = math.clamp(math.ceil(dt / 0.012), 1, 5) -- kleine Schritte: bleibt auch bei wenigen Bildern je Sekunde ruhig
	local d = math.min(dt, 0.06) / n
	for _ = 1, n do
		f.v += ((ziel - f.p) * f.hart - f.v * f.daempf) * d
		f.p += f.v * d
	end
end
local function weich(x: number): number
	local c = math.clamp(x, 0, 1)
	return c * c * (3 - 2 * c)
end
-- 0 → 1 zwischen a und b
local function rampe(f: number, a: number, b: number): number return weich((f - a) / (b - a)) end
-- steigt a → b, bleibt oben, fällt c → d
local function tal(f: number, a: number, b: number, c: number, d: number): number return rampe(f, a, b) * (1 - rampe(f, c, d)) end
H.tal = tal

type Gelenk = { weld: Weld, ruhe: CFrame, bewegt: boolean }
local gelenke: { [string]: Gelenk } = {}
local patronen: { BasePart } = {}
local patroneSichtbar = false
local stoss, dreh = feder(170, 17), feder(190, 16) -- Rückstoß: Ort und Drehung
local zug, last = feder(120, 15), feder(150, 13) -- Nachziehen beim Umsehen; Landestoß und Sprung
local art, ladeArt, repetierer = "blaster", "mag", false
local zielPos = Vector3.new(0, 0.45, 0)
local huefte = CFrame.new(0.56, -0.98, -1.25)
local schussZeit, schussTakt = -9, 1
local ausgeworfen = true
local wechselAb = -9
local ladeAb, ladeDauer, ladeStueck = -1, 1, 1
local ladeVor = 0
local phase, atem = 0, 0
local sprintT, rutschT, duckT = 0, 0, 0
local letzter: CFrame? = nil
H.auswerfen = nil :: (() -> ())? -- Rückruf: jetzt fliegt die Hülse
H.WECHSEL = 0.3 -- so lange kommt eine neue Waffe hoch (Sekunden)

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
	local kurz = art == "pistol" or art == "deagle" or art == "blaster"
	huefte = (if kurz then CFrame.new(0.55, -0.9, -1.5) elseif art == "rpg" then CFrame.new(0.62, -1.12, -1.3) else CFrame.new(0.56, -0.98, -1.25)) * CFrame.Angles(0, 0.055, 0)
	schussZeit = -9
	ausgeworfen = true
	ladeAb = -1
end
function H.ziehen() wechselAb = os.clock() end
function H.teile(): number -- bewegliche Gruppen, für die Prüfungen
	local n = 0
	for _ in gelenke do n += 1 end
	return n
end
function H.gelenk(name: string): Weld?
	local g = gelenke[name]
	return if g then g.weld else nil
end

-- wucht = Rückstoßwert der Waffe, takt = Sekunden bis zum nächsten möglichen Schuss
function H.schuss(wucht: number, takt: number, ruhig: number)
	schussZeit = os.clock()
	schussTakt = takt
	ausgeworfen = false
	local w = (0.55 + 0.45 * wucht) * ruhig
	stoss.v += Vector3.new((math.random() - 0.5) * 0.7, 0.35, 3.1) * w
	dreh.v += Vector3.new(2.3, (math.random() - 0.5) * 1.3, (math.random() - 0.5) * 2) * w
end
function H.laden(dauer: number, stueck: number)
	ladeAb = os.clock()
	ladeDauer = math.max(0.1, dauer)
	ladeStueck = math.clamp(stueck, 1, 8)
	ladeVor = 0
end
function H.ladenEnde() ladeAb = -1 end
function H.landen(stark: number)
	last.v += Vector3.new(0, -4.6 * stark, 0)
	dreh.v += Vector3.new(-1.5 * stark, 0, 0.5 * stark)
end
-- Landestoß für die Kamera (Bogenmaß nach unten)
function H.nicken(): number return math.clamp(last.p.Y, -0.3, 0.3) * 0.11 end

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

export type Lage = { t: number, tempo: number, fall: number, seit: number, sprint: boolean, rutscht: boolean, duckt: boolean, leer: boolean, fern: boolean }

-- Gibt die Lage der Waffe im Raum der Kamera zurück und stellt die beweglichen Teile
function H.bild(dt: number, blick: CFrame, l: Lage): CFrame
	local jetzt = os.clock()
	local t = l.t
	local frei = 1 - t -- beim Zielen ist fast alles ruhig
	-- 1) Nachziehen: Wie weit hat sich der Blick seit dem letzten Bild gedreht?
	local dx, dy = 0, 0
	local vor = letzter
	if vor then
		local v = blick.LookVector
		dx = math.clamp(v:Dot(vor.RightVector), -0.25, 0.25) / math.max(dt, 0.004)
		dy = math.clamp(v:Dot(vor.UpVector), -0.25, 0.25) / math.max(dt, 0.004)
	end
	letzter = blick
	schritt(zug, Vector3.new(math.clamp(-dx * 0.015, -0.11, 0.11), math.clamp(-dy * 0.015, -0.09, 0.09), 0), dt)
	schritt(stoss, Vector3.zero, dt)
	schritt(dreh, Vector3.zero, dt)
	schritt(last, Vector3.new(0, math.clamp(-l.fall * 0.0022, -0.09, 0.09), 0), dt)
	local laedt = ladeAb >= 0
	-- 2) Haltungen gleiten ineinander
	sprintT += ((if l.sprint and not laedt then 1 else 0) - sprintT) * math.min(1, dt * (if l.sprint then 9 else 16)) -- beim Schießen schnell wieder oben
	rutschT += ((if l.rutscht then 1 else 0) - rutschT) * math.min(1, dt * 12)
	duckT += ((if l.duckt then 1 else 0) - duckT) * math.min(1, dt * 10)
	-- 3) Schwanken: Acht beim Laufen, leises Atmen im Stand
	local gang = math.clamp(l.tempo / 17, 0, 1.4)
	phase += dt * (if gang > 0.05 then 5.5 + gang * 5 else 0)
	atem += dt
	local ausschlag = gang * (1 - 0.88 * t) * (1 - 0.85 * rutschT) * (1 + 0.8 * sprintT)
	local ox = math.sin(phase) * 0.034 * ausschlag + math.sin(atem * 0.9) * 0.004 * frei
	local oy = -math.abs(math.cos(phase)) * 0.03 * ausschlag + math.sin(atem * 1.7) * 0.005 * frei
	local z = 1 - 0.8 * t
	local ort = Vector3.new(ox, oy, 0) + zug.p * z + last.p * z
	local rx = zug.p.Y * 1.1 * z + last.p.Y * 0.5 * z
	local ry = -zug.p.X * 1.3 * z
	local rz = -zug.p.X * 1.5 * z + math.sin(phase) * 0.018 * ausschlag - math.clamp(l.seit, -1, 1) * 0.045 * frei
	-- 4) Sprint: Waffe quer vor die Brust und tiefer · Rutschen: weit gekippt · Ducken: leicht angelegt
	local s = sprintT * frei
	ort += Vector3.new(-0.16, -0.12, 0.16) * s + Vector3.new(-0.1, -0.04, 0.06) * rutschT * frei + Vector3.new(-0.05, 0.03, 0.05) * duckT * frei
	rx += -0.2 * s + 0.06 * rutschT * frei
	ry += 0.62 * s
	rz += 0.2 * s + 0.4 * rutschT * frei + 0.09 * duckT * frei
	-- 5) Rückstoß
	local rk = 1 - 0.5 * t
	ort += stoss.p * rk
	rx += dreh.p.X * rk
	ry += dreh.p.Y * rk * 0.7
	rz += dreh.p.Z * rk
	-- 6) Waffenwechsel: Die neue Waffe kommt von unten hoch
	local hoch = 1 - weich((jetzt - wechselAb) / H.WECHSEL)
	if hoch > 0 then
		ort += Vector3.new(0.05, -0.95, 0.1) * hoch
		rx += -0.9 * hoch
		rz += 0.25 * hoch
	end

	-- 7) Bewegliche Teile: Verschluss, Pumpe, Magazin, linke Hand …
	local zurueck = 0 -- Verschluss (0 vorn … 1 hinten)
	local heben = 0 -- Kammerstengel
	local pumpe = 0
	local seit = jetzt - schussZeit
	if repetierer then
		-- Nach jedem Schuss von Hand durchladen; fertig, bevor der nächste Schuss möglich ist
		local p = (seit - 0.14) / math.clamp(schussTakt * 0.62, 0.25, 0.8)
		if p > 0 and p < 1 and not laedt then
			if art == "shotgun" then
				pumpe = tal(p, 0.05, 0.38, 0.5, 0.88)
				zurueck = pumpe
			else
				heben = tal(p, 0, 0.2, 0.8, 1)
				zurueck = tal(p, 0.2, 0.42, 0.55, 0.8)
			end
			local k = math.sin(p * math.pi) * frei
			rz += -0.12 * k
			rx += 0.05 * k
			ort += Vector3.new(-0.02, -0.03, 0.05) * k
		end
		if p >= 0.4 and not ausgeworfen then
			ausgeworfen = true
			if H.auswerfen then H.auswerfen() end
		end
	else
		if seit < 0.08 then zurueck = math.sin(math.clamp(seit / 0.08, 0, 1) * math.pi) end
		if not ausgeworfen then
			ausgeworfen = true
			if H.auswerfen then H.auswerfen() end
		end
		if l.leer and (art == "pistol" or art == "deagle") and not laedt and seit > 0.03 then zurueck = 1 end -- leer geschossen: Schlitten bleibt hinten
	end

	local hand: Vector3? = nil -- Versatz der linken Hand
	local handR = 0
	local mag: Vector3? = nil
	local magR = 0
	local deckel = 0
	local rakete: Vector3? = if l.leer and not laedt and seit > 0.02 then Vector3.new(0, -60, 0) else nil -- abgefeuert: Der Gefechtskopf ist weg
	local patrone: Vector3? = nil
	if laedt then
		local f = math.clamp((jetzt - ladeAb) / ladeDauer, 0, 1)
		local hR = ruheOrt("HandL", Vector3.new(0, 0.3, -1))
		-- Waffe hebt und kippt sich, damit man das Magazin sieht
		local k = tal(f, 0, 0.12, 0.87, 1)
		ort += Vector3.new(-0.12, 0.16, 0.05) * k
		rx += 0.2 * k
		ry += 0.12 * k
		rz += -0.42 * k
		local function ruck(bei: number, kraft: number)
			if ladeVor < bei and f >= bei then
				last.v += Vector3.new(0, kraft, 0)
				dreh.v += Vector3.new(kraft * 0.9, 0, -kraft * 0.8)
			end
		end
		if ladeArt == "einzeln" then
			-- Patrone für Patrone von unten einschieben, dann durchladen
			local von, bis = 0.12, 0.82
			local g = (f - von) / (bis - von) * ladeStueck
			local anteil = tal(f, 0.05, von, bis, 0.88)
			local pR = ruheOrt("Patrone", Vector3.new(0, 0.14, -0.4))
			local tief = Vector3.new(-0.25, -0.75, 0.25)
			if f > von and f < bis then
				local q = g % 1
				local weg = tief * (1 - rampe(q, 0.05, 0.6)) -- hoch zur Ladeöffnung …
				local rein = Vector3.new(0, 0.14, -0.12) * rampe(q, 0.6, 0.8) -- … und hinein
				patrone = weg + rein
				if q > 0.82 then
					patrone = nil
					weg = tief * rampe(q, 0.84, 1) -- nächste Patrone holen
				end
				hand = (pR + Vector3.new(0, -0.1, 0.05) - hR) * anteil + weg + rein
				for i = 1, ladeStueck do ruck(von + (bis - von) * (i - 0.25) / ladeStueck, 0.7) end
			else
				hand = (pR + tief - hR) * anteil
			end
			if art == "shotgun" then
				pumpe = tal(f, 0.88, 0.92, 0.93, 0.97)
				zurueck = pumpe
			else
				heben = tal(f, 0.85, 0.88, 0.95, 0.98)
				zurueck = tal(f, 0.88, 0.91, 0.92, 0.95)
			end
			ruck(0.9, 1)
		elseif ladeArt == "rakete" then
			-- Neuer Gefechtskopf von unten vor das Rohr und hinein
			local rR = ruheOrt("Rakete", Vector3.new(0, 0.62, -1.7))
			local unten, davor = Vector3.new(-0.35, -1.7, 0.1), Vector3.new(0, 0, -0.75)
			local wo = if f < 0.22 then Vector3.new(0, -60, 0) else unten:Lerp(davor, rampe(f, 0.24, 0.55)) * (1 - rampe(f, 0.58, 0.74))
			rakete = wo
			local an = tal(f, 0.08, 0.22, 0.76, 0.88)
			hand = (rR + Vector3.new(0, -0.3, -0.3) + (if f < 0.22 then unten else wo) - hR) * an
			rx += -0.12 * k
			ruck(0.73, 1.4)
		else
			-- Magazin raus, neues rein, Verschluss durchziehen
			local mR = ruheOrt("Magazin", Vector3.new(0, 0, -0.5))
			local weit = Vector3.new(-0.18, -1.55, 0.3)
			local raus, rein = rampe(f, 0.17, 0.31), rampe(f, 0.44, 0.62)
			mag = weit * (raus * (1 - rein))
			magR = raus * (1 - rein) * 0.5
			local zumMag, zumHebel = tal(f, 0.05, 0.16, 0.66, 0.74), tal(f, 0.7, 0.77, 0.87, 0.95)
			local m = (mR + Vector3.new(0, -0.32, 0) + mag - hR) * zumMag
			local vR = ruheOrt("Verschluss", Vector3.new(0, 0.55, -0.2))
			zurueck = math.max(if l.leer and (art == "pistol" or art == "deagle") and f < 0.78 then 1 else 0, tal(f, 0.77, 0.82, 0.84, 0.88))
			local v = vR + Vector3.new(-0.12, -0.02, 0.05 + 0.22 * zurueck) - hR
			hand = m:Lerp(v, zumHebel)
			handR = zumHebel * -0.5
			if ladeArt == "gurt" then deckel = tal(f, 0.06, 0.16, 0.64, 0.72) end
			ruck(0.18, -0.8)
			ruck(0.61, 1.3)
			ruck(0.87, 1)
		end
		ladeVor = f
	end
	if pumpe > 0 then hand = (hand or Vector3.zero) + Vector3.new(0, 0, 0.42 * pumpe) end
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
	setze("Magazin", if mag then CFrame.new(mag) * CFrame.Angles(magR * 0.35, 0, magR * 0.3) else nil)
	if deckel > 0 then
		local a = Vector3.new(0, 0.63, -0.18) -- Scharnier hinten
		setze("Deckel", CFrame.new(a) * CFrame.Angles(1.15 * deckel, 0, 0) * CFrame.new(-a))
	else
		setze("Deckel", nil)
	end
	setze("Rakete", if rakete then CFrame.new(rakete) else nil)
	setze("Patrone", if patrone then CFrame.new(patrone) else nil)
	zeigePatrone(patrone ~= nil)
	setze("HandL", if hand then CFrame.new(hand) * CFrame.Angles(0, handR, 0) else nil)

	-- 8) Von der Hüfte vor das Auge: Der Punkt „Ziel“ rückt genau in die Bildmitte; gedreht wird dann um ihn
	local ziel = CFrame.new(Vector3.new(0, 0, if l.fern then -1 else -1.25) - zielPos)
	local lage = if t > 0 then huefte:Lerp(ziel, t) else huefte
	local punkt = zielPos * t
	return CFrame.new(ort) * lage * CFrame.new(punkt) * CFrame.Angles(rx, ry, rz) * CFrame.new(-punkt)
end

-- Neues Leben oder Kamera umgesetzt: alles beruhigen
function H.ruhe()
	letzter = nil
	for _, f in { stoss, dreh, zug, last } do
		f.p = Vector3.zero
		f.v = Vector3.zero
	end
	sprintT, rutschT, duckT = 0, 0, 0
	if os.clock() - schussZeit > schussTakt then ausgeworfen = true end -- keine verspätete Hülse
end

return H
