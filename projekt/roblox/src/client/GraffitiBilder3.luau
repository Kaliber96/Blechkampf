--!strict
-- Gesprühte Wandbilder, Teil 3: aufgebrochene Mauern und Schriftzüge (gemalt von Graffiti.luau; Bausteine: GraffitiBau.luau, Anleitung für die Künstler)
local B: { any } = {}
local Pinsel = require(script.Parent.GraffitiPinsel)
local strich, klingen, kleiner, zack = Pinsel.strich, Pinsel.klingen, Pinsel.kleiner, Pinsel.zack

-- ---------- Rechenhilfen ----------
-- Umriss eines Vielecks um d nach außen schieben (d < 0: nach innen). Damit wird nach dem Airbrush die Kontur noch einmal sauber nachgezogen
local function rand(p: { number }, d: number, grenze: number?): { number }
	local n = #p // 2
	local s = 0
	for i = 1, n do
		local j = i % n + 1
		s += p[i * 2 - 1] * p[j * 2] - p[j * 2 - 1] * p[i * 2]
	end
	if s < 0 then d = -d end
	local q: { number } = {}
	for i = 1, n do
		local v, w = (i - 2) % n + 1, i % n + 1
		local x, y = p[i * 2 - 1], p[i * 2]
		local ax, ay, bx, by = x - p[v * 2 - 1], y - p[v * 2], p[w * 2 - 1] - x, p[w * 2] - y
		local la, lb = math.max(1e-6, math.sqrt(ax * ax + ay * ay)), math.max(1e-6, math.sqrt(bx * bx + by * by))
		local nx, ny, mx, my = ay / la, -ax / la, by / lb, -bx / lb
		local k = math.max(0.05, 1 + nx * mx + ny * my)
		local ox, oy = (nx + mx) / k * d, (ny + my) / k * d
		local l, g = math.sqrt(ox * ox + oy * oy), (grenze or 2.6) * math.abs(d)
		if l > g then ox, oy = ox / l * g, oy / l * g end
		q[i * 2 - 1], q[i * 2] = x + ox, y + oy
	end
	return q
end
-- Dünne Linie genau auf einem Umriss: nur EIN Teil, egal wie viele Ecken
local function linie(p: { number }, dick: number, f: string, st: number, d: number?): any
	return { "kurve", p, dick, eckig = true, zu = true, f = f, st = st, d = d }
end
local function ver(p: { number }, dx: number, dy: number): { number }
	local q: { number } = {}
	for i = 1, #p, 2 do q[i], q[i + 1] = p[i] + dx, p[i + 1] + dy end
	return q
end
-- Stück eines Linienzugs von Ecke a bis Ecke b
local function teil(p: { number }, a: number, b: number): { number } return table.move(p, a * 2 - 1, b * 2, 1, {} :: { number }) end

-- Etwas reißt die Mauer von innen auf: Vier Stahlkrallen ziehen gerade nach unten durch, dahinter glüht ein Auge
local F1 = { 56.8, 5.6, 53.5, 14, 50.5, 20.5, 55.6, 25.4, 65.4, 16.6, 71, 10.6, 79.4, 4.8, 77, 13.5, 73, 21.5, 76, 25, 69.6, 36, 66.6, 43.4, 60, 50, 56, 57.4, 45.4, 67, 48, 58.6, 51, 52.6, 45.6, 46.4, 38, 54, 32.4, 60.6, 22, 68.6, 28.6, 57.6, 31, 48.6, 27.4, 45, 36, 37, 39.8, 30, 37, 26.4, 47, 16.6 }
local L1 = { 41, 6.6, 34.6, 16, 32, 24, 24, 34.6, 20.6, 43.4, 7, 62, 11, 46, 18, 33.6, 19.4, 27.4, 30, 13.6 }
local R1 = { 95.4, 12.4, 90, 22, 86.6, 33, 79, 41.6, 77, 48.4, 62, 66, 66.6, 50.6, 74.6, 38.4, 75.8, 32.6, 86.6, 18 }
local AU1 = { 31, 45.2, 42, 39.6, 54, 33.4, 65, 30, 73, 27.4, 69.6, 35.8, 66.2, 43, 59.6, 47.4, 49, 49.4, 45.6, 46, 37, 49.6 }
local t1: { any } = {
	{ "nebel", 40, 40, 34, 28, d = 0.35 },
	{ "nebel", 66, 30, 30, 26, d = 0.4 },
	{ "rauch", 34, 24, 22, 18, f = "haupt", d = 0.72 },
	{ "rauch", 72, 50, 22, 18, f = "haupt", d = 0.72 },
	-- Sprünge in der Mauer
	{ "kurve", { 28, 44, 20, 41, 18.6, 43.4, 9, 38 }, 0.8, eckig = true, rund = false, f = "kontur", st = 3 },
	{ "kurve", { 74, 25, 82, 25.4, 84, 22.6, 97, 25 }, 0.8, eckig = true, rund = false, f = "kontur", st = 3 },
	{ "kurve", { 48, 14, 42.6, 8.6, 43.4, 5.6, 39, 1.6 }, 0.8, eckig = true, rund = false, f = "kontur", st = 3 },
	{ "kurve", { 58, 54, 66, 59, 65.4, 62.4, 74, 70 }, 0.8, eckig = true, rund = false, f = "kontur", st = 3 },
	-- vier Hiebe, die beiden mittleren sind zu einem großen Loch ausgebrochen
	{ "kurve", ver(rand(L1, 1), 1.5, 1.6), 2.4, zu = true, f = "kontur", st = 3, d = 0.3 },
	{ "kurve", ver(rand(R1, 1), 1.5, 1.6), 2.4, zu = true, f = "kontur", st = 3, d = 0.3 },
	{ "kurve", ver(rand(F1, 1), 1.5, 1.6), 2.4, zu = true, f = "kontur", st = 3, d = 0.3 },
	{ "gruppe", kontur = 1.6, konturf = "wand+34", wechsel = 0.75, saum = 0.6, saumf = "kontur", weich = 0, teile = {
		{ "vieleck", L1, f = "kontur" },
		{ "vieleck", R1, f = "kontur" },
		{ "vieleck", F1, f = "kontur" },
	} },
	-- tief drinnen glüht es
	{ "nebel", 23, 37, 23, 5.4, d = 0.3, f = "haupt-10", dreh = -57, st = 2 },
	{ "nebel", 80, 38, 23, 5.4, d = 0.3, f = "haupt-10", dreh = -57, st = 2 },
	-- Farbe läuft aus den Rissen (die Bruchkanten liegen darüber)
	{ "gruppe", kontur = 0.5, weich = 0, teile = {
		{ "laeufer", 41.4, 50, 14, 1.3, f = "haupt", ansatz = false },
		{ "laeufer", 66.6, 44, 14, 1.4, f = "haupt", ansatz = false },
		{ "laeufer", 88, 28, 13, 1.2, f = "haupt", ansatz = false, st = 3 },
	} },
	-- das Auge: Stirnwulst, Augapfel, Iris mit Strahlen, Schlitz, schweres Lid
	{ "vieleck", { 40.6, 35, 44, 28.6, 57, 24.6, 71, 22.8, 67, 26, 46, 30.4 }, f = "haupt-68", volumen = 2, hell = "haupt-30", st = 2 },
	{ "vieleck", AU1, f = "glut" },
	{ "nebel", 55, 32.6, 17, 2.6, d = 0.2, f = "kontur", dreh = -24, st = 2 },
	{ "kreis", 54, 38.4, 9, f = "haupt-55" },
	{ "kreis", 54, 38.4, 7.8, f = "haupt+30", f2 = "haupt-15", winkel = 70 },
	{ "kurve", { 61.7, 40.5, 58.2, 39.5 }, 0.9, rund = false, f = "haupt-55", st = 3 },
	{ "kurve", { 60.1, 43.5, 57.4, 41.3 }, 0.6, rund = false, f = "haupt-55", st = 3 },
	{ "kurve", { 57.8, 45.5, 56.2, 42.6 }, 0.9, rund = false, f = "haupt-55", st = 3 },
	{ "kurve", { 49.4, 45, 51.2, 42.4 }, 0.6, rund = false, f = "haupt-55", st = 3 },
	{ "kurve", { 47.1, 42.4, 50.8, 40.3 }, 0.9, rund = false, f = "haupt-55", st = 3 },
	{ "kurve", { 46.1, 39.5, 48.6, 39.1 }, 0.5, rund = false, f = "haupt-55", st = 3 },
	{ "vieleck", { 55.6, 29, 56.8, 37.8, 53.2, 48, 51.6, 39 }, f = "kontur" },
	{ "vieleck", { 42, 39.6, 54, 33.4, 65, 30, 62, 27, 45, 29 }, f = "kontur" },
	{ "vieleck", { 47.4, 38, 50.6, 35.8, 49.4, 39.4 }, f = "licht" },
	{ "kurve", { 34, 44.6, 38.6, 43.4, 41, 44.4, 44, 43 }, 0.4, eckig = true, rund = false, f = "haupt-40", st = 3 },
}
-- von innen angestrahlte Bruchkanten: Rechts und unten sieht man, wie dick die Mauer ist
for _, e in { { F1, 1, 3 }, { F1, 7, 15 }, { F1, 18, 21 }, { L1, 1, 6 }, { R1, 1, 6 } } :: { any } do
	for _, s in { { 1.4, 2.2, "haupt-50", 2 }, { 0.5, 1, "haupt+20", 1 } } :: { any } do
		table.insert(t1, { "kurve", teil(rand(e[1], -s[1]), e[2], e[3]), s[2], eckig = s[2] < 1.2, rund = false, f = s[3], st = s[4] })
	end
