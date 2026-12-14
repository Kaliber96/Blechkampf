# Blechduell

Roboter-Arena-Shooter für PC und Handy. Version 0.28.0-beta. Dazu: eigene Website mit Launcher (Browser, Handy-App, Windows-Programm).

## Aufbau

| Pfad | Inhalt |
|---|---|
| `Blechduell.html` | Das komplette Spiel (Quelle für alle Versionen) |
| `desktop/` | Programmfenster der PC-Version (Electron), das Spiel einzeln |
| `steam/` | Steam-Fassung (Programmfenster mit Steam-Erfolgen und Spielstand-Datei für Steam Cloud, ohne Admin) – Anleitung in `steam/README.md` |
| `roblox/` | Blechduell als eigenes Roblox-Spiel (Luau, erste Fassung, in Roblox selbst noch nicht gestartet) – Anleitung in `roblox/README.md` |
| `website.json` | Einstellungen für Website und Launcher: Name, Adresse der Website, Liste der Spiele |
| `website/` | Launcher-Seite (läuft auf der Website und im Windows-Launcher), Offline-Speicher, Titelbilder |
| `launcher/` | Windows-Launcher (Electron): Update-Logik, Fenster, Prüfung der Spiele-Liste |
| `tools/` | Build-Skripte (Icon, Web-Version, Website, Launcher, Installer); `tools/dev/` Hilfen zum Suchen, Ändern und Prüfen der großen Spieldatei |
| `build/` | Icon in allen Größen |
| `tests/` | Automatische Tests |
| `LIZENZEN.txt` | Lizenztexte der Fremdkomponenten (muss dem Spiel beiliegen) |
| `ANALYSE.md`, `CHANGELOG.md` | Entwicklungsplan und Änderungsprotokoll |

## Befehle

```
npm install          einmalig
npm test             alle Spiel-Tests: Start, Start-Intro, Spielarten, Spielstand, Codes, Tempo, Matchende, Tutorial, Einstellungen, Zombie-Modus, Raketenkrieg (Basen, Raketen, Abwehr, Bots), Grafik/Animation, Spielregeln (Blitz, Pump, Wunderkiste), Skins und Waffenskins, Belohnungen (Coins, Wochenliga, Kisten in 3D), Klettern (Kisten, Türme, Hütten), Online-Ablauf, Zombies und Raketenkrieg zu zweit (zwei Spielfenster), Website (Launcher-Seite, Offline, Update), Online mit zwei Fenstern und eigenem Vermittlungsserver, sechs Spieler online in jeder Spielart und öffentliche Lobbys (sechs Spielfenster), Treffer und Trefferzonen, Fähigkeiten, Perks und Waffenwerte, Bots (Sicht, Ausweichen, Reichweite, Gedächtnis), Explosionen und Kugeln an Wänden, Feinschliff (Raketenkrieg-Effekte ohne Ruckler, Tastenhinweise, Kreiselklingen, Schrott für zerstörte Bauwerke, Umweg-Server für Online) Speicher für Bilder (Kartenwechsel, Rahmen nach Gerät, Shop, Titankiste, Grafik-Ausfall) sowie Waffen und Ausrüstung (Aufsätze bei Pump und Scharfschützengewehr, Kugeln kommen aus der Waffe, Weste und Helm in Gun Game und Zombies)
xvfb-run -a node tests/desktop.js   Test der PC-Version (unter Linux)
npm run build:steam                 Steam-Fassung bauen (dist-steam/, Windows und Linux)
npm run test:steam                  Test der Steam-Fassung (braucht xvfb)
npm start            PC-Version direkt starten
npm run build:win    Windows: dist/Blechduell-Setup-*.exe und dist/Blechduell-Portable-*.exe (braucht NSIS/makensis)
npm run build:web    Web-/Handy-Version nach dist/web (das Spiel einzeln, z. B. für itch.io)

npm run build:launcher   Windows-Launcher: dist/KalGames-Launcher-Setup-*.exe (braucht NSIS/makensis)
npm run build:site       eigene Website nach dist/website (nimmt den Launcher-Installer mit auf, wenn er gebaut ist)
npm run build:pages      Website bauen und in den Hauptordner des Repositorys legen (GitHub Pages) – danach committen und pushen
npm run start:launcher   Launcher direkt starten
npm run test:launcher    Tests für Website und Launcher gegen einen lokalen Webserver (unter Linux, braucht xvfb)
npm run test:live        Prüfung der veröffentlichten Website nach dem Hochladen (Dateien, Seite, Spiel, Betrieb ohne Netz)
npm run test:dienst      Freunde, Lobby, Match und öffentliche Lobby gegen den echten Online-Dienst (zwei Browser; braucht Internet)
npm run test:maus        Maus fangen, Zielen und Esc/Pause mit echten Tasten im Browserfenster (braucht xvfb und xdotool)
```

