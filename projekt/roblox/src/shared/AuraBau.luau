--!strict
-- Bauanleitungen aller Auren aus Zier.luau: je Aura eine Funktion mit demselben Namen. Den Baukasten (w) gibt AuraBild.luau.
-- Eine Aura besteht aus Lichtschichten: Schein hinter dem Körper, Licht am Boden, Flammen/Funken, Leuchtbänder, Strahlen, Zeichen und Kreise.
-- Dieselbe Bauanleitung gilt in der Spielwelt und für das Bild im Menü. Maße in Studs für einen normalen Roboter, 0 = Sohlen, −Z = vorn.
-- Das Wichtigste zuerst und mit rang = 1: Auf schwachen Geräten ist nach wenigen Schichten Schluss (rang 2 = ab „Mittel“, 3 = nur „Hoch“).
local B = {}
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local NEON, GLAS, FELD = Enum.Material.Neon, Enum.Material.Glass, Enum.Material.ForceField
local sin, cos, floor, max, min, clamp, abs, PI, ZWEI = math.sin, math.cos, math.floor, math.max, math.min, math.clamp, math.abs, math.pi, math.pi * 2
local WEISS, SCHWARZ = C(255, 255, 255), C(0, 0, 0)

export type Stein = { p: any, cf: CFrame, g: Vector3, durch: number, weld: any }
export type Gruppe = { kern: any, motor: any, steine: { Stein }, lage: CFrame, mal: number, blass: number }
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
B.weich = weich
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

local BAU: { [string]: (Bauer) -> () } = {}
B.BAU = BAU
-- So viel Platz braucht eine Aura im Bild des Menüs: Höhe über den Sohlen und Breite zu jeder Seite (ohne Eintrag das Übliche)
local PLATZ: { [string]: { number } } = {
	["Phönixglut"] = { 6.7, 4.4 }, ["Matrixregen"] = { 6.4, 3.4 }, ["Supernova"] = { 6.6, 4 }, ["Schwarzes Loch"] = { 6.2, 3.8 }, ["Donnergott"] = { 7.5, 3.4 }, ["Kaiserglanz"] = { 7.5, 3.8 }, ["Drachenfeuer"] = { 6.3, 3.6 }, ["Regenbogen-Prisma"] = { 7.6, 3.6 },
	["Rosenregen"] = { 6.8, 3.7 }, ["Rubinsplitter"] = { 5.9, 3.6 }, ["Roter Blitz"] = { 6.4, 3.5 }, ["Vulkan"] = { 6.6, 3.7 }, ["Blutmond"] = { 6.8, 4.3 }, ["Dämonenschwingen"] = { 7, 4.7 },
}
function B.platz(name: string): (number, number)
	local p = PLATZ[name]
	return if p then p[1] else 5.7, if p then p[2] else 3.5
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
-- Erfundene Runen aus Klingen: spitze Striche wie mit dem Messer geritzt (keine Buchstaben, keine echten Runen). Feld −0,6 … 0,6 breit und −0,9 … 0,9 hoch
-- k = Klingen { x0, y0, x1, y1, Breite }, p = Punkte { x, y, Radius }
local GLYPHEN: { { k: { { number } }, p: { { number } } } } = {
	{ k = { { -0.5, -0.7, 0, 0.6, 0.1 }, { -0.16, -0.88, 0.3, 0.9, 0.13 }, { 0.22, -0.66, 0.56, 0.42, 0.09 } }, p = { { -0.44, 0.46, 0.11 } } }, -- Krallenspur
	{ k = { { -0.6, 0, 0.05, 0.46, 0.1 }, { -0.05, 0.46, 0.6, 0, 0.1 }, { -0.6, 0, 0.05, -0.46, 0.1 }, { -0.05, -0.46, 0.6, 0, 0.1 }, { 0, 0.94, 0, 0.52, 0.08 }, { 0, -0.94, 0, -0.52, 0.08 } }, p = { { 0, 0, 0.15 } } }, -- Auge
	{ k = { { 0.42, 0.9, -0.36, 0.3, 0.12 }, { -0.38, 0.46, -0.38, -0.46, 0.11 }, { 0.42, -0.9, -0.36, -0.3, 0.12 }, { -0.02, -0.2, 0.52, 0.22, 0.09 } }, p = { { 0.12, 0.42, 0.1 } } }, -- Sichel
	{ k = { { -0.52, -0.88, 0.44, 0.88, 0.14 }, { -0.5, 0.62, 0.5, -0.5, 0.11 } }, p = { { -0.52, -0.06, 0.1 }, { 0.52, 0.14, 0.1 } } }, -- gekreuzte Klingen
	{ k = { { -0.62, 0.7, 0.62, 0.78, 0.1 }, { -0.44, 0.6, -0.3, -0.24, 0.1 }, { 0, 0.6, 0.02, -0.92, 0.13 }, { 0.44, 0.62, 0.32, -0.24, 0.1 } }, p = { { -0.3, -0.62, 0.09 }, { 0.34, -0.62, 0.09 } } }, -- Reißzähne
	{ k = { { -0.42, -0.88, -0.14, 0.84, 0.12 }, { 0.42, -0.88, 0.14, 0.84, 0.12 }, { -0.62, 0, 0.62, 0.16, 0.09 } }, p = { { 0, -0.5, 0.11 } } }, -- Tor
	{ k = { { -0.38, -0.9, 0.36, 0.9, 0.13 }, { -0.14, -0.34, 0.46, -0.5, 0.09 }, { 0.02, 0.04, 0.58, -0.02, 0.09 }, { 0.06, 0.34, -0.5, 0.62, 0.09 } }, p = { { -0.4, 0.12, 0.09 } } }, -- Feder
	{ k = { { 0, 0.94, -0.46, 0.04, 0.11 }, { 0, 0.94, 0.46, 0.04, 0.11 }, { -0.46, -0.08, 0, -0.94, 0.11 }, { 0.46, -0.08, 0, -0.94, 0.11 }, { 0, 0.44, 0, -0.44, 0.13 } }, p = {} }, -- Schlangenauge
}
-- scharf = gefüllte Klingen mit Licht- und Schattenseite und dunklem Saum (groß, nah am Betrachter), sonst einfache Striche (klein, am Boden)
local function glyphe(st: Stift, nr: number, x: number, y: number, g: number, dreh: number, f: Color3, saum: Color3?)
	local z = GLYPHEN[(nr - 1) % #GLYPHEN + 1]
	local quer: number = if (nr - 1) // #GLYPHEN % 2 == 1 then -1 else 1 -- die zweite Runde ist gespiegelt
	local c, s = cos(dreh), sin(dreh)
	local function bei(px: number, py: number): (number, number)
		px *= quer
		return x + (px * c - py * s) * g, y + (py * c + px * s) * g
	end
	if saum then
		for _, k in z.k do
			local x0, y0 = bei(k[1], k[2])
			local x1, y1 = bei(k[3], k[4])
			local lx, ly = x1 - x0, y1 - y0
			local l = max(0.001, math.sqrt(lx * lx + ly * ly))
			local nx, ny = -ly / l * k[5] * g, lx / l * k[5] * g
			local mx, my = x0 + lx * 0.44, y0 + ly * 0.44
			st.weg({ { x0, y0 }, { mx + nx, my + ny }, { x1, y1 }, { mx - nx, my - ny } }, 0.13 * g, saum, true)
		end
	end
	for _, k in z.k do
		local x0, y0 = bei(k[1], k[2])
		local x1, y1 = bei(k[3], k[4])
		if saum then lanze(st, x0, y0, x1, y1, k[5] * g, misch(f, WEISS, 0.55), f) else st.linie(x0, y0, x1, y1, k[5] * g * 1.5, f) end
	end
	if st.grob then return end
	for _, p in z.p do
		local u, v = bei(p[1], p[2])
		if saum then st.punkt(u, v, p[3] * g * 1.7, saum) end
		st.punkt(u, v, p[3] * g, f)
	end
end
-- n Runen im Kreis, Füße nach innen
local function runen(st: Stift, n: number, r: number, g: number, f: Color3, ab: number?)
	local schritt = if st.grob then 2 else 1
	for i = 0, n - 1, schritt do
		local a = i / n * ZWEI
		local x, y = ort(a, r)
		glyphe(st, i + 1 + (ab or 0), x, y, g, a - PI / 2, f)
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
-- Schollen: ein Feld aus Vielecken, die lückenlos aneinander stoßen (jede Stelle gehört zum nächsten Keim); luft = Fuge dazwischen
local function schollen(n: number, saat: number, luft: number): { { x: number, y: number, r: number, ecken: { { number } } } }
	local keime: { { number } } = {}
	for i = 1, n do
		local r, a = 0.9 * math.sqrt((i - 0.4) / n), i * 2.39996 + (zuf(i, saat) - 0.5) * 0.7
		table.insert(keime, { cos(a) * r, sin(a) * r })
	end
	local aus: { { x: number, y: number, r: number, ecken: { { number } } } } = {}
	for i, k in keime do
		local ecken: { { number } } = {}
		for j = 0, 19 do
			local x, y = ort(j / 20 * ZWEI, 0.9 + 0.07 * zuf(j, saat + 1))
			table.insert(ecken, { x, y })
		end
		for j, g in keime do
			if j == i then continue end
			-- nur die Seite behalten, die näher an k liegt
			local mx, my, nx, ny = (k[1] + g[1]) / 2, (k[2] + g[2]) / 2, g[1] - k[1], g[2] - k[2]
			local neue: { { number } } = {}
			for e, p in ecken do
				local q = ecken[e % #ecken + 1]
				local dp, dq = (p[1] - mx) * nx + (p[2] - my) * ny, (q[1] - mx) * nx + (q[2] - my) * ny
				if dp <= 0 then table.insert(neue, p) end
				if (dp < 0 and dq > 0) or (dp > 0 and dq < 0) then
					local u = dp / (dp - dq)
					table.insert(neue, { p[1] + (q[1] - p[1]) * u, p[2] + (q[2] - p[2]) * u })
				end
			end
			ecken = neue
			if #ecken < 3 then break end
		end
		if #ecken < 3 then continue end
		local cx, cy = 0, 0
		for _, p in ecken do cx, cy = cx + p[1] / #ecken, cy + p[2] / #ecken end
		local klein: { { number } } = {}
		for _, p in ecken do
			local dx, dy = p[1] - cx, p[2] - cy
			local l = max(0.001, math.sqrt(dx * dx + dy * dy))
			local m = max(0.2, 1 - luft / l)
			local q = { cx + dx * m, cy + dy * m }
			local vor = klein[#klein]
			-- winzige Kanten weglassen, sie kosten nur Rechenzeit
			if not vor or (vor[1] - q[1]) ^ 2 + (vor[2] - q[2]) ^ 2 > 0.0016 then table.insert(klein, q) end
		end
		if #klein >= 3 then table.insert(aus, { x = cx, y = cy, r = math.sqrt(cx * cx + cy * cy), ecken = klein }) end
	end
	return aus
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

-- ---------- die Kreise selbst: BODEN[Name](w) baut sie und dreht sie; zurück kommt puls(k): kurz aufleuchten ----------
local BODEN: { [string]: (Bauer) -> (number) -> () } = {}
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

-- eine große Rose von oben: fünf Kränze, jedes Blatt innen dunkel und am Rand hell
local function rosenbluete(st: Stift, g: number)
	for lage, l in { { 9, 0.62, 0.35, C(74, 0, 18), C(170, 10, 40) }, { 8, 0.47, 0.32, C(96, 0, 24), C(196, 18, 50) }, { 6, 0.33, 0.28, C(118, 2, 28), C(222, 30, 62) }, { 5, 0.2, 0.22, C(140, 4, 32), C(244, 52, 82) }, { 3, 0.09, 0.16, C(150, 6, 34), C(255, 92, 116) } } :: { { any } } do
		if st.grob and lage % 2 == 0 then continue end
		for i = 0, l[1] - 1 do
			local x, y = ort(lage * 0.55 + i / l[1] * ZWEI, l[2] * g)
			st.scheibe(l[3] * g, { l[4], l[4], misch(l[4], l[5], 0.55), l[5] }, { 0, 0, 0, 0 }, x, y, if st.grob then nil else C(255, 138, 156))
		end
	end
	local kern: { { number } } = {}
	for i = 0, 26 do
		local a = i * 0.52
		local x, y = ort(a, 0.012 + 0.0047 * i * g)
		table.insert(kern, { x, y })
	end
	st.weg(kern, 0.014, C(104, 0, 24))
end
BODEN["Rosenregen"] = function(w: Bauer): (number) -> ()
	local rot, hell = w.f[1], w.f[2]
	local kelch = w.siegel({ breit = 7.8, f = rot, h = 1.25, fein = 62, rang = 1, malen = function(st: Stift)
		grund(st, C(38, 0, 12), rot, 0.74)
		bluetenkranz(st, 14, 0.46, 0.93, C(58, 0, 16), C(150, 6, 36), PI / 14, C(214, 48, 78))
		bluetenkranz(st, 14, 0.4, 0.84, C(104, 0, 26), C(236, 38, 70), 0, C(255, 156, 170))
		lichtreif(st, 0.955, 0.008, rot, hell)
		flechtwerk(st, 0.9, 0.02, 25, 2, 0.006, C(255, 190, 200), hell)
		perlen(st, 14, 0.959, 0.02, rot, WEISS, PI / 14)
	end })
	local bluete = w.siegel({ breit = 4.7, f = rot, h = 1.2, fein = 72, rang = 1, malen = function(st: Stift) rosenbluete(st, 1) end })
	local licht = w.siegel({ breit = 7.8, f = rot, h = 1.5, fein = 50, rang = 2, malen = function(st: Stift)
		for i = 0, 1 do st.bogen(0.955, 0.02, WEISS, rot, 0.3, i * 180) end
	end })
	return lagen(w, { { k = kelch, tempo = 0.16 }, { k = bluete, tempo = -0.24 }, { k = licht, tempo = 1.3 } }, 7.8, rot)
end

-- Brillantschliff von oben: Tafel, Sterne, Drachen und Rand, jede Fläche nach ihrer Neigung zum Licht getönt
local function schliff(st: Stift, ton: (number, number) -> Color3, nur: ((number) -> boolean)?, durch: number?)
	local nr = 0
	local function f(a0: number, r0: number, a1: number, r1: number, a2: number, r2: number)
		nr += 1
		if nur and not nur(nr) then return end
		local x0, y0 = ort(a0, r0)
		local x1, y1 = ort(a1, r1)
		local x2, y2 = ort(a2, r2)
		st.dreieck(x0, y0, x1, y1, x2, y2, ton(math.atan2(y0 + y1 + y2, x0 + x1 + x2), nr), durch)
	end
	local E = ZWEI / 8
	for k = 0, 7 do
		local a = k * E
		f(0, 0, a - E / 2, 0.36, a + E / 2, 0.36) -- Tafel
		f(a, 0.58, a - E / 2, 0.36, a + E / 2, 0.36) -- Stern
		f(a + E / 2, 0.36, a, 0.58, a + E / 2, 0.93) -- Drachen, zwei Hälften
		f(a + E / 2, 0.36, a + E, 0.58, a + E / 2, 0.93)
		f(a, 0.58, a - E / 2, 0.93, a, 0.93) -- Rand
		f(a, 0.58, a, 0.93, a + E / 2, 0.93)
	end
end
BODEN["Rubinsplitter"] = function(w: Bauer): (number) -> ()
	local rot, rosa = w.f[1], w.f[2]
	local tief, mitte, licht = C(66, 0, 16), C(204, 4, 38), C(255, 96, 122)
	local stein = w.siegel({ breit = 7.2, f = rot, h = 1.2, fein = 60, rang = 1, malen = function(st: Stift)
		schliff(st, function(a, nr)
			local l = clamp(0.5 + 0.34 * cos(a - 2.2) + (if nr % 2 == 0 then 0.16 else -0.16) + 0.24 * (zuf(nr, 3) - 0.5), 0, 1)
			return if l < 0.55 then misch(tief, mitte, l / 0.55) else misch(mitte, licht, (l - 0.55) / 0.45)
		end)
		local stern: { { number } }, zack: { { number } } = {}, {}
		for i = 0, 15 do
			local a = i / 16 * ZWEI
			local x, y = ort(a, if i % 2 == 0 then 0.58 else 0.36)
			table.insert(stern, { x, y })
			x, y = ort(a, if i % 2 == 0 then 0.58 else 0.93)
			table.insert(zack, { x, y })
		end
		st.weg(stern, 0.008, rosa, true)
		st.weg(zack, 0.008, rosa, true)
		vieleck(st, 8, 0.36, 0.007, rosa, PI / 8)
		vieleck(st, 16, 0.93, 0.012, C(255, 190, 200), 0)
		for i = 0, 7 do
			local x0, y0 = ort(i * PI / 4, 0.58)
			local x1, y1 = ort(i * PI / 4, 0.93)
			st.linie(x0, y0, x1, y1, 0.006, rosa, 0.25)
		end
		lichtreif(st, 0.972, 0.006, rot, rosa)
	end })
	-- Funkeln: drei Gruppen von Flächen blitzen abwechselnd auf
	local blitze = {}
	for g = 0, 2 do
		blitze[g + 1] = w.siegel({ breit = 7.2, f = rosa, h = 1.6, fein = 50, rang = 2 + g // 2, malen = function(st: Stift)
			schliff(st, function() return C(255, 176, 190) end, function(nr) return floor(zuf(nr, 11) * 7) == g end, 0.2)
		end })
	end
	for g, k in blitze do w.stapel(k, 1 + g) end
	w.immer(function(t)
		for g, k in blitze do
			w.leg(k, CF(0, HOEHE + 0.02 * g, 0) * W(0, t * 0.18, 0))
			w.hell(k, max(0, sin(t * 1.9 + g * 2.1)) ^ 6)
		end
	end)
	return lagen(w, { { k = stein, tempo = 0.18 } }, 7.2, rot)
end

BODEN["Roter Blitz"] = function(w: Bauer): (number) -> ()
	local rot, hell = w.f[1], w.f[2]
	local SATT = C(255, 6, 28)
	local rad = w.siegel({ breit = 7.4, f = rot, h = 1.4, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(34, 0, 10), rot, 0.74)
		lichtreif(st, 0.955, 0.01, rot, hell)
		lichtreif(st, 0.74, 0.006, rot, hell)
		striche(st, 60, 0.915, 0.94, 0.007, hell, 5, 0.885)
		for i = 0, 11 do zackenblitz(st, i / 12 * ZWEI, 0.825, if i % 2 == 0 then 0.075 else 0.05, C(255, 214, 210), SATT) end
		zahnkranz(st, 24, 0.69, 0.715, 0.006, rot)
	end })
	local stern = w.siegel({ breit = 5.2, f = rot, h = 1.3, fein = 64, rang = 2, malen = function(st: Stift)
		sternzug(st, 12, 5, 0.96, 0.03, C(170, 0, 28))
		sternzug(st, 12, 5, 0.96, 0.011, C(255, 150, 150))
		perlen(st, 12, 0.96, 0.026, rot, WEISS)
	end })
	-- drei Blitzfiguren im Boden, die abwechselnd aufzucken
	local figuren = {}
	for z = 1, 3 do
		figuren[z] = w.siegel({ breit = 7, f = rot, h = 1.8, fein = 60, rang = if z == 1 then 2 else 3, malen = function(st: Stift)
			entladung(st, 7, z * 17, 0.1, 0.93, 0.013, C(255, 226, 222), SATT)
		end })
	end
	for z, k in figuren do w.stapel(k, 2 + z) end
	local wach, seit, stark = 1, -9, 1
	w.immer(function(t)
		if t - seit > 0.42 + 0.5 * zuf(floor(seit * 10), 4) or t < seit then
			seit, wach = t, wach % 3 + 1
			stark = 0.7 + 0.3 * math.random()
		end
		for z, k in figuren do
			w.leg(k, CF(0, HOEHE + 0.05, 0) * W(0, z * 2 + floor(t * 1.7) * 0.9, 0))
			w.hell(k, if z == wach then nachglut(t - seit) * stark + max(0, 0.34 - (t - seit) * 0.8) else 0)
		end
	end)
	return lagen(w, { { k = rad, tempo = 0, sprung = PI / 12 }, { k = stern, tempo = -0.7 } }, 7.4, rot)
end

-- Der Vulkan arbeitet in Runden: Ruhe mit kleinen Geysiren, Grollen, Ausbruch, Abkühlen. Zurück kommen Sekunden seit dem Ausbruch, Grollen (0 … 1), Ausbruch (1 → 0) und die Runde
local AUSBRUCH = 5.4
local function vulkanzeit(t: number): (number, number, number, number)
	local s = t % AUSBRUCH
	return s, weich((s - 3.9) / 1.4), max(0, 1 - s / 1.7) ^ 1.3, floor(t / AUSBRUCH)
end
BODEN["Vulkan"] = function(w: Bauer): (number) -> ()
	local rot = w.f[1]
	local BREIT = 8.2
	local see = w.siegel({ breit = BREIT, f = rot, h = 1.5, fein = 50, rang = 1, malen = function(st: Stift)
		st.scheibe(0.99, { C(255, 214, 120), C(255, 138, 30), C(246, 72, 12), C(196, 22, 4), C(110, 6, 4) }, { 0, 0, 0, 0.05, 1 })
	end })
	-- Unter der Kruste kreist die Lava: zwei Lagen Strudel in verschiedenem Tempo, man sieht sie in den Fugen fließen
	local strom = {}
	for z = 1, 2 do
		strom[z] = w.siegel({ breit = BREIT, f = rot, h = if z == 1 then 1.3 else 2, fein = 40, rang = 1 + z, malen = function(st: Stift)
			if st.grob then return end
			local n = if z == 1 then 9 else 13
			for i = 0, n - 1 do
				local zug: { { number } } = {}
				local ab, r0 = i / n * ZWEI, 0.12 + 0.3 * zuf(i, 70 + z)
				for j = 0, 15 do
					local r = r0 + (0.93 - r0) * j / 15
					local x, y = ort(ab + (if z == 1 then 1.5 else -1.2) * r + 0.09 * sin(j * 0.75 + i), r)
					table.insert(zug, { x, y })
				end
				st.weg(zug, if z == 1 then 0.075 else 0.034, if z == 1 then C(150, 14, 4) else C(255, 244, 170))
			end
		end })
	end
	-- Kruste in drei Gruppen: Jede schwimmt für sich, so gehen die Fugen auf und zu
	local gruppen = if w.stufe >= 2 then 3 else 1
	local felder = schollen(22, 3, 0.044)
	local kruste = {}
	for g = 1, gruppen do
		kruste[g] = w.siegel({ breit = BREIT, f = rot, h = 1, fein = 60, rang = 1, malen = function(st: Stift)
			for i, z in if st.grob then schollen(9, 3, 0.05) else felder do
				if i % gruppen ~= g - 1 then continue end
				local v = 13 + 15 * zuf(i, 6)
				local f, kante = C(v + 14, v * 0.62, v * 0.56), C(v + 34, v * 0.9, v * 0.78)
				for e = 2, #z.ecken - 1 do
					local a, b, c = z.ecken[1], z.ecken[e], z.ecken[e + 1]
					if e > 2 then st.linie(a[1], a[2], b[1], b[2], 0.014, f) end -- deckt den Haarriss zwischen den Dreiecken
					st.dreieck(a[1], a[2], b[1], b[2], c[1], c[2], f)
				end
				st.weg(z.ecken, 0.014, misch(C(255, 132, 34), C(168, 18, 4), clamp(z.r, 0, 1)), true)
				if not st.grob then
					-- etwas kleinere, hellere Oberkante: Die Scholle bekommt Dicke
					local innen: { { number } } = {}
					for _, p in z.ecken do table.insert(innen, { z.x + (p[1] - z.x) * 0.8, z.y + (p[2] - z.y) * 0.8 }) end
					st.weg(innen, 0.007, kante, true)
					local a = zuf(i, 21) * ZWEI
					local l = 0.04 + 0.05 * zuf(i, 22)
					st.weg({ { z.x - cos(a) * l, z.y - sin(a) * l }, { z.x + 0.02 * sin(a), z.y }, { z.x + cos(a + 0.5) * l, z.y + sin(a + 0.5) * l } }, 0.008, C(140, 20, 6))
				end
			end
		end })
	end
	-- Glut läuft in Wellen von innen nach außen durch die Fugen
	local adern = {}
	for zone = 0, 2 do
		adern[zone + 1] = w.siegel({ breit = BREIT, f = rot, h = 2, fein = 46, rang = 2 + zone // 2, malen = function(st: Stift)
			for _, z in schollen(22, 3, 0.012) do
				if clamp(floor(z.r * 3.2), 0, 2) == zone then st.weg(z.ecken, 0.013, C(255, 214, 120), true) end
			end
		end })
	end
	-- Beim Ausbruch laufen zwei Glutringe über die Kruste
	local setzen: { (number, number) -> () } = {}
	local ringe = w.siegel({ breit = BREIT, f = rot, h = 2.4, fein = 40, rang = 2, malen = function(st: Stift)
		setzen[1] = st.lichtwelle(0.97, C(255, 150, 50), 0.5)
		setzen[2] = st.laufring(0.016, C(255, 240, 180))
	end })
	w.stapel(see, 0.5)
	for z, k in strom do w.stapel(k, 0.5 + z * 0.5) end
	for g, k in kruste do w.stapel(k, 2 + g * 0.2) end
	for zone, k in adern do w.stapel(k, 3 + zone * 0.4) end
	if ringe then w.stapel(ringe, 5) end
	local puls = lagen(w, {}, 7.8, rot)
	w.immer(function(t)
		local s, grollt, aus = vulkanzeit(t)
		w.leg(see, CF(0, HOEHE, 0))
		w.hell(see, 0.86 + 0.1 * sin(t * 2.1) + 0.3 * grollt + 0.7 * aus)
		for z, k in strom do
			w.leg(k, CF(0, HOEHE + 0.01 * z, 0) * W(0, t * (if z == 1 then 0.26 else -0.4) + 0.12 * sin(t * 0.9 + z), 0))
			w.hell(k, 0.85 + 0.15 * sin(t * 2.6 + z * 2) + 0.3 * grollt + 0.5 * aus)
		end
		for g, k in kruste do
			local a = g / gruppen * ZWEI
			local weit = if gruppen == 1 then 0 else 0.045 + 0.03 * sin(t * 0.9 + g * 2.1) + 0.1 * aus
			local bebt = 0.035 * grollt
			w.leg(k, CF(cos(a) * weit + bebt * sin(t * 47 + g * 2), HOEHE + 0.035, sin(a) * weit + bebt * sin(t * 53 + g * 3)) * W(0, 0.012 * sin(t * 0.7 + g * 2), 0))
			w.hell(k, 1 + 0.25 * grollt + 0.6 * aus)
		end
		for zone, k in adern do
			w.leg(k, CF(0, HOEHE + 0.06, 0))
			-- in Ruhe eine langsame Welle, beim Grollen immer schneller
			w.hell(k, 0.08 + 0.8 * max(0, sin(t * 2 - zone * 1.1)) ^ 3 + grollt * (0.4 + 0.4 * sin(t * 15 - zone * 1.4)) + aus * 0.9)
		end
		w.leg(ringe, CF(0, HOEHE + 0.08, 0))
		w.hell(ringe, 1)
		for i, setz in setzen do
			local u = (s - 0.12 * (i - 1)) / 0.75
			setz(0.08 + 0.88 * (1 - (1 - clamp(u, 0, 1)) ^ 2), if u <= 0 or u >= 1 then 1 else 0.1 + 0.9 * u * u)
		end
	end)
	return puls
end


-- Mondfinsternis alle elf Sekunden: so weit ist der Schatten (−1 … 1, 0 = ganz davor), wie dunkel es ist (0 … 1) und das Aufblitzen, wenn der Rand wieder frei wird
local FINSTER = 11
local function finsternis(t: number): (number, number, number)
	local u = (t % FINSTER) / FINSTER
	local ort = -1 + weich((u - 0.4) / 0.24) + weich((u - 0.75) / 0.17)
	return ort, weich((1 - abs(ort)) * 1.15), max(0, 1 - abs(u - 0.785) * 20)
end
BODEN["Blutmond"] = function(w: Bauer): (number) -> ()
	local rot, hell = w.f[1], w.f[2]
	local NACHT = C(26, 0, 10)
	local MOND, BREIT = 0.68, 9 -- Anteil des Mondes am ganzen Kreis
	local himmel = w.siegel({ breit = BREIT, f = rot, h = 1.35, fein = 56, rang = 1, malen = function(st: Stift)
		grund(st, NACHT, rot, 0.8)
		lichtreif(st, 0.962, 0.008, rot, hell)
		flechtwerk(st, 0.915, 0.024, 30, 3, 0.005, rot, C(255, 120, 90))
		for i = 1, if st.grob then 0 else 18 do
			local x, y = ort(zuf(i, 33) * ZWEI, 0.7 + 0.17 * zuf(i, 34))
			st.punkt(x, y, 0.004 + 0.006 * zuf(i, 35), hell, 0.2)
		end
	end })
	-- Feuerkranz: zwei Lagen Zungen drehen gegeneinander, darüber feine Strahlen
	local kranz = {}
	for z = 1, 2 do
		kranz[z] = w.siegel({ breit = BREIT, f = rot, h = 1.6, fein = 50, rang = 1 + z, malen = function(st: Stift)
			-- weiche Glut direkt am Mondrand, darauf schlanke Zungen, die sich im Kreis neigen
			if z == 1 then st.scheibe(0.93, { C(255, 90, 40), C(255, 90, 40), C(255, 116, 60), C(214, 20, 18), C(120, 0, 20) }, { 0, 0, 0, 0, 0, 0, 0, 0, 0.12, 0.45, 0.8, 1 }) end
			local n = if z == 1 then 26 else 20
			for i = 0, n - 1 do
				local lang = 0.06 + 0.17 * zuf(i, 8 + z) ^ 1.4
				if z == 1 then
					zacke(st, i / n * ZWEI, MOND - 0.03, MOND + lang, 0.062, C(232, 36, 22), C(150, 6, 18), 0.13)
				else
					zacke(st, i / n * ZWEI, MOND - 0.03, MOND + lang * 0.85, 0.034, C(255, 196, 130), C(255, 104, 44), -0.1)
				end
			end
		end })
	end
	local strahlen = w.siegel({ breit = BREIT, f = rot, h = 2, fein = 46, rang = 3, malen = function(st: Stift)
		for i = 0, 19 do
			local a, l = i / 20 * ZWEI, 0.08 + 0.2 * zuf(i, 9)
			local r = MOND + l / 2
			st.kapsel(cos(a) * r, sin(a) * r, 0.007 + 0.01 * zuf(i, 10), l, 90 - math.deg(a), if i % 3 == 0 then WEISS else hell, 0.95, 0.1)
		end
	end })
	-- der Mond selbst: Meere, Krater mit Licht- und Schattenseite, Strahlen des großen Kraters. Der Erdschatten zieht darüber
	local schieb: ((number, number) -> ())? = nil
	local mond = w.siegel({ breit = BREIT * MOND, f = rot, h = 1.45, fein = 76, rang = 1, malen = function(st: Stift)
		st.punkt(0, 0, 0.985, C(140, 8, 14), 0, C(255, 190, 150), 0.012)
		st.scheibe(0.98, { C(170, 12, 16), C(170, 12, 16), C(112, 2, 14) }, { 0.2, 0.2, 0.2 })
		st.scheibe(0.74, { C(255, 168, 112), C(255, 122, 74), C(240, 62, 40), C(200, 24, 22), C(170, 12, 16) }, { 0, 0.1, 0.35, 0.7, 1 }, -0.2, 0.2) -- oben links hell, unten rechts dunkel
		-- Meere: jedes aus mehreren Flecken, damit kein runder Punkt daraus wird
		for i, m in { { 0.32, 0.36, 0.26 }, { 0.02, -0.12, 0.3 }, { -0.44, -0.3, 0.22 }, { 0.5, -0.32, 0.2 }, { -0.16, 0.62, 0.17 }, { 0.16, -0.64, 0.17 } } do
			if st.grob and i > 3 then break end
			for j = 0, if st.grob then 0 else 3 do
				local a, q = zuf(i, 40 + j) * ZWEI, if j == 0 then 0 else 0.62
				local x, y = m[1] + cos(a) * m[3] * q, m[2] + sin(a) * m[3] * q
				st.punkt(x, y, m[3] * (if j == 0 then 0.8 else 0.34 + 0.3 * zuf(i, 50 + j)), misch(C(172, 26, 24), C(112, 4, 14), clamp(0.5 + (m[1] - m[2]) * 0.7, 0, 1)))
			end
		end
		for i = 0, if st.grob then -1 else 15 do
			local a, l = i / 16 * ZWEI + 0.2, 0.18 + 0.34 * zuf(i, 4)
			st.kapsel(-0.3 + cos(a) * (0.08 + l / 2), 0.16 + sin(a) * (0.08 + l / 2), 0.014, l, 90 - math.deg(a), C(255, 206, 172), 1, 0.35)
		end
		for i = 1, if st.grob then 5 else 20 do
			local a, r = zuf(i, 1) * ZWEI, 0.88 * math.sqrt(zuf(i, 2))
			local g = if i == 1 then 0.1 else 0.02 + 0.07 * zuf(i, 3) ^ 2
			local x, y = cos(a) * r, sin(a) * r
			if i == 1 then x, y = -0.3, 0.16 end
			st.punkt(x, y, g, C(126, 8, 14), 0.1)
			if not st.grob and g > 0.03 then
				st.punkt(x + g * 0.16, y - g * 0.16, g * 0.74, C(188, 30, 26), 0.25)
				st.segment(x, y, g, 0.009, C(255, 178, 136), PI * 1.25, PI * 2.25) -- der Rand fängt unten rechts das Licht
				st.segment(x, y, g, 0.009, C(70, 0, 10), PI * 0.25, PI * 1.25)
			end
		end
		schieb = st.schatten(0.985, C(20, 0, 6))
	end })
	-- Wolkenschleier ziehen über den Mond
	local wolken = {}
	for k = 1, 2 do
		wolken[k] = w.siegel({ breit = 5.6, f = rot, h = 1, fein = 36, rang = 1 + k, malen = function(st: Stift)
			for i = 1, if st.grob then 0 else 9 do -- lange, weiche Streifen, nach beiden Seiten auslaufend
				local y = -0.72 + 0.16 * i + 0.05 * zuf(i, 50 + k)
				local x, l = -0.25 + 0.5 * zuf(i, 54 + k), (0.3 + 0.35 * zuf(i, 58 + k)) * math.sqrt(1 - y * y)
				local dick = 0.03 + 0.05 * zuf(i, 62 + k)
				st.kapsel(x + l / 2, y, dick, l, -90, C(34, 0, 10), 0.4, 1)
				st.kapsel(x - l / 2, y, dick, l, 90, C(34, 0, 10), 0.4, 1)
			end
		end })
	end
	-- Lichtringe laufen vom Mondrand nach außen; der Brillant blitzt am Rand auf, wenn der Schatten weicht
	local setzen: { (number, number) -> () } = {}
	local ringe = w.siegel({ breit = BREIT, f = rot, h = 1.9, fein = 44, rang = 2, malen = function(st: Stift)
		st.reif(MOND, 0.009, hell)
		for i = 1, 3 do setzen[i] = st.laufring(if i == 3 then 0.022 else 0.009, if i == 3 then C(255, 236, 214) else C(255, 120, 86)) end
	end })
	local brillant = w.siegel({ breit = BREIT, f = hell, h = 3, fein = 44, rang = 2, malen = function(st: Stift)
		if st.grob then return end
		st.bogen(MOND, 0.022, WEISS, rot, 0.55, 0)
		st.schein(0.3, C(255, 190, 150), 0.1, MOND, 0)
		funkelstern(st, MOND, 0, 0.26, WEISS, C(255, 190, 150))
	end })
	for i, k in { himmel or false, kranz[1] or false, kranz[2] or false, strahlen or false, mond or false, wolken[1] or false, wolken[2] or false, ringe or false, brillant or false } :: { any } do
		if k then w.stapel(k, i * 0.6) end
	end
	local puls = lagen(w, {}, 8, rot)
	local stoss = 0
	w.immer(function(t, dt)
		stoss = max(0, stoss - dt * 2.6)
		local lage, dunkel, auf = finsternis(t)
		local richtung = floor(t / FINSTER) * 2.4 -- jede Finsternis kommt aus einer anderen Richtung
		local dreh = t * 0.05
		w.leg(himmel, CF(0, HOEHE, 0) * W(0, t * 0.07, 0))
		w.hell(himmel, 0.92 + 0.3 * auf + stoss * 0.5)
		for z, k in kranz do
			w.leg(k, CF(0, HOEHE + 0.02 * z, 0) * W(0, t * (if z == 1 then 0.22 else -0.31), 0))
			w.hell(k, 0.72 + 0.16 * sin(t * (2.3 + z) + z * 2) + 0.7 * dunkel + 0.6 * auf + stoss * 0.6)
		end
		w.leg(strahlen, CF(0, HOEHE + 0.06, 0) * W(0, t * -0.12, 0))
		w.hell(strahlen, 0.3 + 0.12 * sin(t * 1.7) + 0.75 * dunkel + 0.8 * auf)
		w.leg(mond, CF(0, HOEHE + 0.08, 0) * W(0, dreh, 0))
		w.hell(mond, 0.94 + 0.07 * sin(t * 1.9) + 0.45 * auf + stoss * 0.6)
		if schieb then schieb(cos(richtung) * lage, sin(richtung) * lage) end
		for k, b in wolken do
			w.leg(b, CF(0.55 * sin(t * 0.23 + k * 2.1), HOEHE + 0.09 + 0.01 * k, 0.3 * cos(t * 0.17 + k)) * W(0, k * 0.8 + 0.1 * sin(t * 0.2 + k), 0))
			w.hell(b, 0.9)
		end
		w.leg(ringe, CF(0, HOEHE + 0.12, 0))
		w.hell(ringe, 0.9 + 0.3 * dunkel)
		for i, setz in setzen do
			local u = if i == 3 then ((t % FINSTER) / FINSTER - 0.775) * 9 else (t * 0.36 + i / 2) % 1
			setz(MOND + 0.28 * weich(u), if u <= 0 or u >= 1 then 1 else (if i == 3 then 0.05 else 0.3) + 0.7 * u * u)
		end
		w.leg(brillant, CF(0, HOEHE + 0.13, 0) * W(0, dreh + richtung + PI, 0))
		w.hell(brillant, auf * 1.3)
	end)
	return function(k: number)
		stoss = max(stoss, k)
		puls(k)
	end
end

BODEN["Dämonenschwingen"] = function(w: Bauer): (number) -> ()
	local rot, glut = w.f[1], w.f[2]
	local schlund = w.siegel({ breit = 7.8, f = rot, h = 1.35, fein = 60, rang = 1, malen = function(st: Stift)
		-- in der Mitte glüht es herauf
		st.scheibe(0.99, { C(255, 120, 40), C(190, 14, 10), C(54, 0, 8), C(28, 0, 6), C(28, 0, 6), rot }, { 0.05, 0.05, 0.1, 0.14, 0.3, 1 })
		-- Klingen, die sich wie ein Wirbel neigen
		for i = 0, 17 do
			local a = i / 18 * ZWEI
			zacke(st, a, 0.7, if i % 2 == 0 then 0.985 else 0.86, if i % 2 == 0 then 0.066 else 0.045, C(230, 26, 30), C(96, 0, 14), 0.2)
			if not st.grob then
				local x0, y0 = ort(a, 0.7)
				local x1, y1 = ort(a + 0.2, if i % 2 == 0 then 0.975 else 0.85)
				st.linie(x0, y0, x1, y1, 0.007, C(255, 150, 96))
			end
		end
		lichtreif(st, 0.69, 0.011, rot, C(255, 168, 120))
	end })
	local runenkreis = w.siegel({ breit = 5.4, f = rot, h = 1.4, fein = 72, rang = 2, malen = function(st: Stift)
		lichtreif(st, 0.94, 0.008, rot, glut)
		st.reif(0.76, 0.008, glut, 0.1)
		runen(st, 18, 0.85, 0.052, C(255, 206, 160), 5)
		sternzug(st, 9, 4, 0.75, 0.026, C(140, 0, 16))
		sternzug(st, 9, 4, 0.75, 0.01, C(255, 130, 80))
		perlen(st, 9, 0.75, 0.03, rot, C(255, 226, 190))
	end })
	local lauf = w.siegel({ breit = 7.8, f = rot, h = 1.5, fein = 50, rang = 3, malen = function(st: Stift)
		for i = 0, 2 do st.bogen(0.69, 0.024, WEISS, rot, 0.24, i * 120) end
	end })
	return lagen(w, { { k = schlund, tempo = 0.26, atem = 0.12 }, { k = runenkreis, tempo = -0.42 }, { k = lauf, tempo = 0.9 } }, 7.8, rot)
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
BODEN["Staubwirbel"] = function(w: Bauer): (number) -> ()
	local sand, braun = w.f[1], w.f[2]
	local arme = w.siegel({ breit = 6, f = sand, h = 1.2, rang = 2, malen = function(st: Stift)
		grund(st, C(50, 34, 20), braun, 0.46)
		for i = 0, 5 do
			spirale(st, i / 6 * ZWEI, 0.2, 0.94, 2.3, 0.022, misch(sand, braun, 0.35))
			spirale(st, i / 6 * ZWEI + 0.2, 0.3, 0.86, 2, 0.009, misch(sand, WEISS, 0.45))
		end
		lichtreif(st, 0.95, 0.007, sand, misch(sand, WEISS, 0.5))
	end })
	return lagen(w, { { k = arme, tempo = 1.1 } }, 6, sand)
end
BODEN["Seifenblasen"] = function(w: Bauer): (number) -> ()
	local blau, rosa = w.f[1], w.f[2]
	local ringe = w.siegel({ breit = 5.8, f = blau, h = 1.35, rang = 2, malen = function(st: Stift)
		grund(st, C(40, 60, 110), blau, 0.32)
		-- schillernde Kreise, die sich überschneiden
		for i = 0, 7 do
			local x, y = ort(i / 8 * ZWEI, 0.48)
			st.reif(0.42, 0.009, if i % 2 == 0 then blau else rosa, 0.1, x, y)
		end
		for i = 0, 15 do
			local x, y = ort((i + 0.5) / 16 * ZWEI, 0.86)
			local r = 0.03 + 0.03 * zuf(i, 2)
			st.reif(r, 0.008, WEISS, 0.1, x, y)
			st.punkt(x - r * 0.35, y + r * 0.35, r * 0.28, WEISS)
		end
		lichtreif(st, 0.955, 0.007, rosa, WEISS)
	end })
	return lagen(w, { { k = ringe, tempo = 0.3 } }, 5.8, blau)
end
BODEN["Glühwürmchen"] = function(w: Bauer): (number) -> ()
	local hell, gruen = w.f[1], w.f[2]
	local moos = w.siegel({ breit = 5.8, f = gruen, h = 1.25, rang = 2, malen = function(st: Stift)
		grund(st, C(8, 40, 14), gruen, 0.5)
		-- ein Kranz aus Blättern, dazwischen Lichtpunkte
		bluetenkranz(st, 16, 0.6, 0.93, C(20, 96, 34), C(96, 206, 64), 0, C(190, 255, 130), 0.16)
		bluetenkranz(st, 16, 0.52, 0.8, C(12, 70, 28), C(60, 160, 52), PI / 16, C(140, 226, 96), -0.16)
		perlen(st, 8, 0.44, 0.024, hell, WEISS)
		st.reif(0.44, 0.006, gruen, 0.3)
	end })
	return lagen(w, { { k = moos, tempo = 0.14, atem = 0.14 } }, 5.8, hell)
end
BODEN["Herbstlaub"] = function(w: Bauer): (number) -> ()
	local orange, rot, gelb = w.f[1], w.f[2], w.f[3]
	local kranz = w.siegel({ breit = 6, f = orange, h = 1.25, rang = 2, malen = function(st: Stift)
		grund(st, C(58, 24, 8), orange, 0.45)
		for i = 0, 23 do
			local a = i / 24 * ZWEI
			local x0, y0 = ort(a, 0.7)
			local x1, y1 = ort(a + 0.3, if i % 2 == 0 then 0.95 else 0.5)
			local f = ({ orange, rot, gelb })[i % 3 + 1]
			st.blatt(x0, y0, x1, y1, misch(f, SCHWARZ, 0.45), f, 0, misch(f, WEISS, 0.5))
			st.linie(x0, y0, x0 + (x1 - x0) * 0.86, y0 + (y1 - y0) * 0.86, 0.007, misch(f, WEISS, 0.35))
		end
		st.reif(0.7, 0.014, C(120, 62, 24))
		st.reif(0.7, 0.005, gelb)
	end })
	return lagen(w, { { k = kranz, tempo = 0.35 } }, 6, orange)
end
BODEN["Zahnräder"] = function(w: Bauer): (number) -> ()
	local stahl, kupfer = C(140, 196, 255), C(255, 150, 66)
	-- Uhrwerk: ein großes Rad und fünf kleine, die in seinen inneren Kranz greifen
	local rad = w.siegel({ breit = 6.2, f = stahl, h = 1.35, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(14, 24, 44), stahl, 0.6)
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
	for i, k in kleine do w.stapel(k, 1 + i) end
	w.immer(function(t)
		for i, k in kleine do
			local a = i / 3 * ZWEI - t * 0.2
			w.leg(k, CF(cos(a) * 1.16, HOEHE + 0.05, sin(a) * 1.16) * W(0, t * 1.3 + i, 0))
		end
	end)
	return lagen(w, { { k = rad, tempo = -0.4 } }, 6.2, stahl)
end
BODEN["Konfetti"] = function(w: Bauer): (number) -> ()
	local rund = w.siegel({ breit = 6, f = w.f[1], h = 1.25, rang = 2, malen = function(st: Stift)
		grund(st, C(44, 26, 70), w.f[3], 0.4)
		for i = 0, 3 do
			local f = w.f[i + 1]
			st.kurve(40, function(t: number): (number, number)
				local r = 0.88 + 0.05 * sin(t * 10 + i * PI / 2)
				return cos(t) * r, sin(t) * r
			end, 0.014, f)
		end
		for i = 1, 26 do
			local x, y = ort(zuf(i, 1) * ZWEI, 0.18 + 0.56 * math.sqrt(zuf(i, 2)))
			local f, a, g = w.f[i % 4 + 1], zuf(i, 3) * ZWEI, 0.03
			if i % 3 == 0 then
				st.punkt(x, y, 0.022, f)
			else
				st.linie(x - cos(a) * g, y - sin(a) * g, x + cos(a) * g, y + sin(a) * g, 0.034, f)
			end
		end
		vieleck(st, 8, 0.44, 0.009, WEISS)
		sternzug(st, 8, 3, 0.44, 0.012, w.f[2])
	end })
	return lagen(w, { { k = rund, tempo = 0.5 } }, 6, w.f[3])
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
BODEN["Schneegestöber"] = function(w: Bauer): (number) -> ()
	local eis = w.f[2]
	local stern = w.siegel({ breit = 6.6, f = eis, h = 1.45, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, C(18, 46, 92), eis, 0.55)
		-- zwischen den Armen stehen Eisfedern, je eine lange und zwei kurze
		for i = 0, 5 do
			for d = -1, 1 do
				local a = (i + 0.5) / 6 * ZWEI + d * 0.17
				local x0, y0 = ort(a, if d == 0 then 0.4 else 0.6)
				local x1, y1 = ort(a, if d == 0 then 0.9 else 0.84)
				lanze(st, x0, y0, x1, y1, if d == 0 then 0.055 else 0.032, C(226, 246, 255), C(70, 150, 236))
			end
		end
		eisstern(st, 0.9, 0.014, WEISS, eis, 0)
		vieleck(st, 6, 0.3, 0.011, WEISS, PI / 6)
		vieleck(st, 6, 0.2, 0.008, eis, 0)
		lichtreif(st, 0.955, 0.007, eis, WEISS)
	end })
	local klein = w.siegel({ breit = 6.6, f = eis, h = 1.4, rang = 3, malen = function(st: Stift)
		for i = 0, 11 do
			local x, y = ort(i / 12 * ZWEI, 0.9)
			for j = 0, 2 do
				local a = j / 3 * PI
				st.linie(x - cos(a) * 0.036, y - sin(a) * 0.036, x + cos(a) * 0.036, y + sin(a) * 0.036, 0.007, WEISS)
			end
		end
	end })
	return lagen(w, { { k = stern, tempo = 0.22, atem = 0.14 }, { k = klein, tempo = -0.3 } }, 6.6, C(110, 180, 255))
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
	local kranz = w.siegel({ breit = 6.4, f = rosa, h = 1.35, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, C(70, 4, 34), rot, 0.55)
		for i = 0, 7 do
			local a = i / 8 * ZWEI
			herzlinie(st, a, 0.6, 0.27, 0.034, C(196, 20, 76))
			herzlinie(st, a, 0.6, 0.27, 0.011, C(255, 206, 222))
			herzlinie(st, a, 0.62, 0.15, 0.009, rosa)
			herzlinie(st, a + PI / 8, 0.8, 0.07, 0.026, rosa)
		end
		lichtreif(st, 0.955, 0.008, rot, rosa)
		flechtwerk(st, 0.9, 0.018, 24, 2, 0.005, rosa, WEISS)
		perlen(st, 8, 0.26, 0.018, rot, WEISS)
	end })
	return lagen(w, { { k = kranz, tempo = 0.24, atem = 0.16 } }, 6.4, rot)
end
BODEN["Kirschblüten"] = function(w: Bauer): (number) -> ()
	local rosa, hell = w.f[1], w.f[2]
	-- eine große Blüte und fünf kleine im Kranz
	local function kirsche(st: Stift, x: number, y: number, g: number, ab: number)
		for i = 0, 4 do
			local a = ab + i / 5 * ZWEI
			local ax, ay = cos(a), sin(a)
			for d = -1, 1, 2 do -- zwei Hälften: so bekommt das Blatt seine Kerbe
				local b = a + d * 0.2
				st.blatt(x + ax * 0.1 * g, y + ay * 0.1 * g, x + cos(b) * g, y + sin(b) * g, C(206, 40, 104), C(255, 176, 206), 0, C(255, 226, 238))
			end
		end
		for i = 0, 9 do
			local a = ab + i / 10 * ZWEI
			local l = if i % 2 == 0 then 0.42 else 0.3
			st.linie(x, y, x + cos(a) * l * g, y + sin(a) * l * g, 0.02 * g, C(255, 120, 160))
			st.punkt(x + cos(a) * l * g, y + sin(a) * l * g, 0.035 * g, C(255, 226, 140))
		end
		st.punkt(x, y, 0.09 * g, C(214, 40, 100))
	end
	local bluete = w.siegel({ breit = 6.4, f = rosa, h = 1.2, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, C(72, 10, 44), rosa, 0.5)
		lichtreif(st, 0.955, 0.007, C(255, 110, 170), hell)
		st.kurve(40, function(t: number): (number, number)
			local r = 0.79 + 0.03 * sin(t * 10)
			return cos(t) * r, sin(t) * r
		end, 0.016, C(120, 60, 54))
		for i = 0, 4 do
			local x, y = ort((i + 0.5) / 5 * ZWEI, 0.79)
			kirsche(st, x, y, if st.grob then 0.16 else 0.15, i)
		end
		kirsche(st, 0, 0, 0.6, 0)
	end })
	return lagen(w, { { k = bluete, tempo = 0.22 } }, 6.4, rosa)
