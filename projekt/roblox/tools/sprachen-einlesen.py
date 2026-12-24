#!/usr/bin/env python3
"""Liest die Tabellen der Übersetzer ein und schreibt sie als JSON ins Projekt (Eingabe für tools/sprache.py).
  python3 tools/sprachen-einlesen.py <ordner> [--fertige]
--fertige lässt Sprachen aus, in denen noch Texte fehlen (sonst bricht danach tools/sprache.py mit einer Liste ab).
<ordner>/quelle.tsv                  Nr, Art (T ganzer Text, S Satzmuster, W Wortteil), Deutsch, Englisch, Hinweis
<ordner>/uebersetzt/<kürzel>.tsv     Nr, Übersetzung  (Zeilenumbrüche in beiden als \\n)
Ergebnis: tools/sprachen/schluessel.json (gemeinsame Schlüsselliste) und je Sprache tools/sprachen/<kürzel>.json (Deutsch → Übersetzung).
Ob etwas fehlt, prüft danach tools/sprache.py; dort kommen auch die Texte aus tools/sprachen/zusatz.json dazu."""
import io, json, os, re, sys
sys.stdout.reconfigure(encoding='utf-8')
HIER = os.path.dirname(os.path.abspath(__file__)); ZIEL = os.path.join(HIER, 'sprachen')

def auspacken(s):
    return s.replace('\\n', '\n')

def zeilen(pfad):
    for nr, z in enumerate(io.open(pfad, encoding='utf-8-sig'), 1):
        z = z.rstrip('\r\n')
        if z: yield nr, z.split('\t')

def luecken(deutsch, hinweis):
    # „{1} = Zahl; {2} = Waffe. …“ → Art jeder Lücke; nur die erste Angabe zählt, was später kommt, erklärt etwas
    art = {}
    for n, a in re.findall(r'\{(\d)\} = ([^;.]+)', hinweis): art.setdefault(int(n), a.strip())
    return [art.get(int(n), 'Text') for n in sorted(set(re.findall(r'\{(\d)\}', deutsch)))]

def schreiben(name, daten):
    # eine Zeile je Text: So zeigt ein Vergleich genau, was sich geändert hat
    if isinstance(daten, dict): t = '{\n' + ',\n'.join(' %s: %s' % (json.dumps(k, ensure_ascii=False), json.dumps(v, ensure_ascii=False)) for k, v in daten.items()) + '\n}\n'
    else: t = '[\n' + ',\n'.join(' ' + json.dumps(x, ensure_ascii=False) for x in daten) + '\n]\n'
    with io.open(os.path.join(ZIEL, name), 'w', encoding='utf-8', newline='\n') as f: f.write(t)

def main():
    ordner = sys.argv[1]
    liste, nach_nr = [], {}
    for z, f in zeilen(os.path.join(ordner, 'quelle.tsv')):
        nr, art, de, en, hinweis = int(f[0]), f[1], auspacken(f[2]), auspacken(f[3]), f[4]
        e = {'art': art, 'de': de, 'en': en}
        if art == 'S': e['luecken'] = luecken(de, hinweis)
        if hinweis.startswith('Ladebild'): e['ladebild'] = True
        if nr in nach_nr: sys.exit('✗ quelle.tsv Zeile %d: Nummer %d kommt zweimal vor' % (z, nr))
        nach_nr[nr] = e; liste.append(e)
    da = {}
    for e in liste:
        if e['de'] in da: sys.exit('✗ quelle.tsv: der Text %r steht zweimal in der Liste' % e['de'])
        da[e['de']] = e
    schreiben('schluessel.json', liste)
    print('%d Texte in der Schlüsselliste' % len(liste))
    quelle = os.path.join(ordner, 'uebersetzt')
    fehler = 0
    for datei in sorted(os.listdir(quelle)) if os.path.isdir(quelle) else []:
        if not datei.endswith('.tsv'): continue
        code, u = datei[:-4], {}
        for z, f in zeilen(os.path.join(quelle, datei)):
            if len(f) != 2 or not f[0].isdigit() or int(f[0]) not in nach_nr or int(f[0]) in u:
                fehler += 1; print('✗ %s Zeile %d: %s' % (datei, z, 'Nummer kommt zweimal vor' if len(f) == 2 and f[0].isdigit() and int(f[0]) in u else 'nicht „Nr<Tab>Übersetzung“ oder unbekannte Nummer')); continue
            u[int(f[0])] = auspacken(f[1].strip(' '))
        d = {e['de']: u[nr] for nr, e in nach_nr.items() if u.get(nr)}
        fehlt = [str(nr) for nr in sorted(nach_nr) if not u.get(nr)]
        aus = bool(fehlt) and '--fertige' in sys.argv
        if not aus: schreiben(code + '.json', d)
        else: fehler += 1
        print('%-8s %d von %d Texten%s' % (code, len(d), len(liste), '' if not fehlt else '  ✗ es fehlen Nr. %s%s%s' % (', '.join(fehlt[:12]), ' …' if len(fehlt) > 12 else '', ' – ausgelassen' if aus else '')))
    sys.exit(1 if fehler else 0)
main()
