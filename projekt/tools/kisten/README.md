# Kisten, Waffen, Raketen, Roboterteile und Hüte aus Blender (Kisten seit 0.42, alle elf Waffen seit 0.43, alle neun Raketen seit 0.47, Roboterteile seit 0.48, Hüte seit 0.49, Hüte 10–18 seit 0.50, Hüte 19–27 seit 0.51)

Die vier Kisten (Blech, Groß, Mega, Titan), alle elf Waffen (Blaster, Pistole, Desert Eagle, SMG, Pump, AK, M4, Scharfschützengewehr, Raketenwerfer, Jagdgewehr, LMG) und die neun Raketen des Raketenkriegs
(Spatz, Hammer, Schwarm, EMP, Titan, Tarnkappe, Robo-Kapsel, Inferno, Magnet) sind in Blender modelliert.
Das Spiel bleibt eine einzige Datei: Die fertigen Formen stecken als kleiner Datenblock `<script type="text/plain" id="mdl3d">` (rund 1,3 MB JSON; seit 0.47 ohne die Bildpunkte, die überall null sind – das spart 280 KB) in `Blechduell.html`,
und zwar VOR dem Spielskript, direkt hinter dem Film-Block `#introVid`. `bx3Mdl()` liest ihn beim ersten Gebrauch und leert ihn (spart Arbeitsspeicher).
Fehlt der Block oder ist er defekt, baut das Spiel die Kisten wie vor 0.42 aus Quadern und die Waffen aus Quadern (`wpnModel0`) – ohne Fehlermeldung (`tests/kistenmodelle.js`, Abschnitt 5).

## Dateien

- `kisten_bau.py` – baut die Kisten in Blender (abgeschrägte Kanten, Nieten, Griffe, Bügel, Krone, Titan-Beschläge) und schreibt `kisten.json`. Enthält die gemeinsamen Helfer
  (`rbox`, `cyl`, `dome`, `tube`, `panel`, `bvh_of`, `fertig` …), die `waffen_bau.py` mitbenutzt.
- `waffen_bau.py` – baut die elf Waffen und schreibt `waffen.json` (ohne Namen alle, sonst nur die genannten; mit `--vorschau <Ordner>` zwei Bilder je Waffe).
- `w_teile.py` – Bausteine der Waffen (Gehäuse, Läufe, Magazine, Griffe, Visiere, Nieten …) mit den Rollen und Arten; `w_pistolen.py` (Pistole, Desert Eagle, Blaster), `w_gewehre.py` (SMG, AK, M4, LMG),
  `w_lang.py` (Pump, Scharfschützengewehr, Raketenwerfer, Jagdgewehr) – Maße nach `WSPEC` im Spiel, damit Aufsätze und Kugeln an der richtigen Stelle sitzen.
- `raketen_bau.py` – baut die neun Raketen (Maße von `RKRD` im Spiel: Länge, Rumpfprofil, Flossen, Lage der Bänder) und schreibt `raketen.json`. Ohne Namen alle, sonst nur die genannten; mit `--vorschau <Ordner>` drei Bilder je Rakete (Seite, schräg, von hinten).
- `roboter_bau.py` – baut die elf festen Anbauteile des Roboters (Sockel, Leuchtband, Stiefel, zwei Hände, zwei Schulterschalen, Gürtel, Kamm, Antenne, Antennenspitze) und schreibt `roboter.json`. Mit `--vorschau <Ordner>` Bilder des ganzen Roboters (Vorderseite, schräg, hinten, oben, nah).
- `huete_bau.py` – baut die Formen der Hüte (Hüte 1–9 seit 0.49: Schleife, Blume, Katzen-, Hasen- und Bärenohren, Einhorn, Krone, Partyhut, Heiligenschein; Hüte 10–18 seit 0.50: Propellermütze, Zylinder, Kochmütze, Cowboyhut, Irokese, Wikingerhelm, Zauberhut, Pilz, Kopfhörer; Hüte 19–27 seit 0.51: Teufelshörner, Flammenkrone, Stirnband, Weihnachtsmütze, Piratenhut, Glaskuppel, Leuchtring, Stachelkrone, Mini-Rakete) und schreibt `huete.json`. `--ids 19-27` baut nur einen Teil, `--vorschau Ordner` rendert Bilder (je Hut drei Ansichten auf dem Kugelkörper).
- `kisten.json`, `waffen.json`, `raketen.json`, `roboter.json`, `huete.json` – die Ergebnisse (Eckpunkte, Normalen, Bildpunkte, Schattierung und Dreiecke als Base64 in Textform).
- `einbetten.py` – steckt die Dateien als `#mdl3d` in `Blechduell.html` (Waffen unter dem Schlüssel `w`, Raketen unter `r`, Roboterteile unter `b`, Hüte unter `h`) oder ersetzt den vorhandenen Block.

