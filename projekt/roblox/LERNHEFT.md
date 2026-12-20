# Lernheft – Blechduell für Roblox

Lehren aus den Arbeitssitzungen. Vor jeder Sitzung zuerst lesen. Höchstens 40 Zeilen – ist es voller, das Unwichtigste streichen.

## Das hat geklappt

- 20.12. Gegenprobe: Die neue Prüfung zuerst gegen den alten Stand laufen lassen (muss rot sein), dann erst den Fehler beheben (muss grün werden). Eine neue Prüfung war auch gegen den alten Stand grün – sie prüfte nichts (Gegner war ein Spieler, ich hatte mit dem Bot-Namen gerechnet). Braucht die neue Prüfung eine neue Funktion, scheitert der alte Stand nur an „gibt es nicht“ – das beweist nichts. Dann nur die eine Zeile der Behebung zurückdrehen (Runde 20: rot genau bei der neuen Prüfung).
- 20.12. Durchsicht aufgeteilt in drei Blickwinkel (Meldungen je Spielart, Server-Aufrufer, Bots) mit je einem Gegenprüfer, der jeden Fund zu widerlegen versucht: 11 Funde, 10 bestätigt – darunter ein alter Fehler (Klassik zeigte oben „Welle 1“), den fünf Durchsichten mit einem einzigen Prüfer nicht fanden. So weitermachen.
- 20.12. Roter Lauf? Den Startwert aus der ersten Zeile des Protokolls nehmen: `SAAT=<Wert> sh tests/spiel.sh` spielt ihn genau so noch einmal ab.
- 20.12. Ein Prüfer, der die Begründung nicht kennt, findet anderes als die eigenen Tests (Töne, Lichter, Schrot-Treffer; beim Spielstand: Server schließt zu früh, verspätetes Überschreiben). Ihn schon starten, während die eigenen Läufe noch rechnen.
- 20.12. Erst messen, dann bauen: Die Zeilen „Messung“ im Ablauf-Test zeigten, dass die Roboter beim Wiederkommen den Großteil der neuen Teile ausmachen – so groß wie ein normaler Roblox-Neustart der Figur. Umbau gespart.
- 20.12. Effekte, die oft kommen (Funken, Zahlen, Töne, Explosionen), aus einem Vorrat nehmen statt neu bauen – und eine Prüfung dazu schreiben.
- 20.12. Kleine Werkbank statt großer Lauf: Ein einzelner Bot antwortet in 1 Sekunde, der große Lauf erst nach 10 Minuten – seit heute im Projekt (`sh tests/werkbank.sh`). Was der Prüfer nur vermutet, erst dort nachstellen: Sein „Bots zappeln vor Hindernissen“ stimmte in 15 von 18 Fällen, die 8 großen Läufe hatten davon nichts gezeigt.
- 20.12. Während die 8 Läufe rechnen (10 Minuten), die nächste Runde als Skript mit genauen Ersetzungen vorbereiten – nicht im Arbeitsordner, sonst landet sie im falschen Commit. So gingen sechs Runden in drei Stunden statt drei.

## Das war ein Fehler

