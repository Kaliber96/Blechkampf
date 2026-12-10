# Baut die Sturmgewehr-Waffe (AK) für die Kisten-Animation in Blender und schreibt sie als kleine Datei fürs Spiel.
#   blender -b -P waffen_bau.py -- <ausgabe.json> [vorschau.png]
# Koordinaten wie im Spiel: y nach oben, Mündung zeigt nach -z, Länge etwa 0,8 m. Teile nach ihrer Rolle für die Waffenskins:
#   shell (Gehäuse), hand (Handschutz), stock (Schaft)  -> Muster des Skins
#   body (Unterteil), grip (Griff), mag (Magazin)       -> Zweitfarbe
#   metal (Lauf, Gasrohr, Visier ...), tip (Mündung)    -> Metallton des Skins
#   dk (dunkel, ohne Skin)
import bpy, bmesh, math, json, sys, os
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kisten_bau as K
from kisten_bau import rbox, cyl, dome, tube, move, vec, bvh_of, fertig

ARGV = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
OUT = ARGV[0] if ARGV else 'waffen.json'
PREV = ARGV[1] if len(ARGV) > 1 else None

def rot(bm, axis, ang, cent=(0, 0, 0)):
    bmesh.ops.rotate(bm, cent=cent, matrix=Matrix.Rotation(ang, 3, axis), verts=bm.verts)
    return bm

def loft(path, prof, closed_ends=True):
    """Fläche entlang eines Wegs: prof = Liste (u,v) im Querschnitt, u = x, v = z; der Weg läuft in der y/z-Ebene nach unten"""
    bm = bmesh.new(); rings = []
    n = len(path)
    for i, p in enumerate(path):
        a = path[max(i - 1, 0)]; b = path[min(i + 1, n - 1)]
        t = (b - a).normalized()                 # Richtung des Wegs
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

def ak():
    P = []
    A = lambda role, bm: P.append((role, 0, bm))
    # Gehäuse: Unterteil des Gehäuses und Deckel
    A('shell', rbox((0, 0, 0), (.055, .07, .30), .009, 3))
    A('shell', rbox((0, .033, .015), (.05, .02, .27), .009, 3))
    A('shell', rbox((0, .012, .152), (.05, .05, .012), .004, 2))
    A('body', rbox((0, -.04, .012), (.05, .022, .27), .006, 2))
    # Auswurffenster (rechts) und Fangrinnen
    A('dk', rbox((.0285, .008, .02), (.003, .026, .085), .001, 1))
    A('dk', rbox((.0285, -.014, -.075), (.003, .012, .04), .001, 1))
    # Handschutz: Holz unten, Hitzeschild oben, Ringe aus Metall
    A('hand', rbox((0, -.004, -.235), (.052, .054, .17), .013, 3))
    A('hand', rbox((0, .031, -.232), (.042, .016, .165), .007, 2))
    A('metal', rbox((0, .004, -.152), (.056, .064, .008), .003, 1))
    A('metal', rbox((0, .004, -.318), (.054, .062, .008), .003, 1))
    # Lauf, Gasrohr, Gasblock, Korn
    A('metal', cyl((0, .0084, -.285), .0135, .27, 'z', 16))
    A('metal', cyl((0, .0475, -.235), .0105, .165, 'z', 12))
    A('metal', rbox((0, .026, -.305), (.02, .042, .03), .004, 2))
    A('metal', rbox((0, .034, -.402), (.006, .045, .010), .002, 1))
    A('metal', rbox((0, .014, -.392), (.022, .03, .018), .004, 2))
    A('tip', cyl((0, .0084, -.432), .0185, .055, 'z', 16))
    for k in range(4):
        A('dk', rbox((0, .0084, -.416 - k * .0095), (.0378, .0035, .005), .001, 1))
    # Visier hinten, Spanngriff, Nieten
    A('metal', rbox((0, .047, .062), (.026, .012, .04), .003, 2))
    A('dk', rbox((0, .055, .062), (.008, .004, .012), .001, 1))
    A('metal', cyl((.037, .024, .005), .0085, .018, 'x', 10))
    A('metal', cyl((.0275, .008, -.026), .004, .01, 'x', 8))
    for z in (-.1, -.05, .0, .07, .12):
        A('metal', dome((.0278, .03, z), .0042, 'x', 6)); A('metal', dome((-.0278, .03, z), .0042, '-x', 6))
    # Abzugsbügel und Abzug (Zweitfarbe), Pistolengriff
    path = [Vector((0, -.052 - math.sin(a) * .028 * 0 - (math.sin(a) * .022), .094 - math.cos(a) * .045 + .045 * 0)) for a in [i / 10 * math.pi for i in range(11)]]
    A('body', tube(path, .0045, 8))
    A('dk', rbox((0, -.056, .066), (.007, .028, .01), .002, 1))
    g = rbox((0, 0, 0), (.036, .105, .05), .011, 3); rot(g, 'X', -.34); A('grip', move(g, (0, -.108, .135)))
    A('grip', cyl((0, -.158, .152), .0185, .008, 'y', 14))
    # Magazin (gebogen)
    prof = rrect(.033, .052, .006, 2)
    path = [Vector((0, -.04 - .205 * t, -.034 - .085 * t * t - .02 * t)) for t in [i / 8 for i in range(9)]]
    A('mag', loft(path, prof))
    # Schaft aus Holz, Schaftkappe, Halter
    st = rbox((0, 0, 0), (.046, .078, .205), .012, 3)
    for v in st.verts:                                  # nach hinten höher
        v.co.y += (v.co.z + .1) * .08 - (v.co.z + .1) * .04 * 0
        v.co.x *= 1 + (v.co.z + .1) * .15
    rot(st, 'X', -.1); A('stock', move(st, (0, -.016, .252)))
    A('metal', rbox((0, -.024, .357), (.05, .09, .012), .004, 2))
    A('metal', rbox((0, -.008, .162), (.04, .05, .018), .004, 2))
    return P

