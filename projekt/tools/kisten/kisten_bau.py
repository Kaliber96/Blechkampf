# Baut die vier Kisten (Blech, Groß, Mega, Titan) in Blender und schreibt sie als kleine Datei fürs Spiel.
#   blender -b -P kisten_bau.py -- <ausgabe.json> [vorschau.png]
# Alle Maße in Metern, im Koordinatensystem des Spiels (y nach oben, z nach vorn). Der Deckel steht geschlossen; beim Ausgeben
# wird er auf sein Scharnier (hinten oben) bezogen, damit das Spiel ihn dort drehen kann.
import bpy, bmesh, math, json, base64, sys, os, struct, random, hashlib
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

ARGV = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
OUT = ARGV[0] if ARGV else 'kisten.json'
PREV = ARGV[1] if len(ARGV) > 1 else None

W, H, Z, FY = .5, .27, .36, .022
YB, YT = FY, FY + H
HINGE = Vector((0, YT + .011, -Z / 2))
LID_H = .07
LID_Y = YT + .011 + LID_H / 2          # Mitte des Deckels
# Wandfelder (eingelassene Bilder): Maße in Metern
PF = (.38, .19)                         # vorn/hinten
PS = (.24, .19)                         # Seiten
PT = (.46, .30)                         # Deckel oben
PY0 = YB + .04                          # untere Kante der Felder
STEP = .034

def vec(*a): return Vector(a)

# ---------- Bausteine ----------
def move(bm, c):
    bmesh.ops.translate(bm, vec=Vector(c), verts=bm.verts)
    return bm

def rbox(c, size, r=0.0, seg=2):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= size[0]; v.co.y *= size[1]; v.co.z *= size[2]
    if r > 0:
        r = min(r, min(size) / 2 - 1e-4)
        bmesh.ops.bevel(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], offset=r, offset_type='OFFSET',
                        segments=seg, profile=.5, affect='EDGES')
    return move(bm, c)

def cyl(c, r, h, axis='y', seg=20, r2=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=h)
    # create_cone: Achse z. In die gewünschte Achse drehen.
    if axis == 'y': M = Matrix.Rotation(math.pi / 2, 3, 'X')
    elif axis == 'x': M = Matrix.Rotation(math.pi / 2, 3, 'Y')
    else: M = Matrix.Identity(3)
    bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=M, verts=bm.verts)
    return move(bm, c)

def dome(c, r, nrm='z', seg=6):
    """Halbkugel (Niete). nrm: Richtung, in die sie zeigt: z, -z, x, -x, y"""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=3, radius=r)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -1e-5], context='VERTS')
    for v in bm.verts:
        v.co.z *= .75
    M = {'z': Matrix.Identity(3), '-z': Matrix.Rotation(math.pi, 3, 'X'), 'x': Matrix.Rotation(math.pi / 2, 3, 'Y'),
         '-x': Matrix.Rotation(-math.pi / 2, 3, 'Y'), 'y': Matrix.Rotation(-math.pi / 2, 3, 'X')}[nrm]
    bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=M, verts=bm.verts)
    return move(bm, c)

def cone(c, r, h, seg=8):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r, radius2=0.0, depth=h)
    bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(-math.pi / 2, 3, 'X'), verts=bm.verts)
    return move(bm, c)

def tube(pts, r, n=8, closed=False):
    """Rohr entlang eines Linienzugs"""
    bm = bmesh.new(); rings = []
    m = len(pts)
    for i, p in enumerate(pts):
        a = pts[(i - 1) % m] if (closed or i > 0) else p
        b = pts[(i + 1) % m] if (closed or i < m - 1) else p
        t = (b - a).normalized()
        ref = Vector((0, 0, 1)) if abs(t.z) < .9 else Vector((1, 0, 0))
        u = t.cross(ref).normalized(); w = t.cross(u).normalized()
        rings.append([bm.verts.new(p + (u * math.cos(k / n * 2 * math.pi) + w * math.sin(k / n * 2 * math.pi)) * r) for k in range(n)])
    for i in range(m if closed else m - 1):
        A, B = rings[i], rings[(i + 1) % m]
        for k in range(n):
            bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    if not closed:
        bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm

