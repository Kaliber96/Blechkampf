# Blechduell für Roblox (Fassung R-0.5)

Das ist Blechduell als **eigenes Roblox-Spiel**, neu geschrieben in der Roblox-Sprache Luau.
Zahlen, Karten und Regeln stammen aus Blechduell 0.53.0-beta.

**Wichtig:** Diese Fassung wurde noch **nie in Roblox selbst gestartet** – das geht nur in Roblox Studio auf einem
PC oder Mac. Geprüft wurde der Code außerhalb von Roblox (siehe unten). Beim ersten Start in Roblox Studio können
deshalb Fehler auftauchen; die Meldungen aus dem Fenster „Ausgabe“ (Output) helfen beim Beheben.

## So startest du es

1. **Roblox Studio** installieren (kostenlos, create.roblox.com) und mit deinem Roblox-Konto anmelden.
2. Die Datei **`Blechduell-Roblox.rbxlx`** aus diesem Ordner herunterladen und in Roblox Studio öffnen
   (Datei → Aus Datei öffnen).
3. Oben auf **Spielen** (Play) drücken. Nach ein paar Sekunden startet die Abstimmung, danach das erste Match.
4. Unten das Fenster **Ausgabe** (Ansicht → Ausgabe) offen lassen. Dort steht „[Blechduell] Server gestartet“.
   Rote Zeilen sind Fehler – bitte kopieren und schicken.

### Damit der Fortschritt gespeichert wird

Erst das Spiel einmal bei Roblox hochladen (Datei → In Roblox veröffentlichen), dann in den
Spiel-Einstellungen unter **Sicherheit** „Studio-Zugriff auf API-Dienste“ einschalten.
Ohne das läuft alles, aber Level und Coins gelten nur bis zum Verlassen (im Fenster Ausgabe steht dann ein Hinweis).

### Empfohlene Einstellungen beim Veröffentlichen

- Höchstzahl Spieler je Server: **8**
- Avatar-Typ ist egal: Alle spielen als Blechduell-Roboter, nicht mit dem eigenen Roblox-Avatar.

## Steuerung

| | PC | Controller | Handy |
|---|---|---|---|
| Schießen | linke Maustaste | R2 | Knopf „FEUER“ |
| Zielen | rechte Maustaste | L2 | Knopf „ZIELEN“ |
| Nachladen | R | X | Knopf „LADEN“ |
| Sprinten | Umschalt | L3 | – |
| Springen | Leertaste | A | Sprung-Knopf von Roblox |
| Ducken | C oder Strg (halten) | B (halten) | Knopf „DUCKEN“ (an/aus) |
| Rutschen | im Sprint ducken | im Sprint B | – |
| Menü | M | Steuerkreuz hoch | Knopf „MENÜ“ |
| Punktetafel | Tab | – | – |
| Zombie-Laden | B | Steuerkreuz runter | im Menü |
| Raketenkrieg: Basis-Menü | B | Steuerkreuz runter | Knopf „BASIS“ |
| Raketenkrieg: Waffe kaufen / heilen | E | Y | Knopf „NUTZEN“ |

## Was drin ist

- **20 Karten** mit den echten Maßen und Hindernissen aus Blechduell (aus einfachen Blöcken gebaut)
- **11 Waffen** mit den echten Werten (Schaden, Feuerrate, Magazin, Reichweite, Streuung), dazu Aufsätze, Weste und Helm
- **7 Spielarten:** Deathmatch, Team-Deathmatch, Gun Game (zufällige Reihenfolge, Blaster zuletzt), Zombies (Wellen, Punkte-Laden),
  seit R-0.5 **Raketenkrieg** (siehe unten), seit R-0.4 **Klassik** (siehe unten) und seit R-0.3 **Blitz** (ein Treffer reicht, jedes Leben eine Zufallswaffe mit Zufalls-Aufsätzen, Kopfgeld +2 auf den Anführer,
  Rückkehr nach 1,1 s, 25 Punkte oder 3 Minuten, nur auf den 5 großen Karten)
- **Klassik (seit R-0.4):** Alle tragen den Blaster. Wer als Letzter steht, gewinnt die Runde (niemand kommt in der Runde zurück).
  Nach jeder Runde wählt jeder eine Fähigkeit: der Sieger aus 3 Karten, alle anderen aus 4, 30 Sekunden Zeit (sonst gilt die erste Karte).
  Jede Runde eine andere der 15 normal großen Karten. Wer zuerst 5 Runden gewinnt, gewinnt das Match.
  38 der 44 Fähigkeiten des Browser-Spiels sind dabei, mit denselben Zahlen, Seltenheiten und Höchststufen
  (`src/shared/PerkDaten.luau`, erzeugt aus `Blechduell.html`). **Nicht dabei** sind sechs, die fliegende Kugeln brauchen –
  in Roblox trifft ein Schuss sofort: Abpraller, Zielsuchkopf, Geisterkugeln, Splitter, Durchschlag, Kreiselklingen.
  **Abweichungen vom Browser-Spiel:** Eine Runde dauert höchstens 150 Sekunden (dann gewinnt, wer anteilig am meisten Leben hat);
  die Zufalls-Ereignisse zwischen den Runden gibt es nicht; ein Schild sieht nur der Träger selbst (Text „Schild bereit“).
