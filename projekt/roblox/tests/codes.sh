#!/bin/sh
# Gratis-Gründe zum Wiederkommen: verteilbare Codes, Matches mit Freunden, neue Teile mit Datum, Übersicht „Laden“ im Besitzer-Menü.
# Läuft wie spielstand.sh, mit eigenen Prüfungen und erfundenen Nummern für drei Artikel.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/codes.sh        TEILE="1 4" = nur diese Abschnitte
cd "$(dirname "$0")/.." || exit 1
NUMMERN="fresh=901 vip=902 night=903" DATEI=tests/codes.test.luau sh tests/spielstand.sh