## Neu bauen

```
cd projekt
blender -b -P tools/kisten/kisten_bau.py -- tools/kisten/kisten.json [vorschau.png]
blender -b -P tools/kisten/waffen_bau.py -- tools/kisten/waffen.json [Waffe ...] [--vorschau Ordner]
blender -b -P tools/kisten/raketen_bau.py -- tools/kisten/raketen.json [Rakete ...] [--vorschau Ordner]
blender -b -P tools/kisten/roboter_bau.py -- tools/kisten/roboter.json [--vorschau Ordner]
blender -b -P tools/kisten/huete_bau.py -- tools/kisten/huete.json [--ids 1-9] [--vorschau Ordner]
python3 tools/kisten/einbetten.py
python3 tools/dev/pruefe.py && node tests/kistenmodelle.js && node tests/raketenmodelle.js && node tests/robotermodelle.js && node tests/huetemodelle.js
```

Mit einem dritten Wort (Dateiname der Vorschau, bei den Waffen `--vorschau Ordner`) rendert Blender (Cycles, 4 Kerne, ohne Entrauschen) Bilder zum Ansehen. Blender 4.0 reicht, es braucht keine Zusatzpakete.
Fotos aus dem Spiel selbst: Kiste öffnen mit `__T.openBox('t', [...])` und Bildschirmfoto (siehe Aufrufe in `tests/kiste.js`; `L.open({txs:2})` rechnet wie auf einem echten Gerät).

## Wie die Formen ins Spiel kommen

- Koordinaten wie im Spiel: y nach oben, Vorderseite der Kiste bei +z, Mündung des Gewehrs bei −z. Maße in Metern (Kiste 0,5 × 0,27 × 0,36 m ohne Griffe, Gewehr rund 0,8 m lang).
- Jedes Teil ist nach seiner **Rolle** getrennt (Kisten: `dk` dunkel, `pl` Blech in Kistenfarbe, `trim` Beschlag, `gold` Zierteil, `F`/`S`/`T` bemalte Felder vorn+hinten/Seiten/Deckel, `lock` leuchtend;
  Waffen: `shell`, `hand`, `stock` = Muster des Waffenskins, `body`, `grip`, `mag` = Zweitfarbe, `metal`, `tip` = Metallfarbe des Skins, `dk` ohne Skin). Das Spiel gibt jeder Rolle ihr Material.
- Die Schattierung (Umgebungsverdeckung, 48 Strahlen je Eckpunkt) ist in Blender vorberechnet und liegt als Eckenfarbe (`color`) im Netz: Ritzen und Ecken sind dunkler, ohne dass das Spiel Schatten rechnen muss.
  Die Materialien der Kisten haben dafür `vertexColors:true`. Die Skin-Materialien der Waffen (`wskMats`) dürfen das NICHT bekommen – sie gelten auch für alle Waffen im Match, die keine Eckenfarbe haben.
  Darum benutzen Waffen aus Blender Kopien der Skin-Materialien (`wskVC`: gleiche Bilddatei, `vertexColors` an, `userData.src` zeigt aufs Original, `animateWsk` führt das Leuchten bewegter Skins nach).
  Eine Art (`f`) trennt die Teile: 0 immer, 1 Feinheit (Nieten, Schrauben – nur in hoher Grafikstufe), 2 Zielfernrohr (verschwindet bei Rotpunkt/Kimme), 3 Vorderteil, das bei „langer Lauf“ nach vorn rückt.
- Gespeichert wird klein: Positionen als Int16 (Faktor `q`), Normalen als Int8, Bildpunkte als Uint16, Schattierung als Uint8, Dreiecke als Uint16; Ecken mit gleichen Werten sind zusammengefasst.
  Die Formen (`B3M.geo`) werden einmal aufgebaut, gemeinsam benutzt und nie gelöscht (`userData.sh`, `bx3Free` lässt sie stehen).
