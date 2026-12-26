# Stoffe (Oberflächen mit echten Bildern) ins Spiel eintragen: tools/stoffe.json → default.project.json (MaterialService) und src/shared/StoffDaten.luau
#   python3 tools/stoffe.py            nur die Stoffe eintragen, die in src/shared/Bild*.luau vorkommen (Normalfall: Was nicht in der Spieldatei steht, kann auch nicht laden)
#   python3 tools/stoffe.py alle       alle eintragen, zum Ansehen in Studio
#   python3 tools/stoffe.py pruefen    nur nachsehen, ob beide Dateien zum JSON passen (Fehler = Ausgang 1)
# Warum so: Bilder und BaseMaterial einer MaterialVariant darf im laufenden Spiel kein Skript setzen. Sie müssen in der Spieldatei stehen.
import json, os, re, sys
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
def pfad(*t): return os.path.join(O, *t)
def lies(p): return open(p, encoding='utf-8').read()
D = json.loads(lies(pfad('tools', 'stoffe.json')))
V, E = D['varianten'], D['eingebaut']
was = sys.argv[1] if len(sys.argv) > 1 else 'benutzt'
if was not in ('alle', 'benutzt', 'pruefen'): sys.exit('Unbekannt: ' + was)
KARTEN = ('ColorMap', 'NormalMap', 'RoughnessMap')
fehler = []
for n, v in V.items():
    if not re.fullmatch(r'BD_[A-Za-z]+', n): fehler.append(n + ': Name muss mit BD_ anfangen')
    if v['BaseMaterial'] not in E: fehler.append(n + ': für ' + v['BaseMaterial'] + ' fehlt die mittlere Farbe unter „eingebaut“')
    if v['MaterialPattern'] not in ('Regular', 'Organic'): fehler.append(n + ': MaterialPattern')
    if not 1 <= v['StudsPerTile'] <= 64: fehler.append(n + ': StudsPerTile')
    for k in KARTEN:
        if not isinstance(v.get(k), int) or v[k] < 1000000: fehler.append(n + ': Bildnummer ' + k + ' ist falsch')
if fehler: sys.exit('\n'.join(fehler))
dateien = ['Kartenbild.luau'] + sorted(f for f in os.listdir(pfad('src', 'shared')) if re.fullmatch(r'Bild[A-Z][a-z]+\.luau', f)) # je Kartengruppe eine Datei
bild = '\n'.join(re.sub(r'--[^\n]*', '', lies(pfad('src', 'shared', f))) for f in dateien) # Namen in Erklärungen zählen nicht
benutzt = set(re.findall(r'"(BD_[A-Za-z]+)"', bild))
fehlt = sorted(benutzt - set(V))
if fehlt: sys.exit('In ' + ', '.join(dateien) + ' benutzt, aber nicht in tools/stoffe.json: ' + ', '.join(fehlt))
dienst = {'$className': 'MaterialService'}
for n in sorted(V):
    v = V[n]
    eig = {'BaseMaterial': v['BaseMaterial'], 'StudsPerTile': v['StudsPerTile'], 'MaterialPattern': v['MaterialPattern']}
    for k in KARTEN: eig[k] = 'rbxassetid://%d' % v[k]
    dienst[n] = {'$className': 'MaterialVariant', '$properties': eig}
projekt = json.loads(lies(pfad('default.project.json')))
da = projekt['tree'].get('MaterialService', {})
if was != 'alle': dienst = {k: v for k, v in dienst.items() if k in benutzt or k[0] == '$'}
z = ['--!strict', '-- Erzeugt von tools/stoffe.py aus tools/stoffe.json – nicht von Hand ändern.',
     '-- VARIANTEN: Name → Material, zu dem der Stoff gehört, die mittlere Farbe seines Farbbilds, dann die Nummern von Farbbild, Relief und Rauheit. EINGEBAUT: dasselbe für die Materialien von Roblox.',
     '-- Kartenbild.luau rechnet damit die Farbe eines Teils so um, dass es mit Bild ungefähr so hell bleibt wie ohne.', 'local c = Color3.fromRGB', 'local M = Enum.Material', 'return {', '\tVARIANTEN = {']
for n in sorted(dienst):
    if n[0] != '$': z.append('\t\t%s = { M.%s :: Enum.Material, c(%d, %d, %d), %d, %d, %d },' % ((n, V[n]['BaseMaterial']) + tuple(V[n]['mittel']) + tuple(V[n][k] for k in KARTEN)))
z += ['\t} :: { [string]: { any } },', '\tEINGEBAUT = {']
for n in sorted(E): z.append('\t\t[M.%s] = c(%d, %d, %d),' % ((n,) + tuple(E[n])))
z += ['\t} :: { [Enum.Material]: Color3 },', '}', '']
daten = '\n'.join(z)
ziel = pfad('src', 'shared', 'StoffDaten.luau')
if was == 'pruefen':
    schlecht = [n for n in sorted(set(da) | set(dienst)) if da.get(n) != dienst.get(n)]
    if not os.path.exists(ziel) or lies(ziel) != daten: schlecht.append('StoffDaten.luau')
    if schlecht: sys.exit('Passt nicht zu tools/stoffe.json (tools/stoffe.py laufen lassen): ' + ', '.join(schlecht))
    print('Stoffe passen: %d eingetragen, %d benutzt' % (len(da) - 1, len(benutzt)))
    sys.exit(0)
projekt['tree']['MaterialService'] = dienst
open(pfad('default.project.json'), 'w', encoding='utf-8').write(json.dumps(projekt, indent=2, ensure_ascii=False) + '\n')
open(ziel, 'w', encoding='utf-8').write(daten)
print('%d Stoffe eingetragen, davon %d benutzt' % (len(dienst) - 1, len(benutzt)))
