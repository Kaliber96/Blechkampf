#!/bin/sh
# Graffiti-Prüfungen: gesprühte Wandbilder (Motive, Plätze an den Wänden, Malen, Aufräumen) und die gestörten Leuchttafeln der Neonstadt.
# Jede Prüfung hat ihre Gegenprobe: Sie muss einen eingebauten Fehler auch finden.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/graffiti.sh      (KARTEN=1,2,16 für nur diese Karten; NUR=motive prüft bloß die Motive, in wenigen Sekunden)
# Gegenprobe am alten Stand (dort hängen noch Herz, „24H“ und Akku – muss rot sein):  PROJEKT=/pfad/zum/alten/stand sh tests/graffiti.sh
cd "$(dirname "$0")/.." || exit 1
HIER=$(pwd); T=$(mktemp -d); L=${LUAU:-luau}
cd "${PROJEKT:-$HIER}" || exit 1
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Graffiti-Prüfung: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
# Hat eine Motiv-Datei einen Tippfehler, sagt die Prüfung das mit der Zeilennummer (und ist rot), prüft die anderen Dateien aber trotzdem
# (Probelauf ohne Roblox: Die erste Zeile, ein Kommentar, wird zu einem „script“, mit dem require die Nachbardateien findet – die Zeilennummern bleiben)
KAPUTT=" "
mkdir "$T/probe"
for f in src/client/Graffiti*.luau; do
  [ -f "$f" ] && sed '1s/^--.*/local script = { Parent = setmetatable({}, { __index = function(_, n) return ".\/" .. n end }) }/' "$f" > "$T/probe/$(basename "$f")"
done
for f in src/client/GraffitiBilder*.luau; do
  [ -f "$f" ] || continue
  if ! MELDUNG=$(cd "$T/probe" && "$L" "$(basename "$f")" 2>&1); then
    echo "  ✗ $f lässt sich nicht lesen: $(echo "$MELDUNG" | head -1)"; KAPUTT="$KAPUTT$f "
  fi
done
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo "local NUR_KARTEN = \"${KARTEN:-}\""
  echo "local NUR_MOTIVE = $([ "${NUR:-}" = motive ] && echo true || echo false)"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    case "$KAPUTT" in *" $f "*) echo "MOD[\"$n\"] = function() return {} end"; continue;; esac
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  cat "$HIER/tests/graffiti.test.luau"
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau; rc=$?
rm -rf "$T"
[ "$KAPUTT" = " " ] || rc=1
exit $rc
