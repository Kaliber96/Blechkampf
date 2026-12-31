--!strict
-- Lernende Bots: schreibt mit, WIE Menschen spielen (Laufen, Zielen, Schießen, Deckung, Wege), und macht daraus Spielstile für die Bots.
-- Gespeichert werden Mittelwerte ohne Namen, Konto-Nummer und Uhrzeit; nichts verlässt Roblox. Der allererste Beitrag ist noch der eines Einzelnen (ohne dass
-- dabeisteht, von wem). Die Bots benutzen Gelerntes erst, wenn mindestens 20 Beiträge (bei den Wegen 12) von mindestens vier Menschen darin stecken.
-- Wie STARK ein Bot ist, bestimmt weiter Kampf.luau (Kampf.koennen, Kampf.botWerte). Hier geht es nur um das WIE.
--
-- ===== SCHNITTSTELLE =====
-- Für die Bots (Kampf.luau):
--   Lernen.gruppe(koennen)            = 1 Anfänger, 2 Mittel, 3 Profi (koennen = 0 bis 3 wie Kampf.koennen)
--   Lernen.stil(gruppe, zufall?)      = Spielstil { name, gelernt, gruppe, werte = { [Merkmal] = Zahl } }. Jedes Merkmal aus MERKMALE ist da und liegt
--                                       zwischen „von“ und „bis“. Ohne Gelerntes ein Grundstil; je mehr gelernt ist, desto öfter und stärker das Gelernte.
--                                       zufall: Funktion mit Ergebnis 0 bis 1 (Vorgabe math.random)
--   Lernen.verhaeltnis(stil, merkmal) = so viel mal so groß wie im Mittel seiner Gruppe (0,6 bis 1,6). Für alles, was Stärke ist (reaktion, zielErst,
--                                       zielRuhig, treffer…): Der Bot nimmt seinen Wert aus Kampf.botWerte mal diese Zahl, so bleibt er im Schnitt gleich stark
--   Lernen.wegWert(ort)               = 0 bis 1: Wie gern laufen Menschen auf der laufenden Karte hier? 0 = nichts gelernt oder nie jemand dort
--   Lernen.wegRichtung(ort)           = wohin sie dort meistens laufen (Länge 0 bis 1: wie einig sie sich sind), nil = unbekannt
--   Lernen.wegAnteil()                = 0 bis 1: So viel zählen die gelernten Wege der laufenden Karte (0 = nichts gelernt; mit jedem Beitrag etwas mehr)
--   Lernen.wegZiel(ort, weit, zufall?)= ein beliebter Ort höchstens „weit“ Studs entfernt, nil = nichts gelernt. Ob ein Weg hinführt, prüft der Rufer
--                                       (Karten.erreichbar, Karten.endpunkt)
-- Zum Prüfen (dasselbe Messwerk für Bots; im Spiel läuft es nur bei Menschen):
--   Lernen.messen(k)                  = ab jetzt wird dieser Kämpfer gemessen, gleich ob Mensch oder Bot; vorher Gemessenes ist weg
--   Lernen.kennzahlen(k)              = { [Merkmal] = Zahl } und das Messblatt. Es fehlt, wofür es zu wenig zu sehen gab
--   Lernen.tauglich(k)                = nil = darf gelernt werden, sonst der Grund: "kurz", "untaetig", "schummel", "schuesse", "wenig", "unmoeglich"
-- Zuträger (rufen Kampf.luau und Main.server.luau): start, takt, schuss, gesehen, geladen, matchEnde
-- Besitzer-Menü (Besitzer.luau): uebersicht, schalten, loeschen
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local Karten = require(script.Parent.Karten)

local L = {}
local GRUPPEN = 3

-- ===== ALLE ZAHLEN =====
-- Merkmale eines Spielstils.
--   min, max   was bei einem Menschen möglich ist; liegt ein Wert daneben, zählt sein ganzer Satz nicht
--   von, bis   was ein Bot höchstens davon annimmt (Reaktion nie unter 0,12 s wie „meister“)
--   skala      so groß ist ein deutlicher Unterschied zwischen zwei Menschen (für „welcher Stil ist der ähnlichste?“)
--   grund      GESCHÄTZTE Werte der sechs Grundstile, in der Reihenfolge von L.GRUNDSTILE. Sie gelten, bis genug gelernt ist; gemessen sind sie nicht
type Merkmal = { id: string, min: number, max: number, von: number, bis: number, skala: number, grund: { number }, wiegt: number }
local function merkmal(id: string, min: number, max: number, von: number, bis: number, skala: number, grund: { number }): Merkmal
	return { id = id, min = min, max = max, von = von, bis = bis, skala = skala, grund = grund, wiegt = 1 }
