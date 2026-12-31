#!/bin/sh
# Raketenkrieg „Alle gegen alle“: 1. ein Match mit einem Menschen und sieben Bots über den echten Server, dazu Anzeige und Menü; 2. acht Bots unter sich;
# 3. und 4. Gegenproben (eine Stellung steht in einem Haus / Kernschaden gilt auch von einem selbst): Dann muss die Prüfung rot werden.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/rkalle.sh      (SAAT=<Zahl> für einen anderen Zufall)
cd "$(dirname "$0")/.." || exit 1
if [ -z "${TEIL:-}" ]; then
  TEIL=1 sh tests/rkalle.sh || exit 1
  TEIL=2 sh tests/rkalle.sh || exit 1
  for g in ort selbst; do
    if TEIL=2 KURZ=1 GEGEN=$g sh tests/rkalle.sh > /dev/null 2>&1; then echo "  ✗ Gegenprobe „$g“ blieb grün"; exit 1; fi
    echo "  ✓ Gegenprobe „$g“ wird rot"
  done
  echo "rkalle: alles bestanden"; exit 0
fi
T=$(mktemp -d); L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ rkalle: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
gegen() {
  case "${GEGEN:-}:$1" in
    ort:src/shared/RkAlle.luau) sed 's/{ -174, 187 }/{ -174, 150 }/' "$1";;
selbst:src/server/Raketen.luau) awk '{ print } /^local function gegner\(/ { print "\tif true then return true end" }' "$1";;
    *) cat "$1";;
  esac
}
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo "local TEIL, KURZ, DEBUG = ${TEIL}, ${KURZ:-0} == 1, ${DEBUG:-0} == 1"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; gegen "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  cat tests/rkalle.test.luau
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau; rc=$?
rm -rf "$T"
exit $rc
