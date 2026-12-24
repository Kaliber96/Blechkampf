#!/bin/sh
# Werkbank: einzelne Bots auf einer leeren Karte, ohne Server-Ablauf – antwortet in Sekunden (der Ablauf-Test braucht Minuten).
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/werkbank.sh        (SAAT=<Zahl> für einen anderen Zufall)
# TEIL=1 prüft nur die Bots, TEIL=2 nur die Karten (tests/karten.test.luau); ohne TEIL laufen beide Hälften gleichzeitig.
cd "$(dirname "$0")/.." || exit 1
if [ -z "$TEIL" ]; then
  A=$(mktemp -d)
  for t in 1 2; do (TEIL=$t sh tests/werkbank.sh > "$A/$t" 2>&1; echo $? > "$A/$t.rc") & done
  wait
  cat "$A/1" "$A/2"; rc=0
  for t in 1 2; do [ "$(cat "$A/$t.rc")" = 0 ] || rc=1; done
  rm -rf "$A"
  [ $rc = 0 ] && echo "Werkbank: beide Hälften in Ordnung" || echo "FEHLER an der Werkbank"
  exit $rc
fi
T=$(mktemp -d); L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Werkbank: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
# Die Hänger-Zählung des Ablauf-Tests wird hier mitgeprüft (Prüfung 10)
sed -n '/^-- Festhängen: /,/^-- Boss: die ersten vier Wellen/p' tests/spiel.test.luau > "$T/haenger.luau"
[ -s "$T/haenger.luau" ] || { echo "✗ Werkbank: Abschnitt „-- Festhängen: “ fehlt in tests/spiel.test.luau"; exit 1; }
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
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  if [ "$TEIL" = 2 ]; then
    # Anfang (bis zur ersten Prüfung), die Karten und der Schluss (Laufzeitfehler, Ergebnis)
    sed -n '1,/^-- 1) /p' tests/werkbank.test.luau; cat tests/karten.test.luau; sed -n '/^-- KARTEN-PRUEFUNGEN/,/^end/p' tests/werkbank.test.luau; tail -2 tests/werkbank.test.luau
  else
    sed -e "/^	-- HAENGER-ZAEHLUNG/r $T/haenger.luau" tests/werkbank.test.luau
  fi
} > "$T/t.luau"
cd "$T" && "$L" t.luau; rc=$?
rm -rf "$T"
exit $rc
