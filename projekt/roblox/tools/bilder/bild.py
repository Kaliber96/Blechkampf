# Zeichnet die Teile, die der Roblox-Code baut (Liste aus tools/bilder/teile.sh), in Blender. NÄHERUNG: Roblox' eigenes Licht, Schatten und
# Materialoberflächen (Future-Beleuchtung, Gras-, Metall-Körnung …) gibt es hier nicht – man sieht Lage, Größe, Form und Farbe der Teile.
# Braucht Blender (geprüft mit 4.0).  Aufruf:
#   blender -b -P tools/bilder/bild.py -- teile.txt <Ordner für Bilder> m1:uebersicht m1:auge m1:auge2 r2:vorn r2:hinten w6:seite w6:vorn ...
# Marken: m1 … m20 Karten, m99 Raketenfeld, m100 Lobby, r1 … r6 Roboter, w1 … w11 Waffen.  Feiner rechnen: BL_SAMPLES=64 (Vorgabe 32), Kerne: BL_THREADS.
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix
A = sys.argv[sys.argv.index('--') + 1:]
SRC, OUTD, JOBS = A[0], A[1], A[2:]
PI = math.pi
S4 = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))      # Roblox (x,y,z) → Blender (x,-z,y)
parts, maps = {}, {}
for ln in open(SRC, encoding='utf-8'):
    f = ln.rstrip('\n').split('|')
    if f[0] == 'P': parts.setdefault(f[1], []).append(f[2:])
    elif f[0] == 'M': maps['m' + f[1]] = f[2:]

def mk_cube():
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0); me = bpy.data.meshes.new('cube'); bm.to_mesh(me); bm.free(); return me
def mk_cyl():
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=.5, radius2=.5, depth=1.0)
    bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(PI / 2, 3, 'Y'), verts=bm.verts)        # Achse x wie bei Roblox
    me = bpy.data.meshes.new('cyl'); bm.to_mesh(me); bm.free(); [setattr(p, 'use_smooth', True) for p in me.polygons]; return me
def mk_ball():
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=16, radius=.5); me = bpy.data.meshes.new('ball'); bm.to_mesh(me); bm.free()
    [setattr(p, 'use_smooth', True) for p in me.polygons]; return me

# Roboter-Teile 1:1 sichtbar machen; Material → grobe Oberfläche (Metall, Rauheit, Leuchten)
MAT = {'Neon': (0, .5, 1), 'Metal': (.85, .35, 0), 'DiamondPlate': (.8, .4, 0), 'CorrodedMetal': (.6, .6, 0), 'SmoothPlastic': (0, .25, 0), 'Plastic': (0, .45, 0),
       'Glass': (0, .05, 0), 'ForceField': (0, .3, 1), 'Ice': (0, .1, 0), 'Foil': (.9, .25, 0), 'Slate': (0, .7, 0), 'Rock': (0, .9, 0), 'Concrete': (0, .85, 0),
       'Brick': (0, .85, 0), 'Sand': (0, 1, 0), 'Grass': (0, 1, 0), 'Wood': (0, .75, 0), 'WoodPlanks': (0, .75, 0), 'Marble': (0, .2, 0), 'Granite': (0, .6, 0), 'Cobblestone': (0, .9, 0)}
