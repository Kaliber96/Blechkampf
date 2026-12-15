# Blechkampf – KalGames Launcher und Blechduell

Repository von Kaliber96. Antworte auf Deutsch, in einfacher Sprache (kein Entwickler-Jargon).

## Aufbau

- **Hauptordner = fertige Website** für GitHub Pages: https://kaliber96.github.io/Blechkampf/
  Diese Dateien nie von Hand ändern – sie entstehen durch `npm run build:pages` (siehe unten).
- **`projekt/` = Quelltext:** das Spiel (`Blechduell.html`, eine einzige Datei), die Launcher-Seite (`website/`),
  der Windows-Launcher (`launcher/`), Build-Skripte (`tools/`), Tests (`tests/`).
  Einzelheiten stehen in `projekt/README.md` und `projekt/CHANGELOG.md`.
- **`projekt/roblox/` = Blechduell als eigenes Roblox-Spiel** (Luau, seit Dezember 2026, Fassung R-1.0): hat mit dem Browser-Spiel nur die Zahlen gemeinsam (`src/shared/Daten.luau`, erzeugt mit
  `tools/daten-export.js` + `tools/daten.py`; die Fähigkeiten für Klassik in `src/shared/PerkDaten.luau` mit `tools/perks.py`, die Zahlen des Raketenkriegs in `src/shared/RaketenDaten.luau` mit `tools/raketen.py`, Aufgaben, Kisten, Pass und Preise in `src/shared/FortschrittDaten.luau` mit `tools/fortschritt.py`, Maße der Blender-Modelle, Ersatz-Hüte und Hut-Preise in `src/shared/ModellDaten.luau` mit `tools/modelle-export.js` + `tools/modelle.py` (schreibt auch `modelle/Blechduell-Modelle.zip`), Deutsch → Englisch in `src/shared/SprachDaten.luau` mit `tools/sprache-export.js` + `tools/sprache.py` (Texte nur für Roblox in `tools/sprache-roblox.json` nachtragen; alle Texte im Code bleiben deutsch, `src/client/Text.luau` übersetzt beim Anzeigen) – alle sechs nie von Hand ändern; Geräusche: `toene/Blechduell-Toene.zip` aus `tools/toene-export.js`, das Spiel nimmt Sounds aus `ReplicatedStorage/Toene`, sonst Ersatztöne (`ERSATZ` in `src/client/Waffe.luau`); der Baukasten `src/shared/Bau.luau` nimmt Modelle aus `ReplicatedStorage/Modelle`, sonst Klötze; die Regeln dazu in `src/shared/Fortschritt.luau`. Keine Käufe mit echtem Geld (Robux) ohne Rückfrage bei Kaliber96). Nach Änderungen: `sh tools/pruefen.sh` (strenge Prüfung gegen die Roblox-Befehle, Regeln, Ablauf-Test in der Nachbildung `tests/mock.luau`)
  und `rojo build default.project.json -o Blechduell-Roblox.rbxlx`. In Roblox selbst lässt es sich in der Cloud nicht starten – das immer dazusagen. Anleitung: `projekt/roblox/README.md`.

## Ein Update veröffentlichen

Wunsch von Kaliber96: Wenn er eine Änderung am Spiel bestellt („mach mehr Animation“), soll sie nach bestandenen
Tests direkt veröffentlicht werden – ohne dass er selbst etwas hochladen muss.

1. Spiel ändern (`projekt/Blechduell.html`).
2. Version erhöhen – an zwei Stellen gleich: `projekt/package.json` und `const VERSION` im Spiel.
   Online-Spiel verlangt auf allen Geräten dieselbe Version; das Spiel prüft das beim Beitreten.
3. `projekt/CHANGELOG.md` ergänzen.
4. Testen (siehe unten).
5. `cd projekt && npm run build:pages` – baut die Website neu und legt sie in den Hauptordner.
6. Committen und auf `main` pushen (GitHub Pages veröffentlicht den Hauptordner von `main`).
   Browser, Handy-App und Windows-Launcher holen sich die neue Fassung von selbst.
7. `npm run test:live` – wartet, bis GitHub Pages die neue Fassung ausliefert, und prüft die echte Seite
   (Dateien Byte für Byte, Seite und Spiel im Browser, Betrieb ohne Netz). Erst danach „ist online“ melden.

## Arbeitsweise (Vorgaben von Kaliber96)

- Erst analysieren, dann ändern. Kleine, nachvollziehbare Schritte. Fehler gehen vor Kosmetik.
- Identität des Spiels bewahren, keine unnötigen Features. Technische Entscheidungen selbst treffen, nur bei echten Richtungsfragen nachfragen.
- Testergebnisse niemals erfinden. Ausdrücklich sagen, was nicht getestet werden konnte. Nie behaupten, das Spiel sei fehlerfrei.
- Das Spiel ist eine Beta. Belohnungs-Codes gibt es seit 0.53 nicht mehr (Wunsch von Kaliber96); im Spiel bleiben der Daily-Code (1.500 Coins am Tag) und der Admin-Code (nur Web, Handy, Launcher).
- Das Repository ist öffentlich: keine privaten Angaben (z. B. E-Mail-Adressen) in Dateien oder Commits.

## Technik

- `Blechduell.html` enthält riesige Zeilen (three.js, PeerJS, Schriften). Nicht mit `grep`/`cat` ausgeben. Stattdessen:
  `python3 tools/dev/suche.py '<Regex>'` zum Suchen, Änderungen als kleines Python-Skript mit `tools/dev/patch.py`
  (jede Ersetzung muss genau einmal treffen), danach `python3 tools/dev/pruefe.py` (Syntaxprüfung).
- Gemalte Bilder: Hat eine Zeichenfläche eine Malvorschrift (`c.__re`) oder die Marke `c.__frei`, gibt das Spiel sie frei, sobald das Bild im
  Grafikspeicher liegt (`texFrei`). Braucht später jemand das Bild (Kopie einer Textur, Grafik nach einem Ausfall neu laden), wird es über `c.__re`
  neu gemalt – ohne Malvorschrift fehlt es dann. Neue gemalte Bilder deshalb mit Malvorschrift anlegen. Kartenwelten bleiben nur im Speicher,
  solange der Rahmen reicht (`kartenRahmen`). Bei Änderungen daran: `node tests/speicher.js`.
