#!/usr/bin/env python3
"""Macht aus den Blender-Modellen des Browser-Spiels Dateien für Roblox Studio.

  cd projekt
  node roblox/tools/modelle-export.js /tmp/huete.json      # holt die fertig zusammengesetzten Hüte aus dem Spiel
  python3 roblox/tools/modelle.py /tmp/huete.json [--vorschau bild.png]

Ergebnis:
  roblox/modelle/Blechduell-Modelle.zip   – 11 Waffen, 27 Hüte, 9 Roboterteile als .obj (mit Farben in .mtl), Maße in Studs
  roblox/src/shared/ModellDaten.luau      – Maße und Farben je Modell (damit der Code jedes eingefügte Modell richtig einpasst)
                                            und Ersatz-Hüte aus Grundformen (solange kein Modell eingefügt ist). Nie von Hand ändern.
Am Browser-Spiel wird nichts geändert: Gelesen werden tools/kisten/waffen.json, tools/kisten/roboter.json und Blechduell.html (Hutnamen)."""
import base64, io, json, math, os, re, struct, sys, zipfile
import numpy as np

HIER = os.path.dirname(os.path.abspath(__file__))
ROB = os.path.dirname(HIER)
PROJ = os.path.dirname(ROB)
K = 5.2  # Studs je Meter: Der Körper des Roboters hat im Spiel 0,25 m Halbmesser, in Roblox 1,3 Studs

def lies(n):
    return json.load(open(os.path.join(PROJ, 'tools', 'kisten', n), encoding='utf-8'))

