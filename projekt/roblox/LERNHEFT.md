# Lernheft – Blechduell für Roblox

Lehren aus den Arbeitssitzungen. Vor jeder Sitzung zuerst lesen. Höchstens 40 Zeilen, je Lehre höchstens 2 Sätze – ist es voller, das Unwichtigste streichen.

## So wird gearbeitet

- Gegenprobe: neue Prüfung zuerst gegen den alten Stand (rot), dann bauen (grün). Scheitert der alte Stand nur an „gibt es nicht“, stattdessen nur die eine Zeile der Behebung zurückdrehen – für jeden Teil der Behebung einzeln.
- Erst messen oder an der Werkbank nachstellen (`tests/werkbank.sh`, Sekunden), dann bauen. Was nicht nachweislich hilft, wieder ausbauen.
- Roter Lauf, auch nur einmal: sofort mit seinem Startwert wiederholen (`SAAT=<Wert> sh tests/spiel.sh`). „Eigenheit der Nachbildung“ war bisher immer ein echter Fehler.
- Die Nachbildung findet nur, was sie kennt: Jedes neue Stück einmal in echtem Studio laufen lassen und die Konsole lesen, das geht auch bei gesperrtem Bildschirm. So fiel auf, dass kein gesprühtes Motiv erschien (`Path2D.Transparency` ist für Skripte gesperrt); seitdem lehnt `tests/mock.luau` ab, was Roblox ablehnt.
- Nach jeder Jagd alle 8 Protokolle lesen: rote Zeilen, „Warnungen des Spiels“ und die Orte der Hänger. Derselbe Ort zweimal ist ein echter Fehler: mit `FEST_SPUR=1` nachstellen und von jedem Ort der Spur aus starten.
- Strenge Prüfung und Lauf mit `&&` verketten und den Rückgabewert lesen, nicht nur nach ✗ suchen (ein Absturz zeigt keins). Höchstens halb so viele Läufe gleichzeitig wie Rechenkerne.
- Während die Läufe rechnen, die nächste Runde als Skript mit genauen Ersetzungen vorbereiten (jede muss genau einmal treffen, nie nach Zeilennummer) – nicht im Arbeitsordner.
- Prüfer ohne Begründung lesen lassen, aufgeteilt nach Blickwinkeln, und jeden Fund von einem Gegenprüfer widerlegen lassen. Das fand Fehler, die alle eigenen Tests übersahen.
- Wer eine Figur bewegt (`SetNetworkOwner`) und ob Treffer zählen, zeigt nur echtes Studio: im Match schießen und auf dem Server angenommene und verworfene Treffer zählen. Karte ansehen: bauen mit `require(Karten).bauen(nr)` auf dem Server, die ersten ~8 s abwarten (vorher niedrige Grafikstufe ohne Leuchten), Klicks 58 Punkte höher setzen als im Bild.
- Keine Emojis, Pfeile, Herzen oder Blitze auf Karten und in Menüs (Kaliber96, 24.12.; `tests/zeichen.sh` sucht sie): zeichnen mit `Glas.symbol` oder `Werk.wert`. Bei ▸ ✕ ⟳ zeigt Roblox ein leeres Kästchen, dunkle Farben (unter 0,45) bleiben nachts schwarz.

## Fallen beim Bauen

- Ein Strahl, der in einem Teil oder genau auf seiner Fläche beginnt, trifft dieses Teil nicht. Einschläge darum 0,05 Studs vor die Wand legen und freie Sicht in beide Richtungen prüfen.
- Alles, was der Rechner des Spielers baut, in Häppchen über `Leistung.bauzeit` (Zeit messen, nicht Teile zählen), häufige Effekte aus einem Vorrat. Mehrere Bauende kommen sich nur in echtem Roblox in die Quere, in der Nachbildung steht dabei die Uhr: mit einem `weiter()` prüfen, das wirklich wartet (`tests/zeichen.test.luau`).
- `CanQuery = false` wirkt nur zusammen mit `CanCollide = false` (in Studio gemessen): Unsichtbare Sperren, durch die Schüsse fliegen sollen, gehören in den Ordner `Effekte`.
- Vor einer Änderung an einer gemeinsamen Stelle mit `grep` alle Aufrufer auflisten und jeden Fall durchdenken (Turm, Mine, Gift, Zombies, Läufer ohne Fühler). Das ging viermal schief.
- Wer ein Verhalten ändert, misst auch das Gegenteil (zappeln ↔ stehen, zu laut ↔ stumm).
- Das Muster eines Roblox-Materials färbt mit (`Fabric` macht fast schwarz, `LeafyGrass` dunkel): Neues erst an weißen Platten in Studio vergleichen. Die Lichtart darf kein Skript setzen (steht in `default.project.json`), und ein `pcall` darum verschweigt das.

## Fallen beim Prüfen

- Eine Prüfung stellt ihre Voraussetzung selbst her und schreibt sie ins Ergebnis („Fahrt beim Ducken 21,1“). Andere Bots 2000 Studs wegstellen, nie zerstören; wer den Spieler versetzt, muss auch das Gedächtnis des Schummel-Schutzes leeren (`pruefFigur`, `startOrt`).
- Eine Prüfung räumt nichts Gemeinsames ab: Zuwachs zählen statt Liste leeren, viele Anfragen direkt beim Server (`Spielstand.aktion`).
- Bei Zufall und Zeit mit Abstand zur Grenze prüfen. Würfelt der Code mehrmals, auch den Fall „alle Versuche scheitern“ erzwingen.
- Nicht nur den Plan eines Bots abfragen, sondern ihn laufen lassen; Startorte über den ganzen erlaubten Bereich streuen, auch dicht an Mauern.
- Was das Spiel mit `pcall` abfängt, muss in der Prüfung trotzdem rot werden.

## Rückmeldung von Kaliber96

- 16. bis 22.12.: Charaktere, Menü und Kisten schöner, kein Ruckeln, „Animationen sind ganz wichtig“, mehr Details auf jeder Karte. Nach jeder Runde die neue `Blechduell-Roblox.rbxlx` hochladen und sagen, was neu ist.
- 23.12.: Rot statt Gelb, alles aus Glas, Auren „sehen nach KI und einfacher Programmierung aus“, Wandsymbole „viel zu lame, wie einfach nur Emojis“. Er will gemalt, gefährlich, detailreich und echt bewegt; lieber weglassen als einfach.
- 23.12.: Schaden, Preise und andere Werte erst nach seinem Ja ändern. Fehler darf man sofort beheben.
- 35 Fragen auf einmal waren zu viel (keine beantwortet): `ANSEHEN.md` kurz halten.
