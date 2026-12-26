#!/bin/sh
# Team-Deathmatch, die Zusätze: Serienlohn, Marken, Sendezone, Verstärker, Kopfgeld, Aufholhilfe, Schlussphase, Spieler des Matches – Server, Bots und Spieler-Teil.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/teamsneu.sh
cd "$(dirname "$0")/.." || exit 1
rc=0
DATEI=tests/teamsneu.test.luau sh tests/modi.sh || rc=$?
# Zum Schluss: Überdeckt in der Anzeige ein Text den anderen, eine Meldung einen Knopf? (Handy 568×320, 667×375, 844×390 und PC 1280×720)
MODUS=tdm sh tests/anzeige.sh || rc=1
exit $rc
