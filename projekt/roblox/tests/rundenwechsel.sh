#!/bin/sh
# Klassik: Die Karte der nächsten Runde entsteht während der Wahl in Häppchen, der Wechsel hält kein Bild an. Läuft wie modi.sh, mit eigenen Prüfungen.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/rundenwechsel.sh
cd "$(dirname "$0")/.." || exit 1
DATEI=tests/rundenwechsel.test.luau sh tests/modi.sh