end
BODEN["Schweißfunken"] = function(w: Bauer): (number) -> ()
	local gelb, orange = w.f[1], w.f[2]
	-- Stahlplatte mit glühender Schweißnaht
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
		-- die Naht: lauter kleine Glutschuppen hintereinander
		st.reif(0.64, 0.07, C(170, 30, 4), 0.35)
		for i = 0, if st.grob then 23 else 59 do
			local a = i / (if st.grob then 24 else 60) * ZWEI
			local x, y = ort(a, 0.64)
			st.punkt(x, y, 0.034, misch(orange, gelb, 0.5 + 0.5 * sin(i * 0.9)))
			if not st.grob then st.reif(0.03, 0.007, C(255, 246, 200), 0.1, x, y) end
		end
		lichtreif(st, 0.955, 0.009, orange, gelb)
	end })
	return lagen(w, { { k = platte, tempo = 0.2, atem = 0.18 } }, 6, gelb)
end
BODEN["Giftnebel"] = function(w: Bauer): (number) -> ()
	local grell = w.f[1]
	-- Lache mit gezacktem Rand; darin ein Warnzeichen aus drei Sicheln
	local lache = w.siegel({ breit = 6.6, f = grell, h = 1.35, fein = 60, rang = 2, malen = function(st: Stift)
		st.scheibe(0.96, { C(30, 110, 36), C(12, 66, 26), C(6, 40, 18), C(6, 40, 18), C(40, 130, 40), grell }, { 0.12, 0.1, 0.1, 0.12, 0.25, 1 })
		for j = 0, 1 do
			st.kurve(48, function(t: number): (number, number)
				local r = 0.9 - 0.05 * j + 0.035 * sin(t * 7 + j) + 0.02 * sin(t * 11 + 2)
				return cos(t) * r, sin(t) * r
			end, 0.022 - 0.012 * j, if j == 0 then grell else C(210, 255, 160))
		end
		for i = 0, 2 do
			local a = PI / 2 + i / 3 * ZWEI
			local x, y = ort(a, 0.32)
			st.segment(x, y, 0.25, 0.075, C(18, 74, 30), a + 0.62, a + ZWEI - 0.62)
			st.segment(x, y, 0.25, 0.034, C(206, 255, 130), a + 0.68, a + ZWEI - 0.68)
		end
		st.reif(0.17, 0.028, grell)
		st.punkt(0, 0, 0.05, C(206, 255, 130))
		for i = 1, 14 do -- Blasen
			local x, y = ort(zuf(i, 1) * ZWEI, 0.62 + 0.2 * zuf(i, 2))
			local r = 0.02 + 0.034 * zuf(i, 3)
			st.reif(r, 0.008, C(206, 255, 150), 0.1, x, y)
			st.punkt(x - r * 0.35, y + r * 0.35, r * 0.25, WEISS)
		end
	end })
	return lagen(w, { { k = lache, tempo = 0.24, atem = 0.12 } }, 6.6, grell)
end
BODEN["Notenwirbel"] = function(w: Bauer): (number) -> ()
	local pink, blau = w.f[1], w.f[2]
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
		st.scheibe(0.24, { WEISS, pink, blau }, { 0, 0, 0.1 })
		st.punkt(0, 0, 0.04, C(20, 8, 40))
		lichtreif(st, 0.955, 0.007, blau, WEISS)
	end })
	local glanz = w.siegel({ breit = 6.6, f = blau, h = 1.3, rang = 3, malen = function(st: Stift)
		for i = 0, 1 do
			for r = 0, 3 do st.bogen(0.32 + 0.09 * r, 0.014, WEISS, blau, 0.12, i * 180 + r * 4) end
		end
	end })
	return lagen(w, { { k = platte, tempo = 0.7 }, { k = glanz, tempo = 0 } }, 6.6, pink)
end

-- ---------- selten ----------
BODEN["Feuerkreis"] = function(w: Bauer): (number) -> ()
	local hell, orange, rot = C(255, 222, 130), w.f[1], w.f[2]
	local rad = w.siegel({ breit = 7, f = orange, h = 1.4, fein = 60, rang = 2, malen = function(st: Stift)
		st.scheibe(1, { C(255, 150, 40), C(190, 44, 6), C(54, 6, 4), C(34, 3, 2), C(110, 16, 6), rot }, { 0.1, 0.08, 0.08, 0.1, 0.3, 1 })
		-- Flammenzungen neigen sich wie bei einem Sonnenrad: außen rot, darin gelb
		for i = 0, 15 do
			local a, weit = i / 16 * ZWEI, if i % 2 == 0 then 0.97 else 0.83
			zunge(st, a, 0.56, weit, 0.17, 0.36, C(255, 112, 16), C(206, 26, 6), C(255, 160, 60))
			if not st.grob then zunge(st, a + 0.01, 0.56, 0.56 + (weit - 0.56) * 0.62, 0.1, 0.22, C(255, 236, 160), C(255, 176, 50)) end
		end
		lichtreif(st, 0.56, 0.012, orange, hell)
		flechtwerk(st, 0.47, 0.045, 12, 3, 0.008, orange, hell)
		sternzug(st, 8, 3, 0.4, 0.01, hell)
	end })
	return lagen(w, { { k = rad, tempo = 0.55, atem = 0.14 } }, 7, orange)
end
BODEN["Frostkristalle"] = function(w: Bauer): (number) -> ()
	local eis, blau = w.f[1], w.f[2]
	local bruch = w.siegel({ breit = 7, f = eis, h = 1.2, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, C(8, 34, 86), blau, 0.7)
		-- Eisplatten: zwölf geschliffene Zacken, dazwischen kleine
		for i = 0, 11 do
			local a = i / 12 * ZWEI
			zacke(st, a, 0.34, if i % 2 == 0 then 0.94 else 0.78, 0.085, C(206, 242, 255), C(66, 142, 236), 0, 0.08)
			if not st.grob then
				local x0, y0 = ort(a, 0.34)
				local x1, y1 = ort(a, if i % 2 == 0 then 0.93 else 0.77)
				st.linie(x0, y0, x1, y1, 0.007, WEISS)
			end
			local kx0, ky0 = ort(a + PI / 12, 0.56)
			local kx1, ky1 = ort(a + PI / 12, 0.92)
			lanze(st, kx0, ky0, kx1, ky1, 0.03, C(190, 234, 255), C(50, 116, 224))
		end
		st.punkt(0, 0, 0.345, C(12, 44, 104))
		eisstern(st, 0.33, 0.011, WEISS, eis, PI / 6)
		lichtreif(st, 0.35, 0.008, blau, WEISS)
		lichtreif(st, 0.96, 0.007, blau, eis)
	end })
	return lagen(w, { { k = bruch, tempo = 0.18, atem = 0.12 } }, 7, eis)
end
BODEN["Funkenblitz"] = function(w: Bauer): (number) -> ()
	local blau, hell = w.f[1], w.f[2]
	local STARK = C(40, 110, 255)
	local ring = w.siegel({ breit = 6.4, f = blau, h = 1.5, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, C(6, 18, 60), blau, 0.6)
		lichtreif(st, 0.955, 0.009, blau, hell)
		for i = 0, 7 do zackenblitz(st, i / 8 * ZWEI, 0.79, 0.105, hell, blau) end
		lichtreif(st, 0.64, 0.007, blau, hell)
		striche(st, 48, 0.9, 0.925, 0.007, hell, 6, 0.87)
	end })
	local figuren = {}
	for z = 1, 2 do
		figuren[z] = w.siegel({ breit = 4.6, f = blau, h = 1.8, fein = 60, rang = 1 + z, malen = function(st: Stift) entladung(st, 6, z * 23, 0.08, 0.92, 0.018, WEISS, STARK) end })
	end
	for z, k in figuren do w.stapel(k, 1 + z) end
	local seit, wach = -9, 1
	w.immer(function(t)
		if t - seit > 0.35 + 0.4 * zuf(floor(seit * 10), 7) or t < seit then seit, wach = t, wach % 2 + 1 end
		for z, k in figuren do
			w.leg(k, CF(0, HOEHE + 0.04, 0) * W(0, z * 2 + floor(t * 2) * 0.8, 0))
			w.hell(k, if z == wach then nachglut(t - seit) + max(0, 0.3 - (t - seit) * 0.8) else 0)
		end
	end)
	return lagen(w, { { k = ring, tempo = 0.9 } }, 6.4, blau)
end
BODEN["Magnetringe"] = function(w: Bauer): (number) -> ()
	local rot, blau, silber = w.f[1], w.f[2], w.f[3]
	-- Feldlinien laufen im Bogen von Pol zu Pol, außen herum stehen Spulen, abwechselnd rot und blau
	local feld = w.siegel({ breit = 6.6, f = silber, h = 1.4, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, C(14, 14, 32), C(150, 130, 220), 0.7)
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
		lichtreif(st, 0.955, 0.009, silber, WEISS)
	end })
	return lagen(w, { { k = feld, tempo = 0.8 } }, 6.6, C(150, 130, 220))
end
BODEN["Wasserspirale"] = function(w: Bauer): (number) -> ()
	local blau, hell = w.f[1], w.f[2]
	local tief = C(8, 50, 140)
	local strudel = w.siegel({ breit = 7, f = blau, h = 1.2, fein = 60, rang = 2, malen = function(st: Stift)
		st.scheibe(0.99, { C(2, 10, 50), C(3, 26, 98), C(6, 52, 150), C(16, 96, 206), blau }, { 0.05, 0.06, 0.08, 0.16, 1 })
		for i = 0, 8 do
			spirale(st, i / 9 * ZWEI, 0.12, 0.92, 2.7, 0.05, misch(tief, blau, 0.35))
			spirale(st, i / 9 * ZWEI + 0.1, 0.14, 0.9, 2.7, 0.016, blau)
			spirale(st, i / 9 * ZWEI + 0.15, 0.2, 0.88, 2.5, 0.007, WEISS)
		end
		for j = 0, 1 do
			st.kurve(54, function(t: number): (number, number)
				local r = 0.93 + 0.022 * sin(t * 18 + j * PI)
				return cos(t) * r, sin(t) * r
			end, 0.009, if j == 0 then WEISS else hell)
		end
	end })
	local gischt = w.siegel({ breit = 7, f = hell, h = 1.4, rang = 3, malen = function(st: Stift)
		for i = 1, 26 do
			local x, y = ort(zuf(i, 1) * ZWEI, 0.4 + 0.5 * zuf(i, 2))
			st.reif(0.012 + 0.02 * zuf(i, 3), 0.007, WEISS, 0.15, x, y)
		end
	end })
	return lagen(w, { { k = strudel, tempo = 1.1 }, { k = gischt, tempo = 1.6 } }, 7, blau)
