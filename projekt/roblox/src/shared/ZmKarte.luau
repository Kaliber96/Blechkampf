--!strict
-- Die Karte „Sperrwerk“ für Zombies: nur Daten. Räume, Treppen, Durchgänge zum Kaufen, freie Durchgänge, Einstiege der Zombies und Plätze für alles, was man kaufen kann.
-- server/ZmBau.luau baut daraus die Karte, server/ZmWege.luau rechnet darauf die Wege, shared/ZmWaren.luau legt fest, was auf den Plätzen steht.
-- Alle Maße in Studs, Kartenmitte = 0/0. Kanten liegen immer auf Vielfachen von 1,5 (so breit ist ein Feld der Wegsuche).
-- Räume teilen sich ihre Kanten: Auf jeder Kante steht eine Wand, je zur Hälfte in beiden Räumen (ZK.WAND = halbe Dicke).
local V = Vector3.new

local ZK = {}
ZK.NAME = "Sperrwerk"
ZK.B, ZK.T = 288, 177 -- Breite (x) und Tiefe (z)
ZK.PLAN = { n = ZK.NAME, th = "zmb", w = ZK.B, h = ZK.T, parts = {}, huellen = {}, formen = {}, zm = true } -- so steht sie in server/Karten.luau (Karten.aktuell)
ZK.ETAGE = 18 -- von Boden zu Boden
ZK.DECKE = 2 -- so dick ist eine Decke
ZK.WAND = 1 -- halbe Dicke einer Wand
ZK.RAMPE = 30 -- so lang ist die Schräge einer Treppe (18 hoch); davor und dahinter bleibt je ein Podest
function ZK.podest(t: any): number return (t.z1 - t.z0 - ZK.RAMPE) / 2 end

export type Raum = { n: string, ebene: number, x0: number, x1: number, z0: number, z1: number, y: number, start: boolean?, himmel: boolean?, hoch: number?, stil: string }
export type Treppe = { n: string, x0: number, x1: number, z0: number, z1: number, unten: number, oben: number, auf: number, raum: string } -- auf: 1 = steigt nach +z, -1 = nach -z; raum: zu welchem Raum sie gehört
export type Tuer = { id: string, n: string, von: string, nach: string, a: string, b: string, pos: Vector3, breite: number, hoch: number, preis: number, art: string, quer: boolean }
export type Platz = { art: string, raum: string, pos: Vector3, blick: number, wand: boolean }
export type Einstieg = { raum: string, pos: Vector3, blick: number, art: string }

-- ---------- Räume ----------
-- ebene: -1 Keller, 0 Erdgeschoss, 1 Obergeschoss, 2 Dach. himmel = oben offen. hoch = lichte Höhe, wenn nicht wie üblich 16
local E: { [number]: number } = { [-1] = -18, [0] = 0, [1] = 18, [2] = 36 }
ZK.HOEHE = E
local N0, N1, M1, S1 = -88.5, -25.5, 25.5, 88.5 -- drei Reihen: Nord, Mitte, Süd
local function r(n: string, ebene: number, x0: number, x1: number, z0: number, z1: number, stil: string, mehr: any?): Raum
	local a: any = mehr or {}
	return { n = n, ebene = ebene, x0 = x0, x1 = x1, z0 = z0, z1 = z1, y = E[ebene], start = a.start, himmel = a.himmel, hoch = a.hoch, stil = stil }
