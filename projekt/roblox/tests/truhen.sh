#!/bin/sh
# Alle fünf Truhen: dieselben Prüfungen für jede Stufe (Ablauf, Dauer, Aufräumen, Bildschirme, Leistung, Flackern, Kleinbild, Menü, Lobby), dazu je Stufe
# ihre eigenen aus tests/truhe-stufe1.luau bis truhe-stufe5.luau. Die ausführlichen Prüfungen des Films selbst stehen in tests/truhe.test.luau (epische Truhe).
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 2b) Lobby“) und die Hilfen am Anfang von tests/truhe.test.luau. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/truhen.sh        (STUFEN=5 oder STUFEN=1,2 für einzelne Stufen, SAAT=<Zahl> für einen anderen Zufall)
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 2b) Lobby' tests/spiel.test.luau | cut -d: -f1)
HILFEN=$(grep -n '^if TF then' tests/truhe.test.luau | head -1 | cut -d: -f1)
[ -n "$ZEILE" ] && [ -n "$HILFEN" ] || { echo "✗ Marke „-- 2b) Lobby“ in tests/spiel.test.luau oder „if TF then“ in tests/truhe.test.luau fehlt"; exit 1; }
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
  sed -n "1,$((HILFEN-1))p" tests/truhe.test.luau
  echo "local NUR = \",${STUFEN:-1,2,3,4,5},\""
  echo "local EIGENE: { any } = {}"
  for i in 1 2 3 4 5; do echo "EIGENE[$i] = (function()"; cat "tests/truhe-stufe$i.luau"; echo ""; echo "end)()"; done
  cat "tests/truhen.test.luau"
} > "$T/t.luau"
cd "$T" && "$L" t.luau; rc=$?
rm -rf "$T"
exit $rc