def teil(x, q):
    b = base64.b64decode(x['p']); p = np.array(struct.unpack('<%dh' % (len(b) // 2), b), dtype=float).reshape(-1, 3) * q
    b = base64.b64decode(x['m']); n = np.array(struct.unpack('<%db' % len(b), b), dtype=float).reshape(-1, 3) / 127
    b = base64.b64decode(x['i']); i = np.array(struct.unpack('<%dH' % (len(b) // 2), b), dtype=int).reshape(-1, 3)
    return p, n, i

# Spiel: vorn +x, rechts +z. Roblox: vorn −z, rechts +x.
DREH = np.array([[0, 0, 1], [0, 1, 0], [-1, 0, 0]], dtype=float)

class Modell:
    def __init__(self, name):
        self.name, self.teile = name, {}  # teile[name] = [pos, nor, idx, farbe, durch]
    def dazu(self, name, p, n, i, farbe, durch=1.0):
        if name in self.teile:
            a = self.teile[name]
            a[2] = np.vstack([a[2], i + len(a[0])]); a[0] = np.vstack([a[0], p]); a[1] = np.vstack([a[1], n])
        else:
            self.teile[name] = [p, n, i, farbe, durch]
    def kasten(self):
        alle = np.vstack([t[0] for t in self.teile.values()])
        return alle.min(0), alle.max(0)
    def dreiecke(self):
        return sum(len(t[2]) for t in self.teile.values())
    def obj(self):
        o, m, basis = ['# Blechduell – ' + self.name, 'mtllib ' + self.name + '.mtl'], [], 1
        for name, (p, n, i, farbe, durch) in self.teile.items():
            o.append('o ' + name); o.append('usemtl ' + name)
            o += ['v %.4f %.4f %.4f' % tuple(v) for v in p]
            o += ['vn %.3f %.3f %.3f' % tuple(v) for v in n]
            o += ['f %d//%d %d//%d %d//%d' % (a, a, b, b, c, c) for a, b, c in (i + basis)]
            basis += len(p)
            r, g, b = [int(farbe[k:k + 2], 16) / 255 for k in (1, 3, 5)]
            m += ['newmtl ' + name, 'Kd %.3f %.3f %.3f' % (r, g, b), 'd %.2f' % durch, '']
        return '\n'.join(o) + '\n', '\n'.join(m) + '\n'

def v3(v):
    return '{%s}' % ','.join(('%.3f' % x).rstrip('0').rstrip('.') if abs(x) > 5e-4 else '0' for x in v)

# ---------- Waffen ----------
ROLLE = {'shell': '#3a4252', 'hand': '#3a4252', 'stock': '#3a4252', 'body': '#262a36', 'grip': '#1f222b', 'mag': '#2b303c', 'metal': '#787f91', 'tip': '#8a91a3', 'dk': '#191b22', 'gl': '#3dfcff'}
def waffen():
    d, aus, daten = lies('waffen.json'), [], []
    for wid, w in d['k'].items():
        m = Modell(wid)
        for x in w['p']:
            p, n, i = teil(x, d['q'])
            m.dazu(x['r'], (p + np.array(x['c'])) * K, n, i, ROLLE.get(x['r'], '#808080'))
        lo, hi = m.kasten()
        griff = m.teile.get('grip')
        gm = (griff[0].min(0) + griff[0].max(0)) / 2 if griff else np.array([0, lo[1] + (hi[1] - lo[1]) * 0.3, hi[2] - (hi[2] - lo[2]) * 0.3])
        muz = np.array([0, w.get('by', 0), w['muz']]) * K
        assert abs(lo[2] - muz[2]) < 0.12 * K, (wid, lo[2], muz[2])  # die Mündung liegt am vorderen Ende
        daten.append('\t%s = { g = %s, m = %s, griff = %s, muz = %s },' % (wid, v3(hi - lo), v3((lo + hi) / 2), v3(gm), v3(muz)))
        aus.append(('Waffen/' + wid, m))
    return aus, daten

# ---------- Roboterteile ----------
RNAME = {'base': 'Sockel', 'hover': 'Schweber', 'armL': 'HandL', 'armR': 'HandR', 'padL': 'SchulterL', 'padR': 'SchulterR', 'belt': 'Guertel', 'ant': 'Antenne', 'ball': 'Antennenkugel'}
RROLLE = {'dk': '#262a36', 'ac': '#3dfcff', 'ar': '#787f91', 'st': '#9aa3b5', 'sk': '#a0aabe'}
def roboter():
    d, aus, daten = lies('roboter.json'), [], []
    for k, name in RNAME.items():
        m = Modell(name)
        for r, x in d['p'][k].items():
            if r == 'tri': continue
            p, n, i = teil(x, d['q'])
            m.dazu(r, (p @ DREH.T) * K, n @ DREH.T, i, RROLLE.get(r, '#808080'))
        lo, hi = m.kasten()
        daten.append('\t%s = { g = %s },' % (name, v3(hi - lo)))
        aus.append(('Roboter/' + name, m))
    return aus, daten

# ---------- Hüte ----------
def hutnamen():
    t = open(os.path.join(PROJ, 'Blechduell.html'), encoding='utf-8').read()
    return re.findall(r"'([^']*)'", re.search(r"const HATS=\[(.*?)\];", t).group(1))

def hutpreise():
    """Preise (Coins) und Seltenheit der Hüte 1–27 aus dem Browser-Spiel (HTP, HTR; Stelle 0 ist „Ohne“)."""
    t = open(os.path.join(PROJ, 'Blechduell.html'), encoding='utf-8').read()
    p = [int(x) for x in re.search(r"[,;]HTP=\[([0-9,\s]*)\]", t).group(1).split(',')]
    r = re.findall(r"'([a-z]?)'", re.search(r"[,;]HTR=\[(.*?)\]", t).group(1))
    n = len(hutnamen())
    assert len(p) == n and len(r) == n and all(x in 'curel' and x for x in r[1:]), (len(p), len(r), n)
    return p[1:], r[1:]

def dateiname(s):
    for a, b in (('ä', 'ae'), ('ö', 'oe'), ('ü', 'ue'), ('ß', 'ss'), ('Ä', 'Ae'), ('Ö', 'Oe'), ('Ü', 'Ue')): s = s.replace(a, b)
    return re.sub(r'[^A-Za-z0-9]', '', s)

AX = [np.eye(3), np.array([[0, -1, 0], [1, 0, 0], [0, 0, 1]], dtype=float), np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], dtype=float)]  # Zylinder-Achse (Teil-X) auf x, y, z
def grundformen(roh):
    """Ein Netz als Grundformen: Kugel, gestapelte Zylinder (alles Runde, auch Kegel), Ring aus Klötzen – oder seine Punkte (art p). Liste aus (art, mitte, drehung, größe) in Metern."""
    M = np.array(roh['m']).reshape(4, 4).T
    A, tr = M[:3, :3].copy(), M[:3, 3]
    P = np.array(roh['p']).reshape(-1, 3)
    S = np.linalg.norm(A, axis=0)
    R = A / S
    if np.linalg.det(R) < 0: R[:, 0] *= -1
    mn, mx = P.min(0), P.max(0)
    cl = (mn + mx) / 2
    h = np.maximum((mx - mn) / 2 * S, 5e-4)
    wc = A @ cl + tr
    if h.max() < 0.006: return []
    Q = (P - cl) * S
    rho = np.sqrt(((Q / h) ** 2).sum(1))
    # Kugel nur, wenn es an allen sechs Polen Punkte gibt (ein Blütenkranz ist keine Kugel)
    pole = all(((np.abs(Q[:, a] / h[a]) > 0.85) & (np.hypot(*[Q[:, x] / h[x] for x in range(3) if x != a]) < 0.55)).any() for a in range(3))
    if pole and abs(rho.mean() - 1) < 0.13 and rho.std() < 0.11:
        return [('k', wc, R, h * 2)]
    best = None
    for a in range(3):
        b, c = [x for x in range(3) if x != a]
        if abs(h[b] - h[c]) / max(h[b], h[c]) > 0.3: continue
        rad = np.hypot(Q[:, b], Q[:, c]); win = np.arctan2(Q[:, c], Q[:, b])
        aussen = rad > 0.55 * rad.max()
        faecher = len(set(((win[aussen] + math.pi + math.pi / 8) / (math.pi / 4)).astype(int) % 8))
        if faecher < 7: continue
        if best is None or h[a] < h[best[0]] * 0.999 or True:
            guete = faecher + (1 if h[a] == h.max() else 0)
            if best is None or guete > best[1]: best = (a, guete, rad)
    if best:
        a, _, rad = best
        r_max = float(np.percentile(rad, 97))
        # Ring (Heiligenschein, Leuchtring): alle Punkte liegen weit außen
        if rad.min() > 0.55 * r_max:
            aus, n, dick = [], 10, r_max - float(rad.min())
            rm = r_max - dick / 2
            for k in range(n):
                w = 2 * math.pi * k / n
                lok = np.zeros(3); b, c = [x for x in range(3) if x != a]
                lok[b], lok[c] = math.cos(w) * rm, math.sin(w) * rm
                # Klotz: lange Seite entlang des Kreises
                e_r = np.zeros(3); e_r[b], e_r[c] = math.cos(w), math.sin(w)
                e_t = np.zeros(3); e_t[b], e_t[c] = -math.sin(w), math.cos(w)
                e_a = np.cross(e_r, e_t)
                Rl = np.stack([e_t, e_a, e_r], axis=1)
                aus.append(('b', wc + R @ lok, R @ Rl, np.array([2 * rm * math.tan(math.pi / n) * 1.08, h[a] * 2, dick])))
            return aus
        t = Q[:, a]
        n = 4 if h[a] * 2 > 0.03 else 1
        kanten = np.linspace(-h[a], h[a], n + 1)
        scheiben = []
        for k in range(n):
            drin = (t >= kanten[k] - 1e-6) & (t <= kanten[k + 1] + 1e-6)
            if drin.sum() >= 3: scheiben.append([kanten[k], kanten[k + 1], float(np.percentile(rad[drin], 95))])
            elif scheiben: scheiben.append([kanten[k], kanten[k + 1], scheiben[-1][2]])
        zus = []
        for s in scheiben:
            if zus and abs(zus[-1][2] - s[2]) / max(zus[-1][2], s[2], 1e-6) < 0.14:
                zus[-1][1] = s[1]; zus[-1][2] = max(zus[-1][2], s[2])
            else: zus.append(s)
        aus = []
        for t0, t1, r in zus:
            if r < 0.003: continue
            lok = np.zeros(3); lok[a] = (t0 + t1) / 2
            aus.append(('z', wc + R @ lok, R @ AX[a], np.array([t1 - t0, 2 * r, 2 * r])))
        if aus: return aus
    # alles andere: Punktwolke, die später in passende Klötze zerlegt wird
    return [('p', (P @ A.T) + tr, None, None)]

def klotz(P):
    """Engster Klotz um eine Punktwolke (Hauptachsen): mitte, drehung, größe."""
    c = P.mean(0)
    _, _, vt = np.linalg.svd(P - c, full_matrices=False)
    R = vt.T
    if R.shape[1] < 3: R = np.eye(3)
    if np.linalg.det(R) < 0: R[:, 2] *= -1
    q = (P - c) @ R
    lo, hi = q.min(0), q.max(0)
    return c + R @ ((lo + hi) / 2), R, hi - lo

def zerlegen(wolken, frei):
    """Punktwolken in Klötze teilen: immer den größten Klotz quer zur längsten Seite halbieren, bis `frei` Klötze verbraucht sind oder alle klein genug."""
    blatt = [(w, klotz(w), info) for w, info in wolken]
    alle = np.vstack([w for w, _ in wolken]) if wolken else np.zeros((1, 3))
    grenze = float(np.prod(np.maximum(alle.max(0) - alle.min(0), 1e-3))) * 0.012
    while len(blatt) < frei:
        blatt.sort(key=lambda b: -float(np.prod(np.maximum(b[1][2], 2e-3))))
        geteilt = False
        for k, (w, (c, R, g), info) in enumerate(blatt):
            if float(np.prod(np.maximum(g, 2e-3))) < grenze or len(w) < 10: break
            a = int(np.argmax(g))
            t = (w - c) @ R[:, a]
            links, rechts = w[t < 0], w[t >= 0]
            if len(links) < 4 or len(rechts) < 4: continue
            blatt[k:k + 1] = [(links, klotz(links), info), (rechts, klotz(rechts), info)]
            geteilt = True
            break
        if not geteilt: break
    return [('b', c, R, g) + info for _, (c, R, g), info in blatt]

def huete(pfad):
    d = json.load(open(pfad, encoding='utf-8'))
    namen, aus, daten, formen, roh_alle = hutnamen(), [], [], [], {}
    for nr in sorted(d['huete'], key=int):
        name = 'Hut%02d_%s' % (int(nr), dateiname(namen[int(nr)]))
        m, info, gf, wolken = Modell(name), [], [], []
        for k, e in enumerate(d['huete'][nr]):
            tn = 't%d' % (k + 1)
            p = np.array(e['pos']).reshape(-1, 3); n = np.array(e['nor']).reshape(-1, 3); i = np.array(e['idx']).reshape(-1, 3)
            rgb = [int(e['farbe'][k:k + 2], 16) for k in (1, 3, 5)]
            ak = rgb[0] > 235 and rgb[1] < 40 and rgb[2] > 235  # Markenfarbe des Exports = Akzentfarbe des Roboters
            if e['leucht'] and sum(int(e['leucht'][k:k + 2], 16) for k in (1, 3, 5)) < 60: e['leucht'] = None
            farbe = '#3dfcff' if ak else e['farbe']
            m.dazu(tn, (p @ DREH.T) * K, n @ DREH.T, i, farbe, e['durch'])
            neon = bool(e['leucht'])
            info.append('%s = { f = "%s"%s%s%s }' % (tn, e['leucht'] if neon and not ak else farbe, ', n = true' if neon else '', ', d = %.2f' % (1 - e['durch']) if e['durch'] < 1 else '', ', ak = true' if ak else ''))
            info4 = (e['leucht'] if neon and not ak else farbe, neon, 1 - e['durch'], ak)
            for r in e['roh']:
                for art, c, R, g in grundformen(r):
                    if art == 'p': wolken.append((c, info4))
                    else: gf.append((art, c, R, g) + info4)
        # höchstens 18 Grundformen je Hut: Feste Formen zuerst (die kleinsten fallen weg), der Rest wird in Klötze zerlegt
        gf.sort(key=lambda x: -float(np.prod(x[3])))
        gf = gf[:max(2, 18 - 2 * len(wolken))] if wolken else gf[:18]
        gf += zerlegen(wolken, max(len(wolken), 18 - len(gf)))
        gf = [(art, DREH @ c * K, DREH @ R, g * K, f, n, du, a2) for art, c, R, g, f, n, du, a2 in gf]
        lo, hi = m.kasten()
        daten.append('\t[%d] = { n = "%s", datei = "%s", g = %s, m = %s, teile = { %s } },' % (int(nr), namen[int(nr)], name, v3(hi - lo), v3((lo + hi) / 2), ', '.join(info)))
        zeilen = []
        for art, c, R, g, farbe, neon, durch, ak in gf:
            cf = list(c) + [R[0, 0], R[0, 1], R[0, 2], R[1, 0], R[1, 1], R[1, 2], R[2, 0], R[2, 1], R[2, 2]]
            zeilen.append('{ a = "%s", c = %s, s = %s, f = "%s"%s%s%s }' % (art, v3(cf), v3(np.maximum(g, 0.05)), farbe, ', n = true' if neon else '', ', d = %.2f' % durch if durch > 0 else '', ', ak = true' if ak else ''))
        formen.append('\t[%d] = { %s },' % (int(nr), ', '.join(zeilen)))
        aus.append(('Huete/' + name, m))
        roh_alle[int(nr)] = gf
    return aus, daten, formen, namen, roh_alle

# ---------- Vorschau: echte Hüte (oben) und Ersatz aus Grundformen (unten), einfach gezeichnet ----------
def netz_von(art, c, R, g):
    if art == 'b':
        e = np.array([[x, y, z] for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)]) * g
        f = [(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)]
    elif art == 'z':
        n = 14; e = []; f = []
        for k in range(n):
            w = 2 * math.pi * k / n
            e += [[-.5 * g[0], math.cos(w) * g[1] / 2, math.sin(w) * g[2] / 2], [.5 * g[0], math.cos(w) * g[1] / 2, math.sin(w) * g[2] / 2]]
        e += [[-.5 * g[0], 0, 0], [.5 * g[0], 0, 0]]; e = np.array(e)
        for k in range(n):
            a, b, c2, d2 = 2 * k, 2 * k + 1, 2 * ((k + 1) % n), 2 * ((k + 1) % n) + 1
            f += [(a, b, d2), (a, d2, c2), (2 * n, a, c2), (2 * n + 1, d2, b)]
    else:
        e = []; f = []; nu, nv = 8, 12
        for u in range(nu + 1):
            for v in range(nv):
                t, w = math.pi * u / nu, 2 * math.pi * v / nv
                e.append([math.sin(t) * math.cos(w) * g[0] / 2, math.cos(t) * g[1] / 2, math.sin(t) * math.sin(w) * g[2] / 2])
        e = np.array(e)
        for u in range(nu):
            for v in range(nv):
                a, b, c2, d2 = u * nv + v, u * nv + (v + 1) % nv, (u + 1) * nv + v, (u + 1) * nv + (v + 1) % nv
                f += [(a, c2, d2), (a, d2, b)]
    return e @ R.T + c, np.array(f)

def vorschau(pfad, modelle, formen, namen):
    from PIL import Image, ImageDraw
    Z, SP = 190, 9
    hut = [m for n, m in modelle if n.startswith('Huete/')]
    bild = Image.new('RGB', (SP * Z, 6 * Z), (24, 28, 38)); zd = ImageDraw.Draw(bild)
    licht = np.array([0.4, 0.8, 0.45]); licht /= np.linalg.norm(licht)
    w = math.radians(-35); ry = np.array([[math.cos(w), 0, math.sin(w)], [0, 1, 0], [-math.sin(w), 0, math.cos(w)]])
    w = math.radians(22); rx = np.array([[1, 0, 0], [0, math.cos(w), -math.sin(w)], [0, math.sin(w), math.cos(w)]])
    V = rx @ ry
    def zeichne(netze, ox, oy, mass):
        tri = []
        for p, f, farbe in netze:
            q = p @ V.T
            for a, b, c in f:
                n = np.cross(q[b] - q[a], q[c] - q[a]); l = np.linalg.norm(n)
                if l < 1e-12: continue
                n /= l
                hell = 0.35 + 0.65 * abs(float(n @ (V @ licht)))
                tri.append((float(q[a][2] + q[b][2] + q[c][2]), [(ox + q[k][0] * mass, oy - q[k][1] * mass) for k in (a, b, c)], tuple(int(int(farbe[i:i + 2], 16) * hell) for i in (1, 3, 5))))
        for _, pts, col in sorted(tri, key=lambda t: t[0]): zd.polygon(pts, fill=col)
    for k, m in enumerate(hut):
        nr = k + 1; sp, ze = k % SP, k // SP
        lo, hi = m.kasten(); mass = Z * 0.62 / max(float((hi - lo).max()), 0.5); mitte = (lo + hi) / 2
        zeichne([(t[0] - mitte, t[2], t[3]) for t in m.teile.values()], sp * Z + Z / 2, ze * 2 * Z + Z / 2 + 8, mass)
        netze = []
        for art, c, R, g, farbe, neon, durch, ak in formen[nr]:
            e, f = netz_von(art, c - mitte, R, np.maximum(g, 0.05)); netze.append((e, f, farbe))
        zeichne(netze, sp * Z + Z / 2, ze * 2 * Z + Z * 1.5 + 8, mass)
        zd.text((sp * Z + 6, ze * 2 * Z + 4), '%d %s' % (nr, namen[nr]), fill=(230, 235, 245))
        zd.text((sp * Z + 6, ze * 2 * Z + Z + 4), 'Ersatz (%d Formen)' % len(formen[nr]), fill=(150, 160, 180))
    bild.save(pfad)

def main():
    if len(sys.argv) < 2:
        print(__doc__); sys.exit(1)
    w, wd = waffen(); r, rd = roboter(); h, hd, hf, namen, roh = huete(sys.argv[1])
    os.makedirs(os.path.join(ROB, 'modelle'), exist_ok=True)
    ziel = os.path.join(ROB, 'modelle', 'Blechduell-Modelle.zip')
    with zipfile.ZipFile(ziel, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for pfad, m in w + r + h:
            o, mt = m.obj()
            for endung, text in (('.obj', o), ('.mtl', mt)):
                zi = zipfile.ZipInfo(pfad + endung, date_time=(2026, 12, 14, 0, 0, 0)); zi.compress_type = zipfile.ZIP_DEFLATED
                z.writestr(zi, text)
    L = ['--!strict', '-- Erzeugt von tools/modelle.py aus den Blender-Modellen des Browser-Spiels – nie von Hand ändern.',
         '-- Maße in Studs (1 m im Spiel = %.1f Studs). g = Größe, m = Mitte des Modells von seinem Ursprung aus.' % K, 'local M = {}', 'M.K = %.1f' % K,
         '-- Waffen: Ursprung wie im Spiel, vorn ist −Z. griff = Mitte des Griffs, muz = Mündung.', 'M.WAFFEN = {'] + wd + ['} :: { [string]: any }',
         '-- Roboterteile: Sie ersetzen den gleichnamigen Klotz des Roboters.', 'M.ROBOTER = {'] + rd + ['} :: { [string]: any }',
         '-- Hüte: Ursprung = Scheitel des Kopfes. teile = Farbe je Teil (n leuchtet, d durchsichtig, ak = Akzentfarbe des Roboters).', 'M.HUETE = {'] + hd + ['} :: { [number]: any }',
         '-- Ersatz-Hüte aus Grundformen (a: b Klotz, z Zylinder entlang X, k Kugel; c = Lage als 12 Zahlen für CFrame.new, s = Größe).', 'M.HUT_FORMEN = {'] + hf + ['} :: { [number]: any }',
         '-- Preise in Coins und Seltenheit (c gewöhnlich, u ungewöhnlich, r selten, e episch, l legendär) wie im Browser-Spiel.',
         'M.HUT_PREIS = { %s }' % ', '.join(str(x) for x in hutpreise()[0]), 'M.HUT_SELTEN = { %s }' % ', '.join('"%s"' % x for x in hutpreise()[1]),
         'return M', '']
    open(os.path.join(ROB, 'src', 'shared', 'ModellDaten.luau'), 'w', encoding='utf-8').write('\n'.join(L))
    print('%d Waffen (%d Dreiecke), %d Roboterteile (%d), %d Hüte (%d) → %s (%.2f MB)' % (len(w), sum(m.dreiecke() for _, m in w), len(r), sum(m.dreiecke() for _, m in r), len(h), sum(m.dreiecke() for _, m in h), os.path.relpath(ziel, PROJ), os.path.getsize(ziel) / 1e6))
    print('Größte Einzelform: %d Dreiecke' % max(len(t[2]) for _, m in w + r + h for t in m.teile.values()))
    print('Ersatz-Hüte: %d Grundformen zusammen, höchstens %d je Hut' % (sum(len(v) for v in roh.values()), max(len(v) for v in roh.values())))
    if '--vorschau' in sys.argv:
        vorschau(sys.argv[sys.argv.index('--vorschau') + 1], w + r + h, roh, namen)

if __name__ == '__main__':
    main()
