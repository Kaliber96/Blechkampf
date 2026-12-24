--!strict
-- Bausteine der gesprühten Wandbilder: rechnet ein Motiv (Tabelle aus GraffitiBilder1–3.luau) in eine Liste einfacher Teile um – gedrehte Rahmen,
-- Kurven, weiche Bilder und Schrift, nur Zahlen. Gemalt wird erst in Graffiti.luau. Jedes Teil trägt eine Stufe: 1 = Kern (auch auf den Leuchttafeln),
-- 2 = ab „Mittel“, 3 = nur „Hoch“. Zufall ist fest: Dasselbe Motiv sieht auf jedem Gerät gleich aus.
local Form = require(script.Parent.GraffitiForm)
local Schrift = require(script.Parent.GraffitiSchrift)

local P = {}
local max, min, abs, floor, sqrt = math.max, math.min, math.abs, math.floor, math.sqrt
local cos, sin, atan2, deg, rad, clamp = math.cos, math.sin, math.atan2, math.deg, math.rad, math.clamp

-- ---------- Plan ----------
-- a: k = Rahmen, p = Kurve, b = Bild, w = weicher Rahmen (nur sein Schatten), t = Schrift. Maße in Motiv-Einheiten.
export type Teil = {
	a: string, st: number, x: number, y: number, b: number, h: number, r: number, f: string, d: number,
	schnitt: number?, -- k: Drehung der harten Kante (halber Rahmen)
	kante: number?, fk: string?, weit: number?, -- k: an dieser Außenkante läuft die Farbe auf weit Einheiten nach fk (Licht oder Schatten)
	ecke: number?, -- k, w: Eckenradius (−1 = ganz rund)
	f2: string?, d2: number?, winkel: number?, -- k: Verlauf der Farbe und der Durchsichtigkeit
	punkte: { { number } }?, zu: boolean?, dick: number?, -- p
	bild: string?, -- b
	weich: number?, -- w
	text: string?, schrift: string?, gr: number?, rand: number?, randf: string?, links: boolean?, -- t (links = am linken Rand ausgerichtet)
	nr: number?, -- aus welchem Baustein es kommt
	was: string?, -- aus welcher Schicht einer Gruppe: nebel, rand, schatten, saum, kontur (sonst die Farbe selbst)
	form: { number }?, -- die sichtbaren Ecken (für die Prüfung, ob alles in der Fläche liegt)
	los: boolean?, -- Spritzer: fällt weg, wenn er über die Fläche hinausragt
}
export type Motiv = { n: string, b: number, h: number, teile: { any }, farben: string?, gut: { string }?, saat: number?, px: number?, wort: string? }
export type Plan = { teile: { Teil }, zahl: { number }, motiv: Motiv, bausteine: { { any } } }

-- Lage: wohin ein Punkt der Gruppe kommt (Drehung, Größe, Spiegelung, Verschiebung)
type Lage = { a: number, b: number, c: number, d: number, x: number, y: number, mal: number, sp: number }
local GERADE: Lage = { a = 1, b = 0, c = 0, d = 1, x = 0, y = 0, mal = 1, sp = 1 }
local function ort(l: Lage, x: number, y: number): (number, number) return l.a * x + l.c * y + l.x, l.b * x + l.d * y + l.y end
local function winkelIn(l: Lage, grad: number): number
	local w = rad(grad)
	return deg(atan2(l.b * cos(w) + l.d * sin(w), l.a * cos(w) + l.c * sin(w)))
end
local function lageMit(l: Lage, t: any): Lage
	if not (t.x or t.y or t.dreh or t.mal or t.spiegel) then return l end
	local w, m, s = rad(t.dreh or 0), t.mal or 1, if t.spiegel then -1 else 1
	local a, b, c, d = cos(w) * m * s, sin(w) * m * s, -sin(w) * m, cos(w) * m
	local x, y = ort(l, t.x or 0, t.y or 0)
	return { a = l.a * a + l.c * b, b = l.b * a + l.d * b, c = l.a * c + l.c * d, d = l.b * c + l.d * d, x = x, y = y, mal = l.mal * m, sp = l.sp * s }
end

-- Womit ein Baustein gerade gemalt wird: Farbe und Zuwachs nach außen (Kontur, Schatten), Verschiebung, Stufe
type Auftrag = { w: number, s: number, f: string?, dx: number, dy: number, st: number, wechsel: number, fuell: boolean, hof: number?, d: number? } -- w = Kontur, s = Saum darum, hof = weicher Sprührand (nur er wird gemalt)
P.zufall = Form.zufall
P.LICHT = { -0.5, -0.87 } -- von hier kommt das Licht auf allen Bildern: von links oben

local aus: { Teil } = {}
local feld = { 100, 100 } -- Breite und Höhe des Motivs, das gerade entsteht
local zufall: () -> number = Form.zufall(1)
local function zwischen(a: number, b: number): number return a + (b - a) * zufall() end

local schicht: string? = nil -- welche Schicht einer Gruppe gerade gemalt wird
local function gib(t: Teil)
	t.was = schicht
	table.insert(aus, t)
end
local function rahmen(x: number, y: number, b: number, h: number, r: number, f: string, d: number, st: number, mehr: { [string]: any }?): Teil
	local t: Teil = { a = "k", st = st, x = x, y = y, b = b, h = h, r = r, f = f, d = d }
	if mehr then
		for k, v in mehr do (t :: any)[k] = v end
	end
	gib(t)
	return t
end
type Volumen = { weit: number, hell: string, dunkel: string }
local function stuecke(l: { Form.Stueck }, f: string, d: number, st: number, unruhe: number?, vol: Volumen?)
	for _, s in l do
		local farbe = f
		if unruhe then
			local u = floor((zufall() - 0.5) * 2 * unruhe * 100 + 0.5)
			if u ~= 0 then farbe = f .. (if u > 0 then "+" .. u else "-" .. -u) end
		end
		local t: Teil = { a = "k", st = st, x = s.x, y = s.y, b = s.b, h = s.h, r = s.r, f = farbe, d = d, schnitt = s.schnitt }
		if vol and s.kante then -- Kante zum Licht heller, Kante im Schatten dunkler: Das gibt der Fläche Volumen und kostet kein Teil
			local w = rad(s.r + s.kante)
			local hell = cos(w) * P.LICHT[1] + sin(w) * P.LICHT[2]
			-- Der Verlauf muss im Stück selbst auslaufen, sonst endet er mit einer harten Kante mitten in der Fläche
			local k = rad(s.kante)
			local platz = min(s.b / max(1e-6, abs(cos(k))), s.h / max(1e-6, abs(sin(k)))) * (if s.schnitt then 0.5 else 1)
			local weit = min(vol.weit * min(1, 0.4 + abs(hell)), platz * 0.96)
			if abs(hell) > 0.2 and weit > vol.weit * 0.3 then t.kante, t.fk, t.weit = s.kante, if hell > 0 then vol.hell else vol.dunkel, weit end
		end
		gib(t)
	end
end
local function volumen(b: any, l: Lage, f: string): Volumen?
	local v = b.volumen
	if not v then return nil end
	return { weit = v * l.mal, hell = b.hell or f .. "+45", dunkel = b.dunkel or f .. "-55" }
end
-- Kurve durch Punkte (schon in Motiv-Koordinaten); höchstens 60 Stützpunkte
local function pfad(p: { number }, dick: number, f: string, d: number, st: number, zu: boolean?, eckig: boolean?)
	local q = Form.ausduennen(p, if eckig then 100 else 60)
	local l = Form.griffe(q, zu)
	if eckig then
		for _, x in l do x[3], x[4] = 0, 0 end
	end
	gib({ a = "p", st = st, x = 0, y = 0, b = 0, h = 0, r = 0, f = f, d = d, punkte = l, dick = dick, zu = zu == true })
end
local function scheibe(x: number, y: number, r: number, f: string, d: number, st: number) rahmen(x, y, r * 2, r * 2, 0, f, d, st, { ecke = -1 }) end
local function schleifen(b: any, l: Lage): { Form.Schleife }
	local s: { Form.Schleife } = {}
	local function eine(p: { number })
		local q = {}
		for i = 1, #p - 1, 2 do
			local x, y = ort(l, p[i], p[i + 1])
			table.insert(q, x)
			table.insert(q, y)
		end
		table.insert(s, q)
	end
	eine(b[2])
	for _, p in b.loecher or {} do eine(p) end
	return Form.richten(s)
end
-- Schlagschatten als Block: die Form und alles, worüber sie beim Verschieben um (sx, sy) wischt
local function block(p: Form.Schleife, sx: number, sy: number): Form.Schleife
	local n = #p // 2
	local vorn: { boolean } = {}
	for i = 1, n do
		local j = i % n + 1
		vorn[i] = (p[j * 2] - p[i * 2]) * sx - (p[j * 2 - 1] - p[i * 2 - 1]) * sy > 0
	end
	local q: Form.Schleife = {}
	local function dazu(x: number, y: number)
		table.insert(q, x)
		table.insert(q, y)
	end
	for i = 1, n do
		local x, y = p[i * 2 - 1], p[i * 2]
		local a, b = vorn[(i - 2) % n + 1], vorn[i]
		if a and b then
			dazu(x + sx, y + sy)
		elseif a then
			dazu(x + sx, y + sy)
			dazu(x, y)
		elseif b then
			dazu(x, y)
			dazu(x + sx, y + sy)
		else
			dazu(x, y)
		end
	end
	return q
