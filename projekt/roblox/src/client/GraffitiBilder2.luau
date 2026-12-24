--!strict
-- Gesprühte Wandbilder, Teil 2: Raubtiere (gemalt von Graffiti.luau; so baut man ein Motiv: siehe GraffitiBilder1.luau und die Anleitung für die Künstler)
local B: { any } = {}

-- ---------- Pinsel ----------
local Pinsel = require(script.Parent.GraffitiPinsel)
type Mehr = Pinsel.Mehr
local strich, klingen, kleiner, rand, zahnreihe, dreiecke, zack = Pinsel.strich, Pinsel.klingen, Pinsel.kleiner, Pinsel.rand, Pinsel.zahnreihe, Pinsel.dreiecke, Pinsel.zack
local D = "haupt~schatten:65" -- dunkler Grund: Darauf kommen helle Striche, die Lücken bleiben als Schatten stehen

-- ---------- Wolf ----------
do
	local WOLF: Mehr = { x = 5.6, y = 12.6, mal = 0.81, dreh = -5 }
	local function wolf(t: any): any
		for k, v in WOLF do t[k] = v end
		table.insert(t, 1, "gruppe")
		return t
	end
	-- Mähne aus Klingen: erst die hintere Reihe, dann die vordere
	local HINTEN = {
		{ 54, 26, 7, 80, 26, 9, 98, 23, 0.6 },
		{ 53, 38, 8, 82, 46, 11, 101, 53, 0.6 },
		{ 49, 48, 8, 74, 66, 11, 88, 81, 0.6 },
		{ 45, 56, 8, 55, 73, 11, 52, 92, 0.6 },
	}
	local VORN = {
		{ 54, 20, 7, 80, 16.6, 9, 103, 7, 0.6 },
		{ 53, 31, 8, 83, 35, 11.4, 107, 37, 0.6 },
		{ 50, 43, 8, 81, 56, 12.4, 104, 72, 0.6 },
		{ 47, 52, 8, 66, 73, 12.4, 75, 98, 0.6 },
		{ 38, 64, 8, 42, 74, 8, 37, 86, 0.6 },
	}
	local OHR_FERN, OHR = { 45, 16, 10, 50, 8, 8.6, 58, -5, 0.6 }, { 56, 22, 13, 71, 10, 13, 90, -4.6, 0.6 }
	local WANGE = {
		{ 50, 32, 4, 67, 28, 8, 90, 29.6, 0.6 },
		{ 42, 41, 5, 59, 38, 7.6, 79, 41, 0.6 },
		{ 43, 46, 6, 60, 48, 8, 78, 58, 0.6 },
		{ 45, 51, 6, 57, 59, 7.6, 65, 74, 0.6 },
	}
	local RAND: { { number } } = { OHR_FERN, OHR }
	for _, l in { HINTEN, VORN } do
		for _, q in l do table.insert(RAND, q) end
	end
	local SCHATTEN: { { number } } = {}
	for _, q in RAND do
		if q ~= OHR_FERN then table.insert(SCHATTEN, kleiner(q, 1.15, 6.6, 7.4)) end
	end
	-- Fellklingen: jede mit eigenem Umriss, dunklem Grund, hellerer Fläche und einem Lichtstrich
	local function fell(liste: { { number } }, grund: string, f: string, licht: string, umriss: number, st: number?): { any }
		local l: { any } = {}
		for _, p in liste do
			table.insert(l, klingen({ p }, umriss, "kontur", { fein = 0.9, st = 2 })[1])
			table.insert(l, strich(p, grund, { fein = 0.8 }))
			table.insert(l, strich(kleiner(p, 0.56, -0.6, -1), f, { fein = 0.6, st = st }))
			table.insert(l, strich(kleiner(p, 0.13, -1.4, -2.8), licht, { fein = 0.6, st = 3 }))
		end
		return l
	end
	table.insert(B, {
		n = "Wolf", b = 100, h = 93, farben = "eis", gut = { "violett", "weiss", "rot", "gift" },
		teile = {
			{ "nebel", 34, 46, 32, 28, d = 0.45 },
			{ "nebel", 72, 56, 24, 24, f = "neben", d = 0.5, st = 2 },
			{ "kurve", { 40, 30, 21, 25, 60, 7, 46, 19, 87, 10, 62, 30, 96, 31, 72, 48, 97, 61, 62, 66, 85, 80, 40, 76, 64, 86, 11, 79, 34, 88, 40, 70 }, 5, f = "neben", d = 0.1, weich = 1.6, rund = false, st = 2 },
			{ "gruppe", kontur = 0.8, weich = 0, st = 2, teile = {
				{ "laeufer", 26, 74, 16, 1.4, f = "haupt" },
				{ "laeufer", 49, 78, 12, 1.4, f = "neben", st = 3 },
			} },
			wolf({ st = 3, teile = klingen(SCHATTEN, 0, "schatten", { fein = 1.2 }) }),
			wolf({ teile = klingen(RAND, 2.5, "glut", { fein = 1, st = 3 }) }),
			wolf({ teile = {
				rand({ 15, 71, 13.6, 76, 20, 79.4, 29, 77.4, 36, 82 }, 2.6, 1.9, "glut", { st = 3 }),
				rand({ 11, 43, 5, 40, 3.4, 35, 8, 28.6, 24, 23.6, 30, 23, 36, 15, 44, 11 }, 2.6, 1.9, "glut", { st = 3 }),
			} }),
			-- Mähne, Ohren
			wolf({ teile = fell(HINTEN, D .. "-20", "haupt-22", "haupt+20", 1.5, 2) }),
			wolf({ teile = fell(VORN, D, "haupt", "haupt+60", 1.5) }),
			wolf({ teile = fell({ OHR_FERN }, D .. "-20", "haupt-22", "haupt+20", 1.5, 2) }),
			-- Schädel und Unterkiefer
			wolf({ kontur = 1.6, weich = 0, nebel = 6, nebeld = 0.45, nebeln = 5, teile = {
				{ "vieleck", { 4, 35, 8, 29, 24, 24, 30, 23.5, 36, 15.5, 44, 10, 57.6, 8, 58, 52, 30, 46.4, 10, 43 }, f = "haupt" },
				{ "vieleck", { 14, 75.5, 15, 70, 48, 51, 57, 55, 51, 70, 41, 76, 20, 79 }, f = D },
			} }),
			wolf({ teile = {
				strich({ 15, 74, 2, 28, 72.5, 6, 42, 65, 6, 54, 56, 1 }, "haupt", { fein = 0.8 }),
				strich({ 14, 37, 3, 28, 38.5, 7, 46, 42, 8, 60, 40, 0.8 }, "haupt+45", { fein = 1 }),
				strich({ 10, 31, 0.8, 24, 26.4, 3.6, 33, 26, 0.8 }, "haupt+60", { fein = 0.8, st = 3 }),
				-- Rachen
				{ "vieleck", { 9, 42.5, 29, 45, 48, 54.5, 28, 69.5, 14, 72.5, 16, 57 }, f = "kontur" },
				{ "nebel", 36, 55, 8, 5, f = "neben", d = 0.4, st = 3 },
				strich({ 46, 57, 3, 34, 62.6, 5, 22, 65, 4, 10, 57, 0.6 }, "neben", { fein = 0.8, st = 2 }),
				strich({ 38, 60, 0.4, 28, 63, 1.4, 14, 60, 0.4 }, "neben+50", { fein = 0.4, st = 3 }),
			} }),
			-- Zähne
			wolf({ kontur = 0.7, weich = 0, teile = {
				strich({ 10.8, 43, 4, 10.6, 48, 2.8, 11.6, 55.6, 0.5 }, "licht-25", { fein = 0.5, st = 2 }),
				strich({ 24.2, 45, 4, 25.6, 53.4, 0.5 }, "licht", { fein = 0.5, st = 2 }),
				strich({ 29.6, 46.8, 4.6, 31.2, 56.6, 0.5 }, "licht", { fein = 0.5 }),
				strich({ 36.4, 49.4, 6.4, 36.4, 54, 4.6, 38.4, 61, 0.5 }, "licht", { fein = 0.5 }),
				strich({ 17.4, 43.4, 7.4, 17.6, 53, 5.4, 22, 65.4, 0.5 }, "licht", { fein = 0.5 }),
				strich({ 26.4, 70, 4.6, 25, 63.4, 0.5 }, "licht", { fein = 0.5, st = 2 }),
				strich({ 33, 67.6, 5.4, 31, 59.6, 0.5 }, "licht", { fein = 0.5 }),
				strich({ 18.6, 72.4, 7.4, 14.4, 64, 5.4, 13, 53.4, 0.5 }, "licht", { fein = 0.5 }),
			} }),
			-- Zahnfleisch und Unterlippe liegen über den Zähnen
			wolf({ kontur = 0.7, weich = 0, teile = {
				strich({ 8.6, 42.6, 1, 17.6, 42.6, 3.6, 29, 45.4, 3.8, 45, 53, 0.8 }, "neben", { fein = 0.6 }),
				strich({ 13, 75, 1, 22, 73, 4.4, 34, 69, 4, 47, 60, 0.8 }, "haupt", { fein = 0.6 }),
			} }),
			-- Ohr, Backenfell liegt über dem Schädel
			wolf({ teile = fell({ OHR }, D, "haupt", "haupt+60", 1.5) }),
			wolf({ teile = { strich({ 63, 17, 1, 74, 9.6, 5, 86.6, -1, 0.6 }, "kontur", { fein = 0.6, st = 2 }) } }),
			wolf({ teile = fell(WANGE, "haupt", "haupt+45", "licht", 1.1) }),
			wolf({ teile = {
				-- Augenhöhle, Auge
				strich({ 30, 35, 0.8, 44, 29, 9, 58, 19.6, 5.4, 70, 17, 0.8 }, "kontur", { fein = 1 }),
				strich({ 32, 27, 0.8, 43, 19.6, 5.5, 58, 13.4, 0.8 }, "haupt+60", { fein = 0.9 }),
				{ "nebel", 47, 28, 8, 5, f = "glut", d = 0.35, st = 3 },
				strich({ 37, 32.7, 0.5, 47, 29.4, 5, 56, 21, 0.5 }, "glut", { fein = 0.5 }), -- für die Leuchttafel, darüber ab „Mittel“ das kantige Auge
				{ "vieleck", { 37, 32.8, 46, 28, 56, 21, 51.5, 28.5, 45.5, 32.4 }, f = "glut", st = 2 },
				strich({ 47, 26.6, 0.4, 46, 29.4, 2, 44.6, 33, 0.4 }, "kontur", { fein = 0.4 }),
				strich({ 26, 28, 0.6, 31, 23, 3, 36, 17, 0.6 }, "kontur", { st = 2 }),
				strich({ 28.6, 27, 0.4, 31.5, 23.6, 1.6, 34.5, 20, 0.4 }, "glut", { fein = 0.4, st = 2 }),
				-- Nase
				strich({ 6, 35, 9, 14, 33, 6 }, "kontur", { fein = 1 }),
				{ "vieleck", { 4, 34, 8, 28.6, 14, 29, 16, 34, 11, 39, 5, 40 }, f = "kontur", st = 2 },
				strich({ 7, 32, 0.4, 10, 30.4, 1.4, 14, 31.6, 0.4 }, "licht", { fein = 0.4, st = 3 }),
				-- Falten
				strich({ 30, 28, 0.4, 27, 34, 1.8, 29, 42, 0.4 }, "kontur", { st = 2 }),
				strich({ 24, 28, 0.4, 21, 34, 1.6, 23, 40, 0.4 }, "kontur", { st = 3 }),
				strich({ 36, 36, 0.4, 34, 40, 1.6, 38, 46, 0.4 }, "kontur", { st = 3 }),
				-- Schnurrhaar-Punkte
				strich({ 15, 37.6, 1, 16.4, 38.4, 1 }, "kontur", { fein = 0.5, st = 3 }),
				strich({ 19, 39.4, 1, 20.4, 40, 1 }, "kontur", { fein = 0.5, st = 3 }),
				-- Fellspitzen in der zweiten Farbe angehaucht
				{ "nebel", 96, 66, 10, 7, f = "neben", d = 0.45, st = 3 },
				{ "nebel", 73, 90, 7, 9, f = "neben", d = 0.45, st = 3 },
				{ "nebel", 98, 37, 10, 4, f = "neben", d = 0.55, st = 3 },
				-- Glanz
				strich({ 39, 19, 0.4, 49, 14.8, 1.3, 60, 11.4, 0.4 }, "licht", { fein = 0.4, st = 2 }),
			} }),
			-- Schatten aus der Dose und schnelle Schraffur
			{ "nebel", 44, 65, 9, 4.6, f = "kontur", d = 0.35, st = 3, dreh = -34 },
			{ "nebel", 62, 40, 9, 4, f = "kontur", d = 0.5, st = 3 },
			zack({ 26, 73, 36, 71, 46, 67, 52, 62 }, { 27, 69.5, 36, 67.4, 44.5, 62.6, 50, 57 }, 46, { st = 2 }),
			zack({ 20, 43.4, 28, 44.6, 36, 47 }, { 21, 38.5, 28, 38.5, 36, 41 }, 26, { saat = 2, st = 2 }),
			zack({ 70, 35, 80, 36.8, 90, 36.6 }, { 70, 31, 80, 32.6, 90, 34 }, 34, { saat = 3, st = 2 }),
			zack({ 66, 62, 72, 73, 75, 84 }, { 61, 65, 67, 76, 72.6, 86 }, 34, { saat = 4, st = 2 }),
			zack({ 58, 21, 68, 14.4, 76, 7 }, { 55.6, 17, 66, 11, 76, 4 }, 30, { saat = 5, st = 2 }),
			{ "rauch", 82, 60, 13, 10, d = 0.35, st = 3 },
			{ "rauch", 74, 26, 10, 7, d = 0.45, st = 3 },
			{ "kratzer", 74, 44, 20, 24, 3, st = 3 },
			{ "spritzer", 20, 62, 26, 9, f = "haupt+45", kegel = { 200, 2 }, gr = { 0.2, 0.9 } },
			{ "gruppe", x = 80, y = 66, mal = 0.6, st = 3, teile = { { "spritzer", 0, 0, 28, 0, f = "kontur", st = 3 } } },
			{ "gruppe", x = 40, y = 28, mal = 0.6, st = 3, teile = { { "spritzer", 0, 0, 30, 0, f = "licht", st = 3 } } },
		},
	})
