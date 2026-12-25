#!/bin/sh
# Truhen: Öffnungsfilm mit eigener Kamera, Modell, Kleinbilder, Schutz vor Doppeltippen. Server und Spieler-Teil starten wie im Ablauf-Test.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 2b) Lobby“). Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/truhe.sh        (SAAT=<Zahl> für einen anderen Zufall)
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 2b) Lobby' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Marke „-- 2b) Lobby“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau src/first/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau | sed 's/"PauseStart", [0-9]*/"PauseStart", 9000/' # die ganze Zeit Pause: Ein Matchstart mitten in der Prüfung brächte eine neue Figur
  cat "tests/truhe.test.luau"
} > "$T/t.luau"
cd "$T" && "$L" t.luau; rc=$?
rm -rf "$T"
exit $rc
