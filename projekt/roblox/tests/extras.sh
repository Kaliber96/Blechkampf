#!/bin/sh
# Private Runden: Jedes Extra von Team-Deathmatch, Klassik und Raketenkrieg lässt sich einzeln abstellen, alles andere läuft dabei weiter – und die
# nächste öffentliche Runde hat wieder alles. Dazu: Kommando und Kisten-Gutschein überstehen eine Pause in der Lobby.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/extras.sh
cd "$(dirname "$0")/.." || exit 1
DATEI=tests/extras.test.luau exec sh tests/modi.sh
