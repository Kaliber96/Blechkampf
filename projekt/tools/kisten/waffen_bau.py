# Baut die 11 Waffen des Spiels in Blender und schreibt sie als kleine Datei fürs Spiel (waffen.json).
#   blender -b -P waffen_bau.py -- <ausgabe.json> [id ...] [--vorschau ordner]
#   ohne id: alle Waffen; mit --vorschau: je Waffe zwei Bilder (Seite, schräg) in den Ordner
# Koordinaten wie im Spiel: y nach oben, Mündung zeigt nach -z. Die Maße (Gehäuse, Lauf, Griff ...) halten sich an WSPEC im Spiel,
# damit Aufsätze (Visier, Mündung, Magazin, Griff) und Kugeln an der richtigen Stelle sitzen. Rollen und Arten: siehe w_teile.py
import bpy, bmesh, math, json, sys, os, base64, struct, importlib
from mathutils import Vector, Matrix
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import kisten_bau as K
from kisten_bau import bvh_of, fertig
import w_teile as T
K.Q = 1.0 / 32767          # Wertebereich der Ecken ±1 m (lange Waffen, Feinteile über die ganze Länge); Genauigkeit 0,03 mm

ARGV = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
OUT = ARGV[0] if ARGV else os.path.join(HERE, 'waffen.json')
PREV = None
ids = []
i = 1
while i < len(ARGV):
    if ARGV[i] == '--vorschau': PREV = ARGV[i + 1]; i += 2
    else: ids.append(ARGV[i]); i += 1

GUNS = {}
for mod in ('w_pistolen', 'w_gewehre', 'w_lang'):
    if os.path.exists(os.path.join(HERE, mod + '.py')):
        GUNS.update(importlib.import_module(mod).GUNS)
ORDER = ['blaster', 'pistol', 'deagle', 'smg', 'shotgun', 'ak', 'm4', 'sniper', 'rpg', 'jagd', 'lmg']
CENTER = {'hand': 1, 'stock': 1, 'grip': 1, 'mag': 1, 'tip': 1}     # Teile, die um ihre eigene Mitte gebaut sind (drehen, wippen, verschieben)

def bbox(bms):
    pts = [v.co for b in bms for v in b.verts]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return mn, mx

# br = Laufradius, by = Höhe der Laufachse, ez = wo bei „langer Lauf“ (Aufsatz 1) die 9 cm Verlängerung ansetzen (Standard: be)
EXTRA = {'pistol': {'br': .0078, 'by': .0072}, 'deagle': {'br': .0165, 'by': .0094}, 'blaster': {'by': .01}, 'smg': {'br': .0105, 'by': .0079},
         'ak': {'br': .0135, 'by': .0084}, 'm4': {'br': .0105, 'by': .0084}, 'lmg': {'br': .0182, 'by': .0106}, 'shotgun': {'br': .0165, 'by': .0084},
         'sniper': {'br': .0155, 'by': .0084}, 'rpg': {'br': .0505, 'by': .0096, 'ez': -.49}, 'jagd': {'br': .0125, 'by': .0077}}

def export(gid):
    w, meta = GUNS[gid]()
    meta.update(EXTRA.get(gid, {}))
    parts = w.P
    bvh = bvh_of(parts, ground=False)
    groups = {}
    for role, art, b in parts: groups.setdefault((role, art), []).append(b)
    out = {'muz': meta['muz'], 'be': meta['be'], 'p': []}
    for k in ('cell', 'stripe', 'info', 'br', 'by', 'ez'):
        if k in meta: out[k] = meta[k]
    tv = tt = 0
    for (role, art), bms in sorted(groups.items()):
        mn, mx = bbox(bms); mid = (mn + mx) / 2
        # jedes Teil um seine eigene Mitte (der Wertebereich der Ecken ist ±0,5 m); Gehäuse nur in z (wskExtra rechnet mit y = 0)
        c = Vector((0, 0, mid.z)) if (role == 'shell' and art == 0) else mid
        d, (nv, nt) = fertig(role, 0, bms, bvh, c)
        d['c'] = [round(c.x, 5), round(c.y, 5), round(c.z, 5)]
        if art: d['f'] = art
        out['p'].append(d); tv += nv; tt += nt
    out['tri'] = tt
    print('%-8s Ecken %5d  Dreiecke %5d' % (gid, tv, tt))
    return out, parts

def hexc(h): return [pow(int(h[i:i + 2], 16) / 255, 2.2) for i in (1, 3, 5)] + [1]

def mat(col, rough, metal):
    m = bpy.data.materials.new('m'); m.use_nodes = True; nt = m.node_tree; bs = nt.nodes['Principled BSDF']
    bs.inputs['Base Color'].default_value = col; bs.inputs['Roughness'].default_value = rough; bs.inputs['Metallic'].default_value = metal
    a = nt.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'ao'
    mx = nt.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'; mx.inputs[0].default_value = 1; mx.inputs[6].default_value = col
    nt.links.new(a.outputs[0], mx.inputs[7]); nt.links.new(mx.outputs[2], bs.inputs['Base Color']); return m

