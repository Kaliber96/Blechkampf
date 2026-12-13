# Baut die Anbauteile des Roboters in Blender und schreibt sie als kleine Datei fürs Spiel (roboter.json).
#   blender -b -P roboter_bau.py -- <ausgabe.json> [--vorschau ordner]
# Koordinaten wie im Spiel (mkRobot): y nach oben, die Vorderseite des Roboters zeigt nach +x, links ist −z, rechts +z; Maße in Metern.
# Der Körper (Kugel mit Skin und Gesicht), die Hüte, die Skin-Ausstattung und die Waffe bleiben im Spiel – hier sind nur die festen Teile:
#   base  Schwebeplatte (dk)          hover  Leuchtband (ac, wird im Spiel pulsiert)     foot  Stiefel (dk, links wie rechts)
#   armL/armR  Hände (sk, Skin-Material, braucht Bildpunkte)   padL/padR  Schulterplatte (ar) + Zierring (ac) + Stachel (st)
#   belt  Gürtel (ar) + Schnalle (ar) + Zierstreifen (ac)      crest  Kamm (ar) + Streifen (ac)      ant  Antennenstab (dk)      ball  Antennenspitze (ac, Pfeil)
# Rollen: dk = dunkles Material des Spiels, ac = Zierfarbe des Teams, ar = Panzerung (Farbe je Skin/Weste), st = Stahl, sk = Material des Skins.
# Die Teile tragen KEINE Eckenfarbe: Das Spiel benutzt seine vorhandenen Materialien (Skin-Materialien dürfen kein vertexColors haben – siehe CLAUDE.md).
import bpy, bmesh, math, json, sys, os, base64, struct
from mathutils import Vector, Matrix
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import kisten_bau as K
from kisten_bau import refine, move, rbox, cyl, dome, cone, tube
import w_teile as T
Q = 1.0 / 32767            # Wertebereich ±1 m

ARGV = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
OUT = ARGV[0] if ARGV else os.path.join(HERE, 'roboter.json')
PREV = None
if '--vorschau' in ARGV: PREV = ARGV[ARGV.index('--vorschau') + 1]
PI = math.pi

# ---------- Bausteine ----------
def revy(pts, seg=16, sx=1.0, sz=1.0):
    """Drehkörper um die y-Achse aus Punkten (r, y); steigt y, zeigt die Fläche nach außen. Optional elliptisch (sx, sz)."""
    bm = bmesh.new(); rings = []
    for r, y in pts:
        if r < 1e-6: rings.append([bm.verts.new((0, y, 0))] * seg)
        else: rings.append([bm.verts.new((r * math.cos(2 * PI * k / seg) * sx, y, r * math.sin(2 * PI * k / seg) * sz)) for k in range(seg)])
    for i in range(len(pts) - 1):
        for k in range(seg):
            vs = []
            for v in (rings[i][k], rings[i + 1][k], rings[i + 1][(k + 1) % seg], rings[i][(k + 1) % seg]):
                if not vs or vs[-1] is not v: vs.append(v)
            if len(vs) > 1 and vs[0] is vs[-1]: vs.pop()
            if len(vs) >= 3:
                try: bm.faces.new(vs)
                except ValueError: pass
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm

def ball(c, r, seg=10, rings=6, sx=1, sy=1, sz=1):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=r)
    for v in bm.verts: v.co = Vector((v.co.x * sx, v.co.y * sy, v.co.z * sz))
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

def sx_(bm, sx=1, sy=1, sz=1): return T.scale(bm, sx, sy, sz)

def ringy(y, r_out, r_in, h, seg=24):
    """flacher Ring um die y-Achse (Band) mit Dicke h"""
    return revy([(r_in, y - h / 2), (r_out, y - h / 2), (r_out, y + h / 2), (r_in, y + h / 2), (r_in, y - h / 2)], seg)

def arcs(R, r, n, frac, y=0.0, tseg=6, per=6):
    """n getrennte Bögen (Leuchtstreifen) um die y-Achse"""
    out = []
    step = 2 * PI / n
    for k in range(n):
        a0 = k * step + step * (1 - frac) / 2; a1 = a0 + step * frac
        pts = [Vector((R * math.cos(a0 + (a1 - a0) * i / per), y, R * math.sin(a0 + (a1 - a0) * i / per))) for i in range(per + 1)]
        out.append(K.tube(pts, r, tseg))
    return out

