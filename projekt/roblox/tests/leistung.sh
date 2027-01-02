#!/bin/sh
# Feste Obergrenzen für jede Karte und Grafik-Stufe: sichtbare Teile, Schattenwerfer, Lichter, Teilchen, Durchsichtiges. Läuft in fünf Teilen zugleich.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/leistung.sh      (VORAN='KARTEN={2}' prüft nur diese Karte)
cd "$(dirname "$0")/.." || exit 1
if [ -n "$VORAN" ]; then DATEI=tests/leistung.test.luau sh tests/modi.sh; exit $?; fi
A=$(mktemp -d); rc=0; P=""
for k in 15,2,3,4,5 18,6,7,8,9 17,10,11,12,13 16,19,14,20,1 '"rk"'; do
  VORAN="KARTEN={$k}" DATEI=tests/leistung.test.luau sh tests/modi.sh > "$A/$(echo "$k" | tr -d '"')" 2>&1 & P="$P $!"
done
for p in $P; do wait "$p" || rc=1; done
cat "$A"/*; rm -rf "$A"
exit $rc