def arc_pts(c, r, a0, a1, n, plane='xy'):
    out = []
    for i in range(n + 1):
        a = a0 + (a1 - a0) * i / n
        if plane == 'xy': out.append(Vector((c[0] + math.cos(a) * r, c[1] + math.sin(a) * r, c[2])))
        elif plane == 'zy': out.append(Vector((c[0], c[1] + math.sin(a) * r, c[2] + math.cos(a) * r)))
        else: out.append(Vector((c[0] + math.cos(a) * r, c[1], c[2] + math.sin(a) * r)))
    return out

def panel(c, u, v, nrm, w, h, step=STEP):
    """Ebene Fläche als Gitter (damit die Eckverdunklung genug Stützpunkte hat), zeigt nach nrm"""
    bm = bmesh.new(); nx = max(1, math.ceil(w / step)); ny = max(1, math.ceil(h / step))
    u, v, nrm = Vector(u), Vector(v), Vector(nrm)
    g = [[bm.verts.new(Vector(c) + u * ((i / nx - .5) * w) + v * ((j / ny - .5) * h)) for j in range(ny + 1)] for i in range(nx + 1)]
    flip = u.cross(v).dot(nrm) < 0
    for i in range(nx):
        for j in range(ny):
            q = (g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1])
            bm.faces.new(q[::-1] if flip else q)
    return bm

def refine(bm, maxlen):
    """Lange Kanten teilen (Vierecke als Gitter), bis die Stützpunkte nah genug liegen – nur für die Verdunklung nötig"""
    for _ in range(5):
        long_ = [e for e in bm.edges if e.calc_length() > maxlen]
        if not long_: break
        bmesh.ops.subdivide_edges(bm, edges=long_, cuts=1, use_grid_fill=True)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    return bm

