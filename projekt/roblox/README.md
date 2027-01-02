# Blechduell für Roblox (Fassung R-4.16)

Das ist Blechduell als **eigenes Roblox-Spiel**, neu geschrieben in der Roblox-Sprache Luau.
Zahlen, Karten und Regeln stammen aus Blechduell 0.53.0-beta.

**Stand der Prüfung:** Seit dem 22.12. läuft das Spiel in echtem Roblox Studio (Windows, seit R-3.2 auch auf einem MacBook): Es startet ohne rote Zeile,
Lobby und Match laufen dort mit rund 60 Bildern pro Sekunde. Zwei Spieler auf einem lokalen Server sind geprüft (R-3.2).
Für R-3.3 liefen dort alle 20 Karten, alle 7 Spielarten bis zur Siegerehrung, alle Menüseiten in allen 22 Sprachen und alle 36 Auren ohne Fehlermeldung (24.12., Bildschirm gesperrt: geprüft ist der Ablauf).
Mit Bildern in Studio angesehen (R-4.15 und R-4.16, 2.1.2027): Lobby mit Portalen, Großstadt, Kirschgarten, Raketenfeld, Basis-Menü, Einschlag des Titan, Ende einer Basis, Granaten-Loch in einer Wand, sieben Zombie-Räume, zwölf Skins, Liste der Fähigkeiten, Hauptmenü. Die übrigen Karten sind dort gemessen, aber nicht Bild für Bild angesehen. **Dort noch gar nicht angesehen:** Gang und Sprung in Bewegung, Gesten ab Seite 2, Zombie-Eingänge und Bosse, Hubschrauber, Parcours, Truhen mit Stoff, Menüs in Handy-Größe. Töne hat noch niemand abgehört.
Letzte volle Prüfung in der Nachbildung (R-4.16, 2.1.2027): 98 von 99 Reihen grün. Rot war in `zierwerk` die Regel „kein schwarzer Himmel im Portal“, weil der Himmel des roten Portals jetzt mit Absicht dunkel ist. Sie verlangt nun stattdessen mindestens vier helle Lichtbahnen davor, von beiden Seiten (es sind mindestens zwölf); ohne die Bahnen wird sie rot. Danach wiederholt: grün. Acht lange Testspiele liefen zuletzt für R-4.15 (Startwerte 1562 bis 1569, alle grün); seitdem hat sich an Server, Bots und Ablauf nichts geändert, nur am Aussehen.
Noch nicht geprüft: echte Handys und Controller, 8 echte Spieler, Speichern im veröffentlichten Spiel, die 20 neuen Sprachen durch Muttersprachler.
Meldungen aus dem Fenster „Ausgabe“ (Output) helfen beim Beheben.

## So startest du es

1. **Roblox Studio** installieren (kostenlos, create.roblox.com) und mit deinem Roblox-Konto anmelden.
2. Die Datei **`Blechduell-Roblox.rbxlx`** aus diesem Ordner herunterladen und in Roblox Studio öffnen
   (Datei → Aus Datei öffnen).
3. Oben auf **Spielen** (Play) drücken. Du landest in der **Lobby** (einer großen Halle) und siehst deinen Roboter von hinten: Lauf auf eines der sieben Portale (jede Spielart hat ihr eigenes), um für Spielart und Karte zu stimmen – kurz nach der ersten Stimme startet das Match. An den sechs Geräten (Taste E) öffnest du Arsenal, Skins, Kisten, Aufgaben, Blech-Pass und Profil.
4. Unten das Fenster **Ausgabe** (Ansicht → Ausgabe) offen lassen. Dort steht „[Blechduell] Server gestartet“.
   Rote Zeilen sind Fehler – bitte kopieren und schicken.

### Damit der Fortschritt gespeichert wird

Im veröffentlichten Spiel geht das von selbst. Nur wer das Speichern in Studio testen will, lädt eine **getrennte Testfassung** hoch
(Datei → In Roblox veröffentlichen) und schaltet dort in den Spiel-Einstellungen unter **Sicherheit** „Studio-Zugriff auf API-Dienste“ ein.
Beim echten Spiel aus lassen: Studio ändert sonst die Spielstände der echten Spieler. In Studio ohne das läuft alles, aber Level und Coins gelten nur bis zum Verlassen (im Fenster Ausgabe steht dann ein Hinweis).

### Empfohlene Einstellungen beim Veröffentlichen

- Höchstzahl Spieler je Server: **8**
- Avatar-Typ ist egal: Alle spielen als Blechduell-Roboter, nicht mit dem eigenen Roblox-Avatar.

## Blender-Modelle einfügen (seit R-0.7)

Ohne diesen Schritt läuft das Spiel auch: Roboter, Waffen und Hüte sind seit R-1.7 und R-2.3 im Spiel selbst fein gebaut und bewegen sich.
Ein eingefügtes Blender-Modell ersetzt sein eingebautes Gegenstück (ein Blender-Hut steht still).
Mit den Modellen sehen sie aus wie im Browser-Spiel. Du musst nichts programmieren: Das Spiel erkennt jedes Modell
am **Namen**, stellt Größe, Lage und Farben selbst ein und nimmt für alles, was fehlt, weiter die Klötze.

**Wichtig:** Dieser Weg ist in der Cloud nicht ausprobiert (dort gibt es kein Roblox Studio). Fang deshalb mit **einer**
Waffe an und schick mir ein Bildschirmfoto, bevor du alle 47 Dateien einfügst.

1. Entpacke `modelle/Blechduell-Modelle.zip` (liegt in diesem Ordner). Darin sind drei Ordner:
   `Waffen` (11 Dateien), `Roboter` (9) und `Huete` (27) – je Modell eine `.obj`-Datei und eine `.mtl`-Datei daneben.
2. Öffne dein Spiel in Roblox Studio. Rechts im **Explorer** findest du `ReplicatedStorage` → `Modelle` mit den drei
   leeren Ordnern `Waffen`, `Huete` und `Roboter`.
3. Oben im Menü: **Start (Home) → 3D importieren (Import 3D)**. Wähle eine Datei, zum Beispiel `Waffen/ak.obj`.
4. Im Fenster, das aufgeht: nichts umbenennen, „In Arbeitsbereich einfügen“ (Insert in Workspace) eingeschaltet lassen,
   dann **Importieren**. Studio lädt die Form in dein Roblox-Konto hoch (das kostet nichts) und stellt ein Modell namens
   `ak` in den `Workspace`.
5. Zieh dieses Modell im Explorer mit der Maus nach `ReplicatedStorage` → `Modelle` → `Waffen`.
   (Hüte nach `Huete`, Roboterteile nach `Roboter`.)
6. Prüfe den **Namen**: Er muss genau so heißen wie die Datei ohne Endung – `ak`, `Hut07_Krone`, `Schweber`.
   Die Teile darin heißen wie in der Datei (`shell`, `grip`, `t1`, `ac` …); daran erkennt das Spiel die Farbe. Nicht umbenennen.
7. Drück **Spielen**. Die Waffe sollte jetzt das Blender-Modell sein. Ist sie es nicht, schau ins Fenster **Ausgabe**:
   Dort steht eine Zeile, die mit `[Blechduell]` beginnt und sagt, was nicht gepasst hat.
8. Wenn die eine Waffe stimmt: die übrigen Dateien genauso. Du kannst im Datei-Fenster mehrere auf einmal auswählen.
9. **Modelle sichern:** Rechtsklick auf den Ordner `Modelle` → **In Datei speichern…** (Save to File) → `Modelle.rbxm`.
   Wenn du später eine neue `Blechduell-Roblox.rbxlx` von mir öffnest, sind die Modelle darin nicht enthalten:
   Rechtsklick auf `ReplicatedStorage` → **Aus Datei einfügen…** (Insert from File) → `Modelle.rbxm`. Der leere Ordner
   `Modelle` darf daneben stehen bleiben – das Spiel durchsucht beide.

Was die Namen bedeuten:

| Ordner | Namen | Wirkung |
|---|---|---|
| `Waffen` | `blaster`, `pistol`, `deagle`, `smg`, `shotgun`, `ak`, `m4`, `sniper`, `lmg`, `rpg`, `jagd` | ersetzt die Klotz-Waffe in der eigenen Hand und an jedem Roboter |
| `Roboter` | `Antenne`, `Antennenkugel` | ersetzt den gleichnamigen Klotz am Roboter. Die übrigen Teile (`Sockel`, `Schweber`, `HandL` …) gehören zur alten, breiten Gestalt und werden seit R-1.7 nicht mehr benutzt |
| `Huete` | `Hut01_Schleife` … `Hut27_MiniRakete` | ersetzt den Hut aus Grundformen |

Wenn etwas schief aussieht (zu groß, verdreht, falsche Farbe): Bildschirmfoto und die `[Blechduell]`-Zeilen aus der Ausgabe
an mich – die Zahlen dafür stehen in `src/shared/ModellDaten.luau` (wird von `tools/modelle.py` erzeugt).

## Neu in R-4.16: In echtem Roblox gemessen und nachgebessert (2.1.2027)

Alle 20 Karten liefen in echtem Roblox Studio auf allen drei Stufen mit rund 60 Bildern pro Sekunde (MacBook, kein schwaches Gerät). Die Messwerte stehen in [LEISTUNG.md](LEISTUNG.md), Abschnitt 9. Was dabei auffiel, ist behoben:

- **Bodenbilder und Fahnen kosten fast nichts mehr:** Jede gemalte Bestie ist jetzt ein einziges flaches Bild statt vieler einzelner Linien (`Graffiti.luau`, `Wappen.luau`, `Mittelbild.luau`). Beim Laufen durch den Kirschgarten braucht die Grafikkarte im Schnitt 248 statt 705 Zeichen-Aufrufe. Es sieht gleich aus.
- **Stoff ist nicht mehr schwarz:** Das Material `Fabric` gibt echtes Roblox nur mit etwa einem Viertel der Helligkeit wieder. Sandsäcke, Vorhänge, Sofas, Betten, Planen und zwölf Skins waren darum fast schwarz. Sie sind jetzt `Leather`, Teppiche `Carpet`. **`Fabric` nicht mehr benutzen**, die Prüfreihe `zeichen` wird sonst rot.
- **Raketen-Menü lesbar:** tiefblaues Glas hinter den Kacheln, alle Namen gleich groß, auch in kleinen Fenstern. Zahlen stehen in der Schreibweise der gewählten Sprache (2.407 oder 2,407).
- **Rotes Portal mit Tiefe:** Roter Wirbel vor rotem Himmel war in echtem Roblox eine platte rote Fläche. Der Grund ist jetzt fast schwarz, jede zweite Lichtbahn orange (`Portalstoff.luau`, Feld `arm`). Hinter den Figuren steht in keinem Portal mehr ein Umriss, der wie ein Kreuz aussieht (`Portalwelt.luau`).

## Neu in R-4.15: Flüssiger auf schwachen Geräten, Leistungstest zum Abfotografieren (2.1.2027)

Alle Messwerte stehen in [LEISTUNG.md](LEISTUNG.md). Es sind gezählte Werte aus der Nachbildung, keine Bilder pro Sekunde.

- **Leistungstest:** Im Besitzer-Menü fährt die Kamera 60 Sekunden lang immer denselben Weg über eine Karte, mit Bots und Explosionen, und zeigt danach eine Tafel zum Abfotografieren (`Leistungstest.luau`). Er läuft nur in der Lobby, allein auf dem Server, und kostet sonst nichts.
- **Klassik ohne Stillstand zwischen den Runden:** Die nächste Karte entsteht nebenher in kleinen Stücken (`Karten.naechste`, `Karten.wechseln`). Vorher entstanden rund 6.500 Dinge in einem Bild, jetzt höchstens 550.
- **Matchstart:** Die Kämpfer erscheinen in 0,1 bis 0,2 Sekunden nacheinander statt alle im selben Bild (`matchStart`).
- **Zombies:** Möbel und Zierde anderer Stockwerke und weit entfernter Räume werden nicht gezeichnet (`ZmSicht.luau`), auf „Niedrig“ 36 % weniger Teile.
- **„Mittel“ und „Niedrig“:** Winzige Zierteile verschwinden in der Ferne (`Kleinkram.luau`). „Hoch“ ist unverändert.
- **Auren ziehen um:** Nach dem Tod trägt die neue Figur dieselbe Aura weiter, statt sie neu zu bauen (`AuraLeben.luau`, `AuraBild.umziehen`). Die Auren liegen dafür im Ordner `Auren` statt in der Figur.
- **Speicher:** Von abgebauten Karten hält der Server keine Teile mehr fest (`Huelle.luau`).
- **„Auto“** beginnt auf „Niedrig“ oder „Mittel“, wenn in Roblox selbst eine niedrige Grafik eingestellt ist (`Leistung.robloxStufe`).

## Neu in R-4.14: Wände, Häuser und Boden gehen kaputt, Häuser mit Rahmen und Dach, natürlicher Gang, klares Glas, Zombies endlos (2.1.2027)

- **Sprengen:** Granaten und Raketen reißen Löcher in Wände, Häuser und Kisten, lose Dinge fliegen weg, im Boden bleibt ein Trichter mit Erdwall. Der Rand bricht je nach Baustoff anders, dünne Wände bekommen ein Loch zum Durchschauen und Durchschießen. Der Server schneidet den festen Körper (`Lochform.luau`, `Sprengung.luau`), der Rechner des Spielers baut Rand und Schutt (`Sprengbild.luau`). Grenzen: höchstens 70 Löcher, 28 Trichter und 420 Bruchstücke; die Außenmauer bricht nie durch; runde Türme und Scheiben bekommen nur eine Narbe; bei Zombies nur Dellen, weil die Wände Räume trennen, die man kaufen muss. Vor jeder Runde steht alles wieder (Prüfreihe `sprengung`).
- **Häuser so reich wie die Wände:** Begehbare Häuser haben rundherum Rahmen um Türen und Fenster, Läden, Fensterbänke, Gesims, Regenrinne mit Fallrohr, flache Wandlaterne über der Tür und Reihen auf dem Dach, je nach Baustoff aus Stein, Holz, Blech oder Eis (`Hauszier.luau`). Dazu hängen an ihnen dieselben Tafeln, Rohre und Kästen wie an den Wänden der Karte (`Mauerwerk.luau`). „Mittel“ bekommt Rahmen und Gesims, „Niedrig“ nichts (Prüfreihe `hauszier`).
- **Wände ohne Aufkleber:** Gesprühte Motive, Leuchttafeln, Wandteppiche, Aushänge und Warnstreifen sind weg (`Spruehwand.luau` und `Leuchttafel.luau` gelöscht). Die Bestien am Boden in der Kartenmitte, die Zeichen der Raketen-Stellungen und die Fahnen der Lobby sind geblieben.
- **Gang und Sprung:** 3,6 statt 4,2 bis 4,4 Tritte je Sekunde, dafür weite Sätze; die Ferse schlägt hoch, beide Ellbogen beugen und strecken sich, Hüfte und Schultern drehen gegeneinander. Der Absprung kommt aus den Knien, die Arme reißen hoch und fangen die Landung ab (`Regung.luau`, `Haltung.luau`).
- **Klares Glas:** Die Felder der Anzeige sind durchsichtig mit hellem Rand und Lichtkante statt grau; jede Schrift darauf hat einen feinen dunklen Umriss. Nur lange Texte und Fenster liegen auf Rauchglas (`Glas.luau`).
- **Nach dem Tod zusehen:** Klick, Leertaste oder die Pfeile auf dem Bild wechseln zwischen den Spielern des eigenen Teams, ohne Teams zwischen allen (`Zuschauen.luau`, Prüfreihe `zuschauen`).
- **Zombies immer endlos:** Die letzte Welle und die Seiten „Kaufen“, „Kampf“ und „Bewegung“ sind aus dem Runden-Menü heraus; ein alter Regelsatz ändert daran nichts.
- **Raketenkrieg:** Titan 1.900 statt 1.500 Schrott und 1.600 statt 2.200 Schaden, am Kern die Hälfte; Koloss 2.800 statt 1.800 Schrott und 2.300 statt 3.200 Schaden, am Kern sechs Zehntel. Schrott und Kisten liegen in Gräben und Trichtern auf dem Grund statt darüber (`RkFeld.boden`).
- **Basis-Menü im Raketenkrieg:** Taste B öffnet zuerst „Empfohlen“: höchstens vier Käufe, die gerade Sinn haben, jeder mit Grund. Schrott und Kern stehen immer oben, darunter sechs Reiter mit Bild und der Zahl, die man sich leisten kann. Links kurze Kacheln, rechts ein großes Feld mit Kaufknopf. Die Kachel wählt, der große Knopf kauft; Zifferntasten kaufen weiter sofort (`Basismenue.luau`, Prüfreihe `basismenue`).
- **Mitte der Portale:** Ein Wirbel aus drei Scheiben, die sich beim Vorbeigehen gegeneinander verschieben, davor eine beleuchtete Figur je Spielart (Kämpfer, zwei Teams, Revolver, Läufer, Kraftkugel, Rakete, Zombies). Teilchen ziehen auf Spiralen hinein, wer näher kommt, lässt ihn schneller und heller laufen, beim Durchgehen dreht sich ein Lichtwirbel um den Blick (`Portalwirbel.luau`, `Portalmotiv.luau`, Prüfreihe `portalmitte`). Auf „Hoch“ 1.376 statt 1.285 Teile für alle sieben Portale, auf „Mittel“ und „Niedrig“ gleich viele.
- **Zombies klingen nach Zombies:** 203 verschiedene Aufnahmen für 47 Anlässe statt einer Handvoll: Jede Art stöhnt, knurrt, schreit, schlägt zu und stirbt mit eigener Stimme, sie schleifen die Füße, hämmern an Bretter und Gitter und atmen einem in den Nacken. Jede Welle beginnt mit einem fernen Chor, dazwischen knarrt und schreit es irgendwo im Gebäude. Höchstens 14 Stimmen zugleich („Mittel“ 10, „Niedrig“ 6), nur im Zombiemodus geladen (`Zmklang.luau`, `Zmlaute.luau`, Prüfreihe `zmklang`).
- **Explosionen:** Heller Kern, aufreißendes Feuer, aufsteigender dunkler Rauch, flacher Staubring, Dreck in der Farbe des Bodens, Splitter mit Glutspur auf echten Bogenbahnen, Brandfleck. Der Klang besteht aus Schichten: nah ein trockener Riss und ein Schlag in den Bauch, fern ein dumpfes Wummern, das später ankommt (`Knallbild.luau`, `Knallton.luau`, Prüfreihe `rkknall`). Größe und Schaden der Explosionen sind gleich geblieben.
- **Ende einer Basis:** Sirene, Risse aus Licht, eine Kette von Explosionen auf den Kern zu, ein Augenblick Stille, dann der große Schlag mit Druckwelle, Pilz, Rauchsäule, Nachzündern und Ascheregen, zusammen 4,6 statt 2,8 Sekunden (`Rkfinale.luau`, Prüfreihe `rkende`).
- **32 statt 8 Gesten:** 24 neue, darunter DJ-Pult, Luftschlagzeug, Rückenkreisel, Kopfstand, Karate, In Einzelteilen und Raketenstart. Arme und Beine finden selbst an ihr Ziel, Füße am Boden rutschen nicht, jede Geste blendet weich in die nächste. 16 hat jeder von Anfang an, die übrigen kommen mit dem Level. Die Leiste (Taste G) hat vier Seiten und führt jede Geste an einem kleinen Roboter in den eigenen Farben vor (`Gestenhaltung.luau`, `Gestenwerk.luau`, `Gesteneffekt.luau`, `Gestenbild.luau`, Prüfreihe `gesten`).
- **Großes Menü:** Links eine Leiste mit höchstens sechs Hauptpunkten, jeder mit Bild und einem Wort. Verwandte Seiten liegen als Reiter oben, Seltenes unter „Mehr“ (`Hauptmenue.luau`, Prüfreihe `hauptmenue`).
- **Fähigkeiten zum Nachlesen:** Alle Fähigkeiten aus Klassik mit demselben Bild und Text wie auf den Karten, mit Filter nach Art; im Klassik-Match stehen die eigenen vorn und zeigen ihre Stufe (`Faehigkeiten.luau`, Prüfreihe `nachschlagen`).

## Neu in R-4.13: Plastisches Arsenal, leichtere Bots, „Kling“ beim Abschuss, Zombies aus Fenstern und Schächten, Pass-Skin je Monat (1.1.2027)

- **Arsenal:** Die Waffenbilder zeigen genau die Modelle aus dem Match, jetzt mit eigenem Licht: warme Sonne von der Seite, kühler Schatten, und das Metall spiegelt den Himmel. Jede Waffe füllt ihre Kachel; ein kleines Schloss in der Ecke ersetzt den grauen Schleier. Links auf der Drehbühne ist keine Waffe mehr abgeschnitten, und sie trägt Lack und gekaufte Aufsätze (`Buehne.luau`, `Seiten.luau`, Prüfreihe `arsenal`).
- **Bots leichter, in jeder Spielart:** Unter „leicht“ gibt es die Stufe „sanft“, und die Stärke steigt langsamer: „normal“ erst bei Können 1,6 statt 1, „schwer“ bei 2,6 statt 2. Gemessen (ein Bot gegen einen Spieler, der quer läuft, Schaden je Minute): Anfänger 201 → 64, mittlerer Spieler 503 → 184, guter Spieler 1.482 → 787. In Teams kämpfen Bots gegen Bots so stark wie bisher (Prüfreihe `botleicht`).
- **Runden-Menü:** neuer Reiter „Bots“ gleich an zweiter Stelle: „Passend zu euch“, „Leicht“, „Mittel“ oder „Schwer“ und 1 bis 7 Bots. Beides kostet keine Coins und XP. Bei Zombies gibt es keine Bots. Solange das Menü offen ist, verschwindet die Anzeige der Lobby (sie lag in echtem Studio über den Knöpfen).
- **Eigener Abschuss:** helles „Kling“ (Stimmgabel mit Quinte), das bei schnellen Folgen bis zu fünf Halbtöne steigt; die Bildränder glühen 0,38 s rot, bei Kopftreffern orange; das Trefferzeichen ist größer, am Gegner springen Ring und Licht auf. Bei Zombies leiser und seltener, auf „Niedrig“ ohne Filter und Lichter (`Abschussgefuehl.luau`, Prüfreihe `abschuss`).
- **Zombies, Reparatur-Station:** Die Schweißarme hängen über dem Kopf und nehmen in der Bucht nicht mehr die Sicht.
- **Zombies kommen aus dem Bau statt aus dem Boden:** Fenster mit splitternden Brettern, Luftschacht mit Gitter, Gully mit Deckel, Wandloch mit Schutthaufen. 0,45 s vorher wackelt und staubt es. Was ein Boss ruft, kommt durch das nächste Loch; beim Klettern sind sie treffbar und schlagen nicht (`ZmHerein.luau`, `ZmEinbruch.luau`, Prüfreihe `einstieg`).
- **Blech-Pass wechselt jeden Monat:** Januar 2027 bleibt, wie er ist. Ab Februar liegt am Ende des Pass+ jeden Monat ein anderer mythischer Skin: Gletscherfürst, Tiefseetitan, Skorpionfürst, danach reihum alle vier. Auf Stufe 25 der freien Reihe gibt es dazu ein Teil des Monats (Aura „Eisbruch“, Hut „Anglerlaterne“, Schuss „Giftstachel“, Schuss „Drachenatem“). Offene Belohnungen behalten den Skin ihres Monats. Plan und Anleitung zum Erweitern: `Passmonat.luau`, Aussehen: `SkinTeil4.luau`, Prüfreihe `passmonat`.
- **Bosse treffen auch mal:** Sie zielen in die Laufrichtung voraus. Ein gewöhnlicher Spieler wird in der Nachbildung von 4 bis 32 % der Angriffe getroffen (bisher 0 bis 2 %). Ein Treffer kostet höchstens 45 von 100 Leben, danach hat er 1 s Ruhe, und in 1,5 s nehmen alle Bosse zusammen höchstens 80 (Prüfreihe `bossdruck`).

## Neu in R-4.12: Flucht mit dem Hubschrauber, Parcours in der Lobby, Minimap, Pause, Raketenkrieg jeder gegen jeden (31.12.)

- **Zombies, die Flucht:** Nach Welle 20, 25, 30 … ruft die Gruppe am Funkgerät in der Start-Halle den Hubschrauber (mehr als die Hälfte muss zustimmen). Es folgt eine schwere Welle mit dem Kettenwächter. Fällt er, landet der Hubschrauber auf dem Dach und wartet 45 s. Wer einsteigt, entkommt: Das Match zählt doppelt, dazu mindestens 250 XP und 300 Coins. Dateien: `Flucht`, `Fluchtboss`, `Hubschrauber`, `Hubbau`, `Fluchtbild`.
- **Zombies, mehr zu kaufen und zu tun:** fünf Perks, zwei Granaten, drei Maschinen; Auftragstafeln, Versorgungsabwurf nach Welle 3, 7, 11 …, drei versteckte Sicherungen. Dateien: `ZmPlan`, `ZmFormen`, `ZmZiele`, `ZmAusbau`.
- **Zombies, Minimap:** Etage, Räume, Türen, Treppen, Mitspieler, Funkgerät, Landeplatz und Versorgungskiste. N oder Antippen macht sie groß. Im Menü unter „Profil“ lässt sie sich verschieben, in der Größe ändern und ausschalten.
- **Zombies, Schnellbahn:** Man wählt das Ziel aus dem Fahrplan. **Preise:** Jeder Kauf derselben Ware kostet diesen Spieler 10 % des Grundpreises mehr, höchstens die Hälfte mehr.
- **Zombies, Karte:** Böden, Wände und Nischen ohne Löcher, Waffen sitzen an der Wand.
- **Gemeinsame Pause:** P oder „Pause anfragen“ im Menü; stimmen alle echten Spieler zu, steht alles still, höchstens 5 Minuten. Die Spieluhr steht in `Uhr.luau`: Neue Dateien, die im Match Zeiten messen, müssen sie benutzen. Während der Hubschrauber fliegt, geht keine Pause.
- **Raketenkrieg, jeder gegen jeden:** acht Stellungen mit eigenem Kern, Schacht und vier Bauplätzen (`RkAlle.luau`). **Menü am Portal:** 10 bis 14 Einstellungen je Spielart.
- **Lobby:** „Schrott-Parcours“ mit 72 Sprüngen in acht Abschnitten bis 85 Studs Höhe, Kontrollpunkten, Bestzeit und Tagesliste (`Parcours`, `Parcoursbau`, `Parcourslauf`, `Parcoursbild`). Einmalig 300 Coins, danach 60 am Tag. Am Startplatz liegen keine Bodenplatten mehr ineinander.
- **Behoben:** Der Aura-Kreis verschwindet beim Springen nicht mehr ganz. XP-Zeilen liegen nicht mehr unter Meldungen. Bots bleiben im Raketenkrieg nicht mehr an der Wäscheleine hängen.
- **In echtem Studio gelaufen (31.12., Bildschirm gesperrt, also ohne Bilder):** alle 71 Sprünge des Parcours, Zombies mit Pause und ganzer Flucht bis zur Belohnung, Raketenkrieg jeder gegen jeden: ohne rote Zeile. Dabei gefunden und behoben: Auf bewegten Stationen konnte man nicht laufen (die Figur wurde vom Skript verschoben; jetzt trägt sie der Boden wie ein Förderband), und das Tor der privaten Runden stand mitten in einem Sprung.
- **Noch nicht gesehen und gehört:** Aussehen, Licht und Ton dieser Neuerungen.

## Neu in R-4.11: Start ohne langen Hänger, mehr Regeln am Portal, mehr Reichweite, neue Punktetafel (30.12.)

- **Start des Matches:** Die Karte entstand in einem Rutsch, die Halle mit 13.000 Teilen verschwand auf einen Schlag. In echtem Studio stand das Bild dabei 922 ms still, danach noch bis zu 217 ms für die Oberflächen. Jetzt baut `Karten.vorbereiten` die nächste Karte in Häppchen, während der Start herunterläuft (`shared/Takt`), die Oberflächen laden vorab, und Halle und alte Karte verschwinden stückweise. Längstes Bild rund um den Start jetzt 39 bis 82 ms (sechs Karten und Spielarten, Studio, Hoch). Fehlt beim Start noch ein Stück, wartet er bis zu 4 Sekunden.
- **Menü am Portal:** neue Seiten „Regeln“ mit sechs Einstellungen je Spielart (Karte, Leben, Tempo, Munition, nur Kopftreffer, Startkarten, Startschrott, Startwelle …). Was den Kampf ändert, gilt in öffentlichen Runden nur, wenn alle Anwesenden dasselbe wählen, und bringt keine Coins und keine XP.
- **Raketenkrieg, „Größere Reichweite“:** neue Ware im Basis-Menü (Abteil fünf) in drei Stufen für 200, 300 und 450 Schrott. Alle Waffen des eigenen Teams reichen 50, 100 und 150 % weiter (Blaster 74, 99 und 124 statt 49,5 Studs). Schaden und Feuerrate bleiben gleich; die Schrotflinte wird auf die alten Entfernungen nicht stärker. Am Kern steht dafür ein Kasten mit Fernrohr.
- **Raketenkrieg, Bots:** Ist ein echter Spieler im Team, kaufen, bauen und starten die Bots dieses Teams nichts mehr. Ein Team nur aus Bots kauft weiter.
- **Punktetafel (Tab):** neu gebaut in `Punktetafel.luau`: Kopf mit Spielart, Karte und Ziel, beschriftete Spalten, je Spieler eine Zeile mit Platz und Robotergesicht, das kaputt ist, solange er zerstört ist. Die eigene Zeile ist rot, Rot und Blau stehen nebeneinander, und offen zählt sie mit.
- **Schüsse:** Der Strich war blassgelb, auf weite Entfernung unter einem Bildpunkt breit und auf Sand kaum zu sehen. Jetzt hat er einen kräftigen Schein (eigene orange, fremde rot), ist überall mindestens zwei Bildpunkte breit und etwas länger zu sehen.
- **Klassik:** Endete die Runde früh, blieb das Zeichen „Schrottring“ über dem Fadenkreuz bis in die Lobby stehen. Jetzt verschwindet es mit der Runde.
- **Aus der Durchsicht in Studio:** Berge in warmen Ländern waren blau, der Sandsturm grün, und am kleinen Bildschirm lag der Hinweis zur Taste E unter dem Knopf für das Kommando.

## Neu in R-4.10: Saubere Böden in den Häusern, Bots fliehen auch aus zwei Warnkreisen (29.12.)

Eine unabhängige Durchsicht von R-4.7 bis R-4.9 hat drei Fehler gefunden. Alle drei sind behoben; bei Käufen, Schaden und Meldungen an den Server fand sie keine Lücke.

- **Häuser über der Kartenmitte** (Neonkreuzung, Tempelhof, Gletscher, Wüstenfort, Lavagrube, Dachgarten, Polarstation): Das große Bild der Kartenmitte und Pfützen lagen höher als der Fußboden und waren im Haus zu sehen. Der Fußboden liegt jetzt darüber (`BODEN` in `server/Innen`: 0,25 statt 0,21) und das Bild auf diesen Karten etwas tiefer (`Mittelbild.TIEF`), der Teppich nicht mehr auf der Höhe der Schatten.
- **Zebrastreifen, Bordsteine, Abläufe und Eisbrocken** lagen in sechs Häusern auf dem Fußboden (34 Teile auf „Hoch“, 5 auf „Mittel“). `client/Anbau` nimmt sie dort wieder weg. Der Fußboden trägt dafür das Merkmal „Hausboden“.
- **Raketenkrieg:** Ein Bot, der auf der Flucht in einen zweiten Warnkreis geriet, blieb darin stehen. Er sucht jetzt einen Platz außerhalb von allen Kreisen.
- Vorsorglich: Bricht das Umstellen der Oberflächen (`client/Kartenstoff`) mit einem Fehler ab, bleibt es nicht mehr für immer stehen.
- Neue Reihe `tests/hausboden.sh`, neue Prüfung in `tests/rkkauf.sh`; beide am alten Stand rot.

## Neu in R-4.9: Raketenfeld mit echten Oberflächen, Karten verschönert, Bots laufen sauberer (29.12.)

- Raketenfeld: rauer Sand, feuchte Krater mit Erdschollen, abgeplatzter Putz, Ziegel, verwittertes Holz, neue Bäume, einzelne Sandsäcke, hellere Räume. Alle festen Teile stehen wie vorher.
- Atomsiedlung, Schrottplatz, Turmarena, Kirschgarten, Neonkreuzung, Neon-Distrikt und Kristallhöhle sind überarbeitet; Pfützen, Öl und Moos haben auf allen Karten weiche, unregelmäßige Ränder.
- Behoben: Bots liefen im Raketenkrieg am Rand eines Warnkreises hin und her (sie flohen und liefen sofort wieder hinein).
- Behoben: Bots rannten an einem Ziel dicht neben einem Hindernis vorbei, drehten um und rannten wieder vorbei. Jetzt bremsen sie ab.
- Fünf Prüfungen hingen vom Zufall oder von der verzögerten Punkte-Anzeige ab und sind berichtigt.
- In echtem Studio ist davon noch nichts angesehen. Bilder je Sekunde auf Hoch sind nur in der Nachbildung geschätzt.

### Die schwächsten Stellen: Böden, Fassaden und Ferne auf sechs Karten
- **Neonkreuzung:** Fahrbahnen aus verschieden altem Asphalt, Bordsteine, Zebrastreifen, Haltelinien, Abläufe, Reifenspuren und Pfützen. An den Wänden Säulen aus Klimageräten, Steigleitungen, Rollläden, Fallrohre und ein Gesims. In der Nudelbar stehen Schüsseln, Dosen und Gewürzgläser statt Flaschen (`server/Raum`, nur Maße und Farben).
- **Neon-Distrikt:** zwei Straßenbahngleise im Kopfsteinpflaster, Fahrbahnen, Bordsteine, Zebrastreifen, Abläufe.
- **Atomsiedlung:** Boden aus feinem Kies (`BD_Lehmputz`) statt Betonplatten, Sandflecken, Fahrspuren, Gehwegplatten.
- **Schrottplatz:** Die Kranbrücke hat Gurte, Rippen, Laufsteg, Geländer und Leiter (`Ferne.kran`, nur „Hoch“).
- **Turmarena:** Hochhäuser mit Fensterbändern, Pfeilern, Gesimsen und Dachgeräten in drei Farben (`Ferne.fassaden`).
- **Kirschgarten:** Kieswege mit Steinkante, Trittsteine, geharkte Kiesbeete mit Felsen, Halme; Hecken in mehreren Grüntönen mit Blüten.
- **Berge aller Welten:** Gesteinsschichten in drei Tönen (`Gelaende.BAENDER`), kostet kein Teil. Riesenpilze der Kristallhöhle mit rauer Haut.
- **Flimmern:** Der Schalter `kanten` gilt jetzt auch für diese sechs Karten.
- **Stoffe:** 33 insgesamt (neu eingetragen: `BD_Lehmputz`), je Karte höchstens 8, auf „Mittel“ höchstens 6.
- **Neue Prüfungen** in `tests/kartenbild` („Die letzten leeren Stellen“): acht, alle am alten Stand rot.
- **Sichtbare Teile vorher → jetzt (Hoch / Mittel):** Neonkreuzung 7853 → 8232 / 4921 → 4912; Neon-Distrikt 10851 → 11342 / 7130 → 7130; Atomsiedlung 8005 → 8033 / 4800 → 4800; Schrottplatz 8227 → 8364 / 5020 → 5020; Turmarena 7811 → 8071 / 4589 → 4565; Kirschgarten 8853 → 8948 / 5676 → 5676. Lampen gleich.
- **Gegner:** keine gemessene Stelle unter 95 % des alten Werts (alle drei Stufen).
- **Offen:** Rostloren der Kristallhöhle unverändert (graueres Blech macht dunkle Roboter schlechter sichtbar); Palmen, Kirschbaumkronen und Formen der Berge weiter kantig; nichts davon in echtem Studio gesehen.

