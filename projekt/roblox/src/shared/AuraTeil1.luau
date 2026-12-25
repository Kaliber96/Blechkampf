--!strict
-- Auren, Bauanleitungen Teil 1 von 4: Staubwirbel, Seifenblasen, Glühwürmchen, Herbstlaub, Zahnräder, Konfetti, Schneegestöber, Herzklopfen, Kirschblüten.
-- BODEN[Name](w) zeichnet den Kreis am Boden und gibt puls(k) zurück (kurz aufleuchten); BAU[Name](w) baut alles um den Körper.
local Werk = require(script.Parent.AuraWerk)
type Gruppe = Werk.Gruppe
type Stift = Werk.Stift
type Bauer = Werk.Bauer
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local NEON, GLAS, FELD = Enum.Material.Neon, Enum.Material.Glass, Enum.Material.ForceField
local sin, cos, floor, max, min, clamp, PI, ZWEI = math.sin, math.cos, math.floor, math.max, math.min, math.clamp, math.pi, math.pi * 2
local WEISS, SCHWARZ = C(255, 255, 255), C(0, 0, 0)
local zuf, weich, kreis, misch, schein, fleck, nebel, welle = Werk.zuf, Werk.weich, Werk.kreis, Werk.misch, Werk.schein, Werk.fleck, Werk.nebel, Werk.welle
local glimmen, glitzern, ort, grund, lichtreif, flechtwerk, bluetenkranz, perlen = Werk.glimmen, Werk.glitzern, Werk.ort, Werk.grund, Werk.lichtreif, Werk.flechtwerk, Werk.bluetenkranz, Werk.perlen
local striche, sternzug, vieleck, zahnkranz, lanze, figur, HOEHE, lagen = Werk.striche, Werk.sternzug, Werk.vieleck, Werk.zahnkranz, Werk.lanze, Werk.figur, Werk.HOEHE, Werk.lagen
local spirale, eisstern = Werk.spirale, Werk.eisstern

local BAU: { [string]: (Bauer) -> () } = {}
local BODEN: { [string]: (Bauer) -> (number) -> () } = {}
-- Ahornblatt: fünf Lappen mit heller und dunkler Hälfte, Zähne am Rand, Rippen, Stiel
local function ahornblatt(st: Stift, hell: Color3, satt: Color3, tief: Color3)
	local U = -0.14 -- hier laufen die Rippen zusammen
	st.weg({ { 0, U }, { 0.05, -0.6 }, { -0.04, -0.97 } }, 0.07, tief)
	for _, l in { { 122, 0.6 }, { -122, 0.6 }, { 60, 0.88 }, { -60, 0.88 }, { 0, 1.06 } } do
		local a = PI / 2 + math.rad(l[1])
		if not st.grob then
			for d = -1, 1, 2 do
				local x0, y0 = ort(a, l[2] * 0.3)
				local x1, y1 = ort(a + d * 0.42, l[2] * 0.78)
				local x2, y2 = ort(a, l[2] * 0.74)
				st.dreieck(x0, y0 + U, x1, y1 + U, x2, y2 + U, if d > 0 then satt else tief)
			end
		end
		local x, y = ort(a, l[2])
		st.blatt(0, U, x, y + U, satt, tief, nil, nil, true)
	end
	if st.grob then return end
	for _, l in { { 122, 0.42 }, { -122, 0.42 }, { 60, 0.68 }, { -60, 0.68 }, { 0, 0.84 } } do
		local x, y = ort(PI / 2 + math.rad(l[1]), l[2])
		st.linie(0, U, x, y + U, 0.025, hell)
	end
end
-- Kirschblüte: fünf Blätter mit Kerbe, jedes mit rosa Rand; dunkles Herz, goldene Staubfäden
local function kirschbluete(st: Stift, hell: Color3, rosa: Color3, tief: Color3)
	for i = 0, 4 do
		local a = PI / 2 + i / 5 * ZWEI
		for lage = if st.grob then 2 else 1, 2 do
			local f, mehr = if lage == 1 then misch(rosa, tief, 0.3) else hell, if lage == 1 then 0.035 else 0
			for d = -1, 1, 2 do
				local x, y = ort(a + d * 0.24, 0.64)
				st.punkt(x, y, 0.27 + mehr, f)
			end
			local x, y = ort(a, 0.42)
			st.punkt(x, y, 0.27 + mehr, f)
		end
	end
	st.scheibe(0.72, { tief, misch(tief, rosa, 0.5), rosa, rosa }, { 0, 0.25, 0.68, 1 })
	if st.grob then return end
	for i = 0, 4 do
		local x, y = ort(PI / 2 + (i + 0.5) / 5 * ZWEI, 0.33)
		st.linie(0, 0, x, y, 0.024, C(255, 236, 200))
		st.punkt(x, y, 0.055, C(255, 214, 110))
	end
end
-- Schneekristall: sechs Arme, jeder mit zwei Paar Ästen in einem Zug (hin und denselben Weg zurück)
local function schneekristall(st: Stift, hell: Color3, eis: Color3, nr: number)
	local innen, aussen = 0.4 + 0.12 * zuf(nr, 51), 0.68 + 0.08 * zuf(nr, 52)
	local a1, a2 = 0.3 + 0.1 * zuf(nr, 53), 0.2 + 0.08 * zuf(nr, 54)
	for lage = if st.grob then 2 else 1, 2 do
		for i = 0, 5 do
			local a = i / 6 * ZWEI + PI / 2
			local ax, ay = cos(a), sin(a)
			local function p(l: number, q: number): { number } return { ax * l - ay * q, ay * l + ax * q } end
			local zug = { p(0.1, 0), p(innen, 0) }
			for _, x in { { innen, a1 }, { aussen, a2 } } do
				table.insert(zug, p(x[1], 0))
				for d = -1, 1, 2 do
					table.insert(zug, p(x[1] + x[2] * 0.62, d * x[2]))
					table.insert(zug, p(x[1], 0))
				end
			end
			table.insert(zug, p(0.96, 0))
			st.weg(zug, if lage == 1 then 0.13 else 0.05, if lage == 1 then eis else hell)
		end
	end
	vieleck(st, 6, 0.2, 0.05, hell, PI / 2)
	if not st.grob then vieleck(st, 6, 0.33, 0.03, eis, 0) end
end
-- Runden der Auren von Staubwirbel bis Kirschblüten: Ruhe → Ankündigung → Höhepunkt → Ausklang. Boden und Körper fragen dieselbe Uhr
local A1 = {}
-- Ist die Uhr seit „war“ an der Stelle ab einer Runde vorbeigekommen? Genau einmal je Runde, nie beim ersten Bild und nie nach einem Sprung der Uhr
function A1.um(war: number, t: number, takt: number, ab: number): boolean
	return t > war and t - war < 0.4 and floor((t - ab) / takt) > floor((war - ab) / takt)
end
-- Schlag vor x Sekunden: sofort da, dann verglüht er in weg Sekunden
function A1.schlag(x: number, weg: number): number
	return if x <= 0 or x >= weg then 0 else min(1, x * 20) * (1 - x / weg) ^ 1.6
end
-- losgelassene Feder: 1 vor dem Loslassen, dann schießt sie über die Null hinaus und schwingt aus (nach 1,7 s ruht sie)
function A1.feder(x: number, tempo: number, matt: number): number
	return if x <= 0 then 1 elseif x >= 1.7 then 0 else math.exp(-x * matt) * cos(x * tempo) * (1 - weich((x - 1.1) / 0.6))
end
-- angestoßen und wieder zur Ruhe gekommen: 0 vor x = 0, dann hin und her
function A1.wackel(x: number, tempo: number, matt: number): number
	return if x <= 0 or x >= 1.8 then 0 else math.exp(-x * matt) * sin(x * tempo) * (1 - weich((x - 1.2) / 0.6))
end
-- laufender Ring oder Lichtwelle: Größe und Durchsichtigkeit x Sekunden nach dem Start (dauer = so lange läuft er)
function A1.lauf(setz: ((number, number) -> ())?, x: number, dauer: number, von: number, bis: number, durch: number)
	if not setz then return end
	local u = x / dauer
	if u <= 0 or u >= 1 then
		setz(bis, 1)
	else
		setz(von + (bis - von) * (1 - (1 - u) ^ 2), durch + (1 - durch) * u * u)
	end
end
-- Staubwirbel: Ein kleiner Wirbel tanzt um die Füße, zieht Sand an, wächst um dich herum und zerplatzt
A1.STAUB, A1.BOE = 6, 3.9
-- Sekunden seit dem Zerplatzen, Sog (0 … 1), Runde und Drehung der Windfäden
function A1.staub(t: number): (number, number, number, number)
	local r = floor(t / A1.STAUB)
	local s = t - r * A1.STAUB
	local x = s - A1.BOE
	return x, if x < 0 then weich((s - 1.8) / 1.9) else max(0, 1 - x * 2.5), r, r * 46 + s * 6 + 10 * weich((s - 1.9) / 2.9)
end
-- Mitte des Wirbels: Er torkelt um die Füße, mal schnell, mal zögernd; mit dem Sog wandert er unter dich
function A1.staubort(t: number, x: number, sog: number): Vector3
	return kreis(t * 0.95 + 0.7 * sin(t * 1.3), (1.55 + 0.25 * sin(t * 2.3)) * (if x < 0 then 1 - sog else weich((x - 0.4) / 1.3)), 0)
end
-- Seifenblasen: Kleine steigen aus der Lauge auf, die meisten fließen über deiner Schulter zu einer großen zusammen. Sie schwillt an, zittert und platzt
A1.SEIFE, A1.PLATZT = 7, 4.9
A1.FLIESST = { 2.8, 3.25, 3.6, 3.9, 4.15 } -- dann kommt eine kleine in der großen an
-- Sekunden seit dem Platzen und Runde
function A1.seife(t: number): (number, number)
	local r = floor(t / A1.SEIFE)
	return t - r * A1.SEIFE - A1.PLATZT, r
end
-- hier schwebt die große: jede Runde über der anderen Schulter
function A1.blase(t: number, r: number): Vector3
	return V((if r % 2 == 0 then 1.75 else -1.75) + 0.1 * sin(t * 1.3), 4.45 + 0.14 * sin(t * 1.9), 0.35)
end
-- Glühwürmchen: Jedes blinkt für sich, dann finden sie einen gemeinsamen Takt, setzen sich auf die Blüten am Boden, leuchten alle zugleich auf und wirbeln hoch
A1.WURM, A1.LEUCHTET = 8, 5.6
A1.BLINKT = { 3.1, 3.9, 4.55, 5.05, 5.6 }
-- Sekunden seit dem Aufleuchten, wie weit sie im Takt sind (0 … 1), Runde und das gemeinsame Blinken
function A1.wurm(t: number): (number, number, number, number)
	local r = floor(t / A1.WURM)
	local s = t - r * A1.WURM
	local x = s - A1.LEUCHTET
	local blinkt = 0
	for i = 5, 1, -1 do
		if s >= A1.BLINKT[i] then
			blinkt = A1.schlag(s - A1.BLINKT[i], if i == 5 then 1.7 else 0.55)
			break
		end
	end
	return x, if x < 0 then weich((s - 2.4) / 2.3) else 1 - weich((x - 0.25) / 1.7), r, blinkt
