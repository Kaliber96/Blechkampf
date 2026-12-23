# Baustellen – Blechduell für Roblox

Je Bereich: Stand, größte Schwäche, nächster Schritt. Höchstens 45 Zeilen. Reihum arbeiten: Jeder Bereich kommt dran, bevor einer zum zweiten Mal drankommt.
Die Schwächen stammen aus dem Code (22.12.) – vor dem Bauen kurz nachprüfen.

| Nr. | Bereich | Stand | Größte Schwäche | Nächster Schritt | Zuletzt |
|---|---|---|---|---|---|
| 1 | Erster Eindruck | Ladebild, erste Schritte, 3-2-1, Karte mit Spielart und Ziel, Blick beim Einstieg geradeaus ins Freie, Gesten in der Lobby | Noch kein echter Neuling hat zugesehen | Beim ersten Test zuschauen, wo jemand hängen bleibt | R-3.1 |
| 2 | Grafik | Natürliches Licht mit Wolken, Nachthimmel glüht am Horizont, Metall spiegelt; schlanke Roboter mit Gesten und natürlichem Gang, 53 eigene Skins und 27 runde Hüte mit Licht und Bewegung, Stoffe in echten Farben | Trefferzone etwas breiter als das Bild | Laufen am Bildschirm mit eigenen Augen prüfen | R-2.3 |
| 3 | Karten, Lobby | 20 Karten mit Horizont je Welt, Tribünen, Tafel, Pflanzen und Kleinkram, eingerichtete Lobby mit Kojen; große Karten gleichmäßig bebaut; Schmuck je Welt auf den großen Wänden; 2 bis 4 Häuser je Karte zum Hineingehen; aller Wandschmuck steht oder hängt | Kein Haus hat ein Obergeschoss | Eine Karte mit begehbarem Obergeschoss ausprobieren | R-2.9 |
| 4 | Waffen, Bewegung | 11 eigene Modelle mit Armen, weiche Federn, Rückstoß je Waffe, Mündungsfeuer, Leuchtspur, Aufblitzen des Getroffenen, Kugeln zischen vorbei; Maus langsamer im Zielfernrohr | Wie sich der Rückstoß in der Hand anfühlt, sagt kein Test | Rückmeldung von Kaliber96 abwarten | R-3.2 |
| 5 | Ton | 88 echte Töne und Musikstücke aus dem Creator Store, Nachhall je Karte, Publikum, Herzschlag, Schritte je Boden, Regler | Lautstärken nur gemessen, nicht mit Ohren abgestimmt | Rückmeldung von Kaliber96 abwarten | R-3.0 |
| 6 | Anzeige, Bedienung | Menü mit 3D-Bildern, Rangliste mit Podest, Handy: Zielen beim Feuern; gehaltene Tasten gelten auch nach dem Nachladen; Texte nennen am Controller seine Tasten | Handy und Controller nie auf echtem Gerät geprüft | Test am Handy | R-2.9 |
| 7 | Spielarten | 7 Spielarten mit Siegerehrung am Ende, Zuschauen in Klassik und Zombies, 3D-Bild für alle 44 Fähigkeiten; gleich große Teams, Nachzügler holen in Klassik auf | Noch nie mit 8 echten Spielern je Spielart gespielt | Nach dem ersten Test Regeln nachstellen | R-2.9 |
| 8 | Bots, Zombies | Wege, Wachen, Stärke nach Können des Spielers; der Server bewegt sie selbst; Zombies mit eigener Gestalt und eigenem Gang, Boss alle 5 Wellen | Ob die Stärke passt, zeigt erst ein echtes Match | Nach dem ersten Test `K.KOENNEN` in `Kampf.luau` nachstellen | R-3.1 |
| 9 | Fortschritt, Kisten | XP sofort im Match, Belohnungstafel mit nächsten Zielen, Level-Straße, Gesten als Level-Belohnung, 6 Lacke je Waffe, Pech-Schutz, faire Angebote, Bonus-Kisten nach Pass-Stufe 50, Portale passend zu den Aufgaben, Chancen in Prozent, eigene Bilder für Coins, Juwelen, Pass-Punkte | Ob das Tempo beim Aufsteigen passt, weiß nur, wer länger spielt | Nach dem ersten Test nachstellen (`tools/fortschritt-rechnen.luau`) | R-3.1 |
| 10 | Technik | Spielstand lädt nach und wird nie überschrieben; Schummel-Schutz für Laufen, Mauern, Fliegen, Feuerrate und Trefferort; durch Wände trifft niemand mehr; Fehlalarm am Rand von Sperren und Fässern behoben | Ein Sprung aufs Dach fällt erst ab rund 10 Studs Höhe auf; dicht über dem Boden bleiben rund 3 s ungeprüft | Mit 8 echten Spielern messen | R-3.2 |
| 11 | Echte Spieler | Mit 2 Spielern in Studio geprüft, auch mit 4G-Verzögerung: Treffer, Gesten, Skins, Siegertreppchen; Lohn beim Verlassen, Bestenliste, Texte und Bilder für die Roblox-Seite, Untätige warten in der Lobby | Kein Test mit 8 echten Spielern | Test nach ROBLOX-SEITE.md | R-3.2 |

## Offene Hänger der Bots

Orte und Zahlen stehen im `README.md` unter „Offene Hänger-Stellen“ (höchstens 2 Runden je Sitzung dafür).
