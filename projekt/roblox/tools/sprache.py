#!/usr/bin/env python3
"""Baut src/shared/SprachDaten.luau (Deutsch → Englisch) für die Roblox-Fassung.
Quellen: die Englisch-Tabelle des Browser-Spiels (JSON aus tools/sprache-export.js; nur Einträge, deren deutscher Text
im Roblox-Code vorkommt) und tools/sprache-roblox.json (Texte, die es nur in Roblox gibt; gehen vor).
  cd projekt && node roblox/tools/sprache-export.js <en.json> && python3 roblox/tools/sprache.py <en.json> [--offen]
--offen zeigt Texte aus dem Code, die auf Englisch unverändert blieben (zum Nachtragen)."""
import json, re, sys, os, glob
sys.stdout.reconfigure(encoding='utf-8')  # Windows schreibt sonst keine Pfeile und Umlaute
HIER = os.path.dirname(os.path.abspath(__file__)); SRC = os.path.join(HIER, '..', 'src')
ZIEL = os.path.join(SRC, 'shared', 'SprachDaten.luau')

def quelltext():
    t = {}
    for f in sorted(glob.glob(os.path.join(SRC, '**', '*.luau'), recursive=True)):
        if os.path.basename(f) != 'SprachDaten.luau': t[os.path.relpath(f, SRC)] = open(f, encoding='utf-8').read()
    return t

def lq(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'

BUCH = re.compile(r'[A-Za-z\u00c0-\u024f]')
def uebersetzen(s, en, keys):
    aus, i = [], 0
    while i < len(s):
        ok = None
        if i == 0 or not (BUCH.match(s[i-1]) or s[i-1].isdigit()) or not (BUCH.match(s[i]) or s[i].isdigit()):
            for k in keys.get(s[i], ()):
                if s.startswith(k, i) and not (i + len(k) < len(s) and BUCH.match(s[i+len(k)]) and BUCH.match(k[-1])): ok = k; break
        if ok: aus.append(en[ok]); i += len(ok)
        else: aus.append(s[i]); i += 1
    return re.sub(r'(\d)\.(\d{3})(?!\d)', r'\1,\2', ''.join(aus))

# Wörter, die in einem englischen Text nichts zu suchen haben
DEUTSCH = re.compile(r'(?<![A-Za-z])(der|die|das|und|oder|mit|ohne|ist|sind|nicht|ein|eine|einen|einem|du|dein|deine|dir|auf|aus|noch|nur|wird|gibt|bei|beim|zum|zur|von|vom|im|als|wer|jeder|jedes|alle|hat|hast|kein|keine|schon|nach|jetzt|dann|pro|je|bis|ab|mehr|gegen|wieder|statt|dem|den|des|es|sie|wie|zu|vor|heute|gilt|geht)(?![A-Za-z])', re.I)

def main():
    spiel = json.load(open(sys.argv[1], encoding='utf-8'))
    eigen = json.load(open(os.path.join(HIER, 'sprache-roblox.json'), encoding='utf-8'))
    gleich = set(eigen.pop('__gleich', []))
    qt = quelltext(); alles = '\n'.join(qt.values())
    # Luau-Schreibweise der Zeilenumbrüche mit vergleichen
    en = {k: v for k, v in spiel.items() if k and isinstance(v, str) and (k in alles or k.replace('\n', '\\n') in alles)}
    aus_spiel = len(en)
    en.update(eigen)
    with open(ZIEL, 'w', encoding='utf-8', newline='\n') as f:
        f.write('--!strict\n-- ERZEUGT von tools/sprache-export.js + tools/sprache.py – nicht von Hand ändern.\n'
                '-- Deutsch → Englisch: %d Einträge aus Blechduell.html (I18N_EN), %d nur für Roblox (tools/sprache-roblox.json).\n'
                'local M = {}\nM.EN = {\n' % (aus_spiel, len(eigen)))
        for k in sorted(en): f.write('\t[%s] = %s,\n' % (lq(k), lq(en[k])))
        f.write('} :: { [string]: string }\nreturn M\n')
    print('%d Einträge (%d aus dem Spiel, %d eigene) → src/shared/SprachDaten.luau' % (len(en), aus_spiel, len(eigen)))
    if '--offen' in sys.argv:
        keys = {}
        for k in sorted(en, key=lambda k: (-len(k), k)): keys.setdefault(k[0], []).append(k)
        offen = set()
        for name, t in qt.items():
            for m in re.finditer(r'"((?:[^"\\\n]|\\.)*)"', t):
                s = m.group(1).replace('\\n', '\n').replace('\\"', '"')
                if not re.search(r'[A-Za-zÄÖÜäöüß]{3}', s): continue
                if re.fullmatch(r'[A-Za-z0-9_./:%# -]*', s) and not re.search(r'[A-ZÄÖÜ][a-zäöüß]+', s): continue  # Schlüssel, Pfade
                if s in gleich: continue
                r = uebersetzen(s, en, keys)
                rest = re.sub(r'<[^>]*>', '', r)
                if r == s or re.search(r'[äöüßÄÖÜ]', rest) or DEUTSCH.search(rest): offen.add((name, s, r))
        for name, s, r in sorted(offen): print('%-28s %r%s' % (name, s, '' if r == s else '  →  %r' % r))
        print(len(offen), 'offen')
main()