- Kugeln: Die Flugbahn beginnt vor der Körpermitte und zeigt genau in Zielrichtung – daran hängt jeder Treffer. Nur die Zeichnung ist auf den ersten
  2,4 m zur Mündung der Waffe hin versetzt (`bulOff`, `gunTip`). Wer Kugeln anders aussehen lassen will, ändert die Zeichnung, nie die Flugbahn.
  Bei Änderungen an Kugeln, Aufsätzen, Weste oder Helm: `node tests/waffen.js`.
- Touch-Steuerung (Handy, Tablet): Lage und Größe der Knöpfe hängen an der Fenstergröße und an der eigenen Anordnung („GUI anpassen“). Ein Tipper geht an das Ziel,
  dem der Finger am nächsten ist (`pointerdown`). „Öffnen/Kaufen“ sucht sich einen freien Platz (`useSpot`), der Fähigkeiten-Knopf ebenso (`abSpot`), die
  Waffenplätze im Zombie-Modus auch (`zmRow`). Ist rund um den Feuerknopf nichts frei (z. B. mit vergrößerten Knöpfen), sucht `hudPlatz` weiter.
  Wer einen neuen Knopf einbaut, trägt ihn in allen drei Listen ein. Meldungen (`toast`) stehen im Match über der Waffenanzeige.
  Bei Änderungen an Knöpfen, Anzeigen im Match, Basis-Menü oder Upgrade-Karten: `node tests/touch.js` (sieben Fenstergrößen, echte Berührungen).
- Controller: Jedes Fenster hat einen vorgewählten Knopf (`GPDEF`) und einen Knopf für B (`GPBACK`). Erscheinen Knöpfe erst einen Augenblick später
  (Upgrade-Karten, „Weiter“ nach der Kiste), holt `gpMenu` die Vorauswahl nach (`PAD.pend`). Ein Fenster ohne Knopf (Kiste) bekommt A von Hand in `gpMenu`. Der Kasten für Einladung und Update-Angebot (`#invPop`) ist kein `.ov`-Fenster: `gpLayer` gibt ihn dem Controller, sobald ein Fenster offen ist (im laufenden Match nicht), A und B zählen dort erst nach 0,7 s (`gpPopZu`).
  Texte, die Tasten nennen, brauchen eine Fassung für Controller (`gpBtn`, im Tutorial das Feld `gp`). Bei Änderungen daran: `node tests/controller.js`.
- Esc im Hauptmenü schließt das oberste Fenster über denselben Knopf wie B am Controller (`GPBACK`, `escMenu`). Die Lobby ist ausgenommen.
- Kiste: Ein Tipper zählt erst, wenn der gezeigte Gewinn aufgedeckt ist (`BX.auf`), spätestens nach 2,5 s. Tests tippen deshalb erst nach dem Aufdecken weiter.
- Titan-Kiste (seit 0.35): Seltenheit je Teil in `boxItem` (40/50/10 % legendär/episch/selten), seit 0.36.1 zählen Skins und Waffenskins im Topf dreifach (auch in `boxTop`), 60 % der Plätze sind Teile; ist nichts mehr übrig, gibt `boxRoll` je leerem Platz 15–30 Juwelen.
  Geprüft in `tests/belohnung.js` (Abschnitt 22, Anteile über 300 Kisten – Grenzen mit Abstand zum Zufall wählen).
- Kisten-Arena (seit 0.38, Rundfahrt mit Halt seit 0.40): Solange eine Kiste offen ist, baut `kaAuf` eine Halle in der Kistenfarbe (Kuppel, Fackeln, Leuchtring, Sechseck-Sockel) und blendet den Drehteller der Garage aus;
  `kaZu` gibt alles frei. Nach dem Aufspringen Rundfahrt (`BX.ph==='show'`, Zeiten `KAT1`–`KAT3` von der Uhr `KA.t0`, nicht von der Bildzahl): `kaBau` stellt Sockel auf – mögliche Gewinne (`kaPool`, nie Gewinne der Kiste)
  plus der wertvollste echte Gewinn (`kaWin`, `bxVal`) an zufälliger Stelle (`KA.th`). Die Kamera läuft wie beim Roulette aus (`kaEase`) und hält genau vor ihm (`KA.orb`, `KA.pi` in `bx3Render`), dann Lichtsäule, Druckwelle
  und Funken (`kaPost`), Flug in die Kiste; danach kommen die Gewinne wie bisher aus der Kiste. Kinoleisten `#bxLb`, ein Tipper überspringt (`bxSchauAus`). Beim Schließen Fernseher-Blende `#bxWipe`.
  Geprüft in `tests/kiste.js` (die Uhr der Fahrt wird dort mit `window.__kaTs` angehalten). Tests, die eine Kiste öffnen, warten bis zu 4,6 s länger auf den ersten Gewinn.
