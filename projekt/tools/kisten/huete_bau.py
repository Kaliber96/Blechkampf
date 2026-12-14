# Baut die Formen der Hüte in Blender und schreibt sie als kleine Datei fürs Spiel (huete.json).
#   blender -b -P huete_bau.py -- <ausgabe.json> [--ids 1-9] [--vorschau ordner]
# Koordinaten wie im Spiel (mkHat): y nach oben, die Vorderseite des Roboters zeigt nach +x, links ist −z, rechts +z; Maße in Metern.
# Jedes Teil liegt im Koordinatensystem seiner Gruppe im Spiel (Lage und Neigung der Gruppe bleiben Sache des Spiels, ebenso Material, Farbe und Animation):
#   h1_bow  Schleife (Knoten, zwei Schlaufen, zwei Bänder)        h2_stem Stiel + Blätter, h2_core Mitte, h2_petA/h2_petB Blütenblätter (rosa/weiß)
#   h3_ear/h3_in Katzenohr + Innenfläche    h5_ear/h5_in Bärenohr + Innenfläche    h4_ear/h4_in Hasenohr + Innenfläche
#   h6_horn  Einhornhorn (gedreht, braucht Bildpunkte)    h7_gold Krone + h7_gem Steine    h8_cone Partyhut (braucht Bildpunkte) + h8_pom Bommel    h9_ring Heiligenschein
# Die Teile tragen KEINE Eckenfarbe: Das Spiel benutzt seine vorhandenen Hut-Materialien.
import bpy, bmesh, math, json, sys, os, base64, struct
from mathutils import Vector, Matrix
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import kisten_bau as K
from kisten_bau import move, rbox, cyl, dome, cone, tube
import w_teile as T
Q = 1.0 / 32767            # Wertebereich ±1 m
PI = math.pi; TAU = 2 * PI

ARGV = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
OUT = ARGV[0] if ARGV and not ARGV[0].startswith('--') else os.path.join(HERE, 'huete.json')
PREV = ARGV[ARGV.index('--vorschau') + 1] if '--vorschau' in ARGV else None
IDS = None
if '--ids' in ARGV:
    a, _, b = ARGV[ARGV.index('--ids') + 1].partition('-'); IDS = set(range(int(a), int(b or a) + 1))

# ---------- Bausteine ----------
def rev(pts, seg=16, sx=1.0, sz=1.0, mod=None, cols=None, uv=False, solid=False):
    """Drehkörper um die y-Achse aus Punkten (r, y); steigt y, zeigt die Fläche nach außen. sx/sz machen ihn elliptisch.
    mod(r, y, th) -> (r, y, th) verformt jeden Punkt (Drehung, Rippen). cols=(k0,k1): nur ein Ausschnitt der Spalten (Aufleger). uv: v = Höhe (oben 1), u = Spalte/seg.
    solid: Normalen nachrechnen (nur für geschlossene Körper)."""
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new('uv') if uv else None
    k0, k1 = cols if cols else (0, seg); nc = k1 - k0; full = cols is None
    ys = [p[1] for p in pts]; y0, y1 = min(ys), max(ys)
    uvf = uv if callable(uv) else (lambda r, y, th: (th / TAU, (y - y0) / (y1 - y0) if y1 > y0 else 0.0))
    rows = []
    for r, y in pts:
        if r < 1e-7:
            v = bm.verts.new((0, y, 0)); rows.append([v] * (nc + 1)); continue
        row = []
        for c in range(nc + 1):
            if full and c == nc: row.append(row[0]); continue
            th = TAU * (k0 + c) / seg; rr, yy, tt = (r, y, th) if not mod else mod(r, y, th)
            row.append(bm.verts.new((rr * math.cos(tt) * sx, yy, rr * math.sin(tt) * sz)))
        rows.append(row)
    for i in range(len(pts) - 1):
        ra, ya = pts[i]; rb, yb = pts[i + 1]
        for c in range(nc):
            ta = TAU * (k0 + c) / seg; tb = TAU * (k0 + c + 1) / seg
            ca = uvf(ra, ya, ta) if uv else (0, 0); cb = uvf(ra, ya, tb) if uv else (0, 0); da = uvf(rb, yb, ta) if uv else (0, 0); db = uvf(rb, yb, tb) if uv else (0, 0)
            cs = [[rows[i][c], ca[0], ca[1]], [rows[i + 1][c], da[0], da[1]], [rows[i + 1][c + 1], db[0], db[1]], [rows[i][c + 1], cb[0], cb[1]]]
            out = []
            for v, u, vv in cs:
                if out and out[-1][0] is v: out[-1][1] = (out[-1][1] + u) / 2; out[-1][2] = (out[-1][2] + vv) / 2
                else: out.append([v, u, vv])
            if len(out) > 1 and out[0][0] is out[-1][0]: out[0][1] = (out[0][1] + out[-1][1]) / 2; out[0][2] = (out[0][2] + out[-1][2]) / 2; out.pop()
            if len(out) < 3: continue
            try: f = bm.faces.new([o[0] for o in out])
            except ValueError: continue
            if uvl:
                for l, o in zip(f.loops, out): l[uvl].uv = (o[1], o[2])
    if solid: bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm

