--!strict
-- Wandtempel: Wandstile der Karten Tempelhof (tempelHof), Kirschgarten (tempelGarten) und Tempelruinen (tempelRuine). Mauerwerk.luau sammelt sie ein; welche Karte welchen Stil
-- benutzt, steht in ihrem Bild (BildTempel.luau: mauerwerk.stil). Bausteine und Werkzeug: Wandbau.luau.
-- Nichts ragt weiter als 0,6 Studs von der Wand ab, und zwei Platten übereinander brauchen mindestens 0,006 Studs Abstand (sonst flimmert es).
-- Kein Mäander, keine Haken, keine Schriftzeichen: Muster sind nur Stäbe, Rahmen, Blätter und Ringe.
local Wandbau = require(script.Parent.Wandbau)

local c = Color3.fromRGB
local GLATT, NEON, STEIN, BETON, HOLZ, BRETTER, STOFF, LAUB = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Limestone, Enum.Material.Concrete, Enum.Material.Wood, Enum.Material.WoodPlanks, Enum.Material.Fabric, Enum.Material.LeafyGrass

return function(w: Wandbau.Werkzeug, b: Wandbau.Bausteine): { [string]: Wandbau.Aussehen }
	local k, z, wahl, dunkler, heller = w.k, w.z, w.wahl, w.dunkler, w.heller
	local WARM = c(224, 176, 110)

	-- Fenster in einem Steinrahmen mit Stäben davor. brennt: wie oft Licht dahinter ist
	local function stabfenster(stein: Color3, stab: Color3, dunkel: Color3, brennt: number): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local B, H = math.min(bb, 3.4) - 0.5, math.min(hh, 3.8) - 0.6
			local an = z() < brennt
			k(x, y, B, H, 0.13, stein, STEIN)
			k(x, y, B - 0.6, H - 0.5, 0.155, if an then dunkler(WARM, z() * 0.2) else dunkel, if an then NEON else GLATT)
			local n = if w.stufe() >= 3 then 4 else 2
			for i = 1, n do k(x + ((i - 0.5) / n - 0.5) * (B - 0.6), y, 0.12, H - 0.5, 0.22, stab, HOLZ) end
			k(x, y - H / 2 - 0.02, B + 0.4, 0.22, 0.38, heller(stein, 0.08), STEIN)
			k(x, y + H / 2 + 0.02, B + 0.2, 0.26, 0.3, heller(stein, 0.04), STEIN)
		end
	end
	-- Flache Nische mit einem großen Tonkrug darin
	local function krugnische(stein: Color3, toene: { Color3 }): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local B, H = math.min(bb, 2.8) - 0.4, math.min(hh, 4.4) - 0.43
			local f, u = wahl(toene), y - H / 2
			k(x, y, B, H, 0.127, stein, STEIN)
			k(x, y, B - 0.6, H - 0.6, 0.153, dunkler(stein, 0.42), STEIN)
			k(x, u + 0.18, B + 0.1, 0.34, 0.48, heller(stein, 0.08), STEIN)
			w.rohr(x, u + 0.35, u + 0.35 + H * 0.12, B * 0.22, f, GLATT, 0.04)
			w.rund(x, u + 0.35 + H * 0.28, B * 0.48, 0.36, f, GLATT)
			w.rohr(x, u + 0.35 + H * 0.34, u + 0.35 + H * 0.56, B * 0.17, dunkler(f, 0.08), GLATT, 0.12)
			k(x, u + 0.35 + H * 0.57, B * 0.3, 0.12, 0.38, heller(f, 0.12), GLATT)
			if w.stufe() >= 3 then k(x, u + 0.35 + H * 0.28, B * 0.4, 0.12, 0.375, heller(f, 0.3), GLATT) end
		end
	end
	-- Gemeißelte Tafel: ein Kranz aus Blättern um eine runde Mitte
	local function blattrelief(stein: Color3, blatt: Color3): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local g = math.min(bb, hh, 3.6) - 0.5
			k(x, y, g, g, 0.119, stein, STEIN)
			local n = if w.stufe() >= 3 then 9 else 5 -- ungerade: nie vier gleiche Arme
			for i = 1, n do
				local a = i * 2 * math.pi / n
				k(x + math.cos(a) * g * 0.27, y + math.sin(a) * g * 0.27, g * 0.26, g * 0.12, 0.15 + (i % 2) * 0.016, blatt, STEIN, a)
			end
			w.rund(x, y, g * 0.26, 0.21, heller(blatt, 0.12), STEIN)
			for _, s in { -1, 1 } do
				k(x, y + s * (g / 2 - 0.08), g + 0.06, 0.2, 0.17, heller(stein, 0.08), STEIN)
				k(x + s * (g / 2 - 0.08), y, 0.2, g - 0.3, 0.17, heller(stein, 0.08), STEIN)
			end
		end
	end
	-- Lange Stoffbahn an einer Holzstange, zwei schlichte Streifen
	local function stoffbahn(farben: { Color3 }, streifen: Color3): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local B, H = math.min(bb, 2.2) - 0.4, math.min(hh, 6) - 0.4
			local f = wahl(farben)
			w.liegt(y + H / 2, x - B / 2 - 0.2, x + B / 2 + 0.2, 0.18, c(110, 84, 60), HOLZ, 0.06)
			k(x, y, B, H - 0.2, 0.05, f, STOFF, nil, 0.118)
			for _, v in { 0.32, -0.34 } do k(x, y + v * H, B - 0.05, 0.24, 0.05, streifen, STOFF, nil, 0.132) end
			if w.stufe() >= 3 then
				for i = -2, 2 do k(x + i * B / 5, y - H / 2 + 0.02, 0.1, 0.34, 0.05, streifen, STOFF, nil, 0.125) end
			end
		end
	end
	-- Mitte eines Blatts so, dass es auch gedreht in seinem Platz bleibt (halb = halbe Breite des Platzes, g = Größe des Blatts)
	local function drin(wo: number, mitte: number, halb: number, g: number): number
		local weg = math.max(0, halb - g * 0.67)
		return math.clamp(wo, mitte - weg, mitte + weg)
	end
	-- Ranken aus Blättern, die von oben herabhängen
	local function ranken(gruen: { Color3 }, dicht: number): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local B, H = math.min(bb, 4.6) - 0.4, hh - 0.2
			local o = y + H / 2
			local n = if w.stufe() >= 3 then math.clamp(math.floor(B / 0.8), 2, 5) else 2
			for i = 1, n do
				local px, lang = x + ((i - 0.5) / n - 0.5) * B, H * (0.4 + z() * 0.55)
				k(px, o - lang / 2, 0.08, lang, 0.067, c(92, 84, 58), HOLZ)
				local m = math.max(2, math.floor(lang * dicht / (if w.stufe() >= 3 then 1 else 2)))
				for j = 1, m do
					local g = 0.42 + z() * 0.36
					k(drin(px + (z() - 0.5) * 0.5, x, bb / 2, g), drin(o - (j - 0.3) / m * lang, y, hh / 2, g), g, g * 0.74, 0.05, wahl(gruen), LAUB, z() * 3, 0.066 + z() * 0.12)
				end
			end
		end
	end
	-- Verfall: Steine sind herausgebrochen, dahinter ist es dunkel, am Rand wächst Moos
	local function ausbruch(tief: Color3, gruen: { Color3 }): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local B, H = math.min(bb, 4.6) - 0.4, math.min(hh, 3.4) - 0.43
			local n = if w.stufe() >= 3 then math.clamp(math.floor(H / 0.62), 3, 5) else 3
			local reihe = H / n
			for i = 1, n do
				local breit = B * (0.4 + 0.5 * math.sin((i - 0.4) / n * math.pi)) * (0.74 + z() * 0.26)
				k(x + (z() - 0.5) * (B - breit) * 0.8, y - H / 2 + (i - 0.5) * reihe, breit, reihe + 0.01, 0.042 + (i % 2) * 0.03, if i % 2 == 0 then tief else dunkler(tief, 0.14), STEIN)
			end
			if w.stufe() < 3 then return end
			for i = 1, 4 do k(drin(x + (z() - 0.5) * B, x, bb / 2, 0.95), drin(y - H / 2 + (i % 2) * H * 0.9, y, hh / 2, 0.6), 0.5 + z() * 0.6, 0.3 + z() * 0.2, 0.05, wahl(gruen), LAUB, (z() - 0.5) * 0.6, 0.075 + i * 0.008) end
		end
	end
	-- Wurzeln, die sich an der Mauer hinabziehen
	local function wurzeln(farbe: Color3): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local B, H = math.min(bb, 5) - 0.4, math.min(hh, 7) - 0.2
			local n = if w.stufe() >= 3 then 4 else 2
			for i = 1, n do
				local px, py = x + (z() - 0.5) * 0.8, y + H / 2
				local ziel = x + ((i - 0.5) / n - 0.5) * B
				local f = dunkler(farbe, z() * 0.18)
				for j = 1, 4 do
					local t = j / 4
					local qx, qy = px + (ziel - px) * 0.45 + (z() - 0.5) * 0.5, y + H / 2 - H * t * (0.86 + i * 0.03)
					w.stab(px, py, qx, qy, 0.34 - t * 0.2, 0.34 - t * 0.2, f, HOLZ, 0.02 + i * 0.024 + j * 0.007)
					px, py = qx, qy
				end
			end
		end
	end
	-- Moos in den Fugen: unten dicht, nach oben weniger
	local function moos(gruen: { Color3 }): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local B, H = math.min(bb, 6) - 0.4, math.min(hh, 3) - 0.2
			local n = if w.stufe() >= 3 then 9 else 4
			local f = w.flaeche().farbe
			for i = 1, n do
				local v = (i / n) ^ 1.6
				local g = 0.6 + z() * 0.9
				k(x + (z() - 0.5) * (B - g), y - H / 2 + 0.3 + v * (H - 0.7), g, 0.34 + z() * 0.3, 0.04, (wahl(gruen) :: Color3):Lerp(f, v * 0.4), LAUB, (z() - 0.5) * 0.5, 0.013 + i * 0.009)
			end
		end
	end

	-- Kirschgarten: Papierfelder in Holzrahmen; dahinter ist es hell
	local DUNKEL = c(108, 78, 56)
	local function papier(brennt: number): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local B, H = math.min(bb, 7.4) - 0.4, math.min(hh, 4) - 0.4
			local an = z() < brennt
			if an then B, H = math.min(B, 2.95), math.min(H, 2.95) end -- hell erleuchtet nur kleine Felder, große Leuchtflächen lenken ab
			k(x, y, B, H, 0.1, if an then c(236, 208, 158) else c(220, 208, 182), if an then NEON else GLATT)
			w.stoff("holz")
			for _, s in { -1, 1 } do
				k(x, y + s * H / 2, B + 0.3, 0.28, 0.24, DUNKEL, HOLZ)
				k(x + s * B / 2, y, 0.28, H - 0.26, 0.24, DUNKEL, HOLZ)
			end
			local n = math.max(2, math.floor(B / 1.5))
			for i = 1, n - 1 do k(x + (i / n - 0.5) * B, y, if i * 2 == n then 0.22 else 0.1, H - 0.2, 0.17, DUNKEL, HOLZ) end
			w.stoff(nil)
			for i = 1, if w.stufe() >= 3 then 2 else 1 do k(x, y - H / 2 + i * H / 3 + (if w.stufe() >= 3 then 0 else H / 6), B - 0.2, 0.1, 0.15, DUNKEL, HOLZ) end
		end
	end
	-- Schiebetür aus Latten
	local function schiebetuer(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 4.6) - 0.4, math.min(hh, 6.6) - 0.1
		local u = y - hh / 2
		w.stoff("holz")
		k(x, u + H - 0.15, B + 0.4, 0.3, 0.32, DUNKEL, HOLZ)
		for _, s in { -1, 1 } do k(x + s * B / 2, u + (H - 0.3) / 2, 0.3, H - 0.3, 0.28, DUNKEL, HOLZ) end
		w.stoff("latten")
		for _, s in { -1, 1 } do k(x + s * (B / 4 - 0.06), u + (H - 0.34) / 2, B / 2 - 0.1, H - 0.4, 0.15 + s * 0.012, c(160, 126, 90), BRETTER) end
		w.stoff(nil)
		for _, s in { -1, 1 } do k(x + s * B / 4, u + H * 0.64, B / 2 - 0.7, H * 0.36, 0.19 + s * 0.012, c(226, 212, 182), GLATT) end
		if w.stufe() >= 3 then
			for _, s in { -1, 1 } do
				for q = -1, 1 do k(x + s * B / 4, u + H * 0.64 + q * H * 0.11, B / 2 - 0.7, 0.09, 0.225, DUNKEL, HOLZ) end
				k(x + s * 0.34, u + H * 0.4, 0.16, 0.6, 0.21, dunkler(DUNKEL, 0.3), GLATT)
			end
		end
	end
	-- Bambuszaun vor der Wand
	local function bambuszaun(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 5) - 0.3, math.min(hh, 3.6)
		local u = y - hh / 2
		local n = math.floor(B / (if w.stufe() >= 3 then 0.36 else 0.7))
		for i = 1, n do
			local f: Color3 = wahl({ c(174, 158, 104), c(160, 148, 98), c(184, 168, 118) })
			w.rohr(x + ((i - 0.5) / n - 0.5) * B, u, u + H - 0.2 - (i % 3) * 0.12, 0.24, f, GLATT, 0.05)
		end
		for _, v in { 0.3, 0.74 } do k(x, u + H * v, B + 0.1, 0.16, 0.36, c(122, 98, 68), HOLZ) end
	end
	-- Echter Kirschzweig, der über die Mauer hängt
	local function zweig(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 5.4) - 0.5, math.min(hh, 4) - 0.5
		local s = if z() < 0.5 then -1 else 1
		local px, py = x - s * B / 2, y + H / 2
		for i = 1, 4 do
			local qx, qy = x - s * B / 2 + s * B * i / 4, y + H / 2 - H * (i / 4) ^ 1.4 * 0.7
			w.stab(px, py, qx, qy, 0.26 - i * 0.04, 0.2 - i * 0.02, c(94, 72, 60), HOLZ, 0.04 + i * 0.012)
			for j = 1, if w.stufe() >= 3 then 4 else 2 do
				local g = 0.36 + z() * 0.34
				k(drin(qx + (z() - 0.5) * B * 0.26, x, bb / 2, g), drin(qy - 0.1 + (z() - 0.6) * 0.8, y, hh / 2, g), g, g * 0.86, 0.05, wahl({ c(240, 184, 200), c(248, 212, 220), c(230, 164, 184) }), LAUB, z() * 3, 0.14 + i * 0.02 + j * 0.011)
			end
			px, py = qx, qy
		end
	end
	-- Pfosten und Querbalken: Die Wand wirkt gezimmert
	local function zimmerwerk()
		local F = w.flaeche()
		w.stoff("holz")
		w.linie(true, F.y0 + 0.34, 0.5, 0.15, dunkler(DUNKEL, 0.1), HOLZ)
		if F.y1 - F.y0 > 8 then w.linie(true, F.y0 + 7.043, 0.4, 0.17, DUNKEL, HOLZ) end
		if F.y1 - F.y0 > 4 then w.linie(true, F.y1 - 0.42, 0.44, 0.16, DUNKEL, HOLZ) end
		w.spalten(5.6, function(x: number) w.linie(false, x, 0.36, 0.13, DUNKEL, HOLZ) end)
		w.stoff(nil)
	end

	local LEUCHTE: Wandbau.Ding = { n = "leuchte", f = b.leuchte(c(255, 210, 146)), b = 1.1, h = 1.6, B = 1.4, H = 2, oft = 0.6 }

	-- ---------- Tempelhof ----------
	local HSTEIN = c(202, 186, 154)
	local hofSockel = b.tafeln({ farbe = c(166, 116, 88), deckt = 0.9, hoch = 2.2, stoff = BETON, schienen = false, leiste = c(194, 178, 146) })
	local function hofLinien()
		local F = w.flaeche()
		if F.y0 < 4 then hofSockel() end
		if F.y1 > 9 and F.x1 - F.x0 > 4 and w.stufe() >= 3 then
			w.linie(true, 7.12, 0.4, 0.112, HSTEIN, STEIN)
			w.linie(true, 7.59, 0.3, 0.106, c(172, 116, 86), STEIN)
		end
	end
	local HOF: { Wandbau.Ding } = {
		{ n = "stabfenster", f = stabfenster(HSTEIN, c(112, 86, 62), c(80, 72, 60), 0.5), b = 2.4, h = 2.8, B = 3.4, H = 3.8, oft = 1.6 },
		{ n = "krugnische", f = krugnische(HSTEIN, { c(168, 104, 76), c(182, 132, 92), c(120, 128, 112) }), b = 2.2, h = 3.4, B = 2.8, H = 4.4, oft = 1.6 },
		{ n = "blattrelief", f = blattrelief(c(186, 168, 136), c(206, 190, 158)), b = 2.6, h = 2.6, B = 3.6, H = 3.6, oft = 1.6 },
		{ n = "stoffbahn", f = stoffbahn({ c(164, 98, 74), c(194, 166, 118), c(122, 130, 96) }, c(216, 200, 166)), b = 1.8, h = 3.8, B = 2.2, H = 6, oft = 1.2 },
		{ n = "rankgitter", f = w.malt.rankgitter, b = 2.6, h = 4.2, B = 4, H = 7.6, boden = true, oft = 0.9 },
		LEUCHTE,
	}
	-- ---------- Tempelruinen ----------
	local RGRUEN = { c(100, 118, 62), c(114, 128, 70), c(88, 106, 56), c(128, 134, 80) }
	local ruineSockel = b.tafeln({ farbe = c(122, 122, 96), deckt = 0.75, hoch = 1.4, stoff = BETON, schienen = false, leiste = c(124, 126, 96) })
	local RUINE: { Wandbau.Ding } = {
		{ n = "ausbruch", f = ausbruch(c(104, 100, 80), RGRUEN), b = 2.6, h = 2, B = 4.6, H = 3.4, oft = 1.9 },
		{ n = "ranken", f = ranken(RGRUEN, 1.7), b = 2, h = 3, B = 4.6, H = 7, oft = 2 },
		{ n = "wurzeln", f = wurzeln(c(124, 106, 80)), b = 2.6, h = 4, B = 5, H = 7, oft = 1.2 },
		{ n = "moos", f = moos(RGRUEN), b = 2.4, h = 1.6, B = 6, H = 3, oft = 2.4 },
		{ n = "blattrelief", f = blattrelief(c(150, 146, 122), c(166, 160, 136)), b = 2.6, h = 2.6, B = 3.6, H = 3.6, oft = 0.8 },
		{ n = "stabfenster", f = stabfenster(c(160, 154, 130), c(98, 90, 70), c(66, 64, 52), 0), b = 2.4, h = 2.8, B = 3.4, H = 3.8, oft = 0.7 },
	}
	-- ---------- Kirschgarten ----------
	local PAPIER: Wandbau.Ding = { n = "papier", f = papier(0.45), b = 3.4, h = 2.6, B = 7.4, H = 4, oft = 2.4 }
	local ZWEIG: Wandbau.Ding = { n = "zweig", f = zweig, b = 2.8, h = 2.2, B = 5.4, H = 4, oft = 1.3 }
	local GARTEN: { Wandbau.Ding } = {
		PAPIER, ZWEIG, LEUCHTE,
		{ n = "schiebetuer", f = schiebetuer, b = 3.6, h = 6.2, B = 4.6, H = 6.6, boden = true, oft = 1.2 },
		{ n = "bambuszaun", f = bambuszaun, b = 2.6, h = 3, B = 5, H = 3.6, boden = true, oft = 1.2 },
	}

	return {
		tempelHof = { zuletzt = function() end, welt = { linien = hofLinien, dinge = HOF }, haus = { linien = function() end, dinge = { LEUCHTE } } },
		tempelRuine = { zuletzt = function() end, welt = { linien = function() if w.flaeche().y0 < 4 then ruineSockel() end end, dinge = RUINE }, haus = { linien = function() end, dinge = { LEUCHTE } } },
		tempelGarten = { kanten = true, zuletzt = function() end, welt = { linien = zimmerwerk, dinge = GARTEN }, haus = { linien = zimmerwerk, dinge = GARTEN } },
	}
end
