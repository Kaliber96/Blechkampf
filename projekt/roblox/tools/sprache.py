#!/usr/bin/env python3
"""Baut die Übersetzungen der Roblox-Fassung.

1. Englisch: src/shared/SprachDaten.luau (Deutsch → Englisch, einzelne Wendungen).
Quellen: die Englisch-Tabelle des Browser-Spiels (JSON aus tools/sprache-export.js; nur Einträge, deren deutscher Text
im Roblox-Code vorkommt) und tools/sprache-roblox.json (Texte, die es nur in Roblox gibt; gehen vor).
  cd projekt && node roblox/tools/sprache-export.js <en.json> && python3 roblox/tools/sprache.py <en.json> [--offen]
--offen zeigt Texte aus dem Code, die auf Englisch unverändert blieben (zum Nachtragen).
  python3 tools/sprache.py --eigene       nur tools/sprache-roblox.json neu einarbeiten (ohne das Browser-Spiel)

2. Alle weiteren Sprachen: src/shared/Sprachen/<kürzel>.luau, dazu die Schlüsselliste Schluessel.luau und src/first/Ladetexte.luau.
Quellen: tools/sprachen/schluessel.json und tools/sprachen/<kürzel>.json (beide aus tools/sprachen-einlesen.py) und tools/sprachen/zusatz.json.
Läuft bei jedem Aufruf mit; allein:
  python3 tools/sprache.py --sprachen
Fehlt in einer Sprache ein Text oder passen die Platzhalter nicht, schreibt das Skript nichts und zeigt eine Liste.
  python3 tools/sprache.py --pruefen      schreibt nichts, meldet nur, ob die Luau-Dateien zu den JSON-Dateien passen"""
import json, re, sys, os, glob
sys.stdout.reconfigure(encoding='utf-8')  # Windows schreibt sonst keine Pfeile und Umlaute
HIER = os.path.dirname(os.path.abspath(__file__)); SRC = os.path.join(HIER, '..', 'src')
ZIEL = os.path.join(SRC, 'shared', 'SprachDaten.luau')
SPRACHEN = os.path.join(SRC, 'shared', 'Sprachen'); LADETEXTE = os.path.join(SRC, 'first', 'Ladetexte.luau')
TABELLEN = os.path.join(HIER, 'sprachen')
KOPF = '--!strict\n-- Erzeugt von tools/sprache.py – nicht von Hand ändern\n'

def quelltext():
    # nur, was von Hand geschrieben ist: ohne die erzeugten Tabellen
    t = {}
    for f in sorted(glob.glob(os.path.join(SRC, '**', '*.luau'), recursive=True)):
        if os.path.basename(f) not in ('SprachDaten.luau', 'Ladetexte.luau') and os.path.basename(os.path.dirname(f)) != 'Sprachen':
            t[os.path.relpath(f, SRC)] = open(f, encoding='utf-8').read()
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

# ---------- Weitere Sprachen ----------
# Kürzel der Lückenarten in Schluessel.luau; alles andere (Waffe, Karte, Belohnung …) ist T: Der eingesetzte Text wird selbst übersetzt
ARTEN = {'Zahl': 'Z', '1': 'E', 'Prozentzahl': 'P', 'Uhrzeit': 'U', 'Spielername': 'N', 'Spielername oder Team': 'M'}
VERBOTEN = '▸✕⟳✔✖'  # zeigt Roblox nicht oder nicht lesbar (siehe tests/lauf.sh)

def liste():
    # Kürzel, Namen und Gebiete stehen nur einmal: in Sprache.luau
    t = open(os.path.join(SRC, 'shared', 'Sprache.luau'), encoding='utf-8').read()
    sprachen = re.findall(r'\{ code = "([a-z-]+)", name = "([^"]+)" \}', t)
    gebiet = re.search(r'local GEBIET[^=]*= \{(.*?)\n\}', t, re.S)
    if len(sprachen) < 2 or not gebiet: sys.exit('✗ In src/shared/Sprache.luau fehlen S.LISTE oder GEBIET')
    return sprachen, re.findall(r'\["([a-z-]+)"\] = "([a-z-]+)"', gebiet.group(1))

def luecken(s): return sorted(re.findall(r'\{\d\}', s))

DREI_FORMEN = {'pl', 'ru', 'uk'}  # Einzahl, 2 bis 4, ab 5 (siehe wortZurZahl in Sprache.luau); alle anderen: Einzahl, Mehrzahl
def mehrzahl_fehler(z, code, arten):
    """Prüft „{1:монета|монеты|монет}“ (Wort, das sich nach der Zahl in Lücke 1 richtet). Gibt None zurück oder was falsch ist."""
    for nr, formen in re.findall(r'\{(\d):([^{}]*)\}', z):
        f = formen.split('|'); soll = 3 if code in DREI_FORMEN else 2
        if len(f) != soll or any(not x.strip() or x != x.strip() for x in f): return 'Mehrzahl braucht %d Formen' % soll
        if int(nr) > len(arten) or arten[int(nr) - 1] not in ('Zahl', '1', 'Prozentzahl'): return 'Mehrzahl zu einer Lücke ohne Zahl'
    if re.search(r'[{}]', re.sub(r'\{\d(:[^{}]*)?\}', '', z)): return 'Klammer zu viel'
    return None