- Kisten und Waffen aus Blender (Kisten seit 0.42, alle elf Waffen seit 0.43): Die vier Kisten und alle Waffen kommen aus dem Datenblock `#mdl3d` (steht VOR dem Spielskript, `bx3Mdl` liest und leert ihn;
  Kisten `bx3CrateM`, Waffen `wblModel(mk,att,col,hi)` mit den Tabellen `WBM`/`WBK`/`WBD`/`WBR`). `wpnModel0` baut jede Waffe aus Blender; fehlt der Block oder ein Eintrag, kommt die Quader-Waffe wie vorher (`wpnModel0`-Rückfall),
  ebenso bei den Kisten (`bx3Crate`, `bx3Make`). Quellen, Neu-Bauen und Einbetten: `projekt/tools/kisten/README.md` (`blender -b -P tools/kisten/kisten_bau.py` bzw. `waffen_bau.py`, danach `python3 tools/kisten/einbetten.py`).
  Die Ecken-Schattierung (`color`) steckt im Netz: Materialien der Kisten haben `vertexColors:true`. Die Skin-Materialien der Waffen (`wskMats`, Cache `WSKM`) NIE – sie gelten auch für Waffen ohne Eckenfarbe. Waffen aus Blender benutzen Kopien (`wskVC`,
  `userData.src` zeigt aufs Original; `animateWsk` und die Titan-Skin-Prüfung folgen dieser Verknüpfung). Feine Teile (`f===1`: Nieten, Schrauben) gibt es nur in hoher Grafikstufe (`hi`). Aufsätze (Magazin, Mündung, Visier, Griff) bleiben Baukasten-Teile;
  der Blaster hat keine. Geteilte Formen (`userData.sh`, `B3M.geo`) nie löschen – `bx3Free` und `free()` lassen sie stehen. Mündung (`muz`) und Lage der Kugel-Austrittsstelle nicht ändern (Kugelzeichnung hängt an `gunTip`).
  Maße der Kiste und Lage des Scharniers nicht ändern (Kamerafahrt, Lichtstrahlen). Geprüft in `tests/kistenmodelle.js` (Fotos zeigen mehr: `__T.openBox`, `__T.sk.wpnModel` mit `L.open({txs:2})`); bei Änderungen an Kisten zusätzlich `tests/kiste.js`, an Waffen `tests/skins.js` und `tests/waffen.js`, überall `tests/speicher.js`.
- Raketen aus Blender (seit 0.47): Alle neun Raketen des Raketenkriegs kommen aus demselben Datenblock `#mdl3d` (Schlüssel `r`, gebaut von `projekt/tools/kisten/raketen_bau.py`, Maße aus `RKRD`).
  `rk3Mdl(ty)` baut je Rakete drei geteilte Netze: `m` bemalt (Farbe steckt in den Ecken: Farbliste `pal` mal Verdunklung), `s` Teamfarbe (Material je Team, `rk3RMat('s',c)`), `g` Leuchtteile (Material je Leuchtfarbe, `gc`/`emc` aus `RKRD`);
  `rk3Rocket` setzt sie zusammen (1–3 Netze statt 2). Fehlt der Block, bleibt die alte Form (`rk3RD`/`rk3Liv`). Die Materialien stehen in `rk3RMats` und gehören ins Vorübersetzen (`rk3Warm`) – neue Materialien dort nachtragen.
  Ändern sich Länge, Radius oder Flossen einer Rakete in `RKRD`, muss `RK` in `raketen_bau.py` mit und neu gebaut werden (`tests/raketenmodelle.js` prüft Länge, Lage und Breite). Der Block lässt seit 0.47 Bildpunkte weg, die überall null sind (`einbetten.py`, `bx3Part` füllt sie mit null).
  Geprüft in `tests/raketenmodelle.js`; bei Änderungen daran zusätzlich `tests/raketen.js`, `tests/feinschliff.js` (Grafik-Programme) und `tests/speicher.js`.
- Roboter aus Blender (seit 0.48): Sockel (`base`), Leuchtband (`hover`), Stiefel (`foot`), Hände (`armL`/`armR`), Schulterschalen (`padL`/`padR`), Gürtel (`belt`), Kamm (`crest`), Antenne (`ant`) und Antennenspitze (`ball`) kommen aus dem Datenblock `#mdl3d` (Schlüssel `b`,
  gebaut von `projekt/tools/kisten/roboter_bau.py`). `rb3Mdl()` liest und prüft den Block (jedes Teil, jede Rolle; sonst Fehler in der Konsole und `null`), `rb3Part` baut daraus geteilte Netze (Lage, Normale, Bildpunkte, Index – **keine Eckenfarbe**);
  `mkRobot` setzt sie mit den vorhandenen Materialien ein (Rollen: `dk` = `M.dark`, `ac` = `acc`, `ar` = `arm`, `st` = `M.steel`, `sk` = Skin-Material `bm`). Es gibt keine neuen Materialien, und die Skin-Materialien bekommen NIE `vertexColors:true`.
  Körper (Kugel mit Skin und Gesicht), Hüte, `skinKit` und Waffe bleiben Code. Fehlt der Block, baut `mkRobot` die alten Formen (`GEO.base`, `GEO.hover`, `GEO.foot` …; die Zombies brauchen `GEO.base`/`GEO.hover` weiter – nie entfernen).
  Schweber (`hr`) und Antennenspitze (`ball`) pulsieren über ihren Maßstab, `robotBatch` fasst sie nicht zusammen. Nur die Hände haben Bildpunkte (von oben, `u = x·5,2+.5`, `v = z·5,2+.5`).
  Wer Maße ändert: Teile liegen schon an ihrem Platz (Ursprung = alter Ursprung), Maße und Lage prüft `tests/robotermodelle.js` gegen die alten Formen (höchstens 5 cm daneben).
  Geprüft in `tests/robotermodelle.js`; bei Änderungen daran zusätzlich `tests/skins.js`, `tests/grafik.js`, `tests/feinschliff.js` (Grafik-Programme) und `tests/speicher.js`.
