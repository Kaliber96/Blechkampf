-- Kulisse (seit R-1.0): größere Karten, mehr Deckung, Bodenzeichen, Rohre und Lampen an den Mauern und eine Landschaft hinter der Mauer.
-- Alles Neue, das man anfassen kann (Deckung), steht als Eintrag in den Kartenteilen (m.parts), damit Bots, Startpunkte und Wegenetz es kennen.
-- Alles andere ist Zierde: nichts stößt daran, keine Kugel und kein Bot bemerkt es.
-- Wie Deckungen, Häuser, Wände und Boden je Welt aussehen, steht in Weltding.luau.
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)
local WD = require(script.Parent.Weltding)

local Ku = {}

local PI = math.pi

-- Faktor, um den die Karten größer werden (Maße aus Blechduell × Faktor)
Ku.FAKTOR_NORMAL = 1.8
Ku.FAKTOR_GROSS = 1.6

-- Begehbare Teehalle im Kirschgarten: Wandstärke und Türbreite (ein Läufer braucht 3,2 Studs plus ein Feld des Wegenetzes)
Ku.HALLENWAND = 1
Ku.HALLENTUER = 6

-- Zufallsfolge, die bei gleicher Saat immer gleich ist (jede Karte sieht bei jedem Aufbau gleich aus)
local function folge(saat: number): () -> number
	local s = saat % 2147483646 + 1
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

local function saatVon(name: string): number
	local s = 7
	for i = 1, #name do
		s = (s * 31 + string.byte(name, i)) % 1000003
	end
	return s
end

local function zier(eltern: Instance, name: string, size: Vector3, pos: Vector3, farbe: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Position = pos
	p.Color = farbe
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = eltern
	return p
end

-- Walze, deren Achse nach oben zeigt (Höhe, Durchmesser)
local function saeule(eltern: Instance, name: string, hoehe: number, d: number, pos: Vector3, farbe: Color3, mat: Enum.Material): Part
	local p = zier(eltern, name, Vector3.new(hoehe, d, d), pos, farbe, mat)
	p.Shape = Enum.PartType.Cylinder
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, PI / 2)
	return p
end

local function kugel(eltern: Instance, name: string, d: number, pos: Vector3, farbe: Color3, mat: Enum.Material): Part
	local p = zier(eltern, name, Vector3.new(d, d, d), pos, farbe, mat)
	p.Shape = Enum.PartType.Ball
	return p
end

-- Lichthof: eine etwas größere, fast durchsichtige Leuchtkopie um ein Leuchtteil (Neon + Bloom ergibt den Glanz)
function Ku.hof(eltern: Instance, teil: Part, zusatz: number, durchsicht: number?): Part
	-- Die großen, fast unsichtbaren Außenhöfe kosten viel (durchsichtige Flächen übereinander) und bringen wenig: weggelassen
	if (durchsicht or 0.82) >= 0.9 then return teil end
	local h = zier(eltern, "Lichthof", teil.Size + Vector3.new(zusatz, zusatz, zusatz), teil.Position, teil.Color, Enum.Material.Neon)
	h.Shape = teil.Shape
	h.CFrame = teil.CFrame
	h.Transparency = durchsicht or 0.82
	return h
end

-- ---------------------------------------------------------------------------------------------------------
-- 1. Größer machen und Deckung ergänzen
-- ---------------------------------------------------------------------------------------------------------

local cache: { [any]: any } = {}

local DECK = {
	-- Gewichte je Welt: kiste, fass, sperre, cont
	tech = { 3, 3, 3, 3 },
	stein = { 5, 3, 2, 2 },
}
local TECH = { hall = true, neon = true, moon = true, port = true, zmb = true, roof = true }

