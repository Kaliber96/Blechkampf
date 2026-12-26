#!/bin/sh
# Rundenregeln und Zusatz: Ohne eigene Regeln ist alles wie immer; mit eigenen gelten sie überall, und danach ist wieder alles normal. Dazu der Lohn.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/rundenregeln.sh
cd "$(dirname "$0")/.." || exit 1
DATEI=tests/rundenregeln.test.luau exec sh tests/modi.sh