- Hüte aus Blender (seit 0.49 Hüte 1–9: Schleife, Blume, Katzen-, Hasen-, Bärenohren, Einhorn, Krone, Partyhut, Heiligenschein; seit 0.50 Hüte 10–18: Propellermütze, Zylinder, Kochmütze, Cowboyhut, Irokese, Wikingerhelm, Zauberhut, Pilz, Kopfhörer; seit 0.51 Hüte 19–27: Teufelshörner, Flammenkrone, Stirnband, Weihnachtsmütze, Piratenhut, Glaskuppel, Leuchtring, Stachelkrone, Mini-Rakete – damit alle 27): Die Formen kommen aus dem Datenblock `#mdl3d` (Schlüssel `h`, gebaut von `projekt/tools/kisten/huete_bau.py`, Teile `h1_bow` … `h27_flame`).
  `hb3(name)` liest ein Teil als geteilte Form (`userData.sh`), `hb3s(…)` mehrere eines Huts (oder `null`, wenn eines fehlt); `HB3` liest und prüft den Block. In `mkHat` hat jeder Hut `if(HB){neue Teile}else{alte Formen}`: fehlt der Block oder ein Teil, baut genau dieser Hut die alten Formen aus einfachen Körpern
  (die alten Formen im Code nie entfernen) und die Konsole meldet einmal „Hutteil fehlt: <Name>“. Jedes Teil liegt im Koordinatensystem seiner Gruppe in `mkHat`; Lage, Neigung, Material, Farbe und Animation bleiben im Code. Es gibt **keine Eckenfarbe** und keine neuen Materialien (auch `vertexColors:true` nie für Skin-Materialien).
  Nur Einhornhorn (`h6_horn`), Partyhut (`h8_cone`), Zauberhut (`h16_brim`, `h16_cone`) und Pilz (`h17_cap`) haben Bildpunkte (Streifen, Sterne und Punkte kommen aus dem gemalten Bild). Geteilte Formen nie löschen. Der Speichertest in `tests/grafik.js` (9c) zählt den Zwischenspeicher `HB3` als gehalten – ein neuer Zwischenspeicher für Formen gehört dort in `gpuRef`. Die Spiel-Datei ist seit 0.51 6,11 MB groß (Grenze in den vier Modelltests: 6,2 MB). Ein Teil ändern: in `huete_bau.py` ändern, nur diesen Hut bauen (`--ids 23-23`), Vorschau ansehen (`--vorschau`), dann nur diese Einträge per Schlüssel in `huete.json` übernehmen – die übrigen unverändert lassen (Blender kann beim Neubau die Reihenfolge der Eckpunkte ändern) – und `einbetten.py`. Für Bögen in der y-z-Ebene `band_yz` statt `taper` nehmen (`taper` kippt seinen Querschnitt, wo die Richtung fast z ist; das gab Zacken).
  Geprüft in `tests/huetemodelle.js` (Maße gegen die alten Formen, Netze, Materialien, Animation, Grafik-Programme und Speicher, Rückfall); bei Änderungen daran zusätzlich `tests/skins.js`, `tests/grafik.js`, `tests/feinschliff.js`, `tests/speicher.js` und `tests/shop.js` (Vorschaubilder der Hüte).
- Feste Dinge (seit 0.48.1): Bewegung läuft in Teilschritten von höchstens 10 cm (`moveSolid(p,dx,dy)`, für Spieler, Bots, Vorhersage beim Online-Gast und Zombies), jeder Schritt mit `collide(p,ox,oy)`
  (schiebt die Figur zur Seite zurück, von der sie kam, bis zu vier Durchgänge).
  Engstellen unter 44 cm zwischen zwei Flächen füllt die Kartenaufbereitung (Block vor `const LOBBYMAP`, Rechtecke mit Marke `'R'`) – neue Flächen auf einer Karte können neue Engstellen erzeugen, `tests/feste-dinge.js` findet sie.
  Blechbunker: 20 kleine Gegenstände stehen in `ZMX` (nicht in der Kartendatei, damit Zufallswerte beim Aufbau gleich bleiben); `zmDoorsReset` legt sie nur in `m.w` (blocken nur das Laufen, nicht Kugeln und Sicht – `m.parts` und `m.solid` bleiben ohne sie).
  Neue Gegenstände auf Karten brauchen eine feste Fläche. Geprüft in `tests/feste-dinge.js` (Lauftest auf allen 24 Plänen mit Tempo bis 4800 cm/s, Engstellen, Blechbunker, harter Stoß; Gegenprobe mit der alten Kollision);
  bei Änderungen an Bewegung oder Kollision zusätzlich `tests/run.js`, `tests/zombies.js`, `tests/bots.js` und `tests/raketen.js`.
- Intro-Film (seit 0.41): Der Startbildschirm spielt einen in Blender gerechneten Film (stumme H.264-MP4, 6,5 s), der als Base64-Block `#introVid` VOR dem ersten Skript in `Blechduell.html` steckt
  (`introVideo` liest und leert ihn). Schriftzug, „Tippen zum Starten“ und Töne kommen vom Spiel (Zeitplan `VT`/`VEV` im Startbildschirm), der Film hält bei 137/24 s und wartet aufs Tippen.
  Ohne H.264, im Hochformat, bei „Bewegung reduzieren“ oder bei defektem Film läuft das 3D-Intro wie bisher (`vidFail`). Quellen, Neu-Rechnen und Einbetten: `projekt/tools/intro/README.md`.
  Neuer Film → `tools/intro/einbetten.py`; ändert sich der Zeitplan, `VT`/`VEV` anpassen. Das Abspielen startet das Spiel selbst (`play()`), ohne auf `readyState` zu warten – Safari auf dem iPhone lädt Videos erst danach (seit 0.41.1). Geprüft in `tests/intro.js` (Abschnitte 7–14; Abschnitt 14 stellt Safari nach; der Testbrowser kann H.264 meist, wenn nicht, setzt der Test `tests/intro-test.webm` ein).
- Zombies, Vorrat und Getränke (seit 0.39): Jede Waffe außer der Startpistole (Nr. 1) hat einen Vorrat an Ersatz-Magazinen (`ZRMAG` 8, Wunderwaffen `ZRMAGW` 5; `zResMax`). `p.zr` ist der Vorrat der gehaltenen Waffe
  (−1 = unbegrenzt), `p.zrm` merkt ihn je Waffe (`zResSave` beim Wechseln); Nachladen läuft über `zRefill`, ohne Vorrat startet `startReload` nicht. Auffüllen: gleiche Wandwaffe nochmal kaufen (halber Preis, `zmPrice(c,p)`),
  Aufrüster, gleiche Waffe aus der Wunderkiste, Abwurf „Munitionskiste“ (`ZDROP` Nr. 5). Getränke: Reihenfolge des Kaufs = Reihenfolge der Schlüssel in `p.zp` (`zpOrd`), ein fünftes ersetzt das älteste, ein eigenes wirft man mit zwei
  Tipps weg (`p.zdel`, Bit 64 in `zpMask`). Im Schnappschuss: Feld 31 Vorrat, Feld 32 Reihenfolge (`zpOrdCode`). Neue Abwürfe hinten in `ZDROP` anhängen und in `zDropModel` ein Modell bauen. Geprüft in `tests/vorrat.js` und `tests/zombies-online.js` (Abschnitt 4).