def tabelle(name, texte, typ='{ string }'):
    return '%s = {\n%s} :: %s\n' % (name, ''.join('\t%s,\n' % lq(x) for x in texte), typ)

def sprachen(schreiben=True):
    """Erzeugt Schluessel.luau, je Sprache eine Datei und Ladetexte.luau. Gibt zurück, ob alles passt."""
    schluessel = json.load(open(os.path.join(TABELLEN, 'schluessel.json'), encoding='utf-8'))
    zusatz = json.load(open(os.path.join(TABELLEN, 'zusatz.json'), encoding='utf-8'))
    gleich = zusatz['gleich']
    namen, gebiete = liste()
    weitere = [(c, n) for c, n in namen if c not in ('de', 'en')]
    fertig, fehlt, fehler = {}, [], []
    # Nachgetragenes hinten an die Schlüsselliste: {1} im Text = Satzmuster, dann nennt "luecken" die Art jeder Lücke (wie in schluessel.json)
    da = {e['de'] for e in schluessel}
    for de, x in zusatz['texte'].items():
        e = {'art': 'S' if luecken(de) else 'T', 'de': de, 'en': x.get('en', ''), 'luecken': x.get('luecken', [])}
        if de in da: fehler.append('zusatz.json: steht schon in schluessel.json: %r' % de)
        if not e['en'] or len(e['luecken']) != len(set(luecken(de))): fehler.append('zusatz.json: „en“ oder „luecken“ fehlt: %r' % de)
        schluessel.append(e)
    deutsch = [e['de'] for e in schluessel]
    for code, _ in weitere:
        pfad = os.path.join(TABELLEN, code + '.json')
        if not os.path.exists(pfad): fehlt.append(code); continue
        u = json.load(open(pfad, encoding='utf-8')); aus = []
        u.update({de: x[code] for de, x in zusatz['texte'].items() if x.get(code)})
        for e in schluessel:
            z = u.get(e['de'])
            if not isinstance(z, str) or not z.strip(): fehler.append('%s: fehlt: %r' % (code, e['de'])); continue
            z = z.replace('✕', '×')  # dasselbe Zeichen in einer Form, die Roblox zeigen kann
            if any(v in z for v in VERBOTEN): fehler.append('%s: Zeichen, das Roblox nicht zeigen kann: %r' % (code, z))
            if luecken(z) != luecken(e['de']): fehler.append('%s: andere Platzhalter: %r → %r' % (code, e['de'], z))
            m = mehrzahl_fehler(z, code, e.get('luecken', []))
            if m: fehler.append('%s: %s: %r → %r' % (code, m, e['de'], z))
            aus.append(z)
        unbekannt = set(u) - set(deutsch)
        if unbekannt: fehler.append('%s: steht nicht in der Schlüsselliste: %s' % (code, ', '.join(repr(x) for x in sorted(unbekannt)[:5])))
        fertig[code] = aus
    if fehler:
        print('✗ Übersetzungen unvollständig – nichts geschrieben (%d Stellen):' % len(fehler))
        for f in fehler[:200]: print('  ' + f)
        if len(fehler) > 200: print('  … und %d weitere' % (len(fehler) - 200))
        return False
    # Satzmuster: das mit den meisten festen Zeichen zuerst (sonst fängt „{1} Coins“ auch „Noch 5 Coins“)
    muster = sorted((i for i, e in enumerate(schluessel) if e['art'] == 'S'), key=lambda i: (-len(re.sub(r'\{\d\}', '', deutsch[i])), i))
    woerter = sorted((i for i, e in enumerate(schluessel) if e['art'] == 'W'), key=lambda i: (-len(deutsch[i]), i))
    dateien = {}
    dateien[os.path.join(SPRACHEN, 'Schluessel.luau')] = (KOPF +
        '-- Gemeinsame Schlüsselliste aller Sprachen außer Englisch: Die Dateien daneben enthalten die Übersetzungen in derselben Reihenfolge wie TEXTE.\n'
        'local M = {}\n'
        '-- Satzmuster (Stellen in TEXTE) in der Reihenfolge, in der sie probiert werden, und je Muster die Arten seiner Lücken {1}, {2} …\n'
        '-- Z Zahl · E genau 1 · P Prozentzahl · U Uhrzeit · N Spielername · M Spielername oder Team · T anderer Text (wird selbst übersetzt)\n'
        'M.MUSTER = { ' + ', '.join(str(i + 1) for i in muster) + ' } :: { number }\n'
        'M.LUECKEN = { ' + ', '.join('"' + ''.join(ARTEN.get(a, 'T') for a in schluessel[i]['luecken']) + '"' for i in muster) + ' } :: { string }\n'
        '-- Einzelne Wörter, die als letzter Ausweg auch mitten in unbekannten Texten ersetzt werden (Stellen in TEXTE)\n'
        'M.WOERTER = { ' + ', '.join(str(i + 1) for i in woerter) + ' } :: { number }\n'
        '-- in jeder Sprache gleich\n'
        'M.GLEICH = { ' + ', '.join(lq(x) for x in gleich) + ' } :: { string }\n' + tabelle('M.TEXTE', deutsch) + 'return M\n')
    for code, name in weitere:
        if code in fertig: dateien[os.path.join(SPRACHEN, code + '.luau')] = KOPF + '-- %s, Quelle: tools/sprachen/%s.json; Reihenfolge wie in Schluessel.luau\n' % (name, code) + tabelle('local T: { string }', fertig[code]).replace(' :: { string }\n', '\nreturn T\n')
    lade = [i for i, e in enumerate(schluessel) if e.get('ladebild')]
    texte = {'de': [deutsch[i] for i in lade], 'en': [schluessel[i]['en'] for i in lade]}
    for code in fertig: texte[code] = [fertig[code][i] for i in lade]
    dateien[LADETEXTE] = (KOPF +
        '-- Texte des Ladebilds in allen Sprachen. Eigene kleine Datei, weil beim Laden die anderen Module (Sprache.luau) noch nicht da sind.\n'
        '-- Die letzten beiden je Sprache: „Die Welt wird geladen …“ und „Gleich geht es los …“, davor die Tipps.\n'
        'local M = {}\nM.TEXTE = {\n' +
        ''.join('\t["%s"] = {\n%s\t},\n' % (c, ''.join('\t\t%s,\n' % lq(x) for x in texte[c])) for c, _ in namen if c in texte) +
        '} :: { [string]: { string } }\n-- Roblox-Gebiete, die anders heißen als unser Kürzel (aus Sprache.luau)\n'
        'M.GEBIET = { ' + ', '.join('["%s"] = "%s"' % g for g in gebiete) + ' } :: { [string]: string }\nreturn M\n')
    # übrig gebliebene Dateien einer Sprache, die es nicht mehr gibt
    weg = [f for f in glob.glob(os.path.join(SPRACHEN, '*.luau')) if os.path.normpath(f) not in {os.path.normpath(d) for d in dateien}]
    anders = [f for f, inhalt in dateien.items() if not os.path.exists(f) or open(f, encoding='utf-8', newline='').read() != inhalt] + weg
    if not schreiben:
        for f in anders: print('✗ passt nicht zu tools/sprachen (tools/sprache.py --sprachen laufen lassen): ' + os.path.relpath(f, SRC))
        if not anders: print('Sprachen: %d Tabellen mit je %d Texten passen zu tools/sprachen%s' % (len(fertig), len(deutsch), '' if not fehlt else ', es fehlen noch: ' + ', '.join(fehlt)))
        return not anders
    os.makedirs(SPRACHEN, exist_ok=True)
    for f, inhalt in dateien.items():
        with open(f, 'w', encoding='utf-8', newline='\n') as d: d.write(inhalt)
    for f in weg: os.remove(f)
    print('%d Sprachen mit je %d Texten → src/shared/Sprachen, src/first/Ladetexte.luau%s' % (len(fertig), len(deutsch), '' if not fehlt else '\n  noch keine Tabelle: ' + ', '.join(fehlt)))
    return True