end

-- ---------- Kobra ----------
do
	local KOBRA: Mehr = { x = 11, y = 6, mal = 0.79, dreh = 3 }
	local function kobra(t: any): any
		for k, v in KOBRA do t[k] = v end
		table.insert(t, 1, "gruppe")
		return t
	end
	local function kopf(t: any): any -- Kopf der Kobra: eigene Größe und Neigung
		t[1], t.x, t.y, t.mal, t.dreh = "gruppe", 0, 12, 0.92, -13
		return kobra({ teile = { t } })
	end
	local LEIB = { { 47, 68, 26, 45, 86, 24, 56, 101, 17, 70, 106.4, 12 }, { 62, 104, 14, 73, 106.6, 11, 90, 104, 6, 108, 91, 0.6 } }
	-- Nackenschild: oben rund wie bei einer echten Kobra, unten zerrissen
	local SCHILD = { 80, 9, 92, 15, 100, 26, 104, 38, 108, 54, 95, 49, 103, 71, 87, 65, 91, 86, 75, 77, 47, 95, 24, 79, 7, 89, 14, 69, -4, 75, 3, 51.6, -9, 57, -6, 39, -2, 26, 5, 16, 16, 11 }
	-- Schlangenschuppen: Zickzack-Linien nebeneinander entlang einer glatten Bahn { x, y, Breite, … }, jede zweite verschoben – so entstehen Rauten
	local function schuppen(p: { number }, zahl: number, reihen: number, f: string): { any }
		local l: { any } = {}
		local n = #p // 3
		local function stelle(u: number, k: number): number
			local i = math.clamp(math.floor(u), 1, n - 1)
			local t = u - i
			local function bei(j: number): number return p[(math.clamp(j, 1, n) - 1) * 3 + k] end
			local a, b, c, d = bei(i - 1), bei(i), bei(i + 1), bei(i + 2)
			return b + 0.5 * t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a)))
		end
		for r = 1, reihen do
			local q: { number } = {}
			for i = 0, zahl do
				local u = 1 + (n - 1) * i / zahl
				local x, y = stelle(u, 1), stelle(u, 2)
				local dx, dy = stelle(math.min(n, u + 0.1), 1) - stelle(math.max(1, u - 0.1), 1), stelle(math.min(n, u + 0.1), 2) - stelle(math.max(1, u - 0.1), 2)
				local w = math.max(1e-6, math.sqrt(dx * dx + dy * dy))
				local weit = stelle(u, 3) / reihen
				local seite = (r - (reihen + 1) / 2 + (if (i + r) % 2 == 0 then 0.5 else -0.5)) * weit
				table.insert(q, x - dy / w * seite)
				table.insert(q, y + dx / w * seite)
			end
			table.insert(l, { "kurve", q, 0.8, f = f, eckig = true, rund = false, st = 3 })
		end
		return l
	end
	-- Augenwülste: Platten mit eigenem Umriss, laufen in Hörner aus
	local WULST = { { 50, 18, 3, 40, 11, 6.4, 24, 5, 5.4, 7, 0, 0.6 }, { 50, 18, 3, 60, 11, 6.4, 76, 5, 5.4, 93, 0, 0.6 } }
	table.insert(B, {
		n = "Kobra", saat = 2, b = 100, h = 100, farben = "gift", gut = { "violett", "rot", "eis", "pink" },
		teile = {
			{ "nebel", 32, 40, 32, 32, d = 0.45 },
			{ "nebel", 70, 66, 24, 24, f = "neben", d = 0.5, st = 2 },
			{ "kurve", { 40, 40, 9, 34, 24, 10, 11, 18, 50, 5, 60, 16, 87, 6, 74, 24, 96, 24, 80, 46, 96.6, 60, 60, 72, 84, 82, 50, 74, 13, 74, 5, 84, 34, 88, 15, 95, 52, 90 }, 5, f = "neben", d = 0.1, weich = 1.6, rund = false, st = 2 },
			{ "gruppe", kontur = 0.8, weich = 0, st = 2, teile = {
				{ "laeufer", 6.6, 84, 10, 1.4, f = "neben" },
				{ "laeufer", 34, 76, 15, 1.2, f = "haupt", st = 3 },
				{ "laeufer", 84, 64, 14, 1.2, f = "neben", st = 3 },
			} },
			-- Schlagschatten: nur die Seite, die man sieht
			kobra({ st = 3, teile = {
				strich({ 58, 90, 20, 60, 106, 16, 80, 111, 11, 97, 108, 7, 112, 97, 1 }, "schatten", { fein = 1.2 }),
				{ "vieleck", { 86, 9, 98, 17, 107, 33, 117, 62, 104, 58, 112, 80, 95, 74, 99, 95, 80, 86, 60, 96 }, f = "schatten" },
				{ "vieleck", { 4, 62, -2, 83, 20, 77, 13, 97, 29, 88, 40, 100, 50, 90 }, f = "schatten" },
			} }),
			-- Leib mit Schwanz: Rand hinter dem Schild, Farbe davor
			kobra({ teile = klingen(LEIB, 2.6, "glut", { fein = 1.2, st = 3 }) }),
			kobra({ teile = klingen(LEIB, 1.7, "kontur", { fein = 1.2, st = 2 }) }),
			kobra({ kontur = 1.7, saum = 0.9, saumf = "glut", nebel = 8, nebeld = 0.45, nebeln = 6, teile = {
				{ "vieleck", SCHILD, f = D, spitz = 3 },
			} }),
			kobra({ teile = klingen(LEIB, 0, D, { fein = 0.9, zwei = true }) }),
			kobra({ teile = {
				-- Nackenschild
				strich({ 36, 16, 3, 13, 22, 13, 3, 44, 13, 16, 66, 11, 42, 88, 2 }, "haupt", { fein = 1.2 }),
				strich({ 64, 16, 3, 86, 22, 12, 95, 44, 12, 81, 65, 10, 54, 88, 2 }, "haupt", { fein = 1.2 }),
				{ "gruppe", teile = schuppen({ 26, 18, 6, 12, 23, 10, 4, 44, 10, 15, 65, 9, 34, 82, 4 }, 26, 3, "haupt~schatten:35") },
				{ "gruppe", teile = schuppen({ 74, 17, 6, 87, 22, 10, 95, 44, 10, 82, 64, 9, 62, 82, 4 }, 26, 3, "haupt~schatten:35") },
				strich({ 10, 18, 0.8, 0, 32, 3.4, -4, 44, 0.8 }, "haupt+60", { fein = 0.7, st = 3 }),
				strich({ 2, 50, 0.8, 4, 60, 2.6, 12, 70, 0.8 }, "haupt+60", { fein = 0.7, st = 3 }),
				strich({ 86, 15, 0.8, 95, 28, 2.4, 100, 42, 0.8 }, "haupt+45", { fein = 0.7, st = 3 }),
				-- falsche Augen auf dem Schild
				strich({ 37, 56, 1, 24, 46, 10, 6, 36, 1 }, "kontur", { fein = 0.8 }),
				strich({ 62, 56, 1, 75, 46, 10, 92, 36, 1 }, "kontur", { fein = 0.8 }),
				strich({ 34, 54, 0.8, 23, 46, 6, 10, 39, 0.8 }, "neben", { fein = 0.8 }),
				strich({ 65, 54, 0.8, 76, 46, 6, 88, 39, 0.8 }, "neben", { fein = 0.8 }),
				-- Bauch
				{ "gruppe", kontur = 1.1, weich = 0, teile = {
					strich({ 50, 50, 20, 49, 70, 22, 47, 86, 19, 58, 101, 10, 68, 104.6, 6 }, "haupt+65", { fein = 1.2 }),
					strich({ 64, 103.6, 7, 78, 105.4, 5, 90, 102.4, 2.2, 102, 95, 0.5 }, "haupt+65", { fein = 0.5 }),
				} },
				-- Rippen und Bauchschuppen in einem Zug
				strich({ -4, 31, 0.6, 16, 37, 2, 38, 48, 0.6 }, "kontur", { fein = 0.6, st = 3 }),
				strich({ 98, 32, 0.6, 82, 37, 2, 60, 48, 0.6 }, "kontur", { fein = 0.6, st = 3 }),
				strich({ -2, 49, 0.6, 18, 58, 2, 38, 60, 1, 50, 64, 2, 62, 60, 1, 80, 58, 2, 96, 49, 0.6 }, "kontur", { fein = 0.6 }),
				strich({ 8, 67, 0.6, 24, 72, 2, 37, 70, 1, 49, 75, 2, 61, 70, 1, 74, 72, 2, 87, 65, 0.6 }, "kontur", { fein = 0.6 }),
				strich({ 22, 80, 0.6, 36, 80, 1.6, 48, 85, 2, 59, 80, 1.6, 72, 78, 0.6 }, "kontur", { fein = 0.6, st = 3 }),
				strich({ 38, 93, 0.6, 48, 95, 1.8, 58, 88, 0.6 }, "kontur", { fein = 0.6, st = 2 }),
				strich({ 50, 105, 0.6, 58, 103, 1.6, 62, 95, 0.6 }, "kontur", { fein = 0.6, st = 3 }),
				strich({ 67, 111, 0.6, 71.4, 106.6, 1.6, 71, 101, 0.6 }, "kontur", { fein = 0.6, st = 3 }),
				strich({ 82, 109, 0.6, 85, 104.6, 1.4, 83, 100, 0.6 }, "kontur", { fein = 0.6, st = 3 }),
				-- Schatten des Kopfes auf der Brust
				{ "nebel", 54, 66, 20, 9, f = "kontur", d = 0.25, st = 3 },
			} }),
			-- Kopf
			kopf({ teile = {
				rand({ 24, 6, 30, 2.4, 40, -1, 50, -3, 60, -1, 70, 2.4, 76, 6 }, 2.6, 1.9, "glut", { st = 3 }),
				klingen(WULST, 2.6, "glut", { fein = 0.9, st = 3 })[1], klingen(WULST, 2.6, "glut", { fein = 0.9, st = 3 })[2],
				{ "nebel", 20, 10, 12, 9, d = 0.5, st = 3 },
				{ "nebel", 80, 8, 12, 9, d = 0.5, st = 3 },
			} }),
			kopf({ teile = { strich({ 50, 3, 24, 50, 13, 54, 50, 30, 46, 50, 50, 34, 50, 66, 6 }, "haupt", { fein = 1.2 }) } }), -- für die Leuchttafel, sonst verdeckt
			kopf({ kontur = 1.7, weich = 0, teile = {
				{ "vieleck", { 50, -3, 60, -1, 72, 3, 81, 10, 91, 19, 78, 25, 75, 37, 70, 51, 61, 63, 53, 71, 47, 71, 39, 63, 30, 51, 25, 37, 22, 25, 9, 19, 19, 10, 28, 3, 40, -1 }, f = "haupt", st = 2 },
			} }),
			kopf({ teile = {
				-- Schädelplatten, Licht und Schatten
				strich({ 49, -1, 2, 49, 8, 7, 50, 18, 2 }, "haupt+45", { fein = 0.8, st = 3 }),
				strich({ 86, 4, 0.8, 74, 20, 5, 71, 42, 4.6, 60, 62, 0.8 }, D, { fein = 0.8 }),
				strich({ 15, 5, 0.8, 26, 22, 3, 30, 42, 3, 42, 62, 0.8 }, "haupt+45", { fein = 0.8, st = 3 }),
				strich({ 41, 1, 0.4, 41, 8, 1.4, 46, 15, 0.4 }, "kontur", { fein = 0.4, st = 3 }),
				strich({ 58, 1, 0.4, 58, 8, 1.4, 53, 15, 0.4 }, "kontur", { fein = 0.4, st = 3 }),
				-- Rachen
				strich({ 50, 25, 24, 50, 33, 39, 50, 47, 34, 50, 59, 8 }, "kontur", { fein = 1 }), -- für die Leuchttafel
				{ "vieleck", { 50, 21, 62, 22.5, 72, 30, 70, 45, 60, 58, 50, 63, 40, 58, 30, 45, 28, 30, 38, 22.5 }, f = "kontur", st = 2 },
				strich({ 29, 33, 1, 37, 25.5, 4.5, 50, 22.5, 4, 63, 25.5, 4.5, 71, 33, 1 }, "neben", { fein = 0.8 }),
				strich({ 32, 45, 1, 40, 56, 4, 50, 61, 4.4, 60, 56, 4, 68, 45, 1 }, "neben", { fein = 0.8 }),
				{ "nebel", 50, 40, 10, 9, f = "neben", d = 0.55 },
				strich({ 42.6, 31, 0.5, 50, 28.4, 1.6, 57.4, 31, 0.5 }, "neben-45", { fein = 0.5, st = 3 }),
				strich({ 43.6, 35, 0.5, 50, 32.8, 1.3, 56.4, 35, 0.5 }, "neben-55", { fein = 0.5, st = 3 }),
				-- Augen
				strich({ 21, 10.6, 0.8, 35, 17, 8.4, 49, 22, 1 }, "kontur", { fein = 0.8 }),
				strich({ 79, 10.6, 0.8, 65, 17, 8.4, 51, 22, 1 }, "kontur", { fein = 0.8 }),
				{ "nebel", 37, 15, 7, 4, f = "glut", d = 0.4, st = 3 },
				{ "nebel", 63, 15, 7, 4, f = "glut", d = 0.4, st = 3 },
				strich({ 27, 12.2, 0.5, 35, 17, 4.2, 45, 18.8, 0.5 }, "glut", { fein = 0.5 }), strich({ 73, 12.2, 0.5, 65, 17, 4.2, 55, 18.8, 0.5 }, "glut", { fein = 0.5 }), -- für die Leuchttafel
				{ "vieleck", { 26, 11.4, 45, 18.6, 39.6, 20.4, 31, 17.8 }, f = "glut", st = 2 },
				{ "vieleck", { 74, 11.4, 55, 18.6, 60.4, 20.4, 69, 17.8 }, f = "glut", st = 2 },
				strich({ 38, 14.6, 0.4, 38.4, 17.6, 1.4, 37.2, 21.4, 0.4 }, "kontur", { fein = 0.4 }),
				strich({ 62, 14.6, 0.4, 61.6, 17.6, 1.4, 62.8, 21.4, 0.4 }, "kontur", { fein = 0.4 }),
				-- Glanz
				strich({ 37, 3.4, 0.4, 44, 0.6, 1.3, 52, 0.4, 0.4 }, "licht", { fein = 0.4, st = 2 }),
				strich({ 40, 24, 0.4, 46, 22.6, 1.1, 53, 22.4, 0.4 }, "licht", { fein = 0.4, st = 3 }),
			} }),
			kopf({ teile = {
				klingen(WULST, 1.3, "kontur", { fein = 1, st = 2 })[1], klingen(WULST, 1.3, "kontur", { fein = 1, st = 2 })[2],
				strich(WULST[1], D, { fein = 0.7 }), strich(WULST[2], D, { fein = 0.7 }),
				strich(kleiner(WULST[1], 0.6, 0, -1.2), "haupt+30", { fein = 0.6 }), strich(kleiner(WULST[2], 0.6, 0, -1.2), "haupt+30", { fein = 0.6 }),
				strich({ 27, 2.6, 0.4, 29.6, 6, 1.1, 29, 9.6, 0.4 }, "kontur", { fein = 0.4, st = 3 }), strich({ 21, 1.6, 0.4, 23, 4.6, 1, 22.4, 7.6, 0.4 }, "kontur", { fein = 0.4, st = 3 }),
				strich({ 73, 2.6, 0.4, 70.4, 6, 1.1, 71, 9.6, 0.4 }, "kontur", { fein = 0.4, st = 3 }), strich({ 79, 1.6, 0.4, 77, 4.6, 1, 77.6, 7.6, 0.4 }, "kontur", { fein = 0.4, st = 3 }),
				strich(kleiner(WULST[1], 0.15, 0, -3), "haupt+75", { fein = 0.5, st = 3 }), strich(kleiner(WULST[2], 0.15, 0, -3), "haupt+75", { fein = 0.5, st = 3 }),
			} }),
			-- Gift an den Zähnen, Zunge, Zähne
			{ "gruppe", kontur = 0.6, weich = 0, teile = {
				strich({ 58.7, 45, 0.8, 58.7, 53, 0.9, 58.8, 58.6, 1.8, 58.8, 62, 2.9, 58.8, 64.4, 1.4 }, "glut", { fein = 0.6 }),
				strich({ 47.6, 47.6, 0.8, 47.7, 52, 0.8, 47.7, 55.4, 2, 47.7, 57.4, 1 }, "glut", { fein = 0.5, st = 2 }),
			} },
			kopf({ kontur = 1.1, weich = 0, teile = {
				strich({ 51, 41, 1, 50, 56, 4.4, 43, 68, 3.6, 31, 75, 2.6, 17, 74, 0.6 }, "neben", { fein = 0.6 }),
				strich({ 35, 73.6, 2.2, 28, 81, 1.8, 19, 87, 0.6 }, "neben", { fein = 0.6 }),
			} }),
			kopf({ kontur = 0.8, weich = 0, teile = {
				strich({ 37.6, 24, 6.8, 36.4, 36, 4.8, 42, 53, 0.6 }, "licht", { fein = 0.6 }),
				strich({ 62.4, 24, 6.8, 63.6, 36, 4.8, 58, 53, 0.6 }, "licht", { fein = 0.6 }),
				strich({ 31.6, 28, 0.8, 37, 24, 5, 44, 23, 0.8 }, "neben", { fein = 0.6, st = 2 }),
				strich({ 68.4, 28, 0.8, 63, 24, 5, 56, 23, 0.8 }, "neben", { fein = 0.6, st = 2 }),
			} }),
			-- Schatten aus der Dose und schnelle Schraffur
			{ "nebel", 18, 64, 9, 5, f = "kontur", d = 0.4, st = 3 },
			{ "nebel", 82, 62, 9, 6, f = "kontur", d = 0.4, st = 3 },
			zack({ 22, 47, 30, 53, 38, 57 }, { 20, 52, 28, 59, 36, 63 }, 30),
			zack({ 62, 57, 72, 52, 82, 47 }, { 63, 63, 74, 58, 84, 53 }, 34, { saat = 2 }),
			zack({ 54, 20, 63, 14.4, 73, 7.6 }, { 57, 15, 64.6, 10.6, 73, 5 }, 34, { saat = 3 }),
			zack({ 17, 17.6, 24, 19, 30.6, 20.4 }, { 17, 14.6, 24, 15.6, 31, 16.6 }, 26, { saat = 4 }),
			zack({ 46, 92.6, 57, 97, 70, 95.4 }, { 47, 88.6, 58, 93.4, 70, 92 }, 34, { saat = 6 }),
			{ "rauch", 78, 46, 9, 12, d = 0.4, st = 3 },
			{ "rauch", 20, 58, 10, 8, d = 0.45, st = 3 },
			{ "kratzer", 78, 56, 18, 118, 3, st = 3 },
			{ "spritzer", 62, 52, 30, 9, f = "glut", kegel = { 60, 1.8 } },
			{ "gruppe", x = 78, y = 60, mal = 0.6, st = 3, teile = { { "spritzer", 0, 0, 30, 0, f = "kontur", st = 3 } } },
			{ "gruppe", x = 24, y = 26, mal = 0.6, st = 3, teile = { { "spritzer", 0, 0, 26, 0, f = "licht", st = 3 } } },
		},
	})
