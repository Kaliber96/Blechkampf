--!strict
-- Gelaende (23.12.): die Landschaft hinter den Mauern aus echtem Roblox-Gelände – Fels, Schnee, Dünen, Lava und Wasser.
-- Jeder Rechner baut sie sich selbst (nichts davon geht übers Netz, der Server kennt sie nicht): Aus Rauschen entsteht je Welt eine
-- Höhenkarte, daraus Kacheln von 64 × 64 Studs. Das Rauschen ist fest, darum sehen alle dieselben Berge.
-- Die Arbeit verteilt sich auf viele Bilder (Zeitscheibe je Bild, siehe G.bauen). Wann gebaut und geräumt wird, steuert Ferne.luau.
local G = {}

local noise, clamp, floor, ceil, max, min, abs, sqrt = math.noise, math.clamp, math.floor, math.ceil, math.max, math.min, math.abs, math.sqrt
local PI = math.pi
local M = Enum.Material
local c = Color3.fromRGB

local ZELLE = 4 -- so grob rechnet Roblox-Gelände
local FELD = 16 -- Zellen je Kachelseite (64 Studs)
local STEIL = 1.6 -- ab dieser Steigung wird die Füllung nicht weiter verschmiert (sonst reißen Wände auf)
local TIEF = -16 -- darunter ist nichts
local KANTE = -1.6 -- Höhe dicht hinter der Mauer: knapp unter der Bodenplatte

export type Frei = { number } -- x, z, Halbmesser, Höhe: Hier bleibt es eben (Wahrzeichen, Häuser)
export type Land = {
	weit: number, -- so weit hinter die Mauer reicht das Gelände
	hoehe: (x: number, z: number, d: number) -> number, -- d = Abstand zur Mauer
	stoff: (h: number, steil: number, x: number, z: number, d: number) -> Enum.Material,
	schicht: ((y: number, st: Enum.Material, x: number, z: number) -> Enum.Material)?, -- Gesteinsbänder
	decke: ((x: number, z: number, d: number) -> number?)?, -- Unterkante einer Höhlendecke, nil = offen
	farben: { [Enum.Material]: Color3 },
	wasser: number?, -- Wasserspiegel
	see: { any }?, -- Farbe, Durchsicht, Spiegelung, Wellenhöhe, Tempo
	frei: { Frei },
	platte: boolean?, -- die große Bodenplatte des Servers bleibt sichtbar (Städte)
	schattenlos: boolean?,
	verdeckt: { [string]: boolean }, -- so heißen die Teile des Servers, die das Gelände ersetzt
}