end
BODEN["Schattenrauch"] = function(w: Bauer): (number) -> ()
	local vio, grell = w.f[2], C(222, 170, 255)
	local NACHT = C(12, 4, 26)
	local auge = w.siegel({ breit = 7, f = vio, h = 1.35, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, NACHT, vio, 0.88)
		-- Schattenklauen greifen nach außen
		for i = 0, 11 do
			local a = i / 12 * ZWEI
			zacke(st, a, 0.6, if i % 2 == 0 then 0.98 else 0.84, 0.075, C(120, 40, 200), C(38, 10, 74), 0.24)
			local x0, y0 = ort(a, 0.6)
			local x1, y1 = ort(a + 0.24, if i % 2 == 0 then 0.96 else 0.83)
			st.linie(x0, y0, x1, y1, 0.008, grell)
		end
		lichtreif(st, 0.585, 0.009, vio, grell)
		-- das Auge in der Mitte
		st.blatt(-0.5, 0, 0.5, 0, C(60, 14, 110), C(150, 60, 236), 0, grell)
		st.punkt(0, 0, 0.23, C(214, 130, 255))
		st.reif(0.23, 0.012, WEISS)
		for i = 0, 15 do
			local x0, y0 = ort(i / 16 * ZWEI, 0.1)
			local x1, y1 = ort(i / 16 * ZWEI, 0.215)
			st.linie(x0, y0, x1, y1, 0.007, C(110, 30, 190))
		end
		for d = -1, 1, 2 do st.dreieck(0, -0.215, d * 0.062, 0, 0, 0.215, NACHT) end -- Schlitz wie bei einer Katze
	end })
	return lagen(w, { { k = auge, tempo = -0.32, atem = 0.14 } }, 7, vio)
end

-- ---------- episch ----------
BODEN["Plasmakugel"] = function(w: Bauer): (number) -> ()
	local pink, blau = w.f[1], w.f[2]
	local VIO = C(120, 40, 220)
	local sockel = w.siegel({ breit = 7, f = pink, h = 1.4, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, C(24, 4, 52), pink, 0.72)
		lichtreif(st, 0.955, 0.009, pink, WEISS)
		flechtwerk(st, 0.85, 0.055, 16, 4, 0.007, pink, blau)
		lichtreif(st, 0.74, 0.007, blau, WEISS)
		-- Spulen im Kreis
		for i = 0, 11 do
			local x, y = ort(i / 12 * ZWEI, 0.62)
			st.reif(0.075, 0.012, if i % 2 == 0 then pink else blau, 0, x, y)
			st.reif(0.04, 0.008, WEISS, 0.1, x, y)
		end
		vieleck(st, 12, 0.5, 0.007, misch(pink, WEISS, 0.4))
	end })
	local faeden = {}
	for z = 1, 2 do
		faeden[z] = w.siegel({ breit = 6.6, f = pink, h = 1.7, fein = 55, rang = 1 + z, malen = function(st: Stift) entladung(st, 8, z * 31, 0.06, 0.76, 0.012, WEISS, if z == 1 then C(226, 40, 200) else VIO) end })
	end
	for z, k in faeden do w.stapel(k, 1 + z) end
	w.immer(function(t)
		for z, k in faeden do
			w.leg(k, CF(0, HOEHE + 0.05, 0) * W(0, t * (if z == 1 then 0.5 else -0.7), 0))
			w.hell(k, 0.35 + 0.65 * max(0, sin(t * 3.1 + z * 2.6)) ^ 2)
		end
	end)
	return lagen(w, { { k = sockel, tempo = 0.3 } }, 7, pink)
end
BODEN["Phönixglut"] = function(w: Bauer): (number) -> ()
	local orange, gelb, rot = w.f[1], w.f[2], w.f[3]
	local nest = w.siegel({ breit = 7.2, f = orange, h = 1.3, fein = 60, rang = 2, malen = function(st: Stift)
		st.scheibe(1, { C(255, 190, 90), C(190, 60, 10), C(50, 6, 4), C(34, 4, 3), C(90, 10, 6), rot }, { 0.08, 0.08, 0.08, 0.1, 0.3, 1 })
		-- Federn in drei Kränzen, jede mit heller und dunkler Fahne, die äußeren mit Auge
		for lage, l in { { 20, 0.34, 0.965, 0.058, C(236, 74, 12), C(150, 16, 6) }, { 20, 0.32, 0.8, 0.052, C(255, 150, 36), C(214, 58, 8) }, { 16, 0.26, 0.6, 0.05, C(255, 232, 150), C(250, 150, 34) } } :: { { any } } do
			local n = if st.grob then l[1] // 2 else l[1]
			for i = 0, n - 1 do
				local a = (i + (lage % 2) * 0.5) / n * ZWEI
				local x0, y0 = ort(a, l[2])
				local x1, y1 = ort(a + 0.13, l[3])
				lanze(st, x0, y0, x1, y1, l[4] * (if st.grob then 1.7 else 1), l[5], l[6])
				st.linie(x0, y0, x0 + (x1 - x0) * 0.94, y0 + (y1 - y0) * 0.94, 0.006, C(255, 236, 180))
				if lage == 1 and not st.grob then
					local ax, ay = ort(a + 0.106, 0.87)
					st.punkt(ax, ay, 0.03, C(255, 214, 110))
					st.punkt(ax, ay, 0.019, C(190, 20, 8))
				end
			end
		end
		lichtreif(st, 0.29, 0.012, orange, C(255, 240, 190))
		sternzug(st, 12, 5, 0.27, 0.008, gelb)
	end })
	return lagen(w, { { k = nest, tempo = 0.3, atem = 0.14 } }, 7.2, orange)
end
BODEN["Sternenstaub"] = function(w: Bauer): (number) -> ()
	local gold, vio = w.f[1], w.f[2]
	local karte = w.siegel({ breit = 7.6, f = gold, h = 1.4, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, C(12, 8, 44), vio, 0.82)
		lichtreif(st, 0.955, 0.008, vio, WEISS)
		striche(st, 72, 0.9, 0.925, 0.006, vio, 6, 0.875)
		st.reif(0.86, 0.006, vio, 0.2)
		-- Bahnen mit Planeten
		for i, r in { 0.36, 0.52, 0.7 } do
			st.reif(r, 0.006, misch(vio, WEISS, 0.3), 0.15)
			for j = 0, i do
				local x, y = ort(i * 1.3 + j / (i + 1) * ZWEI, r)
				local g = 0.03 + 0.024 * zuf(i * 3 + j, 8)
				st.scheibe(g, { WEISS, if j % 2 == 0 then gold else vio, if j % 2 == 0 then C(190, 110, 30) else C(70, 40, 170) }, { 0, 0, 0 }, x, y)
				st.reif(g * 1.5, 0.006, gold, 0.3, x, y)
			end
		end
		-- Sternbilder
		for b = 0, 4 do
			local zug: { { number } } = {}
			for i = 0, 3 do
				local x, y = ort((b + 0.1 + i * 0.24) / 5 * ZWEI, 0.78 + 0.07 * sin(i * 2.3 + b))
				table.insert(zug, { x, y })
				st.punkt(x, y, 0.014, WEISS)
			end
			st.weg(zug, 0.005, gold)
		end
		for i = 1, if st.grob then 6 else 46 do
			local x, y = ort(zuf(i, 21) * ZWEI, 0.14 + 0.68 * zuf(i, 22))
			st.punkt(x, y, 0.004 + 0.007 * zuf(i, 23), if i % 3 == 0 then gold else WEISS, 0.15)
		end
		-- Stern in der Mitte: lange und kurze Strahlen
		for i = 0, 7 do zacke(st, i / 8 * ZWEI, 0.03, if i % 2 == 0 then 0.3 else 0.18, 0.045, C(255, 246, 206), C(240, 176, 60)) end
	end })
	local lauf = w.siegel({ breit = 7.6, f = gold, h = 1.5, rang = 3, malen = function(st: Stift)
		st.bogen(0.36, 0.014, WEISS, gold, 0.3, 0)
		st.bogen(0.52, 0.014, WEISS, vio, 0.24, 130)
		st.bogen(0.7, 0.014, WEISS, gold, 0.2, 250)
	end })
	return lagen(w, { { k = karte, tempo = 0.16 }, { k = lauf, tempo = 0.9 } }, 7.6, vio)
end
BODEN["Matrixregen"] = function(w: Bauer): (number) -> ()
	local hell, tief = w.f[1], w.f[2]
	-- Leiterplatte: Bahnen laufen vom Chip in der Mitte nach außen und enden in Kontakten
	local platine = w.siegel({ breit = 7.2, f = hell, h = 1.35, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, C(2, 22, 10), hell, 0.8)
		lichtreif(st, 0.955, 0.009, hell, C(214, 255, 224))
		local n = if st.grob then 12 else 28
		for i = 0, n - 1 do
			local a = i / n * ZWEI
			local r1, r2 = 0.42 + 0.16 * zuf(i, 1), 0.66 + 0.18 * zuf(i, 2)
			local b = a + (if zuf(i, 3) > 0.5 then 1 else -1) * 0.12
			local x0, y0 = ort(a, 0.3)
			local x1, y1 = ort(a, r1)
			local x2, y2 = ort(b, r1 + 0.1)
			local x3, y3 = ort(b, r2 + 0.04)
			st.weg({ { x0, y0 }, { x1, y1 }, { x2, y2 }, { x3, y3 } }, 0.011, if i % 3 == 0 then hell else misch(tief, hell, 0.45))
			st.reif(0.02, 0.009, C(200, 255, 214), 0, x3, y3)
		end
		-- Chip
		for k, r in { 0.3, 0.25 } do vieleck(st, 4, r * 1.2, 0.014 / k, if k == 1 then hell else C(200, 255, 214), PI / 4) end
		for i, z in { "0", "1", "1", "0" } do st.text(z, if i % 2 == 0 then 0.08 else -0.08, if i <= 2 then 0.08 else -0.08, 0.15, 0, C(214, 255, 224)) end
		-- Zahlenkranz
		local m = if st.grob then 12 else 40
		for i = 0, m - 1 do
			local a = i / m * ZWEI
			local x, y = ort(a, 0.9)
			st.text(if zuf(i, 9) > 0.5 then "1" else "0", x, y, 0.066, 90 - math.deg(a), if i % 4 == 0 then C(214, 255, 224) else hell)
		end
	end })
	-- Daten laufen auf den Bahnen nach außen
	local daten = {}
	for z = 1, 2 do
		daten[z] = w.siegel({ breit = 7.2, f = hell, h = 1.7, rang = 1 + z, malen = function(st: Stift)
			for i = z - 1, 27, 2 do
				local a = i / 28 * ZWEI
				local x0, y0 = ort(a, 0.31)
				local x1, y1 = ort(a, 0.42 + 0.16 * zuf(i, 1))
				st.linie(x0, y0, x1, y1, 0.012, C(220, 255, 230))
			end
		end })
	end
	w.stapel(platine, 1)
	for z, k in daten do w.stapel(k, 1 + z) end
	local dreh = 0
	w.immer(function(t)
		dreh = (floor(t * 0.8) + weich((t * 0.8 % 1) * 3)) * PI / 14
		w.leg(platine, CF(0, HOEHE, 0) * W(0, dreh, 0))
		w.hell(platine, 0.92 + 0.08 * sin(t * 2.3))
		for z, k in daten do
			w.leg(k, CF(0, HOEHE + 0.04, 0) * W(0, dreh, 0))
			w.hell(k, if floor(t * 5) % 2 == z - 1 then 0.9 else 0.1)
		end
	end)
	return lagen(w, {}, 7.2, hell)
end
BODEN["Runenkreis"] = function(w: Bauer): (number) -> ()
	local f = w.f[1]
	local hell = misch(f, WEISS, 0.5)
	local NACHT = C(24, 6, 58)
	local aussen = w.siegel({ breit = 8, f = f, h = 1.5, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, NACHT, f, 0.76)
		lichtreif(st, 0.955, 0.012, f, WEISS)
		flechtwerk(st, 0.895, 0.03, 30, 3, 0.006, f, hell)
		lichtreif(st, 0.84, 0.007, f, hell)
		runen(st, 24, 0.758, 0.052, hell)
		lichtreif(st, 0.675, 0.007, f, hell)
	end })
	local stern = w.siegel({ breit = 5.4, f = f, h = 1.5, fein = 70, rang = 2, malen = function(st: Stift)
		sternzug(st, 7, 3, 0.95, 0.026, C(92, 34, 190))
		sternzug(st, 7, 3, 0.95, 0.01, hell)
		sternzug(st, 7, 2, 0.95, 0.008, f)
		for i = 0, 6 do
			local x, y = ort(i / 7 * ZWEI, 0.95)
			st.punkt(x, y, 0.07, NACHT)
			st.reif(0.07, 0.014, hell, 0, x, y)
			st.punkt(x, y, 0.026, WEISS)
		end
		lichtreif(st, 0.42, 0.01, f, hell)
	end })
	local kern = w.siegel({ breit = 2.6, f = hell, h = 1.5, fein = 80, rang = 2, malen = function(st: Stift)
		for i = 0, 5 do -- Blume aus sechs Kreisen
			local x, y = ort(i / 6 * ZWEI, 0.42)
			st.reif(0.42, 0.016, hell, 0.1, x, y)
		end
		st.reif(0.42, 0.016, WEISS)
		st.reif(0.86, 0.02, f)
	end })
	local lauf = w.siegel({ breit = 8, f = f, h = 1.7, rang = 3, malen = function(st: Stift)
		for i = 0, 2 do st.bogen(0.955, 0.024, WEISS, f, 0.18, i * 120) end
		for i = 0, 1 do st.bogen(0.675, 0.014, WEISS, f, 0.2, i * 180) end
	end })
	return lagen(w, { { k = aussen, tempo = 0.28 }, { k = stern, tempo = -0.5 }, { k = kern, tempo = 0.9 }, { k = lauf, tempo = 1.4 } }, 8, f)
end
BODEN["Geisterschar"] = function(w: Bauer): (number) -> ()
	local tuerkis, hell = w.f[1], w.f[2]
	local tief = C(20, 120, 130)
	-- Geistermühle: Schwaden drehen sich ineinander, dazwischen blicken Augen
	local kreisel = w.siegel({ breit = 7.2, f = tuerkis, h = 1.3, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, C(2, 28, 36), tuerkis, 0.76)
		lichtreif(st, 0.955, 0.008, tuerkis, hell)
		for i = 0, 5 do
			local a = i / 6 * ZWEI
			for j = 0, 2 do
				spirale(st, a + j * 0.13, 0.24, 0.88 - j * 0.09, 1.9, 0.034 - j * 0.012, ({ tief, tuerkis, hell })[j + 1])
			end
			-- ein kleines Gespenst zwischen den Schwaden
			local x, y = ort(a + 0.98, 0.72)
			st.punkt(x, y, 0.075, hell, 0.05)
			for d = -1, 1, 2 do
				local ex, ey = ort(a + 0.98 + d * 0.038, 0.735)
				st.punkt(ex, ey, 0.017, C(4, 40, 48))
			end
		end
		st.scheibe(0.22, { WEISS, tuerkis, tief }, { 0, 0.1, 0.4 })
		perlen(st, 24, 0.9, 0.012, tuerkis, hell)
	end })
	return lagen(w, { { k = kreisel, tempo = -0.5, atem = 0.15 } }, 7.2, tuerkis)
end

-- ---------- legendär ----------
BODEN["Supernova"] = function(w: Bauer): (number) -> ()
	local gold, rot, hell = w.f[1], w.f[2], w.f[3]
	local ORANGE = C(255, 130, 30)
	local sonne = w.siegel({ breit = 8, f = gold, h = 1.35, fein = 60, rang = 2, malen = function(st: Stift)
		st.scheibe(1, { C(255, 240, 180), C(255, 170, 50), C(190, 50, 10), C(60, 10, 8), C(40, 6, 10), rot }, { 0.05, 0.08, 0.14, 0.2, 0.3, 1 })
		-- Strahlen in drei Längen, jede mit Licht- und Schattenseite
		for i = 0, 31 do
			local r1 = if i % 4 == 0 then 0.97 elseif i % 2 == 0 then 0.84 else 0.7
			if st.grob and i % 2 == 1 then continue end
			zacke(st, i / 32 * ZWEI, 0.46, r1, if i % 4 == 0 then 0.06 else 0.04, if i % 4 == 0 then hell else gold, if i % 4 == 0 then ORANGE else C(206, 60, 10))
		end
		lichtreif(st, 0.455, 0.012, ORANGE, hell)
		flechtwerk(st, 0.38, 0.05, 14, 4, 0.008, ORANGE, hell)
		lichtreif(st, 0.3, 0.007, gold, hell)
		-- Planeten auf dem äußeren Ring
		st.reif(0.9, 0.006, gold, 0.15)
		for i = 0, 7 do
			local x, y = ort((i + 0.5) / 8 * ZWEI, 0.9)
			st.scheibe(0.05, { hell, gold, rot }, { 0, 0, 0 }, x, y)
			st.reif(0.07, 0.006, hell, 0.2, x, y)
		end
	end })
	local kranz = w.siegel({ breit = 8, f = gold, h = 1.5, rang = 3, malen = function(st: Stift)
		for i = 0, 15 do zacke(st, (i + 0.5) / 16 * ZWEI, 0.5, 0.76, 0.02, WEISS, hell, 0, 0.1) end
		for i = 0, 2 do st.bogen(0.9, 0.018, WEISS, gold, 0.22, i * 120) end
	end })
	return lagen(w, { { k = sonne, tempo = 0.22, atem = 0.12 }, { k = kranz, tempo = -0.45 } }, 8, gold)
end
BODEN["Drachenfeuer"] = function(w: Bauer): (number) -> ()
	local rot, gold = w.f[1], w.f[2]
	local hell = C(255, 240, 190)
	local schuppen = w.siegel({ breit = 7.8, f = rot, h = 1.35, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(44, 4, 2), rot, 0.8)
		-- Drachenschuppen: drei Kränze, die einander überdecken
		for lage = 0, 2 do
			local n, r0, r1 = 24, 0.93 - lage * 0.1, 0.73 - lage * 0.1
			if st.grob then n = 12 end
			for i = 0, n - 1 do
				local a = (i + (lage % 2) * 0.5) / n * ZWEI
				local x0, y0 = ort(a, r1)
				local x1, y1 = ort(a, r0)
				st.blatt(x0, y0, x1, y1, C(255, 170, 50), if lage == 1 then C(150, 16, 6) else C(196, 28, 8), 0, C(255, 206, 110))
			end
		end
		st.punkt(0, 0, 0.56, C(36, 4, 2))
		lichtreif(st, 0.955, 0.01, rot, gold)
		lichtreif(st, 0.555, 0.01, rot, gold)
	end })
	local mitte = w.siegel({ breit = 4.2, f = gold, h = 1.4, fein = 70, rang = 2, malen = function(st: Stift)
		lichtreif(st, 0.93, 0.01, rot, gold)
		-- mäandernde Linie, wie auf alten Vasen
		local l: { { number } } = {}
		local n = 20
		for i = 0, n - 1 do
			for j, r in { 0.76, 0.88, 0.88, 0.76 } do
				local x, y = ort((i + (j - 1) * 0.25) / n * ZWEI, r)
				table.insert(l, { x, y })
			end
		end
		st.weg(l, 0.014, gold, true)
		st.reif(0.7, 0.009, rot)
		for i, z in { "龍", "炎", "龍", "炎" } do
			local a = i / 4 * ZWEI
			local x, y = ort(a, 0.47)
			st.text(z, x, y, 0.4, 90 - math.deg(a), hell)
			steinchen(st, a + PI / 4, 0.5, 0.1, hell, gold, rot)
		end
		sternzug(st, 8, 3, 0.24, 0.014, gold)
	end })
	local lauf = w.siegel({ breit = 7.8, f = gold, h = 1.6, rang = 3, malen = function(st: Stift)
		for i = 0, 1 do
			st.bogen(0.955, 0.03, WEISS, gold, 0.3, i * 180)
			st.bogen(0.555, 0.018, WEISS, rot, 0.26, i * 180 + 90)
		end
	end })
	return lagen(w, { { k = schuppen, tempo = 0.26, atem = 0.1 }, { k = mitte, tempo = -0.4 }, { k = lauf, tempo = 1.5 } }, 7.8, rot)
end
BODEN["Schwarzes Loch"] = function(w: Bauer): (number) -> ()
	local vio, heiss = w.f[1], w.f[3]
	local hell = C(255, 240, 216)
	-- der Raum biegt sich: ein Gitter, dessen Linien ins Loch stürzen
	local gitter = w.siegel({ breit = 8, f = vio, h = 1.4, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, C(8, 2, 26), vio, 0.86)
		for i = 1, if st.grob then 5 else 9 do
			local k = i / (if st.grob then 5 else 9)
			st.reif(0.24 + 0.7 * k ^ 1.7, 0.007, misch(heiss, vio, min(1, k * 1.5)), 0.05 + 0.3 * k)
		end
		for i = 0, if st.grob then 11 else 35 do
			local n = if st.grob then 12 else 36
			local l: { { number } } = {}
			for j = 0, 14 do
				local k = j / 14
				local x, y = ort(i / n * ZWEI + 1.5 * (1 - k) ^ 2.2, 0.2 + 0.74 * k)
				table.insert(l, { x, y })
			end
			st.weg(l, if i % 3 == 0 then 0.009 else 0.005, if i % 3 == 0 then C(206, 150, 255) else vio)
		end
		st.scheibe(0.25, { SCHWARZ, SCHWARZ, SCHWARZ, C(60, 10, 90) }, { 0, 0, 0, 0.1 })
		lichtreif(st, 0.235, 0.012, heiss, WEISS)
		lichtreif(st, 0.955, 0.008, vio, hell)
	end })
	local sog = w.siegel({ breit = 8, f = heiss, h = 1.6, rang = 2, malen = function(st: Stift)
		for i = 1, 9 do
			local r = 0.26 + 0.64 * zuf(i, 41)
			st.bogen(r, 0.007 + 0.012 * zuf(i, 42), WEISS, if r < 0.5 then heiss else vio, 0.14 + 0.24 * zuf(i, 43), 360 * zuf(i, 44))
		end
	end })
	return lagen(w, { { k = gitter, tempo = 0.4 }, { k = sog, tempo = 1.7 } }, 8, vio)
end
BODEN["Regenbogen-Prisma"] = function(w: Bauer): (number) -> ()
	local F = w.f
	local n = #F
	local rad = w.siegel({ breit = 7.8, f = WEISS, h = 1.25, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(12, 10, 34), C(120, 140, 255), 0.76)
		-- Farbkreis aus geschliffenen Splittern
		local m = if st.grob then 15 else 30
		for i = 0, m - 1 do
			local u = i / m * n
			local f = misch(F[floor(u) % n + 1], F[(floor(u) + 1) % n + 1], u % 1)
			zacke(st, i / m * ZWEI, 0.66, 0.92, 0.07 * 30 / m, misch(f, WEISS, 0.42), f)
		end
		lichtreif(st, 0.955, 0.009, C(190, 210, 255), WEISS)
		st.reif(0.65, 0.01, WEISS)
		for i, f in F do st.reif(0.62 - i * 0.022, 0.02, f, 0.05) end
	end })
	local dreieck = w.siegel({ breit = 4, f = WEISS, h = 1.4, fein = 80, rang = 2, malen = function(st: Stift)
		-- drei ineinander gedrehte Dreiecke, jedes in einer anderen Farbe
		for i, f in F do
			vieleck(st, 3, 0.94, 0.03, misch(f, SCHWARZ, 0.35), i / n * ZWEI / 3)
			vieleck(st, 3, 0.94, 0.012, misch(f, WEISS, 0.35), i / n * ZWEI / 3)
		end
		perlen(st, 15, 0.94, 0.028, WEISS, WEISS)
		st.reif(0.46, 0.014, WEISS)
	end })
	local lauf = w.siegel({ breit = 7.8, f = WEISS, h = 1.5, rang = 3, malen = function(st: Stift)
		for i = 0, 2 do st.bogen(0.955, 0.02, WEISS, F[i + 2], 0.25, i * 120) end
	end })
	return lagen(w, { { k = rad, tempo = 0.36 }, { k = dreieck, tempo = -0.6 }, { k = lauf, tempo = 1.5 } }, 7.8, C(120, 140, 255))
end
BODEN["Donnergott"] = function(w: Bauer): (number) -> ()
	local gold, blau = w.f[1], w.f[2]
	local NACHT, hell = C(10, 14, 52), C(240, 246, 255)
	local trommel = w.siegel({ breit = 8, f = gold, h = 1.35, fein = 60, rang = 2, malen = function(st: Stift)
		grund(st, NACHT, blau, 0.82)
		lichtreif(st, 0.955, 0.011, gold, C(255, 250, 220))
		-- Wolkenwirbel im Kreis
		for i = 0, 11 do
			local a = i / 12 * ZWEI
			local x, y = ort(a, 0.82)
			local l: { { number } } = {}
			for j = 0, 30 do
				local k = j / 30
				local b = a - PI / 2 + k * 8.4
				local r = 0.012 + 0.085 * k
				table.insert(l, { x + cos(b) * r, y + sin(b) * r })
			end
			st.weg(l, 0.026, C(40, 70, 170))
			st.weg(l, 0.011, hell)
		end
		lichtreif(st, 0.69, 0.009, gold, C(255, 250, 220))
		for i = 0, 7 do zackenblitz(st, i / 8 * ZWEI, 0.55, 0.11, C(255, 250, 214), gold) end
		lichtreif(st, 0.4, 0.008, gold, C(255, 250, 220))
		-- drei Donnertropfen, die einander jagen
		for i = 0, 2 do
			local a = i / 3 * ZWEI
			local x, y = ort(a, 0.2)
			st.punkt(x, y, 0.105, gold)
			local l: { { number } } = {}
			for j = 0, 10 do
				local tx, ty = ort(a + j / 10 * 2, 0.27 + 0.065 * j / 10)
				table.insert(l, { tx, ty })
			end
			st.weg(l, 0.05, gold)
			st.punkt(x, y, 0.045, NACHT)
		end
	end })
	local figuren = {}
	for z = 1, 2 do
		figuren[z] = w.siegel({ breit = 7.6, f = blau, h = 1.8, fein = 55, rang = 1 + z, malen = function(st: Stift) entladung(st, 6, z * 41, 0.4, 0.95, 0.013, WEISS, C(50, 100, 255)) end })
	end
	for z, k in figuren do w.stapel(k, 1 + z) end
	local seit, wach = -9, 1
	w.immer(function(t)
		if t - seit > 0.6 + 0.7 * zuf(floor(seit * 10), 9) or t < seit then seit, wach = t, wach % 2 + 1 end
		for z, k in figuren do
			w.leg(k, CF(0, HOEHE + 0.05, 0) * W(0, z * 2.6 + floor(t) * 0.7, 0))
			w.hell(k, if z == wach then nachglut(t - seit) else 0)
		end
	end)
	return lagen(w, { { k = trommel, tempo = 0.3 } }, 8, blau)
end
BODEN["Kaiserglanz"] = function(w: Bauer): (number) -> ()
	local gold, hell = w.f[1], w.f[2]
	local tief, rubin, saphir, smaragd = C(190, 104, 12), C(226, 20, 56), C(40, 110, 240), C(20, 170, 90)
	local BLATTGOLD, SCHATTEN = C(255, 206, 70), C(158, 88, 8)
	local lorbeer = w.siegel({ breit = 8, f = gold, h = 1.3, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(46, 22, 2), gold, 0.78)
		lichtreif(st, 0.955, 0.012, gold, hell)
		-- Lorbeer: zwei Zweige, die sich vorn und hinten treffen
		local n = if st.grob then 7 else 14
		for seite = -1, 1, 2 do
			for i = 0, n - 1 do
				local a = seite * (0.1 + i / n * 2.95)
				for d = -1, 1, 2 do
					local x0, y0 = ort(a, 0.79)
					local x1, y1 = ort(a + seite * 0.2, 0.79 + d * 0.11)
					st.blatt(x0, y0, x1, y1, if d > 0 then BLATTGOLD else SCHATTEN, if d > 0 then SCHATTEN else BLATTGOLD, 0, C(255, 244, 190), true)
				end
			end
		end
		st.reif(0.79, 0.009, C(255, 236, 170))
		lichtreif(st, 0.64, 0.008, gold, hell)
		-- Edelsteine in Fassungen
		for i = 0, 11 do
			local a = i / 12 * ZWEI
			local f = ({ rubin, saphir, smaragd })[i % 3 + 1]
			steinchen(st, a, 0.55, 0.075, misch(f, WEISS, 0.65), f, misch(f, SCHWARZ, 0.45))
			local x, y = ort(a + PI / 12, 0.55)
			st.punkt(x, y, 0.018, hell)
		end
		lichtreif(st, 0.455, 0.008, gold, hell)
	end })
	local sonne = w.siegel({ breit = 3.5, f = gold, h = 1.35, fein = 80, rang = 2, malen = function(st: Stift)
		for i = 0, 15 do zacke(st, i / 16 * ZWEI, 0.4, if i % 2 == 0 then 0.98 else 0.74, 0.085, hell, C(226, 140, 24)) end
		st.scheibe(0.4, { hell, gold, tief }, { 0, 0, 0 })
		st.reif(0.4, 0.024, hell)
		sternzug(st, 8, 3, 0.34, 0.02, C(140, 70, 4))
	end })
	local lauf = w.siegel({ breit = 8, f = gold, h = 1.5, rang = 3, malen = function(st: Stift)
		for i = 0, 3 do st.bogen(0.955, 0.028, WEISS, gold, 0.18, i * 90) end
		for i = 0, 1 do st.bogen(0.64, 0.016, WEISS, gold, 0.2, i * 180) end
	end })
	return lagen(w, { { k = lorbeer, tempo = 0.2 }, { k = sonne, tempo = -0.5 }, { k = lauf, tempo = 1.2 } }, 8, gold)
end

-- ---------- gewöhnlich ----------
BAU["Staubwirbel"] = function(w: Bauer)
	local sand, braun = w.f[1], w.f[2]
	fleck(w, { sand, braun }, 5.4, 0.3)
	BODEN["Staubwirbel"](w)
	-- aufgewirbelter Staub
	w.quelle({ b = "rauch", f = { misch(sand, WEISS, 0.3), sand, braun }, r = 20, l = { 0.7, 1.3 }, v = { 0.7, 2.2 }, g = { 0.5, 1.1, 1.5 }, d = { 1, 0.5, 0.68, 1 }, glut = 0.25, h = 1.2, dreh = { 90, 180 }, streu = 16, form = "Disc", rand = true, mass = V(2.8, 0.1, 2.8), ort = V(0, 0.55, 0), rang = 1 })
	nebel(w, { misch(sand, WEISS, 0.2), sand, braun }, 5.6, 0.5, 0.25)
	-- der Wirbel: Windbänder, unten eng, oben weit
	for i = 1, 6 do
		local ab, tempo = zuf(i, 1), 5 + zuf(i, 2) * 1.8
		w.band({ f = { misch(sand, WEISS, 0.4), sand, braun }, breit = 0.08 + 0.07 * zuf(i, 3), leben = 0.5, h = 1, glut = 0.5, d = { 0.15, 0.4, 1 }, rang = if i <= 2 then 1 elseif i <= 4 then 2 else 3 }, function(t)
			local k = 0.5 + 0.5 * sin(t * 0.9 + ab * ZWEI)
			return kreis(t * tempo + i * 1.05, 0.9 + 1.5 * k, 0.25 + 3.4 * k)
		end)
	end
	-- Sandkörner fliegen mit
	w.quelle({ b = "schein", f = { misch(sand, WEISS, 0.4), sand }, r = 28, l = { 0.6, 1.2 }, v = { 1, 3.4 }, g = { 0.1, 0.1, 0 }, gs = 0.5, d = { 0, 0, 1 }, h = 2.2, streu = 30, form = "Disc", rand = true, mass = V(3.2, 0.1, 3.2), ort = V(0, 0.2, 0) })
	welle(w, { sand, braun }, 1.4, 5.6, 1.3, 1.2, 0.9)
