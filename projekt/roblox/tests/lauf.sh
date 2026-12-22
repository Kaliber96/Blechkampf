#!/bin/sh
# Prüft die Regeln außerhalb von Roblox. Braucht das Programm „luau“ (github.com/luau-lang/luau).
# Aufruf:  LUAU=/pfad/zu/luau sh tests/lauf.sh
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
sed 's/^local D = {}/local D = {}/' src/shared/Daten.luau > "$T/Daten.luau"
cp src/shared/PerkDaten.luau "$T/PerkDaten.luau"
cp src/shared/RaketenDaten.luau "$T/RaketenDaten.luau"
sed 's/require(script.Parent.Daten)/require(".\/Daten")/; s/require(script.Parent.PerkDaten)/require(".\/PerkDaten")/; s/require(script.Parent.RaketenDaten)/require(".\/RaketenDaten")/' src/shared/Regeln.luau > "$T/Regeln.luau"
cp src/shared/FortschrittDaten.luau "$T/FortschrittDaten.luau"
cp src/shared/ModellDaten.luau "$T/ModellDaten.luau"
sed 's/require(script.Parent.Daten)/require(".\/Daten")/; s/require(script.Parent.FortschrittDaten)/require(".\/FortschrittDaten")/; s/require(script.Parent.ModellDaten)/require(".\/ModellDaten")/' src/shared/Fortschritt.luau > "$T/Fortschritt.luau"
sed 's/require(script.Parent.Daten)/require(".\/Daten")/; s/require(script.Parent.Regeln)/require(".\/Regeln")/; s/require(script.Parent.Fortschritt)/require(".\/Fortschritt")/' src/shared/Ziele.luau > "$T/Ziele.luau"
{ echo 'local D=require("./Daten") local R=require("./Regeln") local F=require("./Fortschritt") local Z=require("./Ziele") local f=(function(...)'; cat tests/regeln.test.luau; echo 'end)(D,R,F,Z) if f~=0 then error("Fehler") end'; } > "$T/t.luau"
cd "$T" && "$L" t.luau; rc=$?; rm -rf "$T"; exit $rc
