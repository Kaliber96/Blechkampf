-- Kulisse (seit R-1.0): größere Karten, mehr Deckung, Bodenzeichen, Rohre und Lampen an den Mauern und eine Landschaft hinter der Mauer.
-- Alles Neue, das man anfassen kann (Deckung), steht als Eintrag in den Kartenteilen (m.parts), damit Bots, Startpunkte und Wegenetz es kennen.
-- Alles andere ist Zierde. Was davon in den Raum ragt (Laternen, Bänke, Rohre), bekommt am Ende von Huelle.luau unsichtbare feste Körper.
-- Wie Deckungen, Häuser, Wände und Boden je Welt aussehen, steht in Weltding.luau, die Landschaft hinter der Mauer in Horizont.luau.
local RS = game:GetService("ReplicatedStorage")
local Takt = require(RS.Shared.Takt)
local Bau = require(RS.Shared.Bau)
local WD = require(script.Parent.Weltding)
local Ho = require(script.Parent.Horizont)
local Ra = require(script.Parent.Raum)
local IN = require(script.Parent.Innen)

local Ku = {}

local PI = math.pi

-- Faktor, um den die Karten größer werden (Maße aus Blechduell × Faktor)
Ku.FAKTOR_NORMAL = 1.8
Ku.FAKTOR_GROSS = 1.28
Ku.DATEN_GROSS = 1.25 -- so viel größer sind die Teile der großen Karten als ihr Feld in Daten.luau (siehe vergroessern)