### Boden, Laub und Gestein: weiche Flecken statt Scheiben
- **Weiche Flecken (`client/Weichfleck`, neu):** Pfützen, Öl, Moos, Rasentöne und Staub haben unregelmäßige, weich auslaufende Ränder. Alle Flecken einer Karte liegen auf einem durchsichtigen Teil im Ordner `workspace.Weichfleck`. Die runden Scheiben des Servers werden dafür auf „Hoch“ und „Mittel“ nur auf dem Rechner des Spielers ausgeblendet; „Niedrig“ behält sie. Kennt Roblox `UIShadow` nicht, bleiben überall die Scheiben. Grenzen: 460 Formen auf „Hoch“, 170 auf „Mittel“, dazu höchstens 380 Spiegelungen auf „Hoch“.
- **Neonkreuzung, Neon-Distrikt:** Leuchten spiegeln sich farbig und weich im nassen Asphalt (`Weichfleck.spiegelung`, zweites durchsichtiges Teil). Begehbare Häuser mit Fassadenplatten und Fugen, Neonkreuzung zusätzlich mit Lisenen und Gesimsen.
- **Rasen:** Kirschgarten gedeckt statt hellgrün, sechs ineinanderlaufende Töne, Teiche mit unregelmäßigem Ufer; Rasenbeete im Tempelhof und Vorgärten der Atomsiedlung genauso. Material ist das Gras von Roblox: Im benutzten Paket gibt es keinen Foto-Rasen. Der Rasen ist matter, aber gleich hell: dunklerer Rasen hat dunkle Roboter an 103 Messstellen schlechter sichtbar gemacht.
- **Laub (`client/Laubwerk`, neu, nur „Hoch“):** Blattbüschel in mehreren Tönen an jeder Baumkrone (Kirschgarten, Tempelhof, Tempelruinen), trockene und junge Wedel an den Palmen (Atomsiedlung, Wüstenfort). Bestellt wird es mit `anbau.laub` in den Kartenbildern.
- **Kristallhöhle:** drei Gesteinsschichten in der Höhlenwand, vortretende Lagen an den Felswänden der Arena; Wandbilder bleiben frei (`Anbauteile.vorBild`).
- **Neue Prüfungen** in `tests/kartenbild` („Rasen, Nässe, Laub und Gestein“): sieben.

### Nachrunde Teiche, Rasen, Spiegelungen
- **Teiche im Kirschgarten** (`Anbautempel.luau`: `teich`, nur „Hoch“): Wasser aus sechs gegeneinander gedrehten Platten mit klarer Kante, rundum Ufersteine (höchstens 24 je Teich, Brocken und Kiesel, höchstens 0,33 Studs hoch, damit niemandem die Füße verdeckt werden), Tiefe und schmaler Widerschein aus weichen Formen, vier Seerosenblätter. Weich ist sonst nur der feuchte Saum im Rasen. Die Art „teich“ in `Weichfleck` gibt es nicht mehr.
- Dafür blendet das Kartenbild 65 Ringe am Wandbambus aus (0,03 Studs dicker als der Stab): Die Karte darf nicht mehr sichtbare Teile haben als ohne ihr Bild.
- **Rasen im Kirschgarten:** der grellste Grünton ist matter und schwächer.
- **Spiegelungen** (`Weichfleck.spiegelung`; Neonkreuzung, Neon-Distrikt): ein zusammenhängender weicher Schein je Leuchte statt einzelner Streifen.

### Aussehen des Raketenfelds (29.12.)

Das Raketenfeld benutzt jetzt dieselben Stoffe mit echten Bildern wie die anderen Karten. Wege, Treffer, Hüllen, Käufe und Effekte sind gleich geblieben: Alle festen Teile stehen an derselben Stelle und sind gleich groß.

**Wo was steht**

| Datei | Aufgabe |
|---|---|
| `src/shared/BildFeldstoff.luau` | Regel: welches Material in welcher Farbe welchen Stoff bekommt. Server und Spieler fragen dieselbe Regel. |
| `src/shared/BildFeld.luau` | Mauer ringsum, Licht, Liste der Stoffe je Grafikstufe. |
| `src/client/Feldland.luau` | Felsen in der Ferne: Tafelberge mit Schichten, Schutthänge, Höhenzug. |
| `src/server/Horizont.luau` | nur auf dem Raketenfeld: Felsblöcke statt Pyramiden. |
| `src/shared/RkBau.luau` | Boden (Rillen, Fußspuren, feuchte Trichterränder, Brandflecken, Sandwehen) und alle Bauten. |

**Stoffe:** Hoch neun, Mittel sechs, Niedrig keiner. Auf Mittel fehlen Erde, Balken und Blech (`nurHoch` in `BildFeld.luau`). Teile unter 1,4 Studs bekommen kein Bild.

**Regeln beim Ändern**

- Einen anderen Stoff nur über `BildFeldstoff.luau` wählen, danach `tools/stoffe.py` laufen lassen.
- `zu()` in `RkBau.luau` ist der feste Zufall der Karte: keinen Aufruf einfügen oder wegnehmen. Neue Zierde nimmt `wuerfel(n)`.
- Flaches am Boden braucht eine eigene Höhe, sonst flimmert es. Belegt sind 0,019 bis 0,097 Studs, siehe die Kommentare bei den Bodenflecken.
- Zierde, die nur auf Hoch zu sehen sein soll, heißt „Feinheit“.
- Lackiertes Metall (Panzer, Laster, Blechwände) ist `METALL`, nicht `ROST`: Das eingebaute Rostmaterial färbt jede Farbe braun.
- Nach jeder Änderung: `sh tests/rkbild.sh` und `sh tests/rkfeld.sh`.

### Raketenfeld: Räume, Bäume, Flecken, Säcke (29.12.)

Nur das Aussehen. Alle 4081 festen Teile und Kästen stehen wie vorher.

| Datei | Was |
|---|---|
| `src/shared/RkBau.luau` | hellere Rahmen, Böden, Holzwände und eine Bretterdecke in den Giebelhäusern; `brand()` (Ölflecken); `sack()` und `saecke()` (Sandsäcke) |
| `src/shared/RkRaum.luau` | hellere Farben der Möbel |
| `src/server/Natur.luau` | neue Funktion `N.dornbaum` |
| `src/server/Horizont.luau` | auf dem Raketenfeld Dornbäume statt Palmen |

**Regeln beim Ändern**

- `N.dornbaum` zieht genau so viele Zufallszahlen wie `N.palme` mit sechs Wedeln und hat genau so viele Teile (sechs). Beides muss so bleiben: Sonst verschiebt sich die Landschaft, und auf Mittel und Niedrig ist kein Teil mehr frei.
- `brand()`: Der Rand der Flecken muss heller sein als Rot 0,6. Dunklerer Sand bekommt den Stoff Schlacke, dann sieht man den Kreis hart.
- Säcke: Zierde darf höchstens 0,6 Studs vorstehen. Längere oder schräger liegende Säcke macht `rkfeld` rot.
- Teile namens „Rolle“ gibt es nur auf Mittel, „Sack“ und „Feinheit“ nur auf Hoch.
- Säcke und Planen waren `Fabric`, ohne eigenes Bild. Seit R-4.16 sind sie wieder `Leather`: `Fabric` ist in echtem Roblox fast schwarz.

## Neu in R-4.8: Raketen-Effekte, eigene Hausformen auf allen 20 Karten (29.12.)

- Raketenkrieg: Raketenstart mit Feuerstrahl, Bodenrauch und stehendem Schweif, eigene Explosionen je Rakete, Schaden an Bauten in vier Stufen, Türme mit Rückstoß, Hülsen und Nachladen, Rauch, Glut und fernes Leuchten auf dem Feld, dazu angepasste Töne.
- Die 69 begehbaren Häuser haben auf allen 20 Karten eigene Außenformen (44 verschiedene).
- Auf den Rückwänden der Häuser hängen keine flachen Bilder mehr, sondern räumliche Dinge (Mehlsäcke, Wäscheleine, Rankgitter, Rohre).
- Aus einer unabhängigen Durchsicht behoben: MG-Turm, Flammenwerfer-Turm und Schnellfeuer-Flak schossen seltener als angeschrieben (Rest aus dem Servertakt verfiel); nach dem EMP-Gewitter blieben Minen, Draht, Sandsäcke, Kuppel und Drohne dunkel; flackernde Lampen wurden auf dem Raketenfeld mit der Zeit immer dunkler; das Gewitter trifft jetzt das ganze große Feld.
- In echtem Studio ist davon noch nichts angesehen und kein Ton angehört.

### Raketenkrieg: Bewegung, Teilchen und Töne im Raketenkrieg (Schritt 4 und 5)

Alles hier läuft nur auf dem Gerät des Spielers. Der Server ist unverändert, also auch Treffer, Schaden, Feuerrate und Bots.

**Wo was steht**

| Datei | Aufgabe |
|---|---|
| `src/client/Rkknall.luau` | Druckwelle, Trümmer, glühender Krater, Rauch und Glut danach. Eigene Explosionen von Koloss, Streurakete, Bunkerbrecher und Störrakete. |
| `src/client/Rkregung.luau` | Bruchstellen in Stufen, Aufbau und Ausbau in Bewegung, Hülsen und heiße Rohre, kreisende Warnlichter am Startschacht. |
| `src/client/Rkstimmung.luau` | Rauch über Wracks, Glut und Staub in der Luft, Leuchten am Horizont, ferne Geräusche, Kleinkram zum Entdecken, müde Lampen. |
| `src/client/Raketenbild.luau` | Start, Flug, Pfeifen und die übrigen Einschläge. |
| `src/client/Basenbild.luau`, `src/client/Kaufbau.luau` | Türme: weiches Drehen, Nachladen, Rückstoß, eigene Wirkung je Ware. |
| `src/client/Effekte.luau`, `src/client/Ton.luau` | Die festen Obergrenzen. |

**Obergrenzen (gelten nur auf dem Raketenfeld)**

| Was | Niedrig | Mittel | Hoch | Einstellen |
|---|---|---|---|---|
| ausgestoßene Teilchen zugleich | 110 | 420 | 760 | `Effekte.GRENZE` |
| Bauten mit vollem Brand, die nächsten zuerst | 2 | 4 | 5 | `Basenbild.BRAENDE` |
| rauchende Wracks | 1 | 3 | 5 | `Rkstimmung.SAEULEN` |
| fliegende Trümmer | 5 | 14 | 28 | `Rkknall.STUECKE` |
| ab so vielen Tönen fallen leise weg (ab dem 1,3-Fachen alle Schlachttöne, ab dem 1,6-Fachen auch die größten Einschläge; Alarm und Sirene nie) | 12 | 20 | 26 | `Rkstimmung.TOENE` |
| Lichtblitze je Sekunde im ganzen Bild | 3 | 3 | 3 | `Effekte.BLITZE` |

**Schaden an Bauten:** vier Stufen, jede Stelle wächst (`Rkregung.BRUCH`, Zahl der Wände: `Rkregung.FLAECHEN`).

| Leben unter | Was man sieht |
|---|---|
| 85 % | Putz ab, darunter Ziegel (bei Türmen Blech, bei Säcken Sand, bei Holz Splitter), ein paar Krümel davor |
| 67 % | dazu ein dunkles Loch, Ruß darüber, Rauch |
| 50 % | größer, Stahlstäbe ragen heraus, Brocken davor, Funken |
| 34 % | sehr groß, innen glimmt es, ein Haufen Schutt, Feuer |

Repariert man, ist alles wieder zu. Kleine Bauten ohne glatte Wand zeigen Schutt, Rauch, Funken und Feuer, aber kein Loch. Draht und Minen zeigen keinen Bruch.

**Raketenstart:** Beim Zünden (0,42 s vor dem Abheben) steht ein Feuerstrahl unter der Rakete und drückt sie bis zu 5 Studs hoch (`Raketenbild.HEBT`, nur im Bild, nicht bei Titan und Koloss). Die Klappen beben (`Basenbild.BEBT`), Rauch rollt flach über den Boden. Kein Ballen reicht über 3,5 Studs. Der Schweif steht auf Hoch bis zu 6,5 s am Himmel.

**Streurakete:** Die fünf Köpfe fliegen erst mit einem gemeinsamen Schweif, trennen sich nach einem Fünftel des Bogens (`Raketenbild.TRENN`) und ziehen dann je einen dünnen Faden. Am Ziel bleiben sie kurz glühend stecken und zünden nacheinander, rund 0,34 s auseinander (`Rkknall.STREUPAUSE`). Der Server zählt den Schaden schon beim Aufschlag.

**Regeln beim Ändern**

- Rauch, der stehen bleibt, fängt frühestens 9 Studs über dem Boden an (`Rkknall.UEBER`). Raucht ein niedriger Bau, dann auf jeder Grafik-Stufe gleich dicht. Planen hängen auf jeder Stufe gleich.
- Teilchen immer über `Effekte.strahlen` oder `bausteine.ausstossen`, nie direkt über `:Emit`, Blitze immer über `Effekte.blitzlicht` oder `Effekte.blitzFrei`. Sonst zählt niemand mit.
- Nach jeder Änderung: `sh tests/rkeffekte.sh`. Mit `GEGEN=1` baut die Prüfung selbst Fehler ein. Mit `NUR="Türme Start"` läuft nur ein Teil. Mit `MESSEN=1` misst sie die Rechenzeit.

### Außenformen der begehbaren Häuser (alle 20 Karten)
- `src/server/Innenform.luau`: `FORM[Karte][Einrichtung] = { wand = Stoffe der festen Wandstücke, bau = Sockel, Ecken, Band, Dach, Erkennungsstück }`. 44 eigene Formen, Spiegelpaare gleich.
- Helfer: `sockel`, `band`, `platte`, `rund` (Stufen aus Walzen), `eckig`, `sattel`, `tunnel` (Tonne aus Tafeln), `beide` (links und rechts), `anBlickwand`.
- Unter 9 Studs Höhe steht nichts mehr als 0,6 vor und nichts vor Türen oder Fenstern. Die festen Wandstücke bleiben unverändert.
- Ganze Walzen und Kugeln auf dem Dach müssen über 11,6 Studs bleiben, sonst sieht man sie im Raum.
- `Zg.schmuck(true)`: fällt auf „Niedrig“ weg (dazu gehört jetzt der ganze Sockel). `Zg.fein(true)`: nur auf „Hoch“; Neon bleibt immer.
- Leuchtflächen über 3 × 3 Studs nur, wenn ihre Mitte in einem nicht leuchtenden Teil steckt.
- `ID.WURF` in `src/shared/InnenDaten.luau`: neu für Lavagrube { 0, 4, 1, 0 } und Großstadt { 0, 3, 1, 0 }.
- `tests/innen.test.luau` gilt für alle Karten: Häuser einer Karte mindestens 1 Stud verschieden, über alle Karten mindestens 0,4, kein Dach ragt in den Raum.
- Rückwände (Block nach `anBlickwand`): keine flachen Bilder, sondern räumliche Dinge. Helfer `kiste`, `rohr`, `quer`, `stab`, `vordach`; alles steht auf dem Sockel (`fuss`) und bleibt vorn unter 0,6. Walzen stecken halb in der Wand; dicker als 1,5 Studs sähe man sie im Raum.
- Eigener Stoff nur für die Rückwand: `wand = { blickwand = { Farbe, Grundstoff, "BD_…" }, … }`. Der Grundstoff muss zu `StoffDaten` passen, sonst zeigt Roblox den Bildstoff nicht.
- Rohre und Stangen nie so kreuzen, dass alle vier Enden überstehen (sieht wie ein Kreuz aus).
- `tests/innen.test.luau` prüft die Rückwände: mindestens drei Dinge mit Tiefe, keine großen Scheiben, keine langen Leuchtstreifen, Grundstoff passend.

## Neu in R-4.7: Großes Raketenfeld mit 23 neuen Käufen, 69 begehbare Häuser, Spielereien, sieben Karten mit echten Oberflächen

### Das große Raketenfeld

Das Feld für den Raketenkrieg ist neu gebaut: 702 mal 450 Studs, das ist 2,64-mal so viel Fläche wie vorher. Links steht die rote Basis, rechts die blaue. Beide Hälften sind gespiegelt.

**Fünf Wege von Basis zu Basis:** offenes Feld mit Kratern, Grabenlinie mit Holzwänden, Tunnel unter dem Feld, Dorf im Süden, verbrannter Wald mit Feldlager und Flugzeugwrack im Norden. Vom Startpunkt bis zur Mitte läuft man 14,6 bis 20 Sekunden.

**Fünf Räume je Basis:** Raketenlager, Kommandoraum, Funkraum, Werkstatt, Schlafraum. Dazu Bunker mit Schießscharten, Häuser und Zelte. Jeder Raum hat mindestens zwei Türen.

**Wo was steht**

| Datei | Aufgabe |
|---|---|
| `src/shared/RkFeld.luau` | Der Plan: Maße, Gräben, Tunnel, Häuser, Mauern, Dinge, Wege, freie Plätze. Hier ändert man die Karte. |
| `src/shared/RkBau.luau` | Baut aus dem Plan Boden, Gräben, Wände, Dächer, Wracks und Bäume. |
| `src/shared/RkRaum.luau` | Richtet die Räume und Häuser ein. |
| `src/server/RkWege.luau` | Rechnet die Wege der Bots mit Höhe, also auch durch Graben und Tunnel. |
| `src/client/RkZier.luau` | Baut auf jedem Gerät die Zierde, je nach Grafikstufe mehr oder weniger. |

Der Server baut nur, woran man stößt. Kleinkram baut jedes Gerät selbst. Weit weg wird er ausgeblendet, auf Niedrig auch Möbel in fernen Räumen und dünne Pfähle. Fässer, Kisten, Säcke und Mauern bleiben immer sichtbar, weil sie Schüsse aufhalten.

**Regeln beim Ändern**

- Immer nur die linke Hälfte eintragen, die rechte entsteht von selbst.
- `RaketenDaten.luau` nie von Hand ändern (kommt aus `tools/raketen.py`). Das größere Maß setzt `RkFeld` beim Laden darüber.
- Flugzeit und Bogenhöhe der Raketen sind gleich geblieben, nur die Strecke ist länger.
- Freie Plätze für spätere Bauten stehen in `RkFeld.luau` in der Liste `F.PLAETZE`.
- Nach jeder Änderung: `sh tests/rkfeld.sh`. Schnell und nur die Karte: `OHNE_MATCH=true sh tests/rkfeld.sh`.

### Raketenkrieg: 23 neue Käufe und neues Kaufmenü

Im Raketenkrieg gibt es 23 neue Sachen zu kaufen: vier Raketen, sechs Verteidigungen, fünf Dinge für die Luftabwehr, vier für die Versorgung und vier Verbesserungen für das ganze Team. Jede hat drei Stufen, und man sieht am Bau, welche Stufe er hat. Bezahlt wird nur mit Schrott aus dem laufenden Match, nie mit Robux.

Schon vorher da und unverändert: Nebelwerfer (die Nebelrakete), Inferno (die Brandrakete) und der Schildgenerator.

**Wo was steht**

| Datei | Aufgabe |
|---|---|
| `src/shared/RkWaren.luau` | Die Liste: Name, Nutzen, Preis, Leben, Werte je Stufe, Plätze. Hier stellt man Preise und Stärke ein. |
| `src/server/RkKauf.luau` | Der Server: prüft Kauf und Ausbau, lässt die Bauten arbeiten, lässt Bots einkaufen. |
| `src/client/Kaufbau.luau` | Das Aussehen der Bauten je Stufe und ihre Ereignisse. |
| `src/client/Basismenue.luau` | Das Menü mit fünf Gruppen. |
| `src/client/Raketenbild.luau` | Aussehen und Einschlag der vier neuen Raketen. |

**Nummern beim Kaufen:** 100 + Platz in der Liste = kaufen, 200 + Platz = ausbauen. Neue Waren deshalb immer hinten anhängen, nie dazwischen.

**Regeln beim Ändern**

- Der Server entscheidet alles. Der Klient schickt nur die Nummer.
- Eine Ware braucht einen Platz in `RkFeld.luau` (`F.PLAETZE`).
- Nach jeder Änderung: `sh tests/rkkauf.sh`. Mit `GEGEN=1` baut die Prüfung selbst Fehler ein und zeigt, ob sie sie findet.
- Nach Änderungen an Preis oder Stärke zusätzlich messen: `RkKauf.nur = { seite = 0, waren = { mg = true } }` lässt nur eine Seite kaufen, und nur diese Ware.
- Neue Texte kommen in `tools/sprachen/zusatz.json` und `tools/sprache-roblox.json`, danach `tools/sprache.py --eigene` und `--pruefen`.

### Begehbare Häuser (Karten 1 bis 20)

Auf jeder Karte stehen zusätzlich drei oder vier Häuser, in die man hineinlaufen kann: 24 × 18 Studs groß, 11 hoch, mit zwei
gegenüberliegenden Türen (9 breit, 9 hoch), fünf offenen Fenstern zum Durchschießen, Dach und Einrichtung. In jedem Raum bleiben
16 × 16 Studs frei. Jede Einrichtung hat einen eigenen großen Blickfang und kommt nur auf einer Karte vor.

| Datei | Aufgabe |
| --- | --- |
| `src/shared/InnenDaten.luau` | Maße der Häuser, Platz je Karte (`PLAN`) und `WURF` (siehe unten) |
| `src/server/Innen.luau` | Plätze freiräumen, feste Wände, Dach, Rahmen, Boden, Lampe; Farben und Stoffe je Karte (`STIL`) |
| `src/server/Innenzeug.luau` | kleiner Baukasten für die Möbel (Kasten, Walze, Scheibe, Kugel, Keil, Stab, Zahnrad) |
| `src/server/Innenbild1.luau` bis `Innenbild3.luau` | die 44 Einrichtungen |
| `tests/innen.sh`, `tests/innen.test.luau` | Prüfungen dazu (`NUR=<Kartennummer>` prüft nur eine Karte) |

**So wird ein Platz eingetragen** (Maße im Kartenplan, also ab der linken oberen Ecke):

- `paar("teehaus", x, y, quer)` baut ein Haus links und sein Spiegelbild rechts. `quer = true` dreht die lange Seite in Richtung y.
- `mitte("schirme", y)` baut ein Haus genau in die Mitte. Beide Teams haben denselben Weg.

**Ablauf:** `Innen.einplanen` hängt die Wände am Ende des Kartenplans an und nimmt nur die gewürfelte Deckung weg, die im Weg stünde.
Was im Kartenplan selbst steht, bleibt immer stehen. `Innen.bauen` läuft nach den Wandbildern und vor den Hüllen, dem Wegenetz und den
Startpunkten. Der feste Zufallsstrom der Karten bleibt unberührt; die Häuser würfeln nicht.

**`WURF`:** Weil Deckung wegfällt, verteilt sich die Zierde drumherum neu. Lag sie danach auf einer Karte ungünstig (zum Beispiel Efeu
vor einem Fenster oder zwei Flächen genau aufeinander, die flimmern), stehen dort vier Zahlen: 1 = Zimmer hinter den Fenstern,
2 = Zierde und Wandbilder, 3 = Bodenschmuck und Horizont, 4 = Wandschmuck, den jeder Spieler selbst baut. Eine andere Zahl würfelt
nur diesen Teil neu. Wer ein Haus verschiebt, lässt danach `raum`, `details`, `mauerwerk`, `huellen`, `innen`, `werkbank` und
`kartenbild` laufen und ändert eine Zahl, falls etwas rot ist.

**Team-Deathmatch:** Sendezonen und Verstärker sucht `src/server/Tdmmehr.luau` selbst. Dabei zählt es jetzt den Mast einer Zone gleich als
Hindernis mit, damit er in einer engen Gasse nicht nur einem Team den Weg sperrt. Geprüft in `teamsneu` und für alle Karten in `innen`.

**Grenzen:** höchstens 64 sichtbare Teile je Haus samt Dach und Rahmen, dazu 20 feste Wandstücke; eine Lampe je Haus (Helligkeit 0,55,
Reichweite 15, ohne Schatten); Möbel höchstens 3 Studs tief, damit Fenster und Laufweg frei bleiben; keine Schrift.

### Außenformen der begehbaren Häuser (Probekarten 1, 10, 18)
- `src/server/Innenform.luau` (neu): `FORM[Karte][Einrichtung] = { wand = Stoffe der festen Wandstücke, bau = Sockel, Ecken, Band, Dach, Erkennungsstück }`. Karten ohne Eintrag behalten das einfache Haus.
- Unter 9 Studs Höhe steht nichts mehr als 0,6 vor und nichts vor Türen oder Fenstern. Die 20 festen Wandstücke bleiben unverändert.
- `Zg.schmuck(true)`: Teil heißt „Innenschmuck“ und fällt auf „Niedrig“ weg (Leistung.luau, gleiche Regel in Huelle.luau). `Zg.fein(true)`: nur auf „Hoch“.
- Dächer über 0,6 Studs bekommen wie bisher ihre genaue unsichtbare Hülle (Huelle.luau).
- Neue Karte: Eintrag in Innenform.luau, Kartenname in `GEFORMT` in tests/innen.test.luau.

### Kleine Spielereien (überall, zum Entdecken)

An freien Wänden aller Karten, im Raketenfeld, im Sperrwerk und in der Lobby hängen kleine Dinge, die sich bewegen und klingen, wenn man **darauf schießt** oder **davor steht und NUTZEN drückt** (E, am Controller Y, am Handy der Knopf NUTZEN; in der Lobby reicht am Handy Antippen).

- **16 Dinge**: Boxsack, Schiffsglocke, Gong, Hängelampe, Kuckucksuhr, Gartenzwerg-Roboter, Hampelmann, Schießbuden-Enten, Getränkeautomat, Jukebox, Ventilator, alter Fernseher, Hydrant, Wetterhahn, Feuerwerksrohr mit Konfetti, Spieluhr.
- **4 seltene**, je Karte genau eines, dort wo man am wenigsten hinsieht: Blechmaus, Tresor mit tanzendem Goldroboter, Modellrakete mit Fallschirm, Roboter-Kapelle hinter einem Vorhang.
- **Kein Vorteil**: keine Punkte, Coins, XP oder Heilung. Alles bleibt höchstens 0,6 Studs an der Wand, niemand stößt daran, keine Kugel bleibt hängen. Die Töne sind leise und nur bis 30 Studs zu hören.
- **Kaufen geht vor**: Kaufstellen, Türen, Waffenständer, Heilen, Serienlohn und die Geräte der Lobby gewinnen immer.

| Datei | Aufgabe |
|---|---|
| `src/shared/Spielerei.luau` | Formen, Farben, Maße, welche Dinge in welche Welt passen |
| `src/server/Spielereien.luau` | sucht nach dem Bauen freie Wandstellen (eigener fester Zufall), hängt die Bretter auf, prüft das Benutzen |
| `src/client/Spielereibild.luau` | baut die Dinge, bewegt sie über Federn, spielt die Töne |

**Neues Ding:** in `Spielerei.luau` unter `A.name` die Form (13 bis 25 Teile, `fein` = fehlt auf „Niedrig“), in `Spielereibild.luau` unter `W.name` die Bewegung, dann in `S.WELTEN` eintragen. Plätze muss man nie von Hand setzen: Kommt ein Raum dazu, wird dort mitgesucht.

**Aufbau im laufenden Betrieb:** Die Suche rechnet je Bild höchstens rund 3 ms. Solange sie läuft, steht an „Zierde“ eine um 1 zu hohe „Zahl“: So warten Zierwerk und Mauerwerk (höchstens 4 s) und hängen nichts an dieselbe Stelle. Graffiti-Träger bleiben frei. In der Lobby baut jeder Rechner auch das Brett selbst; auf „Niedrig“ sind es dort nur vier Dinge.

**Netz:** Schüsse kosten nichts extra (jeder Rechner liest das vorhandene Ereignis „spur“). Benutzen: eine Bitte an den Server, eine kleine Meldung an alle, je Ding höchstens alle 0,8 s.

**Prüfen:** `LUAU=… sh tests/spielerei.sh` (rund zwei Minuten; `TEIL=einzeln|dm|zm|rk` für einen Teil).

### Echte Oberflächen auf Wüstenfort, Atomsiedlung und Kristallhöhle
- **Wüstenfort:** Festung am Nachmittag: Mauer und Türme aus großen Sandsteinquadern, Häuser aus Lehmputz mit Bruchsteinsockel, Schießscharten, Holzgitter, Balkenköpfe, freiliegende Lehmziegel, Webteppiche, Tonkrüge; festgetretener Sand, Wege aus Steinplatten.
- **Atomsiedlung:** verlassene Vorstadt am Vormittag im Staub: gestrichene Bretterhäuser (jedes Haus eine Farbe), vernagelte und zerbrochene Fenster, Ziegeltürme, abblätternder Putz, rostige Tanks und Tonnen; rissige Asphaltstraßen zwischen staubigen Betonflächen, Kanaldeckel, verwehte Bretter, trockenes Gras. Keine Strahlenzeichen.
- **Kristallhöhle:** dunkler Fels mit nassen Bahnen und Pfützen, Türstöcke aus Grubenholz, Hütten, Gleise, rostige Loren, warme Grubenlampen, leuchtende Kristalle.
- **Zeichen entfernt:** Kristallbüschel in der Ferne und goldene Erzadern (sahen wie Pfeile aus), Mond in der Höhle, rote Augen im Stollen.
- **Dateien:** `shared/BildWueste`, `client/Anbauwueste`, `client/Wandwueste`. Neues Feld `land` in `Bildart` (Farbe von Bergen und Dünen je Karte, gesetzt in `client/Ferne`); `Anbauteile.kisten` nimmt auf Wunsch eine Leistendicke.
- **Sichtbare Teile vorher → jetzt (Hoch / Mittel / Niedrig):** Wüstenfort 7333 → 7318 / 4560 → 4375 / 3885 → 3847; Atomsiedlung 7955 → 7944 / 4824 → 4639 / 3965 → 3920; Kristallhöhle 8045 → 6664 / 4925 → 4396 / 4008 → 3966. Lampen auf Hoch: 12 → 11, 17 → 11, 28 → 26.
- **Gegner an der Kante (Mittelwert, Hoch / Mittel / Niedrig):** Wüstenfort 80,6 → 95,8 / 84,1 → 96,4 / 88,4 → 106,6; Atomsiedlung 75,1 → 103,4 / 80,1 → 95,3 / 86,2 → 107,1; Kristallhöhle 66,2 → 72,6 / 66,7 → 77,6 / 67,1 → 76,7. Keine der 864 Stellen liegt unter 95 % des alten Werts.
- **Offen:** nichts davon in echtem Studio oder auf einem Handy gesehen.

### Echte Oberflächen auf Gletscher und Frostfestung
- **Gletscher:** Forschungslager im blauen, zerklüfteten Eis: Eismauern mit Spalten, Schollen und Eisschichten, orange und cremefarbene Holzhütten, Blechtanks mit orangem Band, Messkästen, Fixseile, Bodenspalten, Bohlenwege.
- **Frostfestung:** verschneite Burg am Wintermorgen: Ringmauer und Türme aus grauen Quadern, Häuser und Rundtürme aus Bruchstein, Balken mit Schneekante, Schießscharten, Holztore, Fackeln, Eiszapfen, Holzhäuser, aufgestellte Baumstämme, Wege aus Steinplatten.
- **Zeichen entfernt:** leuchtende Streifen und Risse, Lichthöfe, schräge Eisplatten (sahen aus wie Krallen oder Pfeile), Pfützenflecken.
- **Nachgebessert:** Atomsiedlung mit größeren, deutlicheren Staubflecken; Kristallhöhle ohne Sterne und Mond über dem Fels.
- **Dateien:** `shared/BildEis`, `client/Wandeis`, `client/Anbaueis`. Neue Stoffe: BD_Eis, BD_Schnee, BD_Pulverschnee (30 insgesamt). `Kartenbild.WERTE` merkt sich zusätzlich `Sky.StarCount` und `Sky.MoonAngularSize`; Räumbrocken am Wegrand (`Anbau`) bleiben auch an dicken Wegen unter 0,55 Studs.
- **Sichtbare Teile vorher → jetzt (Hoch / Mittel / Niedrig):** Gletscher 8089 → 7142 / 5022 → 4343 / 3966 → 3266; Frostfestung 12170 → 12023 / 8051 → 7323 / 6647 → 5510. Lampen auf Hoch: 12 → 11, 22 → 16.
- **Gegner an der Kante (Mittelwert, Hoch / Mittel / Niedrig):** Gletscher 81,7 → 107,0 / 90,2 → 107,4 / 93,2 → 113,6; Frostfestung 84,1 → 111,9 / 93,4 → 113,6 / 95,7 → 120,0. Keine der 576 Stellen liegt unter 95 % des alten Werts.
- **Offen:** nichts davon in echtem Studio oder auf einem Handy gesehen.

### Echte Oberflächen auf Lavagrube und Vulkankrater
- **Lavagrube:** Gießerei in der Grube: Ziegelmauern mit Stahlträgern und rostigem Blechsockel, Kessel und Tiegel, Ofenklappen, Kokillen, Rohre, Leitern, Schienen mit Schwellen, Riffelblech, Beton- und Stahlboden, Ölflecken.
- **Vulkankrater:** wilder Kraterboden: Basaltsäulen, Ascheschichten, rote Schlackenbänke, Felstrümmer, Fixseile und Messkästen; dazu ein Forschungsposten aus Blechhütten mit orangen Kanten und eine Messkapsel an zwei Drahtseilen über der Mitte.
- **Lava:** alle Flächen am alten Ort und weiter leuchtend orange, auf „Hoch“ von dunkler Kruste eingefasst (auf „Mittel“ nur teilweise).
- **Tag statt Nacht:** Beide Karten haben jetzt auf jeder Stufe Tageslicht (`Lighting.ClockTime` 14 ohne Schatten); der Nachtschein am Horizont ist fort.
- **Dateien:** `shared/BildLava`, `client/Wandlava`, `client/Anbaulava`. 32 Stoffe insgesamt. In `Wandeis` sind die ungenutzten Variablen `BETON` und `wahl` fort.
- **Sichtbare Teile vorher → jetzt (Hoch / Mittel / Niedrig):** Lavagrube 7416 → 7294 / 4685 → 4233 / 3895 → 3240; Vulkankrater 10689 → 10451 / 6819 → 6028 / 6031 → 4649. Lampen auf Hoch: 27 → 26, 47 → 36.
- **Gegner an der Kante (Mittelwert, Hoch / Mittel / Niedrig):** Lavagrube 64,4 → 84,4 / 65,8 → 90,0 / 65,9 → 93,7; Vulkankrater 65,6 → 84,3 / 67,0 → 84,0 / 66,7 → 90,8. Keine der 576 Stellen liegt unter 95 % des alten Werts.
- **Offen:** nichts davon in echtem Studio oder auf einem Handy gesehen.

### Kleine Korrektur
- **Start bei Zombies:** Der Blick beim Einstieg wird in echter Augenhöhe gemessen. Vorher schaute man manchmal über eine halbhohe Kiste hinweg und stand nach dem Landen davor.

