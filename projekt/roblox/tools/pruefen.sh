#!/bin/sh
# Prüft allen Roblox-Code gegen die echten Roblox-Befehle (luau-lsp) die Regeln mit Zahlen aus Blechduell
# und den Ablauf (Server und Spieler-Teil in einer Roblox-Nachbildung, mehrere Matches).
# Braucht: rojo, luau-lsp, luau (Programme von GitHub) und die Datei globalTypes.d.luau von luau-lsp.
#   BIN=/ordner/mit/programmen DEFS=/pfad/globalTypes.d.luau sh tools/pruefen.sh
cd "$(dirname "$0")/.." || exit 1
BIN=${BIN:-.}; DEFS=${DEFS:-globalTypes.d.luau}
"$BIN/rojo" sourcemap default.project.json -o sourcemap.json || exit 1
"$BIN/luau-lsp" analyze --sourcemap sourcemap.json --definitions "@roblox=$DEFS" --ignore "src/shared/Daten.luau" src; rc=$?
LUAU="$BIN/luau" sh tests/lauf.sh | tail -1 || rc=1
LUAU="$BIN/luau" sh tests/spiel.sh | tail -1 || rc=1
exit $rc
