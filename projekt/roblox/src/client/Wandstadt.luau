--!strict
-- Wandstadt: Wandstile der Karten Großstadt (stadtHof) und Werkhalle (stadtWerk). Mauerwerk.luau sammelt sie ein; welche Karte welchen Stil benutzt, steht in ihrem
-- Bild (BildStadt.luau: mauerwerk.stil). Bausteine und Werkzeug: Wandbau.luau.
-- Nichts ragt weiter als 0,6 Studs von der Wand ab, und zwei Platten übereinander brauchen mindestens 0,006 Studs Abstand (sonst flimmert es).
local Wandbau = require(script.Parent.Wandbau)

local c = Color3.fromRGB
local METALL, NEON, GLATT, BETON, ZIEGEL, BRETTER, ROSTBLECH = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Concrete, Enum.Material.Brick, Enum.Material.WoodPlanks, Enum.Material.CorrodedMetal
local GANZ = 99
local MAUERN: { [Enum.Material]: boolean } = { [BETON] = true, [ZIEGEL] = true, [METALL] = true, [ROSTBLECH] = true }

return function(w: Wandbau.Werkzeug, b: Wandbau.Bausteine): { [string]: Wandbau.Aussehen }
	local D = w.dinge
	local k, z, wahl, dunkler, heller = w.k, w.z, w.wahl, w.dunkler, w.heller
	local STAHL, ALTROT, GLAS = c(78, 82, 82), c(120, 62, 48), c(50, 58, 63)

	-- Laufspuren enden über dem, was darunter hängt (Türsturz, Lampe, Rohr)
	local function rinnen(x: number, y: number, b_: number, n: number, tief: number, f: Color3)
		for _, r in w.flaeche().davor do
			if r[4] < y + 0.05 and r[1] < x + b_ / 2 + 0.2 and r[3] > x - b_ / 2 - 0.2 then tief = math.min(tief, y - r[4] - 0.08) end
		end
		if tief > 0.3 then w.schlieren(x, y, b_, n, tief, f) end
	end
	-- Vergittertes Fenster in einer Laibung aus Beton. warm: Licht dahinter, brennt: wie oft
	local function gitterfenster(rahmen: Color3, warm: Color3, brennt: number): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local F, voll = w.flaeche(), w.stufe() >= 3
			local B, H = math.min(bb, 3.7) - 0.5, math.min(hh, 3.5) - 0.5
			local an = z() < brennt
			k(x, y, B, H, 0.14, rahmen, BETON)
			k(x, y, B - 0.44, H - 0.44, 0.17, if an then warm else GLAS, if an then NEON else GLATT)
			w.stoff("sockel")
			k(x, y - H / 2 - 0.02, B + 0.3, 0.24, 0.38, heller(rahmen, 0.05), BETON)
			w.stoff(nil)
			local n = if voll then 6 else 3
			for i = 1, n do k(x + (i - (n + 1) / 2) * (B - 0.5) / n, y + 0.06, 0.09, H - 0.24, 0.08, STAHL, METALL, nil, 0.25) end
			for _, s in { -1, 1 } do k(x, y + s * (H / 2 - 0.42), B - 0.24, 0.12, 0.07, dunkler(STAHL, 0.2), METALL, nil, 0.19) end
			if voll then rinnen(x, y - H / 2 - 0.16, B * 0.95, 4, 2, dunkler(F.farbe, 0.24)) end
		end
	end
	-- Hohes Fabrikfenster: viele kleine Scheiben in einem Stahlrahmen, einzelne ausgetauscht, blind oder herausgebrochen
	local function fabrikfenster(rahmen: Color3, warm: Color3, brennt: number): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local F, voll = w.flaeche(), w.stufe() >= 3
			local B, H = math.min(bb, 6.4) - 0.5, math.min(hh, 4.6) - 0.5
			local an = z() < brennt
			local nx, ny = math.max(2, math.floor(B / 1.15 + 0.5)), math.max(2, math.floor(H / 1.15 + 0.5))
			w.stoff("sockel")
			k(x, y - H / 2 - 0.06, B + 0.5, 0.3, 0.4, c(128, 122, 112), BETON)
			k(x, y + H / 2 + 0.12, B + 0.5, 0.36, 0.2, c(128, 122, 112), BETON)
			w.stoff(nil)
			if an then -- ungleich hell, und kein leuchtendes Stück länger als 3 Studs; oben und unten bleibt das Glas blind
				local teile = math.max(1, math.ceil(B / 2.8))
				if H > 2.9 then k(x, y, B - 0.02, H, 0.08, dunkler(warm, 0.55), GLATT) end
				for i = 1, teile do k(x + ((i - 0.5) / teile - 0.5) * B, y, B / teile, math.min(H, 2.9), 0.115, dunkler(warm, z() * 0.3), NEON) end
			else
				k(x, y, B, H, 0.1, GLAS, GLATT)
			end
			local f = dunkler(rahmen, 0.1)
			for i = 0, nx do k(x + (i / nx - 0.5) * (B - 0.14), y, if i == 0 or i == nx then 0.2 else 0.1, H, 0.2, f, METALL) end
			for i = 0, ny do k(x, y + (i / ny - 0.5) * (H - 0.14), B, if i == 0 or i == ny then 0.2 else 0.1, 0.18, f, METALL) end
			for n = 1, if voll then 2 + math.floor(z() * 3) else 1 do
				local i, j = math.floor(z() * nx), math.floor(z() * ny)
				k(x + ((i + 0.5) / nx - 0.5) * (B - 0.14), y + ((j + 0.5) / ny - 0.5) * (H - 0.14), B / nx - 0.1, H / ny - 0.1, 0.13 + n * 0.02, wahl({ c(118, 122, 116), c(92, 100, 98), c(26, 28, 30), c(134, 112, 80) }), GLATT)
			end
			if voll then rinnen(x, y - H / 2 - 0.22, B * 0.95, 5, 1.8, dunkler(F.farbe, 0.26)) end
		end
	end
	-- Der Putz ist abgefallen: Darunter schauen Ziegel heraus, Reihe für Reihe verschieden breit. am Boden sitzt der Schaden meist
	local function putzschaden(ziegel: { Color3 }): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local F = w.flaeche()
			local B, H = math.min(bb, 5.4) - 0.3, math.min(hh, 4) - 0.3
			local n = if w.stufe() >= 3 then math.clamp(math.floor(H / 0.62), 3, 6) else 3
			local f: Color3 = wahl(ziegel)
			local reihe, mitte = H / n, (z() - 0.5) * 0.3
			w.stoff("ziegel")
			for i = 1, n do
				local breit = B * (0.42 + 0.5 * math.sin((i - 0.4) / n * math.pi)) * (0.78 + z() * 0.22)
				k(x + mitte + (z() - 0.5) * (B - breit) * 0.8, y - H / 2 + (i - 0.5) * reihe, breit, reihe + 0.01, 0.042 + (i % 2) * 0.032, f, ZIEGEL)
			end
			w.stoff(nil)
			for _ = 1, if w.stufe() >= 3 then 2 else 0 do -- Risse laufen vom Loch weg
				local s = if z() < 0.5 then -1 else 1
				w.stab(x + s * B * 0.28, y + H * 0.2, x + s * B * (0.4 + z() * 0.08), y + H * (0.36 + z() * 0.12), 0.07, 0.03, dunkler(F.farbe, 0.45), GLATT)
			end
		end
	end
	-- Sperrholz oder Blech über einem Loch, schief angeschraubt
	local function verschlagen(farben: { Color3 }, stoff: string, mat: Enum.Material): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local B, H = math.min(bb, 3.9) - 0.5, math.min(hh, 4.4) - 0.5
			local f: Color3 = wahl(farben)
			local dreh = (z() - 0.5) * 0.05
			w.stoff(stoff)
			k(x, y, B, H, 0.12, f, mat, dreh)
			if z() < 0.6 and w.stufe() >= 3 then k(x + (z() - 0.5) * 0.5, y - H * 0.16, B * 0.7, H * 0.44, 0.2, heller(f, 0.08), mat, -dreh * 1.6) end
			w.stoff(nil)
			for _, s in { -1, 1 } do k(x, y + s * H * 0.36, B * 0.98, 0.26, 0.26, dunkler(f, 0.4), mat, dreh) end
			if w.stufe() >= 3 then rinnen(x, y - H / 2, B * 0.8, 3, 1.4, dunkler(w.flaeche().farbe, 0.24)) end
		end
	end
	-- Vordach aus Wellblech über einem Kellereingang: ragt nur einen halben Stud vor, wirft unten Schatten auf die Wand
	local function vordach(farbe: Color3, licht: Color3, farben: { Color3 }): Wandbau.Malt
		local tuer = b.stahltuer(farben, licht)
		return function(x: number, y: number, bb: number, hh: number)
			tuer(x, y, 3.5, 6.5)
			local u = y - 3.25
			if hh < 7.1 or bb < 4 then return end
			local B = math.min(bb, 4.4) - 0.2
			w.stoff("tuer")
			k(x, u + 6.86, B, 0.16, 0.56, farbe, ROSTBLECH)
			w.stoff(nil)
			for _, s in { -1, 1 } do w.stab(x + s * (B / 2 - 0.2), u + 6.3, x + s * (B / 2 - 0.2), u + 6.78, 0.12, 0.5, dunkler(STAHL, 0.2), METALL) end
			if w.stufe() >= 3 then rinnen(x, u + 6.78, 4, 4, 1.1, dunkler(w.flaeche().farbe, 0.28)) end
		end
	end
	-- Kabel: Verteilerdose, von der zwei, drei Leitungen durchhängen
	local function kabel(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 7) - 0.4, math.min(hh, 2.4)
		k(x - B / 2 + 0.4, y + H * 0.2, 0.7, 0.9, 0.34, c(112, 114, 110), METALL)
		k(x + B / 2 - 0.25, y + H * 0.24, 0.4, 0.4, 0.24, c(70, 72, 72), METALL)
		for j = 0, if w.stufe() >= 3 then 1 else 0 do
			local n = 5
			local px, py = x - B / 2 + 0.7, y + H * 0.2 - j * 0.2
			for i = 1, n do
				local t = i / n
				local qx, qy = x - B / 2 + 0.7 + (B - 1) * t, y + H * (0.2 + t * 0.04) - j * 0.2 - math.sin(t * math.pi) * (0.5 + j * 0.34)
				w.stab(px, py, qx, qy, 0.09, 0.09, c(38, 38, 40), GLATT, 0.06 + j * 0.1)
				px, py = qx, qy
			end
		end
	end
	-- Leisten übereinander hören überall ein Haar versetzt auf: Sonst lägen ihre Enden in einer Ebene und flackerten
	local function mitLuft(e: number, davor: { Wandbau.Rechteck }, malen: () -> ())
		local F = w.flaeche()
		local alle, weiter = F.davor, {}
		for _, r in davor do
			local q = table.clone(r)
			q[1], q[2], q[3], q[4] = r[1] - e, r[2] - e, r[3] + e, r[4] + e
			table.insert(weiter, q)
		end
		F.davor = weiter
		malen()
		F.davor = alle
	end
	-- Genietete Stahlstütze, flach in die Ziegelwand eingelassen: Flansch und Steg mit Lücken, wo Rohre davor laufen
	local function stuetze(farbe: Color3, x: number)
		local F = w.flaeche()
		w.stoff("schiene")
		w.linie(false, x, 0.86, 0.16, farbe, ROSTBLECH)
		if w.stufe() >= 3 then
			mitLuft(0.03, F.davor, function() w.linie(false, x, 0.24, 0.2, dunkler(farbe, 0.15), ROSTBLECH, F.y0 + 0.02, F.y1 - 0.02) end)
		end
		w.stoff(nil)
		-- Fenster und Türen kommen dazwischen; die Leitung oben läuft davor vorbei
		if F.y1 >= 9.9 then
			table.insert(F.davor, { x - 0.5, F.y0, x + 0.5, 7.5, 0.05, 0.2 })
			table.insert(F.davor, { x - 0.5, 9.8, x + 0.5, F.y1, 0.05, 0.2 })
		else
			table.insert(F.davor, { x - 0.5, F.y0, x + 0.5, F.y1, 0.05, 0.2 })
		end
	end

	-- ---------- Großstadt: Putz und Ziegel ----------
	local WARM = c(186, 128, 74)
	local LEUCHTE: Wandbau.Ding = { n = "leuchte", f = b.leuchte(c(255, 206, 140)), b = 1.1, h = 1.6, B = 1.4, H = 2, oft = 0.6 }
	local FALLROHR: Wandbau.Ding = { n = "fallrohr", f = w.malt.fallrohr, b = 1.1, h = 6, B = 1.1, H = GANZ, oft = 1 }
	local FENSTER: Wandbau.Ding = { n = "gitterfenster", f = gitterfenster(c(126, 123, 114), WARM, 0.42), b = 2.8, h = 2.8, B = 3.7, H = 3.5, oft = 2 }
	local TUER: Wandbau.Ding = { n = "stahltuer", f = vordach(c(112, 92, 78), WARM, { c(92, 104, 98), c(116, 74, 58), c(98, 100, 98), c(74, 86, 98) }), b = 3.5, h = 6.5, B = 4.4, H = 7.3, boden = true, oft = 1.5 }
	local KABEL: Wandbau.Ding = { n = "kabel", f = kabel, b = 4, h = 1.6, B = 7, H = 2.4, oft = 0.9 }
	local HOLZPLATTE: Wandbau.Ding = { n = "sperrholz", f = verschlagen({ c(150, 122, 88), c(136, 108, 78), c(122, 104, 82) }, "holz", BRETTER), b = 2.8, h = 2.6, B = 3.9, H = 4.4, oft = 0.9 }
	local SCHADEN: Wandbau.Ding = { n = "putzschaden", f = putzschaden({ c(132, 106, 92), c(124, 100, 88), c(138, 112, 96) }), b = 2.8, h = 2, B = 5.4, H = 4, oft = 1.8 }
	local ROHRE: Wandbau.Ding = { n = "rohre", f = b.steigrohre({ c(128, 130, 124), c(112, 74, 56), c(92, 100, 98) }, ALTROT), b = 1.9, h = 4.6, B = 3, H = GANZ, oft = 0.8 }
	-- ---------- Werkhalle: Ziegel, Stahl, große Fenster ----------
	local SPROSSEN: Wandbau.Ding = { n = "fabrikfenster", f = fabrikfenster(c(72, 86, 80), c(178, 118, 62), 0.4), b = 3.4, h = 3, B = 6.4, H = 4.6, oft = 2.2 }
	-- hellere Türen als in der Großstadt: Durch die Hallentore gesehen steht der dunkle Roboter genau davor
	local WERKTUER: Wandbau.Ding = { n = "stahltuer", f = vordach(c(112, 92, 78), WARM, { c(124, 136, 128), c(172, 132, 114), c(136, 136, 130), c(114, 126, 136) }), b = 3.5, h = 6.5, B = 4.4, H = 7.3, boden = true, oft = 1.5 }
	local BLECHPLATTE: Wandbau.Ding = { n = "blechplatte", f = verschlagen({ c(136, 126, 114), c(158, 126, 108), c(124, 132, 128) }, "tuer", ROSTBLECH), b = 2.8, h = 2.6, B = 3.9, H = 4.4, oft = 1 }
	local WERKROHR: Wandbau.Ding = { n = "rohre", f = b.steigrohre({ c(118, 76, 56), c(126, 124, 114), c(150, 122, 66) }, ALTROT), b = 1.9, h = 4.6, B = 3, H = GANZ, oft = 1.3 }

	-- Hängt oder steht unten schon viel (Fenster, Tafeln), blieben vom hohen Anstrich nur Flicken: dann ein halbhoher darunter, und wo auch dafür kein Platz ist, eine Fußleiste
	local function sockel(p: Wandbau.Tafeln): () -> ()
		local q = table.clone(p)
		q.hoch = 2.1
		local voll, halb = b.tafeln(p), b.tafeln(q)
		local function belegt(F: Wandbau.Flaeche, u: number, hoch: number): boolean
			local zu = 0
			for _, r in F.davor do
				if r[2] < u + hoch and r[4] > u + 0.7 then zu += math.max(0, math.min(r[3], F.x1) - math.max(r[1], F.x0)) end
			end
			return zu > (F.x1 - F.x0) * 0.4
		end
		return function()
			local F = w.flaeche()
			local hoch = p.hoch or 3
			local farbe = F.farbe:Lerp(p.farbe, p.deckt or 0.9)
			if F.y0 > 4 then return end -- Stück über einem Tor: kein Mauerfuß
			if F.x1 - F.x0 > 15.5 and F.y1 > 9 then
				-- Lange Mauer mit Rohren davor: Der Anstrich geht unter, zwischen und über den Rohren in einer Linie weiter. Jeder Streifen lässt Platz für alles, was davor hängt
				local u = F.y0
				local alle = F.davor
				local rohre: { Wandbau.Rechteck }, davor: { Wandbau.Rechteck } = {}, {}
				for _, r in alle do
					local rohr = r[3] - r[1] > 5 and r[4] - r[2] < 1.4 and r[2] < u + hoch and r[4] > u
					if rohr then table.insert(rohre, r) end
					-- hinter allem, was am Boden vor der Mauer steht, läuft er durch (wie in Wandbau)
					if rohr or (r[6] or 0) < 0.3 or (r[2] >= u + 0.9 and (r[9] or 0) <= 0.21) then table.insert(davor, r) end
				end
				F.davor = davor
				table.sort(rohre, function(m: Wandbau.Rechteck, n: Wandbau.Rechteck) return m[2] < n[2] end)
				local unten = u
				w.kurz(2)
				w.stoff("sockel")
				local function streifen(bis: number)
					if bis - unten > 0.24 then w.linie(true, (unten + bis) / 2, bis - unten - 0.02, 0.05, farbe, BETON, F.x0 + 0.02, F.x1 - 0.02) end
				end
				for _, r in rohre do
					streifen(math.min(r[2], u + hoch))
					unten = math.max(unten, r[4])
				end
				streifen(u + hoch)
				w.stoff(nil)
				mitLuft(0.02, davor, function() w.linie(true, u + 0.27, 0.42, 0.11, p.leiste or dunkler(farbe, 0.2), BETON, F.x0 + 0.04, F.x1 - 0.04) end)
				if w.stufe() >= 3 then
					local flach: { Wandbau.Rechteck } = {} -- das Profil oben steht weiter vor: nicht hinter Türrahmen
					for _, r in alle do
						if (r[6] or 0) < 0.55 or r[2] >= u + 0.9 then table.insert(flach, r) end
					end
					mitLuft(0.06, flach, function() w.linie(true, u + hoch + 0.06, 0.13, 0.145, dunkler(farbe, 0.3), BETON, F.x0 + 0.06, F.x1 - 0.06) end)
				end
				w.kurz(0.5)
				F.davor = alle
				return
			end
			local u = w.unten()
			if F.x1 - F.x0 < 3 or F.y1 < 5 then
				w.linie(true, u + 0.22, 0.44, 0.1, farbe, BETON)
			elseif not belegt(F, u, hoch) then
				voll()
			elseif hoch > 2.4 and not belegt(F, u, 2.1) then
				halb()
			else
				w.linie(true, u + 0.22, 0.44, 0.1, farbe, BETON)
			end
		end
	end
	local sockelHof = sockel({ farbe = c(98, 103, 97), deckt = 0.86, hoch = 3.3, stoff = BETON, schienen = false, leiste = c(84, 84, 80) })
	local sockelZiegel = sockel({ farbe = c(104, 102, 96), deckt = 0.9, hoch = 1.5, stoff = BETON, schienen = false, leiste = c(84, 84, 80) })
	local sockelWerk = sockel({ farbe = c(134, 138, 126), deckt = 0.88, hoch = 3, stoff = BETON, schienen = false, leiste = c(88, 84, 76) })
	-- Über einem Hallentor fängt die Wand erst in der Höhe der Leitung an: dort keine
	local function nurGanz(leitung: () -> ()): () -> ()
		return function()
			local F = w.flaeche()
			if F.y0 < 4 and F.x1 - F.x0 > 13 then leitung() end -- und keine an schmalen Türmen: Deren Platten sitzen vor, sie stünde zu weit ab
		end
	end
	return {
		stadtHof = {
			leitung = nurGanz(b.leitung({ nur = MAUERN, farbe = c(130, 128, 120), rost = c(108, 82, 68), stahl = c(104, 102, 96) })),
			zuletzt = function() end,
			welt = { linien = sockelHof, dinge = { FENSTER, TUER, SCHADEN, FALLROHR, ROHRE, HOLZPLATTE, KABEL, D.luefter, D.schaltkasten, LEUCHTE } },
			haus = { linien = function() end, dinge = { LEUCHTE, KABEL } },
			nach = { [ZIEGEL] = { linien = function()
				local F = w.flaeche()
				sockelZiegel()
				if F.y1 > 9 and F.x1 - F.x0 > 4 and w.stufe() >= 3 then w.linie(true, 7.08, 0.42, 0.1, c(134, 130, 120), BETON) end -- Gesims
			end, dinge = { FENSTER, TUER, HOLZPLATTE, FALLROHR, KABEL, D.luefter, LEUCHTE } } },
		},
		stadtWerk = {
			leitung = nurGanz(b.leitung({ nur = MAUERN, farbe = c(124, 82, 60), rost = c(120, 118, 108), stahl = c(108, 100, 90) })),
			zuletzt = b.handlauf({ nur = MAUERN, farbe = c(112, 84, 62), hoch = 3.36 }),
			welt = { linien = function()
				local F = w.flaeche()
				sockelWerk()
				if F.y1 < 9 or F.x1 - F.x0 < 7 then return end
				w.spalten(9.4, function(x: number)
					for _, r in F.davor do -- nie halb hinter einem Fenster oder Schild
						if r[1] < x + 0.5 and r[3] > x - 0.5 and r[4] - r[2] > 1.4 then return end
					end
					stuetze(c(106, 100, 92), x)
				end)
				F.felder = w.freieFelder({ F.x0 + 0.12, F.y0 + 0.1, F.x1 - 0.12, F.y1 - 0.1 }, F.davor)
			end, dinge = { SPROSSEN, WERKTUER, WERKROHR, BLECHPLATTE, D.geblaese, D.schaltkasten, KABEL, LEUCHTE } },
			haus = { linien = function() end, dinge = { LEUCHTE, KABEL } },
		},
	}
end