end
local function luft(): number return 0.08 end

-- Saum um ein Vieleck, sparsam: eine dicke Linie auf dem Umriss (die Mitte verdeckt später die Kontur) und je scharfer Ecke ein Dreieck für die Spitze
local function saumlinie(p: Form.Schleife, r: number, f: string, st: number)
	pfad(p, r * 2, f, 0, st, true, true)
	local n = #p // 2
	for i = 1, n do
		local v, w = (i - 2) % n + 1, i % n + 1
		local x, y = p[i * 2 - 1], p[i * 2]
		local ux, uy, vx, vy = x - p[v * 2 - 1], y - p[v * 2], p[w * 2 - 1] - x, p[w * 2] - y
		local lu, lv = max(1e-6, sqrt(ux * ux + uy * uy)), max(1e-6, sqrt(vx * vx + vy * vy))
		ux, uy, vx, vy = ux / lu, uy / lu, vx / lv, vy / lv
		local kreuz, punkt = ux * vy - uy * vx, ux * vx + uy * vy
		if kreuz <= 0.02 or punkt > -0.03 then continue end -- nur Ecken unter 88 Grad, die nach außen zeigen
		local a = min(r * sqrt((1 - punkt) / (1 + punkt + 1e-6)), r * 3) -- so weit steht die Spitze über die Ecke hinaus (a = r / tan(halber Winkel))
		-- Gegenseite im rechtwinkligen Dreieck: Die lange Seite läuft genau durch den Rand der nächsten Linie, so entsteht keine Stufe.
		-- Weiter als diese Linie reicht, darf sie nicht gehen (sonst sticht sie an der nächsten Ecke heraus)
		local fuss = sqrt(max(0, (lv * 0.9) ^ 2 - (r * kreuz) ^ 2)) + r * (1 - punkt)
		local quer = min((a + 0.15) * r * (1 - punkt) / max(1e-6, a - r * kreuz), fuss)
		local mx, my = x + ux * a + uy * r, y + uy * a - ux * r -- Spitze
		local bx, by = mx - ux * (a + 0.15), my - uy * (a + 0.15)
		stuecke((Form.zerlegen({ { mx, my, bx, by, bx - uy * quer, by + ux * quer } }, 0.03)), f, 0, st)
	end
end

-- Linie für den weichen Sprührand: An scharfen Spitzen endete eine dicke Linie mit zwei stumpfen Ohren neben der Spitze.
-- Darum wird sie dort zurückgenommen, bis die Form breit genug ist, sie zu verdecken: Der Rand läuft zur Spitze hin schmal aus
local function randlinie(p: { number }, hof: number): { number }
	local q = table.clone(p)
	local n = #p // 2
	local s = if Form.flaeche(p) > 0 then 1 else -1
	for i = 1, n do
		local v, w = (i - 2) % n + 1, i % n + 1
		local x, y = p[i * 2 - 1], p[i * 2]
		local ux, uy, vx, vy = x - p[v * 2 - 1], y - p[v * 2], p[w * 2 - 1] - x, p[w * 2] - y
		local lu, lv = max(1e-6, sqrt(ux * ux + uy * uy)), max(1e-6, sqrt(vx * vx + vy * vy))
		ux, uy, vx, vy = ux / lu, uy / lu, vx / lv, vy / lv
		local punkt = ux * vx + uy * vy
		if (ux * vy - uy * vx) * s <= 0 or punkt > -0.2 then continue end -- stumpf oder nach innen
		local mx, my = vx - ux, vy - uy -- von der Spitze in die Form hinein
		local lm = max(1e-6, sqrt(mx * mx + my * my))
		local weg = min(hof * sqrt((1 - punkt) / (1 + punkt + 1e-6)), lu * 0.6, lv * 0.6)
		q[i * 2 - 1], q[i * 2] = x + mx / lm * weg, y + my / lm * weg
	end
	return q
end