# ---------- Teile ----------
# Jedes Teil: Liste (Rolle, bmesh). Alle Teile in den Koordinaten des Roboters (Netz sitzt im Spiel an der Stelle des alten Grundkörpers).

def base():
    P = []
    # Schwebeplatte: Sockel, Kegel, Deckel mit Vertiefung; acht Lüftungsschlitze, acht Schrauben
    # mit umlaufender Rille auf Höhe des Leuchtbands (hover), damit es von außen leuchtet wie der alte Ring
    P.append(('dk', revy([(.0, -.005), (.204, -.005), (.216, .0), (.216, .007), (.186, .007), (.186, .033), (.206, .036), (.2, .062), (.19, .072), (.17, .075), (.15, .068), (.0, .068)], 16)))
    for k in range(8):
        a = (k + .5) * PI / 4
        b = rbox((.0, .0, .0), (.012, .016, .05))
        xf(b, 0, -a, 0, (.2 * math.cos(a) * 1.0, .052, -.2 * math.sin(a) * 1.0))
        # Schlitz um die Plattenmitte ausrichten: Quader zeigt mit der langen Seite (z) tangential
        P.append(('dk', b))
        if k % 2 == 0:
            d = dome((0, 0, 0), .0085, 'y', 4); move(d, (.176 * math.cos(a + PI / 8), .074, -.176 * math.sin(a + PI / 8)))
            P.append(('dk', d))
    return P

def hover():
    return [('ac', b) for b in arcs(.205, .0175, 12, .88, 0.0, 5, 3)]

def foot():
    P = []
    up = ball((0, .0, 0), 1.0, 10, 5, .088, .036, .058); P.append(('dk', up))
    P.append(('dk', rbox((.0, -.032, .0), (.19, .014, .122), .004, 1)))
    P.append(('dk', ball((.072, -.014, 0), 1.0, 8, 4, .03, .021, .05)))
    P.append(('dk', rbox((-.066, -.012, 0), (.032, .032, .092))))
    # Bügel über dem Rist
    P.append(('dk', rbox((.012, .03, 0), (.014, .008, .09))))
    return P

def hand(sd):
    """Hand mit Manschette; sd=+1 rechts (z positiv, Körper bei −z), −1 links. Skin-Material, Bildpunkte von oben projiziert."""
    P = []
    pal = ball((0, 0, 0), 1.0, 12, 6, .062, .052, .06); P.append(('sk', pal))
    for i, zz in enumerate((-.03, 0.0, .03)):                    # Fingerknöchel vorn
        P.append(('sk', ball((.056, .006, zz), 1.0, 8, 5, .022, .02, .02)))
    P.append(('sk', ball((.028, .028, .04), 1.0, 8, 5, .03, .018, .02)))   # Daumen
    cf = cyl((0, 0, -.062), .05, .03, 'z', 10); P.append(('sk', cf))          # Manschette zum Körper hin
    P.append(('sk', cyl((0, 0, -.082), .056, .012, 'z', 10)))
    if sd < 0:
        P = [(r, mirror_z(b)) for r, b in P]
    return P

