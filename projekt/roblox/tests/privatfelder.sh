#!/bin/sh
# Jede Einstellung einer privaten Runde wirkt in allen Spielarten, in denen es sie gibt – und die nächste öffentliche Runde merkt nichts davon.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/privatfelder.sh
cd "$(dirname "$0")/.." || exit 1
DATEI=tests/privatfelder.test.luau exec sh tests/modi.sh
