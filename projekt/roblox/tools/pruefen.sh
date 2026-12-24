#!/bin/sh
# Prüft allen Roblox-Code gegen die echten Roblox-Befehle (luau-lsp) die Regeln mit Zahlen aus Blechduell
# einzelne Bots an der Werkbank (Sekunden) und den Ablauf (Server und Spieler-Teil in einer Roblox-Nachbildung, mehrere Matches).
# Braucht: rojo, luau-lsp, luau (Programme von GitHub) und die Datei globalTypes.d.luau von luau-lsp.
#   BIN=/ordner/mit/programmen DEFS=/pfad/globalTypes.d.luau sh tools/pruefen.sh
cd "$(dirname "$0")/.." || exit 1
BIN=${BIN:-.}; DEFS=${DEFS:-globalTypes.d.luau}
"$BIN/rojo" sourcemap default.project.json -o sourcemap.json || exit 1
"$BIN/luau-lsp" analyze --sourcemap sourcemap.json --definitions "@roblox=$DEFS" --ignore "src/shared/Daten.luau" src; rc=$?
# Rote Prüfungen (✗) werden einzeln gezeigt; schlägt ein Test fehl, endet dieses Skript mit Fehler. Alle laufen gleichzeitig.
P=$(mktemp -d); T=$(cd tests && ls *.sh | grep -v jagd | sed "s/\.sh$//")
for t in $T; do (LUAU="$BIN/luau" sh tests/$t.sh > "$P/$t" 2>&1; echo $? > "$P/$t.rc") & done
wait
for t in $T; do
  [ "$(cat "$P/$t.rc")" = 0 ] || rc=1
  grep "✗" "$P/$t"
  tail -1 "$P/$t"
done
rm -rf "$P"
# Sprachen: Passen die erzeugten Tabellen (src/shared/Sprachen, Ladetexte) noch zu tools/sprachen?
"${PY:-python3}" tools/sprache.py --pruefen || rc=1
# Kennt die Nachbildung jede Klasse und jedes Enum, das der Code benutzt? Sonst würde sie Falsches durchlassen (tools/roblox-klassen.luau)
"${PY:-python3}" tools/roblox-klassen.py --pruefen || rc=1
# Töne: Die Namen in der Zip müssen genau die 35 Namen sein, die das Spiel kennt (TOENE in src/client/Ton.luau) – sonst gälte ein
# hochgeladener Ton des Besitzers nicht. Außerdem braucht jeder Ton eine Roblox-Nummer und einen Ersatz, der in STANDARD steht.
# Windows: „python3“ ist dort oft nur ein Verweis auf den Laden – mit PY=/pfad/zu/python.exe ein echtes angeben
"${PY:-python3}" - <<'PY' || rc=1
import re, zipfile, sys
sys.stdout.reconfigure(encoding='utf-8')
t = open('src/client/Ton.luau', encoding='utf-8').read()
def block(von, bis): return t[t.index(von):t.index(bis)]
ZEILE = re.compile(r'^\t(\w+) = \{ id = \{ ([\d, ]+) \}.*ersatz = \{ "(\w+)"', re.M)
alt, neu = block('local TOENE', 'T.TON_NAMEN'), block('local NEU', 'T.NEU')
standard = set(re.findall(r'(\w+) = "rbxasset://', block('local STANDARD', 'export type')))
spiel = {n for n, _, _ in ZEILE.findall(alt)}
datei = {n[:-4] for n in zipfile.ZipFile('toene/Blechduell-Toene.zip').namelist()}
if spiel != datei or len(spiel) != 35:
    print('✗ Töne: Zip und Spiel passen nicht zusammen – nur im Spiel:', sorted(spiel - datei), 'nur in der Zip:', sorted(datei - spiel)); sys.exit(1)
schlecht = [n for n, ids, e in ZEILE.findall(alt + neu) if e not in standard or any(len(i.strip()) < 8 for i in ids.split(','))]
offen = [z.strip()[:60] for z in (alt + neu).split('\n') if re.match(r'^\t\w+ = \{', z) and not ZEILE.match(z)]
if schlecht or offen:
    print('✗ Töne: ohne Roblox-Nummer oder ohne gültigen Ersatz:', schlecht, offen); sys.exit(1)
print('Töne: %d Dateien in der Zip, %d Namen im Spiel – gleich; dazu %d neue, alle mit Roblox-Nummer und Ersatz' % (len(datei), len(spiel), len(ZEILE.findall(neu))))
PY
exit $rc
