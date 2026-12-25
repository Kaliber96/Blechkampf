--!strict
-- Auren, Bauanleitungen Teil 2 von 4: Schweißfunken, Giftnebel, Notenwirbel, Feuerkreis, Frostkristalle, Funkenblitz, Magnetringe, Wasserspirale, Schattenrauch.
-- BODEN[Name](w) zeichnet den Kreis am Boden und gibt puls(k) zurück (kurz aufleuchten); BAU[Name](w) baut alles um den Körper.
local Werk = require(script.Parent.AuraWerk)
type Stift = Werk.Stift
type Bauer = Werk.Bauer
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local NEON, GLAS, FELD = Enum.Material.Neon, Enum.Material.Glass, Enum.Material.ForceField
local sin, cos, floor, max, min, clamp, abs, PI, ZWEI = math.sin, math.cos, math.floor, math.max, math.min, math.clamp, math.abs, math.pi, math.pi * 2
local WEISS, SCHWARZ = C(255, 255, 255), C(0, 0, 0)
local zuf, weich, kreis, misch, schein, fleck, nebel, welle = Werk.zuf, Werk.weich, Werk.kreis, Werk.misch, Werk.schein, Werk.fleck, Werk.nebel, Werk.welle
local glimmen, glitzern, kristall, saeulen, zacken, blitz, nachglut, ort = Werk.glimmen, Werk.glitzern, Werk.kristall, Werk.saeulen, Werk.zacken, Werk.blitz, Werk.nachglut, Werk.ort
local grund, lichtreif, flechtwerk, striche, sternzug, lanze, zacke, zackenblitz = Werk.grund, Werk.lichtreif, Werk.flechtwerk, Werk.striche, Werk.sternzug, Werk.lanze, Werk.zacke, Werk.zackenblitz
local entladung, figur, HOEHE, lagen, spirale, eisstern = Werk.entladung, Werk.figur, Werk.HOEHE, Werk.lagen, Werk.spirale, Werk.eisstern

local BAU: { [string]: (Bauer) -> () } = {}
local BODEN: { [string]: (Bauer) -> (number) -> () } = {}
-- Flammenzunge, die sich im Kreis zur Seite neigt: unten hell, oben dunkel
local function zunge(st: Stift, a: number, r0: number, r1: number, breit: number, neigung: number, unten: Color3, oben: Color3, saum: Color3?)
	local lx, ly = ort(a - breit, r0)
	local rx, ry = ort(a + breit, r0)
	local m = r0 + (r1 - r0) * 0.45
	local mlx, mly = ort(a - breit * 0.5 + neigung * 0.24, m)
	local mrx, mry = ort(a + breit * 0.62 + neigung * 0.3, m)
	local sx, sy = ort(a + neigung, r1)
	st.dreieck(lx, ly, rx, ry, mrx, mry, unten)
	st.dreieck(lx, ly, mrx, mry, mlx, mly, unten)
	st.dreieck(mlx, mly, mrx, mry, sx, sy, oben)
	if saum and not st.grob then st.weg({ { lx, ly }, { mlx, mly }, { sx, sy }, { mrx, mry }, { rx, ry } }, 0.007, saum) end
end
-- Note: Kopf, Hals und Fähnchen (art 1) oder zwei Köpfe mit Doppelbalken (art 2); dunkler Saum, heller Kern
local function note(st: Stift, art: number, f: Color3, tief: Color3)
	for lage = 1, 2 do
		local dick, farbe = if lage == 1 then 0.2 else 0.09, if lage == 1 then tief else f
		local mehr = if lage == 1 then 0.1 else 0
		if art == 1 then
			st.kapsel(-0.24, -0.62, 0.4 + mehr, 0.6 + mehr, 66, farbe, 0, 0)
			st.weg({ { 0.02, -0.56 }, { 0.02, 0.88 }, { 0.16, 0.5 }, { 0.5, 0.26 }, { 0.44, -0.2 } }, dick, farbe)
		else
			st.kapsel(-0.56, -0.66, 0.36 + mehr, 0.54 + mehr, 66, farbe, 0, 0)
			st.kapsel(0.36, -0.5, 0.36 + mehr, 0.54 + mehr, 66, farbe, 0, 0)
			st.weg({ { -0.32, -0.6 }, { -0.32, 0.6 }, { 0.6, 0.78 }, { 0.6, -0.44 } }, dick, farbe)
			st.linie(-0.32, 0.6, 0.6, 0.78, dick * 1.7, farbe)
			st.linie(-0.32, 0.3, 0.6, 0.48, dick * 1.4, farbe)
		end
	end
end
-- Runden der Auren von Schweißfunken bis Schattenrauch: Ruhe → Ankündigung → Höhepunkt → Ausklang. Boden und Körper fragen dieselbe Uhr
local A2 = {}
-- Ist die Uhr seit „war“ an der Stelle ab einer Runde vorbeigekommen? Genau einmal je Runde, nie beim ersten Bild und nie nach einem Sprung der Uhr
function A2.um(war: number, t: number, takt: number, ab: number): boolean
	return t > war and t - war < 0.4 and floor((t - ab) / takt) > floor((war - ab) / takt)
end
-- Schlag vor x Sekunden: sofort da, dann verglüht er in weg Sekunden
function A2.schlag(x: number, weg: number): number
	return if x <= 0 or x >= weg then 0 else min(1, x * 20) * (1 - x / weg) ^ 1.6
end
-- losgelassene Feder: 1 vor dem Loslassen, dann schießt sie über die Null hinaus und schwingt aus (nach 1,7 s ruht sie)
function A2.feder(x: number, tempo: number, matt: number): number
	return if x <= 0 then 1 elseif x >= 1.7 then 0 else math.exp(-x * matt) * cos(x * tempo) * (1 - weich((x - 1.1) / 0.6))
end
-- wächst über sein Ziel hinaus und federt zurück: 0 vor x = 0, danach um 1
function A2.auf(x: number, tempo: number, matt: number): number return 1 - A2.feder(x, tempo, matt) end
-- laufender Ring oder Lichtwelle: Radius und Durchsichtigkeit x Sekunden nach dem Start (dauer = so lange läuft er)
function A2.lauf(setz: ((number, number) -> ())?, x: number, dauer: number, von: number, bis: number, durch: number)
	if not setz then return end
	local u = x / dauer
	if u <= 0 or u >= 1 then
		setz(bis, 1)
	else
		setz(von + (bis - von) * (1 - (1 - u) ^ 2), durch + (1 - durch) * u * u)
	end
end
-- Schweißfunken: Zweimal tippt der Brenner am Körper an, dann zieht er die Naht einmal rundherum, brennt am Ende durch und kühlt ab
A2.SCHWEISS, A2.NAHT = 6, 4.6
A2.TIPP = { 0.5, 0.95, 1.4 }
-- Sekunden seit dem Durchbrennen, Runde, Winkel des Brenners auf der Naht und wie hell die Spur hinter ihm glüht
function A2.schweiss(t: number): (number, number, number, number)
	local r = floor(t / A2.SCHWEISS)
	local s = t - r * A2.SCHWEISS
	local q = clamp((s - 1.6) / 2.6, 0, 1)
	-- Zug um Zug, wie eine ruhige Hand: mal schneller, mal langsamer
	return s - A2.NAHT, r, r * 2.2 - (0.5 * q + 0.5 * weich(q) + 0.012 * sin(q * ZWEI * 6)) * ZWEI, weich(q * 2.6) 
end
-- Kommt nach x = 0 schnell heraus und fällt langsam zurück (nach 1,8 s ist es vorbei)
function A2.puff(x: number): number return if x <= 0 or x >= 1.8 then 0 else weich(x / 0.15) * math.exp(-x * 2.4) * (1 - weich((x - 1.1) / 0.7)) end
-- Giftnebel: Kleine Blasen platzen immer schneller, eine große wächst aus der Lache, zittert und platzt; danach schwappt alles
A2.GIFT, A2.PLATZT = 7, 5
A2.BLUBB = { 0.6, 1.5, 2.3, 3, 3.55, 4, 4.35, 4.6 }
-- Sekunden seit dem Platzen, Runde und wie groß die Blase ist (0 … 1)
function A2.gift(t: number): (number, number, number)
	local r = floor(t / A2.GIFT)
	local s = t - r * A2.GIFT
	local q = clamp((s - 2.3) / 2.5, 0, 1)
	return s - A2.PLATZT, r, if s >= A2.PLATZT then 0 else q * (0.55 + 0.45 * q) * (1 + 0.05 * sin(s * 7) * (1 - q))
end
-- hier wächst sie in Runde r
function A2.blase(r: number): Vector3 return kreis(r * 2.4 + 5.2, 1.95, 0) end
-- Notenwirbel: vier Takte zu zwei Sekunden. Im dritten steigen die Noten, dann kratzt die Nadel, und auf die nächste Eins setzt alles wieder ein
A2.NOTEN, A2.EINS = 8, 6
-- Sekunden seit dem Einsatz, Runde, Drehung der Platte und wie laut es ist
function A2.noten(t: number): (number, number, number, number)
	local r = floor(t / A2.NOTEN)
	local s = t - r * A2.NOTEN
	local x = s - A2.EINS
	local dreh = t * 0.9 + r * 2.9 - 1.1 * weich((s - 5.3) / 0.22) + 0.9 * weich((s - 5.55) / 0.16) - 0.9 * weich((s - 5.76) / 0.2)
	local laut = if x < 0 then (0.55 + 0.25 * weich((s - 2) / 0.3) + 0.6 * clamp((s - 4) / 1.2, 0, 1)) * (1 - weich((s - 5.25) / 0.15)) else max(0.55, 2.2 * (1 - x / 1.7)) * min(1, x * 12)
	return x, r, if x > 0 then dreh + 4 * (1 - (1 - min(1, x / 1.7)) ^ 2.4) else dreh, laut
end
-- Feuerkreis: Ein Komet holt den anderen ein, sie prallen zusammen, rasen in beide Richtungen um den Kreis und treffen sich gegenüber: Da schlägt der ganze Ring hoch
A2.FEUER, A2.PRALL, A2.RINGS = 6, 4.2, 0.55
-- Sekunden seit dem Zusammenprall, Runde und Winkel, an dem sie sich treffen
function A2.feuer(t: number): (number, number, number)
	local r = floor(t / A2.FEUER)
	return t - r * A2.FEUER - A2.PRALL, r, r * 3.489 + 0.6
end
-- Winkel des Kometen i (0 jagt vorn, 1 hinterher)
function A2.komet(t: number, i: number): number
	local x, _, a = A2.feuer(t)
	if x <= 0 then
		local vor = a + 3 * x - 2.2 * (1 - math.exp(1.6 * x))
		return vor - i * PI * (1 - clamp((x + 3) / 3, 0, 1) ^ 2)
	end
	local d: number = if i == 0 then 1 else -1
	if x < A2.RINGS then return a + d * PI * x / A2.RINGS end
	-- hochgeschleudert: in einem weichen Bogen zurück auf die Bahn der nächsten Runde
	local dauer = A2.FEUER - A2.PRALL - A2.RINGS
	local u = (x - A2.RINGS) / dauer
	local von, nach = d * PI, if i == 0 then PI + 4.4 else -1.883
	local u2, u3 = u * u, u * u * u
	return a + von * (2 * u3 - 3 * u2 + 1) + d * PI / A2.RINGS * dauer * (u3 - 2 * u2 + u) + nach * (3 * u2 - 2 * u3) + 3 * dauer * (u3 - u2)
end
-- Frostkristalle: Die Kristalle halten an, zittern und stürzen in den Boden, dort schießt reihum das Eis heraus und zerfällt wieder
A2.FROST, A2.BRICHT = 8, 4.4
-- Sekunden seit dem Aufschlag, Runde und wie still und kalt es ist (0 … 1)
function A2.frost(t: number): (number, number, number)
	local r = floor(t / A2.FROST)
	local s = t - r * A2.FROST
	local x = s - A2.BRICHT
	return x, r, if x < 0 then weich((s - 2.3) / 1.6) else max(0, 1 - x * 6)
end
-- Funkenblitz: Kleine Entladungen kommen immer schneller, einen Augenblick ist alles dunkel, dann schlagen alle Bögen zugleich in den Ring
A2.FUNKE, A2.SCHLUG = 5, 3.6
A2.ZUCKT = { 0.3, 0.95, 1.5, 1.95, 2.3, 2.6, 2.84, 3, 3.12 }
-- Sekunden seit dem großen Schlag, Runde und Ladung (0 … 1)
function A2.funke(t: number): (number, number, number)
	local r = floor(t / A2.FUNKE)
	local x = t - r * A2.FUNKE - A2.SCHLUG
	return x, r, if x < 0 then clamp((x + 3) / 2.8, 0, 1) ^ 1.6 else 0
end
-- Magnetringe: Die Ringe ziehen sich an, schnappen in eine Ebene, laden sich auf und stoßen sich wieder ab
A2.MAGNET, A2.KLACK, A2.STOSS = 7, 4.2, 4.8
A2.RUCKT = { 0.8, 1.6, 2.3, 2.9, 3.4, 3.8, 4.2 }
-- Sekunden seit dem Einschnappen, seit dem Abstoßen, Runde und wie weit sie ausgerichtet sind (1 = eine Ebene, unter 0 = darüber hinaus gekippt)
function A2.magnet(t: number): (number, number, number, number)
	local r = floor(t / A2.MAGNET)
	local s = t - r * A2.MAGNET
	local x, y = s - A2.KLACK, s - A2.STOSS
	return x, y, r, if x < 0 then clamp((s - 2.3) / 1.9, 0, 1) ^ 3 elseif y < 0 then 1 - 0.06 * math.exp(-x * 9) * abs(sin(x * 34)) else A2.feder(y, 5, 2.2)