- Zombie-Boss (seit 0.54): Schrottkoloss = Zombie-Art 4 (`ZTY[4]`: Treffer auf 38 cm, zum Laufen `st.radius` 24 cm), kommt in jeder zehnten Runde (`zmNextRound` setzt `Z.bossP`, `zmSpawn` baut ihn zuerst).
  Angriffe in `zBossTick` (Stampfer `zBossSlam`, Sturm `z.cw`/`z.chg`, Helfer `zBossKids`, Wut `z.rage`), Belohnung in `zHurt`. Figur `mkBoss` (Koloss-Figur plus Teile; Vorrat `ZM.pool[16..19]`, außerhalb des Zombie-Modus nicht behalten).
  Online: Art steht schon in den Bits 8–10 des Schnappschusses, Ansage/Sturm Bit 4096, Wut Bit 8192. Ansagen und Lebensbalken in `drawZm` (aus der Zombie-Liste, gleich für Gastgeber und Gast). Geprüft in `tests/boss.js`.
- Kampfmusik (seit 0.54): `musStep` spielt Abschnitte (`musSec`: Anfang 4 Takte, dann A 8, B 8, Pause 4, Refrain 8), Melodie aus dem Stücknamen (`musMel`), Spannung `MUS.int` (1 oder 2, je Takt aus `musInt`), Tempo über `musBpm()` – auch in `schedMusic` nie `MV.bpm` direkt nehmen.
  `tests/run.js` hängt sich an `function musStep(s,t){` – den Anfang so lassen. Eigene Stücke für Zombies und Raketenkrieg (`MUSV.zm`, `MUSV.rak`).
- Trefferwucht (seit 0.54): Klänge `hs` (Kopftreffer) und `kthud` (eigener Abschuss) – jeder neue Klang braucht einen Eintrag in `SVOL`. Kurzer Halt `G.hstop` nur im Spiel ohne Netz und nicht bei Zombies.
- Fortschritt (seit 0.44): Level bis 100 (`MAXL`), danach freiwillig Prestige (`PROG.pr` bis `PRMAX` = 10, `doPrestige`; Belohnung je Stufe genau einmal, gemerkt in `PROG.prw`).
  Rang, Arsenal-Sperren, Daily-Code, Erfolge und Bestenliste hängen am Gesamtlevel `totLv()` (Prestige × 100 + Level), nie an `curLv().l` (das ist nur die Anzeige 1–100).
  XP über Level 100 werden zu Coins (kein Ansparen). Alte Spielstände über Level 100 rechnet `prMig` einmal um (Gesamtlevel bleibt, Prestige-Belohnungen gelten als erhalten, die Prestige-Skins gibt `sanProg`).
- Wochenaufgaben (seit 0.45.2): `WPOOL` (18, nach Stufe 0–2), `PROG.bpw` {w,ids,b,done}, `bpW()`/`wProg`/`bpCheckW()`, Wechsel Montag 0 Uhr (`wNo`). Jede Zählart (`k`) darf nur in einer Stufe vorkommen
  (sonst gäbe es sie in einer Woche zweimal) – `tests/wochen.js` prüft das. Auszahlung am Matchende zusammen mit den Tagesaufgaben (`qd`), Anzeige im Blech-Pass (`#bpW`).
  `mergeProg` nimmt Prestige und XP immer als Paar vom selben Stand. Neue Felder in `PROG` brauchen: `sanProg`, eine Regel in `mergeProg`, und sie müssen den Spielstand-Code überstehen.
  Prestige-Waffenskins (`ps`) hängen hinten an `WSK` (Besitz wird über die Stelle gespeichert), mit `bp:1` (nicht in Shop, Kisten, Angeboten) und einem Eintrag in `WSKD`.
  Prestige-Roboter-Skins (seit 0.45.1, eine je Stufe): `SKINS` 44–53 mit `bp:1` und `ps`, Preis 0 in `SKP`, Farben in `SKARM`, gemalt von `prSkinPaint` (ab Stufe 5 leuchtend, ab 7 pulsierend).
  Neue Roboter-Skins nur hinten an `SKINS` (Besitz über die Stelle). `bp`-Skins lassen auch Geschenke (`giftItem`) und Bots (`skRnd`) aus. Geprüft in `tests/meister.js` Abschnitt 7.
  Zählung im Match (`G.ms`): `hs` Kopfschüsse, `cr` kritische Treffer, `cs`/`bs` laufende und beste Serie, `w` je Waffe (`msKill`, `msHit`). Online meldet Ereignis 2 Kopfschuss und Waffe (Felder 6 und 7),
  Ereignis 3 eine Bitmaske (1 krit, 2 Kopf, 4 Waffe) und die Waffe; im Zombie-Modus bekommt der Gast seine Kopfschüsse über Feld 33 des Schnappschusses.
  Ergebnisbildschirm `renderRewards0`: Zeitplan in `rwTimers`, Tippen springt ans Ende (`rwFin`), „Revanche“/„Menü“ beenden ihn (`rwStop`). Geprüft in `tests/fortschritt.js`.