def hsv_mat(cache, name, col, tr):
    key = (name, tuple(round(c, 3) for c in col), round(tr, 2))
    if key in cache: return cache[key]
    met, rough, em = MAT.get(name, (0, .5, 0))
    m = bpy.data.materials.new('m'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    lin = [pow(c, 2.2) for c in col]
    b.inputs['Base Color'].default_value = lin + [1]; b.inputs['Metallic'].default_value = met; b.inputs['Roughness'].default_value = rough
    if em: b.inputs['Emission Color'].default_value = lin + [1]; b.inputs['Emission Strength'].default_value = 3.0
    if tr > .02: b.inputs['Alpha'].default_value = 1 - tr
    cache[key] = m; return m

def szene(tag, th_clock):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = int(os.environ.get('BL_SAMPLES', '32')); sc.cycles.device = 'CPU'; sc.cycles.use_denoising = False
    sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('BL_THREADS', '4'))
    me = {'Block': mk_cube(), 'Cylinder': mk_cyl(), 'Ball': mk_ball()}; cache = {}
    for k in me.values(): k.materials.append(bpy.data.materials.new('leer'))
    n = 0
    for p in parts[tag]:
        name, shape, mat = p[0], p[1].split('.')[-1], p[2].split('.')[-1]
        v = [float(x) for x in p[3:]]
        sx, sy, sz, px, py, pz = v[0:6]; r, u, b = Vector(v[6:9]), Vector(v[9:12]), Vector(v[12:15]); col, tr = v[15:18], v[18]
        if tr >= .95: continue
        Mrb = Matrix(((r.x, u.x, b.x, px), (r.y, u.y, b.y, py), (r.z, u.z, b.z, pz), (0, 0, 0, 1)))
        ob = bpy.data.objects.new(name, me.get(shape, me['Block'])); sc.collection.objects.link(ob)
        ob.matrix_world = S4 @ Mrb @ Matrix.Diagonal((sx, sy, sz, 1))
        mt = hsv_mat(cache, mat, col, tr)
        ob.material_slots[0].link = 'OBJECT'; ob.material_slots[0].material = mt
        n += 1
    # Glühen wie Roblox' Bloom: Glare-Knoten (Näherung)
    sc.use_nodes = True
    nt = sc.node_tree
    for n_ in list(nt.nodes): nt.nodes.remove(n_)
    rl = nt.nodes.new('CompositorNodeRLayers'); gl = nt.nodes.new('CompositorNodeGlare'); co = nt.nodes.new('CompositorNodeComposite')
    gl.glare_type = 'FOG_GLOW'; gl.quality = 'MEDIUM'; gl.threshold = float(os.environ.get('BL_GLARE_T', '1.2')); gl.size = 7; gl.mix = float(os.environ.get('BL_GLARE_MIX', '-0.3'))
    nt.links.new(rl.outputs['Image'], gl.inputs['Image']); nt.links.new(gl.outputs['Image'], co.inputs['Image'])
    night = th_clock < 5 or th_clock > 21
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; bg = w.node_tree.nodes['Background']
    bg.inputs[0].default_value = (.01, .015, .04, 1) if night else (.45, .62, .9, 1); bg.inputs[1].default_value = .6 if night else 1.0
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); sun.data.energy = 1.0 if night else 3.4
    sun.data.color = (.6, .7, 1) if night else (1, .93, .8)
    ang = (th_clock - 6) / 12 * PI if not night else 1.0
    sun.rotation_euler = (math.radians(55), 0, math.radians(30 + 20 * math.sin(ang)))
    sc.collection.objects.link(sun)
    return sc, n

def kamera(sc, ort, ziel, fov=70, res=(960, 540)):
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.sensor_fit = 'VERTICAL'; cam.data.angle_y = math.radians(fov); cam.data.clip_end = 1000
    cam.location = ort; cam.rotation_euler = (Vector(ziel) - Vector(ort)).to_track_quat('-Z', 'Y').to_euler()
    sc.render.resolution_x, sc.render.resolution_y = res

def box(tag):
    xs, ys, zs = [], [], []
    for p in parts[tag]:
        v = [float(x) for x in p[3:]]; xs.append(v[3]); ys.append(v[4]); zs.append(v[5])
    return (min(xs), max(xs)), (min(ys), max(ys)), (min(zs), max(zs))

os.makedirs(OUTD, exist_ok=True)
for job in JOBS:
    tag, ansicht = job.split(':')
    clock = 14.0   # Roblox-Licht lässt sich hier nicht nachbilden: für alle Karten gleiches Tageslicht (nur Form, Lage, Farbe der Teile)
    sc, n = szene(tag, clock)
    if tag in maps:
        W, H = float(maps[tag][2]), float(maps[tag][3])
        if ansicht == 'uebersicht': kamera(sc, (0, -H * .95, H * .85), (0, 0, 2), 50)
        elif ansicht == 'auge': kamera(sc, (-W * .43, -H * .12, 3.7), (W * .1, 0, 2.2), 70)
        elif ansicht == 'auge2': kamera(sc, (W * .40, H * .20, 3.7), (-W * .1, -H * .05, 2.0), 70)
    elif tag.startswith('r'):
        g = bpy.data.objects.new('g', bpy.data.meshes.new('g')); bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=30); bm.to_mesh(g.data); bm.free(); sc.collection.objects.link(g)
        gm = bpy.data.materials.new('gm'); gm.use_nodes = True; gm.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (.08, .09, .11, 1); g.data.materials.append(gm)
        kamera(sc, (7.5, -8.5, 5.0) if ansicht == 'vorn' else (-8, -7, 4.6), (0, 0, 2.2), 35, (640, 700))
    else:
        g = None
        (x0, x1), (y0, y1), (z0, z1) = box(tag)
        c = Vector(((x0 + x1) / 2, -(z0 + z1) / 2, (y0 + y1) / 2))
        kamera(sc, c + (Vector((3.2, 0, 0.4)) if ansicht == 'seite' else Vector((0, -3.2, 0.6))), c, 35, (900, 480))
    sc.render.filepath = os.path.join(OUTD, '%s-%s.png' % (tag, ansicht)); bpy.ops.render.render(write_still=True)
    print('GEZEICHNET', tag, ansicht, n, 'Teile')
