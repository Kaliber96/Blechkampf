# Blechduell auf Steam

Dieser Ordner enthält die Steam-Fassung von Blechduell: ein eigenes Programmfenster (wie die PC-Version in `desktop/`),
das zusätzlich mit Steam spricht.

## Was die Steam-Fassung anders macht

| | Web, Handy, Launcher | Steam |
|---|---|---|
| Admin-Menü und Admin-Code | ja | **nein** – der Code gilt als falscher Code, ein gespeicherter Admin-Schlüssel wird gelöscht, Admin-Kräfte von Gästen in der eigenen Lobby zählen nicht, Freunde können das Konto nicht ändern |
| Belohnungs-Codes | ja | **nein** (gelten als falscher Code) |
| Daily-Code (ab Level 25, steht im Hauptmenü) | 1.500, am Wochenende 2.500 Coins | **eigenes Wort** (jeden Tag ein anderes als im Web), immer 1.500 Coins |
| Spielstand | im Browser | eigener Ordner `Blechduell-Steam`, Spielstand zusätzlich als Datei `spielstand.json`, damit Steam Cloud ihn auf jeden PC mitnimmt |
| Erfolge | im Spiel | im Spiel **und** bei Steam (Name bei Steam: `BD_` + Kennung, z. B. `BD_K1`) |
| Fenster | Browser | Vollbild (F11 oder Alt+Enter wechselt), Knopf „Spiel beenden“ |
| Online spielen | mit allen | mit allen – Browser, Handy (auch iPhone), Launcher und Steam spielen zusammen, solange alle dieselbe Version haben |

Technisch: Im Spiel steht `const STEAM=0;`. `tools/prepare-steam.js` setzt beim Bauen eine Kopie auf `1` – die Spiel-Datei selbst
(Web, Handy, Launcher) bleibt immer bei `0`.

## Bauen

```
cd projekt
npm ci
npm run build:steam
```

Ergebnis:
- `dist-steam/win-unpacked/` – Windows (64 Bit), Startdatei `Blechduell.exe`
- `dist-steam/linux-unpacked/` – Linux (64 Bit), Startdatei `blechduell`

Beide Ordner werden so, wie sie sind, zu Steam hochgeladen (siehe unten). Nie ins Repository legen (`steam-app/` und
`dist-steam/` stehen in `.gitignore`). macOS wird nicht gebaut.

**App ID:** Steam vergibt sie beim Anlegen der App. Eintragen in `steam/steam.json` (`"appId": 1234560`) oder beim Bauen
mitgeben: `BD_STEAM_APPID=1234560 npm run build:steam`. Steht dort 0, nimmt das Programm die App ID, die Steam beim Start
mitgibt. Ohne laufendes Steam startet das Spiel trotzdem – nur ohne Steam-Erfolge.

**Prüfen:** `npm run test:steam` (braucht `xvfb`). Prüft das Spiel ohne Admin, baut die Steam-Fassung und startet sie im
Programmfenster mit einer nachgebauten Steam-Schnittstelle (Spielstand-Datei, Erfolge).

## Was Kaliber96 in Steamworks erledigen muss

Das kann niemand sonst für dich machen – es braucht dein Konto, deine Bank- und Steuerdaten.

1. **Konto:** https://partner.steamgames.com – als Steamworks-Partner anmelden, Steuer- und Bankdaten angeben,
   Steam-Direct-Gebühr (100 US-Dollar je Spiel) bezahlen. Danach bekommst du eine App ID.
2. **App ID eintragen** (siehe oben) und neu bauen. Oder mir die App ID sagen.
3. **Startdatei festlegen:** Steamworks → App-Verwaltung → Installation → Allgemein → Startoptionen:
   - Windows: `Blechduell.exe`
   - Linux: `blechduell`
4. **Erfolge eintragen:** Steamworks → App-Verwaltung → Statistiken & Erfolge → Erfolge. Für jede Zeile aus
   `steam/erfolge.csv` (lässt sich mit Excel öffnen) einen Erfolg anlegen:
   - „API-Name“ = Spalte „Steam-Name“ (genau so, z. B. `BD_K1`) – daran erkennt das Spiel den Erfolg.
   - Name und Beschreibung auf Deutsch und Englisch aus der Liste.
   - Bild „erreicht“ = `erfolge-bilder/<Steam-Name>.png`, Bild „nicht erreicht“ = `erfolge-bilder/<Steam-Name>_grau.png`
     (je 64 × 64 Pixel).
   - Danach „Änderungen veröffentlichen“.
   Es sind 76 Erfolge. Wenn im Spiel neue dazukommen: `node tools/steam-erfolge.js` erstellt Liste und Bilder neu.
