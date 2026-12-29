#!/bin/sh
# Kartenbild-Prüfungen: das neue Aussehen einzelner Karten (src/shared/Kartenbild.luau, BildPolar, BildNeon, BildRost, BildStadt; src/client/Kartenlicht.luau, src/client/Anbau.luau).
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/kartenbild.sh      (SAAT=<Zahl> für einen anderen Zufall, KARTEN=Großstadt,Werkhalle prüft nur die Bilder dieser Karten, SPIELEREIEN=true lässt die kleinen Dinge an den Wänden stehen: gut, um nach Flimmern zu sehen)
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
# Passen default.project.json und StoffDaten.luau zu tools/stoffe.json (Bilder, Kachel, mittlere Farbe)? Braucht Python; das von macOS wird nicht gestartet (es fragt nach Entwicklerwerkzeugen)
P=${PY:-$(command -v python3)}
if [ -n "$P" ] && [ "$P" != /usr/bin/python3 ]; then "$P" -X utf8 -I tools/stoffe.py pruefen || { echo "✗ Kartenbild-Prüfung: Stoffe passen nicht"; rm -rf "$T"; exit 1; }
else echo "Hinweis: tools/stoffe.py pruefen übersprungen (kein Python, PY=/pfad/zu/python3 setzen)"; fi
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Kartenbild-Prüfung: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo "local NUR_KARTEN = \"${KARTEN:-}\""
  echo "local MIT_SPIELEREIEN = ${SPIELEREIEN:-false}"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local PROJEKT = [=====['; cat default.project.json; echo ']=====]' # die echten Stoffe stehen nur dort
  echo 'local HAUPTSKRIPT = [=====['; cat src/client/Main.client.luau; echo ']=====]'
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  cat "tests/${TEIL:-kartenbild}.test.luau" # TEIL: andere Prüfung im selben Aufbau (tests/hausboden.sh)
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau; rc=$?
rm -rf "$T"
exit $rc
