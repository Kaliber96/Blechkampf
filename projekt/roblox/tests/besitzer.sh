#!/bin/sh
# Besitzer-Menü: nur das Konto, dem das Spiel gehört, darf sich etwas geben. Läuft wie spielstand.sh, mit eigenen Prüfungen.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/besitzer.sh
cd "$(dirname "$0")/.." || exit 1
DATEI=tests/besitzer.test.luau sh tests/spielstand.sh