-- Begehbare Hallen (Teehallen im Kirschgarten, seit R-2.7 auf jeder Karte ein Häuserpaar, auf großen Karten zwei):
-- Wandstärke, Türbreite (ein Läufer braucht 3,2 Studs plus ein Feld des Wegenetzes), Türhöhe und die Schießfenster in den kurzen Seiten
Ku.HALLENWAND = 1
Ku.HALLENTUER = 6
Ku.HALLENSTURZ = 6.4
Ku.FENSTER = { 3.1, 5.9 }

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
	Takt.punkt()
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
	local teile: { { number } } = m.parts
	local n = #teile
	-- Die großen Karten sind im Browser-Spiel um 1,25 vergrößert. In den Daten galt das nur für die Teile, nicht für das Feld: Rechts und unten
	-- ragten 20 bis 35 Teile je Karte hinaus und wurden an den Rand geschoben, ineinander. Ist das Feld zu klein, gilt es hier mit 1,25.
	local mw, mh = m.w :: number, m.h :: number
	if m.big then
		local weit = 0
		for _, p in teile do weit = math.max(weit, p[1] + p[3]) end
		if weit > mw + 1 then mw, mh = mw * Ku.DATEN_GROSS, mh * Ku.DATEN_GROSS end
	end
	local W, H = mw * f, mh * f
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
		schub[r] = { ort(b[1], b[3], mw, W), ort(b[2], b[4], mh, H) }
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
	local offen: { [number]: number } = {} -- linke Kanten der Häuser, die zu offenen Hallen werden → Nummer des Paars
	local paare = 0
	local function merken()
		paare += 1
		if paare > (if m.big then 2 else 1) then return end
		offen[neu[#neu - 1][1]], offen[neu[#neu][1]] = paare, paare
	end
	local zahlGross = math.clamp(math.floor(flaeche / 14000), 1, 4)
	local zahlKlein = math.clamp(math.floor(flaeche / 8500), 2, 7)
	local zahlRund = math.clamp(math.floor(flaeche / 12000), 1, 5)
	local zahlWinkel = math.clamp(math.floor(flaeche / 6500), 2, 8)
	local suchen = if m.big then 260 else 30 -- große Karten sind gleichmäßig bebaut: dort braucht ein Haus mehr Versuche, bis es eine Lücke findet
	for _ = 1, zahlGross do
		local lang = zufall() < 0.5
		local a1, b1 = 15 + zufall() * 5, 10 + zufall() * 3
		if bauPaar("haus", if lang then a1 else b1, if lang then b1 else a1, 9 + zufall() * 2.5, suchen, if m.big then 6 else 8) then merken() end
	end
	-- Fand gar kein großes Haus Platz (Wüstenfort: Mauern im Weg), eines mit mehr Geduld und etwas weniger Abstand suchen
	if #neu == n and (bauPaar("haus", 13, 10, 10, 400, 6) or bauPaar("haus", 10, 12, 10, 400, 5)) then merken() end
	for _ = 1, zahlKlein do
		local lang = zufall() < 0.5
		local a1, b1 = 7.5 + zufall() * 2.5, 6 + zufall() * 1.5
		bauPaar("huette", if lang then a1 else b1, if lang then b1 else a1, 5.4 + zufall() * 0.8, suchen, 6)
	end
	for _ = 1, zahlRund do
		local d = 4.6 + zufall() * 1.6
		bauPaar("rund", d, d, 11 + zufall() * 4, suchen, 6)
	end
	-- Winkelmauern: zwei Teile bilden ein L (Höhe 5,5 – man muss herumlaufen)
	for _ = 1, zahlWinkel do
		local arm = 7 + zufall() * 4
		local dick = 1.5
		for _ = 1, if m.big then 120 else 24 do
			local x = 12 + zufall() * (W / 2 - 26 - arm)
			local y = 12 + zufall() * (H - 24 - arm)
			local sx = W - x - arm
			local flip = zufall() < 0.5
			-- L: waagerechter Arm unten oder oben, senkrechter Arm links
			local oy = if flip then y + arm - dick else y
			if frei(x, y, arm, arm, 5) and frei(sx, y, arm, arm, 5) then
				table.insert(neu, { x, oy, arm, dick, 0, 5.5 })
				-- Der senkrechte Arm endet am waagerechten: Lägen beide im Eckstück, flackerten dort zwei Farben gegeneinander
				local vy = if flip then y else y + dick
				table.insert(neu, { x, vy, dick, arm - dick, 0, 5.5 })
				table.insert(neu, { sx, oy, arm, dick, 0, 5.5 })
				table.insert(neu, { sx + arm - dick, vy, dick, arm - dick, 0, 5.5 })
				break
			end
		end
	end
	local wunsch = math.floor((W * H - mw * mh) / (if m.big then 420 else 650)) -- große Karten: gleich viel Deckung je Fläche wie vorher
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
	-- Offene Hallen: Man läuft durch zwei gegenüberliegende Türen hindurch und schießt aus den Fenstern der kurzen Seiten (im Kirschgarten: Teehallen ohne Fenster).
	-- Wände, Türstürze und Dach stehen einzeln in den Kartenteilen (wie Häuser mit Fenstern im Kartenplan), das Wegenetz führt die Bots hinein.
	-- Eintrag 8 = Teil der Wand, 9 = Richtung nach innen (1 oder -1), 10 = Nummer des Paars (gleiche Nummer = gleiche Farbe)
	local tee = m.n == "Kirschgarten"
	local wand, deckel = if tee then "teewand" else "hallenwand", if tee then "teedach" else "hallendach"
	for i = #neu, 1, -1 do
		local p = neu[i]
		local nr = offen[p[1]]
		if p[7] == "haus" and nr then
			local x, y, bw, bh, h1 = p[1], p[2], p[3], p[4], p[6]
			local d = Ku.HALLENWAND
			local dach = h1 - 0.9 -- Unterkante des Dachs, mindestens 8,1 über dem Boden
			table.remove(neu, i)
			local lang = bw >= bh
			local arm = ((if lang then bw else bh) - Ku.HALLENTUER) / 2
			local function teil(px: number, py: number, w: number, h: number, u: number, o: number, was: string, innen: number)
				table.insert(neu, { px, py, w, h, u, o, wand, was, innen, nr })
			end
			for _, s in { 0, 1 } do
				local innen = if s == 0 then 1 else -1
				if lang then
					teil(x, y + s * (bh - d), arm, d, 0, dach, "arm", innen)
					teil(x + bw - arm, y + s * (bh - d), arm, d, 0, dach, "arm", innen)
				else
					teil(x + s * (bw - d), y, d, arm, 0, dach, "arm", innen)
					teil(x + s * (bw - d), y + bh - arm, d, arm, 0, dach, "arm", innen)
				end
				local kx, ky = if lang then x + s * (bw - d) else x + d, if lang then y + d else y + s * (bh - d)
				local kw, kh = if lang then d else bw - 2 * d, if lang then bh - 2 * d else d
				if tee then
					teil(kx, ky, kw, kh, 0, dach, "arm", innen)
				else
					teil(kx, ky, kw, kh, 0, Ku.FENSTER[1], "unten", innen)
					teil(kx, ky, kw, kh, Ku.FENSTER[2], dach, "oben", innen)
					if lang then teil(x + arm, y + s * (bh - d), Ku.HALLENTUER, d, Ku.HALLENSTURZ, dach, "sturz", innen)
					else teil(x + s * (bw - d), y + arm, d, Ku.HALLENTUER, Ku.HALLENSTURZ, dach, "sturz", innen) end
				end
			end
			table.insert(neu, { x, y, bw, bh, dach, h1, deckel, "dach", 0, nr })
		end
	end
	local res: any = {}
	for k, v in m do res[k] = v end
	res.w, res.h, res.parts = W, H, neu
	res.gross = f
	IN.einplanen(res, n) -- begehbare Häuser (Innen.luau); n = Teile aus dem Kartenplan selbst
	cache[m] = res
	return res
end

-- ---------------------------------------------------------------------------------------------------------
-- 2. Deckung zum Anfassen: Fässer, Betonsperren, Container (stehen in m.parts, Eintrag 7 = Art)
-- ---------------------------------------------------------------------------------------------------------

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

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
	if art == IN.ART then return end -- baut Innen.luau
	local cx, cz = p[1] + p[3] / 2 - W / 2, p[2] + p[4] / 2 - H / 2
	local hoch = p[6] - p[5]
	local grau = Color3.fromRGB(150, 152, 150)
	if art == "haus" or art == "huette" then
		local L, B = math.max(p[3], p[4]), math.min(p[3], p[4])
		local basis = CFrame.new(cx, 0, cz) * (if p[3] >= p[4] then CFrame.new() else CFrame.Angles(0, PI / 2, 0))
		local koerper = zier(ord, "Wand", Vector3.new(L, hoch, B), Vector3.zero, grau, Enum.Material.Concrete)
		koerper.CFrame = basis * CFrame.new(0, hoch / 2, 0)
		WD.haus(basis, L, B, hoch, art == "huette", fest(koerper), zufall, Ra.frage(p))
		Ra.koerper(p, koerper)
	elseif art == "teewand" or art == "teedach" then
		local k = fest(zier(ord, "Wand", Vector3.new(p[3], hoch, p[4]), Vector3.new(cx, (p[5] + p[6]) / 2, cz), grau, Enum.Material.Concrete))
		local basis = CFrame.new(cx, 0, cz) * (if p[3] >= p[4] then CFrame.new() else CFrame.Angles(0, PI / 2, 0))
		local L, B = math.max(p[3], p[4]), math.min(p[3], p[4])
		if art == "teewand" then WD.teewand(basis, L, B, hoch, k) else WD.teedach(basis, L, B, p[5], p[6], k) end
	elseif art == "hallenwand" or art == "hallendach" then
		local k = fest(zier(ord, "Wand", Vector3.new(p[3], hoch, p[4]), Vector3.new(cx, (p[5] + p[6]) / 2, cz), grau, Enum.Material.Concrete))
		local quer = p[3] < p[4]
		local basis = CFrame.new(cx, 0, cz) * (if quer then CFrame.Angles(0, PI / 2, 0) else CFrame.new())
		local L, B = math.max(p[3], p[4]), math.min(p[3], p[4])
		if art == "hallenwand" then WD.hallenwand(basis, L, B, p[5], p[6], k, p[8], p[10], Ku.FENSTER[1]) else WD.hallendach(basis, L, B, p[5], p[6], k, p[10]) end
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
-- 3. Zierde: Gelände, Bodenzeichen, Schmuck an den Mauern, Horizont
-- ---------------------------------------------------------------------------------------------------------

local GELAENDE: { [string]: Enum.Material } = {
	hall = Enum.Material.Asphalt, neon = Enum.Material.Asphalt, moon = Enum.Material.Slate, port = Enum.Material.Concrete, zmb = Enum.Material.Asphalt,
	roof = Enum.Material.Concrete, temple = Enum.Material.Grass, sakura = Enum.Material.Grass, desert = Enum.Material.Sand, ice = Enum.Material.Snow,
	lava = Enum.Material.Basalt, cave = Enum.Material.Rock,
}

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
	for k, w in waende do
		local basis = CFrame.new(w[1], 0, w[2]) * CFrame.Angles(0, w[4], 0)
		local laenge = w[3] - 8
		local anz = math.max(3, math.floor(laenge / 27))
		local mb = laenge / anz
		for i = 1, anz do
			local b = basis * CFrame.new(-laenge / 2 + (i - 0.5) * mb, 0, 0)
			local x = b.Position.X
			local team = if x < -W * 0.2 then WD.TEAM[1] elseif x > W * 0.2 then WD.TEAM[2] else nil
			local raum = Ra.mauerfeld(k, i) -- hier liegt ein Raum hinter Fenstern: Der Schmuck teilt sich auf links und rechts davon auf
			if raum then
				for _, s in { -1, 1 } do WD.mauerfeld(b * CFrame.new(s * (mb + raum) / 4, 0, 0), (mb - raum) / 2, if s > 0 then i + 1 else i, team, zufall) end
			else
				WD.mauerfeld(b, mb, i, team, zufall)
			end
		end
	end
end

-- Alles Zierende einer Karte (nach dem Bau der Wände aufrufen)
function Ku.zierde(deko: Instance, ord: Instance, m: any, th: any, welt: string, akz: Color3, boden: Color3)
	local W, H = m.w, m.h
	local zufall = folge(saatVon(m.n) + 17 + (if m.wurf then m.wurf[3] else 0))
	local function platz(x: number, z: number, r: number): boolean
		local px, pz = x + W / 2, z + H / 2
		for _, p in m.parts do
			if px > p[1] - r and px < p[1] + p[3] + r and pz > p[2] - r and pz < p[2] + p[4] + r then return false end
		end
		return true
	end
	gelaende(deko, welt, th)
	WD.boden(W, H, boden, zufall, platz, IN.ohne(m), Ra.imWeg)
	wandzeug(W, H, zufall)
	WD.wahrzeichen(W, H, m.n, not m.rk)
	Ho.bauen(deko, welt, W, H, zufall, m.rk, Ra.hinter)
end

return Ku
