# Leistung (Fassung R-4.16, 2.1.2027)

**Zwei Arten von Zahlen, bitte nie vermischen:**

- **Gezählt in der Nachbildung** (`tests/mock.luau`): wie viele Teile, Lichter und neue Dinge das Spiel verlangt. Die Abschnitte 1 bis 4 und 7 sind von dieser Art. Sie zeigen sicher, ob etwas mehr oder weniger wurde, aber **keine Bilder pro Sekunde**.
- **Gemessen in echtem Roblox Studio** auf einem MacBook: Abschnitt 9. Alle 20 Karten laufen dort auf allen drei Stufen mit rund 60 Bildern pro Sekunde, mehr zeigt der Bildschirm nicht an.
- **Schwache Geräte:** Dafür gibt es noch keine Zahl. Das MacBook ist kein schwaches Gerät. Dafür ist der Leistungstest da (Abschnitt 5).

## 1. Die größten Verbesserungen

1. **Klassik stand zwischen zwei Runden kurz still.** In einem einzigen Bild entstand eine ganze Karte mit rund 6.500 Dingen. Jetzt entsteht die nächste Karte nebenher in kleinen Stücken, in keinem Bild mehr als 550 Dinge.
2. **Matchstart:** Alle Kämpfer erschienen im selben Bild, das waren 1.800 bis 2.450 neue Dinge auf einmal. Jetzt kommen sie in 0,1 bis 0,2 Sekunden nacheinander, höchstens 650 je Bild.
3. **Zombie-Karte „Sperrwerk“:** Möbel und Zierde anderer Stockwerke und weit entfernter Räume werden nicht mehr gezeichnet. Auf „Niedrig“ sind das 36 % weniger Teile, auf „Mittel“ 26 %, auf „Hoch“ 18 %.
4. **„Mittel“ auf allen 20 Karten 10 bis 19 % weniger Teile:** Kleinteile wie Schrauben, Kabel und Steinchen verschwinden dort, wo sie nur noch ein Bildpunkt wären. „Hoch“ ist unverändert.
5. **Auren werden wiederverwendet.** Nach jedem Tod wurde eine Aura aus bis zu 1.200 Dingen neu gebaut. Jetzt zieht dieselbe Aura auf die neue Figur um.
6. **Speicher:** Nach jedem Kartenwechsel blieben 135 bis 400 abgebaute Teile für immer im Speicher. Jetzt bleibt keins.
7. **„Auto“ beginnt richtig:** Wer in Roblox selbst eine niedrige Grafik eingestellt hat (Stufe 1 und 2), startet auf „Niedrig“, mit 3 und 4 höchstens auf „Mittel“. Vorher zählte nur, ob es ein Handy ist.

## 2. Vorher und nachher: sichtbare Teile je Karte und Stufe

R-4.14 → R-4.15, an sechs Plätzen jeder Karte gezählt (Durchschnitt), mit allen Kämpfern. Auf „Hoch“ schwanken die Zahlen nur durch die Ausrüstung der Roboter.