end
-- Herbstlaub: Die Blätter taumeln herab und bleiben liegen, es wird still, dann fegt ein Windstoß alle zugleich hoch
A1.LAUB, A1.WIND = 8, 4.4
-- Sekunden seit dem Windstoß, wie still es ist (0 … 1), Runde und Drehung des Windes
function A1.laub(t: number): (number, number, number, number)
	local r = floor(t / A1.LAUB)
	local s = t - r * A1.LAUB
	local x = s - A1.WIND
	return x, if x < 0 then weich((s - 2.6) / 1.5) else max(0, 1 - x * 5), r, r * 9.4 + s * 0.3 + 7 * weich((s - 4.3) / 2.3)
end
-- Zahnräder: Das Uhrwerk tickt, klemmt, spannt sich zitternd und schnurrt mit einem Ruck los
A1.RAD, A1.LOEST = 6, 4
A1.TICK, A1.TICKS = 0.52, 5
-- Sekunden, seit es losschnurrt, wie sehr es klemmt (0 … 1), Runde und Winkel des großen Rades
function A1.raeder(t: number): (number, number, number, number)
	local r = floor(t / A1.RAD)
	local s = t - r * A1.RAD
	local x = s - A1.LOEST
	local n = min(A1.TICKS, floor(s / A1.TICK) + 1)
	-- jeder Tick schnellt eine halbe Zahnbreite weiter und schwingt kurz nach
	local dreh = r * (A1.TICKS * PI / 16 + 5) + (n - A1.feder(s - (n - 1) * A1.TICK, 30, 13)) * PI / 16
	if x < 0 then
		local klemmt = weich((s - 2.7) / 1.1)
		return x, klemmt, r, dreh + klemmt * (0.014 * sin(t * 57) - 0.08)
	end
	return x, 0, r, dreh + 5 * (1 - (1 - min(1, x / 1.8)) ^ 3) - 0.08 * max(0, 1 - x * 8)
end
-- Konfetti: Kleine Böller knallen abwechselnd links und rechts, immer schneller, dann beide zugleich; Luftschlangen fliegen heraus, danach regnet es bunt
A1.PARTY, A1.KNALL = 6, 3.6
A1.PUFF = { 1.5, 2.1, 2.6, 3 }
-- Sekunden seit dem großen Knall, Runde und getanzte Schritte (jeder Böller stößt einen an)
function A1.party(t: number): (number, number, number)
	local r = floor(t / A1.PARTY)
	local s = t - r * A1.PARTY
	local schritt = r * 6 + 2 * (1 - A1.feder(s - A1.KNALL, 7, 3))
	for _, ab in A1.PUFF do schritt += 1 - A1.feder(s - ab, 11, 4.5) end
	return s - A1.KNALL, r, schritt
end
-- Schneegestöber: Es schneit ruhig, Wind kommt auf, eine Böe reißt alles herum, dann hängen die Flocken einen Augenblick still in der Luft
A1.SCHNEE, A1.STURM = 8, 4.2
-- Sekunden seit der Böe, Wind (0 … 1), Runde, Drehung des Windes und wie weit die Flocken gefallen sind
function A1.schnee(t: number): (number, number, number, number, number)
	local r = floor(t / A1.SCHNEE)
	local s = t - r * A1.SCHNEE
	local x = s - A1.STURM
	return x, if x < 1 then weich((s - 2.8) / 1.5) else 1 - weich((x - 1) / 0.9), r, r * 14.1 + 0.7 * s + 8.5 * weich((s - 3.2) / 2.9), r * 5.6 + s - 2.4 * weich(x / 2.7)
end
-- Herzklopfen: Das Herz schlägt immer schneller, hält den Atem an und macht dann einen einzigen, großen Schlag
A1.HERZ, A1.BUMM = 7, 5.4
A1.SCHLAEGE = { 0.3, 1.35, 2.25, 3, 3.6, 4.1, 5.4 }
-- Sekunden seit dem letzten Schlag und seine Nummer (7 = der große)
function A1.schlaege(t: number): (number, number)
	local s = t % A1.HERZ
	for i = 7, 1, -1 do
		if s >= A1.SCHLAEGE[i] then return s - A1.SCHLAEGE[i], i end
	end
	return s + A1.HERZ - A1.BUMM, 7
end
-- so stark leuchtet Schlag nr nach seit Sekunden: zwei Stöße kurz hintereinander, beim großen einer, der lange nachglüht
function A1.klopft(seit: number, nr: number): number
	if nr == 7 then return 1.5 * A1.schlag(seit, 1.3) end
	return A1.schlag(seit, 0.3) + 0.75 * A1.schlag(seit - 0.2, 0.34)
end
-- Anhalten vor dem großen Schlag (0 … 1) und wie weit alles gestiegen ist: mit jedem Schlag ein Stück
function A1.herz(t: number): (number, number)
	local r = floor(t / A1.HERZ)
	local s = t - r * A1.HERZ
	local hoch = r * 10.8 + 0.4 * s
	for i, ab in A1.SCHLAEGE do hoch += if i == 7 then 2 * weich((s - ab) / 0.9) else weich((s - ab) / 0.5) end
	return if s < A1.BUMM then weich((s - 4.4) / 0.6) else max(0, 1 - (s - A1.BUMM) * 12), hoch
end
-- Kirschblüten: Blüten schweben, dann sammelt ein Lufthauch sie zu einem Kranz, die große am Boden schließt sich; sie springt auf und der Kranz zerstiebt
A1.KIRSCHE, A1.SPRINGT = 9, 5.6
-- Sekunden seit dem Aufspringen, wie weit gesammelt und geschlossen (danach federt es über die Null), Runde und Drehung der Luft
function A1.kirsche(t: number): (number, number, number, number)
	local r = floor(t / A1.KIRSCHE)
	local s = t - r * A1.KIRSCHE
	local x = s - A1.SPRINGT
	return x, if x < 0 then weich((s - 3.2) / 1.9) else A1.feder(x, 6, 2.8), r, r * 10 + s * 0.44 + 6.04 * weich((s - 3.4) / 3.2)
end
BODEN["Staubwirbel"] = function(w: Bauer): (number) -> ()
	local sand, braun = w.f[1], w.f[2]
	-- unten geriffelter Sand, darüber die Arme des Wirbels
	local welleS: ((number, number) -> ())?, ringS: ((number, number) -> ())? = nil, nil
	local duene = w.siegel({ breit = 6, f = sand, h = 1.2, rang = 1, malen = function(st: Stift)
		grund(st, C(50, 34, 20), braun, 0.46)
		for i = 1, 2 do
			st.kurve(44, function(t: number): (number, number)
				local r = 0.42 + 0.2 * i + 0.03 * sin(t * 11 + i * 2) + 0.03 * sin(t * 3 + i)
				return cos(t) * r, sin(t) * r
			end, 0.012, misch(braun, sand, 0.3))
		end
		welleS = st.lichtwelle(0.94, misch(sand, WEISS, 0.3), 0.6)
		lichtreif(st, 0.95, 0.007, sand, misch(sand, WEISS, 0.5))
		ringS = st.laufring(0.018, misch(sand, WEISS, 0.6))
	end })
	local arme = w.siegel({ breit = 6, f = sand, h = 1.3, rang = 2, malen = function(st: Stift)
		for i = 0, 5 do
			spirale(st, i / 6 * ZWEI, 0.16, 0.9, 2.3, 0.026, misch(sand, braun, 0.3))
			if i % 2 == 0 then spirale(st, i / 6 * ZWEI + 0.24, 0.26, 0.84, 2.1, 0.01, misch(sand, WEISS, 0.5)) end
		end
	end })
	w.stapel(duene, 1)
	w.stapel(arme, 2)
	local puls = lagen(w, {}, 6, sand)
	w.immer(function(t)
		local x, sog, r = A1.staub(t)
		local s = x + A1.BOE
		local knall = A1.schlag(x, 1.3)
		w.leg(duene, CF(0, HOEHE, 0) * W(0, 0.12 * t + 0.1 * A1.wackel(x, 9, 2.6), 0))
		w.hell(duene, 0.92 - 0.24 * sog + 0.9 * knall)
		-- die Arme drehen mit den Windfäden, der Knall wirft sie ein Stück zurück
		w.leg(arme, CF(0, HOEHE + 0.035, 0) * W(0, -(r * 14 + s * 1.1 + 7.4 * weich((s - 1.9) / 2.7)) + 0.4 * A1.wackel(x, 6, 2.4), 0))
		w.hell(arme, 0.8 + 0.35 * sog + 0.8 * knall)
		A1.lauf(welleS, x, 0.8, 0.1, 1, 0.25)
		A1.lauf(ringS, x - 0.08, 0.7, 0.15, 0.94, 0.1)
	end)
	return puls
