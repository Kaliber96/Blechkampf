#!/bin/sh
# Leistungstest (Besitzer-Menü): startet nur für den Besitzer und nur allein, feste Fahrt, Tafel mit den Werten, danach zurück in die Lobby.
# Läuft wie modi.sh, mit eigenen Prüfungen.   Aufruf:  LUAU=/pfad/zu/luau sh tests/leistungstest.sh   (VORAN='PLATZ={"stadt"}' prüft nur diesen Platz)
cd "$(dirname "$0")/.." || exit 1
DATEI=tests/leistungstest.test.luau sh tests/modi.sh
