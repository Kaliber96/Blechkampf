--!strict
-- Alle Einstellungen der Truhen an EINER Stelle: Farben, Dauer jeder Phase, Teilchenzahlen, Licht, Kamera und Töne.
-- Je Stufe ein Eintrag in T.STUFEN, vom Gewöhnlichen zum Mythischen. Zu jeder gehören zwei eigene Dateien mit derselben Nummer: ihre Form
-- (shared/Truhenform1 bis Truhenform5) und ihre besonderen Filmteile (client/Truhenszene1 bis Truhenszene5).
-- Kisten ohne Zeile in T.KISTEN zeigen den alten Film (Kiste.luau).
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
	gewinn: { hoch: number, drehungen: number, steigt: number, roboter: number, klein: number, ring: number, schrift: number? },
	gross: { ab: number, wackeln: number, blitz: number, wellen: number, abstand: number },
	toene: { [string]: { Klang } },
	eigen: { [string]: any }?, -- eigene Einstellungen für die besonderen Filmteile dieser Stufe (client/Truhenszene…); der gemeinsame Film liest sie nicht
}

-- Welche Kiste zeigt welche Stufe? (b Blechkiste, g Große Kiste, m Mega-Kiste, t Titan-Kiste, d Drachentruhe)
T.KISTEN = { b = "gewoehnlich", g = "selten", m = "episch", t = "legendaer", d = "mythisch" } :: { [string]: string }
T.REIHE = { "gewoehnlich", "selten", "episch", "legendaer", "mythisch" } -- Stufe 1 bis 5

T.TEMPO = 3 -- einmal tippen: So viel schneller läuft der Film weiter. Zweimal tippen: gleich zu den Karten
T.TIPP_AB = 0.3 -- in den ersten Sekunden des Films zählt kein Tipp: Das ist der zweite Tipp eines Doppeltipps auf „Öffnen“
T.ORT = V(0, 0, -4000) -- hier steht die Truhenkammer (weit weg von Karte, Lobby und Siegerhalle; nur auf dem eigenen Rechner)
T.SPERRE = 0.35 -- Server: Innerhalb dieser Sekunden öffnet oder kauft ein Spieler dieselbe Kiste nur einmal (Schutz vor Doppeltippen)

