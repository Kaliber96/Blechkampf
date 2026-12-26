--!strict
-- Auren aus dem Laden (Namen, Nummern, Farben: Kaufteile.luau). Gleiches Werkzeug und gleiche Grenzen wie bei allen anderen (AuraTeil1 bis 4); nur Zierde.
-- BODEN[Name](w) zeichnet den Kreis am Boden und gibt puls(k) zurück (kurz aufleuchten); BAU[Name](w) baut alles um den Körper.
local Werk = require(script.Parent.AuraWerk)
type Stift = Werk.Stift
type Bauer = Werk.Bauer
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local METALL, NEON = Enum.Material.Metal, Enum.Material.Neon
local sin, cos, floor, max, min, clamp, abs, PI, ZWEI = math.sin, math.cos, math.floor, math.max, math.min, math.clamp, math.abs, math.pi, math.pi * 2
local WEISS = C(255, 255, 255)
local zuf, weich, kreis, misch, schein, fleck = Werk.zuf, Werk.weich, Werk.kreis, Werk.misch, Werk.schein, Werk.fleck
local ort, grund, lichtreif, striche, lagen, saeulen, HOEHE = Werk.ort, Werk.grund, Werk.lichtreif, Werk.striche, Werk.lagen, Werk.saeulen, Werk.HOEHE

local BAU: { [string]: (Bauer) -> () } = {}
local BODEN: { [string]: (Bauer) -> (number) -> () } = {}

-- ---------- Goldnieten (8,4 s) ----------
-- Acht schwere goldene Nieten kreisen auf zwei schrägen Bahnen, werden schnell und bremsen über ihren Löchern. Dann schlägt eine nach der anderen in den Ring am Boden ein:
-- Funken, Glut, und von Niete zu Niete schließt sich eine Naht aus Licht. Sitzt die letzte, steigt der Lichtvorhang. Danach drehen sie sich wieder heraus
local N = {}
N.ZAHL, N.LANG = 8, 8.4
N.LOCH, N.TIEF = 2.75, 0.2 -- Abstand der Löcher von der Mitte; so hoch sitzt eine eingeschlagene Niete
N.SCHLAG, N.TAKT, N.FALL = 4.35, 0.2, 0.27 -- erster Einschlag, Abstand der Schläge, Dauer des Falls
N.ZU = N.SCHLAG + (N.ZAHL - 1) * N.TAKT -- der letzte Einschlag
N.LOS = 6.75 -- ab hier drehen sie sich heraus
-- Winkel des Lochs i (1 … 8); die Schläge laufen im Kreis herum
function N.winkel(i: number): number return (i - 1) / N.ZAHL * ZWEI + 0.2 end
function N.schlagzeit(i: number): number return N.SCHLAG + (i - 1) * N.TAKT end
-- Wie tief steckt Niete i? 0 = frei, 1 = im Loch
function N.steckt(i: number, s: number): number
	local z = N.schlagzeit(i)
	if s < z - N.FALL then return 0 end
	if s < z then return ((s - z + N.FALL) / N.FALL) ^ 2 end
	return 1 - weich((s - N.LOS - (i - 1) * 0.05) / 0.62)
end
-- Lage der Niete i: Kopf nach außen, solange sie kreist; Kopf nach oben über dem Loch
function N.lage(i: number, t: number): (CFrame, number)
	local s = t % N.LANG
	local gerade = i % 2 == 0
	-- eine einzige Schwungbewegung vom Herausdrehen bis zum Bremsen: drei volle Runden, darum steht sie danach wieder genau über ihrem Loch
	local u = clamp(((s - N.LOS - 0.45) % N.LANG) / (N.LANG - N.LOS - 0.45 + 3.7), 0, 1)
	local a = N.winkel(i) + (if gerade then 1 else -1) * 3 * ZWEI * weich(u)
	local ueber = if s < N.LOS then weich((s - 3) / 0.75) else 1 - weich((s - N.LOS - 0.4) / 1)
	local r = (if gerade then 2.7 else 2.15) + (N.LOCH - (if gerade then 2.7 else 2.15)) * ueber
	local y = 2.95 + (if gerade then 1 else -1) * 1.05 * sin(a + 0.8) + 0.12 * sin(t * 1.9 + i * 2.3)
	y += (4.35 + 0.07 * sin(t * 3.1 + i) - y) * ueber
	-- vor dem Schlag holt sie aus und zittert
	local z = N.schlagzeit(i)
	if s < z - N.FALL and s > z - N.FALL - 0.3 then y += 0.34 * weich((s - z + N.FALL + 0.3) / 0.3) elseif s >= z - N.FALL and s < z then y += 0.34 end
	local tief = N.steckt(i, s)
	-- nach dem Aufschlag federt sie kaum sichtbar nach
	local nach = if s > z and s < z + 0.4 then 0.07 * math.exp(-9 * (s - z)) * abs(sin((s - z) * 22)) else 0
	y += (N.TIEF - y) * tief
	local kippt = PI / 2 * (1 - max(ueber, tief))
	return CF(kreis(a, r, y + nach)) * W(0, -a, 0) * W(0, 0, -kippt), a
