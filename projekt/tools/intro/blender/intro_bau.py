# Baut das Intro-Video von Blechduell in Blender (Cycles) – Arena, Roboter, Kampf, Kamera – und schreibt EXR-Bilder.
# Aufruf: blender -b -P intro_bau.py -- <Ordner> [--frames 1-157] [--res 1280x720] [--spp 32] [--meta]
import bpy, sys, os, math, random, json, time
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
import roboter as R, ablauf as AB
from mathutils import Vector, Matrix, Quaternion

args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
def opt(n, d=None):
    return args[args.index(n) + 1] if n in args else d
OUT = args[0]
ROBDIR = opt('--rob', os.path.join(here, 'rob'))
TEXDIR = os.path.join(OUT, 'tex'); os.makedirs(TEXDIR, exist_ok=True)
fa, fb = [int(x) for x in opt('--frames', '1-%d' % AB.NF).split('-')]
W, H = [int(x) for x in opt('--res', '1280x720').split('x')]
SPP = int(opt('--spp', '32')); FOG = float(opt('--fog', '0'))
random.seed(7)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = SPP; sc.cycles.use_denoising = False
sc.cycles.max_bounces = 6; sc.cycles.diffuse_bounces = 3; sc.cycles.glossy_bounces = 4; sc.cycles.transmission_bounces = 2; sc.cycles.volume_bounces = int(opt('--vb', '1'))
sc.cycles.sample_clamp_indirect = 8; sc.cycles.sample_clamp_direct = 0; sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = 0.02
sc.cycles.volume_step_rate = float(opt('--vs','1.5')); sc.cycles.volume_max_steps = 64
sc.cycles.caustics_reflective = False; sc.cycles.caustics_refractive = False
sc.render.resolution_x = W; sc.render.resolution_y = H; sc.render.resolution_percentage = 100
sc.render.fps = AB.FPS; sc.frame_start = 1; sc.frame_end = AB.NF
sc.render.use_motion_blur = True; sc.render.motion_blur_shutter = 0.4
sc.render.threads_mode = 'AUTO'
sc.view_settings.view_transform = 'Filmic'
vl = bpy.context.view_layer; vl.cycles.denoising_store_passes = True; vl.use_pass_z = True

# ------------------------------------------------------------------ Stoffe
def emit(name, col, strength):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    e = nt.nodes.new('ShaderNodeEmission'); e.inputs['Color'].default_value = (*[R.lin(c) for c in col], 1); e.inputs['Strength'].default_value = strength
    o = nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(e.outputs[0], o.inputs[0]); return m
def strength_node(m):
    return [n for n in m.node_tree.nodes if n.type == 'EMISSION'][0].inputs['Strength']
def metall(name, col, rough=0.3, metal=0.8):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*[R.lin(c) for c in col], 1); b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal; return m
def key(prop, frame, value=None):
    if value is not None: prop.default_value = value
    prop.keyframe_insert('default_value', frame=frame)
def obj(name, me, mat=None, loc=(0, 0, 0)):
    o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); o.location = loc
    if mat: o.data.materials.append(mat)
    return o
def prim(kind, name, mat, loc=(0, 0, 0), **kw):
    getattr(bpy.ops.mesh, 'primitive_%s_add' % kind)(location=loc, **kw); o = bpy.context.object; o.name = name
    if mat: o.data.materials.append(mat)
    for p in o.data.polygons: p.use_smooth = kind in ('uv_sphere', 'cylinder', 'torus', 'ico_sphere')
    return o

# ------------------------------------------------------------------ Welt: Himmel mit Wolken (Nishita), Landschaft siehe landschaft.py
import landschaft as LS, types
LS.himmel(sc, AB.NF, sonne_hoehe=float(opt('--sonne', '24')), sonne_dreh=float(opt('--dreh', '215')), staerke=float(opt('--himmel', '0.5')), staub=float(opt('--staub', '0.8')))