end
ZK.RAEUME = {
	-- Erdgeschoss
	halle = r("Start-Halle", 0, -33, 33, N1, M1, "halle", { start = true }),
	umkl = r("Umkleide", 0, -69, -33, N1, M1, "umkl", { start = true }),
	pforte = r("Pforte", 0, -51, -15, M1, S1, "pforte", { start = true }),
	kantine = r("Kantine", 0, 33, 81, N1, M1, "kantine"),
	giess = r("Gießerei", 0, -45, 45, N0, N1, "giess", { hoch = 34 }),
	kraft = r("Kraftwerk", 0, 45, 108, N0, N1, "kraft"),
	kohle = r("Kohlebunker", 0, 108, 144, N0, N1, "kohle"),
	hof = r("Werkshof", 0, -144, -60, N0, N1, "hof", { himmel = true }),
	lager = r("Lager", 0, -144, -84, N1, M1, "lager"),
	band = r("Montageband", 0, -144, -51, M1, S1, "band"),
	werk = r("Werkstatt", 0, 0, 54, M1, S1, "werk"),
	fuhr = r("Fuhrpark", 0, 54, 144, M1, S1, "fuhr"),
	lade = r("Ladezone", 0, 96, 144, N1, M1, "lade"),
	-- Obergeschoss
	galerie = r("Galerie", 1, -45, 45, -43.5, N1, "galerie"),
	leit = r("Leitstand", 1, 45, 108, N0, N1, "leit"),
	server = r("Serverraum", 1, 108, 144, N0, N1, "server"),
	labor = r("Labor", 1, -144, -78, N1, M1, "labor"),
	lack = r("Lackiererei", 1, -78, -33, N1, M1, "lack"),
	ruhe = r("Ruheraum", 1, -33, 33, N1, M1, "ruhe"),
	buero = r("Büro", 1, 33, 81, N1, M1, "buero"),
	pruef = r("Prüfstand", 1, 81, 144, N1, M1, "pruef"),
	funk = r("Funkraum", 1, -144, -111, M1, S1, "funk"),
	training = r("Trainingsraum", 1, -96, -15, M1, S1, "training"),
	modell = r("Modellbau", 1, 0, 66, M1, S1, "modell"),
	archiv = r("Archiv", 1, 81, 144, M1, S1, "archiv"),
	-- Dach
	dachw = r("Landeplatz", 2, -144, 0, N1, M1, "dachw", { himmel = true }),
	dacho = r("Kühltürme", 2, 0, 144, N1, M1, "dacho", { himmel = true }),
	-- Keller
	kuehl = r("Kühlhaus", -1, -144, -84, N1, M1, "kuehl"),
	vorrat = r("Vorratskeller", -1, -69, 0, N1, M1, "vorrat"),
	pumpe = r("Pumpenraum", -1, 0, 81, N1, M1, "pumpe"),
	teile = r("Ersatzteile", -1, 96, 144, N1, M1, "teile"),
	bahn = r("U-Bahnsteig", -1, -144, 0, M1, S1, "bahn"),
	tunnel = r("Tunnel", -1, 0, 144, M1, S1, "tunnel"),
	heiz = r("Heizkeller", -1, -69, 21, N0, N1, "heiz"),
} :: { [string]: Raum }

-- ---------- Treppen ----------
ZK.TREPPEN = {
	t1 = { n = "Treppe Nord", x0 = -60, x1 = -45, z0 = N0, z1 = N1, unten = 0, oben = 18, auf = 1, raum = "giess" },
	t2 = { n = "Kellertreppe West", x0 = -84, x1 = -69, z0 = N1, z1 = M1, unten = -18, oben = 0, auf = -1, raum = "vorrat" },
	t3 = { n = "Kellertreppe Ost", x0 = 81, x1 = 96, z0 = N1, z1 = M1, unten = -18, oben = 0, auf = -1, raum = "lade" },
	t4 = { n = "Treppe Süd", x0 = -15, x1 = 0, z0 = M1, z1 = S1, unten = 0, oben = 18, auf = 1, raum = "training" },
	t5 = { n = "Dachtreppe Ost", x0 = 66, x1 = 81, z0 = M1, z1 = S1, unten = 18, oben = 36, auf = -1, raum = "modell" },
	t6 = { n = "Dachtreppe West", x0 = -111, x1 = -96, z0 = M1, z1 = S1, unten = 18, oben = 36, auf = -1, raum = "funk" },
} :: { [string]: Treppe }