end
--                                      min   max    von   bis  skala   Stürmer Lauerer Springer Vorsichtiger Wanderer Scharfschütze
L.MERKMALE = {
	merkmal("reaktion",       0.08, 2.5,  0.12, 1.2,  0.15, { 0.42, 0.48, 0.40, 0.55, 0.50, 0.45 }), -- Sekunden: Gegner frei zu sehen bis erster Schuss auf ihn (ohne Leitung)
	merkmal("zielErst",       0,    30,   0.5,  20,   4,    { 8,    5,    8.5,  7,    7,    3.5 }), -- Grad daneben beim ersten Schuss (samt Streuung der Waffe)
	merkmal("zielRuhig",      0,    30,   0.3,  15,   3,    { 4.5,  3,    5,    4,    4,    2 }), -- Grad daneben eine halbe Sekunde später
	merkmal("trefferNah",     0,    1,    0,    1,    0.15, { 0.42, 0.42, 0.38, 0.38, 0.40, 0.40 }), -- Anteil der Treffer unter 18 Studs
	merkmal("trefferMittel",  0,    1,    0,    1,    0.15, { 0.28, 0.33, 0.25, 0.28, 0.28, 0.36 }), -- 18 bis 40 Studs
	merkmal("trefferWeit",    0,    1,    0,    1,    0.15, { 0.15, 0.22, 0.13, 0.16, 0.16, 0.30 }), -- darüber
	merkmal("stoss",          0.05, 8,    0.1,  4,    0.5,  { 1.1,  0.7,  0.8,  0.6,  0.8,  0.35 }), -- Sekunden Dauerfeuer am Stück (Waffen ab 2,5 Schuss je Sekunde)
	merkmal("pause",          0.05, 3,    0.1,  2,    0.3,  { 0.35, 0.6,  0.4,  0.7,  0.5,  0.8 }), -- Sekunden dazwischen
	merkmal("schussTempo",    0,    1.8,  0,    1.3,  0.25, { 0.9,  0.35, 1.0,  0.5,  0.75, 0.3 }), -- Tempo beim Schießen (1 = normaler Gang)
	merkmal("seitwechsel",    0,    3,    0,    2,    0.3,  { 0.8,  0.35, 1.1,  0.5,  0.6,  0.3 }), -- Wechsel links/rechts je Sekunde, Gegner in Sicht
	merkmal("seitUnruhe",     0,    2.5,  0.1,  1.2,  0.25, { 0.5,  0.6,  0.55, 0.6,  0.6,  0.6 }), -- wie ungleichmäßig (Streuung durch Mittel der Abstände; 0 = wie ein Uhrwerk)
	merkmal("spruenge",       0,    90,   0,    45,   8,    { 8,    1,    24,   2,    6,    1 }), -- je Minute im Gefecht
	merkmal("ducken",         0,    120,  0,    40,   6,    { 2,    8,    3,    6,    2,    6 }), -- je Minute im Gefecht
	merkmal("abstandNah",     1.5,  160,  5,    40,   7,    { 9,    15,   11,   18,   13,   18 }), -- Studs zum Gegner mit Pistole, MP, Schrotflinte
	merkmal("abstandMittel",  1.5,  160,  7,    60,   9,    { 16,   26,   18,   30,   22,   34 }), -- mit Blaster, Sturmgewehr, LMG, Raketenwerfer
	merkmal("abstandWeit",    1.5,  160,  10,   90,   14,   { 28,   45,   28,   45,   35,   60 }), -- mit Desert Eagle, Scharfschützen- und Jagdgewehr
	merkmal("drang",          -1,   1,    -0.6, 0.9,  0.25, { 0.45, -0.05, 0.25, -0.2, 0.1, -0.1 }), -- 1 = läuft immer auf den Gegner zu, -1 = immer weg
	merkmal("rueckzug",       0,    1,    0,    0.8,  0.2,  { 0.15, 0.35, 0.25, 0.6,  0.35, 0.5 }), -- Anteil Leben, bei dem er zurückweicht
	merkmal("laden",          0,    1,    0,    0.8,  0.2,  { 0.1,  0.35, 0.2,  0.5,  0.3,  0.4 }), -- Anteil Kugeln, der beim Nachladen noch im Magazin ist
	merkmal("ladenDeckung",   0,    1,    0,    1,    0.25, { 0.35, 0.8,  0.45, 0.85, 0.6,  0.8 }), -- Anteil des Nachladens, bei dem kein Gegner zu sehen ist
	merkmal("stehen",         0,    1,    0,    0.7,  0.15, { 0.08, 0.45, 0.08, 0.3,  0.15, 0.5 }), -- Anteil der Zeit
	merkmal("rennen",         0,    1,    0,    0.9,  0.2,  { 0.55, 0.2,  0.5,  0.25, 0.45, 0.2 }), -- Anteil der Zeit
	merkmal("drehen",         0,    905,  60,   600,  70,   { 260,  150,  280,  170,  200,  130 }), -- Grad je Sekunde, wenn er sich dreht
	merkmal("umsehen",        0,    100,  0,    30,   5,    { 4,    12,   5,    14,   9,    8 }), -- Blicke zur Seite oder nach hinten je Minute, kein Gegner in Sicht
	merkmal("deckung",        0,    1,    0,    0.9,  0.2,  { 0.3,  0.6,  0.35, 0.65, 0.45, 0.6 }), -- Anteil eines Gefechts, in dem er keinen Gegner sieht
	merkmal("zielwechsel",    0,    90,   0,    30,   5,    { 8,    4,    8,    4,    6,    3 }), -- je Minute im Gefecht
}
-- Daran erkennt man, wie jemand spielt: Beim Vergleichen zweier Spielweisen zählen diese Merkmale mehrfach, alle anderen einfach
L.PRAEGEND = { spruenge = 4, stehen = 3, ducken = 2, drang = 2, rennen = 2, seitwechsel = 2, abstandNah = 2, abstandMittel = 2, abstandWeit = 2 } :: { [string]: number }
for _, x in L.MERKMALE do x.wiegt = L.PRAEGEND[x.id] or 1 end
-- anteil: so oft kommt der Grundstil bei Anfängern, Mittleren und Profis vor (geschätzt)
L.GRUNDSTILE = {
	{ name = "Stürmer", anteil = { 2, 3, 3 } },
	{ name = "Lauerer", anteil = { 1, 2, 2 } },
	{ name = "Springer", anteil = { 1, 2, 3 } },
	{ name = "Vorsichtiger", anteil = { 3, 2, 1 } },
	{ name = "Wanderer", anteil = { 4, 3, 1 } },
	{ name = "Scharfschütze", anteil = { 1, 2, 2 } },
}
L.ZAHLEN = {
	-- Messen
	TAKT = 0.2, -- Sekunden zwischen zwei Blicken auf denselben Menschen
	JE_TAKT = 2, -- so viele Menschen höchstens in einem Servertakt
	STRAHLEN = 4, JE_BLICK = 3, -- so viele eigene Sichtlinien höchstens in einem Servertakt und je Blick (dazu kommen die der Bots, die ohnehin gerechnet werden)
	WEIT = 160, -- weiter weg sieht auch ein Bot niemanden
	BLICK = math.cos(math.rad(52)), -- so weit zur Seite reicht das Bild eines Menschen
	STILL = 10, -- so lange ohne Bewegung, Blick oder Schuss: Diese Zeit zählt nicht mit
	-- Aussortieren
	SPIELZEIT = 60, GEFECHT = 10, SCHUESSE = 25, MERKMALE = 8, -- mindestens: Sekunden dabei, davon mit Gegner in Sicht, gezielte Schüsse, gemessene Merkmale
	UNTAETIG = 0.3, -- größter Anteil untätiger Zeit
	KONTO_TAGE = 7, -- von jüngeren Konten wird nicht gelernt: Sonst prägte einer mit ein paar frischen Nebenkonten die Bots
	-- Lernen in Runden: In einer Runde zählt jeder Mensch höchstens JE_MENSCH-mal. Ist sie voll, kommt ihr Ergebnis zu den Stilen, und alle zählen wieder.
	-- So lernen die Bots auch von einer festen Spielerschar immer weiter, und doch steckt in jedem Stil viel mehr als ein Einzelner
	JE_MENSCH = 5, -- so viele Matches eines Menschen je Können-Gruppe und Runde. Mit MINDEST = 20 sind das immer mindestens vier verschiedene Menschen
	MINDEST = 20, -- erst ab so vielen Beiträgen einer Runde wird daraus ein Stil
	RUNDE_VOLL = 120, RUNDE_TAGE = 7, -- eine Runde endet frühestens am nächsten Tag mit so vielen Beiträgen, oder nach einer Woche mit mindestens MINDEST
	HALB = 60, -- nach so vielen neuen Beiträgen zählen die Stile früherer Runden halb
	STILE = 6, -- so viele Stile höchstens je Gruppe
	HAUFEN = 12, -- so viele Häufchen ähnlicher Beiträge höchstens in der laufenden Runde
	NEU = 0.4, -- ist jemand weiter als das von allen Häufchen weg (gewogenes Mittel über die Merkmale, in skala²), beginnt ein neues
	GLEICH = 0.15, -- zwei Stile, die sich weniger unterscheiden, sind derselbe
	GEDAECHTNIS = 60, -- ein neuer Beitrag zählt mindestens 1/60: Ältere verblassen
	MISCHUNG = 40, -- Gelerntes zählt n/(n+40): bei 40 Beiträgen die Hälfte, bei 200 fünf Sechstel
	MISCHUNG_MERKMAL = 10, -- dasselbe je Merkmal: Was selten zu messen war, bleibt näher am Grundstil
	-- Wege
	FELD = 8, -- Studs
	KARTE_ZEIT = 30, -- Sekunden auf der Karte, damit der Weg zählt
	KARTE_MINDEST = 12, KARTE_JE_MENSCH = 3, KARTE_VOLL = 60, KARTE_GEDAECHTNIS = 150, KARTE_MISCHUNG = 20, -- wie oben, je Karte und Runde
	KARTE_BREIT = 0.15, -- auf so viele Felder (Anteil aller Felder der Karte) müssen sich die Wege verteilen, damit sie voll zählen, bei halb so vielen nur ein Viertel:
	-- Eine einzelne Ecke lockt fast niemanden. Vier Menschen verteilten sich in der Nachbildung nach 75 s auf rund 17 %
	FELD_HOECHSTENS = 0.05, -- mehr als diesen Anteil gibt ein Mensch keinem Feld (sonst zählte nur, wo jemand lange stand)
	-- Speichern
	LADEN_SEK = 600, NOCHMAL_SEK = 60, WARTEN = 6, HOECHSTENS_OFFEN = 40,
}
local Z = L.ZAHLEN
L.FASSUNG = 1 -- Fassung des gespeicherten Datensatzes: bei jeder Änderung daran um eins hoch, ältere werden dann verworfen
L.KOENNEN_GRENZEN = { 0.8, 1.8 } -- darunter Anfänger, darunter Mittel, sonst Profi
local WAFFEN_ART: { [string]: string } = { pistol = "abstandNah", smg = "abstandNah", shotgun = "abstandNah", deagle = "abstandWeit", sniper = "abstandWeit", jagd = "abstandWeit" }

local MERKMALE: { Merkmal } = L.MERKMALE
local VON: { [string]: Merkmal } = {}
for _, x in MERKMALE do VON[x.id] = x end

function L.gruppe(koennen: number): number
	return if koennen < L.KOENNEN_GRENZEN[1] then 1 elseif koennen < L.KOENNEN_GRENZEN[2] then 2 else 3
end

local K: any = nil -- Kampf.luau und Spielstand.luau, siehe L.start (Kampf lädt dieses Modul, darum nicht umgekehrt)
local Spielstand: any = nil

-- ===== 1. MESSEN =====
-- Je Kämpfer ein Messblatt (k.lernen), nur im Arbeitsspeicher: laufende Summen, keine Aufzeichnung
local laufNr = 0
local function blatt(k: any): any
	laufNr += 1
	return { figur = nil, t = 0, naechst = os.clock() + (laufNr % 7) * 0.03, summe = {}, zahl = {}, geg = {}, wege = {},
		spielzeit = 0, still = 0, gefecht = 0, umfeld = 0, hinter = 0, ruhig = 0, schuesse = 0, sperren = 0, sperre = 0,
		x = 0, z = 0, tempo = 0, roh = 0, grund = 16.9, drehung = 0, basis = 0, seite = 0, sieht = false, letzteSicht = -99, letzterSchuss = -99, letztesLaden = -99, stossZahl = 0, rueckAb = -99, rueckLauf = 0,
		ziel = nil, schussZiel = nil, schussZielAb = -99, luft = false, duckt = false, schaut = false }
end
local function dazu(m: any, id: string, wert: number, mal: number?)
	local g = mal or 1
	m.summe[id] = (m.summe[id] or 0) + wert * g
	m.zahl[id] = (m.zahl[id] or 0) + g
end

function L.messen(k: any)
	k.lernen = blatt(k)
	k.lernenImmer = true
end

local function ping(k: any): number
	if not k.spieler then return 0 end
	local ok, p = pcall(function(): number return k.spieler:GetNetworkPing() end)
	return if ok and type(p) == "number" and p == p then math.clamp(p, 0, 1) else 0
end

-- Wo stand diese Figur zur Zeit t? (Kampf.luau merkt sich die letzten 0,7 s)
local function ortBei(z: any, t: number): (number, number, number)
	local p: Vector3 = z.wurzel.Position
	local s = z.spur
	if not s or z.spurFigur ~= z.figur then return p.X, p.Y, p.Z end
	local nt, n = os.clock(), p
	for i = #s, 1, -1 do
		local a = s[i]
		if a.t <= t then
			local f = if nt > a.t then math.clamp((t - a.t) / (nt - a.t), 0, 1) else 1
			local v: Vector3 = a.p
			return v.X + (n.X - v.X) * f, v.Y + (n.Y - v.Y) * f, v.Z + (n.Z - v.Z) * f
		end
		nt, n = a.t, a.p
	end
	return n.X, n.Y, n.Z
end

local function gegner(m: any, z: any, jetzt: number): any
	local g = m.geg[z]
	if not g then
		g = { frei = false, geprueft = jetzt, ab = jetzt, weg = -99, offen = false, erst = -99, letzter = -99, ruhig = false, botT = -99, botFrei = false }
		m.geg[z] = g
	end
	return g
end

-- Ergebnis einer Sichtlinie. Wird ein Gegner frei, liegt der Augenblick in der Mitte zwischen den beiden letzten Blicken – so stimmt die Reaktionszeit im
-- Mittel. Lagen sie zu weit auseinander, hat er eben erst geschossen oder kann er gerade nicht schießen, zählt dieses Wiedersehen nicht.
local function ergebnis(k: any, m: any, g: any, frei: boolean, jetzt: number)
	if frei and not g.frei then
		g.offen = jetzt - g.geprueft <= 0.35 and jetzt - g.weg > 1.5 and jetzt - m.letzterSchuss > 0.4 and k.ammo > 0 and (k.ladenBis or 0) == 0
		g.ab = (g.geprueft + jetzt) / 2
	elseif g.frei and not frei then
		g.weg, g.offen = jetzt, false
	end
	g.frei, g.geprueft = frei, jetzt
