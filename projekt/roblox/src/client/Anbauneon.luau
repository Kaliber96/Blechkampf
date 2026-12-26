--!strict
-- Anbauneon: eigene Anbauten der Karten Neon-Distrikt und Neonkreuzung: Kantenschutz und Spanngurte an Kisten, Planen, Pfützen, geflickter Asphalt, Papier in den Ecken.
-- Anbau.luau ruft die Funktion mit dem Namen der Karte auf, wenn ihr Bild einen Eintrag „anbau“ hat (Vorrat an Teilen je Stufe). Das Werkzeug erklärt
-- shared/Bildart.luau (Anbauzeug): Am Boden bleibt alles unter 0,55 Studs, an Blöcken höchstens 0,6 Studs davor. Nichts davon ist fest.
local Bildart = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bildart"))

local A = {} :: Bildart.Eigenbau
type Zeug = Bildart.Anbauzeug

local c, V, PI = Color3.fromRGB, Vector3.new, math.pi
local M = Enum.Material
local WALZE = Enum.PartType.Cylinder

local function heller(f: Color3, x: number): Color3 return f:Lerp(c(255, 255, 255), x) end
local function dunkler(f: Color3, x: number): Color3 return f:Lerp(c(0, 0, 0), x) end

-- Steckt der Punkt in einem anderen festen Block? Dort sähe man das Teil nicht
local function drin(h: Zeug, p: Vector3, ausser: BasePart): boolean
	for _, b in h.bloecke do
		if b == ausser or (b.Position - p).Magnitude > b.Size.Magnitude / 2 then continue end
		local o = b.CFrame:PointToObjectSpace(p)
		if math.abs(o.X) < b.Size.X / 2 + 0.06 and math.abs(o.Y) < b.Size.Y / 2 + 0.06 and math.abs(o.Z) < b.Size.Z / 2 + 0.06 then return true end
	end
	return false
end
-- Höchste Stelle des Bodens unter einem flachen Teil: Reicht es über den Rand eines Weges, liegt es oben auf
local function hoehe(h: Zeug, x: number, z: number, bx: number, bz: number): number
	local y = (h.boden(x, z))
	local grenze = y + 0.22 -- eine Schwelle oder Stufe daneben zählt nicht
	for sx = -1, 1 do
		for sz = -1, 1 do
			local n = h.boden(x + sx * bx, z + sz * bz)
			if n > y and n < grenze then y = n end
		end
	end
	return y
end

