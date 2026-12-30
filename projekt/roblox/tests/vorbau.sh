#!/bin/sh
# Vorausbau-Prüfungen: Die nächste Karte entsteht in Häppchen, während der Start herunterläuft, und ist danach genau dieselbe wie in einem Rutsch gebaut (Takt, Karten, Lobby).
# Aufbau wie tests/kartenbild.sh. Aufruf:  LUAU=/pfad/zu/luau sh tests/vorbau.sh      (KARTEN=Werkhalle prüft nur diese Karte)
cd "$(dirname "$0")/.." || exit 1
TEIL=vorbau exec sh tests/kartenbild.sh