## Admin-Code

Der Admin-Code steht nirgends im Projekt – das Repository ist öffentlich. Im Spiel liegt nur ein Schlüsselsatz (`const ADMP=…`): der öffentliche Teil eines Schlüsselpaars und der geheime Teil, verschlüsselt mit dem Admin-Code. Das Admin-Gerät unterschreibt damit, was andere Spiele ausführen sollen (Konten ändern, Kräfte in einer fremden Lobby); die anderen prüfen die Unterschrift.

```
node tools/dev/admin-code.js --neu                    neuen Code würfeln, Schlüsselsatz ins Spiel eintragen, Code EINMAL anzeigen
BD_ADMIN='EIGENER-CODE' node tools/dev/admin-code.js   dasselbe mit einem selbst gewählten Code (mindestens 10 Zeichen)
```

Ein selbst gewählter Code darf nicht wie ein Daily-Code aussehen, also nicht aus einem der Wörter in `dcWords()` im Spiel und dahinter 1500 oder 2500 bestehen (z. B. ANKER1500): Solche Eingaben behandelt das Spiel als Daily-Code, der Admin-Modus ginge damit nicht an.

Danach Version erhöhen, testen, veröffentlichen. Der alte Code gilt dann nicht mehr; jedes Admin-Gerät gibt den neuen einmal unter Einstellungen → „Code einlösen“ ein. Den Code nie in Dateien, Tests oder Commit-Texte schreiben.

Für Tests: `tests/lib.js` setzt in die Test-Kopie des Spiels einen eigenen Schlüsselsatz mit Test-Code ein (`L.ADM`). Die Verschlüsselungs-Funktionen des Browsers gibt es nur auf sicheren Seiten – Tests, die Admin brauchen, öffnen das Spiel deshalb mit `https:true`. Belohnungs-Codes gibt es seit 0.53 nicht mehr; `tests/run.js` prüft, dass keine im Spiel stecken.

## Grafikstufen

| Stufe | Auflösung | Texturen | Schatten |
|---|---|---|---|
| Schnell | reduziert | einfach | aus |
| Schön (Standard) | volle Bildschirmauflösung bis 2560×1440 | 2-fach | 2048, auf großen Karten 4096 |
| Ultra | 1,5-fache Kantenglättung bis 4K | 4-fach | 4096 |

Wird das Spiel zu langsam, senkt es die Auflösung automatisch. Die Texturschärfe wird beim Spielstart festgelegt.
Abgerundete Kanten, Büsche und ein Teil der Deko sind in „Schnell“ abgeschaltet.

## Eigene Website und Launcher

Eine Quelle, drei Wege zum Spielen – alle zeigen dieselbe Launcher-Seite mit den Spielen als Kacheln:

| Weg | Was der Spieler tut | Updates |
|---|---|---|
| Browser | Website öffnen, „Spielen“ | sofort beim nächsten Öffnen |
| Handy-App (iPhone, iPad, Android) | Website öffnen, „Zum Home-Bildschirm“ bzw. „App installieren“ | sofort beim nächsten Öffnen; ohne Netz läuft die zuletzt geladene Fassung |
| Windows | Launcher von der Website laden und installieren | beim Start des Launchers; ohne Netz läuft die zuletzt geladene Fassung |

**Ablauf eines Updates:** Spiel ändern → Version erhöhen → testen → `npm run build:pages` → committen und pushen → `npm run test:live`. Mehr ist nicht nötig; Browser, Handy-App und Windows-Launcher holen sich die neue Fassung selbst. Der Launcher muss dafür nicht neu installiert werden. (Auf einem anderen Webspace: `npm run build:site` und den Inhalt von `dist/website` hochladen.)