end

-- Ein Bot hat eben geprüft, ob er diesen Menschen sieht: Dieselbe Linie gilt auch andersherum und kostet nichts
function L.gesehen(bot: any, mensch: any, frei: boolean)
	local m = mensch.lernen
	local g = m and m.geg[bot]
	if g then g.botT, g.botFrei = os.clock(), frei end
end

local function kartenName(): string?
	local a = Karten.aktuell
	return if a then "karte_" .. string.gsub(a.n, "[^%w]", "") else nil
end

local function wegMerken(m: any, x: number, z: number, vx: number, vz: number, tempo: number, dt: number)
	local a = Karten.aktuell
	if not a then return end
	if m.karte ~= a then
		local name = kartenName() :: string
		m.karte = a
		m.weg = m.wege[name] or { w = a.w, h = a.h, nx = math.ceil(a.w / Z.FELD), nz = math.ceil(a.h / Z.FELD), zeit = 0, a = {}, dx = {}, dz = {} }
		m.wege[name] = m.weg
	end
	local w = m.weg
	local ix, iz = math.floor((x + w.w / 2) / Z.FELD), math.floor((z + w.h / 2) / Z.FELD)
	if ix < 0 or iz < 0 or ix >= w.nx or iz >= w.nz then return end
	local c = iz * w.nx + ix + 1
	w.zeit += dt
	if tempo < 2.5 then
		w.a[c] = (w.a[c] or 0) + dt * 0.2 -- wo jemand steht, zählt wenig: Es geht um Wege
	else
		w.a[c] = (w.a[c] or 0) + dt
		w.dx[c] = (w.dx[c] or 0) + vx / tempo * dt
		w.dz[c] = (w.dz[c] or 0) + vz / tempo * dt
	end
end

-- Ist das ein Ort im Spiel (und nicht „keine Zahl“ oder unendlich)?
local function echt(p: Vector3): boolean
	return math.abs(p.X) < 1e5 and math.abs(p.Y) < 1e5 and math.abs(p.Z) < 1e5