# ------------------------------------------------------------------ Arena
boden_m = bpy.data.materials.new('boden'); boden_m.use_nodes = True; nt = boden_m.node_tree; b = nt.nodes['Principled BSDF']
b.inputs['Base Color'].default_value = (0.012, 0.016, 0.026, 1); b.inputs['Roughness'].default_value = 0.16; b.inputs['Metallic'].default_value = 0.7
br = nt.nodes.new('ShaderNodeTexBrick'); br.inputs['Scale'].default_value = 1.1; br.inputs['Mortar Size'].default_value = 0.012; br.inputs['Bias'].default_value = 0; br.inputs['Brick Width'].default_value = 1.0; br.inputs['Row Height'].default_value = 1.0
br.inputs['Color1'].default_value = (1, 1, 1, 1); br.inputs['Color2'].default_value = (0.9, 0.9, 0.9, 1); br.inputs['Mortar'].default_value = (0, 0, 0, 1); br.offset = 0.0
tc = nt.nodes.new('ShaderNodeTexCoord'); nt.links.new(tc.outputs['Object'], br.inputs['Vector'])
bump = nt.nodes.new('ShaderNodeBump'); bump.inputs['Strength'].default_value = 0.6; bump.inputs['Distance'].default_value = 0.02; nt.links.new(br.outputs['Fac'], bump.inputs['Height']); nt.links.new(bump.outputs[0], b.inputs['Normal'])
nz = nt.nodes.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 6; nz.inputs['Detail'].default_value = 6; nt.links.new(tc.outputs['Object'], nz.inputs['Vector'])
cr_ = nt.nodes.new('ShaderNodeValToRGB'); cr_.color_ramp.elements[0].position = 0.35; cr_.color_ramp.elements[1].position = 0.75; nt.links.new(nz.outputs['Fac'], cr_.inputs['Fac'])
mr = nt.nodes.new('ShaderNodeMapRange'); mr.inputs['To Min'].default_value = 0.10; mr.inputs['To Max'].default_value = 0.34; nt.links.new(cr_.outputs[0], mr.inputs['Value']); nt.links.new(mr.outputs[0], b.inputs['Roughness'])
boden = prim('circle', 'boden', boden_m, vertices=128, radius=LS.PLATTE, fill_type='NGON')

NEON = (0.23, 0.69, 1.0)
ringe = []
for i, rr in enumerate((2.4, 5.2, 8.4)):
    m = emit('ring%d' % i, NEON, 0.0); o = prim('torus', 'ring%d' % i, m, loc=(0, 0, 0.004), major_radius=rr, minor_radius=0.022, major_segments=96, minor_segments=8); o.scale.z = 0.25; ringe.append(m)
lane = emit('lane', NEON, 0.0)
for sgn in (-1, 1):
    o = prim('cube', 'lane', lane, loc=(0, sgn * 0.0, 0.004), size=1); o.scale = (13, 0.012, 0.004); break
pil = []
sockel = metall('pil', (0.006, 0.008, 0.012), 0.9, 0.0)
rand_m = metall('rand', (0.02, 0.025, 0.035), 0.35, 0.8)
prim('torus', 'rand', rand_m, loc=(0, 0, 0.02), major_radius=LS.PLATTE, minor_radius=0.12, major_segments=128, minor_segments=10)
# Sockel im See: dunkler Stahlzylinder mit Deck-Ring (Pylonen stehen darauf) und Leuchtkante am Wasser
prim('cylinder', 'sockel', rand_m, loc=(0, 0, -3.004), radius=LS.PLATTE + 1.7, depth=6.0, vertices=128)
m = emit('kante', NEON, 0.0); o = prim('torus', 'kante', m, loc=(0, 0, -0.04), major_radius=LS.PLATTE + 1.7, minor_radius=0.04, major_segments=128, minor_segments=8); ringe.append(m)
NP = 12
for i in range(NP):
    a = i / NP * 2 * math.pi + 0.18; rr = LS.PLATTE + 0.7; x, y = rr * math.cos(a), rr * math.sin(a)
    p = prim('cylinder', 'pylone%d' % i, sockel, loc=(x, y, 1.5), radius=0.34, depth=3.0, vertices=24)
    m = emit('pil%d' % i, NEON, 0.0); pil.append(m)
    for k in (-1, 1):                                  # zwei Leuchtstreifen, zur Mitte gedreht
        ang = a + math.pi + k * 0.55; s_ = prim('cube', 'str', m, loc=(x + 0.35 * math.cos(ang), y + 0.35 * math.sin(ang), 1.5), size=1); s_.scale = (0.05, 0.05, 2.6); s_.rotation_euler.z = ang
    c = prim('cylinder', 'kappe', m, loc=(x, y, 3.04), radius=0.38, depth=0.07, vertices=24)
