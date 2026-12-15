# Änderungsprotokoll

## 0.54.0-beta – Mehr Wucht, neue Musik, Zombie-Boss

**Anlass:** Kaliber96: Blechduell soll sich wie ein fertiges, hochwertiges Spiel anfühlen (mehr Wucht, mehr Abwechslung, schönere Karten und Musik), dazu ein Bosskampf alle 10 Zombie-Wellen und eine Killcam. Plan nach der Bestandsaufnahme, Reihenfolge „mach wie du denkst“: erst Fehler, dann Trefferwucht, Musik, Boss. Die Killcam kommt im nächsten Update.

- **Fehler behoben (kleinstes Handy, 568×320, Raketenkrieg):** Die Uhr lag über der Anzeige „Deine Basis“ – liegt sie im Weg, wird die Anzeige schmaler und zeigt nur die Zahlen. Tipps und Meldungen liefen quer über Karte, Fadenkreuz und Knöpfe – mit Touch-Knöpfen stehen sie jetzt im freien Streifen zwischen Karte und Knöpfen, unter dem Fadenkreuz, bei Bedarf in zwei Zeilen (Deutsch und Englisch, geprüft auf 568×320, 740×360 und 915×412).
- **Fehler behoben:** Namensschilder über den Robotern schienen durch die Ergebnistafel am Matchende. Zombie-Figuren blieben nach jedem Zombie-Match im Speicher (nach 7 Matches 350 → 490 Formen); jetzt bleibt außerhalb des Zombie-Modus nur die Grundausstattung (gemessen über 7 Matches: 175–265 Formen, gleichbleibend).
- **Mehr Wucht bei Treffern:** eigener heller Blech-Klang bei Kopftreffern (auch online), dumpfer Schlag und kurzes Wackeln beim eigenen Abschuss, dazu im Spiel ohne Netz ein kurzer Halt (0,08 s, Zeitlupe auf 20 %; nicht bei Zombies, nicht online).
- **Neue Kampfmusik** (weiter vom Spiel selbst erzeugt, keine Datei): Jedes Stück hat jetzt Anfang, Teil A, Teil B mit anderer Akkordfolge und Melodie, eine Pause mit Trommelwirbel und einen Refrain (28 Takte, dann wieder ab Teil A) statt einer 4-Takt-Schleife. In der letzten Minute, ab einer Serie von 3 Abschüssen, im Raketenkrieg-Endspurt oder wenn die eigene Basis unter 35 % ist, bei Zombies ab Runde 8 und beim Boss wird sie 5 % schneller und dichter. Zombies und Raketenkrieg haben eigene Stücke. Neues Spiel = Stück beginnt von vorn.
- **Zombie-Boss „Schrottkoloss“** in Runde 10, 20, 30 … (allein und online): Riesenroboter (2,6-fach groß, rote Augen, Schlote, Stachelkrone), Lebensbalken oben in der Mitte, Ansage beim Erscheinen. Angriffe: Stampfer (1 s Ansage mit roten Ringen, Druckwelle 3 m – wer springt, bleibt verschont), Sturmangriff aus der Ferne, ruft bei 2/3 und 1/3 Leben je 4 Krabbler, unter 30 % wütend (schneller, kürzere Pausen). Leben: 10-mal ein Zombie dieser Runde (Runde 10 allein rund 5.800), mit jedem weiteren Spieler +50 %. Belohnung: 1.000 Punkte für jeden Lebenden, Munitionskiste und ein weiterer Abwurf. In der Boss-Runde kommen knapp halb so viele andere Zombies.
- **Neuer Test** `tests/boss.js` (auch in `npm test`): Boss-Runde, Leben, Stampfer am Boden und in der Luft, Angriff von selbst, Helfer, Wut, Belohnung, Rundenende, Weg vom Fenster bis zum Spieler ohne Hilfe, Englisch, Handy, online beim Gast (Boss, Ansage, Wut, Lebensstand, Punkte).
- **Geprüft:** GEPRUEFT_FOLGT
- **Nicht geprüft:** wie Musik und neue Klänge auf echten Geräten klingen (der Testbrowser rechnet Ton, hört ihn aber nicht – eine 75-Sekunden-Hörprobe wurde nur auf Lautstärke und Abschnitte gemessen); wie sich der Boss-Kampf mit echter Hand anfühlt (Dauer, Schwierigkeit); echte Handys.

## Roblox-Fassung R-0.8 – Ton und Sprache (nur Ordner `roblox/`, das Browser-Spiel bleibt 0.53.0-beta)

- **Geräusche aus dem Browser-Spiel:** 35 Tondateien in `roblox/toene/Blechduell-Toene.zip` (rund 0,6 MB), aus dem Spiel selbst herausgerechnet
  (`tools/toene-export.js`): ein eigener Schuss für jede Waffenart (Blaster, Pistole, MP, Schrotflinte, Sturmgewehr, M4, Desert Eagle, Scharfschützengewehr,
  LMG, Raketenwerfer), Treffer, Kopftreffer, Abschuss, eigene Zerstörung, Schaden, Explosion, Raketeneinschlag, Nachladen, Sieg, Niederlage, Start, Kiste, Level und mehr.
  Roblox lässt Töne nur über ein Konto zu: Sie müssen einmal hochgeladen und in den Ordner `ReplicatedStorage/Toene` gelegt werden (Anleitung im README).
  Bis dahin spielt das Spiel Ersatztöne – jetzt für jedes der 35 Geräusche einen eigenen in passender Tonhöhe.
- **Neu zu hören:** eigener Schaden, Abschuss, eigene Zerstörung, Start des Matches, Sieg oder Niederlage, Sprung und Landung, „fertig geladen“,
  Alarm bei einer Rakete auf die eigene Basis, großer Einschlag, Level-Aufstieg, Kiste, zerstörter Zombie. Schüsse der anderen klingen nach ihrer Waffe.
- **Englisch zusätzlich zu Deutsch:** Knopf „Deutsch / English“ im Menü, die Wahl wird gespeichert; beim ersten Besuch nach der Roblox-Einstellung des Spielers.
  780 Übersetzungen (608 aus dem Browser-Spiel, 180 eigene, 8 davon ersetzen einen Eintrag des Spiels). Übersetzt wird an einer Stelle beim Anzeigen – Menü, Anzeige im Match, Meldungen, Schilder in der Welt.
  Zahlen bekommen auf Englisch Kommas (1,500). Das Wort des Daily-Codes wird nie übersetzt.
- **Behoben:** „GEWöHNLICH“, „UNGEWöHNLICH“ und „LEGENDäR“ auf den Fähigkeiten-Karten (kleiner Umlaut in Großschrift); „Match vorbei – Unentschieden gewinnt“ heißt jetzt „Match vorbei – Unentschieden“.
- **Geprüft:** 24 neue Prüfungen im Ablauf-Test (je Lauf rund 1.400 verschiedene englische Texte ohne deutschen Rest), `tools/pruefen.sh` vergleicht die Ton-Zip mit dem Spiel.
  **Nicht geprüft:** alles in echtem Roblox – wie die Töne dort klingen, der Upload, ob lange englische Texte in ihre Knöpfe passen.
- **Fehlt noch:** Musik, Schritte, Raumklang; weitere Sprachen.

## Roblox-Fassung R-0.7 – Aussehen (nur Ordner `roblox/`, das Browser-Spiel bleibt 0.53.0-beta)

**Anlass:** Kaliber96, Schritt 5 seiner Liste: „Aussehen: Roboter, Waffen und Karten detailreicher bauen, Hüte, Effekte, Licht je Kartenwelt. Schreib mir eine Schritt-für-Schritt-Anleitung, wie ich die Blender-Modelle in Roblox Studio einfüge, und bereite den Code so vor, dass er sie benutzt, sobald sie da sind.“

- **Blender-Modelle zum Einfügen:** `roblox/modelle/Blechduell-Modelle.zip` (1,24 MB) enthält die 11 Waffen, 9 Roboterteile und alle 27 Hüte des Browser-Spiels als `.obj`-Dateien, schon in Roblox-Maßen. Liegt ein Modell in `ReplicatedStorage → Modelle`, benutzt das Spiel es von selbst (Größe, Lage, Farben stellt es ein); fehlt es oder ist es kaputt, bleiben die Klötze und im Fenster „Ausgabe“ steht eine Zeile mit `[Blechduell]`. Anleitung in `roblox/README.md`.
- **Hüte:** alle 27, im Reiter „Skins“ für Coins (Preise und Seltenheit aus dem Browser-Spiel). Ohne Blender-Modell baut das Spiel jeden Hut aus Grundformen (330 zusammen). Bots tragen manchmal einen.
- **Roboter und Waffen** haben mehr Einzelteile; **Karten** haben Bodenfugen, Mauerkrone, Eckpfeiler mit Licht und Kistendeckel (nichts davon ist ein Hindernis).
- **Licht je Kartenwelt:** jede der 12 Welten hat eigene Tageszeit, Farbstich, Leuchten, Sonnenstrahlen und etwas, das durch die Luft treibt (Schnee, Funken, Blüten, Staub).
- **Effekte:** Mündungsblitz mit Licht, Splitter am Einschlag, Leuchtring und Lichtblitz bei einer Zerstörung.
- **Prüfungen:** 27 neue zum Aussehen (Hüte, nachgestellte Blender-Modelle, Rückfall auf Klötze, Licht je Karte). `tools/pruefen.sh` zeigt jetzt jede rote Prüfung und endet mit Fehler (bisher meldete das Skript „in Ordnung“, auch wenn der Ablauf-Test rot war). Drei Raketenkrieg-Prüfungen, die in etwa jedem neunten Lauf zufällig rot wurden (auch schon in R-0.6), messen jetzt, was sie messen sollen: Startplatz statt Abstand zur Basis, neuer Versuch, wenn ein Bot in der Schusslinie steht, Uhr darf beim Aufrunden einen Augenblick 12:01 zeigen. Danach 12 von 12 Läufen grün.
- **Nicht geprüft:** In Roblox selbst lief nichts davon. Ob Roblox Studio die `.obj`-Dateien so einliest, wie die Anleitung es beschreibt (Namen der Teile, Ausrichtung), und wie Licht, Effekte und Hüte wirklich aussehen, kann nur Kaliber96 in Roblox Studio sehen.

## Roblox-Fassung R-0.6 – Fortschritt (nur Ordner `roblox/`, das Browser-Spiel bleibt 0.53.0-beta)

**Anlass:** Kaliber96, Schritt 4 seiner Liste: „Fortschritt: Tages- und Wochenaufgaben, Kisten, Shop, Blech-Pass, Prestige. Keine Käufe mit echtem Geld (Robux) einbauen, ohne mich vorher zu fragen.“

- **Belohnung am Matchende wie im Browser-Spiel:** Ein Match zählt ab 60 Sekunden mit Beteiligung. XP für Zeit, Abschüsse, Kopfschüsse, Schaden, Rundensiege, Zombie-Runden, Raketenkrieg-Ziele, Serie und Sieg; mit mindestens zwei Menschen auf dem Server ×1,3 XP und volle Coins, allein halbe Coins; Medaille Bronze bis Platin nach Leistung je Minute. **Die Coins je Match sind damit deutlich niedriger als in R-0.5** (Faktor 0,2 wie im Spiel) – vorher war die Roblox-Fassung zu großzügig.
- **Tages- und Wochenaufgaben** (3 aus 20 am Tag, 3 aus 18 pro Woche): dieselbe Auswahl wie im Browser-Spiel am selben Tag, Auszahlung am Matchende, jede genau einmal.
- **Blech-Pass:** 50 Stufen je Kalendermonat, freie Reihe und Pass+ (129.000 Coins oder 169 Juwelen), Stufe kaufen, „Alles abholen“.
- **Kisten** (Blech, Groß, Mega, Titan) mit den Chancen aus dem Spiel; es gibt sie am Matchende, im Pass, für Aufgaben und bei Level-Meilensteinen. Titan-Kiste für 250 Juwelen oder 60.000 Coins. **Angebote des Tages:** 3 von 6, jedes einmal am Tag.
- **Prestige** auf Level 100 (bis Stufe 10) mit Juwelen, Mega-Kiste und eigenem Skin je Stufe; Rang, Waffen-Sperren und Daily-Code hängen jetzt am Gesamtlevel. Jedes 5. Level schenkt einen Skin, jeder neue Rang Coins und 25 Juwelen. Skins kosten jetzt die Preise aus dem Spiel (vorher eine eigene Formel).
- **Kein Kauf mit echtem Geld:** Alles wird mit Coins und Juwelen aus dem Spiel bezahlt; Robux kommen im Code nicht vor.
- Menü: drei neue Reiter „Aufgaben“, „Pass“, „Kisten“; „Fortschritt“ heißt jetzt „Profil“ und zeigt Prestige. Die Reiter-Leiste teilt sich die Breite (acht Reiter passen auch auf schmale Bildschirme). Ergebnis zeigt Medaille, Pass-Punkte, gewonnene Kiste, erledigte Aufgaben.
- Alle Zahlen liest `tools/fortschritt.py` aus `Blechduell.html` und schreibt `src/shared/FortschrittDaten.luau` (20 Tagesaufgaben, 18 Wochenaufgaben, 4 Kisten, 50 Pass-Stufen, 6 Angebote, 54 Skin-Preise).
- **Abweichungen:** In Kisten stecken nur Roboter-Skins (Waffenskins, Hüte, Spuren, Tänze gibt es hier noch nicht); 8 der 100 Pass-Belohnungen sind deshalb 2.000 Coins statt eines Teils. Aufgaben „Bots auf Schwer“ werden durch die nächste derselben Stufe ersetzt. Die Angebote wechseln nach Tagesnummer, der Tag wechselt um 0 Uhr Weltzeit (1 oder 2 Uhr deutscher Zeit). Kisten öffnen sich als Liste ohne Animation. **Nicht dabei:** Liga, Meisterschaften, Erfolge in Stufen, Tagesshop mit einzelnen Teilen.
- **Beim Testen gefunden und behoben:** Level 100 war nicht erreichbar, weil die XP-Summe bis dahin auf ,5 endet, gespeichert aber ganze XP werden (die Grenze ist jetzt aufgerundet). Und der Ablauf-Test hatte die Menü-Reiter nie wirklich umgeschaltet (falscher Aufruf im Test) – er öffnet jetzt jeden der acht Reiter und drückt dort jeden Knopf.
- **Geprüft (außerhalb von Roblox):** strenge Befehlsprüfung ohne Meldung, 57 Regel-Prüfungen (23 neu), Ablauf-Test mit 61 neuen Prüfungen zum Fortschritt; volle Prüfung und 5 von 5 Wiederholungsläufen bestanden (248–292 Prüfungen je Lauf, je nach Zahl der Matches).
- **Nicht geprüft:** In Roblox selbst nie gestartet. Ob die neuen Menü-Seiten dort gut lesbar sind (vor allem am Handy), ob das Speichern der neuen Felder bei echtem Roblox klappt und ob sich die Belohnungen richtig anfühlen, zeigt erst Roblox Studio.
- Fehlt weiter: Blender-Modelle, Hüte, Effekte, Licht je Kartenwelt, eigene Geräusche, Englisch.

## Roblox-Fassung R-0.5 – Raketenkrieg (nur Ordner `roblox/`, das Browser-Spiel bleibt 0.53.0-beta)

**Anlass:** Kaliber96, Schritt 3 seiner Liste: „Fehlende Spielarten: erst Blitz, dann Klassik (Runden mit Fähigkeiten), dann Raketenkrieg. Regeln und Zahlen aus Blechduell.html übernehmen, nicht neu erfinden.“

- **Neue Spielart Raketenkrieg** mit den Regeln des Browser-Spiels: 3 gegen 3 auf der Karte „Raketenfeld“, 12 Minuten, zwei Basen mit Kern (7.500 Leben), Start mit Blaster und 300 Schrott, 5 Schrott pro Sekunde (letzte 4 Minuten doppelt), Rückkehr nach 5 s in der eigenen Basis.
- **Basis-Menü (Taste B, Controller Steuerkreuz runter, Handy Knopf „BASIS“):** 4 Bauwerke (Geschützturm 250, Raketenabwehr 300, Schildgenerator 450, Schrottpresse 250) auf 6 Bauplätzen, je 2 Ausbaustufen, Reparatur des Kerns (350 Schrott, +500, alle 30 s), 8 Raketen (Spatz, Hammer, Schwarm, EMP, Titan, Tarnkappe, Inferno, Magnet). Ist etwas nicht möglich, steht der Grund am Knopf.
- **Raketen** steigen am eigenen Silo senkrecht auf und fliegen im Bogen zum Kern des Gegners (Flugzeit, Schaden, Radius, Leben je Rakete wie im Browser-Spiel). Die Abwehr schießt ab der halben Strecke, die Tarnkappe sieht sie erst im letzten Fünftel, EMP legt Abwehr, Türme und Schild 12 s lahm, Inferno hinterlässt ein Brandfeld, der Magnet klaut jedem Gegner die Hälfte seines Schrotts (höchstens 500). Tief fliegende Raketen kann man abschießen (+40 Schrott).
- **Auf der Karte:** 16 Waffenständer (Taste E: Waffe bis zum nächsten Tod), Heilen am eigenen Kern (Taste E: 1 Schrott je Lebenspunkt, mindestens 20, alle 10 s), Funkturm in der Mitte (7 s allein im Kreis: 100 Schrott, +3 pro Sekunde fürs Team), Schrotthaufen zum Einsammeln.
- **Bots** bauen zuerst Turm, Abwehr und Presse, sparen auf ihre nächste Rakete und laufen als Angreifer, Verteidiger oder Funkturm-Besetzer.
- Alle Zahlen liest `tools/raketen.py` aus `Blechduell.html` und schreibt `src/shared/RaketenDaten.luau` (9 Raketen, 5 Bauwerke, 4 Basen, 16 Waffenständer, 44 Schrott-Stellen); die Karte „Raketenfeld“ (237 Bauteile) kommt über `tools/daten.py` in `Daten.luau`.
- **Nicht dabei:** Robo-Kapsel mit Kampfrobotern, Versorgungsabwurf, Bots an Waffenständern, die Varianten 1 gegen 1, jeder gegen jeden und 6 Basen. **Abweichungen:** Der Geschützturm dreht sich sofort zum Ziel; Raketen, Kerne und Bauwerke sind einfache Blöcke.
- **Beim Testen gefunden und behoben:** Der Geschützturm konnte nahe Gegner nicht treffen, weil sein Blick durch das eigene Gehäuse ging.
- **Geprüft (außerhalb von Roblox):** strenge Befehlsprüfung ohne Meldung, 34 Regel-Prüfungen (5 neu), Ablauf-Test mit 63 neuen Prüfungen zum Raketenkrieg (58 einzeln, 5 am ganzen Match), volle Prüfung und 6 von 6 Wiederholungsläufen bestanden (187–259 Prüfungen je Lauf). In den Test-Matches fiel ein Kern jeweils nach 238–362 s; das Ende über die Zeit ist deshalb nur als Einzelprüfung abgedeckt. Eine erste Reihe hatte 3 von 5 Läufen grün – Ursache war der Test selbst (eine verspätete Schwarm-Rakete fiel in die nächste Messung), er wartet jetzt, bis alle Raketen gelandet sind.
- **Nicht geprüft:** In Roblox selbst nie gestartet. Ob Raketenflug, Einschläge, Basis-Menü, Schild-Kugel und die große Karte dort richtig aussehen und flüssig laufen, zeigt erst Roblox Studio.
- Fehlt weiter: Aufgaben, Kisten, Shop, Pass, Prestige, Blender-Modelle, Hüte, eigene Geräusche, Englisch.

## Roblox-Fassung R-0.4 – Klassik (nur Ordner `roblox/`, das Browser-Spiel bleibt 0.53.0-beta)

**Anlass:** Kaliber96, Schritt 3 seiner Liste: „Fehlende Spielarten: erst Blitz, dann Klassik (Runden mit Fähigkeiten), dann Raketenkrieg. Regeln und Zahlen aus Blechduell.html übernehmen, nicht neu erfinden.“

- **Neue Spielart Klassik** mit den Regeln des Browser-Spiels: alle mit dem Blaster, letzter Roboter gewinnt die Runde, keine Rückkehr in der Runde, nach jeder Runde Fähigkeiten-Wahl (Sieger 3 Karten, alle anderen 4, 30 s, sonst die erste Karte), jede Runde eine andere normal große Karte, 5 Rundensiege gewinnen. 35 XP je Rundensieg.
- **38 der 44 Fähigkeiten** mit denselben Zahlen, Seltenheiten und Höchststufen – `tools/perks.py` liest sie aus `Blechduell.html` und schreibt `src/shared/PerkDaten.luau`. Wirkung im Kampf nachgebaut: Schild (hält einen ganzen Schuss, lädt 6,5/5 s), Ausweichen, Schwachstelle, Letztes Aufbäumen, Phönix, Stachelpanzer, Vampirkern, Säure, Frost, Lähmung, Rückstoß, Sanitäter, Adrenalin, Letzter Knall, Sprenggeschosse, Kettenblitz, Kanonenkugel, Granatwerfer, Minenleger, Selbstreparatur, Ruhepuls, Koloss/Winzling (Größe der Figur), Doppel- und Dreifachsprung, Raketenstiefel, Schrotflinte und Doppellauf als Fächer.
- **Nicht dabei:** Abpraller, Zielsuchkopf, Geisterkugeln, Splitter, Durchschlag, Kreiselklingen (brauchen fliegende Kugeln; in Roblox trifft ein Schuss sofort) und die Zufalls-Ereignisse zwischen den Runden. **Abweichung:** Eine Runde dauert höchstens 150 s.
- Anzeige: Karten zur Wahl mit Seltenheit, Text und Stufe; eigene Fähigkeiten unten links; Runde und Rundensiege oben und in der Tafel; schwebende Wörter „Ausgewichen“, „Schild“, „PHÖNIX!“, „Gelähmt“.
- Jeder Spieler bekommt jetzt eine eigene Kopie des Spielstands der Runde geschickt (vorher eine gemeinsame Tabelle, die nacheinander befüllt wurde).
- **Geprüft (außerhalb von Roblox):** strenge Befehlsprüfung ohne Meldung, 29 Regel-Prüfungen, 13 davon neu zu den Fähigkeiten; Ablauf-Test mit 35 neuen Prüfungen zu Klassik (28 zu den Fähigkeiten einzeln, 7 zum Ablauf eines ganzen Matches), 6 von 6 Schlussläufen bestanden.
- **Nicht geprüft:** In Roblox selbst nie gestartet. Ob Karten-Fenster, Doppelsprung, Rückstoß-Schub, Minen und Granaten dort richtig aussehen und sich richtig anfühlen, zeigt erst Roblox Studio.
- Fehlt weiter: Raketenkrieg, Aufgaben, Kisten, Shop, Pass, Prestige, Blender-Modelle, Hüte, eigene Geräusche, Englisch.

## Roblox-Fassung R-0.3 – Blitz (nur Ordner `roblox/`, das Browser-Spiel bleibt 0.53.0-beta)

**Anlass:** Kaliber96, Schritt 3 seiner Liste: „Fehlende Spielarten: erst Blitz, dann Klassik (Runden mit Fähigkeiten), dann Raketenkrieg. Regeln und Zahlen aus Blechduell.html übernehmen, nicht neu erfinden.“

- **Neue Spielart Blitz** mit den Regeln des Browser-Spiels: ein Treffer reicht (für alle), jedes Leben eine Zufallswaffe aus 8 (kein Blaster, nie zweimal dieselbe hintereinander) mit Zufalls-Aufsätzen (je Platz 40 %), Startschutz 1,3 s, Rückkehr nach 1,1 s, Kopfgeld (+2 statt +1 für den alleinigen Anführer ab 3 Punkten), Serien-Meldungen bei 3, 5, 8 und 12 („DREIFACH!“ bis „UNAUFHALTBAR!“), Ziel 25 Punkte oder 3 Minuten, nur auf den 5 großen Karten.
- Anzeige: Punkte statt Abschüsse in der Tafel und oben, der Name der neuen Waffe erscheint bei jeder Rückkehr.
- Test: Die Nachbildung meldet jetzt klar, wenn ein Test im Hauptablauf wartet; die Spielgefühl-Prüfungen laufen nur in Deathmatch und Team-Deathmatch.
- **Geprüft (außerhalb von Roblox):** strenge Befehlsprüfung ohne Meldung, 16 Regel-Prüfungen, Ablauf-Test 12 von 12 Läufen bestanden (81–98 Prüfungen je Lauf, davon 12 zu Blitz).
- **Nicht geprüft:** In Roblox selbst nie gestartet. Ob sich Blitz mit echten Spielern fair anfühlt (Bots treffen dort mit einem Schuss), zeigt erst Roblox Studio.
- Fehlt weiter: Klassik, Raketenkrieg, Aufgaben, Kisten, Shop, Pass, Prestige, Blender-Modelle, Hüte, eigene Geräusche, Englisch.

## Roblox-Fassung R-0.2 – Spielgefühl (nur Ordner `roblox/`, das Browser-Spiel bleibt 0.53.0-beta)

**Anlass:** Kaliber96: „Die Roblox-Fassung soll sich so nah wie möglich wie das echte Blechduell anfühlen“ – Schritt 2 seiner Liste: „Bots laufen sauber um Hindernisse, Rückstoß und Trefferanzeige wie im Browser-Spiel, Springen und Ducken, Startschutz sichtbar, Kopfschuss-Meldung“.

- **Bots und Zombies finden den Weg:** Jede Karte bekommt beim Aufbau ein Wegenetz (Felder von 1,5 Studs); wer keine freie Linie zum Ziel hat, läuft über Wegpunkte um die Hindernisse.
- **Ducken und Rutschen** mit den Zahlen aus Blechduell: geduckt 0,55-faches Tempo, 0,7-fache Streuung (Schrot 0,85), Figur und Kamera tiefer; Ducken im Sprint = Rutschen (0,6 s mit 1,6-fachem Tempo, danach 1,15 s Pause). Tasten: C oder Strg, Controller B, Handy-Knopf „DUCKEN“.
- **Springen:** Sprunghöhe 3,85 Studs und Schwerkraft 93,75 (umgerechnet aus Sprungkraft 430 und Schwerkraft 1500 im Browser-Spiel).
- **Rückstoß:** Waffen mit Rückstoß über 1,4 (Pump, Desert Eagle, Scharfschützengewehr, Raketenwerfer, Jagdgewehr) rütteln das Bild; geduckt ruckt die Waffe weniger.
- **Trefferanzeige:** Schadenszahl schwebt über dem Gegner (Kopfschuss gold mit „!“), Treffer-Summe am Fadenkreuz (1,4 s), Meldung „KOPFSCHUSS“ und „… zerstört“, roter Strich zeigt, woher man getroffen wird.
- **Startschutz sichtbar:** Schild um die Figur für 1,6 s oder bis zum ersten eigenen Schuss, dazu ein Hinweis unter dem Fadenkreuz.
- **Geprüft (außerhalb von Roblox):** strenge Befehlsprüfung ohne Meldung, 16 Regel-Prüfungen, Ablauf-Test mit festen Wänden und 25 neuen Prüfungen zum Spielgefühl; Zahlen der Läufe stehen im Commit. 240 von 240 Probeläufen über alle 20 Karten kommen ans Ziel.
- **Nicht geprüft:** In Roblox selbst wurde auch R-0.2 nie gestartet. Wie sich Ducken, Rutschen, Springen und das Rütteln anfühlen, wie das Schild aussieht und ob Bots in Roblox an Kanten hängen bleiben, zeigt erst Roblox Studio.
- Fehlt weiter: Blitz, Klassik, Raketenkrieg, Aufgaben, Kisten, Shop, Pass, Prestige, Blender-Modelle, Hüte, eigene Geräusche, Englisch.

## Roblox-Fassung R-0.1 (eigener Ordner `roblox/`, das Browser-Spiel bleibt 0.53.0-beta)

**Anlass:** Kaliber96: „Könnte man die App in ein Roblox-Game umschreiben?“ – und danach: so vorbereiten, „dass es fast wie oder genauso wie Blechduell jetzt ist“.

- Neues, eigenes Roblox-Spiel in Luau (`projekt/roblox/`, Datei für Roblox Studio: `Blechduell-Roblox.rbxlx`). Am Browser-Spiel, an der Website und an den Launchern ändert sich nichts.
- Drin: 20 Karten (echte Maße), 11 Waffen (echte Werte) mit Aufsätzen, Weste und Helm, Deathmatch, Team-Deathmatch, Gun Game, Zombies, Bots, Level/Ränge/Coins, 40 Erfolge, Daily-Code, 54 Skins als Farben, Speichern bei Roblox.
- Fehlt: Raketenkrieg, Blitz, Klassik, Kisten, Shop, Pass, Aufgaben, Prestige, Blender-Modelle, Hüte, Musik, Englisch, Admin.
- **Geprüft (außerhalb von Roblox):** strenge Prüfung aller Befehle gegen die Roblox-Befehlsliste ohne Meldung; 16 Regel-Prüfungen gegen Zahlen aus Blechduell; Ablauf-Test in einer Roblox-Nachbildung (Menü, alle vier Spielarten, Speichern, alle 20 Karten) – 40 Durchgänge hintereinander bestanden. Der Ablauf-Test fand einen Absturz bei Bots mit Schrotflinte (Ziel fällt mitten in der Salve), behoben.
- **Nicht geprüft:** In Roblox selbst wurde die Fassung noch nie gestartet (geht nur in Roblox Studio). Aussehen, Kamera, Physik, Bot-Wege um Hindernisse, Geräusche, Handy-Bedienung und echtes Speichern sind ungeprüft.

## 0.53.0-beta – Codes neu, Steam-Fassung

**Anlass:** Kaliber96: „Du kannst die alten Codes alle löschen und neue Dailycodes hinzufügen im Wert von 1,500 coins“.

- **Belohnungs-Codes gelöscht** (in allen Fassungen): Die drei Codes (1.000 Coins alle 24 Stunden, 500 Juwelen, 50.000 Coins) gibt es nicht mehr – sie gelten jetzt als falscher Code.
- **Daily-Code neu:** 31 neue Wörter (keines der alten gilt mehr), jeden Tag 1.500 Coins – auch am Wochenende (vorher 2.500). Sonst wie bisher: ab Level 25, steht im Hauptmenü und in der Lobby, einmal pro Tag.
- Admin-Code (Web, Handy, Launcher) unverändert.
- **Geprüft:** `npm test` – alle 40 Testdateien bestanden (Spiel-Datei während des Laufs unverändert), `tests/steam.js` 36 ✓, `tests/desktop.js` 8 ✓. Nach dem Hochladen `npm run test:live`: alle Prüfungen der echten Seite bestanden (9 Dateien Byte für Byte, Spiel startet, auch ohne Netz). `tests/run.js` prüft: gelöschter Code wird abgelehnt, Daily-Code jeden Tag 1.500, keines der alten Wörter gilt mehr.

### Steam-Fassung (noch nicht bei Steam – dafür braucht es Kaliber96s Steamworks-Konto)

**Anlass Steam:** Kaliber96: „Mach erstmal für steam“ und „nimm die Admin Codes dann natürlich raus“.

- **Neu: Steam-Fassung** (`steam/`, `npm run build:steam` → `dist-steam/win-unpacked` und `dist-steam/linux-unpacked`): Programmfenster wie die PC-Version, startet im Vollbild (F11/Alt+Enter), Knopf „Spiel beenden“.
  Eigener Ordner `Blechduell-Steam` (getrennt von der PC-Version), Spielstand zusätzlich als Datei `spielstand.json` (für Steam Cloud; beim Start gewinnt der neuere Stand); einen Erfolg, den Steam nicht annimmt, schickt es beim nächsten Speichern noch einmal, geschaffte Erfolge gehen an Steam (`BD_` + Kennung, über steamworks.js 0.4.0). Anleitung für Steamworks: `steam/README.md`.
- **Kein Admin in der Steam-Fassung:** Schalter `const STEAM` im Spiel (Web, Handy, Launcher: 0, unverändert). In der Steam-Fassung (1) ist der Admin-Code ein falscher Code, ein gespeicherter Admin-Schlüssel wird gelöscht,
  Konten-Anfragen eines Admins werden abgelehnt und Admin-Kräfte von Gästen zählen nicht, wenn man selbst Gastgeber ist. Der Daily-Code ist in der Steam-Fassung ein eigenes Wort (jeden Tag ein anderes als im Web; Wunsch von Kaliber96: „Eigener neuer Code Daily für 1,5k coins“).
  Steam spielt mit Browser, Handy und Launcher zusammen (gleiche Version). Auf Steam kostenlos.
- **Erfolge für Steamworks:** `tools/steam-erfolge.js` schreibt die Liste `steam/erfolge.csv` (76 Erfolge, Deutsch und Englisch) und je Erfolg zwei Bilder (64 × 64, geschafft/offen) nach `steam/erfolge-bilder/`.
- **Test:** `npm run test:steam` (`tests/steam.js`, braucht xvfb): Admin aus mit STEAM=1, zum Vergleich an mit STEAM=0; Erfolgsliste passt zum Spiel; Steam-Ordner bauen; Programmfenster mit nachgebauter Steam-Schnittstelle
  (Spielstand-Datei laden und schreiben, neuere Datei gewinnt, ältere nicht, Erfolge je einmal an Steam).
- **Nicht prüfbar hier:** echte Steam-Erfolge, Steam-Overlay, Steam Cloud, Start der Windows-exe.
- Nebenbei: `package-lock.json` trug für das Projekt noch die Version 0.28 – jetzt stimmt sie mit dem Spiel überein.

## 0.52.0-beta – Fortschritt 3.0: Wertung, Medaillen, Meisterschaft je Spielart, Erfolge in Stufen, Rekorde, Übersicht

**Anlass:** Kaliber96: „Überarbeite das komplette Fortschrittssystem auf ein professionelles Niveau … nicht nur Vorschläge machen, sondern die Verbesserungen tatsächlich umsetzen“ – erst analysieren, dann gezielt an der Progression arbeiten, nichts blind umbauen.

**Analyse: Was vorher schwach war**
1. Erfolge: nur 18 Stück mit 10–200 Coins. Ein Spielstand mit 140 Matches hatte schon 11 davon – danach gab es dort nichts mehr zu holen (kein langfristiges Ziel).
2. Zombies stachen alle anderen Spielarten aus: Die Zombies bekommen jede Runde deutlich mehr Leben, und der Schaden brachte ungedeckelt XP (Runde 20: rund 1.260 XP nur für Schaden, 450 für die Abschüsse).
3. Raketenkrieg gab XP nur für Abschüsse und Schaden an Robotern – Raketen starten, abfangen, Basis treffen, Bauwerke zerstören, Funkturm halten zählten nicht.
4. Schlupflöcher: 60 XP „Match gespielt“, Kisten-Chance, die sichere Große Kiste bei jedem 10. Match und die Aufgaben „Spiele/Gewinne X Matches“ zählten auch, wenn man nur herumstand oder das Match sofort wieder beendete. Der Sieg-Bonus (150 XP) hing nicht an der Matchlänge.
5. Können zahlte sich bei den Coins kaum aus (ein Match mit 14 Abschüssen brachte im Einzelspiel 37 Coins – fast dasselbe wie ein schwaches).
6. Es gab keine Meisterschaft je Spielart, keine persönlichen Rekorde, keine Übersicht über die Sammlung.
7. Ergebnisbildschirm am Handy: Die Tabelle füllte das Bild, Level, XP und Coins lagen darunter. Fortschritt bei Aufgaben und Meisterschaft war gar nicht zu sehen.
8. Die Karte im Hauptmenü zeigte nur Rang, Level, XP und Coins – keine Aufgaben, kein nächstes Ziel.
9. Bosskämpfe gibt es im Spiel nicht (Aufgabe steht noch aus) – dafür konnte es also auch keine Belohnung geben.

**Bewusst nicht geändert:** die Level-Kurve (120 + 40 je Level, ab 50 steiler; rund 313.000 XP je 100 Level) – das Level wird aus den XP berechnet, eine andere Kurve würde jedes Level im Spiel verschieben. Ebenso Daily-Code, Preise, „Einzelspieler halbe Coins“, Blech-Pass, Tages- und Wochenaufgaben, Waffen-Meisterschaft, Prestige. Keine neuen Skins (Datei-Größe).

**Was sich ändert**
- **Wertung:** Ein Match zählt nur, wenn es mindestens 60 Sekunden gedauert hat UND man mitgespielt hat (ein Abschuss, 100 Schaden, im Raketenkrieg ein Ziel, bei Zombies eine überstandene Runde). Nur gewertete Matches geben Coins, Sieg-Bonus, Kisten, Match- und Sieg-Zähler (damit auch die Aufgaben „Spiele/Gewinne X Matches“), Spielart-Punkte und Medaillen. XP für Abschüsse und Schaden gibt es immer. Der Ergebnisbildschirm sagt dann „Keine Wertung“.
- **Einsatzzeit statt „Match gespielt“:** 12 XP je Minute (höchstens 20 Minuten = 240 XP) statt fester 60 XP. Ein 5-Minuten-Match bringt dasselbe wie vorher, ein längeres mehr, ein abgebrochenes fast nichts.
- **Sieg-Bonus nach Länge:** 150 XP erst ab 3 Minuten, darunter anteilig (mindestens 60).
- **Medaillen (Leistung je Minute):** Bronze, Silber, Gold, Platin – berechnet aus den XP ohne Einsatzzeit, geteilt durch die Minuten. Silber gibt 15 %, Gold 30 %, Platin 50 % mehr Match-Coins. Schwellen je Spielart: Standard 70/130/200, Zombies 110/180/260, Raketenkrieg 60/110/170.
- **Zombies:** Schaden-XP höchstens 6 je Abschuss. Abschüsse, Kopfschüsse und Runden zählen wie bisher.
- **Raketenkrieg:** neue Posten – Rakete gestartet 12 XP (höchstens 20), abgefangen 15 (höchstens 30), Basis-Schaden 1 XP je 8 (höchstens 750), Bauwerk zerstört 30 (höchstens 25), Funkturm 1,5 XP je Sekunde (höchstens 3 Minuten).
- **Meisterschaft je Spielart (neu):** Jede der sieben Spielarten sammelt Punkte aus gewerteten Matches (10 fürs Mitspielen, 10 für den Sieg – Zombies 1 je Runde, höchstens 20 –, dazu 3/6/10 für Silber/Gold/Platin). Stufen bei 60, 200, 500, 1.000 und 2.000 Punkten (Stufe 1, Bronze, Silber, Gold, Diamant) mit 300 bis 5.000 Coins, bis 50 Juwelen und Kisten. Jede Belohnung genau einmal. Alte Spielstände bekommen ihre Punkte aus den bisherigen Matches und Siegen der Spielart.
- **Erfolge in Stufen:** aus 18 Erfolgen werden 76 Stufen in 22 Reihen (Abschüsse bis 50.000, Siege bis 1.500, Matches bis 3.000, Kopfschüsse, Schaden, beste Serie, Siegesserie, Platin-Medaillen, Zombie-Runde bis 30, Online, Wochenliga, Sammler, Waffenmeister, Alleskönner, Gesamtlevel bis 1.100 …). Die ersten Stufen schafft man in wenigen Matches, die letzten brauchen Hunderte Stunden oder echtes Können. Belohnung wächst bis 15.000 Coins, 300 Juwelen und Titan-Kiste. Die 18 alten Erfolge behalten Namen und Belohnung; wer sie hat, bekommt sie nicht noch einmal.
- **Rekorde (neu):** meiste Abschüsse, Kopfschüsse, Schaden und XP in einem Match, beste Serie, längste Siegesserie, höchste Zombie-Runde, meiste Zombies. Ein geschlagener Rekord steht auf dem Ergebnisbildschirm.
- **Ergebnisbildschirm:** Medaille mit Coin-Bonus unter Level und XP; neuer Block „Fortschritt“ mit Balken, die von vorher zu nachher laufen (Spielart, benutzte Waffen, Tages- und Wochenaufgaben); neue Rekorde und Stufen als Schilder; bei vielen Erfolgen auf einmal höchstens fünf Namen. Am Handy stehen Belohnungen jetzt vor der Tabelle.
- **Fenster „Fortschritt“ (bisher „Ränge & Erfolge“):** neuer erster Reiter „Übersicht“ – nächste Ziele, alle Tages- und Wochenaufgaben mit Balken und Belohnung, die sieben Spielarten, Waffen-Meisterschaft, Sammlung (wie viele Teile je Art) und Rekorde samt Medaillen, K/D und Spielzeit. Der Reiter „Erfolge“ zeigt je Reihe die nächste offene Stufe mit Belohnung und Strichen für die geschafften.
- **Karte im Hauptmenü:** neue Zeile „Aufgaben 1/3 · Woche 0/3 · Ziel: …“.
- **Erster Start mit 0.52:** Was man schon erreicht hat, wird nachgetragen (Spielart-Stufen, neue Erfolgs-Stufen) – als EINE Meldung („Nachgetragen: … Belohnungen sind gutgeschrieben!“), nicht als lange Liste.
- Technik: neue Felder `PROG.gm` (Stufe je Spielart) und `PROG.gpm` (Umrechnung erledigt) laufen durch `sanProg`, `mergeProg` (je Spielart die höhere Stufe) und den Spielstand-Code; die Punkte stehen in `PROG.st` (`gp_<Spielart>`), dort auch Rekorde (`rK`, `rH`, `rD`, `rX`, `rZK`, `wsB`), Medaillen (`md_1`–`md_4`), Siegesserie (`ws`) und Spielzeit (`sec`). Die Spielzeit eines Matches läuft in `G.ms.t` mit.

**Beim Prüfen gefunden und behoben (vor der Veröffentlichung)**
- Hauptmenü am PC: Die neue Zeile in der Karte machte die linke Spalte bei 1000 × 600 um 10 Bildpunkte zu hoch (Arsenal und Optionen ragten unten heraus; gefunden von `tests/anzeige.js`, Abschnitt 6). Die Zeile steht jetzt bei niedrigem Fenster einzeilig oder fehlt; nachgemessen in 50 Fenstergrößen (Deutsch und Englisch): passt ab 585 Bildpunkten Höhe wie vor 0.52.
- Fotos am Handy: Namen von Spielarten und Aufgaben waren abgeschnitten, die fünf Reiter im Hochformat zu breit, die Nachtrage-Meldung zu lang. Belohnung steht jetzt unter dem Text, Titel brechen um, Reiter sind schmaler, die Meldung kürzer.
- Englisch: Reste wie „Runden II“, „1 matches“, „Finish 1 weeks“ und K/D mit Komma behoben; alle 76 Erfolgs-Texte einzeln angesehen.
- Wochenliga: Der Erfolg für einen Platz unter den ersten drei wird direkt bei der Auszahlung geprüft (nicht erst beim nächsten Match).

**Geprüft**
- Neue Prüfdatei `tests/karriere.js` (143 Prüfungen, rund 4,5 Minuten, in `npm test` eingetragen): Wertung (zu kurz oder nur herumgestanden gibt 0 Coins, keinen Zähler, keine Kiste), Medaillen und Coin-Bonus, Zombies-Deckel, Raketenkrieg-Posten, Spielart-Meisterschaft (Umrechnung alter Spielstände, jede Belohnung genau einmal – auch nach Neuladen und Abgleich),
  Erfolge (76 Stufen, 22 Reihen, jede Kennung einmal, Ziele und Coins steigen), Rekorde und Siegesserie, Abgleich zweier Geräte, Spielstand-Code, kaputte Werte, Anzeige in drei Fenstergrößen (PC 1280 × 720, Handy quer 568 × 320, Handy hoch 390 × 780) auf Deutsch und Englisch, alter Spielstand von 0.51 lädt ohne Verlust.
- Angepasste alte Prüfungen (Matches brauchen dort jetzt eine Spielzeit; zwei Erwartungen enthalten die neuen Erfolgs-Belohnungen): `belohnung` 79, `fortschritt` 56, `meister` 55, `modi` 138, `wochen` 30 Prüfungen – alle bestanden.
- Voller Testlauf (`npm test`, 40 Testdateien, 107 Minuten, 1.920 Einzelprüfungen bestanden, keine fehlgeschlagen): alle 40 Dateien ohne Fehler. Spiel-Datei und `package.json` waren während des Laufs unverändert (Prüfsumme vorher und nachher gleich).
- Fotos aus dem Testbrowser (PC, Handy quer, Handy hoch): Hauptmenü, Übersicht, Erfolge, Ergebnisbildschirm – ohne Fehlermeldungen im Spiel.
- Nach der Veröffentlichung: `test:live` (echte Seite, 9 Dateien Byte für Byte, Spiel im Browser, ohne Netz, Handy-Ansicht) bestanden – die Seite zeigt 0.52.0-beta.
- **Nicht getestet:** echte Handys und PCs (nur der Testbrowser). Die Schwellen der Medaillen, die XP je Minute in den sieben Spielarten und die Punkte der Spielart-Meisterschaft sind aus den Regeln gerechnet und geschätzt – nicht an echten Spielern gemessen; sie können zu leicht oder zu schwer sein.
  Der Ergebnisbildschirm im Hochformat ist nicht fotografiert (im Foto-Skript startete dort kein Match; `karriere.js` prüft die Anzeige im Hochformat nur für das Fortschritt-Fenster). Die Animation der Balken habe ich nur am Endzustand geprüft, nicht Bild für Bild.
  `npm run test:dienst` und `npm run test:maus` sind nicht nötig (Online-Teil, Maus und Esc nicht verändert).
- **Bekannte offene Punkte:** Match-Coins bleiben klein neben dem Daily-Code (bewusst nicht geändert). Bosskämpfe gibt es noch nicht, also auch keine Boss-Belohnungen. Keine neuen Skins als Belohnung (Datei-Größe) – die neuen Stufen geben Coins, Juwelen und Kisten.

## 0.51.0-beta – Hüte aus Blender (Stufe 3: Hüte 19–27) – jetzt kommen alle 27 Hüte aus Blender

**Anlass:** Kaliber96: „mach weiter bis alles 3d gerendert ist“, „Weiter“. Letzte von drei Stufen der Hüte (0.49: Hüte 1–9, 0.50: Hüte 10–18, 0.51: Hüte 19–27).

**Was sich ändert**
- Die letzten neun Hüte kommen aus Blender: Teufelshörner (19), Flammenkrone (20), Stirnband (21), Weihnachtsmütze (22), Piratenhut (23), Glaskuppel (24), Leuchtring (25), Stachelkrone (26), Mini-Rakete (27).
  Dazu 22 neue Teile mit 13.292 Dreiecken (`h19_horn` … `h27_flame`); zusammen sind es jetzt 59 Teile mit 35.768 Dreiecken für alle 27 Hüte.
  Teufelshörner leicht gebogen; Flammenkrone mit Goldreif, Buckeln und geschwungenen Flammen; Stirnband mit Knoten hinten und gewellten, eingekerbten Bändern; Weihnachtsmütze mit flauschigem Fellrand, leicht gebogener Spitze und rundem Bommel;
  Piratenhut mit seitlich hochgebogener Krempe, Goldborte über die Kuppel und Totenkopf mit gekreuzten Knochen; Glaskuppel mit Metallring und Nieten, Antenne mit Fuß und blinkender Kugel; Leuchtring mit Wülsten und vier Perlen; Stachelkrone mit Nieten und glühenden Spitzen; Mini-Rakete mit Ringen, Fenster im Rahmen, drei Flossen, Düse und Flamme.
- Lage, Größe, Farben, Materialien und Bewegung bleiben im Spiel (Flammen flackern, Bänder wehen, Mützenspitze wippt, Ring schwebt und dreht sich, Kugel und Spitzen glühen, Rakete wippt mit flackernder Flamme) – alles wie vorher. Keine neuen Materialien, keine Eckenfarbe, keine neuen Grafik-Programme. Die Glaskuppel bleibt durchsichtig (dasselbe Material).
- Weniger Zeichenaufrufe: Piratenhut 3 Netze statt 6, Leuchtring 1 statt 5, Stachelkrone 2 statt 17, Mini-Rakete 4 statt 7 (die übrigen wie vorher).
- Rückfall wie in 0.49 und 0.50: Fehlt der Datenblock oder ein Teil, baut genau dieser Hut seine alte Form (die alten Formen bleiben im Code), die Konsole meldet einmal „Hutteil fehlt“.
- Die Spiel-Datei wächst um rund 223 KB auf 6,11 MB. Die Grenze in `huetemodelle.js`, `kistenmodelle.js`, `raketenmodelle.js` und `robotermodelle.js` steht deshalb jetzt bei 6,2 statt 5,9 MB – bewusst angehoben, damit alle Hüte aus Blender kommen; die Datei bleibt eine einzige Datei ohne Nachladen. Weitere Modelle bräuchten eine neue Entscheidung.
- Die 37 Teile der Hüte 1–18 in `tools/kisten/huete.json` sind Byte für Byte unverändert (die 22 neuen Teile wurden per Name dazugelegt, nicht alles neu gebaut).

**Beim Anschauen der Bilder gefunden und behoben (vor der Veröffentlichung)**
- Weihnachtsmütze: Fellrand und Bommel sahen zerknittert aus (zu feine, zu starke Beulen; beim Bommel vom Mittelpunkt des Huts statt des Bommels aus berechnet), und der Fellrand hatte hinten einen Riss. Der Fellrand ist jetzt ein geschlossener Ring mit glatten Beulen ohne Naht, der Bommel rund und flauschig.
  Außerdem ging beim Kippen der Spitze vorn ein dunkler Spalt über dem Fellrand auf – die Spitze reicht jetzt unten 2,5 cm weiter in den Fellrand.
- Piratenhut: Die Goldborte steckte oben 1 cm im Hut (sah zerbrochen aus), hatte Zacken (der Querschnitt kippte auf halbem Weg) und ragte an den Seiten unter der Krempe heraus. Jetzt liegt sie gleichmäßig auf der Kuppel und endet in der Krempe.
- Glaskuppel: Beim Lesen des Codes gefunden – die Vorschau-Aufstellung im Blender-Skript stellte die Antenne in die Mitte statt 9 cm daneben (nur die Vorschau; im Spiel steht sie wie vorher). Vor dem ersten Rendern behoben.

**Geprüft**
- `tests/huetemodelle.js` erweitert (jetzt alle Hüte 1–27, 27 Prüfungen, rund 45 s): alle 59 Teile da; Zahlen gültig; keine Eckenfarbe; alle Formen als geteilt markiert; 30.000–40.000 Dreiecke (35.768); Weihnachtsmütze, Stachelkrone und Rakete so hoch wie die alten Formen;
  jeder Hut sitzt höchstens 7 cm neben der alten Form (gemessen für Hut 19 bis 27: 0,6 / 0,1 / 0,8 / 0,5 / 0,2 / 0,0 / 0,1 / 0,3 / 4,0 cm – bei der Rakete stehen die Flossen jetzt richtig nach außen statt quer); nie mehr Netze als vorher; keine neuen Materialien;
  160 Animationsschritte je Hut für alle 27 Hüte (4.320 Messungen) ohne Fehler und ohne ungültige Zahlen; 0 neue Grafik-Programme (49 vorher); mit 67 Robotern mit Hut liegen 318 Formen im Grafikspeicher, nach dem Aufräumen 50 (nur geteilte Formen), noch einmal 40 Roboter bauen und aufräumen verbraucht nichts mehr (kein Leck);
  ohne Datenblock bauen sich alle 28 Hüte mit den alten Formen (Stachelkrone 17, Rakete 7 Netze, keine Meldung); ohne `h2_core` baut sich nur die Blume aus alten Formen, genau eine Meldung. Ergebnis: alle 27 Prüfungen bestanden.
  Die Grenze „nach dem Aufräumen höchstens 60 Formen“ steht jetzt bei 90: Es gibt 59 Hutteile, und wie viele davon schon vorher im Grafikspeicher lagen, schwankt (gemessen 48 und 50); ein Leck wären Hunderte.
- Alle 59 Teile: Jedes Dreieck zeigt in dieselbe Richtung wie seine Normale (nachgerechnet), die Glaskuppel ganz nach außen (1.404 von 1.404 Dreiecken) – sonst sähe man durch das Glas die falsche Seite.
- Bilder aus dem echten Spiel (Testbrowser, Roboter mit Hut, alt gegen neu), diesmal aus zwei Richtungen (schräg vorn rechts und schräg hinten links): Alle neun Hüte sitzen an der richtigen Stelle und in der richtigen Richtung; die Glaskuppel ist aus beiden Richtungen durchsichtig wie vorher.
  Vorher jeden Hut in Blender aus drei Richtungen angesehen (dabei fielen Weihnachtsmütze und Piratenhut auf, oben), beide danach noch zweimal neu gerendert.
- Vor dem vollen Lauf einzeln gelaufen: `skins` 48, `grafik` 16 (0 verwaiste Formen), `feinschliff` 28, `speicher` 34, `shop` 22, `kistenmodelle` 46, `raketenmodelle` 20 und `robotermodelle` 29 Prüfungen – alle bestanden.
- Voller Testlauf (`npm test`, 39 Testdateien, 99 Minuten, 1.779 Einzelprüfungen bestanden, keine fehlgeschlagen): alle 39 Dateien ohne Fehler. Spiel-Datei und `package.json` waren während des Laufs unverändert (Prüfsumme vorher und nachher gleich).
- Nach der Veröffentlichung: `test:live` (echte Seite, 9 Dateien Byte für Byte, Spiel im Browser, ohne Netz, Handy-Ansicht) bestanden – die Seite zeigt 0.51.0-beta.
- **Nicht getestet:** echte Handys und PCs (nur der Testbrowser, ohne Grafikkarte). Nicht gemessen: Bildrate mit den neuen Hüten und wie viele Dreiecke die alten Formen hatten (gezählt wurden nur Netze, Materialien und Grafikspeicher).
  Im Spiel habe ich jeden Hut aus zwei Blickrichtungen angesehen (schräg vorn rechts und schräg hinten links); genau von der Seite, im Shop, in der Garage und in der Kiste sind die Hüte nicht einzeln angesehen (dort läuft derselbe `mkHat`). Die Bewegung der Hüte habe ich nur gemessen (keine Fehler, keine ungültigen Zahlen), nicht als Film angesehen.
  `npm run test:dienst` und `npm run test:maus` sind nicht nötig (Online-Teil, Maus und Esc nicht verändert).

## 0.50.0-beta – Hüte aus Blender (Stufe 2: Hüte 10–18)

**Anlass:** Kaliber96: „mach weiter bis alles 3d gerendert ist“, „Weiter“. Zweite von drei Stufen der Hüte (0.49: Hüte 1–9, 0.50: Hüte 10–18, 0.51: Hüte 19–27).

**Was sich ändert**
- Neun weitere Hüte kommen aus Blender: Propellermütze (10), Zylinder (11), Kochmütze (12), Cowboyhut (13), Irokese (14), Wikingerhelm (15), Zauberhut (16), Pilz (17), Kopfhörer (18).
  Dazu 20 neue Teile mit 14.344 Dreiecken (`h10_cap` … `h18_pad`); zusammen mit den Hüten 1–9 sind es jetzt 37 Teile mit 22.476 Dreiecken.
  Propellermütze mit Nähten und Knopf, Stiel und vier geformten Propellerflügeln; Zylinder mit gerundetem Krempenrand und Band mit Schnalle; Kochmütze mit gefaltetem Rand und bauschigem Oberteil (ein Teil statt sieben Körper); Cowboyhut mit seitlich hochgebogener Krempe, Delle oben und Band;
  Irokese mit runden, spitz zulaufenden Stacheln; Wikingerhelm mit Kamm und Nieten, Goldrand mit Nieten und gebogenen Hörnern; Zauberhut mit gewellter Krempe und leicht gebogener Spitze; Pilz mit runder Kappe; Kopfhörer mit gebogenem Bügel, Polster oben, Schiebern, Muscheln und Ohrpolstern.
- Lage, Größe, Farben, Materialien und Bewegung bleiben im Spiel (der Propeller dreht sich, die Zauberhut-Spitze wippt, der Pilz federt, die Kopfhörer-Muscheln pumpen – alles wie vorher). Keine neuen Materialien, keine Eckenfarbe, keine neuen Grafik-Programme.
  Zauberhut (Sterne) und Pilz (Punkte) behalten ihr gemaltes Bild – die neuen Teile haben dafür Bildpunkte.
- Weniger Zeichenaufrufe: Propellermütze 3 Netze statt 4, Zylinder 2 statt 3, Kochmütze 1 statt 7, Cowboyhut 2 statt 3, Wikingerhelm 4 statt 6 (die übrigen wie vorher).
- Rückfall wie in 0.49: Fehlt der Datenblock oder ein Teil, baut genau dieser Hut seine alte Form (die alten Formen bleiben im Code), die Konsole meldet einmal „Hutteil fehlt“.
- Die Spiel-Datei wächst um rund 242 KB auf 5,89 MB – knapp unter der Grenze von 5,9 MB in den Modelltests. Für die Hüte 19–27 (0.51) muss die Grenze angehoben oder die Zahl der Dreiecke gesenkt werden.
- Die Einträge der Hüte 1–9 in `tools/kisten/huete.json` sind unverändert aus 0.49 übernommen (beim Neubau hatte Blender bei vier Teilen die Reihenfolge der Eckpunkte geändert, die Dreiecke waren gleich).
- Die Hüte 19–27 sind unverändert (alte Formen) und kommen in 0.51.

**Beim Anschauen der Bilder gefunden und behoben (vor der Veröffentlichung)**
- Kopfhörer: Die Polster waren Ringe mit Loch (sahen von der Seite wie ein „C“ aus), das Polster oben auf dem Bügel steckte schief im Bügel, und die Schieber saßen versetzt. Bügel, Polster oben und Schieber sind jetzt ein sauber gebogenes Band, die Polster volle Scheiben.
- Cowboyhut: Die Krempe war eckig (zu wenige Ringe), und in der Delle oben stand eine Spitze heraus (der Mittelpunkt wurde nicht mit eingedrückt). Beides behoben.

**Geprüft**
- `tests/huetemodelle.js` erweitert (jetzt Hüte 1–18, 27 Prüfungen, rund 45 s): alle 37 Teile da; Zahlen gültig; keine Eckenfarbe; alle Formen als geteilt markiert; Horn, Partyhut, Zauberhut und Pilz haben Bildpunkte von 0 bis 1 (Horn, Partyhut, Zauberhut-Spitze und Pilz über die ganze Höhe); 18.000–26.000 Dreiecke (22.476);
  Zylinder, Zauberhut und Kochmütze so hoch wie die alten Formen; jeder Hut sitzt höchstens 7 cm neben der alten Form (gemessen für Hut 10 bis 18: 2,0 / 0,3 / 0,2 / 0,8 / 0,4 / 1,5 / 0,7 / 1,1 / 0,1 cm); nie mehr Netze als vorher; keine neuen Materialien; Zauberhut und Pilz tragen weiter ihr gemaltes Bild;
  160 Animationsschritte je Hut für alle 18 Hüte (2.880 Messungen) ohne Fehler und ohne ungültige Zahlen; 0 neue Grafik-Programme (48 vorher); mit 58 Robotern mit Hut liegen 269 Formen im Grafikspeicher, nach dem Aufräumen 37 (nur geteilte Formen), noch einmal 40 Roboter bauen und aufräumen verbraucht nichts mehr (kein Leck);
  ohne Datenblock bauen sich alle 28 Hüte mit den alten Formen (Kochmütze 7, Propellermütze 4 Netze, keine Meldung); ohne `h2_core` baut sich nur die Blume aus alten Formen, genau eine Meldung. Ergebnis: alle 27 Prüfungen bestanden.
- Bilder aus dem echten Spiel (Testbrowser, Roboter mit Hut, alt links gegen neu rechts, Hüte 10–18): Alle neun Hüte sitzen an der richtigen Stelle und in der richtigen Richtung. Vorher hatte ich jeden Hut in Blender aus drei Richtungen angesehen (dabei fielen Kopfhörer und Cowboyhut auf, oben); Kopfhörer und Cowboyhut danach noch einmal aus der Nähe.
- Vor dem vollen Lauf einzeln gelaufen: `skins` 48, `grafik` 16 (0 verwaiste Formen), `feinschliff` 28, `speicher` 34, `shop` 22, `kistenmodelle` 46, `raketenmodelle` 20 und `robotermodelle` 29 Prüfungen – alle bestanden.
- Voller Testlauf (`npm test`, 39 Testdateien, 102 Minuten, 1.779 Einzelprüfungen bestanden, keine fehlgeschlagen): alle 39 Dateien ohne Fehler.
- Nach der Veröffentlichung: `test:live` (echte Seite, 9 Dateien Byte für Byte, Spiel im Browser, ohne Netz) bestanden – die Seite zeigt 0.50.0-beta.
- **Nicht getestet:** echte Handys und PCs (nur der Testbrowser, ohne Grafikkarte). Nicht gemessen: Bildrate mit den neuen Hüten und wie viele Dreiecke die alten Formen hatten (gezählt wurden nur Netze, Materialien und Grafikspeicher).
  Im Spiel habe ich jeden Hut nur aus einer Blickrichtung angesehen (schräg vorn rechts oben); Hut von hinten oder von der Seite, im Shop, in der Garage und in der Kiste sind nicht einzeln angesehen (dort läuft derselbe `mkHat`). Die Bewegung der Hüte habe ich nur gemessen (keine Fehler, keine ungültigen Zahlen), nicht als Film angesehen.
  `npm run test:dienst` und `npm run test:maus` sind nicht nötig (Online-Teil, Maus und Esc nicht verändert).

## 0.49.0-beta – Hüte aus Blender (Stufe 1: Hüte 1–9) und echte 3D-Kisten bei den Liga-Preisen

**Anlass:** Kaliber96: „mach weiter bis alles 3d gerendert ist“, „weiter mit rendern“. Nach Kisten, Waffen, Raketen und Roboterteilen kommen jetzt die Hüte dran – in drei Stufen
(0.49: Hüte 1–9, 0.50: Hüte 10–18, 0.51: Hüte 19–27), jede einzeln getestet und veröffentlicht.

**Was sich ändert**
- Neun Hüte kommen aus Blender: Schleife (1), Blume (2), Katzenohren (3), Hasenohren (4), Bärenohren (5), Einhorn (6), Krone (7), Partyhut (8), Heiligenschein (9). Zusammen 17 Teile mit 8.132 Dreiecken (im Datenblock `#mdl3d`, Schlüssel `h`, gebaut von `tools/kisten/huete_bau.py`).
  Sie sind runder und genauer als die alten Klötzchen-Formen: Schleife mit Knoten und gekerbten Bändern, Blume mit Stiel, Blättern und gewölbten Blütenblättern, Ohren mit rosa Innenseite, Krone mit sechs Zacken, Perlen und Edelsteinen, Horn mit Spirale, Heiligenschein als sauberer Ring.
- Lage, Größe, Farben, Materialien und Bewegung bleiben im Spiel – die Hüte sitzen und wackeln wie vorher. Es gibt keine neuen Materialien und keine Eckenfarbe, also auch keine neuen Grafik-Programme.
- Weniger Zeichenaufrufe: Schleife 1 Netz statt 3, Blume 4 statt 8, Krone 2 statt 10 (die übrigen Hüte wie vorher).
- Rückfall: Fehlt der Datenblock, baut jeder Hut seine alte Form. Fehlt nur ein Teil, nimmt genau dieser Hut die alte Form, und die Konsole meldet einmal „Hutteil fehlt“. Die alten Formen bleiben im Code.
- Die Spiel-Datei wächst um rund 145 KB auf 5,6 MB. Die Grenze in `kistenmodelle.js`, `raketenmodelle.js` und `robotermodelle.js` steht deshalb jetzt bei 5,9 statt 5,6 MB (bewusst angehoben, die Datei bleibt eine einzige Datei ohne Nachladen).
- Die Hüte 10–27 sind unverändert (alte Formen) und kommen in 0.50 und 0.51.

**Liga-Preise mit 3D-Kisten** (Wunsch Kaliber96: „beim Ranking bei Liga … bei den Preisgeldern Truhen hinmachen, statt mit Text eine Megakiste – und das cool 3D detailliert“)
- In der Wochenliga (Reiter „Liga“) zeigt jedes Preisfeld die Kiste jetzt als 3D-Bild statt als Text: Platz 1 die Mega-Kiste, Platz 2 die Große Kiste, Platz 3 die Blechkiste.
  Es sind die Blender-Kisten aus der Kistenöffnung (mit Beschlägen, Zeichen und Edelstein), schräg von oben, der Deckel einen Spalt offen, innen Licht in der Farbe der Kiste.
  Dahinter leuchtet ein Schein in der Farbe des Platzes (Gold, Silber, Bronze), die Kiste schwebt leicht (sie ruht, wenn am Gerät „Bewegung reduzieren“ eingeschaltet ist – das ist die Einstellung des Geräts, nicht des Spiels; nicht getestet). Die Kiste von Platz 1 ist etwas größer. Münzen und Juwelen stehen darunter in einer Zeile.
- Auch das Fenster nach dem Wochenwechsel („Wochenliga beendet“) zeigt die gewonnene Kiste als 3D-Bild in einer Karte mit Rand in der Platzfarbe, daneben Münzen und Juwelen.
- Die Bilder macht das Vorschaubild-System des Shops (neue Art `x` = Kiste in `thObj`); damit sie auch im Hauptmenü entstehen, malt das Spiel außerhalb des Matches wartende Vorschaubilder in jedem Bild (`render3D`). Ohne 3D-Grafik bleibt die gezeichnete Kiste.

**Beim Anschauen der Bilder gefunden und behoben (vor der Veröffentlichung)**
- Krone: Beim Zusammenfügen der Eckpunkte wurden die Zacken verwechselt (derselbe Zähler in verschiedenen Teilen); das gab eine schwarze Fläche im Inneren der Krone. Behoben – keine Kante ist jetzt länger als 9,8 cm.
- Heiligenschein war wellig → sauberer, leicht abgeflachter Ring. Bommel des Partyhuts glatter.
- Hasen- und Katzenohren: Die rosa Innenfläche hatte eine ausgefranste Kante (sie lag genau in der Fläche des Ohrs). Sie liegt jetzt 1,6 mm darüber und hat eine saubere Kante.
- Im neuen Test `huetemodelle.js` fehlte beim ersten Aufruf ein Argument (stürzte beim ersten Lauf ab) – behoben.

**Geprüft**
- Neu: `tests/huetemodelle.js` (27 Prüfungen, rund 45 s, in `npm test` aufgenommen): alle 17 Teile da; Zahlen gültig; keine Eckenfarbe; alle Formen als geteilt markiert; Horn und Partyhut haben Bildpunkte von 0 bis 1; 5.000–9.500 Dreiecke (8.132);
  jeder Hut sitzt höchstens 7 cm neben der alten Form (die Schleife 12 cm – wegen der Bänder; gemessen: 3,4 / 0,7 / 2,7 / 0,2 / 0,4 / 0,5 / 0,7 / 0,4 / 0,4 cm für Hut 1 bis 9); nie mehr Netze als vorher; keine neuen Materialien; die Animationen laufen (die Ohren sind weiter zwei eigene Gruppen);
  160 Animationsschritte je Hut (stehend und laufend, 1.440 Messungen) ohne Fehler und ohne ungültige Zahlen; Horn und Partyhut tragen ihr gemaltes Streifenbild; 0 neue Grafik-Programme (47 vorher); mit 49 Robotern mit Hut liegen 211 Formen im Grafikspeicher, nach dem Aufräumen 16 (nur geteilte Formen),
  und noch einmal 40 Roboter bauen und aufräumen verbraucht nichts mehr (kein Leck); ohne Datenblock bauen sich alle Hüte mit den alten Formen (Schleife 3, Blume 8, Krone 10 Netze, keine Meldung); ohne `h2_core` baut sich nur die Blume aus alten Formen, genau eine Meldung.
- Bilder aus dem echten Spiel (Testbrowser, Roboter mit Hut, neu gegen alt nebeneinander): Alle neun Hüte sitzen an der richtigen Stelle und in der richtigen Richtung. Dabei fiel der Fehler der Hasenohren auf (oben).
- Liga-Kisten: zwei neue Prüfungen in `tests/belohnung.js` (Abschnitt 19): Die drei Preisfelder zeigen nach spätestens 20 s ein fertiges 3D-Bild der richtigen Kiste (Platz 1 Mega, 2 Groß, 3 Blech) und kein Wort „Kiste“ mehr;
  das Fenster nach dem Wochenwechsel zeigt die gewonnene Mega-Kiste als 3D-Bild. Einzeln gelaufen: alle Prüfungen der Datei bestanden. Gegenprobe mit der Fassung ohne Kisten: genau diese zwei fallen durch („kein Bild nach 20 s“), alle anderen bestehen.
- Bilder im Testbrowser angesehen: Liga-Reiter bei 1280×720 und 844×390 (dazu eine Nahaufnahme mit doppelter Pixeldichte), Fenster „Wochenliga beendet“ für Platz 1 und 3 sowie bei 568×320, 844×390, 390×844 und 1280×720.
  Beim ersten Entwurf lag „Weiter“ auf den Querformat-Handys teilweise (844×390) oder ganz (568×320) unter dem Bildschirmrand – die Karte mit der Kiste ist jetzt auf niedrigen Bildschirmen kleiner (bis 430 px und bis 340 px Höhe); danach ist „Weiter“ bei allen vier Größen ganz sichtbar, ein Tipper darauf trifft und schließt das Fenster.
- Vor dem vollen Lauf einzeln gelaufen (wegen der Liga-Kisten): `feinschliff` 28, `speicher` 34, `shop` 22, `kistenmodelle` 46, `anzeige` 26 und `altgeraete` 14 Prüfungen, alle bestanden. `grafik` fiel einmal mit 1 Prüfung durch („verwaiste Formen nach vier Matches“: 8, erlaubt 3):
  In einem zweiten Lauf nachgesehen (dort 3 übrige Formen) – alle waren Teile der Blender-Hüte, die das Spiel absichtlich einmal aufbewahrt und wiederverwendet (wie die Formen der Blender-Waffen); wie viele es sind, hängt an den zufälligen Hüten der Bots. Kein Leck.
  Der Test zählt den Hut-Zwischenspeicher (`HB3`) jetzt wie den der Waffen (`B3M`) als gehalten; danach `grafik` erneut: alle bestanden, 0 verwaiste Formen.
- Ein erster voller Testlauf für die Hüte wurde nach 8 von 39 Testdateien (alle ohne Fehler) abgebrochen, weil die Liga-Kisten das Spiel noch einmal geändert haben; gezählt wird nur der neue volle Lauf.
- Nach der Veröffentlichung: `test:live` (echte Seite, 9 Dateien Byte für Byte, Spiel im Browser, ohne Netz) bestanden. Im Testbrowser auf Englisch: Liga-Fenster („Your reward:“, „4,000“) und Preiskarten („Place 1“ bis „Place 3“) ohne deutsches Wort.
- Voller Testlauf (`npm test`, jetzt 39 Testdateien, 102 Minuten, 1.779 Einzelprüfungen bestanden, keine fehlgeschlagen): alle 39 Dateien ohne Fehler.
- **Nicht getestet:** echte Handys und PCs (nur der Testbrowser, ohne Grafikkarte). Nicht gemessen: Bildrate mit den neuen Hüten und wie viele Dreiecke die alten Formen hatten (gezählt wurden nur Netze, Materialien und Grafikspeicher).
  Bilder habe ich nur aus einer Blickrichtung je Hut angesehen (von schräg vorn rechts oben, im Spiel); Hut von hinten oder von der Seite, im Shop, in der Garage und in der Kiste sind nicht einzeln angesehen (dort läuft derselbe `mkHat`). `npm run test:dienst` und `npm run test:maus` sind nicht nötig (Online-Teil, Maus und Esc nicht verändert).
  Liga-Kisten: nur im Testbrowser angesehen, nicht auf einem echten Handy; ein echter Wochenwechsel mit echten Mitspielern ist nicht nachgestellt (der Test spielt ihn mit einem vorbereiteten Spielstand der Vorwoche nach).

## 0.48.1-beta – Feste Dinge: Man läuft auf keiner Karte mehr durch Wände und Gegenstände

**Anlass:** Kaliber96: „kannst du anpassen, dass man auf jeder Map nicht durch irgendwelche Objekte oder so gehen kann“.
Welche Stelle gemeint war, stand nicht dabei – darum habe ich alle 24 Kartenpläne ausgemessen (Gegenstände und Bewegung) und alles behoben, was dabei auffiel.

**Was gemessen wurde (vorher)**
- *Sichtbare Gegenstände ohne feste Fläche:* Für jede Karte wurden alle sichtbaren Netze auf ein Raster von 20 cm gelegt und mit den festen Flächen verglichen (Abstand der Spielfigur eingerechnet, nur Dinge ab 40 cm Höhe).
  Ergebnis: Auf 23 der 24 Pläne ist alles Sichtbare schon fest. Nur im Blechbunker (Zombies) standen 20 kleine Gegenstände (Bänke, Stühle, Pfosten, 10 bis 70 cm breit, 42 bis 101 cm hoch) ohne feste Fläche.
- *Durchtunneln:* Ein Lauftest mit der echten Kollision (viele Startpunkte, 16 Richtungen, Tempo 360/700/1200/2400 cm/s, 30 Bildschritte je Lauf) fand auf 14 von 24 Plänen Fälle (insgesamt 8.742 von 4.390.317 Läufen), in denen die Mitte der Figur in einer Wand, einem Haus oder einer Kiste landete
  (Raketenfeld 2.644 und 2.697, Blechbunker 2.320, Großstadt 170, Mondbasis 159, Wüstenfort 158, Atomsiedlung 140 … je Plan).
  Das passiert bei hohem Tempo (Stoß, Admin-Tempo, niedrige Bildrate: ein Bildschritt war dann länger als die Wand dick) und an Flächen, die an den Rand der Arena stoßen. Bei normalem Lauftempo (bis 700 cm/s) steckte die Figur höchstens 4–7 cm in einer Wand,
  an einer schmalen Lücke auf der Atomsiedlung bis 19 cm.

**Was sich ändert**
- Bewegung in Teilschritten: Jede Bewegung wird in Schritte von höchstens 10 cm zerlegt, jeder mit eigener Kollision (`moveSolid`) – für Spieler, Bots, die Vorhersage beim Online-Gast und Zombies. Bei normalem Tempo ist das ein Schritt wie vorher.
- Die Kollision (`collide`) schiebt die Figur nach der Seite heraus, von der sie kam, und räumt in bis zu vier Durchgängen auf (Ecken, Rand der Arena, zwei Flächen nebeneinander).
- Engstellen unter 44 cm (schmaler als die Figur) zwischen zwei Flächen sind dicht: Großstadt 2, Atomsiedlung 4, Blechbunker 3 – dort quetschte sich die Figur vorher halb in die Wand. Wer höher steht als beide Flächen (Kisten, Türme), kommt wie vorher darüber.
- Blechbunker: die 20 kleinen Gegenstände haben feste Flächen (`ZMX`, kommen mit `zmDoorsReset` in die Karte). Sie blocken nur das Laufen – nicht Kugeln und nicht die Sicht (wie bisher), damit sich Dekoration und Zufallswerte beim Aufbau der Karte nicht ändern.
- Danach: 0 Fälle auf allen 24 Plänen. Gemessen mit einem schärferen Lauftest (Tempo 270 bis 4800 cm/s, Raster 90/120/150 cm, 4.504.920 Läufe zu je 30 Bildschritten). Vorher und nachher waren nicht dieselbe Messung (anderes Raster, anderes Tempo);
  vorher waren es mit Raster 60 cm und Tempo 360 bis 2400 cm/s 4.390.317 Läufe mit 8.742 Fällen. Den sauberen Vergleich liefert die Gegenprobe im neuen Test (`tests/feste-dinge.js`, Abschnitt 5): Mit der alten Kollision reißt derselbe harte Stoß die Figur durch die Wand, auf der Mondbasis findet der Lauftest 50 Fälle.

**Nicht geändert / nicht gemessen**
- Kugeln, Granaten und Sicht laufen wie vorher (sie hatten ihre eigene Wandprüfung, 0.29/0.30).
- Teleport-Sprung (misst alle 25 cm), Zombies beim Klettern durch Fenster und Raketenkrieg-Gebäude, die erst im Match entstehen (`rkWallAdd`), sind nicht Teil der Messung; im Raketenkrieg gilt die Kollision der Basen wie vorher.
- Eine einzelne Stelle, die Kaliber96 gesehen hat, kann ich so nicht nachstellen: Wer eine Karte und eine Stelle nennt, bekommt sie geprüft.

**Geprüft**
- Voller Testlauf (`npm test`, jetzt 38 Testdateien, 106 Minuten, 1.749 Einzelprüfungen bestanden): 37 Dateien ohne Fehler. Eine Prüfung in `tests/granate.js` fiel einmal durch („Eigene Granate trifft einen selbst schwächer“: die Granate war nach 30 s noch in der Liste, der Schaden war angekommen).
- Dem bin ich nachgegangen: `granate.js` einzeln wiederholt – mit der neuen Fassung 1 von 2 Läufen durchgefallen (an derselben Stelle, anders: die Granate war schon vor dem Sprung zu ihr geknallt), danach 4 von 4 bestanden mit einer Kopie des Tests, die Zustand und Schaden mit ausgibt (Schaden jedes Mal 24,5 von 70 = 35 %, Figur wird vom Knall um 40 bis 50 cm geschoben);
  mit der alten Fassung (0.48.0) 1 von 3 durchgefallen (der zweite Wurf wurde verschluckt). Die Prüfung wackelt also auch ohne meine Änderung: Sie wartet feste Zeiten auf der Uhr, die Spielzeit läuft auf dem Testrechner aber langsamer.
  Ich habe sie an drei Stellen robuster gemacht: Sie wartet jetzt auf den Zustand „Wurf wieder möglich“ statt 900 ms, hält die Zündzeit beim Messen lang (30 s statt 3,5 s) und kürzt sie erst nach dem Sprung zur Granate, und die Flugbahn zählt auch, wenn bei wenigen Bildern das erste Bild schon im Steigflug liegt (höchster Punkt ab 85 cm).
  Danach 5 von 5 Läufen bestanden (davor mit nur den ersten beiden Änderungen 3 von 4: ein Lauf fiel an der Flugbahn-Prüfung durch). Ganz ausschließen kann ich ein Wackeln dieser Datei nicht. Die übrigen 37 Dateien waren beim vollen Lauf ohne Fehler; die gehärtete `granate.js` lief nur einzeln, nicht noch einmal im vollen Lauf (das Spiel selbst blieb dabei unverändert).
- Neu: `tests/feste-dinge.js` (15 Prüfungen, rund 80 s, in `npm test` aufgenommen): Lauftest auf allen 24 Plänen mit der echten Kollision (1.410.150 Schritte, Tempo 270 bis 4800 cm/s): nirgends landet die Mitte der Figur in einer festen Fläche, nirgends steckt sie mehr als 8 cm in einer Wand;
  alle Engstellen unter 44 cm sind gefüllt; die 20 Gegenstände im Blechbunker sind fest und nur beim Laufen; ein harter Stoß (6000 cm/s) gegen die erste Wand der Werkhalle geht nicht hindurch; Gegenprobe mit der alten Kollision: dieselbe Lage reißt die Figur durch die Wand, auf der Mondbasis findet der Lauftest 50 Fälle.
- Die bestehenden Tests für Bewegung, Bots, Zombies, Raketenkrieg und Online (auch mit mehreren Spielern) liefen im vollen Lauf ohne Fehler durch.
- **Nicht getestet:** echte Handys und PCs (nur der Testbrowser, ohne Grafikkarte), wie sich die neue Bewegung im Spiel „anfühlt“ (Hängenbleiben an Ecken, weiches Entlangrutschen an Wänden) – das merkt man nur beim Spielen, und die Stelle, die Kaliber96 gemeint hat, ist nicht bekannt, ob sie damit behoben ist.
  `npm run test:dienst` und `npm run test:maus` sind nicht gelaufen (der Vermittlungsdienst und die Maus-/Esc-Steuerung sind nicht verändert; die Bewegung des Online-Gasts läuft aber über die Vorhersage, die ich angefasst habe – sie ist in `online.js`, `zombies-online.js`, `raketen-online.js` und `sechs.js` geprüft).

## 0.48.0-beta – Roboter: Sockel, Schweber, Füße, Hände, Schulterschalen, Gürtel, Kamm und Antenne aus Blender

**Anlass:** Kaliber96: „mach weiter bis alles 3D gerendert ist“ – nach den Raketen (0.47) sind die Roboter selbst dran. Der Roboter hat einen Kugelkörper mit Skin und Gesicht, dazu Hüte, Waffe und Skin-Ausstattung;
hier kommen die festen Anbauteile aus Blender, die 28 Hüte folgen später (0.49).

**Was sich ändert**
- Sockel (Schwebeplatte mit Lüftungsschlitzen und Schrauben), Leuchtband, Stiefel, Hände (mit Daumen, Fingern und Manschette), Schulterschalen (mit Zierring am Rand, zwei erhabenen Ringen, drei Nieten und Stachel),
  Gürtel (mit Nieten und Bauchplatte mit Rillen), Kamm und Antenne sind jetzt in Blender modelliert statt aus Kugeln, Zylindern und Quadern.
  Größe und Lage sind wie vorher: der ganze Roboter weicht in Breite, Höhe und Tiefe höchstens 5 cm ab, Hitbox und Bewegung ändern sich nicht.
- Das Leuchtband in Teamfarbe sitzt jetzt in einer Rille im Sockel und leuchtet als Reihe von zwölf Segmenten (vorher ein glatter Ring). Es pulsiert wie bisher; die Antennenspitze bleibt ein Pfeil und pulsiert wie bisher.
- Die Teile benutzen die vorhandenen Materialien des Spiels (dunkel, Zierfarbe, Panzerung je Skin/Weste, Stahl, Skin-Material). Es gibt keine neuen Materialien und keine neuen Grafik-Programme.
  Die Hände tragen weiter den Skin des Roboters (auch die animierten Skins), jetzt mit von oben aufgemalter Struktur.
- Alle Teile zusammen haben rund 3.900 Dreiecke; sie werden geteilt, ein weiterer Roboter kostet keinen zusätzlichen Grafikspeicher. Ein ganzer Roboter hat ungefähr so viele Dreiecke und Zeichenaufrufe wie vorher.
- Fehlt der Datenblock oder ein Teil, baut das Spiel den Roboter wie vor 0.48 (ohne Fehlermeldung).
- Die Spieldatei wächst um rund 95 KB (5,40 → 5,49 MB); die Obergrenze in den Tests bleibt bei 5,6 MB.
- Die Details sieht man vor allem von nahem (Garage, Arsenal, Siegerehrung); im Match aus der Ferne wirkt der Roboter wie vorher.

**Geprüft**
- Voller Testlauf (`npm test`, alle 37 Testdateien, 105 Minuten, 1.739 Einzelprüfungen bestanden): 36 Dateien ohne Fehler. Eine Prüfung in `tests/aufsatzkamera.js` fiel einmal knapp durch:
  Die Waffe im Arsenal drehte sich in einer halben Sekunde um 0,099 statt um mehr als 0,1 (wie schnell sie sich dreht, hängt von der Bildrate des Testrechners ab).
  Danach zweimal einzeln wiederholt, mit der alten und mit der angepassten Prüfung: jedes Mal alle 34 Prüfungen bestanden. Die Prüfung wartet jetzt bis zu fünf Sekunden auf die Drehung, statt fest eine halbe Sekunde.
- Neu: `tests/robotermodelle.js` (29 Prüfungen): Teile gültig und geteilt, Maße und Lage gegen die alten Formen (höchstens 5 cm daneben), keine neuen Materialien und keine neuen Grafik-Programme,
  kein Leck im Grafikspeicher (47 Roboter bauen und aufräumen, zweimal), Animationen und acht Tänze, Rückfall ohne Datenblock.
- Nicht geprüft: wie es auf echten Handys und PCs aussieht und läuft (der Testbrowser rechnet ohne Grafikkarte). `test:dienst` und `test:maus` sind nicht gelaufen, weil sich am Online-Teil und an Maus/Esc nichts geändert hat.

## 0.47.0-beta – Raketenkrieg: alle neun Raketen aus Blender

**Anlass:** Kaliber96: „weiter mit Blender“ (offen waren Karten, Raketen und Roboter-Körper; die Raketen sind dran).

**Was sich ändert**
- Alle neun Raketen im Raketenkrieg sind jetzt in Blender modelliert statt aus einem einfachen Drehkörper mit flachen Flossen: Spatz, Hammer, Schwarm, EMP, Titan, Tarnkappe, Robo-Kapsel, Inferno und Schrott-Magnet.
  Maße, Länge und Lage sind wie vorher (Düse hinten, Spitze vorn, Mitte im Ursprung), Trefferzone, Flug und Flamme ändern sich nicht.
- Neue Einzelheiten, die man vor allem von nahem sieht: abgeschrägte Spitzen mit Sonde, Kabelschächte, Haltebügel und Bänder, Warnstreifen und Schachbrett, vier kleine Steuerdüsen an Hammer und Titan, zwei Warnlampen am Titan,
  Luken mit Fenster an der Robo-Kapsel, Brenner mit Gitterstäben am Inferno, Schienen am EMP und ein Hufeisen-Magnet vorn am Schrott-Magnet. Die Düsen haben einen Wulst am Rand.
- Schattierung in Ritzen und Ecken ist in Blender vorberechnet (wie bei Kisten und Waffen). Die Teamfarbe sitzt an Bändern und Flossen; EMP, Inferno und Magnet leuchten an den bekannten Stellen.
- Jede Rakete hat zwischen 396 und 1.644 Dreiecke (alle neun zusammen 9.100); die Formen werden geteilt, eine weitere Rakete im Match kostet keinen zusätzlichen Grafikspeicher.
- Fehlt der Datenblock oder ist er defekt, zeichnet das Spiel die Raketen wie vor 0.47 (Drehkörper mit Flossen) – ohne Fehlermeldung.
- Die Spieldatei wird trotz der neuen Formen kleiner (5,48 → 5,40 MB): Der Datenblock für Kisten, Waffen und Raketen lässt jetzt die Bildpunkt-Felder weg, die überall null sind (280 KB), das Spiel füllt sie beim Laden mit null.

**Geprüft**
- `tests/raketenmodelle.js` (neu): alle neun Raketen aus dem Datenblock – Länge, Lage und Breite wie vorher, Teamfarbe nur an den vorgesehenen Teilen, Leuchtteile nur bei EMP, Inferno und Magnet, Leuchtpunkte und Flamme unverändert;
  keine Rakete braucht mitten im Match ein neues Grafik-Programm, 40 weitere Raketen brauchen keinen zusätzlichen Grafikspeicher; ohne Datenblock bauen sich alle neun wie vor 0.47 (zwei Netze, ohne Fehlermeldung).
- `npm test`: alle 36 Testdateien bestanden (kein einziger Fehlschlag), darunter `raketen.js`, `raketen-online.js`, `feinschliff.js` (Grafik-Programme), `speicher.js`, `kistenmodelle.js`, `grafik.js`, `skins.js` und `waffen.js`.
- Vorher angesehen: Vorschaubilder aus Blender und Fotos der Raketen aus dem Spiel (Testbrowser ohne Grafikkarte).
- Nicht geprüft: echte Handys und PCs, also auch nicht, wie flüssig es mit vielen Raketen auf schwachen Geräten läuft (der Testbrowser rechnet ohne Grafikkarte). `test:dienst` und `test:maus` nicht nötig (Online-Teil, Maus und Esc unverändert).

## 0.46.0-beta – Arsenal: Kamera fährt zum gewählten Aufsatz; Angebotspreise passen aufs kleinste Handy

**Anlass:** Versprochen für 0.46 („Arsenal: Kamera fährt zum gewählten Aufsatz – Visier, Lauf/Mündung, Magazin, Griff“).

**Was sich ändert**
- Im Arsenal, Reiter **„Aufsätze“**: Tippt man einen Aufsatz an, fährt die Kamera weich nah an die Stelle, an der er sitzt – Visier oben, Lauf/Mündung vorne, Magazin unten, Griff unten vorn.
  Die Waffe hört auf, sich selbst zu drehen, und wendet die passende Seite zur Kamera (Visier leicht von hinten oben, Mündung schräg von vorn, Magazin und Griff von der Seite und etwas von unten).
- Ein anderer Aufsatz am selben Platz: Die Waffe bleibt in ihrer Drehung (vorher sprang sie bei jedem neuen Aufsatz in die Ausgangsdrehung zurück und drehte sich ein Stück).
- Ziehen dreht die Waffe weiterhin von Hand; danach bleibt sie so stehen, bis man einen anderen Platz wählt.
- Zurück zu „Waffen“, „Panzer“ oder „Spezial“, eine andere Waffe wählen oder das Arsenal schließen: Die Kamera fährt zurück bzw. steht beim nächsten Öffnen wieder in der Grundstellung.
- Am PC steht der Aufsatz in der Mitte der Fläche neben dem Kasten, hochkant am Handy in der Mitte über dem Kasten.

- **Shop, Angebote:** Der alte, durchgestrichene Preis steht jetzt klein über dem grünen Preisschild statt im Schild daneben. Vorher passte beides zusammen am kleinsten Handy nicht in die Karte, wenn die Preise lang sind (z. B. 45.000 → 36.000). Fotos klein, PC und hochkant angesehen.

**Geprüft**
- `tests/aufsatzkamera.js` (neu, 34 Prüfungen, PC 1280×720 und Handy hochkant 390×780): alle acht Arsenal-Waffen außer Blaster × Visier, Lauf, Magazin, Griff – der Aufsatz steht nah in der Mitte der freien Fläche, die Kamera ist näher dran, die Waffe steht still;
  keine Sprungdrehung bei anderem Aufsatz am selben Platz; Ziehen mit der Maus dreht von Hand und bleibt; Rückfahrt bei „Waffen“ und „Panzer“; Schließen und neu Öffnen beginnt in der Grundstellung, der Shop danach auch; Blaster ohne Fahrt; keine Fehlermeldungen.
  Der erste Lauf mit festen Wartezeiten schlug am PC elfmal fehl – nicht wegen falscher Lage, sondern weil der Testbrowser ohne Grafikkarte langsam rechnet und die Fahrt nach 1,6 s noch nicht fertig war. Der Test wartet seitdem, bis die Kamera angekommen ist.
- Fotos angesehen (PC und hochkant): M4A1, Glock, Pump-Schrotflinte, Scharfschützengewehr mit allen vier Plätzen; erster Abstand war zu nah (nur das Teil im Bild), danach weiter weg gestellt.
- Vor dem Veröffentlichen gefunden und behoben: Schloss man das Arsenal, während die Kamera nah dran war, hätte das nächste Öffnen kurz nah am alten Teil begonnen (der Reiter bleibt gemerkt). Jetzt setzen Öffnen und Schließen die Kamera zurück.
- `npm test` (35 Dateien): 34 bestanden. `shop.js` schlug fehl: „Kein Text ragt aus seiner Kachel“ – am kleinsten Handy (568×320) ragte bei einem der heutigen Angebote der durchgestrichene alte Preis aus der Karte („45.000“ neben „36.000“ im selben Schild).
  Das liegt nicht an der Kamerafahrt: Die Angebote wechseln täglich, und 0.45.2 scheitert heute genauso (mit der alten Spieldatei nachgeprüft). Behoben (siehe unten); danach `shop.js` und `altgeraete.js` erneut gelaufen und bestanden.
- Nicht geprüft: echte Handys und PCs; Ziehen mit dem Finger auf einem echten Touchscreen (im Testbrowser nur mit der Maus). `test:dienst` und `test:maus` nicht nötig (Online-Teil, Maus-Fangen und Esc unverändert).
- Aufgefallen, nicht geändert (die Nahansicht macht es jetzt sichtbar): Der Vordergriff an der Glock hängt unter dem Lauf etwas in der Luft; die Pump-Schrotflinte bekommt mit „Trommelmagazin“ eine Trommel unter das Gehäuse, obwohl sie sonst kein sichtbares Magazin hat (andere Waffen nicht einzeln darauf angesehen).

## 0.45.2-beta – Wochenaufgaben und neuer Intro-Film mit Wiese, Bergen und Wasser

**Anlass:** Kaliber96: „Mach noch weekly quest die länger dauern für mehr Cash“ und „kannst weiter machen mit Blender“ (der Intro-Film mit Landschaft war seit 0.43.1 vorbereitet).

**Was sich ändert**
- **Wochenaufgaben im Blech-Pass**, unter den Tagesaufgaben (gelb umrandet, Überschrift „Wochenaufgaben“): jede Woche drei Stück – eine leichte, eine mittlere, eine schwere –, neu jeden **Montag um 0 Uhr**.
  18 Aufgaben im Wechsel (5 leicht, 6 mittel, 7 schwer), keine zwei Wochen hintereinander, nie zweimal dieselbe Zählart in einer Woche.
  Beispiele: „Spiele 15 Matches“, „Erledige 300 Gegner“, „Mache 80.000 Schaden“, „Gewinne 20 Matches“, „Gewinne 5 Matches gegen schwere Bots“.
- **Belohnung deutlich höher als bei Tagesaufgaben** (die geben 30–130 Coins): leicht etwa 500–600 Coins (teils mit Juwelen oder Kiste) und 1.000 Pass-Punkte, mittel etwa 1.000–1.200 Coins (teils mit Juwelen) und 2.000 Pass-Punkte,
  schwer etwa 2.000–2.500 Coins (teils mit Juwelen oder Kiste) und 3.500 Pass-Punkte. Alle drei zusammen etwa 4.000 Coins plus Juwelen/Kisten und eine Handvoll Pass-Stufen pro Woche.
- Die Auszahlung kommt wie bei den Tagesaufgaben am Matchende; der Ergebnisbildschirm nennt die geschaffte Wochenaufgabe („Woche: …“) mit Belohnung. Alte Abschüsse und Siege zählen nicht – gezählt wird ab Wochenbeginn bzw. ab dem ersten Öffnen der Woche.
- Deutsch und Englisch.
- **Neuer Intro-Film (PC, Querformat):** Die Arena steht jetzt auf einer Wiese mit Bergen, Wasser und Bäumen im Hintergrund, bei Tageslicht – statt in einer dunklen Halle. Der Ablauf ist gleich (6,5 s, gleiche Schnitte, Blitz und Schriftzug zur selben Zeit).
  Der Film ist etwa 0,3 MB größer (1,2 MB; etwas stärker gepackt als bisher – Stufe 28 statt 27 –, damit die Spiel-Datei unter 5,6 MB bleibt; mit bloßem Auge kaum ein Unterschied, gemessen 42,6 statt 43,1 dB). Der Untertitel unter dem Schriftzug ist am hellen Himmel kräftiger umrandet.
  Auf dem Handy hochkant läuft wie bisher das 3D-Intro, nicht der Film.

**Geprüft**
- `tests/wochen.js` (neu, 30 Prüfungen): Aufgabenliste (Anzahl je Stufe, Belohnung steigt, jede Wochenaufgabe ist mehr als dreimal so viel wert wie die beste Tagesaufgabe, jede Zählart gibt es auch bei den Tagesaufgaben),
  Wechsel über 600 Wochen (immer drei, nie zweimal dieselbe Zählart, nie zwei Wochen hintereinander, jede kommt dran, Wechsel Montag 0 Uhr), Zählung ab Wochenbeginn, Belohnung genau einmal, neue Woche setzt zurück,
  Spielstand-Code behält den Stand, Spielstand ohne Wochenaufgaben (vor 0.45.2) läuft, echtes Matchende zahlt aus und zeigt es, Anzeige im Pass (Deutsch und Englisch, ohne deutsche Reste in Englisch).
- Film: Kontaktbogen und Einzelbilder angesehen; Helligkeit von Blitz (Bild 98–101) und Ausblendung am Ende stimmt mit dem alten Film überein; Standbild mit Schriftzug am PC als Foto angesehen.
- `tests/kistenmodelle.js` schlug im ersten Gesamttest fehl: Spiel-Datei 5,65 MB, Grenze 5,6 MB. Film darum etwas stärker gepackt (siehe oben), jetzt 5,47 MB – die Grenze blieb.
- `tests/intro.js`: die Prüfung „Standbild nicht schwarz, nicht weiß“ hatte eine Obergrenze für die Helligkeit, die zur dunklen Halle passte (unter 120). Mit dem Tagfilm liegt das Standbild bei etwa 200; Grenze auf 225 gesetzt – die Prüfung bleibt gegen Schwarz und gegen Weiß bestehen.
- `tests/modi.js` schlug im ersten Gesamttest fehl: „Blech-Pass Handy hochkant 360×640: Leiste und ‚Alles abholen‘ ganz im Bild (nach Wischen)“ – die Wochenaufgaben schoben die Leiste nach unten.
  Behoben, indem die Wochenaufgaben hochkant unter „Alles abholen“ stehen (Fotos hochkant, PC und Handy quer angesehen; quer und am PC stehen sie wie die Tagesaufgaben in der linken Spalte, die scrollt).
- `npm test` (34 Dateien): 32 im ersten Lauf bestanden; `modi.js` und `kistenmodelle.js` nach den beiden Änderungen oben bestanden. Danach erneut gelaufen und bestanden: `modi` (138), `kistenmodelle` (46), `intro` (61), `wochen` (30), `fortschritt` (56), `meister` (55).
  `test:dienst` und `test:maus` nicht nötig (Online-Teil, Maus und Esc unverändert).
- Nicht geprüft: echte Handys und PCs (Aussehen des Wochenaufgaben-Bereichs im Pass auf kleinen Fenstern, Film auf schwachen Geräten); ob die Belohnungen sich über Wochen gut anfühlen (Zahlen sind eine Schätzung im Verhältnis zu Tagesaufgaben und Matches).
  Der kleine Testfilm `tests/intro-test.webm` ist unverändert (er prüft nur den Ablauf, nicht das Aussehen).

## 0.45.1-beta – Roboter-Skins für jede Prestige-Stufe

**Anlass:** Kaliber96: „Mach aber auch Skins für Prestige usw.“ Waffenskins gab es schon für jede Prestige-Stufe (0.45), Roboter-Skins nicht.

**Was sich ändert**
- **Jede Prestige-Stufe bringt einen eigenen Roboter-Skin**, den es nur so gibt: Bronzeveteran (1), Silberwache (2), Goldritter (3), Smaragdgarde (4), Saphirkern (5), Amethystmantel (6),
  Rubinfürst (7), Zwielicht (8), Frostkaiser (9), Ewige Legende (10). Jeder hat seine Stufenfarbe, ein eigenes Muster, ein Wappen mit Stern und so viele kleine Sterne wie die Stufe.
  Ab Stufe 5 leuchten die Muster, ab Stufe 7 pulsieren sie.
- Wer eine Stufe schon erreicht hat, bekommt ihre Skins gleich beim nächsten Start.
- Die Prestige-Karte (über der Liste der Ränge) und das Fenster „Prestige erreicht“ nennen den Skin als Belohnung.
- Nicht im Shop, nicht in Kisten, im Tagesshop, bei Geschenken oder an Bots.
- Jeder dieser Skins hat eigene Anbauteile am Roboter, wie die übrigen Skins auch: Schulterplatten und Gürtel mit Nieten (je Stufe eine mehr) und ein Kopfschmuck –
  Hörner (1), Federflügel (2), Krone mit Edelstein (3), Blätterkranz (4), kreisende Kristalle (5), Kristallgruppe (6), Teufelshörner mit Glut (7), Heiligenschein (8), Eiskrone (9), zwei Ringe mit kreisenden Sternen (10).

**Geprüft**
- `tests/meister.js` Abschnitt 7 (neu, 10 Prüfungen): jede Stufe hat ihren Skin, nur als Belohnung und ohne Preis; Spielstand mit Prestige 3 hat die ersten drei gleich, Prestige 4 bringt den vierten;
  Prestige-Karte und -Fenster nennen ihn (deutsch und englisch); nie im Shop, in 600 Kisten, im Tagesshop, bei Geschenken oder an 600 Bots. Mit 0.45.0 schlagen 5 dieser 10 fehl.
- `npm test`: erster Lauf hielt in `run.js` an („Tagesbonus bleibt nach Neuladen gespeichert“ – beim zweiten Lauf bestanden; Ursache nicht geklärt, vermutlich Zeitverschiebung auf dem ausgelasteten Rechner).
  Danach alle übrigen 32 Dateien: bis auf `skins.js` bestanden. Dort fehlten den neuen Skins die Anbauteile (Prüfung „jeder Skin hat eigene Anbauteile“) – eingebaut, nicht die Prüfung gelockert.
- Nach dem Einbau der Anbauteile erneut gelaufen und bestanden: `skins`, `speicher`, `waffen`, `grafik`, `shop`, `anzeige`, `altgeraete`, `meister`. Die übrigen Dateien liefen vor diesem Einbau (die Änderung betrifft nur den Bau der Roboter-Skins).
- Fotos der zehn Skins im Ausstellungsraum angesehen (Aussehen prüft kein Test).
- Nicht geprüft: echte Handys und PCs; Aussehen im Spiel (Match) von Mitspielern online; `test:dienst` nicht nötig (Online-Teil unverändert).

## 0.45.0-beta – Waffen-Meisterschaft, Waffenskins je Waffe, Belohnungen nach Level 50 und für jede Prestige-Stufe

**Anlass:** Kaliber96 wünscht sich „für jede Waffe alle Waffenskins […] immer nur für eine Waffe, z. B. den legendären Waffenskin Holo nur für die Glock […] mehr aus den Kisten“.
Dazu die Prüfung „ob alles schön im Progression-Loop-Style gebaut ist“: Nach Level 50 gab es keine Freischaltungen mehr, nach Gesamtlevel 250 keine neuen Ränge,
Prestige-Skins nur bei Stufe 1, 3, 5 und 10, und die Abschüsse je Waffe (seit 0.44 gezählt) brachten nichts. Kaliber96: „Ja mach weiter“.

**Was sich ändert**
- **Waffenskins je Waffe:** Waffenskins aus dem Shop, aus Kisten und aus dem Tagesshop gelten ab jetzt nur für eine Waffe („Holo · Glock“). Dafür kostet ein Waffenskin im Shop nur noch etwa ein Drittel,
  und Kisten geben ihn bevorzugt für Waffen, die man schon besitzt. Im Shop und im Inventar wählt man im Reiter „Waffenskins“ über der Liste die Waffe; jede Waffe trägt ihren eigenen Skin.
  **Alles, was man schon hat, bleibt für alle Waffen gültig** (Kachel „Alle Waffen“), ebenso Pass-, Prestige- und Level-Skins.
  Mitspieler sehen online den Skin, den man für die gerade gehaltene Waffe gewählt hat.
- **Waffen-Meisterschaft:** Jede Waffe (außer den Gun-Game-Waffen) steigt mit ihren Abschüssen auf – Stufe 1 bei 25 Abschüssen (250 Coins), Bronze bei 75, Silber bei 150, Gold bei 300, Diamant bei 500 Abschüssen
  und 100 Kopfschüssen (50 Juwelen). Bronze bis Diamant bringen je einen Waffenskin nur für diese Waffe („Meister-Bronze“ … „Meister-Diamant“). Wer alle Waffen auf Diamant bringt, bekommt „Dunkle Materie“ für alle Waffen.
  Im Zombie-Modus zählt ein Abschuss ein Viertel (dort gibt es viel mehr davon). Abschüsse aus 0.44 zählen mit: Wer schon viel gespielt hat, bekommt die Stufen gleich beim ersten Start (Meldung im Menü).
  Zu sehen im Arsenal (Stufe und Abschüsse bis zur nächsten Stufe auf jeder Waffe, darunter ein Balken), im Ergebnisbildschirm und unter „Als Nächstes“.
- **Nach Level 50 geht es weiter:** Level 60, 70, 80, 90 und 100 bringen je einen Waffenskin für alle Waffen (Kobaltschliff, Smaragdader, Glutkern, Sturmgold, Hundertschuss). Wer schon so weit ist, bekommt sie gleich.
- **Jede Prestige-Stufe hat ihren eigenen Waffenskin:** neu Silberfalke (2), Smaragdschild (4), Amethystkrone (6), Karmesinglut (7), Nachtschatten (8), Gletscherglanz (9). Wer die Stufe schon hat, bekommt ihn gleich.
- „Als Nächstes“ zeigt eine Freischaltung, die in höchstens 5 Level ansteht; sonst steht dort die Meisterschaft der ausgerüsteten Waffe.

**Nicht geändert / Grenzen**
- Die Kamera im Arsenal, die zum gewählten Aufsatz fährt (Wunsch von Kaliber96), kommt mit 0.46.
- Gerät A noch mit 0.44 und Gerät B schon mit 0.45: Werden beide abgeglichen, kann für die Meisterschaft ein Teil der Abschüsse von Gerät A fehlen (seltener Sonderfall, nichts geht verloren außer diesem Zählerstand).
- Im Reiter „Waffenskins“ zeigen die Kacheln „Alle Waffen“ ihr Vorschaubild an einer Beispielwaffe, nicht an der gewählten.

**Geprüft**
- Neu: `tests/meister.js` (aufgenommen in `npm test`, 45 Prüfungen): Start mit einem Spielstand aus 0.44 (Stufen, Skins und Coins sofort, Meldung erst im Menü, nichts doppelt), Arsenal und „Als Nächstes“,
  Stufen nach einem Match (Gold, Diamant erst mit 100 Kopfschüssen, Zombies ein Viertel, „Dunkle Materie“ genau einmal, Ergebnisbildschirm), Waffenskins je Waffe (Auswahl, Mitspieler, Daten übers Netz,
  Spielstand-Code, Abgleich zweier Geräte), Shop (Preis ein Drittel, Kauf gilt nur für die gewählte Waffe, Kisten geben nur Skins für eine Waffe und nie Meister-, Level- oder Prestige-Skins),
  Titan-Kiste im Shop („Du hast x von 10“ zählt Skins für eine Waffe mit), Level- und Prestige-Skins, Englisch. Mit 0.44 kommen 42 davon zur Ausführung, 31 schlagen fehl; mit 0.45 keine.
- `tests/controller.js` Abschnitt 9 (neu, 3 Prüfungen): Mit dem Steuerkreuz erreicht man die Waffenauswahl im Shop, A wählt die Waffe, der Rahmen bleibt auf ihr. Vor der Korrektur sprang der Rahmen nach A
  zurück nach oben (1 der 3 Prüfungen schlug fehl).
- `tests/belohnung.js` angepasst: Waffenskins aus Kisten tragen jetzt die Waffe in ihrer Nummer; der Test rechnet sie zurück, bevor er nachsieht, ob ein Teil nur aus der Titan-Kiste kommt.
  Dabei gefunden und behoben: Der Zähler „Du hast x von 10“ der Titan-Kiste zählte Titan-Waffenskins nicht mit, die nur einer Waffe gehören.
- `npm test`: alle 33 Testdateien bestanden. Nach den beiden letzten kleinen Korrekturen (Titan-Zähler, Controller-Rahmen) liefen die Tests für Shop und Skins noch einmal auf dem Endstand (`meister`, `shop`, `skins`, `belohnung`, `controller`) – bestanden.
- `npm run test:dienst` (echter Vermittlungsdienst: Freunde, Lobby, Beitritt, öffentliche Liste): bestanden.
- Nicht geprüft: echte Handys und PCs; ein Online-Match zweier Browser, in dem man den Skin je Waffe des anderen wirklich sieht (geprüft sind die Daten, die dafür übers Netz gehen,
  und wie das Spiel sie liest); der Umweg-Server (aus der Cloud nicht erreichbar).

## 0.44.0-beta – Fortschritt: Kopfschüsse, Serien, Prestige und neuer Ergebnisbildschirm; Shop repariert; Handy drehen

**Anlass:** Kaliber96 wünscht sich ein Fortschrittssystem wie in großen Shootern: Level 1–100+, XP-Bonus für Abschüsse, Kopfschüsse, kritische Treffer, Überleben und schwerere Runden,
sichtbarer Balken nach jeder Runde, Belohnungen beim Aufstieg, Meilensteine, Prestige nach dem Höchstlevel, ein hochwertiger Ergebnisbildschirm – „sauberes Speichern, keine doppelten Belohnungen“.
Waffen-Meisterschaft und Missionen folgen in den nächsten Versionen (0.45 und 0.46).
Außerdem meldet Kaliber96: „Der Shop ist zum Teil verbuggt, der wird zum Teil verschoben angezeigt oder manche Icons werden gar nicht angezeigt oder man sieht die Juwelen nicht auf dem Untergrund.“
Und mit einem Foto vom Android-Handy (quer, Arsenal „Aufsätze für LMG“): „Ich sehe die Waffe mit Aufsatz gar nicht. […] ein bisschen an die Seite, damit ich die Aufsätze auch sehe.“

**Was sich ändert**
- **Das Spiel zählt mehr mit:** Kopfschüsse (Abschüsse mit Kopftreffer), kritische Treffer, die laufende und die beste Serie (Abschüsse, ohne selbst zu sterben) und je Waffe Abschüsse, Kopfschüsse und Schaden –
  auch online als Gast und im Zombie-Modus. Granaten, Fähigkeiten, Geschütze und Explosionen zählen nicht für die Waffe.
- **Neue XP-Posten:** Kopfschüsse (15 XP, Zombies 4), Runden ohne Schaden in Klassik (25 XP), beste Serie ab 3 Abschüssen (20 XP je weiterem Abschuss, höchstens 200).
  Zombie-Runden bringen jetzt mehr, je weiter man kommt (Runde 10: 460 XP statt 450, Runde 20: 1.120 statt 900, Runde 30: 1.980 statt 1.350).
  Ein typisches Match bringt so etwa 10–17 % mehr XP als vorher.
- **Level 1–100, danach Prestige (bis Prestige 10):** Bei Level 100 erscheint im Fortschritt-Fenster (Tippen auf den eigenen Rang im Menü) der Knopf „Starte Prestige“ (zweimal tippen).
  Das Level beginnt wieder bei 1. Rang, Freischaltungen, Coins und Skins bleiben – Rang, Arsenal, Daily-Code und Erfolge zählen nach dem Gesamtlevel (Prestige × 100 + Level).
  Ränge über Level 100 (ab „Prestige 1 · Level 25“) erreicht man also nur noch über Prestige.
  Belohnung je Prestige-Stufe (genau einmal): 50 Juwelen (Prestige 10: 200) und eine Mega-Kiste; bei Prestige 1, 3, 5 und 10 zusätzlich ein Waffenskin, den es nur so gibt
  (Veteranenstahl, Rubinglanz, Platinkrone, Prestige-Legende). Prestige-Abzeichen auf der Spielerkarte im Menü, im Ergebnis und im eigenen Prestige-Fenster mit Fanfare.
- **Level 100 ist die Obergrenze je Durchgang:** XP darüber werden zu Coins (kein Ansparen fürs nächste Prestige).
- **Meilensteine:** alle 10 Level eine Große Kiste, Level 25, 50 und 75 eine Mega-Kiste, Level 100 Mega-Kiste und 50 Juwelen (je Prestige-Durchgang neu).
- **Alte Spielstände über Level 100** werden einmal umgerechnet: Level 130 wird Prestige 1, Level 30 – das Gesamtlevel und damit der Rang bleiben gleich. Dafür gibt es keine Prestige-Juwelen oder -Kisten, aber die Prestige-Waffenskins.
- **Neuer Ergebnisbildschirm:** Kacheln (Abschüsse, Kopfschüsse, Runden oder beste Serie, Schaden) zählen hoch, die XP-Posten erscheinen nacheinander mit Zähl-Tick, dann Level-Balken mit Aufstiegen, Coins,
  benutzte Waffen, Meilensteine, neue Freischaltungen („Neu: Waffe …“), Erfolge und „Als Nächstes“ (nächstes Level, nächster Rang, nächste Freischaltung oder der nächste Erfolg).
  Ein Tipper auf den Kasten springt ans Ende. „Revanche“ und „Menü“ bleiben am kleinen Handy unten im Bild; wer mitten in der Animation geht, hört keine Töne mehr im nächsten Match.
- **Abgleich zwischen Geräten und Spielstand-Code** nehmen Prestige und XP immer als Paar vom selben Stand (ein älteres Gerät setzt das Prestige nicht zurück).
- **Shop – fehlende Icons:** Konnte ein Vorschaubild auf dem Gerät einmal nicht entstehen (Grafik kurz weg, zu wenig Speicher), versuchte das Spiel es bis 0.43 nie wieder – das Teil zeigte nur einen
  winzigen Platzhalter, bis man das Spiel neu startete. Jetzt versucht es das Spiel nach 1,5 und nach 3 Sekunden noch einmal. Klappt es nie, steht ein großer, gut sichtbarer Platzhalter da.
  Helle Teile (z. B. „Glaskuppel“) haben einen leichten Schatten und heben sich vom Untergrund ab.
- **Shop – Juwelen sichtbar:** Preise in Juwelen stehen auf einem dunklen Schild statt grünes Juwel auf grünem Schild (Juwelen-Shop, Titan-Kiste, Angebote). Münz-Preise bleiben grün.
  Die Kisten-Bilder im Juwelen-Shop haben einen hellen Rand und heben sich vom Knopf ab; Knöpfe, die man sich noch nicht leisten kann, sind weniger stark ausgegraut.
- **Shop – nichts mehr verschoben oder abgeschnitten:** Am kleinsten Handy standen im Tagesshop und bei der Titan-Kiste drei Kacheln nebeneinander, Namen wurden abgeschnitten („Plasmakern“, „Hochspannung“),
  „Nur Titan-Kiste“ stand über drei Zeilen, Überschriften wie „Juwelen-Shop“ brachen mitten durch, und das Schild „Endet in …“ lag über „Angebote“. Jetzt: lieber zwei Kacheln je Reihe,
  die Schrift der Namen richtet sich nach der Kachelbreite (auch das längste Wort passt ganz hinein, nie mitten im Wort umgebrochen), Preisschilder und Überschriften bleiben in einer Zeile,
  Schilder rutschen bei Platzmangel unter die Überschrift. Im Hochformat sind „Weihnachtsmütze“, „Geburtstagstorte“ und „Drachenschuppe“ nicht mehr abgeschnitten.
- **Handy drehen (Arsenal, Shop, alle Fenster mit 3D-Bühne):** Manche Android-Browser melden die neue Fenstergröße nach dem Drehen nicht oder zu früh. Das Spiel rechnete dann weiter mit
  der Hochkant-Größe – im Querformat stand die Waffe oben hinter dem Kasten, das Bild war verzerrt. Jetzt prüft das Spiel zweimal pro Sekunde selbst, ob sich die Fenstergröße geändert hat
  (und kurz nach jedem Drehen), und baut die Ansicht neu auf. Die Waffe steht im Querformat wieder rechts neben dem Kasten.

**Geprüft**
- Neu: `tests/fortschritt.js` (aufgenommen in `npm test`): Umrechnung alter Spielstände (Level 130 → Prestige 1, Level 30, Rang gleich, keine Prestige-Juwelen/-Kisten, Waffenskin vorhanden, kein zweites Umrechnen; Level 999 → Prestige 9, Level 99);
  Zählung im Deathmatch (Kopfschüsse, je Waffe, Granate zählt nicht für die Waffe, Serie beginnt nach dem eigenen Tod neu, beste Serie bleibt); die neuen XP-Posten und Zombie-Runden-XP;
  Level-Deckel 100 mit Überschuss-Coins, Meilenstein Level 100 (Mega-Kiste, Juwelen genau einmal), Freischaltungen Level 1–10; Prestige (Belohnung genau einmal, schon belohnte Stufe gibt nichts, Prestige 10 ist das Ende),
  Abgleich zweier Geräte, Spielstand-Code; Prestige-Knopf (erst nachfragen, dann Prestige-Fenster, Abzeichen auf der Spielerkarte);
  Ergebnisbildschirm auf Deutsch und Englisch im kleinsten Handy-Format (568×320): Kacheln, Posten nacheinander, Überspringen, „Menü“ sichtbar, keine Zeitgeber nach dem Verlassen, keine deutschen Reste im Englischen.
- Fotos im Testbrowser: Ergebnisbildschirm am PC (1280×720), am Handy quer (568×320, Deutsch und Englisch) und hochkant (390×844), Prestige-Knopf, Prestige-Fenster, Menü danach.
  Dabei gefunden und behoben: Der Prestige-Kasten trug denselben Stil-Namen wie die Preisschilder im Shop (sie hätten Rahmen und Hintergrund des Kastens bekommen); missverständlicher Text „bei 1. Rang“.
- Rechnung (nicht gespielt), wie lange Level 100 dauert: rund 300 gewonnene Online-Matches im Deathmatch, rund 600 verlorene, rund 385 gewonnene Einzelspieler-Matches.
- Neu: `tests/shop.js` (aufgenommen in `npm test`, 22 Prüfungen): Shop in sieben Fenstergrößen (1280×720 bis 375×667, quer und hoch) auf Deutsch und Englisch – keine Kachel ragt aus ihrem Kasten,
  kein Text aus seiner Kachel, kein Name mitten im Wort umgebrochen oder kleiner als 10,5 px, kein Preisschild umgebrochen, Überschriften ganz und nicht überdeckt;
  Juwelen-Preise dunkel, Münz-Preise grün; Vorschaubild scheitert beim ersten Versuch → erscheint später doch (Skins, Hüte, Waffenskins); scheitert es immer → großer Platzhalter, Kacheln gleich hoch.
  Mit 0.43 schlagen 9 der 22 Prüfungen fehl (u. a. fehlen 8–11 Icons je Reiter für immer), mit 0.44 keine.
- Zusätzlich vermessen (Hilfsskript, nicht im Test): 14 Fenstergrößen auf Deutsch und Englisch, alle 151 Teilenamen in der Schrift der kleinsten Kachel; Fotos am PC, am kleinsten Handy und hochkant.
- Neu: `tests/drehen.js` (aufgenommen in `npm test`, 10 Prüfungen): Arsenal mit LMG und Aufsatz und Shop, hochkant → quer → hochkant, dabei geht die Größenmeldung des Browsers verloren (wie auf dem Handy von Kaliber96);
  Bildfläche dreht mit, Knopf zum Einklappen steht rechts neben dem Kasten im Bild; ohne Drehen keine selbst ausgelösten Meldungen; normale Drehung geht weiter. Mit 0.43 schlagen 4 der 10 Prüfungen fehl
  (Knopf oben aus dem Bild, Bildfläche bleibt hochkant – genau wie auf dem Foto), mit 0.44 keine. Foto im Testbrowser: LMG mit Aufsatz rechts neben dem Kasten.
- `npm test`: alle 32 Testdateien bestanden. Einmal lag `tests/speicher.js` bei der Kiste 1 MB über der Grenze (11 statt höchstens 10 MB); in drei weiteren Läufen bestanden.
  0.43 liegt dort genauso knapp (+10 MB in zwei Läufen) – keine neue Verschlechterung, aber die Grenze ist knapp.

**Nicht geprüft**
- Ob sich das Tempo des Aufstiegs gut anfühlt – das zeigt erst echtes Spielen.
- Töne des Ergebnisbildschirms (Tick, Prestige-Fanfare) nur im Code, nicht gehört.
- Online-Zählung von Kopfschüssen und Waffen beim Gast nur über die bestehenden Online-Tests (spielen ein Match, prüfen die neuen Felder nicht einzeln); echte Geräte und Handys nicht.
- Shop: Warum auf einem echten Gerät Icons fehlten, ließ sich im Testbrowser nicht nachstellen (dort entstehen alle Bilder). Die gefundene Ursache – ein einmal gescheitertes Bild kam nie wieder – ist behoben
  und im Test nachgestellt; ob es auf dem Gerät von Kaliber96 die einzige war, zeigt erst ein Blick dort. Ältere iPhones (ohne Container-Abfragen) bekommen den einfacheren Rückfall (Namen dürfen umbrechen), nur nachgestellt.
- Shop-Namen: Die Schriftgröße lässt rund 2 % Luft für das längste Wort, gemessen nur mit der Schrift im Testbrowser (Chromium). Zeichnet ein anderer Browser (z. B. Safari) breiter,
  bricht das Wort notfalls um, statt abgeschnitten zu werden – nicht auf einem echten iPhone angesehen.
- Handy drehen: nur im Testbrowser nachgestellt (verlorene Größenmeldung), nicht auf einem echten Android-Handy. Ob der Browser von Kaliber96 die Größe gar nicht oder zu früh meldet, ist nicht bekannt – beides fängt die Prüfung ab.

## 0.43.0-beta – Alle elf Waffen als Blender-Modelle, Intro ohne schwarzen Streifen

**Anlass:** Kaliber96 wünscht sich zuerst alle Waffen und Skins detailliert aus Blender (danach Roboter, Karten, Raketen). Dazu meldete Kaliber96: Im Intro auf dem Handy steht oben ein schwarzer Balken, der stört.

**Was sich ändert**
- **Alle elf Waffen kommen aus Blender:** Blaster, Pistole, Desert Eagle, SMG, Pump, AK, M4, Scharfschützengewehr, Raketenwerfer, Jagdgewehr und LMG. Jede hat Gehäuse, Lauf, Schaft oder Griff, Magazin, Abzug, Visier und viele Kleinteile
  (zusammen rund 35 800 Dreiecke, 1 300–4 100 je Waffe in hoher Grafikstufe; die Schattierung in Ritzen steckt als Ecken-Farbe im Modell). Sie erscheinen überall, wo eine Waffe zu sehen ist: Ich-Sicht im Match, in der Hand der Roboter,
  im Arsenal, im Shop, in der Kisten-Animation (Waffenskins) und an den Waffen-Stationen. Die Mündung liegt weiter genau dort, wo die Kugeln herauskommen.
- **Alle 37 Waffenskins liegen auf allen elf Waffen** (Muster auf Gehäuse, Handschutz und Schaft, Zweitfarbe auf Griff und Magazin, Metallfarbe auf Lauf und Mündung); bewegte und leuchtende Skins laufen wie vorher. Aufsätze (Magazin, Mündung, Visier, Griff) bleiben die bekannten.
- **Niedrige Grafikstufe lässt die feinen Teile weg** (Nieten, Schrauben, Zierleisten), damit schwache Handys nicht mehr Dreiecke zeichnen müssen als nötig.
- **Alles bleibt eine einzige Datei:** Die Formen stecken im Datenblock `#mdl3d` (jetzt rund 1,3 MB statt 0,4 MB; das Spiel ist 5,0 MB statt 4,0 MB groß). Fehlt der Block oder ist er defekt, baut das Spiel jede Waffe wie vor 0.43 aus Quadern (Rückfall).
- **Intro: der schwarze Streifen oben am Handy ist weg.** Ursache: Die allgemeine Textregel `.t` (12 px Abstand oben) traf auch den oberen Kinobalken. Nach dem Ausfahren blieben 8–12 px davon im Bild stehen (am Handy hochkant 11 px, quer 8 px, auch am PC).
  Jetzt haben die Balken keinen Abstand mehr und sind nach dem Schriftzug ganz aus dem Bild.
- **Intro-Film, nur vorbereitet:** Die Bauanleitung für den Film hat eine neue Landschaft (Wiese, Berge, Wasser; `tools/intro/blender/landschaft.py`). Der Film im Spiel ist noch der bisherige – der neue wird erst gerechnet und eingebaut, wenn Kaliber96 das Rendern wieder freigibt.

**Geprüft**
- `tests/kistenmodelle.js` neu geschrieben: Datenblock mit allen elf Waffen (je mindestens vier Teile, AK mit allen neun Rollen), jede Waffe in niedriger und hoher Stufe (Dreiecke, Teile, keine NaN-Werte, Länge 0,25–1,3 m, Mündung vorn),
  Aufsätze auf zehn Waffen (Blaster hat keine), alle 37 Skins auf allen elf Waffen (Muster, Zweit- und Metallfarbe, jeder Skin sein eigenes Material, Originalmaterialien unverändert, leuchtende Skins folgen dem Original),
  gemeinsame Formen und Skin-Materialien werden beim Aufräumen nicht gelöscht, Rückfall ohne Datenblock für alle Waffen.
- `tests/intro.js`: neue Prüfung „Kinobalken ganz aus dem Bild“ im Hochformat (3D-Intro) und beim Film; `tests/skins.js` findet die Animation der Titan-Waffenskins über die Verknüpfung zum Original-Material.
- Fotos im Testbrowser (`txs:2`): alle neun Arsenal-Waffen, die Ich-Sicht aller elf Waffen im Trainingsmatch, der Roboter in der Garage und eine Kiste mit Waffenskin.
- Kompletter `npm test` (29 Testdateien) bestanden.

**Nicht geprüft**
- Flüssigkeit auf echten Handys und alten Geräten (mehr Dreiecke je Waffe als vorher; bei vielen Robotern im Bild, z. B. Zombies mit Mitspielern, kommen sie dazu). Wer ruckelt, meldet bitte Gerät und Modus.
- Der schwarze Streifen am echten Handy: nachgemessen im Testbrowser in den Größen von Handy hochkant und quer, nicht am Gerät.

## 0.42.0-beta – Kisten und Sturmgewehr als Blender-Modelle

**Anlass:** Kaliber96: „Kannst du danach mit Blender die Kisten als 3D-Modell erstellen und einfügen, sowie alles in der Animation beim Kisten öffnen, also die Waffen auch 3D modellieren – und wenn du damit fertig bist, dann die Maps?“
Dieser Teil ist **die Kisten-Animation**: die vier Kisten und die Waffe, die bei Waffenskins erscheint. Raketen (Raketenkrieg) und Karten kommen in eigenen Versionen.

**Was sich ändert**
- **Die vier Kisten (Blech, Groß, Mega, Titan) sind in Blender modelliert:** abgeschrägte Kanten, Eckbeschläge, Nieten, Griffe, Bügel am Deckel, bei Mega die Krone, bei Titan Zierleisten und leuchtende Kanten. Rund 9 800–12 700 Dreiecke je Kiste
  (vorher 22–33 Quader). Die Schattierung in Ritzen und Ecken ist in Blender vorberechnet (Umgebungsverdeckung) und steckt im Modell – das Spiel rechnet dafür nichts.
  Aufschrift (BLECH, GROSS, MEGA, TITAN), Warnstreifen, Schloss, Edelstein und das Aufklappen des Deckels am Scharnier sind wie vorher; Maße und Kamerafahrt der Arena bleiben gleich.
- **Das Sturmgewehr der Waffenskin-Vorschau (AK) ist in Blender modelliert** (rund 3 500 Dreiecke): Gehäuse mit Auswurffenster und Nieten, Handschutz mit Hitzeschild und Ringen, Lauf, Gasrohr, Korn, Mündungsbremse, Visier, Spanngriff,
  Abzugsbügel, Pistolengriff, gebogenes Magazin, Holzschaft mit Kappe. Alle 37 Waffenskins liegen wie im Spiel auf Gehäuse, Handschutz und Schaft; Griff und Magazin tragen die Zweitfarbe, Lauf und Mündung die Metallfarbe;
  bewegte und leuchtende Skins laufen weiter, Anbauteile (Kristallspitzen, Stacheldraht, Haifischmaul …) sitzen wie vorher.
- **Alles bleibt eine einzige Datei:** Die Formen stecken als kleiner Datenblock (rund 390 KB) in `Blechduell.html` (`#mdl3d`, siehe `tools/kisten/README.md`). Fehlt der Block oder ist er defekt, baut das Spiel Kisten und Gewehr wie bisher (Rückfall).
- Waffen im Match, Arsenal und Shop sind **nicht** betroffen (sie benutzen weiter den alten Baukasten); die Skin-Materialien der Waffe im Spiel bleiben unverändert.

**Geprüft**
- Neu: `tests/kistenmodelle.js` (aufgenommen in `npm test`): Datenblock lesbar und danach geleert; alle vier Kisten aus Blender (Dreiecke, Ecken-Schattierung, Maße im Vergleich zur Quader-Kiste, Deckel klappt am Scharnier, Edelstein nur bei Mega/Titan);
  alle 37 Waffenskins auf dem Gewehr (Muster, Zweitfarbe, Metallfarbe, Leuchten bewegter Skins, gemeinsame Formen werden nicht gelöscht, eigene Materialien werden frei gegeben, Skin-Materialien im Spiel bleiben unverändert);
  alle vier Kisten öffnen sich in der Animation bis zur Übersicht (mit zwei Waffenskins); ohne Datenblock Rückfall auf die alten Kisten und das alte Gewehr, Kiste lässt sich öffnen; jeweils keine Skriptfehler.
- Fotos der vier Kisten (zu und offen) und der Waffenskins Lava, Kristall, Drachenschuppe in der Kisten-Animation im Testbrowser (`txs:2`, 1280×720).

**Nicht geprüft**
- Flüssigkeit auf echten Handys und alten Geräten (mehr Dreiecke als vorher: je Kiste rund 10 000–13 000, bei hoher Grafikstufe zeichnet die Spiegelung auf dem Boden die Kiste ein zweites Mal; das Gewehr rund 3 500). Wer ruckelt, meldet bitte Gerät und Kiste.
- Titan-Kiste auf Geräten mit wenig Grafikspeicher.

## 0.41.1-beta – Intro-Film startet jetzt auch auf dem iPhone

**Anlass:** Kaliber96 sah am iPhone (App vom Home-Bildschirm, quer, ohne Stromsparmodus) nach 0.41.0 weiter nur das alte 3D-Intro mit den Robotern, nicht den Film.

**Ursache (nachgestellt, am echten iPhone nicht bestätigt):** Das Spiel wartete mit dem Abspielen, bis der Browser genug Filmdaten geladen hatte (`readyState` 3). Safari auf dem iPhone lädt ein Video aber erst über die Metadaten hinaus,
wenn jemand `play()` ruft – es kam also nie genug Daten, das Spiel rief nie `play()` und gab nach 4 s auf (Rückfall aufs 3D-Intro). Auf dem PC passierte das nicht, weil Chrome die Daten von selbst lädt.

**Was sich ändert**
- Das Spiel ruft `play()` jetzt selbst, sobald die Schrift bereit ist (spätestens 1,2 s nach dem ersten Bild), ohne auf Filmdaten zu warten. Der Zeitplan hängt weiter am echten Stand des Films (`currentTime`), das Aufgeben kommt erst, wenn der Film 7 s nach dem Start nicht läuft (oder das Abspielen abgelehnt wird).
- Sonst unverändert (Film, Schriftzug, Töne, Ersatz durch das 3D-Intro im Hochformat, bei „Bewegung reduzieren“ und ohne H.264).

**Geprüft**
- Neu in `tests/intro.js` (Abschnitt 14): stellt das iPhone-Verhalten nach (`readyState` bleibt bei 1, bis `play()` gerufen wurde). Vor der Änderung schlug die Prüfung fehl (`play()` nie gerufen, Rückfall aufs 3D-Intro) – nach der Änderung läuft der Film bis zum Standbild. `tests/lib.js` hat dafür die Option `opts.init`.
- Gleiches Verhalten an der echten Seite 0.41.0 mit Chrome nachgestellt: Rückfall aufs 3D-Intro (so wie am iPhone gemeldet).
- **`npm test` (alle Spiel-Tests): 1428 Prüfungen bestanden, 0 Fehler.**

**Nicht geprüft**
- Echtes iPhone und Safari (in der Cloud gibt es keinen WebKit-Browser). Ob der Film dort nach dieser Änderung läuft, muss Kaliber96 am Handy bestätigen. Nötig: Die App vom Home-Bildschirm einmal ganz schließen und neu öffnen (die neue Fassung wird im Hintergrund geladen).

## 0.41.0-beta – Intro: ein in Blender gerechneter Film statt der Live-3D-Szene

**Anlass:** Kaliber96: „Kannst du das Intro vom Spiel mit Blender geiler machen, mit Effekten, smoothen Animationen, wo man die 2 Spieler sieht (oder mehr), wie die kurz kämpfen, 3–5 Sekunden lang, und am Ende kommt der Schriftzug Blechduell und dann ein smoother Übergang ins Spiel.“ – und auf Nachfrage ausdrücklich: „nein, bau mit Blender“.

**Was sich ändert**
- **Der Startbildschirm spielt einen Film (6,5 s, 1280×720, 24 Bilder/s, stumm), den Blender gerechnet hat (Cycles, mit Entrauschen):** Die beiden Roboter (die echten aus dem Spiel, rot und blau) laden in einer dunklen Neon-Halle auf,
  die Kamera kreist um den roten, schwenkt blitzschnell zum blauen, dann Schussduell in Zeitlupe, die Kugeln treffen sich in der Mitte – Einschlag mit Lichtblitz, Funken und Druckwelle – und am Ende stehen beide im Bild.
- **Schriftzug und Bedienung kommen vom Spiel, nicht aus dem Film:** „BLECHDUELL“ schlägt buchstabenweise mit Funken über dem Film ein, darunter „Tippen zum Starten“. Der Film hält dort an (Standbild) und wartet aufs Tippen.
  Tippen, Enter oder Leertaste: Der Film läuft in einer Weißblende aus, das Menü blendet weich darunter auf (statt der früheren Iris-Blende). Frühes Tippen springt direkt zum Standbild.
- **Töne:** Wie bisher gilt: Ohne vorheriges Tippen ist es still (Browser sperren Ton). Ist der Ton freigeschaltet, kommen zum Film Töne zu den Schüssen und zum Einschlag; der Einschlag-Ton beim Tippen bleibt.
- **Ersatz:** Wo der Film nicht laufen kann, läuft das 3D-Intro wie bisher – im Hochformat (Handy hochkant), bei „Bewegung reduzieren“, wenn der Browser kein H.264 spielt, und wenn der Film nicht startet (nach 4 s Wartezeit).
- **Dateigröße:** Der Film steckt als Base64-Block in `Blechduell.html` (Film 895 KB, im Spiel 1,2 MB; die Datei wächst von 2,4 auf 3,6 MB). Das Spiel bleibt eine einzige Datei.
- Der Film ist nach dem Rendern leicht entrauscht und mit H.264 (High, Level 3.1, CRF 32) kodiert, alle 12 Bilder ein Schlüsselbild (zum Springen ans Standbild), ein Schlüsselbild genau am Standbild.

**Neu im Projekt (`projekt/tools/intro/`)**
- Alle Blender-Quellen (Ablauf, Szenenbau, Roboter-Einlesen, Entrauschen, Nachbearbeitung), das Export-Skript für die Roboter, `einbetten.py` und der fertige Film `intro.mp4`; `README.md` erklärt Neu-Rechnen (rund 70 Minuten auf 4 Kernen) und Einbetten.
- `tests/intro-test.webm`: derselbe Film klein (320×180) als Test-Ersatz.

**Geprüft**
- `tests/intro.js` (jetzt 56 Prüfungen, neue Abschnitte 7–13): Film-Weg mit Ersatzfilm (startet von selbst, Schriftzug erst nach dem Kampf, Standbild bleibt stehen, Tippen führt ins Menü, frühes Tippen, Datenblock wird nach dem Lesen geleert),
  defekter Film und nicht abspielbarer Typ fallen auf das 3D-Intro zurück, Hochformat bleibt beim 3D-Intro, der eingebettete MP4-Film ist eine stumme H.264-Datei mit Anfang vorn (Größe geprüft).
- **Der echte eingebettete MP4-Film** läuft im Chromium des Testbrowsers (H.264): 1280×720, 6,54 s, Standbild bei 5,71 s, Bild nicht schwarz/weiß, Ausgang ins Menü (Abschnitt 13; wo der Browser kein H.264 kann, wird der Abschnitt übersprungen).
- Die Test-Hilfe `tests/lib.js` lässt den Film bei allen anderen Tests weg (`opts.film` schaltet ihn ein): Deren Warte-Zeiten (z. B. `toMenu`) sind auf das 3D-Intro abgestimmt.
- Fotos des Standbilds mit Schriftzug und des Ausgangs ins Menü wurden angesehen.
- **`npm test` (alle Spiel-Tests, mit dem Film im Spiel): 1425 Prüfungen bestanden, 0 Fehler.**

**Nicht geprüft**
- Wiedergabe auf echten Handys (iPhone/iOS-Safari, Android) und in Firefox/Safari am PC – nur Chromium (der Film ist stumm, `playsinline` und `muted` gesetzt, wie es iOS verlangt). Ruckeln auf sehr alten Geräten ebenso nicht.
- Die Töne zum Film (Schüsse, Einschlag) wurden nicht gehört; geprüft ist nur, dass das Intro ohne Ton und ohne Fehler läuft.
- Windows-exe und Launcher mit dem neuen Spiel (der Launcher bleibt 1.0.2; er lädt das Spiel wie bisher von der Seite).

## Windows-Launcher 1.0.2 – Die Update-Suche gibt nicht mehr nach dem ersten Fehlversuch auf

**Anlass:** Kaliber96: „der launcher aktualisiert auf dem pc nicht, er steht bei 15.1 beta“ (das Spiel im Launcher blieb auf 0.15.1-beta, obwohl längst 0.40 online ist).

**Was gefunden wurde**
- Die Seite und der Update-Weg selbst sind in Ordnung: Ein Launcher-Lauf gegen die echte Seite (kaliber96.github.io) holt die aktuelle Fassung vollständig und mit richtiger Prüfsumme.
- Im Launcher 1.0.1 gab es drei Stellen, an denen eine einzige gescheiterte Suche reichte, damit das Spiel bis zum nächsten Programmstart (oder 10 Minuten) alt blieb:
  - Vor jeder Suche fragte der Launcher Windows „bist du online?“ (`net.isOnline()`). Auf manchen PCs (VPN, virtuelle Netzkarten, Firmennetz) antwortet das fälschlich „nein“ – dann wurde gar nicht erst versucht, die Seite zu laden.
  - Direkt nach dem Windows-Start ist das Netz oft noch nicht bereit. Die eine Suche beim Programmstart scheiterte, danach versuchte der Launcher es nicht mehr von selbst.
  - Bei „keine Verbindung“ stand kein Grund dabei; man sah nicht, woran es lag.

**Was sich ändert (Launcher 1.0.2, Spiel bleibt 0.40.0-beta)**
- Die Vorab-Frage `net.isOnline()` entfällt; der Launcher versucht es einfach.
- Scheitert die Suche, versucht er es nach 30, 60 und 90 Sekunden noch einmal von selbst (nicht erst nach 10 Minuten). Klappt eine Suche, beginnt das Zählen von vorn.
- Bei „keine Verbindung“ steht jetzt der Grund dabei (auf der Launcher-Seite wie bisher bei „Update fehlgeschlagen“); der Text sagt „wird später erneut versucht“ (de/en).

**Geprüft**
- `tests/launcher.js`, neuer Abschnitt 11 (3 Prüfungen): Der Dienst ist beim Start nicht erreichbar → „keine Verbindung (Grund)“ → Dienst kommt zurück → der Launcher holt die neue Fassung von selbst; dazu eine Prüfung am Quelltext, dass `net.isOnline()` nicht mehr vorkommt. Mit dem Launcher 1.0.1 fallen alle drei Prüfungen durch, mit 1.0.2 bestehen sie.
- `npm run test:launcher` (Website-Test und Launcher-Test, jetzt 105 Prüfungen): alle bestanden.
- Der Launcher (Quellstand) gegen die echte Seite: aktuelle Fassung wird vollständig geladen.
- Der Installer 1.0.2 wurde gebaut (`downloads/KalGames-Launcher-Setup-1.0.2.exe`, Prüfsumme in `spiele.json`); `npm run test:live` prüft ihn Byte für Byte auf der echten Seite.

**Nicht geprüft**
- **Echtes Windows:** Der Launcher läuft hier unter Linux; die Installation und die exe selbst konnten nicht gestartet werden.
- **Was auf Kaliber96s PC wirklich schiefging:** Die genaue Ursache ist nicht bekannt, die oben genannten sind die wahrscheinlichsten. Steht nach der Installation von 1.0.2 weiter „0.15.1-beta“ im Launcher, hilft die Zeile unter der Spielkarte weiter (dort steht jetzt der Grund).
- Installation von 1.0.2 über 1.0.1 (gleicher Ordner, gleicher Spielstand-Ordner laut Installationsskript) – nicht ausgeführt.
- Der Weg dorthin: Ein Launcher, der noch 1.0.0/1.0.1 ist, zeigt „Eine neue Version des Launchers (1.0.2) ist da“ mit „Zur Website“ – dort die neue Datei laden und über die alte installieren. Der Browser und die Handy-App brauchen nichts davon.

## 0.40.0-beta – Kiste: Die Kamera fährt wie beim Roulette los und hält vor dem wertvollsten Gewinn

**Anlass:** Kaliber96: „Kannst du danach noch die Kisten-Animation machen wie in einem AAA-Spiel-Titel, mit smoothen Animationen und Effekten, und die Kamera soll stoppen bei dem, was man bekommt und am meisten Wert hat.“

**Was sich ändert (nach dem Aufspringen des Deckels)**
- **Der wertvollste echte Gewinn steht jetzt auf einem der Sockel** (an einer zufälligen Stelle zwischen den anderen). Bis 0.39 standen dort nur mögliche Gewinne, nie ein echter. Die übrigen Gewinne der Kiste bleiben eine Überraschung
  und kommen wie bisher einzeln aus der Kiste. Als „wertvollster“ gilt: zuerst die Seltenheit (Juwelen: ab 50 episch, ab 100 legendär), bei Gleichstand Teile vor Juwelen vor Pass-Punkten vor Münzen, dann der spätere.
- **Kamerafahrt:** Die Kamera startet sanft, kreist schnell und läuft dann wie beim Roulette aus (1 bis 2 Runden, rund 3 Sekunden); das Licht springt dabei mit Ticken von Sockel zu Sockel, am Ende immer langsamer.
  Sie hält genau vor dem Sockel mit dem Hauptgewinn. Bis 0.39 fuhr sie einmal im Kreis und stand wieder am Anfang.
- **Halt (rund 1,2 Sekunden):** Kamera fährt dichter heran, Aufprall-Ton, Lichtsäule, Druckwelle über den Boden, Funken, Bildwackeln und Blitz bei epischen und legendären Gewinnen. Der Gewinn wächst und schwebt, das Licht der
  Kiste wandert auf ihn, die übrigen Sockel werden dunkel.
- **Danach** (rund 0,5 Sekunden) fliegt der Gewinn in die Kiste (Sog-Ton, die Kiste federt), die Kamera fährt zurück, die Sockel versinken – und die Gewinne kommen wie gewohnt aus der Kiste, der beste zuletzt.
- **Kinoleisten** oben und unten, solange die Kamera fährt.
- Ein Tipper überspringt weiterhin alles (nach 0,45 s); die ganze Fahrt dauert sonst rund 4,6 Sekunden (vorher 2,2).
- Kleiner Fehler aus 0.38 behoben: Fuhr die Kamera dicht an einer Fackel vorbei, füllte deren Schein das halbe Bild (rosa Fläche). Nah an der Kamera blendet er jetzt aus.
- Die Zeiten der Fahrt kommen von der Uhr, nicht von der Bildzahl: Auf langsamen Geräten ruckelt es, aber die Fahrt endet pünktlich und der Halt liegt immer auf dem richtigen Sockel.

**Geprüft**
- `tests/kiste.js` (überarbeitet, 28 Prüfungen): Wertreihenfolge (fünf Fälle), Auslauf-Kurve (sanfter Start, immer vorwärts, endet bei 100 %), Hauptgewinn steht genau einmal auf den Sockeln und kein anderer Gewinn,
  Kamerawinkel mitten in der Fahrt, Halt genau vor dem Hauptgewinn (Winkelfehler < 0,01), Lichtsäule, Druckwelle, Funken, Licht, Ton, Gewinn wächst und die anderen werden dunkel, Flug in die Kiste, Kinoleisten
  an und aus, Überspringen, Aufräumen. Die Uhr der Fahrt wird dafür angehalten (der Testbrowser rechnet langsam). Mit 0.39 schlagen vier Prüfungen fehl, danach bricht der Test ab.
- `tests/belohnung.js` (77), `speicher.js` (34), `controller.js` (84), `altgeraete.js` (14), `modi.js` (138): alle bestanden, ohne Änderung an diesen Tests.
- Fotos am PC (1280×720) und am Handy (844×390) von acht Zeitpunkten der Fahrt.
- Voller `npm test` (alle Prüfdateien nacheinander): 1395 Prüfungen bestanden, keine fehlgeschlagen.

**Nicht geprüft**
- Wie flüssig die Fahrt auf echten Handys läuft (zusätzlich eine Lichtsäule, Funken und ein Ring – aber kein neues Licht in der Szene) und wie sie sich anfühlt; die Zeiten (`KAT1`–`KAT3`) lassen sich leicht ändern.
- Ton auf echten Geräten (zwei neue Töne `bxlock`, `bxsuck`).
- Dass die „Roulette“-Fahrt bei Kisten mit nur Münzen (Blechkiste ohne Teil) als Spannung taugt – dort hält die Kamera auf den Münzen.

## 0.39.0-beta – Zombies: Munition mit Vorrat und zum Nachkaufen, Getränke beschrieben, ersetzbar und wegwerfbar

**Anlass:** Kaliber96: „Wenn man Zombies spielt, hat man irgendwann gegen Runde 15 zu viel Geld und weiß nicht wohin damit. Mehr Sachen hinzu, z. B. Muni kaufen
zwischendurch, und dass die Fähigkeiten kurz beschrieben werden, also nach dem Strom anschalten, und dass man sie löschen oder austauschen kann.“

**Munition**
- Jede Waffe außer der Startpistole hat jetzt einen Vorrat: 8 Ersatz-Magazine (Wunderwaffen: 5). Nachladen füllt das Magazin aus dem Vorrat. Ist er leer, lädt die Waffe nicht mehr nach.
  Die Startpistole hat immer genug, damit man nie ganz ohne Waffe dasteht.
- Der Vorrat steht oben rechts in der Waffenanzeige („Vorrat 64“, gelb, bei 0 rot). Bei leerem Vorrat und leerem Magazin steht unter dem Fadenkreuz „Keine Munition – kaufen!“.
  Die Magazin-Striche in der Waffenanzeige entfallen dann (kein Platz für beides). Für die Startpistole bleibt alles wie bisher.
- Jede Waffe merkt sich beim Wechseln ihr Magazin und ihren Vorrat.
- Wieder auffüllen (das ist die neue Möglichkeit, Punkte auszugeben):
  - **An der Wand eine Waffe nochmal kaufen, die man schon hat:** halber Preis, Magazin und Vorrat wieder voll („Munition auffüllen: MP5 · 500“). Ist alles voll, kostet es nichts.
    Am Handy heißt der Knopf dann MUNI statt KAUFEN.
  - Aufrüster: füllt die aufgerüstete Waffe auch auf. Dieselbe Waffe nochmal aus der Wunderkiste: Vorrat wieder voll.
  - Neuer Abwurf **Munitionskiste** (orange, mit Patronen): füllt für alle Mitspieler alle Waffen.

**Getränke**
- Am Automaten steht, sobald der Strom an ist, eine kurze Beschreibung („+22 % Lauftempo“) über dem Kaufhinweis.
- Hat man vier Getränke, ersetzt das nächste das älteste. Der Hinweis sagt vorher, welches („Sprinter-Sirup trinken · 2.000 (ersetzt Panzer-Pils)“).
  Bis 0.38 kam hier nur „Maximal 4 Getränke“. Verliert man Panzer-Pils, sinken auch die Lebenspunkte auf den neuen Höchstwert.
- Wegwerfen: Am Automaten eines Getränks, das man hat, zeigt der Hinweis „… hast du · wegwerfen“. Ein erster Tipp merkt es nur vor („Nochmal drücken: … wegwerfen“, orange, 4 Sekunden),
  der zweite wirft es weg. So geht aus Versehen nichts verloren. Am Handy heißt der Knopf dann WEG.

**Online:** Der Gastgeber rechnet Vorrat und Getränke. Im Schnappschuss kommen zwei Felder dazu (Vorrat, Reihenfolge der Getränke), die Maske der Getränke hat ein Bit mehr (Vormerkung zum Wegwerfen).

**Geprüft**
- `tests/vorrat.js` (neu, 28 Prüfungen): Vorrat der Startpistole und anderer Waffen; Nachladen aus dem Vorrat (voll, teilweise, leer); Wechseln; Kaufen zum halben Preis, „voll“, zu wenig Punkte;
  Wunderkiste, Aufrüster, Munitionskiste; Beschreibung am Automaten; fünftes Getränk ersetzt das älteste (Preis, Lebenspunkte, Hinweis); Wegwerfen mit zwei Tipps und Ablauf der Vormerkung; englischer Hinweis.
  Mit 0.38 schlagen die ersten fünf Prüfungen fehl, danach bricht der Test ab.
- `tests/zombies-online.js` (Abschnitt 4, neu): Der Gast sieht Vorrat, Reihenfolge der Getränke und die Vormerkung. Mit 0.38 schlagen beide Prüfungen fehl.
- Fotos am PC (1280×720) und am kleinen Handy (568×320, mit Berührung).

**Nicht geprüft**
- Ob die Menge an Munition sich beim Spielen gut anfühlt (8 Ersatz-Magazine, halber Preis). Das ist eine Schätzung; sie lässt sich leicht ändern (`ZRMAG`, `ZRMAGW`, `zmPrice`).
- Beim Gast zeigt der Kaufhinweis „Munition voll“ nur für die gehaltene Waffe richtig an (die Vorräte der anderen Waffen kennt nur der Gastgeber); bezahlt wird immer beim Gastgeber.
- Die Meldungen („Munition ist voll“, „Nochmal drücken …“) erscheinen nur beim Spieler am Gastgeber-Gerät, nicht auf dem Gast-Gerät; der Hinweis am Automaten zeigt es dem Gast dafür auch.
- Echte Handys und Ton.

## 0.38.0-beta – Kisten: eigene Arena, Rundfahrt über mögliche Gewinne, Fernseher-Blende

**Anlass:** Kaliber96 schickte ein Video einer Kisten-Animation: „Kannst du Kisten so ähnlich animieren wie in dem Video hier“.
Nachgebaut ist der Ablauf im Stil von Blechduell, mit unseren Kisten und Teilen. Es ist keine Kopie des Videos.

**Arena**
- Solange eine Kiste offen ist, steht sie in einer eigenen dunklen Halle statt in der Garage. Die Halle hat die Farbe der Kiste: Blechkiste blau, Große Kiste lila,
  Mega-Kiste gold, Titan-Kiste rot.
- In der Halle: eine Kuppel mit Lampenband, Fackeln im Kreis, ein großer, langsam drehender Leuchtring hinter der Kiste, ein Sechseck-Sockel mit Leuchtrand
  und zwei leuchtende Sechsecke auf dem Boden.

**Rundfahrt**
- Wenn der Deckel aufspringt, steigen rund um die Kiste 8 Sockel aus dem Boden (auf schwachen Geräten 6). Auf jedem steht ein möglicher Gewinn als 3D-Modell,
  mit einem Leuchtrand in der Farbe seiner Seltenheit.
- Die Kamera fährt einmal im Kreis um die offene Kiste (2,2 Sekunden). Das Licht springt mit leisem Ticken zum Sockel vor der Kamera, das Teil dort dreht sich schneller und wird größer.
- Danach versinken die Sockel, und wie bisher steigt der echte Gewinn aus der Kiste.
- Die Sockel zeigen nie, was in dieser Kiste steckt. Die Seltenheiten passen zur Kiste, in der Titan-Kiste ist immer ein legendäres Teil dabei. Höchstens zwei Roboter stehen im Kreis (Leistung).
- Ein Tipper (oder A am Controller) überspringt die Rundfahrt. Das geht erst nach knapp einer halben Sekunde, damit ein zu schneller dritter Tipper sie nicht gleich beendet.

**Ende**
- Beim Schließen klappt das Bild wie bei einem alten Fernseher zu einem hellen Strich zusammen. Der Strich fängt keine Klicks ab.

**Geprüft**
- `tests/kiste.js` (neu, 15 Prüfungen):
  - Arena steht, der Drehteller der Garage ist solange ausgeblendet.
  - Rundfahrt mit mindestens 6 Sockeln. Kein Gewinn der Kiste steht auf einem Sockel, und bei der Titan-Kiste ist ein legendäres Teil dabei.
  - Kamera fährt im Kreis. Rauschen und Ticken sind zu hören.
  - Ein Tipper überspringt die Rundfahrt, ohne Tippen geht es von selbst weiter.
  - Nach dem Schließen sind Blende, Freigabe und die Teile der Szene wieder wie vorher.
  - Mit 0.37.1 schlagen 3 Prüfungen fehl.
- Fotos am PC (1280×720) und am Handy hochkant (390×844).
- `tests/speicher.js`: Der Speicher ist nach dem Schließen wieder frei.

**Nicht geprüft**
- Wie flüssig die Rundfahrt auf echten Handys läuft. Der Testbrowser rechnet ohne Grafikkarte.
- Der Ton nur als Aufruf, nicht mit Ohren.

## 0.37.1-beta – Online: eigener Umweg-Server für schwierige Netze

**Anlass:** Im Verbindungstest stand bei „Umweg-Server für schwierige Netze“ ein rotes X. Zwischen manchen Netzen (Mobilfunk, manche Kabel- und Glasfaseranschlüsse,
Schul- und Firmennetze) kam deshalb keine Verbindung zustande.

**Ursache:** Eine Prüfung von einem Rechner im offenen Internet (GitHub, Zweig `netz-probe`) ergab: Keiner der kostenlosen Umweg-Server im Spiel antwortet mehr.
Die Server von PeerJS gibt es nicht mehr. Open Relay leitet ins Leere und liefert keinen einzigen Umweg.

**Änderung**
- Das Spiel nutzt jetzt ein eigenes Konto von Kaliber96 beim Anbieter Metered, mit vier Wegen: UDP und TCP auf Port 80, UDP auf Port 443 und verschlüsselt auf Port 443.
  Der letzte Weg kommt auch durch strenge Firmen- und Schulnetze.
- Die toten Einträge (PeerJS, Open Relay) sind entfernt. Damit fallen auch die Anmeldedaten weg, die das Spiel alle 6 Stunden neu berechnet hat.
- Name und Kennwort des Kontos stehen lesbar im Spiel. Das ist so vorgesehen: Der Browser jedes Spielers braucht sie.

**Geprüft**
- Von einem GitHub-Rechner aus: Alle vier Wege liefern einen Umweg. Über jeden Weg kam eine Verbindung zustande, die *nur* über den Umweg-Server laufen durfte.
  Dabei kamen 100 von 100 Nachrichten an (Antwortzeit etwa 4 ms). Mit der ganzen Liste des Spiels gilt dasselbe.
- `tests/feinschliff.js` Abschnitt 5 (neu): Der eigene Server steht mit allen vier Wegen in der Liste, die toten Einträge fehlen, und der Verbindungstest prüft genau
  diese vier Wege. Mit 0.37.0 schlagen 3 Prüfungen fehl.

**Nicht geprüft**
- Echte Spiele zwischen zwei Geräten in verschiedenen Netzen. Der Testrechner hier erreicht den Umweg-Server nicht, und auf ihm steht im Verbindungstest weiter „nicht verfügbar“.
- Wie lange das Datenvolumen des kostenlosen Kontos reicht. Das zeigt die Übersicht bei Metered.

## 0.37.0-beta – Mehrspieler: Matchlänge per Schieberegler bis 20 Minuten; Admin-Menü mit 7 neuen Kräften

**Anlass:** Kaliber96: „Im Mehrspieler soll man bei Raketenkrieg und den anderen Schieberegler haben für die Matchlänge bis 20 min“ und „Im Admin-Menü sollen mehr Fähigkeiten rein“.

**Matchlänge in der Lobby**
- Der Gastgeber stellt in der Lobby mit einem Schieberegler „Matchlänge“ ein, wie lange das Match dauert.
  - Raketenkrieg: 3 bis 20 Minuten oder ohne Limit. Bisher waren es online immer 12 Minuten.
  - Blitz: 1 bis 20 Minuten. Bisher immer 3.
  - Deathmatch, Team-Deathmatch und Gun Game: aus oder bis 20 Minuten. Bisher ging das nur bis 10 Minuten, unter „Map & Regeln“.
- Das Zeitlimit unter „Map & Regeln“ reicht jetzt auch bis 20 Minuten. Es ist dieselbe Einstellung wie der neue Regler.
- Klassik behält die Rundenzeit unter „Map & Regeln“. Zombies hat keine Zeitgrenze (endlose Wellen).
- Die Uhr läuft beim Gastgeber. Gäste sehen dieselbe Zeit. Vor dem Start nennt die Wartezeile des Gastes die Länge, sobald sie neu angezeigt wird.
- Unter „Blitz“ steht in der Lobby nicht mehr fest „3 Min“.
- Kleinigkeit: In der Wartezeile des Gastes steht beim Gun Game die richtige Zahl der Waffen (22 statt 20).

**Admin-Menü: 7 neue Kräfte** (jetzt 21)
- Dauerheilung: Das Leben füllt sich ständig wieder auf.
- Lebensraub: Jeder Treffer heilt so viel, wie er Schaden macht.
- Wegschleudern: Treffer schleudern Gegner weit weg.
- Zeitlupe: Bots laufen deutlich langsamer.
- Endlos-Granaten: Granaten gehen nie aus.
- Fähigkeit ohne Pause: keine Wartezeit für die Fähigkeit.
- Uhr anhalten: Die Matchzeit bleibt stehen.
- Wie die bisherigen Kräfte gelten sie auch als Gast in einer fremden Lobby. Dort prüft der Gastgeber die Admin-Unterschrift. Im Ranked bleiben sie gesperrt.

**Tests:** neue Testdatei `tests/regler.js` mit 17 Prüfungen: Regler in allen fünf Spielarten bis 20 Minuten, Raketenkrieg ohne Limit, kein Regler bei Zombies, Raketenkrieg online mit 20 Minuten bei Gastgeber und Gast, 21 Kräfte im Admin-Menü und die Wirkung jeder neuen Kraft. Mit 0.36.1 schlägt schon die erste echte Prüfung fehl (kein Regler), danach bricht der Test ab. Mit 0.37 sind alle bestanden.
- Alle Spiel-Tests: 1337 bestanden, 2 fehlgeschlagen: „Tagesbonus bleibt nach Neuladen gespeichert“ und „Zombies klettern herein und erreichen den Spieler“. Beide betreffen Teile, die 0.37 nicht ändert, und beide waren im Gesamttest von 0.36 bestanden. Einzeln wiederholt sind beide bestanden. Wahrscheinlich hatte der Testbrowser unter Last zu wenig Zeit. Test gegen den echten Vermittlungsdienst bestanden. Ein alter Spielstand lädt ohne Fehler.

**Umweg-Server (Online über schwierige Netze): Prüfung vom offenen Internet aus**
- Mit Erlaubnis von Kaliber96 lief auf GitHub einmal eine Prüfung (Zweig `netz-probe`).
- Ergebnis: Keiner der im Spiel eingetragenen Umweg-Server funktioniert.
  - Die Adressen von PeerJS gibt es nicht mehr.
  - Die alte Adresse von Open Relay zeigt ins Leere.
  - Die neuere Adresse antwortet, vermittelt aber auf keinem Weg.
- Das erklärt das rote X im Verbindungstest. Abhilfe bringt erst ein eigenes Konto bei einem Anbieter.

**Nicht geprüft:** echte Geräte; ein ganzes 20-Minuten-Match (geprüft ist, dass die Uhr mit 20 Minuten startet).

## 0.36.1-beta – Titan-Kiste: mehr epische und legendäre Skins

**Anlass:** Kaliber96: „Aus der Titan-Kiste kommen kaum legendäre und epische Skins.“

**Ursache:** Die Kiste wählte bisher gleichmäßig aus allen Teilen, die man noch nicht hat: Skins, Hüte, Waffenskins, Spuren, Abschuss-Effekte und Tänze. Nur gut die Hälfte der 10 Plätze brachte überhaupt ein Teil, der Rest Münzen oder Pass-Punkte. Wer schon viele Skins besitzt, bekam deshalb vor allem Hüte, Spuren und Tänze.

**Änderung:**
- Skins und Waffenskins zählen in der Titan-Kiste dreifach. Auch beim sicheren legendären Teil kommen sie öfter, wenn es kein Teil mehr gibt, das nur in der Titan-Kiste steckt.
- 6 statt 5 von 10 Plätzen bringen ein Teil, dafür gibt es etwas weniger Münzen und Pass-Punkte.
- An der Seltenheit ändert sich nichts: 40 % legendär, 50 % episch, 10 % selten. Wer schon alles hat, bekommt weiter Juwelen.

**Gemessen (je 400 Kisten, epische und legendäre Skins / Waffenskins pro Kiste):**
- Neues Konto: 2,1 / 1,8 → 2,7 / 2,6
- Fortgeschritten (alles bis selten und die Hälfte von episch/legendär): 2,3 / 1,8 → 3,1 / 2,5
- Fast alles (85 % von episch/legendär): 1,0 / 1,8 → 1,6 / 2,1

**Tests:** `tests/belohnung.js` zählt epische und legendäre Skins und Waffenskins zusammen. Mit 0.36.0 sind es 3,8 bzw. 3,9 pro Kiste, die Prüfung schlägt fehl. Mit 0.36.1 sind es 5,2 bzw. 5,2, sie ist bestanden. Im Lauf mit 0.36.0 schlug außerdem „Tippen während des Aufladens überspringt nichts“ einmal fehl. Dieselbe Prüfung war im Gesamttest von 0.36.0 bestanden, daran hat sich nichts geändert.

**Nicht geprüft:** Dein echter Spielstand – wie viel du schon besitzt, weiß ich nicht. Die Kiste kann nur Skins geben, die du noch nicht hast.

## 0.36.0-beta – Gun Game: Waffen in zufälliger Reihenfolge, neu dabei Raketenwerfer und Jagdgewehr

**Anlass:**
- Wunsch von Kaliber96: „In Gun Game die Waffenauswahl zufällig machen“ und „komplett andere Waffen wie RPG oder Jagdgewehr“.

**Gun Game: jedes Match eine andere Reihenfolge**
- Die Reihenfolge der Waffen wird zu Beginn jedes Matches neu gewürfelt. Bis 0.35 war sie immer gleich (LMG zuerst, Blaster zuletzt). Der Blaster bleibt die letzte Stufe.
- Alle starten weiter mit derselben Waffe, nämlich der ersten gewürfelten Stufe.
- Online schickt der Gastgeber die Reihenfolge mit: Alle Mitspieler haben dieselbe.

**Zwei neue Waffen, nur im Gun Game**
- **Raketenwerfer:** eine Rakete je Ladung. Sie fliegt langsamer als eine Kugel und explodiert beim Aufprall, auch an Wänden und am Boden. Die Explosion erwischt auch, wer daneben steht, und den Schützen selbst etwas, wenn er zu nah dran ist. Abschuss-Geräusch wie der Raketenstart im Raketenkrieg.
- **Jagdgewehr:** Repetierer mit Holzschaft und Zielfernrohr, 5 Schuss, fast so stark wie das Scharfschützengewehr, aber schneller durchgeladen.
- Die Gun-Game-Leiter hat damit 22 statt 20 Stufen. Im Arsenal, bei den Bot-Waffen außerhalb des Gun Game und in der Zombie-Wunderkiste tauchen die beiden nicht auf.

**Tests**
- `tests/modi.js`: Reihenfolge unterscheidet sich zwischen Matches, Blaster bleibt letzte Stufe, Raketenwerfer und Jagdgewehr sind in der Leiter, Rakete explodiert, beide fehlen im Arsenal. Mit 0.35 schlagen 3 Prüfungen fehl, mit 0.36 alle 138 bestanden.
- `tests/sechs.js`: Gun Game mit sechs Fenstern online – alle haben dieselbe Reihenfolge. Mit 0.35 schlägt 1 Prüfung fehl, mit 0.36 alle 52 bestanden.
- Alle Spiel-Tests: 1321 bestanden, 0 fehlgeschlagen. Ein alter Spielstand lädt ohne Fehler.

**Nicht geprüft / offen**
- Spielgefühl und Ausgewogenheit der neuen Waffen nur im Testbrowser (gegen Bots) angesehen, nicht in echten Matches mit Menschen.
- Online nur im Testnetz (eigener Vermittlungsserver), nicht über den echten Dienst mit zwei Geräten.

## 0.35.0-beta – Titan-Kiste großzügiger; neue Bühne für Waffen und Skins; Admin-Menü sagt, warum ein Konto fehlt; Raketenkrieg: Heilen am Kern, klügere Bots

**Anlass:**
- Auftrag „Blechduell richtig gut machen“, achte Version. Wünsche von Kaliber96: in der eigenen Basis heilen können; Bots, die erst Verteidigung kaufen und dann öfter Raketen schießen; der „Kaufen“-Knopf, der am Handy auf anderen Knöpfen lag; ein komplett neuer Hintergrund für Waffen und Skins (die Waffe war dort schlecht zu sehen); mehr epische und legendäre Teile in der Titan-Kiste; und im Admin-Menü fehlten Geld und Juwelen eines Freundes („nicht erreichbar“).

**Titan-Kiste: mehr Legendäres, kaum noch Seltenes**
- Jedes Teil ist jetzt zu 40 % legendär, zu 50 % episch und zu 10 % selten – dazu wie bisher das sichere legendäre Teil. Gewöhnliche und ungewöhnliche Teile gab es auch vorher nicht; neu ist: Ist von der gewürfelten Stufe nichts mehr übrig, kommt die andere hohe Stufe dran, nie eine niedrige.
- Gemessen (500 Kisten, neues Konto): bis 0.34 waren 43 % der Teile legendär und 18 % selten, jetzt 50 % und 9 %.
- Wer schon fast alles besitzt, bekam bis 0.34 für 60.000 Münzen im Schnitt nur rund 1.250 Münzen, 32 Juwelen und Pass-Punkte. Jetzt wird jeder leere Teile-Platz zu 15–30 Juwelen: im Schnitt rund 140 Juwelen je Kiste. Viele Juwelen kündigt die Kiste beim Öffnen als episch (ab 50) bzw. legendär (ab 100) an.

**Neuer Hintergrund für Waffen und Skins**
- Arsenal und Inventar zeigen Waffen und Roboter jetzt auf einer Arcade-Bühne im Sonnenuntergang: große Sonne hinter der Bühne, Berge, ein leuchtendes Gitter als Boden. Drehteller, Lichtring und Strahlenfächer bleiben.
- Auch dunkle Waffenskins (Carbon, Obsidian) heben sich vor der Sonne deutlich ab. Dass die Waffe in der Vorschau gar nicht zu sehen war, ließ sich im Testbrowser mit 0.34 nicht nachstellen (in allen gemessenen Fenstergrößen sichtbar).

**Hauptmenü: Knopfreihe nach einem Match im Bild**
- Die linke Spalte (Profil, Pass, Kisten, Arsenal, Optionen …) beginnt oben und bleibt beim Rollen stehen. Bis 0.34 rutschte sie neben der hohen Match-Auswahl nach unten: bei 1280 × 720 lag die untere Knopfreihe 16 Bildpunkte unter dem Bildrand, bei 1000 × 600 136.
- In niedrigen Fenstern (bis 660 Bildpunkte hoch, z. B. Handy quer) fällt dafür der kleine Steuerungs-Hinweis unter dem Titel weg – sonst passte die Spalte mit dem Tagescode (ab Level 25) bei 1000 × 600 nicht ganz ins Bild.

**Admin-Menü: Konto eines Freundes**
- Antwortet ein Freund nicht, fragt das Menü ein zweites Mal mit mehr Zeit und prüft dann, ob sein Spiel überhaupt antwortet. Antwortet es, aber nicht auf die Admin-Anfrage, hat er fast sicher eine ältere Spielversion: Die Zeile sagt dann „antwortet nicht aufs Admin-Menü“ und darunter, was zu tun ist (Spiel aktualisieren) – ab 0.35 mit seiner Versionsnummer. Bis 0.34 stand in jedem Fall nur „nicht erreichbar“.
- Auch „nicht erreichbar“ und „abgelehnt“ haben jetzt einen Satz dazu (Spiel im Vordergrund offen? Gegenseitig als Freunde eingetragen?).

**Raketenkrieg: Heilen am eigenen Kern**
- Wer verletzt am Kern der eigenen Basis steht (bis etwa 3 Schritte vor der Kernwand), kann sich jetzt für Schrott heilen: Taste E, am Controller X, am Handy der Knopf HEILEN an der Stelle von „Kaufen“. Bisher kamen verlorene Lebenspunkte im Raketenkrieg erst mit dem nächsten Leben zurück.
- Preis: 1 Schrott je fehlendem Lebenspunkt, mindestens 20 (bei 40 von 100 Lebenspunkten also 60). Danach 10 Sekunden Pause.
- Unten steht, was es kostet („Heilen · 60 Schrott [E]“), was fehlt („Heilen · 50 Schrott – noch 40 fehlen“) oder wie lange es noch dauert („Heilen wieder in 7 s“). Mit vollen Lebenspunkten und am Kern des Gegners erscheint nichts.
- Wer schwer getroffen ist und nicht am eigenen Kern steht, bekommt einmal je Match den Tipp „Am eigenen Kern heilst du dich mit E – für Schrott“.
- Online: Der Gast drückt E, der Gastgeber heilt und bucht ab; Meldung und Pause kommen beim Gast an.
- Bots heilen sich auch, wenn sie verletzt an ihrem Kern stehen und genug Schrott übrig haben.

**Raketenkrieg: Bots spielen planvoller**
- Bots kaufen zuerst die Grundausstattung: Raketenabwehr, Geschützturm und Schrottpresse (fliegt schon eine Rakete heran, die Abwehr zuerst). Fehlt davon etwas, auch weil es zerstört wurde, sparen sie darauf.
- Danach legen sie Schrott für ihre nächste Rakete zurück und kaufen Waffen am Ständer nur noch von dem, was darüber hinaus übrig ist. Dauert das Sparen zu lange, starten sie die teuerste Rakete, die sie gerade bezahlen können. Im Endspurt geht der Schrott in Raketen statt in Ausbau.
- Gemessen (je 2 Partien, nur Bots, 10 Minuten vorgespult), Raketen je Bot-Seite und Minute: 1 gegen 1 von 0,96 auf 1,57; 3 gegen 3 von 2,6 auf 4,4; alle gegen alle von 0,80 auf 1,01. Waffenkäufe am Ständer (3 gegen 3, Gegnerseite): von 35 auf 2. Die erste Raketenabwehr stand im Schnitt nach rund 38 statt 74 Sekunden (1 gegen 1 und alle gegen alle).

**Handy: „Kaufen“ liegt nie mehr auf anderen Knöpfen**
- Hat man die Knöpfe unter „GUI anpassen“ vergrößert, lag „Kaufen“ an kleinen Handys auf „Nachladen“ und dem Fähigkeiten-Knopf (bis 32 Bildpunkte), der Fähigkeiten-Knopf auf dem Zielknopf (bis 51). Ein Tipper knapp neben die Mitte von „Kaufen“ löste dann die Fähigkeit aus. Beide Knöpfe suchen sich jetzt einen freien Platz, notfalls weiter weg vom Feuerknopf.

**Tests**
- Neue Prüfungen, die mit 0.34 fehlschlagen und mit 0.35 bestehen: `tests/belohnung.js` 2 (Titan-Anteile über 300 Kisten; viele Juwelen, wenn man alles besitzt), `tests/skins.js` 2 (Sonne auf der Bühne, volle und schnelle Grafik), `tests/online.js` 1 (Freund antwortet nicht aufs Admin-Menü: Zeile mit Grund statt „nicht erreichbar“), `tests/anzeige.js` 2 (linke Spalte im Bild, auch gerollt), `tests/touch.js` 2, `tests/raketen.js` 10 (Heilen, Bot-Einkauf).
- Alter Spielstand (Münzen, Juwelen, Besitz, Waffen-Aufsätze, Kisten) lädt ohne Fehler.
- `npm test`: 698 Prüfungen bestanden. Zwei davon (linke Spalte bei 1000 × 600 mit Tagescode) schlugen im Gesamtlauf zuerst fehl; nach dem Nachtrag (Hinweis in niedrigen Fenstern ausgeblendet) bestehen `tests/anzeige.js` (26), `tests/modi.js` (134) und `tests/feinschliff.js` (28) einzeln. Eine Prüfung in `tests/belohnung.js` war zu streng (eine Titan-Kiste kann jetzt nur aus Juwelen bestehen) und wurde angepasst.

**Nicht geprüft / offen**
- Echte Handys und Grafikkarten: Bühne und Menü nur im Testbrowser (ohne Grafikkarte) angesehen.
- Admin-Menü mit dem Kumpel selbst: nicht geprüft, ob er wirklich eine ältere Version hat – die neue Zeile sagt es ihm jetzt.
- Bot-Messung nur je 2 Partien pro Aufstellung, vorgespult ohne echten Gegner.
- Ein Lauf von `tests/belohnung.js` brach einmal bei „Kisten öffnen in 3D“ ohne Fehlermeldung ab; der nächste lief durch. Ursache nicht geklärt.

## 0.34.0-beta – Englisch auch auf älteren iPhones; Symbole und Perk-Tafel vollständig; Esc schließt Fenster im Menü

**Anlass:**
- Auftrag „Blechduell richtig gut machen“, siebte Version. Diesmal: ein vollständiger Rundgang auf Englisch und auf Deutsch (PC und Handy-Ansicht, je Durchgang über 1.100 geschriebene und gemalte Texte) und die Frage, was ältere iPhones vom Spiel zeigen.

**Ältere iPhones (iPhone 6s, 7, erstes SE und alle iPhones bis iOS 16.3)**
- **Englisch blieb komplett deutsch.** Die Übersetzung benutzt ein Suchmuster, das der Browser dieser Geräte nicht kennt (Safari erst ab 16.4). Dort schlug schon das Anlegen fehl; das Spiel lief weiter, aber ohne Übersetzung. Jetzt gibt es für solche Geräte einen zweiten Weg ohne dieses Muster. Beide Wege liefern dasselbe: verglichen für alle Wörterbuch-Einträge in neun Satzmustern (14.985 Texte, keine Abweichung).
- **Farben und Kästen fehlten.** Viele Farben in Shop, Kiste und Blech-Pass mischt das Spiel mit einer Angabe, die Safari erst ab 16.2 kennt. Ältere Geräte ließen die ganze Angabe fallen: Shop-Kacheln ohne Hintergrund, der Gewinn aus der Kiste ohne Kasten und mit unsichtbarem Namen, die Karten in der Übersicht ohne Hintergrund, Rahmen und farbige Leiste. An jeder dieser 31 Stellen steht jetzt zusätzlich eine einfachere Fassung, die nur solche Browser benutzen. Auf heutigen Geräten ändert sich nichts (Gegenprobe im Test).
- **Tagesshop:** In schmalen Kacheln überdeckten sich die Schilder „Nur hier“ und der Rabatt: nachgestellt am kleinsten iPhone (568 × 320) um bis zu 34 Bildpunkte, bei 667 × 375 um 17. Am kleinsten Handy berührten sie sich auch auf heutigen Geräten (bis 2 Bildpunkte). Jetzt bleiben überall mindestens 3 Bildpunkte Abstand.
- **Blech-Pass:** Die Zeichen (✺ usw.) waren auf iOS 15 überall 22 Bildpunkte groß – am kleinsten iPhone fast so groß wie ihr Kästchen (28), am iPad verloren klein (Kästchen 143). Jetzt richten sie sich nach der Fenstergröße: 14 Bildpunkte am kleinsten iPhone (heutiges Gerät: 14), 52 am iPad (heutiges Gerät: 65).
- Im Arsenal ist die Silbentrennung langer Namen jetzt auch in der Schreibweise angegeben, die Safari bis Version 17 braucht. Geprüft ist das nicht: Safari lief in keinem Test.
- **Wichtig:** Das alles ist im Testbrowser nachgestellt. Er bekommt die drei Dinge weggenommen, von denen bekannt ist, dass sie diesen Geräten fehlen. Ein echtes älteres iPhone hat das Spiel in dieser Fassung nicht gesehen; fehlt dort noch etwas anderes, zeigt es diese Prüfung nicht.

**Symbole der Fähigkeiten**
- 15 von 44 Fähigkeiten hatten kein Symbol: im Match bei den eigenen Fähigkeiten unten links (dort blieb eine Lücke) und auf der Perk-Tafel in der Trainingshalle. Betroffen waren Schnelllader, Sprungfedern, Frostmunition, Koloss, Winzling, Zielsuchkopf, Splitter, Granatwerfer, Kreiselklingen, Stachelpanzer, Sanitäter, Raketenstiefel, Minenleger, Ruhepuls und Kanonenkugel. Ursache: In der Zeichnung stand eine Angabe doppelt; als eigenes Bild lädt der Browser sie dann nicht. Auf den Upgrade-Karten fiel das nicht auf.
- Dasselbe bei zwei von zehn Ereignis-Bildern (Mondschwerkraft, Mini-Roboter).
- Jetzt laden alle 44 Symbole und alle 10 Ereignis-Bilder.

**Perk-Tafel in der Trainingshalle („ALLE PERKS“)**
- Namen wurden Buchstabe für Buchstabe gekürzt („Geisterkug“, „Kreiselkli“, „Kettenblit“), Beschreibungen endeten nach zwei Zeilen mitten im Satz. Gemessen mit 0.33: Auf Deutsch waren 29 von 44 Karten gekürzt. Auf Englisch fehlte bei 35 von 44 Karten der Name oder ein Teil der Beschreibung, und es standen deutsche Wörter auf der Tafel.
- Jetzt steht auf jeder Karte der ganze Name (bei Bedarf in zwei Zeilen oder etwas kleiner) und die ganze Beschreibung (bis zu drei Zeilen), auf Englisch vollständig englisch. Geprüft für alle 44 Karten in beiden Sprachen.

**Englisch: Lücken aus dem Rundgang**
- Zombies: Die Kreide-Schilder der Wandwaffen trugen deutsche Namen („PUMP-SCHROTFLINTE“, „SCHARFSCHÜTZENGEWEHR“ … – 7 Schilder). Gun Game: Der Waffenname beim Aufstieg war deutsch („M4 TAKTISCH“). Ursache in beiden Fällen: Der Name wurde erst in Großbuchstaben verwandelt und stand so nicht mehr im Wörterbuch. Auf dieselbe Art behoben sind der Waffenname im Blitz („Neue Waffe“) und der Name der Spezialfähigkeit über der Figur.
- Einzelne Texte: „Da rumpelt was …“ (Kiste) und „Mausrad“ (Tastenliste in den Optionen).

**Reiter im Arsenal und im Shop**
- Im Arsenal passte „Attachments“ in keiner Fenstergröße in seinen Knopf (am Handy 667 × 375 ragte es 32 Bildpunkte hinaus; zu lesen war „Attachme“), „Aufsätze“ nicht auf Handys bis 667 Bildpunkte Breite (bis 15 Bildpunkte). Im Shop ragte „Waffenskins“ am kleinsten Handy 15 Bildpunkte hinaus.
- Gemessen mit 0.33 in 12 Fenstergrößen, auf Deutsch und Englisch (240 Reiter): 34 hatten weniger als 4 Bildpunkte Platz bis zum Knopfrand oder ragten hinaus. Jetzt: keiner – der knappste hat 5 Bildpunkte Platz.
- Im Arsenal richtet sich die Breite der vier Reiter jetzt nach der Länge des Wortes (auf Englisch immer, auf Deutsch nur in schmalen Fenstern – am PC sieht es aus wie bisher), und die Schrift wird in schmalen Listen etwas kleiner (am kleinsten Handy 10,5 Bildpunkte auf Englisch, 12,4 auf Deutsch). Im Shop bleiben die sechs Reiter gleich breit; in schmalen Listen wird die Schrift so viel kleiner, dass „Waffenskins“ und „Weapon skins“ in eine Zeile passen (am kleinsten Handy 11,2 Bildpunkte auf Deutsch und 10,2 auf Englisch; auf Deutsch ab 667 Bildpunkten Fensterbreite wie bisher 14). Bisher stand „Weapon skins“ auf Handys in zwei Zeilen, und die obere Reihe der Reiter war höher als die untere.

**Bedienung**
- **Esc im Hauptmenü:** Esc schließt jetzt das oberste Fenster (Shop, Arsenal, Inventar, Pass, Profil, Freunde, Optionen …) – so wie B am Controller. Bisher tat Esc dort nichts. Die Lobby bleibt ausgenommen, damit ein versehentliches Esc sie nicht schließt.
- **Pause-Fenster am PC:** „EINSTELLUNGEN“ stieß an beide Ränder seines Knopfs (2 Bildpunkte Abstand). Das Fenster ist jetzt etwas breiter (450 statt 420 Bildpunkte), der Abstand beträgt 11 Bildpunkte.
- **Kiste:** Ein Tipper zählt erst, wenn der gezeigte Gewinn aufgedeckt ist. Bisher konnte man auf langsamen Geräten einen Gewinn überspringen, ohne ihn gesehen zu haben: Das Aufdecken kam dort später als der nächste erlaubte Tipper (im Testbrowser gemessen: Aufdecken nach 0,5 bis 1,75 Sekunden statt nach 0,43; in 2 von 5 Kisten übersprungen). Bleibt das Aufdecken einmal ganz aus, geht es nach 2,5 Sekunden trotzdem weiter.
- **Tutorial:** Im Countdown wird das Schild mit dem Kartennamen nicht mehr gemalt. Es lag hinter dem Tutorial-Kasten und schien durch ihn hindurch.

**Tests**
- Neu: `tests/anzeige.js` (24 Prüfungen: Symbole, Perk-Tafel, englische Namen, Esc im Menü, Pause-Fenster, Reiter, Tastenliste). Mit 0.33 schlagen 13 davon fehl, mit 0.34 keine.
- Neu: `tests/altgeraete.js` (14 Prüfungen: Übersetzung auf beiden Wegen, Farben in Shop, Kiste und Pass, Tagesshop, Pass-Zeichen, Gegenprobe wie auf heutigen Geräten). Mit 0.33 schlagen 9 davon fehl, mit 0.34 keine.
- `tests/belohnung.js`: Die Prüfung „Besitzt man alles, gibt die Kiste Münzen, Pass-Punkte und Juwelen“ hing vom Zufall ab. Sie sah eine einzige Titan-Kiste an; ob Münzen darin sind, entscheidet aber das Würfeln (in etwa 1 von 74 Kisten sind keine dabei). Genau das traf im großen Testlauf zu dieser Version ein. Jetzt werden 300 Kisten gewürfelt: Juwelen in allen, Pass-Punkte und Münzen in fast allen, nie ein Gegenstand, den man schon hat. Am Spiel ändert das nichts.
- `tests/belohnung.js`: 3 neue Prüfungen zur Kiste (Tipper vor dem Aufdecken, danach, Aufdecken bleibt aus), zusammen 75. Mit 0.33 schlagen diese 3 fehl. Alle Kisten-Schritte der Datei warten jetzt, bis der Gewinn aufgedeckt ist, statt in festem Takt zu tippen.
- `tests/tutorial.js`: 2 neue Prüfungen (Countdown gemalt, kein Karten-Schild). Mit 0.33 schlägt die zweite fehl.
- `tests/maus.js`: 4 neue Prüfungen (zurück im Hauptmenü, Esc schließt Arsenal und Optionen mit echter Taste, Gegenprobe im leeren Menü), zusammen 29. `tests/online.js`: 1 neue Prüfung (Esc bei offenem Lobby-Fenster ändert nichts).
- Alter Spielstand: Ein Spielstand aus 0.33 (Level 138, 55.191 Münzen, 321 Juwelen, alle 147 Gegenstände im Besitz) lädt in 0.34 vollständig – keine Abweichung, keine Fehlermeldung.
- Testlauf mit der endgültigen Spieldatei: `npm test` (25 Testdateien) brach nach der 9. Datei ab: 668 Prüfungen bestanden, 1 fehlgeschlagen – die vom Zufall abhängige Kisten-Prüfung oben. Die übrigen 16 Dateien liefen danach einzeln: 616 von 616 bestanden. `tests/belohnung.js` einzeln: 75 von 75, mit der neuen Prüfung (300 Kisten) ebenfalls 75 von 75. Zusammen 1.285 Prüfungen in 25 Testdateien; einen Durchlauf in einem Stück gab es nicht.
- `npm run test:maus`: Die zwei neuen Esc-Prüfungen schlugen zuerst fehl (27 von 29), auch in einer Wiederholung. Ursache war die Prüfung selbst: Sie klickte auf Arsenal und Optionen, die nach einem Match bei 1000 × 600 unter dem Bildrand liegen (siehe unten). Sie rollt jetzt wie ein Spieler erst zum Knopf: 29 von 29.

**Nicht geprüft / offen**
- Ältere iPhones: nur nachgestellt, siehe oben. Safari selbst (auch ein aktuelles) lief in keinem Test; geprüft wird in Chromium.
- Englisch: Der Waffenname im Blitz und der Name der Spezialfähigkeit über der Figur sind auf dieselbe Art behoben wie die Schilder im Zombie-Modus, aber nicht eigens geprüft. Ebenso „Something is rumbling …“.
- Kleinstes Handy (568 × 320), Raketenkrieg, unverändert: Die Uhr verdeckt die ersten Buchstaben von „Deine Basis“, Warnungen laufen quer über Uhr und Zielknopf, „Schrott · +5/s“ liegt unter dem Nachladen-Knopf. Neu gemessen: Bei 844 × 390 (häufige Handy-Größe) sind lange Durchsagen wie „GEGNER HAT DEN FUNKTURM!“ breiter als der freie Platz und laufen unter die Karte und über Basis-Balken und Schrott-Anzeige. Für die nächste Version vorgemerkt.
- Shop: Bei Hüten stehen für einen Augenblick zwei Buchstaben in der Kachel, bevor das Bild da ist. Nicht geändert.
- Esc im Menü ist mit echten Tasten nur in Chromium unter Linux geprüft, nicht im Windows-Launcher.
- Hauptmenü nach einem Match (PC, kleinere Fenster): Rechts steht dann die Match-Auswahl (884 Bildpunkte hoch), die linke Spalte rutscht dadurch nach unten. Bei 1280 × 720 liegt die untere Knopfreihe (Arsenal, Optionen …) 16 Bildpunkte unter dem Bildrand, bei 1000 × 600 136 – man muss rollen. Gefunden im Testlauf, mit 0.33 genauso. Für die nächste Version vorgemerkt.
- Online als Gastgeber und Gast ist im Rundgang weiterhin offen.
- Echte Handys und Tablets: Alles ist im Testbrowser (Chromium) in der Handy-Ansicht gemessen.

## 0.33.0-beta – Controller: Kisten gehen auf, Tutorial nennt die Controller-Tasten; Countdown und Hinweise verdecken nichts mehr

**Anlass:**
- Auftrag „Blechduell richtig gut machen“, sechste Version. Diesmal der dritte Teil des Rundgangs: alle Fenster mit dem Controller, dazu drei Anzeige-Funde aus den Fotos der letzten Version.

**Controller**
- **Kisten gingen mit dem Controller nicht auf.** Im Kisten-Fenster gibt es zuerst keinen Knopf, nur die Kiste zum Antippen – und die kannte der Controller nicht. Gemessen mit 0.32: Nach dreimal A stand die Kiste unverändert da (0 Tipper gezählt); weiter ging es nur mit Maus oder Finger. Jetzt wirkt A wie ein Tipper: dreimal A öffnet die Kiste, A zeigt den nächsten Gewinn, am Ende sitzt der Auswahlrahmen auf „Weiter“.
- Die Hinweise unter der Kiste nennen dabei die Taste: „Drück A!“, „A für mehr“, „Drück A“ statt „Tippen!“, „Tippen für mehr“, „Tippen“ (PlayStation-Controller: ✕). Mit Maus und Finger bleibt es bei „Tippen“.
- Wer schnell drückt, klickt die Übersicht der Gewinne nicht versehentlich weg: A zählt dort erst 0,7 Sekunden nach ihrem Erscheinen.
- **Upgrade-Auswahl nach der Runde:** Der Auswahlrahmen sitzt jetzt von selbst auf der ersten Karte. Bisher erschien er erst nach einem Tastendruck, weil die Karten noch einblendeten, als der Controller nach ihnen suchte. Dasselbe galt für alle Fenster, deren Knöpfe erst einen Augenblick später erscheinen.
- **Einladung und Update-Angebot:** Lädt ein Freund in seine Party ein, erscheint oben ein Kasten mit „Beitreten“ und „Später“. Mit dem Controller kam man an diese Knöpfe nicht heran; dasselbe galt für das Angebot „Neue Version verfügbar“. Jetzt springt der Auswahlrahmen auf den Kasten: A drückt den gewählten Knopf, B heißt „Später“, danach steht der Rahmen wieder auf dem Knopf von vorher. Der Kasten erscheint von selbst, mitten im Bedienen – deshalb zählen A und B dort erst nach 0,7 Sekunden, damit ein Druck, der noch dem Menü galt, die Einladung nicht annimmt oder wegwischt. Mitten im Match bleibt der Controller beim Spiel: erst Start (Pause), dann antworten – so wie man mit der Maus erst Esc drückt. Noch einmal Start führt zurück ins Spiel.
- **Tutorial:** Alle acht Schritte haben eigene Texte für den Controller („Bewege den rechten Stick, um dich umzusehen.“, „Springe zweimal mit A.“, „Lade deine Waffe mit X nach.“ …). Bisher standen dort die Texte für Maus und Tastatur. Wechselt man mitten im Tutorial zwischen Controller und Maus, wechselt der Text mit. PlayStation-Controller sehen ihre Zeichen (✕, ○, □, L2, R2). Alle Texte gibt es auch auf Englisch.
- **Auswahlrahmen am Bildrand:** Lag der gewählte Knopf am Rand eines Fensters zum Rollen, war sein Rahmen abgeschnitten – zum Beispiel bei „Los geht’s“ ganz unten oder bei den Reitern im Profil ganz oben. Gemessen mit 0.32 im Rundgang durch 30 Fenster: am PC (1280 × 720) in 8 Fenstern, in Handygröße (844 × 390) in 18. Jetzt hält der gewählte Knopf 12 Bildpunkte Abstand zum Rand; in beiden Größen ist der Rahmen in allen 30 Fenstern ganz zu sehen.
- Rundgang mit dem Controller durch alle Fenster in PC- und Handygröße (Menü, Profil, Optionen, Blech-Pass, Kisten, Arsenal, Inventar, Shop, Freunde, alle acht Spielarten-Menüs, Mehrspieler, Pause, Einstellungen im Match, Upgrade-Auswahl, Basis-Menü, Endbildschirm, Zombies, Tutorial, Sonderangebot, Map & Regeln): Jeder Knopf ist mit dem Steuerkreuz erreichbar, B geht überall zurück, wo es einen Zurück-Knopf gibt.

**PC: Hinweis „Klick ins Bild“ lag auf Leben und Munition**
- Solange die Maus den Blick noch nicht steuert, zeigt das Spiel „Klick ins Bild: Maus fängt den Blick“. Der Hinweis lag mitten in der Anzeige für Leben und Munition (1280 × 720: seine Unterkante 40 Bildpunkte unter deren Oberkante). Im Countdown ist der Text länger; in einem kleinen Fenster (640 × 360) ragte er links und rechts je 25 Bildpunkte aus dem Bild.
- Jetzt steht er über der Anzeige, im Spiel wie im Countdown. In schmalen Fenstern wird die Schrift kleiner, bis der Text passt. Steht dort gerade eine Meldung, rückt der Hinweis darüber.

**Zombies: Rundenanzeige lag über „Abschüsse · Schaden“**
- Die roten Rundenstriche (ab Runde 6 die Rundenzahl) lagen in flachen Fenstern über der Anzeige „Abschüsse · Schaden“ links im Bild. Gemessen mit 0.32 in Runde 3 und Runde 7: 667 × 375 um 4 Bildpunkte (nur Runde 3), 844 × 390 um 22 und 12, 932 × 430 um 32 und 22, am PC im flachen Fenster (1280 × 500) um 13 und 2.
- Jetzt beginnt die Rundenanzeige immer unter dieser Anzeige. Gemessen in sieben Handy- und Tablet-Größen und zwei PC-Fenstern: keine Überdeckung mehr.

**Countdown am kleinen Handy und im kleinen Fenster**
- Vor jedem Match zeigt ein Schild den Namen der Karte. Auf kleinen Handys lag es auf den Punkteanzeigen am oberen Rand. Gemessen mit 0.32 in der Handy-Ansicht, 7 Spielarten × 6 Fenstergrößen (42 Fälle): in 22 Fällen auf den Punkteanzeigen (bis 667 × 375 in jeder Spielart, bei zwei Reihen Punkteanzeigen um bis zu 38 Bildpunkte), in 9 Fällen auf der Uhr (Raketenkrieg und Blitz, bis 932 × 430, um bis zu 24 Bildpunkte).
- Im Raketenkrieg lief außerdem der Tipp zum Waffenständer quer über die große Countdown-Zahl (568 × 320: 14 Bildpunkte, 640 × 360: 2) und reichte am kleinsten Handy bis an beide Bildränder.
- Jetzt steht das Schild unter den Punkteanzeigen und unter der Uhr, die Zahl darunter und der Tipp unter der Zahl. Ist dafür im Countdown kein Platz (568 × 320), erscheint der Tipp erst danach, dann aber die vollen sechs Sekunden. Passt er nicht in die Bildbreite, wird seine Schrift kleiner.
- Am PC war dasselbe im kleinen Fenster zu sehen (640 × 360: Schild in allen 7 Spielarten auf den Punkteanzeigen; 900 × 500: im Raketenkrieg und im Blitz auf der Uhr).
- Gemessen mit der endgültigen Datei: In allen 42 Handy-Fällen und allen 21 PC-Fällen (7 Spielarten × 3 Fenstergrößen) überdeckt sich nichts mehr. Zwischen Schild und Zahl bleiben mindestens 8 Bildpunkte, zwischen Zahl und der Anzeige für Leben und Munition mindestens 14. Im großen Fenster (1280 × 720) und am Tablet steht alles, wo es vorher stand.

**Tests**
- `tests/controller.js`: 25 neue Prüfungen (Kiste, Upgrade-Auswahl, Tutorial-Texte, Hinweis „Klick ins Bild“, Einladung und Update-Angebot), zusammen 84. Mit 0.32 schlagen 19 davon fehl, mit 0.33 keine.
- `tests/touch.js`: 4 neue Prüfungen (Rundenanzeige in Zombies in sieben Fenstergrößen, Countdown am kleinen Handy in Deathmatch und Raketenkrieg), zusammen 38. Mit 0.32 schlagen genau diese 4 fehl, mit 0.33 keine.
- Spielstand: Ein Spielstand, den 0.32 geschrieben hat (Münzen, Juwelen, Level, alle Skins, Hüte, Waffenskins, Spuren, Effekte, Tänze, Waffen-Teile, Pass), lädt in 0.33 ohne Abweichung.
- Zwei Prüfungen warten jetzt auf das Ereignis statt auf die Uhr. Anlass: Im großen Testlauf zu dieser Version schlugen drei Prüfungen fehl, die einzeln vorher bestanden waren. Bei der Kiste ist die Ursache gemessen und liegt an der Prüfung, nicht am Spiel. Bei der Granate spricht alles dafür; ganz geklärt ist es nicht.
  - `tests/granate.js` („Zündet erst nach einer Weile“): Die Prüfung sah 4 Sekunden nach dem Landen nach, ob die Granate geknallt hat. In diesem einen Lauf knallte sie erst kurz danach; der Schaden am Gegner stimmte. Eine Wiederholung scheiterte auf dieselbe Art an der zweiten Wartezeit (8 Sekunden). Der Testbrowser rechnet die Grafik ohne Grafikkarte; liefert er zu wenige Bilder, läuft die Spielzeit langsamer als die echte Zeit. Warum er in diesen zwei Läufen so stark stockte, ist nicht geklärt: In drei Nachmessungen kam der Knall pünktlich (nach 0,55 bis 0,68 Sekunden bei 0,65 Sekunden Rest-Zündzeit), einzelne Bilder dauerten dabei bis 0,73 Sekunden. Der Granaten-Code ist gegenüber 0.32 unverändert. Die Prüfung wartet jetzt bis zu 20 und 30 Sekunden auf den Knall; danach sechs Läufe hintereinander bestanden (vier mit 0.33, zwei mit 0.32).
  - `tests/controller.js` (Kiste, zwei Prüfungen): Die Prüfung drückte alle 0,6 Sekunden A. Das Spiel deckt einen Gewinn 0,43 Sekunden nach seinem Erscheinen auf, A zählt nach 0,45 Sekunden wieder. Im Testbrowser kam das Aufdecken gemessen erst nach 0,5 bis 1,75 Sekunden; in 2 von 5 Kisten ging es deshalb weiter, bevor der erste Gewinn aufgedeckt war, und der Hinweis „A für mehr“ erschien nie. Die Prüfung wartet jetzt wie ein Spieler, bis der Gewinn aufgedeckt ist: in 0 von 5 Kisten übersprungen, danach drei von drei Läufen der ganzen Datei bestanden.
- Testlauf mit der endgültigen Spieldatei: `npm test` brach nach der 16. von 23 Testdateien ab (961 Prüfungen bestanden, 1 fehlgeschlagen – die Granaten-Prüfung oben). Die übrigen 7 Dateien liefen danach einzeln: 277 bestanden, 2 fehlgeschlagen (die beiden Kisten-Prüfungen oben). Mit den geänderten Prüfungen bestehen beide Dateien (Granate 34 von 34, Controller 84 von 84). Das sind zusammen 1.241 Prüfungen in 23 Testdateien; einen zweiten vollständigen Durchlauf in einem Stück gab es nicht. `npm run test:maus`: 25 von 25.

**Nicht geprüft / offen**
- Echte Controller: Geprüft ist mit einem nachgebildeten Controller im Testbrowser (Xbox-Belegung). PlayStation-Controller erkennt das Spiel am Gerätenamen; mit einem echten Gerät ist das nicht geprüft.
- Mit dem Controller gehen weiterhin nicht: der Chat (braucht eine Tastatur) und „GUI anpassen“ (nur mit dem Finger). Die Einladung ist mit einer nachgestellten Einladung geprüft, bis zum Druck auf „Beitreten“; der Weg danach in eine echte Lobby und Online als Gastgeber und Gast sind mit dem Controller noch nicht durchgespielt.
- Countdown: Die Unterzeile des Karten-Schilds („RAKETENKRIEG · ZERSTÖRE DIE GEGNERISCHE BASIS“) ist auf kleinen Handys wie bisher breiter als das Schild. Im Raketenkrieg verdeckt das Schild am Handy während des Countdowns den linken Teil des Lebensbalkens der eigenen Basis. Die Ereignis-Karte (Klassik ab Runde 2) ist auf kleinen Handys nicht nachgemessen.
- Kleinstes Handy (568 × 320), Raketenkrieg, unverändert: Die Meldungszeile steht im laufenden Spiel auf Höhe des Fadenkreuzes, und die Uhr verdeckt die ersten Buchstaben von „Deine Basis“.
- Tutorial, unverändert: In den drei Sekunden Countdown scheint das Karten-Schild schwach durch den Tutorial-Kasten.
- Kiste auf langsamen Geräten: Wer weiterdrückt oder weitertippt, während das Bild gerade hängt, kann einen Gewinn überspringen, bevor er aufgedeckt ist (er steht danach in der Übersicht). Das war schon vor 0.33 so, auch mit Maus und Finger; gemessen ist es nur im Testbrowser. Für 0.34 vorgemerkt.
- Echte Handys und Tablets: Alles ist im Testbrowser (Chromium) in der Handy-Ansicht gemessen.

## 0.32.0-beta – Handy und Tablet: Tipper kommen beim richtigen Knopf an; Upgrade-Karten und Basis-Menü ganz lesbar

**Anlass:**
- Auftrag „Blechduell richtig gut machen“, fünfte Version. Diesmal der zweite Teil des Rundgangs: die Steuerung mit dem Finger, in allen Spielarten und in sieben Fenstergrößen vom kleinen Handy (568 × 320) bis zum Tablet (1180 × 820).

**Touch-Steuerung: Knöpfe lagen übereinander**
- **Zombies:** Die drei Waffenplätze standen als Liste rechts im Bild – genau über „Öffnen/Kaufen“, „Nachladen“ und dem oberen Teil von „Schießen“. Ein Tipper dort wechselte die Waffe. Gemessen am Handy (844 × 390) mit drei Waffen: Ein Tipper mitten auf „Öffnen“ öffnete die Tür nicht, ein Tipper mitten auf „Nachladen“ lud nicht nach, ein Finger oben auf dem Feuerknopf schoss nicht. Am Tablet (1024 × 768) traf es „Nachladen“.
- Jetzt stehen die Waffenplätze als Zeile nebeneinander: am Handy direkt über der Anzeige für Leben und Munition, am Tablet rechts unter den Punkten. Der Hinweis „Tür öffnen · 750“ steht am Handy über dieser Zeile.
- **„Öffnen/Kaufen“ (Zombies, Raketenkrieg):** Der Knopf lag am Handy über „Nachladen“ und über dem Fähigkeiten-Knopf. Im Raketenkrieg löste ein Tipper mitten auf „Kaufen“ die Fähigkeit aus und kaufte nichts. Jetzt sucht sich der Knopf einen freien Platz: am Handy unten zwischen „Springen“ und „Granate“, am Tablet wie bisher über dem Feuerknopf. Das gilt auch für eine eigene Anordnung („GUI anpassen“): Liegt dort ein Knopf, weicht „Kaufen“ aus.
- **Wer bekommt den Tipper?** Bisher prüfte das Spiel die Knöpfe in fester Reihenfolge; der erste, dessen Tippfläche traf, bekam den Tipper – auch wenn der Finger mitten auf einem anderen Knopf lag. Jetzt bekommt ihn der Knopf, dem der Finger am nächsten ist (gemessen an der Größe des Knopfs).
- **Kleine Handys (bis 667 Bildpunkte Breite):** Der Fähigkeiten-Knopf berührte den Zielknopf; ein Tipper auf seinen linken Rand schaltete das Zielen um. Jetzt sitzt er mittig zwischen Zielknopf und „Nachladen“, mit 7 Bildpunkten Abstand (568 × 320).
- Gemessen in allen 8 Spielarten und 7 Fenstergrößen (56 Fälle): Mit 0.31 überdeckten sich in 12 Fällen gezeichnete Knöpfe um mehr als einen Bildpunkt (Zombies in allen sieben Größen, Raketenkrieg in fünf), zusammen 42 Paare, um bis zu 47 Bildpunkte. Dazu kam auf kleinen Handys die Berührung von Fähigkeiten- und Zielknopf (1 Bildpunkt; Deathmatch, Team-Deathmatch, Raketenkrieg). Jetzt überdeckt oder berührt sich in keinem der 56 Fälle etwas, und kein Knopf ragt aus dem Bild.

**Meldungen verdecken im Match nichts Wichtiges mehr**
- Meldungen („M4A1!“, „Die Waffe ist wieder in der Wunderkiste verschwunden.“) erschienen am unteren Bildrand – im Match genau über Leben und Munition. Jetzt stehen sie im Match über dieser Anzeige, auch am PC.
- Im Zombie-Modus am Handy liegt dort die Zeile mit den Waffenplätzen. Dort erscheint die Meldung an der Stelle des Hinweises „Tür öffnen · 750“; der Hinweis macht so lange Pause.
- Im Match darf eine Meldung so breit werden wie ihr Text. Bisher war sie höchstens halb so breit wie das Bild und brach am Handy unnötig in zwei Zeilen um.

**Raketenkrieg: Basis-Menü auf kleinen Handys**
- Auf den neun Raketen-Karten war der Preis der Titan-Rakete („1.500“) abgeschnitten, sobald das Fenster höchstens 640 Bildpunkte breit war. Die Namen „Tarnkappe“ (bis 640 Bildpunkte Breite) und „Schwarm“ (bis 600) endeten mit „…“.
- In Fenstern bis 340 Bildpunkte Höhe (kleine Handys, Handy-Browser mit Adressleiste) lag die Raketen-Reihe 15 bis 55 Bildpunkte unter dem sichtbaren Teil des Menüs; die Preise sah man erst nach dem Rollen.
- Jetzt sind die Karten dort etwas enger und flacher. Gemessen in neun Fenstergrößen (568 × 320 bis 1024 × 768), auf Deutsch und Englisch: kein Name und kein Preis abgeschnitten, beide Reihen ohne Rollen im Bild. Die kleinste Schrift eines Namens ist 8 Bildpunkte („Tarnkappe“ bei 568 × 320); „Robo-Kapsel“ bricht wie bisher in zwei Zeilen um.

**Upgrade-Auswahl (Runden, Deathmatch)**
- **Abgeschnittene Namen – auf jedem Gerät, auch am PC:** Ein langes Wort ragte über den Kartenrand. Betroffen waren „Selbstreparatur“, „Sprenggeschosse“, „Dreifachsprung“, „Kreiselklingen“ und „Raketenstiefel“; acht weitere Namen stießen an den Rand. Jetzt wird die Schrift so weit kleiner, bis der Name passt (am PC nie unter 14 Bildpunkte, alle Namen einzeilig). Auf schmalen Karten bricht der Name an einer sinnvollen Stelle mit Trennstrich um: „Selbst-reparatur“. Auf Englisch war nichts abgeschnitten.
- **Vierte Karte am Handy:** Wer eine Runde verliert, bekommt vier Karten zur Wahl. In Fenstern schmaler als rund 790 Bildpunkte rutschte die vierte Karte in eine zweite Reihe unter den Bildrand (640 × 360: bis zu 224 Bildpunkte darunter, 568 × 320: bis zu 261). Jetzt stehen immer alle Karten in einer Reihe; sie sind dann 128 bis 180 Bildpunkte breit.
- Am Handy lag die Überschrift unter den Knöpfen am oberen Rand (844 × 390: um 9 Bildpunkte, 640 × 360 und 568 × 320: um 34). Jetzt beginnt sie darunter; die Karten sind in niedrigen Fenstern etwas flacher.
- Gemessen mit allen 44 Upgrades in sieben Fenstergrößen, auf Deutsch und Englisch: kein Name ragt über seinen Platz. Offen bleibt: Im kleinsten Fenster (568 × 320) liegen bei vier Karten mit sehr langen Beschreibungen bis zu 27 Bildpunkte der Reihe unter dem Bildrand; dort kann man rollen.

**Zwei Kleinigkeiten**
- **Einstellungen im laufenden Match:** Die Überschrift lag über den Punkteanzeigen, und das Spielbild schien so stark durch, dass Text schlecht zu lesen war. Jetzt beginnt das Fenster unter den Anzeigen, und das Spielbild dahinter ist stärker abgedunkelt (Deckkraft 74 statt 55 Prozent). Man sieht es weiterhin, zum Beispiel beim Einstellen des Sichtfelds.
- **Zombies:** „AM BODEN! Halte durch …“ stand auch dann noch da, wenn das Spiel schon verloren war – mitten über „Überrannt!“ und hinter dem Endbildschirm. Jetzt verschwindet es mit dem Spielende.

**Tests**
- Neu: `tests/touch.js` (34 Prüfungen, läuft bei `npm test` mit). Der Test tippt und hält mit echten Berührungen in der Handy-Ansicht des Testbrowsers. Mit 0.31 schlagen 22 der 34 Prüfungen fehl.
- Spielstand: Ein Spielstand, den 0.31 geschrieben hat (Münzen, Juwelen, Level, alle Skins, Hüte, Waffenskins, Spuren, Effekte, Tänze, Waffen-Teile, Pass), lädt in 0.32 ohne Abweichung.
- `npm test` mit der endgültigen Datei: 1.210 Prüfungen in 23 Testdateien bestanden, keine fehlgeschlagen (66 Minuten). `npm run test:maus`: 25 von 25.
- Bildrate: Im großen Testlauf war der Testrechner langsamer als sonst (43 statt rund 50 Bilder je Sekunde; bei achtfacher CPU-Drossel 10, deshalb liefen dort zwei Tempo-Prüfungen nicht, die erst ab 12 Bildern je Sekunde gelten). Nachgemessen im direkten Wechsel alt gegen neu, feste Szene, zwei Reihen mit zusammen zehn Runden: 0.31 im Mittel 54,7 und 58,2 Bilder je Sekunde, 0.32 53,4 und 56,9 – innerhalb der Streuung (einzelne Läufe derselben Datei liegen zwischen 46 und 60). Rechenzeit des Spiels je Bild: 2,1 gegen 2,2 Millisekunden. Die Zeichnung der Anzeigen kostet im Zombie-Modus am Handy 0,011 Millisekunden je Bild mehr, sonst gleich viel. Ein zweiter Lauf von `tests/run.js` auf dem ruhigen Rechner: 94 von 94 Prüfungen, 55,8 Bilder je Sekunde.

**Nicht geprüft**
- Echte Handys und Tablets, echte Finger, Safari auf dem iPhone: Alles ist im Testbrowser (Chromium) in der Handy-Ansicht gemessen.
- „GUI anpassen“ zeigt die Plätze von „Öffnen/Kaufen“ und vom Fähigkeiten-Knopf weiterhin nicht an. Sie richten sich nach den anderen Knöpfen und lassen sich nicht selbst verschieben.
- Die Endbildschirme auf kleinen Handys sind unverändert: Bei 640 × 360 liegt im Zombie-Modus die Zeile „Pass-Punkte“ zum Teil unter den Knöpfen „Revanche“ und „Menü“ (man kann rollen).

## 0.31.0-beta – Shop mit großen, scharfen Bildern und neuer Bühne; Kugeln kommen aus der Waffe; Aufsätze wirken bei Pump und Scharfschützengewehr

**Wunsch von Kaliber96:**
- „Am meisten stört mich auch der Shop“: Icons, die man erkennt (größer, schärfer). Kein harter Übergang mehr zwischen der Liste links und der Vorschau rechts. Ein richtig guter neuer Hintergrund für Skins und Waffenskins.
- Kugeln sollen wirklich aus der Waffe kommen, nicht aus dem Mund oder aus der Mitte des Körpers.
- Griffe und Kompensatoren sollen wirken. Weste und Helm sollen auch in Gun Game und Zombies wirken.
- Auftrag „Blechduell richtig gut machen“, vierte Version.

**Shop, Inventar und Arsenal: Bilder, die man erkennt**
- Bis 0.30 waren die Vorschaubilder 128 × 128 Bildpunkte groß (Waffenskins 256 × 128) und hatten einen hellen Kasten als Hintergrund, der bis an den Rand reichte. In der Liste waren sie 58 Bildpunkte breit zu sehen.
- Jetzt werden sie mit 256 × 256 Bildpunkten gezeichnet (Waffenskins 512 × 256). Mit der Grafikstufe „Schnell“, auf Geräten, die weniger als 4 GB Arbeitsspeicher melden, und 14 Tage nach einem Grafik-Ausfall sind es 192 × 192 (Waffenskins 384 × 192).
- Die Bilder sind freigestellt: Der Hintergrund ist durchsichtig, die Farbe dahinter kommt von der Kachel. Eine dunkle Kontur und ein weicher Schatten heben das Teil ab.
- Jedes Teil wird vor dem Zeichnen ausgemessen und füllt dann sein Bild aus. Bis 0.30 galt ein fester Ausschnitt; er schnitt Antennen und die Enden langer Waffen ab.
- Die Bilder entstehen auf einer eigenen Zeichenfläche mit Kantenglättung. Sie sind damit auch dann scharf, wenn das Spiel selbst gerade grob auflöst.
- In der Liste sind die Bilder etwa doppelt so groß zu sehen. Gemessen im Fenster eines kleinen Handys im Querformat (640 × 360): 112 statt 58 Bildpunkte breit, dafür zwei statt drei Kacheln je Reihe. Im größeren Handy-Fenster (844 × 390): 99 statt 58 Bildpunkte, drei statt vier Kacheln je Reihe. Waffenskins: 122 × 61 statt 84 × 42 (im größeren Fenster 174 × 87).
- Das große Angebot im Tagesshop hat ein eigenes Bild mit 384 × 384 Bildpunkten (sonst 288 × 288). Bis 0.30 wurde dort das kleine Bild vergrößert gezeigt und war unscharf. Zu sehen ist es mit 120 statt 66 Bildpunkten Breite (im größeren Fenster 172).
- Spuren zeigen in der Liste einen Schweif, der dünner wird und ausläuft, statt eines 12 Bildpunkte hohen Strichs.
- Die Bilder werden als WebP gespeichert statt als PNG. Alle 117 Bilder zusammen sind 1,9 MB groß. Die 116 Bilder von 0.30 waren 3,6 MB groß, obwohl sie nur ein Viertel der Bildpunkte hatten.

**Kein harter Schnitt mehr zwischen Liste und Vorschau**
- Bis 0.30 war die Liste eine Fläche von ganz oben bis ganz unten, mit einer geraden Kante zur Vorschau.
- Jetzt liegt sie als Karte über der Bühne: runde Ecken, ein Rahmen, ein Schatten und 12 Bildpunkte Abstand zum Bildrand. Die Bühne ist ringsum zu sehen. Im Hochformat liegt die Karte unten.

**Neue Bühne für Skins und Waffenskins**
- Statt der hellblauen Bühne steht der Roboter jetzt auf einer Showbühne in tiefem Violettblau, mit Lichtern in Pink, Blau und Türkis. Der Boden glänzt.
- Der Drehteller ist dunkles Blech mit hellen Nieten. Um ihn läuft ein Lichtring aus 28 leuchtenden Strichen.
- Hinter dem Roboter oder der Waffe dreht sich langsam ein Strahlenfächer. Lichtring und Strahlenfächer leuchten in der Farbe der Seltenheit; ohne Seltenheit in kühlem Weißblau. Bei hoher Grafik spiegelt sich der Fächer blass im Boden.
- Roboter und Waffen heben sich davon klar ab. Die helle Bühne hatte fast dieselbe Farbe wie die Liste daneben.
- Der Raum beim Öffnen einer Kiste bleibt dunkel wie bisher.

**Zwei Überdeckungen auf kleinen Handys behoben**
- **Kopfzeile von Inventar und Arsenal:** Die Münzanzeige lag über dem Titel, wenn beides nicht nebeneinander passte. Auf einem kleinen Handy im Querformat (640 × 360) war das schon bei normalem Kontostand so: Das Wort „Inventar“ und die Anzeige überdeckten sich um rund 30 Bildpunkte. Mit 5 Millionen Münzen waren es 77 Bildpunkte, und es traf auch größere Fenster. Jetzt rutscht die Anzeige in eine eigene Zeile, wenn der Platz nicht reicht. Reicht er, bleibt alles in einer Zeile.
- **Tagesshop:** In schmalen Kacheln überdeckten sich die Schilder „Nur hier“ und der Rabatt – auf einem Handy mit 360 Bildpunkten Breite im Hochformat um rund 10 Bildpunkte, im Querformat (640 × 360) um bis zu 20. Jetzt sind beide Schilder in schmalen Kachelreihen etwas kleiner und haben Abstand. Gemessen in fünf Fenstergrößen auf Deutsch und Englisch: überall mindestens 4 Bildpunkte Abstand. Browser von vor 2022 kennen die dafür nötige Abfrage nicht; dort bleibt es wie bisher.

**Was die neuen Bilder kosten**
- Ein Bild zu zeichnen dauert länger als bisher: Es ist viermal so groß, wird vorher ausgemessen und bekommt Kontur und Schatten. Das Spiel zeichnet deshalb höchstens zwei Bilder je Bild des Spiels, das zweite nur, wenn das erste schnell ging.
- Gemessen im Testbrowser, je drei Durchläufe. Er hat keine Grafikkarte und rechnet die Grafik im Prozessor; auf einem Gerät mit Grafikkarte ist es nicht gemessen. Bis alle Bilder einer Ansicht da sind, vergehen im PC-Fenster (1280 × 720): im Shop 6,0 statt 4,5 Sekunden (16 Bilder), bei den Skins im Inventar 7,9 statt 5,0 Sekunden (44 Bilder), bei den Waffenskins 4,2 statt 2,0 Sekunden (38 Bilder). Im Handy-Fenster (844 × 390): 5,2 statt 4,5, 6,0 statt 3,5 und 3,3 statt 1,5 Sekunden.
- Die Bilder erscheinen dabei eins nach dem anderen, die Liste lässt sich sofort bedienen. Einmal gezeichnete Bilder bleiben bis zum Schließen des Spiels erhalten.
- Der längste Hänger beim Öffnen des Shops ist so lang wie bisher: im Testbrowser rund 1,6 Sekunden in beiden Fassungen.
- Grafikspeicher: Alle Reiter des Shops einmal angesehen belegen in zwei Testläufen 48 und 28 MB mehr (0.30: 42 MB; die Prüfung erlaubt 80 MB). Der Wert schwankt von Lauf zu Lauf.
- Angezeigt belegen die größeren Bilder mehr Arbeitsspeicher. Gerechnet, nicht gemessen: bis zu 20 MB je Reiter statt 5 MB.
- Zeichenflächen und Zwischenspeicher der Vorschaubilder gibt das Spiel wieder frei, sobald alle Bilder fertig sind.

**Kugeln kommen aus der Waffe**
- Bis 0.30 wurden Kugeln auf der Ziellinie vor der Körpermitte gezeichnet. Bei anderen Robotern sah das aus wie „aus dem Mund“. In der eigenen Ich-Sicht kamen sie mittig von unten, obwohl die Waffe rechts unten im Bild ist. Dazu ragte der Leuchtschweif in den ersten Bildern nach hinten durch den Roboter.
- Jetzt erscheint die gezeichnete Kugel sofort an der Mündung: bei anderen Robotern an der Waffe rechts am Körper, in der eigenen Ich-Sicht rechts unten an der Waffe, beim Zielen in der Bildmitte. Kugel und Leuchtschweif wachsen aus der Mündung heraus. Auf den ersten 2,4 m läuft die Kugel in gerader Linie auf ihre echte Bahn.
- Das Mündungsfeuer anderer Roboter sitzt jetzt an der Mündung statt vor der Körpermitte.
- Geändert ist nur die Zeichnung. Die Kugel fliegt weiter von der Mitte aus genau dorthin, wohin gezielt wird. Getroffen wird, wo sie wirklich ist. Der Test prüft das mit.
- Eine Kugel, die von einer Wand abgeprallt ist, wird nicht mehr versetzt. Sonst sähe ein Abpraller, der dicht an seinem Schützen vorbeifliegt, kurz wie ein neuer Schuss aus der Waffe aus.
- Online sieht der Gast dasselbe wie der Gastgeber. Splitter und die Kugeln von Geschützen und Kampfrobotern sind ausgenommen: Sie kommen nicht aus der Waffe eines Spielers.

**Aufsätze wirken bei Pump und Scharfschützengewehr**
- Bis 0.30 änderten Visier, Kompensator, Griff und Laser bei diesen beiden Waffen nichts an der Streuung, obwohl im Arsenal zum Beispiel „−30 % Streuung“ steht und die Aufsätze Münzen kosten. Die Garbe der Pump beachtete die Aufsätze nicht, und das Scharfschützengewehr hatte keine Streuung, die sich verringern ließe.
- **Pump:** Die Aufsätze machen die Garbe jetzt enger. Gemessen: ohne Aufsätze unverändert (Garbe 0,07), nur mit Vordergriff 0,055 (−20 %), mit Holo-Visier (−40 %), Kompensator (−30 %) und Laser (−30 %) zusammen 0,02 (−71 %).
- **Scharfschützengewehr:** Aus der Hüfte streut es jetzt leicht (bis 0,02, wie die Pistolen). Zielfernrohr (−60 %), Kompensator und Laser verringern das zusammen auf 0,004. Beim Zielen trifft es weiter punktgenau. Der Text im Arsenal sagt das jetzt dazu: „Punktgenau nur beim Zielen.“
- Bei allen anderen Waffen wirken die Aufsätze wie bisher (geprüft an der AK-47).
- **Das ändert die Balance ein wenig:** Wer mit dem Scharfschützengewehr aus der Hüfte schießt, trifft auf weite Entfernung nicht mehr sicher. Bots zielen nie durchs Visier, sie treffen damit also etwas ungenauer. Eine Pump mit drei Aufsätzen hält ihre Kugeln auch auf mittlere Entfernung zusammen; ihr Schaden nimmt mit der Entfernung weiter ab wie bisher.

**Weste und Helm zählen auch in Gun Game und Zombies**
- Bis 0.30 setzten beide Spielarten beim Austauschen der Waffe auch Weste und Helm auf „keine“. Die gekaufte Ausrüstung wirkte dort nicht.
- Jetzt bleiben die eigene Weste und der eigene Helm erhalten. Gemessen im Gun Game mit der Weste „Kampfpanzer“ (26 % weniger Schaden) und einem Helm (Kopftreffer nur +10 % statt +35 %): Ein Treffer mit 50 Schaden macht 37, ein Kopftreffer mit 40 Schaden 32,6 statt 54.
- In Zombies gilt dasselbe für die Weste. Der Helm ändert dort nichts, weil Zombies keine Kopftreffer landen.
- Bots auf „Normal“ tragen weiter weder Weste noch Helm. Bots auf „Schwer“ behalten im Gun Game ihre Weste. Blitz bleibt bei einem Treffer gleich Abschuss.

**Tests**
- Neue Testdatei `tests/waffen.js` mit 33 Prüfungen in 4 Abschnitten: Aufsätze, Kugeln aus der Waffe, Weste und Helm im Gun Game, Weste und Helm in Zombies. Gegenprobe mit 0.30: 19 der 33 Prüfungen schlagen fehl. Es bestehen dort nur die Gegenproben, die Starts und „keine Fehler“.
- `tests/skins.js` hat 15 neue oder geänderte Prüfungen (zusammen 48): Größe und Freistellung der Bilder, Größe in der Liste, Liste als Karte, Bilder der Waffenskins, Lichtring und Strahlenfächer der Bühne, eigenes Bild für das große Tagesangebot, Schilder im Tagesshop, Kopfzeile bei 5 Millionen Münzen. Gegenprobe mit 0.30: Genau diese 15 schlagen fehl.
- Spielstand: Ein Spielstand, den 0.30 geschrieben hat (Münzen, Juwelen, Level, alle Skins, Hüte, Waffenskins, Spuren, Effekte, Tänze, Waffen-Teile, Pass), lädt in 0.31 ohne Abweichung.
- `npm test` mit der endgültigen Datei: 1.178 Prüfungen in 22 Testdateien bestanden, keine fehlgeschlagen. Der Lauf dauert jetzt rund eine Stunde (62 Minuten).
- **Nicht getestet:** echte Handys und Tablets; Safari auf iPhone und iPad (dort speichert der Browser die Vorschaubilder als PNG statt WebP, das Spiel stellt sich darauf ein – geprüft ist das nur im Code); wie die Kugeln bei vollen 60 Bildern je Sekunde auf einem echten Gerät wirken (geprüft sind Standbilder und Messwerte); die Kugeln zu zweit am geteilten Bildschirm (dort gilt für die Kugeln beider Spieler die Lage der Waffe in der eigenen Ich-Sicht); die Zeit für die Vorschaubilder auf einem Gerät mit Grafikkarte.

## 0.30.0-beta – Bilder brauchen viel weniger Speicher, neue Umweg-Server für Online, mehr Schrott im Raketenkrieg

**Wunsch von Kaliber96:**
- „Mein Spiel ist beim Truhe öffnen abgestürzt“ – bei der Titankiste.
- Online klappt nur, wenn alle im selben Netzwerk sind. Im Verbindungstest steht bei „Umweg-Server für schwierige Netze“ immer ein rotes X.
- Im Raketenkrieg etwas mehr Schrott für abgeschossene Geschütze und andere Bauwerke, weil ein Match sonst zu lange dauert.
- Auftrag „Blechduell richtig gut machen“, dritte Version.

**Absturz bei der Titankiste: Bilder belegen viel weniger Speicher**
- Der Absturz selbst ließ sich im Testbrowser nicht nachstellen, er hat genug Speicher. Die wahrscheinliche Ursache ist ein voller Speicher für Bilder. Bewiesen ist das nicht.
- Bis 0.29 lag jedes gemalte Bild doppelt im Speicher: als Zeichenfläche im Arbeitsspeicher und noch einmal im Grafikspeicher. Wieder freigegeben wurde nichts: nicht die Karten früherer Matches, nicht die Vorschaubilder im Shop, nicht die Bilder einer geöffneten Kiste, nicht die Skins früherer Gegner. Der Speicher wuchs so mit jedem Match, und eine Titankiste lädt viele Bilder auf einmal.
- Gemessen im Testbrowser bei normaler Qualität am PC, je 24 Matches (jede Spielart dreimal), danach alle Reiter des Shops und eine Titankiste: Mit 0.29 belegten Bilder am Ende 2.314 MB (1.286 MB im Grafikspeicher, 1.028 MB als Zeichenflächen), und der Wert stieg mit jedem Match. Mit 0.30 sind es 963 MB (938 MB und 25 MB). Der Grafikspeicher wächst nur noch, bis jede der 12 Kartenwelten einmal geladen ist. Mit dem engen Rahmen (siehe unten) sind es 443 MB.
- Was sich ändert:
  - **Zeichenflächen:** Sobald ein Bild im Grafikspeicher liegt, gibt das Spiel seine Zeichenfläche frei. Im Menü belegen Zeichenflächen jetzt 6 MB statt 159 MB.
  - **Kartenwelten** (Halle, Tempel, Eis und so weiter, 12 Stück): Bis 0.29 blieb jede gespielte Welt für immer im Speicher. Jetzt gibt es einen Rahmen. Ist er voll, geht die Welt, die am längsten nicht gespielt wurde. Wie groß der Rahmen ist, hängt vom Gerät ab (siehe unten).
  - **Shop:** Die Vorschaubilder räumen hinter sich auf. Alle Reiter einmal angesehen: 42 MB mehr im Grafikspeicher statt 145 MB.
  - **Kisten:** Die Bilder einer Kiste werden beim Schließen wieder freigegeben.
  - **Skins:** Bilder von Robotern, die nicht mehr im Spiel sind, werden bei jedem Kartenwechsel freigegeben.
- **Der Rahmen für Kartenwelten richtet sich nach dem Gerät.** Eine Welt, die den Speicher verlassen hat, wird beim nächsten Mal neu gemalt. Das dauert im Testbrowser am PC 1 bis 3 Sekunden, mit „Ultra“ 5 bis 12 Sekunden (der Testbrowser hat keine Grafikkarte; auf einem echten PC ist es nicht gemessen). Wo Platz ist, bleibt deshalb jede Welt im Speicher:
  - PC, normale Qualität: 1.000 MB. Das reicht für alle 12 Welten (gemessen: zusammen höchstens 885 MB). Es wird nichts verdrängt. Meldet der Browser weniger als 8 GB Arbeitsspeicher, sind es 330 MB (3 bis 4 Welten).
  - Handy und Tablet (dort sind die Bilder der Karten ein Viertel so groß): 130 MB, das sind 4 bis 5 Welten. Meldet der Browser 8 GB Arbeitsspeicher oder mehr, sind es 280 MB (alle Welten). „Schnell“ am PC: 280 MB.
  - „Ultra“ (Bilder viermal so groß wie normal): ab 8 GB Arbeitsspeicher 3.600 MB (alle Welten), ohne Angabe des Browsers 1.800 MB, unter 8 GB 600 MB. Eine Welt belegt mit „Ultra“ rund 280 MB. Gemessen mit 1.800 MB: 5 bis 6 Welten bleiben im Speicher, höchster Stand 1.887 MB. Ein Wechsel auf eine Welt im Speicher dauert dort 0,75 Sekunden.
  - Nach einem Grafik-Ausfall (nächster Abschnitt) gilt 14 Tage lang der enge Rahmen: 330 MB, mit kleinen Bildern 80 MB, bei „Ultra“ 600 MB.
- **Was das kostet:**
  - Ein Kartenwechsel auf eine Welt im Speicher dauert am PC im Mittel 0,49 statt 0,44 Sekunden (je 12 Wechsel; Karte bauen und die ersten drei Bilder). Das Bauen selbst dauert rund 0,1 statt 0,02 Sekunden, weil das Spiel dabei aufräumt und die Bilder der Karte gleich lädt. Die ersten Bilder danach kommen dafür etwas schneller.
  - In der Handy-Ansicht sind es im Mittel 0,89 statt 0,82 Sekunden. Dort passen nicht alle Welten in den Rahmen. Eine verdrängte Welt neu zu malen dauerte im Test 0,3 bis 1,0 Sekunden.
  - Mit dem engen Rahmen am PC wird fast jede Welt neu gemalt: im Mittel 1,8 Sekunden je Kartenwechsel.
  - Der Start eines Matches auf einer Welt im Speicher dauert so lange wie bisher (0,3 bis 0,5 Sekunden mit 0.30, 0,3 bis 0,6 mit 0.29).

**Fällt die Grafik doch einmal aus, läuft das Spiel weiter**
- Nimmt das Gerät dem Spiel die Grafik weg (meist, weil der Grafikspeicher voll ist), stand bis 0.29 das Bild. Gab der Browser die Grafik zurück, lief das Spiel weiter, aber ohne Spiegelungen und deshalb dunkler. Gab er sie nicht zurück, blieb das Bild stehen, ohne Hinweis.
- Jetzt wartet das Spiel 2,5 Sekunden. Kommt die Grafik zurück, lädt es alle Bilder und Spiegelungen neu und läuft weiter. Im Test (Ausfall im Testbrowser ausgelöst) sah das Bild danach aus wie davor.
- Kommt die Grafik nicht zurück oder fehlt ein Bild, sagt das Spiel es: „Die Grafik ist ausgefallen“, mit den Knöpfen „Neu laden“ und „Neu laden mit einfacherer Grafik“. Der Spielstand ist gespeichert. Kommt die Grafik später doch zurück, verschwindet die Meldung von selbst.
- Lagen beim Ausfall mehr Kartenwelten im Speicher, als der enge Rahmen erlaubt, merkt sich das Gerät den Ausfall für 14 Tage und hält so lange weniger Welten im Speicher. Ausfälle, während das Spiel im Hintergrund liegt, zählen dabei nicht.

**Online: neue Umweg-Server, und was das rote X bedeutet**
- Zwei Geräte verbinden sich beim Online-Spielen direkt miteinander. Manche Netze lassen das nicht zu: Mobilfunk, manche Kabel- und Glasfaseranschlüsse, Schul- und Firmennetze. Dann braucht es einen Umweg-Server, über den die Daten laufen. Die letzte Zeile im Verbindungstest prüft, ob vom eigenen Gerät aus ein solcher Server antwortet. Ein rotes X heißt: Es antwortet keiner. Online klappt dann nur zwischen Netzen, die eine direkte Verbindung zulassen, zum Beispiel im selben WLAN.
- Bis 0.29 standen zwei kostenlose Umweg-Dienste ohne Anmeldung im Spiel: der von PeerJS (zwei Adressen, Europa und USA) und Open Relay mit festem Namen und Kennwort. Open Relay verlangt für diesen Zugang inzwischen ein eigenes Konto und antwortet deshalb nicht mehr. Stand im Test trotzdem ein rotes X, hat auf dem Gerät auch der Dienst von PeerJS nicht geantwortet. Warum, lässt sich von hier aus nicht prüfen.
- Seit 0.30 nutzt das Spiel bei Open Relay den Zugang, den der Anbieter für zeitlich begrenzte Anmeldungen veröffentlicht hat. Das Spiel berechnet die Anmeldung selbst und erneuert sie alle 6 Stunden. Es fragt den Dienst über drei Adressen statt einer, auch über die Ports 80 und 443, die fast jedes Netz durchlässt. Der Dienst von PeerJS bleibt mit der Adresse in Europa. Der abgeschaltete Zugang und die zweite Adresse von PeerJS (USA) stehen nicht mehr in der Liste: Je mehr Adressen, desto länger dauert der Verbindungsaufbau.
- Im Spiel ist ein Platz für einen eigenen Umweg-Dienst vorbereitet. Er ist noch leer: Ein verlässlicher Dienst braucht ein kostenloses Konto beim Anbieter.
- Antwortet kein Umweg-Server, zeigt der Verbindungstest jetzt eine kleine Zeile für die Fehlersuche: wie viele Adressen geprüft wurden und was sie geantwortet haben.
- **Nicht prüfbar von hier:** Aus der Testumgebung ist kein Umweg-Server erreichbar, auch keiner, der sicher läuft. Ob das rote X mit 0.30 verschwindet, zeigt erst der Verbindungstest auf einem echten Gerät.

**Raketenkrieg: mehr Schrott für zerstörte Bauwerke**
- Wer ein gegnerisches Bauwerk mit Waffe oder Granate zerstört, bekommt 150 Schrott statt 100. Zerstört es eine eigene Rakete, gibt es 60 statt 40. Das gilt für Geschützturm, Raketenabwehr, Schildgenerator und Schrottpresse.
- Für Abschüsse (50) und den Kern (300) gibt es so viel wie bisher. Für ein eigenes Bauwerk gibt es weiterhin nichts.

**Ruckler und Kleinfehler**
- **Raketenkrieg:** Bis 0.29 wurden die Grafik-Programme mancher Effekte erst beim ersten Einsatz übersetzt, mitten im Match. Das Bild stand dann kurz. In einem Test-Match mit allen Effekten waren es mit 0.29 vier Programme, mit 0.30 keins: Alle Effekte sind ab dem Start vorbereitet.
- **Tasten in Hinweisen:** Der Tipp im Raketenkrieg, der Hinweis am Waffenständer und die Meldung der Wunderkiste nannten immer die Taste E. Jetzt nennen sie die eingestellte Taste, mit Controller den Knopf. Das gilt auch auf Englisch.
- **Kreiselklingen** fingen auch die Kugeln von Mitspielern ab. Jetzt nur noch die von Gegnern.

**Tests**
- Neue Testdatei `tests/speicher.js` mit 34 Prüfungen in 6 Abschnitten: Zeichenflächen, Kartenwechsel, Rahmen nach Gerät, Shop, Titankiste, Grafik-Ausfall. Der Test misst den Speicher selbst mit und löst den Ausfall im Testbrowser aus. Gegenprobe mit 0.29: 21 der 34 Prüfungen schlagen fehl (in anderen Durchläufen 19 bis 22, weil drei Prüfungen mit 0.29 mal so, mal so ausfallen). Es bestehen dort Starts, Gegenproben und „keine Fehlermeldungen“.
- Neue Testdatei `tests/feinschliff.js` mit 28 Prüfungen in 5 Abschnitten: Effekte im Raketenkrieg, Tasten in Hinweisen, Kreiselklingen, Schrott für Bauwerke, Umweg-Server. Gegenprobe mit 0.29: 19 der 28 Prüfungen schlagen fehl. Es bestehen dort nur Gegenproben, Starts und „keine Fehler“.
- Vergleich alt gegen neu, weil das Spiel Bilder jetzt freigibt und bei Bedarf neu malt:
  - 24 Fotos von 6 Karten mit fester Kamera und festem Zufall: Die Bilder von 0.30 weichen von denen von 0.29 im Mittel um höchstens 0,66 von 255 Helligkeitsstufen ab. Zwei Durchläufe von 0.29 weichen untereinander um bis zu 0,70 ab. Die neuen Bilder unterscheiden sich also nicht mehr von den alten als die alten untereinander.
  - Alle 116 Vorschaubilder im Shop: mittlere Abweichung 0,19 von 255, kein Bild leer, keins fehlt. Bis alle fertig sind, vergehen 4,9 Sekunden (0.29: 5,0).
  - Rundgang durch das ganze Spiel in der PC- und in der Handy-Ansicht, je 26 Stationen (Menü, Aussehen, Shop, zwei Titankisten, alle 8 Spielarten): kein Fehler, kein Bild fehlte, die Grafik fiel nie aus.
- **Ergebnisse:**
  - `npm test`: Alle 21 Testdateien bestanden mit der endgültigen Spieldatei, zusammen 1.134 Prüfungen. Der Gesamttest lief in zwei Teilen. Im ersten Lauf bestanden die ersten 6 Dateien (410 Prüfungen), in der siebten (`tests/modi.js`) scheiterte eine von 134 Prüfungen. Die Ursache lag im Test, nicht im Spiel: Er übersetzte als Stichprobe noch die alte Meldung der Wunderkiste mit fest eingebautem „E“. Seit 0.30 übersetzt das Spiel den Text mit Platzhalter und setzt die eingestellte Taste danach ein. Die Stichprobe ist angepasst; danach liefen die übrigen 15 Dateien durch (724 Prüfungen, kein Fehler).
  - `npm run test:dienst` (echter Vermittlungsdienst): alle 20 Prüfungen bestanden.
  - `npm run test:maus` (echtes Browserfenster): alle 25 Prüfungen bestanden.
  - Ein voller Spielstand aus 0.29 (Level 138, alle Skins, Hüte, Waffenskins, Spuren, Effekte und Tänze) lädt in 0.30 ohne einen Unterschied und ohne Fehlermeldung.

**Nicht getestet**
- Der Absturz selbst. Er ließ sich nicht nachstellen. Gemessen ist nur, dass der Speicher für Bilder jetzt viel kleiner bleibt.
- Echte Handys, Tablets und Controller. Ein echter Grafik-Ausfall auf einem echten Gerät: Im Test löst ihn der Testbrowser auf Befehl aus.
- Umweg-Server und Online zwischen zwei Geräten in verschiedenen Netzen.
- Ob ein Raketenkrieg-Match durch den zusätzlichen Schrott spürbar kürzer wird.
- Firefox, Safari und der Windows-Launcher.

## 0.29.0-beta – Bots spielen fair, Wände halten dicht

**Wunsch von Kaliber96:**
- Auftrag „Blechduell richtig gut machen“, zweite Version: Bots sind fair, sehen und treffen nicht durch Wände. 0.29 behebt Fehler aus der Bestandsaufnahme, die sich im Testbrowser mit 0.28 nachweisen ließen.

**Bots sehen nicht mehr durch Wände (Perk „Geisterkugeln“)**
- Bis 0.28 sah ein Bot mit dem Perk „Geisterkugeln“ durch jede Wand. Er zielte und schoss auf Gegner, die er nie gesehen hatte.
- Gemessen im Testbrowser: Ein Bot (Stufe schwer) stand hinter einer Mauer, der Spieler auf der anderen Seite, 5 Durchgänge zu je 8 Sekunden. Bei jedem Schuss wurde geprüft, ob der Bot den Spieler in diesem Moment sieht. Mit 0.28 schoss der Bot 60-mal, und jeder Schuss war blind: Er hatte den Spieler auch in den 1,6 Sekunden davor nicht gesehen. Mit 0.29 schoss er 82-mal, kein Schuss davon blind.
- Jetzt verdecken Wände auch mit dem Perk den Blick. Die Kugeln fliegen weiter durch Wände. Ein Bot schießt aber nur hindurch, wenn er den Gegner eben noch gesehen hat (bis 1,5 Sekunden danach). Er zielt dann auf die Stelle, an der er den Gegner zuletzt gesehen hat, nicht auf den verdeckten Gegner. In der Messung oben waren das 30 der 82 Schüsse.
- Für Spieler mit Controller oder Touch gilt dasselbe: Die Zielhilfe erfasst mit dem Perk keine Gegner hinter Wänden mehr. Vorher verriet sie, wo jemand hinter einer Wand stand.

**Bots reagieren fair**
- **Sicht in jedem Schritt:** Ein Bot prüfte nur bei der Zielwahl (je nach Stufe alle 0,1 bis 0,9 Sekunden), ob er sein Ziel sieht. Ging man hinter eine Wand, schoss er bis dahin weiter, als sähe er einen. Im Test (Gegner verschwindet hinter einer Wand, die nächste Zielwahl steht noch aus) schoss ein Bot ohne den Perk mit 0.28 in der halben Sekunde danach noch 10-mal, mit 0.29 kein Mal. Jetzt prüft er die Sicht in jedem Schritt.
- **Ausweichen:** Bots wichen auch Kugeln aus, die sie von hinten anflogen. Jetzt nur noch Kugeln, die von vorn kommen.
- **Reichweite:** Bots schossen bis 115 % der Reichweite ihrer Waffe. Die Kugeln verschwanden vor dem Ziel. Jetzt schießen sie erst, wenn die Kugel ankommt.
- **Nach dem Tod und in einer neuen Runde** fängt ein Bot von vorn an. Bis 0.28 behielt er Ziel und Sicht von vorher und konnte nach dem Wiedereinstieg ohne Reaktionszeit schießen.

**Explosionen gehen nicht mehr durch Wände**
- Bis 0.28 prüfte eine Explosion nur den Abstand. Granaten, Minen, Sprenggeschosse, Meteore und die Todesbombe trafen Roboter und Zombies auch durch Wände und vom Fuß eines Turms bis hinauf. Im Test: Explosion 30 cm vor einer 63 cm dicken Mauer, der Spieler 40 cm dahinter: mit 0.28 20 Schaden, jetzt keiner. Explosion am Fuß eines 75 cm hohen Turms, der Spieler oben: mit 0.28 26 Schaden, jetzt keiner. Explodiert etwas oben auf dem Turm, trifft es dort wie bisher (31 Schaden).
- Jetzt halten Wände, Kisten und Türme die Druckwelle auf. Raketen im Raketenkrieg wirken wie bisher, ebenso der Schaden an Gebäuden und Kampfrobotern dort.
- Geworfene Granaten explodieren jetzt in der Höhe, in der sie liegen, zum Beispiel oben auf einem Turm. Bis 0.28 explodierten sie immer in Bodenhöhe (im Test oben auf dem 75 cm hohen Turm: Explosion in 0 cm Höhe, jetzt in 75 cm).

**Kugeln fliegen nicht mehr durch dünne Wände**
- Bis 0.28 prüfte eine Kugel nur, wo sie nach einem Schritt landet. Bei niedriger Bildrate (schwache Geräte) dauert ein Schritt bis zu 33 Millisekunden. Eine schnelle Kugel kam darin weiter, als eine dünne Wand dick ist, und sprang darüber. Gemessen an der dünnsten Wand (20 cm, Blechbunker) mit je 40 Schüssen: Bei 1.600 px/s (Scharfschützengewehr) flogen 16 Kugeln und 22 Schrotkugeln durch, bei 2.400 px/s 25 und 27. An den 30 cm dicken Wänden der großen Karten (zum Beispiel Großstadt) waren es bei 1.600 px/s 8 und 14. Jetzt prüft die Kugel die ganze Strecke eines Schritts: In allen diesen Fällen fliegt keine mehr durch.
- Stand ein Roboter direkt an einer dünnen Wand, erschien seine Kugel schon in oder hinter der Wand und flog weiter (mit 0.28 alle 40 Schüsse im Test, bei 60 wie bei 30 Bildern pro Sekunde). Jetzt startet sie vor der Wand und schlägt dort ein (0 von 40).
- **Rechenzeit:** Die Prüfung der ganzen Strecke kostet nur bei niedriger Bildrate etwas. Gemessen auf dem Testrechner (Karte Blechbunker mit den meisten Wandteilen, 2.000 Kugeln, 40 Durchgänge im Wechsel mit 0.28): Bei normaler Bildrate braucht eine Kugel pro Schritt 0,61 statt 0,60 Millionstel Sekunden, bei Schritten von 33 Millisekunden 1,35 statt 0,58. Umgerechnet auf 100 Kugeln in der Luft sind das 0,14 statt 0,06 Millisekunden pro Schritt. Eine erste Fassung brauchte bei niedriger Bildrate 2,4 Millionstel Sekunden. Sie wurde vor dem Hochladen beschleunigt: Wandteile weit weg von der Flugstrecke werden gleich übersprungen. Die Ergebnisse sind genau gleich (421.526 Kugelschritte auf zwei Karten verglichen, keine Abweichung).

**Tests**
- Neue Testdatei `tests/bots.js` mit 24 Prüfungen in 6 Abschnitten: Sicht (auch die Zielhilfe), Ausweichen, Reichweite, Explosionen, Gedächtnis, Kugeln. Ob eine Wand zwischen Bot und Gegner steht, legt der Test selbst fest. Explosionen und Kugeln prüft er an echten Wänden der Karten.
- Gegenprobe mit der alten Datei 0.28: Genau die 14 Prüfungen zu den behobenen Fehlern schlagen fehl. Die übrigen 10 (Start, Gegenproben, keine Fehlermeldungen) bestehen.
- **Ergebnisse:**
  - `npm test`: alle 19 Testdateien bestanden, in einem Durchgang (1.074 Prüfungen, mit der endgültigen Datei).
  - Ein voller Spielstand aus 0.28 (Level 138, alle Skins, Hüte, Waffenskins, Spuren, Effekte und Tänze) lädt in 0.29 ohne einen Unterschied und ohne Fehlermeldung.

**Nicht getestet**
- Echte Handys, Tablets und Controller.
- Wie sich die Bots für echte Spieler anfühlen. Gemessen ist, wann sie schießen, wohin sie zielen und wann sie ausweichen.
- Online zwischen zwei Geräten in verschiedenen Netzen.

## 0.28.0-beta – Treffer, Fähigkeiten und Perks halten, was sie versprechen

**Wunsch von Kaliber96:**
- Auftrag „Blechduell richtig gut machen“: besser statt mehr. Weniger Fehler, flüssiger, fairer, klarere Steuerung, schöner, mehr Spielgefühl. Der Stil bleibt, nichts Gewünschtes fällt weg.
- Vorgehen: erst eine Bestandsaufnahme, dann ein Plan in der Reihenfolge Fehler, Ruckeln, Steuerung, Balance, Aussehen, dann mehrere getestete Versionen. 0.28 ist die erste davon. Sie behebt Fehler.

**Bestandsaufnahme**
- Durchgesehen wurden alle Fähigkeiten, Perks, Zombie-Getränke, Waffen und Aufsätze, der Raketenkrieg und die Bots. Jeden Verdacht habe ich danach im Testbrowser mit der alten Fassung 0.27.1 nachgeprüft. Behoben ist in dieser Version nur, was sich dort nachweisen ließ.
- Zwei Verdachtsfälle haben sich nicht bestätigt: Bots, die vor einer Kiste oder einem Turm hängen bleiben, und Bots, die durch ein Fenster endlos in die Brüstung schießen.
- Rundgang durch alle Menüs, Fenster und Spielarten in 11 Durchgängen: PC (1280 × 720), Laptop (1280 × 650), Tablet quer und hochkant, Handy quer (844 × 390) und hochkant (390 × 844), kleines Handy (360 × 640), auf Deutsch und Englisch.
  - Keine Fehlermeldungen, kein Knopf außerhalb des Bildes oder verdeckt, kein deutsches Wort im englischen Spiel.
  - Vier Texte sind ein paar Pixel breiter als ihr Kasten. Einer davon ist in 0.28 behoben: die EMP-Karte im Basis-Menü (auf Englisch abgeschnitten). Ebenfalls behoben: Auf Englisch stand in der Reparatur-Karte das „s“ von „30 s“ allein in der nächsten Zeile.
  - Für eine spätere Version bleiben: der Knopf „Einstellungen“ im Pausenmenü (PC, 4 Pixel zu breit), die Tanz-Karten im Shop (Handy, 3 Pixel), „Verbindung testen“ (kleines Fenster, 13 Pixel). Am Handy hochkant sind die Farbknöpfe fürs Fadenkreuz nur 27 × 30 Pixel groß.
  - Am Handy hochkant zeigt das Spiel beim Start den Hinweis, das Gerät zu drehen. Gespielt wird nur quer, das ist so gewollt.
- Für die nächsten Versionen geplant (nachgewiesen, aber noch nicht behoben): Ein Bot mit dem Perk „Geisterkugeln“ zielt und schießt durch Wände, auch wenn er einen nicht sehen kann. In einem Versuch gab er 56 Schüsse ab, alle ohne Sicht, und machte 193 Schaden.

**Zielen: Die Kugel fliegt ins Fadenkreuz**
- Bis 0.27 startete die Kugel in Laufhöhe und flog 14 cm unter dem Fadenkreuz. Auf einen Roboter in 3 m Entfernung gab es einen Kopftreffer nur, wenn das Fadenkreuz 76 bis 98 cm hoch stand, also über der Kuppel (die endet bei 65 cm). Zielte man auf die Kuppel, traf man nur den Körper.
- Jetzt startet die Kugel auf Augenhöhe und fliegt genau dorthin, wo das Fadenkreuz ist. Gemessen an einem Roboter in 3 m Entfernung:
  - Fadenkreuz auf der Kuppel (62 cm hoch): Kopftreffer. Vorher: Körper.
  - Fadenkreuz auf dem Gesicht (38 cm): Treffer, kein Kopftreffer. Wie vorher.
  - Fadenkreuz 30 cm über der Kuppel (95 cm): daneben. Vorher: Kopftreffer.
  - Über die ganze Höhe abgetastet (in Schritten von etwa 3,6 cm): Getroffen wird jetzt vom Boden bis 79 cm. Vorher erst ab 10 cm und bis 98 cm, also bis 11 cm über der Antennenspitze (87 cm). Kopftreffer gibt es jetzt von 58 bis 79 cm, also auf der Kuppel und dem Hut. Vorher von 76 bis 98 cm.
- Die Leuchtspur kommt weiter sichtbar aus dem Lauf und läuft auf den ersten 2,4 m ins Fadenkreuz. Das ist nur die Zeichnung. Getroffen wird dort, wo die Kugel wirklich fliegt.
- Bots und der geteilte Bildschirm schießen wie bisher.
- **Zombies:** Ihre Trefferzonen lagen 20 bis 40 cm zu hoch. Der Schlurfer ist bis 70 cm hoch zu sehen. Trotzdem trafen Schüsse bis 124 cm, und einen Kopftreffer gab es erst ab 87 cm, also nur über ihm. Jetzt passen der höchste Treffer und die Kopfzone zur Figur, bei allen vier Arten (Schlurfer, Krabbler, Koloss, Zünder):
  - Fadenkreuz auf der Kuppel über dem Gesicht (62 cm): Kopftreffer. Vorher: Körper.
  - Fadenkreuz auf dem Gesicht (38 cm): Treffer, kein Kopftreffer.
  - Fadenkreuz 25 cm über dem Zombie (95 cm): daneben. Vorher: Kopftreffer.
- Bilder vorher und nachher: Roboter und Zombie in 3 m Entfernung, mit eingezeichneter Flughöhe der Kugel, Kopfzone und höchstem Treffer.

**Fähigkeiten (Taste Q)**
- **Wartezeit:** Anzeige und echte Sperre liefen auseinander. Nach Tod und Wiedereinstieg zeigte die Anzeige 25,9 s, gesperrt war die Fähigkeit aber noch 29,3 s. Nach 3 s im Pausenmenü genauso (26,3 s angezeigt, 29,4 s gesperrt). Jetzt zeigt die Anzeige genau die echte Restzeit (gemessen: 26,17 und 26,17 s, 29,35 und 29,35 s). Die Wartezeit läuft weiter, während man auf den Wiedereinstieg wartet, aber nicht im Pausenmenü. Online-Gäste zählen wie bisher ab ihrem Tastendruck.
- **Q im Tod:** Wer Q drückte, während er tot war, löste die Fähigkeit beim Wiedereinstieg aus (im Versuch lief Nitro sofort los). Jetzt wird der Tastendruck im Tod verworfen, so wie es bei der Granate schon war. Am Handy ist der Knopf der Fähigkeit im Tod ausgeblendet.
- **Orbitalschlag:** Der Warnkreis war kleiner als der Bereich, in dem der Laser Schaden macht, und schrumpfte bis zum Einschlag (gemessen von 1,24 m auf 0,84 m). Jetzt ist der Kreis von Anfang an so groß wie der Schadensbereich (1,5 m). Ein Gegner 1,2 m neben der Mitte bekam 44 Schaden, einer 1,82 m daneben keinen. Der Meteorregen (Event im Klassik-Modus) zeigt ebenso seinen echten Bereich (1,25 m). Online sehen Gäste denselben Kreis.
- **Orbitalschlag an Wänden:** Zielte man auf eine Wand, landete der Schlag manchmal weit hinter ihr, im Versuch bis zu 15 m. Der Strahl, der den Einschlagpunkt sucht, ging in 10-cm-Schritten vor und übersprang dabei Wandecken. Jetzt geht er in 5-cm-Schritten. Gemessen mit Schüssen auf Wände in 6 bis 20 m Entfernung auf allen Karten: vorher 44 von 6.173 hinter der Wand (0,7 %), mit 0.27.1 genauso oft wie mit der ersten Fassung von 0.28. Jetzt 0 von 6.087. Aufgefallen ist der Fehler, weil der Gesamttest einmal daran scheiterte.

**Perks**
- **Sprungfedern nach dem Dreifachsprung:** Wer erst den Dreifachsprung und danach die Sprungfedern nahm, hatte nur noch 2 Sprünge. Jetzt sind es in jeder Reihenfolge 3.
- **Adrenalin:** Ein Abschuss setzte den Kampfrausch auf 3 s, auch wenn noch 6 s übrig waren. Jetzt bleibt die längere Zeit.
- **Raketenstiefel:** Die Karte verspricht „Sprinten ist 25 % schneller“, es waren aber nur 19 %. Jetzt sind es 25 % (gemessen beim echten Sprint mit W und Umschalt: 456 ohne, 570 mit Stiefeln).
- **Minenleger:** Minen, auf die niemand trat, explodierten nach 25 s von selbst und trafen auch Gegner daneben (im Versuch 27 Schaden in 72 cm Abstand). Die Karte verspricht „geht bei Gegnern hoch“. Jetzt zerfällt eine abgelaufene Mine ohne Explosion. Tritt ein Gegner darauf, geht sie hoch wie bisher (36 Schaden).

**Waffen**
- **Schutzkuppel und Energieschild:** Sie zählten jede Schrotkugel einzeln. Ein Schuss mit der Pump (8 Kugeln) leerte die Kuppel (2 Treffer) und machte trotzdem 78 Schaden. Jetzt zählt ein Schuss als ein Treffer: Die Kuppel hat danach noch 1 Treffer übrig, dahinter kommt kein Schaden an.
- **Feuerrate:** Bei jedem Schuss ging der Rest des laufenden Bildschritts verloren. Die Waffen schossen deshalb langsamer als angegeben, je nach Bildrate verschieden stark. Jetzt wird der Rest mitgenommen. Gemessen im Testbrowser (Taste F 4 s gehalten, Schüsse pro Sekunde Spielzeit, vom ersten bis zum letzten Schuss):

  | Waffe | angegeben | 0.27.1 | 0.28 |
  |---|---|---|---|
  | LMG | 9,5 | 8,42 | 9,55 |
  | MP5 | 9 | 8,35 | 9,03 |
  | M4A1 | 7 | 6,44 | 7,06 |
  | Glock | 4,5 | 4,31 | 4,49 |

  Der Testbrowser lief dabei mit 11 bis 30 Bildern pro Sekunde.
- **Zielmodus:** Mit der Einstellung „Zielen: Umschalten“ (und am Handy mit dem Zielknopf) blieb man nach dem eigenen Abschuss im Zielmodus, sogar bis ins nächste Match. Jetzt endet der Zielmodus mit dem Abschuss.

**Raketenkrieg online (als Gast)**
- Holt ein Gast eine Rakete herunter, sieht er jetzt selbst „Abgeschossen!“ und „+40 Schrott“. Bis 0.27 sah das nur der Gastgeber. Der Schrott kam auch vorher schon an.
- **Kaufen:** Kaufte ein Gast zweimal kurz hintereinander und reichte der Schrott nur für den ersten Kauf, las er trotzdem zweimal „gebaut“ (zum Beispiel „Geschützturm gebaut“). Gebaut wurde aber nur das Erste. Jetzt rechnet der Gast seine noch offenen Käufe mit und liest „Zu wenig Schrott – noch 249 fehlen“ (im Versuch hatte er 301 Schrott, die Raketenabwehr kostet 300, der Geschützturm 250).
- Lehnt der Gastgeber den Kauf eines Gasts ab, bekommt der Gast jetzt den Grund angezeigt, zum Beispiel „Alle Bauplätze sind belegt“. Vorher kam keine Antwort.
- Steht beim Fehlbetrag nichts Sinnvolles zur Verfügung (der Schrott-Stand des Gasts ist noch nicht aktuell), heißt die Meldung nur „Zu wenig Schrott“ statt „noch 0 fehlen“. Das gilt auch an den Waffenständern.
- **Magazin:** Gäste sahen bei Magazinen über 99 Schuss (LMG mit Trommelmagazin: 102) „102 / 99“. Jetzt stimmt die Anzeige.

**Texte**
- Perk „Schrotflinte“: nennt jetzt auch „−30 % Schaden je Kugel“ und das kleinere Magazin.
- „Magnet“ (Raketenkrieg): „Klaut je Gegner 50 % Schrott (bis 500)“. Vorher fehlte die Grenze. Außerdem trennte der Zeilenumbruch in der alten Karte „50“ von „%“.
- EMP-Karte im Basis-Menü auf Englisch: Der Text war abgeschnitten („… and shield for 12.“). Jetzt heißt er „Knocks out defenses and shield for 12 s“ und passt ganz in die Karte.
- Basis-Menü auf Englisch: In drei Karten stand die Einheit allein in der nächsten Zeile (Reparatur „30“ / „s“, EMP „12“ / „s“, Inferno „10“ / „s“). Jetzt bleiben Zahl und Einheit zusammen. Geprüft am PC, Laptop, Tablet und großen Bildschirm.
- Arsenal, Fähigkeiten: „nur Deathmatch, Team-Deathmatch und Raketenkrieg“. Vorher fehlte der Raketenkrieg.
- Aufsatz „Kompensator“: „−30 % Streuung“. Vorher stand dort „beim Dauerfeuer“, er wirkt aber immer.
- Aufsatz „Langer Lauf“: „+20 % Kugeltempo, fliegt 38 % weiter“. Vorher „+15 % Reichweite“. Weil die Kugel schneller und länger fliegt, kommt sie 1,2 × 1,15 = 1,38-mal so weit.
- AK: „Sturmgewehr mit viel Wucht“ statt „mit viel Durchschlag“. „Durchschlag“ heißt im Spiel, dass Kugeln durch Gegner fliegen. Das kann die AK nicht.
- Einstellung „Events“ heißt jetzt „Events (nur Klassik)“, denn sie wirkt nur dort.
- Alle neuen Texte gibt es auch auf Englisch. Die längeren Texte passen: Perk-Karten am PC, am Handy quer und im kleinen Fenster, Arsenal im Rundgang mit 0.28 (PC und Handy, Deutsch und Englisch). Im Basis-Menü war der neue Magnet-Text zuerst zu lang. Der jetzige passt am PC, Laptop, Tablet und großen Bildschirm, auf Deutsch und Englisch (am Handy zeigen die Karten nur den Namen).

**Tests**
- Neue Testdatei `tests/treffer.js` (38 Prüfungen in 7 Abschnitten):
  1. Zielen auf einen Roboter in 3 m Entfernung: Kuppel = Kopftreffer, Gesicht = Treffer, 30 cm darüber = daneben. Geschossen wird echt, gezählt wird, was der Gegner abbekommt.
  2. Dasselbe beim Zombie, dazu: Allein mit Wiederbeleber geht das Spiel weiter, nach 2,5 s steht man wieder.
  3. Fähigkeiten: Restzeit nach Tod und nach 3 s Pause, Q im Tod (mit echter Taste), Warnkreis des Orbitalschlags samt Gegenprobe (Schaden im Kreis, keiner außerhalb), Orbitalschlag auf Wände (über 1.000 Schüsse auf 5 Karten, keiner landet hinter der Wand).
  4. Perks: Sprünge in beiden Reihenfolgen, Adrenalin, Raketenstiefel beim echten Sprint, abgelaufene Mine samt Gegenprobe.
  5. Waffen: Pump gegen Schutzkuppel, Feuerrate der LMG beim Halten der Taste F (gemessen in Spielzeit, ±3 %), Zielmodus nach dem Abschuss.
  6. Die geänderten Texte auf Deutsch und Englisch.
  7. Raketenkrieg: Jede Karte im Basis-Menü zeigt Namen und ganzen Text, Zahl und Einheit stehen in derselben Zeile (PC-Fenster, Deutsch und Englisch).
- Der Test spielt Deathmatch immer auf der Karte Vulkankrater. Auf der kleinen Atomsiedlung, die im Deathmatch per Zufall auch vorkommt, fand er keine freie Strecke für den Orbitalschlag.
- `tests/raketen-online.js`, neuer Abschnitt 9: „Abgeschossen!“ und „+40“ beim Gast, zwei Käufe mit Schrott für nur einen (kein „gebaut“, richtiger Fehlbetrag, der Gastgeber baut nur den ersten), LMG-Magazin 102 beim Gast.
- Drei Prüfungen, die manchmal grundlos scheiterten (im Spiel ändert sich dadurch nichts):
  - `tests/raketen.js`, „Abgefangen … mit eigenem Ton“: Der Rückmelde-Ton kommt höchstens alle 0,11 s (echte Zeit). Der Test feuert seine Raketen schneller hintereinander und löst diese Sperre jetzt vor jedem Schuss.
  - `tests/raketen.js`, „Magnet: 50 % vom Schrott“: Kam das Schrott-Einkommen im selben Bild vor dem Magnet, lag der Gewinn um 2 über der erwarteten Zahl. Der Test vergleicht jetzt mit der Zahl in der Meldung und erlaubt je 1 Schrott Einkommen.
  - `tests/granate.js`, „Fliegt ein Stück weit“: Startete der Spieler zufällig direkt vor einer Wand, prallte die Granate ab und kam nur 43 cm weit. Der Test stellt den Spieler vor dem Wurf auf eine Stelle, von der aus 6 m frei sind.
- Gegenprobe mit der alten Datei 0.27.1: In `tests/treffer.js` schlagen 21 Prüfungen fehl, genau die zu den behobenen Fehlern. Es bestehen nur die Startprüfungen, „keine Fehler“ und die Gegenproben. In `tests/raketen-online.js` schlagen genau die 4 Prüfungen des neuen Abschnitts 9 fehl. Mit 0.28 bestehen alle.
- Bilder vorher und nachher: Zielen auf Roboter und Zombie, EMP- und Magnet-Karte im Basis-Menü (Englisch). Dazu Perk-Karten am PC und Handy.
- **Ergebnisse:**
  - `npm test`: Der erste Lauf scheiterte in `tests/modi.js` an einem echten Fehler (Orbitalschlag an Wandecken, oben beschrieben und behoben). Der zweite Lauf scheiterte in `tests/raketen.js` an der Ton-Sperre im Test, ein dritter Lauf dort an der Magnet-Prüfung, und `tests/granate.js` einmal am Startplatz (alles oben beschrieben). `tests/run.js` bis `tests/zombies.js` bestanden im zweiten Lauf. Nach den Test-Korrekturen bestanden `tests/raketen.js` bis `tests/treffer.js`, jede Datei einzeln gestartet. Damit haben alle 18 Testdateien mit der fertigen Datei 0.28 bestanden.
  - `npm run test:maus` (echte Tasten im Browserfenster: Maus fangen, Esc, Pause, Zielen, Vollbild): 25 von 25 Prüfungen bestanden.
  - Spielstand aus 0.27.1: Ein voller Spielstand (Level 138, alle 44 Skins, 28 Hüte, 38 Waffenskins, 18 Spuren, 9 Effekte und 10 Tänze, Waffen-Teile, 7 Fähigkeiten, Pass mit 340 Punkten und abgeholten Stufen, Statistiken) wurde mit 0.27.1 gespeichert und in 0.28 geladen und wieder gespeichert. Ergebnis: kein einziger Unterschied, keine Fehlermeldung.

**Nicht getestet**
- Echte Handys, Tablets und Controller. Geprüft wurde im Testbrowser mit Handy-Fenstergröße.
- Dass der Knopf der Fähigkeit am Handy im Tod verschwindet, ist nicht eigens geprüft.
- Die Ablehnung eines Kaufs durch den Gastgeber (zum Beispiel weil gerade ein anderer Spieler den letzten Bauplatz belegt hat) ist nicht eigens geprüft. Sie lässt sich im Test nicht zuverlässig herbeiführen.
- Wie sich das neue Zielen für echte Spieler anfühlt. Gemessen ist nur, wo die Kugel trifft.
- Online zwischen zwei Geräten in verschiedenen Netzen. Die Online-Tests laufen mit zwei Fenstern auf demselben Rechner.
- `npm run test:dienst`: Am Online-Dienst (Freunde, Lobby) ist nichts geändert.
- Bildrate, Ladezeit und Speicher: In dieser Version nicht neu gemessen. Diese Messungen folgen.
- Die Feuerrate ist für LMG, MP5, M4A1 und Glock gemessen, nicht für jede Waffe einzeln.
- Andere Browser als Chromium (Firefox, Safari) und der Windows-Launcher. Am Launcher ist nichts geändert.

## 0.27.1-beta – Orbitalschlag schlägt ein, wohin man zielt

**Wunsch von Kaliber96:**
- „Kannst du die orbitalkanone verbessern dass sie nicht 1 Meter vor einem einschlägt“

**Orbitalschlag (Fähigkeit)**
- Warum er oft vor einem einschlug: Bis 0.27.0 suchte der Orbitalschlag seinen Einschlagpunkt nur waagerecht in Fußhöhe und höchstens 5,5 m weit. Ob man nach oben oder unten blickte, spielte keine Rolle. An jeder Kiste und jeder Stufe hielt er an. Deshalb kam er oft direkt vor dem eigenen Roboter herunter.
- Jetzt folgt er dem Fadenkreuz, samt Blick nach oben oder unten. Er schlägt dort ein, wo die Blicklinie auf einen Gegner, den Boden, ein Dach oder eine Wand trifft, bis 25 m weit. Zielt man in den Himmel, kommt er nach 25 m herunter oder am Kartenrand.
- Gemessen in je 36 Versuchen auf zufälligen Karten. Gezielt wurde jedes Mal auf den nächsten Gegner, den man frei sehen kann:
  - Vorher: Bei 22 von 36 Versuchen bekam der Gegner keinen Schaden, weil der Einschlag zu weit weg lag. Im Mittel lag der Einschlag 2,1 m neben dem Gegner, im schlimmsten Fall 13,9 m.
  - Jetzt: Bei allen 36 Versuchen lag der Gegner im Wirkkreis. Meist schlug der Laser genau bei ihm ein, höchstens 1,3 m daneben.
- Steht der Gegner auf einer Kiste oder einem Turm, liegen Warnkreis und Explosion jetzt oben darauf. Vorher steckten beide unsichtbar in der Kiste.
- Online: Wie bisher rechnet der Gastgeber den Einschlag auch für Gäste aus, mit der Blickrichtung, die der Gast schickt. Die Explosion erscheint bei allen Spielern in derselben Höhe.
- Neue Beschreibung im Arsenal: „Nach 1,5 s schlägt ein Laser dort ein, wohin du zielst (bis 25 m weit): bis zu 65 Schaden im großen Umkreis“. Vorher: „Nach 1,5 s schlägt vor dir ein Laser ein: …“. Die englische Fassung ist angepasst.
- Unverändert: Schaden (bis 65), Größe des Wirkkreises, Wartezeit bis zum nächsten Einsatz, die Vorwarnzeit von 1,5 s und der Teleport-Sprung. Andere Explosionen, zum Beispiel einer Granate auf einer Kiste, erscheinen weiterhin am Boden.

**Hinweis im Arsenal**
- Im Reiter „Fähigkeiten“ stand, Spezialfähigkeiten wirken „nur in Deathmatch und Team-Deathmatch“. Sie wirken aber auch im Raketenkrieg. Jetzt steht dort „nur in Deathmatch, Team-Deathmatch und Raketenkrieg“ (englisch „in Deathmatch, Team Deathmatch and Rocket War“).

**Tests**
- `tests/modi.js`, neuer Abschnitt „Orbitalschlag“ (in zwei Deathmatch-Spielen):
  - Zielt man auf einen Gegner (2 bis 20 m entfernt, freie Sicht), schlägt er bei ihm ein (höchstens 30 cm daneben).
  - Zielt man auf den Boden (2,5 bis 12 m entfernt), schlägt er genau dort ein.
  - Zielt man auf eine Wand (6 bis 20 m entfernt), schlägt er direkt davor ein.
  - Zielt man in den Himmel, kommt er in voller Reichweite (25 m) oder am Kartenrand herunter.
  - Steht der Gegner auf einer Kiste, liegen Warnkreis und Explosion (Brandfleck und Feuerball) oben auf der Kiste.
  - Mit der alten Spieldatei 0.27.0 schlagen alle sechs neuen Prüfungen fehl, mit 0.27.1 bestehen sie.
- Bildschirmfotos vorher und nachher:
  - Einschlag beim Zielen auf einen Gegner in 15 m Entfernung, gleiche Karte und gleicher Standort. Vorher explodierte der Laser 5,5 m vor einem (0 Schaden), jetzt beim Gegner (65 Schaden).
  - Arsenal, Reiter „Fähigkeiten“, am PC, am Handy quer und am Handy hochkant, auf Deutsch und Englisch: Die längere Beschreibung passt überall, nichts ist abgeschnitten.
- **Ergebnisse:**
  - `npm test`: alle 17 Testdateien bestanden, zusammen 1.005 Prüfungen, keine fehlgeschlagen (Dauer knapp eine Stunde): `run.js` (94), `intro.js` (28), `tutorial.js` (29), `zombies.js` (45), `raketen.js` (198), `grafik.js` (16), `modi.js` (134), `skins.js` (37), `belohnung.js` (72), `klettern.js` (26), `website.js` (55), `online.js` (64), `zombies-online.js` (12), `raketen-online.js` (53), `sechs.js` (49), `granate.js` (34) und `controller.js` (59). Neu sind 9 Prüfungen in `modi.js`: die sechs oben genannten, dazu „Deathmatch 1 startet“, „Deathmatch 2 startet“ und „keine Fehler“.

**Nicht getestet**
- Echte Handys und Tablets. Geprüft wurde im Testbrowser mit Handy-Fenstergröße.
- Der Orbitalschlag eines Gastes im Online-Spiel wurde nicht eigens geprüft. Der Gastgeber nutzt dafür dieselbe Rechnung mit der Blickrichtung des Gastes. Die übrigen Online-Tests liefen wie immer mit.
- `npm run test:dienst` und `npm run test:maus`: Am Online-Dienst sowie an Maus, Esc und Vollbild ist nichts geändert.
- Der Windows-Launcher: Daran ist nichts geändert.

## 0.27.0-beta – Blech-Pass mit großen Symbolen, neue Bühne für Waffen und Skins

**Wunsch von Kaliber96:**
- „Kannst du im pass die Symbole größer machen und den pass allgemein ansprechender“
- „Die Hintergründe in der Lobby von den Waffen und skins sind hässlich Design das bitte schöner“

**Blech-Pass: große Symbole**
- Gemessen wurde jeweils das kleinste Symbol der ganzen Leiste. Bis 0.26 waren die Symbole höchstens 44 Pixel groß. Jetzt sind es mindestens:
  - 120 Pixel am PC (1280 × 720),
  - 107 Pixel im kleineren Fenster (1280 × 650),
  - 59 Pixel am Handy quer (844 × 390),
  - 60 Pixel am Handy hochkant (360 × 640).
- Die Karten nutzen die Höhe der Leiste aus. Vorher war über und unter den Karten viel leerer Platz.
- Neue Symbole im Comic-Stil:
  - Münzen: eine Münze, ab 1.000 ein Münzhaufen, ab 3.000 zusätzlich ein Münzturm.
  - Juwelen: ein Juwel, ab 10 drei Juwelen.
  - Kisten: eine gezeichnete Kiste in ihrer Farbe, mit Metallbändern und Schloss.
  - Spuren: ein Komet in der Farbe der Spur, die Regenbogen-Spur bunt.
  - Skins, Waffenskins und andere Gegenstände: ihr Vorschaubild in groß.
- Hinter jedem Symbol liegt ein Strahlenkranz. Die Zahlen stehen in der dicken Comic-Schrift.

**Blech-Pass: ansprechender**
- Auch noch nicht erreichte Stufen behalten ihre Farbe: Pass-Reihe goldgelb, Gratis-Reihe blau, beide mit Rasterpunkten. Vorher waren sie graubraun bzw. graublau. Jetzt sind sie nur leicht abgedunkelt.
- Was man abholen kann, hat einen weißen, pulsierenden Rahmen und drehende Strahlen. Abgeholte Karten werden dunkler.
- Die Schilder „PASS“ und „GRATIS“ (englisch „FREE“) stehen links direkt neben ihrer Reihe und bleiben beim Wischen stehen. Vorher standen „★ PASS“ und „GRATIS ♦“ klein über der Leiste.
- Die Leiste hat einen violetten Hintergrund mit Rasterpunkten.
- Beim Öffnen sind die gerade erreichte und die nächste Stufe ganz zu sehen. Am PC, am Tablet und am Handy quer steht die nächste Stufe in der Mitte der Leiste. Am Handy hochkant passen nur gut zwei Karten nebeneinander: Dort steht die erreichte Stufe ganz links neben den Schildern und die nächste daneben. Nach dem Kauf einer Stufe rollt die Leiste weiter.
- Wer am Gerät „Bewegung reduzieren“ eingestellt hat, bekommt keine pulsierenden Rahmen und drehenden Strahlen.

**Waffen- und Skin-Ansicht (Arsenal, Inventar, Shop)**
- Statt blassem Hellblau steht alles auf einer kräftigen Comic-Bühne in Königsblau:
  - Rückwand mit bunten Lichtwolken (rosa, türkis, violett), Rasterpunkten und Blechfugen mit Nieten.
  - Boden mit einem Strahlenkranz wie eine Comic-Sonne. Er dreht sich ganz langsam (eine Umdrehung in etwa 3,5 Minuten). Dazu ein heller Lichtschein und Ringe um den Drehteller.
  - Drehteller aus gebürstetem Blech mit 16 Nieten, darum ein gelb-dunkelblauer Warnstreifen-Ring.
- Die Bühne bleibt hell und bunt, wie früher gewünscht („heller und schöner“).
- Warum es vorher blass aussah: Das Spiel rechnet alle Farben mit einer Film-Farbkurve um, damit Licht natürlich wirkt. Diese Kurve macht kräftiges Hellblau blass, fast weiß. Boden und Rückwand der Bühne werden jetzt ohne diese Kurve gezeichnet. Roboter und Waffen werden weiter wie bisher gezeichnet.
- Beim Kisten-Öffnen und im Startbildschirm bleibt der dunkle Raum wie bisher.
- **Die Waffe dreht sich um ihre Mitte** (im Arsenal und im Reiter „Waffenskins“). Bis 0.26 lag der Drehpunkt nahe am Lauf, der Kolben schwenkte weit aus. Bei 7 von 9 Waffen ragte die Waffe dadurch bei jeder Umdrehung eine Zeit lang aus dem freien Bildbereich (hinter die Liste oder über den Bildrand): am PC bis zu 48 Pixel, am Handy hochkant bis zu 44 Pixel. Jetzt bleibt jede Waffe bei der ganzen Umdrehung im Bild. Gemessen über eine ganze Umdrehung bei 1280 × 720, 1280 × 650, 844 × 390 und 390 × 844.

**Tests**
- `tests/modi.js`, Blech-Pass in allen vier Fenstergrößen (1280 × 720, 1280 × 650, 844 × 390, 360 × 640):
  - Die Symbole sind mindestens 52 Pixel groß (bis 0.26 höchstens 44).
  - Die Schilder „PASS“ und „GRATIS“ stehen genau neben ihrer Reihe.
  - Die nächste Stufe ist beim Öffnen ganz zu sehen und nicht hinter den Schildern versteckt.
- `tests/modi.js`, Blech-Pass am PC und am Handy hochkant: Beim Öffnen und nach dem Kauf einer Stufe sind die gerade erreichte und die nächste Stufe ganz zu sehen.
- `tests/skins.js`:
  - Das Arsenal zeigt die helle Bühne mit Drehteller-Platte und Warnstreifen. Boden und Wand werden ohne Film-Farbkurve gezeichnet.
  - Beim Kisten-Öffnen bleibt der Raum dunkel wie bisher, ohne Platte und Warnstreifen.
  - Die Waffe dreht sich um ihre Mitte. Mit 0.26 gemessen lag der Drehpunkt ein Fünftel bis ein Viertel der Waffenlänge neben der Mitte, jetzt genau in der Mitte.
- Bildschirmfotos vorher und nachher: Blech-Pass ohne und mit Pass, Arsenal, Inventar und Shop, jeweils am PC, am Handy quer und am Handy hochkant. Dazu der Pass auf den Stufen 9, 24 und 49 und Pass und Inventar auf Englisch.
- **Ergebnisse:**
  - `npm test`: alle 17 Testdateien bestanden, zusammen 996 Prüfungen, keine fehlgeschlagen (Dauer gut 50 Minuten): `run.js` (94), `intro.js` (28), `tutorial.js` (29), `zombies.js` (45), `raketen.js` (198), `grafik.js` (16), `modi.js` (125), `skins.js` (37), `belohnung.js` (72), `klettern.js` (26), `website.js` (55), `online.js` (64), `zombies-online.js` (12), `raketen-online.js` (53), `sechs.js` (49), `granate.js` (34) und `controller.js` (59). Neu sind 16 Prüfungen in `modi.js` und 6 in `skins.js`.
  - Ein erster Gesamtlauf wurde nach wenigen Minuten abgebrochen, um noch die Pass-Ansicht am Handy hochkant zu verbessern. Der vollständige Lauf prüfte die endgültige Fassung.
  - Vorher einzeln: `modi.js` (125) und `skins.js` (37) bestanden.
  - Bildschirmfotos von Arsenal, Inventar und Shop mit 0.26 und 0.27, je am PC, am Handy quer und am Handy hochkant: 18 Ansichten, keine Fehlermeldung.

**Nicht getestet**
- Echte Handys und Tablets. Geprüft wurde im Testbrowser mit Handy-Fenstergröße und nachgebildeter Touch-Bedienung.
- Andere Browser als Chromium (Firefox, Safari). Strahlenkranz und Kometenschweif nutzen neuere Gestaltungsmittel, die Browser erst seit etwa 2023 kennen. Wie der Pass in älteren Browsern aussieht, ist nicht geprüft.
- Wie flüssig die neuen Bewegungen (pulsierende Rahmen, drehende Strahlen, drehender Boden) auf schwachen Handys laufen.
- Online-Spiel und Maus: Daran ist nichts geändert. `npm run test:dienst` und `npm run test:maus` liefen deshalb nicht.
- Der Windows-Launcher. Daran ist nichts geändert.

## 0.26.0-beta – Feinschliff: Speicher, Englisch, Blech-Pass, Controller, Raketenkrieg

**Wunsch von Kaliber96:**
- „Verbessere Blechduell noch einmal spürbar. Keine neuen großen Spielmodi, sondern das, was schon da ist, besser machen. Der Stil des Spiels bleibt (Roboter, Blech, Comic-Look).“
- Erst eine Bestandsaufnahme: alle Spielarten, PC und Handy, Deutsch und Englisch, Controller, Bots gegeneinander. Dann 5 bis 8 Verbesserungen in der Reihenfolge Fehler, Tempo, Bedienung, Balance, Aussehen.

**Bestandsaufnahme**
- Rundgang im Testbrowser durch alle Menüs und Fenster und durch alle acht Spielarten, am PC und am Handy, mit Bildschirmfotos. Die Spielarten starten, pausieren und enden ohne Absturz und ohne Fehlermeldung. Der Rundgang lief auf Englisch, weil dort mehr Lücken zu erwarten waren; die deutsche Oberfläche prüfen die übrigen Tests.
- Gefunden: Grafikspeicher läuft mit jedem Match voller, halb deutsche Texte im englischen Spiel, Blech-Pass auf Laptops abgeschnitten, zwei Schwächen beim Controller, falsche Spielerzahl in der Lobby beim Gast, festhängende Kampfroboter, schwache Rückmeldung bei eigenen Raketen, Inferno und Magnet zu schwach, zwei Stellen, die schlecht zu lesen sind.
- Ladezeit im Testbrowser bis zum Startbild: etwa 7 Sekunden am PC, etwa 14 Sekunden mit künstlich gebremstem Prozessor (wie ein schwaches Handy). Den größten Teil braucht der Aufbau der Grafik beim Start. Daran ist in dieser Version nichts geändert.

**Fehler behoben**
- **Grafikspeicher:** Nach jedem Match blieben Formen und Bilder im Grafikspeicher liegen: Türen, Fenster und Stationen im Zombie-Modus, Hüte und Waffen aller Roboter, bei jedem Waffenwechsel die alte Waffe in der Hand, die Spiegelung des Himmels und das Polarlicht der Eiswelt. Nach vier Matches (Zombies, Zombies, Waffen-Wettlauf, Jeder gegen jeden) waren es 1.023 liegengebliebene Teile, jetzt 0. Aufgeräumt wird nur, was nirgends mehr gebraucht wird. Das dauert etwa 1 Millisekunde.
- **Kampfroboter hingen fest:** Landete die Robo-Kapsel vor dem Kern und stand das Bauwerk dahinter, liefen die Roboter gegen den Kern und schossen bis zum Ende ihres Akkus kein einziges Mal. In Bot-Matches passierte das bei etwa jedem fünften Einsatz. Jetzt merken sie nach 2 Sekunden, dass sie nicht weiterkommen, und schießen auf ein Bauwerk in Reichweite, sonst auf den Kern (so war es schon in 0.22 gedacht: erst Spieler, dann Bauwerke, zuletzt der Kern). In 18 von 18 Versuchen haben sie geschossen.
- **Lobby beim Gast:** Die Trainings-Zielscheiben in der Lobby-Halle zählten beim Gast als Spieler („6 Spieler“ statt 2). Ihr Name war abgeschnitten („Wanderscheib“) und auf Englisch nicht übersetzt.
- **Blech-Pass:** Bei 1280 × 720 und 1280 × 650 (Laptop, kleines Fenster) lag „Alles abholen“ unter dem Bildrand, die Karten waren nur 61 Pixel hoch. Am kleinen Handy hochkant (360 × 640) war die Belohnungsleiste nicht zu erreichen. Die Markierung „DU“ verdeckte den Text der Karte.

**Bedienung**
- **Blech-Pass neu aufgeteilt:** Im Querformat bis 900 Pixel Höhe (Laptop, kleines Fenster, Tablet quer, Handy quer) stehen links Infos und Aufgaben und rechts die Belohnungsleiste. Hochkant lässt sich die Seite wischen, die Leiste behält eine Mindesthöhe. „DU“ steht jetzt neben dem Kreis auf der Linie, die Krone des nächsten Meilensteins bleibt sichtbar.
- **Controller:** Im Blech-Pass startet der Rahmen auf der nächsten Stufe, Karten am Rand werden ganz ins Bild geschoben. Nach B steht der Rahmen wieder auf dem Knopf, der das Fenster geöffnet hat (Pass, Arsenal usw.).
- **Englisch:** Arsenal-Hinweis („Your level: 7. Weapons und Teile schaltest du …“ war halb deutsch), Platzhalter in Eingabefeldern (Code eingeben, z. B. Lena, Nachricht …), „YOU“ statt „DU“ im Pass, Zahlen mit Komma als Tausendertrennzeichen (1,500 statt 1.500).

**Raketenkrieg: Rückmeldung an den Schützen**
- Trifft die eigene Rakete, steht unten bei den Meldungen zum Beispiel „Hammer trifft: 960 Schaden“, grün, mit Treffer-Ton. Wird sie abgefangen: „Hammer abgefangen!“, rot, mit eigenem kurzem Ton.
- Raketen derselben Art kurz nacheinander stehen in einer Zeile, zum Beispiel „Schwarm: 6 Treffer · 830 Schaden“. Fängt die Abwehr einen Teil ab, wird die Zeile gelb: „Schwarm: 5 Treffer · 1 abgefangen · 751 Schaden“ (beides so im Testbrowser gegen eine Bot-Basis erschienen, die gelbe Zeile, nachdem der Bot eine Raketenabwehr gebaut hatte).
- EMP: „EMP trifft: Abwehr und Schild 12 s lahm“ oder „EMP verpufft – keine Basis getroffen“. Inferno und Robo-Kapsel bekommen den Zusatz „· Brandfeld“ bzw. „· Roboter gelandet“.
- Online bekommen Gäste dieselbe Meldung: Der Gastgeber schickt mit, wem die Rakete gehört und wie viel Schaden sie gemacht hat. Ältere Nachrichten ohne diese Angaben bleiben gültig.
- Auch auf Englisch („Hammer hits: 960 damage“, „Sparrow intercepted!“).

**Raketenkrieg: Balance**
- Gemessen mit Bot-Matches im Zeitraffer: 30 Matches 1 gegen 1 und 20 Matches alle gegen alle, einmal mit den alten und einmal mit den neuen Werten.
- **Inferno** hält jetzt 3 Treffer der Raketenabwehr aus (vorher 2).
  - Vorher wurden 45–57 % abgeschossen, jetzt 26–29 %.
  - Schaden an Kern und Schild je 100 Schrott: vorher 52–63, jetzt 84–90.
- **Magnet** klaut jetzt 50 % statt 30 % (weiter höchstens 500 pro Spieler) und hält ebenfalls 3 Treffer aus.
  - Vorher brachte ein Treffer im Schnitt nur 51–81 Schrott, bei 400 Schrott Preis. 67–80 % wurden abgeschossen.
  - Jetzt sind es etwa 220 Schrott pro Treffer, 11–25 % werden abgeschossen.
  - Die Bots kaufen den Magneten selten. Die Zahlen beruhen deshalb auf wenigen Einsätzen (4 bis 15 je Serie) und schwanken stark.
- **Kampfroboter:** 200 statt 150 Leben, 9 statt 6 Schaden pro Schuss (an Bauwerken und am Kern 10,8 statt 7,2). Grund: Pro Schrott richteten sie mit Abstand am wenigsten aus (40–47 Schaden an Bauwerken je 100 Schrott, Hammer 97–105). Jetzt sind es 70–78.
- **Unverändert:**
  - Funkturm: Die Seite, die ihn am längsten hielt, lag am Ende in 57–67 % der Duelle vorn (Zufall wäre 50 %). Ein spürbarer, aber kein entscheidender Vorteil.
  - Hammer: Er bleibt die stärkste Rakete pro Schrott (144–155 Schaden an Kern und Schild je 100 Schrott).

**Aussehen**
- Spielarten-Wähler: Raketenkrieg hat jetzt wie die anderen Spielarten eine Unterzeile („Basen & Raketen“, englisch „Bases & rockets“).
- Blech-Pass: Die Seltenheit („Selten · Waffen“) steht auf einem dunklen Schildchen in ihrer Farbe. Auf den hellen Karten war sie kaum zu lesen.

**Tests**
- Für jeden behobenen Fehler gibt es eine neue Prüfung, damit er nicht wiederkommt:
  - Grafikspeicher: `tests/grafik.js` Abschnitt 9c. Zombies, Zombies, Waffen-Wettlauf mit 5 Waffenwechseln und Jeder gegen jeden nacheinander. Danach hält die Grafikkarte keine verwaisten Formen und Bilder mehr (vor 0.26: über 1.000).
  - Kampfroboter: `tests/raketen.js` Abschnitt 3b. Drei Roboter landen vor dem Kern, das einzige Bauwerk steht dahinter: Sie schießen nach kurzer Zeit.
  - Lobby beim Gast: `tests/online.js` Abschnitt 11. Der Gast sieht „2 Spieler“, die Zielscheiben heißen vollständig „Zielscheibe“ und „Wanderscheibe“.
  - Englisch: `tests/modi.js`. „YOU“ im Pass, Komma als Tausendertrennzeichen, vollständiger Arsenal-Hinweis, englische Platzhalter. Auf Deutsch bleibt alles wie vorher.
  - Blech-Pass: `tests/modi.js`. Bei 1280 × 720, 1280 × 650, Handy quer (844 × 390) und Handy hochkant (360 × 640, nach Wischen) sind Leiste und „Alles abholen“ ganz im Bild. Die Karten sind mindestens 80 Pixel hoch, „DU“ steht neben dem Kreis, die Seltenheit ganz in der Karte.
  - Controller: `tests/controller.js` Abschnitt 6. Pass mit A geöffnet: Rahmen auf der nächsten Stufe. Mit dem Steuerkreuz durch die Leiste: Die gewählte Karte ist ganz zu sehen. Nach B steht der Rahmen wieder auf „Blech-Pass“ bzw. „Arsenal“.
- Außerdem neu geprüft:
  - `tests/raketen.js` Abschnitt 12: Treffer („Spatz trifft: … Schaden“, genau der Schaden, den die Gegner-Basis verliert), abgefangen, Schwarm in einer Zeile, EMP. Dazu: Die Meldung wird wirklich gezeichnet, gegnerische Raketen lösen keine Meldung aus, die Töne stimmen, alles auch auf Englisch.
  - `tests/raketen.js` Abschnitt 11: Inferno und Magnet überstehen zwei Abwehr-Treffer, der dritte holt sie herunter. Der Magnet klaut 50 %.
  - `tests/raketen-online.js`: Der Gast bekommt die Treffermeldung samt Schaden vom Gastgeber und die Meldung „Spatz abgefangen!“.
  - `tests/modi.js`: Alle acht Spielarten haben eine Unterzeile, die Seltenheit steht auf dunklem Schildchen.
- **Online-Tests: Die Testfenster fangen die Maus nicht mehr** (neue Einstellung `ohneFangen` in `tests/lib.js`; genutzt in `online.js`, `zombies-online.js`, `raketen-online.js`, `sechs.js` und `dienst.js`).
  - Grund: Im ersten Gesamtlauf stürzte `tests/online.js` mitten im Match ab, das Gast-Fenster belegte über 10 GB Speicher.
  - Nachgemessen: Der Testbrowser ohne Bildschirm erzeugt bei gefangener Maus von selbst ständig künstliche Mausbewegungen (in 0.25 gezählt: etwa 750 pro Sekunde), die sich auf dem ausgelasteten Rechner stauen. Mit gefangener Maus wuchs das Gast-Fenster in gut einer Minute von 470 MB auf 1,7 GB und reagierte kaum noch. Ohne Fangen blieb es 45 Sekunden lang bei 340–350 MB.
  - Mit 0.25 passiert im selben Test genau dasselbe (über 3 GB nach gut 1,5 Minuten Match). Es ist also kein neuer Fehler im Spiel. Dass ein normaler Browser mit Bildschirm davon nicht betroffen ist, wurde in 0.25 nachgeprüft.
  - Mit der Anpassung lief der Match-Teil von `tests/online.js` in 26 Sekunden durch, der Speicher blieb unter 420 MB. Das Spiel selbst ist dafür nicht geändert. Das Fangen der Maus prüft weiter `tests/maus.js` in einem echten Browserfenster.
- **Ergebnisse:**
  - `npm test`: alle 17 Testdateien bestanden, zusammen 974 Prüfungen, keine fehlgeschlagen. Im Gesamtlauf bestanden zuerst `run.js` (94), `intro.js` (28), `tutorial.js` (29), `zombies.js` (45), `raketen.js` (198), `grafik.js` (16), `modi.js` (109), `skins.js` (31), `belohnung.js` (72), `klettern.js` (26) und `website.js` (55). Dann brach `online.js` wegen des Speicherstaus im Testbrowser ab (siehe oben). Nach der Anpassung liefen `online.js` (64) und die übrigen fünf Dateien einzeln: `zombies-online.js` (12), `raketen-online.js` (53), `sechs.js` (49), `granate.js` (34) und `controller.js` (59). Das Spiel war bei allen Läufen dasselbe.
  - `npm run test:dienst` (echter Online-Dienst): 20 bestanden. Geprüft wurden Freundesanfrage, Lobby per Code, Match und öffentliche Lobby. Beide Browser liefen auf demselben Rechner.
  - `npm run test:maus` (echtes Browserfenster): 25 bestanden. An Maus und Esc ist nichts geändert, der Test lief zur Sicherheit trotzdem.
  - Spielstand aus 0.25: Ein voller Spielstand wurde mit 0.25 gespeichert und in 0.26 geladen und wieder gespeichert. Er enthielt alle 44 Skins, 28 Hüte, 38 Waffenskins, 18 Spuren, 9 Effekte und 10 Tänze, dazu Waffen-Teile, Level 138, Coins, Juwelen, Pass und Statistiken. Ergebnis: kein einziger Unterschied, keine Fehlermeldung.
  - Bildschirmfotos am PC (1280 × 720) und am Handy quer (844 × 390), jeweils auf Deutsch und Englisch: Hauptmenü, Spielarten-Wähler, Blech-Pass, Basis-Menü im Raketenkrieg, Treffermeldung, Schwarm und Deathmatch. Dazu die gelbe Schwarm-Meldung gegen eine echte Raketenabwehr. Alle Spielarten starteten, keine Fehlermeldungen.

**Nicht getestet**
- Echte Handys, Tablets und Controller. Geprüft wurde im Testbrowser mit Handy-Fenstergröße und nachgebildeter Touch-Bedienung bzw. mit einem nachgebildeten Controller.
- Spielen über das Internet zwischen zwei Geräten in verschiedenen Netzen. `test:dienst` läuft mit beiden Browsern auf demselben Rechner.
- Die Balance mit echten Spielern. Die Zahlen stammen aus Bot-Matches im Zeitraffer.
- Wie der neue Ton „abgefangen“ klingt. Geprüft ist nur, dass er abgespielt wird (der Testrechner hat keine Lautsprecher).
- Ladezeit auf echten Handys. Im Testbrowser gemessen, aber in dieser Version nicht verbessert.
- Andere Browser als Chromium (Firefox, Safari) und der Windows-Launcher. Am Launcher ist nichts geändert.

## 0.25.0-beta – Raketenkrieg: Inferno, Magnet, Funkturm, Match-Bilanz

**Wunsch von Kaliber96:**
- „Kannst du mehr feautures zum raketenmodus hinzufügen und ihn allgemein weiter ausbauen“

**Neue Rakete „Inferno“ (600 Schrott)**
- Der Einschlag selbst ist schwach (etwas schwächer als ein Spatz), dafür brennt die getroffene Stelle 10 Sekunden lang (Kreis mit 3,4 m Radius).
- Das Feuer schadet allem, was nicht zur Seite des Starters gehört:
  - Kern: 55 Leben pro Sekunde. Ein Schild fängt den Schaden wie sonst ab, lädt aber nicht nach, solange es brennt.
  - Bauwerke: 16 pro Sekunde. Spieler am Boden: 12 pro Sekunde. Kampfroboter: 25 pro Sekunde.
  - Die eigenen Leute verbrennen nicht am eigenen Feuer.
- Brennende Basis: Feuerteppich mit Flammen, Glut und Rauch, Knistern. Alarm „INFERNO IM ANFLUG!“ und „DEINE BASIS BRENNT!“, dazu die Restzeit.
- Auf der Minikarte als oranger Kreis.

**Neue Rakete „Magnet“ (400 Schrott)**
- Kleiner Sprengkopf. Beim Einschlag verliert jeder Spieler der getroffenen Seite 30 % seines Schrotts (höchstens 500 pro Spieler).
- Alles geht an den, der den Magneten gestartet hat. Hat er das Match verlassen, bekommt es ein anderer Spieler seiner Seite.
- Lila Blitze und goldene Funken. Meldungen: „Magnet: +300 Schrott geklaut!“ bzw. „Magnet! Dir wurden 300 Schrott geklaut“ mit Alarm.

**Funkturm in der Kartenmitte**
- Auf dem Denkmal in der Mitte steht ein Funkmast. Solange eine Seite ihn hält, bekommt jeder ihrer Spieler 3 Schrott pro Sekunde zusätzlich (im Endspurt doppelt).
- Einnehmen: Nur Spieler einer Seite stehen im Kreis um den Turm (3,2 m Radius).
  - 7 Sekunden, um einen fremden Turm zu neutralisieren, noch einmal 7 Sekunden zum Einnehmen. Jeder weitere Spieler der Seite macht es 50 % schneller.
  - Wer beim Einnehmen im Kreis steht, bekommt 100 Schrott und 2 Punkte.
  - Stehen mehrere Seiten im Kreis, ist er umkämpft und nichts ändert sich. Steht niemand drin, geht ein angefangener Fortschritt langsam wieder zurück.
- Fahne und Lichter in der Farbe der Seite, die ihn hält, Leuchtring am Boden, drehende Radarschüssel.
- Anzeige oben neben den Basen (wem er gehört, Fortschritt), Zeile in der Bildmitte, solange man im Kreis steht, Symbol auf der Minikarte, Ansagen und Funkton beim Einnehmen und Verlieren.

**Match-Bilanz am Endbildschirm**
- Für jeden Spieler: gestartete und abgefangene Raketen, Schaden an gegnerischen Kernen, zerstörte Bauwerke, verdienter Schrott.
  - Abgefangene Raketen zählen auch, wenn die eigene Raketenabwehr trifft.
  - Verdienter Schrott: Einkommen, Belohnungen und Magnet. Start-Schrott und Admin-Schrott zählen nicht. Der Admin-Schrott bleibt damit auch hier unsichtbar.
- Auszeichnungen für die Besten: Raketen-Ass (ab 3 Raketen), Abfangjäger (ab 2), Basis-Knacker (ab 300 Schaden), Abrissbirne (ab 2 Bauwerken), Schrottkönig, Funkturm-Held (ab 15 Sekunden am Turm). Bei Gleichstand gewinnt, wer in der Punktetabelle weiter oben steht.
- Die eigene Zeile ist hervorgehoben.
- Online rechnet der Gastgeber, die Gäste bekommen die Zahlen zum Matchende.
- „Revanche“ und „Menü“ bleiben unten im Bild, obwohl der Endbildschirm im Raketenkrieg dadurch länger ist.

**Basis-Menü**
- Neun Raketen. Inferno und Magnet liegen auf den Tasten Ü und + (englische Tastatur: [ und ], am Ziffernblock / und *).
- Lange Namen wie „Robo-Kapsel“ stehen auf kleinen Handys zweizeilig statt abgeschnitten.

**Bots**
- Kaufen Inferno vor allem gegen Basen mit vielen Bauwerken und den Magneten gegen Gegner, die viel Schrott gespart haben.
- Gehen zum Funkturm, wenn er nicht ihrer Seite gehört, und laufen aus Brandfeldern heraus.

**Fehler behoben**
- Basis-Menü: Wer B schnell zweimal drückte (Menü zu und gleich wieder auf), sah das Menü manchmal von selbst wieder zugehen. Grund: Beim Schließen fängt das Spiel die Maus wieder ein, und das kam erst an, als das Menü schon wieder offen war. Jetzt bleibt das Menü offen. Ein Klick ins Bild schließt es wie bisher.

**Sonst**
- Alles auch auf Englisch. Der Hilfetext im Menü nennt den Funkturm.
- Speicher beim Online-Gast (aus 0.23/0.24 offen): Kein Fehler im Spiel. Der Testbrowser ohne Bildschirm erzeugt bei gefangener Maus etwa 750 künstliche Mausbewegungen pro Sekunde, die sich bei voll ausgelastetem Rechner im Speicher stauen. Ein normaler Browser mit Bildschirm blieb unter derselben Last 3,5 Minuten lang stabil bei 300–390 MB.

**Tests**
- `tests/raketen.js`: an den Funkturm in der Anzeige oben und an die neun Raketen im Basis-Menü angepasst. In Abschnitt 6 („Bots spielen selbst“) wird jetzt auch geprüft, dass die Bots den Funkturm einnehmen.
  - Neuer Abschnitt 11 mit 29 Prüfungen:
    - Inferno per Taste Ü: Brandfeld mit 3,4 m Radius für 10 Sekunden, der Kern verliert 500 bis 600 Leben, ein Gegner im Feuer verliert Leben, das Brandfeld geht an die Gäste. Inferno auf die eigene Basis: beide Alarme, wer es gestartet hat, verbrennt nicht.
    - Magnet: 30 % gehen an den Starter, mit Meldung. Bei 5.000 Schrott sind es höchstens 500, mit Meldung und Alarm.
    - Funkturm: am Anfang neutral, allein im Kreis nach 7 Sekunden eingenommen (+100 Schrott), danach 8 statt 5 Schrott pro Sekunde. Der Gegner braucht 7 Sekunden zum Neutralisieren und 14 bis zur Übernahme. Stehen beide Seiten im Kreis, ändert sich nichts. Der Turm geht an die Gäste.
    - Match-Bilanz (2 gegen 2): Am Anfang steht alles auf 0. Gestartete und abgefangene Raketen, Basis-Schaden, verdienter Schrott und Zeit am Turm zählen richtig. Der Endbildschirm zeigt eine Zeile je Spieler und die Auszeichnungen, der Revanche-Knopf bleibt im Bild. Ein Gast übernimmt die Zahlen. Bilanz und neue Meldungen gibt es auch auf Englisch.
  - Im ganzen Testlauf: 188 Prüfungen, bestanden.
- `tests/raketen-online.js`: neuer Abschnitt 3d mit 3 Prüfungen. Der Gast sieht den Funkturm (Farbe, Anzeige, Ansage) und das Brandfeld des Gastgebers. Kauft der Gast einen Magneten, rechnet der Gastgeber, und der Gast bekommt den Schrott und die Meldung. Dazu kommt eine Prüfung der Match-Bilanz beim Gast am Matchende (alle 4 Spieler, seine Rakete und sein Schrott zählen mit).
  - Einzeln gelaufen: 51 Prüfungen, bestanden.
- `tests/controller.js`: neuer Abschnitt 4c mit 4 Prüfungen. Das Steuerkreuz führt im Basis-Menü zu Inferno und Magnet, A kauft und startet sie, B schließt das Menü.
  - Einzeln gelaufen: 54 Prüfungen, bestanden.
- `npm run test:maus` (echtes Browserfenster, echte Tasten): neuer Abschnitt 5b.
  - B zweimal im Abstand von 1 ms: Das Menü bleibt offen. Gegenprobe mit der alten Fassung: Dort schlägt diese Prüfung an.
  - Ein Klick ins Bild schließt das Menü weiterhin.
  - 25 Prüfungen, bestanden.
- Bildschirmfotos und Messungen:
  - Basis-Menü mit neun Raketen am PC (1280 × 720) und am Handy (844 × 390 und 667 × 375, das kleine Handy auch auf Englisch).
  - Inferno- und Magnet-Einschlag, Funkturm aus der Nähe und von oben.
  - Match-Bilanz am PC und am Handy (das kleine Handy auch auf Englisch).
  - Anzeige oben mit 6 Basen und Funkturm am kleinen Handy (667 × 375, deutsch und englisch): Nichts überlappt, nichts ragt aus dem Bild.
  - Dabei aufgefallen und behoben: Das Funkturm-Symbol sah wie ein „Ä“ aus, „Robo-Kapsel“ war am kleinen Handy abgeschnitten, auf Englisch standen Zahlen mit deutschem Tausenderpunkt in der Bilanz, und die Knöpfe unter dem längeren Endbildschirm rutschten aus dem Bild.
- **Alle Spiel-Tests** (`npm test`, 17 Testdateien): 919 Prüfungen, alle bestanden (Dauer 51 Minuten).
- `npm run test:dienst` (echter Vermittlungsdienst; nötig, weil der Online-Stand neue Teile hat: Brandfelder, Funkturm, Bilanz): 20 Prüfungen, bestanden.
- **Nicht geprüft:**
  - Echte Handys und echte Controller. Der Controller wurde nur nachgebaut.
  - Das Spielgefühl und die Balance: ob Inferno (600) und Magnet (400) richtig bepreist sind und ob der Funkturm (+3 Schrott pro Sekunde für jeden Spieler der Seite) zu stark ist.
  - Online mit echten Spielern über das Internet. Getestet wurde mit zwei Browsern auf demselben Rechner.
  - Andere Browser als Chromium, Windows und der Windows-Launcher.

## 0.24.0-beta – Admin-Schrott, Daily-Code, Einzelspieler-Einstellungen

**Wunsch von Kaliber96:**
- „kannst du im Admin-Modus eine Funktion hinzufügen, wo ich mir mit immer 100 Schrott pro draufdrücken geben kann. Und die anderen das natürlich dann halt nicht mitbekommen.“
- „Füge hinzu, dass man ab Level 25 Daily Code eingeben kann, der dem ab Level 25 Typen angezeigt. Gezeigt wird in der Lobby irgendein einfacher, den man sich merken kann, Daily 1500 oder so, womit er dann täglich 1500 oder 2500 abholen kann, je nachdem.“
- „Und in der, dass man im Einzelspieler auch die Bot-Anzahl und alles einstellen kann.“
  - Auf die Rückfrage, welche Spielart gemeint ist, kam keine Antwort. Umgesetzt für den Raketenkrieg: Dort hing die Bot-Zahl bisher fest an der Aufstellung, und Spielzeit, Start-Schrott und Basis-Leben ließen sich gar nicht einstellen. In den anderen Spielarten ist die Bot-Zahl schon wählbar.

**Admin: „+100 Schrott“**
- Im Admin-Menü unter „Kräfte“ gibt es im Raketenkrieg den Knopf „+100 Schrott“. Jeder Druck bringt 100 Schrott.
- Nur für einen selbst. Es gibt keine Meldung im Verlauf und keine Ansage, die anderen merken nichts.
- Auch als Gast in einer fremden Lobby: Der Gastgeber bucht den Schrott, aber nur mit gültiger Admin-Unterschrift (wie bei „Alle Gegner erledigen“). Ohne Admin-Code bringt ein selbst hochgezählter Zähler nichts.
- Wie überall im Raketenkrieg ist bei 9.999 Schrott Schluss.
- In den anderen Spielarten ist der Knopf ausgeblendet.

**Daily-Code ab Level 25**
- Ab Level 25 steht im Hauptmenü unter dem Profil und in der Online-Lobby der Code des Tages, zum Beispiel „TURBO1500“: ein Wort und der Betrag.
- Einlösen unter Optionen → „Code einlösen“. Antippen des Codes im Hauptmenü führt direkt dorthin.
  - Groß- und Kleinschreibung und Leerzeichen sind egal.
  - Montag bis Freitag gibt es 1.500 Coins, Samstag und Sonntag 2.500.
  - Einmal pro Kalendertag. Danach steht dort „Daily-Code eingelöst ✓“, um Mitternacht kommt der neue Code.
- 31 Wörter, die sich gut merken lassen (BLECH, TURBO, RAKETE …). Jeden Tag kommt ein anderes, erst nach 31 Tagen wiederholt sich eines.
- Klare Meldungen: Code von gestern („nicht der Daily-Code von heute“), unter Level 25 („Daily-Codes gibt es ab Level 25 – du bist Level 12“), schon eingelöst.
- Unter Level 25 sieht man den Code nicht.
- Die geheimen Belohnungs-Codes und der Admin-Code funktionieren wie bisher.

**Einzelspieler: Raketenkrieg selbst einstellen**
- Aufstellung: „1 gegen 1“, „Team gegen Team“ oder „Alle gegen alle“.
  - Team gegen Team: Mitspieler-Bots 0 bis 2 und Gegner-Bots 1 bis 3, frei kombinierbar. Zum Beispiel allein gegen 3 Bots oder mit 2 Bots gegen einen.
  - Alle gegen alle: 2 bis 5 Gegner. Ab 5 Spielern geht es auf die Karte mit 6 Basen. Unbesetzte Basen werden wie bisher im 1 gegen 1 zu ergiebigen Schrott-Plätzen.
- Spielzeit: 8, 12, 16 oder 20 Minuten oder ohne Zeitlimit.
  - Der Endspurt mit doppeltem Schrott dauert höchstens ein Drittel der Spielzeit. Bei 12 Minuten und mehr bleibt es bei den letzten 4 Minuten, bei 8 Minuten sind es die letzten 2:40. Ohne Zeitlimit gibt es keinen Endspurt.
- Start-Schrott: 300 (wie bisher), 600, 1.000 oder 2.000.
- Basis-Leben: 50 %, 100 %, 150 % oder 200 %.
- Wer vorher „3 gegen 3“ eingestellt hatte, startet mit 2 Mitspieler-Bots gegen 3. Alles andere steht beim ersten Mal auf den bisherigen Werten.
- Online bleibt alles wie bisher. In der Lobby gilt weiter die Aufstellung aus der Lobby, mit 12 Minuten, 300 Schrott und normalem Basis-Leben.
- Alles auch auf Englisch.

**Sonst**
- Englisch: Im Admin-Menü hieß der zweite Reiter noch „Konten“, jetzt „Accounts“.

**Tests**
- `tests/run.js`: 19 neue Prüfungen.
  - Daily-Code (13 Prüfungen): Unter Level 25 ist er nicht zu sehen und wird abgelehnt. Ab Level 25 steht er im Hauptmenü und in der Lobby. Der Code von gestern wird abgelehnt. Der Code von heute bringt die Coins, auch klein geschrieben und mit Leerzeichen. Danach steht dort „eingelöst“, ein zweites Mal am selben Tag geht nicht, am nächsten Tag wieder. Beträge Montag bis Freitag 1.500, Samstag und Sonntag 2.500. 31 Tage hintereinander kommen 31 verschiedene Wörter. Meldungen auf Englisch, keine Fehler.
  - Admin „+100 Schrott“ (6 Prüfungen): Der Knopf erscheint nur im Raketenkrieg. Dreimal gedrückt gibt 300 Schrott, ohne Meldung im Verlauf und ohne Ansage.
  - Einzeln gelaufen: 92 Prüfungen, bestanden.
- `tests/raketen.js`: neuer Abschnitt 10 „Einzelspiel“ mit 20 Prüfungen.
  - Übernahme der alten Wahl („3 gegen 3“) und welche Zeilen das Menü je nach Aufstellung zeigt.
  - Sechs Matches mit verschiedenen Einstellungen: allein gegen 3 Bots (8 Minuten, 2.000 Schrott, 50 % Basis-Leben), mit 2 Mitspieler-Bots gegen 1 Bot, alle gegen alle mit 2 Gegnern ohne Zeitlimit, mit 4 und mit 5 Gegnern (Karte mit 6 Basen), 1 gegen 1.
  - Endspurt bei 8 Minuten erst in den letzten 2:40; die Wahl bleibt nach dem Neuladen erhalten.
  - Die übrigen Abschnitte starten ihre Matches jetzt über die neuen Knöpfe.
  - Einzeln gelaufen: 160 Prüfungen, bestanden.
- `tests/raketen-online.js`: neuer Abschnitt 8 „Admin-Gast“ mit 7 Prüfungen.
  - Online gelten die Einzelspiel-Einstellungen des Gastgebers nicht.
  - Ohne Admin-Code bringt ein selbst hochgezählter Zähler keinen Schrott.
  - Ein Admin-Gast drückt zweimal „+100 Schrott“: Der Gastgeber bucht 200 Schrott (nach 0,3 Sekunden), der Gast sieht ihn, beim Gastgeber erscheint keine Meldung.
  - Einzeln gelaufen: 47 Prüfungen, bestanden.
- `tests/lib.js`: Testzugang zum Daily-Code.
- `tests/modi.js` (Einzelspieler-Menü) einzeln: 77 Prüfungen, bestanden.
- Bildschirmfotos (PC 1280 × 720 und Handy 844 × 390, deutsch und englisch): Hauptmenü mit Daily-Code, Raketenkrieg-Einstellungen, Lobby, Admin-Menü. Alles lesbar, nichts überlappt.
  - Auf kleinen Bildschirmen muss man im Raketenkrieg-Menü nach unten scrollen, um „Los geht’s“ zu sehen. Bei Deathmatch und Team-Deathmatch ist das schon länger so.
  - Dabei aufgefallen: der deutsche Reiter „Konten“ im englischen Admin-Menü (siehe „Sonst“).
- Englischer Reiter „Accounts“ im Admin-Menü: per Bildschirmfoto geprüft, dafür gibt es keine eigene Prüfung.
- **Alle Spiel-Tests** (`npm test`, 17 Testdateien): 885 Prüfungen, alle bestanden (Dauer 47 Minuten).
- `npm run test:dienst` (echter Vermittlungsdienst; nötig, weil der Gast für den Admin-Schrott einen neuen Zähler mitschickt): 20 Prüfungen, bestanden.
- **Nicht geprüft:**
  - Echte Handys.
  - Der Belastungstest aus 0.23 (Speicher des Gastes, wenn der Rechner voll ausgelastet ist) lief nicht noch einmal. Die Ursache wird weiter untersucht.
  - Das Spielgefühl der neuen Einstellungen, zum Beispiel ob 2.000 Start-Schrott oder 200 % Basis-Leben die Matches zu lang machen.
  - Der Wechsel des Daily-Codes um Mitternacht mit echter Uhr. Im Test wurde der nächste Tag nur nachgestellt.
  - Der Daily-Code richtet sich nach dem Datum auf dem Gerät. Spieler in verschiedenen Zeitzonen können deshalb zur selben Zeit verschiedene Codes sehen.

## 0.23.0-beta – Raketenkrieg: Waffenständer

**Wunsch von Kaliber96:**
- „Kannst du einen Raketenmodus hinzufügen, dass man immer mit der gleichen Waffe, jeder mit der gleichen Waffe startet und dass man sich da Waffen kaufen kann, die dann irgendwo leuchtend und oder in der Luft schweben und angezeigt werden, wo man dann hingehen kann und E drücken kann zum Kaufen. Verschiedene Waffen. Ja.“
- Umgesetzt im bestehenden Raketenkrieg, nicht als neue Spielart.

**Alle starten gleich**
- Im Raketenkrieg starten alle mit dem Blaster ohne Aufsätze, auch wer im Arsenal eine andere Waffe ausgewählt hat. Das gilt auch für Bots und online für jeden Gast. Weste und Helm bleiben.
- In Deathmatch, Team-Deathmatch und im Training gilt die Arsenal-Waffe wie bisher.
- Eine gekaufte Waffe hält bis zum nächsten Tod. Danach geht es mit dem Blaster weiter, mit dem Hinweis „Wieder mit dem Blaster – neue Waffen gibt es an den Waffenständern“.

**Waffenständer**
- Auf dem Raketenfeld stehen 16 leuchtende Waffenständer, auf der Karte mit 6 Basen 18.
  - Über einem flachen Sockel mit Leuchtring schwebt die Waffe auf Augenhöhe und dreht sich langsam. Sie leuchtet leicht in der Farbe des Ständers.
  - Darüber steigt eine Lichtsäule auf. Man sieht sie auch über Mauern hinweg und findet die Ständer so von Weitem.
  - Ein Schild zeigt Name und Preis. In der Ferne wird es größer, damit man es lesen kann. Ganz nah verschwindet es, dann steht alles im Kauf-Hinweis.
- 6 Waffen, bezahlt wird mit Schrott (wie Verteidigung und Raketen):

| Waffe | Preis | Farbe | Ständer |
|---|---|---|---|
| Pump-Schrotflinte | 150 | grün | 4, je einer gut 5 m vor jeder Eck-Basis |
| MP5 | 200 | grün | 2, links und rechts am Rand |
| AK-47 | 300 | blau | 4, auf halbem Weg zur Mitte |
| M4A1 | 300 | blau | 2, Mitte oben und unten |
| Scharfschützengewehr | 400 | lila | 2, in der Mitte |
| LMG | 450 | orange | 2, in der Mitte |

- Kaufen: hingehen und E drücken. Am Handy gibt es dafür den KAUFEN-Knopf, am Controller X (PlayStation: □).
  - Man trägt immer eine Waffe: Die gekaufte ersetzt die bisherige, mit vollem Magazin.
  - Nach dem Kauf blitzt der Ständer auf, es gibt einen Kauf-Ton und die Meldung „AK-47 gekauft!“.
- Am Ständer steht unten in der Mitte, was es dort gibt:
  - grün: „AK-47 kaufen · 300 Schrott [E]“
  - rot, wenn der Schrott nicht reicht: „AK-47 · 300 Schrott – noch 170 fehlen“
  - gelb, wenn man die Waffe schon hat: „Hast du schon: AK-47“
- Am Handy erscheint der KAUFEN-Knopf nur, wenn das Geld reicht. So bleibt der Nachladen-Knopf daneben frei.
- Am Controller kauft X nur, wenn Kaufen geht. Sonst lädt X wie gewohnt nach.
- Auf der Minikarte sind die Ständer farbige Rauten.
- Fair verteilt: Jede Eck-Basis hat gleich weit zu jeder Waffenart. Jede Basis hat eine Pump-Schrotflinte in der Nähe.
  - Auf der Karte mit 6 Basen liegen die beiden mittleren Basen näher an der Mitte. Sie haben es deshalb näher zu M4A1, Scharfschützengewehr und LMG und weiter zur MP5.
- Bots kaufen auch.
  - Haben sie genug Schrott übrig, gehen sie zu einem Ständer in der Nähe und holen sich eine bessere Waffe. Die Rücklage hängt von der Schwierigkeit ab: leicht 300, normal 200, schwer 120 Schrott.
  - Angreifer laufen dafür bis 15 m weit, Verteidiger bis 8 m.
  - In den ersten 20 Sekunden kaufen sie keine Waffen. Während ein Bot zu einem Ständer läuft, hebt er das Geld dafür auf.
- Online: Der Gastgeber rechnet den Kauf (Waffe und Schrott), der Gast sieht seine neue Waffe, den Blitz und die Meldung. Hat der Gast zu wenig Schrott oder die Waffe schon, sagt sein Gerät es sofort. Stirbt der Gast, kommt er mit dem Blaster zurück und bekommt denselben Hinweis wie im Einzelspiel.
- Zu Matchbeginn erscheint der Tipp „An den leuchtenden Waffenständern kaufst du mit E bessere Waffen“ (am Handy: „mit KAUFEN“).
- Im Menü steht beim Raketenkrieg: „Alle starten mit dem Blaster – bessere Waffen kaufst du an den leuchtenden Waffenständern (hingehen, E drücken).“
- Im Arsenal steht jetzt: „In Klassik und im Raketenkrieg starten alle mit dem Blaster.“
- In der Tastenliste heißt E jetzt „Benutzen (Zombies, Waffenständer im Raketenkrieg)“.
- Alles auch auf Englisch.

**Fehler behoben**
- Auf langsamen Geräten konnte das Spiel beim Öffnen des Basis-Menüs (Taste B) von selbst in die Pause gehen.
  - Grund: Für das Menü gibt das Spiel die Maus frei. Meldet der Browser das erst nach über 0,4 Sekunden (zum Beispiel, weil gerade ein Bild lange zum Zeichnen braucht), hielt das Spiel das für ein Esc.
  - Jetzt merkt sich das Spiel, dass es die Maus selbst freigegeben hat. Esc und der Wechsel in ein anderes Fenster öffnen die Pause wie bisher.
  - Aufgefallen ist das bei einer Wiederholung des Raketen-Tests: Das Spiel ging dort einmal von selbst in die Pause, danach scheiterten mehrere Prüfungen.

**Tests**
- `tests/raketen.js`: neuer Abschnitt „Neu in 0.23: Waffenständer“ mit 17 Prüfungen, dazu 5 neue Prüfungen in den Abschnitten „Verlassen und andere Spielarten“, „Englisch“ und „Handy“. Einzeln gelaufen: 140 Prüfungen, bestanden.
- `tests/raketen-online.js`: 5 neue Prüfungen (Start mit dem Blaster, Kauf mit E, zu wenig Schrott, nach dem Tod wieder Blaster mit Hinweis). Einzeln gelaufen: 40 Prüfungen, bestanden.
- `tests/controller.js`: neuer Abschnitt „Raketenkrieg: X kauft am Waffenständer, sonst lädt X nach“ mit 5 Prüfungen. Einzeln gelaufen: 50 Prüfungen, bestanden.
- `tests/lib.js`: Testzugang zu den Waffenständern.
- `tests/maus.js`: neuer Abschnitt „Langsames Gerät“ mit 4 Prüfungen. Im Raketenkrieg wird B gedrückt, und die Seite stockt gleich danach 0,7 Sekunden. Geprüft wird: Maus frei, Basis-Menü offen, keine Pause; Esc schließt das Menü; danach öffnet Esc wie gewohnt die Pause.
  - Mit der Fassung vor der Korrektur schlägt der Test an (das Spiel geht in die Pause).
  - `npm run test:maus` mit der Korrektur: 23 Prüfungen, bestanden.
- `tests/raketen.js`, Versorgungsabwurf: Die Prüfung „für beide Basen etwa gleich weit“ war zu knapp eingestellt. Sie scheiterte im Gesamtlauf einmal (6,7 m Unterschied bei erlaubten 6,5 m). Bei der Fassung 0.22.1 kommt das genauso vor.
  - Gemessen über 40 Durchgänge mit je 200 Abwürfen: Im Schnitt liegen die Landeplätze knapp 1,9 m näher an einer der Basen, der ungünstigste Platz je Durchgang 4,9 bis 6,7 m. Mit der alten Grenze scheiterte etwa jeder 20. Durchgang.
  - Jetzt geprüft: im Schnitt höchstens 2,5 m Unterschied und kein einzelner Platz über 8 m.
- `tests/sechs.js`: Jedes der sechs Spielfenster darf jetzt bis zu 2 Minuten laden (vorher 30 Sekunden). Laufen schon mehrere Fenster, braucht ein neues auf diesem Rechner manchmal länger. Neu dafür in `tests/lib.js`: die Einstellung `ladeMs`.
- `tests/lib.js`: Nach der Tutorial-Frage wartet der Test auf den Tagesbonus, bevor es losgeht. Auf einem stark belasteten Rechner ging der Bonus sonst erst mitten im Test auf und blockierte die Pause.
- `tests/online.js`, Wurfgranate des Gastes: Die drei Prüfungen dazu waren für einen voll ausgelasteten Rechner zu ungeduldig. In beiden Gesamtläufen scheiterten welche davon, einzeln liefen sie durch.
  - Gemessen: Das Spielfenster des Gastes stockt dann bis zu 2,5 Sekunden am Stück. Eine Granate fliegt aber nur 1,7 Sekunden, und nach einem Tod war der Gast im Test schon nach 4 Sekunden wieder im Spiel.
  - Bei der Messung drückte der Test G „im Tod“, als der Gast schon wieder lebte. Dann ist der Wurf richtig – das Spiel hat sich korrekt verhalten.
  - Jetzt merkt sich ein Wächter jede geworfene Granate, auch wenn sie zwischen zwei Abfragen schon explodiert ist. Die Wartezeiten sind länger, und im Test dauert der Tod 12 Sekunden. Zusätzlich wird geprüft, dass der Gast beim Drücken wirklich noch tot war.
- **Alle Spiel-Tests** (`npm test`, 17 Testdateien) liefen zweimal:
  - Erster Lauf: 786 Prüfungen bestanden, 4 gescheitert. Dazu brach `tests/sechs.js` ab, weil ein Spielfenster nicht in 30 Sekunden lud (siehe oben).
    - Gescheitert: Versorgungsabwurf (siehe oben), zweimal Wurfgranate des Gastes (siehe oben) und „Musik läuft im Menü gleichmäßig“. Dabei stockte das Menü einmal 0,8 Sekunden. Diese Prüfung lief danach 8-mal hintereinander durch, mit 0.22.1 ebenfalls 8-mal.
    - Bei der Wiederholung der gescheiterten Testdateien fiel der Pausen-Fehler auf (siehe „Fehler behoben“).
  - Zweiter Lauf mit allen Korrekturen: 837 Prüfungen bestanden, 2 gescheitert. Beide betreffen die Wurfgranate des Gastes (siehe oben).
  - Danach `tests/online.js` mit den neuen Granaten-Prüfungen einzeln: 63 Prüfungen, alle bestanden.
- Zusätzlicher Belastungstest: `tests/online.js` mit zwei Rechenschleifen nebenher, die den Rechner voll auslasten.
  - Dabei wächst beim Gast ab Matchbeginn der Speicher stark an. Nach etwa zwei Minuten ist er voll (über 7 GB), dann stürzt sein Spielfenster ab. Das passierte bei allen drei Versuchen.
  - Mit 0.22.1 passiert unter derselben Last genau dasselbe. Es ist also kein neuer Fehler dieser Version.
  - Ohne Zusatzlast lief der Test durch. Ob es am Spiel liegt oder am Test-Browser ohne Grafikkarte, ist noch nicht geklärt und wird als Nächstes untersucht.
- `npm run test:dienst` lief nicht: Lobby und Freunde sind in dieser Version unverändert.
- **Nicht geprüft:**
  - Echte Handys und echte Controller.
  - Das Spielgefühl in echten Matches, zum Beispiel ob die Preise passen und wie stark die gekauften Waffen gegen Raketen-Verteidigung und Basen sind.
  - Wie die Ständer auf langsamen Geräten laufen. Im Test-Browser ohne Grafikkarte gab es keine Fehler.

## 0.22.1-beta – Raketenkrieg: fette Explosionen

**Wunsch von Kaliber96:**
- „Kannst du die Einschlagsounds von den Raketen verbessern, dass das auch anhört wie eine richtig fette Explosion und nicht wie, als wenn einer eine Backpfeife kriegt?“

**Neuer Explosions-Ton**
- Raketen-Einschläge klingen jetzt nach einer großen Explosion: ein harter Knall, ein tiefes Grollen, ein Feuerball, der ausrollt, herabregnende Trümmer und Splitter und ein Echo aus der Umgebung.
  - Vorher war nach gut einer halben Sekunde fast alles vorbei. Jetzt hallt ein normaler Einschlag etwa 2 Sekunden nach, ein Titan fast 4 Sekunden.
- Jede Rakete hat ihre passende Explosion:
  - Schwarm und Robo-Kapsel: klein. Schlagen viele kurz hintereinander ein, wird jede weitere etwas leiser, damit es kein Brei wird.
  - Spatz und Tarnkappe: mittel.
  - Hammer: groß.
  - Titan: riesig, mit langem Nachgrollen.
- Abschuss in der Luft (die Raketenabwehr trifft): eigener, kürzerer Knall mit wegfliegenden Splittern, bei Hammer und Titan größer.
- Zerstörtes Bauwerk: mittlere Explosion.
- Zerstörte Basis: eigene, besonders lange Kern-Explosion. In der Siegesszene folgen Nachexplosionen und ein Schlussknall.
- Entfernung: Ferne Explosionen klingen dumpfer und etwas tiefer, wie in echt. Man hört sie über die ganze Karte etwas besser als bisher.
- Bei Raketen-Einschlägen spielte bisher zusätzlich der kleine Granaten-Knall mit. Der fällt weg, auch bei Gästen im Online-Spiel. Granaten klingen wie bisher.

**So funktioniert es**
- Die Explosionen werden nicht mehr jedes Mal aus einfachen Tönen zusammengesetzt. Es sind fertig berechnete Klänge: 6 Arten, die häufigen in 2 Varianten, zusammen 9.
- Das Spiel berechnet sie beim Start eines Raketenkriegs im Hintergrund, in kleinen Häppchen mit Pausen dazwischen (auf einem schnellen PC jeweils nur wenige Millisekunden), damit nichts ruckelt. Sie brauchen etwa 6 MB Speicher.
  - Zuerst kommen die Explosionen, die früh im Match vorkommen (Spatz, Schwarm, Abschuss, Hammer), Titan und zerstörte Basis zuletzt.
  - Ist eine Variante beim Einschlag noch nicht fertig, spielt eine fertige derselben Art. Nur wenn es noch gar keine gibt, rechnet das Spiel sie sofort aus. Das kann auf langsamen Geräten einmal kurz stocken.
- Lautstärke: Am lautesten Punkt sind die neuen Explosionen etwa so laut wie die alten (der Ton des Spiels hat eine Begrenzung, damit nichts übersteuert). Sie dauern aber länger und haben mehr Wumms.
- Auf Handy- und Laptop-Lautsprechern sind sie meist lauter als vorher, weil mehr Klang in dem Bereich liegt, den kleine Lautsprecher spielen können.

**Messungen** (ohne Lautsprecher gerechnet, über die ganze Ton-Kette des Spiels; Lautheit in LUFS, je höher, desto lauter; „Handy“ = ohne die tiefen Töne, die kleine Lautsprecher nicht spielen)

| Fall | vorher | jetzt | Handy vorher | Handy jetzt |
|---|---|---|---|---|
| Einschlag nah | −14,1 | −15,1 | −21,5 | −20,7 |
| Einschlag mittlere Entfernung | −20,6 | −19,3 | −27,8 | −24,5 |
| Einschlag weit weg | −26,1 | −22,4 | −33,5 | −28,4 |
| Hammer | −14,6 | −14,6 | −22,0 | −19,7 |
| Titan | −13,1 | −13,4 | −20,6 | −19,3 |
| Schwarm (6 Einschläge) | −10,9 | −14,1 | −17,9 | −18,9 |
| Abschuss in der Luft | −27,6 | −23,3 | −34,3 | −25,8 |
| Bauwerk zerstört | −21,7 | −15,8 | −28,6 | −21,8 |
| Basis zerstört (Siegesszene) | −14,5 | −13,9 | −21,7 | −19,2 |

- Vorher-Nachher-Hörproben gingen an Kaliber96.

**Tests**
- `tests/raketen.js`: neuer Abschnitt „Neu in 0.22.1: Explosions-Ton“ mit 10 Prüfungen, dazu 1 neue Prüfung bei „Sieg und Niederlage“. Insgesamt 118 Prüfungen, bestanden.
  - Beim Start eines Raketenkriegs werden die 9 Klänge im Hintergrund berechnet, nicht alle auf einmal, die früh gebrauchten zuerst. Fehlt eine Variante noch, spielt eine fertige derselben Art.
  - Alle 9 Klänge: gültige Werte, nichts übersteuert (Spitze höchstens etwa 0,95, erlaubt ist 1), kräftiger Anfang. Je größer die Explosion, desto länger der Klang: Abschuss in der Luft 2,2 s, klein 2,4 s, mittel 3,2 s, groß 4,2 s, Titan 6 s, Kern 7,5 s (jeweils mit dem leisen Ausklingen).
  - Sie klingen ab: 1 Sekunde nach dem Knall sind sie deutlich leiser als am Anfang, am Ende fast still.
  - Gut ein Fünftel bis knapp ein Drittel der Klang-Energie liegt zwischen 150 und 1.500 Hz (den Bereich spielen auch kleine Lautsprecher), es ist also nicht nur tiefes Grollen.
  - Dieselbe Explosion aus 3.500 statt aus 200 Einheiten Entfernung hat nur noch etwa ein Fünftel der Höhen, klingt also dumpfer.
  - Je Rakete die passende Explosion: Schwarm 6× klein, Spatz und Tarnkappe mittel, Hammer groß, Titan riesig, Robo-Kapsel klein. Abschuss in der Luft und zerstörtes Bauwerk haben eigene. Bei Raketen kein Granaten-Knall mehr dazu, normale Granaten knallen wie bisher.
  - Basis zerstört: Kern-Explosion, danach zwei kleine, eine mittlere Folgeexplosion und der Schlussknall.
  - Im Test dauerte die Vorberechnung aller 9 Klänge 44 bis 56 Sekunden, weil der Test-Browser ohne Grafikkarte nur sehr wenige Bilder pro Sekunde schafft. Die reine Rechenzeit liegt hier bei etwa einer halben Sekunde, der längste einzelne Rechenschritt bei etwa 5 Millisekunden.
- `tests/raketen-online.js`: neue Prüfung: Der Gast hört beim Einschlag einer Rakete die neue Explosion, ohne Granaten-Knall. Insgesamt 35 Prüfungen, bestanden.
- **Alle Spiel-Tests** (`npm test`, 17 Testdateien, gut 45 Minuten): 15 Testdateien bestanden. Zwei liefen im Gesamtlauf nicht sauber durch, beide wegen der Auslastung des Testrechners, nicht wegen des neuen Tons:
  - `tests/sechs.js` brach gleich am Anfang ab: Eines der sechs Spielfenster brauchte länger als 30 Sekunden zum Laden.
  - `tests/granate.js`: Bei „Eigene Granate trifft einen selbst schwächer“ schaute der Test zu früh nach. Er wartete nur 4 Sekunden auf den Knall, unter Last läuft die Spielzeit aber langsamer als die echte Zeit. Der Test wartet jetzt bis zu 8 Sekunden und zeigt an, ob der Knall schon war.
  - Beide einzeln wiederholt: bestanden (49 und 34 Prüfungen). Zusammen mit dem Gesamtlauf sind das 805 bestandene Prüfungen.
  - `npm run test:maus` und `npm run test:dienst` liefen nicht: Maus, Zielen, Pause, Lobby und Freunde sind in dieser Version unverändert.
- **Nicht geprüft:**
  - Wie die Explosionen klingen, ist nur gemessen, nicht angehört. Die Hörproben zum Vergleich hat Kaliber96 bekommen.
  - Echte Handys: wie es aus deren Lautsprechern klingt und wie lange die Vorberechnung dort dauert.
  - Das Spielgefühl in echten Matches, zum Beispiel ob viele Explosionen auf einmal zu laut werden.

## 0.22.0-beta – Raketenkrieg: Ausbaustufen, Tarnkappe, Kampfroboter und Versorgungsabwurf

**Wunsch von Kaliber96:**
- „Noch ein fettes Update für Raketenmdus wär cool“

Die übrigen Wünsche aus der großen Wunschliste (Bosskampf bei den Zombies, neue Waffenarten, Capture the Flag, Killcam, Clans, Wochenturniere) kommen danach, in 0.23 bis 0.25.

**Bauwerke ausbauen (Stufe 2 und 3)**
- Geschützturm, Raketenabwehr, Schildgenerator und Schrottpresse lassen sich zweimal ausbauen.
- Eine Stufe gilt für alle Bauwerke dieser Art auf der eigenen Seite, auch für später gebaute. Wird ein Bauwerk zerstört, bleibt die Stufe erhalten.
- So geht es: Hat man von einer Art schon so viele, wie erlaubt sind (oder ist kein Bauplatz mehr frei), wird die Karte im Basis-Menü zur Ausbau-Karte. Sie zeigt den Preis und was die nächste Stufe bringt, ein kleines „▲2“ oder „▲3“ zeigt die jetzige Stufe. Ganz ausgebaut steht dort „Höchste Stufe“.
  - Ausbauen geht nur, wenn mindestens ein Bauwerk dieser Art steht.
- Preise und Wirkung (Stufe 1 → 2 → 3):
  - Geschützturm (Ausbau 400 und 700 Schrott): schießt schneller (alle 0,5 → 0,38 → 0,3 Sekunden), Leben 300 → 400 → 500. Stufe 3 hat ein Doppelrohr und schießt gut ein Viertel weiter.
  - Raketenabwehr (450 und 750): lädt schneller nach (2,2 → 1,8 → 1,5 Sekunden), trifft öfter (50 → 58 → 66 %), Leben 380 → 480 → 580. Stufe 3 hat ein Radar und entdeckt Tarnkappen früher.
  - Schildgenerator (400 und 700): Schild 600 → 900 → 1.200, lädt schneller (30 → 40 → 52 pro Sekunde), Leben 350 → 450 → 550.
  - Schrottpresse (350 und 550): +3 → +5 → +7 Schrott pro Sekunde, Leben 320 → 420 → 520.
- Die Stufe sieht man am 3D-Modell:
  - Geschützturm: längere Rohre und goldene Seitenplatten, auf Stufe 3 ein zweites Rohrpaar und ein rotes Licht.
  - Raketenabwehr: zwei Trommeln mit Goldrand, auf Stufe 3 eine große Radarschüssel mit rotem Blinklicht.
  - Schildgenerator: ein Ring mehr, auf Stufe 3 drei leuchtende Säulen.
  - Schrottpresse: Goldband und zweiter Schornstein, auf Stufe 3 leuchtende Platten.
  - Am Fuß zeigt je Stufe ein goldener Ring mehr die Stufe.

**Neue Rakete: Tarnkappe** (500 Schrott)
- 600 Schaden (zum Vergleich: Hammer 800), 7 Sekunden Flugzeit, fliegt flacher als die anderen.
- Die angegriffene Basis bekommt beim Start keinen Alarm. Sie sieht die Rakete erst im letzten Fünftel der Flugbahn, gut 1 Sekunde vor dem Einschlag. Vorher ist sie dort nicht zu sehen: nicht in 3D, nicht auf der Minikarte, keine Zielmarke. Dann kommt der Alarm „TARNKAPPE ENTDECKT!“.
- Die Raketenabwehr schießt erst, wenn sie die Tarnkappe entdeckt hat. Mit Radar (Raketenabwehr auf Stufe 3) entdeckt sie sie schon nach 62 % der Strecke, gut 2 Sekunden vor dem Einschlag.
- Die Abwehr braucht 2 Treffer, um sie abzuschießen.

**Neue Rakete: Robo-Kapsel** (550 Schrott)
- Landet in der gegnerischen Basis auf freiem Gelände (am liebsten vorne, Richtung Kartenmitte) und bleibt im Boden stecken.
- Die Basis bekommt beim Start den Alarm „ROBO-KAPSEL IM ANFLUG!“ und bei der Landung „KAMPFROBOTER IN DEINER BASIS!“.
- Heraus springen 3 Kampfroboter. Sie schießen zuerst auf Spieler der Basis in der Nähe, sonst auf das nächste Bauwerk, zuletzt auf den Kern.
- Ein Kampfroboter hat 150 Leben und schießt etwa alle 0,7 Sekunden: 6 Schaden an Spielern, 7,2 an Bauwerken und am Kern. Nach 30 Sekunden ist sein Akku leer, dann bricht er zusammen und hinterlässt ein Wrack.
- Abwehr: Geschütztürme machen an Kampfrobotern doppelten Schaden. Waffen, Granaten und Explosionen helfen auch. Wer einen Kampfroboter zerstört, bekommt 30 Schrott.
- Die Kapsel selbst macht beim Einschlag nur 100 Schaden. Die Abwehr braucht 3 Treffer, um sie im Flug abzuschießen. Auf der ganzen Karte sind höchstens 18 Kampfroboter gleichzeitig unterwegs.
- In 3D: kleine Roboter mit schwingenden Beinen, Rückstoß und Mündungsfeuer. Beschädigte qualmen.

**Versorgungsabwurf**
- Etwa 1½ bis 2 Minuten nach dem Start schwebt eine Kiste am Fallschirm ins Mittelfeld der Karte. Der Landeplatz ist für alle Basen ungefähr gleich weit weg und wechselt jedes Mal.
- Sie sinkt 8 Sekunden lang. Wer sie danach als Erstes berührt, bekommt 400 Schrott (im Endspurt 600).
- Holt sie niemand, verschwindet sie nach 40 Sekunden.
- Der nächste Abwurf kommt 80 bis 110 Sekunden, nachdem die Kiste weg ist.
- Anzeige: Ansage „VERSORGUNGSABWURF!“, ein Lichtstrahl über der Kiste, „+400 Schrott“ darüber, ein blinkendes Zeichen auf der Minikarte und eine Zeile mit „landet in … s“, danach „verschwindet in … s“.
- Wer sie schnappt, bekommt die Meldung „Versorgungsabwurf geschnappt!“. Alle anderen sehen, wer es war.
- In 3D: Kiste mit Warnstreifen und Blinklicht am gestreiften Fallschirm. Nach der Landung fällt der Fallschirm zusammen, und ein Rauchsignal steigt auf.

**Basis-Menü**
- Jetzt 12 Karten (5 Bauteile, 7 Raketen). Die zwei neuen Raketen liegen auf den Tasten rechts neben der 0 (deutsche Tastatur: ß und ´, englische: - und =). Am Handy antippen.

**Bots**
- Sie bauen aus, wenn genug Schrott übrig ist: zuerst die Schrottpresse, dann Raketenabwehr und Türme, zuletzt den Schild. Auf „leicht“ selten, auf „schwer“ öfter.
- Sie schicken Tarnkappen vor allem gegen Basen mit Raketenabwehr und Robo-Kapseln vor allem gegen Basen mit wenigen Geschütztürmen.
- Sie laufen zum Versorgungsabwurf, wenn er nicht zu weit weg landet.

**Online und Englisch**
- Der Gastgeber rechnet alles. Gäste sehen Ausbaustufen, Tarnkappen (auch beim Gast unsichtbar, bis sie entdeckt sind), Kampfroboter und den Versorgungsabwurf genauso. Gäste können ausbauen und den Abwurf einsammeln.
- Alle neuen Texte gibt es auch auf Englisch (zum Beispiel „Stealth“, „Robo Pod“, „SUPPLY DROP!“).

**Tests**
- `tests/raketen.js`: neuer Abschnitt „Neu in 0.22“ mit 25 Prüfungen, dazu das Menü mit 12 Karten und die neuen Texte auf Englisch. Insgesamt 107 Prüfungen, bestanden.
  - Ausbau: Geschützturm bauen und auf Stufe 2 und 3 ausbauen kostet genau 250 + 400 + 700 = 1.350 Schrott. Dazu mehr Leben auch für später gebaute Türme, höchstens Stufe 3, ohne Schildgenerator kein Schild-Ausbau. Stufe 3 trifft noch in 740 Einheiten Entfernung, Stufe 1 nicht. Die Stufe steht am 3D-Modell und im Stand für die Gäste.
  - Tarnkappe: kein Alarm beim Start. Die Abwehr sieht sie erst nach 80 % der Strecke (mit Radar nach 62 %) und schießt erst dann. Erst dann kommt „Tarnkappe entdeckt!“.
  - Robo-Kapsel: landet in der Basis, 3 Kampfroboter steigen aus, Alarm, sie beschädigen Bauwerke, ein Geschützturm schießt sie ab, nach 30 Sekunden sind sie weg.
  - Versorgungsabwurf: 200 ausgewürfelte Landeplätze waren alle frei nach oben (kein Dach), begehbar und im Mittelfeld. Für beide Basen etwa gleich weit weg (höchstens 600 Einheiten Unterschied bei gut 3.100 Abstand), 29 verschiedene Orte. Ansage, 8 Sekunden am Fallschirm, +400 Schrott, Meldung, nächster Abwurf 80 bis 110 Sekunden später, ohne Abholer nach 48 Sekunden weg, im Endspurt 600, Bots holen ihn.
- `tests/raketen-online.js`: neuer Abschnitt „Neu in 0.22 beim Gast“ mit 10 Prüfungen. Insgesamt 34 Prüfungen, bestanden.
  - Der Gast baut per Taste aus, der Gastgeber rechnet, der Gast sieht die Stufe auch am 3D-Modell.
  - Tarnkappe auf die Basis des Gastes: kein Alarm, nicht zu sehen, später „Tarnkappe entdeckt!“.
  - Robo-Kapsel: Alarm und 3 Kampfroboter beim Gast. Sie laufen und stehen dort, wo der Gastgeber sie hat. Ist der Akku leer, sind sie auch beim Gast weg.
  - Versorgungsabwurf: Ansage und Kiste beim Gast. Der Gast schnappt ihn, der Gastgeber bucht +400 Schrott, beim Gast erscheint die Meldung.
  - Im ersten Lauf schlugen 3 der neuen Prüfungen fehl. Die Ursache lag im Test, nicht im Spiel: Er hatte den Gast nur auf dessen eigenem Gerät zur Kiste versetzt (online bestimmt aber der Gastgeber, wo jeder steht). Und die Kampfroboter landeten in Schussweite eines Turms und blieben deshalb, wie gewollt, stehen. Test angepasst, danach bestanden.
- **Probe-Matches nur mit Bots** (Schwierigkeit „normal“, je 4 Matches in 1 gegen 1, 2 gegen 2 und Alle gegen alle, zum Vergleich dieselben 12 Matches mit 0.21):
  - In 7 von 12 Matches fiel mindestens eine Basis, mit 0.21 ebenfalls in 7 von 12. 1 gegen 1 wurde öfter entschieden (3 statt 1 von 4), 2 gegen 2 und Alle gegen alle etwas seltener (je 2 statt 3 von 4).
  - Die Bots bauten aus (am Ende oft alles auf Stufe 3) und schickten Tarnkappen und Robo-Kapseln. Pro Match gab es 4 bis 6 Versorgungsabwürfe.
  - Keine JavaScript-Fehler. Das sind wenige Matches, also nur ein grober Anhaltspunkt.
- **Bilder angesehen:** Basis-Menü am PC, am Handy und auf Englisch, Ausbau-Karte, alle vier Bauwerke auf Stufe 1, 2 und 3, Tarnkappe beim Start, Robo-Kapsel (Anflug, Landung, Aussteigen, Angriff), Versorgungsabwurf (sinkt, gelandet, auf Englisch). Dabei nachgebessert:
  - Die Zeile mit dem Countdown des Abwurfs lag über der großen Ansage, jetzt steht sie darunter.
  - Der Lichtstrahl war zu weiß und zu breit, jetzt ist er schmaler und hellblau.
  - Der gelandete Fallschirm steckte schräg im Boden, jetzt liegt er flach.
  - Die Kiste landete manchmal nah am Kartenrand, jetzt nur noch im Mittelfeld und für alle Basen etwa gleich weit weg.
- **Alle Spiel-Tests** (`npm test`, 17 Testdateien): im Gesamtlauf alle bestanden, 795 Prüfungen, gut 41 Minuten.
  - `npm run test:maus` und `npm run test:dienst` liefen nicht: Maus, Zielen, Pause, Lobby und Freunde sind in dieser Version unverändert.
- **Nicht geprüft:**
  - Ob Preise und Stärke (Ausbau, Tarnkappe, Kampfroboter, Wert des Abwurfs) im echten Spiel gut ausbalanciert sind. Das zeigt sich erst beim Spielen mit Menschen.
  - Die neuen Geräusche (Ausbau, Landung der Kapsel, Schüsse und Ende der Kampfroboter, Landung der Kiste) sind nur gebaut, nicht angehört.
  - Echte Handys. Die zwei neuen Karten im Basis-Menü mit dem Controller sind nicht eigens geprüft.

## 0.21.0-beta – Controller, Wurfgranate, schwächere Geisterkugeln und Zielsuchkopf

**Wunsch von Kaliber96** (aus der großen Wunschliste; der Rest folgt in 0.22 bis 0.24):
- „Wurfgranate als eigener Slot. Bisher gibt es Granaten anscheinend nur über den Perk „Granatwerfer“.“
- „Nerve bitte auch durch die Wunder schießen strärker und bisschen aimbot nerven.“
- „Controller-Support über die Gamepad-API. Im Code gibt es keinen. Für ein Spiel mit iPhone-Querformat und Desktop wäre das ein großer Gewinn“

**Wurfgranate mit eigener Taste**
- Jeder Roboter hat jetzt Wurfgranaten, auch ohne den Perk „Granatwerfer“ (den gibt es weiter).
- Anzahl: 2 in Deathmatch, Team-Deathmatch, Raketenkrieg und Zombies, 1 in Klassik und Blitz. Gun Game und Training haben keine.
  - Nach dem Wiedereinstieg sind es wieder so viele, in Klassik jede Runde, bei Zombies jede Welle.
- Werfen: am PC mit der Taste G (lässt sich in den Einstellungen unter „Tastenbelegung (PC)“ ändern), am Handy mit einem eigenen Knopf, mit dem Controller mit LB.
  - Der Knopf am Handy ist orange, liegt unten rechts und zeigt die Anzahl. Unter „GUI anpassen“ lässt er sich verschieben.
- Die Weite hängt vom Blick ab: nach oben geschaut fliegt sie weiter (bis 8 m), nach unten kürzer (ab 1,8 m). Sie fliegt im Bogen und springt am Boden kurz auf. Wer nach oben schaut, wirft sie im hohen Bogen auch über Mauern.
- Sie zündet 1,7 Sekunden nach dem Wurf. In der Mitte macht sie 70 Schaden, am Rand (1,4 m) die Hälfte.
  - Die eigene Granate trifft einen selbst schwächer (35 %). Teamkameraden trifft sie nicht, wie alle Explosionen.
- Zwischen zwei Würfen liegen 0,8 Sekunden.
- Wer G im Countdown, in der Pause oder nach dem eigenen Abschuss (bis zum Wiedereinstieg) drückt, wirft nichts – die Granate fliegt auch danach nicht von selbst los.
- Anzeige: Kleine Granaten über der Munitionsanzeige zeigen, wie viele man noch hat. Liegt eine scharfe Granate in der Nähe (auch die eigene), zeigt ein rotes Warnzeichen am Fadenkreuz, aus welcher Richtung sie kommt.
- Im Raketenkrieg beschädigt sie wie jede Explosion auch Gebäude und Kern der Gegner, aber nur wenig.
- Bots werfen auch: auf „normal“ etwa alle 10 bis 18 Sekunden, auf „schwer“ alle 7 bis 12 Sekunden, und nur wenn man frei in mittlerer Entfernung steht. Auf „leicht“ werfen sie nie.
- Online werfen Gäste genauso. Der Gastgeber rechnet die Granate (wie Schüsse).

**Geisterkugeln schwächer**
- Bisher flogen sie ohne Verlust durch Wände. Jetzt halbiert jede Wand den Schaden. Mit dem Perk (−30 %) bleiben hinter einer Wand 35 % des normalen Schadens, hinter zwei Wänden 17,5 %.
- Der Text der Perk-Karte nennt das jetzt.

**Zielsuchkopf schwächer**
- Die Kugel biegt später ab (nach 0,16 statt 0,12 Sekunden).
- Sie sucht nur noch Gegner in einem engeren Bereich vor sich (±26° statt ±34°) und weniger weit: 3,2 m statt 3,8 m mit einer Stufe, 3,7 m statt 4,4 m mit zwei Stufen.
- Sie lenkt etwa ein Viertel langsamer.
- Die Admin-Fassungen von Geisterkugeln und Zielsuchkopf bleiben, wie sie sind.

**Controller**
- Xbox-, PlayStation- und andere Controller mit Standard-Belegung, per USB oder Bluetooth: am PC, Mac, iPhone, iPad und Android-Handy, im Browser und in der App.
- Controller ohne Standard-Belegung (manche Billig-Controller) steuern nichts. Bei manchen meldet der Stick schon in Ruhe einen Ausschlag, dann würde sich der Blick dauernd drehen. Das Spiel sagt dann „Controller nicht unterstützt“.
- Belegung im Spiel:
  - Linker Stick: laufen. Ganz nach vorn gedrückt sprintet man, L3 schaltet den Sprint an und aus.
  - Rechter Stick: umsehen.
  - RT: schießen. LT: zielen.
  - A: springen. B: ducken (im Sprint: rutschen).
  - X: nachladen. Bei Zombies benutzt X auch Wunderkiste, Automaten, Wandwaffen und Türen.
  - Y: Waffe wechseln (Zombies). LB: Granate. RB: Fähigkeit.
  - Start: Pause. View halten: Punktestand.
  - Raketenkrieg: Steuerkreuz ↓ öffnet das Basis-Menü, → wechselt das Raketenziel.
- Menüs und Fenster:
  - Steuerkreuz oder linker Stick wählt (gelber Rahmen mit dunklem Rand, auch auf gelben Knöpfen gut zu sehen), A drückt, B geht zurück.
  - LB und RB wechseln Reiter, der rechte Stick blättert.
  - Den Startbildschirm schließt A oder Start.
- Solange man den Controller benutzt, verschwinden am Handy die Touch-Knöpfe und am PC der Mauszeiger. Bildschirm berühren, Maus bewegen oder eine Taste drücken schaltet zurück.
- Wird der Controller mitten im Spiel getrennt, geht die Pause auf.
- Hinweise im Bild zeigen dann die Controller-Tasten, zum Beispiel „[X]“ an der Wunderkiste (bei PlayStation „[□]“).
- Neue Einstellungen:
  - „Controller: Umsehen“ (50 bis 200 %).
  - „Controller: Zielhilfe“ (An oder Aus, am Anfang An). Ist ein Gegner genau im Visier, dreht der Blick etwas langsamer, damit man nicht drüber hinausschießt. Sie zieht den Blick nie von selbst zum Gegner.
  - Dazu steht da, welcher Controller verbunden ist, und die Tastenbelegung.
- Mit Controller am Handy gilt die Touch-Zielhilfe nicht (die zieht beim Schießen zum Gegner), sondern die Controller-Zielhilfe.

**Tests**
- `tests/granate.js` (neu, läuft mit `npm test`): 34 Prüfungen, bestanden.
  - Taste G wirft. Die Granate fliegt im Bogen (Start 60 cm hoch, höchster Punkt 94 cm, landet bei 5 cm) und zündet erst eine Weile nach dem Landen.
  - Ein Gegner daneben fällt von 100 auf 30 Leben, die eigene Granate trifft einen selbst von 100 auf 76.
  - Das Warnzeichen am Fadenkreuz zeigt in Richtung der Granate.
  - Anzahl je Spielart: Deathmatch 2, Klassik 1, Gun Game keine, Zombies 2 und mit jeder Welle wieder 2. Nach dem Wiedereinstieg wieder voll, ohne Granaten passiert bei G nichts.
  - G im Countdown, im Tod und in der Pause: Danach fliegt keine Granate von selbst los. Gegenprobe: Im laufenden Spiel wirft G sofort.
  - Geisterkugeln: Nach einer Wand hat die Kugel noch die Hälfte des Schadens.
  - Zielsuchkopf: Die Kugel lenkt zu einem Gegner 17° neben der Flugbahn, aber nicht zu einem 32° daneben. Mit dem alten Suchbereich lenkte sie dort noch, die Prüfung erkennt den Unterschied also.
  - Am Handy: Der Granaten-Knopf liegt im Bild, berührt den Feuerknopf nicht, und Antippen wirft.
- `tests/controller.js` (neu, läuft mit `npm test`): 45 Prüfungen mit einem nachgebildeten Xbox-Controller, bestanden.
  - Menü: Der erste Druck auf A setzt nur den Rahmen auf „Los geht’s“. Das Steuerkreuz wandert durchs Menü, es gibt immer nur einen Rahmen, und A startet.
  - Im Spiel: Laufen, Umsehen und Totzone. Die Zielhilfe bremst auf 60 % und dreht den Blick nie von selbst, „Umsehen 200 %“ ist doppelt so schnell. RT, X, A, B, LB (Granate), LT und View tun, was sie sollen.
  - Pause mit Start, zurück mit B, Start oder A, Knöpfe wählen mit dem Steuerkreuz. Wird der Controller mitten im Spiel getrennt, geht die Pause auf; nach dem Wiederanschließen steht der Rahmen auf „Weiter“.
  - Maus und Tastatur übernehmen wieder. Ein Controller ohne Standard-Belegung steuert nichts und bekommt den Hinweis „nicht unterstützt“.
  - Handy auf Englisch: Die Touch-Knöpfe verschwinden, solange der Controller benutzt wird, und kommen bei Berührung zurück. Texte übersetzt.
- `tests/online.js`: neu sind die Granate des Gastes (der Gastgeber wirft sie für ihn, beide sehen sie, der Gast hat eine weniger) und ein G-Druck des Gastes im Tod (verfällt). 63 Prüfungen, bestanden.
  - Im allerersten Lauf kam die Granate des Gastes im Test nicht an. In einem eigenen, verkürzten Versuch und in den zwei Läufen danach kam sie an. Die Ursache dieses einen Fehlschlags ist nicht sicher geklärt.
  - Der Test hält dafür jetzt den Bot an, wartet, bis der Gast lebt, und schreibt bei einem Fehler genaue Angaben mit.
- `tests/dienst.js` (echter Online-Dienst): 20 Prüfungen, bestanden.
- `tests/maus.js` (`npm run test:maus`, echtes Browserfenster mit echter Maus und Tastatur): neu geprüft, dass der Blick beim Einfangen der Maus nicht springt und die Maus danach den Blick dreht. 19 Prüfungen, bestanden.
  - Im unsichtbaren Test-Browser springt der Blick dabei manchmal, im echten Fenster nicht. Das liegt am Test-Browser, nicht am Spiel.
- **Bilder angesehen** am PC, am Handy und am kleinen Handy, auf Deutsch und Englisch: Menü mit Controller-Rahmen, Countdown mit Controller-Hinweis, Einstellungen, Anzeige mit Granaten und Granaten-Knopf, Warnzeichen, leere Granaten. Dabei nachgebessert:
  - Das Warnzeichen ist größer und kräftiger.
  - Der Auswahlrahmen hat einen dunklen Rand und ist so auch auf gelben Knöpfen gut zu sehen.
- **Alle Spiel-Tests** (`npm test`, 17 Testdateien): im Gesamtlauf alle bestanden, 754 Prüfungen, gut 40 Minuten. Die Zielsuchkopf-Prüfung kam danach dazu, deshalb den Granaten-Test einzeln wiederholt: bestanden.
- **Nicht geprüft:**
  - Echte Controller. Getestet ist nur ein nachgebildeter Xbox-Controller. Die PlayStation-Zeichen (□, ✕ …) sind nur auf Bildern geprüft. Wie sich Umsehen und Zielhilfe mit einem echten Stick anfühlen, ließ sich hier nicht prüfen.
  - Echte iPhones, iPads und Android-Handys mit Controller.
  - Ob die Abschwächungen und die Granate im echten Spiel gut ausbalanciert sind. Das zeigt sich erst beim Spielen.

## 0.20.0-beta – Öffentliche Lobbys und bis zu 6 Spieler in jeder Spielart

**Wunsch von Kaliber96:**
- „kannst du auch hinzufügen, dass es öffentliche Lobbys gibt, die einen angezeigt werden. Also wenn jemand ein Lobby aufmacht und die nicht auf privat gestellt sind, sondern auf öffentlich ist, dass jeder die sehen kann und beitreten kann. Und die Lobbys kannst du die auch vergrößern, dass da bis zu 6 Personen spielen können. In jedem Modi. Und dann das dementsprechend auch verbessern und so ausbessern, dass das alles auch für 6 Spieler super läuft und passt.“

**Öffentliche Lobbys**
- In der Lobby gibt es den neuen Schalter „Sichtbarkeit: Privat | Öffentlich“. Neue Lobbys sind wie bisher privat: Nur wer den Code kennt, kann beitreten. Das Spiel merkt sich die Wahl.
- Öffentliche Lobbys stehen im Online-Menü unter „Öffentliche Lobbys“. Jeder Eintrag zeigt den Namen des Gastgebers mit Rang-Abzeichen, die Spielart mit Aufstellung oder Karte und die Spielerzahl, zum Beispiel „3/6“. Antippen tritt bei, genau wie mit Code.
- Volle Lobbys stehen mit „voll“ in der Liste, Lobbys mit einer anderen Spielversion mit „andere Version“. Beide lassen sich nicht antippen. Läuft dort gerade ein Match, steht „Match läuft“ dabei.
- Die Liste fragt beim Öffnen nach und danach alle 12 Sekunden. „Aktualisieren“ fragt sofort.
- Bis zu 10 öffentliche Lobbys passen gleichzeitig in die Liste. Sind alle Plätze belegt, zeigt das Spiel das dem Gastgeber an. Beitreten geht dann nur mit Code.
- So funktioniert es: Eine öffentliche Lobby meldet sich beim Online-Dienst zusätzlich auf einem von 10 festen „Aushang-Plätzen“. Die Liste fragt diese Plätze ab. Einen eigenen Server braucht das nicht.
- „Privat“ oder Verlassen der Lobby nimmt sie sofort aus der Liste.

**Bis zu 6 Spieler in jeder Spielart**
- Klassik: bis zu 6 Roboter (vorher 4), online und offline. Im Einzelspiel bis zu 5 Bots.
- Zombies: bis zu 6 Spieler (vorher 4) mit sechs Startplätzen.
- Raketenkrieg:
  - neu „3 gegen 3“: zwei Basen mit je drei Startplätzen, die Basen halten mehr aus.
  - „Alle gegen alle“ mit 5 oder 6 Menschen: eigene Fassung des Raketenfelds mit 6 Basen. Die Dorfmitte oben und unten weicht je einer Basis. Neue Seitenfarben Lila und Türkis.
  - Mit bis zu 4 Menschen bleibt alles wie bisher (4 Basen).
- Deathmatch, Team-Deathmatch, Gun Game und Blitz: wie bisher bis zu 8.
- Wer über der Grenze ist, schaut zu (wie bisher). Der Gastgeber sieht in der Lobby, wie viele zuschauen und in welchen Spielarten es mehr Plätze gibt.

**Anzeige oben bei vielen Spielern**
- Die Anzeige mit Namen und Punkten (bzw. dem Leben der Basen) bleibt jetzt immer zwischen den Knöpfen links und rechts. Vorher rutschte sie am Handy schon mit 4 Basen unter die Knöpfe oben rechts.
- Ab 5 Einträgen wird sie kompakter, am Handy mit kleinerer Schrift; lange Namen werden mit „…“ gekürzt. Reicht der Platz nicht, bricht sie in eine zweite Zeile um. Uhr, Event- und Perk-Hinweis, Mini-Karte und die Zeile mit Abschüssen und Schaden rutschen dann mit nach unten.

**Fehler behoben**
- **Raketenkrieg am Handy:** Die Anzeige mit dem Leben der eigenen Basis lag unter dem Nachladeknopf. Jetzt steht sie links neben dem Schrott-Zähler. Der Fehler kam mit 0.19.
- **Lobby-Fenster:** Die Überschrift „Lobby-Code“ lag halb unter den Anzeigen ganz oben (Lobby-Code, Spielerzahl). Jetzt bleibt oben Platz. Das war schon vor 0.20 so.
- **Englisch:** Der eigene Name stand an einigen Stellen als „Du“ statt „You“ da, zum Beispiel bei der eigenen Basis im Raketenkrieg „Alle gegen alle“.

**Tests**
- `tests/sechs.js` (neu, läuft mit `npm test`): sechs Spielfenster – Gastgeber und fünf Gäste – mit eigenem Vermittlungsserver.
  - Öffentliche Lobby: Eine neue Lobby ist privat und steht nicht in der Liste. Nach „Öffentlich“ steht sie mit Name, Spielart und Spielerzahl in der Liste, und Antippen tritt bei.
  - Die Spielerzahl zählt mit (2/6 bis 4/6). Der sechste Spieler kommt per Code dazu. Die volle Lobby steht mit „voll“ in der Liste und lässt sich nicht antippen.
  - „Privat“ und Verlassen nehmen die Lobby sofort aus der Liste. Die Wahl „Öffentlich“ wird gemerkt.
  - Mit allen sechs: Klassik, Zombies, Raketenkrieg 3 gegen 3, Raketenkrieg „Alle gegen alle“ mit 6 Basen und Deathmatch starten in allen sechs Fenstern, und alle sechs spielen mit. Die Startplätze liegen nicht aufeinander. Die Anzeige oben verdeckt keine Knöpfe, am PC und am Handy. Die Gäste bekommen dieselbe Karte mit 6 Basen bzw. dieselbe Aufstellung 3 gegen 3.
  - Die fünf Gäste zeichnen im Test kein 3D-Bild, denn sechs Fenster mit Software-Grafik wären für die Testmaschine zu langsam. Spiellogik, Netz und alle Anzeigen laufen bei ihnen ganz normal.
- `tests/dienst.js` prüft gegen den echten Online-Dienst. Neuer Teil „Öffentliche Lobby“: Die Lobby belegt einen Platz in der Liste, der Gast findet sie und tritt durch Antippen bei (1,7 Sekunden). „Privat“ gibt den Platz sofort wieder frei. Bestanden.
- `tests/lib.js`: Die Tests können die Lobby-Liste abfragen.
- **Bilder angesehen:** die Anzeige oben am PC, am Handy und am kleinen Handy, auf Deutsch und Englisch: Klassik mit 5 Bots, Zombies mit 6 Spielern, Raketenkrieg mit 6 Basen. Dabei nachgebessert:
  - Mini-Karte und Abschuss-Zeile rutschen jetzt mit nach unten.
  - Die Basis-Anzeige im Raketenkrieg am Handy steht nicht mehr unter dem Nachladeknopf.
  - „Du“ heißt im Englischen jetzt „You“.
- **Bilder angesehen:** die Lobby-Liste (leer, offen, voll, andere Version, Match läuft) und das Lobby-Fenster mit dem Schalter „Sichtbarkeit“, am PC, am Handy und am kleinen Handy, auf Deutsch und Englisch. Dabei nachgebessert: die Überschrift im Lobby-Fenster.
- **Alle Spiel-Tests** (`npm test`, 16 Testdateien): 15 im Gesamtlauf bestanden. Der Zombie-Test schlug dort einmal fehl, wegen eines Fehlers im Test, nicht im Spiel:
  - Er zählte nur das Stöhnen der Zombies, nicht das Störgeräusch. Beide kommen vom selben Zeitgeber, gut jede fünfte Zombie-Stimme ist ein Störgeräusch.
  - Diesmal kamen zufällig 4 Störgeräusche und nur 1 Stöhnen.
  - Jetzt zählt der Test beide. Einzeln wiederholt: bestanden.
- **Nicht geprüft:**
  - Sechs echte Geräte gleichzeitig. Wie sich ein Match mit sechs Spielern bei langsamer Verbindung anfühlt, ließ sich hier nicht prüfen.
  - Viele öffentliche Lobbys gleichzeitig beim echten Dienst. Die 10 Plätze in der Liste teilen sich alle Spieler.

## 0.19.0-beta – Raketenkrieg: viel größere Karte, Siegesszene und neues Basis-Menü, Blitz auf großen Karten, flüssigeres Intro

**Wünsche von Kaliber96:**
- „die Maps bei Blitz müssen extrem viel größer … Da musst du auch noch das Design verschönern, wo man da die Raketen kaufen kann“
- „Das Intro vom spiel laggt und ist nicht smooth auch der Übergang ins Spiel muss smooth kommen, Man muss im Raketen Modus auch immer mehrmals draufdrücken zum kaufen … den Hintergrund der Waffen und der skins muss heller und auch schöner, die Maps für oneshot müssen auch größer“
- „Kannst du die Animation auch verbessern, wenn man Raketenmodus gewinnt und die Rakete einschlägt, dass man sie noch richtig cool einschlagen sieht mit Animationen und dann erst Musik quasi lässt?“
- „Mach im Raketenmodus die Maps auf viel Größe.“

**Raketenkrieg: viel größere Karte**
- Das Raketenfeld ist jetzt 1,75-mal so breit und so hoch wie vorher, also etwa dreimal so viel Fläche. Die Basen stehen wie bisher in den Ecken, ihr Gelände ist gleich geblieben.
- Neu auf der Karte:
  - ein Dorf mit Straße am oberen und am unteren Rand: zwei Häuserzeilen, Kisten auf der Straße, ein Denkmal auf dem Dorfplatz;
  - Ruinen am linken und rechten Rand zwischen zwei Basen;
  - vier Wachtürme mit Treppe und vier begehbare Hütten mit Dach;
  - ein Platz in der Mitte mit Mauerecken und einem Denkmal;
  - mehr Deckung auf den Wegen zur Mitte.
- Raketen brauchen so lange wie bisher bis zum Ziel. Die Abwehr reicht auf der großen Karte entsprechend weiter, damit sie genauso oft zum Schuss kommt.
- Es liegen bis zu 10 Schrotthaufen statt 6 auf der Karte, und neue tauchen schneller auf.
- Bots, die angreifen, bleiben länger beim Angriff, weil der Weg zur gegnerischen Basis länger ist.
- Der Dunst über dem Raketenfeld beginnt weiter weg. So sieht man die ferne Basis noch.

**Raketenkrieg: Siegesszene**
- Fällt die letzte Basis, fliegt die Kamera in einem Bogen zur zerstörten Basis. Das Spiel läuft dabei in Zeitlupe.
- Schwarze Kinobalken fahren ins Bild. Unten steht, welche Basis gefallen ist.
- Der Turm wackelt, die Energiekugel bläht sich auf, es folgen mehrere Explosionen. Dann sackt alles mit einem großen Schlussknall in sich zusammen: Feuersäule, Trümmerregen, Lichtblitz. Eine dichte Rauchsäule steigt auf.
- Danach erscheint groß „Sieg!“ (oder wer gewonnen hat).
- Der Endbildschirm kommt erst nach gut 5 Sekunden. Während der Szene ist die Musik still. Siegesmelodie und Musik kommen mit dem Endbildschirm.
- Anzeigen, Knöpfe, Namen, Karte und das Basis-Menü sind in der Szene ausgeblendet. Pause geht in diesen 5 Sekunden nicht.
- Online sehen Gastgeber und Gäste die Szene.
- Läuft die Zeit ab, ohne dass eine Basis fällt, kommt der Endbildschirm wie bisher nach 1,6 Sekunden, die Siegesmelodie jetzt mit ihm.

**Raketenkrieg: Basis-Menü neu**
- Neues Aussehen im Comic-Stil: zwei Regale (Verteidigung 1–5, Raketen 6–0) mit je fünf Karten. Jede Karte hat Bild, Name, Beschreibung, Preis und Taste.
- Ein Balken auf dem Preis zeigt, wie viel Schrott schon zusammen ist. Neben dem Schrott stehen die Einnahmen pro Sekunde. Im Endspurt (doppelter Schrott) leuchtet die Anzeige orange.
- Stempel zeigen, warum etwas gerade nicht geht: „MAX“, „Kein Platz“, die Wartezeit der Reparatur, „Kein Ziel“. Punkte oben rechts zeigen, wie viele Bauwerke einer Sorte stehen, bei der Reparatur das Leben der Basis in Prozent.
- Beim Kauf springt die Karte und der Preis fliegt weg. Geht ein Kauf nicht, wackelt die Karte.
- Das Menü passt ohne Scrollen auf PC und Handy-Querformat. Lange Namen werden kleiner geschrieben statt abgeschnitten.

**Fehler behoben**
- **Kaufen braucht mehrere Klicks:** Lag ein zweiter Finger auf dem Bildschirm (zum Beispiel der Daumen auf dem Steuerkreuz), reagierten Knöpfe im Spiel nicht. Das betraf das Basis-Menü, die Symbolknöpfe und das Admin-Menü. Jetzt reicht ein Tippen.
- Nach einem Mausklick auf eine Karte bleibt sie nicht mehr ausgewählt. Vorher hätte die Leertaste sie noch einmal gekauft.
- **Schatten auf großen Karten:** Auf den großen Karten (Blitz, Zombie-Bunker, Raketenfeld) fehlten auf der Seite zur Sonne die Schatten, im Raketenkrieg zum Beispiel an der Basis oben links. Die Sonne stand für so große Karten zu nah. Jetzt reichen die Schatten über die ganze Karte. Auf den kleinen Karten bleibt alles wie bisher.
- **Häuser schneller gezeichnet:** Die Teile aller Häuser einer Karte werden jetzt zusammengefasst gezeichnet statt jedes Teil einzeln. Das Aussehen bleibt gleich. Das hilft vor allem auf Karten mit vielen Häusern, zum Beispiel dem neuen Raketenfeld mit seinem Dorf.
- **Endbildschirm am Handy (quer):** „Revanche“ und „Menü“ lagen unter dem Bildschirmrand. Man musste erst nach unten scrollen. Jetzt bleiben die beiden Knöpfe unten am Bildschirm stehen. Tabelle und Belohnungen lassen sich darüber scrollen. Auf dem PC bleibt alles wie bisher.
- **Tutorial startete nicht:** Seit der neuen Blende beim Spielstart beginnt das Spiel etwa 0,2 Sekunden später. Das Tutorial prüfte zu früh, ob die Trainingshalle schon läuft, und blieb deshalb aus: Man stand in der Halle ohne Anleitung. Jetzt beginnt es, sobald die Halle wirklich läuft. Den Fehler hat der Testlauf vor der Veröffentlichung gefunden, er war in keiner veröffentlichten Fassung.

**Intro und Spielstart**
- Das Intro ruckelt nicht mehr beim Lichtanschalten: Die Grafik-Bausteine werden vorher vorbereitet.
- Das einfache Ersatz-Intro springt erst ein, wenn 2,5 Sekunden lang kein Bild kommt.
- Der Spielstart läuft über eine kurze dunkle Blende statt eines harten Schnitts. Beim ersten Antippen hat das Spiel weniger zu tun: Der große Nachhall für die Umgebungsgeräusche wird erst kurz danach berechnet.

**Garage und Arsenal**
- Heller Ausstellungsraum statt dunkler Halle, helle Vorschaubilder für Skins und Waffen.
- Intro und Kisten-Öffnen bleiben dunkel.

**Blitz**
- Blitz spielt jetzt auf den großen Karten (vorher nur auf kleinen).
- Wer wieder einsteigt, kommt in mittlerem Abstand zum Gegner zurück.

**Tests**
- `tests/raketen.js`, neue Prüfungen zur Siegesszene:
  - Sie startet mit Zeitlupe und Kinobalken.
  - Nach gut 2 Sekunden steht die Kamera vor der zerstörten Basis, Anzeigen und Knöpfe sind ausgeblendet, der Endbildschirm ist noch nicht da.
  - Der Endbildschirm kommt nach gut 5 Sekunden, danach läuft alles wieder normal schnell.
- `tests/raketen.js` und `tests/lib.js`: Die Tests warten beim Spielstart, bis die neue Blende vorbei ist. Vorher sahen sie noch das alte Match und schlugen fehl.
- `tests/intro.js`: Die Prüfung übergeht Leucht-Teile, die ein Skin absichtlich blinken lässt. Sie sind je nach Augenblick an oder aus.
- `tests/modi.js`: Blitz spielt auf einer großen Karte.
- **Bilder angesehen:** Ich habe die Siegesszene Bild für Bild fotografiert und dabei nachgebessert:
  - Eine zusätzliche Druckwellen-Kugel war so groß, dass die Kamera darin stand. Das ganze Bild wurde milchig.
  - Die Kamera stand zu nah im Staub. Sie steht jetzt etwas weiter weg, sodass die ganze Basis zu sehen ist.
  - Schwebende Texte wie „+300 Schrott“ sind in der Szene ausgeblendet.
- Das Basis-Menü habe ich auf PC und Handy, auf Deutsch und Englisch und in „Alle gegen alle“ fotografiert und nachgebessert:
  - Namen wurden abgeschnitten.
  - Die Prozent-Anzeige der Reparatur verdeckte das Bild.
  - Stempel verdeckten den Namen.
- `tests/raketen.js`, neue Prüfungen zum großen Raketenfeld:
  - Die Karte ist 7000 × 4375 groß, mit Dorf, vier Wachtürmen und vier Hütten.
  - Jede freie Stelle ist von der Basis aus erreichbar, so wie die Bots laufen. Alle Schrott-Stellen liegen frei.
  - Die Schatten der Sonne reichen über die ganze Karte. Dafür hat `tests/lib.js` eine neue Hilfe (`sunOut`).
- **Bilder angesehen:** Ich bin das neue Raketenfeld abgelaufen und habe Basis, Dorf, Ruinen, Wachturm, Hütte und den Platz in der Mitte fotografiert. Dabei habe ich nachgebessert:
  - Zwei Mauerstücke überlappten sich.
  - Ein Haus stand zu dicht an seinem gespiegelten Gegenstück.
  - Einige Schrott-Stellen lagen in Wänden.
- Die Häuser habe ich auf den anderen Karten vorher und nachher fotografiert: Sie sehen gleich aus.
- Endbildschirm am Handy (quer) und am PC, in „Jeder gegen jeden“ und im Raketenkrieg: Die Knöpfe sind zu sehen, und ein echtes Tippen bzw. ein echter Klick auf „Revanche“ startet ein neues Match.
- `tests/zombies.js`: Die Prüfung der Zombie-Stimmen wartet jetzt, bis das Spiel seine Hintergrund-Berechnung beendet hat. Vorher konnte eine gerade laufende Berechnung den Vorrat während der Prüfung wieder auffüllen. Das war ein Zeitproblem im Test, kein Fehler im Spiel.
- `tests/klettern.js`: Die Prüfung „Türme und Hütten stehen gespiegelt“ nimmt jetzt die echte Kartengröße. Mit der fest eingetragenen Größe galt das große Raketenfeld fälschlich als ungespiegelt. Im Fehlerfall nennt der Test nur noch die betroffenen Karten.

## 0.18.0-beta – Raketenkrieg: neue Grafik und Animationen

**„Kannst du Raketenkrieg im Gesamten mit richtigen Raketen und so ein bisschen grafisch und animationstechnisch überarbeiten?“** (Wunsch von Kaliber96)
- **Richtige Raketen:** Jede der fünf Raketen hat jetzt ein eigenes Modell mit runder Spitze, Leitwerk, Düse und eigener Lackierung; die Teile in Teamfarbe zeigen, von welcher Seite sie kommt. Spatz: weiß, Spitze, Heckband und Leitwerk in Teamfarbe, schwarzer Ring. Hammer: olivgrün mit dickerem Sprengkopf, Band in Teamfarbe und gelb-schwarzem Warnstreifen. Schwarm: klein und schlank, hellgrau mit Spitze und Leitwerk in Teamfarbe. EMP: weiß mit dunkelblauem Band und drei hellblau leuchtenden Ringen. Titan: groß, unten schwarz-weiß kariert, oben weiß mit Band in Teamfarbe, rote Spitze und zwei blinkende rote Lichter. Die Raketen sind etwas länger als vorher, zeigen immer in Flugrichtung und drehen sich leicht um sich selbst. Die Flamme flackert und hat einen hellen Kern.
- **Rauchspur:** Hinter jeder Rakete bleibt eine echte Rauchspur, die langsam breiter wird, mit dem Wind abzieht und sich auflöst (vorher leuchtende Punkte).
- **Startablauf am Silo:** Das Silo hat jetzt einen Schacht mit zwei Klapptoren, Abgaskanälen, Tanks und einem Startturm mit Schwenkarm und Warnlicht. Beim Start gehen die Tore auf, der Arm schwenkt weg, das Licht blinkt rot, Dampf quillt aus dem Schacht und den Kanälen, und die Rakete steigt aus dem Schacht.
- **Einschläge:** Feuerball, dunkle Rauchwolke, Staubring am Boden, glühende Trümmer mit Rauchfahne, Brandfleck. Große Raketen erzeugen eine Druckwelle, der Titan einen Rauchpilz.
- **Abschüsse in der Luft:** Die Raketenabwehr feuert sichtbare Leuchtspur-Geschosse, die neben der Rakete platzen. Wird eine Rakete getroffen, gibt es eine Explosion mit schwarzer Wolke und herabfallenden brennenden Teilen.
- **EMP:** blaue Druckwelle, Funken und Blitze, die auf Kern und Bauwerke im Wirkbereich überspringen.
- **Bauwerke:** fallen beim Kauf in einer Lichtsäule vom Himmel und federn beim Aufsetzen nach (mit Staub). Geschütztürme und Raketenabwehr haben Rückstoß und Mündungsfeuer. Beschädigte Bauwerke qualmen und brennen, zerstörte hinterlassen ein Wrack, das nach einigen Sekunden im Boden versinkt.
- **Kern:** Reaktorsäule mit Leuchtbändern, Energiekugel im drehenden Käfig, Fahne. Beschädigt qualmt und brennt er. Bei der Zerstörung wackelt die Säule, die Kugel bläht sich auf, es folgen mehrere Explosionen, dann sackt alles zu einem brennenden Trümmerhaufen zusammen.
- **Zielmarke:** Fliegt eine Rakete auf die eigene Basis, zeigt ein roter Ring am Boden, wo sie einschlägt; er füllt sich bis zum Einschlag und blinkt am Ende schneller.
- **Trefferzone der Raketen** (betrifft das Spiel, nicht nur das Aussehen): Mit der eigenen Waffe trifft man eine Rakete jetzt überall dort, wo man sie sieht – von der Spitze bis zum Heck. Vorher zählte nur ein Bereich um die Mitte, sodass Schüsse auf Spitze oder Heck der neuen, längeren Modelle durchgegangen wären. Die alte Zone um die Mitte gilt weiter, kleiner wird sie also nirgends. Lange Raketen (vor allem der Titan) sind dadurch etwas leichter zu treffen.
- Auf der Grafikstufe „schnell“ und am Handy gibt es weniger Rauch-Teilchen. Wird es sehr voll, macht das Spiel die Rauchspuren von selbst dünner.

**Tests**
- `tests/raketen.js`, neuer Abschnitt „3D-Darstellung“ (mit hoher Grafikstufe):
  - Beim Start gehen die Silotore auf, die Rakete ist ein Modell aus mehreren Teilen.
  - Im Flug zeigt sie in Flugrichtung.
  - Die Zielmarke erscheint nur für die Rakete, die auf die eigene Basis fliegt.
  - Bei Einschlägen gibt es Rauch und Feuer, und alle Teilchen sind an gültigen Stellen.
  - Bei vielen Raketen auf einmal bleiben Rauch- und Feuerspeicher in ihren Grenzen.
  - Trefferzone: Spitze, Mitte und Heck treffen, 1,4 m daneben nicht. Die alte Zone um die Mitte trifft weiter.
  - Zerstörte Bauwerke hinterlassen ein Wrack.
  - EMP-Blitze springen über und verschwinden wieder.
  - Endet das Match mitten in einer großen Welle, laufen Rauch und Feuer aus, es entstehen keine neuen Düsenstrahlen, und alle Teilchen bleiben gültig.
- `tests/raketen.js`, Wechsel zu Deathmatch: Es bleiben auch keine Rauchteilchen, Wracks und Zielmarken übrig.
- `tests/raketen-online.js`: Beim Gast läuft der Startablauf am eigenen Silo, und die Rakete ist ein Modell.
- **Bilder angesehen:** Ich habe jeden Ablauf im Test-Browser angehalten und fotografiert: Modelle, Start, Flug, Einschläge, Abschuss, EMP, Bauen und Kern. Dabei habe ich Folgendes nachgebessert:
  - Rauch war zu durchsichtig.
  - Feuer war zu weiß.
  - Das Leuchten der Düse war zu groß.
  - Der EMP war nicht blau genug.
  - Beim Titan überstrahlte die alte Explosionskuppel alles.
  - Die Explosion beim Abschuss war zu weiß.
- `tests/raketen.js` robuster: Die Prüfung „Bots bauen ihre Basen aus“ zählte die Bauwerke erst am Ende der 200 Sekunden. Fällt eine Basis vorher, sind ihre Bauwerke weg, und die Prüfung schlug fehl. So war es im ersten Lauf.
  - Nachgestellt mit je 6 Probe-Matches: Mit der veröffentlichten 0.17.0 fiel die Basis 2-mal vor Ablauf der Zeit, mit 0.18.0 1-mal. An der neuen Grafik lag es also nicht.
  - Jetzt zählt die höchste Zahl an Bauwerken während des Matches.
- `tests/run.js` robuster (am Spiel ändert sich dadurch nichts): Zwei Ton-Prüfungen halten die Tonausgabe an und schauen danach, ob sie steht. Das Spiel weckt sie aber von selbst wieder auf (Musik-Takt und Geräusche des Matches im Hintergrund des Menüs, höchstens einmal pro Sekunde). Las der Test den Zustand in einem eigenen Schritt, kam er manchmal zu spät und sah „läuft“. So brach der erste Gesamtlauf ab.
  - Nachgestellt mit je 8 Wiederholungen (0.17.0 und 0.18.0): In 15 von 16 weckte das Spiel die Tonausgabe genau in dieser Lücke, meist war sie beim Nachschauen nur noch nicht ganz an. Mit dem Raketenkrieg hat das nichts zu tun.
  - Jetzt liest der Test den Zustand im selben Schritt wie das Anhalten.
- **Leistung gemessen** im Test-Browser ohne Grafikkarte, mit 4 Basen und einer Welle von 60 Raketen gleichzeitig:
  - Zeichenaufrufe pro Bild auf der hohen Grafikstufe: 587 statt 852 (rund ein Drittel weniger). Auf „schnell“: 427 statt 749.
  - Die Bildzeit blieb gleich oder wurde etwas besser.
  - Die Raketen-Darstellung braucht pro Bild rund 0,2 bis 0,4 Tausendstelsekunden mehr Rechenzeit (hoch 0,59 statt 0,21; „schnell“ 0,39 statt 0,20).
  - Ohne Raketen ist alles etwa gleich.
- **Zweite, unabhängige Durchsicht des neuen Codes** – gefunden und behoben:
  - Nach dem Matchende bleiben die Raketen stehen, sprühten aber weiter Dampf und Düsenfeuer; selten entstanden dabei ungültige Rauchteilchen. Jetzt entstehen nach dem Ende keine neuen Teilchen mehr, die vorhandenen laufen aus. Nachgestellt mit und ohne Korrektur (große Welle, dann Matchende, 6 Sekunden zusehen): vorher in 2 von 30 Proben ungültige Teilchen, und der Feuerspeicher wuchs von 40 auf 271 Teilchen; jetzt 0 von 30, Rauch 851 → 22, Feuer 44 → 2. Dafür gibt es eine neue Prüfung in `tests/raketen.js`.
  - Stieg eine eigene Rakete auf, zog ihr Schein den hellen Lichtblitz eines Einschlags an anderer Stelle zum eigenen Silo. Jetzt übernimmt der Schein nur, wenn gerade nichts Helleres leuchtet. Nachgestellt mit und ohne Korrektur: vorher sprang der Blitz zum Silo, jetzt bleibt er am Einschlag, bis er schwächer ist als der Schein.
  - Kleinere Dinge, nicht einzeln nachgestellt: In der Pause lief der Einsturz eines zerstörten Kerns weiter. Bei Bildschirmen mit vielen Bildern pro Sekunde entstanden mehr Düsenfunken als vorgesehen. Der grüne Reparatur-Effekt konnte fehlen, wenn gerade sehr viel Feuer in der Luft war.
- **Selbst gefunden beim Nachmessen:** Die neue Trefferzone war an einer Stelle kleiner als die alte (knapp über der Mitte einer kleinen Rakete). Jetzt gilt die alte Zone zusätzlich (siehe oben), mit eigener Prüfung.
- **Ergebnisse:**
  - Gesamtlauf (`npm test`) mit dem endgültigen Stand: Die ersten 11 von 14 Testdateien bestanden (522 Prüfungen, darin Raketenkrieg allein 72). In `tests/online.js` schlug dann eine Prüfung fehl, die mit dem Raketenkrieg nichts zu tun hat: Bei „Ohne gültige Unterschrift wird die Änderung abgelehnt“ (Admin will ein fremdes Konto ändern) kamen zwei von drei Antworten an, die dritte nicht innerhalb von 15 Sekunden. Das Konto blieb dabei richtig unverändert. Beim Gesamtlauf für 0.17.0 hatte diese Prüfung bestanden.
  - Die drei Online-Testdateien habe ich danach noch einmal laufen lassen: alle bestanden, 96 Prüfungen (darin diese Prüfung mit Antworten nach 0,4 / 1,2 / 1,3 Sekunden und Raketenkrieg online mit 24 Prüfungen). Zusammen sind damit alle 14 Testdateien mit dem endgültigen Stand bestanden, 618 Prüfungen.
  - Davor: Ein Lauf mit dem Stand vor der Code-Durchsicht kam ohne Fehler durch 8 von 14 Testdateien (385 Prüfungen); dann habe ich ihn angehalten, um zuerst die Funde zu beheben. Der nächste Gesamtlauf brach in der ersten Testdatei an der Ton-Prüfung ab (siehe oben).
  - Zusätzlich: PC-Version (`tests/desktop.js`) 8 von 8, Website und Windows-Launcher (`npm run test:launcher`) 102 von 102.

**Nicht geprüft**
- **Echte Grafikkarten und Handys.** Alle Bilder und Messungen stammen aus dem Test-Browser, der ohne Grafikkarte rechnet. Wie flüssig es auf einem schwachen Handy läuft und ob Farben und Leuchten dort genauso aussehen, ist nicht geprüft.
- **Spielgefühl:** Ob die neue Trefferzone (etwas leichter zu treffen, vor allem beim Titan) sich gut anfühlt, zeigt erst echtes Spielen.
- **Online** wie bisher nur mit zwei Test-Fenstern auf einem Rechner. Bei den Gästen ist neu nur geprüft, dass der Startablauf am Silo läuft und die Raketen Modelle sind; die übrigen Effekte habe ich nur beim Gastgeber angesehen.
- **Ton:** unverändert, nicht angehört.
- Windows-exe nicht ausgeführt.

## 0.17.0-beta – Neuer Spielmodus: Raketenkrieg

**„… wo man dann irgendwie Geld farmen muss, um Raketen zu kaufen und dann mit Raketen über eine gewisse Zeit dann die Base von dem anderen zerstört“** (Wunsch von Kaliber96)
- **Neue Spielart „Raketenkrieg“** – allein mit Bots und online (im Menü und in der Lobby bei den Spielarten). Eigene Karte „Raketenfeld“: Jede Seite hat in einer Ecke eine Basis mit einem Kern. Wessen Kern zuletzt steht, gewinnt.
- **Aufstellung:** 1 gegen 1, 2 gegen 2 (Team Rot gegen Team Blau) oder Alle gegen alle (vier Basen). Freie Plätze füllen Bots auf.
- **Schrott ist das Geld.** Start mit 300, dazu von selbst 5 pro Sekunde. Mehr gibt es für: Schrotthaufen auf dem Feld einsammeln, Gegner abschießen (+50), eine Rakete mit der eigenen Waffe abschießen (+40), gegnerische Bauwerke zerstören (+100 zu Fuß, +40 mit Raketen), einen gegnerischen Kern zerstören (+300).
- **Basis-Menü** mit Taste B (am Handy: Raketen-Knopf), kaufen mit den Zahlen 1–0 oder per Klick/Antippen. Das Spiel läuft dabei weiter.
- **Verteidigung** auf 6 festen Bauplätzen rund um den Kern:
  - Geschützturm (250 Schrott, bis zu 3): schießt auf Gegner in der Nähe.
  - Raketenabwehr (300, bis zu 2): schießt auf anfliegende Raketen – trifft nicht immer.
  - Schildgenerator (450, einer): Schild um den Kern, lädt sich wieder auf.
  - Schrottpresse (250, bis zu 2): +3 Schrott pro Sekunde.
  - Reparatur (350): Kern +500 Leben, danach 30 Sekunden Pause.
- **Raketen** fliegen in hohem Bogen auf eine gegnerische Basis. Dort gibt es Alarm mit Countdown bis zum Einschlag.
  - Spatz (150): billig und schnell.
  - Hammer (450): schwerer Sprengkopf.
  - Schwarm (500): 6 kleine Raketen – überlastet die Abwehr.
  - EMP (350): legt Türme, Raketenabwehr und Schild 12 Sekunden lahm.
  - Titan (1.500): riesige Sprengkraft, großer Alarm.

  Raketen treffen den Kern und Bauwerke in der Nähe (Bauwerke nehmen weniger Schaden). Tief fliegende Raketen kann man auch mit der eigenen Waffe abschießen.
- **Zu Fuß angreifen:** Kern und Bauwerke lassen sich auch mit Waffen, Granaten und Fähigkeiten (Taste Q, wie im Deathmatch) zerstören. Die Geschütztürme wehren sich.
- **Leben des Kerns:** 4.000 (1 gegen 1 und Alle gegen alle), 5.000 (2 gegen 2).
- **Zeit: 12 Minuten.** In den letzten 4 Minuten gibt es doppelt so viel Schrott („Endspurt“), damit am Ende eher eine Basis fällt. Ist die Zeit um, gewinnt die Basis mit dem meisten Leben (in Prozent).
- **Basis zerstört = raus:** Die Spieler dieser Seite kommen nicht mehr zurück und schauen zu. Bei „Alle gegen alle“ geht das Match weiter, bis nur noch eine Basis steht – oder bis kein Mensch mehr eine Basis hat (allein gegen Bots also, sobald die eigene fällt). Solange die eigene Basis steht, geht es nach 5 Sekunden weiter.
- **Alle gegen alle:** Raketenziel mit Taste X oder im Basis-Menü wählen (sonst fliegen Raketen auf die nächste gegnerische Basis).
- **Bots** kaufen selbst ein (Verteidigung und Raketen, passend zur Abwehr des Gegners; nach einem EMP schicken sie kurz darauf einen Hammer hinterher), teilen sich in Angreifer und Verteidiger auf und sammeln Schrott.
- **Anzeige:** Leben der Basen oben, Schrott mit Einkommen pro Sekunde, Warnung bei Raketen auf die eigene Basis, Lebensbalken über Kernen und beschädigten Bauwerken, Minikarte mit Basen, Raketen und Schrott, Ergebnis mit Grund („Basis zerstört“, „Zeit um“). Kerne, Startrampen, Bauwerke und Raketen in 3D. Eigene Geräusche für Start, Einschlag, Abwehr, Alarm, Bauen, zerstörten Kern und EMP. Alles auch auf Englisch. Neue Tasten B und X in der Tastenbelegung.
- **Online:** Der Gastgeber wählt in der Lobby Raketenkrieg und die Aufstellung. Er rechnet das ganze Match; die Gäste schicken ihm ihre Käufe. Wer das Match verlässt und niemanden mehr auf seiner Seite hat, gibt seine Basis auf.
- **Abgestimmt mit Probe-Matches nur mit Bots** (Schwierigkeit „normal“, je 4 Matches pro Aufstellung): In 9 von 12 Matches fiel eine Basis nach rund 6 bis 10 Minuten, 3-mal entschied die Zeit. Die Bots greifen fast nur mit Raketen an; zu Fuß kommen sie selten bis zum Kern.

**Tests**
- Neu: `tests/raketen.js` (im Gesamtlauf enthalten):
  - Start in allen drei Aufstellungen: Karte, Anzahl der Spieler und Basen, Teams, Leben der Kerne, Start-Schrott, Spielzeit, Startpunkt bei der eigenen Basis, Kerne in 3D, Anzeige und Knopf.
  - Schrott und Bauen: Einkommen, Basis-Menü mit Taste B, zu wenig Schrott, Kaufen mit Taste 1, Höchstzahl, volle Bauplätze, Esc schließt nur das Menü, Schrottpresse.
  - Raketen und Abwehr: Spatz schlägt ein, zwei Raketenabwehren holen alles herunter, Abschuss mit der eigenen Waffe, Schild fängt Schaden ab, EMP legt die Abwehr lahm, Reparatur mit Pause.
  - Zu Fuß: Schüsse auf Kern und Turm wirken, der Turm schießt zurück.
  - Endspurt, Zeit um, Basis zerstört (1 gegen 1, 2 gegen 2, Alle gegen alle – auch die eigene Basis zuerst).
  - Bots 2 gegen 2 über 200 Sekunden: bauen, schießen Raketen, machen Schaden.
  - Wechsel zu Deathmatch: nichts bleibt vom Raketenkrieg übrig. Menü auf Englisch, Taste X, Handy-Bildschirm mit Antippen.
- Neu: `tests/raketen-online.js` (im Gesamtlauf enthalten): Gastgeber und Gast in zwei Spielfenstern, 2 gegen 2 (beide in einem Team gegen zwei Bots): Start bei beiden, Gast kauft einen Turm (genau einmal) und startet einen Hammer, Schaden kommt beim Gast an, über 20 Raketen gleichzeitig, Matchende bei beiden (mit Explosion beim Gast). Dazu mit neuen Fenstern: Gast verlässt ein 1 gegen 1 (seine Basis gibt auf, der Gastgeber gewinnt) und „Alle gegen alle“ (sind beide Menschen raus, endet das Match, obwohl noch zwei Bot-Basen stehen).
- `tests/run.js`: Raketenkrieg ist bei „alle Spielarten starten, Eingaben wirken, Pause, zurück ins Menü“ dabei.
- `tests/intro.js` robuster (am Spiel ändert sich dadurch nichts): Für die Prüfung „Tonausgabe läuft beim Antippen noch nicht“ hält der Test die Tonausgabe an. Das Spiel weckt sie aber von selbst wieder auf (für die Musik, höchstens einmal pro Sekunde). Je nach Tempo lief sie deshalb schon vor dem Antippen wieder, und die Prüfung schlug fehl – im ersten Gesamtlauf passiert und mit der veröffentlichten 0.16.0 genauso nachgestellt. Jetzt setzt der Test das Aufwecken für diese Prüfung kurz aus und tippt erst, wenn die Schriften geladen sind. Danach 3 von 3 Einzelläufen und der Gesamtlauf bestanden.
- `tests/website.js`: Zeitgrenze für „Hängt der Server, startet das Spiel nach wenigen Sekunden aus dem Speicher“ von 9 auf 12 Sekunden. Gemessen auf demselben Rechner: mit 0.17.0 8,4 / 9,1 / 10,6 / 7,9 / 9,2 Sekunden, mit der veröffentlichten 0.16.0 8,8 / 8,1 Sekunden – die alte Grenze lag also schon vorher knapp über den Messwerten. Die Zeit besteht aus 4 Sekunden Warten auf den Server plus dem Laden des Spiels im Test-Browser ohne Grafikkarte. Direkt gemessen lädt 0.17.0 nicht langsamer als 0.16.0 (je 4 Läufe abwechselnd: im Mittel 5,0 gegen 5,3 Sekunden, stark schwankend). Der nächste Ausweg der Seite käme erst nach 20 Sekunden – den erkennt der Test weiterhin.
- **Vor der Veröffentlichung gefunden und behoben** (alles im neuen Modus): zuerst durch die Tests, dann bei einer zweiten, unabhängigen Durchsicht des Codes:
  - Beim Gastgeber blieb die Wand eines zerstörten Kerns stehen.
  - Schaden über das restliche Leben hinaus zählte als Punkte und konnte „Alle gegen alle“ vorzeitig über das Punkte-Ziel beenden.
  - Die Leben-Einstellung aus anderen Spielarten (z. B. 200 %) galt im Raketenkrieg nur für den eigenen Spieler, nicht für die Bots. Jetzt haben alle normales Leben.
  - Online sahen Gäste die Explosion der Basis nicht, mit der das Match endet.
  - Online: Verlässt ein Spieler das Match und ist niemand mehr auf seiner Seite, gibt seine Basis auf. Vorher stand sie bis zum Schluss, ihre Türme schossen weiter, und bei „Zeit um“ hätte sie sogar gewinnen können.
  - Online bei „Alle gegen alle“: Sind alle Menschen raus, endet das Match. Vorher schauten alle den Bots bis zum Zeitende zu.
  - Ein zerstörter Schildgenerator ließ den Schild weiter sichtbar, und ein neu gebauter hatte sofort die alte Ladung.
  - Geschütztürme trafen bei hoher Bildrate (z. B. 144 Hz) schräg nie: Die Schüsse blieben in der eigenen Turm-Wand stecken.
  - B, X und die Zahlen wirkten auch in der Pause und in den Einstellungen – man konnte im angehaltenen Spiel einkaufen.
  - Nach dem Matchende konnten noch fliegende Kugeln oder Granaten eine Basis beschädigen.
  - Meldungen oben (Raketen-Alarm, „gebaut“, Schrott-Plus) liefen je nach Bildrate schneller oder langsamer ab. Jetzt nach echter Zeit.
  - Treffer des eigenen Turms an gegnerischen Bauwerken lösten die Trefferanzeige mit Ton aus, als hätte man selbst getroffen.

  Für die meisten davon gibt es neue Prüfungen in den beiden Raketen-Tests. Gegenprobe: Die neuen Einzelspieler-Prüfungen (Leben-Einstellung, Pause, Schild, Turm schräg bei 144 Bildern pro Sekunde, Schaden nach Matchende) schlagen mit dem Stand vor den Korrekturen fehl und bestehen danach.
- **Ergebnisse:**
  - Gesamtlauf (`npm test`) mit dem endgültigen Stand: alle 14 Testdateien bestanden, 605 Prüfungen, keine fehlgeschlagen (darin Raketenkrieg allein 60 und online 23 Prüfungen).
  - Davor: Ein erster Gesamtlauf brach im Start-Intro ab (die Ton-Prüfung oben). Einen zweiten habe ich nach 4 von 14 Testdateien (bis dahin ohne Fehler) selbst angehalten, um zuerst die Funde der Code-Durchsicht zu beheben.
  - Zusätzlich: PC-Version (`tests/desktop.js`) 8 von 8, Maus und Esc mit echten Tasten (`tests/maus.js`, nötig wegen der neuen Tasten B, X und Zahlen) 17 von 17, echter Vermittlungsdienst (`tests/dienst.js`) 15 von 15, Website und Windows-Launcher (`npm run test:launcher`) 102 von 102 – im ersten Lauf 101 von 102, die Zeitgrenze oben.

**Nicht geprüft**
- **Spielgefühl und Balance mit echten Menschen.** Abgestimmt wurde nur mit Bot-Matches. Ob Preise, Schaden und Spielzeit sich gut anfühlen, zeigt erst echtes Spielen.
- **Online ausführlich nur 2 gegen 2**, mit zwei Test-Fenstern auf einem Rechner und eigenem Vermittlungsserver. 1 gegen 1 und Alle gegen alle online nur in je einem Ablauf (Gast verlässt das Match bzw. beide Menschen scheiden aus). Vier echte Menschen und echte Internet-Verbindungen (Verzögerung, Aussetzer) sind nicht getestet.
- **Echte Handys:** Antippen nur im Test-Browser mit nachgestelltem Finger (Querformat 844 × 390). Wie flüssig viele Raketen auf einem schwachen Handy laufen, ist nicht gemessen.
- **Ton nicht angehört** (keine Lautsprecher).
- Windows-exe nicht ausgeführt.
- **Bekannte Kleinigkeiten (online, nicht behoben):** Drückt ein Gast bei sehr schlechter Verbindung schnell viele Zahlen hintereinander, können Käufe verloren gehen, und er sieht kurz „gebaut“, obwohl der Gastgeber den Kauf ablehnt. Bei sehr großen Raketen-Salven können bereits abgeschossene Raketen beim Gast noch bis zum Ende ihrer Flugzeit weiterfliegen.

## 0.16.0-beta – Neues Start-Intro

**„Kannst du das Intro sobald das Spiel startet grafisch und animationstechnisch stark verbessern“** (Wunsch von Kaliber96)
- **Bisher:** ein gezeichneter Startbildschirm (Sternenhimmel, Gitter, kleiner Roboter, Schriftzug) mit Ladebalken.
- **Neu: ein echtes 3D-Intro im Garagen-Showroom** (kein Video, wird live berechnet). Ablauf, rund 2 Sekunden bis zum Start-Knopf:
  1. **Dunkel.** Nacheinander flackern die Augen von zwei Robotern auf. Nahaufnahme des eigenen Roboters.
  2. **Licht an:** Die Lampen des Showrooms flackern an, von oben regnen Funken. Die Kamera fährt zurück in die weite Einstellung; schwarze Kinobalken oben und unten fahren weg.
  3. **Schriftzug:** BLECHDUELL schlägt Buchstabe für Buchstabe ein – glühend heiß, mit Funken am Aufschlag, leichtem Wackeln und Nachfedern. Danach kühlt er zu Gold ab, regelmäßig läuft ein Glanz darüber. Darunter: „Deathmatch · Zombies · Gun Game · Online“.
  4. **Start-Knopf** mit Glanz, darunter ein Tipp; aufsteigende Glut im Bild; die Kamera schwebt langsam.
  5. **Antippen:** Die Roboter stürmen aufeinander zu – Zusammenprall mit Blitz, Druckwelle und Funkenregen, dann das Menü (rund 1 Sekunde).
- **Die Roboter:** links der eigene, mit ausgerüstetem Skin, Hut und Waffenskin. Rechts ein Gegner in anderer Farbe mit zufälligem epischem oder legendärem Skin (Hut und Waffenskin ebenfalls zufällig). Beide spiegeln sich im Boden. Der eigene freut sich, der Gegner schaut grimmig.
- **Wer früh tippt, überspringt:** Es geht sofort zum Zusammenprall.
- **Neues Geräusch beim Antippen:** Anlauf und metallischer Einschlag. Lautstärke unter Explosion und Kistenöffnung.
- **Fehler behoben:** Der Start-Ton beim Antippen hat bisher nie gespielt (das Spiel im Hintergrund hat ihn stummgeschaltet). Läuft die Tonausgabe beim ersten Antippen erst an (manche Browser brauchen dafür einen Augenblick), kommt der Einschlag trotzdem – im Takt mit dem Bild.
- **Handy:** eigener Bildausschnitt für hochkant (Roboter näher zusammen, Nahaufnahme weiter weg) und für flaches Querformat (Roboter etwas höher, damit der Knopf sie nicht verdeckt).
- **„Bewegung reduzieren“** (Einstellung im System): keine Kamerafahrt, kein Wackeln, keine Funken, Schrift blendet nur ein, beim Antippen nur sanftes Aufhellen.
- **Ohne 3D** (Browser oder Grafikkarte kann kein 3D, oder das erste 3D-Bild kommt nicht innerhalb von 2,5 Sekunden): der gezeichnete Startbildschirm wie bisher, mit dem neuen Schriftzug.
- Nach dem Intro ist der Showroom wieder genau wie vorher (Lampen, Effekte, Hintergrund); die Intro-Roboter werden wieder entfernt.

**Tests**
- Neu: `tests/intro.js` (im Gesamtlauf enthalten). Die Uhr des Intros wird im Test von außen gestellt, damit jeder Zeitpunkt unabhängig vom Tempo des Test-Rechners geprüft wird:
  - Am Anfang ist alles dunkel, auch die Leucht-Teile der Roboter; dann gehen nacheinander die Augen an, dann das Licht – jede Lampe in ihrer Grundhelligkeit.
  - Schriftzug, Start-Knopf und beide Roboter ganz im Bild (Querformat und Handy hochkant); hochkant ist das Gesicht in der Nahaufnahme mittig.
  - Einschlag-Ton hörbar, ohne Übersteuern; kommt auch, wenn die Tonausgabe beim Antippen erst anläuft (einmal, vorgespult).
  - Enter: Intro endet nach rund einer Sekunde, Showroom wie vorher, Menü da, Garage danach normal.
  - Frühes Antippen, „Bewegung reduzieren“, Antippen mit dem Finger, Englisch, Ersatz ohne 3D.
- `tests/klettern.js` robuster: Beim Sprung auf die Kiste lässt jetzt das Spiel selbst im Moment des Aufsetzens die Vorwärts-Taste los. Bisher fragte der Test von außen ab, ob der Spieler oben steht – er landet aber kurz vor dem Ende der Kiste und lief mit gedrückter Taste in Bruchteilen einer Sekunde wieder hinunter. War der Test-Browser langsam, kam die Abfrage zu spät (im Gesamtlauf passiert).
- **Ergebnisse:**
  - Gesamtlauf (`npm test`): Die ersten 8 Testdateien bestanden vollständig (367 Prüfungen, darunter die 28 neuen Intro-Prüfungen). In der 9. (`tests/klettern.js`) fielen 3 Prüfungen durch (die Sache oben). Weil die Testdateien nacheinander laufen und beim ersten Fehlschlag abbrechen, liefen die letzten drei nicht mehr mit.
  - Einzeln nachgeholt: Klettern 3-mal mit dem alten und 1-mal mit dem robusteren Test bestanden (je 26 von 26), Website 55 von 55, Zombies zu zweit 12 von 12.
  - Online (`tests/online.js`), drei Läufe: 59, 58 und 60 von 60. Die Ausfälle waren jedes Mal Antworten zwischen den beiden Test-Fenstern, die zu spät kamen (zweimal beim Admin-Konto, einmal bei der Direktverbindung nach 4,6 statt höchstens 4,5 Sekunden) – dieselbe Wackel-Stelle wie in früheren Versionen. Zum Vergleich lief 0.15.3 einmal unter denselben Bedingungen; dort kamen diese Antworten rechtzeitig. Eine einzelne Stichprobe beweist in keine Richtung etwas. Das Intro ist zu diesem Zeitpunkt seit Minuten beendet.
  - Wegen des neuen Startbildschirms zusätzlich: PC-Version (`tests/desktop.js`) 8 von 8, Windows-Launcher (`tests/launcher.js`) 47 von 47, Maus/Esc mit echten Tasten (`tests/maus.js`) 17 von 17.

**Nicht geprüft**
- **Echte Handys und Grafikkarten.** Getestet wurde in einem Test-Browser mit Software-3D. Wie flüssig das Intro auf einem schwachen Handy läuft, ist nicht gemessen. Bei wenig Leistung senkt das Spiel wie im Spiel selbst die Auflösung; bei „Grafik: schnell“ entfällt die Spiegelung.
- **Ton nicht angehört** (keine Lautsprecher). Geprüft wurden nur Lautstärke, Übersteuern und der Zeitpunkt.
- Die Vorschau-Bilder sind mit angehaltener Uhr aufgenommen; Ruckler im echten Ablauf zeigen sie nicht.

## 0.15.3-beta – Ton-Aussetzer im Zombie-Modus (Windows)

**„Windows und bisher nur in Zombies“** (Rückmeldung von Kaliber96 zu den Ton-Aussetzern)
- **Gemessene Ursache: Im Zombie-Modus muss die Tonausgabe viel mehr rechnen als in anderen Modi.** Aufgenommen wurden 30 Sekunden Zombies (Runde mit vielen Zombies, Dauerfeuer) und 30 Sekunden Deathmatch. Danach wurden alle Geräusche ohne Lautsprecher nachgerechnet. Auf dem (langsamen) Testrechner brauchte die Tonausgabe:
  - Zombies: rund 111–115 % der Spielzeit, also mehr als in Echtzeit möglich.
  - Deathmatch: rund 55 %.
  - Ohne Geräusche: rund 15 %.

  Ist die Tonausgabe zu langsam, entstehen Lücken und Knacken.
- **Der größte Einzelposten waren die Zombie-Stimmen.** Jeder Laut (Stöhnen, Angriff, Schrei, Sterbelaut …) wurde aus über 20 Tonbausteinen neu zusammengebaut (Oszillatoren, Rauschen, Filter).
- **Behoben:**
  - **Zombie-Stimmen** werden jetzt einmal im Hintergrund vorberechnet, je Art in 3 Varianten (wie schon die Schussgeräusche). Danach werden sie nur noch abgespielt, mit 1 bis 2 Bausteinen statt über 20. Die häufigen Laute werden beim Start des Zombie-Modus vorberechnet, seltene beim ersten Mal (bis dahin klingen sie wie bisher). Damit es nicht eintönig wird, spielt jede Wiedergabe leicht höher oder tiefer ab.
  - **Zuschlag-Geräusch** (Zombie trifft): höchstens alle 0,07 Sekunden. Bisher gab es bei vielen Zombies Dutzende pro Sekunde.
  - **Unter Windows** wünscht sich das Spiel einen größeren Tonpuffer: 40 ms statt der kleinsten Stufe (rund 10 ms). Kurze Rechenspitzen führen so nicht gleich zu einer hörbaren Lücke. Der Ton kommt dadurch etwa 0,03 Sekunden später. Auf anderen Systemen bleibt alles wie bisher.
- **Nachgemessen** auf derselben Zombie-Aufnahme, dreimal abwechselnd mit 0.15.2:
  - Durchschnitt: vorher 114–115 %, nachher 90–98 % (rund 20 % weniger). Ein dritter Lauf mit 0.15.2 ergab 139 %, lief aber gleichzeitig mit einem anderen Test und zählt deshalb nicht.
  - Spitzen (die 5 % schwersten Zehntelsekunden): vorher 249–273 %, nachher 162–188 % (rund ein Drittel weniger).
  - Der Mindestabstand beim Zuschlag-Geräusch steckt nicht in diesen Zahlen. In der Aufnahme fielen dadurch 35 von 132 Zuschlägen weg.

**Tests**
- `tests/zombies.js`, 5 neue Prüfungen:
  - Die häufigen Zombie-Laute sind kurz nach dem Start vorberechnet, hörbar und übersteuern nicht.
  - Eine vorberechnete Stimme braucht 1–2 Tonbausteine statt über 20.
  - Fehlt eine Stimme im Vorrat, erklingt sie sofort direkt und wird nachberechnet.
  - Vorberechnete und direkt gerechnete Stimme sind ähnlich laut und lang.
  - Fünf Zuschläge auf einmal ergeben nur ein Geräusch; der Windows-Tonpuffer wird nur unter Windows gewünscht.
- **Ergebnisse:** Gesamtlauf (`npm test`, alle 11 Testdateien): 477 Prüfungen bestanden, 1 fehlgeschlagen. Die fehlgeschlagene Prüfung gehört zum Online-Test (Admin-Unterschrift) und hat nichts mit Ton zu tun: Eine Antwort des Vermittlungsdienstes kam nicht innerhalb von 15 Sekunden. Einzeln wiederholt bestand `tests/online.js` vollständig (60 von 60). Launcher-Test (`tests/launcher.js`): 47 bestanden.
- Keine Gegenprobe mit 0.15.2 für die neuen Prüfungen: Dort gibt es den Stimmen-Vorrat noch nicht, die Prüfungen können dort nicht laufen.

**Nicht geprüft**
- **Echtes Windows und echtes Hören.** Hier gibt es weder Windows noch Lautsprecher. Ob die Aussetzer bei Kaliber96 damit weg sind, ist nicht bewiesen. Gemessen wurde die Rechenlast der Tonausgabe auf einem langsamen Linux-Testrechner; ein normaler Windows-PC ist vermutlich deutlich schneller.
- **Ob Windows den 40-ms-Puffer wirklich so umsetzt.** Das entscheidet der Browser beziehungsweise der Launcher. Hier ließ sich nur prüfen, dass das Spiel ihn anfordert.
- **Ob die vorberechneten Stimmen genauso gruselig klingen.** Sie sind mit demselben Klangaufbau gerechnet, aber mit halber Abtastrate. Lautstärke und Länge wurden verglichen, nicht der Klang.
- Die Messwerte schwanken auf dem Testrechner von Lauf zu Lauf um bis zu ±10 %.

## 0.15.2-beta – Aussetzer beim Ton

**„Aussetzer beim Sound“** (Meldung von Kaliber96; Modus und Gerät nicht genannt)
- **Gemessene Ursache 1: Die Musik setzte aus, sobald das Spiel kurz hing.** Sie wurde nur 0,14 Sekunden im Voraus eingeplant. Rechnet das Spiel länger an einem Stück, fehlten Takte oder sie kamen verspätet und geballt. Gemessen im Test-Browser:
  - Match-Start: 1 bis 4 Sekunden Hänger → Musik genauso lange stumm (bei jedem Match).
  - Shop öffnen: rund 3 Sekunden. Reiter wechseln, Inventar, Kiste öffnen: 0,3 bis 0,7 Sekunden → Musik stolpert.
  - Erster Abschuss im Match (siehe 0.15.0): rund 0,1 bis 0,4 Sekunden.
  - Bei sehr niedriger Bildrate (8 Bilder pro Sekunde) kam vereinzelt ein Takt zu spät (1 in 20 Sekunden).
- **Behoben:** Die Musik wird jetzt 0,6 Sekunden im Voraus eingeplant, vor den bekannten langen Hängern (Match-Aufbau, Shop, Arsenal, Kiste, Reiterwechsel) 1,5 bis 5 Sekunden. Die Tonausgabe läuft unabhängig vom Spiel weiter, deshalb spielt die Musik über den Hänger hinweg. Nachgemessen auf demselben Rundgang: vorher 4 Lücken (0,5 bis 1,1 s) und 3 verspätete Takte, danach keine Lücke und kein verspäteter Takt.
- Nebenwirkung: Die Musik wechselt bis zu 0,6 Sekunden später zwischen ruhig und Kampf, nach einem Match-Start bis zu 5 Sekunden später zum Stück der Karte.
- **Mögliche Ursache 2 (vorsorglich behoben, nicht gemessen): Der Ton blieb stumm, wenn das Gerät die Tonausgabe angehalten hatte** (Anruf, Sprachassistent, App-Wechsel, anderes Ausgabegerät) – bis zur nächsten Taste oder Berührung. Jetzt versucht das Spiel von selbst, den Ton wieder zu starten, sobald ein Geräusch ansteht oder die Musik weiterlaufen soll (höchstens einmal pro Sekunde, nur wenn das Spiel sichtbar ist). Ob ein iPhone das ohne Berührung zulässt, entscheidet das iPhone.
- **Gemessen, aber nicht geändert: der Lautstärke-Begrenzer.** Bei eigenem Dauerfeuer (10 Schüsse pro Sekunde) drückt er alles andere um 7 bis 9 dB leiser (92 % der Zeit), bei Einzelschüssen kurz um 6 bis 8 dB. Das ist so gebaut, damit nichts übersteuert – es kann sich aber anfühlen, als würden Musik und andere Geräusche beim Schießen „wegbleiben“. Ohne es hören zu können, wurde am Klang nichts verstellt.
- Die Hänger selbst (Bild steht kurz) sind nicht behoben – nur ihre Wirkung auf die Musik.

**Tests**
- `tests/run.js`, neuer Abschnitt 6 (7 Prüfungen): Musik gleichmäßig im Menü; künstlicher Hänger von 0,45 s; Shop öffnen; Match-Start – jeweils kein fehlender und kein verspäteter Takt; angehaltene Tonausgabe startet von selbst wieder (mit Musik und ohne).
- **Gegenprobe mit 0.15.1:** 5 dieser 7 Prüfungen fallen dort durch (Lücken von 0,48 s, 2,55 s und 0,89 s; Tonausgabe bleibt angehalten).
- **Ergebnisse:** Gesamtlauf (`npm test`, alle 11 Testdateien): 486 Prüfungen bestanden, keine fehlgeschlagen. Launcher-Test (`tests/launcher.js`): 47 bestanden.

**Nicht geprüft**
- **Ob das die Aussetzer sind, die Kaliber96 hört.** Es ist nicht bekannt, ob Musik oder Geräusche aussetzen, in welchem Modus und auf welchem Gerät. Gefunden und behoben wurde, was sich messen ließ.
- **Echte Geräte und echtes Hören.** Der Test-Browser hat keine Lautsprecher; gemessen wurde, wann welcher Ton eingeplant wird, nicht, was aus dem Lautsprecher kommt. Aussetzer durch ein überlastetes Handy (Knacken, Lücken in allen Tönen) lassen sich hier nicht nachstellen – der Test-Browser meldete keine.
- Das Aufwecken des Tons auf einem echten iPhone nach Anruf oder App-Wechsel.
- Die Begrenzung für Zombie-Geräusche aus 0.14.2 lässt absichtlich Laute weg, wenn zu viele gleichzeitig kämen. Falls die Aussetzer nur im Zombie-Modus auftreten und erst seit 0.14.2, wäre das die Stelle.

## 0.15.1-beta und Windows-Launcher 1.0.1 – Update im Windows-Launcher

**„Im Launcher kann man nicht updaten“ – gemeint war der Windows-Launcher** (Meldung von Kaliber96)
- **Gefundener Fehler (im Test nachgestellt, mit dem veröffentlichten Launcher 1.0.0):**
  - Der Launcher 1.0.0 sucht nur beim Start nach Updates – und nach einem Spiel nur dann, wenn die letzte Suche über 10 Minuten her ist.
  - Das Spiel sagte bei einer neuen Version aber: „Bitte schließe das Spiel und starte es neu – der Launcher lädt die neue Version.“ Wer das tat, landete im Launcher, und der tat nichts: alte Version, Anzeige „aktuell“. Man musste den kleinen Knopf „Nach Updates suchen“ ganz unten finden oder den Launcher ganz schließen.
  - Der Knopf „Jetzt aktualisieren“ im Spiel konnte im Launcher gar nichts auslösen.
  - Blieb der Launcher tagelang offen, suchte er nie von selbst.
- **Launcher 1.0.1:**
  - Nach jedem Spiel sucht der Launcher von selbst nach Updates.
  - „Jetzt aktualisieren“ im Spiel funktioniert: Das Spiel schließt sich, der Launcher lädt die neue Version, das Spiel startet von selbst wieder. Gibt es nichts Neues, bleibt man im Launcher (kein endloses Neustarten).
  - Bleibt der Launcher lange offen, sucht er, sobald sein Fenster wieder nach vorn kommt (frühestens 10 Minuten nach der letzten Suche).
  - Scheitert ein Update, steht jetzt der Grund dabei, z. B. „Update fehlgeschlagen … (Prüfsumme stimmt nicht: index.html)“ oder „(Zeitüberschreitung)“.
  - Vorsorglich: Kann Windows eine frisch geladene Datei kurz nicht umbenennen (Virenscanner oder Suchindex halten sie fest), versucht es der Launcher bis zu 3 Sekunden lang erneut, statt das Update sofort zu verwerfen. Ob das auf einem echten Windows-PC je der Grund war, ist nicht bekannt.
- **Spiel 0.15.1-beta:** Im Launcher 1.0.0 (ohne die neue Funktion) sagt das Spiel jetzt, was dort wirklich hilft: „Schließe das Spiel. Klicke dann im Launcher ganz unten auf ‚Nach Updates suchen‘ und starte das Spiel danach neu.“ (auch auf Englisch).
- **So kommt der neue Launcher an:** Der Launcher 1.0.0 zeigt nach der nächsten Update-Suche „Eine neue Version des Launchers (1.0.1) ist da“ mit dem Knopf „Zur Website“. Dort die neue Datei laden und installieren (über die alte Installation, der Spielstand bleibt). Das Spiel selbst holt sich der alte Launcher weiterhin bei jedem Start.

**Tests**
- `tests/launcher.js`: 10 neue Prüfungen (jetzt 47). Neuer Abschnitt 10: neue Version erscheint während des Spielens → nach „Spiel beenden“ kommt sie ohne Knopfdruck; „Jetzt aktualisieren“ im Spiel schließt, lädt und startet neu mit der neuen Fassung, Spielstand bleibt; nichts Neues → man bleibt im Launcher; lange offen → Suche, sobald das Fenster nach vorn kommt. Dazu: Fehlergrund wird angezeigt; Hinweistext im Spiel ohne Update-Befehl.
- **Gegenprobe:** Dieselben Prüfungen gegen den veröffentlichten Launcher 1.0.0 – die drei Kernprüfungen aus Abschnitt 10 fallen dort durch (Version bleibt alt, kein Neustart, keine Suche). Damit ist der Fehler nachgestellt.
- Der fertig gepackte Launcher 1.0.1 (so, wie er im Installationsprogramm steckt) besteht alle 47 Prüfungen – unter Linux.
- **Ergebnisse:** Launcher-Test (`tests/launcher.js`): 47 bestanden, keine fehlgeschlagen – einmal mit dem Quellstand, einmal mit dem fertig gepackten Launcher. Gesamtlauf des Spiels (`npm test`, alle 11 Testdateien): 479 bestanden, keine fehlgeschlagen (an der Tempo-Prüfung wieder ein einzelner Hänger, 501 ms, getrennt gezählt).

**Nicht geprüft**
- **Echtes Windows.** Der Launcher wurde unter Linux getestet (derselbe Programmcode, anderes Betriebssystem). Das Installationsprogramm und das Verhalten auf einem Windows-PC konnten nicht geprüft werden; ein Versuch mit einer Windows-Nachbildung (Wine) startete in dieser Umgebung nicht.
- Ob genau dieser Fehler das war, was Kaliber96 gesehen hat. Er passt zur Meldung, aber es ist nicht bekannt, was im Launcher angezeigt wurde. Sollte dort „Update fehlgeschlagen“ gestanden haben, zeigt 1.0.1 jetzt den Grund.
- Installation von 1.0.1 über 1.0.0 (gleicher Ordner, gleicher Spielstand-Ordner laut Installationsskript) – nicht ausgeführt.

## 0.15.0-beta – Titan-Kiste, fünf neue Skins und fünf neue Waffenskins

**Neu: Titan-Kiste** (Wunsch von Kaliber96: „eine teure Kiste mit krassem Loot“)
- Zu kaufen im Shop in einem eigenen Abschnitt: **250 Juwelen** oder **60.000 Münzen**. Zum Vergleich: Die Mega-Kiste kostet 80 Juwelen.
- **Ein legendäres Teil ist sicher.** Zuerst eines der Teile, die es nur in dieser Kiste gibt. Hat man die schon, ein anderes legendäres. Hat man alle legendären, entfällt es.
- Sonst nur seltene, epische und legendäre Teile (keine gewöhnlichen und ungewöhnlichen), dazu immer 20 bis 45 Juwelen, mehr Münzen und mehr Pass-Punkte als in der Mega-Kiste.
- Gemessen an 300 Würfen mit frischem Konto: im Schnitt 5,7 Teile pro Kiste. Je mehr man schon besitzt, desto mehr wird zu Münzen und Pass-Punkten.
- Eigenes 3D-Modell: dunkler Stahl mit Goldbeschlägen, leuchtenden Eckstäben und einem Edelstein auf dem Deckel. Sie öffnet sich mit der Ankündigung für legendäre Kisten.
- Eine gelagerte Titan-Kiste wird über den Knopf „Kisten“ zuerst geöffnet.

**Neu: 5 Skins, die es nur in der Titan-Kiste gibt** (alle bewegt)
- **Plasmakern** (legendär): zwei Energieringe drehen sich um den Körper, Plasmakugeln kreisen, die Oberfläche fließt und pulsiert.
- **Drachenglut** (legendär): glühende Schuppen, Hörner, Flügel und Schwanz, die Glut pulsiert.
- **Schwarzes Loch** (legendär): leuchtende Scheibe um den Körper, kreisende Gesteinsbrocken, die Oberfläche strömt.
- **Titan** (legendär): schwere Panzerplatten mit Gold, Krone mit Edelstein, das Leuchten pulsiert langsam.
- **Hochspannung** (episch): zwei Spulen, zwischen denen ein Lichtbogen springt, die Blitze auf dem Körper flackern.

**Neu: 5 Waffenskins, die es nur in der Titan-Kiste gibt** (alle bewegt)
- **Plasmastrom**, **Drachenschuppe**, **Singularität**, **Titanguss** (legendär) und **Starkstrom** (episch). Muster fließt, pulsiert, strömt oder flackert; drei haben Anbauteile (Krallen, Edelstein, Diamant).

**Regeln**
- Die zehn Titan-Teile gibt es nicht im Tagesshop, nicht in anderen Kisten und nicht als Geschenk. Im Shop kann man sie antippen und anprobieren; dort steht „Nur aus der Titan-Kiste“.
- Der Abschnitt zeigt „Du hast x von 10“.
- Englisch: Abschnitt und alle neuen Namen sind übersetzt.
- Bots können die neuen Skins tragen (wie alle anderen Skins auch).

**Tests**
- `tests/belohnung.js`, neuer Abschnitt 22 (22 Prüfungen): Preise; zehn eigene Teile; in 300 Titan-Kisten steckt jedes Mal ein legendäres Teil, das es nur dort gibt, und Juwelen; nichts Gewöhnliches, nichts doppelt; 1.200 Würfe anderer Kisten geben nie ein Titan-Teil; Verhalten, wenn man schon alles hat; nicht im Tagesshop (Stand des Testtages), nicht als Geschenk; Shop-Abschnitt; Anprobieren ohne Kaufmöglichkeit; Kauf mit Münzen und mit Juwelen zieht den richtigen Betrag ab; zu wenig Geld sperrt die Knöpfe; Kiste lässt sich bis zur Übersicht durchtippen; gelagerte Titan-Kiste; Englisch.
- `tests/skins.js`: alle 44 Skins und 37 Waffenskins werden gebaut (auch auf Grafikstufe „Schnell“); 4 neue Prüfungen, dass sich Oberfläche und Anbauteile der fünf neuen Skins und die fünf neuen Waffenskins wirklich verändern.
- Angesehen (Bildschirmfotos aus dem Test-Browser): alle zehn Teile im Ausstellungsraum, Shop-Abschnitt im Handy-Querformat, Kauf, Kiste, Übersicht „Deine Beute“, drei Waffenskins im laufenden Match.
- **Tempo-Prüfung in `tests/run.js` angepasst.** Sie fiel im ersten Gesamtlauf durch (Tempo 0,88 statt 1). Nachgemessen: Beim ersten Abschuss im Match bereitet die Grafik einen Effekt zum ersten Mal vor. Im Test (Grafik ohne Grafikkarte, CPU künstlich 4- bis 8-fach gebremst) dauert dieses eine Bild rund eine halbe Sekunde, und das Spiel rechnet je Bild höchstens 132 ms nach. Die Version 0.14.2 zeigt im selben Versuch dieselben Hänger (6 Sitzungen: 2 Hänger alt, 3 neu, jeweils um den ersten Abschuss). Die Prüfung misst das Tempo jetzt ohne den Überhang solcher Einzelbilder und zählt sie getrennt (höchstens 2 je Messfenster).
- **Ergebnisse:** Gesamtlauf (`npm test`, alle 11 Testdateien): 479 Prüfungen bestanden, keine fehlgeschlagen. In diesem Lauf trat an der Tempo-Prüfung ein Hänger auf (8-fache Bremse: Tempo roh 0,92, ohne den Hänger 1,00). Launcher-Test (`tests/launcher.js`): 37 bestanden. Der erste Gesamtlauf vor der Anpassung der Tempo-Prüfung brach an genau dieser Prüfung ab.

**Nicht geprüft**
- Echte Handys: Aussehen und Flüssigkeit der neuen Skins wurden nur im Test-Browser am PC angesehen. Ob sie auf einem älteren Handy ruckeln, ist offen.
- Ob Preis und Beute „richtig“ sind, ist Geschmackssache und nicht messbar – die Zahlen stehen oben und lassen sich leicht ändern.
- Der Tagesshop wechselt täglich nach Datum; geprüft wurde der Stand des Testtages. Die Regel selbst (Titan-Teile werden gar nicht erst in die Auswahl genommen) gilt für jeden Tag.
- Der kurze Hänger beim ersten Abschuss wurde nur gemessen, nicht behoben. Auf echten Geräten mit Grafikkarte ist er vermutlich viel kürzer – gemessen ist das nicht.
- Windows-Launcher: nicht neu gebaut.

## 0.14.2-beta – Updates im Launcher sichtbar und zuverlässiger, Ton im Zombie-Modus entlastet

**Launcher (Website und Handy-App): „Im Launcher kann man nicht updaten“** (Meldung von Kaliber96)
- **Gefundene Schwachstellen:**
  - Auf der Website und in der Handy-App gab es keinen Knopf und keine Anzeige für Updates (nur der Windows-Launcher hatte „Nach Updates suchen“). Man konnte also weder nachsehen noch ein Update anstoßen.
  - Die Handy-App bleibt oft tagelang im Hintergrund offen. Dann wurde gar nicht nachgesehen, ob es etwas Neues gibt.
  - Bei langsamem Netz bekam das Netz nur 4 Sekunden. War die neue Spieldatei (rund 0,6 MB Übertragung) bis dahin nicht komplett da, startete die alte Fassung. Nachgestellt im Test: Spieldatei braucht 6 Sekunden → alte Fassung.
- **Neu: Knopf „Nach Updates suchen“** unten auf der Launcher-Seite, daneben „Zuletzt geprüft: Uhrzeit“.
- **Neu: Anzeige bei jedem Spiel:** „Suche nach Updates …“, „Aktualisiere auf Version … 40 %“ mit Balken, danach „gerade aktualisiert“ oder „aktuell“. Ohne Netz: „keine Verbindung“.
- Während ein Update geladen wird, ist „Spielen“ kurz gesperrt, damit nicht versehentlich die alte Fassung startet. Kommt 40 Sekunden lang kein Fortschritt, wird der Knopf wieder freigegeben.
- **Von selbst:** Die Seite sieht beim Öffnen nach und immer dann, wenn die App aus dem Hintergrund zurückkommt (höchstens einmal pro Minute).
- **Langsames Netz:** Erkennt der Offline-Speicher, dass auf der Website eine andere Fassung liegt als die gespeicherte, wartet er jetzt bis zu 20 Sekunden auf das vollständige Laden statt nach 4 Sekunden die alte Fassung zu nehmen. Ist nichts neu oder antwortet der Server gar nicht, bleibt es bei 4 Sekunden.
- Der Knopf „Jetzt aktualisieren“ im Spiel (seit 0.14.1) wartet jetzt wirklich auf die neue Datei (höchstens 60 Sekunden), statt mehrere Abrufe gleichzeitig zu starten.
- Das Auffrischen im Hintergrund wird zu Ende gebracht, auch wenn die Seite ihre Antwort schon hat. Hängende Abrufe werden nach 20 Sekunden ohne Antwort abgebrochen.
- Grenze: Diese Verbesserungen kommen mit diesem Update selbst an. Wer jetzt festhängt, muss die App einmal ganz schließen und bei gutem Netz neu öffnen.
- Der Windows-Launcher ist unverändert (er hat seinen Knopf „Nach Updates suchen“ schon).

**Ton: „Der Sound bugt manchmal“** (Meldung von Kaliber96)
- **Gemessene Ursache im Zombie-Modus:** Seit 0.14.0 liefen im Gedränge (Runde 10, 17 Zombies) doppelt so viele Geräusche gleichzeitig wie vorher: bis zu 39 statt 18, im Schnitt 56 statt 29 neue Töne pro Sekunde. Das kann die Tonausgabe überlasten (Knacken, Aussetzer), vor allem auf Handys.
- **Neu: Begrenzung für Zombie- und Umgebungsgeräusche.** Es spielen nur noch so viele gleichzeitig, wie gut zu hören sind. Wichtige Laute (Zombie stirbt, Koloss brüllt, Zünder zischt, Donner) kommen immer durch. Schüsse, Treffer und alle Spielgeräusche sind nicht begrenzt.
- Angriffs- und Schmerzlaute nur noch von Zombies in der Nähe, Stampfen des Kolosses seltener, Feuertonnen knistern halb so oft.
- **Gemessen danach:** bis zu 28 Töne gleichzeitig (vorher 39), 40 neue Töne pro Sekunde (vorher 56), ein Drittel weniger Arbeit für die Tonausgabe.

**Tests**
- `tests/website.js`, neuer Abschnitt 5b (12 Prüfungen): Knopf und „aktuell“ sind da; Suche ohne neue Fassung; Knopfdruck bei neuer Fassung zeigt „Aktualisiere …“ mit Balken und sperrt „Spielen“; Fortschritt steigt; danach „gerade aktualisiert“ und das Spiel startet neu; langsames Netz (6 Sekunden) liefert die neue Fassung; der Update-Knopf im Spiel wartet auf die neue Datei; hängender Server → gespeicherte Fassung nach wenigen Sekunden; Rückkehr aus dem Hintergrund lädt das Update von selbst; Suche ohne Netz meldet „keine Verbindung“.
- Gegenprobe mit der alten Fassung (0.14.1) im selben Ablauf: Bei 6 Sekunden Ladezeit startete dort die alte Spielversion, mit der neuen Fassung die neue.
- Beim Testen gefunden und behoben: (1) Nach einem Funkloch blieb ein Update „bei 100 %“ hängen, weil ein hängender Abruf die alte Fassung am Leben hielt. (2) Eine verspätete Fortschrittsmeldung sperrte „Spielen“ für 40 Sekunden. (3) Die Suche ohne Netz meldete „aktuell“.
- `tests/zombies.js`: 3 neue Prüfungen zur Ton-Begrenzung (von 10 gleichzeitigen Angriffslauten spielen 2; wichtige Laute kommen durch; danach ist wieder Platz).
- **Ergebnisse:** Gesamtlauf (`npm test`, alle 11 Testdateien): 450 Prüfungen bestanden, keine fehlgeschlagen – auch der Online-Test (60), der beim letzten Mal wackelig war, lief in diesem Lauf sauber durch. Launcher-Test (Windows-Launcher, 37 Prüfungen) bestanden. Ton-Messung in Zombie-Runde 10 über 30 Sekunden: 40,3 neue Töne pro Sekunde, höchstens 28 gleichzeitig.

**Nicht geprüft**
- **Echtes iPhone und echtes Android.** Alles wurde im Test-Browser am PC geprüft. Ob die iPhone-App (Safari) das Update im Hintergrund genauso lädt und die Anzeige genauso zeigt, muss sich auf dem Gerät zeigen.
- Ob die gefundenen Schwachstellen genau das sind, was Kaliber96 gesehen hat – es ist nicht bekannt, was auf dem Gerät angezeigt wurde.
- Ob die Ton-Begrenzung den gemeldeten Tonfehler behebt: Es ist nicht bekannt, in welchem Modus und wie er auftritt. Gemessen wurde die Last, nicht das Knacken selbst.
- Windows-Launcher: nicht neu gebaut und nicht verändert.

## 0.14.1-beta – Online: Das Spiel merkt selbst, wenn ein Update fehlt

**Anlass:** Kaliber96 (iPhone) konnte nach den beiden Updates vom selben Tag nicht online mit einem Freund (Android) spielen, obwohl es vorher zusammen ging.
- **Wahrscheinliche Ursache (nicht auf den Geräten nachgeprüft):** Online geht nur, wenn beide genau dieselbe Version haben. Nach einem Update kann ein Gerät aber noch die alte Fassung zeigen – wenn das Spiel noch offen war, oder wenn es bei langsamem Netz aus dem Offline-Speicher kam (die Seite wartet höchstens 4 Sekunden aufs Netz). Bisher gab es dann nur eine kurze Meldung „Andere Spielversion“, und man musste selbst darauf kommen, das Spiel zu schließen und neu zu öffnen.
- **Neu: Das Spiel prüft selbst, ob es eine neuere Version gibt** – kurz nach dem Start und wenn man „Online“ öffnet. Gibt es eine, erscheint oben ein Hinweis mit dem Knopf **„Jetzt aktualisieren“**. Das Spiel lädt dann die neue Fassung vollständig und startet damit neu. Spielstand, Coins und Einstellungen bleiben erhalten.
- **Keine Lobby mit alter Version:** Wer „Lobby erstellen“ oder „Beitreten“ drückt, während ein Update bekannt ist, bekommt zuerst den Hinweis. Mit „Später“ kann man trotzdem weitermachen.
- **In der Lobby:** Haben Gastgeber und Gast verschiedene Versionen, bekommt derjenige mit der **älteren** Version zusätzlich zur Meldung den Knopf „Jetzt aktualisieren“.
- Lässt sich das Update nicht laden (kein Netz), sagt das Spiel das klar und läuft weiter.
- Die Meldungen dazu gibt es jetzt auch auf Englisch.
- Grenze: Der Hinweis kommt erst bei Geräten an, die diese Version schon haben. Wer noch 0.14.0 oder älter offen hat, sieht einmal noch die alte Meldung und muss das Spiel einmal ganz schließen und neu öffnen.
- Im Windows-Launcher ändert sich nichts: Dort lädt weiterhin der Launcher die Updates.

**Tests**
- Neu in `tests/online.js` (Abschnitt 14 und 14b): Der Versionsvergleich rechnet richtig (auch 0.9.9 < 0.10.0); bei neuerer Version auf der Website erscheint der Hinweis von selbst; „Lobby erstellen“ zeigt erst den Hinweis und erstellt keine Lobby; „Später“ lässt weiterspielen; „Jetzt aktualisieren“ lädt die neue Fassung und startet das Spiel damit neu; danach kein Hinweis mehr; bei gleicher Version kein Hinweis; nicht ladbares Update gibt eine klare Meldung; in der Lobby bekommt nur die ältere Seite den Knopf.
- Beim Testen gefunden und behoben: Die Prüfung „ist die geladene Datei wirklich neuer?“ erkannte zuerst ihre eigene Programmzeile als Versionsnummer und hätte immer sofort neu geladen.
- **Ergebnisse:** Im Gesamtlauf (`npm test`) bestanden die ersten 9 Testdateien komplett (362 Prüfungen). Launcher-Test (37) bestanden. Der Online-Test (60 Prüfungen, davon 10 neue) war an diesem Tag auf dem Testrechner wackelig: In fünf von sieben Läufen fielen Prüfungen aus – viermal eine einzelne (jedes Mal eine andere), einmal sechs zusammenhängende im Admin-Teil. Immer kam eine Antwort zwischen den beiden Test-Browsern nicht rechtzeitig an (Freundes- und Admin-Anfragen); keine der neuen Prüfungen war betroffen. Zwei Läufe hintereinander bestanden vollständig (60 von 60). Gegenprobe: Die ältere Version 0.13.6 zeigte am selben Rechner dasselbe Bild (zwei Läufe bestanden, im dritten fiel eine Admin-Prüfung aus) – es liegt also sehr wahrscheinlich am ausgelasteten Testrechner, nicht an diesem Update. Zombies online (12) bestanden. Der echte Online-Dienst (`test:dienst`, 15 Prüfungen: Freundesanfrage, Lobby per Code, Match) lief mit 0.14.1 fehlerfrei.

**Nicht geprüft**
- Auf echten Handys (iPhone und Android): Getestet wurde im Test-Browser am PC. Ob der Knopf auf dem iPhone als Startbildschirm-App genauso zuverlässig neu lädt, muss sich auf den Geräten zeigen.
- Ob der Versionsunterschied wirklich der Grund für das gemeldete Problem war. Der echte Online-Dienst wurde direkt danach mit zwei Browsern geprüft (Lobby, Beitritt, Match) und lief.
- Zwei Geräte in verschiedenen Netzen (z. B. beide im Mobilfunk) lassen sich von hier aus nicht prüfen.

## 0.14.0-beta – Zombie-Modus: neue Zombies, neue Geräusche, eingerichtete Karte

**Zombies: viel mehr Details** (Wunsch von Kaliber96)
- Alle vier Arten haben ein neues Modell: zusammengeschweißte Rostplatten mit Nieten, ein aufgerissenes Loch im Bauch mit glühendem Kern und heraushängenden Kabeln, Kiefer mit Zähnen, Krallen, verbogene Antenne.
- **Schlurfer:** schiefer Schwebesockel mit losen Kabeln. **Krabbler:** läuft jetzt auf sechs Spinnenbeinen und hat viele kleine Augen. **Koloss:** Hörner, Hauer, glühender Schlund, Schulterplatten und zwei rauchende Schlote. **Zünder:** drei grün leuchtende Giftkanister mit Schläuchen und ein Warnzeichen im Gesicht.
- Jede Art gibt es in vier Varianten (anderes Gesicht: Schlitzaugen, tote Augen, Ringauge, Balkenauge).
- Angeschlagene Zombies (unter 45 % Leben) verlieren einen Unterarm, sprühen Funken, rauchen und hinken.

**Zombies: neue Geräusche**
- Fauchen beim Angriff, Schrei beim Losrennen, kurzer Schmerzlaut bei Treffern, Röcheln beim Umfallen, Scharren beim Aufstehen aus dem Boden.
- Eigene Laute je Art: Der Koloss brüllt beim Erscheinen und stampft hörbar, Krabbler klackern, Zünder ticken und zischen vor der Explosion. Ab und zu knistert und stottert eine kaputte Stimme.
- Umgebung: Wind, knarrendes Blech, Tropfen, Krähen (draußen), knisternde Feuertonnen, brummende Generatoren und Donner nach dem Wetterleuchten.
- Die Laute hängen an dem, was man sieht (Angriff, Treffer, Schritte). Gastgeber und Gäste hören deshalb dasselbe, ohne dass mehr Daten übers Netz gehen.

**Karte Blechbunker: jeder Bereich sieht jetzt nach etwas aus**
- Bisher sahen alle 14 Bereiche gleich aus (Mauern, Kisten, Säulen). Jetzt hat jeder Bereich eigene Möbel, einen eigenen Boden und passende Kleinteile an den Wänden:
  - Zentrale: Kartentisch mit Lampe, Funkpult, Bildschirme. Lager: Regale, Fässer. Kantine: Esstische mit Bänken, Herd, Kühlschränke, Fliesenboden. Halle: Pressen, Schrotthaufen. Schlafsaal: Stockbetten, Spinde, Dielenboden.
  - Werkstatt: Werkbänke mit Schraubstock, Werkzeugwände, Gasflaschen. Garage: Autowracks, Reifenstapel, Stellplatz-Linien. Kraftwerk: Generator und zwei Spulen-Trafos, die bei Strom Funken sprühen.
  - Friedhof: Kreuze, Särge, Kerzen. Innenhof: Brunnen, toter Baum, Heuballen, Karren, Pflaster. Dorf: Karren, Bänke. Labor: Labortisch mit leuchtenden Kolben und eine grün leuchtende Röhre mit einem Roboter darin. Tunnel: Schienen, Lore, Stützbalken mit Hängelampen.
- **Die Möbel stehen genau dort, wo vorher Kisten und Säulen standen**, mit derselben Grundfläche. Wege, Deckung und die Laufwege der Zombies sind unverändert.
- **Strom verändert die Karte:** Ohne Strom glimmen die Lampen nur schwach, an jeder Tür blinkt ein rotes Notlicht. Mit Strom fahren Wandlampen, Lichterketten, Bildschirme und Kontrollleuchten flackernd hoch, und die ganze Karte wird heller.
- Über jeder Tür hängt ein Schild mit dem Namen des Bereichs dahinter (auf Englisch mit englischen Namen; auch die Anzeige „Bereich“ ist jetzt übersetzt).
- Draußen: zwei Wachtürme mit kreisendem Suchscheinwerfer, ein Funkmast mit Blinklicht, tote Bäume. In einigen Bereichen brennt eine Feuertonne.
- Leistung: Die vielen neuen Teile werden zu wenigen großen Stücken zusammengefasst. Gemessen am Test-PC braucht die Karte in der einfachen Grafikstufe etwa 8 % mehr Zeichenaufrufe als vorher, in der vollen Stufe etwa gleich viele (dort ersetzen die neuen Möbel den bisherigen Zufalls-Kleinkram). Es sind aber mehr Dreiecke (einfach: etwa 100.000 statt 55.000; voll: etwa 150.000 statt 124.000).
- Eigene Gestaltung: Die Karte orientiert sich an dem, was zu solchen Zombie-Karten gehört (Strom, Bereiche mit Namen, Stimmung), kopiert aber keine Karte aus einem anderen Spiel.

**Tests**
- Neu in `tests/zombies.js`: 34 Möbel ersetzen Kisten und bleiben feste Hindernisse; alle Bereiche, Fenster und Stationen bleiben erreichbar; die Einrichtung wird in einfacher und in voller Grafik gebaut (viele Teile in höchstens 45 Stücken, 10 Böden, 38 Notlichter); ohne Strom sind die Lampen aus, mit Strom fahren sie hoch; alle 16 Zombie-Modelle (4 Arten × 4 Varianten) lassen sich bauen; alle 53 neuen Laut-Varianten erklingen ohne Fehler, hörbar und ohne Übersteuern; im Spielverlauf werden die neuen Laute wirklich ausgelöst.
- **Ergebnisse:** Im Gesamtlauf (`npm test`) bestanden die ersten 9 Testdateien komplett (363 Prüfungen, davon 36 im Zombie-Test). Im Online-Test schlug **eine** Prüfung fehl („Ohne gültige Unterschrift wird die Änderung abgelehnt“): Die erste Anfrage an den Online-Dienst bekam nach 15 Sekunden keine Antwort. Dadurch lief die letzte Datei (Zombies online) im Gesamtlauf nicht mehr. Beide Dateien wurden danach einzeln wiederholt und bestanden vollständig (Online: 50 Prüfungen, Zombies online: 12) – der Online-Dienst und die Admin-Prüfung sind in diesem Update nicht geändert. Zusammen 425 bestandene Prüfungen im Spiel. Launcher-Test (37) bestanden.
- Die neuen Zombies und alle 14 Bereiche wurden auf Bildern aus Spielersicht angesehen (Strom aus und an).

**Nicht geprüft**
- Wie die neuen Geräusche wirklich klingen: Ein Test kann nur messen, dass sie erklingen und nicht zu laut sind – ob sie gruselig und nicht nervig sind, musst du hören.
- Echte Handys und schwache Rechner: Die Karte hat mehr Dreiecke als vorher. Ob sie dort flüssig bleibt, ist nicht gemessen.
- Online mit echten Mitspielern: Die Laute und Lampen der Gäste folgen dem, was sie sehen; mit zwei echten Geräten wurde das nicht ausprobiert.
- Noch nicht gebaut: Fallen oder andere neue Spielregeln auf der Karte. Dieses Update ändert nur Aussehen und Klang.

## 0.13.6-beta – Glatterer Putz, erkennbare Neon-Wände

**Grafik: Durchsicht der Karten 11 bis 21** (Turmarena, Polarstation, Schrottplatz, Großstadt, Neon-Distrikt, Tempelruinen, Frostfestung, Vulkankrater, Atomsiedlung, Trainingshalle, Blechbunker). Von jeder Karte wurden sechs Bilder aus Spielersicht an verschiedenen Stellen angesehen.
- **Hauswände (Putz) auf allen Karten mit Häuschen und Türmen:** Aus der Nähe sahen sie grob und fleckig aus, wie eine verschwommene „Orangenhaut“. Ursache: eine kräftige, mittelgroße Körnung in der Farbe und in der Oberfläche, die aus der Nähe stark vergrößert wird. Jetzt ist der Putz glatt mit feiner Körnung und leichten, großen Farbunterschieden, wie echter Putz. Die Textur ist dafür doppelt so fein aufgelöst (Grafik „Hoch“: 1024 statt 512 Pixel; auf Handys 512 statt 256).
- **Neon-Karten (Neonkreuzung, Turmarena, Neon-Distrikt):** Die großen Wände waren fast reinschwarz und wirkten wie flache Klötze. Die Metallplatten sind jetzt etwas heller und spiegeln weniger; jede Platte hat schwach leuchtende Fugen und ein kleines Statuslämpchen. So erkennt man die Platten auch im Dunkeln, die Karte bleibt aber nachtdunkel.
- Angesehen und unverändert gelassen: Polarstation und Frostfestung (Eis), Tempelruinen (Stein), Vulkankrater (Fels mit Glut), Trainingshalle, Schrottplatz und Großstadt (Metallwände), Blechbunker (Zombie-Karte, absichtlich dunkel). Auch die früher notierte „wellige“ Säule auf dem Gletscher war auf den neuen Bildern nicht mehr auffällig.
- Wege, Deckung und Trefferflächen ändern sich nicht – nur das Aussehen.
- Ladezeit: Die feinere Putz-Textur braucht beim ersten Laden einer Karte mit Häuschen etwa 0,4 Sekunden mehr Rechenzeit (gemessen am Test-PC; auf schwachen Handys mehr). In der Grafikstufe „Schnell“ bleibt alles wie bisher.

**Tests**
- Alle automatischen Tests bestanden: 414 Prüfungen im Spiel, 37 im Launcher.
- Die neuen Wände wurden auf Vorher-/Nachher-Bildern aus Spielersicht angesehen (Hauswände aus der Nähe, Neon-Wände auf Turmarena und Neon-Distrikt).
- Nicht geprüft: echte Handys und schwache Rechner (Aussehen und die etwas längere Ladezeit), sowie wie die Neon-Lämpchen mit allen Grafikstufen wirken.

## 0.13.5-beta – 20 Tagesaufgaben

**Tagesaufgaben: 20 Aufgaben, jeden Tag andere** (Wunsch von Kaliber96)
- Bisher gab es im Blech-Pass 3 Tagesaufgaben aus nur 7 möglichen, und sie brachten nur Pass-Punkte.
- Jetzt gibt es **20 Aufgaben in drei Stufen**: 7 leichte, 7 mittlere und 6 schwere. Jeden Tag um 0 Uhr gibt es eine neue leichte, eine neue mittlere und eine neue schwere Aufgabe.
- **Sie kommen wieder:** Jede Aufgabe ist einmal pro Durchgang dran (leicht und mittel: alle 7 Tage, schwer: alle 6 Tage), die Reihenfolge wird jedes Mal neu gemischt. Spätestens nach 13 Tagen ist eine Aufgabe wieder da, nie an zwei Tagen hintereinander.
- **Verschiedene Belohnungen, passend zur Stufe:** zusätzlich zu den Pass-Punkten (250 / 350 / 500) gibt es Coins, Juwelen oder eine Blechkiste.
  - Leicht (z. B. „Spiele ein Match Gun Game“): 30–35 Coins oder 1 Juwel
  - Mittel (z. B. „Erledige 25 Gegner“, „Gewinne ein Team-Deathmatch“): 60–70 Coins, 2 Juwelen oder eine Blechkiste
  - Schwer (z. B. „Gewinne 3 Matches“, „Spiele ein Match online mit echten Mitspielern“): 120–130 Coins, 5 Juwelen, 60 Coins mit Blechkiste oder 100 Coins mit 3 Juwelen
- **Im Verhältnis:** Ein Online-Match bringt etwa 50 Coins, allein etwa 25. Alle drei Aufgaben eines Tages zusammen bringen etwa so viel wie vier Online-Matches – dafür braucht man meist fünf bis acht Matches.
- Die Aufgaben stehen im Blech-Pass mit Stufe, Fortschritt und Belohnung. Im Hauptmenü steht am Blech-Pass-Knopf, wie viele der drei heute geschafft sind. Am Matchende zeigt der Ergebnis-Bildschirm geschaffte Aufgaben mit ihrer Belohnung.
- Wer heute schon Aufgaben aus der alten Liste angefangen hatte: Sie werden beim ersten Start durch die neuen ersetzt; was heute schon gespielt wurde (z. B. Abschüsse), zählt weiter.
- Neu gezählt werden dafür: Matches und Siege je Spielart, gewonnene Runden in Klassik, Zombie-Abschüsse, Zombie-Partien mit mindestens 8 überstandenen Runden und Matches online mit echten Mitspielern.

**Tests**
- Neu in `tests/modi.js` (Abschnitt 19): Über 60 Wochen gerechnet gibt es jeden Tag genau eine Aufgabe pro Stufe, nie zweimal dasselbe Ziel, jede Aufgabe kommt dran und nach höchstens 13 Tagen wieder, keine an zwei Tagen hintereinander. Die Belohnung steigt mit der Stufe. Alte Aufgaben werden ersetzt, ohne den Tagesstand zu verlieren. Ein echtes Matchende (Deathmatch gewonnen) erfüllt genau die passenden Aufgaben, Juwel und Coins kommen an und stehen auf dem Ergebnis-Bildschirm. Eine Aufgabe mit Kiste legt die Kiste bereit. Anzeige im Blech-Pass und im Menü auf Deutsch und Englisch.
- Gegenprobe: Mit 0.13.4-beta läuft der neue Test nicht (die Aufgabenliste gibt es dort so nicht).
- **Ergebnisse:** `npm test` lief komplett durch: alle 11 Testdateien bestanden (413 Prüfungen, darunter die 20 neuen zu den Tagesaufgaben). Launcher-Test (37) bestanden. `test:dienst` und `test:maus` liefen nicht – der Online-Dienst, Maus und Zielen sind nicht geändert.

**Nicht geprüft**
- Der echte Tageswechsel um Mitternacht: Getestet wurde die Auswahl für 420 Tage im Voraus und der Ersatz der alten Aufgaben, nicht ein Spiel, das über Mitternacht offen bleibt.
- Ob sich die Belohnungen beim echten Spielen richtig anfühlen. Die Werte sind an den bisherigen Coins pro Match ausgerichtet – sag Bescheid, wenn es zu viel oder zu wenig ist.
- Online als Gast zählt „Spiele ein Match Klassik“ auch ein Online-Training mit (der Gast erfährt die Spielart nur als „Runden“).
- Echte Handys und Tablets.

## 0.13.4-beta – Klassik ohne Arsenal-Waffen

**Spielregel: Im Modus Klassik (Runden mit Perks) zählen die Waffen aus dem Arsenal nicht mehr** (Wunsch von Kaliber96)
- **Alle kämpfen mit dem Blaster, ohne Aufsätze:** du, die Bots und online auch deine Mitspieler. Stärker wird man in Klassik nur über die Perks nach jeder Runde.
- Bisher nahm jeder seine Arsenal-Waffe mit, und die Bots bekamen je nach Schwierigkeit zufällige Waffen bis hin zum Sturmgewehr.
- **Weste und Helm bleiben** – sie sind keine Waffen. Spezialfähigkeiten galten in Klassik schon vorher nicht.
- **Unverändert:** In Deathmatch, Team-Deathmatch und im Training kämpfst du weiter mit deiner Arsenal-Waffe. Gun Game, Blitz und Zombies haben wie bisher ihre eigenen Waffen. Waffenskins sieht man auch in Klassik (auf dem Blaster).
- Online entscheidet der Gastgeber: Spielt er Klassik, haben alle den Blaster.
- Hinweise: unter der Spielart im Menü („Klassik: Alle kämpfen mit dem Blaster …“) und im Arsenal über der Waffenliste.

**Gun Game nachgeprüft** (Wunsch: alle starten mit derselben Waffe, nicht mit der gekauften)
- Das ist schon so: Alle starten mit dem LMG, der ersten der 20 Waffen – auch nach einem Tod. Die Waffe aus dem Arsenal zählt im Gun Game nicht. Geprüft mit ausgerüsteter AK-47 samt Aufsätzen im Einzelspiel und online (Gastgeber und Gast), mit Bildschirmfotos. Am Spiel wurde dafür nichts geändert; der Test hält es jetzt fest.

**Tests**
- Neu in `tests/modi.js` (Abschnitt 18): Mit ausgerüsteter AK-47 samt Aufsätzen haben in Klassik alle den Blaster ohne Aufsätze; im Deathmatch bleibt die AK-47. Für den Gastgeber online geprüft: Mitspieler bekommen in Klassik den Blaster, im Deathmatch und im Online-Training nicht.
- Ebenfalls in Abschnitt 18: Gun Game startet für alle mit dem LMG, auch mit gekaufter AK-47 und nach dem ersten Tod.
- Neu in `tests/online.js` (Abschnitt 15): echte Klassik-Partie mit Gastgeber, Gast und Bot – beide Seiten sehen bei allen den Blaster.
- Gegenprobe: Mit 0.13.3-beta schlägt der neue Test in `tests/modi.js` an drei Stellen an.
- **Ergebnisse:** Im Gesamtlauf von `npm test` bestanden die ersten sieben Testdateien (263 Prüfungen, darunter die neuen in `tests/modi.js`). `tests/klettern.js` fiel dort an einer Stelle durch (vom Kistenrand herunterlaufen: der Spieler landete zwischendurch noch einmal auf der Kiste), damit brach die Kette ab. Klettern spielt im Deathmatch und ist von der Änderung nicht berührt. Einzeln wiederholt: einmal 4 von 26 Prüfungen durchgefallen (Sprung auf die Kiste kam nicht rechtzeitig an), einmal alles bestanden (26). Gegenprobe mit 0.13.3-beta: dort fiel dieselbe Prüfung ebenfalls durch (25 von 26) – das Wackeln gab es also schon vorher. Die übrigen Dateien liefen einzeln: `tests/website.js` (43) und `tests/zombies-online.js` (12) bestanden. `tests/online.js` lief zweimal: einmal 49 von 50, einmal 48 von 50 bestanden. Der neue Abschnitt 15 (Klassik online) bestand beide Male. Durchgefallen sind zeitabhängige Prüfungen: eine Statusmeldung kam erst nach 4,6 Sekunden an, die Höhe auf der Kiste kam beim Gast erst kurz nach Ablauf der 30 Sekunden an (gleich danach stimmte sie), und einmal antwortete der Online-Dienst bei der Unterschriften-Prüfung nicht. Das Gast-Fenster läuft in dieser Umgebung zeitweise sehr langsam (siehe 0.13.2-beta). Launcher-Test (37) und `test:dienst` (15 Prüfungen gegen den echten Online-Dienst) bestanden. `test:maus` lief nicht – Maus, Zielen und Esc sind nicht geändert.

**Nicht geprüft**
- Klassik auf echten Geräten (Handy, Tablet, zweiter Rechner) – nur in den Test-Browserfenstern.
- Ein Gast mit einer älteren Spielversion kommt ohnehin nicht in die Partie (Versionsprüfung seit 0.12.1-beta), deshalb gibt es keinen Mischbetrieb alter und neuer Regeln.

## 0.13.3-beta – Englisch-Modus ohne halb deutsche Texte

**Fehler behoben: Im Englisch-Modus waren viele Texte halb deutsch, halb englisch** (z. B. „Shoot und Benutzen (zusätzlich)“, „Kill streak 5: Überladung – …“)
- Ursache: Das Spiel übersetzt mit einem Wörterbuch. Fehlte ein ganzer Satz darin, wurden nur einzelne Wörter ersetzt, die zufällig drinstanden – der Rest blieb deutsch. Betroffen waren rund 300 Texte, die meisten schon seit älteren Versionen.
- **342 Sätze und Namen neu im Wörterbuch:** Einstellungen und Tastenbelegung, Tutorial, Online- und Verbindungsmeldungen, Freunde und Geschenke, Admin-Menü und Codes, Zombie-Getränke, -Waffen und -Bereiche, Spuren, Abschuss-Effekte, Tänze, Musiktitel, Battle-Pass-Saisons und die Aufschriften an den Wänden.
- **Tutorial:** Der Satz wird jetzt übersetzt, bevor die Tasten eingesetzt werden. Vorher zerfiel er an den Tasten in deutsche Bruchstücke („Laufe mit W A S D durch die Halle.“ – jetzt „Walk through the hall with W A S D.“).
- **Vorlesetexte und Hinweise beim Drüberfahren** (für Bildschirmleser und Maus-Tooltips) wurden bisher gar nicht übersetzt. Jetzt schon – auch wenn das Spiel sie später ändert, und beim Wechsel zurück auf Deutsch wieder deutsch.
- **Wandschrift** („SIE KOMMEN“, „HILFE“ …) wird Buchstabe für Buchstabe gemalt und blieb deshalb deutsch. Jetzt steht im Englisch-Modus „THEY'RE COMING“, „HELP“ usw. an der Wand. Nach einem Sprachwechsel werden die Wandbilder beim nächsten Kartenstart in der neuen Sprache gemalt.
- **Wortstellung:** „Take Thunder Blaster“, „Buy AK-47“, „Drink Sprinter Syrup“ und „Sent 50 coins to …“ statt englischer Wörter in deutscher Reihenfolge.
- **Zahlen:** Im Englisch-Modus stehen Tausender mit Komma (1,500 statt 1.500).
- **Rundenzeit in den Einstellungen** zeigte auf Englisch „1:30 min ago“ (das Wörterbuch hatte „Min.“ nur als „vor … Min.“ gekannt). Jetzt steht dort „1:30 min“. Auch die Sperrzeit des Coins-Codes zeigt jetzt „3 h 12 min“.
- Auf Deutsch ändert sich nichts – bis auf diese beiden Zeitangaben („3 h 12 min“ statt „3 Std. 12 Min.“, „1:30 min“ statt „1:30 Min.“).

**Tests**
- Neu in `tests/modi.js` (Abschnitt 17b): Im Englisch-Modus darf auf der ganzen Seite (auch in verborgenen Fenstern) kein deutscher Rest stehen – in Texten, Vorlesetexten, Hinweisen und Platzhaltern. Dazu zusammengesetzte Meldungen mit Zahlen und Namen, der Sprachwechsel bei Vorlesetexten, die Wandschrift der Zombie-Karte und das Tutorial mit Tasten. Gegenprobe: Mit 0.13.2-beta schlägt dieser Test an fünf Stellen an.
- `tests/lib.js`: Der Test-Helfer, der Werbe-Fenster wegklickt, findet den Knopf jetzt auch auf Englisch („Later“).
- `tests/online.js`: Schlägt die Prüfung „Admin sieht Coins, Juwelen und Level des Mitspielers“ fehl, zeigt der Test jetzt den Grund an (was in der Zeile steht, ob eine frisch unterschriebene Anfrage beantwortet wird, ob der Mitspieler den Admin als Freund kennt).
- **Ergebnisse:** Die ersten neun Testdateien von `npm test` (318 Prüfungen, darunter der neue Sprachtest) bestanden im Gesamtlauf. `tests/online.js` fiel im Gesamtlauf an einer Stelle durch: Der Mitspieler lieferte dem Admin seine Kontodaten nicht; fünf weitere Prüfungen bauen darauf auf und fielen mit. Einzeln wiederholt: zweimal alles bestanden (47 Prüfungen), einmal kam eine Antwort nicht binnen 15 Sekunden an. `tests/zombies-online.js` lief deshalb einzeln (12 Prüfungen, bestanden). Launcher-Test (37) und `test:dienst` (15 Prüfungen gegen den echten Online-Dienst) bestanden. `test:maus` lief nicht – Maus, Zielen und Esc sind nicht geändert.
- **Einordnung der Online-Ausfälle:** Die Antwortzeiten zwischen den beiden Test-Fenstern schwanken in dieser Umgebung stark (0,2 bis 12 Sekunden; das Fenster des Gastes läuft hier zeitweise mit unter einem Bild pro Sekunde, siehe 0.13.2-beta). Mit 0.13.2-beta liefen zwei Vergleichsläufe durch, auch dort dauerte eine Antwort 3,3 Sekunden. Die neue Fassung ändert im deutschen Modus an dieser Stelle nichts: Die einzige Neuerung, die dort mitläuft (das Mitlesen von Vorlesetexten und Hinweisen), hatte während eines ganzen Matches null Fälle zu bearbeiten (gemessen). Ganz ausschließen lässt sich ein seltener Fehler im Admin-Kontenteil trotzdem nicht – die neue Diagnose soll das beim nächsten Auftreten klären.

**Nicht geprüft**
- Gesucht wurde mit Programmen: alle Texte im Spiel einzeln durch die Übersetzung geschickt, die ganze Seite im Englisch-Modus durchsucht und ein paar Bildschirme angesehen (Menü, Zombie-Anzeige). Texte, die das Spiel erst in seltenen Lagen zusammensetzt, können trotzdem noch Reste haben. Wer auf einen stößt: bitte melden.
- Eigennamen bleiben bewusst, wie sie sind (z. B. „Blechduell“, „BLECH“, „MOIN“ an der Wand, Waffen wie „Glock“).

## 0.13.2-beta – Admin-Code geschützt, leichtere Zombies, neue Wandbilder

**Admin-Code besser geschützt**
- **Der Admin-Code steht nicht mehr im Spiel – auch nicht versteckt.** Bisher lag im Spiel eine kurze Prüfzahl des Codes. Wer in die Spieldatei schaute, konnte den vierstelligen Code in Sekunden durchprobieren, und ein einzelner Eintrag im Browser-Speicher reichte, um Admin zu sein.
- **Jetzt gehört zum Admin ein Schlüsselpaar.** Im Spiel liegt der öffentliche Teil – und der geheime Teil nur verschlüsselt. Entschlüsseln kann ihn allein der Admin-Code (12 zufällige Zeichen; jeder Versuch kostet absichtlich viel Rechenzeit). Aus der Spieldatei lässt sich der Code nicht errechnen.
- **Was andere Spiele ausführen sollen, unterschreibt das Admin-Gerät:** Konten ansehen und ändern (Coins, Juwelen, Level) sowie Admin-Kräfte als Gast in einer fremden Lobby. Das andere Spiel prüft die Unterschrift. Jede Unterschrift gilt nur für genau einen Empfänger und Inhalt – abfangen und woanders verwenden geht nicht. Bisher glaubte der Gastgeber einem Gast einfach, dass er Admin ist.
- **Der bisherige Code gilt nicht mehr.** Jedes Admin-Gerät gibt den neuen Code einmal unter Einstellungen → „Code einlösen“ ein. Groß-/Kleinschreibung, Leerzeichen und Bindestriche sind egal. „AUS“ schaltet Admin wie bisher ab.
- Das zweite Eingabefeld für den „Konten-Schlüssel“ im Admin-Menü entfällt – der Admin-Code genügt.
- Verwendet werden nur die eingebauten Verschlüsselungs-Funktionen des Browsers, kein zusätzliches Programm. Sie stehen nur auf sicheren Seiten bereit (die offizielle Website mit `https`, der Launcher, die PC-Version). Wird das Spiel von einer unsicheren Adresse geladen, lässt sich der Admin-Code dort nicht prüfen; das Spiel sagt das dann.
- **Grenze:** Wer seine eigene Kopie des Spiels umschreibt, kann sich auf dem eigenen Gerät weiterhin Dinge freischalten – das lässt sich ohne eigenen Server nicht verhindern. Geschützt sind die Konten und Lobbys der anderen Spieler.
- Den Code wechseln: `node tools/dev/admin-code.js --neu` (siehe README).

**Codes**
- Der Coins-Code (1.000 Coins, einmal in 24 Stunden) und der Juwelen-Code (500 Juwelen) haben neue Wörter. Die alten Wörter gelten nicht mehr.
- Der Code „nächster Rang“ ist gelöscht.

**Zombies: leichterer Einstieg** (Rückmeldung: „zu schwer, nur bis Runde 3 gekommen“)
- **Weniger und schwächere Zombies in den ersten Runden:** Runde 1 hat 7 statt 8 Zombies, Runde 3 hat 12 statt 13. Ein Zombie hält in Runde 1 nur noch 83 statt 125 Leben aus (5 statt 7 Treffer mit der Start-Waffe), in Runde 3 sind es 167 statt 225.
- **Sprinter erst ab Runde 4** (bisher ab Runde 2), **Krabbler erst ab Runde 5** (bisher ab Runde 3).
- **Ein Treffer kostet anfangs weniger Leben:** rund 28 in Runde 1, danach langsam mehr, ab Runde 9 wie bisher 40. In den ersten vier Runden fällt man damit erst beim vierten Treffer um statt beim dritten.
- Zombies kommen am Anfang etwas langsamer nach, und die eigene Heilung setzt nach 3 statt 3,5 Sekunden ein.
- **Je weiter man kommt, desto kleiner wird der Unterschied:** Zombie-Leben sind ab Runde 10 wie bisher, der Trefferschaden ab Runde 9, der Anteil der Sprinter ab Runde 11, das Tempo des Nachschubs ab Runde 14. Dauerhaft bleiben nur zwei Kleinigkeiten: ein Zombie weniger pro Runde und die etwas frühere Heilung.

**Karten: neue Wandbilder**
- **Entfernt:** der Stern und der Blitz (Dachgarten, Neon-Karten), die Schneeflocke (Eis-Karten), die Zacken-Zeichen in der Kristallhöhle (zufällig erzeugte Striche, die man als etwas anderes lesen konnte), die eckigen Spiralen im Tempel und die Wörter ZAPP, VOLT und BZZT.
- **Neu, mehrfarbig und mit Farbnasen:** Zombie-Roboter (ein leuchtendes Auge, ein totes Auge, schiefe Zähne), grinsendes Maul mit spitzen Zähnen, tropfendes Auge mit Schlitzpupille, Krallenspuren, Gefahrenzeichen, Roboter-Schädel mit gekreuzten Schraubenschlüsseln. Neue Wörter: SCHROTT, K.O., BISSIG, RENN!, GAME OVER, UNTOT.
- **Zombie-Karte:** echter Handabdruck (vorher eher eine Blume), Krallenspuren, Gefahrenzeichen in Blutrot, Totenkopf mit gekreuzten Knochen und glühenden Augen.
- **Kristallhöhle:** leuchtende Felsmalerei (tanzende Strich-Roboter, Handabdrücke, Spiralen, eine Jagdszene) statt der Zacken-Zeichen. **Eis-Karten:** Frost-Schild mit Thermometer statt Schneeflocke. **Tempel:** Augen-Fries statt eckiger Spiralen. **Mondbasis:** Gefahrenzeichen statt eines zweiten Pfeils.
- Alles bleibt reiner Schmuck; Wege, Deckung und Tempo ändern sich nicht. In der Grafikstufe „Schnell“ sind die Wandbilder wie bisher abgeschaltet.

**Tests**
- Neu in `tests/run.js`: Admin-Schutz (Spiel enthält einen vollständigen Schlüsselsatz und keine alten Prüfwerte; das echte Spiel lehnt den früheren Code ab; Einträge im Browser-Speicher machen niemanden zum Admin) und die Belohnungs-Codes (1.000 Coins mit 24-Stunden-Sperre, 500 Juwelen, Rang-Code gelöscht).
- Neu in `tests/online.js`: Konten-Anfragen ohne, mit falscher oder mit einer für etwas anderes ausgestellten Unterschrift werden abgelehnt; ein Gast ohne Admin bekommt beim Gastgeber keine Kräfte, ein Gast mit Admin-Code schon; abgefangene Unterschriften für eine andere Lobby oder einen anderen Spieler gelten nicht.
- Neu in `tests/zombies.js`: Die leichteren ersten Runden sind festgehalten (Anzahl, Leben, keine Sprinter und Krabbler in Runde 1–3, Schaden eines Treffers).
- Neu in `tests/grafik.js`: Die Wandbilder aller 12 Welten lassen sich malen, kein Feld bleibt leer, die entfernten Motive kommen nirgends mehr vor.
- Der echte Admin-Code und die echten Code-Wörter stehen nicht im Projekt. Die Tests arbeiten mit einer Kopie des Spiels, in der ein Test-Schlüsselsatz und Test-Wörter eingesetzt sind; dass das echte Spiel mit den echten Wörtern und dem echten Admin-Code funktioniert, wurde einmal von Hand im Test-Browser nachgeprüft.
- Alle elf Testdateien von `npm test` (371 Prüfungen), der Launcher-Test (37 Prüfungen), `test:dienst` (15 Prüfungen gegen den echten Online-Dienst) und `test:maus` (17 Prüfungen) sind mit dieser Fassung bestanden.
- Dabei aufgefallen: In `tests/belohnung.js` drückte der Test nach einem Neuladen schon nach 0,6 Sekunden eine Taste – unter Last war der Startbildschirm da noch nicht bereit, der Lauf brach ab. Jetzt wartet er 2,5 Sekunden wie alle anderen Tests. Eine zeitabhängige Prüfung der Truhen-Animation fiel einmal durch, als nebenher gearbeitet wurde; allein wiederholt bestand sie. `npm test` lief deshalb in zwei Teilen.

**Nicht geprüft**
- **Ob sich Zombies jetzt richtig anfühlen,** lässt sich nur beim Spielen beurteilen – hier sind nur die Zahlen geprüft. Bitte ausprobieren und sagen, ob es passt.
- Der Admin-Schutz wurde im Test-Browser und zwischen zwei Spielfenstern auf demselben Rechner geprüft, nicht auf echten Handys und nicht in der Windows-exe des Launchers.
- **Beobachtung aus der Testumgebung:** Bei zwei Spielfenstern läuft das Fenster des Gastes dort zeitweise nur mit 0,3–10 Bildern pro Sekunde, das des Gastgebers mit 25–30. Das ist auch mit 0.13.1-beta so und liegt in dieser Umgebung an der Bilddarstellung ohne Grafikkarte, nicht am Spielcode (gemessen). Ob Gäste auf echten Geräten stärker ruckeln als Gastgeber, ließ sich hier nicht klären. Einige Wartezeiten im Online-Test sind deshalb großzügiger.
- Die neuen Wandbilder wurden als Vorlage und auf Bildern aus dem Test-Browser angesehen (Neonkreuzung, Kristallhöhle, Zombie-Karte), nicht auf jeder Karte einzeln und nicht auf echten Geräten.

## 0.13.1-beta – Zombies zu zweit repariert, Start-Waffe mit Details

**Fehler behoben**
- **Zombies zu zweit: Nur der Gastgeber sah die Zombies.** Beim Gast kamen die Zombies zwar an, rutschten aber alle an den oberen Kartenrand und waren deshalb nicht zu sehen. Ursache: Im Programm teilten sich zwei verschiedene Angaben denselben Namen – die Zombie-Art (normal, Krabbler, Koloss, Zünder) und beim Gast die Stelle, zu der ein Zombie laufen soll. Die Art überschrieb die Stelle. Jetzt haben beide ihren eigenen Namen; die Zombies stehen beim Gast dort, wo der Gastgeber sie hat.
- Der Fehler steckte seit der Einführung der Zombie-Arten im Spiel, nicht erst seit 0.13.0. Die bisherigen Tests prüften Zombies nur im Einzelspiel und Online nur das Deathmatch – deshalb fiel er nicht auf.

**Grafik**
- **Die Start-Waffe (Blaster) war ein glatter Klotz.** In der Ich-Ansicht, in der Garage und in Truhen hat sie jetzt Kühlrippen über dem Gehäuse, Spulenringe um den Lauf, einen Leuchtring an der Mündung, Abzug mit Bügel, Griffboden, Kimme, ein Gehäuse unter dem Lauf und Lüftungsschlitze. Waffenskins färben die neuen Teile mit.
- In der Grafikstufe „Schnell“ bleibt die einfache Form (spart Rechenarbeit).

**Nachtrag zu 0.13.0-beta** (stand dort nicht in der Liste, war aber schon enthalten und in allen Tests und Bildern dabei)
- **Neue Oberflächen für Wände, Böden und Kisten:** gemalte Texturen mit Relief (Nieten, Fugen, Risse, Holzmaserung) statt glatter Farbflächen. Auf Handys werden sie in halber Größe erzeugt, damit der Speicher reicht.
- **Neue Häuschen:** Putz, Dachziegel, Giebel, Fenster mit Rahmen und Licht, Tür.

**Tests**
- Neu: `tests/zombies-online.js` (12 Prüfungen, Teil von `npm test`): Gastgeber und Gast starten zu zweit den Zombie-Modus; der Gast hat dieselben Zombies, jeder steht am selben Ort wie beim Gastgeber (auch Krabbler und Koloss), keiner klebt am Kartenrand, für jeden steht eine Figur im Bild, sie bewegen sich mit.
- Alle Spiel-Tests (`npm test`, 11 Testdateien, 328 Prüfungen), der Launcher-Test (37 Prüfungen), `test:dienst` (15 Prüfungen gegen den echten Online-Dienst) und `test:maus` (17 Prüfungen) liefen mit dieser Fassung durch.

**Nicht geprüft**
- **Zombies zu zweit wurden mit zwei Spielfenstern auf demselben Rechner geprüft**, nicht über das Internet zwischen zwei echten Geräten. Geprüft ist, dass der Gast die Zombies am richtigen Ort sieht – nicht jede weitere Einzelheit des Zombie-Modus aus Sicht des Gastes (Türen kaufen, Wunderkiste, Abwürfe, spätere Runden mit sehr vielen Zombies).
- Die Start-Waffe wurde auf Bildern aus dem Test-Browser angesehen (Ich-Ansicht), nicht mit jedem Waffenskin einzeln und nicht auf echten Geräten.
- Für die neuen Oberflächen gilt weiter: Tempo und Speicher auf echten Handys ließen sich hier nicht messen.

## 0.13.0-beta – Mehr Details auf den Karten, Hütten zum Reingehen, Türme, Klettern

**Karten: viele Kleinigkeiten**
- **Graffiti und Zeichen an den Wänden:** je nach Karte gesprühte Schriftzüge, Kronen, Warnschilder, Pfeile oder alte Tempelzeichen. Auf der Zombie-Karte Kritzeleien und Handabdrücke in Blutrot.
- **Markierungen am Boden:** Pfeile, Gullydeckel, Flecken, Risse – verteilt, nicht übereinander.
- **Kleinkram überall:** Fässer, Hütchen, Paletten, Reifen, Kisten, Säcke, Krüge, Tanks, Rohre, Wandlampen, Klimakästen, Antennen, Laternen, Fackeln, Fahnen, Leitern, Tonnen, Kartons – passend zur Karte, oft zu zweit in einer Ecke. Alles nur Schmuck: Man läuft und schießt hindurch wie bisher, Wege und Deckung ändern sich dadurch nicht.
- Auf der Zombie-Karte bleiben Wandkäufe, Fenster, Türen und Automaten frei.
- In der Grafikstufe „Schnell“ (und auf Geräten ohne Grafikkarte) ist dieser Schmuck abgeschaltet, damit das Spiel dort nicht langsamer wird.

**Neu auf den großen Karten** (Großstadt, Neon-Distrikt, Tempelruinen, Frostfestung, Vulkankrater)
- **Hütten zum Reingehen:** kleine Häuser mit Tür, Fenstern in den Seitenwänden und Dach. Drinnen ist man von oben geschützt; durch die Fenster kann man hinaus- und hineinschießen.
- **Türme zum Schießen:** eine Plattform mit Geländer und Dach, eine Treppe mit vier Stufen führt gerade hinauf (einfach hochlaufen, kein Sprung nötig). Von oben hat man Überblick, ist aber am Rand gut zu sehen.
- Türme und Hütten stehen immer paarweise gespiegelt, damit keine Seite im Vorteil ist. Je Karte zwei Türme und zwei bis vier Hütten.
- **Nicht im Zombie-Modus** und nicht in der Trainingshalle – dort bleibt alles, wie es war. Auf den kleinen Karten ist für Türme und Hütten kein Platz.

**Klettern**
- **Auf Kisten springen:** Wer springt, landet oben auf der Kiste und kann von dort schießen (auf allen Karten außer der Zombie-Karte). Herunterlaufen oder -springen geht jederzeit.
- **Mauern bleiben Mauern:** Besteigen lassen sich nur Kisten, Treppenstufen und Türme. Über eine Mauer kommt nur, wer wirklich höher ist als sie (zum Beispiel mit einem Sprung von einer Kiste direkt daneben). In Hütten kommt man nur durch die Tür.
- Zielen, Treffer, Granaten und Schadenszahlen rechnen mit der echten Höhe: Wer oben steht, wird auch oben getroffen.
- **Bots klettern nicht**, kommen aber mit Spielern auf Türmen zurecht: Sie halten Abstand (direkt am Turmfuß sähen sie nichts), zielen hinauf und treffen Spieler am Rand der Plattform. Wer in der Mitte der Plattform steht, ist von unten schwer zu treffen – das ist so gewollt, dafür sieht man von dort auch selbst wenig.
- **Online** wird die Höhe mit übertragen: Mitspieler stehen bei allen auf derselben Kiste oder demselben Turm.

**Tests**
- Neu: `tests/klettern.js` (26 Prüfungen, Teil von `npm test`): Kiste nur mit Sprung, Treppe Stufe für Stufe hinauf, oben stehen, herunterfallen, Bots sehen und treffen Spieler auf dem Turm, Schuss vom Turm trifft, Bots bleiben unten, Hütte hat Tür, Innenraum und Dach, Mauern und Hüttenwände halten auf, Zombie-Karte und Trainingshalle unverändert, alles gespiegelt.
- `tests/online.js`: neue Prüfung – der Gast sieht den Gastgeber und sich selbst oben auf einer Kiste.
- Alle Spiel-Tests (`npm test`, 10 Testdateien, 316 Prüfungen), der Launcher-Test (37 Prüfungen), `test:dienst` (15 Prüfungen gegen den echten Online-Dienst) und `test:maus` (17 Prüfungen) liefen mit dieser Fassung durch.

**Nicht geprüft**
- **Ob sich Türme, Hütten und das Klettern im echten Spiel gut anfühlen** (zu stark? zu selten genutzt?), kann nur das Spielen zeigen. Geprüft ist, dass es funktioniert – nicht, ob es Spaß macht und ausgewogen ist.
- Online wurde die Höhe mit zwei Browsern auf demselben Rechner geprüft, nicht über das Internet mit echter Verzögerung. Bei schlechter Verbindung kann ein Mitspieler kurz auf falscher Höhe erscheinen.
- Die Siegerkamera am Rundenende wurde nicht mit einem Sieger in einer Hütte angesehen; das Dach könnte dort die Sicht verdecken.
- Angesehen wurden die neuen Details auf Bildern von sechs Karten (Werkhalle, Großstadt, Neonkreuzung, Tempelhof, Wüstenfort, Blechbunker) sowie Türme und Hütten auf Großstadt und Tempelruinen – nicht jede Ecke jeder Karte, nicht auf echten Handys und nur im Test-Browser.
- Wie stark der neue Schmuck auf schwachen Geräten bremst, ließ sich hier nicht messen (die Testumgebung hat keine Grafikkarte). Falls es ruckelt: Grafikstufe „Schnell“ schaltet ihn ab.

## 0.12.4-beta – Neue Truhe, legendäre Truhe mit Vorahnung, gruselige Zombie-Stimmen

**Truhen**
- **Kein Konfetti mehr.** Beim Öffnen fliegen stattdessen Funken (kurze Leuchtstriche), die schnell verglühen.
- **Legendäre Truhe kündigt sich an.** Steckt ein legendäres Stück drin, merkt man das schon vor dem Öffnen: Die Truhe zuckt von selbst und lässt Goldfunken heraus. 1. Tippen: Das Licht schlägt in Gold um, der Raum wird dunkler („Da rumpelt was …“). 2. Tippen: noch dunkler, goldene Strahlen hinter der Truhe, sie hebt ab („Das wird doch nicht etwa …?!“). 3. Tippen: Die Truhe springt nicht sofort auf, sondern lädt sich knapp zwei Sekunden auf – sie schwebt höher, dreht sich, der Deckel klappert, alles wackelt („LEGENDÄR …?!“) – dann der große Knall mit Druckwellen. Das legendäre Stück selbst steigt langsamer auf, erst oben kommen Blitz und Schriftzug „LEGENDÄR!“.
- Gewöhnliche Truhen öffnen wie bisher sofort beim dritten Tippen, ohne Gold und ohne Wartezeit.
- **Namensschild und Beute-Übersicht neu gestaltet:** Unter jedem Beutestück steht ein Schild mit Bildchen, Name und Seltenheit; Münzen, Pass-Punkte und Juwelen zählen sichtbar hoch. Die Übersicht „Deine Beute“ am Ende zeigt jedes Stück als Kachel mit farbigem Band für die Seltenheit; legendäre Kacheln leuchten golden.
- **Truhen-Töne waren im Menü stumm** (dort werden Spielgeräusche unterdrückt, und die Truhe öffnet man fast immer im Menü). Sie sind jetzt zu hören. Neu: Rumpeln, ein dunkler Ton bei der Vorahnung, ein ansteigender Ton beim Aufladen und ein großer Knall für die legendäre Truhe.

**Zombies**
- **Neue Zombie-Stimmen** statt des bisherigen Summtons: Stöhnen, Knurren, Röcheln und ein doppeltes Grunzen, aufgebaut wie eine raue Stimme (Stimmton mit Knarren und Atemgeräusch, dazu wandernde Vokalfärbung). Kolosse klingen tiefer, Krabbler höher; weit entfernte Zombies klingen dumpfer.
- **Dezenter als vorher:** Stimmen kommen seltener (alle 2 bis 4,5 Sekunden statt alle 0,8 bis 2; bei sehr vielen Zombies etwa alle 1,5 bis 3 Sekunden), nie pausenlos. Bevorzugt hört man einen nahen Zombie. Gemessen sind sie in der Spitze nicht lauter als der alte Ton.

**Tests**
- `tests/belohnung.js`: neuer Abschnitt mit 14 Prüfungen zur Truhe (Vorahnung in drei Stufen, Aufladen lässt sich nicht überspringen, großer Knall, Namensschild zählt hoch, legendäres Stück mit verzögertem Auftritt, Übersicht passt ins Bild, kein Konfetti, Töne im Menü, gewöhnliche Truhe ohne Gold).
- `tests/zombies.js`: zwei neue Prüfungen zur Stimme – sie kommt im Spiel regelmäßig, aber mit mindestens 1,3 Sekunden Abstand; alle 16 Varianten (4 Laute × 4 Zombie-Arten) werden ohne Lautsprecher berechnet und gemessen: kein Fehler, Spitze unter 0,2, mindestens die Hälfte der Kraft im Stimmbereich (150–1600 Hz).
- Alle Spiel-Tests (`npm test`, 9 Testdateien, 290 Prüfungen), der Launcher-Test und `test:live` liefen mit dieser Fassung durch.
- `tests/zombies.js` fiel ab und zu grundlos durch (auch mit 0.12.3-beta): Welche Zombie-Arten erscheinen, würfelt das Spiel aus, und Zünder sprengten sich manchmal, bevor der Test einen brauchte; dazu feste Wartezeiten. Der Test würfelt jetzt weiter, bis jede Art da ist, und wartet auf Ereignisse statt auf die Uhr.

**Nicht geprüft**
- **Wie die Töne klingen, konnte niemand anhören** – in der Testumgebung gibt es keine Lautsprecher. Geprüft ist nur, was sich messen lässt (Lautstärke, Dauer, Tonhöhe, Verteilung der Klangfarbe, Klangbilder). Ob das Stöhnen wirklich gruselig und nicht störend wirkt, muss das Ohr entscheiden.
- Die Truhen-Animation wurde auf Bildern in Handy-Querformat (900×420) und am Desktop (1280×720) angesehen, nicht auf echten Geräten und nicht im Hochformat.

## 0.12.3-beta – Zielen, Esc und Pause repariert

**Fehler behoben**
- **Zielen (rechte Maustaste gedrückt halten) brach ab**, sobald dabei die Sprint-Taste gehalten wurde – das Spiel ließ dann das Sprinten gewinnen und hob die Waffe wieder aus dem Anschlag. Jetzt hat das Zielen Vorrang: Wer zielt, sprintet nicht, und das Zielen bleibt an, solange die Taste gehalten wird (auch beim Laufen und Schießen).
- **Esc öffnete das Pausenmenü nicht, der Mauszeiger lag nur im Bild.** Ursache: Hat das Spiel die Maus gefangen, behält der Browser die Esc-Taste für sich – er gibt die Maus frei und reicht die Taste nicht ans Spiel weiter. Das Spiel merkte davon nichts und lief mit sichtbarem Mauszeiger weiter. Jetzt gilt: Gibt der Browser die Maus frei, öffnet sich das Pausenmenü und das Spiel steht.
- **Nochmal Esc führt zurück ins Spiel.** Die Maus wird beim nächsten Tastendruck, beim Klick ins Bild oder über den Knopf „Weiter“ von selbst wieder gefangen. (Direkt mit dem Esc selbst erlaubt der Browser das nicht – außer im Vollbild, siehe unten.) Solange die Maus nicht gefangen ist, steht unten der Hinweis „Klick ins Bild: Maus fängt den Blick“.
- **Vollbild im Browser:** Esc beendet dort nicht mehr das Vollbild, sondern öffnet die Pause; nochmal Esc führt zurück, die Maus ist sofort wieder gefangen. (Geht in Browsern, die dem Spiel die Esc-Taste im Vollbild überlassen – Chrome, Edge. Andere verhalten sich wie im Fenster.)
- Fenster über dem Spiel (Chat, Admin-Menü, Rundenende, Perk-Auswahl) geben die Maus frei, ohne zusätzlich das Pausenmenü zu öffnen. Esc schließt das Admin-Menü und die Perk-Auswahl.
- **Admin-Menü lag hinter den Einstellungen**, wenn es von dort aus geöffnet wurde. Es liegt jetzt davor; Hinweise („Toast“) liegen über allen Fenstern. Schließt man das Admin-Menü über den Einstellungen im Spiel, bleibt die Pause bestehen.

**Tests**
- Neu: `npm run test:maus` (`tests/maus.js`, 17 Prüfungen) – steuert ein echtes Browserfenster mit echten Tasten- und Mausereignissen (xdotool): Maus fangen, Zielen halten (auch mit Sprint-Taste und beim Schießen), Esc → Pause, Esc → weiter, Maus wird wieder gefangen, „Weiter“-Knopf, Admin-Menü, Mausverlust ohne eigenes Zutun, Vollbild. Die übrigen Tests schicken Tasten am Browser vorbei direkt ans Spiel; dort kommt Esc immer an, deshalb blieb dieser Fehler bisher unsichtbar.
- `tests/modi.js`: zusätzliche Prüfungen, dass das Admin-Menü über den Einstellungen liegt und bedienbar ist.
- Alle Spiel-Tests (`npm test`, 9 Testdateien, 274 Prüfungen) sowie `test:maus` und `test:live` liefen mit dieser Fassung durch.

**Nicht geprüft**
- Geprüft ist Chromium unter Linux. Firefox, Safari, Edge und Chrome unter Windows/macOS konnten hier nicht ausprobiert werden; das Verhalten bei Esc legt jeder Browser selbst fest.
- Der Windows-Launcher wurde nicht neu gebaut und nicht ausgeführt (das Launcher-Programm ist unverändert; es lädt die neue Spielfassung von selbst). Er nutzt denselben Browser-Kern wie Chrome, ein Beweis ist das aber nicht.
- Handys und Tablets: dort gibt es weder Esc noch eine gefangene Maus; an der Touch-Steuerung wurde nichts geändert.

## 0.12.2-beta – Freundesanfragen und Online-Spiel repariert

**Fehler behoben**
- **Freundesanfragen kamen nicht an, der Beitritt zu einer Lobby scheiterte** („Beitritt hat nicht geklappt“). Ursache: Seit 0.12.0 schickte das Spiel dem öffentlichen Vermittlungsdienst eigene „Kurznachrichten“. Der Dienst prüft jede Nachricht und trennt bei unbekanntem Aufbau sofort die Verbindung – der Absender flog also genau in dem Moment hinaus, in dem er eine Anfrage schickte oder eine Lobby suchte. Der Test-Nachbau des Dienstes war gutmütiger und ließ diese Nachrichten durch; deshalb fiel der Fehler in den Tests nicht auf.
- Die Kurznachrichten (Freundesanfrage, Annahme, Einladung, Online-Status) reisen jetzt als Begleittext eines normalen Verbindungswunsches – der offizielle Weg der verwendeten Bibliothek. Sie kommen weiterhin an, auch wenn die Direktverbindung zwischen zwei Geräten blockiert ist.
- Ist ein Freund nicht online, erfährt das Spiel das jetzt sofort vom Dienst statt erst nach Ablauf einer Wartezeit.
- Beim Beitreten entfällt die eigene Nachfrage „gibt es die Lobby?“. Fehlt die Lobby, meldet das der Dienst von selbst („Keine Lobby mit diesem Code gefunden“).

**Tests**
- Neu: `npm run test:dienst` (`tests/dienst.js`, 15 Prüfungen) prüft mit zwei getrennten Browsern gegen den **echten** Online-Dienst: Anmeldung, Freundesanfrage, Annahme, unbekannter Code, Lobby erstellen, falscher Code, Beitritt, Match, Eingaben des Gastes – und dass danach niemand vom Dienst getrennt wurde.
- `tests/online.js` (37 Prüfungen): Der eigene Testserver ist jetzt so streng wie der öffentliche Dienst und wirft bei Nachrichten mit unbekanntem Aufbau hinaus. Gegenprobe: Die Fassung 0.12.1-beta fällt damit in 8 Prüfungen durch, genau wie im echten Betrieb.

**Nicht geprüft**
- Zwei Geräte in verschiedenen Netzen (z. B. Mobilfunk gegen WLAN, strenge Router): Beide Test-Browser laufen auf demselben Rechner. Ob dort eine Direktverbindung zustande kommt, hängt weiter vom Netz ab; der Verbindungstest im Online-Menü zeigt, woran es liegt.
- Mit Fassungen bis 0.12.1-beta sind Freunde und Online weiterhin nicht nutzbar – alle Geräte brauchen 0.12.2-beta (Browser, Handy-App und Launcher holen sie von selbst).

## 0.12.1-beta – Eigene Website und KalGames Launcher

**Neu: Launcher-Website** – veröffentlicht unter https://kaliber96.github.io/Blechkampf/
- `npm run build:site` erzeugt eine fertige Website (`dist/website`): Startseite mit den Spielen als Kacheln, „Spielen“ direkt im Browser, Anleitung zum Installieren als App je Gerät (iPhone/iPad, Android, Windows), Deutsch und Englisch.
- Als App auf dem Handy installierbar. Nach dem ersten Öffnen läuft alles auch ohne Netz; neue Fassungen kommen beim nächsten Öffnen von selbst. Hängt das Netz, erscheint nach wenigen Sekunden die gespeicherte Fassung.
- Mehrere Spiele möglich: Jedes Spiel ist ein Eintrag in `website.json`.
- `npm run build:pages` baut die Website und legt sie in den Hauptordner des Repositorys – von dort veröffentlicht GitHub Pages sie. Ein Update ist damit: Spiel ändern, `build:pages`, hochladen.
- Alte oder falsche Adressen (z. B. frühere Uploads) führen über eine Fehlerseite zur Launcher-Seite.
- Die Seite lädt nichts von fremden Servern (Schriften und Bilder liegen auf der eigenen Website).

**Neu: KalGames Launcher für Windows**
- Eigenes Programm „KalGames Launcher“ (`npm run build:launcher`), das dieselbe Seite zeigt. Beim Start holt es die Spiele-Liste von der Website, lädt geänderte Spiele herunter, prüft Größe und Prüfsumme jeder Datei und startet danach die neue Fassung. Ohne Netz oder bei einem fehlerhaften Download läuft die zuletzt geladene Fassung weiter.
- Ein Spiel ist mitgeliefert – der Launcher funktioniert auch beim allerersten Start ohne Netz.
- Neue Spiele erscheinen von selbst, sobald sie auf der Website stehen. Gibt es eine neuere Launcher-Version, weist ein Hinweis darauf hin.
- Der Blechduell-Spielstand der bisherigen Einzel-Version wird übernommen (gleicher Speicherort).
- Spiele laufen abgeschottet in einem eigenen Fenster; „Spiel beenden“ führt zurück zum Launcher.

**Spiel**
- **Online nur mit gleicher Version:** Gast und Gastgeber vergleichen beim Beitreten ihre Spielversion. Weicht sie ab, kommt der Gast nicht in die Lobby, und beide Seiten sehen eine klare Meldung mit beiden Versionsnummern („Andere Spielversion beim Gastgeber … Online geht nur mit derselben Version – bitte aktualisiert beide das Spiel.“). Bisher konnte ein Beitritt zwischen verschiedenen Fassungen ohne jede Meldung hängen bleiben. Fassungen vor 0.12.1 senden noch keine Versionsnummer und werden als „älter als 0.12.1“ gemeldet.
- Liegt das Spiel auf der Website unter dem Launcher, zeigen die Einstellungen „Zur Spieleübersicht“. Auf Geräten ohne Vollbild-Funktion (iPhone) erscheint dort nur dieser Knopf.
- Credits nennen den Autor: „Spielidee, Design und Umsetzung: Kaliber96.“

**Noch offen**
- Die Adresse der Website unterscheidet Groß- und Kleinschreibung (`/Blechkampf/`, nicht `/blechkampf/`). Sie ist fest im Windows-Launcher eingetragen und darf sich nicht mehr ändern.
- Der Launcher aktualisiert die Spiele selbst, sich selbst aber nicht – eine neue Launcher-Version wird als Hinweis mit Link zur Website gemeldet.

**Tests**
- Neu: `tests/website.js` (43 Prüfungen: Seite, Sprachen, Geräte-Erkennung, Spielstart und Rücksprung, Offline, Update, Spielstand, Fehlerseite, Umstieg von der alten Fassung 0.9.0-beta mit deren Spielstand) und `tests/launcher.js` (37 Prüfungen: Start, Update, Spielstand über Updates und aus der Einzel-Version, Start ohne Netz, beschädigte und manipulierte Downloads, zweites Spiel, Abschottung, Rückfall der Website auf eine ältere Fassung) – beide gegen einen lokalen Webserver.
- `tests/online.js`: neuer Abschnitt „Unterschiedliche Spielversionen“ (Gast neuer, Gast älter, Gastgeber älter – jeweils Meldung auf beiden Seiten, kein Beitritt).
- `tests/tutorial.js`: Der Schritt „Laufen“ schlug gelegentlich fehl, weil die Testfigur je nach Startpunkt geradeaus gegen ein Hindernis lief. Der Test dreht die Figur jetzt, wenn sie stecken bleibt – am Spiel selbst war nichts falsch.
- Neu: `tests/live.js` (`npm run test:live`) prüft die veröffentlichte Website nach jedem Hochladen.
- Nach dem Hochladen gegen die echte Adresse geprüft: alle Dateien Byte für Byte (auch der Launcher-Download), Seite und Spiel im Browser, Betrieb ohne Netz, Weiterleitung der alten Adresse `Index.html`, Update-Suche des Launchers und ein echter Download einer neuen Spielfassung von GitHub.
- Nicht prüfbar in der Testumgebung: echte Handys (Installation auf dem Home-Bildschirm) und die Ausführung der Windows-exe.

## 0.12.0-beta – Wochenliga, 3D-Kisten, neue Skins

**Coins: Online lohnt sich mehr**
- Im Einzelspieler (auch als Gastgeber allein mit Bots) gibt es nur noch die halben Coins – für das Match und für Level-Aufstiege – und Kisten fallen deutlich seltener (Sieg 40 % statt 100 %, Niederlage 10 % statt 35 %). XP bleiben gleich.
- Online mit echten Mitspielern: volle Coins, mehr XP, Kisten wie bisher. Der Ergebnis-Bildschirm und der Mehrspieler-Knopf weisen darauf hin.
- Zombies: Die Belohnung stand in keinem Verhältnis (Runde 12 brachte rund 17.000 XP und 1.200 Coins – ein Deathmatch etwa 700 XP und 50 Coins). Abschüsse, Runden und Schaden zählen dort jetzt deutlich weniger; dieselbe Partie bringt rund 4.200 XP und 150 Coins.

**Rangliste: Wochenliga**
- Die Ranglisten-Punkte (RP) starten jeden Montag wieder bei 0. Die Ränge von Bronze bis Blech-Legende sind auf eine Woche zugeschnitten (Blech-Legende ab 1.900 RP).
- Wer die Woche auf Platz 1, 2 oder 3 beendet, bekommt beim nächsten Start: Platz 1 – 4.000 Coins, 30 Juwelen, Mega-Kiste · Platz 2 – 2.000 Coins, 15 Juwelen, Große Kiste · Platz 3 – 1.000 Coins, 5 Juwelen, Blechkiste. (Zum Vergleich: seltene Skins kosten 1.200–1.500, epische 3.200–4.100 Coins.)
- Neuer Reiter „Liga“ unter „Ränge & Erfolge“: Tabelle der Woche, Preise, verbleibende Zeit. Nach dem Wochenwechsel zeigt ein Fenster Platz und beste drei.
- Gewertete Online-Matches bringen 50 % mehr RP (vorher 25 %).
- **Einschränkung:** Es gibt keinen Server. Die Tabelle besteht aus dir, deinen Freunden und Spielern, denen du in Lobbys begegnet bist (mit deren zuletzt gesehenem Stand), plus 17 als „Bot“ markierten Rivalen, deren Punkte über die Woche wachsen. Jedes Gerät rechnet seine eigene Tabelle – eine weltweite, fälschungssichere Liste braucht einen eigenen Server.

**Kisten öffnen in 3D**
- Die Kiste ist ein echtes 3D-Modell (Blech, Groß, Mega – jeweils eigene Form, Beschläge und Zeichen) und steht im Ausstellungsraum: Sie fällt auf den Drehteller, wackelt bei jedem Tippen stärker, der Deckel springt auf, ein Lichtstrahl schießt heraus.
- Jedes Beutestück steigt als 3D-Modell aus der Kiste: Skins als ganzer Roboter, Tänze als tanzender Roboter, Hüte, Waffen mit ihrem Waffenskin, Münzstapel, geschliffene Juwelen, Plaketten für Spuren, Kill-Effekte und Pass-Punkte. Seltene Stücke bekommen Strahlenkranz und Ringe.
- Ohne 3D-Grafik (sehr alte Geräte) bleibt die bisherige Darstellung.

**Zombies: neue Karte**
- Der „Blechbunker“ ist kein 4×3-Raster aus gleich großen Räumen mehr. Die Karte hat jetzt einen unregelmäßigen Umriss mit Felsblöcken, verwinkelte Räume (L-Formen, Erker, Nischen), einen schmalen Tunnel vom Lager zum Schlafsaal, einen Schacht zwischen Werkstatt und Labor und Felskerne in Halle, Innenhof und Friedhof, um die man im Kreis laufen kann.
- 14 Bereiche, 19 Türen, 24 Fenster (auch in Felswänden mitten in der Karte), 14 Wandkäufe, 6 Getränke, Wunderkiste, Aufrüster und Stromschalter – alles neu verteilt.
- Die Minimap richtet ihre Höhe nach der Karte (der Rahmen war bei der Zombie-Karte unten zu kurz).

**Zombies: Abwürfe in 3D**
- Doppelte Punkte (Goldmünzen), Sofort-Kill (Schädel), Schrottbombe (Stachelbombe), Zimmermann (Hammer und Brett) und Bonus-Punkte (leuchtendes Plus) sind jetzt echte 3D-Objekte statt flacher Bildtafeln. Sie springen aus dem Boden, drehen sich über einem Leuchtring, blinken kurz vor dem Verschwinden und lösen sich beim Einsammeln in Licht auf.

**Skins**
- Skin-Auswahl im Ausstellungsraum: Roboter bzw. Waffe stehen groß auf dem Drehteller, mit Spiegelung, Lichtstimmung in der Farbe der Seltenheit und gerenderten Vorschaubildern.
- Alle Skins außer „Standard“ haben eigene Anbauteile am Roboter statt nur einer anderen Farbe.
- Waffenskins sind echte Muster auf Gehäuse, Handschutz und Schaft und passen auf alle 9 Waffen. Neu sind zehn Stück: die Tarnmuster Wüstentarn, Schneetarn, Stadttarn, Dschungeltiger und Nachttarn sowie Kriegsbemalung, Stacheldraht (mit Draht um den Lauf), Blutrausch, Haifischmaul (Maul mit Zähnen und Augen) und Schädelbrecher (Stacheln, glühende Schädel). Insgesamt 32 Waffenskins.

**Fehler behoben**
- Unter „Ränge & Erfolge“ verlor der gewählte Reiter nach dem Antippen seine Markierung.
- Englische Namen für die Zombie-Abwürfe fehlten.

**Tests**
- Neue Testreihen `tests/skins.js` (alle Skins und Waffenskins auf allen Waffen, Ausstellungsraum) und `tests/belohnung.js` (Coins, Wochenliga, Kisten in 3D). `tests/zombies.js` prüft die neue Karte (Erreichbarkeit mit geschlossenen und offenen Türen) und die 3D-Abwürfe.
- Nicht prüfbar in der Testumgebung: Animationen in Bewegung (beurteilt nach Standbildern), Tempo auf echter Grafikkarte, echte Touch-Geräte, Verbindungen über das echte Internet.

## 0.11.0-beta – Fehlerbehebungen, Pump, Wunderkiste, Admin-Konten

**Online, Freunde, Party**
- Der Freunde-Dienst startet jetzt von selbst kurz nach dem Spielstart. Vorher lief er erst, wenn man das Freunde-Fenster geöffnet hatte – Anfragen und Party-Einladungen kamen deshalb beim anderen oft gar nicht an.
- Freundesanfragen, Annahmen, Einladungen und der Online-Status gehen als Kurznachricht über den Vermittlungsserver und brauchen keine Direktverbindung zwischen den Geräten mehr (die scheitert im Mobilfunk häufig). Die Direktverbindung bleibt als Reserve.
- Code-Felder reagieren auf die Enter-/OK-Taste der Tastatur. Nach dem Abschicken gibt es sofort eine sichtbare Rückmeldung („Verbinde …“, „Suche Lobby …“, „Lobby gefunden …“) statt bis zu 14 Sekunden Stille.
- Genauere Fehlermeldungen: Dienst nicht erreichbar · keine Lobby mit diesem Code · Lobby gefunden, aber Verbindung scheitert · Zeitüberschreitung.
- Handy im Querformat: Das Online-Menü ist zweispaltig; Status und Fehlermeldung liegen nicht mehr unterhalb des Bildschirms.
- Neuer Knopf „Verbindung testen“ zeigt, ob Online-Dienst, Direktverbindung und Umweg-Server von diesem Gerät aus erreichbar sind.
- Zusätzliche Verbindungs-Server eingetragen. Wer einen Lobby- oder Freundescode ins Feld „Code einlösen“ tippt, bekommt einen Hinweis, wo er hingehört.

**Blitz**
- Nach einem Abschuss ist das Magazin nicht mehr automatisch voll – nachgeladen wird ganz normal.
- Fehler behoben: Jeder Treffer zählte als 99.999 Schaden. Dadurch gab es absurde Schadenswerte und viel zu viele XP und Coins. Gezählt wird jetzt nur der Schaden, der wirklich Leben abzieht (gilt für alle Spielarten).

**Pump**
- Schießt 8 Schrotkugeln als enge, runde Garbe (mit Höhenstreuung) statt eines flachen Fächers.
- Schaden hängt von der Entfernung ab: ganz nah +30 %, auf mittlere Distanz normal, am Ende der Reichweite nur noch 40 %. Gilt in allen Spielarten, auch für Bots und gegen Zombies.

**Zombies – Wunderkiste**
- Die gezogene Waffe wird nicht mehr automatisch genommen. Sie liegt 10 Sekunden auf der Kiste (Countdown); mit der Benutzen-Taste (E bzw. Knopf „Nehmen“) nimmt man sie, sonst verschwindet sie. Nur der Käufer kann sie nehmen.

**Steuerung am Handy**
- Neu gezeichnete Touch-Knöpfe (Feuer, Springen, Nachladen, Ducken, Zielen, Joystick, Benutzen) mit eigenen Symbolen und Farben; gedrückte Knöpfe leuchten, Nachladen zeigt den Fortschritt als Ring.
- Der Zielknopf lässt sich unter „GUI anpassen“ wie alle anderen Knöpfe verschieben und in der Größe ändern.

**Admin-Menü**
- Neuer Reiter „Konten“: Coins, Juwelen und Level ansehen und ändern – beim eigenen Konto, bei Mitspielern in derselben Lobby und bei Freunden, die online sind. Der Betroffene bekommt einen Hinweis. Das Admin-Menü lässt sich jetzt auch im Hauptmenü öffnen (Einstellungen → „Admin-Menü öffnen“).

**Sprache**
- Fehler behoben: Nach Englisch → Deutsch blieben Texte englisch.

**Tests**
- Neue Testreihen `tests/modi.js` (Blitz, Pump, Wunderkiste, Sprache, Zielknopf, Admin-Konto) und `tests/online.js` (zwei Spielfenster mit eigenem Vermittlungsserver: Freundesanfrage, Einladung, Lobby, Match, Admin-Konten). Der Tutorial-Test ist nicht mehr vom zufälligen Startplatz abhängig.
- Nicht prüfbar in der Testumgebung: Verbindungen über das echte Internet (öffentlicher Vermittlungsserver, Mobilfunk, Router).

## 0.10.0-beta – Schärfer, runder, lebendiger

**Höhere Auflösung**
- Alle gemalten Texturen (Böden, Wände, Kisten, Häuser, Roboter-Lack, Waffen, Zombies, Schilder) werden jetzt 2-fach (Grafik „Schön“) bzw. 4-fach (Grafik „Ultra“) feiner gezeichnet. „Schnell“ bleibt wie bisher.
- „Schön“ rendert jetzt bis 2560×1440 in voller Bildschirmauflösung (vorher nur bis Full HD). „Ultra“ rechnet zusätzlich mit 1,5-facher Kantenglättung über der Bildschirmauflösung (bis 4K).
- Schärfere Texturen bei flachem Blickwinkel (16-fache statt 8-fache anisotrope Filterung), schärfere Schrift/HUD auf hochauflösenden Bildschirmen, feinere Schatten auf großen Karten.
- Die automatische Auflösungsanpassung bleibt aktiv: Wird das Spiel zu langsam, senkt es die Auflösung selbst wieder.

**Natürlichere Karten**
- Wände, Säulen, Kisten, Häuser und der Arenarand haben weiche, abgerundete Kanten statt harter Ecken.
- In Naturwelten sind Felswände, Eis, Sandstein und Hecken unregelmäßig geformt – jede Wand sieht etwas anders aus. Die Trefferflächen sind unverändert.
- Büsche und Blumen an den Mauern (Tempel, Kirschgarten, Dachgarten).
- Die Waffe in der Hand hat abgerundete Kanten.

**Mehr Animation**
- Gras, Büschel, Büsche und Blumen wiegen sich im Wind.
- Über jeder Welt fliegt etwas: Vögel, Möwen, Geier, Fledermäuse oder Drohnen mit Blinklicht.
- Rauch steigt aus den Schornsteinen, Fenster und eine Laterne flackern nachts, Neon- und Lavaböden pulsieren, Sternschnuppen am Nachthimmel.
- Roboter erscheinen mit einem „Plopp“ und zerfallen beim Abschuss mit einer kurzen Drehung, statt einfach zu verschwinden.
- Die Waffe schwingt beim Springen und Landen nach und bewegt sich im Stand ruhig mit.
- Zombie-Karte: Mond, ziehender Bodennebel, Wetterleuchten.

**Stabilität**
- Das Spiel holt jetzt bis zu 4 Teilschritte pro Bild nach und läuft damit bis etwa 8 FPS in Echtzeit (vorher bis etwa 10 FPS).
- PC-Version: Der Spielstand wird beim Beenden (und alle 15 Sekunden) sofort auf die Festplatte geschrieben.
- Tests: neue Testreihe `tests/grafik.js` (alle 22 Karten, Texturschärfe, runde Geometrie, Roboter-Animationen); PC-Test prüft jetzt, dass Daten ein sofortiges Beenden und einen Neustart überstehen. Die Browser-Tests laden das Spiel wie im Netz über eine Web-Adresse.

## 0.9.2-beta – Zombie-Modus erweitert

- Karte „Blechbunker“ deutlich größer: 12 Bereiche (u. a. Friedhof, Dorf, Labor, Kraftwerk), 17 Türen, 16 Fenster, Häuser, Zäune, Grabsteine.
- 4 Zombie-Arten: Schlurfer, Krabbler, Koloss, Zünder (explodiert). Jede 5. Runde ein Krabbler-Schwarm.
- 19 Waffen (Wandkäufe, Kiste, Aufsatz-Varianten, zwei Wunderwaffen), 6 Getränke (neu: Sprinter-Sirup, Volltreffer-Fizz).
- Power-ups: Doppelte Punkte, Sofort-Kill, Atomschlag, Zimmermann, Bonuspunkte.
- Anzeige des aktuellen Bereichs und laufender Power-ups.

## 0.9.1-beta – Tutorial und Einstellungen

- Interaktives Tutorial beim ersten Start (Umsehen, Laufen, Springen, Sprinten, Ducken, Schießen, Nachladen, Zielen), jederzeit über die Einstellungen wiederholbar; 100 Coins Belohnung.
- Einstellungen in Reiter aufgeteilt: Allgemein, Steuerung, Grafik, Ton.
- Frei belegbare Tasten, Y-Achse umkehren, Sichtfeld-Regler (80–120), FPS-Anzeige, neue Grafikstufe „Ultra“.
- Angebots- und Tagesbonus-Fenster erscheinen erst, nachdem man einmal gespielt hat.

## 0.9.0-beta – Phase 2 (eigenständige Version)

- **PC-Version:** Windows-Installer und portable exe mit eigenem Icon; Vollbild (Knopf in den Einstellungen, F11, Alt+Enter), „Spiel beenden“, Fenstermodus wird gemerkt.
- **Handy-Version:** installierbare Web-App (`dist/web`), läuft nach dem ersten Laden offline.
- **Schriften eingebettet** – keine Verbindung zu Google mehr, Spiel läuft komplett offline.
- **Online-Modus als Beta gekennzeichnet**, mit Hinweis im Online-Menü.
- **Credits & Lizenzen** in den Einstellungen, `LIZENZEN.txt` liegt bei.
- Vollbild-Knopf auch im Browser. Hinweistext zum Spielstand ohne Claude-Bezug in der eigenständigen Version.
- Codes: 50.000 Coins = `kalle50`, Admin = `420z`; die Codes für 1.000 Coins und Juwelen sind wieder die ursprünglichen.

## Phase 1 (Stabilität)

- **Spielstand abgesichert:** Bei jedem erfolgreichen Start wird eine Sicherungskopie angelegt. Ist der Spielstand beschädigt, wird die Sicherung geladen und der Spieler bekommt einen Hinweis, statt stillschweigend bei null anzufangen. Der defekte Stand bleibt zur Rettung erhalten.
- **Keine Zeitlupe mehr unter 30 FPS:** Die Simulation holt bis zu 3 Teilschritte pro Bild nach. Das Spiel läuft damit bis etwa 10 FPS in Echtzeit (gemessen: 14 FPS → 97 % Tempo). Ab 30 FPS unverändert.
- **Fehlerhinweis:** Tritt im Spiel oder in der Grafik ein Dauerfehler auf, erscheint eine Meldung, statt dass das Bild kommentarlos einfriert.
- **Behoben:** Restzeit beim Tages-Code zeigte „23 Std. 60 Min.“.
- **Neu:** automatische Tests (`node tests/run.js`) für Start, alle 7 Spielarten, Pause, Matchende, Revanche, Spielstand, Codes und Spieltempo.