- Fortschritt 3.0 (seit 0.52): Ein Match ist nur „gewertet“ (`cnt` in `awardMatch`), wenn es mindestens `MINT` = 60 s gedauert hat (Spielzeit `G.ms.t`, läuft in `step` mit) UND man mitgespielt hat
  (Abschuss, 100 Schaden, Raketenkrieg-Ziel oder überstandene Zombie-Runde). Nur gewertete Matches geben Coins, Sieg-Bonus, Kisten, Match-/Sieg-Zähler, Spielart-Punkte und Medaillen.
  **Tests, die `award()` oder `showEnd` aufrufen, setzen deshalb `ms.t` (z. B. 300)** – sonst gibt es 0 Coins. Medaille = Leistung je Minute (`medOf`, Schwellen `MEDT0`/`MEDT`, Coin-Bonus `MEDB`, Spielart-Punkte `MEDP`).
  Meisterschaft je Spielart: Punkte in `PROG.st.gp_<Spielart>` (`GMK` = die sieben Spielarten), Stufen in `PROG.gm` (`GMT`, `gmCheck` nach jedem Match, beim Start und nach dem Abgleich – jede Belohnung genau einmal;
  `mergeProg` nimmt je Spielart die höhere Stufe; alte Spielstände rechnet `sanProg` einmal um, Marke `PROG.gpm`). Erfolge: `ACH` hat 76 Stufen in 22 Reihen (gebaut mit `T(tr,k,ds,L)`; Felder `tr` Reihe, `ti` Stufe, `g` Juwelen, `b` Kiste);
  die 18 alten Kennungen bleiben, neue Reihen und Stufen nur hinten anhängen (Besitz hängt an der Kennung `id`). Rekorde in `PROG.st` (`RECS`), Medaillen `md_1`–`md_4`, Siegesserie `ws`/`wsB`, Spielzeit `sec`.
  Fenster „Fortschritt“ (`#prog`): erster Reiter „Übersicht“ (`renderCareer`), Erfolge je Reihe mit Strichen. Beim Start trägt das Spiel Erreichtes nach und zeigt dafür EINE Meldung. Die Zeile `.pf-n` in der Profilkarte
  steht am PC bei niedrigem Fenster einzeilig oder fehlt (die linke Spalte muss ohne Rollen ins Bild passen, `tests/anzeige.js` Abschnitt 6). Neue Texte brauchen einen Eintrag in `I18N_EN` (Block „0.52: Fortschritt“).
  Geprüft in `tests/karriere.js`; bei Änderungen an Belohnungen zusätzlich `tests/belohnung.js`, `tests/fortschritt.js`, `tests/meister.js`, `tests/modi.js`, `tests/wochen.js`, an der Anzeige `tests/anzeige.js`.
- Waffenskins je Waffe (seit 0.45): `PROG.own.w` = Skins für alle Waffen (alles vor 0.45, Pass, Prestige, Level, „Dunkle Materie“), `PROG.own.v` = Skins für eine Waffe, gespeichert als
  `wvEnc(s,wi)` = `WVB` + s × `WVN` + Waffen-Nr. (`wvS`, `wvW`; Waffen-Nr. = Stelle in `WPN`, darum `WPN` nur hinten erweitern). Kisten, Tagesshop und Titan-Kiste binden einen Skin erst beim Ziehen an eine Waffe (`wvMat`).
  Gewählt wird je Waffe in `opt.wskw` (Waffen-id → Skin), sonst gilt `opt.wsk` (`wskFor`). Für Mitspieler: `p.ws` allgemein, `p.wsm` Abweichungen je Waffe, `p.wsx` vom Spiel erzwungen (Zombies) – immer über `wsOf(p,wi)`.
  Online stehen sie als Feld 5 und 6 in `cz` (Liste mit Waffen-Nr. und Skin, `wsmMine`/`wsmParse`). Neue Waffenskins hinten an `WSK` (Besitz über die Stelle); Skins, die es nur als Belohnung gibt, mit `bp:1`
  und `ps` (Prestige), `ms` (Meisterschaft) oder `lvs` (Gesamtlevel). Geprüft in `tests/meister.js`, Shop in `tests/shop.js`.
- Waffen-Meisterschaft (seit 0.45): Punkte je Waffe in `PROG.st` (`mk_<id>` Abschüsse, `mh_<id>` Kopfschüsse; Zombies ein Viertel; beim ersten Laden aus `wk_`/`wh_` übernommen), Stufen in `PROG.ms`
  (`MST`, `msCheck` nach jedem Match, beim Start und nach dem Abgleich – jede Belohnung genau einmal; `mergeProg` nimmt je Waffe die höhere Stufe). Level-Skins gibt `lvSkins`/`sanProg`. Geprüft in `tests/meister.js`.
- Admin-Menü, Konto eines Freundes (seit 0.35): `admLoad` fragt zweimal, dann per Ping; antwortet nur der Ping, steht „antwortet nicht aufs Admin-Menü“ (`admWhy`).
  `frMe` schickt die eigene Version mit (`v`). Geprüft in `tests/online.js` (12b; dort überhört Bens Spiel die Anfrage über `FR.peer.emit`).
- Bühne für Waffen und Skins (seit 0.35): Sonnenuntergang mit Sonne (`GLK.sunM`, in den Strahlen-Gruppen), Gitterboden und Bergen; `__T.sk.buehne()` meldet `sonne`.
  Der Testbrowser rendert ohne Grafikkarte in niedriger Stufe – für Fotos wie auf echten Geräten `L.open({txs:2})`.
- Arsenal, Kamerafahrt zum Aufsatz (seit 0.46): Im Reiter „Aufsätze“ fährt `gFocCam` die Kamera der Garage (`gCam`, Grundstellung 2.5/1.42/2.5, Blick auf 0/.33/0) zum Blickpunkt des gewählten Platzes
  (`G.aAtt.k`); Blickpunkte baut `wpnFoc` in `gWpnMake` (`aModel.fp`, Koordinaten der Waffengruppe), Winkel, Blickhöhe und Abstand je Platz in `GFOC`. Selbstdrehen ist dabei aus, Ziehen setzt `G.gFman` (kein Zurückdrehen).
  Öffnen/Schließen des Arsenals und die Garage setzen die Kamera zurück (`gFocReset`) – wer `gCam` sonst irgendwo bewegt, muss das ebenso tun. Geprüft in `tests/aufsatzkamera.js` (Test-Kopie mit Zugang `window.__AK`).