# ---------- Teile ----------
# Jedes Teil: (rolle, deckel?, bmesh). Rollen: dk dunkel, pl Blech in Kistenfarbe, trim Beschlag, gold Zierteil, F/S/T bemalte Felder, lock leuchtend
def kiste_basis():
    P = []
    A = lambda role, lid, bm: P.append((role, lid, bm))
    # Füße, Kern
    for sx in (-1, 1):
        for sz in (-1, 1):
            A('dk', 0, rbox((sx * (W / 2 - .05), FY / 2, sz * (Z / 2 - .05)), (.07, FY, .07), .008, 2))
    A('dk', 0, rbox((0, YB + H / 2, 0), (W - .012, H, Z - .012), .012, 2))
    # Eckpfosten (Beschlag), obere und untere Leiste
    for sx in (-1, 1):
        for sz in (-1, 1):
            A('trim', 0, rbox((sx * (W / 2 - .013), YB + H / 2, sz * (Z / 2 - .013)), (.054, H + .012, .054), .014, 2))
    A('trim', 0, rbox((0, YT - .011, 0), (W + .014, .022, Z + .014), .009, 2))
    A('trim', 0, rbox((0, YB + .008, 0), (W + .01, .016, Z + .01), .006, 2))
    # Rahmen und Felder an jeder Wand
    ph0, ph1 = PY0, YT - .04
    for sz in (1, -1):    # vorn / hinten
        zf = sz * (Z / 2)
        for (cx, cy, w, h) in ((0, ph1 + .018, .43, .036), (0, ph0 - .018, .43, .036), (-(PF[0] / 2 + .012), (ph0 + ph1) / 2, .024, PF[1]), ((PF[0] / 2 + .012), (ph0 + ph1) / 2, .024, PF[1])):
            A('pl', 0, rbox((cx, cy, zf + sz * .001), (w, h, .014), .004, 1))
        A('F', 0, panel((0, (ph0 + ph1) / 2, zf - sz * .002), (sz, 0, 0), (0, 1, 0), (0, 0, sz), PF[0], PF[1]))
        # senkrechte Spangen
        for sx in (-1, 1):
            A('trim', 0, rbox((sx * .135, YB + H / 2, zf + sz * .004), (.04, H - .02, .016), .006, 2))
    for sx in (1, -1):    # rechts / links
        xf = sx * (W / 2)
        for (cz, cy, d, h) in ((0, ph1 + .018, .28, .036), (0, ph0 - .018, .28, .036), (-(PS[0] / 2 + .012), (ph0 + ph1) / 2, .024, PS[1]), ((PS[0] / 2 + .012), (ph0 + ph1) / 2, .024, PS[1])):
            A('pl', 0, rbox((xf + sx * .001, cy, cz), (.014, h, d), .004, 1))
        A('S', 0, panel((xf - sx * .002, (ph0 + ph1) / 2, 0), (0, 0, -sx), (0, 1, 0), (sx, 0, 0), PS[0], PS[1]))
    # Nieten an den Pfosten und Spangen
    for sx in (-1, 1):
        for sz in (-1, 1):
            for k in range(3):
                y = YB + .05 + k * .085
                A('trim', 0, dome((sx * (W / 2 - .013), y, sz * (Z / 2 + .0145)), .0068, 'z' if sz > 0 else '-z'))
                A('trim', 0, dome((sx * (W / 2 + .0145), y, sz * (Z / 2 - .013)), .0068, 'x' if sx > 0 else '-x'))
    for sz in (-1, 1):
        for sx in (-1, 1):
            for y in (YB + .04, YT - .04):
                A('trim', 0, dome((sx * .135, y, sz * (Z / 2 + .0125)), .0058, 'z' if sz > 0 else '-z'))
    # Schloss und Verschluss (vorn)
    ly = FY + H * .58
    A('gold', 0, rbox((0, ly, Z / 2 + .013), (.108, .118, .012), .014, 2))
    A('gold', 0, cyl((0, ly, Z / 2 + .028), .052, .026, 'z', 28))
    A('lock', 0, cyl((0, ly, Z / 2 + .043), .031, .006, 'z', 24))
    A('dk', 0, rbox((0, ly - .004, Z / 2 + .047), (.012, .03, .006), .002, 1))
    A('dk', 0, cyl((0, ly + .011, Z / 2 + .047), .008, .006, 'z', 12))
    # Scharniere hinten
    for sx in (-1, 1):
        A('trim', 0, cyl((sx * .15, HINGE.y, HINGE.z - .004), .0145, .066, 'x', 14))
        A('trim', 0, rbox((sx * .15, YT - .03, -Z / 2 - .004), (.062, .06, .01), .004, 2))
    # ---- Deckel (geschlossen, Weltkoordinaten) ----
    ZL = Z + .03
    A('pl', 1, rbox((0, LID_Y, 0), (W + .03, LID_H, ZL), .024, 3))
    yt_ = LID_Y + LID_H / 2
    A('T', 1, panel((0, yt_ - .002, 0), (1, 0, 0), (0, 0, -1), (0, 1, 0), PT[0], PT[1], .036))
    for (cx, cz, w, d) in ((0, PT[1] / 2 + .012, PT[0] + .05, .024), (0, -(PT[1] / 2 + .012), PT[0] + .05, .024), (PT[0] / 2 + .012, 0, .024, PT[1]), (-(PT[0] / 2 + .012), 0, .024, PT[1])):
        A('pl', 1, rbox((cx, yt_ + .0005, cz), (w, .01, d), .003, 2))
    for sx in (-1, 1):
        A('trim', 1, rbox((sx * .135, LID_Y, 0), (.04, .078, ZL + .016), .009, 3))
        for sz in (-1, 1):
            A('trim', 1, dome((sx * .135, yt_ + .0042, sz * (ZL / 2 - .035)), .0055, 'y'))
    for sx in (-1, 1):
        for sz in (-1, 1):
            A('trim', 1, rbox((sx * (W / 2 + .004), LID_Y, sz * (ZL / 2 - .004)), (.05, .074, .05), .012, 3))
            for k in range(2):
                A('trim', 1, dome((sx * (W / 2 + .004) - sx * .014 * 0, LID_Y - .016 + k * .032, sz * (ZL / 2 + .021)), .0058, 'z' if sz > 0 else '-z'))
    A('gold', 1, rbox((0, YT + .011 - .004, Z / 2 + .022), (.05, .07, .016), .006, 2))
    A('dk', 1, rbox((0, YT + .011 - .004, Z / 2 + .0305), (.034, .05, .004), .001, 1))
    for sx in (-1, 1):
        A('trim', 1, cyl((sx * .15, HINGE.y, HINGE.z - .004), .0145, .066, 'x', 14)) if False else None
        A('trim', 1, rbox((sx * .15, YT + .028, -Z / 2 - .006), (.062, .04, .01), .004, 2))
    return P

