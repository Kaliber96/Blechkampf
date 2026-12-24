--!strict
-- Pinsel für die gesprühten Wandbilder: Rechenhilfen, mit denen die Motive (GraffitiBilder1–3.luau) aus wenigen Punkten lange Striche, Klingen, Zahnreihen
-- und Schraffuren machen. Jede gibt fertige Bausteine für GraffitiBau.luau zurück. Eine Linie ist nur EIN Teil, egal wie lang sie ist – so sind viele
-- Striche möglich, ohne dass es ruckelt.
local P = {}

export type Mehr = { [string]: any }
-- Pinselstrich mit wechselnder Dicke: { x, y, Dicke, x, y, Dicke, … }. Eine einzige Kurve fährt immer engere Schleifen in der Form ab, bis sie voll
-- ist: 1 Teil statt 6 bis 8 wie bei „zug“. fein = Dicke dieser Linie (so stumpf bleiben die Spitzen; bei dicken Formen wird sie von selbst größer).
-- zwei = true: feine Kurve für den Rand, dicke für die Mitte (2 Teile) – auch dicke Formen werden messerscharf.
-- hohl = true: nur der Rand (die Mitte verdeckt später etwas anderes)
function P.strich(p: { number }, f: string, mehr: Mehr?): any
	local t: number = mehr and mehr.fein or 0.5
	local n = #p // 3
	-- x, y oder Dicke an der Stelle u (1 … n), glatt durch alle Punkte
	local function stelle(u: number, k: number): number
		local i = math.clamp(math.floor(u), 1, n - 1)
		local s, o = u - i, (i - 1) * 3 + k
		local a, b, c, d = p[if i > 1 then o - 3 else o], p[o], p[o + 3], p[if i < n - 1 then o + 6 else o + 3]
		return b + 0.5 * s * (c - a + s * (2 * a - 5 * b + 4 * c - d + s * (3 * (b - c) + d - a)))
	end
	local hoch = 0
	for i = 1, n do hoch = math.max(hoch, p[i * 3] / 2) end
	-- Schleifen von außen nach innen: weg = Abstand vom Rand, dick = Dicke der Linie, m = Stützpunkte je Seite, von … bis = Abschnitt
	local function schleifen(weg: number, dick: number, runden: number, m: number, von: number, bis: number): any
		local mx: { number }, my: { number }, mh: { number } = {}, {}, {}
		for j = 1, m do
			local u = von + (bis - von) * (j - 1) / (m - 1)
			mx[j], my[j], mh[j] = stelle(u, 1), stelle(u, 2), stelle(u, 3) / 2 - weg - dick / 2
		end
		local lx: { number }, ly: { number } = {}, {} -- Laufrichtung an jedem Stützpunkt, einmal für alle Schleifen
		for j = 1, m do
			local v, w = math.max(1, j - 1), math.min(m, j + 1)
			local dx, dy = mx[w] - mx[v], my[w] - my[v]
			local l = math.max(1e-6, math.sqrt(dx * dx + dy * dy))
			lx[j], ly[j] = dx / l, dy / l
		end
		local q: { number } = table.create(runden * m * 4, 0)
		local z = 0
		for r = 0, runden - 1 do
			for s = 1, -1, -2 do
				for j = if s == 1 then 1 else m, if s == 1 then m else 1, s do
					local h = math.max(if j == 1 or j == m then dick * 0.15 else 0, mh[j] - r * dick * 0.8) * s -- an den Enden ein kleiner Bogen statt einer Kehre auf der Stelle
					q[z + 1], q[z + 2] = mx[j] - ly[j] * h, my[j] + lx[j] * h
					z += 2
				end
			end
		end
		local b: any = { "kurve", q, dick, zu = true, f = f }
		for k, v in mehr or {} do
			if k ~= "fein" and k ~= "hohl" and k ~= "zwei" then b[k] = v end
		end
		return b
	end
	local gut = if n <= 2 then 4 else math.min(15, (n - 1) * 3 + 1) -- so viele Stützpunkte je Seite braucht die Form, damit sie glatt bleibt
	local mind = if n <= 2 then 3 else math.max(6, gut - 3) -- weniger sähe eckig aus
	if mehr and mehr.hohl then return schleifen(0, t, math.min(2, 30 // gut), gut, 1, n) end
	if not (mehr and mehr.zwei) then
		local r = 1
		while r * mind < 30 and (r + 1) * mind <= 30 and hoch > t * (0.05 + 0.8 * r) do r += 1 end -- so viele Schleifen füllen sie ganz
		t = math.max(t, hoch / (0.05 + 0.8 * r))
		return schleifen(0, t, r, math.min(gut, 30 // r), 1, n)
	end
	-- außen feine Schleifen, innen wenige dicke – aber nur dort, wo die Form breit genug für sie ist
	local aussen = 30 // gut
	local weg, dick, runden: number = 0, 0, 1
	t /= 1.1
	repeat
		t *= 1.1 -- ist die Form riesig, wird auch der Rand dicker
		local voll = t * (0.85 + 0.8 * (aussen - 1)) -- so weit nach innen füllt der Rand allein
		weg = voll - t * 0.5
		runden = math.max(1, math.ceil(((hoch - weg) / (voll * 1.45) - 0.85) / 0.8) + 1)
		dick = (hoch - weg) / (0.85 + 0.8 * (runden - 1))
	until runden * mind <= 30
	local von, bis = 1, n
	while von < n - 0.2 and stelle(von, 3) < dick * 1.3 do von += 0.05 end
	while bis > von + 0.2 and stelle(bis, 3) < dick * 1.3 do bis -= 0.05 end
	local innen = schleifen(weg, dick, runden, math.min(gut, 30 // runden), von, bis)
	innen.ohne = true
	return { "gruppe", teile = { innen, schleifen(0, t, aussen, gut, 1, n) } }
end
-- Viele Klingen, Hörner oder Flammen auf einmal, um plus nach außen verbreitert (für Kontur und Saum): Schmale Enden laufen dabei spitz weiter,
-- breite Enden bleiben, wie sie sind – sie stecken im Körper, dort soll keine Linie quer durchlaufen (rundum = true: auch breite Enden bekommen Rand)
-- Von Hand gesprüht ist kein Rand überall gleich dick: Je Stelle wird er etwas breiter oder schmaler
function P.hand(x: number, y: number, plus: number): number
	local z = math.sin(x * 12.9898 + y * 78.233) * 43758.5453
	return plus * (0.62 + 0.9 * (z - math.floor(z)))
end
function P.klingen(liste: { { number } }, plus: number, f: string, mehr: Mehr?): { any }
	local l: { any } = {}
	local rundum = mehr ~= nil and mehr.rundum == true
	for _, q in liste do
		local p = table.clone(q)
		local n = #p // 3
		for i = 1, n do
			if (i > 1 and i < n) or p[i * 3] < 1.2 or rundum then p[i * 3] += P.hand(p[i * 3 - 2], p[i * 3 - 1], plus) * 2 end
		end
		for e = 1, 2 do
			local i = if e == 1 then 1 else n
			local schmal = q[i * 3] < 1.2
			if (schmal or rundum) and plus > 0 then
				local j = if e == 1 then 2 else n - 1
				local dx, dy = q[i * 3 - 2] - q[j * 3 - 2], q[i * 3 - 1] - q[j * 3 - 1]
				local w = math.max(1e-6, math.sqrt(dx * dx + dy * dy))
				local weit = plus * (if schmal then 2.6 else 0.9)
				p[i * 3 - 2] += dx / w * weit
				p[i * 3 - 1] += dy / w * weit
				if schmal then p[i * 3] = 0.5 end
			end
		end
		local m: Mehr = if mehr then table.clone(mehr) else {}
		m.rundum = nil
		if plus > 0 and m.hohl == nil then m.hohl = true end
		table.insert(l, P.strich(p, f, m))
	end
	return l
end
-- Derselbe Strich schmaler (mal) und verschoben, an dünnen Stellen weniger weit (für Licht und Farbe auf einem dunklen Grund)
function P.kleiner(p: { number }, mal: number, dx: number, dy: number): { number }
	local q = table.clone(p)
	for i = 1, #q, 3 do
		local weit = math.min(1, p[i + 2] / 8)
		q[i] += dx * weit
		q[i + 1] += dy * weit
		q[i + 2] = math.max(0.5, q[i + 2] * mal)
	end
	return q
end
-- Leuchtrand um ein Vieleck (oder einen Teil davon, im Uhrzeigersinn) als EINE Kurve: weg = Abstand nach außen, die Ecken bleiben spitz
function P.rand(p: { number }, weg: number, dick: number, f: string, mehr: Mehr?): any
	local n = #p // 2
	local function richtung(i: number): (number, number) -- von Ecke i zur nächsten
		local j = math.clamp(i, 1, n - 1)
		local dx, dy = p[j * 2 + 1] - p[j * 2 - 1], p[j * 2 + 2] - p[j * 2]
		local l = math.max(1e-6, math.sqrt(dx * dx + dy * dy))
		return dx / l, dy / l
	end
	local q: { number } = {}
	for i = 1, n do
		local ax, ay = richtung(i - 1)
		local bx, by = richtung(i)
		local w = math.min(2.8, 1 / math.max(0.05, math.sqrt(math.max(0, (1 + ax * bx + ay * by) / 2)))) -- so weit rückt eine spitze Ecke hinaus
		local mx, my = ay + by, -ax - bx
		local l = math.max(1e-6, math.sqrt(mx * mx + my * my))
		local x, y = p[i * 2 - 1] + mx / l * weg * w, p[i * 2] + my / l * weg * w
		if i > 1 then
			table.insert(q, x - ax * 0.7)
			table.insert(q, y - ay * 0.7)
		end
		table.insert(q, x)
		table.insert(q, y)
		if i < n then
			table.insert(q, x + bx * 0.7)
			table.insert(q, y + by * 0.7)
		end
	end
	local b: any = { "kurve", q, dick, f = f, rund = false }
	for k, v in mehr or {} do b[k] = v end
	return b
end

-- Zahnreihe entlang einer glatten Linie: bahn = { x, y, x, y, … }, lang = { Länge vorn, …, Länge hinten }, seite = 1 (Zähne rechts der Laufrichtung) oder -1.
-- Zurück: Dreiecke als { linker Fuß, Spitze, rechter Fuß } in einer flachen Liste
function P.zahnreihe(bahn: { number }, zahl: number, lang: { number }, seite: number, versatz: number?): { number }
	local n = #bahn // 2
	local function wert(l: { number }, u: number, k: number, von: number, schritt: number): number -- glatt zwischen den Stützwerten
		local i = math.clamp(math.floor(u), 1, k - 1)
		local s = u - i
		local function bei(j: number): number return l[(math.clamp(j, 1, k) - 1) * schritt + von] end
		local a, b, c, d = bei(i - 1), bei(i), bei(i + 1), bei(i + 2)
		return b + 0.5 * s * (c - a + s * (2 * a - 5 * b + 4 * c - d + s * (3 * (b - c) + d - a)))
	end
	local function ort(t: number): (number, number)
		local u = 1 + math.clamp(t, 0, 1) * (n - 1)
		return wert(bahn, u, n, 1, 2), wert(bahn, u, n, 2, 2)
	end
	local z: { number } = {}
	for i = 1, zahl do
		local m = (i - 0.5 + (versatz or 0)) / zahl
		local ax, ay = ort(m - 0.5 / zahl)
		local bx, by = ort(m + 0.5 / zahl)
		local dx, dy = bx - ax, by - ay
		local w = math.max(1e-6, math.sqrt(dx * dx + dy * dy))
		local h = wert(lang, 1 + math.clamp(m, 0, 1) * (#lang - 1), #lang, 1, 1) * (1 + 0.16 * math.sin(i * 2.4)) * seite -- nicht alle gleich lang
		local v = 0.12 * math.sin(i * 1.7) -- und nicht alle gerade
		table.insert(z, ax)
		table.insert(z, ay)
		table.insert(z, (ax + bx) / 2 + dx * v - dy / w * h)
		table.insert(z, (ay + by) / 2 + dy * v + dx / w * h)
		table.insert(z, bx)
		table.insert(z, by)
	end
	return z
end
-- Viele Dreiecke (Zähne, Stacheln) mit Zickzack-Kurven füllen: außen eine feine für scharfe Spitzen, innen eine dicke – 2 Teile für eine ganze Zahnreihe.
-- plus = so viel breiter und nur der Rand (für den Umriss, 1 Teil)
function P.dreiecke(z: { number }, plus: number, f: string, mehr: Mehr?): any
	local fein: number = mehr and mehr.fein or 0.5
	local function zickzack(t: number, weg: number, runden: number, mitte: boolean?): any
		local q: { number } = {}
		for i = 1, #z - 5, 6 do
			local ax, ay, bx, by, cx, cy = z[i], z[i + 1], z[i + 2], z[i + 3], z[i + 4], z[i + 5]
			local a = math.sqrt((bx - cx) ^ 2 + (by - cy) ^ 2)
			local b = math.sqrt((ax - cx) ^ 2 + (ay - cy) ^ 2)
			local c = math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
			local um = math.max(1e-6, a + b + c)
			local r = math.max(1e-6, math.abs((bx - ax) * (cy - ay) - (cx - ax) * (by - ay)) / um) -- Inkreis: Mitte (x, y), Radius r
			local x, y = (a * ax + b * bx + c * cx) / um, (a * ay + b * by + c * cy) / um
			for k = 0, runden - 1 do
				local s = math.max(0.06, 1 - (weg + t / 2 + k * t * 0.8) / r)
				for e = 1, if mitte then 5 else 3 do -- vom rechten Fuß geht es quer zurück zum linken: So füllt sich auch der Ansatz
					local ex, ey = if e == 1 then ax elseif e == 3 and mitte then x elseif e == 5 or (e == 3 and not mitte) then cx else bx, if e == 1 then ay elseif e == 3 and mitte then y elseif e == 5 or (e == 3 and not mitte) then cy else by
					table.insert(q, x + (ex - x) * s)
					table.insert(q, y + (ey - y) * s)
				end
			end
		end
		local b: any = { "kurve", q, t, f = f, eckig = true, rund = false }
		for k, v in mehr or {} do
			if k ~= "fein" then b[k] = v end
		end
		return b
	end
	if plus > 0 then return zickzack(plus + 0.4, -plus, 1) end
	return { "gruppe", teile = { zickzack(1.2, fein * 0.2, math.clamp(600 // #z // 3, 1, 3)), zickzack(fein, 0, 1, true) } }
end
-- Schraffur, die der Form folgt: schneller Zickzack zwischen den glatten Linien a und b (n Striche), alles EINE Kurve
function P.zack(a: { number }, b: { number }, n: number, mehr: Mehr?): any
	local o: Mehr = mehr or {}
	local function an(p: { number }, t: number, k: number): number -- glatt durch alle Punkte, t = 0 … 1
		local m = #p // 2
		local s = math.clamp(t, 0, 1) * (m - 1) + 1
		local i = math.clamp(math.floor(s), 1, math.max(1, m - 1))
		local u = s - i
		local function q(j: number): number return p[(math.clamp(j, 1, m) - 1) * 2 + k] end
		local e, f, g, h = q(i - 1), q(i), q(i + 1), q(i + 2)
		return f + 0.5 * u * (g - e + u * (2 * e - 5 * f + 4 * g - h + u * (3 * (f - g) + h - e)))
	end
	local z = (o.saat or 1) * 7919
	local l: { number } = {}
	for i = 0, n do
		z = z * 16807 % 2147483647
		local w = z / 2147483647 * 0.5 -- wie weit der Strich vor dem Rand aufhört
		local t = i / n
		local x0, y0, x1, y1 = an(a, t, 1), an(a, t, 2), an(b, t + 0.03, 1), an(b, t + 0.03, 2)
		if i % 2 == 1 then
			table.insert(l, x1 + (x0 - x1) * w)
			table.insert(l, y1 + (y0 - y1) * w)
		else
			table.insert(l, x0 + (x1 - x0) * w * 0.3)
			table.insert(l, y0 + (y1 - y0) * w * 0.3)
		end
	end
	return { "kurve", l, o.dick or 0.36, f = o.f or "kontur", rund = false, st = o.st or 3 }
end

-- x (k = 1), y (k = 2) oder Dicke (k = 3) eines Strichs { x, y, Dicke, … } an der Stelle u (1 = erster Punkt), glatt durch alle Punkte
function P.stelle(p: { number }, u: number, k: number): number
	local n = #p // 3
	local i = math.clamp(math.floor(u), 1, math.max(1, n - 1))
	local s = u - i
	local function bei(j: number): number return p[(math.clamp(j, 1, n) - 1) * 3 + k] end
	local a, b, c, d = bei(i - 1), bei(i), bei(i + 1), bei(i + 2)
	return b + 0.5 * s * (c - a + s * (2 * a - 5 * b + 4 * c - d + s * (3 * (b - c) + d - a)))
end
-- Punkt neben der Mitte eines Strichs: quer = −0,5 (linker Rand in Laufrichtung) … 0,5 (rechter Rand)
function P.neben(p: { number }, u: number, quer: number): (number, number)
	local n = #p // 3
	local v, w = math.max(1, u - 0.05), math.min(n, u + 0.05)
	local dx, dy = P.stelle(p, w, 1) - P.stelle(p, v, 1), P.stelle(p, w, 2) - P.stelle(p, v, 2)
	local l = math.max(1e-6, math.sqrt(dx * dx + dy * dy))
	local q = P.stelle(p, u, 3) * quer
	return P.stelle(p, u, 1) - dy / l * q, P.stelle(p, u, 2) + dx / l * q
end
-- Schraffur an einer Kante eines Strichs entlang: seite = 1 (rechts der Laufrichtung) oder −1, von … bis = Abschnitt (1 = erster Punkt)
function P.kante(p: { number }, seite: number, von: number, bis: number, n: number, mehr: Mehr?): any
	local a: { number }, b: { number } = {}, {}
	for i = 0, 7 do
		local u = von + (bis - von) * i / 7
		local x, y = P.neben(p, u, 0.52 * seite)
		table.insert(a, x)
		table.insert(a, y)
		x, y = P.neben(p, u, 0.14 * seite)
		table.insert(b, x)
		table.insert(b, y)
	end
	return P.zack(a, b, n, mehr)
end

-- Umriss eines Vielecks als EINE Linie (kostet 1 Teil statt eines Teils je Kante). Die Kanten bleiben gerade, die Ecken werden ein wenig rund
function P.umriss(p: { number }, dick: number, f: string, st: number?, d: number?): any
	local q: { number } = {}
	local n = #p // 2
	for i = 1, n do
		local j = i % n + 1
		local x, y, u, v = p[i * 2 - 1], p[i * 2], p[j * 2 - 1], p[j * 2]
		local l = math.max(1e-6, math.sqrt((u - x) ^ 2 + (v - y) ^ 2))
		local s = math.min(0.3, dick * 0.4 / l)
		for _, k in { 0, s, 1 - s } do
			table.insert(q, x + (u - x) * k)
			table.insert(q, y + (v - y) * k)
		end
	end
	return { "kurve", q, dick, zu = true, f = f, st = st, d = d }
end

return P