-- ---------- Durchgänge ----------
-- a und b sind die Flächen links/rechts der Wand (Raum oder Treppe), von und nach immer Räume (zu denen die Treppe gehört): Für den Kaufhinweis zählt der Raum auf der anderen Seite.
-- quer = true: Die Wand steht quer zu x (man geht in x-Richtung hindurch). pos = Mitte der Öffnung am Boden
local TUEREN: { Tuer }, FREI: { Tuer } = {}, {}
local function raumVon(a: string): string return if ZK.RAEUME[a] then a else ZK.TREPPEN[a].raum end
local function flaeche(a: string): any return ZK.RAEUME[a] or ZK.TREPPEN[a] end
local function hoeheBei(a: string, z: number): number
	local t = ZK.TREPPEN[a]
	if not t then return ZK.RAEUME[a].y end
	return if (z - (t.z0 + t.z1) / 2) * t.auf > 0 then t.oben else t.unten
end
-- längs: Lage auf der Wand (z bei quer, sonst x)
local function d(liste: { Tuer }, id: string, a: string, b: string, laengs: number, breite: number, preis: number, art: string)
	local f, g = flaeche(a), flaeche(b)
	local quer = f.x1 == g.x0 or g.x1 == f.x0
	local x = if quer then (if f.x1 == g.x0 then f.x1 else f.x0) else laengs
	local z = if quer then laengs else (if f.z1 == g.z0 then f.z1 else f.z0)
	local y = if ZK.RAEUME[a] then ZK.RAEUME[a].y else hoeheBei(a, if quer then z else (if f.z1 == z then z - 1 else z + 1))
	local von, nach = raumVon(a), raumVon(b)
	table.insert(liste, { id = id, n = ZK.RAEUME[nach].n, von = von, nach = nach, a = a, b = b, pos = V(x, y, z), breite = breite, hoch = 10, preis = preis, art = art, quer = quer })
