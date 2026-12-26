#!/bin/sh
# Seite „Eigene Regeln“: jeder Name in jeder Sprache, jeder Tipp ergibt einen erlaubten Satz, Handy und Controller.
# Wie tests/modi.sh, dazu die Tabellen aller Sprachen (ohne sie käme still Englisch heraus).
# Aufruf:  LUAU=/pfad/zu/luau sh tests/regelwahl.sh
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ regelwahl: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/shared/Sprachen/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  # der Text von Main, damit die Prüfung die Zahlen dort nachlesen kann
  echo 'local MODTEXT = { ["server/Main"] = [=====['; cat src/server/Main.server.luau; echo ']=====] }'
  cat tests/regelwahl.test.luau
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau; rc=$?
rm -rf "$T"
exit $rc
