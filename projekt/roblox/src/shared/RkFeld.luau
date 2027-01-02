--!strict
-- Raketenfeld (29.12.): der Plan der großen Karte des Raketenkriegs. Bis hierher kam das Feld aus der Browser-Datei (437,56 × 273,5 Studs, Kartenmaß 1,75 =
-- Kartenbreite durch 3200). Die Dateien Daten.luau und RaketenDaten.luau sind erzeugt und bleiben, wie sie sind: Dieses Modul stellt beim Laden Größe,
-- Basen, Waffenständer, Schrottplätze und Kartenmaß um (RkZusatz.luau lädt es als Erstes, also vor allem, was die Zahlen liest).
-- Alles ist nur für die linke Hälfte (x < 0) aufgeschrieben; die rechte entsteht durch Spiegeln an x = 0. So sind beide Seiten bis auf die Farben gleich.
-- Studs, Kartenmitte = 0/0. Norden = −z. Höhe 0 = Feld; Gräben −6, Tunnel −12.
--   server/RkBau.luau baut daraus die Karte, server/RkWege.luau rechnet darauf die Wege, server/Raketen.luau schickt die Bots über F.ROUTEN.
-- Neues Maß: Flugzeit und Bogenhöhe jeder Rakete sind fest, die Abwehr reicht aber ABWEHR_WEIT mal Kartenmaß weit. Das Kartenmaß wächst darum genau mit dem
-- Abstand der Basen – die Abwehr hat so auf der längeren Bahn wieder gleich viel Zeit.
local D: any = require(script.Parent.Daten)
local RD: any = require(script.Parent.RaketenDaten)

local F = {}
F.B, F.T = 702, 450 -- Breite (x) und Tiefe (z), beides Vielfache von 1,5 (Feld der Wegsuche)
F.KERN = 276 -- so weit ist jeder Kern von der Mitte entfernt
F.TIEF, F.UNTEN, F.DECKE = -6, -12, -4 -- Grabensohle, Tunnelboden, Unterkante der Tunneldecke
F.GRUND = -14 -- Unterkante des Bodens
F.TEAM = { Color3.fromRGB(255, 90, 78), Color3.fromRGB(77, 141, 255) } -- links Rot, rechts Blau (wie Weltding.TEAM)

export type Rechteck = { x0: number, x1: number, z0: number, z1: number }
-- Senke: ebener Boden (y) oder schräg: y an der Seite „von“, y1 gegenüber, quer = in x-Richtung. rand: Wanne mit Böschungen dieser Breite an x- und z-Seiten
export type Senke = { x0: number, x1: number, z0: number, z1: number, y: number, y1: number?, quer: boolean?, bx: number?, bz: number?, art: string }
export type Oeffnung = { seite: string, m: number, b: number, u: number, o: number, tuer: boolean }
export type Haus = { id: string, x0: number, x1: number, z0: number, z1: number, h: number, d: number, stoff: string, dach: string, oeff: { Oeffnung }, raum: boolean, seite: number }
export type Wand = { x0: number, x1: number, z0: number, z1: number, y0: number, y1: number, stoff: string, art: string }

function F.spiegel(p: Vector3): Vector3 return Vector3.new(-p.X, p.Y, p.Z) end

-- ---------- Senken: Gräben, Rampen, Trichter, Flussbett ----------
local SENKEN: { Senke } = {}
F.SENKEN = SENKEN
local function senke(x0: number, x1: number, z0: number, z1: number, y: number, art: string, y1: number?, quer: boolean?, bx: number?, bz: number?)
	table.insert(SENKEN, { x0 = x0, x1 = x1, z0 = z0, z1 = z1, y = y, y1 = y1, quer = quer, bx = bx, bz = bz, art = art })
	if x0 < 0 and x1 <= 0 then
		-- gespiegelt (eine Schräge in x-Richtung fällt dort andersherum)
		if quer and y1 then
			table.insert(SENKEN, { x0 = -x1, x1 = -x0, z0 = z0, z1 = z1, y = y1, y1 = y, quer = true, art = art })
		else
			table.insert(SENKEN, { x0 = -x1, x1 = -x0, z0 = z0, z1 = z1, y = y, y1 = y1, quer = quer, bx = bx, bz = bz, art = art })
		end
	end
end
local G = F.TIEF
local function graben(x0: number, x1: number, z0: number, z1: number) senke(x0, x1, z0, z1, G, "graben") end
-- Ausstieg: Rampe vom Grabenrand nach außen. nach: "n"/"s" – dort liegt oben. rand = z des Grabenrands
local function ausstieg(x: number, rand: number, nach: string)
	if nach == "n" then senke(x - 3, x + 3, rand - 9, rand, 0, "rampe", G) else senke(x - 3, x + 3, rand, rand + 9, G, "rampe", 0) end
end
local function ausstiegX(z: number, rand: number, nach: string)
	if nach == "w" then senke(rand - 9, rand, z - 3, z + 3, 0, "rampe", G, true) else senke(rand, rand + 9, z - 3, z + 3, G, "rampe", 0, true) end
end
-- Schützennische: drei Stufen hinauf, oben steht man bis zur Brust gedeckt und schaut über den Rand
local function nische(x: number, rand: number, nach: string)
	local s = if nach == "n" then -1 else 1
	local ab = rand
	for i, t in { 1.5, 1.5, 3 } do
		local bis = ab + s * t
		senke(x - 3, x + 3, math.min(ab, bis), math.max(ab, bis), G + i * 1.2, "nische")
		ab = bis
	end
