--!strict
-- Wandneon: Wandstile der Karten Neon-Distrikt (neonGasse: altes Ziegelviertel) und Neonkreuzung (neonKreuzung: verkleidete Technikfronten). Mauerwerk.luau
-- sammelt sie ein; welche Karte welchen Stil benutzt, steht in ihrem Bild (BildNeon.luau: mauerwerk.stil). Bausteine und Werkzeug: Wandbau.luau.
-- Nichts ragt weiter als 0,6 Studs von der Wand ab, und zwei Platten übereinander brauchen mindestens 0,006 Studs Abstand (sonst flimmert es).
local Wandbau = require(script.Parent.Wandbau)

local c = Color3.fromRGB
local M = Enum.Material
local GANZ, PI3 = 99, math.pi / 3

return function(w: Wandbau.Werkzeug, b: Wandbau.Bausteine): { [string]: Wandbau.Aussehen }
	local D = w.dinge
	local k, rohr, rund, stab, z, wahl, dunkler, heller = w.k, w.rohr, w.rund, w.stab, w.z, w.wahl, w.dunkler, w.heller
	local STAHL, ROST = c(120, 118, 114), w.farben.ROST
	local SCHWARZ, GUMMI = c(15, 16, 18), c(30, 31, 34)
	local STEIN: { [Enum.Material]: boolean } = { [M.Concrete] = true, [M.Brick] = true, [M.Metal] = true }

	-- Heruntergelassener Rollladen: Kasten oben, Schienen, Lamellen, Griffleiste; unten steht er manchmal einen Spalt offen
	local function rollladen(farben: { Color3 }, haut: string?): Wandbau.Malt
		return function(x: number, y: number, breit: number, hoch: number)
			local f: Color3 = wahl(farben)
			local viel = w.stufe() >= 3
			local lb, u = math.min(breit, 5.4) - 0.5, y - hoch / 2 + 0.02
			local h = math.min(hoch, 7) - 0.8
			local auf = if z() < 0.4 then 0.5 else 0.06
			k(x, u + h / 2, lb + 0.36, h, 0.15, SCHWARZ, M.SmoothPlastic)
			w.stoff(haut or "tuer")
			k(x, u + auf + (h - auf) / 2, lb, h - auf, 0.2, f, M.CorrodedMetal)
			w.stoff(nil)
			if viel then
				local n = math.floor((h - auf - 0.3) / 0.52)
				for i = 1, n do k(x, u + auf + 0.24 + i * 0.52, lb - 0.02, 0.07, 0.235, dunkler(f, 0.5), M.Metal) end
			end
			k(x, u + auf + 0.12, lb + 0.02, 0.2, 0.29, dunkler(f, 0.35), M.Metal)
			for _, s in { -1, 1 } do k(x + s * (lb / 2 + 0.13), u + h / 2, 0.24, h + 0.02, 0.32, dunkler(STAHL, 0.5), M.Metal) end
			w.stoff("rohr")
			k(x, u + h + 0.28, lb + 0.66, 0.62, 0.52, dunkler(f, 0.22), M.CorrodedMetal)
			w.stoff(nil)
			w.schlieren(x, u + h - 0.05, lb * 0.8, 3, 2.4, dunkler(f, 0.45))
		end
	end

	-- Klimagerät auf zwei Winkeln: Gehäuse, Gitter mit Rad, Schlauch und Tropfspur
	local function klima(x: number, y: number, breit: number, hoch: number)
		local bb, hh = math.min(breit, 2.7) - 0.3, math.min(hoch, 2) - 0.4
		local py, f = y + 0.15, c(142, 144, 138):Lerp(ROST, z() * 0.22)
		local viel = w.stufe() >= 3
		w.stoff("schiene")
		k(x, py, bb, hh, 0.52, f, M.Metal)
		w.stoff(nil)
		rund(x - bb * 0.16, py, hh * 0.8, 0.545, SCHWARZ, M.SmoothPlastic)
		if viel then
			for i = -2, 2 do k(x - bb * 0.16, py + i * hh * 0.15, hh * 0.78, 0.045, 0.565, heller(STAHL, 0.05), M.Metal) end
			k(x - bb * 0.16, py, 0.05, hh * 0.78, 0.575, heller(STAHL, 0.05), M.Metal)
			for i = 0, 2 do k(x + bb * 0.36, py - 0.2 + i * 0.2, bb * 0.2, 0.07, 0.535, dunkler(f, 0.5), M.Metal) end
			rohr(x + bb * 0.3, y - hoch / 2 + 0.05, py - hh / 2 + 0.05, 0.13, GUMMI, M.SmoothPlastic, 0.05)
		end
		for _, s in { -1, 1 } do k(x + s * bb * 0.34, py - hh / 2 - 0.09, 0.12, 0.18, 0.5, dunkler(STAHL, 0.5), M.Metal) end
		w.schlieren(x, py - hh / 2 - 0.1, bb * 0.7, 3, 2.2, dunkler(w.flaeche().farbe, 0.4))
	end

	-- Kabelbündel: läuft quer über die Wand, hängt zwischen Schellen durch, an einem Kasten geht es nach oben weg
	local function kabel(x: number, y: number, breit: number, hoch: number)
		local n = if w.stufe() >= 3 then 4 else 2
		local l, r = x - breit / 2 + 0.2, x + breit / 2 - 0.2
		local felder = math.max(1, math.floor((r - l) / 3.2 + 0.5))
		for i = 1, n do
			local f: Color3 = wahl({ GUMMI, c(22, 23, 26), c(64, 36, 32), c(46, 48, 50) })
			local by, tief, d = y + hoch / 2 - 0.3 - i * 0.17, 0.05 + z() * 0.17, 0.07 + z() * 0.035
			for j = 1, felder do
				local a, e = l + (j - 1) * (r - l) / felder, l + j * (r - l) / felder
				local m = (a + e) / 2
				stab(a, by, m, by - tief, d, d, f, M.SmoothPlastic, 0.03 + i * 0.012)
				stab(m, by - tief, e, by, d, d, f, M.SmoothPlastic, 0.03 + i * 0.012)
			end
		end
		for j = 0, felder do k(l + j * (r - l) / felder, y + hoch / 2 - 0.66, 0.16, 0.9, 0.24, dunkler(STAHL, 0.35), M.Metal) end
	end

	-- Sperrholz über einem Fenster: zwei Platten, Schraubleisten, Feuchtränder
	local function sperrholz(x: number, y: number, breit: number, hoch: number)
		local bb, hh = math.min(breit, 4) - 0.4, math.min(hoch, 4) - 0.5
		local f = c(134, 108, 80)
		local w0 = (z() - 0.5) * 0.05
		w.stoff("holz")
		k(x - bb * 0.24, y, bb * 0.54, hh, 0.09, dunkler(f, z() * 0.12), M.WoodPlanks, w0)
		k(x + bb * 0.24, y + 0.08, bb * 0.52, hh * 0.94, 0.13, dunkler(f, 0.1 + z() * 0.14), M.WoodPlanks, -w0)
		w.stoff(nil)
		for _, s in { -0.34, 0.34 } do k(x, y + s * hh, bb + 0.24, 0.24, 0.2, dunkler(f, 0.32), M.Wood, (z() - 0.5) * 0.03) end
		if w.stufe() >= 3 then
			for _, s in { -0.44, -0.06, 0.4 } do
				for _, q in { -0.34, 0.34 } do k(x + s * bb, y + q * hh, 0.1, 0.1, 0.225, heller(STAHL, 0.2), M.Metal, 0.78) end
			end
		end
	end

	-- Abluftrohr: dick, aus dem Boden oder der Wand, oben eine Haube; Schellen und Rostringe
	local function abluft(x: number, y: number, breit: number, hoch: number)
		local F = w.flaeche()
		local u, o = y - hoch / 2, y + hoch / 2 - 0.1
		if u < 2.6 then -- bis zum Boden, oder bis auf den Haussockel, der vor dem Fuß der Wand liegt
			local alt = u
			u = F.y0
			for _, r in F.davor do
				if r[1] < x + breit / 2 and r[3] > x - breit / 2 and r[4] <= alt + 0.05 then u = math.max(u, r[4] - (r[5] or 0)) end
			end
		end
		local f = c(146, 144, 136):Lerp(ROST, 0.12 + z() * 0.25)
		w.stoff("rohr")
		rohr(x, u, o, 0.5, f, M.CorrodedMetal, 0.06)
		w.stoff(nil)
		local n = math.max(2, math.floor((o - u) / 2.4))
		for i = 0, n do k(x, u + 0.18 + i * (o - u - 0.36) / n, 0.62, 0.2, 0.585, dunkler(f, 0.38), M.Metal) end
		k(x, o - 0.02, 0.84, 0.24, 0.595, dunkler(f, 0.5), M.Metal)
		w.schlieren(x, u + (o - u) * 0.6, 0.9, 2, 2, ROST:Lerp(F.farbe, 0.5))
	end

	-- Kleines Vordach aus Wellblech über einer Tür oder einem Rollladen
	local function vordach(x: number, y: number, breit: number)
		local l = breit - 0.3
		local p = k(x, y, l, 0.1, 0.56, c(98, 86, 76), M.CorrodedMetal, nil, 0.01)
		p.CFrame *= CFrame.Angles(0.12, 0, 0)
		k(x, y - 0.17, l - 0.1, 0.14, 0.5, dunkler(STAHL, 0.5), M.Metal, nil, 0.02)
	end
	local function mitDach(inhalt: Wandbau.Malt, hoch: number): Wandbau.Malt
		return function(x: number, y: number, breit: number, h: number)
			inhalt(x, y - 0.3, breit, h - 0.6)
			vordach(x, math.min(y + h / 2 - 0.25, y - h / 2 + hoch), math.min(breit, 4.4))
		end
	end

	-- Reste von Aushängen: verblichene, teils abgerissene Bögen übereinander (ohne Schrift)
	local function plakate(x: number, y: number, breit: number, hoch: number)
		local n = if w.stufe() >= 3 then 5 else 3
		for i = 1, n do
			local pb, ph = 0.7 + z() * 0.7, 1 + z() * 0.8
			local f: Color3 = wahl({ c(150, 142, 124), c(122, 118, 108), c(126, 78, 66), c(86, 102, 104), c(140, 124, 88) })
			k(x + (z() - 0.5) * math.max(0, breit - pb - 0.5), y + (z() - 0.5) * math.max(0, hoch - ph - 0.4), pb, ph, 0.02 + i * 0.008, dunkler(f, 0.12 + z() * 0.2), M.SmoothPlastic, (z() - 0.5) * 0.16)
		end
	end

	-- Ausgebrochener Putz: darunter liegt der nackte Ziegel
	local function putzbruch(x: number, y: number, breit: number, hoch: number)
		local bb, hh = math.min(breit, 4.2) - 0.6, math.min(hoch, 3.2) - 0.6
		local innen = c(110, 92, 80)
		for i = 1, if w.stufe() >= 3 then 5 else 3 do
			local gb, gh = bb * (0.35 + z() * 0.3), hh * (0.3 + z() * 0.3)
			k(x + (z() - 0.5) * (bb - gb), y + (z() - 0.5) * (hh - gh), gb, gh, 0.012 + i * 0.007, dunkler(innen, z() * 0.25), M.Brick, (z() - 0.5) * 0.24)
		end
	end

	-- Kreuzung: Lüftungsfeld mit schrägen Lamellen in tiefem Rahmen
	local function lamellen(x: number, y: number, breit: number, hoch: number)
		local bb, hh = math.min(breit, 4.4) - 0.3, math.min(hoch, 3.4) - 0.3
		k(x, y, bb - 0.2, hh - 0.2, 0.1, SCHWARZ, M.SmoothPlastic) -- kleiner als der Rahmen: Sonst lägen die Kanten in einer Ebene
		for _, s in { -1, 1 } do
			k(x, y + s * (hh / 2 - 0.11), bb, 0.22, 0.4, dunkler(STAHL, 0.35), M.Metal)
			k(x + s * (bb / 2 - 0.11), y, 0.22, hh - 0.44, 0.38, dunkler(STAHL, 0.35), M.Metal)
		end
		local n = if w.stufe() >= 3 then math.floor((hh - 0.4) / 0.34) else 4
		for i = 1, n do
			local p = k(x, y + (i - (n + 1) / 2) * (hh - 0.5) / n, bb - 0.44, 0.05, 0.27, heller(STAHL, 0.02), M.Metal, nil, 0.08)
			p.CFrame *= CFrame.Angles(0.65, 0, 0)
		end
		w.schlieren(x, y - hh / 2, bb * 0.8, 4, 2.2, dunkler(w.flaeche().farbe, 0.42))
	end
	-- Verteilerkasten mit Rohren nach oben und Warnstreifen
	local function verteiler(x: number, y: number, breit: number, hoch: number)
		local bb, u, o = math.min(breit, 3) - 0.4, y - hoch / 2, y + hoch / 2
		local ky = u + 1.7
		local f: Color3 = wahl({ c(112, 118, 104), c(138, 112, 58), c(92, 104, 108) })
		w.stoff("tuer")
		k(x, ky, bb, 2.8, 0.42, f, M.Metal)
		w.stoff(nil)
		k(x, ky, 0.05, 2.6, 0.435, dunkler(f, 0.55), M.Metal)
		k(x, ky - 1.15, bb - 0.1, 0.26, 0.445, c(148, 118, 44), M.SmoothPlastic)
		if w.stufe() >= 3 then
			for i = -2, 2 do k(x + i * bb * 0.18, ky - 1.15, 0.16, 0.24, 0.455, SCHWARZ, M.SmoothPlastic, 0.5) end
			for _, s in { -1, 1 } do k(x + s * 0.2, ky + 0.2, 0.08, 0.5, 0.5, STAHL, M.Metal) end
		end
		for i = -1, 1 do rohr(x + i * bb * 0.27, ky + 1.35, o, 0.2, if i == 0 then c(108, 74, 52) else dunkler(STAHL, 0.2), M.Metal, 0.08) end
		if o - ky > 3.4 then k(x, (ky + 1.4 + o) / 2, bb * 0.8, 0.14, 0.32, dunkler(STAHL, 0.45), M.Metal) end
	end

	-- Kreuzung: Säule aus zwei, drei Klimageräten, verbunden durch gedämmte Leitungen, die am Boden in der Wand verschwinden
	local function geraete(x: number, y: number, breit: number, hoch: number)
		local viel = w.stufe() >= 3
		local bb, u, o = math.min(breit, 3.4) - 0.5, y - hoch / 2, y + math.min(hoch / 2, 5)
		local n = if viel then math.clamp(math.floor((o - u - 1.4) / 2.3), 1, 3) else 1
		local lx = x + bb / 2 - 0.12
		for i = 0, 1 do rohr(lx + i * 0.2 - 0.1, u + 0.05, o - 0.6 - i * 0.3, 0.15, if i == 0 then GUMMI else c(150, 148, 136), M.SmoothPlastic, 0.05 + i * 0.03) end
		for i = 1, n do
			local py = o - 1.2 - (i - 1) * 2.3
			local f = c(150, 154, 148):Lerp(ROST, z() * 0.25)
			w.stoff("rohr")
			k(x - 0.2, py, bb - 0.5, 1.5, 0.5, f, M.Metal)
			w.stoff(nil)
			local rx = x - 0.2 - bb * 0.13
			rund(rx, py, 1.24, 0.53, SCHWARZ, M.SmoothPlastic)
			k(x - 0.2, py - 0.88, bb - 0.3, 0.14, 0.56, dunkler(STAHL, 0.45), M.Metal)
			if viel then
				rund(rx, py, 0.34, 0.56, dunkler(f, 0.3), M.Metal)
				for j = 0, 2 do k(rx, py, 1.2, 0.06, 0.55 + j * 0.007, heller(STAHL, 0.04), M.Metal, j * PI3) end
			end
			w.schlieren(x - 0.2, py - 0.94, bb * 0.6, 2, 0.6, dunkler(w.flaeche().farbe, 0.45))
		end
	end
	-- Kreuzung: Steigleitungen nebeneinander, eine dick und gedämmt, mit Schellen, Muffen und einem Absperrrad
	local function steigbuendel(x: number, y: number, breit: number, hoch: number)
		local viel = w.stufe() >= 3
		local bb, u, o = math.min(breit, 2.8) - 0.4, y - hoch / 2, y + hoch / 2 - 0.05
		local rohre: { { any } } = { { -0.36, 0.42, c(150, 154, 148) }, { 0.02, 0.24, c(146, 112, 58) }, { 0.24, 0.17, c(96, 74, 60) }, { 0.44, 0.24, c(92, 118, 122) } }
		for i, r in rohre do
			if not viel and i > 2 then break end
			w.stoff(if i == 1 then "rohr" else nil)
			rohr(x + r[1] * bb, u, o, r[2], r[3], M.Metal, 0.08)
			w.stoff(nil)
		end
		local n = math.max(2, math.floor((o - u) / 3.1))
		for i = 0, n do k(x + 0.02 * bb, u + 0.3 + i * (o - u - 0.6) / n, bb * 1.02, 0.18, 0.2, dunkler(STAHL, 0.5), M.Metal) end
		if viel then
			for i = 1, n do rund(x - 0.36 * bb, u + 0.3 + (i - 0.5) * (o - u - 0.6) / n, 0.06, 0.52, STAHL, M.Metal) end
			local ry = u + math.min(4.2, (o - u) * 0.5)
			rund(x + 0.02 * bb, ry, 0.72, 0.42, c(150, 62, 44), M.Metal, 0.14)
			rund(x + 0.02 * bb, ry, 0.46, 0.43, dunkler(STAHL, 0.6), M.Metal, 0.145)
			k(x + 0.02 * bb, ry, 0.66, 0.09, 0.584, c(150, 62, 44), M.Metal, 0.5)
			k(x + 0.02 * bb, ry, 0.09, 0.66, 0.592, c(150, 62, 44), M.Metal, 0.5)
		end
	end
	-- Kreuzung: hohe Wände bekommen auf jeder Etage ein Betongesims, von dem Schmutz herunterläuft
	local function mitGesims(linien: () -> (), f: Color3): () -> ()
		return function()
			linien()
			local F = w.flaeche()
			if w.stufe() < 3 or F.y1 - F.y0 < 9 or F.x1 - F.x0 < 5 then return end
			local y = 0
			for _, q in { 8.1, 5.4, 5.9, 9.4, 10.6 } do -- nur an einem Stück, zwischen den Fensterreihen: Stummel an den Ecken sähen abgebrochen aus
				if F.y0 + q < F.y1 - 1.4 and w.frei(F.x0 + 0.1, F.y0 + q - 0.4, F.x1 - 0.1, F.y0 + q + 0.24) then y = F.y0 + q break end
			end
			if y == 0 then return end
			w.linie(true, y, 0.42, 0.195, f, M.Concrete)
			w.linie(true, y - 0.29, 0.16, 0.13, dunkler(f, 0.4), M.Concrete)
			local n = math.floor((F.x1 - F.x0) / 5)
			for i = 1, n do
				local x = F.x0 + (i - 0.5 + (z() - 0.5) * 0.6) * (F.x1 - F.x0) / n
				if w.frei(x - 0.9, y - 2.6, x + 0.9, y - 0.4) then w.schlieren(x, y - 0.37, 1.5, 3, 2, dunkler(F.farbe, 0.42)) end
			end
		end
	end

	local NATRIUM, KALT = c(255, 196, 124), c(214, 240, 226)
	local function leuchte(licht: Color3): Wandbau.Ding return { n = "leuchte", f = b.leuchte(licht), b = 1.1, h = 1.6, B = 1.4, H = 2, oft = 0.5 } end
	local KLIMA: Wandbau.Ding = { n = "klima", f = klima, b = 2.2, h = 2, B = 2.8, H = 3.4, oft = 1.7 }
	local KABEL: Wandbau.Ding = { n = "kabel", f = kabel, b = 4, h = 1.6, B = 12, H = 1.8, oft = 1.6 }
	local HOLZ: Wandbau.Ding = { n = "sperrholz", f = sperrholz, b = 2.6, h = 2.4, B = 4, H = 4, oft = 1 }
	local PLAKATE: Wandbau.Ding = { n = "plakate", f = plakate, b = 2.2, h = 2, B = 4.4, H = 3, oft = 0.8 }
	local ABLUFT: Wandbau.Ding = { n = "abluft", f = abluft, b = 1.1, h = 4.4, B = 1.3, H = GANZ, oft = 1.2 }
	local FALLROHR: Wandbau.Ding = { n = "fallrohr", f = w.malt.fallrohr, b = 0.9, h = 4.4, B = 1, H = GANZ, boden = true, oft = 1 }
	local PUTZ: Wandbau.Ding = { n = "putzbruch", f = putzbruch, b = 2.2, h = 2, B = 4.4, H = 3.4, oft = 1.2 }
	local LADEN: Wandbau.Ding = { n = "rollladen", f = mitDach(rollladen({ c(120, 134, 124), c(124, 130, 138), c(146, 116, 100), c(140, 136, 126) }), 7.3), b = 3.8, h = 5.4, B = 5.4, H = 7.5, boden = true, oft = 2.4 }
	local TUER: Wandbau.Ding = { n = "stahltuer", f = b.stahltuer({ c(112, 126, 118), c(138, 106, 92), c(124, 126, 126) }, NATRIUM), b = 3.5, h = 6.5, B = 3.5, H = 6.5, boden = true, oft = 1.2 }

	local GITTERLADEN: Wandbau.Ding = { n = "rollladen", f = mitDach(rollladen({ c(136, 160, 156), c(180, 164, 126), c(158, 166, 166) }, "rohr"), 7.3), b = 3.8, h = 5.4, B = 5.4, H = 7.5, boden = true, oft = 1.6 }

	local GERAETE: Wandbau.Ding = { n = "geraete", f = geraete, b = 2.8, h = 3.8, B = 3.4, H = 8.4, oft = 2 }
	local BUENDEL: Wandbau.Ding = { n = "steigbuendel", f = steigbuendel, b = 2.2, h = 5, B = 2.8, H = GANZ, oft = 1.5 }

	local BETON = b.tafeln({ farbe = c(74, 82, 78), stoff = M.Concrete, deckt = 0.75, hoch = 2.6, schienen = false }) -- grünlicher Anstrich, unten abgestoßen
	local BLECH = b.tafeln({ farbe = c(82, 78, 72), stoff = M.Concrete, deckt = 0.9, hoch = 1.7, schienen = false })
	-- Die Leitung hängt nur an Wänden, die unten am Boden anfangen: Über einer Durchfahrt hinge sie sonst in der Luft
	local function nurUnten(malt: () -> ()): () -> ()
		return function()
			if w.flaeche().y0 < 3 then malt() end
		end
	end
	return {
		neonGasse = {
			kanten = true,
			leitung = nurUnten(b.leitung({ nur = STEIN, farbe = c(124, 118, 108) })),
			zuletzt = b.handlauf({ nur = { [M.Concrete] = true }, farbe = c(84, 80, 74), stoff = M.Metal }),
			welt = { linien = BETON, dinge = { LADEN, KLIMA, KABEL, PUTZ, TUER, ABLUFT, PLAKATE, HOLZ, D.luefter, D.schaltkasten, leuchte(NATRIUM) } },
			haus = { linien = function() end, dinge = { leuchte(NATRIUM), KABEL } },
			nach = {
				[M.Brick] = { linien = BLECH, dinge = { KLIMA, LADEN, ABLUFT, FALLROHR, KABEL, HOLZ, TUER, D.luefter, PLAKATE, leuchte(NATRIUM) } },
				[M.Metal] = { linien = b.tafeln({ farbe = c(70, 72, 72) }), dinge = { D.luefter, D.schaltkasten, KABEL, D.flicken, KLIMA, leuchte(NATRIUM) } },
			},
		},
		neonKreuzung = {
			kanten = true,
			leitung = nurUnten(b.leitung({ nur = STEIN, farbe = c(136, 110, 62), rost = c(96, 62, 44) })),
			zuletzt = b.handlauf({ nur = STEIN, farbe = c(104, 104, 98), stoff = M.Metal }),
			welt = { linien = mitGesims(b.tafeln({ farbe = c(62, 86, 86), stoff = M.Concrete, deckt = 0.8, hoch = 2.9, abstand = 9.4 }), c(98, 104, 102)), dinge = {
				GITTERLADEN, GERAETE, BUENDEL, FALLROHR, D.luefter,
				{ n = "lamellen", f = lamellen, b = 2.8, h = 2.4, B = 4.4, H = 3.4, oft = 1.8 }, { n = "verteiler", f = verteiler, b = 2.2, h = 4.4, B = 3, H = 7, boden = true, oft = 1.6 },
				KABEL, D.geblaese, ABLUFT, TUER, KLIMA, PLAKATE, leuchte(KALT) } },
			haus = { linien = function() end, dinge = { leuchte(KALT), KABEL } },
			nach = {
				[M.Metal] = { linien = b.tafeln({ farbe = c(58, 74, 76), deckt = 0.75, hoch = 2.2, abstand = 9.4 }), dinge = {
					GERAETE, BUENDEL, GITTERLADEN,
					{ n = "lamellen", f = lamellen, b = 2.8, h = 2.4, B = 4.4, H = 3.4, oft = 1.8 }, { n = "verteiler", f = verteiler, b = 2.2, h = 4.4, B = 3, H = 7, boden = true, oft = 1.4 },
					D.geblaese, D.flicken, KLIMA, KABEL, ABLUFT, TUER, PLAKATE, HOLZ, leuchte(KALT) } },
			},
		},
	}
end
