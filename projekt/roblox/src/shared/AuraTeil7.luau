--!strict
-- Auren, Bauanleitungen Teil 7: die Auren aus dem Blech-Pass (Passmonat.luau). Bisher: Eisbruch.
-- BODEN[Name](w) zeichnet den Kreis am Boden und gibt puls(k) zurück (kurz aufleuchten); BAU[Name](w) baut alles um den Körper.
local Werk = require(script.Parent.AuraWerk)
type Stift = Werk.Stift
type Bauer = Werk.Bauer
local C, V, CF = Color3.fromRGB, Vector3.new, CFrame.new
local sin, cos, floor, max, clamp, ZWEI = math.sin, math.cos, math.floor, math.max, math.clamp, math.pi * 2
local WEISS = C(255, 255, 255)
local zuf, weich, kreis, misch, schein, fleck, nebel, glitzern, kristall = Werk.zuf, Werk.weich, Werk.kreis, Werk.misch, Werk.schein, Werk.fleck, Werk.nebel, Werk.glitzern, Werk.kristall
local ort, grund, lichtreif = Werk.ort, Werk.grund, Werk.lichtreif
local HOEHE, lagen = Werk.HOEHE, Werk.lagen

local BAU: { [string]: (Bauer) -> () } = {}
local BODEN: { [string]: (Bauer) -> (number) -> () } = {}

-- ---------- Eisbruch ----------
-- Runde (7 s): Das Eis unter dir reißt auf, aus den Spalten bricht Licht, Schollen heben sich rundum und sinken langsam wieder ein.
local RUNDE, BRICHT = 7, 0.9
local function nach(t: number): number return (t - BRICHT) % RUNDE end -- so lange ist der letzte Bruch her
-- 0 = eingesunken, 1 = ganz oben: schnell heraus, kurz schweben, langsam zurück
local function hub(a: number, versatz: number): number
	local x = a - versatz
	return if x < 0 then 0 else weich(x / 0.35) * (1 - weich((x - 2.6) / 2.4))
end
BODEN["Eisbruch"] = function(w: Bauer): (number) -> ()
	local hell, firn, tief = w.f[1], w.f[2], w.f[3]
	local NACHT = C(6, 26, 52)
	-- Die Platte aus Bruchstücken: drei Ringe unregelmäßiger Vielecke, dazwischen bleiben Spalten frei
	local RINGE = { { 0.12, 0.38, 6 }, { 0.4, 0.68, 10 }, { 0.7, 0.96, 14 } }
	local platte = w.siegel({ breit = 7.6, f = hell, h = 1.25, fein = 62, rang = 1, malen = function(st: Stift)
		grund(st, NACHT, tief, 0.85)
		for r, e in RINGE do
			if st.grob and r == 3 then continue end
			local n = e[3] :: number
			for i = 0, n - 1 do
				local saat = r * 40 + i
				local a0, a1 = (i + 0.06 + 0.18 * zuf(saat, 1)) / n * ZWEI + r * 0.4, (i + 0.94 - 0.12 * zuf(saat, 2)) / n * ZWEI + r * 0.4
				local innen, aussen = e[1] + 0.05 * zuf(saat, 3), e[2] - 0.06 * zuf(saat, 4)
				local x0, y0 = ort(a0, innen)
				local x1, y1 = ort(a1, innen + 0.02)
				local x2, y2 = ort(a1 - 0.03, aussen - 0.03)
				local x3, y3 = ort(a0 + 0.02, aussen)
				local satt = zuf(saat, 5)
				st.dreieck(x0, y0, x1, y1, x3, y3, misch(tief, hell, 0.25 + 0.35 * satt), 0.12)
				st.dreieck(x1, y1, x2, y2, x3, y3, misch(tief, hell, 0.42 + 0.4 * satt), 0.12)
				if not st.grob then
					st.weg({ { x3, y3 }, { x2, y2 }, { x1, y1 } }, 0.008, firn) -- die Bruchkante fängt das Licht
					local mx, my = ort((a0 + a1) / 2, (innen + aussen) / 2)
					st.linie(x3, y3, mx, my, 0.004, firn, 0.35)
				end
			end
		end
		lichtreif(st, 0.975, 0.007, hell, firn)
	end })
	-- Risse aus Licht, von der Mitte nach außen; sie leuchten auf, wenn das Eis bricht
	local risse = w.siegel({ breit = 7.6, f = hell, h = 2.2, fein = 54, rang = 2, malen = function(st: Stift)
		for i = 0, if st.grob then 4 else 8 do
			local a = (i + 0.4 * zuf(i, 21)) / 9 * ZWEI
			local l: { { number } } = {}
			for k = 0, 6 do
				local x, y = ort(a + (zuf(i * 9 + k, 22) - 0.5) * 0.3, 0.06 + 0.15 * k)
				table.insert(l, { x, y })
			end
			if not st.grob then st.weg(l, 0.036, hell, false) end
			st.weg(l, 0.014, WEISS, false)
		end
		st.scheibe(0.16, { WEISS, hell, hell }, { 0.1, 0.5, 1 })
	end })
	local setzen: { (number, number) -> () } = {}
	local ring = w.siegel({ breit = 7.6, f = firn, h = 1.6, fein = 40, rang = 2, malen = function(st: Stift)
		setzen[1] = st.lichtwelle(0.98, hell, 0.5)
		setzen[2] = st.laufring(0.012, firn)
	end })
	w.stapel(platte, 1)
	w.stapel(risse, 2)
	w.stapel(ring, 3)
	w.immer(function(t)
		local a = nach(t)
		local auf = if a < 0.1 then a / 0.1 else max(0, 1 - (a - 0.1) / 3) ^ 1.5
		w.leg(platte, CF(0, HOEHE, 0))
		w.hell(platte, 0.86 + 0.05 * sin(t * 1.5) + 0.35 * auf)
		w.leg(risse, CF(0, HOEHE + 0.035, 0))
		w.hell(risse, 0.14 + 0.06 * sin(t * 2.3) + 0.95 * auf)
		w.leg(ring, CF(0, HOEHE + 0.07, 0))
		local u = clamp(a / 0.9, 0, 1)
		for i, setz in setzen do setz(0.1 + 0.86 * (1 - (1 - u) ^ 2), if u < 1 then (if i == 1 then 0.25 else 0.05) + 0.75 * u * u else 1) end
	end)
	return lagen(w, {}, 7.6, hell)
