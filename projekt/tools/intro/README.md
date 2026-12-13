# Intro-Film (seit 0.41)

Der Startbildschirm von Blechduell spielt einen kurzen Film (6,5 s, 1280×720, 24 Bilder/s, stumm): Zwei Roboter laden ihre Waffen auf, die Kamera schwenkt
von einem zum anderen, Schussduell in Zeitlupe, Einschlag, am Ende steht der Held im Bild. Schriftzug „BLECHDUELL“, „Tippen zum Starten“ und die Töne kommen
vom Spiel selbst (DOM bzw. Web-Audio), nicht aus dem Film. Der Film ist in Blender gerechnet (Cycles) und steckt als Base64-Datenblock
`<script type="text/plain" id="introVid" data-type="video/mp4">` in `Blechduell.html` (das Spiel bleibt eine einzige Datei).
Kann der Browser den Film nicht abspielen (kein H.264, Hochkant-Handy, „Bewegung reduzieren“) oder fehlt er, läuft wie früher das 3D-Intro mit den echten Robotern.

## Ordner

- `blender/ablauf.py` – der Ablauf als reine Rechnung (Zeiten, Kamera, Roboter-Posen, Kugeln, Blitz). Die Zeiten stehen auch im Spiel (`VT` im Startbildschirm).
- `blender/intro_bau.py` – baut die Szene in Blender (Arena-Sockel im See, Pylonen, Roboter, Kugeln, Explosion, Funken, Kamera) und rendert.
- `blender/landschaft.py` – die Landschaft um die Arena (seit 0.43.1): Himmel mit Wolken (Nishita), Ringnetz-Gelände bis 7 km (Wiese, Hügel mit Wald, Berge mit Schnee, Randwall), See rund um die Arena mit Strand, ~1500 Bäume, Felsen am Ufer, Gras am Ufer (Haarpartikel). Reine Rechnung, feste Zufallswerte.
- `blender/roboter.py` – liest die Roboter-JSON in Blender ein.
- `blender/denoise.py` – entrauscht jedes Bild mit Intel Open Image Denoise (nur Farbe, ohne Albedo/Normal – das glättet auch unscharfe Leuchtflächen).
- `blender/nachbearb.py` – Farbkorrektur, Glühen, Linsenfehler, Körnung → PNG-Bilder (`--dunst` = Tiefennebel der alten Halle, für die Landschaft 0).
- `blender/lauf.sh` – alles hintereinander. `blatt.py`/`vorschau.py` – Kontaktbögen zum Anschauen.
- `export-roboter.js` – holt die Roboter (Form, Farben, Gesicht) aus dem Spiel (`mkRobot`) als JSON für Blender (`node tools/intro/export-roboter.js <Ordner>`).
- `einbetten.py` – steckt die MP4 in `Blechduell.html`. `intro.mp4` – der fertige Film.

## Neu rechnen

1. Roboter exportieren: `node tools/intro/export-roboter.js /tmp/rob` (a.json = rot, b.json = blau).
2. Rendern (Blender 4.0, 4 Kerne, 1280×720 und 32 Samples brauchen rund 70 Minuten):
   `ROB=/tmp/rob PYTHONPATH=<Ordner mit numpy, OpenEXR, oidn> tools/intro/blender/lauf.sh /tmp/out 1280x720 32`
   Einzelne Bilder zum Testen: `blender -b -P tools/intro/blender/intro_bau.py -- /tmp/t --rob /tmp/rob --list 18,60,110 --res 960x540 --spp 24`.
3. Kodieren (stumm, Anfang vorn, alle 12 Bilder ein Schlüsselbild, damit das Spiel ans Standbild springen kann):
   `ffmpeg -framerate 24 -i /tmp/out/png/f_%04d.png -c:v libx264 -profile:v high -level 3.1 -pix_fmt yuv420p -crf 28 -preset slow -g 12 -an -movflags +faststart tools/intro/intro.mp4`
   (seit 0.45.2 `-crf 28`: der Tagfilm mit Landschaft ist größer; mit 27 wäre die Spiel-Datei über 5,6 MB – Grenze in `tests/kistenmodelle.js`)
4. Einbetten: `python3 tools/intro/einbetten.py tools/intro/intro.mp4` – danach `python3 tools/dev/pruefe.py` und `node tests/intro.js`.

Ändert sich der Zeitplan (`ablauf.py`), müssen die Zeiten `VT` und `VEV` im Startbildschirm von `Blechduell.html` mit: Standbild = Bild 138 (137/24 s), Schriftzug ab 4,75 s,
Schuss-Töne bei 2,34 / 2,93 / 3,14 / 3,4 s, Knall bei 4,06 s.

## Testfilm

`tests/intro-test.webm` (320×180, VP8) ist derselbe Film klein – die Tests setzen ihn statt der MP4 ein, weil der Testbrowser (Chromium ohne H.264) die MP4 nicht abspielt.