end
BODEN["Seifenblasen"] = function(w: Bauer): (number) -> ()
	local blau, rosa = w.f[1], w.f[2]
	-- zwei Netze aus schillernden Kreisen gleiten gegeneinander, darunter wandert ein Farbschleier wie auf Seifenlauge
	local film: ((number, number) -> ())?, welleS: ((number, number) -> ())? = nil, nil
	local setzen: { (number, number) -> () } = {}
	local lauge = w.siegel({ breit = 5.8, f = blau, h = 1.35, rang = 1, malen = function(st: Stift)
		grund(st, C(40, 60, 110), blau, 0.32)
		film = st.schatten(0.93, C(38, 48, 92))
		welleS = st.lichtwelle(0.94, misch(blau, WEISS, 0.4), 0.5)
		for i = 0, 3 do
			local x, y = ort(i / 4 * ZWEI, 0.48)
			st.reif(0.42, 0.01, blau, 0.05, x, y)
		end
		lichtreif(st, 0.955, 0.007, rosa, WEISS)
		for i = 1, 2 do setzen[i] = st.laufring(if i == 1 then 0.016 else 0.008, if i == 1 then WEISS else rosa) end
	end })
	local schaum = w.siegel({ breit = 5.8, f = rosa, h = 1.4, rang = 2, malen = function(st: Stift)
		for i = 0, 3 do
			local x, y = ort((i + 0.5) / 4 * ZWEI, 0.48)
			st.reif(0.42, 0.01, rosa, 0.05, x, y)
		end
		for i = 0, 15 do
			local x, y = ort((i + 0.8 * zuf(i, 7)) / 16 * ZWEI, 0.8 + 0.07 * zuf(i, 9))
			local r = 0.02 + 0.045 * zuf(i, 2)
			st.reif(r, 0.008, WEISS, 0.1, x, y)
			st.punkt(x - r * 0.35, y + r * 0.35, r * 0.28, WEISS)
		end
	end })
	w.stapel(lauge, 1)
	w.stapel(schaum, 2)
	local puls = lagen(w, {}, 5.8, blau)
	w.immer(function(t)
		local x, r = A1.seife(t)
		local nass = x - 0.3 -- so lange fallen die Tropfen der großen Blase
		local naht = weich((x + 2.2) / 2) * (if x > 0 then max(0, 1 - x * 4) else 1)
		local schwappt = A1.wackel(nass, 8, 2)
		local seite: number = if r % 2 == 0 then 1 else -1
		w.leg(lauge, CF(0, HOEHE, 0) * W(0, 0.16 * t + 0.5 * sin(t * 0.45) + 0.12 * schwappt, 0))
		w.hell(lauge, 0.88 + 0.06 * sin(t * 1.7) - 0.16 * naht + 0.85 * A1.schlag(nass, 1.5))
		w.leg(schaum, CF(0.16 * schwappt * seite, HOEHE + 0.035, 0.05 * sin(t * 1.1)) * W(0, -0.2 * t - 0.45 * sin(t * 0.5 + 1) - 0.2 * schwappt, 0))
		w.hell(schaum, 0.86 + 0.08 * sin(t * 2.3) + 0.7 * A1.schlag(nass - 0.12, 1.3))
		if film then film(0.62 * sin(t * 0.7), 0.5 * cos(t * 0.53)) end
		A1.lauf(welleS, nass, 0.9, 0.1, 1, 0.3)
		for i, setz in setzen do A1.lauf(setz, nass - 0.16 * (i - 1), 0.85, 0.06, 0.94, 0.05) end
	end)
	return puls
end
BODEN["Glühwürmchen"] = function(w: Bauer): (number) -> ()
	local hell, gruen = w.f[1], w.f[2]
	local welleS: ((number, number) -> ())?, ringS: ((number, number) -> ())? = nil, nil
	-- zwei Blattkränze rascheln gegeneinander, in der Mitte zehn Blüten aus Licht
	local moos = w.siegel({ breit = 5.8, f = gruen, h = 1.25, rang = 1, malen = function(st: Stift)
		grund(st, C(8, 40, 14), gruen, 0.5)
		bluetenkranz(st, 16, 0.6, 0.93, C(20, 96, 34), C(96, 206, 64), 0, C(190, 255, 130), 0.16)
		welleS = st.lichtwelle(0.95, C(200, 255, 110), 0.5)
	end })
	local innen = w.siegel({ breit = 5.8, f = gruen, h = 1.3, rang = 2, malen = function(st: Stift)
		bluetenkranz(st, 16, 0.5, 0.8, C(12, 70, 28), C(74, 176, 58), PI / 16, C(150, 232, 104), -0.16)
		st.reif(0.44, 0.006, gruen, 0.3)
	end })
	local blueten = w.siegel({ breit = 5.8, f = hell, h = 1.9, rang = 2, malen = function(st: Stift)
		perlen(st, 10, 0.44, 0.026, hell, WEISS)
		ringS = st.laufring(0.012, C(236, 255, 170))
	end })
	w.stapel(moos, 1)
	w.stapel(innen, 2)
	w.stapel(blueten, 3)
	local puls = lagen(w, {}, 5.8, hell)
	w.immer(function(t)
		local x, takt, _, blinkt = A1.wurm(t)
		local wind = 0.1 * sin(t * 1.1) + 0.05 * sin(t * 2.7)
		w.leg(moos, CF(0, HOEHE, 0) * W(0, 0.1 * t + 0.4 * wind, 0))
		w.hell(moos, 0.92 - 0.37 * takt + (0.25 + 0.75 * takt) * blinkt)
		w.leg(innen, CF(0, HOEHE + 0.035, 0) * W(0, 0.1 * t - wind + 0.22 * A1.wackel(x, 8, 2.2), 0))
		w.hell(innen, 0.92 - 0.37 * takt + 0.8 * takt * blinkt)
		w.leg(blueten, CF(0, HOEHE + 0.07, 0) * W(0, -0.12 * t, 0))
		w.hell(blueten, 0.45 + 0.12 * sin(t * 2.6) + 0.9 * blinkt)
		A1.lauf(welleS, x, 1.1, 0.1, 1, 0.2)
		A1.lauf(ringS, x - 0.05, 0.9, 0.44, 0.94, 0.1)
	end)
	return puls
end
BODEN["Herbstlaub"] = function(w: Bauer): (number) -> ()
	local orange, rot, gelb = w.f[1], w.f[2], w.f[3]
	local welleS: ((number, number) -> ())?, ringS: ((number, number) -> ())? = nil, nil
	-- zwei Kränze aus Laub drehen gegeneinander; der Windstoß zeichnet seine Spur darüber
	local function laub(st: Stift, welche: number, aussen: number)
		for i = welche, 23, 2 do
			local a = i / 24 * ZWEI
			local x0, y0 = ort(a, 0.7)
			local x1, y1 = ort(a + 0.3, aussen)
			local f = ({ orange, rot, gelb })[i % 3 + 1]
			st.blatt(x0, y0, x1, y1, misch(f, SCHWARZ, 0.45), f, 0, misch(f, WEISS, 0.5))
			st.linie(x0, y0, x0 + (x1 - x0) * 0.86, y0 + (y1 - y0) * 0.86, 0.007, misch(f, WEISS, 0.35))
		end
	end
	local kranz = w.siegel({ breit = 6, f = orange, h = 1.25, rang = 1, malen = function(st: Stift)
		grund(st, C(58, 24, 8), orange, 0.45)
		welleS = st.lichtwelle(0.94, misch(gelb, orange, 0.4), 0.6)
		laub(st, 0, 0.95)
	end })
	local innen = w.siegel({ breit = 6, f = orange, h = 1.3, rang = 2, malen = function(st: Stift)
		laub(st, 1, 0.48)
		st.reif(0.7, 0.014, C(120, 62, 24))
		st.reif(0.7, 0.005, gelb)
	end })
	local spur = w.siegel({ breit = 6, f = gelb, h = 1.6, rang = 2, malen = function(st: Stift)
		for i = 0, 4 do spirale(st, i / 5 * ZWEI, 0.14, 0.92, 1.9 + 0.5 * zuf(i, 3), 0.012, misch(gelb, WEISS, 0.35)) end
		ringS = st.laufring(0.014, C(255, 230, 160))
	end })
	w.stapel(kranz, 1)
	w.stapel(spur, 2)
	w.stapel(innen, 3)
	local puls = lagen(w, {}, 6, orange)
	w.immer(function(t)
		local x, still, _, wind = A1.laub(t)
		local bebt = 0.014 * sin(t * 33) * (if x < 0 then weich((x + 1) / 0.9) else 0) -- das Laub raschelt schon, bevor der Wind da ist
		local weht = weich(x / 0.25) * (1 - weich((x - 0.9) / 1.2))
		w.leg(kranz, CF(0, HOEHE, 0) * W(0, -0.32 * wind + bebt, 0))
		w.hell(kranz, 0.92 - 0.17 * still + 0.65 * A1.schlag(x - 0.05, 2))
		if weht > 0 then w.leg(spur, CF(0, HOEHE + 0.035, 0) * W(0, -1.3 * wind, 0)) end
		w.hell(spur, weht)
		w.leg(innen, CF(0, HOEHE + 0.07, 0) * W(0, 0.24 * wind - bebt * 1.6 + 0.1 * A1.wackel(x - 1, 7, 2.4), 0))
		w.hell(innen, 0.92 - 0.17 * still + 0.65 * A1.schlag(x - 0.15, 2))
		A1.lauf(welleS, x, 1.1, 0.1, 1, 0.3)
		A1.lauf(ringS, x - 0.1, 1, 0.1, 0.94, 0.15)
	end)
	return puls
end
BODEN["Zahnräder"] = function(w: Bauer): (number) -> ()
	local stahl, kupfer = C(140, 196, 255), C(255, 150, 66)
	local welleS: ((number, number) -> ())?, ringS: ((number, number) -> ())? = nil, nil
	-- Uhrwerk: ein großes Rad und drei kleine, die in seinen inneren Kranz greifen
	local rad = w.siegel({ breit = 6.2, f = stahl, h = 1.35, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(14, 24, 44), stahl, 0.6)
		welleS = st.lichtwelle(0.86, C(255, 170, 90), 0.55)
		zahnkranz(st, 36, 0.88, 0.97, 0.014, stahl)
		lichtreif(st, 0.82, 0.008, stahl, WEISS)
		striche(st, 72, 0.76, 0.79, 0.006, misch(stahl, WEISS, 0.4), 6, 0.73)
		zahnkranz(st, 44, 0.66, 0.7, 0.009, misch(stahl, WEISS, 0.3))
	end })
	local kleine = {}
	for i = 1, 3 do
		kleine[i] = w.siegel({ breit = 2, f = kupfer, h = 1.4, fein = 70, rang = 1 + i // 2, malen = function(st: Stift)
			zahnkranz(st, 16, 0.8, 0.96, 0.03, kupfer)
			st.reif(0.62, 0.02, C(255, 206, 150))
			for j = 0, 5 do
				local x, y = ort(j / 6 * ZWEI, 0.4)
				st.reif(0.12, 0.016, kupfer, 0.1, x, y)
			end
			st.reif(0.16, 0.03, C(255, 226, 180))
		end })
	end
	-- Zeiger aus Licht: Er springt mit jedem Tick weiter
	local zeiger = w.siegel({ breit = 6.2, f = stahl, h = 1.9, fein = 56, rang = 2, malen = function(st: Stift)
		st.bogen(0.82, 0.018, WEISS, stahl, 0.3, 0)
		st.bogen(0.73, 0.01, C(255, 226, 180), kupfer, 0.22, 180)
		ringS = st.laufring(0.014, C(255, 226, 180))
	end })
	w.stapel(rad, 1)
	for i, k in kleine do w.stapel(k, 1 + i) end
	w.stapel(zeiger, 5)
	local puls = lagen(w, {}, 6.2, stahl)
	w.immer(function(t)
		local x, klemmt, _, dreh = A1.raeder(t)
		local ring, umlauf = -0.5 * dreh, 0.16 * dreh
		local knall = A1.schlag(x, 1.5)
		local glueht = klemmt * (0.35 + 0.2 * sin(t * 24))
		w.leg(rad, CF(0, HOEHE, 0) * W(0, ring, 0))
		w.hell(rad, 0.92 - 0.3 * klemmt + 0.65 * knall)
		for i, k in kleine do
			-- So schnell muss es sich drehen, damit seine 16 Zähne in die 44 des Kranzes greifen
			local a = i / 3 * ZWEI - umlauf
			w.leg(k, CF(cos(a) * 1.16, HOEHE + 0.05, sin(a) * 1.16) * W(0, 2.75 * ring + 1.75 * (a + PI / 2), 0))
			w.hell(k, 0.92 + glueht + 0.7 * knall)
		end
		w.leg(zeiger, CF(0, HOEHE + 0.09, 0) * W(0, -1.6 * dreh, 0))
		w.hell(zeiger, 0.8 - 0.3 * klemmt + 0.9 * knall)
		A1.lauf(welleS, x, 0.7, 0.1, 1, 0.35)
		A1.lauf(ringS, x - 0.05, 0.7, 0.12, 0.8, 0.05)
	end)
	return puls
