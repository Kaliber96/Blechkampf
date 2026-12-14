# Blechduell für Roblox (erste Fassung, R-0.1)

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
| Menü | M | Steuerkreuz hoch | Knopf „MENÜ“ |
| Punktetafel | Tab | – | – |
| Zombie-Laden | B | – | im Menü |

## Was drin ist

- **20 Karten** mit den echten Maßen und Hindernissen aus Blechduell (aus einfachen Blöcken gebaut)
- **11 Waffen** mit den echten Werten (Schaden, Feuerrate, Magazin, Reichweite, Streuung), dazu Aufsätze, Weste und Helm
- **4 Spielarten:** Deathmatch, Team-Deathmatch, Gun Game (zufällige Reihenfolge, Blaster zuletzt), Zombies (Wellen, Punkte-Laden)
- **Bots** füllen das Feld auf 6 Kämpfer auf
- **Fortschritt:** Level 1–100 mit derselben XP-Tabelle, Ränge, Coins, 40 Erfolge, Daily-Code (1.500 Coins ab Level 25)
- **54 Skins** als Farben des Roboters
- Abstimmung über Spielart und Karte zwischen den Matches, Punktetafel, Ergebnis mit XP und Coins
- Speichern des Fortschritts bei Roblox

## Was (noch) fehlt

- Raketenkrieg, Blitz und Klassik (Runden mit Fähigkeiten)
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
   Waffenwerte, Preise, Belohnung – 16 Prüfungen.
3. **Ablauf** (`tests/spiel.test.luau`): Server und Spieler-Teil laufen in einer einfachen Nachbildung von Roblox
   (`tests/mock.luau`) mehrere Matches lang: Menü mit allen Knöpfen, Daily-Code, Unsinn-Nachrichten,
   alle vier Spielarten mit schießendem Spieler, Ergebnis, Speichern und Wiederkommen, Aufbau aller 20 Karten.

Die Nachbildung kennt **keine Grafik, keine echte Physik und keine Wände**. Nicht geprüft sind deshalb:
Aussehen, Kamera und Ich-Sicht, Höhe der Figuren über dem Boden, Laufen und Springen, ob Bots gut um Hindernisse
kommen, Geräusche, die Bedienung am Handy, Speichern bei echtem Roblox und alles, was nur mit mehreren echten
Spielern auffällt.

## Für Entwickler

- Quelltext in `src/` (`shared` für beide Seiten, `server`, `client`), Aufbau in `default.project.json` (Rojo).
- `src/shared/Daten.luau` wird aus dem Browser-Spiel erzeugt, nicht von Hand ändern:
  `node tools/daten-export.js data.json`, dann `python3 tools/daten.py data.json <Version>`.
- Datei für Roblox Studio neu bauen: `rojo build default.project.json -o Blechduell-Roblox.rbxlx`
- Prüfen: `BIN=<Ordner mit rojo, luau-lsp, luau> DEFS=<globalTypes.d.luau> sh tools/pruefen.sh`
  (Programme: github.com/rojo-rbx/rojo, github.com/JohnnyMorganz/luau-lsp, github.com/luau-lang/luau)
- Maßstab: 16 Einheiten im Browser-Spiel = 1 Roblox-Stud.
- Treffer: Der Spieler meldet, was er getroffen hat; der Server prüft Feuerrate, Magazin, Reichweite, freie Schussbahn
  und Abstand zum Ziel und rechnet den Schaden selbst aus.
