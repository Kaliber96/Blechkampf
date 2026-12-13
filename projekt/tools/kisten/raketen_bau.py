# Baut die neun Raketen des Raketenkriegs in Blender und schreibt sie als kleine Datei fürs Spiel (raketen.json).
#   blender -b -P raketen_bau.py -- <ausgabe.json> [id ...] [--vorschau ordner]
#   ohne id: alle neun; mit --vorschau: je Rakete drei Bilder (Seite, schräg, von hinten) in den Ordner
# Koordinaten wie im Spiel: Längsachse z, Spitze bei +z, Mitte der Rakete im Ursprung, Maße in Metern. Die Maße (Länge, Radius, Lage der Flossen und Lackierungs-
# bänder) sind die von RKRD im Spiel – so passen Flamme, Leuchtpunkte (ex) und Rauchspur weiter an die gleiche Stelle.
# Farben: Jeder Eckpunkt trägt einen Farbnamen aus RKPAINT (Feld k, Verweis in „pal“), mal Schattierung (Umgebungsverdeckung, in Blender vorgerechnet).
# Drei Gruppen je Rakete: m = bemalt (Eckenfarbe), s = Teamfarbe (Material des Spiels, je Team eine Farbe), g = Leuchtteile (Material mit Eigenlicht).
import bpy, bmesh, math, json, sys, os, base64, struct
from mathutils import Vector, Matrix
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import kisten_bau as K
from kisten_bau import bvh_of, ao_at, refine, move
import w_teile as T
Q = 2.0 / 32767            # Wertebereich der Ecken ±2 m (die Titan ist 3,2 m lang)

ARGV = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
OUT = ARGV[0] if ARGV else os.path.join(HERE, 'raketen.json')
PREV = None
ids = []
i = 1
while i < len(ARGV):
    if ARGV[i] == '--vorschau': PREV = ARGV[i + 1]; i += 2
    else: ids.append(ARGV[i]); i += 1

PAINT = {'noz': '#3a3631', 'dark': '#30343b', 'white': '#e9e6de', 'black': '#1c1e22', 'olive': '#5a6340', 'olivedk': '#3d4430', 'lgrey': '#b9bdc3',
         'yellow': '#e0b020', 'red': '#b3271e', 'dblue': '#21406f', 'glow': '#4cc9ee', 'side': '#3ab0ff'}
PAL = ['noz', 'dark', 'white', 'black', 'olive', 'olivedk', 'lgrey', 'yellow', 'red', 'dblue']      # Farbnamen im Feld k (side und glow sind eigene Gruppen)

