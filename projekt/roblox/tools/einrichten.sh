#!/bin/sh
# Lädt die vier Prüfprogramme von GitHub in einen Ordner (feste Fassungen, damit jede Sitzung gleich prüft).
#   sh tools/einrichten.sh [Ordner]        (Vorgabe: /tmp/blechduell-werkzeug)
# Was schon da ist, bleibt. Danach prüfen mit der Zeile, die am Ende steht. Für Linux (x86_64), braucht curl und unzip.
set -e
Z=${1:-/tmp/blechduell-werkzeug}
ROJO=7.6.1; LSP=1.71.0; LUAU=0.701
mkdir -p "$Z/bin"
holen() { # Programm, Adresse
  [ -x "$Z/bin/$1" ] && { echo "schon da: $1"; return; }
  curl -fsSL --retry 3 -o "$Z/$1.zip" "$2"
  unzip -qo "$Z/$1.zip" -d "$Z/bin"; rm -f "$Z/$1.zip"; chmod +x "$Z/bin/$1"
  echo "geladen: $1"
}
holen rojo "https://github.com/rojo-rbx/rojo/releases/download/v$ROJO/rojo-$ROJO-linux-x86_64.zip"
holen luau-lsp "https://github.com/JohnnyMorganz/luau-lsp/releases/download/$LSP/luau-lsp-linux-x86_64.zip"
holen luau "https://github.com/luau-lang/luau/releases/download/$LUAU/luau-ubuntu.zip"
D="$Z/globalTypes.d.luau"
if [ -s "$D" ]; then echo "schon da: globalTypes.d.luau"; else
  curl -fsSL --retry 3 -o "$D.neu" "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/$LSP/scripts/globalTypes.d.luau"
  mv "$D.neu" "$D"; echo "geladen: globalTypes.d.luau"
fi
echo "Prüfen mit: BIN=$Z/bin DEFS=$D sh tools/pruefen.sh"
