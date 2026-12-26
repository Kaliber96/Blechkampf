#!/bin/sh
# Private Runden: Beitritts-Code, Kurzspeicher und Serverwechsel (Privatwechsel.luau) gegen eine Nachbildung mit den Fehlern und Grenzen von Roblox.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/privatneu.sh
cd "$(dirname "$0")/.." || exit 1
DATEI=tests/privatneu.test.luau exec sh tests/modi.sh