5. **Steam Cloud (Spielstand auf jedem PC):** Steamworks → App-Verwaltung → Steam Cloud:
   - Speicherplatz je Spieler z. B. 10 MB, Anzahl Dateien z. B. 10.
   - „Auto-Cloud“ einschalten und Pfade eintragen:
     - Windows: Stammordner `WinAppDataRoaming`, Unterordner `Blechduell-Steam`, Muster `spielstand.json`
     - Linux: Stammordner `LinuxHome`, Unterordner `.config/Blechduell-Steam`, Muster `spielstand.json`
   - Nur diese eine Datei – die übrigen Dateien im Ordner gehören zum Programmfenster.
   - Diese Pfade danach nicht mehr ändern: Sonst findet Steam die Spielstände der Spieler nicht mehr.
6. **Hochladen (SteamPipe):** In Steamworks je ein Depot für Windows und Linux anlegen, dann mit dem Steamworks-SDK
   (`steamcmd` oder dem SteamPipe-Programm) den Inhalt von `dist-steam/win-unpacked` bzw. `dist-steam/linux-unpacked`
   hochladen und den Build auf einen Zweig setzen (erst `beta` zum Ausprobieren, dann `default`).
7. **Preis: kostenlos** (Wunsch von Kaliber96) – in Steamworks beim Preis „kostenlos“ wählen. Die 100 US-Dollar Gebühr bekommt man erst ab 1.000 US-Dollar Umsatz zurück, bei einem kostenlosen Spiel also nicht.
8. **Shopseite:** Texte, Bilder (Kapselbilder in festen Größen), mindestens 5 Bildschirmfotos, Trailer, Altersfreigabe-Fragebogen.
   Die Seite muss von Valve geprüft werden; zwischen Bezahlen der Gebühr und Veröffentlichung liegen mindestens 30 Tage.
9. **Vor dem Veröffentlichen selbst ausprobieren:** über Steam starten, einen Erfolg holen (z. B. „Erstes Blech“),
   Steam-Fenster im Spiel (Umschalt+Tab), auf einem zweiten PC prüfen, ob der Spielstand mitkommt.

## Was hier nicht geprüft werden konnte

- Echte Steam-Erfolge, das Steam-Fenster im Spiel (Umschalt+Tab) und Steam Cloud – dafür braucht es Steam und die App ID.
  Geprüft ist nur der Weg bis zur Steam-Schnittstelle (mit einer nachgebauten Schnittstelle).
- Die Windows-exe läuft hier nicht (kein Windows). Gebaut und auf Inhalt geprüft ist sie; gestartet wurde die Linux-Fassung.
- Die exe ist nicht digital signiert. Für Steam ist das nicht nötig, Windows-Virenscanner melden unsignierte Programme aber manchmal.

## Wichtig bei jedem Update: auch zu Steam hochladen

Alle Fassungen spielen zusammen, aber nur mit derselben Version. Ein Update auf der Website haben Browser und Handy sofort;
Steam-Spieler bekommen es erst, wenn der neue Build bei Steam hochgeladen ist (`npm run build:steam`, dann Schritt 6).
Bis dahin können Steam-Spieler nicht mit den anderen spielen (das Spiel meldet dann einen Versionsunterschied).

## Spielstand aus dem Browser mitnehmen

Die Steam-Fassung hat einen eigenen Ordner (`Blechduell-Steam`, getrennt von der PC-Version aus dem Launcher) und fängt mit einem eigenen Spielstand an. Wer seinen alten mitnehmen will, nutzt im Spiel den
Spielstand-Code (im Browser kopieren, in der Steam-Fassung einfügen).

## Bekannte Grenze

In einer gemischten Lobby, in der ein Web-Spieler Gastgeber ist und Admin hat, kann die Steam-Fassung dessen Admin-Kräfte
nicht verhindern – der Gastgeber rechnet das Match. Ist ein Steam-Spieler Gastgeber, zählen Admin-Kräfte von Gästen nicht.
