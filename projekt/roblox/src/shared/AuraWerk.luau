--!strict
-- Auren: gemeinsames Werkzeug der Bauanleitungen (AuraTeil1 bis AuraTeil6): Datenarten, Lichtschichten für den Körper und Muster für die Kreise am Boden.
-- Zusammengesetzt wird alles in AuraBau.luau, den Baukasten (w) gibt AuraBild.luau.
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, floor, max, min, clamp, abs, PI, ZWEI = math.sin, math.cos, math.floor, math.max, math.min, math.clamp, math.abs, math.pi, math.pi * 2
local WEISS, SCHWARZ = C(255, 255, 255), C(0, 0, 0)

export type Stein = { p: any, cf: CFrame, g: Vector3, durch: number, weld: any }
export type Gruppe = { kern: any, motor: any, steine: { Stein }, lage: CFrame, mal: number, blass: number, boden: boolean }
-- b Bild (schein funke feuer rauch welle reif glut quadrat), f Farben, r Teilchen je Sekunde, l Lebensdauer, v Tempo, g Größe und d Durchsichtigkeit über das Leben,
-- h Helligkeit, glut 1 = leuchtet durch, 0 = deckt; form/mass/rand = Fläche, aus der sie kommen; ein = nach innen; auf = Auftrieb; flach = liegt am Boden; fest = klebt am Roboter; z < 0 = dahinter
export type Quelle = { b: string?, f: { Color3 }, r: number?, l: { number }, v: { number }?, g: { number }, gs: number?, d: { number }?, h: number?, glut: number?, ort: Vector3?, mass: Vector3?, form: string?, rand: boolean?, ein: boolean?,
	auf: number?, streu: number?, dreh: any?, lang: { number }?, wende: { number }?, flach: boolean?, fest: boolean?, z: number?, bremse: number?, an: any?, rang: number? }
