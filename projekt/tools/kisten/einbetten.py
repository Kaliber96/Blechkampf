# Bettet tools/kisten/kisten.json (Kisten) und waffen.json (Sturmgewehr, unter dem Schlüssel „w“) als Datenblock #mdl3d in Blechduell.html ein
# (oder ersetzt den vorhandenen).
#   python3 tools/kisten/einbetten.py            (aus dem Ordner projekt/)
import json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
P = os.path.join(HERE, '..', '..', 'Blechduell.html')
k = json.load(open(os.path.join(HERE, 'kisten.json'), encoding='utf-8'))
wf = os.path.join(HERE, 'waffen.json')
if os.path.exists(wf): k['w'] = json.load(open(wf, encoding='utf-8'))
j = json.dumps(k, separators=(',', ':'))
assert '<' not in j and '</script' not in j
s = open(P, encoding='utf-8').read()
blk = '<script type="text/plain" id="mdl3d">' + j + '</script>\n'
alt = re.search(r'<script type="text/plain" id="mdl3d">[^<]*</script>\n', s)
if alt: s = s[:alt.start()] + blk + s[alt.end():]
else:
    # direkt hinter den Film-Block (vor dem ersten Skript mit Spielcode), sonst vor das erste Skript
    m = re.search(r'<script type="text/plain" id="introVid"[^>]*>[^<]*</script>\n', s)
    if not m: raise SystemExit('Kein #introVid-Block gefunden')
    s = s[:m.end()] + blk + s[m.end():]
open(P, 'w', encoding='utf-8').write(s)
print('Datenblock #mdl3d eingebettet: %.0f KB' % (len(blk) / 1024))