- **Raketenkrieg (seit R-0.5):** 3 gegen 3 auf der Karte „Raketenfeld“ (237 Bauteile, 1,75-mal so groß wie im Kartenplan), 12 Minuten.
  Jedes Team hat eine Basis mit einem Kern (7.500 Leben). Alle starten mit dem Blaster und 300 Schrott, dazu kommen 5 Schrott pro Sekunde
  (in den letzten 4 Minuten das Doppelte). Mit **B** öffnet man das Basis-Menü: 4 Bauwerke (Geschützturm 250, Raketenabwehr 300,
  Schildgenerator 450, Schrottpresse 250; 6 Bauplätze, je 2 Ausbaustufen), Reparatur des Kerns (350, +500 Leben, alle 30 s) und
  8 Raketen (Spatz 150 bis Titan 1.500; Schwarm, EMP, Tarnkappe, Inferno mit Brandfeld, Schrott-Magnet). Raketen steigen am eigenen Silo
  auf und fliegen im Bogen zum Kern des Gegners; tief fliegende kann man abschießen (+40 Schrott). Mit **E** kauft man an den 16 Waffenständern
  eine Waffe (bis zum nächsten Tod) oder heilt sich am eigenen Kern (1 Schrott je Lebenspunkt, mindestens 20, alle 10 s).
  In der Kartenmitte steht der Funkturm (7 s allein im Kreis: 100 Schrott sofort, +3 pro Sekunde fürs Team), auf der Karte liegen Schrotthaufen.
  Wer den Kern des Gegners zerstört, gewinnt; ist die Zeit um, gewinnt die Basis mit mehr Leben. Alle Zahlen kommen aus `Blechduell.html`
  (`src/shared/RaketenDaten.luau`, erzeugt mit `tools/raketen.py`). Bots bauen Turm, Abwehr und Presse, sparen auf Raketen, verteidigen,
  greifen an oder besetzen den Funkturm. **Nicht dabei:** die Robo-Kapsel mit Kampfrobotern, der Versorgungsabwurf, Bots an Waffenständern,
  die Varianten 1 gegen 1, „jeder gegen jeden“ und 6 Basen. **Abweichungen:** Der Geschützturm dreht sich sofort zum Ziel;
  Raketen und Bauwerke sind einfache Blöcke.
- **Bots** füllen das Feld auf 6 Kämpfer auf und suchen sich seit R-0.2 einen Weg um Hindernisse (Wegenetz je Karte)
- **Spielgefühl wie im Browser-Spiel (seit R-0.2):** Ducken (langsamer, genauer, kleineres Ziel), Rutschen aus dem Sprint,
  Sprunghöhe und Schwerkraft nach den Zahlen aus Blechduell, Rückstoß mit Bildrütteln bei schweren Waffen,
  Schadenszahlen über dem Gegner, Treffer-Summe am Fadenkreuz, Meldung „KOPFSCHUSS“, Anzeige, woher man getroffen wird,
  sichtbarer Startschutz (Schild, 1,6 s oder bis zum ersten eigenen Schuss)
- **Fortschritt:** Level 1–100 mit derselben XP-Tabelle, Ränge, Coins, 40 Erfolge, Daily-Code (1.500 Coins ab Level 25)
- **54 Skins** als Farben des Roboters
- Abstimmung über Spielart und Karte zwischen den Matches, Punktetafel, Ergebnis mit XP und Coins
- Speichern des Fortschritts bei Roblox

## Was (noch) fehlt

- Im Raketenkrieg: Robo-Kapsel, Versorgungsabwurf, weitere Team-Größen; in Klassik die sechs Fähigkeiten mit fliegenden Kugeln und die Zufalls-Ereignisse
- Kisten, Shop, Blech-Pass, Tages- und Wochenaufgaben, Prestige, Liga
- Die Blender-Modelle: Roboter und Waffen sind hier aus einfachen Blöcken gebaut. Die echten Modelle müssen
  in Roblox Studio von Hand eingefügt werden.
- Hüte, Musik und eigene Geräusche (zurzeit Roblox-Standardtöne als Platzhalter), Englisch
- Admin-Menü (mit Absicht nicht übernommen)
- Zusammenspiel mit der Browser-Fassung gibt es nicht: Roblox-Spiele können nur mit Roblox-Spielern spielen.

## Was geprüft wurde – und was nicht

Geprüft (außerhalb von Roblox, mit `tools/pruefen.sh`):

1. **Schreibweise aller Roblox-Befehle:** Der ganze Code wird im strengen Modus gegen die Liste der echten
   Roblox-Befehle geprüft (Programm luau-lsp). Ergebnis: keine Meldung.