end
-- Schraffur auf den Bruchkanten
for i, z in { { { 30, 14.6, 20.4, 27, 19, 33, 11, 47 }, { 27.6, 12.6, 17.6, 25, 16, 32, 8.4, 46 } }, { { 48, 17.6, 40.6, 30.6, 37, 37.6, 29, 45 }, { 45.6, 15.4, 37.4, 29.4, 34, 36, 26, 43.6 } }, { { 86, 19, 77, 32, 75.6, 39, 67.6, 51 }, { 83.6, 17, 74, 31.4, 72.6, 38, 65, 49.6 } } } :: { any } do
	table.insert(t1, zack(z[1], z[2], 44, { saat = i, dick = 0.4 }))
end
-- Stahlkrallen: Schatten auf der Mauer, Umriss, dunkler Stahl, heller Schliff, Farbe vom Glühen
local KRALLEN1 = {
	{ 25, 30, 0.6, 21, 41, 5, 14.6, 53, 5.4, 4, 68, 0.5 },
	{ 40.6, 36, 0.6, 37, 47, 5.4, 30, 59, 6, 18.6, 72.4, 0.5 },
	{ 63.6, 38, 0.6, 60.6, 49, 5.6, 54, 60, 6, 42.6, 72, 0.5 },
	{ 84, 30, 0.6, 80, 41, 5, 73, 53.6, 5.4, 61.6, 69, 0.5 },
}
for _, k in KRALLEN1 do table.insert(t1, strich(kleiner(k, 1.1, 2.4, 2.6), "kontur", { fein = 0.8, st = 3, d = 0.45 })) end
for _, k in klingen(KRALLEN1, 1.2, "kontur", { fein = 0.8, st = 2 }) do table.insert(t1, k) end
for i, k in KRALLEN1 do
	table.insert(t1, strich(k, "licht~kontur:62", { fein = 0.6 }))
	table.insert(t1, strich(kleiner(k, 0.5, -1, -0.6), "licht~kontur:12", { fein = 0.5 }))
	table.insert(t1, strich({ k[1] + 0.4, k[2] + 3, 0.5, k[4] + 1.8, k[5] + 0.6, 1.3, k[7] + 1.6, k[8] + 1, 0.5 }, "haupt", { fein = 0.5, st = 3 }))
	table.insert(t1, zack({ k[1] + 0.6, k[2] + 5, k[4] + 2.2, k[5] + 1, k[7] + 2, k[8] + 1, k[7] - 4, k[8] + 7 }, { k[1] - 0.6, k[2] + 5, k[4] - 0.4, k[5], k[7] - 0.6, k[8], k[7] - 5.4, k[8] + 6 }, 28, { saat = i + 4, st = 2 }))
end
-- Mauerstücke fliegen
for _, m in {
	{ { 83, 60, 87, 53.4, 95, 52.6, 96.4, 57.6, 91, 64, 85.4, 64.6 }, 1.4, "haupt", "wand-20", { 95, 52.6, 89.6, 57.6, 91, 64 } },
	{ { 2.6, 17, 9, 10.4, 17, 12, 15, 17.6, 8.6, 22.4, 4, 22 }, 1.4, "wand+66", "haupt", { 17, 12, 10.4, 15.6, 8.6, 22.4 } },
	{ { 89, 45.6, 93.4, 41.4, 97, 44.6, 92.4, 48.6 }, 1, "wand+66", "wand-20", { 93.4, 41.4, 92.6, 45, 92.4, 48.6 } },
	{ { 2.4, 31, 7.4, 28, 8.4, 32, 4.4, 35.6 }, 1, "wand+66", "haupt", { 7.4, 28, 5.6, 31.4, 4.4, 35.6 } },
} :: { any } do
	table.insert(t1, { "vieleck", m[1], f = "wand+30", volumen = m[2], hell = m[3], dunkel = m[4], st = 3 })
	table.insert(t1, { "kurve", m[5], 0.5, eckig = true, rund = false, f = "kontur", st = 3 })
	table.insert(t1, linie(rand(m[1], 0.4), 1.2, "kontur", 3))
