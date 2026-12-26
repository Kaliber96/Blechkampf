--!strict
-- Portalkrone: das Wahrzeichen der Spielart, zwölf große Teile rings um den Riss. An der Krone erkennt man ein Portal schon am Umriss, auch ohne Farbe:
--   dm zerfetzte Klingen · tdm zwei Heere aus Panzerplatten · gg stehende Patronen · bz lange Eisnadeln · kl schwebende Kristallspeere · rk Triebwerke und Flossen · zm Rippen, die sich schließen
local PM = require(game:GetService("ReplicatedStorage").Shared.Portalmass)
local K = {}
local rgb, V = Color3.fromRGB, Vector3.new
local M = Enum.Material
local BLOCK, KEIL, WALZE = Enum.PartType.Block, Enum.PartType.Wedge, Enum.PartType.Cylinder


-- p: Mitte · h: Längsrichtung (nach außen) · g: Dicke (vorn–hinten), Länge, Breite · k: wie weit es bei einem Schlag ausweicht
export type Zacke = { p: Vector3, h: Vector3, g: Vector3, form: Enum.PartType, f: Color3, m: Enum.Material, glanz: number?, durch: number?, um: boolean?, dreh: number?, k: number? }

-- Stelle am Rand: u 0 = links unten … 0,5 = Spitze … 1 = rechts unten. weg: so weit außen, lehne: Neigung in der Ebene
local function am(u: number, weg: number, lehne: number): (Vector3, Vector3)
	local n = #PM.UMRISS
	local s = if u > 0.5 then 1 else -1
	local t = (if u > 0.5 then 1 - u else u) * 2 * (n - 1) + 1
	local i = math.clamp(math.floor(t), 1, n - 1)
	local c = if s < 0 then 2 else 3
	local a, b = PM.UMRISS[i], PM.UMRISS[i + 1]
	local f = t - i
	-- Richtung aus dem Großen und Ganzen, nicht vom einzelnen Zacken: sonst stünde alles kreuz und quer
	local x, y = a[c] + (b[c] - a[c]) * f, a[1] + (b[1] - a[1]) * f
	local w = math.atan2(y - 9.5, (x - 0.2) * 1.7) + lehne
	local h = V(math.cos(w), math.sin(w), 0)
	return V(x, y, 0) + h * weg, h
end
local function z(i: number, a: number, b: number): number -- fester Zufall
	return a + (b - a) * (math.sin(i * 127.1 + 3.7) * 43758.5453 % 1)
end

