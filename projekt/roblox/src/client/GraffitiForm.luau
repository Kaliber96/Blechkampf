--!strict
-- Rechenteil der gesprühten Wandbilder (Graffiti.luau): Vielecke in möglichst wenige Rahmen zerlegen, Umrisse vergrößern, glatte Bahnen.
-- Hier wird nichts gemalt und nichts aufgehängt – nur Zahlen rein, Zahlen raus. x nach rechts, y nach unten, Winkel im Uhrzeigersinn.
local F = {}

local max, min, abs, floor, sqrt = math.max, math.min, math.abs, math.floor, math.sqrt
local cos, sin, atan2, deg, rad = math.cos, math.sin, math.atan2, math.deg, math.rad

-- Ein Stück = ein gedrehter Rahmen. schnitt: Von ihm bleibt nur die Hälfte stehen, die ein Farbverlauf mit harter Kante genau durch die Mitte
-- übrig lässt (Drehung des Verlaufs in Grad). So wird aus einem Rahmen ein rechtwinkliges Dreieck oder ein Trapez mit zwei rechten Winkeln.
-- kante: Hier liegt eine Außenkante der Form; der Winkel (im Rahmen gemessen) zeigt nach außen – daraus macht der Maler Licht und Schatten.
export type Stueck = { x: number, y: number, b: number, h: number, r: number, schnitt: number?, kante: number? }
export type Schleife = { number } -- x, y, x, y, … (der letzte Punkt hängt wieder am ersten)

-- ---------- Zufall ----------
-- Fester Zufall: gleiche Saat, gleiche Spritzer – auf jedem Gerät und bei jedem Aufbau
function F.zufall(saat: number): () -> number
	local z = (floor(abs(saat)) * 7919 + 104729) % 2147483647
	if z == 0 then z = 1 end
	return function(): number
		z = z * 16807 % 2147483647
		return (z - 1) / 2147483646
	end
end
function F.saat(text: string): number
	local z = 7
	for i = 1, #text do z = (z * 31 + string.byte(text, i)) % 1000003 end
	return z
end

-- ---------- Schleifen ----------
-- Doppelte Punkte und Punkte mitten auf einer geraden Kante stören nur
local function sauber(p: Schleife): Schleife
	local l: Schleife = {}
	local n = #p // 2
	for i = 1, n do
		local x, y = p[i * 2 - 1], p[i * 2]
		local m = #l
		if m >= 2 and abs(l[m - 1] - x) < 1e-3 and abs(l[m] - y) < 1e-3 then continue end
		l[m + 1], l[m + 2] = x, y
	end
	local m = #l
	if m >= 4 and abs(l[1] - l[m - 1]) < 1e-3 and abs(l[2] - l[m]) < 1e-3 then l[m], l[m - 1] = nil :: any, nil :: any end
	local aus: Schleife = {}
	n = #l // 2
	for i = 1, n do
		local v, w = (i - 2) % n + 1, i % n + 1
		local ax, ay, bx, by, cx, cy = l[v * 2 - 1], l[v * 2], l[i * 2 - 1], l[i * 2], l[w * 2 - 1], l[w * 2]
		local ux, uy, vx, vy = bx - ax, by - ay, cx - bx, cy - by
		local kreuz = ux * vy - uy * vx
		if abs(kreuz) < 1e-5 * (sqrt(ux * ux + uy * uy) * sqrt(vx * vx + vy * vy) + 1e-9) and ux * vx + uy * vy > 0 then continue end
		table.insert(aus, bx)
		table.insert(aus, by)
	end
	return aus
end
F.sauber = sauber

function F.flaeche(p: Schleife): number -- > 0: im Uhrzeigersinn (y zeigt nach unten)
	local s, n = 0, #p // 2
	for i = 1, n do
		local j = i % n + 1
		s += p[i * 2 - 1] * p[j * 2] - p[j * 2 - 1] * p[i * 2]
	end
	return s / 2
end
local function umgekehrt(p: Schleife): Schleife
	local l: Schleife = {}
	for i = #p // 2, 1, -1 do
		table.insert(l, p[i * 2 - 1])
		table.insert(l, p[i * 2])
	end
	return l
end