| Karte | Hoch | Mittel | | Niedrig | |
|---|---|---|---|---|---|
| Großstadt | 15.179 → 15.185 | 9.202 → 7.529 | −18 % | 4.103 → 3.943 | −4 % |
| Frostfestung | 15.076 → 15.127 | 8.994 → 7.279 | −19 % | 3.388 → 3.370 | −1 % |
| Tempelruinen | 14.716 → 14.678 | 9.451 → 8.021 | −15 % | 3.930 → 3.739 | −5 % |
| Neon-Distrikt | 14.305 → 14.306 | 8.450 → 7.016 | −17 % | 3.617 → 3.440 | −5 % |
| Vulkankrater | 13.070 → 13.033 | 7.561 → 6.351 | −16 % | 3.677 → 3.563 | −3 % |
| Schrottplatz | 11.253 → 11.242 | 6.367 → 5.603 | −12 % | 2.493 → 2.414 | −3 % |
| Containerhafen | 11.011 → 11.041 | 6.064 → 5.440 | −10 % | 2.189 → 2.153 | −2 % |
| Turmarena | 11.002 → 10.956 | 6.150 → 5.541 | −10 % | 2.511 → 2.457 | −2 % |
| Dachgarten | 10.958 → 10.893 | 6.532 → 5.800 | −11 % | 2.259 → 2.231 | −1 % |
| Kirschgarten | 10.888 → 10.870 | 6.992 → 6.279 | −10 % | 2.629 → 2.630 | gleich |
| Neonkreuzung | 10.815 → 10.819 | 6.108 → 5.526 | −10 % | 2.336 → 2.313 | −1 % |
| Tempelhof | 10.854 → 10.815 | 6.719 → 5.935 | −12 % | 2.413 → 2.353 | −2 % |
| Mondbasis | 10.347 → 10.342 | 5.736 → 5.079 | −11 % | 2.377 → 2.306 | −3 % |
| Lavagrube | 10.305 → 10.301 | 6.033 → 5.450 | −10 % | 2.521 → 2.484 | −1 % |
| Atomsiedlung | 10.253 → 10.257 | 6.027 → 5.304 | −12 % | 2.268 → 2.261 | gleich |
| Werkhalle | 10.109 → 10.156 | 6.087 → 5.434 | −11 % | 2.409 → 2.393 | −1 % |
| Wüstenfort | 9.541 → 9.520 | 5.752 → 5.098 | −11 % | 2.326 → 2.284 | −2 % |
| Kristallhöhle | 9.229 → 9.270 | 5.745 → 5.166 | −10 % | 2.853 → 2.759 | −3 % |
| Gletscher | 9.232 → 9.215 | 5.943 → 5.305 | −11 % | 2.284 → 2.205 | −3 % |
| Polarstation | 8.828 → 8.827 | 5.748 → 4.997 | −13 % | 2.265 → 2.183 | −4 % |
| Raketenfeld | 13.596 → 13.597 | 8.143 → 7.528 | −8 % | 4.340 → 4.115 | −5 % |
| Lobby | 8.362 → 8.362 | 6.346 → 6.346 | gleich | 3.520 → 3.520 | gleich |
| Sperrwerk (Zombies) | 11.017 → 9.039 | 9.698 → 7.214 | −26 % | 8.247 → 5.316 | −36 % |

Auf „Hoch“, Stand R-4.15 (an diesen Werten wurde nichts gespart, damit das Bild gleich bleibt):

| Karte | Schattenwerfer | Lichter | Teilchen | Durchsichtiges | Dreiecke (geschätzt) |
|---|---|---|---|---|---|
| Großstadt | 530 | 43 | 339 | 21 | 421.000 |
| Frostfestung | 563 | 21 | 260 | 76 | 375.000 |
| Tempelruinen | 548 | 28 | 169 | 29 | 396.000 |
| Neon-Distrikt | 499 | 46 | 270 | 197 | 351.000 |
| Vulkankrater | 448 | 46 | 746 | 20 | 331.000 |
| Schrottplatz | 256 | 35 | 350 | 24 | 324.000 |
| Containerhafen | 239 | 19 | 255 | 18 | 313.000 |
| Turmarena | 279 | 29 | 76 | 54 | 263.000 |
| Dachgarten | 235 | 20 | 60 | 10 | 361.000 |
| Kirschgarten | 252 | 20 | 1.200 | 35 | 333.000 |
| Neonkreuzung | 226 | 33 | 258 | 153 | 308.000 |
| Tempelhof | 305 | 17 | 103 | 35 | 304.000 |
| Mondbasis | 255 | 36 | 40 | 38 | 423.000 |
| Lavagrube | 253 | 35 | 418 | 16 | 296.000 |
| Atomsiedlung | 264 | 20 | 120 | 44 | 351.000 |
| Werkhalle | 286 | 34 | 344 | 15 | 292.000 |
| Wüstenfort | 285 | 21 | 93 | 26 | 357.000 |
| Kristallhöhle | 246 | 36 | 60 | 13 | 271.000 |
| Gletscher | 254 | 21 | 163 | 68 | 246.000 |
| Polarstation | 256 | 21 | 444 | 40 | 276.000 |
| Raketenfeld | 517 | 47 | 816 | 149 | 342.000 |
| Lobby | 927 | 52 | 648 | 48 | – |

