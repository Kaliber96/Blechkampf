#!/bin/sh
# Die neuen Einstellungen des Rundenmenüs wirken wirklich im Match: Waffenart, von selbst heilen, Raketenkrieg (alle gegen alle, Preis, Wetter), Zombies (Tempo, Startpunkte, Preise, Strom).
# Je Einstellung einmal normal und einmal geändert: So fällt auf, wenn sie nichts tut.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/regelneu.sh
cd "$(dirname "$0")/.." || exit 1
DATEI=tests/regelneu.test.luau exec sh tests/modi.sh
