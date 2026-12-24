#!/usr/bin/env python3
"""Schreibt die Liste der Roblox-Klassen in die Nachbildung (tests/mock.luau, zwischen „-- <KLASSEN>“ und „-- </KLASSEN>“).

Aufruf:  python3 tools/roblox-klassen.py <Datei.rbxlx>      Die Datei entsteht mit tools/roblox-klassen.luau (Anleitung steht dort).
         python3 tools/roblox-klassen.py --pruefen          Meldet Klassen und Enum-Einträge im Code, die in der Liste fehlen.

Übernommen wird nur, was der Code (src/, tests/) mit Namen nennt, und alles, wovon es erbt.
"""
import glob, html, io, os, re, sys

HIER = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MOCK = os.path.join(HIER, 'tests', 'mock.luau')
AN, AUS = '-- <KLASSEN>', '-- </KLASSEN>'


def lesen(p):
    return io.open(p, encoding='utf-8').read()


def quelltext():
    t = []
    for f in glob.glob(HIER + '/src/**/*.luau', recursive=True) + glob.glob(HIER + '/tests/*.luau'):
        if '/Sprachen/' in f or f.endswith('SprachDaten.luau') or f == MOCK:
            continue
        t.append(lesen(f))
    m = lesen(MOCK)
    if AN in m:
        m = m[:m.index(AN)] + m[m.index(AUS):]
    return '\n'.join(t) + m


def genannt(q):
    klassen = set(re.findall(r'"([A-Z][A-Za-z0-9]+)"', q))
    enums = set(re.findall(r'\bEnum\.([A-Za-z0-9]+)', q)) | set(re.findall(r'\(Enum\.([A-Za-z0-9]+) :: any\)', q))
    return klassen, enums


def aus_datei(datei):
    t = lesen(datei)
    i = t.index('<string name="Name">Klassenliste</string>')
    st = {}
    for m in re.finditer(r'<Item class="StringValue"[^>]*>\s*<Properties>(.*?)</Properties>', t[i:], re.S):
        p = m.group(1)
        n = re.search(r'<string name="Name">([KED]\d+)</string>', p)
        v = re.search(r'<string name="Value">(.*?)</string>', p, re.S)
        if n and v:
            v = v.group(1)
            st[n.group(1)] = html.unescape(v[9:-3] if v.startswith('<![CDATA[') else v)
    k, e, d = {}, {}, {}
    for n in sorted(st):
        for z in st[n].split('\n'):
            if n[0] == 'D':
                a, b = z.split('|', 1)
                d[a] = b.split(';')
            elif n[0] == 'K':
                f = z.split('|')
                assert len(f) == 7, z[:80]
                k[f[0]] = f
            else:
                a, b = z.split('=', 1)
                e[a] = b.split(',')
    return k, e, d


def schreiben(datei):
    k, e, d = aus_datei(datei)
    q = quelltext()
    klassen, enums = genannt(q)
    worte = set(re.findall(r'[A-Za-z]+', q)) - {'Name', 'Parent', 'ClassName', 'Archivable', 'className', 'archivable', 'Position', 'CFrame', 'AbsoluteSize', 'AbsolutePosition'}
    nimm = {n for n in klassen if n in k}
    offen = list(nimm)
    while offen:
        o = k[offen.pop()][1]
        if o and o not in nimm:
            nimm.add(o)
            offen.append(o)
    zeilen = []
    for n in sorted(nimm):
        _, ober, neu, dienst, ei, me, er = k[n]
        eig = []
        for x in filter(None, ei.split(',')):
            teile = x.split(':')
            name, rw, typ = teile[0], teile[-1], ':'.join(teile[1:-1])
            if rw[0] != '+':
                continue  # gesperrt oder unsichtbar: für ein Spiel-Skript gibt es das nicht
            if typ.startswith('E:'):
                enums.add(typ[2:])
            eig.append(name + ('=' if rw[1] == '+' else '<') + typ)
        zeilen.append('|'.join([n, ober, ('n' if neu == '+' else '') + ('d' if dienst == '+' else ''), ' '.join(eig),
                                ' '.join(x[:-2] for x in me.split(',') if x.endswith(':+')), ' '.join(x[:-2] for x in er.split(',') if x.endswith(':+'))]))
    ez = [n + '=' + ' '.join(e[n]) for n in sorted(enums) if n in e]
    # Grundwerte nur für Eigenschaften, die der Code beim Namen nennt
    gz = [n + '|' + ';'.join(x for x in d[n] if x.split('=')[0] in worte) for n in sorted(nimm) if n in d]
    m = lesen(MOCK)
    block = (AN + ' erzeugt mit tools/roblox-klassen.py aus echtem Roblox Studio – nicht von Hand ändern\n'
             '-- Klasse|erbt von|n = Instance.new, d = Dienst|Eigenschaften (= beschreibbar, < nur lesbar)|Methoden|Ereignisse\n'
             'local KLASSEN = [[\n' + '\n'.join(zeilen) + '\n]]\nlocal ENUMS = [[\n' + '\n'.join(ez) + '\n]]\n'
             '-- Klasse|Eigenschaft=Grundwert (Zahl #, Schalter ?, Text ", Enum E, Farbe C, Vektoren V und v, UDim2 U, UDim u, Bereich R, Verläufe N und S)\n'
             'local GRUND = [[\n' + '\n'.join(gz) + '\n]]\n')
    m = m[:m.index(AN)] + block + m[m.index(AUS):]
    io.open(MOCK, 'w', encoding='utf-8', newline='\n').write(m)
    print('%d Klassen, %d Enums, %d Zeichen' % (len(zeilen), len(ez), len(block)))


def pruefen():
    m = lesen(MOCK)
    b = m[m.index(AN):m.index(AUS)]
    kt, et, _ = re.findall(r'\[\[\n(.*?)\n\]\]', b, re.S)
    da = {z.split('|')[0] for z in kt.split('\n')}
    ed = {z.split('=')[0]: set(z.split('=')[1].split(' ')) for z in et.split('\n')}
    q = quelltext()
    fehlt = sorted({n for n in re.findall(r'Instance\.new\(\s*"([A-Za-z0-9]+)"', q) if n not in da})
    ef = sorted({a + '.' + b for a, b in re.findall(r'\bEnum\.([A-Za-z0-9]+)\.([A-Za-z0-9]+)', q)
                 if a not in ed or (b not in ed[a] and b not in ('GetEnumItems', 'FromName', 'FromValue', 'Name', 'Value') and (a, b) != ('KeyCode', 'Unknown'))})
    for x in fehlt:
        print('Klasse fehlt in der Liste (oder gibt es nicht):', x)
    for x in ef:
        print('Enum fehlt in der Liste (oder gibt es nicht):', x)
    if not fehlt and not ef:
        print('Klassenliste vollständig: %d Klassen, %d Enums' % (len(da), len(ed)))
    return 1 if fehlt or ef else 0


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    sys.exit(pruefen() if sys.argv[1] == '--pruefen' else schreiben(sys.argv[1]))
