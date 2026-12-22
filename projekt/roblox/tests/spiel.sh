#!/bin/sh
# Lässt Server und Spieler-Teil in der Roblox-Nachbildung (tests/mock.luau) laufen. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/spiel.sh
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
# Startwert des Zufalls: jeder Lauf würfelt anders (Spielarten, Karten, Bots). Der Wert steht oben im Protokoll –
# ein roter Lauf lässt sich mit  SAAT=<Wert> sh tests/spiel.sh  genau so noch einmal abspielen.
S=${SAAT:-$(od -An -N3 -tu4 /dev/urandom | tr -d ' ')}
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed($S)"
  # FEST_SPUR=1: Bleibt ein Bot hängen, schreibt der Test seine nächsten 1,5 s mit (Ort, Laufrichtung, Wegpunkt)
  if [ -n "$FEST_SPUR" ]; then echo "local FEST_SPUR = true"; else echo "local FEST_SPUR = false"; fi
  echo "print('Startwert des Zufalls: $S  (noch einmal genau so: SAAT=$S sh tests/spiel.sh)')"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau src/first/*.luau; do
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