end
-- Podeste liegen am Rand der Reihen: Mitte einer Tür dort 6 Studs von der Kante
local NP, MN, MS, SP = N0 + 6, N1 + 6, M1 - 6, S1 - 6
-- Kaufen: Erdgeschoss
d(TUEREN, "kantine", "halle", "kantine", 0, 12, 750, "tor")
d(TUEREN, "giess", "halle", "giess", -12, 12, 1000, "tor")
d(TUEREN, "band", "pforte", "band", 51, 12, 750, "tor")
d(TUEREN, "werk", "halle", "werk", 18, 12, 1000, "schutt")
d(TUEREN, "keller", "umkl", "t2", MN, 9, 1000, "gitter")
d(TUEREN, "treppe", "halle", "t4", -7.5, 9, 1000, "gitter")
d(TUEREN, "lager", "band", "lager", -112.5, 12, 1000, "tor")
d(TUEREN, "lagerk", "t2", "lager", MN, 9, 1000, "schutt")
d(TUEREN, "hof", "t1", "hof", NP, 9, 1000, "tor")
d(TUEREN, "hofl", "lager", "hof", -114, 12, 1000, "tor")
d(TUEREN, "kraft", "giess", "kraft", -51, 12, 1000, "tor")
d(TUEREN, "kraftk", "kantine", "kraft", 60, 12, 1000, "gitter")
d(TUEREN, "lade", "kantine", "t3", MN, 9, 1000, "tor")
d(TUEREN, "ladek", "kohle", "lade", 126, 12, 1000, "schutt")
d(TUEREN, "fuhr", "werk", "fuhr", 51, 12, 1000, "tor")
d(TUEREN, "fuhrl", "lade", "fuhr", 120, 12, 1000, "tor")
-- Obergeschoss
d(TUEREN, "ruheg", "galerie", "ruhe", 6, 12, 1000, "gitter")
d(TUEREN, "lackt", "t1", "lack", -52.5, 9, 1000, "schutt")
d(TUEREN, "leit", "galerie", "leit", -34.5, 12, 1000, "gitter")
d(TUEREN, "leitb", "buero", "leit", 63, 12, 1000, "tor")
d(TUEREN, "buero", "ruhe", "buero", 0, 12, 1000, "tor")
d(TUEREN, "lack", "ruhe", "lack", 0, 12, 1000, "tor")
d(TUEREN, "modell", "ruhe", "modell", 16.5, 12, 1000, "schutt")
d(TUEREN, "pruef", "buero", "pruef", 0, 12, 1000, "tor")
d(TUEREN, "pruefs", "server", "pruef", 126, 12, 1250, "gitter")
d(TUEREN, "archiv", "t5", "archiv", SP, 9, 1250, "schutt")
d(TUEREN, "funk", "labor", "funk", -127.5, 12, 1250, "gitter")
d(TUEREN, "funkt", "training", "t6", SP, 9, 1250, "tor")
d(TUEREN, "dacho", "t5", "dacho", 73.5, 9, 1500, "tor")
d(TUEREN, "dachw", "t6", "dachw", -103.5, 9, 2000, "tor")
-- Keller
d(TUEREN, "kuehl", "t2", "kuehl", MS, 9, 1250, "tor")
d(TUEREN, "kuehlb", "bahn", "kuehl", -114, 12, 1250, "gitter")
d(TUEREN, "bahn", "vorrat", "bahn", -34.5, 12, 1000, "gitter")
d(TUEREN, "pumpe", "vorrat", "pumpe", 0, 12, 1000, "tor")
d(TUEREN, "pumpet", "t3", "pumpe", MS, 9, 1000, "gitter")
d(TUEREN, "tunnel", "t3", "tunnel", 88.5, 9, 1250, "schutt")
d(TUEREN, "tunnelt", "teile", "tunnel", 120, 12, 1250, "tor")
d(TUEREN, "heiz", "vorrat", "heiz", -42, 12, 1250, "gitter")
d(TUEREN, "heizp", "pumpe", "heiz", 10.5, 12, 1250, "schutt")
-- immer offen
d(FREI, "f1", "halle", "umkl", 0, 15, 0, "frei")
d(FREI, "f2", "halle", "pforte", -24, 12, 0, "frei")
d(FREI, "f3", "umkl", "pforte", -42, 12, 0, "frei")
d(FREI, "f4", "giess", "t1", NP, 9, 0, "frei")
d(FREI, "f5", "t1", "galerie", N1 - 6, 9, 0, "frei")
d(FREI, "f6", "kraft", "kohle", -51, 15, 0, "frei")
d(FREI, "f7", "t2", "vorrat", MS, 9, 0, "frei")
d(FREI, "f8", "t3", "lade", MN, 9, 0, "frei")
d(FREI, "f9", "t3", "teile", MS, 9, 0, "frei")
d(FREI, "f10", "t4", "training", SP, 9, 0, "frei")
d(FREI, "f11", "training", "ruhe", -24, 12, 0, "frei")
d(FREI, "f12", "leit", "server", -51, 15, 0, "frei")
d(FREI, "f13", "lack", "labor", 0, 15, 0, "frei")
d(FREI, "f14", "modell", "t5", SP, 9, 0, "frei")
d(FREI, "f15", "pruef", "archiv", 112.5, 15, 0, "frei")
d(FREI, "f16", "funk", "t6", SP, 9, 0, "frei")
d(FREI, "f17", "dachw", "dacho", 0, 21, 0, "frei")
d(FREI, "f18", "bahn", "tunnel", 51, 21, 0, "frei")
ZK.TUEREN, ZK.DURCHGAENGE = TUEREN, FREI
ZK.TUER = {} :: { [string]: Tuer }
for _, t in TUEREN do ZK.TUER[t.id] = t end