def kiste_griffe():
    P = []
    for sx in (-1, 1):
        x = sx * (W / 2 + .012)
        y0 = FY + H * .56
        pts = [Vector((x, y0 + math.sin(a) * .046 * 0 + 0, 0)) for a in (0,)]
        # Bügel: U-Form in der Seitenwand (z/y)
        path = [Vector((x, y0 - .01 + math.sin(a) * .05, math.cos(a) * .05)) for a in [i / 12 * math.pi for i in range(13)]]
        P.append(('gold', 0, tube(path, .0095, 8)))
        for sz in (-1, 1):
            P.append(('gold', 0, cyl((sx * (W / 2 + .004), y0 - .01, sz * .05), .0125, .016, 'x', 10)))
    return P

def kiste_buegel():     # Tragebügel auf dem Deckel (Blech, Groß)
    path = [Vector((math.cos(a) * .05, YT + .011 + LID_H + .0035 + math.sin(a) * .05, 0)) for a in [i / 14 * math.pi for i in range(15)]]
    return [('gold', 1, tube(path, .0085, 8)),
            ('gold', 1, cyl((-.05, YT + .011 + LID_H + .003, 0), .012, .008, 'y', 10)),
            ('gold', 1, cyl((.05, YT + .011 + LID_H + .003, 0), .012, .008, 'y', 10))]

def kiste_nieten():     # Groß: zwei leuchtende Kugeln hinten auf dem Deckel
    out = []
    for sx in (-1, 1):
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=.016)
        out.append(('lock', 1, move(bm, (sx * (W / 2 - .03), YT + .011 + .075, -Z / 2 + (Z - .03) - .0))))
    return out

def kiste_krone():      # Mega, Titan: Ring und vier Zapfen um den Edelstein
    ring = arc_pts((0, YT + .011 + .075, 0), .05, 0, 2 * math.pi, 28, 'xz')[:-1]
    P = [('gold', 1, tube(ring, .011, 8, closed=True))]
    for sx in (-1, 1):
        for sz in (-1, 1):
            P.append(('gold', 1, cone((sx * (W / 2 - .03), YT + .011 + .092, sz * (Z / 2 - .03)), .02, .05, 8)))
    return P

def kiste_titan():      # Titan: leuchtende Kantenstreifen an den Ecken, dicke Eckschützer
    P = []
    for sx in (-1, 1):
        for sz in (-1, 1):
            P.append(('lock', 0, rbox((sx * (W / 2 + .006), FY + H / 2, sz * (Z / 2 + .006)), (.016, H * .74, .016), .005, 2)))
            P.append(('gold', 0, rbox((sx * (W / 2 + .012), FY + H * .87, sz * (Z / 2 + .012)), (.03, .04, .03), .008, 2)))
            P.append(('gold', 0, rbox((sx * (W / 2 + .012), FY + H * .13, sz * (Z / 2 + .012)), (.03, .04, .03), .008, 2)))
    # Kreuzstreben über den Feldern vorn und hinten
    for sz in (-1, 1):
        for d in (-1, 1):
            a = Vector((-PF[0] / 2 + .02, PY0 + (0 if d > 0 else PF[1]) + (.02 if d > 0 else -.02), sz * (Z / 2 + .006)))
            b = Vector((PF[0] / 2 - .02, PY0 + (PF[1] if d > 0 else 0) + (-.02 if d > 0 else .02), sz * (Z / 2 + .006)))
            L = (b - a).length; m = (a + b) / 2
            bm = rbox((0, 0, 0), (L, .014, .008), .003, 2)
            bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(math.atan2(b.y - a.y, b.x - a.x), 3, 'Z'), verts=bm.verts)
            P.append(('trim', 0, move(bm, m)))
    return P

