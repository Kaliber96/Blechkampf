#!/bin/bash
# lauf.sh <Ordner> <Aufloesung> <spp> [Blender-Extra...]: ganze Filmstrecke rendern, entrauschen, nachbearbeiten (läuft bis zum Ende, überspringt Fertiges)
# Voraussetzungen: Blender 4.0 (Befehl "blender"), Roboter-JSON aus tools/intro/export-roboter.js in $ROB, PYTHONPATH mit numpy + OpenEXR + oidn (Intel Open Image Denoise).
# Beispiel (so entstand der Film im Spiel):  ROB=/pfad/rob PYTHONPATH=/pfad/pylibs ./lauf.sh /pfad/out 1280x720 32
D=$1; RES=$2; SPP=$3; shift 3
here=$(cd "$(dirname "$0")" && pwd)
: "${ROB:?ROB (Ordner mit a.json und b.json) fehlt}"
nice blender -b -P $here/intro_bau.py -- $D --rob $ROB --res $RES --spp $SPP --meta "$@" 2>&1 | grep "BILD\|Error\|Traceback" > $D/render.log
for f in $(seq 1 157); do python3 $here/denoise.py $D $f $f > /dev/null; done
nice blender -b -P $here/nachbearb.py -- $D 1 157 --res $RES 2>&1 | grep -c NACH > $D/nach.log
echo FERTIG > $D/fertig.txt
