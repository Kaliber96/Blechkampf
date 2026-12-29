#!/bin/sh
# Hausboden-Prüfungen: In den begehbaren Häusern liegt nichts auf dem Fußboden, was nach draußen gehört (Mittelbild, Pfützen, Anbauten), und nichts flackert.
# Aufbau wie tests/kartenbild.sh. Aufruf:  LUAU=/pfad/zu/luau sh tests/hausboden.sh      (KARTEN=Neonkreuzung prüft nur diese Karte)
cd "$(dirname "$0")/.." || exit 1
TEIL=hausboden exec sh tests/kartenbild.sh
