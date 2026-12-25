--!strict
-- Alle Einstellungen der Truhen an EINER Stelle: Farben, Dauer jeder Phase, Teilchenzahlen, Licht, Kamera und Töne.
-- Eine neue Stufe braucht nur einen Eintrag in T.STUFEN (am besten „episch“ kopieren), ihre Form in Truhenbau.luau und eine Zeile in T.KISTEN.
-- Kisten ohne Zeile in T.KISTEN zeigen weiter den alten Film (Kiste.luau).
-- Hier steht nur, wie es aussieht. Was in einer Kiste ist, würfelt allein der Server (Spielstand.luau).
local T = {}
local rgb, V = Color3.fromRGB, Vector3.new

-- Listen mit drei Zahlen gelten für die Grafikstufen { Niedrig, Mittel, Hoch }
export type Drei = { number }
-- ton = Name aus client/Ton.luau, tempo = Tonhöhe (1 = normal, kleiner = tiefer), laut = Lautstärke, nach = so viele Sekunden später
export type Klang = { ton: string, tempo: number, laut: number, nach: number? }
-- von = Ort der Kamera, nach = Punkt, den sie ansieht (die Truhe steht auf 0, 0, 0; vorn ist +z), weite = Bildwinkel in Grad
export type Blick = { von: Vector3, nach: Vector3, weite: number }
export type Stufe = {
	modell: string,
	farben: { [string]: Color3 },
	gold: { Color3 },
	dauer: { ankunft: number, spannung: number, schloss: number, oeffnen: number, enthuellung: number, abschluss: number, belohnung: { number } },
	rucke: { { ab: number, stark: number, sek: number } },
	deckel: { winkel: number, tempo: number, federn: number },
	zeitstopp: number,
	blitz: number,
	muenzen: { zahl: Drei, hoch: { number }, weit: { number }, fall: number, prall: number },
	teilchen: { [string]: Drei },
	treiben: Drei,
	nebel: Drei,
	schweif: Drei,
	strahlen: Drei,
	splitter: { zahl: Drei, ab: number, klein: number, gross: number, sek: number },
	ruhe: { sek: number, stark: number, weit: number },
	licht: { grund: number, truhe: number, stoss: number, fund: number, schatten: { boolean } },
	kamera: { [string]: Blick },
	wackeln: { ruck: number, stoss: number },
	gewinn: { hoch: number, drehungen: number, steigt: number, roboter: number, klein: number, ring: number },
	gross: { ab: number, wackeln: number, blitz: number, wellen: number, abstand: number },
	toene: { [string]: { Klang } },
}

-- Welche Kiste zeigt welche Stufe? (b Blechkiste, g Große Kiste, m Mega-Kiste, t Titan-Kiste)
T.KISTEN = { m = "episch" } :: { [string]: string }

T.TEMPO = 3 -- einmal tippen: So viel schneller läuft der Film weiter. Zweimal tippen: gleich zu den Karten
T.TIPP_AB = 0.3 -- in den ersten Sekunden des Films zählt kein Tipp: Das ist der zweite Tipp eines Doppeltipps auf „Öffnen“
T.ORT = V(0, 0, -4000) -- hier steht die Truhenkammer (weit weg von Karte, Lobby und Siegerhalle; nur auf dem eigenen Rechner)
T.SPERRE = 0.35 -- Server: Innerhalb dieser Sekunden öffnet oder kauft ein Spieler dieselbe Kiste nur einmal (Schutz vor Doppeltippen)