-- ---------- Plätze ----------
-- pos liegt am Boden. An der Wand (wand = true): pos ist der Punkt direkt an der Wandfläche, das Ding steht von dort in Blickrichtung in den Raum hinein.
-- Mitten im Raum (wand = false): pos ist die Mitte des Dings. blick in Grad: CFrame.Angles(0, math.rad(blick), 0), nach vorn (LookVector, bei 0 also -Z) zeigt die Bedienseite.
-- So groß darf das Ding höchstens sein, denn genau so viel Platz hält die Wegsuche frei: Breite (quer zum Blick), Tiefe, Höhe. fest = false: Man läuft hindurch
ZK.MASS = {
	waffe = { b = 6, t = 0.6, h = 8, fest = false },
	automat = { b = 4.5, t = 3, h = 9, fest = true },
	kiste = { b = 7.5, t = 4.5, h = 5, fest = true },
	schmiede = { b = 9, t = 6, h = 9, fest = true },
	falle = { b = 12, t = 12, h = 10, fest = false },
	geschuetz = { b = 3, t = 3, h = 6, fest = true },
	strom = { b = 4.5, t = 1.5, h = 8, fest = true },
	bahn = { b = 9, t = 9, h = 10, fest = false },
	ruestung = { b = 6, t = 3, h = 8, fest = true },
	granaten = { b = 4.5, t = 3, h = 5, fest = true },
} :: { [string]: { b: number, t: number, h: number, fest: boolean } }

local PLAETZE: { Platz } = {}
-- seite: w = Westwand (x0), o = Ostwand, n = Nordwand (z0), s = Südwand; laengs = z bei w/o, sonst x
local function p(art: string, raum: string, seite: string, laengs: number)
	local f = ZK.RAEUME[raum]
	local w = ZK.WAND
	local pos = if seite == "w" then V(f.x0 + w, f.y, laengs) elseif seite == "o" then V(f.x1 - w, f.y, laengs) elseif seite == "n" then V(laengs, f.y, f.z0 + w) else V(laengs, f.y, f.z1 - w)
	table.insert(PLAETZE, { art = art, raum = raum, pos = pos, blick = if seite == "w" then -90 elseif seite == "o" then 90 elseif seite == "n" then 180 else 0, wand = true })
end
local function mitte(art: string, raum: string, x: number, z: number, blick: number?)
	table.insert(PLAETZE, { art = art, raum = raum, pos = V(x, ZK.RAEUME[raum].y, z), blick = blick or 0, wand = false })
