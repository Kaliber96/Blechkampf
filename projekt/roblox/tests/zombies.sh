#!/bin/sh
# Zombies: Kurven, Laden, Ersatz-Akkus, neue Arten, Lohn, Beitreten und Verlassen, lange Matches – am echten Server mit mehreren Menschen und dem Spieler-Teil.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/zombies.sh    (SAAT=<Zahl> für einen anderen Zufall, LANG_WELLEN=<Zahl> für das lange Match,
#          RECHNEN=1 druckt nur die Tabelle der schnellen Rechnung)
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ zombies: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"; echo "local LANG_WELLEN = ${LANG_WELLEN:-25}"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  cat tools/zombies-rechnen.luau; echo "local NUR_RECHNEN = ${RECHNEN:-nil}"
  cat "${DATEI:-tests/zombies.test.luau}"
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau; rc=$?
rm -rf "$T"
exit $rc
