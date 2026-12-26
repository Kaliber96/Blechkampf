#!/bin/sh
# Die Ware der drei ersten Laden-Artikel (Frische Farbe, VIP, Nachtschicht): kaufen, tragen, Aussehen, Sichtbarkeit, goldenes Schild, Begrüßung.
# Jede Regel hat eine Gegenprobe: Mit eingebautem Fehler muss sie anschlagen. Läuft wie spielstand.sh (erfundene Nummern), dazu der Umriss-Zeichner für den Kontrast.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/ware.sh        (NUR=an oder NUR=aus: nur dieser Teil; „aus“ = alle Nummern 0)
cd "$(dirname "$0")/.." || exit 1
rc=0; D=$(mktemp -d)
cat tests/umriss.luau tests/ware.test.luau > "$D/ware.luau"
if [ "${NUR:-aus}" = aus ]; then NUMMERN="" DATEI="$D/ware.luau" sh tests/spielstand.sh || rc=1; fi
if [ "${NUR:-an}" = an ]; then NUMMERN="fresh=901 vip=902 night=903" DATEI="$D/ware.luau" sh tests/spielstand.sh || rc=1; fi
rm -rf "$D"
exit $rc