-- Umriss nach außen schieben: jede Kante um dick(i), die Ecken bleiben spitz (höchstens spitz × Dicke lang). Löcher (gegen den Uhrzeigersinn) werden kleiner.
function F.umriss(p: Schleife, dick: (number) -> number, spitz: number?): Schleife
	local n = #p // 2
	local nx: { number }, ny: { number }, w: { number } = {}, {}, {}
	for i = 1, n do
		local j = i % n + 1
		local dx, dy = p[j * 2 - 1] - p[i * 2 - 1], p[j * 2] - p[i * 2]
		local l = max(1e-6, sqrt(dx * dx + dy * dy))
		nx[i], ny[i], w[i] = dy / l, -dx / l, dick(i)
	end
	local grenze = spitz or 3.2
	local aus: Schleife = {}
	for i = 1, n do
		local v = (i - 2) % n + 1 -- Kante davor
		local x, y = p[i * 2 - 1], p[i * 2]
		local ax, ay, bx, by, wa, wb = nx[v], ny[v], nx[i], ny[i], w[v], w[i]
		local kreuz = ax * by - ay * bx
		local ox, oy
		if abs(kreuz) < 0.12 and ax * bx + ay * by > 0 then -- fast gerade
			ox, oy = (ax * wa + bx * wb) / 2, (ay * wa + by * wb) / 2
		elseif abs(kreuz) < 1e-4 then -- Kehrtwende: stumpf abschließen
			ox, oy = ax * wa, ay * wa
		else -- Schnittpunkt der beiden verschobenen Kanten
			ox, oy = (wa * by - wb * ay) / kreuz, (wb * ax - wa * bx) / kreuz
			local lang, darf = sqrt(ox * ox + oy * oy), grenze * max(abs(wa), abs(wb))
			if lang > darf then ox, oy = ox / lang * darf, oy / lang * darf end
		end
		table.insert(aus, x + ox)
		table.insert(aus, y + oy)
	end
	return aus
end
-- Äußere Schleife im Uhrzeigersinn, Löcher andersherum
function F.richten(schleifen: { Schleife }): { Schleife }
	local l: { Schleife } = {}
	for i, p in schleifen do
		local q = sauber(p)
		if #q < 6 then continue end
		if (F.flaeche(q) > 0) ~= (i == 1) then q = umgekehrt(q) end
		table.insert(l, q)
	end
	return l
end
-- Alles jenseits einer Geraden abschneiden: übrig bleibt, wo x·nx + y·ny ≥ ab
function F.kappen(p: Schleife, nx: number, ny: number, ab: number): Schleife
	local l: Schleife = {}
	local n = #p // 2
	for i = 1, n do
		local j = i % n + 1
		local x0, y0, x1, y1 = p[i * 2 - 1], p[i * 2], p[j * 2 - 1], p[j * 2]
		local a, b = x0 * nx + y0 * ny - ab, x1 * nx + y1 * ny - ab
		if a >= 0 then
			table.insert(l, x0)
			table.insert(l, y0)
		end
		if (a >= 0) ~= (b >= 0) then
			local t = a / (a - b)
			table.insert(l, x0 + (x1 - x0) * t)
			table.insert(l, y0 + (y1 - y0) * t)
		end
	end
	return l
end

-- ---------- Zerlegen ----------
-- Ein Vieleck wird in Streifen quer zu einer Richtung geschnitten. Jede Kante links und rechts bekommt EIN Trapez mit gerader Innenseite; die Trapeze
-- überdecken sich innen (die Farbe deckt ja). So braucht ein Vieleck mit n Ecken rund n Rahmen statt 2(n − 2) Dreiecke. Probiert werden mehrere
-- Richtungen, die sparsamste gewinnt. Darf Löcher haben und sich selbst schneiden.
type Kante = { x0: number, y0: number, x1: number, y1: number, d: number, m: boolean }
type Lauf = { e: number, k0: number, k1: number, c: number, weg: boolean? }