end
local function nischeX(z: number, rand: number, nach: string)
	local s = if nach == "w" then -1 else 1
	local ab = rand
	for i, t in { 1.5, 1.5, 3 } do
		local bis = ab + s * t
		senke(math.min(ab, bis), math.max(ab, bis), z - 3, z + 3, G + i * 1.2, "nische")
		ab = bis
	end
end

-- Grabenlinie im Norden: läuft im Zickzack von Basis zu Basis
senke(-225, -216, -78, -70.5, 0, "rampe", G, true)
graben(-216, -172.5, -78, -70.5)
graben(-180, -172.5, -90, -78)
graben(-172.5, -136.5, -90, -82.5)
graben(-144, -136.5, -82.5, -70.5)
graben(-136.5, -57, -78, -70.5)
graben(-64.5, -57, -90, -78)
graben(-57, -21, -90, -82.5)
graben(-28.5, -21, -82.5, -70.5)
graben(-21, 21, -78, -70.5)
ausstieg(-204, -70.5, "s")
ausstieg(-189, -78, "n")
ausstieg(-162, -82.5, "s")
ausstieg(-151.5, -90, "n")
ausstieg(-130.5, -78, "n")
ausstieg(-117, -70.5, "s")
ausstieg(-81, -78, "n")
ausstieg(-73.5, -70.5, "s")
ausstieg(-46.5, -82.5, "s")
ausstieg(-34.5, -90, "n")
ausstieg(-175.5, -90, "n")
ausstieg(-99, -78, "n")
ausstieg(-15, -70.5, "s")
senke(-3, 3, -70.5, -61.5, G, "rampe", 0)
nische(-196.5, -78, "n")
nische(-141, -90, "n")
nische(-88.5, -70.5, "s")
nische(-12, -78, "n")
-- vordere Gräben links und rechts der Mitte, zum Gegner hin mit Schützennischen
graben(-102, -94.5, -70.5, -46.5)
graben(-111, -102, -54, -46.5)
graben(-111, -103.5, -46.5, -21)
senke(-111, -103.5, -21, -12, G, "rampe", 0)
ausstiegX(-37.5, -111, "w")
nischeX(-60, -94.5, "o")
nischeX(-30, -103.5, "o")
ausstiegX(-43.5, -103.5, "o")
senke(-111, -103.5, 12, 21, 0, "rampe", G)
graben(-111, -103.5, 21, 43.5)
graben(-103.5, -94.5, 36, 43.5)
graben(-102, -94.5, 43.5, 55.5)
nischeX(27, -103.5, "o")
ausstiegX(33, -111, "w")
nischeX(48, -94.5, "o")
ausstiegX(48, -102, "w")
-- hinunter in den Tunnel
senke(-102, -94.5, 55.5, 66, G, "schacht", F.UNTEN)
senke(-219, -198, 66, 75, 0, "schacht", F.UNTEN, true)
senke(-4.5, 4.5, 36, 58.5, 0, "schacht", F.UNTEN)
senke(-4.5, 4.5, 82.5, 105, F.UNTEN, "schacht", 0)

-- Trichter
local function trichter(x: number, z: number, g: number, tief: number, nass: boolean?)
	senke(x - g / 2, x + g / 2, z - g / 2, z + g / 2, -tief, if nass then "teich" else "trichter", nil, nil, tief * 2, tief * 2)
end
trichter(-180, -22.5, 15, 3)
trichter(-187.5, 33, 18, 3)
trichter(-130.5, 10.5, 18, 3)
trichter(-79.5, -21, 18, 3.6, true)
trichter(-72, 9, 15, 2.4)
trichter(-81, 54, 15, 3)
trichter(-34.5, 49.5, 18, 3.6, true)
trichter(-39, -54, 15, 3)
trichter(-150, 100.5, 18, 3)
trichter(-49.5, 97.5, 15, 3)
trichter(-172.5, -126, 18, 3.6, true)
trichter(-70.5, -117, 15, 3)
trichter(-133.5, -202.5, 15, 3)
-- trockenes Flussbett im Norden, flache Ufer; die Brücke darüber ist zerstört, ihre Köpfe stehen noch
F.FLUSS = { x = 24, bett = 13.5, z0 = -222, z1 = -109.5, y = -4.5, bz0 = -171, bz1 = -159, kopf = 12 }
senke(-24, 24, -222, -171, -4.5, "fluss", nil, nil, 10.5, 0)
senke(-24, 24, -159, -109.5, -4.5, "fluss", nil, nil, 10.5, 0)
senke(-12, 12, -171, -159, -4.5, "fluss")

-- ---------- Tunnel (eigene Ebene) ----------
F.TUNNEL = {
	{ x0 = -198, x1 = 198, z0 = 66, z1 = 75 },
	{ x0 = -18, x1 = 18, z0 = 58.5, z1 = 66 },
	{ x0 = -18, x1 = 18, z0 = 75, z1 = 82.5 },
} :: { Rechteck }
-- Mündungen: quer = die Linie steht bei x = wo und reicht von z a bis b; innen = auf welcher Seite der Tunnel liegt
F.TORE = {
	{ quer = true, wo = -198, a = 66, b = 75, innen = 1 },
	{ quer = true, wo = 198, a = 66, b = 75, innen = -1 },
	{ quer = false, wo = 66, a = -102, b = -94.5, innen = 1 },
	{ quer = false, wo = 66, a = 94.5, b = 102, innen = 1 },
	{ quer = false, wo = 58.5, a = -4.5, b = 4.5, innen = 1 },
	{ quer = false, wo = 82.5, a = -4.5, b = 4.5, innen = -1 },
}

