#!/bin/sh
# Zeichen-Prüfungen: Auf keiner Karte und nicht in der Lobby steht noch ein schlichtes Zeichen (Pfeil, Blitz, Herz, Nummer, Zielscheibe). Stattdessen gesprühte Bestien: an den Teamseiten, auf Bannern, Hochhäusern, Basen und am Funkturm, immer beim richtigen Team.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/zeichen.sh      (SAAT=<Zahl>; KARTEN=1,5,10 für nur diese Karten; Gegenprobe am alten Stand:  PROJEKT=/pfad/zum/alten/stand sh tests/zeichen.sh)
cd "$(dirname "$0")/.." || exit 1
HIER=$(pwd); T=$(mktemp -d); L=${LUAU:-luau}
# Ohne TEIL laufen beide Hälften nebeneinander (TEIL=1 sucht auf allen Karten nach alten Zeichen, TEIL=2 prüft die Bestien)
if [ -z "$TEIL" ]; then
  TEIL=1 sh tests/zeichen.sh > "$T/1" 2>&1 & A=$!
  TEIL=2 sh tests/zeichen.sh > "$T/2" 2>&1 & B=$!
  wait $A; ra=$?; wait $B; rb=$?
  cat "$T/1" "$T/2"; rm -rf "$T"
  [ $ra = 0 ] && [ $rb = 0 ]; exit $?
fi
cd "${PROJEKT:-$HIER}" || exit 1
# Emojis und Bildzeichen aus Schriften gehören nirgends mehr ins Spiel (Kommentare zählen nicht): Was ein Zeichen braucht, wird gezeichnet
EMOJI=0
if [ "$TEIL" = 1 ]; then
  E=$(printf '\360\237'); LISTE=$(LC_ALL=C grep -rn -e "$E" -e '❄' -e '♥' -e '♡' -e '❤' -e '⚡' -e '►' -e '▶' -e '➤' -e '➜' -e '☯' -e '۞' -e '♪' -e '♫' -e '♬' -e '♩' -e '☠' -e '⚠' -e '☢' -e '☣' -e '✦' -e '▲' -e '▼' -e '⬆' -e '⬇' src --include='*.luau' | LC_ALL=C grep -v ':[[:space:]]*--')
  if [ -z "$LISTE" ]; then echo "  ✓ Quelltext: kein Emoji und kein Bildzeichen aus Schriften (Herz, Blitz, Pfeil, Note, Schneeflocke, Warnzeichen)"
  else EMOJI=1; echo "  ✗ Quelltext: Emojis oder Bildzeichen aus Schriften: $(echo "$LISTE" | wc -l | tr -d ' ') Zeilen, z. B. $(echo "$LISTE" | cut -d: -f1,2 | head -4 | tr '\n' ' ')"; fi
fi
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Zeichen-Prüfung: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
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
  cat "$HIER/tests/zeichen.test.luau"
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau; rc=$?
rm -rf "$T"
[ $rc = 0 ] && [ $EMOJI = 0 ]; exit $?