- Liga-Preise (seit 0.49): Die Kisten der Preise (`WKREW`) stehen als 3D-Bild da – `wkChest(k)` holt über `thSw('x',k,…)` ein Vorschaubild der Blender-Kiste (`thObj` Art `x`: `bx3Crate` mit eigenen Leuchtmaterialien `TH.GL`, nie `B3.GL` – das gehört der Kistenöffnung).
  Vorschaubilder entstehen auch im Menü (`render3D` ruft `thRender`, solange `TH.q` nicht leer ist und kein Match läuft). Geprüft in `tests/belohnung.js` (Abschnitt 19).
- Hauptmenü: Die linke Spalte klebt oben (`position:sticky`), damit sie neben der hohen Match-Auswahl im Bild bleibt; geprüft in `tests/anzeige.js` (Abschnitt 6).
- Shop (seit 0.44): Vorschaubilder (`thSw`, Schlange `TH.q`, gezeichnet in `thRender`) – scheitert eines, versucht `thFail` es nach 1,5 und 3 s noch einmal (Aufruf gemerkt in `TH.arg`),
  erst danach bleibt der große Platzhalter (`TH.c[k]=''`). Namen in Kacheln stecken in `.gnw` (eigener Container) und richten ihre Schrift nach der Kachelbreite (`cqw`, Teiler = längstes Wort aller
  Teilenamen in Schriftbreiten, derzeit „Weihnachtsmütze“) – wer einen deutlich längeren Namen einbaut, prüft das mit `tests/shop.js`. Juwelen-Preise tragen die Klasse `gm` (dunkles Schild),
  Münz-Preise bleiben grün. Kacheln im Tagesshop und bei der Titan-Kiste: möglichst 113 px, lieber zwei Spalten mit 100–113 px als eine. Bei Änderungen am Shop: `node tests/shop.js` (sieben Fenstergrößen, Deutsch und Englisch).
- Fenstergröße (seit 0.44): `sw`/`sh` setzt nur `resize()`. Weil manche Android-Browser nach dem Drehen keine (oder eine zu frühe) Meldung schicken, vergleicht `sizeWatch` in jedem Bild
  alle 0,5 s `innerWidth`/`innerHeight` mit `sw`/`sh` und löst bei Abweichung selbst ein `resize` aus (dazu `orientationchange` mit 350 ms Verzögerung). Geprüft in `tests/drehen.js`.
- Englisch: Die Zeichenfläche übersetzt jeden gemalten Text als Ganzes. Wer einen Namen vor dem Malen verändert (Großbuchstaben, Kürzen, Umbrechen), übersetzt ihn
  vorher selbst mit `tr(...)`; für schon übersetzte, umbrochene Texte gibt es den Schalter `I18N.roh` (Perk-Tafel). Die Symbole der Fähigkeiten müssen auch als
  eigenes Bild gültig sein (keine doppelte Angabe im selben Teil, z. B. `${SW}` und dahinter noch einmal `stroke-width`). Die Reiter im Arsenal und im Shop rechnen ihre
  Schriftgröße aus der Listenbreite (`--gw`) und der Länge ihrer Wörter (Arsenal: alle vier zusammen, Shop: das längste). Bei Änderungen an Symbolen, Perk-Tafel, gemalten Namen oder Reitern: `node tests/anzeige.js`.
- Ältere iPhones (alles bis iOS 16.3, z. B. iPhone 6s, 7, erstes SE): Kein Suchmuster mit „Blick zurück“ (`(?<=…)`, `(?<!…)`) fest ins Spiel schreiben – dort startet
  sonst das ganze Spiel nicht. Farben mit `color-mix()` brauchen direkt hinter ihrer Regel einen Rückfall in `@supports not (color:color-mix(in srgb,red,blue)){…}`,
  Angaben mit `cqw`/`cqh` davor eine Angabe, die jeder Browser versteht, `@container`-Regeln einen Rückfall in `@supports not (container-type:inline-size){…}`.
  Bei Änderungen an Übersetzung, Farben oder solchen Regeln: `node tests/altgeraete.js` (stellt ein älteres iPhone nach; ein echtes ersetzt das nicht).
- Raketenkrieg: Heilen am eigenen Kern (`RKHEAL`, `rkHealWhy`, `rkHealBuy`) hängt an derselben Taste wie die Waffenständer – nah an einem Ständer kauft E die
  Waffe, sonst heilt E. Der Gast schickt nur den Tastendruck (`NET.uc`), der Gastgeber heilt und meldet es mit Ereignis 40 (`rkPlayEv` nimmt 20–47).
  Bots kaufen zuerst Turm, Abwehr und Presse (`rkBotNeed`) und legen Schrott für ihre nächste Rakete zurück (`rkBotSave`), bevor sie eine Waffe am Ständer kaufen.
  Bei Änderungen daran: `node tests/raketen.js` (Abschnitte 13 und 14) und `node tests/raketen-online.js`.
- Gun Game (seit 0.36): Die Reihenfolge der Stufen wird je Match gewürfelt (`ggShuffle`, gespeichert in `G.ggO`, der Blaster bleibt letzte Stufe);
  `ggE`/`ggIdx` lesen über `G.ggO`. Online schickt der Gastgeber die Reihenfolge im Schnappschuss mit (`s.go`). Waffen mit `gg:1` (Raketenwerfer, Jagdgewehr)
  gibt es nur im Gun Game – Bot-Waffen (`botWp`), Zombie-Wunderkiste (`ZWL`) und Arsenal lassen sie aus. Geprüft in `tests/modi.js` und `tests/sechs.js`.
- Matchlänge im Mehrspieler (seit 0.37): Regler in der Lobby – Raketenkrieg `opt.mlr` (Minuten, 0 = ohne, wirkt in `rkSetup` außer im Einzelspiel), Blitz `opt.mlb`
  (Minuten, beim Gastgeber), Deathmatch/Team-Deathmatch/Gun Game über `opt.rt` (Sekunden, bis 1200). `netCfg` schickt `r`/`z` mit. Geprüft in `tests/regler.js`.