Zum Vergleich: Roblox nennt in seiner Anleitung 1.000.000 Dreiecke und 1.000 Zeichen-Aufrufe als Beispiel für eine Warnschwelle. Die Dreiecke liegen überall unter der Hälfte. Zeichen-Aufrufe kann nur echtes Roblox zählen (Abschnitt 9).

## 3. Vorher und nachher: im laufenden Spiel

| Was | vorher | nachher |
|---|---|---|
| Klassik, neue Karte zwischen den Runden: neue Dinge in einem Bild | 6.518 | höchstens 547 |
| Matchstart Jeder gegen jeden: neue Dinge in einem Bild | 1.805 | 550 |
| Matchstart Team-Deathmatch | 2.286 | 564 |
| Matchstart Klassik | 1.844 | 550 |
| Matchstart Kopfgeld | 2.457 | 646 |
| Matchstart Raketenkrieg | 1.924 | 1.407 |
| Teile abgebauter Karten, die im Speicher bleiben | 135 bis 400 je Karte | 0 |
| Roboter fällt und kommt wieder: neue Dinge | 330 bis 502 | 339 bis 391 |
| Aura beim Wiederkommen | neu gebaut (bis 1.200 Dinge) | zieht um (0 neue Dinge) |

Rechenzeit der Skripte je Bild auf „Mittel“ (Server und ein Spieler zusammen, 45 Sekunden, gleicher Startwert, nebenher lief nichts). Nur der Vergleich zählt: Echtes Roblox rechnet anders schnell, und Zeichnen ist hier nicht dabei.

| Spielart | vorher | nachher |
|---|---|---|
| Zombies | 1,28 ms | 0,97 ms (ein Viertel weniger) |
| Jeder gegen jeden, Großstadt | 1,45 ms | 1,40 ms (praktisch gleich) |
| Raketenkrieg | 1,60 ms | 1,65 ms (praktisch gleich) |

Der größte Posten ist in den letzten beiden die Kampf-Rechnung des Servers für die Bots, etwa 0,6 bis 0,7 ms.

Schlimmster Fall:

| Was | Ergebnis |
|---|---|
| 60 Explosionen hintereinander, Großstadt | höchstens 38 / 18 / 8 Effekt-Teile zusätzlich (Hoch / Mittel / Niedrig), höchstens 15 neue Dinge je Bild |
| 60 Explosionen hintereinander, Raketenfeld | 29 / 21 / 15 Effekt-Teile |
| Zombies, Welle 75: 20 Zombies und 2 Bosse | 10.895 / 8.615 / 5.357 sichtbare Teile |
| Daten je Spieler | 2,3 bis 2,7 KB je Sekunde, Raketenkrieg 4,1 bis 4,3, Zombies 1,0 |
| 60 Minuten am Stück | Der Speicher wächst am Anfang (Menüs, Töne und Muster entstehen beim ersten Gebrauch). Die eine Stelle, die immer weiter wuchs, ist behoben |

## 4. Die zehn größten Bremsen, Stand vor R-4.15