end
-- War zwischen vor und t der Zeitpunkt z der Runde? Springt die Uhr, wird nichts nachgeholt
function N.war(vor: number, t: number, z: number): boolean
	return t > vor and t - vor < 0.5 and floor((t - z) / N.LANG) > floor((vor - z) / N.LANG)
end
-- Nachglühen 1 → 0 nach dem Zeitpunkt z
function N.nach(s: number, z: number, dauer: number): number
	local u = (s - z) % N.LANG / dauer
	return if u < 1 then (1 - u) * (1 - u) else 0
end
-- Ist der Ring geschlossen? 0 … 1
function N.zu(s: number): number return if s < N.ZU then 0 else 1 - weich((s - N.LOS) / 0.9) end

BODEN["Goldnieten"] = function(w: Bauer): (number) -> ()
	local gold, hell, tief = w.f[1], w.f[2], w.f[3]
	local AUSSEN = 3.6
	local loch = N.LOCH / AUSSEN
	-- gezeichnet ist nur der Grund: Gravur innen und außen und in jeder Fuge ein Lichtstrich. Die acht Platten darüber sind echtes Metall (siehe BAU)
	local ring = w.siegel({ breit = AUSSEN * 2, f = gold, h = 1.25, fein = 62, rang = 1, gerade = true, malen = function(st: Stift)
		grund(st, C(30, 17, 3), gold, 0.62)
		lichtreif(st, 0.945, 0.01, gold, hell)
		striche(st, 96, 0.955, 0.985, 0.005, misch(gold, hell, 0.3), 12, 0.92)
		lichtreif(st, 0.6, 0.008, gold, hell)
		striche(st, 64, 0.545, 0.575, 0.005, misch(gold, tief, 0.3), 8, 0.51)
		st.reif(0.49, 0.006, gold, 0.2)
		for i = 1, N.ZAHL do
			local x0, y0 = ort(-N.winkel(i) + PI / N.ZAHL, 0.62)
			local x1, y1 = ort(-N.winkel(i) + PI / N.ZAHL, 0.93)
			if not st.grob then st.linie(x0, y0, x1, y1, 0.06, gold, 0.62) end
			st.linie(x0, y0, x1, y1, 0.016, hell)
			if w.stufe < 2 then -- auf Niedrig sind die Platten nur gemalt (siehe BAU)
				local x, y = ort(-N.winkel(i), loch)
				st.segment(0, 0, loch, 0.2, C(196, 132, 34), -N.winkel(i) - 0.35, -N.winkel(i) + 0.35)
				st.reif(0.07, 0.02, C(255, 226, 150), 0, x, y)
			end
		end
	end })
	-- Glut um das Loch, in das gerade eine Niete eingeschlagen ist, und die Welle, die davon ausgeht
	local lauf: ((number, number) -> ())? = nil
	local glut = w.siegel({ breit = AUSSEN * 2, f = gold, h = 2, fein = 48, rang = 1, gerade = true, malen = function(st: Stift)
		local x, y = loch, 0
		st.schein(0.3, C(255, 170, 60), 0.1, x, y)
		st.reif(0.09, 0.026, WEISS, 0, x, y)
		st.segment(0, 0, 0.885, 0.022, WEISS, -0.36, 0.36)
		st.segment(0, 0, 0.625, 0.018, C(255, 226, 150), -0.36, 0.36)
	end })
	local kreiswelle = w.siegel({ breit = 9, f = gold, h = 1.8, fein = 40, rang = 2, malen = function(st: Stift) lauf = st.laufring(0.022, hell) end })
	w.stapel(ring, 1)
	w.stapel(glut, 2)
	w.stapel(kreiswelle, 3)
	local puls = lagen(w, {}, AUSSEN * 2, gold)
	w.immer(function(t)
		local s = t % N.LANG
		local zu = N.zu(s)
		local knall = N.nach(s, N.ZU, 1.1)
		w.leg(ring, CF(0, HOEHE, 0))
		w.hell(ring, 0.86 + 0.3 * zu + 0.55 * knall)
		local nr, seit = 0, 9
		for i = 1, N.ZAHL do
			local z = N.schlagzeit(i)
			if s >= z then nr, seit = i, s - z end
		end
		w.leg(glut, CF(0, HOEHE + 0.05, 0) * W(0, -N.winkel(max(1, nr)), 0))
		local g = if nr == 0 then 0 else 1.5 * max(0, 1 - seit / (if nr == N.ZAHL then 0.7 else 0.34))
		w.hell(glut, if g < 0.4 then 0 else g)
		w.leg(kreiswelle, CF(0, HOEHE + 0.08, 0))
		if lauf then
			local u = (s - N.ZU) / 0.8
			if u > 0 and u < 1 then lauf(0.3 + 0.68 * (1 - (1 - u) ^ 2), 0.1 + 0.9 * u * u) else lauf(0.3, 1) end
		end
	end)
	return puls