## Neu in R-4.6: Zombie-Karte fast dreimal so groß, Menü vor dem Match, Granaten zum Zielen, echte Oberflächen

### Zombies
- **Karte „Sperrwerk“:** 51 statt 34 Räume. Die alten Räume haben rund 1,8-mal so viel Fläche, die Karte misst 513 × 228 statt 288 × 177 Studs, dazu Keller, Obergeschoss und Dach. Neu: Sägewerk, Bowlingbahn, Feuerwache, Wäscherei, Kino, Schlafsaal, Bibliothek, Musikzimmer, Kanalisation, Tresorraum, Alter Stollen, Pilzkeller, Spielhalle und vier Dächer (Solarfeld, Gewächshaus, Sportplatz, Sternwarte). Jeder Raum hat eigene Farben und einen großen Blickfang.
- **66 Türen** statt 39 (750 bis 2.000 Punkte), rund 30 Kaufstellen mehr, jeder Raum hat mindestens zwei Ausgänge.
- **Kaufen nur noch auf der Karte:** Knopf und Taste des Kaufmenüs sind weg. Waffen, Fähigkeiten, Panzerung, Granaten und Verbesserungen stehen alle an eigenen Stationen. Jede Fähigkeit hat einen Automaten mit eigener Form und Farbe, die Werkbank erkennt man von weitem.
- **Neue Kaufkarte:** Bild der Ware, Wirkung, Preis und ob das Geld reicht, gerade und lesbar, auch auf dem Handy.
- **Granaten:** Halten zeigt Bogen und Wirkungskreis, Loslassen wirft. Doch nicht werfen: rechte Maustaste oder R, Controller L2 oder X, Handy den Finger wegziehen. Ausholen, Werfen und Zurück zur Waffe sind animiert, auch für andere sichtbar. Schaden und Radius sind gleich.
- **Zwei Fehler behoben:** Zombies rutschten in schmalen Spalten zwischen Maschinen ab und erreichten den Spieler obendrauf nie. Knapp unter der Decke sprangen sie ins Stockwerk darüber.
- **Dateien:** `ZmKarte` (Grundriss), `ZmBau`, `ZmRaeume` (Einrichtung), `Warenkarte`, `ZmOrte`, `ZmMoebel`, `Wurf`, `Wurfhand`, `Wurfziel`. Prüfungen: `zmkarte`, `zmkauf`, `zmorte`, `wurf`.

### Menü vor dem Match
- Wer in der Lobby ein Portal betritt, bekommt ein Menü: öffentlich oder privat, mit oder ohne Bots, Runden, Rundenlänge, Spielerzahl. Privat gibt es einen Code für Freunde. Prüfung: `modusmenue`.

### Skins und Auren
- **Zwölf Skins neu und kantig gebaut:** Drachenfürst und Drachenglut mit Schuppen, Hörnern, Krallen und Panzerplatten, dazu Tiger, Zebra, Kätzchen, Wassermelone, Honigwabe, Chrom, Goldritter, Graffiti, Saphirkern und Rubinfürst. Trefferzonen gleich.
- **Aura-Kreis bleibt am Boden:** Beim Springen wird er schwächer, beim Landen kommt er weich zurück.

### Tempelhof, Kirschgarten und Tempelruinen

- **Tempelhof:** gepflegter Hof bei Tag: große Steinplatten, helle Quadermauer mit Gesims und Ziegelband, verputzte Häuser mit Ziegeldach, Nischen mit Krügen, Rankgitter, Rasenbeete, Platten mit Raute im Belag.
- **Kirschgarten:** Frühlingsvormittag: Rasen, Kieswege, Holzmauer mit Papierfenstern, Schiebetüren, Bambuszaun, Kirschzweige, Teiche und Wasserrinnen, warmes Licht in den Teehallen. Das große Tor ist ein schlichtes Holztor.
- **Tempelruinen:** überwachsen und verfallen: Kopfsteinpflaster mit Moos, bröckelnder Putz, ausgebrochene Steine, Ranken und Wurzeln, Laub, Dunst zwischen den Bergen, Licht in allen Hallen.
- **Zeichen entfernt:** Mäander an den Tempelwänden (einem Hakenkreuz ähnlich), Seil, Papierstreifen und goldene Tafel am Tor, rote Scheibe auf weißen Rollbildern (jetzt rosa), goldene Figuren (jetzt Steintiere).
- **Dateien:** `shared/BildTempel`, `client/Anbautempel`, `client/Wandtempel`; `client/Anbauteile` enthält gemeinsame Handgriffe, die vorher in `Anbauhoehe` standen.
- **Sichtbare Teile vorher → jetzt (Hoch / Mittel / Niedrig):** Tempelhof 8254 → 8147 / 5072 → 4921 / 4208 → 4155; Kirschgarten 8807 → 8765 / 5565 → 5512 / 4511 → 4485; Tempelruinen 12315 → 12166 / 7984 → 7950 / 6845 → 6712.
- **Gegner an der Kante (Mittelwert, Hoch / Mittel / Niedrig):** Tempelhof 57,7 → 78,8 / 62,8 → 75,9 / 63,6 → 76,0; Kirschgarten 67,8 → 94,2 / 69,9 → 82,1 / 73,8 → 88,7; Tempelruinen 58,0 → 77,2 / 60,6 → 72,9 / 62,4 → 74,5. Keine der 864 Stellen liegt unter 95 % des alten Werts.
- **Offen:** nichts davon in echtem Studio oder auf einem Handy gesehen.
- **Skin „Nachtschicht“ (Verkauf noch aus):** kräftigeres Gelb und nachtblaues statt blaugraues Blech. Vorher war er auf den Sandkarten und im Containerhafen deutlich schlechter zu sehen als der gewöhnliche Roboter, das wäre ein Vorteil für Geld gewesen. Jetzt sind es auf jeder Karte mindestens 74 % (vorher 53 %).

### Turmarena, Mondbasis und Dachgarten

- **Turmarena:** jetzt Tag statt violetter Nacht, alter Platz mit Kopfsteinpflaster, abgeblätterter Putz, Fensterläden, Silos und eine Bronzekugel über der Mitte. Zum Zurechtfinden hat jeder Bereich seine Farbe: Norden Ziegelrot, Mitte Ocker, Süden Blaugrün; jede Ebene der Türme hat ein eigenes Band.
- **Mondbasis:** bleibt Nacht mit Sternen und Erde, dazu warmes Flutlicht, echter Mondboden mit Kratern und Fahrspuren, Mauer aus gealterter Technikverkleidung, Bullaugen, Kühlrippen und Folie.
- **Dachgarten:** Nachmittagssonne, Backstein, Betondach mit Flicken, Pfützen, Gras in den Fugen und Laub, Holzstege, Terrakottakübel, Licht in beiden Hallen.
- **Dateien:** `shared/BildHoehe`, `client/Anbauhoehe`, `client/Wandhoehe`. Haken: je ein `require` in `Kartenbild`, `Mauerwerk`, `Anbau`; neues Feld `ort` in `Bildart` (eine Farbregel gilt nur in einem Bereich der Karte).
- **Sichtbare Teile vorher → jetzt (Hoch / Mittel / Niedrig):** Turmarena 8295 → 7586 / 5422 → 4685 / 3958 → 3377; Mondbasis 7314 → 6969 / 4767 → 4197 / 3823 → 3326; Dachgarten 8332 → 8299 / 5354 → 5207 / 3923 → 3893.
- **Lampen (vorher auf jeder Stufe gleich):** Turmarena 30 → 18/18/12, Mondbasis 26 → 26/26/16, Dachgarten 12 → 11/11/6. **Schatten auf „Hoch“:** Turmarena 171 → 185, Dachgarten 151 → 173, Mondbasis 163 gleich. **Fertige Formen:** Mondbasis 78 → 117, sonst gleich.
- **Stoffe (Hoch / Mittel, „Niedrig“ keine):** Turmarena 8/5, Mondbasis 7/5, Dachgarten 7/5; in der Spieldatei zusammen 23.
- **Gegner an der Kante (Mittelwert, Hoch / Mittel / Niedrig):** Turmarena 67,1 → 76,4 / 67,4 → 83,4 / 66,9 → 82,8; Mondbasis 54,9 → 72,0 / 58,2 → 66,7 / 60,3 → 69,3; Dachgarten 58,5 → 73,4 / 62,0 → 72,1 / 60,2 → 70,2. An 65 von 864 Stellen liegt der Wert unter 95 % des alten (Turmarena 42, Mondbasis 16, Dachgarten 7).
- **Prüfungen:** alle Reihen und die strenge Typprüfung grün: kartenbild 814, mauerwerk 18, werkbank 66 + 27, lauf 140, details 11, huellen 13 + 22, zierwerk 12 + 59, raum 23, ruckeln 24, zeichen 21, wechsel 23, graffiti 15, gefecht 24, mondvulkan 21, ware 43, spiel 665 (zwei Startwerte).
- **Offen:** nichts davon in echtem Studio oder auf einem Handy gesehen.

## Neu in R-4.5: Licht im echten Studio eingestellt, Zombies springen nicht mehr auf den Kopf

- **Karten nicht mehr überstrahlt:** Werkhalle, Großstadt, Schrottplatz, Neonkreuzung, Neon-Distrikt und die Zombie-Karte waren in echtem Roblox viel zu hell, Wände und Böden sahen weiß aus. Licht und Lampen sind jetzt dort nach Augenmaß eingestellt; Containerhafen und Polarstation nur leicht.
- **Zombies bleiben am Boden:** Wer beim Spieler stand und zuschlug, galt als festgefahren und sprang – so standen sie bis zu drei hoch auf seinem Kopf. Jetzt springen sie nur noch, wenn etwas im Weg ist.
- **Start bei Zombies:** Man schaut jetzt dorthin, wo am meisten freie Sicht ist, nicht mehr manchmal vor eine Wand.
- **Lobby:** etwas weniger Belichtung, der große Schriftzug an der Stirnwand ist rot statt gelb und zwischen den Portalschildern ganz zu lesen.

## Neu in R-4.4: Große Zombie-Karte, mehr Wellen, mehr zu kaufen

- **Eigene Karte „Sperrwerk“:** 34 Räume auf vier Höhen, vom Keller bis zum Dach, mit breiten Treppen. Rund viermal so viel Platz wie auf der größten anderen Karte. Zombies spielt immer dort.
- **Türen kaufen:** Am Anfang sind drei Räume offen. 39 Rolltore, Gitter und Schutthaufen öffnet man mit Punkten (750 bis 2.000). Name und Preis stehen dran. Offen heißt offen für alle, bis zum Ende des Matches. 22 davon reichen, um in jeden Raum zu kommen. Jeder Raum hat mindestens zwei Ausgänge.
- **Kaufen geht jetzt auf der Karte:** hingehen, lesen, E drücken (Handy: NUTZEN, Controller: Y). Der Laden im Menü ist nur noch in der Pause offen.
  - Waffen an den Wänden, eine Zufallskiste mit offen gezeigten Chancen (sie wandert), Schmiede für stärkere Waffen, Rüstkammer für Panzerung.
  - Zehn Automaten mit Verstärkungen, zum Beispiel mehr Leben, schneller laufen, schneller nachladen. Vier trägt man zugleich, zwei weitere Plätze gibt es zu kaufen.
  - Vier Sorten Granaten: Splitter, Kälte, Brand, Magnet. Taste halten zeigt den Bogen, loslassen wirft.
  - Stromschalter, drei Fallen, ein Geschütz und eine Schnellbahn zwischen den Stockwerken.
- **Extras:** Zerlegte Zombies lassen manchmal etwas liegen: doppelte Punkte, volle Magazine, halbe Preise, kurze Unverwundbarkeit oder „Alle kaputt“.
- **Mitspielern aufhelfen:** vier Sekunden neben dem Gefallenen stehen.
- **Alles nur mit Punkten aus dem Match, nichts davon für Robux.** Nach dem Match ist es weg. Schaden und Feuerrate der Waffen sind gleich geblieben.
- **100 Wellen und mehr:** Welle 1 bis 10 schafft auch ein Anfänger mit dem Blaster. Bis 25 geht es entspannt, 25 bis 30 wird es spannend. Ab 31 bringt jeder Zehnerblock etwas Neues: Schildträger, Flitzer, Kettenzünder, Flicker. Es kommen viele Zombies, dafür hält jeder wenig aus.
- **Bosse:** Welle 10 und 20 der Schrottkönig, ab 30 alle fünf Wellen ein anderer: Sägewalze, Magnetkoloss, Schrotthornisse, Glutofen, Schrottdrache. Welle 75 bringt zwei zugleich, Welle 100 den Haldentitan mit sechs Armen zum Abschießen und drei Phasen. Vor jedem Schlag leuchtet die gefährliche Fläche am Boden. Die Welle nach einem Boss ist ruhig.
- **Ersatz-Akkus:** Fällt der Letzte, springt ein Akku ein, und er steht an derselben Stelle wieder auf. Drei gibt es zum Start, jeder besiegte Boss bringt einen dazu.
- **Pausen:** Zwischen den Wellen wird man heil. Sind alle bereit (E, Y oder der Knopf BEREIT), geht es gleich weiter.
- **Fair:** Zombies steigen nie direkt vor dir ein und schlagen erst zu, wenn sie aus dem Boden sind. Stehen viele um einen herum, treffen sie trotzdem nur in Abständen: am Anfang höchstens alle 0,9 Sekunden, in Welle 25 alle 0,4; ab Welle 60 schützt das nicht mehr.
- **Team-Hilfe:** Wer mitgekämpft und wenig Punkte hat, bekommt zu mehreren nach der Welle so viel dazu, wie ein neuer Spieler als Startgeld bekäme.
- **Gehen und Wiederkommen:** Wer das Spiel verlässt und ins selbe Match zurückkommt, hat seine Punkte, Käufe und Stufen noch.
- **Meilensteine:** Bestwert und kleine Feier bei Welle 10, 20, 30, 50, 75 und 100.
- **Private Runden (noch nicht freigeschaltet):** Die Regeln für Härte, Bosse, Startwelle und Leben sind für die neue Karte schon eingebaut.
- **Wie weit kommt man?** Mit künstlichen Spielern gerechnet, das sind keine echten Menschen, im Mittel: Anfänger bis etwa Welle 20, ein Kind bis 26, am Handy bis 40, ein guter PC-Spieler bis 46, zu viert bis 47. Bis Welle 25 verdient man allein genug für eine Waffe, vier Verstärkungen am Automaten, zehn Stufen in der Schmiede und Rüstkammer und mindestens 14 der 22 nötigen Türen.
- **Niemand ist oben sicher:** Wer auf einem Tisch, einem Fließband oder dem Boxring steht, zu dem springen die Zombies nach vier Sekunden hinauf.
- **Vor dem Hochladen gefunden und behoben:** Wer von der Galerie in die Gießerei sprang, wurde zurückgesetzt und konnte rund eine Sekunde nicht schießen. „Hilf auf“ erschien auch durch Wände und verdeckte an fünf Stellen den Kauf.
- **Ehrlich:** Alles ist bisher nur in der Nachbildung am Rechner geprüft. In echtem Roblox hat es noch niemand gesehen oder gespielt. Ob es sich leicht genug anfühlt, zeigt erst ein echtes Match.
- Für Entwickler: Räume, Türen und Plätze in `src/shared/ZmKarte.luau`, Waren und Preise in `ZmWaren.luau`, gebaut von `src/server/ZmBau.luau`, Wege in `ZmWege.luau`, Käufe in `ZmKauf.luau`, Granaten in `Granaten.luau`. Wellen in `Wellen.luau` (Härte: `W.HIEB`), Ablauf in `Zombies.luau`, Bosse in `Bosse.luau` und `Bosstaten.luau`. Wie weit jemand kommt, rechnet `RECHNEN=1 sh tests/zombies.sh`. Neue Prüf-Reihen: `zmkarte`, `zmkauf`, `granaten`, `zmorte`.
- Flucht: Nach Welle 20, 25, 30 … ruft die Gruppe am Funkgerät der Start-Halle einen Hubschrauber (Mehrheit der lebenden Spieler, 28 s Zeit). Es folgt eine schwerere Welle mit dem Kettenwächter; fällt er, landet der Hubschrauber auf dem Dach und wartet 45 s. Wer einsteigt, ist entkommen: alles doppelt und ein fester Teil dazu (`Fortschritt.fluchtLohn`). Ablauf in `src/server/Flucht.luau`, Zeiten, Weg und Kamera in `src/shared/Hubschrauber.luau`, Modell in `src/client/Hubbau.luau`, Bild und Film in `src/client/Fluchtbild.luau`, Boss in `Fluchtboss`, `Bossform4`, `Bossregung4`.

## Neu in R-4.3: Große Lobby, sieben feste Portale, mehr Ton und Effekte

- **Alle sieben Spielarten haben ihr eigenes Portal, immer am selben Platz und immer offen.** Nur die Karte dahinter wechselt von Pause zu Pause. Jedes Portal geht seine Karten der Reihe nach durch, darum steht dieselbe Karte frühestens in der 4. Pause danach wieder dort; keine Karte steht an zwei Portalen zugleich.
- **So einigen sich acht Leute:** Über jedem Portal mit Stimmen steht ihre Zahl, lesbar durch die ganze Halle. Oben in der Mitte stehen die beliebtesten Spielarten. Im Menü sind alle sieben als Kacheln auf einen Blick da, auch auf dem kleinsten Handy ohne Rollen.
- **Wer gewinnt:** die meisten Stimmen, bei Gleichstand der Zufall unter den besten. Stimmt niemand, kommt dran, was am längsten nicht gespielt wurde.
- „Passt zu deiner Aufgabe“ hängt an den Portalen für die Aufgaben von heute; gibt es keine, an denen für die Aufgaben der Woche.
- Von den sieben Portalen summen nur die zwei nächsten.
- **Neue Halle:** 260 statt 156 Studs weit, mit Obergeschoss, Fensterfront zum Landedeck, einem riesigen Roboter hinter dem Startplatz und sieben Wegen, die vom Startplatz zu den Portalen führen.
- **Neue Portale:** Risse, durch die man in die Welt der Karte sieht, von vorn und von hinten gleich. Jede Spielart hat eigene Farbe, eigenen Stoff und ein eigenes Wahrzeichen. Wer hindurchläuft, sieht und hört es, und alle anderen auch.
- **Drei Bauarten halten die Risse offen:** Stahlträger, Baggerarme mit Kolben und Winden mit Ketten. Nebeneinander stehen nie zwei gleiche.
- **Durchgang:** Der Sog schwillt an, bis man im Riss steht. Das volle Programm kommt je Portal höchstens alle 2,5 Sekunden, dazwischen knistert es nur. Für den eigenen Durchgang sind immer Teilchen zurückgelegt.
- **Ankunft:** Die Kamera schaut knapp über den eigenen Kopf, so sind alle sieben Portale sofort zu sehen. Dicht vor einem Portal stehen Spielart und Karte auf Augenhöhe.
- **Theke „ERSATZTEILE“** an der Westwand, mit Schraubstock, Zahnrädern, Federn und Akkus. Früher stand dort eine „Ölbar“; Flaschen und Gläser gibt es in der Halle nicht mehr.
- **Mehr Ton und Effekte** in Halle, Menü und Match (`Effekthalle.luau`, `Effektkampf.luau`): Geräte, Automaten und Denkmäler antworten, Kugeln klingen je nach Stoff, wo sie einschlagen. Nichts davon übertönt Schüsse oder Schritte, alles hängt am Regler „Effekte“ und an der Grafikstufe.
- Bisher nur in der Nachbildung und im eigenen Malprogramm geprüft, noch nicht in echtem Roblox angesehen oder angehört.
- Für Entwickler (Halle und Portale): alle Maße und Plätze der Halle in `src/shared/Hallenmass.luau`, gebaut in `src/server/Hallen*.luau`; Gestell der Portale in `src/server/Portalbau.luau`, der Riss darin in `src/client/Portal*.luau`. Bauarten und Maße in `src/shared/Portalmass.luau`. Prüf-Reihen `halle`, `portale`, `effekte`, `zierwerk`.
- Für Entwickler (Abstimmung): Reihenfolge, Farben, Kartenwahl und Sieger stehen in `src/shared/Regeln.luau` (`R.PORTALE`, `R.PORTALFARBE`, `R.portalKarten`, `R.wahlSieger`), Kacheln und Schilder in `src/client/Wahlfeld.luau`; neue Prüf-Reihe `wahl`.

## Neu in R-4.3: Echte Oberflächen auf sechs weiteren Karten

- **Neon-Distrikt:** altes Ziegelviertel bei Nacht, abgeblätterter Putz, rostige Rollläden, wenige rote Reklamen. **Neonkreuzung:** Technikfronten aus Blech, Lochplatten und Beton, kaltes weißes Licht. Leuchtkanten sind Blechleisten oder weg; Fratzen, Graffiti und Bestien bleiben.
- **Containerhafen:** dunstiger Morgen, Mauer aus gestapelten Containern in geripptem Blech, Reifen, Planen, Taue, rostige Kräne. **Schrottplatz:** Nacht mit warmem Lampenlicht, Boden aus Schlacke, Mauer aus geflickten Blechtafeln, gepresste Ballen.
- **Großstadt:** jetzt Tag statt Nacht, abblätternder Putz, Ziegel, Schalbeton, Pfützen, Risse und Stellplätze auf dem Asphalt, Licht in jeder offenen Halle. **Werkhalle:** jetzt Tag, rußige Ziegelfabrik, Stahlstützen, Riffelblech-Wege, Holzboden in den Hallen.
- **Nachgebessert:** Ziegel und Putz kleiner und passend zur Größe der Roboter; neues Rostbild mit Läufern statt rosa Klecksen (`BD_Rostlauf`, die Polarstation behält `BD_Rostblech`); Container mit echten Rippen (`BD_Rippenblech`); Graffiti behalten ihre alten Farbsätze.
- **Technik nachgebessert:** Wolken gehören jetzt zur Karte (vorher blieben die der Vorkarte stehen); Schritte sind auf jedem Block genau so laut wie vorher (`Tritt`-Zettel, 34 Blöcke wären sonst lauter); flache Bodenteile liegen mindestens 0,03 Studs auseinander, keine neuen Flimmerpaare; neun Wandteile standen 0,61 bis 0,64 Studs vor, jetzt höchstens 0,6. Zu jedem Punkt gibt es eine Prüfung mit Gegenprobe.
- **Sichtbare Teile vorher → jetzt (Hoch / Mittel / Niedrig):** Distrikt 11871 → 10836 / 7529 → 6897 / 3485 → 2740; Kreuzung 8186 → 7705 / 5009 → 4697 / 1932 → 1644; Hafen 8466 → 8132 / 5116 → 4313 / 1601 → 1358; Schrottplatz 8195 → 8015 / 5252 → 4816 / 1731 → 1676; Großstadt 11956 → 11719 / 8115 → 7503 / 3333 → 3225; Werkhalle 8280 → 7769 / 5272 → 4739 / 1704 → 1672.
- **Lampen (vorher auf jeder Stufe gleich):** Distrikt 41 → 41/41/26, Kreuzung 25 → 25/25/17, Hafen 11 → 10/10/6, Schrottplatz 27 → 27/27/23, Großstadt 43 → 38/38/22, Werkhalle 26 → 25/25/17.
- **Mehr Schatten auf „Hoch“:** Hafen 149 → 169, Schrottplatz 160 → 170, Großstadt 425 → 452, Werkhalle 160 → 225; Distrikt (414) und Kreuzung (158) gleich.
- **Stoffe (Hoch / Mittel, „Niedrig“ keine):** Distrikt 7/5, Kreuzung 8/6, Hafen 9/6, Schrottplatz 7/5, Großstadt 7/5, Werkhalle 9/5. In der Spieldatei zusammen 20 Stoffe mit 59 verschiedenen Bildern (R-4.1: 8 mit 24). Jede Karte holt nur ihre eigenen.
- **Gegner an der Kante (Mittelwert, Hoch / Mittel / Niedrig):** Distrikt 64,1 → 82,5 / 64,3 → 80,5 / 55,8 → 73,3; Kreuzung 67,3 → 84,2 / 66,5 → 83,5 / 57,4 → 77,5; Hafen 54,5 → 78,2 / 56,7 → 75,5 / 52,5 → 72,6; Schrottplatz 63,0 → 73,8 / 65,6 → 74,0 / 61,8 → 73,2; Großstadt 63,0 → 79,7 / 65,2 → 76,5 / 63,5 → 76,0; Werkhalle 64,3 → 82,3 / 65,0 → 80,9 / 63,1 → 84,0. 1704 Vergleiche an festen Stellen und 840 an den Stellen der Prüfer: keiner unter 95 % des alten Werts.
- **Dateien:** je Gruppe `Bild…`, `Wand…`, `Anbau…` (Neon, Rost, Stadt). Haken in `Kartenbild` (Horizontfarbe, Wolken, Zettel `Tritt` und `AlteWand`; erloschenes Neon bleibt auf „Niedrig“ stehen), `Bildart`, `Ferne`, `Zierwerk`, `Wandbau`, `Ton`, `Graffiti`, `Leistung`.
- **`tests/spiel` angepasst:** Großstadt und Werkhalle haben als Tag-Karten keinen Nachtschein am Horizont mehr; der Boden der Neon-Karten zählt als Helligkeit im eigenen Licht statt als reine Farbe. Gelesen wird jetzt die eigene Farbe des Bodens, nicht die für das Bild aufgehellte (das machte die Prüfung vom Startwert abhängig).
- **Prüfungen:** alle 18 Reihen und die strenge Typprüfung grün: kartenbild 582, mauerwerk 18, werkbank 65 + 27, lauf 138, details 11, huellen 13 + 22, zierwerk 12 + 40, raum 23, ruckeln 24, zeichen 21, wechsel 23, graffiti 15, gefecht 24, mondvulkan 21, spiel 663 (zwei Startwerte), roboter 156.
- **Offen:** nichts davon in echtem Studio oder auf einem Handy gesehen. Zuerst ansehen: Bilder je Sekunde auf Großstadt und Werkhalle (mehr Schatten), Wolken, Pfützen, Dampf, Kachelung der Ziegel.

## Neu in R-4.3: Mehr für Raketenkrieg, Klassik und Team-Deathmatch

**Raketenkrieg**
- Drei Raketen: Bohrer, Nebelwerfer, Zwilling. Zwei Bauten: Störsender, Fangnetz. Zu finden im Basis-Menü (Taste B, am Handy BASIS).
- Ein Kommando: Sprungdüse, Reparaturfeld oder Aufklärer. Einsetzen mit Taste F, Steuerkreuz rechts oder dem runden Knopf am Handy. Wechseln im Basis-Menü unter „Ausbau“.
- Wetter (Sandsturm, Gewitter, Schrottregen) und Versorgungskisten. Tafeln oben sagen „in 12 s“ (kommt) oder „noch 12 s“ (läuft).
- Dazu Basis-Stufen, Vorteile am Funkturm, Notstrom und Überstunde (die Überstunde kam in Probespielen nie vor).

**Klassik**
- Neun Sonderrunden, zum Beispiel Finsternis und Nebelbank. Die Kartenwahl sagt sie vorher an.
- Acht Kombos: Auf der Karte steht jetzt „Kombo: Eissturm“ und darunter, welche Fähigkeit dazugehört.
- Sechs neue Fähigkeiten, Goldkarten, „Neu mischen“, Rache, Zweikampf und ein Schrottring, der die Arena enger macht.

**Team-Deathmatch**
- Belohnung für 3, 5, 7 und 10 Abschüsse ohne Tod: Drohne, Schildfeld, Orbitalschlag, Wächter. Einsetzen mit E, Y oder dem Knopf EINSETZEN.
- Marken sammeln, Sendezone halten, vier Verstärker, Kopfgeld, Hilfe für das hintere Team, Schlussphase mit Verlängerung.

**Private Runden: noch nicht spielbar**
- Fertig ist die Einstellseite: Spielart, Plätze, Bots und Länge stehen oben, darunter fertige Pakete, alles andere zum Aufklappen.
- Es fehlt der Warteraum mit Gastgeber. Deshalb führt im Spiel noch kein Knopf dorthin.

**Vor dem Hochladen gefunden und behoben**
- Fiel nach einer torlosen Verlängerung noch jemand, brach die Siegerehrung nach 0,8 statt 12 Sekunden ab.
- Wer untätig in der Lobby wartete, sah trotzdem Wetter, Ansagen und die roten Ränder des Schrottrings.
- Der Köder trug keine Aura und keine Anbauten und war dadurch sofort als falsch zu erkennen.
- Mit einer Sprungdüse waren mehrere Sprünge hin und her möglich, ohne dass der Schummel-Schutz es merkte. Jetzt zählt sie nur für einen.
- Fiel ein Roboter durch sein eigenes Nachbeben am Stachelpanzer des Gegners, setzte die Berechnung der Extras für einen Augenblick aus.
- Reparieren in der Überstunde geht nicht; jetzt steht da auch, warum. „Wie immer“ nennt für den Raketenkrieg jetzt 6 statt 12 Minuten.
- **Handy:** Meldungen, Ansagen und Tafeln suchen sich jetzt den freien Platz zwischen Leisten und Knöpfen. Vorher lagen sie auf kleinen Handys übereinander und über den Knöpfen (`Hud.frei`, Prüfung `tests/anzeige`).
- Prüf-Reihen dazu: `sh tests/nachlese.sh` und `sh tests/anzeige.sh` (mit `MODUS=rk`, `kl` oder `tdm` für die drei Spielarten), dazu neue Zeilen in `klassikneu`.

## Neu in R-4.2: Laden für Robux (Verkauf noch aus)

- Neue Menü-Seite „Laden“ mit zehn Artikeln: Einsteiger-Satz, VIP, Skin „Nachtschicht“, dazu fünf einzelne Teile, ein Satz mit vier Teilen und das Lobby-Feuerwerk (5 Stück). Alles ist nur Aussehen, nichts macht stärker, nichts ist Zufall.
- **Der Verkauf ist aus.** In `src/shared/Verkauf.luau` stehen alle Nummern auf 0. So gibt es im Spiel keinen Laden und keinen Hinweis, alles ist wie bisher. Die Schritte zum Einschalten stehen in `ROBLOX-SEITE.md`, Abschnitt „Laden gegen Robux“.
- **Die drei Start-Artikel sind fertig gebaut:** Skin „Frische Farbe“ (weißer Roboter mit Mint-Guss, Farbkanister und Farbrolle), Hut „Farbeimer“, Schussfarbe „Minzspritzer“; VIP mit goldenem Namensschild, Aura „Goldnieten“ und Schussfarbe „Goldniete“; Skin „Nachtschicht“ (Werk bei Nacht: Fenster gehen an und aus, das Rolltor fährt, die Rundumleuchte dreht). Auf der dunkelsten Karte ist „Nachtschicht“ nachgerechnet so gut zu sehen wie der gewöhnliche Roboter, auf hellen Karten etwas schlechter. Auf jeder der 20 Karten sind mindestens fünf Gratis-Skins noch schlechter zu sehen: Es ist also keine Tarnung für Geld.
- Das goldene Schild steht über dem Kopf nur in der Lobby zwischen den Matches, dazu in der Punktetafel und bei der Siegerehrung. Im Kampf sieht der Name aus wie bei allen, im Team-Match bleibt er in der Teamfarbe. Neue VIP-Gäste werden in der Lobby kurz begrüßt.
- Preise stehen nirgends im Spiel. Es fragt sie bei Roblox ab, je Land können sie verschieden sein.
- Den Besitz prüft nur der Server, jedes Mal frisch bei Roblox. Eine Gratis-Probe zählt nicht. Wird ein Kauf zurückgegeben, sind die Teile wieder weg, und das erspielte Teil sitzt wieder. Beim Feuerwerk bleibt der Vorrat nach einer Rückgabe.
- **Niemand zahlt doppelt:** Wer den Satz „Nachtschicht“ hat, bekommt für seine vier Teile kein Kauffenster, und wer alle vier Teile hat, keines für den Satz. Hat jemand schon einige Teile und wäre der Rest einzeln billiger, steht beim Satz ein Rat statt des Knopfs.
- Das Feuerwerk ist das einzige, was man mehrmals kaufen kann. Ware und Kaufnummer werden zusammen gespeichert, erst danach bekommt Roblox die Bestätigung. So kommt jeder Kauf genau einmal an. Beginnt das Match in weniger als 11,5 Sekunden, wird nicht gezündet und kein Stück verbraucht. Brennt schon eines, wartet das Match, bis es aus ist.
- Kein Kauffenster im Kampf und nicht nach dem Ausscheiden. Auch der eingebaute Laden von Roblox ist in der Runde ausgeblendet.
- „Pass+ für immer“ ist fertig, bleibt aber gesperrt: In der Reihe liegen noch Coins und Kisten.
- Nicht geprüft: echter Kauf in Studio und im veröffentlichten Spiel. Alles lief bisher nur in der Nachbildung.
- Für Entwickler: `Verkauf.luau` (Artikel), `Kaufteile.luau` (Teile), `Kauf.luau` (Besitz), `Kaufbeleg.luau` (Kaufbestätigung), `Ladenstand.luau` (Tragen, Vorrat), im Client `Laden.luau`, `Kauffenster.luau`, `Kaufbild.luau`, `Kaufkarte.luau`, `Goldschild.luau`; Aussehen in `SkinKauf.luau`, `AuraKauf.luau` und `HutBau.luau` (Hüte ab 1001); Prüf-Reihen `sh tests/kauf.sh` (vier Teile: aus, an, laden, start), `sh tests/ware.sh` und `sh tests/zusammen.sh` (jede Schalterstellung einzeln).

## Neu in R-4.2: Abschuss-Effekte und Feuerwerk

- **Abschuss-Effekte:** So zerfällt ein Roboter, den du besiegst. Alle sehen es, höchstens 2,6 Sekunden, nichts blitzt. Bei Zombies gelten sie nicht. Auswahl im Menü unter „Skins“, fünfter Knopf „Effekte“. Abschalten: Menü „Profil“.
- **Drei gibt es ohne Robux:** „Frostbruch“ gehört dir ab 100 Abschüssen, „Schaumparty“ (1.800 Coins) und „Goldschrauben“ (4.500 Coins) kaufst du mit Coins. In Kisten stecken sie nicht, Bots tragen keine.
- Im Laden (Verkauf noch aus) liegen dazu „Licht aus“ und „Konfettiknall“. Der Satz „Nachtschicht“ hat jetzt seine eigenen Formen: Grubenlampe (Hut, leuchtet nur zum Schein), Warnlichter (Aura) und Signalbernstein (Schussfarbe, nie schwächer als ein normaler Schuss).
- **Lobby-Feuerwerk:** rund elf Sekunden, drei Salven und ein Finale, Ton in fünf Schichten. Es platzt hoch in der großen Halle, unter dem offenen Auge im Dach, vor den Fenstern und hinter dem Koloss, kleinere Sterne auch zwischen den Portalen. Jede Rakete sucht sich einen Platz, den du gerade siehst: zwei von drei dort, wo du hinschaust, der Rest rundherum. Zündest du selbst, geht das Menü zu. Schaust du dabei auf eine Wand, dreht sich die Kamera einmal zum Feuerwerk, danach schaust du, wohin du willst. Ziehst du mittendrin einen neuen Skin an, läuft es weiter. Nur in der Lobby, nie zwei zugleich, beim Matchbeginn sofort vorbei.
- Nicht geprüft: Aussehen und Töne in echtem Roblox. Bilder und Prüfungen kommen aus der Nachbildung.
- Für Entwickler: `AbgangBahn.luau` (Flugbahnen), `AuraTeil5.luau`, im Client `Abgang.luau` und `Feuerwerk.luau`; Prüf-Reihen `sh tests/abgang.sh` und `sh tests/feuerwerk.sh` (Sicht auf das Feuerwerk von 22 Standorten in der echten Halle, vom Gerät aus und mit geneigter Kamera).