# ---------- Maße aus dem Spiel (RKRD): Profil [Radius, Höhe, Lackierung des Abschnitts darunter], Flossen, Flossenfarbe ----------
PI4 = math.pi / 4
RK = {
 'spatz': dict(L=1.45, rb=.1, nose=1.45, fc='side', seg=10,
   p=[[0, .06, 'noz'], [.052, .06, 'noz'], [.074, 0, 'noz'], [.064, .07, 'noz'], [.07, .11, 'dark'], [.1, .18, 'side'], [.1, .32, 'white'], [.1, .92, 'black'], [.1, .97, 'white'], [.1, 1.03, 'side']],
   fins=[[4, .17, .47, .13, .11, .012, 0], [4, .86, .95, .045, .03, .008, PI4]]),
 'hammer': dict(L=2, rb=.15, nose=2, fc='olivedk', seg=14,
   p=[[0, .08, 'noz'], [.08, .08, 'noz'], [.11, 0, 'noz'], [.095, .09, 'noz'], [.1, .14, 'dark'], [.15, .24, 'olive'], [.15, 1, 'side'], [.15, 1.1, 'olive'], [.15, 1.24, 'black'], [.15, 1.3, 'olive'],
      [.2, 1.4, 'olive'], [.2, 1.46, 'haz'], [.2, 1.58, 'olive']],
   fins=[[4, .24, .74, .22, .2, .02, 0]]),
 'schwarm': dict(L=.9, rb=.055, nose=.9, fc='side', seg=8,
   p=[[0, .03, 'noz'], [.03, .03, 'noz'], [.042, 0, 'noz'], [.036, .04, 'noz'], [.038, .06, 'dark'], [.055, .09, 'lgrey'], [.055, .62, 'side']],
   fins=[[4, .09, .27, .07, .06, .008, 0]]),
 'emp': dict(L=1.7, rb=.13, nose=1.7, fc='white', seg=14,
   p=[[0, .07, 'noz'], [.065, .07, 'noz'], [.09, 0, 'noz'], [.08, .08, 'noz'], [.085, .12, 'dark'], [.13, .2, 'white'], [.13, .86, 'dblue'], [.13, .94, 'dark'], [.136, .98, 'glow'], [.136, 1.02, 'dark'],
      [.136, 1.08, 'glow'], [.136, 1.12, 'dark'], [.136, 1.18, 'glow'], [.136, 1.22, 'dark'], [.13, 1.27, 'white']],
   fins=[[3, .2, .56, .16, .13, .016, 0]]),
 'titan': dict(L=3.2, rb=.28, nose=3.2, fc='dark', seg=14,
   p=[[0, .14, 'noz'], [.15, .14, 'noz'], [.21, 0, 'noz'], [.18, .16, 'noz'], [.19, .24, 'dark'], [.28, .38, 'chkA'], [.28, .95, 'chkB'], [.28, 1.5, 'dark'], [.22, 1.62, 'white'], [.22, 2.18, 'side'],
      [.22, 2.32, 'white'], [.22, 2.42, 'red']],
   fins=[[4, .38, 1.18, .42, .34, .035, 0]]),
 'tarn': dict(L=1.6, rb=.1, nose=1.6, fc='black', seg=8, crease=30,
   p=[[0, .05, 'noz'], [.05, .05, 'noz'], [.07, 0, 'noz'], [.06, .06, 'noz'], [.065, .1, 'dark'], [.1, .16, 'black'], [.1, .7, 'dark'], [.1, .74, 'side'], [.1, .78, 'dark'], [.1, 1.02, 'black'], [.085, 1.12, 'black']],
   fins=[[4, .14, .56, .12, .2, .01, PI4]]),
 'robo': dict(L=1.5, rb=.2, nose=1.5, fc='dark', seg=14,
   p=[[0, .08, 'noz'], [.1, .08, 'noz'], [.14, 0, 'noz'], [.12, .1, 'noz'], [.13, .14, 'dark'], [.2, .24, 'haz'], [.2, .36, 'dark'], [.2, .4, 'side'], [.2, .9, 'side'], [.2, .96, 'white'], [.2, 1.02, 'dark'],
      [.18, 1.08, 'white']],
   fins=[[4, .12, .5, .16, .1, .02, 0]]),
 'inferno': dict(L=1.9, rb=.16, nose=1.9, fc='black', seg=12,
   p=[[0, .08, 'noz'], [.08, .08, 'noz'], [.11, 0, 'noz'], [.1, .09, 'noz'], [.105, .14, 'dark'], [.16, .24, 'red'], [.16, .5, 'red'], [.165, .54, 'glow'], [.165, .6, 'dark'], [.165, .66, 'glow'], [.165, .7, 'dark'],
      [.16, .74, 'red'], [.16, 1.12, 'red'], [.16, 1.18, 'black'], [.16, 1.26, 'haz'], [.16, 1.36, 'black'], [.13, 1.44, 'red']],
   fins=[[4, .24, .7, .2, .18, .02, 0]]),
 'magnet': dict(L=1.7, rb=.14, nose=1.7, fc='dark', seg=12, cap=1,
   p=[[0, .07, 'noz'], [.07, .07, 'noz'], [.1, 0, 'noz'], [.085, .08, 'noz'], [.09, .12, 'dark'], [.14, .2, 'dark'], [.14, .86, 'side'], [.14, .94, 'dark'], [.146, .98, 'glow'], [.146, 1.02, 'dark'],
      [.146, 1.08, 'glow'], [.146, 1.12, 'dark'], [.146, 1.18, 'glow'], [.146, 1.22, 'dark'], [.14, 1.3, 'red'], [.14, 1.38, 'lgrey'], [.14, 1.44, 'red']],
   fins=[[3, .2, .56, .16, .13, .016, 0]]),
}
ORDER = ['spatz', 'hammer', 'schwarm', 'emp', 'titan', 'tarn', 'robo', 'inferno', 'magnet']

