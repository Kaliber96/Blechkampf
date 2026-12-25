# Baustellen – Blechduell für Roblox

Je Bereich: Stand, größte Schwäche, nächster Schritt. Höchstens 45 Zeilen. Reihum arbeiten: Jeder Bereich kommt dran, bevor einer zum zweiten Mal drankommt.
Die Schwächen stammen aus dem Code (24.12.) – vor dem Bauen kurz nachprüfen.

| Nr. | Bereich | Stand | Größte Schwäche | Nächster Schritt | Zuletzt |
|---|---|---|---|---|---|
| 1 | Erster Eindruck | Ladebild in 22 Sprachen, erste Schritte, 3-2-1, Karte mit Spielart und Ziel, Blick beim Einstieg geradeaus ins Freie, Gesten in der Lobby, neue Portale | Noch kein echter Neuling hat zugesehen | Beim ersten Test zuschauen, wo jemand hängen bleibt | R-3.3 |
| 2 | Grafik | Schlanke Roboter mit Gesten und natürlichem Gang, 54 neu gebaute Skins mit je eigener Figur, 27 Hüte, 36 neu animierte Auren, 21 Schussfarben, runde Arme mit Handschuhen; gesprühte Motive statt einfacher Symbole; alle 44 Fähigkeiten-Bilder, Coins und Juwelen neu gezeichnet | Vieles nur im eigenen Malprogramm gesehen, noch nicht in echtem Roblox | Jede Karte in Studio ansehen | R-3.8 |
| 3 | Karten, Lobby | 20 Karten mit Landschaft bis zum Horizont, 140 eingerichteten Zimmern hinter Fenstern, verputzten und zerschossenen Mauern; alles Sichtbare hält auf (4.500 Hüllen); Portale mit Schlund, Klauen und Teilchen je Spielart | Kein Haus hat ein Obergeschoss | Eine Karte mit begehbarem Obergeschoss ausprobieren | R-3.5 |
| 4 | Waffen, Bewegung | Laufen, Springen und Landen neu animiert; 11 eigene Modelle, weiche Federn, Rückstoß je Waffe, spitzes Mündungsfeuer, Leuchtspur in 21 Farben; Kopftreffer zählen bis zum Kinn | Wie sich der Rückstoß in der Hand anfühlt, sagt kein Test | Rückmeldung von Kaliber96 abwarten | R-3.7 |
| 5 | Ton | 88 echte Töne und Musikstücke aus dem Creator Store (25 davon neu für den Raketenkrieg), Nachhall je Karte, Publikum, Herzschlag, Schritte je Boden, Regler | Lautstärken nur gemessen, nicht mit Ohren abgestimmt | Rückmeldung von Kaliber96 abwarten | R-3.3 |
| 6 | Anzeige, Bedienung | Neue Kampf-Anzeige mit Roboterkopf und Waffe, Fähigkeiten-Wahl als klares Glas, Glas-Knöpfe und -Fenster, Rot statt Gelb, Seltenheit an der Farbe erkennbar, Zerstört-Tafel mit Balken, 22 Sprachen wählbar (alle Menüseiten in Studio durchlaufen, jeder Text passt), Handys mit Aussparung | Handy und Controller nie auf echtem Gerät geprüft | Test am Handy | R-3.5 |
| 7 | Spielarten | 7 Spielarten; Raketenkrieg mit neuen Basen, neun selbst lenkbaren Raketen, Menü am Bildrand, Kamera beim Fall des Kerns; Siegerehrung auf der Bühne mit Rangliste | Noch nie mit 8 echten Spielern je Spielart gespielt | Nach dem ersten Test Regeln nachstellen | R-3.7 |
| 8 | Bots, Zombies | Bots lernen von selbst aus echten Matches (nur Mittelwerte, ohne Namen), sechs Grundstile bis dahin; Wege, Wachen, Deckung, Rückzug, Rücksicht auf Neulinge, Stärke nach Können des Spielers; der Server bewegt sie selbst; Zombies springen auf Dächer und schlagen nicht mehr durch Wände | Ob die Stärke passt, zeigt erst ein echtes Match | Nach dem ersten Test `K.KOENNEN` in `Kampf.luau` nachstellen | R-4.0 |
| 9 | Fortschritt, Kisten | Fünf Truhen mit eigener Form und eigenem Film, dazu die Drachentruhe mit sicherer mythischer Aura; XP sofort im Match, Belohnungstafel, Level-Straße, Meisterschaft je Waffe und Spielart, Erfolge in Stufen, Tagesshop, Auren und Schussfarben als neue Ziele, Kisten mit Pech-Schutz, mythischer Skin am Ende des Pass+ | Ob das Tempo beim Aufsteigen passt, weiß nur, wer länger spielt | Nach dem ersten Test nachstellen (`tools/fortschritt-rechnen.luau`) | R-3.9 |
| 10 | Technik | Spielstand lädt nach und wird nie überschrieben; Schummel-Schutz prüft den Weg auch im Augenblick des Schusses; die Nachbildung lehnt ab, was echtes Roblox ablehnt; „Auto“ entlastet in kleinen Schritten; die Wegsuche ist auf viele Takte verteilt | Ein Sprung aufs Dach fällt erst ab rund 10 Studs Höhe auf | Mit 8 echten Spielern messen | R-3.5 |
| 11 | Echte Spieler | Mit 2 Spielern in Studio geprüft, auch mit 4G-Verzögerung: Treffer, Gesten, Skins, Siegertreppchen; Lohn beim Verlassen, Bestenliste, Texte und Bilder für die Roblox-Seite | Kein Test mit 8 echten Spielern | Test nach ROBLOX-SEITE.md | R-3.2 |

## Offene Hänger der Bots

Orte und Zahlen stehen im `README.md` unter „Offene Hänger-Stellen“ (höchstens 2 Runden je Sitzung dafür).
