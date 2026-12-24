#!/bin/sh
# Zierwerk-Prüfungen: alles, was jeder Rechner sich selbst dazubaut – Schatten am Boden, Mittelbild, Fenster-Schmuck, Leuchttafeln, Landschaft, Vögel – und die Grafik-Automatik.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/zierwerk.sh      (SAAT=<Zahl> für einen anderen Zufall, KARTEN=1,5,10 für nur diese Karten)
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
# Ohne TEIL laufen beide Hälften nebeneinander (TEIL=1 alle Karten, TEIL=2 Grafik-Automatik, Häppchen, Schatten der Roboter und Einzelfälle)
if [ -z "$TEIL" ]; then
  TEIL=1 sh tests/zierwerk.sh > "$T/1" 2>&1 & A=$!
  TEIL=2 sh tests/zierwerk.sh > "$T/2" 2>&1 & B=$!
  wait $A; ra=$?; wait $B; rb=$?
  cat "$T/1" "$T/2"; rm -rf "$T"
  [ $ra = 0 ] && [ $rb = 0 ]; exit $?
fi
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Zierwerk-Prüfung: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo "local NUR_KARTEN = \"${KARTEN:-}\""
  echo "local TEIL = $TEIL"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  cat tests/zierwerk.test.luau
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau; rc=$?
rm -rf "$T"
exit $rc