def pad(sd):
    """Schulterplatte mit Zierring und Stachel; Neigung und Lage wie die alten Kugelkappen (x: ±.55, z: ±.23)"""
    P = []
    # Platte (zur Mitte gerichtet y), elliptisch (1.05, .95)
    dome_ = revy([(.1, .0), (.098, .018), (.092, .036), (.078, .054), (.056, .067), (.03, .074), (.0, .076)], 14, 1.05, .95)
    P.append(('ar', dome_))
    P.append(('ar', ringy(.026, .1, .088, .006, 14)))                    # Rippe
    P.append(('ar', ringy(.048, .082, .072, .005, 14)))
    for k in range(3):
        a = -PI / 2 + (k - 1) * .6
        P.append(('ar', dome((0, 0, 0), .0075, 'y', 4)))
        move(P[-1][1], (.092 * math.cos(a) * 1.05, .02, .092 * math.sin(a) * .95))
    P.append(('ac', ringy(.004, .106, .098, .014, 14)))                   # Zierring am Rand
    P = [(r, sx_(b, 1.0, 1.0, 1.0)) for r, b in P]
    # Stachel (Kragen + Kegel)
    P.append(('st', cyl((0, .006, 0), .03, .012, 'y', 8)))
    P.append(('st', cone((0, .0, 0), .022, .07, 6)))
    # Lage: Platte (.01,.3,sd*.23) um x geneigt (sd*.55); Stachel (0,.37,sd*.27), geneigt sd*.6 – Stachel und Platte getrennt platzieren
    body, spike = [], []
    for r, b in P:
        (spike if r == 'st' else body).append((r, b))
    out = []
    for r, b in body:
        xf(b, sd * .55, 0, 0, (.01, .3, sd * .23)); out.append((r, b))
    for r, b in spike:
        xf(b, sd * .6, 0, 0, (0, .365, sd * .27)); out.append((r, b))
    return out

def belt():
    P = []
    t = revy([(.204, .2), (.2, .214), (.208, .226), (.226, .226), (.252, .214), (.252, .186), (.226, .174), (.208, .174), (.2, .186), (.204, .2)][::-1], 20)
    P.append(('ar', t))
    for k in range(8):                                                    # Nieten am Gürtel
        a = k * 2 * PI / 8 + PI / 8
        d = dome((0, 0, 0), .011, 'x', 4); xf(d, 0, 0, 0, (0, 0, 0)); xf(d, 0, -a, 0, (.255 * math.cos(a), .2, -.255 * math.sin(a)))
        P.append(('ar', d))
    # Bauchplatte vorn (.205,.165) geneigt z −.5, Zierstreifen (.21,.185)
    pl = rbox((0, 0, 0), (.05, .13, .2), .008, 2); xf(pl, 0, 0, -.5, (.205, .165, 0)); P.append(('ar', pl))
    for yy in (-.03, 0.0, .03):
        g = rbox((0, 0, 0), (.054, .006, .17)); xf(g, 0, 0, -.5, (.205 + .0, .165 + yy, 0)); P.append(('ar', g))
    st = rbox((0, 0, 0), (.052, .02, .16), .004, 1); xf(st, 0, 0, -.5, (.21, .185, 0)); P.append(('ac', st))
    return P