## Neu in R-4.2: Codes, Freunde-Dank und neue Teile alle zwei Wochen

Alles gratis, nichts davon macht stärker, nichts hat mit Robux zu tun.

**Codes verteilen** (Menü → Profil → Besitzer-Menü → Reiter „Codes“)
- Wort eintippen (4 bis 20 Zeichen, A bis Z und Ziffern), Belohnung, Dauer und höchste Zahl antippen, „Code anlegen“. Er gilt sofort auf allen Servern, bis zum genannten Tag um 24 Uhr Weltzeit.
- Belohnungen: 500, 1.000 oder 2.000 Coins, zwei Schussfarben, ein Hut, zwei Auren. Feste Dinge, für alle gleich, keine Kisten. Wer das Teil schon hat, bekommt seinen Preis in Coins.
- Darunter stehen alle Codes mit der Zahl der Einlösungen. „Beenden“ (zweimal tippen) stoppt einen Code sofort überall. Dasselbe Wort neu angelegt zählt als neuer Code: Auch wer es schon eingelöst hat, bekommt noch einmal etwas. Höchstens 20 laufen zugleich.
- Die Wörter stehen nur im Speicher bei Roblox, nie im Quelltext. Bitte auch nie in dieses Verzeichnis schreiben, es ist öffentlich.
- Spieler geben sie auf der Seite „Code“ ein, ab Level 1. Jeder einmal. Nach fünf falschen kommt eine Pause: 1, dann 5, dann 15 Minuten.
- Der Daily-Code bleibt, wie er war (ab seinem Level, jeden Tag ein neuer). Beide benutzen dasselbe Feld. Ein eigener Code darf nicht so heißen wie ein Tageswort.

**Mit Freunden spielen**: Wer ein gewertetes Match mit einem Roblox-Freund auf demselben Server zu Ende spielt, bekommt 60 Pass-Punkte (eine Stufe hat 1.000), höchstens dreimal am Tag. Der Freund muss mindestens 60 Sekunden mitgespielt haben, mehr Freunde bringen nicht mehr. Es steht auf der Seite „Aufgaben“ und auf der Tafel am Match-Ende.

**Vier neue Teile auf Vorrat**: Sie kommen von selbst um 0 Uhr Weltzeit, ohne neues Hochladen, und bleiben dann für immer im normalen Laden für Coins.

| Ab | Teil | Preis |
|---|---|---|
| 9.1.2027 | Schussfarbe „Lichtspirale“ | 5.200 Coins |
| 23.1.2027 | Hut „Satellitenschüssel“ | 1.600 Coins |
| 6.2.2027 | Aura „Himmelslaternen“ | 17.000 Coins |
| 20.2.2027 | Schussfarbe „Lichtperlen“ | 1.900 Coins |

- Die Daten stehen nur in `src/shared/Neuheiten.luau`. Dort steht auch, wie man ein Teil einträgt. Vorher sieht sie kein Spieler. Du kannst sie mit „Alles freischalten“ im Besitzer-Menü schon anprobieren.
- Zwei Wochen lang tragen sie das Schild „NEU“. Es gibt keinen Countdown.

**Übersicht „Laden“** (Besitzer-Menü → Reiter „Laden“): welche Artikel eine Nummer haben, welche an sind, welche Nummer Roblox nicht findet. „Bei Roblox nachsehen“ fragt nach, höchstens alle 30 Sekunden.

- Daten der Spieler: Im Speicher `Blechduell_Codes_v1` merkt sich jeder laufende Code die letzten bis zu 100 UserIds, damit nach einem Absturz niemand etwas verliert. Einträge, die älter als zwei Tage sind, fallen bei der nächsten Einlösung heraus. Beendest du einen Code oder öffnest nach seinem Ende den Reiter „Codes“, werden sie gelöscht. Bei einer Lösch-Anfrage von Roblox also auch dort nachsehen (Schlüssel, die mit `z` anfangen, Feld `o`).
- Nicht geprüft: echte Freunde-Abfrage, echter Speicher und echte Preis-Abfrage bei Roblox. Alles lief nur in der Nachbildung.
- Für Entwickler: `Codes.luau`, `Codelager.luau`, `Freunde.luau`, `Neuheiten.luau`, `AuraTeil6.luau`, `Ladenpruefung.luau`, im Client `Besitzerseiten.luau`; Prüf-Reihe `sh tests/codes.sh`.

## Neu in R-4.1.1: Fehlerdurchsicht vor dem Veröffentlichen (26.12.)

Fünf Prüfer haben das ganze Spiel durchgesehen, zwei Gegenprüfer jeden Fund. Behoben:

- **Handy:** Kam während des Schießens ein Anruf oder ging das Roblox-Menü auf, konnte FEUER danach tot bleiben, bis man neu beitrat. Jetzt hört das Schießen auf, und der Knopf geht weiter.
  Am PC schießt und zielt der Roboter nach einem Fensterwechsel nicht mehr von allein weiter.
- **Zäher Speicher:** Antwortet Roblox beim Laden nicht, kommt nach 8 Sekunden ein Hinweis, und nach 12 Sekunden geht es mit einem Ersatz-Stand los. Der echte Stand wird übernommen, sobald er da ist.
  Wer währenddessen geht und gleich auf denselben Server zurückkommt, speichert ganz normal weiter (vorher galt die neue Sitzung danach als fremd).
- **Ein Fehler hält den Server nicht mehr an:** Auch der Teil des Ablaufs, der jede Sekunde den Stand schickt, ist jetzt geschützt. Am Matchende bekommt jeder seinen Lohn, auch wenn das Senden bei einem misslingt.
- **Bestenliste:** Testspieler aus Studio kommen nicht mehr hinein. Die Wochenliste liegt jetzt in einem Speicher mit festem Namen, damit Roblox Daten auf Wunsch löschen kann (Vorlagen in `ROBLOX-SEITE.md`).
- **Updates:** Ein alter Server löscht keine Auren und Schussfarben mehr, die erst eine neuere Fassung kennt.
  Trägt man einen Skin, den der alte Server nicht kennt, geht die Seite „Skins“ dort jetzt trotzdem auf. Er bleibt im Besitz, muss auf dem neuen Server nur wieder angelegt werden.
- **Schummel-Schutz:** Wer dreimal kurz hintereinander an einer Hausecke einen Leitungs-Aussetzer hat, wird nicht mehr zurückgestellt. Die Sperre von einer Sekunde fürs Schießen bleibt.
- **Kleineres:** Controller am Handy (im Menü ist gleich ein Knopf gewählt), „C ducken“ und „SPRINT“ in der Steuerung, „Bot“ hinter jedem Bot in der Punktetafel.
- `ROBLOX-SEITE.md`: welche Bilder Roblox erlaubt, Antworten für den Alters-Fragebogen, Probezeit, Löschvorlagen, Updates einspielen.

## Neu in R-4.1: Echte Oberflächen auf der Polarstation

- Die erste Karte mit echten Foto-Oberflächen: körniger Schnee, fleckiger Beton, rostige Fässer, Bretter mit Maserung, verwittertes Blech statt blauem Eis. Dazu eine tiefe Sonne mit langen Schatten und warme Lampen in Gasse und Hallen.
- Die Bilder stammen aus einem kostenlosen Paket im Roblox-Shop, ohne Skripte. „Hoch“ lädt 24 Bilder, „Mittel“ 15, „Niedrig“ keines.
- Weniger Teile als vorher: auf „Hoch“ 8.291 → 6.251 sichtbare, auf „Mittel“ 5.343 → 4.170, auf „Niedrig“ 4.155 → 3.284.
- Wege, feste Blöcke, Startpunkte und Trefferflächen sind gleich geblieben.
- Behoben: Seit R-3.8 kam eine rote Zeile, sobald ein Roboter mit Skin verschwand. Im selben Augenblick wurden andere Skins einen Takt später angezogen.
- Nur die Polarstation ist umgestellt. Die anderen Karten folgen nach und nach.

## Neu in R-4.0.1

Eine unabhängige Durchsicht von R-3.7 bis R-4.0 (drei Prüfer, ein Gegenprüfer) fand acht Punkte, sieben davon bestätigt und behoben:

- Bots mit fast leerem Magazin laufen nicht mehr 10 Sekunden und länger vor dir her, ohne zu schießen. Nach höchstens gut 2 Sekunden schießen sie den Rest leer und laden nach.
- Raketenkrieg: Die am Ständer gekaufte Waffe ist noch da, wenn du kurz weg warst, in der Lobby gewartet hast und zurückkommst.
- Bist du der letzte Mensch im Match und tust 2 Minuten nichts, verspricht das Spiel nicht mehr, dass du wieder mitspielen kannst. Das Match endet dann wie bisher.
- Wer schon beim Laden wieder geht, wartet beim nächsten Beitritt nicht mehr bis zu 18 Sekunden auf seinen Spielstand.
- Englisch: Die EMP-Meldungen im Raketenkrieg sind jetzt ganz übersetzt.
- Roboter behalten keine dunklen Augen mehr, wenn sie beim Blinzeln in die Ferne laufen.

## Neu in R-4.0: Lernende Bots

- Die Bots schauen sich ab, wie echte Menschen spielen: laufen, springen, zielen, schießen, nachladen, Deckung suchen, beliebte Wege. Das läuft von selbst, es ist nichts zu tun.
- Gespeichert werden nur Mittelwerte in Roblox, ohne Namen und ohne Konto-Nummer. Die Bots benutzen sie erst, wenn mindestens 20 Beiträge von mindestens vier Menschen darin stecken.
- Bis dahin spielen sie nach sechs geschätzten Grundstilen: Stürmer, Lauerer, Springer, Vorsichtiger, Wanderer, Scharfschütze.
- Jeder zählt je Runde und Können-Gruppe höchstens fünfmal. Eine Runde dauert mindestens bis zum nächsten Tag, meist bis zu einer Woche; danach zählen alle wieder. So lernen die Bots auch von einer festen Gruppe immer weiter.
- Es zählen nur Matches ab einer Minute, keine Untätigen, keine Schummler, keine Konten unter sieben Tagen und keine privaten Server. Gegen Zombies wird nicht gelernt.
- Wie stark ein Bot ist, richtet sich weiter nach den Spielern. Schaden und Feuerrate der Waffen sind gleich geblieben. Gegen Bots ohne Stil holt jeder Grundstil 40 bis 56 von 100 Abschüssen.
- Wer gern rennt, rennt jetzt auch im Gefecht: der Stürmer 24 % der Zeit, der Scharfschütze 13 % (vorher 11 % und 9 %).
- Im Besitzer-Menü steht, aus wie vielen Matches gelernt wurde. Dort lässt sich das Lernen ausschalten und Gelerntes löschen.
- Alle Zahlen stammen aus der Nachbildung am Rechner. Nicht geprüft: echtes Roblox mit echten Menschen (Messung, Speicher, Aussehen, Rechenzeit) und wie lange es dauert, bis man das Gelernte merkt.
- Für Entwickler: `src/server/Lernen.luau` (messen, mitteln, speichern) und `src/server/Spielweise.luau` (so spielt ein Bot danach); neue Prüf-Reihe `lernen`.

## Neu in R-3.9

- **Alle fünf Truhen haben eine eigene Form, eine eigene Kammer und einen eigenen Öffnungsfilm:** Blechkiste (gewöhnlich) aus Brettern im Schuppen, Große Kiste (selten) aus Stahl im Tresorraum, Mega-Kiste (episch) wie bisher, Titan-Kiste (legendär) ganz in Gold mit Strahlenkranz, Drachentruhe (mythisch) als schlafender Drache, der aufwacht und das Maul aufreißt.
- **Neue Kiste „Drachentruhe“** für 90.000 Coins oder 400 Juwelen (kein echtes Geld): eine sichere mythische Aura, die noch fehlt, dazu der ganze Inhalt der Titan-Kiste. Wer alle sechs hat, bekommt 150 Juwelen statt der Aura.
  Der Shop sagt vorher, was für einen selbst gilt. Der Preis ist die Summe aus Titan-Kiste (50.000) und einer mythischen Aura im Schnitt (rund 40.000); im Schnitt kommt weniger zurück, als sie kostet (geprüft).
- **Kistennamen in der Farbe ihrer Seltenheit:** Blechkiste grau, Große Kiste blau, Mega-Kiste violett, Titan-Kiste gelb, Drachentruhe rot, im Film mit dunklem Umriss.
- Schnelles Abwechseln beim Kaufen oder Öffnen umgeht den Schutz vor Doppeltippen nicht mehr.
- Für Entwickler: Alle Werte stehen je Stufe in `src/shared/Truhen.luau`, die Formen in `src/shared/Truhenform1` bis `5`, die Filmteile in `src/client/Truhenszene1` bis `5`, Gemeinsames in `Truhenkasten`, `Truhenbau`, `Truhenhilfe` und `Truhenfilm`. Neue Prüf-Reihe `truhen`.

## Neu in R-3.8

- **Alle 54 Skins neu gebaut:** Jeder hat eine eigene Figur statt nur einer anderen Farbe, zum Beispiel Panda mit rundem Kopf, Kaktus im Topf, Turm aus dem Schachspiel, Geburtstagstorte mit Kerzen. Namen, Preise, Seltenheit und Trefferzonen sind gleich geblieben.
  Vorher warfen 1.102 von 1.485 Paaren fast denselben Schatten, jetzt keines mehr.
- Im Team tragen mindestens 32 % der sichtbaren Fläche die Teamfarbe, die Augen bleiben auch unter jedem Hut zu sehen. Hohe Skins sind im Menü nicht mehr abgeschnitten.
- Für Entwickler: Die Skins stehen in `SkinTeil1.luau` (Tiere, Essen, Natur), `SkinTeil2.luau` (Metall, Edelstein, Prestige), `SkinTeil3.luau` (Feuer, Strom, Weltall, Drachenfürst) und `SkinTeil4.luau` (die weiteren mythischen Skins aus dem Pass+); `SkinBild.luau` setzt sie zusammen. `SkinWerk.luau` ist das Werkzeug: Es kann auch Teile des Grundroboters ausblenden, umformen und versetzen (`w.weg`, `w.setze`) und stellt sie beim Ausziehen zurück. `SkinForm.luau` enthält fertige Köpfe, Schultern, Platten, Stulpen, Ketten, Schwingen und Zahnräder. Neue Skins (`T.NEU`) dürfen 10/24/50 Teile je Grafikstufe tragen und werden in `tests/roboter.test.luau`, Abschnitt 8b, am Umriss verglichen.

## Neu in R-3.7

- **Laufen und Springen neu animiert** (`src/client/Regung.luau`): Die Figur setzt auf, sinkt ein und stößt sich ab, die Hüfte dreht gegen die Schultern, beide Arme schwingen mit. Gehen, Laufen und Sprint sehen verschieden aus,
  beim Bremsen stemmt sich ein Fuß voraus. Der stehende Fuß rutscht kaum noch (vorher bis 0,3 Studs je Schritt, jetzt unter 0,1).
- **Sprung mit Absprung, Flug und Landung:** Bei der Landung federt die Figur ein, in der eigenen Sicht federn Waffe und Kamera leicht mit.
- **Epische Truhe (Mega-Kiste) neu:** eigene Truhe aus Pflaumenholz, violettem Stahl und Kristallen, hinten Scharniere, innen Samt und Gold. Der Film spielt in einer Truhenkammer mit eigener Kamera: drei Rucke, das Schloss springt ab,
  der Deckel federt, Licht und Münzen, der beste Fund steigt auf und fliegt ins Inventar, die Truhe zerfällt (rund 6,9 Sekunden). Ein Tipp: dreimal so schnell, zwei Tipps: gleich zu den Karten. Was drin ist, entscheidet wie bisher der Server vorher.
- Alle Werte der Truhe (Dauer, Farben, Mengen, Töne) stehen in `src/shared/Truhen.luau`.
- Doppeltes Tippen öffnet oder kauft keine zweite Kiste mehr (Sperre 0,35 Sekunden auf dem Server).
- **Raketenkrieg: Menü am Bildrand** (`src/client/Basismenue.luau`): schmale Leiste mit Schrott, Einnahmen und bereiter Rakete. Taste B oder BASIS klappt Raketen (9), Verteidigung (5) und Verbesserungen (7) auf, mit Bild, Preis und Wirkung.
- **Eigene Raketen lenken** (`src/client/Lenkbild.luau`): Die Kamera fliegt hinter der Rakete mit, du ziehst das Ziel auf den gegnerischen Kern. Genau getroffen gibt vollen Schaden, daneben weniger, ungelenkt oder losgelassen 60 %.
  Bahn, Treffer und Schaden rechnet der Server. Drei Verbesserungen fürs Team: Bessere Lenkung (200 Schrott), Dicke Hülle (300), Größerer Sprengkopf (400).
- Raketenkrieg-Matches dauern dadurch länger (nachgestellt mit 8 Menschen: 215 → 269 Sekunden).
- **Auren im Laden vollständig:** Der Mond des Blutmonds liegt auch dort am Boden, der Vulkan hat Fontäne und Flammen, keine Teilchenquelle bleibt mehr leer (vorher 55 von 261). Dafür ist der Boden bei Dämonenschwingen und Drachenfeuer im Laden dünner gemalt.
- **Nach einer unabhängigen Durchsicht behoben:** Am Rand des Zielfelds klebt der Zielpunkt der Rakete nicht mehr. Mit dem Controller zeigt die Leiste ein Steuerkreuz als Taste. Wer beim Einschlagbild schon Zielen, Sprint oder Ducken hält, tut es sofort danach. Das große Menü bekommt dabei gleich Platz.
- Neue Prüf-Reihen: `truhe` (63 Prüfungen), `lenken` (53), `mondvulkan` (21). Töne und Aussehen in echtem Roblox sind noch nicht geprüft.

## Neu in R-3.6.1 (25.12.)

- **Alle Auren sind neu animiert:** Jeder Kreis am Boden hat einen Ablauf in Runden von 5 bis 11 Sekunden: Ruhe, Ankündigung, Höhepunkt, Ausklang. Am Höhepunkt leuchtet der Boden deutlich heller, Funken brechen los,
  und der Körper macht mit. Beispiele: Beim Schattenrauch öffnet sich ein Auge und sieht sich um, die Schallplatte des Notenwirbels hat einen Tonarm, bei den Frostkristallen bricht das Eis.
- **Mythischer Skin „Drachenfürst“** auf der letzten Stufe (50) im Pass+: schwarzer Panzer, glühende Schwingen, Dornen und Schwanz, dazu alle 7 Sekunden ein Ausbruch. Die Pass-Seite zeigt ihn groß mit dem Weg dorthin, beim Abholen läuft ein eigener Film. Seit Februar 2027 wechselt er jeden Monat: Gletscherfürst, Tiefseetitan, Skorpionfürst, dann wieder von vorn. Dazu liegt in der freien Reihe auf Stufe 25 jeden Monat ein anderes Teil. Der Plan steht in `Passmonat.luau` (neuer Monat = eine Zeile anhängen), Prüf-Reihe `sh tests/passmonat.sh`.
  Wer Stufe 50 schon geholt hatte, bekommt ihn nachträglich genau einmal.
- Für Entwickler: Die Bauanleitungen der Auren waren zu groß für eine Datei. Muster stehen jetzt in `AuraWerk.luau`, die Auren in `AuraTeil1.luau` bis `AuraTeil4.luau`; `AuraBau.luau` setzt sie zusammen.
- **Raketenkrieg immer dabei:** Das rechte Portal in der Lobby führt jetzt in jeder Runde dorthin, die anderen zwei zu zwei der sechs übrigen Spielarten. Vorher fehlte er in 4 von 7 Runden.
- **Portale reihum:** Von den übrigen sechs Spielarten ist immer die dabei, die am längsten nicht zur Wahl stand. Spätestens im 5. Match kommt jede wieder vor, auch wenn eine Aufgabe ein Portal belegt.
- **Fähigkeiten-Wahl besser lesbar:** Die Schrift auf den Karten ist fett, etwas größer und hat einen kräftigen dunklen Umriss. Das Glas ist so klar wie vorher.
- **Bots an der Deckung:** Sie bremsen ab, bevor sie dahinter stehen. Vorher lief ein Bot beim Nachladen manchmal über die Stelle hinaus und pendelte sichtbar hin und her.

**Aus dem Prüfbericht**

- **Lohn:** Coins je Match wachsen mit dem Level (1 % je Level), XP richten sich nach der Spielart, mit echten Mitspielern bringen auch Platz 2 und 3 etwas. Lange Matches geben eher eine Kiste.
  Gerechnet nach 50 Stunden: allein 23 % mehr Coins als vorher, mit Mitspielern 37 %.
- **Waffen:** Preise von Pumpgun, M4, Deagle und Sniper angepasst; Glock, M4, Deagle und LMG laden anders nach. Das Zielfernrohr vergrößert wirklich, der Schalldämpfer streut weniger. Schaden und Feuerrate sind gleich geblieben.
- **Kisten** enthalten auch Auren und Schussfarben, für den Raketenkrieg gibt es eigene Aufgaben.
- **Lohn mit Mitspielern** zählt über das ganze Match: Ein zweiter Mensch muss die Hälfte deiner Spielzeit dabei gewesen sein (`MIT_ANTEIL` in `Main.server.luau`). Geht er kurz vor Schluss, bleibt der volle Lohn.
- **Große Kiste:** Matches unter 60 Sekunden zählen dafür nicht mit.
- **Bots:** Sie suchen Deckung, hocken und ziehen sich zurück; Neulinge treffen auf weniger und schwächere Gegner; am Start steht seltener jemand in Sicht.
- **Kisten-Texte** versprechen kein legendäres Teil mehr, wenn du schon alle hast.
- Drei neue Prüf-Reihen: `wechsel`, `gefecht`, `tafeln`.

## Neu in R-3.6 (25.12.)

- **Film drehen** (Besitzer-Menü): Bots kämpfen allein in Teams, Klassik oder Jeder gegen jeden. Die Kamera folgt ihnen, alle Anzeigen sind weg.
  Klick wechselt den Roboter, M öffnet das Menü. Nach dem Match ist es von selbst aus. Geprüft in der Nachbildung (`tests/film.sh`), noch nicht im echten Roblox.
- **Roblox-Seite:** neuer Name SCRAP DUEL, Beschreibungen, Werbebilder, Pass-Bild und Regeln zur Freigabe in `ROBLOX-SEITE.md`.

## Neu in R-3.5 (24.12.)

**Was du siehst**

- **Anzeige im Kampf neu** (`src/client/HudBild.luau`): Kopf des eigenen Roboters mit sichtbaren Schäden, Waffe von der Seite mit Rückstoß, einzelne Patronen,
  hervorgehobene Führung, Schlussuhr. In der Abschuss-Liste steht die Waffe zwischen den Namen, bei Kopfschuss ein Schädel.
- **Portale neu:** ein Schlund mit Tiefe, laufende Zähne und zuschlagende Klauen am Rahmen, eigene Teilchen für jede der 7 Spielarten.
  Höchstens 390, 177 oder 56 Teilchen gleichzeitig (Hoch, Mittel, Niedrig).
- **Alle 44 Fähigkeiten-Bilder** sind jetzt neu gezeichnet.
- **Aura „Blutmond“:** Der Mond liegt jetzt groß am Boden und verfinstert sich. **Aura „Vulkan“** neu bewegt.
- Aufsätze sind an der Waffe zu sehen, Waffen tragen die Farbe ihrer Seltenheit, zu weite Ziele zeigt das Fadenkreuz an.

**Spielregeln (Vorschläge aus dem Prüfbericht)**

- Klassik: Wer gefallen ist, wählt seine Fähigkeit schon, während die anderen noch kämpfen. „Scharfschütze“ ist abgeschaltet, sie machte schwächer.
- Team-Deathmatch geht bis 50 Abschüsse, Raketenkrieg dauert 6 statt 12 Minuten. Ein bis zum Ende gespieltes Match zählt ab 20 Sekunden.
- Kugeln schaden dem Raketenkern nur noch zu 40 %, damit Raketen das Match entscheiden.

**Flüssiger**

- „Auto“ entlastet jetzt in drei kleinen Schritten, bevor es auf „Mittel“ schaltet. Leuchttafeln, Zuschauer und ferne Zierde bauen sich in Häppchen auf.
- Die Wegsuche der Bots ist verteilt: Der längste Servertakt im Raketenkrieg sank in der Nachbildung von 22 auf 5,4 Millisekunden.
- Ob es im echten Spiel spürbar flüssiger läuft, ist noch nicht gemessen.

**Behoben (unabhängige Durchsicht)**

- Gun Game: Nach einem Abschuss mit der letzten Kugel lud die neue, volle Waffe sofort nach. Jetzt schießt sie weiter.
- Bots zögerten, wenn zwei Gegner etwa gleich weit weg standen: In der Nachbildung 7 statt 71 Schüsse, jetzt 67.
- Klassik: Wer untätig in der Lobby stand, bekommt verpasste Fähigkeiten nach. Am Handy liegen während der Wahl keine Kampf-Knöpfe mehr hinter den Karten, am Controller bleibt eine Karte gewählt.
- Lobby: Geht der Einzige, der gewählt hatte, wartet sie wieder auf eine Stimme, statt ein gewürfeltes Match zu starten.
- Ein Fehler in der Wegsuche kann die Bots nicht mehr alle anhalten.

Geprüft in der Nachbildung; in echtem Studio ist diese Fassung noch nicht angesehen.

## Neu in R-3.4 (24.12., Zwischenfassung)

- **Fähigkeiten-Wahl als klares Glas** wie auf dem iPhone statt grauem Kasten. Das Spiel dahinter wird weich; kämpfen die anderen noch, bleibt es scharf.
  Am Handy verschwinden Feuer, Zielen und Co., solange man wählt.
- **22 Fähigkeiten-Bilder neu gezeichnet**, größer und mit mehr Einzelheiten (die zweite Hälfte folgt). Im Kampf stehen die eigenen Fähigkeiten als Bilder in der Anzeige.
- **Juwel** mit echtem Schliff (27 Farbtöne, Lichtkanten, Schein), **Coins** knallig gelb mit Blechschädel. Kleine Bilder bekommen weniger Teile.
- **Übrige Symbole** (Handy-Tasten, Schloss, Panzerkiste, Zeichen an Häusern und in der Lobby) neu gezeichnet.
- **Besitzer-Menü** (Menü → Profil → „Besitzer-Menü öffnen“): Coins, Juwelen, Level, Kisten, alles freischalten, als Neuling testen. Es gibt keinen Code:
  Der Server lässt nur das Konto hinein, dem das Spiel gehört (in Studio jeden, zum Testen). Beim ersten Benutzen wird der echte Stand gesichert und lässt sich zurückholen;
  bis dahin steht das Konto in keiner Bestenliste. Gehört das Spiel einer Gruppe, bleibt das Menü zu.

Geprüft in der Nachbildung; in echtem Studio ist diese Zwischenfassung noch nicht angesehen.

## Neu in R-3.3 (24.12.)

Die größte Fassung bisher: Karten, Raketenkrieg, Siegerehrung, Auren, Menüs und Sprachen sind neu. Schaden und Feuerrate der Waffen sind gleich geblieben.

**Raketenkrieg**

- **Neue Basen** (`src/client/Basenbild.luau`). Der Kern dreht sich in Ringen, der Geschützturm hat zwei, drei oder vier Rohre, die Abwehr lädt sichtbar nach, der Schildwerfer trägt eine Kuppel. Jede Stufe sieht anders aus.
- **Startschacht aus Glas.** Du siehst die nächste Rakete darin stehen. Die Luke fährt auf, es dampft und zündet, die Rakete hebt genau dort ab, wo sie stand, danach hebt der Aufzug die nächste hoch.
  Vom Kauf bis zum Abheben vergehen 0,8 Sekunden; die Flugzeit ist gleich geblieben.
- **Schrottpresse.** Lose Teile kommen aus dem Schacht hoch, der Stempel fällt darauf und drückt immer langsamer, zwei Bänder halten den Ballen zusammen. Nichts steckt mehr ineinander.
- **Waffenständer, Funkturm und Schrotthaufen** sind neu gebaut (`src/client/Feldbild.luau`). Der Kreis um den Funkturm füllt sich, während du ihn eroberst.
- **Schaden sieht man.** Ab zwei Dritteln Leben raucht ein Bauwerk, ab einem Drittel brennt es. Wird es zerstört, fliegt es in Stücke.
- **Fällt ein Kern,** zeigt die Kamera allen 2,8 Sekunden lang die Explosion und die brennende Ruine. Erst dann ist das Match zu Ende.
- **Neun Raketen neu gebaut, dazu „Heuler“** (150 Schrott): acht kleine Raketen, die vor dem Einschlag pfeifen wie früher Fliegerbomben. 45 Schaden je Stück am Kern, 22 an Robotern. Zwei von acht fallen immer nah am Kern.
- **25 neue Töne:** Luke, Dampf, Zündung, Grollen beim Steigen, Pfeifen, Einschlag je Größe, Donner aus der Ferne, Sirene, Flak, Presse, Turm.
- Behoben: Jeder Einschlag wurde doppelt gezeichnet und klang doppelt. Der Alarm kam auch bei der Tarnkappe und bei jeder Rakete einer Salve einzeln. Treffer auf sichtbare Raketen kurz vor dem Einschlag zählten nicht.

**Karten**

- **Alles, was du siehst, hält auf.** Rund 4.500 unsichtbare Hüllen sitzen genau auf den Formen (`src/server/Huelle.luau`): Bäume, Statuen, Fahrzeuge, Kräne. Hindurch geht man nur, wo es Absicht ist: Gras, Blätter, Feuer, kleine bewegte Dinge und alles, was weniger als 0,6 Studs vorsteht.
- **Eingerichtete Zimmer hinter den Fenstern** (`src/server/Raum.luau`): 140 Räume mit 38 Einrichtungen, zum Beispiel Wohnzimmer, Werkstatt, Teestube, Serverraum.
- **Gesprühte Motive statt einfacher Symbole** (`src/client/Graffiti*.luau`, `Wappen.luau`, `Mittelbild.luau`): 17 Motive, zum Beispiel Drache, Haimaul, Sensenmann, Oni, Kobra und Krake. In der Mitte jeder Karte liegt eine Bestie,
  Team Rot kämpft unter dem Drachen, Team Blau unter dem Haimaul. Pfeile, Herzen, Blitze, „24H“ und alle Emojis sind von Wänden, Böden und aus den Menüs verschwunden.
- **Landschaft bis zum Horizont** (`Ferne.luau`, `Gelaende.luau`): Berge, Wasserfall, Vulkan, Straßen, Türme mit Licht in den Fenstern, Vögel.
- **Neues Aussehen je Karte** (`Kartenbild.luau`): Stoffe, Farben, Licht, Lampen und Anbauten einer Karte stehen in einem Eintrag, je Kartengruppe in einer eigenen Datei: `BildPolar`, `BildNeon`, `BildRost`, `BildStadt` (Felder erklärt in `Bildart.luau`). Ohne Eintrag bleibt eine Karte, wie sie ist. Umgestellt sind sieben Karten: Polarstation (R-4.1), Neon-Distrikt, Neonkreuzung, Containerhafen, Schrottplatz, Großstadt, Werkhalle. Wandstile: `Wandpolar`, `Wandneon`, `Wandrost`, `Wandstadt` aus den Bausteinen in `Wandbau.luau`; eigene Anbauten: `Anbauneon`, `Anbaurost`, `Anbaustadt`. `Kartenlicht.luau` legt das Licht auf dem Gerät darüber und stellt es danach zurück, `Anbau.luau` legt Schnee und Spuren.
- **Stoffe mit echten Bildern**: Liste in `tools/stoffe.json`. `tools/stoffe.py` trägt die Stoffe, die eine Karte in einer der `Bild*.luau` nennt, unter MaterialService in `default.project.json` ein und schreibt `StoffDaten.luau` (`alle` = auch ungenutzte, `pruefen` = Abgleich). Eine Karte nennt den Stoff im Anstrich mit `variante`. Der Server heftet nur den Namen an das Teil. `Kartenstoff.luau` zeigt den Stoff auf dem Gerät, sobald sein Farbbild geladen ist; sonst bleibt das eingebaute Material. „Niedrig“ lädt keine Bilder, „Mittel“ lässt die Stoffe in `nurHoch` weg.
  In der Spieldatei stehen jetzt 20 Stoffe mit 59 verschiedenen Bildern (R-4.1: 8 mit 24). Eine Karte lädt nur ihre eigenen: 7 bis 9 Stoffe auf „Hoch“, 5 oder 6 auf „Mittel“. Schon geladene Bilder werden beim Kartenwechsel nicht noch einmal geholt.
- **Mauern aus der Nähe** (`Mauerwerk.luau`): Ziegel, Fugen, Platten, Einschusslöcher und Ruß. Dazu weiche Schatten am Boden, Pfützen, Efeu, Seile und bewegte Leuchttafeln (`Zierwerk.luau`, `Bodenlicht.luau`, `Leuchttafel.luau`).
- **Kein Stocken beim Kartenstart:** Alles Neue baut der Rechner in kleinen Häppchen. Die Grafikstufe „Auto“ fängt sich wieder, pendelt nicht mehr und kommt mit Bildschirmen zurecht, die nur 30 Bilder zeigen.

**Lobby**

- **Neue Portale** (`src/client/Portalbild.luau`): ein Energie-Strudel mit Tiefe statt vierzig kreisender Klötze. Lichtarme und Ringe werden hineingezogen, am Rand umschlingen sich Plasma-Fäden, am Boden laufen Wellen.
  Gehst du vorbei, wandert die Tiefe mit. Kommst du näher, dreht er schneller. Stimmst du ab, schlägt eine Druckwelle heraus. Jeder Rechner bewegt ihn selbst in jedem Bild, darum läuft er weich; auf „Niedrig“ steht er still.

**Siegerehrung**

- Eine Bühne mit drei Podesten, Feuerwerk und Nebel, die drei Besten kommen nacheinander an. Danach zeigt eine Rangliste Platz 1 bis 3 als große Karten mit Roboter, Medaille und Leistung.

**Auren, Schussfarben, Anzeige**

- **36 Auren und 21 Schussfarben** zum Kaufen mit Coins (`src/shared/Zier.luau`, `AuraBau.luau`, `AuraBild.luau`). Die sechs roten sind „mythisch“, eine Stufe über legendär. Alles ist reine Zierde.
- **Anzeige aus Glas:** Knöpfe, Tafeln und Fenster sind durchsichtig wie am iPhone, das frühere Gelb ist Rot. Jeder Skin zeigt seine Seltenheit durch Farbe und Schild.
- **Runde Arme** mit Handschuhen und Panzerschale in der Ich-Sicht, spitzes Mündungsfeuer.
- **„Zerstört von …“** steht auf einer Glastafel, ein Balken darunter läuft ab, bis du wieder da bist. Vorher war es blanke rote Schrift ohne Hintergrund.
- Handys mit Aussparung: Das Fadenkreuz stand rund 10 Bildpunkte neben der Schusslinie, jetzt genau darauf.
- **Alle Symbole neu oder weg.** 45 kleine 3D-Bilder (Fähigkeiten, Aufsätze, Coins, Gesten) sind neu gebaut, ohne Kreuze, Herzen, Blitze und Pfeile. Die Handy-Knöpfe zeigen kleine Zeichnungen: Geschoss mit Feuerschweif,
  Visier mit Dornen, Magazin, Stiefel mit Düse. Das Herz am Lebensbalken ist jetzt ein Roboter-Gesicht, das mit jedem Schaden mehr kaputtgeht. In den Menüs stehen Münze, Edelstein, Steckbrief und Kiste gezeichnet statt als Schriftzeichen (`src/client/Glas.luau`, `Werk.luau`).
