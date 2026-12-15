# Baut die Wandteile der Karten in Blender und schreibt sie als kleine Datei fürs Spiel (karten.json).   (seit 0.55, Probe: Werkhalle)
#   blender -b -P karten_bau.py -- <ausgabe.json> [--vorschau ordner]
# Die Karten bleiben, wie sie sind: Laufen, Kugeln und Sicht hängen an den Rechtecken `[x,y,w,h,Art]` (m.w, m.parts, m.solid) – hier wird nur AUSSEHEN gebaut.
# Jedes Teil ist ein Baustein, den das Spiel mehrfach (kachelnd) an die Rechtecke setzt; Maße in Metern, y nach oben:
#   Längsteile (hl_plate, hl_riv, hl_cap, hl_dash, hl_foot): 1 m lang (x −.5…+.5), das Spiel setzt sie hintereinander und kürzt/streckt das letzte Stück.
#     hl_plate/hl_riv sind Blechfeld und Nieten für EINE Wandseite (Außenfläche bei +z, z = 0 ist die Wandfläche; das Spiel dreht sie für die andere Seite).
#     hl_cap/hl_dash/hl_foot sind Deckleiste, gelbe Warnstriche und Sockelleiste mit Dicke 1 m in z – das Spiel streckt z auf Wanddicke + Überstand.
#   hl_post  Eckpfosten (0,16 × 1,32 × 0,16 m, steht auf y = 0), hl_pband  gelbes Band darauf.
# Rollen (das Spiel gibt jeder Rolle ihr Material): pl Blech, riv Metall, cap Deckleiste, dash Warngelb, foot Sockel, post Pfosten, pband Warngelb.
# Die Teile tragen KEINE Eckenfarbe. Keine neuen Materialien mit vertexColors für Skins.
import bpy, bmesh, math, json, sys, os, base64, struct
from mathutils import Vector, Matrix
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from kisten_bau import move, rbox, cyl
Q = 2.0 / 32767            # Wertebereich ±2 m (Pfosten sind 1,35 m hoch)
PI = math.pi

ARGV = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
OUT = ARGV[0] if ARGV and not ARGV[0].startswith('--') else os.path.join(HERE, 'karten.json')
PREV = ARGV[ARGV.index('--vorschau') + 1] if '--vorschau' in ARGV else None

# ---------- Werkhalle ----------
def rot(bm, ang, axis='Z'):
    bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(ang, 3, axis), verts=bm.verts); return bm

def shear(bm, k):                       # Parallelogramm: x += k * y (für schräge Warnstreifen)
    cy = sum(v.co.y for v in bm.verts) / len(bm.verts)
    for v in bm.verts: v.co.x += k * (v.co.y - cy)
    return bm

def at(bm, c):
    return move(bm, c)

def hl_plate():       # Blechfeld A: zwei erhabene Felder mit Fuge, 1 m × 1 m (y .15…1.15), Dicke .04
    return [rbox((0, .65, 0), (1.0, 1.0, .04), .010, 2),
            rbox((-.245, .67, .022), (.47, .80, .014), .008, 2), rbox((.245, .67, .022), (.47, .80, .014), .008, 2)]

def hl_riv():
    return [cyl((fx + dx, .67 + dy, .0345), .018, .018, 'z', 8, r2=.012) for fx in (-.245, .245) for dx in (-.19, .19) for dy in (-.33, .33)]

def hl_plateB():      # Blechfeld B: Lüfterkasten – echte Öffnung (0,84 × 0,33 m) mit Rahmen, 7 cm tief; Blick hinein auf den Lüfter
    d = .07; z = d / 2
    return [rbox((0, .42, z), (1.0, .54, d), .010, 2),                         # unten  y .15…0,69
            rbox((0, 1.085, z), (1.0, .13, d), .010, 2),                       # oben   y 1,02…1,15
            rbox((-.46, .855, z), (.08, .33, d), .008, 2), rbox((.46, .855, z), (.08, .33, d), .008, 2),   # Seiten
            rbox((0, .69, .052), (.86, .022, .036), .006, 1), rbox((0, 1.02, .052), (.86, .022, .036), .006, 1)]   # Innenlippen

def hl_vback():       # Rückwand im Kasten, fast schwarz
    return [rbox((0, .855, .004), (.84, .33, .008), .002, 1)]

