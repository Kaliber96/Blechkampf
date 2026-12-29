--!strict
-- Wandwueste: Wandstile der Karten Wüstenfort (wuesteFort), Atomsiedlung (wuesteSiedlung) und Kristallhöhle (wuesteHoehle). Mauerwerk.luau sammelt sie ein; welche Karte welchen
-- Stil benutzt, steht in ihrem Bild (BildWueste.luau: mauerwerk.stil). Bausteine und Werkzeug: Wandbau.luau.
-- Nichts ragt weiter als 0,6 Studs von der Wand ab, und zwei Platten übereinander brauchen mindestens 0,006 Studs Abstand (sonst flimmert es).
-- Keine Zeichen, keine Schrift: Muster sind nur Streifen und Rauten.
local Wandbau = require(script.Parent.Wandbau)

local c = Color3.fromRGB
local GLATT, NEON, STEIN, BETON, HOLZ, BRETTER, STOFF, LAUB, METALL, ZIEGEL, FELS, SCHIEFER = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Limestone, Enum.Material.Concrete, Enum.Material.Wood, Enum.Material.WoodPlanks, Enum.Material.Fabric, Enum.Material.LeafyGrass, Enum.Material.Metal, Enum.Material.Brick, Enum.Material.Rock, Enum.Material.Slate