-- ---------- Häuser, Räume, Mauern ----------
local HAEUSER: { Haus } = {}
F.HAEUSER = HAEUSER
local function gegenseite(s: string): string return if s == "w" then "o" elseif s == "o" then "w" else s end
local function haus(id: string, x0: number, x1: number, z0: number, z1: number, h: number, d: number, stoff: string, dach: string, raum: boolean, oeff: { { any } })
	for seite = 0, 1 do
		local l: { Oeffnung } = {}
		for _, q in oeff do
			local s, m = q[1], q[2]
			if seite == 1 then
				if s == "n" or s == "s" then m = -m end
				s = gegenseite(s)
			end
			table.insert(l, { seite = s, m = m, b = q[3], u = q[4] or 0, o = q[5] or 7.6, tuer = (q[4] or 0) == 0 })
		end
		table.insert(HAEUSER, { id = id, x0 = if seite == 0 then x0 else -x1, x1 = if seite == 0 then x1 else -x0, z0 = z0, z1 = z1, h = h, d = d, stoff = stoff, dach = dach, oeff = l, raum = raum, seite = seite })
		if x0 == -x1 then break end
	end
end
-- Basis: fünf Räume rund um den Hof
haus("lager", -351, -318, -21, 21, 13, 1.5, "beton", "halle", true, { { "o", 0, 21, 0, 10.5 }, { "n", -330, 7.5 }, { "s", -330, 7.5 } })
haus("kommando", -312, -276, -79.5, -51, 11, 1.5, "beton", "platte", true, { { "s", -294, 9 }, { "o", -65.25, 7.5 }, { "s", -304.5, 6, 3.4, 6.4 }, { "s", -283.5, 6, 3.4, 6.4 }, { "n", -303, 9, 3.4, 5.4 }, { "n", -285, 9, 3.4, 5.4 } })
haus("funk", -267, -240, -79.5, -55.5, 10, 1.5, "blech", "platte", true, { { "w", -65.25, 7.5 }, { "s", -252, 7.5 }, { "o", -67.5, 6, 3.4, 6.2 }, { "n", -253.5, 9, 3.4, 5.4 } })
haus("werkstatt", -312, -273, 51, 79.5, 12, 1.5, "blech", "saege", true, { { "n", -291, 15, 0, 9 }, { "o", 65.25, 7.5 }, { "s", -300, 9, 3.4, 5.4 }, { "s", -285, 9, 3.4, 5.4 } })
haus("schlaf", -264, -240, 55.5, 79.5, 10, 1.5, "holz", "platte", true, { { "w", 65.25, 7.5 }, { "n", -252, 7.5 }, { "o", 67.5, 6, 3.4, 6.2 }, { "s", -252, 9, 3.4, 5.4 } })
-- Bunker mit Schießscharten (Schlitz von 3 bis 4,7: im Stehen schießt man hinaus)
haus("bunker_n", -160.5, -142.5, -49.5, -34.5, 7.5, 1.5, "beton", "bunker", true, { { "w", -42, 6 }, { "s", -154.5, 6 }, { "o", -42, 10.5, 3, 4.7 }, { "n", -151.5, 9, 3, 4.7 }, { "s", -147, 4.5, 3, 4.7 } })
haus("bunker_s", -160.5, -142.5, 34.5, 49.5, 7.5, 1.5, "beton", "bunker", true, { { "w", 42, 6 }, { "n", -154.5, 6 }, { "o", 42, 10.5, 3, 4.7 }, { "s", -151.5, 9, 3, 4.7 }, { "n", -147, 4.5, 3, 4.7 } })
haus("bunker_v", -60, -43.5, -33, -18, 7.5, 1.5, "beton", "bunker", true, { { "w", -25.5, 6 }, { "s", -54, 6 }, { "o", -25.5, 9, 3, 4.7 }, { "n", -51.75, 9, 3, 4.7 } })
-- Dorf im Süden
haus("haus_a", -192, -168, 135, 154.5, 10, 1.2, "putz", "giebel", true, { { "s", -184.5, 6 }, { "n", -175.5, 6 }, { "o", 145.5, 6, 3.4, 6.6 }, { "s", -174, 4.5, 3.4, 6.6 }, { "w", 145.5, 6, 3.4, 6.6 } })
haus("haus_b", -151.5, -120, 178.5, 201, 11, 1.2, "ziegel", "giebel", true, { { "n", -136.5, 7.5 }, { "w", 190.5, 6 }, { "n", -145.5, 4.5, 3.4, 6.6 }, { "n", -127.5, 4.5, 3.4, 6.6 }, { "o", 190.5, 6, 3.4, 6.6 } })
haus("haus_c", -111, -87, 129, 153, 10, 1.2, "ziegel", "ruine", true, { { "s", -99, 7.5 }, { "o", 136.5, 6 }, { "w", 141, 6, 3.4, 6.6 }, { "s", -92.25, 4.5, 3.4, 6.6 } })
haus("haus_d", -75, -49.5, 177, 199.5, 11, 1.2, "putz", "giebel", true, { { "n", -66, 6 }, { "o", 187.5, 7.5 }, { "n", -55.5, 4.5, 3.4, 6.6 }, { "w", 187.5, 6, 3.4, 6.6 } })
haus("haus_e", -52.5, -30, 124.5, 147, 10, 1.2, "putz", "ruine", true, { { "s", -43.5, 6 }, { "w", 136.5, 6 }, { "o", 136.5, 6, 3.4, 6.6 } })
-- Feldlager im Norden: zwei Zelte, vorn und hinten offen
haus("zelt_a", -223.5, -205.5, -147, -129, 6.6, 0.9, "plane", "zelt", true, { { "n", -214.5, 9, 0, 6.6 }, { "s", -214.5, 9, 0, 6.6 } })
haus("zelt_b", -223.5, -205.5, -180, -162, 6.6, 0.9, "plane", "zelt", true, { { "n", -214.5, 9, 0, 6.6 }, { "s", -214.5, 9, 0, 6.6 } })