end

-- ---------- Drache ----------
do
	local DRACHE: Mehr = { x = 7.6, y = 4.6, mal = 0.85 }
	local function drache(t: any): any
		for k, v in DRACHE do t[k] = v end
		table.insert(t, 1, "gruppe")
		return t
	end
	local FEUER = {
		{ 52, 25, 3, 64, 20, 6, 73, 11, 4.4, 77, -1, 0.6 },
		{ 44, 28, 4, 66, 24, 10, 82, 15, 7, 92, 5, 3.6, 97, -3, 0.6 },
		{ 44, 29, 4, 70, 27, 12, 88, 20, 8, 98, 12, 4, 105, 3, 0.6 },
		{ 44, 30, 4, 72, 31, 13, 90, 30, 8, 99, 24.6, 4, 106, 17, 0.6 },
		{ 44, 31, 4, 70, 36, 11, 86, 39, 7, 97, 36, 4, 106, 29.6, 0.6 },
		{ 56, 34, 3, 68, 41, 8, 82, 47, 6, 94, 47, 4, 104, 42, 0.6 },
	}
	-- Halskrause und Kinnstacheln aus Klingen
	local KRAUSE = {
		{ 22, 20, 6, 9, 19.6, 6.6, -5, 16, 0.6 },
		{ 21, 25.6, 7, 7, 28, 7.6, -5, 27.6, 0.6 },
		{ 20, 31, 7, 7, 36.6, 7.6, -5, 41, 0.6 },
		{ 23, 37, 7, 13, 44, 7.2, 2, 50, 0.6 },
		{ 32, 42, 6, 26, 47.4, 5.6, 20, 53, 0.6 },
		{ 45, 45, 5, 44.6, 48.6, 4.6, 41.4, 52.6, 0.6 },
	}
	local HORN = { { 25, 15.6, 8, 11, 14, 7, 0, 10, 4, -7, 3, 0.6 } }
	local BRAUE = { { 51.6, 14.4, 1, 40, 7.6, 6, 26, 5, 8, 10, 2.4, 5.4, -5, -4, 0.6 } } -- Augenwulst und großes Horn in einem Schwung
	local NASENHORN = { { 55, 11, 7, 57.6, 5, 4.6, 63, -3, 0.6 } }
	local RAND: { { number } } = {}
	for _, l in { HORN, BRAUE, NASENHORN, KRAUSE } do
		for _, q in l do table.insert(RAND, q) end
	end
	local SCHATTEN: { { number } } = {}
	for i, q in KRAUSE do
		if i > 1 then table.insert(SCHATTEN, kleiner(q, 1.15, 5.6, 5.4)) end
	end
	-- jede Klinge mit eigenem Umriss, dunklem Grund, hellerer Fläche und einem Lichtstrich
	local function klinge(liste: { { number } }, grund: string, f: string, licht: string): { any }
		local l: { any } = {}
		for _, p in liste do
			table.insert(l, klingen({ p }, 1.3, "kontur", { fein = 0.9, st = 2 })[1])
			table.insert(l, strich(p, grund, { fein = 0.7 }))
			table.insert(l, strich(kleiner(p, 0.54, -0.5, -0.9), f, { fein = 0.6 }))
			table.insert(l, strich(kleiner(p, 0.13, -1, -2.2), licht, { fein = 0.5, st = 3 }))
		end
		return l
	end
	table.insert(B, {
		n = "Drache", b = 100, h = 52, farben = "rot", gut = { "gift", "eis", "violett", "weiss" },
		teile = {
			{ "nebel", 26, 26, 26, 18, d = 0.45 },
			{ "nebel", 76, 26, 26, 18, f = "neben", d = 0.4, st = 2 },
			{ "schraffur", { 20, 8, 66, -1, 88, 50, 26, 53 }, f = "haupt-38", winkel = -64, abstand = 4.6, dick = 3.6, d = 0.1 },
			drache({ st = 3, teile = klingen(SCHATTEN, 0, "schatten", { fein = 1 }) }),
			drache({ teile = klingen(RAND, 2.1, "glut", { fein = 0.8, st = 3 }) }),
			-- Feuer
			drache({ teile = klingen(FEUER, 1.9, "glut", { fein = 0.8, st = 3 }) }),
			drache({ teile = klingen(FEUER, 1.2, "kontur", { fein = 0.8, st = 2 }) }),
			drache({ teile = klingen(FEUER, 0, "neben", { fein = 0.7, zwei = true }) }),
			drache({ teile = {
				strich({ 52, 27, 2, 70, 23, 6, 84, 14, 4, 94, 2.6, 0.6 }, "glut", { fein = 0.6 }),
				strich({ 52, 28, 2, 72, 28, 9, 90, 22, 5, 103, 8.6, 0.6 }, "glut", { fein = 0.6 }),
				strich({ 52, 30, 2, 72, 33.6, 8, 89, 35, 4, 103, 26.6, 0.6 }, "glut", { fein = 0.6 }),
				strich({ 60, 36, 1, 70, 40.6, 4, 83, 44.6, 2.8, 98, 43.6, 0.6 }, "glut", { fein = 0.6, st = 2 }),
				-- dunkle Unterseiten der Flammen
				strich({ 72, 21.6, 0.6, 84, 16, 2, 94, 4.6, 0.5 }, "neben~haupt:60", { fein = 0.5, st = 3 }),
				strich({ 80, 26, 0.6, 92, 20.4, 2.2, 102, 9.6, 0.5 }, "neben~haupt:60", { fein = 0.5, st = 3 }),
				strich({ 80, 34.6, 0.6, 93, 31, 2.4, 103.6, 21, 0.5 }, "neben~haupt:60", { fein = 0.5, st = 3 }),
				strich({ 74, 39.6, 0.6, 88, 41.4, 2.2, 103, 33, 0.5 }, "neben~haupt:60", { fein = 0.5, st = 3 }),
				strich({ 66, 41, 0.6, 80, 48.4, 2.2, 100, 45, 0.5 }, "neben~haupt:60", { fein = 0.5, st = 3 }),
			} }),
			-- Halskrause, Horn, Kopf
			drache({ teile = klinge(KRAUSE, D, "haupt", "haupt+60") }),
			drache({ teile = klinge(HORN, D .. "-20", "haupt-22", "haupt+20") }),
			drache({ teile = {
				rand({ 44, 8.4, 46, 10, 52, 8.6, 60, 8, 66, 10.5, 70, 15, 70, 23.4, 66, 22 }, 2.2, 1.6, "glut", { st = 3 }),
				rand({ 64, 37, 66, 35.6, 65, 44, 57, 48.6, 46, 49, 34, 46.4, 27, 44 }, 2.2, 1.6, "glut", { st = 3 }),
			} }),
			-- Kopf und Kiefer für die Leuchttafel: Dort gewinnen immer die Striche. Die Vielecke darüber sind für die Wand und für die Doppelgänger beim Aufreißen
			drache({ teile = {
				strich({ 11, 21.6, 0.6, 21, 21, 12, 32, 17, 18, 48, 15.4, 12, 60, 15.6, 12, 68, 17, 9 }, "haupt", { fein = 1 }),
				strich({ 12, 38.4, 0.6, 22, 38, 8, 34, 40.4, 10, 48, 43.4, 9, 58, 43, 8, 64, 40, 4 }, D, { fein = 1 }),
			} }),
			drache({ kontur = 1.4, weich = 0, nebel = 6, nebeld = 0.45, nebeln = 5, teile = {
				{ "vieleck", { 8.6, 21.6, 18.6, 16.4, 13.4, 11.4, 22, 9.4, 30, 6, 40, 8, 46, 10, 52, 8.6, 60, 8, 66, 10.5, 70, 15, 70, 23.4, 63, 22, 40, 23.4, 25, 30.5, 16, 31, 10.6, 30.4, 17, 25 }, f = "haupt", spitz = 3 },
				{ "vieleck", { 25, 30.5, 42, 36.2, 61, 38, 66, 35.6, 65, 44, 57, 48.6, 46, 49, 34, 46.4, 26, 43.6, 14.6, 46.6, 19, 39.6, 9.6, 38.6, 17, 31 }, f = D, spitz = 3 },
			} }),
			-- Rachen, das Feuer kommt aus der Kehle
			drache({ teile = {
				strich({ 8, 31.4, 0.5, 18, 30.8, 1.6, 30, 30.2, 2.4 }, "kontur", { fein = 0.5, st = 2 }),
				strich({ 25.6, 30.4, 0.6, 38, 28.8, 16, 50, 29.8, 20, 61, 30, 20 }, "kontur", { fein = 0.8, zwei = true }),
				{ "nebel", 44, 29.6, 13, 8, f = "neben", d = 0.2, st = 2 },
				strich({ 32, 29.4, 0.6, 46, 29.4, 9, 60, 30, 15, 72, 30, 13 }, "neben", { fein = 0.7 }),
				strich({ 36, 29.4, 0.6, 50, 29.6, 6, 64, 29.8, 10, 76, 29, 8 }, "glut", { fein = 0.6 }),
				strich({ 41, 29.6, 0.6, 56, 29.6, 4, 70, 29, 5.4, 88, 25.6, 0.6 }, "licht", { fein = 0.6 }),
				strich({ 60, 33, 0.6, 74, 35, 2.4, 90, 34, 0.6 }, "licht", { fein = 0.6, st = 3 }),
			} }),
			-- Zähne
			drache({ kontur = 0.7, weich = 0, teile = {
				strich({ 66.4, 20.4, 5, 67.4, 26.6, 3.4, 65.4, 33.6, 0.5 }, "licht", { fein = 0.5 }),
				strich({ 58.8, 18.4, 4.2, 57.6, 25.6, 0.5 }, "licht", { fein = 0.5 }),
				strich({ 51.8, 19.2, 4, 50.2, 26.4, 0.5 }, "licht", { fein = 0.5 }),
				strich({ 45, 20.2, 3.6, 43.2, 26.4, 0.5 }, "licht", { fein = 0.5 }),
				strich({ 38.8, 21, 3.2, 36.8, 26, 0.5 }, "licht", { fein = 0.5 }),
				strich({ 59.2, 42, 5, 60.2, 35.6, 3.4, 58.4, 28.4, 0.5 }, "licht", { fein = 0.5 }),
				strich({ 52, 41.4, 4.2, 52, 34, 0.5 }, "licht", { fein = 0.5 }),
				strich({ 45.4, 39.8, 4, 45, 33, 0.5 }, "licht", { fein = 0.5 }),
				strich({ 39.4, 37.8, 3.4, 38.6, 32.2, 0.5 }, "licht", { fein = 0.5 }),
			} }),
			-- Lefzen liegen über den Zähnen
			drache({ kontur = 0.7, weich = 0, teile = {
				strich({ 31, 25.4, 0.6, 40, 19.4, 2.4, 48, 19.6, 2.2, 56.6, 17.4, 2.4, 65, 18.4, 2.6, 71, 23.4, 0.6 }, "haupt", { fein = 0.6 }),
				strich({ 32, 35, 0.6, 44, 39.8, 2.4, 54, 42.2, 2.4, 61.6, 41.6, 2.2, 66, 36.6, 0.6 }, "haupt", { fein = 0.6 }),
			} }),
			drache({ teile = {
				-- Schatten und Licht im Gesicht
				strich({ 9.6, 22, 0.6, 20, 23.4, 3.6, 30, 21, 0.6 }, D, { fein = 0.6 }),
				strich({ 11.4, 30.4, 0.6, 18, 29.4, 2.6, 25, 28, 0.6 }, D, { fein = 0.6, st = 2 }),
				strich({ 14, 12, 0.6, 21, 14.6, 2.6, 28, 13.6, 0.6 }, D, { fein = 0.6, st = 3 }),
				strich({ 11, 38, 0.6, 20, 36, 3, 30, 38.6, 0.6 }, "haupt", { fein = 0.6, st = 2 }),
				strich({ 16, 45.6, 0.6, 23, 41, 2.6, 32, 41.6, 0.6 }, "haupt", { fein = 0.6, st = 2 }),
				strich({ 11, 21, 0.4, 19.6, 18.6, 1, 28, 17, 0.4 }, "haupt+60", { fein = 0.5, st = 3 }),
				strich({ 45, 17, 0.8, 55, 14.6, 2.6, 66, 16.6, 0.8 }, D, { fein = 0.6, st = 2 }),
				strich({ 20, 34, 0.8, 34, 42, 5, 48, 45.6, 4, 61, 45, 0.8 }, "haupt", { fein = 0.7 }),
				strich({ 47, 11.4, 0.6, 55, 10.4, 1.8, 63, 9.8, 0.6 }, "haupt+60", { fein = 0.5, st = 2 }),
				-- Auge
				strich({ 29, 9.6, 0.6, 40, 14.2, 8, 53, 18.4, 0.6 }, "kontur", { fein = 0.7 }),
				{ "nebel", 42, 14, 7, 4, f = "glut", d = 0.4, st = 3 },
				strich({ 34.4, 11.4, 0.5, 41, 15.2, 4, 49, 16.9, 0.5 }, "glut", { fein = 0.5 }), -- für die Leuchttafel
				{ "vieleck", { 33.4, 10.6, 49.6, 16.8, 43, 17.8, 36.6, 15.6 }, f = "glut", st = 2 },
				strich({ 41.6, 12.4, 0.4, 42.4, 15, 1.4, 41.2, 18, 0.4 }, "kontur", { fein = 0.4 }),
				-- Nüster
				strich({ 60.6, 12.6, 0.5, 64.4, 11.6, 2.2, 67.6, 14.2, 0.5 }, "kontur", { fein = 0.5 }),
			} }),
			drache({ teile = klinge(NASENHORN, D, "haupt", "haupt+60") }),
			drache({ teile = klinge(BRAUE, D, "haupt", "haupt+60") }),
			-- Schuppen, Falten, Glanz
			drache({ st = 3, teile = {
				-- Schuppen auf der Wange
				strich({ 30, 13, 0.3, 32.6, 15.4, 0.9, 31.4, 18.4, 0.3 }, D, { fein = 0.4 }),
				strich({ 34.6, 16.4, 0.3, 37, 18.2, 0.9, 36.2, 20.6, 0.3 }, D, { fein = 0.4 }),
				strich({ 29.4, 19.6, 0.3, 31.6, 21.2, 0.9, 30.4, 23.4, 0.3 }, D, { fein = 0.4 }),
				strich({ 23.4, 25, 0.3, 25.4, 26.4, 0.9, 24.4, 28.2, 0.3 }, D, { fein = 0.4 }),
				strich({ 28, 42.6, 0.4, 32.4, 40.6, 1.3, 33.6, 36.4, 0.4 }, "kontur", { fein = 0.4 }),
				strich({ 38, 46, 0.4, 41, 43.4, 1.2, 41.4, 39.6, 0.4 }, "kontur", { fein = 0.4 }),
				strich({ 49, 47.6, 0.4, 51.4, 45, 1.1, 51.4, 42, 0.4 }, "kontur", { fein = 0.4 }),
				strich({ 52, 11, 0.4, 53.6, 14, 1.2, 52.6, 17, 0.4 }, "kontur", { fein = 0.4 }),
				strich({ 57.4, 11.6, 0.4, 58.6, 14, 1.1, 57.8, 16.4, 0.4 }, "kontur", { fein = 0.4 }),
				strich({ 22, 4.4, 0.4, 23.4, 7.4, 1.1, 22.4, 10.6, 0.4 }, "kontur", { fein = 0.4 }),
				strich({ 16, 3.2, 0.4, 17.4, 5.8, 1, 16.6, 8.6, 0.4 }, "kontur", { fein = 0.4 }),
				strich({ 10, 2, 0.4, 11.2, 4.2, 0.9, 10.6, 6.6, 0.4 }, "kontur", { fein = 0.4 }),
				{ "nebel", 52, 45, 12, 3.4, f = "glut", d = 0.6 },
				{ "nebel", 58, 16, 9, 3, f = "glut", d = 0.65 },
			} }),
			-- Farbe läuft über den Umriss
			{ "gruppe", kontur = 0.6, weich = 0, st = 2, teile = {
				{ "laeufer", 36, 42.6, 7, 1.3, f = "haupt" },
				{ "laeufer", 86, 44.6, 6, 1.2, f = "neben", st = 3 },
			} },
			-- Schatten aus der Dose und schnelle Schraffur
			{ "nebel", 20, 39, 9, 4, f = "kontur", d = 0.4, st = 3, dreh = 14 },
			{ "nebel", 28, 26, 8, 3.4, f = "kontur", d = 0.45, st = 3 },
			zack({ 8, 7.6, 20, 11.8, 35, 14 }, { 8, 4.4, 20, 8, 35, 10 }, 44, { st = 2 }),
			zack({ 30, 46, 40, 47.4, 50, 47, 60, 44 }, { 31, 41.6, 41, 43.6, 50, 43.4, 60, 40.8 }, 44, { saat = 2, st = 2 }),
			zack({ 15, 23.6, 23, 27, 32, 28 }, { 16, 20.6, 24, 23.4, 32, 24.6 }, 30, { saat = 3 }),
			zack({ 58, 19.6, 64, 21, 69, 24 }, { 58, 15.6, 64, 16.6, 68.6, 19 }, 22, { saat = 4 }),
			zack({ 56, 13, 59, 8, 61.6, 2 }, { 53.6, 11.6, 57, 7, 60.6, 2 }, 18, { saat = 5 }),
			-- Funken
			{ "spritzer", 70, 26, 34, 12, f = "glut", kegel = { -14, 1.5 }, ab = 0.45 },
			{ "gruppe", x = 24, y = 34, mal = 0.6, st = 3, teile = { { "spritzer", 0, 0, 26, 0, f = "kontur", st = 3 } } },
			{ "gruppe", x = 80, y = 14, mal = 0.6, st = 3, teile = { { "spritzer", 0, 0, 26, 0, f = "licht", st = 3 } } },
		},
	})