def crest():
    P = []
    prof = [(-.12, 0), (-.1, .026), (-.02, .036), (.07, .03), (.12, .004), (.12, -.01), (-.12, -.01)]
    bm = bmesh.new(); vs = [bm.verts.new((x, y, .015)) for x, y in prof]; vs2 = [bm.verts.new((x, y, -.015)) for x, y in prof]
    bm.faces.new(vs); bm.faces.new(vs2[::-1])
    for i in range(len(prof)): bm.faces.new((vs[i], vs[(i + 1) % len(prof)], vs2[(i + 1) % len(prof)], vs2[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.bevel(bm, geom=bm.verts[:] + bm.edges[:], offset=.004, segments=1, affect='EDGES')
    xf(bm, 0, 0, .08, (-.02, .509, 0)); P.append(('ar', bm))
    s = rbox((0, 0, 0), (.2, .012, .034), .003, 1); xf(s, 0, 0, .08, (-.02, .54, 0)); P.append(('ac', s))
    return P

def ant():
    """im Koordinatensystem der Antennengruppe (Fuß bei 0)"""
    P = [('dk', cyl((0, .006, 0), .024, .02, 'y', 10)), ('dk', cyl((0, .09, 0), .0095, .2, 'y', 6))]
    for yy in (.06, .12): P.append(('dk', cyl((0, yy, 0), .0155, .008, 'y', 6)))
    return P

def orb():
    """Antennenkugel, Mitte im Ursprung (wird im Spiel gepulst)"""
    return [('ac', cone((0, 0, 0), .027, .092, 8)), ('ac', cyl((0, -.052, 0), .017, .01, 'y', 6))]       # Pfeilspitze wie vorher (Spitze nach oben)

PARTS = {'base': base, 'hover': hover, 'foot': foot, 'armR': lambda: hand(1), 'armL': lambda: hand(-1), 'padR': lambda: pad(1), 'padL': lambda: pad(-1),
         'belt': belt, 'crest': crest, 'ant': ant, 'ball': orb}
UVP = ('armR', 'armL')      # Teile mit Bildpunkten (Skin-Material)
ORDER = list(PARTS)

def b64(fmt, vals):
    return base64.b64encode(struct.pack('<%d%s' % (len(vals), fmt), *vals)).decode()

def mesh_out(items, crease=40, uv=False):
    P, N, U, I = [], [], [], []
    seen = {}
    for pname, bm0 in items:
        bm = bmesh.new()
        me = bpy.data.meshes.new('t'); bm0.to_mesh(me); bm.from_mesh(me); bpy.data.meshes.remove(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table(); bm.normal_update()
        fn = {f.index: f.normal.copy() for f in bm.faces}; fa = {f.index: f.calc_area() for f in bm.faces}
        cosL = math.cos(math.radians(crease))
        for f in bm.faces:
            tri = []
            for l in f.loops:
                v = l.vert; nn = Vector((0, 0, 0))
                for f2 in v.link_faces:
                    if fn[f.index].dot(fn[f2.index]) > cosL: nn += fn[f2.index] * fa[f2.index]
                nn = nn.normalized() if nn.length > 1e-9 else fn[f.index]
                key = (id(bm), v.index, round(nn.x * 60), round(nn.y * 60), round(nn.z * 60))
                if key not in seen:
                    seen[key] = len(P) // 3
                    P += [round(v.co.x / Q), round(v.co.y / Q), round(v.co.z / Q)]
                    N += [round(nn.x * 127), round(nn.y * 127), round(nn.z * 127)]
                    if uv: U += [round(max(0, min(1, v.co.x * 5.2 + .5)) * 65535), round(max(0, min(1, v.co.z * 5.2 + .5)) * 65535)]
                tri.append(seen[key])
            I += tri
        bm.free()
    nv = len(P) // 3
    o = {'n': nv, 'p': b64('h', P), 'm': b64('b', N), 'i': b64('H', I)}
    if uv: o['u'] = b64('H', U)
    return o, nv, len(I) // 3

def export(name):
    items = PARTS[name]()
    out = {}; tv = tt = 0
    for role in ('dk', 'ac', 'ar', 'st', 'sk'):
        sel = [(r, b) for r, b in items if r == role]
        if not sel: continue
        o, nv, nt = mesh_out(sel, 40, uv=(name in UVP))
        out[role] = o; tv += nv; tt += nt
    out['tri'] = tt
    print('%-6s Ecken %5d  Dreiecke %5d  Rollen %s' % (name, tv, tt, ''.join(r for r in out if r != 'tri')))
    return out, items

# ---------- Vorschau (Cycles): Roboter mit Kugelkörper ----------
def vorschau(outs, folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.device = 'CPU'; sc.cycles.use_denoising = False
    sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('BL_THREADS', '4'))
    sc.render.resolution_x, sc.render.resolution_y = int(os.environ.get('BL_W', '900')), int(os.environ.get('BL_H', '700'))
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.3, .32, .38, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.0
    def mat(col, met=.4, rough=.4):
        m = bpy.data.materials.new('m'); m.use_nodes = True; bs = m.node_tree.nodes['Principled BSDF']
        bs.inputs['Base Color'].default_value = col; bs.inputs['Metallic'].default_value = met; bs.inputs['Roughness'].default_value = rough; return m
    MT = {'dk': mat((.04, .045, .055, 1), .3, .6), 'ac': mat((.9, .55, .02, 1), .2, .4), 'ar': mat((.04, .06, .09, 1), .85, .32), 'st': mat((.55, .58, .62, 1), .9, .3),
          'sk': mat((.12, .35, .75, 1), .15, .28)}
    root = bpy.data.objects.new('r', None); sc.collection.objects.link(root); root.rotation_euler = (PI / 2, 0, 0)    # Spiel y(oben) -> Blender z(oben)
    def place(name, d, pos=(0, 0, 0), sc3=(1, 1, 1)):
        for role in ('dk', 'ac', 'ar', 'st', 'sk'):
            if role not in d: continue
            q = d[role]; nv = q['n']; dq = lambda f, fmt, n: struct.unpack('<%d%s' % (n, fmt), base64.b64decode(q[f]))
            Pp = dq('p', 'h', nv * 3); Nn = dq('m', 'b', nv * 3); I = dq('i', 'H', len(base64.b64decode(q['i'])) // 2)
            co = [Vector((Pp[3 * i] * Q * sc3[0] + pos[0], Pp[3 * i + 1] * Q * sc3[1] + pos[1], Pp[3 * i + 2] * Q * sc3[2] + pos[2])) for i in range(nv)]
            me = bpy.data.meshes.new('m'); me.from_pydata(co, [], [tuple(I[j:j + 3]) for j in range(0, len(I), 3)]); me.update()
            me.normals_split_custom_set_from_vertices([Vector((Nn[3 * i], Nn[3 * i + 1], Nn[3 * i + 2])).normalized() for i in range(nv)])
            me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
            ob = bpy.data.objects.new(name + role, me); sc.collection.objects.link(ob); ob.parent = root; me.materials.append(MT[role])
    # Körper: Kugel .23, Mitte y .3, in y um .93 gestaucht (nur zur Orientierung; Skin und Gesicht bleiben im Spiel)
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=20, radius=.23)
    for v in bm.verts: v.co = Vector((v.co.x, v.co.z * .93 + .3, v.co.y))
    bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new('k'); bm.to_mesh(me); bm.free(); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    bd = bpy.data.objects.new('body', me); sc.collection.objects.link(bd); bd.parent = root; me.materials.append(MT['sk'])
    # Teile ins Spiel-System legen (x vorn, y oben, z rechts)
    for name in ('base', 'hover', 'belt', 'crest'):
        if name in outs: place(name, outs[name], (0, 0, 0) if name != 'hover' else (0, .02, 0))
    place('padR', outs['padR']); place('padL', outs['padL'])
    place('footL', outs['foot'], (.02, .03, -.1)); place('footR', outs['foot'], (.02, .03, .1))
    place('armL', outs['armL'], (.02, .22, -.245)); place('armR', outs['armR'], (.05, .22, .245))
    place('ant', outs['ant'], (-.13, .46, 0)); place('ball', outs['ball'], (-.13, .67, 0))
    gg = bpy.data.objects.new('g', bpy.data.meshes.new('g')); gm = bmesh.new(); bmesh.ops.create_grid(gm, x_segments=1, y_segments=1, size=6); gm.to_mesh(gg.data); gm.free(); sc.collection.objects.link(gg)
    gg.location = (0, 0, -.005); gg.data.materials.append(mat((.14, .15, .17, 1), 0, .8))
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 70
    for loc, e in (((1.6, -1.8, 2.4), 700), ((-2.0, 1.4, 1.6), 260)):
        l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'AREA')); l.data.energy = e; l.data.size = 2.5; l.location = loc
        l.rotation_euler = (math.radians(55), 0, math.radians(30)); sc.collection.objects.link(l)
    os.makedirs(folder, exist_ok=True)
    # Spiel (x vorn, y oben, z rechts) -> Blender (x, -z, y)
    tgt = Vector((0, 0, .26))
    for name, dirv, dist in (('vorn', Vector((1, 0, .12)), 1.5), ('schraeg', Vector((.8, -.7, .35)), 1.45), ('hinten', Vector((-.8, -.7, .3)), 1.5), ('oben', Vector((.25, -.05, 1)), 1.4), ('nah', Vector((1, -.7, .1)), .8)):
        cam.location = tgt + dirv.normalized() * dist
        cam.rotation_euler = (tgt - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(folder, 'roboter-%s.png' % name); bpy.ops.render.render(write_still=True)

def main():
    res = {'v': 1, 'q': Q, 'p': {}}
    outs = {}
    for name in ORDER:
        o, _ = export(name); res['p'][name] = o; outs[name] = o
    json.dump(res, open(OUT, 'w'), separators=(',', ':'))
    print('Datei %.0f KB, %d Teile, %d Dreiecke' % (os.path.getsize(OUT) / 1024, len(res['p']), sum(v['tri'] for v in res['p'].values())))
    if PREV: vorschau({**outs, 'foot': outs['foot']}, PREV)

main()
