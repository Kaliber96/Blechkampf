#!/bin/sh
# Blech-Pass im Lauf der Monate (src/shared/Passmonat.luau): Monatsplan, Januar unverändert, Monatswechsel mit offenen Belohnungen, Doppelbesitz,
# Anzeige beim Spieler, Teilezahl der Skins. Läuft wie spielstand.sh, mit eigenen Prüfungen: einmal ohne Kauf für Robux, einmal mit.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/passmonat.sh        (NUR=aus oder NUR=an: nur dieser Teil)
cd "$(dirname "$0")/.." || exit 1
rc=0
if [ "${NUR:-aus}" = aus ]; then NUMMERN="" DATEI=tests/passmonat.test.luau sh tests/spielstand.sh || rc=1; fi
if [ "${NUR:-an}" = an ]; then NUMMERN="passplus=777" DATEI=tests/passmonat.test.luau sh tests/spielstand.sh || rc=1; fi
exit $rc