def main():
    parts = ak()
    allp = parts
    bvh = bvh_of(allp, ground=False)
    out = {'v': 1, 'q': K.Q, 'muz': -.455, 'p': []}
    cen = {'hand': True, 'stock': True, 'grip': True, 'mag': True, 'body': False}
    byrole = {}
    for role, lid, b in parts: byrole.setdefault(role, []).append(b)
    tv = tt = 0
    for role, bms in sorted(byrole.items()):
        # Mittelpunkt des Teils bestimmen (für Handschutz, Schaft, Griff, Magazin: Form um den Nullpunkt, Lage über position)
        pts = [v.co.copy() for b in bms for v in b.verts]
        mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts))); mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        c = (mn + mx) / 2 if cen.get(role) else Vector((0, 0, 0))
        d, (nv, nt) = fertig(role, 0, bms, bvh, c)
        d['c'] = [round(c.x, 5), round(c.y, 5), round(c.z, 5)]
        out['p'].append(d); tv += nv; tt += nt
        print('%-6s Ecken %5d  Dreiecke %5d  Mitte %s' % (role, nv, nt, tuple(round(x, 3) for x in c)))
    json.dump(out, open(OUT, 'w'), separators=(',', ':'))
    print('Gesamt: Ecken %d, Dreiecke %d, Datei %.0f KB' % (tv, tt, os.path.getsize(OUT) / 1024))
    if PREV: vorschau(out)

def vorschau(out):
    import base64, struct
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 40; sc.cycles.device = 'CPU'; sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = 1600, 700
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.22, .24, .3, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.0
    def mat(col, rough, metal, ao=True):
        m = bpy.data.materials.new('m'); m.use_nodes = True; nt = m.node_tree; bs = nt.nodes['Principled BSDF']
        bs.inputs['Base Color'].default_value = col; bs.inputs['Roughness'].default_value = rough; bs.inputs['Metallic'].default_value = metal
        a = nt.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'ao'
        mx = nt.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'; mx.inputs[0].default_value = 1; mx.inputs[6].default_value = col
        nt.links.new(a.outputs[0], mx.inputs[7]); nt.links.new(mx.outputs[2], bs.inputs['Base Color']); return m
    R = {'shell': mat((.06, .065, .075, 1), .35, .85), 'hand': mat((.45, .24, .09, 1), .55, .05), 'stock': mat((.45, .24, .09, 1), .55, .05),
         'body': mat((.03, .03, .035, 1), .5, .3), 'grip': mat((.03, .03, .035, 1), .6, .1), 'mag': mat((.55, .24, .08, 1), .5, .1),
         'metal': mat((.5, .52, .56, 1), .28, .9), 'tip': mat((.5, .52, .56, 1), .28, .9), 'dk': mat((.01, .01, .012, 1), .6, .2)}
    root = bpy.data.objects.new('r', None); sc.collection.objects.link(root); root.rotation_euler = (math.pi / 2, 0, 0)
    for d in out['p']:
        nv = d['n']; dq = lambda f, fmt, n: struct.unpack('<%d%s' % (n, fmt), base64.b64decode(d[f]))
        Pp = dq('p', 'h', nv * 3); Nn = dq('m', 'b', nv * 3); A = dq('a', 'B', nv); I = dq('i', 'H', len(base64.b64decode(d['i'])) // 2)
        c = Vector(d['c']); Q = out['q']
        me = bpy.data.meshes.new('m'); me.from_pydata([Vector((Pp[3 * i] * Q, Pp[3 * i + 1] * Q, Pp[3 * i + 2] * Q)) + c for i in range(nv)], [], [tuple(I[j:j + 3]) for j in range(0, len(I), 3)]); me.update()
        me.normals_split_custom_set_from_vertices([Vector((Nn[3 * i], Nn[3 * i + 1], Nn[3 * i + 2])).normalized() for i in range(nv)])
        ca = me.color_attributes.new('ao', 'FLOAT_COLOR', 'POINT')
        for i in range(nv): ca.data[i].color = (A[i] / 255,) * 3 + (1,)
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
        ob = bpy.data.objects.new('p', me); sc.collection.objects.link(ob); ob.parent = root; me.materials.append(R[d['r']])
    g = bpy.data.objects.new('g', bpy.data.meshes.new('g')); gm = bmesh.new(); bmesh.ops.create_grid(gm, x_segments=1, y_segments=1, size=6); gm.to_mesh(g.data); gm.free(); sc.collection.objects.link(g)
    g.location = (0, 0, -.2); gmat = bpy.data.materials.new('f'); gmat.use_nodes = True; gmat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.06, .065, .08, 1); g.data.materials.append(gmat)
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
    cam.location = (1.25, -.55, .3); cam.rotation_euler = (math.radians(79), 0, math.radians(66)); cam.data.lens = 50
    for loc, e in (((1.5, -2, 2.5), 500), ((-2, -1.5, 1.5), 200)):
        l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'AREA')); l.data.energy = e; l.data.size = 2; l.location = loc
        l.rotation_euler = (math.radians(60), 0, math.radians(30)); sc.collection.objects.link(l)
    sc.render.filepath = PREV; bpy.ops.render.render(write_still=True)

main()