# Landschaft: Berge, See, Wiese, Bäume, Felsen, Gras
H = types.SimpleNamespace(obj=obj, prim=prim)
wasser_map = LS.gelaende(sc, H, n_baeume=int(opt('--baeume', '1500')))
if opt('--gras', '90000') != '0': LS.gras(sc, int(opt('--gras', '90000')))
# große, weiche Lichtflächen hinter den Roboterseiten (Farbe der Mannschaft) für Kantenlicht
lichter = []
def licht(name, typ, loc, energy, col, size=1.0, tgt=None, spot=None):
    l = bpy.data.lights.new(name, typ); l.color = col; l.energy = energy
    if typ == 'AREA': l.size = size
    if typ == 'SPOT': l.spot_size = spot or 0.9; l.spot_blend = 0.6; l.shadow_soft_size = size
    if typ == 'POINT': l.shadow_soft_size = size
    o = obj(name, l, loc=loc)
    if tgt:
        d = (Vector(tgt) - Vector(loc)); o.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    lichter.append((l, energy)); return o
licht('rimA', 'AREA', (-9, -3, 3.2), 5200, (1.0, 0.42, 0.25), 4.0, (-3.5, 0, 0.5))
licht('rimB', 'AREA', (9, 3, 3.2), 5200, (0.3, 0.65, 1.0), 4.0, (3.5, 0, 0.5))
licht('top', 'SPOT', (0, -1.5, 9), 22000, (0.85, 0.9, 1.0), 0.6, (0, 0, 0), 0.55)
licht('frontA', 'AREA', (-1.5, -7.5, 2.5), 140, (1.0, 0.8, 0.7), 3.0, (-3.0, 0, 0.5))
licht('frontB', 'AREA', (1.5, -7.5, 2.5), 140, (0.75, 0.88, 1.0), 3.0, (3.0, 0, 0.5))

# ------------------------------------------------------------------ Roboter
def bau_roboter(name, js, farbe=None):
    r = R.roboter(os.path.join(ROBDIR, js), name, TEXDIR, farbe)
    neon = None; face = None
    for o in r['alle']:
        if o.type == 'MESH' and o.data.materials:
            m = o.data.materials[0]; nodes = m.node_tree.nodes
            pr = [n for n in nodes if n.type == 'BSDF_PRINCIPLED']
            if pr and pr[0].inputs['Emission Strength'].default_value > 0.5: neon = pr[0].inputs['Emission Strength']
            if o is r.get('face'): face = [n for n in nodes if n.type == 'EMISSION'][0].inputs['Strength']
    r['neon'] = neon; r['neon_max'] = neon.default_value if neon else 0; r['face_s'] = face; r['face_max'] = face.default_value if face else 0
    return r
rob = {'A': bau_roboter('A', 'a.json'), 'B': bau_roboter('B', 'b.json')}
for k in rob: rob[k]['root'].rotation_mode = 'QUATERNION'