- **Namensschild:** „Lv 12“ und der Rang, bei Abschüssen in Folge ein Blechschädel mit der Zahl.
- **Panzerglas im Raketenlager und am Schildgenerator.** Dort hielt vorher eine unsichtbare Wand auf, bis zu 7 Studs vor dem, was man sah.

**22 Sprachen** statt zwei, siehe „Sprachen“ weiter unten.

**Behoben (Fairness und Schummel-Schutz)**

- Wer zum Gegner springt, schießt und zurückspringt, trifft nichts mehr. Wer in einem Kern, Bauwerk oder Turm steht, wird hinausgestellt und richtet von dort keinen Schaden an.
- Treffer auf Kern und Bauwerke zählen nur, wenn der Schuss sie wirklich erreicht. Ehrliche Treffer zählen wie vorher (gemessen: 3.000 von 3.000 im Stand).
- Der Raketenwerfer verletzt die Gruppe auch, wenn sein Ziel gerade gefallen ist. Im Gun Game gehört ein ganzer Schuss zu der Waffe, mit der er abgefeuert wurde.
- Kopftreffer im unteren Drittel des Kopfes zählen als Kopftreffer. Schüsse über die Außenmauer platzen nicht mehr in der Luft.
- Zombies schlagen nicht mehr durch dünne Wände. Wer auf ein hohes Dach klettert, ist vor ihnen nicht mehr sicher: Nach 4 Sekunden springen sie hinauf.
- Entsteht im Raketenkrieg ein Bauwerk, wo gerade jemand steht, kommt er daneben ins Freie statt festzustecken.
- Lädt ein Spielstand verspätet, zieht sich die Figur danach richtig um (Skin, Hut, Aura, Schussfarbe).
- Wer mit einem Satz durch eine Wand springt und schießt, trifft nichts mehr (vorher zählten 104 von 375 solcher Schüsse, jetzt 0). Wer wirklich kurz ruckelt (bis 0,5 Sekunden), verliert keinen Treffer.
- Wer unter dem Boden hindurch zum Gegner läuft und schießt, trifft nichts mehr (vorher zählten 24 von 24 solcher Schüsse, jetzt 0).
- Bots bleiben im Kampf nicht mehr stehen, wenn sie den Gegner nur durch einen schmalen Spalt sehen (vorher bis zu 13 Sekunden, in 35 gleichen Matches 25-mal länger als 4 Sekunden, jetzt nie). Ihre Stärke bleibt gleich.
- Schummel-Schutz: Auch wer knapp in den Boden sinkt, kommt nicht mehr unbemerkt durch eine Mauer.
- Klassik: Schließt man das Menü während der Wahl, sind die Fähigkeiten-Karten sofort wieder da. Gun Game: Der Sieger steht mit der Waffe auf dem Treppchen, mit der er gewonnen hat.
- Wechselt die Waffe mitten im Dauerfeuer (Gun Game, Waffenständer, Zombie-Laden), zählt kein Schuss mehr für die falsche Waffe.

**Behoben (Ablauf, Raketenkrieg, Bedienung)**

- Ein schneller zweiter Tipp im Kisten-Film kauft keine zweite Kiste mehr. Im Zombie-Laden bezahlt man die Waffe, die man schon trägt, nicht noch einmal.
- Eine Stimme aus dem Menü bleibt gültig, auch wenn man noch im Portal steht. Kommen zwei zugleich ans Ziel, gewinnt, wer zuerst da war.
- Wer in den Raketenkrieg dazukommt, sieht fliegende Raketen und Feuer. Die Tarnkappe taucht erst spät auf dem Radar auf. Wer das Match gewonnen hat und während der Explosion geht, behält seinen Sieg.
- Meldungen verdecken im Menü keine Reiter mehr, wartende Kisten und das Geschenk stehen auf der Kisten-Seite ganz oben, Fähigkeiten-Karten nehmen in den ersten 0,6 Sekunden keinen Klick an (sonst wählte man aus Versehen).
- Kaufknöpfe leuchten nur rot, wenn das Geld reicht. Zwei Aufsätze versprachen Dinge, die es nicht gibt (Minikarte, Laserpunkt), und die Titan-Kiste bei voller Sammlung ein legendäres Teil: Die Texte stimmen jetzt.
- Fällt im Raketenkrieg ein Kern, bleiben die Bots stehen. Vorher rannten 30 von 40 noch 2,8 Sekunden geradeaus weiter.
- „3 – 2 – 1“ und die Menü-Knöpfe klickten doppelt. Die Siegerkrone steckte bei 13 Skins in deren eigener Krone, Ohren oder Flammen. Rote Auren spielten ihren Auftritt bei jedem Umdrehen neu.
- Auf „Niedrig“ hatte der Raketenwerfer beim Zielen kein Visier, und drei Skins hatten zwei ungleiche Flügel.
- Die Rückfrage vor dem Prestige blieb scharf: Wer einmal tippte und später wiederkam, startete mit einem einzigen Tipp. Jetzt wird wieder zuerst gefragt.
- Im Neon-Distrikt standen Häuser im Hochhaus, an Dachtafeln hingen Leuchtstriche hinter der Tafel, einige Flächen flackerten.

## Neu in R-3.2 (23.12.)

- **Niemand trifft mehr durch Wände.** Vier Löcher sind zu: Raketen von Bots, die genau an der Wand einschlagen (in echtem Studio ging die Explosion bei 209 von 400 Einschlägen durch die Wand hindurch, jetzt bei 0),
  Explosionen dicht unter einer Decke, Schüsse aus einer Wand heraus und Raketen, die mitten in der Luft hochgehen sollten. Grund: Ein Strahl, der in einem Teil oder genau auf seiner Fläche beginnt, trifft dieses Teil in Roblox nicht.
- **Kein Fehlalarm mehr am Rand.** Wer ganz am Ende einer schmalen Sperre oder am Rand eines Fasses stand, galt nach rund 6 Sekunden als „fliegend“, wurde zurückgestellt und konnte 1 Sekunde nicht schießen.
  In echtem Studio hielt der Schutz 147 von 809 solchen Stellen für „in der Luft“, jetzt 0. Ein Roboter bleibt dort wirklich stehen, auch wenn seine Mitte bis zu 0,9 Studs über das Ende hinausragt.
- **Zwei Spieler in echtem Studio geprüft.** Treffer auf den anderen Menschen: 555 von 557 angenommen, mit der Verzögerung einer 4G-Leitung 807 von 808. Gesten, Skins, Hüte und das Siegertreppchen sieht der andere richtig.
- **Sehr langsame Leitung** (3G, rund 380 ms, ein Spieler gegen Bots): In gut 2 Minuten kein Fehlalarm bei Tempo, Mauern und Fliegen. 132 von 143 Treffern zählten; die meisten übrigen fielen weg, weil sich der Schütze blitzschnell umgedreht hatte.
- **Bots nach einem Waffenwechsel** (Gun Game) bewegt der Server nach höchstens 0,14 Sekunden wieder selbst (in Studio gemessen), vorher erst nach bis zu einer Sekunde.
- Die eigene Figur kann nicht mehr umfallen. Das war bisher nur bei Bots abgeschaltet.

## Neu in R-3.1 (23.12.)

- **Gesten in der Lobby.** Tasten 1 bis 8, oder die Leiste mit Taste G (Handy: Knopf „Gesten“, Controller: Steuerkreuz unten). Winken, Tanzen und Jubeln hat jeder.
  Verbeugen (Level 2), Roboter-Tanz (13), Wirbelwind (17), Luftgitarre (23) und Salto (28) sind Belohnungen auf Leveln, die bisher nur Coins brachten. Nach einem Prestige bleiben sie offen.
  Der Server prüft Level und Ort, die anderen in der Lobby sehen die Geste. Liste: `src/shared/Gesten.luau`, Bewegung: `src/client/Regung.luau`.
- **Eigene Geste auf dem Siegertreppchen.** Die zuletzt in der Lobby benutzte Geste machst du auch, wenn du unter den besten drei bist. Bots zeigen dort auch Gesten, die man erst freispielen muss.
- Besucher und Laufsteg-Roboter in der Lobby führen die Gesten vor.
- **Siegertreppchen:** Die drei tragen ihren Skin sicher, bevor das Bild aufgeht. Vorher hing es am Zufall, ob der dritte rechtzeitig fertig war.
- **Treffer auf laufende Bots zählen.** In echtem Studio verwarf der Server beim Zielen auf den Kopf 30 von 70 ehrlichen Treffern (seit R-2.5), jetzt 0 von 63.
  Grund: Nicht der Server bewegte die Bots, sondern der Rechner des nächsten Spielers, und der sah sie rund 3 Studs weiter vorn. Jetzt sieht der Server jede Sekunde nach, dass er selbst sie bewegt.
- **Kopf über der Deckung:** Schaut ein Kopf über eine dünne Mauer, zählt der Treffer auch, wenn die Schussbahn für den Server die Kante streift.
- **Treffer an Deckungen:** Sprintet jemand eng um eine Ecke, zählt dein Treffer jetzt auch, wenn der Server ihn schon hinter der Mauer sieht. Das kam selten vor, fühlte sich aber unfair an.
- **Schummel-Schutz:** Niemand kann sich mehr in einer Wand einrichten, senkrecht auf einen Turm springen oder durch dünne Wände treffen. Wer aus einer Wand zurückgestellt wird, bekommt dafür nicht noch einen zweiten Verstoß.
- **Wände:** Kein Bildplatz bleibt mehr leer. Vorher fehlte auf 8 Karten nach dem siebten Schild etwas (Großstadt: 97 statt 76 große Wände mit Bild).
- **Jubel am Matchende** ist jetzt auch während der Siegerehrung zu hören.
- **Belohnungen:** Zwei Ränge in einem Match zahlen beide. Der Pass-Booster lässt sich nicht mehr kaufen, wenn weniger als drei Stufen fehlen. Auf Englisch heißt es im Pass jetzt richtig „Rewards waiting“.

## Neu in R-3.0 (23.12.)

Die Arena klingt jetzt wie ein Ort (neue Datei `src/client/Klang.luau`):

- **Nachhall je Karte.** In der Kristallhöhle hallt ein Schuss lange nach, auf dem Dachgarten fast gar nicht. Unter einem Dach klingt es kurz und dicht.
- **Publikum.** Die Zuschauer auf den Tribünen murmeln, jubeln bei Abschüssen (bei deinen lauter als bei fremden) und feiern am Ende einen Sieg. Der Jubel kommt aus der Richtung der nächsten Tribüne. Bei Zombies ist es still.
- **Wenig Leben hört man.** Unter 30 % Leben pocht das Herz, und die Arena klingt dumpf.
- **Schritte je Boden.** Auf Blech klingen sie heller, auf Sand und Schnee weicher.
- **Zeile unter der Punkte-Anzeige** hat einen dunklen Grund. Vor hellem Himmel und Schildern war sie schlecht zu lesen.

Der Hall ist auf Grafik „Niedrig“ aus. Alles hängt am Regler „Effekte“. Die Lautstärken sind gemessen, nicht mit Ohren abgestimmt.

## Neu in R-2.9 (23.12.)

Funde einer unabhängigen Durchsicht von Kampf, Karten und Bedienung:

- **Treffer zählen, wie man sie sieht.** Kopftreffer auf Springende kamen beim Server oft als Körpertreffer an, und Schüsse knapp über eine Deckung blieben an der Kante hängen. Beides ist behoben. Im Waffenrennen löst der Waffenwechsel keine Explosion mehr aus.
- **Schummel-Schutz:** Wer durch Mauern läuft oder dauerhaft zu schnell ist, wird zurückgesetzt. Sprinten und Rutschen lösen nichts aus.
- **Faire Teams:** Mit mehreren echten Spielern sind die Teams gleich groß. Wer in Klassik später kommt, bekommt so viele Fähigkeiten, wie die anderen im Schnitt haben. Ein Untätiger hält die Wahl nicht mehr auf.
- **Zielfernrohr:** Die Maus wird beim Zielen mit Sniper und Jagdgewehr langsamer.
- **Controller:** Die Texte nennen seine Tasten, B schließt das Menü, der linke Stick gedrückt schaltet Sprinten ein. Im Chat öffnet „m“ nicht mehr das Menü.
- **Handy:** Kampfknöpfe nur noch im Match, Fähigkeiten-Karten passen auf kleine Bilder.
- **Karten:** Schmuck an den Wänden schwebt nicht mehr und führt nicht mehr in die Irre (Leitern ohne Funktion sind weg, Stollen sind vernagelt).
  Hinter den Bildern steckt keine alte Tafel oder Papierwand mehr: rund 1.470 Teile sind weg, dafür hängen mehr Bilder, und ein einzelnes sitzt in der Mitte der Wand.
- **Warmes Licht bei Nacht:** Fenster und Lampen auf den Nachtkarten leuchten golden statt grellweiß.
- **Das Schild „Passt zu deiner Aufgabe“** hängt jetzt über dem Portal. In R-2.8 lag es daneben am Boden.

## Neu in R-2.8 (23.12.)

Alles aus einer unabhängigen Durchsicht des Fortschritts:

- **Nichts verfällt mehr am Monatsende.** Offene Belohnungen im Blech-Pass werden beim Saisonwechsel von selbst gutgeschrieben und gemeldet. In den letzten 7 Tagen steht am Pass+, wie lange er noch gilt.
- **Faire Angebote.** Mega-Deal, Juwelen-Truhe und Kisten-Paket kosteten drei- bis fünfmal so viel wie derselbe Inhalt einzeln. Jetzt ist jedes Angebot günstiger (nur der Münz-Sack ist ein Tausch zum selben Wert),
  und die Ersparnis auf dem Schild ist ausgerechnet. Eine Pass-Stufe kostet 6.000 statt 15.000 Coins, und die schon gesammelten Punkte bleiben erhalten.
- **Nach Pass-Stufe 50 geht es weiter:** je 1.000 Punkte eine Bonus-Kiste.
- **Daily-Code sichtbar:** Er steht auf der Level-Straße, unter „Liegt für dich bereit“ und als Marke am Reiter. Das Wort steht schon im Feld, ein Tipp reicht.
- **Portale passen zu den Aufgaben:** Eine Spielart, für die jemand eine Aufgabe offen hat, ist immer dabei. Darüber schwebt „★ Passt zu deiner Aufgabe“.
- **Erfolge** stehen mit Coins und Juwelen auf der Belohnungstafel. Wer schon alle Skins hat, bekommt auf jedem 5. Level 15 Juwelen statt nichts.

## Neu in R-2.7 (23.12.)

- **Häuser zum Hineingehen auf jeder Karte.** Bisher waren nur die zwei Teehallen im Kirschgarten offen. Jetzt stehen auf jeder normalen Karte zwei offene Häuser und auf jeder großen Karte vier:
  vorn und hinten eine Tür, in den kurzen Seiten breite Fenster, aus denen man schießen kann (die Brüstung schützt die Beine). Innen gibt es Boden, Läufer, Deckenlampe und Einrichtung,
  je Welt anders: Werkzeugwagen, Getränkeautomaten, Holzstapel, Krüge, Kristalle. Die Bots kennen die Häuser und laufen hindurch.

## Neu in R-2.6 (23.12.)

- **Fassaden:** Große Wände sind nicht mehr kahl. Jede Welt hat eigenen Schmuck, zusammen 47 Arten: Fabrikfenster, Rolltore und Leitern in der Werkhalle, Leuchtschilder und Neonbilder in der Neonstadt, Steinmasken und Nischen im Tempel, Bullaugen und Luftschleusen auf dem Mond, Eisblöcke und Hüttenfenster im Eis, Erker und bunte Kacheln in der Wüste, Fratzen und Ofentore in der Lava, Rollbilder und Fächer im Kirschgarten, Stollen und Erzadern in der Höhle, Wandbilder und Feuertreppen auf dem Dach, Rettungsringe und Containertüren im Hafen. Reine Zierde: Nichts davon hält Spieler oder Kugeln auf.
- **Mondbasis** überstrahlt nicht mehr: Man sieht Fenster, Leuchtstreifen und Schatten statt nur Weiß.
- **Kristallhöhle:** Die Kristalle leuchten lila, türkis und pink statt weiß.

## Neu in R-2.5 (23.12.)

- **Die fünf großen Karten sind aufgeräumt.** Großstadt, Neon-Distrikt, Tempelruinen, Frostfestung und Vulkankrater rechneten mit einem zu kleinen Feld: 18 bis 35 Teile je Karte
  klebten am rechten und unteren Rand, zum Teil ineinander. Jetzt sind sie gleichmäßig bebaut, mit 6 bis 8 großen Häusern je Karte. Auch das Wüstenfort hat endlich ein großes Häuserpaar.
- **Nichts flackert mehr an den Ecken der Winkelmauern** (178 Stellen auf 18 Karten), und keine Bäume wachsen mehr durch die Tribünen.
- **Treffer sind genauer.** Der Server merkt sich, wo jeder Roboter in den letzten 0,7 Sekunden war. Wer auf ein schnell laufendes Ziel richtig zielt, trifft jetzt auch bei langsamer
  Leitung (in der Nachbildung mit 250 ms Verzögerung: vorher 31 von 115 Treffern, jetzt alle). Und wer schummelt und einen Punkt über einer Mauer meldet, trifft niemanden mehr dahinter.
  „Kopf“ gilt nur noch, wenn der Punkt wirklich am Kopf liegt.

## Neu in R-2.4 (23.12.)

- **Belohnungen sehen nach etwas aus:** Coins sind Münzen mit Robotergesicht, dazu Juwelen und Pass-Punkte (`W.wert` in `Werk.luau`) – gleich im Kistenfilm, im Blech-Pass, auf der Level-Straße, der Belohnungstafel und oben im Menü. Ein neuer Skin wirbelt im Kistenfilm groß herein und bleibt von vorn stehen.
- **Neuer Skin oder Hut sitzt sofort** am eigenen Roboter in der Lobby (vorher erst im nächsten Match). Auf dem Siegertreppchen tragen die Waffen ihren Lack.
- **Zielen und Sprinten bleiben an,** solange man die Taste hält – auch nach dem Nachladen, einem Waffenwechsel oder dem Wiederkommen.
- **Dunkle Skins** (Galaxie, Matrix) sind im Menü nicht mehr grau; auf „Niedrig“ bleibt keine Kachel leer. Am Handy hat das Bild der Waffe jetzt Platz, und bei Aufsätzen steht der Nachteil lesbar dabei.
- **Behoben:** Nach vielen Explosionen beim Zuschauen riss die Kamera hoch; der Speicher wuchs mit jeder Karte; die große Tafel konnte stehen bleiben; jeder neunte Einstieg in die Lobby lag in einem Denkmal; die Lobby entsteht jetzt auf viele Bilder verteilt; rund ein Dutzend Texte waren auf Englisch noch deutsch.

## Neu in R-2.3 (23.12.)

- **27 neue Hüte** (`src/shared/HutBau.luau`): rund statt aus Klötzen, bis zu 14 Teile, und sie leben: Der Propeller dreht im Lauf schneller, Zipfel und Ohren federn nach, aus dem Zylinder schaut ab und zu ein Kaninchen, der Kopfhörer wippt im Takt, die Teufelshörner sprühen Funken. Zerfällt ein Roboter, fliegt sein Hut davon.
- **Menü „Skins“:** Hut antippen fährt die Kamera an den Kopf. Die Kacheln zeigen jetzt den echten Roboter mit allen Einzelheiten (auf „Niedrig“ die einfache Figur). Der große Roboter schwenkt vor einem hin und her und zeigt nicht mehr den Rücken.
- **Farben stimmen:** Das Stoff-Muster von Roblox (`Fabric`) macht jede Farbe fast schwarz. Markisen, Fahnen, Wimpel, Segel, Luftschiff, Sandsäcke, Banner und Hüte benutzen jetzt helle Muster (`Leather`, `Carpet`), und das Laub ist aufgehellt (`N.farbe` in `Natur.luau`).

## Neu in R-2.2 (22.12.)

- **Siegerehrung** (`src/client/Sieger.luau`): Nach jedem Match stehen die drei Besten mit Skin, Hut und Waffe auf dem Treppchen, der Sieger tanzt, Konfetti fliegt. Klick, Leertaste oder A überspringt; die Pause dauert so lang wie vorher.
- **Waffen-Lacke** (`src/shared/Lack.luau`): Jede Waffe zählt ihre Abschüsse. Sechs Lacke von Bronze (5) bis Plasma (1.000), sichtbar für alle, dazu einmalig Coins, ab Gold eine Kiste. Nur Aussehen, die Werte der Waffen bleiben gleich.
- **Level-Straße** im Profil: Was die nächsten Level bringen, jedes mit eigenem 3D-Bild (Waffen, Visiere, Läufe, Magazine, Griffe, Westen, Helm, Münzen – `PerkBild.TEILE`). Dieselben Bilder stehen im Arsenal und beim Aufstieg.
- **Nächste Ziele** nach dem Match: drei Karten zeigen, was man als Nächstes schafft; antippen führt zur Seite. **Pech-Schutz:** Nach drei Kisten ohne Skin oder Hut steckt in der nächsten sicher einer.
- **Echter Horizont** (`src/server/Horizont.luau`, `Natur.luau`): Berge, Dünen, Skyline, Fuji oder Pyramiden statt grauer Klötze, dazu Gras, Pilze, Laub und Pfützen am Boden, Vögel am Himmel.
- **Zombies neu gebaut:** Rost, Klauen, loser Kiefer, eigener Gang je Art, sie graben sich aus dem Boden. Der Boss springt im Bogen zum Warnkreis.
- **Behoben:** Beim Einstieg ins Match schaute man auf den Boden oder an eine Wand (die Kamera behielt den Blick aus der Halle). Jetzt geht der Blick geradeaus dorthin, wo am meisten frei ist (`blickFrei` in `Main.client.luau`). Flache Teile am Boden flackern nicht mehr.
- **Lichtart „Realistic“** (`default.project.json`): Lampen werfen jetzt echtes Licht auf Wände und Böden, Nachtkarten haben Tiefe statt flachem Lila. Das stand vorher nur im Skript, und Roblox lässt Skripte die Lichtart nicht ändern – es war also nie an. Das Grundlicht bei Nacht ist dafür etwas höher.
- **Kirschbäume sind rosa:** Das Laub-Muster von Roblox ist grün und machte die Blüten grau-lila.

## Neu in R-2.1 (22.12.)

- **Besseres Schießen:** Schaden, Feuerrate, Streuung und Nachladezeit sind unverändert. Neu ist, was man sieht, hört und spürt:
  - Die Waffe hängt an weichen Federn (`src/client/Haltung.luau`): eigener Rückstoß je Waffe, Wippen im Takt der Schritte, weiches Anlegen, Nachladen in Schritten mit Klick für Magazin, Verschluss und Patronen. Nach einer Weile Ruhe schaut man sich die Waffe an.
  - Rundes, helles Mündungsfeuer, das verglüht. Wer durchs Visier zielt, sieht nur eine kleine Flamme – der Gegner bleibt frei.
  - Leuchtspuren sind überall zu sehen: Sie werden mit dem Abstand dicker und auf langen Wegen länger (`Effekte.luau`).
  - Der getroffene Roboter leuchtet kurz auf (weiß, bei Kopftreffern golden), sobald der Server den Treffer meldet.
  - Das Fadenkreuz springt bei jedem Schuss auf und hat einen dunklen Rand, man sieht es auch vor weißen Wänden.
  - Fremde Kugeln zischen am Kopf vorbei (6 Studs, `W.vorbei`). Einschläge sehen je nach Material anders aus, Hülsen klimpern auf hartem Boden.

## Neu in R-2.0 (22.12.)

- **Mehr Details auf allen 20 Karten und im Raketenfeld** (`src/server/Detail.luau`): Tribünen mit Zuschauern hinter den Mauern, Anzeigetafel mit Zeit und Punkten, Fahnen, Lüfter, Feuerschalen, Laternen, Kabel, Schilder, Pflanzen und Kleinkram je Welt; am Himmel Vögel oder Drohnen. Alles ist Zierde: keine Kollision, kein Schuss bleibt hängen.
- **Es bewegt sich:** Zuschauer jubeln bei einem Abschuss, Fahnen wehen, Lüfter drehen (`src/client/Leben.luau`, rechnet nur der eigene Rechner). „Mittel“ bewegt jedes zweite Bild, auf „Niedrig“ steht alles still, Zuschauer und Flieger fehlen dort ganz.
- **Neue Lobby** (`src/server/Halle.luau`): hinter jedem der sechs Geräte eine eingerichtete Koje (Waffenwand, Laufsteg mit seltenen Skins, Kistenlager, Aufgabenbrett, Pass-Treppe, Trophäen), dazu Werkstatt, Ölbar, Spielautomaten, Lichterketten, drehende Portal-Wirbel und ein großer Hologramm-Roboter. Vier Denkmäler tragen legendäre Skins.
- **In der Lobby siehst du deinen Roboter von hinten** (Mausrad: 6 bis 20 Studs), im Match schaust du wie bisher durch seine Augen (`sichtSetzen` in `Main.client.luau`).
- In echtem Studio gemessen (GeForce RTX 3060): Lobby 60 Bilder pro Sekunde bei 5.070 Dingen (vorher 2.294), Neonkreuzung und Raketenkrieg 60.

## Neu in R-1.9 (22.12.)

- **Natürliches Tageslicht:** weiße Sonne, kühle fast neutrale Schatten, echte Wolken, klare Fernsicht. Vorher war jeder Schatten grün oder gelb gefärbt. Eingestellt je Welt in `STIMMUNG` (`Karten.luau`: `zeit`, `wolken`, `dunst`).
- **Nachtkarten mit Tiefe:** dunklere Schatten, dafür leuchten Neon und Fenster mehr. Am Horizont glüht der Himmel in der Farbe der Welt (`glut`, 24 Lichtbänder ohne Teil und ohne Licht), davor stehen Stadt und Berge als Umriss; mehr Sterne.
- Auf „Hoch“ nutzt das Spiel Roblox’ Lichtstil „Realistisch“, auf „Mittel“ und „Niedrig“ den sparsameren „Weich“. „Niedrig“ lässt auch die Wolken weg.
- In echtem Studio gemessen: 60 Bilder pro Sekunde in Lobby, Kristallhöhle und im Match (GeForce RTX 3060).

## Neu in R-1.8 (22.12.)

- **Natürlicher Gang:** Die Füße rutschen nicht mehr über den Boden, rollen von der Ferse zur Spitze ab, die Hüfte schwingt mit, die Schultern drehen dagegen. Langsam wird gegangen, schnell gerannt (`gangart` und `fussWeg` in `Regung.luau`). Neue Gelenke: Hüfte, linker Ellbogen, Antenne (`Bau.luau`).
- **Seitwärts und rückwärts** dreht die Hüfte in die Laufrichtung, der Oberkörper zielt weiter nach vorn. Beim Anlaufen und Bremsen neigt sich der Körper, beim Drehen auf der Stelle werden kleine Schritte gemacht.
- **Flüssiger in der Ferne:** Auf „Hoch“ bis 75 Studs jedes Bild (vorher 60), bis 95 jedes zweite (vorher jedes dritte).
- **Skins:** keine großen Flächen mehr in der Farbe des Gegners, kein Flackern beim Überholen, auf „Niedrig“ bleiben die Anbauten sichtbar.
- Roboter stehen immer auf Beinen; der Schwebesockel aus Blender wird nicht mehr benutzt.

## Neu in R-1.7 (22.12.)

- **Neue Roboter:** schlank, mit Taille, langen Beinen, Schulterpanzern, Schienen, Kolben, Düsen und Helm (rund 110 statt 70 Teile mit Waffe). Die Trefferzonen `Head` und `Rumpf` sind unverändert, sie sind jetzt etwas breiter als das Bild.
- **Alle Skins haben ein eigenes Aussehen:** Muster, Anbauten (Ohren, Flügel, Umhang, Kronen, Kristalle …), Material, Leuchtfarbe und Bewegung. Aussehen je Skin: `src/shared/SkinBild.luau` (`GRUND` und `BAU`, ein Eintrag je Skin-Name).
  Im Match zieht sie nur der eigene Rechner an (`src/client/SkinLeben.luau`): Hoch bis 12 Roboter und 3 Lichter, Mittel 6 ohne Licht, Niedrig 3. In Team-Spielen bleibt der Lack in der Teamfarbe. Bots tragen zufällige Skins.
- **Gesten:** Im Stand winken Roboter, strecken sich, kratzen sich am Kopf oder prüfen ihre Waffe; nach einem Abschuss jubeln sie, in der Lobby wird getanzt (`Regung.luau`, `GESTEN`).
- **Blech-Pass:** Die Leiste rutscht beim Abholen nicht mehr weg, solange im gezeigten Stück etwas offen ist.

## Neu in R-1.6 (22.12.)

- **Die Lobby lebt:** Roboter laufen herum, bleiben stehen, schauen sich um und hüpfen (`src/client/Besucher.luau`). Es gibt sie nur auf dem eigenen Rechner, man läuft durch sie hindurch; auf „Hoch“ 5, auf „Mittel“ 3, auf „Niedrig“ keine.
- **Leere Bestenlisten** laden zum Mitspielen ein, statt schwarz zu bleiben. Der Schriftzug BLECHDUELL hängt jetzt unter den Deckenträgern.
- **Klareres Leuchten:** Neon und Lampen glühen wie bisher, helle Roboter überstrahlen darunter nicht mehr (`Karten.luau`, Schwelle 2,2).
- **Bots merken sich dein Können** auch für den nächsten Besuch (`kn` im Spielstand, Rechnung in `Kampf.luau`).

## Neu in R-1.5 (22.12.)

- **Lautstärke und Grafik bleiben gespeichert** (Menü › Profil), auch beim nächsten Besuch (`ein` im Spielstand).
- **Zombies schlagen sichtbar zu:** Arme hoch, dann herunter. Der Boss hält die Arme oben, solange sein Warnkreis läuft (`Regung.luau`, Merkmale „Schlag“ und „Holt“ vom Server).
- **Treffer und wenig Leben** färben nur noch die Bildränder rot, die Mitte bleibt zum Zielen frei.
- **Blech-Pass** zeigt, in wie vielen Tagen die Saison endet, und erinnert ans Abholen.

## Neu in R-1.4 (22.12.)

- **Bilder für alle 44 Fähigkeiten** (`src/client/PerkBild.luau`): kleine 3D-Modelle aus Grundformen auf den Karten in Klassik, dazu kleine Bilder über dem Leben für alles, was man schon hat. Wer eine Fähigkeit ergänzt, braucht dort ein Modell mit demselben Kürzel – der Test meldet, wenn eins fehlt.
- **Fähigkeiten am Roboter:** In Klassik sieht man den anderen 23 ihrer Fähigkeiten an (`src/client/Aufsatz.luau`): Raketendüsen, Stacheln, Flügel, Bombe auf dem Rücken. Reine Zierde, keine fängt Kugeln ab; auf „Hoch“ höchstens 6 je Roboter, auf „Mittel“ 3, auf „Niedrig“ keine.
- **Blech-Pass als Leiste:** Belohnungen als Bilder zum Antippen (`Seiten.luau`, `seiten.passSchiene`), die letzte Stufe ist immer zu sehen.
- **Untätige** warten nach 2 Minuten in der Lobby und spielen weiter, sobald sie sich bewegen. Ihr Stand und ihr Team bleiben, ein Bot hilft so lange aus.
- **Zombies:** Alle 5 Wellen kommt ein Boss mit Lebensbalken und Warnkreis (`Boss.luau`). Eine Welle zählt nur für den, der von Anfang an dabei war.
- **Zuschauen:** Wer in Klassik oder bei Zombies raus ist, folgt den anderen mit der Kamera (`Zuschauen.luau`).
- **Bots** passen ihre Stärke dem Können der Spieler an. **Team-Punkte** bleiben, wenn jemand geht.
- **Schummel-Schutz** prüft auch Fliegen und Feuerrate. Wer sich kurz vor dem Ende zurücksetzt oder abstürzt, schenkt dem letzten Gegner den Abschuss.
- **Speicher-Störungen** im echten Spiel führen immer zu neuen Versuchen; nur in Studio wird gleich aufgegeben.

## Neu in R-1.3 (22.12.)

- **Roboter bewegen sich:** Sie laufen auf Beinen mit Knien, neigen sich, ducken, springen und zucken bei Treffern. Das rechnet nur der eigene Rechner (`src/client/Regung.luau`); `Head` und `Rumpf` bleiben fest, die Trefferzonen sind unverändert. Beim Abschuss zerfällt der Roboter in seine eigenen Blechteile (höchstens 36 zugleich). Zombies haben je Art eine eigene Gestalt.
- **Waffen:** Elf eigene Modelle (`src/shared/WaffenBau.luau`) mit Roboterarmen in der Skinfarbe. Nachladen, Rückstoß und Verschluss sind bewegt (`Haltung.luau`), Hülsen, Einschläge je Material und Explosionen kommen aus Vorräten (`Effekte.luau`). Rundes Zielfernrohr mit sanftem Schwanken – Ducken beruhigt, und die Kugel folgt dem sichtbaren Fadenkreuz (`Zielbild.luau`). Schaden und Feuerrate sind gleich geblieben.
- **Eigene Welten:** `src/server/Weltding.luau` gibt jeder Karte eigene Dinge, Böden und Wände. Es baut nur Zierde ohne Kollision, höchstens 900, 1.150 oder 780 Zierteile je nach Kartengröße. Alle Karten zusammen haben jetzt 36.824 statt 44.193 Teile. Die festen Körper sind gleich geblieben: `tests/karten.test.luau` vergleicht ihre Prüfsumme (nach gewollten Änderungen dort neu eintragen).
- **Anzeige:** 3-2-1 beim Start, Karte mit Spielart und Ziel, Ansagen, Rangliste mit Podest am Ende (`Hud.luau`, `Ansage.luau`), eigenes Ladebild (`src/first`). Am Handy lässt sich mit dem Finger auf FEUER auch zielen, dazu gibt es SPRINT und TAFEL. Am Controller öffnet Steuerkreuz links die Tafel. Der Chat erscheint erst, wenn ein zweiter Mensch auf dem Server ist.
- **Fortschritt sichtbar:** Im Match steht sofort neben dem Fadenkreuz, wie viele XP ein Abschuss bringt; gutgeschrieben wird am Matchende (`Lohn.luau`). Danach zeigt eine Belohnungstafel Posten, Medaille, Level und das nächste Ziel. Arsenal, Skins und Hüte sind drehbare 3D-Bilder (`Buehne.luau`, `Seiten.luau`). Über anderen Spielern stehen Level und Rang (`Rang.luau`).
- **Kisten:** Vor jeder Kiste stehen die Chancen in Prozent – es sind dieselben Zahlen, mit denen der Server würfelt (`Ziele.luau`). Der Film ist neu (`Kiste.luau`).
- **Schnelle Prüfungen:** `tests/roboter.sh`, `tests/waffen.sh`, `tests/details.sh` (Karten-Details und Leben), `tests/spielstand.sh` und `tests/werkbank.sh` antworten in Sekunden. `tests/lauf.sh` meldet auch Zeichen, die Roblox nicht darstellen kann.