local ALLE: { [string]: (i: number) -> Zacke } = {
	dm = function(i)
		local lang = z(i, 4.2, 7.4) * (if i == 6 or i == 7 then 0.62 else 1)
		local p, h = am(0.19 + (i - 0.5) / 12 * 0.62, 2.6 + lang * 0.5, z(i + 9, -0.3, 0.3))
		return { p = p + V(0, 0, z(i + 4, -1.1, 1.1)), h = h, g = V(z(i + 2, 0.5, 1), lang, z(i + 3, 1.4, 2.5)), form = KEIL, um = i % 2 == 0, f = if i % 3 == 0 then rgb(190, 34, 40) elseif i % 3 == 1 then rgb(150, 142, 146) else rgb(84, 74, 80),
			m = if i % 3 == 2 then M.CorrodedMetal else M.Metal, k = 1.3 }
	end,
	tdm = function(i)
		local links = i <= 6
		local n = (i - 1) % 6
		local u = 0.2 + n * 0.052
		local p, h = am(if links then u else 1 - u, 4.3 + (n % 2) * 1.5, 0)
		local horn = n % 2 == 1
		return { p = p, h = h, g = if horn then V(1.5, 5.4, 2.2) else V(3.6, 2.6, 3), form = if horn then KEIL else BLOCK, um = links, f = if links then (if horn then rgb(255, 84, 74) else rgb(196, 30, 36)) else (if horn then rgb(92, 150, 255) else rgb(28, 74, 214)), m = M.Metal, glanz = 0.08, k = 1.6 }
	end,
	gg = function(i) -- Hülse und Geschoss
		local n = (i - 1) // 2
		local u = ({ 0.26, 0.34, 0.42, 0.58, 0.66, 0.74 })[n + 1]
		local lang = ({ 5.2, 4.6, 3.8, 3.8, 4.6, 5.2 })[n + 1]
		local kugel = i % 2 == 0
		local p, h = am(u, 3.4 + (if kugel then lang + 0.3 else lang * 0.5), 0)
		return { p = p, h = h, g = if kugel then V(1.7, 2, 1.7) else V(2.2, lang, 2.2), form = WALZE, f = if kugel then rgb(206, 104, 58) else rgb(236, 184, 74), m = M.Metal, glanz = 0.22, k = 1.2 }
	end,
	bz = function(i)
		local lang = ({ 5, 8, 6, 9, 6.4, 4.4, 4.8, 6, 8.6, 5.6, 7.8, 4.6 })[i]
		local p, h = am(0.16 + (i - 0.5) / 12 * 0.68, 2 + lang * 0.5, z(i, -0.22, 0.22))
		return { p = p + V(0, 0, z(i + 5, -1.2, 1.2)), h = h, g = V(1.2, lang, z(i + 1, 1, 1.7)), form = KEIL, um = i % 2 == 0, dreh = z(i + 8, -0.5, 0.5), f = if i % 3 == 0 then rgb(226, 244, 255) else rgb(142, 206, 250), m = if i % 2 == 0 then M.Ice else M.Glass, glanz = 0.12, durch = if i % 2 == 0 then 0 else 0.15, k = 0.8 }
	end,
	kl = function(i) -- je zwei Keile Rücken an Rücken sind ein Speer; er schwebt frei
		local n = (i - 1) // 2
		local u = ({ 0.24, 0.33, 0.43, 0.58, 0.67, 0.76 })[n + 1]
		local lang = ({ 7, 7.6, 4.8, 4.4, 8.4, 6.6 })[n + 1]
		local s = if i % 2 == 0 then 1 else -1
		local p, h = am(u, 4.4 + lang * 0.5, 0)
		local quer = V(-h.Y, h.X, 0)
		return { p = p + quer * (0.66 * s), h = h, g = V(1.9, lang, 1.35), form = KEIL, um = s > 0, f = if s > 0 then rgb(186, 110, 255) else rgb(104, 44, 190), m = M.SmoothPlastic, glanz = 0.16, k = 2 }
	end,
	rk = function(i)
		if i <= 8 then -- vier Triebwerke: Blechmantel und glühender Schlund
			local n = (i - 1) // 2
			local p, h = am(({ 0.25, 0.41, 0.59, 0.75 })[n + 1], 5, 0)
			local glut = i % 2 == 0
			return { p = p + h * (if glut then 0.14 else 0), h = h, g = if glut then V(2.1, 4, 2.1) else V(3, 3.8, 3), form = WALZE, f = if glut then rgb(255, 150, 50) else rgb(150, 152, 162), m = if glut then M.Neon else M.DiamondPlate, k = 1 }
		end
		local p, h = am(({ 0.2, 0.33, 0.67, 0.8 })[i - 8], 5.4, 0)
		return { p = p, h = h, g = V(0.8, 5, 3.2), form = KEIL, um = i <= 10, f = rgb(240, 96, 30), m = M.Metal, k = 1.4 }
	end,
	zm = function(i) -- vier Rippen aus drei Gliedern: setzen außen an und krümmen sich über die Öffnung
		local n, j = (i - 1) // 3, (i - 1) % 3
		local u = ({ 0.2, 0.36, 0.64, 0.8 })[n + 1]
		local s = if u < 0.5 then 1 else -1
		local p, h = am(u, 3.6, 0)
		local w = math.atan2(h.Y, h.X)
		for g = 0, j do -- jedes Glied knickt weiter nach innen
			local lang = ({ 4.6, 3.6, 3 })[g + 1]
			w += s * ({ -1.05, -0.75, -0.6 })[g + 1]
			local d = V(math.cos(w), math.sin(w), 0)
			if g == j then
				local knochen = if j == 1 then rgb(214, 216, 172) else rgb(190, 192, 146)
				return { p = p + d * lang * 0.5, h = d, g = ({ V(1.9, lang + 0.7, 1.8), V(1.5, lang + 0.5, 1.35), V(1, lang, 1) })[j + 1], form = if j == 2 then KEIL else BLOCK, um = s > 0, f = knochen, m = M.Slate, k = 0.7 }
			end
			p += d * lang * 0.9
		end
		error("unmöglich")
	end,
}

-- Reihenfolge, falls es weniger sein sollen („Mittel“ 8, „Niedrig“ 4): zuerst die, die den Umriss prägen, links und rechts gleich viele
K.FOLGE = {
	dm = { 5, 8, 3, 10, 6, 1, 12, 7, 2, 11, 4, 9 }, tdm = { 4, 10, 6, 12, 2, 8, 3, 9, 5, 11, 1, 7 }, gg = { 5, 6, 7, 8, 3, 4, 9, 10, 1, 2, 11, 12 }, bz = { 4, 10, 2, 6, 8, 12, 1, 7, 3, 5, 9, 11 },
	kl = { 5, 6, 7, 8, 3, 4, 9, 10, 1, 2, 11, 12 }, rk = { 3, 4, 5, 6, 1, 2, 7, 8, 9, 10, 11, 12 }, zm = { 4, 5, 7, 8, 6, 9, 1, 10, 2, 11, 3, 12 },
} :: { [string]: { number } }
-- alle zwölf für eine Spielart (jede zeichnet ihre eigene Zahl gleich vieler Teile: so tauscht man die Form, ohne neu zu bauen)
function K.zacke(modus: string?, i: number): Zacke
	local m = if modus and ALLE[modus] then modus else "dm"
	return ALLE[m](K.FOLGE[m][i])
end
-- Lage im Raum des Portals: Y läuft die Länge entlang
function K.lage(q: Zacke): CFrame
	local h = q.h.Unit
	local quer = h:Cross(V(0, 0, 1)).Unit
	if q.form == WALZE then return CFrame.fromMatrix(q.p, h, quer) end -- Walzen liegen längs ihrer X-Achse
	local cf = CFrame.fromMatrix(q.p, h:Cross(if q.um then quer else -quer), h, if q.um then quer else -quer)
	return cf * CFrame.Angles(0, q.dreh or 0, 0)
end
function K.groesse(q: Zacke): Vector3
	return if q.form == WALZE then V(q.g.Y, q.g.X, q.g.Z) else q.g
end
K.ALLE = ALLE
K.am = am
return K