end
BAU["Seifenblasen"] = function(w: Bauer)
	local blau, rosa = w.f[1], w.f[2]
	schein(w, { blau, rosa }, 5.6, 0.2)
	fleck(w, { blau, rosa }, 5, 0.28)
	BODEN["Seifenblasen"](w)
	-- große Blasen aus Glas mit schillerndem Rand; oben platzen sie
	local ort = w.punkt()
	local ring = w.quelle({ b = "reif", f = { WEISS, rosa }, r = 0, l = { 0.35 }, g = { 0.7, 1.7 }, d = { 0, 1 }, h = 3, an = ort, rang = 2 })
	local tropfen = w.quelle({ b = "schein", f = { WEISS, blau }, r = 0, l = { 0.3, 0.6 }, v = { 1.6, 3.4 }, g = { 0.13, 0 }, h = 4, streu = 180, auf = -5, an = ort, rang = 2 })
	for i = 1, if w.stufe >= 3 then 8 elseif w.stufe == 2 then 5 else 3 do
		local gr = 0.5 + zuf(i) * 0.62
		local b = w.hub()
		w.dran(b, "k", V(gr, gr, gr), CF(), if i % 2 == 0 then blau else rosa, GLAS, 0.62)
		w.dran(b, "k", V(gr, gr, gr) * 1.04, CF(), if i % 2 == 0 then rosa else blau, FELD, 0.1)
		w.dran(b, "e", V(0.3, 0.16, 0.06) * gr, CF(-0.2 * gr, 0.25 * gr, -0.36 * gr) * W(-0.6, -0.5, 0.7), WEISS, NEON, 0.05)
		w.dran(b, "e", V(0.12, 0.08, 0.04) * gr, CF(0.22 * gr, -0.26 * gr, -0.36 * gr), WEISS, NEON, 0.3)
		local ab, tempo, r, vor = zuf(i, 3), 0.15 + zuf(i, 4) * 0.1, 1.5 + zuf(i, 5) * 0.9, 0
		w.immer(function(t)
			local k = (t * tempo + ab) % 1
			local p = kreis(i * 2.4 + t * 0.4 + sin(t * 1.4 + i) * 0.35, r + sin(t * 2.1 + i * 2) * 0.14, 0.4 + k * 4.9)
			if k < vor then
				w.setz(ort, p + V(0, 4.9, 0))
				w.stoss(ring, 1)
				w.stoss(tropfen, 9)
			end
			vor = k
			w.stell(b, CF(p) * W(0, PI, sin(t * 1.7 + i) * 0.3))
			w.mal(b, min(1, k * 7) * (1 + sin(t * 5 + i) * 0.04))
			w.blass(b, (k - 0.96) * 25)
		end)
	end
	-- viele kleine Blasen
	w.quelle({ b = "reif", f = { WEISS, blau, rosa }, r = 13, l = { 1.6, 2.8 }, v = { 0.7, 1.7 }, g = { 0.1, 0.34, 0.4 }, gs = 0.5, d = { 0.6, 0, 0.1, 1 }, h = 2.6, dreh = 40, streu = 12, form = "Disc", mass = V(4.6, 0.2, 4.6), ort = V(0, 0.3, 0), rang = 1 })
	glitzern(w, { WEISS, blau, rosa }, 7, 0.55, 2.6)
end
BAU["Glühwürmchen"] = function(w: Bauer)
	local hell, gruen = w.f[1], w.f[2]
	fleck(w, { hell, gruen }, 5, 0.26)
	BODEN["Glühwürmchen"](w)
	schein(w, { gruen }, 5.4, 0.16)
	for i = 1, 10 do
		local a, b, c, r = 0.5 + zuf(i, 1) * 0.7, 0.4 + zuf(i, 2) * 0.6, zuf(i, 3) * ZWEI, 1.7 + zuf(i, 4) * 0.9
		w.band({ f = { misch(hell, WEISS, 0.25), hell, gruen }, breit = 0.07, leben = 0.7, h = 1.5, kopf = 0.7, d = { 0.1, 0.5, 1 }, rang = if i <= 3 then 1 elseif i <= 6 then 2 else 3 }, function(t)
			local wi = c + t * a + 0.8 * sin(t * b + i)
			local p = kreis(wi, r + 0.35 * sin(t * 1.3 + i), 2.7 + 1.9 * sin(t * b * 1.1 + i * 1.7) + 0.2 * sin(t * 4 + i))
			return p, 0, 0.12 + 0.88 * clamp(0.5 + 1.3 * sin(t * 2.1 + i * 1.9), 0, 1) -- sie blinken
		end)
	end
	w.quelle({ b = "schein", f = { hell, gruen }, r = 14, l = { 1.4, 2.4 }, v = { 0.2, 0.7 }, g = { 0, 0.12, 0 }, d = { 0 }, h = 3, streu = 40, form = "Box", mass = V(5, 3, 5), ort = V(0, 1.8, 0) })
end
BAU["Herbstlaub"] = function(w: Bauer)
	local orange, rot, gelb = w.f[1], w.f[2], w.f[3]
	schein(w, { orange, rot }, 5.8, 0.2)
	fleck(w, { gelb, orange }, 5.6, 0.3)
	BODEN["Herbstlaub"](w)
	-- Blätter taumeln in weiten Kreisen herab
	for i = 1, 11 do
		local satt = ({ rot, orange, misch(gelb, orange, 0.3) })[i % 3 + 1]
		local zeig = figur(w, 0.86 + 0.42 * zuf(i, 1), satt, 1.35, if i <= 3 then 1 elseif i <= 7 then 2 else 3, function(st: Stift) ahornblatt(st, misch(satt, C(255, 240, 170), 0.6), satt, misch(satt, C(70, 8, 0), 0.5)) end)
		local ab, tempo, r, dr = zuf(i, 2), 0.13 + 0.07 * zuf(i, 3), 1.5 + 1.1 * zuf(i, 4), if i % 2 == 0 then 1 else -1
		w.immer(function(t)
			local k = (t * tempo + ab) % 1
			local pendel = sin(t * 2.6 + i * 1.3)
			zeig(kreis(i * 2.4 + t * 1.15 + pendel * 0.22, r + 0.2 * pendel, 5.3 - 5 * k + 0.16 * abs(pendel)), max(0, 1 - k * 9) + max(0, k * 9 - 8), dr * (pendel * 55 + t * 40), 1.05 * sin(t * 2.1 + i * 1.9))
		end)
	end
	-- der Wind, der sie trägt
	for i = 1, 4 do
		w.band({ f = { misch(gelb, WEISS, 0.4), orange, rot }, breit = 0.07, leben = 0.75, h = 1.5, d = { 0.1, 0.4, 1 }, rang = if i <= 1 then 1 elseif i <= 2 then 2 else 3 }, function(t)
			local k = 0.5 + 0.5 * sin(t * 0.7 + i * 1.57)
			return kreis(t * 3.2 + i * 1.57, 1.7 + 0.8 * k, 0.4 + 4.2 * k)
		end)
	end
	w.quelle({ b = "schein", f = { gelb, orange }, r = 18, l = { 1, 2 }, v = { 0.2, 0.8 }, g = { 0, 0.12, 0 }, d = { 0 }, h = 3.4, streu = 60, form = "Cylinder", mass = V(5, 4.6, 5), ort = V(0, 2.6, 0) })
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
	schein(w, { C(110, 160, 220), C(60, 90, 150) }, 5.8, 0.22)
	fleck(w, { kupfer }, 5, 0.26)
	BODEN["Zahnräder"](w)
	-- hinter dem Rücken ein großes Rad, in das zwei kleine greifen; ein viertes dreht sich unter den Füßen
	local gross = w.siegel({ breit = 4.4, f = stahl, h = 1.5, beide = true, rang = 1, malen = function(st: Stift) zahnrad(st, 16, stahl, misch(stahl, WEISS, 0.6)) end })
	local k1 = w.siegel({ breit = 2.2, f = kupfer, h = 1.6, beide = true, rang = 2, malen = function(st: Stift) zahnrad(st, 8, kupfer, C(255, 226, 180)) end })
	local k2 = w.siegel({ breit = 2.2, f = kupfer, h = 1.6, beide = true, rang = 2, malen = function(st: Stift) zahnrad(st, 8, kupfer, C(255, 226, 180)) end })
	local ORT = CF(0, 3.2, 1.3) * W(PI / 2, 0, 0)
	local r = 3.02
	-- Funken, wo die Räder ineinander greifen
	for _, a in { 0.5, PI - 0.5 } do
		w.quelle({ b = "schein", f = { WEISS, kupfer, C(255, 90, 20) }, r = 13, l = { 0.25, 0.55 }, v = { 2, 5 }, g = { 0.13, 0.1, 0 }, d = { 0, 0, 1 }, h = 5, lang = { 1.2, 0.4 }, streu = 60, auf = -12, ort = V(cos(a) * 2.05, 3.2 - sin(a) * 2.05, 1.3), rang = 2 })
	end
	w.quelle({ b = "schein", f = { kupfer, C(255, 90, 20) }, r = 12, l = { 1, 2 }, v = { 0.6, 1.8 }, g = { 0.1, 0.08, 0 }, d = { 0, 0, 1 }, h = 4, streu = 20, form = "Disc", rand = true, mass = V(4.8, 0.1, 4.8), ort = V(0, 0.2, 0) })
	w.immer(function(t)
		local a = t * 0.9
		w.leg(gross, ORT * W(0, a, 0))
		w.leg(k1, ORT * CF(cos(0.5) * r, 0.02, sin(0.5) * r) * W(0, -a * 2 + 0.2, 0))
		w.leg(k2, ORT * CF(-cos(0.5) * r, 0.02, sin(0.5) * r) * W(0, -a * 2 + 0.2, 0))
	end)
end
BAU["Konfetti"] = function(w: Bauer)
	local WENDE = { 0.85, -0.85, 0.85, -0.85, 0.85, -0.85 }
	schein(w, { w.f[1], w.f[3] }, 5.6, 0.16)
	BODEN["Konfetti"](w)
	local boeller = {}
	for i, f in w.f do
		-- Schnipsel, die sich beim Fallen überschlagen
		w.quelle({ b = "quadrat", f = { f }, r = 5, l = { 2, 2.9 }, v = { -0.5, 0 }, g = { 0.24, 0.24, 0.2 }, gs = 0.3, d = { 0, 0, 0, 1 }, h = 1.5, glut = 0.35, wende = WENDE, dreh = 200, auf = -1.1, streu = 20, form = "Disc", mass = V(4.6, 0.1, 4.6), ort = V(0, 5.4, 0), rang = if i <= 2 then 1 else 2 })
		-- alle paar Sekunden knallt es von beiden Seiten
		for seite = -1, 1, 2 do
			table.insert(boeller, w.quelle({ b = "quadrat", f = { f }, r = 0, l = { 1.4, 2.2 }, v = { 8, 13 }, g = { 0.26, 0.24, 0.18 }, gs = 0.3, d = { 0, 0, 0, 1 }, h = 1.6, glut = 0.35, wende = WENDE, dreh = 260, bremse = 2.2, auf = -7, streu = 24, ort = V(seite * 1.9, 0.3, 0.2), rang = 3 }))
		end
	end
	local knall = w.quelle({ b = "funke", f = { WEISS }, r = 0, l = { 0.18, 0.3 }, g = { 0.4, 2.4, 0 }, d = { 0, 0, 1 }, h = 3, form = "Box", mass = V(4, 0.1, 0.2), ort = V(0, 0.6, 0.2), rang = 3 })
	-- Luftschlangen
	for i = 1, 4 do
		local f = w.f[i]
		w.band({ f = { misch(f, WEISS, 0.3), f, f }, breit = 0.13, leben = 0.85, h = 1.2, glut = 0.55, d = { 0, 0.15, 1 }, w = { 1, 1, 0.3 }, rang = if i <= 2 then 2 else 3 }, function(t)
			local a = t * 2.3 + i * PI / 2
			return kreis(a, 2.1 + 0.25 * sin(t * 9 + i), 2.6 + 1.5 * sin(t * 0.8 + i * 1.6) + 0.22 * sin(t * 11 + i * 2))
		end)
	end
	glitzern(w, { WEISS, w.f[2], w.f[3] }, 11, 0.55, 3)
	local ab = 0
	w.immer(function(t)
		if t >= ab then
			ab = t + 2.6
			w.stoss(knall, 3)
			for _, q in boeller do w.stoss(q, 6) end
		end
	end)
end
-- ---------- ungewöhnlich ----------
BAU["Schneegestöber"] = function(w: Bauer)
	local weiss, eis = w.f[1], w.f[2]
	schein(w, { eis, C(90, 150, 255) }, 6, 0.26)
	fleck(w, { weiss, eis }, 6.2, 0.36)
	BODEN["Schneegestöber"](w)
	-- Flockenwirbel: viele weiche, dazu große gezackte
	w.quelle({ b = "schein", f = { weiss, eis }, r = 46, l = { 1.6, 2.6 }, v = { -0.4, 0.2 }, g = { 0, 0.16, 0.14, 0 }, gs = 0.5, d = { 0, 0, 0, 0.6 }, h = 2.2, auf = -1.1, streu = 90, form = "Cylinder", mass = V(5.4, 2, 5.4), ort = V(0, 4.4, 0), rang = 1 })
	for i = 1, 10 do
		local zeig = figur(w, 0.62 + 0.5 * zuf(i, 1), eis, 1.9, if i <= 3 then 1 elseif i <= 6 then 2 else 3, function(st: Stift) schneekristall(st, WEISS, C(110, 176, 255), i) end)
		local ab, tempo, r = zuf(i, 2), 0.14 + 0.08 * zuf(i, 3), 1.6 + zuf(i, 4)
		w.immer(function(t)
			local k = (t * tempo + ab) % 1
			zeig(kreis(i * 2.4 - t * 0.9 + 0.3 * sin(t * 1.3 + i), r, 5.4 - 4.9 * k), max(0, 1 - k * 7) + max(0, k * 7 - 6), t * 50 * (if i % 2 == 0 then 1 else -1) + i * 40, 0.7 * sin(t * 1.4 + i * 2.3))
		end)
	end
	-- eisiger Wind
	for i = 1, 4 do
		w.band({ f = { WEISS, eis, C(90, 150, 255) }, breit = 0.06, leben = 0.7, h = 1.7, d = { 0.1, 0.45, 1 }, rang = if i <= 2 then 2 else 3 }, function(t)
			return kreis(-t * 3 + i * 1.57, 2.1 + 0.4 * sin(t + i), 2.6 + 2 * sin(t * 0.8 + i * 1.57))
		end)
	end
	nebel(w, { weiss, eis }, 6.4, 0.4)
end
-- Herzschlag: zwei Schläge kurz hintereinander, 0 … 1
local function herzschlag(t: number): number
	local k = t * 1.15 % 1
	return max(0, 1 - abs(k - 0.08) / 0.08) + 0.75 * max(0, 1 - abs(k - 0.3) / 0.1)
end
BAU["Herzklopfen"] = function(w: Bauer)
	local rot, rosa = w.f[1], w.f[2]
	local licht = schein(w, { rot, C(255, 40, 100) }, 5.8, 0.3, nil, 4)
	fleck(w, { rot, rosa }, 5.8, 0.4)
	BODEN["Herzklopfen"](w)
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
	-- Herzen aus Leuchtröhre steigen auf: dunkler Saum, heller Kern, innen ein zweites
	for i = 1, 10 do
		local zeig = figur(w, 0.6 + 0.5 * zuf(i, 1), rosa, 1.9, if i <= 3 then 1 elseif i <= 7 then 2 else 3, function(st: Stift)
			if not st.grob then st.schein(1, rot, 0.45) end
			herzlinie(st, PI / 2, 0, 0.9, 0.24, if i % 2 == 0 then C(190, 0, 66) else C(150, 0, 30))
			herzlinie(st, PI / 2, 0, 0.9, 0.09, if i % 2 == 0 then misch(rosa, WEISS, 0.5) else misch(rot, WEISS, 0.45))
			if i % 3 ~= 0 then herzlinie(st, PI / 2, 0.02, 0.42, 0.06, if i % 2 == 0 then rot else rosa) end
		end)
		local ab, tempo, r = zuf(i, 2), 0.2 + 0.1 * zuf(i, 3), 1.3 + 1.1 * zuf(i, 4)
		w.immer(function(t)
			local k = (t * tempo + ab) % 1
			zeig(kreis(i * 2.4 + 0.5 * sin(t * 1.6 + i), r + 0.2 * sin(t * 2 + i), 0.45 + 4.9 * k), clamp(max(0, 1 - k * 8) + clamp(k * 3 - 2, 0, 1) - 0.35 * herzschlag(t), 0, 1), 16 * sin(t * 2.2 + i), 0.5 * sin(t * 1.7 + i * 2.1))
		end)
	end
	local ring = w.quelle({ b = "welle", f = { WEISS, rosa, rot }, r = 0, l = { 0.9 }, g = { 1, 7 }, d = { 0.1, 0.3, 1 }, h = 2, flach = true, fest = true, ort = V(0, 0.12, 0), rang = 2 })
	glitzern(w, { WEISS, rosa }, 9, 0.5, 3)
	glimmen(w, { rosa, rot }, 15, 4.6, 3, 0.14, 4)
	w.umriss(rosa, 0.5)
	local war = false
	w.immer(function(t)
		local s = herzschlag(t)
		for n, h in herzen do
			w.leg(h, CF(0, 3.2, 0))
			w.hell(h, (if n == 3 then 0.6 else 0.42) + 0.7 * herzschlag(t - n * 0.07))
		end
		w.stark(licht, 0.75 + 0.5 * s)
		if s > 0.5 and not war then w.stoss(ring, 1) end
		war = s > 0.5
	end)
end
BAU["Kirschblüten"] = function(w: Bauer)
	local rosa, hell = w.f[1], w.f[2]
	schein(w, { rosa, C(255, 110, 170) }, 6, 0.26)
	fleck(w, { hell, rosa }, 5.8, 0.34)
	BODEN["Kirschblüten"](w)
	for i = 1, 10 do
		local zeig = figur(w, 0.6 + 0.42 * zuf(i, 1), rosa, 1.45, if i <= 3 then 1 elseif i <= 6 then 2 else 3, function(st: Stift) kirschbluete(st, misch(hell, WEISS, 0.35), rosa, C(214, 40, 110)) end)
		local ab, tempo, r = zuf(i, 2), 0.1 + 0.06 * zuf(i, 3), 1.6 + zuf(i, 4)
		w.immer(function(t)
			local k = (t * tempo + ab) % 1
			local pendel = sin(t * 1.7 + i * 1.3)
			zeig(kreis(i * 2.4 + t * 0.8 + pendel * 0.2, r + 0.2 * pendel, 5.4 - 5 * k), max(0, 1 - k * 9) + max(0, k * 9 - 8), pendel * 40 + t * 30, 1.05 * sin(t * 1.6 + i * 2.2))
		end)
	end
	-- einzelne Blütenblätter taumeln dazwischen
	w.quelle({ b = "schein", f = { hell, rosa }, r = 24, l = { 1.8, 3 }, v = { 0, 0.5 }, g = { 0, 0.34, 0.32, 0 }, gs = 0.3, d = { 0, 0, 0, 0.5 }, h = 1.5, glut = 0.6, wende = { 0.6, -0.5, 0.7, -0.6, 0.5 }, dreh = 160, auf = -0.7, streu = 90, form = "Cylinder", mass = V(5.4, 2.4, 5.4), ort = V(0, 4.2, 0), rang = 1 })
	for i = 1, 4 do
		w.band({ f = { WEISS, rosa, C(255, 90, 160) }, breit = 0.08, leben = 0.9, h = 1.5, d = { 0.1, 0.4, 1 }, kopf = 0.4, rang = if i <= 2 then 2 else 3 }, function(t)
			return kreis(t * 2.1 + i * 1.57, 2.1 + 0.35 * sin(t * 0.9 + i), 2.7 + 2 * sin(t * 0.6 + i * 1.57))
		end)
	end
	glitzern(w, { WEISS, rosa }, 9, 0.5, 2.8)
end
BAU["Schweißfunken"] = function(w: Bauer)
	local gelb, orange = w.f[1], w.f[2]
	local blau = C(170, 210, 255)
	fleck(w, { gelb, orange }, 5.6, 0.36)
	BODEN["Schweißfunken"](w)
	schein(w, { orange, C(200, 60, 10) }, 5.4, 0.18)
	-- die Flamme wandert über den Körper: gleißender Lichtbogen, Funkenregen, Rauch
	local ort = w.punkt(V(0, 3, -1.2))
	w.quelle({ b = "funke", f = { WEISS, blau }, r = 16, l = { 0.05, 0.12 }, g = { 0.8, 1.6, 0.4 }, gs = 0.5, d = { 0, 0.1, 0.6 }, h = 2.6, dreh = 30, an = ort, fest = true, rang = 1 })
	w.quelle({ b = "schein", f = { C(255, 246, 214), gelb, orange, C(150, 30, 5) }, r = 90, l = { 0.35, 0.95 }, v = { 3, 9 }, g = { 0.17, 0.15, 0.1, 0 }, gs = 0.4, d = { 0, 0, 0.2, 1 }, h = 6, lang = { 2.2, 1.4, 0.4 }, streu = 75, auf = -17, bremse = 0.6, an = ort, rang = 1 })
	local stoss = w.quelle({ b = "schein", f = { WEISS, gelb, orange }, r = 0, l = { 0.4, 0.8 }, v = { 7, 13 }, g = { 0.2, 0.16, 0 }, d = { 0, 0, 1 }, h = 7, lang = { 2.6, 0.6 }, streu = 85, auf = -20, bremse = 0.8, an = ort, rang = 2 })
	w.quelle({ b = "rauch", f = { C(150, 160, 180), C(80, 86, 100) }, r = 5, l = { 1, 1.8 }, v = { 0.8, 1.8 }, g = { 0.4, 1.1, 1.8 }, d = { 0.9, 0.75, 1 }, glut = 0.1, dreh = 40, an = ort, rang = 3 })
	-- glühende Tropfen am Boden
	w.quelle({ b = "schein", f = { WEISS, gelb, C(200, 50, 10) }, r = 12, l = { 0.6, 1.4 }, g = { 0.34, 0.26, 0.05 }, gs = 0.4, d = { 0, 0.1, 1 }, h = 3, flach = true, form = "Disc", mass = V(5, 0.1, 5), ort = V(0, 0.1, 0) })
	local l = w.licht(blau, 12, 3)
	local ab, von, nach, seit = 0, V(0, 3, -1.2), V(1, 2, -0.9), 0
	w.immer(function(t)
		if t >= ab then
			seit, ab = t, t + 0.9 + math.random() * 0.8
			von, nach = nach, kreis(math.random() * ZWEI, 1.25, 0.9 + math.random() * 3.6)
			w.stoss(stoss, 26)
		end
		local p = von:Lerp(nach, weich((t - seit) / 0.5)) + V(0, 0.08 * sin(t * 30), 0)
		w.setz(ort, p)
		w.leuchte(l, 0.35 + 0.65 * abs(sin(t * 47) * sin(t * 31)), p)
	end)
end
BAU["Giftnebel"] = function(w: Bauer)
	local grell, tief = w.f[1], w.f[2]
	schein(w, { grell, tief }, 6, 0.18)
	fleck(w, { grell, tief }, 6.6, 0.34)
	BODEN["Giftnebel"](w)
	-- Schwaden kriechen über den Boden und steigen auf
	w.quelle({ b = "rauch", f = { misch(grell, WEISS, 0.2), grell, tief, C(14, 50, 24) }, r = 13, l = { 1.4, 2.4 }, v = { 0.5, 1.5 }, g = { 0.7, 1.5, 1.9 }, d = { 1, 0.68, 0.8, 1 }, glut = 0.5, h = 1, dreh = 34, streu = 22, form = "Disc", mass = V(4.2, 0.1, 4.2), ort = V(0, 0.8, 0), rang = 1 })
	nebel(w, { misch(grell, WEISS, 0.2), grell, tief }, 7, 0.55, 0.5)
	-- Giftlache: Ringe, wo eine Blase platzt
	w.quelle({ b = "reif", f = { WEISS, grell }, r = 5, l = { 0.6, 1 }, g = { 0.2, 1.7 }, gs = 0.4, d = { 0, 0.2, 1 }, h = 2.4, flach = true, form = "Disc", mass = V(5, 0.1, 5), ort = V(0, 0.12, 0), rang = 2 })
	-- Blasen: Rand, Kern und Glanz
	w.quelle({ b = "reif", f = { WEISS, grell }, r = 13, l = { 1.2, 2.2 }, v = { 0.9, 2.1 }, g = { 0.12, 0.44, 0.52 }, gs = 0.5, d = { 0.3, 0, 0, 1 }, h = 2.4, dreh = 30, streu = 10, form = "Disc", mass = V(4.4, 0.1, 4.4), ort = V(0, 0.2, 0), rang = 1 })
	glimmen(w, { misch(grell, WEISS, 0.5), grell, tief }, 22, 4.8, 3, 0.15, 4)
	for i = 1, 5 do
		w.band({ f = { misch(grell, WEISS, 0.4), grell, tief }, breit = 0.1, leben = 1.1, h = 1.4, d = { 0.1, 0.4, 1 }, rang = if i <= 2 then 2 else 3 }, function(t)
			local k = (t * 0.24 + i / 5) % 1
			return kreis(i * 1.26 + t * 1.5, 1.4 + 0.9 * sin(k * PI), 0.2 + 4.9 * k), floor(t * 0.24 + i / 5), min(1, 5 * (1 - k))
		end)
	end
	w.umriss(grell, 0.5)
