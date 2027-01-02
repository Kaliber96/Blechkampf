#!/bin/sh
# Zuschauen nach dem Tod: Kamera in jeder Spielart von Hand wechseln, nur eigenes Team, Ende mit dem neuen Leben.
# Läuft wie modi.sh, mit eigenen Prüfungen.   Aufruf:  LUAU=/pfad/zu/luau sh tests/zuschauen.sh
cd "$(dirname "$0")/.." || exit 1
DATEI=tests/zuschauen.test.luau sh tests/modi.sh