local WAENDE: { Wand } = {}
F.WAENDE = WAENDE
local function wand(x0: number, x1: number, z0: number, z1: number, y0: number, y1: number, stoff: string, art: string)
	table.insert(WAENDE, { x0 = x0, x1 = x1, z0 = z0, z1 = z1, y0 = y0, y1 = y1, stoff = stoff, art = art })
	if x0 ~= -x1 then table.insert(WAENDE, { x0 = -x1, x1 = -x0, z0 = z0, z1 = z1, y0 = y0, y1 = y1, stoff = stoff, art = art }) end
end
F.wand = wand
-- Mauer um die Basis mit fünf Toren (Osten dreimal, Norden, Süden)
for _, s in { -1, 1 } do
	local function z(a: number, b: number): (number, number) return math.min(a * s, b * s), math.max(a * s, b * s) end
	local a, b = z(79.5, 58.5)
	wand(-235.5, -234, a, b, 0, 8, "beton", "basismauer")
	a, b = z(48, 10.5)
	wand(-235.5, -234, a, b, 0, 8, "beton", "basismauer")
	a, b = z(79.5, 78)
	wand(-240, -235.5, a, b, 0, 8, "beton", "basismauer")
	wand(-351, -312, a, b, 0, 8, "beton", "basismauer")
end
-- Mitte: der Steinblock unter dem Funkturm und die Mauerreste ringsum (die Maße stammen vom alten Feld – dort war der Kampf um den Turm ausgewogen)
wand(-6.25, 6.25, -6.25, 6.25, 0, 15, "beton", "turmblock")
for _, s in { -1, 1 } do
	wand(-39, -19.5, if s < 0 then -30.5 else 27.4, if s < 0 then -27.4 else 30.5, 0, 8, "ziegel", "rest")
	wand(-39, -36, if s < 0 then -27.4 else 15, if s < 0 then -15 else 27.4, 0, 8, "ziegel", "rest")
	wand(-19, -13.5, s * 16.8 - 2.75, s * 16.8 + 2.75, 0, 4.7, "beton", "klotz")
end
-- zerstörte Mauern quer im Feld und am Rand
wand(-123, -121.5, -30, -18, 0, 6.5, "ziegel", "rest")
wand(-133.5, -121.5, -31.5, -30, 0, 5, "ziegel", "rest")
wand(-201, -199.5, -48, -33, 0, 7, "beton", "rest")
wand(-201, -199.5, 45, 57, 0, 7, "beton", "rest")
wand(-120, -105, 84, 85.5, 0, 6, "ziegel", "rest")
wand(-73.5, -60, 114, 115.5, 0, 6, "ziegel", "rest")
wand(-156, -141, 118.5, 120, 0, 5.5, "ziegel", "rest")
wand(-216, -214.5, 120, 141, 0, 6, "ziegel", "rest")
wand(-100.5, -88.5, -103.5, -102, 0, 5.5, "beton", "rest")
wand(-18, -16.5, 175.5, 193.5, 0, 6, "ziegel", "rest")
wand(-321, -301.5, 142.5, 144, 0, 7, "beton", "rest")
wand(-321, -319.5, 144, 162, 0, 6, "beton", "rest")

-- ---------- Dinge auf dem Feld (feste Kästen; das Aussehen baut RkBau) ----------
-- { Art, x, z, Breite, Tiefe, Höhe, Drehung in Vierteln }
export type Ding = { art: string, x: number, z: number, b: number, t: number, h: number, dreh: number, seite: number }
local DINGE: { Ding } = {}
F.DINGE = DINGE
local function ding(art: string, x: number, z: number, b: number, t: number, h: number, dreh: number?)
	table.insert(DINGE, { art = art, x = x, z = z, b = b, t = t, h = h, dreh = dreh or 0, seite = 0 })
	if x ~= 0 then table.insert(DINGE, { art = art, x = -x, z = z, b = b, t = t, h = h, dreh = dreh or 0, seite = 1 }) end
