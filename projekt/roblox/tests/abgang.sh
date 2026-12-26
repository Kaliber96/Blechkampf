#!/bin/sh
# Abschuss-Effekte, Night-Shift-Teile und Lobby-Feuerwerk: Dauer, Menge, Verdeckung, kein Flackern, Einstellung, Rückgabe
# (src/shared/AbgangBahn.luau, src/client/Abgang.luau, Feuerwerk.luau). Kaufen und Tragen über den Server prüfen kauf.sh und spielstand.sh.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/abgang.sh      (SAAT=<Zahl> für einen anderen Zufall)
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Abgang-Prüfung: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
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
  cat tests/abgang.test.luau
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau; rc=$?
rm -rf "$T"
exit $rc