2. **Regeln mit Zahlen aus Blechduell** (`tests/regeln.test.luau`): XP-Tabelle, Level, Ränge, Daily-Code,
   Waffenwerte, Preise, Belohnung, seit R-0.4 die Fähigkeiten (Werte, Höchststufen, Angebot nach Seltenheit),
   seit R-0.5 die Zahlen des Raketenkriegs – 34 Prüfungen.
3. **Ablauf** (`tests/spiel.test.luau`): Server und Spieler-Teil laufen in einer einfachen Nachbildung von Roblox
   (`tests/mock.luau`) mehrere Matches lang: Menü mit allen Knöpfen, Daily-Code, Unsinn-Nachrichten,
   alle sieben Spielarten mit schießendem Spieler, Ergebnis, Speichern und Wiederkommen, Aufbau aller 20 Karten.
   Seit R-0.2 sind die Blöcke der Karten in der Nachbildung feste Wände. Dazu geprüft: Startschutz, Ducken, Rutschen,
   Sprint, Rückstoß, Kopfschuss, Schadenszahlen, Richtungsanzeige (25 Prüfungen), ein Zähler für festhängende Bots
   und Zombies, und 240 Probeläufe über alle 20 Karten (jeder Läufer muss um die Hindernisse ans Ziel kommen).
   Seit R-0.3 zwölf Prüfungen zu Blitz (Karte, Ziel, Zufallswaffe über 160 Leben, Aufsätze, Startschutz 1,3 s,
   ein Treffer reicht, Kopfgeld, Rückkehr nach 1,1 s, Ende).
   Seit R-0.4 35 Prüfungen zu Klassik: 28 zu den Fähigkeiten einzeln (Schild, Ausweichen, Schwachstelle, Phönix, Stacheln, Vampirkern,
   Frost, Gift, Lähmung, Rückstoß, Sanitäter, Adrenalin, Letzter Knall, Kanonenkugel, Koloss/Winzling, Minen, Granaten, Doppelsprung,
   Raketenstiefel) und 7 zum Ablauf eines ganzen Matches (Runden, keine Rückkehr, neue Karte je Runde, 3 oder 4 Karten zur Wahl,
   Karte antippen, 30-Sekunden-Regel, Bots wählen selbst, Ende bei 5 Rundensiegen).
   Seit R-0.5 63 Prüfungen zum Raketenkrieg: 58 Einzelprüfungen (Start, Einkommen, Bauen mit Preisen und Grenzen, Ausbau, Schild, Reparatur,
   jede der 8 Raketen mit Flugzeit und Schaden, Abwehr, EMP, Brandfeld, Magnet, Schuss auf den Kern, Rakete abschießen, Heilen, Waffenständer,
   Rückkehr nach 5 s, Geschützturm, Funkturm, Endspurt, Schrotthaufen, Basis-Menü, Zeit um) und 5 am ganzen Match
   (Bots bauen und starten Raketen, Ende mit Sieger-Team, Kern zerstört).

Die Nachbildung kennt **keine Grafik und keine echte Physik** (Wände sind dort einfache Rechtecke, Figuren Kreise).
Nicht geprüft sind deshalb: Aussehen, Kamera und Ich-Sicht, Höhe der Figuren über dem Boden, wie sich Laufen, Springen,
Ducken und Rutschen in Roblox wirklich anfühlen, ob Bots in Roblox an Kanten hängen bleiben, Geräusche, die Bedienung
am Handy, Speichern bei echtem Roblox und alles, was nur mit mehreren echten Spielern auffällt.

## Für Entwickler

- Quelltext in `src/` (`shared` für beide Seiten, `server`, `client`), Aufbau in `default.project.json` (Rojo).
- `src/shared/Daten.luau` wird aus dem Browser-Spiel erzeugt, nicht von Hand ändern:
  `node tools/daten-export.js data.json`, dann `python3 tools/daten.py data.json <Version>`.
- `src/shared/PerkDaten.luau` (Fähigkeiten für Klassik) wird ebenfalls erzeugt: `python3 tools/perks.py`.
- `src/shared/RaketenDaten.luau` (Raketenkrieg: Raketen, Bauwerke, Basen, Waffenständer) ebenso: `python3 tools/raketen.py`.
- Datei für Roblox Studio neu bauen: `rojo build default.project.json -o Blechduell-Roblox.rbxlx`
- Prüfen: `BIN=<Ordner mit rojo, luau-lsp, luau> DEFS=<globalTypes.d.luau> sh tools/pruefen.sh`
  (Programme: github.com/rojo-rbx/rojo, github.com/JohnnyMorganz/luau-lsp, github.com/luau-lang/luau)
- Maßstab: 16 Einheiten im Browser-Spiel = 1 Roblox-Stud.
- Treffer: Der Spieler meldet, was er getroffen hat; der Server prüft Feuerrate, Magazin, Reichweite, freie Schussbahn
  und Abstand zum Ziel und rechnet den Schaden selbst aus.