end
BAU["Eisbruch"] = function(w: Bauer)
	local hell, firn, tief = w.f[1], w.f[2], w.f[3]
	schein(w, { hell, tief }, 5.8, 0.24)
	fleck(w, { hell, tief }, 6, 0.4)
	local puls = BODEN["Eisbruch"](w)
	-- Schollen: geschliffene Spitzen im Kreis, vorn niedriger, damit man den Roboter immer sieht
	local schollen: { { any } } = {}
	local ZAHL = 9
	for i = 1, ZAHL do
		local a = i / ZAHL * ZWEI + 0.3 * zuf(i, 31)
		local hinten = 0.5 + 0.5 * sin(a) -- 1 = hinter dem Rücken (+Z)
		local setze = kristall(w, if i % 3 == 0 then firn else hell, tief, 0.42 + 0.3 * zuf(i, 32), if i % 3 == 1 then 1 elseif i % 3 == 2 then 2 else 3)
		table.insert(schollen, { setze, a, 2.2 + 0.45 * zuf(i, 33), 0.55 + 0.55 * hinten + 0.25 * zuf(i, 34), 0.3 * zuf(i, 35), 0.9 + 1.5 * hinten })
	end
	nebel(w, { firn, hell }, 6, 0.3, 0.7, 2)
	-- Schnee, der langsam um dich herum fällt, und Splitter beim Bruch
	w.quelle({ b = "schein", f = { WEISS, firn }, r = 16, l = { 1.6, 2.6 }, v = { 0.2, 0.5 }, g = { 0, 0.12, 0.1, 0 }, gs = 0.4, d = { 0.3, 0, 0.2, 1 }, h = 2.4, auf = -1.1, streu = 180, form = "Disc", mass = V(5, 0.2, 5), ort = V(0, 5.2, 0), rang = 2 })
	local splitter = w.quelle({ b = "funke", f = { WEISS, hell }, r = 0, l = { 0.5, 1.1 }, v = { 4, 8 }, g = { 0.34, 0.24, 0 }, gs = 0.4, d = { 0, 0, 0.4, 1 }, h = 3, streu = 38, auf = -9, form = "Disc", mass = V(4.4, 0.2, 4.4), ort = V(0, 0.3, 0), rang = 2 })
	glitzern(w, { WEISS, firn }, 6, 0.46, 2.6, 3)
	w.umriss(hell, 0.45)
	local l = w.licht(hell, 10, 1)
	local war = math.huge
	w.immer(function(t)
		local a = nach(t)
		for _, e in schollen do
			local k = hub(a, e[5])
			local hoch, lehnt = e[4] :: number, 0.24 + 0.1 * (1 - k)
			local achse = V(cos(e[2]) * lehnt, 1, sin(e[2]) * lehnt).Unit * hoch
			-- eingesunken ragt nur die Spitze aus dem Boden
			local y = 0.1 - 0.72 * hoch + (e[6] :: number + 0.3) * k + (0.07 * sin(t * 1.6 + e[2] * 3)) * k
			e[1](kreis(e[2] + 0.05 * sin(t * 0.5), e[3] :: number, y), achse, 0.72 + 0.28 * k)
		end
		if war < math.huge and floor((war - BRICHT) / RUNDE) ~= floor((t - BRICHT) / RUNDE) then
			w.stoss(splitter, 34)
			puls(1)
		end
		war = t
		w.leuchte(l, 0.7 + 0.08 * sin(t * 2.1) + 1.1 * max(0, 1 - a / 1.6))
	end)
end

return { BAU = BAU, BODEN = BODEN }
