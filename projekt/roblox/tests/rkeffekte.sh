#!/bin/sh
# Raketenkrieg: Animationen, Teilchen, Lichter und Töne am echten Server mit echtem Spieler-Teil – Starts, Einschläge, Türme, Schäden, Bauen, Umgebung,
# dazu die festen Obergrenzen je Grafik-Stufe und „nichts davon ändert das Spiel“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/rkeffekte.sh          (SAAT=<Zahl> für einen anderen Zufall)
# Nur einzelne Abschnitte:  NUR="Schaden Start" sh tests/rkeffekte.sh
# Rechenzeit: MESSEN=1 sh tests/rkeffekte.sh   misst nur (läuft auch auf älteren Ständen: diese beiden Dateien hineinkopieren).
# Gegenprobe: GEGEN=1 sh tests/rkeffekte.sh    baut nacheinander Fehler ein; jede Fassung muss durchfallen.
cd "$(dirname "$0")/.." || exit 1
L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ rkeffekte: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
lauf() { # $1 = Modul, $2 = sed-Befehl dafür (leer: unverändert)
  T=$(mktemp -d)
  cp tests/mock.luau "$T/mock.luau"
  {
    echo "local UHR = os.clock"
    echo "local MESSEN = ${MESSEN:-0} == 1"
    echo "local NUR = \"$NUR\""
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
    cat tests/rkeffekte.test.luau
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
Teile fahren nicht aus|client/Rkregung|Aufbau|s/^		p.CFrame = start$//
Teile bleiben schief stehen|client/Rkregung|Aufbau|s/local e = 1 - (1 - t) ^ 3/local e = 0.9 * t/; s/^		if t >= 1 then/		if t >= 2 then/; s/for _, z in b.zuege do z.teil.CFrame = z.nach end//
Bruchstellen bleiben nach der Reparatur|client/Rkregung|Schaden|s/for _, p in b.risse or {} do p:Destroy() end//; s/^	b.risse = {}$/	b.risse = b.risse or {}/
Bruchstellen schweben|client/Rkregung|Schaden|s/ \/ 2 + 0.03)$/ \/ 2 + 1.5)/
Schaden wächst nicht|client/Rkregung|Schaden|s/^R.BRUCH = .*$/R.BRUCH = { 1, 1, 1, 1 }/
Schutt hält auf|client/Rkregung|Schaden|s/^		p.CFrame = CFrame.new(platz)/		p.CanCollide = true p.CFrame = CFrame.new(platz)/
Tiefer Rauch je nach Grafik|client/Basenbild|Schaden|s/if dach < 9 then 0.4/if dach < 9 then 0.4 * viel/
Alles brennt voll|client/Basenbild|Schaden|s/^BB.BRAENDE = { 2, 4, 5 }/BB.BRAENDE = { 99, 99, 99 }/
Türme halten hart an|client/Basenbild|Türme|s/^BB.WEICH = 14/BB.WEICH = 1e9/
Keine Hülsen|client/Rkregung|Türme|s/^	Effekte.huelse(.*$//
Abfangrakete lädt nicht sichtbar|client/Kaufbau|Türme|s/if q then q.ab = os.clock() end//
Kuppel schimmert auch leer|client/Kaufbau|Türme|s/ and k:GetAttribute("Schirm") == true//
Warnlichter stehen still|client/Rkregung|Start|s/^R.UMLAUF = 0.55/R.UMLAUF = 0/
Kein Feuerstrahl|client/Basenbild|Start|s/^			strahl(true)$//
Klappen beben nicht|client/Basenbild|Start|s/^			b.bebtBis = jetzt + BB.BEBT$//
Startrauch steht hoch|client/Raketenbild|Start|s/W.zahl(1.5, 3.4, 4.3, 4.6)/W.zahl(3, 8, 11)/
Streuköpfe trennen sich nicht|client/Raketenbild|Einschläge|s/^RB.TRENN = 0.2/RB.TRENN = 2/
Streuköpfe zünden zusammen|client/Rkknall|Einschläge|s/^KN.STREUPAUSE = 0.22/KN.STREUPAUSE = 0/
Streuköpfe fliegen neben der Serverbahn|client/Raketenbild|Einschläge|s/^RB.FAECHER = 4/RB.FAECHER = 20/
Streurakete ohne eigene Explosion|client/Rkknall|Einschläge|s/W.ausstossen(p, "Streukugeln", 9)//
Rauch am Boden|client/Rkknall|Einschläge|s/^KN.UEBER = 9/KN.UEBER = 2/
Teilchen ohne Grenze|client/Effekte|Obergrenzen|s/^E.GRENZE = .*$/E.GRENZE = { 110, 420, 760 } local ALT = E.GRENZE/; s/math.floor(E.GRENZE\[/math.floor(5 * E.GRENZE[/
Zähler des Spiels zählt zu wenig|client/Effekte|Obergrenzen|s/E.fliegt += n$/E.fliegt += n * 0.3/
Blitze ohne Grenze|client/Effekte|Obergrenzen|s/if jetzt - blitze\[1\] < 1.02 or/if/
Töne ohne Deckel|client/Ton|Obergrenzen|s/if not d or laufend < d or/if true or not d or/
Planen nur auf Hoch|client/Rkstimmung|Umgebung|s/for i = 1, n do$/for i = 1, if stufe >= 3 then n else 1 do/
Lampen blitzen hell auf|client/Rkstimmung|Umgebung|s/Brightness = l.hell \* 0.3/Brightness = l.hell * 3/
Müde Lampen werden immer dunkler|client/Rkstimmung|Umgebung|s/alt\[l\] or {/{/
Vorrat ohne Ende|client/Rkknall|Vorrat|s/W.reihum(6, function/W.reihum(1e6, function/
ENDE
exit $schlecht