def hl_vent():        # Lüfter (Nabe, sechs Flügel, Schutzring) und zwei dünne Gitterstäbe davor – dazwischen sieht man hinein
    out = [cyl((0, .855, .028), .035, .026, 'z', 12), cyl((0, .855, .0125), .014, .02, 'z', 8)]
    for i in range(6):
        bl = rbox((0, .075, 0), (.05, .12, .008), .003, 1)
        bl = rot(bl, i * PI / 3 + .25, 'Z'); bl = rot(bl, .35, 'Y') if False else bl
        out.append(at(bl, (0, .855, .028)))
    out += [rbox((0, .855, .058), (.84, .012, .012), .003, 1), rbox((-.30, .855, .058), (.012, .33, .012), .003, 1), rbox((.30, .855, .058), (.012, .33, .012), .003, 1),
            rbox((0, .855, .058), (.012, .33, .012), .003, 1)]
    return out

def hl_plateC():      # Blechfeld C: großes Feld mit Kreuzstrebe und Nabe
    return [rbox((0, .65, 0), (1.0, 1.0, .04), .010, 2), rbox((0, .67, .022), (.86, .80, .014), .008, 2),
            at(rot(rbox((0, 0, 0), (1.0, .06, .014), .006, 1), math.atan2(.74, .78)), (0, .67, .035)),
            at(rot(rbox((0, 0, 0), (1.0, .06, .014), .006, 1), -math.atan2(.74, .78)), (0, .67, .0355))]

def hl_hub():         # Nabe und Eckbolzen auf Feld C (Metall)
    return [cyl((0, .67, .045), .075, .022, 'z', 14, r2=.06)] + [cyl((x, y, .036), .02, .018, 'z', 8, r2=.013) for x in (-.37, .37) for y in (.33, 1.01)]

def hl_haz(dz=0.0):   # Warnstreifen (schräg) am Fuß jedes Felds, y .16….215
    return [at(shear(rbox((0, 0, 0), (.055, .055, .008), .002, 1), .9), (-.44 + i * .1467, .1875, .0215 + dz)) for i in range(7)]

def hl_hazB():        # dasselbe für das tiefere Feld B (Vorderseite bei z = 0,07)
    return hl_haz(.05)

def hl_cap():
    return [rbox((0, .035, 0), (1.0, .07, 1.0), .018, 2)]

def hl_dash():
    return [rbox((x, .0355, 0), (.13, .073, 1.004), .006, 1) for x in (-.375, -.125, .125, .375)]

def hl_foot():
    return [rbox((0, .075, 0), (1.0, .15, 1.0), .016, 2)]

def hl_post():
    return [rbox((0, .66, 0), (.16, 1.32, .16), .02, 2), rbox((0, 1.345, 0), (.21, .05, .21), .014, 2), rbox((0, .03, 0), (.2, .06, .2), .014, 2),
            cyl((0, 1.40, 0), .045, .06, 'y', 10, r2=.035)]

def hl_pband():
    return [rbox((0, y, 0), (.166, .09, .166), .006, 1) for y in (.32, .5, .68)]

def hl_lamp():        # leuchtende Kuppel auf dem Pfosten (Spiel: Eigenlicht)
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=.07)
    for v in bm.verts: v.co.y = max(v.co.y, 0) * 1.0 + 1.43 if v.co.y >= 0 else 1.43
    return [bm]

PARTS = {'hl_plate': hl_plate, 'hl_riv': hl_riv, 'hl_plateB': hl_plateB, 'hl_vback': hl_vback, 'hl_vent': hl_vent, 'hl_hazB': hl_hazB, 'hl_plateC': hl_plateC, 'hl_hub': hl_hub, 'hl_haz': hl_haz,
         'hl_cap': hl_cap, 'hl_dash': hl_dash, 'hl_foot': hl_foot, 'hl_post': hl_post, 'hl_pband': hl_pband, 'hl_lamp': hl_lamp}