end
-- Wasserspirale: Das Wasser zieht sich zurück, schießt hoch, bricht oben als Krone auf und fällt klatschend herunter
A2.WASSER, A2.KRONE, A2.FAELLT = 7, 4.9, 0.75
-- Sekunden, seit die Krone aufbricht, Runde und wie stark der Sog ist (0 … 1)
function A2.wasser(t: number): (number, number, number)
	local r = floor(t / A2.WASSER)
	local s = t - r * A2.WASSER
	return s - A2.KRONE, r, weich((s - 2.7) / 1.4) * (1 - weich((s - 4.4) / 0.4))
end
-- Schattenrauch: Das Auge sieht sich um, wird müde und fällt zu, alles wird dunkel; dann reißt es auf
A2.SCHATTEN, A2.WACH = 8, 5
-- Sekunden, seit das Auge aufreißt, Runde, wie weit das Lid zu ist (0 … 1) und wie dunkel es ist (0 … 1)
function A2.schatten(t: number): (number, number, number, number)
	local r = floor(t / A2.SCHATTEN)
	local s = t - r * A2.SCHATTEN
	local x = s - A2.WACH
	local still = if x < 0 then weich((s - 3) / 1.3) else max(0, 1 - x * 8)
	if x >= 0 then return x, r, max(0, 1 - x / 0.09), still end
	local blinzelt = max(0, 1 - abs(s - 1.35) / 0.13) -- einmal kurz zu
	local zuckt = 0.16 * max(max(0, 1 - abs(s - 4.45) / 0.09), 1.6 * max(0, 1 - abs(s - 4.78) / 0.08)) -- im Schlaf zuckt es
	return x, r, max(min(1, 1.2 * blinzelt), weich((s - 3) / 1.1) - zuckt), still
end
BODEN["Schweißfunken"] = function(w: Bauer): (number) -> ()
	local gelb, orange = w.f[1], w.f[2]
	-- Stahlplatte mit kalter Schweißnaht: lauter Schuppen hintereinander, blau und strohgelb angelaufen
	local setzen: { (number, number) -> () } = {}
	local platte = w.siegel({ breit = 6, f = orange, h = 1.4, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, C(26, 28, 36), orange, 0.62)
		for i = 0, 7 do
			local x0, y0 = ort(i / 8 * ZWEI, 0.42)
			local x1, y1 = ort(i / 8 * ZWEI, 0.9)
			st.linie(x0, y0, x1, y1, 0.008, C(120, 132, 156))
			local x, y = ort((i + 0.5) / 8 * ZWEI, 0.82)
			st.punkt(x, y, 0.036, C(96, 104, 124))
			st.punkt(x - 0.008, y + 0.008, 0.018, C(214, 224, 244))
		end
		st.reif(0.42, 0.01, C(120, 132, 156))
		setzen[1] = st.lichtwelle(0.95, orange, 0.6)
		st.reif(0.64, 0.075, C(52, 44, 58), 0.1)
		local n = if st.grob then 24 else 54
		for i = 0, n - 1 do
			local x, y = ort(i / n * ZWEI, 0.64)
			st.punkt(x, y, 0.034, misch(C(104, 112, 142), C(176, 134, 96), 0.5 + 0.5 * sin(i * 0.7)))
			if not st.grob then st.reif(0.03, 0.007, C(196, 206, 226), 0.35, x, y) end
		end
		lichtreif(st, 0.955, 0.009, orange, gelb)
		setzen[2] = st.laufring(0.075, C(232, 58, 8)) -- die ganze Naht glüht nach
		setzen[3] = st.laufring(0.05, C(255, 226, 140))
	end })
	-- Spur hinter dem Brenner: vorn weiß, dann gelb, orange, dunkelrot – so kühlt Stahl ab
	local spur = w.siegel({ breit = 6, f = orange, h = 2, fein = 60, rang = 2, gerade = true, malen = function(st: Stift)
		local n = if st.grob then 6 else 15
		local TON = { C(255, 250, 226), C(255, 214, 110), C(255, 138, 30), C(214, 52, 8), C(104, 18, 8), C(60, 24, 28) }
		for i = n - 1, 0, -1 do
			local u = i / (n - 1) * (#TON - 1)
			local z = min(floor(u), #TON - 2)
			local l = 2.7 / n
			st.segment(0, 0, 0.64, 0.082 - 0.032 * i / n, misch(TON[z + 1], TON[z + 2], u - z), -(i + 1) * l - 0.02, -i * l)
		end
		st.punkt(0.64, 0, 0.062, C(255, 252, 240))
	end })
	w.stapel(platte, 1)
	w.stapel(spur, 2)
	local puls = lagen(w, {}, 6, orange)
	w.immer(function(t)
		local x, r, a, glut = A2.schweiss(t)
		local knall = A2.schlag(x, 0.7)
		-- der Drehtisch ruckt beim Durchbrennen und rückt danach ein Achtel weiter
		local ruck = if x > 0 then 0.09 * math.exp(-x * 5) * sin(x * 30) else 0
		w.leg(platte, CF(0, HOEHE, 0) * W(0, (r + A2.auf(x - 0.75, 9, 6)) * PI / 4 + ruck, 0))
		w.hell(platte, 0.8 + 0.05 * sin(t * 2.1) + 0.16 * glut + 0.9 * knall)
		w.leg(spur, CF(0, HOEHE + 0.035, 0) * W(0, -a, 0))
		w.hell(spur, if x > 0.06 then 0 else glut * (0.92 + 0.08 * sin(t * 41)))
		if setzen[1] then A2.lauf(setzen[1], x, 0.8, 0.1, 1, 0.15) end
		if setzen[2] then setzen[2](0.603, if x <= 0 or x > 1.35 then 1 else weich(x / 1.35)) end
		if setzen[3] then setzen[3](0.615, if x <= 0 or x > 0.7 then 1 else (x / 0.7) ^ 1.5) end
		if x > 0 and x < 0.1 then puls(1) end
	end)
	return puls
end
BODEN["Giftnebel"] = function(w: Bauer): (number) -> ()
	local grell = w.f[1]
	local setzen: { (number, number) -> () } = {}
	-- Lache mit gezacktem Rand und Blasen: Sie schwappt für sich
	local lache = w.siegel({ breit = 6.6, f = grell, h = 1.35, fein = 60, rang = 2, malen = function(st: Stift)
		st.scheibe(0.96, { C(30, 110, 36), C(12, 66, 26), C(6, 40, 18), C(6, 40, 18), C(40, 130, 40), grell }, { 0.12, 0.1, 0.1, 0.12, 0.25, 1 })
		setzen[1] = st.lichtwelle(0.9, C(150, 255, 80), 0.6)
		st.kurve(48, function(t: number): (number, number)
			local r = 0.9 + 0.035 * sin(t * 7) + 0.02 * sin(t * 11 + 2)
			return cos(t) * r, sin(t) * r
		end, 0.022, grell)
		for i = 1, 12 do
			local x, y = ort(zuf(i, 1) * ZWEI, 0.62 + 0.2 * zuf(i, 2))
			local r = 0.02 + 0.034 * zuf(i, 3)
			st.reif(r, 0.008, C(206, 255, 150), 0.1, x, y)
			st.punkt(x - r * 0.35, y + r * 0.35, r * 0.25, WEISS)
		end
	end })
	-- darauf schwimmt das Warnzeichen aus drei Sicheln, um das die Lache zäh herumfließt
	local zeichen = w.siegel({ breit = 6.6, f = grell, h = 1.35, fein = 60, rang = 2, malen = function(st: Stift)
		st.kurve(48, function(t: number): (number, number)
			local r = 0.84 + 0.035 * sin(t * 6 + 1) + 0.02 * sin(t * 11 + 2)
			return cos(t) * r, sin(t) * r
		end, 0.01, C(210, 255, 160))
		st.kurve(36, function(t: number): (number, number)
			local r = 0.7 + 0.03 * sin(t * 5) + 0.016 * sin(t * 9 + 1)
			return cos(t) * r, sin(t) * r
		end, 0.007, C(70, 180, 60))
		for i = 0, 2 do
			local a = PI / 2 + i / 3 * ZWEI
			local x, y = ort(a, 0.32)
			st.segment(x, y, 0.25, 0.075, C(18, 74, 30), a + 0.62, a + ZWEI - 0.62)
			st.segment(x, y, 0.25, 0.034, C(206, 255, 130), a + 0.68, a + ZWEI - 0.68)
		end
		st.reif(0.17, 0.028, grell)
		st.punkt(0, 0, 0.05, C(206, 255, 130))
		setzen[2] = st.laufring(0.022, C(224, 255, 150))
	end })
	w.stapel(lache, 1)
	w.stapel(zeichen, 2)
	local puls = lagen(w, {}, 6.6, grell)
	w.immer(function(t)
		local x, r, gr = A2.gift(t)
		local knall = A2.schlag(x, 1)
		-- die Blase drückt die Lache weg; platzt sie, schwappt alles hin und her
		local da = A2.blase(r) * 0.077 * (if x < 0 then -gr else -A2.feder(x, 9, 2.4))
		local bebt = 0.03 * max(0, gr - 0.75) * 4
		w.leg(lache, CF(da.X + bebt * sin(t * 57), HOEHE, da.Z + bebt * sin(t * 49)) * W(0, t * 0.09 + 0.07 * sin(t * 0.8), 0))
		w.hell(lache, 0.88 + 0.1 * sin(t * 1.7) + 0.2 * gr + 0.8 * knall)
		w.leg(zeichen, CF(da.X * -0.6, HOEHE + 0.035, da.Z * -0.6) * W(0, -t * 0.1 - (r + A2.auf(x, 6, 2.6)) * ZWEI / 3, 0))
		w.hell(zeichen, 0.82 + 0.1 * sin(t * 2.3) + 0.35 * gr * (0.5 + 0.5 * sin(t * 5 + gr * 22)) + knall)
		if setzen[1] then A2.lauf(setzen[1], x, 1.1, 0.2, 1, 0.05) end
		if setzen[2] then A2.lauf(setzen[2], x - 0.1, 0.9, 0.2, 0.9, 0.05) end
		if x > 0 and x < 0.1 then puls(1) end
	end)
	return puls
end
BODEN["Notenwirbel"] = function(w: Bauer): (number) -> ()
	local pink, blau = w.f[1], w.f[2]
	local setzen: { (number, number) -> () } = {}
	-- Schallplatte: feine Rillen, außen ein Kreis aus Notenlinien mit Noten
	local platte = w.siegel({ breit = 6.6, f = pink, h = 1.4, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, C(20, 8, 40), pink, 0.74)
		for i = 0, 4 do st.reif(0.72 + 0.045 * i, 0.006, misch(pink, WEISS, 0.35), 0.1) end
		local n = if st.grob then 8 else 16
		for i = 0, n - 1 do
			local a = i / n * ZWEI
			-- Kopf auf einer Notenlinie, Hals nach außen, jede dritte mit Fähnchen, jede vierte mit der nächsten verbunden
			local r, f = 0.72 + 0.045 * (1 + floor(zuf(i, 1) * 3)), if i % 2 == 0 then blau else WEISS
			local x, y = ort(a, r)
			st.punkt(x, y, 0.026, f)
			local hx, hy = ort(a + 0.03, r)
			local ox, oy = ort(a + 0.03, r + 0.13)
			local zug: { { number } } = { { hx, hy }, { ox, oy } }
			if i % 4 == 0 and not st.grob then
				local bx, by = ort(a + 0.17, r + 0.13)
				local ux, uy = ort(a + 0.17, r + 0.01)
				table.insert(zug, { bx, by })
				table.insert(zug, { ux, uy })
				local kx, ky = ort(a + 0.14, r + 0.01)
				st.punkt(kx, ky, 0.026, f)
			elseif i % 3 == 0 then
				local bx, by = ort(a + 0.1, r + 0.07)
				table.insert(zug, { bx, by })
			end
			st.weg(zug, 0.013, f)
		end
		for i = 0, if st.grob then 2 else 7 do st.reif(0.3 + 0.045 * i, 0.004, misch(blau, pink, i / 7), 0.45) end
		setzen[1] = st.lichtwelle(0.95, misch(pink, WEISS, 0.2), 0.45)
		st.scheibe(0.24, { WEISS, pink, blau }, { 0, 0, 0.1 })
		for i = 0, if st.grob then -1 else 2 do st.bogen(0.13 + 0.03 * i, 0.012, C(60, 20, 90), pink, 0.3, i * 120) end -- Aufdruck: daran sieht man, wie schnell sie sich dreht
		st.punkt(0, 0, 0.04, C(20, 8, 40))
		lichtreif(st, 0.955, 0.007, blau, WEISS)
	end })
	-- das Licht spiegelt sich in den Rillen und bleibt stehen
	local glanz = w.siegel({ breit = 6.6, f = blau, h = 1.3, rang = 3, malen = function(st: Stift)
		for i = 0, 1 do
			for r = 0, 3 do st.bogen(0.32 + 0.09 * r, 0.014, WEISS, blau, 0.12, i * 180 + r * 4) end
		end
		setzen[2] = st.laufring(0.02, WEISS)
	end })
	-- Tonarm: Lager am Rand, gebogenes Rohr, Kopf mit Nadel. Er wandert zur Mitte und setzt zum Einsatz neu an
	local PX, PY = 0.86, -0.62
	local arm = w.siegel({ breit = 6.6, f = WEISS, h = 1.2, fein = 60, rang = 2, gerade = true, malen = function(st: Stift)
		local rohr = { { PX + 0.05, PY - 0.13 }, { PX, PY }, { 0.79, -0.2 }, { 0.72, 0.08 }, { 0.57, 0.27 } }
		st.weg(rohr, 0.044, C(40, 24, 70))
		st.weg(rohr, 0.022, C(214, 224, 246))
		st.punkt(PX, PY, 0.095, C(46, 30, 78), 0, C(214, 224, 246), 0.012)
		st.punkt(PX, PY, 0.042, pink)
		st.linie(0.6, 0.235, 0.53, 0.325, 0.07, C(40, 24, 70))
		st.linie(0.6, 0.235, 0.53, 0.325, 0.046, blau)
		st.punkt(0.535, 0.32, 0.018, WEISS)
	end })
	for i, k in { platte or false, glanz or false, arm or false } :: { any } do
		if k then w.stapel(k, i) end
	end
	local puls = lagen(w, {}, 6.6, pink)
	w.immer(function(t)
		local x, _, dreh, laut = A2.noten(t)
		local s = x + A2.EINS
		local u = t * 2 % 1
		local schlag = max(0, 1 - u * 2.4) ^ 2 * min(1, laut)
		local knall = A2.schlag(x, 1.2)
		w.leg(platte, CF(0, HOEHE, 0) * W(0, dreh, 0))
		w.hell(platte, 0.8 + 0.16 * schlag + 0.8 * knall)
		w.leg(glanz, CF(0, HOEHE + 0.035, 0) * W(0, 0.05 * sin(t * 1.3) + 0.12 * schlag, 0))
		w.hell(glanz, 0.75 + 0.5 * schlag + 0.7 * knall)
		-- die Nadel kratzt mit der Platte vor und zurück und springt am Ende heraus
		local kratzt = if x < 0 and s > 5.3 then 0.05 * sin((s - 5.3) * 26) else 0
		local weit = 0.36 * clamp(s / 5.4, 0, 1) * (if x > 0 then 1 - weich(x / 0.45) else 1) - (if x > 0 then 0.1 * sin(PI * min(1, x / 0.9)) else 0) + 0.006 * sin(t * 5.6)
		w.leg(arm, CF(PX * 3.3, HOEHE + 0.07, -PY * 3.3) * W(0, weit + kratzt, 0) * CF(-PX * 3.3, 0, PY * 3.3))
		w.hell(arm, 1 + 0.4 * knall)
		if setzen[1] then A2.lauf(setzen[1], x, 0.9, 0.15, 1, 0.1) end
		if setzen[2] then
			-- auf jeder Eins läuft ein Ring über die Rillen
			local y = if x > 0 then x % 2 else s % 2
			A2.lauf(setzen[2], if s < 5.3 or x > 0 then y else 9, 0.6, 0.25, 0.69, if x > 0 then 0 else 0.45)
		end
		if x > 0 and x < 0.1 then puls(1) end
	end)
	return puls
end

-- ---------- selten ----------
BODEN["Feuerkreis"] = function(w: Bauer): (number) -> ()
	local hell, orange, rot = C(255, 222, 130), w.f[1], w.f[2]
	local setzen: { (number, number) -> () } = {}
	-- außen rote Zungen, darin gelbe: zwei Lagen, die gegeneinander lecken
	local rad = w.siegel({ breit = 7, f = orange, h = 1.4, fein = 60, rang = 1, malen = function(st: Stift)
		st.scheibe(1, { C(255, 150, 40), C(190, 44, 6), C(54, 6, 4), C(34, 3, 2), C(110, 16, 6), rot }, { 0.1, 0.08, 0.08, 0.1, 0.3, 1 })
		setzen[1] = st.lichtwelle(0.98, C(255, 120, 24), 0.5)
		for i = 0, 15 do
			zunge(st, i / 16 * ZWEI, 0.56, if i % 2 == 0 then 0.97 else 0.83, 0.17, 0.36, C(255, 112, 16), C(206, 26, 6), C(255, 160, 60))
		end
	end })
	local kern = w.siegel({ breit = 7, f = orange, h = 1.5, fein = 60, rang = 2, malen = function(st: Stift)
		for i = 0, if st.grob then -1 else 15 do
			local weit = if i % 2 == 0 then 0.97 else 0.83
			zunge(st, i / 16 * ZWEI + 0.01, 0.56, 0.56 + (weit - 0.56) * 0.62, 0.1, 0.22, C(255, 236, 160), C(255, 176, 50))
		end
		lichtreif(st, 0.56, 0.012, orange, hell)
		flechtwerk(st, 0.47, 0.045, 12, 3, 0.008, orange, hell)
		sternzug(st, 8, 3, 0.4, 0.01, hell)
		setzen[2] = st.laufring(0.03, C(255, 244, 200))
	end })
	w.stapel(rad, 1)
	w.stapel(kern, 2)
	local puls = lagen(w, {}, 7, misch(orange, rot, 0.45))
	w.immer(function(t)
		local x, r = A2.feuer(t)
		local s = x + A2.PRALL
		-- Schwungrad: wird immer schneller, der Ringschluss wirft es herum, dann läuft es aus
		local eng = weich((x + 1.8) / 1.8)
		local y = x - A2.RINGS
		local schwung = 2.2 * clamp((s - 2) / 2.75, 0, 1) ^ 2 + (if y > 0 then 1.6 * (1 - (1 - min(1, y / 1.2)) ^ 2) else 0)
		local knall, prall = A2.schlag(y, 1.1), A2.schlag(x, 0.35)
		local leckt = 0.05 * sin(t * 6.1) * sin(t * 3.7)
		w.leg(rad, CF(0, HOEHE, 0) * W(0, t * 0.35 + r * 3.8 + schwung, 0))
		w.hell(rad, 0.8 + 0.08 * sin(t * 7.3) * sin(t * 4.1) - 0.12 * eng * (if y < 0 then 1 else 0) + 0.3 * prall + 0.95 * knall)
		w.leg(kern, CF(0, HOEHE + 0.035, 0) * W(0, t * 0.35 + r * 3.8 + schwung + leckt + 0.1 * A2.puff(y) * sin(y * 20), 0))
		w.hell(kern, 0.86 + 0.12 * sin(t * 9.1) * sin(t * 5.3) + 0.25 * eng * (if x < 0 then 0.5 + 0.5 * sin(t * 19) else 0) + 0.5 * prall + 0.8 * knall)
		if setzen[1] then A2.lauf(setzen[1], y, 0.8, 0.2, 1, 0) end
		if setzen[2] then A2.lauf(setzen[2], y, 0.5, 0.2, 0.93, 0) end
		if y > 0 and y < 0.1 then puls(1) end
	end)
	return puls
end
BODEN["Frostkristalle"] = function(w: Bauer): (number) -> ()
	local eis, blau = w.f[1], w.f[2]
	local setzen: { (number, number) -> () } = {}
	-- unten der gefrorene See mit dem Schneestern in der Mitte
	local see = w.siegel({ breit = 7, f = eis, h = 1.2, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(8, 34, 86), blau, 0.7)
		setzen[1] = st.lichtwelle(0.97, C(150, 220, 255), 0.55)
		for i = 0, 11 do -- kleine Splitter zwischen den Zacken
			local kx0, ky0 = ort((i + 0.5) / 12 * ZWEI, 0.56)
			local kx1, ky1 = ort((i + 0.5) / 12 * ZWEI, 0.92)
			lanze(st, kx0, ky0, kx1, ky1, 0.03, C(190, 234, 255), C(50, 116, 224))
		end
		st.punkt(0, 0, 0.345, C(12, 44, 104))
		eisstern(st, 0.33, 0.011, WEISS, eis, PI / 6)
		lichtreif(st, 0.35, 0.008, blau, WEISS)
		lichtreif(st, 0.96, 0.007, blau, eis)
	end })
	-- darüber zwölf geschliffene Zacken: Beim Aufschlag brechen sie los und rasten eine Stelle weiter wieder ein
	local zacken0 = w.siegel({ breit = 7, f = eis, h = 1.2, fein = 60, rang = 1, malen = function(st: Stift)
		for i = 0, 11 do
			local a = i / 12 * ZWEI
			zacke(st, a, 0.36, if i % 2 == 0 then 0.94 else 0.78, 0.085, C(206, 242, 255), C(66, 142, 236), 0, 0.08)
			if not st.grob then
				local x0, y0 = ort(a, 0.36)
				local x1, y1 = ort(a, if i % 2 == 0 then 0.93 else 0.77)
				st.linie(x0, y0, x1, y1, 0.007, WEISS)
			end
		end
	end })
	-- Risse im Eis: Sie leuchten nur auf, wenn es kracht
	local risse = w.siegel({ breit = 7, f = eis, h = 2, fein = 60, rang = 2, malen = function(st: Stift)
		for i = 0, if st.grob then 3 else 7 do
			local a = (i + 0.6 * zuf(i, 61)) / 8 * ZWEI
			local zug: { { number } } = {}
			for j = 0, 6 do
				local x, y = ort(a + (zuf(i * 9 + j, 62) - 0.5) * 0.36, 0.3 + 0.66 * j / 6)
				table.insert(zug, { x, y })
				if j == 3 or j == 5 then -- Nebenriss und denselben Weg zurück: So bleibt es eine Linie
					local x1, y1 = ort(a + (if zuf(i + j, 63) > 0.5 then 0.34 else -0.34), 0.4 + 0.66 * j / 6)
					table.insert(zug, { x1, y1 })
					table.insert(zug, { x, y })
				end
			end
			st.weg(zug, 0.02, C(90, 180, 255))
			st.weg(zug, 0.008, WEISS)
		end
		setzen[2] = st.laufring(0.02, WEISS)
	end })
	w.stapel(see, 1)
	w.stapel(zacken0, 2)
	w.stapel(risse, 3)
	local puls = lagen(w, {}, 7, eis)
	w.immer(function(t)
		local x, r, kalt = A2.frost(t)
		local knall = A2.schlag(x, 1.3)
		local bebt = if x < 0 then 0.012 * weich((x + 0.9) / 0.7) * sin(t * 63) else 0
		w.leg(see, CF(0, HOEHE, 0) * W(0, t * 0.05, 0))
		w.hell(see, 0.84 + 0.1 * sin(t * 1.3) - 0.3 * kalt * (if x < 0 then 1 else 0) + 0.85 * knall)
		w.leg(zacken0, CF(0, HOEHE + 0.035, 0) * W(0, t * 0.05 + (r + A2.auf(x, 8, 3.4)) * ZWEI / 12 + bebt, 0))
		-- ein Funkeln wandert über das Eis
		w.hell(zacken0, 0.82 + 0.08 * sin(t * 2.3) + 0.12 * max(0, sin(t * 1.1)) ^ 8 - 0.1 * kalt * (if x < 0 then 1 else 0) + 0.7 * knall)
		w.leg(risse, CF(0, HOEHE + 0.07, 0) * W(0, r * 2.1, 0))
		-- vor dem Aufschlag knackt es schon
		w.hell(risse, if x > 1.25 then 0 elseif x > 0 then 1.7 * (1 - x / 2) ^ 1.5 else 0.75 * weich((x + 0.8) / 0.5) * (if sin(t * 37) > 0.2 then 1 else 0.35))
		if setzen[1] then A2.lauf(setzen[1], x, 0.9, 0.2, 1, 0.05) end
		if setzen[2] then A2.lauf(setzen[2], x, 0.6, 0.3, 0.95, 0) end
		if x > 0 and x < 0.1 then puls(1) end
	end)
	return puls
