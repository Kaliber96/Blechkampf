-- Kulisse (seit R-1.0): größere Karten, mehr Deckung, Bodenzeichen, Rohre und Lampen an den Mauern und eine Landschaft hinter der Mauer.
-- Alles Neue, das man anfassen kann (Deckung), steht als Eintrag in den Kartenteilen (m.parts), damit Bots, Startpunkte und Wegenetz es kennen.
-- Alles andere ist Zierde: nichts stößt daran, keine Kugel und kein Bot bemerkt es.
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)

local Ku = {}

local PI = math.pi

-- Faktor, um den die Karten größer werden (Maße aus Blechduell × Faktor)
Ku.FAKTOR_NORMAL = 1.8
Ku.FAKTOR_GROSS = 1.6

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

local function dreh(p: Part, yaw: number, rollZ: number?, nick: number?)
	p.CFrame = CFrame.new(p.Position) * CFrame.Angles(nick or 0, yaw, rollZ or 0)
end

-- Walze, deren Achse nach oben zeigt (Höhe, Durchmesser)
local function saeule(eltern: Instance, name: string, hoehe: number, d: number, pos: Vector3, farbe: Color3, mat: Enum.Material): Part
	local p = zier(eltern, name, Vector3.new(hoehe, d, d), pos, farbe, mat)
	p.Shape = Enum.PartType.Cylinder
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, PI / 2)
	return p
end

-- flache Scheibe auf dem Boden
local function scheibe(eltern: Instance, name: string, d: number, dick: number, x: number, y: number, z: number, farbe: Color3, mat: Enum.Material): Part
	return saeule(eltern, name, dick, d, Vector3.new(x, y, z), farbe, mat)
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
	local zahlGross = math.clamp(math.floor(flaeche / 14000), 1, 4)
	local zahlKlein = math.clamp(math.floor(flaeche / 8500), 2, 7)
	local zahlRund = math.clamp(math.floor(flaeche / 12000), 1, 5)
	local zahlWinkel = math.clamp(math.floor(flaeche / 6500), 2, 8)
	for _ = 1, zahlGross do
		local lang = zufall() < 0.5
		local a1, b1 = 15 + zufall() * 5, 10 + zufall() * 3
		bauPaar("haus", if lang then a1 else b1, if lang then b1 else a1, 9 + zufall() * 2.5, 30, 8)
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

local FASS = { rgb(168, 62, 46), rgb(52, 98, 150), rgb(196, 150, 46), rgb(70, 120, 78), rgb(110, 114, 122) }
local CONT = { rgb(176, 66, 48), rgb(40, 116, 138), rgb(204, 146, 40), rgb(58, 88, 156), rgb(86, 124, 70), rgb(120, 124, 132) }

local function fest(p: Part): Part
	p.CanCollide = true
	p.CanQuery = true
	p.CanTouch = true
	p.CastShadow = true
	return p
end

-- ---------------------------------------------------------------------------------------------------------
-- 2b. Häuser, Hütten und Rundtürme (Körper fest, alles andere Zierde)
-- ---------------------------------------------------------------------------------------------------------

local PUTZ = { rgb(226, 208, 172), rgb(204, 160, 128), rgb(176, 196, 204), rgb(214, 186, 128), rgb(168, 178, 148), rgb(220, 196, 190) }
local TECHF = { rgb(122, 134, 152), rgb(92, 112, 130), rgb(142, 124, 104), rgb(106, 100, 124), rgb(110, 128, 120) }
local DACH = { rgb(158, 64, 46), rgb(74, 80, 102), rgb(102, 74, 54), rgb(56, 100, 92), rgb(120, 56, 80) }

