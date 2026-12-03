# Blechduell – Bestandsaufnahme & Entwicklungsplan

Stand: 03.12.2026 · Grundlage: `Blechduell.html` (1,4 MB, eine einzige Datei)

## 1. Was das Spiel heute ist

Ein 3D-Arena-Shooter mit Robotern, komplett in einer HTML-Datei:

| Bereich | Inhalt |
|---|---|
| Technik | three.js r128 (MIT), PeerJS 1.5.4 (MIT), eigener Code ca. 580 KB in einem `<script>`-Block mit 513 Funktionen |
| Spielmodi | Klassik (Runden + Perk-Karten), Deathmatch, Team-Deathmatch, Gun Game, Blitz, Zombies, Training |
| Welten | 20 Maps mit prozeduralen Texturen, Zufalls-Events (z. B. Nebel) |
| Gegner | Bots in 3 Stärken mit Gitter-Wegfindung |
| Fortschritt | XP/Level, Ränge, Ranked-Punkte, Blech-Pass (50 Stufen), Tagesquests, Tagesbonus, Erfolge |
| Wirtschaft | Coins + Juwelen, Shop mit Tagesangeboten, Kisten, Skins/Hüte/Waffenskins/Spuren/Kill-Effekte/Tänze, Arsenal (Waffen, Aufsätze, Panzer) |
| Online | Lobby per 4-stelligem Code, Host berechnet alles, Freundesliste, Einladungen, Chat (über den öffentlichen PeerJS-Server) |
| Audio | Eigene Klangsynthese mit Hall und Raumklang, eigene Klaviermusik – keine Audiodateien |
| Speichern | `localStorage` + Spielstand-Code (Export/Import) + Cloud-Sync, wenn als Claude-Artefakt geöffnet |
| Sonstiges | Deutsch/Englisch, Grafikstufen, Fadenkreuz-Editor, HUD-Editor, Touch-Steuerung, Admin-Menü |

Der Umfang ist bereits groß, die Optik wirkt im Test hochwertig und einheitlich. **Es fehlt also nicht an Inhalten, sondern an Stabilität, Struktur und Release-Fähigkeit.** Der Plan konzentriert sich deshalb darauf und nicht auf neue Features.

## 2. Was ich tatsächlich getestet habe

Automatisiert mit Chromium (Playwright), **ohne Grafikkarte** (Software-Rendering, 1–4 FPS):

- ✅ Startbildschirm → Menü → Popups → Match starten: alle 7 Modi starten ohne JavaScript-Fehler.
- ✅ Laufen (W) und Schießen (F-Taste) wirken sich im Spiel aus.
- ✅ Neue Geld-/Admin-Codes, Fehlercode, Tagessperre und „AUS“ funktionieren.
- ⚠️ Schießen per Maustaste hat headless nicht ausgelöst – vermutlich wegen Pointer-Lock, der ohne echten Browser fehlt. **Auf echter Hardware nicht geprüft.**
- ❌ Nicht testbar hier: echte Framerate, Online-Spiel (PeerJS-Server ist aus dieser Umgebung gesperrt), Touch-Geräte, Langzeit-Speicherverbrauch, ganze Matches bis zum Ende.

## 3. Gefundene Probleme (priorisiert)

### P1 – Kritisch für eine Veröffentlichung

1. **Codes sind für jeden auslesbar.** Alles läuft im Browser des Spielers. Die Codes sind nur als 32-Bit-Hash gespeichert; den kann man in Sekunden durchprobieren, oder man ändert einfach den Code. Für Einzelspieler-Cheats ist das egal – für Coins/Juwelen und vor allem Admin-Kräfte in **Online**-Matches (Clients melden ihre Admin-Kräfte an den Host) ist es ein Fairness-Problem. → Entscheidung nötig (siehe Abschnitt 5).
2. **Online hängt an fremden Gratis-Diensten:** öffentlicher PeerJS-Server `0.peerjs.com`, Gratis-TURN `openrelay.metered.ca`, Google-STUN. Keine Verfügbarkeitsgarantie, nicht für öffentliche Spiele gedacht.
3. **Google Fonts werden live von Google geladen** (Bungee, Rubik). Offline fehlen die Schriften; in Deutschland ist das zudem datenschutzrechtlich heikel (IP-Übertragung an Google ohne Einwilligung, LG München 2022). → Schriften (SIL OFL) lokal einbetten.
4. **Kein eigenständiger Build:** nur eine HTML-Datei, kein Installer, kein Icon für Windows, keine Offline-Garantie.
5. **Spielstand ohne Sicherung:** Ist der gespeicherte JSON-Text beschädigt, startet das Spiel stillschweigend mit einem neuen Spielstand und überschreibt den alten beim nächsten Speichern. Keine Versionsnummer im Spielstand, kein Backup.

### P2 – Gameplay- und Technikfehler

