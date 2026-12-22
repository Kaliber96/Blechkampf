#!/bin/sh
# Lädt die vier Prüfprogramme von GitHub in einen Ordner (feste Fassungen, damit jede Sitzung gleich prüft).
#   sh tools/einrichten.sh [Ordner]        (Vorgabe: /tmp/blechduell-werkzeug)
# Was schon da ist, bleibt. Danach prüfen mit der Zeile, die am Ende steht.
# Für Linux (x86_64), Windows (Git Bash) und Mac. Braucht curl und zum Entpacken eines von: unzip, tar von Windows/Mac, Python.
set -e
Z=${1:-/tmp/blechduell-werkzeug}
ROJO=7.6.1; LSP=1.71.0; LUAU=0.701
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) S=windows; E=.exe; AR="rojo-$ROJO-windows-x86_64"; AL=luau-lsp-win64; AU=luau-windows ;;
  Darwin) S=mac; E=; AR="rojo-$ROJO-macos-$([ "$(uname -m)" = arm64 ] && echo aarch64 || echo x86_64)"; AL=luau-lsp-macos; AU=luau-macos ;;
  *) S=linux; E=; AR="rojo-$ROJO-linux-x86_64"; AL=luau-lsp-linux-x86_64; AU=luau-ubuntu ;;
esac
mkdir -p "$Z/bin"
entpacken() { # Zip, Zielordner
  if command -v unzip >/dev/null 2>&1; then unzip -qo "$1" -d "$2"
  elif [ -x /c/Windows/System32/tar.exe ]; then /c/Windows/System32/tar.exe -xf "$(cygpath -w "$1")" -C "$(cygpath -w "$2")"
  else tar -xf "$1" -C "$2"; fi
}
holen() { # Programm, Adresse
  [ -x "$Z/bin/$1$E" ] && { echo "schon da: $1"; return; }
  curl -fsSL --retry 3 -o "$Z/$1.zip" "$2"
  entpacken "$Z/$1.zip" "$Z/bin"; rm -f "$Z/$1.zip"; chmod +x "$Z/bin/$1$E"
  echo "geladen: $1"
}
holen rojo "https://github.com/rojo-rbx/rojo/releases/download/v$ROJO/$AR.zip"
holen luau-lsp "https://github.com/JohnnyMorganz/luau-lsp/releases/download/$LSP/$AL.zip"
holen luau "https://github.com/luau-lang/luau/releases/download/$LUAU/$AU.zip"
# Windows: luau braucht drei Dateien von Microsoft (VC-Laufzeit). Fehlen sie im System, liegen sie im Ordner von Roblox Studio.
if [ $S = windows ] && ! echo 'return 1' > "$Z/probe.luau" | "$Z/bin/luau.exe" "$(cygpath -m "$Z")/probe.luau" >/dev/null 2>&1; then
  Q=$(find "$LOCALAPPDATA/Roblox" "/c/Program Files (x86)/Roblox" -maxdepth 4 -name msvcp140.dll 2>/dev/null | head -1)
  [ -n "$Q" ] && cp "$(dirname "$Q")"/msvcp140.dll "$(dirname "$Q")"/vcruntime140*.dll "$Z/bin/" && echo "VC-Laufzeit aus dem Studio-Ordner kopiert"
fi
D="$Z/globalTypes.d.luau"
if [ -s "$D" ]; then echo "schon da: globalTypes.d.luau"; else
  curl -fsSL --retry 3 -o "$D.neu" "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/$LSP/scripts/globalTypes.d.luau"
  mv "$D.neu" "$D"; echo "geladen: globalTypes.d.luau"
fi
[ $S = windows ] && D=$(cygpath -m "$D")
echo "Prüfen mit: BIN=$Z/bin DEFS=$D sh tools/pruefen.sh"