-- Körper des Hauses ist fest; Dach (zwei schräge Platten, Giebel, First), Fenster mit Rahmen und Brett, Tür mit Stufe und Lampe,
-- Schornstein, Regenrohr – im Technikstil Flachdach mit Rand, Lüftern, Mast und Leuchtstreifen
function Ku.haus(ord: Instance, deko: Instance, p: { any }, W: number, H: number, akz: Color3, idx: number)
	local klein = p[7] == "huette"
	local tech = p[8] == "t"
	local cx, cz = p[1] + p[3] / 2 - W / 2, p[2] + p[4] / 2 - H / 2
	local hoch = p[6] - p[5]
	local lang = p[3] >= p[4]
	local L, B = math.max(p[3], p[4]), math.min(p[3], p[4])
	local basis = CFrame.new(cx, 0, cz) * (if lang then CFrame.new() else CFrame.Angles(0, PI / 2, 0))
	local farbe = if tech then TECHF[idx % #TECHF + 1] else PUTZ[idx % #PUTZ + 1]
	local dach = DACH[(idx * 3) % #DACH + 1]
	local dunkel = farbe:Lerp(Color3.new(0, 0, 0), 0.45)
	local hell = farbe:Lerp(Color3.new(1, 1, 1), 0.3)
	local holz = rgb(110, 76, 48)
	local wandmat = if tech then Enum.Material.Metal else Enum.Material.Concrete
	local function lt(name: string, gr: Vector3, x: number, y: number, z: number, c: Color3, mat: Enum.Material, drehX: number?): Part
		local t = zier(deko, name, gr, Vector3.zero, c, mat)
		t.CFrame = basis * CFrame.new(x, y, z) * CFrame.Angles(drehX or 0, 0, 0)
		return t
	end
	local koerper = zier(ord, "Wand", Vector3.new(L, hoch, B), Vector3.zero, farbe, wandmat)
	koerper.CFrame = basis * CFrame.new(0, hoch / 2, 0)
	fest(koerper)
	lt("Hockel", Vector3.new(L + 0.6, 1.1, B + 0.6), 0, 0.55, 0, dunkel, Enum.Material.Brick).CastShadow = true
	lt("Eckleiste", Vector3.new(0.5, hoch, 0.5), L / 2 + 0.05, hoch / 2, B / 2 + 0.05, hell, wandmat)
	lt("Eckleiste", Vector3.new(0.5, hoch, 0.5), -L / 2 - 0.05, hoch / 2, B / 2 + 0.05, hell, wandmat)
	lt("Eckleiste", Vector3.new(0.5, hoch, 0.5), L / 2 + 0.05, hoch / 2, -B / 2 - 0.05, hell, wandmat)
	lt("Eckleiste", Vector3.new(0.5, hoch, 0.5), -L / 2 - 0.05, hoch / 2, -B / 2 - 0.05, hell, wandmat)
	-- Dach
	if tech then
		lt("Flachdach", Vector3.new(L + 0.8, 0.5, B + 0.8), 0, hoch + 0.25, 0, dunkel, Enum.Material.Metal).CastShadow = true
		for _, z in { -B / 2 - 0.3, B / 2 + 0.3 } do
			local n = lt("Dachlicht", Vector3.new(L + 0.9, 0.16, 0.16), 0, hoch + 0.55, z, akz, Enum.Material.Neon)
			Ku.hof(deko, n, 0.4, 0.86)
		end
		for k = 1, if klein then 1 else 2 do
			local x = (k - 1.5) * L * 0.3 - (if klein then L * 0.1 else 0)
			lt("Luefter", Vector3.new(2, 1.1, 2), x, hoch + 1.05, -B * 0.15, rgb(150, 154, 162), Enum.Material.Metal)
			lt("Lueftergitter", Vector3.new(1.5, 0.12, 1.5), x, hoch + 1.65, -B * 0.15, rgb(30, 32, 38), Enum.Material.Metal)
		end
		local mast = lt("Mast", Vector3.new(0.18, 4.5, 0.18), L * 0.38, hoch + 2.7, B * 0.2, rgb(160, 164, 170), Enum.Material.Metal)
		local spitze = lt("Mastlicht", Vector3.new(0.5, 0.5, 0.5), L * 0.38, hoch + 5.1, B * 0.2, rgb(255, 70, 60), Enum.Material.Neon)
		spitze.Shape = Enum.PartType.Ball
		Ku.hof(deko, spitze, 0.8, 0.8)
		mast.CastShadow = true
	else
		local ueber = 0.9
		local lauf = B / 2 + ueber
		local steig = B * (if klein then 0.36 else 0.3)
		local laenge = math.sqrt(lauf * lauf + steig * steig)
		local w = math.atan2(steig, lauf)
		for _, sgn in { -1, 1 } do
			local platte = lt("Dach", Vector3.new(L + 1.6, 0.45, laenge), 0, hoch + steig / 2 + 0.25, sgn * lauf / 2, dach, Enum.Material.Slate, sgn * w)
			platte.CastShadow = true
		end
		lt("First", Vector3.new(L + 1.7, 0.45, 0.8), 0, hoch + steig + 0.35, 0, dach:Lerp(Color3.new(0, 0, 0), 0.25), Enum.Material.Slate)
		for _, sx in { -1, 1 } do
			for i = 1, 3 do
				local f = 1 - i / 3.6
				lt("Giebel", Vector3.new(0.5, steig / 3 + 0.05, B * f), sx * (L / 2 - 0.1), hoch + (i - 0.5) * steig / 3, 0, farbe, wandmat)
			end
		end
		if not klein or L > 8.5 then
			lt("Schornstein", Vector3.new(1.3, 3.2, 1.3), L * 0.28, hoch + steig + 0.6, -B * 0.12, rgb(140, 78, 62), Enum.Material.Brick).CastShadow = true
			lt("Schornsteinkappe", Vector3.new(1.7, 0.25, 1.7), L * 0.28, hoch + steig + 2.3, -B * 0.12, dunkel, Enum.Material.Concrete)
		end
	end
	-- Fenster an allen vier Seiten: Rahmen, Glas (manche leuchten), Brett; Reihen je nach Höhe
	local reihen = if hoch > 8 then 2 else 1
	local fy0 = if reihen == 2 then hoch * 0.3 else hoch * 0.52
	local lit = 0
	local function fenster(x: number, z: number, nach: number, breite: number)
		-- nach = 0: Außenseite zeigt +Z, π/2 = +X usw.
		for r = 1, reihen do
			local y = fy0 + (r - 1) * hoch * 0.36
			local an = CFrame.new(x, y, z) * CFrame.Angles(0, nach, 0)
			local function tl(name: string, gr: Vector3, ox: number, oy: number, oz: number, c: Color3, mat: Enum.Material): Part
				local t = zier(deko, name, gr, Vector3.zero, c, mat)
				t.CFrame = basis * an * CFrame.new(ox, oy, oz)
				return t
			end
			tl("Fensterrahmen", Vector3.new(breite + 0.4, 2.3, 0.2), 0, 0, 0.07, if tech then dunkel else hell, Enum.Material.Metal)
			lit += 1
			local hellFenster = (idx + lit * 7) % 5 < 3
			local glas = tl("Fenster", Vector3.new(breite, 1.9, 0.14), 0, 0, 0.18, if hellFenster then rgb(255, 214, 130) else rgb(26, 36, 52), if hellFenster then Enum.Material.Neon else Enum.Material.SmoothPlastic)
			if hellFenster then glas.Transparency = 0.25 end
			if not klein and r == 1 then -- Kreuz nur an großen Häusern und nur im Erdgeschoss (spart Teile)
				tl("Fensterkreuz", Vector3.new(0.1, 1.9, 0.1), 0, 0, 0.26, dunkel, Enum.Material.Metal)
			end
			if r == 1 then tl("Fensterbrett", Vector3.new(breite + 0.7, 0.22, 0.6), 0, -1.25, 0.3, hell, Enum.Material.Concrete) end
		end
	end
	local nL = math.max(1, math.floor(L / (if klein then 4.5 else 4.2)))
	for k = 1, nL do
		local x = -L / 2 + (k - 0.5) * L / nL
		local mitte = if nL % 2 == 1 then k == math.ceil(nL / 2) else (k == nL / 2 or k == nL / 2 + 1)
		if not mitte then fenster(x, B / 2, 0, 1.5) end -- Mitte der Vorderseite gehört der Tür
		fenster(-x, -B / 2, PI, 1.5)
	end
	local nB = math.floor(B / 4.5)
	for k = 1, nB do
		local z = -B / 2 + (k - 0.5) * B / nB
		fenster(L / 2, z, PI / 2, 1.4)
		fenster(-L / 2, -z, -PI / 2, 1.4)
	end
	-- Tür mit Rahmen, Stufe, Vordach und Lampe (Vorderseite = +Z, Mitte)
	local dx = 0
	local function tz(name: string, gr: Vector3, ox: number, oy: number, oz: number, c: Color3, mat: Enum.Material): Part
		local t = zier(deko, name, gr, Vector3.zero, c, mat)
		t.CFrame = basis * CFrame.new(dx + ox, oy, B / 2 + oz)
		return t
	end
	tz("Tuerrahmen", Vector3.new(2.5, 3.8, 0.3), 0, 1.9, 0.1, dunkel, Enum.Material.Metal)
	tz("Tuer", Vector3.new(2.0, 3.4, 0.18), 0, 1.7, 0.3, if tech then rgb(60, 70, 84) else holz, if tech then Enum.Material.Metal else Enum.Material.Wood)
	tz("Tuergriff", Vector3.new(0.14, 0.14, 0.2), 0.7, 1.7, 0.45, rgb(210, 190, 90), Enum.Material.Metal).Shape = Enum.PartType.Ball
	tz("Stufe", Vector3.new(3.2, 0.3, 1.2), 0, 0.15, 0.7, hell, Enum.Material.Concrete)
	tz("Vordach", Vector3.new(3.4, 0.2, 1.4), 0, 4.1, 0.75, if tech then dunkel else dach, Enum.Material.Metal)
	local lampe = tz("Tuerlampe", Vector3.new(0.4, 0.4, 0.3), 1.7, 3.2, 0.3, if tech then akz else rgb(255, 214, 130), Enum.Material.Neon)
	Ku.hof(deko, lampe, 0.7, 0.8)
	-- Regenrohr an einer Ecke
	saeule(deko, "Regenrohr", hoch, 0.3, Vector3.new(cx, hoch / 2, cz) + (basis.Rotation * Vector3.new(-L / 2 - 0.3, 0, B / 2 + 0.3)), dunkel, Enum.Material.Metal)
end

-- Rundturm: fester Zylinder, Ringe, Leuchtband, vier Schlitze, Kappe mit Lichtkugel
function Ku.rundturm(ord: Instance, deko: Instance, p: { any }, W: number, H: number, akz: Color3, idx: number)
	local cx, cz = p[1] + p[3] / 2 - W / 2, p[2] + p[4] / 2 - H / 2
	local hoch = p[6] - p[5]
	local d = math.min(p[3], p[4])
	local farbe = if p[8] == "t" then TECHF[idx % #TECHF + 1] else PUTZ[idx % #PUTZ + 1]
	local mat = if p[8] == "t" then Enum.Material.Metal else Enum.Material.Concrete
	local dunkel = farbe:Lerp(Color3.new(0, 0, 0), 0.45)
	fest(saeule(ord, "Wand", hoch, d, Vector3.new(cx, hoch / 2, cz), farbe, mat))
	saeule(deko, "Turmsockel", 1.2, d + 0.7, Vector3.new(cx, 0.6, cz), dunkel, Enum.Material.Brick)
	for _, y in { 0.28, 0.55, 0.78 } do
		saeule(deko, "Turmring", 0.35, d + 0.35, Vector3.new(cx, hoch * y, cz), dunkel, Enum.Material.Metal)
	end
	local band = saeule(deko, "Turmband", 0.2, d + 0.12, Vector3.new(cx, hoch * 0.9, cz), akz, Enum.Material.Neon)
	Ku.hof(deko, band, 0.4, 0.86)
	for k = 0, 3 do
		local w = k * PI / 2 + PI / 4
		local schlitz = zier(deko, "Turmschlitz", Vector3.new(0.35, 2.2, 0.3), Vector3.new(cx + math.cos(w) * d / 2, hoch * 0.42, cz + math.sin(w) * d / 2), rgb(255, 214, 130), Enum.Material.Neon)
		schlitz.CFrame = CFrame.new(schlitz.Position) * CFrame.Angles(0, -w + PI / 2, 0)
	end
	saeule(deko, "Turmkappe", 0.5, d + 1.2, Vector3.new(cx, hoch + 0.25, cz), dunkel, Enum.Material.Metal)
	local kopf = kugel(deko, "Turmlicht", 1.0, Vector3.new(cx, hoch + 0.95, cz), akz, Enum.Material.Neon)
	Ku.hof(deko, kopf, 1.4, 0.85)
end

function Ku.form(ord: Instance, deko: Instance, p: { any }, W: number, H: number, akz: Color3, idx: number)
	local art = p[7]
	if art == "haus" or art == "huette" then
		Ku.haus(ord, deko, p, W, H, akz, idx)
		return
	elseif art == "rund" then
		Ku.rundturm(ord, deko, p, W, H, akz, idx)
		return
	end
	local cx, cz = p[1] + p[3] / 2 - W / 2, p[2] + p[4] / 2 - H / 2
	local hoch = p[6] - p[5]
	if art == "fass" then
		local farbe = FASS[idx % #FASS + 1]
		fest(saeule(ord, "Kiste", hoch, p[3], Vector3.new(cx, hoch / 2, cz), farbe, Enum.Material.CorrodedMetal))
		local ring = farbe:Lerp(Color3.new(0, 0, 0), 0.45)
		for _, y in { 0.18, 0.5, 0.82 } do
			saeule(deko, "Fassring", 0.22, p[3] + 0.14, Vector3.new(cx, hoch * y, cz), ring, Enum.Material.Metal)
		end
		saeule(deko, "Fassdeckel", 0.1, p[3] * 0.84, Vector3.new(cx, hoch + 0.04, cz), ring:Lerp(Color3.new(1, 1, 1), 0.12), Enum.Material.Metal)
		saeule(deko, "Fassstopfen", 0.14, 0.45, Vector3.new(cx + 0.3, hoch + 0.1, cz - 0.2), Color3.fromRGB(230, 200, 60), Enum.Material.SmoothPlastic)
	elseif art == "sperre" then
		local lang = p[3] > p[4]
		local beton = Color3.fromRGB(150, 152, 150)
		fest(zier(ord, "Kiste", Vector3.new(p[3], hoch, p[4]), Vector3.new(cx, hoch / 2, cz), beton, Enum.Material.Concrete))
		local fuss = zier(deko, "Sperrenfuss", Vector3.new(p[3] + 0.3, hoch * 0.3, p[4] + 0.3), Vector3.new(cx, hoch * 0.15, cz), beton:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Concrete)
		fuss.CastShadow = true
		local laenge = if lang then p[3] else p[4]
		local anzahl = math.max(2, math.floor(laenge / 2.8))
		for i = 0, anzahl - 1 do
			local u = (i + 0.5) / anzahl * laenge - laenge / 2
			local farbe = if i % 2 == 0 then Color3.fromRGB(235, 190, 40) else Color3.fromRGB(36, 38, 44)
			for _, seite in { -1, 1 } do
				if lang then
					zier(deko, "Warnstreifen", Vector3.new(1.4, hoch * 0.34, 0.08), Vector3.new(cx + u, hoch * 0.66, cz + seite * (p[4] / 2 + 0.04)), farbe, Enum.Material.SmoothPlastic)
				else
					zier(deko, "Warnstreifen", Vector3.new(0.08, hoch * 0.34, 1.4), Vector3.new(cx + seite * (p[3] / 2 + 0.04), hoch * 0.66, cz + u), farbe, Enum.Material.SmoothPlastic)
				end
			end
		end
		local blink = zier(deko, "Sperrenlicht", Vector3.new(0.5, 0.35, 0.5), Vector3.new(cx + (if lang then p[3] / 2 - 0.5 else 0), hoch + 0.18, cz + (if lang then 0 else p[4] / 2 - 0.5)), Color3.fromRGB(255, 120, 30), Enum.Material.Neon)
		blink.Shape = Enum.PartType.Ball
		Ku.hof(deko, blink, 0.9, 0.78)
	elseif art == "cont" then
		local lang = p[3] > p[4]
		local farbe = CONT[idx % #CONT + 1]
		fest(zier(ord, "Kiste", Vector3.new(p[3], hoch, p[4]), Vector3.new(cx, hoch / 2, cz), farbe, Enum.Material.CorrodedMetal))
		local dunkel = farbe:Lerp(Color3.new(0, 0, 0), 0.35)
		local laenge = if lang then p[3] else p[4]
		local rippen = math.floor(laenge / 1.1)
		for i = 0, rippen - 1 do
			local u = (i + 0.5) / rippen * (laenge - 0.8) - (laenge - 0.8) / 2
			for _, seite in { -1, 1 } do
				if lang then
					zier(deko, "Rippe", Vector3.new(0.28, hoch - 0.5, 0.12), Vector3.new(cx + u, hoch / 2, cz + seite * (p[4] / 2 + 0.05)), dunkel, Enum.Material.Metal)
				else
					zier(deko, "Rippe", Vector3.new(0.12, hoch - 0.5, 0.28), Vector3.new(cx + seite * (p[3] / 2 + 0.05), hoch / 2, cz + u), dunkel, Enum.Material.Metal)
				end
			end
		end
		-- Rahmen oben und unten, Türen an einem Ende mit zwei Riegeln
		zier(deko, "Containerrahmen", Vector3.new(p[3] + 0.2, 0.22, p[4] + 0.2), Vector3.new(cx, hoch + 0.05, cz), dunkel, Enum.Material.Metal)
		zier(deko, "Containerrahmen", Vector3.new(p[3] + 0.2, 0.22, p[4] + 0.2), Vector3.new(cx, 0.15, cz), dunkel, Enum.Material.Metal)
		for _, v in { -0.35, 0.35 } do
			if lang then
				zier(deko, "Riegel", Vector3.new(0.12, hoch - 0.7, 0.14), Vector3.new(cx + p[3] / 2 + 0.05, hoch / 2, cz + v * p[4] / 2), Color3.fromRGB(190, 192, 196), Enum.Material.Metal)
			else
				zier(deko, "Riegel", Vector3.new(0.14, hoch - 0.7, 0.12), Vector3.new(cx + v * p[3] / 2, hoch / 2, cz + p[4] / 2 + 0.05), Color3.fromRGB(190, 192, 196), Enum.Material.Metal)
			end
		end
		local nummer = zier(deko, "Containerschild", if lang then Vector3.new(1.6, 0.7, 0.06) else Vector3.new(0.06, 0.7, 1.6), Vector3.new(cx + (if lang then -p[3] * 0.3 else p[3] / 2 + 0.03), hoch - 0.7, cz + (if lang then p[4] / 2 + 0.03 else -p[4] * 0.3)), Color3.fromRGB(235, 235, 225), Enum.Material.SmoothPlastic)
		nummer.CastShadow = false
	end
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
local function heller(c: Color3, t: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), t)
end

-- Boden außerhalb der Mauer: weite Fläche in der Bodenfarbe der Welt (niemand kann sie betreten)
local function gelaende(deko: Instance, welt: string, th: any)
	local g = zier(deko, "Gelaende", Vector3.new(2000, 4, 2000), Vector3.new(0, -2.8, 0), Bau.farbe(th.ground), GELAENDE[welt] or Enum.Material.Concrete)
	g.CastShadow = false
end

-- Zeichen auf dem Boden: Mittelring, Warnstreifen, Kanaldeckel, Flecken (Technik) oder Gras, Sand, Blüten, Schnee (Natur)
local function bodenzeichen(deko: Instance, welt: string, W: number, H: number, th: any, akz: Color3, zufall: () -> number, platz: (number, number, number) -> boolean)
	local boden = Bau.farbe(th.fc[1])
	local tech = TECH[welt] == true
	-- Mittelring
	local ring = scheibe(deko, "Mittelring", 26, 0.05, 0, 0.09, 0, dunkler(akz, 0.35), Enum.Material.SmoothPlastic)
	ring.Color = dunkler(akz, 0.3)
	scheibe(deko, "Mittelfeld", 24.6, 0.05, 0, 0.105, 0, boden:Lerp(Color3.new(0, 0, 0), 0.12), Enum.Material.SmoothPlastic)
	local innen = scheibe(deko, "Mittelknopf", 7, 0.05, 0, 0.12, 0, dunkler(akz, 0.5), Enum.Material.Neon)
	innen.Transparency = 0.25
	-- Warnstreifen quer über die Mitte (Striche abwechselnd gelb und dunkel)
	if tech then
		for _, sx in { -1, 1 } do
			for i = 0, 9 do
				local x = sx * (16 + i * 2.6)
				local farbe = if i % 2 == 0 then Color3.fromRGB(226, 184, 40) else Color3.fromRGB(34, 36, 42)
				zier(deko, "Bodenstreifen", Vector3.new(1.8, 0.05, 5.4), Vector3.new(x, 0.07, 0), farbe, Enum.Material.SmoothPlastic)
			end
		end
	end
	-- Flecken und Zeichen
	local anzahl = math.clamp(math.floor(W * H / 520), 12, 70)
	for i = 1, anzahl do
		local x = (zufall() - 0.5) * (W - 10)
		local z = (zufall() - 0.5) * (H - 10)
		if platz(x, z, 1.5) then
			local y = 0.06 + (i % 8) * 0.008 -- überlappende Flecken liegen mindestens 8 mm auseinander (kein Flimmern)
			local r = zufall()
			if tech then
				if r < 0.5 then
					local d = 2 + zufall() * 5
					local f = scheibe(deko, "Fleck", d, 0.02, x, y, z, dunkler(boden, 0.55), Enum.Material.SmoothPlastic)
					f.Transparency = 0.45
				elseif r < 0.7 then
					scheibe(deko, "Kanaldeckel", 3, 0.06, x, y + 0.02, z, dunkler(boden, 0.45), Enum.Material.Metal)
					scheibe(deko, "Kanalring", 2.4, 0.07, x, y + 0.03, z, dunkler(boden, 0.2), Enum.Material.DiamondPlate)
				elseif r < 0.85 then
					local b = zier(deko, "Riss", Vector3.new(3 + zufall() * 6, 0.02, 0.12), Vector3.new(x, y, z), dunkler(boden, 0.6), Enum.Material.SmoothPlastic)
					dreh(b, zufall() * PI)
				else
					local b = zier(deko, "Pfeil", Vector3.new(4.5, 0.05, 0.7), Vector3.new(x, y, z), Color3.fromRGB(226, 184, 40), Enum.Material.SmoothPlastic)
					dreh(b, if zufall() < 0.5 then 0 else PI / 2)
					local k1 = zier(deko, "Pfeilkopf", Vector3.new(1.6, 0.05, 0.7), b.Position + b.CFrame.RightVector * 2.1 + b.CFrame.LookVector * 0.55, Color3.fromRGB(226, 184, 40), Enum.Material.SmoothPlastic)
					k1.CFrame = CFrame.lookAt(k1.Position, k1.Position + b.CFrame.RightVector) * CFrame.Angles(0, PI / 4, 0) * CFrame.new(0, 0, 0)
					local k2 = zier(deko, "Pfeilkopf", Vector3.new(1.6, 0.05, 0.7), b.Position + b.CFrame.RightVector * 2.1 - b.CFrame.LookVector * 0.55, Color3.fromRGB(226, 184, 40), Enum.Material.SmoothPlastic)
					k2.CFrame = CFrame.lookAt(k2.Position, k2.Position + b.CFrame.RightVector) * CFrame.Angles(0, -PI / 4, 0)
				end
			elseif welt == "temple" or welt == "sakura" then
				local gruen = if welt == "temple" then rgb(86, 124, 58) else rgb(232, 150, 180)
				local d = 1.2 + zufall() * 3
				local f = scheibe(deko, if welt == "temple" then "Gras" else "Blueten", d, 0.05, x, y, z, gruen:Lerp(boden, zufall() * 0.4), Enum.Material.Grass)
				f.Transparency = 0.1
			elseif welt == "desert" then
				local b = zier(deko, "Sandwelle", Vector3.new(4 + zufall() * 8, 0.05, 0.5), Vector3.new(x, y, z), heller(boden, 0.12), Enum.Material.Sand)
				dreh(b, 0.2 + zufall() * 0.3)
			elseif welt == "ice" then
				local f = scheibe(deko, "Schneefleck", 2 + zufall() * 5, 0.05, x, y, z, rgb(238, 246, 252), Enum.Material.Snow)
				f.Transparency = 0.1
			elseif welt == "lava" then
				local b = zier(deko, "Gluttriss", Vector3.new(2 + zufall() * 5, 0.04, 0.22), Vector3.new(x, y, z), rgb(255, 96, 30), Enum.Material.Neon)
				dreh(b, zufall() * PI)
				b.Transparency = 0.15
			else -- cave
				local k = zier(deko, "Kristallfleck", Vector3.new(0.5, 0.9, 0.5), Vector3.new(x, 0.4, z), if zufall() < 0.5 then rgb(160, 90, 255) else rgb(60, 240, 255), Enum.Material.Neon)
				dreh(k, zufall() * PI, 0.3, 0.2)
			end
		end
	end
end

-- Rohre, Halterungen und Lampen an den Innenseiten der Außenmauern (ragen höchstens 0,9 Studs ins Feld)
local function wandzeug(deko: Instance, welt: string, W: number, H: number, th: any, akz: Color3, zufall: () -> number)
	local wand = Bau.farbe(th.wc[1])
	local rohr = dunkler(wand, 0.1):Lerp(rgb(120, 124, 132), 0.4)
	local tech = TECH[welt] == true
	local waende = { { 0, -H / 2, W, 0 }, { 0, H / 2, W, PI }, { -W / 2, 0, H, PI / 2 }, { W / 2, 0, H, -PI / 2 } } -- Mitte x, Mitte z, Länge, Blickrichtung ins Feld
	for k, w in waende do
		local basis = CFrame.new(w[1], 0, w[2]) * CFrame.Angles(0, w[4], 0) -- Rückwand-Koordinaten: x = entlang der Wand, z = ins Feld (+)
		local laenge = w[3] - 8
		if tech then
			for rr, y in { 2.4, 4.0 } do
				if rr == 1 or k <= 2 then
					local seg = math.floor(laenge / 22)
					for i = 0, seg - 1 do
						local u = -laenge / 2 + (i + 0.5) * laenge / seg
						local p = saeule(deko, "Rohr", laenge / seg - 0.6, 0.55, Vector3.zero, if rr == 1 then rohr else dunkler(rohr, 0.2), Enum.Material.Metal)
						p.CFrame = basis * CFrame.new(u, y, 0.62) * CFrame.Angles(0, 0, 0)
						-- Zylinder liegt nach X: das ist die Richtung entlang der Wand
						p.CFrame = basis * CFrame.new(u, y, 0.62)
						local fl = saeule(deko, "Flansch", 0.35, 0.85, Vector3.zero, dunkler(rohr, 0.35), Enum.Material.Metal)
						fl.CFrame = basis * CFrame.new(u + (laenge / seg) / 2 - 0.3, y, 0.62)
						local halter = zier(deko, "Halter", Vector3.new(0.3, y + 0.4, 0.4), Vector3.zero, dunkler(rohr, 0.4), Enum.Material.Metal)
						halter.CFrame = basis * CFrame.new(u, (y + 0.4) / 2 - 0.2, 0.3)
					end
				end
			end
			-- Wandlampen
			local anz = math.max(2, math.floor(laenge / 30))
			for i = 1, anz do
				local u = -laenge / 2 + (i - 0.5) * laenge / anz
				local arm = zier(deko, "Lampenarm", Vector3.new(0.3, 0.3, 1.5), Vector3.zero, dunkler(rohr, 0.3), Enum.Material.Metal)
				arm.CFrame = basis * CFrame.new(u, 9.5, 0.8)
				local kopf = zier(deko, "Wandlampe", Vector3.new(1.6, 0.4, 1.2), Vector3.zero, if th.night then rgb(255, 238, 200) else heller(akz, 0.4), Enum.Material.Neon)
				kopf.CFrame = basis * CFrame.new(u, 9.3, 1.5)
				Ku.hof(deko, kopf, 1.6, 0.86)
				local schirm = zier(deko, "Lampenschirm", Vector3.new(2, 0.2, 1.8), Vector3.zero, dunkler(rohr, 0.4), Enum.Material.Metal)
				schirm.CFrame = basis * CFrame.new(u, 9.6, 1.5)
			end
		else
			-- Stein-Welten: Fackelständer mit Feuerschale, dazu Wimpel an der Mauer
			local anz = math.max(3, math.floor(laenge / 26))
			for i = 1, anz do
				local u = -laenge / 2 + (i - 0.5) * laenge / anz
				local stand = zier(deko, "Fackelstand", Vector3.new(0.7, 5.5, 0.7), Vector3.zero, dunkler(wand, 0.3), Enum.Material.Slate)
				stand.CFrame = basis * CFrame.new(u, 2.75, 0.9)
				local schale = zier(deko, "Feuerschale", Vector3.new(1.6, 0.5, 1.6), Vector3.zero, dunkler(wand, 0.5), Enum.Material.Metal)
				schale.CFrame = basis * CFrame.new(u, 5.7, 0.9)
				local glut = kugel(deko, "Feuer", 1.2, Vector3.zero, rgb(255, 150, 40), Enum.Material.Neon)
				glut.CFrame = basis * CFrame.new(u, 6.3, 0.9)
				Ku.hof(deko, glut, 1.4, 0.78)
				Ku.hof(deko, glut, 3.4, 0.92)
				local fahne = zier(deko, "Wimpel", Vector3.new(1.8, 4.5, 0.12), Vector3.zero, Bau.farbe(th.wc[3]):Lerp(rgb(150, 30, 30), 0.5), Enum.Material.Fabric)
				fahne.CFrame = basis * CFrame.new(u + laenge / anz / 2, 8, 0.1)
			end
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
	local function ring(i: number, n: number, dmin: number, dmax: number): (number, number)
		local a = (i + zufall() * 0.8) / n * PI * 2
		local d = dmin + zufall() * (dmax - dmin)
		return math.cos(a) * (W / 2 + d), math.sin(a) * (H / 2 + d)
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
				local farbe = dunst(if welt == "roof" then rgb(130, 136, 150):Lerp(wand, zufall() * 0.5) else wand:Lerp(rgb(20, 18, 40), 0.4 + zufall() * 0.3), fern)
				local turm = haufen(deko, "Gebaeude", x, z, b, t, hoch, farbe, if welt == "roof" then Enum.Material.Concrete else Enum.Material.Metal)
				turm.CastShadow = false
				zier(deko, "Dach", Vector3.new(b + 1, 1, t + 1), Vector3.new(x, hoch - 0.1, z), dunkler(farbe, 0.3), Enum.Material.Concrete)
				if welt ~= "hall" then
					local lichtf = if welt == "neon" then (if zufall() < 0.5 then rgb(255, 61, 242) else rgb(61, 252, 255)) else rgb(255, 214, 150)
					fenster(deko, x, z, b, t, hoch, lichtf, zufall, if fern then 0.35 else 0.6)
					if welt == "neon" and zufall() < 0.5 then
						local kante = zier(deko, "Neonkante", Vector3.new(0.4, hoch, 0.4), Vector3.new(x + b / 2, hoch / 2, z + t / 2), lichtf, Enum.Material.Neon)
						Ku.hof(deko, kante, 0.8, 0.8)
					end
				else
					fenster(deko, x, z, b, t, hoch, rgb(255, 196, 110), zufall, 0.28)
				end
				if zufall() < 0.45 then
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
				if zufall() < 0.5 then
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
			elseif welt == "temple" or welt == "desert" then
				local sand = if welt == "desert" then rgb(214, 168, 108) else rgb(180, 168, 128)
				if zufall() < 0.5 then
					local stufen = 3 + math.floor(zufall() * 3)
					local b = (26 + zufall() * 30) * sk
					for s = 0, stufen - 1 do
						local f = 1 - s / stufen * 0.8
						local hh = (6 + zufall() * 3) * sk
						local p = haufen(deko, "Stufe", x, z, b * f, b * f * 0.9, hh, dunst(sand:Lerp(wand, 0.2 + s * 0.05), fern), Enum.Material.Sandstone)
						p.Position = Vector3.new(x, hh / 2 - 0.6 + s * hh * 0.85, z)
					end
				else
					berg(deko, x, z, (8 + zufall() * 16) * sk, (60 + zufall() * 100) * sk, zufall() * PI, dunst(sand, fern), if welt == "desert" then Enum.Material.Sand else Enum.Material.Sandstone, nil)
				end
				if not fern and zufall() < 0.5 then
					baum(deko, x + 12, z + 6, 7 + zufall() * 4, rgb(96, 70, 44), if welt == "desert" then rgb(110, 140, 70) else rgb(70, 120, 52), true)
				end
			elseif welt == "ice" then
				berg(deko, x, z, (18 + zufall() * 40) * sk, (50 + zufall() * 90) * sk, zufall() * PI, dunst(rgb(150, 190, 220), fern), Enum.Material.Ice, rgb(242, 248, 252))
				if not fern and zufall() < 0.5 then baum(deko, x + 10, z - 8, 8 + zufall() * 5, rgb(80, 60, 44), rgb(46, 90, 70), false) end
			elseif welt == "lava" then
				local f = dunst(rgb(46, 34, 30), fern)
				local hoehe, laenge, gier0 = (20 + zufall() * 44) * sk, (50 + zufall() * 100) * sk, zufall() * PI
				local b, gier, bx, bz = berg(deko, x, z, hoehe, laenge, gier0, f, Enum.Material.Basalt, nil)
				local glut = zier(deko, "Lavastrom", Vector3.new(b.Size.X * 0.4, 1, 1), Vector3.new(x, 0, z), rgb(255, 96, 28), Enum.Material.Neon)
				glut.CFrame = CFrame.new(bx, -0.6 + hoehe, bz) * CFrame.Angles(0, gier, 0) -- auf der Gratlinie
				glut.Size = Vector3.new(b.Size.X * 0.7, 1.6, 1.6)
				Ku.hof(deko, glut, 0.7, 0.8)
			elseif welt == "sakura" then
				if zufall() < 0.45 then
					berg(deko, x, z, (20 + zufall() * 34) * sk, (80 + zufall() * 80) * sk, zufall() * PI, dunst(rgb(92, 120, 140), fern), Enum.Material.Rock, rgb(250, 250, 252))
				else
					baum(deko, x, z, (10 + zufall() * 8) * (if fern then 1.8 else 1), rgb(92, 60, 44), Color3.fromRGB(246, 168, 196):Lerp(nebel, if fern then 0.4 else 0.05), true)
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
		local erde = kugel(deko, "Erde", 120, Vector3.new(-W * 0.3, 210, -H / 2 - 260), rgb(40, 100, 200), Enum.Material.Neon)
		erde.Transparency = 0.1
		kugel(deko, "Wolken", 124, erde.Position, rgb(240, 244, 252), Enum.Material.Neon).Transparency = 0.8
	elseif welt == "lava" or welt == "neon" or welt == "cave" then
		local mond = kugel(deko, "Mond", 46, Vector3.new(W * 0.3, 170, H / 2 + 330), if welt == "lava" then rgb(255, 160, 90) else rgb(220, 226, 255), Enum.Material.Neon)
		Ku.hof(deko, mond, 10, 0.88)
	end
end

-- Alles Zierende einer Karte (nach dem Bau der Wände aufrufen)
function Ku.zierde(deko: Instance, ord: Instance, m: any, th: any, welt: string, akz: Color3)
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
	bodenzeichen(deko, welt, W, H, th, akz, zufall, platz)
	wandzeug(deko, welt, W, H, th, akz, zufall)
	hintergrund(deko, welt, W, H, th, akz, zufall)
end

return Ku