T.STUFEN = {
	episch = {
		modell = "episch",
		farben = {
			licht = rgb(178, 84, 255), -- Kristalle, Fugen, Gravuren
			hell = rgb(230, 178, 255), -- helle Kanten und Schlüsselloch
			tief = rgb(112, 34, 206), -- dunkle Seiten der Kristalle
			wand = rgb(30, 22, 52), -- Kammer: Wände
			boden = rgb(38, 32, 58), -- Kammer: Boden
			-- Stoffe der Truhe
			holz = rgb(72, 40, 84),
			holz2 = rgb(88, 50, 102), -- helleres Holz oben auf dem Deckel
			stein = rgb(66, 58, 88), -- Sockel
			stahl = rgb(40, 32, 64), -- dunkle Schilde
			stahl2 = rgb(74, 60, 114), -- Rahmen
			silber = rgb(136, 120, 178), -- Beschläge
			blank = rgb(206, 196, 234), -- helle Beschläge, Riegel, Schloss
			messing = rgb(255, 206, 110), -- Nägel
			samt = rgb(86, 24, 112), -- Futter im Deckel
			schatz = rgb(232, 158, 30), -- Goldhaufen
			schlossfunken = rgb(255, 226, 150), -- Funken, wenn das Schloss abspringt
		},
		gold = { rgb(255, 208, 48), rgb(255, 188, 24), rgb(255, 226, 96) }, -- drei Töne für die Münzen
		-- Sekunden je Phase. Ankunft + Spannung + Schloss = 2,2 Sekunden, dann geht der Deckel auf
		dauer = {
			ankunft = 0.45, -- die Truhe fällt herein und setzt auf
			spannung = 1.4, -- sie ruckt, wird still, ruckt stärker
			schloss = 0.35, -- das Schloss dreht sich und springt ab
			oeffnen = 0.22, -- der Deckel schwingt los, bis das Licht herausbricht
			enthuellung = 1.0, -- Lichtstoß, Münzen, Funken; der Deckel federt nach
			belohnung = { 1.6, 1.7, 1.9, 2.4, 3.0, 3.4 }, -- der beste Fund, je nach Seltenheit (gewöhnlich … legendär, mythisch); ohne Teil gilt die erste Zahl
			abschluss = 0.95, -- der Fund fliegt ins Inventar, die Truhe zerfällt
		},
		-- Rucke während der Spannung: ab = Anteil der Phase (0 bis 1), stark = Ausschlag, sek = Dauer. Dazwischen ist es still
		rucke = { { ab = 0.02, stark = 0.5, sek = 0.26 }, { ab = 0.36, stark = 0.8, sek = 0.3 }, { ab = 0.68, stark = 1.25, sek = 0.38 } },
		-- winkel = so weit geht der Deckel auf (Grad), tempo = wie schnell, federn = wie lange er nachschwingt (klein = lange, 1 = gar nicht)
		deckel = { winkel = 108, tempo = 7.4, federn = 0.48 },
		zeitstopp = 0.08, -- beim Lichtstoß steht alles für einen Augenblick still
		blitz = 0.55, -- so stark leuchtet dabei der Bildschirm auf (0 = gar nicht, 1 = ganz)
		-- Münzen: Zahl, Schwung nach oben und zur Seite (von, bis), Fallkraft, wie viel Schwung nach dem Aufprall bleibt
		muenzen = { zahl = { 6, 10, 12 }, hoch = { 11, 18 }, weit = { 1.6, 5.2 }, fall = 34, prall = 0.36 },
		-- Teilchen, die auf einmal herauskommen (0 = keine)
		teilchen = {
			staub = { 6, 10, 16 }, -- beim Aufsetzen
			ruckfunken = { 4, 7, 10 }, -- bei jedem Ruck aus der Fuge
			schlossfunken = { 8, 14, 20 }, -- das Schloss springt ab
			stoss = { 26, 48, 72 }, -- der große Lichtstoß
			glitzer = { 10, 20, 32 }, -- fällt danach langsam herab
			glanz = { 8, 14, 22 }, -- um den Fund
			splitter = { 14, 26, 40 }, -- die Truhe löst sich auf
			ankunft = { 8, 12, 18 }, -- Funken auf dem Bildschirm, wenn der Fund im Inventar ankommt
			welle = { 1, 1, 1 }, -- Druckwelle am Boden
		},
		treiben = { 3, 7, 12 }, -- schwebende Lichtpunkte je Sekunde
		nebel = { 0, 3, 6 }, -- Bodennebel, Schwaden je Sekunde
		schweif = { 18, 26, 34 }, -- Funken hinter dem Fund, wenn er ins Inventar fliegt, je Sekunde
		strahlen = { 5, 8, 12 }, -- Lichtstrahlen aus der offenen Truhe
		-- Zerfall: Alles, dessen längste Seite über „ab“ liegt, zerspringt in feste Splitter (höchstens „zahl“, von „klein“ bis „gross“ Studs), Kleineres schwebt selbst davon
		splitter = { zahl = { 24, 48, 76 }, ab = 0.9, klein = 0.16, gross = 0.52, sek = 0.55 },
		-- Ruhezustand in Lobby und Menü: Kristalle und Fugen atmen. sek = einmal hell und dunkel, stark = wie sehr, weit = nur, wenn man näher ist (Studs)
		ruhe = { sek = 3.2, stark = 0.42, weit = 90 },
		-- Helligkeit der Lampen: Grundlicht, Licht der Truhe, Licht beim Stoß, dazu vor dem Fund; schatten je Grafikstufe
		licht = { grund = 1.4, truhe = 0.95, stoss = 2.4, fund = 0.9, schatten = { false, false, true } },
		kamera = {
			ankunft = { von = V(4.4, 4.6, 12.6), nach = V(0, 1.9, 0), weite = 40 },
			nah = { von = V(1.8, 3.5, 10.4), nach = V(0, 2.4, 0.3), weite = 38 }, -- Spannung: langsam heran, die Kristallkrone bleibt im Bild
			schloss = { von = V(0.7, 2.8, 8.1), nach = V(0, 2.4, 0.8), weite = 38 }, -- nah ans Schloss, die Krone bleibt gerade noch im Bild
			stoss = { von = V(-1.4, 4.7, 13.2), nach = V(0, 3.0, 0), weite = 44 }, -- der Lichtstoß wirft sie zurück
			fund = { von = V(-0.5, 4.8, 12.2), nach = V(0, 4.0, 0), weite = 42 },
			ende = { von = V(0.6, 4.7, 13.2), nach = V(0, 3.8, 0), weite = 44 },
		},
		wackeln = { ruck = 0.05, stoss = 0.24 }, -- so weit zittert die Kamera (Studs)
		-- Höhe des Fundes, Umdrehungen beim Steigen, Dauer des Steigens, Größe des Roboters (Skins und Auren), Größe beim Ankommen im Inventar (Anteil), Halbmesser des Lichtrings unter ihm
		gewinn = { hoch = 5.0, drehungen = 2, steigt = 1.15, roboter = 0.8, klein = 0.27, ring = 1.35 },
		-- Extra-Feier für sehr seltene Funde: ab dieser Seltenheit (5 = legendär) wackelt es, leuchtet der Bildschirm, laufen Druckwellen
		gross = { ab = 5, wackeln = 0.34, blitz = 0.45, wellen = 3, abstand = 0.42 }, -- abstand = Sekunden von Welle zu Welle
		toene = {
			sturz = { { ton = "rk_lift", tempo = 1.9, laut = 0.25 } },
			aufsetzen = { { ton = "rk_klack", tempo = 0.62, laut = 0.6 }, { ton = "kisteWackeln", tempo = 0.7, laut = 0.5 } },
			ruck = { { ton = "kisteWackeln", tempo = 0.9, laut = 0.6 }, { ton = "rk_klack", tempo = 1.25, laut = 0.22, nach = 0.05 } },
			klick = { { ton = "magRein", tempo = 0.8, laut = 0.7 }, { ton = "durchladen", tempo = 1.15, laut = 0.6, nach = 0.12 }, { ton = "rk_klack", tempo = 1.5, laut = 0.5, nach = 0.2 } },
			schlossfall = { { ton = "rk_klack", tempo = 1.7, laut = 0.4 } }, -- das Schloss schlägt auf und hüpft noch einmal
			knarren = { { ton = "rk_lift", tempo = 1.35, laut = 0.5 }, { ton = "rk_dampf", tempo = 1.2, laut = 0.3 } },
			stoss = { { ton = "rk_druck", tempo = 1.15, laut = 0.6 }, { ton = "kiste", tempo = 1.0, laut = 0.7, nach = 0.03 } },
			muenze = { { ton = "coin", tempo = 1.1, laut = 0.3 } },
			fund = { { ton = "medaille", tempo = 0.9, laut = 0.5 } }, -- dazu kommt der Ton der Seltenheit (selten1 bis selten5)
			jubel = { { ton = "medaille", tempo = 1.25, laut = 0.5, nach = 0.18 }, { ton = "medaille", tempo = 1.5, laut = 0.45, nach = 0.34 } }, -- ab episch
			gross = { { ton = "rk_druck", tempo = 0.8, laut = 0.7 }, { ton = "selten4", tempo = 1.2, laut = 0.4, nach = 0.25 } },
			flug = { { ton = "rk_dampf", tempo = 1.7, laut = 0.28 } },
			zerfall = { { ton = "rk_schrott", tempo = 1.35, laut = 0.3 } },
			inventar = { { ton = "coin", tempo = 1.3, laut = 0.5 } },
		},
	},
} :: { [string]: Stufe }

-- Name der Stufe für eine Kiste; nil = alte Kiste mit altem Film
function T.name(kiste: any): string? return if type(kiste) == "string" then T.KISTEN[kiste] else nil end
function T.stufe(kiste: any): Stufe?
	local n = T.name(kiste)
	return if n then T.STUFEN[n] else nil
end

return T