export type Band = { f: { Color3 }, breit: number, leben: number, h: number?, b: string?, d: { number }?, w: { number }?, glut: number?, kopf: number?, kern: Color3?, rang: number? }
export type Strahl = { b: string?, f: { Color3 }, breit: { number }, d: { number }?, h: number?, glut: number?, z: number?, von: Vector3?, nach: Vector3?, teile: number?, lang: number?, lauf: number?, rang: number? }
export type Zeichen = { z: string, g: number, f: Color3, h: number?, schrift: Enum.Font?, ort: Vector3?, hoch: number?, tief: number?, verlauf: boolean?, rang: number? }
export type Stift = {
	blick: number, -- 1 = Zeichnung schaut nach rechts, -1 = gespiegelt
	reif: (number, number, Color3?, number?, number?, number?) -> (), linie: (number, number, number, number, number, Color3?, number?) -> (),
	bogen: (number, number, Color3, Color3, number, number) -> (), kapsel: (number, number, number, number, number, Color3?, number, number) -> (),
	punkt: (number, number, number, Color3?, number?, Color3?, number?) -> (), -- Mitte, Radius, Farbe, Durchsichtigkeit; dazu heller Rand und seine Dicke
	text: (string, number, number, number, number?, Color3?) -> (), schein: (number, Color3?, number?, number?, number?) -> (),
	dreieck: (number, number, number, number, number, number, Color3?, number?) -> (), -- gefüllt und scharfkantig: drei Ecken, Farbe, Durchsichtigkeit
	blatt: (number, number, number, number, Color3, Color3?, number?, Color3?, boolean?) -> (), -- Blütenblatt mit zwei Spitzen: Fuß, Spitze, Farbe am Fuß und an der Spitze, Durchsichtigkeit, heller Rand; halb = längs geteilt, eine Hälfte in jeder Farbe
	kurve: (number, (number) -> (number, number), number, Color3?) -> (), -- glatte, geschlossene Linie: so viele Stützpunkte (höchstens 100), Bahn(Winkel), Dicke, Farbe
	weg: ({ { number } }, number, Color3?, boolean?) -> (), -- Linienzug durch höchstens 100 Punkte; zu = zurück zum Anfang
	segment: (number, number, number, number, Color3?, number, number) -> (), -- Stück eines Kreises: Mitte, Radius, Dicke, Farbe, von … bis (Bogenmaß)
	scheibe: (number, { Color3 }, { number }, number?, number?, Color3?, number?) -> (), -- runde Fläche: Farben und Durchsichtigkeiten von innen nach außen; dazu Mitte und heller Rand. Mit Winkel (Grad) laufen sie quer hinüber, wie bei einer Kugel mit Licht von der Seite
	schatten: (number, Color3) -> ((number, number) -> ()), -- bewegt: runder Schatten auf einer Scheibe (Radius, Farbe); zurück kommt schieb(x, y)
	laufring: (number, Color3) -> ((number, number) -> ()), -- bewegt: Ring, der wächst (Dicke, Farbe); zurück kommt setz(Radius, Durchsichtigkeit)
	lichtwelle: (number, Color3, number?) -> ((number, number) -> ()), -- bewegt: weiche Lichtwelle (Radius der Fläche, Farbe, Weichheit 0 … 1); zurück kommt setz(Anteil, Durchsichtigkeit)
	grob: boolean, -- true = Bild im Menü oder schwaches Gerät: weniger Einzelheiten genügen
	klein: boolean?, -- true = Kachel im Menü: nur das Wichtigste
}
-- beide = von unten auch zu sehen; schaut = dreht sich zum Betrachter und steht so viele Studs hinter dem Roboter; fein = Bildpunkte je Stud;
-- spiegel = es gibt die Zeichnung auch gespiegelt, leg() bekommt dann die Richtung, in die sie schauen soll;
-- gerade = die Zeichnung liegt genau so im Raum, wie sie gemalt ist: x nach +X, y nach −Z (sonst um eine Vierteldrehung versetzt, bei runden Mustern egal)
export type Siegel = { breit: number, f: Color3, h: number?, beide: boolean?, schaut: number?, fein: number?, spiegel: boolean?, gerade: boolean?, malen: (Stift) -> (), rang: number? }
export type Bauer = {
	f: { Color3 }, stufe: number, still: boolean, s: number, anzahl: number,
	quelle: (Quelle) -> any, stoss: (any, number) -> (), menge: (any, number) -> (), -- Teilchen; stoss = viele auf einmal, menge = mehr oder weniger als üblich
	punkt: (Vector3?) -> any, setz: (any, Vector3) -> (), -- beweglicher Punkt, an dem eine Quelle sitzt
	band: (Band, (number) -> (Vector3, ...any)) -> (), -- Leuchtband, das einer Bahn folgt (Ort, Runde, Helligkeit)
	strahl: (Strahl) -> any, zieh: (any, Vector3, Vector3, Vector3?, Vector3?) -> (), stark: (any, number) -> (),
	zeichen: (Zeichen) -> any, zeig: (any, Vector3, number?, number?, number?, string?) -> (),
	siegel: (Siegel) -> any, leg: (any, CFrame, Vector3?) -> (), hell: (any, number) -> (), stapel: (any, number) -> (), -- stapel = Lage am Boden, 0 = ganz unten
	licht: (Color3, number, number, Vector3?) -> any, leuchte: (any, number, Vector3?) -> (), umriss: (Color3, number) -> any, faerbe: (any, Color3) -> (),
	hub: () -> Gruppe, dran: (Gruppe, string, Vector3, CFrame, Color3, Enum.Material?, number?) -> any, stell: (Gruppe, CFrame) -> (), blass: (Gruppe, number) -> (), mal: (Gruppe, number) -> (),
	immer: ((number, number) -> ()) -> (),
	boden: (boolean) -> (), -- ab jetzt / bis hierher wird der Kreis am Boden gezeichnet
}

-- fester Zufall 0 … 1: Dieselbe Aura sieht jedes Mal gleich aus
local function zuf(i: number, j: number?): number
	local x = sin(i * 127.1 + (j or 0) * 311.7) * 43758.5453
	return x - floor(x)
end
local function weich(k: number): number
	k = clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function kreis(a: number, r: number, y: number): Vector3 return V(cos(a) * r, y, sin(a) * r) end
local function misch(a: Color3, b: Color3, k: number): Color3 return a:Lerp(b, k) end

-- ---------- Schichten, die viele Auren benutzen ----------
-- weiches Licht hinter dem Körper, das atmet
local function schein(w: Bauer, f: { Color3 }, gross: number, stark: number, ort: Vector3?, r: number?)
	gross = min(gross, 6)
	return w.quelle({ b = "schein", f = f, r = r or 2.4, l = { 1.1, 1.6 }, g = { gross * 0.86, gross, gross * 0.9 }, d = { 1, 1 - stark, 1 }, h = 1.1, z = -2.4, fest = true, ort = ort or V(0, max(3.1, gross / 2 + 0.55), 0), rang = 1 })
