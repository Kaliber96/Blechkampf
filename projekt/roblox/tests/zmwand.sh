#!/bin/sh
# Karte „Sperrwerk“: flimmernde Flächen, Löcher in den Wänden, Plätze zum Kaufen an der Wand.
cd "$(dirname "$0")/.." || exit 1
DATEI="$PWD/tests/zmwand.test.luau" ZEIGEN="${ZEIGEN:-12}" exec sh tests/zmkarte.sh
