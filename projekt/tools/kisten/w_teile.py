# Bausteine für die Waffen aus Blender (Koordinaten wie im Spiel: y nach oben, Mündung zeigt nach -z, 1 Einheit = 1 m).
# Teil = (Rolle, Art, bmesh).  Rollen (Waffenskins): shell (Gehäuse), hand (Handschutz), stock (Schaft) -> Muster des Skins;
# body (Unterteil), grip (Griff), mag (Magazin) -> Zweitfarbe; metal (Lauf, Gasrohr ...), tip (Mündung) -> Metallton; dk (dunkel, ohne Skin).
# Art: 0 = immer, 1 = Feinheit (nur in der Nahansicht, nicht am Roboter in der Welt), 2 = Zielfernrohr (verschwindet bei Rotpunkt/Kimme-Aufsatz)
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kisten_bau as K
from kisten_bau import rbox, cyl, dome, tube, move, vec, cone

def rot(bm, axis, ang, cent=(0, 0, 0)):
    bmesh.ops.rotate(bm, cent=cent, matrix=Matrix.Rotation(ang, 3, axis), verts=bm.verts)
    return bm

def scale(bm, sx=1, sy=1, sz=1, cent=(0, 0, 0)):
    c = Vector(cent)
    for v in bm.verts:
        d = v.co - c; v.co = c + Vector((d.x * sx, d.y * sy, d.z * sz))
    return bm

def loft(path, prof, closed_ends=True):
    """Fläche entlang eines Wegs: prof = Liste (u,v) im Querschnitt, u = x, v = Richtung quer zum Weg (in der y/z-Ebene)"""
    bm = bmesh.new(); rings = []
    n = len(path)
    for i, p in enumerate(path):
        a = path[max(i - 1, 0)]; b = path[min(i + 1, n - 1)]
        t = (b - a).normalized()
        side = Vector((1, 0, 0)); fwd = side.cross(t).normalized()
        rings.append([bm.verts.new(p + side * u + fwd * v) for (u, v) in prof])
    m = len(prof)
    for i in range(n - 1):
        for k in range(m):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % m], rings[i + 1][(k + 1) % m], rings[i + 1][k]))
    if closed_ends:
        bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm

def rrect(w, d, r=.006, seg=3):
    """Rechteck mit runden Ecken als Querschnitt"""
    pts = []
    for cx, cy, a0 in ((w / 2 - r, d / 2 - r, 0), (-w / 2 + r, d / 2 - r, 90), (-w / 2 + r, -d / 2 + r, 180), (w / 2 - r, -d / 2 + r, 270)):
        for k in range(seg + 1):
            a = math.radians(a0 + 90 * k / seg); pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return pts

def ellipse(w, d, n=14):
    return [(math.cos(2 * math.pi * k / n) * w / 2, math.sin(2 * math.pi * k / n) * d / 2) for k in range(n)]

def slab(pts, w, r=.004, seg=2, taper=None, cx=0.0):
    """Seitenriss (z, y) in x-Richtung auf die Breite w gezogen, Kanten gerundet. taper(z) = Breitenfaktor entlang z."""
    bm = bmesh.new()
    a = [bm.verts.new((cx - w / 2, y, z)) for z, y in pts]
    b = [bm.verts.new((cx + w / 2, y, z)) for z, y in pts]
    n = len(pts)
    bm.faces.new(a); bm.faces.new(b[::-1])
    for i in range(n):
        bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if taper:
        for v in bm.verts: v.co.x = cx + (v.co.x - cx) * taper(v.co.z)
    if r > 0:
        try:
            bmesh.ops.bevel(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], offset=r, offset_type='OFFSET', segments=seg, profile=.5, affect='EDGES')
        except Exception as e:
            print('Abrunden fehlgeschlagen:', e)
    return bm

def zcyl(x, y, z0, z1, r, seg=14, r2=None):
    """Zylinder entlang z von z0 nach z1 (z0 vorn = kleiner); r2 = Radius am Ende z1"""
    h = abs(z1 - z0)
    return cyl((x, y, (z0 + z1) / 2), r, h, 'z', seg, r2=r2) if r2 is None or z1 > z0 else cyl((x, y, (z0 + z1) / 2), r2, h, 'z', seg, r2=r)