end
ding("panzer", -88.5, 25.5, 14, 9, 6)
ding("panzer", -147, -8, 14, 9, 6)
ding("laster", -178, 8, 15, 6.4, 6.6)
ding("laster", -118, 166, 15, 6.4, 6.6)
ding("laster", -190, -112, 15, 6.4, 6.6)
ding("rumpf", -107, -153, 38, 8, 8)
ding("fluegel", -98, -136.5, 8, 21, 2.6)
ding("triebwerk", -76, -139, 7, 5, 4.6)
ding("wachturm", -222, -39, 6, 6, 20)
ding("wachturm", -222, 39, 6, 6, 20)
ding("wachturm", -147, 150, 6, 6, 17)
ding("funkmast", -196, -160, 4, 4, 26)
ding("wasserturm", 0, 193, 12, 12, 24)
ding("brunnen", 0, 135, 8, 8, 3)
for _, q in { { -168, -55 }, { -168, 57 }, { -120, -6 }, { -64, 39 }, { -66, -48 }, { -30, 6 }, { -165, 21 }, { -210, 15 }, { -210, -15 }, { -52, 66 }, { -126, 62 }, { -20, -45 } } do
	ding("sperre", q[1], q[2], 5, 5, 4)
end
-- Sandsäcke: überall Deckung bis zur Brust
for _, q in {
	{ -218, -9, 1.8, 9 }, { -218, 9, 1.8, 9 }, { -192, 0, 1.8, 9 }, { -166, -9, 1.8, 8 }, { -117, 20, 1.8, 8 }, { -88, -4, 1.8, 9 }, { -58, 0, 1.8, 9 }, { -45, 22.5, 9, 1.8 }, { -51, -8, 9, 1.8 },
	{ -60, 24, 1.8, 9 }, { -26, -3, 1.8, 7 }, { -10, 33, 1.8, 9 }, { -12, -42, 9, 1.8 }, { -230, -96, 9, 1.8 }, { -230, 96, 9, 1.8 }, { -250, -90, 9, 1.8 }, { -250, 90, 9, 1.8 },
	{ -204, 100, 9, 1.8 }, { -180, 165, 1.8, 8 }, { -84, 171, 1.8, 8 }, { -24, 159, 1.8, 9 }, { -120, 105, 9, 1.8 }, { -84, 90, 9, 1.8 }, { -20, 112, 9, 1.8 }, { -157, -145, 1.8, 9 },
	{ -200, -100, 9, 1.8 }, { -110, -106, 9, 1.8 }, { -47, -128, 1.8, 9 }, { -47, -150, 1.8, 9 }, { -60, -185, 9, 1.8 }, { -145, -170, 1.8, 9 }, { -252, 33, 9, 1.8 }, { -252, -33, 9, 1.8 },
} do ding("saecke", q[1], q[2], q[3], q[4], 3.4) end
for _, q in { { -345, -36 }, { -345, 36 }, { -330, -72 }, { -318, 45 }, { -228, -66 }, { -228, 66 }, { -199, -136 }, { -199, -170 }, { -163, 152 }, { -114, 190 }, { -84, 142 }, { -40, 187 }, { -160, 165 }, { -230, -200 }, { -135, -60 }, { -160, 0 }, { -99, 0 }, { -230, 190 }, { -200, 200 }, { -101, 208 } } do
	ding("kisten", q[1], q[2], 5, 5, 4.4)
end
for _, q in { { -340, -66 }, { -340, 66 }, { -322, 75 }, { -231, 24 }, { -231, -24 }, { -164, -30 }, { -139, 54 }, { -84, 160 }, { -114, 133 }, { -30, 172 }, { -196, 160 }, { -200, -190 }, { -170, -175 }, { -62, -160 }, { -150, -106 } } do
	ding("faesser", q[1], q[2], 4.4, 4.4, 3.4)
end
-- alter Fuhrpark in der Ecke hinter dem Dorf
ding("laster", -278, 158, 15, 6.4, 6.6)
ding("panzer", -308, 186, 14, 9, 6)
ding("saecke", -246, 172, 1.8, 9, 3.4)
ding("saecke", -286, 134, 9, 1.8, 3.4)
ding("kisten", -262, 176, 5, 5, 4.4)
ding("faesser", -292, 170, 4.4, 4.4, 3.4)
ding("sperre", -254, 142, 5, 5, 4)
ding("saecke", -300, -150, 1.8, 9, 3.4)
ding("kisten", -304, -120, 5, 5, 4.4)
for _, q in { { -334, 150, 17 }, { -326, 206, 21 }, { -258, 204, 15 }, { -228, 200, 19 }, { -240, 122, 16 } } do ding("baum", q[1], q[2], 1.8, 1.8, q[3]) end
-- verbrannter Wald im Norden: Stämme aus Rohr und Blech, unregelmäßig verteilt (eigener Zufall, immer gleich)
do
	local saat = 4711
	local function zu(): number
		saat = (saat * 48271) % 2147483647
		return saat / 2147483647
	end
	local zahl = 0
	F.BAEUME = {} :: { { number } }
	for _ = 1, 900 do
		if zahl >= 36 then break end
		local x, z = -30 - zu() * 312, -216 + zu() * 112
		local frei = true
		local function weg(x0: number, x1: number, z0: number, z1: number, r: number) if x > x0 - r and x < x1 + r and z > z0 - r and z < z1 + r then frei = false end end
		for _, s in SENKEN do weg(s.x0, s.x1, s.z0, s.z1, 4) end
		for _, h in HAEUSER do weg(h.x0, h.x1, h.z0, h.z1, 7) end
		for _, w in WAENDE do weg(w.x0, w.x1, w.z0, w.z1, 6) end
		for _, d in DINGE do weg(d.x - d.b / 2, d.x + d.b / 2, d.z - d.t / 2, d.z + d.t / 2, 6) end
		for _, b in F.BAEUME do weg(b[1], b[1], b[2], b[2], 9) end
		-- die Wege im Wald bleiben breit
		weg(-280, -262, -225, -79, 0)
		weg(-262, -30, -166, -154, 0)
		if frei then
			zahl += 1
			local h = 13 + math.floor(zu() * 12)
			table.insert(F.BAEUME, { x, z, h })
			ding("baum", x, z, 1.8, 1.8, h)
		end
	end