local function dreieckStuecke(ax: number, ay: number, bx: number, by: number, cx: number, cy: number, luft: number, dreh: number, aus: { Stueck })
	-- längste Seite nach unten
	local function q(x0: number, y0: number, x1: number, y1: number): number return (x1 - x0) ^ 2 + (y1 - y0) ^ 2 end
	local ab, bc, ca = q(ax, ay, bx, by), q(bx, by, cx, cy), q(cx, cy, ax, ay)
	if bc >= ab and bc >= ca then ax, ay, bx, by, cx, cy = bx, by, cx, cy, ax, ay elseif ca >= ab and ca >= bc then ax, ay, bx, by, cx, cy = cx, cy, ax, ay, bx, by end
	if (bx - ax) * (cy - ay) - (by - ay) * (cx - ax) > 0 then ax, ay, bx, by = bx, by, ax, ay end -- c liegt „oben“ (kleineres y)
	local lang = sqrt(max(1e-9, q(ax, ay, bx, by)))
	local ux, uy = (bx - ax) / lang, (by - ay) / lang
	local fuss = (cx - ax) * ux + (cy - ay) * uy
	local hoch = abs((cx - ax) * uy - (cy - ay) * ux)
	if hoch < 1e-4 then return end
	local r = atan2(uy, ux)
	local vx, vy = -uy, ux -- von oben nach unten
	for i = 1, 2 do
		local b = (if i == 1 then fuss else lang - fuss)
		if b < 1e-4 then continue end
		local neben = min(luft, b * 0.2)
		-- links: rechter Winkel unten rechts (am Fuß), rechts: unten links; ein Hauch Überlappung in der Mitte
		local m = if i == 1 then fuss - b / 2 + neben / 2 else fuss + b / 2 - neben / 2
		local bb = b + neben
		table.insert(aus, {
			x = ax + ux * m - vx * hoch / 2, y = ay + uy * m - vy * hoch / 2, b = bb, h = hoch, r = deg(r) + dreh,
			schnitt = deg(if i == 1 then atan2(-bb, -hoch) else atan2(-bb, hoch)),
		})
	end
end