end
BODEN["Konfetti"] = function(w: Bauer): (number) -> ()
	local welleS: ((number, number) -> ())?, ringS: ((number, number) -> ())? = nil, nil
	local function schlange(st: Stift, i: number)
		st.kurve(40, function(t: number): (number, number)
			local r = 0.88 + 0.05 * sin(t * 10 + i * PI / 2)
			return cos(t) * r, sin(t) * r
		end, 0.014, w.f[i + 1])
	end
	-- Tanzfläche aus zwei Scheiben: Jeder Böller stößt sie gegeneinander einen Schritt weiter
	local rund = w.siegel({ breit = 6, f = w.f[1], h = 1.25, rang = 1, malen = function(st: Stift)
		grund(st, C(44, 26, 70), w.f[3], 0.4)
		welleS = st.lichtwelle(0.94, C(255, 220, 140), 0.5)
		for i = 0, 2, 2 do schlange(st, i) end
		for i = 1, 26 do
			local x, y = ort(zuf(i, 1) * ZWEI, 0.18 + 0.56 * math.sqrt(zuf(i, 2)))
			local f, a, g = w.f[i % 4 + 1], zuf(i, 3) * ZWEI, 0.03
			if i % 3 == 0 then
				st.punkt(x, y, 0.022, f)
			else
				st.linie(x - cos(a) * g, y - sin(a) * g, x + cos(a) * g, y + sin(a) * g, 0.034, f)
			end
		end
	end })
	local stern = w.siegel({ breit = 6, f = w.f[2], h = 1.4, rang = 2, malen = function(st: Stift)
		for i = 1, 3, 2 do schlange(st, i) end
		vieleck(st, 8, 0.44, 0.009, WEISS)
		sternzug(st, 8, 3, 0.44, 0.012, w.f[2])
		ringS = st.laufring(0.02, w.f[1])
	end })
	w.stapel(rund, 1)
	w.stapel(stern, 2)
	local puls = lagen(w, {}, 6, w.f[3])
	w.immer(function(t)
		local x, _, schritt = A1.party(t)
		local s = x + A1.KNALL
		local knall = A1.schlag(x, 1.4)
		local puff = 0
		for _, ab in A1.PUFF do puff += A1.schlag(s - ab, 0.4) end
		w.leg(rund, CF(0, HOEHE, 0) * W(0, 0.18 * t + 0.26 * schritt, 0))
		w.hell(rund, 0.88 + 0.35 * puff + 0.8 * knall)
		w.leg(stern, CF(0, HOEHE + 0.035, 0) * W(0, -0.12 * t - 0.39 * schritt, 0))
		w.hell(stern, 0.88 + 0.45 * puff + 0.8 * knall)
		A1.lauf(welleS, x, 0.8, 0.1, 1, 0.35)
		-- ein kleiner Ring zu jedem Böller, ein großer zum Knall
		if x > 0 then
			A1.lauf(ringS, x, 0.8, 0.2, 0.93, 0.05)
		else
			local seit = 9
			for _, ab in A1.PUFF do if s > ab then seit = s - ab end end
			A1.lauf(ringS, seit, 0.36, 0.3, 0.5, 0.2)
		end
	end)
	return puls
end
BODEN["Schneegestöber"] = function(w: Bauer): (number) -> ()
	local eis = w.f[2]
	local welleS: ((number, number) -> ())?, ringS: ((number, number) -> ())? = nil, nil
	-- unten Eisfedern auf dunklem Eis, darüber der große Kristall, dazwischen treibt der Wind den Schnee
	local federn = w.siegel({ breit = 6.6, f = eis, h = 1.45, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, C(18, 46, 92), eis, 0.55)
		welleS = st.lichtwelle(0.94, C(210, 240, 255), 0.55)
		-- zwischen den Armen stehen Eisfedern, je eine lange und zwei kurze
		for i = 0, 5 do
			for d = -1, 1 do
				local a = (i + 0.5) / 6 * ZWEI + d * 0.17
				local x0, y0 = ort(a, if d == 0 then 0.4 else 0.6)
				local x1, y1 = ort(a, if d == 0 then 0.9 else 0.84)
				lanze(st, x0, y0, x1, y1, if d == 0 then 0.055 else 0.032, C(226, 246, 255), C(70, 150, 236))
			end
		end
		lichtreif(st, 0.955, 0.007, eis, WEISS)
		for i = 0, 11 do
			local x, y = ort(i / 12 * ZWEI, 0.9)
			for j = 0, 2 do
				local a = j / 3 * PI
				st.linie(x - cos(a) * 0.036, y - sin(a) * 0.036, x + cos(a) * 0.036, y + sin(a) * 0.036, 0.007, WEISS)
			end
		end
	end })
	local stern = w.siegel({ breit = 6.6, f = eis, h = 1.5, fein = 60, rang = 1, malen = function(st: Stift)
		if st.grob then grund(st, C(18, 46, 92), eis, 0.55) end
		eisstern(st, 0.9, 0.014, WEISS, eis, 0)
		vieleck(st, 6, 0.3, 0.011, WEISS, PI / 6)
		vieleck(st, 6, 0.2, 0.008, eis, 0)
	end })
	local wehe = w.siegel({ breit = 6.6, f = eis, h = 1.6, rang = 2, malen = function(st: Stift)
		for i = 0, 6 do spirale(st, i / 7 * ZWEI, 0.3 + 0.2 * zuf(i, 5), 0.93, -1.1 - 0.7 * zuf(i, 6), 0.012 + 0.016 * zuf(i, 7), C(232, 248, 255)) end
		ringS = st.laufring(0.018, WEISS)
	end })
	w.stapel(federn, 1)
	w.stapel(wehe, 2)
	w.stapel(stern, 3)
	local puls = lagen(w, {}, 6.6, C(110, 180, 255))
	w.immer(function(t)
		local x, wind, r, dreh = A1.schnee(t)
		local knall = A1.schlag(x, 2)
		local ruht = max(0, x - 1.6) * max(0, 3.8 - x) * 0.1 -- nach der Böe glitzert der Kristall noch einmal
		w.leg(federn, CF(0, HOEHE, 0) * W(0, (r + 1 - A1.feder(x - 0.12, 5, 2.4)) * PI / 3, 0)) -- die Federn kommen schwerfällig hinterher
		w.hell(federn, 0.9 - 0.16 * wind + 0.7 * knall)
		if wind > 0 then w.leg(wehe, CF(0, HOEHE + 0.035, 0) * W(0, 1.1 * dreh, 0)) end
		w.hell(wehe, wind)
		-- Der Kristall ächzt gegen den Wind, dann reißt ihn die Böe um einen Arm weiter
		w.leg(stern, CF(0, HOEHE + 0.07, 0) * W(0, (r + 1 - A1.feder(x, 7, 2.6)) * PI / 3 - 0.07 * (if x < 0 then wind else max(0, 1 - x * 6)) + 0.03 * sin(t * 0.9), 0))
		w.hell(stern, 0.9 + 0.08 * sin(t * 1.8) + 0.8 * knall + ruht)
		A1.lauf(welleS, x, 1, 0.1, 1, 0.2)
		A1.lauf(ringS, x - 0.06, 0.9, 0.1, 0.94, 0.05)
	end)
	return puls
end
-- Herzform mit der Spitze nach innen, Mitte in (Winkel a, Radius r)
local function herzlinie(st: Stift, a: number, r: number, g: number, dick: number, f: Color3)
	local mx, my = ort(a, r)
	local ax, ay = cos(a), sin(a)
	st.kurve(24, function(t: number): (number, number)
		local x, y = 16 * sin(t) ^ 3 / 17, (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t) + 2.5) / 17
		return mx + (ax * y - ay * x) * g, my + (ay * y + ax * x) * g
	end, dick, f)
end
BODEN["Herzklopfen"] = function(w: Bauer): (number) -> ()
	local rot, rosa = w.f[1], w.f[2]
	local welleS: ((number, number) -> ())? = nil
	local setzen: { (number, number) -> () } = {}
	-- außen acht große Herzen, innen und am Rand kleine: Das Licht läuft mit jedem Schlag von innen nach außen
	local kranz = w.siegel({ breit = 6.4, f = rosa, h = 1.35, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(70, 4, 34), rot, 0.55)
		welleS = st.lichtwelle(0.94, C(255, 70, 130), 0.6)
		for i = 0, 7 do
			local a = i / 8 * ZWEI
			herzlinie(st, a, 0.6, 0.27, 0.034, C(196, 20, 76))
			herzlinie(st, a, 0.6, 0.27, 0.011, C(255, 206, 222))
		end
		lichtreif(st, 0.955, 0.008, rot, rosa)
		flechtwerk(st, 0.9, 0.018, 24, 2, 0.005, rosa, WEISS)
	end })
	local innen = w.siegel({ breit = 6.4, f = rosa, h = 1.45, fein = 60, rang = 2, malen = function(st: Stift)
		for i = 0, 7 do
			local a = i / 8 * ZWEI
			herzlinie(st, a, 0.62, 0.15, 0.011, rosa)
			herzlinie(st, a + PI / 8, 0.8, 0.07, 0.026, rosa)
		end
		perlen(st, 8, 0.26, 0.018, rot, WEISS)
		for i = 1, 2 do setzen[i] = st.laufring(if i == 1 then 0.014 else 0.009, if i == 1 then C(255, 220, 232) else rosa) end
	end })
	w.stapel(kranz, 1)
	w.stapel(innen, 2)
	local puls = lagen(w, {}, 6.4, rot)
	w.immer(function(t)
		local halt, hoch = A1.herz(t)
		local seit, nr = A1.schlaege(t)
		-- mit jedem Schlag rückt der Kranz ein Stück weiter
		local dreh = 0.075 * hoch
		w.leg(kranz, CF(0, HOEHE, 0) * W(0, dreh, 0))
		w.hell(kranz, 0.86 - 0.36 * halt + 0.55 * A1.klopft(seit - 0.1, nr))
		w.leg(innen, CF(0, HOEHE + 0.035, 0) * W(0, dreh, 0))
		w.hell(innen, 0.84 - 0.3 * halt + 0.7 * A1.klopft(seit, nr))
		if nr == 7 then
			A1.lauf(welleS, seit, 1.1, 0.1, 1, 0.1)
			for i, setz in setzen do A1.lauf(setz, seit - 0.14 * (i - 1), 1, 0.08, 0.94, 0) end
		else
			A1.lauf(welleS, seit, 0.5, 0.1, 0.7, 0.55)
			for i, setz in setzen do A1.lauf(setz, seit - 0.2 * (i - 1), 0.4, 0.08, 0.5, 0.3) end
		end
	end)
	return puls
