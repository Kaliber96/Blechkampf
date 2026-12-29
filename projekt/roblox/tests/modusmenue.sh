#!/bin/sh
# Das Menü nach der Wahl einer Spielart: Runden, Rundenlänge, Spielerzahl, Bots, öffentlich oder privat; Serien, Warteraum, Code, Gastgeber (Spielwahl, Modusmenue, Privat, Main).
# Aufruf:  LUAU=/pfad/zu/luau sh tests/modusmenue.sh
cd "$(dirname "$0")/.." || exit 1
DATEI=tests/modusmenue.test.luau exec sh tests/modi.sh
