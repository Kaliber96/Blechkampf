# Baut die Roboter des Spiels (JSON aus export-roboter.js) in Blender nach.
# Koordinaten: three.js (y oben, Roboter schaut nach +x) → Blender (z oben, Roboter schaut nach +x): (x,y,z) → (x,-z,y)
import bpy, json, math, os, base64
from mathutils import Matrix, Vector, Quaternion

C = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
Ci = C.inverted()
conj = lambda M: C @ M @ Ci
def lin(c):  # sRGB-Zahl 0..1 → linear
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
def hexrgb(h):
    return (lin((h >> 16 & 255) / 255), lin((h >> 8 & 255) / 255), lin((h & 255) / 255), 1)

_cache = {}

def bild(url, ordner, key):
    if key in _cache: return _cache[key]
    p = os.path.join(ordner, key + '.png')
    with open(p, 'wb') as f: f.write(base64.b64decode(url.split(',', 1)[1]))
    im = bpy.data.images.load(p); im.pack(); _cache[key] = im; return im

def stoff(m, nm, tex, ordner, farbe=None, emis=1.0):
    """Principled für Standard-/Physical-Stoffe, Emission für Basic. farbe: optionaler Ersatz der Grundfarbe (Hex)."""
    ma = bpy.data.materials.new(nm); ma.use_nodes = True
    nt = ma.node_tree; nt.nodes.clear(); out = nt.nodes.new('ShaderNodeOutputMaterial')
    if m['type'] == 'MeshBasicMaterial':
        if m['map'] >= 0:
            em = nt.nodes.new('ShaderNodeEmission'); t = nt.nodes.new('ShaderNodeTexImage')
            t.image = bild(tex[m['map']]['url'], ordner, nm + 'tex'); t.interpolation = 'Linear'
            nt.links.new(t.outputs['Color'], em.inputs['Color']); em.inputs['Strength'].default_value = 1.6 * emis
            nt.links.new(em.outputs[0], out.inputs[0])
        else:
            em = nt.nodes.new('ShaderNodeEmission'); em.inputs['Color'].default_value = hexrgb(m['color']); em.inputs['Strength'].default_value = 1.0
            nt.links.new(em.outputs[0], out.inputs[0])
        return ma
    b = nt.nodes.new('ShaderNodeBsdfPrincipled'); nt.links.new(b.outputs[0], out.inputs[0])
    b.inputs['Base Color'].default_value = hexrgb(farbe if farbe is not None else m['color'])
    b.inputs['Roughness'].default_value = m['rough']; b.inputs['Metallic'].default_value = m['metal']
    if m['type'] == 'MeshPhysicalMaterial':
        b.inputs['Coat Weight'].default_value = 0.6; b.inputs['Coat Roughness'].default_value = 0.1
    if m['emissive'] and m['ei'] > 0:
        b.inputs['Emission Color'].default_value = hexrgb(m['emissive']); b.inputs['Emission Strength'].default_value = m['ei'] * 7 * emis
    return ma

def roboter(pfad, name, ordner, farbe_koerper=None, nur_sichtbar=True):
    """Liest die JSON-Datei, baut alle Knoten. Rückgabe: dict mit 'root' und den benannten Teilen (Objekte)."""
    d = json.load(open(pfad))
    objs = []
    for n in d['nodes']:
        if n['type'] == 'mesh' and 'geo' in n:
            g = d['geos'][n['geo']]; pos = g['pos']
            vs = [(pos[i], -pos[i + 2], pos[i + 1]) for i in range(0, len(pos), 3)]
            idx = g['idx'] if g['idx'] else list(range(len(vs)))
            fs = [tuple(idx[i:i + 3]) for i in range(0, len(idx), 3)]
            me = bpy.data.meshes.new('%s_m%d' % (name, n['i'])); me.from_pydata(vs, [], fs); me.update()
            if g['nor']:
                nr = g['nor']; me.use_auto_smooth = True
                try: me.normals_split_custom_set_from_vertices([(nr[i], -nr[i + 2], nr[i + 1]) for i in range(0, len(nr), 3)])
                except Exception as e: print('normals', e)
            me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
            if g['uv']:
                uv = me.uv_layers.new(name='UV'); u = g['uv']
                for lp in me.loops: uv.data[lp.index].uv = (u[lp.vertex_index * 2], u[lp.vertex_index * 2 + 1])
            o = bpy.data.objects.new('%s_%d' % (name, n['i']), me)
            m = d['mats'][n['mat']]
            fk = farbe_koerper if (farbe_koerper is not None and m['type'] == 'MeshPhysicalMaterial') else None
            me.materials.append(stoff(m, '%s_s%d' % (name, n['mat']), d['tex'], ordner, fk))
            o['mat_typ'] = m['type']
        else:
            o = bpy.data.objects.new('%s_%d' % (name, n['i']), None); o.empty_display_size = 0.05
        bpy.context.scene.collection.objects.link(o)
        o.rotation_mode = 'QUATERNION'
        q = n['q']; M = Matrix.LocRotScale(Vector(n['pos']), Quaternion((q[3], q[0], q[1], q[2])), Vector(n['sc']))
        o['M3'] = [list(r) for r in M]  # Grundstellung (three-Raum)
        o.matrix_basis = conj(M)
        objs.append(o)
        if not n['vis']: o.hide_render = True; o.hide_viewport = True
    for n in d['nodes']:
        if n['par'] >= 0: objs[n['i']].parent = objs[n['par']]
    # Teile ohne Nutzen für den Film (Schild, Blob-Schatten) ausblenden – Blender wirft echte Schatten
    for i in (31, 32):
        if i < len(objs): objs[i].hide_render = True
    teile = {k: objs[v] for k, v in d['parts'].items()}
    teile['root'] = objs[0]; teile['alle'] = objs; teile['mz'] = d['mz']
    return teile

def grund(o):
    """Grundstellung eines Knotens (three-Raum)"""
    return Matrix(o['M3'])

def setze(o, extra3):
    """Knoten = Grundstellung · extra (beides im three-Raum, extra in Knoten-Koordinaten)"""
    o.matrix_basis = conj(grund(o) @ extra3)