| Platz | Bremse | Zahl | Was daraus wurde |
|---|---|---|---|
| 1 | Viele einzelne Teile je Karte | bis 15.348 auf „Hoch“, 9.214 auf „Mittel“ | auf „Mittel“ im Schnitt 12 % weniger |
| 2 | Ganze Karte in einem Bild (Klassik) | 6.518 neue Dinge | behoben |
| 3 | Alle Figuren im selben Bild | bis 2.457 neue Dinge | behoben, Raketenkrieg halb |
| 4 | Sperrwerk zeichnet alle Stockwerke | 8.247 Teile auf „Niedrig“ | 5.316 |
| 5 | Auren nach jedem Tod neu | bis 1.200 Dinge je Aura | behoben (erst beim ersten Erscheinen wird gebaut) |
| 6 | Schattenwerfer | Sperrwerk 1.593, Lobby 927, große Karten um 550 | gelassen: In echtem Roblox kosten sie auf dem MacBook kein Bild pro Sekunde |
| 7 | Vorgebaute Karte steht schon während der Lobby | zusammen 18.442 Teile auf „Hoch“ | gelassen: Sie steht weit weg hinter der geschlossenen Halle und spart den Hänger beim Matchstart |
| 8 | Publikum am Rand bewegen | größter Posten der Rechenzeit auf „Hoch“ | schon vorher begrenzt: nur im Blickfeld, ferne jedes dritte Bild |
| 9 | Teilchen | Kirschgarten 1.200, Vulkankrater 746 | gelassen, auf schwachen Geräten greifen die Stufen |
| 10 | Reste alter Karten im Speicher | 135 bis 400 Teile je Karte | behoben |

**Geprüft und nichts zu tun:** Von rund 11.500 Teilen auf der Neonkreuzung lösen nur 229 Berührungen aus (Wände, Kisten, Figuren), reine Zierde keine. Effekte, Kugeln, Trümmer und Töne kommen aus festen Vorräten. Ferne Roboter werden seltener bewegt, hinter der Kamera gar nicht.

**Geprüft und gelassen:**

- **Welt nur in der Nähe laden (Streaming):** Der größte Teil der Zierde entsteht auf dem Gerät des Spielers; den lädt Roblox nie nach oder aus. Gespart würden also nur die 4.000 bis 7.000 Teile vom Server. Dafür könnten Treffer, Bots, die Zuschauer-Kamera und die lenkbaren Raketen auf Teile stoßen, die beim Spieler noch fehlen. Der Gewinn ist das Risiko nicht wert.
- **Kleinteile der Lobby ausblenden:** ausprobiert, brachte nur 4 bis 5 % und wurde zurückgenommen.
- **Unsichtbares auf „Hoch“ entfernen:** Nur 220 von 9.208 Zierteilen sieht man nie, alle in Zimmern hinter Fenstern.

## 5. So machst du den Leistungstest

1. Spiel starten, in der **Lobby** bleiben, allein auf dem Server.
2. Großes Menü → **Mehr** → **Besitzer** → **Leistungstest**, eine Karte antippen.
3. Rund 70 Sekunden nichts anfassen (bei Zombies rund 100, dort wird erst gemessen, wenn sie da sind). Die Kamera fährt immer denselben Weg, Bots kämpfen, alle 3 Sekunden knallt es.
4. Die **Tafel abfotografieren** (Gerät, Stufe, Bilder pro Sekunde, schlechteste 1 %, längster Hänger, Speicher, Ping).

**Geräte, das Wichtigste zuerst:** das älteste Handy, das du bekommst; ein alter Laptop; ein normales Handy; dein eigener Rechner; eine Konsole.
**Karten:** immer **Großstadt** (die meisten Teile), **Raketen** und **Zombies**. Wenn Zeit ist, auch Neon (viel Licht) und Tempel.
**Einstellung:** Grafik auf „Auto“ lassen. Auf dem schwächsten Gerät Großstadt noch einmal mit „Niedrig“.
**Schick mir:** die Fotos der Tafeln und den Namen des Geräts. Mehr braucht es nicht.

Die Ziele aus dem Auftrag (die Spalte „Hänger“ ist mein Vorschlag):

