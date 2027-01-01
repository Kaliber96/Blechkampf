#!/bin/sh
# Wie Zombies hereinkommen: sichtbar durch Fenster, Schacht, Gully oder Schutt, nie aus dem blanken Boden – gezeichnet vom Spieler-Teil, geführt vom echten Server.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/einstieg.sh      (SAAT=<Zahl>; QUELLE=<Ordner> prüft einen anderen Stand, die Gegenprobe; MESSEN=true misst nur, wie lange sie bis zum Spieler brauchen)
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}; Q=${QUELLE:-.}
ZEILE=$(grep -n '^-- 1) Server starten' "$Q/tests/spiel.test.luau" | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ einstieg: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp "$Q/tests/mock.luau" "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"; echo "local NUR_MESSEN = ${MESSEN:-false}"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  (cd "$Q" && for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done)
  sed -n "1,$((ZEILE-1))p" "$Q/tests/spiel.test.luau"
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  cat tests/einstieg.test.luau
} > "$T/t.luau"
cd "$T" && "$L" ${LUAUOPT:--O2} t.luau; rc=$?
rm -rf "$T"
exit $rc
