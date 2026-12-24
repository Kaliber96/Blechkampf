#!/bin/sh
# Sprachen-Prüfungen: Tabellen (vollständig, gleiche Platzhalter), Übersetzer (Satzmuster, Zahlen, Namen, Tempo), Gebiete, Fenster „Sprache wählen“,
# sofortiger Wechsel, Speichern auf dem Server und Ladebild. Server und Spieler-Teil starten wie im Ablauf-Test, danach nur diese Prüfungen (Sekunden).
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 2b) Lobby“). Braucht „luau“.
# Zwei Läufe: 1. alle Prüfungen (Spieler aus Deutschland, neuer Spielstand)  2. kurz: Spieler aus Frankreich, der beim letzten Besuch Japanisch gewählt hat
# Aufruf:  LUAU=/pfad/zu/luau sh tests/sprachen.sh        (SAAT=<Zahl> für einen anderen Zufall)
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 2b) Lobby' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Marke „-- 2b) Lobby“ fehlt in tests/spiel.test.luau"; exit 1; }
rc=0
# Jede eigene Anzeige braucht AutoLocalize = false, sonst übersetzt Roblox noch einmal darüber
OHNE=$(awk '
  FNR == 1 { offen = "" }
  offen != "" { if ($0 ~ /AutoLocalize = false/) offen = ""; else if (++n > 3) { print offen; offen = "" } }
  /(neu|Instance\.new)\("(ScreenGui|SurfaceGui|BillboardGui)"/ && !/AutoLocalize = false/ { offen = FILENAME ":" FNR; n = 0 }
' $(find src -name '*.luau' | sort))
# Der Zielkreis im Raketenkrieg besteht nur aus Formen; sobald dort Text dazukommt, gilt die Regel auch für ihn
grep -q 'TextLabel\|TextButton' src/client/Raketenbild.luau || OHNE=$(echo "$OHNE" | grep -v '^src/client/Raketenbild.luau:')
if [ -n "$OHNE" ]; then echo "  ✗ Anzeigen ohne AutoLocalize = false: "$OHNE; rc=1; else echo "  ✓ Alle eigenen Anzeigen haben AutoLocalize = false"; fi
cp tests/mock.luau "$T/mock.luau"
kopf() {
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
}
{
  for f in src/shared/*.luau src/shared/Sprachen/*.luau src/server/*.luau src/client/*.luau src/first/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  cat tests/sprachen.test.luau
} > "$T/rest.luau"
{ kopf; echo 'local ZWEITER_BESUCH = false'; cat "$T/rest.luau"; } > "$T/t.luau"
{ kopf
  echo 'local ZWEITER_BESUCH = true'
  echo 'M.game:GetService("LocalizationService").RobloxLocaleId = "fr-fr"'
  echo 'M.lager["u1001"] = { coins = 100, xp = 0, sprache = "ja" }'
  cat "$T/rest.luau"; } > "$T/t2.luau"
cd "$T" || exit 1
"$L" t.luau || rc=1
"$L" t2.luau > zwei.txt 2>&1 || rc=1
sed -n '/^Zweiter Besuch/,$p' zwei.txt
grep -q '^Zweiter Besuch' zwei.txt || { cat zwei.txt; rc=1; }
rm -rf "$T"
exit $rc
