--!strict
-- Die Karte „Sperrwerk“ für Zombies: nur Daten. Räume, Treppen, Durchgänge zum Kaufen, freie Durchgänge, Einstiege der Zombies und Plätze für alles, was man kaufen kann.
-- server/ZmBau.luau baut daraus die Karte, server/ZmWege.luau rechnet darauf die Wege, shared/ZmWaren.luau legt fest, was auf den Plätzen steht.
-- Alle Maße in Studs, Kartenmitte = 0/0. Kanten liegen immer auf Vielfachen von 1,5 (so breit ist ein Feld der Wegsuche).
-- Räume teilen sich ihre Kanten: Auf jeder Kante steht eine Wand, je zur Hälfte in beiden Räumen (ZK.WAND = halbe Dicke).
local V = Vector3.new

local ZK = {}
ZK.NAME = "Sperrwerk"
ZK.B, ZK.T = 513, 228 -- Breite (x) und Tiefe (z)
ZK.PLAN = { n = ZK.NAME, th = "zmb", w = ZK.B, h = ZK.T, parts = {}, huellen = {}, formen = {}, zm = true } -- so steht sie in server/Karten.luau (Karten.aktuell)
ZK.ETAGE = 18 -- von Boden zu Boden
ZK.DECKE = 2 -- so dick ist eine Decke
ZK.WAND = 1 -- halbe Dicke einer Wand
ZK.RAMPE = 36 -- so lang ist die Schräge einer Treppe (18 hoch); davor und dahinter bleibt je ein Podest
function ZK.podest(t: any): number return (t.z1 - t.z0 - ZK.RAMPE) / 2 end

export type Raum = { n: string, ebene: number, x0: number, x1: number, z0: number, z1: number, y: number, start: boolean?, himmel: boolean?, hoch: number?, stil: string }
export type Treppe = { n: string, x0: number, x1: number, z0: number, z1: number, unten: number, oben: number, auf: number, raum: string } -- auf: 1 = steigt nach +z, -1 = nach -z; raum: zu welchem Raum sie gehört
export type Tuer = { id: string, n: string, von: string, nach: string, a: string, b: string, pos: Vector3, breite: number, hoch: number, preis: number, art: string, quer: boolean }
export type Platz = { art: string, raum: string, pos: Vector3, blick: number, wand: boolean, ware: string? } -- ware: nur auf den neueren Plätzen, sonst verteilt ZmWaren
export type Einstieg = { raum: string, pos: Vector3, blick: number, art: string }

-- ---------- Räume ----------
-- ebene: -1 Keller, 0 Erdgeschoss, 1 Obergeschoss, 2 Dach. himmel = oben offen. hoch = lichte Höhe, wenn nicht wie üblich 16
-- Als die Karte größer wurde, zog alles nach diesen Stützstellen auseinander: vorher → jetzt. server/ZmRaeume.luau rechnet damit die Orte seiner älteren Möbel um
ZK.DEHNX = { { -144, -202.5 }, { -111, -153 }, { -96, -135 }, { -84, -117 }, { -69, -99 }, { -60, -85.5 }, { -45, -67.5 }, { -15, -22.5 }, { 0, -4.5 }, { 66, 94.5 }, { 81, 112.5 }, { 96, 130.5 }, { 144, 202.5 } }
ZK.DEHNZ = { { -88.5, -114 }, { -25.5, -36 }, { 25.5, 36 }, { 88.5, 114 } }
local E: { [number]: number } = { [-1] = -18, [0] = 0, [1] = 18, [2] = 36 }
ZK.HOEHE = E
local N0, N1, M1, S1 = -114, -36, 36, 114 -- drei Reihen: Nord, Mitte, Süd
local function r(n: string, ebene: number, x0: number, x1: number, z0: number, z1: number, stil: string, mehr: any?): Raum
	local a: any = mehr or {}
	return { n = n, ebene = ebene, x0 = x0, x1 = x1, z0 = z0, z1 = z1, y = E[ebene], start = a.start, himmel = a.himmel, hoch = a.hoch, stil = stil }