end
table.insert(t1, { "spritzer", 50, 40, 46, 16, gr = { 0.2, 0.9 } })
table.insert(B, {
	n = "Aufgerissen", b = 100, h = 74, farben = "feuer", gut = { "pink", "eis", "violett", "weiss" }, teile = t1,
})

-- Krake: Etwas hat die Mauer von innen gesprengt und greift mit sechs Fangarmen heraus. Im Loch funkeln zwei Augen über einem Maul voller Zähne
-- Riss: am Loch breit, zwei Knicke, vorn haarfein
local function riss(p: { number }, dick: number, st: number): any
	local q: { number } = {}
	local n = #p // 2
	for s = 1, -1, -2 do
		for k = 1, n - 1 do
			local i = if s == 1 then k else n - k
			local dx, dy = p[i * 2 + 1] - p[i * 2 - 1], p[i * 2 + 2] - p[i * 2]
			local l = math.sqrt(dx * dx + dy * dy)
			local w = dick * (1 - (i - 1) / (n - 1) * 0.75) / 2 * s
			table.insert(q, p[i * 2 - 1] - dy / l * w)
			table.insert(q, p[i * 2] + dx / l * w)
		end
		if s == 1 then
			table.insert(q, p[n * 2 - 1])
			table.insert(q, p[n * 2])
		end
	end
	return { "vieleck", q, f = "kontur", st = st }
