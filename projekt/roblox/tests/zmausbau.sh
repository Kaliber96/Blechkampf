#!/bin/sh
# Zombies, zmausbau: zuerst tests/zmausbau.test.luau (am echten Server auf der echten Karte), dann tests/zmausbaubild.test.luau (am Bildschirm eines Spielers)
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/zmausbau.sh    (SAAT=<Zahl> für einen anderen Zufall)
cd "$(dirname "$0")/.." || exit 1
L=${LUAU:-luau}; ORT=$(pwd); ALLES=0
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ zmausbau: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
for REIHE in ${REIHEN:-zmausbau zmausbaubild}; do
cd "$ORT" || exit 1
T=$(mktemp -d)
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
  echo 'workspace:SetAttribute("StillSek", 1e6)' # hier steht jeder lange still
  [ "$REIHE" = zmausbaubild ] && echo "M.mitBild = true"
  cat tests/zmhilfe.luau
  cat "tests/$REIHE.test.luau"
} > "$T/t.luau"
(cd "$T" && "$L" -O2 t.luau) || ALLES=1
rm -rf "$T"
done
exit $ALLES
