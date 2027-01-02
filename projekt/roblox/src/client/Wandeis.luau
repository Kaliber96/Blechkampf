--!strict
-- Wandeis: Wandstile der Karten Gletscher (eisGletscher) und Frostfestung (eisBurg). Mauerwerk.luau sammelt sie ein; welche Karte welchen Stil benutzt, steht in ihrem Bild
-- (BildEis.luau: mauerwerk.stil). Bausteine und Werkzeug: Wandbau.luau.
-- Nichts ragt weiter als 0,6 Studs von der Wand ab, und zwei Platten übereinander brauchen mindestens 0,006 Studs Abstand (sonst flimmert es). Keine Zeichen, keine Wappen, keine Schrift.
local Wandbau = require(script.Parent.Wandbau)

local c = Color3.fromRGB
local M = Enum.Material
local GLATT, NEON, EIS, FIRN, SCHNEE, HOLZ, BRETTER, METALL, ZIEGEL = M.SmoothPlastic, M.Neon, M.Ice, M.Glacier, M.Snow, M.Wood, M.WoodPlanks, M.Metal, M.Brick

return function(w: Wandbau.Werkzeug, b: Wandbau.Bausteine): { [string]: Wandbau.Aussehen }
	local k, z, dunkler, heller = w.k, w.z, w.dunkler, w.heller
	local function voll(): boolean return w.stufe() >= 3 end
	-- Mitte eines gedrehten Teils so, dass es in seinem Platz bleibt (halb = halbe Breite des Platzes, g = Größe des Teils)
	local function drin(wo: number, mitte: number, halb: number, g: number): number
		local weg = math.max(0, halb - g * 0.62)
		return math.clamp(wo, mitte - weg, mitte + weg)
	end
	local FLOCKE = c(232, 230, 224)
	-- Zapfen: oben dick, unten dünn
	local function zapfen(x: number, oben: number, lang: number, vor: number, f: Color3)
		k(x, oben - lang * 0.24, 0.2, lang * 0.5, 0.18, f, EIS, nil, vor)
		k(x, oben - lang * 0.62, 0.12, lang * 0.4, 0.11, f, EIS, nil, vor + 0.03)
		if voll() then k(x, oben - lang * 0.88, 0.06, lang * 0.26, 0.06, f, EIS, nil, vor + 0.055) end
	end
	-- Vorsprung mit Schnee darauf, darunter hängen Zapfen
	local function sims(stein: Color3, stoff: Enum.Material, wofuer: string): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local B, o = math.min(bb, 7) - 0.4, y + math.min(hh, 3) / 2 - 0.3
			w.stoff(wofuer)
			k(x, o - 0.16, B, 0.34, 0.36, stein, stoff)
			w.stoff(nil)
			k(x, o + 0.09, B + 0.12, 0.19, 0.44, FLOCKE, SCHNEE)
			local n = if voll() then math.max(3, math.floor(B / 0.62)) else 3
			for i = 1, n do zapfen(x + ((i - 0.5) / n - 0.5) * (B - 0.2) + (z() - 0.5) * 0.12, o - 0.32, 0.5 + z() * z() * (math.min(hh, 3) - 1.3), 0.08, heller(c(196, 218, 232), z() * 0.2)) end
		end
	end

	-- ---------- Gletscher ----------
	local ORANGE, WEISS, STAHL = c(204, 116, 72), c(212, 212, 204), c(142, 152, 158)
	-- Spalte: klafft fast senkrecht, in der Mitte am weitesten, läuft oben und unten dünn aus; innen dunkler, an den Rändern helles, frisch gebrochenes Eis
	local function spalte(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 3.2) - 0.8, math.min(hh, 9) - 0.4
		local n = if voll() then 5 else 3
		local f = w.flaeche().farbe
		local hang = (z() - 0.5) * B * 0.5
		local px, py = x - hang, y + H / 2
		for i = 1, n do
			local qx, qy = x - hang + 2 * hang * i / n + (z() - 0.5) * 0.3, y + H / 2 - H * i / n
			local dick = 0.16 + 0.6 * math.sin((i - 0.5) / n * math.pi)
			w.stab(px, py, qx, qy, dick + 0.3, 0.04, heller(f, 0.24), EIS, 0.004 + i * 0.008)
			w.stab(px, py, qx, qy, dick, 0.04, f:Lerp(c(62, 128, 152), 0.6), EIS, 0.056 + i * 0.008)
			if voll() then w.stab(px, py, qx, qy, dick * 0.4, 0.04, f:Lerp(c(44, 104, 130), 0.72), EIS, 0.108 + i * 0.008) end
			px, py = qx, qy
		end
	end
	-- Schollen: schräge Platten übereinander, wie sie das Eis beim Schieben auftürmt
	local function schollen(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 6.4) - 0.3, math.min(hh, 4.6) - 0.3
		local n = if voll() then 6 else 3
		local f = w.flaeche().farbe
		w.stoff("eis")
		for i = 1, n do
			local breit, hoch = B * (0.34 + z() * 0.24), H * (0.24 + z() * 0.16)
			k(drin(x + (z() - 0.5) * B, x, B / 2, breit), y + ((i - 0.5) / n - 0.5) * (H - hoch), breit, hoch, 0.1 + i * 0.056, f:Lerp(if i % 2 == 0 then c(214, 236, 242) else c(92, 158, 180), 0.2 + z() * 0.3), EIS, (z() - 0.5) * 0.5)
		end
		w.stoff(nil)
	end
	-- Schichten: Jahrringe im Eis, helle und dunkle Bänder, leicht geneigt
	local function schichten(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 9) - 0.3, math.min(hh, 4) - 0.3
		local n = if voll() then 7 else 3
		local f = w.flaeche().farbe
		local neige = (z() - 0.5) * 0.06
		for i = 1, n do
			local breit = B * (0.6 + z() * 0.3)
			k(drin(x + (z() - 0.5) * B, x, B / 2, breit), y + ((i - 0.5) / n - 0.5) * (H - 0.6), breit, 0.12 + z() * 0.26, 0.066 + i * 0.011, f:Lerp(if i % 2 == 0 then c(222, 238, 244) else c(84, 150, 172), 0.36), FIRN, neige)
		end
	end
	-- Fixseil an Eisschrauben: So kommen die Forscher nach oben. Fast senkrecht, im Zickzack sähe es aus wie ein Blitz
	local function fixseil(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 2.2) - 0.8, math.min(hh, 9) - 0.5
		local n = if voll() then 5 else 3
		local px, py = x, y + H / 2
		for i = 1, n do
			local qx, qy = x + (if i % 2 == 0 then 0.1 else -0.1) * B * (0.5 + z() * 0.5), y + H / 2 - H * i / n
			w.stab(px, py, qx, qy, 0.09, 0.08, ORANGE, M.Leather, 0.16 + i * 0.006)
			w.rund(qx, qy, 0.2, 0.32, STAHL, METALL)
			px, py = qx, qy
		end
	end
	-- Messgerät: Kasten auf einer Schiene, Kabel hinauf
	local function messkasten(x: number, y: number, _bb: number, hh: number)
		k(x, y, 0.2, math.min(hh, 4.4) - 0.4, 0.105, STAHL, METALL)
		w.stoff("blech")
		k(x, y, 1.3, 1.5, 0.42, WEISS, METALL)
		w.stoff(nil)
		k(x, y + 0.86, 1.46, 0.14, 0.5, FLOCKE, SCHNEE)
		k(x, y - 0.42, 1.36, 0.2, 0.46, ORANGE, METALL)
		if not voll() then return end
		k(x, y + 0.24, 0.8, 0.44, 0.44, c(66, 86, 96), GLATT)
		w.rohr(x + 0.42, y + 0.94, y + math.min(hh, 4.4) / 2 - 0.2, 0.12, c(92, 96, 98), GLATT, 0.05)
	end
	-- Fenster der Hütten: weißer Rahmen, runde Ecken gibt es nicht, dafür Reif an der Scheibe
	local function lagerfenster(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 3) - 0.4, math.min(hh, 3.2) - 0.5
		k(x, y, B, H, 0.14, WEISS, HOLZ)
		k(x, y, B - 0.5, H - 0.5, 0.17, c(74, 98, 112), GLATT)
		k(x, y - H / 2 + 0.34, B - 0.52, 0.22, 0.186, c(190, 212, 222), GLATT) -- Reif
		k(x, y - H / 2 - 0.04, B + 0.3, 0.2, 0.4, WEISS, HOLZ)
		k(x, y - H / 2 + 0.11, B + 0.2, 0.12, 0.36, FLOCKE, SCHNEE)
		if voll() then k(x, y, 0.12, H - 0.5, 0.215, WEISS, HOLZ) end
	end
	local function lagerlinien()
		local F = w.flaeche()
		w.linie(true, F.y0 + 0.3, 0.44, 0.15, c(132, 142, 148), METALL)
		if F.y1 - F.y0 < 3 then return end
		w.linie(true, F.y1 - 0.24, 0.36, 0.16, WEISS, HOLZ)
		if F.y1 - F.y0 > 4 then w.linie(true, F.y0 + 3.2, 0.3, 0.116, WEISS, HOLZ) end
		if voll() then w.spalten(5.2, function(x: number) w.linie(false, x, 0.26, 0.09, dunkler(F.farbe, 0.2), HOLZ) end) end
	end
	local function eislinien()
		local F = w.flaeche()
		if F.x1 - F.x0 < 3 then return end
		if F.y0 < 4 then w.linie(true, F.y0 + 0.34, 0.6, 0.2, FLOCKE, SCHNEE) end -- angewehter Schnee am Fuß
		if F.y1 > 5 then w.linie(true, F.y0 + 3.6, 0.34, 0.05, heller(F.farbe, 0.24), FIRN) end
		if F.y1 > 9 then w.linie(true, 7.4, 0.5, 0.062, dunkler(F.farbe, 0.16), EIS) end
	end
	local LEUCHTE: Wandbau.Ding = { n = "leuchte", f = b.leuchte(c(255, 214, 160)), b = 1.1, h = 1.6, B = 1.4, H = 2, oft = 0.6 }
	local GLETSCHER: { Wandbau.Ding } = {
		{ n = "spalte", f = spalte, b = 2, h = 3.4, B = 3.2, H = 9, oft = 2.2 },
		{ n = "schollen", f = schollen, b = 2.4, h = 1.9, B = 6.4, H = 4.6, oft = 2.4 },
		{ n = "schichten", f = schichten, b = 3, h = 1.6, B = 9, H = 4, oft = 1.8 },
		{ n = "sims", f = sims(c(150, 196, 212), EIS, "eis"), b = 2.2, h = 1.9, B = 7, H = 3, oft = 1.6 },
		{ n = "fixseil", f = fixseil, b = 1.4, h = 4.4, B = 2.2, H = 9, oft = 0.7 },
		{ n = "messkasten", f = messkasten, b = 1.7, h = 2.6, B = 2, H = 4.4, oft = 0.8 },
		LEUCHTE,
	}
	local LAGER: { Wandbau.Ding } = {
		{ n = "lagerfenster", f = lagerfenster, b = 2, h = 2.2, B = 3, H = 3.2, oft = 1.8 },
		{ n = "stahltuer", f = b.stahltuer({ c(110, 146, 156), c(196, 196, 188) }), b = 3.5, h = 6.5, B = 3.5, H = 6.5, boden = true, oft = 1 },
		{ n = "messkasten", f = messkasten, b = 1.7, h = 2.2, B = 2, H = 3, oft = 0.8 },
		w.dinge.luefter, LEUCHTE,
	}

	-- ---------- Frostfestung ----------
	local BALKEN, HELL, EISEN = c(138, 106, 76), c(204, 206, 210), c(82, 78, 76)
	-- Fackel in einem eisernen Halter, darüber Ruß an der Wand
	local function fackel(x: number, y: number, _bb: number, _hh: number)
		y -= 0.25 -- mitsamt Flamme und Ruß mittig in seinem Platz
		if voll() then k(x, y + 1, 0.5, 0.9, 0.02, dunkler(w.flaeche().farbe, 0.3), GLATT) end
		k(x, y - 0.5, 0.34, 0.9, 0.08, EISEN, METALL)
		k(x, y - 0.3, 0.12, 0.12, 0.4, EISEN, METALL)
		w.stab(x, y - 0.9, x, y + 0.24, 0.2, 0.2, BALKEN, HOLZ, 0.2)
		w.rohr(x, y + 0.06, y + 0.3, 0.42, EISEN, METALL, 0.09)
		k(x, y + 0.52, 0.32, 0.46, 0.3, c(255, 158, 74), NEON, nil, 0.15)
		k(x + 0.02, y + 0.84, 0.18, 0.36, 0.18, c(255, 206, 124), NEON, nil, 0.21)
	end
	-- Schießscharte in einer Fassung aus hellen Steinen
	local function scharte(x: number, y: number, bb: number, hh: number)
		local H = math.min(hh, 3.8) - 0.5
		k(x, y, 0.5, H - 0.5, 0.126, c(62, 58, 58), GLATT)
		local n = if voll() then 5 else 3
		for i = 1, n do
			local breit = 0.5 + (i % 2) * 0.24
			local py = y + ((i - 0.5) / n - 0.5) * (H - 0.4)
			for _, s in { -1, 1 } do k(x + s * (0.24 + breit / 2), py, breit, (H - 0.4) / n - 0.06, 0.16 + (i % 2) * 0.014, dunkler(HELL, z() * 0.12), M.Limestone) end
		end
		for _, s in { -1, 1 } do k(x, y + s * (H / 2 - 0.1), math.min(bb, 2.2) - 0.3, 0.28, 0.21, heller(HELL, 0.06), M.Limestone) end
		k(x, y - H / 2 + 0.11, math.min(bb, 2.2) - 0.4, 0.14, 0.24, FLOCKE, SCHNEE)
	end
	-- Einzelne Steine stehen vor, manche haben sich dunkel verfärbt
	local function steine(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 7) - 0.3, math.min(hh, 4) - 0.3
		local reihen = math.clamp(math.floor(H / 0.9), 1, 4)
		local f = w.flaeche().farbe
		w.stoff("stein")
		for i = 1, reihen do
			local n = math.max(if reihen == 1 then 3 else 2, math.floor(B / (if voll() then 1.7 else 3.2)))
			for j = 1, n do
				if voll() and n > 3 and z() < 0.25 then continue end
				local breit = B / n * (0.62 + z() * 0.3)
				k(x + ((j - 0.5) / n - 0.5) * B + ((i % 2) - 0.5) * (B / n - breit) * 0.8, y + ((i - 0.5) / reihen - 0.5) * H, breit, H / reihen * 0.8, 0.09 + ((i + j) % 4) * 0.045, heller(dunkler(f, 0.16), z() * 0.26), ZIEGEL)
			end
		end
		w.stoff(nil)
	end
	-- Fachwerk vor dem Stein: zwei Pfosten, Riegel, kurze Streben, dazwischen Bretter
	local function schalung(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 6) - 0.5, math.min(hh, 6.6) - 0.3
		local u = y - hh / 2 + 0.02
		w.stoff("holz")
		for i, s in { -1, 1 } do k(x + s * (B / 2 - 0.3), u + (H - 0.5) / 2, 0.56, H - 0.5, 0.42 + i * 0.012, dunkler(BALKEN, z() * 0.12), HOLZ) end
		k(x, u + H - 0.27, B + 0.2, 0.54, 0.48, heller(BALKEN, 0.05), HOLZ)
		for i, s in { -1, 1 } do w.stab(x + s * (B / 2 - 0.5), u + H * 0.62, x + s * (B / 2 - 1.5), u + H - 0.56, 0.34, 0.3, BALKEN, HOLZ, 0.02 + i * 0.012) end
		w.stoff("bretter")
		local n = if voll() then 6 else 2
		for i = 1, n do k(x, u + (i - 0.35) / n * (H - 0.9), B - 0.9, (H - 0.9) / n * (0.7 + z() * 0.2), 0.11 + (i % 2) * 0.02, dunkler(c(160, 126, 92), z() * 0.2 - 0.05), BRETTER, (z() - 0.5) * 0.03) end
		w.stoff(nil)
		k(x, u + H + 0.08, B + 0.1, 0.16, 0.44, FLOCKE, SCHNEE)
	end
	-- Schweres Holztor mit Eisenbändern in einer Fassung aus Stein
	local function holztor(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 4.4) - 0.4, math.min(hh, 6.8) - 0.4
		local u = y - hh / 2 + 0.02
		w.stoff("bruch")
		for _, s in { -1, 1 } do k(x + s * (B / 2 - 0.28), u + (H - 0.6) / 2, 0.56, H - 0.6, 0.34, HELL, ZIEGEL) end
		k(x, u + H - 0.3, B + 0.2, 0.6, 0.38, HELL, ZIEGEL)
		w.stoff("bretter")
		local n = if voll() then 4 else 1
		for i = 1, n do k(x + ((i - 0.5) / n - 0.5) * (B - 1.12), u + (H - 0.6) / 2, (B - 1.12) / n - 0.04, H - 0.62, 0.17 + (i % 2) * 0.02, dunkler(c(146, 110, 78), z() * 0.14), BRETTER) end
		w.stoff(nil)
		for _, v in { 0.16, 0.66 } do k(x, u + H * v, B - 1.34, 0.26, 0.235, EISEN, METALL) end
		if not voll() then return end
		w.rund(x + B * 0.2, u + H * 0.42, 0.42, 0.26, EISEN, METALL)
		w.rund(x + B * 0.2, u + H * 0.42, 0.22, 0.29, dunkler(BALKEN, 0.3), HOLZ)
	end
	-- Fenster mit Läden aus Brettern, dahinter brennt Licht
	local function ladenfenster(x: number, y: number, bb: number, hh: number)
		local laeden = bb > 3.4
		local B, H = (if laeden then math.min(bb, 4.8) * 0.5 else math.min(bb, 2.8) - 0.3), math.min(hh, 3.4) - 0.6
		w.stoff("holz")
		k(x, y, B, H, 0.14, BALKEN, HOLZ)
		w.stoff(nil)
		k(x, y, B - 0.46, H - 0.46, 0.17, c(232, 176, 108), NEON)
		k(x, y, 0.12, H - 0.46, 0.22, BALKEN, HOLZ)
		if voll() then k(x, y, B - 0.46, 0.12, 0.232, BALKEN, HOLZ) end
		k(x, y - H / 2 - 0.02, B + 0.3, 0.2, 0.4, BALKEN, HOLZ)
		k(x, y - H / 2 + 0.13, B + 0.2, 0.12, 0.36, FLOCKE, SCHNEE)
		if not laeden then return end
		local breit = math.min(bb, 4.8) * 0.2
		w.stoff("bretter")
		for i, s in { -1, 1 } do k(x + s * (B / 2 + breit / 2 + 0.12), y, breit, H - 0.1, 0.1 + i * 0.01, c(152, 92, 72), BRETTER) end
		w.stoff(nil)
	end
	local burgSockel = b.tafeln({ farbe = c(158, 161, 167), deckt = 0.85, hoch = 2.2, stoff = ZIEGEL, schienen = false, leiste = c(142, 144, 150) })
	local function burglinien()
		local F = w.flaeche()
		if F.y0 < 4 then burgSockel() end
		if F.y1 > 7 and F.x1 - F.x0 > 3 and voll() then
			w.stoff("holz")
			w.linie(true, 6.9, 0.44, 0.2, BALKEN, HOLZ) -- Ringbalken
			w.stoff(nil)
			w.linie(true, 7.19, 0.13, 0.1875, FLOCKE, SCHNEE)
		end
	end
	local function hauslinien()
		local F = w.flaeche()
		w.stoff("holz")
		w.linie(true, F.y0 + 0.3, 0.44, 0.15, dunkler(BALKEN, 0.12), HOLZ)
		if F.y1 - F.y0 > 4 then w.linie(true, F.y1 - 0.4, 0.42, 0.16, BALKEN, HOLZ) end
		w.spalten(5.6, function(x: number) w.linie(false, x, 0.36, 0.13, BALKEN, HOLZ) end)
		if F.y1 - F.y0 > 4 then w.linie(true, F.y0 + 3.3, 0.3, 0.116, heller(BALKEN, 0.06), HOLZ) end
		w.stoff(nil)
	end
	local FACKEL: Wandbau.Ding = { n = "fackel", f = fackel, b = 1.1, h = 2.4, B = 1.4, H = 2.8, oft = 3 }
	local LADEN: Wandbau.Ding = { n = "ladenfenster", f = ladenfenster, b = 2, h = 2.3, B = 4.8, H = 3.4, oft = 1.6 }
	local BURG: { Wandbau.Ding } = {
		{ n = "steine", f = steine, b = 2, h = 1.3, B = 7, H = 4, oft = 2.4 },
		{ n = "sims", f = sims(HELL, M.Limestone, "fels"), b = 2.2, h = 1.7, B = 7, H = 3, oft = 2 },
		{ n = "schalung", f = schalung, b = 3.6, h = 5, B = 6, H = 6.6, boden = true, oft = 1.6 },
		{ n = "scharte", f = scharte, b = 1.8, h = 2.6, B = 2.2, H = 3.8, oft = 1.4 },
		{ n = "holztor", f = holztor, b = 3.4, h = 5.6, B = 4.4, H = 6.8, boden = true, oft = 1.2 },
		{ n = "leiter", f = w.malt.leiter, b = 2.1, h = 5.4, B = 2.1, H = 9, boden = true, oft = 0.6 },
		LADEN, FACKEL,
	}
	local HAUS: { Wandbau.Ding } = {
		LADEN, FACKEL,
		{ n = "brennholz", f = w.malt.brennholz, b = 2.8, h = 2.6, B = 4.4, H = 2.6, boden = true, oft = 1.2 },
		{ n = "seilrolle", f = w.malt.seilrolle, b = 2.2, h = 2.8, B = 2.8, H = 3, oft = 0.6 },
	}

	local function nichts() end
	return {
		eisGletscher = { zuletzt = nichts, welt = { linien = eislinien, dinge = GLETSCHER }, haus = { linien = lagerlinien, dinge = LAGER } },
		eisBurg = { zuletzt = nichts, welt = { linien = burglinien, dinge = BURG }, haus = { linien = hauslinien, dinge = HAUS } },
	}
end
