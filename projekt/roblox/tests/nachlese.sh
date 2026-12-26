#!/bin/sh
# Nachlese: Funde der unabhängigen Durchsicht vom 26.12. – Siegerehrung nach torloser Verlängerung, Wetter und Ring für Untätige, Köder, Überstunde, Sprungdüse.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/nachlese.sh
cd "$(dirname "$0")/.." || exit 1
DATEI=tests/nachlese.test.luau exec sh tests/modi.sh
