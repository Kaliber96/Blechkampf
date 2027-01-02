--!strict
-- Kleine Spielereien an den Wänden: Dinge, die sich bewegen, klingen und antworten, wenn man darauf schießt oder sie benutzt. Hier stehen nur Formen und Zahlen.
-- Aufgehängt werden sie von server/Spielereien.luau, gebaut und bewegt auf jedem Rechner von client/Spielereibild.luau.
-- Kein Vorteil im Kampf: Alles bleibt höchstens 0,6 Studs vor der Wand (auch in Bewegung), niemand stößt daran, kein Schuss bleibt daran hängen, es gibt nichts zu verdienen.
-- Maße: x nach rechts, y nach oben, z aus der Wand heraus (0 = Wand). Die Mitte des Brettes ist 0/0.
local S = {}

export type Teil = {
	g: string, -- bewegliche Gruppe („“ = fest)
	f: string, -- B Block, S Scheibe (rund, von vorn), H stehende Walze, Q liegende Walze, K Kugel, W Keil
	x: number, y: number, z: number, b: number, h: number, t: number,
	c: Color3, m: Enum.Material,
	r: number?, -- Drehung in der Wand (Grad)
	fein: boolean?, -- nur auf „Hoch“ und „Mittel“
	l: string?, hell: Color3?, -- leuchtet mit der Feder l bis zu dieser Farbe
	weg: boolean?, -- in Ruhe unsichtbar
}
export type Gruppe = { n: string, x: number, y: number, z: number, an: string? } -- Drehpunkt; an: hängt an dieser Gruppe
export type Form = { teile: { Teil }, gruppen: { Gruppe } }
export type Art = {
	b: number, h: number, y: number, -- Brett: Breite, Höhe, Mitte über dem Boden
	selten: boolean?,
	brett: { { any } }, -- Farbe und Stoff des Brettes, mehrere zur Wahl
	bauen: (w: Werk, nr: number) -> (),
}
export type Werk = {
	teil: (g: string, f: string, x: number, y: number, z: number, b: number, h: number, t: number, c: Color3, m: Enum.Material?, mehr: { [string]: any }?) -> (),
	gruppe: (n: string, x: number, y: number, z: number, an: string?) -> (),
}

S.TIEF = 0.6 -- weiter ragt nichts von der Wand ab, auch nicht in Bewegung
S.BRETT = 0.06 -- so dick ist das Brett
S.NAH = 7 -- so nah muss man zum Benutzen stehen (Studs)
S.NAH_SERVER = 10 -- der Server lässt etwas Spielraum für die Leitung
S.TAKT_SPIELER = 0.5 -- so oft darf ein Spieler etwas benutzen (Sekunden)
S.TAKT_DING = 0.8 -- so oft geht dasselbe Ding