end

-- ---------- Zahlen des Spiels umstellen ----------
local MASS: number = D.MASS -- 16 Spiel-Einheiten = 1 Stud
local function ex(x: number): number return (x + F.B / 2) * MASS end
local function ez(z: number): number return (z + F.T / 2) * MASS end
F.einheiten = function(x: number, z: number): (number, number) return ex(x), ez(z) end
-- Basis: Die sechs Bauplätze, der Schacht und die drei Startpunkte liegen vom Kern aus wie bisher (Radien 337, 288, 231 und 187 Einheiten), nur schaut
-- die Basis jetzt gerade zum Gegner statt schräg aus der Ecke
local WINKEL = { -18, 18, -55, 55, -100, 100 }
local basen: { any } = {}
for i = 0, 1 do
	local s = if i == 0 then -1 else 1
	local kx = s * F.KERN
	local function bei(grad: number, r: number): { number } -- 0 Grad = zum Gegner
		local w = math.rad(grad)
		return { ex(kx - s * math.cos(w) * r / MASS), ez(math.sin(w) * r / MASS) }
	end
	local slots, sp = {}, {}
	for j, w in WINKEL do slots[j] = bei(w, 337) end
	for j, q in { { -38, 231 }, { 38, 231 }, { 0, 187 } } do sp[j] = bei(q[1], q[2]) end
	basen[i + 1] = { x = ex(kx), y = ez(0), f = if i == 0 then 0 else math.pi, slots = slots, silo = bei(180, 288), sp = sp }
end
-- 3 und 4 sind keine Basen, sondern die beiden Stellen mit dem meisten Schrott (wie bisher die leeren Ecken): Marktplatz und Flussbett
basen[3] = { x = ex(0), y = ez(156), f = 0 }
basen[4] = { x = ex(0), y = ez(-141), f = 0 }
RD.BASEN = basen
RD.KARTENMASS = RD.KARTENMASS * (2 * F.KERN) / Vector3.new(6000, 0, 3425).Magnitude * MASS -- (alter Abstand der Kerne: 6000 × 3425 Einheiten)

-- Waffenständer: gleiche Zahl und gleiche Waffen wie bisher
local STAENDER: { any } = {}
local function stand(k: number, x: number, z: number)
	table.insert(STAENDER, { k = k, x = ex(x), y = ez(z) })
	if x ~= 0 then table.insert(STAENDER, { k = k, x = ex(-x), y = ez(z) }) end
end
stand(0, -244.5, -44)
stand(0, -244.5, 44)
stand(1, -207, 0)
stand(2, -126, -46)
stand(2, -126, 48)
stand(3, 0, -99)
stand(3, 0, 117)
stand(5, 0, -45)
stand(5, 0, 24)
stand(4, -19.5, 0)
RD.STAENDER = STAENDER

-- Schrott: { x, z, Tiefe } – auch in Gräben und im Tunnel
local SCHROTT: { any } = {}
for _, q in {
	{ -322, -62 }, { -322, 60 }, { -255, -96 }, { -252, 104 }, { -207, -28 }, { -200, 24 }, { -160, -98 }, { -154, -74, -6 }, { -126, -88, 0 }, { -114, -30, -6 }, { -98, 50, -6 },
	{ -140, 70.5, -12 }, { -50, 70.5, -12 }, { -170, 120 }, { -140, 160 }, { -100, 182 }, { -60, 158 }, { -185, -150 }, { -128, -128 }, { -64, -172 }, { -66, -4 }, { -44, 8 }, { -150, 26 }, { -90, -42 },
} do
	table.insert(SCHROTT, { ex(q[1]), ez(q[2]), q[3] or 0 })
	table.insert(SCHROTT, { ex(-q[1]), ez(q[2]), q[3] or 0 })
end
RD.SCHROTT = SCHROTT

F.STOER = Vector3.new(-309, 0, -36) -- Störsender (RkZusatz.STOER_ORT)
F.KISTEN = { { -63, 51 }, { 63, 51 }, { -117, -96 }, { 117, -96 }, { -100, 112 }, { 100, 112 } } -- Landeplätze der Versorgungskiste (paarweise gleich weit von beiden Basen)

-- ---------- Wege der Bots von Basis zu Basis ----------
-- Punkte für die linke Seite auf dem Weg nach rechts; für die rechte gespiegelt. y < −9 = im Tunnel
F.ROUTEN = {
	{ id = "feld", p = { { -222, 0 }, { -137, -18 }, { -61, 16 }, { 61, 16 }, { 137, -18 }, { 222, 0 } } },
	{ id = "graben", p = { { -221, -74 }, { -160, -86, -6 }, { -99, -74, -6 }, { 0, -74, -6 }, { 99, -74, -6 }, { 160, -86, -6 }, { 221, -74 } } },
	{ id = "tunnel", p = { { -224, 70.5 }, { -150, 70.5, -12 }, { 0, 70.5, -12 }, { 150, 70.5, -12 }, { 224, 70.5 } } },
	{ id = "dorf", p = { { -262, 88 }, { -190, 128 }, { -104, 160 }, { 0, 160 }, { 104, 160 }, { 190, 128 }, { 262, 88 } } },
	{ id = "wald", p = { { -264, -92 }, { -196, -114 }, { -120, -132 }, { 0, -128, -4.5 }, { 120, -132 }, { 196, -114 }, { 264, -92 } } },
} :: { { id: string, p: { { number } } } }
function F.route(nr: number, seite: number): { Vector3 }
	local l: { Vector3 } = {}
	for i, q in F.ROUTEN[nr].p do l[i] = Vector3.new(if seite == 0 then q[1] else -q[1], q[3] or 0, q[2]) end
	return l