def main():
    if '--pruefen' in sys.argv: sys.exit(0 if sprachen(False) else 1)
    if '--sprachen' in sys.argv: sys.exit(0 if sprachen() else 1)
    eigen = json.load(open(os.path.join(HIER, 'sprache-roblox.json'), encoding='utf-8'))
    gleich = set(eigen.pop('__gleich', []))
    qt = quelltext(); alles = '\n'.join(qt.values())
    if '--eigene' in sys.argv:
        # Die Einträge aus dem Browser-Spiel bleiben, wie sie in SprachDaten.luau stehen; nur die eigenen kommen neu dazu
        zurueck = lambda s: re.sub(r'\\(.)', lambda m: {'n': '\n'}.get(m.group(1), m.group(1)), s)
        en = {zurueck(k): zurueck(v) for k, v in re.findall(r'^\t\["((?:[^"\\]|\\.)*)"\] = "((?:[^"\\]|\\.)*)",$', open(ZIEL, encoding='utf-8').read(), re.M)}
        en = {k: v for k, v in en.items() if k not in eigen}
    else:
        spiel = json.load(open(sys.argv[1], encoding='utf-8'))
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
    if os.path.exists(os.path.join(TABELLEN, 'schluessel.json')) and not sprachen(): sys.exit(1)
main()
