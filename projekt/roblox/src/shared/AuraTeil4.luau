--!strict
-- Auren, Bauanleitungen Teil 4 von 4: Schwarzes Loch, Regenbogen-Prisma, Donnergott, Kaiserglanz, Rosenregen, Rubinsplitter, Roter Blitz, Vulkan, Blutmond, Dämonenschwingen.
-- BODEN[Name](w) zeichnet den Kreis am Boden und gibt puls(k) zurück (kurz aufleuchten); BAU[Name](w) baut alles um den Körper.
local Werk = require(script.Parent.AuraWerk)
type Stift = Werk.Stift
type Bauer = Werk.Bauer
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local NEON = Enum.Material.Neon
local sin, cos, floor, max, min, clamp, abs, PI, ZWEI = math.sin, math.cos, math.floor, math.max, math.min, math.clamp, math.abs, math.pi, math.pi * 2
local WEISS, SCHWARZ = C(255, 255, 255), C(0, 0, 0)
local zuf, weich, kreis, misch, schein, fleck, nebel, welle = Werk.zuf, Werk.weich, Werk.kreis, Werk.misch, Werk.schein, Werk.fleck, Werk.nebel, Werk.welle
local glimmen, flammen, glitzern, kristall, saeulen, zacken, blitz, nachglut = Werk.glimmen, Werk.flammen, Werk.glitzern, Werk.kristall, Werk.saeulen, Werk.zacken, Werk.blitz, Werk.nachglut
local ort, grund, lichtreif, flechtwerk, bluetenkranz, perlen, striche, sternzug = Werk.ort, Werk.grund, Werk.lichtreif, Werk.flechtwerk, Werk.bluetenkranz, Werk.perlen, Werk.striche, Werk.sternzug
local vieleck, zahnkranz, zacke, steinchen, funkelstern, zackenblitz, entladung, figur = Werk.vieleck, Werk.zahnkranz, Werk.zacke, Werk.steinchen, Werk.funkelstern, Werk.zackenblitz, Werk.entladung, Werk.figur
local HOEHE, lagen = Werk.HOEHE, Werk.lagen

local BAU: { [string]: (Bauer) -> () } = {}
local BODEN: { [string]: (Bauer) -> (number) -> () } = {}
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

-- ---------- Ablauf in Runden (Schwarzes Loch, Prisma, Donnergott, Kaiserglanz und die roten): Ruhe, Ankündigung, Höhepunkt, Ausklang ----------
local A4 = {}
-- Wert zur Zeit s auf einer Bahn aus Stützpunkten { Zeit, Wert, Art }: ohne Art weich, 1 = wird immer schneller, 2 = prescht los und läuft aus, 3 = schießt über und federt zurück, 4 = gleichmäßig
function A4.spur(l: { { number } }, s: number): number
	local vor = l[1]
	if s <= vor[1] then return vor[2] end
	for i = 2, #l do
		local p = l[i]
		if s < p[1] then
			local k, art = (s - vor[1]) / (p[1] - vor[1]), p[3]
			if not art then
				k = k * k * (3 - 2 * k)
			elseif art == 1 then
				k = k * k * k
			elseif art == 2 then
				k = 1 - (1 - k) * (1 - k) * (1 - k)
			elseif art == 3 then
				k = 1 + (k - 1) * (k - 1) * (2.7 * (k - 1) + 1.7)
			end
			return vor[2] + (p[2] - vor[2]) * k
		end
		vor = p
	end
	return vor[2]
