#!/bin/sh
# Das Gefühl beim eigenen Abschuss: „Kling“ mit steigender Höhe, Glut an den Bildrändern, Ring und Lichtfleck am Gegner; bei Zombies leiser und seltener (Abschussgefuehl.luau).
# Aufruf:  LUAU=/pfad/zu/luau sh tests/abschuss.sh
cd "$(dirname "$0")/.." || exit 1
DATEI=tests/abschuss.test.luau exec sh tests/modi.sh