def vorschau(gid, out, folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 28; sc.cycles.device = 'CPU'; sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = 1100, 520
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.22, .24, .3, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.0
    R = {'shell': mat((.06, .065, .075, 1), .35, .85), 'hand': mat((.45, .24, .09, 1), .55, .05), 'stock': mat((.45, .24, .09, 1), .55, .05),
         'body': mat((.03, .03, .035, 1), .5, .3), 'grip': mat((.03, .03, .035, 1), .6, .1), 'mag': mat((.55, .24, .08, 1), .5, .1),
         'metal': mat((.5, .52, .56, 1), .28, .9), 'tip': mat((.5, .52, .56, 1), .28, .9), 'dk': mat((.01, .01, .012, 1), .6, .2), 'gl': mat((1, .05, .03, 1), .4, 0)}
    for n in R['gl'].node_tree.nodes:
        if n.type == 'BSDF_PRINCIPLED': n.inputs['Emission Color'].default_value = (1, .08, .05, 1); n.inputs['Emission Strength'].default_value = 4
    root = bpy.data.objects.new('r', None); sc.collection.objects.link(root); root.rotation_euler = (math.pi / 2, 0, 0)
    mn = Vector((9, 9, 9)); mx = Vector((-9, -9, -9))
    for d in out['p']:
        nv = d['n']; dq = lambda f, fmt, n: struct.unpack('<%d%s' % (n, fmt), base64.b64decode(d[f]))
        Pp = dq('p', 'h', nv * 3); Nn = dq('m', 'b', nv * 3); A = dq('a', 'B', nv); I = dq('i', 'H', len(base64.b64decode(d['i'])) // 2)
        c = Vector(d['c']); Q = K.Q
        co = [Vector((Pp[3 * i] * Q, Pp[3 * i + 1] * Q, Pp[3 * i + 2] * Q)) + c for i in range(nv)]
        for p in co:
            for a in range(3): mn[a] = min(mn[a], p[a]); mx[a] = max(mx[a], p[a])
        me = bpy.data.meshes.new('m'); me.from_pydata(co, [], [tuple(I[j:j + 3]) for j in range(0, len(I), 3)]); me.update()
        me.normals_split_custom_set_from_vertices([Vector((Nn[3 * i], Nn[3 * i + 1], Nn[3 * i + 2])).normalized() for i in range(nv)])
        ca = me.color_attributes.new('ao', 'FLOAT_COLOR', 'POINT')
        for i in range(nv): ca.data[i].color = (A[i] / 255,) * 3 + (1,)
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
        ob = bpy.data.objects.new('p', me); sc.collection.objects.link(ob); ob.parent = root; me.materials.append(R[d['r']])
    cen = Vector((( mn.x + mx.x) / 2, -(mn.z + mx.z) / 2, (mn.y + mx.y) / 2))     # Spiel -> Blender (x, -z, y)
    size = max(mx.x - mn.x, mx.y - mn.y, mx.z - mn.z)
    g = bpy.data.objects.new('g', bpy.data.meshes.new('g')); gm = bmesh.new(); bmesh.ops.create_grid(gm, x_segments=1, y_segments=1, size=8); gm.to_mesh(g.data); gm.free(); sc.collection.objects.link(g)
    g.location = (0, 0, mn.y - .02); gmat = bpy.data.materials.new('f'); gmat.use_nodes = True; gmat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.08, .085, .1, 1); g.data.materials.append(gmat)
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 60
    for loc, e in (((cen.x + 1.5, cen.y - 1.5, 2.2), 700), ((cen.x - 2, cen.y + 1.2, 1.6), 260)):
        l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'AREA')); l.data.energy = e; l.data.size = 2; l.location = loc
        l.rotation_euler = (math.radians(55), 0, math.radians(30)); sc.collection.objects.link(l)
    os.makedirs(folder, exist_ok=True)
    for name, dirv, dist in (('seite', Vector((1, 0, .12)), 3.1), ('schraeg', Vector((.75, -.9, .5)), 3.2), ('vorn', Vector((.25, 1, .22)), 3.4)):
        cam.location = cen + dirv.normalized() * size * dist
        cam.rotation_euler = (cen - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(folder, '%s-%s.png' % (gid, name)); bpy.ops.render.render(write_still=True)

def main():
    want = ids or [g for g in ORDER if g in GUNS]
    res = {'v': 2, 'q': K.Q, 'k': {}}
    outs = {}
    for gid in want:
        o, parts = export(gid); res['k'][gid] = o; outs[gid] = o
    if not ids and os.path.exists(OUT) and False: pass
    if ids and os.path.exists(OUT):                       # einzelne Waffen in eine vorhandene Datei einsetzen
        try:
            alt = json.load(open(OUT)); alt['k'].update(res['k']); res = alt
        except Exception as e: print('vorhandene Datei nicht lesbar:', e)
    json.dump(res, open(OUT, 'w'), separators=(',', ':'))
    print('Datei %.0f KB, %d Waffen, %d Dreiecke' % (os.path.getsize(OUT) / 1024, len(res['k']), sum(v['tri'] for v in res['k'].values())))
    if PREV:
        for gid in want: vorschau(gid, outs[gid], PREV)

main()