end
BODEN["Kirschblüten"] = function(w: Bauer): (number) -> ()
	local rosa, hell = w.f[1], w.f[2]
	local welleS: ((number, number) -> ())?, ringS: ((number, number) -> ())? = nil, nil
	local function kranz(st: Stift, x: number, y: number, g: number, ab: number, tief: Color3, oben: Color3)
		for i = 0, 4 do
			local a = ab + i / 5 * ZWEI
			local ax, ay = cos(a), sin(a)
			for d = -1, 1, 2 do -- zwei Hälften: so bekommt das Blatt seine Kerbe
				local b = a + d * 0.2
				st.blatt(x + ax * 0.1 * g, y + ay * 0.1 * g, x + cos(b) * g, y + sin(b) * g, tief, oben, 0, C(255, 226, 238))
			end
		end
	end
	local function faeden(st: Stift, x: number, y: number, g: number, ab: number)
		for i = 0, 9 do
			local a = ab + i / 10 * ZWEI
			local l = if i % 2 == 0 then 0.42 else 0.3
			st.linie(x, y, x + cos(a) * l * g, y + sin(a) * l * g, 0.02 * g, C(255, 120, 160))
			st.punkt(x + cos(a) * l * g, y + sin(a) * l * g, 0.035 * g, C(255, 226, 140))
		end
		st.punkt(x, y, 0.09 * g, C(214, 40, 100))
	end
	local unten = w.siegel({ breit = 6.4, f = rosa, h = 1.2, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(72, 10, 44), rosa, 0.5)
		welleS = st.lichtwelle(0.94, C(255, 150, 196), 0.55)
		lichtreif(st, 0.955, 0.007, C(255, 110, 170), hell)
		st.kurve(40, function(t: number): (number, number)
			local r = 0.79 + 0.03 * sin(t * 10)
			return cos(t) * r, sin(t) * r
		end, 0.016, C(120, 60, 54))
		for i = 0, 4 do
			local x, y = ort((i + 0.5) / 5 * ZWEI, 0.79)
			kranz(st, x, y, if st.grob then 0.16 else 0.15, i, C(206, 40, 104), C(255, 176, 206))
			if not st.grob then faeden(st, x, y, 0.15, i) end
		end
		kranz(st, 0, 0, 0.66, 0, C(176, 24, 88), C(246, 138, 182))
		ringS = st.laufring(0.012, hell)
	end })
	-- die große Blüte hat zwei Kränze: Liegen sie übereinander, ist sie zu; beim Aufspringen fächern sie sich auf
	local oben = w.siegel({ breit = 6.4, f = rosa, h = 1.25, fein = 60, rang = 1, malen = function(st: Stift)
		kranz(st, 0, 0, 0.58, 0, C(214, 44, 108), C(255, 190, 214))
		faeden(st, 0, 0, 0.6, 0)
	end })
	w.stapel(unten, 1)
	w.stapel(oben, 2)
	local puls = lagen(w, {}, 6.4, rosa)
	w.immer(function(t)
		local x, zu = A1.kirsche(t)
		local dreh = 0.16 * t + 0.12 * sin(t * 0.7)
		local knall = A1.schlag(x, 1.9)
		local bebt = if x < 0 then 0.02 * weich((x + 0.6) / 0.5) * sin(t * 41) else 0
		w.leg(unten, CF(0, HOEHE, 0) * W(0, dreh + (1 - zu) * PI / 10 + bebt, 0))
		w.hell(unten, 0.94 - 0.26 * clamp(zu, 0, 1) + 0.7 * knall)
		w.leg(oben, CF(0, HOEHE + 0.05, 0) * W(0, dreh - (1 - zu) * PI / 10 - bebt, 0))
		w.hell(oben, 0.94 - 0.18 * clamp(zu, 0, 1) + 0.7 * knall)
		A1.lauf(welleS, x, 1.2, 0.15, 1, 0.15)
		A1.lauf(ringS, x - 0.08, 1, 0.3, 0.94, 0.05)
	end)
	return puls
end

-- ---------- gewöhnlich ----------
BAU["Staubwirbel"] = function(w: Bauer)
	local sand, braun = w.f[1], w.f[2]
	fleck(w, { sand, braun }, 5.4, 0.3)
	local puls = BODEN["Staubwirbel"](w)
	-- Staub quillt am Fuß des Wirbels auf und wandert mit ihm
	local fuss = w.punkt(V(0, 0.4, 0))
	local staub = w.quelle({ b = "rauch", f = { misch(sand, WEISS, 0.3), sand, braun }, r = 20, l = { 0.6, 1.1 }, v = { 0.8, 2.6 }, g = { 0.35, 0.95, 1.4 }, d = { 1, 0.5, 0.7, 1 }, glut = 0.25, h = 1.2, dreh = { 90, 180 }, streu = 62, bremse = 1, an = fuss, rang = 1 })
	local dunst = nebel(w, { misch(sand, WEISS, 0.2), sand, braun }, 5.6, 0.5, 0.25)
	-- der Wirbel: Windfäden steigen darin auf, unten eng, oben weit
	for i = 1, 6 do
		w.band({ f = { misch(sand, WEISS, 0.4), sand, braun }, breit = 0.1 + 0.08 * zuf(i, 3), leben = 0.55, h = 1.4, glut = 0.5, d = { 0, 0.25, 1 }, rang = if i <= 2 then 1 elseif i <= 4 then 2 else 3 }, function(t)
			local x, sog, r, dreh = A1.staub(t)
			local mal, hell, danach = 1, 1, 0
			if x >= 0.45 then -- der nächste kommt klein aus dem Boden
				danach, sog = 1, 0
				hell = weich((x - 0.45) / 0.9)
				mal = 0.3 + 0.7 * hell
			elseif x >= 0 then -- auseinandergerissen
				sog, mal, hell = 1, 1 + 1.7 * x, 1 - x / 0.45
			end
			local auf = t * 0.75 + i / 6
			local k = auf % 1
			local p = kreis(dreh + i * 1.05, (0.24 + 0.72 * sog + (0.6 + 0.65 * sog) * k ^ 1.4) * mal, 0.12 + (1.8 + 2.5 * sog) * k * min(1, mal))
			return p + A1.staubort(t, x, sog), (r + danach) * 97 + floor(auf), hell * min(1, k * 8, (1 - k) * 5)
		end)
	end
	-- Sandkörner fliegen mit
	local koerner = w.quelle({ b = "schein", f = { misch(sand, WEISS, 0.4), sand }, r = 24, l = { 0.6, 1.2 }, v = { 1, 3.8 }, g = { 0.14, 0.12, 0 }, gs = 0.5, d = { 0, 0, 1 }, h = 2.2, streu = 34, auf = -2.4, form = "Disc", rand = true, mass = V(3.2, 0.1, 3.2), ort = V(0, 0.2, 0) })
	local ring = welle(w, { sand, braun }, 1.2, 7, 0, 0.9, 1.2)
	local war = 0
	w.immer(function(t)
		local x, sog = A1.staub(t)
		w.setz(fuss, A1.staubort(t, x, sog) + V(0, 0.4, 0))
		if A1.um(war, t, A1.STAUB, A1.BOE) then
			w.stoss(ring, 1)
			w.stoss(staub, 16)
			w.stoss(dunst, 7)
			w.stoss(koerner, 34)
			puls(1)
		end
		war = t
	end)