# ---------- Bausteine ----------
def rev(pts, seg=14, a0=0.0, a1=2 * math.pi):
    """Drehkörper um die z-Achse aus Punkten (r, z). Reihenfolge so, dass außen rechts liegt (z steigt = Fläche zeigt nach außen). Sektor a0..a1 möglich."""
    bm = bmesh.new()
    full = abs(a1 - a0 - 2 * math.pi) < 1e-6
    n = seg if full else max(1, round(seg * (a1 - a0) / (2 * math.pi)))
    cnt = n if full else n + 1
    rings = []
    for r, z in pts:
        if r < 1e-6: rings.append([bm.verts.new((0, 0, z))] * cnt)
        else: rings.append([bm.verts.new((r * math.cos(a0 + (a1 - a0) * k / n), r * math.sin(a0 + (a1 - a0) * k / n), z)) for k in range(cnt)])
    for i in range(len(pts) - 1):
        for k in range(n):
            k2 = (k + 1) % cnt if full else k + 1
            vs = []
            for v in (rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]):
                if not vs or vs[-1] is not v: vs.append(v)
            if len(vs) > 1 and vs[0] is vs[-1]: vs.pop()
            if len(vs) >= 3:
                try: bm.faces.new(vs)
                except ValueError: pass
    return bm

def zrot(bm, ang):
    return T.rot(bm, 'Z', ang)

def copy(bm):
    b = bm.copy(); return b

def lathe_pts(D):
    """Profil des Rumpfs ab dem Ende der Düse, danach die runde Spitze (wie rk3Prof im Spiel)"""
    P = [tuple(q) for q in D['p']]
    r0, y0, pn = P[-1]
    if D.get('cap'):                                 # flache Kappe, darauf sitzt etwas anderes (Hufeisen)
        for dy, q in ((.01, .985), (.022, .88), (.028, 0)): P.append((r0 * q, y0 + dy, pn))
        return P
    for f in (.25, .5, .7, .85, .95, 1):
        P.append((0.0 if f >= 1 else r0 * (1 - f ** 2.1) ** .55, y0 + (D['nose'] - y0) * f, pn))
    return P

def rad_at(P, D, y):
    for j in range(len(P) - 2, 2, -1):
        if P[j][1] <= y <= P[j + 1][1]:
            f = (y - P[j][1]) / ((P[j + 1][1] - P[j][1]) or 1)
            return P[j][0] + (P[j + 1][0] - P[j][0]) * f
    return D['rb']