-- Kisten über „ab“ Studs Höhe: Winkeleisen an den Kanten, ein Gurt darum oder eine Plane darüber
local function kisten(h: Zeug, ab: number, je: number, eisen: Color3, planen: { Color3 })
	h.saat(11)
	for _, t in h.bloecke do
		if t.Name ~= "Kiste" or t.Size.Y < ab or (t :: Part).Shape == WALZE then continue end
		if h.platz() < 26 or not h.weiter() then return end
		local wahl = h.z()
		if wahl > je then continue end
		local plane = wahl < je * 0.3
		local tuch = planen[1 + math.floor(h.z() * #planen) % #planen]
		local lang = 0.5 + h.z() * 0.3
		for i, s in h.seiten(t) do
			local b, hh = s.b, s.h
			if drin(h, (s.cf * CFrame.new(0, 0, 0.1)).Position, t) or drin(h, (s.cf * CFrame.new(b * 0.4, -hh * 0.3, 0.1)).Position, t) or drin(h, (s.cf * CFrame.new(-b * 0.4, -hh * 0.3, 0.1)).Position, t) then continue end
			if plane then -- Plane: hängt an jeder Seite verschieden weit herunter, unten eine dicke Saumkante
				local tief = hh * math.clamp(lang + (h.z() - 0.5) * 0.36, 0.3, 0.92)
				h.teil(V(b + 0.1, tief, 0.09), s.cf * CFrame.new(0, hh / 2 - tief / 2 + 0.02, 0.055 + i * 0.004), dunkler(tuch, h.z() * 0.12), M.Fabric)
				h.teil(V(b + 0.14, 0.12, 0.16), s.cf * CFrame.new(0, hh / 2 - tief + 0.05, 0.07 + i * 0.004), dunkler(tuch, 0.3), M.Fabric)
			else
				for _, q in { -1, 1 } do h.teil(V(0.3, hh - 0.04, 0.05), s.cf * CFrame.new(q * (b / 2 - 0.13), 0, 0.02 + i * 0.003), eisen, M.Metal) end
				h.teil(V(b - 0.56, 0.22, 0.05), s.cf * CFrame.new(0, hh / 2 - 0.2, 0.016), dunkler(eisen, 0.25), M.Metal)
				if h.stufe >= 3 then h.teil(V(b - 0.56, 0.3, 0.05), s.cf * CFrame.new(0, -hh / 2 + 0.2, 0.016), dunkler(eisen, 0.45), M.Metal) end
			end
		end
	end
end

-- Flache Scheibe am Boden
local function scheibe(h: Zeug, x: number, z: number, d: number, y: number, f: Color3, stoff: Enum.Material): Part
	return h.teil(V(0.04, d, d), CFrame.new(x, y, z) * CFrame.Angles(0, 0, PI / 2), f, stoff, WALZE)
end
-- Pfütze: ein matter nasser Rand, darin spiegelnde Flecken, die zu einer Fläche zusammenlaufen
local function pfuetze(h: Zeug, x: number, z: number, d: number)
	local w = h.z() * PI * 2
	local flecken: { Vector3 } = {} -- X und Z = Ort, Y = Durchmesser
	for i = 0, if h.stufe >= 3 then 4 else 0 do
		local s, r, q = d * 0.84, 0, 0
		if i > 0 then -- die kleineren sitzen links und rechts auf einer schiefen Linie: So wird der Fleck länglich statt rund
			s = d * (0.62 - i * 0.07 + h.z() * 0.16)
			r = (if i % 2 == 0 then 1 else -1) * d * (0.2 + i * 0.09)
			q = (h.z() - 0.5) * d * 0.34
		end
		table.insert(flecken, V(x + math.cos(w) * r - math.sin(w) * q, s, z + math.sin(w) * r + math.cos(w) * q))
	end
	-- alle auf gleicher Höhe, auch wenn nur einer auf einen Weg oder eine Fuge hinausreicht
	local unten = h.boden(x, z)
	local y = hoehe(h, x, z, d * 0.5, d * 0.5)
	for _, o in flecken do
		local n = hoehe(h, o.X, o.Z, o.Y * 0.4, o.Y * 0.4)
		if n > y and n < unten + 0.22 then y = n end
	end
	local rand = scheibe(h, x, z, d * 1.24, y + 0.015, c(58, 58, 58), M.SmoothPlastic)
	rand.Transparency, rand.Reflectance = 0.8, 0.08
	for i, o in flecken do
		scheibe(h, o.X, o.Z, o.Y, y + 0.04 + i * 0.006, c(74, 75, 77), M.SmoothPlastic).Reflectance = 0.22 -- undurchsichtig: So laufen die Kreise zu EINEM Fleck zusammen
	end
end
local function pfuetzen(h: Zeug, zahl: number, orte: { Vector3 })
	h.saat(23)
	for _, o in orte do
		if h.platz() < 7 or not h.weiter() then return end
		pfuetze(h, o.X, o.Z, o.Y)
	end
	for _ = 1, zahl do
		if h.platz() < 5 or not h.weiter() then return end
		local x, z, d = (h.z() - 0.5) * (h.breite - 14), (h.z() - 0.5) * (h.tiefe - 14), 2.4 + h.z() * 3
		if h.frei(x, z, d * 0.8) then pfuetze(h, x, z, d) end
	end
end

-- Spiegelung auf nassem Boden: unter einer Lampe oder Reklame ein weiter weicher Schein, darin lange schmale Streifen in ihrer Farbe. Alles liegt auf einer
-- durchsichtigen Fläche knapp über dem Boden (wie Bodenlicht.luau); weg zeigt von der Wand fort. Nur „Hoch“
local PUNKTE = 10
local function spiegelung(h: Zeug, o: Vector3, weg: Vector3, breit: number, lang: number, farbe: Color3, stark: number)
	if h.stufe < 3 or h.platz() < 1 or not h.weiter() then return end
	local mitte = V(o.X, 0, o.Z) + weg * lang / 2
	local p = h.teil(V(breit, 0.05, lang), CFrame.lookAt(V(mitte.X, 0.215, mitte.Z), V(mitte.X, 0.215, mitte.Z) + weg), farbe, M.SmoothPlastic)
	p.Transparency = 1
	local g = Instance.new("SurfaceGui")
	g.AutoLocalize = false
	g.Name, g.Face, g.ResetOnSpawn = "Spiegelung", Enum.NormalId.Top, false
	g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance, g.ZOffset = Enum.SurfaceGuiSizingMode.PixelsPerStud, PUNKTE, 0, 150, 2
	g.ClipsDescendants = true
	local function fleck(x: number, y: number, b: number, l: number, durch: number, weich: number, f: Color3)
		local r = Instance.new("Frame")
		r.BackgroundTransparency, r.BorderSizePixel, r.AnchorPoint = 1, 0, Vector2.new(0.5, 0.5)
		r.Position, r.Size = UDim2.fromOffset(x * PUNKTE, y * PUNKTE), UDim2.fromOffset(b * PUNKTE, l * PUNKTE)
		pcall(function() -- die Schattenart ist neu in Roblox: Fehlt sie, bleibt der Boden ohne Schein
			local n: any = Instance.new("UIShadow" :: any)
			n.Color, n.Transparency = farbe:Lerp(f, 0.5), durch
			n.BlurRadius, n.Spread = UDim.new(0, weich * PUNKTE), UDim2.fromOffset(0, 0)
			n.Parent = r
		end)
		r.Parent = g
	end
	fleck(breit / 2, lang * 0.56, breit * 0.5, lang * 0.4, 1 - 0.3 * stark, lang * 0.24, farbe)
	h.saat(math.floor(math.abs(o.X) * 7 + math.abs(o.Z) * 3) + 5)
	for i = 1, 4 do
		local l = lang * (0.24 + h.z() * 0.42)
		fleck(breit * (0.2 + (i - 0.5) * 0.6 / 4 + (h.z() - 0.5) * 0.1), lang * (0.95 - h.z() * 0.22) - l / 2, 0.24 + h.z() * 0.5, l, 1 - (0.35 + h.z() * 0.4) * stark, 0.35, heller(farbe, 0.25))
	end
	g.Parent = p
end

-- Aufgerissene und wieder zugegossene Stellen in der Straße
local function flicken(h: Zeug, zahl: number, f: Color3)
	h.saat(31)
	for i = 1, zahl do
		if h.platz() < 3 or not h.weiter() then return end
		local x, z = (h.z() - 0.5) * (h.breite - 16), (h.z() - 0.5) * (h.tiefe - 16)
		local l, b = 4 + h.z() * 6, 1.6 + h.z() * 2
		if not h.frei(x, z, l * 0.6) then continue end
		local quer = h.z() < 0.5
		local y = hoehe(h, x, z, (if quer then l else b) / 2, (if quer then b else l) / 2)
		local cf = CFrame.new(x, y + 0.018 + (i % 3) * 0.03, z) * CFrame.Angles(0, if quer then 0 else PI / 2, 0)
		h.teil(V(l, 0.05, b), cf, dunkler(f, h.z() * 0.16), M.Asphalt)
		for _, s in { -1, 1 } do h.teil(V(l + 0.1, 0.05, 0.12), cf * CFrame.new(0, 0.03, s * b / 2), c(40, 39, 38), M.SmoothPlastic) end
	end
end

-- Risse im Belag: ein gezackter Hauptriss mit kurzen Seitenästen, dazu alte Ölflecken
local function risse(h: Zeug, zahl: number)
	h.saat(61)
	for i = 1, zahl do
		if h.platz() < 10 or not h.weiter() then return end
		local x, z = (h.z() - 0.5) * (h.breite - 20), (h.z() - 0.5) * (h.tiefe - 20)
		if not h.frei(x, z, 6) then continue end
		local w = h.z() * PI * 2
		for j = 1, 6 do
			local l = 1.3 + h.z() * 1.8
			local nx, nz = x + math.cos(w) * l, z + math.sin(w) * l
			if not h.frei(nx, nz, 1.6) then break end
			local y = hoehe(h, (x + nx) / 2, (z + nz) / 2, 0.8, 0.8) + 0.012 + j * 0.0015
			h.teil(V(l + 0.08, 0.04, 0.13 - j * 0.012), CFrame.new((x + nx) / 2, y, (z + nz) / 2) * CFrame.Angles(0, -w, 0), c(30, 30, 33), M.SmoothPlastic)
			if j % 2 == 0 then
				local a, k = w + (if h.z() < 0.5 then 0.9 else -0.9), 0.8 + h.z()
				h.teil(V(k, 0.04, 0.06), CFrame.new(nx + math.cos(a) * k / 2, hoehe(h, nx + math.cos(a) * k / 2, nz + math.sin(a) * k / 2, 0.5, 0.5) + 0.013 + j * 0.0015, nz + math.sin(a) * k / 2) * CFrame.Angles(0, -a, 0), c(32, 32, 35), M.SmoothPlastic)
			end
			x, z = nx, nz
			w += (h.z() - 0.5) * 1.3
		end
		if i % 2 == 0 then
			local ox, oz, d = x + 2 + h.z() * 3, z + (h.z() - 0.5) * 6, 1.6 + h.z() * 1.8
			if h.frei(ox, oz, d * 0.6) then scheibe(h, ox, oz, d, hoehe(h, ox, oz, d / 2, d / 2) + 0.015, c(46, 44, 42), M.SmoothPlastic).Transparency = 0.6 end
		end
	end
end

-- Gullydeckel mit Rahmen
local function gullys(h: Zeug, orte: { Vector3 }, f: Color3)
	for _, o in orte do
		if h.platz() < 3 or not h.frei(o.X, o.Z, 1.4) then continue end
		local y = h.boden(o.X, o.Z)
		scheibe(h, o.X, o.Z, 2.7, y + 0.015, dunkler(f, 0.45), M.Metal)
		scheibe(h, o.X, o.Z, 2.3, y + 0.05, f, M.DiamondPlate)
	end
end

-- Leuchtende Reklame: kein glattes Rechteck, sondern ein alter Kasten aus Feldern – ein Feld ist ausgefallen, davor schräge Leuchtbahnen, unten Straßendreck
local function kaesten(h: Zeug, tot: Color3, bahn: Color3)
	h.saat(71)
	for _, t in h.karte:GetDescendants() do
		if not t:IsA("BasePart") or t.Name ~= "Werbetafel" or t.Material ~= M.Neon then continue end
		if h.platz() < 14 or not h.weiter() then return end
		-- Vorn ist dort, wo kein Block steht
		local quer = t.Size.X < t.Size.Z
		local b, hh, dick = if quer then t.Size.Z else t.Size.X, t.Size.Y, if quer then t.Size.X else t.Size.Z
		local vorn = if quer then t.CFrame.RightVector else t.CFrame.LookVector
		if drin(h, t.Position + vorn * 0.5, t) then vorn = -vorn end
		local cf = CFrame.lookAt(t.Position, t.Position - vorn) * CFrame.new(0, 0, dick / 2)
		local seite = if h.z() < 0.5 then -1 else 1
		local n = if b > 7 then 4 else 3
		local feld = b / n
		-- ausgefallenes Feld am Rand, die Stege zwischen den Feldern
		h.teil(V(feld - 0.08, hh - 0.1, 0.05), cf * CFrame.new(seite * (b - feld) / 2, 0, 0.016), tot, M.SmoothPlastic)
		for i = 1, n - 1 do h.teil(V(0.14, hh - 0.06, 0.07), cf * CFrame.new(-b / 2 + i * feld, 0, 0.026), c(34, 32, 32), M.Metal) end
		if h.stufe >= 3 then
			local l = (b - feld) * 0.86
			for i = 1, 3 do -- Leuchtbahnen: verschieden lang, leicht geneigt, eine davon dunkel
				local lang = l * (0.5 + h.z() * 0.4)
				local x = -seite * (feld / 2 + (h.z() - 0.5) * (l - lang) * 0.8)
				h.teil(V(lang, hh * (0.07 + h.z() * 0.06), 0.06), cf * CFrame.new(x, hh * (0.3 - i * 0.17), 0.05 + i * 0.006) * CFrame.Angles(0, 0, -seite * 0.07), if i == 2 then tot else bahn, if i == 2 then M.SmoothPlastic else M.Neon)
			end
			local dreck = h.teil(V(b - 0.02, hh * 0.16, 0.05), cf * CFrame.new(0, -hh * 0.41, 0.085), c(38, 34, 30), M.SmoothPlastic)
			dreck.Transparency = 0.45
			for _ = 1, 3 do
				local lauf = h.teil(V(0.1 + h.z() * 0.16, hh * (0.3 + h.z() * 0.5), 0.05), cf * CFrame.new((h.z() - 0.5) * b * 0.9, hh * (0.1 + h.z() * 0.08), 0.092 + h.z() * 0.002), c(38, 34, 30), M.SmoothPlastic)
				lauf.Transparency = 0.6
			end
		end
	end
end

-- Tote Reklamekästen an der Mauer: Rippen eines heruntergelassenen Ladens über die ganze Breite, ein Griffholm, zwei Führungen
local function laeden(h: Zeug, ab: number, f: Color3)
	local tafeln: { Vector3 } = {}
	for _, t in h.karte:GetDescendants() do
		if t:IsA("BasePart") and t.Name == "Werbetafel" then table.insert(tafeln, t.Position) end
	end
	for _, t in h.karte:GetDescendants() do
		if not t:IsA("BasePart") or t.Name ~= "Tafelrahmen" or math.max(t.Size.X, t.Size.Z) < ab then continue end
		local lebt = false
		for _, o in tafeln do lebt = lebt or (o - t.Position).Magnitude < 1.5 end
		if lebt then continue end
		if h.platz() < 12 or not h.weiter() then return end
		local p = t.Position
		local innen = if math.abs(p.X) / h.breite > math.abs(p.Z) / h.tiefe then V(-math.sign(p.X), 0, 0) else V(0, 0, -math.sign(p.Z))
		local cf = CFrame.lookAt(p, p - innen) * CFrame.new(0, 0, math.min(t.Size.X, t.Size.Z) / 2)
		local b, hh = math.max(t.Size.X, t.Size.Z), t.Size.Y
		local n = if h.stufe >= 3 then 6 else 2
		for i = 1, n do h.teil(V(b - 0.62, 0.09, 0.07), cf * CFrame.new(0, (i / (n + 1) - 0.5) * hh, 0.028), dunkler(f, 0.4), M.Metal) end
		for _, s in { -1, 0, 1 } do h.teil(V(0.26, hh - 0.08, 0.1), cf * CFrame.new(s * (b / 2 - 0.16), 0, 0.042), dunkler(f, 0.25), M.Metal) end
		h.teil(V(b + 0.2, 0.2, 0.16), cf * CFrame.new(0, -hh / 2 + 0.02, 0.05), dunkler(f, 0.5), M.Metal)
	end
end

-- Lampenkasten an einer Mauer im Feld (das Licht dazu steht in BildNeon.luau: strahler mit halle)
local function lampen(h: Zeug, orte: { { Vector3 } }, licht: Color3)
	for _, o in orte do
		if h.platz() < 3 then return end
		local cf = CFrame.lookAt(o[1], o[1] - o[2]) -- +Z zeigt von der Wand weg
		h.teil(V(1.5, 0.5, 0.48), cf * CFrame.new(0, 0, 0.27), c(56, 54, 52), M.Metal)
		h.teil(V(1.2, 0.12, 0.34), cf * CFrame.new(0, -0.27, 0.27), licht, M.Neon)
		h.teil(V(0.3, 0.9, 0.12), cf * CFrame.new(0, 0.3, 0.075), c(44, 42, 42), M.Metal)
	end
end

-- Papier, Pappe und Bretter am Fuß der Mauern und Wände
local function abfall(h: Zeug, zahl: number)
	h.saat(47)
	for _ = 1, zahl do
		if h.platz() < 1 or not h.weiter() then return end
		local x, z = (h.z() - 0.5) * (h.breite - 8), (h.z() - 0.5) * (h.tiefe - 8)
		if math.abs(x) < h.breite / 2 - 9 and math.abs(z) < h.tiefe / 2 - 9 and h.frei(x, z, 3.4) then continue end -- nur in Ecken und an Wänden
		if not h.frei(x, z, 0.9) then continue end
		local art = h.z()
		local g = if art < 0.6 then V(0.4 + h.z() * 0.5, 0.03, 0.5 + h.z() * 0.4) elseif art < 0.85 then V(1.1 + h.z(), 0.07, 0.9 + h.z() * 0.6) else V(0.3, 0.1, 2 + h.z() * 1.6)
		local f = if art < 0.6 then heller(c(120, 114, 100), h.z() * 0.2) elseif art < 0.85 then c(116, 90, 66) else c(98, 78, 60)
		h.teil(g, CFrame.new(x, hoehe(h, x, z, 0.8, 0.8) + g.Y / 2 + 0.03, z) * CFrame.Angles(0, h.z() * PI, 0), f, if art < 0.6 then M.SmoothPlastic elseif art < 0.85 then M.Cardboard else M.Wood)
	end
end

A["Neon-Distrikt"] = function(h: Zeug)
	-- Pfützen zuerst dort, wo die roten Reklamen hineinscheinen, und auf den Wegen zur Mitte
	pfuetzen(h, if h.stufe >= 3 then 34 else 6, {
		V(-153, 5.4, -89), V(17, 6, -88), V(39, 4.6, -90), V(-158, 5, 90), V(74, 6, 89), V(96, 4.4, 90), V(-165, 5, -12), V(165, 5, -19),
		V(-9, 4.6, 15), V(12, 5.2, -13), V(-140, 4.8, -56), V(-90, 5, -28),
	})
	local ROT, GELB = c(255, 58, 50), c(255, 170, 92)
	for _, o in { V(-155.8, 0, -97), V(14.2, 0, -97), V(42.5, 0, -97) } do spiegelung(h, o, V(0, 0, 1), 18, 17, ROT, 1) end
	for _, o in { V(-155.8, 0, 97), V(70.8, 0, 97), V(99.2, 0, 97) } do spiegelung(h, o, V(0, 0, -1), 18, 17, ROT, 1) end
	spiegelung(h, V(-173, 0, -15.7), V(1, 0, 0), 19, 17, ROT, 1)
	spiegelung(h, V(173, 0, -15.7), V(-1, 0, 0), 19, 17, ROT, 1)
	spiegelung(h, V(0, 0, 6), V(0, 0, 1), 9, 15, GELB, 0.7)
	spiegelung(h, V(0, 0, -6), V(0, 0, -1), 9, 15, GELB, 0.7)
	spiegelung(h, V(-76.8, 0, -8.6), V(1, 0, 0), 8, 12, GELB, 0.7)
	spiegelung(h, V(76.8, 0, 8.6), V(-1, 0, 0), 8, 12, GELB, 0.7)
	spiegelung(h, V(-42.5, 0, 97), V(0, 0, -1), 9, 14, GELB, 0.7)
	gullys(h, { V(-87, 0, -30), V(87, 0, 30), V(-30, 0, 53), V(30, 0, -53), V(-120, 0, -53), V(120, 0, 53) }, c(92, 90, 88))
	lampen(h, { { V(0, 12.4, 5.17), V(0, 0, 1) }, { V(0, 12.4, -5.05), V(0, 0, -1) }, { V(-77.36, 7.53, -8.6), V(1, 0, 0) }, { V(77.44, 7.53, 8.6), V(-1, 0, 0) } }, c(255, 206, 146))
	for _, s in { -1, 1 } do -- Deckenlampen der offenen Hallen: Blechwanne mit einer Röhre
		h.teil(V(3.2, 0.24, 0.7), CFrame.new(s * 112, 8.12, s * -29.5), c(86, 84, 80), M.Metal)
		h.teil(V(2.9, 0.12, 0.3), CFrame.new(s * 112, 7.96, s * -29.5), c(255, 206, 146), M.Neon)
	end
	kaesten(h, c(58, 28, 28), c(206, 84, 62))
	laeden(h, 12, c(120, 118, 112))
	kisten(h, 2.2, 0.62, c(86, 78, 70), { c(80, 84, 74), c(84, 82, 78), c(98, 90, 76) })
	flicken(h, if h.stufe >= 3 then 20 else 4, c(108, 106, 104))
	if h.stufe >= 3 then risse(h, 26) end
	abfall(h, if h.stufe >= 3 then 420 else 30)
end

A["Neonkreuzung"] = function(h: Zeug)
	pfuetzen(h, if h.stufe >= 3 then 26 else 6, {
		V(27, 5.4, -54), V(-52, 5, -55), V(-29, 5.6, 54), V(56, 5, 55), V(-104, 5, -28), V(104, 5, 31), V(-16, 4.6, 7), V(15, 5, -10), V(-40, 4.6, -12), V(40, 4.6, 8),
	})
	local WEISS, GELB, TUERKIS = c(196, 236, 218), c(255, 160, 64), c(70, 214, 214)
	for _, o in { V(27, 0, -62.4), V(-54, 0, -62.4), V(81, 0, -62.4) } do spiegelung(h, o, V(0, 0, 1), 9, 14, WEISS, 0.7) end
	for _, o in { V(-27, 0, 62.4), V(54, 0, 62.4), V(-81, 0, 62.4) } do spiegelung(h, o, V(0, 0, -1), 9, 14, WEISS, 0.7) end
	for _, x in { 13.6, 94.9 } do spiegelung(h, V(x, 0, -62.4), V(0, 0, 1), 16, 15, GELB, 0.9) end
	for _, x in { -94.9, -13.6, 13.6 } do spiegelung(h, V(x, 0, 62.4), V(0, 0, -1), 16, 15, GELB, 0.9) end
	for _, x in { -94.9, -40.7, 67.8 } do spiegelung(h, V(x, 0, -62.4), V(0, 0, 1), 16, 15, TUERKIS, 0.9) end
	spiegelung(h, V(-111.6, 0, -14.8), V(1, 0, 0), 17, 15, TUERKIS, 0.9)
	spiegelung(h, V(111.6, 0, -14.8), V(-1, 0, 0), 17, 15, TUERKIS, 0.9)
	gullys(h, { V(-56, 0, -14), V(56, 0, 14), V(-14, 0, 34), V(14, 0, -34), V(-90, 0, 34), V(90, 0, -34) }, c(88, 92, 92))
	kaesten(h, c(36, 44, 44), c(120, 158, 132))
	laeden(h, 12, c(116, 122, 120))
	kisten(h, 2.2, 0.7, c(122, 98, 50), { c(60, 86, 88), c(84, 90, 92), c(120, 96, 52) })
	flicken(h, if h.stufe >= 3 then 16 else 4, c(102, 107, 108))
	if h.stufe >= 3 then risse(h, 18) end
	abfall(h, if h.stufe >= 3 then 300 else 24)
end

return A
