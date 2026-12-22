#!/bin/sh
# Prüft allen Roblox-Code gegen die echten Roblox-Befehle (luau-lsp) die Regeln mit Zahlen aus Blechduell
# einzelne Bots an der Werkbank (Sekunden) und den Ablauf (Server und Spieler-Teil in einer Roblox-Nachbildung, mehrere Matches).
# Braucht: rojo, luau-lsp, luau (Programme von GitHub) und die Datei globalTypes.d.luau von luau-lsp.
#   BIN=/ordner/mit/programmen DEFS=/pfad/globalTypes.d.luau sh tools/pruefen.sh
cd "$(dirname "$0")/.." || exit 1
BIN=${BIN:-.}; DEFS=${DEFS:-globalTypes.d.luau}
"$BIN/rojo" sourcemap default.project.json -o sourcemap.json || exit 1
"$BIN/luau-lsp" analyze --sourcemap sourcemap.json --definitions "@roblox=$DEFS" --ignore "src/shared/Daten.luau" src; rc=$?
# Rote Prüfungen (✗) werden einzeln gezeigt; schlägt ein Test fehl, endet dieses Skript mit Fehler
for t in lauf roboter werkbank spiel; do
  A=$(LUAU="$BIN/luau" sh tests/$t.sh 2>&1) || rc=1
  echo "$A" | grep "✗"
  echo "$A" | tail -1
done
# Töne: Die Namen in der Zip müssen genau die Namen sein, die das Spiel kennt (ERSATZ in src/client/Waffe.luau)
python3 - <<'PY' || rc=1
import re, zipfile, sys
t = open('src/client/Waffe.luau', encoding='utf-8').read()
block = t[t.index('local ERSATZ'):t.index('W.TON_NAMEN')]
spiel = set(re.findall(r'(\w+) = \{ "', block))
datei = {n[:-4] for n in zipfile.ZipFile('toene/Blechduell-Toene.zip').namelist()}
if spiel != datei or len(spiel) != 35:
    print('✗ Töne: Zip und Spiel passen nicht zusammen – nur im Spiel:', sorted(spiel - datei), 'nur in der Zip:', sorted(datei - spiel)); sys.exit(1)
print('Töne: %d Dateien in der Zip, %d Namen im Spiel – gleich' % (len(datei), len(spiel)))
PY
exit $rc
