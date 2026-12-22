#!/bin/sh
# Prüft allen Roblox-Code gegen die echten Roblox-Befehle (luau-lsp) die Regeln mit Zahlen aus Blechduell
# einzelne Bots an der Werkbank (Sekunden) und den Ablauf (Server und Spieler-Teil in einer Roblox-Nachbildung, mehrere Matches).
# Braucht: rojo, luau-lsp, luau (Programme von GitHub) und die Datei globalTypes.d.luau von luau-lsp.
#   BIN=/ordner/mit/programmen DEFS=/pfad/globalTypes.d.luau sh tools/pruefen.sh
cd "$(dirname "$0")/.." || exit 1
BIN=${BIN:-.}; DEFS=${DEFS:-globalTypes.d.luau}
"$BIN/rojo" sourcemap default.project.json -o sourcemap.json || exit 1
"$BIN/luau-lsp" analyze --sourcemap sourcemap.json --definitions "@roblox=$DEFS" --ignore "src/shared/Daten.luau" src; rc=$?
# Rote Prüfungen (✗) werden einzeln gezeigt; schlägt ein Test fehl, endet dieses Skript mit Fehler. Alle drei laufen gleichzeitig.
P=$(mktemp -d)
for t in lauf werkbank spiel; do (LUAU="$BIN/luau" sh tests/$t.sh > "$P/$t" 2>&1; echo $? > "$P/$t.rc") & done
wait
for t in lauf werkbank spiel; do
  [ "$(cat "$P/$t.rc")" = 0 ] || rc=1
  grep "✗" "$P/$t"
  tail -1 "$P/$t"
done
rm -rf "$P"
# Töne: Die Namen in der Zip müssen genau die Namen sein, die das Spiel kennt (ERSATZ in src/client/Waffe.luau)
# Windows: „python3“ ist dort oft nur ein Verweis auf den Laden – mit PY=/pfad/zu/python.exe ein echtes angeben
"${PY:-python3}" - <<'PY' || rc=1
import re, zipfile, sys
sys.stdout.reconfigure(encoding='utf-8')
t = open('src/client/Waffe.luau', encoding='utf-8').read()
block = t[t.index('local ERSATZ'):t.index('W.TON_NAMEN')]
spiel = set(re.findall(r'(\w+) = \{ "', block))
datei = {n[:-4] for n in zipfile.ZipFile('toene/Blechduell-Toene.zip').namelist()}
if spiel != datei or len(spiel) != 35:
    print('✗ Töne: Zip und Spiel passen nicht zusammen – nur im Spiel:', sorted(spiel - datei), 'nur in der Zip:', sorted(datei - spiel)); sys.exit(1)
print('Töne: %d Dateien in der Zip, %d Namen im Spiel – gleich' % (len(datei), len(spiel)))
PY
exit $rc
