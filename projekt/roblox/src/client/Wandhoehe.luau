--!strict
-- Wandhoehe: Wandstile der Karten Turmarena (hoeheTurm), Mondbasis (hoeheMond) und Dachgarten (hoeheDach). Mauerwerk.luau sammelt sie ein; welche Karte welchen
-- Stil benutzt, steht in ihrem Bild (BildHoehe.luau: mauerwerk.stil). Bausteine und Werkzeug: Wandbau.luau.
-- Nichts ragt weiter als 0,6 Studs von der Wand ab, und zwei Platten übereinander brauchen mindestens 0,006 Studs Abstand (sonst flimmert es).
local Wandbau = require(script.Parent.Wandbau)

local c = Color3.fromRGB
local METALL, NEON, GLATT, BETON, ZIEGEL, BRETTER, ROSTBLECH = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Concrete, Enum.Material.Brick, Enum.Material.WoodPlanks, Enum.Material.CorrodedMetal
local GANZ = 99
local MAUERN: { [Enum.Material]: boolean } = { [BETON] = true, [ZIEGEL] = true, [METALL] = true, [ROSTBLECH] = true }

return function(w: Wandbau.Werkzeug, b: Wandbau.Bausteine): { [string]: Wandbau.Aussehen }
	local D = w.dinge
	local k, z, wahl, dunkler, heller = w.k, w.z, w.wahl, w.dunkler, w.heller
	local GLAS = c(62, 72, 78)

	-- Laufspuren enden über dem, was darunter hängt
	local function rinnen(x: number, y: number, bb: number, n: number, tief: number, f: Color3)
		for _, r in w.flaeche().davor do
			if r[4] < y + 0.05 and r[1] < x + bb / 2 + 0.2 and r[3] > x - bb / 2 - 0.2 then tief = math.min(tief, y - r[4] - 0.08) end
		end
		if tief > 0.3 then w.schlieren(x, y, bb, n, tief, f) end
	end
	-- Sprossenfenster mit zwei aufgeklappten Holzläden und steinerner Bank. brennt: wie oft Licht dahinter ist
	local function ladenfenster(laeden: { Color3 }, stein: Color3, warm: Color3, brennt: number): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local voll = w.stufe() >= 3
			local B, H = math.min(bb, 4.2) - 0.4, math.min(hh, 3.8) - 0.6
			local mitte, an = B * 0.5, z() < brennt
			local f: Color3 = wahl(laeden)
			k(x, y, mitte + 0.3, H, 0.13, stein, BETON)
			k(x, y, mitte, H - 0.3, 0.155, if an then dunkler(warm, z() * 0.2) else GLAS, if an then NEON else GLATT)
			k(x, y, 0.1, H - 0.3, 0.2, heller(f, 0.35), GLATT)
			k(x, y + H * 0.12, mitte, 0.1, 0.19, heller(f, 0.35), GLATT)
			w.stoff("sockel")
			k(x, y - H / 2 - 0.02, mitte + 0.6, 0.22, 0.4, stein, BETON)
			w.stoff("holz")
			for _, s in { -1, 1 } do k(x + s * (mitte / 2 + 0.15 + B * 0.12), y, B * 0.23, H - 0.06, 0.17 + s * 0.008, f, BRETTER) end
			w.stoff(nil)
			if voll then
				for _, s in { -1, 1 } do
					for _, q in { -0.32, 0.32 } do k(x + s * (mitte / 2 + 0.15 + B * 0.12), y + q * H, B * 0.23 - 0.06, 0.14, 0.12, dunkler(f, 0.25), GLATT, nil, 0.1) end
				end
				rinnen(x, y - H / 2 - 0.14, mitte + 0.4, 3, 1.6, dunkler(w.flaeche().farbe, 0.2))
			end
		end
	end
	-- Der Putz ist abgefallen, darunter schauen Ziegel heraus
	local function schaden(ziegel: { Color3 }): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local B, H = math.min(bb, 5) - 0.3, math.min(hh, 3.6) - 0.3
			local n = if w.stufe() >= 3 then math.clamp(math.floor(H / 0.6), 3, 5) else 3
			local f: Color3, reihe = wahl(ziegel), H / n
			w.stoff("ziegel")
			for i = 1, n do
				local breit = B * (0.4 + 0.5 * math.sin((i - 0.4) / n * math.pi)) * (0.76 + z() * 0.24)
				k(x + (z() - 0.5) * (B - breit) * 0.8, y - H / 2 + (i - 0.5) * reihe, breit, reihe + 0.01, 0.042 + (i % 2) * 0.032, f, ZIEGEL)
			end
			w.stoff(nil)
		end
	end
	-- Schalbeton: die Löcher der Anker, je vier im Rechteck, darunter eine dünne Kalkspur
	local function anker(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 4.6) - 1, math.min(hh, 4) - 1
		local f = dunkler(w.flaeche().farbe, 0.5)
		for _, s in { -1, 1 } do
			for _, q in { -1, 1 } do w.rund(x + s * B / 2, y + q * H / 2, 0.26, 0.03, f, GLATT) end
			if w.stufe() >= 3 then rinnen(x + s * B / 2, y - H / 2 - 0.12, 0.3, 1, 1.2, heller(w.flaeche().farbe, 0.2)) end
		end
	end
	-- Verteilerdose, von der Leitungen durchhängen
	local function kabel(dose: Color3, leitung: Color3): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local B, H = math.min(bb, 7) - 0.4, math.min(hh, 2.4)
			k(x - B / 2 + 0.4, y + H * 0.2, 0.7, 0.9, 0.34, dose, METALL)
			k(x + B / 2 - 0.25, y + H * 0.24, 0.4, 0.4, 0.24, dunkler(dose, 0.3), METALL)
			for j = 0, if w.stufe() >= 3 then 1 else 0 do
				local px, py = x - B / 2 + 0.7, y + H * 0.2 - j * 0.2
				for i = 1, 5 do
					local t = i / 5
					local qx, qy = x - B / 2 + 0.7 + (B - 1) * t, y + H * (0.2 + t * 0.04) - j * 0.2 - math.sin(t * math.pi) * (0.5 + j * 0.34)
					w.stab(px, py, qx, qy, 0.09, 0.09, leitung, GLATT, 0.06 + j * 0.1)
					px, py = qx, qy
				end
			end
		end
	end
	-- Über einem Tor fängt die Wand erst in der Höhe der Leitung an, und an schmalen Türmen stünde sie zu weit ab: dort keine
	local function nurGanz(leitung: () -> ()): () -> ()
		return function()
			local F = w.flaeche()
			if F.y0 < 4 and F.x1 - F.x0 > 13 then leitung() end
		end
	end

	-- Vor einem großen runden Fenster biegt das Rohr in die Wand ab, statt an den Rahmen zu stoßen
	local function vorRund(leitung: () -> ()): () -> ()
		return function()
			local F = w.flaeche()
			local alle = F.davor
			local l = {}
			for _, r in alle do
				if r[7] and r[3] - r[1] > 5 and r[3] - r[1] < 7 then
					r = table.clone(r)
					r[7], r[8] = nil :: any, nil :: any
				end
				table.insert(l, r)
			end
			F.davor = l
			leitung()
		end
	end

	-- ---------- Turmarena ----------
	-- Derselbe Farbplan wie in BildHoehe.luau: Norden Ziegelrot, Mitte Ocker, Süden Blaugrün
	local ZIEGELROT, OCKER, PETROL = c(150, 98, 78), c(172, 144, 90), c(104, 144, 140)
	local function sockelIn(farbe: Color3): () -> ()
		return b.tafeln({ farbe = farbe, deckt = 0.9, hoch = 3.05, stoff = BETON, schienen = false, leiste = c(132, 124, 108) })
	end
	local rot, ocker, petrol = sockelIn(ZIEGELROT), sockelIn(OCKER), sockelIn(PETROL)
	local function turmSockel()
		local F = w.flaeche()
		local ort = F.cf.Position.Z
		if F.y0 < 4 then (if ort < -15 then rot elseif ort > 15 then petrol else ocker)() end
		-- Türme: je Ebene ein Gesims und ein eigener Ton
		if F.y1 > 12 and F.x1 - F.x0 < 13 and w.stufe() >= 3 then
			for i, y in { 6.56, 12.2 } do
				if y < F.y1 - 1 then w.linie(true, y, 0.4, 0.14, c(168, 158, 138), BETON) end
				local f = ({ OCKER, c(214, 202, 176) })[i]
				if y + 1.9 < F.y1 then w.linie(true, y + 1.05, 1.5, 0.05, f, BETON) end
			end
		end
	end
	local WARM = c(214, 158, 92)
	local LEUCHTE: Wandbau.Ding = { n = "leuchte", f = b.leuchte(c(255, 210, 146)), b = 1.1, h = 1.6, B = 1.4, H = 2, oft = 0.6 }
	local FALLROHR: Wandbau.Ding = { n = "fallrohr", f = w.malt.fallrohr, b = 1.1, h = 6, B = 1.1, H = GANZ, oft = 0.9 }
	local T_FENSTER: Wandbau.Ding = { n = "ladenfenster", f = ladenfenster({ c(132, 146, 134), c(164, 118, 84), c(150, 134, 104) }, c(176, 166, 146), WARM, 0.35), b = 3, h = 3, B = 4.2, H = 3.8, oft = 2.2 }
	local T_TUER: Wandbau.Ding = { n = "stahltuer", f = b.stahltuer({ c(136, 148, 138), c(172, 126, 98), c(150, 144, 128) }, WARM), b = 3.5, h = 6.5, B = 3.5, H = 6.5, boden = true, oft = 1.4 }
	local T_SCHADEN: Wandbau.Ding = { n = "putzschaden", f = schaden({ c(172, 124, 100), c(164, 118, 96) }), b = 2.8, h = 2, B = 5, H = 3.6, oft = 1.4 }
	local T_ANKER: Wandbau.Ding = { n = "anker", f = anker, b = 3, h = 2.6, B = 4.6, H = 4, oft = 1.8 }
	local T_KABEL: Wandbau.Ding = { n = "kabel", f = kabel(c(140, 136, 124), c(60, 57, 52)), b = 4, h = 1.6, B = 7, H = 2.4, oft = 0.8 }

	-- ---------- Mondbasis ----------
	-- Runde Luke mit Bolzen, dahinter brennt warmes Licht
	local function bullauge(warm: Color3, brennt: number): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local d = math.min(bb, hh, 3.4) - 0.5
			local an = z() < brennt
			w.rund(x, y, d, 0.2, c(186, 182, 172), METALL)
			w.rund(x, y, d * 0.8, 0.24, c(96, 94, 90), METALL)
			w.rund(x, y, d * 0.66, 0.27, if an then dunkler(warm, z() * 0.2) else GLAS, if an then NEON else GLATT)
			k(x, y, 0.1, d * 0.68, 0.3, c(96, 94, 90), METALL)
			if w.stufe() < 3 then return end
			for i = 1, 6 do
				local a = i * math.pi / 3
				w.rund(x + math.cos(a) * d * 0.45, y + math.sin(a) * d * 0.45, 0.16, 0.265, c(120, 116, 108), METALL)
			end
		end
	end
	-- Abgenommene Klappe: Darunter liegt knittrige goldene Isolierfolie
	local function folie(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 3.8) - 0.5, math.min(hh, 3.2) - 0.5
		k(x, y, B, H, 0.08, c(112, 108, 100), METALL)
		local n = if w.stufe() >= 3 then 4 else 2
		for i = 1, n do
			k(x + ((i - 0.5) / n - 0.5) * (B - 0.3), y, (B - 0.3) / n, H - 0.3, 0.11 + (i % 2) * 0.05, heller(c(162, 140, 98), z() * 0.18), METALL, (z() - 0.5) * 0.03)
		end
	end
	-- Kühlrippen vor einer Rückwand (dicker als der Sockel, in den sie hineinragen)
	local function rippen(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 4) - 0.4, math.min(hh, 4.4) - 0.4
		k(x, y, B, H, 0.084, c(120, 117, 110), METALL)
		local n = if w.stufe() >= 3 then math.floor(B / 0.42) else 4
		for i = 1, n do k(x + ((i - 0.5) / n - 0.5) * (B - 0.2), y, 0.13, H - 0.36, 0.36, c(176, 172, 162), METALL) end
		for _, s in { -1, 1 } do k(x, y + s * (H / 2 - 0.15), B + 0.06, 0.2, 0.41, c(146, 142, 134), METALL) end
	end
	local MONDLICHT = c(236, 176, 104)
	local M_LUKE: Wandbau.Ding = { n = "bullauge", f = bullauge(MONDLICHT, 0.7), b = 2.4, h = 2.4, B = 3.4, H = 3.4, oft = 2 }
	local M_TUER: Wandbau.Ding = { n = "stahltuer", f = b.stahltuer({ c(196, 192, 182), c(190, 134, 86), c(164, 166, 164) }, MONDLICHT), b = 3.5, h = 6.5, B = 3.5, H = 6.5, boden = true, oft = 1.4 }
	local M_FOLIE: Wandbau.Ding = { n = "folie", f = folie, b = 2.4, h = 2.2, B = 3.8, H = 3.2, oft = 1.1 }
	local M_ROHR: Wandbau.Ding = { n = "rohre", f = b.steigrohre({ c(192, 188, 178), c(178, 122, 78), c(136, 138, 138) }, c(150, 84, 60)), b = 2, h = 4.6, B = 2.9, H = GANZ, oft = 1 }
	local M_RIPPEN: Wandbau.Ding = { n = "kuehlrippen", f = rippen, b = 2.8, h = 3, B = 4.2, H = 4.6, oft = 1.1 }
	local M_KABEL: Wandbau.Ding = { n = "kabel", f = kabel(c(178, 174, 164), c(66, 64, 62)), b = 4, h = 1.6, B = 7, H = 2.4, oft = 0.9 }
	local mondSockel = b.tafeln({ farbe = c(158, 154, 146), deckt = 0.86, hoch = 2.4, stoff = METALL, abstand = 9.4, leiste = c(126, 122, 114) }) -- unten setzt sich der Staub ab

	-- ---------- Dachgarten ----------
	-- Einzelne Ziegel stehen vor, andere sind heller gebrannt; jeder Platz im Verband nur einmal, sonst steckten zwei ineinander und flimmerten
	local function ziegel(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 5) - 0.3, math.min(hh, 4) - 0.3
		local quer, hoch = math.floor((B - 0.5) / 1.05), math.floor(H / 0.5)
		local plaetze: { { number } } = {}
		for r = 0, hoch - 1 do
			for s = 0, quer - 1 do table.insert(plaetze, { r, s }) end
		end
		local f = w.flaeche().farbe
		for i = 1, math.min(#plaetze, if w.stufe() >= 3 then 11 else 6) do
			local p = table.remove(plaetze, 1 + math.floor(z() * #plaetze) % #plaetze) :: { number }
			k(x + (p[2] - (quer - 1) / 2 + (p[1] % 2) * 0.5 - 0.25) * 1.05, y - H / 2 + (p[1] + 0.5) * 0.5, 0.98, 0.42, 0.041 + (i % 3) * 0.043, wahl({ heller(f, 0.16), dunkler(f, 0.2), f:Lerp(c(206, 150, 112), 0.5) }), ZIEGEL)
		end
	end
	local dachSockel = b.tafeln({ farbe = c(168, 160, 146), deckt = 0.94, hoch = 1.75, stoff = BETON, schienen = false, leiste = c(132, 130, 112) })
	local G_FENSTER: Wandbau.Ding = { n = "ladenfenster", f = ladenfenster({ c(112, 138, 118), c(122, 140, 150), c(168, 140, 104) }, c(204, 192, 170), WARM, 0.5), b = 3, h = 3, B = 4.2, H = 3.8, oft = 2 }
	local G_TUER: Wandbau.Ding = { n = "stahltuer", f = b.stahltuer({ c(126, 148, 130), c(164, 124, 92), c(138, 146, 148) }, WARM), b = 3.5, h = 6.5, B = 3.5, H = 6.5, boden = true, oft = 1.1 }
	local G_RANK: Wandbau.Ding = { n = "rankgitter", f = w.malt.rankgitter, b = 2.6, h = 4.2, B = 4, H = 7.6, boden = true, oft = 1.2 }
	local G_KABEL: Wandbau.Ding = { n = "kabel", f = kabel(c(150, 146, 136), c(58, 54, 50)), b = 4, h = 1.6, B = 7, H = 2.4, oft = 0.8 }
	local G_FLECK: Wandbau.Ding = { n = "ziegelflecken", f = ziegel, b = 2.6, h = 2.2, B = 5, H = 4, oft = 1.2 }

	return {
		hoeheTurm = {
			kanten = true,
			leitung = nurGanz(b.leitung({ nur = MAUERN, farbe = c(168, 158, 138), rost = c(150, 108, 80), stahl = c(140, 134, 122) })),
			zuletzt = function() end,
			welt = { linien = turmSockel, dinge = { T_FENSTER, T_TUER, T_ANKER, T_SCHADEN, FALLROHR, T_KABEL, D.luefter, D.schaltkasten, LEUCHTE } },
			haus = { linien = function() end, dinge = { LEUCHTE, T_KABEL } },
			nach = { [ZIEGEL] = { linien = turmSockel, dinge = { T_FENSTER, FALLROHR, T_KABEL, LEUCHTE } } },
		},
		hoeheMond = {
			leitung = nurGanz(vorRund(b.leitung({ nur = MAUERN, farbe = c(196, 190, 178), rost = c(178, 126, 84), stahl = c(146, 146, 142) }))),
			zuletzt = function() end,
			welt = { linien = mondSockel, dinge = { M_LUKE, M_TUER, M_FOLIE, M_RIPPEN, M_ROHR, M_KABEL, D.luefter, D.schaltkasten, LEUCHTE } },
			haus = { linien = function() end, dinge = { LEUCHTE, M_KABEL } },
		},
		hoeheDach = {
			leitung = nurGanz(b.leitung({ nur = MAUERN, farbe = c(150, 118, 90), rost = c(124, 132, 120), stahl = c(128, 122, 112) })),
			zuletzt = b.handlauf({ nur = MAUERN, farbe = c(150, 116, 84), hoch = 3.36 }),
			welt = { linien = function()
				local F = w.flaeche()
				dachSockel()
				if F.y1 > 9 and F.x1 - F.x0 > 4 and w.stufe() >= 3 then w.linie(true, 7.08, 0.42, 0.1, c(206, 194, 172), BETON) end -- Gesims
			end, dinge = { G_FENSTER, G_TUER, G_RANK, G_FLECK, FALLROHR, G_KABEL, D.luefter, D.schaltkasten, LEUCHTE } },
			haus = { linien = function() end, dinge = { LEUCHTE, G_KABEL } },
		},
	}
end