- Kisten: Deckelteile sind auf das Scharnier bezogen (`hinge` in der Datei: x 0, y 0,303, z −0,18 m), die Animation dreht nur `lid.rotation.x`. Der Edelstein (Mega, Titan) sitzt im Deckel, Naht und Innenfläche kommen vom Spiel (`GL.seam`, `GL.inn`).
- Waffen: Handschutz, Schaft, Griff und Magazin sind um ihren eigenen Mittelpunkt gebaut (`c` in der Datei = `position` des Netzes), damit `wskApply`, `wskUV` und `wskExtra` (Kristallspitzen, Stacheldraht, Haifischmaul …)
  genauso arbeiten wie beim alten Baukasten.

## Was man ändern darf

Form, Farben der Rollen und Größe der Teile frei – aber Rollennamen, Maße der Kiste (die Kamerafahrt und die Lichtstrahlen hängen daran), Scharnierlage und Mittelpunkte der Gewehrteile beibehalten.
Neue Dreiecke kosten Arbeitsspeicher und Ladezeit auf alten Handys: Die Kisten haben zusammen rund 11 000 Dreiecke, jede Waffe 2 200–4 700 (zusammen rund 35 800) – der Block ist rund 1,3 MB groß; mehr sollte es nicht werden.

## Raketen (seit 0.47)

- Koordinaten: Längsachse z, Spitze bei +z, Mitte der Rakete im Ursprung (wie `rk3RD` im Spiel). Länge, Rumpfhalbmesser, Flossenlage und Farbbänder sind die von `RKRD` – darum bleiben Flamme (`z0`), Leuchtpunkte (`ex`) und Rauchspur an derselben Stelle.
  Ändert sich `RKRD` (Maße einer Rakete), muss `RK` in `raketen_bau.py` mitgeändert und neu gebaut werden; `tests/raketenmodelle.js` prüft Länge, Lage und Breite gegen `RKRD`.
- Jede Rakete hat drei Netze: `m` bemalt (die Farbe jeder Ecke steht im Feld `k` als Verweis auf `pal`, das sind die Namen aus `RKPAINT`; das Spiel rechnet Farbe mal Verdunklung in die Eckenfarbe), `s` Teamfarbe (Material mit der Farbe des Teams,
  Eckenfarbe nur die Verdunklung) und `g` Leuchtteile (Material mit Eigenlicht wie früher, `gc`/`emc` aus `RKRD`). Ein Material für alle `m`-Netze, eines je Team, eines je Leuchtfarbe – wenige Zeichenaufrufe auch bei vielen Raketen in der Luft.
- Warnstreifen und Schachbrett sind keine Bilder mehr, sondern echte Flächen (schräge Streifen bzw. aufgesetzte schwarze Felder, 3 mm erhaben).
- Der Rückfall ohne Datenblock ist die alte Form (`rk3RD`/`rk3Liv`, Drehkörper mit gemalter Lackierung); `rk3Mdl(ty)` gibt dann `null` zurück. `rk3RMats` liefert die Materialien fürs Vorübersetzen (`rk3Warm`).

## Roboterteile (seit 0.48)

- Koordinaten wie in `mkRobot`: y nach oben, die Vorderseite zeigt nach +x, links ist −z, rechts +z, Maße in Metern. Das Netz jedes Teils liegt schon an seinem Platz im Roboter (Ursprung = Ursprung des alten Teils); das Spiel setzt es bei (0, 0, 0) ein.
  Nur der Kugelkörper mit Skin und Gesicht, die 28 Hüte, die Skin-Ausstattung (`skinKit`) und die Waffe bleiben im Spiel – die Hüte folgen später.
- Jedes Teil ist eine Liste von Rollen (`dk` dunkles Material des Spiels, `ac` Zierfarbe des Teams, `ar` Panzerung, `st` Stahl, `sk` Material des Skins); je Rolle ein Netz. Das Spiel gibt jeder Rolle sein vorhandenes Material – es gibt **keine Eckenfarbe, keine vorberechnete Schattierung und keine neuen Materialien**
  (die Skin-Materialien dürfen nie `vertexColors:true` haben, siehe CLAUDE.md). Nur die Hände (`armL`, `armR`) haben Bildpunkte: von oben gesehen auf 0–1 gelegt, damit der gemalte Skin darauf passt.
