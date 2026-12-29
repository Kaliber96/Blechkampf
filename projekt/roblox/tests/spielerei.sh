#!/bin/sh
# Kleine Spielereien: Formen, Bewegung, Plätze auf allen Karten, Auslösen durch Schuss und NUTZEN, kein Vorteil, Grenzen (ohne Roblox, rund zwei Minuten).
# Aufruf:  LUAU=/pfad/zu/luau sh tests/spielerei.sh      (SAAT=<Zahl>; Gegenprobe am alten Stand:  PROJEKT=/pfad/zum/alten/stand sh tests/spielerei.sh)
cd "$(dirname "$0")/.." || exit 1
HIER=$(pwd); T=$(mktemp -d); L=${LUAU:-luau}
cd "${PROJEKT:-$HIER}" || exit 1
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Spielerei-Prüfung: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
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
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end return nil end'
} > "$T/kopf.luau"
rc=0
# 1. alles für sich, 2. im ganzen Spiel (Jeder gegen jeden, Zombies, Raketenkrieg). TEIL=dm nur eines davon
for M in ${TEIL:-einzeln dm zm rk}; do
  if [ $M = einzeln ]; then cat "$T/kopf.luau" "$HIER/tests/spielerei.test.luau" > "$T/t.luau"
  else { echo "local MODUS = \"$M\""; cat "$T/kopf.luau" "$HIER/tests/spielerei.spiel.luau"; } > "$T/t.luau"; fi
  (cd "$T" && "$L" -O2 t.luau) || rc=1
done
rm -rf "$T"
exit $rc