end

BAU["Goldnieten"] = function(w: Bauer)
	local gold, hell, tief = w.f[1], w.f[2], w.f[3]
	local GLUT = C(255, 150, 40)
	local hof = schein(w, { gold, C(214, 130, 20) }, 6, 0.24)
	if w.stufe < 2 then fleck(w, { gold, tief }, 6.4, 0.3) end
	local puls = BODEN["Goldnieten"](w)
	-- der Ring: acht lose Platten schweben knapp über dem Boden und wippen; jede liegt erst fest, wenn ihre Niete sitzt
	-- Auf Niedrig gibt es sie nur gemalt, und die Nieten sind Kopf und Kragen: sonst wäre sie dort die teuerste Aura von allen
	local einfach = w.stufe < 2
	local platten: { Werk.Gruppe } = {}
	for i = 1, if einfach then 0 else N.ZAHL do
		local h = w.hub()
		w.dran(h, "q", V(0.78, 0.1, 1.98), CF(), C(196, 132, 34), METALL)
		w.dran(h, "z", V(0.05, 0.5, 0.5), CF(0, 0.035, 0) * W(0, 0, PI / 2), C(46, 26, 6), METALL)
		if w.stufe >= 2 then
			w.dran(h, "q", V(0.12, 0.07, 1.84), CF(0.27, 0.05, 0), C(255, 214, 118), METALL) -- Zierleisten außen und innen
			w.dran(h, "q", V(0.08, 0.06, 1.7), CF(-0.3, 0.05, 0), C(255, 214, 118), METALL)
			for _, z in { -0.72, 0.72 } do w.dran(h, "e", V(0.17, 0.14, 0.17), CF(-0.01, 0.06, z), C(255, 226, 150), METALL) end
		end
		platten[i] = h
	end
	-- die Nieten: gewölbter Kopf mit Glanzlicht, glühender Kragen, Schaft mit Fase
	local nieten: { { h: Werk.Gruppe, schaft: Werk.Gruppe?, p: any, i: number } } = {}
	for i = 1, N.ZAHL do
		local h = w.hub()
		w.dran(h, "e", V(0.66, 0.5, 0.66), CF(0, 0.06, 0), C(255, 196, 66), METALL)
		w.dran(h, "z", V(0.1, 0.78, 0.78), CF(0, -0.04, 0) * W(0, 0, PI / 2), C(214, 146, 36), METALL)
		local schaft: Werk.Gruppe? = nil
		if not einfach then
			w.dran(h, "z", V(0.05, 0.6, 0.6), CF(0, -0.11, 0) * W(0, 0, PI / 2), C(255, 214, 110), NEON)
			local g = w.hub() -- eigene Gruppe: Eingeschlagen verschwindet er (im Menü gibt es keinen Boden, der ihn verdeckt)
			w.dran(g, "z", V(0.44, 0.34, 0.34), CF(0, -0.34, 0) * W(0, 0, PI / 2), C(232, 168, 52), METALL)
			w.dran(g, "z", V(0.1, 0.24, 0.24), CF(0, -0.6, 0) * W(0, 0, PI / 2), C(168, 108, 22), METALL)
			w.dran(h, "e", V(0.24, 0.06, 0.16), CF(-0.12, 0.29, -0.12) * W(-0.3, 0, 0.3), C(255, 250, 224), NEON, 0.1)
			schaft = g
		end
		local p = w.punkt(N.lage(i, 0).Position)
		-- weicher Schein um jede Niete und ein Lichtschweif, der ihrer Bahn folgt
		w.quelle({ b = "schein", f = { hell, gold }, r = 5, l = { 0.3, 0.45 }, g = { 1.15, 1.25, 1.1 }, d = { 1, 0.62, 1 }, h = 1.6, an = p, fest = true, z = -0.3, rang = if i <= 4 then 2 else 3 })
		w.band({ f = { hell, gold, tief }, breit = 0.3, leben = 0.36, h = 1.5, kopf = 0.4, d = { 0.25, 0.6, 1 }, w = { 1, 0.5, 0 }, rang = if i <= 2 then 1 elseif i <= 6 then 2 else 3 }, function(t) return N.lage(i, t).Position end)
		table.insert(nieten, { h = h, schaft = schaft, p = p, i = i })
	end
	-- die Naht: Licht springt von jeder eingeschlagenen Niete zur nächsten
	local naht = {}
	for i = 1, N.ZAHL do
		local a, b = N.winkel(i), N.winkel(i) + ZWEI / N.ZAHL
		local quer = N.LOCH * 0.265 -- Griffe des Bogens, damit er der Rundung folgt
		local z = w.strahl({ b = "", f = { WEISS, hell, WEISS }, breit = { 0.09 }, d = { 0.05, 0.2, 0.05 }, h = 2.2, teile = 8, rang = if i % 2 == 1 then 2 else 3 })
		table.insert(naht, { s = z, von = kreis(a, N.LOCH, 0.24), nach = kreis(b, N.LOCH, 0.24), da = V(-sin(a), 0, cos(a)) * quer, db = V(sin(b), 0, -cos(b)) * quer, i = i })
	end
	-- Funken und Glut beim Einschlag; ein Glanzlicht, wenn eine Niete vorn vorbeizieht
	local wo = w.punkt(V(0, 0.3, 0))
	local funken = w.quelle({ b = "schein", f = { WEISS, hell, GLUT }, r = 0, l = { 0.25, 0.6 }, v = { 3.5, 9 }, g = { 0.2, 0.13, 0 }, gs = 0.5, d = { 0, 0, 1 }, h = 5, lang = { 2, 0.6 }, streu = 62, auf = -20, bremse = 0.6, an = wo, rang = 1 })
	local blitz = w.quelle({ b = "schein", f = { WEISS, gold }, r = 0, l = { 0.16, 0.24 }, g = { 0.8, 2.6 }, d = { 0.1, 1 }, h = 3, an = wo, fest = true, rang = 2 })
	local vorn = w.punkt(V(0, 3, -2.7))
	local glanz = w.quelle({ b = "funke", f = { WEISS, hell }, r = 0, l = { 0.22, 0.32 }, g = { 0, 1.5, 0 }, d = { 0, 0, 0.4 }, h = 3.4, dreh = 60, an = vorn, fest = true, z = 0.6, rang = 2 })
	-- Goldstaub: in Ruhe wenig; sitzt die letzte Niete, reißt ihn der Vorhang mit nach oben
	w.quelle({ b = "schein", f = { hell, gold }, r = 10, l = { 1.2, 2.2 }, v = { 0.3, 1 }, g = { 0, 0.1, 0.08, 0 }, gs = 0.5, d = { 0 }, h = 3, auf = 0.4, streu = 30, form = "Disc", rand = true, mass = V(5.4, 0.1, 5.4), ort = V(0, 0.3, 0), rang = 3 })
	local steigt = w.quelle({ b = "schein", f = { WEISS, hell, gold }, r = 0, l = { 0.7, 1.3 }, v = { 3, 6.5 }, g = { 0.16, 0.12, 0 }, gs = 0.5, d = { 0, 0, 1 }, h = 4, lang = { 1.6, 0.8 }, streu = 5, bremse = 1.2, form = "Disc", rand = true, mass = V(5.6, 0.1, 5.6), ort = V(0, 0.4, 0), rang = 2 })
	local vorhang = saeulen(w, 12, N.LOCH, { hell, gold, tief }, 0.6, 1.4, 2)
	w.umriss(gold, 0.35)
	local licht = w.licht(gold, 11, 1.1, V(0, 2.6, 0))
	local vor, zeit = 0, 0
	-- Höhe des Lichtvorhangs an der Stelle a: läuft nach dem letzten Schlag einmal herum, steht kurz und sinkt
	local function hoehe(a: number, i: number): number
		local q = zeit - N.ZU - 0.03 * i
		if q < 0 or zeit > N.LOS + 0.8 then return 0.05 end
		local auf = if q < 0.35 then 1 - (1 - q / 0.35) ^ 2 else 1 - weich((q - 0.45) / 1.1)
		return 0.05 + auf * (3.4 + 1.1 * zuf(i, 5) + 0.3 * sin(a * 3 + zeit * 7))
	end
	local winkel: { number } = {}
	w.immer(function(t)
		local s = t % N.LANG
		zeit = s
		vorhang(hoehe)
		for _, n in nieten do
			local lage, a = N.lage(n.i, t)
			w.stell(n.h, lage)
			if n.schaft then
				w.stell(n.schaft, lage)
				w.blass(n.schaft, if N.steckt(n.i, s) > 0.86 then 1 else 0)
			end
			-- die Platte dazu: wippt frei, wird flach geschlagen, springt beim Herausdrehen wieder hoch
			local z = N.schlagzeit(n.i)
			local lose = if s < z then 1 else weich((s - N.LOS - (n.i - 1) * 0.05) / 0.5)
			local prellt = if s >= z and s < z + 0.35 then 0.05 * math.exp(-10 * (s - z)) * abs(sin((s - z) * 26)) else 0
			local pa = N.winkel(n.i)
			if platten[n.i] then w.stell(platten[n.i], CF(kreis(pa, N.LOCH, 0.09 + prellt + lose * (0.17 + 0.05 * sin(t * 1.8 + n.i * 1.7)))) * W(0, -pa, 0) * W(0.05 * lose * sin(t * 1.5 + n.i * 2.1), 0, 0.09 * lose * sin(t * 1.3 + n.i * 1.1))) end
			w.setz(n.p, lage.Position)
			-- vorn ist −Z: Dort fällt das Licht auf den Kopf
			local v = (a + PI / 2) % ZWEI
			local alt = winkel[n.i]
			if alt and abs(alt - v) > PI and s < 3.4 and t - vor < 0.2 and t > vor then
				w.setz(vorn, lage.Position)
				w.stoss(glanz, 1)
			end
			winkel[n.i] = v
			if N.war(vor, t, N.schlagzeit(n.i)) then
				w.setz(wo, kreis(N.winkel(n.i), N.LOCH, 0.3))
				w.stoss(funken, if n.i == N.ZAHL then 20 else 11)
				w.stoss(blitz, 1)
				if n.i == N.ZAHL then
					w.stoss(steigt, 40)
					puls(1)
				end
			end
		end
		local zu = N.zu(s)
		for _, z in naht do
			-- Naht i entsteht mit dem Schlag der nächsten Niete (die letzte schließt den Kreis) und wächst dorthin
			local ab = N.schlagzeit(min(N.ZAHL, z.i + 1))
			local k = if s < ab then 0 else weich((s - ab) / 0.12)
			local da = k * (1 - weich((s - N.LOS) / 0.4))
			w.zieh(z.s, z.von, z.nach, z.da, z.db)
			w.stark(z.s, da * (0.85 + 0.15 * sin(t * 9 - z.i * PI / 2) + 1.2 * N.nach(s, N.ZU, 0.8)))
		end
		local knall = N.nach(s, N.ZU, 1.2)
		w.stark(hof, 0.85 + 0.25 * zu + 0.6 * knall)
		local schlag = 0
		for i = 1, N.ZAHL do schlag = max(schlag, N.nach(s, N.schlagzeit(i), 0.3)) end
		w.leuchte(licht, 0.8 + 0.35 * sin(t * 1.7) * (1 - zu) + 0.7 * schlag + 1.5 * knall)
		vor = t
	end)
end

return { BAU = BAU, BODEN = BODEN }