end
-- Lichtfleck am Boden; liegt dort ein gezeichneter Kreis (ab „Mittel“), bleibt er schwach, sonst nähme er den feinen Linien den Kontrast
local function fleck(w: Bauer, f: { Color3 }, breit: number, stark: number)
	if w.stufe >= 2 then stark *= 0.3 end
	return w.quelle({ b = "schein", f = f, r = 2.4, l = { 1.1, 1.5 }, g = { breit * 0.94, breit, breit * 0.96 }, d = { 1, 1 - stark, 1 }, h = 1.3, flach = true, fest = true, ort = V(0, 0.08, 0), rang = 1 })
end
-- Nebel, der flach über den Boden kriecht (stehende Wolken würde der Boden sichtbar abschneiden)
local function nebel(w: Bauer, f: { Color3 }, breit: number, stark: number, glut: number?, rang: number?)
	return w.quelle({ b = "rauch", f = f, r = 7, l = { 1.5, 2.5 }, g = { breit * 0.3, breit * 0.52, breit * 0.62 }, gs = 0.3, d = { 1, 1 - stark, 1 - stark * 0.7, 1 }, h = 1.2, glut = glut or 0.6, dreh = 26, flach = true, form = "Disc", mass = V(breit * 0.7, 0.1, breit * 0.7), ort = V(0, 0.16, 0), rang = rang or 2 })
end
-- Ring, der am Boden nach außen läuft
local function welle(w: Bauer, f: { Color3 }, von: number, bis: number, takt: number, dauer: number, h: number?, rang: number?)
	return w.quelle({ b = "welle", f = f, r = if takt > 0 then 1 / takt else 0, l = { dauer }, g = { von, bis }, d = { 1, 0.1, 0.45, 1 }, h = h or 2, flach = true, fest = true, ort = V(0, 0.12, 0), dreh = { -20, 20 }, rang = rang or 2 })
end
-- feine Funken, die aufsteigen
local function glimmen(w: Bauer, f: { Color3 }, r: number, breit: number, tempo: number, gr: number, h: number?, rang: number?)
	return w.quelle({ b = "schein", f = f, r = r, l = { 0.9, 2 }, v = { tempo * 0.4, tempo }, g = { gr, gr * 0.8, 0 }, gs = 0.5, d = { 0, 0, 0.2, 1 }, h = h or 4, auf = tempo * 0.6, streu = 24, bremse = 0.5, form = "Disc", mass = V(breit, 0.2, breit), ort = V(0, 0.3, 0), rang = rang or 2 })
end
-- glatte Flammenzungen im Kreis: außen rot und groß, innen gelb und schnell; ganz ohne Rauchmuster. Sie wachsen erst über dem Boden, sonst schneidet er sie ab
local function flammen(w: Bauer, f: { Color3 }, breit: number, hoch: number, menge: number)
	local hell, mitte, rot = f[1], f[2], f[3]
	w.quelle({ b = "schein", f = { mitte, rot, misch(rot, SCHWARZ, 0.6) }, r = 58 * menge, l = { 0.5, 0.95 }, v = { hoch * 0.7, hoch * 1.5 }, g = { 0.5, 1.3, 0.8, 0 }, gs = 0.25, d = { 0.6, 0.25, 0.4, 1 }, h = 1.25, glut = 0.8, lang = { 0.1, 0.7, 1.4 }, streu = 7, form = "Disc", rand = true, mass = V(breit, 0.1, breit), ort = V(0, 0.35, 0), rang = 1 })
	w.quelle({ b = "schein", f = { hell, mitte }, r = 50 * menge, l = { 0.28, 0.55 }, v = { hoch * 0.8, hoch * 1.6 }, g = { 0.3, 0.66, 0.34, 0 }, gs = 0.25, d = { 0.4, 0.1, 0.3, 1 }, h = 1.6, lang = { 0.1, 0.9, 1.6 }, streu = 5, form = "Disc", rand = true, mass = V(breit, 0.1, breit), ort = V(0, 0.28, 0), rang = 2 })
end
-- kurze Sternblitze rund um den Körper
local function glitzern(w: Bauer, f: { Color3 }, r: number, gross: number, h: number?, rang: number?)
	return w.quelle({ b = "funke", f = f, r = r, l = { 0.35, 0.8 }, g = { 0, gross, 0 }, gs = 0.5, d = { 0.1, 0, 0.3 }, h = h or 3, dreh = 40, form = "Sphere", mass = V(5.4, 6, 5.4), ort = V(0, 2.8, 0), fest = true, rang = rang or 2 })
