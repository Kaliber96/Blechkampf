--!strict
-- Auren, Bauanleitungen Teil 5: die neuen Auren aus Neuheiten.luau. Bisher: Himmelslaternen.
-- BODEN[Name](w) zeichnet den Kreis am Boden und gibt puls(k) zurück (kurz aufleuchten); BAU[Name](w) baut alles um den Körper.
local Werk = require(script.Parent.AuraWerk)
type Stift = Werk.Stift
type Bauer = Werk.Bauer
local C, V, CF, W = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, floor, max, min, clamp, PI, ZWEI = math.sin, math.cos, math.floor, math.max, math.min, math.clamp, math.pi, math.pi * 2
local WEISS = C(255, 255, 255)
local zuf, weich, kreis, misch, schein, fleck, glimmen, glitzern = Werk.zuf, Werk.weich, Werk.kreis, Werk.misch, Werk.schein, Werk.fleck, Werk.glimmen, Werk.glitzern
local ort, grund, lichtreif, bluetenkranz, perlen, striche = Werk.ort, Werk.grund, Werk.lichtreif, Werk.bluetenkranz, Werk.perlen, Werk.striche
local figur, HOEHE, lagen = Werk.figur, Werk.HOEHE, Werk.lagen

local BAU: { [string]: (Bauer) -> () } = {}
local BODEN: { [string]: (Bauer) -> (number) -> () } = {}

-- ---------- Himmelslaternen ----------
-- Runde (9 s): Hinter dir steigt eine große Laterne auf. Oben löst sie sich in Sternenregen auf, unten laufen Ringe über das Wasser.
local RUNDE, LOEST = 9, 5.6
local ZAHL, TEMPO = 6, 0.34 -- kleine Laternen und wie schnell sie kreisen
-- Wie lange die große sich schon aufgelöst hat (0 … RUNDE), und wie hell das gerade leuchtet
local function nach(t: number): number return (t - LOEST) % RUNDE end
local function nachhall(t: number, dauer: number): number
	return if t < LOEST then 0 else max(0, 1 - nach(t) / dauer) ^ 1.6
end
-- Eine Laterne aus Papier: oben rund, unten offen, innen brennt ein Licht
local function laterne(st: Stift, aussen: Color3, mitte: Color3, hell: Color3)
	st.schein(1, mitte, 0.45)
	for i, k in { 1, 0.68, 0.34 } do
		local f = if i == 1 then aussen elseif i == 2 then mitte else hell
		st.kapsel(0, 0.36, 1.12 * k, 0.6, 0, f, 0, 0)
		st.dreieck(-0.36 * k, -0.58, 0.36 * k, -0.58, -0.56 * k, 0.36, f)
		st.dreieck(0.36 * k, -0.58, 0.56 * k, 0.36, -0.56 * k, 0.36, f)
	end
	if not st.grob then
		local naht = misch(aussen, C(90, 20, 10), 0.45)
		for d = -1, 1, 2 do
			st.weg({ { d * 0.13, -0.56 }, { d * 0.2, 0.36 }, { d * 0.12, 0.62 } }, 0.02, naht)
			st.weg({ { d * 0.36, -0.58 }, { d * 0.56, 0.36 } }, 0.028, misch(aussen, hell, 0.55))
		end
		st.weg({ { -0.55, 0.36 }, { 0.55, 0.36 } }, 0.016, naht)
	end
	-- Rand der Öffnung und die Flamme
	st.kapsel(0, -0.6, 0.8, 0.09, 0, C(120, 48, 20), 0, 0)
	st.scheibe(0.4, { WEISS, hell, mitte }, { 0.05, 0.35, 1 }, 0, -0.34)
	st.blatt(0, -0.6, 0, -0.12, C(255, 190, 70), WEISS, 0)