- 20.12. Einen seltenen roten Lauf beim Schummel-Schutz als „Eigenheit der Nachbildung“ abgetan. Es war ein echter Fehler. Früher merken: jeden roten Lauf mit seinem Startwert wiederholen, bevor es weitergeht.
- 20.12. Beim Bündeln von Treffer-Tönen ging der Kopfschuss-Ton verloren. Wer etwas drosselt, lässt das Wichtigste (Abschuss, Kopfschuss) immer durch.
- 20.12. Grenzen in Prüfungen zu knapp gewählt (Startplatz 16 statt 18 Studs, Pause vor dem Match nur 0,1 s Luft): Bei Zufall und Zeit mit Abstand zur Grenze prüfen.
- 20.12. Zweimal störte meine neue Prüfung eine ganz andere, die später rot wurde: 40 Anfragen auf einmal leerten den Schutz vor Anfrage-Fluten; ein Leeren der Ton-Liste mitten im Match ließ 2 von 8 Läufen scheitern. Eine Prüfung räumt nichts Gemeinsames ab: Zuwachs zählen statt Liste leeren, viele Anfragen direkt beim Server (`Spielstand.aktion`).
- 20.12. Ein Startwert spielt nur denselben Lauf ab, solange die Prüfungen gleich sind. Nach jeder Änderung am Test neue Startwerte jagen, alte Zahlen nicht vergleichen.
- 20.12. Erste Vermutung (Bots pendeln am Mauer-Rand) gebaut, bevor sie gemessen war – sie war falsch, eine halbe Stunde weg. Vermutung zuerst an der Werkbank nachstellen; was nicht nachweislich hilft, wieder ausbauen.
- 20.12. Ändert sich das Verhalten der Bots, werden Prüfungen rot, die heimlich vom Zufall abhingen (stur geradeaus rennen, auf 40 Schritt tief zielen). Die Prüfung stellt ihre Voraussetzung selbst her und schreibt sie ins Ergebnis („Fahrt beim Ducken 21,1“); rot wegen Bots in der Schusslinie war ein Fehler der Prüfung – erst mit Ausgaben klären, wer schuld ist. Wieder passiert: „Bot sieht niemanden“ nur angenommen – 3 von 8 Läufen rot. Auch „niemand sonst in Sicht“ herstellen: andere Bots 2000 Studs wegstellen (nicht zerstören – sonst endet die Runde); den Spieler nie versetzen – der Schummel-Schutz stellt ihn zurück und macht drei fremde Prüfungen rot.
- 20.12. Eine Zeile über ihre Nummer ersetzt (`sed 50s/…`) – es traf die Nachbarzeile, das Spiel startete nicht mehr. Immer über den genauen Text ersetzen und prüfen, dass er genau einmal vorkommt.
- 20.12. „Alle Läufe grün“ war falsch: Mein Bot-Umbau warf in jedem vierten Lauf einen Fehler, das Spiel fing ihn ab, der Test zeigte nur eine Warnung. Was das Spiel abfängt, muss eine Prüfung rot machen – nach jedem Lauf auch die Zeile „Warnungen des Spiels“ lesen.
- 20.12. Meine Messzahl (Bots zappeln) sah das Gegenteil nicht: Nach meinem Umbau blieben Bots ganz stehen, 55-mal in 8 Läufen – der Prüfer fand es, nicht ich. Wer ein Verhalten ändert, misst auch dessen Gegenstück (zappeln ↔ stehen, zu laut ↔ stumm).
- 20.12. Den neuen Einschlag-Ton an eine Grenze gehängt („weniger als 16 Töne“), die ich nur in Ruhe geprüft hatte – im eigenen Dauerfeuer war er stumm, also genau dann, wenn er zählt. Eine Drossel immer im dichtesten Fall prüfen, nicht im ruhigen.
- 20.12. Zweimal eine gemeinsame Stelle geändert, ohne alle zu kennen, die daran hängen: „Bot ist angekommen“ (der Plan der Verteidiger wartete auf „näher als 6 Studs“ – sie blieben für immer stehen) und „Ort des Gegners beim Abschuss“ (galt auch für Turm, Mine, Gift – die Kamera schaute ins Leere; der Prüfer fand es). Vorher mit `grep` alle Aufrufer und alle Fragesteller auflisten und jeden Fall einmal durchdenken. Ebenso: Wer etwas geheim hält (Ort des Gegners), sucht alle Meldungen, die dasselbe verraten – der Treffer-Richtungsstrich schickte den Ort weiter (5. Prüfer). Dritter Fall (Runde 22): Den Weg (`Karten.wegpunkt`) benutzen auch Läufer ohne Fühler – Werkbank grün, erst die Jagd fand 2 rote Läufe. Danach einen Fehlerfinder für genau diese Benutzer gebaut (1.075 Anstöße gegen 0).
- 20.12. Die strenge Prüfung meldete „unbekannte Variable“, der 4-Minuten-Lauf startete im selben Befehl trotzdem und war umsonst. Strenge Prüfung und Lauf mit `&&` verketten: erst bei null Meldungen laufen lassen – auch in Kopien zum Ausprobieren (ein Kommentar mitten in einer langen Zeile machte den Rest der Zeile zum Kommentar; 14 rote Prüfungen, 4 Minuten weg).
- 20.12. Ob hochgeladen ist, zeigt nur `git ls-remote origin v22` (der Merker `origin/v22` ist veraltet). Nur 4 Rechenkerne: höchstens 4 Läufe gleichzeitig.
- 20.12. „Bot hängt fest“ den ganzen Tag als „im Rahmen“ abgehakt – dabei kam dieselbe Stelle (Raketenfeld 176/42) in 5 Jagden wieder. Nach jeder Jagd die Orte der Hänger vergleichen: dieselbe Stelle zweimal = echter Fehler, sofort mit `FEST_SPUR=1` nachstellen. Dann an der Werkbank von JEDEM Ort der Spur aus starten: Vom gemeldeten Ort aus lief der Bot durch („nicht nachstellbar“), von den beiden Nachbarorten aus hing er sofort – Ursache in 10 Minuten gefunden (Runde 22).

## Rückmeldung von Kaliber96

- 16.12. „Charaktere zu wenig detailreich, Menü, HUD und Fenster schöner.“ → Roboter, Häuser, Glasoptik überarbeitet. Antwort, ob es jetzt gefällt, steht aus.
- 20.12. „Es ruckelt und kostet zu viel Leistung.“ → weniger Teile und Lichter, Grafik-Stufen, Vorräte für Effekte. In Roblox noch nicht nachgemessen – die Zahl unter Profil › Grafik fehlt mir.
- 20.12. „Kisten und Fortschritt viel cooler.“ → Kisten für Coins, Glücksleiste, neuer Film, Tagesgeschenk, Sammlung. Antwort steht aus.
- Die Liste „Bitte in Roblox ansehen“ steht jetzt in `ANSEHEN.md` (33 Fragen, Ja/Nein oder Zahl) – noch unbeantwortet.
