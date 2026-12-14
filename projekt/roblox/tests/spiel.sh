#!/bin/sh
# Lässt Server und Spieler-Teil in der Roblox-Nachbildung (tests/mock.luau) laufen. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/spiel.sh
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
cp tests/mock.luau "$T/mock.luau"
{
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"
    cat "$f"
    echo ""
    echo "end"
  done
  cat tests/spiel.test.luau
} > "$T/t.luau"
cd "$T" && "$L" t.luau; rc=$?
[ -n "$BEHALTEN" ] && echo "Bündel: $T/t.luau" || rm -rf "$T"
exit $rc
