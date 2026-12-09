#!/usr/bin/env python3
# Steckt das Intro-Video als Datenblock (#introVid, Base64) in Blechduell.html – ersetzt einen vorhandenen Block, sonst neu vor dem ersten <script>.
# Aufruf (aus dem Ordner projekt/):  python3 tools/intro/einbetten.py tools/intro/intro.mp4 [video/mp4]
# Der Datenblock muss VOR dem Spiel-Skript stehen: Das Skript liest ihn beim Laden (introVideo), danach wird er geleert.
import sys, os, re, base64
quelle = sys.argv[1] if len(sys.argv) > 1 else 'tools/intro/intro.mp4'
typ = sys.argv[2] if len(sys.argv) > 2 else ('video/webm' if quelle.endswith('.webm') else 'video/mp4')
html = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'Blechduell.html')
roh = open(quelle, 'rb').read()
if typ == 'video/mp4':
    # Grobe Prüfung: echte MP4-Datei, ohne Ton, 'moov' vor 'mdat' (beginnt schon während des Ladens zu spielen)
    if roh[4:8] != b'ftyp' or b'avc1' not in roh[:4096]: raise SystemExit('Keine H.264-MP4-Datei: ' + quelle)
    if roh.find(b'moov') > roh.find(b'mdat') >= 0: raise SystemExit('moov steht hinter mdat – mit „-movflags +faststart“ neu schreiben')
    if b'mp4a' in roh: raise SystemExit('Das Video enthält Ton – das Intro-Video muss stumm sein (-an)')
b64 = base64.b64encode(roh).decode()
block = '<script type="text/plain" id="introVid" data-type="%s">%s</script>\n' % (typ, b64)
s = open(html, encoding='utf-8').read()
m = re.search(r'<script type="text/plain" id="introVid"[^>]*>[^<]*</script>\n', s)
if m: s = s[:m.start()] + block + s[m.end():]
else:
    i = s.index('<script>/* three.js')
    s = s[:i] + block + s[i:]
open(html, 'w', encoding='utf-8').write(s)
print('Intro-Video eingebettet: %d KB Video, %d KB im Spiel (%s)' % (len(roh) // 1024, len(block) // 1024, typ))