end
BAU["Seifenblasen"] = function(w: Bauer)
	local blau, rosa = w.f[1], w.f[2]
	local licht = schein(w, { blau, rosa }, 5.6, 0.2)
	fleck(w, { blau, rosa }, 5, 0.28)
	local puls = BODEN["Seifenblasen"](w)
	local ort = w.punkt()
	local ring = w.quelle({ b = "reif", f = { WEISS, rosa }, r = 0, l = { 0.35 }, g = { 0.6, 2.1 }, d = { 0, 1 }, h = 3, an = ort, rang = 2 })
	local tropfen = w.quelle({ b = "schein", f = { WEISS, blau, rosa }, r = 0, l = { 0.35, 0.75 }, v = { 1.4, 4 }, g = { 0.14, 0.1, 0 }, h = 4, streu = 180, auf = -9, an = ort, rang = 2 })
	-- viele kleine Blasen
	local kleine = w.quelle({ b = "reif", f = { WEISS, blau, rosa }, r = 13, l = { 1.6, 2.8 }, v = { 0.7, 1.7 }, g = { 0.1, 0.34, 0.4 }, gs = 0.5, d = { 0.6, 0, 0.1, 1 }, h = 2.6, dreh = 40, streu = 12, form = "Disc", mass = V(4.6, 0.2, 4.6), ort = V(0, 0.3, 0), rang = 1 })
	local function blase(gr: number, a: Color3, b: Color3): Gruppe
		local h = w.hub()
		w.dran(h, "k", V(gr, gr, gr), CF(), a, GLAS, 0.62)
		w.dran(h, "k", V(gr, gr, gr) * 1.04, CF(), b, FELD, 0.1)
		w.dran(h, "e", V(0.3, 0.16, 0.06) * gr, CF(-0.2 * gr, 0.25 * gr, -0.36 * gr) * W(-0.6, -0.5, 0.7), WEISS, NEON, 0.05)
		w.dran(h, "e", V(0.12, 0.08, 0.04) * gr, CF(0.22 * gr, -0.26 * gr, -0.36 * gr), WEISS, NEON, 0.3)
		return h
	end
	-- die kleinen: Jede dritte platzt unterwegs, die übrigen stürzen am Ende in die große
	local allein, zusammen = 0, 0
	for j = 1, if w.stufe >= 3 then 7 elseif w.stufe == 2 then 4 else 2 do
		local gr = 0.46 + zuf(j) * 0.5
		local b = blase(gr, if j % 2 == 0 then blau else rosa, if j % 2 == 0 then rosa else blau)
		local ab, dauer = 5.15 + 0.3 * (j - 1), 0
		local fliesst = j % 3 ~= 0
		if fliesst then
			zusammen += 1
			dauer = A1.FLIESST[zusammen] + A1.SEIFE - ab
		else
			allein += 1
			dauer = 0.9 + 0.8 * allein + A1.SEIFE - ab
		end
		local weit, da, war = 1.5 + zuf(j, 5) * 0.8, true, 0
		w.immer(function(t)
			local r = floor((t - ab) / A1.SEIFE)
			local x = t - ab - r * A1.SEIFE
			local u = x / dauer
			if A1.um(war, t, A1.SEIFE, ab + dauer) then
				if not fliesst then w.setz(ort, b.lage.Position) end
				w.stoss(ring, 1)
				w.stoss(tropfen, if fliesst then 3 else 9)
			end
			war = t
			if u >= 1 then
				if da then w.blass(b, 1) end
				da = false
				return
			end
			if not da then w.blass(b, 0) end
			da = true
			-- löst sich vom Boden, wird schneller und pendelt dabei
			local frei = kreis(j * 2.4 + r * 1.7 + 0.5 * x + 0.3 * sin(x * 1.9 + j), weit * (0.75 + 0.25 * weich(u * 3)) + 0.16 * sin(x * 2.6 + j), 0.3 + 3.9 * (0.35 * u + 0.65 * u * u) + 0.12 * sin(x * 3.1 + j))
			if fliesst then frei = frei:Lerp(A1.blase(t, r + 1), clamp((u - 0.62) / 0.38, 0, 1) ^ 2.4) end
			w.stell(b, CF(frei) * W(0, PI, 0.4 * sin(x * 1.7 + j)))
			w.mal(b, 1 - A1.feder(x, 7, 3.4))
		end)
	end
	local gross = blase(1.75, blau, rosa)
	local war, da = 0, true
	w.immer(function(t)
		local x, r = A1.seife(t)
		local s = x + A1.PLATZT
		w.stark(licht, 0.8 + 0.4 * weich((s - 2.8) / 1.6) * (if x > 0 then max(0, 1 - x * 2) else 1) + 0.9 * A1.schlag(x, 0.8))
		local an = x < 0 and s > A1.FLIESST[1]
		if an ~= da then w.blass(gross, if an then 0 else 1) end
		da = an
		if an then
			-- jede kleine gibt ihr einen Schubs; am Ende schwillt sie an und zittert
			local mal = 0.28 + 0.1 * weich((x + 0.7) / 0.7) + 0.035 * weich((x + 0.5) / 0.4) * sin(t * 47)
			for _, ab in A1.FLIESST do
				if s > ab then mal += 0.13 * (1 - A1.feder(s - ab, 11, 3)) end
			end
			w.stell(gross, CF(A1.blase(t, r)) * W(0.05 * sin(t * 3), PI, 0.3 * sin(t * 1.5)))
			w.mal(gross, mal)
			w.setz(ort, A1.blase(t, r))
		end
		if A1.um(war, t, A1.SEIFE, A1.PLATZT) then
			w.stoss(ring, 3)
			w.stoss(tropfen, 30)
			puls(0.6)
		elseif A1.um(war, t, A1.SEIFE, A1.PLATZT + 0.32) then
			w.stoss(kleine, 14) -- wo die Tropfen in die Lauge fallen, schäumt es
			puls(1)
		end
		war = t
	end)
end
BAU["Glühwürmchen"] = function(w: Bauer)
	local hell, gruen = w.f[1], w.f[2]
	fleck(w, { hell, gruen }, 5, 0.26)
	local puls = BODEN["Glühwürmchen"](w)
	local licht = schein(w, { gruen }, 5.4, 0.16)
	for i = 1, 10 do
		local a, b, c, r = 0.5 + zuf(i, 1) * 0.6, 0.4 + zuf(i, 2) * 0.6, zuf(i, 3) * ZWEI, 1.7 + zuf(i, 4) * 0.9
		local d: number = if i % 3 == 0 then -1 else 1
		w.band({ f = { misch(hell, WEISS, 0.25), hell, gruen }, breit = 0.07, leben = 0.7, h = 1.5, kopf = 0.7, d = { 0.1, 0.5, 1 }, rang = if i <= 3 then 1 elseif i <= 6 then 2 else 3 }, function(t)
			local x, takt, _, blinkt = A1.wurm(t)
			-- Insekten fliegen in Schüben: huschen, stehen bleiben, weiterhuschen
			local wi = c + d * (t * a + 0.75 * sin(t * a * 1.2 + i))
			local p = kreis(wi, r + 0.35 * sin(t * 1.3 + i), 2.7 + 1.7 * sin(t * b * 1.1 + i * 1.7) + 0.16 * sin(t * 4 + i))
			local allein = 0.12 + 0.88 * clamp(0.5 + 1.3 * sin(t * 2.1 + i * 1.9), 0, 1) -- jedes blinkt für sich
			if takt > 0 then
				-- im Takt sitzt jedes auf seiner Blüte; mit dem Aufleuchten wirbeln sie zusammen hoch
				local auf = clamp(x / 1.5, 0, 1)
				auf = auf * auf * (2 - auf)
				local sitz = kreis(i / 10 * ZWEI + 0.12 * t + 5 * auf, 1.28 + 1.1 * auf, 0.42 + 0.05 * sin(t * 6 + i) + 4 * auf)
				p = p:Lerp(sitz, takt)
				allein += (0.1 + 0.9 * blinkt - allein) * takt
			end
			return p, 0, allein
		end)
	end
	local glut = w.quelle({ b = "schein", f = { hell, gruen }, r = 14, l = { 1.4, 2.4 }, v = { 0.2, 0.7 }, g = { 0, 0.12, 0 }, d = { 0 }, h = 3, streu = 40, form = "Box", mass = V(5, 3, 5), ort = V(0, 1.8, 0) })
	local war = 0
	w.immer(function(t)
		local _, takt, _, blinkt = A1.wurm(t)
		w.stark(licht, 0.8 + (0.3 + 1.1 * takt) * blinkt)
		if A1.um(war, t, A1.WURM, A1.LEUCHTET) then
			w.stoss(glut, 24)
			puls(1)
		end
		war = t
	end)
end
BAU["Herbstlaub"] = function(w: Bauer)
	local orange, rot, gelb = w.f[1], w.f[2], w.f[3]
	local licht = schein(w, { orange, rot }, 5.8, 0.2)
	fleck(w, { gelb, orange }, 5.6, 0.3)
	local puls = BODEN["Herbstlaub"](w)
	-- Blätter: Der Wind reißt sie im Bogen hoch, dann schaukeln sie herab und bleiben liegen, bis der nächste kommt
	local blaetter = {}
	for i = 1, 11 do
		local satt = ({ rot, orange, misch(gelb, orange, 0.3) })[i % 3 + 1]
		local zeig = figur(w, 0.86 + 0.42 * zuf(i, 1), satt, 1.35, if i <= 3 then 1 elseif i <= 7 then 2 else 3, function(st: Stift) ahornblatt(st, misch(satt, C(255, 240, 170), 0.6), satt, misch(satt, C(70, 8, 0), 0.5)) end)
		table.insert(blaetter, { zeig = zeig, i = i, ab = A1.WIND + 0.045 * i, hoch = 2.7 + 2.3 * zuf(i, 2), dauer = 3 + 2.4 * zuf(i, 3), r = 1.5 + 1.1 * zuf(i, 4), dr = if i % 2 == 0 then 1 else -1, takt = 2.5 + 0.9 * zuf(i, 5) })
	end
	w.immer(function(t)
		local x, still, _, wind = A1.laub(t)
		w.stark(licht, 0.9 - 0.3 * still + 0.8 * A1.schlag(x, 1.4))
		for _, b in blaetter do
			local i = b.i
			local u = (t - b.ab) % A1.LAUB
			local auf = 1 - (1 - min(1, u / 1.3)) ^ 2
			local fall = clamp((u - 1.15) / b.dauer, 0, 1)
			if fall >= 1 and u <= 7 then -- liegt still
				b.zeig(kreis(i * 2.4 + wind, b.r, 0.26), 0, b.dr * (i * 70 + 360), 1.15)
				continue
			end
			local frei = weich(fall * 6) * (1 - weich((fall - 0.88) / 0.12)) -- so frei schaukelt es
			local liegt = 1 - weich(u / 0.35) + weich((fall - 0.9) / 0.1)
			local pendel = sin(u * b.takt + i)
			local rasch = if u > 7 then (u - 7) * sin(t * 37 + i * 2) else 0
			b.zeig(kreis(i * 2.4 + wind + 0.24 * pendel * frei, b.r - 0.3 * auf * (1 - fall) + 0.25 * pendel * frei, 0.26 + b.hoch * auf * (1 - fall) + 0.2 * (1 - 2 * pendel * pendel) * frei + 0.03 * rasch),
				0, b.dr * (i * 70 + 360 * weich(u / 1.8) + 55 * cos(u * b.takt + i) * frei) + 5 * rasch, 1.15 * liegt + 0.9 * sin(u * b.takt * 0.8 + i * 1.9) * (1 - liegt))
		end
	end)
	-- der Wind, der sie trägt: In Ruhe schleicht er über den Boden, dann schraubt er sich hoch
	for i = 1, 4 do
		w.band({ f = { misch(gelb, WEISS, 0.4), orange, rot }, breit = 0.08, leben = 0.7, h = 1.5, d = { 0.1, 0.4, 1 }, rang = if i <= 1 then 1 elseif i <= 2 then 2 else 3 }, function(t)
			local x, _, r, wind = A1.laub(t)
			local q = x - 0.12 * i
			if q < 0 or q > 2.1 then
				return kreis(1.35 * t + i * 1.57 + 0.5 * sin(t + i), 2.1 + 0.3 * sin(t * 0.8 + i), 0.4 + 0.2 * sin(t * 1.3 + i * 2)), r * 2 + (if q > 0 then 2 else 0), 0.35 * (if q > 0 then weich((q - 2.1) / 0.8) else weich(-q / 0.4))
			end
			local k = q / 2.1
			return kreis(1.7 * wind + i * 1.57, 1.5 + 1.1 * k, 0.3 + 4.9 * k ^ 1.3), r * 2 + 1, min(1, k * 8, (1 - k) * 4)
		end)
	end
	local glut = w.quelle({ b = "schein", f = { gelb, orange }, r = 18, l = { 1, 2 }, v = { 0.2, 0.8 }, g = { 0, 0.12, 0 }, d = { 0 }, h = 3.4, streu = 60, form = "Cylinder", mass = V(5, 4.6, 5), ort = V(0, 2.6, 0) })
	local war = 0
	w.immer(function(t)
		if A1.um(war, t, A1.LAUB, A1.WIND) then
			w.stoss(glut, 26)
			puls(0.8)
		end
		war = t
	end)