end
local strahlen = 0 -- eigene Sichtlinien in diesem Takt
local wahlE: { any }, wahlW: { number } = {}, {} -- wer noch eine Sichtlinie braucht, und wie dringend
local AUGE = Vector3.new(0, 1.45, 0)
local function blick(k: any, m: any, jetzt: number)
	local dt = math.min(jetzt - m.t, 0.5)
	m.t = jetzt
	local p: Vector3, look: Vector3 = k.wurzel.Position, k.wurzel.CFrame.LookVector
	local x, y, z = p.X, p.Y, p.Z
	if not echt(p) then -- den Ort seiner Figur meldet der Rechner des Spielers: Unsinn zählt nicht, danach beginnt er von vorn
		m.figur = nil
		return
	end
	local lx, lz = look.X, look.Z
	local ll = math.sqrt(lx * lx + lz * lz)
	if not (ll > 0.01) then return end
	lx, lz = lx / ll, lz / ll
	local drehung = math.atan2(lx, lz)
	if (k.schussSperre or 0) > jetzt and m.sperre ~= k.schussSperre then -- der Schummel-Schutz hat eingegriffen
		m.sperren += 1
		m.sperre = k.schussSperre
	end
	if m.figur ~= k.figur then
		-- neues Leben: von vorn, die Summen bleiben
		m.figur, m.x, m.z, m.drehung, m.basis, m.tempo, m.roh = k.figur, x, z, drehung, drehung, 0, 0
		m.seite, m.sieht, m.letzteSicht, m.ziel, m.schussZiel, m.stossZahl, m.luft, m.duckt, m.rueckLauf = 0, false, -99, nil, nil, 0, false, false, 0
		table.clear(m.geg)
		return
	end
	local vx, vz = (x - m.x) / dt, (z - m.z) / dt
	local mx, mz = (x + m.x) / 2, (z + m.z) / 2 -- Mitte des Wegs seit dem letzten Blick
	m.x, m.z = x, z
	if k.spieler and (k.stillSek or 0) > Z.STILL then
		m.still += dt
		m.drehung = drehung
		return
	end
	m.spielzeit += dt
	local roh = math.sqrt(vx * vx + vz * vz)
	if roh > 60 then vx, vz, roh = 0, 0, m.roh end -- vom Server versetzt
	local grund = 16.9 * (if k.werte then k.werte.spd else 1) * math.max(0.3, k.tempoF or 1)
	m.grund = grund
	m.tempo = (roh + m.roh) / 2 -- über zwei Blicke: Die Leitung liefert Orte unregelmäßig
	m.roh = roh
	dazu(m, "stehen", if roh < 2.5 then 1 else 0, dt)
	dazu(m, "rennen", if m.tempo > grund * 1.15 then 1 else 0, dt)
	wegMerken(m, x, z, vx, vz, roh, dt)
	local dw = math.abs((drehung - m.drehung + math.pi) % (2 * math.pi) - math.pi)
	m.drehung = drehung
	if dw > 0.17 then dazu(m, "drehen", math.deg(dw) / dt) end

	-- Wen sieht er? Erst der Blickwinkel, dann die Sichtlinie: vom Bot nebenbei gerechnet oder selbst. Zuerst, wer lange nicht dran war; vorn im Bild zählt
	-- die Wartezeit dreifach, denn auf den schießt er gleich
	table.clear(wahlE)
	table.clear(wahlW)
	local ziel, zielCos, zielD, sieht = nil, -2, 0, false
	for _, e in K.liste do
		if e == k or not e.lebt or not e.wurzel or not K.feind(k, e) or not echt(e.wurzel.Position) then continue end
		local g = gegner(m, e, jetzt)
		g.da = jetzt
		local q: Vector3 = e.wurzel.Position
		local ex, ez = q.X - x, q.Z - z
		local d = math.sqrt(ex * ex + ez * ez)
		local c = if d > 0.1 then (ex * lx + ez * lz) / d else 1
		if d > Z.WEIT or c < Z.BLICK then
			ergebnis(k, m, g, false, jetzt)
			continue
		end
		g.cos, g.d = c, d
		if jetzt - g.botT <= 0.15 then
			ergebnis(k, m, g, g.botFrei, jetzt)
		else
			table.insert(wahlE, e)
			table.insert(wahlW, (jetzt - g.geprueft) * (if c > 0.9 then 3 else 1))
		end
	end
	local auge = p + AUGE
	for _ = 1, math.min(Z.JE_BLICK, #wahlE) do
		if strahlen >= Z.STRAHLEN then break end
		local i, w = 0, -1
		for j, v in wahlW do
			if v > w then i, w = j, v end
		end
		wahlW[i] = -2
		if w < 0 then break end
		strahlen += 1
		local e = wahlE[i]
		ergebnis(k, m, m.geg[e], K.sicht(auge, e.wurzel.Position + AUGE), jetzt)
	end
	for e, g in m.geg do
		if g.da ~= jetzt then -- tot oder nicht mehr im Match
			g.frei, g.offen, g.geprueft = false, false, jetzt
		elseif g.frei then
			sieht = true
			if g.cos > zielCos then ziel, zielCos, zielD = e, g.cos, g.d end
		end
	end

	local anteil = k.hp / math.max(1, k.maxHp)
	local getroffen = jetzt - (k.letzterSchaden or -99)
	if sieht then
		m.gefecht += dt
		m.letzteSicht = jetzt
		local q: Vector3 = ziel.wurzel.Position
		-- vom Wegmittel aus: Vom Endpunkt aus sähe jeder Schritt zur Seite ein wenig nach Zurückweichen aus
		local ex, ez = q.X - mx, q.Z - mz
		local d = math.max(math.sqrt(ex * ex + ez * ez), 0.5)
		local hin, quer = (vx * ex + vz * ez) / d, (vx * ez - vz * ex) / d
		dazu(m, "drang", math.clamp(hin / grund, -1, 1), dt)
		dazu(m, WAFFEN_ART[D.WAFFEN[k.wi].m] or "abstandMittel", zielD, dt)
		if m.ziel ~= ziel then m.ziel, m.seite, m.seiteAb = ziel, 0, nil end
		if math.abs(quer) > grund * 0.25 then
			local s = if quer > 0 then 1 else -1
			if m.seite ~= 0 and s ~= m.seite then
				dazu(m, "seit", 1)
				if m.seiteAb then
					local ab = jetzt - m.seiteAb
					dazu(m, "seitAb", ab)
					m.seitQuadrat = (m.seitQuadrat or 0) + ab * ab
				end
				m.seiteAb = jetzt
			end
			m.seite = s
		end
		-- Zurückweichen: eben getroffen und zwei Blicke lang deutlich vom Gegner weg
		m.rueckLauf = if hin < -0.35 * grund then m.rueckLauf + 1 else 0
		if m.rueckLauf == 2 and getroffen < 3 and anteil < 0.97 and jetzt - m.rueckAb > 4 then
			m.rueckAb = jetzt
			dazu(m, "rueckzug", anteil)
		end
	elseif m.sieht then
		-- Sicht eben abgerissen: Lief er getroffen in Deckung?
		if getroffen < 2 and anteil < 0.97 and roh > grund * 0.5 and jetzt - m.rueckAb > 4 then
			m.rueckAb = jetzt
			dazu(m, "rueckzug", anteil)
		end
		m.seite, m.seiteAb, m.rueckLauf = 0, nil, 0
	end
	m.sieht = sieht
	local seit = jetzt - m.letzteSicht
	if seit < 4 then
		m.umfeld += dt
		if not sieht then m.hinter += dt end
	end

	-- Springen und Ducken. Bei Menschen zählt, was der Server sieht: Höhe über dem letzten Boden, Abstand zum Boden (Kampf.luau misst beides ohnehin)
	local luft, duckt = false, false
	if k.spieler then
		luft = k.flugSeit ~= nil and y - k.flugBoden.Y > 0.5
		duckt = not luft and k.bodenAbstand ~= nil and k.bodenAbstand < k.wurzel.Size.Y / 2 + k.hum.HipHeight - 0.3 * (k.groesse or 1)
	else
		luft = k.hum.FloorMaterial == Enum.Material.Air
		duckt = k.ki.duckt == true
	end
	if seit < 1 then
		if luft and (not m.luft or (k.spieler and k.flugBoden ~= m.luftBoden)) then dazu(m, "sprung", 1) end
		if duckt and not m.duckt then dazu(m, "duck", 1) end
	end
	m.luft, m.duckt, m.luftBoden = luft, duckt, k.flugBoden

	-- Umsehen: Kein Gegner da, und der Blick geht woandershin als der Weg (im Stehen: woandershin als bisher)
	if seit > 1 then
		m.ruhig += dt
		local schaut = false
		if roh > 2.5 then
			schaut = (vx * lx + vz * lz) / roh < 0.7
			m.basis = drehung
		else
			schaut = math.abs((drehung - m.basis + math.pi) % (2 * math.pi) - math.pi) > 0.79
			if schaut and m.schaut and jetzt - m.schautAb > 1 then schaut, m.basis = false, drehung end -- er bleibt dabei: Das ist jetzt seine Richtung
		end
		if schaut and not m.schaut then
			dazu(m, "schau", 1)
			m.schautAb = jetzt
		end
		m.schaut = schaut
	end
end

-- Ein Schuss, schon verrechnet. von = Auge des Schützen, enden = wo die Kugeln ankamen, wen = getroffener Gegner (nil = keiner)
function L.schuss(k: any, von: Vector3, enden: { Vector3 }, wen: any?)
	local m = k.lernen
	if not m or #enden == 0 or m.figur ~= k.figur then return end
	local jetzt = os.clock()
	local rx, ry, rz = 0, 0, 0
	for _, e in enden do rx, ry, rz = rx + e.X, ry + e.Y, rz + e.Z end
	rx, ry, rz = rx / #enden - von.X, ry / #enden - von.Y, rz / #enden - von.Z
	local rl, rh = math.sqrt(rx * rx + ry * ry + rz * rz), math.sqrt(rx * rx + rz * rz)
	if not (rl > 0.1 and rh > 0.05 and rl < 1e5) then return end
	-- Auf wen zielte er? Der Mensch sieht die anderen eine Leitungslänge und rund 0,1 s später als der Server
	local leitung = ping(k)
	local t = if k.spieler then jetzt - leitung - 0.1 else jetzt
	local best, bg, winkel, weit = nil, nil, 30, 0
	for z, g in m.geg do
		if (g.frei or z == wen) and z.wurzel and echt(z.wurzel.Position) then
			local px, py, pz = ortBei(z, t)
			local ex, ez = px - von.X, pz - von.Z
			local dh = math.sqrt(ex * ex + ez * ez)
			local gr = z.groesse or 1
			local ey = math.clamp(von.Y + ry / rh * dh, py - gr, py + 1.7 * gr) - von.Y -- der Körper ist hoch: Es zählt die Stelle, die der Schuss am besten trifft
			local el = math.sqrt(dh * dh + ey * ey)
			local w = if el > 0.1 then math.deg(math.acos(math.clamp((rx * ex + ry * ey + rz * ez) / (rl * el), -1, 1))) else 0
			if w < winkel or z == wen then
				best, bg, winkel, weit = z, g, w, el
				if z == wen then break end
			end
		end
	end
	local davor = jetzt - m.letzterSchuss
	m.letzterSchuss = jetzt
	if not best then
		m.stossZahl = 0
		return
	end
	m.schuesse += 1
	dazu(m, if weit < 18 then "trefferNah" elseif weit < 40 then "trefferMittel" else "trefferWeit", if wen then 1 else 0)
	dazu(m, "schussTempo", math.min(m.tempo / m.grund, 1.7))
	if bg.offen then
		bg.offen = false
		local r = jetzt - bg.ab - leitung
		if r > 0.05 and r < 2.5 then dazu(m, "reaktion", r) end
	end
	if jetzt - bg.letzter > 2 then
		bg.erst, bg.ruhig = jetzt, false
		dazu(m, "zielErst", winkel)
	elseif not bg.ruhig and jetzt - bg.erst >= 0.35 and jetzt - bg.erst <= 1.2 then
		bg.ruhig = true
		dazu(m, "zielRuhig", winkel)
	end
	bg.letzter = jetzt
	if m.schussZiel ~= best then
		if m.schussZiel and m.schussZiel.lebt and jetzt - m.schussZielAb < 3 then dazu(m, "wechsel", 1) end
		m.schussZiel = best
	end
	m.schussZielAb = jetzt
	-- Feuerstöße: nur bei Waffen, mit denen man auch durchfeuern kann
	local rate = k.werte.rate
	if rate < 2.5 then return end
	local takt = 1 / rate
	if m.stossZahl > 0 and davor <= takt * 1.6 + 0.12 then
		m.stossZahl += 1
	else
		if m.stossZahl > 0 then
			dazu(m, "stoss", m.stossZahl * takt)
			if davor < 3 and m.letztesLaden < jetzt - davor then dazu(m, "pause", math.max(0.05, davor - takt)) end
		end
		m.stossZahl = 1
	end
end

-- Nachladen beginnt
function L.geladen(k: any)
	local m = k.lernen
	if not m then return end
	local jetzt = os.clock()
	m.letztesLaden = jetzt
	dazu(m, "laden", math.clamp(k.ammo / math.max(1, k.werte.mag), 0, 1))
	dazu(m, "ladenDeckung", if jetzt - m.letzteSicht > 0.5 then 1 else 0)
end

-- Aus den Summen werden Kennzahlen. Wofür es zu wenig zu sehen gab, das fehlt
local MITTEL: { [string]: number } = { reaktion = 4, zielErst = 4, zielRuhig = 4, trefferNah = 10, trefferMittel = 10, trefferWeit = 10, stoss = 5, pause = 5, schussTempo = 15, abstandNah = 10, abstandMittel = 10,
	abstandWeit = 10, drang = 10, rueckzug = 2, laden = 3, ladenDeckung = 3, stehen = 30, rennen = 30, drehen = 10 } -- mindestens so viele Fälle (oder Sekunden)
function L.kennzahlen(k: any): ({ [string]: number }, any)
	local m = k.lernen
	local w: { [string]: number } = {}
	if not m then return w, nil end
	for id, mindest in MITTEL do
		local n = m.zahl[id] or 0
		if n >= mindest then w[id] = m.summe[id] / n end
	end
	if m.gefecht >= Z.GEFECHT then
		w.seitwechsel = (m.zahl.seit or 0) / m.gefecht
		w.spruenge = (m.zahl.sprung or 0) * 60 / m.gefecht
		w.ducken = (m.zahl.duck or 0) * 60 / m.gefecht
		w.zielwechsel = (m.zahl.wechsel or 0) * 60 / m.gefecht
		local n = m.zahl.seitAb or 0
		if n >= 5 then
			local mittel = m.summe.seitAb / n
			w.seitUnruhe = math.sqrt(math.max(0, m.seitQuadrat / n - mittel * mittel)) / mittel
		end
	end
	if m.umfeld >= 15 then w.deckung = m.hinter / m.umfeld end
	if m.ruhig >= 15 then w.umsehen = (m.zahl.schau or 0) * 60 / m.ruhig end
	return w, m
end

function L.tauglich(k: any): string?
	local w, m = L.kennzahlen(k)
	if not m or m.spielzeit + m.still < Z.SPIELZEIT then return "kurz" end
	if m.still > Z.UNTAETIG * (m.spielzeit + m.still) then return "untaetig" end
	if m.spielzeit < Z.SPIELZEIT or m.gefecht < Z.GEFECHT then return "kurz" end
	if m.sperren > 0 or (k.verdacht or 0) > math.max(3, m.schuesse * 0.05) then return "schummel" end
	if m.schuesse < Z.SCHUESSE then return "schuesse" end
	local n = 0
	for id, v in w do
		local x = VON[id]
		if v ~= v or v < x.min or v > x.max then return "unmoeglich" end
		n += 1
	end
	if n < Z.MERKMALE then return "wenig" end
	-- Fast jeder Schuss sitzt, auch auf Entfernung: Das schafft kein Mensch
	for _, id in { "trefferMittel", "trefferWeit" } do
		if (m.zahl[id] or 0) >= 40 and m.summe[id] / m.zahl[id] > 0.97 then return "unmoeglich" end
	end
	return nil
end

-- ===== 2. AUSWERTEN =====
-- Datensatz: v Fassung, g Zählung der Löschungen, aus = Lernen ausgeschaltet, m Matches, nr nächste Stil-Nummer,
-- gr = je Gruppe { n Beiträge, r Runde (Nummer des Tages, an dem sie begann), rn Beiträge der Runde, st = Stile aus früheren Runden, neu = Häufchen der laufenden }
-- Stil und Häufchen: { nr, n Beiträge, w = { [Merkmal] = { Mittel, Streuung², Beiträge } } }
function L.tag(): number -- Nummer des heutigen Tages
	return math.floor(os.time() / 86400)
end
local function leer(g: number?, aus: boolean?): any
	local gr = {}
	for i = 1, GRUPPEN do gr[i] = { n = 0, r = 0, rn = 0, st = {}, neu = {} } end
	return { v = L.FASSUNG, g = g or 0, aus = aus == true, m = 0, nr = 1, gr = gr }
end
local function ganz(v: any): number?
	return if type(v) == "number" and v == v and v >= 0 and v <= 1e12 then math.floor(v) else nil
end

-- Gespeichertes prüfen. Kaputtes und Unmögliches fällt heraus, der Rest bleibt; nie ein Fehler. Zweiter Wert: von einer neueren Fassung des Spiels – nicht anfassen
local function pruefen(roh: any): (any, boolean)
	if roh == nil then return leer(), false end
	if type(roh) ~= "table" then return leer(L.tag()), false end -- (Zählung verloren: Der Tag ist höher als jede frühere, so zählen alle wieder)
	local v = ganz(roh.v)
	if v and v > L.FASSUNG then return leer(), true end
	local d = leer(ganz(roh.g) or L.tag(), roh.aus == true)
	if v ~= L.FASSUNG or type(roh.gr) ~= "table" then return d, false end
	d.m = ganz(roh.m) or 0
	local hoch = 0
	local function lesen(l: any, hoechstens: number): { any }
		local gut = {}
		if type(l) ~= "table" then return gut end
		for j = 1, hoechstens do
			local s = l[j]
			if type(s) ~= "table" or type(s.w) ~= "table" then continue end
			local n, nr = ganz(s.n), ganz(s.nr)
			if not n or n < 1 or not nr then continue end
			local w, zahl = {}, 0
			for _, x in MERKMALE do
				local e = s.w[x.id]
				if type(e) ~= "table" then continue end
				local mittel, streu, en = e[1], e[2], ganz(e[3])
				if type(mittel) == "number" and mittel >= x.min and mittel <= x.max and type(streu) == "number" and streu >= 0 and streu <= (x.max - x.min) ^ 2 and en and en >= 1 then
					w[x.id] = { mittel, streu, math.min(en, n) }
					zahl += 1
				end
			end
			if zahl >= Z.MERKMALE then
				table.insert(gut, { nr = nr, n = n, w = w })
				hoch = math.max(hoch, nr)
			end
		end
		return gut
	end
	for i = 1, GRUPPEN do
		local a, b = roh.gr[i], d.gr[i]
		if type(a) ~= "table" then continue end
		b.n = ganz(a.n) or 0
		b.st = lesen(a.st, Z.STILE)
		local r, rn = ganz(a.r), ganz(a.rn)
		if r and rn and r <= L.tag() + 1 then -- (sonst beginnt einfach eine neue Runde; + 1: Um Mitternacht gehen nicht alle Uhren gleich)
			b.r, b.rn, b.neu = r, rn, lesen(a.neu, Z.HAUFEN)
		end
	end
	d.nr = math.max(ganz(roh.nr) or 1, hoch + 1)
	return d, false
end
L.pruefen = pruefen

-- Wie verschieden sind zwei Sätze? Gewogenes Mittel über die gemeinsamen Merkmale, 1 = im Schnitt eine skala auseinander
local function abstand(a: { [string]: number }, b: (string) -> number?): number
	local s, n = 0, 0
	for _, x in MERKMALE do
		local va, vb = a[x.id], b(x.id)
		if va and vb then
			s += math.min(9, ((va - vb) / x.skala) ^ 2) * x.wiegt
			n += x.wiegt
		end
	end
	return if n > 0 then s / n else math.huge
end
local function mittelVon(s: any): (string) -> number?
	return function(id: string): number?
		local e = s.w[id]
		return if e then e[1] else nil
	end
end
local function stilAbstand(a: any, b: any): number
	local w: { [string]: number } = {}
	for id, e in a.w do w[id] = e[1] end
	return abstand(w, mittelVon(b))
end

local function rund(v: number): number
	return math.round(v * 1e4) / 1e4
end

-- Zwei Stile (oder Häufchen) werden einer, gewogen nach ihren Beiträgen
local function vereint(a: any, b: any): any
	local w = {}
	for _, x in MERKMALE do
		local p, q = a.w[x.id], b.w[x.id]
		if p and q then
			local n = p[3] + q[3]
			local f, ab = q[3] / n, q[1] - p[1]
			w[x.id] = { rund(p[1] + f * ab), rund((1 - f) * p[2] + f * q[2] + f * (1 - f) * ab * ab), n }
		elseif p or q then
			w[x.id] = table.clone(p or q)
		end
	end
	return { nr = a.nr, n = a.n + b.n, w = w }
end
-- Welche beiden passen am besten zusammen? Zwei kleine eher als zwei große: So bleiben die großen Lager getrennt, und Einzelne halten keinen Platz besetzt.
-- Antwort: ihre Plätze und wie viel dabei verschwimmt
local function engste(l: { any }, darf: ((any) -> boolean)?): (number?, number?, number)
	local bi, bj, bk = nil, nil, math.huge
	for i, a in l do
		if darf and not darf(a) then continue end
		for j = i + 1, #l do
			local b = l[j]
			if darf and not darf(b) then continue end
			local kosten = stilAbstand(a, b) * a.n * b.n / (a.n + b.n)
			if kosten < bk or not bi then bi, bj, bk = i, j, kosten end
		end
	end
	return bi, bj, bk
end
local function zusammen(l: { any }, i: number, j: number)
	l[i] = vereint(l[i], l[j])
	table.remove(l, j)
end

-- Einen Beitrag einrechnen: Das ähnlichste Häufchen der laufenden Runde wird ein Stück mitgezogen
local function einrechnen(d: any, gruppe: number, w: { [string]: number })
	local G = d.gr[gruppe]
	G.n += 1
	G.rn += 1
	local best, bd = nil, math.huge
	for _, s in G.neu do
		local ab = abstand(w, mittelVon(s))
		if ab < bd then best, bd = s, ab end
	end
	if best and bd > Z.NEU then
		-- Er spielt anders als alle: neues Häufchen. Ist kein Platz frei, rücken die beiden zusammen, die am besten passen (oder er kommt doch zum ähnlichsten)
		if #G.neu >= Z.HAUFEN then
			local i, j, kosten = engste(G.neu)
			if i and j and kosten < bd * best.n / (best.n + 1) then
				zusammen(G.neu, i, j)
				best = nil
			end
		else
			best = nil
		end
	end
	if not best then
		best = { nr = d.nr, n = 0, w = {} }
		d.nr += 1
		table.insert(G.neu, best)
	end
	best.n += 1
	for _, x in MERKMALE do
		local v = w[x.id]
		if not v then continue end
		local e = best.w[x.id]
		if not e then
			best.w[x.id] = { rund(v), 0, 1 }
		else
			local r = math.max(1 / (e[3] + 1), 1 / Z.GEDAECHTNIS)
			local ab = v - e[1]
			e[1] = rund(e[1] + r * ab)
			e[2] = rund((1 - r) * (e[2] + r * ab * ab))
			e[3] += 1
		end
	end
end

-- Welche Stile gelten jetzt? Die aus früheren Runden und alles aus der laufenden, was schon MINDEST Beiträge hat. Am Ende der Runde wird genau das
-- festgeschrieben, darum springt dabei nichts. Verändert G nicht
local function klein(s: any): boolean
	return s.n < Z.MINDEST
end
local function geltende(G: any): { any }
	local l: { any } = table.clone(G.neu)
	-- kleine Häufchen mit dem ähnlichsten anderen kleinen zusammenlegen, bis es reicht: Auch von wenigen, ganz verschiedenen Menschen wird so ihr Mittel gelernt
	while true do
		local i, j = engste(l, klein)
		if not i or not j then break end
		zusammen(l, i, j)
	end
	local frisch, zahl = {}, 0
	for _, s in l do
		if not klein(s) then
			table.insert(frisch, s)
			zahl += s.n
		end
	end
	if zahl == 0 then return G.st end
	local alle, f = {}, 0.5 ^ (zahl / Z.HALB)
	for _, s in G.st do
		local n = math.round(s.n * f)
		if n < 1 then continue end
		local w = {}
		for id, e in s.w do w[id] = { e[1], e[2], math.max(1, math.round(e[3] * f)) } end
		table.insert(alle, { nr = s.nr, n = n, w = w })
	end
	for _, s in frisch do table.insert(alle, s) end
	-- fast gleiche zusammenlegen, und wenn es zu viele sind, die am besten passen
	local i = 1
	while i <= #alle do
		local j = i + 1
		while j <= #alle do
			if stilAbstand(alle[i], alle[j]) < Z.GLEICH then zusammen(alle, i, j) else j += 1 end
		end
		i += 1
	end
	while #alle > Z.STILE do
		local a, b = engste(alle)
		if not a or not b then break end
		zusammen(alle, a, b)
	end
	return alle
end

-- Ist die Runde zu Ende? Dann beginnt mit dem nächsten Beitrag eine neue. mindest, voll: Beiträge
local function vorbei(r: number, rn: number, mindest: number, voll: number): boolean
	local alt = L.tag() - r
	return r == 0 or (rn >= voll and alt >= 1) or (rn >= mindest and alt >= Z.RUNDE_TAGE)
end
-- In welche Runde gehört ein Beitrag von jetzt?
local function runde(r: number, rn: number, mindest: number, voll: number): number
	return if vorbei(r, rn, mindest, voll) then math.max(r + 1, L.tag()) else r
end

local function kopie(t: any): any
	if type(t) ~= "table" then return t end
	local n: any = {}
	for k, v in t do n[k] = kopie(v) end
	return n
end

-- basis = was zuletzt aus dem Speicher kam; offen = eigene Matches, die noch nicht dort stehen; stand = beides zusammen, damit wird gespielt
local basis: any = leer()
local offen: { any } = {} -- je Match { g = Löschungs-Zählung beim Messen, l = { { gr, r = Runde, w } } }
local wunsch: { aus: boolean?, loeschen: boolean? } = {} -- vom Besitzer, noch nicht im Speicher
local stand: any = leer()
-- Nur Beiträge der laufenden Runde: Einer aus einer anderen ist auch dort mitgezählt worden (JE_MENSCH)
local function anwenden(d: any, matches: { any }): number
	local zahl = 0
	for _, b in matches do
		if b.g ~= d.g then continue end
		local kam = false
		for _, x in b.l do
			local G = d.gr[x.gr]
			if x.r > G.r and vorbei(G.r, G.rn, Z.MINDEST, Z.RUNDE_VOLL) then G.st, G.neu, G.r, G.rn = geltende(G), {}, x.r, 0 end
			if x.r == G.r then
				einrechnen(d, x.gr, x.w)
				kam = true
			end
		end
		if kam then
			d.m += 1
			zahl += 1
		end
	end
	return zahl
end
local gelten: { { any } } = { {}, {}, {} } -- je Gruppe die Stile, nach denen die Bots spielen
local function neuRechnen()
	local d = if wunsch.loeschen then leer(basis.g + 1, basis.aus) else kopie(basis)
	if wunsch.aus ~= nil then d.aus = wunsch.aus end
	anwenden(d, offen)
	stand = d
	for i = 1, GRUPPEN do gelten[i] = geltende(d.gr[i]) end
end

-- ===== WEGE =====
-- Datensatz je Karte: v, g, n Beiträge, r Runde, rn Beiträge der Runde, nx, nz, z = { Feld, Aufenthalt, Richtung x, Richtung z, Feld, … } in Hunderttausendsteln, nur besuchte Felder
type Weg = { g: number, n: number, r: number, rn: number, nx: number, nz: number, a: { number }, dx: { number }, dz: { number }, hoch: number, breit: number }
local ohneSpeicher, zuNeu = false, false -- kein Speicher da (gelernt wird nur bis zum Ende des Servers); im Speicher steht etwas von einer neueren Fassung
local karten: { [string]: any } = {} -- Name = { basis, stand, offen, ab, geladen, schreibt, schrieb }
local function wegLeer(nx: number, nz: number, g: number): Weg
	local n = nx * nz
	return { g = g, n = 0, r = 0, rn = 0, nx = nx, nz = nz, a = table.create(n, 0), dx = table.create(n, 0), dz = table.create(n, 0), hoch = 0, breit = 0 }
end
local function wegPruefen(roh: any, nx: number, nz: number, g: number): Weg
	local w = wegLeer(nx, nz, g)
	if type(roh) ~= "table" or roh.v ~= L.FASSUNG or roh.g ~= g or roh.nx ~= nx or roh.nz ~= nz or type(roh.z) ~= "table" then return w end
	local n = ganz(roh.n)
	if not n or n < 1 or #roh.z > 4 * nx * nz then return w end
	for i = 1, #roh.z - 3, 4 do
		local c, a, dx, dz = ganz(roh.z[i]), roh.z[i + 1], roh.z[i + 2], roh.z[i + 3]
		if c and c >= 1 and c <= nx * nz and type(a) == "number" and a > 0 and a <= 1e5 and type(dx) == "number" and type(dz) == "number" and dx * dx + dz * dz <= (a + 2) ^ 2 then
			w.a[c], w.dx[c], w.dz[c] = a / 1e5, dx / 1e5, dz / 1e5
		end
	end
	w.n = n
	local r, rn = ganz(roh.r), ganz(roh.rn)
	if r and rn and r <= L.tag() + 1 then w.r, w.rn = r, rn end
	return w
end
local function wegPacken(w: Weg): any
	local z = {}
	for c, a in w.a do
		local e = math.round(a * 1e5)
		if e > 0 then
			table.insert(z, c)
			table.insert(z, e)
			table.insert(z, math.round(w.dx[c] * 1e5))
			table.insert(z, math.round(w.dz[c] * 1e5))
		end
	end
	return { v = L.FASSUNG, g = w.g, n = w.n, r = w.r, rn = w.rn, nx = w.nx, nz = w.nz, z = z }
end
-- Eine Runde endet erst mit KARTE_MINDEST Beiträgen: So stecken auch in den Wegen immer mindestens vier Menschen, und keiner trägt mehr als ein Viertel bei
local function wegDazu(w: Weg, b: any): boolean
	if b.r > w.r and vorbei(w.r, w.rn, Z.KARTE_MINDEST, Z.KARTE_VOLL) then w.r, w.rn = b.r, 0 end
	if b.r ~= w.r then return false end
	w.rn += 1
	local r = math.max(1 / (w.n + 1), 1 / Z.KARTE_GEDAECHTNIS)
	w.n += 1
	for c = 1, #w.a do
		w.a[c] += r * ((b.a[c] or 0) - w.a[c])
		w.dx[c] += r * ((b.dx[c] or 0) - w.dx[c])
		w.dz[c] += r * ((b.dz[c] or 0) - w.dz[c])
	end
	return true
end
-- Vom Messblatt zum Beitrag: Anteile statt Sekunden, je Mensch und Match gleich viel. nil = unbrauchbar
local function wegBeitrag(w: any, r: number): any
	local summe = 0
	for c, a in w.a do
		if not (a > 0 and a < 1e5 and math.abs(w.dx[c] or 0) <= a * 1.01 and math.abs(w.dz[c] or 0) <= a * 1.01) then return nil end -- (auch „keine Zahl“ fällt hier durch)
		summe += a
	end
	if summe <= 0 then return nil end
	local b = { r = r, a = {}, dx = {}, dz = {} }
	for c, a in w.a do
		local f = math.min(a / summe, Z.FELD_HOECHSTENS) / a
		b.a[c], b.dx[c], b.dz[c] = a * f, (w.dx[c] or 0) * f, (w.dz[c] or 0) * f
	end
	return b
end
local function wegRechnen(e: any)
	local w: Weg = { g = e.basis.g, n = e.basis.n, r = e.basis.r, rn = e.basis.rn, nx = e.basis.nx, nz = e.basis.nz, a = table.clone(e.basis.a), dx = table.clone(e.basis.dx), dz = table.clone(e.basis.dz), hoch = 0, breit = 0 }
	for _, b in e.offen do wegDazu(w, b) end
	-- was in den besten 10 % der besuchten Felder üblich ist, gilt als 1
	local l = {}
	local summe, quadrat = 0, 0
	for _, a in w.a do
		if a > 0 then
			table.insert(l, a)
			summe += a
			quadrat += a * a
		end
	end
	table.sort(l)
	w.breit = if quadrat > 0 then summe * summe / quadrat else 0 -- auf so viele Felder verteilen sich die Wege (viele kaum besuchte zählen wenig)
	w.hoch = if #l > 0 then l[math.max(1, math.ceil(#l * 0.9))] else 0
	e.stand = w
end
local function karteVon(name: string, nx: number, nz: number): any
	local e = karten[name]
	if not e or e.basis.nx ~= nx or e.basis.nz ~= nz or e.basis.g ~= stand.g then
		e = { basis = wegLeer(nx, nz, stand.g), offen = {}, ab = -1e9, geladen = ohneSpeicher, schreibt = false, schrieb = 0 }
		wegRechnen(e)
		karten[name] = e
	end
	return e
end

-- ===== 3. SPEICHERN UND LADEN =====
L.LAGER, L.LAGER_STUDIO = "Blechduell_Lernen_v1", "Blechduell_Lernen_Studio_v1" -- Tests in Studio verändern die echten Daten nie
local lager: { [string]: any } = {}
local gewarnt = false
local geladen = false -- einmal erfolgreich geladen? Vorher ist unbekannt, welche Runde läuft und wer schon wie oft zählte: Dann wird nichts eingesammelt
local laufend = 0 -- so viele Schreibvorgänge sind gerade unterwegs
L.schreiben = 0 -- so viele Schreibvorgänge gab es (für die Prüfungen)
local function fehler(was: any)
	local text = string.lower(tostring(was))
	if string.find(text, "publish", 1, true) or (RunService:IsStudio() and (string.find(text, "studio", 1, true) or string.find(text, "api services", 1, true))) then
		ohneSpeicher, geladen = true, true -- nie veröffentlicht oder Studio ohne Zugriff: Gelernt wird nur, bis der Server endet
	elseif not gewarnt then
		gewarnt = true
		warn("[Blechduell] Lernen: Speicher nicht erreichbar, das Spiel läuft weiter:", was)
	end
end
local function speicher(): any
	if ohneSpeicher then return nil end
	local name = if RunService:IsStudio() then L.LAGER_STUDIO else L.LAGER
	if not lager[name] then
		local ok, ds = pcall(function(): any return DataStoreService:GetDataStore(name) end)
		if not ok then
			fehler(ds)
			return nil
		end
		lager[name] = ds
	end
	return lager[name]
end
-- Genug Anfragen übrig? Der Spielstand der Spieler geht immer vor: So viele, wie er für alle auf einmal braucht, bleiben frei
local function budget(art: string): boolean
	local ok, n = pcall(function(): number
		return DataStoreService:GetRequestBudgetForRequestType((Enum.DataStoreRequestType :: any)[art])
	end)
	return not ok or type(n) ~= "number" or n > 10 + 2 * #game:GetService("Players"):GetPlayers()
end

-- Stand aus dem Speicher übernehmen. Hat inzwischen jemand gelöscht (andere Zählung), ist auch alles hier Gemessene hinfällig
local function uebernehmen(d: any)
	local anders = d.g ~= basis.g
	basis = d
	if anders and not wunsch.loeschen then
		for i = #offen, 1, -1 do
			if offen[i].g ~= d.g then table.remove(offen, i) end
		end
		karten = {}
		for _, k in (if K then K.liste else {}) :: { any } do
			if not k.lernenImmer then k.lernen = nil end
		end
	end
	neuRechnen()
end

local schreibt, schrieb = false, 0
local function stileLaden()
	local ds = speicher()
	if not ds or schreibt or not budget("GetAsync") then return end
	local vorher = schrieb
	local ok, roh = pcall(function(): any return ds:GetAsync("stile") end)
	if not ok then return fehler(roh) end
	if schreibt or schrieb ~= vorher then return end -- inzwischen selbst geschrieben: Dabei kam Neueres zurück
	local d, neuer = pruefen(roh)
	zuNeu = neuer
	if not neuer then
		geladen = true
		uebernehmen(d)
	end
end
L.stileLaden = stileLaden

-- Ein Schreibvorgang. Eingerechnet wird in das, was gerade im Speicher steht: So überschreiben sich zwei Server nicht. Klappt es nicht, bleibt alles
-- offen und kommt beim nächsten Mal dran
local function stileSchreiben(): boolean
	if schreibt or zuNeu then return false end
	if #offen == 0 and next(wunsch :: any) == nil then return true end
	local ds = speicher()
	if not ds then
		if ohneSpeicher then
			basis, offen, wunsch = stand, {}, {}
			neuRechnen()
		end
		return false
	end
	if not budget("UpdateAsync") then return false end
	schreibt = true
	laufend += 1
	L.schreiben += 1
	local mit, w = table.clone(offen), table.clone(wunsch)
	local d: any, neuer = nil, false
	local ok, was = pcall(function(): any
		return ds:UpdateAsync("stile", function(alt: any): any
			d, neuer = pruefen(alt)
			if neuer then return nil end
			if w.loeschen then d = leer(d.g + 1, d.aus) end
			if w.aus ~= nil then d.aus = w.aus end
			-- (nach dem eigenen Löschen gilt schon die neue Zählung; ausgeschaltet zählt nichts mehr)
			local zahl = if d.aus then 0 else anwenden(d, mit)
			return if zahl > 0 or next(w :: any) ~= nil then d else nil
		end)
	end)
	schreibt = false
	schrieb += 1
	laufend -= 1
	if not ok then
		fehler(was)
		return false
	end
	zuNeu = neuer
	if neuer then return false end
	for _, b in mit do
		local i = table.find(offen, b)
		if i then table.remove(offen, i) end
	end
	if wunsch.aus == w.aus then wunsch.aus = nil end
	if w.loeschen then
		basis = { g = d.g } -- schon beim Löschen aufgeräumt: nicht noch einmal
		wunsch.loeschen = nil
	end
	geladen = true
	uebernehmen(kopie(d))
	return true
end

local function karteLaden(name: string, e: any)
	e.ab = os.clock() - Z.LADEN_SEK + Z.NOCHMAL_SEK -- klappt es nicht: in einer Minute noch einmal
	local ds = speicher()
	if not ds then
		e.geladen = ohneSpeicher
		return
	end
	if e.schreibt or not budget("GetAsync") then return end
	local vorher = e.schrieb
	local ok, roh = pcall(function(): any return ds:GetAsync(name) end)
	if not ok then
		e.geladen = e.geladen or ohneSpeicher
		return fehler(roh)
	end
	if karten[name] ~= e or e.schreibt or e.schrieb ~= vorher then return end
	e.ab, e.geladen = os.clock(), true
	e.basis = wegPruefen(roh, e.basis.nx, e.basis.nz, e.basis.g)
	wegRechnen(e)
end
local function karteSchreiben(name: string, e: any): boolean
	if stand.aus then e.offen = {} end
	if #e.offen == 0 then return true end
	if e.schreibt then return false end -- sonst stünden dieselben Beiträge zweimal im Speicher
	local ds = speicher()
	if not ds then
		if ohneSpeicher then e.basis, e.offen = e.stand, {} end
		return false
	end
	if zuNeu or not budget("UpdateAsync") then return false end
	L.schreiben += 1
	laufend += 1
	e.schreibt = true
	local mit = table.clone(e.offen)
	local w: any = nil
	local ok, was = pcall(function(): any
		return ds:UpdateAsync(name, function(alt: any): any
			w = nil
			if type(alt) == "table" and ((ganz(alt.v) or 0) > L.FASSUNG or (ganz(alt.g) or 0) > e.basis.g) then return nil end -- neuere Fassung, oder anderswo gelöscht
			w = wegPruefen(alt, e.basis.nx, e.basis.nz, e.basis.g)
			local zahl = 0
			for _, b in mit do
				if wegDazu(w, b) then zahl += 1 end
			end
			return if zahl > 0 then wegPacken(w) else nil
		end)
	end)
	e.schreibt = false
	e.schrieb += 1
	laufend -= 1
	if not ok then
		fehler(was)
		return false
	end
	for _, b in mit do
		local i = table.find(e.offen, b)
		if i then table.remove(e.offen, i) end
	end
	if w and karten[name] == e then
		e.basis, e.ab, e.geladen = w, os.clock(), true
		wegRechnen(e)
	end
	return true
end

local function allesSchreiben()
	stileSchreiben()
	for name, e in table.clone(karten) do karteSchreiben(name, e) end
end

-- Zähler je Mensch, wie viele seiner Matches in der laufenden Runde schon zählten: Er steht in seinem eigenen Spielstand (Feld „lz“), nie beim Gelernten.
-- In Studio nur im Arbeitsspeicher, denn dort ist es derselbe Spielstand wie im echten Spiel
local studioZaehler: { [Player]: any } = setmetatable({}, { __mode = "k" }) :: any
local function nochFrei(sp: Player, was: string, r: number, hoechstens: number): boolean
	local p = Spielstand.von(sp)
	if not p then return false end
	local lz: any
	if RunService:IsStudio() then
		lz = studioZaehler[sp] or { g = -1, z = {} }
		studioZaehler[sp] = lz
	else
		if type(p.lz) ~= "table" then p.lz = { g = -1, z = {} } end
		lz = p.lz
	end
	local g = ganz(lz.g) or -1
	if g > stand.g then return false end -- anderswo wurde gelöscht, und dieser Server weiß es noch nicht: Hier zählt er so lange nicht
	if g < stand.g or type(lz.z) ~= "table" then lz.g, lz.z = stand.g, {} end -- nach dem Löschen beginnt auch das von vorn
	local e = lz.z[was]
	local er = if type(e) == "table" then ganz(e.r) or 0 else 0
	if er > r then return false end -- ebenso: Dieser Server hinkt eine Runde hinterher
	local n = if er == r then ganz(e.n) or 0 else 0
	if n >= hoechstens then return false end
	lz.z[was] = { r = r, n = n + 1 }
	return true
end
-- Private Server zählen nicht: Dort sind Freunde unter sich und können ungestört Unfug vormachen
local function privat(): boolean
	return game.PrivateServerId ~= ""
end
local function altGenug(sp: Player): boolean
	return sp.AccountAge >= Z.KONTO_TAGE
end

-- Das Match ist zu Ende: Aus jedem Messblatt wird höchstens ein Beitrag. Muss vor dem Speichern der Spielstände laufen (Zähler)
local function einsammeln()
	if not K or stand.aus or K.modus == "zm" or zuNeu or not geladen or privat() then return end
	local match = { g = stand.g, l = {} }
	for _, k in K.liste do
		local m = k.lernen
		if not m or not k.spieler then continue end
		if altGenug(k.spieler) and not L.tauglich(k) then
			local gr = L.gruppe(K.koennen(k.spieler))
			local G = stand.gr[gr]
			local r = runde(G.r, G.rn, Z.MINDEST, Z.RUNDE_VOLL)
			if nochFrei(k.spieler, "g" .. gr, r, Z.JE_MENSCH) then table.insert(match.l, { gr = gr, r = r, w = (L.kennzahlen(k)) }) end
			for name, w in m.wege do
				if w.zeit < Z.KARTE_ZEIT then continue end
				local e = karteVon(name, w.nx, w.nz)
				local s: Weg = e.stand
				local b = if e.geladen and #e.offen < Z.HOECHSTENS_OFFEN then wegBeitrag(w, runde(s.r, s.rn, Z.KARTE_MINDEST, Z.KARTE_VOLL)) else nil
				if b and nochFrei(k.spieler, name, b.r, Z.KARTE_JE_MENSCH) then
					table.insert(e.offen, b)
					wegRechnen(e)
				end
			end
		end
		k.lernen = nil
	end
	if #match.l > 0 then
		table.insert(offen, match)
		if #offen > Z.HOECHSTENS_OFFEN then table.remove(offen, 1) end
		neuRechnen()
	end
end

-- Wartet, bis die Spielstände gespeichert sind
local function vorrang(hoechstens: number)
	local bis = os.clock() + hoechstens
	while Spielstand.unterwegs() > 0 and os.clock() < bis do task.wait(0.2) end
end

function L.matchEnde()
	local ok, f = pcall(einsammeln)
	if not ok then warn("[Blechduell] Lernen:", f) end
	for _, k in K.liste do k.lernen = nil end
	task.spawn(function()
		task.wait(Z.WARTEN)
		vorrang(20)
		allesSchreiben()
	end)
end

-- ===== 4. FÜR DIE BOTS =====
local function gueltig(gruppe: number): ({ any }, number)
	local n = 0
	for _, s in gelten[gruppe] do n += s.n end
	return gelten[gruppe], n
end
local function auslosen(l: { any }, gewicht: (any) -> number, z: () -> number): any
	local summe = 0
	for _, x in l do summe += gewicht(x) end
	local wurf = z() * summe
	for _, x in l do
		wurf -= gewicht(x)
		if wurf < 0 then return x end
	end
	return l[#l]
end

function L.stil(gruppe: number, zufall: (() -> number)?): any
	local z = zufall or math.random :: any
	gruppe = math.clamp(math.floor(gruppe), 1, GRUPPEN)
	local gelernt, n = gueltig(gruppe)
	local s: any = if z() < n / (n + Z.MISCHUNG) then auslosen(gelernt, function(x: any): number return x.n end, z) else nil
	local nr = 1
	if s then
		-- der ähnlichste Grundstil füllt auf, was selten zu messen war
		local bd = math.huge
		local w: { [string]: number } = {}
		for id, e in s.w do w[id] = e[1] end
		for i in L.GRUNDSTILE do
			local ab = abstand(w, function(id: string): number? return VON[id].grund[i] end)
			if ab < bd then nr, bd = i, ab end
		end
	else
		local wahl = {}
		for i in L.GRUNDSTILE do wahl[i] = i end
		nr = auslosen(wahl, function(i: number): number return L.GRUNDSTILE[i].anteil[gruppe] end, z)
	end
	local werte: { [string]: number } = {}
	for _, x in MERKMALE do
		local v, streu = x.grund[nr], x.skala * 0.35
		local e = s and s.w[x.id]
		if e then
			local f = e[3] / (e[3] + Z.MISCHUNG_MERKMAL)
			v += (e[1] - v) * f
			streu += (math.min(math.sqrt(e[2]), x.skala) - streu) * f
		end
		-- keine zwei Bots gleich: bis eine Streuung nach oben oder unten, meist wenig
		werte[x.id] = math.clamp(v + (z() + z() - 1) * streu, x.von, x.bis)
	end
	return { name = if s then "Gelernt " .. s.nr else L.GRUNDSTILE[nr].name, gelernt = s ~= nil, gruppe = gruppe, werte = werte }
end

-- Mittel der Gruppe, gemischt wie in L.stil
local function gruppenmittel(gruppe: number, id: string): number
	local x = VON[id]
	local grund, summe = 0, 0
	for i, g in L.GRUNDSTILE do
		grund += x.grund[i] * g.anteil[gruppe]
		summe += g.anteil[gruppe]
	end
	grund /= summe
	local l, n = gueltig(gruppe)
	local v, zahl = 0, 0
	for _, s in l do
		local e = s.w[id]
		if e then
			v += e[1] * s.n
			zahl += s.n
		end
	end
	return if zahl > 0 then grund + (v / zahl - grund) * n / (n + Z.MISCHUNG) else grund
end
function L.verhaeltnis(stil: any, id: string): number
	local mittel = gruppenmittel(stil.gruppe, id)
	return if mittel > 1e-6 then math.clamp(stil.werte[id] / mittel, 0.6, 1.6) else 1
end

-- Wege der laufenden Karte (nil = noch zu wenig gelernt)
local wegKarte: any, wegName = nil, nil :: string?
local function wege(): (Weg?, any)
	local a = Karten.aktuell
	if not a then return nil, nil end
	if wegKarte ~= a then wegKarte, wegName = a, kartenName() end
	local e = karten[wegName :: string]
	local w = e and e.stand
	return if w and w.n >= Z.KARTE_MINDEST and w.hoch > 0 and w.nx == math.ceil(a.w / Z.FELD) and w.nz == math.ceil(a.h / Z.FELD) then w else nil, a
end
local function feld(w: Weg, a: any, ort: Vector3): number?
	local ix, iz = math.floor((ort.X + a.w / 2) / Z.FELD), math.floor((ort.Z + a.h / 2) / Z.FELD)
	return if ix < 0 or iz < 0 or ix >= w.nx or iz >= w.nz then nil else iz * w.nx + ix + 1
end
local function feldWert(w: Weg, c: number): number
	return math.min(1, w.a[c] / w.hoch) * w.n / (w.n + Z.KARTE_MISCHUNG)
end
function L.wegAnteil(): number
	local w = wege()
	return if w then w.n / (w.n + Z.KARTE_MISCHUNG) * math.min(1, w.breit / (Z.KARTE_BREIT * w.nx * w.nz)) ^ 2 else 0
end
function L.wegWert(ort: Vector3): number
	local w, a = wege()
	local c = w and feld(w, a, ort)
	return if w and c then feldWert(w, c) else 0
end
function L.wegRichtung(ort: Vector3): Vector3?
	local w, a = wege()
	local c = w and feld(w, a, ort)
	if not w or not c or w.a[c] <= 0 then return nil end
	local r = Vector3.new(w.dx[c] / w.a[c], 0, w.dz[c] / w.a[c])
	return if r.Magnitude > 0.05 then r else nil
end
function L.wegZiel(ort: Vector3, weit: number, zufall: (() -> number)?): Vector3?
	local w, a = wege()
	if not w then return nil end
	local ix, iz, r = (ort.X + a.w / 2) / Z.FELD, (ort.Z + a.h / 2) / Z.FELD, weit / Z.FELD
	local wahl = {}
	for fz = math.max(0, math.floor(iz - r)), math.min(w.nz - 1, math.ceil(iz + r)) do
		for fx = math.max(0, math.floor(ix - r)), math.min(w.nx - 1, math.ceil(ix + r)) do
			local c = fz * w.nx + fx + 1
			local d = (fx + 0.5 - ix) ^ 2 + (fz + 0.5 - iz) ^ 2
			if w.a[c] > 0 and d <= r * r and d > 1 then table.insert(wahl, c) end
		end
	end
	if #wahl == 0 then return nil end
	local c = auslosen(wahl, function(x: number): number return feldWert(w, x) end, zufall or math.random :: any)
	return Vector3.new(((c - 1) % w.nx + 0.5) * Z.FELD - a.w / 2, ort.Y, (math.floor((c - 1) / w.nx) + 0.5) * Z.FELD - a.h / 2)
end

-- ===== 5. FÜR DEN BESITZER =====
function L.uebersicht(): any
	local stile = 0
	for i = 1, GRUPPEN do stile += #(gueltig(i)) end
	return { an = not stand.aus, matches = stand.m, stile = stile, speicher = not ohneSpeicher, privat = privat() }
end
local function sofort()
	task.spawn(function()
		for versuch = 1, 3 do
			if stileSchreiben() or ohneSpeicher or zuNeu then return end
			task.wait(3 * versuch) -- sonst mit dem nächsten Matchende oder spätestens nach 10 Minuten
		end
	end)
end
-- an = false: Es wird nichts mehr mitgeschrieben, auf keinem Server (die anderen erfahren es in höchstens 10 Minuten). Gelerntes gilt weiter
function L.schalten(an: boolean)
	wunsch.aus = not an
	if not an then
		offen = {}
		for _, e in karten do
			e.offen = {}
			wegRechnen(e)
		end
		for _, k in (if K then K.liste else {}) :: { any } do k.lernen = nil end
	end
	neuRechnen()
	sofort()
end
function L.loeschen()
	wunsch.loeschen = true
	offen = {}
	for _, k in (if K then K.liste else {}) :: { any } do k.lernen = nil end
	neuRechnen()
	karten = {}
	sofort()
	-- Die alten Wege gelten ab jetzt nicht mehr (andere Zählung); hier verschwinden sie auch aus dem Speicher
	task.spawn(function()
		local g = stand.g
		local namen = { (string.gsub(D.RAKETENKARTE.n, "[^%w]", "")) }
		for _, x in D.KARTEN do table.insert(namen, (string.gsub(x.n, "[^%w]", ""))) end
		task.wait(1)
		for _, n in namen do
			local ds = speicher()
			if not ds or stand.g ~= g then return end
			for _ = 1, 30 do
				if budget("SetIncrementAsync") then break end
				task.wait(2)
			end
			pcall(function()
				local e = karten["karte_" .. n]
				if not e or e.basis.n == 0 then ds:RemoveAsync("karte_" .. n) end -- schon wieder Neues gelernt: Das bleibt
			end)
			task.wait(0.5)
		end
	end)
end

-- ===== ABLAUF =====
-- Einmal je Servertakt (0,03 s), solange gekämpft wird
function L.takt()
	strahlen = 0
	local jetzt = os.clock()
	local dran = 0
	local gefecht = K.modus ~= "zm" -- gegen Zombies spielt man anders als gegen Menschen
	local messbar = gefecht and not stand.aus and not privat()
	for _, k in K.liste do
		if k.spieler then
			if not k.lernen and messbar and altGenug(k.spieler) then k.lernen = blatt(k) end
		end
		local m = k.lernen
		if m and k.lebt and k.wurzel and k.hum and jetzt >= m.naechst and dran < Z.JE_TAKT and (messbar or k.lernenImmer) then
			dran += 1
			m.naechst = if jetzt - m.naechst < Z.TAKT then m.naechst + Z.TAKT else jetzt + Z.TAKT
			if jetzt > m.t then blick(k, m, jetzt) end
		end
	end
	-- neue Karte: ihre Wege holen, danach höchstens alle 10 Minuten wieder (auch bei „Lernen aus“: Gelerntes gilt weiter)
	local a = Karten.aktuell
	if a and gefecht then
		local e = karteVon(if wegKarte == a then wegName :: string else kartenName() :: string, math.ceil(a.w / Z.FELD), math.ceil(a.h / Z.FELD))
		if jetzt - e.ab > Z.LADEN_SEK then
			e.ab = jetzt
			task.spawn(karteLaden, if wegKarte == a then wegName :: string else kartenName() :: string, e)
		end
	end
end

local laeuft = false
function L.start(kampf: any, spielstand: any)
	K, Spielstand = kampf, spielstand
	if laeuft then return end
	laeuft = true
	task.spawn(function()
		while true do
			stileLaden()
			while not geladen and not zuNeu do -- gleich nach dem Start sind die Anfragen manchmal knapp
				task.wait(Z.NOCHMAL_SEK)
				stileLaden()
			end
			task.wait(Z.LADEN_SEK)
			vorrang(20)
			allesSchreiben() -- was beim Matchende nicht klappte
		end
	end)
	game:BindToClose(function()
		-- Der Server schließt: Was offen ist, kommt noch in den Speicher, aber erst nach den Spielständen und mit nur einem Versuch. Das laufende Match zählt
		-- nicht mit: Seine Beiträge könnten sonst in keinem Spielstand mehr vermerkt werden (JE_MENSCH)
		local fertig = false
		local bis = os.clock() + 20
		local function ruhe() -- was noch unterwegs ist, muss erst ankommen
			while laufend > 0 and os.clock() < bis do task.wait(0.1) end
		end
		task.spawn(function()
			task.wait(0.5)
			vorrang(12)
			ruhe()
			allesSchreiben()
			ruhe()
			fertig = true
		end)
		while not fertig and os.clock() < bis do task.wait(0.1) end
	end)
end

return L