6. **Zeitlupe auf langsamen PCs:** Der Zeitschritt ist auf 33 ms begrenzt (`dt=Math.min(.033,…)`). Unter 30 FPS läuft das ganze Spiel langsamer statt Bilder auszulassen; im Online-Modus bremst ein langsamer Host alle. Physik/Bewegung hängen von der Framerate ab. → Fester Simulationsschritt mit Akkumulator.
7. **Übersetzung bricht Texte:** Englisch wird per Wort-Ersetzung im fertigen Text erzeugt. Ergebnis z. B. „Schon abgeholt – wieder möglich in 23 h ago 60 min ago“, „on PC: Taste P“. Englische Browser bekommen automatisch diese Mischsprache. → Schlüsselbasierte Übersetzungen.
8. **Countdown-Rundung:** „23 Std. 60 Min.“ statt „24 Std. 0 Min.“ (`Math.ceil` bei den Minuten).
9. **Erster Start wirkt überladen:** Splash → Sonderangebot-Popup → Tagesbonus → Menü, bevor man je gespielt hat. Kein Tutorial für neue Spieler.
10. **Fehler beim Rendern werden pro Frame nur in die Konsole geschrieben** – bei einem Dauerfehler läuft das Spiel mit eingefrorenem Bild weiter, ohne Hinweis.

### P3 – Fehlende Release-Funktionen

11. Tastenbelegung nicht änderbar, kein Gamepad, kein Vollbild-Schalter, keine Y-Achsen-Invertierung im Menü, keine Auflösungsskalierung/FPS-Grenze.
12. Keine Credits-/Lizenzseite (three.js, PeerJS, Schriften müssen genannt werden).
13. Code-Kommentare mit Fremdmarken („Brawl-Stars-Stil“) – für Release entfernen; die Optik selbst prüfe ich auf zu große Nähe.
14. Cloud-Sync funktioniert nur innerhalb von Claude (`window.claude`). In einer eigenständigen Version fällt er ersatzlos weg – der Text „Mit deinem Claude-Konto verbunden“ muss dann verschwinden.
15. Code-Struktur: 580 KB in einem Block, kaum Leerzeilen, keine Tests. Jede Änderung ist riskant. → Aufteilen in Module + Build-Schritt, der wieder eine einzelne Datei erzeugen kann.

## 4. Entwicklungsplan

Jede Phase endet mit Tests; nichts wird ohne Grund umgebaut.

**Phase 0 – Grundlage (klein, sofort)**
- Git-Repository (✅ angelegt), Test-Hook und automatisierte Smoke-Tests (Start, alle Modi, Speichern/Laden, Codes).

**Phase 1 – Stabilität** (✅ erledigt, siehe `CHANGELOG.md`; der Pointer-Lock-Verdacht hat sich als reines Testumgebungs-Problem herausgestellt – Maus-Schießen funktioniert)
- Spielstand: Versionsnummer, Backup-Kopie, Wiederherstellung statt stillem Zurücksetzen.
- Fester Simulationsschritt (Punkt 6) – vorsichtig, mit Vorher/Nachher-Vergleich.
- Countdown-Rundung, sichtbare Fehlermeldung bei Render-Fehlern.
- Pointer-Lock-Fallback, damit Schießen nie blockiert ist.

**Phase 2 – Eigenständigkeit** (✅ erledigt bis auf eigenen Online-Server – Online ist als Beta gekennzeichnet; Handy als Web-App statt APK)
- Schriften lokal, Lizenz-/Credits-Seite.
- Desktop-Build (Vorschlag: **Electron** oder das schlankere **Tauri**) als portable `.exe` + Installer mit Icon; zusätzlich weiterhin als Web-Version spielbar.
- Online: eigener kleiner Signalisierungsserver oder klar als „Beta“ kennzeichnen.

**Phase 3 – Spielerführung & Optionen** (✅ Tutorial, Popups erst nach dem ersten Spiel, Tastenbelegung, Vollbild, Y-Umkehr, Sichtfeld, FPS-Anzeige, Grafikstufe „Ultra“ · offen: Gamepad, FPS-Limit, saubere Übersetzung)
- Kurzes interaktives Tutorial beim ersten Start; Popups erst nach dem ersten Match.
- Tastenbelegung, Vollbild, Invertieren, Auflösungsskalierung, FPS-Limit, Gamepad.
- Saubere Übersetzung.

**Phase 4 – Feinschliff & Balance** (begonnen: Zombie-Modus erweitert, höhere Auflösung, abgerundete/natürlichere Karten, mehr Animationen – siehe `CHANGELOG.md`)
- Balance von Waffen/Perks/Bots anhand von Testdaten, Wirtschaft (Coin-Mengen vs. Preise) durchrechnen.
- Performance-Messung auf echter Hardware (das musst du oder ein Tester machen – hier gibt es keine GPU).

**Phase 5 – Release**
- Versionsnummer, Changelog, README, Store-Seite (z. B. itch.io), finale Asset-/Lizenzprüfung.
