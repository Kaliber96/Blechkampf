#!/bin/sh
# Zombies, minikarte: siehe tests/minikarte.test.luau – die Minimap am Bildschirm eines Spielers
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/minikarte.sh    (SAAT=<Zahl> für einen anderen Zufall)
cd "$(dirname "$0")/.." || exit 1
rc=0
for FINGER in false true; do # einmal am PC, einmal mit Fingern
T=$(mktemp -d); L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ minikarte: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/shared/Sprachen/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  echo 'M.mitBild = true'
  echo "local FINGER, DBG = $FINGER, ${DBG:-false}"
  cat tests/zmhilfe.luau
  cat "${DATEI:-tests/minikarte.test.luau}"
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau || rc=1
rm -rf "$T"
cd - > /dev/null || exit 1
done
exit $rc