def mundung(side, ta):
    """Mündung der Waffe zur Handlungszeit (Welt, Blender-Raum) – ohne Objekte zu verändern"""
    s = AB.robot(side, AB.t_of_tau(ta)); c, sn = math.cos(s['yaw']), math.sin(s['yaw'])
    # Waffe sitzt rechts vom Roboter (three z=+0.25 → Blender y=-0.25 im Roboter-Raum), vorn 0.1+0.41, Höhe 0.22
    loc = Vector((0.51, -0.25, 0.22 + s['bob']))
    return Vector((s['x'] + loc.x * c - loc.y * sn, s['y'] + loc.x * sn + loc.y * c, s['h'] + loc.z))

# ------------------------------------------------------------------ Wirkung: Kugeln, Funken, Mündungsfeuer, Welle
KUG = AB.kugeln(mundung)
mA = emit('kugA', (1.0, 0.72, 0.3), 30); mB = emit('kugB', (0.5, 0.92, 1.0), 30)
bullets = []
for (who, t0, t1, p0, p1, art) in KUG:
    o = prim('uv_sphere', 'kugel', mA if who == 'A' else mB, segments=12, ring_count=8, radius=0.07); o.scale = (3.4, 0.55, 0.55)
    o.rotation_mode = 'QUATERNION'; bullets.append((o, who, t0, t1, p0, p1, art))
mf = emit('flash', (1.0, 0.85, 0.5), 60); fl_obj = {}
for who in ('A', 'B'):
    f1 = prim('uv_sphere', 'mf' + who, mf, segments=12, ring_count=8, radius=0.1); f1.scale = (0, 0, 0); fl_obj[who] = f1
    lt = bpy.data.lights.new('mfl' + who, 'POINT'); lt.color = (1, 0.7, 0.4) if who == 'A' else (0.6, 0.85, 1); lt.energy = 0; lt.shadow_soft_size = 0.1
    lo = obj('mfl' + who, lt); fl_obj[who + 'L'] = lt

blast_m = emit('blast', (1.0, 0.9, 0.7), 0)
_nt = blast_m.node_tree; _em = [n for n in _nt.nodes if n.type == 'EMISSION'][0]; _out = [n for n in _nt.nodes if n.type == 'OUTPUT_MATERIAL'][0]
_lw = _nt.nodes.new('ShaderNodeLayerWeight'); _lw.inputs['Blend'].default_value = 0.35; _tr = _nt.nodes.new('ShaderNodeBsdfTransparent'); _mx = _nt.nodes.new('ShaderNodeMixShader')
_nt.links.new(_lw.outputs['Facing'], _mx.inputs['Fac']); _nt.links.new(_em.outputs[0], _mx.inputs[1]); _nt.links.new(_tr.outputs[0], _mx.inputs[2]); _nt.links.new(_mx.outputs[0], _out.inputs[0])
blast = prim('uv_sphere', 'blast', blast_m, loc=(0, 0, 0.5), segments=32, ring_count=16, radius=1.0); blast.scale = (0, 0, 0)
wave_m = emit('wave', (0.8, 0.93, 1.0), 9); wave = prim('torus', 'wave', wave_m, loc=(0, 0, 0.03), major_radius=1.0, minor_radius=0.035, major_segments=96, minor_segments=8); wave.scale = (0, 0, 0)
wave2 = prim('torus', 'wave2', wave_m, loc=(0, 0, 0.03), major_radius=1.0, minor_radius=0.02, major_segments=96, minor_segments=8); wave2.scale = (0, 0, 0)
blast_l = bpy.data.lights.new('blastl', 'POINT'); blast_l.energy = 0; blast_l.color = (1, 0.85, 0.65); blast_l.shadow_soft_size = 0.6; obj('blastl', blast_l, loc=(0, 0, 0.6))

