#!/bin/sh
# Prüft die Regeln außerhalb von Roblox. Braucht das Programm „luau“ (github.com/luau-lang/luau).
# Aufruf:  LUAU=/pfad/zu/luau sh tests/lauf.sh
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); L=${LUAU:-luau}
# Zeichen, die in den Roblox-Schriften fehlen (leeres Kästchen: ▸ ✕ ⟳) oder auf Dunkel unlesbar sind (✔ ✖), dürfen in keinem Text stehen.
# Geprüft in echtem Studio am 22.12.; Kommentare zählen nicht.
SCHLECHT=$(grep -rnE '▸|✕|⟳|✔|✖' src --include='*.luau' | grep -vE '^[^:]*:[0-9]+:[[:space:]]*--' | grep -E '"[^"]*(▸|✕|⟳|✔|✖)')
if [ -n "$SCHLECHT" ]; then echo "  ✗ Zeichen, die Roblox nicht zeigen kann:"; echo "$SCHLECHT"; rm -rf "$T"; exit 1; fi
echo "  ✓ Kein Text enthält Zeichen, die in den Roblox-Schriften fehlen"
sed 's/^local D = {}/local D = {}/' src/shared/Daten.luau > "$T/Daten.luau"
cp src/shared/PerkDaten.luau "$T/PerkDaten.luau"
cp src/shared/RaketenDaten.luau "$T/RaketenDaten.luau"
sed 's/require(script.Parent.Daten)/require(".\/Daten")/; s/require(script.Parent.PerkDaten)/require(".\/PerkDaten")/; s/require(script.Parent.RaketenDaten)/require(".\/RaketenDaten")/' src/shared/Regeln.luau > "$T/Regeln.luau"
cp src/shared/FortschrittDaten.luau "$T/FortschrittDaten.luau"
cp src/shared/ModellDaten.luau "$T/ModellDaten.luau"
cp src/shared/Gesten.luau "$T/Gesten.luau"
# Zier.luau braucht von Roblox nur Color3.fromRGB
{ echo 'local Color3 = { fromRGB = function(r: number, g: number, b: number): any return { r, g, b } end }'; sed 's/{ Color3 }/any/' src/shared/Zier.luau; } > "$T/Zier.luau"
{ echo 'local Color3 = { fromRGB = function(r: number, g: number, b: number): any return { r, g, b } end }'; sed 's/require(script.Parent.\([A-Za-z]*\))/require(".\/\1")/' src/shared/Passmonat.luau; } > "$T/Passmonat.luau"
sed 's/require(script.Parent.Daten)/require(".\/Daten")/; s/require(script.Parent.FortschrittDaten)/require(".\/FortschrittDaten")/; s/require(script.Parent.ModellDaten)/require(".\/ModellDaten")/; s/require(script.Parent.Zier)/require(".\/Zier")/; s/require(script.Parent.Passmonat)/require(".\/Passmonat")/' src/shared/Fortschritt.luau > "$T/Fortschritt.luau"
sed 's/require(script.Parent.Daten)/require(".\/Daten")/; s/require(script.Parent.Regeln)/require(".\/Regeln")/; s/require(script.Parent.Fortschritt)/require(".\/Fortschritt")/; s/require(script.Parent.Gesten)/require(".\/Gesten")/' src/shared/Ziele.luau > "$T/Ziele.luau"
{ echo 'local D=require("./Daten") local R=require("./Regeln") local F=require("./Fortschritt") local Z=require("./Ziele") local f=(function(...)'; cat tests/regeln.test.luau; echo 'end)(D,R,F,Z) if f~=0 then error("Fehler") end'; } > "$T/t.luau"
cd "$T" && "$L" t.luau; rc=$?; rm -rf "$T"; exit $rc
