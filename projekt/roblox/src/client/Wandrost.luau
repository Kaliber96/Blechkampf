--!strict
-- Wandrost: Wandstile der Karten Containerhafen und Schrottplatz. Mauerwerk.luau sammelt sie ein; welche Karte welchen Stil benutzt, steht in ihrem Bild
-- (BildRost.luau: mauerwerk.stil).
-- rostHafen: Die Außenmauer ist eine Wand aus gestapelten Containern – Farbfelder, Rahmen, Sicken, Türen mit Riegelstangen, Rostnasen.
-- rostPlatz: Die Außenmauer ist aus alten Blechtafeln zusammengeflickt, davor Stahlträger, Reifen, Ketten, Rohre.
-- Nichts ragt weiter als 0,6 Studs von der Wand ab, und zwei Platten übereinander haben mindestens 0,006 Studs Abstand (sonst flimmert es).
local Wandbau = require(script.Parent.Wandbau)

local c = Color3.fromRGB
local METALL, HOLZ, BRETT, STOFF = Enum.Material.Metal, Enum.Material.Wood, Enum.Material.WoodPlanks, Enum.Material.Leather
local ROST = c(98, 70, 50)

type Rechteck = Wandbau.Rechteck

return function(w: Wandbau.Werkzeug, b: Wandbau.Bausteine): { [string]: Wandbau.Aussehen }
	local k, z = w.k, w.z
	local STAHL = c(134, 129, 120) -- wärmer als sonst: Der blaue Himmel färbt Metall hier ohnehin blau
	local function mal(f: Color3, x: number): Color3 return Color3.new(math.min(1, f.R * x), math.min(1, f.G * x), math.min(1, f.B * x)) end

	-- Ein Rechteck ohne alles, was davor hängt: lauter Stücke, die sich nicht überdecken
	local function reste(r: Rechteck, davor: { Rechteck }): { Rechteck }
		local da: { Rechteck } = { r }
		-- etwas Abstand zu dem, was davor hängt: Rahmen und Sicken enden genau dort, und zwei Kanten in einer Ebene flimmern
		local L = 0.055
		for _, h in davor do
			local neu: { Rechteck } = {}
			for _, f in da do
				local x0, y0, x1, y1 = f[1], f[2], f[3], f[4]
				local a, u, e, o = math.max(x0, h[1] - L), math.max(y0, h[2] - L), math.min(x1, h[3] + L), math.min(y1, h[4] + L)
				if a >= e or u >= o then
					table.insert(neu, f)
					continue
				end
				if a - x0 > 0.3 then table.insert(neu, { x0, y0, a, y1 }) end
				if x1 - e > 0.3 then table.insert(neu, { e, y0, x1, y1 }) end
				if u - y0 > 0.3 then table.insert(neu, { a, y0, e, u }) end
				if y1 - o > 0.3 then table.insert(neu, { a, o, e, y1 }) end
			end
			da = neu
		end
		return da
	end

	-- Was mit Luft dahinter vor der Wand hängt (Taue, Rohre), läuft einfach über dünne Teile hinweg. Sonst zerschnitte jedes Tau alle Sicken in Stummel
	local function dahinter(dick: number, tu: () -> ())
		local F = w.flaeche()
		local alle, eng: { Rechteck } = F.davor, {}
		for _, r in alle do
			if not r[9] or r[9] < dick + 0.012 then table.insert(eng, r) end
		end
		F.davor = eng
		tu()
		F.davor = alle
	end
	-- Leiste, die nur dort unterbrochen wird, wo sie selbst anstößt. Dicker als 0,2 Studs darf nichts sein, was über die ganze Wand läuft
	local function zug(quer: boolean, wo: number, breit: number, dick: number, f: Color3, mat: Enum.Material?, von: number?, bis: number?)
		dahinter(dick, function() w.linie(quer, wo, breit, dick, f, mat, von, bis) end)
	end

	-- Senkrechte Kanten je Wand merken: Zwei Teile, deren Seiten genau in einer Ebene liegen, flimmern. Wer später kommt, rückt ein Haar zur Seite
	local kanten: { [any]: { number } } = setmetatable({}, { __mode = "k" }) :: any
	local function rueck(x: number, breit: number): number
		local F: any = w.flaeche()
		local da = kanten[F] or {}
		kanten[F] = da
		for _ = 1, 12 do
			local nah = false
			for _, e in da do
				if math.abs(e - x - breit / 2) < 0.009 or math.abs(e - x + breit / 2) < 0.009 then
					nah = true
					break
				end
			end
			if not nah then break end
			x += 0.019
		end
		table.insert(da, x - breit / 2)
		table.insert(da, x + breit / 2)
		return x
	end

	-- Dasselbe für waagerechte Kanten: Containerrahmen melden ihre Höhen, was später davor hängt, weicht ein Haar nach unten aus
	local hoehen: { [any]: { number } } = setmetatable({}, { __mode = "k" }) :: any
	local function merkHoehe(...: number)
		local F: any = w.flaeche()
		hoehen[F] = hoehen[F] or {}
		for _, y in { ... } do table.insert(hoehen[F], y) end
	end
	local function tiefer(kante: number): number
		local d = 0
		for _, y in hoehen[w.flaeche() :: any] or {} do
			if math.abs(y - kante + d) < 0.009 then d += 0.02 end
		end
		return d
	end

	-- Rostnasen: laufen von einer Kante herunter, oben breit, unten dünn
	local function nasen(x0: number, x1: number, oben: number, unten: number, zahl: number, dick: number, grund: Color3)
		for i = 1, zahl do
			local x = x0 + (i - 0.5 + (z() - 0.5) * 0.7) * (x1 - x0) / zahl
			local l, breit = math.min(oben - unten, 0.9 + z() * z() * 3.6), 0.12 + z() * 0.22
			if l < 0.5 then continue end
			-- hängt oben etwas davor (Kopfleiste, Lampe), fängt die Nase darunter an
			local o0 = oben
			while oben - o0 < 1 and not w.frei(x - breit / 2, o0 - l, x + breit / 2, o0) do o0 -= 0.27 end
			if oben - o0 >= 1 or o0 - l < unten then continue end
			o0 -= 0.021 -- nicht genau auf der Höhe der Leiste, an der sie beginnt
			l += tiefer(o0 - l)
			local f = grund:Lerp(ROST, 0.34 + z() * 0.26)
			if l > 1.3 then k(rueck(x, breit), o0 - l * 0.28, breit, l * 0.56, dick, f, METALL) else breit *= 1.5 end
			k(rueck(x + (z() - 0.5) * 0.06, breit * 0.45), o0 - l / 2, breit * 0.45, l, dick - 0.009, f, METALL)
		end
	end

	-- Ein Container von der Seite (oder mit den Türen nach vorn). anstrich = nil: Die Wand hat die Farbe schon
	local TIEF, SICKE = 0.05, 0.12
	local function container0(x0: number, x1: number, y0: number, y1: number, f: Color3, anstrich: boolean, tuer: boolean)
		local F, viel = w.flaeche(), w.stufe() >= 3
		if anstrich then
			w.stoff("container")
			local r0: Rechteck = { x0 + 0.02, y0 + 0.02, x1 - 0.02, y1 - 0.02 }
			local stuecke: { Rechteck } = {}
			dahinter(TIEF, function() stuecke = reste(r0, F.davor) end)
			for _, r in stuecke do
				if viel or (r[3] - r[1]) * (r[4] - r[2]) > 6 then k((r[1] + r[3]) / 2, (r[2] + r[4]) / 2, r[3] - r[1], r[4] - r[2], TIEF, f, METALL) end
			end
			w.stoff(nil)
		end
		local rahmen = mal(f, 0.62)
		merkHoehe(y1, y1 - 0.4, y1 - 0.03, y0 + 0.03, y0 + 0.44)
		zug(true, y1 - 0.2, 0.4, 0.155, rahmen, METALL, x0 + 0.07, x1 - 0.07)
		if not viel then return end
		zug(true, y0 + 0.22, 0.44, 0.18, mal(rahmen, 0.85), METALL, x0 + 0.07, x1 - 0.07)
		for _, x in { x0 + 0.26, x1 - 0.26 } do
			rueck(x, 0.44) -- nur merken: Der Pfosten selbst bleibt in der Ecke
			zug(false, x, 0.44, 0.195, mal(rahmen, 0.93), METALL, y0 + 0.03, y1 - 0.03)
		end -- Eckpfosten
		local a, e, u, o = x0 + 0.56, x1 - 0.56, y0 + 0.46, y1 - 0.42
		if tuer then
			-- zwei Flügel, vier Riegelstangen mit Griffen
			local m = (a + e) / 2
			zug(false, m, 0.12, 0.165, mal(f, 0.4), METALL, u, o)
			for _, s in { -1, 1 } do
				for _, t in { 0.32, 0.72 } do
					local x = rueck(m + s * t * (e - a) / 2, 0.13)
					zug(false, x, 0.13, 0.187, mal(STAHL, 0.95), METALL, u - 0.2, o + 0.2)
					if w.frei(x - 0.4, u + 1.6, x + 0.4, u + 2.4) then
						k(rueck(x + s * 0.24, 0.7), u + 2, 0.7, 0.14, 0.2, mal(STAHL, 0.8), METALL)
						for _, h in { 0.57 } do k(rueck(x, 0.34), u + h, 0.34, 0.2, 0.2, mal(STAHL, 0.6), METALL) end
					end
				end
				for _, h in { 0.32, 0.68 } do zug(true, u + (o - u) * h, 0.16, 0.1, mal(f, 0.72), METALL, math.min(m + s * 0.2, m + s * (e - m)), math.max(m + s * 0.2, m + s * (e - m))) end
			end
		else
			-- Die Rippen zeigt der Stoff (BD_Rippenblech). Dazu zwei, drei Bleche, die später eingesetzt wurden: eine Spur weiter vorn und in anderem Ton
			w.kurz(1.3)
			w.stoff("sicke")
			for i = 1, math.floor((e - a) / 9 + z()) do
				local breit = 1.6 + z() * 2.2
				local x = a + breit / 2 + z() * math.max(0, e - a - breit)
				if w.frei(x - breit / 2, u, x + breit / 2, o) then k(rueck(x, breit), (u + o) / 2, breit, o - u - 0.04 - i * 0.05, SICKE - i * 0.02, mal(f, 0.84 + z() * 0.3), METALL) end
			end
			w.stoff(nil)
			w.kurz(0.5)
		end
		nasen(a, e, o + 0.02, u, math.floor((e - a) / (if not anstrich then 3.4 elseif y0 > 3 then 9 else 6) + z() * 1.2), 0.138, f)
		-- unten ist der Lack ab
		for _ = 1, if y0 < 3 then math.floor((e - a) / (if anstrich then 7 else 4) + z()) else 0 do
			local bb, hh = 0.8 + z() * 2.4, 0.2 + z() * 0.5
			if math.abs(hh - 0.635) < 0.02 then hh += 0.045 end -- nicht genau so hoch wie die Griffe der Türen
			local x = a + bb / 2 + z() * math.max(0, e - a - bb)
			local u0 = u
			while u0 - u < 1.2 and not w.frei(x - bb / 2, u0, x + bb / 2, u0 + hh + 0.035) do u0 += 0.23 end
			if u0 - u < 1.2 then
				w.stoff("rost")
				k(rueck(x, bb), u0 + hh / 2 + 0.035, bb, hh, 0.148, f:Lerp(c(112, 100, 84), 0.7), Enum.Material.CorrodedMetal)
				w.stoff(nil)
			end
		end
	end
	local function container(x0: number, x1: number, y0: number, y1: number, f: Color3, anstrich: boolean, tuer: boolean)
		dahinter(0.2, function() container0(x0, x1, y0, y1, f, anstrich, tuer) end)
	end
	local LACK = { c(144, 94, 76), c(104, 118, 114), c(154, 134, 98), c(140, 138, 130), c(106, 112, 118), c(150, 154, 144), c(98, 116, 114) }
	local function stapel(): ()
		local F = w.flaeche()
		local lang, u, o = F.x1 - F.x0, F.y0, F.y1
		local stock = math.max(1, math.floor((o - u) / 6.6 + 0.4))
		local rand = lang > 18 and o < 14.5 and u < 0.4 and o > 13 -- die Außenmauer: jeder Container bekommt seinen eigenen Lack
		-- ohne Schatten ist die Mauer heller: Dort dunkler lackieren, sonst verschwinden helle und rote Gegner davor
		local hell = if not rand then 0.95 elseif w.stufe() < 3 then 0.56 else 0.86
		local nr = math.floor(z() * 97)
		for s = 1, stock do
			local y0, y1 = u + (s - 1) * (o - u) / stock, u + s * (o - u) / stock
			local n = if not rand then math.max(1, math.floor(lang / 15 + 0.35)) elseif w.stufe() < 3 or z() < 0.6 then 1 else 2
			for i = 1, n do
				nr += 1 + math.floor(z() * 4)
				local f = if rand then LACK[1 + nr % #LACK] else F.farbe
				container(F.x0 + (i - 1) * lang / n, F.x0 + i * lang / n, y0, y1, mal(f, hell + z() * 0.1), rand, lang / n < 12 and z() < (if rand then 0.24 else 0.2))
			end
		end
	end

	-- ---------- Dinge, die davor hängen (alles dicker als die Sicken) ----------
	local function sperrholz(x: number, y: number, bb: number, h: number)
		local dreh = (z() - 0.5) * 0.07
		w.stoff("holz")
		k(x, y, bb - 0.3, h - 0.3, 0.2, c(150, 130, 104), BRETT, dreh)
		for _, s in { -0.36, 0.36 } do k(x, y + s * h, bb - 0.1, 0.34, 0.29, c(112, 94, 76), HOLZ, dreh + (z() - 0.5) * 0.03) end
		w.stoff(nil)
	end
	-- Plane: hängt an einer Stange, in Bahnen mit Falten, unten ungleich lang
	local FALTEN = { 0.225, 0.33, 0.255, 0.345, 0.285, 0.36 }
	local function plane(farben: { Color3 }): Wandbau.Malt
		return function(x: number, y: number, bb: number, h: number)
			local f: Color3 = w.wahl(farben)
			local n = math.max(3, math.floor(bb / 0.62))
			local oben, breit = y + h / 2 - 0.2, (bb - 0.2) / n
			w.liegt(oben, x - bb / 2, x + bb / 2, 0.16, mal(STAHL, 0.6), METALL, 0.3)
			for i = 1, n do
				local l = (h - 0.5) * (0.82 + 0.18 * math.sin(i * 1.7 + x))
				l += tiefer(oben - l - 0.017 - (i % 2) * 0.03)
				k(rueck(x - bb / 2 + 0.1 + (i - 0.5) * breit, breit + 0.02), oben - l / 2 - 0.017 - (i % 2) * 0.03, breit + 0.02, l, FALTEN[1 + i % 6], mal(f, 0.9 + (i % 2) * 0.12 + z() * 0.05), STOFF)
			end
		end
	end
	local function ketten(x: number, y: number, bb: number, h: number)
		local oben = y + h / 2 - 0.3
		k(x, oben, bb - 0.3, 0.3, 0.34, mal(STAHL, 0.5), METALL)
		for i = 1, 3 do
			local px, l = x + (i - 2) * (bb - 0.9) / 2, math.min(h * (0.45 + z() * 0.45), h - 1.2)
			for j = 0, math.floor(l / 0.42) do k(px, oben - 0.3 - j * 0.42, if j % 2 == 0 then 0.26 else 0.1, 0.44, if j % 2 == 0 then 0.09 else 0.24, mal(ROST, 0.8 + (j % 2) * 0.3), METALL, nil, if j % 2 == 0 then 0.24 else 0.165) end
			k(px, oben - 0.3 - l - 0.2, 0.4, 0.34, 0.3, mal(ROST, 0.7), METALL, 0.5, 0.15)
		end
	end
	-- Schlauch oder Tau, aufgeschossen an einem Haken
	local function schlauch(x: number, y: number, bb: number, h: number)
		local r = math.min(bb, h) / 2 - 0.25
		k(x, y + r * 0.7 - tiefer(y + r * 0.7 + 0.25), 0.3, 0.5, 0.5, mal(STAHL, 0.6), METALL)
		w.ring(x, y, r, 0.24, 0.24, c(112, 98, 76), 10, STOFF, 0.17)
		w.ring(x + 0.05, y - 0.1, r - 0.28, 0.22, 0.2, c(92, 80, 62), 9, STOFF, 0.18)
	end
	-- ---------- Schrottplatz: geflickte Blechwand ----------
	-- Tafeln in ungleichen Breiten, jede in ihrem Lack (auf 24 Studs nur drei Töne, sonst wirkt die Wand wie ein Flickenteppich), abwechselnd weiter vorn: So wirft jede Kante eine Linie
	local TAFEL = { c(150, 124, 108), c(150, 142, 128), c(134, 138, 124), c(160, 146, 122), c(142, 132, 122), c(142, 114, 100), c(136, 138, 136), c(152, 140, 124) }
	local function flickwand()
		local F, viel = w.flaeche(), w.stufe() >= 3
		local u, o, lang = F.y0, F.y1, F.x1 - F.x0
		local rand = lang > 18 and o > 13 and o < 14.5 and u < 0.4
		local reihe = 0
		local y = u
		while y < o - 0.6 do
			reihe += 1
			local hoch = math.min(o - y, (if not viel then 6 elseif rand then 3.9 else 3.2) + z() * 1.6)
			if o - y - hoch < 1.4 then hoch = o - y end
			local x = F.x0
			local nr = math.floor(z() * 97)
			while x < F.x1 - 0.3 do
				local breit = math.min(F.x1 - x, (if viel then 4 else 11) + z() * (if viel then 5 else 4))
				if F.x1 - x - breit < 1.6 then breit = F.x1 - x end
				nr += 1
				-- drinnen im Feld bleibt mehr von der Wand stehen
				if rand or z() < 0.4 then
					local f = if rand then TAFEL[1 + (math.floor((x - F.x0) / 24) * 2 + (nr + reihe) % 3) % #TAFEL] else F.farbe:Lerp(TAFEL[1 + nr % #TAFEL], 0.45)
					f = mal(f, 0.9 + z() * 0.2)
					local dick = 0.04 + ((nr + reihe * 2) % 4) * 0.034
					w.stoff(if rand and nr % 3 == 0 then "rost" else "tafel") -- (an den Häusern im Feld keine Rosttafeln: Davor verschwanden rote Roboter)
					for _, r in reste({ x + 0.045, y + 0.03, x + breit - 0.03, math.min(y + hoch - 0.03, if rand then o - 0.46 else o) }, F.davor) do
						if not viel and (r[3] - r[1]) * (r[4] - r[2]) < 6 then continue end
						merkHoehe(r[2], r[4])
						k(rueck((r[1] + r[3]) / 2, r[3] - r[1]), (r[2] + r[4]) / 2, r[3] - r[1], r[4] - r[2], dick, f, METALL)
					end
					w.stoff(nil)
					if viel and breit > 2 then
						if z() < 0.4 then nasen(x + 0.3, x + breit - 0.3, y + hoch - 0.06, y + 0.1, 1 + math.floor(breit / 5), dick + 0.017, f) end
						-- Schrauben an der Oberkante
						if y < 3 then
							for i = 0, 1 do
								local sx = x + 0.35 + i * (breit - 0.7)
								if w.frei(sx - 0.1, y + hoch - 0.5, sx + 0.1, y + hoch - 0.3) then k(sx, y + hoch - 0.4, 0.16, 0.16, dick + 0.04, mal(f, 0.55), METALL, 0.6) end
							end
						end
					end
				end
				x += breit
			end
			y += hoch
		end
		if not rand then return end
		-- Träger halten die Tafeln
		w.spalten(if viel then 11.5 else 23, function(px: number)
			zug(false, px, 0.62, 0.193, c(96, 78, 64), METALL, u + 0.08, o - 0.08)
		end)
		zug(true, o - 0.26, 0.42, 0.2, c(102, 84, 70), METALL)
		if viel then zug(true, u + 0.35, 0.6, 0.166, c(82, 70, 60), METALL) end
	end
	-- Autoreifen, übereinander aufgehängt
	local function reifen(x: number, y: number, _bb: number, h: number)
		local n = math.clamp(math.floor(h / 1.9), 1, 3)
		for i = 1, n do
			local yy, xx = y + h / 2 - 1 - (i - 1) * 1.86, x + (z() - 0.5) * 0.3
			w.rund(xx, yy, 1.86, 0.34, c(54, 52, 50), Enum.Material.Rubber, 0.05)
			w.rund(xx, yy, 1.02, 0.365, c(116, 92, 74), Enum.Material.CorrodedMetal, 0.05)
			w.rund(xx, yy, 0.4, 0.39, c(60, 52, 46), METALL, 0.05)
		end
	end
	-- Verbeulte Motorhaube oder Wagentür als Flicken
	local function haube(x: number, y: number, bb: number, h: number)
		local f: Color3 = w.wahl({ c(150, 74, 56), c(92, 108, 118), c(160, 132, 84), c(128, 128, 120) })
		local b0, h0, dreh = math.min(bb, 4.4) - 0.3, math.min(h, 3.2) - 0.3, (z() - 0.5) * 0.16
		w.stoff("rost")
		k(x, y, b0, h0, 0.24, f, METALL, dreh)
		w.stoff(nil)
		k(x, y + h0 * 0.08, b0 * 0.62, h0 * 0.6, 0.3, mal(f, 0.86), METALL, dreh)
		k(x, y - h0 * 0.36, b0 * 0.9, 0.14, 0.33, mal(f, 0.66), METALL, dreh)
	end
	local LEUCHTE: Wandbau.Ding = { n = "leuchte", f = b.leuchte(), b = 1.1, h = 1.6, B = 1.4, H = 2, oft = 0.8 }
	local function tuer(farben: { Color3 }): Wandbau.Ding return { n = "stahltuer", f = b.stahltuer(farben), b = 3.5, h = 6.3, B = 3.5, H = 6.5, boden = true, oft = 1.1 } end

	local luefter = table.clone(w.dinge.luefter)
	luefter.f = function(x: number, y: number, bb: number, h: number) w.dinge.luefter.f(x + 0.04, y, bb, h) end

	return {
		rostHafen = {
			welt = { linien = stapel, dinge = { tuer({ c(108, 112, 108), c(124, 82, 66), c(96, 108, 112) }), LEUCHTE,
				{ n = "plane", f = plane({ c(98, 110, 104), c(94, 101, 108), c(128, 118, 98) }), b = 3, h = 3, B = 5.4, H = 5.6, oft = 1 },
				{ n = "ketten", f = ketten, b = 2, h = 3.4, B = 2.6, H = 5.4, oft = 0.9 },
				{ n = "schlauch", f = schlauch, b = 2.4, h = 2.4, B = 2.8, H = 2.8, oft = 0.8 } } },
			-- Holzhäuser: Bretter zeigt der Stoff. Dazu ein vernageltes Fenster, eine Lampe, Netz und Tau
			haus = { linien = function() end, dinge = { LEUCHTE,
				{ n = "sperrholz", f = sperrholz, b = 2.2, h = 2.2, B = 3.4, H = 3, oft = 1 },
				{ n = "schlauch", f = schlauch, b = 2.2, h = 2.2, B = 2.4, H = 2.4, oft = 0.7 },
				{ n = "fallrohr", f = w.malt.fallrohr, b = 1.1, h = 5, B = 1.1, H = 99, oft = 0.8 } } },
		},
		rostPlatz = {
			kanten = true,
			welt = { linien = function() dahinter(0.2, flickwand) end, dinge = { luefter, w.dinge.schaltkasten, LEUCHTE,
				tuer({ c(124, 86, 66), c(112, 110, 94), c(136, 116, 86) }),
				{ n = "reifen", f = reifen, b = 2.1, h = 2.2, B = 2.4, H = 6, oft = 1 },
				{ n = "haube", f = haube, b = 3, h = 2.6, B = 4.6, H = 3.4, oft = 1 },
				{ n = "ketten", f = ketten, b = 2, h = 3.4, B = 2.6, H = 5.4, oft = 0.8 },
				{ n = "rohre", f = b.steigrohre({ c(132, 122, 108), c(124, 78, 56), c(104, 96, 86) }, c(134, 66, 50)), b = 1.9, h = 4.6, B = 3, H = 99, oft = 0.9 },
				{ n = "plane", f = plane({ c(120, 108, 84), c(94, 100, 86) }), b = 3, h = 3, B = 5, H = 4.6, oft = 0.6 } } },
			haus = { linien = function() end, dinge = { LEUCHTE, { n = "sperrholz", f = sperrholz, b = 2.2, h = 2.2, B = 3.4, H = 3, oft = 1 } } },
		},
	}
end