| Gerät | Bilder pro Sekunde | Hänger höchstens |
|---|---|---|
| normaler PC, Konsole | stabil 60 | 50 ms |
| schwacher PC | mindestens 45, Ziel 60 | 100 ms |
| mittleres Handy | 60 | 50 ms |
| schwaches Handy | stabil 30, ohne Absturz | 100 ms |

Ob diese Ziele erreicht sind, weiß vor den Fotos niemand.

## 6. Was noch bremst, und was nur echte Geräte zeigen

- **Raketenkrieg, Matchstart:** noch 1.407 neue Dinge in einem Bild, weil das große Zeichen einer Basis in einem Stück entsteht. Auf „Niedrig“ gibt es das Zeichen nicht.
- **„Hoch“ bleibt teuer:** bis 15.200 Teile. Das ist Absicht, denn „Hoch“ sollte genau gleich aussehen.
- **Lobby:** 927 Schattenwerfer, und die nächste Karte steht schon bereit.
- **Nur auf schwachen Geräten messbar:** ob die Bilder pro Sekunde reichen, Wärme und Akku, Absturz bei 2 bis 3 GB Speicher, Ruckler beim Nachladen von Tönen und Bildern.
- **Klassik:** Nach der Wahl geht es jetzt etwa 1 bis 2 Sekunden später weiter als früher, dafür ohne Stillstand.
- **In echtem Roblox noch nicht angesehen:** die Aura nach dem Tod im Match, der Rundenwechsel in Klassik, der Matchstart Bild für Bild und die Tafel des Leistungstests. Die Vergleichsbilder in Abschnitt 7 stammen aus dem eigenen Malprogramm.

## 7. Bildvergleich auf „Mittel“

Alle 20 Karten, je zwei Blicke aus Spielerhöhe, R-4.14 gegen R-4.15, gemalt mit dem eigenen Malprogramm und Punkt für Punkt verglichen. Ohne Schatten gemalt, weil das Spiel auf „Mittel“ keine Schatten zeichnet:

- Je Blick sind höchstens 0,16 % der Bildpunkte leicht anders und höchstens 0,08 % deutlich.
- Jedes Kleinteil, das auf „Mittel“ verschwindet, ist mindestens 40 Studs entfernt und höchstens 3 Bildpunkte breit (bei 1.280 mal 720). Lange Drähte und Stangen sind bis 38 Bildpunkte lang, alles über 10 ist dabei dünner als ein Bildpunkt.
- Malt man mit Schatten, weichen bis zu 5 % der Punkte ab. Das liegt am Malprogramm, es rechnet Schatten bei weniger Teilen anders aus.
- Nicht im Bild verglichen: Raketenfeld, Zombie-Karte, Lobby, Kampf und Skins, dazu „Niedrig“.

## 8. Feste Grenzen, damit es so bleibt

`tests/leistung.sh` zählt jede Karte, die Lobby und das Raketenfeld auf allen Stufen und wird rot, sobald etwas über seiner Grenze liegt: Teile, Schattenwerfer, Lichter, Teilchen, Durchsichtiges, neue Dinge je gefallenem Roboter, Daten je Spieler. `zmkarte` tut dasselbe für das Sperrwerk, `rundenwechsel` für Matchstart, Kartenwechsel und Speicherreste, `ruckeln` für die Arbeit je Bild und die Anfangsstufe, `leistungstest` für den Test selbst.

## 9. In echtem Roblox Studio gemessen (2.1.2027, MacBook mit A18 Pro und 8 GB)

Gemessen im Testlauf von Studio mit Bots, kleines Fenster (rund 800 mal 500 Punkte), Grafikstufe 10. Ein **Zeichen-Aufruf** ist ein einzelner Auftrag an die Grafikkarte: Je weniger, desto leichter hat es ein schwaches Gerät. Auf einem großen Bildschirm und auf einem Handy sind die Zahlen andere.