end
local LO3 = { 21, 36, 32, 24, 41.6, 27, 51, 17.6, 59, 26, 73, 24, 71.6, 34, 82, 42.4, 73, 50, 71, 63, 58.6, 60.6, 50, 69, 42.6, 60, 27, 63.6, 30, 52, 19, 46 }
local RI3 = { { 32, 25, 27, 17, 29.4, 12, 25, 4 }, { 66, 26, 70, 19, 68, 15, 76, 3 }, { 81, 42.4, 87, 40, 90, 42.6, 99, 39 }, { 65, 61, 68, 68, 65, 71, 69, 79 }, { 28, 62.6, 22, 68, 23, 72, 14, 79 }, { 21, 37, 15, 40, 11, 37.6, 2, 39 } }
-- Fangarme { x, y, Dicke, … } vom Loch zur Spitze, dazu die Seite mit den Saugnäpfen
local ARME3: { any } = {
	{ { 37, 33, 5, 29, 27.6, 9, 18.6, 25, 9, 8.6, 18, 6.6, 9, 9, 4.2, 16, 6, 2.4, 18.6, 11, 0.6 }, 1 },
	{ { 53, 28, 4, 51.6, 19, 7.6, 60, 11, 6.6, 71, 9, 4.4, 77, 14, 2.4, 73, 18.4, 0.6 }, 1 },
	{ { 66, 33, 5, 75, 28.6, 9, 86, 25, 8, 94, 17, 5, 91, 8.6, 3, 85, 11, 0.6 }, -1 },
	{ { 36, 54, 5, 28.6, 59.6, 9, 17.6, 62, 7.8, 7.4, 56, 4.8, 5.6, 48, 2.6, 11, 46, 0.6 }, 1 },
	{ { 66, 54, 5, 74, 60.6, 9, 85, 63, 7.6, 94, 57.6, 4.6, 95, 50, 2.6, 90, 49.4, 0.6 }, -1 },
	{ { 51, 61, 4, 47, 69, 7.4, 55, 75.6, 6, 67, 75.6, 4, 73.6, 70, 2, 69.4, 67, 0.6 }, -1 },
}
local t3: { any } = {
	{ "nebel", 34, 40, 34, 28, d = 0.35 },
	{ "nebel", 70, 40, 30, 28, d = 0.4 },
	{ "rauch", 24, 22, 22, 18, f = "haupt", d = 0.7 },
	{ "rauch", 80, 60, 22, 18, f = "haupt", d = 0.7 },
}
for i, r in RI3 do table.insert(t3, riss(r, 3.6, if i == 1 or i == 3 or i == 5 then 2 else 3)) end
for _, k in {
	-- das Loch: Rechts und unten sieht man, wie dick die Mauer ist, von innen angestrahlt
	{ "kurve", ver(rand(LO3, 1), 1.5, 1.8), 2.6, zu = true, f = "kontur", st = 3, d = 0.3 },
	{ "gruppe", kontur = 2, konturf = "wand+34", wechsel = 0.8, saum = 0.6, saumf = "kontur", weich = 0, teile = { { "vieleck", LO3, f = "kontur" } } },
	{ "nebel", 51, 44, 22, 17, d = 0.3, f = "haupt-25", korn = 0.3 },
	{ "kurve", teil(rand(LO3, -1.4), 5, 12), 2.2, rund = false, f = "haupt-50", st = 2 },
	{ "kurve", teil(rand(LO3, -0.5), 5, 12), 1, eckig = true, rund = false, f = "haupt+20", st = 2 },
	-- Farbe läuft aus dem Loch
	{ "gruppe", kontur = 0.5, weich = 0, st = 2, teile = {
		{ "laeufer", 60, 58, 15, 1.4, f = "haupt", ansatz = false },
		{ "laeufer", 39, 58, 14, 1.2, f = "haupt", ansatz = false, st = 3 },
	} },
} :: { any } do table.insert(t3, k) end
-- Fangarme: Schatten auf der Mauer, Umriss, dunkler Grund, Farbe, Licht, Schraffur, Saugnäpfe. Am Loch verschwinden sie im Dunkeln
for _, a in ARME3 do table.insert(t3, strich(kleiner(a[1], 1.12, 3.4, 4.2), "kontur", { fein = 1, st = 3, d = 0.4 })) end
for i, a in ARME3 do
	local p: { number }, s: number = a[1], a[2]
	table.insert(t3, klingen({ p }, 1.5, "kontur", { fein = 0.9, st = 2 })[1])
	table.insert(t3, strich(p, "haupt~schatten:65", { fein = 0.8, zwei = true }))
	table.insert(t3, strich(kleiner(p, 0.6, -0.9, -1.1), "haupt", { fein = 0.7 }))
	table.insert(t3, strich(kleiner(p, 0.13, -2, -2.6), "haupt+60", { fein = 0.5, st = 3 }))
	table.insert(t3, Pinsel.kante(p, -s, 1.6, #p / 3 - 1.4, 56, { saat = i, dick = 0.4, st = 2 }))
	for j = 0, 3 do
		local u = 2.1 + j * (#p / 3 - 3.3) / 3
		local x, y = Pinsel.neben(p, u, 0.22 * s)
		local r = Pinsel.stelle(p, u, 3) * 0.19
		table.insert(t3, { "kreis", x, y, r, f = "neben", st = 3 })
		table.insert(t3, { "kreis", x + r * 0.16, y + r * 0.2, r * 0.52, f = "neben-68", st = 3 })
	end
	table.insert(t3, { "nebel", p[1], p[2], 5.4, 5.4, d = 0, f = "kontur", st = 2, korn = 0 })
end
-- das Gesicht im Loch
for _, k in {
	-- Maul: Lippe, Rachen, zwei Reihen Zähne
	{ "vieleck", { 31.6, 47.6, 43, 48, 51, 49.6, 60, 47, 71.4, 45, 63.6, 57.8, 51.6, 62, 39.6, 59 }, f = "haupt-52", volumen = 1.6, hell = "haupt-10", dunkel = "haupt-75", st = 2 }, -- auf den Leuchttafeln ohne Lippe: Dort blieben nur Bruchstücke von ihr stehen
	{ "vieleck", { 35.4, 49.6, 43.4, 49.2, 51, 50.8, 60, 48.4, 67.6, 47.6, 62, 56.6, 51.6, 60.2, 41, 57.6 }, f = "kontur" },
	{ "nebel", 51, 54, 8, 3, d = 0.3, f = "neben-20", st = 2, korn = 0 },
	{ "vieleck", { 39, 51, 43.6, 49.2, 42.6, 56 }, f = "licht" }, { "vieleck", { 43.6, 49.2, 47.6, 50, 46, 55 }, f = "licht" }, { "vieleck", { 47.6, 50, 51.4, 50.6, 49.6, 55.6 }, f = "licht" },
	{ "vieleck", { 51.4, 50.6, 55.6, 49.6, 54, 55.4 }, f = "licht" }, { "vieleck", { 55.6, 49.6, 60, 48.4, 59.6, 55.6 }, f = "licht" }, { "vieleck", { 60, 48.4, 63.6, 50.2, 62, 54 }, f = "licht" },
	{ "vieleck", { 35.6, 49.6, 39.2, 49.6, 39.6, 54 }, f = "licht" }, { "vieleck", { 63.2, 48.3, 67.4, 47.7, 63, 53.6 }, f = "licht" },
	{ "vieleck", { 43, 57.8, 46.6, 58.6, 44.4, 54 }, f = "licht-25", st = 2 }, { "vieleck", { 46.8, 58.6, 51, 59.6, 48, 54.6 }, f = "licht-25", st = 2 },
	{ "vieleck", { 51.2, 59.6, 55.4, 58.4, 52, 54.8 }, f = "licht-25", st = 2 }, { "vieleck", { 55.6, 58.2, 60, 57, 57.4, 53.4 }, f = "licht-25", st = 2 },
	-- zwei Augen
	{ "nebel", 40.6, 39, 12, 8, d = 0.3, f = "glut", st = 2, korn = 0.35 },
	{ "nebel", 61.6, 38, 12, 8, d = 0.3, f = "glut", st = 2, korn = 0.35 },
	{ "vieleck", { 30.6, 31.6, 41, 35, 49.4, 43.4, 44.6, 45.6, 35.4, 42.4 }, f = "glut", volumen = 3, dunkel = "haupt" },
	{ "vieleck", { 71.4, 30, 61, 34, 52.8, 42.8, 57.6, 45, 67, 41 }, f = "glut", volumen = 3, dunkel = "haupt" },
	{ "vieleck", { 40.6, 33.6, 43, 39, 41.4, 45.6, 38.8, 39.6 }, f = "kontur" },
	{ "vieleck", { 61.4, 32.6, 63.4, 38, 61.6, 44.4, 59.4, 38.6 }, f = "kontur" },
} :: { any } do table.insert(t3, k) end
-- Brauenwülste, Falten zwischen den Augen
for i, b in { { 27, 28.4, 0.6, 38, 30.6, 5, 50.6, 43.6, 0.8 }, { 75, 26.6, 0.6, 64, 29.4, 5, 51.6, 43.4, 0.8 } } do
	table.insert(t3, klingen({ b }, 0.9, "kontur", { fein = 0.6, st = 2 })[1])
	table.insert(t3, strich(b, "haupt", { fein = 0.6 }))
	table.insert(t3, strich(kleiner(b, 0.26, -1, -2.4), "haupt+55", { fein = 0.4, st = 3 }))
	table.insert(t3, Pinsel.kante(b, if i == 1 then 1 else -1, 1.3, 2.8, 26, { saat = i, st = 2 }))
end
for _, k in {
	{ "spritzer", 50, 42, 48, 12, gr = { 0.2, 0.8 } },
	{ "spritzer", 50, 40, 44, 6, f = "wand+45", gr = { 0.3, 0.9 }, fein = 0, ab = 0.6, st = 3 },
} :: { any } do table.insert(t3, k) end
table.insert(B, {
	n = "Krake", b = 100, h = 80, farben = "pink", gut = { "eis", "violett", "gift", "rot", "feuer" }, teile = t3,
})

-- Wildstyle: RAGE
local R4 = { 6, 12.4, 17, 7.6, 33, 5, 40, 13, 32, 23.4, 38, 33, 42.6, 30, 43, 46, 28, 42.4, 32.4, 38.4, 25, 27, 20.5, 27.4, 18, 38, 21, 41, 5.6, 46, 10.6, 36, 13.6, 16.4 }
local A4 = { 41, 11, 58, 3, 65, 36, 70, 44.6, 57, 40.6, 55.4, 33, 48.4, 34, 46, 40, 35, 44, 45, 14.6 }
local G4 = { 85.4, 2.4, 80, 11.6, 71, 13, 67.6, 21, 70, 30, 75.6, 29, 75.8, 25, 71.4, 24.6, 73.6, 18.4, 85.4, 16.4, 82.6, 37.6, 67, 39.6, 60, 22, 65, 6.6 }
local E4 = { 86.5, 7, 101.5, 0.6, 97.5, 9.6, 93.5, 10.6, 93, 15, 97, 14.2, 96.4, 10.8, 104, 17, 95.6, 23.6, 96, 20.2, 92.5, 20.8, 92, 27, 101.6, 24.6, 98.4, 35.8, 83, 38, 86, 22 }
local function brief(p: { number }): any return { "vieleck", p, volumen = 3, f = "haupt" } end
-- Ein Buchstabe: Kontur, Farbe, weiche Übergänge aus der Dose – dann die Kontur noch einmal sauber nachgezogen
local function stueck(p: { number }, loch: any, innen: { any }): any
	local t: { any } = {}
	if loch then
		loch.ohne = true
		table.insert(t, loch)
	end
	table.insert(t, brief(p))
	for _, k in innen do
		if k[1] ~= "nebel" then k.ohne = true end
		table.insert(t, k)
	end
	local s = linie(p, 1.1, "kontur", 2)
	s.ohne = true
	table.insert(t, s)
	return { "gruppe", kontur = 1.4, weich = 0, x = 1.6, y = 3, mal = 0.9, teile = t }
end
table.insert(B, {
	n = "Wildstyle", b = 100, h = 50, saat = 2, farben = "pink", gut = { "gift", "rot", "eis", "violett", "feuer" }, wort = "RAGE",
	teile = {
		{ "nebel", 32, 25, 28, 14, d = 0.35 },
		{ "nebel", 70, 22, 28, 14, d = 0.35 },
		-- ein Hieb mit Widerhaken unter dem Wort
		{ "gruppe", kontur = 1.1, st = 2, konturst = 3, weich = 0, teile = {
			{ "zug", { 10, 45.4, 0.2, 30, 44, 2.6, 52, 42.6, 4.6, 74, 41.4, 3.8, 95, 37, 0.2 }, f = "neben", zacken = { 4, 6, 0 } },
		} },
		{ "gruppe", st = 3, saum = 1.8, saumf = "glut", schatten = { 2.4, 3 }, kontur = 1.4, x = 1.6, y = 3, mal = 0.9, weich = 0.7, teile = { brief(A4), brief(R4), brief(G4), brief(E4) } },
		-- Farbe läuft über den gelben Rand
		{ "gruppe", kontur = 0.5, weich = 0, st = 2, teile = {
			{ "laeufer", 12.4, 40, 10.4, 1.3, f = "neben", ansatz = false },
			{ "laeufer", 35, 40, 8, 1.1, f = "neben", ansatz = false },
			{ "laeufer", 87, 36, 10, 1.3, f = "neben", ansatz = false },
		} },
		stueck(A4, nil, {
			{ "nebel", 51, 38, 16, 8, d = 0, f = "neben" },
			{ "nebel", 55, 8, 8, 6, d = 0.2, f = "haupt+50" },
			{ "vieleck", { 51.6, 14, 56, 27, 48.4, 28 }, f = "kontur" },
		}),
		stueck(R4, nil, {
			{ "nebel", 12, 42, 14, 8, d = 0, f = "neben" },
			{ "nebel", 37, 41, 10, 8, d = 0, f = "neben" },
			{ "nebel", 22, 9, 14, 5, d = 0.2, f = "haupt+50" },
			{ "vieleck", { 19.6, 13, 30, 11.6, 32, 14.4, 26, 20.6, 18.6, 21 }, f = "kontur" },
		}),
		stueck(G4, { "kasten", 76.8, 20.6, 17.8, 17, -6, f = "kontur" }, {
			{ "nebel", 74, 37, 16, 7, d = 0, f = "neben" },
			{ "nebel", 72, 7, 12, 5, d = 0.2, f = "haupt+50" },
		}),
		stueck(E4, { "kasten", 94.4, 18, 5, 18, 4, f = "kontur" }, {
			{ "nebel", 91, 35, 13, 7, d = 0, f = "neben" },
			{ "nebel", 94, 6, 9, 5, d = 0.2, f = "haupt+50" },
		}),
		{ "rauch", 30, 22, 20, 12, f = "haupt-45", d = 0.4 },
		{ "rauch", 72, 20, 20, 12, f = "haupt-45", d = 0.4, dreh = 50 },
		{ "glanz", 23, 12.6, 9, -14, 0.8, st = 3, punkt = false },
		{ "glanz", 47, 12.6, 7, -26, 0.7, st = 3, punkt = false },
		{ "glanz", 66, 12.2, 6, -80, 0.7, st = 3, punkt = false },
		{ "spritzer", 52, 20, 46, 12, gr = { 0.2, 0.9 } },
	},
})

-- NO MERCY: jeder Strich ein Messer, dahinter schnell hingesprühtes Schwarz, unten läuft die Farbe
-- Nach rechts wird das Wort höher, als käme es auf einen zu
local function wuchs(p: { number }): { number }
	local q: { number } = {}
	for i = 1, #p, 2 do q[i], q[i + 1] = p[i], p[i + 1] * (0.88 + 0.26 * (p[i] + 47) / 104) end
	return q
end
-- Buchstabe für Buchstabe: erst die schwarzen Linien, dann die Klingen darüber. So steht jeder Buchstabe vor dem vorigen
local function hiebe(l: { { { number } } }, f: string): { any }
	local t: { any } = {}
	for _, z in l do
		for _, p in z do
			local s = linie(rand(wuchs(p), 0.15), 1.2, "kontur", 2)
			s.ohne = true
			table.insert(t, s)
		end
		for _, p in z do table.insert(t, { "vieleck", wuchs(p), f = f, volumen = 2.2 }) end
	end
	return t
end
local NO5 = {
	{ { -47, -9.5, -41.6, -12, -42.4, 3, -45.4, 14 }, { -43.6, -12.5, -39, -9.5, -35.4, 10, -37.6, 12 }, { -38, 11, -34, 9, -33.4, -15, -37.4, -8 } },
	{ { -26, -13.5, -32.4, -5, -31.6, 5, -26, 12.5, -28, -1 }, { -27.5, -11, -21.4, -8.5, -20.6, 1, -28, 14, -25, 0 } },
}
local ME5 = {
	{ { -16, -9.5, -11.4, -12, -12, 4, -15.4, 15 }, { -13, -12.5, -8, -10, -5.6, 9, -9.4, 3 }, { -2.6, -13.5, 0.6, -10, -5.6, 9, -6.6, 0 }, { -3, -12, 1.6, -14, 2.6, 1, 0.6, 14, -1.4, 4 } },
	{ { 4.4, -9.5, 9, -11.5, 9, 9, 5, 12.5 }, { 6, -12, 17, -15.5, 14.6, -9, 8, -7 }, { 7, -2.4, 15, -5.4, 13, 0.4, 8, 1.8 }, { 5, 6.6, 17, 3, 14.6, 9.4, 5, 12.5 } },
	{ { 17.6, -10, 22.2, -12, 22.2, 4, 19.4, 15 }, { 18.6, -12.4, 28, -14.6, 31, -7.6, 26, -9 }, { 31, -8.6, 29.6, -4, 21, 1.6, 21.4, -3 }, { 22.4, -2.4, 27, -4, 33, 13.5, 29.6, 10 } },
	{ { 44, -16, 41, -9.4, 35, -7, 34.4, -11 }, { 36, -12, 37.6, -5, 37.6, 4, 35, 10.5, 31.6, -1 }, { 34.6, 10.4, 37, 3, 45, 1, 41.6, 8.4 } },
	{ { 44.4, -12.6, 49, -14.4, 51.6, -3, 49.6, 1.4 }, { 57.4, -16, 54.6, -6, 50.4, 14.4, 48.4, 12, 49.4, -2.4 } },
}
-- Gekritzel: schräge Züge, jeder verschieden lang, an den Wenden eng
local KR5 = { -49, 5, -41, -11, -39.4, -11, -44, 10, -42.4, 10, -30, -13, -28.4, -13, -34, 13, -32.4, 13, -19, -11, -17.4, -11, -23, 11, -21.4, 11, -8, -14, -6.4, -14, -12, 13.6, -10.4, 13.6, 3, -12, 4.6, -12, -1, 12, 0.6, 12, 14, -15, 15.6, -15, 10, 14, 11.6, 14, 25, -13, 26.6, -13, 21, 12, 22.6, 12, 36, -15, 37.6, -15, 32, 14, 33.6, 14, 47, -14, 48.6, -14, 43, 11, 44.6, 11, 55, -13, 56.6, -13, 52, 7 }
table.insert(B, {
	n = "NO MERCY", b = 100, h = 43, saat = 3, farben = "rot", gut = { "pink", "gift", "eis", "violett", "feuer" }, wort = "NO MERCY",
	teile = {
		{ "nebel", 30, 23, 26, 9, d = 0.3 },
		{ "nebel", 72, 19, 26, 9, d = 0.3 },
		{ "gruppe", x = 45.4, y = 21, mal = 0.87, dreh = -6, nebel = 5.6, teile = {
			{ "kurve", ver(KR5, 0.9, 1), 5.6, f = "schatten", weich = 2.2, st = 2 },
			{ "kurve", KR5, 5.6, f = "kontur", weich = 0.8 },
		} },
		{ "gruppe", x = 45.4, y = 21, mal = 0.87, dreh = -6, kontur = 0.6, weich = 0, teile = {
			{ "laeufer", -44.4, 7, 14, 1.4, f = "neben", ansatz = false },
			{ "laeufer", -26.2, 8, 10, 1.2, f = "neben", ansatz = false, st = 2 },
			{ "laeufer", -14.4, 9, 13, 1.5, f = "neben", ansatz = false },
			{ "laeufer", 1.4, 9, 9, 1.1, f = "neben", ansatz = false, st = 2 },
			{ "laeufer", 8, 10, 14, 1.6, f = "neben", ansatz = false },
			{ "laeufer", 20.6, 10, 11, 1.2, f = "neben", ansatz = false, st = 2 },
			{ "laeufer", 38, 8, 14, 1.5, f = "neben", ansatz = false },
			{ "laeufer", 50.8, 10, 12, 1.3, f = "neben", ansatz = false, st = 2 },
		} },
		{ "gruppe", x = 45.4, y = 21, mal = 0.87, dreh = -6, schatten = { 1.5, 1.8 }, schattenf = "neben-50", weich = 0, teile = hiebe(NO5, "licht-10") },
		{ "gruppe", x = 45.4, y = 21, mal = 0.87, dreh = -6, schatten = { 1.5, 1.8 }, schattenf = "neben-50", weich = 0, teile = hiebe(ME5, "haupt") },
		{ "gruppe", x = 45.4, y = 21, mal = 0.87, dreh = -6, st = 2, teile = {
			{ "nebel", -39, 8.6, 11, 4.6, d = 0.05, f = "neben" },
			{ "nebel", -24, 9, 8, 4.6, d = 0.05, f = "neben" },
			{ "nebel", -8, 10, 11, 4.8, d = 0.05, f = "neben" },
			{ "nebel", 10, 10, 11, 5, d = 0.05, f = "neben" },
			{ "nebel", 27, 12, 11, 5.4, d = 0.05, f = "neben" },
			{ "nebel", 45, 12, 12, 5.8, d = 0.05, f = "neben" },
			{ "vieleck", { -26.9, -6, -25.2, 0, -27.1, 7, -27.8, -1 }, f = "glut" },
			-- schnelle Schraffur auf der Schattenseite der Klingen
			zack({ -46.4, 1, -45.4, 11 }, { -42.6, 0, -44, 9 }, 11, { dick = 0.5, st = 2 }),
			zack({ -15.6, -2, -15.2, 13 }, { -12.2, -3, -13.8, 10 }, 14, { dick = 0.5, saat = 2, st = 2 }),
			zack({ 5, -4, 5.2, 11 }, { 8.8, -3, 8.6, 8 }, 14, { dick = 0.5, saat = 3, st = 2 }),
			zack({ 18.4, -4, 19.2, 13 }, { 22, -4, 21, 10 }, 15, { dick = 0.5, saat = 4, st = 2 }),
			zack({ 33.4, -2, 35, 10 }, { 37.4, -1, 37.2, 7 }, 12, { dick = 0.5, saat = 5, st = 2 }),
			zack({ 49.8, 1, 49.2, 14 }, { 53.4, -1, 51, 12 }, 13, { dick = 0.5, saat = 6, st = 2 }),
		} },
		{ "rauch", 40, 21, 15, 9, f = "haupt-45", d = 0.35 },
		{ "rauch", 74, 17, 18, 11, f = "haupt-45", d = 0.35, dreh = 40 },
		{ "rauch", 16, 24, 12, 8, f = "licht-55", d = 0.5, dreh = 80 },
		{ "glanz", 34.4, 17.6, 6, -66, 0.7, st = 3 },
		{ "glanz", 52.4, 13, 7, -26, 0.7, st = 3, punkt = false },
		{ "spritzer", 50, 22, 46, 14 },
	},
})

-- KILLZONE: Schablone auf gerolltem Schwarz, zerschossen
local function flaechen(l: { { number } }, f: string, st: number?, tief: number?): { any } -- tief: So breit verläuft die Farbe zum Rand hin (kostet kein Teil)
	local t: { any } = {}
	for _, p in l do table.insert(t, { "vieleck", p, f = f, st = st, volumen = tief, hell = "haupt+45", dunkel = "haupt-40" }) end
	return t
end
local K6 = {
	{ -47, -13, -42.4, -15.4, -42.4, 13, -47, 13 }, { -41.2, -1.6, -36, -14, -30, -16.4, -36.4, -0.6 }, { -41.2, 0.6, -36.4, 0.6, -29.4, 15.8, -36, 13 },
	{ -28.4, -14.6, -23.8, -12.4, -23.8, 12.6, -28.4, 12.6 },
	{ -21.4, -12.4, -16.8, -14.8, -16.8, 12.6, -21.4, 12.6 }, { -15.6, 7.8, -9.8, 5.6, -11.6, 12.6, -15.6, 12.6 },
	{ -9.4, -12.4, -4.8, -14.8, -4.8, 12.6, -9.4, 12.6 }, { -3.6, 7.8, 2, 5.6, 0.4, 12.6, -3.6, 12.6 },
	{ 1.6, -10.4, 13.4, -14.8, 12.4, -7.8, 1.6, -7.8 }, { 12.2, -6.6, 6.4, 6.6, 1.8, 6.6, 7.4, -6.6 }, { 1.4, 7.8, 13, 7.8, 13, 12.6, 1.4, 12.6 },
	{ 31.6, -12.4, 36, -14.6, 36, 12.6, 31.6, 12.6 }, { 37, -13, 42.6, 2.4, 42.6, 13, 37, -3 }, { 43.6, -12.4, 48, -14.6, 48, 15.4, 43.6, 12.6 },
	{ 49.6, -12.4, 54, -12.4, 54, 12.6, 49.6, 15 }, { 55.2, -12.4, 62.4, -16.4, 59.4, -7.6, 55.2, -7.6 }, { 55.2, -2.4, 59.4, -3.8, 59.4, 2.2, 55.2, 2.2 }, { 55.2, 7.8, 59.4, 7.8, 62, 14.6, 55.2, 12.6 },
}
-- Einschuss: Der Putz ist in Schollen weggesprungen. Licht kommt von links oben, darum liegt der linke obere Rand im Schatten
local function loch(x: number, y: number, r: number, dreh: number, st: number): any
	local weit = { 2.7, 2.3, 1.45, 3, 2.6, 1.5, 2.1, 2.9, 1.55 }
	local p: { number }, t: { any } = {}, {}
	for i, e in weit do
		local w = (i + (if i % 3 == 2 then 0.25 else 0)) / 9 * math.pi * 2 + dreh
		table.insert(p, x + math.cos(w) * r * e)
		table.insert(p, y + math.sin(w) * r * e)
	end
	for i = 0, 2 do -- feine Risse in der Farbe
		local w = (i / 3 + 0.05 * i) * math.pi * 2 + dreh + 0.5
		local cx, cy = math.cos(w) * r, math.sin(w) * r
		table.insert(t, { "kurve", { x + cx, y + cy, x + cx * 3.2 - cy * 0.5, y + cy * 3.2 + cx * 0.5, x + cx * 4.4 + cy * 0.3, y + cy * 4.4 - cx * 0.3, x + cx * 6, y + cy * 6 }, 0.42, eckig = true, rund = false, f = "kontur", st = 3 })
	end
	table.insert(t, { "vieleck", p, f = "wand+38", volumen = r * 0.8, hell = "wand-10", dunkel = "wand+66", st = st })
	table.insert(t, { "kreis", x, y, r * 1.1, f = "kontur", st = st })
	table.insert(t, { "kreis", x + r * 0.36, y - r * 0.4, r * 0.86, f = "kontur", st = st })
	return { "gruppe", teile = t }
end
-- Schädel für das O: Hirnschale mit gezacktem Oberkiefer und der aufgerissene Unterkiefer
local SK6 = { -9.4, -1.6, -9.8, -7.6, -6.4, -13.4, -0.6, -15.6, 5.6, -14, 9.6, -9, 9, -1, 10.6, 2.6, 7.4, 5.4, 6.6, 9.6, -6.4, 10, -7.4, 5.4, -11, 3.4 }
local KI6 = { -8.4, 7.6, -5.8, 13, -1.4, 15, 3.6, 14.4, 7.8, 7.2, 8.4, 14.4, 5.6, 19.4, 0.8, 21.2, -4.6, 20.4, -8, 16 }
local t6: { any } = {
	{ "nebel", 28, 24, 24, 10, d = 0.35 },
	{ "nebel", 72, 18, 24, 10, d = 0.35 },
	-- drei Bahnen Schwarz mit der Rolle
	{ "gruppe", x = 43.4, y = 20.4, mal = 0.85, dreh = -4, weich = 0.9, konturf = "kontur", teile = {
		{ "vieleck", { -49.4, -14, 62, -16.4, 60.4, -5, -49, -4 }, f = "kontur" },
		{ "kasten", 6.6, 0.4, 115, 12.6, -0.6, f = "kontur" },
		{ "vieleck", { -49, 6, 64, 5, 61, 15, -47.4, 16.4 }, f = "kontur" },
	} },
	-- an den Enden wird die Rolle trocken
	{ "gruppe", x = 43.4, y = 20.4, mal = 0.85, dreh = -4, st = 3, teile = {
		{ "kurve", { -48, -9, -52.6, -8.7 }, 1.1, rund = false, f = "kontur" },
		{ "kurve", { -48, -1, -53, -0.7 }, 0.8, rund = false, f = "kontur" },
		{ "kurve", { -48, 9.4, -52, 9.8 }, 1.1, rund = false, f = "kontur" },
		{ "kurve", { 60, -13.4, 65.6, -13.6 }, 1, rund = false, f = "kontur" },
		{ "kurve", { 60, -8.8, 65.4, -9 }, 0.7, rund = false, f = "kontur" },
		{ "kurve", { 60, 8, 65.6, 7.8 }, 1.1, rund = false, f = "kontur" },
		{ "kurve", { 60, 11.6, 64.6, 11.4 }, 0.6, rund = false, f = "kontur" },
		{ "rauch", -44, 2, 10, 14, d = 0.45 },
		{ "rauch", 58, 0, 8, 14, d = 0.45 },
	} },
	{ "gruppe", x = 43.4, y = 20.4, mal = 0.85, dreh = -4, kontur = 0.5, weich = 0, st = 2, teile = {
		{ "laeufer", -19.4, 12, 11, 1.2, f = "haupt", ansatz = false },
		{ "laeufer", 5, 12, 8, 1.1, f = "haupt", ansatz = false },
		{ "laeufer", 45.6, 13, 11, 1.2, f = "haupt", ansatz = false },
	} },
	{ "gruppe", x = 44.2, y = 21.6, mal = 0.85, dreh = -4, teile = flaechen(K6, "neben-30", 3) },
	{ "gruppe", x = 43.4, y = 20.4, mal = 0.85, dreh = -4, teile = flaechen(K6, "haupt", nil, 5) },
	-- dünner Auftrag: Das Schwarz scheint durch
	{ "gruppe", x = 43.4, y = 20.4, mal = 0.85, dreh = -4, st = 2, teile = {
		{ "nebel", -44, 12, 9, 7, d = 0.25, f = "kontur" },
		{ "nebel", -25, -13, 9, 6, d = 0.3, f = "kontur" },
		{ "nebel", -8, 11, 13, 5, d = 0.3, f = "kontur" },
		{ "nebel", 9, -2, 9, 5, d = 0.35, f = "kontur" },
		{ "nebel", 40, 8, 12, 7, d = 0.3, f = "kontur" },
		{ "nebel", 57, -12, 8, 6, d = 0.35, f = "kontur" },
	} },
	{ "spritzer", 50, 22, 46, 14 },
	-- schnelle Schraffur unten in den Buchstaben
	{ "gruppe", x = 43.4, y = 20.4, mal = 0.85, dreh = -4, st = 2, teile = {
		zack({ -47, 3, -47, 12.6 }, { -42.6, 5, -42.6, 12.6 }, 15, { dick = 0.5, st = 2 }),
		zack({ -38.6, 3, -34, 13 }, { -35.4, 2, -30, 14.6 }, 15, { dick = 0.5, saat = 2, st = 2 }),
		zack({ -28.2, 2, -28.2, 12.4 }, { -24, 4, -24, 12.4 }, 16, { dick = 0.5, saat = 3, st = 2 }),
		zack({ -9.2, 1, -9.2, 12.4 }, { -5, 3, -5, 12.4 }, 17, { dick = 0.5, saat = 4, st = 2 }),
		zack({ 43.8, 3, 43.8, 12.6 }, { 47.8, 4, 47.8, 14.6 }, 16, { dick = 0.5, saat = 5, st = 2 }),
		zack({ 49.8, 4, 49.8, 14.4 }, { 53.8, 5, 53.8, 12.4 }, 15, { dick = 0.5, saat = 6, st = 2 }),
	} },
	-- der Schädel steht für das O
	{ "gruppe", x = 61.6, y = 17.6, mal = 1.08, dreh = 6, teile = {
		Pinsel.umriss(ver(SK6, 0.8, 1.1), 2.6, "kontur", 3), Pinsel.umriss(ver(KI6, 0.8, 1.1), 2.6, "kontur", 3),
		Pinsel.umriss(SK6, 2.2, "kontur", 2), Pinsel.umriss(KI6, 2.2, "kontur", 2),
		{ "kasten", 0, 11.6, 14, 9, 1, f = "kontur" },
		{ "vieleck", KI6, f = "licht-22", volumen = 1.8, dunkel = "licht-70" },
		{ "vieleck", SK6, f = "licht-8", volumen = 2.6, dunkel = "licht-62" },
	} },
	{ "gruppe", x = 61.6, y = 17.6, mal = 1.08, dreh = 6, teile = {
		{ "nebel", 0, 12, 6, 2.6, d = 0.2, f = "haupt~glut:60", st = 2, korn = 0 },
		-- Zähne (rechtwinklige Dreiecke = je ein Teil)
		{ "vieleck", { -6.2, 9.8, -3.8, 9.4, -5.4, 14.4 }, f = "licht" },
		{ "vieleck", { -3.6, 9.2, -1.2, 9.6, -2.6, 13.2 }, f = "licht" },
		{ "vieleck", { -1, 9.6, 1.2, 9.6, -0.2, 13.4 }, f = "licht" },
		{ "vieleck", { 1.4, 9.4, 3.8, 9, 2.6, 13.4 }, f = "licht" },
		{ "vieleck", { 4, 9, 6.4, 9.6, 5.6, 14.2 }, f = "licht" },
		{ "vieleck", { -4.4, 14.2, -1.8, 14.8, -3.6, 10.8 }, f = "licht-25", st = 2 },
		{ "vieleck", { -1.4, 15, 1, 15, -0.4, 11.4 }, f = "licht-25", st = 2 },
		{ "vieleck", { 1.6, 14.8, 4.2, 14, 3.4, 10.6 }, f = "licht-25", st = 2 },
		{ "kurve", { -6.4, 9.8, -5, 8, -3.6, 9.4, -2.4, 7.8, -1, 9.6, 0.2, 8, 1.4, 9.4, 2.6, 7.6, 3.8, 9, 5.2, 7.6, 6.6, 9.6 }, 0.6, rund = false, f = "kontur", st = 2 },
		-- weiche Schatten aus der Dose, ein Hauch Farbe von den Buchstaben
		{ "nebel", 7.4, -3, 4, 9, d = 0.3, f = "kontur", st = 2, dreh = -10 },
		{ "nebel", -7, -9, 3.6, 5, d = 0.45, f = "haupt-20", st = 3 },
		{ "nebel", 1, 19, 7, 2.4, d = 0.25, f = "kontur", st = 2 },
		-- Augenhöhlen, darin glüht es
		{ "vieleck", { -8.6, -4, -1.2, 0.6, -2.4, 4.8, -8.4, 2.4 }, f = "kontur" },
		{ "vieleck", { 8.8, -5.4, 1.4, 0.4, 2.6, 4.2, 8.8, 1.6 }, f = "kontur" },
		{ "nebel", -5, 1.6, 4, 3, d = 0.35, f = "glut", st = 2, korn = 0.3 },
		{ "nebel", 5.2, 1, 4, 3, d = 0.35, f = "glut", st = 2, korn = 0.3 },
		{ "vieleck", { -7.4, -0.8, -2, 2, -3.6, 3.2, -6.4, 2.4 }, f = "glut" },
		{ "vieleck", { 7.6, -1.8, 2.2, 1.8, 3.8, 3, 6.8, 1.8 }, f = "glut" },
		{ "vieleck", { -4.8, -0.2, -4.2, 3.6, -5.4, 2.8 }, f = "kontur", st = 2 },
		{ "vieleck", { 5, -0.8, 5.6, 2.6, 4.4, 3.2 }, f = "kontur", st = 2 },
		-- Nase, eingeschlagene Stelle, Sprünge
		{ "vieleck", { -1, 6.6, 0.1, 2.8, 1.6, 6.4 }, f = "kontur" },
		{ "vieleck", { 2.6, -14.9, 9.4, -10, 5.6, -10.4, 2.2, -7.4 }, f = "kontur", st = 2 },
		{ "kurve", { 3, -8.6, 0.6, -7.6, 1.6, -5, -0.6, -3.4 }, 0.7, eckig = true, rund = false, f = "kontur", st = 2 },
		{ "kurve", { 1, -7.4, -2, -8.6, -3, -11.4 }, 0.5, eckig = true, rund = false, f = "kontur", st = 3 },
		{ "kurve", { -5.6, 16, -4.6, 18, -5.6, 20 }, 0.5, eckig = true, rund = false, f = "kontur", st = 3 },
		-- Schraffur
		zack({ -9.6, -8, -9.2, -3, -8.8, 0.6 }, { -6, -9, -6.4, -4.6, -6.6, -2.6 }, 20, { dick = 0.42, saat = 7, st = 2 }),
		zack({ 9.8, -7, 8.8, -1, 10, 2.6 }, { 6.6, -7, 6.6, -3.6, 7.6, 1.6 }, 22, { dick = 0.42, saat = 8, st = 2 }),
		zack({ -10.4, 3.6, -7, 6, -6, 9 }, { -8, 2.6, -4.6, 5, -3.4, 8 }, 16, { dick = 0.42, saat = 9, st = 2 }),
		zack({ -6, 18.8, 0.6, 21, 7, 17 }, { -5, 15.6, 0.4, 17.4, 6, 14.4 }, 26, { dick = 0.42, saat = 10, st = 2 }),
	} },
	{ "glanz", 4.4, 14.4, 5, 84, 0.6, st = 3 },
	{ "glanz", 36.4, 12.6, 5, 84, 0.6, st = 3 },
	{ "glanz", 86.4, 10.4, 5, 84, 0.6, st = 3 },
}
for _, l in { { 25, 26.6, 1.3, 0.2, 2 }, { 38.6, 15.6, 1, 1.4, 3 }, { 93.4, 29.4, 1.1, 0.9, 2 }, { 10, 11, 0.9, 2, 3 } } do
	table.insert(t6, loch(l[1], l[2], l[3], l[4], l[5]))
end
table.insert(B, {
	n = "KILLZONE", b = 100, h = 42, saat = 5, farben = "gift", gut = { "rot", "pink", "eis", "feuer", "weiss" }, wort = "KILLZONE", teile = t6,
})

return B