**Einstellungen in `website.json`:**
- `name` – Name des Launchers (Titel der Seite, Name des Windows-Programms).
- `url` – Adresse der Website mit `https://`. Sie wird fest in den Windows-Launcher eingebaut; ohne Adresse sucht er nicht nach Updates. Nach dem Eintragen einmal `npm run build:launcher` und `npm run build:site`.
- `spiele` – ein Eintrag je Spiel (`id`, `name`, `quelle` = HTML-Datei, `version`, `bild`, `text`, `tags`). Ein weiteres Spiel hinzufügen heißt: Eintrag ergänzen, Website neu bauen und hochladen – es erscheint dann überall von selbst.
- `impressum`, `datenschutz` – optionale Seiten auf derselben Website (z. B. `impressum.html`); sie werden im Fuß verlinkt.

**Was auf der Website liegt (`dist/website`):** `index.html` (Launcher-Seite), `spiele.json` (Spiele-Liste mit Version, Größe und SHA-256-Prüfsumme jeder Datei), `spiele/<id>/` (je Spiel), `sw.js` (Offline-Speicher), `downloads/` (Windows-Launcher). Alle Pfade sind relativ – die Seite läuft auch in einem Unterordner.

**Sicherheit im Windows-Launcher:** Die Spiele-Liste wird streng geprüft (nur relative Pfade ohne `..`, Größen- und Mengen-Grenzen), jede Datei wird gegen Größe und Prüfsumme geprüft und erst dann übernommen; bei einem Fehler bleibt die bisherige Fassung. Spiele laufen in einem abgeschotteten Fenster ohne Zugriff auf das System, die Launcher-Seite darf nur fünf feste Befehle auslösen. Geladen wird ausschließlich von der eingebauten `https`-Adresse. Die Echtheit der Dateien hängt damit an der Website selbst: Wer dort Dateien austauschen kann, kann auch Spiel-Updates ausliefern.

**Spielstände:**
- Windows-Launcher: Blechduell nutzt denselben Ordner wie die bisherige Einzel-Version (`%APPDATA%\Blechduell`) – der Spielstand wird übernommen. Jedes weitere Spiel bekommt einen eigenen, getrennten Speicher.
- Browser und Handy-App: Der Spielstand gehört zur Adresse der Website. Wer bisher eine lokale Datei oder eine andere Adresse benutzt hat, überträgt ihn im Spiel über Einstellungen → „Spielstand-Code erstellen“ / „Code einfügen“.

## Veröffentlichen

- **Eigene Website:** Inhalt von `dist/website` auf einen Webspace mit HTTPS laden (siehe oben). Der Windows-Launcher liegt unter `downloads/` (rund 85 MB – manche Anbieter begrenzen die Dateigröße).
- **PC, Spiel einzeln:** `Blechduell-Setup-…exe` (Installer mit Startmenü-Eintrag und Deinstallation) oder `Blechduell-Portable-…exe` (einzelne Datei, ohne Installation). Die exe ist nicht signiert – Windows zeigt beim ersten Start eine SmartScreen-Warnung („Weitere Informationen → Trotzdem ausführen“).
- **Handy, Spiel einzeln:** Den Inhalt von `dist/web` auf einen Webspace mit HTTPS hochladen (z. B. itch.io, GitHub Pages, Netlify). Auf dem Handy öffnen und „Zum Startbildschirm hinzufügen“ – danach läuft das Spiel wie eine App, auch offline.
- Der Spielstand der PC-Version liegt in `%APPDATA%\Blechduell` und bleibt bei Updates und Deinstallation erhalten.
- **Online-Spiel braucht auf allen Geräten dieselbe Version.** Das Spiel prüft das beim Beitreten und nennt bei einer Abweichung beide Versionsnummern. Über die eigene Website (Browser, Handy-App, KalGames Launcher) bekommen alle Geräte neue Fassungen von selbst; einzeln weitergegebene Dateien (exe, eigene Uploads) müssen von Hand ersetzt werden.