local function versuch(kanten: { { number } }, extra: { number }, phi: number, luft: number, hoechstens: number, maske: number): { Stueck }?
	local c, s = cos(phi), sin(phi)
	local TOL = 0.004
	local e: { Kante } = {}
	local ys: { number } = {}
	for _, k in kanten do
		local x0, y0, x1, y1 = k[1] * c + k[2] * s, k[2] * c - k[1] * s, k[3] * c + k[4] * s, k[4] * c - k[3] * s
		table.insert(ys, y0)
		if abs(y1 - y0) <= TOL then continue end
		local m = k[5] == 1
		if y0 < y1 then table.insert(e, { x0 = x0, y0 = y0, x1 = x1, y1 = y1, d = 1, m = m }) else table.insert(e, { x0 = x1, y0 = y1, x1 = x0, y1 = y0, d = -1, m = m }) end
	end
	for i = 1, #extra, 2 do table.insert(ys, extra[i + 1] * c - extra[i] * s) end
	table.sort(ys)
	local Y: { number } = { ys[1] }
	for i = 2, #ys do
		if ys[i] - Y[#Y] > TOL then table.insert(Y, ys[i]) end
	end
	local function an(i: number, y: number): number
		local k = e[i]
		return k.x0 + (k.x1 - k.x0) * math.clamp((y - k.y0) / (k.y1 - k.y0), 0, 1)
	end
	local streifen = #Y - 1
	if streifen < 1 then return {} end
	local paare: { { { number } } } = {} -- je Streifen: { linke Kante, rechte Kante }
	local links: { { [number]: number } }, rechts: { { [number]: number } } = {}, {}
	for i = 1, #e do links[i], rechts[i] = {}, {} end
	for k = 1, streifen do
		local m = (Y[k] + Y[k + 1]) / 2
		local l: { number }, xs: { number } = {}, {}
		for i, q in e do
			if q.y0 < m and q.y1 > m then
				local x = an(i, m)
				local j = #l
				while j >= 1 and xs[j] > x do
					l[j + 1], xs[j + 1] = l[j], xs[j]
					j -= 1
				end
				l[j + 1], xs[j + 1] = i, x
			end
		end
		local stand, drueber, ab = 0, 0, 0
		local vor = false
		local p: { { number } } = {}
		for _, i in l do
			if e[i].m then drueber += e[i].d else stand += e[i].d end
			local drin = stand ~= 0 and (maske == 0 or (drueber ~= 0) == (maske == 1))
			local war = vor
			vor = drin
			if not war and drin then
				ab = i
			elseif war and not drin then
				if max(an(i, Y[k]) - an(ab, Y[k]), an(i, Y[k + 1]) - an(ab, Y[k + 1])) > TOL then
					table.insert(p, { ab, i })
					links[ab][k], rechts[i][k] = i, ab
				end
			end
		end
		paare[k] = p
	end
	local aus: { Stueck } = {}
	local grad = deg(phi)
	-- Trapeze je Kante: so weit nach innen, wie es über die ganze Länge geht
	local schwer: { [number]: boolean } = {} -- Streifen × 1000 + linke Kante: so schräg, dass zwei Dreiecke hermüssen
	local function laeufe(seite: number, partner: { { [number]: number } }): ({ Lauf }, { [number]: Lauf })
		local l: { Lauf } = {}
		local wo: { [number]: Lauf } = {}
		for i = 1, #e do
			local p = partner[i]
			local k = 1
			while k <= streifen do
				if not p[k] or schwer[k * 1000 + (if seite == 1 then i else p[k])] then
					k += 1
					continue
				end
				local grenze = seite * math.huge
				local j = k
				while j <= streifen and p[j] and not schwer[j * 1000 + (if seite == 1 then i else p[j])] do
					local q = p[j]
					local g = seite * min(grenze * seite, an(q, Y[j]) * seite, an(q, Y[j + 1]) * seite)
					local weit = max(an(i, Y[k]) * seite, an(i, Y[j + 1]) * seite)
					if g * seite < weit - 1e-6 then break end
					grenze = g
					j += 1
				end
				if j == k then
					schwer[k * 1000 + (if seite == 1 then i else p[k])] = true
					k += 1
				else
					local neu: Lauf = { e = i, k0 = k, k1 = j - 1, c = grenze }
					table.insert(l, neu)
					for m = k, j - 1 do wo[m * 1000 + i] = neu end
					k = j
				end
			end
		end
		return l, wo
	end
	local L, wL = laeufe(1, links)
	local vorher = 0
	for _ in schwer do vorher += 1 end
	local R, wR = laeufe(-1, rechts)
	local nachher = 0
	for _ in schwer do nachher += 1 end
	if nachher > vorher then L, wL = laeufe(1, links) end -- rechts kamen schwierige Streifen dazu: Die linke Seite muss sie auslassen
	if #L + #R + nachher * 4 > hoechstens * 2 + 6 then return nil end
	-- schwierige Streifen: zwei Dreiecke
	for k = 1, streifen do
		for _, p in paare[k] do
			if schwer[k * 1000 + p[1]] then
				local y0, y1 = Y[k] - luft * 0.4, Y[k + 1] + luft * 0.4
				local a0, a1, b0, b1 = an(p[1], Y[k]), an(p[1], Y[k + 1]), an(p[2], Y[k]), an(p[2], Y[k + 1])
				local function ecke(x: number, y: number): (number, number) return x * c - y * s, x * s + y * c end
				local ax, ay = ecke(a0, y0)
				local bx, by = ecke(b0, y0)
				local dx, dy = ecke(b1, y1)
				local fx, fy = ecke(a1, y1)
				if b0 - a0 > 1e-3 then dreieckStuecke(ax, ay, bx, by, dx, dy, luft, 0, aus) end
				if b1 - a1 > 1e-3 then dreieckStuecke(ax, ay, dx, dy, fx, fy, luft, 0, aus) end
			end
		end
	end
	-- überflüssige Trapeze weglassen: Reicht das Stück von gegenüber überall bis an die Kante, braucht sie kein eigenes
	local function kuerzen(l: { Lauf }, gegen: { [number]: Lauf }, partner: { { [number]: number } }, seite: number)
		for _, a in l do
			local weg = true
			for k = a.k0, a.k1 do
				local q = gegen[k * 1000 + partner[a.e][k]]
				if not q or q.weg or q.c * seite > min(an(a.e, Y[k]) * seite, an(a.e, Y[k + 1]) * seite) + 1e-4 then
					weg = false
					break
				end
			end
			if weg then a.weg = true end
		end
	end
	kuerzen(L, wR, links, 1)
	kuerzen(R, wL, rechts, -1)
	-- Lücken in der Mitte: gerade Rahmen
	local offen: { x0: number, x1: number, k0: number, k1: number, a: number, b: number }? = nil
	local function rahmen(x0: number, x1: number, y0: number, y1: number)
		local mx, my = (x0 + x1) / 2, (y0 + y1) / 2
		table.insert(aus, { x = mx * c - my * s, y = mx * s + my * c, b = x1 - x0, h = y1 - y0, r = grad })
	end
	local function schliessen()
		local o = offen
		if o then rahmen(o.x0 - luft, o.x1 + luft, Y[o.k0] - luft * 0.5, Y[o.k1 + 1] + luft * 0.5) end
		offen = nil
	end
	for k = 1, streifen do
		local da = false
		for _, p in paare[k] do
			if schwer[k * 1000 + p[1]] then continue end
			local a, b = wL[k * 1000 + p[1]], wR[k * 1000 + p[2]]
			if not a or not b or a.weg or b.weg or a.c >= b.c - 1e-6 then continue end
			local innen0, innen1 = max(an(p[1], Y[k]), an(p[1], Y[k + 1])), min(an(p[2], Y[k]), an(p[2], Y[k + 1]))
			local o = offen
			if o and o.k1 == k - 1 and min(o.x0, a.c) >= max(o.a, innen0) - 1e-6 and max(o.x1, b.c) <= min(o.b, innen1) + 1e-6 then
				o.x0, o.x1, o.k1, o.a, o.b = min(o.x0, a.c), max(o.x1, b.c), k, max(o.a, innen0), min(o.b, innen1)
			else
				schliessen()
				offen = { x0 = a.c, x1 = b.c, k0 = k, k1 = k, a = innen0, b = innen1 }
			end
			da = true
		end
		if not da then schliessen() end
	end
	schliessen()
	-- Innenkanten zusammenrücken (weniger übermalte Fläche), dann die Trapeze ausgeben
	for _, a in L do
		if a.weg then continue end
		local will, weit = -math.huge, max(an(a.e, Y[a.k0]), an(a.e, Y[a.k1 + 1]))
		for k = a.k0, a.k1 do
			local b = wR[k * 1000 + links[a.e][k]]
			will = max(will, if b and not b.weg and b.c <= a.c then (a.c + b.c) / 2 else a.c)
		end
		a.c = max(weit, min(a.c, will))
	end
	for _, b in R do
		if b.weg then continue end
		local will, weit = math.huge, min(an(b.e, Y[b.k0]), an(b.e, Y[b.k1 + 1]))
		for k = b.k0, b.k1 do
			local a = wL[k * 1000 + rechts[b.e][k]]
			will = min(will, if a and not a.weg and a.c >= b.c then a.c - luft else b.c)
		end
		b.c = min(weit, max(b.c - luft, will))
	end
	-- Geht das Vieleck über dem Ende eines Trapezes weiter? Dann ragt es eine Spur hinein, sonst bliebe dort ein Haarriss
	local function weiter(k: number, y: number, xa: number, xb: number): boolean
		for _, p in paare[k] or {} do
			if min(xb, an(p[2], y)) - max(xa, an(p[1], y)) > 0.02 then return true end
		end
		return false
	end
	for seite, l in { L, R } do
		local z = if seite == 1 then 1 else -1
		for _, a in l do
			if a.weg then continue end
			local y0, y1 = Y[a.k0], Y[a.k1 + 1]
			local x0, x1 = an(a.e, y0), an(a.e, y1)
			local p0, p1 = max(0, (a.c - x0) * z), max(0, (a.c - x1) * z) -- Länge oben und unten
			local steil = (p1 - p0) / (y1 - y0)
			if p0 > 0.02 and weiter(a.k0 - 1, y0, min(x0, a.c), max(x0, a.c)) then
				local d = if steil > 0 then min(luft, p0 / steil) else min(luft, 0.12 / (1e-6 - steil)) -- flache Kanten würden sonst als Haar hinausstehen
				y0, p0 = y0 - d, p0 - steil * d
			end
			if p1 > 0.02 and weiter(a.k1 + 1, y1, min(x1, a.c), max(x1, a.c)) then
				local d = if steil < 0 then min(luft, p1 / -steil) else min(luft, 0.12 / (1e-6 + steil))
				y1, p1 = y1 + d, p1 + steil * d
			end
			local h = y1 - y0
			if max(p0, p1) < 1e-3 then continue end
			local my = (y0 + y1) / 2
			local gerade = abs(p0 - p1) < 0.01
			local b = if gerade then max(p0, p1) else p0 + p1
			local mx = a.c - z * b / 2
			local st: Stueck = { x = mx * c - my * s, y = mx * s + my * c, b = b, h = h, r = grad }
			if not gerade then st.schnitt = deg(atan2(p0 - p1, -z * h)) end
			if not e[a.e].m then st.kante = st.schnitt or (if seite == 1 then 180 else 0) end
			table.insert(aus, st)
		end
	end
	return aus
end

-- schleifen: erste = außen, weitere = Löcher. luft = so weit überlappen sich die Stücke. maske: Nur was darin liegt, bleibt übrig (ohne = true: nur was
-- außerhalb liegt) – so bekommt eine Form Streifen, Zacken oder Glanz, die genau an ihrem Rand enden.
-- richtungen: nur diese Winkel probieren (Kontur und Schatten haben dieselben Kanten wie die Form: Was für sie gut war, passt auch hier und spart Zeit).
-- Zweiter Rückgabewert: die besten zwei Winkel.
F.pause = nil :: (() -> ())? -- wird zwischen zwei Versuchen gerufen: Hier darf der Maler auf das nächste Bild warten
F.VERSUCHE = 14 -- so viele Richtungen werden höchstens probiert
F.NACHSEHEN = 6 -- … wenn schon gute bekannt sind
function F.zerlegen(schleifen: { Schleife }, luft: number?, maske: { Schleife }?, ohne: boolean?, richtungen: { number }?): ({ Stueck }, { number })
	local kanten: { { number } } = {}
	for nr, l in { schleifen, maske or {} } do
		for _, p in l do
			local n = #p // 2
			for i = 1, n do
				local j = i % n + 1
				table.insert(kanten, { p[i * 2 - 1], p[i * 2], p[j * 2 - 1], p[j * 2], nr - 1 })
			end
		end
	end
	local art = if not maske then 0 elseif ohne then 2 else 1
	if #kanten < 3 then return {}, {} end
	-- Wo sich Kanten kreuzen, braucht es zusätzliche Schnitte
	local kreuz: { number } = {}
	for i = 1, #kanten do
		local a = kanten[i]
		local ux, uy = a[3] - a[1], a[4] - a[2]
		for j = i + 1, #kanten do
			local b = kanten[j]
			local vx, vy = b[3] - b[1], b[4] - b[2]
			local n = ux * vy - uy * vx
			if abs(n) < 1e-9 then continue end
			local t = ((b[1] - a[1]) * vy - (b[2] - a[2]) * vx) / n
			local u = ((b[1] - a[1]) * uy - (b[2] - a[2]) * ux) / n
			if t > 1e-6 and t < 1 - 1e-6 and u > 1e-6 and u < 1 - 1e-6 then
				table.insert(kreuz, a[1] + ux * t)
				table.insert(kreuz, a[2] + uy * t)
			end
		end
	end
	-- Richtungen: längs und quer zu jeder Kante, die langen zuerst
	local winkel: { { number } } = {}
	for _, k in kanten do
		local dx, dy = k[3] - k[1], k[4] - k[2]
		table.insert(winkel, { atan2(dy, dx), dx * dx + dy * dy })
	end
	table.sort(winkel, function(a: { number }, b: { number }): boolean return a[2] > b[2] end)
	local probiert: { number } = {}
	local bestes: { Stueck }? = nil
	local zahl, gross = 1e9, 1e9
	local gut: { number } = {}
	local function probiere(phi: number)
		for _, x in probiert do
			local d = abs(x - phi)
			if min(d, math.pi - d) < 0.012 then return end
		end
		table.insert(probiert, phi)
		if F.pause then F.pause() end
		local l = versuch(kanten, kreuz, phi, luft or 0.07, zahl, art)
		if l and #l > 0 and #l <= zahl then
			local a = 0
			for _, st in l do a += st.b * st.h end
			if #l < zahl or a < gross then
				bestes, zahl, gross = l, #l, a
				gut = { phi, gut[1] }
			end
		end
	end
	for _, phi in richtungen or {} do probiere(phi) end
	for _, w in winkel do
		if #probiert >= (if richtungen then F.NACHSEHEN else F.VERSUCHE) then break end
		for quer = 0, 1 do probiere((w[1] + quer * math.pi / 2) % math.pi) end
	end
	return bestes or {}, gut
end

-- ---------- Glatte Bahnen ----------
-- Catmull-Rom durch die Punkte. Punkte: { x, y, x, y, … }. Gibt für jeden Punkt den Griff (ein Drittel der Tangente) dazu: { x, y, gx, gy }
function F.griffe(p: { number }, zu: boolean?, straff: number?): { { number } }
	local n = #p // 2
	local k = (1 - (straff or 0)) / 6
	local l: { { number } } = {}
	for i = 1, n do
		local v, w = i - 1, i + 1
		if zu then v, w = (i - 2) % n + 1, i % n + 1 else v, w = max(1, v), min(n, w) end
		local mal = if not zu and (i == 1 or i == n) then 2 else 1
		l[i] = { p[i * 2 - 1], p[i * 2], (p[w * 2 - 1] - p[v * 2 - 1]) * k * mal, (p[w * 2] - p[v * 2]) * k * mal }
	end
	return l
end
-- Zwischenpunkte auf der glatten Bahn; w = weitere Werte je Punkt (zum Beispiel die Dicke), sie laufen glatt mit
function F.abtasten(p: { number }, je: number, zu: boolean?, w: { number }?): ({ number }, { number })
	local g = F.griffe(p, zu)
	local n = #g
	local aus: { number }, dicke: { number } = {}, {}
	for i = 1, if zu then n else n - 1 do
		local a, b = g[i], g[i % n + 1]
		for j = 0, je - 1 do
			local t = j / je
			local u = 1 - t
			local k0, k1, k2, k3 = u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t
			table.insert(aus, k0 * a[1] + k1 * (a[1] + a[3]) + k2 * (b[1] - b[3]) + k3 * b[1])
			table.insert(aus, k0 * a[2] + k1 * (a[2] + a[4]) + k2 * (b[2] - b[4]) + k3 * b[2])
			if w then
				local s = t * t * (3 - 2 * t)
				table.insert(dicke, w[i] + (w[i % n + 1] - w[i]) * (t * 0.5 + s * 0.5))
			end
		end
	end
	if not zu then
		table.insert(aus, g[n][1])
		table.insert(aus, g[n][2])
		if w then table.insert(dicke, w[n]) end
	end
	return aus, dicke
end
-- Richtung (Einheitsvektor) an jedem Punkt einer dichten Punktreihe
function F.richtung(p: { number }, i: number, zu: boolean?): (number, number)
	local n = #p // 2
	local v, w = i - 1, i + 1
	if zu then v, w = (i - 2) % n + 1, i % n + 1 else v, w = max(1, v), min(n, w) end
	local dx, dy = p[w * 2 - 1] - p[v * 2 - 1], p[w * 2] - p[v * 2]
	local l = max(1e-9, sqrt(dx * dx + dy * dy))
	return dx / l, dy / l
end
-- Aus einer dichten Punktreihe höchstens n Stützpunkte machen (für Path2D, dazwischen läuft die Kurve glatt)
function F.ausduennen(p: { number }, n: number): { number }
	local m = #p // 2
	if m <= n then return p end
	local l: { number } = {}
	for i = 0, n - 1 do
		local j = floor(1 + i * (m - 1) / (n - 1) + 0.5)
		table.insert(l, p[j * 2 - 1])
		table.insert(l, p[j * 2])
	end
	return l
end

-- Alle Strecken einer Geraden, die im Vieleck liegen (für Schraffuren): Punkte (x, y) mit x·nx + y·ny = ab; zurück: Stellen längs (−ny, nx)
function F.sehnen(schleifen: { Schleife }, nx: number, ny: number, ab: number): { number }
	local l: { number } = {}
	for _, p in schleifen do
		local n = #p // 2
		for i = 1, n do
			local j = i % n + 1
			local a, b = p[i * 2 - 1] * nx + p[i * 2] * ny - ab, p[j * 2 - 1] * nx + p[j * 2] * ny - ab
			if (a >= 0) ~= (b >= 0) then
				local t = a / (a - b)
				local x, y = p[i * 2 - 1] + (p[j * 2 - 1] - p[i * 2 - 1]) * t, p[i * 2] + (p[j * 2] - p[i * 2]) * t
				table.insert(l, -x * ny + y * nx)
			end
		end
	end
	table.sort(l)
	return l
end

F.rad = rad
return F
