--!strict
-- Zombies: die Formen vom Ausbau der Karte – fünf Automaten, zwei Granaten, Schleuderplatte, Stampfkolben, Funkenspule, Auftragstafel, Sicherungskasten, Abwurfkiste und Drohne.
-- Gehört zu ZmMoebel.luau (dort stehen Maße und Bausteine) und trägt sich in dessen Listen ein. Nur Formen: bewegt wird alles in client/ZmAusbau.luau.
local F = {}
local rgb = Color3.fromRGB
local PI = math.pi
local NEON, GLATT, METALL, RIFFEL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.DiamondPlate
local GLAS, STOFF, HOLZ = Enum.Material.Glass, Enum.Material.Leather, Enum.Material.WoodPlanks
local STAHL, HELL, DUNKEL, SCHWARZ = rgb(134, 142, 156), rgb(196, 202, 212), rgb(66, 72, 84), rgb(30, 33, 40)
local GELB, KUPFER, ROT, WEISS = rgb(246, 188, 38), rgb(198, 120, 64), rgb(255, 58, 44), rgb(244, 247, 255)
local GRUEN = rgb(80, 232, 160)
type Zeug = { [string]: any }
local function dreh(x: number, y: number, z: number): CFrame return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z)) end

function F.dazu(o: any)
	local KOPF, RUMPF, GRANATE, STATION, WARE, FALLE, M = o.KOPF, o.RUMPF, o.GRANATE, o.STATION, o.WARE, o.FALLE, o.M
	local schild, fuss, feld, kasten = o.schild, o.fuss, o.feld, o.kasten
	local zeug = M.zeug
	-- Teil, das der Spieler-Rechner bewegt: eigenes Modell mit seiner Mitte
	local function gelenk(z: Zeug, name: string, cf: CFrame): Zeug
		local m = Instance.new("Model")
		m.Name = name
		m:SetAttribute("Mitte", z.basis * cf)
		m.Parent = z.m
		return zeug(m, z.basis * cf, z.bild)
	end

	-- ---------- Köpfe ----------
	-- Federpanzer: eine dicke Spiralfeder, die eine Prallplatte nach vorn drückt
	function KOPF.feder(z: Zeug, f: Color3)
		local tief = f:Lerp(SCHWARZ, 0.5)
		z.k(3.0, 3.2, 0.5, 0, 0, 0.75, tief, METALL, { fest = true })
		for i = 0, 3 do z.reif(0.85, 0.2, 0.2, 12, 0, 0, 0.35 - i * 0.32, if i % 2 == 0 then HELL else STAHL, METALL, { lage = dreh(6, 8, 0) }) end
		z.y(0.7, 1.5, "z", 0, 0, 0, DUNKEL, METALL)
		z.k(3.3, 2.5, 0.34, 0, 0, -0.95, f, METALL)
		z.k(2.6, 1.8, 0.2, 0, 0, -1.14, f:Lerp(WEISS, 0.35), METALL)
		for _, s in { -1, 1 } do
			z.k(0.5, 3.4, 0.5, s * 1.72, 0, -0.85, tief, METALL, { r = dreh(0, s * 24, 0) })
			z.k(2.2, 0.16, 0.12, 0, s * 0.55, -1.27, SCHWARZ, GLATT)
			for _, q in { -1, 1 } do z.q(0.26, s * 1.35, q * 1.02, -1.14, HELL, METALL) end
		end
		z.k(1.5, 0.3, 0.14, 0, 0, -1.28, WEISS, NEON, { lampe = true })
	end
	-- Großtrommel: zwei Trommeln nebeneinander, dazwischen läuft ein Gurt mit Patronen
	function KOPF.trommel(z: Zeug, f: Color3)
		for _, s in { -1, 1 } do
			z.y(2.2, 1.1, "z", s * 1.05, -0.35, 0.25, f:Lerp(SCHWARZ, 0.35), METALL, { fest = true })
			local g = z.dreher(s * 1.05, -0.35, -0.38, "z", s * 46, true)
			g.y(1.95, 0.2, "z", 0, 0, 0, f, METALL)
			for i = 1, 5 do g.y(0.42, 0.26, "z", math.cos(i * PI * 0.4) * 0.62, math.sin(i * PI * 0.4) * 0.62, -0.02, SCHWARZ, METALL) end
			g.y(0.55, 0.36, "z", 0, 0, -0.03, HELL, METALL)
			g.k(1.7, 0.14, 0.24, 0, 0, -0.04, HELL, METALL)
		end
		z.k(1.3, 1.0, 1.0, 0, 1.0, 0.2, DUNKEL, METALL, { fest = true })
		for i = -3, 3 do
			local y = 1.52 - i * i * 0.07
			z.y(0.3, 0.95, "y", i * 0.46, y, -0.45, GELB, METALL, { r = dreh(0, 0, i * -9) })
			z.q(0.29, i * 0.46 + i * 0.075, y + 0.5, -0.45, KUPFER, METALL)
		end
		z.k(3.0, 0.16, 0.14, 0, -1.62, -0.3, WEISS, NEON, { lampe = true })
	end
	-- Schrottfresser: ein Maul mit Zähnen, darin dreht sich ein Zahnrad
	function KOPF.fresser(z: Zeug, f: Color3)
		local tief = f:Lerp(SCHWARZ, 0.5)
		z.k(3.3, 3.2, 0.9, 0, 0, 0.6, tief, METALL, { fest = true })
		z.k(2.7, 1.9, 0.2, 0, -0.15, 0.12, SCHWARZ, GLATT)
		z.k(3.4, 0.8, 1.7, 0, 1.2, -0.35, f, METALL, { r = dreh(-10, 0, 0) })
		z.k(3.2, 0.7, 1.7, 0, -1.4, -0.35, f, METALL, { r = dreh(8, 0, 0) })
		for i = -2, 2 do
			z.w(0.5, 0.55, 0.3, i * 0.62, 0.62, -0.95, WEISS, GLATT, { r = dreh(180, 0, 0) })
			z.w(0.5, 0.55, 0.3, i * 0.62, -0.85, -0.95, WEISS, GLATT)
		end
		local g = z.dreher(0, -0.12, -0.2, "z", 90, true)
		g.y(1.0, 0.3, "z", 0, 0, 0, KUPFER, METALL)
		for i = 1, 8 do g.k(0.24, 0.3, 0.28, math.cos(i * PI / 4) * 0.56, math.sin(i * PI / 4) * 0.56, 0, KUPFER, METALL, { r = CFrame.Angles(0, 0, i * PI / 4) }) end
		g.y(0.4, 0.36, "z", 0, 0, 0, DUNKEL, METALL)
		for _, s in { -1, 1 } do
			z.y(0.62, 0.4, "z", s * 1.0, 1.42, -1.1, SCHWARZ, METALL)
			z.y(0.42, 0.46, "z", s * 1.0, 1.42, -1.12, GRUEN, NEON, { lampe = true })
			z.y(0.4, 2.2, "y", s * 1.85, -0.1, 0.3, SCHWARZ, STOFF)
		end
	end
	-- Granatengürtel: ein breiter Gurt mit Schnalle, daran hängen vier Granaten
	function KOPF.guertel(z: Zeug, f: Color3)
		z.y(2.8, 1.9, "y", 0, 0.45, 0.1, f:Lerp(SCHWARZ, 0.55), METALL, { fest = true })
		z.reif(1.42, 0.3, 0.8, 16, 0, 0.35, 0, rgb(122, 84, 52), STOFF, { lage = dreh(90, 0, 0) })
		z.reif(1.52, 0.14, 0.16, 16, 0, 0.35, 0, GELB, STOFF, { lage = dreh(90, 0, 0) })
		z.k(1.1, 1.05, 0.24, 0, 0.35, -1.62, GELB, METALL)
		z.k(0.62, 0.56, 0.3, 0, 0.35, -1.64, SCHWARZ, METALL)
		z.k(0.16, 0.5, 0.36, 0.1, 0.35, -1.66, HELL, METALL)
		for _, x in { -1.4, -0.72, 0.72, 1.4 } do
			local t = -math.sqrt(math.max(0, 1.75 - x * x * 0.62)) + 0.1
			z.k(0.2, 0.7, 0.16, x, -0.25, t, STAHL, METALL)
			z.q(0.84, x, -0.95, t, f, METALL)
			z.y(0.88, 0.14, "y", x, -0.95, t, f:Lerp(WEISS, 0.4), METALL)
			z.k(0.26, 0.24, 0.26, x, -0.46, t, HELL, METALL)
		end
		z.y(2.4, 0.24, "y", 0, 1.5, 0.1, STAHL, METALL)
		z.y(1.6, 0.16, "y", 0, 1.66, 0.1, WEISS, NEON, { lampe = true })
	end
	-- Händlerausweis: eine große Karte am Band mit Bild, Zeilen und Chip
	function KOPF.rabatt(z: Zeug, f: Color3)
		z.k(3.7, 2.5, 0.4, 0, -0.35, 0, f, METALL, { fest = true })
		z.k(3.4, 2.2, 0.2, 0, -0.35, -0.14, WEISS, GLATT)
		z.k(3.4, 0.5, 0.24, 0, 0.5, -0.15, f:Lerp(SCHWARZ, 0.3), GLATT)
		z.k(1.1, 1.3, 0.1, -1.0, -0.6, -0.24, f:Lerp(WEISS, 0.6), GLATT)
		z.k(0.62, 0.5, 0.14, -1.0, -0.42, -0.27, STAHL, METALL) -- Robotergesicht
		for _, s in { -1, 1 } do z.k(0.14, 0.14, 0.1, -1.0 + s * 0.16, -0.38, -0.34, f, NEON, { lampe = true }) end
		z.k(0.9, 0.36, 0.14, -1.0, -1.02, -0.27, DUNKEL, METALL)
		for i = 0, 2 do z.k(1.5 - i * 0.3, 0.16, 0.08, 0.7 - i * 0.15, -0.15 - i * 0.34, -0.24, DUNKEL, GLATT) end
		z.k(0.62, 0.46, 0.1, 1.2, -1.15, -0.25, GELB, METALL)
		z.k(0.62, 0.06, 0.13, 1.2, -1.15, -0.26, KUPFER, METALL)
		z.k(0.9, 0.3, 0.6, 0, 1.05, 0, STAHL, METALL)
		for _, s in { -1, 1 } do z.k(0.3, 1.3, 0.12, s * 0.5, 1.45, 0.1, f:Lerp(SCHWARZ, 0.2), STOFF, { r = dreh(0, 0, s * -34) }) end
	end

	-- ---------- Körper ----------
	function RUMPF.feder(z: Zeug, f: Color3)
		fuss(z, 4.2, 2.9)
		z.k(2.8, 4.2, 1.8, 0, 2.6, -0.9, f:Lerp(SCHWARZ, 0.4), METALL, { fest = true })
		for _, s in { -1, 1 } do
			for i = 0, 6 do z.y(0.95 - (i % 2) * 0.16, 0.34, "y", s * 1.75, 0.9 + i * 0.56, -1.2, if i % 2 == 0 then HELL else STAHL, METALL) end
			z.y(0.5, 4.2, "y", s * 1.75, 2.6, -1.2, DUNKEL, METALL, { fest = true })
			z.y(1.1, 0.3, "y", s * 1.75, 4.85, -1.2, f, METALL)
		end
		feld(z, 3.5, -1.85, f, 2.0)
		return 6.75
	end
	function RUMPF.trommel(z: Zeug, f: Color3)
		kasten(z, f, 3.4, 2.0, 3.9)
		for _, s in { -1, 1 } do
			z.y(1.5, 0.5, "x", s * 1.85, 1.6, -1.1, KUPFER, METALL)
			z.y(1.5, 0.5, "x", s * 1.85, 3.3, -1.1, f, METALL)
			z.k(0.24, 2.0, 0.9, s * 2.05, 2.45, -1.1, SCHWARZ, STOFF)
		end
		z.w(3.4, 0.8, 2.0, 0, 4.8, -1.0, f:Lerp(SCHWARZ, 0.2), METALL)
		feld(z, 3.2, -2.05, f, 2.2)
		return 6.8
	end
	function RUMPF.fresser(z: Zeug, f: Color3)
		fuss(z, 4.0, 2.9)
		z.y(3.0, 3.4, "y", 0, 2.2, -1.5, f:Lerp(SCHWARZ, 0.35), METALL, { fest = true })
		z.y(3.2, 0.34, "y", 0, 3.9, -1.5, f, METALL)
		z.y(1.9, 1.0, "y", 0, 4.5, -1.3, DUNKEL, METALL)
		for i, x in { -1.6, 1.55, 1.2 } do z.k(0.9 - i * 0.1, 0.5, 0.8, x, 0.72, -2.2 + i * 0.1, if i % 2 == 0 then KUPFER else STAHL, METALL, { r = dreh(0, i * 40, 0) }) end
		feld(z, 3.0, -2.92, f, 1.8)
		return 6.7
	end
	function RUMPF.guertel(z: Zeug, f: Color3)
		fuss(z, 4.2, 2.7)
		z.k(3.6, 2.1, 2.2, 0, 1.5, -1.1, rgb(150, 112, 70), HOLZ, { fest = true })
		z.k(3.0, 1.9, 1.8, 0, 3.5, -0.9, f:Lerp(SCHWARZ, 0.3), METALL, { fest = true })
		for _, s in { -1, 1 } do
			z.k(0.26, 2.2, 2.3, s * 1.4, 1.5, -1.1, DUNKEL, METALL)
			z.k(0.3, 1.0, 0.4, s * 1.1, 4.9, -0.8, STAHL, METALL)
		end
		feld(z, 3.7, -1.85, f, 2.0)
		return 6.75
	end
	function RUMPF.rabatt(z: Zeug, f: Color3)
		kasten(z, f, 3.8, 2.3, 2.9)
		z.k(4.2, 0.26, 2.7, 0, 3.5, -1.35, rgb(150, 112, 70), HOLZ) -- Ladentheke
		z.k(1.5, 0.8, 1.0, -1.1, 4.05, -1.3, DUNKEL, METALL) -- Kasse
		z.k(1.3, 0.5, 0.2, -1.1, 4.5, -1.7, f:Lerp(WEISS, 0.3), NEON, { r = dreh(-20, 0, 0), lampe = true })
		for i = 0, 2 do z.y(0.55, 0.16, "y", 1.3, 3.72 + i * 0.18, -1.6, GELB, METALL) end
		z.k(0.9, 1.6, 0.6, 0, 4.4, -0.5, STAHL, METALL)
		feld(z, 2.6, -2.35, f, 2.4)
		return 6.75
	end

	-- ---------- Granaten ----------
	function GRANATE.flick(z: Zeug, f: Color3) -- Glasdose voll Reparaturpaste, darum ein Zahnkranz
		z.y(0.92, 1.0, "y", 0, 0, 0, f, NEON)
		z.y(1.08, 0.7, "y", 0, 0, 0, WEISS, GLAS, { t = 0.55 })
		for _, y in { -0.56, 0.56 } do z.y(1.16, 0.24, "y", 0, y, 0, HELL, METALL) end
		for i = 1, 8 do z.k(0.2, 0.22, 0.28, math.cos(i * PI / 4) * 0.62, -0.56, math.sin(i * PI / 4) * 0.62, STAHL, METALL, { r = CFrame.Angles(0, -i * PI / 4, 0) }) end
		z.y(0.42, 0.34, "y", 0, 0.8, 0, DUNKEL, METALL)
		z.k(0.7, 0.14, 0.24, 0.16, 1.0, 0, HELL, METALL)
		z.reif(0.22, 0.07, 0.08, 9, -0.46, 0.84, 0, GELB, METALL)
	end
	function GRANATE.stoss(z: Zeug, f: Color3) -- Kugel im Gestell, vorn und hinten Prallplatten auf Federn
		z.q(0.92, 0, 0, 0, f, NEON)
		z.reif(0.6, 0.16, 0.24, 12, 0, 0, 0, DUNKEL, METALL, { lage = dreh(90, 0, 0) })
		for _, s in { -1, 1 } do
			for i = 0, 1 do z.y(0.62 - i * 0.14, 0.12, "y", 0, s * (0.5 + i * 0.16), 0, HELL, METALL) end
			z.y(1.0, 0.18, "y", 0, s * 0.86, 0, STAHL, METALL)
			z.k(0.16, 1.5, 0.2, s * 0.62, 0, 0, STAHL, METALL)
		end
		z.k(0.4, 0.2, 0.24, 0, 1.04, 0, GELB, METALL)
	end

	-- ---------- Fallen ----------
	function FALLE.schleuder(z: Zeug, f: any) -- die Platte liegt auf Federn und klappt um ihre hintere Kante hoch
		for _, x in { -1, 1 } do
			for _, y in { -1, 1 } do z.y(1.1, 0.1, "y", x * (f.b / 2 - 2.2), 0.1, y * 1.9, STAHL, METALL) end
		end
		local g = gelenk(z, "Platte", CFrame.new(0, 0.2, f.t / 2 - 1.1))
		local t = f.t - 2.2
		g.k(f.b - 2, 0.18, t, 0, 0, -t / 2, f.farbe:Lerp(SCHWARZ, 0.35), RIFFEL)
		for i = 0, 2 do g.k(f.b - 3.4 - i * 1.6, 0.08, 0.5, 0, 0.12, -t + 1.2 + i * 1.7, f.farbe, NEON, { lampe = true }) end
		for _, s in { -1, 1 } do g.k(0.3, 0.12, t - 0.4, s * (f.b / 2 - 1.35), 0.12, -t / 2, SCHWARZ, METALL) end
	end
	function FALLE.kolben(z: Zeug, f: any) -- drei Reihen, je vier Kolben; sie stecken im Boden und reichen nie bis zur Decke darunter
		for r = 1, 3 do
			local q = (r - 2) * 2.5
			z.k(f.b - 1.6, 0.06, 1.9, 0, 0.09, q, SCHWARZ, METALL)
			local g = gelenk(z, "Kolben" .. r, CFrame.new(0, 0, q))
			for i = 0, 3 do
				local x = -3.75 + i * 2.5
				z.y(1.9, 0.18, "y", x, 0.14, q, STAHL, METALL)
				g.y(0.8, 1.75, "y", x, -0.8, 0, HELL, METALL)
				g.y(1.5, 0.3, "y", x, 0.16, 0, f.farbe:Lerp(SCHWARZ, 0.15), METALL)
				g.y(0.7, 0.12, "y", x, 0.34, 0, f.farbe, NEON, { lampe = true })
			end
		end
	end

	-- ---------- Funkenspule ----------
	function M.spule(z: Zeug)
		local f = rgb(150, 130, 255)
		z.y(2.9, 0.5, "y", 0, 0.25, 0, SCHWARZ, RIFFEL, { fest = true })
		z.y(1.3, 3.6, "y", 0, 2.2, 0, DUNKEL, METALL, { fest = true })
		for i = 0, 6 do z.y(1.75 - i * 0.08, 0.26, "y", 0, 0.85 + i * 0.42, 0, if i % 2 == 0 then KUPFER else KUPFER:Lerp(SCHWARZ, 0.3), METALL) end
		for i = 1, 3 do z.k(0.24, 1.8, 0.7, math.cos(i * PI * 2 / 3) * 1.1, 1.2, math.sin(i * PI * 2 / 3) * 1.1, GELB, METALL, { r = CFrame.Angles(0, -i * PI * 2 / 3, 0) }) end
		local g = z.dreher(0, 4.3, 0, "y", 120, true)
		g.reif(1.2, 0.26, 0.3, 14, 0, 0, 0, HELL, METALL, { lage = dreh(90, 0, 0) })
		for i = 0, 2 do g.k(1.1, 0.14, 0.2, math.cos(i * PI * 2 / 3) * 0.6, 0, math.sin(i * PI * 2 / 3) * 0.6, STAHL, METALL, { r = CFrame.Angles(0, -i * PI * 2 / 3, 0) }) end
		z.y(0.5, 0.9, "y", 0, 4.4, 0, STAHL, METALL)
		z.q(1.3, 0, 5.2, 0, f, NEON, { lampe = true, licht = { 14, 1.4 } })
	end

	-- ---------- Auftragstafel ----------
	function STATION.auftrag(z: Zeug, _ware: string)
		z.k(5.8, 4.2, 0.2, 0, 4.7, -0.1, rgb(126, 88, 54), HOLZ)
		for _, s in { -1, 1 } do
			z.k(5.9, 0.24, 0.34, 0, 4.7 + s * 2.08, -0.17, DUNKEL, METALL)
			z.k(0.24, 4.4, 0.34, s * 2.86, 4.7, -0.17, DUNKEL, METALL)
			z.k(0.9, 1.1, 0.05, s * 2.1, 3.35, -0.24, if s < 0 then rgb(236, 226, 196) else rgb(206, 222, 230), GLATT, { r = dreh(0, 0, s * 5) })
			z.q(0.16, s * 2.1, 3.84, -0.28, ROT, GLATT)
		end
		z.k(5.0, 2.4, 0.12, 0, 5.3, -0.26, rgb(22, 26, 34), GLATT, { n = "Tafel" }) -- hier steht der Auftrag (ZmAusbau)
		z.k(5.1, 0.12, 0.16, 0, 4.04, -0.28, GELB, NEON, { licht = { 10, 0.8 } })
		z.k(2.6, 0.9, 0.1, 0, 3.35, -0.25, rgb(214, 190, 140), GLATT)
		for i = 0, 2 do z.k(2.0 - i * 0.4, 0.1, 0.06, -0.1 - i * 0.2, 3.6 - i * 0.24, -0.31, DUNKEL, GLATT) end
		schild(z, 4.6, 0.9, 7.6, 0.2, GELB)
	end

	-- ---------- Sicherungskasten ----------
	local function sicherung(z: Zeug, y: number) -- dicke Glassicherung mit Kupferkappen, steht
		z.y(0.62, 1.3, "y", 0, y, 0, rgb(255, 206, 90), NEON)
		z.y(0.8, 1.1, "y", 0, y, 0, WEISS, GLAS, { t = 0.6 })
		for _, s in { -1, 1 } do
			z.y(0.92, 0.42, "y", 0, y + s * 0.72, 0, KUPFER, METALL)
			z.y(0.5, 0.2, "y", 0, y + s * 1.0, 0, HELL, METALL)
		end
	end
	function STATION.sicherung(z: Zeug, _ware: string)
		z.k(4.2, 5.6, 0.8, 0, 3.9, -0.4, rgb(88, 98, 116), METALL, { fest = true })
		z.k(3.7, 5.0, 0.12, 0, 3.9, -0.8, SCHWARZ, METALL)
		for i = -1, 1 do
			z.k(1.0, 3.0, 0.12, i * 1.15, 4.3, -0.86, DUNKEL, METALL)
			for _, s in { -1, 1 } do z.k(0.8, 0.3, 0.4, i * 1.15, 4.3 + s * 1.2, -1.0, KUPFER, METALL) end
			local g = Instance.new("Model") -- die eingesetzte Sicherung: unsichtbar, bis sie gefunden ist (ZmAusbau)
			g.Name = "Fach" .. (i + 2)
			g.Parent = z.m
			local k = zeug(g, z.basis * CFrame.new(i * 1.15, 4.3, -1.05), z.bild)
			sicherung(k, 0)
			for _, t in g:GetDescendants() do
				if t:IsA("BasePart") and not z.bild then
					t:SetAttribute("Durch", t.Transparency)
					t.Transparency = 1
				end
			end
			z.y(0.3, 0.12, "z", i * 1.15, 2.4, -0.88, ROT, NEON, { n = "Zeiger" .. (i + 2) })
		end
		z.k(3.2, 0.5, 0.3, 0, 1.75, -0.9, GELB, METALL)
		for _, s in { -1, 1 } do
			z.y(0.34, 1.1, "y", s * 1.4, 0.65, -0.4, SCHWARZ, STOFF)
			z.k(0.3, 5.7, 0.95, s * 2.0, 3.9, -0.5, GELB:Lerp(SCHWARZ, 0.2), METALL)
		end
		schild(z, 4.2, 0.85, 7.6, 0.5, rgb(255, 206, 90))
	end

	-- ---------- Bilder und lose Dinge ----------
	function WARE.sicherung(z: Zeug)
		local k = zeug(z.m, z.basis * dreh(0, 0, -24), z.bild)
		sicherung(k, 0)
	end
	function WARE.auftrag(z: Zeug) -- Klemmbrett
		z.k(2.6, 3.4, 0.2, 0, 0, 0.1, rgb(126, 88, 54), HOLZ)
		z.k(2.2, 2.8, 0.1, 0, -0.12, -0.06, WEISS, GLATT)
		for i = 0, 3 do
			z.k(0.3, 0.3, 0.08, -0.75, 0.75 - i * 0.58, -0.12, if i < 2 then GRUEN else STAHL, GLATT)
			z.k(1.2, 0.14, 0.08, 0.2, 0.75 - i * 0.58, -0.12, DUNKEL, GLATT)
		end
		z.k(1.2, 0.5, 0.3, 0, 1.6, -0.05, STAHL, METALL)
	end
	function WARE.abwurf(z: Zeug) -- Frachtkiste mit Gurten, die Mitte liegt in der Kiste
		z.k(3.0, 2.2, 3.0, 0, 0, 0, rgb(168, 122, 74), HOLZ)
		for _, s in { -1, 1 } do
			z.k(3.2, 0.3, 3.2, 0, s * 1.0, 0, DUNKEL, METALL)
			z.k(0.4, 2.3, 3.14, s * 0.85, 0, 0, GELB, STOFF)
			for _, q in { -1, 1 } do z.k(0.34, 2.4, 0.34, s * 1.5, 0, q * 1.5, STAHL, METALL) end
			z.k(1.0, 0.24, 0.1, 0, 0.35, s * 1.55, GRUEN, NEON)
		end
		z.y(0.7, 0.3, "y", 0, 1.3, 0, GRUEN, NEON)
	end
	function WARE.drohne(z: Zeug) -- vier Rotoren, Gestell, Licht
		z.k(1.9, 0.6, 2.4, 0, 0, 0, DUNKEL, METALL)
		z.k(1.4, 0.3, 1.8, 0, 0.42, 0, GELB, METALL)
		z.q(0.5, 0, 0, -1.25, ROT, NEON)
		for i = 0, 3 do
			local a = i * PI / 2 + PI / 4
			local x, y = math.cos(a) * 1.9, math.sin(a) * 1.9
			z.k(1.7, 0.2, 0.3, x * 0.62, 0.1, y * 0.62, STAHL, METALL, { r = CFrame.Angles(0, -a, 0) })
			z.y(0.4, 0.5, "y", x, 0.25, y, DUNKEL, METALL)
			z.y(1.9, 0.06, "y", x, 0.55, y, HELL, GLAS, { t = 0.5 })
		end
		z.k(0.14, 1.5, 0.14, 0, -1.0, 0, STAHL, METALL)
	end
end

return F
