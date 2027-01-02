#!/bin/sh
# Wie Zombies klingen: eigene Laute je Art, nah und fern, Schreie, Bisse, Einstiege, Schritte, Welle, Spuk – am echten Server mit echtem Spieler-Teil.
# Zählt Anlässe, gleichzeitige Stimmen und Wiederholungen; prüft Pause, Aufräumen und dass die anderen Modi klingen wie bisher. Hören kann sie nichts.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/zmklang.sh      (SAAT=<Zahl>; NUR=2,9 nur diese Abschnitte; QUELLE=<Ordner> prüft einen anderen Stand)
# Gegenprobe:  GEGEN=1 sh tests/zmklang.sh    baut nacheinander Fehler ein; jede Fassung muss durchfallen
cd "$(dirname "$0")/.." || exit 1
L=${LUAU:-luau}; Q=${QUELLE:-.}
ZEILE=$(grep -n '^-- 1) Server starten' "$Q/tests/spiel.test.luau" | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ zmklang: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
lauf() { # $1 = Modul, $2 = sed-Befehl (leer: unverändert), $3 = nur diese Abschnitte (leer: alle)
  T=$(mktemp -d); cp "$Q/tests/mock.luau" "$T/mock.luau"
  {
    echo "math.randomseed(${SAAT:-1})"; echo "local FEST_SPUR = false"; echo "local NUR = \"$3\""
    echo 'local M = require("./mock")'; echo 'local MOD = {}'
    (cd "$Q" && for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
      n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
      echo "MOD[\"$n\"] = function()"
      if [ "$n" = "$1" ] && [ -n "$2" ]; then sed "$2" "$f" > "$T/g.luau"; cmp -s "$f" "$T/g.luau" && echo 'error("Gegenprobe greift nicht")'; cat "$T/g.luau"; else cat "$f"; fi
      echo ""; echo "end"
    done)
    sed -n "1,$((ZEILE-1))p" "$Q/tests/spiel.test.luau"
    echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
    echo 'M.mitBild = true'; cat tests/zmhilfe.luau tests/zmklang.test.luau
  } > "$T/t.luau"
  (cd "$T" && "$L" ${LUAUOPT:--O2} t.luau); rc=$?
  rm -rf "$T"; return $rc
}
if [ -z "$GEGEN" ]; then lauf "" "" "$NUR"; exit $?; fi
schlecht=0
while IFS='|' read -r name modul teile befehl; do
  [ -n "$name" ] || continue
  [ "$GEGEN" = 1 ] || [ "$GEGEN" = "$name" ] || continue
  A=$(lauf "$modul" "$befehl" "$teile" 2>&1); rc=$?
  if echo "$A" | grep -q "Gegenprobe greift nicht"; then echo "  ✗ Gegenprobe „$name“ greift nicht"; schlecht=1
  elif [ $rc = 0 ]; then echo "  ✗ Gegenprobe „$name“ fällt NICHT durch"; schlecht=1
  else echo "  ✓ Gegenprobe „$name“ fällt durch: $(echo "$A" | grep -m1 '✗' | cut -c1-150)"; fi
done <<'ENDE'
Keine Obergrenze|client/Zmklang|9|s/^K.STIMMEN = .*/K.STIMMEN = { 99, 99, 99 }/
Stöhnen ohne Grenze|client/Zmklang|9|s/^K.STOEHNEN = .*/K.STOEHNEN = { 99, 99, 99 }/
Immer derselbe Laut|client/Zmklang|9|s/if i ~= zuletzt\[name\] and /if /; s/^				table.remove(s, p)$//; s/^K.WIEDER = 5/K.WIEDER = -1/
Verschluckte zählen mit|client/Zmklang|9|s/ and schweigt(e\[i\]\[1\])//
Kein Aufräumen|client/Zmklang|10|s/^			K.abbauen()$//
Pause überhört|client/Zmklang|11|s/if Uhr.steht ~= haelt then/if false then/
Durch Wände gesehen|client/Zmklang|4|s/if karte and Leistung.mauer(.*then return end/if false then return end/
Kein Zurücktreten|client/Zmklang|10|s/^	ducken(dt, echt)$//
Nach der Pause gedämpft|client/Zmklang|11|s/^	ducken(dt, echt)$/	ducken(dt, jetzt)/
Alle klingen gleich|client/Zmklang|2|s/tostring(art) else "1", hoehe/"1" else "1", hoehe/
ENDE
exit $schlecht