- Das Leuchtband (`hover`) liegt in einer Rille des Sockels und steht ein Stück heraus (sonst sähe man es nicht); `tests/robotermodelle.js` prüft das. Im Spiel pulsiert es (`hr.scale.setScalar`), die Antennenspitze (`ball`) ebenso – beide bleiben darum eigene Netze und werden von `robotBatch` nicht zusammengefasst.
- Die Teile haben zusammen rund 3 900 Dreiecke (Test: 2 500–5 200) und sind als geteilt markiert (`userData.sh`), ein weiterer Roboter kostet keinen Grafikspeicher. Der Block wächst um rund 95 KB.
- Rückfall ohne Datenblock (oder bei einem fehlerhaften Teil): `rb3Mdl()` meldet den Fehler in der Konsole und gibt `null` zurück, `mkRobot` baut dann die alten Formen (`GEO.base`, `GEO.hover`, `GEO.foot`, …). `GEO.base` und `GEO.hover` brauchen auch die Zombies – nie entfernen.

## Hüte (seit 0.49)

- Koordinaten wie in `mkHat`: y nach oben, die Vorderseite zeigt nach +x, links ist −z, rechts +z, Maße in Metern. Jedes Teil liegt im Koordinatensystem **seiner Gruppe** in `mkHat` (zum Beispiel die Schleife in der Gruppe `bw`, ein Ohr in der Gruppe `e`, die Blüte in `hd`);
  das Spiel setzt es bei (0, 0, 0) ein. Lage und Neigung der Gruppe, Material, Farbe und Animation bleiben im Code – darum läuft jede Animation so wie vorher. Teile, die ein eigenes Objekt mit eigener Drehung brauchen (Horn, Heiligenschein, Partyhut), liegen im Koordinatensystem dieses Objekts.
- Je Teil ein Netz mit **einem** Material des Spiels (keine Rollen, keine Eckenfarbe). Namen: `h<Hut>_<Teil>`, zum Beispiel `h2_petA` (die drei rosa Blütenblätter) und `h2_petB` (die drei weißen). Bildpunkte haben nur Teile mit gemaltem Bild: Einhornhorn (`h6_horn`), Partyhut (`h8_cone`), Zauberhut (`h16_brim`, `h16_cone`) und Pilz (`h17_cap`);
  bei Horn, Partyhut, Zauberhut-Spitze und Pilz ist v die Höhe (oben 1), weil die Streifen bzw. Punkte so liegen.
- Das Spiel liest ein Teil mit `hb3('h1_bow')` (geteilte Form, `userData.sh`), mehrere Teile eines Huts mit `hb3s(…)`; fehlt eines, nimmt genau dieser Hut seine alte Form aus einfachen Körpern (Rückfall in `mkHat`) und die Konsole meldet „Hutteil fehlt“.
  Ohne Datenblock gilt der Rückfall für alle Hüte. Die alten Formen bleiben im Code; nie entfernen.
- Die Teile sind klein (zusammen rund 35 800 Dreiecke für alle 27 Hüte: 1–9 rund 8 100, 10–18 rund 14 300, 19–27 rund 13 300; Test: 30 000–40 000; `huete.json` rund 607 KB); die Spiel-Datei ist damit 6,11 MB groß (Grenze in den Modelltests seit 0.51: 6,2 MB).
- Wer `huete.json` neu baut, prüft, dass die schon veröffentlichten Teile gleich bleiben (Blender kann die Reihenfolge der Eckpunkte ändern, die Dreiecke bleiben gleich); in 0.50 wurden die Einträge der Hüte 1–9 deshalb unverändert aus 0.49 übernommen, in 0.51 die 22 neuen Einträge per Schlüssel zu den 37 vorhandenen gelegt (diese blieben Byte für Byte gleich).
- Bögen in der y-z-Ebene (Goldborte des Piratenhuts, Bügel der Kopfhörer) mit `band_yz` bauen: `taper` wählt seinen Querschnitt je nach Richtung neu und kippt dort, wo die Richtung fast z ist – das gab Zacken.
- Vorschau: `--vorschau Ordner` stellt jeden Hut so auf den Kugelkörper, wie das Spiel es tut (Lage der Gruppen in `PLACE`); wer Gruppen im Spiel verschiebt, muss `PLACE` mit ändern. Die Streifenbilder (Horn, Partyhut) zeigt die Vorschau nur einfarbig.
