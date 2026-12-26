#!/bin/sh
# Raketenkrieg, alles Neue: Wetter, Versorgungskiste, Bohrer, Nebelwerfer, Zwilling, Störsender, Fangnetz, Basis-Stufen, Kommando, Notstrom, Überstunde (server/Rkmehr.luau, client/Rkmehrbild.luau).
# Ein Match mit zwei Menschen und Bots, Server und Spieler-Teil. Danach eine andere Spielart: Nichts vom Raketenkrieg darf übrig sein.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/raketenneu.sh      (SAAT=<Zahl> für einen anderen Zufall)
cd "$(dirname "$0")/.." || exit 1
ORT=$(pwd); T=$(mktemp -d); L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ raketenneu: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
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
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  cat tests/anzeige.luau
  cat tests/raketenneu.test.luau
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau; rc=$?
rm -rf "$T"
cd "$ORT" || exit 1
# Zum Schluss: Überdeckt in der Anzeige ein Text den anderen, eine Meldung einen Knopf? (Handy 568×320, 667×375, 844×390 und PC 1280×720)
MODUS=rk sh tests/anzeige.sh || rc=1
exit $rc