end
-- Zahnrad aus Licht: Zahnkranz, Speichen, Nabe
local function zahnrad(st: Stift, zaehne: number, f: Color3, hell: Color3)
	st.schein(1.15, f, 0.68)
	st.reif(0.8, 0.045, f)
	st.reif(0.68, 0.014, hell)
	st.reif(0.24, 0.035, f)
	st.punkt(0, 0, 0.09, hell)
	for i = 1, zaehne do
		local a = i / zaehne * ZWEI
		st.linie(cos(a) * 0.82, sin(a) * 0.82, cos(a) * 0.97, sin(a) * 0.97, 1.5 / zaehne, f)
	end
	for i = 1, 6 do
		local a = i / 6 * ZWEI
		st.linie(cos(a) * 0.26, sin(a) * 0.26, cos(a) * 0.68, sin(a) * 0.68, 0.04, f)
	end
end
BAU["Zahnräder"] = function(w: Bauer)
	local stahl, kupfer = C(140, 196, 255), C(255, 150, 66)
	local licht = schein(w, { C(110, 160, 220), C(60, 90, 150) }, 5.8, 0.22)
	fleck(w, { kupfer }, 5, 0.26)
	local puls = BODEN["Zahnräder"](w)
	-- hinter dem Rücken ein großes Rad, in das zwei kleine greifen; ein viertes dreht sich unter den Füßen
	local gross = w.siegel({ breit = 4.4, f = stahl, h = 1.5, beide = true, rang = 1, malen = function(st: Stift) zahnrad(st, 16, stahl, misch(stahl, WEISS, 0.6)) end })
	local kleine = {}
	for i = 1, 2 do
		kleine[i] = { k = w.siegel({ breit = 2.2, f = kupfer, h = 1.6, beide = true, rang = 2, malen = function(st: Stift) zahnrad(st, 8, kupfer, C(255, 226, 180)) end }), a = if i == 1 then 0.5 else PI - 0.5 }
	end
	local ORT = CF(0, 3.2, 1.3) * W(PI / 2, 0, 0)
	local r = 3.02
	-- Funken, wo die Räder ineinander greifen: Sie sprühen, solange es klemmt
	local funken = {}
	for i, k in kleine do
		funken[i] = w.quelle({ b = "schein", f = { WEISS, kupfer, C(255, 90, 20) }, r = 13, l = { 0.25, 0.6 }, v = { 2, 6.5 }, g = { 0.14, 0.1, 0 }, d = { 0, 0, 1 }, h = 5, lang = { 1.2, 0.4 }, streu = 70, auf = -12, ort = V(cos(k.a) * 2.05, 3.2 - sin(k.a) * 2.05, 1.3), rang = 2 })
		w.menge(funken[i], 0)
	end
	local glimmt = w.quelle({ b = "schein", f = { kupfer, C(255, 90, 20) }, r = 12, l = { 1, 2 }, v = { 0.6, 1.8 }, g = { 0.1, 0.08, 0 }, d = { 0, 0, 1 }, h = 4, streu = 20, form = "Disc", rand = true, mass = V(4.8, 0.1, 4.8), ort = V(0, 0.2, 0) })
	local war = 0
	w.immer(function(t)
		local x, klemmt, _, a = A1.raeder(t)
		local knall = A1.schlag(x, 1.5)
		w.leg(gross, ORT * W(0, a, 0))
		w.hell(gross, 0.95 - 0.25 * klemmt + 0.7 * knall)
		for _, k in kleine do
			-- Zahn auf Lücke: Der kleine dreht doppelt so schnell und andersherum
			w.leg(k.k, ORT * CF(cos(k.a) * r, 0.02, sin(k.a) * r) * W(0, PI / 8 - 2 * (k.a + PI / 2 + a) - k.a - PI * 1.5, 0))
			w.hell(k.k, 0.95 + klemmt * (0.3 + 0.2 * sin(t * 24)) + 0.7 * knall)
		end
		w.stark(licht, 0.9 - 0.3 * klemmt + 0.9 * knall)
		if A1.um(war, t, A1.RAD, 2.9) then
			for _, q in funken do w.menge(q, 1.6) end
		elseif A1.um(war, t, A1.RAD, A1.LOEST) then
			for _, q in funken do
				w.stoss(q, 22)
				w.menge(q, 0)
			end
			w.stoss(glimmt, 16)
			puls(0.9)
		end
		war = t
	end)
end
BAU["Konfetti"] = function(w: Bauer)
	local WENDE = { 0.85, -0.85, 0.85, -0.85, 0.85, -0.85 }
	local licht = schein(w, { w.f[1], w.f[3] }, 5.6, 0.16)
	local puls = BODEN["Konfetti"](w)
	local boeller: { { any } }, regen: { any } = { {}, {} }, {}
	for i, f in w.f do
		-- Schnipsel, die sich beim Fallen überschlagen
		regen[i] = w.quelle({ b = "quadrat", f = { f }, r = 3.6, l = { 2, 2.9 }, v = { -0.5, 0 }, g = { 0.24, 0.24, 0.2 }, gs = 0.3, d = { 0, 0, 0, 1 }, h = 1.5, glut = 0.35, wende = WENDE, dreh = 200, auf = -1.1, streu = 20, form = "Disc", mass = V(4.6, 0.1, 4.6), ort = V(0, 5.4, 0), rang = if i <= 2 then 1 else 2 })
		-- die Böller links und rechts
		for z = 1, 2 do
			boeller[z][i] = w.quelle({ b = "quadrat", f = { f }, r = 0, l = { 1.4, 2.4 }, v = { 7, 14 }, g = { 0.26, 0.24, 0.18 }, gs = 0.3, d = { 0, 0, 0, 1 }, h = 1.6, glut = 0.35, wende = WENDE, dreh = 260, bremse = 2.2, auf = -7, streu = 24, ort = V(z * 3.8 - 5.7, 0.3, 0.2), rang = 3 })
		end
	end
	local knall = w.quelle({ b = "funke", f = { WEISS }, r = 0, l = { 0.18, 0.3 }, g = { 0.4, 2.4, 0 }, d = { 0, 0, 1 }, h = 3, form = "Box", mass = V(4, 0.1, 0.2), ort = V(0, 0.6, 0.2), rang = 3 })
	-- Luftschlangen schießen mit dem Knall aus den Böllern, dann kringeln sie sich langsam herab
	for i = 1, 4 do
		local f = w.f[i]
		local ab, seite, a0 = A1.KNALL + 0.05 * i, if i % 2 == 0 then 1.9 else -1.9, (if i % 2 == 0 then 0 else PI) + (if i <= 2 then 0.75 else -0.75)
		w.band({ f = { misch(f, WEISS, 0.3), f, f }, breit = 0.13, leben = 0.85, h = 1.2, glut = 0.55, d = { 0, 0.15, 1 }, w = { 1, 1, 0.3 }, rang = if i <= 2 then 2 else 3 }, function(t)
			local r = floor((t - ab) / A1.PARTY)
			local u = t - ab - r * A1.PARTY
			local oben = 4.6 + 0.6 * zuf(i, r)
			if u < 0.5 then
				local k = 1 - (1 - u / 0.5) ^ 2
				return V(seite, 0.3, 0.2):Lerp(kreis(a0, 1.7, oben), k), r, min(1, u * 14)
			end
			local q = (u - 0.5) / 5.4
			local locker = min(1, (u - 0.5) * 1.5)
			local a = a0 + 1.7 * (u - 0.5) + 0.55 * sin(u * 1.9 + i) - 0.55 * sin(0.95 + i)
			return kreis(a, 1.7 + 0.8 * weich(q * 2) + 0.2 * locker * sin(u * 8 + i), oben - (oben - 0.5) * q ^ 1.15 + 0.24 * locker * sin(u * 10 + i * 2)), r, clamp((0.97 - q) * 7, 0, 1)
		end)
	end
	glitzern(w, { WEISS, w.f[2], w.f[3] }, 11, 0.55, 3)
	local war = 0
	w.immer(function(t)
		local x = A1.party(t)
		w.stark(licht, 0.9 + 1.1 * A1.schlag(x, 1))
		for i, ab in A1.PUFF do
			if A1.um(war, t, A1.PARTY, ab) then
				w.stoss(knall, 1)
				for _, q in boeller[i % 2 + 1] do w.stoss(q, 2) end
			end
		end
		if A1.um(war, t, A1.PARTY, A1.KNALL) then
			w.stoss(knall, 5)
			for z = 1, 2 do
				for _, q in boeller[z] do w.stoss(q, 9) end
			end
			puls(1)
		elseif A1.um(war, t, A1.PARTY, A1.KNALL + 0.7) then
			for _, q in regen do w.stoss(q, 6) end -- oben angekommen regnet es herab
		end
		war = t
	end)
end
-- ---------- ungewöhnlich ----------
BAU["Schneegestöber"] = function(w: Bauer)
	local weiss, eis = w.f[1], w.f[2]
	local licht = schein(w, { eis, C(90, 150, 255) }, 6, 0.26)
	fleck(w, { weiss, eis }, 6.2, 0.36)
	local puls = BODEN["Schneegestöber"](w)
	-- viele weiche Flocken, dazu große gezackte: In Ruhe sinken sie, die Böe reißt sie im Kreis mit und hebt sie an
	local schnee = w.quelle({ b = "schein", f = { weiss, eis }, r = 42, l = { 1.6, 2.6 }, v = { -0.4, 0.2 }, g = { 0, 0.16, 0.14, 0 }, gs = 0.5, d = { 0, 0, 0, 0.6 }, h = 2.2, auf = -1.1, streu = 90, form = "Cylinder", mass = V(5.4, 2, 5.4), ort = V(0, 4.4, 0), rang = 1 })
	local flocken = {}
	for i = 1, 10 do
		local zeig = figur(w, 0.62 + 0.5 * zuf(i, 1), eis, 1.9, if i <= 3 then 1 elseif i <= 6 then 2 else 3, function(st: Stift) schneekristall(st, WEISS, C(110, 176, 255), i) end)
		table.insert(flocken, { zeig = zeig, i = i, ab = zuf(i, 2), tempo = 0.17 + 0.09 * zuf(i, 3), r = 1.6 + zuf(i, 4), folgt = 1.4 * zuf(i, 5) - 0.7 })
	end
	w.immer(function(t)
		local x, wind, _, dreh, fall = A1.schnee(t)
		w.stark(licht, 0.9 + 0.7 * A1.schlag(x, 1.6))
		for _, b in flocken do
			local i = b.i
			local k = (fall * b.tempo + b.ab) % 1
			-- jede hängt anders im Wind: die leichten eilen voraus, die schweren bleiben zurück
			local a = i * 2.4 - dreh - b.folgt * wind
			b.zeig(kreis(a + 0.3 * sin(t * 1.3 + i) * (1 - wind), b.r - 0.25 * wind + 0.12 * sin(t * 1.9 + i * 2), 5.4 - 4.9 * k + 0.16 * wind * sin(t * 6 + i * 2)), max(0, 1 - k * 7) + max(0, k * 7 - 6),
				(dreh * 34 + t * 22) * (if i % 2 == 0 then 1 else -1) + i * 40, (0.7 - 0.3 * wind) * sin(t * 1.4 + i * 2.3) + 0.45 * wind)
		end
	end)
	-- eisiger Wind: in Ruhe nur ein Hauch
	for i = 1, 4 do
		w.band({ f = { WEISS, eis, C(90, 150, 255) }, breit = 0.07, leben = 0.7, h = 1.7, d = { 0.1, 0.45, 1 }, rang = if i <= 2 then 2 else 3 }, function(t)
			local _, wind, _, dreh = A1.schnee(t)
			return kreis(-1.15 * dreh - 1.1 * t + i * 1.57, 2.1 + 0.4 * sin(t + i) + 0.3 * wind, 2.6 + 2 * sin(t * 0.8 + i * 1.57)), 0, 0.32 + 0.68 * wind
		end)
	end
	local dunst = nebel(w, { weiss, eis }, 6.4, 0.4)
	local war = 0
	w.immer(function(t)
		if A1.um(war, t, A1.SCHNEE, A1.STURM) then
			w.stoss(schnee, 34)
			w.stoss(dunst, 9)
			puls(0.9)
		end
		war = t
	end)
