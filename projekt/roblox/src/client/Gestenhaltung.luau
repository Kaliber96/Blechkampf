--!strict
-- Gestenhaltung: die Bewegung jedes Emotes als reine Rechnung (Zeit → Haltung). Keine Figuren, keine Instanzen: Gestenwerk.luau macht daraus Gelenke,
-- Gestenbild.luau Bilder für die Leiste, tests/gesten.sh prüft sie. Nur Zahlen, nur Zeit – darum gleich bei 30 und bei 144 Bildern je Sekunde.
--
-- Maße in Studs bei Größe 1, Ursprung in der Mitte der Figur: y = −2,3 ist der Boden, −z ist vorn. Winkel in Bogenmaß:
--   n < 0 beugt nach vorn, g > 0 dreht nach links, r > 0 neigt nach links.
--   ganzer Körper x y z n g r um den Punkt in Höhe p · Hüfte hx hy hz hn hg hr · Brust gegen die Hüfte rn rg rr · Kopf gegen die Brust kn kg kr
--   Arm: Stelle der Faust (a = nach außen, y, z) im Raum der Brust (w = 1: im Raum der Wurzel, also fest am Boden), pa py pz = dorthin zeigt der Ellbogen.
--        b = 1: schwingt im Bogen außen um die Schulter · direkt = Drehung der Schulter selbst, e = Beugung des Ellbogens (die Welle durch die Arme)
--   Fuß: a = nach außen, z, h = Höhe über dem Boden, k > 0 Ferse hoch, g = Spitze nach außen, q = kippt nach außen, kn = Knie nach außen, w = 1: bleibt am Boden, auch wenn sich der ganze Körper dreht
-- Federn statt Kurven: Jede Strecke läuft sanft an, schwingt über und pendelt ein. Ausholen ist ein eigener kleiner Weg in die Gegenrichtung.
local H = {}

export type Arm = { a: number, y: number, z: number, w: number, pa: number, py: number, pz: number, direkt: CFrame?, e: number, b: number }
export type Fuss = { a: number, z: number, h: number, k: number, g: number, q: number, kn: number, w: number }
export type Frei = { w: number, x: number, y: number, z: number, n: number, g: number, r: number }
export type Haltung = {
	x: number, y: number, z: number, n: number, g: number, r: number, p: number, hx: number, hy: number, hz: number, hn: number, hg: number, hr: number,
	rn: number, rg: number, rr: number, kn: number, kg: number, kr: number, an: number, ar: number, auge: number, aR: Arm, aL: Arm, fR: Fuss, fL: Fuss,
	freiK: Frei, freiR: Frei, freiA: Frei, freiB: Frei, -- abgefallene Teile: Kopf, Brust, rechter und linker Arm (w = 1: liegt lose im Raum der Wurzel)
}
export type Marke = { t: number, was: string, an: string?, ort: Vector3?, zu: Vector3?, n: number?, weit: number?, farbe: Color3?, ton: string?, hoehe: number?, laut: number?, einmal: boolean? }
-- dauer: ein Durchgang; halt: läuft weiter, bis man sich bewegt; ein, aus: weicher Anfang und weiches Ende; bild: typischer Augenblick für das Bild in der Leiste;
-- blick: von so weit links sieht das Bild ihn an (Bogenmaß); geht: wandert vom Platz – auf dem Siegertreppchen und im Bild läuft er auf der Stelle;
-- zeug: Gerät aus Licht (Gesteneffekt.ZEUG) von zeugVon bis zeugBis; marken: Staub, Funken, Töne – mit periode jede Runde wieder, gezählt ab „ab“
export type Emote = { dauer: number, halt: boolean?, ein: number, aus: number, bild: number, blick: number?, geht: boolean?, f: (Haltung, number) -> (), zeug: string?, zeugVon: number?, zeugBis: number?, marken: { Marke }?, periode: number?, ab: number? }

local PI, ZPI = math.pi, 2 * math.pi
local sin, cos, exp, clamp, floor, max, min, sqrt, abs = math.sin, math.cos, math.exp, math.clamp, math.floor, math.max, math.min, math.sqrt, math.abs
local V3, WINKEL = Vector3.new, CFrame.Angles
local rgb = Color3.fromRGB
local GOLD, ORANGE, WEISS, CYAN = rgb(255, 200, 60), rgb(255, 140, 48), rgb(244, 247, 255), rgb(61, 252, 255)

local function frei(): Frei return { w = 0, x = 0, y = 0, z = 0, n = 0, g = 0, r = 0 } end
function H.neu(): Haltung
	local function arm(): Arm return { a = 0, y = 0, z = 0, w = 0, pa = 0, py = 0, pz = 0, direkt = nil, e = 0, b = 0 } end
	local function fuss(): Fuss return { a = 0, z = 0, h = 0, k = 0, g = 0, q = 0, kn = 0, w = 0 } end
	local p: any = { aR = arm(), aL = arm(), fR = fuss(), fL = fuss(), freiK = frei(), freiR = frei(), freiA = frei(), freiB = frei() }
	return H.ruhe(p)
end
-- Alles auf „steht locker da“
function H.ruhe(P: Haltung): Haltung
	P.x, P.y, P.z, P.n, P.g, P.r, P.p = 0, 0, 0, 0, 0, 0, 0
	P.hx, P.hy, P.hz, P.hn, P.hg, P.hr = 0, -0.07, 0, 0, 0, 0
	P.rn, P.rg, P.rr, P.kn, P.kg, P.kr, P.an, P.ar, P.auge = 0, 0, 0, 0, 0, 0, 0, 0, 1
	for _, a in { P.aR, P.aL } do
		a.a, a.y, a.z, a.w, a.pa, a.py, a.pz, a.direkt, a.e, a.b = 1.1, -0.68, -0.38, 0, 0.55, -0.35, 0.8, nil, 0, 0
	end
	for i, f in { P.fR, P.fL } do
		f.a, f.z, f.h, f.k, f.g, f.q, f.kn, f.w = 0.4, if i == 1 then 0.1 else -0.12, 0, 0, 0.08, 0, 0.1, 0
	end
	P.freiK.w, P.freiR.w, P.freiA.w, P.freiB.w = 0, 0, 0, 0
	return P
end