end
-- wie spur, aber jede Runde zählt weiter: für Drehungen, die schneller und langsamer werden
function A4.weiter(l: { { number } }, t: number, lang: number): number
	return floor(t / lang) * l[#l][2] + A4.spur(l, t % lang)
end
-- Nachglühen 1 → 0 nach einem Ereignis zur Zeit „zeit“ der Runde, auch über das Ende der Runde hinweg
function A4.nach(s: number, zeit: number, lang: number, dauer: number): number
	local u = (s - zeit) % lang / dauer
	return if u < 1 then (1 - u) * (1 - u) else 0
end
-- Ist zwischen vor und t das Ereignis zur Zeit „zeit“ der Runde gewesen? Springt die Uhr (Pause, erstes Bild), wird nichts nachgeholt
function A4.faellig(vor: number, t: number, lang: number, zeit: number): boolean
	return t > vor and t - vor < 0.5 and floor((t - zeit) / lang) > floor((vor - zeit) / lang)
end
-- Helligkeit einer Zeichnung, die nur kurz aufblitzt: Was dunkler ist als 0,5, wirkt schwarz statt schwach und bleibt darum ganz aus
function A4.kurz(k: number): number return if k < 0.5 then 0 else k end
-- Welches Ereignis der Liste war zuletzt, und vor wie vielen Sekunden? (0, 9 = noch keines in dieser Runde)
function A4.letzt(l: { number }, s: number): (number, number)
	local nr, seit = 0, 9
	for i, z in l do
		if s >= z then nr, seit = i, s - z end
	end
	return nr, seit
end

-- eine große Rose von oben: fünf Kränze (von … bis, 1 = außen), jedes Blatt innen dunkel und am Rand hell
local function rosenbluete(st: Stift, g: number, von: number, bis: number)
	for lage, l in { { 9, 0.62, 0.35, C(74, 0, 18), C(170, 10, 40) }, { 8, 0.47, 0.32, C(96, 0, 24), C(196, 18, 50) }, { 6, 0.33, 0.28, C(118, 2, 28), C(222, 30, 62) }, { 5, 0.2, 0.22, C(140, 4, 32), C(244, 52, 82) }, { 3, 0.09, 0.16, C(150, 6, 34), C(255, 92, 116) } } :: { { any } } do
		if lage < von or lage > bis or st.grob and lage % 2 == 0 then continue end
		for i = 0, l[1] - 1 do
			local x, y = ort(lage * 0.55 + i / l[1] * ZWEI, l[2] * g)
			st.scheibe(l[3] * g, { l[4], l[4], misch(l[4], l[5], 0.55), l[5] }, { 0, 0, 0, 0 }, x, y, if st.grob then nil else C(255, 138, 156))
		end
	end
	if bis < 5 then return end
	local kern: { { number } } = {}
	for i = 0, 26 do
		local a = i * 0.52
		local x, y = ort(a, 0.012 + 0.0047 * i * g)
		table.insert(kern, { x, y })
	end
	st.weg(kern, 0.014, C(104, 0, 24))
end
-- Runde des Rosenregens (9 s): Blätter liegen am Boden, Wind hebt sie auf und wirbelt sie immer schneller um dich, die Rosen rücken zusammen – dann blüht alles auf
local ROSEN, ERBLUEHT = 9, 5.6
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
	-- die große Blüte in zwei Lagen: Sie drehen sich zur Knospe ein und springen gegeneinander auf
	local aussen = w.siegel({ breit = 4.7, f = rot, h = 1.2, fein = 72, rang = 1, malen = function(st: Stift) rosenbluete(st, 1, 1, 2) end })
	local innen = w.siegel({ breit = 4.7, f = rot, h = 1.25, fein = 72, rang = 1, malen = function(st: Stift) rosenbluete(st, 1, 3, 5) end })
	local setzen: { (number, number) -> () } = {}
	local licht = w.siegel({ breit = 7.8, f = rot, h = 1.6, fein = 50, rang = 2, malen = function(st: Stift)
		setzen[1] = st.lichtwelle(0.96, C(255, 150, 168), 0.6)
		setzen[2], setzen[3] = st.laufring(0.02, C(255, 226, 230)), st.laufring(0.01, hell)
		if not st.grob then
			for i = 0, 1 do st.bogen(0.955, 0.02, WEISS, rot, 0.3, i * 180) end
		end
	end })
	for i, k in { kelch or false, aussen or false, innen or false, licht or false } :: { any } do
		if k then w.stapel(k, i) end
	end
	local puls = lagen(w, {}, 7.8, rot)
	local AUSSEN = { { 0, 0 }, { 2.6, 0.2 }, { 5.6, 1.5, 1 }, { 6.5, 0.7, 3 }, { 9, 0.8 } }
	local LICHT = { { 0, 0.95 }, { 3, 0.9 }, { 5.5, 0.66 }, { 5.8, 1.6, 2 }, { 9, 0.95 } }
	w.immer(function(t)
		local s = t % ROSEN
		local hoch, blueht = A4.spur(LICHT, s), A4.nach(s, ERBLUEHT, ROSEN, 1.6)
		local dreh = A4.weiter(AUSSEN, t, ROSEN)
		w.leg(kelch, CF(0, HOEHE, 0) * W(0, t * 0.1 + dreh * 0.5, 0))
		w.hell(kelch, hoch + 0.05 * sin(t * 2.1))
		w.leg(aussen, CF(0, HOEHE + 0.035, 0) * W(0, t * -0.1 - dreh, 0))
		w.hell(aussen, hoch + 0.05 * sin(t * 2.1 + 1))
		w.leg(innen, CF(0, HOEHE + 0.06 + 0.1 * blueht, 0) * W(0, t * -0.1 + dreh * 1.6, 0))
		w.hell(innen, 0.95 + 0.1 * sin(t * 2.1 + 2) + 0.8 * blueht)
		w.leg(licht, CF(0, HOEHE + 0.09, 0) * W(0, t * 0.7 + dreh * 2, 0))
		w.hell(licht, 0.95 + 0.5 * blueht)
		for i, setz in setzen do
			local u = (s - ERBLUEHT - (if i == 3 then 0.18 else 0)) / 1
			setz(0.1 + 0.85 * (1 - (1 - clamp(u, 0, 1)) ^ 2), if u <= 0 or u >= 1 then 1 else 0.1 + 0.9 * u * u)
		end
	end)
	return puls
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
-- Runde der Rubinsplitter (7 s): Der Schild zieht sich zitternd zusammen, birst, die Splitter fliegen im Bogen hinaus und bohren sich ringsum in den Boden; dann reißen sie sich los
local RUBIN, BIRST = 7, 3.6
local function rubinflug(i: number): (number, number, number) -- Abflug, Einschlag und Losreißen des Splitters i
	local ab = BIRST + 0.018 * (i * 5 % 12)
	return ab, ab + 0.95 + 0.3 * zuf(i, 31), 5.55 + 0.05 * (i * 7 % 12)
end
BODEN["Rubinsplitter"] = function(w: Bauer): (number) -> ()
	local rot, rosa = w.f[1], w.f[2]
	local tief, mitte, licht = C(66, 0, 16), C(204, 4, 38), C(255, 96, 122)
	local function ton(a: number, nr: number): Color3
		local l = clamp(0.5 + 0.34 * cos(a - 2.2) + (if nr % 2 == 0 then 0.16 else -0.16) + 0.24 * (zuf(nr, 3) - 0.5), 0, 1)
		return if l < 0.55 then misch(tief, mitte, l / 0.55) else misch(mitte, licht, (l - 0.55) / 0.45)
	end
	-- Rand und Mitte des Steins sind zwei Teile: Beim Bersten springt die Mitte um eine Kante weiter, durch die Fugen dringt Glut
	local stein = w.siegel({ breit = 7.2, f = rot, h = 1.2, fein = 60, rang = 1, malen = function(st: Stift)
		st.punkt(0, 0, 0.6, C(255, 150, 150))
		schliff(st, ton, function(nr) return nr % 6 > 2 or nr % 6 == 0 end)
		local zack: { { number } } = {}
		for i = 0, 15 do
			local a = i / 16 * ZWEI
			local x, y = ort(a, if i % 2 == 0 then 0.58 else 0.93)
			table.insert(zack, { x, y })
		end
		st.weg(zack, 0.008, rosa, true)
		vieleck(st, 16, 0.93, 0.012, C(255, 190, 200), 0)
		for i = 0, 7 do
			local x0, y0 = ort(i * PI / 4, 0.58)
			local x1, y1 = ort(i * PI / 4, 0.93)
			st.linie(x0, y0, x1, y1, 0.006, rosa, 0.25)
		end
		lichtreif(st, 0.972, 0.006, rot, rosa)
	end })
	local kernstein = w.siegel({ breit = 7.2, f = rot, h = 1.25, fein = 60, rang = 1, malen = function(st: Stift)
		schliff(st, ton, function(nr) return nr % 6 == 1 or nr % 6 == 2 end)
		local stern: { { number } } = {}
		for i = 0, 15 do
			local x, y = ort(i / 16 * ZWEI, if i % 2 == 0 then 0.58 else 0.36)
			table.insert(stern, { x, y })
		end
		st.weg(stern, 0.009, rosa, true)
		vieleck(st, 8, 0.36, 0.007, rosa, PI / 8)
	end })
	-- Funkeln: drei Gruppen von Flächen blitzen abwechselnd auf
	local blitze = {}
	for g = 0, 2 do
		blitze[g + 1] = w.siegel({ breit = 7.2, f = rosa, h = 1.6, fein = 50, rang = 2 + g // 2, malen = function(st: Stift)
			schliff(st, function() return C(255, 176, 190) end, function(nr) return floor(zuf(nr, 11) * 7) == g end, 0.2)
		end })
	end
	local setzen: { (number, number) -> () } = {}
	local wellen = w.siegel({ breit = 7.2, f = rot, h = 1.7, fein = 46, rang = 2, malen = function(st: Stift)
		setzen[1] = st.lichtwelle(0.93, C(255, 190, 200), 0.45)
		setzen[2], setzen[3] = st.laufring(0.022, WEISS), st.laufring(0.012, rosa)
	end })
	w.stapel(stein, 1)
	w.stapel(kernstein, 2)
	for g, k in blitze do w.stapel(k, 2 + g) end
	w.stapel(wellen, 6)
	local puls = lagen(w, {}, 7.2, rot)
	local RASTET = { { 0, 0 }, { 2.6, 0 }, { 3.6, -0.16 }, { 4.35, PI / 4, 3 }, { 7, PI / 4 } }
	local LICHT = { { 0, 0.95 }, { 1.8, 0.95 }, { 3.5, 0.68 }, { 3.7, 1.7, 2 }, { 7, 0.95 } }
	w.immer(function(t)
		local s = t % RUBIN
		local dreh, licht, spannt = t * 0.12, A4.spur(LICHT, s), if s < BIRST then weich((s - 1.6) / 1.9) else 0
		local birst, prallt = A4.nach(s, BIRST, RUBIN, 1), A4.nach(s, 4.72, RUBIN, 0.8)
		local bebt = 0.02 * spannt * spannt * sin(t * 49)
		w.leg(stein, CF(0, HOEHE, 0) * W(0, dreh, 0))
		w.hell(stein, licht + 0.25 * prallt)
		w.leg(kernstein, CF(0, HOEHE + 0.03, 0) * W(0, dreh + A4.weiter(RASTET, t, RUBIN) + bebt, 0))
		w.hell(kernstein, licht + 0.5 * spannt + 0.25 * prallt)
		for g, k in blitze do
			-- in Ruhe ein seltenes Funkeln, vor dem Bersten jagt es immer schneller durch den Stein
			local jagt = max(0, sin(t * 4 + spannt * spannt * 22 + g * 2.1)) ^ 4 * spannt
			local h = A4.kurz(max(0.9 * max(0, sin(t * 1.4 + g * 2.1)) ^ 14, jagt, 1.5 * birst, 1.1 * prallt * (g % 2)))
			if h > 0 then w.leg(k, CF(0, HOEHE + 0.03 + 0.02 * g, 0) * W(0, dreh, 0)) end
			w.hell(k, h)
		end
		w.leg(wellen, CF(0, HOEHE + 0.1, 0))
		for i, setz in setzen do
			local u = if i == 3 then (s - 4.72) / 0.7 else (s - BIRST) / 0.75
			local weit = 1 - (1 - clamp(u, 0, 1)) ^ 2
			setz(if i == 3 then 0.92 - 0.6 * weit else 0.08 + 0.88 * weit, if u <= 0 or u >= 1 then 1 else 0.08 + 0.92 * u * u) -- der Aufprall ringsum läuft zurück zur Mitte
		end
	end)
	return puls
end

-- Runde des Roten Blitzes (7 s): Die drei Kugelblitze kreisen, werden schneller, steigen auf und verschmelzen über dem Kopf; dann schlägt es ein, sie stürzen herab und prallen vom Boden ab
local KUGELN, ENTLADEN = 7, 4.7
local SCHLAEGE = { 1, 2.3, 4.7, 4.84, 5.02 } -- Einschläge: zwei kleine, dann der große mit zwei Nachschlägen
local KNISTERN = { 0.3, 0.75, 1.5, 1.95, 2.7, 3.1, 3.4, 3.65, 3.85, 4.02, 4.16, 4.28, 4.4, 4.52, 5.9, 6.5 }
BODEN["Roter Blitz"] = function(w: Bauer): (number) -> ()
	local rot, hell = w.f[1], w.f[2]
	local SATT = C(255, 6, 28)
	local setzen: { (number, number) -> () } = {}
	local rad = w.siegel({ breit = 7.4, f = rot, h = 1.4, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(34, 0, 10), rot, 0.74)
		lichtreif(st, 0.955, 0.01, rot, hell)
		lichtreif(st, 0.74, 0.006, rot, hell)
		striche(st, 60, 0.915, 0.94, 0.007, hell, 5, 0.885)
		for i = 0, 11 do zackenblitz(st, i / 12 * ZWEI, 0.825, if i % 2 == 0 then 0.075 else 0.05, C(255, 214, 210), SATT) end
		zahnkranz(st, 24, 0.69, 0.715, 0.006, rot)
		setzen[1] = st.lichtwelle(0.95, C(255, 120, 130), 0.5)
		setzen[2], setzen[3] = st.laufring(0.022, WEISS), st.laufring(0.014, hell)
	end })
	local stern = w.siegel({ breit = 5.2, f = rot, h = 1.3, fein = 64, rang = 2, malen = function(st: Stift)
		sternzug(st, 12, 5, 0.96, 0.03, C(170, 0, 28))
		sternzug(st, 12, 5, 0.96, 0.011, C(255, 150, 150))
		perlen(st, 12, 0.96, 0.026, rot, WEISS)
	end })
	-- drei Blitzfiguren im Boden: Sie zucken bei jedem Knistern reihum auf, beim großen Einschlag alle zugleich
	local figuren = {}
	for z = 1, 3 do
		figuren[z] = w.siegel({ breit = 7, f = rot, h = 1.8, fein = 60, rang = if z == 1 then 2 else 3, malen = function(st: Stift)
			entladung(st, 7, z * 17, 0.1, 0.93, 0.013, C(255, 226, 222), SATT)
		end })
	end
	w.stapel(rad, 1)
	w.stapel(stern, 2)
	for z, k in figuren do w.stapel(k, 2 + z) end
	local puls = lagen(w, {}, 7.4, rot)
	-- das Rad rastet wie ein Uhrwerk weiter, immer hastiger
	local RAST = { 0.4, 1.2, 1.9, 2.5, 3, 3.4, 3.7, 3.95, 4.15, 4.32, 4.46, 4.58, 5.4, 6.2 }
	local SAUGT = { { 0, 0 }, { 2.8, -1.2 }, { 4.7, -8, 1 }, { 5.6, -10.4, 2 }, { 7, -11 } }
	local LICHT = { { 0, 0.92 }, { 2.8, 0.88 }, { 4.6, 0.66 }, { 4.75, 1.8, 2 }, { 6.2, 0.92 }, { 7, 0.92 } }
	w.immer(function(t)
		local s = t % KUGELN
		local licht = A4.spur(LICHT, s)
		local n, her = A4.letzt(RAST, s)
		w.leg(rad, CF(0, HOEHE, 0) * W(0, (floor(t / KUGELN) * #RAST + (if n == 0 then 0 else n - 1 + weich(her * 6))) * PI / 12, 0))
		w.hell(rad, licht + (if n > 0 then max(0, 0.18 - her) else 0))
		w.leg(stern, CF(0, HOEHE + 0.035, 0) * W(0, A4.weiter(SAUGT, t, KUGELN), 0))
		w.hell(stern, 0.85 + 0.6 * weich((s - 2.8) / 1.8) * (if s < ENTLADEN then 1 else 0) + 1.1 * A4.nach(s, ENTLADEN, KUGELN, 1.2))
		local schlag, seit = A4.letzt(SCHLAEGE, s)
		local knack, leise = A4.letzt(KNISTERN, s)
		for z, k in figuren do
			local h = if knack % 3 + 1 == z then 0.85 * nachglut(leise) else 0
			if schlag > 2 or schlag % 3 + 1 == z then h = max(h, nachglut(seit) + (if schlag > 2 then 1 - seit * 1.5 else 0)) end
			h = A4.kurz(h)
			if h > 0 then w.leg(k, CF(0, HOEHE + 0.05 + 0.01 * z, 0) * W(0, z * 2 + knack * 0.9 + schlag * 1.7, 0)) end
			w.hell(k, h)
		end
		for i, setz in setzen do
			local u = (s - (if i == 3 then 5.42 else ENTLADEN)) / 0.75 -- der letzte Ring kommt vom Aufprall der Kugeln
			setz(0.08 + 0.88 * (1 - (1 - clamp(u, 0, 1)) ^ 2), if u <= 0 or u >= 1 then 1 else 0.08 + 0.92 * u * u)
		end
	end)
	return puls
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
			for i, z in if w.still then schollen(if st.klein then 5 else 7, 3, 0.05) elseif st.grob then schollen(9, 3, 0.05) else felder do -- im Laden wenige große Schollen: Dort sind die Bilder knapp
				if i % gruppen ~= g - 1 then continue end
				local v = 13 + 15 * zuf(i, 6)
				local f, kante = C(v + 14, v * 0.62, v * 0.56), C(v + 34, v * 0.9, v * 0.78)
				for e = 2, #z.ecken - 1 do
					local a, b, c = z.ecken[1], z.ecken[e], z.ecken[e + 1]
					if e > 2 and not st.klein then st.linie(a[1], a[2], b[1], b[2], 0.014, f) end -- deckt den Haarriss zwischen den Dreiecken
					st.dreieck(a[1], a[2], b[1], b[2], c[1], c[2], f)
				end
				if not st.klein then st.weg(z.ecken, 0.014, misch(C(255, 132, 34), C(168, 18, 4), clamp(z.r, 0, 1)), true) end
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
		w.hell(see, 0.86 + 0.1 * sin(t * 2.1) + grollt * (0.5 + 0.2 * sin(t * 31)) + 0.8 * aus)
		for z, k in strom do
			w.leg(k, CF(0, HOEHE + 0.01 * z, 0) * W(0, t * (if z == 1 then 0.26 else -0.4) + 0.12 * sin(t * 0.9 + z), 0))
			w.hell(k, 0.85 + 0.15 * sin(t * 2.6 + z * 2) + 0.3 * grollt + 0.5 * aus)
		end
		for g, k in kruste do
			local a = g / gruppen * ZWEI
			local weit = if gruppen == 1 then 0 else 0.045 + 0.03 * sin(t * 0.9 + g * 2.1) + 0.1 * aus
			local bebt = 0.07 * grollt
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
		kranz[z] = w.siegel({ breit = BREIT, f = rot, h = 1.6, fein = 50, rang = if z == 1 then 1 else 3, malen = function(st: Stift)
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
	-- Im Laden ist der Boden nur ein flacher Streifen aus weichen Bildern, und der Schatten zieht dort nicht: Da liegt der Mond als feste, leuchtende Scheibe, die sich in der Finsternis verdunkelt
	if w.still then
		local h = w.hub()
		local LIEGT, voll = W(0, 0, PI / 2), BREIT * MOND
		local flecken = { { t = w.dran(h, "z", V(0.03, voll + 0.2, voll + 0.2), CF(0, -0.02, 0) * LIEGT, C(255, 190, 150), NEON), f = C(255, 190, 150), n = C(255, 120, 70) } }
		table.insert(flecken, { t = w.dran(h, "z", V(0.04, voll, voll), LIEGT, C(214, 34, 26), NEON), f = C(214, 34, 26), n = C(30, 0, 8) })
		for _, m in { { 0.95, 1.05, 1.5 }, { 0.1, -0.5, 1.75 }, { -1.35, -1, 1.25 }, { 1.5, -1, 1.1 }, { -0.9, 1.6, 0.8 } } do
			table.insert(flecken, { t = w.dran(h, "z", V(0.04, m[3], m[3]), CF(m[1], 0.02, m[2]) * LIEGT, C(140, 10, 16), NEON), f = C(140, 10, 16), n = C(20, 0, 6) })
		end
		w.immer(function(t)
			local _, dunkel, auf = finsternis(t)
			w.stell(h, CF(0, HOEHE + 0.06, 0) * W(0, t * 0.05, 0))
			for _, x in flecken do if x.t then x.t.Color = x.f:Lerp(x.n, dunkel * (1 - 0.6 * auf)) end end
		end)
	end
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

-- Runde der Dämonenschwingen (8 s): Die Flügel atmen halb gefaltet, holen zitternd aus und schlagen zu: Druckwelle, Glut, die Klingenkränze im Boden beißen gegeneinander; ein zweiter Schlag, dann falten sie sich federnd
local DAEMON, SCHLAG, NACHSCHLAG = 8, 4.66, 5.7
BODEN["Dämonenschwingen"] = function(w: Bauer): (number) -> ()
	local rot, glut = w.f[1], w.f[2]
	local schlund = w.siegel({ breit = 7.8, f = rot, h = 1.35, fein = 60, rang = 1, malen = function(st: Stift)
		-- in der Mitte glüht es herauf
		st.scheibe(0.99, { C(255, 120, 40), C(190, 14, 10), C(54, 0, 8), C(28, 0, 6), C(28, 0, 6), rot }, { 0.05, 0.05, 0.1, 0.14, 0.3, 1 })
		-- Klingen, die sich wie ein Wirbel neigen
		for i = 0, 11 do
			local a = i / 12 * ZWEI
			zacke(st, a, 0.7, 0.985, 0.066, C(230, 26, 30), C(96, 0, 14), 0.2)
			if not st.grob then
				local x0, y0 = ort(a, 0.7)
				local x1, y1 = ort(a + 0.2, 0.975)
				st.linie(x0, y0, x1, y1, 0.007, C(255, 150, 96))
			end
		end
		if st.grob then
			for i = 0, 8 do zacke(st, i / 9 * ZWEI, 0.62, 0.42, 0.06, C(255, 196, 150), C(150, 26, 24), -0.1) end
		end
		lichtreif(st, 0.69, 0.011, rot, C(255, 168, 120))
	end })
	-- der zweite Klingenkranz, andersherum geneigt: läuft gegen den ersten
	local kranz = w.siegel({ breit = 7.8, f = rot, h = 1.35, fein = 60, rang = 2, malen = function(st: Stift)
		for i = 0, 11 do zacke(st, i / 12 * ZWEI, 0.7, 0.87, 0.06, C(255, 70, 44), C(130, 4, 18), -0.17) end
		st.reif(0.7, 0.012, C(255, 150, 96))
	end })
	-- das Maul: ein Ring aus Reißzähnen, die nach innen zeigen
	local maul = w.siegel({ breit = 5.4, f = rot, h = 1.4, fein = 72, rang = 2, malen = function(st: Stift)
		lichtreif(st, 0.94, 0.008, rot, glut)
		sternzug(st, 9, 4, 0.75, 0.026, C(140, 0, 16))
		sternzug(st, 9, 4, 0.75, 0.01, C(255, 130, 80))
		for i = 0, 17 do
			local gross = i % 2 == 0
			zacke(st, i / 18 * ZWEI, 0.93, if gross then 0.63 else 0.77, if gross then 0.085 else 0.06, C(255, 214, 170), C(176, 58, 40), 0.07)
		end
	end })
	local setzen: { (number, number) -> () } = {}
	local lauf = w.siegel({ breit = 7.8, f = rot, h = 1.6, fein = 50, rang = 3, malen = function(st: Stift)
		for i = 0, 2 do st.bogen(0.69, 0.024, WEISS, rot, 0.24, i * 120) end
		setzen[1] = st.lichtwelle(0.96, C(255, 110, 60), 0.5)
		setzen[2], setzen[3] = st.laufring(0.026, C(255, 226, 190)), st.laufring(0.016, glut)
	end })
	w.stapel(schlund, 1)
	w.stapel(kranz, 2)
	w.stapel(maul, 3)
	w.stapel(lauf, 4)
	local puls = lagen(w, {}, 7.8, rot)
	local BEISST = { { 0, 0 }, { 3, 0.5 }, { 4.5, 0.2 }, { 4.7, 1.25, 1 }, { 5.3, 1.05 }, { 5.55, 0.95 }, { 5.74, 1.5, 1 }, { 6.5, 1.4 }, { 8, 1.7 } }
	local LICHT = { { 0, 0.95 }, { 3, 0.9 }, { 4.5, 0.66 }, { 4.7, 1.8, 2 }, { 5.55, 1.1 }, { 5.76, 1.45, 2 }, { 8, 0.95 } }
	local MAUL = { { 0, 0.98 }, { 3, 0.98 }, { 4.6, 1.7, 1 }, { 5.6, 1.2 }, { 8, 0.98 } }
	w.immer(function(t)
		local s = t % DAEMON
		local licht, dreh = A4.spur(LICHT, s), A4.weiter(BEISST, t, DAEMON)
		local bebt = 0.015 * weich((s - 3.6) / 0.8) * (if s < SCHLAG then 1 else 0) * sin(t * 47)
		w.leg(schlund, CF(0, HOEHE, 0) * W(0, dreh + bebt, 0))
		w.hell(schlund, licht + 0.08 * sin(t * 2.1))
		w.leg(kranz, CF(0, HOEHE + 0.03, 0) * W(0, -dreh - bebt, 0))
		w.hell(kranz, licht)
		w.leg(maul, CF(0, HOEHE + 0.06, 0) * W(0, t * -0.12 - 0.7 * dreh, 0))
		w.hell(maul, A4.spur(MAUL, s) + 0.08 * sin(t * 2.6) + 0.4 * A4.nach(s, SCHLAG, DAEMON, 0.9))
		w.leg(lauf, CF(0, HOEHE + 0.09, 0) * W(0, t * 0.6 + dreh, 0))
		w.hell(lauf, 0.95 + 0.5 * A4.nach(s, SCHLAG, DAEMON, 1))
		for i, setz in setzen do
			local u = (s - (if i == 3 then NACHSCHLAG else SCHLAG)) / 0.7
			setz(0.08 + 0.88 * (1 - (1 - clamp(u, 0, 1)) ^ 2), if u <= 0 or u >= 1 then 1 else 0.06 + 0.94 * u * u)
		end
	end)
	return puls
end
-- Runde des Schwarzen Lochs (8 s): Vier Brocken stürzen immer schneller hinein, beim letzten schluckt es kurz alles Licht und speit es als Strahl wieder aus
local LOCH, LOCHKNALL = 8, 6.4
local LOCHFALL = { 2.4, 4.2, 5.5, LOCHKNALL }
local LOCHSOG = { { 0, 0 }, { 3, 0 }, { 6.4, 1, 1 }, { 6.6, 0, 2 }, { 8, 0 } }
local LOCHLICHT = { { 0, 1 }, { 5.9, 1.1 }, { 6.34, 0.3, 1 }, { 6.46, 1.9, 2 }, { 8, 1 } }
BODEN["Schwarzes Loch"] = function(w: Bauer): (number) -> ()
	local vio, heiss = w.f[1], w.f[3]
	local hell = C(255, 240, 216)
	-- der Raum biegt sich: ein Gitter, dessen Linien ins Loch stürzen
	local gitter = w.siegel({ breit = 8, f = vio, h = 1.4, fein = 60, rang = 1, malen = function(st: Stift)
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
	-- was sich bewegt: Der schwarze Rand schwillt an, Lichtringe laufen hinein, jeder Brocken schlägt eine Welle, der Ausbruch läuft über alles
	local setzen: { (number, number) -> () } = {}
	local wellen = w.siegel({ breit = 8, f = heiss, h = 1.8, fein = 44, rang = 2, malen = function(st: Stift)
		setzen[1] = st.lichtwelle(0.95, C(220, 170, 255), 0.45)
		for i = 2, 4 do setzen[i] = st.laufring(0.008, if i == 4 then heiss else C(196, 140, 255)) end
		setzen[5] = st.laufring(0.024, WEISS)
		setzen[6] = st.laufring(0.13, SCHWARZ)
		setzen[7] = st.laufring(0.012, hell)
	end })
	w.stapel(gitter, 1)
	w.stapel(sog, 2)
	w.stapel(wellen, 3)
	local puls = lagen(w, {}, 8, vio)
	local GITTER = { { 0, 0 }, { 3, 0.2 }, { 6.4, 2.7, 1 }, { 6.8, 2.2, 2 }, { 8, 2.3 } }
	local SOG = { { 0, 0 }, { 3, 0.5 }, { 6.4, 6.5, 1 }, { 7, 7.2, 2 }, { 8, 7.3 } }
	local EIN = { { 0, 0 }, { 3, 1, 4 }, { 6.4, 5, 1 }, { 8, 6 } }
	w.immer(function(t)
		local s = t % LOCH
		local zieht, licht = A4.spur(LOCHSOG, s), A4.spur(LOCHLICHT, s)
		w.leg(gitter, CF(0, HOEHE, 0) * W(0, t * 0.22 + A4.weiter(GITTER, t, LOCH), 0))
		w.hell(gitter, 0.92 * licht)
		w.leg(sog, CF(0, HOEHE + 0.035, 0) * W(0, t * 1.1 + A4.weiter(SOG, t, LOCH), 0))
		w.hell(sog, (0.75 + 0.5 * zieht) * licht)
		w.leg(wellen, CF(0, HOEHE + 0.06, 0))
		if #setzen < 7 then return end
		local ein = A4.weiter(EIN, t, LOCH)
		for i = 2, 3 do -- hinein, immer schneller; am Rand des Lochs ist das Licht weg
			local u = (ein + i / 2) % 1
			setzen[i](0.95 - 0.69 * u ^ 1.6, 1 - (0.3 + 0.6 * zieht) * min(1, u * 5) * (1 - u ^ 6))
		end
		local _, seit = A4.letzt(LOCHFALL, s)
		setzen[4](0.25 + 0.5 * (1 - (1 - min(1, seit / 0.9)) ^ 2), min(1, 0.05 + seit / 0.9))
		local u = (s - LOCHKNALL - 0.04) / 0.8
		local weit = 1 - (1 - clamp(u, 0, 1)) ^ 2
		setzen[1](0.2 + 0.8 * weit, if u <= 0 or u >= 1 then 1 else 0.15 + 0.85 * u * u)
		setzen[5](0.25 + 0.68 * weit, if u <= 0 or u >= 1 then 1 else u * u)
		local rand = 0.11 + 0.12 * zieht + 0.012 * sin(t * 38) * zieht
		setzen[6](rand, if zieht > 0.02 then 0 else 1)
		setzen[7](rand + 0.13, if zieht > 0.02 then 0.1 else 1)
	end)
	return puls
end
-- Runde des Prismas (7 s): Ein Lichtpaket fällt in das Prisma, fünf Farbstrahlen schießen nacheinander heraus, treffen den Boden und fegen einmal ringsum
local PRISMA, PRISMABLITZ = 7, 4.2
local function prismastrahl(s: number, i: number): number -- so weit ist der Strahl der Farbe i draußen (0 … 1, 1 = am Boden)
	local q = s - PRISMABLITZ - 0.08 * (i - 1)
	return if q <= 0 then 0.3 elseif q < 0.4 then 0.3 + 0.7 * (1 - (1 - q / 0.4) ^ 2) else 1 - 0.7 * weich((s - 6.15) / 0.65)
end
BODEN["Regenbogen-Prisma"] = function(w: Bauer): (number) -> ()
	local F = w.f
	local n = #F
	local rad = w.siegel({ breit = 7.8, f = WEISS, h = 1.25, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, C(12, 10, 34), C(120, 140, 255), 0.76)
		-- Farbkreis aus geschliffenen Splittern
		local laden = st.klein ~= nil -- im Laden sind die Bilder knapp: ein Splitter ist dort ein Dreieck statt zwei, und die feinen Farbringe entfallen; so bleibt der Kranz rundum ganz
		local m = if laden then 12 elseif st.grob then 15 else 30
		for i = 0, m - 1 do
			local u = i / m * n
			local f = misch(F[floor(u) % n + 1], F[(floor(u) + 1) % n + 1], u % 1)
			if laden then
				local a = i / m * ZWEI
				local x0, y0 = ort(a - 0.22, 0.66)
				local x1, y1 = ort(a + 0.22, 0.66)
				local x2, y2 = ort(a, 0.93)
				st.dreieck(x0, y0, x1, y1, x2, y2, misch(f, WEISS, 0.2))
				continue
			end
			zacke(st, i / m * ZWEI, 0.66, 0.92, 0.07 * 30 / m, misch(f, WEISS, 0.42), f)
		end
		lichtreif(st, 0.955, 0.009, C(190, 210, 255), WEISS)
		st.reif(0.65, 0.01, WEISS)
		if not laden then for i, f in F do st.reif(0.62 - i * 0.022, 0.02, f, 0.05) end end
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
	-- jeder Farbstrahl schlägt einen Ring in seiner Farbe, darunter läuft das weiße Licht nach außen
	local setzen: { (number, number) -> () } = {}
	local wellen = w.siegel({ breit = 7.8, f = WEISS, h = 1.7, fein = 46, rang = 2, malen = function(st: Stift)
		setzen[6] = st.lichtwelle(0.95, WEISS, 0.5)
		for i, f in F do setzen[i] = st.laufring(0.022, misch(f, WEISS, 0.15)) end
		if not st.grob then
			for i = 0, 2 do st.bogen(0.955, 0.02, WEISS, F[i + 2], 0.25, i * 120) end
		end
	end })
	w.stapel(rad, 1)
	w.stapel(dreieck, 2)
	w.stapel(wellen, 3)
	local puls = lagen(w, {}, 7.8, C(120, 140, 255))
	local RAD = { { 0, 0 }, { 3.4, 0.25 }, { 4.5, 0.2 }, { 5.6, 2.2, 2 }, { 7, 2.4 } }
	local DREI = { { 0, 0 }, { 2.4, -0.2 }, { 4.2, -3.4, 1 }, { 5.2, -4.2, 3 }, { 7, -4.4 } }
	local LICHT = { { 0, 0.86 }, { 3, 0.8 }, { 4.15, 0.55 }, { 4.7, 1.6, 2 }, { 7, 0.86 } }
	w.immer(function(t)
		local s = t % PRISMA
		local licht = A4.spur(LICHT, s)
		w.leg(rad, CF(0, HOEHE, 0) * W(0, t * 0.16 + A4.weiter(RAD, t, PRISMA), 0))
		w.hell(rad, licht + 0.05 * sin(t * 2.1))
		w.leg(dreieck, CF(0, HOEHE + 0.035, 0) * W(0, t * -0.3 + A4.weiter(DREI, t, PRISMA), 0))
		w.hell(dreieck, 0.95 + 0.7 * A4.nach(s, PRISMABLITZ, PRISMA, 1.2))
		w.leg(wellen, CF(0, HOEHE + 0.06, 0) * W(0, t * 0.7 + A4.weiter(RAD, t, PRISMA) * 2, 0))
		for i, setz in setzen do
			local u = if i == 6 then (s - PRISMABLITZ - 0.35) / 0.9 else (s - PRISMABLITZ - 0.4 - 0.08 * (i - 1)) / 0.8
			setz(0.12 + 0.83 * (1 - (1 - clamp(u, 0, 1)) ^ 2), if u <= 0 or u >= 1 then 1 else 0.05 + 0.95 * u * u)
		end
	end)
	return puls
end
-- Runde des Donnergotts (9 s): vereinzelte Blitze, dann schlagen acht Trommeln immer schneller, beim letzten Schlag bricht das Gewitter los
local DONNER = 9
local TROMMELN = { 4.2, 4.85, 5.4, 5.85, 6.2, 6.47, 6.68, 6.84 }
local EINSCHLAG = { 1.4, 3, 7, 7.12, 7.26, 7.66 }
local DONNERLICHT = { { 0, 0.9 }, { 4, 0.86 }, { 6.8, 0.6 }, { 7.02, 1.7, 2 }, { 9, 0.9 } }
BODEN["Donnergott"] = function(w: Bauer): (number) -> ()
	local gold, blau = w.f[1], w.f[2]
	local NACHT, hell = C(10, 14, 52), C(240, 246, 255)
	local trommel = w.siegel({ breit = 8, f = gold, h = 1.35, fein = 60, rang = 1, malen = function(st: Stift)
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
		-- das Auge des Sturms: ein Trommelfell mit Nägeln am Rand, darin sechs Wolkenarme
		st.scheibe(0.37, { C(120, 160, 255), C(44, 66, 160), NACHT, NACHT }, { 0.2, 0.3, 0.2, 0.2 })
		for i = 0, 5 do
			local l: { { number } } = {}
			for j = 0, 12 do
				local k = j / 12
				local x, y = ort(i / 6 * ZWEI + 2.6 * k, 0.05 + 0.26 * k)
				table.insert(l, { x, y })
			end
			st.weg(l, 0.03, C(120, 84, 20))
			st.weg(l, 0.013, C(255, 240, 180))
		end
		striche(st, 9, 0.335, 0.375, 0.012, C(255, 246, 200))
	end })
	local figuren = {}
	for z = 1, 2 do
		figuren[z] = w.siegel({ breit = 7.6, f = blau, h = 1.8, fein = 55, rang = 1 + z, malen = function(st: Stift) entladung(st, 6, z * 41, 0.4, 0.95, 0.013, WEISS, C(50, 100, 255)) end })
	end
	-- Schallwellen: jeder Trommelschlag läuft als Ring nach außen, beim großen Schlag rollt Licht über den ganzen Boden
	local setzen: { (number, number) -> () } = {}
	local schall = w.siegel({ breit = 8, f = blau, h = 1.8, fein = 44, rang = 2, malen = function(st: Stift)
		setzen[4] = st.lichtwelle(0.95, C(150, 190, 255), 0.5)
		for i = 1, 3 do setzen[i] = st.laufring(0.014, gold) end
		setzen[5] = st.laufring(0.028, WEISS)
	end })
	-- der Blitz im Boden, dessen Trommel gerade schlägt
	local feld = w.siegel({ breit = 8, f = gold, h = 2.2, fein = 50, rang = 3, malen = function(st: Stift)
		st.schein(0.24, blau, 0.35, 0.55, 0)
		zackenblitz(st, 0, 0.55, 0.13, WEISS, C(255, 222, 90))
		st.segment(0, 0, 0.69, 0.02, WEISS, -0.36, 0.36)
		st.segment(0, 0, 0.4, 0.02, WEISS, -0.36, 0.36)
	end })
	w.stapel(trommel, 1)
	for z, k in figuren do w.stapel(k, 2 + z) end
	w.stapel(feld, 2)
	w.stapel(schall, 5)
	local puls = lagen(w, {}, 8, blau)
	local DREH = { { 0, 0 }, { 4, 0.3 }, { 7, 1.5, 1 }, { 7.35, 1.2, 2 }, { 9, 1.3 } }
	w.immer(function(t)
		local s = t % DONNER
		local licht = A4.spur(DONNERLICHT, s)
		local n, seit = A4.letzt(TROMMELN, s)
		local schlag = if seit < 0.3 then (1 - seit / 0.3) ^ 2 else 0
		local dreh = t * 0.12 + A4.weiter(DREH, t, DONNER)
		w.leg(trommel, CF(0, HOEHE, 0) * W(0, dreh, 0))
		w.hell(trommel, licht + 0.35 * schlag + 0.05 * sin(t * 2.1))
		w.leg(feld, CF(0, HOEHE + 0.03, 0) * W(0, dreh + n * PI / 4, 0))
		w.hell(feld, A4.kurz(1.1 - 1.6 * seit))
		local e, vorbei = A4.letzt(EINSCHLAG, s)
		for z, k in figuren do
			w.leg(k, CF(0, HOEHE + 0.05, 0) * W(0, z * 2.6 + (e + floor(t / DONNER)) * 1.1, 0))
			w.hell(k, if e > 0 and (z == e % 2 + 1 or e > 3) then nachglut(vorbei) + max(0, 0.4 - vorbei * 0.5) else 0)
		end
		w.leg(schall, CF(0, HOEHE + 0.07, 0))
		if #setzen < 5 then return end
		for i = 1, 3 do
			local m = n - (n - i) % 3 -- der letzte Schlag, den dieser Ring trägt
			local u = if m > 0 then (s - TROMMELN[m]) / 0.75 else 1
			setzen[i](0.12 + 0.8 * (1 - (1 - clamp(u, 0, 1)) ^ 1.6), if u >= 1 then 1 else 0.1 + 0.9 * u)
		end
		local u = (s - EINSCHLAG[3]) / 0.9
		local weit = 1 - (1 - clamp(u, 0, 1)) ^ 2
		setzen[4](0.1 + 0.9 * weit, if u <= 0 or u >= 1 then 1 else 0.15 + 0.85 * u * u)
		setzen[5](0.1 + 0.83 * weit, if u <= 0 or u >= 1 then 1 else u * u)
	end)
	return puls
end
-- Runde des Kaiserglanzes (8 s): Zwölf Edelsteine leuchten reihum auf, die Krone steigt, saust herab und krönt: Lichtwelle, Strahlenkranz, Säulen von vorn nach hinten
local KAISER, KROENT = 8, 5.4
local EDEL = {}
for i = 1, 12 do EDEL[i] = 2 + 3.1 * (1 - (1 - (i - 1) / 12) ^ 1.8) end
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
	-- der Edelstein, der gerade an der Reihe ist
	local glanz = w.siegel({ breit = 8, f = gold, h = 2.1, fein = 54, rang = 2, malen = function(st: Stift)
		st.schein(0.17, hell, 0.05, 0.55, 0)
		funkelstern(st, 0.55, 0, 0.15, WEISS, gold)
		st.segment(0, 0, 0.64, 0.02, WEISS, -0.26, 0.26)
		st.segment(0, 0, 0.455, 0.018, WEISS, -0.26, 0.26)
	end })
	local setzen: { (number, number) -> () } = {}
	local wellen = w.siegel({ breit = 8, f = gold, h = 1.7, fein = 46, rang = 2, malen = function(st: Stift)
		setzen[1] = st.lichtwelle(0.96, C(255, 232, 150), 0.5)
		setzen[2], setzen[3] = st.laufring(0.03, WEISS), st.laufring(0.014, gold)
		if not st.grob then
			for i = 0, 3 do st.bogen(0.955, 0.028, WEISS, gold, 0.18, i * 90) end
			for i = 0, 1 do st.bogen(0.64, 0.016, WEISS, gold, 0.2, i * 180) end
		end
	end })
	w.stapel(lorbeer, 1)
	w.stapel(sonne, 2)
	w.stapel(glanz, 3)
	w.stapel(wellen, 4)
	local puls = lagen(w, {}, 8, gold)
	local SONNE = { { 0, 0 }, { 2, -0.3 }, { 5.4, -4.4, 1 }, { 6.2, -5.4, 3 }, { 8, -5.6 } }
	local LICHT = { { 0, 0.92 }, { 4, 0.8 }, { 5.35, 0.62 }, { 5.6, 1.6, 2 }, { 8, 0.92 } }
	w.immer(function(t)
		local s = t % KAISER
		local licht, kroent = A4.spur(LICHT, s), A4.nach(s, KROENT, KAISER, 1.4)
		local n, seit = A4.letzt(EDEL, s)
		local dreh = t * 0.12
		w.leg(lorbeer, CF(0, HOEHE, 0) * W(0, dreh, 0))
		w.hell(lorbeer, licht + 0.05 * sin(t * 2.1))
		w.leg(sonne, CF(0, HOEHE + 0.035, 0) * W(0, t * -0.2 + A4.weiter(SONNE, t, KAISER), 0))
		w.hell(sonne, 0.95 + 0.4 * weich((s - 3) / 2.3) * (if s < KROENT then 1 else 0) + 0.8 * kroent)
		if seit < 0.5 then w.leg(glanz, CF(0, HOEHE + 0.05, 0) * W(0, dreh + n * PI / 6, 0)) end
		w.hell(glanz, A4.kurz(1.2 - 1.8 * seit))
		w.leg(wellen, CF(0, HOEHE + 0.07, 0) * W(0, t * 0.8 - A4.weiter(SONNE, t, KAISER) * 0.5, 0))
		w.hell(wellen, 0.9 + 0.5 * kroent)
		for i, setz in setzen do
			local u = (s - KROENT - (if i == 3 then 0.16 else 0)) / 0.85
			setz(0.1 + (if i == 1 then 0.9 else 0.83) * (1 - (1 - clamp(u, 0, 1)) ^ 2), if u <= 0 or u >= 1 then 1 else 0.08 + 0.92 * u * u)
		end
	end)
	return puls
end
BAU["Schwarzes Loch"] = function(w: Bauer)
	local vio, heiss = w.f[1], w.f[3]
	local hell, tief = C(255, 240, 216), C(70, 24, 180)
	local MITTE = V(0, 3.1, 0)
	local schlund: { (number, number) -> () } = {} -- Ring, der ins Loch fällt, und der, der herausschießt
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
		schlund[1], schlund[2] = st.laufring(0.012, hell), st.laufring(0.03, WEISS)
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
	-- Sie taumelt; der Ausbruch versetzt ihr einen Schlag, der ausschwingt
	local function kippen(t: number): CFrame
		local q = (t - LOCHKNALL) % LOCH
		local schlag = if q < 2.4 then 0.3 * math.exp(-1.9 * q) * sin(q * 9) else 0
		return CF(0, 2.7 + 0.5 * schlag, 0) * W(0.2 + 0.07 * sin(t * 0.8) + schlag, 0, 0.17 + 0.08 * sin(t * 0.57 + 1) - 0.6 * schlag)
	end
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
	-- heiße Brocken stürzen in immer engeren Spiralen hinein, die Abstände werden kürzer
	for i, ende in LOCHFALL do
		w.band({ f = if i % 2 == 0 then { hell, vio, tief } else { hell, heiss, vio }, breit = 0.09 + 0.02 * i, leben = 0.6, h = 1.8, kopf = 0.34 + 0.08 * i, kern = WEISS, d = { 0, 0.3, 1 }, rang = if i % 2 == 0 then 2 else 3 }, function(t)
			local k = clamp((t % LOCH - ende) / 2.2 + 1, 0, 1)
			return kippen(t) * kreis(-i * 2.4 - 2.4 * k - 5.5 * k * k * k, 4.3 - 2.9 * k ^ 2.4, 0), floor(t / LOCH), if k <= 0 or k >= 1 then 0 else min(1, 6 * k, 14 * (1 - k))
		end)
	end
	-- Lichtnadeln von allen Seiten
	local nadeln = w.quelle({ b = "schein", f = { vio, heiss, WEISS }, r = 40, l = { 0.6, 1 }, v = { 2.8, 4 }, g = { 0, 0.1, 0.03 }, gs = 0.4, d = { 0.6, 0, 0 }, h = 4, lang = { 3, 5 }, form = "Sphere", rand = true, ein = true, mass = V(8.4, 7.6, 8.4), ort = MITTE, fest = true })
	fleck(w, { vio, tief }, 7, 0.34)
	BODEN["Schwarzes Loch"](w)
	w.umriss(vio, 0.25)
	-- der Ausbruch: ein Strahl nach oben und unten, hinter dem Körper, und ein Ring über den Boden
	local strahl = w.strahl({ b = "schein", f = { vio, heiss, hell, vio }, breit = { 2.6, 1.7 }, h = 1.7, z = -1.7, rang = 2 })
	local seele = w.strahl({ b = "schein", f = { hell, WEISS, hell }, breit = { 0.7, 0.35 }, h = 3, z = -1.6, rang = 2 })
	local stoss = welle(w, { WEISS, vio }, 1.4, 11, 0, 0.75, 1.8)
	local l = w.licht(vio, 11, 1.4)
	local BOGEN = { { 0, 0 }, { 3, 0.3 }, { 6.4, 5, 1 }, { 7, 5.9, 2 }, { 8, 6 } }
	local vor = 0
	w.immer(function(t)
		local s = t % LOCH
		local zieht, licht, aus = A4.spur(LOCHSOG, s), A4.spur(LOCHLICHT, s), A4.nach(s, LOCHKNALL, LOCH, 1.5)
		local schluck = 0 -- jeder Brocken lässt den Rand aufleuchten
		for _, z in LOCHFALL do schluck = max(schluck, A4.nach(s, z, LOCH, 0.45)) end
		if A4.faellig(vor, t, LOCH, LOCHKNALL) then w.stoss(stoss, 1) end
		vor = t
		w.menge(nadeln, if aus > 0.4 then 0 else 0.55 + 1.2 * zieht)
		w.leg(loch, CF(MITTE + V(0.03 * sin(t * 41), 0.03 * sin(t * 47), 0) * zieht))
		w.hell(loch, 0.94 * licht + 0.3 * schluck)
		if schlund[2] then
			local u, r = (t * 1.6) % 1, (s - LOCHKNALL) / 0.5
			schlund[1](0.97 - 0.42 * u * u, if zieht > 0.03 then 1 - 0.9 * min(1, u * 4) * min(1, zieht * 3) else 1)
			schlund[2](0.53 + 0.42 * (1 - (1 - clamp(r, 0, 1)) ^ 2), if r <= 0 or r >= 1 then 1 else r * r)
		end
		for k, b in boegen do
			w.leg(b, CF(MITTE) * W(0, -(if k == 1 then 1.2 else 0.6) * t - A4.weiter(BOGEN, t, LOCH) * (if k == 1 then 1 else 0.6), 0))
			w.hell(b, (0.85 + 0.4 * zieht) * licht)
		end
		local lage = kippen(t)
		w.leg(scheiben[1], lage)
		w.hell(scheiben[1], 0.95 * licht)
		w.leg(scheiben[2], lage * W(0, t * 1.4 + A4.weiter(BOGEN, t, LOCH), 0))
		w.hell(scheiben[2], (0.9 + 0.4 * zieht) * licht)
		-- schießt heraus, steht einen Augenblick und reißt von innen her ab
		local q = s - LOCHKNALL
		local vorn = 1 - (1 - clamp(q / 0.32, 0, 1)) ^ 2
		w.stark(strahl, if q > 0 then aus * 1.3 else 0)
		w.stark(seele, if q > 0 then max(0, aus * 1.6 - 0.5) else 0)
		if q > -0.2 and q < 1.5 then
			w.zieh(strahl, V(0, 1.6 - 2.1 * vorn, 0), V(0, 5.6 + 5.4 * vorn, 0))
			w.zieh(seele, V(0, 1.6 - 1.9 * vorn, 0), V(0, 5 + 5 * vorn, 0))
		end
		w.leuchte(l, (0.75 + 0.1 * sin(t * 2.3)) * licht + 0.25 * schluck + 1.1 * aus)
	end)
end
BAU["Regenbogen-Prisma"] = function(w: Bauer)
	local F = w.f
	schein(w, { F[5], F[4] }, 6.6, 0.2)
	fleck(w, { F[4], F[5] }, 6.6, 0.3)
	BODEN["Regenbogen-Prisma"](w)
	-- zwei Regenbögen fliegen um den Körper: fünf Farben Kante an Kante. Sie holen aus, werden vom Licht herumgeschleudert und legen sich dabei in die Kurve
	local FLUG = { { 0, 0 }, { 3.3, 1 }, { 4.2, 1.3 }, { 5.6, 7.2, 2 }, { 7, 7.7 } }
	for s = 0, 1 do
		for i, f in F do
			w.band({ f = { misch(f, WEISS, 0.3), f, f }, breit = 0.15, leben = 1.05, h = 1.1, glut = 0.5, w = { 1 }, d = { 0.9, 0, 0, 0.3, 1 }, rang = if s == 0 then (if i <= 3 then 1 else 2) else 3 }, function(t)
				local a = t * 1.3 + A4.weiter(FLUG, t, PRISMA) + s * PI
				local neigt = 0.45 * sin(a * 0.7)
				return kreis(a, 2.35 + 0.12 * sin(t * 1.1) + (3 - i) * 0.145 * sin(neigt), 2.9 + 1.5 * sin(a * 0.36 + s * PI) + (3 - i) * 0.145 * cos(neigt))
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
		table.insert(raus, { i = i, breit = w.strahl({ b = "", f = { misch(f, WEISS, 0.4), f }, breit = { 0.04, 0.62 }, d = { 0.1, 0.45, 0.8 }, h = 1.3, glut = 0.7, rang = 2 }), fleck = w.punkt(), licht = nil :: any })
		raus[i].licht = w.quelle({ b = "schein", f = { f }, r = 6, l = { 0.3 }, g = { 1.2 }, d = { 0.4, 0.4, 1 }, h = 1.5, flach = true, fest = true, an = raus[i].fleck, rang = 3 })
	end
	local spritz = w.quelle({ b = "funke", f = { WEISS, F[2], F[4] }, r = 0, l = { 0.25, 0.5 }, v = { 2.5, 5 }, g = { 0.5, 0.3, 0 }, d = { 0, 0, 1 }, h = 2.4, streu = 60, auf = -9, dreh = 120, an = raus[1].fleck, rang = 2 })
	local stern = w.quelle({ b = "funke", f = { WEISS }, r = 5, l = { 0.2, 0.4 }, g = { 0.3, 1.5, 0 }, d = { 0.1, 0.2, 1 }, h = 2, dreh = 40, ort = OBEN, fest = true, rang = 2 })
	glitzern(w, { F[1], F[2], F[3], F[4], F[5] }, 16, 0.6, 2.4)
	local umriss = w.umriss(F[1], 0.2)
	local l = w.licht(WEISS, 10, 0.8)
	local DREH = { { 0, 0 }, { 2.2, 0.2 }, { 4.2, 5, 1 }, { 5, 6.4, 2 }, { 7, 6.8 } }
	local HOCH = { { 0, 0 }, { 3, 0.1 }, { 4.1, 0.3 }, { 4.24, -0.3, 2 }, { 5, 0, 3 }, { 7, 0 } } -- das Lichtpaket drückt es kurz herunter
	local FEGT = { { 0, 0 }, { 4.6, 0.4 }, { 6.2, 5.2 }, { 7, 5.6 } }
	local BREIT = { { 0, 0.16 }, { 3.2, 0.2 }, { 4.2, 0.08 }, { 5, 0.44, 3 }, { 6.1, 0.44 }, { 6.8, 0.16 }, { 7, 0.16 } }
	local vor = 0
	w.immer(function(t)
		local s = t % PRISMA
		local blitzt, spannt = A4.nach(s, PRISMABLITZ, PRISMA, 1.8), weich((s - 2.6) / 1.5) * (if s < PRISMABLITZ then 1 else 0)
		-- Ecken des Prismas: zwei Dreiecke
		local mitte = OBEN + V(0.03 * spannt * sin(t * 43), 0.08 * sin(t * 1.7) + A4.spur(HOCH, s), 0.03 * spannt * sin(t * 51))
		local lage = CF(mitte) * W(0.3 * sin(t * 0.9), t * 0.5 + A4.weiter(DREH, t, PRISMA), 0.12)
		local e = {}
		for k = 0, 1 do
			for j = 0, 2 do table.insert(e, lage * V(sin(j / 3 * ZWEI) * 0.62, cos(j / 3 * ZWEI) * 0.62 - 0.05, (k - 0.5) * 1.1)) end
		end
		for j = 1, 3 do
			w.zieh(kanten[j], e[j], e[j % 3 + 1])
			w.zieh(kanten[j + 3], e[j + 3], e[j % 3 + 4])
			w.zieh(kanten[j + 6], e[j], e[j + 3])
		end
		for _, k in kanten do w.stark(k, 0.85 + 0.4 * spannt + 1.1 * blitzt) end
		w.zieh(rein, mitte + V(0, 3, 0), mitte)
		w.stark(rein, 0.4 + 0.3 * spannt + 1.1 * blitzt)
		-- das Lichtpaket: ein heller Tropfen, der immer schneller in das Prisma fällt
		local faellt = clamp((s - 3.3) / (PRISMABLITZ - 3.3), 0, 1)
		w.zieh(rein2, mitte + V(0, 5.4 - 4.2 * faellt * faellt, 0), mitte + V(0, 4.2 - 4.2 * faellt * faellt, 0))
		w.stark(rein2, if s < 3.3 or s > PRISMABLITZ + 0.1 then 0 else min(1.4, (s - 3.3) * 5))
		if A4.faellig(vor, t, PRISMA, PRISMABLITZ) then w.stoss(stern, 5) end
		local fegt, breit = t * 0.35 + A4.weiter(FEGT, t, PRISMA), A4.spur(BREIT, s)
		for _, x in raus do
			local weit = prismastrahl(s, x.i)
			local ziel = kreis(fegt + (x.i - 3) * breit, 3, 0.12)
			w.zieh(x.breit, mitte, mitte:Lerp(ziel, weit))
			w.stark(x.breit, if weit < 0.99 and s < PRISMABLITZ then 0.45 - 0.25 * spannt else 0.5 + 0.9 * blitzt + 0.2 * (weit - 0.3))
			w.setz(x.fleck, ziel)
			w.menge(x.licht, if weit > 0.97 then 1.5 else 0)
			if A4.faellig(vor, t, PRISMA, PRISMABLITZ + 0.4 + 0.08 * (x.i - 1)) then
				w.stoss(x.licht, 2)
				if x.i == 1 then w.stoss(spritz, 12) end
			end
		end
		vor = t
		local farbe = Color3.fromHSV((t * 0.1 + A4.weiter(FEGT, t, PRISMA) / ZWEI) % 1, 0.6, 1)
		w.faerbe(umriss, farbe)
		if l and l.l then l.l.Color = farbe end
		w.leuchte(l, 0.9 - 0.4 * spannt + 1.9 * blitzt)
	end)
end
BAU["Donnergott"] = function(w: Bauer)
	local gold, blau = w.f[1], w.f[2]
	local kern, tief = C(240, 246, 255), C(60, 90, 255)
	schein(w, { blau, tief }, 6.6, 0.24)
	-- Gewitterwolke: dunkel und schwer, von innen erleuchtet
	local wolke = w.quelle({ b = "rauch", f = { C(58, 64, 88), C(26, 28, 44) }, r = 15, l = { 1.6, 2.4 }, v = { 0, 0.15 }, g = { 1.6, 2.4, 2 }, d = { 1, 0.05, 0.12, 1 }, glut = 0, dreh = 22, form = "Disc", mass = V(4.2, 0.3, 3), ort = V(0, 6.5, 0), fest = true, rang = 1 })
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
	-- die Trommel, die gerade geschlagen wird: gleißendes Fell und Strahlen ringsum
	local schlaeger = w.siegel({ breit = 5.8, f = gold, h = 2.4, schaut = 1.15, fein = 60, rang = 2, malen = function(st: Stift)
		st.schein(0.34, C(255, 200, 90), 0.1, 0.74, 0)
		st.punkt(0.74, 0, 0.122, C(255, 226, 140), 0.15)
		st.reif(0.15, 0.026, WEISS, 0, 0.74, 0)
		for i = 0, 9 do
			local a = i / 10 * ZWEI
			local bis = if i % 2 == 0 then 0.27 else 0.225
			st.linie(0.74 + cos(a) * 0.185, sin(a) * 0.185, 0.74 + cos(a) * bis, sin(a) * bis, 0.014, WEISS)
		end
	end })
	-- Blitze schlagen aus der Wolke in den Boden, jeder mit einem Ast
	local ort = w.punkt()
	local funken = w.quelle({ b = "schein", f = { kern, blau, tief }, r = 0, l = { 0.2, 0.55 }, v = { 5, 11 }, g = { 0.2, 0.14, 0 }, d = { 0, 0, 1 }, h = 5, lang = { 1.8, 0.6 }, streu = 75, auf = -22, an = ort, rang = 2 })
	local ring = w.quelle({ b = "reif", f = { WEISS, blau }, r = 0, l = { 0.45 }, g = { 0.4, 4.4 }, d = { 0, 0.2, 1 }, h = 3, flach = true, an = ort, rang = 2 })
	local einschlag = w.quelle({ b = "schein", f = { WEISS, blau }, r = 0, l = { 0.2, 0.28 }, g = { 2.6, 3.4 }, d = { 0.1, 1 }, h = 2, flach = true, an = ort, rang = 2 })
	local n = if w.stufe >= 3 then 9 else 6
	local strahlen = {}
	for i = 1, 3 do table.insert(strahlen, { haupt = blitz(w, n, 0.1, WEISS, blau, if i == 1 then 2 else 3), ast = blitz(w, 4, 0.055, WEISS, blau, 3), zeiten = ({ { 1.4, 7, 7.66 }, { 3, 7.12 }, { 7.26 } })[i], seit = -9, neu = 0, von = Vector3.zero, bis = Vector3.zero, aus = Vector3.zero }) end
	-- kleine Entladungen am Körper
	local arme: { any } = {}
	for i = 1, 2 do table.insert(arme, { b = blitz(w, 5, 0.045, WEISS, blau, 3), ab = i * 0.2, seit = -9 }) end
	-- Wetterleuchten: Adern zucken durch die Wolke
	local adern = {}
	for i = 1, 2 do table.insert(adern, { b = blitz(w, 6, 0.05, WEISS, blau, 3), ab = i * 0.4, seit = -9 }) end
	fleck(w, { blau, tief }, 6.4, 0.42)
	BODEN["Donnergott"](w)
	-- Regen
	local regen = w.quelle({ b = "schein", f = { kern, blau }, r = 34, l = { 0.42, 0.5 }, v = { -12.5, -11 }, g = { 0.13, 0.13 }, d = { 0.4, 0.4, 0.8 }, h = 1.3, lang = { 4.5 }, form = "Disc", mass = V(4.6, 0.1, 4), ort = V(0, 6, 0), rang = 3 })
	w.quelle({ b = "reif", f = { kern, blau }, r = 9, l = { 0.25, 0.4 }, g = { 0.05, 0.6 }, d = { 0.1, 0.4, 1 }, h = 1.6, flach = true, form = "Disc", mass = V(4.6, 0.1, 4), ort = V(0, 0.12, 0), rang = 3 })
	w.umriss(misch(blau, WEISS, 0.3), 0.35)
	local l = w.licht(blau, 13, 2.6)
	local wo = V(0, 3, 0)
	local KREIST = { { 0, 0 }, { 4, 0.4 }, { 7, 2.8, 1 }, { 7.6, 3.4, 2 }, { 9, 3.6 } }
	local STURM = { { 0, 0.2 }, { 4, 0.3 }, { 6.8, 1 }, { 7.8, 0.8 }, { 9, 0.2 } }
	local vor = 0
	w.immer(function(t)
		local s = t % DONNER
		local sturm = A4.spur(STURM, s)
		local nr, seit = A4.letzt(TROMMELN, s)
		local dreh = t * 0.22 + A4.weiter(KREIST, t, DONNER)
		local schlag = if seit < 0.4 then (1 - seit / 0.4) ^ 2 else 0
		w.leg(trommeln, CF(0, 3.5 + 0.08 * schlag, 0) * W(0, dreh, 0))
		w.leg(schlaeger, CF(0, 3.5 + 0.08 * schlag, 0) * W(0, dreh + nr * PI / 4, 0))
		w.hell(schlaeger, A4.kurz(1.2 - 2 * seit))
		w.menge(wolke, 0.75 + 0.5 * sturm)
		w.menge(regen, 0.4 + 1.1 * sturm)
		for _, z in TROMMELN do if A4.faellig(vor, t, DONNER, z) then w.stoss(glimm, 2) end end
		local hell = 0.12 + 0.35 * schlag
		for i, x in strahlen do
			for j, z in x.zeiten do
				if not A4.faellig(vor, t, DONNER, z) then continue end
				x.seit, x.neu = t, 0
				local a = floor(t / DONNER) * 2.4 + i * ZWEI / 3 + j * 1.1
				x.von, x.bis = kreis(a + 0.6, 1.4, 6.1), kreis(a, 1.9 + 0.8 * zuf(i, j), 0.05)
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
		vor = t
		for _, x in arme do
			if t >= x.ab then
				x.ab, x.seit = t + 0.2 + (0.4 + math.random()) * (1.3 - sturm), t
				local a = math.random() * ZWEI
				x.b(zacken(kreis(a, 1.3, 1 + math.random() * 3), kreis(a + 1.1, 1.5, 0.6 + math.random() * 3.6), 5, 0.6), 1)
			end
			x.b(nil, nachglut(t - x.seit))
		end
		for _, x in adern do
			if t >= x.ab then
				x.ab, x.seit = t + 0.2 + (0.3 + math.random()) * (1.4 - sturm), t
				local a = math.random() * ZWEI
				x.b(zacken(kreis(a, 2, 6.2 + math.random() * 0.5), kreis(a + 2 + math.random() * 2, 1.8, 6.2 + math.random() * 0.5), 6, 0.8), 1)
			end
			x.b(nil, nachglut(t - x.seit))
		end
		w.hell(trommeln, 0.8 + 0.6 * hell)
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
	local blinkt = w.quelle({ b = "funke", f = { WEISS, hell }, r = 4, l = { 0.3, 0.6 }, g = { 0, 1.3, 0 }, d = { 0, 0, 1 }, h = 2.6, dreh = 50, form = "Disc", mass = V(1.8, 0.4, 1.8), ort = V(0, 6.2, 0), fest = true, rang = 2 })
	local licht = saeulen(w, 10, 3.2, { hell, gold, tief }, 0.42, 1.2, 3)
	-- goldene Bänder: Sie heben die Krone hoch, der Aufschlag wirft sie wieder auseinander
	local EILT = { { 0, 0 }, { 2, 0.5 }, { 5.3, 7, 1 }, { 6.4, 9.6, 2 }, { 8, 10 } }
	local HEBT = { { 0, 0 }, { 2.4, 0 }, { 5, 1 }, { 5.4, 0.9 }, { 5.9, -0.35, 2 }, { 7.2, 0 }, { 8, 0 } }
	for i = 0, 2 do
		w.band({ f = { hell, gold, tief }, breit = 0.12, leben = 0.95, h = 1.5, kopf = 0.5, kern = WEISS, rang = if i == 0 then 2 else 3 }, function(t)
			local hebt = A4.spur(HEBT, t % KAISER)
			return kreis(t + A4.weiter(EILT, t, KAISER) + i / 3 * ZWEI, 2.3 - 1.1 * hebt, 2.7 + 1.9 * sin(t * 0.7 + i * 2.1) * (1 - 0.85 * max(0, hebt)) + 2.2 * max(0, hebt))
		end)
	end
	-- Goldstaub rieselt; beim Krönen sprüht eine Fontäne aus Gold und ein Ring läuft über den Boden
	w.quelle({ b = "schein", f = { WEISS, hell, gold }, r = 34, l = { 1.4, 2.4 }, v = { -0.4, 0 }, g = { 0, 0.12, 0.1, 0 }, gs = 0.5, d = { 0 }, h = 3, auf = -0.9, streu = 40, form = "Disc", mass = V(5.6, 0.2, 5.6), ort = V(0, 5.8, 0) })
	local muenzen = w.quelle({ b = "schein", f = { WEISS, hell, gold, tief }, r = 0, l = { 0.8, 1.5 }, v = { 5, 9.5 }, g = { 0.14, 0.2, 0.16, 0 }, gs = 0.4, d = { 0, 0, 0.1, 1 }, h = 2.6, glut = 0.6, wende = { 0.8, -0.8, 0.8, -0.8, 0.8 }, streu = 48, auf = -15, ort = V(0, 6.2, 0), rang = 2 })
	local stoss = welle(w, { WEISS, gold }, 1.4, 11, 0, 0.8, 1.8)
	glitzern(w, { WEISS, gold }, 12, 0.6, 2.6)
	w.umriss(gold, 0.3)
	local l = w.licht(gold, 12, 1.5, V(0, 4.6, 0))
	-- Ecken der Krone, einmal ausgerechnet
	local ring: { { Vector3 } }, fuss: { Vector3 }, spitzen: { Vector3 }, sitz: { Vector3 } = {}, {}, {}, {}
	for i = 1, 12 do ring[i] = { kreis(i / 12 * ZWEI, 0.74, 0), kreis((i + 1.04) / 12 * ZWEI, 0.74, 0) } end
	for i = 1, 8 do
		local a = i / 8 * ZWEI
		fuss[i], spitzen[i], sitz[i] = kreis(a, 0.74, 0.05), kreis(a, 0.94, if i % 2 == 0 then 0.86 else 0.62), kreis(a, 0.8, 0)
	end
	local HOCH = { { 0, 0 }, { 2, 0.05 }, { 4.7, 1.05 }, { 5.12, 1.2 }, { 5.4, -0.2, 1 }, { 5.62, 0.24, 2 }, { 5.86, -0.05, 1 }, { 6.02, 0.05, 2 }, { 6.2, 0 }, { 8, 0 } }
	local DREHT = { { 0, 0 }, { 2, 0.3 }, { 5.1, 5, 1 }, { 5.4, 5.8, 2 }, { 8, 6.2 } }
	local zeit, vor = 0, 0
	-- die Säulen ducken sich vor dem Aufschlag; dann steigt eine nach der anderen, von vorn nach beiden Seiten herum
	local function hoehe(a: number, i: number): number
		local s = zeit % KAISER
		local ruhe = 1.4 + 0.7 * sin(a * 3 - zeit * 1.7) + 0.3 * sin(zeit * 2.6 + a)
		local q = s - KROENT - 0.16 * abs((a + PI * 1.5) % ZWEI - PI)
		if s > KROENT and q > 0 then
			local auf = if q < 0.3 then 4.6 * (1 - (1 - q / 0.3) ^ 2) else 4.6 * (1 - weich((q - 0.4) / 1.3))
			return 0.3 + auf + (ruhe - 0.3) * weich((q - 0.6) / 1.2)
		end
		return ruhe + (0.3 - ruhe) * weich((s - 3.6) / 1.6)
	end
	w.immer(function(t)
		local s = t % KAISER
		zeit = t
		local kroent, spannt = A4.nach(s, KROENT, KAISER, 1.7), weich((s - 3) / 2.2) * (if s < KROENT then 1 else 0)
		if A4.faellig(vor, t, KAISER, KROENT) then
			w.stoss(muenzen, 34)
			w.stoss(stoss, 1)
			w.stoss(blinkt, 6)
		end
		vor = t
		w.leg(kraenze[1], CF(0, 3.3, 0) * W(0, t * 0.12 + 0.2 * A4.weiter(DREHT, t, KAISER), 0))
		w.leg(kraenze[2], CF(0, 3.3, 0) * W(0, -t * 0.22 - 0.3 * A4.weiter(DREHT, t, KAISER), 0))
		w.hell(kraenze[1], 0.9 - 0.4 * spannt + 0.9 * kroent)
		w.hell(kraenze[2], 0.75 + 0.15 * sin(t * 1.8) - 0.35 * spannt + 1.1 * kroent)
		-- nach dem Aufsetzen kippelt sie und kommt zur Ruhe
		local wackelt = if s > KROENT then 0.24 * math.exp(-2.6 * (s - KROENT)) * sin((s - KROENT) * 13) else 0
		local lage = CF(0, 5.95 + 0.08 * sin(t * 1.7) + A4.spur(HOCH, s), 0) * W(0.04 * sin(t * 1.1) + wackelt, t * 0.35 + A4.weiter(DREHT, t, KAISER), 0.04 * cos(t * 1.3) + wackelt * 0.6)
		w.setz(funkel, lage.Position)
		for i, x in reif do w.zieh(x, lage * ring[i][1], lage * ring[i][2]) end
		for i, x in zack do
			local spitze = lage * spitzen[i]
			w.zieh(x.s, lage * fuss[i], spitze)
			w.stark(x.s, 1 + 0.4 * spannt + 0.9 * kroent)
			w.setz(x.p, spitze)
			steine[i](lage * sitz[i], 0, 0)
		end
		licht(hoehe)
		w.leuchte(l, 0.85 + 0.08 * sin(t * 2.4) - 0.35 * spannt + 1.6 * kroent)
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
	-- scharf gezeichnete Blütenblätter: Sie sinken taumelnd, liegen am Boden, der Wind hebt sie in den Wirbel, das Aufblühen schleudert sie hinaus
	local WIRBEL = { { 0, 0 }, { 3, 0.2 }, { 5.6, 8.2, 1 }, { 7.2, 10.6, 2 }, { 9, 11 } }
	local wirbel = 0 -- einmal je Bild für alle Blätter
	w.immer(function(t) wirbel = A4.weiter(WIRBEL, t, ROSEN) end)
	for i = 1, 12 do
		local rang = if i <= 6 then 2 else 3
		local breit, lang = 0.24 + 0.1 * zuf(i, 21), 0.2 + 0.08 * zuf(i, 22)
		local ob = w.strahl({ b = "", f = { rot, C(255, 110, 126) }, breit = { breit, 0.05 }, h = 1.15, glut = 0.2, rang = rang })
		local un = w.strahl({ b = "", f = { C(170, 6, 34), rot }, breit = { 0.02, breit }, h = 1.1, glut = 0.2, rang = rang })
		-- Höhe und Abstand, gerechnet ab dem Aufblühen
		local y, liegt, hebt = 1.2 + 3.6 * (i * 5 % 12) / 12, 3.6 + 1.5 * zuf(i, 23), 6.2 + 1 * zuf(i, 24)
		local r = 1.9 + 1.5 * zuf(i, 25)
		local HOCH = { { 0, y }, { 0.6, y + 0.9 + 0.8 * zuf(i, 26), 2 }, { liegt, 0.15 }, { hebt, 0.15 }, { 8.5, y }, { 9, y } }
		local WEIT = { { 0, 1.45 }, { 0.7, 3.3 + 0.7 * zuf(i, 27), 2 }, { liegt, r }, { hebt, r }, { 8.4, 1.75 }, { 9, 1.45 } }
		local flach = (W(PI / 2, i, 0) * V(0, 1, 0)) * lang
		w.immer(function(t)
			local u = (t - ERBLUEHT) % ROSEN
			local hoch = A4.spur(HOCH, u)
			local luft = clamp((hoch - 0.15) * 1.4, 0, 1)
			local p = kreis(i * 2.4 + t * 0.12 + wirbel + 0.3 * luft * sin(t * 1.9 + i), A4.spur(WEIT, u) + 0.25 * luft * sin(t * 2.3 + i), hoch)
			local achse = if luft == 0 then flach else (W(PI / 2 + (sin(t * 2.7 + i) * 1.3 - PI / 2) * luft, i + 2.4 * luft * sin(t * 0.8 + i), cos(t * 2.1 + i * 2) * 1.3 * luft) * V(0, 1, 0)) * lang
			w.zieh(ob, p, p + achse)
			w.zieh(un, p - achse * 1.3, p)
		end)
	end
	-- vier Rosen kreisen in einer Spirale um den Körper, von jeder lösen sich Blätter; sie rücken eng zusammen und fahren beim Aufblühen auseinander
	local KREIST = { { 0, 0 }, { 3, 0.6 }, { 5.6, 6, 1 }, { 6.8, 8.6, 2 }, { 9, 9.2 } }
	local ENG = { { 0, 0 }, { 3, 0 }, { 5.3, 1 }, { 5.6, 1 }, { 6.1, -0.9, 2 }, { 7.8, 0 }, { 9, 0 } }
	local blaetter = {}
	for i = 1, 4 do
		local bluete = w.siegel({ breit = 1.35 + 0.35 * zuf(i, 3), f = rot, h = 1.3, schaut = 0, fein = 90, rang = if i <= 2 then 1 else 2, malen = function(st: Stift)
			st.schein(1, rot, 0.45)
			rose(st, 0, 0, 0.84, i)
		end })
		local p = w.punkt()
		blaetter[i] = w.quelle({ b = "schein", f = { hell, rot, tief }, r = 5, l = { 0.9, 1.6 }, v = { 0.2, 0.7 }, g = { 0.1, 0.3, 0.26, 0 }, gs = 0.3, d = { 0, 0, 0.1, 0.6 }, h = 1.2, glut = 0.35, wende = { 0.6, -0.4, 0.7, -0.6, 0.5 }, dreh = 190, auf = -1.6, streu = 90, an = p, rang = 2 })
		local function bahn(t: number): Vector3
			local s = t % ROSEN
			local eng = A4.spur(ENG, s)
			return kreis(t * 0.55 + A4.weiter(KREIST, t, ROSEN) + i * PI / 2, 2.35 + 0.2 * sin(t * 0.8 + i) - 0.8 * eng, 2.9 + (1.7 - 0.9 * max(0, eng)) * sin(t * 0.55 + i * PI / 2))
		end
		w.band({ f = { hell, rot, tief }, breit = 0.1, leben = 1.1, h = 1.5, d = { 0.1, 0.4, 1 }, rang = if i <= 2 then 2 else 3 }, bahn)
		w.immer(function(t)
			local o = bahn(t)
			w.leg(bluete, CF(o) * W(0, t * 0.5 + i + 0.8 * A4.weiter(KREIST, t, ROSEN), 0))
			w.hell(bluete, 1 + 0.8 * A4.nach(t % ROSEN, ERBLUEHT, ROSEN, 1.4))
			w.setz(p, o)
		end)
	end
	-- es regnet Blütenblätter
	local regen = w.quelle({ b = "schein", f = { rot, tief }, r = 30, l = { 1.7, 2.8 }, v = { 0, 0.5 }, g = { 0, 0.36, 0.34, 0 }, gs = 0.35, d = { 0, 0, 0, 0.5 }, h = 1.2, glut = 0.3, wende = { 0.6, -0.5, 0.7, -0.6, 0.5 }, dreh = 160, auf = -0.8, streu = 90, form = "Cylinder", mass = V(5.6, 2.2, 5.6), ort = V(0, 4.8, 0), rang = 1 })
	glitzern(w, { WEISS, hell }, 9, 0.5, 2.6)
	glimmen(w, { hell, rot }, 10, 5, 2.6, 0.1, 3)
	auftritt(w, hell, rot)
	w.umriss(rot, 0.5)
	-- das Aufblühen: Blätter fliegen nach allen Seiten, ein Ring läuft hinaus
	local wurf = w.quelle({ b = "schein", f = { hell, rot, tief }, r = 0, l = { 1.1, 2 }, v = { 5, 9 }, g = { 0.2, 0.4, 0.34, 0 }, gs = 0.35, d = { 0, 0, 0.1, 0.6 }, h = 1.4, glut = 0.35, wende = { 0.6, -0.5, 0.7, -0.6, 0.5 }, dreh = 200, auf = -2.2, bremse = 2.2, form = "Sphere", mass = V(1.6, 2.4, 1.6), ort = V(0, 3, 0), rang = 2 })
	local stoss = welle(w, { WEISS, rot }, 1.4, 10, 0, 0.85, 1.6)
	local lampe = w.licht(rot, 11, 0.9, V(0, 3, 0))
	local vor = 0
	w.immer(function(t)
		local s = t % ROSEN
		local blueht = A4.nach(s, ERBLUEHT, ROSEN, 2.2)
		if A4.faellig(vor, t, ROSEN, ERBLUEHT) then
			w.stoss(wurf, 34)
			w.stoss(stoss, 1)
			for _, b in blaetter do w.stoss(b, 5) end
		end
		vor = t
		w.leuchte(lampe, 0.9 + 0.08 * sin(t * 1.8) - 0.3 * weich((s - 3.4) / 2) * (if s < ERBLUEHT then 1 else 0) + 1.5 * blueht)
		w.menge(regen, 0.45 + 0.9 * blueht)
		w.leg(kranz, CF(0, 3.5, 0) * W(0, -t * 0.12 - 0.22 * A4.weiter(KREIST, t, ROSEN), 0))
		w.hell(kranz, 0.95 + 0.06 * sin(t * 1.8) - 0.25 * weich((s - 3.4) / 2) * (if s < ERBLUEHT then 1 else 0) + 0.8 * blueht)
	end)
end

BAU["Rubinsplitter"] = function(w: Bauer)
	local rot, rosa, tief = w.f[1], w.f[2], w.f[3]
	schein(w, { rot, tief }, 6.4, 0.26)
	fleck(w, { rot, tief }, 6.4, 0.44)
	BODEN["Rubinsplitter"](w)
	local ort = w.punkt(V(0, 2.9, 0))
	local splitt = w.quelle({ b = "funke", f = { WEISS, rosa, rot }, r = 0, l = { 0.4, 0.8 }, v = { 5, 10 }, g = { 0.5, 0.36, 0 }, d = { 0, 0, 1 }, h = 2.6, bremse = 3, dreh = 200, streu = 180, an = ort, rang = 2 })
	-- Splitter kreisen als Schild in zwei Ringen gegeneinander, rücken zitternd zusammen, bersten auseinander, stecken im Boden und reißen sich wieder los
	local N = 12
	local DREH = { { 0, 0 }, { 1.7, 1.3, 4 }, { 3.6, 5, 1 }, { 5.5, 5 }, { 7, 5.9 } }
	local einschlag = {}
	for i = 1, N do
		local k = kristall(w, C(255, 84, 104), if i % 2 == 0 then C(214, 6, 36) else C(150, 0, 28), 0.3 + 0.14 * zuf(i, 1), if i % 3 == 0 then 3 elseif i <= 4 then 1 else 2)
		local lang = 0.42 + 0.3 * zuf(i, 2)
		local oben = i % 2 == 0
		local ab, bis, los = rubinflug(i)
		local r, y, liegt = 2.05 + 0.2 * zuf(i, 32), if oben then 3.6 else 1.9, 2.6 + 0.75 * zuf(i, 33)
		local eng = if oben then 3.5 else 2.5
		local WEIT = { { 0, r }, { 1.7, r }, { 3.3, 1.5 }, { ab, 1.42 }, { ab + 0.42, 3.9, 2 }, { bis, liegt }, { los, liegt }, { los + 0.8, r, 3 }, { 7, r } }
		local HOCH = { { 0, y }, { 1.7, y }, { 3.3, eng }, { ab, eng }, { ab + 0.42, 4.3 + 1.1 * zuf(i, 34), 2 }, { bis, 0.42, 1 }, { los, 0.42 }, { los + 0.8, y, 3 }, { 7, y } }
		-- so weit kippt die Spitze nach außen: 0 = aufrecht, ein Viertelkreis = zeigt hinaus, fast ein halber = steckt kopfüber
		local KIPP = { { 0, 0.3 }, { 1.7, 0.3 }, { 3.3, 0 }, { ab, 0 }, { ab + 0.2, 1.45, 2 }, { bis, 2.8 }, { los, 2.8 }, { los + 0.8, 0.3, 3 }, { 7, 0.3 } }
		einschlag[i] = { bis = bis, r = liegt, a = 0 }
		w.immer(function(t)
			local s = t % RUBIN
			local ruhe = if s < ab or s > los + 0.8 then 1 - weich((s - 1.7) / 1.6) * (if s < ab then 1 else 0) else 0
			local zittert = if s < ab then weich((s - 2.4) / 1.1) * 0.05 else 0.05 * weich((s - los + 0.35) / 0.3) * (if s < los then 1 else 0)
			local a = i / N * ZWEI + A4.weiter(DREH, t, RUBIN) * (if oben then 1 else -0.8)
			einschlag[i].a = a
			local p = kreis(a, A4.spur(WEIT, s) + zittert * sin(t * 50 + i), A4.spur(HOCH, s) + ruhe * 0.25 * sin(s / RUBIN * ZWEI * 2 + i * 1.9))
			local kipp = A4.spur(KIPP, s) + zittert * 1.5 * sin(t * 57 + i * 2)
			-- durch die steckenden Splitter läuft ein Licht im Kreis
			local glanz = if s > bis and s < los then max(0, sin(s * 9 - i / N * ZWEI)) ^ 6 + 0.8 * A4.nach(s, bis, RUBIN, 0.4) else 0
			k(p, (V(0, cos(kipp), 0) + kreis(a, sin(kipp), 0)) * lang, 0.95 + 0.2 * sin(t * 3 + i * 1.4) + glanz + 1.1 * A4.nach(s, ab, RUBIN, 0.8))
		end)
	end
	local ring = welle(w, { WEISS, rot }, 1, 9, 0, 0.7, 1.6)
	glitzern(w, { WEISS, rosa }, 13, 0.6, 2.8)
	glimmen(w, { rosa, rot }, 14, 5, 3, 0.1, 3.4)
	auftritt(w, rosa, rot)
	w.umriss(rot, 0.35)
	local l = w.licht(rot, 11, 1.4)
	local vor = 0
	w.immer(function(t)
		local s = t % RUBIN
		if A4.faellig(vor, t, RUBIN, BIRST) then
			w.setz(ort, V(0, 2.9, 0))
			w.stoss(ring, 1)
			w.stoss(splitt, 22)
		end
		for _, x in einschlag do
			if A4.faellig(vor, t, RUBIN, x.bis) then
				w.setz(ort, kreis(x.a, x.r, 0.25))
				w.stoss(splitt, 4)
			end
		end
		vor = t
		w.leuchte(l, 0.85 + 0.1 * sin(t * 2.4) - 0.35 * weich((s - 1.7) / 1.8) * (if s < BIRST then 1 else 0) + 1.8 * A4.nach(s, BIRST, RUBIN, 1.1) + 0.6 * A4.nach(s, 4.72, RUBIN, 0.7))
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
	local EILT = { { 0, 0 }, { 2.7, 0 }, { 4.5, 9, 1 }, { 5.5, 12, 2 }, { 7, 12.6 } }
	local WEIT = { { 0, 2.35 }, { 2.8, 2.35 }, { 4.3, 0.3 }, { 4.7, 0.18 }, { 5.4, 2.7, 2 }, { 7, 2.35 } }
	local HOCH = { { 0, 2.9 }, { 2.6, 2.7 }, { 4.3, 6.2 }, { 4.7, 6.2 }, { 5.4, 0.3, 1 }, { 5.66, 1.7, 2 }, { 5.92, 0.3, 1 }, { 6.12, 0.85, 2 }, { 7, 2.9 } }
	local FREI = { { 0, 1 }, { 2.6, 1 }, { 3.9, 0 }, { 6, 0 }, { 7, 1 } }
	for i = 1, 3 do
		local x: any = { i = i, p = w.punkt(), spur = blitz(w, n, 0.1, C(255, 196, 200), C(255, 6, 28), if i == 1 then 1 else 2, true), neu = 0, zitter = {} }
		w.quelle({ b = "schein", f = { rot, tief }, r = 14, l = { 0.12, 0.2 }, g = { 1.5, 1.1 }, gs = 0.3, d = { 0.1, 0.3, 1 }, h = 1.5, glut = 0.7, an = x.p, fest = true, z = 0.1, rang = if i == 1 then 1 else 2 })
		w.quelle({ b = "funke", f = { C(255, 150, 158), rot }, r = 14, l = { 0.08, 0.14 }, g = { 1.15, 0.8 }, gs = 0.4, d = { 0, 0.4 }, h = 1.1, glut = 0.6, dreh = 360, an = x.p, fest = true, z = 0.3, rang = 2 })
		w.quelle({ b = "schein", f = { hell, rot, tief }, r = 26, l = { 0.2, 0.45 }, v = { 1, 4 }, g = { 0.14, 0.1, 0 }, d = { 0, 0, 1 }, h = 2.4, lang = { 1.4, 0.5 }, streu = 180, auf = -8, an = x.p, rang = 3 })
		x.bahn = function(t: number, frei: number, eilt: number): Vector3
			-- jede Kugel ein wenig nach der anderen
			local s = t % KUGELN
			local spaet = (t - (i - 1) * 0.06 * weich((s - 4.4) / 0.3) * weich((7 - s) * 1.2)) % KUGELN
			local a = t * 4.6 + 0.35 * frei * sin(t * 2.3 + i * 2) + eilt + i / 3 * ZWEI
			return kreis(a, A4.spur(WEIT, spaet), A4.spur(HOCH, spaet) + frei * (1.4 * sin(t * 2.3 + i * 2.1) + 0.4 * sin(t * 1.3 + i)))
		end
		table.insert(laeufer, x)
	end
	-- Einschläge: aus dem Boden hinauf in den Himmel
	local ort = w.punkt()
	local funken = w.quelle({ b = "schein", f = { WEISS, hell, rot }, r = 0, l = { 0.25, 0.6 }, v = { 6, 12 }, g = { 0.2, 0.14, 0 }, d = { 0, 0, 1 }, h = 5, lang = { 1.8, 0.6 }, streu = 60, auf = -20, an = ort, rang = 2 })
	local ring = w.quelle({ b = "reif", f = { WEISS, rot }, r = 0, l = { 0.45 }, g = { 0.4, 5 }, d = { 0, 0.2, 1 }, h = 3, flach = true, an = ort, rang = 2 })
	local m = if w.stufe >= 3 then 10 else 6
	local haupt, ast, ast2 = blitz(w, m, 0.17, C(255, 214, 214), C(255, 6, 28), 2, true), blitz(w, 4, 0.085, C(255, 196, 200), C(255, 6, 28), 3, true), blitz(w, 4, 0.085, C(255, 196, 200), C(255, 6, 28), 3, true)
	local arme: { any } = {}
	for i = 1, 4 do table.insert(arme, { b = blitz(w, 5, 0.06, C(255, 196, 200), C(255, 6, 28), 3, true), seit = -9 }) end
	-- Lichtnadeln schießen senkrecht hoch
	local nadeln = w.quelle({ b = "schein", f = { WEISS, rot, tief }, r = 30, l = { 0.3, 0.55 }, v = { 7, 13 }, g = { 0.09, 0.12, 0 }, d = { 0.4, 0.1, 1 }, h = 3.2, lang = { 5, 8 }, form = "Disc", mass = V(5.6, 0.1, 5.6), ort = V(0, 0.4, 0), rang = 2 })
	auftritt(w, hell, rot)
	w.umriss(rot, 0.25)
	local l = w.licht(rot, 12, 2)
	local vor, neu, knack = 0, 0, 0
	local von: Vector3, bis: Vector3 = V(0, 0, 0), V(0, 8, 0)
	local oben = V(0, 6.2, 0)
	local frei: { number }, eilt: { number } = {}, {}
	w.immer(function(t)
		for j = 1, n + 1 do
			local z = t - (j - 1) * 0.3 / n
			frei[j], eilt[j] = A4.spur(FREI, z % KUGELN), A4.weiter(EILT, z, KUGELN)
		end
		for _, x in laeufer do
			if t >= x.neu then
				x.neu = t + 0.045
				for j = 1, n + 1 do x.zitter[j] = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * (if j == 1 then 0 else 0.75) end
			end
			local weg = {}
			for j = 1, n + 1 do weg[j] = (x.bahn(t - (j - 1) * 0.3 / n, frei[j], eilt[j]) :: Vector3) + (x.zitter[j] :: Vector3) end
			x.spur(weg, 0.85 + 0.15 * sin(t * 40 + x.i))
			w.setz(x.p, weg[1])
		end
		local s = t % KUGELN
		local schlag, seit = A4.letzt(SCHLAEGE, s)
		local gross = schlag > 2
		local runde = floor(t / KUGELN) * 7 + schlag
		if schlag > 0 then
			local a = zuf(runde, 51) * ZWEI
			von = kreis(a, if gross then 2.3 else 1.7 + 0.7 * zuf(runde, 52), 0.05)
			bis = kreis(a + 0.7, if gross then 0.5 else 0.8 + 1.6 * zuf(runde, 53), 8.8)
		end
		for i, z in SCHLAEGE do
			if A4.faellig(vor, t, KUGELN, z) then
				w.setz(ort, von)
				w.stoss(funken, if i == 3 then 30 else 14)
				w.stoss(ring, 1)
				if i == 3 then w.stoss(nadeln, 26) end
			end
		end
		-- jede Kugel spritzt beim Aufprall
		for _, x in laeufer do
			if A4.faellig(vor, t, KUGELN, 5.4 + (x.i - 1) * 0.06) then
				w.setz(ort, x.bahn(t, frei[1], eilt[1]))
				w.stoss(funken, 9)
				w.stoss(ring, 1)
			end
		end
		vor = t
		local k = nachglut(seit)
		if k > 0 and (t >= neu or t < neu - 1) then
			neu = t + 0.05
			if gross then
				-- vom Boden durch die verschmolzene Kugel in den Himmel, zwei Äste greifen nach unten
				local weg, mitte = zacken(von, oben, m - floor(m * 0.4), 1), zacken(oben, bis, floor(m * 0.4), 1.3)
				for j = 2, #mitte do table.insert(weg, mitte[j]) end
				haupt(weg, k)
				local a = zuf(runde, 51) * ZWEI
				ast(zacken(oben, kreis(a + 2.1, 2.5, 0.05), 4, 1.1), k)
				ast2(zacken(oben, kreis(a + 4.2, 2.5, 0.05), 4, 1.1), k)
			else
				local weg = zacken(von, bis, m, 1.5)
				haupt(weg, k)
				local p: Vector3, q: Vector3 = weg[floor(m * 0.4) + 1], weg[floor(m * 0.65) + 1]
				ast(zacken(p, p + kreis(t * 9, 1.7, 1.3), 4, 0.7), k * 0.8)
				ast2(zacken(q, q + kreis(t * 9 + 2.6, 1.5, 1.1), 4, 0.7), k * 0.8)
			end
		else
			haupt(nil, k)
			ast(nil, k * 0.8)
			ast2(nil, k * 0.8)
		end
		-- Knistern am Körper: in Ruhe von Stelle zu Stelle, vor dem Einschlag hinauf zur Kugel
		local nr = A4.letzt(KNISTERN, s)
		if nr ~= knack then
			knack = nr
			local x = arme[nr % 4 + 1]
			if nr > 0 then
				local a = zuf(nr, 54) * ZWEI
				x.seit = t
				x.b(if s > 3.6 and s < ENTLADEN then zacken(kreis(a, 1.9, 0.4), oben, 5, 1.2) else zacken(kreis(a, 1.2, 0.8 + 3.4 * zuf(nr, 55)), kreis(a + 1.2, 1.45, 0.6 + 3.8 * zuf(nr, 56)), 5, 0.6), 1)
			end
		end
		for _, x in arme do x.b(nil, nachglut(t - x.seit)) end
		w.menge(nadeln, 0.6 - 0.45 * weich((s - 3) / 1.4) * (if s < ENTLADEN then 1 else 0) + 0.9 * A4.nach(s, ENTLADEN, KUGELN, 1.6))
		w.leuchte(l, 0.6 + 0.1 * sin(t * 23) - 0.2 * weich((s - 2.8) / 1.6) * (if s < ENTLADEN then 1 else 0) + (if gross then 1.6 else 0.6) * k + 1.3 * A4.nach(s, ENTLADEN, KUGELN, 1.3))
	end)
end

BAU["Vulkan"] = function(w: Bauer)
	local rot, gelb, tief = w.f[1], w.f[2], w.f[3]
	local hell = C(255, 236, 170)
	schein(w, { rot, tief }, 6.6, 0.24)
	fleck(w, { rot, tief }, 7.6, 0.55)
	local puls = BODEN["Vulkan"](w)
	-- Zuerst die Fontäne: Auf „Niedrig“ (sechs Schichten) und im Laden (270 Bilder) bleibt sonst nichts für sie übrig
	-- Lavafontäne hinter dem Rücken: Sie sprudelt immer (auf „Niedrig“ nur beim Ausbruch), beim Ausbruch bricht sie in zwei Stößen ganz heraus
	local schlund = w.punkt()
	w.setz(schlund, V(0, 0.3, 1.5))
	local saeule = w.strahl({ b = "schein", f = { C(255, 190, 90), C(255, 90, 24), rot }, breit = { 1.7, 3 }, h = 1.6, d = { 0.1 }, z = -1.6, rang = 2 })
	local fontaene = w.quelle({ b = "schein", f = { C(255, 206, 110), C(255, 110, 30), rot, tief }, r = if w.stufe >= 2 then 26 else 0, l = { 0.9, 1.35 }, v = { 10.5, 15.5 }, g = { 0.42, 0.4, 0.26, 0 }, gs = 0.4, d = { 0, 0, 0.1, 1 }, h = 1.7, glut = 0.6, lang = { 1.5, 0.5, 0.9 }, streu = 15, auf = -21, an = schlund, rang = 1 })
	w.quelle({ b = "schein", f = { C(255, 120, 40), rot, tief }, r = 18, l = { 0.4, 0.7 }, v = { 4, 7 }, g = { 1.1, 0.9, 0.2 }, gs = 0.3, d = { 0.45, 0.5, 1 }, h = 1.2, glut = 0.7, streu = 10, an = schlund, rang = 2 })
	-- Lavabrocken: Beim Ausbruch fliegen alle zugleich hoch und regnen herab. Nur so viele, wie es auch Schweife gibt, sonst spritzt es aus dem Nichts
	local BROCKEN = if w.still then 3 else ({ 1, 6, 9 })[w.stufe]
	local platsch = w.punkt()
	local spritzer = w.quelle({ b = "schein", f = { hell, gelb, rot }, r = 0, l = { 0.25, 0.5 }, v = { 2.5, 5.5 }, g = { 0.24, 0.16, 0 }, d = { 0, 0, 1 }, h = 2.6, streu = 65, auf = -16, an = platsch, rang = 2 })
	local pfuetze = w.quelle({ b = "schein", f = { gelb, rot, tief }, r = 0, l = { 0.7, 0.9 }, g = { 0.5, 1.5, 1.2 }, d = { 0.1, 0.3, 1 }, h = 1.6, flach = true, an = platsch, rang = 2 })
	for i = 1, BROCKEN do
		local dauer = 1.05 + 0.85 * zuf(i, 1) -- so lange fliegt er
		local ab = 0.05 + 0.4 * zuf(i, 2)
		local function flug(t: number): (number, number) -- Runde und Anteil der Flugbahn (über 1 = liegt schon)
			local s, _, _, r = vulkanzeit(t)
			return r, (s - ab) / dauer
		end
		local function bahn(t: number): (Vector3, number, number)
			local r, u = flug(t)
			local q = clamp(u, 0, 1)
			local a = i / BROCKEN * ZWEI + zuf(r, i) * 0.6
			return kreis(a, 0.7 + (1.7 + 1.5 * zuf(r, i + 30)) * q, 0.2 + (15 + 11 * zuf(r, i + 60)) * q * (1 - q)), r, if u <= 0 or u >= 1 then 0 else min(1, u * 12, (1 - u) * 14)
		end
		w.band({ f = { C(255, 170, 60), C(255, 78, 20), rot, tief }, breit = 0.36, leben = 0.5, h = 1.3, glut = 0.45, w = { 1, 0.7, 0.35, 0 }, d = { 0, 0.05, 0.3, 1 }, kopf = 0.66, kern = C(255, 128, 44), rang = if i <= 2 then 1 elseif i <= 6 then 2 else 3 }, bahn)
		local gelandet = -1
		w.immer(function(t)
			local r, u = flug(t)
			if u >= 1 and gelandet ~= r then
				if gelandet >= 0 and (u - 1) * dauer < 0.3 then -- nach einer Pause nichts nachholen
					local p = (bahn(t))
					w.setz(platsch, V(p.X, 0.12, p.Z))
					w.stoss(spritzer, 8)
					w.stoss(pfuetze, 1)
				end
				gelandet = r
			end
		end)
	end
	flammen(w, { hell, gelb, rot }, 5.8, 1.1, 0.34)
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
	-- Geysire brechen der Reihe nach rings um dich auf, immer schneller, bis alles hochgeht
	local spalt = w.punkt()
	local geysir = w.quelle({ b = "schein", f = { hell, C(255, 132, 36), rot, tief }, r = 0, l = { 0.45, 0.8 }, v = { 6, 10.5 }, g = { 0.4, 0.34, 0 }, gs = 0.4, d = { 0, 0, 0.2, 1 }, h = 2, glut = 0.7, lang = { 1.2, 0.5 }, streu = 9, auf = -20, an = spalt, rang = 2 })
	local loch = w.quelle({ b = "schein", f = { hell, rot, tief }, r = 0, l = { 0.6, 0.8 }, g = { 0.4, 1.7, 1 }, d = { 0, 0.3, 1 }, h = 2, flach = true, an = spalt, rang = 2 })
	local GEYSIR = { 1.9, 2.6, 3.2, 3.7, 4.1, 4.4, 4.65, 4.85, 5.02 }
	-- Aschewolke steigt nach dem Ausbruch auf
	local asche = w.quelle({ b = "rauch", f = { C(120, 40, 24), C(44, 30, 32), C(24, 20, 24) }, r = 0, l = { 1.3, 2 }, v = { 3, 5.5 }, g = { 1, 2.4, 3.2 }, gs = 0.3, d = { 0.6, 0.62, 0.82, 1 }, h = 1, glut = 0.12, dreh = 40, streu = 26, bremse = 1.4, z = -1.4, an = schlund, rang = 3 })
	local welleL = welle(w, { gelb, rot }, 1, 9.5, 0, 0.8, 1.7)
	local funken = glimmen(w, { hell, gelb, rot }, 22, 6, 5.5, 0.12, 4)
	auftritt(w, gelb, rot)
	w.umriss(rot, 0.3)
	local l = w.licht(C(255, 90, 40), 12, 1.6, V(0, 1.6, 0))
	local runde, stoesse, geysire = -1, 0, 0
	w.immer(function(t)
		local s, grollt, aus, r = vulkanzeit(t)
		if r ~= runde then
			stoesse, geysire = if runde < 0 or s > 0.3 then 2 else 0, 0 -- wer erst jetzt wieder hinsieht, hat den Ausbruch verpasst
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
		w.menge(fontaene, 1 - 0.9 * grollt) -- Stille vor dem Knall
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
			local bebt = 0.13 * grollt * sin(t * 44 + x.i * 2) - 0.6 * max(grollt, 1 - weich(s / 0.3)) -- der Vulkan holt Luft: Vor dem Knall zieht es alles zur Mitte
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
		local rang = if i <= 1 then 1 elseif i <= 4 then 2 else 3 -- „Niedrig“ hat sechs Schichten: Jede Fledermaus braucht zwei, eine halbe blinkt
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
		if st.klein then
			eck({ a[1] + nx * dick / 2, a[2] + ny * dick / 2 }, { a[1] - nx * dick / 2, a[2] - ny * dick / 2 }, b, knochen, 0)
			strich(a, b, dick * 0.3, saum)
			return
		end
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
		if st.klein ~= nil then return end -- im Laden fehlt der Platz: Die drei Farben der Haut reichen dort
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
		if not st.klein then
			strich(su, q4, 0.045, saum)
			strich(q4, f4, 0.045, saum)
			strich(s, q4, 0.03, saum, 0.5)
		end
		bein(s, e, 0.28, 0.2)
		bein(e, hand, 0.2, 0.18)
		if not st.klein then gelenk(e, 0.15, knochen) end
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
		if not st.klein then for _, l in { { f1, q1 }, { q1, f2 }, { f2, q2 }, { q2, f3 }, { f3, q3 }, { q3, f4 } } do strich(l[1], l[2], 0.045, saum) end end
		-- Adern in der Haut
		for _, q in if st.klein then {} else { q1, q2, q3 } do strich({ q[1] * 0.35, 2.1 + (q[2] - 2.1) * 0.35 }, { q[1] * 0.94, 2.1 + (q[2] - 2.1) * 0.94 }, 0.028, saum, 0.55) end
		bein(hand, f1, 0.24, 0.05)
		bein(hand, f2, 0.2)
		bein(hand, f3, 0.18)
		bein(hand, f4, 0.16)
		-- Kralle am Handgelenk und Spitzen an den Fingern
		eck({ -0.12, 2.05 }, { 0.16, 2.12 }, { -0.16, 2.78 }, C(255, 214, 180), 0)
		for _, f in if st.klein then {} else { f1, f2, f3 } do eck({ f[1] - 0.09, f[2] - 0.05 }, { f[1] - 0.03, f[2] + 0.1 }, { f[1] + 0.2, f[2] + 0.06 }, C(255, 214, 180), 0) end
		gelenk(hand, 0.17, knochen)
		if not st.klein then gelenk(hand, 0.08, saum) end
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
	BODEN["Dämonenschwingen"](w)
	fleck(w, { rot, tief }, 6.8, 0.5)
	-- Hörner
	local hoerner = {}
	for seite = -1, 1, 2 do
		table.insert(hoerner, { seite = seite, s = w.strahl({ b = "", f = { C(96, 4, 14), C(206, 14, 26), C(255, 150, 100) }, breit = { 0.72, 0.03 }, h = 1.1, glut = 0.1, teile = 14, rang = 2 }), kante = w.strahl({ b = "", f = { saum, C(255, 220, 180) }, breit = { 0.12, 0.01 }, h = 1.7, teile = 14, z = 0.1, rang = if w.still then 3 else 2 }) })
	end
	-- Schwanz mit Pfeilspitze
	local schwanz = w.strahl({ b = "", f = { knochen, C(150, 8, 18), rot }, breit = { 0.26, 0.1 }, h = 1.1, glut = 0.2, teile = 16, rang = 2 })
	local ader = w.strahl({ b = "", f = { saum }, breit = { 0.06, 0.03 }, h = 1.8, teile = 16, z = 0.08, rang = 3 })
	local pfeil = w.strahl({ b = "", f = { rot, C(255, 160, 110) }, breit = { 0.62, 0 }, h = 1.4, glut = 0.4, rang = 2 })
	-- Glut löst sich von den Flügeln, Flammen am Boden
	local staub = w.quelle({ b = "schein", f = { glut, rot, tief }, r = 26, l = { 0.6, 1.2 }, v = { 0.6, 2.2 }, g = { 0.26, 0.2, 0 }, gs = 0.5, d = { 0.1, 0.1, 1 }, h = 2.4, lang = { 0.3, 1 }, auf = 1.6, streu = 40, form = "Box", mass = V(7.6, 3.2, 1.2), ort = V(0, 4.2, 1.8), z = -0.4, rang = 2 })
	flammen(w, { C(255, 214, 150), glut, rot }, 5.4, 1.5, 0.45)
	-- was der Schlag aus dem Boden reißt
	local wurf = w.quelle({ b = "schein", f = { C(255, 226, 170), glut, rot }, r = 0, l = { 0.5, 1.1 }, v = { 6, 12 }, g = { 0.34, 0.24, 0 }, gs = 0.5, d = { 0, 0.05, 1 }, h = 3.2, lang = { 0.6, 1.2 }, bremse = 2.6, auf = -3, streu = 62, form = "Disc", rand = true, mass = V(3.2, 0.2, 3.2), ort = V(0, 0.4, 0), rang = 2 })
	local glueht = glimmen(w, { C(255, 214, 150), glut, rot }, 22, 5.6, 5, 0.12, 4)
	auftritt(w, glut, rot)
	w.umriss(rot, 0.2)
	local l = w.licht(rot, 12, 1.6, V(0, 3.8, 1.8))
	local druck = welle(w, { glut, rot }, 2, 7.5, 0, 0.7, 1.3)
	-- Arm nach hinten, Schulter nach oben, die äußere Hälfte faltet sich; sie hinkt dem Schlag nach und federt
	local ARM = { { 0, 0.52 }, { 1.5, 0.34 }, { 3, 0.56 }, { 4.15, 1.12 }, { 4.5, 1.2 }, { 4.74, 0.08 }, { 5.05, 0.22 }, { 5.52, 0.86 }, { 5.76, 0.16 }, { 6.5, 0.6, 3 }, { 8, 0.52 } }
	local HEBT = { { 0, 0.04 }, { 1.5, 0.12 }, { 3, 0.02 }, { 4.15, 0.5 }, { 4.5, 0.56 }, { 4.74, -0.24 }, { 5.05, -0.16 }, { 5.52, 0.3 }, { 5.76, -0.14 }, { 6.5, 0.08, 3 }, { 8, 0.04 } }
	local FALTE = { { 0, 0.5 }, { 1.5, 0.3 }, { 3, 0.6 }, { 4.1, 0.1 }, { 4.55, -0.04 }, { 4.74, 0.46 }, { 5.1, -0.14 }, { 5.5, 0.16 }, { 5.78, 0.44 }, { 6.05, 0.1 }, { 7, 0.56, 3 }, { 8, 0.5 } }
	local PEITSCHT = { { 0, 0 }, { 3.6, 0 }, { 4.5, -1.1 }, { 4.95, 1.15 }, { 5.55, -0.8 }, { 6.3, 0.5 }, { 8, 0 } }
	local vor = 0
	w.immer(function(t)
		local s = t % DAEMON
		local traf, zwei = A4.nach(s, SCHLAG, DAEMON, 1.2), A4.nach(s, NACHSCHLAG, DAEMON, 0.8)
		local spannt = weich((s - 3) / 1.4) * (if s < SCHLAG then 1 else 0)
		for i, z in { SCHLAG, NACHSCHLAG } do
			if A4.faellig(vor, t, DAEMON, z) then
				w.stoss(druck, 1)
				w.stoss(wurf, if i == 1 then 40 else 16)
				w.stoss(staub, if i == 1 then 24 else 10)
			end
		end
		vor = t
		w.menge(glueht, 1 - 0.7 * spannt + traf)
		local arm, hebt, falte = A4.spur(ARM, s), A4.spur(HEBT, s), A4.spur(FALTE, s)
		local bebt = 0.022 * weich((s - 3.7) / 0.6) * (if s < 4.5 then 1 else 0)
		local lage: CFrame = CF()
		for _, x in teile do
			if not x.hinten then -- die Rückseite liegt genau auf der Vorderseite
				local sw = arm + bebt * sin(t * 52 + x.seite) -- so weit schwingt der Arm nach hinten
				local rechts = V(x.seite * cos(sw), 0, sin(sw))
				lage = CF(x.seite * 0.5, 3.5 + 0.16 * hebt, 0.72) * W(0, 0, x.seite * hebt) * stehend(Vector3.zero, rechts, V(0, 1, 0))
				if x.teil == 2 then lage = lage * CF(1.6, 0, 0) * W(0, 0, x.seite * (falte + bebt * 1.6 * sin(t * 45))) end
				lage = lage * CF(FLUEGEL[x.teil].mx, 0, -FLUEGEL[x.teil].my)
			end
			w.leg(x.k, if x.hinten then lage * W(0, 0, PI) else lage)
			w.hell(x.k, 0.95 + 0.12 * spannt + 0.45 * traf + 0.2 * zwei)
		end
		for _, x in hoerner do
			local d = x.seite
			local von, nach = V(d * 0.52, 4.62, 0), V(d * 1.02, 6.15 + 0.04 * sin(t * 2), -0.35)
			local r0, r1 = V(d * 1.15, 0.25, 0.1), V(-d * 0.35, 1.15, -0.25)
			w.zieh(x.s, von, nach, r0, r1)
			w.zieh(x.kante, von, nach, r0, r1)
			w.stark(x.kante, 0.85 + 0.6 * spannt + 0.9 * traf)
		end
		local weh = 0.55 * sin(t * 1.9) + A4.spur(PEITSCHT, s)
		local von, ende = V(0, 1.9, 0.7), V(1.5 * weh, 1.1 + 0.35 * sin(t * 1.3), 2.9)
		local r0, r1 = V(-0.8 * weh, -1.3, 1.2), V(0.9 * weh, 1.1, 0.5)
		w.zieh(schwanz, von, ende, r0, r1)
		w.zieh(ader, von, ende, r0, r1)
		w.zieh(pfeil, ende - r1.Unit * 0.12, ende + r1.Unit * 0.62)
		w.leuchte(l, 0.9 + 0.1 * sin(t * 9) * sin(t * 5.3) - 0.35 * spannt + 1.7 * traf + 0.7 * zwei)
	end)
end

return { BAU = BAU, BODEN = BODEN }
