--!strict
-- Gesprühte Wandbilder, Teil 1 (gemalt von Graffiti.luau). x nach rechts, y nach unten, Fläche b × h (frei wählbar, hier 100 breit).
-- Ein Motiv ist eine Liste von Bausteinen, von hinten nach vorn. Was es gibt: siehe GraffitiBau.luau (BAU.…) und die Anleitung für die Künstler.
local B: { any } = {}
local Pinsel = require(script.Parent.GraffitiPinsel)

-- SCRAP: Ein Kreissägeblatt fräst sich in die Mauer, quer darüber der Schriftzug wie aus Blech geschnitten. Unten fliegen Funken und Brocken
do
	local SX, SY, SR = 52, 33, 28
	-- Zähne des Sägeblatts: rechtwinklige Dreiecke (je ein Teil), die Schneide zeigt in Laufrichtung. von … bis = welche (die anderen verdeckt der Schriftzug).
	-- Zurück: die Zähne und ihr gemeinsamer Umriss (eine Linie)
	local function zaehneSaege(von: number, bis: number, f: string): ({ any }, any)
		local t: { any }, rand: { number } = {}, {}
		for i = von, bis do
			local w = math.rad(i * 18.5)
			local c, s = math.cos(w), math.sin(w)
			local innen, aussen, breit = SR - 3, SR + (if i == -5 then 2 else 6), 9.4 -- einer ist abgebrochen
			local ax, ay, sx, sy, bx, by = SX + c * innen, SY + s * innen, SX + c * aussen, SY + s * aussen, SX + c * innen + s * breit, SY + s * innen - c * breit
			table.insert(t, { "vieleck", { ax, ay, sx, sy, bx, by }, f = f })
			for _, v in { bx, by, sx, sy } do table.insert(rand, v) end
			if i == bis then
				table.insert(rand, ax)
				table.insert(rand, ay)
			end
		end
		return t, Pinsel.umriss(rand, 2.4, "kontur", 2)
	end
	local function kreisbogen(r: number, von: number, bis: number, n: number): { number }
		local q: { number } = {}
		for i = 0, n do
			local w = math.rad(von + (bis - von) * i / n)
			table.insert(q, SX + math.cos(w) * r)
			table.insert(q, SY + math.sin(w) * r)
		end
		return q
	end
	local t: { any } = {
		{ "nebel", 34, 34, 34, 28, d = 0.4 },
		{ "nebel", 72, 30, 28, 28, d = 0.42 },
		{ "rauch", 84, 52, 18, 14, f = "neben", d = 0.55 },
	}
	table.insert(B, { n = "SCRAP", b = 100, h = 68, farben = "feuer", gut = { "rot", "gift", "weiss", "eis", "violett" }, wort = "SCRAP", teile = t })
	local function dazu(l: { any }) for _, k in l do table.insert(t, k) end end
	local oben, randOben = zaehneSaege(-8, -2, "licht-30")
	local unten, randUnten = zaehneSaege(2, 3, "licht-50")
	local links, randLinks = zaehneSaege(7, 7, "licht-50")
	dazu({ randOben, randUnten, randLinks, { "kreis", SX, SY, SR + 1.2, f = "kontur" } })
	dazu(oben)
	dazu(unten)
	dazu(links)
	dazu({
		{ "kreis", SX, SY, SR, f = "licht-8", f2 = "licht-62", winkel = 70 },
		{ "kurve", kreisbogen(SR - 0.3, 0, 330, 16), 0.7, zu = true, f = "kontur", st = 2 },
		{ "kurve", kreisbogen(SR - 4.4, -165, -20, 9), 0.6, rund = false, f = "kontur", st = 2 },
		{ "kurve", kreisbogen(SR - 6, -150, -50, 9), 0.4, rund = false, f = "licht", st = 3 },
		{ "kurve", kreisbogen(SR - 4.4, 20, 170, 9), 0.6, rund = false, f = "kontur", st = 2 },
		{ "kurve", kreisbogen(SR - 7, 40, 140, 9), 0.4, rund = false, f = "licht-30", st = 3 },
		{ "nebel", SX - 13, SY - 19, 12, 6, d = 0.25, f = "licht", st = 2, korn = 0.3 },
		{ "nebel", SX + 14, SY + 17, 15, 9, d = 0.15, f = "kontur", st = 2 },
		{ "nebel", SX - 14, SY + 18, 12, 6, d = 0.3, f = "haupt-20", st = 2 },
		Pinsel.zack({ SX + 8, SY - 26, SX + 16, SY - 22, SX + 22, SY - 15 }, { SX + 7, SY - 20, SX + 13, SY - 17, SX + 17, SY - 12 }, 26, { dick = 0.45 }),
		Pinsel.zack({ SX - 20, SY + 17, SX - 9, SY + 25, SX + 4, SY + 27 }, { SX - 16, SY + 14, SX - 7, SY + 20, SX + 4, SY + 22 }, 34, { dick = 0.45, saat = 2 }),
		-- unten steckt das Blatt in der Mauer
		{ "vieleck", { 19, 60, 30, 55.4, 36, 57.6, 47, 54.6, 62, 57, 74, 54.6, 84, 60.4, 70, 66.4, 58, 63.6, 45, 67, 33, 63.6 }, f = "wand+34", volumen = 1.4, st = 3 },
		{ "vieleck", { 22, 60, 47, 56.4, 62, 58.4, 80, 60.4, 58, 62.4, 45, 65 }, f = "kontur" },
		{ "nebel", 52, 60, 16, 3, d = 0.35, f = "neben", st = 3 },
		{ "gruppe", kontur = 0.7, st = 2, weich = 0, teile = {
			{ "laeufer", 14.6, 44, 14, 1.2, f = "neben", ansatz = false },
			{ "laeufer", 83, 38, 14, 1.3, f = "neben", ansatz = false, st = 3 },
		} },
		{ "gruppe", kontur = 1.6, saum = 0.8, saumf = "glut", schatten = { 2, 2.6 }, dreh = -6, x = 49.4, y = 31, mal = 0.78, weich = 0, teile = {
			{ "schriftzug", "SCRAP", 0, 0, 27, gross = 1.12, wackel = 0.8, volumen = 3.4 },
		} },
		{ "gruppe", dreh = -6, x = 49.4, y = 31, mal = 0.78, teile = {
			{ "nebel", -48, 12, 12, 6, d = 0.1, f = "neben", korn = 0.9, st = 2 },
			{ "nebel", -24, 10, 12, 6, d = 0.1, f = "neben", korn = 0.9, st = 2 },
			{ "nebel", 0, 12, 12, 6, d = 0.1, f = "neben", korn = 0.9, st = 2 },
			{ "nebel", 24, 10, 12, 6, d = 0.1, f = "neben", korn = 0.9, st = 2 },
			{ "nebel", 44, 6, 10, 7, d = 0.1, f = "neben", korn = 0.9, st = 2 },
			-- Dreck und schnelle Schraffur
			Pinsel.zack({ -49, 5.4, -53.4, 13.6 }, { -40.6, 4.6, -42.4, 11.6 }, 15, { dick = 0.55, saat = 3, st = 2 }),
			Pinsel.zack({ -9.4, 0, -10.6, 14 }, { -4.6, 1, -5.6, 11 }, 16, { dick = 0.55, saat = 4, st = 2 }),
			Pinsel.zack({ 14, -1, 8.6, 13 }, { 18, 0, 13.6, 11.6 }, 16, { dick = 0.55, saat = 5, st = 2 }),
			Pinsel.zack({ 33.4, -1, 32.6, 14 }, { 38.6, 0, 37.4, 11.6 }, 16, { dick = 0.55, saat = 6, st = 2 }),
		} },
		{ "spritzer", 50, 32, 48, 8, f = "neben", gr = { 0.2, 0.9 } },
	})
	-- Funken
	for i, k in {
		{ 74, 59.4, 1.3, 84, 53, 1, 97, 50, 0.2 }, { 75, 60, 1.2, 86, 58, 0.9, 98, 60, 0.2 }, { 72, 58.6, 1, 79, 51, 0.8, 89, 45, 0.2 },
		{ 73, 60.6, 0.9, 82, 62, 0.7, 91, 66, 0.2 }, { 76, 57, 0.6, 88, 53.6, 0.5, 94, 54, 0.2 },
	} do table.insert(t, Pinsel.strich(k, if i % 2 == 1 then "glut" else "neben", { fein = 0.3, st = if i < 3 then 1 else 3 })) end
end

-- ---------- Dämonen und Schädel ----------
-- Rechenhilfen nur für diese Datei: Sie machen aus wenigen Punkten lange Linien. Eine Linie ist nur ein Teil,
-- egal, wie lang sie ist. So sind viele Striche möglich, ohne dass es ruckelt.
type Punkte = { number }
-- Glatte Bahn durch die Punkte (Catmull-Rom), je Abschnitt je Punkte
local function bahn(p: Punkte, je: number, zu: boolean?): Punkte
	local n = #p // 2
	local l: Punkte = {}
	local function q(i: number, k: number): number
		if zu then i = (i - 1) % n + 1 else i = math.clamp(i, 1, n) end
		return p[i * 2 - 2 + k]
	end
	for i = 1, if zu then n else n - 1 do
		for j = 0, je - 1 do
			local t = j / je
			for k = 1, 2 do
				local a, b, c, d = q(i - 1, k), q(i, k), q(i + 1, k), q(i + 2, k)
				table.insert(l, 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t))
			end
		end
	end
	if not zu then
		table.insert(l, p[n * 2 - 1])
		table.insert(l, p[n * 2])
	end
	return l
end
-- Punkte für eine glatte Linie um ein Vieleck: Die Ecken mit den Nummern in spitz bleiben scharf, die anderen werden rund
local function rund(p: Punkte, spitz: { number }?, offen: boolean?): Punkte
	local n = #p // 2
	local l: Punkte = {}
	local function zwischen(i: number, j: number)
		i, j = (i - 1) % n + 1, (j - 1) % n + 1
		for k = 1, 2 do table.insert(l, p[i * 2 - 2 + k] * 0.78 + p[j * 2 - 2 + k] * 0.22) end
	end
	for i = 1, n do
		local s = spitz ~= nil and table.find(spitz, i) ~= nil
		if s and not (offen and i == 1) then zwischen(i, i - 1) end
		table.insert(l, p[i * 2 - 1])
		table.insert(l, p[i * 2])
		if s and not (offen and i == n) then zwischen(i, i + 1) end
	end
	return l
end
-- Tuschestrich, der an- und abschwillt: dieselbe Bahn dreimal, jedes Mal kürzer und dicker (nur 3 Teile)
local function strich(p: Punkte, dick: number, o: any?): any
	local q = bahn(p, 6)
	local n = #q // 2
	local oo = o or {}
	local teile: { any } = {}
	for i, s in { { 0, 1, 0.42 }, { 0.1, 0.86, 0.74 }, { 0.24, 0.7, 1 } } do
		if oo.fein and i == 3 then break end
		local a, b = math.floor(1 + (n - 1) * s[1] + 0.5), math.floor(1 + (n - 1) * s[2] + 0.5)
		if oo.keil then a = 1 end -- vorn breit, hinten spitz
		if oo.wurzel then b = n end -- umgekehrt
		local l: Punkte = {}
		for k = a, b do
			table.insert(l, q[k * 2 - 1])
			table.insert(l, q[k * 2])
		end
		table.insert(teile, { "kurve", l, dick * s[3], rund = false, f = oo.f or "kontur", d = oo.d })
	end
	return { "gruppe", st = oo.st, teile = teile }
end
-- Alle Bausteine gemeinsam schief stellen: Malen geht gerade leichter, hängen soll es mit Schwung
local function schief(x: number, y: number, dreh: number, mal: number, teile: { any }): { any }
	local l = {}
	for i, t in teile do l[i] = { "gruppe", name = t.name or t[1], x = x, y = y, dreh = dreh, mal = mal, teile = { t } } end
	return l
end
-- Schraffur, die der Form folgt: Zickzack zwischen zwei Linien a und b (n Striche), alles EINE Kurve wie aus der Dose in einem Zug
local function zack(a: Punkte, b: Punkte, n: number, dick: number, f: string, o: any?): any
	local oo = o or {}
	local qa, qb = bahn(a, 8), bahn(b, 8)
	local function an(q: Punkte, t: number): (number, number)
		local m = #q // 2
		local s = math.clamp(t, 0, 1) * (m - 1)
		local i = math.min(math.floor(s), m - 2)
		local u = s - i
		return q[i * 2 + 1] + (q[i * 2 + 3] - q[i * 2 + 1]) * u, q[i * 2 + 2] + (q[i * 2 + 4] - q[i * 2 + 2]) * u
	end
	local z = (oo.saat or 1) * 7919
	local function wackel(): number
		z = z * 16807 % 2147483647
		return z / 2147483647 - 0.5
	end
	local l: Punkte = {}
	for i = 0, n do
		local t = i / n
		local x0, y0 = an(qa, t)
		local x1, y1 = an(qb, t + (oo.schraeg or 0))
		if i % 2 == 1 then x0, y0, x1, y1 = x1, y1, x0, y0 end
		local w = wackel() * (oo.wild or 0.16)
		table.insert(l, x0 + (x1 - x0) * w)
		table.insert(l, y0 + (y1 - y0) * w)
	end
	return { "kurve", l, dick, f = f, rund = false, st = oo.st, d = oo.d }