# Funken: kleine leuchtende Kugeln, die durch Bewegungsunschärfe zu Strichen werden. Berechnung von Hand (Schwerkraft, Abprall am Boden)
mS = emit('funke', (1.0, 0.72, 0.28), 11); mSb = emit('funkeb', (0.55, 0.88, 1.0), 11); mSw = emit('funkew', (1.0, 0.95, 0.8), 15)
funken = []
def funkenwurf(ta0, pos, n, speed, mat, up=0.6, spread=1.0, life=(0.5, 1.1), rad=0.016, dirn=None):
    for _ in range(n):
        a = random.uniform(0, 2 * math.pi); e = random.uniform(0.05, 1.0) ** 0.7
        v = Vector((math.cos(a) * (1 - e * up) * spread, math.sin(a) * (1 - e * up) * spread, e * up + 0.2)).normalized() * speed * random.uniform(0.35, 1.0)
        if dirn is not None: v = (dirn * speed * random.uniform(0.4, 1.0) + Vector((random.gauss(0, 0.5), random.gauss(0, 0.5), random.uniform(0.2, 1.4))) * speed * 0.25)
        o = prim('uv_sphere', 'funke', mat, segments=6, ring_count=4, radius=rad * random.uniform(0.7, 1.4)); o.scale = (0, 0, 0)
        lf = random.uniform(*life); funken.append((o, ta0, bahn(Vector(pos), v, lf), lf))
def funkenpos(f, ta):
    o, ta0, traj, life = f
    if ta < ta0 or ta > ta0 + life: return None
    i = min(len(traj) - 1, int((ta - ta0) * 240)); return traj[i], 1 - (ta - ta0) / life
def bahn(p0, v0, life):
    dt = 1 / 240; p = p0.copy(); v = v0.copy(); L = [p.copy()]
    for _ in range(int(life * 240) + 2):
        v.z -= 9.8 * dt; v *= (1 - 0.35 * dt); p += v * dt
        if p.z < 0.012 and v.z < 0: p.z = 0.012; v.z *= -0.38; v.x *= 0.75; v.y *= 0.75
        L.append(p.copy())
    return L

# Einschläge der danebengehenden Kugeln: Funken an der Säule bzw. am Boden
for (o, who, t0, t1, p0, p1, art) in bullets:
    if art == 'vorbei':
        dirn = (p1 - p0).normalized()
        funkenwurf(t1, p1, 34, 7.5, mS if who == 'A' else mSb, spread=1.0, life=(0.5, 1.2), dirn=Vector((-dirn.x * 0.6, -dirn.y * 0.6 - 0.2, 0.3)).normalized())
# Knall
funkenwurf(AB.TAU_BOOM, (0, 0, 0.5), 150, 12.0, mSw, up=0.9, spread=1.0, life=(0.7, 1.7), rad=0.02)
funkenwurf(AB.TAU_BOOM, (0, 0, 0.3), 90, 7.0, mS, up=0.3, spread=1.0, life=(0.8, 1.8), rad=0.018)
funkenwurf(AB.TAU_BOOM, (0, 0, 0.3), 60, 6.0, mSb, up=0.3, spread=1.0, life=(0.8, 1.8), rad=0.018)

# Glut/Staub in der Luft (macht Tiefe, wird in der Nähe der Kamera unscharf)
mG = emit('glut', (1.0, 0.55, 0.2), 14); glut = []
for i in range(70):
    o = prim('uv_sphere', 'glut', mG if i % 3 else mSb, segments=6, ring_count=4, radius=random.uniform(0.012, 0.03))
    glut.append((o, Vector((random.uniform(-8, 8), random.uniform(-0.8, 6), random.uniform(0.2, 5.5))), random.uniform(0.15, 0.5), random.uniform(0, 6.28), random.uniform(0.2, 0.7)))

# ------------------------------------------------------------------ Kamera
cd = bpy.data.cameras.new('kam'); cam = obj('kam', cd); sc.camera = cam; cd.sensor_width = 36; cd.dof.use_dof = True; cd.clip_start = 0.05; cd.clip_end = 4000
fokus = bpy.data.objects.new('fokus', None); sc.collection.objects.link(fokus); cd.dof.focus_object = fokus; cam.rotation_mode = 'QUATERNION'

