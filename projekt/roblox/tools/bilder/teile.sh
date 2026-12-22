#!/bin/sh
# Schreibt alle Teile, die der Roblox-Code baut (Karten, Lobby, Roboter, Waffen), als Textzeilen in eine Datei –
# die Vorlage für tools/bilder/bild.py (Bilder aus Blender). Läuft in der Nachbildung tests/mock.luau. Braucht „luau“.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module, wie die Werkbank.
# Aufruf:  LUAU=/pfad/zu/luau sh tools/bilder/teile.sh <karten|lobby|roboter|waffen|alles> <ausgabe.txt>
WAS=${1:-alles}; AUS=$2; L=${LUAU:-luau}
case "$WAS" in karten|lobby|roboter|waffen|alles) ;; *) AUS="";; esac
[ -n "$AUS" ] || { echo "Aufruf: LUAU=/pfad/zu/luau sh tools/bilder/teile.sh <karten|lobby|roboter|waffen|alles> <ausgabe.txt>"; exit 1; }
case "$AUS" in /*) ;; *) AUS="$PWD/$AUS";; esac
cd "$(dirname "$0")/../.." || exit 1
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Bilder: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
T=$(mktemp -d)
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(1)"
  echo "local FEST_SPUR = false"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  echo "local WAS = \"$WAS\""
  cat tools/bilder/teile.luau
} > "$T/t.luau"
(cd "$T" && "$L" t.luau) > "$AUS" 2> "$T/fehler.txt"; rc=$?
if [ $rc != 0 ] || ! tail -1 "$AUS" | grep -q '^ENDE$' || grep -q '^FEHLER' "$AUS"; then
  echo "✗ Bilder: Teile-Liste unvollständig"; grep '^FEHLER' "$AUS"; tail -5 "$T/fehler.txt"; rm -rf "$T"; exit 1
fi
rm -rf "$T"
echo "Teile-Liste: $(grep -c '^P|' "$AUS") Teile, $(grep -c '^M|' "$AUS") Karten, $(grep -c '^R|' "$AUS") Roboter, $(grep -c '^W|' "$AUS") Waffen → $AUS"
