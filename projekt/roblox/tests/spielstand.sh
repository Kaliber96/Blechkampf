#!/bin/sh
# Spielstand, Einstieg und Bestenliste: Server und Spieler-Teil starten wie im Ablauf-Test, danach nur diese Prüfungen (Sekunden statt Minuten).
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 2b) Lobby“). Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/spielstand.sh        (SAAT=<Zahl> für einen anderen Zufall)
# DATEI=tools/fortschritt-rechnen.luau: statt der Prüfungen die Rechnung zur Fortschritt-Schleife (dieselbe Abrechnung wie im Spiel)
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 2b) Lobby' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Marke „-- 2b) Lobby“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo "local TEILE = \"${TEILE:-}\"" # nur diese Abschnitte (tests/laden.test.luau), z. B. TEILE="1 7"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau src/first/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"
    # NUMMERN="fresh=901 vip=902 …": diese Nummern statt der aus src/shared/Verkauf.luau, alle nicht genannten Artikel stehen dann auf 0.
    # Steht „passplus“ dabei, ist auch seine Sperre offen. NUMMERN="" (gesetzt, aber leer): alles aus
    if [ "$n" = shared/Verkauf ] && [ -n "${NUMMERN+x}" ]; then
      C='s/, nummer = [0-9]*, angebot = [a-z]*,/, nummer = 0, angebot = true,/'
      for x in $NUMMERN; do
        C="$C;s/\\(id = \"${x%%=*}\", art = \"[a-z]*\", nummer = \\)0/\\1${x#*=}/"
        [ "${x%%=*}" = passplus ] && C="$C;s/^V.PASS_PLUS_SPERRE = true/V.PASS_PLUS_SPERRE = false/"
      done
      sed "$C" "$f"
    else cat "$f"; fi
    echo ""; echo "end"
  done
  # ECHTER_START=1: ohne das Attribut „PauseStart“, die Lobby wartet wie im echten Spiel auf die erste Stimme
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau | if [ -n "${ECHTER_START:-}" ]; then sed '/^M.workspace:SetAttribute("PauseStart"/d'; else cat; fi
  cat "${DATEI:-tests/spielstand.test.luau}"
} > "$T/t.luau"
cd "$T" && "$L" t.luau; rc=$?
rm -rf "$T"
exit $rc