GRUPPEN = {'basis': kiste_basis, 'griffe': kiste_griffe, 'buegel': kiste_buegel, 'nieten': kiste_nieten, 'krone': kiste_krone, 'titan': kiste_titan}
KISTEN = {'b': ['basis', 'buegel'], 'g': ['basis', 'griffe', 'buegel', 'nieten'], 'm': ['basis', 'griffe', 'krone'], 't': ['basis', 'griffe', 'krone', 'titan']}

# ---------- Verdunklung (Ambient Occlusion) ----------
rnd = random.Random(7)
SAMP = []
N_S = 48
for i in range(N_S):
    u1 = (i + rnd.random()) / N_S; u2 = rnd.random()
    r = math.sqrt(u1); ph = 2 * math.pi * u2
    SAMP.append((r * math.cos(ph), r * math.sin(ph), math.sqrt(max(0, 1 - u1))))

def bvh_of(parts, ground=True):
    bm = bmesh.new()
    for role, lid, b in parts:
        me = bpy.data.meshes.new('t'); b.to_mesh(me); bm.from_mesh(me); bpy.data.meshes.remove(me)
    if ground:
        s = 1.2
        vs = [bm.verts.new(p) for p in ((-s, 0, -s), (s, 0, -s), (s, 0, s), (-s, 0, s))]
        bm.faces.new(vs[::-1])
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bvh = BVHTree.FromBMesh(bm); bm.free()
    return bvh

def ao_at(bvh, p, n, maxd=.14):
    n = n.normalized(); t = n.cross(Vector((0, 1, 0)) if abs(n.y) < .9 else Vector((1, 0, 0))).normalized(); b = n.cross(t)
    o = p + n * .004; hit = 0.0
    for (x, y, z) in SAMP:
        d = t * x + b * y + n * z
        h = bvh.ray_cast(o, d, maxd)
        if h[0] is not None:
            hit += 1.0 - (h[3] / maxd) * .5
    return 1.0 - hit / N_S

