#!/bin/sh
# Zeichen-Prüfungen: Auf keiner Karte und nicht in der Lobby steht noch ein schlichtes Zeichen (Pfeil, Blitz, Herz, Nummer, Zielscheibe). Stattdessen gesprühte Bestien: an den Teamseiten, auf Bannern, Hochhäusern, Basen und am Funkturm, immer beim richtigen Team.
# Benutzt den Anfang von tests/spiel.test.luau (bis „-- 1) Server starten“) zum Laden der Module. Braucht „luau“.
# Aufruf:  LUAU=/pfad/zu/luau sh tests/zeichen.sh      (SAAT=<Zahl>; KARTEN=1,5,10 für nur diese Karten; Gegenprobe am alten Stand:  PROJEKT=/pfad/zum/alten/stand sh tests/zeichen.sh)
cd "$(dirname "$0")/.." || exit 1
HIER=$(pwd); T=$(mktemp -d); L=${LUAU:-luau}
# Ohne TEIL laufen beide Hälften nebeneinander (TEIL=1 sucht auf allen Karten nach alten Zeichen, TEIL=2 prüft die Bestien)
if [ -z "$TEIL" ]; then
  TEIL=1 sh tests/zeichen.sh > "$T/1" 2>&1 & A=$!
  TEIL=2 sh tests/zeichen.sh > "$T/2" 2>&1 & B=$!
  wait $A; ra=$?; wait $B; rb=$?
  cat "$T/1" "$T/2"; rm -rf "$T"
  [ $ra = 0 ] && [ $rb = 0 ]; exit $?
fi
cd "${PROJEKT:-$HIER}" || exit 1
# Emojis und Bildzeichen aus Schriften gehören nirgends mehr ins Spiel (Kommentare zählen nicht): Was ein Zeichen braucht, wird gezeichnet
EMOJI=0
if [ "$TEIL" = 1 ]; then
  E=$(printf '\360\237')
  printf '%s\n' "$E" ❄ ♥ ♡ ❤ ⚡ ► ▶ ◄ ➤ ➜ → ← ↑ ↓ ☯ ۞ ♪ ♫ ♬ ♩ ☠ ⚠ ☢ ☣ ✦ ▲ ▼ ⬆ ⬇ ★ ☆ ◆ ◇ ✓ ✔ ✗ ✖ ● ○ • ⚙ ✚ > "$T/bildzeichen"
  LISTE=$(LC_ALL=C grep -rnF -f "$T/bildzeichen" src --include='*.luau' | LC_ALL=C grep -v ':[[:space:]]*--' | LC_ALL=C sed 's/[[:space:]]--[[:space:]].*$//' | LC_ALL=C grep -F -f "$T/bildzeichen")
  if [ -z "$LISTE" ]; then echo "  ✓ Quelltext: kein Emoji und kein Bildzeichen aus Schriften (Stern, Raute, Haken, Punkt, Zahnrad, Herz, Blitz, Pfeil, Note, Schneeflocke, Warnzeichen)"
  else EMOJI=1; echo "  ✗ Quelltext: Emojis oder Bildzeichen aus Schriften: $(echo "$LISTE" | wc -l | tr -d ' ') Zeilen, z. B. $(echo "$LISTE" | cut -d: -f1,2 | head -4 | tr '\n' ' ')"; fi
fi
# „Fabric“ zeigt Roblox fast schwarz (ein Viertel der Farbe): Säcke, Vorhänge und Sitze waren kaum zu erkennen. Stoff = Leather, Teppich und Fell = Carpet
if [ "$TEIL" = 1 ]; then
  STOFF=$(grep -rnE '\.Fabric\b' src --include='*.luau' | grep -v ':[[:space:]]*--')
  if [ -z "$STOFF" ]; then echo "  ✓ Kein Bauteil ist aus „Fabric“ (fast schwarz)"
  else EMOJI=1; echo "  ✗ „Fabric“ (fast schwarz) in $(echo "$STOFF" | wc -l | tr -d ' ') Zeilen, z. B. $(echo "$STOFF" | cut -d: -f1,2 | head -4 | tr '\n' ' ')"; fi
fi
# Die kleinen 3D-Bilder (Fähigkeiten, Aufsätze, Gesten) und die Tasten sind Zeichnungen: Die Bausteine der alten Zeichen gibt es nicht mehr
if [ "$TEIL" = 1 ]; then
  ALT=$(grep -nE '\bt\.(kreuz|blitz|pfeil|strich)\b|local function (herz|sternspitzen|schluessel)\(|^[[:space:]]+(herz|pfeil|blitz) = \{ \{' src/client/PerkBild.luau src/client/Glas.luau | cut -d: -f1,2 | head -4 | tr '\n' ' ')
  if [ -z "$ALT" ]; then echo "  ✓ Kleine Bilder und Tasten: kein Kreuz, Blitz, Pfeil, Herz oder Stern als Baustein"
  else EMOJI=1; echo "  ✗ Kleine Bilder und Tasten: alte Zeichen sind noch da, z. B. $ALT"; fi
fi
ZEILE=$(grep -n '^-- 1) Server starten' tests/spiel.test.luau | cut -d: -f1)
[ -n "$ZEILE" ] || { echo "✗ Zeichen-Prüfung: Marke „-- 1) Server starten“ fehlt in tests/spiel.test.luau"; exit 1; }
cp tests/mock.luau "$T/mock.luau"
{
  echo "math.randomseed(${SAAT:-1})"
  echo "local FEST_SPUR = false"
  echo "local NUR_KARTEN = \"${KARTEN:-}\""
  echo "local TEIL = $TEIL"
  echo 'local M = require("./mock")'
  echo 'local MOD = {}'
  for f in src/shared/*.luau src/server/*.luau src/client/*.luau; do
    n=$(echo "$f" | sed 's#^src/##; s#\.server\.luau$##; s#\.client\.luau$##; s#\.luau$##')
    echo "MOD[\"$n\"] = function()"; cat "$f"; echo ""; echo "end"
  done
  sed -n "1,$((ZEILE-1))p" tests/spiel.test.luau
  echo 'local function holen(pfad) for i, p in knoten do if p == pfad then return req(i) end end error("fehlt " .. pfad) end'
  cat "$HIER/tests/zeichen.test.luau"
} > "$T/t.luau"
cd "$T" && "$L" -O2 t.luau; rc=$?
rm -rf "$T"
[ $rc = 0 ] && [ $EMOJI = 0 ]; exit $?