def blickmatrix(pos, tgt, roll):
    f = (tgt - pos).normalized(); r = f.cross(Vector((0, 0, 1)))
    if r.length < 1e-5: r = Vector((1, 0, 0))
    r.normalize(); u = r.cross(f)
    M = Matrix(((r.x, u.x, -f.x, pos.x), (r.y, u.y, -f.y, pos.y), (r.z, u.z, -f.z, pos.z), (0, 0, 0, 1)))
    return M @ Matrix.Rotation(roll, 4, 'Z')

def setkey(o, frame, loc=None, rot=None, scale=None):
    if loc is not None: o.location = loc; o.keyframe_insert('location', frame=frame)
    if rot is not None: o.rotation_quaternion = rot; o.keyframe_insert('rotation_quaternion', frame=frame)
    if scale is not None: o.scale = scale; o.keyframe_insert('scale', frame=frame)

def rotz3(a): return Matrix.Rotation(a, 4, 'Z')   # Drehung um die Seitenachse des Roboters (three z)
def T3(x, y, z): return Matrix.Translation((x, y, z))
def pose_roboter(side, f, s, ta):
    r = rob[side]; root = r['root']
    q = Quaternion((0, 0, 1), s['yaw']); setkey(root, f, loc=(s['x'], s['y'], s['h']), rot=q)
    # Oberkörper: Neigung nach vorn (Drehung um die three-z-Achse, nach vorn = negativ) + Schweben
    upG = r['upG']; R.setze(upG, T3(0, s['bob'], 0) @ rotz3(-s['lean'])); setkey(upG, f, loc=upG.location, rot=upG.rotation_quaternion, scale=upG.scale)
    for k, a in (('armL', s['armL']), ('armR', s['armR'])):
        o = r[k]; R.setze(o, rotz3(-a)); setkey(o, f, loc=o.location, rot=o.rotation_quaternion)
    g = r['gun']; R.setze(g, T3(-s['rec'], 0, 0)); setkey(g, f, loc=g.location, rot=g.rotation_quaternion)
    an = r['ant']; R.setze(an, rotz3(s['ant'])); setkey(an, f, loc=an.location, rot=an.rotation_quaternion)
    if r['face_s'] is not None: key(r['face_s'], f, r['face_max'] * s['eye'] + 0.02)
    if r['neon'] is not None: key(r['neon'], f, r['neon_max'] * s['neon'] + 0.0)

def lerpq(a, b, u): return a.slerp(b, u)