end
BAU["Herzklopfen"] = function(w: Bauer)
	local rot, rosa = w.f[1], w.f[2]
	local licht = schein(w, { rot, C(255, 40, 100) }, 5.8, 0.3, nil, 4)
	fleck(w, { rot, rosa }, 5.8, 0.4)
	local puls = BODEN["Herzklopfen"](w)
	-- hinter dem Rücken schlägt ein großes Herz: vier Umrisse ineinander, das Licht läuft bei jedem Schlag von innen nach außen
	local herzen = {}
	for n = 1, 4 do
		herzen[n] = w.siegel({ breit = 3.4 + n * 1.15, f = rosa, h = 1.6, schaut = 1.4 + n * 0.12, fein = 60, rang = if n == 3 then 1 else 2, malen = function(st: Stift)
			local dick = if n == 3 then 0.05 else 0.026
			if n == 1 then st.schein(0.9, rot, 0.55) end
			if n == 3 then herzlinie(st, PI / 2, 0, 0.94, dick * 2.1, C(150, 8, 58)) end
			herzlinie(st, PI / 2, 0, 0.94, dick, if n == 3 then misch(rosa, WEISS, 0.35) elseif n % 2 == 0 then rot else rosa)
		end })
	end
	-- Herzen aus Leuchtröhre: dunkler Saum, heller Kern, innen ein zweites. Jeder Schlag schubst sie ein Stück höher, der große wirft sie auseinander
	local kleine = {}
	for i = 1, 10 do
		local zeig = figur(w, 0.6 + 0.5 * zuf(i, 1), rosa, 1.9, if i <= 3 then 1 elseif i <= 7 then 2 else 3, function(st: Stift)
			if not st.grob then st.schein(1, rot, 0.45) end
			herzlinie(st, PI / 2, 0, 0.9, 0.24, if i % 2 == 0 then C(190, 0, 66) else C(150, 0, 30))
			herzlinie(st, PI / 2, 0, 0.9, 0.09, if i % 2 == 0 then misch(rosa, WEISS, 0.5) else misch(rot, WEISS, 0.45))
			if i % 3 ~= 0 then herzlinie(st, PI / 2, 0.02, 0.42, 0.06, if i % 2 == 0 then rot else rosa) end
		end)
		table.insert(kleine, { zeig = zeig, i = i, ab = zuf(i, 2), tempo = 0.1 + 0.05 * zuf(i, 3), r = 1.3 + 1.1 * zuf(i, 4) })
	end
	local ring = w.quelle({ b = "welle", f = { WEISS, rosa, rot }, r = 0, l = { 0.9 }, g = { 1, 7 }, d = { 0.1, 0.3, 1 }, h = 2, flach = true, fest = true, ort = V(0, 0.12, 0), rang = 2 })
	local funkelt = glitzern(w, { WEISS, rosa }, 9, 0.5, 3)
	local glut = glimmen(w, { rosa, rot }, 15, 4.6, 3, 0.14, 4)
	w.umriss(rosa, 0.5)
	local war = 0
	w.immer(function(t)
		local halt, hoch = A1.herz(t)
		local seit, nr = A1.schlaege(t)
		local schlaegt = A1.klopft(seit, nr)
		local x = if nr == 7 then seit else 9
		local mitte, schaukelt = CF(0, 3.2 + 0.07 * schlaegt, 0), 0.1 * A1.wackel(x, 9, 2.4)
		for n, h in herzen do
			-- es zuckt beim Schlag, beim großen schaukelt es nach
			w.leg(h, if schaukelt == 0 then mitte else mitte * W(0, if n % 2 == 0 then schaukelt else -schaukelt, 0))
			w.hell(h, (if n == 3 then 0.62 else 0.42) - (if n == 1 then -0.3 else 0.16) * halt + 0.75 * A1.klopft(seit - n * 0.06, nr))
		end
		w.stark(licht, 0.8 - 0.4 * halt + 0.6 * schlaegt)
		local wirft = 1.15 * weich(x / 0.35) * (1 - weich((x - 0.4) / 1.4))
		for _, b in kleine do
			local i = b.i
			local k = (hoch * b.tempo + b.ab) % 1
			b.zeig(kreis(i * 2.4 + 0.35 * sin(t * 1.1 + i), b.r + 0.16 * sin(t * 1.4 + i) - 0.2 * halt + wirft, 0.45 + 4.9 * k), max(0, 1 - k * 8) + max(0, k * 3 - 2), 14 * sin(t * 1.5 + i) + 24 * A1.wackel(seit, 11, 3.5) * (if i % 2 == 0 then 1 else -1), 0.5 * sin(t * 1.3 + i * 2.1))
		end
		for i, ab in A1.SCHLAEGE do
			if A1.um(war, t, A1.HERZ, ab) then
				w.stoss(ring, if i == 7 then 2 else 1)
				if i == 7 then
					w.stoss(glut, 26)
					w.stoss(funkelt, 14)
					puls(1.2)
				else
					puls(0.3)
				end
			end
		end
		war = t
	end)
end
BAU["Kirschblüten"] = function(w: Bauer)
	local rosa, hell = w.f[1], w.f[2]
	local licht = schein(w, { rosa, C(255, 110, 170) }, 6, 0.26)
	fleck(w, { hell, rosa }, 5.8, 0.34)
	local puls = BODEN["Kirschblüten"](w)
	-- neun Blüten: Jede schwebt in ihrer eigenen Höhe, ein Lufthauch reiht sie zum Kranz, der zerstiebt und sinkt
	local blueten = {}
	for i = 1, 9 do
		local zeig = figur(w, 0.6 + 0.42 * zuf(i, 1), rosa, 1.45, if i <= 3 then 1 elseif i <= 6 then 2 else 3, function(st: Stift) kirschbluete(st, misch(hell, WEISS, 0.35), rosa, C(214, 40, 110)) end)
		table.insert(blueten, { zeig = zeig, i = i, a = i * 4 / 9 * ZWEI, ab = 0.7 * (zuf(i, 2) - 0.5), r = 1.7 + 0.9 * zuf(i, 4), tief = 0.6 + 3.5 * zuf(i, 5), takt = 1.3 + 0.7 * zuf(i, 3) })
	end
	w.immer(function(t)
		local x, zu, _, luft = A1.kirsche(t)
		w.stark(licht, 0.92 - 0.2 * clamp(zu, 0, 1) + 0.8 * A1.schlag(x, 1.5))
		-- so fest halten sie im Kranz, und so weit wirft es sie hinaus
		local fest = if x < 0 then zu else 1 - weich((x - 0.1) / 1.5)
		local wirft = if x < 0 then 0 else 1.25 * weich(x / 0.45) * (1 - weich((x - 0.6) / 2))
		local sinkt = if x < 0 then 0 else 1 - weich((x - 0.5) / 2.9)
		local frei = 1 - fest
		for _, b in blueten do
			local i = b.i
			local pendel = sin(t * b.takt + i * 1.3)
			b.zeig(kreis(b.a + luft + (b.ab + 0.2 * pendel) * frei, 2.05 * fest + b.r * frei + 0.18 * pendel * frei + wirft, 3.05 * fest + (b.tief + 1.9 * sinkt) * frei + 0.24 * (1 - 2 * pendel * pendel) * frei + (if fest > 0 then 0.12 * fest * sin(b.a * 2 + t * 3) else 0) + 0.5 * wirft),
				0, 40 * pendel * frei + 60 * luft, 1.05 * sin(t * 1.4 + i * 2.2) * frei + 0.25 * fest)
		end
	end)
	-- einzelne Blütenblätter taumeln dazwischen
	local blaetter = w.quelle({ b = "schein", f = { hell, rosa }, r = 22, l = { 1.8, 3 }, v = { 0, 0.5 }, g = { 0, 0.34, 0.32, 0 }, gs = 0.3, d = { 0, 0, 0, 0.5 }, h = 1.5, glut = 0.6, wende = { 0.6, -0.5, 0.7, -0.6, 0.5 }, dreh = 160, auf = -0.7, streu = 90, form = "Cylinder", mass = V(5.4, 2.4, 5.4), ort = V(0, 4.2, 0), rang = 1 })
	for i = 1, 4 do
		w.band({ f = { WEISS, rosa, C(255, 90, 160) }, breit = 0.08, leben = 0.9, h = 1.5, d = { 0.1, 0.4, 1 }, kopf = 0.4, rang = if i <= 2 then 2 else 3 }, function(t)
			local x, zu, _, luft = A1.kirsche(t)
			local fest = if x < 0 then zu else 1 - weich(x / 1.5)
			return kreis(1.4 * luft + 0.9 * t + i * 1.57, 2.1 + 0.35 * sin(t * 0.9 + i) + 0.25 * fest, 2.7 + (2 - 1.5 * fest) * sin(t * 0.6 + i * 1.57)), 0, 0.5 + 0.5 * fest
		end)
	end
	local funkelt = glitzern(w, { WEISS, rosa }, 9, 0.5, 2.8)
	local war = 0
	w.immer(function(t)
		if A1.um(war, t, A1.KIRSCHE, A1.SPRINGT) then
			w.stoss(blaetter, 32)
			w.stoss(funkelt, 14)
			puls(1)
		end
		war = t
	end)
end

return { BAU = BAU, BODEN = BODEN }