-- ---------- Werkzeug ----------
local function weich(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function misch(a: number, b: number, k: number): number return a + (b - a) * k end
-- Antwort einer Feder auf einen Sprung von 0 auf 1: w = wie schnell, z = wie gedämpft (klein: schwingt über)
local function stufe(x: number, w: number, z: number): number
	if x <= 0 then return 0 end
	local q = z * w
	if x * q > 9 then return 1 end
	local wd = w * sqrt(1 - z * z)
	return 1 - exp(-q * x) * (cos(wd * x) + q / wd * sin(wd * x))
end
-- Spur: fängt bei v an und geht ab jeder Zeit t zum nächsten Wert: spur(s, w, z, v, t1, v1, t2, v2 …)
local function spur(s: number, w: number, z: number, v: number, ...: number): number
	local alt = v
	for i = 1, select("#", ...), 2 do
		local t, neu = select(i, ...)
		if s <= t then break end
		v += (neu - alt) * stufe(s - t, w, z)
		alt = neu
	end
	return v
end
-- Dasselbe im Kreis: wiederholt sich alle T Sekunden ohne Naht
local function runde(s: number, T: number, w: number, z: number, ...: number): number
	local n = select("#", ...)
	local v: number = (select(n, ...))
	local alt, u = v, s % T
	for i = 1, n, 2 do
		local t, neu = select(i, ...)
		v += (neu - alt) * (stufe(u - t, w, z) + stufe(u + T - t, w, z))
		alt = neu
	end
	return v
end
-- Hüllkurve: 0 → 1 ab „an“, 1 → 0 ab „ab“
local function huelle(s: number, an: number, ab: number, ein: number, aus: number): number return weich((s - an) / ein) * (1 - weich((s - ab) / aus)) end
-- Flug: Höhe einer Wurfparabel, die bei t0 beginnt und d Sekunden dauert
local function flug(s: number, t0: number, d: number, h: number): number
	local u = (s - t0) / d
	return if u > 0 and u < 1 then 4 * h * u * (1 - u) else 0
end
local function hand(a: Arm, x: number, y: number, z: number) a.a, a.y, a.z = x, y, z end
local function pol(a: Arm, x: number, y: number, z: number) a.pa, a.py, a.pz = x, y, z end
local function polHin(a: Arm, k: number, x: number, y: number, z: number) a.pa, a.py, a.pz = misch(a.pa, x, k), misch(a.py, y, k), misch(a.pz, z, k) end
-- rund um die Zeit t schwingt der Arm im Bogen außen vor der Schulter herum (k = wie weit)
-- von = 1: kommt von hinten unten, −1: von hinten oben; dann geht auch der Ellbogen mit herum
local function bogen(a: Arm, s: number, t: number, k: number?, von: number?)
	local b = huelle(s, t - 0.15, t + 0.06, 0.1, 0.1)
	a.b = max(a.b, (k or 1) * b)
	if von then polHin(a, b, if von > 0 then 0.5 else 0.3, 0.6 * von, 0.65) end
end
-- Fuß dreht auf dem Ballen: Die Spitze bleibt, die Ferse geht herum
local function ballen(f: Fuss, g: number)
	f.a += 0.5 * (sin(f.g) - sin(g))
	f.z += 0.5 * (cos(g) - cos(f.g))
	f.g = g
end
-- beide Hände spiegelgleich
local function haende(P: Haltung, x: number, y: number, z: number)
	hand(P.aR, x, y, z)
	hand(P.aL, x, y, z)
end
local function pole(P: Haltung, x: number, y: number, z: number)
	pol(P.aR, x, y, z)
	pol(P.aL, x, y, z)
end
-- von der jetzigen Stelle mit Anteil k zu einer neuen
local function hin(a: Arm, k: number, x: number, y: number, z: number) a.a, a.y, a.z = misch(a.a, x, k), misch(a.y, y, k), misch(a.z, z, k) end
local function fuss(f: Fuss, a: number, z: number, h: number?, k: number?) f.a, f.z, f.h, f.k = a, z, h or 0, k or 0 end
local function fussHin(f: Fuss, k: number, a: number, z: number, h: number, kipp: number) f.a, f.z, f.h, f.k = misch(f.a, a, k), misch(f.z, z, k), misch(f.h, h, k), misch(f.k, kipp, k) end
-- Schritte im Takt: Der Fuß steht fest, hebt ab t für d Sekunden ab und setzt an der neuen Stelle auf: schritte(f, s, T, d, hub, t1, a1, z1, t2, a2, z2 …)
local function schritte(f: Fuss, s: number, T: number, d: number, hub: number, ...: number)
	local n = select("#", ...)
	local u = s % T
	local _, a0, z0 = select(n - 2, ...)
	local t1, a1, z1 = -T, a0, z0
	local vorA, vorZ = a0, z0
	for i = 1, n, 3 do
		local t, a, z = select(i, ...)
		if u < t then break end
		vorA, vorZ = a1, z1
		t1, a1, z1 = t, a, z
	end
	if t1 < 0 then
		-- noch der letzte Schritt der Runde davor
		t1 = (select(n - 2, ...)) - T
		if n >= 6 then _, vorA, vorZ = select(n - 5, ...) end
	end
	local m = clamp((u - t1) / d, 0, 1)
	local e = weich(m)
	f.a, f.z = misch(vorA, a1, e), misch(vorZ, z1, e)
	f.h += hub * sin(PI * m)
	f.k += 0.45 * sin(PI * m) * (1 - m)
end
-- Absprung, Flug, Landung: Hüfte geht zum Ausholen tief, streckt sich, federt nach dem Aufkommen. tief > 0
local function sprung(P: Haltung, s: number, t0: number, d: number, h: number, tief: number)
	P.y += flug(s, t0, d, h)
	P.hy += spur(s, 20, 0.62, 0, t0 - 0.26, -tief, t0 - 0.07, 0.02, t0 + d - 0.05, -tief * 0.9, t0 + d + 0.13, 0)
end
-- Beine in der Luft: k = Anteil (0 am Boden, 1 oben)
local function inLuft(s: number, t0: number, d: number): number
	local u = (s - t0) / d
	return if u > 0 and u < 1 then sin(PI * u) ^ 0.8 else 0
end

local L: { [string]: Emote } = {}
H.LISTE = L
H.HULA = 7.6 -- Umdrehungen des Reifens (Bogenmaß je Sekunde)
function H.hulaHoch(s: number): number return 0.55 * weich((s % 7.5 - 4.2) / 0.7) * (1 - weich((s % 7.5 - 6.3) / 0.7)) end -- zwischendurch wandert er die Brust hinauf

-- ==================== Die acht von früher, neu gemacht ====================

-- Winken: holt aus, der Arm fliegt hoch, der Körper lehnt sich dagegen, die Hand winkt aus dem Ellbogen, die andere stützt sich in die Hüfte
L.winken = { dauer = 2.8, ein = 0.16, aus = 0.3, bild = 1.02, f = function(P: Haltung, s: number)
	local an = huelle(s, 0.4, 2.1, 0.25, 0.25)
	local w = sin((s - 0.42) * 15.7) * an
	local spaet = sin((s - 0.5) * 15.7) * an
	local R, l = P.aR, P.aL
	hand(R, spur(s, 15, 0.55, 1.1, 0.16, 1.68, 2.25, 1.1) + 0.46 * w, spur(s, 15, 0.55, -0.68, 0.02, -0.86, 0.16, 1.84, 2.25, -0.68) - 0.16 * w * w, spur(s, 15, 0.6, -0.38, 0.02, -0.1, 0.16, -0.3, 2.25, -0.38))
	bogen(R, s, 0.25)
	bogen(R, s, 2.34)
	local hoch = spur(s, 15, 0.7, 0, 0.16, 1, 2.25, 0)
	polHin(R, hoch, 1, -0.8, 0.25)
	local huefte = spur(s, 14, 0.7, 0, 0.1, 1, 2.2, 0)
	hin(l, huefte, 0.86, -0.4, -0.1)
	polHin(l, huefte, 1, 0.05, 0.25)
	P.hx = -0.15 * hoch + 0.035 * spaet
	P.hy += spur(s, 16, 0.55, 0, 0.02, -0.14, 0.18, 0.02, 2.2, -0.05, 2.42, 0) - 0.03 * w * w
	P.hr = -0.07 * hoch
	P.rr = 0.2 * hoch + 0.05 * spaet
	P.rg = spur(s, 12, 0.6, 0, 0.02, -0.18, 0.18, 0.2, 2.25, 0)
	P.kr = -0.24 * hoch - 0.06 * spaet
	P.kg = -0.16 * hoch
	P.kn = 0.1 * hoch + 0.05 * sin(s * 7.8) * an
	P.fR.k = 0.5 * hoch * (0.7 + 0.3 * w)
	P.fR.kn = 0.1 + 0.25 * hoch
end }

-- Tanzen: Seitschritt mit Nachsetzen. Erst stößt die Faust über Kreuz nach oben, dann rollen die Hände umeinander. Takt: zwei Schläge je Sekunde
L.tanz = { dauer = 4, halt = true, ein = 0.25, aus = 0.3, bild = 0.28, periode = 1, marken = { { t = 0.02, was = "ton", ton = "fx_tief", hoehe = 1.9, laut = 0.12 }, { t = 0.52, was = "ton", ton = "fx_anlegen", hoehe = 1.4, laut = 0.07 } }, f = function(P: Haltung, s: number)
	local tief = (0.5 + 0.5 * cos(ZPI * (s * 2 - 0.12))) ^ 1.4
	local rollt = runde(s, 4, 11, 0.8, 0, 0, 2, 1)
	local quer = runde(s, 2, 8.5, 0.75, 0, 1, 1, -1)
	P.hy = -0.08 - 0.17 * tief
	P.hx = 0.36 * quer
	P.hr = -0.15 * runde(s, 2, 13, 0.55, 0.06, 1, 1.06, -1)
	P.hg = -0.2 * quer
	schritte(P.fR, s, 2, 0.28, 0.2, 0, 0.78, 0.06, 1.5, -0.06, 0.1)
	schritte(P.fL, s, 2, 0.28, 0.2, 0.5, -0.06, 0.1, 1, 0.78, 0.06)
	for i, f in { P.fR, P.fL } do f.k += 0.35 * runde(s, 2, 16, 0.7, if i == 1 then 1.7 else 0.7, 1, if i == 1 then 2 else 1, 0) end -- nachgesetzt wird nur mit der Spitze
	local r1, l1 = runde(s, 2, 17, 0.5, 0.02, 1, 0.5, 0), runde(s, 2, 17, 0.5, 1.02, 1, 1.5, 0)
	local phi = s * ZPI * 1.5
	for i, a in { P.aR, P.aL } do
		local k = if i == 1 then r1 else l1
		local w = phi + (if i == 1 then 0 else PI)
		hand(a, misch(misch(0.72, 1.3, k), 0.12, rollt), misch(misch(0.2, 2.0, k), 0.42 + 0.3 * sin(w), rollt), misch(misch(-0.78, -0.25, k), -1.0 + 0.28 * cos(w), rollt))
		pol(a, 1, misch(-0.5, -0.1, rollt), misch(0.5, 0.2, rollt))
	end
	P.rn = -0.08 + 0.1 * tief - 0.08 * rollt
	P.rg = (-0.4 * (1 - rollt) + 0.28 * rollt) * runde(s, 2, 12, 0.5, 0.04, 1, 1.04, -1)
	P.rr = 0.24 * runde(s, 2, 11, 0.5, 0.05, 1, 1.05, -1) * (1 - 0.4 * rollt)
	P.kg = 0.5 * quer * (1 - rollt) * -0.4 - P.rg * 0.5
	P.kr = -0.16 * runde(s, 2, 10, 0.5, 0.14, 1, 1.14, -1)
	P.kn = 0.14 - 0.26 * (0.5 + 0.5 * cos(ZPI * (s * 2 - 0.24)))
end }

-- Jubeln: geht in die Knie, springt mit beiden Fäusten hoch, landet und hüpft noch zweimal mit
L.jubel = { dauer = 2.5, ein = 0.12, aus = 0.3, bild = 0.56, marken = { { t = 0.8, was = "staub", n = 5 }, { t = 0.34, was = "funken", an = "armR", ort = V3(1.04, -0.1, -0.6), n = 6, farbe = GOLD }, { t = 0.36, was = "funken", an = "armL", ort = V3(-1.04, -0.1, -0.6), n = 6 },
	{ t = 0.3, was = "ton", ton = "sprung", hoehe = 1.2, laut = 0.2 }, { t = 0.8, was = "ton", ton = "landung", hoehe = 1.2, laut = 0.18 } }, f = function(P: Haltung, s: number)
	sprung(P, s, 0.32, 0.46, 0.95, 0.42)
	sprung(P, s, 1.12, 0.32, 0.36, 0.2)
	sprung(P, s, 1.66, 0.32, 0.36, 0.2)
	local luft, klein = inLuft(s, 0.32, 0.46), max(inLuft(s, 1.12, 0.32), inLuft(s, 1.66, 0.32))
	for i, f in { P.fR, P.fL } do
		f.a += 0.34 * luft + 0.06 * klein
		f.h = 0.36 * luft + 0.16 * klein
		f.k = 0.9 * luft + 0.5 * klein + spur(s, 20, 0.7, 0, 0.22, 0.5, 0.34, 0)
		f.z += (if i == 1 then 0.25 else 0.05) * luft
		f.kn = 0.15 + 0.5 * luft
	end
	local pump = spur(s, 19, 0.5, 0, 0.9, -1, 1.1, 0.15, 1.42, -1, 1.64, 0.15, 1.96, 0)
	for i, a in { P.aR, P.aL } do
		local d = if i == 1 then 0 else 0.03
		hand(a, spur(s - d, 16, 0.5, 1.1, 0.06, 1.15, 0.24, 1.2, 2.1, 1.1), spur(s - d, 16, 0.5, -0.68, 0.06, -0.75, 0.24, 2.0, 2.1, -0.68) + 0.7 * pump, spur(s - d, 16, 0.55, -0.38, 0.05, 0.5, 0.24, -0.2, 2.1, -0.38) + 0.2 * pump)
		pol(a, 1, spur(s, 14, 0.8, -0.35, 0.24, -0.9, 2.1, -0.35), 0.4)
		bogen(a, s - d, 0.32, 1, 1)
		bogen(a, s - d, 2.2)
	end
	P.rn = spur(s, 15, 0.55, 0, 0.05, -0.42, 0.24, 0.16, 0.78, -0.16, 0.95, 0.06, 2.1, 0)
	P.kn = spur(s, 13, 0.55, 0, 0.08, -0.1, 0.28, 0.3, 0.8, -0.05, 1, 0.2, 2.1, 0)
	P.rr = 0.1 * spur(s, 12, 0.5, 0, 1.1, 1, 1.64, -1, 2.1, 0)
	P.kr = -P.rr * 1.2
end }

-- Verbeugen: der Fuß zieht im Bogen nach hinten, die Hand beschreibt einen großen Kreis bis vor den Bauch, die andere geht hinter den Rücken; unten bleibt er kurz und schaut auf
L.verbeugen = { dauer = 3.2, ein = 0.2, aus = 0.35, bild = 1.25, blick = 0.85, f = function(P: Haltung, s: number)
	local tief = spur(s, 7.5, 0.82, 0, 0.1, -0.1, 0.55, 1, 2.0, 0)
	local zieht = weich((s - 0.35) / 0.5) * (1 - weich((s - 2.25) / 0.45))
	fussHin(P.fR, zieht, 0.5, 0.78, 0.06 * sin(PI * zieht), 0.55)
	P.fR.g, P.fR.kn = 0.08 + 0.35 * zieht, 0.1 + 0.3 * zieht
	P.hy += -0.42 * max(0, tief) + 0.05 * sin(PI * clamp(s / 0.5, 0, 1))
	P.hz = 0.3 * tief
	P.hn = -0.5 * tief
	P.hg = -0.16 * zieht
	P.rn = -0.72 * tief
	P.rg = 0.14 * tief
	-- Kreis der rechten Hand: außen hoch, über den Kopf, vor den Bauch
	local u = clamp((s - 0.12) / 0.95, 0, 1)
	local kreis = weich(u)
	local weg = 1 - weich((s - 2.05) / 0.5)
	local w = -0.5 + 3.75 * kreis
	local k = huelle(s, 0.06, 2.1, 0.25, 0.55)
	hin(P.aR, k, 0.9 + 1.25 * cos(w) * (1 - 0.35 * kreis) - 0.55 * kreis, 0.45 + 1.45 * sin(w) * (1 - 0.3 * kreis) - 0.42 * kreis, -0.35 - 0.5 * kreis)
	polHin(P.aR, k * weg, 1, -0.6, 0.15)
	local hinten = spur(s, 10, 0.75, 0, 0.4, 1, 2.1, 0)
	hin(P.aL, hinten, 0.5, -0.32, 0.95)
	polHin(P.aL, hinten, 1, 0.1, 0.5)
	P.kn = -0.3 * tief + spur(s, 9, 0.7, 0, 1.35, 0.55, 1.95, 0)
	P.kr = 0.1 * spur(s, 9, 0.7, 0, 1.4, 1, 1.95, 0)
end }

-- Roboter-Tanz: Gelenk für Gelenk, hart hin, kurzes Nachzittern, stehen. Unterarme klappen gegeneinander, der Kopf fährt eine halbe Zählzeit später
L.robo = { dauer = 3.6, halt = true, ein = 0.2, aus = 0.3, bild = 0.3, periode = 0.45, marken = { { t = 0.01, was = "ton", ton = "fx_anlegen", hoehe = 0.75, laut = 0.1 } }, f = function(P: Haltung, s: number)
	local T, W, Z = 3.6, 24, 0.5
	local R, l = P.aR, P.aL
	-- rechts: hoch, runter, vor, vor, hoch, quer, runter, runter
	hand(R, runde(s, T, W, Z, 0, 1.72, 0.45, 1.72, 0.9, 1.0, 1.8, 1.72, 2.25, 0.25, 2.7, 1.72, 3.15, 1.0), runde(s, T, W, Z, 0, 1.38, 0.45, -0.14, 0.9, -0.1, 1.8, 1.38, 2.25, 0.5, 2.7, -0.14, 3.15, -0.1), runde(s, T, W, Z, 0, -0.06, 0.9, -0.72, 1.8, -0.06, 2.25, -0.9, 2.7, -0.06, 3.15, -0.72))
	pol(R, 1, runde(s, T, W, 0.9, 0, 0, 0.9, -0.4, 1.8, 0, 2.25, 0.1, 2.7, 0, 3.15, -0.4), runde(s, T, W, 0.9, 0, 0, 0.9, 0.5, 1.8, 0, 3.15, 0.5))
	hand(l, runde(s, T, W, Z, 0, 1.72, 0.45, 1.72, 0.9, 1.0, 1.35, 0.25, 1.8, 1.72, 2.7, 1.72, 3.15, 1.0), runde(s, T, W, Z, 0, -0.14, 0.45, 1.38, 0.9, -0.1, 1.35, 0.5, 1.8, -0.14, 2.25, 1.38, 3.15, -0.1), runde(s, T, W, Z, 0, -0.06, 0.9, -0.72, 1.35, -0.9, 1.8, -0.06, 3.15, -0.72))
	pol(l, 1, runde(s, T, W, 0.9, 0, 0, 0.9, -0.4, 1.35, 0.1, 1.8, 0, 3.15, -0.4), runde(s, T, W, 0.9, 0, 0, 0.9, 0.5, 1.8, 0, 3.15, 0.5))
	-- der Oberarm bleibt waagerecht stehen, der Unterarm klappt vorn herum
	for _, a in { R, l } do a.z -= 0.78 * max(0, 1 - ((a.y - 0.62) / 0.76) ^ 2) * clamp((a.a - 1.15) / 0.45, 0, 1) end
	P.rg = runde(s, T, 30, 0.6, 0, 0, 0.9, 0.55, 1.35, -0.55, 1.8, 0, 2.25, 0.5, 2.7, 0, 3.15, -0.3)
	P.rr = runde(s, T, 30, 0.6, 0, 0.24, 0.45, -0.24, 0.9, 0, 2.7, 0.24, 3.15, 0)
	P.hx = 0.13 * runde(s, T, 24, 0.7, 0, -1, 0.45, 1, 0.9, 0, 1.8, 1, 2.25, -1, 3.15, 0)
	P.hy = -0.08 + runde(s, T, 30, 0.55, 0, -0.04, 0.9, -0.3, 1.8, -0.02, 3.15, -0.36)
	P.rn = runde(s, T, 30, 0.6, 0, 0, 0.9, -0.16, 1.8, 0.05, 3.15, -0.24)
	P.kg = runde(s, T, 36, 0.6, 0.22, 0.7, 0.67, -0.7, 1.12, 0, 2.02, -0.75, 2.47, 0.75, 2.92, 0)
	P.kr = runde(s, T, 36, 0.6, 0.22, 0, 1.12, 0.24, 1.57, -0.24, 2.02, 0)
	P.kn = runde(s, T, 36, 0.6, 0.22, 0, 2.92, -0.22, 3.37, 0.14, 3.5, 0)
	P.fR.k = 0.42 * runde(s, T, 26, 0.7, 0, 1, 0.45, 0, 1.8, 0, 2.25, 1, 2.7, 0)
	P.fL.k = 0.42 * runde(s, T, 26, 0.7, 0, 0, 0.45, 1, 0.9, 0, 2.7, 1, 3.15, 0)
end }

-- Wirbelwind: holt gegen die Drehrichtung aus, dreht auf einer Fußspitze, zieht die Arme an (schneller), reckt sie hoch, öffnet sie – und ihm ist kurz schwindlig
L.wirbel = { dauer = 3.1, ein = 0.15, aus = 0.3, bild = 0.95, marken = { { t = 0.42, was = "staub", n = 7, weit = 6 }, { t = 0.95, was = "ring", weit = 8 }, { t = 1.45, was = "ring", weit = 6, farbe = WEISS }, { t = 0.38, was = "ton", ton = "fx_stoss", hoehe = 1.3, laut = 0.2 }, { t = 2.02, was = "staub", n = 5 }, { t = 2.02, was = "ton", ton = "landung", hoehe = 1.1, laut = 0.18 } }, f = function(P: Haltung, s: number)
	local holt = spur(s, 12, 0.75, 0, 0, 1, 0.34, 0)
	local u = clamp((s - 0.34) / 1.72, 0, 1)
	local dreht = huelle(s, 0.34, 1.86, 0.22, 0.2)
	P.g = 3 * ZPI * weich(u)
	P.rg = -0.75 * holt + spur(s, 9, 0.35, 0, 0.36, 0.25, 1.95, 0.5, 2.05, 0)
	P.hg = -0.35 * holt
	P.hy += spur(s, 15, 0.6, 0, 0.02, -0.4, 0.34, 0.2, 1.95, -0.34, 2.2, -0.04)
	fussHin(P.fR, dreht, 0.04, 0, 0, 0.75)
	fussHin(P.fL, dreht, 0.02, -0.22, 0.62, 0.7)
	P.fL.kn = 0.1 + 0.9 * dreht
	-- Arme: Schwung, weit, eng, hoch, weit
	for i, a in { P.aR, P.aL } do
		local x = if i == 1 then 1 else -1
		hand(a, spur(s, 13, 0.7, 1.1, 0, 1.5 - 0.9 * x, 0.34, 2.35, 0.72, 0.14, 1.2, 0.35, 1.72, 2.3, 2.5, 1.1), spur(s, 13, 0.7, -0.68, 0, 0.1, 0.34, 0.8, 0.72, 0.4, 1.2, 2.0, 1.72, 0.6, 2.5, -0.68), spur(s, 13, 0.7, -0.38, 0, -0.5 + 0.75 * x, 0.34, -0.1, 0.72, -0.95, 1.2, -0.1, 1.72, -0.2, 2.5, -0.38))
		pol(a, spur(s, 13, 0.8, 0.55, 0.34, 0.3, 0.72, 1, 1.72, 0.3), spur(s, 12, 0.8, -0.35, 0.34, -0.9, 0.72, -0.1, 1.2, -0.3, 1.72, -0.9), 0.5)
		bogen(a, s, 0.43)
	end
	-- Schwindel: Kopf und Brust kreisen aus
	local taumelt = huelle(s, 2.0, 2.65, 0.15, 0.4)
	P.rr = 0.2 * taumelt * sin(s * 9) + 0.12 * dreht
	P.rn = 0.14 * taumelt * cos(s * 9) - 0.1 * holt
	P.hx = -0.12 * taumelt * sin(s * 9 - 0.4)
	P.kr = 0.3 * taumelt * sin(s * 9 - 0.8)
	P.kn = 0.22 * taumelt * cos(s * 9 - 0.8) + 0.16 * dreht
end }

-- Luftgitarre: breiter Stand, die Linke greift drei Lagen am Hals, die Rechte schlägt durch; einmal lehnt er sich weit zurück, am Ende der Runde dreht der Arm die Windmühle
L.gitarre = { dauer = 4, halt = true, ein = 0.28, aus = 0.3, bild = 1.62, zeug = "gitarre", zeugVon = 0.12, periode = 4, marken = {
	{ t = 0, was = "ton", ton = "kling", hoehe = 0.34, laut = 0.16 }, { t = 0.5, was = "ton", ton = "kling", hoehe = 0.4, laut = 0.12 }, { t = 1, was = "ton", ton = "kling", hoehe = 0.45, laut = 0.14 }, { t = 1.5, was = "ton", ton = "kling", hoehe = 0.6, laut = 0.16 },
	{ t = 2.5, was = "ton", ton = "kling", hoehe = 0.51, laut = 0.12 }, { t = 3, was = "ton", ton = "kling", hoehe = 0.45, laut = 0.12 }, { t = 3.86, was = "ton", ton = "kling", hoehe = 0.34, laut = 0.2 }, { t = 3.88, was = "funken", an = "rumpf", ort = V3(0.3, -0.1, -1), zu = V3(0.3, 0.6, -0.7), n = 10, farbe = ORANGE } }, f = function(P: Haltung, s: number)
	local nickt = (0.5 + 0.5 * cos(ZPI * (s * 2 - 0.1))) ^ 1.6
	local zurueck = runde(s, 4, 9, 0.62, 1.4, 1, 2.35, 0)
	local muehle = huelle(s % 4, 2.95, 3.9, 0.2, 0.1) * (if s > 1 then 1 else 0)
	fuss(P.fR, 0.72, 0.22)
	fuss(P.fL, 0.72, -0.3, 0.5 * zurueck * 0.9, 0.35 * zurueck)
	P.fR.g, P.fL.g = 0.3, 0.3
	P.fL.z -= 0.35 * zurueck
	P.fR.k = 0.3 * nickt * (1 - zurueck)
	P.hy = -0.24 - 0.12 * nickt - 0.08 * zurueck
	P.hx = 0.12 * runde(s, 2, 9, 0.7, 0, 1, 1, -1) * (1 - zurueck) + 0.2 * zurueck
	P.hz = 0.16 * zurueck
	P.hg = -0.25
	P.hn = 0.12 * zurueck
	P.rn = -0.08 - 0.14 * nickt * (1 - zurueck) + 0.38 * zurueck
	P.rg = 0.12 * runde(s, 2, 10, 0.6, 0, 1, 1, -1) - 0.25 * muehle
	P.rr = -0.12 + 0.1 * zurueck - 0.1 * muehle
	local lage = runde(s, 4, 18, 0.6, 0, 1.45, 0.5, 1.1, 1, 1.5, 1.5, 0.75, 2.4, 1.2, 3, 1.5)
	hand(P.aL, -0.1 + 0.95 * lage, -0.12 + 0.31 * lage + 0.03 * sin(s * 25), -1.02)
	pol(P.aL, 0.7, -1, 0.3)
	local schlag = sin(ZPI * s * 2) * (1 - 0.6 * zurueck) + 0.8 * zurueck * sin(ZPI * s * 4) * 0.5
	hand(P.aR, 0.36 + 0.05 * schlag, -0.16 + 0.3 * schlag, -1.1)
	pol(P.aR, 1, -0.1, 0.5)
	local w = -0.6 + 6.9 * weich((s % 4 - 3.02) / 0.86)
	hin(P.aR, muehle, 1.15, 0.62 - 1.5 * cos(w), 0.1 - 1.4 * sin(w))
	P.kn = 0.1 - 0.5 * nickt * (1 - zurueck) * (1 - 0.5 * muehle) + 0.42 * zurueck
	P.kg = 0.25 + 0.1 * sin(s * PI)
	P.kr = 0.12 - 0.3 * zurueck
end }

-- Salto rückwärts: schwingt die Arme zurück, springt, hockt die Knie an die Brust, öffnet sich, federt tief – und zeigt sich (unter 1,7 Sekunden: Auf dem Treppchen kommt er zweimal)
L.salto = { dauer = 1.69, ein = 0.1, aus = 0.26, bild = 0.68, marken = { { t = 0.3, was = "staub", n = 8, weit = 5 }, { t = 0.3, was = "ton", ton = "sprung", hoehe = 1, laut = 0.25 }, { t = 1.1, was = "staub", n = 10, weit = 8 }, { t = 1.1, was = "ton", ton = "landung", hoehe = 0.9, laut = 0.3 } }, f = function(P: Haltung, s: number)
	local t0, d = 0.3, 0.8
	local u = clamp((s - t0) / d, 0, 1)
	P.p = -0.3
	P.n = ZPI * weich((u - 0.02) / 0.94)
	P.y = flug(s, t0, d, 3.7)
	P.hy += spur(s, 19, 0.6, 0, 0, -0.5, t0 - 0.1, 0.04, t0 + d - 0.04, -0.5, t0 + d + 0.2, 0)
	local hocke = weich((u - 0.12) / 0.22) * (1 - weich((u - 0.68) / 0.24))
	for i, f in { P.fR, P.fL } do
		f.k = spur(s, 20, 0.8, 0, 0.18, 0.7, t0 + 0.02, 0)
		fussHin(f, hocke, 0.36, -0.62, 0.92, 0.3)
		if u > 0 and u < 1 then f.k += 0.8 * (1 - hocke) * sin(PI * u) end
		f.kn = 0.1 + 0.15 * hocke
	end
	for _, a in { P.aR, P.aL } do
		hand(a, spur(s, 16, 0.6, 1.1, 0, 1.25, 0.2, 0.85, t0 + d - 0.05, 1.4, t0 + d + 0.1, 1.35), spur(s, 16, 0.6, -0.68, 0, -0.6, 0.2, 2.0, t0 + d - 0.05, 0.1, t0 + d + 0.1, 1.9), spur(s, 16, 0.6, -0.38, 0, 0.95, 0.2, -0.3, t0 + d - 0.05, -1.0, t0 + d + 0.1, -0.25))
		hin(a, hocke, 0.62, -0.72, -0.8)
		pol(a, 1, -0.5, 0.5)
		bogen(a, s, 0.29, 1, 1)
		bogen(a, s, 0.5)
		bogen(a, s, 0.84)
	end
	P.rn = spur(s, 15, 0.6, 0, 0, -0.5, 0.2, 0.2, t0 + 0.2, -0.35, t0 + d - 0.1, -0.4, t0 + d + 0.1, 0.14)
	P.kn = spur(s, 14, 0.6, 0, 0, 0.1, 0.2, 0.35, t0 + 0.25, -0.3, t0 + d + 0.08, 0.2)
end }

-- ==================== Neu, für alle von Anfang an ====================

-- Applaus: klatscht vor der Brust, dann holt er weit aus und klatscht vor dem Gesicht; der ganze Körper federt mit, am Ende auf den Zehen
L.applaus = { dauer = 3.2, ein = 0.18, aus = 0.3, bild = 0.5, periode = 0.25, ab = 0.3, marken = { { t = 0, was = "ton", ton = "fx_aufHolz", hoehe = 1.25, laut = 0.16 } }, f = function(P: Haltung, s: number)
	local an = huelle(s, 0.02, 2.75, 0.2, 0.3)
	local w = ZPI * (s - 0.3) * 4
	local auf = (0.5 - 0.5 * cos(w)) ^ 0.8 -- 0 = Hände zusammen
	local hoch = spur(s, 9, 0.7, 0, 1.5, 1, 2.55, 0.2)
	local quer = sin(s * 2.6)
	for i, a in { P.aR, P.aL } do
		local x = if i == 1 then 1 else -1
		hin(a, an, 0.2 + misch(0.6, 1.05, hoch) * auf + 0.16 * quer * x, misch(0.42, 0.98, hoch) + 0.14 * auf * x, misch(-1.05, -1.1 + 0.35 * auf, hoch))
		polHin(a, an, 1, misch(-0.7, -0.45, hoch), 0.2)
	end
	local feder = sin(w + 0.9)
	P.hy += (-0.07 + 0.04 * feder) * an
	P.fR.k, P.fL.k = an * 0.16 * (1 + feder) * hoch, an * 0.16 * (1 + feder) * hoch
	P.hx = -0.1 * quer * an
	P.rg = 0.24 * quer * an
	P.rn = (-0.1 + 0.16 * hoch + 0.03 * feder) * an
	P.kn = (0.1 * hoch + 0.07 * sin(w - 0.4)) * an
	P.kr = 0.14 * sin(s * 2.6 + 1) * an
	P.kg = 0.1 * quer * an
end }

-- Salut: die Hacken knallen zusammen, Brust heraus, die Hand schnellt an den Helm, zittert kurz nach, steht – und fällt zackig wieder herunter
L.salut = { dauer = 2.7, ein = 0.12, aus = 0.3, bild = 0.95, marken = { { t = 0.36, was = "ton", ton = "fx_blech", hoehe = 1.5, laut = 0.14 }, { t = 0.52, was = "ton", ton = "fx_anlegen", hoehe = 1.1, laut = 0.16 }, { t = 2.0, was = "ton", ton = "fx_anlegen", hoehe = 0.8, laut = 0.12 } }, f = function(P: Haltung, s: number)
	local stramm = spur(s, 20, 0.6, 0, 0.3, 1, 2.3, 0)
	local hoch = spur(s, 18.5, 0.5, 0, 0.2, -0.16, 0.4, 1, 1.95, 0)
	-- rechter Fuß: hebt seitlich ab und schlägt an den linken
	local u = clamp((s - 0.04) / 0.32, 0, 1)
	local zu = weich((u - 0.45) / 0.55) * (1 - weich((s - 2.35) / 0.25))
	fuss(P.fR, misch(0.4, 0.27, zu) + 0.34 * sin(PI * u) * (1 - u), misch(0.1, 0, zu), 0.26 * sin(PI * u), 0.3 * sin(PI * u))
	fuss(P.fL, misch(0.4, 0.27, zu), misch(-0.12, 0, zu))
	P.fR.g, P.fL.g = misch(0.08, 0.3, zu), misch(0.08, 0.3, zu)
	P.fR.kn, P.fL.kn = 0.02, 0.02
	P.hx = spur(s, 14, 0.7, 0, 0, -0.16, 0.3, 0)
	P.hy = -0.07 + spur(s, 20, 0.5, 0, 0.02, -0.06, 0.3, 0.05, 2.3, 0)
	P.hz = 0.03 * stramm
	P.rn = 0.13 * stramm + spur(s, 15, 0.5, 0, 1.95, -0.06, 2.1, 0)
	hin(P.aR, hoch, 0.66, 1.66, -0.62)
	polHin(P.aR, max(0, hoch), 1, -0.12, -0.1)
	bogen(P.aR, s, 0.48, 0.7)
	bogen(P.aR, s, 2.03, 0.7)
	hin(P.aL, stramm, 1.0, -0.9, -0.02)
	polHin(P.aL, stramm, 0.5, 0.1, 0.9)
	P.kn = 0.14 * stramm
	P.kr = -0.05 * hoch
	P.kg = spur(s, 12, 0.7, 0, 0.9, -0.14, 1.5, 0.1, 1.9, 0)
end }

-- Lachen: hält sich den Bauch und biegt sich nach hinten, fällt auf die Knie und klopft auf den Boden, rappelt sich auf
L.lachen = { dauer = 4.6, ein = 0.2, aus = 0.35, bild = 2.25, blick = 0.75, marken = { { t = 1.66, was = "staub", n = 5 }, { t = 1.66, was = "ton", ton = "landung", hoehe = 1, laut = 0.18 }, { t = 2.06, was = "ton", ton = "fx_blech", hoehe = 0.9, laut = 0.14 }, { t = 2.4, was = "ton", ton = "fx_blech", hoehe = 1, laut = 0.14 }, { t = 2.74, was = "ton", ton = "fx_blech", hoehe = 0.9, laut = 0.14 }, { t = 3.08, was = "ton", ton = "fx_blech", hoehe = 1.05, laut = 0.14 },
	{ t = 2.06, was = "staub", n = 2 }, { t = 2.74, was = "staub", n = 2 } }, f = function(P: Haltung, s: number)
	local knie = spur(s, 9, 0.72, 0, 1.36, 1, 3.5, 0)
	local lacht = huelle(s, 0.15, 3.7, 0.3, 0.5)
	local ha = sin(s * 23) * lacht
	local zurueck = spur(s, 8, 0.6, 0, 0.1, 1, 1.05, -0.5, 1.5, 0)
	P.hy = -0.1 - 0.68 * knie + 0.035 * ha
	P.hz = 0.18 * zurueck + 0.28 * knie
	for i, f in { P.fR, P.fL } do
		fussHin(f, knie, 0.45, 0.72, 0.02, 1.35)
		f.kn = 0.1 + 0.25 * knie
		f.h += 0.03 * sin(PI * clamp((s - 3.5) / 0.4, 0, 1))
	end
	P.hn = -0.24 * knie
	P.rn = 0.36 * zurueck - 0.62 * knie + 0.06 * ha
	P.rr = 0.05 * sin(s * 11.5) * lacht
	P.kn = 0.42 * max(0, zurueck) + 0.1 * ha * 0.8 + 0.1 * knie
	P.kr = 0.12 * sin(s * 3.1) * lacht
	-- linke Hand am Bauch, die rechte erst auch, dann schlägt sie auf den Boden, am Ende wischt sie übers Gesicht
	hin(P.aL, lacht, 0.12, -0.12 + 0.03 * ha, -0.82)
	polHin(P.aL, lacht, 1, -0.2, 0.35)
	hin(P.aR, lacht, 0.3, -0.3 + 0.03 * ha, -0.78)
	polHin(P.aR, lacht, 1, -0.2, 0.35)
	local klopft = huelle(s, 1.66, 3.2, 0.25, 0.25)
	local u = (s - 1.72) / 0.34 % 1
	local hub = if u < 0.62 then sin(PI * 0.5 * u / 0.62) else cos(PI * 0.5 * (u - 0.62) / 0.38)
	hub = hub * hub * (3 - 2 * hub)
	hin(P.aR, klopft, 0.72, -2.02 + 1.25 * hub, -1.3 + 0.15 * hub)
	P.aR.w = klopft
	P.rg = 0.12 * klopft - 0.1 * hub * klopft
	local wischt = huelle(s, 3.55, 4.1, 0.2, 0.25)
	hin(P.aR, wischt, 0.3 + 0.2 * sin(s * 13), 1.5, -0.98)
	polHin(P.aR, huelle(s, 3.45, 4.4, 0.15, 0.2), 0.5, -1, 0.1)
end }

-- Oh nein!: schaut, kann es nicht glauben, legt die Hand vors Gesicht und schüttelt den Kopf; die Schultern sinken
L.stirn = { dauer = 3.3, ein = 0.2, aus = 0.35, bild = 1.5, marken = { { t = 0.78, was = "ton", ton = "fx_anlegen", hoehe = 0.7, laut = 0.12 } }, f = function(P: Haltung, s: number)
	local hoch = spur(s, 11, 0.66, 0, 0.3, -0.12, 0.5, 1, 2.75, 0)
	local sinkt = spur(s, 6.5, 0.75, 0, 0.72, 1, 2.7, 0)
	local schuettelt = sin((s - 1.15) * 6.6) * huelle(s, 1.1, 2.35, 0.3, 0.35)
	P.kn = spur(s, 11, 0.6, 0, 0.05, 0.12, 0.62, -0.42, 2.7, 0)
	P.kg = spur(s, 11, 0.6, 0, 0.05, 0.22, 0.45, 0) + 0.3 * schuettelt
	P.kr = 0.12 * sinkt
	P.rn = -0.3 * sinkt
	P.rg = 0.1 * schuettelt + spur(s, 10, 0.7, 0, 0.05, 0.12, 0.5, -0.16, 2.7, 0)
	P.hy = -0.07 - 0.2 * sinkt
	P.hx = -0.14 * sinkt
	P.hz = 0.14 * sinkt
	P.hr = -0.05 * sinkt
	-- die Hand geht mit dem Gesicht mit
	hin(P.aR, hoch, 0.16 - 0.26 * schuettelt, 1.24, -1.04 + 0.05 * sinkt)
	polHin(P.aR, max(0, hoch), 0.8, -1, -0.1)
	hin(P.aL, sinkt, 0.62, -0.3, -0.7)
	polHin(P.aL, sinkt, 1, -0.35, 0.3)
	P.fR.k = 0.3 * sinkt
	P.fR.kn = 0.1 + 0.25 * sinkt
end }

-- Hinsetzen: fasst nach hinten, plumpst hin, federt nach, lehnt sich auf die Hände und wippt mit den Füßen. Bleibt, bis man sich bewegt
L.sitzen = { dauer = 6, halt = true, ein = 0.15, aus = 0.3, bild = 1.9, blick = 0.8, marken = { { t = 0.6, was = "staub", n = 7, einmal = true }, { t = 0.6, was = "ton", ton = "landung", hoehe = 0.9, laut = 0.22, einmal = true } }, f = function(P: Haltung, s: number)
	local sitzt = weich((s - 0.08) / 0.54)
	sitzt = sitzt * sitzt
	local plumps = spur(s, 17, 0.35, 0, 0.58, 0.09, 0.66, 0)
	local t = max(0, s - 1)
	local schaut = sin(t * 0.9) * weich(t)
	P.hy = misch(-0.07, -1.16, sitzt) + plumps
	P.hz = 0.55 * sitzt
	P.hn = spur(s, 9, 0.7, 0, 0.5, 0.2)
	P.rn = spur(s, 9, 0.6, 0, 0, -0.5, 0.42, 0.3) + 0.03 * sin(s * 1.9)
	for i, f in { P.fR, P.fL } do
		local x = if i == 1 then 1 else -1
		local aus = weich((s - 0.5 - 0.08 * i) / 0.4)
		fuss(f, misch(0.4, 0.5, aus), misch(if i == 1 then 0.1 else -0.12, if i == 1 then -0.5 else -0.28, aus), 0.14 * sin(PI * aus), -0.5 * aus)
		f.kn = 0.1 + 0.25 * aus
		f.k += 0.22 * max(0, sin(t * 5 + 1.2 * i)) * weich(t) - 0.1 * aus
		f.g = 0.1 + (0.2 + 0.14 * sin(t * 2.5 + i)) * aus
		-- die Hände stützen hinter ihm auf den Boden
		local a = if i == 1 then P.aR else P.aL
		local greift = weich((s - 0.1) / 0.42)
		hand(a, misch(1.1, 1.08, greift), misch(-0.68, -2.06, greift) + 0.25 * sin(PI * greift), misch(-0.38, 1.38, greift))
		a.w = greift
		polHin(a, greift, 0.9, 0.1, 0.6)
		P.hx += 0.02 * x * sin(t * 2.5)
	end
	P.kn = spur(s, 9, 0.6, 0, 0, -0.1, 0.6, 0.08) + 0.06 * sin(t * 2.5) * weich(t)
	P.kg = 0.55 * schaut
	P.kr = -0.14 * sin(t * 0.9 - 0.5) * weich(t)
	P.rg = 0.12 * schaut
end }

-- Schlafen: lässt sich auf die Seite sinken, der Arm wird zum Kissen; er atmet tief, der Fuß zuckt. Bleibt, bis man sich bewegt
L.schlafen = { dauer = 7, halt = true, ein = 0.15, aus = 0.3, bild = 3, blick = 0.5, periode = 3.4, ab = 2, marken = { { t = 0.84, was = "staub", n = 6, einmal = true }, { t = 0.84, was = "ton", ton = "landung", hoehe = 0.75, laut = 0.18, einmal = true }, { t = 0, was = "ton", ton = "fx_servo", hoehe = 0.45, laut = 0.05 } }, f = function(P: Haltung, s: number)
	local knie = weich(s / 0.5)
	local liegt = weich((s - 0.36) / 0.6)
	local t = max(0, s - 1.3)
	local atem = sin(t * 1.85) * weich(t)
	P.auge = if s > 0.75 then 0 else 1
	P.p = -2.3
	-- kippt um die Kante der linken Hüfte nach links
	P.r = (PI / 2 - 0.06) * liegt
	P.x = 1.25 * liegt
	P.y = 1.02 * liegt + 0.05 * sin(PI * clamp((s - 0.9) / 0.25, 0, 1))
	P.hy = misch(-0.07, -0.62, knie) + 0.5 * liegt
	P.hz = 0.1 * knie
	P.rn = -0.16 * knie - 0.06 * liegt - 0.08 * atem
	P.rr = -0.1 * liegt + 0.06 * atem
	P.hr = 0.05 * liegt
	for i, f in { P.fR, P.fL } do
		f.w = 1 - liegt
		fussHin(f, liegt, 0.34, if i == 1 then -0.42 else -0.05, if i == 1 then 0.5 else 0.36, 0.7)
		f.kn = 0.1
	end
	local zuckt = huelle(t % 5.1, 3.4, 3.52, 0.07, 0.14) + 0.6 * huelle(t % 5.1, 3.72, 3.84, 0.07, 0.14)
	P.fR.h += 0.22 * zuckt
	-- linker Arm unter dem Kopf, rechter vor der Brust
	hin(P.aL, liegt, 0.86, 1.62, -0.5)
	polHin(P.aL, liegt, 1, 0.3, -0.35)
	local stuetzt = huelle(s, 0.2, 0.75, 0.2, 0.25)
	hin(P.aR, liegt, 0.28, 0.1 + 0.04 * atem, -1.0)
	polHin(P.aR, liegt, 1, -0.3, -0.1)
	hin(P.aL, stuetzt * (1 - liegt), 1.5, -0.5, -0.3)
	P.kr = 0.3 * liegt + 0.03 * atem
	P.kn = -0.16 * liegt - 0.06 * atem
end }

-- Liegestütze: geht in die Hocke, springt in den Stütz, drückt sich hoch; jede vierte mit Abheben und Klatschen
L.liegestuetze = { dauer = 5, halt = true, ein = 0.15, aus = 0.3, bild = 1.25, blick = 1.25, periode = 4, ab = 1, marken = { { t = 0.62, was = "staub", n = 5, ort = V3(0, 0, 1.6), einmal = true }, { t = 0.62, was = "ton", ton = "landung", hoehe = 1, laut = 0.2, einmal = true }, { t = 3.56, was = "ton", ton = "fx_aufHolz", hoehe = 1.25, laut = 0.16 }, { t = 3.84, was = "staub", n = 6, ort = V3(0, 0, -0.9) }, { t = 3.84, was = "ton", ton = "landung", hoehe = 1.1, laut = 0.2 } }, f = function(P: Haltung, s: number)
	local hocke = weich(s / 0.34)
	local streckt = weich((s - 0.34) / 0.34)
	local t = s - 1
	local u = t % 1
	local nr = floor(t) % 4
	local tief = if t < 0 then 0 else 0.5 - 0.5 * cos(ZPI * min(1, u / 0.94))
	-- die vierte: schneller hoch, Flug, Klatschen
	local luft = if t > 0 and nr == 3 then flug(u, 0.42, 0.42, 1) else 0
	if t > 0 and nr == 3 then tief = weich(u / 0.3) * (1 - weich((u - 0.3) / 0.14)) + 0.55 * sin(PI * clamp((u - 0.84) / 0.16, 0, 1)) end
	local schulter = misch(1.42, 0.86, tief) + 0.5 * luft -- Höhe der Schulter über dem Boden
	local fusshoch = 0.5
	local neig = math.asin((schulter - fusshoch) / 2.5)
	-- Körper liegt auf der Linie Zehen – Schulter; Drehpunkt ist der Fußknöchel
	P.p = -1.94
	local n = -(PI / 2 - neig)
	P.n = n * streckt
	P.y = (-2.3 + fusshoch + 1.94) * streckt + 0.12 * sin(PI * streckt) -- die Füße springen nach hinten
	P.z = 1.55 * streckt
	P.hy = misch(-0.07, -0.72, hocke) * (1 - streckt) - 0.02 * streckt
	P.hz = 0.22 * hocke * (1 - streckt)
	P.hn = (-0.5 * hocke) * (1 - streckt) + 0.05 * streckt
	P.rn = (-0.75 * hocke) * (1 - streckt) - 0.03 * streckt
	for i, f in { P.fR, P.fL } do
		f.w = 1 - streckt
		fussHin(f, streckt, 0.3, 0.02, 0, 0)
		f.h += 0.25 * sin(PI * streckt) * (1 - streckt)
		f.k = misch(0.6 * hocke, -0.25, streckt)
		f.kn = 0.2 * (1 - streckt)
	end
	local klatscht = if luft > 0 then sin(PI * clamp((u - 0.42) / 0.4, 0, 1)) ^ 0.7 else 0
	for _, a in { P.aR, P.aL } do
		hand(a, misch(1.1, 1.18, hocke), misch(-0.68, -2.08, hocke), misch(-0.38, -0.86, hocke))
		a.w = hocke
		if klatscht > 0 then hin(a, klatscht, 0.16, -2.3 + schulter - 0.72, -0.95) end
		pol(a, 1, 0.25, 0.65)
	end
	P.kn = 0.35 * hocke + 0.2 * streckt - 0.14 * tief
end }

-- Schattenboxen: tänzelt in der Deckung, Führhand doppelt, Schlaghand gerade, Haken, taucht ab, Aufwärtshaken
L.boxen = { dauer = 3.2, halt = true, ein = 0.2, aus = 0.3, bild = 0.98, blick = 0.75, periode = 3.2, marken = { { t = 0.16, was = "ton", ton = "fx_kleid", hoehe = 1.9, laut = 0.1 }, { t = 0.5, was = "ton", ton = "fx_kleid", hoehe = 2, laut = 0.1 }, { t = 0.88, was = "ton", ton = "fx_kleid", hoehe = 1.5, laut = 0.14 }, { t = 1.36, was = "ton", ton = "fx_kleid", hoehe = 1.6, laut = 0.12 }, { t = 2.42, was = "ton", ton = "fx_kleid", hoehe = 1.3, laut = 0.14 } }, f = function(P: Haltung, s: number)
	local T = 3.2
	local fuehr = runde(s, T, 30, 0.62, 0.12, 1, 0.26, 0, 0.46, 1, 0.6, 0) -- linke Gerade
	local gerade = runde(s, T, 26, 0.6, 0.72, -0.18, 0.84, 1, 1.06, 0)
	local haken = runde(s, T, 24, 0.6, 1.2, -0.25, 1.32, 1, 1.56, 0)
	local duckt = runde(s, T, 15, 0.7, 1.72, 1, 2.14, 0)
	local auf = runde(s, T, 24, 0.55, 2.2, -0.4, 2.38, 1, 2.66, 0)
	local huepf = abs(sin(s * ZPI * 1.25)) * (1 - duckt) * (1 - 0.7 * max(0, auf))
	P.hy = -0.22 + 0.13 * huepf - 0.44 * duckt + 0.12 * auf
	P.hz = -0.06 - 0.16 * gerade - 0.05 * fuehr
	P.hx = 0.1 * sin(s * ZPI * 0.625) + 0.3 * runde(s, T, 13, 0.75, 1.72, 1, 1.94, -1, 2.16, 0)
	fuss(P.fL, 0.34, -0.48, 0, 0.14 + 0.25 * huepf)
	fuss(P.fR, 0.46, 0.5, 0, 0.5 + 0.2 * huepf + 0.4 * gerade)
	P.fR.g, P.fL.g = 0.5, 0.05
	ballen(P.fR, 0.5 - 0.6 * gerade)
	ballen(P.fL, 0.05 + 0.3 * haken)
	P.hg = -0.5 + 0.6 * gerade + 0.25 * auf - 0.4 * haken
	P.rg = -0.2 - 0.25 * fuehr + 0.75 * gerade - 0.7 * haken + 0.45 * auf
	P.rn = -0.16 - 0.06 * fuehr - 0.1 * gerade - 0.3 * duckt + 0.2 * auf
	P.rr = 0.22 * runde(s, T, 13, 0.7, 1.72, -1, 1.94, 1, 2.16, 0) + 0.12 * haken
	hand(P.aL, 0.3, 0.86, -0.98)
	pol(P.aL, 0.6, -1, 0.1)
	hin(P.aL, fuehr, 0.14, 0.95, -1.62)
	hin(P.aL, haken, 0.02, 0.98, -1.15)
	polHin(P.aL, max(0, haken), 1, 0.1, 0.2)
	hand(P.aR, 0.34, 0.82, -0.86)
	pol(P.aR, 0.6, -1, 0.15)
	hin(P.aR, gerade, 0.1, 0.92, -1.62)
	hin(P.aR, auf, 0.2, 1.5, -1.05)
	P.kn = 0.02 - 0.12 * duckt + 0.15 * auf
	P.kg = -(P.hg + P.rg) * 0.8
	P.kr = -P.rr * 0.5
end }

-- Wellen-Arme: Die Welle läuft von der linken Hand durch Ellbogen, Schulter und Brust bis in die rechte – und wieder zurück
local ARM_R = CFrame.fromMatrix(Vector3.zero, V3(0, 0, 1), V3(-1, 0, 0), V3(0, -1, 0)) -- Arm waagerecht zur Seite, der Ellbogen knickt nach oben
local ARM_L = CFrame.fromMatrix(Vector3.zero, V3(0, 0, -1), V3(1, 0, 0), V3(0, -1, 0))
L.wellen = { dauer = 4.4, halt = true, ein = 0.35, aus = 0.3, bild = 0.62, periode = 2.2, marken = { { t = 0, was = "ton", ton = "fx_surren", hoehe = 0.9, laut = 0.05 } }, f = function(P: Haltung, s: number)
	local T = 4.4
	local u = s % T
	local ort = if u < T / 2 then -3.4 + 6.8 * u / (T / 2) else 3.4 - 6.8 * (u - T / 2) / (T / 2) -- wo die Welle gerade ist, von links nach rechts
	local function berg(x: number): number
		local d = (ort - x) / 1.05
		return exp(-d * d)
	end
	local hl, el, sl, br, sr, er, hr = berg(-3), berg(-2), berg(-1.05), berg(0), berg(1.05), berg(2), berg(3)
	local atmet = 0.05 * sin(s * 2.86)
	local obenR, obenL = 0.06 + atmet + 0.62 * er + 0.25 * sr - 0.1 * hr, 0.06 + atmet + 0.62 * el + 0.25 * sl - 0.1 * hl
	P.aR.direkt = WINKEL(0, 0, obenR + 0.02) * ARM_R
	P.aL.direkt = WINKEL(0, 0, -obenL - 0.02) * ARM_L
	P.aR.e = -1.52 - 1.15 * er + 0.95 * hr - 0.1 * sr
	P.aL.e = -1.52 - 1.15 * el + 0.95 * hl - 0.1 * sl
	local seit = ort / 3.4
	P.hx = 0.2 * weich(0.5 + seit * 0.5) - 0.1
	P.hx = misch(-0.17, 0.17, weich(0.5 + seit * 0.6))
	P.hy = -0.2 - 0.14 * br + 0.05 * (sl + sr)
	P.hr = 0.12 * (sl - sr)
	P.rr = 0.24 * (sr - sl) * 1 + 0.06 * seit
	P.rn = 0.12 * br - 0.05
	P.rg = -0.16 * seit
	P.kr = -0.22 * (sr - sl) - 0.1 * seit
	P.kg = -0.55 * seit
	P.kn = 0.16 * br - 0.02
	P.fR.a, P.fL.a = 0.5, 0.5
	P.fR.k, P.fL.k = 0.42 * weich(-seit * 1.3), 0.42 * weich(seit * 1.3)
	P.fR.kn, P.fL.kn = 0.1 + 0.3 * weich(-seit), 0.1 + 0.3 * weich(seit)
end }

-- Reifen: lässt einen Leuchtreifen um die Hüfte kreisen, schiebt ihn zwischendurch die Brust hinauf und nimmt dabei die Arme hoch
L.hula = { dauer = 7.5, halt = true, ein = 0.3, aus = 0.3, bild = 1.35, zeug = "reifen", zeugVon = 0.15, periode = 0.827, marken = { { t = 0, was = "ton", ton = "fx_surren", hoehe = 0.7, laut = 0.05 } }, f = function(P: Haltung, s: number)
	local w = s * H.HULA
	local an = weich(s / 0.5)
	local hoch = H.hulaHoch(s) / 0.55
	local r = 0.24 * an
	P.hx, P.hz = r * cos(w), r * sin(w)
	P.hy = -0.16 + 0.03 * cos(2 * w) * an
	P.hn, P.hr = 0.18 * sin(w) * an, 0.18 * cos(w) * an
	P.rn, P.rr = (-0.26 + 0.1 * hoch) * sin(w - 0.35) * an, (-0.26 + 0.1 * hoch) * cos(w - 0.35) * an
	P.kn, P.kr = 0.1 * sin(w - 0.9) * an + 0.1 * hoch, 0.12 * cos(w - 0.9) * an
	P.kg = 0.3 * sin(s * 1.1)
	fuss(P.fR, 0.5, 0.05, 0, 0.18 * (1 - cos(w)) * an)
	fuss(P.fL, 0.5, -0.05, 0, 0.18 * (1 + cos(w)) * an)
	P.fR.kn, P.fL.kn = 0.25, 0.25
	for i, a in { P.aR, P.aL } do
		local x = if i == 1 then 1 else -1
		hin(a, an, misch(1.75, 0.75, hoch) + 0.1 * cos(w - 0.6) * x, misch(0.95, 2.0, hoch) + 0.12 * sin(w * 0.5 + i * PI), misch(-0.4, -0.2, hoch) + 0.1 * sin(w - 0.6))
		polHin(a, an, 1, -0.9, 0.3)
	end
end }

-- Zombie-Gang: die Arme steif nach vorn, der Kopf hängt schief; er schlurft im Kreis, das eine Bein zieht nach, ab und zu reißt es ihn
L.zombie = { dauer = 6.4, halt = true, geht = true, ein = 0.35, aus = 0.3, bild = 1.4, blick = 0.7, periode = 1.6, marken = { { t = 0.3, was = "ton", ton = "schritt", hoehe = 0.7, laut = 0.16 }, { t = 1.1, was = "ton", ton = "schritt", hoehe = 0.6, laut = 0.12 }, { t = 5.1, was = "ton", ton = "zombie_laut", hoehe = 0.9, laut = 0.1, einmal = true } }, f = function(P: Haltung, s: number)
	local T, KREIS = 1.6, 12.8 -- acht Schritte sind ein Kreis
	local an = weich(s / 0.6)
	local R0 = 1.15
	local function weg(t: number): (number, number, number) -- Mitte des Kreises links neben dem Startplatz
		local w = ZPI * max(0, t) / KREIS
		return -R0 + R0 * cos(w), -R0 * sin(w), w
	end
	-- der Körper geht ruckweise: schnell auf das gesunde Bein, langsam über das kranke
	local u = s / T
	local ruck = s + 0.16 * sin(ZPI * u)
	P.x, P.z, P.g = weg(ruck)
	local c, d = cos(P.g), sin(P.g)
	-- Füße stehen in der Welt: Jeder setzt dort auf, wo der Körper in der Mitte seines Stands sein wird
	local function setzt(f: Fuss, x: number, versatz: number, schwung: number, hub: number, kipp: number)
		local q = u - versatz
		local n = floor(q)
		local m = clamp((q - n) / schwung, 0, 1)
		local function platz(k: number): (number, number)
			local px, pz, pg = weg((k + versatz + 0.55) * T)
			return px + cos(pg) * 0.4 * x, pz - sin(pg) * 0.4 * x
		end
		local ax, az = platz(n - 1)
		local bx, bz = platz(n)
		local e = weich(m)
		local wx, wz = misch(ax, bx, e) - P.x, misch(az, bz, e) - P.z
		f.a, f.z = (wx * c - wz * d) * x, wx * d + wz * c
		f.h, f.k = hub * sin(PI * m), kipp * sin(PI * m) + 0.15
	end
	setzt(P.fR, 1, 0, 0.36, 0.05, 0.9) -- schleift
	setzt(P.fL, -1, 0.5, 0.4, 0.28, 0.3)
	P.fR.g, P.fR.kn = 0.35, 0
	local wank = sin(ZPI * u - 0.5)
	P.hx = -0.13 * wank * an
	P.hy = -0.13 - 0.07 * (1 - cos(2 * ZPI * u)) * an
	P.hr = -0.1 * wank * an
	P.hg = 0.16 * sin(ZPI * u) * an
	local reisst = runde(s, 6.4, 17, 0.35, 2.5, 1, 2.62, 0, 5.1, -1, 5.22, 0)
	P.rn = -0.2 * an + 0.05 * sin(2 * ZPI * u)
	P.rr = (0.17 * wank + 0.1) * an + 0.25 * reisst
	P.rg = (-0.12 * sin(ZPI * u) + 0.1) * an
	P.kr = (0.42 + 0.12 * sin(ZPI * u - 1.2)) * an + 0.5 * reisst
	P.kn = (-0.12 + 0.12 * sin(2 * ZPI * u - 0.8)) * an
	P.kg = (-0.12 + 0.2 * sin(s * 0.9)) * an
	hin(P.aR, an, 0.62 + 0.06 * sin(s * 3.1), 0.72 + 0.1 * sin(ZPI * u - 0.9) + 0.25 * reisst, -1.5)
	hin(P.aL, an, 0.55 + 0.06 * sin(s * 2.7), 0.4 + 0.1 * sin(ZPI * u + 0.5) - 0.2 * reisst, -1.45)
	polHin(P.aR, an, 0.7, -0.8, 0)
	polHin(P.aL, an, 0.7, -0.8, 0)
end }

-- Muskeln zeigen: beide Arme, dann seitlich mit geballter Faust, dann alles auf einmal nach unten; in jeder Haltung zittert er vor Anspannung
L.muskeln = { dauer = 4.5, ein = 0.18, aus = 0.35, bild = 1.05, marken = { { t = 0.72, was = "funken", an = "oberarmR", ort = V3(1.15, 1, -0.3), n = 5, farbe = GOLD }, { t = 0.72, was = "funken", an = "oberarmL", ort = V3(-1.15, 1, -0.3), n = 5, farbe = GOLD }, { t = 0.66, was = "ton", ton = "fx_servo", hoehe = 1.1, laut = 0.1 }, { t = 1.96, was = "ton", ton = "fx_servo", hoehe = 0.95, laut = 0.1 }, { t = 3.16, was = "ton", ton = "fx_servo", hoehe = 0.8, laut = 0.12 }, { t = 3.2, was = "ring", weit = 7 } }, f = function(P: Haltung, s: number)
	local eins, zwei, drei = huelle(s, 0.35, 1.5, 0.34, 0.3), huelle(s, 1.6, 2.75, 0.34, 0.3), huelle(s, 2.86, 4.05, 0.3, 0.35)
	local holt = huelle(s, 0.02, 0.35, 0.2, 0.25) + huelle(s, 1.45, 1.62, 0.12, 0.2) + huelle(s, 2.7, 2.88, 0.12, 0.2)
	local zittert = 0.022 * sin(s * 47) * max(eins * weich((s - 0.7) / 0.2), zwei * weich((s - 1.95) / 0.2), drei * weich((s - 3.15) / 0.2))
	for i, a in { P.aR, P.aL } do
		hin(a, holt, 1.25, 1.3, -0.2)
		-- 1: Doppelbizeps, pumpt einmal nach
		local pump = 0.16 * sin(PI * clamp((s - 1.05) / 0.35, 0, 1))
		hin(a, eins, 1.18 + pump, 1.42 - pump * 0.4 + zittert, -0.12)
		polHin(a, eins, 1, 0.1, 0)
		hin(a, drei, 0.34, -0.42 + zittert, -0.98)
		polHin(a, drei, 1, 0.5, 0.1)
	end
	-- 2: seitlich, eine Hand hält die andere Faust vor dem Bauch
	hin(P.aR, zwei, 0.5, -0.1 + zittert, -0.92)
	polHin(P.aR, zwei, 0.9, -0.3, 0.6)
	hin(P.aL, zwei, -0.34, -0.06 + zittert, -1.08)
	polHin(P.aL, zwei, 1, 0.1, -0.1)
	P.hg = -0.55 * zwei
	P.hy = -0.07 - 0.1 * eins - 0.14 * holt - 0.22 * drei - 0.1 * zwei
	P.hx = 0.1 * eins * sin((s - 0.5) * 2.4) - 0.1 * zwei
	P.rn = 0.14 * eins - 0.34 * drei + 0.06 * zwei - 0.1 * holt
	P.rg = -0.2 * zwei + 0.2 * eins * sin((s - 0.5) * 2.4)
	P.rr = 0.1 * zwei
	P.kg = 0.5 * eins * sin((s - 0.35) * 4.2) + 0.55 * zwei
	P.kn = 0.05 * eins + 0.2 * drei + 0.05
	for i, f in { P.fR, P.fL } do
		local schritt = clamp((s - 0.1 - 0.18 * i) / 0.22, 0, 1)
		f.a = 0.4 + 0.22 * weich(schritt)
		f.h = 0.14 * sin(PI * schritt)
	end
	P.fL.k = 0.6 * zwei
	P.fR.kn, P.fL.kn = 0.2 + 0.3 * drei, 0.2 + 0.3 * drei + 0.3 * zwei
	P.fR.g, P.fL.g = 0.2, 0.2
	for _, a in { P.aR, P.aL } do bogen(a, s, 1.7) end
end }

-- DJ am Pult: eine Hand scratcht, die andere hält den Kopfhörer; dann reißt sie hoch und pumpt im Takt, der ganze Körper springt mit
L.dj = { dauer = 4, halt = true, ein = 0.3, aus = 0.3, bild = 2.6, zeug = "pult", zeugVon = 0.1, periode = 1, marken = { { t = 0, was = "ton", ton = "fx_tief", hoehe = 1.9, laut = 0.16 }, { t = 0.5, was = "ton", ton = "fx_aufHolz", hoehe = 1, laut = 0.1 }, { t = 0.75, was = "ton", ton = "fx_anlegen", hoehe = 1.5, laut = 0.06 } }, f = function(P: Haltung, s: number)
	local schlag = (0.5 + 0.5 * cos(ZPI * (s * 2 - 0.1))) ^ 1.5
	local party = runde(s, 4, 12, 0.65, 2, 1, 3.85, 0)
	P.hy = -0.1 - 0.15 * schlag - 0.03 * party
	P.hx = 0.13 * runde(s, 2, 9, 0.7, 0, 1, 1, -1)
	P.hr = -0.08 * runde(s, 2, 11, 0.6, 0.05, 1, 1.05, -1)
	P.hz = 0.1
	fuss(P.fR, 0.52, 0.16, 0, 0.34 * runde(s, 1, 20, 0.7, 0.3, 1, 0.5, 0))
	fuss(P.fL, 0.52, -0.02, 0, 0.3 * party * (1 - schlag))
	-- links: hin und her auf der Scheibe
	local kratzt = sin(s * 12.56)
	hand(P.aL, 0.84 + 0.12 * kratzt, -0.33 + 0.04 * abs(kratzt), -1.3 + 0.18 * kratzt)
	pol(P.aL, 1, -0.3, 0.5)
	-- rechts: am Ohr, dann in der Luft
	local pumpt = (0.5 + 0.5 * cos(ZPI * (s * 2 - 0.5)))
	hand(P.aR, 0.82, 1.42, -0.1)
	pol(P.aR, 1, -0.45, -0.1)
	hin(P.aR, party, 1.05, 1.72 + 0.4 * pumpt, -0.55 + 0.15 * pumpt)
	P.rn = -0.14 - 0.08 * schlag + 0.16 * party
	P.rg = 0.14 * (1 - party) - 0.28 * party
	P.rr = -0.12 * (1 - party) + 0.1 * party
	P.kr = -0.26 * (1 - party) + 0.1 * sin(s * PI) * party
	P.kn = 0.06 - 0.3 * (0.5 + 0.5 * cos(ZPI * (s * 2 - 0.22))) + 0.14 * party
	P.kg = 0.2 * (1 - party) + 0.25 * party * sin(s * PI)
end }

-- ==================== Neu, kommt mit dem Level ====================

-- Spagatsprung: springt hoch, reißt die Beine in der Luft waagerecht auseinander, tippt an die Fußspitzen und landet weich
L.spagat = { dauer = 2.5, ein = 0.12, aus = 0.35, bild = 0.78, marken = { { t = 0.4, was = "staub", n = 8 }, { t = 0.4, was = "ton", ton = "sprung", hoehe = 1.1, laut = 0.24 }, { t = 0.76, was = "funken", an = "fussR", ort = V3(0.37, -2.2, -0.3), n = 7, farbe = GOLD }, { t = 0.76, was = "funken", an = "fussL", ort = V3(-0.37, -2.2, -0.3), n = 7, farbe = GOLD }, { t = 1.18, was = "staub", n = 9, weit = 8 }, { t = 1.18, was = "ton", ton = "landung", hoehe = 1, laut = 0.26 } }, f = function(P: Haltung, s: number)
	local t0, d = 0.4, 0.78
	sprung(P, s, t0, d, 2.9, 0.52)
	local u = clamp((s - t0) / d, 0, 1)
	local auf = weich((u - 0.14) / 0.28) * (1 - weich((u - 0.62) / 0.28))
	for i, f in { P.fR, P.fL } do
		f.k = spur(s, 20, 0.8, 0, 0.26, 0.75, t0 + 0.06, 0.6, t0 + d - 0.12, 0)
		fussHin(f, auf, 1.5, -0.55, 1.2, 0.5)
		f.q = -0.9 * auf
		f.kn = 0.1
	end
	for i, a in { P.aR, P.aL } do
		hand(a, spur(s, 16, 0.55, 1.1, 0.02, 1.2, 0.26, 0.95, t0 + d - 0.05, 1.7, t0 + d + 0.2, 1.3, 2.1, 1.1), spur(s, 16, 0.55, -0.68, 0.02, -0.7, 0.26, 1.9, t0 + d - 0.05, 0.3, t0 + d + 0.2, 1.8, 2.1, -0.68), spur(s, 16, 0.55, -0.38, 0.02, 0.6, 0.26, -0.3, t0 + d - 0.05, -0.5, t0 + d + 0.2, -0.3, 2.1, -0.38))
		hin(a, auf, 1.72, -0.12, -1.0)
		pol(a, 1, -0.45, 0.35)
		bogen(a, s, 0.34, 1, 1)
		bogen(a, s, t0 + d + 0.28)
	end
	P.rn = spur(s, 15, 0.6, 0, 0.02, -0.42, 0.26, 0.16, t0 + d, -0.24, t0 + d + 0.2, 0.1, 2.1, 0) - 0.5 * auf
	P.kn = spur(s, 13, 0.6, 0, 0.28, 0.3, t0 + d, -0.1, t0 + d + 0.2, 0.18, 2.1, 0) + 0.2 * auf
end }

-- Gleitschritt: gleitet wie auf Kufen – ein Bein trägt, das andere stößt schräg nach hinten ab und schwebt lang aus; nach vier Zügen dreht er sich auf beiden Füßen und gleitet zurück
-- Ein Fuß über zwei Züge (c = 0 bis 2): tragen, abstoßen, ausschweben, wieder heranholen
local function kufe(f: Fuss, c: number)
	local stoss, hoch, heran = weich((c - 0.62) / 0.4), weich((c - 1) / 0.3), weich((c - 1.5) / 0.46)
	fuss(f, 0.16, -0.04)
	fussHin(f, stoss * (1 - heran), 0.66, 0.42, 0, 0.3)
	fussHin(f, hoch * (1 - heran), 0.56, 0.95, 0.5, 1)
	f.h += 0.12 * sin(PI * heran)
	f.q = -0.3 * stoss * (1 - hoch)
	f.g = 0.05 + 0.5 * stoss * (1 - heran)
	f.kn = 0.1
end
L.gleiten = { dauer = 6.4, halt = true, geht = true, ein = 0.3, aus = 0.3, bild = 0.9, blick = 1.15, periode = 3.2, marken = { { t = 0.06, was = "ton", ton = "rutschen", hoehe = 1.5, laut = 0.07 }, { t = 0.7, was = "ton", ton = "rutschen", hoehe = 1.35, laut = 0.07 }, { t = 1.34, was = "ton", ton = "rutschen", hoehe = 1.5, laut = 0.07 }, { t = 1.98, was = "ton", ton = "rutschen", hoehe = 1.35, laut = 0.07 }, { t = 2.66, was = "ton", ton = "fx_kleid", hoehe = 1.3, laut = 0.1 } }, f = function(P: Haltung, s: number)
	local HALB, ZUG, WEIT = 3.2, 0.64, 3.8
	local nr = floor(s / HALB)
	local u = s % HALB
	local c = min(4, u / ZUG)
	-- Strecke: nimmt Fahrt auf, gleitet, läuft in der Drehung aus
	local q = u / HALB
	local weg = WEIT * (if q < 0.16 then q * q / 0.32 elseif q > 0.76 then 0.68 + 0.12 - (1 - q) ^ 2 / 0.48 else q - 0.08) / 0.8
	local dreht = weich((u - 2.5) / (HALB - 2.5))
	local breit = weich((u - 2.44) / 0.24) * (1 - weich((u - 2.96) / 0.24))
	P.z = if nr % 2 == 0 then -weg else weg - WEIT
	P.g = PI * (nr + dreht)
	kufe(P.fR, c % 2)
	kufe(P.fL, (c + 1) % 2)
	for i, f in { P.fR, P.fL } do
		fussHin(f, breit, 0.52, if i == 1 then 0.16 else -0.16, 0, 0)
		f.g = misch(f.g, 1.1, breit)
	end
	-- Gewicht über das tragende Bein, tief in die Knie, beim Abstoßen länger
	local seite = cos(PI * (c - 0.42)) * (1 - breit) -- 1: steht rechts
	local druck = sin(PI * clamp((c % 1 - 0.55) / 0.45, 0, 1)) * (1 - breit)
	P.hx = 0.24 * seite
	P.hy = -0.34 + 0.14 * druck + 0.2 * breit
	P.r = -0.1 * seite + 0.16 * sin(PI * dreht)
	P.hz = 0.16 * (1 - breit)
	P.hn = -0.16 * (1 - breit)
	P.hg = 0.24 * seite
	P.rn = -0.42 * (1 - breit) + 0.08 * breit
	P.rg = -0.5 * seite
	P.rr = 0.16 * seite
	P.kn = 0.42 * (1 - breit)
	P.kg = 0.2 * seite + 0.5 * breit
	P.kr = -0.08 * seite
	-- Arme schwingen lang gegen die Beine; in der Drehung weit offen
	local arme = cos(PI * (c - 0.52)) * (1 - breit)
	for i, a in { P.aR, P.aL } do
		local w = if i == 1 then arme else -arme
		hand(a, 1.25 - 0.55 * max(0, -w), -0.3 + 0.16 * abs(w), 0.1 + 0.85 * w - 0.3 * (1 - abs(w)))
		hin(a, breit, 2.1, 0.5, -0.15)
		pol(a, 0.8, 0.1 - 0.5 * breit, 0.6)
	end
end }

-- Karate-Folge: Block, Faust, Faust, hoher Seitkick, Handkante bis zum Boden, Verneigung der Fäuste
L.karate = { dauer = 4.3, ein = 0.15, aus = 0.4, bild = 1.98, blick = 0.35, marken = { { t = 0.62, was = "ton", ton = "fx_kleid", hoehe = 1.5, laut = 0.14 }, { t = 0.98, was = "ton", ton = "fx_kleid", hoehe = 1.7, laut = 0.14 }, { t = 1.84, was = "ton", ton = "fx_stoss", hoehe = 1.5, laut = 0.16 }, { t = 1.9, was = "funken", an = "fussR", ort = V3(0.37, -2.3, -0.2), zu = V3(1, 0.3, 0), n = 8 }, { t = 3.0, was = "staub", n = 9, weit = 9, ort = V3(0, 0, -1) }, { t = 3.0, was = "ton", ton = "portal_schlag", hoehe = 1.2, laut = 0.16 } }, f = function(P: Haltung, s: number)
	local steht = spur(s, 11, 0.72, 0, 0.05, 1, 1.35, 0.15, 2.3, 1, 3.7, 0.3) -- breiter, tiefer Stand
	local b1, b2 = clamp((s - 0.02) / 0.2, 0, 1), clamp((s - 0.16) / 0.2, 0, 1) -- erst der rechte Fuß zur Seite, dann der linke
	local faustR = spur(s, 27, 0.6, 0, 0.5, -0.2, 0.6, 1, 0.94, 0)
	local faustL = spur(s, 27, 0.6, 0, 0.94, 1, 1.3, 0)
	local heran = spur(s, 14, 0.75, 0, 1.38, 1, 1.72, 0) -- Knie anziehen
	local kick = spur(s, 21, 0.58, 0, 1.74, 1, 2.12, 0)
	local hebt = spur(s, 12, 0.7, 0, 2.42, 1, 2.84, 0)
	local hieb = spur(s, 20, 0.62, 0, 2.83, 1, 3.5, 0)
	local luft = clamp(heran + kick, 0, 1)
	P.hy = -0.07 - 0.4 * steht - 0.34 * hieb + 0.06 * hebt
	P.hx = -0.5 * luft
	fuss(P.fL, misch(0.4, 0.8, weich(b2)), -0.1, 0.14 * sin(PI * b2))
	fuss(P.fR, misch(0.4, 0.8, weich(b1)), 0.02 + 0.32 * weich((s - 1.9) / 0.3), 0.14 * sin(PI * b1), 0.4 * hieb)
	fussHin(P.fR, heran * (1 - kick), 0.55, -0.55, 1.0, 0.6)
	fussHin(P.fR, max(0, kick), 1.62, -0.28, 1.68 + 0.1 * kick, -0.1)
	P.fR.q = -1.15 * max(0, kick)
	P.fR.g, P.fL.g = 0.3 + 0.35 * max(0, kick), 0.35
	P.fR.kn, P.fL.kn = 0.35 - 0.3 * kick, 0.35
	-- der Körper kippt vom Kick weg
	P.hr = 0.52 * kick + 0.12 * heran
	P.hg = 0.3 * luft
	P.rr = 0.2 * kick
	P.rn = -0.03 - 0.1 * steht - 0.62 * hieb + 0.16 * hebt
	P.rg = 0.5 * faustR - 0.5 * faustL - 0.2 * kick + 0.35 * hebt - 0.3 * hieb
	-- Fäuste an der Hüfte, dann gerade heraus
	haende(P, misch(1.1, 0.95, steht), misch(-0.68, -0.3, steht), misch(-0.38, -0.3, steht))
	pole(P, 0.5, -0.1, 1)
	hin(P.aR, faustR, 0.12, 0.62, -1.56)
	hin(P.aL, faustL, 0.12, 0.62, -1.56)
	hin(P.aR, luft, 0.7, 0.42, -0.85)
	hin(P.aL, luft, 0.45, 0.72, -0.95)
	hin(P.aR, hebt, 0.9, 2.05, 0.1)
	hin(P.aR, hieb, 0.05, -0.45, -1.35)
	hin(P.aL, max(hebt, hieb), 0.55, 0.2, -0.9)
	polHin(P.aR, max(0, hebt, hieb), 1, -0.2, 0.3)
	bogen(P.aR, s, 2.52)
	bogen(P.aR, s, 2.92, 0.6)
	P.kg = -P.rg * 0.7 - 0.55 * luft - P.hg
	P.kn = 0.1 * hebt + 0.28 * hieb
	P.kr = -0.4 * kick
end }

-- Luft-Schlagzeug: zwei Takte – Becken und kleine Trommel, dann ein Wirbel über die Trommeln bis zum Schlag auf beide Becken
type Schlag = { number } -- Zeit, Trommel, Zeit, Trommel …
local TROMMEL = { -- Stelle der Faust beim Schlag (a nach außen von rechts aus gesehen, y, z): 1 kleine Trommel, 2 links vorn, 3 rechts vorn, 4 Becken links, 5 Becken rechts
	{ 0.12, -0.28, -0.55 }, { -0.42, 0.12, -0.95 }, { 0.52, 0.12, -0.95 }, { -1.32, 0.82, -0.62 }, { 1.32, 0.95, -0.72 },
}
local TR: Schlag = { 0, 5, 0.5, 5, 0.75, 5, 1, 5, 1.5, 5, 1.75, 5, 2, 5, 2.5, 5, 3, 1, 3.25, 2, 3.5, 3, 3.75, 3 }
local TL: Schlag = { 0, 4, 0.5, 1, 1.5, 1, 2.5, 1, 2.875, 1, 3.125, 1, 3.375, 2, 3.625, 3 }
local function trommelt(a: Arm, s: number, T: number, l: Schlag, x: number)
	local u = s % T
	local n = #l // 2
	local j = n
	for i = 1, n do
		if l[2 * i - 1] > u then
			j = i - 1
			break
		end
	end
	local k = j % n + 1
	local j1 = if j == 0 then n else j
	local t0, t1 = l[2 * j1 - 1], l[2 * k - 1]
	if j == 0 then t0 -= T end
	if t1 <= t0 then t1 += T end
	local m = (u - t0) / (t1 - t0)
	local p, q = TROMMEL[l[2 * j1]], TROMMEL[l[2 * k]]
	local e = weich(m)
	local hub = (0.2 + 0.6 * min(1, (t1 - t0) * 1.6)) * (sin(PI * m ^ 1.35)) ^ 1.2
	a.a, a.y, a.z = misch(p[1], q[1], e) * x, misch(p[2], q[2], e) + hub, misch(p[3], q[3], e) + 0.45 * hub
end
L.schlagzeug = { dauer = 4, halt = true, ein = 0.3, aus = 0.3, bild = 3.9, blick = 0.55, zeug = "trommeln", zeugVon = 0.1, periode = 4, marken = (function(): { Marke }
	local l: { Marke } = {}
	local TON: { { n: string, h: number, l: number } } = { { n = "fx_aufStein", h = 1.15, l = 0.16 }, { n = "fx_aufHolz", h = 0.85, l = 0.16 }, { n = "fx_aufHolz", h = 0.65, l = 0.16 }, { n = "fx_aufMetall", h = 0.62, l = 0.1 }, { n = "fx_aufMetall", h = 0.72, l = 0.06 } }
	for _, x in { TR, TL } do
		for i = 1, #x, 2 do
			local t = TON[x[i + 1]]
			table.insert(l, { t = x[i], was = "ton", ton = t.n, hoehe = t.h, laut = t.l })
		end
	end
	for _, t in { 0, 1, 1.25, 2 } do table.insert(l, { t = t, was = "ton", ton = "fx_tief", hoehe = 1.9, laut = 0.14 }) end
	table.insert(l, { t = 0.01, was = "funken", ort = V3(1.5, 0.7, -1.6), n = 6, farbe = GOLD })
	table.insert(l, { t = 0.01, was = "funken", ort = V3(-1.55, 0.6, -1.5), n = 6, farbe = GOLD })
	return l
end)(), f = function(P: Haltung, s: number)
	local T = 4
	trommelt(P.aR, s, T, TR, 1)
	trommelt(P.aL, s, T, TL, -1)
	pole(P, 0.6, -1, 0.15)
	local schlag = (0.5 + 0.5 * cos(ZPI * (s * 2 - 0.08))) ^ 1.6
	local knall = runde(s, T, 13, 0.5, 0, 1, 0.3, 0)
	local wirbel = runde(s, T, 10, 0.8, 2.85, 1, 3.8, 0)
	P.hy = -0.34 - 0.07 * schlag - 0.12 * wirbel + 0.1 * runde(s, T, 15, 0.6, 3.8, 1, 3.98, -0.6, 4 - 0.01, -0.6, 0.2, 0)
	P.hz = 0.12
	fuss(P.fR, 0.46, -0.3, 0, -0.24 + 0.3 * runde(s, T, 26, 0.8, 0, 0, 0.8, 1, 1, 0, 1.12, 1, 1.25, 0, 1.8, 1, 2, 0, 3.8, 1)) -- tritt die große Trommel
	fuss(P.fL, 0.6, 0.02, 0, 0.26 * (1 - schlag))
	P.fR.g, P.fL.g = 0.2, 0.3
	P.fR.kn, P.fL.kn = 0.4, 0.45
	P.rn = -0.16 - 0.08 * schlag - 0.14 * wirbel + 0.14 * knall
	P.rg = -0.16 + 0.2 * runde(s, T, 9, 0.7, 0.25, 0, 3.1, 1, 3.4, 0, 3.6, -1, 3.9, 0)
	P.rr = -0.06 * sin(s * PI)
	P.kn = 0.08 - 0.34 * (0.5 + 0.5 * cos(ZPI * (s * 2 - 0.2))) * (1 - 0.6 * knall) + 0.3 * knall
	P.kg = 0.25 * sin(s * PI * 0.5 + 0.4) - P.rg * 0.6
	P.kr = 0.16 * sin(s * PI * 0.5)
end }

-- Akku leer: wird langsamer, knickt ruckweise ein, die Lichter gehen aus, die Arme pendeln aus – Funke, Zucken, und er fährt mit einer ganzen Kopfdrehung wieder hoch
L.akku = { dauer = 5.6, ein = 0.15, aus = 0.35, bild = 2.3, blick = 0.7, marken = { { t = 0.25, was = "ton", ton = "fx_servo", hoehe = 0.9, laut = 0.12 }, { t = 1.5, was = "ton", ton = "rk_emp", hoehe = 1.2, laut = 0.06 }, { t = 3.12, was = "funken", an = "rumpf", ort = V3(0, 0.5, 0.95), zu = V3(0, 0.6, 0.6), n = 9, farbe = CYAN }, { t = 3.12, was = "ton", ton = "fx_knistern", hoehe = 1.2, laut = 0.14 }, { t = 3.6, was = "funken", an = "rumpf", ort = V3(0.3, 0.7, 0.9), zu = V3(0.3, 0.6, 0.5), n = 12, farbe = CYAN }, { t = 3.6, was = "ton", ton = "fx_knistern", hoehe = 1.4, laut = 0.16 },
	{ t = 3.95, was = "ton", ton = "fx_kraft", hoehe = 1.3, laut = 0.16 }, { t = 4.0, was = "ring", weit = 8 }, { t = 4.0, was = "licht", ort = V3(0, 0.5, -1) } }, f = function(P: Haltung, s: number)
	-- in Stufen nach unten, oben mit Schwung
	local leer = spur(s, 11, 0.62, 0, 0.3, 0.2, 0.62, 0.38, 0.95, 0.62, 1.3, 0.8, 1.62, 1, 3.94, 0)
	local hoch = spur(s, 13, 0.42, 0, 3.94, 1, 4.5, 0)
	local zuckt = huelle(s, 3.09, 3.18, 0.075, 0.16) + huelle(s, 3.56, 3.66, 0.075, 0.2)
	local flimmert = s > 0.9 and s < 1.62 and sin(s * 41) > 0.1 or s >= 1.62 and s < 3.96 and not (s > 3.12 and s < 3.2 or s > 3.6 and s < 3.74 and sin(s * 90) > 0)
	P.auge = if flimmert then 0 else 1
	P.hy = -0.07 - 0.4 * leer + 0.08 * hoch + 0.06 * zuckt
	P.hz = 0.3 * leer
	P.hn = -0.3 * leer + 0.06 * zuckt
	P.rn = -0.98 * leer + 0.16 * hoch + 0.3 * zuckt
	P.rr = spur(s, 9, 0.5, 0, 0.3, 0.1, 0.62, -0.1, 0.95, 0.08, 1.62, 0, 3.12, 0.07, 3.3, 0)
	P.rg = 0.14 * zuckt * sin(s * 30)
	P.kn = -0.42 * leer + 0.24 * hoch + 0.4 * zuckt
	P.kr = spur(s, 9, 0.5, 0, 0.62, 0.18, 1.3, 0.3, 3.94, 0)
	P.kg = ZPI * weich((s - 4.12) / 0.62) -- der Kopf dreht sich einmal ganz herum
	-- Arme baumeln von der Schulter senkrecht herunter und pendeln aus
	local pendel = huelle(s, 1.1, 3.0, 0.5, 0.6) * exp(-max(0, s - 1.6) * 0.75) * sin((s - 1.1) * 5.2)
	local neig = -(P.hn + P.rn)
	for i, a in { P.aR, P.aL } do
		local w = neig + 0.3 * pendel * (if i == 1 then 1 else 0.85)
		hin(a, clamp(leer * 1.3, 0, 1), 1.02, 0.62 - 1.46 * cos(w), -1.46 * sin(w))
		a.y += 0.5 * zuckt * (if i == 1 then 1 else 0.4)
		hin(a, hoch, 1.5, 0.5, -0.5)
		pol(a, 0.5, 0.2, 1)
	end
	for _, f in { P.fR, P.fL } do f.kn = 0.1 + 0.35 * leer end
	P.fR.g, P.fL.g = 0.08 - 0.2 * leer, 0.08 - 0.2 * leer
end }

-- Breakdance-Kreisel: lässt sich fallen, rollt auf den Rücken, dreht sich mit angezogenen Knien, reißt die Beine auseinander, zieht sie wieder an und federt auf die Füße
L.kreisel = { dauer = 4.9, ein = 0.15, aus = 0.35, bild = 1.75, blick = 0.6, marken = { { t = 0.62, was = "staub", n = 9, weit = 6 }, { t = 0.62, was = "ton", ton = "landung", hoehe = 0.9, laut = 0.24 }, { t = 0.95, was = "ton", ton = "rutschen", hoehe = 1, laut = 0.14 }, { t = 1.25, was = "funken", ort = V3(0.5, -2.15, 0.4), zu = V3(0.8, 0.35, 0.3), n = 9, farbe = ORANGE }, { t = 1.7, was = "funken", ort = V3(-0.5, -2.15, 0.2), zu = V3(-0.7, 0.35, 0.6), n = 9, farbe = ORANGE }, { t = 1.75, was = "ring", weit = 9 },
	{ t = 2.15, was = "funken", ort = V3(0.3, -2.15, -0.5), zu = V3(0.3, 0.35, -0.9), n = 9, farbe = ORANGE }, { t = 2.6, was = "funken", ort = V3(-0.3, -2.15, 0.4), zu = V3(-0.9, 0.35, 0.1), n = 8, farbe = ORANGE }, { t = 2.5, was = "ring", weit = 7, farbe = WEISS }, { t = 4.2, was = "staub", n = 9, weit = 7 }, { t = 4.2, was = "ton", ton = "landung", hoehe = 1, laut = 0.26 } }, f = function(P: Haltung, s: number)
	local sitzt = weich(s / 0.36)
	local liegt = weich((s - 0.3) / 0.36)
	local auf = weich((s - 3.72) / 0.44)
	local aufRoll = spur(s, 15, 0.7, 0, 3.42, 1, 3.7, 0) -- schaukelt noch einmal zurück
	local lage = liegt * (1 - auf)
	P.p = 0.3
	P.n = PI / 2 * lage + 0.5 * aufRoll
	P.g = 5 * ZPI * weich((s - 0.55) / 2.95)
	P.y = misch(0, -1.62, lage) + 0.28 * aufRoll + flug(s, 3.78, 0.42, 1.15)
	P.hy = misch(-0.07, -0.95, sitzt) * (1 - liegt) - 0.05 * lage + spur(s, 19, 0.6, 0, 4.14, -0.48, 4.34, 0)
	P.hz = 0.35 * sitzt * (1 - liegt)
	P.rn = -0.3 * sitzt * (1 - liegt) - 0.16 * lage
	local stern = huelle(s, 1.3, 2.35, 0.35, 0.35)
	local kreist = s * 7
	for i, f in { P.fR, P.fL } do
		local x = if i == 1 then 1 else -1
		f.w = 1 - liegt
		fussHin(f, sitzt, 0.38, -0.62, 0.16 * sin(PI * sitzt), 0) -- die Füße gehen nach vorn, das Gesäß dahinter auf den Boden
		-- angezogen; dann weit offen und kreisend wie eine Schere
		fussHin(f, lage, 0.36, -0.72, 0.86, 0.5)
		fussHin(f, stern * lage, 1.22 + 0.2 * cos(kreist) * x, -0.6 + 0.3 * sin(kreist + (if i == 1 then 0 else PI)), 0.74 + 0.25 * cos(kreist) * x, 0.9)
		fussHin(f, aufRoll * lage, 0.34, -1.05, 1.5, 0.6)
		f.kn = 0.15 + 0.2 * lage * (1 - stern)
		f.k += 0.5 * inLuft(s, 3.78, 0.42)
		f.h += 0.22 * inLuft(s, 3.78, 0.42)
	end
	for i, a in { P.aR, P.aL } do
		local x = if i == 1 then 1 else -1
		hin(a, sitzt * (1 - liegt), 1.15, -0.95, 0.95)
		hin(a, lage, 0.16, 0.5, -0.95) -- Arme gekreuzt: schneller
		hin(a, stern * lage, 1.9, 0.75 + 0.1 * x, -0.05)
		hin(a, aufRoll * lage, 0.95, 1.6, 0.5)
		polHin(a, lage, 1, -0.2, 0.2)
		local landet = spur(s, 15, 0.55, 0, 4.0, 1, 4.5, 0)
		hin(a, landet, 1.75, 0.55, -0.45)
	end
	P.kn = -0.3 * lage + 0.2 * auf * (1 - weich((s - 4.4) / 0.3))
	P.rr = 0.08 * sin(kreist) * stern
end }

-- Schweben: setzt sich in die Luft, Beine gekreuzt, Hände auf den Knien, die Augen gehen zu; er steigt und sinkt mit dem Atem, ein Ring und drei Lichter kreisen. Bleibt, bis man sich bewegt
L.schweben = { dauer = 7, halt = true, ein = 0.2, aus = 0.3, bild = 2.4, zeug = "ring", zeugVon = 0.5, periode = 3.3, ab = 1, marken = { { t = 0.3, was = "ring", weit = 8, einmal = true }, { t = 0.3, was = "ton", ton = "fx_sog", hoehe = 1, laut = 0.14, einmal = true }, { t = 0, was = "glut", n = 5, weit = 2.6 }, { t = 1.6, was = "glut", n = 4, weit = 2.6, farbe = GOLD }, { t = 0, was = "ton", ton = "fx_summen", hoehe = 0.8, laut = 0.04 } }, f = function(P: Haltung, s: number)
	local an = weich((s - 0.16) / 0.85)
	local sitzt = weich((s - 0.25) / 0.6)
	local t = max(0, s - 1)
	local atem = sin(t * 1.9) * weich(t)
	P.y = spur(s, 5.5, 0.62, 0, 0.16, 0.62) + 0.13 * atem
	P.hy = -0.07 + spur(s, 14, 0.7, 0, 0, -0.28, 0.2, 0)
	P.r = 0.035 * sin(t * 0.8)
	P.auge = if s > 1.1 then 0 else 1
	for i, f in { P.fR, P.fL } do
		-- Füße vor dem Schoß gekreuzt
		fussHin(f, sitzt, if i == 1 then -0.1 else -0.04, if i == 1 then -0.66 else -0.42, if i == 1 then 0.84 else 0.9, 0.2)
		f.kn = misch(0.1, 1.18, sitzt)
		f.q = -0.5 * sitzt
		f.g = misch(0.08, -1.1, sitzt)
		local a = if i == 1 then P.aR else P.aL
		local bogen = sin(PI * clamp((s - 0.1) / 0.9, 0, 1))
		hin(a, an, 1.06 + 0.8 * bogen, -0.72 + 1.15 * bogen + 0.03 * atem, -0.7 + 0.3 * bogen)
		polHin(a, an, 0.9, -0.2, 0.6)
	end
	P.rn = 0.05 * an + 0.05 * atem
	P.kn = -0.05 * an + 0.05 * sin(t * 1.9 - 0.7)
	P.kr = 0.05 * sin(t * 0.8 + 1)
end }

-- Kopfstand-Drehung: Hände an den Boden, die Beine schwingen hoch, er dreht sich auf dem Helm, öffnet die Beine zur Waage und rollt nach vorn wieder auf die Füße
L.kopfstand = { dauer = 4.9, ein = 0.15, aus = 0.35, bild = 2.05, blick = 0.4, marken = { { t = 0.3, was = "ton", ton = "fx_blech", hoehe = 1.2, laut = 0.14 }, { t = 0.95, was = "staub", n = 6 }, { t = 1.3, was = "ring", weit = 7 }, { t = 1.35, was = "ton", ton = "fx_surren", hoehe = 0.8, laut = 0.07 }, { t = 1.6, was = "funken", ort = V3(0.2, -2.15, 0.3), zu = V3(0.8, 0.4, 0.4), n = 8, farbe = ORANGE }, { t = 2.1, was = "funken", ort = V3(-0.2, -2.15, -0.3), zu = V3(-0.8, 0.4, -0.4), n = 8, farbe = ORANGE }, { t = 2.6, was = "funken", ort = V3(0.1, -2.15, -0.3), zu = V3(0.3, 0.4, -0.9), n = 8, farbe = ORANGE }, { t = 2.2, was = "ring", weit = 8, farbe = WEISS },
	{ t = 3.86, was = "staub", n = 8 }, { t = 3.86, was = "ton", ton = "landung", hoehe = 1, laut = 0.24 } }, f = function(P: Haltung, s: number)
	local beugt = weich(s / 0.42)
	local rauf = weich((s - 0.38) / 0.62)
	local ab = weich((s - 3.2) / 0.78)
	local steht = rauf * (1 - ab)
	P.p = 0.6
	P.n = -3.1 * rauf - (ZPI - 3.1) * ab -- nie genau kopfüber: So ist immer klar, in welche Richtung es zurückgeht
	-- Schulter: im Stand 2,9 über dem Boden, im Kopfstand 1,45, beim Abrollen auf dem Rücken 1,0
	local unten = sin(PI * ab)
	P.y = -1.3 * rauf * (1 - weich((ab - 0.5) / 0.5)) - 0.5 * unten
	P.g = 3 * ZPI * weich((s - 1.0) / 2.1)
	P.z = -0.4 * sin(PI * rauf) + 0.5 * unten
	P.hy = -0.07 - 0.66 * beugt * (1 - rauf) + 0.05 * steht + spur(s, 15, 0.7, 0, 3.55, -0.55, 4.02, -0.5, 4.14, 0)
	P.hz = 0.2 * beugt * (1 - rauf)
	P.hn = -0.5 * beugt * (1 - rauf) + 0.1 * sin(PI * ab)
	P.rn = -0.9 * beugt * (1 - rauf) - 0.55 * unten
	local offen = huelle(s, 1.35, 2.3, 0.35, 0.35)
	local schere = huelle(s, 2.3, 2.95, 0.3, 0.3)
	local w = (s - 1.35) * 5
	for i, f in { P.fR, P.fL } do
		local x = if i == 1 then 1 else -1
		f.w = 1 - weich((s - 0.38 - (if i == 1 then 0 else 0.07)) / 0.2)
		fussHin(f, steht, 0.26, 0.05, -0.28, 0.7)
		fussHin(f, offen * steht, 1.34, 0.1 * sin(w) * x, 0.16, 0.6)
		fussHin(f, schere * steht, 0.3, 0.98 * x * cos((s - 2.3) * 4.5), 0.06 + 0.22 * cos((s - 2.3) * 4.5) ^ 2, 0.6)
		fussHin(f, unten, 0.36, -0.62, 0.95, 0.3)
		f.h += 0.3 * sin(PI * rauf) * (if i == 1 then 1 else 0.4)
		f.kn = 0.1
	end
	for i, a in { P.aR, P.aL } do
		hin(a, beugt, 1.0, -2.06, -1.15)
		a.w = beugt * (1 - weich((s - 0.96) / 0.3))
		-- beim Drehen sind die Hände frei
		local frei0 = weich((s - 0.96) / 0.3)
		hin(a, frei0 * steht, misch(1.55, 2.2, offen), misch(1.5, 0.9, offen), -0.2)
		hin(a, unten, 0.66, -0.6, -0.9)
		local landet = spur(s, 14, 0.6, 0, 3.86, 1, 4.45, 0)
		hin(a, landet, 1.2, 0.2, -1.1)
		pol(a, 1, 0.1, 0.5)
		bogen(a, s, 1.07, 1, -1)
	end
	P.an = 1.5 * weich((s - 0.3) / 0.35) * (1 - ab) -- die Antenne klappt weg, sonst steckte sie im Boden
	P.kn = -0.35 * beugt * (1 - rauf) - 0.55 * unten + 0.15 * weich((s - 3.9) / 0.2) * (1 - weich((s - 4.4) / 0.3))
end }

-- Auseinanderfallen: es schüttelt ihn, der Kopf springt ab, die Arme fallen, die Brust kippt von der Hüfte; der Kopf sieht sich um – dann ziehen sich die Teile eins nach dem anderen wieder zusammen
local function faellt(f: Frei, s: number, ab: number, zurueck: number, fall: number, von: { number }, nach: { number })
	-- von: Ort am Körper, nach: Ort am Boden { x, y, z, n, g, r }; springt beim Aufkommen noch einmal hoch
	if s < ab then return end
	local u = clamp((s - ab) / fall, 0, 1)
	local nachU = clamp((s - ab - fall) / 0.34, 0, 1)
	local k = weich((s - zurueck) / 0.42)
	f.w = weich((s - ab) / 0.05) * (1 - weich((s - zurueck - 0.3) / 0.12))
	local weg = u * (2 - u) * 0.5 + 0.5 * u
	f.x, f.z = misch(misch(von[1], nach[1], weg), von[1], k), misch(misch(von[3], nach[3], weg), von[3], k)
	f.y = misch(misch(von[2], nach[2], u * u) + 0.32 * 4 * nachU * (1 - nachU), von[2], k) + 0.9 * sin(PI * k) * (1 - k)
	local d = weich(u) * 0.8 + 0.2 * weich(nachU)
	f.n, f.g, f.r = nach[4] * d * (1 - k), nach[5] * d * (1 - k), nach[6] * d * (1 - k)
end
L.zerfallen = { dauer = 5.6, ein = 0.12, aus = 0.35, bild = 2.5, blick = 0.5, marken = { { t = 0.1, was = "ton", ton = "kisteWackeln", hoehe = 1.3, laut = 0.16 }, { t = 0.62, was = "funken", an = "rumpf", ort = V3(0, 1.1, 0), n = 9, farbe = CYAN }, { t = 0.62, was = "ton", ton = "fx_zerfall", hoehe = 1.1, laut = 0.16 }, { t = 1.14, was = "staub", n = 7 }, { t = 1.3, was = "ton", ton = "fx_blech", hoehe = 0.8, laut = 0.16 }, { t = 3.5, was = "ton", ton = "fx_sog", hoehe = 1.3, laut = 0.14 },
	{ t = 4.0, was = "ton", ton = "portal_raste", hoehe = 1.3, laut = 0.14 }, { t = 4.02, was = "funken", an = "rumpf", ort = V3(0, -0.5, -0.4), n = 8, farbe = CYAN }, { t = 4.2, was = "ton", ton = "portal_raste", hoehe = 1.5, laut = 0.14 }, { t = 4.22, was = "funken", an = "rumpf", ort = V3(0.95, 0.6, 0), n = 6, farbe = CYAN }, { t = 4.34, was = "funken", an = "rumpf", ort = V3(-0.95, 0.6, 0), n = 6, farbe = CYAN }, { t = 4.56, was = "ton", ton = "portal_raste", hoehe = 1.8, laut = 0.16 }, { t = 4.58, was = "funken", an = "rumpf", ort = V3(0, 1.1, 0), n = 9, farbe = GOLD } }, f = function(P: Haltung, s: number)
	local schuettelt = huelle(s, 0.02, 0.6, 0.3, 0.1) + 0.7 * huelle(s, 3.3, 3.7, 0.25, 0.2)
	local z = sin(s * 52) * schuettelt
	P.hx, P.rr, P.kr, P.rg = 0.05 * z, 0.06 * z, 0.12 * sin(s * 47 + 1) * schuettelt, 0.07 * sin(s * 43) * schuettelt
	-- Hüfte sackt auf den Boden, die Beine klappen auseinander
	local sackt = weich((s - 0.86) / 0.3) ^ 2 * (1 - weich((s - 3.55) / 0.42))
	P.hy = -0.07 - 1.1 * sackt + 0.05 * spur(s, 18, 0.35, 0, 1.14, 1, 1.22, 0)
	P.hr = -0.12 * sackt
	for i, f in { P.fR, P.fL } do
		fussHin(f, sackt, if i == 1 then 1.1 else 0.95, if i == 1 then -0.35 else 0.25, 0.02, if i == 1 then -0.5 else 0.3)
		f.kn, f.g = 0.1 + 0.6 * sackt, 0.08 + 0.7 * sackt
	end
	haende(P, 1.1, -0.68, -0.38)
	-- Brust: kippt nach hinten herunter und liegt auf dem Rücken
	faellt(P.freiR, s, 0.84, 3.6, 0.34, { 0, -0.07, 0, 0, 0, 0 }, { 0.15, -1.4, 1.15, 1.42, 0.35, 0 })
	faellt(P.freiA, s, 0.72, 3.8, 0.42, { 0.94, 0.55, 0, 0, 0, 0 }, { 1.95, -1.9, -0.4, 1.35, -0.7, 0.4 })
	faellt(P.freiB, s, 0.78, 3.92, 0.42, { -0.94, 0.55, 0, 0, 0, 0 }, { -1.9, -1.9, 0.5, 1.35, 1.1, -0.3 })
	faellt(P.freiK, s, 0.6, 4.12, 0.5, { 0, 1.35, 0, 0, 0, 0 }, { -0.35, -1.66, -1.5, 0, 0.25, 0 })
	local k = P.freiK
	if s > 0.6 then
		local rollt = weich((s - 0.62) / 0.9) * (1 - weich((s - 4.1) / 0.3))
		local sucht = huelle(s, 1.7, 3.2, 0.3, 0.3)
		k.n -= ZPI * weich((s - 0.62) / 0.72) -- überschlägt sich einmal nach vorn
		k.g += sucht * 0.95 * sin((s - 1.7) * 4.2)
		k.r += 0.14 * rollt * sin(s * 3) + 0.12 * sucht * cos((s - 1.7) * 4.2)
		k.y += 0.16 * abs(sin((s - 3.3) * 9)) * huelle(s, 3.3, 3.9, 0.1, 0.1)
	end
	local stolz = spur(s, 12, 0.5, 0, 4.66, 1, 5.15, 0)
	P.rn = 0.14 * stolz
	P.hy += 0.05 * stolz
	for _, a in { P.aR, P.aL } do
		hin(a, stolz, 1.35, 0.1, -0.5)
		a.e = 0
	end
	P.kg = spur(s, 12, 0.6, 0, 4.7, 0.45, 4.95, -0.45, 5.2, 0)
end }

-- Siegerpose: dreht sich im Sprung einmal herum, landet auf einem Knie, die Faust fährt nach oben, links und rechts sprüht Feuerwerk
L.sieger = { dauer = 4.4, ein = 0.14, aus = 0.4, bild = 1.75, blick = 0.3, marken = { { t = 0.36, was = "ton", ton = "sprung", hoehe = 1, laut = 0.22 }, { t = 0.96, was = "staub", n = 10, weit = 10 }, { t = 0.96, was = "ton", ton = "landung", hoehe = 0.8, laut = 0.3 }, { t = 1.3, was = "feuerwerk", n = 0, ort = V3(0, 1.6, 0) }, { t = 1.3, was = "ton", ton = "ab_konfetti", hoehe = 0.9, laut = 0.24 }, { t = 1.34, was = "ton", ton = "medaille", hoehe = 1, laut = 0.18 }, { t = 1.95, was = "feuerwerk", n = 1, ort = V3(0, 2.3, 0) }, { t = 1.95, was = "ton", ton = "fw_prasseln", hoehe = 1.1, laut = 0.16 },
	{ t = 2.6, was = "feuerwerk", n = 3, ort = V3(0, 1.8, 0) }, { t = 2.6, was = "ton", ton = "ab_konfetti", hoehe = 1.1, laut = 0.2 }, { t = 1.3, was = "saeule", weit = 4 } }, f = function(P: Haltung, s: number)
	local t0, d = 0.36, 0.6
	P.y = flug(s, t0, d, 1.9)
	P.g = ZPI * weich((s - t0 + 0.02) / (d + 0.02))
	local knie = spur(s, 15, 0.7, 0, t0 + d - 0.1, 1, 3.5, 0)
	local auf = spur(s, 13, 0.48, 0, 1.18, 1, 3.35, 0)
	local pumpt = spur(s, 15, 0.5, 0, 1.9, -1, 2.04, 0, 2.5, -1, 2.64, 0)
	local luft = inLuft(s, t0, d)
	P.hy = -0.07 + spur(s, 18, 0.65, 0, 0, -0.48, t0 - 0.08, 0.02) - 0.68 * knie + 0.1 * auf
	P.hz = 0.14 * knie
	-- links steht der Fuß vorn, rechts kniet er
	fussHin(P.fL, knie, 0.42, -0.62, 0, 0)
	fussHin(P.fR, knie, 0.42, 0.72, 0, 1.35)
	for _, f in { P.fR, P.fL } do
		f.h += 0.5 * luft
		f.k += 0.6 * luft
		f.kn = 0.15
	end
	P.hn = -0.06 * knie
	P.rn = spur(s, 14, 0.6, 0, 0, -0.35, t0 - 0.1, 0.1, t0 + d, -0.62, 1.16, 0.2, 3.35, 0)
	P.rg = spur(s, 12, 0.6, 0, 0, -0.5, 0.3, 0.2, t0 + d, -0.25, 1.18, 0.3, 3.35, 0)
	P.rr = 0.16 * auf
	hand(P.aR, spur(s, 16, 0.55, 1.1, 0, 1.3, t0 - 0.06, 0.4, t0 + d - 0.05, 0.9, 1.18, 1.22, 3.35, 1.1), spur(s, 16, 0.5, -0.68, 0, -0.4, t0 - 0.06, 0.6, t0 + d - 0.05, -0.85, 1.18, 2.08, 3.35, -0.68) + 0.55 * pumpt, spur(s, 16, 0.55, -0.38, 0, 0.5, t0 - 0.06, -0.8, t0 + d - 0.05, -0.8, 1.18, -0.2, 3.35, -0.38))
	hand(P.aL, spur(s, 16, 0.55, 1.1, 0, 0.6, t0 - 0.06, 0.4, t0 + d - 0.05, 1.2, 1.18, 0.9, 3.35, 1.1), spur(s, 16, 0.55, -0.68, 0, 0, t0 - 0.06, 0.5, t0 + d - 0.05, 0.1, 1.18, -0.34, 3.35, -0.68), spur(s, 16, 0.55, -0.38, 0, -0.7, t0 - 0.06, -0.8, t0 + d - 0.05, 0.4, 1.18, -0.12, 3.35, -0.38))
	polHin(P.aL, auf, 1, 0.1, 0.25)
	pol(P.aR, 1, -0.5, 0.4)
	bogen(P.aR, s, 1.28)
	bogen(P.aR, s, 3.43)
	P.kn = spur(s, 12, 0.55, 0, t0 + d, -0.35, 1.2, 0.34, 3.35, 0)
	P.kg = -0.25 * auf + 0.4 * sin((s - 1.5) * 2.9) * huelle(s, 1.5, 3.2, 0.3, 0.3)
	P.hx = 0.05 * sin((s - 1.4) * 3.1) * auf
end }

-- Raketenstart: geht in die Knie, die Düsen zünden, es schüttelt ihn; er hebt ab, rollt oben einmal um sich selbst, sinkt auf dem Strahl zurück und landet auf Knie und Faust
L.rakete = { dauer = 6, ein = 0.15, aus = 0.45, bild = 1.5, blick = 0.5, zeug = "duesen", zeugVon = 0.45, zeugBis = 4.3, marken = (function(): { Marke }
	local l: { Marke } = { { t = 0.45, was = "ton", ton = "rk_zisch", hoehe = 0.8, laut = 0.14 }, { t = 0.5, was = "staub", n = 10, weit = 7 }, { t = 0.98, was = "ton", ton = "fw_steigen", hoehe = 0.75, laut = 0.26 }, { t = 1.0, was = "ring", weit = 12, farbe = ORANGE }, { t = 1.0, was = "licht", farbe = ORANGE, weit = 16 }, { t = 1.0, was = "dampf", zu = V3(1, 0.2, 0), n = 8 }, { t = 1.0, was = "dampf", zu = V3(-1, 0.2, 0), n = 8 },
		{ t = 4.0, was = "staub", n = 10 }, { t = 4.36, was = "staub", n = 10, weit = 11 }, { t = 4.36, was = "ton", ton = "portal_schlag", hoehe = 1.1, laut = 0.2 } }
	for i = 0, 24 do
		local t = 0.5 + 0.15 * i
		table.insert(l, { t = t, was = "glut", an = if i % 2 == 0 then "fussR" else "fussL", ort = V3(if i % 2 == 0 then 0.37 else -0.37, -3.2, 0), n = 2, weit = 0.4, farbe = ORANGE })
		if i % 2 == 0 then table.insert(l, { t = t, was = "dampf", an = "rumpf", ort = V3(0, -1.9, 0.76), zu = V3(0, -1, 0.1), n = 2 }) end
	end
	return l
end)(), f = function(P: Haltung, s: number)
	local hocke = spur(s, 11, 0.75, 0, 0.05, 1, 0.94, 0)
	local bebt = huelle(s, 0.45, 1.0, 0.25, 0.3) * 0.03 + huelle(s, 1.0, 4.1, 0.2, 0.2) * 0.012
	local steigt = clamp((s - 0.96) / 1.15, 0, 1)
	local sinkt = clamp((s - 2.95) / 1.4, 0, 1)
	local hoch = steigt * steigt * (3 - 2 * steigt) * 5.2
	local flieg = huelle(s, 1.0, 4.1, 0.35, 0.28)
	P.y = hoch * (1 - weich(sinkt) * (1 + 0)) + 0.16 * sin((s - 2) * 4) * huelle(s, 2, 3.1, 0.3, 0.4) + bebt * sin(s * 71)
	P.x, P.z = bebt * sin(s * 63), 0.35 * sin(PI * clamp((s - 1.9) / 1.6, 0, 1)) + bebt * cos(s * 67)
	P.g = ZPI * weich((s - 1.75) / 1.05) -- Rolle um die eigene Achse
	P.n = -0.14 * sin(PI * steigt) * steigt + 0.12 * sin(PI * sinkt)
	local knie = spur(s, 15, 0.68, 0, 4.22, 1, 5.15, 0)
	P.hy = -0.07 - 0.5 * hocke - 0.7 * knie
	P.hz = 0.16 * knie
	P.rn = -0.42 * hocke + 0.1 * flieg - 0.66 * knie
	P.hn = -0.1 * hocke - 0.16 * knie
	for i, f in { P.fR, P.fL } do
		local x = if i == 1 then 1 else -1
		fussHin(f, flieg, 0.34, 0.12 + 0.08 * sin(s * 5 + i * 2), if i == 1 then 0.34 else 0.1, 0.55)
		fussHin(f, knie, 0.44, if i == 1 then 0.72 else -0.55, 0, if i == 1 then 1.35 else 0)
		f.kn = 0.15
		f.a += 0.05 * x * sin(s * 4) * flieg * x
	end
	-- Start: Fäuste unten, dann eine Faust voraus; oben breitet er die Arme aus; Landung auf der rechten Faust
	local voraus = huelle(s, 1.0, 1.9, 0.3, 0.4)
	local breit = huelle(s, 1.9, 4.05, 0.4, 0.3)
	haende(P, misch(1.1, 1.25, hocke), misch(-0.68, -0.5, hocke), misch(-0.38, 0.35, hocke))
	hin(P.aR, voraus, 0.62, 2.1, -0.1)
	hin(P.aL, voraus, 1.1, -0.9, 0.2)
	hin(P.aR, breit, 1.95, 0.05 + 0.14 * sin(s * 6), -0.1)
	hin(P.aL, breit, 1.95, 0.05 + 0.14 * sin(s * 6 + 2.5), -0.1)
	local stemmt = weich((s - 4.1) / 0.22) * (1 - weich((s - 5.1) / 0.3))
	hin(P.aR, stemmt, 0.62, -2.08, -0.98)
	P.aR.w = stemmt
	hin(P.aL, knie, 1.75, 0.5, 0.75)
	pole(P, 1, -0.2, 0.5)
	polHin(P.aR, breit, 0.3, -1, 0.35)
	polHin(P.aL, breit, 0.3, -1, 0.35)
	polHin(P.aL, huelle(s, 4.05, 5.6, 0.25, 0.2), 1, 0.2, -0.3)
	bogen(P.aR, s, 1.15)
	P.kn = 0.1 * hocke + 0.22 * voraus - 0.1 * breit + spur(s, 11, 0.6, 0, 4.3, -0.1, 4.75, 0.6, 5.2, 0)
	P.kg = 0.3 * sin(s * 2.4) * breit
end }

return H