T.STUFEN = {
	-- ==================== Stufe 1: gewöhnlich (Blechkiste) ====================
	-- Altes Holz und Eisen in einem Bretterschuppen mit Laternen: Sie klappert, das Schloss plumpst, der Deckel knallt. Kurz und trocken
	gewoehnlich = {
		modell = "gewoehnlich",
		farben = {
			licht = rgb(255, 178, 88), -- alles, was leuchtet: Laternenlicht
			hell = rgb(255, 214, 140), -- helles Licht: Schlüsselloch und Inneres
			tief = rgb(170, 104, 48), -- dunkleres Licht
			wand = rgb(52, 38, 28), -- Schuppen: Bretterwände
			boden = rgb(70, 52, 38), -- Schuppen: Boden
			-- Stoffe der Truhe
			holz = rgb(140, 94, 54), -- vier Brauntöne für die Bretter
			holz2 = rgb(116, 76, 43),
			holz3 = rgb(158, 112, 66),
			holz4 = rgb(96, 63, 37),
			ritze = rgb(38, 25, 17), -- Ritzen, Astlöcher, Schatten
			kratzer = rgb(196, 152, 104), -- frisches Holz in den Kratzern
			stein = rgb(84, 78, 72),
			stahl = rgb(58, 61, 70), -- dunkles Eisen: Ecken und Rahmen
			stahl2 = rgb(96, 101, 112), -- helleres Eisen: Bänder
			silber = rgb(134, 128, 122),
			blank = rgb(164, 168, 178), -- Nieten, Bügel
			messing = rgb(176, 142, 74), -- Vorhängeschloss
			blech = rgb(146, 150, 154), -- Blechflicken
			rost = rgb(150, 86, 50), -- Rost auf dem Flicken
			seil = rgb(196, 164, 112), -- Griffe
			wolle = rgb(206, 168, 98), -- Holzwolle in der Kiste
			samt = rgb(158, 124, 80), -- Sackleinen im Deckel
			schatz = rgb(214, 150, 52), -- Münzhaufen
			schlossfunken = rgb(255, 206, 130), -- Funken, wenn das Schloss abspringt
		},
		gold = { rgb(255, 208, 48), rgb(255, 188, 24), rgb(255, 226, 96) }, -- drei Töne für die Münzen
		-- Sekunden je Phase. Ankunft + Spannung + Schloss = 1,2 Sekunden, dann geht der Deckel auf
		dauer = {
			ankunft = 0.35, -- die Truhe fällt herein und setzt auf
			spannung = 0.6, -- sie ruckt, wird still, ruckt stärker
			schloss = 0.25, -- der Bügel springt auf, das Schloss fällt ab
			oeffnen = 0.16, -- der Deckel schwingt los, bis das Licht herausbricht
			enthuellung = 0.55, -- Lichtstoß, Münzen, Funken; der Deckel federt nach
			belohnung = { 1.15, 1.15, 1.2, 1.3, 1.5, 1.6 }, -- der beste Fund, je nach Seltenheit (gewöhnlich … legendär, mythisch); ohne Teil gilt die erste Zahl
			abschluss = 0.8, -- der Fund fliegt ins Inventar, die Truhe fällt in ihre Bretter auseinander
		},
		-- Rucke während der Spannung: ab = Anteil der Phase (0 bis 1), stark = Ausschlag, sek = Dauer. Dazwischen ist es still
		rucke = { { ab = 0.06, stark = 0.55, sek = 0.22 }, { ab = 0.54, stark = 0.9, sek = 0.26 } },
		-- winkel = so weit geht der Deckel auf (Grad), tempo = wie schnell, federn = wie lange er nachschwingt (klein = lange, 1 = gar nicht)
		deckel = { winkel = 110, tempo = 10.5, federn = 0.44 },
		zeitstopp = 0.05, -- beim Lichtstoß steht alles für einen Augenblick still
		blitz = 0.3, -- so stark leuchtet dabei der Bildschirm auf (0 = gar nicht, 1 = ganz)
		-- Münzen: Zahl, Schwung nach oben und zur Seite (von, bis), Fallkraft, wie viel Schwung nach dem Aufprall bleibt
		muenzen = { zahl = { 3, 5, 6 }, hoch = { 11, 18 }, weit = { 1.6, 5.2 }, fall = 34, prall = 0.36 },
		-- Teilchen, die auf einmal herauskommen (0 = keine)
		teilchen = {
			staub = { 4, 7, 10 }, -- beim Aufsetzen
			ruckfunken = { 1, 2, 3 }, -- bei jedem Ruck aus der Fuge
			schlossfunken = { 4, 7, 10 }, -- das Schloss springt ab
			stoss = { 12, 20, 30 }, -- der große Lichtstoß
			glitzer = { 4, 8, 12 }, -- fällt danach langsam herab
			glanz = { 5, 8, 12 }, -- um den Fund
			splitter = { 3, 6, 9 }, -- Funken beim Auseinanderfallen
			ankunft = { 8, 12, 18 }, -- Funken auf dem Bildschirm, wenn der Fund im Inventar ankommt
			welle = { 1, 1, 1 }, -- Druckwelle am Boden
		},
		treiben = { 1, 3, 5 }, -- schwebende Lichtpunkte je Sekunde
		nebel = { 0, 0, 0 }, -- Bodennebel, Schwaden je Sekunde
		schweif = { 10, 14, 18 }, -- Funken hinter dem Fund, wenn er ins Inventar fliegt, je Sekunde
		strahlen = { 2, 3, 5 }, -- Lichtstrahlen aus der offenen Truhe
		-- Zerfall: Sie fällt in ihre eigenen Bretter auseinander, dazu kommen „zahl“ Späne (von „klein“ bis „gross“ Studs); „ab“ und „sek“ gelten nur, falls der eigene Zerfall ausfällt
		splitter = { zahl = { 6, 12, 20 }, ab = 0.9, klein = 0.14, gross = 0.42, sek = 0.55 },
		-- Ruhezustand in der Lobby: 0 = sie atmet nicht (von dieser Stufe stehen dort mehrere, das Atmen gehört den teuren). sek = einmal hell und dunkel, weit = nur, wenn man näher ist (Studs)
		ruhe = { sek = 3.2, stark = 0, weit = 90 },
		-- Helligkeit der Lampen: Grundlicht, Licht der Truhe, Licht beim Stoß, dazu vor dem Fund; schatten je Grafikstufe
		licht = { grund = 1.5, truhe = 0.9, stoss = 1.9, fund = 0.9, schatten = { false, false, true } },
		kamera = {
			ankunft = { von = V(4.2, 4.2, 12.2), nach = V(0, 1.7, 0), weite = 40 },
			nah = { von = V(1.9, 3.2, 9.8), nach = V(0, 1.75, 0.3), weite = 37 }, -- Spannung: rasch heran
			schloss = { von = V(1.0, 2.5, 8.2), nach = V(0, 1.7, 0.8), weite = 37 }, -- nah ans Vorhängeschloss
			stoss = { von = V(-1.3, 4.5, 12.6), nach = V(0, 2.8, 0), weite = 43 }, -- der Deckel knallt auf und wirft sie zurück
			fund = { von = V(-0.5, 4.5, 12.0), nach = V(0, 3.7, 0), weite = 42 },
			ende = { von = V(0.5, 4.5, 13.0), nach = V(0, 3.5, 0), weite = 44 },
		},
		wackeln = { ruck = 0.05, stoss = 0.24 }, -- so weit zittert die Kamera (Studs)
		-- Höhe des Fundes, Umdrehungen beim Steigen, Dauer des Steigens, Größe des Roboters (Skins und Auren), Größe beim Ankommen im Inventar (Anteil), Halbmesser des Lichtrings unter ihm
		-- schrift = so lange blendet der Name des Fundes ein (ohne Angabe 0,4 Sekunden): Der Film ist kurz, der Name soll trotzdem gut 0,6 Sekunden zu lesen sein
		gewinn = { hoch = 4.75, drehungen = 1, steigt = 0.55, roboter = 0.8, klein = 0.27, ring = 1.35, schrift = 0.2 },
		-- Extra-Feier für sehr seltene Funde: ab dieser Seltenheit (5 = legendär) wackelt es, leuchtet der Bildschirm, laufen Druckwellen
		gross = { ab = 5, wackeln = 0.34, blitz = 0.45, wellen = 3, abstand = 0.42 }, -- abstand = Sekunden von Welle zu Welle
		toene = {
			sturz = { { ton = "rk_lift", tempo = 2.1, laut = 0.2 } },
			aufsetzen = { { ton = "kisteWackeln", tempo = 0.62, laut = 0.7 }, { ton = "landung", tempo = 0.7, laut = 0.6 }, { ton = "rk_klack", tempo = 1.4, laut = 0.25, nach = 0.06 } },
			ruck = { { ton = "kisteWackeln", tempo = 1.15, laut = 0.65 } },
			klappern = { { ton = "rk_klack", tempo = 1.95, laut = 0.22 }, { ton = "landung", tempo = 1.5, laut = 0.35 } }, -- der Deckel klappt gegen das Schloss, der Blechflicken scheppert
			klick = { { ton = "leer", tempo = 0.7, laut = 0.6 } },
			buegel = { { ton = "magRein", tempo = 1.25, laut = 0.8 }, { ton = "patrone", tempo = 0.9, laut = 0.5, nach = 0.05 } }, -- der Bügel springt auf
			schlossfall = { { ton = "rk_klack", tempo = 1.25, laut = 0.5 }, { ton = "landung", tempo = 1.1, laut = 0.45 } }, -- das Schloss plumpst auf die Bretter und hüpft noch einmal
			knarren = { { ton = "rk_lift", tempo = 2.3, laut = 0.45 } },
			deckelknall = { { ton = "kisteWackeln", tempo = 0.5, laut = 0.9 }, { ton = "landung", tempo = 0.55, laut = 0.8 }, { ton = "rk_klack", tempo = 0.85, laut = 0.4, nach = 0.02 } }, -- der Deckel schlägt hinten an
			stoss = { { ton = "kiste", tempo = 1.25, laut = 0.55 } },
			muenze = { { ton = "coin", tempo = 1.1, laut = 0.3 } },
			fund = { { ton = "medaille", tempo = 0.8, laut = 0.4 } }, -- dazu kommt der Ton der Seltenheit (selten1 bis selten5)
			jubel = { { ton = "medaille", tempo = 1.25, laut = 0.5, nach = 0.18 }, { ton = "medaille", tempo = 1.5, laut = 0.45, nach = 0.34 } }, -- ab episch
			gross = { { ton = "rk_druck", tempo = 0.8, laut = 0.7 }, { ton = "selten4", tempo = 1.2, laut = 0.4, nach = 0.25 } },
			flug = { { ton = "rk_dampf", tempo = 1.7, laut = 0.28 } },
			zerfall = { { ton = "kisteWackeln", tempo = 0.8, laut = 0.5 }, { ton = "rk_schrott", tempo = 0.9, laut = 0.35, nach = 0.22 }, { ton = "landung", tempo = 0.8, laut = 0.5, nach = 0.3 } }, -- Bretter fallen auf Bretter
			inventar = { { ton = "coin", tempo = 1.3, laut = 0.5 } },
		},
		-- Nur für diese Truhe: So fallen die Bretter am Ende auseinander
		eigen = {
			weit = { 1.6, 4.6 }, hoch = 5, fall = 60, -- Schwung zur Seite (von, bis), Schwung nach oben, Fallkraft
			winzig = 0.18, -- Nieten und Nägel bis zu dieser Größe (Studs) verschwinden beim Zerfall sofort, das spart Rechenzeit
		},
	},

	-- ==================== Stufe 2: selten (Große Kiste) ====================
	-- Blauer Stahl und Silber in einem Tresorraum: Das Schloss dreht wie ein Tresor, rollt davon, und die Truhe zerlegt sich sauber in einem Wirbel
	selten = {
		modell = "selten",
		farben = {
			licht = rgb(70, 168, 255), -- alles, was leuchtet
			hell = rgb(186, 230, 255), -- helle Schliffflächen und Schlüsselloch
			tief = rgb(26, 92, 214), -- dunkle Schliffflächen
			wand = rgb(24, 36, 58), -- Tresorraum: Wände
			boden = rgb(32, 45, 68), -- Tresorraum: Boden
			-- Stoffe der Truhe
			holz = rgb(26, 74, 184), -- blauer Lack
			holz2 = rgb(38, 98, 218), -- hellerer blauer Lack
			stein = rgb(76, 90, 118), -- Sockel, Füße: dunkles Silber
			stahl = rgb(18, 34, 74), -- Felder: nachtblauer Stahl
			stahl2 = rgb(36, 66, 128), -- Rahmen oben
			silber = rgb(128, 144, 174), -- Rahmen, Pfosten, Bögen
			blank = rgb(186, 199, 220), -- poliertes Silber
			messing = rgb(96, 176, 255), -- blaue Nieten
			samt = rgb(24, 58, 134), -- Futter im Deckel
			schatz = rgb(232, 158, 30), -- Goldhaufen
			schlossfunken = rgb(190, 230, 255), -- Funken, wenn das Schloss abspringt
		},
		gold = { rgb(255, 208, 48), rgb(255, 188, 24), rgb(255, 226, 96) }, -- drei Töne für die Münzen
		-- Sekunden je Phase. Ankunft + Spannung + Schloss = 1,7 Sekunden, dann geht der Deckel auf
		dauer = {
			ankunft = 0.4, -- die Truhe fällt herein und setzt auf
			spannung = 1.0, -- das Handrad dreht hin und her, dazwischen ruckt sie
			schloss = 0.3, -- das Schloss schraubt sich heraus und rollt davon
			oeffnen = 0.2, -- der Deckel schwingt los, bis das Licht herausbricht
			enthuellung = 0.75, -- Lichtstoß, Münzen, Funken; der Deckel federt nach
			belohnung = { 1.35, 1.4, 1.45, 1.6, 1.8, 2.0 }, -- der beste Fund, je nach Seltenheit (gewöhnlich … legendär, mythisch); ohne Teil gilt die erste Zahl
			abschluss = 0.85, -- der Fund fliegt ins Inventar, die Truhe zerlegt sich in einem Wirbel
		},
		-- Rucke während der Spannung: ab = Anteil der Phase (0 bis 1), stark = Ausschlag, sek = Dauer. Dazwischen ist es still
		rucke = { { ab = 0.3, stark = 0.45, sek = 0.2 }, { ab = 0.58, stark = 0.6, sek = 0.24 } },
		-- winkel = so weit geht der Deckel auf (Grad), tempo = wie schnell, federn = wie lange er nachschwingt (klein = lange, 1 = gar nicht)
		deckel = { winkel = 106, tempo = 8, federn = 0.52 },
		zeitstopp = 0.08, -- beim Lichtstoß steht alles für einen Augenblick still
		blitz = 0.42, -- so stark leuchtet dabei der Bildschirm auf (0 = gar nicht, 1 = ganz)
		-- Münzen: Zahl, Schwung nach oben und zur Seite (von, bis), Fallkraft, wie viel Schwung nach dem Aufprall bleibt
		muenzen = { zahl = { 4, 7, 9 }, hoch = { 11, 18 }, weit = { 1.6, 5.2 }, fall = 34, prall = 0.36 },
		-- Teilchen, die auf einmal herauskommen (0 = keine)
		teilchen = {
			staub = { 6, 10, 16 }, -- beim Aufsetzen
			ruckfunken = { 4, 7, 10 }, -- bei jedem Ruck aus der Fuge
			schlossfunken = { 8, 14, 20 }, -- das Schloss springt ab
			stoss = { 18, 34, 50 }, -- der große Lichtstoß
			glitzer = { 7, 14, 22 }, -- fällt danach langsam herab
			glanz = { 8, 14, 22 }, -- um den Fund
			splitter = { 8, 14, 22 }, -- Funken im Wirbel
			ankunft = { 8, 12, 18 }, -- Funken auf dem Bildschirm, wenn der Fund im Inventar ankommt
			welle = { 1, 1, 1 }, -- Druckwelle am Boden
		},
		treiben = { 2, 5, 8 }, -- schwebende Lichtpunkte je Sekunde
		nebel = { 0, 2, 3 }, -- Bodennebel, Schwaden je Sekunde
		schweif = { 18, 26, 34 }, -- Funken hinter dem Fund, wenn er ins Inventar fliegt, je Sekunde
		strahlen = { 3, 6, 8 }, -- Lichtstrahlen aus der offenen Truhe
		-- Zerfall: Alles, dessen längste Seite über „ab“ liegt, wird zu Scherben in seiner Farbe (höchstens „zahl“, von „klein“ bis „gross“ Studs), Kleineres fliegt selbst im Wirbel mit
		splitter = { zahl = { 22, 44, 70 }, ab = 1.0, klein = 0.2, gross = 0.5, sek = 0.55 },
		-- Ruhezustand in der Lobby: 0 = sie atmet nicht (von dieser Stufe stehen dort mehrere, das Atmen gehört den teuren). sek = einmal hell und dunkel, weit = nur, wenn man näher ist (Studs)
		ruhe = { sek = 3.2, stark = 0, weit = 90 },
		-- Helligkeit der Lampen: Grundlicht, Licht der Truhe, Licht beim Stoß, dazu vor dem Fund; schatten je Grafikstufe
		licht = { grund = 1.35, truhe = 0.75, stoss = 2.4, fund = 0.9, schatten = { false, false, true } },
		kamera = {
			ankunft = { von = V(4.4, 4.5, 12.6), nach = V(0, 1.9, 0), weite = 40 },
			nah = { von = V(1.7, 3.3, 9.9), nach = V(0, 2.0, 0.3), weite = 38 }, -- Spannung: langsam heran, der Stein oben bleibt im Bild
			schloss = { von = V(0.8, 2.6, 8.1), nach = V(0, 2.0, 0.8), weite = 38 }, -- nah ans Tresorschloss
			stoss = { von = V(-1.4, 4.7, 13.0), nach = V(0, 3.0, 0), weite = 44 }, -- der Lichtstoß wirft sie zurück
			fund = { von = V(-0.5, 4.7, 12.2), nach = V(0, 3.9, 0), weite = 42 },
			ende = { von = V(0.6, 4.7, 13.2), nach = V(0, 3.7, 0), weite = 44 },
		},
		wackeln = { ruck = 0.03, stoss = 0.24 }, -- so weit zittert die Kamera (Studs)
		-- Höhe des Fundes, Umdrehungen beim Steigen, Dauer des Steigens, Größe des Roboters (Skins und Auren), Größe beim Ankommen im Inventar (Anteil), Halbmesser des Lichtrings unter ihm
		-- schrift = so lange blendet der Name des Fundes ein (ohne Angabe 0,4 Sekunden)
		gewinn = { hoch = 4.9, drehungen = 2, steigt = 0.7, roboter = 0.8, klein = 0.27, ring = 1.35, schrift = 0.2 },
		-- Extra-Feier für sehr seltene Funde: ab dieser Seltenheit (5 = legendär) wackelt es, leuchtet der Bildschirm, laufen Druckwellen
		gross = { ab = 5, wackeln = 0.34, blitz = 0.45, wellen = 3, abstand = 0.42 }, -- abstand = Sekunden von Welle zu Welle
		toene = {
			sturz = { { ton = "rk_lift", tempo = 1.7, laut = 0.25 } },
			aufsetzen = { { ton = "rk_klack", tempo = 0.55, laut = 0.65 }, { ton = "landung", tempo = 0.6, laut = 0.7 } },
			drehen = { { ton = "rk_turm", tempo = 1.7, laut = 0.2 }, { ton = "durchladen", tempo = 0.8, laut = 0.35 } }, -- das Handrad dreht
			raste = { { ton = "magRein", tempo = 1.05, laut = 0.75 }, { ton = "leer", tempo = 0.6, laut = 0.4 } }, -- und rastet ein
			ruck = { { ton = "kisteWackeln", tempo = 0.95, laut = 0.4 } },
			klick = { { ton = "pumpe", tempo = 0.8, laut = 0.8 }, { ton = "rk_luke", tempo = 2.2, laut = 0.3 }, { ton = "rk_klack", tempo = 1.1, laut = 0.5, nach = 0.12 } }, -- die Riegel fahren zurück
			schlossfall = { { ton = "rk_klack", tempo = 1.45, laut = 0.45 } }, -- das Schloss landet auf der Kante, später auf dem Rücken
			rollen = { { ton = "rutschen", tempo = 1.5, laut = 0.3 } }, -- es rollt davon
			knarren = { { ton = "rk_dampf", tempo = 1.05, laut = 0.4 }, { ton = "rk_lift", tempo = 1.2, laut = 0.4 } }, -- Druckluft, der schwere Deckel fährt auf
			stoss = { { ton = "rk_druck", tempo = 1.3, laut = 0.5 }, { ton = "kiste", tempo = 1.1, laut = 0.65, nach = 0.03 } },
			muenze = { { ton = "coin", tempo = 1.15, laut = 0.3 } },
			fund = { { ton = "medaille", tempo = 0.9, laut = 0.5 } }, -- dazu kommt der Ton der Seltenheit (selten1 bis selten5)
			jubel = { { ton = "medaille", tempo = 1.25, laut = 0.5, nach = 0.18 }, { ton = "medaille", tempo = 1.5, laut = 0.45, nach = 0.34 } }, -- ab episch
			gross = { { ton = "rk_druck", tempo = 0.8, laut = 0.7 }, { ton = "selten4", tempo = 1.2, laut = 0.4, nach = 0.25 } },
			flug = { { ton = "rk_dampf", tempo = 1.7, laut = 0.28 } },
			wirbel = { { ton = "rk_flug", tempo = 1.9, laut = 0.25 } }, -- der Wirbel trägt die Truhe davon
			zerfall = { { ton = "rk_schrott", tempo = 1.7, laut = 0.2 } },
			inventar = { { ton = "coin", tempo = 1.3, laut = 0.5 } },
		},
		eigen = {
			-- Handrad: drei Drehungen in der Spannung (ab und bis als Anteil der Phase, grad = Richtung und Weite), „schluss“ Grad beim Herausschrauben
			drehungen = { { ab = 0.04, bis = 0.3, grad = 150 }, { ab = 0.38, bis = 0.58, grad = -80 }, { ab = 0.68, bis = 0.98, grad = 260 } },
			schluss = 90,
			winzig = 0.18, -- Nieten und Nägel bis zu dieser Größe (Studs) verschwinden beim Zerfall sofort, das spart Rechenzeit
			wirbel = { drehung = 3.4, hoch = 2.6 }, -- Zerfall: so weit trägt der Wirbel jedes Stück herum (Bogenmaß) und nach oben (Studs)
		},
	},

	-- ==================== Stufe 3: episch (Mega-Kiste – fertig, nicht ändern) ====================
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

	-- ==================== Stufe 4: legendär (Titan-Kiste) ====================
	legendaer = {
		modell = "legendaer",
		farben = {
			licht = rgb(255, 178, 40), -- Fugen, Funken, Kerne der Säulen
			hell = rgb(255, 236, 170), -- helle Funken
			tief = rgb(188, 104, 14), -- dunkle Seite des Leuchtenden
			rubin = rgb(255, 58, 40), -- Rubine: Schloss, Kamm, Säulen
			rubin2 = rgb(176, 14, 26), -- ihre dunkle Seite
			wand = rgb(34, 25, 20), -- Kammer: Wände
			boden = rgb(30, 25, 27), -- Kammer: Boden
			-- Stoffe der Truhe
			holz = rgb(30, 25, 34), -- schwarzer Lack
			holz2 = rgb(50, 41, 52), -- hellere Flächen im Lack
			stahl2 = rgb(138, 80, 18), -- dunkles Gold
			silber = rgb(216, 146, 34), -- Gold
			blank = rgb(250, 204, 96), -- helles Gold
			samt = rgb(132, 16, 28), -- Futter im Deckel
			schatz = rgb(232, 158, 30), -- Goldhaufen
			schlossfunken = rgb(255, 226, 150), -- Funken, wenn das Schloss abspringt
		},
		gold = { rgb(255, 208, 48), rgb(255, 188, 24), rgb(255, 226, 96) }, -- drei Töne für die Münzen
		-- Sekunden je Phase. Ankunft + Spannung + Schloss = 3,0 Sekunden, dann geht der Deckel auf
		dauer = {
			ankunft = 0.5, -- die Truhe fällt herein und setzt schwer auf
			spannung = 2.0, -- bei jedem der drei Rucke fahren die Säulen ein Stück aus und der Strahlenkamm geht weiter auf
			schloss = 0.5, -- das Sonnenschloss dreht sich und springt ab
			oeffnen = 0.25, -- der Deckel schwingt los, bis das Licht herausbricht
			enthuellung = 1.25, -- Lichtstoß und Lichtsturm: Funken wirbeln um die Truhe nach oben, Münzen regnen
			belohnung = { 1.7, 1.8, 2.0, 2.6, 3.3, 3.7 }, -- der beste Fund, je nach Seltenheit (gewöhnlich … legendär, mythisch); ohne Teil gilt die erste Zahl
			abschluss = 1.15, -- der Fund fliegt ins Inventar, die Truhe steigt als Goldwirbel auf
		},
		-- Rucke während der Spannung: ab = Anteil der Phase (0 bis 1), stark = Ausschlag, sek = Dauer. Dazwischen ist es still
		rucke = { { ab = 0.06, stark = 0.45, sek = 0.3 }, { ab = 0.38, stark = 0.75, sek = 0.34 }, { ab = 0.7, stark = 1.15, sek = 0.42 } },
		-- winkel = so weit geht der Deckel auf (Grad), tempo = wie schnell, federn = wie lange er nachschwingt (klein = lange, 1 = gar nicht)
		deckel = { winkel = 106, tempo = 6.8, federn = 0.46 },
		zeitstopp = 0.1, -- beim Lichtstoß steht alles für einen Augenblick still
		blitz = 0.6, -- so stark leuchtet dabei der Bildschirm auf (0 = gar nicht, 1 = ganz)
		-- Münzen: Zahl, Schwung nach oben und zur Seite (von, bis), Fallkraft, wie viel Schwung nach dem Aufprall bleibt
		muenzen = { zahl = { 7, 13, 16 }, hoch = { 11, 20 }, weit = { 1.8, 5.6 }, fall = 33, prall = 0.36 },
		-- Teilchen, die auf einmal herauskommen (0 = keine)
		teilchen = {
			staub = { 8, 12, 18 }, -- beim Aufsetzen
			ruckfunken = { 5, 8, 12 }, -- bei jedem Ruck aus der Fuge
			schlossfunken = { 10, 16, 22 }, -- das Schloss springt ab
			stoss = { 28, 50, 74 }, -- der große Lichtstoß
			glitzer = { 12, 22, 34 }, -- fällt danach langsam herab
			glanz = { 8, 14, 22 }, -- um den Fund
			splitter = { 12, 24, 36 }, -- die Truhe löst sich auf
			ankunft = { 8, 12, 18 }, -- Funken auf dem Bildschirm, wenn der Fund im Inventar ankommt
			welle = { 1, 1, 1 }, -- Druckwelle am Boden
			-- eigene Teilchen dieser Truhe
			saeulen = { 2, 4, 6 }, -- Funken aus dem Spalt jeder Säule, wenn sie ausfährt
			aura = { 6, 12, 20 }, -- goldene Funken steigen rund um die Truhe auf, je Sekunde
			sturm = { 16, 34, 52 }, -- Lichtsturm nach dem Lichtstoß, je Sekunde und Arm (zwei Arme)
			flamme = { 0, 5, 7 }, -- Feuerschalen neben dem Podest, Flammen je Sekunde und Schale
		},
		treiben = { 3, 6, 9 }, -- schwebende Lichtpunkte je Sekunde
		nebel = { 0, 2, 4 }, -- Bodennebel, Schwaden je Sekunde
		schweif = { 18, 26, 34 }, -- Funken hinter dem Fund, wenn er ins Inventar fliegt, je Sekunde
		strahlen = { 5, 8, 10 }, -- Lichtstrahlen aus der offenen Truhe (dazu kommen zwei Lichtbögen von den Säulen zum Kamm)
		-- Zerfall: Alles, dessen längste Seite über „ab“ liegt, wird zu Münzen und Rubinen (höchstens „zahl“, von „klein“ bis „gross“ Studs), Kleineres wirbelt selbst davon
		splitter = { zahl = { 20, 40, 58 }, ab = 0.9, klein = 0.18, gross = 0.42, sek = 0.75 },
		-- Ruhezustand in Lobby und Menü: Rubine, Fugen und Funken atmen. sek = einmal hell und dunkel, stark = wie sehr, weit = nur, wenn man näher ist (Studs)
		ruhe = { sek = 2.8, stark = 0.45, weit = 100 },
		-- Helligkeit der Lampen: Grundlicht, Licht der Truhe, Licht beim Stoß, dazu vor dem Fund; schatten je Grafikstufe
		licht = { grund = 1.35, truhe = 0.95, stoss = 2.6, fund = 0.9, schatten = { false, false, true } },
		kamera = {
			ankunft = { von = V(5.0, 5.0, 13.2), nach = V(0, 2.4, 0), weite = 40 },
			nah = { von = V(2.4, 3.9, 12.2), nach = V(0, 2.75, 0.3), weite = 39 }, -- Spannung: langsam heran, der Strahlenkamm bleibt im Bild
			schloss = { von = V(0.9, 3.0, 9.4), nach = V(0, 2.75, 0.8), weite = 40 }, -- nah ans Schloss
			stoss = { von = V(-1.5, 4.9, 13.1), nach = V(0, 3.6, 0), weite = 45 }, -- der Lichtstoß wirft sie zurück
			fund = { von = V(-0.6, 5.0, 12.2), nach = V(0, 4.3, 0), weite = 43 },
			ende = { von = V(0.8, 5.0, 14.0), nach = V(0, 4.0, 0), weite = 45 },
		},
		wackeln = { ruck = 0.06, stoss = 0.3 }, -- so weit zittert die Kamera (Studs)
		-- Höhe des Fundes, Umdrehungen beim Steigen, Dauer des Steigens, Größe des Roboters (Skins und Auren), Größe beim Ankommen im Inventar (Anteil), Halbmesser des Lichtrings unter ihm
		gewinn = { hoch = 5.5, drehungen = 2, steigt = 1.2, roboter = 0.8, klein = 0.27, ring = 1.45 },
		-- Extra-Feier für sehr seltene Funde: ab dieser Seltenheit (5 = legendär) wackelt es, leuchtet der Bildschirm, laufen Druckwellen
		gross = { ab = 5, wackeln = 0.38, blitz = 0.5, wellen = 3, abstand = 0.42 }, -- abstand = Sekunden von Welle zu Welle
		-- Nur bei dieser Truhe (client/Truhenszene4.luau)
		eigen = {
			saeulenHoch = 0.72, -- so weit fahren die Säulen aus (Studs)
			kammTief = 0.55, -- so weit steckt der Strahlenkamm am Anfang im Deckel
			kreisen = 0.55, -- so schnell kreisen die schwebenden Funken (Umdrehungen je 6 Sekunden)
			sturmSek = 1.25, sturmHoch = 7.5, sturmWeit = 3.0, -- Lichtsturm: Dauer, Höhe, Halbmesser
			sonneHoch = 5.0, sonneTief = -2.9, sonneGross = 2.6, -- Sonnenaufgang hinter dem offenen Deckel: Höhe ihrer Mitte, Ort nach hinten, wievielmal größer die Strahlen werden
			boegen = 0.85, -- Helligkeit der Lichtbögen von den Säulen zum Kamm
		},
		toene = {
			sturz = { { ton = "rk_lift", tempo = 1.6, laut = 0.3 } },
			aufsetzen = { { ton = "rk_klack", tempo = 0.5, laut = 0.7 }, { ton = "rk_druck", tempo = 1.5, laut = 0.35 }, { ton = "kisteWackeln", tempo = 0.6, laut = 0.5 } },
			ruck = { { ton = "kisteWackeln", tempo = 0.8, laut = 0.5 } },
			saeule = { { ton = "rk_lift", tempo = 1.7, laut = 0.4 }, { ton = "rk_dampf", tempo = 1.4, laut = 0.25, nach = 0.04 }, { ton = "rk_klack", tempo = 1.0, laut = 0.45, nach = 0.3 } }, -- fährt aus und rastet ein
			bogen = { { ton = "schild", tempo = 1.35, laut = 0.4 }, { ton = "medaille", tempo = 0.7, laut = 0.25, nach = 0.1 } }, -- Lichtbögen von den Säulen zum Kamm
			klick = { { ton = "magRein", tempo = 0.7, laut = 0.7 }, { ton = "durchladen", tempo = 1.0, laut = 0.6, nach = 0.13 }, { ton = "rk_klack", tempo = 1.3, laut = 0.5, nach = 0.22 } },
			schlossfall = { { ton = "rk_klack", tempo = 1.45, laut = 0.45 }, { ton = "medaille", tempo = 1.9, laut = 0.15 } }, -- Gold klingt nach
			knarren = { { ton = "rk_lift", tempo = 1.2, laut = 0.55 }, { ton = "rk_dampf", tempo = 1.0, laut = 0.35 } },
			stoss = { { ton = "rk_druck", tempo = 0.95, laut = 0.75 }, { ton = "kiste", tempo = 0.9, laut = 0.7, nach = 0.03 }, { ton = "selten4", tempo = 0.8, laut = 0.4, nach = 0.12 } },
			sturm = { { ton = "rk_steigen", tempo = 1.7, laut = 0.3 }, { ton = "medaille", tempo = 1.7, laut = 0.2, nach = 0.35 }, { ton = "medaille", tempo = 2.0, laut = 0.18, nach = 0.6 } },
			muenze = { { ton = "coin", tempo = 1.0, laut = 0.3 } },
			fund = { { ton = "medaille", tempo = 0.8, laut = 0.55 } }, -- dazu kommt der Ton der Seltenheit (selten1 bis selten5)
			jubel = { { ton = "medaille", tempo = 1.2, laut = 0.5, nach = 0.18 }, { ton = "medaille", tempo = 1.5, laut = 0.45, nach = 0.34 }, { ton = "level", tempo = 1.1, laut = 0.35, nach = 0.5 } }, -- ab episch
			gross = { { ton = "rk_druck", tempo = 0.75, laut = 0.7 }, { ton = "selten4", tempo = 1.2, laut = 0.4, nach = 0.25 } },
			flug = { { ton = "rk_dampf", tempo = 1.7, laut = 0.28 } },
			zerfall = { { ton = "rk_steigen", tempo = 2.0, laut = 0.25 }, { ton = "coin", tempo = 0.8, laut = 0.35, nach = 0.15 }, { ton = "coin", tempo = 1.2, laut = 0.3, nach = 0.35 } },
			inventar = { { ton = "coin", tempo = 1.3, laut = 0.5 } },
		},
	},

	-- ==================== Stufe 5: mythisch (Drachentruhe) ====================
	mythisch = {
		modell = "mythisch",
		farben = {
			licht = rgb(255, 66, 22), -- Glut in Maul, Fugen und Krallenspuren
			hell = rgb(255, 184, 84), -- heiße Mitte der Glut
			tief = rgb(158, 16, 14), -- dunkle Seite des Leuchtenden
			auge = rgb(255, 190, 40), -- Augen
			wand = rgb(36, 17, 20), -- Kammer: Fels
			boden = rgb(42, 22, 24), -- Kammer: Boden
			-- Stoffe des Drachen
			holz = rgb(60, 15, 25), -- dunkle Schuppenhaut
			holz2 = rgb(98, 23, 31), -- hellere Haut: Schnauze, Wangen
			schuppe = rgb(190, 30, 30), -- Schuppen, Brauen, Stacheln
			schuppe2 = rgb(134, 20, 28),
			bauch = rgb(168, 92, 66), -- Bauchplatten unter dem Kinn
			horn = rgb(238, 220, 192), -- Zähne, Krallen, Hörner
			horn2 = rgb(176, 142, 112), -- dunkle Ringe der Hörner
			fleisch = rgb(26, 10, 16), -- Gaumen: fast schwarz, denn das rote Licht hellt ihn auf. Davor stehen die hellen Zähne und oft ein roter Roboter
			zunge = rgb(214, 60, 74),
			stein = rgb(52, 38, 42),
			stahl = rgb(40, 32, 38), -- Eisen des Siegels
			stahl2 = rgb(74, 58, 62),
			silber = rgb(178, 28, 32), -- Splitter beim Zerfall
			blank = rgb(238, 220, 192),
			messing = rgb(255, 150, 60),
			schatz = rgb(232, 158, 30), -- Goldhaufen
			schlossfunken = rgb(255, 160, 60), -- Funken, wenn das Siegel abspringt
		},
		gold = { rgb(255, 208, 48), rgb(255, 188, 24), rgb(255, 226, 96) }, -- drei Töne für die Münzen
		-- Sekunden je Phase. Ankunft + Spannung + Schloss = 4,0 Sekunden, dann reißt er das Maul auf
		dauer = {
			ankunft = 0.5, -- der schlafende Drache landet auf seinen Pranken
			spannung = 2.9, -- er schläft und atmet, zuckt, macht ein Auge auf, dann das zweite, und knurrt
			schloss = 0.6, -- das Siegel glüht, dreht sich und springt ab
			oeffnen = 0.3, -- das Maul reißt auf, bis das Feuer herausbricht
			enthuellung = 1.4, -- Feuer, Lichtstoß, Münzen
			belohnung = { 1.8, 1.9, 2.1, 2.7, 3.4, 4.0 }, -- der beste Fund, je nach Seltenheit (gewöhnlich … legendär, mythisch); ohne Teil gilt die erste Zahl
			abschluss = 1.6, -- der Fund fliegt davon, der Drache schnappt nach ihm und zerfällt zu Glut
		},
		-- Rucke während der Spannung: ab = Anteil der Phase (0 bis 1), stark = Ausschlag, sek = Dauer. Dazwischen ist es still
		rucke = { { ab = 0.07, stark = 0.12, sek = 0.5 }, { ab = 0.36, stark = 0.5, sek = 0.34 }, { ab = 0.83, stark = 1.3, sek = 0.5 } }, -- Schnarchen, Zucken, Knurren
		-- winkel = so weit reißt er das Maul auf (Grad), tempo = wie schnell, federn = wie lange er nachschwingt (klein = lange, 1 = gar nicht)
		deckel = { winkel = 86, tempo = 8.2, federn = 0.5 },
		zeitstopp = 0.12, -- beim Lichtstoß steht alles für einen Augenblick still
		blitz = 0.6, -- so stark leuchtet dabei der Bildschirm auf (0 = gar nicht, 1 = ganz)
		-- Münzen: Zahl, Schwung nach oben und zur Seite (von, bis), Fallkraft, wie viel Schwung nach dem Aufprall bleibt
		muenzen = { zahl = { 5, 12, 16 }, hoch = { 11, 20 }, weit = { 1.8, 5.8 }, fall = 33, prall = 0.36 },
		-- Teilchen, die auf einmal herauskommen (0 = keine)
		teilchen = {
			staub = { 8, 12, 18 }, -- beim Aufsetzen
			ruckfunken = { 3, 5, 8 }, -- bei jedem Ruck aus dem Maul
			schlossfunken = { 10, 18, 24 }, -- das Siegel springt ab
			stoss = { 22, 40, 60 }, -- der große Lichtstoß
			glitzer = { 10, 18, 28 }, -- fällt danach langsam herab
			glanz = { 8, 14, 22 }, -- um den Fund
			splitter = { 10, 20, 30 }, -- der Drache zerfällt
			ankunft = { 8, 12, 18 }, -- Funken auf dem Bildschirm, wenn der Fund im Inventar ankommt
			welle = { 1, 1, 1 }, -- Druckwelle am Boden
			-- eigene Teilchen dieser Truhe
			atem = { 1, 2, 3 }, -- Rauch aus jeder Nüster bei jedem Atemzug; beim Knurren dreimal so viel
			feuer = { 12, 24, 34 }, -- Feuerstoß aus dem Maul, auf einmal
			flammen = { 8, 20, 30 }, -- danach brennt es weiter, je Sekunde
			glutregen = { 4, 8, 12 }, -- Glut steigt aus den Spalten im Boden, je Sekunde
			asche = { 12, 24, 40 }, -- Glut, zu der er am Ende zerfällt
		},
		treiben = { 2, 4, 6 }, -- schwebende Lichtpunkte je Sekunde
		nebel = { 1, 4, 7 }, -- roter Bodennebel, Schwaden je Sekunde
		schweif = { 18, 26, 34 }, -- Funken hinter dem Fund, wenn er ins Inventar fliegt, je Sekunde
		strahlen = { 5, 8, 12 }, -- Lichtstrahlen aus dem offenen Maul
		-- Zerfall: Alles, dessen längste Seite über „ab“ liegt, zerspringt in glühende Brocken (höchstens „zahl“, von „klein“ bis „gross“ Studs), Kleineres verglüht selbst
		splitter = { zahl = { 24, 48, 76 }, ab = 0.9, klein = 0.14, gross = 0.46, sek = 0.7 },
		-- Ruhezustand in Lobby und Menü: Augen, Maul und Krallenspuren glimmen. sek = einmal hell und dunkel, stark = wie sehr, weit = nur, wenn man näher ist (Studs)
		ruhe = { sek = 3.8, stark = 0.5, weit = 110 },
		-- Helligkeit der Lampen: Grundlicht, Licht der Truhe, Licht beim Stoß, dazu vor dem Fund; schatten je Grafikstufe
		licht = { grund = 1.4, truhe = 1.05, stoss = 2.7, fund = 0.9, schatten = { false, false, true } },
		kamera = {
			ankunft = { von = V(5.4, 4.6, 14.2), nach = V(0, 2.3, 0), weite = 41 },
			nah = { von = V(2.8, 3.3, 12.4), nach = V(0, 2.5, 0.4), weite = 40 }, -- Spannung: langsam heran, die Hörner bleiben im Bild
			schloss = { von = V(1.0, 2.5, 10.0), nach = V(0, 2.55, 1.0), weite = 42 }, -- Auge in Auge
			stoss = { von = V(-1.6, 4.6, 13.2), nach = V(0, 3.3, 0), weite = 45 }, -- das Feuer wirft sie zurück
			fund = { von = V(-0.6, 4.8, 12.1), nach = V(0, 4.0, 0), weite = 43 },
			ende = { von = V(1.0, 4.6, 14.4), nach = V(0, 3.7, 0), weite = 45 },
		},
		wackeln = { ruck = 0.06, stoss = 0.34 }, -- so weit zittert die Kamera (Studs)
		-- Höhe des Fundes, Umdrehungen beim Steigen, Dauer des Steigens, Größe des Roboters (Skins und Auren), Größe beim Ankommen im Inventar (Anteil), Halbmesser des Lichtrings unter ihm
		gewinn = { hoch = 5.2, drehungen = 2, steigt = 1.25, roboter = 0.8, klein = 0.27, ring = 1.5 },
		-- Extra-Feier für sehr seltene Funde: ab dieser Seltenheit (5 = legendär) wackelt es, leuchtet der Bildschirm, laufen Druckwellen
		gross = { ab = 5, wackeln = 0.42, blitz = 0.5, wellen = 4, abstand = 0.42 }, -- abstand = Sekunden von Welle zu Welle
		-- Nur bei dieser Truhe (client/Truhenszene5.luau und shared/Truhenform5.luau)
		eigen = {
			bahnHoch = 2.1, bahnKipp = 0.5, -- Bahn der kreisenden Platten: Höhe ihrer Mitte, Neigung (vorn tief, hinten hoch)
			kreisen = 0.5, -- so schnell kreisen sie
			atemzug = 1.45, -- ein Atemzug des schlafenden Drachen in Sekunden
			auge1 = 0.56, auge2 = 0.76, -- wann das erste und das zweite Auge aufgeht (Anteil der Spannung)
			augeNah = { von = V(3.1, 3.5, 8.0), nach = V(0.85, 2.75, 1.2), weite = 34 }, -- die Kamera blickt dem ersten Auge entgegen
			hornWeit = 0.75, hornHoch = 1.0, -- reißt er das Maul auf, richten sich die Hörner daneben auf: so weit nach außen und nach oben (Studs)
			augeWeit = 0.36, augeHoch = 0.95, -- so weit rücken dabei die Augen nach außen und nach oben: Sie spähen über den Rand des Mauls
			zahnKlapp = 1.0, -- so weit klappen dabei die oberen Zähne nach unten (0 = gar nicht, 1,5 = senkrecht)
			feuerSek = 0.9, -- so lange brennt es nach dem Feuerstoß weiter
			schnapp = 0.27, -- wann er nach dem Fund schnappt (Anteil des Abschlusses)
			glut = 0.5, -- wann er zu Glut zerfällt (Anteil des Abschlusses)
		},
		toene = {
			sturz = { { ton = "rk_lift", tempo = 1.4, laut = 0.3 } },
			aufsetzen = { { ton = "rk_druck", tempo = 1.2, laut = 0.6 }, { ton = "rk_klack", tempo = 0.45, laut = 0.5 } },
			atem = { { ton = "rk_dampf", tempo = 0.55, laut = 0.22 } }, -- er schläft
			ruck = { { ton = "kisteWackeln", tempo = 0.6, laut = 0.4 } },
			auge = { { ton = "rk_luke", tempo = 1.9, laut = 0.2 }, { ton = "schild", tempo = 0.55, laut = 0.4 } }, -- ein Auge geht auf
			knurren = { { ton = "zombie_laut", tempo = 0.42, laut = 0.9 }, { ton = "rk_fern", tempo = 0.8, laut = 0.4 } },
			klick = { { ton = "rk_brand", tempo = 1.3, laut = 0.35 }, { ton = "durchladen", tempo = 0.7, laut = 0.6, nach = 0.14 }, { ton = "rk_klack", tempo = 1.1, laut = 0.55, nach = 0.27 } },
			schlossfall = { { ton = "rk_klack", tempo = 1.2, laut = 0.45 } }, -- das Siegel schlägt auf und hüpft noch einmal
			knarren = { { ton = "zombie_laut", tempo = 0.55, laut = 1.0 }, { ton = "rk_presse", tempo = 1.2, laut = 0.4 } }, -- er reißt das Maul auf
			stoss = { { ton = "rk_feuer", tempo = 0.8, laut = 0.8 }, { ton = "rk_zuendung", tempo = 1.0, laut = 0.7 }, { ton = "kiste", tempo = 0.8, laut = 0.5, nach = 0.05 } },
			muenze = { { ton = "coin", tempo = 0.95, laut = 0.3 } },
			fund = { { ton = "medaille", tempo = 0.7, laut = 0.55 } }, -- dazu kommt der Ton der Seltenheit (selten1 bis selten5)
			jubel = { { ton = "medaille", tempo = 1.1, laut = 0.5, nach = 0.18 }, { ton = "medaille", tempo = 1.4, laut = 0.45, nach = 0.34 }, { ton = "level", tempo = 0.9, laut = 0.35, nach = 0.52 } }, -- ab episch
			gross = { { ton = "rk_titan", tempo = 1.2, laut = 0.45 }, { ton = "selten4", tempo = 1.0, laut = 0.45, nach = 0.25 } },
			flug = { { ton = "rk_dampf", tempo = 1.6, laut = 0.28 } },
			schnapp = { { ton = "rk_presse", tempo = 1.8, laut = 0.5 }, { ton = "rk_klack", tempo = 0.55, laut = 0.7, nach = 0.1 } }, -- das Maul schlägt zu
			zerfall = { { ton = "zombie_laut", tempo = 0.7, laut = 0.3 } }, -- er faucht dem Fund hinterher
			asche = { { ton = "rk_brand", tempo = 1.1, laut = 0.45 }, { ton = "rk_schrott", tempo = 0.8, laut = 0.25, nach = 0.1 } }, -- er zerfällt zu Glut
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