# Farben der Vorschau (nur zum Ansehen): Rolle → (Farbe, Metall, Rauheit, leuchtet)
PCOL = {'hl_plate': ('#41507a', 0.3, .45, 0), 'hl_riv': ('#9aa4b8', 1.0, .3, 0), 'hl_plateB': ('#41507a', .3, .45, 0), 'hl_vent': ('#2a3142', .8, .4, 0), 'hl_vback': ('#05070b', 0, .9, 0), 'hl_hazB': ('#ffc23a', 0, .5, 0),
        'hl_plateC': ('#41507a', .3, .45, 0), 'hl_hub': ('#9aa4b8', 1.0, .3, 0), 'hl_haz': ('#ffc23a', 0, .5, 0),
        'hl_cap': ('#5a6d9b', .4, .4, 0), 'hl_dash': ('#ffc23a', 0, .5, 0), 'hl_foot': ('#2c3550', .3, .6, 0),
        'hl_post': ('#3a4668', .4, .45, 0), 'hl_pband': ('#ffc23a', 0, .5, 0), 'hl_lamp': ('#ffcf7a', 0, .3, 1)}
# Zusammengehörige Teile je Blechfeld-Art (für die Vorschau; im Spiel setzt buildObstacle sie genauso)
FELD = [('hl_plate', 'hl_riv', 'hl_haz'), ('hl_plateB', 'hl_vback', 'hl_vent', 'hl_hazB'), ('hl_plateC', 'hl_hub', 'hl_haz')]

def b64(fmt, vals):
    return base64.b64encode(struct.pack('<%d%s' % (len(vals), fmt), *vals)).decode()

