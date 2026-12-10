# Kisten und Sturmgewehr aus Blender (seit 0.42)

Die vier Kisten (Blech, Groß, Mega, Titan) und das Sturmgewehr, das die Kisten-Animation bei Waffenskins zeigt, sind in Blender modelliert.
Das Spiel bleibt eine einzige Datei: Die fertigen Formen stecken als kleiner Datenblock `<script type="text/plain" id="mdl3d">` (rund 390 KB JSON) in `Blechduell.html`,
und zwar VOR dem Spielskript, direkt hinter dem Film-Block `#introVid`. `bx3Mdl()` liest ihn beim ersten Gebrauch und leert ihn (spart Arbeitsspeicher).
Fehlt der Block oder ist er defekt, baut das Spiel die Kisten wie vor 0.42 aus Quadern und das Gewehr mit `wpnModel('ak', …)` – ohne Fehlermeldung (`tests/kistenmodelle.js`, Abschnitt 5).

## Dateien

- `kisten_bau.py` – baut die Kisten in Blender (abgeschrägte Kanten, Nieten, Griffe, Bügel, Krone, Titan-Beschläge) und schreibt `kisten.json`. Enthält die gemeinsamen Helfer
  (`rbox`, `cyl`, `dome`, `tube`, `panel`, `bvh_of`, `fertig` …), die `waffen_bau.py` mitbenutzt.
- `waffen_bau.py` – baut das AK (Gehäuse, Handschutz, Schaft, Griff, Magazin, Lauf, Gasrohr, Mündungsbremse, Visier, Nieten) und schreibt `waffen.json`.
- `kisten.json`, `waffen.json` – die Ergebnisse (Eckpunkte, Normalen, Bildpunkte, Schattierung und Dreiecke als Base64 in Textform).
- `einbetten.py` – steckt beide Dateien als `#mdl3d` in `Blechduell.html` (die Waffe unter dem Schlüssel `w`) oder ersetzt den vorhandenen Block.

## Neu bauen

```
cd projekt
blender -b -P tools/kisten/kisten_bau.py -- tools/kisten/kisten.json [vorschau.png]
blender -b -P tools/kisten/waffen_bau.py -- tools/kisten/waffen.json [vorschau.png]
python3 tools/kisten/einbetten.py
python3 tools/dev/pruefe.py && node tests/kistenmodelle.js
```

Mit einem dritten Wort (Dateiname der Vorschau) rendert Blender (Cycles, 4 Kerne, ohne Entrauschen) ein Bild zum Ansehen. Blender 4.0 reicht, es braucht keine Zusatzpakete.
Fotos aus dem Spiel selbst: Kiste öffnen mit `__T.openBox('t', [...])` und Bildschirmfoto (siehe Aufrufe in `tests/kiste.js`; `L.open({txs:2})` rechnet wie auf einem echten Gerät).

## Wie die Formen ins Spiel kommen

- Koordinaten wie im Spiel: y nach oben, Vorderseite der Kiste bei +z, Mündung des Gewehrs bei −z. Maße in Metern (Kiste 0,5 × 0,27 × 0,36 m ohne Griffe, Gewehr rund 0,8 m lang).
- Jedes Teil ist nach seiner **Rolle** getrennt (Kisten: `dk` dunkel, `pl` Blech in Kistenfarbe, `trim` Beschlag, `gold` Zierteil, `F`/`S`/`T` bemalte Felder vorn+hinten/Seiten/Deckel, `lock` leuchtend;
  Gewehr: `shell`, `hand`, `stock` = Muster des Waffenskins, `body`, `grip`, `mag` = Zweitfarbe, `metal`, `tip` = Metallfarbe des Skins, `dk` ohne Skin). Das Spiel gibt jeder Rolle ihr Material.
- Die Schattierung (Umgebungsverdeckung, 48 Strahlen je Eckpunkt) ist in Blender vorberechnet und liegt als Eckenfarbe (`color`) im Netz: Ritzen und Ecken sind dunkler, ohne dass das Spiel Schatten rechnen muss.
  Die Materialien der Kisten haben dafür `vertexColors:true`. Die Skin-Materialien der Waffen (`wskMats`) dürfen das NICHT bekommen – sie gelten auch für alle Waffen im Match, die keine Eckenfarbe haben.
  Darum benutzt `bx3Ak` Kopien der Skin-Materialien (gleiche Bilddatei, Leuchten wird im Takt des Originals nachgeführt) und gibt sie in `free()` wieder frei.
- Gespeichert wird klein: Positionen als Int16 (Faktor `q`), Normalen als Int8, Bildpunkte als Uint16, Schattierung als Uint8, Dreiecke als Uint16; Ecken mit gleichen Werten sind zusammengefasst.
  Die Formen (`B3M.geo`) werden einmal aufgebaut, gemeinsam benutzt und nie gelöscht (`userData.sh`, `bx3Free` lässt sie stehen).
- Kisten: Deckelteile sind auf das Scharnier bezogen (`hinge` in der Datei: x 0, y 0,303, z −0,18 m), die Animation dreht nur `lid.rotation.x`. Der Edelstein (Mega, Titan) sitzt im Deckel, Naht und Innenfläche kommen vom Spiel (`GL.seam`, `GL.inn`).
- Gewehr: Handschutz, Schaft, Griff und Magazin sind um ihren eigenen Mittelpunkt gebaut (`c` in der Datei = `position` des Netzes), damit `wskApply`, `wskUV` und `wskExtra` (Kristallspitzen, Stacheldraht, Haifischmaul …)
  genauso arbeiten wie beim alten Baukasten-Gewehr.

## Was man ändern darf

Form, Farben der Rollen und Größe der Teile frei – aber Rollennamen, Maße der Kiste (die Kamerafahrt und die Lichtstrahlen hängen daran), Scharnierlage und Mittelpunkte der Gewehrteile beibehalten.
Neue Dreiecke kosten Arbeitsspeicher und Ladezeit auf alten Handys: Die Kisten haben zusammen rund 11 000 Dreiecke, das Gewehr rund 3 500 – die Datei sollte deutlich unter 1 MB bleiben.
