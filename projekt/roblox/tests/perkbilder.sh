#!/bin/sh
# Bilder der Fähigkeiten (src/client/PerkBild.luau): Füllt jedes Motiv seinen Kasten, wird nichts abgeschnitten, bleibt es unter der Teile-Grenze?
# Rechnet jedes Teil durch die Kamera des Bildes (kein Studio nötig). Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/perkbilder.sh      (ZEIG=1 nennt die Werte jedes Bildes; Gegenprobe am alten Stand:  PROJEKT=/pfad/zum/alten/stand sh tests/perkbilder.sh)
cd "$(dirname "$0")/.." || exit 1
HIER=$(pwd); T=$(mktemp -d); L=${LUAU:-luau}
cd "${PROJEKT:-$HIER}" || exit 1
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Perkbilder-Prüfung: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo "local ZEIG = ${ZEIG:-0} == 1"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  cat "$HIER/tests/perkbilder.test.luau"
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau; rc=$?
rm -rf "$T"
exit $rc
