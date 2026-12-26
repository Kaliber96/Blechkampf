#!/bin/sh
# Jagd: lässt den Ablauf-Test mehrmals mit festen Startwerten laufen – seltene Fehler zeigen sich erst über viele Läufe.
# Nimmt vorher eine Kopie von src und tests (währenddessen darf weitergearbeitet werden). Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/jagd.sh <erster Startwert> [Anzahl, sonst 8] [gleichzeitig, sonst 4] [Ordner für die Protokolle]
#          FEST_SPUR=1 davor schreibt zu jedem hängenden Bot eine Spur mit.
# Am Ende steht je Lauf eine Zeile (grün/rot, Zahl der Prüfungen, hängende Bots, Warnungen) und jede Meldung „fest:“.
# Alle Zeilen lesen, nicht nur die roten: Derselbe Ort in zwei Läufen ist ein echter Fehler.
# (Kein „xargs -I“: Auf dem Mac darf der eingesetzte Befehl höchstens 255 Zeichen lang sein, mit langen Ordnernamen startete kein einziger Lauf.)
# Ein Startwert spielt nur denselben Lauf ab, solange Spiel und Prüfungen gleich sind – nach jeder Änderung neue Startwerte nehmen.
cd "$(dirname "$0")/.." || exit 1
a=$1; n=${2:-8}; p=${3:-4}; L=${LUAU:-luau}
[ -n "$a" ] || { echo "Aufruf: LUAU=/pfad/zu/luau sh tests/jagd.sh <erster Startwert> [Anzahl] [gleichzeitig] [Ordner für die Protokolle]"; exit 1; }
P=${4:-${TMPDIR:-/tmp}/blechduell-jagd}
mkdir -p "$P" || exit 1
S=$(mktemp -d)
cp -r src tests "$S/"
seq "$a" $((a + n - 1)) | L="$L" S="$S" P="$P" FEST_SPUR="$FEST_SPUR" xargs -P "$p" -n 1 sh -c 'SAAT=$1 LUAU="$L" timeout 2400 sh "$S/tests/spiel.sh" > "$P/$1.log" 2>&1; e=$?; [ $e = 124 ] && echo "Zeit abgelaufen (40 Minuten): Rechner überlastet? Weniger gleichzeitig starten" >> "$P/$1.log"; echo "ende $e" >> "$P/$1.log"' _
rot=0
for s in $(seq "$a" $((a + n - 1))); do
  f="$P/$s.log"
  pr=$(grep -o 'Alle [0-9]* Ablauf' "$f" | grep -o '[0-9]*')
  hg=$(grep -o '([0-9]* Fälle in [0-9]* Lauf-Sekunden)' "$f" | head -1)
  wn=$(grep -o 'Warnungen des Spiels: [0-9]*' "$f" | head -1)
  if [ "$(tail -1 "$f")" = "ende 0" ]; then z="grün"; else z="ROT "; rot=$((rot + 1)); fi
  echo "$z Startwert $s: ${pr:-keine Zahl der} Prüfungen, hängende Bots ${hg:-(keine Angabe)}, ${wn:-Warnungen: keine Angabe}"
  [ "$z" = "grün" ] || grep "✗\|Laufzeitfehler\|attempt\|Zeit abgelaufen\|^ende" "$f" | cut -c1-230
  grep -A1 "^ *fest:" "$f" | cut -c1-260
done
rm -rf "$S"
echo "Läufe: $n, rot: $rot – Protokolle in $P"
[ "$rot" = 0 ]