def mesh_out(items, crease=55):
    P, N, I = [], [], []
    seen = {}
    for k_item, bm0 in enumerate(items):
        bm = bmesh.new()
        me = bpy.data.meshes.new('t'); bm0.to_mesh(me); bm.from_mesh(me); bpy.data.meshes.remove(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bm.verts.ensure_lookup_table(); bm.verts.index_update(); bm.faces.ensure_lookup_table(); bm.normal_update()
        fn = {f.index: f.normal.copy() for f in bm.faces}; fa = {f.index: f.calc_area() for f in bm.faces}
        cosL = math.cos(math.radians(crease))
        for f in bm.faces:
            tri = []
            for l in f.loops:
                v = l.vert; nn = Vector((0, 0, 0))
                for f2 in v.link_faces:
                    if fn[f.index].dot(fn[f2.index]) > cosL: nn += fn[f2.index] * fa[f2.index]
                nn = nn.normalized() if nn.length > 1e-9 else fn[f.index]
                key = (k_item, v.index, round(nn.x * 60), round(nn.y * 60), round(nn.z * 60))
                if key not in seen:
                    seen[key] = len(P) // 3
                    P += [round(v.co.x / Q), round(v.co.y / Q), round(v.co.z / Q)]
                    N += [round(nn.x * 127), round(nn.y * 127), round(nn.z * 127)]
                tri.append(seen[key])
            I += tri
        bm.free()
    nv = len(P) // 3
    return {'n': nv, 'p': b64('h', P), 'm': b64('b', N), 'i': b64('H', I), 'tri': len(I) // 3}, P

def export(name):
    o, P = mesh_out(PARTS[name]())
    xs = [P[i] * Q for i in range(0, len(P), 3)]; ys = [P[i] * Q for i in range(1, len(P), 3)]; zs = [P[i] * Q for i in range(2, len(P), 3)]
    print('%-9s Ecken %4d  Dreiecke %4d  x %+.3f..%+.3f  y %+.3f..%+.3f  z %+.3f..%+.3f' % (name, o['n'], o['tri'], min(xs), max(xs), min(ys), max(ys), min(zs), max(zs)))
    return o

# ---------- Vorschau (Cycles): eine Wand, so wie das Spiel sie setzen soll ----------
def vorschau(outs, folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.device = 'CPU'; sc.cycles.use_denoising = False
    sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('BL_THREADS', '4'))
    sc.render.resolution_x, sc.render.resolution_y = int(os.environ.get('BL_W', '960')), int(os.environ.get('BL_H', '540'))
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.33, .38, .5, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.0
    def hexc(h): return [pow(int(h[i:i + 2], 16) / 255, 2.2) for i in (1, 3, 5)] + [1]
    def mat(hx, met, rough, em=0):
        m = bpy.data.materials.new('m'); m.use_nodes = True; bs = m.node_tree.nodes['Principled BSDF']
        bs.inputs['Base Color'].default_value = hexc(hx); bs.inputs['Metallic'].default_value = met; bs.inputs['Roughness'].default_value = rough
        if em: bs.inputs['Emission Color'].default_value = hexc(hx); bs.inputs['Emission Strength'].default_value = 4.0
        return m
    root = bpy.data.objects.new('r', None); sc.collection.objects.link(root); root.rotation_euler = (PI / 2, 0, 0)   # y (Spiel) → z (Blender)
    def mesh_of(name):
        d = outs[name]; nv = d['n']; dq = lambda f, fmt, n: struct.unpack('<%d%s' % (n, fmt), base64.b64decode(d[f]))
        Pp = dq('p', 'h', nv * 3); Nn = dq('m', 'b', nv * 3); I = dq('i', 'H', len(base64.b64decode(d['i'])) // 2)
        co = [Vector((Pp[3 * i] * Q, Pp[3 * i + 1] * Q, Pp[3 * i + 2] * Q)) for i in range(nv)]
        me = bpy.data.meshes.new(name); me.from_pydata(co, [], [tuple(I[j:j + 3]) for j in range(0, len(I), 3)]); me.update()
        me.normals_split_custom_set_from_vertices([Vector((Nn[3 * i], Nn[3 * i + 1], Nn[3 * i + 2])).normalized() for i in range(nv)])
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
        hx, met, ro, em = PCOL[name]; me.materials.append(mat(hx, met, ro, em)); return me
    ME = {n: mesh_of(n) for n in outs}
    def put(name, x, y, z, sx=1, sy=1, sz=1, ry=0):
        ob = bpy.data.objects.new(name, ME[name]); sc.collection.objects.link(ob); ob.parent = root
        ob.location = (x, y, z); ob.scale = (sx, sy, sz); ob.rotation_euler = (0, ry, 0)
    # eine Wand 4 m × 0,8 m Dicke 0,3 und ein Stück davor; Maße wie im Spiel (WH 1,3 m)
    L, D = 4.0, .3
    for k in range(4):
        cx = -L / 2 + .5 + k
        for sd in (1, -1):
            for n in FELD[(k + (0 if sd == 1 else 1)) % 3]: put(n, cx, 0, sd * D / 2, 1, 1, 1, 0 if sd == 1 else PI)
        for n in ('hl_cap', 'hl_dash'): put(n, cx, 1.3, 0, 1, 1, D + .06)
        put('hl_foot', cx, 0, 0, 1, 1, D + .06)
    for sx in (-1, 1):
        put('hl_post', sx * (L / 2 + .02), 0, 0)
        put('hl_pband', sx * (L / 2 + .02), 0, 0)
        put('hl_lamp', sx * (L / 2 + .02), 0, 0)
    # Wandkörper dahinter (so, wie das Spiel ihn schon hat)
    wm = bpy.data.objects.new('wall', bpy.data.meshes.new('wall')); bmw = bmesh.new(); bmesh.ops.create_cube(bmw, size=1.0)
    for v in bmw.verts: v.co = Vector((v.co.x * L, v.co.y * 1.3 + .65, v.co.z * D))
    bmw.to_mesh(wm.data); bmw.free(); wm.data.materials.append(mat('#41507a', .2, .6)); sc.collection.objects.link(wm); wm.parent = root
    gg = bpy.data.objects.new('g', bpy.data.meshes.new('g')); gm = bmesh.new(); bmesh.ops.create_grid(gm, x_segments=1, y_segments=1, size=12); gm.to_mesh(gg.data); gm.free()
    gg.data.materials.append(mat('#1a2236', 0, .8)); gg.location = (0, 0, -.002); sc.collection.objects.link(gg)
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 50
    l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'SUN')); l.data.energy = 3.2; l.rotation_euler = (math.radians(50), math.radians(10), math.radians(-30)); sc.collection.objects.link(l)
    os.makedirs(folder, exist_ok=True)
    for vname, loc, tgt in (('schraeg', (3.2, -4.6, 1.9), (0, 0, .6)), ('nah', (1.0, -2.4, 1.2), (-.2, 0, .8)), ('oben', (0, -1.5, 6.5), (0, 0, 0))):
        cam.location = loc; cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(folder, 'halle-%s.png' % vname); bpy.ops.render.render(write_still=True)

def main():
    res = {'v': 1, 'q': Q, 'p': {n: export(n) for n in PARTS}}
    json.dump(res, open(OUT, 'w'), separators=(',', ':'))
    print('Datei %.0f KB, %d Teile, %d Dreiecke' % (os.path.getsize(OUT) / 1024, len(res['p']), sum(v['tri'] for v in res['p'].values())))
    if PREV: vorschau(res['p'], PREV)

main()
