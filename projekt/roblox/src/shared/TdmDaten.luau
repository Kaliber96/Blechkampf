--!strict
-- Zahlen und reine Rechnungen für die Zusätze im Team-Deathmatch (server/Tdmmehr.luau und client/Tdmmehrbild.luau). 1 Zahl = 1 Stud oder 1 Sekunde.
local T = {}

-- ---------- Serienlohn: Abschüsse ohne eigenen Tod ----------
-- ab: so viele in Folge · frueh: so viele, wenn das Team weit zurückliegt (Aufholhilfe)
export type Lohn = { id: string, kurz: string, ab: number, frueh: number, d: string }
T.LOHN = {
	{ id = "drohne", kurz = "DROHNE", ab = 3, frueh = 2, d = "Zeigt deinem Team 12 Sekunden lang Gegner in der Nähe" },
	{ id = "schild", kurz = "SCHILD", ab = 5, frueh = 4, d = "Eine Kuppel hält Schüsse von außen ab" },
	{ id = "orbital", kurz = "ORBITAL", ab = 7, frueh = 6, d = "Schlägt dort ein, wohin du schaust" },
	{ id = "waechter", kurz = "WÄCHTER", ab = 10, frueh = 9, d = "Eine Kampfdrohne begleitet dich 15 Sekunden" },
} :: { Lohn }

T.DROHNE = { SEK = 12, WEIT = 45, HP = 60, HOCH = 9.5, KREIS = 6, HALB = 1.3 }
T.WAECHTER = { SEK = 15, HP = 60, WEIT = 40, DMG = 6, TAKT = 0.4, HALB = 1.1 }
T.FLIEGER_MAX = 2 -- Drohnen und Wächter je Team zugleich
T.SCHILD = { SEK = 10, R = 6, HP = 250, START_WEG = 12 } -- START_WEG: so weit weg von den Startplätzen
T.ORBITAL = { WARN = 2.5, R = 9, MITTE = 90, RAND = 40, WEIT = 120, PAUSE = 20, INNEN = 0.5, DACH = 24 } -- INNEN: erst so weit im gemalten Kreis trifft er · DACH: Was höher hängt (die Leuchtbilder über der Mitte), hält ihn nicht auf

-- ---------- Marken ----------
T.MARKE = { SEK = 12, HEIL = 15, HEIL_EIGEN = 10, AKKU = 10, MAX = 12, NAH = 3.4, SCHWUNG = 8, TEMPO = 1.2 }

-- ---------- Sendezone ----------
T.ZONE = { AB = 90, TAKT = 75, DAUER = 40, R = 8, TICK = 5, MAX = 8, VORHER = 10, STILL = 20,
	BUCHSTABE = { "A", "B", "C", "D", "E" },
	STREIFEN = { 0.14, 0.32, 0.5, 0.68, 0.86 }, HOCH = 9, BREIT = 1.4 }

-- ---------- Verstärker ----------
T.VERST = {
	{ id = "tempo", n = "Tempo", sek = 10, d = "25 % schneller" },
	{ id = "panzer", n = "Panzer", sek = 20, d = "Fängt 50 Schaden ab" },
	{ id = "reparatur", n = "Reparatur", sek = 0, d = "Volle Lebenspunkte" },
	{ id = "spaeher", n = "Späher", sek = 8, d = "Zeigt dir Gegner in der Nähe" },
} :: { { id: string, n: string, sek: number, d: string } }
T.VPLATZ = { PAUSE = 25, NAH = 3.2, TEMPO = 1.25, PANZER = 50, WEIT = 40, STREIFEN = { 0.23, 0.5, 0.77 } }

-- ---------- Kopfgeld, Aufholhilfe, Schluss ----------
T.GESUCHT = { AB = 120, TAKT = 60, SEK = 30, MINDEST = 4, ZEIGEN = 5, ZEIGE_SEK = 1.2, PUNKTE = 2 }
T.HILFE = { AB = 12, BIS = 7, WIEDER = 2 }
T.SCHLUSS = { SEK = 60, PUNKTE = 5, GOLD = 60 }