-- weicher Übergang von 0 (bei a) nach 1 (bei b)
local function weich(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
-- Rauschen aus n Stufen, jede doppelt so fein und halb so stark
local function rausch(x: number, z: number, f: number, n: number, s: number): number
	local v, a = 0, 0.5
	for i = 1, n do
		v += noise(x * f, z * f, s + i * 7.3) * a
		a *= 0.5
		f *= 2.03
	end
	return v
end
-- Bergrücken: überall dort hoch, wo das Rauschen durch null geht – das gibt Grate statt runder Beulen
local function grat(x: number, z: number, f: number, n: number, s: number): number
	local v, a, w = 0, 0.55, 1
	for i = 1, n do
		local k = max(0, 1 - abs(noise(x * f, z * f, s + i * 7.3)) * 2.1)
		k *= k
		v += k * a * w
		w = clamp(k * 1.8, 0, 1)
		a *= 0.5
		f *= 2.07
	end
	return v
end
local function zufall(a: number, b: number, s: number): number
	local h = math.sin(a * 127.1 + b * 311.7 + s * 74.7) * 43758.5453
	return h - floor(h)
end
G.weich, G.rausch, G.grat, G.zufall = weich, rausch, grat, zufall

-- Punkt hinter der Mauer: Richtung a von der Kartenmitte aus, d Studs hinter der Mauer (wie in Horizont.luau auf dem Server)
function G.ort(W: number, H: number, a: number, d: number): (number, number)
	local cx, cz = math.cos(a), math.sin(a)
	local t = min((W / 2 + d) / max(1e-6, abs(cx)), (H / 2 + d) / max(1e-6, abs(cz)))
	return cx * t, cz * t
end
local ort = G.ort

-- ---------------------------------------------------------------------------------------------------------
-- Die Welten
-- ---------------------------------------------------------------------------------------------------------

local WELT: { [string]: (W: number, H: number) -> Land } = {}

-- Gletscher: hohe Alpen, Fels bricht durch den Schnee
function WELT.ice(_W, _H)
	return {
		weit = 440,
		hoehe = function(x, z, d)
			local wx, wz = x + 40 * noise(x / 140, z / 140, 3), z + 40 * noise(x / 140, z / 140, 9)
			local nah = 3 * rausch(x, z, 1 / 40, 2, 1) + weich(26, 90, d) * (9 + 26 * (0.5 + rausch(x, z, 1 / 85, 3, 2)))
			local gruppe = clamp(0.72 + noise(x / 300, z / 300, 5), 0.25, 1.25)
			return nah + weich(80, 270, d) * gruppe * (grat(wx, wz, 1 / 230, 5, 4) * 235 + 18) + KANTE - weich(380, 440, d) * 200
		end,
		stoff = function(h, steil, x, z)
			local w = noise(x / 23, z / 23, 1) * 0.5
			if steil > 1.25 + w then return M.Rock end
			if steil > 0.95 + w and h > 30 then return M.Glacier end
			return M.Snow
		end,
		farben = { [M.Rock] = c(98, 112, 134), [M.Glacier] = c(150, 196, 226), [M.Snow] = c(236, 243, 252) },
		frei = {},
		verdeckt = { Berg = true, Bergkappe = true, Schneehuegel = true },
	}
end

-- Tempel: steile Kegelfelsen mit grünem Schopf im Dschungel; hinter dem Wasserfall eine echte Felswand
function WELT.temple(W, H)
	local px, pz = ort(W, H, -PI / 2 + 0.3, 74)
	local wx0, wz0 = ort(W, H, PI / 2 - 0.15, 58) -- in der Lücke zwischen den Tribünen, neben der Anzeigetafel: So sieht man ihn vom Spielfeld aus
	return {
		weit = 430,
		hoehe = function(x, z, d)
			local nah = 2.5 * rausch(x, z, 1 / 36, 2, 1) + weich(20, 80, d) * (6 + 20 * (0.5 + rausch(x, z, 1 / 70, 3, 2)))
			local wx, wz = x + 14 * noise(x / 40, z / 40, 3), z + 14 * noise(x / 40, z / 40, 9)
			local k = noise(wx / 92, wz / 92, 6.5)
			local saeule = weich(0.12, 0.30, k) * (70 + 90 * weich(120, 330, d) + 40 * noise(x / 120, z / 120, 2)) + weich(0.3, 0.6, k) * 24
			local v = nah + weich(80, 130, d) * saeule + weich(180, 360, d) * (20 + 60 * (0.5 + rausch(x, z, 1 / 160, 3, 8)))
			-- Felswand hinter dem Wasserfall (er steht an der langen Mauer, das Wasser fällt zum Spielfeld hin)
			local u, tief = abs(x - wx0) + 7 * noise(x / 11, z / 11, 5), z - wz0 + 3 * noise(x / 9, z / 9, 7)
			local fels = weich(-8, 0, tief) * (1 - weich(30, 70, u)) * (80 - 10 * weich(8, 40, u) - 6 * (1 - weich(5, 11, abs(x - wx0))) + 9 * noise(x / 13, z / 13, 2) * weich(9, 18, abs(x - wx0))) * (1 - 0.5 * weich(30, 80, tief))
			return max(v, fels) + KANTE - weich(370, 430, d) * 240
		end,
		stoff = function(_h, steil, x, z)
			if steil > 1.5 + noise(x / 19, z / 19, 1) * 0.7 then return M.Rock end
			return if noise(x / 31, z / 31, 4) > 0.05 then M.LeafyGrass else M.Grass
		end,
		farben = { [M.Rock] = c(114, 116, 110), [M.LeafyGrass] = c(108, 134, 68), [M.Grass] = c(104, 132, 62) },
		frei = { { px, pz, 46, KANTE } },
		verdeckt = { Berg = true, Bergkappe = true, Dschungelhuegel = true, Kalkfels = true, Felsschopf = true, Wasserfall = true },
	}
end

-- Wüste: Dünen mit scharfem Kamm, dahinter Tafelberge mit Gesteinsbändern
function WELT.desert(W, H)
	local frei: { Frei } = {}
	for i = 0, 2 do -- vor den drei Pyramiden
		local x, z = ort(W, H, -PI / 2 - 0.5 + i * 0.32, 210 + i * 26)
		table.insert(frei, { x, z, 62 - i * 12, 4 })
	end
	return {
		weit = 430,
		hoehe = function(x, z, d)
			local wx = x + 26 * noise(x / 90, z / 90, 2)
			local kamm = max(0, 1 - abs(noise(wx / 74, z / 150, 4)) * 2.2)
			local duene = weich(14, 60, d) * (6 + 24 * kamm ^ 1.6 * (0.6 + 0.8 * weich(60, 200, d)))
			local k = noise(x / 135 + 0.3 * noise(x / 30, z / 30, 7), z / 135, 11.5) + 0.05 * noise(x / 16, z / 16, 3)
			local stufe = weich(0.10, 0.15, k) * 0.42 + weich(0.17, 0.215, k) * 0.36 + weich(0.25, 0.29, k) * 0.22
			return duene * (1 - 0.7 * stufe) + weich(95, 150, d) * stufe * (92 + 40 * weich(200, 380, d)) + KANTE - weich(370, 430, d) * 220
		end,
		stoff = function(_h, steil, x, z)
			return if steil > 1 + noise(x / 15, z / 15, 1) * 0.4 then M.Sandstone else M.Sand
		end,
		schicht = function(y: number, st: Enum.Material, x: number, z: number): Enum.Material
			if st ~= M.Sandstone then return st end
			return if (y + 3 * noise(x / 40, z / 40, 5)) % 26 < 6 then M.Limestone else M.Sandstone
		end,
		farben = { [M.Sand] = c(214, 178, 124), [M.Sandstone] = c(168, 104, 74), [M.Limestone] = c(196, 150, 116) },
		frei = frei,
		verdeckt = { Berg = true, Bergkappe = true, Duene = true, Duenenhang = true, Tafelberg = true, Felsband = true, Deckschicht = true, Schutthang = true, Felsbogen = true },
	}
end

-- Lava: schwarze Zacken, Lavaflüsse in den Tälern, ein großer Vulkan mit glühenden Rinnen
function WELT.lava(W, H)
	local vx, vz = ort(W, H, -PI / 2 + 0.2, 226)
	local R, HOCH = 170, 210
	local function fluss(x: number, z: number): number
		local wx, wz = x + 22 * noise(x / 50, z / 50, 3), z + 22 * noise(x / 50, z / 50, 9)
		return abs(noise(wx / 105, wz / 105, 21.5))
	end
	return {
		weit = 440,
		hoehe = function(x, z, d)
			local wx, wz = x + 24 * noise(x / 70, z / 70, 3), z + 24 * noise(x / 70, z / 70, 9)
			local ufer = weich(0.03, 0.12, fluss(x, z))
			local nah = 2.4 * rausch(x, z, 1 / 24, 2, 1) + weich(16, 70, d) * (5 + 16 * grat(wx, wz, 1 / 70, 3, 2))
			local berg = weich(70, 240, d) * (grat(wx, wz, 1 / 170, 5, 4) * 175 + 8) * clamp(0.75 + noise(x / 260, z / 260, 5), 0.3, 1.2)
			local v = (nah + berg) * (0.12 + 0.88 * ufer) - 2.2 * (1 - ufer)
			-- der Vulkan: hohl geschwungener Kegel mit Krater
			local e = sqrt((x - vx) ^ 2 + (z - vz) ^ 2)
			if e < R * 1.5 then
				local k = HOCH * max(0, 1 - e / (R * 1.5)) ^ 1.7 * 1.25 + 9 * grat(x, z, 1 / 60, 3, 8) * weich(20, 60, e)
				if e < 34 then k = min(k, HOCH * 0.86 - 26 * (1 - weich(8, 34, e))) end
				v = max(v * weich(R * 0.7, R * 1.4, e), k)
			end
			return v + KANTE - weich(390, 440, d) * 220
		end,
		stoff = function(_h, steil, x, z)
			local e = sqrt((x - vx) ^ 2 + (z - vz) ^ 2)
			if e < R * 1.2 then
				if e < 26 then return M.CrackedLava end
				local w = math.atan2(z - vz, x - vx)
				local rinne = noise(math.cos(w) * 2.6, math.sin(w) * 2.6, 3 + e / 160)
				return if abs(rinne) < 0.05 + 0.03 * (1 - e / R) then M.CrackedLava else M.Sandstone
			end
			return if fluss(x, z) < 0.045 and steil < 0.9 then M.CrackedLava else M.Sandstone
		end,
		farben = { [M.Sandstone] = c(116, 88, 80), [M.CrackedLava] = c(232, 156, 74) }, -- Lava fast in ihrer eigenen Farbe: stärker getönt bekommt sie grüne Ränder
		frei = {},
		verdeckt = { Berg = true, Bergkappe = true, Vulkanhang = true, Lavastrom = true, Kraterglut = true, Schlackenhuegel = true, Glutriss = true, Rauchquelle = true },
	}
end

-- Hafen: Meer mit Wellen, Felsinseln, dahinter die Küste
function WELT.port(W, H)
	local frei: { Frei } = {}
	for _, s in { -1, 1 } do -- Pfeiler der Hängebrücke stehen im Wasser
		local x, z = ort(W, H, -PI / 2, 190)
		table.insert(frei, { x + s * 92, z, 26, -12 })
	end
	for i = 0, 2 do -- Windräder
		local x, z = ort(W, H, PI / 2 - 0.5 + i * 0.42, 110 + (i % 2) * 40)
		table.insert(frei, { x, z, 16, -12 })
	end
	return {
		weit = 440,
		wasser = -2.4,
		see = { c(20, 74, 96), 0, 0.6, 0.32, 9 },
		schattenlos = true, -- Schatten der Inseln lägen als dunkle Rechtecke auf dem Wasser
		hoehe = function(x, z, d)
			local k = noise(x / 88, z / 88, 31.5) + 0.3 * noise(x / 31, z / 31, 4)
			local insel = weich(118, 160, d) * weich(0.22, 0.52, k) * (26 + 44 * weich(120, 300, d) + 24 * noise(x / 24, z / 24, 7))
			local kueste = weich(215, 330, d) * (18 + 95 * (0.35 + grat(x + 20 * noise(x / 60, z / 60, 3), z, 1 / 210, 4, 4)) * clamp(0.6 + 1.1 * noise(x / 260, z / 260, 5), 0, 1.2))
			return -14 + 5 * rausch(x, z, 1 / 60, 2, 1) + insel + kueste - weich(390, 440, d) * 160
		end,
		stoff = function(h, steil, x, z)
			if h < 0.8 then return M.Sand end
			if steil > 1 + noise(x / 17, z / 17, 1) * 0.5 then return M.Rock end
			if h < 3 and steil < 0.6 then return M.Sand end
			return if noise(x / 31, z / 31, 4) > 0.1 then M.LeafyGrass else M.Grass
		end,
		farben = { [M.Rock] = c(112, 112, 108), [M.LeafyGrass] = c(104, 130, 72), [M.Grass] = c(108, 132, 70), [M.Sand] = c(190, 168, 126) },
		frei = frei,
		verdeckt = { Kuestenberg = true, Insel = true },
	}
end

-- Kirschgarten: sanfte Hügel, Seen, der große Schneeberg
function WELT.sakura(W, H)
	local fx, fz = ort(W, H, -PI / 2 + 0.27, 282)
	local R, HOCH = 300, 215
	local frei: { Frei } = {}
	for i = 0, 3 do -- das Dorf am Hang steht auf vier Terrassen
		local x, z = ort(W, H, PI / 2 - 0.5 + i * 0.23, 60 + (i % 2) * 16)
		table.insert(frei, { x, z, 13, 9 + (i % 3) * 5 })
	end
	return {
		weit = 470,
		wasser = -3,
		see = { c(70, 122, 140), 0, 0.7, 0.08, 5 },
		hoehe = function(x, z, d)
			local see = weich(0.08, 0.26, -noise(x / 150, z / 150, 41.5)) * weich(24, 60, d)
			local nah = 2 * rausch(x, z, 1 / 34, 2, 1) + weich(18, 80, d) * (5 + 22 * (0.5 + rausch(x, z, 1 / 80, 3, 2)))
			local berge = weich(170, 330, d) * (14 + 70 * grat(x + 16 * noise(x / 60, z / 60, 3), z, 1 / 190, 4, 4)) * clamp(0.7 + 0.9 * noise(x / 240, z / 240, 5), 0.2, 1.1)
			local v = (nah + berge) * (1 - see) - 9 * see
			local e = sqrt((x - fx) ^ 2 + (z - fz) ^ 2)
			if e < R then
				local w = math.atan2(z - fz, x - fx)
				local k = HOCH * max(0, 1 - e / R * (1 + 0.05 * noise(math.cos(w) * 5, math.sin(w) * 5, 3))) ^ 1.75 * 1.18
				if e < 26 then k = min(k, HOCH * 0.97 - 10 * (1 - weich(6, 26, e))) end
				v = max(v * weich(R * 0.55, R, e), k)
			end
			return v + KANTE - weich(420, 470, d) * 240
		end,
		stoff = function(h, steil, x, z)
			local e = sqrt((x - fx) ^ 2 + (z - fz) ^ 2)
			if e < R then
				local w = math.atan2(z - fz, x - fx)
				if h > 104 + 34 * noise(math.cos(w) * 6, math.sin(w) * 6, 8) + 10 * noise(x / 12, z / 12, 2) then return M.Snow end
				if h > 46 + 16 * noise(x / 24, z / 24, 5) then return M.Slate end
			end
			if h < KANTE then return M.Sand end
			if steil > 1.25 + noise(x / 17, z / 17, 1) * 0.5 then return M.Rock end
			return if noise(x / 31, z / 31, 4) > 0.12 then M.LeafyGrass else M.Grass
		end,
		farben = { [M.Rock] = c(118, 116, 116), [M.Slate] = c(96, 104, 128), [M.LeafyGrass] = c(122, 142, 78), [M.Grass] = c(120, 146, 76), [M.Sand] = c(196, 180, 140), [M.Snow] = c(244, 246, 252) },
		frei = frei,
		verdeckt = { ["Blauer Huegel"] = true, ["Gruener Huegel"] = true, Schneegipfel = true, Schneeberg = true },
	}
end

-- Mond: Staub mit Kratern, dahinter helle Gebirge
local function krater(x: number, z: number): number
	-- Krater in zwei Gittern: höchstens einer je Zelle, Ort und Größe kommen aus der Zellnummer
	local v = 0
	for stufe = 1, 2 do
		local g = if stufe == 1 then 118 else 52
		local ix, iz = floor(x / g), floor(z / g)
		for a = ix - 1, ix + 1 do
			for b = iz - 1, iz + 1 do
				local h = zufall(a, b, stufe)
				if h > 0.35 then
					local r = g * (0.18 + 0.2 * h)
					local e = sqrt((x - (a + 0.3 + 0.4 * zufall(a, b, stufe + 3)) * g) ^ 2 + (z - (b + 0.3 + 0.4 * zufall(a, b, stufe + 6)) * g) ^ 2) / r
					if e < 1 then
						v += r * (-0.22 * (1 - e * e) + 0.16 * e ^ 6)
					elseif e < 1.7 then
						v += r * 0.16 * (1 - weich(1, 1.7, e))
					end
				end
			end
		end
	end
	return v
end
function WELT.moon(W, H)
	local frei: { Frei } = {}
	for i = 0, 3 do -- Kuppeln der Station
		local x, z = ort(W, H, PI / 2 - 0.55 + i * 0.36, 26 + (i % 2) * 10)
		table.insert(frei, { x, z, 18, KANTE })
	end
	local rx, rz = ort(W, H, -PI / 2 + 0.35, 64) -- Startrampe
	table.insert(frei, { rx, rz, 30, KANTE })
	return {
		weit = 440,
		hoehe = function(x, z, d)
			local nah = 1.6 * rausch(x, z, 1 / 30, 2, 1) + weich(22, 70, d) * (3 + krater(x, z) * weich(28, 90, d))
			local berg = weich(120, 300, d) * grat(x + 18 * noise(x / 60, z / 60, 3), z, 1 / 240, 4, 4) * 165 * clamp(0.62 + 1.2 * noise(x / 280, z / 280, 5), 0.12, 1.25)
			return nah + berg + KANTE - weich(395, 440, d) * 220
		end,
		stoff = function(_h, steil, x, z)
			return if steil > 1.05 + noise(x / 17, z / 17, 1) * 0.3 then M.Slate else M.Sand
		end,
		farben = { [M.Sand] = c(150, 152, 160), [M.Slate] = c(146, 150, 162) },
		frei = frei,
		verdeckt = { Berg = true, Bergkappe = true, Mondhuegel = true, Erde = true, Wolken = true, Erdteil = true },
	}
end

-- Höhle: ringsum Felswände, darüber eine Decke mit Tropfsteinen und Öffnungen zum Sternenhimmel
function WELT.cave(W, H)
	local kx, kz = ort(W, H, -PI / 2 + 0.3, 80)
	return {
		weit = 230,
		schattenlos = true, -- sonst läge die ganze Karte im Schatten der Decke
		hoehe = function(x, z, d)
			local wx, wz = x + 16 * noise(x / 40, z / 40, 3), z + 16 * noise(x / 40, z / 40, 9)
			local nah = 2.4 * rausch(x, z, 1 / 26, 2, 1) + weich(20, 70, d) * (3 + 12 * grat(wx, wz, 1 / 60, 3, 2))
			local wand = weich(78, 150, d + 26 * noise(x / 46, z / 46, 12)) * (112 + 30 * noise(x / 60, z / 60, 7)) + weich(60, 150, d) * 20 * grat(wx, wz, 1 / 44, 3, 4)
			return nah + wand + KANTE
		end,
		stoff = function() return M.Rock end,
		decke = function(x: number, z: number, d: number): number?
			local grenze = 0.02 + 0.14 * weich(W * 0.13, W * 0.67, sqrt(x * x + (z * W / H * 0.84) ^ 2)) -- über der Mitte ist sie öfter offen
			local loch = noise(x / 96 + 4.3, z / 78, 51.5)
			if loch > grenze then return nil end
			local rand = 1 - weich(grenze - 0.16, grenze, loch)
			local zapfen = max(0, noise(x / 13.7, z / 13.7, 61.5) - 0.12) ^ 1.5 * 150 * (0.35 + max(0, 0.5 + noise(x / 40, z / 40, 6)))
			return 96 + 20 * noise(x / 46, z / 46, 8) - 26 * weich(40, 130, d) - zapfen * rand + 12 * (1 - rand)
		end,
		-- Die Höhlenwand ist in Lagen gewachsen: dunkle und helle Bänder, schräg, gewellt und ungleich dick, enger als an den Bergen draußen
		schicht = function(y: number, st: Enum.Material, x: number, z: number): Enum.Material
			local b = (y + 0.2 * x - 0.08 * z + 7 * noise(x / 52, z / 52, 5) + 4 * noise(x / 17, y / 30, z / 17)) % 67
			return if b < 12 or b > 33 and b < 37 then M.Basalt elseif b > 20 and b < 24 or b > 46 and b < 58 then M.Limestone else st
		end,
		farben = { [M.Rock] = c(112, 92, 146), [M.Basalt] = c(74, 60, 104), [M.Limestone] = c(158, 134, 184) },
		frei = { { kx, kz, 30, KANTE } },
		verdeckt = { Berg = true, Bergkappe = true },
	}
end

-- Städte: Das Gelände beginnt erst hinter den letzten Häusern
local function hinterland(hoch: number, zackig: boolean, farben: { [Enum.Material]: Color3 }, fels: number): Land
	return {
		weit = 480,
		platte = true,
		hoehe = function(x, z, d)
			if d < 296 then return -9 end
			local v = if zackig then grat(x + 20 * noise(x / 70, z / 70, 3), z, 1 / 200, 5, 4) * hoch else (0.3 + 0.7 * (0.5 + rausch(x, z, 1 / 120, 4, 6))) * hoch * 0.8
			return weich(296, 400, d) * (v + 12) * clamp(0.8 + 0.8 * noise(x / 260, z / 260, 5), 0.35, 1.2) - 6 - weich(430, 480, d) * 220
		end,
		stoff = function(_h, steil, x, z)
			if steil > fels + noise(x / 17, z / 17, 1) * 0.5 then return M.Rock end
			return if noise(x / 31, z / 31, 4) > 0.05 then M.LeafyGrass else M.Grass
		end,
		farben = farben,
		frei = {},
		verdeckt = { Stadthuegel = true },
	}
end
function WELT.roof() return hinterland(120, false, { [M.Rock] = c(122, 118, 112), [M.LeafyGrass] = c(104, 128, 84), [M.Grass] = c(116, 138, 88) }, 1.3) end
function WELT.hall() return hinterland(150, true, { [M.Rock] = c(84, 88, 106), [M.LeafyGrass] = c(60, 70, 66), [M.Grass] = c(64, 72, 70) }, 0.9) end
function WELT.zmb() return hinterland(140, true, { [M.Rock] = c(70, 72, 76), [M.LeafyGrass] = c(54, 60, 48), [M.Grass] = c(58, 62, 50) }, 0.9) end

-- Fels in Schichten: dunklere und hellere Bänder ziehen leicht schräg durch die Berge, statt einer Farbe vom Fuß bis zum Gipfel. Kostet kein einziges Teil,
-- nur eine andere Wahl des Materials. Farben: Rock, Basalt und Limestone nehmen in echtem Roblox warme Töne falsch an (blau, rosa, gelb; am 30.12.2026 im
-- Studio nebeneinander angesehen), Ground, Sand und Sandstone richtig. Darum sind die Bänder aus Ground und Sand. Welche Welt welche Bänder hat: { dunkles Band, helles Band }; Wüste und Höhle haben ihre eigenen (schicht oben)
local BAENDER: { [string]: { Color3 } } = {
	ice = { c(84, 96, 118), c(120, 132, 150) },
	temple = { c(96, 100, 92), c(132, 130, 118) },
	lava = { c(96, 74, 70), c(132, 102, 90) },
	port = { c(94, 96, 96), c(130, 126, 114) },
	sakura = { c(100, 100, 104), c(136, 130, 122) },
	roof = { c(104, 102, 100), c(140, 132, 120) },
	hall = { c(74, 78, 96), c(98, 100, 114) },
	zmb = { c(60, 62, 68), c(84, 84, 84) },
}
local function geschichtet(st: Enum.Material, y: number, x: number, z: number, hell: boolean): Enum.Material
	if st ~= M.Rock and st ~= M.Sandstone then return st end
	local b = (y + 0.12 * x + 5 * noise(x / 46, z / 46, 5)) % 34
	return if b < 7 then M.Ground elseif hell and b > 18 and b < 25 then M.Sand else st
end

G.WELT = WELT

-- Beschreibung einer Welt für eine Karte der Größe W × H; nil = diese Welt hat kein Gelände (Neonstadt: dort stehen überall Türme)
function G.land(welt: string, W: number, H: number): Land?
	local bau = WELT[welt]
	local L = if bau then bau(W, H) else nil
	local f = BAENDER[welt]
	if L and f and not L.schicht then
		local hell = L.farben[M.Sand] == nil -- Hafen und Kirschgarten haben Strand: Der behält seine Farbe, dort gibt es nur die dunklen Bänder
		L.farben[M.Ground] = f[1]
		if hell then L.farben[M.Sand] = f[2] end
		L.schicht = function(y: number, st: Enum.Material, x: number, z: number): Enum.Material return geschichtet(st, y, x, z, hell) end
	end
	return L
end

-- Ein Tal in den Bergen, durch das eine tiefe Sonne auf das Feld scheint. tal = { Richtung in Grad (0 = +X, 90 = +Z), halbe Breite in Grad,
-- so hoch darf der Berg darin stehen (Winkel über der Mauer) } – an den Rändern steigt es sanft wieder an
function G.tal(L: Land, W: number, H: number, tal: { number })
	local alt = L.hoehe
	local mitte, breit, steil = math.rad(tal[1]), math.rad(tal[2]), math.tan(math.rad(tal[3]))
	local cx, cz = math.cos(mitte), math.sin(mitte)
	local innen, aussen = math.cos(breit), math.cos(breit + math.rad(12))
	L.hoehe = function(x: number, z: number, d: number): number
		local v = alt(x, z, d)
		local c = (x * cx + z * cz) / max(1, sqrt(x * x + z * z))
		if c <= aussen then return v end
		local grenze = 4 + d * steil
		if v <= grenze then return v end
		-- darüber bleibt ein Zehntel der Form stehen, sonst wäre der Talboden glatt wie gewalzt
		return v + (grenze + (v - grenze) * 0.1 - v) * weich(aussen, innen, c)
	end
end

-- Höhe des Geländes an einem Punkt (auch für Bäume und Kristalle, die Ferne.luau darauf stellt)
function G.hoehe(L: Land, W: number, H: number, x: number, z: number): number
	local dx, dz = max(abs(x) - W / 2, 0), max(abs(z) - H / 2, 0)
	local d = sqrt(dx * dx + dz * dz)
	if d < 1 then return -9 end
	local v = L.hoehe(x, z, d)
	-- ebene Plätze: Auf jedem gilt genau seine Höhe, dazwischen (vier Terrassen am Hang) mischen sie sich nach Nähe
	local nah, summe, gewicht = 0, 0, 0
	for _, f in L.frei do
		local e = sqrt((x - f[1]) ^ 2 + (z - f[2]) ^ 2)
		if e < f[3] + 30 then
			local w = 1 - weich(f[3], f[3] + 30, e)
			local g = w * w / (1.0001 - w)
			nah = max(nah, w)
			summe += g * f[4]
			gewicht += g
		end
	end
	if gewicht > 0 then v = v * (1 - nah) + summe / gewicht * nah end
	if d < 9 then v = min(v, -4 + weich(3, 9, d) * 2.6) end -- an der Mauer schaut nichts herein
	return v
end

-- ---------------------------------------------------------------------------------------------------------
-- Bauen
-- ---------------------------------------------------------------------------------------------------------

-- Die beiden Tafeln für WriteVoxels werden je Kachelhöhe einmal angelegt und immer wieder gefüllt (kein Müll für die Speicherbereinigung)
type Tafel = { stoffe: { { { Enum.Material } } }, voll: { { { number } } } }
local tafeln: { [number]: Tafel } = setmetatable({}, { __mode = "v" }) :: any -- schwach: Nach dem Bau gibt Roblox den Speicher frei (bis 27 MB)
local function tafel(ny: number): Tafel
	local t = tafeln[ny]
	if t then return t end
	local stoffe, voll = table.create(FELD), table.create(FELD)
	for i = 1, FELD do
		local s, v = table.create(ny), table.create(ny)
		for y = 1, ny do
			s[y], v[y] = table.create(FELD, M.Air), table.create(FELD, 0)
		end
		stoffe[i], voll[i] = s, v
	end
	t = { stoffe = stoffe :: any, voll = voll :: any }
	tafeln[ny] = t
	return t
end

G.kacheln, G.zellen = 0, 0 -- beim letzten Bau geschrieben (für die Prüfung)

-- Baut das Gelände. weiter() wird nach jeder Kachel gefragt: Es darf warten (nächstes Bild) und bricht mit false ab. Gibt true zurück, wenn alles steht.
function G.bauen(L: Land, W: number, H: number, weiter: () -> boolean): boolean
	local T = workspace.Terrain
	for m, f in L.farben do T:SetMaterialColor(m, f) end
	local see = L.see
	if see then T.WaterColor, T.WaterTransparency, T.WaterReflectance, T.WaterWaveSize, T.WaterWaveSpeed = see[1], see[2], see[3], see[4], see[5] end
	G.kacheln, G.zellen = 0, 0
	local RX, RZ = ceil((W / 2 + L.weit) / 64), ceil((H / 2 + L.weit) / 64)
	local n2 = FELD + 2 -- eine Zelle Rand ringsum, für die Steigung
	local h, ab = table.create(n2 * n2, 0), table.create(n2 * n2, 0)
	local nass, schicht, decke = L.wasser, L.schicht, L.decke
	local unten = if L.platte then -1 else -12 -- Kacheln, die ganz darunter liegen, sieht niemand
	-- von innen nach außen: Was man zuerst sieht, steht zuerst
	local liste: { { number } } = {}
	for kx = -RX, RX - 1 do
		for kz = -RZ, RZ - 1 do
			local x0, z0 = kx * 64, kz * 64
			local fx, fz = abs(x0 + 32) + 32 - (W / 2 + 6), abs(z0 + 32) + 32 - (H / 2 + 6)
			local nx, nz = max(abs(x0 + 32) - 32 - W / 2, 0), max(abs(z0 + 32) - 32 - H / 2, 0)
			local d = sqrt(nx * nx + nz * nz)
			if (fx > 0 or fz > 0) and d < L.weit then table.insert(liste, { x0, z0, d }) end
		end
	end
	table.sort(liste, function(a: { number }, b: { number }): boolean
		if a[3] ~= b[3] then return a[3] < b[3] end
		if a[1] ~= b[1] then return a[1] < b[1] end
		return a[2] < b[2]
	end)
	for _, k in liste do
		local x0, z0 = k[1], k[2]
		local lo, hi = 1e9, -1e9
		for i = 0, n2 - 1 do
			local x = x0 + (i - 0.5) * ZELLE
			local dx = max(abs(x) - W / 2, 0)
			for j = 0, n2 - 1 do
				local z = z0 + (j - 0.5) * ZELLE
				local dz = max(abs(z) - H / 2, 0)
				local v = G.hoehe(L, W, H, x, z)
				local p = i * n2 + j + 1
				h[p], ab[p] = v, sqrt(dx * dx + dz * dz)
				if v < lo then lo = v end
				if v > hi then hi = v end
			end
			if not weiter() then return false end -- nach jeder Reihe: Eine ganze Kachel dauert am Handy 10 bis 40 ms
		end
		if hi > unten or nass then -- auch über tiefem Meeresboden steht Wasser
			local y0 = max(TIEF, floor((lo - 10) / ZELLE) * ZELLE)
			local y1 = (ceil((max(hi + 4, nass or -99)) / ZELLE) + 1) * ZELLE
			local ny = (y1 - y0) / ZELLE
			local t = tafel(ny)
			for i = 1, FELD do
				local sx, vx = t.stoffe[i], t.voll[i]
				for j = 1, FELD do
					local p = i * n2 + j + 1
					local v = h[p]
					local gx, gz = (h[p + n2] - h[p - n2]) / (2 * ZELLE), (h[p + 1] - h[p - 1]) / (2 * ZELLE)
					local steil = sqrt(gx * gx + gz * gz)
					local x, z = x0 + (i - 0.5) * ZELLE, z0 + (j - 0.5) * ZELLE
					local st = L.stoff(v, steil, x, z, ab[p])
					local s = min(steil, STEIL)
					local kipp = 1 / (ZELLE * sqrt(1 + s * s))
					for y = 1, ny do
						local yc = y0 + (y - 0.5) * ZELLE
						local o = 0.5 + (v - yc) * kipp
						if o > 0.02 then
							sx[y][j] = if schicht then schicht(yc, st, x, z) else st
							vx[y][j] = if o > 1 then 1 else o
						elseif nass and yc < nass then
							sx[y][j], vx[y][j] = M.Water, 1
						else
							sx[y][j], vx[y][j] = M.Air, 0
						end
					end
				end
				if not weiter() then return false end
			end
			if y0 > TIEF then T:FillBlock(CFrame.new(x0 + 32, (y0 + TIEF) / 2, z0 + 32), Vector3.new(64, y0 - TIEF, 64), L.stoff(lo, 0, x0, z0, 99)) end
			T:WriteVoxels(Region3.new(Vector3.new(x0, y0, z0), Vector3.new(x0 + 64, y1, z0 + 64)), ZELLE, t.stoffe :: any, t.voll :: any)
			G.kacheln += 1
			G.zellen += ny * FELD * FELD
		end
		if not weiter() then return false end
	end
	if not decke then return true end
	-- Höhlendecke: eine zweite Schicht, 14 Studs dick; wo schon Fels steht, bleibt er
	local DX, DZ = ceil((W / 2 + 170) / 64), ceil((H / 2 + 170) / 64)
	local u: { number | false } = table.create(FELD * FELD, false :: any)
	for kx = -DX, DX - 1 do
		for kz = -DZ, DZ - 1 do
			local x0, z0 = kx * 64, kz * 64
			local lo = 1e9
			for i = 1, FELD do
				for j = 1, FELD do
					local x, z = x0 + (i - 0.5) * ZELLE, z0 + (j - 0.5) * ZELLE
					local dx, dz = max(abs(x) - W / 2, 0), max(abs(z) - H / 2, 0)
					local v = decke(x, z, sqrt(dx * dx + dz * dz))
					u[(i - 1) * FELD + j] = v or false
					if v and v < lo then lo = v end
				end
				if not weiter() then return false end
			end
			if lo < 1e8 then
				local y0, y1 = floor((lo - 4) / ZELLE) * ZELLE, 132
				local ny = (y1 - y0) / ZELLE
				local r = Region3.new(Vector3.new(x0, y0, z0), Vector3.new(x0 + 64, y1, z0 + 64))
				local alt, altVoll = T:ReadVoxels(r, ZELLE)
				local t = tafel(ny)
				for i = 1, FELD do
					local sx, vx, ax, wx = t.stoffe[i], t.voll[i], (alt :: any)[i], (altVoll :: any)[i]
					for j = 1, FELD do
						local v = u[(i - 1) * FELD + j]
						for y = 1, ny do
							local yc = y0 + (y - 0.5) * ZELLE
							local o = if v then min(0.5 + (yc - v) / ZELLE, 0.5 + (v + 14 - yc) / ZELLE) else 0
							local a = wx[y][j]
							if o > 0.02 and o > a then
								sx[y][j], vx[y][j] = M.Rock, min(1, o)
							else
								sx[y][j], vx[y][j] = ax[y][j], a
							end
						end
					end
				end
				T:WriteVoxels(r, ZELLE, t.stoffe :: any, t.voll :: any)
				G.kacheln += 1
				G.zellen += ny * FELD * FELD
			end
			if not weiter() then return false end
		end
	end
	return true
end

function G.weg()
	workspace.Terrain:Clear()
end

return G
