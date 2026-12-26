#!/bin/sh
# Mehr für Klassik: Sonderrunden, Schrottring, Kombos, Entscheidung, Zweikampf, Karten-Wahl, neue Fähigkeiten, Rache – am echten Server, dazu die Anzeige des Spielers.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/klassikneu.sh      (SAAT=<Zahl> für einen anderen Zufall)
# Gegenprobe: In einem Stand ohne diese Neuerungen ist die Reihe rot.
cd "$(dirname "$0")/.." || exit 1
rc=0
DATEI=tests/klassikneu.test.luau sh tests/modi.sh || rc=$?
# Zum Schluss: Überdeckt in der Anzeige ein Text den anderen, eine Meldung einen Knopf? (Handy 568×320, 667×375, 844×390 und PC 1280×720)
MODUS=kl sh tests/anzeige.sh || rc=1
exit $rc