# ------------------------------------------------------------------ Bilder berechnen und Schlüsselbilder setzen
def bild(t): return 1 + int(round(t * AB.FPS))
t_start = time.time()
TOTAL = AB.NF
for f in range(1, TOTAL + 1):
    t = (f - 1) / AB.FPS; ta = AB.tau(t)
    sA, sB = AB.robot('A', t), AB.robot('B', t)
    pose_roboter('A', f, sA, ta); pose_roboter('B', f, sB, ta)
    pos, tgt, lens, roll, fs = AB.kamera(t, AB.robot)
    M = blickmatrix(pos, tgt, roll); loc, rq, _ = M.decompose(); setkey(cam, f, loc=loc, rot=rq)
    fokus.location = tgt; fokus.keyframe_insert('location', frame=f)
    cd.lens = lens; cd.keyframe_insert('lens', frame=f); cd.dof.aperture_fstop = fs; cd.dof.keyframe_insert('aperture_fstop', frame=f)
    # Licht geht an (Arena schaltet sich von außen nach innen ein)
    on = lambda t0, d: AB.sm((t - t0) / d)
    for i, m in enumerate(pil): key(strength_node(m), f, 11 * on(0.55 + (i % 7) * 0.07, 0.35) + 0.0)
    for i, m in enumerate(ringe): key(strength_node(m), f, 5 * on(0.9 + i * 0.25, 0.5))
    key(strength_node(lane), f, 3.5 * on(1.1, 0.6))
    for l, e in lichter:
        if l.name.startswith('rim'): l.energy = e * on(0.5 if l.name == 'rimA' else 1.6, 0.6); l.keyframe_insert('energy', frame=f)
        elif l.name == 'top': l.energy = e * on(0.9, 0.7); l.keyframe_insert('energy', frame=f)
        else: l.energy = e * on(0.7, 0.8); l.keyframe_insert('energy', frame=f)
    # Mündungsfeuer
    for who in ('A', 'B'):
        pk = 0.0
        for tf, w in AB.SHOTS:
            if w == who and tf <= ta < tf + 0.14: pk = max(pk, 1 - (ta - tf) / 0.14)
        mz = mundung(who, ta); o = fl_obj[who]; o.location = mz; o.keyframe_insert('location', frame=f)
        o.scale = (pk * 1.6 + 0.0,) * 3 if pk > 0 else (0, 0, 0); o.keyframe_insert('scale', frame=f)
        lo = bpy.data.objects['mfl' + who]; lo.location = mz; lo.keyframe_insert('location', frame=f)
        fl_obj[who + 'L'].energy = 900 * pk * pk; fl_obj[who + 'L'].keyframe_insert('energy', frame=f)
    # Kugeln
    for (o, who, t0, t1, p0, p1, art) in bullets:
        if t0 <= ta <= t1:
            u = (ta - t0) / (t1 - t0); p = p0.lerp(p1, u); d = (p1 - p0).normalized()
            setkey(o, f, loc=p, rot=d.to_track_quat('X', 'Z'), scale=(1, 1, 1))
        else:
            setkey(o, f, loc=(0, 0, -50), rot=Quaternion((1, 0, 0, 0)), scale=(0, 0, 0))
    # Funken
    for fk in funken:
        o = fk[0]; r = funkenpos(fk, ta)
        if r: setkey(o, f, loc=r[0], scale=(max(0.05, r[1]),) * 3)
        else: setkey(o, f, loc=(0, 0, -50), scale=(0, 0, 0))
    # Knall: Leuchtkugel, Druckwelle
    tb = ta - AB.TAU_BOOM
    if 0 <= tb < 0.3:
        s = 0.45 * AB.out5(tb / 0.2) + 0.08; blast.scale = (s, s, s); key(strength_node(blast_m), f, 90 * (1 - tb / 0.3) ** 2); blast_l.energy = 22000 * (1 - tb / 0.3) ** 2
    else: blast.scale = (0, 0, 0); key(strength_node(blast_m), f, 0); blast_l.energy = 0
    blast.keyframe_insert('scale', frame=f); blast_l.keyframe_insert('energy', frame=f)
    # Druckwelle: wird ausgeblendet (Helligkeit), nicht auf Größe 0 geschrumpft – sonst verschmiert die Bewegungsunschärfe den schrumpfenden Ring zu einem grauen Kreis
    key(strength_node(wave_m), f, 9.0 * max(0.0, min(1.0, (0.8 - tb) / 0.4)) if tb >= 0 else 0.0)
    for wv, dl, sp in ((wave, 0.0, 6.5), (wave2, 0.12, 4.5)):
        tw = min(max(tb - dl, 0.0), 0.8)
        rr = 0.3 + sp * AB.out5(tw / 0.8) * 1.0; th = max(0.0, 1 - tw / 0.8) ** 2; wv.scale = (rr, rr, th * 1.0 + 0.02)
        wv.location = (0, 0, 0.03 if 0 <= tb < 0.8 else -50)   # außerhalb der Zeit unter dem Boden verstecken (schwarze Leucht-Fläche würde sonst sichtbar bleiben)
        wv.keyframe_insert('scale', frame=f); wv.keyframe_insert('location', frame=f)
    # Glut
    for (o, p0, vs_, ph, am) in glut:
        p = p0 + Vector((math.sin(t * 0.7 + ph) * am, math.cos(t * 0.5 + ph) * am * 0.7, t * vs_))
        p.z = (p.z % 5.8) + 0.1
        vis = AB.sm((t - 0.9) / 0.6)
        setkey(o, f, loc=p, scale=(vis,) * 3)