end
BODEN["Himmelslaternen"] = function(w: Bauer): (number) -> ()
	local orange, hell, rot = w.f[1], w.f[2], w.f[3]
	local wasser, tief = C(40, 116, 170), C(4, 20, 44)
	local teich = w.siegel({ breit = 8, f = orange, h = 1.3, fein = 60, rang = 1, malen = function(st: Stift)
		grund(st, tief, wasser, 0.8)
		lichtreif(st, 0.955, 0.009, orange, hell)
		if not st.grob then
			striche(st, 72, 0.9, 0.925, 0.006, orange, 6, 0.87)
			-- stille Wellen: kurze Bögen, die nirgends einen ganzen Kreis bilden
			for i = 1, 26 do
				local a, r = zuf(i, 71) * ZWEI, 0.46 + 0.38 * zuf(i, 72)
				st.segment(0, 0, r, 0.006, misch(wasser, WEISS, 0.35), a, a + 0.25 + 0.5 * zuf(i, 73))
			end
		end
		-- Seerosenblätter mit ihrem Einschnitt
		for i = 0, 4 do
			local a = i / 5 * ZWEI + 0.35 * zuf(i, 74)
			local x, y = ort(a, 0.7)
			local g = 0.115 + 0.04 * zuf(i, 75)
			st.scheibe(g, { C(70, 170, 120), C(34, 118, 92), C(16, 74, 70) }, { 0, 0, 0 }, x, y, C(120, 220, 160), 0.008)
			if not st.grob then
				for k = 0, 4 do
					local b = a + 0.9 + k * 1.05
					st.linie(x, y, x + cos(b) * g * 0.86, y + sin(b) * g * 0.86, 0.005, C(110, 205, 150), 0.3)
				end
			end
			st.dreieck(x, y, x + cos(a) * g * 1.12 - sin(a) * g * 0.3, y + sin(a) * g * 1.12 + cos(a) * g * 0.3, x + cos(a) * g * 1.12 + sin(a) * g * 0.3, y + sin(a) * g * 1.12 - cos(a) * g * 0.3, tief)
		end
	end })
	-- die große Seerose unter den Füßen
	local rose = w.siegel({ breit = 4.6, f = orange, h = 1.45, fein = 72, rang = 2, malen = function(st: Stift)
		st.schein(1, rot, 0.6)
		bluetenkranz(st, 8, 0.2, 0.98, C(196, 40, 84), C(255, 168, 176), 0, C(255, 222, 214))
		bluetenkranz(st, 8, 0.14, 0.78, C(230, 70, 100), C(255, 206, 196), PI / 8, C(255, 236, 224))
		if not st.grob then bluetenkranz(st, 8, 0.08, 0.54, C(250, 120, 120), C(255, 236, 214), 0, WEISS) end
		st.scheibe(0.22, { WEISS, hell, orange }, { 0, 0, 0.1 })
		perlen(st, 10, 0.15, 0.018, orange, WEISS)
	end })
	-- Spiegelbilder der Laternen: Unter jeder liegt ihr Licht auf dem Wasser
	local spiegel = w.siegel({ breit = 8, f = orange, h = 1.5, fein = 40, rang = 2, gerade = true, malen = function(st: Stift)
		for i = 1, ZAHL do
			local x, y = ort(-i / ZAHL * ZWEI, 0.56)
			st.scheibe(0.2, { hell, orange, rot }, { 0.3, 0.6, 1 }, x, y)
			if not st.grob then
				for k = -2, 2 do st.linie(x - 0.07 + 0.012 * k * k, y + k * 0.045, x + 0.07 - 0.012 * k * k, y + k * 0.045, 0.012, hell, 0.25) end
			end
		end
	end })
	local setzen: { (number, number) -> () } = {}
	local ringe = w.siegel({ breit = 8, f = hell, h = 1.6, fein = 46, rang = 2, malen = function(st: Stift)
		setzen[1] = st.lichtwelle(0.96, orange, 0.5)
		for i = 2, 5 do setzen[i] = st.laufring(if i <= 3 then 0.012 else 0.007, if i <= 3 then hell else misch(wasser, WEISS, 0.5)) end
	end })
	w.stapel(teich, 1)
	w.stapel(spiegel, 2)
	w.stapel(rose, 3)
	w.stapel(ringe, 4)
	w.immer(function(t)
		local x, hall = nach(t), nachhall(t, 2)
		w.leg(teich, CF(0, HOEHE, 0) * W(0, 0.05 * t, 0))
		w.hell(teich, 0.92 + 0.05 * sin(t * 1.7) + 0.35 * hall)
		w.leg(spiegel, CF(0, HOEHE + 0.03, 0) * W(0, -TEMPO * t, 0))
		w.hell(spiegel, 0.75 + 0.14 * sin(t * 2.9) + 0.4 * hall)
		-- die Seerose dreht sich träge; fällt der Sternenregen, leuchtet sie auf
		w.leg(rose, CF(0, HOEHE + 0.05, 0) * W(0, -0.12 * t + 0.05 * sin(t * 0.9), 0))
		w.hell(rose, 0.9 + 0.08 * sin(t * 1.3) + 0.8 * hall)
		w.leg(ringe, CF(0, HOEHE + 0.07, 0))
		for i, setz in setzen do
			if i <= 3 then -- vom Sternenregen
				local u = (x - 0.45 - (if i == 3 then 0.35 else 0)) / 1.7
				local da = t > LOEST and u > 0 and u < 1
				setz(0.08 + 0.86 * (1 - (1 - clamp(u, 0, 1)) ^ 2), if da then 0.12 + 0.88 * u * u else 1)
			else -- immer wieder ein leiser Tropfen
				local u = ((t + (i - 4) * 1.9) % 3.8) / 3.2
				setz(0.3 + 0.62 * clamp(u, 0, 1), if u < 1 then 0.35 + 0.65 * u else 1)
			end
		end
	end)
	return lagen(w, {}, 8, orange)