end
ZK.RAEUME = {
	-- Erdgeschoss
	halle = r("Start-Halle", 0, -49.5, 45, N1, M1, "halle", { start = true }),
	umkl = r("Umkleide", 0, -99, -49.5, N1, M1, "umkl", { start = true }),
	pforte = r("Pforte", 0, -75, -22.5, M1, S1, "pforte", { start = true }),
	kantine = r("Kantine", 0, 45, 112.5, N1, M1, "kantine"),
	giess = r("Gießerei", 0, -67.5, 63, N0, N1, "giess", { hoch = 34 }),
	kraft = r("Kraftwerk", 0, 63, 148.5, N0, N1, "kraft"),
	kohle = r("Kohlebunker", 0, 148.5, 202.5, N0, N1, "kohle"),
	hof = r("Werkshof", 0, -202.5, -85.5, N0, N1, "hof", { himmel = true }),
	lager = r("Lager", 0, -202.5, -117, N1, M1, "lager"),
	band = r("Montageband", 0, -202.5, -75, M1, S1, "band"),
	werk = r("Werkstatt", 0, -4.5, 76.5, M1, S1, "werk"),
	fuhr = r("Fuhrpark", 0, 76.5, 202.5, M1, S1, "fuhr"),
	saege = r("Sägewerk", 0, -256.5, -202.5, N1, M1, "saege"),
	bowl = r("Bowlingbahn", 0, -256.5, -202.5, M1, S1, "bowl"),
	feuer = r("Feuerwache", 0, 202.5, 256.5, N1, M1, "feuer"),
	waesch = r("Wäscherei", 0, 202.5, 256.5, M1, S1, "waesch"),
	lade = r("Ladezone", 0, 130.5, 202.5, N1, M1, "lade"),
	-- Obergeschoss
	galerie = r("Galerie", 1, -67.5, 63, -58.5, N1, "galerie"),
	leit = r("Leitstand", 1, 63, 148.5, N0, N1, "leit"),
	server = r("Serverraum", 1, 148.5, 202.5, N0, N1, "server"),
	labor = r("Labor", 1, -202.5, -109.5, N1, M1, "labor"),
	lack = r("Lackiererei", 1, -109.5, -49.5, N1, M1, "lack"),
	ruhe = r("Ruheraum", 1, -49.5, 45, N1, M1, "ruhe"),
	buero = r("Büro", 1, 45, 112.5, N1, M1, "buero"),
	pruef = r("Prüfstand", 1, 112.5, 202.5, N1, M1, "pruef"),
	funk = r("Funkraum", 1, -202.5, -153, M1, S1, "funk"),
	training = r("Trainingsraum", 1, -135, -22.5, M1, S1, "training"),
	modell = r("Modellbau", 1, -4.5, 94.5, M1, S1, "modell"),
	kino = r("Kino", 1, -256.5, -202.5, N1, M1, "kino"),
	schlaf = r("Schlafsaal", 1, -256.5, -202.5, M1, S1, "schlaf"),
	biblio = r("Bibliothek", 1, 202.5, 256.5, N1, M1, "biblio"),
	musik = r("Musikzimmer", 1, 202.5, 256.5, M1, S1, "musik"),
	archiv = r("Archiv", 1, 112.5, 202.5, M1, S1, "archiv"),
	-- Dach
	dachw = r("Landeplatz", 2, -202.5, -4.5, N1, M1, "dachw", { himmel = true }),
	dacho = r("Kühltürme", 2, -4.5, 202.5, N1, M1, "dacho", { himmel = true }),
	dachn = r("Solarfeld", 2, -67.5, 63, N0, N1, "dachn", { himmel = true }),
	dachno = r("Gewächshaus", 2, 63, 202.5, N0, N1, "dachno", { himmel = true }),
	dachs = r("Sportplatz", 2, -135, 94.5, M1, S1, "dachs", { himmel = true }),
	dachso = r("Sternwarte", 2, 112.5, 202.5, M1, S1, "dachso", { himmel = true }),
	-- Keller
	kanal = r("Kanalisation", -1, -202.5, -147, N0, N1, "kanal"),
	tresor = r("Tresorraum", -1, -147, -99, N0, N1, "tresor"),
	mine = r("Alter Stollen", -1, 27, 88.5, N0, N1, "mine"),
	pilz = r("Pilzkeller", -1, 88.5, 145.5, N0, N1, "pilz"),
	spiel = r("Spielhalle", -1, 145.5, 202.5, N0, N1, "spiel"),
	kuehl = r("Kühlhaus", -1, -202.5, -117, N1, M1, "kuehl"),
	vorrat = r("Vorratskeller", -1, -99, -4.5, N1, M1, "vorrat"),
	pumpe = r("Pumpenraum", -1, -4.5, 112.5, N1, M1, "pumpe"),
	teile = r("Ersatzteile", -1, 130.5, 202.5, N1, M1, "teile"),
	bahn = r("U-Bahnsteig", -1, -202.5, -4.5, M1, S1, "bahn"),
	tunnel = r("Tunnel", -1, -4.5, 202.5, M1, S1, "tunnel"),
	heiz = r("Heizkeller", -1, -99, 27, N0, N1, "heiz"),
} :: { [string]: Raum }

