#!/bin/sh
# Zombies, zmstudio: was erst im echten Studio auffiel (R-4.4) – zu helle Lampen und Zombies, die dem Spieler auf den Kopf springen.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/zmstudio.sh    (SAAT=<Zahl> für einen anderen Zufall)
cd "$(dirname "$0")/.." || exit 1
DATEI=tests/zmstudio.test.luau exec sh tests/zmnachlese.sh