-- Ab wie vielen Punkten beginnt die Schlussphase? Bei 50 sind es 45; in kurzen privaten Runden entsprechend weniger davor.
function T.schlussAb(ziel: number): number
	return math.max(1, ziel - math.max(1, math.min(T.SCHLUSS.PUNKTE, math.floor(ziel * 0.1 + 0.5))))
end
-- Wie viele Abschüsse noch bis zum nächsten Lohn? Mit seiner Nummer; nil: alle verdient
function T.bisLohn(serie: number, frueh: boolean): (number?, number?)
	for i, l in T.LOHN do
		local ab = if frueh then l.frueh else l.ab
		if serie < ab then return ab - serie, i end
	end
	return nil, nil
end

-- Schaden des Orbitalschlags in diesem Abstand zur Mitte
function T.orbital(d: number): number
	local r = T.ORBITAL.R - T.ORBITAL.INNEN
	if d > r then return 0 end
	return T.ORBITAL.MITTE + (T.ORBITAL.RAND - T.ORBITAL.MITTE) * (d / r)
end

-- Schneidet die Strecke von a nach b die Kuppel (Halbkugel über „mitte“) von außen nach innen oder quer hindurch? Dann kommt der Schuss nicht durch.
-- Wer selbst darin steht, schießt frei hinaus. Zweiter Wert: wo der Schuss auftrifft.
function T.kuppel(mitte: Vector3, r: number, a: Vector3, b: Vector3): (boolean, Vector3?)
	local va = a - mitte
	if va.Magnitude <= r then return false, nil end
	local weg = b - a
	local lang = weg.Magnitude
	if lang < 0.01 then return false, nil end
	local e = weg / lang
	local h = -(va.X * e.X + va.Y * e.Y + va.Z * e.Z)
	if h <= 0 then return false, nil end
	local q = va.X * va.X + va.Y * va.Y + va.Z * va.Z - h * h
	if q >= r * r then return false, nil end
	local t = h - math.sqrt(r * r - q)
	if t > lang then return false, nil end
	local wo = a + e * t
	if wo.Y < mitte.Y - 1 then return false, nil end
	return true, wo
end

-- ---------- Spieler des Matches ----------
export type Leistung = { k: number?, t: number?, vorlagen: number?, zone: number?, marken: number?, gesucht: number?, schutz: number? }
function T.wert(l: Leistung): number
	return (l.k or 0) * 10 + (l.vorlagen or 0) * 4 + math.floor(l.zone or 0) + (l.marken or 0) * 3 + (l.gesucht or 0) * 8 + math.floor((l.schutz or 0) / 25)
end
T.TITEL = {
	{ id = "marken", n = "Markenjäger", ab = 3 },
	{ id = "zone", n = "Zonenwächter", ab = 10 },
	{ id = "schutz", n = "Schutzwall", ab = 50 },
} :: { { id: string, n: string, ab: number } }
-- Der Beste und bis zu drei Titel für andere. l: { { id=, name=, … Leistung … } }. Bei Gleichstand zählt weniger Tode, dann die kleinere Nummer.
function T.bester(l: { any }): (any, { { titel: string, wer: any, zahl: number } })
	local best: any, bw = nil, -1
	for _, x in l do
		local w = T.wert(x)
		if w > bw or (w == bw and best and ((x.t or 0) < (best.t or 0) or ((x.t or 0) == (best.t or 0) and x.id < best.id))) then best, bw = x, w end
	end
	if not best or bw <= 0 then return nil, {} end
	local titel = {}
	local vergeben: { [any]: boolean } = { [best] = true }
	for _, t in T.TITEL do
		local wer: any, zahl = nil, 0
		for _, x in l do
			local z = math.floor(x[t.id] or 0)
			if not vergeben[x] and z >= t.ab and (z > zahl or (z == zahl and wer and x.id < wer.id)) then wer, zahl = x, z end
		end
		if wer then
			vergeben[wer] = true
			table.insert(titel, { titel = t.n, wer = wer, zahl = zahl })
		end
	end
	return best, titel
end

return T