end
-- Wachpunkte der Verteidiger: in den Räumen, an den Toren, in den Bunkern und an den Mündungen davor
F.WACHEN = {
	{ -294, -55 }, { -254, -66 }, { -292, 64 }, { -252, 66 }, { -334, 12 }, { -240, 0 }, { -238, -53 }, { -238, 53 }, { -271, -84 }, { -268, 84 }, { -222, -6 }, { -224, 70.5 }, { -204, -74, -6 }, { -154, -42 }, { -154, 42 },
} :: { { number } }

-- ---------- Plätze für das, was noch kommt ----------
export type Platz = { id: string, x: number, z: number, y: number, b: number, t: number, blick: number, seite: number }
local PLAETZE: { Platz } = {}
F.PLAETZE = PLAETZE
local function platz(id: string, x: number, z: number, b: number, t: number, blick: number?, y: number?)
	for s = 0, 1 do
		table.insert(PLAETZE, { id = id .. (if s == 0 then "_rot" else "_blau"), x = if s == 0 then x else -x, z = z, y = y or 0, b = b, t = t, blick = if s == 0 then blick or 0 else 180 - (blick or 0), seite = s })
	end
end
platz("abfang_1", -327, -33, 8, 8)
platz("abfang_2", -327, 33, 8, 8)
platz("flak_1", -240, -27, 6, 6)
platz("flak_2", -240, 27, 6, 6)
platz("schild", -309, 36, 6, 6)
platz("radar", -340, -54, 8, 8)
platz("mg_turm_1", -222, -22, 5, 5)
platz("mg_turm_2", -222, 22, 5, 5)
platz("moerser_1", -226, 54, 5, 5)
platz("moerser_2", -226, -54, 5, 5)
platz("flammen_1", -210, 62, 4, 4)
platz("flammen_2", -231, -84, 4, 4)
platz("sandsack_1", -208, -24, 2.4, 9)
platz("sandsack_2", -208, 24, 2.4, 9)
platz("sandsack_3", -135, 30, 2.4, 9)
platz("draht_1", -204, -53, 12, 3)
platz("draht_2", -204, 84, 12, 3)
platz("draht_3", -124.5, -57, 3, 12)
platz("minen_1", -192, -42, 12, 12)
platz("minen_2", -171, 72, 12, 12)
platz("minen_3", -150, 10, 10, 10)
platz("reparatur", -291, 58, 6, 6)
platz("munition", -324, -14, 4, 4)
platz("munition_vorn", -146, -38, 3, 3)
platz("heilung", -266, 43, 4, 4) -- im Hof: Im engen Schlafraum kam man nicht rundherum
platz("heilung_vorn", -156, 46, 3, 3)
platz("taeusch_1", -330, 88, 9, 9)
platz("taeusch_2", -330, -88, 9, 9)
platz("taeusch_3", -300, 110, 9, 9)

-- ---------- Bodenhöhe ----------
-- Höhe einer Senke an dieser Stelle
function F.senkeHoehe(s: Senke, x: number, z: number): number
	local y1 = s.y1
	if y1 then
		local a = if s.quer then (x - s.x0) / (s.x1 - s.x0) else (z - s.z0) / (s.z1 - s.z0)
		return s.y + (y1 - s.y) * math.clamp(a, 0, 1)
	end
	local y = s.y
	local bx, bz = s.bx or 0, s.bz or 0
	if bx > 0 then y = math.max(y, s.y * math.max(0, math.min(x - s.x0, s.x1 - x)) / bx) end
	if bz > 0 then y = math.max(y, s.y * math.max(0, math.min(z - s.z0, s.z1 - z)) / bz) end
	return y
end

-- Boden unter freiem Himmel (nie der Tunnel): 0 auf dem Feld, tiefer in Gräben, Trichtern und im Flussbett. Alles, was auf dem Feld liegt, steht darauf
function F.boden(x: number, z: number): number
	for _, s in SENKEN do
		if x >= s.x0 and x <= s.x1 and z >= s.z0 and z <= s.z1 then return F.senkeHoehe(s, x, z) end
	end
	return 0
end

