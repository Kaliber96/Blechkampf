#!/bin/sh
# Raketenkrieg: alles aus shared/RkWaren.luau am echten Server – kaufen, ausbauen, falsche Eingaben, Wirkung jeder Ware, was abschaltet, was übrig bleibt.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/rkkauf.sh          (SAAT=<Zahl> für einen anderen Zufall)
# Gegenprobe:  GEGEN=1 sh tests/rkkauf.sh   baut nacheinander Fehler in den Server ein; jede Fassung muss durchfallen, sonst prüft hier etwas nicht wirklich.
cd "$(dirname "$0")/.." || exit 1
L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ rkkauf: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
lauf() { # $1 = sed-Befehl für server/RkKauf.luau (leer: unverändert)
  T=$(mktemp -d)
  cp tests/mock.luau "$T/mock.luau"
  {
    echo "math.randomseed(${SAAT:-1})"
    echo "local FEST_SPUR = false"
    echo 'local M = require("./mock")'
    echo 'local MOD = {}'
    for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
      n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
      echo "MOD[\"$n\"] = function()"
      if [ "$n" = server/RkKauf ] && [ -n "$1" ]; then sed "$1" "$f" > "$T/g.luau"; cmp -s "$f" "$T/g.luau" && echo 'error("Gegenprobe greift nicht")'; cat "$T/g.luau"; else cat "$f"; fi
      echo ""; echo "end"
    done
    sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
    echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
    cat tests/rkkauf.test.luau
  } > "$T/t.luau"
  (cd "$T" && "$L" -O2 t.luau); rc=$?
  rm -rf "$T"
  return $rc
}
if [ -z "$GEGEN" ]; then lauf ""; exit $?; fi
schlecht=0
while IFS='|' read -r name befehl; do
  [ -n "$name" ] || continue
  aus=$(lauf "$befehl" 2>&1 < /dev/null); rc=$?
  erste=$(echo "$aus" | grep -m1 '✗')
  if [ $rc -eq 0 ] || echo "$aus" | grep -q "Gegenprobe greift nicht"; then echo "✗ Gegenprobe „$name“ fällt NICHT auf"; schlecht=1; else echo "✓ Gegenprobe „$name“ fällt auf: $erste"; fi
done <<'ENDE'
Kauf ohne zu zahlen|s/if not WZ.zahlen(k, preis) then return "geld" end//
Rate nicht begrenzt|s/if jetzt < (k.rkKaufAb or 0) then return "eile" end//
Höchstzahl nicht geprüft|s/if zahl(s, q) >= q.max then return "voll" end//
Ausbau über Stufe 3|s/if stufe(s, q) >= 3 then return "voll" end//
Türme treffen das eigene Team|s/k.team ~= s.i and k.schutzBis/k.schutzBis/
Türme schießen durch Wände|s/ or Kampf.sicht(oben + hin.Unit \* rand, p + Vector3.new(0, 1.2, 0))/ or true/
Schutzkuppel ohne Wirkung|s/betrag -= a$//
Störrakete ohne Wirkung|s/m.stoer = math.max(m.stoer, Raketen.t + sek)//
Mine verbraucht sich nicht|s/b.weg = (b.weg or 0) + 2 ^ (i - 1)/b.weg = 0/
Heilung mitten im Kampf|s/ and os.clock() - (k.rkWund or 0) > q.ruhe//
Drohne bleibt für immer|s/if Raketen.t >= b.bis then/if false then/
Mauern ohne Wirkung|s/betrag \*= 1 - VON.mauer.weniger\[n\]//
Nachladen ändert den Schaden|s/w.reload \*= mal/w.reload *= mal; w.dmg = (w.dmg or 1) * 1.1/
ENDE
exit $schlecht