def zcone(x, y, z0, z1, r0, r1, seg=14):
    """Kegelstumpf entlang z: Radius r0 bei z0, r1 bei z1"""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r0, radius2=r1, depth=abs(z1 - z0))
    # create_cone: radius1 bei -z (unten), radius2 bei +z; gewünscht: r0 bei der kleineren z
    if z1 < z0:
        bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi, 3, 'X'), verts=bm.verts)
    return move(bm, (x, y, (z0 + z1) / 2))

def ring(x, y, z, r_out, r_in, w, seg=18):
    """Ring um die z-Achse (Mutter, Blende) mit Breite w"""
    bm = bmesh.new()
    a0 = [bm.verts.new((x + math.cos(2 * math.pi * k / seg) * r_out, y + math.sin(2 * math.pi * k / seg) * r_out, z - w / 2)) for k in range(seg)]
    a1 = [bm.verts.new((x + math.cos(2 * math.pi * k / seg) * r_out, y + math.sin(2 * math.pi * k / seg) * r_out, z + w / 2)) for k in range(seg)]
    b0 = [bm.verts.new((x + math.cos(2 * math.pi * k / seg) * r_in, y + math.sin(2 * math.pi * k / seg) * r_in, z - w / 2)) for k in range(seg)]
    b1 = [bm.verts.new((x + math.cos(2 * math.pi * k / seg) * r_in, y + math.sin(2 * math.pi * k / seg) * r_in, z + w / 2)) for k in range(seg)]
    for k in range(seg):
        j = (k + 1) % seg
        bm.faces.new((a0[k], a0[j], a1[j], a1[k]))      # außen
        bm.faces.new((b0[j], b0[k], b1[k], b1[j]))      # innen
        bm.faces.new((a0[j], a0[k], b0[k], b0[j]))      # Stirn vorn
        bm.faces.new((a1[k], a1[j], b1[j], b1[k]))      # Stirn hinten
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm

def torus(c, R, r, plane='xy', seg=24, tseg=8, arc=2 * math.pi, a0=0.0):
    """Ring/Bogen mit rundem Querschnitt; plane = 'xy' (Achse z), 'yz' (Achse x), 'xz' (Achse y)"""
    pts = []
    n = max(2, int(seg * arc / (2 * math.pi)) + 1)
    for i in range(n):
        a = a0 + arc * i / (n - 1)
        if plane == 'xy': pts.append(Vector((c[0] + math.cos(a) * R, c[1] + math.sin(a) * R, c[2])))
        elif plane == 'yz': pts.append(Vector((c[0], c[1] + math.sin(a) * R, c[2] + math.cos(a) * R)))
        else: pts.append(Vector((c[0] + math.cos(a) * R, c[1], c[2] + math.sin(a) * R)))
    return tube(pts, r, tseg, closed=(arc >= 2 * math.pi - 1e-6) and False)

def picatinny(z0, z1, y, w=.022, h=.008, teeth=True, step=.014):
    """Schiene (z0 vorn < z1 hinten) mit Quernuten; gibt (Grundkörper, Zähne) zurück"""
    base = rbox((0, y, (z0 + z1) / 2), (w, h, z1 - z0), .0015, 1)
    tz = []
    z = z0 + step * .6
    while z < z1 - step * .4:
        tz.append(rbox((0, y + h / 2 + .0016, z), (w * 1.0, .0032, step * .48), .0007, 1)); z += step
    return base, tz

def sides(fn):
    """Teil auf beiden Seiten: fn(sx) liefert ein bmesh"""
    return [fn(-1), fn(1)]

def merge(bms):
    bm = bmesh.new()
    for b in bms:
        me = bpy.data.meshes.new('t'); b.to_mesh(me); bm.from_mesh(me); bpy.data.meshes.remove(me)
    return bm

class W:
    """Sammelt die Teile einer Waffe"""
    def __init__(self): self.P = []
    def a(self, role, bm, art=0):
        if isinstance(bm, (list, tuple)):
            for b in bm: self.P.append((role, art, b))
        else: self.P.append((role, art, bm))
        return self
    def sym(self, role, fn, art=0):
        for sx in (-1, 1): self.P.append((role, art, fn(sx)))
        return self