wasser_map.inputs['Location'].default_value = (4.0, 2.0, 0.0); wasser_map.inputs['Location'].keyframe_insert('default_value', frame=AB.NF)
# alle Kurven linear (die Bilder sind dicht genug, nichts schwingt über)
for a in bpy.data.actions:
    for fc in a.fcurves:
        for kp in fc.keyframe_points: kp.interpolation = 'LINEAR'

# ------------------------------------------------------------------ Ausgabe: drei EXR-Dateien je Bild (Bild, Farbe ohne Licht, Richtung der Flächen) für den Entrauscher
sc.use_nodes = True; nt = sc.node_tree; nt.nodes.clear(); rl = nt.nodes.new('CompositorNodeRLayers')
fo = nt.nodes.new('CompositorNodeOutputFile'); fo.base_path = OUT; fo.format.file_format = 'OPEN_EXR'; fo.format.color_depth = '32'; fo.format.exr_codec = 'ZIP'
fo.file_slots[0].path = 'beauty_'; fo.file_slots.new('albedo_'); fo.file_slots.new('normal_')
fd = nt.nodes.new('CompositorNodeOutputFile'); fd.base_path = OUT; fd.format.file_format = 'OPEN_EXR'; fd.format.color_mode = 'RGB'; fd.format.color_depth = '32'; fd.format.exr_codec = 'ZIP'; fd.file_slots[0].path = 'depth_'
nt.links.new(rl.outputs['Depth'], fd.inputs[0])
nt.links.new(rl.outputs['Image'], fo.inputs[0]); nt.links.new(rl.outputs['Denoising Albedo'], fo.inputs[1]); nt.links.new(rl.outputs['Denoising Normal'], fo.inputs[2])
sc.render.filepath = os.path.join(OUT, 'unused_')
print('AUFBAU fertig in %.1f s' % (time.time() - t_start), flush=True)
if '--meta' in args:
    json.dump(dict(fps=AB.FPS, frames=AB.NF, hold=AB.T_HOLD, end=AB.T_END, boom=AB.T_BOOM, shots=[(AB.t_of_tau(a), w) for a, w in AB.SHOTS], slow=[AB.SLOW0, AB.SLOW1]), open(os.path.join(OUT, 'meta.json'), 'w'))
LISTE = [int(x) for x in opt('--list').split(',')] if opt('--list') else list(range(fa, fb + 1))
KAMS = [[float(x) for x in k.split(',')] for k in opt('--kam').split(';')] if opt('--kam') else []
if KAMS:   # nur zum Entwickeln: feste Kameras x,y,z,zielx,ziely,zielz,brennweite (getrennt durch ;) statt der Filmkamera, ohne Unschärfe; Bild 131, 132, ... (Zeit 5,4 s: Licht an, kein Blitz)
    cam.animation_data_clear(); cd.dof.use_dof = False; LISTE = [130 + i + 1 for i in range(len(KAMS))]
for f in LISTE:
    t0 = time.time(); sc.frame_set(f)
    if KAMS:
        v = KAMS[f - 131]; M = blickmatrix(Vector(v[0:3]), Vector(v[3:6]), 0.0); loc, rq, _ = M.decompose(); cam.location = loc; cam.rotation_quaternion = rq; cd.lens = v[6]
    if os.path.exists(os.path.join(OUT, 'normal_%04d.exr' % f)): continue
    bpy.ops.render.render(write_still=False)
    print('BILD', f, '%.1f s' % (time.time() - t0), flush=True)