**Was dabei auffiel:** Die großen Bestien am Boden und auf den Fahnen bestehen aus vielen gemalten Linien. Roblox zeichnete jede Linie einzeln, und allein diese Bilder kosteten mehr als die halbe Karte. Seit R-4.16 wird jedes dieser Bilder zu **einem** flachen Bild zusammengefasst (`CanvasGroup`). Es sieht gleich aus.

Der faire Vergleich, Kirschgarten auf „Hoch“, im selben Fenster, einmal mit und einmal ohne Zusammenfassen:

| | ohne | mit (R-4.16) |
|---|---|---|
| 9 Sekunden im Kreis laufen, Zeichen-Aufrufe im Schnitt | 705 | 248 |
| dabei höchstens | 1.008 | 365 |
| Dreiecke im Schnitt | 436.000 | 207.000 |
| Kartenmitte von nah, Zeichen-Aufrufe | 498 | 210 bis 261 |
| Bilder pro Sekunde | 60 | 60 |

Andere Orte mit R-4.16: Lobby beim Start 398 Zeichen-Aufrufe und 76.000 Dreiecke, eigene Raketen-Basis mit offenem Menü 219 und 202.000, Zombie-Räume 24 bis 51 und höchstens 10.000.

**Alle 20 Karten mit R-4.15**, also noch vor dem Zusammenfassen: Zeichen-Aufrufe / Dreiecke, jeweils der höhere Wert aus zwei Blicken quer über die Karte. Überall rund 60 Bilder pro Sekunde, kurz nach dem Umschalten der Stufe einzelne Werte ab 54,7.

| Karte | Hoch | Mittel | Niedrig |
|---|---|---|---|
| Werkhalle | 563 / 322.000 | 395 / 204.000 | 38 / 6.000 |
| Neonkreuzung | 512 / 389.000 | 362 / 213.000 | 61 / 30.000 |
| Tempelhof | 610 / 697.000 | 448 / 415.000 | 78 / 61.000 |
| Mondbasis | 552 / 381.000 | 407 / 270.000 | 72 / 48.000 |
| Gletscher | 556 / 566.000 | 410 / 416.000 | 95 / 51.000 |
| Wüstenfort | 520 / 725.000 | 402 / 483.000 | 84 / 54.000 |
| Lavagrube | 524 / 526.000 | 440 / 384.000 | 65 / 26.000 |
| Dachgarten | 477 / 720.000 | 345 / 502.000 | 87 / 40.000 |
| Containerhafen | 763 / 557.000 | 617 / 424.000 | 96 / 51.000 |
| Kirschgarten | 771 / 638.000 | 598 / 371.000 | 59 / 52.000 |
| Kristallhöhle | 522 / 452.000 | 385 / 295.000 | 41 / 15.000 |
| Turmarena | 545 / 368.000 | 406 / 232.000 | 46 / 8.000 |
| Polarstation | 545 / 550.000 | 434 / 433.000 | 87 / 47.000 |
| Schrottplatz | 637 / 388.000 | 429 / 228.000 | 58 / 23.000 |
| Großstadt | 463 / 159.000 | 317 / 72.000 | 55 / 25.000 |
| Neon-Distrikt | 387 / 210.000 | 274 / 64.000 | 54 / 23.000 |
| Tempelruinen | 478 / 556.000 | 396 / 323.000 | 72 / 64.000 |
| Frostfestung | 359 / 351.000 | 294 / 242.000 | 54 / 12.000 |
| Vulkankrater | 375 / 315.000 | 336 / 234.000 | 76 / 33.000 |
| Atomsiedlung | 489 / 650.000 | 353 / 445.000 | 62 / 42.000 |

Mit R-4.16 nachgemessen sind Kirschgarten, Neon-Distrikt, Tempelruinen und Frostfestung (höchstens 328, 173, 238 und 195 Zeichen-Aufrufe auf „Hoch“). Die anderen Karten haben dieselbe Art Bodenbild, sind aber nicht einzeln nachgemessen.
