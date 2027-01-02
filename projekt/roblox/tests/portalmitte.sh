#!/bin/sh
# Prüfungen zur Mitte der Portale (02.01.): Wirbel, Motiv, Sog, Annäherung, Durchgang – ohne Sprung, ohne Zuwachs, in den Grenzen. Am Stand davor sind sie rot.
# Ein Lauf, rund eine halbe Minute. Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/portalmitte.sh        (SAAT=<Zahl> für einen anderen Zufall)
# Gegenprobe an einem anderen Stand des Spiels:  PROJEKT=/pfad/zum/alten/stand sh tests/portalmitte.sh
cd "$(dirname "$0")/.." || exit 1
HIER=$(pwd); T=$(mktemp -d); L=${LUAU:-luau}
cd "${PROJEKT:-$HIER}" || exit 1
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Portalmitte: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"

  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  cat "$HIER/tests/portalmitte.test.luau"
} > "$T/t.luau"
cd "$T" && "$L" -O2 --codegen t.luau; rc=$?
rm -rf "$T"
exit $rc