end
BODEN["Funkenblitz"] = function(w: Bauer): (number) -> ()
	local blau, hell = w.f[1], w.f[2]
	local STARK = C(40, 110, 255)
	local setzen: { (number, number) -> () } = {}
	local ring = w.siegel({ breit = 6.4, f = blau, h = 1.5, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(6, 18, 60), blau, 0.6)
		setzen[1] = st.lichtwelle(0.95, C(70, 150, 255), 0.5)
		lichtreif(st, 0.955, 0.009, blau, hell)
		for i = 0, 7 do zackenblitz(st, i / 8 * ZWEI, 0.79, 0.105, hell, blau) end
		lichtreif(st, 0.64, 0.007, blau, hell)
		striche(st, 48, 0.9, 0.925, 0.007, hell, 6, 0.87)
	end })
	-- Ladung: zwei Lichter jagen zwischen den Ringen herum, immer schneller
	local ladung = w.siegel({ breit = 6.4, f = blau, h = 2, fein = 60, rang = 2, gerade = true, malen = function(st: Stift)
		for k = 0, 1 do
			for j = if st.grob then 1 else 4, 0, -1 do
				st.segment(0, 0, 0.6, 0.026 - 0.004 * j, misch(WEISS, C(14, 50, 150), j / 4), k * PI + 0.2 * j, k * PI + 0.2 * (j + 1) + 0.02)
			end
		end
		setzen[2] = st.laufring(0.026, WEISS)
	end })
	local figuren = {}
	for z = 1, 2 do
		figuren[z] = w.siegel({ breit = 4.6, f = blau, h = 1.8, fein = 60, rang = 1 + z, malen = function(st: Stift) entladung(st, 6, z * 23, 0.08, 0.92, 0.018, WEISS, STARK) end })
	end
	w.stapel(ring, 1)
	w.stapel(ladung, 1.5)
	for z, k in figuren do w.stapel(k, 1 + z) end
	local puls = lagen(w, {}, 6.4, blau)
	w.immer(function(t)
		local x, r, lad = A2.funke(t)
		local s = x + A2.SCHLUG
		-- welche Entladung zuletzt kam: Sie zeichnet sich am Boden ab
		local seit, nr = 9, 0
		for i, ab in A2.ZUCKT do if s >= ab then seit, nr = s - ab, i end end
		if x >= 0 then seit, nr = x, 0 end
		if x >= 0.75 then seit, nr = x - 0.75, 10 end
		local gross = x >= 0 and x < 0.75
		local knall = A2.schlag(x, 1)
		local dunkel = if x < 0 then weich((x + 0.2) / 0.06) else 0
		w.leg(ring, CF(0, HOEHE, 0) * W(0, t * 0.25 + (r + 0.55 * lad * (if x < 0 then 1 else 0) + (if x < 0 then 0 else 0.55 + 0.45 * (1 - (1 - min(1, x / 1.2)) ^ 2))) * ZWEI / 4, 0))
		w.hell(ring, 0.84 + 0.05 * sin(t * 23) * sin(t * 7) + 0.25 * lad - 0.55 * dunkel + 0.3 * nachglut(seit) + 0.75 * knall)
		w.leg(ladung, CF(0, HOEHE + 0.03, 0) * W(0, t * 1.5 + (r + 1.2 * lad + (if x < 0 then 0 else 3)) * ZWEI, 0))
		w.hell(ladung, if x < 0 then (0.35 + 0.9 * lad) * (1 - dunkel) else 0.35 * weich((x - 0.8) / 0.5) + knall)
		for z, k in figuren do
			w.leg(k, CF(0, HOEHE + 0.05 + 0.01 * z, 0) * W(0, zuf(r * 11 + nr, 5 + z) * ZWEI, 0))
			local da = if gross then max(nachglut(seit), A2.schlag(x - 0.04 * z, 0.75)) * 1.35 elseif nr % 2 + 1 == z then nachglut(seit) * 0.95 else 0
			w.hell(k, if da < 0.42 then 0 else da) -- noch matter sähen die Linien grau aus
		end
		if setzen[1] then A2.lauf(setzen[1], x, 0.55, 0.2, 1, 0) end
		if setzen[2] then A2.lauf(setzen[2], x, 0.4, 0.1, 0.93, 0) end
		if x > 0 and x < 0.1 then puls(1) end
	end)
	return puls