end
-- Waffen an der Wand
p("waffe", "halle", "o", -15)
p("waffe", "umkl", "s", -58.5)
p("waffe", "pforte", "s", -33)
p("waffe", "kantine", "n", 42)
p("waffe", "giess", "n", 0)
p("waffe", "band", "s", -97.5)
p("waffe", "werk", "s", 27)
p("waffe", "lager", "w", 0)
p("waffe", "kraft", "n", 90)
p("waffe", "lade", "o", 0)
p("waffe", "ruhe", "s", -7.5)
p("waffe", "training", "w", 39)
p("waffe", "labor", "n", -111)
p("waffe", "buero", "s", 45)
p("waffe", "bahn", "s", -120)
p("waffe", "pumpe", "n", 45)
p("waffe", "fuhr", "s", 99)
p("waffe", "modell", "s", 33)
p("waffe", "archiv", "o", 51)
p("waffe", "dachw", "w", 0)
-- Automaten
p("automat", "kantine", "s", 69)
p("automat", "band", "w", 51)
p("automat", "giess", "w", -39)
p("automat", "vorrat", "n", -15)
p("automat", "training", "s", -54)
p("automat", "labor", "w", 10.5)
p("automat", "kuehl", "w", -9)
p("automat", "fuhr", "o", 63)
p("automat", "leit", "n", 66)
p("automat", "pruef", "o", -9)
p("automat", "tunnel", "s", 45)
p("automat", "hof", "n", -102)
-- Rüstung und Granaten
p("ruestung", "umkl", "n", -51)
p("ruestung", "lade", "n", 108)
p("ruestung", "buero", "s", 66)
p("ruestung", "teile", "o", 0)
p("granaten", "pforte", "o", 60)
p("granaten", "lager", "s", -132)
p("granaten", "ruhe", "n", -19.5)
p("granaten", "bahn", "w", 60)
p("granaten", "server", "o", -60)
-- Strom, Schmiede
p("strom", "kraft", "o", -66)
p("schmiede", "giess", "o", -66)
p("schmiede", "heiz", "w", -51)
-- Zufallskiste (wandert)
p("kiste", "halle", "n", 18)
p("kiste", "hof", "w", -51)
p("kiste", "werk", "o", 36)
p("kiste", "lack", "n", -66)
p("kiste", "pumpe", "s", 40.5)
p("kiste", "archiv", "s", 97.5)
p("kiste", "dacho", "o", 0)
-- Fallen (liegen flach auf dem Weg), Geschütze, Schnellbahn
mitte("falle", "halle", 21, 0)
mitte("falle", "giess", 33, -51)
mitte("falle", "band", -63, 51)
mitte("falle", "vorrat", -12, 0)
mitte("falle", "ruhe", -21, 0)
mitte("falle", "leit", 57, -34.5)
mitte("geschuetz", "kantine", 57, -12, 180)
mitte("geschuetz", "giess", -21, -36, 180)
mitte("geschuetz", "bahn", -15, 36, 0)
mitte("geschuetz", "buero", 57, 9, 180)
mitte("geschuetz", "hof", -75, -36, 90)
mitte("geschuetz", "dachw", -72, 0, 90)
mitte("bahn", "halle", -21, -15)
mitte("bahn", "dacho", 24, 13.5)
mitte("bahn", "bahn", -69, 66)
mitte("bahn", "labor", -93, -13.5)
ZK.PLAETZE = PLAETZE

-- ---------- Einstiege der Zombies ----------
-- fenster = vernageltes Fenster, schacht = Luftschacht dicht über dem Boden, gully = Loch im Boden, haufen = Loch in der Wand mit Schutt. pos: Hier steht er, wenn er drin ist.
local EIN: { Einstieg } = {}
local function e(raum: string, art: string, seite: string, laengs: number)
	local f = ZK.RAEUME[raum]
	local ab = ZK.WAND + 2.4
	local pos = if seite == "w" then V(f.x0 + ab, f.y, laengs) elseif seite == "o" then V(f.x1 - ab, f.y, laengs) elseif seite == "n" then V(laengs, f.y, f.z0 + ab) else V(laengs, f.y, f.z1 - ab)
	table.insert(EIN, { raum = raum, pos = pos, blick = if seite == "w" then -90 elseif seite == "o" then 90 elseif seite == "n" then 180 else 0, art = art })
