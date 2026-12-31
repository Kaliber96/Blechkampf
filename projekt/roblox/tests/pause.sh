#!/bin/sh
# Gemeinsame Pause: anfragen, zustimmen, alles steht, weiter – am echten Server mit echtem Spieler-Teil.
#   tests/pause.test.luau    Zombies mit drei Menschen (Abstimmung, Stillstand, Aussteigen, Bild)
#   tests/pause2.test.luau   Raketenkrieg, Klassik, Team-Deathmatch: Während der Pause ändert sich nichts, danach läuft es weiter
# Aufruf:  LUAU=/pfad/zu/luau sh tests/pause.sh          Nur ein Teil:  NUR=zm|rk|kl|tdm
# Gegenprobe:  GEGEN=1 sh tests/pause.sh    baut nacheinander Fehler ein; jede Fassung muss durchfallen
cd "$(dirname "$0")/.." || exit 1
L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ pause: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
lauf() { # $1 = Teil, $2 = Modul, $3 = sed-Befehl (leer: unverändert)
  T=$(mktemp -d); cp tests/mock.luau "$T/mock.luau"
  {
    echo "math.randomseed(${SAAT:-1})"; echo "local FEST_SPUR = false"; echo "local TEIL = \"$1\""
    echo 'local M = require("./mock")'; echo 'local MOD = {}'
    for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
      n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
      echo "MOD[\"$n\"] = function()"
      if [ "$n" = "$2" ] && [ -n "$3" ]; then sed "$3" "$f" > "$T/g.luau"; cmp -s "$f" "$T/g.luau" && echo 'error("Gegenprobe greift nicht")'; cat "$T/g.luau"; else cat "$f"; fi
      echo ""; echo "end"
    done
    sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
    echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
    if [ "$1" = zm ]; then echo 'M.mitBild = true'; cat tests/zmhilfe.luau tests/pause.test.luau; else cat tests/pause2.test.luau; fi
  } > "$T/t.luau"
  (cd "$T" && "$L" -O2 t.luau); rc=$?
  rm -rf "$T"; return $rc
}
if [ -z "$GEGEN" ]; then
  aus=0; O=$(mktemp -d)
  if [ -n "$NUR" ]; then lauf "$NUR" "" ""; exit $?; fi
  for a in "zm rk" "kl tdm"; do # je zwei zugleich
    for t in ${a% *} ${a#* }; do (lauf "$t" "" "" > "$O/$t" 2>&1; echo $? > "$O/$t.rc") & done; wait
  done
  for t in zm rk kl tdm; do cat "$O/$t"; [ "$(cat "$O/$t.rc")" = 0 ] || aus=1; done
  rm -rf "$O"; exit $aus
fi
schlecht=0
while IFS='|' read -r name teil modul befehl; do
  [ -n "$name" ] || continue
  if lauf "$teil" "$modul" "$befehl" > /dev/null 2>&1; then echo "  ✗ Gegenprobe „$name“ fällt NICHT durch"; schlecht=1; else echo "  ✓ Gegenprobe „$name“ fällt durch"; fi
done <<'ENDE'
Die Uhr läuft weiter|rk|shared/Uhr|s/^	U.steht, ab = true, echt()/	ab = 0/
Einer genügt|zm|server/Pause|s/elseif ja >= alle then/elseif ja >= 1 then/
Figuren laufen weiter|zm|server/Pause|s/^			w.Anchored = true/			w.Anchored = false/
Kaufen geht weiter|zm|server/Pause|s/^P.GESPERRT = .*/P.GESPERRT = {} :: { [string]: boolean }/
Fristen zählen durch|zm|shared/Uhr|s/^		if U.steht or rest > 0.004 then .*/		f()/
ENDE
exit $schlecht