## Spielstand, Serie und Bestenliste (seit R-1.2)

- Lädt der Spielstand nicht, spielt man mit einem Ersatz-Stand weiter. Der echte wird nie überschrieben; das Spiel versucht es weiter und trägt die Matches nach.
- Wer mitten im Match geht, behält das Erspielte (ohne Sieg-Bonus).
- Tages-Serie, erster Sieg des Tages (+50 % XP), neun erste Schritte und Kurz-Aufgaben: Regeln in `src/shared/Fortschritt.luau`.
- Bestenliste in der Lobby: `src/server/Bestenliste.luau`. In Studio ohne Speicher-Zugriff zeigt sie nur die Spieler dieses Servers.
- Schnelle Prüfung dafür (3 Sekunden): `sh tests/spielstand.sh`.

## Töne einfügen (seit R-0.8)

Die echten Geräusche des Browser-Spiels liegen als 35 Tondateien in `toene/Blechduell-Toene.zip` (rund 0,6 MB, Format .ogg).
**Seit R-1.2 ist das freiwillig:** Das Spiel holt sich echte Töne und Musik aus dem kostenlosen Creator Store (Nummern in `src/client/Ton.luau`,
am 22.12. in echtem Studio alle geladen). Sie stehen im Code und gehen deshalb bei einer neuen Spieldatei nie verloren. Lädt einer nicht,
kommt ein Standardton. Wer lieber die Töne des Browser-Spiels hören will, lädt sie so hoch – ein eigener Ton geht immer vor:

1. `Blechduell-Toene.zip` entpacken.
2. Im Browser `create.roblox.com` öffnen → **Creations** → **Development Items** → **Audio** → **Upload Asset**.
   Datei wählen, hochladen. (In Roblox Studio geht dasselbe über **View → Asset Manager → Bulk Import**.)
   Gehört das Spiel einer Gruppe, die Töne unter der Gruppe hochladen – sonst darf das Spiel sie nicht abspielen.
3. Roblox prüft jeden Ton kurz. Danach in der Liste auf den Ton klicken und die **Asset ID** (eine lange Zahl) kopieren.
4. In Roblox Studio im Explorer: `ReplicatedStorage` → Ordner **`Toene`** (ist schon da) → Rechtsklick → **Insert Object** → **Sound**.
5. Den Sound **genau so nennen wie die Datei ohne `.ogg`** (z. B. `schuss_sniper`) und bei **SoundId** eintragen: `rbxassetid://` und dahinter die Zahl.
6. Für die anderen Töne wiederholen, dann speichern und veröffentlichen (**File → Publish to Roblox**).

Roblox begrenzt, wie viele Töne ein Konto pro Monat kostenlos hochladen darf (die aktuelle Zahl zeigt die Upload-Seite).
Reicht das nicht für alle 35, dann in dieser Reihenfolge – die wichtigsten zuerst:

`schuss_blaster`, `treffer`, `abschuss`, `zerstoert`, `knall`, `schaden`, `laden`, `sieg`, `niederlage`, `los`,
dann die übrigen Schüsse (`schuss_pistol`, `schuss_smg`, `schuss_shotgun`, `schuss_rifle`, `schuss_m4`, `schuss_deagle`, `schuss_sniper`, `schuss_lmg`, `schuss_rpg`),
dann `kopftreffer`, `geladen`, `leer`, `knopf`, `kiste`, `coin`, `level`, `rk_einschlag`, `rk_alarm`, `zombie_tot`, `sprung`, `landung`,
zuletzt `zaehler`, `einschlag`, `schild`, `rk_bau` (alle im Spiel benutzt).

Klingt ein Ton zu laut, zu leise oder an der falschen Stelle: sag mir den Namen – die Lautstärken stehen in `src/client/Waffe.luau`.

## Sprachen (seit R-0.8 Deutsch und Englisch, jetzt 22)

Deutsch, Englisch, Spanisch, Portugiesisch, Französisch, Italienisch, Niederländisch, Polnisch, Russisch, Ukrainisch, Türkisch, Indonesisch, Malaiisch,
Vietnamesisch, Thai, Filipino, Japanisch, Koreanisch, Chinesisch (vereinfacht und traditionell), Arabisch und Hindi.
Ohne eigene Wahl richtet sich das Spiel nach der Sprache, die der Spieler in Roblox eingestellt hat (gibt es sie nicht, wird es Englisch). Im Menü steht oben rechts
neben „×“ ein Knopf mit der Weltkugel und der eingestellten Sprache. Er öffnet ein Fenster mit allen Sprachen, jede in ihrem eigenen Namen, dazu
„Automatisch (wie in Roblox eingestellt)“. Alles wechselt sofort; die Wahl wird mit dem Spielstand gespeichert. Auch das Ladebild gibt es in allen Sprachen
(es richtet sich immer nach Roblox, weil der Spielstand dann noch nicht da ist).
Zahlen stehen so da, wie man sie in der Sprache schreibt: 1.500 und 22,6 % (Deutsch, Spanisch …), 1 500 (Französisch, Polnisch …) oder 1,500 und 22.6 % (Englisch, Japanisch …).
Das Prozentzeichen auch: „74 %“, „74%“ oder türkisch „%74“. Das Wort hinter einer Zahl passt zu ihr: russisch 1 монета, 3 монеты, 5 монет.
Aufzählungen haben im Japanischen, Chinesischen und Arabischen ihr eigenes Komma. Roblox nennt Tasten nach ihrem Platz auf der englischen Tastatur; damit „M öffnet das Menü“
auch auf einer französischen stimmt, zählt dort zusätzlich die Taste mit dem Aufdruck M.
Namen von Spielern und Bots, Waffennamen, das Code-Wort und die Schrift an den Wänden werden nie übersetzt.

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
| Zombies: Tür, Waffe oder Gerät vor dir kaufen | E | Y | Knopf „NUTZEN“ |
| Zombies: Granate (halten zielt, loslassen wirft) | G | R1 | Knopf „GRANATE“ |
| Zombies: bereit für die nächste Welle | E (Pause) | Y (Pause) | Knopf „BEREIT“ |
| Raketenkrieg: Basis-Menü am Rand | B, darin 1 bis 9 und Q | Steuerkreuz runter, darin Steuerkreuz und A | Leiste links oder Knopf „BASIS“ |
| Raketenkrieg: eigene Rakete lenken | Maus oder WASD, F lässt los | Stick, B lässt los | Finger ziehen, Knopf „Loslassen“ |
| Raketenkrieg: Waffe kaufen / heilen | E | Y | Knopf „NUTZEN“ |

## Was drin ist

- **20 Karten** mit den echten Maßen und Hindernissen aus Blechduell (aus einfachen Blöcken gebaut), dazu seit R-4.4 die große Zombie-Karte „Sperrwerk“
- **11 Waffen** mit den echten Werten (Schaden, Feuerrate, Reichweite, Streuung; Preise, Magazin und Nachladen teils anders, siehe Anfang von `Regeln.luau`), dazu Aufsätze, Weste und Helm
- **7 Spielarten:** Deathmatch, Team-Deathmatch, Gun Game (zufällige Reihenfolge, Blaster zuletzt), Zombies (Wellen, Bosse, Türen und Ausrüstung für Punkte),
  seit R-0.5 **Raketenkrieg** (siehe unten), seit R-0.4 **Klassik** (siehe unten) und seit R-0.3 **Blitz** (ein Treffer reicht, jedes Leben eine Zufallswaffe mit Zufalls-Aufsätzen, Kopfgeld +2 auf den Anführer,
  Rückkehr nach 1,1 s, 25 Punkte oder 3 Minuten, nur auf den 5 großen Karten)
- **Klassik (seit R-0.4):** Alle tragen den Blaster. Wer als Letzter steht, gewinnt die Runde (niemand kommt in der Runde zurück).
  Nach jeder Runde wählt jeder eine Fähigkeit: der Sieger aus 3 Karten, alle anderen aus 4, 30 Sekunden Zeit (sonst gilt die erste Karte).
  Wer gefallen ist, wählt schon, während die anderen noch kämpfen; hat die Hälfte gewählt, bleiben dem Rest höchstens 8 Sekunden.
  Jede Runde eine andere der 15 normal großen Karten. Wer zuerst 5 Runden gewinnt, gewinnt das Match.
  37 der 44 Fähigkeiten des Browser-Spiels sind dabei („Scharfschütze“ ist abgeschaltet, sie machte schwächer), mit denselben Zahlen, Seltenheiten und Höchststufen
  (`src/shared/PerkDaten.luau`, erzeugt aus `Blechduell.html`), dazu sechs eigene. **Nicht dabei** sind sechs, die fliegende Kugeln brauchen –
  in Roblox trifft ein Schuss sofort: Abpraller, Zielsuchkopf, Geisterkugeln, Splitter, Durchschlag, Kreiselklingen.
  **Abweichungen vom Browser-Spiel:** Eine Runde dauert höchstens 150 Sekunden (dann gewinnt, wer anteilig am meisten Leben hat);
  ein Schild sieht nur der Träger selbst (Text „Schild bereit“).
  **Extras** (`server/Klmehr.luau`, Listen in `shared/KlPerks.luau`): sechs eigene Fähigkeiten, acht Kombos (zwei passende Fähigkeiten geben zusammen einen dritten Vorteil), neun Sonderrunden (die Karte sagt sie vorher an),
  Schrottring am Ende der Runde, „Neu mischen“, Goldkarten, Rache, Zweikampf und Entscheidungsrunde.
- **Team-Deathmatch, Extras** (`server/Tdmmehr.luau`, Zahlen in `shared/TdmDaten.luau`): Serienlohn nach 3, 5, 7 und 10 Abschüssen ohne eigenen Tod (Drohne, Schildfeld, Orbitalschlag, Wächter), Marken und Akku,
  Sendezone, vier Verstärker, Kopfgeld, Hilfe bei Rückstand, Schlussphase mit Verlängerung.
- **Private Runden – noch nicht spielbar:** Die Regeln dahinter stehen (`shared/Regelfelder.luau`, `server/Rundenregeln.luau`: Zeit, Ziel, Bots, Leben, Schaden, Tempo, Schwerkraft, Karten und jedes Extra einzeln), auch die Seite dafür
  (`client/Regelwahl.luau`: oben Spielart, Plätze, Bots und Länge, darunter fertige Pakete, der Rest in zugeklappten Gruppen; „Wie immer (7:00)“ nennt die echte Zahl, die in `Regelfelder.IMMER` steht und mit Main verglichen wird). Es fehlt der Warteraum mit Gastgeber (`server/Privat.luau` ist nur ein Platzhalter), deshalb führt im Spiel kein Knopf dorthin. In normalen Runden gelten immer die festen Werte.
- **Raketenkrieg (seit R-0.5):** 3 gegen 3 auf der Karte „Raketenfeld“ (237 Bauteile, 1,75-mal so groß wie im Kartenplan), 6 Minuten.
  Jedes Team hat eine Basis mit einem Kern (7.500 Leben). Alle starten mit dem Blaster und 300 Schrott, dazu kommen 5 Schrott pro Sekunde
  (in den letzten 2 Minuten das Doppelte). Am Bildrand steht immer eine Leiste mit dem eigenen Schrott; mit **B** klappt sie zum Basis-Menü auf: 4 Bauwerke (Geschützturm 250, Raketenabwehr 300,
  Schildgenerator 450, Schrottpresse 250; 6 Bauplätze, je 2 Ausbaustufen), Reparatur des Kerns (350, +500 Leben, alle 30 s) und
  9 Raketen (Spatz 150 bis Titan 1.500; Heuler, Schwarm, EMP, Tarnkappe, Inferno mit Brandfeld, Schrott-Magnet). Raketen steigen am eigenen Silo
  auf und fliegen im Bogen zum Kern des Gegners; tief fliegende kann man abschießen (+40 Schrott).
  Wer eine Rakete kauft, **lenkt sie selbst** ins Ziel (Kamera hinter der Rakete, `Lenkbild.luau`): genau auf den Kern voller Schaden, daneben weniger, losgelassen fliegt sie allein weiter und wirkt nur zu 60 %.
  Drei Verbesserungen für die Raketen des Teams (`RK_VERB` in `Regeln.luau`): Bessere Lenkung 200, Dicke Hülle 300, Größerer Sprengkopf 400. Mit **E** kauft man an den 16 Waffenständern
  eine Waffe (bis zum nächsten Tod) oder heilt sich am eigenen Kern (1 Schrott je Lebenspunkt, mindestens 20, alle 10 s).
  In der Kartenmitte steht der Funkturm (7 s allein im Kreis: 100 Schrott sofort, +3 pro Sekunde fürs Team), auf der Karte liegen Schrotthaufen.
  Wer den Kern des Gegners zerstört, gewinnt; ist die Zeit um, gewinnt die Basis mit mehr Leben. Alle Zahlen kommen aus `Blechduell.html`
  (`src/shared/RaketenDaten.luau`, erzeugt mit `tools/raketen.py`). Bots bauen Turm, Abwehr und Presse, sparen auf Raketen, verteidigen,
  greifen an oder besetzen den Funkturm. **Nicht dabei:** die Robo-Kapsel mit Kampfrobotern, Bots an Waffenständern,
  die Varianten 1 gegen 1, „jeder gegen jeden“ und 6 Basen. **Abweichung:** Der Geschützturm dreht sich sofort zum Ziel.
  **Extras** (`server/Rkmehr.luau`, Zahlen in `shared/RkZusatz.luau`): drei weitere Raketen (Bohrer 700, Nebelwerfer 250, Zwilling 800), Störsender 400 und Fangnetz 200, drei Kommandos auf Taste F, drei Wetter, Versorgungskiste,
  Basis-Stufen, Vorteile am Funkturm, Notstrom und Überstunde.
- **Bots** füllen das Feld auf 6 Kämpfer auf und suchen sich seit R-0.2 einen Weg um Hindernisse (Wegenetz je Karte)
- **Spielgefühl wie im Browser-Spiel (seit R-0.2):** Ducken (langsamer, genauer, kleineres Ziel), Rutschen aus dem Sprint,
  Sprunghöhe und Schwerkraft nach den Zahlen aus Blechduell, Rückstoß mit Bildrütteln bei schweren Waffen,
  Schadenszahlen über dem Gegner, Treffer-Summe am Fadenkreuz, Meldung „KOPFSCHUSS“, Anzeige, woher man getroffen wird,
  sichtbarer Startschutz (Schild, 1,6 s oder bis zum ersten eigenen Schuss)
- **Fortschritt:** Level 1–100 mit derselben XP-Tabelle, Ränge, Coins, 71 Erfolge in 10 Reihen, Daily-Code (1.500 Coins ab Level 25)
- **Fortschritt wie im Browser-Spiel (seit R-0.6)** – Menü-Reiter „Aufgaben“, „Pass“, „Kisten“, „Profil“:
  - **Belohnung am Matchende** nach denselben Regeln: Ein Match zählt ab 60 Sekunden mit Beteiligung (bis zum Ende gespielt ab 20); XP für Zeit, Abschüsse, Kopfschüsse, Schaden,
    Rundensiege, Zombie-Runden, Raketenkrieg-Ziele, Serie und Sieg; mit mindestens zwei Menschen auf dem Server ×1,5 XP und volle Coins, allein halbe Coins; je Spielart ein Faktor auf die XP (`F.MODUS_XP`), Platz 2 und 3 mit Mitspielern 75 und 40 XP;
    die Coins wachsen um 1 % je Level (`F.matchCoins`);
    Medaille Bronze bis Platin nach Leistung je Minute (mehr Coins).
  - **Tagesaufgaben** (3 am Tag aus 21, Wechsel um 0 Uhr Weltzeit) und **Wochenaufgaben** (3 pro Woche aus 20, Wechsel am Montag) – dieselbe Rechnung wie im Browser-Spiel, dazu drei Aufgaben für den Raketenkrieg.
  - **Blech-Pass:** 50 Stufen je Kalendermonat, 1.000 Pass-Punkte je Stufe, freie Reihe und Pass+ (34.000 Coins oder 169 Juwelen), Stufe kaufen (6.000 Coins oder 30 Juwelen), danach Bonus-Kisten. Was am Monatsende offen ist, wird gutgeschrieben.
  - **Kisten:** Blechkiste, Große Kiste, Mega-Kiste, Titan-Kiste mit den Chancen aus dem Spiel; am Matchende, im Pass, für Aufgaben und bei Level 10, 20, 25 … 100. Titan-Kiste für 250 Juwelen oder 50.000 Coins. In der allerersten Kiste steckt sicher ein Skin oder Hut.
  - **Angebote des Tages:** 3 von 6, jedes einmal am Tag. Preise für Roblox stehen in `Fortschritt.luau` (`ANGEBOT_PREIS`), die Ersparnis wird ausgerechnet.
  - **Prestige:** auf Level 100 freiwillig zurück auf Level 1, bis Stufe 10; je Stufe 50 Juwelen (Stufe 10: 200), eine Mega-Kiste und ein eigener Skin – jede Belohnung genau einmal. Rang, Waffen-Sperren und Daily-Code hängen am Gesamtlevel.
  - **Bezahlt wird mit Coins und Juwelen aus dem Spiel.** Für Robux gibt es nur feste Teile zum Anschauen auf der Seite „Laden“, und nur, wenn der Verkauf eingeschaltet ist (`src/shared/Verkauf.luau`).
- **58 Skins** als Farben des Roboters, mit den Preisen und Seltenheiten aus dem Spiel (10 davon nur über Prestige, vier mythische nur am Ende von Pass+)
- Lobby-Halle zwischen den Matches (eigene Halle fern der Karten, aus Klötzen gebaut): Abstimmen durch Betreten eines Portals, sechs Geräte für die Menü-Reiter, Anzeigetafel; Bots drehen sich weich (AlignOrientation) und rechnen versetzt in vier Scheiben statt alle im selben Bild,
- Roboter auf Beinen (seit R-1.3): Knie, Stiefel, Schulterplatten, Hände mit Fingern, dunkles Gesicht mit zwei Leuchtaugen, Brustlampe und Tornister – 63 bis 93 Teile je Roboter, 28 bis 32 je Zombie; bei mehr als 10 Figuren lässt `schlicht` die feinsten Teile weg
- Karten größer (Faktor 1,8, große Karten 1,28 – mit den 1,25 aus dem Browser-Spiel zusammen 1,6) mit festen Bauten: große Häuser (Satteldach, Giebel, Schornstein, Fenster mit Rahmen und Brett, Tür mit Stufe und Lampe; in Technikwelten Flachdach mit Lüftern, Mast und Leuchtstreifen), kleine Häuser, Rundtürme und Winkelmauern – alle stehen in `m.parts`, Bots und Wegenetz kennen sie
- Zielen über das Visier: jede Waffe ohne Fernrohr trägt ein Rotpunktvisier (Anhang `Ziel` liegt im Punkt), beim Zielen rückt die Waffe weich vor die Kamera, bis der Punkt genau in der Bildmitte liegt; Zoom je Waffenart, Scharfschützen- und Jagdgewehr mit rundem Fernrohr-Fenster
- Ich-Sicht: Roboter-Hände und Unterarme (rechte Hand am Griff, linke unter dem Lauf; seit R-3.3 rund, mit Handschuh und Panzerschale) halten die Waffe; reine Optik ohne Einfluss auf Treffer
- Kamera: Atmung im Fernrohr, Rückstoß und Rütteln liegen nur für ein Bild auf der Kamera und werden vor dem Kamera-Skript von Roblox zurückgenommen (sonst würden sie sich von Bild zu Bild aufsummieren) – das Verhalten der Roblox-Kamera dazu ist aus dem Code abgeleitet, nicht in Roblox geprüft
- Server (aus dem Prüfer-Bericht): Denk-Schleife der Bots/Zombies fängt Fehler je Figur ab (ein Fehler stoppt sie nicht mehr dauerhaft); Treffer zählen nur, wenn zwischen Trefferpunkt und Gegner keine Wand liegt; in der Pause steht nur die Lobby-Halle (keine Karte mehr dazu); Abstimmen nur in der Pause und nur bei echter Änderung; Zähler der Wegfelder korrigiert. Nicht behoben: Blickrichtung und Bewegung des Schützen werden nicht geprüft, Klassik baut die Karte je Runde in einem Rutsch
- Oberfläche (aus dem Prüfer-Bericht): Basis-Menü im Raketenkrieg wird nicht mehr jede Sekunde neu gebaut (Klicks gingen verloren); Fähigkeiten-Fenster liegt nicht mehr über dem offenen Menü; Banner und Trefferzahl blenden nicht mehr zu früh aus. Offen: Kauf-Knöpfe ohne Entprellung, Übersetzung pro Bild bei Englisch (Leistung)
- Leistung (R-1.1): Karten mit deutlich weniger Zierteilen und Lampen (normale Karten 1.200–2.157 statt bis 2.865 Teile, große 2.924–3.772 statt bis 5.663; 5–27 statt 15–55 Lampen je Karte; Raketenkarte 2.103 statt 3.633 Teile) – gezählt in der Nachbildung. Grafik-Stufen im Menü unter „Profil“ (`src/client/Leistung.luau`): Auto, Hoch, Mittel (ohne Schatten, Sonnenstrahlen, Lichthöfe, Schwebeteilchen), Niedrig (zusätzlich ohne Bloom und ohne kleine Zierteile); „Auto“ beginnt am Handy bei Mittel und schaltet eine Stufe herunter, wenn zweimal hintereinander unter 40 Bilder pro Sekunde gemessen werden (seit R-3.3 auch wieder hinauf, sobald es lange genug flüssig läuft). Wirkt nur auf dem eigenen Gerät. Ob es in Roblox wirklich flüssiger läuft, ist nicht gemessen.
- Kisten (R-1.1): Kisten gibt es jetzt auch für Coins aus den Matches – Blechkiste 400, Große Kiste 1.200, Mega-Kiste 4.000; der Knopf „kaufen und öffnen“ öffnet sofort, das Fünferpack ist 10 % billiger. Jede geöffnete Kiste füllt die **Glücksleiste** (Blechkiste +1, Große +3, Mega +8, Titan +12); bei 40 Punkten liegt ein episches oder legendäres Teil zusätzlich in der Kiste (hat man schon alle: 2.000 Coins). Neue Kisten-Öffnung: 3D-Kiste, die hereinfällt, wackelt und aufspringt, Strahlenkranz und Lichtsäule in der Farbe des besten Gewinns, bei einem Skin eine Gewinnleiste, die wie ein Glücksrad ausläuft, danach alle Gewinne als Karten, die Glücksleiste und „Nochmal öffnen“ bzw. „Noch eine“. Die Titan-Kiste kostet 50.000 Coins oder 250 Juwelen. Kein echtes Geld, keine Robux.
- Ergebnis-Bildschirm (R-1.1): Nach dem Match steht unter der Belohnung, wofür die Coins gerade reichen („Deine Coins reichen für: Große Kiste“), wie viele Coins zur Blechkiste fehlen oder wie viele Kisten noch ungeöffnet sind – mit Stand der Glücksleiste und einem Knopf direkt zu den Kisten.
- Klassik (R-1.1): Zwischen zwei Runden stehen Boden, Mauern und Wände der neuen Karte sofort, die Zierde (der größte Teil der Karte) kommt danach in Häppchen von 60 Teilen je Bild ins Spiel – die Geräte der Spieler müssen nicht mehr die ganze Karte in einem Augenblick laden.
- Schummel-Schutz (R-1.1): Hat die Prüfung länger als 1 s geruht (Klassik: Pause zwischen zwei Runden, der Sieger läuft mit derselben Figur weiter), rechnet sie von vorn – sonst wurde der Sieger beim Rundenstart zurückgestellt. Der Server rechnet mit, wie weit eine Spielerfigur höchstens gekommen sein kann (Sprint, Rutschen, Stiefel, Adrenalin, dazu ein Viertel Luft; bei stockender Verbindung dürfen 2,5 s nachgeholt werden). Wer weiter kommt, schießt 1 s lang nicht; beim dritten Mal in 10 s oder bei einem Sprung quer über die Karte stellt der Server die Figur zurück. Schüsse, die mehr als 100° an der Blickrichtung der Figur vorbeigehen, zählen nicht (erst nachdem bei diesem Spieler fünf Schüsse zur Blickrichtung gepasst haben – als Sicherung, falls ein Gerät die Figur anders dreht; ein einzelner Ausreißer geht durch, weil der Server nach einer blitzschnellen Drehung die neue Blickrichtung manchmal noch nicht kennt – erst der nächste binnen 2 s zählt nicht); Kugeln außerhalb des Streukegels der Waffe zählen nicht. Schalter und Zähler: `K.SCHUTZ` in `src/server/Kampf.luau` (`an = false` schaltet alles ab).
- Kleinere Entlastungen (R-1.1): Der Reiter „Kisten“ im Menü trägt eine rote Marke mit der Zahl der ungeöffneten Kisten (`reiterMarke` in `src/client/Gui.luau`). Der Server legt die Einstellungen für Sichtlinien auf die Karte nur noch einmal je Karte an (`Karten.strahlKarte()`), statt bei jedem Schuss und jeder Explosion neu. Schuss-Spuren, Funken, Einschlag-Splitter (Vorrat von 48 Teilen je Art) und Schadenszahlen (Vorrat von 24) werden wiederverwendet (`src/client/Waffe.luau`), statt für jede Kugel und jeden Treffer neue Teile zu bauen und wieder zu löschen.
- Entlastungen aus der Code-Durchsicht (R-1.1): Töne werden nicht mehr bei jedem Abspielen kopiert, sondern laufen über Stimmen reihum (`stimmen` in `src/client/Waffe.luau`: je Name 8 für Schüsse, 4 für alles andere). Treffen mehrere Kugeln eines Schusses im selben Augenblick (Schrot, Fächer), zählt die Summe jede mit, Ton, Zahl und Aufblitzen gibt es aber nur einmal (`letzterTreffer` in `src/client/Main.client.luau`, `dicht` in `G.treffer`). Explosionen nehmen eine der vier Lampen aus dem Vorrat statt eines neuen Lichts; höchstens 18 Trümmerbrocken gleichzeitig (`TRUEMMER_MAX`). Raketen tragen ihr mitfliegendes Licht nur auf „Hoch“ und nie im Schwarm. Die Waffe in der Hand bleibt beim Wiedereinstieg stehen, wenn es dieselbe ist (`modellWi`). Auf „Niedrig“ wird sie ohne Kleinteile gebaut; das Glas des Rotpunkt-Visiers ist kein Glas-Material mehr. Auf „Mittel“ schlägt die Grafik-Automatik neue Teile nicht mehr einzeln nach (`src/client/Leistung.luau`). Der Server behält ein Wege-Feld zu einem festen Ziel 30 s statt 4 s (`K.feld` in `src/server/Karten.luau`). In der Lobby leuchten 20 Lampen weniger wirklich (jede zweite Steh- und Hängelampe, jedes vierte Pfeilerlicht – die übrigen glühen weiter), dafür etwas heller. Die 144 Fensterbänder der Lobby-Stadt sind nicht mehr halb durchsichtig; die drei Portal-Strahlen fallen ab „Mittel“ weg (wie die Lichthöfe). Feuerball und Ring einer Explosion kommen aus einem Vorrat von je acht Teilen (`W.explosion`, `W.ring`) statt jedes Mal neu gebaut zu werden. Die Waffe in der Hand wird beim Verstecken (Zielfernrohr, Menü, zerstört) nicht mehr aus der Welt genommen, sondern weit nach oben geparkt (`verstecken` in `src/client/Waffe.luau`).
- Sanfter Aufbau (R-1.1): Auch beim Matchstart steht die Karte sofort (Boden, Mauern, Wände), die Zierde kommt in Häppchen von 60 Teilen je Bild nach (`Karten.bauen(…, true)`). Die Lobby macht es nach dem Match genauso: Boden, Wand, Portale, Geräte und Anzeige sofort, Stadt, Einrichtung und Statuen in Häppchen (`L.bauen` in `src/server/Lobby.luau`; `L.sofort = true` baut alles in einem Rutsch). Lebens- und Munitionsanzeige werden nur noch neu gesetzt, wenn sich die Zahl ändert.
- Tagesgeschenk (R-1.1): Jeden Tag gibt es im Reiter „Kisten“ eine Kiste gratis. Sieben Felder zeigen die Serie: Tag 1, 2, 4 und 5 Blechkiste, Tag 3 und 6 Große Kiste, Tag 7 Mega-Kiste, danach beginnt sie von vorn; ein ausgelassener Tag kostet eine Stufe (seit R-1.2) (`F.TAGESKISTE` und `F.tagesKiste` in `src/shared/Fortschritt.luau`, Aktion `geschenk` und Speicherfeld `gt` in `src/server/Spielstand.luau`). Der Tag wechselt um 0 Uhr Weltzeit (1 Uhr deutscher Winterzeit). Wartet das Geschenk, zählt es in der Marke am Reiter mit, und der Ergebnis-Bildschirm bietet es zuerst an.
- Sammlung (R-1.1): Über der Glücksleiste zeigt der Reiter „Kisten“, wie viele Skins aus den Kisten man schon hat – insgesamt und je Seltenheit (fünf Felder, die sich von links füllen).
- Hüte in Kisten (20.12.): Jede Kiste kann statt eines Skins auch einen Hut enthalten, den man noch nicht hat (gleiche Seltenheits-Regeln; die Titan-Kiste nie gewöhnliche). Der Hut gehört einem sofort und lässt sich im Reiter „Skins“ aufsetzen. Auch das sichere legendäre Teil der Titan-Kiste und der Bonus der Glücksleiste können Hüte sein; die Sammlung zählt seit 20.12. Skins und Hüte zusammen (43 + 27 = 70 Teile, `F.sammlung` in `src/shared/Fortschritt.luau`; die Sammler-Stufen rechnen mit allen – wer schon Stufen abgeholt hat, behält sie). Seit 24.12. stecken auch 30 Auren (ohne die mythischen) und die 21 Schussfarben in den Kisten: 121 Teile.
  Anders als im Browser-Spiel: Ist eine Seltenheit vollständig gesammelt, kommt die nächsthäufigere, dann die nächstseltenere (dort springt „gewöhnlich“ direkt zu „legendär“ – mit Kisten für Coins wäre das ein billiger Weg zu legendären Teilen).
  Acht Regel-Prüfungen und eine im Ablauf-Test – nur in der Nachbildung.
- Sammler-Stufen (R-1.1): Unter der Sammlung steht die nächste Belohnung fürs Sammeln. Fünf Stufen, jede genau einmal und der Reihe nach: 10 % der Skins aus Kisten → Blechkiste, 25 % → Große Kiste, 50 % und 75 % → je eine Mega-Kiste, 100 % → Titan-Kiste (`F.SAMMLER`, `F.sammlung`, `F.sammlerStufe` in `src/shared/Fortschritt.luau`; Abholen über `AKTION.sammler` in `src/server/Spielstand.luau`, gemerkt im Spielstand-Feld `sm`). Eine abholbare Stufe zählt in der Marke am Reiter „Kisten“ mit.
- Leistung, Funde des Prüfers: Waffe in der Hand der anderen Roboter ohne Kleinteile (5–9 statt 18–46 Teile), kein bewegtes Licht mehr an jedem Roboter, Humanoid-Zustände Klettern/Schwimmen/Sitzen/Umfallen aus; vier Mündungslichter reihum statt eines neuen je Schuss, weniger Splitter und Trümmer auf Mittel/Niedrig, Raketen- und Explosionslicht begrenzt, ferne Schüsse fallen ab 16 gleichzeitigen Tönen weg; der Übersetzer beobachtet nur noch Menü und Lobby statt jedes neue Bauteil der Welt; Anzeigen (Waffe, Hinweis, Zustand, Fadenkreuz) werden nur noch bei Änderung gesetzt – auf Englisch wurde vorher in manchen Lagen jedes Bild zweimal übersetzt; Wegsuche der Bots nutzt ein Feld 1,5 s und zwei Felder weit mit; Geschütztürme suchen in der Schusspause keine Ziele.
- Menü-Knöpfe nehmen nach einem Tipp 0,3 s lang keinen zweiten an (Schutz gegen doppelte Käufe).
- Waffen mit mehr Kleinteilen (Mündungszinken, Statuslicht, Sicherung, Wangenauflage, Trageöse, Fernrohr mit Türmchen, Glocke und Okular); beim Zielen durchs Fernrohr verschwindet die Waffe aus dem Bild
- Scharfschützen atmen beim Zielen leicht (Ducken beruhigt), Abschussliste, Meldungen und Punktetafel haben die Glas-Randlinie
- Anzeige in Glasoptik (Verlauf und feine Randlinie): Leben mit Herz und Vierteln, Munitionskarte mit Nachladebalken, obere Leiste, Knöpfe, Menü
- Abstimmung über Spielart und Karte zwischen den Matches, Punktetafel, Ergebnis mit XP und Coins
- Speichern des Fortschritts bei Roblox

- **Aussehen (seit R-0.7):** Hüte (alle 27, im Reiter „Skins“ mit Coins zu kaufen, Preise wie im Browser-Spiel; Bots tragen manchmal einen),
  mehr Einzelteile an Roboter und Waffen (Hals, Brustlicht, Tornister mit Düsen, Kimme und Korn, Zielfernrohr-Linse …),
  Licht und Stimmung je Kartenwelt (Tageszeit, Farbstich, Leuchten, Sonnenstrahlen, Schnee/Funken/Blüten/Staub in der Luft),
  Zierde auf den Karten (Bodenfugen, Mauerkrone, Eckpfeiler mit Licht, Kistendeckel; was mehr als 0,6 Studs vorsteht, hält seit R-3.3 auf),
  Effekte (Mündungsblitz mit Licht, Splitter am Einschlag, Leuchtring und Lichtblitz bei einer Zerstörung).
  Blender-Modelle werden benutzt, sobald sie im Ordner `Modelle` liegen (Anleitung oben).
- **Wandschmuck (seit R-0.9, neu in R-1.3):** Platten, Fugen, Rohre, Gesims und Leuchtlinien baut `WD.wandseite` in `src/server/Weltding.luau`. Alles ist Zierde ohne Kollision.
- **Größere Karten und Kulisse (seit R-1.0):** Alle Karten außer dem Raketenfeld sind größer (die 14 normalen und die Atomsiedlung 1,45-mal, die fünf großen 1,3-mal in jede Richtung;
  `Ku.vergroessern` in `src/server/Kulisse.luau` schiebt zusammenhängende Wandgruppen auseinander und füllt die neue Fläche mit gespiegelter Deckung).
  Neue feste Deckung: Kisten, Fässer, Betonsperren und Container (Zahl nach Fläche; Bauteile mit 7. Eintrag im Kartenplan, Form in `Ku.form`).
  Neue Zierde (seit R-3.3 hält auch sie auf, siehe `Huelle.luau`): Boden (Warnstreifen, Flecken, Gullys, Risse; in der Mitte liegt seit R-3.3 eine gesprühte Bestie), Rohre und Wandlampen bzw. Fackeln und Fahnen,
  Gelände und Landschaft hinter den Mauern je Welt (Hochhäuser mit Fensterbändern und roten Warnlichtern, Mondkuppeln, Containerstapel und Kräne, Pyramiden, Eisberge, Vulkane, Kirschbäume, Kristalle),
  Lichthöfe (`Ku.hof`) um alle Leuchtteile und stärkeres Leuchten (Bloom-Werte ×1,6 + 0,2, Größe 40, Schwelle 0,9).
  Roboter runder: Kuppelkopf, Kugel-Schultern, liegender Rucksack-Zylinder (die Trefferzone „Head“ bleibt der alte Klotz, unsichtbar).
  Gesehen nur in der Nachbildung in Blender, **nicht in Roblox Studio** – wie stark das Leuchten dort wirkt und wie flüssig Karten mit 1.000 bis 3.600 Bauteilen laufen, ist ungeprüft.
