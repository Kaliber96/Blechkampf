#!/bin/sh
# Kauf gegen Robux in vier Teilen: „aus“ = alle Nummern 0 (alles wie ohne Verkauf), „an“ = nur „Pass+ für immer“ mit erfundener Nummer und
# offener Sperre, „laden“ = alle Artikel der Laden-Seite mit erfundenen Nummern (tests/laden.test.luau), „start“ = Feuerwerk und Matchstart mit der
# echten Lobby-Uhr (tests/ladenstart.test.luau).
# Welche Nummer in src/shared/Verkauf.luau steht, spielt hier keine Rolle. Läuft wie spielstand.sh, mit eigenen Prüfungen.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/kauf.sh        (NUR=aus, NUR=an, NUR=laden oder NUR=start: nur dieser Teil)
cd "$(dirname "$0")/.." || exit 1
rc=0
if [ "${NUR:-aus}" = aus ]; then NUMMERN="" DATEI=tests/kauf.test.luau sh tests/spielstand.sh || rc=1; fi
if [ "${NUR:-an}" = an ]; then NUMMERN="passplus=777" DATEI=tests/kauf.test.luau sh tests/spielstand.sh || rc=1; fi
ALLE="fresh=901 vip=902 night=903 gear=904 amber=905 lamp=906 warn=907 lightsout=908 confetti=909 feuerwerk=950"
if [ "${NUR:-laden}" = laden ]; then NUMMERN="$ALLE" DATEI=tests/laden.test.luau sh tests/spielstand.sh || rc=1; fi
if [ "${NUR:-start}" = start ]; then ECHTER_START=1 NUMMERN="$ALLE" DATEI=tests/ladenstart.test.luau sh tests/spielstand.sh || rc=1; fi
exit $rc