def ball(c, r, seg=10, rings=6, sx=1, sy=1, sz=1):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=r)
    for v in bm.verts: v.co = Vector((v.co.x * sx, v.co.z * sy, v.co.y * sz))     # Pole auf die y-Achse
    bmesh.ops.reverse_faces(bm, faces=bm.faces[:]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return move(bm, c)

def xf(bm, rx=0.0, ry=0.0, rz=0.0, t=(0, 0, 0)):
    """erst um x, y, z drehen (in dieser Reihenfolge), dann verschieben"""
    for ax, a in (('X', rx), ('Y', ry), ('Z', rz)):
        if a: T.rot(bm, ax, a)
    return move(bm, t)

def mirror_z(bm):
    for v in bm.verts: v.co.z = -v.co.z
    bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    return bm

def shear_x(bm, k):
    """Spitze nach vorn (+x) biegen: x += k·y²"""
    for v in bm.verts: v.co.x += k * max(0.0, v.co.y) ** 2
    return bm

def prism(poly, th):
    """Platte aus einem Vieleck (z, y) mit Dicke th in x"""
    bm = bmesh.new()
    f = [bm.verts.new((th / 2, y, z)) for z, y in poly]; b = [bm.verts.new((-th / 2, y, z)) for z, y in poly]
    bm.faces.new(f); bm.faces.new(b[::-1]); n = len(poly)
    for i in range(n): bm.faces.new((f[i], f[(i + 1) % n], b[(i + 1) % n], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm

def lerp_prof(pts, y):
    for (r0, y0), (r1, y1) in zip(pts, pts[1:]):
        if y0 <= y <= y1: return r0 + (r1 - r0) * (y - y0) / (y1 - y0) if y1 > y0 else r0
    return pts[-1][0]

def decal(prof, ys, seg, half, sx, bump, y_edge=None, lift=.0016):
    """Aufleger auf der Vorderseite (+x) eines Drehkörpers: gleiche Form, Spalten ±half, in der Mitte um 'bump' (Anteil des Radius) erhöht,
    an den Rändern bündig. Höhen ys (aufsteigend). Zeigt nach außen."""
    pts = [(lerp_prof(prof, y), y) for y in ys]; y0, y1 = ys[0], ys[-1]
    def mod(r, y, th):
        w = math.sin(PI * (y - y0) / (y1 - y0)) if y1 > y0 else 1.0
        a = th if th <= PI else th - TAU
        return r * (1 + bump * math.cos(a / (half * TAU / seg) * PI / 2) * w) + lift, y, th    # lift: auch am Rand ein Stück über der Fläche, sonst flackert die Kante
    return rev(pts, seg, sx=sx, mod=mod, cols=(-half, half))

# ---------- Teile ----------
def h1_bow():
    P = []
    zs = [(0, .016), (.011, .018), (.017, .03), (.027, .052), (.039, .074), (.049, .09), (.052, .098), (.046, .105), (.03, .11), (.011, .112), (0, .113)]
    w = rev([(a, z) for a, z in zs], 16, sx=.42, solid=True)
    xf(w, PI / 2, 0, 0)                       # Achse y -> z
    P.append(w); P.append(mirror_z(xf(rev([(a, z) for a, z in zs], 16, sx=.42, solid=True), PI / 2, 0, 0)))
    P.append(ball((0, 0, 0), .029, 12, 8, 1.0, .95, 1.15))
    for sd in (-1, 1):                         # Bänder mit V-Kerbe
        t = prism([(-.012, 0), (.012, 0), (.021, -.074), (0, -.061), (-.021, -.074)], .008)
        xf(t, -sd * .32, 0, 0, (-.004, -.013, sd * .006)); P.append(t)
    return P

def h2_stem():
    P = [tube([Vector((0, -.005, 0)), Vector((.004, .03, 0)), Vector((.002, .062, 0)), Vector((0, .092, 0))], .0065, 6)]
    for sd in (-1, 1):                          # zwei Blätter
        lf = ball((0, 0, 0), 1.0, 10, 6, .008, .0028, .021)
        xf(lf, sd * .6, 0, 0, (.002, .032, sd * .02)); P.append(lf)
    return P

def h2_core():
    return [rev([(0, -.012), (.012, -.011), (.021, -.008), (.026, -.002), (.026, .004), (.02, .011), (.012, .016), (0, .018)], 14, solid=True)]

def petal(a, tilt=.12):
    L = .052
    pr = [(.0, 0), (.004, .0), (.011, .006), (.019, .016), (.026, .03), (.027, .04), (.021, .048), (.01, .0515), (0, L)]
    b = rev(pr, 10, sx=.3, solid=True)
    xf(b, 0, 0, -PI / 2)                        # Achse y -> x
    xf(b, 0, 0, tilt, (.018, 0, 0))
    return xf(b, 0, -a, 0)

def h2_pet(par):
    return [petal(i / 6 * TAU) for i in range(6) if i % 2 == par]

def ear_cat():
    prof = [(0, -.005), (.056, -.005), (.053, .02), (.042, .052), (.026, .082), (.01, .1), (0, .107)]
    o = rev(prof, 16, sx=.5, solid=True); shear_x(o, 1.4)
    i = decal(prof, [.012, .03, .05, .07, .09], 16, 3, .5, .17); shear_x(i, 1.4)
    return [o], [i]

def h3_ear(): return ear_cat()[0]
def h3_in(): return ear_cat()[1]

def h4_prof(): return [(0, 0), (.012, .004), (.024, .018), (.034, .045), (.04, .08), (.04, .12), (.036, .16), (.026, .2), (.012, .228), (0, .24)]
def h4_ear(): return [rev(h4_prof(), 16, sx=.5, solid=True)]
def h4_in(): return [decal(h4_prof(), [.03, .045, .08, .12, .16, .2, .215], 16, 3, .5, .2)]

def h5_ear():
    pr = [(0, -.03), (.02, -.0295), (.036, -.025), (.046, -.016), (.05, -.004), (.05, .006), (.045, .016), (.036, .02), (0, .02)]
    return [xf(rev(pr, 18, solid=True), 0, 0, -PI / 2, (0, .02, 0))]
def h5_in():
    pr = [(0, .0255), (.011, .0252), (.02, .0235), (.026, .02), (.028, .017), (0, .016)]
    return [xf(rev(pr, 14, solid=True), 0, 0, -PI / 2, (0, .02, 0))]

def h6_horn():
    H = .2
    base = [(0, -.1), (.037, -.1), (.04, -.093), (.037, -.086)]
    n = 12; cone_ = [(.03 * (1 - t / n) ** .95, -.082 + .182 * t / n) for t in range(n + 1)]
    pts = base + cone_
    tw = lambda y: 2 * TAU * (y + .082) / .182
    def mod(r, y, th):
        if y < -.083: return r, y, th
        t = (y + .082) / .182
        return r * (1 + .17 * math.cos(3 * th) * (1 - t * .6)), y, th + tw(y)
    return [rev(pts, 24, mod=mod, uv=True, solid=True)]

def h7_gold():
    P = []
    prof = [(.122, 0), (.125, .004), (.125, .012), (.121, .016), (.121, .054), (.125, .058), (.125, .068), (.121, .071), (.115, .071), (.115, 0), (.122, 0)]
    P.append(rev(prof, 28, solid=True))
    for i in range(6):                           # Zacken mit Kugel an der Spitze
        a = i / 6 * TAU
        pk = rev([(0, 0), (.028, 0), (.027, .01), (.019, .034), (.01, .053), (.0, .058)], 8, solid=True)
        P.append(xf(pk, 0, 0, 0, (math.cos(a) * .12, .068, math.sin(a) * .12)))
        P.append(ball((math.cos(a) * .12, .131, math.sin(a) * .12), .0105, 8, 5))
    for i in range(6):                           # Perlen zwischen den Zacken
        a = (i + .5) / 6 * TAU
        P.append(ball((math.cos(a) * .124, .04, math.sin(a) * .124), .007, 6, 4))
    return P

def h7_gem():
    P = []
    for i in range(3):
        a = i / 3 * TAU
        g = rev([(0, -.003), (.0115, .0), (.0115, .003), (.007, .0105), (0, .0135)], 6, sx=1, sz=1.15, solid=True)
        xf(g, 0, 0, -PI / 2); move(g, (.117, 0, 0)); xf(g, 0, -a, 0, (0, .04, 0)); P.append(g)
    return P

def h8_cone():
    n = 14; pr = [(0, -.13), (.098, -.13), (.104, -.126), (.104, -.118), (.1, -.113)]
    pr += [(.1 * (1 - t / n) ** 1.12, -.113 + .243 * t / n) for t in range(1, n + 1)]
    return [rev(pr, 24, uv=True, solid=True)]

def h8_pom():
    bm = ball((0, 0, 0), .033, 16, 10)
    for v in bm.verts:
        h = (math.sin(v.co.x * 400) + math.cos(v.co.y * 330 + 1) + math.sin(v.co.z * 370 + 2)) / 3
        v.co *= 1 + .1 * h
    return [bm]

def h9_ring():
    n = 72; pts = []
    for k in range(n):
        a = TAU * k / n
        pts.append(Vector((.13 * math.cos(a), .13 * math.sin(a), 0.0)))
    bm = tube(pts, .0145, 12, closed=True)
    for v in bm.verts: v.co.z *= .78          # leicht abgeflachter Querschnitt: breiter Reif statt dünner Schlauch
    return [bm]


def taper(pts, rs, n=8, caps=(True, True)):
    """Rohr entlang eines Linienzugs mit Halbmesser je Punkt (rs)"""
    bm = bmesh.new(); rings = []; m = len(pts)
    for i, p in enumerate(pts):
        a = pts[i - 1] if i > 0 else p; b = pts[i + 1] if i < m - 1 else p
        t = (b - a).normalized(); ref = Vector((0, 0, 1)) if abs(t.z) < .9 else Vector((1, 0, 0))
        u = t.cross(ref).normalized(); w = t.cross(u).normalized()
        rings.append([bm.verts.new(p + (u * math.cos(k / n * TAU) + w * math.sin(k / n * TAU)) * max(rs[i], .0004)) for k in range(n)])
    for i in range(m - 1):
        A, B = rings[i], rings[i + 1]
        for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    if caps[0]: bm.faces.new(rings[0][::-1])
    if caps[1]: bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm

def plate_y(poly, th):
    """Platte aus einem Vieleck (x, z) mit Dicke th in y"""
    bm = bmesh.new()
    f = [bm.verts.new((x, th / 2, z)) for x, z in poly]; b = [bm.verts.new((x, -th / 2, z)) for x, z in poly]
    bm.faces.new(f); bm.faces.new(b[::-1]); n = len(poly)
    for i in range(n): bm.faces.new((f[i], f[(i + 1) % n], b[(i + 1) % n], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm

def near_seam(th, n):
    """Winkelabstand zum nächsten von n gleichmäßig verteilten Nähten"""
    st = TAU / n; d = (th % st); return min(d, st - d)

# ---------- Hüte 10–18 ----------
def h10_cap():
    P = []
    pts = [(.126, -.02), (.126, -.012)] + [(.12 * math.cos(PI / 2 * i / 12), -.02 + .12 * math.sin(PI / 2 * i / 12)) for i in range(0, 13)]
    pts[-1] = (0, pts[-1][1])
    def mod(r, y, th):
        g = math.exp(-(near_seam(th, 6) / .09) ** 2); return r * (1 - .028 * g * min(1, r / .05)), y, th
    P.append(rev(pts, 48, mod=mod, solid=True))
    P.append(ball((0, .1, 0), .017, 10, 6, 1, .75, 1))
    return P

def h10_stem():
    return [rev([(0, .076), (.016, .076), (.017, .084), (.009, .088), (.0075, .15), (.012, .154), (.012, .162), (0, .165)], 12, solid=True)]

def h10_prop():
    P = [rev([(0, -.012), (.02, -.012), (.023, .0), (.02, .012), (.009, .02), (0, .024)], 14, solid=True)]
    for k in range(4):
        bl = plate_y([(.014, -.011), (.05, -.019), (.11, -.018), (.146, -.008), (.152, 0), (.146, .008), (.11, .018), (.05, .019), (.014, .011)], .005)
        xf(bl, .21, 0, 0); xf(bl, 0, -k * PI / 2, 0, (0, .004, 0)); P.append(bl)
    return P

def h11_hat():
    pts = [(0, -.0075), (.15, -.0075), (.166, -.004), (.172, .003), (.168, .0085), (.15, .0075), (.116, .0075), (.112, .012), (.108, .06), (.106, .12), (.105, .165), (.1, .174), (.09, .178), (.05, .178), (0, .178)]
    return [rev(pts, 40, solid=True)]

def h11_band():
    P = [rev([(.107, .009), (.1175, .009), (.1175, .041), (.107, .041), (.107, .009)], 40, solid=True)]
    P.append(rbox((.1195, .025, 0), (.008, .026, .034), .0025, 1))
    return P

def h12_chef():
    P = []
    def mod(r, y, th): return r * (1 + .03 * math.cos(16 * th) * min(1, max(0, (.125 - y) / .05))), y, th
    P.append(rev([(0, 0), (.101, 0), (.102, .004), (.1, .008), (.099, .02), (.102, .08), (.106, .118), (.1, .126), (0, .126)], 48, mod=mod, solid=True))
    for i in range(5):
        a = i / 5 * TAU
        P.append(ball((math.cos(a) * .06, .15, math.sin(a) * .06), .065, 12, 7, 1, .95, 1))
    P.append(ball((0, .18, 0), .07, 12, 7, 1, 1, 1))
    return P

def h13_hat():
    P = []
    def mod(r, y, th):
        if y < .014 and r > .11:                          # Krempe: seitlich hoch, vorn und hinten leicht herunter
            f = (r - .11) / .13
            return r, y + f * (.038 * math.sin(th) ** 2 - .01 * math.cos(th) ** 2), th
        if y > .149 and r < .075:                         # Delle oben, längs
            return r, y - .024 * math.exp(-((r * math.sin(th)) / .033) ** 2), th
        return r, y, th
    # Krempe mit mehreren Ringen (sonst wird die Biegung eckig), Delle oben mit feinen Ringen zur Mitte
    pts = [(0, 0), (.1, 0), (.13, 0), (.16, 0), (.19, 0), (.215, 0), (.232, .001), (.241, .006), (.238, .013), (.215, .013), (.19, .013), (.16, .013), (.13, .013), (.12, .013),
           (.115, .02), (.108, .06), (.098, .11), (.09, .14), (.08, .152), (.07, .153), (.055, .153), (.04, .153), (.025, .153), (.012, .153), (0, .153)]
    bm = rev(pts, 48, sz=.85, mod=mod, solid=True)
    for v in bm.verts:                                    # rev verformt den Mittelpunkt oben nicht – die Delle reicht bis dorthin
        if abs(v.co.x) < 1e-6 and abs(v.co.z) < 1e-6 and v.co.y > .15: v.co.y -= .024
    return [bm]

def h13_band():
    return [rev([(.108, .0225), (.1175, .0225), (.1175, .0475), (.108, .0475), (.108, .0225)], 40, solid=True)]

def spike(h):
    pts = [(0, -h / 2), (.033, -h / 2), (.031, -h / 2 + .012), (.025, -h / 2 + .4 * h), (.014, -h / 2 + .75 * h), (0, h / 2)]
    return [rev(pts, 10, solid=True)]

def h14_spike0(): return spike(.12)
def h14_spike1(): return spike(.16)

def h15_helm():
    P = []
    pts = [(.147, -.03), (.147, -.016), (.142, -.012)] + [(.14 * math.cos(PI / 2 * i / 12), -.03 + .14 * math.sin(PI / 2 * i / 12)) for i in range(1, 13)]
    pts[-1] = (0, pts[-1][1])
    P.append(rev(pts, 32, solid=True))
    arc = [Vector((.146 * math.cos(PI * i / 16), -.03 + .146 * math.sin(PI * i / 16), 0)) for i in range(17)]     # Kamm über die Mitte (von vorn nach hinten)
    P.append(taper(arc, [.0085] * 17, 6))
    for i in range(8):
        a = i / 8 * TAU
        P.append(ball((math.cos(a) * .148, -.022, math.sin(a) * .148), .0085, 6, 4))
    return P

def h15_rim():
    n = 48; pts = [Vector((math.cos(TAU * k / n) * .14, -.025, math.sin(TAU * k / n) * .14)) for k in range(n)]
    P = [tube(pts, .0145, 8, closed=True)]
    for i in range(8):
        a = (i + .5) / 8 * TAU
        P.append(ball((math.cos(a) * .152, -.025, math.sin(a) * .152), .0085, 6, 4))
    return P

def horn():
    pts = [Vector((0, y, z)) for y, z in ((-.004, -.002), (.012, .014), (.03, .034), (.048, .052), (.066, .066), (.088, .077), (.114, .088))]
    rs = [.036, .034, .03, .024, .017, .01, .0035]
    return taper(pts, rs, 10)

def h15_hornR(): return [horn()]
def h15_hornL(): return [mirror_z(horn())]

def h16_brim():
    R = .22
    def mod(r, y, th): return r, y + .008 * math.sin(3 * th) * (r / R) ** 2, th
    pts = [(0, -.0075), (.1, -.0075), (.2, -.0075), (.222, -.004), (.222, .004), (.2, .0075), (.1, .0075), (0, .0075)]
    return [rev(pts, 48, mod=mod, uv=lambda r, y, th: (.5 + r * math.cos(th) / (2 * R), .5 + r * math.sin(th) / (2 * R)), solid=True)]

def h16_cone():
    n = 14; pts = [(0, 0), (.112, 0)] + [(.11 * (1 - t / n) ** 1.05, .32 * t / n) for t in range(1, n + 1)]
    b = rev(pts, 24, uv=True, solid=True)
    for v in b.verts: v.co.x += -.045 * math.sin(PI * max(0, v.co.y) / .32)
    return [b]

def h17_cap():
    R = .16; y0 = -.01
    pts = [(0, y0 - .02), (.06, y0 - .019), (.13, y0 - .01), (.158, y0 - .002)] + [(R * 1.03 * math.cos(PI / 2 * i / 14), y0 + R * math.sin(PI / 2 * i / 14)) for i in range(0, 15)]
    pts[-1] = (0, pts[-1][1])
    yc = y0
    def uv(r, y, th):
        phi = math.atan2(r, max(0.0, y - yc)); return (th / TAU, max(0.0, 1 - phi / (PI / 2)) if y >= yc else 0.0)
    return [rev(pts, 32, uv=uv, solid=True)]

def band_yz(pts, rs, n=10, sx=1.0):
    """Rohr entlang eines Bogens in der y-z-Ebene; der Querschnitt hat eine feste Lage (x bleibt x), darum verdreht sich nichts. sx: Breite in x"""
    bm = bmesh.new(); rings = []; m = len(pts)
    for i, p in enumerate(pts):
        a = pts[i - 1] if i > 0 else p; b = pts[i + 1] if i < m - 1 else p
        t = (b - a).normalized(); u = Vector((1, 0, 0)); w = t.cross(u).normalized()
        rings.append([bm.verts.new(p + u * math.cos(k / n * TAU) * rs[i] * sx + w * math.sin(k / n * TAU) * rs[i]) for k in range(n)])
    for i in range(m - 1):
        A, B = rings[i], rings[i + 1]
        for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm

def h18_arc(a): return Vector((0, -.06 + .16 * math.sin(a), .16 * math.cos(a)))

def h18_band():
    # Bügel als ein glattes, flaches Rohr (oben etwas dicker: Polster), dazu je Seite ein Schieber als kurze, dickere Hülse über der Muschel
    n = 40
    P = [band_yz([h18_arc(PI * i / n) for i in range(n + 1)], [.0115 + .0045 * math.sin(PI * i / n) ** 6 for i in range(n + 1)], 10, 2.2)]
    for a0 in (PI * .085, PI * (1 - .085 - .09)):
        P.append(band_yz([h18_arc(a0 + PI * .09 * k / 4) for k in range(5)], [.0152] * 5, 10, 1.95))
    return P

def h18_cup():
    pts = [(0, -.0155), (.02, -.0155), (.03, -.0155), (.036, -.017), (.04, -.02), (.052, -.018), (.058, -.012), (.058, .012), (.052, .018), (.04, .02), (.036, .017), (.03, .0155), (.02, .0155), (0, .0155)]
    return [rev(pts, 24, solid=True)]

def h18_pad():
    # äußerer Deckel der Muschel: volle Scheibe mit gerundetem Rand
    return [rev([(0, -.0105), (.044, -.0105), (.055, -.0085), (.061, -.003), (.061, .003), (.055, .0085), (.044, .0105), (0, .0105)], 28, solid=True)]

# ---------- Hüte 19–27 ----------
def plate_z(poly, th):
    """Platte aus einem Vieleck (x, y) mit Dicke th in z"""
    bm = bmesh.new()
    f = [bm.verts.new((x, y, th / 2)) for x, y in poly]; b = [bm.verts.new((x, y, -th / 2)) for x, y in poly]
    bm.faces.new(f[::-1]); bm.faces.new(b); n = len(poly)
    for i in range(n): bm.faces.new((f[(i + 1) % n], f[i], b[i], b[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm

def fluff(bm, amp, k=(400, 330, 370)):
    for v in bm.verts:
        h = (math.sin(v.co.x * k[0]) + math.cos(v.co.y * k[1] + 1) + math.sin(v.co.z * k[2] + 2)) / 3
        v.co *= 1 + amp * h
    return bm

def torus_rev(R, rho, seg=36, tseg=10, mod=None, y=0.0):
    """Ring um die y-Achse (Mittellinie R, Querschnitt rho), optional mit Rippen: mod(th) -> Faktor des Querschnitts"""
    pts = [(R + rho * math.cos(-PI / 2 + TAU * i / tseg), y + rho * math.sin(-PI / 2 + TAU * i / tseg)) for i in range(tseg + 1)]
    pts = [(R + rho * math.cos(PI + TAU * i / tseg), y + rho * math.sin(PI + TAU * i / tseg)) for i in range(tseg + 1)]
    def m(r, yy, th):
        f = mod(th) if mod else 1.0
        return R + (r - R) * f, y + (yy - y) * f, th
    return rev(pts, seg, mod=m, solid=True)

def h19_horn():
    pts = []; rs = []; n = 8
    for i in range(n + 1):
        t = i / n; pts.append(Vector((-.022 * t * t, -.06 + .12 * t, 0))); rs.append(.034 * (1 - t) ** .9 + .003)
    return [taper(pts, rs, 12)]

def h20_band():
    P = [rev([(.12, 0), (.1275, .0), (.13, .006), (.1265, .011), (.1265, .039), (.13, .044), (.1275, .05), (.12, .05), (.12, 0)], 32, solid=True)]
    for i in range(7): P.append(ball((math.cos(i / 7 * TAU) * .1285, .025, math.sin(i / 7 * TAU) * .1285), .0085, 6, 4))
    return P

def h20_flame():
    pts = [(0, -.05), (.027, -.05), (.027, -.04), (.022, -.016), (.0145, .014), (.007, .036), (0, .05)]
    b = rev(pts, 8, solid=True)
    for v in b.verts:
        t = (v.co.y + .05) / .1; v.co.x += .011 * math.sin(PI * 1.4 * t) * t; v.co.z *= 1 + .5 * t * (1 - t) * math.cos(v.co.y * 90)
    return [b]

def h21_band():
    def mod(r, y, th): return r * (1 + .012 * math.cos(9 * th) * (1 if th >= 0 else 1)), y, th
    P = [rev([(.159, -.0725), (.1665, -.0725), (.1675, -.05), (.1665, -.0275), (.159, -.0275), (.159, -.0725)], 40, mod=mod, solid=True)]
    P.append(ball((-.167, -.05, 0), .03, 10, 7, .9, 1.0, 1.15))
    return P

def h21_tail():
    poly = [(0, .0175), (-.05, .0185), (-.1, .0165), (-.162, .02), (-.147, .0), (-.162, -.02), (-.1, -.0165), (-.05, -.0185), (0, -.0175)]
    b = plate_z(poly, .007)
    for v in b.verts: v.co.z += .01 * math.sin(-v.co.x * 38)
    return [b]

def h22_brim():
    # Fellrand: Ring wie torus_rev, die Beulen laufen glatt um den Querschnitt (ganze Vielfache von th und ph, darum ohne Naht)
    R, rho, y0, ts = .11, .03, -.005, 14
    pts = [(R + rho * math.cos(PI + TAU * i / ts), y0 + rho * math.sin(PI + TAU * i / ts)) for i in range(ts + 1)]
    def m(r, y, th):
        dr, dy = r - R, y - y0; ph = math.atan2(dy, dr)
        f = 1 + .09 * math.sin(9 * th + 2 * ph) + .05 * math.sin(14 * th - 3 * ph + 1)
        return R + dr * f, y0 + dy * f, th
    return [rev(pts, 64, mod=m, solid=True)]

def h22_cone():
    # unten ein kurzer Rand bis y -.035 im Fell, damit beim Kippen der Spitze kein Spalt über dem Fellrand aufgeht
    pts = [(0, -.035), (.108, -.035), (.111, -.01)] + [(.11 * (1 - t / 14) ** 1.1, -.01 + .24 * t / 14) for t in range(1, 15)]
    def mod(r, y, th): return r * (1 + .045 * math.cos(5 * th + 6 * y) * min(1, max(0, y + .01) / .05)), y, th
    b = rev(pts, 24, mod=mod, solid=True)
    for v in b.verts: v.co.x -= .03 * (max(0, v.co.y) / .23) ** 2
    return [b]

def h22_pom():
    bm = ball((0, 0, 0), .035, 16, 10)                       # Beulen um den eigenen Mittelpunkt (wie beim Partyhut), dann an die Spitze
    for v in bm.verts:
        n = v.co.normalized(); v.co *= 1 + .08 * (math.sin(6 * n.x) + math.sin(6 * n.y + 1) + math.sin(6 * n.z + 2)) / 3
    return [move(bm, (-.033, .238, 0))]

def h23_hat():
    P = []
    def mod(r, y, th): return r, y + .05 * (r / .22) ** 3 * math.sin(th) ** 2, th
    P.append(rev([(0, 0), (.1, 0), (.2, 0), (.22, .002), (.222, .01), (.2, .02), (.1, .02), (.0, .02)], 48, sx=.55, mod=mod, solid=True))
    dm = [(.13 * math.cos(PI / 2 * i / 10), .01 + .13 * math.sin(PI / 2 * i / 10)) for i in range(11)]; dm[-1] = (0, dm[-1][1])
    P.append(rev(dm, 28, sx=.9, sz=1.25, solid=True))
    return P

def h23_trim():
    # Goldborte auf der Kuppel (Halbachsen y .13, z .1625 ab y .01), Mitte 3,5 mm außerhalb der Fläche – so steckt sie nicht im Hut
    pts = []
    for i in range(25):                                    # beginnt und endet in der seitlich hochgebogenen Krempe (nicht darunter)
        t = .217 + (PI - .434) * i / 24; n = Vector((0, math.sin(t) / .13, math.cos(t) / .1625)).normalized()
        pts.append(Vector((0, .01 + .13 * math.sin(t), .1625 * math.cos(t))) + n * .0035)
    return [band_yz(pts, [.0105] * 25, 8)]                  # feste Lage des Querschnitts: taper kippt oben den Rahmen (gab Zacken)

def h23_skull():
    P = []
    sk = ball((.12, .062, 0), .022, 12, 8, .95, 1.05, 1.0)
    for v in sk.verts:                                     # Augenhöhlen und Nase eindrücken
        for ez in (-.0085, .0085):
            d = math.hypot(v.co.y - .068, v.co.z - ez)
            if v.co.x > .122 and d < .0085: v.co.x -= .004 * (1 - d / .0085)
    P.append(sk); P.append(rbox((.128, .0405, 0), (.02, .012, .02), .003, 1))
    for sg in (-1, 1):
        b = bmesh.new(); bmesh.ops.create_cone(b, cap_ends=True, cap_tris=False, segments=8, radius1=.0045, radius2=.0045, depth=.052)
        bmesh.ops.rotate(b, cent=(0, 0, 0), matrix=Matrix.Rotation(-PI / 2, 3, 'X'), verts=b.verts)
        for e in (-.026, .026):
            for dz in (-.005, .005): b2 = ball((0, e, dz), .0065, 6, 4); me = bpy.data.meshes.new('t'); b2.to_mesh(me); b.from_mesh(me); bpy.data.meshes.remove(me); b2.free()
        P.append(xf(b, sg * .8, 0, 0, (.13, .06, 0)))
    return P

def h24_dome():
    pts = [(.3 * math.sin(math.radians(111.6) * (1 - i / 20)), -.2 + .3 * math.cos(math.radians(111.6) * (1 - i / 20))) for i in range(21)]
    pts[-1] = (0, pts[-1][1])
    return [rev(pts, 36, solid=False)]

def h24_rim():
    P = [torus_rev(.245, .022, 36, 10, None, -.13)]
    for i in range(8): P.append(ball((math.cos(i / 8 * TAU) * .262, -.13, math.sin(i / 8 * TAU) * .262), .012, 6, 4))
    return P

def h24_ant():
    return [rev([(0, .08), (.016, .08), (.016, .092), (.009, .097), (.006, .1), (.006, .172), (.011, .176), (.0125, .183), (0, .183)], 10, solid=True)]

def h24_bulb():
    return [ball((0, 0, 0), .018, 10, 7)]

def h25_ring():
    P = [torus_rev(.17, .014, 48, 8, lambda th: 1 + .28 * max(0, math.cos(12 * th)) ** 2)]
    for i in range(4):
        a = i / 4 * TAU
        P.append(ball((math.cos(a) * .17, 0, math.sin(a) * .17), .021, 10, 7))
    return P

def h26_dark():
    P = [rev([(.152, -.015), (.162, -.015), (.162, .035), (.152, .035), (.152, -.015)], 32, solid=True)]
    for i in range(8):
        a = i / 8 * TAU; h = .11 if i % 2 else .17
        pk = rev([(0, 0), (.03, 0), (.027, .012), (.017, h * .45), (.008, h * .8), (0, h)], 8, solid=True)
        P.append(move(pk, (math.cos(a) * .14, .03, math.sin(a) * .14)))
    for i in range(16): P.append(ball((math.cos(i / 16 * TAU) * .1625, .01, math.sin(i / 16 * TAU) * .1625), .007, 6, 4))
    return P

def h26_hot():
    return [ball((math.cos(i / 8 * TAU) * .14, .03 + (.11 if i % 2 else .17), math.sin(i / 8 * TAU) * .14), .012, 8, 5) for i in range(8)]

def h27_body():
    P = []
    pr = [(0, .02), (.036, .02), (.047, .028), (.05, .04), (.05, .084), (.0475, .088), (.05, .092), (.05, .168), (.0475, .172), (.05, .176), (.05, .22), (0, .22)]
    P.append(rev(pr, 20, solid=True))
    w = torus_rev(.024, .005, 16, 6, None, 0); xf(w, PI / 2, 0, 0, (0, .15, .046)); P.append(w)
    return P

def h27_red():
    P = [rev([(0, .22), (.051, .22), (.047, .24), (.036, .266), (.018, .295), (0, .312)], 20, solid=True)]
    P.append(rev([(.022, -.004), (.034, .0), (.036, .02), (.02, .02), (.022, -.004)], 12, solid=True))
    for k in range(3):
        a = k / 3 * TAU
        f = plate_z([(.046, .085), (.046, .01), (.09, -.025), (.088, .012)], .007)
        xf(f, 0, -a, 0, (0, 0, 0)); P.append(f)
    return P

def h27_glass():
    g = rev([(0, .0), (.019, .0), (.0195, .004), (.014, .01), (0, .0125)], 14, solid=True)
    return [xf(g, PI / 2, 0, 0, (0, .15, .047))]

def h27_flame():
    pts = [(0, -.06), (.035, -.06), (.03, -.04), (.021, -.005), (.011, .03), (0, .06)]
    return [rev(pts, 10, solid=True)]

PARTS = {'h1_bow': (1, h1_bow, False), 'h2_stem': (2, h2_stem, False), 'h2_core': (2, h2_core, False),
         'h2_petA': (2, lambda: h2_pet(1), False), 'h2_petB': (2, lambda: h2_pet(0), False),
         'h3_ear': (3, h3_ear, False), 'h3_in': (3, h3_in, False), 'h4_ear': (4, h4_ear, False), 'h4_in': (4, h4_in, False),
         'h5_ear': (5, h5_ear, False), 'h5_in': (5, h5_in, False), 'h6_horn': (6, h6_horn, True),
         'h7_gold': (7, h7_gold, False), 'h7_gem': (7, h7_gem, False), 'h8_cone': (8, h8_cone, True), 'h8_pom': (8, h8_pom, False), 'h9_ring': (9, h9_ring, False),
         'h10_cap': (10, h10_cap, False), 'h10_stem': (10, h10_stem, False), 'h10_prop': (10, h10_prop, False),
         'h11_hat': (11, h11_hat, False), 'h11_band': (11, h11_band, False), 'h12_chef': (12, h12_chef, False),
         'h13_hat': (13, h13_hat, False), 'h13_band': (13, h13_band, False), 'h14_spike0': (14, h14_spike0, False), 'h14_spike1': (14, h14_spike1, False),
         'h15_helm': (15, h15_helm, False), 'h15_rim': (15, h15_rim, False), 'h15_hornR': (15, h15_hornR, False), 'h15_hornL': (15, h15_hornL, False),
         'h16_brim': (16, h16_brim, True), 'h16_cone': (16, h16_cone, True), 'h17_cap': (17, h17_cap, True),
         'h18_band': (18, h18_band, False), 'h18_cup': (18, h18_cup, False), 'h18_pad': (18, h18_pad, False),
         'h19_horn': (19, h19_horn, False), 'h20_band': (20, h20_band, False), 'h20_flame': (20, h20_flame, False),
         'h21_band': (21, h21_band, False), 'h21_tail': (21, h21_tail, False), 'h22_brim': (22, h22_brim, False), 'h22_cone': (22, h22_cone, False), 'h22_pom': (22, h22_pom, False),
         'h23_hat': (23, h23_hat, False), 'h23_trim': (23, h23_trim, False), 'h23_skull': (23, h23_skull, False),
         'h24_dome': (24, h24_dome, False), 'h24_rim': (24, h24_rim, False), 'h24_ant': (24, h24_ant, False), 'h24_bulb': (24, h24_bulb, False),
         'h25_ring': (25, h25_ring, False), 'h26_dark': (26, h26_dark, False), 'h26_hot': (26, h26_hot, False),
         'h27_body': (27, h27_body, False), 'h27_red': (27, h27_red, False), 'h27_glass': (27, h27_glass, False), 'h27_flame': (27, h27_flame, False)}

# Vorschau: Lage der Teile im Spiel (Gruppe -> Teil), Farbe (hex), Leuchten, Metall. Der Hut sitzt bei (0, .5, 0) auf dem Roboter.
def E(sd): return [((-.02, -.03, sd * .13), (sd * .4, 0, 0))]
PLACE = {
    'h1_bow': [('#ff7fb6', 0, 0, [((-.02, 0, .1), (.5, 0, 0))])],
    'h2_stem': [('#4fbf4a', 0, 0, [((0, 0, 0), (0, 0, 0))])],
    'h2_core': [('#ffd23a', 0, 0, [((0, .1, 0), (0, 0, 1.2))])],
    'h2_petA': [('#ff7fb6', 0, 0, [((0, .1, 0), (0, 0, 1.2))])], 'h2_petB': [('#fbfbf6', 0, 0, [((0, .1, 0), (0, 0, 1.2))])],
    'h3_ear': [('#cfa24a', 0, 0, E(-1)), ('#cfa24a', 0, 0, E(1))], 'h3_in': [('#ff7fb6', 0, 0, E(-1)), ('#ff7fb6', 0, 0, E(1))],
    'h4_ear': [('#fbfbf6', 0, 0, [((-.03, 0, -.06), (0, 0, 0))]), ('#fbfbf6', 0, 0, [((-.03, 0, .06), (0, 0, 0))])],
    'h4_in': [('#ff7fb6', 0, 0, [((-.03, 0, -.06), (0, 0, 0))]), ('#ff7fb6', 0, 0, [((-.03, 0, .06), (0, 0, 0))])],
    'h5_ear': [('#9b6a45', 0, 0, E(-1)), ('#9b6a45', 0, 0, E(1))], 'h5_in': [('#e8b48a', 0, 0, E(-1)), ('#e8b48a', 0, 0, E(1))],
    'h6_horn': [('#e9b7ff', 0, 0, [((.05, .09, 0), (0, 0, -.35))])],
    'h7_gold': [('#ffcf4a', 0, 1, [((0, 0, 0), (0, 0, 0))])], 'h7_gem': [('#ff3d6a', 1, 0, [((0, 0, 0), (0, 0, 0))])],
    'h8_cone': [('#3aa0ff', 0, 0, [((0, .12, 0), (0, 0, .15))])], 'h8_pom': [('#ff8a1a', 0, 0, [((-.02, .26, 0), (0, 0, 0))])],
    'h9_ring': [('#ffe27a', 1, 0, [((0, .17, 0), (PI / 2, 0, 0))])],
    'h10_cap': [('#3a8dff', 0, 0, [((0, 0, 0), (0, 0, 0))])], 'h10_stem': [('#1b1e26', 0, 0, [((0, 0, 0), (0, 0, 0))])], 'h10_prop': [('#fbfbf6', 0, 0, [((0, .16, 0), (0, 0, 0))])],
    'h11_hat': [('#15161b', 0, 0, [((0, 0, 0), (0, 0, 0))])], 'h11_band': [('#3a8dff', 0, 0, [((0, 0, 0), (0, 0, 0))])],
    'h12_chef': [('#fbfbf6', 0, 0, [((0, 0, 0), (0, 0, 0))])],
    'h13_hat': [('#7a4a26', 0, 0, [((0, 0, 0), (0, 0, 0))])], 'h13_band': [('#1b1e26', 0, 0, [((0, 0, 0), (0, 0, 0))])],
    'h14_spike0': [('#3a8dff', 0, 0, [((-.1 + i * .05, .05, 0), (0, 0, (i - 2) * .12))]) for i in (0, 2, 4)],
    'h14_spike1': [('#3a8dff', 0, 0, [((-.1 + i * .05, .05, 0), (0, 0, (i - 2) * .12))]) for i in (1, 3)],
    'h15_helm': [('#9aa3b0', 0, 1, [((0, 0, 0), (0, 0, 0))])], 'h15_rim': [('#ffcf4a', 0, 1, [((0, 0, 0), (0, 0, 0))])],
    'h15_hornR': [('#f1e6cc', 0, 0, [((0, .04, .13), (0, 0, 0))])], 'h15_hornL': [('#f1e6cc', 0, 0, [((0, .04, -.13), (0, 0, 0))])],
    'h16_brim': [('#4b2a8a', 0, 0, [((0, 0, 0), (0, 0, 0))])], 'h16_cone': [('#4b2a8a', 0, 0, [((0, 0, 0), (0, 0, 0))])],
    'h17_cap': [('#e8323c', 0, 0, [((0, 0, 0), (0, 0, 0))])],
    'h18_band': [('#22252e', 0, 0, [((0, 0, 0), (0, 0, 0))])], 'h18_cup': [('#3a8dff', 0, 0, [((0, -.06, -.16), (PI / 2, 0, 0))]), ('#3a8dff', 0, 0, [((0, -.06, .16), (PI / 2, 0, 0))])],
    'h18_pad': [('#22252e', 0, 0, [((0, -.06, -.18), (PI / 2, 0, 0))]), ('#22252e', 0, 0, [((0, -.06, .18), (PI / 2, 0, 0))])],
    'h19_horn': [('#d8202e', 0, 0, [((.02, .05, sd * .075), (sd * .45, 0, -.25))]) for sd in (-1, 1)],
    'h20_band': [('#ffcf4a', 0, 1, [((0, 0, 0), (0, 0, 0))])], 'h20_flame': [('#ff7a1a', 1, 0, [((math.cos(i / 7 * TAU) * .12, .1, math.sin(i / 7 * TAU) * .12), (0, 0, 0))]) for i in range(7)],
    'h21_band': [('#d8202e', 0, 0, [((0, 0, 0), (0, 0, 0))])], 'h21_tail': [('#d8202e', 0, 0, [((-.16, -.05, sd * .02), (0, sd * .25, -.5))]) for sd in (-1, 1)],
    'h22_brim': [('#fbfbf6', 0, 0, [((0, 0, 0), (0, 0, 0))])], 'h22_cone': [('#d42a2a', 0, 0, [((0, 0, 0), (0, 0, .35))])], 'h22_pom': [('#fbfbf6', 0, 0, [((0, 0, 0), (0, 0, .35))])],
    'h23_hat': [('#1a1b22', 0, 0, [((0, 0, 0), (0, 0, 0))])], 'h23_trim': [('#ffcf4a', 0, 1, [((0, 0, 0), (0, 0, 0))])], 'h23_skull': [('#fbfbf6', 0, 0, [((0, 0, 0), (0, 0, 0))])],
    'h24_dome': [('#bfe8ff', 0, 0, [((0, 0, 0), (0, 0, 0))])], 'h24_rim': [('#dfe6f0', 0, 1, [((0, 0, 0), (0, 0, 0))])], 'h24_ant': [('#aab2bd', 0, 1, [((.09, 0, 0), (0, 0, 0))])],
    'h24_bulb': [('#ff3a3a', 1, 0, [((.09, .19, 0), (0, 0, 0))])],
    'h25_ring': [('#3dfcff', 1, 0, [((0, .14, 0), (0, 0, 0))])],
    'h26_dark': [('#2a2a32', 0, 1, [((0, 0, 0), (0, 0, 0))])], 'h26_hot': [('#ff3a2a', 1, 0, [((0, 0, 0), (0, 0, 0))])],
    'h27_body': [('#f4f4f4', 0, 0, [((0, .02, 0), (0, 0, -.25))])], 'h27_red': [('#e0322a', 0, 0, [((0, .02, 0), (0, 0, -.25))])],
    'h27_glass': [('#5ad8ff', 1, 0, [((0, .02, 0), (0, 0, -.25))])], 'h27_flame': [('#ffb03a', 1, 0, [((0, .02, 0), (0, 0, -.25)), ((0, -.03, 0), (PI, 0, 0))])]}

def b64(fmt, vals):
    return base64.b64encode(struct.pack('<%d%s' % (len(vals), fmt), *vals)).decode()

DIAG = []
def mesh_out(items, crease=40, uv=False):
    del DIAG[:]
    P, N, U, I = [], [], [], []
    seen = {}
    for k_item, bm0 in enumerate(items):
        bm = bmesh.new()
        me = bpy.data.meshes.new('t'); bm0.to_mesh(me); bm.from_mesh(me); bpy.data.meshes.remove(me)
        uvl = (bm.loops.layers.uv.get('uv') or bm.loops.layers.uv.new('uv')) if uv else None
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bm.verts.ensure_lookup_table(); bm.verts.index_update(); bm.faces.ensure_lookup_table(); bm.normal_update()
        vol = sum(f.verts[0].co.dot(f.verts[1].co.cross(f.verts[2].co)) for f in bm.faces) / 6
        zu = all(len(e.link_faces) == 2 for e in bm.edges)
        DIAG.append((zu, vol, sum(f.normal.x for f in bm.faces) / max(1, len(bm.faces))))
        fn = {f.index: f.normal.copy() for f in bm.faces}; fa = {f.index: f.calc_area() for f in bm.faces}
        cosL = math.cos(math.radians(crease))
        for f in bm.faces:
            tri = []
            for l in f.loops:
                v = l.vert; nn = Vector((0, 0, 0))
                for f2 in v.link_faces:
                    if fn[f.index].dot(fn[f2.index]) > cosL: nn += fn[f2.index] * fa[f2.index]
                nn = nn.normalized() if nn.length > 1e-9 else fn[f.index]
                uu = (l[uvl].uv.x, l[uvl].uv.y) if uvl else (0, 0)
                key = (k_item, v.index, round(nn.x * 60), round(nn.y * 60), round(nn.z * 60), round(uu[0] * 256), round(uu[1] * 256))
                if key not in seen:
                    seen[key] = len(P) // 3
                    P += [round(v.co.x / Q), round(v.co.y / Q), round(v.co.z / Q)]
                    N += [round(nn.x * 127), round(nn.y * 127), round(nn.z * 127)]
                    if uv: U += [round(max(0, min(1, uu[0])) * 65535), round(max(0, min(1, uu[1])) * 65535)]
                tri.append(seen[key])
            I += tri
        bm.free()
    nv = len(P) // 3
    o = {'n': nv, 'p': b64('h', P), 'm': b64('b', N), 'i': b64('H', I)}
    if uv: o['u'] = b64('H', U)
    return o, nv, len(I) // 3, P

CREASE = {'h6_horn': 80, 'h8_pom': 75, 'h22_brim': 75, 'h22_pom': 75, 'h23_skull': 65}     # Kantenwinkel, ab dem eine Kante hart bleibt (sonst 55°)
def export(name):
    hid, fn, uv = PARTS[name]
    items = fn()
    o, nv, nt, P = mesh_out(items, CREASE.get(name, 55), uv)
    neg = sum(1 for zu, vol, nx in DIAG if zu and vol < 0); off = sum(1 for zu, vol, nx in DIAG if not zu)
    if neg: print('  !! %s: %d geschlossene Körper mit negativem Rauminhalt (Flächen zeigen nach innen)' % (name, neg))
    if off: print('  (offen: %d, mittlere Normale x %+.2f)' % (off, sum(nx for zu, vol, nx in DIAG if not zu) / off))
    xs = [P[i] * Q for i in range(0, len(P), 3)]; ys = [P[i] * Q for i in range(1, len(P), 3)]; zs = [P[i] * Q for i in range(2, len(P), 3)]
    print('%-8s Ecken %4d  Dreiecke %4d  x %+.3f..%+.3f  y %+.3f..%+.3f  z %+.3f..%+.3f' % (name, nv, nt, min(xs), max(xs), min(ys), max(ys), min(zs), max(zs)))
    o['tri'] = nt
    return o

# ---------- Vorschau (Cycles): Roboter mit Kugelkörper und Hut ----------
def vorschau(outs, folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.device = 'CPU'; sc.cycles.use_denoising = False
    sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('BL_THREADS', '4'))
    sc.render.resolution_x, sc.render.resolution_y = int(os.environ.get('BL_W', '640')), int(os.environ.get('BL_H', '560'))
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.3, .32, .38, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.0
    def hexc(h): return [pow(int(h[i:i + 2], 16) / 255, 2.2) for i in (1, 3, 5)] + [1]
    def mat(col, emit=False, met=0.0, rough=.45):
        m = bpy.data.materials.new('m'); m.use_nodes = True; bs = m.node_tree.nodes['Principled BSDF']
        bs.inputs['Base Color'].default_value = col; bs.inputs['Metallic'].default_value = met; bs.inputs['Roughness'].default_value = rough
        if emit: bs.inputs['Emission Color'].default_value = col; bs.inputs['Emission Strength'].default_value = 1.5
        m.use_backface_culling = True
        return m
    root = bpy.data.objects.new('r', None); sc.collection.objects.link(root); root.rotation_euler = (PI / 2, 0, 0)
    def eul(rx, ry, rz): return Matrix.Rotation(rx, 4, 'X') @ Matrix.Rotation(ry, 4, 'Y') @ Matrix.Rotation(rz, 4, 'Z')
    # Körper wie im Spiel (Kugel .23, Mitte y .3, in y gestaucht)
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=20, radius=.23)
    for v in bm.verts: v.co = Vector((v.co.x, v.co.z * .93 + .3, v.co.y))
    bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new('k'); bm.to_mesh(me); bm.free(); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    bd = bpy.data.objects.new('body', me); sc.collection.objects.link(bd); bd.parent = root; me.materials.append(mat((.12, .35, .75, 1), False, .15, .3))
    Hs = {}
    for name, d in outs.items():
        nv = d['n']; dq = lambda f, fmt, n: struct.unpack('<%d%s' % (n, fmt), base64.b64decode(d[f]))
        Pp = dq('p', 'h', nv * 3); Nn = dq('m', 'b', nv * 3); I = dq('i', 'H', len(base64.b64decode(d['i'])) // 2)
        co = [Vector((Pp[3 * i] * Q, Pp[3 * i + 1] * Q, Pp[3 * i + 2] * Q)) for i in range(nv)]
        me = bpy.data.meshes.new(name); me.from_pydata(co, [], [tuple(I[j:j + 3]) for j in range(0, len(I), 3)]); me.update()
        me.normals_split_custom_set_from_vertices([Vector((Nn[3 * i], Nn[3 * i + 1], Nn[3 * i + 2])).normalized() for i in range(nv)])
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
        hid = PARTS[name][0]
        for (col, em, met, chain) in PLACE[name]:
            M = Matrix.Translation((0, .5, 0))
            for loc, r in chain: M = M @ Matrix.Translation(loc) @ eul(*r)
            ob = bpy.data.objects.new(name, me); sc.collection.objects.link(ob); ob.parent = root; ob.matrix_basis = M
            ob.data.materials.clear(); ob.data.materials.append(mat(hexc(col), bool(em), .9 if met else 0.0, .25 if met else .45))
            Hs.setdefault(hid, []).append(ob)
    gg = bpy.data.objects.new('g', bpy.data.meshes.new('g')); gm = bmesh.new(); bmesh.ops.create_grid(gm, x_segments=1, y_segments=1, size=6); gm.to_mesh(gg.data); gm.free(); sc.collection.objects.link(gg)
    gg.location = (0, 0, -.005); gg.data.materials.append(mat((.14, .15, .17, 1), False, 0, .8))
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 85
    for loc, e in (((1.6, -1.8, 2.4), 800), ((-2.0, 1.4, 1.6), 300)):
        l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'AREA')); l.data.energy = e; l.data.size = 2.5; l.location = loc
        l.rotation_euler = (math.radians(55), 0, math.radians(30)); sc.collection.objects.link(l)
    os.makedirs(folder, exist_ok=True)
    tgt = Vector((0, 0, .6))
    for hid in sorted(Hs):
        for h2, obs in Hs.items():
            for ob in obs: ob.hide_render = (h2 != hid)
        for vname, dirv, dist in (('schraeg', Vector((.85, -.55, .3)), 1.15), ('seite', Vector((0, -1, .25)), 1.15), ('hinten', Vector((-.8, -.45, .35)), 1.15)):
            cam.location = tgt + dirv.normalized() * dist
            cam.rotation_euler = (tgt - cam.location).to_track_quat('-Z', 'Y').to_euler()
            sc.render.filepath = os.path.join(folder, 'hut%02d-%s.png' % (hid, vname)); bpy.ops.render.render(write_still=True)

def main():
    res = {'v': 1, 'q': Q, 'p': {}}
    for name in PARTS:
        if IDS is not None and PARTS[name][0] not in IDS: continue
        res['p'][name] = export(name)
    json.dump(res, open(OUT, 'w'), separators=(',', ':'))
    print('Datei %.0f KB, %d Teile, %d Dreiecke' % (os.path.getsize(OUT) / 1024, len(res['p']), sum(v['tri'] for v in res['p'].values())))
    if PREV: vorschau(res['p'], PREV)

main()