def fin_bm(x0, z0, z1, sp, sw, th, Z, taper=.45):
    """Flosse: Umriss wie im Spiel (Wurzel z0..z1, Spannweite sp, Pfeilung sw), zur Spitze dünner, Kanten leicht gebrochen. Liegt in der x/z-Ebene, Dicke in y."""
    poly = [(0, z0), (0, z1), (sp, z1 - sw), (sp, z0 - sw * .35)]
    bm = bmesh.new(); a = []; b = []
    for s, y in poly:
        h = th / 2 * (1 - (1 - taper) * s / sp)
        a.append(bm.verts.new((x0 + s, h, Z(y)))); b.append(bm.verts.new((x0 + s, -h, Z(y))))
    bm.faces.new(a); bm.faces.new(b[::-1])
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((a[j], a[i], b[i], b[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm

def band(r, z, w, h, seg, role_pts=None):
    """erhabenes Band (Dreiecksquerschnitt) um den Rumpf"""
    return rev([(r - .002, z - w / 2), (r + h, z), (r - .002, z + w / 2)], seg)

def offs(zp, h):
    """Linienzug (r, z) um h nach außen verschieben (Fläche liegt rechts vom Weg)"""
    out = []
    for i, (r, z) in enumerate(zp):
        a = zp[max(i - 1, 0)]; b = zp[min(i + 1, len(zp) - 1)]
        dr, dz = b[0] - a[0], b[1] - a[1]; ln = math.hypot(dr, dz) or 1
        out.append((r + dz / ln * h, z - dr / ln * h))
    return out

def stripes(a, b, n, h, w_frac=.5, slant=1.0, seg_t=1):
    """schräge Warnstreifen auf der Fläche von a=(r,z) nach b=(r,z): n Streifen, h = Höhe über der Fläche"""
    bm = bmesh.new()
    (ra, za), (rb, zb) = a, b
    dr, dz = rb - ra, zb - za; ln = math.hypot(dr, dz) or 1
    nr, nz = dz / ln, -dr / ln                      # Flächennormale in (r, z)
    per = 2 * math.pi / n; w = per * w_frac
    for i in range(n):
        th0 = i * per
        rows = []
        for t in range(seg_t + 1):
            u = t / seg_t
            r = ra + dr * u + nr * h; z = za + dz * u + nz * h
            sh = per * slant * u * .5
            rows.append([bm.verts.new((r * math.cos(th0 + sh + w * k / 2), r * math.sin(th0 + sh + w * k / 2), z)) for k in range(3)])
        for t in range(seg_t):
            for k in range(2):
                bm.faces.new((rows[t][k], rows[t][k + 1], rows[t + 1][k + 1], rows[t + 1][k]))
    return bm

def zc(x, y, z0, z1, r, seg=10, r2=None):
    return T.zcyl(x, y, z0, z1, r, seg, r2)

def polar(bm, ang, rad):
    """Teil, das bei x=rad (y=0) gebaut wurde, auf den Winkel ang um die Längsachse drehen"""
    return zrot(bm, ang)

# ---------- Aufbau einer Rakete ----------
def build(tid):
    D = RK[tid]; L = D['L']; seg = D['seg']
    Z = lambda y: y - L / 2
    W = []                                         # (Farbe, bmesh, größter Kantenabstand fürs Verdunkeln)
    def add(paint, bm, ml=.17): W.append((paint, bm, ml))
    P = lathe_pts(D)
    # --- Düse: Boden, Innenwand, Außenwand wie im Spiel, dazu Lippe und Ring
    rf, yf = P[1][0], P[1][1]; rl = P[2][0]
    add('noz', rev([(0, Z(yf)), (rf, Z(yf)), (rl * .97, Z(0)), (rl + .007, Z(0)), (rl + .007, Z(.016)), (P[3][0], Z(P[3][1]))], seg), .2)
    # --- Rumpf in Abschnitten nach Lackierung
    pts = P[3:]
    runs = []
    for k in range(1, len(pts)):
        p = pts[k][2]; a = (pts[k - 1][0], pts[k - 1][1]); b = (pts[k][0], pts[k][1])
        if runs and runs[-1][0] == p and p not in ('chkA', 'chkB', 'haz', 'glow'): runs[-1][1].append(b)
        else: runs.append((p, [a, b]))
    cs = D.get('crease')
    for p, pl in runs:
        zp = [(r, Z(y)) for r, y in pl]
        if p == 'haz':
            add('yellow', rev(zp, seg), .3)
            add('black', stripes(zp[0], zp[-1], 8, .0025), .4)
        elif p in ('chkA', 'chkB'):
            add('white', rev(zp, seg), .14)
            for q in range(4):
                if (q % 2 == 0) != (p == 'chkB'): add('black', rev(offs(zp, .003), seg, q * math.pi / 2, (q + 1) * math.pi / 2), .3)
        elif p == 'glow':
            (r0, z0), (r1, z1) = zp[0], zp[-1]; h = .005
            add('glow', rev([(r0, z0), (r0 + h, z0 + .004), (r1 + h, z1 - .004), (r1, z1)], seg), .3)
        else:
            add(p, rev(zp, seg), .17)
    # --- Flossen
    for n, a0, a1, sp, sw, th, rot in D['fins']:
        x0 = rad_at(P, D, (a0 + a1) / 2) * .9
        base = fin_bm(x0, a0, a1, sp, sw, th, Z)
        for k in range(n):
            add(D['fc'], zrot(base.copy(), rot + k * 2 * math.pi / n), max(.13, sp * .6))
    DEC[tid](W, add, D, Z, P)
    return W

# ---------- Besonderheiten je Rakete ----------
def rb(c, size):
    return T.rbox(c, size, 0, 1)                    # Quader ohne Abrundung (wenige Dreiecke)

def probe(add, z0, z1, r=.012, role='lgrey'):
    add(role, zc(0, 0, z0, z1, r, 8, r2=.002), .3)

def spatz(W, add, D, Z, P):
    probe(add, Z(1.41), Z(1.53))
    for a in (PI4, PI4 + math.pi):                   # zwei Kabelschächte entlang des Rumpfs
        add('dark', zrot(rb((.1, 0, Z(.62)), (.022, .02, .34)), a), .3)
    add('dark', band(.1, Z(.32), .012, .004, 10), .3)

def hammer(W, add, D, Z, P):
    for a in range(4):                               # vier kleine Steuerdüsen am Heck
        add('noz', zrot(zc(.135, 0, Z(.01), Z(.17), .017, 8), a * math.pi / 2 + PI4), .3)
    for sx in (-1, 1):                               # Transportösen am Sprengkopf
        add('dark', rb((sx * .02, .204, Z(1.52)), (.016, .028, .05)), .3)
    add('black', band(.15, Z(1.1), .012, .004, 14), .3)

def schwarm(W, add, D, Z, P):
    probe(add, Z(.86), Z(.95), .008)
    add('dark', band(.055, Z(.35), .01, .003, 8), .3)

def emp(W, add, D, Z, P):
    for k in range(3):                               # drei Schienen, an denen die Spule sitzt
        add('lgrey', zrot(rb((.139, 0, Z(1.08)), (.014, .016, .34)), k * 2 * math.pi / 3 + math.pi / 6), .3)
    probe(add, Z(1.66), Z(1.78), .012, 'dblue')

def titan(W, add, D, Z, P):
    for sx in (-1, 1):                               # zwei Warnleuchten (das Blinken kommt vom Spiel)
        add('dark', rb((sx * .222, 0, Z(2.05)), (.04, .06, .06)), .3)
        add('red', T.dome((sx * .238, 0, Z(2.05)), .028, 'x' if sx > 0 else '-x', 8), .3)
    for a in range(4):                               # Steuerdüsen am Heck
        add('noz', zrot(zc(.255, 0, Z(.01), Z(.2), .03, 8), a * math.pi / 2 + PI4), .3)
    add('black', band(.28, Z(.95), .02, .006, 18), .3)
    add('black', band(.22, Z(2.32), .014, .004, 18), .3)
    probe(add, Z(3.1), Z(3.3), .02, 'lgrey')

def tarn(W, add, D, Z, P):
    probe(add, Z(1.56), Z(1.68), .01, 'dark')

def robo(W, add, D, Z, P):
    for k in range(4):                               # vier Luken mit Fenster
        a = k * math.pi / 2 + PI4
        add('black', zrot(rb((.205, 0, Z(.65)), (.022, .13, .36)), a), .3)
        add('lgrey', zrot(rb((.216, 0, Z(.76)), (.01, .07, .1)), a), .3)
    add('black', band(.2, Z(.4), .012, .004, 14), .3)

def inferno(W, add, D, Z, P):
    add('black', zc(0, 0, Z(1.4), Z(1.98), .035, 10, r2=.012), .3)
    for a in range(6):                               # Gitterstäbe vor den glühenden Ringen
        add('black', zrot(rb((.168, 0, Z(.62)), (.01, .03, .18)), a * math.pi / 3 + math.pi / 6), .3)

def ptube(pts, r, n=8):
    """Rohr entlang eines Linienzugs in der x/z-Ebene (Hilfsachse y bleibt gleich, darum verdrehen sich die Ringe nicht)"""
    bm = bmesh.new(); rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        u = t.cross(Vector((0, 1, 0))).normalized(); w = Vector((0, 1, 0))
        rings.append([bm.verts.new(p + (u * math.cos(k / n * 2 * math.pi) + w * math.sin(k / n * 2 * math.pi)) * r) for k in range(n)])
    for i in range(len(pts) - 1):
        for k in range(n): bm.faces.new((rings[i][k], rings[i][(k + 1) % n], rings[i + 1][(k + 1) % n], rings[i + 1][k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm

def magnet(W, add, D, Z, P):
    R, r = .108, .034                                # Hufeisen vorn: Bogen am Rumpf, die Schenkel zeigen nach vorn (Spitzen stehen 6 cm über die alte Spitze hinaus)
    zc0 = Z(1.44) + .026 + R + r - .004; ze = Z(1.76)
    pts = [Vector((R, 0, ze - .055)), Vector((R, 0, zc0))]
    for k in range(1, 12):
        a = math.pi * k / 12; pts.append(Vector((R * math.cos(a), 0, zc0 - R * math.sin(a))))
    pts += [Vector((-R, 0, zc0)), Vector((-R, 0, ze - .055))]
    add('red', ptube(pts, r, 8), .3)
    for sx in (-1, 1):
        add('lgrey', ptube([Vector((sx * R, 0, ze - .06)), Vector((sx * R, 0, ze))], r * 1.03, 8), .3)

DEC = {'spatz': spatz, 'hammer': hammer, 'schwarm': schwarm, 'emp': emp, 'titan': titan, 'tarn': tarn, 'robo': robo, 'inferno': inferno, 'magnet': magnet}

# ---------- Ausgabe ----------
def b64(fmt, vals):
    return base64.b64encode(struct.pack('<%d%s' % (len(vals), fmt), *vals)).decode()

def part(items, bvh, crease, ao=True, paint=True):
    """Alle Teile einer Gruppe zu einem Netz; Ecken mit weicher Normale bis zur Winkelgrenze, Verdunkelung je Ecke"""
    P, N, A, KK, I = [], [], [], [], []
    for pname, bm0, ml in items:
        bm = bmesh.new()
        me = bpy.data.meshes.new('t'); bm0.to_mesh(me); bm.from_mesh(me); bpy.data.meshes.remove(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
        refine(bm, ml)
        if os.environ.get('RK_DBG'): print('   teil %-8s %4d Dreiecke' % (pname, len(bm.faces)))
        bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table(); bm.normal_update()
        vao = {v.index: ao_at(bvh, v.co.copy(), v.normal.copy() if v.normal.length > .1 else Vector((0, 0, 1)), .11) for v in bm.verts} if ao else {}
        fn = {f.index: f.normal.copy() for f in bm.faces}; fa = {f.index: f.calc_area() for f in bm.faces}
        cosL = math.cos(math.radians(crease)); seen = {}; base = len(P) // 3
        pi = PAL.index(pname) if paint else 0
        for f in bm.faces:
            tri = []
            for l in f.loops:
                v = l.vert; nn = Vector((0, 0, 0))
                for f2 in v.link_faces:
                    if fn[f.index].dot(fn[f2.index]) > cosL: nn += fn[f2.index] * fa[f2.index]
                nn = nn.normalized() if nn.length > 1e-9 else fn[f.index]
                key = (v.index, round(nn.x * 60), round(nn.y * 60), round(nn.z * 60))
                if key not in seen:
                    seen[key] = len(P) // 3
                    P += [round(v.co.x / Q), round(v.co.y / Q), round(v.co.z / Q)]
                    N += [round(nn.x * 127), round(nn.y * 127), round(nn.z * 127)]
                    if ao: A.append(max(0, min(255, round(vao[v.index] * 255))))
                    if paint: KK.append(pi)
                tri.append(seen[key])
            I += tri
        bm.free()
    nv = len(P) // 3
    o = {'n': nv, 'p': b64('h', P), 'm': b64('b', N), 'i': b64('H', I)}
    if ao: o['a'] = b64('B', A)
    if paint: o['k'] = b64('B', KK)
    return o, nv, len(I) // 3

def export(tid):
    W = build(tid)
    bvh = bvh_of([(p, 0, b) for p, b, ml in W], ground=False)
    crease = RK[tid].get('crease', 48)
    out = {'L': RK[tid]['L']}
    tv = tt = 0
    for g, sel, ao, paint in (('m', lambda p: p not in ('side', 'glow'), True, True), ('s', lambda p: p == 'side', True, False), ('g', lambda p: p == 'glow', False, False)):
        items = [w for w in W if sel(w[0])]
        if not items: continue
        o, nv, nt = part(items, bvh, crease, ao, paint)
        out[g] = o; tv += nv; tt += nt
    out['tri'] = tt
    print('%-8s Ecken %5d  Dreiecke %5d' % (tid, tv, tt))
    return out, W

# ---------- Vorschau (Cycles) ----------
def hexc(h): return [pow(int(h[i:i + 2], 16) / 255, 2.2) for i in (1, 3, 5)] + [1]

def vorschau(tid, out, folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 28; sc.cycles.device = 'CPU'; sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = 1000, 560
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.28, .3, .36, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.0
    def mat(emit=None, vc=True, col=(1, 1, 1, 1)):
        m = bpy.data.materials.new('m'); m.use_nodes = True; nt = m.node_tree; bs = nt.nodes['Principled BSDF']
        bs.inputs['Roughness'].default_value = .42; bs.inputs['Metallic'].default_value = .28
        if emit:
            bs.inputs['Base Color'].default_value = emit; bs.inputs['Emission Color'].default_value = emit; bs.inputs['Emission Strength'].default_value = 3
        elif vc:
            a = nt.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'col'; nt.links.new(a.outputs[0], bs.inputs['Base Color'])
        else: bs.inputs['Base Color'].default_value = col
        return m
    rk = RK[tid]; mn = Vector((9, 9, 9)); mx = Vector((-9, -9, -9))
    root = bpy.data.objects.new('r', None); sc.collection.objects.link(root); root.rotation_euler = (math.pi / 2, 0, 0)
    for g in ('m', 's', 'g'):
        d = out.get(g)
        if not d: continue
        nv = d['n']; dq = lambda f, fmt, n: struct.unpack('<%d%s' % (n, fmt), base64.b64decode(d[f]))
        Pp = dq('p', 'h', nv * 3); Nn = dq('m', 'b', nv * 3); I = dq('i', 'H', len(base64.b64decode(d['i'])) // 2)
        A = dq('a', 'B', nv) if 'a' in d else [255] * nv
        KK = dq('k', 'B', nv) if 'k' in d else None
        co = [Vector((Pp[3 * i] * Q, Pp[3 * i + 1] * Q, Pp[3 * i + 2] * Q)) for i in range(nv)]
        for p in co:
            for a in range(3): mn[a] = min(mn[a], p[a]); mx[a] = max(mx[a], p[a])
        me = bpy.data.meshes.new('m'); me.from_pydata(co, [], [tuple(I[j:j + 3]) for j in range(0, len(I), 3)]); me.update()
        me.normals_split_custom_set_from_vertices([Vector((Nn[3 * i], Nn[3 * i + 1], Nn[3 * i + 2])).normalized() for i in range(nv)])
        ca = me.color_attributes.new('col', 'FLOAT_COLOR', 'POINT')
        for i in range(nv):
            ao = .42 + .58 * (A[i] / 255) ** 1.1
            base = hexc(PAINT[PAL[KK[i]]]) if KK else (hexc(PAINT['side']) if g == 's' else [1, 1, 1, 1])
            ca.data[i].color = (base[0] * ao, base[1] * ao, base[2] * ao, 1)
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
        ob = bpy.data.objects.new('p', me); sc.collection.objects.link(ob); ob.parent = root
        me.materials.append(mat(emit=(.3, .8, 1, 1)) if g == 'g' else mat())
    cen = Vector(((mn.x + mx.x) / 2, -(mn.z + mx.z) / 2, (mn.y + mx.y) / 2)); size = max(mx.x - mn.x, mx.y - mn.y, mx.z - mn.z)
    g = bpy.data.objects.new('g', bpy.data.meshes.new('g')); gm = bmesh.new(); bmesh.ops.create_grid(gm, x_segments=1, y_segments=1, size=12); gm.to_mesh(g.data); gm.free(); sc.collection.objects.link(g)
    g.location = (0, 0, mn.y - .3); gmat = bpy.data.materials.new('f'); gmat.use_nodes = True; gmat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.12, .13, .15, 1); g.data.materials.append(gmat)
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 55
    for loc, e in (((cen.x + 2, cen.y - 2, 3), 900), ((cen.x - 3, cen.y + 2, 2), 350)):
        l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'AREA')); l.data.energy = e; l.data.size = 3; l.location = loc
        l.rotation_euler = (math.radians(55), 0, math.radians(30)); sc.collection.objects.link(l)
    os.makedirs(folder, exist_ok=True)
    # Blender: x, -z, y (Spiel -> Blender); Rakete liegt in Blender entlang -y ... (z des Spiels -> y nach Drehung um x)
    for name, dirv, dist in (('seite', Vector((1, 0, .1)), 1.9), ('schraeg', Vector((.8, 1.1, .5)), 1.9), ('hinten', Vector((.5, -1, .3)), 1.5)):
        cam.location = cen + dirv.normalized() * size * dist
        cam.rotation_euler = (cen - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(folder, '%s-%s.png' % (tid, name)); bpy.ops.render.render(write_still=True)

def main():
    want = ids or ORDER
    res = {'v': 1, 'q': Q, 'pal': PAL, 'k': {}}
    outs = {}
    for tid in want:
        o, W = export(tid); res['k'][tid] = o; outs[tid] = o
    if ids and os.path.exists(OUT):
        try:
            alt = json.load(open(OUT)); alt['k'].update(res['k']); res = alt
        except Exception as e: print('vorhandene Datei nicht lesbar:', e)
    json.dump(res, open(OUT, 'w'), separators=(',', ':'))
    print('Datei %.0f KB, %d Raketen, %d Dreiecke' % (os.path.getsize(OUT) / 1024, len(res['k']), sum(v['tri'] for v in res['k'].values())))
    if PREV:
        for tid in want: vorschau(tid, outs[tid], PREV)

main()