end
-- Rand eines Zugs { x, y, Dicke, … } als geschlossene Linie (für eine Kontur aus nur einer Kurve oder als Vieleck); je = Zwischenpunkte
local function huelle(p: Punkte, plus: number?, je: number?): Punkte
	local xy: Punkte, d: Punkte = {}, {}
	for i = 1, #p, 3 do
		table.insert(xy, p[i])
		table.insert(xy, p[i + 1])
		table.insert(d, p[i + 2])
	end
	local m = je or 1
	local q = bahn(xy, m)
	local n = #q // 2
	local links: Punkte, rechts: Punkte = {}, {}
	for i = 1, n do
		local a, b = math.max(1, i - 1), math.min(n, i + 1)
		local dx, dy = q[b * 2 - 1] - q[a * 2 - 1], q[b * 2] - q[a * 2]
		local l = math.max(1e-6, math.sqrt(dx * dx + dy * dy))
		local s = (i - 1) / m
		local k = math.min(math.floor(s), #d - 2)
		local w = (d[k + 1] + (d[k + 2] - d[k + 1]) * (s - k)) / 2 + (plus or 0)
		table.insert(links, q[i * 2 - 1] - dy / l * w)
		table.insert(links, q[i * 2] + dx / l * w)
		table.insert(rechts, 1, q[i * 2] - dx / l * w)
		table.insert(rechts, 1, q[i * 2 - 1] + dy / l * w)
	end
	for _, v in rechts do table.insert(links, v) end
	return links
end
-- Fetter Zug aus der Dose: Der Rand läuft in vielen dünnen Stufen weich aus (Kern 1 Teil, weiche Ränder nur auf „Hoch“)
local function dose(p: Punkte, dick: number, f: string, weich: number, d: number?, st: number?): any
	local teile: { any } = {}
	for i, r in { { 1, 0.93 }, { 0.72, 0.9 }, { 0.48, 0.84 }, { 0.26, 0.72 }, { 0.1, 0.5 } } do
		table.insert(teile, { "kurve", p, dick + weich * 2 * r[1], f = f, rund = false, d = r[2], st = 3 })
	end
	table.insert(teile, { "kurve", p, dick, f = f, rund = false, d = d })
	return { "gruppe", name = "dose", st = st, teile = teile }
end
-- Zacke mit Spitze (px, py) zwischen den Fußpunkten a und b: als rechtwinkliges Dreieck nur 1 Teil. Die dritte Seite steckt in der Masse dahinter
local function zacke(px: number, py: number, ax: number, ay: number, bx: number, by: number): Punkte
	local ux, uy, vx, vy = ax - px, ay - py, bx - px, by - py
	local lu, lv = math.sqrt(ux * ux + uy * uy), math.sqrt(vx * vx + vy * vy)
	ux, uy, vx, vy = ux / lu, uy / lu, vx / lv, vy / lv
	local c = math.max(0.25, ux * vx + uy * vy)
	if lu * c > lv then -- a liegt tiefer: rechter Winkel auf der Seite von b
		ux, uy, vx, vy, lu, lv = vx, vy, ux, uy, lv, lu
	end
	local d = math.max(lu, lv * c)
	if d / c > lv * 1.8 then return { px, py, ax, ay, bx, by } end -- zu stumpf: Das dritte Eck käme anderswo heraus
	return { px, py, px + ux * d, py + uy * d, px + vx * d / c, py + vy * d / c }
end
-- Zahnrad als eine einzige Linie: n Zähne um (x, y), r = außen, tief = Zahnhöhe
local function rad(x: number, y: number, r: number, n: number, tief: number, flach: number?, dreh: number?): Punkte
	local l: Punkte = {}
	for i = 0, n - 1 do
		for _, s in { { 0.04, 0 }, { 0.2, 1 }, { 0.5, 1 }, { 0.66, 0 } } do
			local w = (i + s[1]) / n * math.pi * 2 + (dreh or 0)
			local e = r - (1 - s[2]) * tief
			table.insert(l, x + math.cos(w) * e)
			table.insert(l, y + math.sin(w) * e * (flach or 1))
		end
	end
	return l
end
-- Punkte um (x, y) drehen
local function um(p: Punkte, x: number, y: number, grad: number): Punkte
	local c, s = math.cos(math.rad(grad)), math.sin(math.rad(grad))
	local l: Punkte = {}
	for i = 1, #p, 2 do
		table.insert(l, x + c * (p[i] - x) - s * (p[i + 1] - y))
		table.insert(l, y + s * (p[i] - x) + c * (p[i + 1] - y))
	end
	return l
end
-- Punkte verschieben
local function weg(p: Punkte, dx: number, dy: number): Punkte
	local l: Punkte = {}
	for i = 1, #p, 2 do
		table.insert(l, p[i] + dx)
		table.insert(l, p[i + 1] + dy)
	end
	return l
end
-- Kabel: schwarzer Strich, Farbe darauf, dünnes Licht (3 Teile, beliebig lang)
local function kabel(p: Punkte, dick: number, f: string, st: number?): any
	return { "gruppe", name = "kabel", st = st, teile = {
		{ "kurve", p, dick, f = "kontur", rund = false },
		{ "kurve", p, dick * 0.52, f = f, rund = false },
		{ "kurve", weg(p, -dick * 0.1, -dick * 0.12), dick * 0.14, f = f .. "+60", rund = false, st = 3 },
	} }
end
-- Gefülltes Zahnrad: schwarze Scheibe, n gerade Balken durch die Mitte (je 2 Zähne), Scheibe, Loch, Achse (n + 4 Teile)
local function zahnrad(x: number, y: number, r: number, n: number, f: string, dreh: number?, o: any?): any
	local oo = o or {}
	local teile: { any } = { { "kreis", x + 0.3, y + 0.4, r + 1.3, f = "kontur", st = 2 } }
	for i = 0, n - 1 do
		local w = math.rad(dreh or 0) + i / n * math.pi
		local c, s = math.cos(w) * r, math.sin(w) * r
		table.insert(teile, { "kapsel", x - c, y - s, x + c, y + s, r * 2 / n * 1.02, flach = true, f = f })
	end
	table.insert(teile, { "kreis", x, y, r * 0.78, f = f })
	table.insert(teile, { "kreis", x, y, r * 0.5, f = "kontur" })
	table.insert(teile, { "kreis", x, y, r * 0.24, f = oo.achse or f })
	return { "gruppe", name = "zahnrad", st = oo.st, teile = teile }
end
-- Flammenzunge, Haarsträhne oder Stoffbahn: a und b sind die beiden Ränder von der Wurzel zur Spitze.
-- Dazwischen läuft EINE Linie n-mal hin und her (n × m ≤ 60 Punkte), also nur 1 Teil.
-- o: wild (wie verschieden lang), spitz (je zwei Bahnen treffen sich in einer Spitze), beide (auch an der Wurzel), m, saat, st, d, von, bis
local function zunge(a: Punkte, b: Punkte, n: number, dick: number, f: string, o: any?): any
	local oo = o or {}
	local qa, qb = bahn(a, 8), bahn(b, 8)
	local function an(q: Punkte, t: number, k: number): number
		local s = math.clamp(t, 0, 1) * (#q // 2 - 1)
		local i = math.min(math.floor(s), #q // 2 - 2)
		return q[i * 2 + k] + (q[i * 2 + 2 + k] - q[i * 2 + k]) * (s - i)
	end
	local z = (oo.saat or 1) * 7919
	local m, von = oo.m or 8, oo.von or 0
	local l: Punkte = {}
	local bis, ab = 1, von
	for i = 0, n - 1 do
		if not oo.spitz or i % 2 == 0 then
			z = z * 16807 % 2147483647
			bis = (oo.bis or 1) - (if i == n // 2 then 0 else z / 2147483647 * (oo.wild or 0.12))
		elseif oo.beide then
			z = z * 16807 % 2147483647
			ab = von + z / 2147483647 * (oo.wild or 0.12)
		end
		local t = if n > 1 then i / (n - 1) else 0.5
		for j = 0, m - 1 do
			local e = if i % 2 == 0 then j else m - 1 - j
			local s = ab + (bis - ab) * e / (m - 1)
			local u = t
			if oo.spitz and e == m - 1 then u = math.min(1, (i // 2 * 2 + 0.5) / (n - 1)) end
			if oo.beide and e == 0 then u = math.clamp(((i + 1) // 2 * 2 - 0.5) / (n - 1), 0, 1) end
			for k = 1, 2 do table.insert(l, an(qa, s, k) * (1 - u) + an(qb, s, k) * u) end
		end
	end
	return { "kurve", l, dick, f = f, rund = false, st = oo.st, d = oo.d }
end
-- Wie schief, aber die Punkte zählen ab der Ecke links oben und alles dreht sich um (cx, cy)
local function kippen(cx: number, cy: number, dreh: number, mal: number, teile: { any }): { any }
	local c, s = math.cos(math.rad(dreh)) * mal, math.sin(math.rad(dreh)) * mal
	return schief(cx - c * cx + s * cy, cy - s * cx - c * cy, dreh, mal, teile)
end
-- Schnecke: mit der Dose ausgemalte Scheibe, eine einzige Linie von innen nach außen
local function schnecke(x: number, y: number, r: number, runden: number, flach: number?): Punkte
	local l: Punkte = {}
	local n = 58
	for i = 0, n do
		local t = i / n
		local w = t * runden * math.pi * 2
		local e = r * t ^ 0.8
		table.insert(l, x + math.cos(w) * e)
		table.insert(l, y + math.sin(w) * e * (flach or 1))
	end
	return l
end
-- Linie zwischen den Rändern a und b (t = 0 … 1), von … bis längs: für Falten und Kanten in einer zunge
local function falte(a: Punkte, b: Punkte, t: number, von: number?, bis: number?): Punkte
	local qa, qb = bahn(a, 8), bahn(b, 8)
	local l: Punkte = {}
	for j = 0, 9 do
		local s = (von or 0) + ((bis or 1) - (von or 0)) * j / 9
		for k = 1, 2 do
			local function an(q: Punkte): number
				local u = math.clamp(s, 0, 1) * (#q // 2 - 1)
				local i = math.min(math.floor(u), #q // 2 - 2)
				return q[i * 2 + k] + (q[i * 2 + 2 + k] - q[i * 2 + k]) * (u - i)
			end
			table.insert(l, an(qa) * (1 - t) + an(qb) * t)
		end
	end
	return l
end
-- Falte, die spitz ausläuft: liegt bei t zwischen den Rändern a und b, vorn breit Einheiten breit, 1 Teil
local function falz(a: Punkte, b: Punkte, t: number, breit: number, f: string, o: any?): any
	local oo = o or {}
	local p = falte(a, b, t, oo.von, oo.bis)
	local l: Punkte, r: Punkte = {}, {}
	local n = #p // 2
	for i = 1, n do
		local v, w = math.max(1, i - 1), math.min(n, i + 1)
		local dx, dy = p[w * 2 - 1] - p[v * 2 - 1], p[w * 2] - p[v * 2]
		local e = math.max(1e-6, math.sqrt(dx * dx + dy * dy))
		local q = breit / 4 * (1 - (i - 1) / (n - 1)) ^ 0.6
		table.insert(l, p[i * 2 - 1] - dy / e * q)
		table.insert(l, p[i * 2] + dx / e * q)
		table.insert(r, 1, p[i * 2] - dx / e * q)
		table.insert(r, 1, p[i * 2 - 1] + dy / e * q)
	end
	for _, v in r do table.insert(l, v) end
	return { "kurve", l, breit / 2, f = f, rund = false, st = oo.st, d = oo.d }
end
-- Rand eines Vielecks um plus nach außen gerückt (Ecken im Uhrzeigersinn)
local function aussen(p: Punkte, plus: number): Punkte
	local n = #p // 2
	local l: Punkte = {}
	for i = 1, n do
		local v, w = (i - 2) % n + 1, i % n + 1
		local x, y = p[i * 2 - 1], p[i * 2]
		local ax, ay, bx, by = x - p[v * 2 - 1], y - p[v * 2], p[w * 2 - 1] - x, p[w * 2] - y
		local la, lb = math.sqrt(ax * ax + ay * ay), math.sqrt(bx * bx + by * by)
		local nx, ny = ay / la + by / lb, -ax / la - bx / lb
		local e = math.max(0.5, math.sqrt(nx * nx + ny * ny))
		local s = plus * math.min(1.8, 2 / e) / e
		table.insert(l, x + nx * s)
		table.insert(l, y + ny * s)
	end
	return l
end

-- Oni: Dämonenmaske mit Hörnern und Hauern
do
	-- Dreiviertelansicht nach rechts. Links ausgemalt, rechts nur schnelle Linien im Dunkeln
	local umriss = { 3, -22, 7.5, -31, 13, -23, 24, -19, 35, -27, 32.5, -9, 41, -14, 36.6, -1, 45, 13, 36.6, 19, 42, 32, 30, 38, 24, 50, 17, 44, 9, 50.5, 3, 46, -4, 47, -13, 54, -16, 45, -30, 40, -43, 34, -40, 22, -49, 14.4, -37, 6, -38, -6, -31.8, -10, -42, -29, -18, -20, -9, -23, -4, -32 }
	local masse: { any } = {
		{ "oval", 0, 10, 38, 33, 0 },
		{ "kreis", -28.8, -1.6, 9.6 },
		{ "kreis", 27.4, -2, 9.4 },
		{ "kreis", 28, -11, 5 },
		{ "kasten", 15.4, -17.4, 18, 9.6, 12 },
		{ "kasten", -3, 29, 48, 30, 0, ecke = 7 },
		{ "kasten", 4, 41, 20, 11.6, 0 },
		{ "kasten", 10, -17, 34, 10, 4 },
		{ "vieleck", { -43, 34, -40.6, 21, -41, 10, -20, 10, -20, 43, -30, 40 } },
	}
	for _, z in { { 7.5, -31, 3, -22, 13, -23 }, { 35, -27, 24, -19, 32.5, -9 }, { 41, -14, 32.5, -9, 36.6, -1 }, { 45, 13, 36.6, -1, 36.6, 19 }, { 42, 32, 36.6, 19, 30, 38 }, { 24, 50, 30, 38, 17, 44 }, { 9, 50.5, 17, 44, 3, 46 }, { -13, 54, -4, 47, -16, 45 }, { -49, 14.4, -40, 22, -37, 6 }, { -42, -29, -31.8, -10, -18, -20 }, { -4, -32, -9, -23, 3, -22 }, { 35, -38, 28, -31, 36.6, -33 }, { 41.6, -35.6, 36.6, -33, 42, -28.6 } } do
		table.insert(masse, { "vieleck", zacke(table.unpack(z)) })
	end
	local horn = { -13, -16.4, 13, -26, -22.6, 12.4, -37.4, -30.6, 8.4, -42.4, -40, 3.4, -39.6, -50, 0.2 }
	local stumpf = { 15, -11, 33, -13.6, 45, -25, 42, -28.6, 41.6, -35.6, 36.6, -33, 35, -38, 24, -27.4 }
	table.insert(masse, { "kasten", 28.4, -20.4, 29.3, 16.2, -43.8 })
	for _, m in masse do m.f, m.ohne = "kontur", true end
	table.insert(masse, { "kurve", rund(umriss, { 2, 5, 7, 9, 11, 13, 15, 18, 21, 23, 27, 30 }), 1.8, zu = true, f = "kontur" })
	table.insert(masse, { "kurve", rund(stumpf, { 1, 2, 3, 4, 5, 6, 7, 8 }), 1.6, zu = true, f = "kontur" })
	table.insert(masse, { "kurve", rund(huelle(horn, 0.5), { 5, 6 }), 2, zu = true, f = "kontur" })

	local braue = { 5.4, 8.6, 5.6, -3, -3.7, -10, -15.4, -13.6, -37.5, -24, -26, -9.4, -11.6, -3.2, -2, 1.4 }
	local stirn = { 4.6, -7, 1.4, -19, -4.1, -23, -17.5, -16.4, -5.3, -12.6 }
	local backe = { 0.6, 11.6, -15.4, 9, -24.4, 1, -30, -10, -36.4, -2, -36.6, 6, -45, 14.4, -28.5, 17.4, -1, 15.4 }
	local nase = { 6.4, -2, 13, 6, 19, 10.4, 17.6, 14.4, 9, 17, 0, 17.4, -4.6, 14.4, -2, 10, 3.6, 7 }
	local lippe = { 6.6, 19.4, -6.7, 16.6, -27, 18.6, -38, 23.4, -22, 22, -12.2, 19.2, -4.6, 22, 6.6, 24.4 }
	local kiefer = { -39, 25.4, -27.3, 26.4, -22, 33.4, -8.6, 39.8, 5.4, 41.4, 5, 47, -2.5, 44.6, -10.4, 51.4, -13.5, 43.6, -29.1, 37.4 }
	local hauer = { -20, 37, -29, 33.6, -34, 24, -33.6, 13, -29.6, 2.6, -28.6, 16, -26, 25 }
	local zaehne, unten = {}, {}
	for _, z in { { -26.5, 28.5, -29, 21.5, -23.6, 21 }, { -21.4, 27, -23.4, 20.6, -19, 20 }, { -6.2, 29.4, -8.4, 20, -3.6, 20.6 }, { -1, 28, -3.2, 21, 1.2, 21.6 }, { 3.4, 31.6, 1, 21.8, 5, 22.4 } } do
		table.insert(zaehne, { "vieleck", zacke(table.unpack(z)), f = "licht" })
	end
	for _, z in { { -9.5, 32.6, -12.6, 38.6, -7, 41 }, { -4, 34, -7, 40.6, -1.6, 41.6 }, { 1.6, 33, -1.4, 41.6, 3.8, 42.2 } } do
		table.insert(unten, { "vieleck", zacke(table.unpack(z)), f = "licht-22" })
	end
	table.insert(B, {
		n = "Oni", b = 100, h = 92, farben = "rot", gut = { "pink", "gift", "eis", "weiss", "violett", "feuer" },
		teile = schief(48.6, 46, -7, 0.84, {
			-- Hintergrund: ein fetter Zickzack aus der Dose, Farbe läuft herunter
			dose({ -10, -8, 14, -40, 26, -40, 4, -14, 44, -34, 50, -26, 20, 0, 48, -14, 50, -4, 20, 20, 48, 8, 46, 20, 24, 34 }, 8, "neben", 3, 0.05, 2),
			{ "laeufer", 44, 26, 16, 1.5, f = "neben", st = 2 },
			{ "laeufer", 49, 4, 12, 1.1, f = "neben", st = 3 },
			{ "nebel", -16, 6, 36, 36, d = 0.3, st = 2 },
			{ "nebel", 26, -8, 26, 30, d = 0.45, f = "neben", st = 3 },
			{ "spritzer", 10, -6, 48, 14, kegel = { -40, 2.4 }, f = "neben", st = 3 },
			{ "spritzer", -22, 24, 38, 9, kegel = { 160, 2 }, st = 2 },
			-- schwarze Masse
			{ "gruppe", kontur = 0, weich = 0.9, st = 2, teile = masse },
			-- Hörner: links lang, rechts abgebrochen, ein Splitter fliegt noch
			{ "zug", horn, f = "neben" },
			{ "zug", { -12, -11.2, 4, -25, -17.4, 4, -36, -26.6, 3.2, -41.4, -36, 1.4, -41, -44, 0.2 }, f = "neben-42", st = 3 },
			zack({ 23, -22, 30, -28, 38, -34 }, { 24, -13, 34, -16, 43.6, -26 }, 25, 0.9, "neben", { schraeg = 0.1, wild = 0.3 }),
			-- rechte Hälfte: nur schnelle Striche aus der Dose im Dunkeln
			zack({ 11.5, 1, 20, -5, 31.4, -16 }, { 11.5, -7, 20, -13, 32, -20.4 }, 25, 0.9, "haupt", { schraeg = 0.12, wild = 0.3 }),
			zack({ 18, 12, 26, 8, 31, -5 }, { 22.8, 15.4, 32.4, 14, 34, -4 }, 26, 0.9, "haupt", { schraeg = 0.1, wild = 0.3 }),
			zack({ 12, 19, 19, 16.4, 31, 18 }, { 12, 23, 22.6, 20, 32, 21 }, 20, 0.8, "haupt", { schraeg = 0.04, wild = 0.2 }),
			zack({ 9, 42, 20, 39, 28, 32, 31, 25 }, { 9.4, 46, 22, 44, 33, 35, 36, 23 }, 30, 0.9, "neben", { schraeg = 0.05, wild = 0.3 }),
			{ "nebel", 6, 32, 14, 6, f = "haupt", d = 0.2, st = 2 }, -- Glut im Rachen
			-- Zähne: links gemalt, rechts nur ein Zickzack-Strich
			{ "gruppe", teile = unten, st = 2 },
			{ "gruppe", teile = zaehne },
			{ "vieleck", { -18.6, 17, -8.4, 17, -9.6, 27, -13.2, 39, -16.6, 28 }, f = "licht", volumen = 2, dunkel = "licht-45" },
			{ "kurve", { 6.7, 24.6, 9.4, 30.4, 12.4, 24, 15, 28.6, 17.3, 22.8, 21.4, 36.8, 24, 21.4, 26.6, 27.6, 28, 22, 30, 26.4, 31, 21.6 }, 0.9, f = "licht", eckig = true, rund = false },
			{ "kurve", { 7, 42, 9.6, 34.6, 12, 40.8, 14.6, 35.4, 17.4, 40, 20, 34, 22.6, 37.4 }, 0.8, f = "licht", eckig = true, rund = false, st = 3 },
			-- helle Hälfte: Fläche, dunkler Zug, heller Zug, Tuschelinie
			{ "vieleck", stirn, st = 2 },
			{ "kurve", { 4, -8, -5, -13.4, -13, -16 }, 1.8, f = "haupt-38", rund = false, st = 3 },
			{ "kurve", rund(stirn, { 3, 4 }), 1, zu = true, f = "kontur", st = 2 },
			{ "kapsel", -14.6, -15, -6, -12.4, 1.8, f = "kontur", st = 3 },
			{ "vieleck", braue },
			{ "nebel", -4, -1, 10, 7, f = "kontur", d = 0.2, st = 3 },
			{ "nebel", -33, -20, 10, 7, f = "kontur", d = 0.25, st = 3 },
			{ "kurve", { 4, 6.4, -2, -0.4, -11, -5.2, -25, -11.2, -33.6, -20 }, 2.2, f = "haupt-38", rund = false, st = 2 },
			{ "kurve", { 4, -3, -3.6, -8.6, -15, -12, -31, -19.2 }, 1.3, f = "haupt+42", rund = false, st = 3 },
			zack({ -31, -17.6, -16, -10.6, -4, -4 }, { -28, -12.6, -14, -6.6, -2.4, 0 }, 42, 0.4, "kontur", { schraeg = 0.03, wild = 0.7, st = 2 }),
			{ "kurve", rund(braue, { 1, 5 }), 1, zu = true, f = "kontur", st = 2 },
			{ "vieleck", backe },
			{ "nebel", -33, 13, 11, 8, f = "kontur", d = 0.15, st = 3 },
			{ "nebel", -4, 13, 9, 6, f = "kontur", d = 0.2, st = 3 },
			{ "kurve", { -42.6, 14.4, -28, 16, -16, 14.6, -1, 14.2 }, 2.2, f = "haupt-38", rund = false, st = 2 },
			{ "kurve", { -30.4, -6, -27, 2.4, -17, 10.4, -2, 12.8 }, 1.2, f = "haupt+42", rund = false, st = 2 },
			zack({ -36.6, -2, -36.8, 5, -42, 12.6 }, { -31, 0, -30, 8, -31, 15 }, 13, 0.55, "kontur", { schraeg = 0.1, wild = 0.5, st = 3 }),
			zack({ -27, 15.6, -14, 14.6, -2, 14.2 }, { -23, 7.6, -13, 11, -3, 12.4 }, 34, 0.4, "kontur", { schraeg = 0.03, wild = 0.7, saat = 2, st = 2 }),
			{ "kurve", rund(backe, { 4, 7 }), 1, zu = true, f = "kontur", st = 2 },
			{ "vieleck", lippe },
			{ "kurve", { -33, 21.6, -23, 20.8, -12, 18.2, -4, 21, 5.4, 23.2 }, 1.6, f = "haupt-38", rund = false, st = 3 },
			{ "kurve", rund(lippe, { 4 }), 1, zu = true, f = "kontur", st = 2 },
			{ "vieleck", nase },
			{ "nebel", 2, 15, 11, 5, f = "kontur", d = 0.15, st = 3 },
			{ "kurve", { -2, 15.6, 8, 15.4, 17, 13 }, 2.6, f = "haupt-38", rund = false, st = 2 },
			{ "kurve", { 7, 0.6, 12, 6.4, 17, 10 }, 1.3, f = "haupt+42", rund = false, st = 3 },
			{ "kurve", rund(nase, { 3 }), 1, zu = true, f = "kontur", st = 2 },
			{ "kapsel", 0.6, 15.2, 4, 14.4, 2.6, f = "kontur", st = 2 },
			{ "kapsel", 13.2, 13.2, 14.8, 14.2, 1.7, f = "kontur", st = 3 },
			strich({ 1, 4, 3.4, 7, 2.6, 10 }, 1, { fein = true, st = 3 }),
			strich({ -3, 10, -5, 13.4, -3.4, 18 }, 1.2, { fein = true, st = 3 }),
			-- Hauer vor der Lippe, Kiefer davor
			{ "vieleck", hauer, f = "licht", volumen = 2.4, dunkel = "licht-45" },
			{ "kurve", rund(hauer, { 5 }), 1, zu = true, f = "kontur", st = 2 },
			{ "kurve", { 25, 37, 29.4, 30, 31.4, 21, 31.6, 13, 30, 5, 33.6, 13, 34.8, 22, 33, 32, 28, 40 }, 0.9, f = "licht", rund = false },
			{ "vieleck", kiefer },
			{ "nebel", -4, 47, 12, 6, f = "kontur", d = 0.1, st = 3 },
			{ "nebel", -33, 31, 8, 7, f = "kontur", d = 0.3, st = 3 },
			{ "kurve", { -36.6, 27, -28, 35.6, -14, 42, -4, 43.6, 4, 45.2 }, 2.2, f = "haupt-38", rund = false, st = 2 },
			{ "kurve", { -34, 26.8, -28, 28.4, -22.4, 34.8, -9, 41.2, 4, 42.8 }, 1.2, f = "haupt+42", rund = false, st = 3 },
			zack({ -33, 32, -24, 39.4, -12, 44.6, -2, 45.6 }, { -29, 29.6, -21, 35.8, -10, 41.2, -1, 42.8 }, 44, 0.4, "kontur", { schraeg = 0.03, wild = 0.7, saat = 3, st = 2 }),
			{ "kurve", rund(kiefer, { 1, 6, 7, 8 }), 1, zu = true, f = "kontur", st = 2 },
			-- Hornringe und Schraffur
			zack({ -42.6, -38, -37, -26.6, -26.6, -17.8, -14, -11.6 }, { -40, -40, -34, -30, -25, -21.6, -14, -16 }, 46, 0.4, "kontur", { schraeg = 0.03, wild = 0.7, saat = 4, st = 3 }),
			{ "kurve", { -20, -13, -18.6, -18, -20.6, -25 }, 0.8, f = "kontur", rund = false, st = 3 },
			{ "kurve", { -26, -16.6, -24.8, -22, -27, -28.4 }, 0.8, f = "kontur", rund = false, st = 3 },
			{ "kurve", { -32, -21.6, -31, -26, -33.4, -32.4 }, 0.8, f = "kontur", rund = false, st = 3 },
			-- Augen
			{ "nebel", -8, 2, 10, 8, f = "glut", d = 0.3, st = 2 },
			{ "nebel", 22, 2, 9, 8, f = "glut", d = 0.3, st = 2 },
			{ "vieleck", { 2.6, 8.2, -4, 3.8, -13.8, -1.2, -27.5, -7.6, -20.4, 1.8, -10.6, 7.6 }, f = "glut", volumen = 3, dunkel = "neben" },
			{ "vieleck", { 13.1, 8.2, 17.1, 3.8, 22.7, -1.2, 30, -8, 26.8, 1.8, 22.1, 7.6 }, f = "glut", volumen = 3, dunkel = "neben" },
			{ "vieleck", { -9.4, -0.6, -7.4, 4, -9.8, 8.4, -11.6, 3.6 }, f = "kontur" },
			{ "vieleck", { 20.6, -0.4, 22.2, 3.2, 20.2, 7.4, 18.8, 3.6 }, f = "kontur" },
			{ "laeufer", -14, 8.6, 11, 0.9, f = "kontur", st = 2, ansatz = false },
			{ "gruppe", kontur = 0.6, weich = 0, st = 2, teile = { { "laeufer", -27, 38, 9, 1.2 } } },
			-- Licht, Name des Sprayers, Spritzer
			{ "glanz", -20, -27.4, 11, 30, 0.9, st = 3 },
			{ "glanz", -21, -11.6, 8, 24, 0.7, st = 3 },
			{ "vieleck", { 44, -46, 50.6, -43.4, 48.6, -38.4 }, f = "neben", st = 3 },
			{ "kurve", { 44, -46, 50.6, -43.4, 48.6, -38.4 }, 1, zu = true, eckig = true, f = "kontur", st = 3 },
			{ "vieleck", { 50.4, -36, 54, -35, 52.6, -31 }, f = "neben", st = 3 },
			{ "kurve", { 50.4, -36, 54, -35, 52.6, -31 }, 0.8, zu = true, eckig = true, f = "kontur", st = 3 },
			{ "wort", "RAGE", 41, 45, 7.4, schrift = "PermanentMarker", f = "licht", dreh = -8, st = 3 },
			strich({ 33, 50, 41, 48.4, 50, 46.6 }, 0.8, { f = "licht", keil = true, fein = true, st = 3 }),
			{ "kratzer", -10, 42, 12, -24, 3 },
		}),
	})
end

-- Roboter-Totenschädel mit aufgeplatzter Schädeldecke
do
	-- Dreiviertelansicht nach links oben, Maul aufgerissen. Schädeldecke rechts oben weggesprengt, Unterkiefer hängt am Zahnrad.
	-- Licht von links: Die rechte Hälfte liegt im Dunkeln und ist nur schnell hineingekritzelt
	local kopf = { 42, -14, 42, -6, 39, 6, 30, 13, 18, 17, 13, 21.6, 19, 24, 15, 30, -4, 31, -28, 29, -28.6, 17, -35.4, 8.6, -36, -3, -37.6, -10, -39.4, -21, -35, -33, -24.6, -42, -10, -45.6, -4, -46 }
	local riss = { -4, -45.4, -10, -39, -3.6, -36, -7, -29.6, 3.6, -29, 2.4, -23.4, 11.6, -26, 16.6, -21.6, 22.6, -27.6, 27, -23, 36, -29 }
	local dunkel = { -3, -46, -10, -39, -3.6, -36, -7, -29.6, 3.6, -29, 2.4, -23.4, 11.6, -26, 16.6, -21.6, 22.6, -27.6, 27, -23, 40, -32, 24, -48 }
	local hoehleN = { -7, 0, 0, -3, 12, -8, 30, -15, 44, -24, 45, 0, 40, 8, 15, 16, 8, 15.6, 2, 9.6, -5, 5 }
	local hoehleF = { -15, -2, -22, -7, -32, -11.6, -35, -6, -31.6, 3, -26, 8.4, -19, 6.4, -16, 3 }
	local nase = { -11.4, 3.4, -6.6, 11, -5, 17.4, -10, 15.4, -12.4, 17.4, -15.4, 15, -19.6, 16.4, -17, 9.6 }
	local GX, GY, GW = 28, 22, -10
	local kiefer = um({ 30, 27, 32.6, 36, 28, 43.6, 14, 49, 0, 50.6, -14, 51, -25, 47.6 }, GX, GY, GW)
	local kieferH = um({ 15, 48.4, 0, 50.6, -14, 51, -25, 47.6 }, GX, GY, GW)
	local zaehne: { any }, zahnU: { any } = {}, {}
	for _, z in { { -24, 38, -27, 26, -21, 26 }, { -17.5, 43, -21, 27, -14, 27 }, { -10.6, 38, -13.6, 28, -8, 28 }, { -4.6, 39, -7.6, 28, -1.6, 28 }, { 2.4, 43.6, -1.6, 28, 5.4, 28 }, { 8.6, 37, 5.4, 28, 11, 27 }, { 12.6, 34.4, 10.6, 27, 14, 26 } } do
		table.insert(zaehne, { "vieleck", zacke(table.unpack(z)), f = "licht" })
	end
	for _, z in { { -21, 35.6, -24.6, 48, -18.4, 48 }, { -14.4, 37, -18, 48, -11.4, 48 }, { -7.4, 39.4, -10.6, 48, -4.4, 48 }, { -1, 34, -4.4, 48, 2.6, 47.4 }, { 6, 38, 3, 47, 9, 46.6 }, { 11.4, 34, 9.4, 46, 15, 45.6 } } do
		local q = um(z, GX, GY, GW)
		table.insert(zahnU, { "vieleck", zacke(q[1], q[2], q[3], q[4], q[5], q[6]), f = "licht-22" })
	end
	-- Aufgeplatzte Schädeldecke: schwarze Zacken nach rechts oben, nur mit Linien nachgezogen
	local zacken = { { 0, -52, -8, -44, 8, -35 }, { 18, -55, 4, -37, 21, -32 }, { 33, -49, 17, -34, 32, -29 }, { 54, -45, 28, -32, 41, -20 }, { 57, -21, 38, -26, 43, -9 } }
	local schwarz: { any }, linien: { any } = {}, {}
	for i, s in zacken do
		table.insert(schwarz, { "vieleck", s, f = "kontur", ohne = true })
		table.insert(schwarz, { "kurve", rund(s, { 1 }), 2, zu = true, f = "kontur" })
		local mx, my = (s[3] + s[5]) / 2, (s[4] + s[6]) / 2 -- Linie etwas nach innen gerückt
		local l = {}
		for k, q in { { s[3], s[4], 0.34 }, { s[1], s[2], 0.1 }, { s[5], s[6], 0.34 } } do
			table.insert(l, q[1] + (mx - q[1]) * q[3])
			table.insert(l, q[2] + (my - q[2]) * q[3])
		end
		table.insert(linien, { "kurve", l, 0.9, eckig = true, rund = false, f = if i % 2 == 0 then "neben" else "haupt" })
	end
	local nieten = {}
	for _, p in { { -33, -16 }, { -30, -29 }, { -17, -40 }, { -4, -11 }, { 8, -15.6 }, { 21, -18.6 }, { 34, -24 }, { -22, 22.6 }, { 9, 26 } } do
		table.insert(nieten, { "kreis", p[1], p[2], 1.15, f = "kontur" })
		table.insert(nieten, { "kreis", p[1] - 0.3, p[2] - 0.35, 0.5, f = "haupt+65", st = 3 })
	end
	table.insert(B, {
		n = "Blechschaedel", b = 100, h = 92, farben = "eis", gut = { "pink", "weiss", "gift", "rot" },
		teile = schief(48, 41.6, 7, 0.8, {
			dose({ -24, -22, 53, -36, -51, 3, 54, -13, -48, 25, 52, 13, -10, 40 }, 9, "neben", 3, 0.05, 2),
			{ "laeufer", 50, 14, 20, 1.6, f = "neben", st = 2 },
			{ "laeufer", -44, 24, 15, 1.3, f = "neben", st = 3 },
			{ "nebel", -10, -6, 40, 40, d = 0.35, st = 2 },
			{ "spritzer", 24, -28, 46, 14, kegel = { -38, 1.6 }, f = "neben", st = 3 },
			-- Schwarz: Schatten, Umriss und Rachen
			{ "gruppe", kontur = 0, weich = 0.9, st = 2, teile = {
				{ "vieleck", { -25, 26, 20, 20, 36, 30, 24, 46, -22, 56 }, f = "kontur", ohne = true },
				{ "oval", 9, -9, 34.6, 26, 0, f = "kontur", ohne = true },
				{ "kurve", weg(kopf, 1, 1.4), 3.8, f = "kontur", rund = false },
				{ "kurve", kiefer, 14, f = "kontur", rund = false },
			} },
			{ "gruppe", teile = schwarz, st = 2 },
			-- Rachen
			{ "nebel", 0, 42, 18, 8, f = "glut", d = 0.35, st = 2 },
			{ "gruppe", teile = zahnU },
			{ "gruppe", teile = zaehne },
			kabel({ 26, 26, 19, 36, 21, 50 }, 3, "haupt-20", 3),
			kabel({ 20, 24, 12, 34, 16, 48 }, 3.6, "neben", 2),
			-- heller Knochen aus einfachen Formen, darauf die dunkle Seite
			{ "gruppe", teile = {
				{ "oval", 0.6, -16, 39, 28, 0 },
				{ "kasten", -7, 14, 42, 32, 0 },
				{ "vieleck", { -37, -4, -35, 8.6, -27, 18, -20, 0 } },
			} },
			{ "vieleck", dunkel, f = "kontur" },
			{ "vieleck", hoehleN, f = "kontur" },
			{ "vieleck", { 9, 15, 12.4, 22, 22, 26, 24, 14 }, f = "kontur" },
			{ "vieleck", hoehleF, f = "kontur" },
			{ "vieleck", nase, f = "kontur" },
			-- ungleichmäßiger Auftrag: breite Züge aus der Dose, kaum heller oder dunkler
			{ "kurve", { -34, -14, -27, -28, -12, -36.6 }, 6, f = "haupt+13", rund = false, st = 3 },
			{ "kurve", { -23, -10, -16, -20, -8, -26 }, 5, f = "haupt-10", rund = false, st = 3 },
			-- weiche Schatten aus der schwarzen Dose
			{ "nebel", -37, -22, 9, 20, f = "kontur", d = 0.3, st = 2 },
			{ "nebel", 6, -24, 17, 7, f = "kontur", d = 0.25, st = 2 },
			{ "nebel", -8, -2, 12, 10, f = "kontur", d = 0.3, st = 2 },
			{ "nebel", -20, 14, 9, 9, f = "kontur", d = 0.4, st = 3 },
			{ "nebel", 9, 20, 10, 9, f = "kontur", d = 0.15, st = 3 },
			{ "kurve", { -7.6, -29, -11.4, -23, -6, -18.6, -9.6, -12, -7.6, -6 }, 0.9, f = "kontur", eckig = true, rund = false, st = 3 },
			-- Töne: dunkle und helle Züge
			{ "kurve", { -36, -8, -29, -13.6, -20, -9.6, -13.6, -5.4 }, 2.6, f = "haupt-38", rund = false, st = 2 },
			{ "kurve", { -26, 27, -12, 28.6, 2, 28.8, 14, 27 }, 3.4, f = "haupt-38", rund = false, st = 2 },
			{ "kurve", { -30, 11, -25.6, 18, -25.4, 25 }, 3, f = "haupt-38", rund = false, st = 2 },
			{ "kurve", { -36, -20, -31, -32, -21, -39.6, -10, -42.4 }, 3.4, f = "haupt+42", rund = false, st = 2 },
			{ "kurve", riss, 0.9, eckig = true, rund = false, f = "haupt+60", st = 2 },
			{ "kurve", kopf, 2, f = "kontur", rund = false, st = 2 },
			-- Schraffur mit dem dünnen Aufsatz: Stirn und Zahnwurzeln
			zack({ -5, -10, 5, -14.6, 16, -19.4, 30, -25 }, { -5, -16, 5, -21, 17, -23.6, 29, -28 }, 46, 0.45, "kontur", { schraeg = 0.03, wild = 0.7, st = 3 }),
			zack({ -24, 25.6, -12, 27, 2, 27.2, 13, 25.6 }, { -23, 20, -12, 21, 2, 21, 12, 19.6 }, 40, 0.45, "kontur", { schraeg = 0.02, wild = 0.7, saat = 2, st = 3 }),
			{ "gruppe", teile = nieten, st = 2 },
			-- Loch
			{ "nebel", 18, -34, 19, 11, f = "glut", d = 0.2, st = 2 },
			{ "gruppe", teile = linien },
			zahnrad(26, -34, 6, 4, "haupt-25", 20, { st = 2 }),
			zahnrad(9, -35, 9.4, 5, "neben", 10),
			-- dunkle Seite
			{ "kurve", { -2, 9.4, 8, 13, 18, 11.6, 28, 5.6, 36, -4 }, 5, rund = false },
			{ "kurve", { 1, 12.6, 9, 14.8, 19, 13.4, 28, 7.8, 35, -1 }, 1.8, f = "haupt-38", rund = false, st = 2 },
			{ "kurve", { 3, 9.6, 9, 11, 18, 9.6, 26, 4.6, 33.4, -4 }, 1, f = "haupt+50", rund = false, st = 2 },
			strich({ 1, 11, 3.4, 16, 9, 20 }, 1.4, { fein = true, st = 3 }),
			zack({ -34, -4, -33, 4, -30, 10 }, { -30, -8, -28.6, 5, -26, 12 }, 9, 0.6, "kontur", { schraeg = 0.05, wild = 0.4, st = 3 }),
			zack({ 31, -13, 34, -7, 32.4, 1 }, { 37, -17, 39.6, -8, 37, 4 }, 24, 0.9, "haupt", { schraeg = 0.1, wild = 0.3 }),
			{ "kurve", { 40.6, -16, 42.4, -8, 39.6, 4.4, 33, 11 }, 1.1, f = "neben", rund = false, st = 2 },
			-- glühendes Auge
			{ "nebel", 12, -1, 17, 11, f = "glut", d = 0.25, st = 2 },
			{ "kreis", 13, -1.4, 8.4, f = "neben" },
			{ "kreis", 13, -1.4, 6.6, f = "kontur" },
			{ "kreis", 13, -1.4, 5.6, f = "glut" },
			{ "kreis", 13, -1.4, 2.2, f = "licht" },
			{ "kurve", { -8, -3.6, 3, -8.4, 16, -13.6, 36, -22.6 }, 7, rund = false },
			{ "kurve", { -8.6, -2.4, 3, -6.6, 16, -11.6, 37, -20.6 }, 3, f = "haupt-38", rund = false, st = 2 },
			{ "kurve", { -9, -7.4, 2, -12.4, 16, -17.4, 33, -24 }, 1.4, f = "haupt+42", rund = false, st = 2 },
			{ "kurve", { -9, -0.4, 1, -4, 14, -9, 30, -15.6, 43, -25 }, 2, f = "kontur", rund = false },
			-- Unterkiefer
			{ "kurve", kieferH, 9.4, rund = false },
			{ "nebel", 12, 52, 12, 9, f = "kontur", d = 0.1, st = 3 },
			{ "kurve", um({ 15, 44.6, 0, 46.8, -14, 47.2, -24, 44.4 }, GX, GY, GW), 1.2, f = "haupt+50", rund = false, st = 2 },
			{ "kurve", um({ 14, 52, 0, 54, -14, 54.4, -25, 51 }, GX, GY, GW), 2, f = "haupt-38", rund = false, st = 2 },
			zack(um({ -24, 51, -14, 54.4, 0, 54, 14, 52 }, GX, GY, GW), um({ -23, 46, -14, 48.4, 0, 48, 14, 46 }, GX, GY, GW), 42, 0.45, "kontur", { schraeg = 0.03, wild = 0.7, saat = 4, st = 3 }),
			{ "kurve", um({ -7, 45.6, -8.6, 50, -6.4, 55.6 }, GX, GY, GW), 0.9, f = "kontur", rund = false, st = 2 },
			{ "kurve", um({ 14.6, 43, 0, 45.6, -14, 46, -25.6, 43, -28, 52, -14, 56, 0, 55.6, 15, 53.4 }, GX, GY, GW), 1.4, f = "kontur", rund = false, st = 2 },
			zack(um({ 14, 44, 26, 40, 27.6, 30 }, GX, GY, GW), um({ 16, 54, 32, 47, 36, 32 }, GX, GY, GW), 26, 0.9, "haupt", { schraeg = 0.05, wild = 0.3 }),
			zahnrad(28, 22, 10, 6, "neben", 4),
			{ "wort", "SCRAP", -21, -27, 7, schrift = "PermanentMarker", f = "kontur", dreh = -14, d = 0.1, st = 3 },
			-- Kabel am leeren Auge, Farbe läuft
			kabel({ -26, -1, -32, 7, -40, 5, -46, 12, -42, 20 }, 2.8, "neben", 2),
			{ "stern", -41.6, 21, 7, f = "glut", dreh = 20, st = 3 },
			kabel({ -22, 0, -28, 9, -23, 16, -27, 24 }, 2.2, "haupt-30", 3),
			{ "gruppe", kontur = 0.7, weich = 0, st = 2, teile = { { "laeufer", -12, 58, 9, 1.4 } } },
			{ "glanz", -30, -33, 12, -46, 1, st = 3 },
			{ "spritzer", 0, 0, 50, 8, kegel = { -40, 1.8 }, st = 2 },
		}),
	})
end

-- Brennender Schädel
do
	-- Schädel im Profil, rast nach rechts und schreit. Der Fahrtwind reißt die Flammen nach links. Der Schädel bleibt in jedem Farbsatz knochenweiß
	-- Flammenzungen { x, y, Dicke, … } von der Wurzel zur Spitze: hinten die dunklen, vorn die hellen
	local HINTEN = {
		{ 72, 14, 9, 58, 7, 9, 43, 7.6, 6, 27, 2, 0.6 },
		{ 52, 22, 11, 38, 17, 12, 24, 20, 8, 7, 12, 0.6 },
		{ 48, 33, 11, 34, 34, 12, 20, 40, 7.6, 1, 34.6, 0.6 },
		{ 53, 46, 11, 40, 51, 12, 26, 57, 7.4, 6, 55, 0.6 },
		{ 60, 60, 9, 48, 66, 9, 34, 70, 5.4, 17, 69, 0.6 },
	}
	local VORN = {
		{ 64, 13, 8, 50, 12, 9.4, 36, 14, 6, 18, 5.6, 0.6 },
		{ 50, 25, 10, 36, 26.6, 11.4, 21, 29, 6.6, 2.4, 22, 0.6 },
		{ 49, 39, 10, 36, 42.6, 11.4, 22, 48.6, 6.6, 1, 44.6, 0.6 },
		{ 58, 54, 10, 46, 59, 10.4, 32, 63.6, 5.8, 12, 62, 0.6 },
	}
	-- kleine Züngel, die sich oben von den großen lösen
	local ZUENGEL = {
		{ 41, 21, 5, 33, 18.6, 4, 27, 9, 0.6 }, { 40, 38, 5, 30, 35, 4, 21, 26, 0.6 }, { 42, 56, 5, 33, 53, 4, 23, 45, 0.6 }, { 56, 10, 4.4, 51, 6.6, 3.4, 48, 0, 0.6 },
	}
	local feuer: { any } = {}
	local GELB = "haupt~glut:52" -- mittlerer Flammenton: so bleibt es in jedem Farbsatz Feuer
	local function dazu(l: { any })
		for _, k in l do table.insert(feuer, k) end
	end
	local function flamme(l: { { number } }, f: string, kern: string, licht: string?, umriss: number, st: number)
		dazu(Pinsel.klingen(l, umriss, "kontur", { fein = 0.9, st = 2 }))
		for i, p in l do
			table.insert(feuer, Pinsel.strich(p, f, { fein = 0.7 }))
			table.insert(feuer, Pinsel.strich(Pinsel.kleiner(p, 0.52, 0.6, 1), kern, { fein = 0.6, st = st }))
			if licht then table.insert(feuer, Pinsel.strich(Pinsel.kleiner(p, 0.2, 1, 1.6), licht, { fein = 0.5, st = 2 })) end
		end
	end
	dazu(Pinsel.klingen(HINTEN, 2.5, "glut", { fein = 1, st = 3 }))
	dazu(Pinsel.klingen(VORN, 2.5, "glut", { fein = 1, st = 3 }))
	flamme(HINTEN, "haupt-40", "haupt-10", nil, 1.3, 2)
	flamme(ZUENGEL, "haupt-10", GELB, nil, 1.1, 2)
	flamme(VORN, "haupt", GELB, "glut", 1.3, 1)
	for i, p in VORN do -- schnelle Schraffur an den Unterseiten
		table.insert(feuer, Pinsel.zack({ p[1], p[2] + p[3] / 2, p[4], p[5] + p[6] / 2, p[7], p[8] + p[9] / 2 }, { p[1], p[2] + 1, p[4], p[5] + 1, p[7], p[8] + 0.6 }, 40, { saat = i, st = 2 }))
	end
	-- abgerissene Fetzen fliegen hinterher
	dazu(Pinsel.klingen({ { 14, 71.6, 0.6, 7.4, 69.6, 3.6, 1, 62, 0.6 }, { 9.6, 32.6, 0.6, 4, 31, 2.8, -0.6, 26, 0.6 } }, 1, "kontur", { fein = 0.7, st = 2 }))
	table.insert(feuer, Pinsel.strich({ 14, 71.6, 0.6, 7.4, 69.6, 3.6, 1, 62, 0.6 }, GELB, { fein = 0.6, st = 2 }))
	table.insert(feuer, Pinsel.strich({ 9.6, 32.6, 0.6, 4, 31, 2.8, -0.6, 26, 0.6 }, "haupt", { fein = 0.6, st = 2 }))
	local kopf = { 91.4, 29.6, 90, 23, 86, 15.6, 79, 10, 68, 7, 56, 8.4, 47, 14, 43.4, 22, 45, 30, 50, 36, 58, 39, 62, 43, 65, 47.4, 76, 49.4, 93.6, 49, 96, 44.6, 91.4, 41, 91.6, 37, 93.6, 35.6 }
	local kiefer = { 51.6, 36, 50, 48, 53.4, 58.6, 62.6, 66.6, 75, 71.4, 89, 73, 96.4, 69.4, 98, 62.6, 93.6, 57, 88.6, 62.4, 76.6, 63, 66.6, 58.8, 60.6, 52, 58.6, 44, 59, 36 }
	local zaehne: { any } = {}
	for _, z in { { 94.6, 56, 91.4, 47, 96, 46 }, { 88.4, 61, 85.4, 47, 91, 47 }, { 83.4, 55.4, 80.8, 47.6, 85.4, 47.6 }, { 78.8, 58, 76.2, 47.6, 81, 47.6 }, { 74, 55, 71.8, 47, 76.4, 47.4 }, { 69.6, 54.6, 67.2, 46, 72, 46.6 } } do
		table.insert(zaehne, { "vieleck", zacke(table.unpack(z)), f = "licht" })
	end
	local unten = {}
	for _, z in { { 92.4, 54.6, 89, 64, 95, 63 }, { 84.4, 57, 81, 66, 87, 66 }, { 79, 59.4, 76, 65, 81, 66 }, { 73.4, 56.4, 70.4, 64, 76, 65 }, { 68, 56, 65.4, 62, 70.6, 63.6 }, { 63.4, 53, 60.6, 59, 65.8, 61 } } do
		table.insert(unten, { "vieleck", zacke(table.unpack(z)), f = "licht-22" })
	end
	local keile = {}
	for _, z in { { 60, 12.6, 49, 8, 46, 14 }, { 57, 18.6, 43, 16, 42, 22.6 }, { 61, 25, 42, 23.6, 43, 29 }, { 55, 31, 44, 29.6, 47, 35.6 } } do
		table.insert(keile, { "vieleck", z, f = "kontur" })
	end
	local sprung = { 70, 6, 72.6, 11, 69, 14, 73, 18.6 }
	table.insert(B, {
		n = "Feuerschaedel", b = 100, h = 72, farben = "rot", gut = { "feuer", "gift", "pink" },
		teile = kippen(50, 36, 3, 0.93, {
			{ "nebel", 40, 34, 44, 34, d = 0.35, f = "neben" },
			{ "nebel", 74, 40, 26, 30, d = 0.45, f = "glut", st = 2 },
			{ "gruppe", name = "flammen", teile = feuer },
			{ "spritzer", 34, 24, 40, 14, kegel = { 195, 1.6 }, f = "glut" },
			-- Schwarz: Umriss und Rachen
			{ "gruppe", kontur = 0, weich = 0.9, st = 2, teile = {
				{ "vieleck", { 58, 40, 92, 42, 92, 66, 70, 64, 58, 54 }, f = "kontur", ohne = true },
				{ "kurve", rund(kopf, { 1, 15, 16, 19 }), 4, zu = true, f = "kontur" },
				Pinsel.umriss(kiefer, 3.8, "kontur"),
			} },
			{ "nebel", 74, 54, 18, 9, f = "glut", d = 0.1, st = 2 },
			{ "gruppe", teile = unten },
			-- Unterkiefer
			{ "vieleck", kiefer, f = "licht-10", volumen = 3.4, hell = "licht", dunkel = "licht-62" },
			{ "nebel", 54, 52, 7, 13, f = "kontur", d = 0.1, st = 2 },
			{ "nebel", 74, 70, 17, 3.4, f = "kontur", d = 0.3, st = 2, dreh = 9 },
			zack({ 51, 41, 51, 50, 55, 58.6, 64, 65.6, 76, 70 }, { 55.6, 40, 55.4, 48.6, 59.4, 55.6, 66.6, 61.6, 77, 66 }, 60, 0.45, "kontur", { schraeg = 0.02, wild = 0.7, st = 2 }),
			{ "kurve", { 83, 64, 84.4, 67, 82.6, 69, 84, 72.4 }, 0.8, f = "kontur", eckig = true, rund = false, st = 3 },
			-- heller Schädel, hinten in Streifen aufgelöst
			{ "gruppe", teile = {
				{ "oval", 67, 22, 23.4, 15, 0, f = "licht-10" },
				{ "vieleck", { 80, 12, 88, 18, 91.4, 29.6, 89, 31, 93.6, 35.6, 87.6, 36.4, 87, 42, 91.4, 41, 96, 44.6, 93.6, 49, 76, 49.4, 65, 47.4, 60, 36, 66, 26 }, f = "licht-10" },
			} },
			{ "gruppe", teile = keile },
			-- weiche Schatten aus der Dose
			{ "nebel", 50, 27, 13, 14, f = "kontur", d = 0.15, st = 2 },
			{ "nebel", 72, 27, 20, 9, f = "kontur", d = 0.35, st = 2 },
			{ "nebel", 70, 44, 15, 6, f = "kontur", d = 0.05, st = 2 },
			{ "nebel", 62, 13, 15, 5, f = "haupt", d = 0.35, st = 2, dreh = -8 }, -- Feuerschein
			{ "nebel", 88, 44, 6, 6, f = "haupt", d = 0.45, st = 3 },
			{ "kurve", { 74, 9.6, 80.6, 12.6, 86.4, 18, 89.6, 26 }, 1.4, f = "licht", rund = false, st = 2 },
			zack({ 58, 9.4, 68, 8.4, 78, 11, 85, 17 }, { 57, 14, 67.6, 12.6, 75.6, 15, 81.6, 19.6 }, 46, 0.4, "kontur", { schraeg = 0.05, wild = 0.8, saat = 5, st = 2 }),
			-- Augenhöhle, Nase, Wangenhöhle, Jochbogen
			{ "vieleck", { 64.6, 22, 77, 23.8, 89.4, 30, 88, 35, 82, 38.6, 73, 38.4, 65.4, 33 }, f = "kontur" },
			{ "vieleck", { 84.6, 37.4, 88, 35.6, 93, 38, 91, 42, 86.4, 42.6 }, f = "kontur" },
			{ "vieleck", { 58, 38, 76, 42.4, 69, 44.8, 64, 47, 60, 52 }, f = "kontur" },
			strich({ 87, 39.6, 79, 41.8, 68, 40, 54, 34.6 }, 1.5, { st = 2, fein = true }),
			strich({ 91.6, 27, 85, 21.6, 76, 18.8, 66, 18.6 }, 1.3, { st = 2, fein = true, keil = true }),
			zack({ 48, 32, 55, 34, 63, 36.6 }, { 50, 26, 57, 28, 64, 30 }, 15, 0.5, "kontur", { schraeg = 0.12, wild = 0.4, st = 2 }),
			{ "kurve", sprung, 1.5, f = "kontur", eckig = true, rund = false, st = 2 },
			{ "kurve", sprung, 0.6, f = "glut", eckig = true, rund = false, st = 3 },
			-- glühendes Auge mit Lichtschweif
			{ "nebel", 79, 31, 12, 7, f = "glut", d = 0.25, st = 2 },
			{ "vieleck", { 69, 26.6, 78.6, 28.4, 87, 33, 80, 35.6, 72, 33.6 }, f = "glut", volumen = 2, dunkel = "neben" },
			{ "vieleck", { 79.4, 29, 81.2, 32, 79.8, 35, 78.4, 31.8 }, f = "kontur" },
			Pinsel.strich({ 74, 30.4, 5.6, 65, 27.4, 3.4, 56, 24, 1.5, 47, 18.4, 0.3 }, "glut", { fein = 0.5, st = 2 }),
			Pinsel.strich({ 73, 33, 2, 64, 31.4, 1.3, 53, 28.4, 0.3 }, "glut", { fein = 0.4, st = 3 }),
			Pinsel.strich({ 75, 30.6, 2, 65, 27.6, 1.2, 55, 23.4, 0.4 }, "licht", { fein = 0.4, st = 3 }),
			-- obere Zähne mit Wurzeln
			{ "gruppe", teile = zaehne },
			{ "kurve", { 96.4, 46.6, 93.8, 44, 91.2, 47.4, 88.2, 43.2, 85.5, 47.8, 83, 44.6, 80.9, 48, 78.6, 44.2, 76.3, 48, 74, 44.6, 71.9, 47.6, 69.6, 44.2, 66.8, 47 }, 0.9, f = "kontur", rund = false, st = 2 },
			-- Läufer, Funken
			{ "gruppe", kontur = 0.7, weich = 0, st = 2, teile = { { "laeufer", 70, 65, 9, 1.3, f = "licht-10" } } },
		}),
	})
end

-- Sensenmann
do
	-- Kapuze im Wind, Sense im Bogen darüber
	local klinge = { { 92, 5, 78, 0.6, 60, -1, 42, 1, 24, 7, 9, 18, -1, 34 }, { 88, 17, 74, 11.6, 58, 9, 42, 10.6, 27, 15.4, 12, 24, -1, 34 } }
	local stoff = { { 17, 8, 22, 20, 20, 33, 13, 46, 4, 57, -2, 71 }, { 21, 11, 40, 21, 35, 33, 32, 46, 34, 58, 38, 73 } }
	local rand = { { 15, 6, 34, 9, 53, 14.6, 65, 27, 69, 42, 64, 57, 54, 71 }, { 18, 10, 40, 18.6, 52, 25, 59, 33, 60.6, 42, 57, 53, 47, 64 } }
	local schulter = { { 58, 54, 71, 55, 84, 62, 98, 72 }, { 48, 60, 54, 65, 60, 70, 65, 77 } }
	local aermel = { { 58, 50, 66, 46, 75, 39 }, { 62, 68, 73, 64, 82, 52 } }
	local stiel = { 72, 65, 77.6, 49, 86, 25, 91.4, 1 }
	-- Zerfetztes Tuch: satte Bahn, darunter Fransen, die in Spitzen auslaufen
	local function tuch(z: any, f: string, saat: number, dick: number, n: number?): { any }
		local k = n or 12
		return {
			zunge(z[1], z[2], 7, dick + 2.4, "kontur", { saat = saat, wild = 0.12, bis = 0.76, st = 2 }),
			zunge(z[1], z[2], k, 3.2, "kontur", { saat = saat + 9, wild = 0.4, m = 60 // k, spitz = true, st = 2 }),
			zunge(z[1], z[2], 7, dick, f, { saat = saat, wild = 0.12, bis = 0.76 }),
			zunge(z[1], z[2], k, 1.4, f, { saat = saat + 9, wild = 0.4, m = 60 // k, spitz = true }),
		}
	end
	-- Knochenhand: vier Finger greifen um den Stiel. Jeder Knochen ein schwarzer und darauf ein heller Strich, vorn eine Kralle
	local finger, hell = {}, {}
	for i, z in { { 77, 36.4, -2, 1.04, 6 }, { 75.4, 41.4, 3, 1.1, 9 }, { 73.6, 46.4, -1, 1.02, 7 }, { 72.4, 50.8, 6, 0.86, 10 } } do
		local x, y = z[1], z[2]
		local p = um({ x - 7 * z[4], y + 7.4 - i * 1.2, x, y + 1.4, x + 6.8 * z[4], y - 1.2, x + 11.4 * z[4], y + 2 }, x, y, z[3])
		for k = 1, 3 do
			local a, b, c, d = p[k * 2 - 1], p[k * 2], p[k * 2 + 1], p[k * 2 + 2]
			table.insert(finger, { "kapsel", a, b, c, d, 4.2, f = "kontur", st = 2 })
			table.insert(hell, { "kapsel", a + (c - a) * 0.12, b + (d - b) * 0.12, c - (c - a) * 0.12, d - (d - b) * 0.12, if k == 1 then 1.5 else 2.1, f = if k == 3 then "licht-24" else "licht-10" })
			if k > 1 then table.insert(hell, { "kreis", a + (c - a) * 0.1, b + (d - b) * 0.1, 1.35, f = "licht-10", st = 3 }) end
		end
		local ex, ey = p[7], p[8]
		table.insert(finger, { "vieleck", { ex - 1.8, ey - 1.6, ex + 2.6, ey + 0.4, ex - 0.6, ey + z[5] + 1.6 }, f = "kontur", st = 2 })
		table.insert(hell, { "vieleck", { ex - 0.8, ey - 0.4, ex + 1.6, ey + 0.8, ex - 0.2, ey + z[5] - 0.6 }, f = "licht-10" })
	end
	-- Zähne im Dunkeln
	local gebiss = {}
	for i, z in { { 43, 51.4, 12 }, { 44.8, 52.4, 7 }, { 46.7, 52.9, 2 }, { 48.7, 53, -2 }, { 50.6, 52.6, -7 }, { 52.4, 51.8, -12 }, { 54, 50.6, -16 }, { 44.4, 56.6, 10 }, { 46.2, 57.3, 5 }, { 48.1, 57.6, 0 }, { 50, 57.4, -5 }, { 51.8, 56.6, -10 }, { 53.4, 55.4, -14 } } do
		table.insert(gebiss, { "kasten", z[1], z[2], 1.4, if i < 8 then 4 - (i % 2) * 0.8 else 3.2, z[3], f = "glut~haupt:35-22" })
	end
	local DUNKEL = "haupt-66"
	table.insert(B, {
		n = "Sensenmann", b = 100, h = 72, farben = "violett", gut = { "gift", "pink", "eis", "rot", "schwarz" },
		teile = kippen(50, 36, -2, 0.92, {
			{ "nebel", 50, 36, 44, 34, d = 0.35 },
			{ "spritzer", 70, 24, 40, 14, kegel = { -20, 1.8 }, f = "glut", st = 3 },
			-- Mond, mit der Dose ausgekritzelt
			{ "kurve", schnecke(54, 35, 27, 6), 4.6, f = "schatten+10", rund = false },
			{ "kurve", schnecke(52, 33, 23, 5), 1.2, f = "schatten+30", rund = false, st = 3 },
			-- Sense
			zunge(klinge[1], klinge[2], 5, 4, "kontur", { st = 2, wild = 0.03, bis = 0.95 }),
			zunge(klinge[1], klinge[2], 3, 2.4, "kontur", { st = 2, wild = 0 }),
			zunge(klinge[1], klinge[2], 7, 1.9, "neben", { wild = 0.03, bis = 0.95 }),
			zunge(klinge[1], klinge[2], 3, 0.8, "neben", { wild = 0 }),
			{ "nebel", 84, 9, 8, 6, f = "kontur", d = 0.15, st = 2 },
			{ "nebel", 38, 7, 9, 5, f = "kontur", d = 0.2, st = 2 },
			{ "nebel", 20, 14, 12, 6, f = "kontur", d = 0.3, st = 3 },
			{ "kurve", falte(klinge[1], klinge[2], 0.84, 0, 0.93), 2.6, f = "neben+50", rund = false, st = 2 },
			{ "kurve", falte(klinge[1], klinge[2], 0.62, 0, 0.97), 0.7, f = "kontur", rund = false, st = 2 },
			{ "kurve", falte(klinge[1], klinge[2], 0.97, 0, 1), 0.7, f = "licht", rund = false, st = 2 },
			zack(falte(klinge[1], klinge[2], 0.02, 0.44, 0.88), falte(klinge[1], klinge[2], 0.34, 0.46, 0.9), 50, 0.35, "kontur", { wild = 0.7, schraeg = 0.03, st = 2 }),
			zack(falte(klinge[1], klinge[2], 0.04, 0.05, 0.22), falte(klinge[1], klinge[2], 0.5, 0.05, 0.24), 22, 0.35, "kontur", { wild = 0.8, schraeg = -0.04, st = 3 }),
			-- Scharten in der Schneide
			{ "vieleck", { 66, 12.4, 70, 13, 66.6, 8.6 }, f = "kontur", st = 2 },
			{ "vieleck", { 30, 16.4, 33.4, 14.8, 33, 11 }, f = "kontur", st = 2 },
			{ "wort", "DOOM", 60, 2.9, 5.6, schrift = "PermanentMarker", f = "kontur", d = 0.15, dreh = 2, st = 3 },
			{ "kurve", stiel, 5.6, f = "kontur", rund = false, st = 2 },
			{ "kurve", stiel, 3.2, f = "neben-45", rund = false },
			{ "kurve", weg(stiel, -0.8, -0.2), 0.8, f = "neben+20", rund = false, st = 2 },
			-- Bund: Wicklung und Dorn, wo die Klinge am Stiel sitzt
			{ "vieleck", { 90, 6, 100, 8.6, 89, 12 }, f = "kontur", st = 2 },
			{ "vieleck", { 91, 7.4, 97, 8.8, 90.4, 10.8 }, f = "neben" },
			{ "kurve", { 85, 6.4, 88.6, 8, 92.6, 7 }, 1.4, f = "kontur", rund = false, st = 2 },
			{ "kurve", { 84.4, 9.8, 88, 11.6, 92, 10.6 }, 1.4, f = "kontur", rund = false, st = 2 },
			{ "kurve", { 83.6, 13.2, 87, 15, 91, 14 }, 1.4, f = "kontur", rund = false, st = 2 },
			-- Umhang
			{ "vieleck", { 38, 18, 56, 23, 63, 36, 62, 50, 50, 66, 38, 64, 32, 46, 36, 28 }, f = "kontur" },
			{ "gruppe", name = "brust", teile = tuch({ { 36, 58, 33, 65, 31, 73 }, { 54, 60, 54, 67, 56, 76 } }, "haupt-60", 11, 2.6) },
			{ "gruppe", name = "schulter", teile = tuch(schulter, "haupt-45", 3, 2.4) },
			zunge(aermel[1], aermel[2], 5, 5.6, "kontur", { st = 2, wild = 0.02 }),
			zunge(aermel[1], aermel[2], 10, 1.9, "haupt-15", { wild = 0.16, m = 6, spitz = true }),
			{ "nebel", 66, 60, 10, 8, f = "kontur", d = 0.1, st = 2 },
			{ "gruppe", name = "stoff", teile = tuch(stoff, "haupt", 5, 3) },
			{ "nebel", 34, 42, 9, 26, f = "kontur", d = 0, st = 2 },
			falz(stoff[1], stoff[2], 0.34, 2.6, "haupt-45", { von = 0.04, bis = 0.92, st = 2 }),
			falz(stoff[1], stoff[2], 0.62, 3, "haupt-45", { von = 0.1, bis = 0.9, st = 2 }),
			falz(stoff[1], stoff[2], 0.85, 2.4, "haupt-60", { von = 0.2, bis = 0.8, st = 3 }),
			zunge(falte(stoff[1], stoff[2], 0.08), falte(stoff[1], stoff[2], 0.24), 4, 0.6, "haupt+45", { wild = 0.3, von = 0.05, bis = 0.86, spitz = true, st = 2 }),
			zunge(falte(stoff[1], stoff[2], 0.42), falte(stoff[1], stoff[2], 0.54), 4, 0.5, "haupt+45", { wild = 0.3, von = 0.12, bis = 0.8, spitz = true, st = 3 }),
			zack(falte(stoff[1], stoff[2], 0.02, 0.08, 0.72), falte(stoff[1], stoff[2], 0.13, 0.12, 0.78), 48, 0.4, "kontur", { wild = 0.6, schraeg = 0.03, saat = 2, st = 2 }),
			zack(falte(stoff[1], stoff[2], 0.36, 0.05, 0.74), falte(stoff[1], stoff[2], 0.47, 0.1, 0.8), 48, 0.4, "kontur", { wild = 0.6, schraeg = 0.03, saat = 3, st = 2 }),
			zack(falte(stoff[1], stoff[2], 0.66, 0.12, 0.76), falte(stoff[1], stoff[2], 0.78, 0.16, 0.8), 44, 0.4, "kontur", { wild = 0.6, schraeg = 0.03, saat = 4, st = 3 }),
			-- Schädel im Dunkeln: erst aus der Nähe zu sehen
			{ "vieleck", { 37, 34, 60, 33, 59.6, 44, 56.4, 49, 55, 58, 51, 62, 45.4, 61, 42, 55, 41, 50, 37.6, 46 }, f = DUNKEL, st = 2 },
			{ "nebel", 48, 63, 12, 5, f = "kontur", d = 0.1, st = 2 },
			{ "nebel", 49, 32, 13, 5, f = "kontur", d = 0, st = 2 },
			{ "vieleck", { 48.6, 43, 50.8, 48.4, 48.8, 47.4, 46.4, 48.8 }, f = "kontur", st = 2 },
			{ "gruppe", name = "gebiss", teile = gebiss, st = 2 },
			{ "kurve", { 39, 44.6, 41.8, 46, 42, 50, 42.8, 54 }, 0.7, f = "haupt-30", rund = false, st = 3 },
			{ "kurve", { 58.4, 44, 56.6, 46, 56, 50 }, 0.7, f = "haupt-30", rund = false, st = 3 },
			{ "kurve", { 46.8, 49.8, 48.6, 48.8, 51, 49.6 }, 0.5, f = "haupt-30", rund = false, st = 3 },
			{ "vieleck", { 36.6, 32, 47.6, 38, 47, 43, 41, 43.4, 37.4, 39 }, f = "kontur", st = 2 },
			{ "vieleck", { 60, 31, 51, 38, 51.6, 42.6, 56, 42.6, 59.6, 38 }, f = "kontur", st = 2 },
			{ "nebel", 48, 38, 16, 9, f = "glut", d = 0.35, st = 2 },
			{ "vieleck", { 37, 33.6, 47.4, 39.6, 43.6, 41, 39.4, 38.8 }, f = "glut" },
			{ "vieleck", { 60, 32.6, 51.6, 39.4, 54.6, 40.8, 58.4, 38.4 }, f = "glut" },
			{ "vieleck", { 43, 37, 44.4, 39, 43.4, 41.4, 42.2, 39 }, f = "kontur", st = 2 },
			{ "vieleck", { 55.4, 36.4, 56.2, 38.4, 55, 41, 54.2, 38.8 }, f = "kontur", st = 2 },
			-- Kapuzenrand
			{ "gruppe", name = "rand", teile = tuch(rand, "haupt+10", 4, 2, 10) },
			{ "nebel", 62, 54, 9, 14, f = "kontur", d = 0.05, st = 2 },
			{ "nebel", 40, 16, 12, 4, f = "kontur", d = 0.2, st = 2 },
			falz(rand[1], rand[2], 0.8, 2.4, "haupt-45", { von = 0.1, bis = 0.94, st = 2 }),
			zunge(falte(rand[1], rand[2], 0.08), falte(rand[1], rand[2], 0.36), 4, 0.6, "haupt+50", { wild = 0.3, von = 0.06, bis = 0.76, spitz = true, st = 2 }),
			zack(falte(rand[1], rand[2], 0.76, 0.12, 0.8), falte(rand[1], rand[2], 0.5, 0.15, 0.84), 58, 0.4, "kontur", { wild = 0.7, schraeg = 0.02, saat = 6, st = 2 }),
			{ "kurve", falte(rand[1], rand[2], 0.98, 0.42, 0.72), 0.8, f = "glut", d = 0.25, rund = false, st = 3 },
			{ "kurve", falte(rand[1], rand[2], 0.03, 0.5, 0.92), 0.8, f = "neben", rund = false, st = 3 },
			-- unten löst sich der Umhang in schwarzen Rauch auf
			{ "nebel", 12, 66, 13, 10, f = "kontur", d = 0.15, st = 2 },
			{ "nebel", 35, 68, 13, 9, f = "kontur", d = 0.1, st = 2 },
			{ "nebel", 57, 68, 13, 9, f = "kontur", d = 0.15, st = 2 },
			{ "nebel", 80, 67, 13, 9, f = "kontur", d = 0.2, st = 2 },
			-- Knochenhand
			{ "gruppe", name = "hand", teile = finger },
			{ "gruppe", name = "knochen", teile = hell },
			{ "gruppe", kontur = 0.8, weich = 0, st = 2, teile = { { "laeufer", 20, 60, 10, 1.2 } } },
		}),
	})
end

-- Augen im Dunkeln mit Reißverschluss-Maul
do
	-- Etwas lauert im Dunkeln. Sein Maul ist ein Reißverschluss: links zu, rechts reißt er auf, und aus den Metallzähnen werden Reißzähne
	local oben = { 5, 25, 22, 31.4, 45, 34, 67, 31.4, 84, 26, 96, 17.6 }
	local unten = { 5, 25.4, 22, 32, 45, 34.8, 62, 41.8, 81, 39, 96.6, 18.4 }
	local zu = { 5.4, 25, 22, 31.4, 43, 34 } -- hier ist er noch geschlossen
	local qo, qu = bahn(oben, 12), bahn(unten, 12)
	-- Stelle i auf der Linie q: Ort und Richtung, quer dazu nach unten (seite 1) oder oben (−1)
	local function stelle(q: Punkte, i: number, seite: number): (number, number, number, number, number, number)
		local a, b = math.max(1, i - 1), math.min(#q // 2, i + 1)
		local dx, dy = q[b * 2 - 1] - q[a * 2 - 1], q[b * 2] - q[a * 2]
		local e = math.sqrt(dx * dx + dy * dy)
		dx, dy = dx / e, dy / e
		return q[i * 2 - 1], q[i * 2], dx, dy, -dy * seite, dx * seite
	end
	local metall: { any }, reisser: { any } = {}, {}
	for i = 2, 24 do
		local seite = if i % 2 == 0 then 1 else -1
		local x, y, dx, dy, nx, ny = stelle(qo, i, seite)
		table.insert(metall, { "kasten", x + nx * 0.9, y + ny * 0.9, 1.25, 3.4, math.deg(math.atan2(dy, dx)), f = if seite > 0 then "licht-10" else "licht-34" })
	end
	-- Reißzähne: eine Seite steht senkrecht auf der Lippe, darum nur 1 Teil
	for _, r in { { qo, 1, { 28, 4, 30, 6.6, 33, 8, 36, 11.4, 40, 8, 43, 10.6, 47, 7.4, 50, 7.6, 53, 5, 56, 3.6 }, "licht" }, { qu, -1, { 30, 4.6, 33, 6, 37, 7.6, 40.6, 6.4, 44, 9.4, 48, 7, 51, 7.4, 54, 4.6 }, "licht-24" } } do
		local lang = r[3] :: any
		for k = 1, #lang, 2 do
			local x, y, dx, dy, nx, ny = stelle(r[1] :: any, math.floor(lang[k]), r[2] :: any)
			local h, w = lang[k + 1], 1.5 + lang[k + 1] * 0.2
			table.insert(reisser, { "vieleck", { x, y, x + dx * w, y + dy * w, x + nx * h, y + ny * h }, f = r[4] })
		end
	end
	local augeL = { 8, 3.4, 20, 6, 31, 10.4, 42, 17.6, 36, 19.6, 27, 18, 18.6, 13.6, 12, 8.4 }
	local augeR = { 56.6, 18, 69, 10.4, 81, 5.8, 94, 2.6, 89, 10, 82, 16, 72.6, 20, 63, 20.8 }
	-- schwarze Masse: mit schrägen, schnellen Strichen zugesprüht. Oben und unten stehen die Striche als Zacken heraus wie gesträubtes Fell
	local fellO, fellU = { 2, 14, 12, 9.6, 30, 6.6, 50, 6.6, 70, 5, 88, 3.4, 98.6, 2.6 }, { 1, 30, 14, 36, 32, 38.6, 48, 39.6, 66, 40, 84, 37.4, 95, 29, 100, 17 }
	-- Brauen wie zerfetzte Klingen: Rand unten, Rand oben, Spitzen (Spitze, Fuß, Fuß), Umriss
	local function braue(u: Punkte, o: Punkte, s: { Punkte }, umriss: Punkte, saat: number): { any }
		local l: { any } = {
			{ "kurve", rund(umriss, { 1, 3, 4, 5, 6, 7, 8, 9 }), 2.4, zu = true, f = "kontur", rund = false, st = 2 },
			zunge(u, o, 6, 1.4, "haupt", { wild = 0.1, saat = saat }),
		}
		for i, z in s do table.insert(l, { "vieleck", z, f = "haupt", st = if i == 3 then 2 else nil }) end
		table.insert(l, falz(u, o, 0.16, 2.2, "haupt-45", { bis = 0.86, st = 2 }))
		table.insert(l, zack(falte(u, o, 0, 0.04, 0.8), falte(u, o, 0.7, 0.08, 0.86), 44, 0.3, "kontur", { wild = 0.5, schraeg = 0.03, saat = saat, st = 3 }))
		table.insert(l, { "kurve", falte(u, o, 0.86, 0.1, 0.7), 0.5, f = "haupt+60", rund = false, st = 2 })
		table.insert(l, { "kurve", umriss, 0.9, zu = true, f = "kontur", rund = false, eckig = true, st = 2 })
		return l
	end
	local braueR = braue({ 51.6, 25, 57.4, 16, 68.6, 9.4, 80, 5.2, 90, 1.4 }, { 51.6, 24, 55.2, 13, 62, 8, 70, 5, 82, 1.4, 92, -1 },
		{ { 64, 0.6, 55.6, 12.6, 63, 8.4 }, { 72.6, -1.6, 63, 8.4, 70.4, 5.4 }, { 82, -3, 70.4, 5.4, 78.6, 3 } },
		{ 51.4, 25.6, 55.4, 12.6, 64, 0.6, 63, 7.6, 72.6, -1.6, 70.6, 4.8, 82, -3, 79, 2.4, 95, -1.8, 80, 5.4, 68.6, 9.6, 57.4, 16.2 }, 3)
	local braueL = braue({ 47.4, 25.6, 41.8, 17.4, 31, 10.8, 20, 6.4, 8, 2.4 }, { 47.4, 24.6, 43.6, 14.4, 37.6, 9.8, 29, 6.2, 17, 2.4, 6, 0.6 },
		{ { 35.4, 2.6, 43.4, 14, 37, 9.4 }, { 26.6, -0.4, 36.6, 9, 30, 6.2 }, { 16.4, -2, 29.4, 6, 22, 3.6 } },
		{ 47.6, 26.2, 43.6, 14, 35.4, 2.6, 36.6, 8.8, 26.6, -0.4, 29.6, 5.6, 16.4, -2, 21, 3, 4.6, 0, 20, 6.6, 31, 11, 41.8, 17.6 }, 7)
	local kernO, kernU = { 5, 14, 24, 10, 50, 10, 76, 7, 95, 5 }, { 5, 28, 24, 34, 48, 36.4, 74, 37.4, 94, 24 }
	table.insert(B, {
		n = "Nachtblick", b = 100, h = 46, farben = "gift", gut = { "pink", "eis", "violett", "rot", "feuer" },
		teile = schief(0, 2, 0, 1, {
			{ "nebel", 18, 20, 18, 18, d = 0.25 },
			{ "nebel", 50, 22, 24, 22, d = 0.35, f = "neben" },
			{ "nebel", 82, 19, 18, 18, d = 0.25 },
			-- schwarzer Nebel, dann bunte Striche, die unter dem Schwarz herausschauen
			{ "nebel", 22, 31, 17, 14, f = "kontur", d = 0.4, st = 2 },
			{ "nebel", 6, 20, 8, 12, f = "kontur", d = 0.4, st = 3 },
			{ "nebel", 95, 20, 8, 12, f = "kontur", d = 0.4, st = 3 },
			{ "nebel", 76, 33, 19, 16, f = "kontur", d = 0.35, st = 2 },
			zunge({ -1, 17, 50, 14, 101, 6 }, { 0, 28, 50, 30, 100, 22 }, 10, 2.4, "haupt", { m = 6, spitz = true, beide = true, wild = 0.1, saat = 11, st = 2 }),
			zack(fellO, fellU, 58, 1.5, "haupt", { schraeg = -0.1, wild = 0.3, saat = 5 }),
			zack(fellO, fellU, 40, 1.1, "neben", { schraeg = -0.14, wild = 0.34, saat = 9, st = 3 }),
			zack(fellO, fellU, 58, 1.9, "kontur", { schraeg = -0.1, wild = 0.24, saat = 3 }),
			zunge(kernO, kernU, 8, 5.4, "kontur", { m = 7, wild = 0.05 }),
			zunge({ -1, 17, 50, 14, 101, 6 }, { 0, 28, 50, 30, 100, 22 }, 12, 2.4, "kontur", { m = 5, spitz = true, beide = true, wild = 0.08, saat = 4, st = 2 }),
			{ "spritzer", 92, 12, 36, 12, kegel = { -30, 1.2 }, f = "neben", st = 3 },
			-- Rachen
			zunge({ 47, 35, 67, 32.6, 84, 27.4, 94, 20 }, { 47, 35.6, 62, 41.2, 80, 38.4, 94, 20.6 }, 5, 2.6, "neben-52", { wild = 0.02 }),
			{ "nebel", 72, 34, 14, 6, f = "glut", d = 0.15, st = 2 },
			{ "gruppe", name = "reisszaehne", teile = reisser },
			-- Schatten der Oberlippe auf den Zähnen, Speichelfäden
			{ "kurve", weg(oben, 0.4, 1.5), 1.8, f = "kontur", d = 0.6, rund = false, st = 2 },
			{ "kurve", { 66.4, 40, 67.4, 35.4, 66.2, 31 }, 0.4, f = "licht", d = 0.25, rund = false, st = 3 },
			{ "kurve", { 79.4, 37, 79.6, 32, 78, 28 }, 0.35, f = "licht", d = 0.25, rund = false, st = 3 },
			{ "kurve", unten, 3.8, f = "kontur", rund = false, st = 2 },
			{ "kurve", unten, 2.2, f = "haupt-30", rund = false },
			-- Leuchttafel: Die Metallzähne sind dort nur ein Zickzack. Sonst deckt ihn ein schwarzer Zug zu, und jeder Zahn kommt einzeln
			zack(weg(zu, 0, -1.7), weg(zu, 0, 2.3), 46, 0.8, "licht-20"),
			{ "kurve", { 3.4, 24, 22, 31.4, 43, 34 }, 6.4, f = "kontur", rund = false, st = 2 },
			{ "kurve", oben, 2.2, f = "haupt-30", rund = false },
			zack(weg(unten, 0, -0.7), weg(unten, 0, 0.7), 58, 0.3, "kontur", { schraeg = 0.012, wild = 0.2, st = 3 }),
			zack(weg(oben, 0, -0.4), weg(oben, 0, 0.8), 58, 0.3, "kontur", { schraeg = 0.012, wild = 0.2, st = 3 }),
			{ "kurve", weg(oben, 0, -0.7), 0.6, f = "haupt+30", rund = false, st = 2 },
			{ "gruppe", name = "metall", teile = metall, st = 2 },
			-- Schieber mit Zugplatte
			{ "kasten", 49, 39.4, 4.4, 9.4, -24, f = "kontur", ecke = 1, st = 2 },
			{ "vieleck", { 40, 29.4, 50.6, 28.4, 51.4, 38, 46, 40.6, 41, 38.6 }, f = "kontur", st = 2 },
			{ "vieleck", { 41.4, 30.8, 49.2, 30, 50, 37, 46, 39, 42.2, 37.6 }, f = "neben" },
			{ "kurve", { 42.6, 36.8, 42, 31.6, 48.6, 30.8 }, 0.8, f = "neben+55", rund = false, st = 2 },
			{ "kasten", 49, 39.4, 2.8, 7.8, -24, f = "neben+15" },
			{ "kasten", 50, 41.4, 1.2, 2.4, -24, f = "kontur", st = 2 },
			{ "kapsel", 44.4, 33.6, 47.4, 36, 1.6, f = "kontur", st = 2 },
			-- Augen
			{ "nebel", 75, 19, 17, 9, f = "glut", d = 0.3, st = 2 },
			{ "nebel", 27, 18, 14, 8, f = "glut", d = 0.35, st = 2 },
			{ "vieleck", augeL, f = "glut", volumen = 3, dunkel = "neben" },
			{ "vieleck", augeR, f = "glut", volumen = 4, dunkel = "neben" },
			{ "kreis", 75, 12.8, 7.2, f = "neben-40" },
			{ "kreis", 75, 12.8, 5.5, f = "neben" },
			{ "kreis", 28.6, 12.6, 6, f = "neben-40" },
			{ "kreis", 28.6, 12.6, 4.5, f = "neben" },
			{ "kurve", rad(75, 12.8, 6.3, 14, 1.8), 0.5, zu = true, f = "kontur", rund = false, st = 3 },
			{ "kurve", rad(28.6, 12.6, 5.2, 12, 1.5), 0.45, zu = true, f = "kontur", rund = false, st = 3 },
			{ "vieleck", { 76, 4.6, 76.8, 12.8, 74, 21, 73.4, 12.8 }, f = "kontur" },
			{ "vieleck", { 29.4, 6, 30, 12.6, 27.8, 19, 27.2, 12.6 }, f = "kontur" },
			{ "kapsel", 71.6, 9.4, 73.6, 8.4, 1.3, f = "licht", st = 2 },
			{ "kapsel", 25.6, 10, 27.2, 9.4, 1, f = "licht", st = 2 },
			-- Lider: ein schwarzer Strich rund um das Auge schneidet die Iris an
			{ "kurve", rund(aussen(augeR, 1.7), { 1, 4 }), 3.6, zu = true, f = "kontur", rund = false },
			{ "kurve", rund(aussen(augeL, 1.6), { 1, 4 }), 3.4, zu = true, f = "kontur", rund = false },
			-- Zornfalten und Schraffur: nur Striche im Dunkeln
			{ "gruppe", name = "braue", teile = braueR },
			{ "gruppe", name = "braue", teile = braueL },
			zack({ 62, 23, 72, 22.6, 82, 18.4, 90, 11 }, { 64, 26, 73, 25, 84, 21, 92, 13 }, 30, 0.55, "haupt-20", { schraeg = 0.05, wild = 0.4, st = 2 }),
			zack({ 37, 22.4, 27, 21, 18, 16.6 }, { 36, 25, 26, 23.6, 16, 18.6 }, 22, 0.5, "haupt-20", { schraeg = 0.05, wild = 0.4, st = 2 }),
			{ "gruppe", kontur = 0.6, weich = 0, st = 2, teile = { { "laeufer", 58.6, 37, 6.6, 0.8, f = "glut" } } },
		}),
	})
end

return B
