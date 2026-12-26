#!/bin/sh
# Alles zusammen: Laden, Laden-Teile, Abschuss-Effekte, Codes und Neuheiten im selben Spiel, mit jeder Schalterstellung:
# „aus“ = alle Nummern 0, dann jeder Artikel allein, dann „alle“. Läuft wie spielstand.sh, mit eigenen Prüfungen (tests/zusammen.test.luau).
# Aufruf:  LUAU=/pfad/zu/luau sh tests/zusammen.sh        (NUR="aus vip alle": nur diese Stellungen)
cd "$(dirname "$0")/.." || exit 1
rc=0
ALLE="fresh=901 vip=902 night=903 gear=904 amber=905 lamp=906 warn=907 lightsout=908 confetti=909 feuerwerk=950"
for x in ${NUR:-aus $ALLE alle}; do
  case $x in
    aus) N="" ;;
    alle) N="$ALLE" ;;
    *=*) N="$x" ;;
    *) N=$(echo "$ALLE" | tr ' ' '\n' | grep "^$x=") || { echo "✗ „$x“ gibt es nicht"; rc=1; continue; } ;;
  esac
  echo "== ${x%%=*}"
  NUMMERN="$N" DATEI=tests/zusammen.test.luau sh tests/spielstand.sh || rc=1
done
exit $rc