end
local function g(raum: string, x: number, z: number) table.insert(EIN, { raum = raum, pos = V(x, ZK.RAEUME[raum].y, z), blick = 0, art = "gully" }) end
e("halle", "schacht", "n", -27); e("halle", "schacht", "o", 21); e("halle", "fenster", "s", 6)
g("halle", 6, 9)
e("umkl", "schacht", "w", 9); e("umkl", "fenster", "n", -40.5)
g("umkl", -57, 15)
e("pforte", "fenster", "s", -45); e("pforte", "fenster", "s", -21); e("pforte", "schacht", "w", 33)
e("kantine", "schacht", "n", 75); e("kantine", "fenster", "s", 45); e("kantine", "schacht", "o", 9)
e("giess", "schacht", "n", -30); e("giess", "schacht", "n", 30); e("giess", "haufen", "s", 28.5); g("giess", 0, -45)
e("kraft", "schacht", "n", 52.5); e("kraft", "haufen", "s", 90); g("kraft", 78, -66)
e("kohle", "haufen", "n", 126); e("kohle", "schacht", "o", -36)
e("hof", "fenster", "n", -132); e("hof", "fenster", "n", -72); e("hof", "haufen", "w", -69); g("hof", -100, -40)
e("lager", "schacht", "w", -18); e("lager", "haufen", "n", -93); e("lager", "schacht", "s", -91.5)
e("band", "fenster", "s", -132); e("band", "fenster", "s", -69); e("band", "schacht", "n", -72); e("band", "fenster", "w", 34.5)
e("werk", "fenster", "s", 9); e("werk", "fenster", "s", 45); e("werk", "schacht", "n", 43.5)
e("fuhr", "fenster", "s", 72); e("fuhr", "fenster", "s", 129); e("fuhr", "haufen", "n", 66); e("fuhr", "fenster", "o", 36)
e("lade", "haufen", "o", -18); e("lade", "schacht", "o", 18)
e("galerie", "schacht", "s", -30); e("galerie", "schacht", "s", 30)
e("leit", "schacht", "n", 93); e("leit", "fenster", "n", 78); e("leit", "schacht", "s", 96)
e("server", "schacht", "n", 126); e("server", "schacht", "o", -33)
e("labor", "fenster", "w", -15); e("labor", "schacht", "s", -99); e("labor", "schacht", "n", -87)
e("lack", "schacht", "s", -66); e("lack", "schacht", "s", -42); e("lack", "haufen", "n", -39)
e("ruhe", "schacht", "n", 24); e("ruhe", "haufen", "s", 4.5); e("ruhe", "schacht", "w", -18)
e("buero", "schacht", "n", 42); e("buero", "schacht", "o", 18); e("buero", "schacht", "s", 55.5)
e("pruef", "fenster", "o", 12); e("pruef", "schacht", "n", 93); e("pruef", "schacht", "s", 136.5)
e("funk", "fenster", "w", 51); e("funk", "fenster", "s", -127.5)
e("training", "fenster", "s", -84); e("training", "fenster", "s", -30); e("training", "schacht", "n", -72); e("training", "schacht", "n", -48)
e("modell", "fenster", "s", 9); e("modell", "fenster", "s", 57); e("modell", "schacht", "n", 48)
e("archiv", "fenster", "s", 126); e("archiv", "schacht", "o", 34.5)
e("dachw", "haufen", "n", -120); e("dachw", "haufen", "n", -36); e("dachw", "schacht", "s", -60); e("dachw", "schacht", "s", -132)
e("dacho", "haufen", "n", 48); e("dacho", "haufen", "n", 120); e("dacho", "schacht", "s", 45); e("dacho", "schacht", "s", 114)
e("kuehl", "schacht", "n", -129); e("kuehl", "schacht", "w", 15); e("kuehl", "haufen", "n", -96)
e("vorrat", "haufen", "n", -60); e("vorrat", "schacht", "s", -57); e("vorrat", "schacht", "s", -9); g("vorrat", -36, 6)
e("pumpe", "schacht", "n", 69); e("pumpe", "schacht", "s", 12); e("pumpe", "schacht", "s", 66); g("pumpe", 27, 3)
e("teile", "haufen", "n", 120); e("teile", "schacht", "o", 18)
e("bahn", "haufen", "w", 36); e("bahn", "schacht", "s", -90); e("bahn", "schacht", "n", -78); e("bahn", "schacht", "s", -27)
e("tunnel", "haufen", "o", 51); e("tunnel", "schacht", "n", 40.5); e("tunnel", "schacht", "s", 75); e("tunnel", "haufen", "s", 120)
e("heiz", "schacht", "n", -54); e("heiz", "schacht", "n", 6); e("heiz", "haufen", "o", -51); g("heiz", -24, -51)
ZK.EINSTIEGE = EIN

-- Bosse erscheinen nur in diesen Räumen (genug Platz ringsum)
ZK.BOSSRAEUME = { "halle", "giess", "hof", "band", "fuhr", "kraft", "training", "pruef", "dachw", "dacho", "bahn", "tunnel", "heiz", "pumpe" } :: { string }

return ZK
