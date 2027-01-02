#!/bin/sh
# Hauszier-Prüfungen: Begehbare Häuser haben außen Rahmen, Läden, Gesims, Rinne und Dachreihen (src/client/Hauszier.luau) und dieselben Tafeln, Rohre und Kästen
# wie die Wände der Karte (src/client/Mauerwerk.luau). Türen und Fenster bleiben frei, nichts flackert, niemand stößt daran.
# Aufbau wie tests/kartenbild.sh. Aufruf:  LUAU=/pfad/zu/luau sh tests/hauszier.sh      (KARTEN=Neonkreuzung prüft nur diese Karte)
cd "$(dirname "$0")/.." || exit 1
TEIL=hauszier exec sh tests/kartenbild.sh