return function(w: Wandbau.Werkzeug, b: Wandbau.Bausteine): { [string]: Wandbau.Aussehen }
	local k, z, wahl, dunkler, heller = w.k, w.z, w.wahl, w.dunkler, w.heller
	local function voll(): boolean return w.stufe() >= 3 end
	-- Mitte eines gedrehten Teils so, dass es in seinem Platz bleibt (halb = halbe Breite des Platzes, g = Größe des Teils)
	local function drin(wo: number, mitte: number, halb: number, g: number): number
		local weg = math.max(0, halb - g * 0.67)
		return math.clamp(wo, mitte - weg, mitte + weg)
	end

	-- ---------- Wüstenfort ----------
	local BALKEN, SAND = c(136, 102, 70), c(208, 184, 144)
	-- Fenster mit Holzgitter in einem Rahmen aus Stein
	local function gitterfenster(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 3.4) - 0.5, math.min(hh, 3.8) - 0.6
		k(x, y, B, H, 0.13, SAND, STEIN)
		k(x, y, B - 0.6, H - 0.56, 0.155, c(72, 56, 42), GLATT)
		local n, m = if voll() then 4 else 2, if voll() then 4 else 1
		for i = 1, n do k(x + ((i - 0.5) / n - 0.5) * (B - 0.6), y, 0.13, H - 0.56, 0.22, BALKEN, HOLZ) end
		for i = 1, m do k(x, y + ((i - 0.5) / m - 0.5) * (H - 0.6), B - 0.6, 0.12, 0.2, heller(BALKEN, 0.08), HOLZ) end
		k(x, y - H / 2 - 0.02, B + 0.4, 0.24, 0.4, heller(SAND, 0.08), STEIN)
		w.stoff("holz")
		k(x, y + H / 2 + 0.03, B + 0.4, 0.3, 0.32, BALKEN, HOLZ)
		w.stoff(nil)
	end
	-- Köpfe der Deckenbalken schauen aus der Wand, darunter Schatten vom Regen
	local function balkenkoepfe(x: number, y: number, bb: number, hh: number)
		local B = math.min(bb, 12) - 0.6
		local n = math.max(3, math.floor(B / (if voll() then 1.5 else 3)))
		for i = 1, n do
			local px = x + ((i - 0.5) / n - 0.5) * B
			w.stoff("holz")
			w.rund(px, y + 0.3, 0.56, 0.42 + (i % 3) * 0.05, dunkler(BALKEN, z() * 0.16), HOLZ)
			w.stoff(nil)
			if voll() then k(px, y - 0.28 - hh * 0.08, 0.2 + z() * 0.12, 0.62, 0.02 + (i % 2) * 0.01, dunkler(w.flaeche().farbe, 0.2), STEIN) end
		end
	end
	-- Hier ist der Lehmputz abgefallen: Darunter liegen Lehmziegel in Reihen
	local function ziegelfeld(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 5.2) - 0.4, math.min(hh, 3.6) - 0.4
		local n = math.clamp(math.floor(H / 0.5), 2, if voll() then 6 else 3)
		local reihe = H / n
		local grund = w.flaeche().farbe
		for i = 1, n do
			local breit = B * (0.42 + 0.5 * math.sin((i - 0.4) / n * math.pi)) * (0.78 + z() * 0.22)
			local mx = x + (z() - 0.5) * (B - breit) * 0.8
			local py = y - H / 2 + (i - 0.5) * reihe
			k(mx, py, breit, reihe + 0.01, 0.026 + (i % 2) * 0.012, dunkler(grund, 0.34), STEIN)
			local m = if voll() then math.max(1, math.floor(breit / 1.05)) else 1
			for j = 1, m do k(mx + ((j - 0.5) / m - 0.5) * breit, py, breit / m - 0.1, reihe - 0.09, 0.075 + ((i + j) % 3) * 0.014, (wahl({ c(196, 148, 108), c(182, 134, 98), c(206, 162, 122) }) :: Color3), ZIEGEL) end
		end
	end
	-- Schießscharte in einer Fassung aus hellen Steinen
	local function scharte(x: number, y: number, bb: number, hh: number)
		local H = math.min(hh, 3.6) - 0.5
		k(x, y, 0.5, H - 0.5, 0.126, c(62, 48, 36), GLATT)
		local n = if voll() then 5 else 3
		for i = 1, n do
			local breit = 0.5 + (i % 2) * 0.24
			local py = y + ((i - 0.5) / n - 0.5) * (H - 0.4)
			for _, s in { -1, 1 } do k(x + s * (0.24 + breit / 2), py, breit, (H - 0.4) / n - 0.06, 0.16 + (i % 2) * 0.014, dunkler(SAND, z() * 0.1), STEIN) end
		end
		for _, s in { -1, 1 } do k(x, y + s * (H / 2 - 0.1), math.min(bb, 2.2) - 0.3, 0.28, 0.21, heller(SAND, 0.06), STEIN) end
	end
	-- Gewebter Teppich an einer Stange: Streifen und Rauten
	local function teppich(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 3) - 0.5, math.min(hh, 5.2) - 0.5
		local f: Color3 = wahl({ c(168, 94, 70), c(98, 126, 122), c(190, 154, 96) })
		local hell = c(216, 198, 160)
		w.liegt(y + H / 2, x - B / 2 - 0.2, x + B / 2 + 0.2, 0.18, BALKEN, HOLZ, 0.06)
		k(x, y, B, H - 0.2, 0.05, f, STOFF, nil, 0.118)
		for _, v in { 0.36, 0.28, -0.3, -0.38 } do k(x, y + v * H, B - 0.06, if math.abs(v) > 0.33 then 0.2 else 0.12, 0.05, if v == 0.28 or v == -0.3 then dunkler(f, 0.35) else hell, STOFF, nil, 0.132) end
		if voll() then
			for i = -1, 1 do
				k(x, y + i * H * 0.17, 0.62, 0.62, 0.05, hell, STOFF, math.pi / 4, 0.127)
				k(x, y + i * H * 0.17, 0.34, 0.34, 0.05, dunkler(f, 0.35), STOFF, math.pi / 4, 0.14)
			end
			for i = -3, 3 do k(x + i * B / 7, y - H / 2 + 0.02, 0.09, 0.34, 0.05, hell, STOFF, nil, 0.125) end
		end
	end
	-- Brett auf zwei Trägern, darauf Krüge aus Ton
	local function krugbrett(x: number, y: number, bb: number, hh: number)
		local B, u = math.min(bb, 4.2) - 0.5, y - math.min(hh, 2.4) / 2 + 0.5
		w.stoff("holz")
		k(x, u, B, 0.18, 0.56, BALKEN, HOLZ)
		for _, s in { -1, 1 } do k(x + s * B * 0.36, u - 0.23, 0.2, 0.29, 0.4, dunkler(BALKEN, 0.12), HOLZ) end
		w.stoff(nil)
		local n = if voll() then math.max(2, math.floor(B / 0.95)) else 2
		for i = 1, n do
			local f: Color3 = wahl({ c(178, 112, 80), c(196, 146, 104), c(120, 134, 122), c(164, 96, 72) })
			local px, g = x + ((i - 0.5) / n - 0.5) * B, 0.46 + z() * 0.08
			local hoch = 0.5 + z() * 0.4
			w.rohr(px, u + 0.09, u + 0.09 + hoch, g, f, GLATT, 0.03)
			w.rohr(px, u + 0.09 + hoch, u + 0.25 + hoch, g * 0.56, dunkler(f, 0.12), GLATT, 0.12)
			if voll() then w.rohr(px, u + 0.09 + hoch * 0.5, u + 0.2 + hoch * 0.5, g + 0.024, heller(f, 0.28), GLATT, 0.018) end
		end
	end
	local fortSockel = b.tafeln({ farbe = c(176, 148, 112), deckt = 0.8, hoch = 2, stoff = ZIEGEL, schienen = false, leiste = c(158, 130, 96) })
	local function fortLinien()
		local F = w.flaeche()
		if F.y0 < 4 then fortSockel() end
		if F.y1 > 9 and F.x1 - F.x0 > 4 and voll() then
			w.linie(true, 7.1, 0.38, 0.114, c(174, 110, 80), STEIN)
			w.linie(true, 7.54, 0.2, 0.096, SAND, STEIN)
		end
	end
	local LEUCHTE: Wandbau.Ding = { n = "leuchte", f = b.leuchte(c(255, 206, 140)), b = 1.1, h = 1.6, B = 1.4, H = 2, oft = 0.6 }
	local FORT: { Wandbau.Ding } = {
		{ n = "gitterfenster", f = gitterfenster, b = 2.4, h = 2.8, B = 3.4, H = 3.8, oft = 1.5 },
		{ n = "balkenkoepfe", f = balkenkoepfe, b = 4, h = 1.4, B = 12, H = 1.6, oft = 1.5 },
		{ n = "ziegelfeld", f = ziegelfeld, b = 2.8, h = 2, B = 5.2, H = 3.6, oft = 2.2 },
		{ n = "scharte", f = scharte, b = 1.8, h = 2.6, B = 2.2, H = 3.6, oft = 1.2 },
		{ n = "teppich", f = teppich, b = 2.2, h = 3.6, B = 3, H = 5.2, oft = 1.3 },
		{ n = "krugbrett", f = krugbrett, b = 2.6, h = 2, B = 4.2, H = 2.4, oft = 1.2 },
		{ n = "leiter", f = w.malt.leiter, b = 2.1, h = 5.4, B = 2.1, H = 9, boden = true, oft = 0.7 },
		LEUCHTE,
	}

	-- ---------- Atomsiedlung ----------
	local WEISS, GRAU = c(214, 208, 192), c(146, 134, 116)
	-- Schiebefenster, manche Scheibe ist zerbrochen; auf „Hoch“ mit Fensterläden, die schief hängen
	local function schiebefenster(x: number, y: number, bb: number, hh: number)
		local laeden = bb > 3.6
		local B, H = (if laeden then math.min(bb, 5) * 0.52 else math.min(bb, 3) - 0.3), math.min(hh, 3.8) - 0.6
		k(x, y, B, H, 0.13, WEISS, HOLZ)
		for _, s in { -1, 1 } do
			local py, hoch = y + s * (H / 4 - 0.03), H / 2 - 0.28
			k(x, py, B - 0.44, hoch, 0.15 + s * 0.012, c(84, 96, 100), GLATT)
			if not voll() then continue end
			k(x, py, 0.1, hoch, 0.21 + s * 0.012, WEISS, HOLZ)
			if z() < 0.6 then k(x + (z() - 0.5) * (B - 1.2), py, 0.4, 0.5, 0.18 + s * 0.012, c(46, 48, 48), GLATT, z() * 1.5) end -- Loch in der Scheibe
		end
		k(x, y - H / 2 - 0.02, B + 0.4, 0.2, 0.4, heller(WEISS, 0.06), HOLZ)
		k(x, y + H / 2 + 0.02, B + 0.3, 0.24, 0.3, heller(WEISS, 0.03), HOLZ)
		if not laeden then return end
		local f: Color3 = wahl({ c(118, 142, 134), c(164, 112, 92), c(110, 126, 142) })
		local breit = math.min(bb, 5) * 0.2
		w.stoff("bretter")
		for i, s in { -1, 1 } do k(x + s * (B / 2 + breit / 2 + 0.12), y, breit, H - 0.1, 0.1 + i * 0.01, f, BRETTER, if z() < 0.35 then s * 0.05 else 0) end
		w.stoff(nil)
	end
	-- Öffnung, mit alten Brettern vernagelt
	local function vernagelt(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 3.8) - 0.5, math.min(hh, 3.8) - 0.6
		k(x, y, B, H, 0.12, WEISS, HOLZ)
		k(x, y, B - 0.4, H - 0.4, 0.145, c(54, 52, 48), GLATT)
		w.stoff("bretter")
		local n = if voll() then 4 else 2
		for i = 1, n do k(x + (z() - 0.5) * 0.2, y + ((i - 0.5) / n - 0.5) * (H - 0.5), B + 0.34, 0.46, 0.18 + i * 0.024, dunkler(GRAU, z() * 0.2 - 0.06), BRETTER, (z() - 0.5) * 0.16) end
		w.stoff(nil)
	end
	-- Haustür mit Vordach, Stufe und Oberlicht
	local function haustuer(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 3.4) - 0.5, math.min(hh, 6.8) - 0.5
		local u = y - hh / 2 + 0.02
		local f: Color3 = wahl({ c(150, 92, 76), c(102, 128, 122), c(168, 142, 96), c(112, 122, 140) })
		k(x, u + H / 2, B, H, 0.14, WEISS, HOLZ)
		k(x, u + H * 0.44, B - 0.6, H * 0.88 - 0.1, 0.2, f, HOLZ)
		k(x, u + 0.15, B + 0.42, 0.26, 0.54, c(166, 160, 146), BETON)
		k(x, u + H, B + 0.7, 0.2, 0.52, GRAU, HOLZ)
		if not voll() then return end
		for _, v in { 0.24, 0.62 } do k(x, u + H * v, B - 1.1, H * 0.26, 0.228, dunkler(f, 0.14), HOLZ) end
		k(x, u + H * 0.62, B - 1.4, H * 0.2, 0.25, c(80, 88, 90), GLATT)
		k(x + B * 0.3, u + H * 0.43, 0.14, 0.24, 0.34, c(170, 150, 104), METALL)
	end
	-- Die Farbe blättert ab: graues Holz oder roher Beton kommt durch
	local function abgeblaettert(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 6) - 0.4, math.min(hh, 3.4) - 0.3
		local n = if voll() then 8 else 3
		local f = w.flaeche().farbe
		for i = 1, n do
			local breit, hoch = 0.8 + z() * 1.6, 0.18 + z() * 0.3
			breit = math.min(breit, B * 0.7)
			k(x + (z() - 0.5) * (B - breit), y + ((i - 0.5) / n - 0.5) * (H - 0.5), breit, hoch, 0.012 + i * 0.007, f:Lerp(if i % 3 == 0 then c(232, 226, 210) else c(126, 116, 102), 0.45), if w.flaeche().stoff == BRETTER then HOLZ else BETON)
		end
	end
	-- Rankgitter, die Pflanze daran ist vertrocknet
	local function spalier(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 3.6) - 0.4, math.min(hh, 6.4) - 0.3
		local n, m = if voll() then 4 else 2, if voll() then 6 else 3
		for i = 1, n do k(x + ((i - 0.5) / n - 0.5) * B, y, 0.12, H, 0.13, WEISS, HOLZ) end
		for i = 1, m do k(x, y + ((i - 0.5) / m - 0.5) * H, B, 0.11, 0.165, dunkler(WEISS, 0.06), HOLZ) end
		if not voll() then return end
		local px, py = x + (z() - 0.5) * B * 0.5, y - H / 2
		for i = 1, 5 do
			local qx, qy = x + (z() - 0.5) * B * 0.7, y - H / 2 + H * i / 5.4
			w.stab(px, py, qx, qy, 0.11, 0.05, c(112, 94, 70), HOLZ, 0.17 + i * 0.008)
			for j = 1, 2 do
				local g = 0.34 + z() * 0.24
				k(drin(qx + (z() - 0.5) * 0.9, x, bb / 2, g), drin(qy + (z() - 0.5) * 0.7, y, hh / 2, g), g, g * 0.7, 0.05, wahl({ c(160, 136, 86), c(142, 116, 72), c(150, 144, 92) }), LAUB, z() * 3, 0.22 + i * 0.014 + j * 0.007)
			end
			px, py = qx, qy
		end
	end
	local siedlungSockel = b.tafeln({ farbe = c(160, 154, 140), deckt = 0.85, hoch = 1.6, stoff = BETON, schienen = false, leiste = c(146, 140, 126) })
	-- Holzhäuser: überlappende Bretter und weiße Eckleisten
	local function verschalung()
		local F = w.flaeche()
		w.linie(true, F.y0 + 0.3, 0.5, 0.15, c(150, 144, 130), BETON)
		if F.y1 - F.y0 < 3 then return end
		w.linie(true, F.y1 - 0.24, 0.36, 0.16, WEISS, HOLZ)
		if not voll() then return end
		w.reihen(F.y0 + 1.5, 1.5, function(y: number) if y < F.y1 - 0.8 then w.linie(true, y, 0.09, 0.082, dunkler(F.farbe, 0.22), HOLZ) end end)
	end
	local GANZ = 99
	local FENSTER: Wandbau.Ding = { n = "schiebefenster", f = schiebefenster, b = 2.4, h = 2.8, B = 5, H = 3.8, oft = 2.2 }
	local VERNAGELT: Wandbau.Ding = { n = "vernagelt", f = vernagelt, b = 2.6, h = 2.6, B = 3.8, H = 3.8, oft = 1.4 }
	local BLAETTERT: Wandbau.Ding = { n = "abgeblaettert", f = abgeblaettert, b = 2.4, h = 1.6, B = 6, H = 3.4, oft = 1.8 }
	local SPALIER: Wandbau.Ding = { n = "spalier", f = spalier, b = 2.2, h = 3.4, B = 3.6, H = 6.4, boden = true, oft = 0.9 }
	local FALLROHR: Wandbau.Ding = { n = "fallrohr", f = w.malt.fallrohr, b = 1.1, h = 6, B = 1.1, H = GANZ, oft = 0.8 }
	local SIEDLUNG: { Wandbau.Ding } = {
		BLAETTERT, VERNAGELT, SPALIER, FALLROHR, w.dinge.luefter, w.dinge.schaltkasten, LEUCHTE,
	}
	local HAUS: { Wandbau.Ding } = {
		FENSTER, VERNAGELT, BLAETTERT, SPALIER, FALLROHR, LEUCHTE,
		{ n = "haustuer", f = haustuer, b = 2.8, h = 5.6, B = 3.4, H = 6.8, boden = true, oft = 1.5 },
	}

	-- ---------- Kristallhöhle ----------
	local GRUBE = c(132, 106, 82)
	-- Vorspringende Platten aus Fels, schräg übereinander
	local function felsplatten(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 6.4) - 0.3, math.min(hh, 4.6) - 0.3
		local n = if voll() then 5 else 3
		local f = w.flaeche().farbe
		w.stoff("fels")
		for i = 1, n do
			local breit, hoch = B * (0.36 + z() * 0.22), H * (0.26 + z() * 0.16)
			k(drin(x + (z() - 0.5) * B, x, B / 2, breit), y + ((i - 0.5) / n - 0.5) * (H - hoch), breit, hoch, 0.1 + i * 0.062, heller(dunkler(f, 0.14), z() * 0.2), FELS, (z() - 0.5) * 0.3)
		end
		w.stoff(nil)
	end
	-- Wasser läuft über den Stein: dunkle, glänzende Bahnen
	local function rinnsal(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 3) - 0.4, math.min(hh, 8) - 0.2
		local n = if voll() then 4 else 3
		local nass = dunkler(w.flaeche().farbe, 0.34):Lerp(c(84, 104, 120), 0.35)
		for i = 1, n do
			local px, lang = x + ((i - 0.5) / n - 0.5) * B, H * (0.6 + z() * 0.4)
			for j = 1, if voll() then 2 else 1 do
				k(px - (j - 1) * 0.02, y + H / 2 - lang / 2 - (j - 1) * 0.1, 0.42 / j + z() * 0.14, lang - (j - 1) * 0.5, 0.014 + i * 0.005 + j * 0.03, heller(nass, (j - 1) * 0.16), GLATT).Reflectance = 0.16
			end
		end
	end
	-- Türstock aus Grubenholz: Stempel, Kappe, Keile, dazwischen Schalbretter
	local function tuerstock(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 6) - 0.5, math.min(hh, 6.6) - 0.3
		local u = y - hh / 2 + 0.02
		w.stoff("holz")
		for i, s in { -1, 1 } do k(x + s * (B / 2 - 0.3), u + (H - 0.5) / 2, 0.56, H - 0.5, 0.42 + i * 0.012, dunkler(GRUBE, z() * 0.12), HOLZ) end
		k(x, u + H - 0.27, B + 0.2, 0.54, 0.48, heller(GRUBE, 0.05), HOLZ)
		for i, s in { -1, 1 } do w.stab(x + s * (B / 2 - 0.5), u + H * 0.62, x + s * (B / 2 - 1.5), u + H - 0.56, 0.34, 0.3, GRUBE, HOLZ, 0.02 + i * 0.012) end
		w.stoff("bretter")
		local n = if voll() then 5 else 2
		for i = 1, n do k(x, u + (i - 0.35) / n * (H - 0.9), B - 0.9, (H - 0.9) / n * (0.62 + z() * 0.24), 0.11 + (i % 2) * 0.02, dunkler(GRUBE, z() * 0.22 - 0.05), BRETTER, (z() - 0.5) * 0.04) end
		w.stoff(nil)
	end
	-- Kristalle, die aus einer Spalte wachsen; jeder besteht aus einer dunklen und einer hellen Seite
	local function druse(farben: { Color3 }): Wandbau.Malt
		return function(x: number, y: number, bb: number, hh: number)
			local B, H = math.min(bb, 3.4) - 0.4, math.min(hh, 3.4) - 0.4
			local f: Color3 = wahl(farben)
			local u = y - H / 2 + 0.3
			local stein = w.flaeche().farbe
			for i = 1, if voll() then 3 else 1 do k(x + (i - 2) * B * 0.22, u, B * 0.42, 0.62, 0.2 + i * 0.03, dunkler(stein, 0.12 + i * 0.05), SCHIEFER, (i - 2) * 0.2) end
			local n = if voll() then 5 else 3
			for i = 1, n do
				local a = (i - (n + 1) / 2) * 0.36 + (z() - 0.5) * 0.14
				local lang = H * (0.78 - math.abs(a) * 0.4) * (0.84 + z() * 0.16)
				local dick = 0.24 + z() * 0.16
				local px, qx = x + math.sin(a) * 0.3, x + math.sin(a) * lang
				local vor = 0.05 + i * 0.03
				w.stab(px, u + 0.1, qx, u + math.cos(a) * lang * 0.9, dick, 0.22, f, NEON, vor)
				if voll() then w.stab(px + dick * 0.2, u + 0.1, qx + dick * 0.12, u + math.cos(a) * lang * 0.96, dick * 0.4, 0.23, heller(f, 0.18), NEON, vor + 0.012) end
			end
		end
	end
	-- Baumpilze, übereinander wie Regalbretter
	local function baumpilze(x: number, y: number, bb: number, hh: number)
		local B, H = math.min(bb, 2.6) - 0.7, math.min(hh, 3.6) - 0.4
		local n = if voll() then 5 else 3
		local f: Color3 = wahl({ c(120, 160, 160), c(176, 136, 158), c(178, 156, 122) })
		for i = 1, n do
			local g = 0.54 - i * 0.02
			local px, py = x + ((i % 2) - 0.5) * B * 0.7 + (z() - 0.5) * 0.3, y + ((i - 0.5) / n - 0.5) * H
			w.rohr(px, py, py + 0.12, g, heller(f, 0.1), GLATT, 0.01)
			w.rohr(px, py - 0.1, py, g * 0.7, c(196, 184, 166), GLATT, 0.01)
		end
	end
	-- Grubenlampe an einem Haken
	local function grubenlampe(x: number, y: number, _bb: number, _hh: number)
		w.stoff("holz")
		k(x, y + 0.62, 0.9, 0.2, 0.16, GRUBE, HOLZ)
		w.stoff(nil)
		k(x, y + 0.5, 0.08, 0.16, 0.4, c(70, 66, 62), METALL)
		w.rohr(x, y + 0.24, y + 0.38, 0.44, c(96, 88, 80), METALL, 0.08)
		w.rohr(x, y - 0.2, y + 0.24, 0.3, c(255, 206, 138), NEON, 0.15)
		w.rohr(x, y - 0.34, y - 0.2, 0.44, c(96, 88, 80), METALL, 0.08)
	end
	-- Hütten der Bergleute: Pfosten und Balken
	local function grubenholz()
		local F = w.flaeche()
		w.stoff("holz")
		w.linie(true, F.y0 + 0.3, 0.44, 0.15, dunkler(GRUBE, 0.12), HOLZ)
		if F.y1 - F.y0 > 4 then w.linie(true, F.y1 - 0.4, 0.42, 0.16, GRUBE, HOLZ) end
		w.spalten(6.4, function(x: number) w.linie(false, x, 0.36, 0.13, GRUBE, HOLZ) end)
		if F.y1 - F.y0 > 4 then w.linie(true, F.y0 + 3.3, 0.3, 0.116, heller(GRUBE, 0.06), HOLZ) end -- Riegel auf Brusthöhe
		w.stoff(nil)
	end
	local LAMPE: Wandbau.Ding = { n = "grubenlampe", f = grubenlampe, b = 1.1, h = 1.6, B = 1.4, H = 2, oft = 1 }
	local WERKZEUG: Wandbau.Ding = { n = "werkzeug", f = w.malt.werkzeug, b = 2.8, h = 2.8, B = 3.8, H = 3.8, oft = 0.7 }
	local ROLLE: Wandbau.Ding = { n = "seilrolle", f = w.malt.seilrolle, b = 2.2, h = 2.8, B = 2.8, H = 3, oft = 0.6 }
	local HOEHLE: { Wandbau.Ding } = {
		{ n = "felsplatten", f = felsplatten, b = 2.4, h = 1.9, B = 6.4, H = 4.6, oft = 2.6 },
		{ n = "rinnsal", f = rinnsal, b = 1.3, h = 2.2, B = 3, H = 8, oft = 1.6 },
		{ n = "tuerstock", f = tuerstock, b = 4, h = 5.4, B = 6, H = 6.6, boden = true, oft = 1.6 },
		{ n = "druse", f = druse({ c(70, 156, 174), c(128, 88, 190), c(172, 74, 136) }), b = 2.2, h = 2.4, B = 3.4, H = 3.4, oft = 1.6 },
		{ n = "baumpilze", f = baumpilze, b = 1.8, h = 2.2, B = 2.6, H = 3.6, oft = 0.8 },
		LAMPE, WERKZEUG,
	}

	local function nichts() end
	return {
		wuesteFort = { zuletzt = nichts, welt = { linien = fortLinien, dinge = FORT }, haus = { linien = nichts, dinge = { LEUCHTE } } },
		wuesteSiedlung = { kanten = true, zuletzt = nichts, welt = { linien = function() if w.flaeche().y0 < 4 then siedlungSockel() end end, dinge = SIEDLUNG }, haus = { linien = verschalung, dinge = HAUS } },
		wuesteHoehle = { zuletzt = nichts, welt = { linien = nichts, dinge = HOEHLE }, haus = { linien = grubenholz, dinge = { LAMPE, WERKZEUG, ROLLE, VERNAGELT } } },
	}
end