-- ---------- Treppen ----------
ZK.TREPPEN = {
	t1 = { n = "Treppe Nord", x0 = -85.5, x1 = -67.5, z0 = N0, z1 = N1, unten = 0, oben = 18, auf = 1, raum = "giess" },
	t2 = { n = "Kellertreppe West", x0 = -117, x1 = -99, z0 = N1, z1 = M1, unten = -18, oben = 0, auf = -1, raum = "vorrat" },
	t3 = { n = "Kellertreppe Ost", x0 = 112.5, x1 = 130.5, z0 = N1, z1 = M1, unten = -18, oben = 0, auf = -1, raum = "lade" },
	t4 = { n = "Treppe Süd", x0 = -22.5, x1 = -4.5, z0 = M1, z1 = S1, unten = 0, oben = 18, auf = 1, raum = "training" },
	t5 = { n = "Dachtreppe Ost", x0 = 94.5, x1 = 112.5, z0 = M1, z1 = S1, unten = 18, oben = 36, auf = -1, raum = "modell" },
	t6 = { n = "Dachtreppe West", x0 = -153, x1 = -135, z0 = M1, z1 = S1, unten = 18, oben = 36, auf = -1, raum = "funk" },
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
d(TUEREN, "giess", "halle", "giess", -19.5, 12, 1000, "tor")
d(TUEREN, "band", "pforte", "band", 67.5, 12, 750, "tor")
d(TUEREN, "werk", "halle", "werk", 22.5, 12, 1000, "schutt")
d(TUEREN, "keller", "umkl", "t2", MN, 9, 1000, "gitter")
d(TUEREN, "treppe", "halle", "t4", -13.5, 9, 1000, "gitter")
d(TUEREN, "lager", "band", "lager", -156, 12, 1000, "tor")
d(TUEREN, "lagerk", "t2", "lager", MN, 9, 1000, "schutt")
d(TUEREN, "hof", "t1", "hof", NP, 9, 1000, "tor")
d(TUEREN, "hofl", "lager", "hof", -157.5, 12, 1000, "tor")
d(TUEREN, "kraft", "giess", "kraft", -67.5, 12, 1000, "tor")
d(TUEREN, "kraftk", "kantine", "kraft", 85.5, 12, 1000, "gitter")
d(TUEREN, "lade", "kantine", "t3", MN, 9, 1000, "tor")
d(TUEREN, "ladek", "kohle", "lade", 175.5, 12, 1000, "schutt")
d(TUEREN, "fuhr", "werk", "fuhr", 67.5, 12, 1000, "tor")
d(TUEREN, "fuhrl", "lade", "fuhr", 166.5, 12, 1000, "tor")
-- Obergeschoss
d(TUEREN, "ruheg", "galerie", "ruhe", 4.5, 12, 1000, "gitter")
d(TUEREN, "lackt", "t1", "lack", -76.5, 9, 1000, "schutt")
d(TUEREN, "leit", "galerie", "leit", -46.5, 12, 1000, "gitter")
d(TUEREN, "leitb", "buero", "leit", 90, 12, 1000, "tor")
d(TUEREN, "buero", "ruhe", "buero", 0, 12, 1000, "tor")
d(TUEREN, "lack", "ruhe", "lack", 0, 12, 1000, "tor")
d(TUEREN, "modell", "ruhe", "modell", 21, 12, 1000, "schutt")
d(TUEREN, "pruef", "buero", "pruef", 0, 12, 1000, "tor")
d(TUEREN, "pruefs", "server", "pruef", 175.5, 12, 1250, "gitter")
d(TUEREN, "archiv", "t5", "archiv", SP, 9, 1250, "schutt")
d(TUEREN, "funk", "labor", "funk", -177, 12, 1250, "gitter")
d(TUEREN, "funkt", "training", "t6", SP, 9, 1250, "tor")
d(TUEREN, "dacho", "t5", "dacho", 103.5, 9, 1500, "tor")
d(TUEREN, "dachw", "t6", "dachw", -144, 9, 2000, "tor")
-- Keller
d(TUEREN, "kuehl", "t2", "kuehl", MS, 9, 1250, "tor")
d(TUEREN, "kuehlb", "bahn", "kuehl", -157.5, 12, 1250, "gitter")
d(TUEREN, "bahn", "vorrat", "bahn", -51, 12, 1000, "gitter")
d(TUEREN, "pumpe", "vorrat", "pumpe", 0, 12, 1000, "tor")
d(TUEREN, "pumpet", "t3", "pumpe", MS, 9, 1000, "gitter")
d(TUEREN, "tunnel", "t3", "tunnel", 121.5, 9, 1250, "schutt")
d(TUEREN, "tunnelt", "teile", "tunnel", 166.5, 12, 1250, "tor")
d(TUEREN, "heiz", "vorrat", "heiz", -63, 12, 1250, "gitter")
d(TUEREN, "heizp", "pumpe", "heiz", 12, 12, 1250, "schutt")
-- Flügel links und rechts, Dächer im Norden und Süden, der tiefe Norden des Kellers
d(TUEREN, "saege", "lager", "saege", 21, 12, 1250, "tor")
d(TUEREN, "bowl", "band", "bowl", 57, 12, 1250, "tor")
d(TUEREN, "saegeb", "bowl", "saege", -229.5, 12, 1250, "schutt")
d(TUEREN, "feuer", "lade", "feuer", 0, 12, 1250, "tor")
d(TUEREN, "waesch", "fuhr", "waesch", 66, 12, 1250, "gitter")
d(TUEREN, "waeschf", "feuer", "waesch", 229.5, 12, 1250, "tor")
d(TUEREN, "kino", "labor", "kino", -21, 12, 1250, "tor")
d(TUEREN, "schlaf", "funk", "schlaf", 90, 12, 1250, "gitter")
d(TUEREN, "schlafk", "kino", "schlaf", -229.5, 12, 1250, "schutt")
d(TUEREN, "biblio", "pruef", "biblio", 0, 12, 1250, "tor")
d(TUEREN, "musik", "archiv", "musik", 90, 12, 1250, "gitter")
d(TUEREN, "musikb", "biblio", "musik", 229.5, 12, 1250, "schutt")
d(TUEREN, "dachn", "dachw", "dachn", -36, 12, 1500, "gitter")
d(TUEREN, "dachno", "dacho", "dachno", 120, 12, 1500, "tor")
d(TUEREN, "dachnn", "dachn", "dachno", -75, 12, 1500, "gitter")
d(TUEREN, "dachs", "dachw", "dachs", -90, 12, 1500, "tor")
d(TUEREN, "dachsb", "dacho", "dachs", 45, 12, 1500, "gitter")
d(TUEREN, "dachso", "dacho", "dachso", 160.5, 12, 1500, "tor")
d(TUEREN, "dachsot", "t5", "dachso", MS + 12, 9, 1500, "gitter")
d(TUEREN, "kanal", "kuehl", "kanal", -174, 12, 1250, "gitter")
d(TUEREN, "tresor", "kanal", "tresor", -75, 12, 1500, "tor")
d(TUEREN, "tresorh", "heiz", "tresor", -96, 12, 1500, "tor")
d(TUEREN, "mine", "heiz", "mine", -75, 12, 1250, "schutt")
d(TUEREN, "minep", "pumpe", "mine", 57, 12, 1250, "schutt")
d(TUEREN, "pilz", "mine", "pilz", -60, 12, 1250, "gitter")
d(TUEREN, "spiel", "teile", "spiel", 174, 12, 1250, "tor")
d(TUEREN, "spielp", "pilz", "spiel", -84, 12, 1250, "tor")
-- immer offen
d(FREI, "f1", "halle", "umkl", 0, 15, 0, "frei")
d(FREI, "f2", "halle", "pforte", -36, 12, 0, "frei")
d(FREI, "f3", "umkl", "pforte", -63, 12, 0, "frei")
d(FREI, "f4", "giess", "t1", NP, 9, 0, "frei")
d(FREI, "f5", "t1", "galerie", N1 - 6, 9, 0, "frei")
d(FREI, "f6", "kraft", "kohle", -67.5, 15, 0, "frei")
d(FREI, "f7", "t2", "vorrat", MS, 9, 0, "frei")
d(FREI, "f8", "t3", "lade", MN, 9, 0, "frei")
d(FREI, "f9", "t3", "teile", MS, 9, 0, "frei")
d(FREI, "f10", "t4", "training", SP, 9, 0, "frei")
d(FREI, "f11", "training", "ruhe", -36, 12, 0, "frei")
d(FREI, "f12", "leit", "server", -67.5, 15, 0, "frei")
d(FREI, "f13", "lack", "labor", 0, 15, 0, "frei")
d(FREI, "f14", "modell", "t5", SP, 9, 0, "frei")
d(FREI, "f15", "pruef", "archiv", 156, 15, 0, "frei")
d(FREI, "f16", "funk", "t6", SP, 9, 0, "frei")
d(FREI, "f17", "dachw", "dacho", 0, 21, 0, "frei")
d(FREI, "f18", "bahn", "tunnel", 67.5, 21, 0, "frei")
ZK.TUEREN, ZK.DURCHGAENGE = TUEREN, FREI
ZK.TUER = {} :: { [string]: Tuer }
for _, t in TUEREN do ZK.TUER[t.id] = t end

-- ---------- Plätze ----------
-- pos liegt am Boden. An der Wand (wand = true): pos ist der Punkt direkt an der Wandfläche, das Ding steht von dort in Blickrichtung in den Raum hinein.
-- Mitten im Raum (wand = false): pos ist die Mitte des Dings. blick in Grad: CFrame.Angles(0, math.rad(blick), 0), nach vorn (LookVector, bei 0 also -Z) zeigt die Bedienseite.
-- So groß darf das Ding höchstens sein, denn genau so viel Platz hält die Wegsuche frei: Breite (quer zum Blick), Tiefe, Höhe. fest = false: Man läuft hindurch
ZK.MASS = {
	waffe = { b = 6, t = 0.6, h = 8, fest = false },
	automat = { b = 4.5, t = 3, h = 10.7, fest = true },
	kiste = { b = 7.5, t = 4.5, h = 10, fest = true },
	werkbank = { b = 7.5, t = 3, h = 9, fest = true },
	schmiede = { b = 9, t = 6, h = 10, fest = true },
	falle = { b = 12, t = 12, h = 10, fest = false },
	geschuetz = { b = 3, t = 3, h = 6, fest = true },
	strom = { b = 4.5, t = 1.5, h = 9, fest = true },
	bahn = { b = 9, t = 9, h = 10, fest = false },
	ruestung = { b = 6, t = 3, h = 9, fest = true },
	granaten = { b = 4.5, t = 3, h = 6, fest = true },
	auftrag = { b = 6, t = 0.6, h = 9, fest = false },
	sicherung = { b = 4.5, t = 1.5, h = 9, fest = true },
} :: { [string]: { b: number, t: number, h: number, fest: boolean } }

local PLAETZE: { Platz } = {}
-- seite: w = Westwand (x0), o = Ostwand, n = Nordwand (z0), s = Südwand; laengs = z bei w/o, sonst x
local function p(art: string, raum: string, seite: string, laengs: number, ware: string?)
	local f = ZK.RAEUME[raum]
	local w = ZK.WAND
	local pos = if seite == "w" then V(f.x0 + w, f.y, laengs) elseif seite == "o" then V(f.x1 - w, f.y, laengs) elseif seite == "n" then V(laengs, f.y, f.z0 + w) else V(laengs, f.y, f.z1 - w)
	table.insert(PLAETZE, { art = art, raum = raum, pos = pos, blick = if seite == "w" then -90 elseif seite == "o" then 90 elseif seite == "n" then 180 else 0, wand = true, ware = ware })
end
local function mitte(art: string, raum: string, x: number, z: number, blick: number?, ware: string?)
	table.insert(PLAETZE, { art = art, raum = raum, pos = V(x, ZK.RAEUME[raum].y, z), blick = blick or 0, wand = false, ware = ware })
end
-- Waffen an der Wand
p("waffe", "halle", "o", -21)
p("waffe", "umkl", "s", -84)
p("waffe", "pforte", "s", -49.5)
p("waffe", "kantine", "n", 58.5)
p("waffe", "giess", "n", -4.5)
p("waffe", "band", "s", -136.5)
p("waffe", "werk", "s", 36)
p("waffe", "lager", "w", 0)
p("waffe", "kraft", "n", 123)
p("waffe", "lade", "o", 13.5)
p("waffe", "ruhe", "s", -13.5)
p("waffe", "training", "w", 52.5)
p("waffe", "labor", "n", -153)
p("waffe", "buero", "s", 63)
p("waffe", "bahn", "s", -166.5)
p("waffe", "pumpe", "n", 78)
p("waffe", "fuhr", "s", 135)
p("waffe", "modell", "s", 45)
p("waffe", "archiv", "o", 67.5)
p("waffe", "dachw", "w", 0)
-- Automaten
p("automat", "kantine", "s", 97.5)
p("automat", "band", "w", 67.5)
p("automat", "giess", "w", -52.5)
p("automat", "vorrat", "n", -22.5)
p("automat", "training", "s", -78)
p("automat", "labor", "w", 15)
p("automat", "kuehl", "w", -12)
p("automat", "fuhr", "o", 82.5)
p("automat", "leit", "n", 94.5)
p("automat", "pruef", "o", -12)
p("automat", "tunnel", "s", 63)
p("automat", "hof", "n", -142.5)
-- Rüstung und Granaten
p("ruestung", "umkl", "n", -75)
p("ruestung", "lade", "n", 148.5)
p("ruestung", "buero", "s", 94.5)
p("ruestung", "teile", "o", 0)
p("granaten", "pforte", "o", 78)
p("granaten", "lager", "s", -184.5)
p("granaten", "ruhe", "n", -30)
p("granaten", "bahn", "w", 78)
p("granaten", "server", "o", -78)
-- Strom, Schmiede
p("strom", "kraft", "o", -85.5)
p("schmiede", "giess", "o", -85.5)
p("schmiede", "heiz", "w", -67.5)
-- Rüstung und Reparatur auch in der Nähe des Starts und auf jedem Stockwerk: Ein Menü zum Einkaufen gibt es nicht
p("ruestung", "pforte", "o", 97.5)
p("ruestung", "werk", "w", 97.5)
p("ruestung", "training", "o", 60)
p("ruestung", "bahn", "s", -85.5)
-- Werkbänke: Waffe verstärken und mehr Munition, ohne Strom, die ersten beiden schon in den Räumen vom Start
p("werkbank", "halle", "n", 0)
p("werkbank", "umkl", "o", 24)
p("werkbank", "kantine", "o", 27)
p("werkbank", "lager", "n", -187.5)
p("werkbank", "werk", "w", 78)
p("werkbank", "ruhe", "w", 21)
p("werkbank", "giess", "w", -87)
p("werkbank", "vorrat", "n", -40.5)
p("werkbank", "labor", "o", -24)
p("werkbank", "modell", "w", 60)
p("werkbank", "bahn", "n", -85.5)
p("werkbank", "fuhr", "s", 157.5)
p("werkbank", "pruef", "n", 148.5)
p("werkbank", "tunnel", "n", 85.5)
-- Zufallskiste (wandert)
p("kiste", "halle", "n", 22.5)
p("kiste", "hof", "w", -67.5)
p("kiste", "werk", "o", 49.5)
p("kiste", "lack", "n", -94.5)
p("kiste", "pumpe", "s", 57)
p("kiste", "archiv", "s", 132)
p("kiste", "dacho", "o", 0)
-- In den neuen Räumen gibt es überall etwas zu kaufen
p("waffe", "saege", "w", 0)
p("waffe", "bowl", "s", -243)
p("waffe", "feuer", "o", -21)
p("waffe", "biblio", "o", 21)
p("waffe", "schlaf", "s", -243)
p("waffe", "tresor", "n", -123)
p("waffe", "mine", "n", 45)
p("waffe", "spiel", "o", -99)
p("automat", "kino", "w", -24)
p("automat", "bowl", "o", 96)
p("automat", "waesch", "s", 243)
p("automat", "musik", "s", 216)
p("automat", "pilz", "n", 102)
p("automat", "kanal", "w", -51)
p("werkbank", "saege", "n", -213)
p("werkbank", "feuer", "n", 216)
p("werkbank", "kanal", "n", -186)
p("werkbank", "spiel", "n", 189)
p("ruestung", "schlaf", "w", 51)
p("ruestung", "waesch", "o", 78)
p("ruestung", "tresor", "s", -108)
p("ruestung", "biblio", "s", 246)
p("granaten", "mine", "s", 78)
p("granaten", "musik", "o", 96)
p("granaten", "feuer", "s", 210)
p("granaten", "dachs", "s", -60)
p("kiste", "tresor", "w", -96)
p("kiste", "kino", "n", -217.5)
p("kiste", "waesch", "s", 219)
p("kiste", "dachn", "n", 30)
mitte("geschuetz", "dachs", -36, 60, 0)
mitte("geschuetz", "spiel", 157.5, -54, 180)
mitte("bahn", "dachno", 184.5, -90)
mitte("bahn", "pilz", 117, -75)
-- Fallen (liegen flach auf dem Weg), Geschütze, Schnellbahn
mitte("falle", "halle", 27, 0)
mitte("falle", "giess", 45, -67.5)
mitte("falle", "band", -90, 67.5)
mitte("falle", "vorrat", -19.5, 0)
mitte("falle", "ruhe", -31.5, 0)
mitte("falle", "leit", 81, -46.5)
mitte("geschuetz", "kantine", 81, -16.5, 180)
mitte("geschuetz", "giess", -31.5, -49.5, 180)
mitte("geschuetz", "bahn", -22.5, 49.5, 0)
mitte("geschuetz", "buero", 81, 12, 180)
mitte("geschuetz", "hof", -106.5, -49.5, 90)
mitte("geschuetz", "dachw", -102, 0, 90)
mitte("bahn", "halle", -31.5, -21)
mitte("bahn", "dacho", 31.5, 19.5)
mitte("bahn", "bahn", -99, 85.5)
mitte("bahn", "labor", -130.5, -19.5)
-- Ausbau: Diese Plätze nennen ihre Ware selbst. Neues immer hier unten anhängen, die Nummern darüber bleiben
p("auftrag", "halle", "o", 15)
p("auftrag", "giess", "n", -27)
p("auftrag", "ruhe", "o", -19.5)
p("auftrag", "vorrat", "w", -16.5)
p("auftrag", "fuhr", "w", 85.5)
p("sicherung", "halle", "w", -15)
p("automat", "werk", "w", 51, "rabatt")
p("automat", "lager", "o", -12, "rabatt")
p("automat", "ruhe", "s", 39, "guertel")
p("automat", "teile", "w", -21, "guertel")
p("automat", "kraft", "o", -109.5, "fresser")
p("automat", "bahn", "w", 100.5, "fresser")
p("automat", "lade", "w", -12, "trommel")
p("automat", "modell", "w", 82.5, "trommel")
p("automat", "buero", "o", -24, "feder")
p("automat", "heiz", "o", -100.5, "feder")
p("granaten", "werk", "o", 103.5, "flick")
p("granaten", "buero", "w", 16.5, "flick")
p("granaten", "pumpe", "w", -22.5, "flick")
p("granaten", "kantine", "n", 73.5, "stoss")
p("granaten", "giess", "n", 18, "stoss")
p("granaten", "archiv", "w", 46.5, "stoss")
mitte("falle", "fuhr", 145.5, 52.5, 0, "schleuder")
mitte("falle", "bahn", -100.5, 63, 0, "schleuder")
mitte("falle", "dacho", 102, 0, 0, "schleuder")
mitte("falle", "kraft", 88.5, -67.5, 0, "kolben")
mitte("falle", "labor", -163.5, 12, 0, "kolben")
mitte("falle", "tunnel", 99, 84, 0, "kolben")
mitte("geschuetz", "lager", -151.5, 0, 0, "spule")
mitte("geschuetz", "modell", 49.5, 91.5, 0, "spule")
mitte("geschuetz", "heiz", -36, -85.5, 0, "spule")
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
e("halle", "schacht", "n", -40.5); e("halle", "schacht", "o", 30); e("halle", "fenster", "s", 4.5)
g("halle", 4.5, 12)
e("umkl", "schacht", "w", 12); e("umkl", "fenster", "n", -60)
g("umkl", -82.5, 21)
e("pforte", "fenster", "s", -67.5); e("pforte", "fenster", "s", -31.5); e("pforte", "schacht", "w", 45)
e("kantine", "schacht", "n", 105); e("kantine", "fenster", "s", 63); e("kantine", "schacht", "o", 12)
e("giess", "schacht", "n", -45); e("giess", "schacht", "n", 40.5); e("giess", "haufen", "s", 39); g("giess", -4.5, -60)
e("kraft", "schacht", "n", 75); e("kraft", "haufen", "s", 123); g("kraft", 109.5, -85.5)
e("kohle", "haufen", "n", 175.5); e("kohle", "schacht", "o", -49.5)
e("hof", "fenster", "n", -184.5); e("hof", "fenster", "n", -102); e("hof", "haufen", "w", -90); g("hof", -139.5, -54)
e("lager", "schacht", "w", -25.5); e("lager", "haufen", "n", -130.5); e("lager", "schacht", "s", -129)
e("band", "fenster", "s", -184.5); e("band", "fenster", "s", -99); e("band", "schacht", "n", -102); e("band", "fenster", "w", 46.5)
e("werk", "fenster", "s", 9); e("werk", "fenster", "s", 63); e("werk", "schacht", "n", 60)
e("fuhr", "fenster", "s", 102); e("fuhr", "fenster", "s", 180); e("fuhr", "haufen", "n", 94.5); e("fuhr", "fenster", "o", 49.5)
e("lade", "haufen", "o", -25.5); e("lade", "schacht", "o", 25.5)
e("galerie", "schacht", "s", -45); e("galerie", "schacht", "s", 40.5)
e("leit", "schacht", "n", 127.5); e("leit", "fenster", "n", 109.5); e("leit", "schacht", "s", 130.5)
e("server", "schacht", "n", 175.5); e("server", "schacht", "o", -45)
e("labor", "fenster", "w", 29); e("labor", "schacht", "s", -138); e("labor", "schacht", "n", -121.5)
e("lack", "schacht", "s", -94.5); e("lack", "schacht", "s", -63); e("lack", "haufen", "n", -58.5)
e("ruhe", "schacht", "n", 31.5); e("ruhe", "haufen", "s", 3); e("ruhe", "schacht", "w", -25.5)
e("buero", "schacht", "n", 58.5); e("buero", "schacht", "o", 25.5); e("buero", "schacht", "s", 78)
e("pruef", "fenster", "o", 16.5); e("pruef", "schacht", "n", 127.5); e("pruef", "schacht", "s", 192)
e("funk", "fenster", "w", 67.5); e("funk", "fenster", "s", -177)
e("training", "fenster", "s", -117); e("training", "fenster", "s", -45); e("training", "schacht", "n", -102); e("training", "schacht", "n", -70.5)
e("modell", "fenster", "s", 9); e("modell", "fenster", "s", 81); e("modell", "schacht", "n", 67.5)
e("archiv", "fenster", "s", 175.5); e("archiv", "schacht", "o", 46.5)
e("dachw", "haufen", "n", -166.5); e("dachw", "haufen", "n", -54); e("dachw", "schacht", "s", -112); e("dachw", "schacht", "s", -184.5)
e("dacho", "haufen", "n", 67.5); e("dacho", "haufen", "n", 166.5); e("dacho", "schacht", "s", 63); e("dacho", "schacht", "s", 184.5)
e("kuehl", "schacht", "n", -195); e("kuehl", "schacht", "w", 21); e("kuehl", "haufen", "n", -135)
e("vorrat", "haufen", "n", -85.5); e("vorrat", "schacht", "s", -82.5); e("vorrat", "schacht", "s", -15); g("vorrat", -54, 9)
e("pumpe", "schacht", "n", 97.5); e("pumpe", "schacht", "s", 13.5); e("pumpe", "schacht", "s", 94.5); g("pumpe", 36, 4.5)
e("teile", "haufen", "n", 148); e("teile", "schacht", "o", 25.5)
e("bahn", "haufen", "w", 49.5); e("bahn", "schacht", "s", -126); e("bahn", "schacht", "n", -109.5); e("bahn", "schacht", "s", -40.5)
e("tunnel", "haufen", "o", 67.5); e("tunnel", "schacht", "n", 57); e("tunnel", "schacht", "s", 105); e("tunnel", "haufen", "s", 166.5)
e("heiz", "schacht", "n", -78); e("heiz", "schacht", "n", 4.5); e("heiz", "haufen", "o", -52.5); g("heiz", -36, -67.5)
e("saege", "fenster", "w", -21); e("saege", "schacht", "n", -240); e("saege", "haufen", "s", -249)
e("bowl", "fenster", "s", -219); e("bowl", "schacht", "w", 57); e("bowl", "schacht", "w", 99)
e("feuer", "fenster", "o", 18); e("feuer", "schacht", "n", 240); e("feuer", "haufen", "s", 249)
e("waesch", "schacht", "o", 90); e("waesch", "fenster", "s", 231); e("waesch", "schacht", "n", 210)
e("kino", "schacht", "w", 9); e("kino", "schacht", "s", -210); e("kino", "haufen", "n", -244.5)
e("schlaf", "fenster", "w", 78); e("schlaf", "fenster", "s", -222); e("schlaf", "schacht", "o", 51)
e("biblio", "fenster", "o", -15); e("biblio", "schacht", "n", 219); e("biblio", "schacht", "s", 213)
e("musik", "fenster", "s", 240); e("musik", "schacht", "o", 60); e("musik", "schacht", "w", 57)
e("dachn", "haufen", "n", -48); e("dachn", "haufen", "n", 6); e("dachn", "schacht", "s", 30)
e("dachno", "haufen", "n", 90); e("dachno", "haufen", "n", 165); e("dachno", "schacht", "o", -57)
e("dachs", "haufen", "s", -108); e("dachs", "haufen", "s", 42); e("dachs", "schacht", "n", -30)
e("dachso", "haufen", "s", 150); e("dachso", "schacht", "o", 75); e("dachso", "schacht", "n", 135)
e("kanal", "haufen", "n", -162); e("kanal", "schacht", "w", -84); e("kanal", "schacht", "s", -195); g("kanal", -190.5, -87)
e("tresor", "haufen", "n", -108); e("tresor", "schacht", "s", -132); e("tresor", "schacht", "o", -51)
e("mine", "haufen", "n", 72); e("mine", "haufen", "s", 39); e("mine", "haufen", "w", -51)
e("pilz", "haufen", "n", 129); e("pilz", "schacht", "s", 102); e("pilz", "haufen", "s", 132)
e("spiel", "schacht", "n", 159); e("spiel", "schacht", "o", -63); e("spiel", "schacht", "s", 190.5)
-- Die alten Räume sind größer geworden: ein paar Löcher mehr, damit niemand lange auf den nächsten Zombie wartet
e("kantine", "schacht", "o", -8); e("kraft", "haufen", "s", 108); e("hof", "haufen", "w", -105); e("band", "fenster", "s", -147); e("fuhr", "fenster", "s", 146)
e("lade", "schacht", "n", 158); e("labor", "fenster", "w", -5); e("training", "fenster", "s", -62); e("archiv", "schacht", "o", 105); e("teile", "schacht", "o", -21)
ZK.EINSTIEGE = EIN

-- Bosse erscheinen nur in diesen Räumen (genug Platz ringsum)
ZK.BOSSRAEUME = { "halle", "giess", "hof", "band", "fuhr", "kraft", "training", "pruef", "dachw", "dacho", "bahn", "tunnel", "heiz", "pumpe", "bowl", "waesch", "dachn", "dachno", "dachs", "dachso", "kanal", "mine" } :: { string }

return ZK