end

-- ---------- Haimaul ----------
do
	local HAI: Mehr = { x = 5, y = 5, mal = 0.83 }
	local function hai(t: any): any
		for k, v in HAI do t[k] = v end
		table.insert(t, 1, "gruppe")
		return t
	end
	local OBEN = zahnreihe({ 7, 17, 19, 10.6, 34, 8, 48, 8.6, 62, 13, 72, 20.4 }, 8, { 8, 12, 11.6, 10, 7, 3.4 }, 1)
	local OBEN2 = zahnreihe({ 12.6, 21, 22.6, 16.4, 35.5, 14, 48.4, 14.6, 59.4, 18, 69.5, 23.4 }, 8, { 6, 8, 7.6, 6.4, 4.4, 2 }, 1)
	local OBEN3 = zahnreihe({ 18, 24, 26.4, 20.6, 37.4, 18.6, 47.4, 19, 56.6, 21.2, 65, 24 }, 8, { 4, 5, 4.8, 4, 2.8, 1.4 }, 1)
	local UNTEN = zahnreihe({ 11, 38.4, 24.5, 43, 39, 42, 52, 37.4, 64, 31, 72, 26 }, 8, { 8, 11, 10, 8.4, 6, 2.8 }, -1)
	local UNTEN2 = zahnreihe({ 15.4, 34.4, 26.4, 37.4, 39, 36.2, 50, 32.6, 60.4, 28, 69.5, 23.4 }, 8, { 6, 7.4, 6.8, 5.6, 4, 1.8 }, -1)
	local UNTEN3 = zahnreihe({ 20, 31, 29, 33, 39, 32, 48.4, 29.4, 56.6, 26.4, 65, 24 }, 8, { 4, 4.6, 4.2, 3.6, 2.4, 1.2 }, -1)
	-- einzelne Zähne aus einer Reihe (z = Liste von zahnreihe): jeder ein Dolch, der sich nach hinten neigt; umriss = Dicke des schwarzen Rands
	local function dolche(z: { number }, f: string, neigung: number, umriss: number, stufe: number, umrissstufe: number): { any }
		local l: { any } = {}
		for i = 1, #z - 5, 6 do
			local ax, ay, cx, cy = z[i], z[i + 1], z[i + 4], z[i + 5]
			local w = math.sqrt((cx - ax) ^ 2 + (cy - ay) ^ 2)
			local p = { (ax + cx) / 2, (ay + cy) / 2, w * 0.98, z[i + 2] + neigung * w, z[i + 3], 0.5 }
			table.insert(l, klingen({ p }, umriss, "kontur", { fein = 0.7, st = umrissstufe })[1])
			table.insert(l, strich(p, f, { fein = 0.4, st = stufe }))
		end
		return l
	end
	local FAHNEN = {
		{ 74, 2, 9, 91, 0.6, 6.6, 107, -4, 0.8 },
		{ 74, 11, 10, 94, 9.4, 6.6, 110, 7, 0.8 },
		{ 76, 20, 10, 94, 19.6, 6, 109, 19, 0.8 },
		{ 74, 29, 10, 93, 29.6, 5.6, 107, 31.6, 0.8 },
		{ 66, 37, 9, 86, 39, 5.4, 100, 43.4, 0.8 },
	}
	table.insert(B, {
		n = "Haimaul", b = 100, h = 46, farben = "pink", gut = { "eis", "rot", "gift", "violett" },
		teile = {
			{ "nebel", 34, 22, 30, 20, d = 0.45 },
			{ "nebel", 76, 22, 24, 18, f = "neben", d = 0.5, st = 2 },
			{ "schraffur", { 52, 2, 99, 3, 93, 46, 44, 46 }, f = "neben~schatten:50", winkel = -62, abstand = 4.6, dick = 3.6, d = 0.1 },
			-- Schlagschatten: nur die Seite, die man sieht
			hai({ st = 3, teile = {
				{ "vieleck", { 15, 46, 30, 51.6, 50, 51.4, 70, 47.4, 86, 44, 104, 49, 92, 42, 111, 37.6, 96, 31, 113, 25, 60, 30 }, f = "schatten" },
			} }),
			hai({ teile = klingen(FAHNEN, 2.3, "glut", { fein = 0.8, st = 3 }) }),
			-- Leib für die Leuchttafel: Dort gewinnen immer die Striche. Das Vieleck darüber ist für die Wand und für die Doppelgänger beim Aufreißen
			hai({ teile = {
				strich({ 7, 11.4, 8, 16, 7.6, 11, 36, 3.4, 12, 58, 4.4, 16, 72, 11, 26, 83, 17.6, 32 }, D, { fein = 1 }),
				strich({ 9, 41, 5, 24, 45, 5, 44, 44, 5, 62, 38, 8, 74, 30, 11, 82, 26, 11 }, D, { fein = 1 }),
			} }),
			hai({ kontur = 1.3, saum = 0.7, saumf = "glut", nebel = 6, nebeld = 0.45, nebeln = 6, teile = {
				{ "vieleck", { -4, 11.6, 6, 5.4, 20, 0.6, 38, -3, 56, -4.4, 72, -3, 86, 0, 86, 36, 66, 43, 46, 47.4, 26, 48, 11, 44, 5.6, 35.4, 12, 38, 39, 41, 64, 30, 74, 23, 48, 9.6, 19, 11.5, 8, 17, 0, 17.6 }, f = D, spitz = 2.6 },
			} }),
			hai({ teile = klingen(FAHNEN, 1.5, "kontur", { fein = 0.8, st = 2 }) }),
			hai({ teile = klingen(FAHNEN, 0, D, { fein = 0.7, zwei = true }) }),
			hai({ teile = {
				strich({ 74, 0, 8, 77, 10, 11, 76, 24, 11, 67, 37, 9 }, D, { fein = 1 }), -- deckt die Ansätze zu
				-- Kopf
				strich({ -2, 12.6, 3, 14, 6, 6, 36, 2, 7, 58, 3, 9, 80, 7.6, 9, 106, 7.4, 0.8 }, "haupt", { fein = 0.9, zwei = true }),
				strich({ 72, 20.6, 0.8, 84, 19.8, 6, 94, 19.4, 4, 106, 19, 0.8 }, "haupt", { fein = 0.8 }),
				strich({ 70, 30, 0.8, 82, 28.8, 6, 92, 29.2, 4, 104, 31, 0.8 }, "haupt", { fein = 0.8 }),
				strich({ 74, 1, 4, 90, 0.4, 3.6, 104, -3, 0.8 }, "haupt", { fein = 0.8, st = 2 }),
				strich({ 9, 40, 1.6, 25, 45.4, 4, 43, 44.6, 5, 66, 38, 6, 84, 38, 4, 97, 42.4, 0.8 }, "haupt+50", { fein = 0.8 }),
				-- Rachen
				strich({ 20, 27.6, 18, 28, 26.4, 28, 38, 25, 32.6, 52, 23, 26, 64, 22.4, 15, 76, 23.4, 0.6 }, "kontur", { fein = 1, zwei = true }),
				strich({ 9, 17.4, 1, 17, 15.4, 5, 28, 13, 7 }, "kontur", { fein = 0.8 }),
				strich({ 12, 37.6, 1, 20, 38.4, 5, 30, 39.4, 6 }, "kontur", { fein = 0.8 }),
				{ "nebel", 42, 26, 18, 6, f = "neben", d = 0.4 },
				strich({ 18, 24.4, 1, 26.4, 20, 3, 37.4, 17.6, 3.4, 47.4, 18.2, 3, 56.6, 20.6, 2.4, 66, 24, 0.8 }, "neben~kontur:62", { fein = 0.8 }),
				strich({ 20, 31, 1, 29, 33.6, 3, 39, 32.6, 3.4, 48.4, 30, 3, 56.6, 26.8, 2.4, 66, 24, 0.8 }, "neben~kontur:62", { fein = 0.8 }),
				dreiecke(OBEN3, 0, "licht-55"),
				dreiecke(UNTEN3, 0, "licht-55"),
				strich({ 17, 18.8, 1, 24, 15.2, 3.4, 35.5, 13, 4, 48.4, 13.6, 3.6, 57.4, 16.6, 2.8, 65, 20.8, 0.8 }, "neben~kontur:36", { fein = 0.8 }),
				strich({ 19, 36, 1, 27.4, 38.2, 3.4, 39, 37, 4, 50, 33.4, 3.6, 58.4, 29.6, 2.8, 65, 26, 0.8 }, "neben~kontur:36", { fein = 0.8 }),
				{ "gruppe", teile = dolche(OBEN2, "licht-25", 0.1, 0.5, 2, 3) },
				{ "gruppe", teile = dolche(UNTEN2, "licht-25", 0.1, 0.5, 2, 3) },
				{ "gruppe", teile = dolche(OBEN, "licht", 0.14, 0.8, 1, 2) },
				{ "gruppe", teile = dolche(UNTEN, "licht", 0.14, 0.8, 1, 2) },
				-- Sabberfäden
				strich({ 29.9, 23, 1.1, 30.4, 27, 0.5, 31.6, 31.6, 1.2 }, "licht~haupt:28", { fein = 0.5, st = 3 }),
				strich({ 46.6, 18, 1.1, 46.4, 24, 0.5, 47.6, 30, 1.2 }, "licht~haupt:28", { fein = 0.5, st = 3 }),
				-- Zahnfleisch
				strich({ 5, 18, 1, 19, 10.8, 3.8, 34, 8, 4, 48, 8.6, 4, 61, 12.8, 3.8, 71, 18.8, 3.4, 78, 23.4, 0.6 }, "neben", { fein = 0.6 }),
				strich({ 8, 36.4, 1, 16, 41, 3.8, 25, 43.2, 4, 39, 42, 4, 52, 37.4, 4, 63, 31.4, 3.8, 72, 26.8, 3.2, 78, 23.4, 0.6 }, "neben", { fein = 0.6 }),
				-- Auge
				strich({ 50, 7, 0.8, 62, 3.4, 6.6, 77, -3.4, 0.8 }, "kontur", { fein = 0.8 }),
				strich({ 50, 3.4, 0.8, 62, -1.4, 2.6, 74, -4, 0.8 }, "haupt+60", { fein = 0.6, st = 2 }),
				strich({ 55.4, 5.4, 0.5, 63.6, 3.2, 4.2, 71.4, -0.6, 0.5 }, "glut", { fein = 0.5 }), -- für die Leuchttafel
				{ "vieleck", { 54.6, 5.6, 63, 1, 72, -1, 67.6, 3.8, 61, 6 }, f = "glut", st = 2 },
				strich({ 63, 1, 0.4, 63.6, 3.4, 1.3, 62.6, 6, 0.4 }, "kontur", { fein = 0.4 }),
				-- Kiemen
				strich({ 81, 7, 0.5, 78.4, 18, 2.4, 81.4, 32, 0.5 }, "kontur", { fein = 0.5 }),
				strich({ 86, 6, 0.5, 83.6, 17, 2.4, 86.4, 31, 0.5 }, "kontur", { fein = 0.5 }),
				strich({ 91, 6, 0.5, 88.8, 16.4, 2, 91.4, 29, 0.5 }, "kontur", { fein = 0.5, st = 2 }),
				strich({ 82.6, 9, 0.5, 80.2, 18, 1.1, 82.6, 29, 0.5 }, "neben", { fein = 0.5 }),
				strich({ 87.6, 9, 0.5, 85.4, 17, 1.1, 87.6, 28, 0.5 }, "neben", { fein = 0.5 }),
				-- Blechnähte und Nieten
				strich({ 25, -0.6, 0.4, 23, 4, 1, 24.4, 8.6, 0.4 }, "kontur", { fein = 0.4, st = 3 }),
				strich({ 43, -3, 0.4, 41.4, 1.6, 1, 42.4, 6.8, 0.4 }, "kontur", { fein = 0.4, st = 3 }),
				{ "kreis", 27.4, 1.6, 0.6, f = "kontur", st = 3 },
				{ "kreis", 26.4, 5.8, 0.6, f = "kontur", st = 3 },
				{ "kreis", 39.2, -0.4, 0.6, f = "kontur", st = 3 },
				{ "kreis", 38.6, 4, 0.6, f = "kontur", st = 3 },
				strich({ 47, 43, 0.4, 48.4, 45.4, 0.9, 47.4, 47.4, 0.4 }, "kontur", { fein = 0.4, st = 3 }),
				{ "kreis", 44.6, 45.2, 0.6, f = "kontur", st = 3 },
				{ "kreis", 51, 44.6, 0.6, f = "kontur", st = 3 },
				-- Nüster
				strich({ 4, 10.6, 0.5, 8, 8.6, 1.8, 12, 9, 0.5 }, "kontur", { fein = 0.5 }),
				-- Glanz
				strich({ 2, 8.6, 0.4, 14, 3.8, 1.3, 28, 0.2, 0.4 }, "licht", { fein = 0.4, st = 2 }),
				strich({ 21, 9, 0.4, 33, 6.8, 0.9, 46, 7.2, 0.4 }, "licht", { fein = 0.4, st = 3 }),
			} }),
			-- Farbe läuft über den Umriss
			{ "gruppe", kontur = 0.6, weich = 0, teile = {
				{ "laeufer", 36, 42.5, 4.2, 1.3, f = "haupt+50", st = 2 },
				{ "laeufer", 60, 37, 8, 1.2, f = "haupt+50", st = 3 },
				{ "laeufer", 78, 30.4, 12, 1.2, f = "haupt", st = 3 },
			} },
			-- Schatten aus der Dose und schnelle Schraffur
			{ "nebel", 70, 14, 7, 5, f = "kontur", d = 0.4, st = 3 },
			{ "nebel", 28, 45, 12, 2.6, f = "kontur", d = 0.4, st = 3 },
			zack({ 5.6, 19, 13, 14.6, 23, 11 }, { 7, 14.8, 14, 11, 23, 8.4 }, 30, { st = 2 }),
			zack({ 48, 12, 58, 14.6, 68, 20 }, { 49, 8.6, 60, 10.4, 70, 14.4 }, 34, { saat = 2, st = 2 }),
			zack({ 17, 44, 30, 45, 45, 43.6 }, { 17, 40.6, 30, 42, 45, 40.6 }, 38, { saat = 3, st = 2 }),
			zack({ 82, 12.6, 88, 11.8, 94, 11 }, { 82, 8.6, 88, 8.8, 94, 9 }, 20, { saat = 4, st = 2 }),
			zack({ 82, 31, 88, 31, 94, 31 }, { 82, 27.6, 88, 28, 94, 29 }, 20, { saat = 5, st = 2 }),
			{ "rauch", 84, 12, 10, 6, d = 0.35, st = 3 },
			{ "rauch", 30, 41, 9, 3, d = 0.5, st = 3 },
			{ "kratzer", 60, 11, 12, -24, 3, st = 3 },
			{ "spritzer", 20, 26, 26, 9, f = "licht~haupt:28", kegel = { 175, 1.6 } },
			{ "gruppe", x = 80, y = 26, mal = 0.6, st = 3, teile = { { "spritzer", 0, 0, 28, 0, f = "kontur", st = 3 } } },
			{ "gruppe", x = 22, y = 10, mal = 0.6, st = 3, teile = { { "spritzer", 0, 0, 24, 0, f = "licht", st = 3 } } },
		},
	})