end
BODEN["Magnetringe"] = function(w: Bauer): (number) -> ()
	local rot, blau, silber = w.f[1], w.f[2], w.f[3]
	local setzen: { (number, number) -> () } = {}
	-- außen herum stehen Spulen, abwechselnd rot und blau: Sie rücken ruckweise weiter wie ein Schrittmotor
	local spulen = w.siegel({ breit = 6.6, f = silber, h = 1.4, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(14, 14, 32), C(150, 130, 220), 0.7)
		setzen[1] = st.lichtwelle(0.95, C(170, 150, 255), 0.5)
		local n = if st.grob then 6 else 12
		for i = 0, n - 1 do
			local a, f, l = i / n * ZWEI, if i % 2 == 0 then rot else blau, ZWEI / n
			st.segment(0, 0, 0.83, 0.1, misch(f, SCHWARZ, 0.45), a + 0.05, a + l - 0.05)
			st.segment(0, 0, 0.885, 0.014, misch(f, WEISS, 0.4), a + 0.05, a + l - 0.05)
			st.segment(0, 0, 0.775, 0.01, f, a + 0.05, a + l - 0.05)
			for j = 1, if st.grob then 0 else 6 do -- Wicklung
				local b = a + 0.05 + (l - 0.1) * j / 7
				local x0, y0 = ort(b - 0.012, 0.785)
				local x1, y1 = ort(b + 0.012, 0.875)
				st.linie(x0, y0, x1, y1, 0.012, misch(f, WEISS, 0.15))
			end
		end
		lichtreif(st, 0.955, 0.009, silber, WEISS)
		setzen[2] = st.laufring(0.022, WEISS)
	end })
	-- Feldlinien laufen im Bogen von Pol zu Pol: Der Magnet sucht wie eine Kompassnadel
	local nadel = w.siegel({ breit = 6.6, f = silber, h = 1.4, fein = 60, rang = 2, malen = function(st: Stift)
		local d = 0.33
		for seite = -1, 1, 2 do
			for i, h in { 0.1, 0.22, 0.36, 0.52, 0.7 } do
				if st.grob and i % 2 == 0 then continue end
				local my, r = (h * h - d * d) / (2 * h), (h * h + d * d) / (2 * h)
				local a = math.atan2(-my, d)
				if seite > 0 then
					st.segment(0, my, r, 0.011, misch(blau, WEISS, 0.3), a, PI / 2)
					st.segment(0, my, r, 0.011, misch(rot, WEISS, 0.3), PI / 2, PI - a)
				else
					st.segment(0, -my, r, 0.011, misch(rot, WEISS, 0.3), PI + a, PI * 1.5)
					st.segment(0, -my, r, 0.011, misch(blau, WEISS, 0.3), PI * 1.5, ZWEI - a)
				end
				if not st.grob then st.dreieck(-0.028, seite * h - 0.026, -0.028, seite * h + 0.026, 0.034, seite * h, WEISS) end
			end
		end
		for _, x in { { -1, rot }, { 1, blau } } :: { { any } } do
			local s, f = x[1], x[2]
			st.punkt(s * d, 0, 0.125, misch(f, SCHWARZ, 0.4))
			st.reif(0.125, 0.018, misch(f, WEISS, 0.2), 0, s * d, 0)
			st.linie(s * d - 0.062, 0, s * d + 0.062, 0, 0.026, WEISS)
			if s < 0 then st.linie(s * d, -0.062, s * d, 0.062, 0.026, WEISS) end
		end
	end })
	w.stapel(spulen, 1)
	w.stapel(nadel, 2)
	local puls = lagen(w, {}, 6.6, C(150, 130, 220))
	w.immer(function(t)
		local x, y, r, zug = A2.magnet(t)
		local s = x + A2.KLACK
		local klack, knall = A2.schlag(x, 0.4), A2.schlag(y, 1.1)
		local schritt, tick = 0, 0
		for _, ab in A2.RUCKT do
			if s < ab then break end
			schritt += A2.auf(s - ab, 26, 14)
			tick = max(tick, A2.schlag(s - ab, 0.3))
		end
		local ran = max(0, zug)
		w.leg(spulen, CF(0, HOEHE, 0) * W(0, (r * #A2.RUCKT + schritt) * PI / 6, 0))
		w.hell(spulen, 0.8 + 0.22 * tick + 0.25 * (if y < 0 and x > 0 then 0.5 + 0.5 * sin(t * 38) else 0) + 0.5 * klack + 0.8 * knall)
		-- pendelt suchend, zittert, wenn die Ringe ziehen, und wirft sich beim Abstoßen herum: Die Pole tauschen
		local sucht = 0.42 * sin(t * 1.1) + 0.2 * sin(t * 2.7 + 1)
		w.leg(nadel, CF(0, HOEHE + 0.035, 0) * W(0, t * 0.12 + sucht * (1 - ran) + 0.03 * ran * sin(t * 59) + (r + A2.auf(y, 6.5, 2.2)) * PI, 0))
		w.hell(nadel, 0.82 + 0.1 * sin(t * 2.6) + 0.3 * ran + 0.6 * klack + 0.7 * knall)
		if setzen[1] then A2.lauf(setzen[1], y, 0.8, 0.2, 1, 0.05) end
		if setzen[2] then
			if y > 0 then A2.lauf(setzen[2], y, 0.5, 0.2, 0.93, 0) else setzen[2](0.2 + 0.72 * (1 - (1 - clamp(-x / 0.45, 0, 1)) ^ 2), if x < 0 and x > -0.45 then 0.15 - x else 1) end
		end
		if y > 0 and y < 0.1 then puls(1) end
	end)
	return puls
end
BODEN["Wasserspirale"] = function(w: Bauer): (number) -> ()
	local blau, hell = w.f[1], w.f[2]
	local tief = C(8, 50, 140)
	local setzen: { (number, number) -> () } = {}
	-- unten die Tiefe mit breiten Wirbeln, darüber Lichtlinien und Schaum: Beide drehen verschieden schnell
	local strudel = w.siegel({ breit = 7, f = blau, h = 1.2, fein = 60, rang = 1, malen = function(st: Stift)
		st.scheibe(0.99, { C(2, 10, 50), C(3, 26, 98), C(6, 52, 150), C(16, 96, 206), blau }, { 0.05, 0.06, 0.08, 0.16, 1 })
		for i = 0, 8 do spirale(st, i / 9 * ZWEI, 0.12, 0.92, 2.7, 0.05, misch(tief, blau, 0.35)) end
		setzen[1] = st.lichtwelle(0.95, C(90, 190, 255), 0.55)
	end })
	local licht = w.siegel({ breit = 7, f = blau, h = 1.2, fein = 60, rang = 1, malen = function(st: Stift)
		for i = 0, 8 do
			spirale(st, i / 9 * ZWEI + 0.1, 0.14, 0.9, 2.7, 0.016, blau)
			if not st.grob then spirale(st, i / 9 * ZWEI + 0.15, 0.2, 0.88, 2.5, 0.007, WEISS) end
		end
		for j = 0, 1 do
			st.kurve(54, function(t: number): (number, number)
				local r = 0.93 + 0.022 * sin(t * 18 + j * PI)
				return cos(t) * r, sin(t) * r
			end, 0.009, if j == 0 then WEISS else hell)
		end
	end })
	local gischt = w.siegel({ breit = 7, f = hell, h = 1.4, rang = 2, malen = function(st: Stift)
		for i = 1, if st.grob then 10 else 26 do
			local x, y = ort(zuf(i, 1) * ZWEI, 0.4 + 0.5 * zuf(i, 2))
			st.reif(0.012 + 0.02 * zuf(i, 3), 0.007, WEISS, 0.15, x, y)
		end
		-- erst zieht ein Ring nach innen, dann laufen die Aufschläge nach außen
		for i = 2, 4 do setzen[i] = st.laufring(if i == 2 then 0.014 else 0.022 - 0.003 * i, WEISS) end
	end })
	w.stapel(strudel, 1)
	w.stapel(licht, 2)
	w.stapel(gischt, 3)
	local puls = lagen(w, {}, 7, blau)
	w.immer(function(t)
		local x, r, sog = A2.wasser(t)
		local s = x + A2.KRONE
		local y = x - A2.FAELLT
		local platscht = A2.schlag(y, 1)
		-- der Sog reißt den Strudel herum, danach läuft er langsam aus
		local reisst = r + weich((s - 2.5) / 3.9)
		w.leg(strudel, CF(0.05 * sin(t * 1.1), HOEHE, 0.05 * cos(t * 0.8)) * W(0, t * 0.6 + reisst * 3.2, 0))
		w.hell(strudel, 0.9 + 0.08 * sin(t * 1.6) - 0.22 * sog + 0.75 * platscht)
		w.leg(licht, CF(0, HOEHE + 0.035, 0) * W(0, t * 0.75 + reisst * 5 + 0.05 * sin(t * 2.2), 0))
		w.hell(licht, 0.85 + 0.12 * sin(t * 2.6 + 1) + 0.35 * sog + 0.8 * platscht + 0.3 * A2.schlag(s - 4.45, 0.5))
		w.leg(gischt, CF(0, HOEHE + 0.07, 0) * W(0, t * 0.95 + reisst * 6.5, 0))
		w.hell(gischt, 0.8 + 0.3 * sog + 0.7 * platscht)
		if setzen[1] then A2.lauf(setzen[1], y, 0.9, 0.2, 1, 0.05) end
		if setzen[2] then
			local u = (s - 3) % 0.5 / 0.5
			setzen[2](0.9 - 0.7 * u * u, if s > 3 and s < 4.5 then 0.2 + 0.8 * abs(2 * u - 1) else 1)
		end
		for i = 3, 4 do if setzen[i] then A2.lauf(setzen[i], y - 0.2 * (i - 3), 0.8, 0.15, 0.94, 0.05 + 0.2 * (i - 3)) end end
		if y > 0 and y < 0.1 then puls(1) end
	end)
	return puls
end
BODEN["Schattenrauch"] = function(w: Bauer): (number) -> ()
	local vio, grell = w.f[2], C(222, 170, 255)
	local NACHT = C(12, 4, 26)
	local setzen: { (number, number) -> () } = {}
	local hoehle = w.siegel({ breit = 7, f = vio, h = 1.35, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, NACHT, vio, 0.88)
		setzen[1] = st.lichtwelle(0.97, C(170, 70, 255), 0.55)
		lichtreif(st, 0.585, 0.009, vio, grell)
		-- der Augapfel; Iris und Lid liegen als eigene Lagen darüber
		st.blatt(-0.5, 0, 0.5, 0, C(60, 14, 110), C(150, 60, 236), 0, grell)
	end })
	-- Schattenklauen greifen nach außen
	local klauen = w.siegel({ breit = 7, f = vio, h = 1.35, fein = 60, rang = 2, malen = function(st: Stift)
		for i = 0, 11 do
			local a = i / 12 * ZWEI
			zacke(st, a, 0.6, if i % 2 == 0 then 0.98 else 0.84, 0.075, C(120, 40, 200), C(38, 10, 74), 0.24)
			local x0, y0 = ort(a, 0.6)
			local x1, y1 = ort(a + 0.24, if i % 2 == 0 then 0.96 else 0.83)
			st.linie(x0, y0, x1, y1, 0.008, grell)
		end
	end })
	local iris = w.siegel({ breit = 1.25, f = vio, h = 1.5, fein = 90, rang = 1, gerade = true, malen = function(st: Stift)
		st.punkt(0, 0, 0.92, C(214, 130, 255))
		st.scheibe(0.92, { C(255, 214, 255), C(214, 130, 255), C(140, 50, 220) }, { 0.2, 0.3, 0 })
		st.reif(0.9, 0.05, WEISS)
		for i = 0, 15 do
			local x0, y0 = ort(i / 16 * ZWEI, 0.4)
			local x1, y1 = ort(i / 16 * ZWEI, 0.86)
			st.linie(x0, y0, x1, y1, 0.03, C(110, 30, 190))
		end
		for d = -1, 1, 2 do st.dreieck(0, -0.86, d * 0.25, 0, 0, 0.86, NACHT) end -- Schlitz wie bei einer Katze
		if not st.grob then st.punkt(-0.34, 0.36, 0.13, WEISS) end
	end })
	-- das Lid gleitet von oben herunter; darunter liegt der Augapfel, darüber nichts
	local lid = w.siegel({ breit = 7, f = vio, h = 1.2, fein = 60, rang = 2, gerade = true, malen = function(st: Stift)
		st.blatt(-0.51, 0, 0.51, 0, C(30, 10, 56), C(48, 16, 86), 0, grell)
		for i = 1, if st.grob then 0 else 2 do -- Falten
			local l: { { number } } = {}
			for j = -5, 5 do table.insert(l, { j * 0.074, 0.035 + 0.07 * i - (0.11 - 0.02 * i) * (j / 5) ^ 2 * 1.2 - 0.02 }) end
			st.weg(l, 0.008, C(96, 44, 156))
		end
	end })
	for i, k in { hoehle or false, klauen or false, iris or false, lid or false } :: { any } do
		if k then w.stapel(k, i) end
	end
	local puls = lagen(w, {}, 7, vio)
	-- wohin es in Ruhe schaut: { ab Sekunde, zur Seite, auf und ab }. Der Blick springt und bleibt dann stehen
	local BLICK = { { 0, 0, 0 }, { 0.5, -0.5, 0.03 }, { 1.4, 0.55, -0.02 }, { 2.4, 0.1, 0 } }
	w.immer(function(t)
		local x, r, zu, still = A2.schatten(t)
		local s = x + A2.WACH
		local bx, by = 0.1, 0
		if x < 0 then
			bx, by = 0, 0
			for i = 2, #BLICK do
				local k = weich((s - BLICK[i][1]) / 0.11)
				bx += (BLICK[i][2] - bx) * k
				by += (BLICK[i][3] - by) * k
			end
		else
			bx *= max(0, 1 - x / 0.1)
			bx += 0.4 * A2.puff(x - 1) * sin(x * 7) -- sieht sich hastig um
		end
		local auf = A2.schlag(x, 1.5)
		local ruck = 0.4 * A2.puff(x) * cos(x * 16)
		local dreh = CF(0, HOEHE, 0) * W(0, 0.45 * sin(t * 0.37) + 0.12 * sin(t * 0.9) + 0.25 * ruck, 0)
		w.leg(hoehle, dreh * W(0, PI / 2, 0)) -- diese Lage ist noch eine Vierteldrehung versetzt gemalt
		w.hell(hoehle, 0.86 + 0.1 * sin(t * 2.1) * (1 - still) - 0.36 * still + 0.8 * auf)
		-- die Klauen ziehen sich zusammen, dann schlagen sie aus und kratzen nach
		w.leg(klauen, CF(0, HOEHE + 0.03, 0) * W(0, -t * 0.22 - r * 0.9 + 0.5 * still * (if x < 0 then 1 else 0) - (if x > 0 then -0.5 + 1.4 * A2.auf(x, 9, 3.5) else 0), 0))
		w.hell(klauen, 0.82 + 0.1 * sin(t * 1.7 + 1) - 0.4 * still + 0.95 * auf)
		w.leg(iris, dreh * CF(bx, 0.03, -by * 3.5))
		w.hell(iris, if zu > 0.93 then 0 else 1 + 0.07 * sin(t * 3.1) + 0.9 * auf)
		w.leg(lid, dreh * CF(0, 0.05, -1.47 * (1 - zu)))
		w.hell(lid, 0.9 + 0.4 * auf)
		if setzen[1] then A2.lauf(setzen[1], x, 0.9, 0.2, 1, 0) end
		if x > 0 and x < 0.1 then puls(1) end
	end)
	return puls
end
BAU["Schweißfunken"] = function(w: Bauer)
	local gelb, orange = w.f[1], w.f[2]
	local blau = C(170, 210, 255)
	if w.stufe < 2 then fleck(w, { gelb, orange }, 5.6, 0.36) end -- sonst macht das der Lichthof des Bodens
	BODEN["Schweißfunken"](w)
	schein(w, { orange, C(200, 60, 10) }, 5.4, 0.18)
	-- der Brenner: gleißender Lichtbogen, Funkenregen, Rauch. Er tippt am Körper an und zieht dann die Naht am Boden (BODEN) rundherum
	local ort = w.punkt(V(0, 3, -1.2))
	local bogen = w.quelle({ b = "funke", f = { WEISS, blau }, r = 16, l = { 0.05, 0.12 }, g = { 0.8, 1.6, 0.4 }, gs = 0.5, d = { 0, 0.1, 0.6 }, h = 2.6, dreh = 30, an = ort, fest = true, rang = 1 })
	local funken = w.quelle({ b = "schein", f = { C(255, 246, 214), gelb, orange, C(150, 30, 5) }, r = 90, l = { 0.35, 0.95 }, v = { 3, 9 }, g = { 0.17, 0.15, 0.1, 0 }, gs = 0.4, d = { 0, 0, 0.2, 1 }, h = 6, lang = { 2.2, 1.4, 0.4 }, streu = 60, auf = -17, bremse = 0.6, an = ort, rang = 1 })
	local stoss = w.quelle({ b = "schein", f = { WEISS, gelb, orange, C(170, 36, 6) }, r = 0, l = { 0.5, 1.15 }, v = { 7, 15 }, g = { 0.36, 0.3, 0.18, 0 }, gs = 0.4, d = { 0, 0, 0.1, 1 }, h = 7, lang = { 2.8, 1.2, 0.4 }, streu = 36, auf = -20, bremse = 0.5, an = ort, rang = 1 })
	local rauch = w.quelle({ b = "rauch", f = { C(150, 160, 180), C(80, 86, 100) }, r = 5, l = { 1, 1.8 }, v = { 0.8, 1.8 }, g = { 0.4, 1.1, 1.8 }, d = { 0.9, 0.75, 1 }, glut = 0.1, dreh = 40, an = ort, rang = 3 })
	-- glühende Tropfen liegen am Boden und verlöschen
	local tropfen = w.quelle({ b = "schein", f = { WEISS, gelb, C(200, 50, 10) }, r = 12, l = { 0.6, 1.4 }, g = { 0.34, 0.26, 0.05 }, gs = 0.4, d = { 0, 0.1, 1 }, h = 3, flach = true, form = "Disc", mass = V(5, 0.1, 5), ort = V(0, 0.1, 0) })
	local l = w.licht(blau, 12, 3)
	-- hier tippt er in Runde r an: erst an der Schulter, dann an der Hüfte
	local function tipp(i: number, r: number): Vector3 return kreis(r * 2.2 + (if i == 1 then 1.9 else 0.8) + zuf(r, i), 1.25, if i == 1 then 3.3 + zuf(r, 3) else 1.4 + zuf(r, 4)) end
	local war = math.huge
	w.immer(function(t)
		local x, r, a = A2.schweiss(t)
		local s = x + A2.NAHT
		local naht = kreis(a, 1.92, 0.2)
		local an = 0
		for _, ab in A2.TIPP do an = max(an, A2.schlag(s - ab, 0.24)) end
		if s >= 1.6 and x < 0 then an = 0.75 + 0.6 * weich((x + 0.4) / 0.35) end
		local p = naht
		if x > 0.3 then
			p = naht:Lerp(tipp(1, r + 1), weich((x - 0.3) / 0.9)) -- unsichtbar zurück an den Anfang
		elseif s < 1.4 then
			p = tipp(1, r):Lerp(tipp(2, r), weich((s - 0.66) / 0.26)):Lerp(naht, weich((s - 1.1) / 0.28))
		end
		-- beim Durchbrennen zittert er auf der Stelle
		if x < 0 then p += V(0.05 * sin(t * 71), 0.05 * abs(sin(t * 30)), 0.05 * sin(t * 83)) * (if x > -0.4 then 1.6 else 0.6) * min(1, an) end
		w.setz(ort, p)
		w.menge(bogen, min(1.4, an))
		w.menge(funken, if s >= 1.6 and x < 0 then 0.75 + 0.35 * sin(t * 9) * sin(t * 5.3) + 0.4 * weich((x + 0.4) / 0.3) else 0)
		w.menge(rauch, min(1, an) + 1.2 * A2.schlag(x, 1))
		w.menge(tropfen, 0.35 + 0.65 * min(1, an) + 1.4 * A2.schlag(x - 0.25, 1.2))
		for i, ab in A2.TIPP do if A2.um(war, t, A2.SCHWEISS, ab) then w.stoss(stoss, 5 + i) end end
		if A2.um(war, t, A2.SCHWEISS, A2.NAHT) then w.stoss(stoss, 40) elseif A2.um(war, t, A2.SCHWEISS, A2.NAHT + 0.16) then w.stoss(stoss, 14) end
		war = t
		w.leuchte(l, an * (0.35 + 0.65 * abs(sin(t * 47) * sin(t * 31))) + 1.6 * A2.schlag(x, 0.6), p)
	end)
end
BAU["Giftnebel"] = function(w: Bauer)
	local grell, tief = w.f[1], w.f[2]
	schein(w, { grell, tief }, 6, 0.18)
	fleck(w, { grell, tief }, 6.6, 0.34)
	BODEN["Giftnebel"](w)
	-- Schwaden kriechen über den Boden und steigen auf
	local schwaden = w.quelle({ b = "rauch", f = { misch(grell, WEISS, 0.2), grell, tief, C(14, 50, 24) }, r = 13, l = { 1.4, 2.4 }, v = { 0.5, 1.9 }, g = { 0.7, 1.5, 1.9 }, d = { 1, 0.68, 0.8, 1 }, glut = 0.5, h = 1, dreh = 34, streu = 22, form = "Disc", mass = V(4.2, 0.1, 4.2), ort = V(0, 0.8, 0), rang = 1 })
	local dunst = nebel(w, { misch(grell, WEISS, 0.2), grell, tief }, 7, 0.55, 0.5)
	-- kleine Blasen: Rand, Kern und Glanz
	local perlen0 = w.quelle({ b = "reif", f = { WEISS, grell }, r = 13, l = { 1.2, 2.2 }, v = { 0.9, 2.1 }, g = { 0.12, 0.44, 0.52 }, gs = 0.5, d = { 0.3, 0, 0, 1 }, h = 2.4, dreh = 30, streu = 10, form = "Disc", mass = V(4.4, 0.1, 4.4), ort = V(0, 0.2, 0), rang = 1 })
	local glimmt = glimmen(w, { misch(grell, WEISS, 0.5), grell, tief }, 22, 4.8, 3, 0.15, 4)
	-- wo eine Blase platzt: ein Ring auf der Lache und zähe Spritzer
	local platsch = w.punkt()
	local ring = w.quelle({ b = "reif", f = { WEISS, grell }, r = 0, l = { 0.7, 0.9 }, g = { 0.3, 2.6 }, gs = 0.2, d = { 0, 0.2, 1 }, h = 2.4, flach = true, an = platsch, rang = 2 })
	local spritzer = w.quelle({ b = "schein", f = { C(236, 255, 180), grell, tief }, r = 0, l = { 0.4, 0.95 }, v = { 2.5, 8.5 }, g = { 0.34, 0.28, 0.08 }, gs = 0.5, d = { 0, 0, 0.6 }, h = 2.2, glut = 0.7, lang = { 0.9, 0.2, 0.8 }, streu = 48, auf = -15, an = platsch, rang = 1 })
	-- Giftfäden steigen träge; platzt die Blase, reißt sie der Schwall hoch
	for i = 1, 4 do
		w.band({ f = { misch(grell, WEISS, 0.4), grell, tief }, breit = 0.1, leben = 1.1, h = 1.4, d = { 0.1, 0.4, 1 }, rang = if i <= 2 then 2 else 3 }, function(t)
			local x, r = A2.gift(t)
			local u = r * 1.75 + 0.15 * (x + A2.PLATZT) + 0.7 * weich((x + 0.05) / 1.5) + i / 4
			local k = u % 1
			return kreis(i * 1.57 + t * 0.9 + u * 2.2, 1.4 + 0.9 * sin(k * PI) + 0.12 * sin(t * 3 + i), 0.2 + 4.9 * k), floor(u), min(1, 5 * (1 - k))
		end)
	end
	-- die große Blase: Haut aus Gift, schillernder Rand, zwei Glanzlichter
	local G = 1.65
	local blase = w.hub()
	w.dran(blase, "k", V(G, G, G), CF(), grell, GLAS, 0.5)
	w.dran(blase, "k", V(G, G, G) * 1.03, CF(), misch(grell, WEISS, 0.3), FELD, 0.1)
	w.dran(blase, "e", V(0.3, 0.16, 0.06) * G, CF(-0.2 * G, 0.25 * G, -0.36 * G) * W(-0.6, -0.5, 0.7), C(236, 255, 210), NEON, 0.05)
	w.dran(blase, "e", V(0.12, 0.08, 0.04) * G, CF(0.24 * G, 0.1 * G, -0.4 * G), C(236, 255, 210), NEON, 0.3)
	w.umriss(grell, 0.5)
	local war = math.huge
	w.immer(function(t)
		local x, r, gr = A2.gift(t)
		local knall = A2.schlag(x, 1.6)
		-- Je praller, desto stärker zittert sie. Sie ruht auf der Lache, ein Drittel steckt darin
		local bebt = weich((x + 0.7) / 0.6) * (if x < 0 then 1 else 0)
		w.stell(blase, CF(A2.blase(r) + V(0.05 * bebt * sin(t * 61), 0.32 * G * gr, 0.05 * bebt * sin(t * 53))) * W(0.1 * sin(t * 2.1), 0, 0.12 * sin(t * 2.7)))
		w.mal(blase, gr * (1 + 0.035 * sin(t * 6) + 0.05 * bebt * sin(t * 44)))
		w.blass(blase, if gr < 0.04 then 1 else 0)
		-- die Schwaden halten den Atem an, dann quellen sie hervor
		w.menge(schwaden, 1 - 0.55 * gr + 1.1 * knall)
		w.menge(perlen0, 0.7 + 0.9 * gr)
		w.menge(glimmt, 0.6 + 1.4 * knall)
		for i, ab in A2.BLUBB do
			if A2.um(war, t, A2.GIFT, ab) then
				w.setz(platsch, kreis(zuf(r, i) * ZWEI, 1.3 + 1.5 * zuf(r, i + 20), 0.14))
				w.stoss(ring, 1)
				w.stoss(spritzer, 3)
			end
		end
		if A2.um(war, t, A2.GIFT, A2.PLATZT) then
			w.setz(platsch, A2.blase(r) + V(0, 0.4, 0))
			w.stoss(ring, 2)
			w.stoss(spritzer, 30)
			w.stoss(schwaden, 8)
			w.stoss(dunst, 7)
		end
		war = t
	end)
end
BAU["Notenwirbel"] = function(w: Bauer)
	local pink, blau = w.f[1], w.f[2]
	schein(w, { pink, blau }, 6, 0.26)
	fleck(w, { blau, pink }, 5.8, 0.34)
	BODEN["Notenwirbel"](w)
	-- so weit schlagen die Notenlinien aus: Beim Kratzen liegen sie glatt, beim Einsatz peitschen sie
	local zuletzt, weit, woher, mitte = -1, 0, 0, 0 -- fünf Bänder und die Noten fragen je Bild dasselbe
	local function schwung(t: number): number
		if t ~= zuletzt then
			local x = t % A2.NOTEN - A2.EINS
			zuletzt, weit = t, if x < 0 then 0.7 * (1 - weich((x + 0.75) / 0.3)) else (if x > 0.5 then 0.7 else 0.7 * weich(x / 0.5)) + (if x > 3 then 0 else 1.1 * A2.puff(x))
			woher = t * 1.6
			mitte = 2.8 + weit * sin(t * 6.2)
		end
		return weit
	end
	-- fünf Notenlinien laufen in Wellen um den Körper
	for i = -2, 2 do
		w.band({ f = { WEISS, if i % 2 == 0 then pink else blau, if i % 2 == 0 then blau else pink }, breit = 0.045, leben = 1.5, h = 2, d = { 0, 0.3, 1 }, w = { 1, 1, 1 }, rang = if i == 0 then 1 else 2 }, function(t)
			local k = schwung(t)
			return kreis(t * 2.3, 2.2, mitte + i * (0.2 + 0.04 * k))
		end)
	end
	local tafel: { (Vector3, number, number, number?) -> () } = {}
	for i = 1, 10 do
		local f = if i % 2 == 0 then pink else blau
		tafel[i] = figur(w, 0.72 + 0.34 * zuf(i, 1), f, 2, if i <= 3 then 1 elseif i <= 7 then 2 else 3, function(st: Stift) note(st, i % 3 // 2 + 1, misch(f, WEISS, 0.62), misch(f, C(30, 0, 70), 0.35)) end)
	end
	local ruhe = {}
	for i = 1, 10 do ruhe[i] = { r = 2.25 + 0.25 * sin(i * 2.3), y = 0.35 + 1.1 * (zuf(i, 2) - 0.5), wirft = 300 * zuf(i, 7) } end
	-- Pegelsäulen am Boden hüpfen im Takt
	local pegel = saeulen(w, 14, 2.6, { WEISS, blau, pink }, 0.34, 1.5, 2)
	local ring = welle(w, { pink, blau }, 2, 7, 0, 1, 1.8)
	local glitzert = glitzern(w, { WEISS, pink, blau }, 7, 0.5, 2.6, 3)
	local neu, alt, fuss = 0, 0, 0
	local jetzt, davor, takt0 = {}, {}, -1 -- Pegel dieses und des vorigen Schlags
	for i = 1, 14 do jetzt[i], davor[i] = 0, 0 end
	local function stand(_: number, i: number): number return fuss + neu * jetzt[i] + alt * davor[i] end
	local war = math.huge
	w.immer(function(t)
		local x, _, dreh, laut = A2.noten(t)
		local s = x + A2.EINS
		local schlag = floor(t * 2)
		local u = t * 2 - schlag
		local k, puff, knall = schwung(t), A2.puff(x), A2.schlag(x, 0.9)
		for i, zeig in tafel do
			local da = ruhe[i]
			local a = dreh * 0.6 + i / 10 * ZWEI
			-- jede hüpft auf jeden zweiten Schlag: abspringen, oben hängen, landen
			local h = if (schlag + i) % 2 == 0 then u else 0
			local hupf = 4 * h * (1 - h) * min(1, laut)
			-- im dritten Takt steigen sie der Reihe nach wie eine Tonleiter, der Einsatz wirft sie herunter und auseinander
			local leiter = if s < 4 or x > 1.7 then 0 else (0.14 * i - 0.2) * (if x < 0 then A2.auf(s - 4 - 0.12 * i, 9, 5) else A2.feder(x, 5.5, 2.6))
			local zittert = if x < 0 and s > 5.4 then 0.05 * sin(t * 60 + i * 2) else 0
			zeig(kreis(a, da.r + 1.1 * puff, 2.8 + k * sin(a * 2 + woher) + da.y + 0.3 * hupf + leiter + zittert), 0.18 - 0.18 * hupf - 0.7 * knall, 16 * hupf * (if i % 2 == 0 then 1 else -1) + da.wirft * puff, 0.35 * sin(t * 2 + i))
		end
		-- Pegel: springt auf den Schlag hoch und sinkt bis zum nächsten
		if schlag ~= takt0 then
			takt0 = schlag
			for i = 1, 14 do davor[i], jetzt[i] = zuf(i, schlag % 64 - 1), zuf(i, schlag % 64) end
		end
		local an = min(1, u * 9)
		neu, alt, fuss = 1.15 * laut * (1 - 0.75 * u) * an, 0.29 * laut * (1 - an), 0.2 + 0.6 * puff
		pegel(stand)
		for i = 0, 2 do if A2.um(war, t, A2.NOTEN, i * 2) then w.stoss(ring, 1) end end
		if A2.um(war, t, A2.NOTEN, A2.EINS) then
			w.stoss(ring, 1)
			w.stoss(glitzert, 26)
		elseif A2.um(war, t, A2.NOTEN, A2.EINS + 0.25) then
			w.stoss(ring, 1)
		end
		war = t
	end)
end
-- ---------- selten ----------
BAU["Feuerkreis"] = function(w: Bauer)
	local hell, orange, rot = C(255, 222, 130), w.f[1], w.f[2]
	schein(w, { orange, rot }, 6, 0.24)
	if w.stufe < 2 then fleck(w, { orange, rot }, 6.6, 0.5) end -- sonst macht das der Lichthof des Bodens
	BODEN["Feuerkreis"](w)
	-- Flammenring, außen rot und groß, innen gelb und schnell: Er duckt sich vor dem Aufprall und schlägt dann mannshoch
	local aussen = w.quelle({ b = "schein", f = { orange, rot, misch(rot, SCHWARZ, 0.6) }, r = 58, l = { 0.5, 0.95 }, v = { 2.1, 4.5 }, g = { 0.5, 1.3, 0.8, 0 }, gs = 0.25, d = { 0.6, 0.25, 0.4, 1 }, h = 1.25, glut = 0.8, lang = { 0.1, 0.7, 1.4 }, streu = 7, form = "Disc", rand = true, mass = V(4.6, 0.1, 4.6), ort = V(0, 0.35, 0), rang = 1 })
	local innen = w.quelle({ b = "schein", f = { hell, orange }, r = 50, l = { 0.28, 0.55 }, v = { 2.4, 4.8 }, g = { 0.3, 0.66, 0.34, 0 }, gs = 0.25, d = { 0.4, 0.1, 0.3, 1 }, h = 1.6, lang = { 0.1, 0.9, 1.6 }, streu = 5, form = "Disc", rand = true, mass = V(4.6, 0.1, 4.6), ort = V(0, 0.28, 0), rang = 2 })
	-- zwei Feuerkometen: Der eine jagt den anderen, bis sie zusammenprallen
	for i = 0, 1 do
		w.band({ f = { hell, orange, rot }, breit = 0.24, leben = 0.7, h = 1.5, kopf = 0.6, kern = C(255, 244, 214), rang = if i == 0 then 2 else 3 }, function(t)
			local x = A2.feuer(t)
			local y = x - A2.RINGS
			-- tief über dem Ring, solange sie rasen; danach wirft es sie hoch
			local frei = if x < 0 then 1 - weich((x + 1.7) / 1.5) else weich(y / 1)
			local schwebt = 1.9 + 1.2 * sin(t * 1.3 + i * PI)
			return kreis(A2.komet(t, i), 2.2 + 0.1 * (1 - frei), 0.4 + (schwebt - 0.4) * frei + (if y > 0 then 1.7 * sin(PI * min(1, y / 1.25)) else 0))
		end)
	end
	-- wo sie vorbeirasen, fängt der Ring Feuer; am Treffpunkt schießt eine Flamme hoch
	local ort = w.punkt()
	local zuendet = w.quelle({ b = "schein", f = { hell, orange, rot, misch(rot, SCHWARZ, 0.5) }, r = 0, l = { 0.45, 0.85 }, v = { 5, 11 }, g = { 0.5, 1.1, 0.7, 0 }, gs = 0.35, d = { 0.1, 0.1, 0.35, 1 }, h = 1.5, glut = 0.85, lang = { 0.4, 1, 1.6 }, streu = 9, bremse = 1.2, an = ort, rang = 2 })
	local glut = glimmen(w, { hell, orange, rot }, 24, 5, 5, 0.12, 4)
	local l = w.licht(orange, 11, 1.4)
	local war = math.huge
	w.immer(function(t)
		local x, _, a = A2.feuer(t)
		local y = x - A2.RINGS
		local knall = A2.schlag(y, 1.2)
		local menge = if x < 0 then 0.8 - 0.5 * weich((x + 1.4) / 1.2) else 0.45 + 0.35 * weich((y - 0.8) / 0.6) + 0.9 * knall
		w.menge(aussen, menge)
		w.menge(innen, menge)
		w.menge(glut, 0.8 + 1.2 * knall)
		-- der Prall, dann abwechselnd rechts und links herum, zuletzt gegenüber
		for j = 0, 10 do
			if A2.um(war, t, A2.FEUER, A2.PRALL + j * 0.05) then
				w.setz(ort, kreis(a + (if j % 2 == 0 then 1 else -1) * j / 11 * PI, 2.35, 0.3))
				w.stoss(zuendet, if j == 0 then 9 else 5)
			end
		end
		if A2.um(war, t, A2.FEUER, A2.PRALL + A2.RINGS) then
			w.setz(ort, kreis(a + PI, 2.35, 0.3))
			w.stoss(zuendet, 20)
			w.stoss(aussen, 34)
			w.stoss(innen, 26)
			w.stoss(glut, 20)
		end
		war = t
		w.leuchte(l, 0.8 + 0.15 * sin(t * 13) * sin(t * 7.3) + 0.5 * A2.schlag(x, 0.4) + 1.3 * knall)
	end)
end
BAU["Frostkristalle"] = function(w: Bauer)
	local eis, blau = w.f[1], w.f[2]
	schein(w, { eis, blau }, 6.2, 0.22)
	fleck(w, { eis, blau }, 6.6, 0.42)
	BODEN["Frostkristalle"](w)
	-- kalter Dunst kriecht über den Boden
	local dunst = nebel(w, { WEISS, eis, blau }, 6.6, 0.4, 0.6, 1)
	-- Eiszacken: in Ruhe kurze Stümpfe. Schlagen die Kristalle ein, schießen sie reihum heraus, stehen einen Augenblick und zerfallen
	local spitzen = {}
	for i = 1, 11 do
		local a = i / 11 * ZWEI + zuf(i, 2) * 0.3
		table.insert(spitzen, { i = i, a = a, k = kristall(w, eis, C(50, 130, 255), 0.4 + 0.26 * zuf(i, 1), if i % 2 == 0 then 2 else 3), ort = kreis(a, 1.9 + 0.5 * zuf(i, 3), 0), achse = kreis(a, 0.45, 1).Unit, hoch = 0.85 + 0.5 * zuf(i, 4) })
	end
	-- Kristalle schweben im Kreis und funkeln, bis sie als Eiszapfen herabstürzen
	local schwebt = {}
	for i = 1, 8 do table.insert(schwebt, { i = i, k = kristall(w, misch(eis, WEISS, 0.3), blau, 0.2 + 0.1 * zuf(i, 5), if i % 2 == 0 then 2 else 3), lang = 0.32 + 0.26 * zuf(i, 6) }) end
	local funkelt = glitzern(w, { WEISS, eis }, 13, 0.6, 2.8)
	local schnee = w.quelle({ b = "schein", f = { WEISS, eis }, r = 22, l = { 1.4, 2.4 }, v = { -0.6, -0.2 }, g = { 0, 0.1, 0 }, d = { 0 }, h = 2.6, streu = 60, form = "Cylinder", mass = V(5, 4.6, 5), ort = V(0, 3, 0) })
	-- Splitter spritzen nach oben
	local splitter = w.quelle({ b = "schein", f = { WEISS, eis, blau }, r = 0, l = { 0.5, 1 }, v = { 5, 10 }, g = { 0.26, 0.2, 0 }, gs = 0.5, d = { 0, 0, 1 }, h = 3, lang = { 1.6, 0.6 }, streu = 24, auf = -16, form = "Disc", rand = true, mass = V(4.4, 0.1, 4.4), ort = V(0, 0.2, 0), rang = 1 })
	w.umriss(eis, 0.45)
	local l = w.licht(blau, 11, 1.2)
	local war = math.huge
	w.immer(function(t)
		local x, r, kalt = A2.frost(t)
		local s = x + A2.BRICHT
		local vorher = if x < 0 then kalt else 0
		local erste = floor(zuf(r, 9) * 11)
		for _, z in spitzen do
			local y = x - 0.045 * ((z.i + erste) % 11)
			local lang = 0.36 + 0.06 * sin(t * 1.1 + z.i * 1.9) - 0.1 * vorher
			local hell = 0.8 + 0.2 * sin(t * 2.3 + z.i * 2)
			if y > 0 and x < 3 then
				-- schnell und zu weit heraus, zitternd stehen, dann zurück
				lang += (z.hoch - lang) * A2.auf(y, 15, 6) * (1 - weich((y - 1.35) / 0.55)) + 0.012 * sin(t * 40 + z.i) * max(0, 1 - y / 1.3)
				hell += 1.3 * A2.schlag(y, 1.1)
			end
			local achse = z.achse * lang
			z.k(z.ort + achse * 0.8, achse, hell)
		end
		-- frei schweben, langsamer werden, sich oben im Kreis aufstellen, zittern und fallen
		local q = clamp((s - 2.3) / 1.5, 0, 1)
		local lauf = if s > 5 then (r + 1) * 1.1 + 0.8 * (s - A2.FROST) else r * 1.1 + 0.8 * (min(s, 2.3) + 1.5 * (q - q * q / 2))
		local faellt = if x < 0 then clamp((x + 0.36) / 0.36, 0, 1) ^ 2 else 0
		local bebt = if x < 0 then 0.035 * weich((x + 1) / 0.5) else 0
		for _, z in schwebt do
			local i = z.i
			local da = if x < 0 then 1 else weich((x - 1.5 - 0.14 * i) / 0.7) -- die neuen wachsen einer nach dem anderen
			local a = i / 8 * ZWEI + lauf
			local y = 3.1 + 1.3 * sin(t * 0.8 + i * 1.9)
			local ort0 = kreis(a, 2.2 + 0.25 * sin(t + i) * (1 - vorher) + 0.1 * vorher + bebt * sin(t * 57 + i), (y + (4.9 - y) * vorher) * (1 - faellt) + 0.2 * faellt)
			local neigt = 0.35 * (1 - vorher)
			z.k(ort0, V(neigt * sin(t * 1.3 + i), 1, neigt * cos(t * 1.1 + i)).Unit * z.lang * (da + 0.35 * vorher), da * (0.85 + 0.35 * sin(t * 3 + i * 1.4) + 0.6 * vorher))
		end
		w.menge(schnee, 1 - 0.85 * vorher)
		w.menge(funkelt, 1 - 0.6 * vorher)
		if A2.um(war, t, A2.FROST, A2.BRICHT) then
			w.stoss(splitter, 24)
			w.stoss(dunst, 8)
			w.stoss(funkelt, 14)
		elseif A2.um(war, t, A2.FROST, A2.BRICHT + 0.25) then
			w.stoss(splitter, 14)
		elseif A2.um(war, t, A2.FROST, A2.BRICHT + 1.65) then
			w.stoss(funkelt, 16) -- das Eis zerfällt zu Glitzer
			w.stoss(schnee, 14)
		end
		war = t
		w.leuchte(l, 0.85 + 0.1 * sin(t * 2) - 0.5 * vorher + 1.5 * A2.schlag(x, 1.2))
	end)
end
BAU["Funkenblitz"] = function(w: Bauer)
	local blau, tief = w.f[1], C(50, 90, 255)
	schein(w, { blau, tief }, 6, 0.24)
	fleck(w, { blau, tief }, 5.6, 0.38)
	BODEN["Funkenblitz"](w)
	local sterne = w.quelle({ b = "funke", f = { WEISS, blau }, r = 7, l = { 0.08, 0.18 }, g = { 0.2, 1.1, 0 }, gs = 0.5, d = { 0, 0, 0.6 }, h = 2.6, dreh = 60, form = "Sphere", rand = true, mass = V(2.6, 4.8, 2.6), ort = V(0, 2.6, 0), fest = true, rang = 1 })
	local ort = w.punkt()
	local funken = w.quelle({ b = "schein", f = { WEISS, blau, tief }, r = 0, l = { 0.2, 0.6 }, v = { 3, 9 }, g = { 0.2, 0.15, 0 }, d = { 0, 0, 1 }, h = 5, lang = { 1.8, 0.6 }, streu = 180, auf = -14, an = ort, rang = 1 })
	local knall = w.quelle({ b = "schein", f = { WEISS, blau }, r = 0, l = { 0.12, 0.2 }, g = { 0.5, 1.5 }, d = { 0.1, 1 }, h = 2, an = ort, fest = true, rang = 2 })
	-- Entladungen springen über den Körper
	local n = if w.stufe >= 3 then 6 else 4
	local arme: { any } = {}
	for i = 1, 6 do table.insert(arme, { b = blitz(w, n, 0.05, WEISS, blau, if i <= 2 then 2 else 3), seit = -9, neu = 0, gross = false, von = Vector3.zero, nach = Vector3.zero }) end
	-- ein Stromkreis knistert um die Füße; je mehr Ladung, desto höher steigt er am Körper hinauf
	local STUECKE = 18
	local kranz, naechst = blitz(w, STUECKE, 0.035, WEISS, blau, 3), 0
	w.umriss(blau, 0.35)
	local l = w.licht(blau, 11, 1.8)
	-- kleiner Bogen von einer Stelle des Körpers zu einer anderen
	local function zuck(t: number, i: number, saat: number)
		local x = arme[i]
		local a, y = zuf(saat, 11) * ZWEI, 0.7 + zuf(saat, 12) * 3.4
		x.seit, x.neu, x.gross = t, 0, false
		x.von, x.nach = kreis(a, 1.15, y), kreis(a + 1 + zuf(saat, 13), 1.3 + 0.7 * zuf(saat, 14), clamp(y + (zuf(saat, 15) - 0.5) * 4, 0.1, 4.9))
		w.setz(ort, x.nach)
		w.stoss(funken, 7)
		w.stoss(knall, 1)
	end
	local war = math.huge
	w.immer(function(t)
		local s0, r, lad = A2.funke(t)
		for i, ab in A2.ZUCKT do if A2.um(war, t, A2.FUNKE, ab) then zuck(t, if w.stufe >= 3 then i % 6 + 1 else i % 2 + 1, r * 12 + i) end end
		if A2.um(war, t, A2.FUNKE, A2.SCHLUG) then
			-- alle Bögen schlagen zugleich von der Brust in den Ring am Boden
			for i, x in arme do
				local a = (i + (if w.stufe >= 3 then 0 else (i - 1) * 2)) / 6 * ZWEI + r * 0.9
				x.seit, x.neu, x.gross = t, 0, true
				x.von, x.nach = kreis(a, 0.95, 3.5), kreis(a + 0.25, 2.55, 0.12)
			end
			w.setz(ort, V(0, 3.2, 0))
			w.stoss(funken, 26)
			w.stoss(knall, 2)
			w.stoss(sterne, 12)
		elseif A2.um(war, t, A2.FUNKE, A2.SCHLUG + 0.75) then
			zuck(t, 2, r * 12 + 10) -- ein letztes Nachzucken
		end
		war = t
		w.menge(sterne, 0.5 + 1.4 * lad)
		local hell = 0.25 + 0.35 * lad
		for _, x in arme do
			local alter = t - x.seit
			if alter < 0 then x.seit = -9 end
			-- der große Schlag bleibt länger stehen und flackert
			local k = if x.gross and alter > 0.17 then max(0, 1 - (alter - 0.17) / 0.42) * (0.65 + 0.35 * sin(t * 71)) else nachglut(alter)
			if k > 0 and t >= x.neu then
				x.neu = t + 0.05
				x.b(zacken(x.von, x.nach, n, if x.gross then 0.9 else 0.75), k * (if x.gross then 1.3 else 1))
			else
				x.b(nil, k)
			end
			hell = max(hell, k * (if x.gross then 2.2 else 1))
		end
		if t >= naechst or naechst > t + 1 then
			naechst = t + 0.07
			local still = s0 > -0.17 and s0 <= 0
			-- beim Schlag springt er nach außen weg
			local weit = if s0 > 0 then 2.2 + 0.9 * A2.puff(s0) else 2.2 - 0.65 * lad
			local hoch = if s0 < 0 then 0.25 + 2.9 * lad * lad else 0.25
			local weg = {}
			for i = 0, STUECKE do
				local a = i / STUECKE * ZWEI + t * 1.3
				table.insert(weg, kreis(a, weit + (math.random() - 0.5) * 0.7, hoch + math.random() * 0.75))
			end
			weg[STUECKE + 1] = weg[1]
			kranz(weg, if still then 0 else (0.45 + 0.4 * math.random()) * (0.75 + 0.6 * lad) + A2.schlag(s0, 0.5))
		end
		w.leuchte(l, if s0 > -0.17 and s0 <= 0 then 0.05 else hell)
	end)
end
BAU["Magnetringe"] = function(w: Bauer)
	local rot, blau, silber = w.f[1], w.f[2], w.f[3]
	local FARBE = { rot, blau, silber }
	local MITTE = CF(0, 2.9, 0)
	schein(w, { blau, rot }, 5.8, 0.18)
	if w.stufe < 2 then fleck(w, { rot, blau }, 5.4, 0.34) end -- sonst macht das der Lichthof des Bodens
	BODEN["Magnetringe"](w)
	-- Jeder Ring steht schräg und eiert um die Hochachse. Zieht das Feld, kippen sie immer schneller in eine Ebene und schnappen ein
	local SCHRAEG, EIERT = { 0.5, 1.12, PI / 2 }, { 0.62, -0.45, 0.5 }
	local gesehen, lagen0 = { -1, -1, -1 }, { MITTE, MITTE, MITTE }
	local function lage(i: number, t: number): CFrame
		if gesehen[i] ~= t then -- der Ring und seine Lichter fragen je Bild dasselbe
			local _, _, _, zug = A2.magnet(t)
			local neigt = (SCHRAEG[i] + 0.1 * sin(t * 1.3 + i * 2)) * (1 - zug) + (if zug > 0.15 and zug < 0.98 then 0.03 * sin(t * 52 + i) else 0)
			local a = t * EIERT[i] + i * 2.1
			gesehen[i], lagen0[i] = t, MITTE * W(0, a, 0) * W(neigt, 0, 0) * W(0, -a, 0)
		end
		return lagen0[i]
	end
	-- Schwung um die eigene Achse: eingeschnappt drehen sie zusammen hoch, abgestoßen schießen sie auseinander und laufen aus
	local function schwung(t: number): number
		local x, y, r = A2.magnet(t)
		return r * 3 + (if x < 0 then 0 elseif y < 0 then 0.6 * (x / 0.6) ^ 2 else 0.6 + 2.4 * (1 - (1 - min(1, y / 2.2)) ^ 2.2))
	end
	for i, f in FARBE do
		local r = 3 - i * 0.24
		local herum: number = if i == 2 then -1 else 1
		local ring = w.siegel({ breit = r * 2, f = f, h = if i == 3 then 1.1 else 1.8, beide = true, fein = 60, rang = if i == 1 then 1 else 2, malen = function(st: Stift)
			st.reif(0.95, 0.03, f)
			st.reif(0.87, 0.01, misch(f, WEISS, 0.5))
			local n = if w.still then 16 else 40
			for k = 1, n do
				local a = k / n * ZWEI
				st.linie(cos(a) * 0.885, sin(a) * 0.885, cos(a) * 0.92, sin(a) * 0.92, 0.009, misch(f, WEISS, 0.4), 0.2)
			end
			for k = 0, 2 do -- Magnetköpfe mit hellem Bogen dahinter
				local a = k / 3 * ZWEI
				st.bogen(0.95, 0.05, WEISS, f, 0.22, k * 120)
				st.punkt(cos(a) * 0.91, sin(a) * 0.91, 0.06, f)
				st.punkt(cos(a) * 0.91, sin(a) * 0.91, 0.032, WEISS)
			end
		end })
		-- auf jedem Ring rasen Lichter
		for k = 0, 1 do
			w.band({ f = { WEISS, f, f }, breit = 0.1, leben = 0.45, h = 1.7, kopf = 0.42, d = { 0.05, 0.4, 1 }, rang = if k == 0 then 2 else 3 }, function(t)
				return lage(i, t) * kreis(herum * (t * (2.4 + i * 0.4) + schwung(t) * 1.6) + k * PI, r * 0.95, 0)
			end)
		end
		w.immer(function(t)
			local x, y, _, zug = A2.magnet(t)
			w.leg(ring, lage(i, t) * W(0, -herum * (t * (0.5 + i * 0.25) + schwung(t)), 0))
			w.hell(ring, 0.9 + 0.2 * max(0, zug) + 0.8 * A2.schlag(x, 0.4) + 0.7 * A2.schlag(y - 0.05 * i, 1))
		end)
	end
	-- Feldlinien von Pol zu Pol: Sie werden eingesogen und beim Abstoßen weit hinausgedrückt
	local linien = {}
	for i = 1, 8 do table.insert(linien, { i = i, s = w.strahl({ b = "", f = { rot, C(190, 120, 230), blau }, breit = { 0.03 }, d = { 0.95, 0.35, 0.35, 0.95 }, h = 1.3, teile = 22, rang = 3 }) }) end
	local sog = w.quelle({ b = "schein", f = { rot, blau }, r = 16, l = { 0.9, 1.5 }, v = { 1.6, 2.6 }, g = { 0, 0.13, 0 }, d = { 0 }, h = 3.4, form = "Sphere", rand = true, ein = true, mass = V(6.4, 6.4, 6.4), ort = V(0, 2.9, 0), fest = true })
	-- wo die Ringe zusammenknallen, sprühen Funken aus der ganzen Ebene
	local funken = w.quelle({ b = "schein", f = { WEISS, C(230, 200, 255), C(130, 90, 255) }, r = 0, l = { 0.3, 0.7 }, v = { 2.5, 7 }, g = { 0.24, 0.18, 0 }, gs = 0.5, d = { 0, 0, 1 }, h = 4, lang = { 1.8, 0.6 }, streu = 75, auf = -12, bremse = 0.8, form = "Disc", rand = true, mass = V(5.2, 0.1, 5.2), ort = V(0, 2.9, 0), rang = 1 })
	w.umriss(silber, 0.5)
	local war = math.huge
	w.immer(function(t)
		local x, y, _, zug = A2.magnet(t)
		local stoesst = A2.puff(y)
		for _, z in linien do
			local a = z.i / 8 * ZWEI + t * 0.3 + 0.25 * sin(t * 0.9)
			local r = (3.3 + 0.4 * sin(t * 1.8 + z.i)) * (1 - 0.45 * max(0, zug)) + 3.2 * stoesst
			w.zieh(z.s, V(0, 5.5, 0), V(0, 0.2, 0), kreis(a, r, 1.6), kreis(a, -r, 1.6))
			w.stark(z.s, 0.85 + 0.6 * max(0, zug) + 1.5 * stoesst)
		end
		w.menge(sog, if x < 0 then 1 + 1.6 * zug else (if y < 0.4 then 0 else 1))
		if A2.um(war, t, A2.MAGNET, A2.KLACK) then w.stoss(funken, 16) elseif A2.um(war, t, A2.MAGNET, A2.STOSS) then w.stoss(funken, 34) end
		war = t
	end)
end
BAU["Wasserspirale"] = function(w: Bauer)
	local blau, hell = w.f[1], w.f[2]
	local tief = C(20, 90, 225)
	schein(w, { blau, tief }, 6.2, 0.22)
	if w.stufe < 2 then fleck(w, { hell, blau }, 6.4, 0.42) end -- sonst macht das der Lichthof des Bodens
	BODEN["Wasserspirale"](w)
	-- so weit sind die Stränge gelaufen: Der Sog hält sie fast an, dann schießen sie hoch
	local function lauf(t: number): (number, number, number)
		local x, r, sog = A2.wasser(t)
		local s = x + A2.KRONE
		return r * 2.62 + 0.34 * s + 0.58 * weich((s - 4.3) / 0.95) - 0.34 * weich((s - 2.7) / 1.8), sog, A2.puff(x + 0.1)
	end
	-- zwei Wasserstränge winden sich nach oben; je zwei Läufe hintereinander, so reißen sie nie ab
	for i = 1, 4 do
		local strang, versatz = i % 2, if i > 2 then 0.5 else 0
		w.band({ f = { misch(hell, blau, 0.4), blau, tief }, breit = 0.4, leben = 1.45, h = 0.85, glut = 0.4, kern = C(150, 220, 255), w = { 0.2, 0.9, 1, 0.3 }, d = { 0, 0.12, 0.3, 1 }, rang = if i <= 2 then 1 else 2 }, function(t)
			local l, sog, krone = lauf(t)
			local u = l + versatz + strang * 0.13
			local k = u % 1
			-- oben bricht er als Krone nach außen
			return kreis(k * ZWEI * 1.4 + strang * PI + t * 0.5, 1.6 + 0.7 * (1 - k) + 0.1 * sin(t * 7 + i) - 0.35 * sog + 1.3 * krone * k * k, 0.15 + 5 * k), floor(u), clamp((1 - k) * 7, 0, 1)
		end)
	end
	-- feine Nebenläufe, die sich um die Stränge legen
	for i = 1, 4 do
		w.band({ f = { misch(hell, WEISS, 0.4), hell, blau }, breit = 0.07, leben = 0.9, h = 1.3, d = { 0, 0.3, 1 }, rang = 3 }, function(t)
			local l, sog, krone = lauf(t)
			local u = l * 1.15 + i / 4
			local k = u % 1
			local b = t * 7 + i
			return kreis(k * ZWEI * 1.6 + i * 1.57, 2 + 0.26 * cos(b) - 0.35 * sog + 1.5 * krone * k * k, 0.2 + 4.8 * k + 0.26 * sin(b)), floor(u), clamp((1 - k) * 7, 0, 1)
		end)
	end
	-- Tropfen springen heraus und fallen zurück; wo sie landen, laufen Ringe
	local tropfen = w.quelle({ b = "schein", f = { WEISS, hell, blau }, r = 34, l = { 0.6, 1 }, v = { 2, 4.4 }, g = { 0.14, 0.12, 0.06 }, gs = 0.5, d = { 0, 0, 0.5 }, h = 2.4, glut = 0.7, lang = { 0.6, 0.2, 0.9 }, streu = 40, auf = -11, form = "Cylinder", rand = true, mass = V(4, 4.6, 4), ort = V(0, 2.8, 0) })
	local ringe = w.quelle({ b = "reif", f = { WEISS, hell }, r = 7, l = { 0.6, 1 }, g = { 0.1, 1.7 }, gs = 0.4, d = { 0, 0.3, 1 }, h = 2.2, flach = true, form = "Disc", mass = V(5.6, 0.1, 5.6), ort = V(0, 0.12, 0), rang = 2 })
	nebel(w, { hell, blau }, 5.8, 0.3, 0.6, 3)
	local welle0 = welle(w, { WEISS, blau }, 2, 8.4, 0, 1, 1.7)
	local glitzert = glitzern(w, { WEISS, hell }, 8, 0.45, 2.6, 3)
	-- die Krone: Oben bricht die Säule auf, das Wasser fliegt nach allen Seiten und fällt genau dann herunter, wenn der Boden aufspritzt
	local krone = w.quelle({ b = "schein", f = { WEISS, hell, blau }, r = 0, l = { 0.75, 0.95 }, v = { 4.5, 7.5 }, g = { 0.4, 0.34, 0.2 }, gs = 0.5, d = { 0, 0, 0.35 }, h = 2.2, glut = 0.7, lang = { 0.9, 0.2, 1.2 }, streu = 66, auf = -19, ort = V(0, 5, 0), rang = 1 })
	local war = math.huge
	w.immer(function(t)
		local x, _, sog = A2.wasser(t)
		w.menge(tropfen, 1 - 0.8 * sog + 0.9 * A2.schlag(x + 0.45, 0.9))
		w.menge(ringe, 1 - 0.7 * sog)
		if A2.um(war, t, A2.WASSER, A2.KRONE) then
			w.stoss(krone, 34)
			w.stoss(glitzert, 8)
		elseif A2.um(war, t, A2.WASSER, A2.KRONE + 0.12) then
			w.stoss(krone, 16)
		elseif A2.um(war, t, A2.WASSER, A2.KRONE + A2.FAELLT) then
			w.stoss(ringe, 9)
			w.stoss(welle0, 1)
		elseif A2.um(war, t, A2.WASSER, A2.KRONE + A2.FAELLT + 0.2) then
			w.stoss(ringe, 6)
			w.stoss(welle0, 1)
		end
		war = t
	end)
end
BAU["Schattenrauch"] = function(w: Bauer)
	local dunkel, vio = w.f[1], w.f[2]
	local nacht, grell = C(14, 7, 26), C(222, 170, 255)
	schein(w, { vio, C(90, 30, 190) }, 7, 0.4)
	if w.stufe < 2 then fleck(w, { vio, C(90, 30, 190) }, 6.4, 0.4) end -- sonst macht das der Lichthof des Bodens
	BODEN["Schattenrauch"](w)
	-- dunkler Rauch, der das Licht verschluckt
	local rauch = w.quelle({ b = "rauch", f = { dunkel, nacht, nacht }, r = 21, l = { 1.1, 2 }, v = { 0.8, 2.8 }, g = { 0.8, 1.8, 2.5 }, d = { 1, 0.12, 0.4, 1 }, glut = 0, dreh = 55, streu = 16, form = "Disc", rand = true, mass = V(3.8, 0.1, 3.8), ort = V(0, 0.3, 0), rang = 1 })
	w.quelle({ b = "rauch", f = { dunkel, nacht }, r = 8, l = { 1.2, 1.9 }, v = { 1.2, 2.2 }, g = { 1.4, 2.6, 2 }, d = { 1, 0.15, 0.5, 1 }, glut = 0, dreh = 40, form = "Disc", mass = V(3, 0.1, 1), ort = V(0, 1.6, 1.3), z = -1.4, rang = 2 })
	-- violette Glut glimmt an den Rändern
	local glut = w.quelle({ b = "schein", f = { grell, vio, C(80, 20, 190) }, r = 26, l = { 0.5, 1 }, v = { 1.4, 4 }, g = { 0.5, 0.6, 0 }, gs = 0.4, d = { 0.7, 0.45, 1 }, h = 1.3, lang = { 0.2, 1.2, 2 }, streu = 12, form = "Disc", rand = true, mass = V(4.4, 0.1, 4.4), ort = V(0, 0.2, 0) })
	-- Schattenarme schlängeln sich empor: träge in Ruhe, reglos im Dunkeln, dann peitschen sie hoch
	for i = 1, 4 do
		w.band({ f = { vio, dunkel, nacht }, breit = 0.34, leben = 1.2, h = 1, glut = 0.1, kern = grell, w = { 0.3, 1, 0.8, 0 }, d = { 0.1, 0.1, 0.3, 1 }, rang = if i <= 2 then 2 else 3 }, function(t)
			local x, r = A2.schatten(t)
			local s = x + A2.WACH
			local u = r * 2.4 + 0.24 * s - 0.24 * weich((s - 3.2) / 1.9) + 0.72 * weich((x + 0.02) / 1.3) + i / 4
			local k = u % 1
			return kreis(i * 1.57 + k * 3.4 + t * 0.4, 1.5 + 1.1 * sin(k * PI) + 0.14 * sin(t * 6 + i), 0.1 + 5.2 * k), floor(u), clamp((1 - k) * 6, 0, 1)
		end)
	end
	-- Augen im Rauch: In Ruhe blinzelt mal hier, mal da eines hervor; reißt das große auf, starren alle zugleich
	local augen: { any } = {}
	for i = 1, 3 do
		local x0, y0 = ({ -1.9, 2.05, -0.1 })[i], ({ 3.9, 3.1, 5.75 })[i]
		local paar = {}
		for d = -1, 1, 2 do
			table.insert(paar, w.strahl({ b = "", f = { WEISS, grell, vio }, breit = { 0.04, 0.24 }, h = 2.6, von = V(x0 + d * 0.11, y0 - 0.05, 0.9), nach = V(x0 + d * 0.42, y0 + 0.11, 0.9), rang = 3 }))
		end
		table.insert(augen, { i = i, paar = paar })
	end
	local funken = glimmen(w, { grell, vio }, 18, 4.6, 4, 0.12, 4)
	w.umriss(vio, 0.2)
	local l = w.licht(vio, 10, 1.2)
	local war = math.huge
	w.immer(function(t)
		local x, r, _, still = A2.schatten(t)
		local s = x + A2.WACH
		local auf = A2.schlag(x, 1.4)
		for _, y in augen do
			local i = y.i
			local ab, bis = 0.1 + 0.85 * ((i + r) % 3), 0
			bis = ab + 0.75
			local q = min(clamp((s - ab) * 12, 0, 1), clamp((bis - s) * 12, 0, 1))
			-- wach: alle da, einmal blinzeln, dann verlöscht eines nach dem anderen
			local b = x - 0.05 * i
			if b > 0 then q = max(min(clamp(b * 16, 0, 1), clamp((1.5 + 0.25 * i - b) * 12, 0, 1), clamp(abs(b - 0.95) * 18 - 0.4, 0, 1)) * (1 + auf), 0) end
			for _, z in y.paar do w.stark(z, q) end
		end
		w.menge(rauch, 1 - 0.65 * still + 0.9 * auf)
		w.menge(glut, 1 - 0.85 * still + 1.2 * auf)
		w.menge(funken, 1 - 0.8 * still + 1.6 * auf)
		if A2.um(war, t, A2.SCHATTEN, A2.WACH) then
			w.stoss(glut, 34)
			w.stoss(rauch, 12)
			w.stoss(funken, 18)
		elseif A2.um(war, t, A2.SCHATTEN, A2.WACH + 0.2) then
			w.stoss(glut, 16)
		end
		war = t
		w.leuchte(l, 0.8 + 0.15 * sin(t * 2.7) - 0.65 * still + 1.6 * auf)
	end)
end

return { BAU = BAU, BODEN = BODEN }
