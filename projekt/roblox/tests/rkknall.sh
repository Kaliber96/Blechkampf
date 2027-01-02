#!/bin/sh
# Raketenkrieg: Einschläge, Kriegstöne und das Ende einer Basis – mit echtem Server und echtem Spieler-Teil.
# Benutzt den Anfang von tests/spiel.test.luau (Module laden) und von tests/rkeffekte.test.luau (Match starten, Zähler).
# Aufruf:  LUAU=/pfad/zu/luau sh tests/rkknall.sh          (SAAT=<Zahl> für einen anderen Zufall)
# Nur einzelne Abschnitte:  NUR="Töne Finale" sh tests/rkknall.sh
# Zeitachse: ZEITACHSE=1 sh tests/rkknall.sh   zeigt nur, was wann zu sehen und zu hören ist (läuft auch auf älteren Ständen: diese beiden Dateien hineinkopieren).
# Gegenprobe: GEGEN=1 sh tests/rkknall.sh     baut nacheinander Fehler ein; jede Fassung muss durchfallen.
cd "$(dirname "$0")/.." || exit 1
L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
KOPF=$(grep -n '^abschnitt("Aufbau"' tests/rkeffekte.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] && [ -n "$KOPF" ] || { echo "✗ rkknall: Marke fehlt in tests/spiel.test.luau oder tests/rkeffekte.test.luau"; exit 1; }
lauf() { # $1 = Modul, $2 = sed-Befehl dafür (leer: unverändert)
  T=$(mktemp -d)
  cp tests/mock.luau "$T/mock.luau"
  {
    echo "local UHR = os.clock"
    echo "local MESSEN = false"
    echo "local ZEITACHSE = ${ZEITACHSE:-0} == 1"
    echo "local NUR = \"$NUR\""
    echo "local GEGENPROBE = ${GEGEN:-0} == 1" # dann reicht vom Finale eine Grafik-Stufe
    echo "math.randomseed(${SAAT:-1})"
    echo "local FEST_SPUR = false"
    echo 'local M = require("./mock")'
    echo 'local MOD = {}'
    for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
      n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
      echo "MOD[\"$n\"] = function()"
      if [ "$n" = "$1" ] && [ -n "$2" ]; then sed "$2" "$f" > "$T/g.luau"; cmp -s "$f" "$T/g.luau" && echo 'error("Gegenprobe greift nicht")'; cat "$T/g.luau"; else cat "$f"; fi
      echo ""; echo "end"
    done
    sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
    echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
    sed -n "1,$((KOPF-1))p" tests/rkeffekte.test.luau
    cat tests/rkknall.test.luau
  } > "$T/t.luau"
  (cd "$T" && "$L" -O2 t.luau); rc=$?
  rm -rf "$T"
  return $rc
}
if [ -z "$GEGEN" ]; then lauf "" ""; exit $?; fi
schlecht=0
while IFS='|' read -r name modul NUR befehl; do
  [ -n "$name" ] || continue
  aus=$(lauf "$modul" "$befehl" 2>&1 < /dev/null); rc=$?
  erste=$(echo "$aus" | grep -m1 '✗')
  if [ $rc -eq 0 ] || echo "$aus" | grep -q "Gegenprobe greift nicht"; then echo "✗ Gegenprobe „$name“ fällt NICHT auf"; schlecht=1; else echo "✓ Gegenprobe „$name“ fällt auf: $(echo "$erste" | cut -c1-200)"; fi
done <<'ENDE'
Der Schall kommt sofort an|client/Knallton|Töne|s/^KT.SCHALL = 450/KT.SCHALL = 4e9/
Fern klingt es so hell wie nah|client/Knallton|Töne|s/s.laut \* 0.75, pos, s.weit \* 1.3, KT.wegFern())/s.laut, pos, s.weit, KT.wegNah())/
Die Ohren werden nie taub|client/Knallton|Töne|s/if d < knapp then/if false then/
Kein Doppler|client/Raketenbild|Anflug|s/Knallton.doppler(b.v)/1/
Das Brausen schwillt nicht an|client/Raketenbild|Anflug|s/^RB.ANSCHWELLEN = 2/RB.ANSCHWELLEN = 0/
Rote Ringe beim Titan|client/Raketenbild|Einschlag|s/rgb(224, 204, 176), radius/rgb(255, 60, 40), radius/
Jeder Krater raucht ewig|client/Rkknall|Einschlag|s/bis = os.clock() + sek }/bis = math.huge }/
Trümmer ohne Obergrenze|client/Knallbild|Granaten|s/stueckNr = stueckNr % hoechstens + 1/stueckNr = stueckNr + 1/
Innenraum wird nicht erkannt|client/Knallbild|Granaten|s/l.innen, l.decke = true, oben.Position/l.decke = oben.Position/
Jeder Boden ist Stein|client/Knallbild|Granaten|s/E.materialArt(hit.Material)/"stein"/
Stücke bleiben schief liegen|client/Basenbild|Bauwerk|s/\* flach(x.lage, x.teil.Size)/* x.lage.Rotation/
Bauwerke verschwinden sofort|client/Basenbild|Finale|s/if o and Rkfinale.haelt(b.ort.Position) then continue end/if false then continue end/
Alle Bauwerke auf einmal|client/Rkfinale|Finale|s/^RF.KETTE = .*/RF.KETTE = { 0.01, 0.02 }/
Die Kette läuft von innen nach außen|client/Rkfinale|Finale|s/(a.pos - p0).Magnitude > (b.pos - p0).Magnitude/(a.pos - p0).Magnitude < (b.pos - p0).Magnitude/
Die Kamera beruhigt sich nicht|client/Basenbild|Finale|s/1.1 \* math.exp(-1.5 \* s)/1.1/
Kurze Fassung mit Sirene|client/Rkfinale|Kurz|s/if not k then f.sirene =/if true then f.sirene =/
Das Finale läuft ohne Karte weiter|client/Rkfinale|Abbruch|s/^	table.clear(RF.faelle)$/	do end/
Der Farbschleier bleibt liegen|client/Rkfinale|Finale|s/task.delay(0.55, function/task.delay(1e9, function/
Trümmer überleben die Karte|client/Basenbild|Abbruch|s/for _, x in brocken do x.teil:Destroy() end/do end/;s/^		table.clear(brocken)$/		do end/
Der Server wartet nur 2,8 s|server/Raketen|Server|s/^RK.NACHSPIEL = 4.6/RK.NACHSPIEL = 2.8/
Der Server sagt nicht, was mitfällt|server/Raketen|Server|s/fall = if still then true else nil/fall = nil/
ENDE
exit $schlecht