-- Steile Ränder der Senken: überall, wo es zwischen zwei Seiten einer Kante mehr als eine Stufe hinuntergeht. quer = Kante bei festem x (= wo),
-- aussen = Richtung aus der Senke heraus, y0/y1 = Boden der Senke an den beiden Enden, oben = Höhe dahinter
export type Kante = { quer: boolean, wo: number, a: number, b: number, aussen: number, y0: number, y1: number, oben: number, art: string }
F.STUFE = 1.25 -- so hoch steigt jeder ohne Sprung
F.KANTEN = {} :: { Kante }
do
	local function hoch(x: number, z: number): number
		for _, s in SENKEN do
			if x > s.x0 and x < s.x1 and z > s.z0 and z < s.z1 then return F.senkeHoehe(s, x, z) end
		end
		return 0
	end
	for _, s in SENKEN do
		for seite = 1, 4 do
			local q = seite <= 2
			local wo = if seite == 1 then s.x0 elseif seite == 2 then s.x1 elseif seite == 3 then s.z0 else s.z1
			local n = if seite == 1 or seite == 3 then -1 else 1
			local a, b = if q then s.z0 else s.x0, if q then s.z1 else s.x1
			local function innen(m: number): number return F.senkeHoehe(s, if q then wo else m, if q then m else wo) end
			local ab: number? = nil
			local oben = -99
			local function zu(bis: number)
				local v = ab
				if v then table.insert(F.KANTEN, { quer = q, wo = wo, a = v, b = bis, aussen = n, y0 = innen(v), y1 = innen(bis), oben = oben, art = s.art }) end
				ab, oben = nil, -99
			end
			for i = 0, math.floor((b - a) / 1.5 + 0.5) - 1 do
				local p, bis = a + i * 1.5, a + (i + 1) * 1.5
				local steil, hier = false, -99
				for _, m in { p + 0.05, bis - 0.05 } do
					local h = hoch(if q then wo + n * 0.02 else m, if q then m else wo + n * 0.02)
					hier = math.max(hier, h)
					if h - innen(m) > F.STUFE then steil = true end
				end
				for _, t in F.TORE do -- in den Tunnel hinein ist offen
					if t.quer == q and t.wo == wo and p >= t.a - 0.01 and bis <= t.b + 0.01 then steil = false end
				end
				if ab and (not steil or hier ~= oben) then zu(p) end
				if steil and not ab then ab, oben = p, hier end
			end
			zu(b)
		end
	end
end

-- ---------- Die Karte in der alten Form (Kästen ab der Ecke): für alles, was D.RAKETENKARTE.parts liest ----------
-- Wände eines Hauses mit Türen und Fenstern als Kästen
function F.hauswaende(h: Haus): { Wand }
	local l: { Wand } = {}
	local ganz = h.stoff ~= "" -- (Zelte: nur die langen Seiten)
	for _, seite in { "n", "s", "w", "o" } do
		local quer = seite == "n" or seite == "s"
		local a, b = if quer then h.x0 else h.z0 + h.d, if quer then h.x1 else h.z1 - h.d
		local w0 = if seite == "n" then h.z0 elseif seite == "s" then h.z1 - h.d elseif seite == "w" then h.x0 else h.x1 - h.d
		local w1 = w0 + h.d
		local function dazu(p: number, q: number, y0: number, y1: number)
			if h.dach == "ruine" and y1 == h.h then -- die Mauerkrone ist abgebrochen, jedes Stück anders (auf beiden Seiten gleich)
				local m = math.sin(math.abs(p + q) * 3.7 + w0 * (if quer then 1.3 else 0) + (if quer then 0 else math.abs(w0 + h.d / 2) * 1.3)) * 43758.5453
				y1 = math.max(y0, y1 - (m - math.floor(m)) * 5)
			end
			if q - p < 0.05 or y1 - y0 < 0.05 then return end
			if quer then table.insert(l, { x0 = p, x1 = q, z0 = w0, z1 = w1, y0 = y0, y1 = y1, stoff = h.stoff, art = h.id })
			else table.insert(l, { x0 = w0, x1 = w1, z0 = p, z1 = q, y0 = y0, y1 = y1, stoff = h.stoff, art = h.id }) end
		end
		local o: { Oeffnung } = {}
		for _, q in h.oeff do if q.seite == seite then table.insert(o, q) end end
		table.sort(o, function(p: Oeffnung, q: Oeffnung): boolean return p.m < q.m end)
		local ab = a
		for _, q in o do
			local p0, p1 = math.max(a, q.m - q.b / 2), math.min(b, q.m + q.b / 2)
			if ganz then dazu(ab, p0, 0, h.h) end
			dazu(p0, p1, 0, q.u)
			dazu(p0, p1, q.o, h.h)
			ab = p1
		end
		dazu(ab, b, 0, h.h)
	end
	return l
end
local teile: { any } = {}
local function teil(x0: number, x1: number, z0: number, z1: number, y0: number, y1: number)
	table.insert(teile, { x0 + F.B / 2, z0 + F.T / 2, x1 - x0, z1 - z0, y0, y1 })
end
for _, w in WAENDE do teil(w.x0, w.x1, w.z0, w.z1, w.y0, w.y1) end
for _, h in HAEUSER do
	for _, w in F.hauswaende(h) do teil(w.x0, w.x1, w.z0, w.z1, w.y0, w.y1) end
end
for _, d in DINGE do -- (siebter Eintrag „ding“: für die Wege ein Kasten, aber nicht überall voll – unter einem Turm darf man stehen)
	teil(d.x - d.b / 2, d.x + d.b / 2, d.z - d.t / 2, d.z + d.t / 2, 0, d.h)
	teile[#teile][7] = "ding"
end
-- (dieselbe Tabelle wie bisher, damit jeder, der sie schon hat, das neue Feld sieht)
D.RAKETENKARTE.w, D.RAKETENKARTE.h, D.RAKETENKARTE.parts = F.B, F.T, teile
D.RAKETENKARTE.feld = true -- Karten.luau: diese Karte baut RkBau.luau

return F