local rgb = Color3.fromRGB
local GLATT, METALL, HOLZ, NEON, STOFF = Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Wood, Enum.Material.Neon, Enum.Material.Leather
local SCHWARZ, DUNKEL, STAHL, HELL, WEISS = rgb(20, 22, 28), rgb(44, 49, 60), rgb(112, 120, 134), rgb(186, 192, 202), rgb(240, 238, 230)
local ROT, BLAU, GRUEN, GELB, ORANGE = rgb(196, 54, 46), rgb(52, 104, 178), rgb(66, 140, 84), rgb(236, 188, 62), rgb(226, 120, 44)
local MESSING, BRONZE, CREME, BRAUN, BRAUN2 = rgb(206, 158, 66), rgb(168, 108, 54), rgb(238, 224, 190), rgb(126, 82, 48), rgb(82, 54, 34)
local LEUCHT, EIS = rgb(255, 222, 140), rgb(120, 220, 255)
local FEIN = { fein = true }
local BUNT = { ROT, GELB, BLAU, GRUEN, ORANGE, rgb(150, 90, 190) }
S.BUNT = BUNT
local function wahl(l: { any }, nr: number): any return l[nr % #l + 1] end

local A: { [string]: Art } = {}
S.ARTEN = A

-- ---------- Schwingen und Läuten ----------
A.boxsack = { b = 3.2, h = 4.8, y = 3.3, brett = { { BRAUN2, HOLZ }, { rgb(66, 72, 84), METALL } }, bauen = function(w: Werk, nr: number)
	local f = wahl({ ROT, BLAU, rgb(150, 90, 48) }, nr)
	w.gruppe("kette", 0, 2.1, 0.3)
	w.gruppe("sack", 0, 1.45, 0.3, "kette")
	w.teil("", "B", 0, 2.2, 0.27, 1.5, 0.2, 0.4, STAHL, METALL)
	w.teil("", "S", -0.6, 2.2, 0.49, 0.14, 0.14, 0.05, HELL, METALL, FEIN)
	w.teil("", "S", 0.6, 2.2, 0.49, 0.14, 0.14, 0.05, HELL, METALL, FEIN)
	w.teil("", "B", 0, -2.28, 0.09, 3, 0.12, 0.06, STAHL, METALL, FEIN)
	w.teil("kette", "B", 0, 1.8, 0.3, 0.09, 0.7, 0.09, HELL, METALL)
	for i = 0, 2 do w.teil("kette", "S", 0, 2.02 - i * 0.22, 0.3, 0.2, 0.2, 0.13, STAHL, METALL, FEIN) end
	w.teil("sack", "B", 0, 1.38, 0.3, 0.7, 0.16, 0.36, DUNKEL, METALL)
	w.teil("sack", "B", 0, -0.15, 0.3, 0.86, 2.9, 0.44, f, STOFF)
	w.teil("sack", "B", -0.5, -0.15, 0.29, 0.2, 2.82, 0.3, f:Lerp(SCHWARZ, 0.12), STOFF)
	w.teil("sack", "B", 0.5, -0.15, 0.29, 0.2, 2.82, 0.3, f:Lerp(SCHWARZ, 0.12), STOFF)
	w.teil("sack", "B", 0, 0.98, 0.3, 1.24, 0.3, 0.47, CREME, STOFF, FEIN)
	w.teil("sack", "B", 0, -1.3, 0.3, 1.24, 0.3, 0.47, CREME, STOFF, FEIN)
	w.teil("sack", "S", -0.2, 0.25, 0.53, 0.2, 0.2, 0.03, SCHWARZ, GLATT, FEIN)
	w.teil("sack", "S", 0.2, 0.25, 0.53, 0.2, 0.2, 0.03, SCHWARZ, GLATT, FEIN)
	w.teil("sack", "B", 0, -0.1, 0.53, 0.44, 0.08, 0.03, SCHWARZ, GLATT, { fein = true, r = 8 })
	w.teil("sack", "B", 0.3, -0.6, 0.53, 0.34, 0.34, 0.03, f:Lerp(WEISS, 0.2), STOFF, { fein = true, r = 12 })
end }

local function glockenLeib(w: Werk, g: string, y: number, c: Color3)
	w.teil(g, "S", 0, y - 0.3, 0.3, 0.92, 0.92, 0.4, c, METALL) -- runde Schulter
	w.teil(g, "B", 0, y - 0.68, 0.3, 0.92, 0.8, 0.4, c, METALL)
	for _, v in { -1, 1 } do w.teil(g, "B", 0.42 * v, y - 0.76, 0.3, 0.3, 0.82, 0.41, c, METALL, { r = 14 * v, fein = true }) end -- nach unten weiter
	w.teil(g, "B", 0, y - 1.16, 0.3, 1.42, 0.2, 0.48, c:Lerp(SCHWARZ, 0.1), METALL)
	w.teil(g, "B", -0.2, y - 0.6, 0.51, 0.1, 0.86, 0.03, c:Lerp(WEISS, 0.5), METALL, FEIN)
	w.teil(g, "B", 0, y - 0.62, 0.51, 0.98, 0.07, 0.03, c:Lerp(SCHWARZ, 0.35), METALL, FEIN)
end
A.glocke = { b = 2.8, h = 3.2, y = 4.7, brett = { { BRAUN, HOLZ }, { rgb(44, 70, 96), HOLZ } }, bauen = function(w: Werk)
	w.gruppe("glocke", 0, 1.1, 0.3)
	w.gruppe("kloeppel", 0, 0.75, 0.3, "glocke")
	w.teil("", "B", 0, 1.2, 0.26, 1.9, 0.18, 0.4, STAHL, METALL)
	w.teil("", "B", -0.86, 0.95, 0.2, 0.16, 0.7, 0.26, STAHL, METALL, FEIN)
	w.teil("", "B", 0.86, 0.95, 0.2, 0.16, 0.7, 0.26, STAHL, METALL, FEIN)
	w.teil("", "B", 0, -1.48, 0.1, 2.6, 0.1, 0.08, MESSING, METALL, FEIN)
	w.teil("", "B", 0, 1.48, 0.1, 2.6, 0.1, 0.08, MESSING, METALL, FEIN)
	w.teil("kloeppel", "B", 0, -0.1, 0.3, 0.1, 1.1, 0.1, DUNKEL, METALL, FEIN)
	w.teil("kloeppel", "K", 0, -0.66, 0.3, 0.34, 0.34, 0.34, DUNKEL, METALL)
	w.teil("kloeppel", "B", 0, -0.98, 0.3, 0.07, 0.42, 0.07, CREME, STOFF, FEIN)
	w.teil("kloeppel", "K", 0, -1.2, 0.3, 0.16, 0.16, 0.16, ROT, STOFF, FEIN)
	glockenLeib(w, "glocke", 0.86, MESSING)
end }
A.gong = { b = 3.6, h = 3.4, y = 4, brett = { { rgb(112, 44, 36), HOLZ }, { BRAUN2, HOLZ } }, bauen = function(w: Werk)
	w.gruppe("gong", 0, 1.3, 0.3)
	w.gruppe("hammer", 1.42, -1.3, 0.42)
	for _, x in { -1.6, 1.6 } do w.teil("", "B", x, 0, 0.22, 0.2, 3.3, 0.3, BRAUN2, HOLZ) end
	w.teil("", "B", 0, 1.5, 0.24, 3.5, 0.24, 0.36, BRAUN2, HOLZ)
	w.teil("", "B", 0, -1.55, 0.2, 3.3, 0.18, 0.26, BRAUN2, HOLZ, FEIN)
	for _, x in { -0.6, 0.6 } do w.teil("gong", "B", x, 1.02, 0.28, 0.06, 0.7, 0.06, CREME, STOFF, FEIN) end
	w.teil("gong", "S", 0, -0.05, 0.25, 2.3, 2.3, 0.14, BRONZE, METALL)
	w.teil("gong", "S", 0, -0.05, 0.28, 1.86, 1.86, 0.14, MESSING, METALL, FEIN)
	w.teil("gong", "S", 0, -0.05, 0.31, 1.2, 1.2, 0.12, BRONZE:Lerp(MESSING, 0.4), METALL, FEIN)
	w.teil("gong", "S", 0, -0.05, 0.33, 0.6, 0.6, 0.16, rgb(232, 190, 104), METALL, { fein = true, l = "glanz", hell = rgb(255, 236, 180) })
	w.teil("hammer", "B", 1.42, -0.6, 0.45, 0.1, 1.5, 0.1, BRAUN, HOLZ)
	w.teil("hammer", "S", 1.42, 0.2, 0.44, 0.42, 0.42, 0.2, CREME, STOFF)
	w.teil("hammer", "S", 1.42, 0.2, 0.55, 0.26, 0.26, 0.03, ROT, STOFF, FEIN)
end }
A.lampe = { b = 3.2, h = 3.6, y = 5.6, brett = { { DUNKEL, METALL }, { rgb(70, 84, 78), METALL } }, bauen = function(w: Werk, nr: number)
	local f = wahl({ GRUEN, ORANGE, ROT, BLAU }, nr):Lerp(SCHWARZ, 0.2)
	w.gruppe("arm", 0, 1.5, 0.3)
	w.gruppe("schirm", 0, 0.1, 0.3, "arm")
	w.teil("", "B", 0, 1.56, 0.26, 0.9, 0.22, 0.4, STAHL, METALL)
	w.teil("", "S", 0, 1.56, 0.48, 0.2, 0.2, 0.05, HELL, METALL, FEIN)
	w.teil("arm", "B", 0, 0.82, 0.3, 0.07, 1.36, 0.07, HELL, METALL)
	for i = 0, 3 do w.teil("arm", "S", 0, 1.3 - i * 0.3, 0.3, 0.16, 0.16, 0.12, STAHL, METALL, FEIN) end
	w.teil("schirm", "B", 0, 0.06, 0.3, 0.4, 0.22, 0.34, f, METALL)
	w.teil("schirm", "B", 0, -0.14, 0.3, 0.9, 0.2, 0.4, f, METALL)
	w.teil("schirm", "B", 0, -0.33, 0.3, 1.4, 0.2, 0.46, f:Lerp(WEISS, 0.1), METALL)
	w.teil("schirm", "B", 0, -0.46, 0.3, 1.5, 0.08, 0.5, HELL, METALL, FEIN)
	w.teil("schirm", "K", 0, -0.6, 0.3, 0.42, 0.42, 0.42, rgb(255, 196, 110), NEON, { l = "birne", hell = rgb(255, 246, 214) })
	w.teil("schirm", "B", 0.24, -0.98, 0.3, 0.04, 0.6, 0.04, CREME, STOFF, FEIN)
	w.teil("schirm", "K", 0.24, -1.3, 0.3, 0.14, 0.14, 0.14, MESSING, METALL, FEIN)
end }

-- ---------- Figuren ----------
A.kuckuck = { b = 2.8, h = 4, y = 5, brett = { { rgb(98, 112, 92), HOLZ }, { rgb(150, 122, 84), HOLZ } }, bauen = function(w: Werk)
	w.gruppe("tuer", 0, 0.62, 0.4)
	w.gruppe("vogel", 0, 0.6, 0.2)
	w.gruppe("schnabel", 0.16, 0.66, 0.2, "vogel")
	w.gruppe("gross", 0, -0.26, 0.42)
	w.gruppe("klein", 0, -0.26, 0.42)
	w.gruppe("pendel", 0, -0.75, 0.22)
	w.teil("", "B", 0, 0.12, 0.22, 1.7, 1.9, 0.32, BRAUN, HOLZ)
	w.teil("", "B", -0.6, 1.24, 0.27, 1.6, 0.2, 0.44, BRAUN2, HOLZ, { r = 40 })
	w.teil("", "B", 0.6, 1.24, 0.27, 1.6, 0.2, 0.44, BRAUN2, HOLZ, { r = -40 })
	w.teil("", "B", 0, 1.02, 0.2, 0.9, 0.5, 0.26, BRAUN, HOLZ, FEIN)
	w.teil("", "B", 0, 0.62, 0.385, 0.64, 0.66, 0.02, SCHWARZ, GLATT, FEIN)
	w.teil("", "S", 0, -0.26, 0.39, 0.92, 0.92, 0.03, CREME, GLATT)
	w.teil("", "S", 0, -0.26, 0.45, 0.12, 0.12, 0.04, MESSING, METALL, FEIN)
	w.teil("", "B", 0, -0.92, 0.24, 1.9, 0.16, 0.38, BRAUN2, HOLZ, FEIN)
	w.teil("gross", "B", 0, -0.09, 0.42, 0.06, 0.36, 0.02, SCHWARZ, METALL, FEIN)
	w.teil("klein", "B", 0.11, -0.26, 0.42, 0.24, 0.07, 0.02, SCHWARZ, METALL, FEIN)
	w.teil("tuer", "B", 0, 0.62, 0.41, 0.68, 0.68, 0.03, GRUEN, HOLZ)
	w.teil("tuer", "K", 0.22, 0.62, 0.43, 0.09, 0.09, 0.09, MESSING, METALL, FEIN)
	w.teil("vogel", "K", 0, 0.5, 0.2, 0.32, 0.32, 0.32, EIS:Lerp(STAHL, 0.45), METALL)
	w.teil("vogel", "K", 0.05, 0.72, 0.2, 0.25, 0.25, 0.25, EIS:Lerp(STAHL, 0.3), METALL)
	w.teil("vogel", "K", 0.09, 0.76, 0.31, 0.06, 0.06, 0.06, SCHWARZ, GLATT, FEIN)
	w.teil("schnabel", "B", 0.22, 0.7, 0.2, 0.18, 0.07, 0.08, ORANGE, METALL, FEIN)
	w.teil("pendel", "B", 0, -1.2, 0.22, 0.06, 0.9, 0.05, MESSING, METALL)
	w.teil("pendel", "S", 0, -1.62, 0.22, 0.4, 0.4, 0.09, MESSING, METALL)
end }
A.zwerg = { b = 2.6, h = 3.6, y = 2.1, brett = { { rgb(86, 128, 78), HOLZ }, { rgb(104, 124, 140), HOLZ } }, bauen = function(w: Werk, nr: number)
	local f = wahl({ BLAU, rgb(150, 90, 48), GRUEN }, nr)
	w.gruppe("leib", 0, -1.3, 0.28)
	w.gruppe("kopf", 0, 0.22, 0.28, "leib")
	w.gruppe("hut", 0, 0.66, 0.28, "kopf")
	w.gruppe("arm", 0.46, 0.02, 0.3, "leib")
	w.teil("", "B", 0, -1.62, 0.28, 2.4, 0.2, 0.42, rgb(76, 108, 60), GLATT)
	w.teil("", "B", 0, -1.36, 0.3, 0.98, 0.34, 0.4, SCHWARZ, GLATT)
	for _, x in { -0.27, 0.27 } do w.teil("", "Q", x, -1.44, 0.34, 0.42, 0.2, 0.42, BRAUN2, GLATT, FEIN) end
	w.teil("leib", "B", 0, -0.55, 0.28, 0.96, 1.3, 0.36, f, METALL)
	w.teil("leib", "B", 0, -0.76, 0.29, 1, 0.16, 0.4, BRAUN2, GLATT, FEIN)
	w.teil("leib", "B", 0, -0.76, 0.5, 0.24, 0.22, 0.04, MESSING, METALL, FEIN)
	w.teil("leib", "B", -0.62, -0.32, 0.28, 0.24, 0.8, 0.28, f:Lerp(SCHWARZ, 0.15), METALL, { r = -10 })
	w.teil("leib", "B", -0.74, -0.86, 0.34, 0.28, 0.4, 0.26, LEUCHT, NEON, FEIN)
	w.teil("arm", "B", 0.72, 0.16, 0.3, 0.7, 0.24, 0.26, f:Lerp(SCHWARZ, 0.15), METALL, { r = 32 })
	w.teil("arm", "K", 1.04, 0.38, 0.3, 0.32, 0.32, 0.32, WEISS, GLATT)
	w.teil("kopf", "B", 0, 0.44, 0.28, 0.66, 0.5, 0.36, rgb(232, 190, 154), GLATT)
	w.teil("kopf", "B", 0, 0.16, 0.36, 0.62, 0.36, 0.3, WEISS, STOFF)
	w.teil("kopf", "S", 0, -0.02, 0.36, 0.42, 0.42, 0.26, WEISS, STOFF, FEIN)
	w.teil("kopf", "K", 0, 0.4, 0.48, 0.16, 0.16, 0.16, ORANGE, GLATT, FEIN)
	for _, x in { -0.17, 0.17 } do w.teil("kopf", "S", x, 0.52, 0.47, 0.12, 0.12, 0.03, EIS, NEON, FEIN) end
	w.teil("hut", "B", 0, 0.76, 0.29, 0.84, 0.18, 0.42, ROT:Lerp(SCHWARZ, 0.15), STOFF)
	w.teil("hut", "B", 0, 1, 0.28, 0.58, 0.34, 0.34, ROT, STOFF)
	w.teil("hut", "B", 0.05, 1.28, 0.28, 0.34, 0.32, 0.26, ROT, STOFF, { fein = true, r = -10 })
	w.teil("hut", "K", 0.12, 1.5, 0.28, 0.2, 0.2, 0.2, WEISS, STOFF, FEIN)
end }
A.hampel = { b = 3.4, h = 4.6, y = 3.7, brett = { { rgb(44, 92, 112), HOLZ }, { rgb(120, 56, 48), HOLZ }, { rgb(62, 66, 100), HOLZ } }, bauen = function(w: Werk, nr: number)
	local f = wahl({ GELB, ORANGE, HELL }, nr)
	w.gruppe("kopf", 0, 0.86, 0.3)
	for _, s in { { "armL", "beinL", -1 }, { "armR", "beinR", 1 } } :: { { any } } do
		local v = s[3]
		w.gruppe(s[1], 0.5 * v, 0.66, 0.3)
		w.gruppe(s[2], 0.26 * v, -0.62, 0.3)
		w.teil(s[1], "B", 0.68 * v, 0.24, 0.3, 0.24, 0.9, 0.16, f:Lerp(SCHWARZ, 0.18), METALL, { r = 22 * v })
		w.teil(s[1], "S", 0.87 * v, -0.24, 0.3, 0.34, 0.34, 0.2, ROT, METALL, FEIN)
		w.teil(s[1], "S", 0.5 * v, 0.66, 0.42, 0.16, 0.16, 0.05, DUNKEL, METALL, FEIN)
		w.teil(s[2], "B", 0.3 * v, -1.1, 0.3, 0.26, 0.96, 0.16, f:Lerp(SCHWARZ, 0.18), METALL)
		w.teil(s[2], "B", 0.38 * v, -1.62, 0.32, 0.46, 0.2, 0.24, ROT, METALL, FEIN)
	end
	w.teil("", "S", 0, 0.1, 0.1, 3.1, 3.1, 0.08, CREME, GLATT)
	w.teil("", "B", 0, 0.05, 0.34, 0.96, 1.36, 0.28, f, METALL)
	w.teil("", "S", 0, 0.2, 0.5, 0.36, 0.36, 0.05, EIS, NEON, { fein = true, l = "herz", hell = WEISS })
	w.teil("kopf", "B", 0, 1.22, 0.32, 0.76, 0.62, 0.3, HELL, METALL)
	for _, x in { -0.18, 0.18 } do w.teil("kopf", "S", x, 1.26, 0.49, 0.17, 0.17, 0.05, SCHWARZ, GLATT, if x > 0 then nil else nil) end
	w.teil("kopf", "B", 0, 1.02, 0.49, 0.36, 0.07, 0.03, ROT, GLATT, FEIN)
	w.teil("kopf", "B", 0, 1.6, 0.32, 0.5, 0.16, 0.24, ROT, METALL, FEIN)
	w.gruppe("schnur", 0, -0.6, 0.2)
	w.teil("schnur", "B", 0, -1.2, 0.2, 0.05, 1.3, 0.05, CREME, STOFF, FEIN)
	w.teil("schnur", "K", 0, -1.9, 0.24, 0.26, 0.26, 0.26, ROT, GLATT)
end }
A.ente = { b = 5.4, h = 2.8, y = 3.2, brett = { { rgb(92, 160, 196), GLATT }, { rgb(214, 190, 142), GLATT } }, bauen = function(w: Werk)
	for i = -2, 2 do w.teil("", "B", i * 1.08, 1.22, 0.2, 1.08, 0.4, 0.26, if i % 2 == 0 then ROT else WEISS, STOFF, if i % 2 == 0 then nil else FEIN) end
	for i = 1, 3 do
		local x, g = (i - 2) * 1.6, "ente" .. i
		local f = ({ GELB, WEISS, GELB })[i]
		w.gruppe(g, x, -0.5, 0.26)
		w.teil(g, "B", x, -0.3, 0.26, 0.86, 0.48, 0.16, f, METALL)
		w.teil(g, "S", x + 0.3, 0.12, 0.26, 0.46, 0.46, 0.16, f, METALL)
		w.teil(g, "B", x + 0.6, 0.08, 0.26, 0.26, 0.12, 0.14, ORANGE, METALL, FEIN)
		w.teil(g, "S", x - 0.08, -0.26, 0.35, 0.34, 0.34, 0.03, ROT, GLATT, FEIN)
	end
	w.teil("", "B", 0, -1, 0.4, 5.3, 0.78, 0.12, BLAU, GLATT)
	w.gruppe("welle", 0, -0.8, 0.44)
	for i = -2, 2 do w.teil("welle", "S", i * 1.04, -0.8, 0.42, 0.7, 0.7, 0.1, BLAU:Lerp(WEISS, 0.22), GLATT, FEIN) end
end }

-- ---------- Geräte ----------
A.automat = { b = 3.4, h = 5.6, y = 3, brett = { { DUNKEL, METALL }, { rgb(70, 74, 84), METALL } }, bauen = function(w: Werk, nr: number)
	local f = wahl({ ROT, BLAU, GRUEN }, nr)
	w.gruppe("knopf", 1.15, 0.6, 0.44)
	w.gruppe("dose", -0.7, -1.95, 0.2)
	w.teil("", "B", 0, 0, 0.23, 3.2, 5.4, 0.34, f, METALL)
	w.teil("", "B", 0, 2.25, 0.43, 2.8, 0.56, 0.08, CREME, NEON, { l = "schild", hell = WEISS })
	w.teil("", "S", -0.9, 2.25, 0.49, 0.36, 0.36, 0.05, f, GLATT, FEIN)
	w.teil("", "B", 0.2, 2.25, 0.49, 1.4, 0.16, 0.04, f, GLATT, FEIN)
	w.teil("", "B", -0.4, 0.45, 0.41, 2.1, 2.8, 0.04, SCHWARZ, GLATT)
	for r = 0, 2 do
		w.teil("", "B", -0.4, -0.72 + r * 0.92, 0.44, 2.1, 0.08, 0.1, STAHL, METALL, if r == 1 then nil else FEIN)
		for i = 0, 2 do w.teil("", "H", -1.06 + i * 0.66, -0.4 + r * 0.92, 0.46, 0.17, 0.52, 0.17, wahl(BUNT, r * 3 + i + nr), METALL, FEIN) end
	end
	w.teil("", "B", 1.15, 0.7, 0.42, 0.56, 1.5, 0.06, DUNKEL, METALL)
	w.teil("knopf", "S", 1.15, 1.1, 0.48, 0.26, 0.26, 0.08, ORANGE, NEON, { l = "schild", hell = WEISS })
	w.teil("", "S", 1.15, 0.7, 0.47, 0.22, 0.22, 0.06, GRUEN, GLATT, FEIN)
	w.teil("", "S", 1.15, 0.34, 0.47, 0.22, 0.22, 0.06, BLAU, GLATT, FEIN)
	w.teil("", "B", -0.3, -1.85, 0.41, 2, 0.8, 0.04, SCHWARZ, GLATT)
	w.teil("", "B", -0.3, -2.3, 0.46, 2.1, 0.1, 0.14, STAHL, METALL, FEIN)
	w.teil("dose", "Q", -0.7, -2.06, 0.2, 0.62, 0.3, 0.3, wahl(BUNT, nr + 1), METALL)
	w.teil("dose", "Q", -0.7, -2.06, 0.2, 0.2, 0.31, 0.31, WEISS, METALL)
end }
A.jukebox = { b = 3, h = 4.6, y = 2.7, brett = { { rgb(60, 36, 44), HOLZ }, { rgb(40, 52, 62), HOLZ } }, bauen = function(w: Werk, nr: number)
	local f = wahl({ rgb(150, 52, 40), rgb(38, 104, 110), rgb(140, 92, 40) }, nr)
	w.gruppe("platte", 0, 0.85, 0.36)
	w.gruppe("arm", 0.86, 1.3, 0.46)
	w.teil("", "S", 0, 0.9, 0.2, 2.6, 2.6, 0.26, f, HOLZ)
	w.teil("", "B", 0, -0.7, 0.21, 2.6, 3.2, 0.28, f, HOLZ)
	w.teil("", "S", 0, 0.9, 0.335, 2.1, 2.1, 0.03, SCHWARZ, GLATT)
	w.teil("platte", "S", 0, 0.85, 0.37, 1.5, 1.5, 0.05, rgb(36, 36, 42), GLATT)
	w.teil("platte", "S", 0, 0.85, 0.4, 0.5, 0.5, 0.04, ORANGE, GLATT, FEIN)
	w.teil("platte", "B", 0, 1.32, 0.4, 0.05, 0.4, 0.02, HELL, GLATT)
	w.teil("arm", "B", 0.64, 1.12, 0.45, 0.6, 0.08, 0.05, HELL, METALL, { fein = true, r = 38 })
	for i, x in { -1.16, 1.16 } do w.teil("", "B", x, -0.6, 0.39, 0.18, 2.8, 0.12, if i == 1 then ORANGE else rgb(90, 200, 170), NEON, { l = "licht" .. i, hell = WEISS }) end
	w.teil("", "B", 0, -0.36, 0.38, 2, 0.4, 0.1, HELL, METALL)
	for i = 0, 3 do w.teil("", "S", -0.66 + i * 0.44, -0.36, 0.45, 0.22, 0.22, 0.06, BUNT[i + 1], GLATT, { fein = true, l = "taste" .. i, hell = WEISS }) end
	w.teil("", "B", 0, -1.4, 0.37, 1.8, 1.3, 0.05, SCHWARZ, GLATT, FEIN)
	for i = 0, 3 do w.teil("", "B", -0.6 + i * 0.4, -1.4, 0.42, 0.12, 1.26, 0.08, MESSING, METALL, FEIN) end
end }
A.ventilator = { b = 3.2, h = 3.8, y = 5, brett = { { rgb(72, 78, 90), METALL }, { rgb(96, 84, 66), METALL } }, bauen = function(w: Werk, nr: number)
	local f = wahl({ rgb(214, 196, 150), HELL, rgb(126, 160, 150) }, nr)
	w.gruppe("rad", 0, 0.3, 0.26)
	w.teil("", "S", 0, 0.3, 0.1, 3, 3, 0.08, STAHL, METALL)
	w.teil("", "S", 0, 0.3, 0.13, 2.7, 2.7, 0.06, SCHWARZ, GLATT)
	for i = 0, 3 do
		local q = math.rad(i * 90 + 45)
		w.teil("rad", "B", math.cos(q) * 0.74, 0.3 + math.sin(q) * 0.74, 0.26, 1.06, 0.52, 0.06, f, METALL, { r = i * 90 + 45 })
	end
	w.teil("rad", "S", 0, 0.3, 0.29, 0.56, 0.56, 0.16, ROT, METALL)
	w.teil("rad", "S", 0.14, 0.3, 0.38, 0.12, 0.12, 0.03, WEISS, GLATT, FEIN)
	for i = 0, 2 do w.teil("", "B", 0, 0.3, 0.46, 2.9, 0.06, 0.05, HELL, METALL, { fein = true, r = i * 60 + 30 }) end
	w.teil("", "S", 0, 0.3, 0.48, 0.34, 0.34, 0.06, HELL, METALL, FEIN)
	for i = 1, 3 do
		w.gruppe("band" .. i, (i - 2) * 0.6, -1.15, 0.34)
		w.teil("band" .. i, "B", (i - 2) * 0.6, -1.45, 0.34, 0.14, 0.62, 0.03, BUNT[i], STOFF, FEIN)
	end
	w.teil("", "B", 0, -1.12, 0.3, 1.8, 0.1, 0.14, STAHL, METALL, FEIN)
end }
A.fernseher = { b = 3.2, h = 3.4, y = 4.4, brett = { { rgb(120, 104, 80), HOLZ }, { rgb(70, 88, 92), HOLZ } }, bauen = function(w: Werk, nr: number)
	local f = wahl({ BRAUN, rgb(190, 84, 48), rgb(66, 128, 120) }, nr)
	w.gruppe("antL", -0.1, 0.66, 0.24)
	w.gruppe("antR", 0.1, 0.66, 0.24)
	w.gruppe("dreher", 1.13, 0.2, 0.46)
	w.teil("", "B", 0, -0.36, 0.23, 2.9, 2.1, 0.34, f, HOLZ)
	w.teil("", "B", -0.32, -0.34, 0.41, 2.02, 1.66, 0.05, HELL, METALL)
	w.teil("", "B", -0.32, -0.34, 0.43, 1.82, 1.46, 0.05, rgb(22, 30, 36), GLATT)
	for i = 1, 5 do
		w.gruppe("bild" .. i, -1.04 + (i - 1) * 0.36, -1.02, 0.47)
		w.teil("bild" .. i, "B", -1.04 + (i - 1) * 0.36, -0.34, 0.47, 0.34, 1.36, 0.02, rgb(60, 84, 92), GLATT, { l = "bild" .. i, hell = WEISS })
	end
	w.teil("dreher", "S", 1.13, 0.2, 0.46, 0.4, 0.4, 0.1, SCHWARZ, GLATT)
	w.teil("dreher", "B", 1.13, 0.28, 0.52, 0.05, 0.18, 0.03, WEISS, GLATT, FEIN)
	w.teil("", "S", 1.13, -0.3, 0.45, 0.26, 0.26, 0.08, SCHWARZ, GLATT, FEIN)
	for i = 0, 2 do w.teil("", "B", 1.13, -0.7 - i * 0.14, 0.41, 0.4, 0.05, 0.03, SCHWARZ, GLATT, FEIN) end
	w.teil("antL", "B", -0.42, 1.12, 0.24, 0.05, 1.1, 0.05, HELL, METALL, { r = 35, fein = true })
	w.teil("antR", "B", 0.42, 1.12, 0.24, 0.05, 1.1, 0.05, HELL, METALL, { r = -35, fein = true })
	w.teil("", "B", 0, 0.68, 0.24, 0.5, 0.14, 0.24, SCHWARZ, GLATT, FEIN)
	for _, x in { -1, 1 } do w.teil("", "B", x, -1.5, 0.22, 0.16, 0.24, 0.2, BRAUN2, HOLZ, FEIN) end
end }
A.hydrant = { b = 3.2, h = 3.6, y = 2, brett = { { rgb(150, 152, 150), METALL }, { rgb(112, 88, 70), METALL } }, bauen = function(w: Werk, nr: number)
	local f = wahl({ ROT, GELB }, nr)
	w.gruppe("rad", -0.35, 0.5, 0.48)
	w.gruppe("nadel", -0.35, 1.3, 0.5)
	w.teil("", "B", -0.35, -0.15, 0.27, 0.8, 2.3, 0.4, f, METALL)
	w.teil("", "B", -0.35, -1.32, 0.27, 1.1, 0.2, 0.42, f:Lerp(SCHWARZ, 0.2), METALL)
	w.teil("", "B", -0.35, 1.02, 0.27, 1, 0.16, 0.42, f:Lerp(SCHWARZ, 0.2), METALL, FEIN)
	w.teil("", "S", -0.35, 1.3, 0.3, 0.64, 0.64, 0.34, HELL, METALL)
	w.teil("", "S", -0.35, 1.3, 0.48, 0.52, 0.52, 0.03, WEISS, GLATT, FEIN)
	w.teil("nadel", "B", -0.35, 1.4, 0.505, 0.05, 0.24, 0.02, ROT, GLATT, FEIN)
	w.teil("", "Q", 0.24, 0.1, 0.28, 0.5, 0.36, 0.36, STAHL, METALL)
	w.teil("", "Q", 0.46, 0.1, 0.28, 0.14, 0.44, 0.44, f, METALL, FEIN)
	w.teil("rad", "S", -0.35, 0.5, 0.49, 0.66, 0.66, 0.06, STAHL, METALL)
	for i = 0, 1 do w.teil("rad", "B", -0.35, 0.5, 0.53, 0.6, 0.09, 0.05, HELL, METALL, { r = 45 + i * 90, fein = i == 1 }) end -- schräg: Handrad, kein Kreuz
	w.teil("", "B", 0.6, -1.6, 0.26, 1.9, 0.2, 0.4, STAHL, METALL, FEIN)
	for i = 1, 6 do
		w.gruppe("tropf" .. i, 0.45, 0.1, 0.28)
		w.teil("tropf" .. i, "K", 0.45, 0.1, 0.28, 0.17, 0.17, 0.17, rgb(150, 206, 236), Enum.Material.Glass, { weg = true, fein = i % 2 == 0 })
	end
end }
A.wetterhahn = { b = 2.8, h = 4, y = 6, brett = { { rgb(86, 100, 112), HOLZ }, { rgb(128, 100, 74), HOLZ } }, bauen = function(w: Werk)
	w.gruppe("hahn", 0, 0.1, 0.3)
	w.gruppe("kopf", 0.42, 0.86, 0.3, "hahn")
	w.gruppe("nadel", 0, -1.05, 0.34)
	w.teil("", "B", 0, -0.6, 0.3, 0.1, 1.5, 0.1, STAHL, METALL)
	w.teil("", "S", 0, -1.05, 0.2, 1.5, 1.5, 0.26, MESSING, METALL)
	w.teil("", "S", 0, -1.05, 0.33, 1.26, 1.26, 0.03, CREME, GLATT)
	for i = 0, 3 do
		local q = math.rad(i * 90)
		w.teil("", "S", math.cos(q) * 0.5, -1.05 + math.sin(q) * 0.5, 0.36, 0.12, 0.12, 0.03, BRAUN2, GLATT, FEIN)
	end
	w.teil("nadel", "B", 0.24, -1.05, 0.39, 0.5, 0.09, 0.03, ROT, METALL)
	w.teil("nadel", "B", -0.24, -1.05, 0.39, 0.5, 0.09, 0.03, DUNKEL, METALL, FEIN)
	w.teil("hahn", "B", 0.05, 0.48, 0.3, 0.86, 0.5, 0.14, BRONZE, METALL)
	w.teil("hahn", "B", 0.4, 0.72, 0.3, 0.3, 0.6, 0.12, BRONZE, METALL, { r = -18 })
	w.teil("hahn", "B", 0.02, 0.5, 0.38, 0.5, 0.28, 0.03, MESSING, METALL, { r = 12, fein = true })
	for i = 0, 2 do w.teil("hahn", "B", -0.5 - i * 0.05, 0.84 - i * 0.18, 0.3, 0.2, 0.86 - i * 0.12, 0.08, ({ GRUEN, BLAU, BRONZE })[i + 1]:Lerp(BRONZE, 0.35), METALL, { r = 24 + i * 22, fein = i == 1 }) end
	w.teil("kopf", "S", 0.52, 1.06, 0.3, 0.38, 0.38, 0.14, BRONZE, METALL)
	w.teil("kopf", "B", 0.79, 1.02, 0.3, 0.26, 0.11, 0.09, GELB, METALL, FEIN)
	w.teil("kopf", "B", 0.5, 1.3, 0.3, 0.36, 0.18, 0.08, ROT, METALL)
	w.teil("kopf", "S", 0.58, 1.1, 0.38, 0.08, 0.08, 0.03, SCHWARZ, GLATT, FEIN)
	w.teil("kopf", "B", 0.62, 0.84, 0.3, 0.12, 0.2, 0.07, ROT, METALL, FEIN)
end }
A.rohr = { b = 3.4, h = 5.4, y = 3, brett = { { rgb(52, 58, 82), HOLZ }, { rgb(94, 74, 60), HOLZ } }, bauen = function(w: Werk, nr: number)
	w.teil("", "B", 0, -2.36, 0.28, 2.6, 0.4, 0.42, BRAUN2, HOLZ)
	w.teil("", "B", 0, -1.3, 0.3, 2.5, 0.16, 0.46, STAHL, METALL, FEIN)
	for i = 1, 3 do
		local x, h, f = (i - 2) * 0.8, ({ 1.5, 2.1, 1.7 })[i], wahl(BUNT, nr + i)
		local oben = -2.2 + h
		w.gruppe("deckel" .. i, x - 0.24, oben, 0.28)
		w.teil("", "H", x, -2.2 + h / 2, 0.29, 0.46, h, 0.46, f, METALL)
		w.teil("", "H", x, oben - 0.3, 0.29, 0.49, 0.16, 0.49, WEISS, METALL, FEIN)
		w.teil("deckel" .. i, "H", x, oben + 0.05, 0.29, 0.5, 0.1, 0.5, STAHL, METALL, if i == 2 then nil else FEIN)
	end
	for i = 1, 9 do
		local r = (i - 1) % 3 + 1
		local x, y = (r - 2) * 0.8, -2.2 + ({ 1.5, 2.1, 1.7 })[r] - 0.3
		w.gruppe("schnipsel" .. i, x, y, 0.3)
		w.teil("schnipsel" .. i, "B", x, y, 0.3, 0.2, 0.13, 0.03, wahl(BUNT, i * 2 + nr), GLATT, { weg = true, fein = i > 3 })
	end
end }
A.spieluhr = { b = 2.8, h = 3.2, y = 3.5, brett = { { rgb(134, 74, 88), HOLZ }, { rgb(64, 98, 104), HOLZ } }, bauen = function(w: Werk)
	w.gruppe("figur", -0.1, -0.35, 0.3)
	w.gruppe("armL", -0.24, 0.42, 0.3, "figur")
	w.gruppe("armR", 0.04, 0.42, 0.3, "figur")
	w.gruppe("kurbel", 1.16, -0.95, 0.4)
	w.teil("", "B", -0.1, 0.42, 0.1, 2, 1.7, 0.08, rgb(190, 214, 222), METALL)
	w.teil("", "B", -0.1, 1.3, 0.14, 2.2, 0.14, 0.16, MESSING, METALL, FEIN)
	w.teil("", "B", -0.1, -0.94, 0.28, 2.2, 1, 0.42, BRAUN, HOLZ)
	w.teil("", "B", -0.1, -0.5, 0.29, 2.3, 0.12, 0.46, MESSING, METALL)
	w.teil("", "B", -0.1, -1.4, 0.29, 2.3, 0.12, 0.46, MESSING, METALL, FEIN)
	w.teil("", "H", -0.1, -0.39, 0.3, 0.46, 0.1, 0.46, HELL, METALL, FEIN)
	for i = 1, 5 do
		w.gruppe("zunge" .. i, -0.7 + (i - 1) * 0.3, -0.78, 0.5)
		w.teil("zunge" .. i, "B", -0.7 + (i - 1) * 0.3, -1, 0.51, 0.2, 0.62 - i * 0.05, 0.04, HELL, METALL, FEIN)
	end
	w.teil("figur", "H", -0.1, -0.16, 0.3, 0.09, 0.4, 0.09, HELL, METALL)
	w.teil("figur", "H", -0.1, 0.06, 0.3, 0.42, 0.14, 0.42, ROT, GLATT)
	w.teil("figur", "B", -0.1, 0.3, 0.3, 0.26, 0.38, 0.2, CREME, METALL)
	w.teil("figur", "K", -0.1, 0.66, 0.3, 0.3, 0.3, 0.3, HELL, METALL)
	w.teil("figur", "B", -0.1, 0.68, 0.43, 0.2, 0.06, 0.04, EIS, NEON, FEIN)
	w.teil("armL", "B", -0.36, 0.56, 0.3, 0.07, 0.38, 0.07, HELL, METALL, { r = 38, fein = true })
	w.teil("armR", "B", 0.16, 0.56, 0.3, 0.07, 0.38, 0.07, HELL, METALL, { r = -38, fein = true })
	w.teil("kurbel", "B", 1.16, -0.72, 0.42, 0.09, 0.52, 0.07, STAHL, METALL)
	w.teil("kurbel", "K", 1.16, -0.46, 0.47, 0.2, 0.2, 0.2, ROT, GLATT)
end }

-- ---------- Selten und versteckt: je Karte eins ----------
A.maus = { b = 5, h = 1.3, y = 0.85, selten = true, brett = { { BRAUN2, HOLZ }, { rgb(96, 100, 108), METALL } }, bauen = function(w: Werk)
	w.gruppe("maus", -1.8, -0.3, -0.3)
	w.gruppe("schwanz", -2.05, -0.24, -0.3, "maus")
	w.gruppe("kaese", 0.1, -0.42, 0.3)
	w.teil("", "B", 0, -0.6, 0.24, 4.9, 0.1, 0.36, BRAUN, HOLZ)
	w.teil("", "B", 0, 0.58, 0.14, 4.9, 0.12, 0.16, BRAUN, HOLZ, FEIN)
	for _, x in { -1.8, 1.8 } do
		w.teil("", "S", x, -0.1, 0.07, 0.86, 0.86, 0.03, SCHWARZ, GLATT)
		w.teil("", "B", x, -0.33, 0.07, 0.86, 0.46, 0.03, SCHWARZ, GLATT, FEIN)
	end
	w.teil("kaese", "B", 0.1, -0.42, 0.28, 0.42, 0.26, 0.26, GELB, GLATT)
	w.teil("kaese", "S", 0.2, -0.38, 0.42, 0.1, 0.1, 0.03, ORANGE, GLATT, FEIN)
	w.teil("maus", "B", -1.8, -0.28, -0.3, 0.6, 0.34, 0.26, HELL, METALL, { weg = true })
	w.teil("maus", "K", -1.46, -0.24, -0.3, 0.3, 0.3, 0.3, HELL, METALL, { weg = true })
	w.teil("maus", "S", -1.56, -0.02, -0.3, 0.24, 0.24, 0.06, rgb(226, 150, 150), GLATT, { weg = true })
	w.teil("maus", "K", -1.3, -0.26, -0.3, 0.1, 0.1, 0.1, ROT, GLATT, { weg = true, fein = true })
	w.teil("maus", "S", -1.44, -0.18, -0.14, 0.08, 0.08, 0.03, SCHWARZ, GLATT, { weg = true, fein = true })
	for _, x in { -1.98, -1.6 } do w.teil("maus", "S", x, -0.45, -0.18, 0.2, 0.2, 0.06, SCHWARZ, GLATT, { weg = true, fein = true }) end
	w.teil("schwanz", "B", -2.28, -0.2, -0.3, 0.44, 0.05, 0.05, rgb(226, 150, 150), GLATT, { weg = true, r = -10 })
end }
A.tresor = { b = 4.2, h = 2.4, y = 3.2, selten = true, brett = { { rgb(62, 68, 78), METALL }, { rgb(84, 76, 62), METALL } }, bauen = function(w: Werk)
	w.gruppe("tor", -0.85, 0, 0.42)
	w.gruppe("figur", -0.85, -0.6, 0.24)
	w.gruppe("armL", -1.02, 0.02, 0.24, "figur")
	w.gruppe("armR", -0.68, 0.02, 0.24, "figur")
	w.teil("", "S", -0.85, 0, 0.12, 2.1, 2.1, 0.12, STAHL, METALL)
	w.teil("", "S", -0.85, 0, 0.17, 1.76, 1.76, 0.05, rgb(94, 70, 34), NEON, { l = "schein", hell = rgb(255, 214, 120) })
	w.teil("", "B", 0.2, -1.1, 0.34, 3.9, 0.12, 0.42, STAHL, METALL)
	w.teil("", "B", 0.2, 1.12, 0.3, 3.9, 0.1, 0.34, STAHL, METALL, FEIN)
	for i = 0, 3 do
		local q = math.rad(i * 90 + 45)
		w.teil("", "S", -0.85 + math.cos(q) * 0.96, math.sin(q) * 0.96, 0.2, 0.13, 0.13, 0.05, HELL, METALL, FEIN)
	end
	w.teil("figur", "B", -0.85, -0.12, 0.27, 0.36, 0.5, 0.14, GELB, METALL)
	w.teil("figur", "B", -0.85, 0.32, 0.27, 0.34, 0.28, 0.14, GELB, METALL)
	w.teil("figur", "B", -0.85, 0.34, 0.35, 0.22, 0.08, 0.03, SCHWARZ, GLATT, FEIN)
	w.teil("figur", "B", -0.85, -0.5, 0.27, 0.3, 0.26, 0.12, MESSING, METALL, FEIN)
	w.teil("armL", "B", -1.12, -0.1, 0.27, 0.1, 0.36, 0.1, MESSING, METALL, FEIN)
	w.teil("armR", "B", -0.58, -0.1, 0.27, 0.1, 0.36, 0.1, MESSING, METALL, FEIN)
	w.teil("tor", "S", -0.85, 0, 0.42, 1.96, 1.96, 0.1, rgb(126, 132, 142), METALL)
	w.teil("tor", "S", -0.85, 0, 0.46, 1.5, 1.5, 0.08, rgb(92, 98, 110), METALL, FEIN)
	for i = 0, 2 do w.teil("tor", "B", -0.85, 0, 0.51, 1.2, 0.1, 0.05, MESSING, METALL, { r = i * 60, fein = i > 0 }) end
	w.teil("tor", "S", -0.85, 0, 0.53, 0.34, 0.34, 0.06, MESSING, METALL, FEIN)
end }
A.rakete = { b = 2.8, h = 7, y = 4, selten = true, brett = { { rgb(46, 56, 76), METALL }, { rgb(110, 116, 122), METALL } }, bauen = function(w: Werk)
	w.gruppe("rakete", 0, -2.3, 0.3)
	w.gruppe("flamme", 0, -2.72, 0.3, "rakete")
	w.gruppe("schirm", 0, -0.72, 0.3, "rakete")
	w.teil("", "B", 0, 0, 0.09, 0.16, 6.7, 0.07, HELL, METALL)
	w.teil("", "B", 0, -3.24, 0.28, 2.2, 0.3, 0.42, STAHL, METALL)
	for i = 0, 4 do w.teil("", "B", 0, -1.9 + i * 1.1, 0.08, 0.9, 0.1, 0.05, GELB, GLATT, FEIN) end
	for _, x in { -0.8, 0.8 } do w.teil("", "B", x, -2.8, 0.22, 0.12, 0.7, 0.2, ORANGE, METALL, FEIN) end
	w.teil("rakete", "B", 0, -1.86, 0.3, 0.52, 1.3, 0.4, WEISS, METALL)
	w.teil("rakete", "B", 0, -1.1, 0.3, 0.38, 0.26, 0.34, ROT, METALL)
	w.teil("rakete", "B", 0, -0.88, 0.3, 0.2, 0.22, 0.2, ROT, METALL)
	w.teil("rakete", "S", 0, -1.54, 0.51, 0.28, 0.28, 0.04, EIS, NEON, FEIN)
	for _, s in { -1, 1 } do w.teil("rakete", "B", 0.36 * s, -2.36, 0.3, 0.2, 0.52, 0.12, ROT, METALL, { r = 18 * s, fein = true }) end
	w.teil("rakete", "B", 0, -2.12, 0.51, 0.5, 0.1, 0.03, ROT, METALL, FEIN)
	w.teil("flamme", "B", 0, -2.95, 0.3, 0.3, 0.6, 0.24, rgb(255, 176, 70), NEON, { weg = true })
	w.teil("flamme", "B", 0, -2.86, 0.3, 0.16, 0.36, 0.28, rgb(255, 240, 190), NEON, { weg = true, fein = true })
	for i = -1, 1 do w.teil("schirm", "B", i * 0.5, 0.1 - math.abs(i) * 0.12, 0.3, 0.54, 0.22, 0.36, if i == 0 then WEISS else ORANGE, STOFF, { weg = true, r = -i * 22, fein = i == 0 }) end
	for _, s in { -1, 1 } do w.teil("schirm", "B", 0.3 * s, -0.36, 0.3, 0.03, 0.8, 0.03, WEISS, STOFF, { weg = true, fein = true, r = -40 * s }) end
end }
A.kapelle = { b = 4.8, h = 2.6, y = 3.4, selten = true, brett = { { rgb(46, 38, 62), HOLZ }, { rgb(40, 62, 66), HOLZ } }, bauen = function(w: Werk)
	w.teil("", "B", 0, -1.14, 0.3, 4.7, 0.2, 0.46, BRAUN, HOLZ)
	w.teil("", "B", 0, 1.16, 0.3, 4.7, 0.24, 0.5, rgb(150, 36, 40), STOFF)
	for i = 1, 3 do
		local x, g, f = (i - 2) * 1.3, "mann" .. i, ({ GELB, HELL, EIS:Lerp(STAHL, 0.3) })[i]
		w.gruppe(g, x, -1, 0.24)
		w.gruppe("schlag" .. i, x + 0.22, -0.3, 0.3, g)
		w.teil(g, "B", x, -0.52, 0.22, 0.52, 0.7, 0.2, f, METALL)
		w.teil(g, "B", x, 0.1, 0.22, 0.46, 0.4, 0.2, f, METALL)
		w.teil(g, "B", x, 0.13, 0.33, 0.3, 0.1, 0.03, SCHWARZ, GLATT, FEIN)
		w.teil(g, "B", x, -0.95, 0.24, 0.4, 0.18, 0.24, DUNKEL, METALL, FEIN) -- Füße
		if i == 1 then
			w.teil(g, "S", x - 0.02, -0.66, 0.35, 0.56, 0.56, 0.08, ROT, METALL, FEIN)
			w.teil("schlag1", "B", x + 0.34, -0.34, 0.37, 0.4, 0.07, 0.06, CREME, HOLZ, { fein = true, r = 30 })
		elseif i == 2 then
			w.teil("schlag2", "Q", x + 0.36, -0.08, 0.34, 0.6, 0.12, 0.12, MESSING, METALL, FEIN)
			w.teil("schlag2", "S", x + 0.7, -0.08, 0.34, 0.34, 0.34, 0.12, MESSING, METALL, FEIN)
		else
			w.teil(g, "B", x + 0.05, -0.46, 0.35, 0.3, 0.56, 0.08, BRAUN, HOLZ, { fein = true, r = -24 })
			w.teil("schlag3", "B", x + 0.2, -0.3, 0.42, 0.7, 0.05, 0.04, CREME, HOLZ, { fein = true, r = 10 })
		end
	end
	for i, s in { -1, 1 } do
		w.gruppe("vorhang" .. i, 2.3 * s, 0, 0.42)
		for k = 0, 1 do w.teil("vorhang" .. i, "B", (0.6 + k * 1.14) * s, 0.02, 0.47 + (if k == 0 then 0.01 else 0), 1.18, 2.1, 0.06, rgb(176, 44, 46):Lerp(SCHWARZ, k * 0.14), STOFF) end
	end
end }

S.SELTEN = { "maus", "tresor", "rakete", "kapelle" }
-- Was in welche Welt passt (der Reihe nach gemischt; keins kommt zweimal, solange es andere gibt)
S.WELTEN = {
	hall = { "boxsack", "automat", "ventilator", "hydrant", "fernseher", "hampel", "glocke", "lampe", "jukebox", "ente", "zwerg", "kuckuck", "rohr" },
	neon = { "jukebox", "automat", "fernseher", "ventilator", "boxsack", "ente", "rohr", "hampel", "lampe", "spieluhr", "hydrant" },
	temple = { "gong", "wetterhahn", "hampel", "spieluhr", "zwerg", "lampe", "rohr", "ente", "glocke", "kuckuck", "boxsack" },
	sakura = { "gong", "wetterhahn", "spieluhr", "zwerg", "lampe", "kuckuck", "rohr", "hampel", "ente", "glocke" },
	moon = { "fernseher", "ventilator", "automat", "hampel", "jukebox", "lampe", "boxsack", "hydrant", "rohr", "spieluhr" },
	ice = { "kuckuck", "glocke", "lampe", "boxsack", "zwerg", "automat", "wetterhahn", "spieluhr", "fernseher", "rohr", "hampel" },
	desert = { "wetterhahn", "glocke", "ente", "ventilator", "hydrant", "zwerg", "fernseher", "automat", "rohr", "lampe", "gong", "jukebox" },
	lava = { "gong", "glocke", "ventilator", "hydrant", "boxsack", "lampe", "hampel", "rohr", "fernseher", "ente" },
	port = { "glocke", "hydrant", "wetterhahn", "boxsack", "lampe", "ente", "automat", "ventilator", "fernseher", "rohr", "zwerg" },
	cave = { "lampe", "glocke", "gong", "hampel", "spieluhr", "kuckuck", "zwerg", "ventilator", "boxsack", "rohr" },
	roof = { "wetterhahn", "zwerg", "ventilator", "lampe", "hydrant", "kuckuck", "automat", "ente", "rohr", "jukebox", "glocke" },
	zmb = { "boxsack", "automat", "jukebox", "fernseher", "ente", "lampe", "ventilator", "kuckuck", "hydrant", "hampel", "spieluhr", "glocke", "zwerg", "rohr" },
	lobby = { "jukebox", "automat", "boxsack", "fernseher", "ente", "kuckuck", "hampel", "zwerg", "rohr", "ventilator" },
} :: { [string]: { string } }

local fertig: { [string]: Form } = {}
-- Die Form eines Dings; nr wählt Farben. Jede Fassung wird nur einmal gerechnet
function S.form(art: string, nr: number): Form
	local k = art .. (nr % 12)
	local da = fertig[k]
	if da then return da end
	local f: Form = { teile = {}, gruppen = {} }
	local w: Werk = {
		teil = function(g, form, x, y, z, b, h, t, c, m, mehr)
			local e: any = mehr or {}
			table.insert(f.teile, { g = g, f = form, x = x, y = y, z = z, b = b, h = h, t = t, c = c, m = m or GLATT, r = e.r, fein = e.fein, l = e.l, hell = e.hell, weg = e.weg })
		end,
		gruppe = function(n, x, y, z, an) table.insert(f.gruppen, { n = n, x = x, y = y, z = z, an = an }) end,
	}
	A[art].bauen(w, nr % 12)
	fertig[k] = f
	return f
end
-- Farbe und Stoff des Brettes
function S.brett(art: string, nr: number): (Color3, Enum.Material)
	local b = wahl(A[art].brett, nr)
	return b[1], b[2]
end

return S