# ---------- Ausgabe ----------
Q = .5 / 32767
def fertig(role, lid, bms, bvh, off=None):
    bm = bmesh.new()
    for b in bms:
        me = bpy.data.meshes.new('t'); b.to_mesh(me); bm.from_mesh(me); bpy.data.meshes.remove(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5) if role not in ('F', 'S', 'T') else None
    refine(bm, {'dk': 9.0, 'F': 9.0, 'S': 9.0, 'T': 9.0}.get(role, .095))
    bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table()
    bm.normal_update()
    vao = {}
    for v in bm.verts:
        vao[v.index] = ao_at(bvh, v.co.copy(), v.normal.copy() if v.normal.length > .1 else Vector((0, 1, 0)))
    # Ecken mit weicher Normale (Winkelgrenze), Verdopplung wo nötig
    fn = {f.index: f.normal.copy() for f in bm.faces}
    fa = {f.index: f.calc_area() for f in bm.faces}
    cosL = math.cos(math.radians(48))
    P, N, U, A, I = [], [], [], [], []
    seen = {}
    off = off if off is not None else (HINGE if lid else Vector((0, 0, 0)))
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
                p = v.co - off
                P += [round(p.x / Q), round(p.y / Q), round(p.z / Q)]
                N += [round(nn.x * 127), round(nn.y * 127), round(nn.z * 127)]
                # Bildlage für die bemalten Felder (flache Rechtecke, Lage aus der Position)
                if role == 'F':
                    sz = 1 if nn.z > 0 else -1; U += [(sz * v.co.x / PF[0] + .5), ((v.co.y - PY0) / PF[1])]
                elif role == 'S':
                    sx = 1 if nn.x > 0 else -1; U += [(-sx * v.co.z / PS[0] + .5), ((v.co.y - PY0) / PS[1])]
                elif role == 'T':
                    U += [(v.co.x / PT[0] + .5), (-v.co.z / PT[1] + .5)]
                else: U += [0, 0]
                A.append(vao[v.index])
            tri.append(seen[key])
        I += tri
    bm.free()
    nv = len(P) // 3
    def b64(fmt, vals): return base64.b64encode(struct.pack('<%d%s' % (len(vals), fmt), *vals)).decode()
    U16 = [max(0, min(65535, round(x * 65535))) for x in U]
    A8 = [max(0, min(255, round(a * 255))) for a in A]
    return {'r': role, 'l': lid, 'n': nv, 'p': b64('h', P), 'm': b64('b', N), 'u': b64('H', U16), 'a': b64('B', A8), 'i': b64('H', I)}, (nv, len(I) // 3)

def main():
    gr = {n: f() for n, f in GRUPPEN.items()}
    basis = gr['basis']
    out = {'v': 1, 'q': Q, 'hinge': [HINGE.x, HINGE.y, HINGE.z], 'g': {}, 'k': KISTEN}
    tot_v = tot_t = 0
    for name, parts in gr.items():
        bvh = bvh_of(basis if name == 'basis' else basis + parts)
        byrole = {}
        for role, lid, b in parts: byrole.setdefault((role, lid), []).append(b)
        out['g'][name] = []
        for (role, lid), bms in sorted(byrole.items()):
            d, (nv, nt) = fertig(role, lid, bms, bvh)
            out['g'][name].append(d); tot_v += nv; tot_t += nt
            print('%-8s %-5s lid=%d  Ecken %5d  Dreiecke %5d' % (name, role, lid, nv, nt))
    json.dump(out, open(OUT, 'w'), separators=(',', ':'))
    print('Gesamt: Ecken %d, Dreiecke %d, Datei %.0f KB' % (tot_v, tot_t, os.path.getsize(OUT) / 1024))
    if PREV: vorschau(out)

# ---------- Vorschau (Cycles) ----------
FARBEN = {'b': ('#62b6ff', '#1b4490', '#b9c4d8', '#b9c4d8'), 'g': ('#d291ff', '#47217f', '#e6ecfa', '#e6ecfa'),
          'm': ('#ffd660', '#b56c12', '#3a3148', '#ffcf52'), 't': ('#586274', '#14171f', '#ffcf52', '#ffcf52')}
def hexc(h): return [pow(int(h[i:i + 2], 16) / 255, 2.2) for i in (1, 3, 5)] + [1]

def vorschau(out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 48; sc.cycles.device = 'CPU'; sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = 1800, 560
    W_ = bpy.data.worlds.new('w'); sc.world = W_; W_.use_nodes = True
    bg = W_.node_tree.nodes['Background']; bg.inputs[0].default_value = (.20, .22, .27, 1); bg.inputs[1].default_value = .9
    def dec(d, key):
        return [b for b in [None]]
    def mat(name, col, rough, metal, emit=None, ao=True):
        m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; bs = nt.nodes['Principled BSDF']
        bs.inputs['Base Color'].default_value = col; bs.inputs['Roughness'].default_value = rough; bs.inputs['Metallic'].default_value = metal
        if emit: bs.inputs['Emission Color'].default_value = emit; bs.inputs['Emission Strength'].default_value = 1.5
        if ao:
            a = nt.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'ao'
            mx = nt.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'; mx.inputs[0].default_value = 1
            mx.inputs[6].default_value = col; nt.links.new(a.outputs[0], mx.inputs[7]); nt.links.new(mx.outputs[2], bs.inputs['Base Color'])
        return m
    ground = bpy.data.objects.new('g', bpy.data.meshes.new('g'))
    gm = bmesh.new(); bmesh.ops.create_grid(gm, x_segments=1, y_segments=1, size=6); gm.to_mesh(ground.data); gm.free(); sc.collection.objects.link(ground)
    ground.data.materials.append(mat('floor', (.05, .055, .07, 1), .5, .2, ao=False))
    for ki, k in enumerate('bgmt'):
        c1, c2, tr, gd = FARBEN[k]
        col = lambda h: hexc(h)
        mix = [(a + b) / 2 for a, b in zip(hexc(c1), hexc(c2))]
        roles = {'dk': mat('dk', (.04, .04, .05, 1), .6, .3), 'pl': mat('pl', (mix[0] * .9, mix[1] * .9, mix[2] * .9, 1), .42, .5),
                 'trim': mat('trim', col(tr), .3, .85), 'gold': mat('gold', col('#ffcf52') if k in 'mt' else col(tr), .24, .9),
                 'F': mat('F', (mix[0], mix[1], mix[2], 1), .42, .5), 'S': mat('S', (mix[0], mix[1], mix[2], 1), .42, .5), 'T': mat('T', (mix[0], mix[1], mix[2], 1), .42, .5),
                 'lock': mat('lock', (1, .7, .2, 1), .3, 0, emit=(1, .6, .1, 1), ao=False)}
        grp = bpy.data.objects.new('k' + k, None); sc.collection.objects.link(grp)
        grp.rotation_euler = (math.pi / 2, 0, 0); grp.location = (ki * 1.05 - 1.6, 0, 0); grp.scale = (1,) * 3
        s = {'b': 1, 'g': 1.1, 'm': 1.2, 't': 1.3}[k]; grp.scale = (s, s, s)
        for name in out['k'][k]:
            for d in out['g'][name]:
                def dq(f, fmt, n): return struct.unpack('<%d%s' % (n, fmt), base64.b64decode(d[f]))
                nv = d['n']; P = dq('p', 'h', nv * 3); Nn = dq('m', 'b', nv * 3); A = dq('a', 'B', nv); I = dq('i', 'H', len(base64.b64decode(d['i'])) // 2)
                me = bpy.data.meshes.new('m')
                off = Vector(out['hinge']) if d['l'] else Vector((0, 0, 0))
                vs = [Vector((P[3 * i] * Q, P[3 * i + 1] * Q, P[3 * i + 2] * Q)) + off for i in range(nv)]
                me.from_pydata(vs, [], [tuple(I[j:j + 3]) for j in range(0, len(I), 3)]); me.update()
                me.normals_split_custom_set_from_vertices([Vector((Nn[3 * i], Nn[3 * i + 1], Nn[3 * i + 2])).normalized() for i in range(nv)])
                ca = me.color_attributes.new('ao', 'FLOAT_COLOR', 'POINT')
                for i in range(nv): ca.data[i].color = (A[i] / 255,) * 3 + (1,)
                me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
                ob = bpy.data.objects.new('p', me); sc.collection.objects.link(ob); ob.parent = grp
                me.materials.append(roles[d['r']])
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
    cam.location = (.9, -4.6, 1.7); cam.rotation_euler = (math.radians(74), 0, math.radians(9)); cam.data.lens = 50
    for loc, e, sz in (((2, -3, 4), 700, 3), ((-3, -2, 2.5), 250, 3)):
        l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'AREA')); l.data.energy = e; l.data.size = sz; l.location = loc
        l.rotation_euler = (math.radians(60), 0, math.radians(25)); sc.collection.objects.link(l)
    sc.render.filepath = PREV; bpy.ops.render.render(write_still=True)

if __name__ == '__main__':
    main()
