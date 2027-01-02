#!/bin/sh
# Sprengungs-Prüfungen: Granaten und Raketen reißen echte Löcher in Wände, Häuser und Kisten (src/server/Sprengung.luau, src/client/Sprengbild.luau, src/shared/Lochform.luau).
# Aufbau wie tests/kartenbild.sh. Aufruf:  LUAU=/pfad/zu/luau sh tests/sprengung.sh      (KARTEN=Werkhalle prüft nur diese Karte)
cd "$(dirname "$0")/.." || exit 1
TEIL=sprengung exec sh tests/kartenbild.sh
