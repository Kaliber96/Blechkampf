#!/bin/sh
# Hüllen-Prüfungen: Ist alles Sichtbare auch fest (server/Huelle.luau)? Baut alle 20 Karten, das Raketenfeld und die Lobby ohne Match, rund eine Minute.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/huellen.sh        (SAAT=<Zahl> für einen anderen Zufall)
# Gegenprobe an einem anderen Stand des Spiels:  PROJEKT=/pfad/zum/alten/stand sh tests/huellen.sh
cd "$(dirname "$0")/.." || exit 1
HIER=$(pwd); T=$(mktemp -d); L=${LUAU:-luau}
# Ohne TEIL laufen beide Hälften nebeneinander (TEIL=1 Karten und Raketenfeld, TEIL=2 Lobby, Schüsse, Zombies, Strahlen)
if [ -z "$TEIL" ]; then
  TEIL=1 sh "$HIER/tests/huellen.sh" > "$T/1" 2>&1 & A=$!
  TEIL=2 sh "$HIER/tests/huellen.sh" > "$T/2" 2>&1 & B=$!
  wait $A; ra=$?; wait $B; rb=$?
  cat "$T/1" "$T/2"; rm -rf "$T"
  [ $ra = 0 ] && [ $rb = 0 ]; exit $?
fi
cd "${PROJEKT:-$HIER}" || exit 1
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Hüllen-Prüfung: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo "local TEIL = $TEIL"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  cat "$HIER/tests/huellen.test.luau"
} > "$T/t.luau"
cd "$T" && "$L" -O2 --codegen t.luau; rc=$?
rm -rf "$T"
exit $rc