- **Ton und Sprache (seit R-0.8):** 35 Geräusche aus dem Browser-Spiel als Dateien zum Hochladen (jede Waffenart mit eigenem Schuss, Treffer, Kopftreffer,
  Abschuss, eigene Zerstörung, Schaden, Explosion, Raketeneinschlag, Nachladen, Sieg, Niederlage, Start, Kiste, Level …) – bis sie hochgeladen sind,
  Ersatztöne. Neu zu hören: Schaden, Abschuss, Start des Matches, Sieg/Niederlage, Sprung und Landung, fertig geladen, Raketen-Alarm, Level-Aufstieg.
  Sprachen: zuerst Deutsch und Englisch, seit R-3.3 22 (siehe „Sprachen“), umschaltbar im Menü, gespeichert.

## Was (noch) fehlt

- Im Raketenkrieg: Robo-Kapsel, weitere Team-Größen; in Klassik die sechs Fähigkeiten mit fliegenden Kugeln
- Vom Fortschritt: die Liga. In Kisten gibt es nur Roboter-Skins, Hüte, Auren und Schussfarben; 8 der 100 Pass-Belohnungen, die im Browser-Spiel ein Waffenskin oder eine Spur sind, geben hier 2.000 Coins (im Pass+ 700).
  Aufgaben mit „Bots auf Schwer“ gibt es nicht (die Bots haben hier keine wählbare Stärke); dafür rückt die nächste Aufgabe derselben Stufe nach.
- Die Blender-Modelle sind nicht in der Spieldatei: Sie müssen in Roblox Studio von Hand eingefügt werden (Anleitung oben).
  Karten, Kisten und Raketen gibt es nicht als Modell. Nur die eingebauten Hüte bewegen sich,
  ein Hut aus Blender steht still.
- **Berge hinter den Mauern (Fehler behoben, R-1.0):** Die Bergrücken waren zuerst falsch gedreht (wie ein schräger Speer statt als Dreieck im Boden) und konnten ins Feld ragen.
  Jetzt liegen sie parallel zur nächsten Mauer, rücken um ihre Höhe nach außen, und eine Prüfung im Ablauf-Test stellt sicher, dass kein Fuß ins Spielfeld reicht (353 Berge auf allen Karten).
  Außerdem: Kisten-Animation mit gesperrter Maus bedienbar (Modal-Knopf), schließt mit dem Menü; die Gewinn-Karten wachsen in einer eigenen Zelle auf.
- **Fehler aus der Durchsicht behoben (R-1.0):** Wer mitten in ein Match kommt, bekommt seine Waffe jetzt erneut geschickt (vorher konnte er bis zum ersten Tod nicht schießen);
  das Menü wird nicht mehr jede Sekunde neu gebaut (Restzeit, Schrott und Punkte ändern sich an Ort und Stelle) – vorher gingen im Pausenmenü und in den Shops Klicks verloren;
  Speichern beim Abschalten läuft für alle Spieler gleichzeitig; ohne Studio-API-Zugriff wird nicht dreimal gewartet; die unsichtbaren „Maus frei“-Knöpfe sind für Controller nicht wählbar.
  Kopfschüsse zählen nur, wenn der Treffpunkt auch in Kopfhöhe liegt (der Server glaubt dem Spieler nicht mehr blind „Kopf“).
  Außerdem: der Funkturm-Kreis liegt flach statt senkrecht, Abfangen zählt nur einmal, die Schildkugel verschwindet mit dem Kern, Weste und Helm bleiben beim Waffenkauf im Zombie-Modus,
  und Treffer auf Kern oder Bauwerke zählen nur, wenn der Treffpunkt am Teil liegt.
  Handy und Controller: im Zombie-Modus gibt es den Knopf „SHOP“ (Waffen kaufen), nach dem Tod wird Ducken zurückgesetzt und eine Meldung „ZERSTÖRT“ gezeigt, Steuerkreuz hoch öffnet das Menü nicht mehr doppelt,
  das Pausenmenü zeigt die Steuerung (Handy- oder Tastenfassung); der Server nimmt „stand“-Anfragen höchstens alle 0,5 s an und lässt Schüsse etwas enger getaktet zu (Spielraum 0,6 statt 0,8).
  Abschuss-Meldungen erkennen „ich“ jetzt an der Spieler-Nummer statt am Anzeigenamen (zwei gleiche Namen gaben vorher falsche Töne und Meldungen);
  die Kisten-Animation passt ihre Karten auf kleinen Bildschirmen an (Handy quer 640×360: zwei Spalten, kleinere Karten, „Weiter“ bleibt im Bild); das Menü sitzt etwas tiefer, damit die Roblox-Symbole oben links den Titel nicht überdecken;
  der Server nimmt von jedem Spieler höchstens 20 Menü-Aktionen je Sekunde an (Vorrat 40) – Schutz gegen Anfrage-Fluten.
  Aus der Prüfung der Spielstand-Regeln (40.000 zufällige Anfragen in der Nachbildung ergaben keinen Gratis-Gewinn): Den Sieger eines Matches erkennt der Server an der Figur-Nummer statt am Namen
  (vorher konnte ein Spieler, der wie ein Bot heißt, dessen Sieg gutgeschrieben bekommen); beschädigte Spielstände (Text oder NaN statt Zahlen, fremder Skin) werden beim Laden bereinigt;
  ein Fehler bei der Abrechnung eines Spielers zieht die anderen nicht mehr mit; eine fehlerhafte Aktion verhindert nicht mehr die Antwort; Speichern wird bis zu dreimal versucht;
  der Pass-Booster ist auf der höchsten Stufe nicht mehr kaufbar. Hinweise nennen je nach Eingabe E, Y (Controller) oder den Knopf NUTZEN/BASIS.
  Im Ablauf-Test mit der Nachbildung geprüft, nicht in Roblox.
- **Waffen mit mehr Einzelheiten (seit R-1.0, nur die Klotz-Fassung ohne Blender-Modell):** gerundetes Dach, Schiene mit Zähnen, Auswurföffnung, Spannhebel, Laufmantel mit Ringen
  (lange Läufe), Schlittenrillen (Pistolen), Griffrillen, Abzug, Magazinfuß, Kolbenkappe. Mündung und Maße bleiben gleich. In der Blender-Näherung angesehen, nicht in Roblox.
- **Kisten-Animation (seit R-1.0):** Beim Öffnen wackelt eine gezeichnete Kiste, blitzt weiß auf, der Deckel fliegt hoch und die Gewinne poppen als Karten auf
  (Rahmen nach Seltenheit; „Weiter“ schließt, Tippen überspringt). Im Ablauf-Test mit schnellerer Zeit geprüft (Karten gleich Zahl der Gewinne, „Weiter“, Überspringen);
  wie die Bewegung in Roblox aussieht, ist nicht gesehen. Für den Test lässt sich die Startpause vor dem ersten Match über das Attribut `PauseStart` des Workspace dehnen
  (Standard 8 s) – der Ablauf-Test setzte sie vorher zu knapp und schlug gelegentlich fehl.
- Zombie-Stöhnen fehlt. Die Lautstärken der Töne sind nur gemessen, nicht mit Ohren abgestimmt.
- Sprachen: Fehlermeldungen für Entwickler (Ausgabe-Fenster, `[Blechduell] …`) bleiben deutsch. Kommt ein neuer Text ins Spiel, muss er in allen Sprachen nachgetragen werden;
  bis dahin steht er dort auf Englisch da. Wie Arabisch (von rechts nach links), Thai, Hindi und die Weltkugel in Roblox aussehen, ist nicht gesehen.
- Admin-Menü (mit Absicht nicht übernommen)
- Zusammenspiel mit der Browser-Fassung gibt es nicht: Roblox-Spiele können nur mit Roblox-Spielern spielen.
- **Durchsicht Laufzeit (Figurengröße):** Hüfthöhe (Ducken) und Waffen-Platz richten sich jetzt nach dem Größenfaktor der Figur (Klassik-Fähigkeiten); Raketen, die senkrecht starten, drehen sich nicht mehr unsauber. Nur in der Nachbildung geprüft, nicht in Roblox.
- **Ladefehler:** Klappt das Laden des Spielstands nicht (Dienst gestört, Studio ohne API-Zugriff), spielt man weiter, es wird nichts gespeichert (kein Überschreiben) und eine Meldung weist darauf hin.
- **Durchsicht Handy-Oberfläche:** Munition/Waffenname rücken links von der Knopfspalte (MENÜ/BASIS), Meldungen sind nie breiter als der Bildschirm, die Oberzeile kürzt zu lange Texte. Seit R-3.3 behoben: Abschussliste am kleinen Handy, Texte in der Mitte unten, Aussparung und runde Ecken (`Vollbild.luau`), rundes Zielfernrohr. Gerechnet und im Geräte-Simulator von Studio gesehen, nicht auf echten Handys.
- **Spielstand mit Sitzungssperre (20.12.):** Beim Laden trägt sich der Server in den Spielstand ein (`sitz` = Server-Kennung und Zeit, `UpdateAsync`), jedes Speichern frischt das auf, beim Verlassen wird es gelöscht.
  Hält noch ein anderer Server den Stand (jemand wechselt in Sekunden den Server), wartet das Laden bis zu sechsmal 3 s auf dessen letztes Speichern; ein Eintrag älter als 5 Minuten (abgestürzter Server) sperrt nicht.
  Ein Server, der die Sperre verloren hat, überschreibt nichts mehr. Zahlen in `Spielstand.SPERRE`.
  Dazu eine Sitzungsnummer (`sn`, zählt bei jedem Laden hoch): Gespeichert wird nur, solange die Nummer im Speicher noch die eigene ist – das schützt auch, wenn der Eintrag schon wieder frei ist.
  Nach dem Speichern zum Abschied schreibt für diese Sitzung nichts mehr; beim Schließen wartet der Server auch auf Speichervorgänge, die schon laufen (der letzte Spieler ist eben gegangen).
  Verliert ein Server den Stand oder klappt das Speichern dreimal nicht, bekommt der Spieler eine Meldung. Sieben Prüfungen im Ablauf-Test – nur in der Nachbildung, nicht mit dem echten Roblox-Speicher.
- **Ablauf-Test wiederholbar (20.12.):** `tests/spiel.sh` nennt in der ersten Zeile den Startwert des Zufalls; `SAAT=<Wert> sh tests/spiel.sh` spielt genau denselben Lauf noch einmal (Zeit und Zufall sind nachgestellt).
  Je Match steht eine Zeile „Messung“ im Protokoll (neue Teile und Nachrichten je Minute) – nur zur Auskunft, keine Prüfung.
- **Bekannte Grenzen (aus der Durchsicht, nicht behoben):** Der Server glaubt dem Spieler Position, Lauftempo und Zielrichtung (kein Schutz gegen Zielhilfen oder Teleport; Schüsse prüfen nur Takt, Reichweite und Kopfhöhe).
  Die Schrottpresse ohne Besitzer und Treffer-Meldungen an weit entfernte Turm-Besitzer sind nicht geprüft.
- **Zweite unabhängige Durchsicht (20.12., Bots, Töne, Sammlung):** ein ernster Fund, fünf kleine. Ernst: Im Raketenkrieg blieben Bots mit einem Vorhaben mitten auf dem Weg stehen – die Abfrage
  „am Ziel“ maß den Abstand zum nächsten Abzweig statt zum Ziel (ein Fehler aus derselben Sitzung, 55 Fälle in 8 Läufen; jetzt 0). Der Hänge-Zähler sah das nicht, weil er nur Bots zählt,
  die laufen wollen; neu ist die Prüfung „Bots bleiben nicht grundlos stehen“. Klein: Nach dem Wiederkommen nimmt ein Bot nichts vom alten Gefecht mit; das Nachlaufen zählt ab dem Wiedersehen;
  im dichten Gefecht (16 Töne zugleich) bleiben nahe Schüsse hörbar, erst ab etwa 80 Studs fallen sie weg; kein Bild-Ruck für Explosionen außer Hörweite. Geprüft und ohne Befund: Startpunkte
  je Team-Seite (0 von 2.400 fallen auf den Notpunkt in der Kartenmitte). Bewusst so gelassen: Explosionen jenseits der Hörweite sind still (Raketeneinschläge im Raketenkrieg meldet weiter ein eigener Ton).
- **Dritte unabhängige Durchsicht (20.12., Einschlag, Startschutz, Abschuss-Hinweis, Bots):** kein schwerer Fund, drei mittlere, zehn kleine – elf behoben:
  Der Einschlag-Ton fiel genau im Gefecht weg (kurze Töne zählten 4 s lang als „läuft“; jetzt 0,6 s, der Einschlag hat eine eigene Drossel von acht je Sekunde und klingt nicht bei Treffern auf einen selbst).
  Bots mit einem Vorhaben, dessen Ziel in einem Hindernis steckt, liefen davor hin und her (an der Werkbank 15 von 18 Fällen, jetzt 0; `Karten.endpunkt`).
  „Geschützt“ gibt es nur noch bei Kugeln (nicht bei Explosionen und Kettenblitz) und je Schütze. Der Abschuss-Hinweis steht in einer Zeile (die zweite lag am Banner), kippt nicht mehr auf den
  allgemeinen Text und zeigt im Blitz gleich „1“. Bots: Wegpunkt und Nachlaufen werden beim Wiederkommen und beim Tod des Gegners geleert, Nachlaufen gilt nur für denselben Gegner.
  Nicht geändert: Text des Hinweises wird je Bild neu gesetzt (höchstens 12 s lang, kein Speicherproblem).
  Folgefehler derselben Runde, vor dem Speichern gefunden (8 Läufe, einer rot): Ein Verteidiger im Raketenkrieg blieb für immer stehen, wenn sein Wachpunkt in einem Hindernis lag –
  er „kam“ am Feld davor an, sein Plan wartete aber auf weniger als 6 Studs Abstand. Jetzt liegt jeder Wachpunkt (und jeder Punkt am Funkturm) auf einem freien Feld des Wegenetzes,
  und der Verteidiger hält dort 1,5 bis 4 s Wache, statt schon 6 Studs davor zum nächsten Punkt zu rennen (`Raketen.luau`, Prüfung „Wachpunkte der Verteidiger“).
- **Vierte unabhängige Durchsicht (20.12., Wachpunkte, Blick auf den Gegner, Rache):** kein schwerer Fund, ein mittlerer, neun kleine – neun behoben:
  Der Blick auf den Gegner kam auch bei Turm, Mine, Brandfeld, Gift und Granate – die Kamera schaute dann dorthin, wo der Besitzer gerade lief. Jetzt gibt es ihn nur bei einem gezielten
  Treffer (Kugel, Volltreffer einer Explosivwaffe, Hieb eines Zombies), und der Ort geht als eigene Meldung `blick` nur an den Zerstörten (vorher stand er im Abschuss-Ereignis an alle).
  Die Kamera tastet nur noch gegen die Karte (ein Roboter im Bild schob sie hin und her). „Geschützt“ erscheint wieder beim Volltreffer mit einer Explosivwaffe (`K.explosion(…, direkt)`).
  Bots laufen nicht mehr zur letzten Stelle eines Gegners, der nach dem Abreißen der Sicht gefallen ist. Verteidiger: Die 12-s-Frist endet mit der Ankunft. Funkturm: Punkte werden erst ab 0,9 des
  Kreises verworfen (das Einrasten aufs Feld machte sie sonst gleich wieder ungültig), und die Bots bleiben am Punkt 1 bis 3 s stehen. Rache gilt nur im selben Match und wird im Blitz nicht
  von Kopfgeld oder Serie verbraucht. Ein unhörbarer Einschlag am Rand der Hörweite verbraucht den Takt nicht mehr.
  Nicht geändert: Der einzeilige Hinweis nach dem Abschuss kann auf sehr schmalen Handys über den Rand reichen (nur Klassik mit langem Namen und Kopfschuss).
- **Fünfte unabhängige Durchsicht (20.12., Vorlage, wenig Leben, Blick, Bots):** kein schwerer Fund, zwei mittlere, sieben kleine – sieben behoben:
  „VORLAGE“ kam auch, wenn der Gegner ohne fremdes Zutun fiel (Absturz, Figur weg) – jetzt nur, wenn ihn wirklich ein anderer erledigt. Der Richtungsstrich beim Treffer verriet bei Turm,
  Mine, Granate, Brandfeld und Gift, wo der Besitzer steht: Jetzt zeigt er auf Turm, Explosion oder Feuer, bei Gift auf nichts (`quelle` in `K.schaden`, `fremd` in `K.explosion`).
  Sprenggeschosse in Klassik: Erledigt die Sprengwirkung des eigenen Volltreffers den Gegner, schaut dessen Kamera jetzt auf den Schützen (`gezielt`, löst keine Fähigkeit doppelt aus).
  Bots vergessen einen gefallenen Gegner auch dann, wenn sie gerade einen anderen im Blick haben, und laufen nicht mehr zu seiner letzten Stelle. Die Lebensanzeige rechnet nicht mehr in
  jedem Bild neu, solange man zerstört ist. Kommentare zu `fx` und `nah` berichtigt. Nicht geändert: Wer nur den Treffer landet, der den Phönix auslöst, bekommt keine Vorlage; ist der
  Besitzer eines Turms gegangen, zählt dessen Treffer für einen Teamkollegen; Funkturm-Bots würfeln auf langem Anmarsch alle 12 s einen neuen Punkt im selben Ring (kleiner Schlenker).
- **Sechste unabhängige Durchsicht (20.12., Runden 16–18, drei Prüfer mit je einem Gegenprüfer):** kein schwerer Fund. Behoben: Klassik zeigte oben „Welle N“ statt der Rundenzeit
  (alter Fehler); beim Raketeneinschlag zeigte der Richtungsstrich auf den Spieler, der die Rakete gestartet hat (jetzt zum Einschlag); Abschüsse nach dem eigenen Tod (Mine, Turm,
  Letzter Knall) zählten in die Serie des nächsten Lebens; Bots liefen manchmal doch noch zu einer älteren Stelle eines gefallenen Gegners (der Wegpunkt wird jetzt immer neu gewählt). Kettenblitz: Der Strich zeigte
  auf den Schützen – jetzt auf den ersten Getroffenen, von dem der Blitz überspringt (`K.kette`).
  Nicht geändert: Das Banner hat nur einen Platz – „NOCH 1 MINUTE“, „SERIE“ oder „RACHE“ können von einer Meldung im selben Augenblick überdeckt werden, bei offenem Menü ist es
  nicht zu sehen. Mit hochgeladenen Tönen gibt es keine Tonhöhen-Unterschiede (Ansage = Tick, Serie = Abschuss), `tempo` wirkt nur auf Ersatztöne. Der Server schickt den Stand
  etwa alle 1,0–1,07 s; springt die Uhr dabei eine Sekunde, fehlt ein Tick. Wer mit Turm, Mine
  oder Granate trifft, sieht die Schadenszahl am Ort des Getroffenen auch durch Wände (schon vorher so).
- **Siebte unabhängige Durchsicht (20.12., Runden 19–20, zwei Prüfer mit je einem Gegenprüfer):** Server ohne Fund. Ein kleiner Fund in den Prüfungen:
  Die Prüfung zur Klassik-Uhr schickte am Ende statt des echten Stands den zuletzt gestellten noch einmal – behoben, die Prüfung kontrolliert das jetzt selbst.
- **Achte unabhängige Durchsicht (20.12., Runden 22–23, drei Prüfer mit je einem Gegenprüfer):** sechs Funde, fünf bestätigt, alle behoben (Runde 24):
  Flucht aus dem Brandfeld konnte an einer Mauer oder kurz vor dem Fluchtpunkt nicht enden (mittel); große Figuren schnitten mit der neuen Lücken-Ausnahme
  Mauerecken (klein); die Brandfeld-Prüfung sah wegen echter Schrotthaufen den Wachpunkt gar nicht (mittel), prüfte den schon gewählten Haufen nie (klein) und
  konnte selten rot werden (klein). Nicht bestätigt, weil schon vorher so: Der Weg zum nächsten Wachpunkt führte bei brennender Basis quer durchs Feuer –
  trotzdem behoben (Verteidiger warten draußen).
- **Bot pendelte dicht an einer Mauer (20.12., behoben in Runde 25):** Im Raketenfeld bei 31/-106 (zwischen Mauer und Kiste, 1 Fall in 32 Ablauf-Läufen,
  an der Werkbank mit dem Stand von Runde 24 sofort nachgestellt) stand ein Bot 0,01 Studs vor einer Mauer – so nah darf er (halbe Breite 1,3). Für den Weg
  (`Karten.wegpunkt`) galt aber schon sein eigener Standort als „Linie blockiert“ (Körperbreite mit 1,35 gerechnet): Er bekam nur die Mitte des freien Felds
  daneben als Ziel (1 Stud), lief darüber hinaus ins gesperrte Feld auf der anderen Seite und von dort zurück. Jetzt zählt in `K.geradeFrei` mit `schrumpf`
  der jetzige Abstand, wenn der Läufer schon näher dran steht: Die Linie ist frei, solange sie ihm nicht noch näher kommt (nur für Roboter in normaler Größe).
  Werkbank-Prüfung 5: von Startorten 1,31–1,35 Studs vor Mauern auf allen 20 Karten bekam der Bot vorher in 70 von 114 Fällen ein Ziel näher als 1,6 Studs,
  jetzt in 3 (mit anderen Startwerten 6 von 186–236); dazu 33 echte Bots auf 4 Karten (vorher hing 1, die Stelle 31/-106; jetzt 0).
- **Verteidiger pendelten am Rand eines Brandfelds (20.12., behoben in den Runden 23 und 24):** Traf eine Inferno-Rakete die Basis, floh ein Bot nur bis
  2,5 Studs vor den Rand des Feuers. Danach zeigte sein Plan wieder zum Wachpunkt (oft mitten im Feuer), einen Schritt später wieder hinaus – bis zu 10 s auf
  der Stelle (Raketenfeld, Basis bei -167/-97, gefunden mit einer Spur, die den Grund jedes Plans mitschreibt: „Feuer“ und „Wache“ im Wechsel). Jetzt:
  Er flieht bis 6 Studs vor den Rand, aber höchstens 1,5 s länger als nötig (`b.flucht`, `b.fluchtBis` – ohne Frist stand er an einer Mauer oder kurz vor
  dem Fluchtpunkt, bis das Feuer aus war). Brennt die eigene Basis, wartet ein Verteidiger in ihrer Nähe (37,5 Studs) draußen, bis es aus ist – jeder neue
  Wachpunkt lag sonst auf einem schmalen Ring ums Feuer, und der gerade Weg dorthin führte oft quer hindurch. Schrotthaufen im Feuer gelten nicht, auch kein
  schon gewählter (`RK.imFeuer`). Weiter weg würfelt er Wachpunkte mit 4 Studs Abstand zum Feuer; findet er keinen, wartet er, wo er steht.
  Drei Prüfungen im Ablauf-Test („Brandfeld: …“, mit nachgebautem Bot; echte Schrotthaufen kommen solange beiseite). Gegenproben: Stand von Runde 23
  „flieht noch“ nach 1,6 s und 5 Schritte im Feuer; ohne den Schrott-Teil gehen beide Haufen-Fälle ins Feuer; neu überall 0.
  Nicht gelöst: Führt der Weg zu einem anderen Ziel (Schrott, Eindringling, Angriff) mitten durchs Feuer, läuft der Bot hinein und flieht wieder (der Weg kennt kein Feuer).
- **Bot pendelte in schmalen Lücken (20.12., behoben):** Im Raketenfeld bei 176/42 blieb in 5 von rund 240 Ablauf-Läufen ein Bot hängen. Ursache im Weg
  (`Karten.wegpunkt`): Er stand in einem gesperrten Feld am Rand einer Mauer (dort darf er stehen – gesperrt ist mit Luft). Von dort schnitt jede Linie den Rand,
  in dem er stand, also bekam er nur die Mitte des freien Felds daneben als Ziel, gut 1 Stud weit. Er läuft aber 2 Studs je Denkschritt, schoss darüber hinaus ins
  gesperrte Feld gegenüber, und von dort ging es genauso zurück. Jetzt schaut er aus einem gesperrten Feld vom freien Feld daneben aus weiter – ein Punkt weiter
  vorn gilt aber nur, wenn die Linie von seinem eigenen Ort aus mit Körperbreite frei ist (`K.geradeFrei(a, b, schrumpf)`). Ohne diese Bedingung liefen Läufer
  an Mauerecken entlang (an der Werkbank 1.075 Anstöße statt 0–2, im Ablauf-Test schlug der Schummel-Schutz an). Werkbank-Prüfung 3 sucht solche Lücken auf vier
  Karten (26 Stellen plus 176/42): vorher hingen 3 von 28, jetzt 0. Werkbank-Prüfung 4 schickt 300 Läufer aus gesperrten Feldern am Mauerrand los. Die Ausnahme „nur Körperbreite“ gilt nur für Roboter in normaler Größe: Wer größer ist (Zombie-Koloss, in Klassik mit der Fähigkeit „Koloss“), bekommt seine halbe Breite mit (`K.wegpunkt(f, von, halb)`, aus `Kampf.wegZu`) – sonst schnitt der Koloss Mauerecken (Prüfung 4 zählt das: Stand von Runde 23 135 von 300, jetzt 0 – geprüft ist nur der geplante Weg; die Nachbildung behandelt jede Figur beim Anstoßen wie einen normalen Roboter).
- **Schlussminute (20.12.):** Fällt die Uhr des Matches unter 1:00, steht einmal „NOCH 1 MINUTE“ im Banner (mit Ton); in den letzten 10 Sekunden tickt es einmal je Sekunde und die Uhr
  oben wird rot (`G.schluss` in `Gui.luau`, aufgerufen in `Main.client.luau`). Nicht bei Zombies (keine Uhr). In Klassik zeigt die Uhr oben die Zeit der Runde (bis 20.12. stand dort
  fälschlich „Welle 1“, weil `ohneUhr` auch für Klassik galt); sie wird in den letzten 10 Sekunden der Runde rot, ohne Banner und ohne Ticken.
- **Serien außerhalb von Blitz (20.12.):** Nach 3, 5, 8 und 12 Abschüssen ohne eigenen Tod steht „SERIE ×N – <Name> zerstört“ im Banner, der Abschuss-Ton klingt etwas heller. Wer einen
  Gegner erwischt, der selbst mindestens 3 in Folge hatte, liest „SERIE BEENDET – <Name> zerstört“ (das Abschuss-Ereignis trägt dafür `ende`). Rache geht vor, Zombies zählen nicht,
  Blitz behält seine eigenen Meldungen. Keine Punkte, keine Coins.
- **Vorlage (20.12.):** Der Server merkt sich je Kämpfer, welcher Spieler ihn wann zuletzt getroffen hat (`helfer`, wird beim Aufstellen und beim Tod geleert). Fällt er durch jemand anderen,
  bekommt jeder Spieler mit einem Treffer in den letzten 6 s die Meldung `vorlage`: „VORLAGE – <Name> zerstört“ im Banner und ein leiser Ton. Keine Punkte, keine Coins, nicht bei Zombies.
- **Wenig Leben (20.12.):** Bei einem Viertel der Lebenspunkte oder weniger pulsiert das ganze Bild leicht rot (`knappBild` in `Gui.luau`, Durchsicht 0,93 ↔ 0,84 im Takt von 0,55 s),
  bis man wieder mehr hat, zerstört ist oder das Match endet. Kein Ton. Ob die Stärke passt, zeigt nur Roblox (Frage 27 in `ANSEHEN.md`).
- **Bau-Ton im Raketenkrieg (20.12.):** Steht ein Bauwerk, klingt `rk_bau` – für den Käufer immer, für alle anderen von der Stelle des Bauwerks (bis 150 Studs). Ereignis `rkBau`.
- **Werkbank (20.12.):** `sh tests/werkbank.sh` stellt einzelne Bots auf eine leere Karte und antwortet in einer Sekunde (der Ablauf-Test braucht Minuten). Fünf Prüfungen: Ziel im Hindernis (kein Zappeln),
  freies Ziel hinter Hindernissen (kommt an – findet auch den Steh-Fehler vom selben Tag), Lücke von einem Feld (kein Pendeln), Läufer aus gesperrten Feldern (kommen an, stoßen kaum an; beide seit Runde 22), Bot dicht an einer Mauer (seit Runde 25); alle zusammen rund 30 s. `tools/pruefen.sh` lässt sie mitlaufen.
- **Nach dem eigenen Abschuss (20.12.):** Statt nur „ZERSTÖRT – gleich geht es weiter“ steht da, wer es war und wann es weitergeht: „ZERSTÖRT von <Name> · Kopfschuss – weiter in 3“ (eine Zeile).
  Die Sekunden kommen vom Server (`Kampf.wiederSek`, dieselbe Zahl steuert das Wiederkommen: 3 s, Blitz 1,1 s, Raketenkrieg 5 s); bei Zombies und in Klassik steht „weiter mit der nächsten Welle/Runde“.
  Endet das Match währenddessen, verschwindet der Hinweis. Prüfzugang: `Gui.totText`.
- **Rache (20.12.):** Der Client merkt sich, wer einen zuletzt zerstört hat (Spieler an der Kennung, Bots am Namen, höchstens 2 Minuten; `Gui.racheMerken`). Erwischt man genau den als Nächstes,
  steht „RACHE – <Name> zerstört“ in Rot-Orange im Banner und der Abschuss-Ton klingt ein Viertel höher (`Gui.racheNehmen`, gilt genau einmal). Im Blitz gehen Kopfgeld- und Serien-Meldung vor.
  Es gibt dafür keine Coins – nur die Meldung.
- **Blick auf den Gegner (20.12.):** Solange man zerstört ist, steht die Kamera 11 Studs hinter und 6 über dem Wrack und schaut auf den, der einen erwischt hat (`totKamera` in `Main.client.luau`;
  der Server schickt dessen Ort als Meldung `blick` nur an den Zerstörten und nur bei einem gezielten Treffer). Steht ein Teil der Karte zwischen Wrack und Kamera, rückt sie davor (Tasten mit einem Strahl).
  Es endet mit der neuen Figur, mit dem Matchende oder nach der Wartezeit plus 0,5 s; stand der Gegner direkt auf einem (unter 2 Studs), kreist die Kamera wie bisher über der Karte.
  In der Nachbildung gibt es für den Strahl keine Wände – ob die Kamera in engen Gängen gut steht, zeigt nur Roblox (Frage 24 in `ANSEHEN.md`).
- **Treffer am Startschutz (20.12.):** Wer einen frisch gestarteten Gegner trifft, sieht über ihm „Geschützt“ und hört den Ton `schild` (nur bei Kugeln, höchstens zweimal je Sekunde, nur der Schütze).
  Zerspringt das Schild der Fähigkeit „Schild“, klingt derselbe Ton von dieser Stelle (bis 100 Studs, `W.SCHILD_WEIT`). Die Meldung „wort“ darf nur diesen einen Ton auslösen.
- **Einschläge hören (20.12.):** Schlägt die Kugel eines anderen näher als 40 Studs ein, klingt dort der Ton `einschlag` (höchstens einer je Schuss und acht je Sekunde, auch bei Schalldämpfer; `W.EINSCHLAG_WEIT`).
- **Fehler beim Denken der Bots fallen auf (20.12.):** Das Spiel fängt einen Fehler im Denkschritt einer Figur ab und meldet ihn als Warnung. Der Ablauf-Test hat jetzt die Prüfung
  „Bots und Zombies denken im ganzen Ablauf ohne Laufzeitfehler“ – vorher blieb so eine Warnung in einem grünen Lauf unbemerkt (so geschehen: ein Fehler aus der Bot-Runde, in 7 von 32 Läufen je einmal).
- **Töne mit Richtung (20.12.):** Schüsse und Explosionen der anderen hängen an einem Punkt in der Welt (`W.ton(name, tempo, laut, ort, weit)` in `src/client/Waffe.luau`; alle Punkte sitzen an einem
  unsichtbaren Klotz „TonAnker“ im Ordner `Effekte`). Roblox macht sie nach Entfernung leiser (gleichmäßig bis 140 Studs, Explosion 160, Raketeneinschlag 260) und legt sie aufs richtige Ohr.
  Eigene Töne bleiben ohne Ort. Je Waffe höchstens 8 Punkte. Fünf Prüfungen im Ablauf-Test – geprüft ist nur, dass der Ton an der richtigen Stelle hängt; wie es klingt, hört man nur in Roblox.
- **Bots bleiben seltener hängen (20.12.):** Vier Ursachen gefunden und behoben. (1) Abgeschlossene Ecken: Auf Großstadt und Neon-Distrikt gibt es Häuser ohne Tür – wer dort startete,
  fand nie heraus. `K.frei` in `src/server/Karten.luau` lässt nur noch Punkte im Hauptgebiet zu (größtes zusammenhängendes Stück freier Felder, `hauptgebiet`, `K.erreichbar`); das gilt für
  Startpunkte, Randpunkte, Streifziele und Schrotthaufen. Bots laufen auch keinem Gegner nach, zu dem kein Weg führt. (2) Sichtkante: Ein Bot macht im Kampf keinen Schritt, nach dem er den Gegner
  nicht mehr sähe, und läuft ihm 2 s nach, wenn die Sicht abreißt (`botDenken` in `src/server/Kampf.luau`). (3) Raketenkrieg: Ein ganz anderes Vorhaben gilt erst nach 1,2 s (außer Flucht aus dem Feuer),
  Gefahr an der Basis und der gewählte Schrotthaufen bleiben kurz gültig (`botPlan` in `src/server/Raketen.luau`). (4) Mit einem Vorhaben läuft der Bot bis ans Ziel – früher suchte er sich 5 Studs
  vor dem Schrotthaufen ein neues Streifziel und zappelte davor. Gemessen in der Nachbildung über je 8 Läufe: vorher 24 Hänge-Fälle in 17.704 Lauf-Sekunden, nach (1)–(3) 2 in 14.844, mit allen vier 1 in 12.946.
  Neue Prüfung „Kein Start- oder Randpunkt liegt in einer abgeschlossenen Ecke“ (8.000 Punkte auf 20 Karten; alter Stand: 1–3 abgeschnitten). Ob man als Spieler in diese Häuser hineinkommt
  (Fenster), ist nicht geprüft – Bots kommen nicht hinein. Mit `FEST_SPUR=1 sh tests/spiel.sh` schreibt der Test zu jedem hängenden Bot eine Spur (Ort, Richtung, Ziel) ins Protokoll.
- **Offene Hänger-Stellen (Stand 22.12., noch nicht untersucht):** Aus den Ablauf-Läufen, jeweils „Bot hängt fest“ an diesem Ort: Raketenfeld am Funkturm 7/-9 (3 Läufe – also ein echter Fehler),
  Raketenfeld an den Basen 180/87 und -177/-83, Raketenfeld -49/5, Neonkreuzung 72/39 (je 1 Lauf, alle mit älteren Ständen vom 20.12. – ob spätere Runden sie mit behoben haben, ist offen)
  23.12. (R-3.1, 8 Läufe, zusammen 3 Fälle in rund 53.000 Lauf-Sekunden, je 1 Lauf): Raketenfeld -180/-96 (nah an der alten Stelle -177/-83) und 14/-87, Dachgarten 67/29 (Team-Deathmatch, an einer Kiste).
  Älter: Kirschgarten -73/-55 (Team-Deathmatch, Startwert 22802 mit dem Stand nach Runde 25: 1 Fall in 1.168 Lauf-Sekunden, kein Hindernis in der Nähe gemeldet).
  Vorgehen: mit `FEST_SPUR=1` und dem Startwert nachstellen, dann an der Werkbank von jedem Ort der Spur aus starten (so gefunden: Runde 22 und 25).

