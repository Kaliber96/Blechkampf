# Bettet tools/kisten/kisten.json (Kisten), waffen.json (Waffen, Schlüssel „w“), raketen.json (Raketen, Schlüssel „r“), roboter.json (Roboterteile, Schlüssel „b“) huete.json (Hüte, Schlüssel „h“) und karten.json (Wandteile der Werkhalle, Schlüssel „m“) als Datenblock #mdl3d in Blechduell.html ein
# (oder ersetzt den vorhandenen). Bildpunkte (u), die überall null sind, werden weggelassen – das Spiel füllt sie selbst mit null (spart rund 280 KB).
#   python3 tools/kisten/einbetten.py [Spieldatei]            (aus dem Ordner projekt/; ohne Angabe Blechduell.html)
import json, os, re, sys, base64
HERE = os.path.dirname(os.path.abspath(__file__))
P = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, '..', '..', 'Blechduell.html')
k = json.load(open(os.path.join(HERE, 'kisten.json'), encoding='utf-8'))
wf = os.path.join(HERE, 'waffen.json')
if os.path.exists(wf): k['w'] = json.load(open(wf, encoding='utf-8'))
rf = os.path.join(HERE, 'raketen.json')
if os.path.exists(rf): k['r'] = json.load(open(rf, encoding='utf-8'))
bf = os.path.join(HERE, 'roboter.json')
if os.path.exists(bf): k['b'] = json.load(open(bf, encoding='utf-8'))
hf = os.path.join(HERE, 'huete.json')
if os.path.exists(hf): k['h'] = json.load(open(hf, encoding='utf-8'))
mf = os.path.join(HERE, 'karten.json')
if os.path.exists(mf): k['m'] = json.load(open(mf, encoding='utf-8'))
def ohne_u(o):
    n = 0
    if isinstance(o, dict):
        if 'u' in o and 'p' in o and 'i' in o and not any(base64.b64decode(o['u'])): del o['u']; n += 1
        for v in o.values(): n += ohne_u(v)
    elif isinstance(o, list):
        for v in o: n += ohne_u(v)
    return n
print('Bildpunkte weggelassen (alles null):', ohne_u(k), 'Teile')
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
