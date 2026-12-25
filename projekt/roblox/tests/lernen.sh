#!/bin/sh
# Lernende Bots (src/server/Lernen.luau): Messwerk an künstlichen Menschen, Spielstile, Wege, Speichern, Besitzer-Schalter, Rechenzeit.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/lernen.sh      (SAAT=<Zahl> für einen anderen Zufall)
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ lernen: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
# Zwei Teile, jeder für sich: 1 = Messwerk, Stile, Speicher, Wege, Rechenzeit; 2 = ein ganzes Match mit dem echten Server
for TEIL in 1 2; do
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR, TEIL = false, $TEIL"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  cat tests/lernen.test.luau
} > "$T/t.luau"
(cd "$T" && "$L" --codegen -O2 t.luau) || { rc=$?; rm -rf "$T"; exit $rc; }
done
rm -rf "$T"
