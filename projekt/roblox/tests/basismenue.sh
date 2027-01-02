#!/bin/sh
# Raketenkrieg, Basis-Menü (client/Basismenue.luau): Ist es übersichtlich, und geht nichts verloren? Jede Ware erreichbar zum selben Preis, „Empfohlen“ mit höchstens 2 Klicks bis zum Kauf,
# Platz, Tippflächen und Schriftgröße auf PC 1280×720 und Handy 844×390 und 667×375, Controller erreicht alles, letzte Auswahl gemerkt, „Alle gegen alle“, Englisch.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/basismenue.sh      (SAAT=<Zahl>; LAUF=pc, handy oder alle für nur einen Teil; Gegenprobe am alten Stand:  PROJEKT=/pfad/zum/alten/stand sh tests/basismenue.sh)
cd "$(dirname "$0")/.." || exit 1
HIER=$(pwd); L=${LUAU:-luau}; rc=0
cd "${PROJEKT:-$HIER}" || exit 1
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ basismenue: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
for teil in ${LAUF:-pc handy alle}; do
  T=$(mktemp -d)
  cp "$HIER/tests/mock.luau" "$T/mock.luau"
  {
    echo "math.randomseed(${SAAT:-1})"
    echo "local FEST_SPUR = false"
    echo "local LAUF = \"$teil\""
    echo 'local M = require("./mock")'
    echo 'local MOD = {}'
    for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
      n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
      echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
    done
    sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
    echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
    cat "$HIER/tests/anzeige.luau"
    cat "$HIER/tests/basismenue.test.luau"
  } > "$T/t.luau"
  (cd "$T" && "$L" -O2 t.luau) || rc=1
  rm -rf "$T"
done
exit $rc