end

-- ---------- Skorpion ----------
do
	local SKORPION: Mehr = { x = 8, y = 7.4, mal = 0.84 }
	local function skorpion(t: any): any
		for k, v in SKORPION do t[k] = v end
		table.insert(t, 1, "gruppe")
		return t
	end
	local BEINE_FERN = {
		{ 50, 52, 4, 43, 62, 3.6, 33, 71, 0.8 },
		{ 60, 52, 4, 60, 64, 3.6, 53, 75, 0.8 },
		{ 70, 50, 4, 75, 62, 3.6, 74, 75, 0.8 },
	}
	local BEINE = {
		{ 46, 56, 5, 41, 66, 4.8, 31, 79, 0.8 },
		{ 54, 57, 5, 53, 68, 4.8, 46, 80, 0.8 },
		{ 62, 57, 5, 68, 67, 4.8, 66, 80, 0.8 },
		{ 69, 55, 5, 80, 61, 4.8, 86, 76, 0.8 },
	}
	local DORNEN = {
		{ 83, 43, 6, 91, 47, 3.4, 95, 55, 0.6 },
		{ 91, 33, 6, 98, 35, 3.4, 104, 41, 0.6 },
		{ 91, 20, 6, 98, 18, 3.4, 105, 20, 0.6 },
		{ 83, 9, 6, 89, 3, 3.2, 97, 0, 0.6 },
		{ 68, 4, 6, 72, -3, 3, 79, -7, 0.6 },
	}
	local SCHWANZ = {
		{ 72, 48, 9, 79, 46, 11, 85, 41, 8 },
		{ 83, 43, 9, 89, 37, 11, 91, 30, 8 },
		{ 91, 33, 9, 93, 25, 10.6, 90, 17, 8 },
		{ 91, 20, 8, 87, 12, 10, 80, 7, 7 },
		{ 83, 8, 8, 75, 4, 9.4, 66, 4, 7 },
	}
	local STACHEL = { 70, 3, 4, 60, 2, 13.6, 49, 5, 9, 41.6, 12, 4.8, 38.6, 26, 0.6 }
	local LEIB = {
		{ 77, 33, 0.8, 71, 40, 7, 70, 48, 9, 72, 56, 1 },
		{ 71, 29, 0.8, 63, 38, 8, 62, 48, 10, 64, 58, 1 },
		{ 64, 26, 0.8, 55, 37, 9, 54, 48, 11, 56, 60, 1 },
		{ 57, 24, 0.8, 47, 36, 10, 46, 48, 12, 48, 61, 1 },
	}
	local SCHERE_FERN = {
		{ 38, 44, 5, 31, 36, 6.4, 26, 30, 5 },
		{ 28, 34, 5, 20, 25, 12, 15, 16, 7 },
		{ 21, 20, 5, 22, 12, 5.4, 19, 5, 3.6, 13, 0, 0.6 },
		{ 17, 21, 6, 9, 14, 7, 7, 5, 4, 12, -4, 0.6 },
	}
	local SCHERE = {
		{ 43, 60, 6, 35, 69, 8, 26, 72, 6 },
		{ 29, 73, 6, 16, 71, 16, 6, 61, 9 },
		{ 16, 66, 7, 17, 56, 7, 13, 47, 4.4, 4, 40, 0.6 },
		{ 11, 71, 9, -1, 61, 9.4, -5, 48, 5.4, 0, 34, 0.6 },
	}
	-- Zähne an den Innenseiten der Scheren
	local KLAUE1 = zahnreihe({ 6, 63.5, 2.4, 58, -1, 52, -2.6, 46, -2, 40 }, 5, { 4, 4.4, 3.8, 2.6 }, 1)
	local KLAUE2 = zahnreihe({ 13, 64, 14, 56.6, 12.8, 51, 10.4, 47 }, 4, { 3.6, 4, 3 }, -1)
	local KLAUE3 = zahnreihe({ 15, 17, 12, 12.4, 9.4, 7.6, 8.8, 3 }, 4, { 3, 3.4, 2.4 }, 1)
	local ALLES: { { number } } = {}
	for _, l in { BEINE_FERN, SCHERE_FERN, DORNEN, SCHWANZ, LEIB, BEINE, SCHERE, { STACHEL } } do
		for _, p in l do table.insert(ALLES, p) end
	end
	local SCHATTEN: { { number } } = {}
	for _, l in { SCHWANZ, BEINE, SCHERE, SCHERE_FERN } do
		for _, p in l do table.insert(SCHATTEN, kleiner(p, 1.2, 7, 7.4)) end
	end
	-- Panzerplatten: jede mit eigenem Umriss, dunklem Grund, hellerer Fläche und einem Lichtstrich
	local function panzer(liste: { { number } }, licht: boolean, grundstufe: number?): { any }
		local l: { any } = {}
		for _, p in liste do
			table.insert(l, klingen({ p }, 1.4, "kontur", { fein = 0.9, st = 2, rundum = true })[1])
			table.insert(l, strich(p, D, { fein = 0.8, st = grundstufe }))
			table.insert(l, strich(kleiner(p, 0.56, -0.7, -0.8), "haupt", { fein = 0.6 }))
			if licht then table.insert(l, strich(kleiner(p, 0.13, -1.7, -1.5), "haupt+60", { fein = 0.6, st = 3 })) end
		end
		return l
	end
	table.insert(B, {
		n = "Skorpion", saat = 3, b = 100, h = 80, farben = "violett", gut = { "gift", "rot", "feuer", "eis" },
		teile = {
			{ "nebel", 34, 42, 34, 28, d = 0.45 },
			{ "nebel", 72, 28, 26, 24, f = "neben", d = 0.5, st = 2 },
			{ "schraffur", { 20, 17, 86, 5, 91, 47, 24, 72 }, f = "neben", winkel = -24, abstand = 6, dick = 4.4, d = 0.1 },
			{ "spritzer", 38, 24, 26, 9, f = "glut", kegel = { -160, 1.7 }, ab = 0.3 },
			skorpion({ st = 3, teile = klingen(SCHATTEN, 0, "schatten", { fein = 1.2 }) }),
			skorpion({ teile = klingen(ALLES, 2.3, "glut", { fein = 1, st = 3, rundum = true }) }),
			-- hintere Beine und Schere
			skorpion({ teile = klingen(BEINE_FERN, 1.2, "kontur", { fein = 0.8, st = 2 }) }),
			skorpion({ teile = klingen(BEINE_FERN, 0, "haupt~schatten:80-25", { fein = 0.8, st = 2 }) }),
			skorpion({ teile = { dreiecke(KLAUE3, 0.8, "kontur", { st = 2 }), dreiecke(KLAUE3, 0, "haupt+60", { st = 2 }) } }),
			skorpion({ teile = panzer(SCHERE_FERN, true) }),
			-- Schwanz
			skorpion({ teile = klingen(DORNEN, 1.3, "kontur", { fein = 0.8, st = 2 }) }),
			skorpion({ teile = klingen(DORNEN, 0, "haupt", { fein = 0.7 }) }),
			skorpion({ teile = panzer(SCHWANZ, true) }),
			-- Leib und vordere Beine
			skorpion({ teile = { strich({ 40, 49, 18, 56, 49, 19, 74, 48, 12 }, D, { fein = 1 }) } }),
			skorpion({ teile = panzer(LEIB, true) }),
			skorpion({ teile = panzer(BEINE, false, 2) }),
			-- Kopf für die Leuchttafel: Dort gewinnen immer die Striche. Das Vieleck darüber ist für die Wand und für die Doppelgänger beim Aufreißen
			skorpion({ teile = {
				strich({ 22, 49.4, 2, 31, 41, 9, 40, 35, 8, 48.4, 22.4, 0.6 }, D, { fein = 0.8 }),
				strich({ 23, 51, 2, 32, 51, 13, 44, 50, 17 }, D, { fein = 0.8 }),
			} }),
			skorpion({ kontur = 1.4, weich = 0, teile = {
				{ "vieleck", { 19, 51, 24, 43, 31, 35.6, 39, 31, 49, 21, 47, 34, 45, 41, 48, 50, 43, 61, 34, 60, 27, 57 }, f = D, spitz = 2.6 },
			} }),
			skorpion({ teile = {
				strich({ 22, 48, 0.8, 30, 40, 5, 39, 34, 5, 46.6, 25, 0.8 }, "haupt", { fein = 0.7 }),
				strich({ 24, 54, 0.8, 34, 53, 6, 45, 49, 0.8 }, "haupt", { fein = 0.7 }),
				strich({ 22.6, 49, 0.8, 31, 45, 6, 44, 38, 0.8 }, "kontur", { fein = 0.8 }),
				strich({ 25, 43.6, 0.6, 32, 38, 1.4, 41, 32, 0.6 }, "haupt+60", { fein = 0.6, st = 2 }),
				{ "nebel", 33, 45, 7, 4, f = "glut", d = 0.35, st = 3 },
				strich({ 27, 48, 0.5, 33.6, 45, 4, 40, 40.8, 0.5 }, "glut", { fein = 0.5 }), -- für die Leuchttafel
				{ "vieleck", { 26.4, 48.4, 32, 43.6, 40.4, 40.4, 37, 45, 31, 47.8 }, f = "glut", st = 2 },
				strich({ 33.4, 43, 0.4, 34, 45.4, 1.2, 33, 47.6, 0.4 }, "kontur", { fein = 0.4 }),
			} }),
			-- Giftzähne
			skorpion({ kontur = 0.9, weich = 0, teile = {
				strich({ 27.6, 51.4, 3.6, 24, 53.6, 3.2, 21.4, 59.4, 0.6 }, "licht~haupt:30", { fein = 0.6 }),
				strich({ 34, 55, 4, 29.8, 58, 3.4, 27.6, 65, 0.6 }, "licht~haupt:30", { fein = 0.6 }),
			} }),
			-- Giftstachel
			skorpion({ teile = panzer({ STACHEL }, true) }),
			skorpion({ teile = {
				{ "nebel", 41, 17, 9, 12, f = "glut", d = 0.35, st = 2 },
				strich({ 49.6, 4.6, 3, 42.6, 11, 5, 39.6, 18, 2.8, 38.6, 26, 0.6 }, "glut", { fein = 0.6 }),
				strich({ 46, 6.6, 0.4, 41.6, 11.6, 1.3, 39.2, 18, 0.4 }, "licht", { fein = 0.4, st = 2 }),
				strich({ 50.6, 9.4, 0.4, 47.6, 6, 1, 49.4, 1.6, 0.4 }, "kontur", { fein = 0.4, st = 2 }),
			} }),
			-- Zähne an den Scheren
			skorpion({ teile = {
				dreiecke(KLAUE1, 0.8, "kontur", { st = 2 }),
				dreiecke(KLAUE2, 0.8, "kontur", { st = 2 }),
				dreiecke(KLAUE1, 0, "haupt+60"),
				dreiecke(KLAUE2, 0, "haupt+60", { st = 2 }),
			} }),
			-- vordere Schere
			skorpion({ teile = panzer(SCHERE, true) }),
			-- Gift
			{ "gruppe", kontur = 0.6, weich = 0, st = 2, teile = {
				strich({ 40.5, 29, 0.8, 40.5, 33, 0.9, 40.6, 36.4, 2.2, 40.6, 38.8, 1 }, "glut", { fein = 0.6, st = 2 }),
			} },
			{ "gruppe", kontur = 0.7, weich = 0, st = 2, teile = {
				{ "laeufer", 75, 44.6, 11, 1.3, f = "haupt" },
				{ "laeufer", 26, 66.4, 10, 1.3, f = "haupt", st = 3 },
			} },
			-- Schatten aus der Dose und schnelle Schraffur
			{ "nebel", 62, 51, 13, 4, f = "kontur", d = 0.35, st = 3 },
			{ "nebel", 12, 66, 8, 5, f = "kontur", d = 0.4, st = 3, dreh = 40 },
			zack({ 57, 16, 66, 14.6, 72, 18, 77, 25, 79, 33 }, { 57, 12, 66, 10.6, 75, 14.6, 81, 23, 83, 32 }, 62, { st = 2 }),
			zack({ 5.6, 59, 10, 67, 18, 72.6, 29, 73.6 }, { 9, 56, 13, 63, 20, 68, 29, 69.4 }, 46, { saat = 2, st = 2 }),
			zack({ 12, 11, 14, 20, 20, 27 }, { 15.4, 10, 18, 18, 23.4, 24 }, 30, { saat = 3, st = 2 }),
			zack({ 34, 48.6, 40, 47, 46.4, 44 }, { 35, 53, 41, 53.4, 46.4, 52 }, 24, { saat = 4, st = 2 }),
			zack({ 35.6, 67.6, 42, 64, 48, 58.6 }, { 33.6, 63.6, 40, 60, 46, 55 }, 28, { saat = 5, st = 2 }),
			{ "rauch", 84, 34, 9, 12, d = 0.35, st = 3 },
			{ "rauch", 24, 66, 10, 6, d = 0.45, st = 3 },
			{ "kratzer", 58, 44, 16, -34, 3, st = 3 },
			{ "gruppe", x = 60, y = 60, mal = 0.6, st = 3, teile = { { "spritzer", 0, 0, 30, 0, f = "kontur", st = 3 } } },
			{ "gruppe", x = 58, y = 12, mal = 0.6, st = 3, teile = { { "spritzer", 0, 0, 26, 0, f = "licht", st = 3 } } },
		},
	})
