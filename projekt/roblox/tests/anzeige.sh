#!/bin/sh
# Überdeckt sich in der Anzeige etwas? Ganzer Spieler-Teil in einer Spielart, einmal mit Fingern (568×320, 667×375, 844×390), einmal mit der Maus (1280×720).
# Wird am Ende von raketenneu.sh, klassikneu.sh, teamsneu.sh und zmorte.sh aufgerufen.   Aufruf allein:  LUAU=/pfad/zu/luau MODUS=rk sh tests/anzeige.sh   (rk, kl, tdm, zm)
cd "$(dirname "$0")/.." || exit 1
rc=0
for f in true false; do
  VORAN="local MODUS, FINGER, MALEN, MANGELZAHL = \"${MODUS:-rk}\", $f, nil :: any, ${MANGELZAHL:-12}" DATEI=tests/anzeige.test.luau sh tests/modi.sh || rc=1
done
exit $rc