local winkel: { [string]: { number } } = {} -- je Form: in diesen Richtungen lässt sie sich sparsam zerlegen
local function vieleck(s: { Form.Schleife }, f: string, d: number, A: Auftrag, b: any, l: Lage)
	if #s == 0 then return end
	local kenn = string.format("%d %.2f %.2f %.2f", #s[1], s[1][1], s[1][2], s[1][3])
	if A.s > 0 and not A.hof and A.dx == 0 and A.dy == 0 then
		for i, p in s do
			if i == 1 or abs(Form.flaeche(p)) > (A.w + A.s) ^ 2 * 9 then saumlinie(p, A.w + A.s, f, A.st) end
		end
		return
	end
	local gut = winkel[kenn]
	if not gut then
		local _, g = Form.zerlegen(s, luft())
		gut = g
		winkel[kenn] = g
	end
	if A.w + A.s > 0 then
		local q: { Form.Schleife } = {}
		for i, p in s do -- je Kante eine eigene Dicke, in jeder Lage dieselbe: So bleibt der Saum überall sichtbar
			local z = Form.zufall(floor(abs(p[1] * 130 + p[2] * 70)) + #p)
			local neu = Form.umriss(p, function(): number
				local a, c = z() * 2 - 1, z() * 2 - 1
				return A.w * (1 + A.wechsel * a) + A.s * (1 + A.wechsel * 0.6 * c)
			end, b.spitz)
			if i == 1 or Form.flaeche(neu) < -2 then table.insert(q, neu) end -- fast zugelaufene Löcher ganz schließen
		end
		s = q
	end
	if A.dx ~= 0 or A.dy ~= 0 then
		local q: { Form.Schleife } = {}
		for i, p in s do q[i] = block(p, A.dx, A.dy) end
		s = q
	end
	if A.hof then -- weicher Rand: eine durchsichtige Linie rund um den Umriss, darüber kommt die Form
		for i, p in s do
			if i == 1 then pfad(randlinie(p, A.hof), A.hof * 2, f, d, A.st, true, true) end
		end
		return
	elseif not A.fuell then
		local q = Form.zerlegen(s, luft(), nil, nil, gut)
		stuecke(q, f, d, A.st)
		return
	end
	local vol = volumen(b, l, f)
	local q = Form.zerlegen(s, luft(), nil, nil, gut)
	stuecke(q, f, d, A.st, b.unruhe, vol)
	-- Einlagen: andersfarbige Flächen, die genau am Rand der Form enden (Zacken, Streifen, Glanz); innen = so weit bleiben sie vom Rand weg
	for _, e in b.einlage or {} do
		local innen = s
		if e.innen then
			innen = {}
			for i, p in s do innen[i] = Form.umriss(p, function(): number return -e.innen * l.mal end, 2) end
		end
		local farbe = e.f or "neben"
		local stueck = Form.zerlegen(innen, luft(), if e[1] then schleifen({ "vieleck", e[1] }, l) else nil, nil, gut)
		stuecke(stueck, farbe, e.d or d, max(A.st, e.st or 1), nil, if e.volumen == false or not (e.volumen or b.volumen) then nil else volumen({ volumen = e.volumen or b.volumen, hell = e.hell, dunkel = e.dunkel }, l, farbe))
	end
end

-- Zug mit wechselnder Dicke: je zwei Kurven (linker und rechter Rand) von halber Breite; wo der Zug dünner wird, übernehmen dünnere Kurven; die Enden sind Dreiecke
type Bahn = { q: { number }, h: { number }, rx: { number }, ry: { number }, m: number, hoch: number }
local function bahn(p: { number }, w: { number }, plus: number): Bahn
	local n = #p // 2
	local q, dick = Form.abtasten(p, clamp(floor(40 / (n - 1)), 3, 12), false, w)
	local m = #dick
	local h: { number }, rx: { number }, ry: { number } = {}, {}, {}
	local hoch = 0
	local lang: { number } = { 0 }
	for i = 2, m do lang[i] = lang[i - 1] + sqrt((q[i * 2 - 1] - q[i * 2 - 3]) ^ 2 + (q[i * 2] - q[i * 2 - 2]) ^ 2) end
	for i = 1, m do
		local p1 = plus
		if plus > 0 then -- an spitzen Enden läuft auch die Kontur spitz zu
			if dick[1] < 0.8 then p1 = min(p1, plus * (0.4 + lang[i] / (plus * 9 + 1))) end
			if dick[m] < 0.8 then p1 = min(p1, plus * (0.4 + (lang[m] - lang[i]) / (plus * 9 + 1))) end
		end
		h[i] = dick[i] / 2 + p1
		hoch = max(hoch, h[i])
		rx[i], ry[i] = Form.richtung(q, i)
	end
	return { q = q, h = h, rx = rx, ry = ry, m = m, hoch = hoch }
end
local function seite(b: Bahn, i: number, versatz: number, ab: { number }, dx: number, dy: number)
	table.insert(ab, b.q[i * 2 - 1] - b.ry[i] * versatz + dx)
	table.insert(ab, b.q[i * 2] + b.rx[i] * versatz + dy)
end
local STUFUNG = 0.6 -- jede dünnere Kurve ist 0,6-mal so dick: Die Abschnitte greifen übereinander, sonst klaffen Löcher
local function zug(b: Bahn, f: string, d: number, st: number, plus: number, dx: number, dy: number)
	local q, h, rx, ry, m = b.q, b.h, b.rx, b.ry, b.m
	local t = b.hoch * 1.05 -- an der dicksten Stelle greifen linke und rechte Kurve übereinander
	local spitz = max(0.3, b.hoch * 0.06, plus * 0.55)
	local letzte = t
	while true do
		local i = 1
		while i <= m do
			if h[i] < t / 2 then
				i += 1
				continue
			end
			local j = i
			while j < m and h[j + 1] >= t / 2 do j += 1 end
			if j > i then
				local l, r = {}, {}
				local breit = 0
				for k = i, j do
					seite(b, k, h[k] - t / 2, l, dx, dy)
					seite(b, k, t / 2 - h[k], r, dx, dy)
					breit = max(breit, h[k] - t / 2)
				end
				if breit < t * 0.06 then
					pfad(l, t + breit, f, d, st)
				else
					pfad(l, t, f, d, st)
					pfad(r, t, f, d, st)
				end
			end
			i = j + 1
		end
		letzte = t
		t *= STUFUNG
		if t / 2 < spitz then break end
		-- Ist der Rest bis zu beiden Enden schon fast gerade, übernimmt ihn die Spitze (ein Dreieck statt vieler Kurven)
		local gerade = true
		for ende = 1, 2 do
			local e, s = if ende == 1 then 1 else m, if ende == 1 then 1 else -1
			local a = e
			while a + s >= 1 and a + s <= m and h[a] < letzte / 2 do a += s end
			local x0, y0, x1, y1 = q[a * 2 - 1], q[a * 2], q[e * 2 - 1], q[e * 2]
			local l = max(1e-6, sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2))
			local k = a
			while k ~= e do
				local ab = abs((q[k * 2 - 1] - x0) * (y1 - y0) - (q[k * 2] - y0) * (x1 - x0)) / l
				local soll = h[a] + (h[e] - h[a]) * (abs(k - a) / max(1, abs(e - a)))
				if ab + abs(h[k] - soll) * 0.7 > max(0.3, letzte * 0.13) then gerade = false end
				k -= s
			end
		end
		if gerade then break end
	end
	-- Spitzen: von der Stelle, an der die dünnste Kurve anfängt, bis zum Ende
	for ende = 1, 2 do
		local e = if ende == 1 then 1 else m
		local s = if ende == 1 then 1 else -1
		local i = e
		while i + s >= 1 and i + s <= m and h[i] < letzte / 2 do i += s end
		local halb = max(h[i], letzte / 2)
		local lang = plus * 3.2
		if h[e] - plus > 0.5 + plus * 0.2 then
			if plus > 0 then -- stumpfes Ende: Kontur auch davor
				rahmen(q[e * 2 - 1] - rx[e] * s * plus / 2 + dx, q[e * 2] - ry[e] * s * plus / 2 + dy, plus * 1.1, h[e] * 2, deg(atan2(ry[e], rx[e])), f, d, st)
			end
			continue
		end
		local x, y = q[i * 2 - 1] + rx[i] * s * 0.3 + dx, q[i * 2] + ry[i] * s * 0.3 + dy
		local tx, ty = q[e * 2 - 1] - rx[e] * s * lang + dx, q[e * 2] - ry[e] * s * lang + dy
		if (tx - x) ^ 2 + (ty - y) ^ 2 < 0.09 then continue end
		stuecke((Form.zerlegen({ { x - ry[i] * halb, y + rx[i] * halb, x + ry[i] * halb, y - rx[i] * halb, tx, ty } }, 0.05)), f, d, st)
	end
end

local malen: any = nil -- unten: ruft den Baustein nach seinem Namen auf

local BAU: { [string]: (any, Lage, Auftrag, string, number) -> () } = {}
-- Formen, die eine Kontur und einen Schatten bekommen können
local FORM: { [string]: boolean } = { klecks = true, vieleck = true, kreis = true, oval = true, kapsel = true, kasten = true, kurve = true, zug = true, form = true, zaehne = true, wort = true, schriftzug = true, laeufer = true, gruppe = true }

-- ---------- Flächen ----------
BAU.vieleck = function(b: any, l: Lage, A: Auftrag, f: string, d: number) vieleck(schleifen(b, l), f, d, A, b, l) end
BAU.kreis = function(b: any, l: Lage, A: Auftrag, f: string, d: number)
	local x, y = ort(l, b[2], b[3])
	local r = b[4] * l.mal + A.w + A.s + (A.hof or 0)
	if A.dx ~= 0 or A.dy ~= 0 then
		local lang = sqrt(A.dx * A.dx + A.dy * A.dy)
		rahmen(x + A.dx / 2, y + A.dy / 2, lang + r * 2, r * 2, deg(atan2(A.dy, A.dx)), f, d, A.st, { ecke = -1 })
	else
		rahmen(x, y, r * 2, r * 2, winkelIn(l, 0), f, d, A.st, { ecke = -1, f2 = if A.fuell then b.f2 else nil, winkel = b.winkel, d2 = if A.fuell then b.d2 else nil })
	end
end
BAU.kapsel = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- x1, y1, x2, y2, Dicke; flach = gerade Enden
	local x0, y0 = ort(l, b[2], b[3])
	local x1, y1 = ort(l, b[4], b[5])
	local plus = A.w + A.s + (A.hof or 0)
	local w = b[6] * l.mal + plus * 2
	local dx, dy = x1 - x0, y1 - y0
	local lang = sqrt(dx * dx + dy * dy) + (if b.flach then plus * 2 else w)
	for i = 1, if A.dx ~= 0 or A.dy ~= 0 then 2 else 1 do
		rahmen((x0 + x1) / 2 + A.dx / i, (y0 + y1) / 2 + A.dy / i, lang, w, deg(atan2(dy, dx)), f, d, A.st,
			{ ecke = if b.flach then nil else -1, f2 = if A.fuell then b.f2 else nil, d2 = if A.fuell then b.d2 else nil, winkel = b.winkel })
	end
end
BAU.kasten = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- Mitte x, y, Breite, Höhe, Drehung
	local x, y = ort(l, b[2], b[3])
	local plus = A.w + A.s + (A.hof or 0)
	for i = 1, if A.dx ~= 0 or A.dy ~= 0 then 2 else 1 do
		rahmen(x + A.dx / i, y + A.dy / i, b[4] * l.mal + plus * 2, b[5] * l.mal + plus * 2, winkelIn(l, b[6] or 0), f, d, A.st,
			{ ecke = if b.ecke then b.ecke * l.mal + plus else nil, f2 = if A.fuell then b.f2 else nil, d2 = if A.fuell then b.d2 else nil, winkel = b.winkel })
	end
end
BAU.oval = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- Mitte x, y, halbe Breite, halbe Höhe, Drehung: ein dicker Reif und eine Kapsel darin
	local x, y = ort(l, b[2], b[3])
	local rx, ry, w = b[4] * l.mal + A.w + A.s + (A.hof or 0), b[5] * l.mal + A.w + A.s + (A.hof or 0), winkelIn(l, b[6] or 0)
	if ry > rx then rx, ry, w = ry, rx, w + 90 end
	local dick = ry * 0.9
	local co, si = cos(rad(w)), sin(rad(w))
	local p = {}
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local ex, ey = cos(a) * (rx - dick / 2), sin(a) * (ry - dick / 2)
		table.insert(p, x + A.dx + ex * co - ey * si)
		table.insert(p, y + A.dy + ex * si + ey * co)
	end
	pfad(p, dick, f, d, A.st, true)
	rahmen(x + A.dx, y + A.dy, max(ry * 0.8, (rx - ry * 0.55) * 2), ry * 0.9, w, f, d, A.st, { ecke = -1 })
end
-- Glatte geschlossene Form: Die Kurve macht den sauberen Rand, ein grobes Vieleck füllt die Mitte
BAU.form = function(b: any, l: Lage, A: Auftrag, f: string, d: number)
	local p = {}
	for i = 1, #b[2] - 1, 2 do
		local x, y = ort(l, b[2][i], b[2][i + 1])
		table.insert(p, x + A.dx)
		table.insert(p, y + A.dy)
	end
	local plus = A.w + A.s + (A.hof or 0)
	if plus > 0 then
		pfad(p, plus * 2, f, d, A.st, true)
		if A.dx ~= 0 or A.dy ~= 0 then
			local q = {}
			for i = 1, #p, 2 do q[i], q[i + 1] = p[i] - A.dx / 2, p[i + 1] - A.dy / 2 end
			pfad(q, plus * 2, f, d, A.st, true)
		end
		return
	end
	if Form.flaeche(p) < 0 then
		local q = {}
		for i = #p - 1, 1, -2 do
			table.insert(q, p[i])
			table.insert(q, p[i + 1])
		end
		p = q
	end
	local dick = (b.rand or 3) * l.mal
	local fein = Form.abtasten(p, 3, true)
	local innen = Form.umriss(fein, function(): number return -dick / 2 end, 1.4)
	local grob = Form.umriss(Form.sauber(Form.abtasten(p, 2, true)), function(): number return -dick / 2 end, 1.4)
	-- ohne Volumen: Der Verlauf endete am groben Vieleck und sähe aus wie eine Insel in der Fläche
	vieleck({ grob }, f, d, { w = 0, s = 0, f = nil, dx = 0, dy = 0, st = A.st, wechsel = 0, fuell = true }, { unruhe = b.unruhe, einlage = b.einlage }, l)
	pfad(innen, dick, f, d, A.st, true)
end
BAU.zaehne = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- { x0, y0, x1, y1 }, Anzahl, Länge: eine Reihe Zähne oder Stacheln auf einer Linie, Spitzen links der Laufrichtung (lang < 0: rechts)
	local q = b[2]
	local n, lang = b[3], b[4]
	local dx, dy = q[3] - q[1], q[4] - q[2]
	local l0 = max(1e-6, sqrt(dx * dx + dy * dy))
	local ux, uy = dx / l0, dy / l0
	local fuss = b.fuss or 0.6
	local z = Form.zufall((b.saat or 1) * 31 + n)
	local streu, schraeg = b.streu or 0.35, b.schraeg or 0.15
	local p = {}
	local function dazu(s: number, t: number)
		table.insert(p, q[1] + ux * s + uy * t)
		table.insert(p, q[2] + uy * s - ux * t)
	end
	local fu = if lang < 0 then -fuss else fuss
	for i = 0, n - 1 do
		dazu((i + 0.02) * l0 / n, 0)
		dazu((i + 0.5 + (z() - 0.5) * 2 * schraeg) * l0 / n, lang * (1 + (z() * 2 - 1) * streu))
	end
	dazu(l0, 0)
	dazu(l0, -fu)
	dazu(0, -fu)
	vieleck(schleifen({ "vieleck", p }, l), f, d, A, b, l)
end
-- Klecks: ein Schlag Farbe mit Zacken nach allen Seiten, an den Spitzen hängen Tropfen
BAU.klecks = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- x, y, Radius, Zahl der Zacken
	local r, n = b[4], b[5] or 9
	local z = Form.zufall((b.saat or 1) * 53 + n)
	local p, spitzen = {}, {}
	for i = 0, n * 2 - 1 do
		local w = (i + (z() - 0.5) * 0.7) / (n * 2) * math.pi * 2
		local e = r * (if i % 2 == 0 then 0.62 + 0.5 * z() else 0.34 + 0.12 * z())
		local x, y = b[2] + cos(w) * e, b[3] + sin(w) * e * (b.flach or 0.85)
		table.insert(p, x)
		table.insert(p, y)
		if i % 2 == 0 then table.insert(spitzen, { x, y, w }) end
	end
	vieleck(schleifen({ "vieleck", p }, l), f, d, A, b, l)
	for i, s in spitzen do
		local g = r * (0.05 + 0.07 * z())
		local weg = r * (0.02 + 0.2 * z() * (i % 2))
		local x, y = ort(l, s[1] + cos(s[3]) * weg, s[2] + sin(s[3]) * weg)
		if A.dx == 0 and A.dy == 0 and not A.hof then scheibe(x, y, g * l.mal + A.w + A.s, f, d, if i % 2 == 0 then max(A.st, 3) else A.st) end
	end
end

-- ---------- Linien ----------
BAU.kurve = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- Punkte, Dicke
	local p = {}
	for i = 1, #b[2] - 1, 2 do
		local x, y = ort(l, b[2][i], b[2][i + 1])
		table.insert(p, x + A.dx)
		table.insert(p, y + A.dy)
	end
	local dick = b[3] * l.mal
	local n = #p // 2
	local plus = A.w + A.s + (A.hof or 0)
	if b.rund == false and plus > 0 and not b.zu then -- gerade Enden: die Kontur steht auch dort über
		local ax, ay = Form.richtung(p, 1)
		local bx, by = Form.richtung(p, n)
		p[1], p[2], p[n * 2 - 1], p[n * 2] = p[1] - ax * plus, p[2] - ay * plus, p[n * 2 - 1] + bx * plus, p[n * 2] + by * plus
	end
	local weich = b.weich
	if weich and A.fuell then -- weicher Rand wie aus der Dose: zwei breitere, durchsichtige Züge darunter
		pfad(p, dick + weich * 2.6, f, 0.86, max(A.st, 2), b.zu, b.eckig)
		pfad(p, dick + weich * 1.2, f, 0.6, max(A.st, 2), b.zu, b.eckig)
	end
	pfad(p, dick + plus * 2, f, d, A.st, b.zu, b.eckig)
	if b.rund ~= false and not b.zu then
		scheibe(p[1], p[2], dick / 2 + plus, f, d, A.st)
		scheibe(p[n * 2 - 1], p[n * 2], dick / 2 + plus, f, d, A.st)
	end
	if b.eckig and dick + plus * 2 > 1.2 then -- an den Knicken eine Scheibe, damit nichts klafft
		for i = if b.zu then 1 else 2, if b.zu then n else n - 1 do scheibe(p[i * 2 - 1], p[i * 2], dick / 2 + plus, f, d, A.st) end
	end
end
BAU.zug = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- { x, y, Dicke, x, y, Dicke, … }; zacken = { Zahl, Länge }: Widerhaken an den Rändern
	local p, w = {}, {}
	for i = 1, #b[2] - 2, 3 do
		local x, y = ort(l, b[2][i], b[2][i + 1])
		table.insert(p, x)
		table.insert(p, y)
		table.insert(w, b[2][i + 2] * l.mal)
	end
	if #w < 2 then return end
	local plus = A.w + A.s + (A.hof or 0)
	if A.hof then
		local hof: number = A.hof
		local g = bahn(p, w, A.w + A.s)
		local a, e = 1, g.m -- an den Spitzen hört der Rand auf, wo ihn der Zug gerade noch verdeckt (sonst endet er dort stumpf und breit)
		while a < e - 3 and g.h[a] < hof * 0.95 do a += 1 end
		while e > a + 3 and g.h[e] < hof * 0.95 do e -= 1 end
		local wo: { [number]: number } = { [a] = 0 }
		for k = a + 1, e do wo[k] = wo[k - 1] + sqrt((g.q[k * 2 - 1] - g.q[k * 2 - 3]) ^ 2 + (g.q[k * 2] - g.q[k * 2 - 2]) ^ 2) end
		local function ab(k: number): number -- und davor wird er allmählich schmal
			local t = 1
			if a > 1 then t = min(t, wo[k] / (hof * 5)) end
			if e < g.m then t = min(t, (wo[e] - wo[k]) / (hof * 5)) end
			return g.h[k] - hof * (1 - t)
		end
		local r, lang = {}, (A.w + A.s) * 1.9
		for k = a, e do seite(g, k, ab(k), r, 0, 0) end
		if e == g.m then
			table.insert(r, g.q[e * 2 - 1] + g.rx[e] * lang)
			table.insert(r, g.q[e * 2] + g.ry[e] * lang)
		end
		for k = e, a, -1 do seite(g, k, -ab(k), r, 0, 0) end
		if a == 1 then
			table.insert(r, g.q[1] - g.rx[1] * lang)
			table.insert(r, g.q[2] - g.ry[1] * lang)
		end
		pfad(r, hof * 2, f, d, A.st, true, true)
		return
	end
	local z = b.zacken
	if z then -- Splitter: lange Nadeln, die schräg aus dem Zug herausreißen; der Fuß steckt im Zug, darum reicht je Nadel ein rechtwinkliges Dreieck
		local grund = bahn(p, w, 0)
		local r = Form.zufall((b.saat or 1) * 71 + floor(abs(p[1] * 3 + p[2])))
		for i = 1, z[1] do
			local k = clamp(floor(grund.m * (0.14 + 0.72 * (i - 0.5 + (r() - 0.5) * 0.8) / z[1]) + 0.5), 2, grund.m - 1)
			local s = if (i % 2 == 0) == (b.saat ~= 2) then 1 else -1
			local vor = if r() < (z[3] or 0.25) then -1 else 1 -- die meisten zeigen in die Richtung des Zuges
			local lang = z[2] * l.mal * (0.6 + 0.7 * r())
			local fuss = lang * (0.24 + 0.12 * r())
			local w1 = atan2(grund.ry[k], grund.rx[k]) + (if vor > 0 then 0 else math.pi)
			local seite1 = s * vor
			w1 += rad(20 + 18 * r()) * seite1
			local ux, uy = cos(w1), sin(w1) -- Richtung der Nadel
			local nx, ny = -uy * seite1, ux * seite1 -- nach außen
			local rand = grund.h[k]
			local x, y = grund.q[k * 2 - 1] - grund.ry[k] * s * rand * 0.55 + A.dx, grund.q[k * 2] + grund.rx[k] * s * rand * 0.55 + A.dy
			local ax, ay = x + nx * (rand * 0.1 + fuss * 0.5 + plus), y + ny * (rand * 0.1 + fuss * 0.5 + plus)
			local g, ll = fuss + plus * 2.1, lang + rand * 0.6 + plus * 2.6
			stuecke((Form.zerlegen({ { ax, ay, ax + ux * ll, ay + uy * ll, ax - nx * g, ay - ny * g } }, 0.05)), f, d, A.st)
		end
	end
	zug(bahn(p, w, plus), f, d, A.st, plus, A.dx, A.dy)
	if A.fuell and b.volumen then -- Licht auf der einen, Schatten auf der anderen Seite
		local g = bahn(p, w, 0)
		local dick = g.hoch * 0.5
		for i = 1, 2 do
			local r = {}
			local s = if i == 1 then 1 else -1
			local hell = 0
			for k = 1, g.m do
				if g.h[k] > dick * 0.9 then
					seite(g, k, (g.h[k] - dick / 2 - g.hoch * 0.06) * s, r, 0, 0)
					hell += -g.ry[k] * s * P.LICHT[1] + g.rx[k] * s * P.LICHT[2]
				end
			end
			if #r >= 6 then pfad(r, dick, if hell > 0 then b.hell or f .. "+45" else b.dunkel or f .. "-45", d, max(A.st, 2)) end
		end
	end
end
BAU.laeufer = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- x, y, Länge, Dicke; n und breit = mehrere nebeneinander, neigung = Höhenunterschied von links nach rechts
	if A.hof then return end
	local z = Form.zufall((b.saat or 1) * 17 + floor(abs(b[2] * 3 + b[3])))
	local n = b.n or 1
	local plus = A.w + A.s + (A.hof or 0)
	for i = 1, n do
		local anteil = if n > 1 then (i - 0.5 + (z() - 0.5) * 0.7) / n - 0.5 else 0
		local x, y = ort(l, b[2] + anteil * (b.breit or 0), b[3] + anteil * (b.neigung or 0))
		local lang = b[4] * l.mal * (if n > 1 then 0.3 + 0.7 * z() else 1)
		local w = b[5] * l.mal * (if n > 1 then 0.65 + 0.5 * z() else 1)
		local st = if n > 2 and i % 2 == 0 then max(A.st, 3) else A.st
		x, y = x + A.dx, y + A.dy
		local an = 0
		if b.ansatz ~= false then -- er kommt mitten aus der Farbe: oben wird er erst nach und nach sichtbar, seine Kontur noch etwas später
			local weich = min(w * 1.4, (lang - w) * 0.35)
			an = if A.fuell then weich else weich * 2
			rahmen(x, y + an - weich / 2, w + plus * 2, weich + 0.05, 0, f, 1, st, { d2 = 0, winkel = 90 })
		end
		rahmen(x, y + (an + lang - w) / 2, w + plus * 2, lang - w - an, 0, f, d, st)
		rahmen(x, y + lang - w * 0.95, w * 1.6 + plus * 2, w * 2.1 + plus * 2, 0, f, d, st, { ecke = -1 })
		if A.fuell and w > 0.7 then rahmen(x - w * 0.3, y + lang - w * 1.1, w * 0.36, w * 0.8, 0, b.glanz or "licht", 0.2, 3, { ecke = -1 }) end
	end
end

-- ---------- Schrift ----------
BAU.wort = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- Text, x, y (Mitte), Höhe der Schrift
	local x, y = ort(l, b[3], b[4])
	local w = winkelIn(l, b.dreh or 0)
	local gr = b[5] * l.mal
	-- So groß sieht man das Wort ungefähr (für die Prüfung, ob alles in der Fläche liegt); der Rahmen selbst ist größer, damit nichts umbricht
	local hb, hh = gr * 0.25 * #b[2], gr * 0.38
	local co, si = cos(rad(w)), sin(rad(w))
	local form = {}
	for _, e in { { -hb, -hh }, { hb, -hh }, { hb, hh }, { -hb, hh } } do
		table.insert(form, x + e[1] * co - e[2] * si)
		table.insert(form, y + e[1] * si + e[2] * co)
	end
	for i = 1, if A.dx ~= 0 or A.dy ~= 0 then 2 else 1 do
		gib({ a = "t", st = A.st, x = x + A.dx / i, y = y + A.dy / i, b = gr * (0.75 * #b[2] + 1), h = gr * 1.3, r = w, f = f, d = d, text = b[2], schrift = b.schrift or "Bangers", gr = gr, rand = A.w + A.s + (A.hof or 0), randf = f, form = form })
	end
end
-- Wort aus kantigen Buchstaben (GraffitiSchrift.luau): beliebig groß, schräg und aus der Reihe
BAU.schriftzug = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- Text, x, y (Mitte), Höhe
	for i, z in Schrift.setzen(b[2], b[3], b[4], b[5], b) do
		local s: { Form.Schleife } = {}
		for _, p in z do
			local q = {}
			for j = 1, #p, 2 do
				local x, y = ort(l, p[j], p[j + 1])
				table.insert(q, x)
				table.insert(q, y)
			end
			table.insert(s, q)
		end
		local farbe = f
		if A.fuell and b.bunt and i % 2 == 0 then farbe = b.bunt end
		vieleck(Form.richten(s), farbe, d, A, b, l)
	end
end

-- ---------- Sprühdose: Nebel, Hauch, Spritzer ----------
-- Tupfen: Hunderte Tröpfchen aus den Punkten einer Schrift, aber nur EIN Teil. (x, y) = Mitte, b × h = Feld, gr = Höhe einer Zeile (ein Tröpfchen ist rund
-- 0,15-mal so groß), dicht(u, v) = wie wahrscheinlich dort eins sitzt (von der Mitte aus gezählt). reihe(v) wird vor jeder Zeile gerufen und sagt, von
-- welchem bis zu welchem u in dieser Zeile überhaupt etwas sitzen kann (von > bis: nichts) – der Rest wird übersprungen
local PUNKT = { ".", "\u{B7}", "\u{2D9}" } -- drei Höhen: So sieht man keine Zeilen
local SPALTE = 0.209 -- so breit ist ein Leerzeichen der Schrift FredokaOne, gemessen an ihrer Zeilenhöhe
local function tupfen(x: number, y: number, b: number, h: number, dreh: number, gr: number, f: string, d: number, st: number, dicht: (number, number) -> number, reihe: (number) -> (number, number))
	local sp = gr * SPALTE
	local n, m = clamp(floor(h / gr), 3, 60), clamp(floor(b / sp), 4, 300)
	local c, s = cos(rad(dreh)), sin(rad(dreh))
	local zeilen = {}
	local l: number, re: number = x, x
	local o: number, un: number = y, y
	for i = 1, n do
		local v = (i - 0.5 - n / 2) * gr
		local t: { string } = {}
		local letzter = 0
		local u0, u1 = reihe(v)
		local von: number, bis: number = 1, 0
		if u0 <= u1 then
			von = max(1, floor(u0 / sp + 0.5 + m / 2))
			bis = min(m, floor(u1 / sp + 0.5 + m / 2) + 1)
		end
		for j = von, bis do
			local u = (j - 0.5 - m / 2) * sp
			local w = dicht(u, v)
			local da = w > 0 and zufall() < w
			if da then
				-- Außerhalb der Fläche bleibt es leer: Der Staub soll nicht über ein Fenster nebenan rieseln
				local px, py = x + u * c - v * s, y + u * s + v * c
				da = px > 1 and py > 1 and px < feld[1] - 1 and py < feld[2] - 1
				if da then
					l = min(l, px)
					re = max(re, px)
					o = min(o, py)
					un = max(un, py)
					letzter = j
				end
			end
			t[j - von + 1] = if da then PUNKT[1 + floor(zufall() * 2.99)] else " "
		end
		zeilen[i] = if letzter > 0 then string.rep(" ", von - 1) .. table.concat(t, "", 1, letzter - von + 1) else ""
		local pause = Form.pause
		if pause and i % 6 == 0 then pause() end
	end
	gib({ a = "t", st = st, x = x, y = y, b = m * sp, h = n * gr, r = dreh, f = f, d = d, text = table.concat(zeilen, "\n"), schrift = "FredokaOne", gr = gr, rand = 0, links = true, form = { l, o, re, o, re, un, l, un } })
end
-- Körnung: Nebel aus der Dose ist nie glatt wie ein Lichtschein, sondern in der Mitte dicht und am Rand voller einzelner Tröpfchen.
-- wolken = { x, y, Radius quer, Radius hoch }: alle zusammen EIN Teil
local function koernung(wolken: { { number } }, f: string, d: number, st: number, menge: number)
	local l: number, o: number, r: number, u: number = 1e9, 1e9, -1e9, -1e9
	for _, w in wolken do
		l = min(l, max(1, w[1] - w[3]))
		o = min(o, max(1, w[2] - w[4]))
		r = max(r, min(feld[1] - 1, w[1] + w[3]))
		u = max(u, min(feld[2] - 1, w[2] + w[4]))
	end
	if r - l < 5 or u - o < 5 then return end
	local mx, my = (l + r) / 2, (o + u) / 2
	local da = 0 -- so viele Wolken reichen in die Zeile, die gerade dran ist: Mitte, Radius, Abstand der Zeile von der Mitte (zum Quadrat)
	local wx: { number }, wr: { number }, wq: { number } = {}, {}, {}
	tupfen(mx, my, r - l, u - o, 0, P.KORN, f, d, st, function(dx: number, _dy: number): number
		local nah = 0
		for i = 1, da do
			local ex = (mx + dx - wx[i]) / wr[i]
			local q = ex * ex + wq[i]
			if q < 1 then nah = max(nah, 1 - sqrt(q)) end
		end
		return menge * nah * sqrt(nah)
	end, function(dy: number): (number, number)
		da = 0
		local von: number, bis: number = 1e9, -1e9
		for _, w in wolken do
			local ey = (my + dy - w[2]) / w[4]
			local q = ey * ey
			if q >= 1 then continue end
			da += 1
			wx[da], wr[da], wq[da] = w[1], w[3], q
			local weit = w[3] * sqrt(1 - q)
			von = min(von, w[1] - weit - mx)
			bis = max(bis, w[1] + weit - mx)
		end
		return von, bis
	end)
end
P.KORN = 1.7 -- Höhe einer Zeile der Körnung in Motiv-Einheiten
BAU.nebel = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- x, y, Radius quer, Radius hoch; korn = Dichte der Tröpfchen (0 = glatt)
	local x, y = ort(l, b[2], b[3])
	local rx, ry = b[4] * l.mal, (b[5] or b[4]) * l.mal
	gib({ a = "b", st = A.st, x = x, y = y, b = rx * 3.2, h = ry * 3.2, r = winkelIn(l, b.dreh or 0), f = f, d = b.d or 0.5, bild = "schein" })
	local korn = b.korn or 0.55
	if korn > 0 then
		if b.dreh then rx, ry = (rx + ry) / 2, (rx + ry) / 2 end
		koernung({ { x, y, rx * 1.6, ry * 1.6 } }, f, 0.12, max(A.st, 3), korn)
	end
end
BAU.rauch = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- wie nebel, aber fleckig: ungleichmäßiger Auftrag
	local x, y = ort(l, b[2], b[3])
	gib({ a = "b", st = max(A.st, b.st or 3), x = x, y = y, b = b[4] * l.mal * 2.2, h = (b[5] or b[4]) * l.mal * 2.2, r = winkelIn(l, b.dreh or 0), f = f, d = b.d or 0.2, bild = "rauch" })
end
BAU.hauch = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- x1, y1, x2, y2, Dicke, Weichheit: ein weicher Strich wie mit der Airbrush
	local x0, y0 = ort(l, b[2], b[3])
	local x1, y1 = ort(l, b[4], b[5])
	local w = b[6] * l.mal
	gib({ a = "w", st = max(A.st, b.st or 3), x = (x0 + x1) / 2, y = (y0 + y1) / 2, b = sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) + w, h = w, r = deg(atan2(y1 - y0, x1 - x0)), f = f, d = b.d or 0.4, ecke = -1, weich = (b[7] or b[6]) * l.mal })
end
-- Feiner Sprühstaub: Tröpfchen rund um eine Stelle, zur Mitte hin mehr
local function staub(x: number, y: number, r: number, gr: number, dichte: number, f: string, d: number, st: number)
	tupfen(x, y, r * 2, r * 2, floor(zwischen(-80, 80)), gr, f, d, st, function(u: number, v: number): number
		local weit = sqrt(u * u + v * v) / r
		return if weit < 1 then dichte * (0.25 + (1 - weit) * 1.1) else 0
	end, function(v: number): (number, number)
		local weit = sqrt(max(0, r * r - v * v))
		return -weit, weit
	end)
end
BAU.spritzer = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- x, y, Radius, Anzahl; gr = { kleinster, größter Tropfen }, kegel = { Winkel, Öffnung }, fein = Zahl der Staubwolken
	local x, y = ort(l, b[2], b[3])
	local r, n = b[4] * l.mal, b[5] or 12
	local gr = b.gr or { 0.22, 1.2 }
	local ab = b.ab or 0.3
	local von = #aus + 1
	local offen = if b.kegel then b.kegel[2] else 0
	if offen <= 7 then offen = deg(offen) end -- die Öffnung darf auch im Bogenmaß dastehen
	for i = 1, n do
		local w = if b.kegel then rad(winkelIn(l, b.kegel[1]) + (zufall() - 0.5) * offen) else zufall() * math.pi * 2
		local weit = ab + (1 - ab) * zufall() ^ 1.3
		local g = (gr[1] + (gr[2] - gr[1]) * zufall() ^ 2.4) * (1.3 - weit * 0.55) * l.mal
		local st = if i % 2 == 0 then max(A.st, 3) else max(A.st, 2)
		local px, py = x + cos(w) * r * weit, y + sin(w) * r * weit
		if i % 3 == 0 then -- Splitter: spitz nach außen gezogen
			local lang = min(r * 0.34, g * zwischen(6, 11))
			local dick = min(g * 1.15, lang * 0.14)
			local ux, uy = cos(w), sin(w)
			stuecke((Form.zerlegen({ { px, py, px - uy * dick, py + ux * dick, px + ux * lang, py + uy * lang } }, 0.03)), f, d, st)
		else
			scheibe(px, py, g, f, d, st)
		end
	end
	for i = von, #aus do aus[i].los = true end
	for i = 1, b.fein or 1 do
		staub(x, y, r * (if b.kegel then 0.8 else 1.1), (if i % 2 == 1 then 2.4 else 4.2) * l.mal, 0.16 / i, f, min(0.6, d + 0.1), if i == 1 then max(A.st, 2) else 3)
	end
end

-- ---------- Licht, Kratzer, Züge ----------
BAU.glanz = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- x, y (Mitte), Länge, Winkel, Dicke: ein Pinselschlag aus Licht, dahinter ein Punkt
	local w = rad(b[5] or 0)
	local lang, dick = b[4], b[6] or b[4] * 0.16
	local ux, uy = cos(w), sin(w)
	local x, y = b[2], b[3]
	local bauch = b.bauch or 0.35
	local x0, y0 = x - ux * lang / 2, y - uy * lang / 2
	local s = { x0, y0, x0 + ux * lang * bauch - uy * dick, y0 + uy * lang * bauch + ux * dick, x + ux * lang / 2, y + uy * lang / 2 }
	stuecke((Form.zerlegen(schleifen({ "vieleck", s }, l), 0.04)), f, d, A.st)
	if b.punkt ~= false then
		local px, py = ort(l, x + ux * (lang * 0.5 + dick * 1.5), y + uy * (lang * 0.5 + dick * 1.5))
		scheibe(px, py, dick * 0.55 * l.mal, f, d, max(A.st, 3))
	end
end
BAU.stern = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- x, y, Radius: vierstrahliger Lichtblitz
	local r, k = b[4], b[4] * (b.schlank or 0.13)
	local p = {}
	for i = 0, 7 do
		local w = rad((b.dreh or 12) + i * 45)
		local e = if i % 2 == 1 then k else (if i % 4 == 0 then r else r * 0.62)
		table.insert(p, b[2] + sin(w) * e)
		table.insert(p, b[3] - cos(w) * e)
	end
	stuecke((Form.zerlegen(schleifen({ "vieleck", p }, l), 0.04)), f, d, A.st)
end
BAU.kratzer = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- x, y, Länge, Winkel, Anzahl: dünne Striche in der Farbe der Mauer
	local x, y = ort(l, b[2], b[3])
	for i = 1, b[6] or 3 do
		local w = winkelIn(l, (b[5] or 0) + (zufall() - 0.5) * 9)
		local lang = b[4] * l.mal * zwischen(0.45, 1)
		local quer = (i - (b[6] or 3) / 2 - 0.5) * (b.abstand or 1.6) * l.mal
		local s = rad(w)
		rahmen(x - sin(s) * quer + cos(s) * zwischen(-1, 1) * lang * 0.2, y + cos(s) * quer + sin(s) * zwischen(-1, 1) * lang * 0.2, lang, zwischen(0.16, 0.45) * (b.dick or 1) * l.mal, w, f, d, max(A.st, b.st or 3), nil)
	end
end
BAU.abplatzer = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- x, y, Größe, Anzahl: hier ist die Farbe abgeplatzt, die Mauer schaut durch
	for _ = 1, b[5] or 1 do
		local n = 5
		local p = {}
		local mx, my = b[2] + (if (b[5] or 1) > 1 then zwischen(-1, 1) * (b.weit or b[4] * 4) else 0), b[3] + (if (b[5] or 1) > 1 then zwischen(-1, 1) * (b.weit or b[4] * 4) else 0)
		for i = 0, n - 1 do
			local w = (i + zufall() * 0.7) / n * math.pi * 2
			local r = b[4] * zwischen(0.45, 1.1)
			table.insert(p, mx + cos(w) * r * 1.3)
			table.insert(p, my + sin(w) * r * 0.8)
		end
		stuecke((Form.zerlegen(schleifen({ "vieleck", p }, l), 0.04)), f, d, max(A.st, b.st or 3))
	end
end
-- Sichtbare Züge der Dose: im Zickzack durch ein Vieleck, alles EINE Kurve
BAU.schraffur = function(b: any, l: Lage, A: Auftrag, f: string, d: number) -- Punkte des Vielecks; winkel, abstand, dick, rand
	local s = schleifen(b, l)
	if #s == 0 then return end
	local w = rad(winkelIn(l, b.winkel or -35))
	local nx, ny = -sin(w), cos(w) -- quer zu den Strichen
	local von, bis = math.huge, -math.huge
	for i = 1, #s[1], 2 do
		local t = s[1][i] * nx + s[1][i + 1] * ny
		von, bis = min(von, t), max(bis, t)
	end
	local abstand, dick, rand = (b.abstand or 3) * l.mal, (b.dick or 1.2) * l.mal, (b.rand or 0.8) * l.mal
	local p = {}
	local hin = true
	local function fertig()
		if #p >= 6 then pfad(p, dick, f, d, max(A.st, b.st or 3)) end
		p = {}
	end
	local t = von + abstand * 0.6
	while t < bis do
		local e = Form.sehnen(s, nx, ny, t)
		-- längste Strecke auf dieser Zeile
		local a0, a1 = 0, 0
		for i = 1, #e - 1, 2 do
			if e[i + 1] - e[i] > a1 - a0 then a0, a1 = e[i], e[i + 1] end
		end
		if a1 - a0 > rand * 2 + dick then
			a0, a1 = a0 + rand + dick / 2 + zufall() * abstand * 0.5, a1 - rand - dick / 2 - zufall() * abstand * 0.5
			if not hin then a0, a1 = a1, a0 end
			for _, a in { a0, (a0 + a1) / 2, a1 } do
				table.insert(p, nx * t - ny * a) -- sehnen() zählt längs (−ny, nx)
				table.insert(p, ny * t + nx * a)
			end
			hin = not hin
			if #p > 108 then fertig() end
		else
			fertig()
		end
		t += abstand * zwischen(0.8, 1.2)
	end
	fertig()
end

-- ---------- Gruppe ----------
-- Alle Formen darin bekommen gemeinsam Nebel, Schatten, Saum und Kontur – erst danach kommen die Farben obendrauf
local RAND = { { 2.7, 0.87 }, { 1.6, 0.8 }, { 0.7, 0.62 } } -- weicher Sprührand: Breite (mal weich) und Durchsichtigkeit; die äußeren Schichten nur auf „Hoch“
BAU.gruppe = function(b: any, l0: Lage, A: Auftrag, _: string, _: number)
	local l = lageMit(l0, b)
	local kinder = b.teile or b[2]
	if not A.fuell then -- Kontur oder Schatten der Gruppe darüber
		for _, k in kinder do
			if FORM[k[1]] and not k.ohne then malen(k, l, A) end
		end
		return
	end
	local m = l.mal
	local kontur = (b.kontur or 0) * m
	local saum = (b.saum or 0) * m
	local st = max(A.st, b.st or 1)
	local function lage(w: number, saum1: number, farbe: string, dx: number, dy: number, stufe: number)
		local wechsel = b.wechsel or 0.35
		for _, k in kinder do
			if FORM[k[1]] and not k.ohne then malen(k, l, { w = w, s = saum1, f = farbe, dx = dx, dy = dy, st = stufe, wechsel = wechsel, fuell = false }) end
		end
	end
	local aussen = schicht
	if b.nebel then -- Sprühnebel rund um die ganze Form
		schicht = "nebel"
		local r = b.nebel * m
		local p: { { number } } = {} -- x, y, Radius
		local function dazu(x: number, y: number, dick: number)
			local gx, gy = ort(l, x, y)
			table.insert(p, { gx, gy, r + dick * m * 0.8 })
		end
		for _, k in kinder do
			if not FORM[k[1]] or k.ohne then continue end
			local q = k[2]
			if k[1] == "zug" then
				for i = 1, #q - 2, 3 do dazu(q[i], q[i + 1], q[i + 2] / 2) end
			elseif k[1] == "schriftzug" then
				local halb = Schrift.breite(k[2], k) * k[5] / 28
				for i = 0, 4 do
					dazu(k[3] - halb + halb * 2 * i / 4, k[4] - k[5] * 0.42, 0)
					dazu(k[3] - halb + halb * 2 * i / 4, k[4] + k[5] * 0.42, 0)
				end
			elseif type(q) == "table" and type(q[1]) == "number" then
				local n = #q // 2
				for i = 1, n do
					local j = i % n + 1
					dazu(q[i * 2 - 1], q[i * 2], 0)
					if (q[j * 2 - 1] - q[i * 2 - 1]) ^ 2 + (q[j * 2] - q[i * 2]) ^ 2 > (r * 2) ^ 2 then dazu((q[i * 2 - 1] + q[j * 2 - 1]) / 2, (q[i * 2] + q[j * 2]) / 2, 0) end
				end
			elseif type(q) == "number" and type(k[3]) == "number" then
				dazu(q, k[3], if k[1] == "kreis" or k[1] == "klecks" then k[4] * 0.6 else 0)
			end
		end
		table.sort(p, function(a: { number }, c: { number }): boolean return a[3] > c[3] end)
		local fest: { { number } } = {}
		for _, q in p do -- gleichmäßig verteilen: nur Stellen, die weit genug auseinander liegen
			local nah = #fest >= (b.nebeln or 14)
			for _, o in fest do
				if (o[1] - q[1]) ^ 2 + (o[2] - q[2]) ^ 2 < (max(o[3], q[3]) * 0.95) ^ 2 then
					nah = true
					break
				end
			end
			if nah then continue end
			table.insert(fest, q)
			local g = q[3] * 4.2
			gib({ a = "b", st = if #fest % 2 == 1 then max(st, 2) else 3, x = q[1], y = q[2], b = g * zwischen(0.85, 1.15), h = g * zwischen(0.85, 1.15), r = 0, f = b.nebelf or "nebel", d = b.nebeld or 0.55, bild = "schein" })
		end
		local korn = b.korn or 0.5
		if korn > 0 and #fest > 0 then
			local wolken: { { number } } = {}
			for i, q in fest do wolken[i] = { q[1], q[2], q[3] * 2, q[3] * 2 } end
			koernung(wolken, b.nebelf or "nebel", 0.12, 3, korn)
		end
	end
	local s = b.schatten
	-- weicher Sprührand um die äußerste Linie
	local weich = (b.weich or (if kontur + saum > 0 then 0.7 else 0)) * m
	if weich > 0 then
		schicht = "rand"
		for i, r in RAND do -- von außen nach innen immer dichter: So läuft die Kante weich aus
			for _, k in kinder do
				if FORM[k[1]] and not k.ohne then
					malen(k, l, { w = kontur, s = saum, f = if saum > 0 then b.saumf or "neben" else b.konturf or "kontur", dx = 0, dy = 0, st = if i < #RAND then 3 else max(st, 2), wechsel = b.wechsel or 0.35, fuell = false, hof = weich * r[1], d = r[2] })
				end
			end
		end
	end
	schicht = "schatten"
	if s then lage(kontur, saum * 0.5, b.schattenf or "schatten", s[1] * m, s[2] * m, max(st, b.schattenst or 3)) end
	schicht = "saum"
	if saum > 0 then lage(kontur, saum, b.saumf or "neben", 0, 0, max(st, b.saumst or 3)) end
	schicht = "kontur"
	if kontur > 0 then lage(kontur, 0, b.konturf or "kontur", 0, 0, max(st, b.konturst or 2)) end
	schicht = aussen
	local innen: Auftrag = { w = 0, s = 0, f = nil, dx = 0, dy = 0, st = st, wechsel = 0, fuell = true }
	for _, k in kinder do malen(k, l, innen) end
end

local STANDARD: { [string]: string } = { nebel = "nebel", hauch = "haupt-40", rauch = "wand", glanz = "licht", stern = "licht", kratzer = "wand", abplatzer = "wand", schraffur = "haupt-20" }
malen = function(b: any, l: Lage, A: Auftrag)
	local art = b[1]
	local f = BAU[art]
	if not f then error("Graffiti: Baustein „" .. tostring(art) .. "“ gibt es nicht") end
	local st = max(A.st, b.st or 1)
	local lage = if art == "gruppe" then l elseif b.lage then lageMit(l, b.lage) else l
	f(b, lage, if st == A.st then A else { w = A.w, s = A.s, f = A.f, dx = A.dx, dy = A.dy, st = st, wechsel = A.wechsel, fuell = A.fuell, hof = A.hof, d = A.d }, A.f or b.f or STANDARD[art] or "haupt", if A.fuell then b.d or 0 else A.d or 0)
end

-- Was ganz unter später gemalten, deckenden Teilen verschwindet, braucht niemand (Schatten und Saum hinter der Form): weg damit
type Deckel = { x: number, y: number, c: number, s: number, b: number, h: number, nx: number, ny: number, schnitt: boolean, st: number, r: number }
local function deckel(t: Teil): Deckel
	local w = rad(t.r)
	local a = rad(t.schnitt or 0)
	return { x = t.x, y = t.y, c = cos(w), s = sin(w), b = t.b / 2, h = t.h / 2, nx = cos(a), ny = sin(a), schnitt = t.schnitt ~= nil, st = t.st, r = sqrt(t.b * t.b + t.h * t.h) / 2 }
end
local function ausmisten(l: { Teil }): { Teil }
	local n = #l
	local d: { [number]: Deckel } = {}
	for i, t in l do
		if t.a == "k" and not t.ecke and not t.d2 and t.d == 0 then d[i] = deckel(t) end
	end
	local aus1: { Teil } = {}
	for i, t in l do
		local weg = false
		if t.a == "k" and t.b * t.h > 0.5 then
			local e = deckel(t)
			weg = true
			local nb, nh = clamp(math.ceil(t.b / 1.1), 2, 24), clamp(math.ceil(t.h / 1.1), 2, 24)
			local zuletzt: Deckel? = nil
			for iy = 0, nh do
				local v = (iy / nh * 2 - 1) * max(0, e.h - 0.06)
				for ix = 0, nb do
					local u = (ix / nb * 2 - 1) * max(0, e.b - 0.06)
					if e.schnitt and u * e.nx + v * e.ny > -0.06 then continue end
					local x, y = e.x + u * e.c - v * e.s, e.y + u * e.s + v * e.c
					local frei = true
					local function deckt(k: Deckel): boolean
						local dx, dy = x - k.x, y - k.y
						if abs(dx) > k.r or abs(dy) > k.r then return false end
						local uu, vv = dx * k.c + dy * k.s, dy * k.c - dx * k.s
						return abs(uu) <= k.b and abs(vv) <= k.h and (not k.schnitt or uu * k.nx + vv * k.ny <= 0)
					end
					if zuletzt and deckt(zuletzt) then continue end
					for j = i + 1, n do
						local k = d[j]
						if k and k.st <= t.st and deckt(k) then
							frei, zuletzt = false, k
							break
						end
					end
					if frei then
						weg = false
						break
					end
				end
				if not weg then break end
			end
		end
		if not weg then table.insert(aus1, t) end
		local pause = Form.pause
		if pause and i % 6 == 0 then pause() end
	end
	return aus1
end

-- Die sichtbaren Ecken eines Rahmens (bei Stücken ohne die weggeschnittene Hälfte) in Motiv-Einheiten: für die Prüfung, ob alles in der Fläche liegt
function P.ecken(t: Teil): { { number } }
	local w = rad(t.r)
	local c, s = cos(w), sin(w)
	local l = { { -t.b / 2, -t.h / 2 }, { t.b / 2, -t.h / 2 }, { t.b / 2, t.h / 2 }, { -t.b / 2, t.h / 2 } }
	if t.schnitt then
		local a = rad(t.schnitt)
		local p = {}
		for _, e in l do
			table.insert(p, e[1])
			table.insert(p, e[2])
		end
		local q = Form.kappen(p, -cos(a), -sin(a), 0)
		l = {}
		for i = 1, #q, 2 do table.insert(l, { q[i], q[i + 1] }) end
	end
	local aus1 = {}
	for i, e in l do aus1[i] = { t.x + e[1] * c - e[2] * s, t.y + e[1] * s + e[2] * c } end
	return aus1
end
-- Kasten um das, was man von einem Teil sieht (weiche Bilder: bis dort, wo der Nebel fast verschwunden ist), in Motiv-Einheiten: links, oben, rechts, unten
function P.kasten(t: Teil): (number, number, number, number)
	local l, o, r, u = math.huge, math.huge, -math.huge, -math.huge
	local function nimm(x: number, y: number, d: number)
		l, o = min(l, x - d), min(o, y - d)
		r, u = max(r, x + d), max(u, y + d)
	end
	if t.a == "b" then
		local w, x, y = rad(t.r), t.b / 3.2, t.h / 3.2 -- eine gedrehte Ellipse
		local ex, ey = sqrt((x * cos(w)) ^ 2 + (y * sin(w)) ^ 2), sqrt((x * sin(w)) ^ 2 + (y * cos(w)) ^ 2)
		nimm(t.x - ex, t.y - ey, 0)
		nimm(t.x + ex, t.y + ey, 0)
	elseif t.punkte then
		for _, p in t.punkte do nimm(p[1], p[2], (t.dick or 0) / 2) end
	elseif t.form then
		for i = 1, #t.form, 2 do nimm(t.form[i], t.form[i + 1], 0) end
	elseif t.ecke then -- Kreis oder Kapsel
		local w, e = rad(t.r), min(t.b, t.h) / 2
		local c, s = cos(w), sin(w)
		local x, y = max(0, t.b / 2 - e), max(0, t.h / 2 - e)
		for _, k in { -1, 1 } do nimm(t.x + k * (x * c - y * s), t.y + k * (x * s + y * c), e) end
	else
		for _, e in P.ecken(t) do nimm(e[1], e[2], 0) end
	end
	return l, o, r, u
end
P.RAND = { fest = 0.025, weich = 0.09 } -- so weit darf Farbe / darf Sprühnebel über die Fläche ragen (Anteil der längeren Seite)
-- Was ragt zu weit aus der Fläche des Motivs? (An der Wand läge es sonst auf einem Fenster oder hinge in der Luft)
function P.hinaus(plan: Plan): { { any } }
	local m = plan.motiv
	local liste = {}
	for _, t in plan.teile do
		local weich = t.a == "b" or t.a == "w" or t.was == "nebel" or t.was == "rand"
		local e = max(m.b, m.h) * (if weich then P.RAND.weich else P.RAND.fest)
		local l, o, r, u = P.kasten(t)
		local ueber = max(-l, -o, r - m.b, u - m.h)
		if ueber > e then table.insert(liste, { t.nr or 0, t.was or "farbe", l, o, r, u, ueber }) end
	end
	return liste
end

local function rechnen(motiv: Motiv): Plan
	local fertig: { Teil } = {}
	feld = { motiv.b, motiv.h }
	local saat = Form.saat(motiv.n) + (motiv.saat or 0) * 97
	winkel, schicht = {}, nil
	for i, b in motiv.teile do
		aus, zufall = {}, Form.zufall(saat + i * 7907)
		malen(b, GERADE, { w = 0, s = 0, f = nil, dx = 0, dy = 0, st = 1, wechsel = 0, fuell = true })
		for _, t in aus do
			t.nr = i
			if t.los then
				local l, o, r, u = P.kasten(t)
				if l < 0 or o < 0 or r > motiv.b or u > motiv.h then continue end
			end
			table.insert(fertig, t)
		end
		local pause = Form.pause
		if pause then pause() end
	end
	fertig = ausmisten(fertig)
	local zahl = { 0, 0, 0 }
	local je: { { number } } = {}
	for i in motiv.teile do je[i] = { 0, 0, 0 } end
	for _, t in fertig do
		for s = t.st, 3 do
			zahl[s] += 1
			je[t.nr :: number][s] += 1
		end
	end
	local bausteine = {}
	for i, b in motiv.teile do table.insert(bausteine, { i, b[1], b.name or "", je[i][1], je[i][2], je[i][3] }) end
	return { teile = fertig, zahl = zahl, motiv = motiv, bausteine = bausteine }
end
-- Rechnet ein Motiv in einfache Teile um. weiter() wird oft zwischendurch gerufen und darf auf das nächste Bild warten; false = abbrechen.
-- Gerechnet wird in einem eigenen Faden, damit zwei Motive, die gleichzeitig entstehen, einander nicht in die Quere kommen.
function P.plan(motiv: Motiv, weiter: (() -> boolean)?): Plan?
	if not weiter then return rechnen(motiv) end
	local fertig: Plan? = nil
	local faden = coroutine.create(function() fertig = rechnen(motiv) end)
	local a1, z1, w1, f1, s1 = aus, zufall, winkel, feld, schicht
	while true do
		local a0, z0, w0, f0, s0, p0 = aus, zufall, winkel, feld, schicht, Form.pause
		aus, zufall, winkel, feld, schicht = a1, z1, w1, f1, s1
		Form.pause = function() coroutine.yield() end
		local ok, fehler = coroutine.resume(faden)
		a1, z1, w1, f1, s1 = aus, zufall, winkel, feld, schicht
		aus, zufall, winkel, feld, schicht, Form.pause = a0, z0, w0, f0, s0, p0
		if not ok then error(fehler) end
		if coroutine.status(faden) == "dead" then return fertig end
		if not weiter() then return nil end
	end
end

return P
