#!/bin/sh
# Blutmond und Vulkan: Der Mond liegt am Boden und verfinstert sich, der Vulkan hat Ruhe, Grollen, Ausbruch und Ausklang; Grenzen je Grafikstufe, kein Sprung am Ende der Runde
# (src/shared/AuraTeil4.luau). Was für alle Auren gilt, prüft auren.sh.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/mondvulkan.sh      (SAAT=<Zahl> für einen anderen Zufall; PROJEKT=<Ordner> prüft einen anderen Stand;
#          VULKANRUNDE=<Sekunden>, wenn der Vulkan dort einen anderen Takt hat)
HIER=$(cd "$(dirname "$0")" && pwd) || exit 1
cd "${PROJEKT:-$HIER/..}" || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ mondvulkan: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; rm -rf "$T"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo "local VULKANRUNDE = ${VULKANRUNDE:-5.4}"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  cat "$HIER/mondvulkan.test.luau"
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau; rc=$?
rm -rf "$T"
exit $rc