end
-- Kristall aus Licht: zwei scharfe Spitzen und eine gleißende Kante. setze(Mitte, Achse, Helligkeit): Achse = Richtung und halbe Länge
local function kristall(w: Bauer, hell: Color3, dunkel: Color3, breit: number, rang: number?): (Vector3, Vector3, number) -> ()
	local unten = w.strahl({ b = "", f = { dunkel, misch(dunkel, hell, 0.45) }, breit = { 0, breit }, h = 0.85, d = { 0.4, 0.12 }, glut = 0.35, rang = rang })
	local oben = w.strahl({ b = "", f = { misch(dunkel, hell, 0.45), hell }, breit = { breit, 0 }, h = 0.95, d = { 0.12, 0.05 }, glut = 0.35, rang = rang })
	local kante = w.strahl({ b = "", f = { WEISS, misch(hell, WEISS, 0.5) }, breit = { breit * 0.16, 0 }, h = 1.7, z = 0.08, rang = 3 })
	return function(p: Vector3, achse: Vector3, k: number)
		local bauch = p - achse * 0.35
		w.zieh(unten, p - achse, bauch)
		w.zieh(oben, bauch, p + achse)
		w.zieh(kante, bauch, p + achse * 0.95)
		w.stark(unten, k)
		w.stark(oben, k)
		w.stark(kante, k)
	end
end
-- Lichtsäulen im Kreis; gibt eine Funktion zurück, die sie je nach Winkel wachsen lässt
local function saeulen(w: Bauer, n: number, r: number, f: { Color3 }, breit: number, h: number, rang: number?): ((number, number) -> number) -> ()
	local l = {}
	for i = 1, n do
		local s = w.strahl({ b = "schein", f = f, breit = { breit }, h = h, d = { 0.15 }, rang = rang or 2 })
		if s then table.insert(l, { s = s, a = i / n * ZWEI, i = i }) end
	end
	return function(hoehe: (number, number) -> number)
		for _, x in l do
			local g = hoehe(x.a, x.i)
			local p = kreis(x.a, r, 0)
			w.zieh(x.s, p + V(0, -g * 0.42, 0), p + V(0, g, 0)) -- der weiche Lichtfleck reicht zur Hälfte in den Boden: so steht die Säule hell auf
		end
	end
end
-- gezackter Weg von a nach b
local function zacken(a: Vector3, b: Vector3, n: number, wild: number): { Vector3 }
	local l = { a }
	for i = 1, n - 1 do
		local k = i / n
		table.insert(l, a:Lerp(b, k) + V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * wild * (1.2 - abs(k - 0.5)))
	end
	table.insert(l, b)
	return l