-- Karte größer machen: zusammenhängende Gebäude bleiben ganz, rücken aber auseinander (Mitte mal Faktor);
-- am Rand anliegende Teile bleiben am Rand. Danach Deckung in den neuen Platz, spiegelverkehrt (fair für beide Seiten).
function Ku.vergroessern(m: any, f: number): any
	if cache[m] then return cache[m] end
	local W, H = m.w * f, m.h * f
	local teile: { { number } } = m.parts
	local n = #teile
	local gr: { number } = {}
	for i = 1, n do gr[i] = i end
	local function wurzel(i: number): number
		while gr[i] ~= i do
			gr[i] = gr[gr[i]]
			i = gr[i]
		end
		return i
	end
	for i = 1, n do
		local a = teile[i]
		for j = i + 1, n do
			local b = teile[j]
			if a[1] <= b[1] + b[3] + 0.05 and b[1] <= a[1] + a[3] + 0.05 and a[2] <= b[2] + b[4] + 0.05 and b[2] <= a[2] + a[4] + 0.05 then
				gr[wurzel(i)] = wurzel(j)
			end
		end
	end
	-- Umriss je Gruppe
	local box: { [number]: { number } } = {}
	for i = 1, n do
		local r = wurzel(i)
		local p = teile[i]
		local b = box[r]
		if not b then
			box[r] = { p[1], p[2], p[1] + p[3], p[2] + p[4] }
		else
			b[1] = math.min(b[1], p[1])
			b[2] = math.min(b[2], p[2])
			b[3] = math.max(b[3], p[1] + p[3])
			b[4] = math.max(b[4], p[2] + p[4])
		end
	end
	local schub: { [number]: { number } } = {}
	for r, b in box do
		local function ort(lo: number, hi: number, gesamt: number, neu: number): number
			local breite = hi - lo
			local nlo = (lo + hi) / 2 * f - breite / 2
			if lo <= 0.01 then nlo = 0 elseif hi >= gesamt - 0.01 then nlo = neu - breite end
			return math.clamp(nlo, 0, neu - breite) - lo
		end
		schub[r] = { ort(b[1], b[3], m.w, W), ort(b[2], b[4], m.h, H) }
	end
	local neu: { { any } } = {}
	for i = 1, n do
		local p = teile[i]
		local s = schub[wurzel(i)]
		local q: { any } = { p[1] + s[1], p[2] + s[2], p[3], p[4], p[5], p[6] }
		if p[7] then q[7] = p[7] end
		neu[i] = q
	end

	-- Deckung: nur in der linken Hälfte würfeln, rechts spiegeln
	local zufall = folge(saatVon(m.n))
	local gew = if TECH[m.th] then DECK.tech else DECK.stein
	local summe = gew[1] + gew[2] + gew[3] + gew[4]
	local function frei(x: number, y: number, w: number, h: number, rand: number): boolean
		if x < 10 or y < 9 or x + w > W - 10 or y + h > H - 9 then return false end
		for _, p in neu do
			if p[5] < 6 and x < p[1] + p[3] + rand and x + w > p[1] - rand and y < p[2] + p[4] + rand and y + h > p[2] - rand then return false end
		end
		return true
	end
	-- Bauten (je ein Paar, links gewürfelt und rechts gespiegelt): große Häuser, kleine Häuser, Rundtürme, Winkelmauern.
	-- Alle stehen fest in m.parts (Bots, Startpunkte und Wegenetz kennen sie); Dächer, Fenster und Türen sind Zierde.
	local stil = if TECH[m.th] then "t" else "s"
	local flaeche = W * H
	local function bauPaar(art: string, bw: number, bh: number, h1: number, versuche: number, rand: number, extra: { { number } }?): boolean
		for _ = 1, versuche do
			local x = 12 + zufall() * (W / 2 - 26 - bw)
			local y = 12 + zufall() * (H - 24 - bh)
			local sx = W - x - bw
			if x > 8 and frei(x, y, bw, bh, rand) and frei(sx, y, bw, bh, rand) and (sx - (x + bw)) > rand * 1.5 then
				local function eintrag(px: number, spiegel: boolean): { any }
					local e: { any } = { px, y, bw, bh, 0, h1, art, stil }
					if spiegel then e[9] = 1 end
					return e
				end
				table.insert(neu, eintrag(x, false))
				table.insert(neu, eintrag(sx, true))
				return true
			end
		end
		return false
	end
	local erstesHaus: { number } = {} -- linke Kanten des ersten Häuserpaars
	local zahlGross = math.clamp(math.floor(flaeche / 14000), 1, 4)
	local zahlKlein = math.clamp(math.floor(flaeche / 8500), 2, 7)
	local zahlRund = math.clamp(math.floor(flaeche / 12000), 1, 5)
	local zahlWinkel = math.clamp(math.floor(flaeche / 6500), 2, 8)
	for _ = 1, zahlGross do
		local lang = zufall() < 0.5
		local a1, b1 = 15 + zufall() * 5, 10 + zufall() * 3
		if bauPaar("haus", if lang then a1 else b1, if lang then b1 else a1, 9 + zufall() * 2.5, 30, 8) and #erstesHaus == 0 then
			erstesHaus = { neu[#neu - 1][1], neu[#neu][1] }
		end
	end
	for _ = 1, zahlKlein do
		local lang = zufall() < 0.5
		local a1, b1 = 7.5 + zufall() * 2.5, 6 + zufall() * 1.5
		bauPaar("huette", if lang then a1 else b1, if lang then b1 else a1, 5.4 + zufall() * 0.8, 30, 6)
	end
	for _ = 1, zahlRund do
		local d = 4.6 + zufall() * 1.6
		bauPaar("rund", d, d, 11 + zufall() * 4, 30, 6)
	end
	-- Winkelmauern: zwei Teile bilden ein L (Höhe 5,5 – man muss herumlaufen)
	for _ = 1, zahlWinkel do
		local arm = 7 + zufall() * 4
		local dick = 1.5
		for _ = 1, 24 do
			local x = 12 + zufall() * (W / 2 - 26 - arm)
			local y = 12 + zufall() * (H - 24 - arm)
			local sx = W - x - arm
			local flip = zufall() < 0.5
			-- L: waagerechter Arm unten oder oben, senkrechter Arm links
			local oy = if flip then y + arm - dick else y
			if frei(x, y, arm, arm, 5) and frei(sx, y, arm, arm, 5) then
				table.insert(neu, { x, oy, arm, dick, 0, 5.5 })
				table.insert(neu, { x, y, dick, arm, 0, 5.5 })
				table.insert(neu, { sx, oy, arm, dick, 0, 5.5 })
				table.insert(neu, { sx + arm - dick, y, dick, arm, 0, 5.5 })
				break
			end
		end
	end
	local wunsch = math.floor((W * H - m.w * m.h) / 650)
	local versuche = 0
	local gesetzt = 0
	while gesetzt < wunsch and versuche < wunsch * 14 do
		versuche += 1
		local wert = zufall() * summe
		local art = if wert < gew[1] then "kiste" elseif wert < gew[1] + gew[2] then "fass" elseif wert < gew[1] + gew[2] + gew[3] then "sperre" else "cont"
		local lang = zufall() < 0.5
		local bw: number, bh: number, h1: number
		if art == "kiste" then
			bw, bh = 3.2 + zufall() * 1.6, 3.2 + zufall() * 1.6
			h1 = if zufall() < 0.4 then 4.5 else 3
		elseif art == "fass" then
			bw, bh, h1 = 2.3, 2.3, 3.4
		elseif art == "sperre" then
			bw, bh, h1 = if lang then 8 else 1.7, if lang then 1.7 else 8, 3
		else
			bw, bh, h1 = if lang then 11 else 4.4, if lang then 4.4 else 11, 4.6
		end
		-- linke Hälfte (Mitte ± 6 Studs bleibt frei, damit die Mitte nicht zuwächst)
		local x = 10 + zufall() * (W / 2 - 16 - bw)
		local y = 9 + zufall() * (H - 18 - bh)
		local sx = W - x - bw -- gespiegelt
		if frei(x, y, bw, bh, 6) and frei(sx, y, bw, bh, 6) then
			local function eintrag(px: number): { any }
				local e: { any } = { px, y, bw, bh, 0, h1 }
				if art ~= "kiste" then e[7] = art end
				return e
			end
			table.insert(neu, eintrag(x))
			table.insert(neu, eintrag(sx))
			gesetzt += 2
			-- Fässer stehen gern zu dritt
			if art == "fass" then
				for k = 1, 2 do
					local dx, dy = if k == 1 then 2.5 else 0, if k == 1 then 0 else 2.5
					if frei(x + dx, y + dy, bw, bh, 0.2) and frei(W - (x + dx) - bw, y + dy, bw, bh, 0.2) then
						table.insert(neu, { x + dx, y + dy, bw, bh, 0, h1, "fass" })
						table.insert(neu, { W - (x + dx) - bw, y + dy, bw, bh, 0, h1, "fass" })
						gesetzt += 2
					end
				end
			end
		end
	end
	-- Kirschgarten: Das erste Häuserpaar wird zu zwei offenen Teehallen – man läuft durch zwei gegenüberliegende Türen hindurch.
	-- Wände und Dach stehen einzeln in den Kartenteilen (wie Häuser mit Fenstern im Kartenplan), das Wegenetz führt die Bots hinein.
	if m.n == "Kirschgarten" then
		for i = #neu, 1, -1 do
			local p = neu[i]
			if p[7] == "haus" and (p[1] == erstesHaus[1] or p[1] == erstesHaus[2]) then
				local x, y, bw, bh, h1 = p[1], p[2], p[3], p[4], p[6]
				local d = Ku.HALLENWAND
				local dach = h1 - 0.9 -- Unterkante des Dachs, mindestens 8,1 über dem Boden
				table.remove(neu, i)
				local lang = bw >= bh
				local arm = ((if lang then bw else bh) - Ku.HALLENTUER) / 2
				for _, s in { 0, 1 } do
					if lang then
						table.insert(neu, { x, y + s * (bh - d), arm, d, 0, dach, "teewand" })
						table.insert(neu, { x + bw - arm, y + s * (bh - d), arm, d, 0, dach, "teewand" })
						table.insert(neu, { x + s * (bw - d), y + d, d, bh - 2 * d, 0, dach, "teewand" })
					else
						table.insert(neu, { x + s * (bw - d), y, d, arm, 0, dach, "teewand" })
						table.insert(neu, { x + s * (bw - d), y + bh - arm, d, arm, 0, dach, "teewand" })
						table.insert(neu, { x + d, y + s * (bh - d), bw - 2 * d, d, 0, dach, "teewand" })
					end
				end
				table.insert(neu, { x, y, bw, bh, dach, h1, "teedach" })
			end
		end
	end
	local res: any = {}
	for k, v in m do res[k] = v end
	res.w, res.h, res.parts = W, H, neu
	res.gross = f
	cache[m] = res
	return res
end

-- ---------------------------------------------------------------------------------------------------------
-- 2. Deckung zum Anfassen: Fässer, Betonsperren, Container (stehen in m.parts, Eintrag 7 = Art)
-- ---------------------------------------------------------------------------------------------------------

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Farben der Containerstapel am Horizont des Hafens
local CONT = { rgb(176, 66, 48), rgb(40, 116, 138), rgb(204, 146, 40), rgb(58, 88, 156), rgb(86, 124, 70), rgb(120, 124, 132) }

local function fest(p: Part): Part
	p.CanCollide = true
	p.CanQuery = true
	p.CanTouch = true
	p.CastShadow = true
	return p
end

-- Fester Körper einer Deckung oder eines Bauwerks (Maße aus dem Kartenplan); das Aussehen kommt aus Weltding
function Ku.form(ord: Instance, p: { any }, W: number, H: number, zufall: () -> number)
	local art = p[7]
	local cx, cz = p[1] + p[3] / 2 - W / 2, p[2] + p[4] / 2 - H / 2
	local hoch = p[6] - p[5]
	local grau = Color3.fromRGB(150, 152, 150)
	if art == "haus" or art == "huette" then
		local L, B = math.max(p[3], p[4]), math.min(p[3], p[4])
		local basis = CFrame.new(cx, 0, cz) * (if p[3] >= p[4] then CFrame.new() else CFrame.Angles(0, PI / 2, 0))
		local koerper = zier(ord, "Wand", Vector3.new(L, hoch, B), Vector3.zero, grau, Enum.Material.Concrete)
		koerper.CFrame = basis * CFrame.new(0, hoch / 2, 0)
		WD.haus(basis, L, B, hoch, art == "huette", fest(koerper), zufall)
	elseif art == "teewand" or art == "teedach" then
		local k = fest(zier(ord, "Wand", Vector3.new(p[3], hoch, p[4]), Vector3.new(cx, (p[5] + p[6]) / 2, cz), grau, Enum.Material.Concrete))
		local basis = CFrame.new(cx, 0, cz) * (if p[3] >= p[4] then CFrame.new() else CFrame.Angles(0, PI / 2, 0))
		local L, B = math.max(p[3], p[4]), math.min(p[3], p[4])
		if art == "teewand" then WD.teewand(basis, L, B, hoch, k) else WD.teedach(basis, L, B, p[5], p[6], k) end
	elseif art == "rund" then
		local d = math.min(p[3], p[4])
		WD.rundturm(cx, cz, d, hoch, fest(saeule(ord, "Wand", hoch, d, Vector3.new(cx, hoch / 2, cz), grau, Enum.Material.Concrete)), zufall)
	elseif art == "fass" then
		WD.deckung(art, cx, cz, p[3], hoch, p[4], fest(saeule(ord, "Kiste", hoch, p[3], Vector3.new(cx, hoch / 2, cz), grau, Enum.Material.Metal)), zufall)
	else
		WD.deckung(art, cx, cz, p[3], hoch, p[4], fest(zier(ord, "Kiste", Vector3.new(p[3], hoch, p[4]), Vector3.new(cx, hoch / 2, cz), grau, Enum.Material.Concrete)), zufall)
	end
end

-- Zufall je Bauteil: gleiche Karte und gleiches Teil = gleiches Aussehen
function Ku.zufallFuer(name: string, nr: number): () -> number
	local z = folge(saatVon(name) * 131 + nr * 7919)
	for _ = 1, 3 do z() end
	return z
end

-- ---------------------------------------------------------------------------------------------------------
-- 3. Zierde: Gelände, Bodenzeichen, Rohre und Lampen an den Mauern, Landschaft hinter der Mauer
-- ---------------------------------------------------------------------------------------------------------

local GELAENDE: { [string]: Enum.Material } = {
	hall = Enum.Material.Asphalt, neon = Enum.Material.Asphalt, moon = Enum.Material.Slate, port = Enum.Material.Concrete, zmb = Enum.Material.Asphalt,
	roof = Enum.Material.Concrete, temple = Enum.Material.Grass, sakura = Enum.Material.Grass, desert = Enum.Material.Sand, ice = Enum.Material.Snow,
	lava = Enum.Material.Basalt, cave = Enum.Material.Rock,
}

local function dunkler(c: Color3, t: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), t)
end

-- Boden außerhalb der Mauer: weite Fläche in der Bodenfarbe der Welt (niemand kann sie betreten)
local function gelaende(deko: Instance, welt: string, th: any)
	local g = zier(deko, "Gelaende", Vector3.new(2000, 4, 2000), Vector3.new(0, -2.8, 0), Bau.farbe(th.ground), GELAENDE[welt] or Enum.Material.Concrete)
	if welt == "port" then -- der Hafen liegt am Meer
		g.Color, g.Material, g.Reflectance = rgb(46, 98, 124), Enum.Material.SmoothPlastic, 0.2
	end
end

-- Schmuck an den Innenseiten der Außenmauern (ragt höchstens 0,95 Studs ins Feld). Fahnen tragen links Rot und rechts Blau.
local function wandzeug(W: number, H: number, zufall: () -> number)
	local waende = { { 0, -H / 2, W, 0 }, { 0, H / 2, W, PI }, { -W / 2, 0, H, PI / 2 }, { W / 2, 0, H, -PI / 2 } } -- Mitte x, Mitte z, Länge, Blickrichtung ins Feld
	for _, w in waende do
		local basis = CFrame.new(w[1], 0, w[2]) * CFrame.Angles(0, w[4], 0)
		local laenge = w[3] - 8
		local anz = math.max(3, math.floor(laenge / 27))
		local mb = laenge / anz
		for i = 1, anz do
			local b = basis * CFrame.new(-laenge / 2 + (i - 0.5) * mb, 0, 0)
			local x = b.Position.X
			WD.mauerfeld(b, mb, i, if x < -W * 0.2 then WD.TEAM[1] elseif x > W * 0.2 then WD.TEAM[2] else nil, zufall)
		end
	end
end

-- Landschaft hinter der Mauer (nur Zierde). Alles liegt außerhalb des Spielfelds, die Farben gehen zum Nebelton hin.
local function haufen(deko: Instance, name: string, x: number, z: number, breite: number, tiefe: number, hoehe: number, farbe: Color3, mat: Enum.Material): Part
	return zier(deko, name, Vector3.new(breite, hoehe, tiefe), Vector3.new(x, hoehe / 2 - 0.6, z), farbe, mat)
end

-- Bergrücken: ein um 45° gedrehter Balken ragt als Dreieck aus dem Boden (Spitze = 0,707 × Seite, Fuß ±Höhe neben dem Grat).
-- Der Rücken liegt parallel zur nächsten Mauer (Abweichung höchstens ±0,25) und rückt so weit nach außen, dass sein Fuß
-- mit 6 Studs Abstand außerhalb des Spielfelds bleibt. Gibt den Berg, die Drehung und die Lage zurück.
local feldB, feldT = 0, 0 -- Maße des Spielfelds der Karte, die gerade geschmückt wird
local function berg(deko: Instance, x: number, z: number, hoehe: number, laenge: number, gierung: number, farbe: Color3, mat: Enum.Material, kappe: Color3?): (Part, number, number, number)
	local seite = hoehe / 0.7071
	local abw = (gierung / PI - 0.5) * 0.5
	local gier = abw
	local weg = hoehe + 6 + laenge / 2 * math.abs(math.sin(abw))
	if math.abs(x) - feldB / 2 > math.abs(z) - feldT / 2 then
		x = (if x < 0 then -1 else 1) * math.max(math.abs(x), feldB / 2 + weg)
		gier += PI / 2
	else
		z = (if z < 0 then -1 else 1) * math.max(math.abs(z), feldT / 2 + weg)
	end
	local b = zier(deko, "Berg", Vector3.new(laenge, seite, seite), Vector3.new(x, -0.6, z), farbe, mat)
	b.CFrame = CFrame.new(x, -0.6, z) * CFrame.Angles(0, gier, 0) * CFrame.Angles(PI / 4, 0, 0) -- erst drehen, dann um die Längsachse (X) rollen
	if kappe then
		local sk = seite * 0.42
		local k = zier(deko, "Bergkappe", Vector3.new(laenge * 0.98, sk * 1.02, sk * 1.02), Vector3.new(x, 0, z), kappe, Enum.Material.Snow)
		k.CFrame = CFrame.new(x, -0.6 + 0.7071 * (seite - sk), z) * CFrame.Angles(0, gier, 0) * CFrame.Angles(PI / 4, 0, 0)
	end
	return b, gier, x, z
end

-- Fensterbänder an zwei Seiten eines Turms (Leuchtstreifen, zufällig gestückelt)
local function fenster(deko: Instance, x: number, z: number, b: number, t: number, hoehe: number, farbe: Color3, zufall: () -> number, dichte: number)
	local etagen = math.floor((hoehe - 6) / 7)
	for e = 1, etagen, 2 do -- jede zweite Etage: halb so viele Leuchtteile in der Ferne
		local y = 4 + e * 7
		for _, seite in { 1, 2 } do
			if zufall() < dichte then
				local len = (if seite == 1 then b else t) * (0.4 + zufall() * 0.5)
				local off = (zufall() - 0.5) * ((if seite == 1 then b else t) - len)
				if seite == 1 then
					zier(deko, "Fenster", Vector3.new(len, 1.6, 0.2), Vector3.new(x + off, y, z + t / 2 + 0.05), farbe, Enum.Material.Neon)
				else
					zier(deko, "Fenster", Vector3.new(0.2, 1.6, len), Vector3.new(x + b / 2 + 0.05, y, z + off), farbe, Enum.Material.Neon)
				end
			end
		end
	end
end

local function baum(deko: Instance, x: number, z: number, groesse: number, stamm: Color3, laub: Color3, rund: boolean)
	local h = groesse
	saeule(deko, "Stamm", h, groesse * 0.16, Vector3.new(x, h / 2 - 0.6, z), stamm, Enum.Material.Wood)
	if rund then
		kugel(deko, "Krone", groesse * 0.9, Vector3.new(x, h + groesse * 0.2, z), laub, Enum.Material.Grass)
		kugel(deko, "Krone", groesse * 0.65, Vector3.new(x + groesse * 0.35, h + groesse * 0.05, z + groesse * 0.1), laub:Lerp(Color3.new(1, 1, 1), 0.1), Enum.Material.Grass)
		kugel(deko, "Krone", groesse * 0.6, Vector3.new(x - groesse * 0.3, h + groesse * 0.1, z - groesse * 0.15), laub:Lerp(Color3.new(0, 0, 0), 0.1), Enum.Material.Grass)
	else
		for i = 1, 3 do
			kugel(deko, "Tannenast", groesse * (1.0 - i * 0.22), Vector3.new(x, h * (0.45 + i * 0.22), z), laub, Enum.Material.Grass)
		end
	end
end

local function hintergrund(deko: Instance, welt: string, W: number, H: number, th: any, akz: Color3, zufall: () -> number)
	local nebel = Bau.farbe(th.fog)
	local wand = Bau.farbe(th.wc[1])
	local boden = Bau.farbe(th.ground)
	-- Schräg über den Ecken des Ovals läge manches noch im Spielfeld: nach außen schieben, bis r Studs hinter der Mauer Platz sind
	local function aussen(x: number, z: number, r: number): (number, number)
		if math.abs(x) >= W / 2 + r or math.abs(z) >= H / 2 + r then return x, z end
		if W / 2 + r - math.abs(x) < H / 2 + r - math.abs(z) then return (if x < 0 then -1 else 1) * (W / 2 + r), z end
		return x, (if z < 0 then -1 else 1) * (H / 2 + r)
	end
	local function ring(i: number, n: number, dmin: number, dmax: number): (number, number)
		local a = (i + zufall() * 0.8) / n * PI * 2
		local d = dmin + zufall() * (dmax - dmin)
		return aussen(math.cos(a) * (W / 2 + d), math.sin(a) * (H / 2 + d), 24)
	end
	local function dunst(c: Color3, fern: boolean): Color3
		return c:Lerp(nebel, if fern then 0.55 else 0.22)
	end
	local reihen: { { any } } = { { 20, 34, 80, false, 1 }, { 18, 130, 260, true, 2.1 } } -- Anzahl, Abstand von, bis, fern, Größenfaktor
	for _, r in reihen do
		local n: number, dmin: number, dmax: number, fern: boolean, sk: number = r[1], r[2], r[3], r[4], r[5]
		for i = 1, n do
			local x, z = ring(i, n, dmin, dmax)
			if welt == "neon" or welt == "roof" or welt == "hall" then
				local b = (12 + zufall() * 16) * sk
				local t = (12 + zufall() * 16) * sk
				local hoch = (if welt == "hall" then 20 + zufall() * 30 else 45 + zufall() * 90) * (if fern then 1.4 else 1)
				local farbe = dunst(if welt == "roof" then rgb(214, 200, 184):Lerp(rgb(188, 128, 104), zufall()) elseif welt == "hall" then rgb(104, 100, 112):Lerp(rgb(140, 98, 80), zufall()) else wand:Lerp(rgb(20, 18, 40), 0.4 + zufall() * 0.3), fern)
				local turm = haufen(deko, "Gebaeude", x, z, b, t, hoch, farbe, if welt == "roof" then Enum.Material.Concrete else Enum.Material.Metal)
				turm.CastShadow = false
				zier(deko, "Dach", Vector3.new(b + 1, 1, t + 1), Vector3.new(x, hoch - 0.1, z), dunkler(farbe, 0.3), Enum.Material.Concrete)
				if welt == "roof" then
					-- Stadt am Tag: helle Häuser mit Glasbändern und Dachgärten statt Leuchtfenstern
					for e = 1, if fern then 2 else 3 do
						zier(deko, "Fensterband", Vector3.new(b + 0.3, 3, t + 0.3), Vector3.new(x, hoch * e / 4, z), dunst(rgb(120, 176, 208), fern), Enum.Material.SmoothPlastic)
					end
					if not fern then zier(deko, "Dachgarten", Vector3.new(b * 0.7, 2, t * 0.7), Vector3.new(x, hoch + 1.2, z), dunst(rgb(96, 158, 84), fern), Enum.Material.Grass) end
				elseif welt ~= "hall" then
					local lichtf = if welt == "neon" then (if zufall() < 0.5 then rgb(255, 61, 242) else rgb(61, 252, 255)) else rgb(255, 214, 150)
					fenster(deko, x, z, b, t, hoch, lichtf, zufall, if fern then 0.35 else 0.6)
					if welt == "neon" and zufall() < 0.5 then
						local kante = zier(deko, "Neonkante", Vector3.new(0.4, hoch, 0.4), Vector3.new(x + b / 2, hoch / 2, z + t / 2), lichtf, Enum.Material.Neon)
						Ku.hof(deko, kante, 0.8, 0.8)
					end
				else
					fenster(deko, x, z, b, t, hoch, rgb(255, 196, 110), zufall, 0.28)
				end
				if zufall() < 0.45 and welt ~= "roof" then
					local mast = zier(deko, "Mast", Vector3.new(0.5, 9 * sk, 0.5), Vector3.new(x, hoch + 4.5 * sk, z), dunkler(farbe, 0.4), Enum.Material.Metal)
					local lampe = kugel(deko, "Warnlicht", 1.4, Vector3.new(x, hoch + 9 * sk, z), rgb(255, 40, 40), Enum.Material.Neon)
					Ku.hof(deko, lampe, 1.6, 0.78)
					Ku.hof(deko, lampe, 4, 0.93)
					mast.CastShadow = false
				end
				if welt == "hall" and zufall() < 0.4 then
					local sx, sz = x + b, z
					local hohe = 40 + zufall() * 30
					saeule(deko, "Schornstein", hohe, 5 * sk, Vector3.new(sx, hohe / 2 - 0.6, sz), dunst(rgb(110, 90, 84), fern), Enum.Material.Brick)
					saeule(deko, "Schornsteinring", 1.2, 5.6 * sk, Vector3.new(sx, hohe - 1.5, sz), dunst(rgb(190, 60, 50), fern), Enum.Material.Metal)
				end
			elseif welt == "moon" then
				berg(deko, x, z, (14 + zufall() * 28) * sk, (40 + zufall() * 90) * sk, zufall() * PI, dunst(rgb(110, 114, 124):Lerp(boden, 0.3), fern), Enum.Material.Slate, nil)
				if not fern and zufall() < 0.3 then
					kugel(deko, "Kuppel", 18, Vector3.new(x, 0, z), dunst(rgb(210, 216, 226), fern), Enum.Material.Metal)
					local an = zier(deko, "Antenne", Vector3.new(0.4, 22, 0.4), Vector3.new(x + 6, 11, z), rgb(200, 206, 216), Enum.Material.Metal)
					an.CastShadow = false
					local lampe = kugel(deko, "Warnlicht", 1.2, Vector3.new(x + 6, 22.5, z), rgb(255, 60, 60), Enum.Material.Neon)
					Ku.hof(deko, lampe, 1.4, 0.8)
				end
			elseif welt == "port" then
				if fern or zufall() < 0.3 then
					-- Frachtschiff: Rumpf, Wasserlinie, Brücke, Schornstein, zwei Lagen Container
					local s, quer = sk * 0.8, math.abs(x) > math.abs(z)
					local function schiff(name: string, l: number, h: number, t: number, u: number, y: number, f: Color3)
						zier(deko, name, if quer then Vector3.new(t * s, h * s, l * s) else Vector3.new(l * s, h * s, t * s),
							Vector3.new(x + (if quer then 0 else u * s), y * s - 0.6, z + (if quer then u * s else 0)), dunst(f, fern), Enum.Material.Metal)
					end
					schiff("Schiffsrumpf", 46, 7, 12, 0, 4, if zufall() < 0.5 then rgb(150, 52, 44) else rgb(44, 70, 110))
					schiff("Wasserlinie", 46.4, 1.4, 12.4, 0, 0.8, rgb(226, 222, 210))
					schiff("Schiffsbruecke", 7, 9, 10, -17, 12, rgb(238, 236, 226))
					schiff("Schiffsschlot", 3, 5, 3, -19, 18.5, rgb(214, 90, 48))
					for k = 0, 2 do schiff("Container", 9, 4 + (k % 2) * 4, 10, -6 + k * 10, 9.5 + (k % 2) * 2, CONT[1 + math.floor(zufall() * #CONT)]) end
				elseif zufall() < 0.5 then
					local reihe = 1 + math.floor(zufall() * 3)
					local stapel = 1 + math.floor(zufall() * 4)
					for a = 0, reihe do
						for h = 0, stapel - 1 do
							local c = haufen(deko, "Container", x + a * 13, z, 12, 4.8, 4.8, dunst(CONT[1 + math.floor(zufall() * #CONT)], fern), Enum.Material.CorrodedMetal)
							c.Position = Vector3.new(x + a * 13, 2.4 + h * 4.8 - 0.6, z)
						end
					end
				else
					local hohe = 32 + zufall() * 14
					for _, sx in { -9, 9 } do
						for _, sz in { -5, 5 } do
							zier(deko, "Kranbein", Vector3.new(1.4, hohe, 1.4), Vector3.new(x + sx, hohe / 2 - 0.6, z + sz), dunst(rgb(214, 130, 40), fern), Enum.Material.Metal)
						end
					end
					zier(deko, "Kranbalken", Vector3.new(34, 2.4, 3), Vector3.new(x, hohe, z), dunst(rgb(214, 130, 40), fern), Enum.Material.Metal)
					zier(deko, "Kranlicht", Vector3.new(1, 1, 1), Vector3.new(x + 15, hohe + 2, z), rgb(255, 60, 40), Enum.Material.Neon)
				end
			elseif welt == "desert" then
				-- Dünen, Tafelberge, Palmen und Kakteen
				if zufall() < 0.55 then
					berg(deko, x, z, (8 + zufall() * 14) * sk, (70 + zufall() * 100) * sk, zufall() * PI, dunst(rgb(226, 178, 114), fern), Enum.Material.Sand, nil)
				else
					local b, hh = (24 + zufall() * 26) * sk, (14 + zufall() * 16) * sk
					haufen(deko, "Tafelberg", x, z, b, b * 0.8, hh, dunst(rgb(190, 104, 66), fern), Enum.Material.Sandstone)
					haufen(deko, "Tafelberg", x, z, b * 0.94, b * 0.76, hh * 0.5, dunst(rgb(214, 136, 84), fern), Enum.Material.Sandstone)
					haufen(deko, "Tafelberg", x, z, b * 1.2, b, hh * 0.24, dunst(rgb(222, 160, 100), fern), Enum.Material.Sand)
				end
				if not fern then
					local px, pz = aussen(x + 12, z + 6, 10)
					if zufall() < 0.6 then
						local h = 14 + zufall() * 6
						saeule(deko, "Palmstamm", h, 1.1, Vector3.new(px, h / 2 - 0.6, pz), rgb(140, 100, 62), Enum.Material.Wood)
						for k = 0, 4 do
							local wedel = zier(deko, "Palmwedel", Vector3.new(7, 0.3, 1.6), Vector3.new(px, h, pz), rgb(92, 146, 70), Enum.Material.Grass)
							wedel.CFrame = CFrame.new(px, h - 0.8, pz) * CFrame.Angles(0, k * PI * 0.4, 0) * CFrame.Angles(0, 0, -0.35) * CFrame.new(3.2, 0.6, 0)
						end
					else
						saeule(deko, "Kaktus", 10, 1.8, Vector3.new(px, 4.4, pz), rgb(86, 138, 76), Enum.Material.Grass)
						for _, s in { -1, 1 } do
							zier(deko, "Kaktusarm", Vector3.new(2.4, 1.2, 1.2), Vector3.new(px + s * 1.8, 4 + s, pz), rgb(86, 138, 76), Enum.Material.Grass)
							saeule(deko, "Kaktusarm", 3.4, 1.2, Vector3.new(px + s * 2.8, 5.4 + s, pz), rgb(86, 138, 76), Enum.Material.Grass)
						end
					end
				end
			elseif welt == "temple" then
				local sand = rgb(180, 168, 128)
				if zufall() < 0.4 then
					local stufen = 3 + math.floor(zufall() * 3)
					local b = (26 + zufall() * 30) * sk
					for s = 0, stufen - 1 do
						local f = 1 - s / stufen * 0.8
						local hh = (6 + zufall() * 3) * sk
						local p = haufen(deko, "Stufe", x, z, b * f, b * f * 0.9, hh, dunst(sand:Lerp(wand, 0.2 + s * 0.05), fern), Enum.Material.Sandstone)
						p.Position = Vector3.new(x, hh / 2 - 0.6 + s * hh * 0.85, z)
					end
				else
					berg(deko, x, z, (8 + zufall() * 16) * sk, (60 + zufall() * 100) * sk, zufall() * PI, dunst(rgb(96, 132, 72), fern), Enum.Material.Grass, nil)
				end
				if not fern then
					local bx, bz = aussen(x + 12, z + 6, 12)
					baum(deko, bx, bz, 7 + zufall() * 4, rgb(96, 70, 44), rgb(70, 120, 52), true)
				end
			elseif welt == "ice" then
				berg(deko, x, z, (18 + zufall() * 40) * sk, (50 + zufall() * 90) * sk, zufall() * PI, dunst(rgb(150, 190, 220), fern), Enum.Material.Ice, rgb(242, 248, 252))
				if not fern and zufall() < 0.5 then
					local bx, bz = aussen(x + 10, z - 8, 10)
					baum(deko, bx, bz, 8 + zufall() * 5, rgb(80, 60, 44), rgb(46, 90, 70), false)
				end
			elseif welt == "lava" then
				local f = dunst(rgb(46, 34, 30), fern)
				local hoehe, laenge, gier0 = (20 + zufall() * 44) * sk, (50 + zufall() * 100) * sk, zufall() * PI
				local b, gier, bx, bz = berg(deko, x, z, hoehe, laenge, gier0, f, Enum.Material.Basalt, nil)
				local glut = zier(deko, "Lavastrom", Vector3.new(b.Size.X * 0.4, 1, 1), Vector3.new(x, 0, z), rgb(255, 96, 28), Enum.Material.Neon)
				glut.CFrame = CFrame.new(bx, -0.6 + hoehe, bz) * CFrame.Angles(0, gier, 0) -- auf der Gratlinie
				glut.Size = Vector3.new(b.Size.X * 0.7, 1.6, 1.6)
				Ku.hof(deko, glut, 0.7, 0.8)
			elseif welt == "sakura" then
				if fern and zufall() < 0.6 then
					berg(deko, x, z, (20 + zufall() * 24) * sk, (80 + zufall() * 80) * sk, zufall() * PI, dunst(rgb(98, 122, 156), fern), Enum.Material.Rock, rgb(250, 250, 252))
				else
					-- Kirschbäume gleich hinter der Mauer: die Kronen schauen darüber
					local rosa = Color3.fromRGB(250, 164, 198):Lerp(rgb(255, 214, 228), zufall())
					local f = if fern then 1 else 0.78 + zufall() * 0.1
					local bx, bz = aussen(x * f, z * f, 16)
					baum(deko, bx, bz, (17 + zufall() * 9) * (if fern then 1.5 else 1), rgb(92, 60, 44), rosa:Lerp(nebel, if fern then 0.3 else 0), true)
				end
			elseif welt == "cave" then
				local k = zier(deko, "Kristall", Vector3.new(3 + zufall() * 3, (14 + zufall() * 26) * sk, 3 + zufall() * 3), Vector3.new(x, 0, z), if zufall() < 0.5 then rgb(160, 90, 255) else rgb(60, 240, 255), Enum.Material.Neon)
				k.CFrame = CFrame.new(x, (k.Size.Y) / 2 - 1, z) * CFrame.Angles((zufall() - 0.5) * 0.4, zufall() * PI, (zufall() - 0.5) * 0.4)
				Ku.hof(deko, k, 1.5, 0.82)
				berg(deko, x * 1.15, z * 1.15, (24 + zufall() * 30) * sk, (60 + zufall() * 80) * sk, zufall() * PI, dunst(rgb(52, 40, 70), fern), Enum.Material.Rock, nil)
			else -- zmb und was sonst kommt: zerfallene Häuser und kahle Bäume
				local b = (10 + zufall() * 12) * sk
				local hoch = 10 + zufall() * 16
				haufen(deko, "Ruine", x, z, b, b * 0.8, hoch, dunst(wand:Lerp(boden, 0.5), fern), Enum.Material.Concrete)
				baum(deko, x + b, z, 8 + zufall() * 4, rgb(58, 46, 40), rgb(70, 92, 60), false)
			end
		end
	end
	-- Mond oder Erde am Himmel
	if welt == "moon" then
		local erde = kugel(deko, "Erde", 120, Vector3.new(-W * 0.3, 210, -H / 2 - 260), rgb(70, 140, 236), Enum.Material.SmoothPlastic)
		kugel(deko, "Wolken", 124, erde.Position, rgb(240, 244, 252), Enum.Material.SmoothPlastic).Transparency = 0.7
		for k, v in { Vector3.new(24, 26, 44), Vector3.new(-26, -8, 44), Vector3.new(14, -30, 40) } do -- Erdteile
			kugel(deko, "Erdteil", 34 + k * 6, erde.Position + v, rgb(96, 176, 104), Enum.Material.SmoothPlastic)
		end
	elseif welt == "lava" or welt == "neon" or welt == "cave" then
		local mond = kugel(deko, "Mond", 46, Vector3.new(W * 0.3, 170, H / 2 + 330), if welt == "lava" then rgb(255, 160, 90) else rgb(236, 240, 255), Enum.Material.SmoothPlastic)
		mond.Reflectance = 0
	end
end

-- Alles Zierende einer Karte (nach dem Bau der Wände aufrufen)
function Ku.zierde(deko: Instance, ord: Instance, m: any, th: any, welt: string, akz: Color3, boden: Color3)
	local W, H = m.w, m.h
	feldB, feldT = W, H
	local zufall = folge(saatVon(m.n) + 17)
	local function platz(x: number, z: number, r: number): boolean
		local px, pz = x + W / 2, z + H / 2
		for _, p in m.parts do
			if px > p[1] - r and px < p[1] + p[3] + r and pz > p[2] - r and pz < p[2] + p[4] + r then return false end
		end
		return true
	end
	gelaende(deko, welt, th)
	WD.boden(W, H, boden, zufall, platz, m.parts)
	wandzeug(W, H, zufall)
	WD.wahrzeichen(W, H, m.n, not m.rk)
	hintergrund(deko, welt, W, H, th, akz, zufall)
end

return Ku