## Was geprüft wurde – und was nicht

**Stand R-4.16.** `tools/pruefen.sh` lässt 99 Prüf-Reihen laufen. Neue Prüfungen laufen zur Probe auch am alten Stand oder mit eingebauten Fehlern – dort müssen sie rot werden.

| Reihe (`tests/…sh`) | Was sie prüft |
|---|---|
| `leistung` | feste Obergrenzen für alle 20 Karten, die Lobby und das Raketenfeld auf jeder Grafikstufe: Teile, Schattenwerfer, Lichter, Teilchen, Durchsichtiges, neue Dinge und Daten im laufenden Match |
| `leistungstest` | der Leistungstest im Besitzer-Menü: nur für den Besitzer, immer derselbe Weg, richtige Rechnung, sichtbare Tafel, danach alles wie vorher; kommt jemand dazu, geht dessen Match weiter |
| `rundenwechsel` | Klassik wechselt die Karte ohne Hänger, auch wenn vor der Entscheidung jemand seine Wahlzeit verstreichen lässt; am Matchstart kommen die Figuren nacheinander, von alten Karten bleibt nichts im Speicher |
| `hausboden` | In den begehbaren Häusern liegt nichts auf dem Fußboden, was nach draußen gehört (Bild der Kartenmitte, Pfützen, Zebrastreifen, Eisbrocken), und nichts flackert |
| `lauf` | Zahlen und Regeln aus Blechduell: XP, Preise, Belohnung, Fähigkeiten, Raketen |
| `spiel` | ganze Matches in allen Spielarten, Menüs, Handy, Controller, hängende Bots (3 bis 7 Minuten) |
| `spielstand` | Speichern, Nachladen, Doppelklick, kaputte Stände, Kaufen mit zu wenig Coins |
| `werkbank` | einzelne Bots, Zombies und Treffer auf einer leeren Karte, Schüsse durch Wände, Umweg unter dem Boden |
| `botleicht` | wie viel Schaden ein Bot je Minute macht, nach Können, nach gewählter Stärke und in Teams; Vergleich mit R-4.12 |
| `einstieg` | jeder Zombie erscheint in einem sichtbaren Loch, kommt heraus und läuft los; Trefferzonen klettern mit (mit Gegenprobe) |
| `bossdruck` | Trefferquote der Bosse, höchster Einzeltreffer, Ruhe nach einem Treffer, Grenze in 1,5 s |
| `passmonat` | Plan der Pass-Monate, Monatswechsel ohne Verlust und ohne Doppeltes, künftige Skins bleiben verborgen |
| `abschuss` | Ton, Glut und Ring beim eigenen Abschuss; Zombies im Dutzend; „Niedrig“ |
| `sprengung` | Löcher, Trichter und Trümmer: Grenzen, Form, Stützen, Häuser, Türme, Zombies nur Dellen, alles steht zur nächsten Runde wieder |
| `zuschauen` | nach dem Tod zwischen Spielern wechseln: Maus, Handy, Controller, nur das eigene Team |
| `basismenue` | Basis-Menü des Raketenkriegs: Empfehlungen, Kacheln, Kaufknopf, Handy, Controller, „Alle gegen alle“ |
| `portalmitte` | Wirbel und Figur in jedem Portal: Bewegung, Farben, Grenzen je Stufe |
| `hauptmenue`, `nachschlagen` | Hauptmenü der Lobby und die Seite mit allen Fähigkeiten: Plätze, Bilder, Handy, Controller |
| `rkknall` | Explosionen, Einschläge, Basis-Ende und ihre Töne: Ablauf, Grenzen, Aufräumen |
| `zmklang` | Laute der Zombies und Bosse: Vielfalt, Abstand, Obergrenze, keiner ohne Ursprung |
| `gesten` | alle Gesten: Ablauf, Gelenke, nichts steckt im Boden, Auswahlrad, Aufräumen |
| `arsenal` | jede Waffe füllt ihre Kachel, ist auf der Drehbühne nie abgeschnitten, hat ihr Licht und ihre Aufsätze |
| `raketen` | Raketenkrieg: Flug, Einschlag, Basen, Treffer hinter Wänden, Teile je Grafikstufe |
| `rkalle` | Raketenkrieg „Alle gegen alle“: acht Stellungen, eigener Schrott und Kern, Ziel nach Wahl, Punkte, neuer Kern nach 20 s; ganze Matches mit 1 Menschen + 7 Bots und mit 8 Bots, kein Bot hängt, kein Eigentreffer; mit Gegenproben |
| `regelneu` | Die neueren Einstellungen des Rundenmenüs wirken im Match: Waffenart, von selbst heilen, Raketenpreis, Wetter, Kernleben, Zombie-Tempo, Startpunkte, Preise, Strom |
| `rkende` | Ende des Raketenkriegs: wer während der Explosion geht oder kommt |
| `bosse` | Bosse der Zombies: Plan der Wellen, ehrliche Trefferflächen, jede Fähigkeit trifft nur in ihrer Warnfläche, Ausweichen, nie festhängen (alle Karten), Tod und Match-Ende mitten in einer Fähigkeit, zwei zugleich, Arme und Phasen des Haldentitans, Glut am Boden (`TEIL=1` bis `11`, schnell mit `LUAUOPT="-O2 --codegen"`) |
| `modi` | Regeln der Spielarten mit mehreren Menschen: Klassik-Wahl während der Runde, Team-Deathmatch bis 50, Blitz, kurze Matches, Raketenkrieg, Zombies |
| `nachlese` | sieben Fehler, die eine unabhängige Durchsicht vor R-4.3 fand: Siegerehrung nach Verlängerung, Wetter und Ring für Untätige, Köder, Überstunde, Sprungdüse |
| `raketenneu`, `klassikneu`, `teamsneu` | alle Extras der drei Spielarten am echten Server: Wirkung, Grenzen, Unsinn vom Rechner des Spielers, Bots, Anzeige, Aufräumen |
| `anzeige` | kleine Handys (568×320, 667×375, 844×390): Meldungen, Ansagen, Tafeln und Knöpfe liegen nie übereinander |
| `extras` | private Runden: jedes der 22 Extras einzeln abgestellt, alles andere läuft weiter; danach sind normale Runden wieder wie vorher |
| `vorbau` | die Karte in Häppchen vorgebaut ist dieselbe wie in einem Rutsch, auch nach Umentscheiden; Halle und alte Karte verschwinden stückweise |
| `rundenregeln`, `privatfelder`, `privatneu`, `regelwahl` | private Runden: Grenzen aller Felder, Wirkung je Spielart, Tor und Wechsel, Seite „Eigene Regeln“ |
| `zombies` | Zombies: Kurven, wie weit Anfänger, normale und gute Spieler kommen, Laden, Ersatz-Akkus, neue Arten, Boss, Beitreten und Gehen, lange Matches, Lohn |
| `zmkarte` | Karte „Sperrwerk“: jeder Raum erreichbar, keine Sackgasse, geschlossene Türen halten Spieler, Schüsse, Blicke und Zombies auf, Einstiege, Wege über alle Stockwerke, Bosse, Lampen und Teile je Stufe |
| `zmkauf` | Kaufen auf der Karte: Nähe, Sicht, Preis, Doppelklick, Unsinn vom Rechner des Spielers, Türen, Zufallskiste, Verstärkungen, Fallen, Geschütz, Schnellbahn, Extras, Aufhelfen |
| `granaten` | die vier Granaten: Flug, Abprallen, Wirkung, Decken und Wände, Vorrat |
| `zmorte` | Zombies am Bildschirm: Kaufhinweis, Granatentaste auf PC, Handy und Controller; danach dieselbe Überdeckungs-Prüfung wie `anzeige` auf drei Handygrößen und am PC |
| `pause` | gemeinsame Pause in vier Spielarten: Anfrage, Zustimmung, Stillstand von Uhr, Bots und Geschossen, Weiter mit Herunterzählen (`NUR=zm`, `rk`, `kl`, `tdm`; `GEGEN=1` für die Gegenproben) |
| `zmwand` | Zombie-Karte: Wände ohne Löcher, Nischen, Böden, Waffen an der Wand |
| `zmausbau` | Zombies: neue Perks, Granaten, Maschinen, Aufträge, Versorgungsabwurf, Sicherungen |
| `minikarte` | Minimap im Zombie-Modus: Etage, Treppen, Türen, Mitspieler, große Karte, an/aus, Größe, Verschieben und Speichern; liegt auf sieben Bildgrößen an jeder Stelle ganz im Bild und verdeckt keinen Knopf |
| `flucht` | Zombies, die Flucht mit dem Hubschrauber: Angebot nach Welle 20, 25, 30 …, Mehrheit und Ablehnen, Fluchtwelle mit Kettenwächter, freier und erreichbarer Landeplatz, Einsteigen, Abflug, Lohn genau einmal und nur für Entkommene, Abbruchfälle, Kamera danach zurück, Bewegung ohne Sprünge (mit Gegenprobe) |
| `zmnachlese` | zwei Funde einer unabhängigen Durchsicht: Sprung von der Galerie zählt nicht als Fliegen, „Aufhelfen“ erscheint nie durch die Wand |
| `zmstudio` | was erst in echtem Studio auffiel: Zombies springen dem Spieler nicht auf den Kopf, Lampen der Zombie-Karte nicht zu hell und in jedem Raum |
| `film` | Film drehen: nur der Besitzer, Bots kämpfen allein, Kamera und Anzeigen, Ende des Films, zweiter Spieler ungestört |
| `aufstellung` | wer mit wem in ein Team kommt, Bots für Neulinge, Startpunkte ohne Gegner in Sicht |
| `halle` | Lobby: Wege, Zeiten, Treppen, nirgends fest, Platz um die Portale, alle sieben beim Ankommen im Bild, Teile und Lichter je Stufe |
| `parcours` | Jump and Run der Lobby (`src/shared/Parcours.luau`, `Parcoursbau.luau`, `Parcourslauf.luau`, im Client `Parcoursbild.luau`): jeder Sprung mit Tempo, Sprunghöhe und Schwerkraft nachgerechnet, ein ganzer Lauf über die bewegten Stationen, Kontrollpunkte, Zeit, Fallen, Schummeln, Belohnung, Matchstart, freie Wege |
| `effekte` | Töne und Funken in Halle und Match: Obergrenzen, Wiederholsperren, je Stoff ein Klang, nichts verdrängt einen Schuss |
| `portale` | die sieben Portale: Teilchen im Durchgang, Töne, Ankunft in Stücken, Bauarten, Kabel, Theke, untätige Spieler |
| `feuerwerk` | Lobby-Feuerwerk in der echten Halle: von überall genug Sterne im Bild, die Kamera dreht sich beim eigenen, kein Stern platzt in etwas, jede Rakete steigt frei auf, Funkenzahl |
| `wahl` | Abstimmung: 30 Pausen mit allen sieben Portalen am selben Ort, Karten, Gleichstand, niemand stimmt, umstimmen, später Beitritt, Kacheln im Menü, Schilder am Portal |
| `wechsel` | Kommen, Gehen und Kartenwechsel: Lobby ohne Stimme, untätige Spieler, Lohn mit Mitspielern, Wegsuche nach einem Kartenwechsel |
| `truhe` | Epische Truhe: Ablauf des Films, Kamera, Aufräumen, Ruhezustand, Grenzen je Grafikstufe, Schutz vor Doppeltippen |
| `lenken` | Raketenkrieg: Menü am Rand auf acht Bildschirmgrößen, Raketen lenken, Schaden je nach Treffer, Verbesserungen, Schutz vor Unsinn |
| `kauf` | Kauf gegen Robux in vier Teilen: alles aus, nur Pass+, alle Artikel mit erfundenen Nummern, Matchstart mit Feuerwerk |
| `zusammen` | Laden, Effekte, Codes und Neuheiten im selben Spiel, mit jeder Schalterstellung |
| `abgang` | Abschuss-Effekte, Teile des Satzes Nachtschicht, Ablauf und Töne des Feuerwerks |
| `codes` | verteilbare Codes, Matches mit Freunden, neue Teile mit Datum |
| `besitzer` | Besitzer-Menü: nur das Konto, dem das Spiel gehört, darf sich etwas geben |
| `ware` | Laden-Artikel Frische Farbe, VIP und Nachtschicht: kaufen und tragen, gleiche Trefferfläche, Teile je Stufe, goldenes Schild, Begrüßung, Sichtbarkeit auf der dunkelsten Karte |
| `mondvulkan` | Auren Blutmond und Vulkan: Mond am Boden und frei zu sehen, Ausbruch, Ladenansicht, Grafikstufe Niedrig |
| `truhen` | alle fünf Truhen: dieselben Prüfungen je Stufe (Dauer, Bildschirme, Grenzen, Aufräumen, Form, Kleinbild, Menü, Lobby), dazu eigene je Stufe |
| `gefecht` | Nachladen nach Waffenwechsel, Bots gegen zwei Gegner und mit wenig Leben, Zähler der Großen Kiste |
| `tafeln` | Menü und Tafeln: Controller-Auswahl, Handy-Knöpfe, was Kisten versprechen |
| `faehigkeiten`, `perkbilder` | Fähigkeiten in Klassik: Größe und Lage der Bilder, nichts überlappt oder wird abgeschnitten |
| `lernen` | lernende Bots: Messwerk, Spielstile, Wege, Speichern, Schalter des Besitzers, Rechenzeit |
| `ruckeln` | Obergrenzen für das, was je Bild geschrieben, gebaut und bewegt wird |
| `huellen` | alles Sichtbare hält auf, keine Falle, jeder Weg bleibt frei |
| `raum` | Zimmer hinter den Fenstern: nichts schwebt, nichts steckt ineinander |
| `zierwerk`, `mauerwerk`, `hauszier`, `graffiti` | Wandschmuck, Portale, Mauern, Rahmen und Dächer der Häuser, Bestien am Boden: Lage, Zahl der Teile, Bauzeit in Häppchen |
| `kartenbild` | Karten mit neuem Aussehen (sieben; `KARTEN=Großstadt,Werkhalle` prüft nur die Bilder dieser Karten): dieselben Körper, Wege und Startpunkte, alle anderen Karten unverändert, Licht wird zurückgestellt, nicht mehr Teile und Lampen als vorher, nichts flimmert, jeder Stoff steht mit passendem Material in der Projektdatei (höchstens 9 je Karte) und kein ungenutzter, Farbe erst mit geladenem Bild (zu langsam, Fehler, gelöscht), auf „Niedrig“ kein Bild, Umstellen in Häppchen, beim Wechsel von einer Stoff-Karte zur nächsten bleibt kein Stoff und keine Farbe hängen und jede Karte holt nur ihre eigenen Bilder, Sockel läuft durch, Reibung und Lautstärke der Schritte bleiben auf jedem festen Block gleich, gesprühte Bilder behalten Motiv und Farben, Wolken stimmen auf den neuen Tagkarten, nichts Flaches liegt näher als 0,03 Studs über dem Boden, keine leere große Wand, kein loses Rohrende Wandschmuck steht mit keiner Ecke mehr als 0,6 Studs vor etwas Festem (Gegenprobe: alles um 0,7 verschoben). |
| `zeichen` | keine Pfeile, Herzen, Blitze oder Emojis auf Karten, in der Lobby und im Quelltext |
| `roboter`, `auren`, `waffen`, `details`, `ehrung` | Figuren, Auren, Waffen, Zierde, Siegerehrung |
| `sprachen` | 22 Sprachen vollständig, gleiche Lücken, Wechsel im laufenden Spiel |

**Die Nachbildung ist jetzt so streng wie Roblox.** In `tests/mock.luau` steht die Liste aller Klassen, Eigenschaften und Enums, die das Spiel benutzt, dazu ihre Grundwerte – ausgelesen aus echtem Studio
(`tools/roblox-klassen.luau` und `.py`). Setzt das Spiel etwas, das echtes Roblox ablehnt, wird die Prüfung rot. Anlass: Eine Eigenschaft, die Skripte nicht setzen dürfen, ließ in Studio alle gesprühten Motive verschwinden,
und keine Prüfung hatte es gemerkt.

Was die Reihen im Einzelnen seit den ersten Fassungen prüfen (außerhalb von Roblox):

1. **Schreibweise aller Roblox-Befehle:** Der ganze Code wird im strengen Modus gegen die Liste der echten
   Roblox-Befehle geprüft (Programm luau-lsp). Ergebnis: keine Meldung.
2. **Regeln mit Zahlen aus Blechduell** (`tests/regeln.test.luau`): XP-Tabelle, Level, Ränge, Daily-Code,
   Waffenwerte, Preise, Belohnung, seit R-0.4 die Fähigkeiten (Werte, Höchststufen, Angebot nach Seltenheit),
   seit R-0.5 die Zahlen des Raketenkriegs, seit R-0.6 der Fortschritt (Belohnung, Medaillen, Aufgaben-Auswahl im Vergleich mit dem Browser-Spiel
   an 6 Probetagen und 5 Probewochen, Kisten, Pass, Angebote, Prestige, Skin-Preise), seit 20.12. Hüte in Kisten und in der Sammlung – 66 Prüfungen.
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
   Seit R-0.6 61 Prüfungen zum Fortschritt: Aufgaben (Auszahlung genau einmal, neuer Tag, neue Woche), Blech-Pass (Kauf, Abholen, „Alles abholen“,
   alle 100 Belohnungen, neue Saison), jede der vier Kisten öffnen, je 400 Kisten auf ihre Anteile, Titan-Kiste, Angebote, Skin-Preise, Level-Meilensteine,
   Prestige 1 und 10, XP über Level 100, jeder Knopf der neuen Reiter, ein Spielstand aus R-0.5 und ein kaputter Spielstand.
   Dabei gefunden: Der Test hatte die Menü-Reiter bisher nie wirklich umgeschaltet – jetzt öffnet er jeden der acht Reiter.
   Seit R-0.7 27 Prüfungen zum Aussehen: alle 27 Hüte aus Grundformen, Hut wechseln und abnehmen, Hut wächst mit dem Roboter; nachgestellte
   Blender-Modelle (Hut, Waffe, Roboterteil) werden benutzt, auf die richtige Größe gebracht und an die richtige Stelle gesetzt, bekommen ihre Farben,
   die Vorlage bleibt unverändert, ein leeres Modell führt zu Klötzen und einer Meldung; Hut kaufen, tragen, abnehmen, Unsinn-Eingaben;
   der Spieler trägt seinen Hut im Match; auf allen 20 Karten Licht und Stimmung der Welt genau einmal gesetzt, kein Zierteil ist ein Hindernis.
   **Die Blender-Modelle sind dabei nur nachgestellt (Kästen mit den richtigen Namen) – echte Modelle aus Roblox Studio gab es im Test nicht.**
   Seit R-0.8 24 Prüfungen zu Ton und Sprache: alle 35 Geräusche haben einen Ersatzton, jede der 11 Waffen ihr Schussgeräusch, ein hochgeladener Ton
   geht vor (ein Ton ohne Nummer nicht), neun Ereignisse spielen den passenden Ton, in den Matches sind Start, Treffer, Abschuss, Schaden, Nachladen,
   Explosion und Sieg/Niederlage zu hören. Sprache: Regeln des Übersetzers (ganze Wendungen, Wortgrenzen, Zahlen mit Komma), alle acht Menü-Reiter
   und in jedem Match alle 20 Sekunden Anzeige, Menüs und Ergebnis auf Englisch – kein Text darf ein deutsches Wort, einen Umlaut oder einen
   Tausenderpunkt enthalten (je Lauf rund 1.400 verschiedene Texte); Zurückschalten stellt genau den alten Text her; das Wort des Daily-Codes wird nie übersetzt;
   der Knopf schaltet um und der Server merkt sich die Wahl. `tools/pruefen.sh` vergleicht außerdem die Namen in der Ton-Zip mit denen im Spiel.
   **Die Prüfung sucht nach deutschen Resten – ob das Englisch gut klingt, habe ich an einer Liste aller Texte gelesen, nicht im Spiel gesehen.
   Die Tondateien sind nach Länge und Lautstärke gemessen, aber nicht in Roblox gehört.**

Die Nachbildung kennt **keine Grafik und keine echte Physik** (Wände sind dort einfache Rechtecke, Figuren Kreise).
Nicht geprüft sind deshalb: Aussehen, Kamera und Ich-Sicht, Höhe der Figuren über dem Boden, wie sich Laufen, Springen,
Ducken und Rutschen in Roblox wirklich anfühlen, ob Bots in Roblox an Kanten hängen bleiben, Geräusche, die Bedienung
am Handy, Speichern bei echtem Roblox und alles, was nur mit mehreren echten Spielern auffällt.

## Für Entwickler

- Quelltext in `src/` (`shared` für beide Seiten, `server`, `client`), Aufbau in `default.project.json` (Rojo).
- **Neue Dateien seit R-3.3.** Karten (Server): `Huelle.luau` (unsichtbare feste Hüllen), `Raum.luau` (Zimmer), `Sprengung.luau` (Löcher und Trichter, seit R-4.14).
  Karten (nur auf dem Gerät des Spielers, abhängig von der Grafikstufe): `Gelaende.luau` und `Ferne.luau` (Landschaft), `Zierwerk.luau` mit `Bodenlicht.luau` und `Mittelbild.luau`, `Mauerwerk.luau` mit `Wandbau.luau`, `Wand*.luau` und `Hauszier.luau`, `Sprengbild.luau`, `Anbau.luau` mit `Anbau*.luau`,
  `Wappen.luau` (Bestien der Teams), `Graffiti*.luau` (Maler für die Bestien am Boden; an Wänden hängt seit R-4.14 nichts mehr). Raketenkrieg: `Basenbild.luau`, `Feldbild.luau`, `Raketenbild.luau`. Zierde der Figur: `Zier.luau`, `AuraBau.luau` (mit `AuraWerk.luau` und `AuraTeil1` bis `4`), `AuraBild.luau`, `AuraLeben.luau`.
  Oberfläche: `Glas.luau`, `Vollbild.luau` (Handys mit Aussparung), `Sprachwahl.luau`. Grundformen aus Roblox-Netzen: `Form.luau`. Lobby: `Portalbild.luau` mit `Portalriss.luau`, `Portalwelt.luau`, `Portalkrone.luau`, `Portalstoff.luau`, `Portalgang.luau` (Durchgang), `Wahlfeld.luau` (Abstimmung).
  Effekte überall: `Effektkasten.luau` (Vorräte, Obergrenzen, Wiederholsperren), `Effekthalle.luau` (Lobby, findet ihre Stellen an Namen und am Attribut `Klang`), `Effektkampf.luau` (Match). Töne: Block `fx_` in `Ton.luau`. Prüfung: `tests/effekte.sh` (Gegenprobe mit `STUMM=1`).
- **Karten mit eigenem Aussehen (seit R-4.1, jetzt sieben):** je Kartengruppe drei Dateien – `Bild*.luau` (Stoffe, Farben, Licht), `Wand*.luau` (Wandstil), `Anbau*.luau` (Kantenschutz, Planen, Reifen, Vordächer). Gruppen: Polar (Anbauten in `Anbau.luau` selbst), Neon, Rost, Stadt. Felder: `Bildart.luau`, Bausteine der Wände: `Wandbau.luau`.
  Zwei Gruppen zusammenführen: `default.project.json` und `StoffDaten.luau` nie mischen, sondern `tools/stoffe.json` vereinigen und `tools/stoffe.py` laufen lassen, dann die Spieldatei neu bauen.
  Bekommt ein leuchtendes Teil (`Neon`) ein anderes Material, verschwände es auf „Niedrig“ und seine unsichtbare Hülle bliebe; `Kartenbild.anstreichen` hält es darum mit dem Attribut „Basis“ fest. `glut` und `ferne` färben Horizontschein und Ferne um.
  Zwei Zettel an den Teilen halten fest, wie es vorher war: „Tritt“ (altes Material eines festen Blocks: danach richtet `Ton.luau` die Lautstärke der Schritte) und „AlteWand“ (alte Wandfarbe: danach wählen Wandschmuck und Häuser ihre Farben).
  Wolken gehören zum Licht der Karte (`Clouds.Cover`, `.Density`, `.Color`). Ob sie an sind, entscheidet `Leistung.wolken` nach der Uhrzeit des Bildes.
  `BD_Rostlauf` ist ein dunkles Bild: Hellere Farben, als es zeigen kann, dunkelt `Kartenbild.auftragen` gleich ab. `BD_Rostblech` (rosa Kleckse) benutzt nur noch die Polarstation.
  `BD_Backstein` und `BD_Ziegel` benutzen dieselben Bilder in zwei Größen. Grenzen je Karte: 9 Stoffe auf „Hoch“, 6 auf „Mittel“, keiner auf „Niedrig“; nicht mehr sichtbare Teile und Lampen als vor dem Umbau.
- **Lernende Bots:** `src/server/Lernen.luau` misst im Gefecht, wie Menschen spielen, und macht daraus am Matchende Spielstile und beliebte Wege je Karte. Gespeichert werden Mittelwerte (Speicher
  `Blechduell_Lernen_v1`, in Studio ein eigener) ohne Namen und Konto-Nummer. Gelernt wird in Runden: Eine Runde endet frühestens am nächsten Tag mit 120 Beiträgen, spätestens nach einer Woche, sobald es
  20 sind. Je Runde zählt jeder Mensch je Können-Gruppe höchstens fünfmal, und erst ab 20 Beiträgen (mindestens vier Menschen) benutzen die Bots etwas davon; bei den Wegen sind es 12 und dreimal.
  Konten unter 7 Tagen und private Server zählen nicht. Alle Zahlen und die Schnittstelle stehen am Anfang der Datei. Prüfung: `sh tests/lernen.sh` (rund eine Minute). Ob das Speichern und die Messung im
  echten Roblox gelingen, zeigt erst ein echtes Match.
  Wie die Bots es nachmachen, steht in `src/server/Spielweise.luau` (alle Zahlen im Kopf): Beim Entstehen bekommt jeder Bot einen Stil, der bestimmt, wie er zielt, schießt, läuft, springt, lädt und sich umsieht.
  Wie stark er ist, bestimmt weiter `Kampf.botWerte`. Zombies und Bosse haben keinen Stil; im Raketenkrieg gelten Wege, Rückzug, Nachladen und Stehenbleiben wie bisher.
- **Zeit je Bild:** Was der Rechner des Spielers selbst baut, läuft über `Leistung.bauzeit(gilt)` – ein gemeinsames Zeitkonto je Bild. Nach jedem Stück `weiter()` fragen, sonst ruckelt der Kartenstart.
- **Gesprühte Motive** bestehen aus einfachen Flächen und Linien. Durchsichtige Linien (`Path2D`) brauchen einen `UIGradient` als Kind: `Path2D.Transparency` darf ein Skript in Roblox nicht setzen.
- **Liste der Roblox-Klassen auffrischen** (nach einem Roblox-Update oder wenn die Prüfung „unbekannte Klasse“ meldet): `tools/roblox-klassen.luau` in Studio in die Befehlszeile einfügen, Datei speichern, dann
  `python3 tools/roblox-klassen.py <Datei.rbxlx>`. `--pruefen` sagt, ob die Liste noch alles enthält, was der Code benutzt.
- **Einzelne Reihe an einem anderen Stand:** `PROJEKT=<Ordner> sh tests/zeichen.sh` (auch `graffiti`). `KARTEN=2,12` und `SAAT=7` schränken `zierwerk`, `mauerwerk`, `zeichen` und `graffiti` ein, `TEIL=1` oder `2` teilt lange Reihen.
- `src/shared/Daten.luau` wird aus dem Browser-Spiel erzeugt, nicht von Hand ändern:
  `node tools/daten-export.js data.json`, dann `python3 tools/daten.py data.json <Version>`.
- `src/shared/PerkDaten.luau` (Fähigkeiten für Klassik) wird ebenfalls erzeugt: `python3 tools/perks.py`.
- `src/shared/RaketenDaten.luau` (Raketenkrieg: Raketen, Bauwerke, Basen, Waffenständer) ebenso: `python3 tools/raketen.py`.
- `src/shared/FortschrittDaten.luau` (Aufgaben, Kisten, Pass, Angebote, Medaillen, Skin-Preise) ebenso: `python3 tools/fortschritt.py` (braucht node).
  Die Regeln dazu stehen von Hand geschrieben in `src/shared/Fortschritt.luau`, der Spielstand in `src/server/Spielstand.luau`.
- `src/shared/ModellDaten.luau` (Maße der Blender-Modelle, Ersatz-Hüte aus Grundformen, Hut-Preise) und `modelle/Blechduell-Modelle.zip` ebenso:
  `cd projekt && node roblox/tools/modelle-export.js /tmp/huete.json && python3 roblox/tools/modelle.py /tmp/huete.json` (braucht numpy; `--vorschau bild.png` malt die Hüte).
  Der Baukasten `src/shared/Bau.luau` setzt Modelle aus `ReplicatedStorage/Modelle` ein (`einpassen`), sonst baut er Klötze.
- `toene/Blechduell-Toene.zip` (Geräusche des Browser-Spiels als .ogg): `cd projekt && node roblox/tools/toene-export.js` (braucht ffmpeg und zip; die Zip ist nicht
  bei jedem Lauf Byte für Byte gleich). Namen und Ersatztöne stehen in `src/client/Waffe.luau` (`ERSATZ`); `W.ton(name)` nimmt einen Sound aus `ReplicatedStorage/Toene`, sonst den Ersatz.
- `src/shared/SprachDaten.luau` (Deutsch → Englisch) wird erzeugt: `cd projekt && node roblox/tools/sprache-export.js /tmp/en.json && python3 roblox/tools/sprache.py /tmp/en.json`
  (`--offen` zeigt Texte im Code, die auf Englisch unverändert blieben). Texte, die es nur in Roblox gibt, stehen in `tools/sprache-roblox.json` – **dort nachtragen, wenn ein neuer Text dazukommt**.
  Ohne das Browser-Spiel: `python3 tools/sprache.py --eigene` arbeitet nur `tools/sprache-roblox.json` neu ein.
  Alle Texte im Code bleiben deutsch; `src/client/Text.luau` übersetzt jede Beschriftung beim Anzeigen (`src/shared/Sprache.luau`, längste Wendung zuerst, nur an Wortgrenzen).
  Ein Text, der nie übersetzt werden darf (Code-Wort), bekommt das Merkmal `Fest`. Setzt das Spiel einen Text selbst aus Übersetztem und Festem zusammen, gehört er in `Text.fest()`.
  Jede neue eigene Anzeige (ScreenGui, SurfaceGui, BillboardGui) braucht `AutoLocalize = false`, sonst übersetzt Roblox noch einmal darüber.
- Die übrigen 20 Sprachen stellen Sätze um, darum gibt es dort ganze Texte und Satzmuster mit Lücken („Noch {1} Punkte bis Stufe {2}“). Die Übersetzungen stehen in
  `tools/sprachen/<Kürzel>.json` (Deutsch → Übersetzung), die Liste aller Texte in `tools/sprachen/schluessel.json`, Nachgetragenes in `tools/sprachen/zusatz.json`.
  `python3 tools/sprache.py --sprachen` macht daraus `src/shared/Sprachen/<Kürzel>.luau`, die gemeinsame Schlüsselliste `Schluessel.luau` und `src/first/Ladetexte.luau`.
  Fehlt irgendwo ein Text oder passen die Lücken nicht, schreibt es nichts und zeigt eine Liste. `--pruefen` meldet, ob die erzeugten Dateien noch zu den JSON-Dateien passen.
  **Neuer Text im Spiel:** in allen Sprachen in `zusatz.json` eintragen (Beispiel steht dort; bei Lücken dazu `"luecken": ["Zahl"]`, Arten wie in `schluessel.json`), dann erzeugen.
  **Mehrzahl:** In einer Übersetzung darf „{1} {1:moneda|monedas}“ stehen: Es kommt das Wort hin, das zur Zahl in Lücke 1 passt. Polnisch, Russisch und Ukrainisch brauchen drei Formen
  („{1} {1:монета|монеты|монет}“ für 1, 2 bis 4 und ab 5), alle anderen zwei. Ohne diese Schreibweise steht der Satz einfach immer gleich da.
  **Neue Sprache:** in `S.LISTE` in `src/shared/Sprache.luau` eintragen, `<Kürzel>.json` dazulegen, erzeugen.
- Prüfungen dazu (Sekunden): `sh tests/sprachen.sh` – Tabellen vollständig, gleiche Lücken, Zahlen, Gebiete, Wechsel im laufenden Menü und zurück, Fenster „Sprache wählen“
  (Maus, Handy, Controller), Speichern, Ladebild, Spielernamen, Zeit je Text. Läuft mit ausgedachten Sprachen, in denen jedes Wort rückwärts steht: Stehen gebliebenes Deutsch fällt so sofort auf.
- Datei für Roblox Studio neu bauen: `rojo build default.project.json -o Blechduell-Roblox.rbxlx`
- Prüfprogramme laden (rojo, luau-lsp, luau, globalTypes.d.luau – feste Fassungen, Linux): `sh tools/einrichten.sh [Ordner]`; die Zeile zum Prüfen steht am Ende der Ausgabe.
- Prüfen: `BIN=<Ordner mit rojo, luau-lsp, luau> DEFS=<globalTypes.d.luau> sh tools/pruefen.sh`
- Stand je Bereich, größte Schwäche und nächster Schritt: `BAUSTELLEN.md`. Lehren: `LERNHEFT.md`.
- Viele Läufe am Stück („Jagd“, seit 22.12. im Projekt): `LUAU=<luau> sh tests/jagd.sh <erster Startwert> [Anzahl] [gleichzeitig] [Ordner]` lässt den Ablauf-Test mit festen
  Startwerten laufen (Vorgabe 8 Läufe, 4 zugleich, Protokolle in `/tmp/blechduell-jagd`) und zeigt je Lauf eine Zeile: grün oder rot, Zahl der Prüfungen, hängende Bots,
  Warnungen – dazu jede Meldung „fest:“. Alle Zeilen lesen, nicht nur die roten: Derselbe Ort in zwei Läufen ist ein echter Fehler.
- Bilder ohne Roblox (Näherung in Blender, seit 22.12. im Projekt, `tools/bilder/`): `LUAU=<luau> sh tools/bilder/teile.sh <karten|lobby|roboter|waffen|alles> teile.txt` schreibt alle Teile,
  die der Code baut, als Liste (in der Nachbildung); `blender -b -P tools/bilder/bild.py -- teile.txt <Ordner> m1:uebersicht m1:auge r2:vorn w6:seite` rechnet daraus Bilder
  (Karten `m1`–`m20`, Raketenfeld `m99`, Lobby `m100`, Roboter `r1`–`r6`, Waffen `w1`–`w11`; ein Roboter oder eine Waffe braucht rund 10 s, eine Karte rund eine Minute).
  Man sieht Lage, Größe, Form und Farbe der Teile – **nicht** das Licht, die Schatten und die Oberflächen von Roblox. Braucht Blender (geprüft mit 4.0, `apt-get install -y blender`).
- Maßstab: 16 Einheiten im Browser-Spiel = 1 Roblox-Stud.
- Treffer: Der Spieler meldet, was er getroffen hat; der Server prüft Feuerrate, Magazin, Reichweite, freie Schussbahn
  und Abstand zum Ziel und rechnet den Schaden selbst aus.