end
BAU["Himmelslaternen"] = function(w: Bauer)
	local orange, hell, rot = w.f[1], w.f[2], w.f[3]
	schein(w, { orange, rot }, 6.6, 0.26)
	fleck(w, { orange, rot }, 6.4, 0.4)
	BODEN["Himmelslaternen"](w)
	-- kleine Laternen: Jede steigt vom Wasser auf, treibt um dich herum und verglimmt oben im Dunkeln
	local kleine: { any } = {}
	for i = 1, ZAHL do
		local satt = ({ orange, C(255, 112, 60), C(255, 196, 90) })[i % 3 + 1]
		local zeig = figur(w, 1.35 + 0.3 * zuf(i, 81), satt, 1.5, if i <= 2 then 1 elseif i <= 4 then 2 else 3, function(st: Stift) laterne(st, misch(satt, rot, 0.6), satt, misch(satt, hell, 0.75)) end)
		local p = w.punkt()
		w.quelle({ b = "schein", f = { hell, satt }, r = 5, l = { 0.3, 0.5 }, g = { 1.5, 1.7, 1.4 }, d = { 1, 0.72, 1 }, h = 1.4, an = p, fest = true, z = -0.3, rang = if i <= 3 then 2 else 3 })
		table.insert(kleine, { zeig = zeig, p = p, i = i, dauer = 8 + 2.4 * zuf(i, 82), ab = (i * 0.382) % 1 })
	end
	-- die große hinter dem Rücken
	local gross = figur(w, 3, orange, 1.7, 1, function(st: Stift) laterne(st, misch(orange, rot, 0.75), orange, hell) end)
	local ortGross = w.punkt()
	w.quelle({ b = "schein", f = { hell, orange }, r = 6, l = { 0.35, 0.55 }, g = { 3, 3.5, 3 }, d = { 1, 0.66, 1 }, h = 1.4, an = ortGross, fest = true, z = -0.5, rang = 2 })
	-- Sternenregen: Funken in Gold, die im Bogen fallen; dazu ein Ring aus Licht
	local regen = w.quelle({ b = "schein", f = { WEISS, hell, orange, rot }, r = 0, l = { 1.1, 2 }, v = { 2.6, 5.6 }, g = { 0.24, 0.2, 0.12, 0 }, gs = 0.4, d = { 0, 0, 0.1, 1 }, h = 3, lang = { 0.2, 0.9 }, streu = 180, auf = -5.4, bremse = 0.9, an = ortGross, rang = 1 })
	local sterne = w.quelle({ b = "funke", f = { WEISS, hell }, r = 0, l = { 0.7, 1.4 }, v = { 2, 4.6 }, g = { 0.2, 0.7, 0 }, gs = 0.4, d = { 0, 0, 0.5 }, h = 3, dreh = 90, streu = 180, auf = -3.6, bremse = 0.8, an = ortGross, rang = 2 })
	local ring = w.quelle({ b = "reif", f = { WEISS, orange }, r = 0, l = { 0.7 }, g = { 0.8, 5 }, d = { 0, 0.4, 1 }, h = 2, an = ortGross, rang = 2 })
	-- warme Luft: zwei goldene Bänder winden sich mit den Laternen hinauf
	for i = 0, 1 do
		w.band({ f = { hell, orange, rot }, breit = 0.09, leben = 1.1, h = 1.5, kopf = 0.4, kern = WEISS, rang = i + 2 }, function(t)
			local u = (t / 5.2 + i * 0.5) % 1
			return kreis(t * 1.25 + i * PI, 2.5 - 0.7 * u + 0.15 * sin(t * 1.7), 0.35 + 5.6 * u ^ 1.15), floor(t / 5.2 + i * 0.5), min(1, u * 7, (1 - u) * 5)
		end)
	end
	glimmen(w, { WEISS, hell, orange }, 16, 5.4, 1.5, 0.12, 3)
	glitzern(w, { WEISS, hell }, 7, 0.5, 2.4, 3)
	w.umriss(orange, 0.45)
	local l = w.licht(orange, 11, 1.2)
	local war = math.huge
	w.immer(function(t)
		for _, x in kleine do
			local i = x.i
			local u = (t / x.dauer + x.ab) % 1
			local wind = sin(t * 0.8 + i * 2.1)
			local p = kreis(i / ZAHL * ZWEI + TEMPO * t + 0.1 * wind, 2.3 + 0.3 * sin(t * 0.6 + i * 1.7) - 0.4 * u, 0.7 + 5.3 * u ^ 1.12 + 0.08 * sin(t * 2.1 + i))
			local davor = clamp(-p.Z / 1.5, 0, 1) * clamp(1.6 - math.abs(p.X), 0, 1) -- vor dem Körper wird sie blasser: Den Roboter soll man immer sehen
			local durch = max(1 - weich(u / 0.09), weich((u - 0.86) / 0.14), 0.4 * davor)
			x.zeig(p, durch, 7 * wind + 3 * sin(t * 1.9 + i), 0.08 * sin(t * 1.3 + i))
			w.setz(x.p, if durch < 0.6 then p + V(0, -0.1, 0) else V(0, -40, 0))
		end
		-- die große: hebt langsam ab, wird oben immer heller und löst sich auf
		local s = t % RUNDE
		local k = weich(s / (LOEST + 0.6)) * 1.04
		local p = V(0.5 * sin(t * 0.7), 1.5 + 4.6 * k, 1.9 - 0.5 * k)
		local da = s < LOEST
		gross(p, if da then 1 - weich(s / 0.8) else 1, 5 * sin(t * 1.1), 0.05 * sin(t * 1.4))
		if war < math.huge and floor((war - LOEST) / RUNDE) ~= floor((t - LOEST) / RUNDE) then
			w.stoss(regen, 40)
			w.stoss(sterne, 14)
			w.stoss(ring, 1)
		end
		war = t
		w.setz(ortGross, p) -- nach dem Auflösen bleibt der Punkt oben, bis unten die nächste anfängt
		w.leuchte(l, 0.8 + 0.1 * sin(t * 2.3) + 0.06 * sin(t * 7.1) + 1.2 * nachhall(t, 1.6))
	end)
end

return { BAU = BAU, BODEN = BODEN }
