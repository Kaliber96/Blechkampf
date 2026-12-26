#!/bin/sh
# Effekte überall: jede Stelle aus Effekthalle.luau und Effektkampf.luau gibt Ton UND sichtbares Echo, und die Obergrenzen halten (ohne Roblox, rund zehn Sekunden).
# Aufruf:  LUAU=/pfad/zu/luau sh tests/effekte.sh      (SAAT=<Zahl>; Gegenprobe am alten Stand:  PROJEKT=/pfad/zum/alten/stand sh tests/effekte.sh)
#          STUMM=1 schaltet Töne und Teilchen der neuen Stellen ab: Dann muss jede Stelle einzeln durchfallen (zweite Gegenprobe)
cd "$(dirname "$0")/.." || exit 1
HIER=$(pwd); T=$(mktemp -d); L=${LUAU:-luau}
cd "${PROJEKT:-$HIER}" || exit 1
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Effekte-Prüfung: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo "local STUMM = ${STUMM:-0} == 1"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end return nil end'
  cat "$HIER/tests/effekte.test.luau"
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau; rc=$?
rm -rf "$T"
exit $rc
