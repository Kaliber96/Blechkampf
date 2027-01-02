--!strict
-- Wandlava: Wandstile der Karten Lavagrube (lavaGiesserei) und Vulkankrater (lavaKrater). Mauerwerk.luau sammelt sie ein; welche Karte welchen Stil benutzt, steht in ihrem Bild
-- (BildLava.luau: mauerwerk.stil). Bausteine und Werkzeug: Wandbau.luau.
-- Nichts ragt weiter als 0,6 Studs von der Wand ab, und zwei Platten übereinander brauchen mindestens 0,006 Studs Abstand (sonst flimmert es). Glut nie als gezackte Linie: Das sähe aus
-- wie ein Blitz oder eine Kralle. Keine Zeichen, keine Schrift.
local Wandbau = require(script.Parent.Wandbau)

local c = Color3.fromRGB
local M = Enum.Material
local GLATT, NEON, METALL, ROST, ZIEGEL, FELS, SCHLACKE, SAND = M.SmoothPlastic, M.Neon, M.Metal, M.CorrodedMetal, M.Brick, M.Rock, M.Slate, M.Sand

return function(w: Wandbau.Werkzeug, b: Wandbau.Bausteine): { [string]: Wandbau.Aussehen }
	local k, z, dunkler, heller = w.k, w.z, w.dunkler, w.heller
	local function voll(): boolean return w.stufe() >= 3 end
	-- Mitte eines gedrehten Teils so, dass es in seinem Platz bleibt (halb = halbe Breite des Platzes, g = Größe des Teils)
	local function drin(wo: number, mitte: number, halb: number, g: number): number
		local weg = math.max(0, halb - g * 0.62)
		return math.clamp(wo, mitte - weg, mitte + weg)
	end
	local GLUT = c(255, 126, 44)

	-- ---------- Lavagrube: Gießerei ----------
	local STAHL, DUNKEL, KUPFER, WARN = c(140, 128, 114), c(92, 82, 74), c(170, 108, 74), c(184, 146, 80)
	-- Ofenklappe: genietete Tür in einem Rahmen, im Spalt steht die Glut, darüber eine Haube und Ruß
	local function ofenklappe(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 3.8) - 0.5, math.min(hh, 5) - 0.9
		y -= 0.2
		if voll() then k(x, y + H / 2 + 0.34, B * 0.7, 0.6, 0.02, dunkler(w.flaeche().farbe, 0.34), GLATT) end
		w.stoff("traeger")
		k(x, y, B, H, 0.17, STAHL, ROST)
		w.stoff("platte")
		local breit = (B - 0.7) / 2
		for i, s in { -1, 1 } do k(x + s * (breit / 2 + 0.09), y, breit, H - 0.5, 0.25 + i * 0.01, c(150, 98, 76), ROST) end
		w.stoff(nil)
		k(x, y, 0.17, math.min(H - 0.56, 2.9), 0.2, GLUT, NEON)
		k(x, y + H / 2 + 0.08, B + 0.2, 0.18, 0.5, DUNKEL, METALL)
		for _, s in { -1, 1 } do k(x + s * (B / 2 - 0.24), y + H * 0.24, 0.3, 0.3, 0.34, DUNKEL, METALL) end
		if not voll() then return end
		for _, s in { -1, 1 } do k(x + s * (B / 2 - 0.24), y - H * 0.24, 0.3, 0.3, 0.34, DUNKEL, METALL) end
		k(x - 0.3, y, 0.12, 0.7, 0.4, WARN, METALL)
		w.nieten(x, y, B - 0.16, H - 0.16, 0.14, heller(STAHL, 0.12), 0.17)
	end
	-- Gussformen, aufgestapelt; in den obersten steht noch heißer Guss
	local function kokillen(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 6) - 0.4, math.min(hh, 2.8) - 0.3
		local u = y - hh / 2 + 0.02
		local reihen: number = math.max(1, math.floor(H / 0.76))
		local n: number = math.max(3, math.floor(B / 1.1))
		if not voll() then n, reihen = 3, math.min(reihen, 2) end
		local breit, hoch = B / n, H / reihen
		w.stoff("blech")
		for r = 1, reihen do
			local zahl = if r == reihen and r > 1 then n - 1 else n
			for i = 1, zahl do
				local px = x + ((i - 0.5) / zahl - 0.5) * (breit * zahl) + (z() - 0.5) * 0.06
				k(px, u + (r - 0.5) * hoch, breit - 0.1, hoch - 0.05, 0.431 + ((i + r) % 3) * 0.03, dunkler(c(150, 128, 110), z() * 0.22), ROST)
			end
		end
		w.stoff(nil)
		if not voll() then return end
		local oben = if reihen > 1 then n - 1 else n
		for i = 1, oben do
			if z() < 0.5 then k(x + ((i - 0.5) / oben - 0.5) * (breit * oben), u + H + 0.02, breit - 0.36, 0.07, 0.36, GLUT, NEON) end
		end
	end
	-- Flaschenzug: Rolle oben, Kette, Haken mit Gewicht
	local function flaschenzug(x: number, y: number, _bb: number, hh: number)
		local H = math.min(hh, 7) - 0.4
		local o = y + H / 2
		k(x, o - 0.3, 1.1, 0.6, 0.46, WARN, METALL)
		k(x, o - 0.3, 0.7, 0.34, 0.5, DUNKEL, METALL)
		local n = if voll() then math.floor((H - 1.9) / 0.34) else 1
		if voll() then
			for i = 1, n do k(x, o - 0.6 - (i - 0.5) * (H - 1.9) / n, if i % 2 == 0 then 0.09 else 0.22, (H - 1.9) / n * 0.96, if i % 2 == 0 then 0.22 else 0.09, STAHL, METALL, nil, if i % 2 == 0 then 0.13 else 0.195) end
		else
			k(x, o - 0.6 - (H - 1.9) / 2, 0.16, H - 1.9, 0.16, STAHL, METALL, nil, 0.16)
		end
		w.stoff("platte")
		k(x, o - H + 0.65, 0.9, 1.2, 0.4, c(148, 100, 78), ROST)
		w.stoff(nil)
		k(x, o - H + 1.28, 0.5, 0.12, 0.44, DUNKEL, METALL)
	end
	-- Druckkessel: runder Deckel mit Schrauben, daneben ein Manometer
	local function kesseldeckel(x: number, y: number, bb: number, hh: number)
		local D = math.min(bb, hh, 3.6) - 0.4
		w.stoff("platte")
		w.rund(x, y, D, 0.16, c(150, 100, 78), ROST)
		w.stoff(nil)
		w.rund(x, y, D * 0.76, 0.24, c(132, 112, 96), METALL)
		w.rund(x, y, D * 0.3, 0.32, DUNKEL, METALL)
		if not voll() then return end
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2 + 0.2
			w.rund(x + math.cos(a) * D * 0.43, y + math.sin(a) * D * 0.43, 0.17, 0.21, STAHL, METALL)
		end
		k(x, y + D * 0.02, D * 0.6, 0.16, 0.36, WARN, METALL)
		w.rund(x + D * 0.24, y - D * 0.2, 0.44, 0.29, c(222, 212, 190), GLATT)
		k(x + D * 0.24, y - D * 0.2, 0.05, 0.3, 0.305, c(60, 52, 48), GLATT, 0.5)
	end
	-- Hitzeschild: Stahlplatten, die sich überlappen
	local function hitzeschild(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 6) - 0.4, math.min(hh, 4.6) - 0.3
		local n = if voll() then math.max(2, math.floor(B / 1.7)) else 3
		w.stoff("blech")
		for i = 1, n do k(x + ((i - 0.5) / n - 0.5) * B * 0.945, y + (z() - 0.5) * 0.2, B / n + 0.1, H - 0.2, 0.122 + (i % 2) * 0.05, dunkler(c(154, 134, 114), z() * 0.2), ROST) end
		w.stoff(nil)
		for _, s in { -1, 1 } do k(x, y + s * (H / 2 - 0.5), B - 0.36, 0.2, 0.214, DUNKEL, METALL) end
		if not voll() then return end
		for i = 1, n do
			for _, s in { -1, 1 } do w.rund(x + ((i - 0.5) / n - 0.5) * B * 0.96, y + s * (H / 2 - 0.5), 0.16, 0.25, STAHL, METALL) end
		end
	end
	-- Ofenziegel, die vorstehen oder angebrannt sind
	local function brandziegel(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 6) - 0.3, math.min(hh, 3.4) - 0.3
		local reihen = math.clamp(math.floor(H / 0.5), 2, 5)
		local f = w.flaeche().farbe
		for r = 1, reihen do
			local n = if voll() then math.max(2, math.floor(B / 1.3)) else 2
			for i = 1, n do
				if voll() and z() < 0.35 and r > 1 and not (r == 2 and i == 1) then continue end -- drei bleiben immer
				local breit = B / n * 0.82
				k(x + ((i - 0.5) / n - 0.5) * B + ((r % 2) - 0.5) * B / n * 0.16, y + ((r - 0.5) / reihen - 0.5) * H, breit, H / reihen - 0.08, 0.036 + ((r + i) % 4) * 0.03, dunkler(heller(f, 0.08), z() * 0.34), ZIEGEL)
			end
		end
	end
	local giessereisockel = b.tafeln({ farbe = c(140, 122, 104), deckt = 0.94, hoch = 1.7, stoff = ROST, schienen = false, leiste = c(150, 126, 88) }) -- Blechsockel mit abgewetzter Warnleiste
	local function giessereilinien()
		local F = w.flaeche()
		local hoch = F.y1 - F.y0
		if F.y0 < 4 and hoch > 4 then giessereisockel() end
		w.stoff("traeger")
		if hoch > 4 then
			local ab = if F.y0 < 4 then F.y0 + 1.9 else F.y0 + 0.02 -- auf dem Sockel
			w.spalten(7.36, function(x: number)
				w.linie(false, x, 0.7, 0.09, STAHL, ROST, ab, F.y1 - 0.58)
				if voll() then w.linie(false, x, 0.2, 0.194, dunkler(STAHL, 0.14), ROST, ab + 0.03, F.y1 - 0.61) end
			end)
		end
		if F.y1 > 9 then w.linie(true, 7.1, 0.56, 0.134, dunkler(STAHL, 0.08), ROST) end
		w.stoff(nil)
	end
	local function hallenlinien()
		local F = w.flaeche()
		w.linie(true, F.y0 + 0.3, 0.5, 0.12, DUNKEL, METALL)
		if F.y1 - F.y0 < 3 then return end
		w.linie(true, F.y1 - 0.24, 0.36, 0.16, c(138, 122, 106), METALL)
		w.spalten(4.4, function(x: number) w.linie(false, x, 0.24, 0.1, dunkler(F.farbe, 0.2), METALL, F.y0 + 0.07, F.y1 - 0.17) end)
		if F.y1 - F.y0 > 4 then w.linie(true, F.y0 + 3.3, 0.26, 0.143, c(158, 108, 80), METALL) end
	end
	local LEUCHTE: Wandbau.Ding = { n = "leuchte", f = b.leuchte(c(255, 206, 142)), b = 1.1, h = 1.6, B = 1.4, H = 2, oft = 0.8 }
	local KLAPPE: Wandbau.Ding = { n = "ofenklappe", f = ofenklappe, b = 2.4, h = 2.8, B = 3.8, H = 5, oft = 1.6 }
	local GIESSEREI: { Wandbau.Ding } = {
		KLAPPE,
		{ n = "kokillen", f = kokillen, b = 2.6, h = 1.5, B = 6, H = 2.8, boden = true, oft = 1.8 },
		{ n = "hitzeschild", f = hitzeschild, b = 2.6, h = 2, B = 6, H = 4.6, oft = 1.7 },
		{ n = "brandziegel", f = brandziegel, b = 2.2, h = 1.3, B = 6, H = 3.4, oft = 2 },
		{ n = "kesseldeckel", f = kesseldeckel, b = 2.2, h = 2.2, B = 3.6, H = 3.6, oft = 1.3 },
		{ n = "flaschenzug", f = flaschenzug, b = 1.5, h = 4, B = 1.8, H = 7, oft = 1 },
		{ n = "rohre", f = w.rohre({ KUPFER, STAHL }, nil, c(160, 74, 54)), b = 1.9, h = 5, B = 3, H = 17, oft = 1.4 },
		{ n = "stahltuer", f = b.stahltuer({ c(150, 122, 96), c(158, 146, 124) }), b = 3.5, h = 6.5, B = 3.5, H = 6.5, boden = true, oft = 1.1 },
		{ n = "leiter", f = w.malt.leiter, b = 2.1, h = 5.4, B = 2.1, H = 9, boden = true, oft = 0.7 },
		LEUCHTE,
	}
	local HALLE: { Wandbau.Ding } = {
		{ n = "stahltuer", f = b.stahltuer({ c(150, 122, 96) }), b = 3.5, h = 6.5, B = 3.5, H = 6.5, boden = true, oft = 1.2 },
		{ n = "kokillen", f = kokillen, b = 2.6, h = 1.5, B = 6, H = 2.8, boden = true, oft = 1.4 },
		{ n = "hitzeschild", f = hitzeschild, b = 2.2, h = 1.6, B = 5, H = 3.4, oft = 1.2 },
		{ n = "fallrohr", f = w.malt.fallrohr, b = 1.1, h = 5, B = 1.1, H = 17, oft = 0.8 },
		w.dinge.luefter, LEUCHTE,
	}

	-- ---------- Vulkankrater ----------
	local BASALT, ASCHE, TUFF = c(202, 180, 158), c(152, 138, 126), c(186, 150, 116)
	local CREME, SIGNAL, GRAU = c(214, 204, 184), c(178, 118, 78), c(150, 142, 132)
	-- Farbe des Gesteins an dieser Wand: Vor roter Schlacke stehen rötliche Säulen
	local function gestein(): Color3 return w.flaeche().farbe:Lerp(BASALT, 0.55) end
	-- Basaltsäulen: dicht an dicht, jede anders hoch und anders weit vorn, oben eine Kappe aus Asche
	local function saeulen(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 9) - 0.2, math.min(hh, 10) - 0.3
		local u = y - hh / 2 + 0.02
		local n = if voll() then math.max(4, math.floor(B / 0.72)) else math.max(3, math.min(6, math.floor(B / 1.4)))
		local breit = B / n
		local phase = z() * 6
		w.stoff("fels")
		for i = 1, n do
			local hoch = H * math.clamp(0.72 + 0.24 * math.sin(phase + i * 0.62) + (z() - 0.5) * 0.24, 0.3, 1)
			for _, kante in { 7.15, 7.85 } do -- nie genau so hoch wie die Schicht dahinter
				if math.abs(u + hoch - kante) < 0.05 then hoch -= 0.11 end
			end
			local tief = 0.213 + ((i * 3) % 7) * 0.046
			local f = dunkler(heller(gestein(), 0.1), z() * 0.26)
			local px = x + ((i - 0.5) / n - 0.5) * B
			k(px, u + hoch / 2, breit - 0.03, hoch, tief, f, FELS)
			if voll() and n < 13 then k(px, u + hoch / 2, breit * 0.52, hoch - 0.2, tief + 0.045, heller(f, 0.08), FELS) end
		end
		w.stoff(nil)
	end
	-- Felsplatten, die aus der Wand gebrochen sind
	local function abbruch(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 6.4) - 0.3, math.min(hh, 4.6) - 0.3
		local n = if voll() then 6 else 3
		w.stoff("fels")
		for i = 1, n do
			local breit, hoch = B * (0.36 + z() * 0.24), H * (0.22 + z() * 0.14)
			k(drin(x + (z() - 0.5) * B, x, B / 2, breit), y + ((i - 0.5) / n - 0.5) * (H - hoch), breit, hoch, 0.1 + i * 0.056, dunkler(heller(gestein(), 0.14), z() * 0.3), FELS, (z() - 0.5) * 0.24)
		end
		w.stoff(nil)
	end
	-- Schichten: jeder Ausbruch hat eine Lage Asche hinterlassen, helle, rostrote und graue
	local function aschelagen(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 9) - 0.3, math.min(hh, 4) - 0.3
		local n = if voll() then 8 else 3
		local lagen = { TUFF, c(116, 102, 94), c(158, 122, 98), ASCHE, c(196, 176, 146) }
		local neige = (z() - 0.5) * 0.06
		for i = 1, n do
			local breit = B * (0.6 + z() * 0.3)
			k(drin(x + (z() - 0.5) * B, x, B / 2, breit), y + ((i - 0.5) / n - 0.5) * (H - 0.6), breit, 0.12 + z() * 0.26, 0.072 + i * 0.011, w.flaeche().farbe:Lerp(lagen[i % 5 + 1], 0.36), SAND, neige)
		end
	end
	-- Blöcke, die am Fuß der Wand liegen geblieben sind
	local function bloecke(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 6) - 0.3, math.min(hh, 2.6)
		local u = y - hh / 2 + 0.02
		local n = if voll() then math.max(4, math.floor(B / 0.6)) else 3
		w.stoff("fels")
		for i = 1, n do
			local g = math.min(H * 0.7, 0.6 + z() * z() * 1.2)
			k(drin(x + ((i - 0.5) / n - 0.5) * B, x, B / 2, g * 1.2), u + g * 0.42, g * 1.2, g * 0.8, 0.271 + (i * 5 % 8) * 0.036, dunkler(heller(gestein(), 0.12), z() * 0.3), FELS, (z() - 0.5) * 0.3)
		end
		w.stoff(nil)
	end
	-- Messgerät des Postens: Kasten auf einer Schiene, Kabel hinauf
	local function messkasten(x: number, y: number, _bb: number, hh: number)
		k(x, y, 0.2, math.min(hh, 4.4) - 0.4, 0.105, GRAU, METALL)
		w.stoff("blech")
		k(x, y, 1.3, 1.5, 0.42, CREME, METALL)
		w.stoff(nil)
		k(x, y + 0.86, 1.46, 0.14, 0.5, ASCHE, SAND)
		k(x, y - 0.42, 1.36, 0.2, 0.46, SIGNAL, METALL)
		if not voll() then return end
		k(x, y + 0.24, 0.8, 0.44, 0.44, c(76, 88, 92), GLATT)
		w.rohr(x + 0.42, y + 0.94, y + math.min(hh, 4.4) / 2 - 0.2, 0.12, c(104, 96, 90), GLATT, 0.05)
	end
	-- Seil der Forscher an Felshaken, fast senkrecht
	local function seil(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 2.2) - 0.8, math.min(hh, 9) - 0.5
		local n = if voll() then 5 else 3
		local px, py = x, y + H / 2
		for i = 1, n do
			local qx, qy = x + (if i % 2 == 0 then 0.03 else -0.03) * B * (0.5 + z() * 0.5), y + H / 2 - H * i / n
			w.stab(px, py, qx, qy, 0.09, 0.08, SIGNAL, M.Leather, 0.16 + i * 0.006)
			w.rund(qx, qy, 0.2, 0.32, GRAU, METALL)
			px, py = qx, qy
		end
	end
	local function postenfenster(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 3) - 0.4, math.min(hh, 3.2) - 0.5
		k(x, y, B, H, 0.14, GRAU, METALL)
		k(x, y, B - 0.5, H - 0.5, 0.17, c(82, 96, 102), GLATT)
		k(x, y - H / 2 + 0.34, B - 0.52, 0.22, 0.186, c(160, 148, 134), GLATT) -- Asche an der Scheibe
		k(x, y - H / 2 - 0.04, B + 0.3, 0.2, 0.4, GRAU, METALL)
		k(x, y - H / 2 + 0.11, B + 0.2, 0.12, 0.36, ASCHE, SAND)
		if voll() then k(x, y, 0.12, H - 0.5, 0.215, GRAU, METALL) end
	end
	local function kraterlinien()
		local F = w.flaeche()
		if F.x1 - F.x0 < 3 then return end
		if F.y0 < 4 then w.linie(true, F.y0 + 0.3, 0.52, 0.2, ASCHE, SAND) end -- angewehte Asche
		if F.y1 > 9 then
			w.stoff("asche")
			w.linie(true, 7.5, 0.7, 0.062, dunkler(F.farbe, 0.12), SCHLACKE)
			w.stoff(nil)
		end
		if F.y1 > 5 then w.linie(true, F.y0 + 3.62, 0.34, 0.05, F.farbe:Lerp(TUFF, 0.6), SAND) end
	end
	local function postenlinien()
		local F = w.flaeche()
		w.linie(true, F.y0 + 0.3, 0.44, 0.15, c(144, 134, 122), METALL)
		if F.y1 - F.y0 < 3 then return end
		w.linie(true, F.y1 - 0.24, 0.36, 0.16, CREME, METALL)
		if F.y1 - F.y0 > 4 then w.linie(true, F.y0 + 3.2, 0.42, 0.116, SIGNAL, METALL) end
		if voll() then w.spalten(4.6, function(x: number) w.linie(false, x, 0.26, 0.09, dunkler(F.farbe, 0.2), METALL, F.y0 + 0.1, F.y1 - 0.17) end) end
	end
	local MESSKASTEN: Wandbau.Ding = { n = "messkasten", f = messkasten, b = 1.7, h = 2.2, B = 2, H = 4.4, oft = 0.8 }
	local KRATER: { Wandbau.Ding } = {
		{ n = "saeulen", f = saeulen, b = 2.6, h = 2.6, B = 9, H = 10, boden = true, oft = 3.4 },
		{ n = "abbruch", f = abbruch, b = 2.4, h = 1.9, B = 6.4, H = 4.6, oft = 2.2 },
		{ n = "aschelagen", f = aschelagen, b = 3, h = 1.6, B = 9, H = 4, oft = 2 },
		{ n = "bloecke", f = bloecke, b = 2.4, h = 1.3, B = 6, H = 2.6, boden = true, oft = 1.6 },
		{ n = "seil", f = seil, b = 1.4, h = 4.4, B = 2.2, H = 9, oft = 0.5 },
		MESSKASTEN,
	}
	local POSTEN: { Wandbau.Ding } = {
		{ n = "postenfenster", f = postenfenster, b = 2, h = 2.2, B = 3, H = 3.2, oft = 1.8 },
		{ n = "stahltuer", f = b.stahltuer({ SIGNAL, c(150, 150, 140) }), b = 3.5, h = 6.5, B = 3.5, H = 6.5, boden = true, oft = 1 },
		{ n = "fallrohr", f = w.malt.fallrohr, b = 1.1, h = 5, B = 1.1, H = 17, oft = 0.6 },
		{ n = "leuchte", f = b.leuchte(c(255, 214, 160)), b = 1.1, h = 1.6, B = 1.4, H = 2, oft = 0.6 },
		w.dinge.luefter, MESSKASTEN,
	}

	local function nichts() end
	return {
		lavaGiesserei = { kanten = true, zuletzt = nichts, welt = { linien = giessereilinien, dinge = GIESSEREI }, haus = { linien = hallenlinien, dinge = HALLE }, nach = { [ROST] = { linien = hallenlinien, dinge = HALLE } } },
		lavaKrater = { kanten = true, zuletzt = nichts, welt = { linien = kraterlinien, dinge = KRATER }, haus = { linien = postenlinien, dinge = POSTEN }, nach = { [METALL] = { linien = postenlinien, dinge = POSTEN } } },
	}
end