end

-- ---------- Rabe ----------
do
	local RABE: Mehr = { x = 11.4, y = 9, mal = 0.82 }
	local function rabe(t: any): any
		for k, v in RABE do t[k] = v end
		table.insert(t, 1, "gruppe")
		return t
	end
	local STAHL, KLINGE = "licht~kontur:52", "licht-14" -- Schnabel und Krallen: dunkler und heller Stahl
	-- eine Klingenfeder vom Ansatz (ax, ay) zur Spitze (bx, by); bogen = Schwung zur Seite
	local function feder(ax: number, ay: number, bx: number, by: number, dick: number, bogen: number): { number }
		local dx, dy = bx - ax, by - ay
		return { ax, ay, dick * 0.7, ax + dx * 0.36 - dy * bogen, ay + dy * 0.36 + dx * bogen, dick, ax + dx * 0.73 - dy * bogen * 0.9, ay + dy * 0.73 + dx * bogen * 0.9, dick * 0.72, bx, by, 0.6 }
	end
	local FERN = {
		feder(37, 17, 41, -4, 6, -0.1),
		feder(36, 17, 29, -5, 6.4, -0.1),
		feder(35, 18, 16, -3, 6.6, -0.1),
		feder(34, 20, 5, 3, 6.6, -0.1),
		feder(34, 23, -3, 11, 6.4, -0.1),
		feder(35, 27, 0, 21, 6, -0.1),
	}
	local NAH = {
		feder(56, 14, 62, -4, 6.4, 0.1),
		feder(57, 15, 75, -5, 7, 0.1),
		feder(58, 17, 88, -3, 7.6, 0.1),
		feder(59, 20, 98, 3, 8, 0.1),
		feder(60, 24, 103, 12, 8, 0.1),
		feder(60, 29, 101, 23, 7.8, 0.1),
		feder(60, 34, 93, 33, 7.4, 0.1),
		feder(59, 39, 82, 42, 6.8, 0.1),
	}
	local DECK = {
		feder(56, 14, 67, 5, 5.6, 0.12),
		feder(57, 18, 76, 8, 6, 0.12),
		feder(58, 23, 81, 15.4, 6.4, 0.12),
		feder(58.6, 29, 82, 24.6, 6.4, 0.12),
		feder(58, 35, 78, 34, 6.2, 0.12),
	}
	local SCHWANZ = {
		feder(72, 55, 103, 57, 6.6, 0.06),
		feder(72, 57, 102, 67, 6.6, 0.06),
		feder(70, 58, 95, 75, 6.4, 0.06),
		feder(68, 59, 84, 79, 6, 0.06),
	}
	local MAEHNE = { -- Halsfedern: rundum nach hinten gesträubt, von unten nach oben
		{ 23, 43, 6, 26, 53, 5, 22, 64, 0.6 },
		{ 28, 44, 6.4, 34, 55, 5.4, 32, 67, 0.6 },
		{ 33, 43, 6.6, 42, 53, 6, 43, 66, 0.6 },
		{ 35, 40, 7, 46, 47, 6.4, 53, 58, 0.6 },
		{ 34, 36, 7, 46, 38, 6, 56, 43, 0.6 },
		{ 31, 31, 6.6, 43, 29, 5.6, 54, 25, 0.6 },
		{ 25, 27, 6, 36, 21, 5, 44, 11, 0.6 },
	}
	local KRALLEN = {
		{ 53, 69, 4, 60, 70, 3.4, 65, 77, 0.6 },
		{ 51, 68, 4.4, 41, 67, 4, 32, 72, 0.6 },
		{ 51, 69, 4.4, 44, 72.6, 4, 39, 80, 0.6 },
		{ 53, 69, 4.4, 52, 74.4, 3.8, 50, 80, 0.6 },
	}
	local DORNEN = { -- Stahldorn an der Vorderkante des Flügels
		{ 60.6, 24, 6, 56, 14, 5.6, 49, 7, 3.4, 45, -5, 0.6 },
	}
	local UNTEN, OBEN = { 22, 41, 5, 13, 46.6, 6.6, 3, 51.6, 4.6, -6, 57.6, 0.7 }, { 22, 33, 8.4, 9, 31.4, 9.2, -2.4, 34.2, 6.6, -11, 41.4, 0.7 } -- Schnabel
	local BRAUE = { 10, 29, 0.8, 19, 26.4, 3.6, 29, 21.4, 3.2, 38, 13, 0.6 }
	local LOSE = { { 17, 62, 0.6, 9, 64.6, 4.4, 1, 74, 0.6 }, { 87, 49, 0.6, 94, 45.6, 4, 103.4, 46, 0.6 } } -- ausgerissene Federn
	local RAND: { { number } } = { UNTEN, OBEN }
	for _, l in { FERN, NAH, SCHWANZ, KRALLEN, DORNEN, LOSE } do
		for _, q in l do table.insert(RAND, q) end
	end
	local SCHATTEN: { { number } } = {}
	for _, q in SCHWANZ do table.insert(SCHATTEN, kleiner(q, 1.1, 5.6, 6.4)) end
	-- je Feder: Umriss, dunkler Grund, Farbe, Schneide; stufe = { Grund, Farbe }
	local function klinge(liste: { { number } }, grund: string?, f: string, kante: string?, stufe: { number }, umriss: number?): { any }
		local l: { any } = {}
		for _, p in liste do
			table.insert(l, klingen({ p }, 1.3, "kontur", { fein = 0.9, st = umriss or 2 })[1])
			if grund then table.insert(l, strich(p, grund, { fein = 0.8, st = stufe[1], zwei = p[6] > 9 })) end
			table.insert(l, strich(if grund then kleiner(p, 0.5, -0.8, -0.8) else kleiner(p, 0.9, -0.2, -0.2), f, { fein = 0.6, st = stufe[2] }))
			if kante then table.insert(l, strich(kleiner(p, 0.14, -1.9, -2), kante, { fein = 0.5, st = 3 })) end
		end
		return l
	end
	table.insert(B, {
		n = "Rabe", b = 100, h = 78, farben = "violett", gut = { "eis", "rot", "schwarz", "weiss", "pink" },
		teile = {
			{ "nebel", 34, 36, 34, 28, d = 0.45 },
			{ "nebel", 72, 26, 26, 24, f = "neben", d = 0.5, st = 2 },
			{ "schraffur", { 10, 14, 90, 4, 96, 52, 16, 70 }, f = "neben", winkel = -40, abstand = 6, dick = 4.4, d = 0.1 },
			rabe({ st = 3, teile = klingen(SCHATTEN, 0, "schatten", { fein = 1.2 }) }),
			rabe({ teile = klingen(RAND, 2.2, "glut", { fein = 1, st = 3 }) }),
			rabe({ teile = klinge(LOSE, nil, "haupt", nil, { 3, 3 }, 3) }),
			-- hinterer Flügel
			-- Farbe läuft unter dem Vogel hervor
			{ "gruppe", kontur = 0.6, weich = 0, st = 2, teile = {
				{ "laeufer", 69, 60, 14, 1.4, f = "haupt+30" },
				{ "laeufer", 34, 58, 12, 1.1, f = "haupt+30", st = 3 },
			} },
			{ "spritzer", 18, 48, 30, 8, f = "haupt+45", kegel = { 158, 1.7 }, ab = 0.35 },
			rabe({ teile = klinge(FERN, D .. "-50", "haupt-60", nil, { 2, 3 }) }),
			rabe({ teile = klinge({ { 47, 46, 9, 44, 34, 8.6, 40.6, 22, 7, 41, 3, 0.6 } }, D .. "-50", "haupt-60", nil, { 2, 3 }) }),
			-- unter den Federn versteckt: daraus macht die Leuchttafel die roten und blauen Doppelgänger, wenn das Bild aufreißt (Striche nimmt sie dafür nicht)
			rabe({ teile = {
				{ "vieleck", { -8, 38.6, 22, 30, 40, 30, 30, 47, 20, 34 }, f = D },
				{ "vieleck", { 57, 10, 80, 3, 62, 24 }, f = D },
				{ "vieleck", { 60, 22, 92, 13, 60, 40 }, f = D },
				{ "vieleck", { 46, 41, 95, 61.6, 61, 60 }, f = D },
			} }),
			rabe({ teile = klinge(SCHWANZ, D, "haupt", "haupt+60", { 2, 1 }) }),
			-- Leib, Fang
			rabe({ teile = klinge({ { 26, 36, 12, 38, 42, 17, 51, 49, 18, 64, 54.6, 13, 88, 61, 0.6 } }, D, D, nil, { 1, 3 }) }),
			rabe({ teile = {
				strich({ 42, 50, 2, 53, 57, 5, 70, 61, 0.6 }, "haupt", { fein = 0.7 }),
				strich({ 46, 44, 2, 60, 51, 6, 82, 59, 0.6 }, "haupt", { fein = 0.7 }),
			} }),
			rabe({ teile = klinge({ { 65, 42, 8, 67, 53, 10.4, 61, 63, 7.4, 51, 70, 0.6 } }, D, "haupt", "haupt+60", { 1, 1 }) }),
			rabe({ teile = klinge(KRALLEN, STAHL, KLINGE, nil, { 1, 2 }) }),
			-- vorderer Flügel
			rabe({ teile = klinge(NAH, D, "haupt", "haupt+60", { 2, 1 }) }),
			rabe({ teile = klinge(DECK, D, "haupt+20", "haupt+75", { 2, 2 }) }),
			rabe({ teile = klinge(DORNEN, STAHL, KLINGE, nil, { 1, 2 }) }),
			rabe({ teile = klinge({ { 43, 57, 0.6, 55, 46, 8.6, 62, 34, 8.6, 61.6, 21, 7.4, 55, 6, 0.6 } }, D, "haupt", "haupt+60", { 1, 1 }) }),
			rabe({ teile = { { "kurve", { 60.6, 13, 59, 20, 64, 22, 60.6, 29, 65.6, 31.6, 60.6, 38, 63.6, 41.6, 56, 46, 57, 50.4 }, 0.8, f = "kontur", eckig = true, rund = false, st = 3 } } }),
			-- Halsfedern, Rachen, Schnabel
			rabe({ teile = klingen(MAEHNE, 2.3, "glut", { fein = 1, st = 2 }) }),
			rabe({ teile = klinge(MAEHNE, D, "haupt", "haupt+60", { 1, 1 }) }),
			rabe({ teile = { strich({ 27, 38, 11, 14, 40.4, 10, 2, 43.6, 2 }, "kontur", { fein = 0.8 }) } }),
			rabe({ teile = klinge({ UNTEN }, "licht~kontur:64", "licht~kontur:40", nil, { 1, 2 }) }),
			rabe({ kontur = 0.8, weich = 0, teile = { strich({ 23, 39, 2.4, 12, 41.4, 3.4, 1, 46.6, 0.7 }, "neben", { fein = 0.6 }) } }),
			rabe({ teile = klinge({ OBEN }, "licht~kontur:58", "licht~kontur:20", "licht", { 1, 1 }) }),
			-- Kopf: läuft hinten in eine Klinge aus, vorn liegen Borsten über dem Schnabel
			rabe({ teile = klinge({ { 18, 32.4, 3, 23, 32, 11.4, 30, 35.4, 14, 37, 41, 8, 44, 49, 0.6 }, { 25, 27.6, 6, 14, 27, 5, 2, 30.6, 0.6 } }, D, "haupt", "haupt+60", { 1, 1 }) }),
			rabe({ teile = {
				strich({ 22, 38, 1, 29, 41, 4, 38, 47, 0.6 }, "haupt", { fein = 0.6 }),
				-- Auge
				strich({ 11, 34.6, 0.8, 21.6, 30.6, 9, 38, 22, 0.8 }, "kontur", { fein = 0.8 }),
				{ "nebel", 23, 31, 7, 5, f = "glut", d = 0.4, st = 3 },
				strich({ 15.4, 33.6, 0.5, 23, 31.2, 5, 31, 25.6, 0.5 }, "glut", { fein = 0.5 }), -- für die Leuchttafel
				{ "vieleck", { 14.6, 34, 20.4, 28.8, 31.6, 25, 28, 31.6, 21, 35 }, f = "glut", st = 2 },
				strich({ 21.8, 28.2, 0.4, 22.8, 31.2, 1.4, 21.6, 34.6, 0.4 }, "kontur", { fein = 0.4 }),
			} }),
			rabe({ teile = klinge({ BRAUE }, D, "haupt+20", "haupt+75", { 1, 1 }) }),
			-- Schatten aus der Dose und schnelle Schraffur
			{ "nebel", 44, 53, 11, 5, f = "kontur", d = 0.35, st = 3, dreh = 28 },
			{ "nebel", 66, 28, 5, 14, f = "kontur", d = 0.4, st = 3 },
			zack({ 61, 17, 66, 25, 67.6, 34, 66, 43, 60, 53 }, { 57.4, 18, 62, 26, 63.6, 34, 62, 42, 56, 51 }, 56),
			zack({ 33, 36, 40, 42, 47, 50 }, { 30, 40, 37, 46, 44, 53 }, 30, { saat = 2 }),
			zack({ 72, 51, 80, 53, 89, 54.6 }, { 72, 56, 80, 58, 89, 57.6 }, 30, { saat = 3 }),
			zack({ 12, 38.6, 19, 36.6, 27, 37 }, { 12, 41, 19, 40, 27, 41 }, 24, { saat = 4 }),
			-- Hier war die Dose leer: die Mauer scheint durch
			{ "rauch", 83, 40, 11, 6, d = 0.5 },
			{ "kratzer", 60, 30, 13, -38, 1 },
			{ "gruppe", x = 74, y = 44, mal = 0.6, st = 3, teile = { { "spritzer", 0, 0, 30, 0, f = "kontur", st = 3 } } },
			{ "gruppe", x = 60, y = 14, mal = 0.6, st = 3, teile = { { "spritzer", 0, 0, 28, 0, f = "licht", st = 3 } } },
		},
	})
end

return B