- Admin-Kräfte (`ADMK`, als Bitmaske an den Gastgeber, höchstens 31): seit 0.37 auch heal, vamp, fling, slow, nade, abil, clock. Neue Kräfte hinten anhängen (sonst verschieben sich die Bits). Geprüft in `tests/regler.js`.
- Umweg-Server (TURN, seit 0.37.1): eigenes Konto von Kaliber96 bei Metered, letzter Eintrag in `PEERCFG` (Name und Kennwort stehen absichtlich lesbar im Spiel). Die kostenlosen
  PeerJS- und Open-Relay-Server sind tot und entfernt. Ob der Server antwortet, lässt sich nur von außen prüfen (GitHub-Rechner, Zweig `netz-probe`); `tests/feinschliff.js` Abschnitt 5 prüft die Liste.
- Countdown: Die Lage von Karten-Schild, großer Zahl und Ereignis-Karte kommt aus `cdLay()` (unter Punkteanzeigen und Uhr, siehe `HUDDY`); geprüft in `tests/touch.js`.
- Einrichten: `cd projekt && npm ci`. Tests brauchen Playwright mit Chromium (in Cloud-Sitzungen vorinstalliert),
  Launcher- und Desktop-Tests zusätzlich `xvfb`, der Launcher-Build `nsis` (`apt-get install -y nsis xvfb`).
  Die Cloud-Umgebung „blechkampf“ erlaubt den Zugriff auf `kaliber96.github.io` (nötig für `test:live`) und `0.peerjs.com` (für `test:dienst`).
- Tests: `npm test` (alle Spiel-Tests, rund 105 Minuten – nichts Rechenintensives nebenher laufen lassen),
  `npm run test:launcher` (Website und Launcher), `xvfb-run -a node tests/desktop.js`. Einzeln: `node tests/<name>.js`.
  Prüfungen warten auf einen Zustand, nicht auf die Uhr: Der Testbrowser rechnet die Grafik ohne Grafikkarte. Einzelne Bilder dauern dort bis knapp 2 Sekunden,
  Zeitgeber des Spiels kommen entsprechend verspätet, und unter rund 8 Bildern pro Sekunde läuft die Spielzeit langsamer als die echte Zeit.
  Also warten, bis z. B. die Granate weg oder die Karte umgedreht ist (`wait(...)` mit großzügiger Obergrenze), statt nach einer festen Zeit nachzusehen.
- Windows-Launcher nur neu bauen, wenn sich `launcher/` oder die Launcher-Seite ändert: Version in
  `launcher/package.json` erhöhen, `npm run build:launcher`, dann `npm run build:pages`.
  Ohne neuen Build übernimmt `build:pages` den bereits veröffentlichten Installer aus `downloads/`.
- Online-Teil (Freunde, Lobby): Bei jeder Änderung daran zusätzlich `npm run test:dienst` – der prüft gegen den echten Vermittlungsdienst
  (`0.peerjs.com`, in der Cloud-Umgebung „blechkampf“ freigegeben). Dem Dienst nie selbst gebaute Nachrichten schicken (`peer.socket.send`):
  Er trennt dann sofort die Verbindung. Kurznachrichten laufen über `sigSend` (Begleittext eines Verbindungswunsches).
- Maus, Zielen, Esc/Pause, Vollbild: Bei jeder Änderung daran zusätzlich `npm run test:maus` (braucht `apt-get install -y xvfb xdotool`). Der Test drückt echte Tasten im
  Browserfenster. Grund: Bei gefangener Maus behält der Browser Esc für sich (gibt die Maus frei, die Taste kommt nie im Spiel an) – die übrigen Tests
  schicken Tasten am Browser vorbei und merken so etwas nicht. Die Maus nie fangen, solange Esc noch gedrückt ist (der Browser nimmt sie beim Loslassen wieder weg).
- Der Admin-Code steht nirgends im Projekt (im Spiel nur als Schlüsselsatz) – nie in Dateien, Tests oder Commit-Texte schreiben. Ebenso die Wörter der früheren Belohnungs-Codes (seit 0.53 gelöscht).
  Code wechseln: `node tools/dev/admin-code.js --neu` (siehe `projekt/README.md`). Tests, die Admin brauchen, öffnen das Spiel mit `https:true` (die Verschlüsselung des Browsers gibt es nur auf sicheren Seiten).
- `kennung` und `url` in `projekt/website.json` nie ändern – installierte Launcher hängen daran.
- Steam-Fassung (seit 0.53, Anleitung `projekt/steam/README.md`): Im Spiel steht genau einmal `const STEAM=0;` – nie ändern, nie entfernen. `tools/prepare-steam.js` baut den Ordner `steam-app/` mit einer Kopie, in der `STEAM=1` steht;
  dann gibt es kein Admin (`admUse`, `admMay`, `admProof`); der Daily-Code ist dort ein eigenes Wort (`dcOf`) – Wunsch von Kaliber96. Daily-Code überall 1.500 Coins (`dcAmt`), Wörter in `dcWords` (seit 0.53 neu, 31 Stück – Primzahl lassen).
  Steam spielt mit allen anderen zusammen (gleiche `VERSION`): Nach jedem veröffentlichten Update Kaliber96 daran erinnern, den neuen Steam-Build hochzuladen. Das Spiel ist auf Steam kostenlos. Programmfenster `steam/main.js` (eigener Ordner `Blechduell-Steam` – nie umbenennen, Steam Cloud hängt daran; Spielstand als `spielstand.json` für Steam Cloud, Erfolge an Steam als `BD_`+Kennung über steamworks.js).
  Neue Erfolge → `node tools/steam-erfolge.js` (Liste `steam/erfolge.csv` und Bilder neu). `steam-app/` und `dist-steam/` nie committen. Bauen: `npm run build:steam`, prüfen: `npm run test:steam` (xvfb, auch bei Änderungen am Admin).
- In der Cloud nicht prüfbar: echte Handys (Installation auf dem Home-Bildschirm), die Ausführung der Windows-exe und echtes Steam (Erfolge, Overlay, Steam Cloud).