end
-- Blitz mit n Stücken: gleißender Kern in einem farbigen Saum (den weichen Schein macht das Überstrahlen des Bildes). zeige(weg, k): k = Helligkeit, 0 = aus
-- satt = kräftige Farbe statt weißem Gleißen: dünner heller Kern, deckender farbiger Saum
local function blitz(w: Bauer, n: number, dick: number, kern: Color3, rand: Color3, rang: number?, satt: boolean?): ({ Vector3 }?, number) -> ()
	local ks, rs = {}, {}
	for i = 1, n do
		local a, b = dick * (1.15 - 0.6 * (i - 1) / n), dick * (1.15 - 0.6 * i / n)
		if satt then
			table.insert(rs, w.strahl({ b = "", f = { rand }, breit = { a * 2.9, b * 2.9 }, h = 1.35, glut = 0.3, d = { 0.1 }, rang = rang }))
			table.insert(ks, w.strahl({ b = "", f = { kern }, breit = { a * 0.75, b * 0.75 }, h = 2.6, z = 0.05, rang = rang }))
		else
			table.insert(rs, w.strahl({ b = "", f = { rand }, breit = { a * 3.2, b * 3.2 }, h = 2.6, d = { 0.62 }, rang = rang }))
			table.insert(ks, w.strahl({ b = "", f = { kern }, breit = { a, b }, h = 9, z = 0.05, rang = rang }))
		end
	end
	return function(l: { Vector3 }?, k: number)
		if l then
			for i, s in ks do w.zieh(s, l[i] or l[#l], l[i + 1] or l[#l]) end
			for i, s in rs do w.zieh(s, l[i] or l[#l], l[i + 1] or l[#l]) end
		end
		for _, s in ks do w.stark(s, k) end
		for _, s in rs do w.stark(s, k) end
	end
end
-- Helligkeit eines Blitzes, der vor a Sekunden eingeschlagen ist: zwei schnelle Blitze, dann verglüht er
local function nachglut(a: number): number
	if a < 0 then return 0 end
	if a < 0.06 then return 1 elseif a < 0.1 then return 0.3 elseif a < 0.17 then return 0.9 end
	return max(0, 1 - (a - 0.17) / 0.16) * 0.7
end
-- ---------- Zierwerk für die Kreise am Boden ----------
-- Alles zeichnet mit dem Stift (−1 … 1, y nach oben): feine helle Linien auf dunklem Grund, jede große Linie mit einem zarten Hof. So sieht es nach Licht aus.
local function ort(a: number, r: number): (number, number) return cos(a) * r, sin(a) * r end
-- dunkler Grund mit weichem Rand: Darauf leuchten die Linien auch auf hellem Boden
local function grund(st: Stift, dunkel: Color3, f: Color3, stark: number)
	stark = min(0.95, stark + 0.14)
	st.scheibe(1, { dunkel, dunkel, dunkel, misch(dunkel, f, 0.1), misch(dunkel, f, 0.45), f }, { 1 - stark, 1 - stark, 1 - stark, 1 - stark, 1 - stark * 0.8, 1 })
end
-- Ring mit Hof
local function lichtreif(st: Stift, r: number, dick: number, f: Color3, hell: Color3)
	if not st.grob then st.reif(r - dick * 3, dick * 7, f, 0.86) end
	st.reif(r - dick, dick * 3, f, 0.5)
	st.reif(r, dick, hell)
end
-- Flechtwerk: mehrere Wellen versetzt übereinander, wie auf Geldscheinen
local function flechtwerk(st: Stift, r: number, hoch: number, wellen: number, faeden: number, dick: number, f1: Color3, f2: Color3)
	if st.grob then faeden = min(faeden, 2) end
	for j = 0, faeden - 1 do
		st.kurve(min(100, wellen * 4), function(t: number): (number, number)
			local q = r + hoch * sin(t * wellen + j / faeden * ZWEI)
			return cos(t) * q, sin(t) * q
		end, dick, misch(f1, f2, if faeden > 1 then j / (faeden - 1) else 0))
	end
end
-- Kranz aus Blütenblättern; schraeg = so weit neigt sich die Spitze im Kreis
local function bluetenkranz(st: Stift, n: number, r0: number, r1: number, f1: Color3, f2: Color3, ab: number, saum: Color3?, schraeg: number?, durch: number?)
	for i = 0, n - 1 do
		local a = ab + i / n * ZWEI
		local x0, y0 = ort(a, r0)
		local x1, y1 = ort(a + (schraeg or 0), r1)
		st.blatt(x0, y0, x1, y1, f1, f2, durch, saum)
	end
end
local function perlen(st: Stift, n: number, r: number, g: number, f: Color3, hell: Color3, ab: number?)
	for i = 0, n - 1 do
		local x, y = ort((ab or 0) + i / n * ZWEI, r)
		if not st.grob then st.punkt(x, y, g * 1.9, f, 0.6) end
		st.punkt(x, y, g, hell)
	end
end
-- Teilstriche; jeder k-te ist länger
local function striche(st: Stift, n: number, r0: number, r1: number, dick: number, f: Color3, k: number?, r2: number?)
	if st.grob then n = n // 2 end
	for i = 0, n - 1 do
		local a, lang = i / n * ZWEI, k and i % k == 0
		local x0, y0 = ort(a, r0)
		local x1, y1 = ort(a, if lang then r2 or r1 else r1)
		st.linie(x0, y0, x1, y1, if lang then dick * 1.6 else dick, f)
	end
end
-- Stern aus einem Zug: n Ecken, jede k-te verbunden
local function sternzug(st: Stift, n: number, k: number, r: number, dick: number, f: Color3, ab: number?)
	local a, b = n, k
	while b > 0 do a, b = b, a % b end
	for z = 0, a - 1 do
		local l: { { number } } = {}
		for i = 0, n // a - 1 do
			local x, y = ort((ab or 0) + (z + i * k) / n * ZWEI, r)
			table.insert(l, { x, y })
		end
		st.weg(l, dick, f, true)
	end
end
local function vieleck(st: Stift, n: number, r: number, dick: number, f: Color3, ab: number?)
	local l: { { number } } = {}
	for i = 0, n - 1 do
		local x, y = ort((ab or 0) + i / n * ZWEI, r)
		table.insert(l, { x, y })
	end
	st.weg(l, dick, f, true)
end
-- Umriss eines Zahnrads (eine Linie hat höchstens 100 Punkte, darum in Stücken)
local function zahnkranz(st: Stift, n: number, r0: number, r1: number, dick: number, f: Color3)
	local stuecke = math.ceil(n / 24)
	for s = 0, stuecke - 1 do
		local l: { { number } } = {}
		for i = floor(n * s / stuecke), floor(n * (s + 1) / stuecke) - 1 do
			for j, r in { r0, r1, r1, r0 } do
				local x, y = ort((i + (j - 1) * 0.25 + (if j == 2 then -0.04 elseif j == 3 then 0.04 else 0)) / n * ZWEI, r)
				table.insert(l, { x, y })
			end
		end
		local x, y = ort(floor(n * (s + 1) / stuecke) / n * ZWEI, r0)
		table.insert(l, { x, y })
		st.weg(l, dick, f)
	end
end
-- schlankes Blatt oder Feder: vorn und hinten spitz, eine helle und eine dunkle Hälfte
local function lanze(st: Stift, x0: number, y0: number, x1: number, y1: number, breit: number, hell: Color3, dunkel: Color3, saum: Color3?)
	local dx, dy = x1 - x0, y1 - y0
	local l = max(0.001, math.sqrt(dx * dx + dy * dy))
	local nx, ny, mx, my = -dy / l * breit, dx / l * breit, x0 + dx * 0.44, y0 + dy * 0.44
	st.dreieck(x0, y0, mx + nx, my + ny, x1, y1, hell)
	st.dreieck(x0, y0, mx - nx, my - ny, x1, y1, dunkel)
	if saum and not st.grob then st.weg({ { x0, y0 }, { mx + nx, my + ny }, { x1, y1 }, { mx - nx, my - ny } }, 0.005, saum, true) end
end
-- schlanke Zacke mit Licht- und Schattenseite
local function zacke(st: Stift, a: number, r0: number, r1: number, breit: number, hell: Color3, dunkel: Color3, schraeg: number?, durch: number?)
	local sx, sy = ort(a + (schraeg or 0), r1)
	local mx, my = ort(a, r0)
	local bx, by = -sin(a) * breit, cos(a) * breit
	st.dreieck(mx, my, mx + bx, my + by, sx, sy, hell, durch)
	st.dreieck(mx, my, mx - bx, my - by, sx, sy, dunkel, durch)
end
-- kleiner geschliffener Stein, Spitze nach außen
local function steinchen(st: Stift, a: number, r: number, g: number, hell: Color3, mitte: Color3, dunkel: Color3)
	local x, y = ort(a, r)
	local ax, ay = cos(a), sin(a)
	local o, u, l, re = { x + ax * g, y + ay * g }, { x - ax * g, y - ay * g }, { x - ay * g * 0.6, y + ax * g * 0.6 }, { x + ay * g * 0.6, y - ax * g * 0.6 }
	st.dreieck(x, y, o[1], o[2], l[1], l[2], hell)
	st.dreieck(x, y, l[1], l[2], u[1], u[2], mitte)
	if st.grob then return end
	st.dreieck(x, y, u[1], u[2], re[1], re[2], dunkel)
	st.dreieck(x, y, re[1], re[2], o[1], o[2], mitte)
	st.weg({ o, l, u, re }, 0.006, hell, true)
end
-- Funkelstern: vier lange, spitze Strahlen und vier kurze
local function funkelstern(st: Stift, x: number, y: number, g: number, hell: Color3, f: Color3)
	for i = 0, if st.grob then 3 else 7 do
		local a = PI / 2 + i * (if st.grob then PI / 2 else PI / 4)
		local l: number = if st.grob or i % 2 == 0 then g else g * 0.46
		local b = g * 0.13
		local sx, sy = x + cos(a) * l, y + sin(a) * l
		st.dreieck(x - sin(a) * b, y + cos(a) * b, x + sin(a) * b, y - cos(a) * b, sx, sy, if i % 2 == 0 then hell else f)
	end
end
-- Zuckender Blitz: weißglühender Kern in farbigem Saum, unten dick, zur Spitze hin immer dünner, mit zwei feinen Ästen. a = Richtung, in die er schlägt; jeder sieht anders aus
local function zackenblitz(st: Stift, a: number, r: number, g: number, kern: Color3, saum: Color3)
	local x, y = ort(a, r)
	local ax, ay = cos(a), sin(a)
	local nr = floor(a * 100 + r * 10)
	local seite: number = if zuf(nr, 41) > 0.5 then 1 else -1
	local function p(l: number, q: number): { number }
		local u, v = l * g, (q * seite + 0.18 * (zuf(nr + floor(l * 50), 42) - 0.5)) * g
		return { x + ax * u - ay * v, y + ay * u + ax * v }
	end
	local l = { p(-1.3, -0.04), p(-0.6, 0.27), p(-0.44, -0.2), p(0.18, 0.2), p(0.34, -0.22), p(1.45, 0.08) }
	local aeste = { { l[2], p(-0.14, 0.62), p(0.06, 0.46), p(0.6, 0.84) }, { l[5], p(0.72, -0.6), p(1.16, -0.58) } }
	for lage = 1, 2 do
		local dick, f = if lage == 1 then 0.34 else 0.12, if lage == 1 then saum else kern
		if not st.grob then
			for _, z in aeste do st.weg(z, g * dick * 0.4, if lage == 1 then saum else misch(saum, kern, 0.6)) end
		end
		st.weg({ l[1], l[2], l[3] }, g * dick, f)
		st.weg({ l[3], l[4], l[5] }, g * dick * 0.78, f)
		st.weg({ l[5], l[6] }, g * dick * 0.5, f)
	end
end
-- Entladungsfigur: Blitze wachsen aus der Mitte und verzweigen sich immer feiner. je Arm drei Linien: breiter Saum, Kern, feine Äste
local function entladung(st: Stift, arme: number, saat: number, r0: number, r1: number, dick: number, kern: Color3, saum: Color3)
	if st.grob then arme = max(3, arme // 2) end
	for i = 1, arme do
		local a = (i + 0.5 * zuf(i, saat)) / arme * ZWEI
		local stamm: { { number } }, baum: { { number } } = {}, {}
		local schritte = 8
		for k = 0, schritte do
			local r = r0 + (r1 * (0.82 + 0.18 * zuf(i, saat + 3)) - r0) * k / schritte
			local b = a + (zuf(i * 13 + k, saat + 1) - 0.5) * (if k == 0 then 0 else 0.34)
			local x, y = ort(b, r)
			table.insert(stamm, { x, y })
			table.insert(baum, { x, y })
			if k >= 2 and k < schritte and not st.grob then
				-- Ast hinaus und denselben Weg zurück: So bleibt es eine Linie
				local seite: number = if zuf(i * 7 + k, saat + 2) > 0.5 then 1 else -1
				local w0, l = b + seite * (0.5 + 0.4 * zuf(i + k, saat + 4)), (r1 - r0) * (0.1 + 0.12 * zuf(i * 3 + k, saat + 5))
				local hin: { { number } } = {}
				local px, py = x, y
				for m = 1, 3 do
					local wi = w0 + (zuf(i * 5 + k * 3 + m, saat + 6) - 0.5) * 1.1
					px, py = px + cos(wi) * l * 0.5, py + sin(wi) * l * 0.5
					table.insert(hin, { px, py })
					table.insert(baum, { px, py })
				end
				for m = 2, 1, -1 do table.insert(baum, hin[m]) end
				table.insert(baum, { x, y })
			end
		end
		st.weg(stamm, dick * 3.2, saum)
		if not st.grob then st.weg(baum, dick * 0.55, misch(saum, kern, 0.45)) end
		st.weg(stamm, dick, kern)
	end
end
-- ---------- Figuren, die um den Körper schweben: gezeichnet wie die Kreise am Boden, keine Schriftzeichen ----------
-- Jede schaut zum Betrachter und neigt sich dabei (kipp im Bogenmaß): So taumelt sie wie ein echtes Blatt. Zurück kommt zeig(Ort, durchsichtig 0 … 1, Grad im Uhrzeigersinn, kipp)
-- Durchsichtig werden kann eine Zeichnung nicht, nur dunkler: Bis 0,4 wird sie matter, danach klappt sie zur Seite weg, bis nur noch ihre Kante zu sehen wäre
local function figur(w: Bauer, breit: number, f: Color3, h: number, rang: number, malen: (Stift) -> ()): (Vector3, number, number, number?) -> ()
	local k = w.siegel({ breit = breit, f = f, h = h, schaut = 0, fein = 72, rang = rang, malen = malen })
	return function(p: Vector3, durch: number, grad: number, kipp: number?)
		local zu = weich((durch - 0.4) / 0.6)
		local neigung = clamp(kipp or 0, -1.2, 1.2)
		w.leg(k, CF(p) * W(0, -math.rad(grad), 0) * W(neigung + ((if neigung < 0 then -1.5 else 1.5) - neigung) * zu, 0, 0))
		w.hell(k, if durch > 0.98 then 0 else 1 - min(durch, 0.4))
	end
end
local HOEHE = 0.08
-- mehrere Lagen übereinander: { Zeichnung, Tempo (Umdrehungen im Bogenmaß je Sekunde), Helligkeit in Ruhe, Höhe }; breit und f = Lichthof außen herum
local function lagen(w: Bauer, l: { { k: any, tempo: number, ruhe: number?, atem: number?, hoch: number?, sprung: number? } }, breit: number?, f: Color3?): (number) -> ()
	local puls = 0
	if breit and f then
		local hof = w.siegel({ breit = breit * 1.45, f = f, h = 1.4, fein = 20, rang = 2, malen = function(st: Stift)
			if not st.grob then st.scheibe(1, { f }, { 1, 1, 1, 1, 1, 1, 1, 0.5, 0.74, 0.88, 0.96, 1 }) end
		end })
		w.stapel(hof, 0)
		w.immer(function(t)
			w.leg(hof, CF(0, HOEHE - 0.03, 0))
			w.hell(hof, 0.85 + 0.15 * sin(t * 2.1) + puls * 0.8)
		end)
	end
	for i, x in l do w.stapel(x.k, i) end
	w.immer(function(t, dt)
		puls = max(0, puls - dt * 2.6)
		for i, x in l do
			local dreh = t * x.tempo
			if x.sprung then -- springt ruckweise weiter
				local tick = floor(t * 2.4)
				dreh = (tick + weich((t * 2.4 - tick) * 2.6)) * x.sprung
			end
			w.leg(x.k, CF(0, x.hoch or (HOEHE + 0.035 * (i - 1)), 0) * W(0, dreh, 0))
			w.hell(x.k, (x.ruhe or 0.92) + (x.atem or 0.07) * sin(t * 2.1 + i * 1.7) + puls * 0.7)
		end
	end)
	return function(k: number) puls = max(puls, k) end
end

-- ---------- gewöhnlich und ungewöhnlich: schlichter, aber genauso scharf ----------
-- Spirale von innen nach außen, an beiden Enden dünn: als Linienzug
local function spirale(st: Stift, ab: number, r0: number, r1: number, dreh: number, dick: number, f: Color3)
	local l: { { number } } = {}
	for i = 0, 30 do
		local k = i / 30
		local x, y = ort(ab + dreh * k, r0 + (r1 - r0) * k)
		table.insert(l, { x, y })
	end
	st.weg(l, dick, f)
end
-- Eisstern mit Seitenästen
local function eisstern(st: Stift, r: number, dick: number, hell: Color3, f: Color3, ab: number)
	for i = 0, 5 do
		local a = ab + i / 6 * ZWEI
		local x, y = cos(a), sin(a)
		st.linie(0, 0, x * r, y * r, dick * 2.4, f, 0.35)
		st.linie(0, 0, x * r, y * r, dick, hell)
		for z, k in { 0.36, 0.55, 0.72, 0.86 } do
			local l = ({ 0.17, 0.25, 0.19, 0.1 })[z] * r
			for d = -1, 1, 2 do
				local b = a + d * 1.047
				st.linie(x * k * r, y * k * r, x * k * r + cos(b) * l, y * k * r + sin(b) * l, dick * 0.8, hell)
				if z == 2 and not st.grob then
					local mx, my = x * k * r + cos(b) * l * 0.6, y * k * r + sin(b) * l * 0.6
					st.linie(mx, my, mx + x * l * 0.4, my + y * l * 0.4, dick * 0.6, f)
				end
			end
		end
	end
end

return {
	zuf = zuf, weich = weich, kreis = kreis, misch = misch, schein = schein, fleck = fleck, nebel = nebel, welle = welle,
	glimmen = glimmen, flammen = flammen, glitzern = glitzern, kristall = kristall, saeulen = saeulen, zacken = zacken, blitz = blitz, nachglut = nachglut,
	ort = ort, grund = grund, lichtreif = lichtreif, flechtwerk = flechtwerk, bluetenkranz = bluetenkranz, perlen = perlen, striche = striche, sternzug = sternzug,
	vieleck = vieleck, zahnkranz = zahnkranz, lanze = lanze, zacke = zacke, steinchen = steinchen, funkelstern = funkelstern, zackenblitz = zackenblitz, entladung = entladung,
	figur = figur, HOEHE = HOEHE, lagen = lagen, spirale = spirale, eisstern = eisstern,
}
