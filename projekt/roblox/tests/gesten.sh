#!/bin/sh
# Gesten (Emotes) der Lobby: Liste und Level, jede Bewegung (deutlich, eigen, ohne Sprünge, Füße am Boden, gleich bei 30/60/120 Bildern), Abbruch in jedem Augenblick,
# Geräte und Töne räumen auf, Leiste mit Seiten auf Rechner und Handy. Benutzt den Anfang von tests/spiel.test.luau zum Laden der Module.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/gesten.sh      (ZEIG=1 nennt die Werte jeder Geste; Gegenprobe am alten Stand:  PROJEKT=/pfad/zum/alten/stand sh tests/gesten.sh)
cd "$(dirname "$0")/.." || exit 1
HIER=$(pwd); T=$(mktemp -d); L=${LUAU:-luau}
cd "${PROJEKT:-$HIER}" || exit 1
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Gesten-Prüfung: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo "local ZEIG, NUR, WER = ${ZEIG:-0} == 1, '$NUR', '$WER'"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function gibtEs(pfad) for i, p in knoten do if p == pfad then return true end end return false end'
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  cat "$HIER/tests/gesten.test.luau"
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau; rc=$?
rm -rf "$T"
exit $rc
