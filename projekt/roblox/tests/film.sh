#!/bin/sh
# Film drehen (Besitzer-Menü): Bots kämpfen allein, der Besitzer hat keinen Roboter, seine Kamera folgt ihnen, alle Anzeigen sind weg.
# Läuft wie modi.sh, mit eigenen Prüfungen.   Aufruf:  LUAU=/pfad/zu/luau sh tests/film.sh
cd "$(dirname "$0")/.." || exit 1
DATEI=tests/film.test.luau sh tests/modi.sh