end
BAU["Notenwirbel"] = function(w: Bauer)
	local pink, blau = w.f[1], w.f[2]
	schein(w, { pink, blau }, 6, 0.26)
	fleck(w, { blau, pink }, 5.8, 0.34)
	BODEN["Notenwirbel"](w)
	local function welleY(a: number, t: number): number return 2.8 + 0.75 * sin(a * 2 + t * 1.6) end
	-- fünf Notenlinien laufen in Wellen um den Körper
	for i = -2, 2 do
		w.band({ f = { WEISS, if i % 2 == 0 then pink else blau, if i % 2 == 0 then blau else pink }, breit = 0.045, leben = 1.5, h = 2, d = { 0, 0.3, 1 }, w = { 1, 1, 1 }, rang = if i == 0 then 1 else 2 }, function(t)
			local a = t * 2.3
			return kreis(a, 2.2, welleY(a, t) + i * 0.2)
		end)
	end
	for i = 1, 10 do
		local f = if i % 2 == 0 then pink else blau
		local zeig = figur(w, 0.72 + 0.34 * zuf(i, 1), f, 2, if i <= 3 then 1 elseif i <= 7 then 2 else 3, function(st: Stift) note(st, i % 3 // 2 + 1, misch(f, WEISS, 0.62), misch(f, C(30, 0, 70), 0.35)) end)
		w.immer(function(t)
			local a = t * 0.95 + i / 10 * ZWEI
			local takt = abs(sin(t * PI * 2 + i))
			zeig(kreis(a, 2.25 + 0.25 * sin(i * 2.3), welleY(a, t) + 0.35 + 1.1 * (zuf(i, 2) - 0.5) + 0.22 * takt), 0.18 - 0.18 * takt, 14 * sin(t * PI * 2 + i), 0.35 * sin(t * 2 + i))
		end)
	end
	-- Pegelsäulen am Boden hüpfen im Takt
	local pegel = saeulen(w, 14, 2.6, { WEISS, blau, pink }, 0.34, 1.5, 2)
	welle(w, { pink, blau }, 2, 7, 1, 1, 1.8)
	glitzern(w, { WEISS, pink, blau }, 7, 0.5, 2.6, 3)
	w.immer(function(t)
		local schlag = max(0, 1 - (t * 2 % 1) * 2.2)
		pegel(function(_, i) return 0.35 + 0.9 * abs(sin(t * 5.3 + i * 1.7) * sin(t * 3.1 + i * 2.9)) + 0.6 * schlag end)
	end)
end
-- ---------- selten ----------
BAU["Feuerkreis"] = function(w: Bauer)
	local hell, orange, rot = C(255, 222, 130), w.f[1], w.f[2]
	schein(w, { orange, rot }, 6, 0.24)
	fleck(w, { orange, rot }, 6.6, 0.5)
	BODEN["Feuerkreis"](w)
	flammen(w, { hell, orange, rot }, 4.6, 3, 1)
	-- zwei Feuerkometen jagen sich um den Körper
	for i = 0, 1 do
		w.band({ f = { hell, orange, rot }, breit = 0.22, leben = 0.7, h = 1.5, kopf = 0.6, kern = C(255, 244, 214), rang = if i == 0 then 2 else 3 }, function(t)
			return kreis(t * 3.1 + i * PI, 2.2, 1.9 + 1.2 * sin(t * 1.3 + i * PI))
		end)
	end
	glimmen(w, { hell, orange, rot }, 24, 5, 5, 0.12, 4)
	local l = w.licht(orange, 11, 1.4)
	w.immer(function(t)
		w.leuchte(l, 0.85 + 0.15 * sin(t * 13) * sin(t * 7.3))
	end)
end
BAU["Frostkristalle"] = function(w: Bauer)
	local eis, blau = w.f[1], w.f[2]
	schein(w, { eis, blau }, 6.2, 0.22)
	fleck(w, { eis, blau }, 6.6, 0.42)
	BODEN["Frostkristalle"](w)
	-- kalter Dunst kriecht über den Boden
	nebel(w, { WEISS, eis, blau }, 6.6, 0.4, 0.6, 1)
	-- Eiszacken wachsen im Kreis aus dem Boden
	for i = 1, 11 do
		local k = kristall(w, eis, C(50, 130, 255), 0.32 + 0.2 * zuf(i, 1), if i % 2 == 0 then 2 else 3)
		local a, r, hoch = i / 11 * ZWEI + zuf(i, 2) * 0.3, 1.9 + 0.5 * zuf(i, 3), 0.62 + 0.62 * zuf(i, 4)
		w.immer(function(t)
			local achse = kreis(a, 0.45, 1).Unit * hoch * (0.75 + 0.25 * sin(t * 1.1 + i * 1.9))
			k(kreis(a, r, 0) + achse * 0.8, achse, 0.8 + 0.2 * sin(t * 2.3 + i * 2))
		end)
	end
	-- Kristalle schweben im Kreis und funkeln
	for i = 1, 8 do
		local k = kristall(w, misch(eis, WEISS, 0.3), blau, 0.2 + 0.1 * zuf(i, 5), if i % 2 == 0 then 2 else 3)
		local lang = 0.32 + 0.26 * zuf(i, 6)
		w.immer(function(t)
			k(kreis(i / 8 * ZWEI + t * 0.7, 2.2 + 0.25 * sin(t + i), 3.1 + 1.3 * sin(t * 0.8 + i * 1.9)), V(0.35 * sin(t * 1.3 + i), 1, 0.35 * cos(t * 1.1 + i)).Unit * lang, 0.85 + 0.35 * sin(t * 3 + i * 1.4))
		end)
	end
	glitzern(w, { WEISS, eis }, 13, 0.6, 2.8)
	w.quelle({ b = "schein", f = { WEISS, eis }, r = 22, l = { 1.4, 2.4 }, v = { -0.6, -0.2 }, g = { 0, 0.1, 0 }, d = { 0 }, h = 2.6, streu = 60, form = "Cylinder", mass = V(5, 4.6, 5), ort = V(0, 3, 0) })
	w.umriss(eis, 0.45)
	local l = w.licht(blau, 11, 1.2)
	w.immer(function(t)
		w.leuchte(l, 0.85 + 0.15 * sin(t * 2))
	end)
end
BAU["Funkenblitz"] = function(w: Bauer)
	local blau, tief = w.f[1], C(50, 90, 255)
	schein(w, { blau, tief }, 6, 0.24)
	fleck(w, { blau, tief }, 5.6, 0.38)
	BODEN["Funkenblitz"](w)
	w.quelle({ b = "funke", f = { WEISS, blau }, r = 7, l = { 0.08, 0.18 }, g = { 0.2, 1.1, 0 }, gs = 0.5, d = { 0, 0, 0.6 }, h = 2.6, dreh = 60, form = "Sphere", rand = true, mass = V(2.6, 4.8, 2.6), ort = V(0, 2.6, 0), fest = true, rang = 1 })
	local ort = w.punkt()
	local funken = w.quelle({ b = "schein", f = { WEISS, blau, tief }, r = 0, l = { 0.2, 0.6 }, v = { 3, 8 }, g = { 0.15, 0.1, 0 }, d = { 0, 0, 1 }, h = 5, lang = { 1.8, 0.6 }, streu = 180, auf = -14, an = ort, rang = 2 })
	local knall = w.quelle({ b = "schein", f = { WEISS, blau }, r = 0, l = { 0.12, 0.2 }, g = { 0.5, 1.5 }, d = { 0.1, 1 }, h = 2, an = ort, fest = true, rang = 2 })
	-- Entladungen springen über den Körper
	local n = if w.stufe >= 3 then 6 else 4
	local arme = {}
	for i = 1, 6 do table.insert(arme, { b = blitz(w, n, 0.05, WEISS, blau, if i <= 2 then 2 else 3), ab = i * 0.12, seit = -9, neu = 0, von = Vector3.zero, nach = Vector3.zero }) end
	-- ein Stromkreis knistert um die Füße
	local STUECKE = 18
	local kranz, naechst = blitz(w, STUECKE, 0.035, WEISS, blau, 3), 0
	w.umriss(blau, 0.35)
	local l = w.licht(blau, 11, 1.8)
	w.immer(function(t)
		local hell = 0.25
		for i, x in arme do
			if t >= x.ab then
				x.seit, x.neu, x.ab = t, 0, t + 0.34 + math.random() * 0.6
				local a, y = math.random() * ZWEI, 0.7 + math.random() * 3.4
				x.von, x.nach = kreis(a, 1.15, y), kreis(a + 1 + math.random(), 1.3 + 0.7 * math.random(), clamp(y + (math.random() - 0.5) * 4, 0.1, 4.9))
				w.setz(ort, x.nach)
				w.stoss(funken, 7)
				w.stoss(knall, 1)
			end
			local k = nachglut(t - x.seit)
			if k > 0 and t >= x.neu then
				x.neu = t + 0.05
				x.b(zacken(x.von, x.nach, n, 0.75), k)
			else
				x.b(nil, k)
			end
			hell = max(hell, k)
		end
		if t >= naechst then
			naechst = t + 0.07
			local weg = {}
			for i = 0, STUECKE do
				local a = i / STUECKE * ZWEI + t * 1.3
				table.insert(weg, kreis(a, 2.2 + (math.random() - 0.5) * 0.7, 0.25 + math.random() * 0.75))
			end
			weg[STUECKE + 1] = weg[1]
			kranz(weg, 0.55 + 0.45 * math.random())
		end
		w.leuchte(l, hell)
	end)
end
BAU["Magnetringe"] = function(w: Bauer)
	local rot, blau, silber = w.f[1], w.f[2], w.f[3]
	local FARBE = { rot, blau, silber }
	local MITTE = CF(0, 2.9, 0)
	schein(w, { blau, rot }, 5.8, 0.18)
	fleck(w, { rot, blau }, 5.4, 0.34)
	BODEN["Magnetringe"](w)
	local function lage(i: number, t: number): CFrame
		if i == 1 then return MITTE * W(t * 0.9, 0, 0.35) elseif i == 2 then return MITTE * W(0.4, 0, t * 0.75 + 1) end
		return MITTE * W(0, t * 0.6, 0) * W(PI / 2, 0, 0)
	end
	for i, f in FARBE do
		local r = 3 - i * 0.24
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
				return lage(i, t) * kreis(t * (3.2 + i * 0.4) + k * PI, r * 0.95, 0)
			end)
		end
		w.immer(function(t) w.leg(ring, lage(i, t) * W(0, t * (0.8 + i * 0.3), 0)) end)
	end
	-- Feldlinien von Pol zu Pol
	local linien = {}
	for i = 1, 8 do table.insert(linien, { i = i, s = w.strahl({ b = "", f = { rot, C(190, 120, 230), blau }, breit = { 0.03 }, d = { 0.95, 0.35, 0.35, 0.95 }, h = 1.3, teile = 22, rang = 3 }) }) end
	w.quelle({ b = "schein", f = { rot, blau }, r = 16, l = { 0.9, 1.5 }, v = { 1.6, 2.6 }, g = { 0, 0.13, 0 }, d = { 0 }, h = 3.4, form = "Sphere", rand = true, ein = true, mass = V(6.4, 6.4, 6.4), ort = V(0, 2.9, 0), fest = true })
	w.umriss(silber, 0.5)
	w.immer(function(t)
		for _, x in linien do
			local a = x.i / 8 * ZWEI + t * 0.5
			local r = 3.3 + 0.5 * sin(t * 1.8 + x.i)
			w.zieh(x.s, V(0, 5.5, 0), V(0, 0.2, 0), kreis(a, r, 1.6), kreis(a, -r, 1.6))
		end
	end)
end
BAU["Wasserspirale"] = function(w: Bauer)
	local blau, hell = w.f[1], w.f[2]
	local tief = C(20, 90, 225)
	schein(w, { blau, tief }, 6.2, 0.22)
	fleck(w, { hell, blau }, 6.4, 0.42)
	BODEN["Wasserspirale"](w)
	-- zwei Wasserstränge winden sich nach oben; je zwei Läufe hintereinander, so reißen sie nie ab
	for i = 1, 4 do
		local strang, versatz = i % 2, if i > 2 then 0.5 else 0
		w.band({ f = { misch(hell, blau, 0.4), blau, tief }, breit = 0.4, leben = 1.45, h = 0.85, glut = 0.4, kern = C(150, 220, 255), w = { 0.2, 0.9, 1, 0.3 }, d = { 0, 0.12, 0.3, 1 }, rang = if i <= 2 then 1 else 2 }, function(t)
			local u = t * 0.36 + versatz + strang * 0.13
			local k = u % 1
			return kreis(k * ZWEI * 1.4 + strang * PI + t * 0.5, 1.6 + 0.7 * (1 - k) + 0.1 * sin(t * 7 + i), 0.15 + 5 * k), floor(u), clamp((1 - k) * 7, 0, 1)
		end)
	end
	-- feine Nebenläufe, die sich um die Stränge legen
	for i = 1, 4 do
		w.band({ f = { misch(hell, WEISS, 0.4), hell, blau }, breit = 0.07, leben = 0.9, h = 1.3, d = { 0, 0.3, 1 }, rang = 3 }, function(t)
			local u = t * 0.42 + i / 4
			local k = u % 1
			local b = t * 9 + i
			return kreis(k * ZWEI * 1.6 + i * 1.57, 2 + 0.26 * cos(b), 0.2 + 4.8 * k + 0.26 * sin(b)), floor(u), clamp((1 - k) * 7, 0, 1)
		end)
	end
	-- Tropfen springen heraus und fallen zurück, am Boden laufen Ringe
	w.quelle({ b = "schein", f = { WEISS, hell, blau }, r = 34, l = { 0.6, 1 }, v = { 2, 4.4 }, g = { 0.14, 0.12, 0.06 }, gs = 0.5, d = { 0, 0, 0.5 }, h = 2.4, glut = 0.7, lang = { 0.6, 0.2, 0.9 }, streu = 40, auf = -11, form = "Cylinder", rand = true, mass = V(4, 4.6, 4), ort = V(0, 2.8, 0) })
	w.quelle({ b = "reif", f = { WEISS, hell }, r = 7, l = { 0.6, 1 }, g = { 0.1, 1.7 }, gs = 0.4, d = { 0, 0.3, 1 }, h = 2.2, flach = true, form = "Disc", mass = V(5.6, 0.1, 5.6), ort = V(0, 0.12, 0), rang = 2 })
	nebel(w, { hell, blau }, 5.8, 0.3, 0.6, 3)
	welle(w, { WEISS, blau }, 2, 7.4, 1.1, 1.3, 1.5)
	glitzern(w, { WEISS, hell }, 8, 0.45, 2.6, 3)
end
BAU["Schattenrauch"] = function(w: Bauer)
	local dunkel, vio = w.f[1], w.f[2]
	local nacht, grell = C(14, 7, 26), C(222, 170, 255)
	schein(w, { vio, C(90, 30, 190) }, 7, 0.4)
	fleck(w, { vio, C(90, 30, 190) }, 6.4, 0.4)
	BODEN["Schattenrauch"](w)
	-- dunkler Rauch, der das Licht verschluckt
	w.quelle({ b = "rauch", f = { dunkel, nacht, nacht }, r = 21, l = { 1.1, 2 }, v = { 0.8, 2.4 }, g = { 0.8, 1.8, 2.5 }, d = { 1, 0.12, 0.4, 1 }, glut = 0, dreh = 55, streu = 16, form = "Disc", rand = true, mass = V(3.8, 0.1, 3.8), ort = V(0, 0.3, 0), rang = 1 })
	w.quelle({ b = "rauch", f = { dunkel, nacht }, r = 8, l = { 1.2, 1.9 }, v = { 1.2, 2.2 }, g = { 1.4, 2.6, 2 }, d = { 1, 0.15, 0.5, 1 }, glut = 0, dreh = 40, form = "Disc", mass = V(3, 0.1, 1), ort = V(0, 1.6, 1.3), z = -1.4, rang = 2 })
	-- violette Glut glimmt an den Rändern
	w.quelle({ b = "schein", f = { grell, vio, C(80, 20, 190) }, r = 26, l = { 0.5, 1 }, v = { 1.4, 3.4 }, g = { 0.5, 0.6, 0 }, gs = 0.4, d = { 0.7, 0.45, 1 }, h = 1.3, lang = { 0.2, 1.2, 2 }, streu = 12, form = "Disc", rand = true, mass = V(4.4, 0.1, 4.4), ort = V(0, 0.2, 0) })
	-- Schattenarme schlängeln sich empor
	for i = 1, 5 do
		w.band({ f = { vio, dunkel, nacht }, breit = 0.3, leben = 1.2, h = 1, glut = 0.1, kern = grell, w = { 0.3, 1, 0.8, 0 }, d = { 0.1, 0.1, 0.3, 1 }, rang = if i <= 2 then 2 else 3 }, function(t)
			local u = t * 0.3 + i / 5
			local k = u % 1
			return kreis(i * 1.26 + k * 3.4 + t * 0.4, 1.5 + 1.1 * sin(k * PI) + 0.14 * sin(t * 6 + i), 0.1 + 5.2 * k), floor(u), clamp((1 - k) * 6, 0, 1)
		end)
	end
	-- Augen, die im Rauch auftauchen und blinzeln
	for i = 1, 3 do
		local x0, y0 = ({ -1.9, 2.05, -0.1 })[i], ({ 3.9, 3.1, 5.75 })[i]
		local paar = {}
		for d = -1, 1, 2 do
			table.insert(paar, w.strahl({ b = "", f = { WEISS, grell, vio }, breit = { 0.04, 0.2 }, h = 2.6, von = V(x0 + d * 0.11, y0 - 0.05, 0.9), nach = V(x0 + d * 0.4, y0 + 0.1, 0.9), rang = 3 }))
		end
		w.immer(function(t)
			local da = clamp(sin(t * 0.7 + i * 2.1) * 3, 0, 1)
			local zu = if (t * 0.6 + i * 0.37) % 1 < 0.05 then 0 else 1
			for _, s in paar do w.stark(s, da * zu) end
		end)
	end
	glimmen(w, { grell, vio }, 18, 4.6, 4, 0.12, 4)
	w.umriss(vio, 0.2)
	local l = w.licht(vio, 10, 1.2)
	w.immer(function(t) w.leuchte(l, 0.8 + 0.2 * sin(t * 2.7)) end)
end
-- ---------- episch ----------
BAU["Plasmakugel"] = function(w: Bauer)
	local pink, blau = w.f[1], w.f[2]
	local MITTE, R = V(0, 3, 0), 3.1
	schein(w, { pink, C(120, 40, 220) }, 6.6, 0.24, MITTE)
	fleck(w, { pink, blau }, 6, 0.42)
	BODEN["Plasmakugel"](w)
	-- die gläserne Kugel: schimmernder Rand, feiner Lichtkreis
	local kugel = w.hub()
	w.dran(kugel, "k", V(R, R, R) * 2, CF(), misch(pink, blau, 0.45), FELD, 0.25)
	local rand = w.siegel({ breit = R * 2.1, f = pink, h = 1.7, schaut = 0.4, fein = 60, rang = 1, malen = function(st: Stift)
		st.reif(0.95, 0.012, misch(pink, WEISS, 0.5))
		st.bogen(0.95, 0.03, WEISS, pink, 0.4, 20)
		st.bogen(0.95, 0.03, WEISS, blau, 0.4, 200)
		st.bogen(0.88, 0.014, WEISS, blau, 0.18, 220)
	end })
	-- Plasmafäden tasten von innen über das Glas
	for i = 1, 9 do
		local f = if i % 3 == 0 then blau else misch(pink, C(170, 80, 255), zuf(i))
		local rang = if i <= 3 then 2 else 3
		local s1 = w.strahl({ b = "", f = { WEISS, f }, breit = { 0.3, 0.2 }, d = { 0.75, 0.55 }, h = 1.6, teile = 10, rang = rang })
		local s2 = w.strahl({ b = "", f = { f, f }, breit = { 0.2, 0.12 }, d = { 0.55, 0.5 }, h = 1.8, teile = 10, rang = rang })
		local k1 = w.strahl({ b = "", f = { WEISS }, breit = { 0.07, 0.05 }, h = 5, teile = 10, z = 0.05, rang = rang })
		local k2 = w.strahl({ b = "", f = { WEISS, misch(f, WEISS, 0.6) }, breit = { 0.05, 0.03 }, h = 5, teile = 10, z = 0.05, rang = rang })
		local punkt = w.punkt()
		w.quelle({ b = "schein", f = { WEISS, f }, r = 6, l = { 0.2, 0.3 }, g = { 0.9, 1.1 }, d = { 0.25, 0.4, 1 }, h = 1.6, an = punkt, fest = true, rang = rang })
		w.immer(function(t)
			local a = i * 2.4 + 0.9 * sin(t * 0.7 + i) + t * 0.3
			local hoch = 1.15 * sin(t * 0.6 + i * 1.7)
			local r = V(cos(a) * cos(hoch), sin(hoch), sin(a) * cos(hoch))
			local quer = r:Cross(V(0.3, 1, 0.2)).Unit
			local ziel, knick = MITTE + r * R * 0.97, MITTE + r * R * 0.5 + quer * 0.5 * sin(t * 5 + i * 2) + V(0, 0.4 * sin(t * 6.3 + i), 0)
			local start = MITTE + r * 0.8
			local w1, w2, w3 = r * 0.5 + quer * 0.9 * sin(t * 7 + i), r * 0.6 - quer * 0.7 * sin(t * 6 + i * 3), r * 0.5 + quer * 0.8 * cos(t * 8 + i)
			local k = 0.75 + 0.35 * sin(t * 17 + i * 5) * sin(t * 11 + i)
			for _, s in { s1, k1 } do
				w.zieh(s, start, knick, w1, w2)
				w.stark(s, k)
			end
			for _, s in { s2, k2 } do
				w.zieh(s, knick, ziel, w2, w3)
				w.stark(s, k)
			end
			w.setz(punkt, ziel)
		end)
	end
	w.quelle({ b = "schein", f = { WEISS, pink, blau }, r = 20, l = { 0.8, 1.6 }, v = { 0.2, 0.9 }, g = { 0, 0.13, 0 }, d = { 0 }, h = 3.4, streu = 180, form = "Sphere", mass = V(5.4, 5.4, 5.4), ort = MITTE, fest = true })
	w.umriss(pink, 0.4)
	local l = w.licht(pink, 11, 1.4)
	w.immer(function(t)
		w.stell(kugel, CF(MITTE) * W(0, t * 0.3, 0))
		w.leg(rand, CF(MITTE) * W(0, t * 0.7, 0))
		w.leuchte(l, 0.85 + 0.15 * sin(t * 9) * sin(t * 5.3))
	end)
end
-- Flügel aus Lichtfedern: ein Arm von der Schulter über das Gelenk zur Spitze, daran hängen die Federn
local function fluegel(w: Bauer, n: number, kern: { Color3 }, saum: { Color3 }, gross: number, tempo: number, h: number): (number) -> ()
	local federn = {}
	for seite = -1, 1, 2 do
		for i = 1, n do
			local u = (i - 1) / (n - 1) -- 0 = Flügelspitze, 1 = Schulter
			table.insert(federn, {
				seite = seite, u = u, i = i,
				breit = w.strahl({ b = "schein", f = saum, breit = { 0.62, 1.05 }, h = h, d = { 0.05 }, teile = 10, z = -0.4, rang = if i % 2 == 1 then 1 else 2 }),
				mitte = w.strahl({ b = "schein", f = kern, breit = { 0.24, 0.4 }, h = h * 0.9, teile = 10, z = -0.35, rang = 3 }),
				kiel = w.strahl({ b = "", f = kern, breit = { 0.03, 0.01 }, h = h * 1.5, d = { 0.3, 0.2, 1 }, teile = 10, z = -0.3, rang = 3 }),
			})
		end
	end
	return function(t: number)
		for _, x in federn do
			local u, seite = x.u, x.seite
			local schlag = sin(t * tempo - (1 - u) * 0.9) * 0.3 + 0.1
			-- Punkt am Flügelarm, dann um die Schulter gedreht
			local ax, ay = 0.35 + 2.1 * (1 - u) ^ 0.8, 0.95 * sin((1 - u) * 2.4)
			local wi = math.rad(68 - 132 * u ^ 0.85)
			local lang = gross * (0.62 + 0.52 * sin(PI * (0.22 + 0.6 * (1 - u))))
			local bx, by = ax + cos(wi) * lang, ay + sin(wi) * lang
			local function dreh(px: number, py: number, tiefe: number): Vector3
				local c, s = cos(schlag), sin(schlag)
				return V(seite * (px * c - py * s), 3.55 + px * s + py * c, 0.75 + tiefe + abs(px) * 0.16 * (1 + sin(t * tempo + 1)))
			end
			local von, nach = dreh(ax * 0.9, ay * 0.9, 0), dreh(bx, by, 0.35)
			local r0 = (dreh(ax + cos(wi + 0.5) * lang * 0.36, ay + sin(wi + 0.5) * lang * 0.36, 0) - von)
			local r1 = (nach - dreh(bx - cos(wi - 0.45) * lang * 0.34, by - sin(wi - 0.45) * lang * 0.34, 0.3))
			w.zieh(x.breit, von, nach, r0, r1)
			w.zieh(x.mitte, von, nach, r0, r1)
			w.zieh(x.kiel, von, nach, r0, r1)
		end
	end
end
BAU["Phönixglut"] = function(w: Bauer)
	local hell, orange, rot = C(255, 232, 160), w.f[1], w.f[3]
	schein(w, { orange, rot }, 6.6, 0.2, V(0, 3.4, 0))
	local schlagen = fluegel(w, 11, { WEISS, hell, w.f[2] }, { orange, orange, rot }, 2.9, 2.7, 1.2)
	fleck(w, { orange, rot }, 5.6, 0.4)
	BODEN["Phönixglut"](w)
	-- Schwanzfedern mit Augen
	local schweif = {}
	for i = -1, 1 do
		local x: any = { i = i, s = w.strahl({ b = "schein", f = { w.f[2], orange, rot }, breit = { 0.4, 0.8 }, h = 1.4, teile = 12, rang = 2 }), kiel = w.strahl({ b = "", f = { WEISS, hell }, breit = { 0.05, 0.02 }, h = 2.4, d = { 0.2, 0 }, teile = 12, rang = 3 }), p = w.punkt() }
		w.quelle({ b = "schein", f = { hell, orange }, r = 6, l = { 0.2, 0.3 }, g = { 0.62, 0.5 }, d = { 0.2, 0.3, 1 }, h = 1.7, an = x.p, fest = true, rang = 3 })
		table.insert(schweif, x)
	end
	-- Federkrone
	local krone = {}
	for i = -1, 1 do table.insert(krone, { i = i, s = w.strahl({ b = "schein", f = { hell, orange, rot }, breit = { 0.22, 0.4 }, h = 1.7, teile = 8, rang = 2 }) }) end
	-- feine Flammenzungen und Glut wehen aus den Flügeln
	w.quelle({ b = "schein", f = { w.f[2], orange, rot }, r = 24, l = { 0.4, 0.8 }, v = { 1.4, 3 }, g = { 0.34, 0.4, 0 }, gs = 0.4, d = { 0.6, 0.3, 1 }, h = 1.4, lang = { 0.4, 1.6 }, streu = 14, form = "Box", mass = V(6.6, 1.8, 0.3), ort = V(0, 4.2, 1.3), z = -0.6 })
	glimmen(w, { hell, orange, rot }, 18, 5.4, 4.4, 0.1, 3.4)
	w.umriss(orange, 0.35)
	local l = w.licht(orange, 11, 1.4, V(0, 3.6, 1.6))
	w.immer(function(t)
		schlagen(t)
		for _, x in schweif do
			local weh = sin(t * 2.1 + x.i * 0.9) * 0.35
			local von, ende = V(x.i * 0.15, 2.2, 0.7), V(x.i * 1.15 + weh, 0.75 + abs(x.i) * 0.45 + 0.2 * sin(t * 1.7 + x.i), 2.5)
			local r0, r1 = V(x.i * 0.3, -1.2, 1), V(x.i * 0.5 + weh, 0.5, 1)
			w.zieh(x.s, von, ende, r0, r1)
			w.zieh(x.kiel, von, ende, r0, r1)
			w.setz(x.p, ende)
		end
		for _, x in krone do w.zieh(x.s, V(x.i * 0.14, 4.7, 0.1), V(x.i * 0.62 + 0.08 * sin(t * 5 + x.i), 5.9 - abs(x.i) * 0.3, 0.7), V(x.i * 0.1, 0.6, -0.1), V(x.i * 0.3, 0.3, 0.6)) end
		w.leuchte(l, 0.85 + 0.15 * sin(t * 11) * sin(t * 6.1))
	end)
end
BAU["Sternenstaub"] = function(w: Bauer)
	local gold, vio = w.f[1], w.f[2]
	local nacht = C(80, 60, 210)
	schein(w, { vio, nacht }, 6.8, 0.28)
	fleck(w, { vio, nacht }, 6, 0.4)
	BODEN["Sternenstaub"](w)
	-- Sternennebel: weiche Wolken in zwei Farben
	w.quelle({ b = "rauch", f = { C(130, 100, 255), nacht }, r = 5, l = { 1.8, 2.8 }, v = { 0, 0.2 }, g = { 1.4, 2.6, 2.2 }, d = { 1, 0.74, 0.8, 1 }, dreh = 26, form = "Cylinder", mass = V(4.4, 3.4, 4.4), ort = V(0, 2.8, 0), rang = 2 })
	w.quelle({ b = "rauch", f = { C(255, 120, 200), C(130, 50, 170) }, r = 4, l = { 1.8, 2.8 }, v = { 0, 0.2 }, g = { 1.2, 2.2, 1.8 }, d = { 1, 0.78, 0.82, 1 }, dreh = 26, form = "Cylinder", mass = V(4.4, 3, 4.4), ort = V(0, 3.1, 0), rang = 3 })
	-- Sternschnuppen auf schrägen Bahnen
	local BAHN = { W(0.42, 0, 0.3), W(-0.5, 0, 0.42), W(0.2, 0, -0.62), W(-0.2, 0, -0.25) }
	for i, b in BAHN do
		w.band({ f = { gold, misch(gold, vio, 0.5), vio, nacht }, breit = 0.13, leben = 0.85, h = 1.2, kopf = 0.6, kern = C(255, 250, 226), rang = if i == 1 then 1 elseif i == 2 then 2 else 3 }, function(t)
			return V(0, 2.8, 0) + b * kreis(t * (1.9 + i * 0.3) * (if i % 2 == 0 then -1 else 1) + i * 2.1, 2.2 + 0.18 * i, 0)
		end)
	end
	-- eine kleine Galaxie dreht sich um die Hüfte
	local galaxie = w.siegel({ breit = 7.6, f = gold, h = 2, beide = true, rang = 2, malen = function(st: Stift)
		st.schein(0.75, vio, 0.72)
		for i = 1, 100 do
			local k = (i / 100) ^ 0.75
			local a = (i % 3) / 3 * ZWEI + k * 4.4 + (zuf(i, 1) - 0.5) * 0.6
			local r = 0.26 + 0.72 * k
			st.punkt(cos(a) * r, sin(a) * r, 0.01 + 0.02 * zuf(i, 2) ^ 2, if zuf(i, 3) < 0.45 then WEISS elseif zuf(i, 3) < 0.75 then gold else vio, 0.5 * k * zuf(i, 4))
		end
		for i = 0, 2 do st.bogen(0.62 + 0.13 * i, 0.012, WEISS, vio, 0.5, i * 120) end
	end })
	-- Sternbild hinter dem Rücken: Sterne, mit feinen Linien verbunden
	local bild = w.siegel({ breit = 7, f = WEISS, h = 1.8, schaut = 1.8, fein = 60, rang = 3, malen = function(st: Stift)
		local P = { { -0.72, 0.1 }, { -0.5, 0.48 }, { -0.16, 0.66 }, { 0.2, 0.86 }, { 0.5, 0.56 }, { 0.8, 0.3 }, { 0.62, -0.06 } }
		for i, p in P do
			local q = P[i + 1]
			if q then st.linie(p[1], p[2], q[1], q[2], 0.006, vio, 0.35) end
			st.schein(0.1, vio, 0.35, p[1], p[2])
			funkelstern(st, p[1], p[2], 0.09 + 0.06 * zuf(i), WEISS, if i % 2 == 0 then gold else vio)
		end
	end })
	glitzern(w, { WEISS, gold }, 14, 0.62, 2.8, 1)
	glitzern(w, { WEISS, vio }, 10, 0.45, 2.8, 3)
	w.quelle({ b = "schein", f = { WEISS, gold, vio }, r = 22, l = { 1.4, 2.6 }, v = { 0.1, 0.5 }, g = { 0, 0.09, 0.09, 0 }, d = { 0 }, h = 3.4, streu = 90, form = "Cylinder", mass = V(5.4, 5, 5.4), ort = V(0, 2.7, 0) })
	w.umriss(misch(vio, WEISS, 0.3), 0.45)
	local l = w.licht(vio, 10, 1.1)
	w.immer(function(t)
		w.leg(galaxie, CF(0, 2.2, 0) * W(math.rad(14), 0, math.rad(-9)) * W(0, t * 0.7, 0))
		w.leg(bild, CF(0, 2.9, 0) * W(0, 0.09 * sin(t * 0.5), 0))
		w.hell(bild, 0.75 + 0.3 * sin(t * 1.6))
		w.leuchte(l, 0.8 + 0.2 * sin(t * 1.9))
	end)
end
local KANA = { "ア", "イ", "ウ", "エ", "オ", "カ", "キ", "ク", "ケ", "コ", "サ", "シ", "ス", "セ", "ソ", "タ", "チ", "ツ", "テ", "ト", "ナ", "ニ", "ネ", "ノ", "ハ", "ヒ", "フ", "ホ", "0", "1", "0", "1" }
BAU["Matrixregen"] = function(w: Bauer)
	local hell, tief = w.f[1], w.f[2]
	local ZEILEN, GR = 8, 0.44
	schein(w, { hell, tief }, 6, 0.2)
	fleck(w, { hell, tief }, 6.4, 0.36)
	BODEN["Matrixregen"](w)
	-- fallende Schriftspalten: unten gleißend, nach oben verlöschend
	for i = 1, 15 do
		local m = w.zeichen({ z = "0", g = GR, hoch = GR * ZEILEN, f = hell, h = 2, verlauf = true, rang = if i <= 3 then 1 elseif i <= 8 then 2 else 3 })
		if not m then break end
		local l = {}
		for z = 1, ZEILEN do l[z] = KANA[math.random(#KANA)] end
		local ab, tempo, r, a, neu, war = zuf(i, 1), 0.3 + 0.2 * zuf(i, 2), 2.1 + 0.85 * zuf(i, 3), i / 15 * ZWEI + 0.2 * zuf(i, 4), 0, 0
		w.immer(function(t)
			local k = (t * tempo + ab) % 1
			if t >= neu or k < war then
				neu = t + 0.07 + 0.06 * zuf(i, 5)
				l[math.random(#l)] = KANA[math.random(#KANA)]
				l[#l] = KANA[math.random(#KANA)]
			end
			war = k
			w.zeig(m, kreis(a, r, 6.6 - 4.9 * k), max(0, 1 - k * 7) + max(0, k * 7 - 6), nil, nil, table.concat(l, "\n", 1, ZEILEN - 1) .. '\n<font color="rgb(236,255,240)">' .. l[ZEILEN] .. "</font>")
		end)
	end
	-- ein Rahmen tastet den Körper von oben nach unten ab
	local rahmen = w.siegel({ breit = 4.4, f = hell, h = 2, beide = true, rang = 2, malen = function(st: Stift)
		for i = 0, 3 do
			local a = i * PI / 2
			local x, y = cos(a), sin(a)
			for d = -1, 1, 2 do st.linie(x * 0.9 - y * d * 0.9, y * 0.9 + x * d * 0.9, x * 0.9 - y * d * 0.5, y * 0.9 + x * d * 0.5, 0.03, WEISS) end
			st.linie(x * 0.9 - y * 0.5, y * 0.9 + x * 0.5, x * 0.9 + y * 0.5, y * 0.9 - x * 0.5, 0.01)
		end
	end })
	w.quelle({ b = "quadrat", f = { WEISS, hell, tief }, r = 26, l = { 0.8, 1.8 }, v = { 0.6, 2.2 }, g = { 0.1, 0.1, 0.04 }, gs = 0.5, d = { 0, 0.1, 1 }, h = 2.2, form = "Disc", mass = V(5.6, 0.1, 5.6), ort = V(0, 0.2, 0) })
	w.quelle({ b = "welle", f = { WEISS, hell }, r = 7, l = { 0.4, 0.6 }, g = { 0.1, 1.1 }, d = { 0.1, 0.4, 1 }, h = 1.8, flach = true, form = "Disc", rand = true, mass = V(5, 0.1, 5), ort = V(0, 0.12, 0), rang = 3 })
	w.umriss(hell, 0.4)
	local l = w.licht(hell, 10, 1)
	w.immer(function(t)
		local u = t / 2.6 % 1
		w.leg(rahmen, CF(0, 0.2 + 5 * (0.5 + 0.5 * cos(u * ZWEI)), 0) * W(0, t * 0.5, 0))
		w.leuchte(l, 0.8 + 0.2 * sin(t * 13))
	end)
end
BAU["Runenkreis"] = function(w: Bauer)
	local f, tief = w.f[1], w.f[2]
	local hell = misch(f, WEISS, 0.35)
	schein(w, { f, tief }, 6.6, 0.26)
	fleck(w, { f, tief }, 7.4, 0.4)
	BODEN["Runenkreis"](w)
	-- zwei Ringe fahren nacheinander am Körper hoch
	local heber = {}
	for i = 0, 1 do
		table.insert(heber, { i = i, k = w.siegel({ breit = 4.6, f = hell, h = 2.4, beide = true, rang = if i == 0 then 2 else 3, malen = function(st: Stift)
			st.reif(0.96, 0.024)
			st.reif(0.84, 0.01)
			for k = 1, 24 do
				local a = k / 24 * ZWEI
				st.linie(cos(a) * 0.86, sin(a) * 0.86, cos(a) * 0.94, sin(a) * 0.94, 0.012)
			end
			for k = 0, 2 do st.bogen(0.96, 0.05, WEISS, f, 0.2, k * 120) end
		end }) })
	end
	local licht = saeulen(w, 12, 3.3, { misch(f, WEISS, 0.2), f, tief }, 0.55, 1.3, 2)
	-- Runen schweben im Kreis um den Körper
	local runen = {}
	for i = 1, 8 do
		table.insert(runen, { i = i, zeig = figur(w, 0.95, hell, 2.1, if i % 2 == 0 then 2 else 3, function(st: Stift)
			if not st.grob then st.schein(1, f, 0.55) end
			glyphe(st, i, 0, 0, 0.92, 0, misch(hell, WEISS, 0.35), misch(tief, f, 0.35))
		end) })
	end
	w.quelle({ b = "schein", f = { WEISS, f, tief }, r = 20, l = { 1, 2.2 }, v = { 0.6, 2 }, g = { 0.13, 0.1, 0 }, gs = 0.5, d = { 1, 0, 0.1, 1 }, h = 3.6, auf = 0.5, form = "Disc", rand = true, mass = V(6.4, 0.1, 6.4), ort = V(0, 0.2, 0) })
	w.umriss(f, 0.4)
	local l = w.licht(f, 11, 1.3, V(0, 1, 0))
	w.immer(function(t)
		local puls = 0.85 + 0.2 * sin(t * 2.4)
		for _, x in heber do
			local u = (t / 3.6 + x.i * 0.5) % 1
			w.leg(x.k, CF(0, 0.2 + 5.4 * weich(u), 0) * W(0, t * 1.4 * (1 - 2 * x.i), 0))
			w.hell(x.k, sin(PI * u) ^ 0.7)
		end
		licht(function(a) return 1.6 + 1.2 * sin(a * 2 + t * 2.2) + 0.5 * sin(t * 3.1 + a * 5) end)
		for _, x in runen do
			x.zeig(kreis(x.i / 8 * ZWEI - t * 0.55, 2.55, 2.9 + 0.35 * sin(t * 1.4 + x.i * 1.7)), 0.4 * (0.5 + 0.5 * sin(t * 3 + x.i * 2.1)), 6 * sin(t * 1.1 + x.i), 0.45 * sin(t * 0.9 + x.i * 1.3))
		end
		w.leuchte(l, puls)
	end)
end
BAU["Geisterschar"] = function(w: Bauer)
	local tuerkis, hell = w.f[1], w.f[2]
	local tief, dunkel = C(20, 120, 130), C(10, 44, 58)
	schein(w, { tuerkis, tief }, 6.4, 0.24)
	fleck(w, { tuerkis, tief }, 6.4, 0.42)
	BODEN["Geisterschar"](w)
	-- drei Geister, aus Licht gezeichnet: Mützchen, Arme, große Augen; unten lösen sie sich auf
	for i = 1, 3 do
		local g = w.siegel({ breit = 2.3, f = hell, h = 1.35, schaut = 0, fein = 90, rang = if i <= 2 then 1 else 2, malen = function(st: Stift)
			st.schein(1, tuerkis, 0.5)
			for d = -1, 1 do st.kapsel(d * 0.23, -0.34 - 0.08 * (1 - abs(d)), 0.26, 0.74, d * -9, tuerkis, 0.35, 1) end -- wehender Saum
			st.kapsel(0, 0.02, 0.76, 1.12, 0, tuerkis, 0.05, 1)
			st.kapsel(0, 0.06, 0.66, 1, 0, hell, 0.02, 0.9)
			for d = -1, 1, 2 do
				st.kapsel(d * 0.43, 0, 0.17, 0.4, d * -48, hell, 0.5, 0.1)
				st.kapsel(d * 0.15, 0.24, 0.15, 0.24, 0, dunkel, 0, 0)
				st.punkt(d * 0.15 + 0.03, 0.3, 0.034, WEISS)
				st.punkt(d * 0.26, 0.1, 0.055, C(255, 140, 190), 0.45)
			end
			if i == 1 then st.kapsel(0, 0.05, 0.12, 0.15, 0, dunkel, 0, 0) elseif i == 2 then st.kapsel(0, 0.08, 0.16, 0.05, 0, dunkel, 0, 0) else st.kapsel(0, 0.06, 0.09, 0.09, 0, dunkel, 0, 0) end
		end })
		local function bahn(t: number): Vector3
			local a = t * 0.9 + i / 3 * ZWEI
			return kreis(a, 2.45 + 0.25 * sin(t * 0.7 + i * 2), 3.3 + 0.9 * sin(t * 1.2 + i * 2.1))
		end
		w.band({ f = { hell, tuerkis, tief }, breit = 0.62, leben = 0.9, h = 0.9, w = { 0.9, 0.6, 0 }, d = { 0.55, 0.6, 1 }, rang = 2 }, function(t) return bahn(t) + V(0, -0.25, 0) end)
		w.immer(function(t)
			w.leg(g, CF(bahn(t)) * W(0, 0.26 * sin(t * 1.9 + i), 0))
			w.hell(g, 0.85 + 0.2 * sin(t * 2.3 + i * 2))
		end)
	end
	-- Irrlichter: kleine kalte Flammen
	for i = 1, 6 do
		local p = w.punkt()
		w.quelle({ b = "schein", f = { WEISS, tuerkis, tief }, r = 6, l = { 0.45, 0.7 }, v = { 0.9, 1.6 }, g = { 0.5, 0.36, 0 }, d = { 0.3, 0.3, 1 }, h = 1.6, lang = { 0.2, 1.4 }, streu = 5, an = p, rang = if i <= 3 then 2 else 3 })
		w.immer(function(t) w.setz(p, kreis(i * 1.05 - t * 0.6, 2.1 + 0.6 * sin(t * 0.8 + i * 2), 0.7 + 0.5 * sin(t * 1.4 + i * 1.3))) end)
	end
	nebel(w, { hell, tuerkis, tief }, 6.8, 0.45)
	glimmen(w, { WEISS, tuerkis }, 14, 5, 2.4, 0.11, 3)
	w.umriss(tuerkis, 0.45)
	local l = w.licht(tuerkis, 10, 1)
	w.immer(function(t) w.leuchte(l, 0.8 + 0.2 * sin(t * 1.7)) end)
end
-- ---------- legendär ----------
BAU["Supernova"] = function(w: Bauer)
	local gold, rot, hell = w.f[1], w.f[2], w.f[3]
	local MITTE, TAKT = V(0, 3.1, 0), 5
	schein(w, { gold, rot }, 8, 0.28, MITTE)
	-- die Sonne hinter dem Körper: scharfe Scheibe im Strahlenkranz
	local sonne = w.siegel({ breit = 7, f = gold, h = 1.6, schaut = 2, fein = 64, rang = 1, malen = function(st: Stift)
		st.schein(1, rot, 0.45)
		st.punkt(0, 0, 0.52, rot, 0.1)
		st.punkt(0, 0, 0.49, misch(rot, gold, 0.5), 0.1)
		st.punkt(0, 0, 0.44, gold, 0.15)
		st.punkt(0, 0, 0.36, misch(gold, hell, 0.6), 0.25)
		for i = 1, 22 do -- Flecken und Fackeln auf der Scheibe
			local a, r = zuf(i, 1) * ZWEI, 0.08 + 0.38 * math.sqrt(zuf(i, 2))
			st.kapsel(cos(a) * r, sin(a) * r, 0.018 + 0.02 * zuf(i, 3), 0.07 + 0.1 * zuf(i, 4), 180 - math.deg(a), if i % 2 == 0 then rot else hell, 0.35, 0.75)
		end
		st.reif(0.52, 0.014, hell)
		st.reif(0.57, 0.006, gold, 0.25)
	end })
	local kraenze = {}
	for k = 1, 2 do
		table.insert(kraenze, w.siegel({ breit = if k == 1 then 7.8 else 9.6, f = gold, h = 1.5, schaut = 2 + k * 0.08, fein = 40, rang = k, malen = function(st: Stift)
			for i = 1, 22 do
				local a = i / 22 * ZWEI
				local lang = if k == 1 then (if i % 2 == 0 then 0.36 else 0.2) else (if i % 3 == 0 then 0.46 else 0.24)
				local r = (if k == 1 then 0.53 else 0.43) + lang / 2
				st.kapsel(cos(a) * r, sin(a) * r, if k == 1 then 0.045 else 0.02, lang, 90 - math.deg(a), if i % 2 == 0 then hell else gold, 1, 0.15)
			end
		end }))
	end
	fleck(w, { gold, rot }, 7, 0.5)
	BODEN["Supernova"](w)
	-- Protuberanzen: Glutbögen und drei Feuerplaneten auf schrägen Bahnen
	local BAHN = { W(0.5, 0, 0.35), W(-0.35, 0, -0.5), W(0.15, 0, -0.2) }
	for i, b in BAHN do
		w.band({ f = { hell, gold, rot }, breit = 0.15, leben = 0.7, h = 1.3, kopf = 0.7, kern = C(255, 250, 230), rang = if i == 1 then 2 else 3 }, function(t)
			return MITTE + b * kreis(t * (2.3 + i * 0.35) + i * 2.1, 2.3 + i * 0.25, 0)
		end)
	end
	-- alle paar Sekunden stürzt das Licht hinein, dann explodiert sie
	local sog = w.quelle({ b = "schein", f = { rot, gold, hell }, r = 80, l = { 0.45, 0.7 }, v = { 5, 7 }, g = { 0, 0.17, 0.08 }, d = { 0.4, 0 }, h = 3.4, lang = { 2.4 }, form = "Sphere", rand = true, ein = true, mass = V(9, 8.4, 9), ort = MITTE, fest = true })
	local knall = w.quelle({ b = "schein", f = { WEISS, gold, rot }, r = 0, l = { 0.45 }, g = { 2, 9, 10 }, d = { 0.1, 0.4, 1 }, h = 1.7, ort = MITTE, fest = true, rang = 2 })
	local stern = w.quelle({ b = "funke", f = { WEISS, hell }, r = 0, l = { 0.35 }, g = { 3, 11, 0 }, d = { 0, 0.1, 1 }, h = 2.4, ort = MITTE, fest = true, rang = 2 })
	local schock = w.quelle({ b = "reif", f = { WEISS, gold, rot }, r = 0, l = { 0.8 }, g = { 1, 15 }, d = { 0, 0.2, 1 }, h = 3, ort = MITTE, fest = true, rang = 2 })
	local schock2 = w.quelle({ b = "welle", f = { WEISS, gold, rot }, r = 0, l = { 0.9 }, g = { 1, 17 }, d = { 0, 0.3, 1 }, h = 2.2, flach = true, ort = V(0, 0.14, 0), fest = true, rang = 2 })
	local splitter = w.quelle({ b = "schein", f = { WEISS, gold, rot }, r = 0, l = { 0.5, 1.1 }, v = { 9, 18 }, g = { 0.26, 0.18, 0 }, d = { 0, 0, 1 }, h = 4, lang = { 3, 1 }, bremse = 1.8, form = "Sphere", rand = true, mass = V(1.4, 1.4, 1.4), ort = MITTE, rang = 2 })
	glimmen(w, { hell, gold, rot }, 18, 5.4, 4, 0.12, 3.6)
	w.umriss(gold, 0.3)
	local l = w.licht(gold, 13, 1.8)
	local war = 1
	w.immer(function(t)
		local k = t / TAKT % 1
		if k < war then
			for _, x in { { knall, 1 }, { stern, 2 }, { schock, 1 }, { schock2, 1 }, { splitter, 46 } } do w.stoss(x[1], x[2] :: any) end
		end
		war = k
		local zug, nach = weich((k - 0.66) / 0.32), max(0, 1 - k * 6)
		w.menge(sog, if k > 0.62 and k < 0.97 then 1 else 0)
		w.leg(sonne, CF(MITTE) * W(0, t * 0.12, 0))
		w.hell(sonne, 0.9 + 0.5 * zug + 0.8 * nach + 0.06 * sin(t * 7))
		w.leg(kraenze[1], CF(MITTE) * W(0, t * 0.25, 0))
		w.leg(kraenze[2], CF(MITTE) * W(0, -t * 0.16, 0))
		w.hell(kraenze[1], 0.85 + 0.15 * sin(t * 3) - 0.6 * zug + nach)
		w.hell(kraenze[2], 0.8 + 0.2 * sin(t * 2.1 + 1) - 0.7 * zug + nach)
		w.leuchte(l, 0.7 + 0.5 * zug + 1.6 * nach)
	end)
end
BAU["Drachenfeuer"] = function(w: Bauer)
	local rot, gold, blut = w.f[1], w.f[2], w.f[3]
	local hell = C(255, 236, 180)
	schein(w, { rot, blut }, 6.8, 0.28)
	fleck(w, { rot, blut }, 6.8, 0.5)
	BODEN["Drachenfeuer"](w)
	-- zwei Drachen aus Feuer: der Leib folgt dem Kopf in Schlangenlinien um den Körper
	for i = 0, 1 do
		local rang = i + 1
		local function bahn(t: number): Vector3
			local a = t * 1.75 + i * PI
			return kreis(a, 2.5 + 0.16 * sin(t * 5.6 + i), 2.9 + 1.5 * sin(t * 0.75 + i * PI) + 0.26 * sin(t * 5.6 + i * 2 + 1.5))
		end
		-- Leib: außen dunkelrot, zur Mitte hin immer heller
		local FORM = { 0.7, 1, 0.95, 0.75, 0.45, 0.05 }
		w.band({ f = { blut, blut, SCHWARZ }, breit = 0.66, leben = 1.7, h = 1, glut = 0.2, w = FORM, d = { 0.15, 0.15, 0.3, 1 }, rang = 3 }, bahn)
		w.band({ f = { rot, rot, blut }, breit = 0.5, leben = 1.65, h = 1.1, glut = 0.5, w = FORM, d = { 0, 0, 0.15, 0.9 }, rang = rang }, bahn)
		w.band({ f = { gold, gold, rot }, breit = 0.24, leben = 1.5, h = 1.1, glut = 0.7, kern = hell, w = FORM, d = { 0, 0.1, 0.3, 1 }, rang = 2 }, bahn)
		-- Rückenkamm: Zacken, die mit dem Leib wandern
		local kamm = {}
		for j = 1, 8 do table.insert(kamm, { j = j, s = w.strahl({ b = "", f = { rot, gold, hell }, breit = { 0.26 - 0.012 * j, 0 }, h = 1.2, d = { 0.05 }, glut = 0.5, rang = 3 }) }) end
		-- der Kopf: gezeichnet, schaut immer in Flugrichtung
		local kopf = w.siegel({ breit = 2.7, f = rot, h = 1.3, schaut = -0.35, fein = 90, spiegel = true, rang = rang, malen = function(st: Stift)
			local k = st.blick
			local dunkel, orange = C(150, 24, 12), C(255, 128, 40)
			local function balken(x: number, y: number, b: number, l: number, grad: number, f: Color3, spitze: number, wurzel: number) st.kapsel(x * k, y, b, l, (90 - grad) * k, f, spitze, wurzel) end
			-- Reißzahn: auf (1) oder ab (-1), leicht nach hinten gebogen, mit Schattenseite
			local function zahn(auf: number, x: number, y: number, gr: number)
				local b, l = gr * 0.36, gr * 0.62 * auf
				local px, py = (x - 0.3 * gr) * k, y + l
				st.dreieck((x - b) * k, y - l * 0.7, x * k, y - l * 0.7, px, py, C(255, 252, 238))
				st.dreieck(x * k, y - l * 0.7, (x + b) * k, y - l * 0.7, px, py, C(214, 196, 168))
			end
			st.schein(0.95, rot, 0.45)
			-- Mähne aus Flammen, nach hinten auslaufend
			for j = 0, 8 do
				local grad = 118 + j * 16
				local lang = 0.5 + 0.22 * zuf(j, 3)
				local a = math.rad(grad)
				balken(-0.3 + cos(a) * lang * 0.5, 0.02 + sin(a) * lang * 0.5, 0.2, lang, grad, if j % 2 == 0 then rot else orange, 1, 0)
				balken(-0.3 + cos(a) * lang * 0.36, 0.02 + sin(a) * lang * 0.36, 0.08, lang * 0.7, grad, gold, 1, 0)
			end
			-- Hörner in drei Bögen
			for h = 0, 1 do
				local x, y, grad = -0.16 - h * 0.13, 0.26 - h * 0.04, 112 + h * 8
				for j = 1, 4 do
					local a, l = math.rad(grad), 0.24
					balken(x + cos(a) * l / 2, y + sin(a) * l / 2, 0.13 - j * 0.026, l + 0.06, grad, if j < 3 then gold else hell, 0, 0)
					x, y, grad = x + cos(a) * l, y + sin(a) * l, grad + 17
				end
			end
			-- Unterkiefer, glühender Rachen, Schädel, Schnauze
			balken(0.24, -0.27, 0.17, 0.78, -24, dunkel, 0, 0)
			balken(0.25, -0.25, 0.09, 0.66, -24, rot, 0, 0)
			st.schein(0.42, gold, 0.1, 0.36 * k, -0.1)
			for j = 0, 2 do zahn(1, 0.28 + j * 0.13, -0.19 - j * 0.055, 0.13) end
			balken(-0.1, 0.04, 0.5, 0.78, 6, dunkel, 0, 0)
			balken(-0.1, 0.06, 0.4, 0.68, 6, rot, 0, 0)
			balken(0.36, 0.1, 0.27, 0.82, -4, dunkel, 0, 0)
			balken(0.36, 0.12, 0.19, 0.74, -4, rot, 0, 0)
			balken(0.36, 0.17, 0.07, 0.62, -4, orange, 0.1, 0.1)
			st.punkt(0.68 * k, 0.16, 0.11, rot)
			st.punkt(0.72 * k, 0.17, 0.035, C(60, 6, 4))
			for j = 0, 3 do zahn(-1, 0.3 + j * 0.125, -0.02 - j * 0.008, if j == 3 then 0.17 else 0.12) end
			-- Schuppen, Wange, Braue, Auge
			for j = 1, 6 do st.reif(0.05, 0.012, orange, 0.25, (-0.34 + 0.085 * j) * k, -0.02 - 0.05 * (j % 2)) end
			balken(-0.12, -0.13, 0.08, 0.36, -10, gold, 0.6, 0.1)
			st.schein(0.2, C(120, 255, 220), 0.25, 0.1 * k, 0.17)
			balken(0.1, 0.16, 0.1, 0.24, -12, C(190, 255, 236), 0, 0)
			balken(0.12, 0.16, 0.035, 0.11, 78, C(20, 30, 20), 0, 0)
			balken(0.08, 0.255, 0.075, 0.42, -18, gold, 0.2, 0)
			-- Bart
			for j = 0, 2 do balken(0.12 - j * 0.12, -0.44, 0.06, 0.4, 250 - j * 12, gold, 1, 0) end
		end })
		local baerte = {}
		for d = -1, 1, 2 do table.insert(baerte, { d = d, s = w.strahl({ b = "", f = { hell, gold, rot }, breit = { 0.05, 0 }, h = 1.4, teile = 12, z = 0.6, rang = 3 }) }) end
		local mund, schwanz = w.punkt(), w.punkt()
		-- Feueratem in Stößen, Glut am Schwanz
		local atem = w.quelle({ b = "schein", f = { hell, gold, rot, blut }, r = 54, l = { 0.3, 0.55 }, v = { 0.4, 1.8 }, g = { 0.2, 0.5, 0.8, 0 }, d = { 0.3, 0.3, 0.6, 1 }, h = 1.2, streu = 180, auf = 3, an = mund, rang = 3 })
		w.quelle({ b = "schein", f = { gold, rot, blut }, r = 16, l = { 0.35, 0.7 }, v = { 0.6, 1.8 }, g = { 0.4, 0.34, 0 }, d = { 0.4, 0.3, 1 }, h = 1.2, lang = { 0.2, 1.4 }, streu = 26, an = schwanz, rang = 3 })
		w.immer(function(t)
			local p = bahn(t)
			local vor = (bahn(t + 0.03) - p).Unit
			local seit = vor:Cross(V(0, 1, 0)).Unit
			w.leg(kopf, CF(p + vor * 0.3), vor)
			for _, x in kamm do
				local q = bahn(t - 0.14 - x.j * 0.1)
				local r = (bahn(t - 0.11 - x.j * 0.1) - q).Unit
				local hoch = r:Cross(V(0, 1, 0)).Unit:Cross(r).Unit
				local gr = 1 - x.j * 0.07
				w.zieh(x.s, q + hoch * 0.16 * gr, q - r * 0.2 + hoch * (0.2 + 0.36 * gr))
			end
			for _, x in baerte do
				local da = p + vor * 0.95
				w.zieh(x.s, da, da - vor * 0.9 + seit * x.d * (0.6 + 0.2 * sin(t * 4 + x.d)) - V(0, 0.3 + 0.25 * sin(t * 3.4 + i), 0), vor * 0.5 + seit * x.d * 0.4, -vor * 0.6 - V(0, 0.2, 0))
			end
			w.setz(mund, p + vor * 1.35 - V(0, 0.1, 0))
			w.setz(schwanz, bahn(t - 1.5))
			w.menge(atem, if sin(t * 2.4 + i * 2.4) > 0.45 then 1 else 0)
		end)
	end
	flammen(w, { hell, gold, rot }, 5.8, 1.6, 0.55)
	glimmen(w, { hell, gold, rot }, 20, 5.4, 5, 0.12, 4)
	w.umriss(rot, 0.3)
	local l = w.licht(rot, 12, 1.6)
	w.immer(function(t)
		w.leuchte(l, 0.85 + 0.15 * sin(t * 12) * sin(t * 7))
	end)
end
BAU["Schwarzes Loch"] = function(w: Bauer)
	local vio, heiss = w.f[1], w.f[3]
	local hell, tief = C(255, 240, 216), C(70, 24, 180)
	local MITTE = V(0, 3.1, 0)
	-- gestochen scharf gezeichnet: Schatten, Photonenring und das gebogene Licht der Scheibe dahinter
	local loch = w.siegel({ breit = 7.4, f = vio, h = 1.6, schaut = 2.2, fein = 70, rang = 1, malen = function(st: Stift)
		st.schein(1, tief, 0.35)
		for i = 0, 13 do -- feine Rillen, von weiß über orange nach violett
			local k = i / 13
			st.reif(0.56 + 0.32 * k, 0.012 + 0.006 * zuf(i, 1), if k < 0.35 then misch(hell, heiss, k / 0.35) else misch(heiss, vio, (k - 0.35) / 0.65), 0.1 + 0.62 * k + 0.16 * zuf(i, 2))
		end
		st.punkt(0, 0, 0.53, SCHWARZ, 0)
		st.reif(0.53, 0.02, WEISS)
		st.reif(0.5, 0.005, heiss, 0.2)
	end })
	-- zwei Lagen scharfer Lichtbögen rasen gegeneinander um den Schatten
	local boegen = {}
	for k = 1, 2 do
		table.insert(boegen, w.siegel({ breit = 7.4 + k * 0.5, f = heiss, h = 2, schaut = 2.2 - k * 0.05, fein = 70, rang = 1 + k, malen = function(st: Stift)
			for i = 1, 7 do
				local r = (0.55 + 0.4 * zuf(i, 10 + k)) * 7.4 / (7.4 + k * 0.5)
				st.bogen(r, 0.008 + 0.014 * zuf(i, 20 + k), if r < 0.62 then WEISS else hell, if r < 0.7 then heiss else vio, 0.18 + 0.4 * zuf(i, 30 + k), 360 * zuf(i, 40 + k))
			end
			for i = 1, 6 do -- Sterne, deren Licht zu kleinen Sicheln verbogen wird
				local a, r = zuf(i, 50 + k) * ZWEI, 0.86 + 0.12 * zuf(i, 60 + k)
				st.kapsel(cos(a) * r, sin(a) * r, 0.007, 0.05 + 0.06 * zuf(i, 70 + k), 180 - math.deg(a), hell, 0.25, 0.25)
			end
		end }))
	end
	-- die Scheibe selbst zieht vor dem Körper vorbei
	local kipp = CF(0, 2.7, 0) * W(math.rad(13), 0, math.rad(11))
	local scheiben = {}
	for k = 1, 2 do
		table.insert(scheiben, w.siegel({ breit = 8.8, f = heiss, h = 1.7, beide = true, fein = 60, rang = 2, malen = function(st: Stift)
			if k == 1 then
				for i = 0, 11 do
					local u = i / 11
					st.reif(0.5 + 0.44 * u, 0.01 + 0.012 * zuf(i, 3), if u < 0.3 then misch(hell, heiss, u / 0.3) else misch(heiss, vio, (u - 0.3) / 0.7), 0.25 + 0.55 * u)
				end
			else
				for i = 1, 9 do
					local r = 0.48 + 0.46 * zuf(i, 4)
					st.bogen(r, 0.012 + 0.022 * zuf(i, 5), WEISS, if r < 0.7 then heiss else vio, 0.2 + 0.35 * zuf(i, 6), 360 * zuf(i, 7))
				end
			end
		end }))
	end
	-- heiße Klumpen stürzen in Spiralen hinein
	for i = 1, 5 do
		w.band({ f = if i % 2 == 0 then { hell, vio, tief } else { hell, heiss, vio }, breit = 0.09, leben = 0.6, h = 1.8, kopf = 0.4, kern = WEISS, d = { 0, 0.3, 1 }, rang = if i <= 2 then 2 else 3 }, function(t)
			local u = t * 0.22 + i / 5
			local k = u % 1
			return kipp * kreis(-(t * 2.2) - 4.2 * k * k - i * 1.26, 4.1 - 2 * k, 0), floor(u), min(1, 8 * k, 8 * (1 - k))
		end)
	end
	-- Lichtnadeln von allen Seiten
	w.quelle({ b = "schein", f = { vio, heiss, WEISS }, r = 40, l = { 0.6, 1 }, v = { 2.8, 4 }, g = { 0, 0.1, 0.03 }, gs = 0.4, d = { 0.6, 0, 0 }, h = 4, lang = { 3, 5 }, form = "Sphere", rand = true, ein = true, mass = V(8.4, 7.6, 8.4), ort = MITTE, fest = true })
	fleck(w, { vio, tief }, 7, 0.34)
	BODEN["Schwarzes Loch"](w)
	w.umriss(vio, 0.25)
	local l = w.licht(vio, 11, 1.4)
	w.immer(function(t)
		w.leg(loch, CF(MITTE))
		w.hell(loch, 0.95 + 0.08 * sin(t * 2.3))
		for k, b in boegen do w.leg(b, CF(MITTE) * W(0, t * (if k == 1 then -1.5 else -0.8), 0)) end
		w.leg(scheiben[1], kipp)
		w.leg(scheiben[2], kipp * W(0, t * 1.9, 0))
		w.leuchte(l, 0.8 + 0.2 * sin(t * 2.3))
	end)
end
BAU["Regenbogen-Prisma"] = function(w: Bauer)
	local F = w.f
	schein(w, { F[5], F[4] }, 6.6, 0.2)
	fleck(w, { F[4], F[5] }, 6.6, 0.3)
	BODEN["Regenbogen-Prisma"](w)
	-- zwei Regenbögen fliegen um den Körper: fünf Farben Kante an Kante
	for s = 0, 1 do
		for i, f in F do
			w.band({ f = { misch(f, WEISS, 0.3), f, f }, breit = 0.15, leben = 1.05, h = 1.1, glut = 0.5, w = { 1 }, d = { 0.9, 0, 0, 0.3, 1 }, rang = if s == 0 then (if i <= 3 then 1 else 2) else 3 }, function(t)
				return kreis(t * 2.2 + s * PI, 2.35 + 0.12 * sin(t * 1.1), 2.9 + 1.5 * sin(t * 0.8 + s * PI) + (3 - i) * 0.145)
			end)
		end
	end
	-- ein Prisma schwebt über dem Kopf: weißes Licht fällt hinein, fünf Farben kommen heraus und wandern im Kreis
	local OBEN = V(0, 6.1, 0)
	local kanten = {}
	for i = 1, 9 do table.insert(kanten, w.strahl({ b = "", f = { WEISS, C(210, 240, 255) }, breit = { 0.045 }, h = 2.4, d = { 0.05 }, z = 0.1, rang = 2 })) end
	local rein = w.strahl({ b = "schein", f = { WEISS }, breit = { 0.5 }, h = 1.6, rang = 2 })
	local rein2 = w.strahl({ b = "", f = { WEISS }, breit = { 0.02, 0.07 }, d = { 1, 0 }, h = 3.4, rang = 3 })
	local raus = {}
	for i, f in F do
		table.insert(raus, { i = i, breit = w.strahl({ b = "", f = { misch(f, WEISS, 0.4), f }, breit = { 0.04, 0.62 }, d = { 0.1, 0.45, 0.8 }, h = 1.3, glut = 0.7, rang = 2 }), fleck = w.punkt() })
		w.quelle({ b = "schein", f = { f }, r = 6, l = { 0.3 }, g = { 1.2 }, d = { 0.4, 0.4, 1 }, h = 1.5, flach = true, fest = true, an = raus[i].fleck, rang = 3 })
	end
	w.quelle({ b = "funke", f = { WEISS }, r = 5, l = { 0.2, 0.4 }, g = { 0.3, 1.5, 0 }, d = { 0.1, 0.2, 1 }, h = 2, dreh = 40, ort = OBEN, fest = true, rang = 2 })
	glitzern(w, { F[1], F[2], F[3], F[4], F[5] }, 16, 0.6, 2.4)
	local umriss = w.umriss(F[1], 0.2)
	local l = w.licht(WEISS, 10, 0.8)
	w.immer(function(t)
		-- Ecken des Prismas: zwei Dreiecke
		local lage = CF(OBEN + V(0, 0.12 * sin(t * 1.7), 0)) * W(0.3 * sin(t * 0.9), t * 0.9, 0.12)
		local e = {}
		for k = 0, 1 do
			for j = 0, 2 do table.insert(e, lage * V(sin(j / 3 * ZWEI) * 0.62, cos(j / 3 * ZWEI) * 0.62 - 0.05, (k - 0.5) * 1.1)) end
		end
		for j = 1, 3 do
			w.zieh(kanten[j], e[j], e[j % 3 + 1])
			w.zieh(kanten[j + 3], e[j + 3], e[j % 3 + 4])
			w.zieh(kanten[j + 6], e[j], e[j + 3])
		end
		w.zieh(rein, OBEN + V(0, 3, 0), OBEN)
		w.zieh(rein2, OBEN + V(0, 3, 0), OBEN)
		for _, x in raus do
			local ziel = kreis(t * 0.8 + x.i * 0.24, 3, 0.12)
			w.zieh(x.breit, OBEN, ziel)
			w.setz(x.fleck, ziel)
		end
		local farbe = Color3.fromHSV(t * 0.14 % 1, 0.6, 1)
		w.faerbe(umriss, farbe)
		if l and l.l then l.l.Color = farbe end
	end)
end
BAU["Donnergott"] = function(w: Bauer)
	local gold, blau = w.f[1], w.f[2]
	local kern, tief = C(240, 246, 255), C(60, 90, 255)
	schein(w, { blau, tief }, 6.6, 0.24)
	-- Gewitterwolke: dunkel und schwer, von innen erleuchtet
	w.quelle({ b = "rauch", f = { C(58, 64, 88), C(26, 28, 44) }, r = 15, l = { 1.6, 2.4 }, v = { 0, 0.15 }, g = { 1.6, 2.4, 2 }, d = { 1, 0.05, 0.12, 1 }, glut = 0, dreh = 22, form = "Disc", mass = V(4.2, 0.3, 3), ort = V(0, 6.5, 0), fest = true, rang = 1 })
	w.quelle({ b = "rauch", f = { C(104, 114, 150), C(60, 66, 96) }, r = 12, l = { 1.2, 1.8 }, v = { 0, 0.15 }, g = { 0.7, 1.15, 0.9 }, d = { 1, 0.4, 0.5, 1 }, glut = 0, dreh = 30, form = "Disc", mass = V(3.8, 0.1, 2.6), ort = V(0, 6.95, 0), fest = true, z = 0.6, rang = 2 })
	local glimm = w.quelle({ b = "schein", f = { kern, blau }, r = 3, l = { 0.08, 0.22 }, g = { 1.8, 2.4 }, gs = 0.5, d = { 0.2, 1 }, h = 1.7, form = "Disc", mass = V(3.4, 0.2, 2.4), ort = V(0, 6.4, 0), fest = true, z = 1 })
	-- Donnertrommeln: ein goldener Ring hinter dem Rücken
	local trommeln = w.siegel({ breit = 5.8, f = gold, h = 1.8, schaut = 1.2, fein = 64, rang = 1, malen = function(st: Stift)
		st.reif(0.74, 0.022)
		st.reif(0.68, 0.008)
		st.reif(0.8, 0.006, gold, 0.4)
		for i = 0, 7 do
			local a = i / 8 * ZWEI
			local x, y = cos(a) * 0.74, sin(a) * 0.74
			st.schein(0.26, gold, 0.6, x, y)
			st.punkt(x, y, 0.15, C(64, 34, 10), 0)
			st.punkt(x, y, 0.122, C(150, 40, 24), 0)
			st.reif(0.15, 0.022, nil, nil, x, y)
			st.text("雷", x, y, 0.17, 90 - math.deg(a), C(255, 240, 180))
			local b = a + PI / 8
			for d = -1, 1 do st.kapsel(cos(b + d * 0.09) * 0.74, sin(b + d * 0.09) * 0.74, 0.03, 0.09, 90 - math.deg(b), C(255, 244, 200), 0, 0) end
		end
	end })
	-- Blitze schlagen aus der Wolke in den Boden, jeder mit einem Ast
	local ort = w.punkt()
	local funken = w.quelle({ b = "schein", f = { kern, blau, tief }, r = 0, l = { 0.2, 0.55 }, v = { 5, 11 }, g = { 0.2, 0.14, 0 }, d = { 0, 0, 1 }, h = 5, lang = { 1.8, 0.6 }, streu = 75, auf = -22, an = ort, rang = 2 })
	local ring = w.quelle({ b = "reif", f = { WEISS, blau }, r = 0, l = { 0.45 }, g = { 0.4, 4.4 }, d = { 0, 0.2, 1 }, h = 3, flach = true, an = ort, rang = 2 })
	local einschlag = w.quelle({ b = "schein", f = { WEISS, blau }, r = 0, l = { 0.2, 0.28 }, g = { 2.6, 3.4 }, d = { 0.1, 1 }, h = 2, flach = true, an = ort, rang = 2 })
	local n = if w.stufe >= 3 then 9 else 6
	local strahlen = {}
	for i = 1, 3 do table.insert(strahlen, { haupt = blitz(w, n, 0.1, WEISS, blau, if i == 1 then 2 else 3), ast = blitz(w, 4, 0.055, WEISS, blau, 3), ab = i * 0.31, seit = -9, neu = 0, von = Vector3.zero, bis = Vector3.zero, aus = Vector3.zero }) end
	-- kleine Entladungen am Körper
	local arme = {}
	for i = 1, 2 do table.insert(arme, { b = blitz(w, 5, 0.045, WEISS, blau, 3), ab = i * 0.2, seit = -9 }) end
	-- Wetterleuchten: Adern zucken durch die Wolke
	local adern = {}
	for i = 1, 2 do table.insert(adern, { b = blitz(w, 6, 0.05, WEISS, blau, 3), ab = i * 0.4, seit = -9 }) end
	fleck(w, { blau, tief }, 6.4, 0.42)
	BODEN["Donnergott"](w)
	-- Regen
	w.quelle({ b = "schein", f = { kern, blau }, r = 34, l = { 0.42, 0.5 }, v = { -12.5, -11 }, g = { 0.13, 0.13 }, d = { 0.4, 0.4, 0.8 }, h = 1.3, lang = { 4.5 }, form = "Disc", mass = V(4.6, 0.1, 4), ort = V(0, 6, 0), rang = 3 })
	w.quelle({ b = "reif", f = { kern, blau }, r = 9, l = { 0.25, 0.4 }, g = { 0.05, 0.6 }, d = { 0.1, 0.4, 1 }, h = 1.6, flach = true, form = "Disc", mass = V(4.6, 0.1, 4), ort = V(0, 0.12, 0), rang = 3 })
	w.umriss(misch(blau, WEISS, 0.3), 0.35)
	local l = w.licht(blau, 13, 2.6)
	local wo = V(0, 3, 0)
	w.immer(function(t)
		w.leg(trommeln, CF(0, 3.5, 0) * W(0, t * 0.4, 0))
		local hell = 0.15
		for _, x in strahlen do
			if t >= x.ab then
				x.ab, x.seit, x.neu = t + 0.7 + math.random() * 1.1, t, 0
				local a = math.random() * ZWEI
				x.von, x.bis = kreis(a + 0.6, 1 + math.random(), 6.1), kreis(a, 1.9 + math.random() * 0.8, 0.05)
				x.aus = x.bis + V(math.random() - 0.5, 0, math.random() - 0.5) * 3 + V(0, 1.2 + math.random(), 0)
				w.setz(ort, x.bis)
				w.stoss(funken, 14)
				w.stoss(ring, 1)
				w.stoss(einschlag, 1)
				w.stoss(glimm, 3)
				wo = x.bis + V(0, 1.6, 0)
			end
			local k = nachglut(t - x.seit)
			if k > 0 and t >= x.neu then
				x.neu = t + 0.05
				local weg = zacken(x.von, x.bis, n, 1.3)
				x.haupt(weg, k)
				x.ast(zacken(weg[floor(n / 2) + 1], x.aus, 4, 0.7), k * 0.7)
			else
				x.haupt(nil, k)
				x.ast(nil, k * 0.7)
			end
			hell = max(hell, k)
		end
		for _, x in arme do
			if t >= x.ab then
				x.ab, x.seit = t + 0.3 + math.random() * 0.7, t
				local a = math.random() * ZWEI
				x.b(zacken(kreis(a, 1.3, 1 + math.random() * 3), kreis(a + 1.1, 1.5, 0.6 + math.random() * 3.6), 5, 0.6), 1)
			end
			x.b(nil, nachglut(t - x.seit))
		end
		for _, x in adern do
			if t >= x.ab then
				x.ab, x.seit = t + 0.35 + math.random() * 0.8, t
				local a = math.random() * ZWEI
				x.b(zacken(kreis(a, 2, 6.2 + math.random() * 0.5), kreis(a + 2 + math.random() * 2, 1.8, 6.2 + math.random() * 0.5), 6, 0.8), 1)
			end
			x.b(nil, nachglut(t - x.seit))
		end
		w.hell(trommeln, 0.8 + 0.5 * hell)
		w.leuchte(l, hell, wo)
	end)
end
BAU["Kaiserglanz"] = function(w: Bauer)
	local gold, hell = w.f[1], w.f[2]
	local tief, rubin, saphir = C(214, 130, 20), C(255, 50, 80), C(80, 170, 255)
	schein(w, { gold, tief }, 7.4, 0.28)
	fleck(w, { gold, tief }, 7, 0.5)
	BODEN["Kaiserglanz"](w)
	-- Strahlenkranz hinter dem Rücken: zwei Lagen drehen gegeneinander
	local kraenze = {}
	for k = 1, 2 do
		table.insert(kraenze, w.siegel({ breit = 9, f = gold, h = 1.4, schaut = 1.9 + k * 0.08, fein = 48, rang = k, malen = function(st: Stift)
			local n = if k == 1 then 24 else 16
			for i = 1, n do
				local a = i / n * ZWEI
				local lang = if i % 2 == 0 then 0.66 else 0.46
				st.kapsel(cos(a) * (0.22 + lang / 2), sin(a) * (0.22 + lang / 2), if k == 1 then 0.03 else 0.07, lang, 90 - math.deg(a), if k == 1 then hell else gold, 1, if k == 1 then 0.1 else 0.5)
			end
			if k == 1 then
				st.reif(0.56, 0.012, hell)
				st.reif(0.6, 0.005)
				for i = 1, 24 do
					local a = (i + 0.5) / 24 * ZWEI
					st.punkt(cos(a) * 0.56, sin(a) * 0.56, 0.013, hell)
				end
			end
		end }))
	end
	-- die Krone aus Licht: Reif, acht Zacken, Edelsteine
	local reif, zack = {}, {}
	local steine: { (Vector3, number, number, number?) -> () } = {}
	for i = 1, 12 do table.insert(reif, w.strahl({ b = "", f = { gold, tief }, breit = { 0.26 }, h = 0.95, d = { 0.02 }, glut = 0.06, rang = 2 })) end
	for i = 1, 8 do
		table.insert(zack, { i = i, s = w.strahl({ b = "", f = { tief, gold, hell }, breit = { 0.44, 0.03 }, h = 0.95, d = { 0.02 }, glut = 0.06, rang = 2 }), p = w.punkt() })
		w.quelle({ b = "schein", f = { hell, gold }, r = 5, l = { 0.25, 0.4 }, g = { 0.22, 0.18 }, d = { 0.05, 0.2, 1 }, h = 1.2, an = zack[i].p, fest = true, z = 0.3, rang = 3 })
		local stein = if i % 2 == 0 then rubin else saphir
		table.insert(steine, figur(w, 0.36, stein, 1.8, 3, function(st: Stift) steinchen(st, PI / 2, 0, 0.94, misch(stein, WEISS, 0.7), stein, misch(stein, SCHWARZ, 0.45)) end))
	end
	local funkel = w.punkt()
	w.quelle({ b = "funke", f = { WEISS, hell }, r = 4, l = { 0.3, 0.6 }, g = { 0, 1.3, 0 }, d = { 0, 0, 1 }, h = 2.6, dreh = 50, form = "Disc", mass = V(1.8, 0.4, 1.8), ort = V(0, 6.2, 0), fest = true, rang = 2 })
	local licht = saeulen(w, 10, 3.2, { hell, gold, tief }, 0.42, 1.2, 3)
	-- goldene Bänder und ein Regen aus Goldstaub
	for i = 0, 2 do
		w.band({ f = { hell, gold, tief }, breit = 0.12, leben = 0.95, h = 1.5, kopf = 0.5, kern = WEISS, rang = if i == 0 then 2 else 3 }, function(t)
			return kreis(t * 1.9 + i / 3 * ZWEI, 2.3, 2.7 + 1.9 * sin(t * 0.7 + i * 2.1))
		end)
	end
	w.quelle({ b = "schein", f = { WEISS, hell, gold }, r = 34, l = { 1.4, 2.4 }, v = { -0.4, 0 }, g = { 0, 0.12, 0.1, 0 }, gs = 0.5, d = { 0 }, h = 3, auf = -0.9, streu = 40, form = "Disc", mass = V(5.6, 0.2, 5.6), ort = V(0, 5.8, 0) })
	glitzern(w, { WEISS, gold }, 12, 0.6, 2.6)
	w.umriss(gold, 0.3)
	local l = w.licht(gold, 12, 1.5, V(0, 4.6, 0))
	w.immer(function(t)
		w.leg(kraenze[1], CF(0, 3.3, 0) * W(0, t * 0.16, 0))
		w.leg(kraenze[2], CF(0, 3.3, 0) * W(0, -t * 0.22, 0))
		w.hell(kraenze[2], 0.8 + 0.25 * sin(t * 1.8))
		local lage = CF(0, 5.95 + 0.14 * sin(t * 1.7), 0) * W(0.05 * sin(t * 1.1), t * 0.7, 0.05 * cos(t * 1.3))
		w.setz(funkel, lage.Position)
		for i, s in reif do w.zieh(s, lage * kreis(i / 12 * ZWEI, 0.74, 0), lage * kreis((i + 1.04) / 12 * ZWEI, 0.74, 0)) end
		for i, x in zack do
			local a = i / 8 * ZWEI
			local spitze = lage * kreis(a, 0.94, if i % 2 == 0 then 0.86 else 0.62)
			w.zieh(x.s, lage * kreis(a, 0.74, 0.05), spitze)
			w.setz(x.p, spitze)
			steine[i](lage * kreis(a, 0.8, 0), 0, 0)
		end
		licht(function(a) return 1.5 + 0.9 * sin(a * 3 - t * 1.7) + 0.4 * sin(t * 2.6 + a) end)
		w.leuchte(l, 0.85 + 0.15 * sin(t * 2.4))
	end)
end

-- ---------- rote Auren (Mythisch) ----------
-- Auftritt: Beim Anlegen und nach jedem Neustart fährt eine Lichtsäule herunter und ein Ring läuft über den Boden
local function auftritt(w: Bauer, hell: Color3, rot: Color3)
	local saeule = w.strahl({ b = "schein", f = { hell, rot }, breit = { 3.4, 1.4 }, h = 2, d = { 0 }, rang = 2 })
	local kern = w.strahl({ b = "schein", f = { WEISS, hell }, breit = { 1.1, 0.3 }, h = 3, d = { 0 }, z = 0.1, rang = 3 })
	local ring = welle(w, { WEISS, rot }, 1, 11, 0, 0.7, 1.8)
	-- Nur ganz am Anfang (Bild 1 ist das Probebild beim Bauen, Bild 2 das erste echte). Eine Pause heißt bloß, dass man gerade nicht hinsah:
	-- Sonst fiele die Säule bei jedem Umdrehen neu vom Himmel
	local start, bilder = -9, 0
	w.immer(function(t)
		if bilder < 2 then
			bilder += 1
			start = t
			if bilder == 2 then w.stoss(ring, 1) end
		end
		local u = (t - start) / 0.75
		local k = if u < 1 then (1 - u) ^ 1.6 else 0
		w.stark(saeule, k)
		w.stark(kern, k)
		if k > 0 then
			w.zieh(saeule, V(0, 13, 0), V(0, -4 - 3 * u, 0))
			w.zieh(kern, V(0, 13, 0), V(0, -4 - 3 * u, 0))
		end
	end)
end
-- Fläche, die wie gemalt im Raum steht: x der Zeichnung zeigt nach rechts, y nach oben (o.gerade), Mitte in p
local function stehend(p: Vector3, rechts: Vector3, hoch: Vector3): CFrame
	return CFrame.fromMatrix(p, rechts, (-hoch):Cross(rechts), -hoch)
end
-- eine Rose von oben: Kränze aus Blättern mit hellem Rand, innen immer heller, in der Mitte rollen sie sich ein
local function rose(st: Stift, x: number, y: number, g: number, dreh: number, klein: boolean?)
	local wenig = klein or st.grob
	for i = 0, if wenig then 2 else 4 do
		local a = dreh + (i + 0.5) / (if wenig then 3 else 5) * ZWEI
		st.blatt(x + cos(a) * 0.42 * g, y + sin(a) * 0.42 * g, x + cos(a) * 0.99 * g, y + sin(a) * 0.99 * g, C(52, 158, 74), C(16, 88, 40), 0, if st.grob then nil else C(120, 230, 130), true)
	end
	local saum = if st.grob then nil else C(255, 126, 140)
	for lage, l in (if wenig then { { 5, 0.42, 0.4, C(150, 4, 30), C(182, 10, 40) }, { 4, 0.2, 0.3, C(214, 26, 56), C(238, 50, 76) } } else { { 6, 0.46, 0.38, C(142, 4, 28), C(168, 8, 36) }, { 5, 0.29, 0.31, C(188, 14, 44), C(208, 22, 52) }, { 4, 0.14, 0.22, C(226, 34, 62), C(240, 52, 76) } }) :: { { any } } do
		for i = 0, l[1] - 1 do
			local a = dreh + lage * 0.7 + i / l[1] * ZWEI
			st.punkt(x + cos(a) * l[2] * g, y + sin(a) * l[2] * g, l[3] * g, if i % 2 == 0 then l[4] else l[5], 0, saum, 0.024 * g)
		end
	end
	st.punkt(x, y, 0.13 * g, C(252, 84, 104), 0, C(150, 6, 30), 0.03 * g)
	if not st.grob then st.punkt(x, y, 0.045 * g, C(150, 6, 30)) end
end
BAU["Rosenregen"] = function(w: Bauer)
	local rot, hell, tief = w.f[1], w.f[2], w.f[3]
	schein(w, { rot, tief }, 6, 0.26)
	fleck(w, { rot, tief }, 6, 0.42)
	BODEN["Rosenregen"](w)
	-- ein Kranz aus zehn Rosen dreht sich hinter dem Rücken
	local kranz = w.siegel({ breit = 7.2, f = rot, h = 1.25, schaut = 1.5, fein = 70, rang = 1, malen = function(st: Stift)
		st.schein(1, rot, 0.4)
		for d = 0, 1 do -- Ranken; die Dornen wachsen aus derselben Linie
			local zug: { { number } } = {}
			for i = 0, 59 do
				local a = i / 60 * ZWEI
				local r = 0.74 + 0.045 * sin(a * 10 + d * PI)
				table.insert(zug, { cos(a) * r, sin(a) * r })
				if i % 6 == d * 3 then
					local r2 = r + (if i % 12 < 6 then 0.075 else -0.075)
					table.insert(zug, { cos(a + 0.012) * r2, sin(a + 0.012) * r2 })
					table.insert(zug, { cos(a + 0.03) * r, sin(a + 0.03) * r })
				end
			end
			st.weg(zug, 0.026, C(14, 70, 32), true)
			if not st.grob then st.weg(zug, 0.011, C(86, 200, 104), true) end
		end
		for i = 0, 9 do
			local a = i / 10 * ZWEI
			rose(st, cos(a) * 0.74, sin(a) * 0.74, if i % 2 == 0 then 0.2 else 0.145, a, i % 2 == 1)
		end
		st.reif(0.56, 0.006, hell, 0.4)
	end })
	-- scharf gezeichnete Blütenblätter taumeln herab
	for i = 1, 12 do
		local rang = if i <= 6 then 2 else 3
		local breit, lang = 0.24 + 0.1 * zuf(i, 21), 0.2 + 0.08 * zuf(i, 22)
		local ob = w.strahl({ b = "", f = { rot, C(255, 110, 126) }, breit = { breit, 0.05 }, h = 1.15, glut = 0.2, rang = rang })
		local un = w.strahl({ b = "", f = { C(170, 6, 34), rot }, breit = { 0.02, breit }, h = 1.1, glut = 0.2, rang = rang })
		local ab, tempo, r = zuf(i, 23), 0.15 + 0.07 * zuf(i, 24), 1.5 + 1.5 * zuf(i, 25)
		w.immer(function(t)
			local k = (t * tempo + ab) % 1
			local p = kreis(i * 2.4 + t * 0.7 + 0.35 * sin(t * 1.9 + i), r + 0.25 * sin(t * 2.3 + i), 5.9 - 5.8 * k)
			local achse = (W(sin(t * 2.7 + i) * 1.3, t * 1.7 + i, cos(t * 2.1 + i * 2) * 1.3) * V(0, 1, 0)) * lang
			local an = min(1, k * 10, (1 - k) * 12)
			w.zieh(ob, p, p + achse)
			w.zieh(un, p - achse * 1.3, p)
			w.stark(ob, an)
			w.stark(un, an)
		end)
	end
	-- vier Rosen kreisen in einer Spirale um den Körper, von jeder lösen sich Blätter
	for i = 1, 4 do
		local bluete = w.siegel({ breit = 1.35 + 0.35 * zuf(i, 3), f = rot, h = 1.3, schaut = 0, fein = 90, rang = if i <= 2 then 1 else 2, malen = function(st: Stift)
			st.schein(1, rot, 0.45)
			rose(st, 0, 0, 0.84, i)
		end })
		local p = w.punkt()
		w.quelle({ b = "schein", f = { hell, rot, tief }, r = 5, l = { 0.9, 1.6 }, v = { 0.2, 0.7 }, g = { 0.1, 0.3, 0.26, 0 }, gs = 0.3, d = { 0, 0, 0.1, 0.6 }, h = 1.2, glut = 0.35, wende = { 0.6, -0.4, 0.7, -0.6, 0.5 }, dreh = 190, auf = -1.6, streu = 90, an = p, rang = 2 })
		local function bahn(t: number): Vector3
			return kreis(t * 0.95 + i * PI / 2, 2.35 + 0.2 * sin(t * 0.8 + i), 2.9 + 1.7 * sin(t * 0.55 + i * PI / 2))
		end
		w.band({ f = { hell, rot, tief }, breit = 0.1, leben = 1.1, h = 1.5, d = { 0.1, 0.4, 1 }, rang = if i <= 2 then 2 else 3 }, bahn)
		w.immer(function(t)
			local o = bahn(t)
			w.leg(bluete, CF(o) * W(0, t * 0.9 + i, 0))
			w.setz(p, o)
		end)
	end
	-- es regnet Blütenblätter
	w.quelle({ b = "schein", f = { rot, tief }, r = 30, l = { 1.7, 2.8 }, v = { 0, 0.5 }, g = { 0, 0.36, 0.34, 0 }, gs = 0.35, d = { 0, 0, 0, 0.5 }, h = 1.2, glut = 0.3, wende = { 0.6, -0.5, 0.7, -0.6, 0.5 }, dreh = 160, auf = -0.8, streu = 90, form = "Cylinder", mass = V(5.6, 2.2, 5.6), ort = V(0, 4.8, 0), rang = 1 })
	glitzern(w, { WEISS, hell }, 9, 0.5, 2.6)
	glimmen(w, { hell, rot }, 10, 5, 2.6, 0.1, 3)
	auftritt(w, hell, rot)
	w.umriss(rot, 0.5)
	w.immer(function(t)
		w.leg(kranz, CF(0, 3.5, 0) * W(0, -t * 0.25, 0))
		w.hell(kranz, 0.95 + 0.1 * sin(t * 1.8))
	end)
end

BAU["Rubinsplitter"] = function(w: Bauer)
	local rot, rosa, tief = w.f[1], w.f[2], w.f[3]
	schein(w, { rot, tief }, 6.4, 0.26)
	fleck(w, { rot, tief }, 6.4, 0.44)
	BODEN["Rubinsplitter"](w)
	-- Splitter kreisen als Schild, schießen auseinander und schnappen zurück
	local N = 12
	for i = 1, N do
		local k = kristall(w, C(255, 84, 104), if i % 2 == 0 then C(214, 6, 36) else C(150, 0, 28), 0.3 + 0.14 * zuf(i, 1), if i % 3 == 0 then 3 elseif i <= 4 then 1 else 2)
		local lang = 0.42 + 0.3 * zuf(i, 2)
		local oben = i % 2
		w.immer(function(t)
			local u = (t % 4.2) / 4.2
			-- 0 … 0,1 schießen sie hinaus, bis 0,45 zieht es sie federnd zurück
			local weg = if u < 0.1 then weich(u / 0.1) elseif u < 0.5 then (1 - weich((u - 0.1) / 0.4)) * cos((u - 0.1) * 26) ^ 2 else 0
			local a = i / N * ZWEI + t * (if oben == 0 then 1.1 else -0.8)
			local r = 2.05 + 0.12 * sin(t * 1.7 + i) + weg * 1.7
			local aus = kreis(a, 1, 0)
			local p = kreis(a, r, (if oben == 0 then 3.6 else 1.9) + 0.25 * sin(t * 1.3 + i * 1.9) + weg * (if oben == 0 then 0.7 else -0.3))
			k(p, (V(0, 1, 0) * (1 - weg) + aus * (0.35 + 1.4 * weg)).Unit * lang, 0.9 + 0.3 * sin(t * 3 + i * 1.4) + weg)
		end)
	end
	local ring = welle(w, { WEISS, rot }, 1, 9, 0, 0.7, 1.6)
	local splitt = w.quelle({ b = "funke", f = { WEISS, rosa, rot }, r = 0, l = { 0.4, 0.8 }, v = { 5, 10 }, g = { 0.5, 0.36, 0 }, d = { 0, 0, 1 }, h = 2.6, bremse = 3, dreh = 200, streu = 180, ort = V(0, 2.9, 0), rang = 2 })
	glitzern(w, { WEISS, rosa }, 13, 0.6, 2.8)
	glimmen(w, { rosa, rot }, 14, 5, 3, 0.1, 3.4)
	auftritt(w, rosa, rot)
	w.umriss(rot, 0.35)
	local l = w.licht(rot, 11, 1.4)
	local runde = -1
	w.immer(function(t)
		local u = (t % 4.2) / 4.2
		local blitzt = max(0, 1 - u * 4)
		if floor(t / 4.2) ~= runde then
			if runde >= 0 then
				w.stoss(ring, 1)
				w.stoss(splitt, 22)
			end
			runde = floor(t / 4.2)
		end
		w.leuchte(l, 0.8 + 0.2 * sin(t * 2.4) + blitzt)
	end)
end

BAU["Roter Blitz"] = function(w: Bauer)
	local rot, hell, tief = w.f[1], w.f[2], w.f[3]
	schein(w, { rot, tief }, 6.4, 0.26)
	fleck(w, { rot, tief }, 6.6, 0.46)
	BODEN["Roter Blitz"](w)
	-- drei Kugelblitze rasen um den Körper, die gezackte Spur knistert hinterher
	local n = if w.stufe >= 3 then 10 else 6
	local laeufer: { any } = {}
	for i = 1, 3 do
		local x: any = { i = i, p = w.punkt(), spur = blitz(w, n, 0.1, C(255, 196, 200), C(255, 6, 28), if i == 1 then 1 else 2, true), neu = 0, zitter = {} }
		w.quelle({ b = "schein", f = { rot, tief }, r = 14, l = { 0.12, 0.2 }, g = { 1.5, 1.1 }, gs = 0.3, d = { 0.1, 0.3, 1 }, h = 1.5, glut = 0.7, an = x.p, fest = true, z = 0.1, rang = if i == 1 then 1 else 2 })
		w.quelle({ b = "funke", f = { C(255, 150, 158), rot }, r = 14, l = { 0.08, 0.14 }, g = { 1.15, 0.8 }, gs = 0.4, d = { 0, 0.4 }, h = 1.1, glut = 0.6, dreh = 360, an = x.p, fest = true, z = 0.3, rang = 2 })
		w.quelle({ b = "schein", f = { hell, rot, tief }, r = 26, l = { 0.2, 0.45 }, v = { 1, 4 }, g = { 0.14, 0.1, 0 }, d = { 0, 0, 1 }, h = 2.4, lang = { 1.4, 0.5 }, streu = 180, auf = -8, an = x.p, rang = 3 })
		x.bahn = function(t: number): Vector3
			local a = t * 5.4 + i / 3 * ZWEI
			return kreis(a, 2.35, 2.9 + 1.5 * sin(a * 0.5 + i * 2.1) + 0.5 * sin(t * 1.3 + i))
		end
		table.insert(laeufer, x)
	end
	-- Einschläge: aus dem Boden hinauf in den Himmel
	local ort = w.punkt()
	local funken = w.quelle({ b = "schein", f = { WEISS, hell, rot }, r = 0, l = { 0.25, 0.6 }, v = { 6, 12 }, g = { 0.2, 0.14, 0 }, d = { 0, 0, 1 }, h = 5, lang = { 1.8, 0.6 }, streu = 60, auf = -20, an = ort, rang = 2 })
	local ring = w.quelle({ b = "reif", f = { WEISS, rot }, r = 0, l = { 0.45 }, g = { 0.4, 5 }, d = { 0, 0.2, 1 }, h = 3, flach = true, an = ort, rang = 2 })
	local m = if w.stufe >= 3 then 10 else 6
	local haupt, ast, ast2 = blitz(w, m, 0.17, C(255, 214, 214), C(255, 6, 28), 2, true), blitz(w, 4, 0.085, C(255, 196, 200), C(255, 6, 28), 3, true), blitz(w, 4, 0.085, C(255, 196, 200), C(255, 6, 28), 3, true)
	local arme = {}
	for i = 1, 4 do table.insert(arme, { b = blitz(w, 5, 0.06, C(255, 196, 200), C(255, 6, 28), 3, true), ab = i * 0.13, seit = -9 }) end
	-- Lichtnadeln schießen senkrecht hoch
	w.quelle({ b = "schein", f = { WEISS, rot, tief }, r = 30, l = { 0.3, 0.55 }, v = { 7, 13 }, g = { 0.09, 0.12, 0 }, d = { 0.4, 0.1, 1 }, h = 3.2, lang = { 5, 8 }, form = "Disc", mass = V(5.6, 0.1, 5.6), ort = V(0, 0.4, 0), rang = 2 })
	auftritt(w, hell, rot)
	w.umriss(rot, 0.25)
	local l = w.licht(rot, 12, 2)
	local ab, seit, neu = 0.6, -9, 0
	local von = V(0, 0, 0)
	local bis = V(0, 8, 0)
	w.immer(function(t)
		for _, x in laeufer do
			if t >= x.neu then
				x.neu = t + 0.045
				for j = 1, n + 1 do x.zitter[j] = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * (if j == 1 then 0 else 0.75) end
			end
			local weg = {}
			for j = 1, n + 1 do weg[j] = (x.bahn(t - (j - 1) * 0.3 / n) :: Vector3) + (x.zitter[j] :: Vector3) end
			x.spur(weg, 0.85 + 0.15 * sin(t * 40 + x.i))
			w.setz(x.p, weg[1])
		end
		if t >= ab then
			ab, seit, neu = t + 1.3 + math.random() * 0.9, t, 0
			local a = math.random() * ZWEI
			von = kreis(a, 1.7 + math.random() * 0.7, 0.05)
			bis = kreis(a + 0.7, 0.8 + math.random() * 1.6, 8.6)
			w.setz(ort, von)
			w.stoss(funken, 16)
			w.stoss(ring, 1)
		end
		local k = nachglut(t - seit)
		if k > 0 and t >= neu then
			neu = t + 0.05
			local weg = zacken(von, bis, m, 1.5)
			haupt(weg, k)
			local p: Vector3, q: Vector3 = weg[floor(m * 0.4) + 1], weg[floor(m * 0.65) + 1]
			ast(zacken(p, p + kreis(t * 9, 1.7, 1.3), 4, 0.7), k * 0.8)
			ast2(zacken(q, q + kreis(t * 9 + 2.6, 1.5, 1.1), 4, 0.7), k * 0.8)
		else
			haupt(nil, k)
			ast(nil, k * 0.8)
			ast2(nil, k * 0.8)
		end
		for _, x in arme do
			if t >= x.ab then
				x.ab, x.seit = t + 0.25 + math.random() * 0.6, t
				local a = math.random() * ZWEI
				x.b(zacken(kreis(a, 1.2, 0.8 + math.random() * 3.4), kreis(a + 1.2, 1.45, 0.6 + math.random() * 3.8), 5, 0.6), 1)
			end
			x.b(nil, nachglut(t - x.seit))
		end
		w.leuchte(l, 0.6 + 0.15 * sin(t * 23) + 0.8 * k)
	end)
end

BAU["Vulkan"] = function(w: Bauer)
	local rot, gelb, tief = w.f[1], w.f[2], w.f[3]
	local hell = C(255, 236, 170)
	schein(w, { rot, tief }, 6.6, 0.24)
	fleck(w, { rot, tief }, 7.6, 0.55)
	local puls = BODEN["Vulkan"](w)
	-- Lavabrocken: In Ruhe hüpfen wenige heraus, beim Ausbruch fliegen alle zugleich hoch und regnen herab
	local platsch = w.punkt()
	local spritzer = w.quelle({ b = "schein", f = { hell, gelb, rot }, r = 0, l = { 0.25, 0.5 }, v = { 2.5, 5.5 }, g = { 0.24, 0.16, 0 }, d = { 0, 0, 1 }, h = 2.6, streu = 65, auf = -16, an = platsch, rang = 2 })
	local pfuetze = w.quelle({ b = "schein", f = { gelb, rot, tief }, r = 0, l = { 0.7, 0.9 }, g = { 0.5, 1.5, 1.2 }, d = { 0.1, 0.3, 1 }, h = 1.6, flach = true, an = platsch, rang = 2 })
	for i = 1, 9 do
		local dauer = 1.05 + 0.85 * zuf(i, 1) -- so lange fliegt er
		local ab = 0.05 + 0.4 * zuf(i, 2)
		local function flug(t: number): (number, number) -- Runde und Anteil der Flugbahn (über 1 = liegt schon)
			local s, _, _, r = vulkanzeit(t)
			return r, (s - ab) / dauer
		end
		local function bahn(t: number): (Vector3, number, number)
			local r, u = flug(t)
			local q = clamp(u, 0, 1)
			local a = i / 9 * ZWEI + zuf(r, i) * 0.6
			return kreis(a, 0.7 + (1.7 + 1.5 * zuf(r, i + 30)) * q, 0.2 + (15 + 11 * zuf(r, i + 60)) * q * (1 - q)), r, if u <= 0 or u >= 1 then 0 else min(1, u * 12, (1 - u) * 14)
		end
		w.band({ f = { C(255, 170, 60), C(255, 78, 20), rot, tief }, breit = 0.36, leben = 0.5, h = 1.3, glut = 0.45, w = { 1, 0.7, 0.35, 0 }, d = { 0, 0.05, 0.3, 1 }, kopf = 0.66, kern = C(255, 128, 44), rang = if i <= 2 then 1 elseif i <= 6 then 2 else 3 }, bahn)
		local gelandet = -1
		w.immer(function(t)
			local r, u = flug(t)
			if u >= 1 and gelandet ~= r then
				if gelandet >= 0 then
					local p = (bahn(t))
					w.setz(platsch, V(p.X, 0.12, p.Z))
					w.stoss(spritzer, 8)
					w.stoss(pfuetze, 1)
				end
				gelandet = r
			end
		end)
	end
	-- Basaltbrocken schweben über der Glut, der Ausbruch wirft sie hoch
	local brocken = {}
	for i = 1, 6 do
		local g = 0.42 + 0.34 * zuf(i, 40)
		local h = w.hub()
		w.dran(h, "q", V(g, g * 0.8, g * 0.9), CF(), C(38, 26, 28), Enum.Material.Slate)
		w.dran(h, "q", V(g * 0.7, g * 0.62, g * 0.7), CF(g * 0.16, g * 0.2, -g * 0.1) * W(0.5, 0.7, 0.2), C(26, 18, 20), Enum.Material.Slate)
		w.dran(h, "q", V(g * 1.02, g * 0.12, g * 0.92), CF(0, -g * 0.1, 0), C(255, 84, 20), NEON)
		table.insert(brocken, { h = h, i = i, a = i / 6 * ZWEI })
	end
	-- Felsplatten: Beim Ausbruch klappt der Boden ringsum auf, eine Platte nach der anderen; dann krachen sie zurück
	local platten = {}
	for i = 1, if w.stufe >= 2 then 9 else 0 do
		local g = 0.95 + 0.4 * zuf(i, 80)
		local h = w.hub()
		w.dran(h, "q", V(g, 0.2, g * 0.82), CF(0, 0, g * 0.41), C(44, 30, 30), Enum.Material.Slate)
		w.dran(h, "q", V(g * 0.62, 0.26, g * 0.6), CF(g * 0.14, 0.03, g * 0.72) * W(0, 0.5, 0), C(30, 20, 22), Enum.Material.Slate)
		w.dran(h, "q", V(g * 0.86, 0.06, g * 0.8), CF(0, -0.12, g * 0.42), C(255, 96, 24), NEON)
		table.insert(platten, { h = h, i = i, a = (i + 0.3 * zuf(i, 81)) / 9 * ZWEI, r = 2.95 + 0.45 * zuf(i, 82), steil = 0.75 + 0.45 * zuf(i, 83) })
	end
	-- Lavafontäne hinter dem Rücken: Sie sprudelt immer, beim Ausbruch bricht sie in zwei Stößen ganz heraus
	local schlund = w.punkt()
	w.setz(schlund, V(0, 0.3, 1.5))
	local saeule = w.strahl({ b = "schein", f = { C(255, 190, 90), C(255, 90, 24), rot }, breit = { 1.7, 3 }, h = 1.6, d = { 0.1 }, z = -1.6, rang = 2 })
	local fontaene = w.quelle({ b = "schein", f = { C(255, 206, 110), C(255, 110, 30), rot, tief }, r = 26, l = { 0.9, 1.35 }, v = { 10.5, 15.5 }, g = { 0.42, 0.4, 0.26, 0 }, gs = 0.4, d = { 0, 0, 0.1, 1 }, h = 1.7, glut = 0.6, lang = { 1.5, 0.5, 0.9 }, streu = 15, auf = -21, an = schlund, rang = 1 })
	w.quelle({ b = "schein", f = { C(255, 120, 40), rot, tief }, r = 18, l = { 0.4, 0.7 }, v = { 4, 7 }, g = { 1.1, 0.9, 0.2 }, gs = 0.3, d = { 0.45, 0.5, 1 }, h = 1.2, glut = 0.7, streu = 10, an = schlund, rang = 2 })
	-- Geysire brechen der Reihe nach rings um dich auf, immer schneller, bis alles hochgeht
	local spalt = w.punkt()
	local geysir = w.quelle({ b = "schein", f = { hell, C(255, 132, 36), rot, tief }, r = 0, l = { 0.45, 0.8 }, v = { 6, 10.5 }, g = { 0.4, 0.34, 0 }, gs = 0.4, d = { 0, 0, 0.2, 1 }, h = 2, glut = 0.7, lang = { 1.2, 0.5 }, streu = 9, auf = -20, an = spalt, rang = 2 })
	local loch = w.quelle({ b = "schein", f = { hell, rot, tief }, r = 0, l = { 0.6, 0.8 }, g = { 0.4, 1.7, 1 }, d = { 0, 0.3, 1 }, h = 2, flach = true, an = spalt, rang = 2 })
	local GEYSIR = { 1.9, 2.6, 3.2, 3.7, 4.1, 4.4, 4.65, 4.85, 5.02 }
	-- Aschewolke steigt nach dem Ausbruch auf
	local asche = w.quelle({ b = "rauch", f = { C(120, 40, 24), C(44, 30, 32), C(24, 20, 24) }, r = 0, l = { 1.3, 2 }, v = { 3, 5.5 }, g = { 1, 2.4, 3.2 }, gs = 0.3, d = { 0.6, 0.62, 0.82, 1 }, h = 1, glut = 0.12, dreh = 40, streu = 26, bremse = 1.4, z = -1.4, an = schlund, rang = 3 })
	local welleL = welle(w, { gelb, rot }, 1, 9.5, 0, 0.8, 1.7)
	flammen(w, { hell, gelb, rot }, 5.8, 1.1, 0.34)
	local funken = glimmen(w, { hell, gelb, rot }, 22, 6, 5.5, 0.12, 4)
	auftritt(w, gelb, rot)
	w.umriss(rot, 0.3)
	local l = w.licht(C(255, 90, 40), 12, 1.6, V(0, 1.6, 0))
	local runde, stoesse, geysire = -1, 0, 0
	w.immer(function(t)
		local s, grollt, aus, r = vulkanzeit(t)
		if r ~= runde then
			stoesse, geysire = if runde < 0 then 2 else 0, 0
			runde = r
		end
		if stoesse < 1 then
			stoesse = 1
			w.stoss(fontaene, 38)
			w.stoss(welleL, 1)
			w.stoss(funken, 24)
			w.stoss(asche, 7)
		elseif stoesse < 2 and s > 0.34 then
			stoesse = 2
			w.stoss(fontaene, 24)
			w.stoss(asche, 4)
		end
		while geysire < #GEYSIR and s > GEYSIR[geysire + 1] do
			geysire += 1
			if s - GEYSIR[geysire] < 0.3 then
				w.setz(spalt, kreis(geysire * 2.4 + r * 1.3, 2.1 + 0.9 * zuf(geysire, r), 0.12))
				w.stoss(geysir, 9 + geysire)
				w.stoss(loch, 1)
			end
		end
		puls(0.4 * grollt + aus)
		w.zieh(saeule, V(0, -2.4, 1.2), V(0, 3 + 6 * aus, 1.2))
		w.stark(saeule, aus * 1.2)
		for _, x in platten do
			-- schnell hoch und etwas darüber hinaus, zitternd halten, hart zurück
			local q = s - 0.05 * x.i
			local auf = if q < 0 then 0 elseif q < 0.22 then 1.18 * sin(q / 0.22 * PI / 2) elseif q < 0.42 then 1.18 - 0.18 * weich((q - 0.22) / 0.2) else 1 - min(1, max(0, q - 1.25) / 0.3) ^ 2
			w.blass(x.h, if auf <= 0.01 then 1 else 0)
			if auf > 0.01 then
				local zittert = 0.025 * sin(t * 40 + x.i * 2)
				w.stell(x.h, CF(kreis(x.a, x.r, -0.14 + 0.22 * auf)) * W(0, -x.a - PI / 2, 0) * W(-x.steil * auf + zittert, 0, 0))
			end
		end
		for _, x in brocken do
			local hoch = 3.4 * max(0, s * (1.5 - s)) * (0.6 + 0.4 * zuf(x.i, 41))
			local bebt = 0.06 * grollt * sin(t * 44 + x.i * 2)
			w.stell(x.h, CF(kreis(x.a + t * 0.35, 2.75 + 0.2 * sin(t + x.i) + bebt, 0.9 + 0.8 * zuf(x.i, 42) + 0.18 * sin(t * 1.4 + x.i * 2) + hoch)) * W(t * 0.5 + x.i + hoch * 1.4, t * 0.7, x.i))
		end
		w.leuchte(l, 0.75 + 0.12 * sin(t * 9) * sin(t * 5.7) + 0.4 * grollt * (0.6 + 0.4 * sin(t * 31)) + 1.2 * aus)
	end)
end


-- Fledermaus, von vorn gezeichnet; auf = Flügel oben oder unten
local function fledermaus(st: Stift, auf: boolean, dunkel: Color3, rand: Color3)
	st.schein(0.9, rand, 0.68)
	-- Schulter, Handgelenk, Fingerspitze, Bucht, zweiter Finger, Bucht am Körper
	local p = if auf then { { 0.05, -0.12 }, { 0.38, 0.5 }, { 0.97, 0.68 }, { 0.7, 0.3 }, { 0.72, 0.04 }, { 0.36, -0.02 } } else { { 0.05, -0.2 }, { 0.42, 0.26 }, { 0.92, -0.42 }, { 0.66, -0.16 }, { 0.58, -0.52 }, { 0.34, -0.24 } }
	for d = -1, 1, 2 do
		local function eck(a: number, b: number, c: number) st.dreieck(p[a][1] * d, p[a][2], p[b][1] * d, p[b][2], p[c][1] * d, p[c][2], dunkel) end
		eck(2, 3, 4)
		eck(2, 4, 5)
		eck(2, 5, 6)
		eck(2, 6, 1)
		-- leuchtende Kante: außen herum in einem Zug, dazu ein Finger
		st.weg({ { 0.06 * d, 0.16 }, { p[2][1] * d, p[2][2] }, { p[3][1] * d, p[3][2] }, { p[4][1] * d, p[4][2] }, { p[5][1] * d, p[5][2] }, { p[6][1] * d, p[6][2] }, { p[1][1] * d, p[1][2] } }, 0.03, rand)
		if not st.grob then st.weg({ { p[2][1] * d, p[2][2] }, { p[5][1] * d, p[5][2] } }, 0.016, rand) end
		st.dreieck(0.025 * d, 0.24, 0.145 * d, 0.21, 0.13 * d, 0.41, dunkel) -- Ohr
	end
	st.kapsel(0, 0, 0.26, 0.46, 0, dunkel, 0, 0)
	st.punkt(0, 0.14, 0.15, dunkel)
	for d = -1, 1, 2 do st.punkt(0.06 * d, 0.16, 0.034, C(255, 226, 120)) end
end
BAU["Blutmond"] = function(w: Bauer)
	local rot, hell, tief = w.f[1], w.f[2], w.f[3]
	-- der Mond liegt groß unter dir (BODEN), sein Licht steigt von unten auf
	fleck(w, { rot, tief }, 7.6, 0.5)
	BODEN["Blutmond"](w)
	-- Fledermäuse steigen vom Mond auf, kreisen und tauchen wieder hinab
	for i = 1, 6 do
		local g = 1.4 + 0.6 * zuf(i, 60)
		local rang = if i <= 2 then 1 elseif i <= 4 then 2 else 3
		local bilder = {}
		for z = 1, 2 do bilder[z] = w.siegel({ breit = g, f = rot, h = 1.3, schaut = 0, fein = 64, rang = rang, malen = function(st: Stift) fledermaus(st, z == 1, C(34, 4, 12), rot) end }) end
		local tempo, r, y, ab = 0.9 + 0.5 * zuf(i, 61), 2.3 + 0.9 * zuf(i, 62), 3 + 1.4 * zuf(i, 63), zuf(i, 64) * ZWEI
		local function bahn(t: number): Vector3
			local a = (t * tempo + ab) * (if i % 2 == 0 then 1 else -1)
			local steigt = sin(t * 0.62 + i * 1.9)
			return kreis(a, r + 0.7 * steigt, y + 2 * steigt + 0.25 * sin(t * 2.3 + i * 2))
		end
		w.immer(function(t)
			local p = bahn(t)
			local q = bahn(t + 0.12)
			-- beim Steigen schlägt sie schnell, im Sinkflug segelt sie
			local steil = clamp((q.Y - p.Y) * 5, -1, 1)
			local schlag = if steil < -0.35 then 0.4 + 0.3 * sin(t * 5 + i) else sin(t * (15 + 5 * steil + i * 0.7) + i * 2)
			local lage = CF(p + V(0, 0.1 * schlag, 0)) * W(0, 0.34 * sin(t * tempo + i), 0)
			for z, b in bilder do
				w.leg(b, lage)
				w.hell(b, if (z == 1) == (schlag > 0) then 1 else 0)
			end
		end)
	end
	-- Mondlicht steigt in Bahnen vom Rand des Mondes auf
	nebel(w, { rot, tief }, 8.6, 0.13, 0.6, 3)
	for i = 1, 6 do
		local s = w.strahl({ b = "schein", f = { hell, rot, tief }, breit = { 0.5, 1.3 }, h = 0.8, d = { 0.5 }, z = -0.6, rang = if i <= 2 then 2 else 3 })
		w.immer(function(t)
			local _, dunkel, auf = finsternis(t)
			local a = i / 6 * ZWEI + t * 0.16
			local lang = 2.6 + 0.7 * sin(t * 0.8 + i * 1.7) + 2.2 * dunkel + 2.4 * auf
			w.zieh(s, kreis(a, 2.9, -0.3), kreis(a + 0.12, 3.3 + 0.5 * dunkel, lang))
			w.stark(s, 0.34 + 0.2 * sin(t * 0.9 + i * 1.7) + 0.4 * dunkel + 0.9 * auf)
		end)
	end
	local glut = w.quelle({ b = "schein", f = { hell, rot, tief }, r = 18, l = { 1.6, 2.8 }, v = { 0.5, 1.6 }, g = { 0, 0.13, 0 }, d = { 0 }, h = 3, auf = 0.6, streu = 24, form = "Disc", mass = V(6, 0.2, 6), ort = V(0, 0.2, 0), rang = 2 })
	local stoss = welle(w, { C(255, 236, 214), rot }, 5.4, 12, 0, 0.9, 1.8)
	auftritt(w, hell, rot)
	w.umriss(rot, 0.25)
	local l = w.licht(rot, 12, 1.5, V(0, 1, 0))
	local vorher = 0
	w.immer(function(t)
		local _, dunkel, auf = finsternis(t)
		if auf > 0 and vorher <= 0 then
			w.stoss(stoss, 1)
			w.stoss(glut, 26)
		end
		vorher = auf
		w.leuchte(l, 0.85 + 0.1 * sin(t * 2.1) - 0.45 * dunkel + 1.4 * auf)
	end)
end


-- Dämonenflügel, zweiteilig: teil 1 = Schulter bis Handgelenk, teil 2 = die Finger mit der Flughaut. Maße in Studs ab der Schulter (x nach außen, y nach oben)
local FLUEGEL = {
	{ breit = 4.2, mx = 0.8, my = 0.2 },
	{ breit = 5.2, mx = 1.5, my = 0.45 },
}
local function schwinge(st: Stift, teil: number, seite: number, haut: { Color3 }, knochen: Color3, saum: Color3)
	local m = FLUEGEL[teil]
	local h = m.breit / 2
	local function eck(a: { number }, b: { number }, c: { number }, f: Color3, durch: number?)
		st.dreieck((a[1] - m.mx) / h * seite, (a[2] - m.my) / h, (b[1] - m.mx) / h * seite, (b[2] - m.my) / h, (c[1] - m.mx) / h * seite, (c[2] - m.my) / h, f, durch or 0.08)
	end
	local function strich(a: { number }, b: { number }, dick: number, f: Color3, durch: number?)
		st.linie((a[1] - m.mx) / h * seite, (a[2] - m.my) / h, (b[1] - m.mx) / h * seite, (b[2] - m.my) / h, dick / h, f, durch)
	end
	local function gelenk(a: { number }, r: number, f: Color3) st.punkt((a[1] - m.mx) / h * seite, (a[2] - m.my) / h, r / h, f) end
	-- Knochen: dunkel mit glühender Ader, läuft spitz aus (rest = so dick ist er noch am Ende)
	local function bein(a: { number }, b: { number }, dick: number, rest: number?)
		local dx, dy = b[1] - a[1], b[2] - a[2]
		local l = math.sqrt(dx * dx + dy * dy)
		local nx, ny = -dy / l, dx / l
		for k, art in { { 1, knochen }, { 0.4, saum } } :: { { any } } do
			local d0, d1 = dick * art[1] / 2, (rest or 0.02) * art[1] / 2
			local a1, a2, b1, b2 = { a[1] + nx * d0, a[2] + ny * d0 }, { a[1] - nx * d0, a[2] - ny * d0 }, { b[1] + nx * d1, b[2] + ny * d1 }, { b[1] - nx * d1, b[2] - ny * d1 }
			eck(a1, a2, b1, art[2], 0)
			eck(a2, b1, b2, art[2], 0)
		end
	end
	-- Hautfeld zwischen zwei Knochen: zur Hand hin liegt ein dunkler Schatten in der Falte
	local function feld(h0: { number }, a: { number }, b: { number }, f: Color3)
		eck(h0, a, b, f)
		for _, k in if st.grob then { 0.5 } else { 0.62, 0.4 } do
			eck(h0, { h0[1] + (a[1] - h0[1]) * k, h0[2] + (a[2] - h0[2]) * k }, { h0[1] + (b[1] - h0[1]) * k, h0[2] + (b[2] - h0[2]) * k }, C(50, 0, 8), 0.72)
		end
	end
	if teil == 1 then
		local s, su, e, hand, f4, q4 = { 0, 0 }, { 0.05, -1.5 }, { 0.72, 1.4 }, { 1.6, 2.1 }, { 1.6, -1.7 }, { 0.85, -0.85 }
		eck(s, e, hand, haut[1])
		feld(hand, s, q4, haut[2])
		feld(hand, q4, f4, haut[1])
		eck(s, su, q4, haut[3])
		strich(su, q4, 0.045, saum)
		strich(q4, f4, 0.045, saum)
		strich(s, q4, 0.03, saum, 0.5)
		bein(s, e, 0.28, 0.2)
		bein(e, hand, 0.2, 0.18)
		gelenk(e, 0.15, knochen)
		gelenk(e, 0.06, saum)
	else
		local hand, f1, f2, f3, f4 = { 0, 2.1 }, { 3.05, 2.9 }, { 3, 0.85 }, { 1.8, -0.95 }, { 0, -1.7 }
		local q1, q2, q3 = { 2.4, 1.85 }, { 1.92, 0.38 }, { 0.74, -0.64 }
		feld(hand, f1, q1, haut[1])
		feld(hand, q1, f2, haut[3])
		feld(hand, f2, q2, haut[2])
		feld(hand, q2, f3, haut[3])
		feld(hand, f3, q3, haut[1])
		feld(hand, q3, f4, haut[3])
		for _, l in { { f1, q1 }, { q1, f2 }, { f2, q2 }, { q2, f3 }, { f3, q3 }, { q3, f4 } } do strich(l[1], l[2], 0.045, saum) end
		-- Adern in der Haut
		for _, q in { q1, q2, q3 } do strich({ q[1] * 0.35, 2.1 + (q[2] - 2.1) * 0.35 }, { q[1] * 0.94, 2.1 + (q[2] - 2.1) * 0.94 }, 0.028, saum, 0.55) end
		bein(hand, f1, 0.24, 0.05)
		bein(hand, f2, 0.2)
		bein(hand, f3, 0.18)
		bein(hand, f4, 0.16)
		-- Kralle am Handgelenk und Spitzen an den Fingern
		eck({ -0.12, 2.05 }, { 0.16, 2.12 }, { -0.16, 2.78 }, C(255, 214, 180), 0)
		for _, f in { f1, f2, f3 } do eck({ f[1] - 0.09, f[2] - 0.05 }, { f[1] - 0.03, f[2] + 0.1 }, { f[1] + 0.2, f[2] + 0.06 }, C(255, 214, 180), 0) end
		gelenk(hand, 0.17, knochen)
		gelenk(hand, 0.08, saum)
	end
end
BAU["Dämonenschwingen"] = function(w: Bauer)
	local rot, glut, tief = w.f[1], w.f[2], w.f[3]
	local haut = { C(196, 12, 26), C(158, 6, 22), C(112, 2, 16) }
	local knochen, saum = C(44, 2, 10), C(255, 74, 52)
	schein(w, { rot, tief }, 6.8, 0.3, V(0, 3.6, 0))
	-- die Flügel: je Seite zwei Teile mit eigenem Gelenk, von hinten und von vorn zu sehen
	local teile = {}
	for seite = -1, 1, 2 do
		for teil = 1, 2 do
			for flaeche = 1, if w.still then 1 else 2 do
				table.insert(teile, { seite = seite, teil = teil, hinten = flaeche == 2, k = w.siegel({ breit = FLUEGEL[teil].breit, f = rot, h = 1.35, fein = 64, gerade = true, rang = if flaeche == (if seite == 1 then 1 else 2) or w.still then 1 else 2, malen = function(st: Stift)
					schwinge(st, teil, if flaeche == 2 then -1 else 1, haut, knochen, saum)
				end }) })
			end
		end
	end
	fleck(w, { rot, tief }, 6.8, 0.5)
	BODEN["Dämonenschwingen"](w)
	-- Hörner
	local hoerner = {}
	for seite = -1, 1, 2 do
		table.insert(hoerner, { seite = seite, s = w.strahl({ b = "", f = { C(96, 4, 14), C(206, 14, 26), C(255, 150, 100) }, breit = { 0.72, 0.03 }, h = 1.1, glut = 0.1, teile = 14, rang = 2 }), kante = w.strahl({ b = "", f = { saum, C(255, 220, 180) }, breit = { 0.12, 0.01 }, h = 1.7, teile = 14, z = 0.1, rang = 2 }) })
	end
	-- Schwanz mit Pfeilspitze
	local schwanz = w.strahl({ b = "", f = { knochen, C(150, 8, 18), rot }, breit = { 0.26, 0.1 }, h = 1.1, glut = 0.2, teile = 16, rang = 2 })
	local ader = w.strahl({ b = "", f = { saum }, breit = { 0.06, 0.03 }, h = 1.8, teile = 16, z = 0.08, rang = 3 })
	local pfeil = w.strahl({ b = "", f = { rot, C(255, 160, 110) }, breit = { 0.62, 0 }, h = 1.4, glut = 0.4, rang = 2 })
	-- Glut löst sich von den Flügeln, Flammen am Boden
	w.quelle({ b = "schein", f = { glut, rot, tief }, r = 26, l = { 0.6, 1.2 }, v = { 0.6, 2.2 }, g = { 0.26, 0.2, 0 }, gs = 0.5, d = { 0.1, 0.1, 1 }, h = 2.4, lang = { 0.3, 1 }, auf = 1.6, streu = 40, form = "Box", mass = V(7.6, 3.2, 1.2), ort = V(0, 4.2, 1.8), z = -0.4, rang = 2 })
	flammen(w, { C(255, 214, 150), glut, rot }, 5.4, 1.5, 0.45)
	glimmen(w, { C(255, 214, 150), glut, rot }, 22, 5.6, 5, 0.12, 4)
	auftritt(w, glut, rot)
	w.umriss(rot, 0.2)
	local l = w.licht(rot, 12, 1.6, V(0, 3.8, 1.8))
	local druck = welle(w, { glut, rot }, 2, 7.5, 0, 0.7, 1.3)
	local schlagNr = 0
	w.immer(function(t)
		-- drei ruhige Schläge, dann ein kräftiger
		local ph = t * 2.3
		local kraft = if floor(ph / ZWEI) % 4 == 3 then 1.55 else 1
		local s, spaet = sin(ph), sin(ph - 0.95)
		if floor(ph / ZWEI) ~= schlagNr then
			schlagNr = floor(ph / ZWEI)
			w.stoss(druck, 1)
		end
		for _, x in teile do
			local sw = 0.52 + 0.3 * s * kraft -- so weit schwingt der Arm nach hinten
			local knick = 0.34 + 0.34 * spaet * kraft
			local rechts = V(x.seite * cos(sw), 0, sin(sw))
			local lage = CF(x.seite * 0.5, 3.5 + 0.08 * s, 0.72) * W(0, 0, x.seite * (0.1 - 0.17 * spaet * kraft)) * stehend(Vector3.zero, rechts, V(0, 1, 0))
			if x.teil == 2 then lage = lage * CF(1.6, 0, 0) * W(0, 0, x.seite * knick) end
			lage = lage * CF(FLUEGEL[x.teil].mx, 0, -FLUEGEL[x.teil].my)
			w.leg(x.k, if x.hinten then lage * W(0, 0, PI) else lage)
		end
		for _, x in hoerner do
			local d = x.seite
			local von, nach = V(d * 0.52, 4.62, 0), V(d * 1.02, 6.15 + 0.04 * sin(t * 2), -0.35)
			local r0, r1 = V(d * 1.15, 0.25, 0.1), V(-d * 0.35, 1.15, -0.25)
			w.zieh(x.s, von, nach, r0, r1)
			w.zieh(x.kante, von, nach, r0, r1)
		end
		local weh = sin(t * 1.9)
		local von, ende = V(0, 1.9, 0.7), V(1.5 * weh, 1.1 + 0.35 * sin(t * 1.3), 2.9)
		local r0, r1 = V(-0.8 * weh, -1.3, 1.2), V(0.9 * weh, 1.1, 0.5)
		w.zieh(schwanz, von, ende, r0, r1)
		w.zieh(ader, von, ende, r0, r1)
		w.zieh(pfeil, ende - r1.Unit * 0.12, ende + r1.Unit * 0.62)
		w.leuchte(l, 0.9 + 0.14 * sin(t * 9) * sin(t * 5.3) + 0.25 * max(0, s))
	end)
end
-- Jeder Bodenkreis sagt an, wann er anfängt und aufhört
for name, zeichne in BODEN do
	BODEN[name] = function(w: Bauer): (number) -> ()
		w.boden(true)
		local puls = zeichne(w)
		w.boden(false)
		return puls
	end
end
-- Hat diese Aura eine Bauanleitung und einen eigenen Kreis am Boden? (für die Prüfungen)
function B.kreis(name: string): boolean return BODEN[name] ~= nil end
return B
