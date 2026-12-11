# Landschaft um die Arena (seit 0.43): Himmel mit Wolken, Berge, See, Wiese mit Gras und Blumen, Bäume, Felsen.
# Blickrichtung des Films im Standbild ist +y: Dort liegen See und die hohen Berge. Alles ist reine Rechnung ohne Zufall außer random.seed (fester Wert in intro_bau.py).
# Aufruf aus intro_bau.py:  LS.himmel(sc, NF)  und  LS.gelaende(sc, H)  (H = Helfer: lin, prim, obj).
import bpy, bmesh, math, random
from mathutils import Vector, noise

SEE_Z = -0.35
SEE_C = (0.0, 70.0); SEE_R = (165.0, 118.0)      # Mittelpunkt und Halbachsen des Sees: die Arena steht mitten darin (Ufer 45 m dahinter, 190 m voraus)
RS = min(SEE_R)                                     # Maßstab: 1 Einheit Abstand ≈ RS Meter
RMAX = 7000.0; NSEG = 720                           # Gelände: Ringnetz bis 7 km, 720 Segmente je Ring, nach außen gröber
PLATTE = 9.8                                        # Radius der Arena-Platte

def sm(a, b, x):
    t = (x - a) / (b - a); t = 0.0 if t < 0 else 1.0 if t > 1 else t; return t * t * (3 - 2 * t)
def klemme(x, a=0.0, b=1.0): return a if x < a else b if x > b else x
def N3(x, y, z): return noise.noise(Vector((x, y, z)))

def seewert(x, y):
    d = math.hypot((x - SEE_C[0]) / SEE_R[0], (y - SEE_C[1]) / SEE_R[1])
    return d + 0.07 * N3(x * 0.011, y * 0.011, 1.7) + 0.03 * N3(x * 0.04, y * 0.04, 4.1)

def ufer(x, y):
    """Abstand zum Ufer in Metern (negativ = im See)"""
    return (seewert(x, y) - 1.0) * RS

def hoehe(x, y):
    r = math.hypot(x, y); a = math.atan2(y, x)
    vorn = max(0.0, math.sin(a))                    # 1 genau voraus (+y), 0 seitlich und dahinter
    dm = ufer(x, y)
    z = 0.5 + (0.30 * N3(x * 0.025, y * 0.025, 0.5) + 0.10 * N3(x * 0.17, y * 0.17, 2.0)) * sm(12, 40, r)   # Wiese: nahe der Arena flach
    c1 = klemme(0.5 + 0.5 * noise.fractal(Vector((x * 0.004, y * 0.004, 5.5)), 0.6, 2.0, 4))
    frei = sm(70, 600, dm)                          # Berge und Hügel bleiben vom See weg
    z += sm(110, 900, r) * (8 + 70 * c1 * c1) * frei                                        # Hügel
    rm = noise.ridged_multi_fractal(Vector((x * 0.0011, y * 0.0011, 7.3)), 1.0, 2.1, 5, 1.0, 2.0)
    m = klemme((rm - 0.25) / 1.15)
    z += (m ** 1.35) * (230 + 780 * vorn * vorn) * sm(1700, 4600, r) * frei                  # Gebirge, vorn am höchsten
    z += (140 + 220 * klemme(0.5 + 0.5 * N3(x * 0.0008, y * 0.0008, 9.0))) * sm(5400, 6900, r)   # Randwall: nie Blick über den Netzrand
    z -= 1.3 * sm(6, -14, dm) + 3.5 * sm(-4, -90, dm)     # Seebecken: Böschung am Ufer, nach innen tiefer
    return z

def lin(c):
    f = lambda v: v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return (f(c[0]), f(c[1]), f(c[2]))

# ---------------------------------------------------------------- Himmel
def himmel(sc, NF, sonne_hoehe=24.0, sonne_dreh=215.0, staerke=0.5, staub=0.8):
    w = bpy.data.worlds.new('himmel'); sc.world = w; w.use_nodes = True; nt = w.node_tree; nt.nodes.clear()
    sk = nt.nodes.new('ShaderNodeTexSky'); sk.sky_type = 'NISHITA'; sk.sun_elevation = math.radians(sonne_hoehe); sk.sun_rotation = math.radians(sonne_dreh)
    sk.air_density = 1.0; sk.dust_density = staub; sk.ozone_density = 1.0; sk.sun_size = math.radians(0.6); sk.sun_intensity = 0.45; sk.sun_disc = True; sk.altitude = 150
    tc = nt.nodes.new('ShaderNodeTexCoord'); mp = nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (1.0, 1.0, 3.2)
    nt.links.new(tc.outputs['Generated'], mp.inputs['Vector'])
    nz = nt.nodes.new('ShaderNodeTexNoise'); nz.noise_dimensions = '3D'; nz.inputs['Scale'].default_value = 2.6; nz.inputs['Detail'].default_value = 8; nz.inputs['Roughness'].default_value = 0.62; nt.links.new(mp.outputs[0], nz.inputs['Vector'])
    nz2 = nt.nodes.new('ShaderNodeTexNoise'); nz2.noise_dimensions = '3D'; nz2.inputs['Scale'].default_value = 7.0; nz2.inputs['Detail'].default_value = 5; nt.links.new(mp.outputs[0], nz2.inputs['Vector'])
    mx = nt.nodes.new('ShaderNodeMixRGB'); mx.blend_type = 'MIX'; mx.inputs['Fac'].default_value = 0.30; nt.links.new(nz.outputs['Fac'], mx.inputs[1]); nt.links.new(nz2.outputs['Fac'], mx.inputs[2])
    rp = nt.nodes.new('ShaderNodeValToRGB'); rp.color_ramp.elements[0].position = 0.50; rp.color_ramp.elements[1].position = 0.70; nt.links.new(mx.outputs[0], rp.inputs['Fac'])
    sep = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Generated'], sep.inputs[0])
    # Wolken nur über dem Horizont: sanft eingeblendet zwischen z=0.04 und 0.30, nach oben dünner
    hb = nt.nodes.new('ShaderNodeMapRange'); hb.inputs['From Min'].default_value = 0.04; hb.inputs['From Max'].default_value = 0.30; nt.links.new(sep.outputs['Z'], hb.inputs['Value'])
    ml = nt.nodes.new('ShaderNodeMath'); ml.operation = 'MULTIPLY'; nt.links.new(rp.outputs['Color'], ml.inputs[0]); nt.links.new(hb.outputs[0], ml.inputs[1])
    # Wolkenfarbe: nahe am Horizont golden, oben bläulich-grau
    cf = nt.nodes.new('ShaderNodeMapRange'); cf.inputs['From Min'].default_value = 0.05; cf.inputs['From Max'].default_value = 0.55; nt.links.new(sep.outputs['Z'], cf.inputs['Value'])
    cc = nt.nodes.new('ShaderNodeMix'); cc.data_type = 'RGBA'; nt.links.new(cf.outputs[0], cc.inputs['Factor'])
    cc.inputs['A'].default_value = (1.8, 1.05, 0.55, 1); cc.inputs['B'].default_value = (0.85, 0.92, 1.15, 1)
    mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; nt.links.new(ml.outputs[0], mix.inputs['Factor']); nt.links.new(sk.outputs[0], mix.inputs['A']); nt.links.new(cc.outputs['Result'], mix.inputs['B'])
    bg = nt.nodes.new('ShaderNodeBackground'); bg.inputs['Strength'].default_value = staerke; nt.links.new(mix.outputs['Result'], bg.inputs[0])
    out = nt.nodes.new('ShaderNodeOutputWorld'); nt.links.new(bg.outputs[0], out.inputs[0])
    # Wolken ziehen langsam
    mp.inputs['Location'].default_value = (0.0, 0.0, 0.0); mp.inputs['Location'].keyframe_insert('default_value', frame=1)
    mp.inputs['Location'].default_value = (0.10, 0.04, 0.0); mp.inputs['Location'].keyframe_insert('default_value', frame=NF)
    return w

# ---------------------------------------------------------------- Stoffe
def stoff(name):
    m = bpy.data.materials.new(name); m.use_nodes = True; return m, m.node_tree

def haze(nt, shader, pos_out, farbe=(0.60, 0.70, 0.86), staerke=1.0, dist=3200.0, maxi=0.72):
    """Luftperspektive: je weiter weg, desto mehr Himmelsfarbe – nur für Kamerastrahlen (Licht und Spiegelungen bleiben unberührt)"""
    ln = nt.nodes.new('ShaderNodeVectorMath'); ln.operation = 'LENGTH'; nt.links.new(pos_out, ln.inputs[0])
    m1 = nt.nodes.new('ShaderNodeMath'); m1.operation = 'MULTIPLY'; m1.inputs[1].default_value = -1.0 / dist; nt.links.new(ln.outputs['Value'], m1.inputs[0])
    ex = nt.nodes.new('ShaderNodeMath'); ex.operation = 'EXPONENT'; nt.links.new(m1.outputs[0], ex.inputs[0])
    sb = nt.nodes.new('ShaderNodeMath'); sb.operation = 'SUBTRACT'; sb.inputs[0].default_value = 1.0; nt.links.new(ex.outputs[0], sb.inputs[1])
    mm = nt.nodes.new('ShaderNodeMath'); mm.operation = 'MULTIPLY'; mm.inputs[1].default_value = maxi; nt.links.new(sb.outputs[0], mm.inputs[0])
    lp = nt.nodes.new('ShaderNodeLightPath'); cm = nt.nodes.new('ShaderNodeMath'); cm.operation = 'MULTIPLY'; nt.links.new(mm.outputs[0], cm.inputs[0]); nt.links.new(lp.outputs['Is Camera Ray'], cm.inputs[1])
    em = nt.nodes.new('ShaderNodeEmission'); em.inputs['Color'].default_value = (*farbe, 1); em.inputs['Strength'].default_value = staerke
    mx = nt.nodes.new('ShaderNodeMixShader'); nt.links.new(cm.outputs[0], mx.inputs['Fac']); nt.links.new(shader, mx.inputs[1]); nt.links.new(em.outputs[0], mx.inputs[2])
    return mx.outputs[0]

def stoff_gelaende():
    m, nt = stoff('gelaende'); nt.nodes.clear()
    ca = nt.nodes.new('ShaderNodeVertexColor'); ca.layer_name = 'Col'
    tc = nt.nodes.new('ShaderNodeTexCoord')
    n1 = nt.nodes.new('ShaderNodeTexNoise'); n1.inputs['Scale'].default_value = 0.9; n1.inputs['Detail'].default_value = 8; n1.inputs['Roughness'].default_value = 0.62; nt.links.new(tc.outputs['Object'], n1.inputs['Vector'])
    n2 = nt.nodes.new('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value = 11.0; n2.inputs['Detail'].default_value = 4; nt.links.new(tc.outputs['Object'], n2.inputs['Vector'])
    mm = nt.nodes.new('ShaderNodeMixRGB'); mm.inputs['Fac'].default_value = 0.4; nt.links.new(n1.outputs['Fac'], mm.inputs[1]); nt.links.new(n2.outputs['Fac'], mm.inputs[2])
    mr = nt.nodes.new('ShaderNodeMapRange'); mr.inputs['To Min'].default_value = 0.62; mr.inputs['To Max'].default_value = 1.38; nt.links.new(mm.outputs[0], mr.inputs['Value'])
    mul = nt.nodes.new('ShaderNodeMixRGB'); mul.blend_type = 'MULTIPLY'; mul.inputs['Fac'].default_value = 1.0; nt.links.new(ca.outputs['Color'], mul.inputs[1]); nt.links.new(mr.outputs[0], mul.inputs[2])
    # Blumen-Tupfer auf der Wiese (Alpha der Eckenfarbe = Wiesenanteil)
    vo = nt.nodes.new('ShaderNodeTexVoronoi'); vo.feature = 'F1'; vo.inputs['Scale'].default_value = 26.0; vo.inputs['Randomness'].default_value = 1.0; nt.links.new(tc.outputs['Object'], vo.inputs['Vector'])
    fm = nt.nodes.new('ShaderNodeValToRGB'); fm.color_ramp.elements[0].position = 0.07; fm.color_ramp.elements[1].position = 0.11; fm.color_ramp.elements[0].color = (1, 1, 1, 1); fm.color_ramp.elements[1].color = (0, 0, 0, 1); nt.links.new(vo.outputs['Distance'], fm.inputs['Fac'])
    sp = nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(vo.outputs['Color'], sp.inputs[0])
    fc = nt.nodes.new('ShaderNodeValToRGB'); cr = fc.color_ramp; cr.interpolation = 'CONSTANT'
    cr.elements[0].position = 0.0; cr.elements[0].color = (*lin((0.95, 0.95, 0.9)), 1)
    for pos, col in ((0.25, (1.0, 0.85, 0.15)), (0.5, (0.95, 0.45, 0.55)), (0.75, (0.62, 0.45, 0.95))):
        e = cr.elements.new(pos); e.color = (*lin(col), 1)
    nt.links.new(sp.outputs['Red'], fc.inputs['Fac'])
    ma = nt.nodes.new('ShaderNodeMath'); ma.operation = 'MULTIPLY'; nt.links.new(fm.outputs['Color'], ma.inputs[0]); nt.links.new(ca.outputs['Alpha'], ma.inputs[1])
    mb = nt.nodes.new('ShaderNodeMath'); mb.operation = 'MULTIPLY'; mb.inputs[1].default_value = 0.85; nt.links.new(ma.outputs[0], mb.inputs[0])
    mf = nt.nodes.new('ShaderNodeMixRGB'); nt.links.new(mb.outputs[0], mf.inputs['Fac']); nt.links.new(mul.outputs[0], mf.inputs[1]); nt.links.new(fc.outputs['Color'], mf.inputs[2])
    pr = nt.nodes.new('ShaderNodeBsdfPrincipled'); pr.inputs['Roughness'].default_value = 1.0; pr.inputs['Specular IOR Level'].default_value = 0.0; nt.links.new(mf.outputs[0], pr.inputs['Base Color'])
    bn = nt.nodes.new('ShaderNodeTexNoise'); bn.inputs['Scale'].default_value = 7.0; bn.inputs['Detail'].default_value = 6; nt.links.new(tc.outputs['Object'], bn.inputs['Vector'])
    bp = nt.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = 0.35; bp.inputs['Distance'].default_value = 0.08; nt.links.new(bn.outputs['Fac'], bp.inputs['Height']); nt.links.new(bp.outputs[0], pr.inputs['Normal'])
    ge = nt.nodes.new('ShaderNodeNewGeometry')
    res = haze(nt, pr.outputs[0], ge.outputs['Position'])
    o = nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(res, o.inputs[0]); return m

def stoff_wasser():
    m, nt = stoff('wasser'); nt.nodes.clear()
    tc = nt.nodes.new('ShaderNodeTexCoord'); mp = nt.nodes.new('ShaderNodeMapping'); nt.links.new(tc.outputs['Object'], mp.inputs['Vector'])
    n1 = nt.nodes.new('ShaderNodeTexNoise'); n1.inputs['Scale'].default_value = 0.35; n1.inputs['Detail'].default_value = 5; nt.links.new(mp.outputs[0], n1.inputs['Vector'])
    n2 = nt.nodes.new('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value = 2.4; n2.inputs['Detail'].default_value = 3; nt.links.new(mp.outputs[0], n2.inputs['Vector'])
    ad = nt.nodes.new('ShaderNodeMixRGB'); ad.inputs['Fac'].default_value = 0.35; nt.links.new(n1.outputs['Fac'], ad.inputs[1]); nt.links.new(n2.outputs['Fac'], ad.inputs[2])
    bp = nt.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = 0.22; bp.inputs['Distance'].default_value = 0.6; nt.links.new(ad.outputs[0], bp.inputs['Height'])
    pr = nt.nodes.new('ShaderNodeBsdfPrincipled'); pr.inputs['Base Color'].default_value = (*lin((0.04, 0.17, 0.22)), 1); pr.inputs['Roughness'].default_value = 0.03; pr.inputs['IOR'].default_value = 1.33
    pr.inputs['Specular IOR Level'].default_value = 0.6; nt.links.new(bp.outputs[0], pr.inputs['Normal'])
    ge = nt.nodes.new('ShaderNodeNewGeometry')
    res = haze(nt, pr.outputs[0], ge.outputs['Position'], farbe=(0.5, 0.6, 0.78), dist=5000.0, maxi=0.55)
    o = nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(res, o.inputs[0])
    mp.inputs['Location'].default_value = (0, 0, 0); mp.inputs['Location'].keyframe_insert('default_value', frame=1)
    return m, mp

def stoff_einfach(name, farbe, rauh=0.9, haze_dist=None):
    m, nt = stoff(name); nt.nodes.clear()
    pr = nt.nodes.new('ShaderNodeBsdfPrincipled'); pr.inputs['Base Color'].default_value = (*lin(farbe), 1); pr.inputs['Roughness'].default_value = rauh
    tc = nt.nodes.new('ShaderNodeTexCoord'); n = nt.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = 3.0; n.inputs['Detail'].default_value = 6; nt.links.new(tc.outputs['Object'], n.inputs['Vector'])
    mu = nt.nodes.new('ShaderNodeMixRGB'); mu.blend_type = 'MULTIPLY'; mu.inputs['Fac'].default_value = 0.7; mu.inputs[1].default_value = (*lin(farbe), 1); nt.links.new(n.outputs['Color'], mu.inputs[2]); nt.links.new(mu.outputs[0], pr.inputs['Base Color'])
    res = pr.outputs[0]
    if haze_dist:
        ge = nt.nodes.new('ShaderNodeNewGeometry'); res = haze(nt, res, ge.outputs['Position'], dist=haze_dist)
    o = nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(res, o.inputs[0]); return m

# ---------------------------------------------------------------- Gelände
def gelaende_netz():
    rr = [0.0]
    while rr[-1] < RMAX: rr.append(rr[-1] + max(1.6, rr[-1] * 0.024))
    nr = len(rr); verts = []
    for k, r in enumerate(rr):
        for i in range(NSEG):
            a = 2 * math.pi * (i + 0.5 * (k % 2)) / NSEG; x, y = r * math.cos(a), r * math.sin(a); verts.append((x, y, hoehe(x, y)))
    faces = [(k * NSEG + i, (k + 1) * NSEG + i, (k + 1) * NSEG + (i + 1) % NSEG, k * NSEG + (i + 1) % NSEG) for k in range(nr - 1) for i in range(NSEG)]   # Normalen zeigen nach oben
    me = bpy.data.meshes.new('gelaende'); me.from_pydata(verts, [], faces)
    for p in me.polygons: p.use_smooth = True
    me.update(); nor = me.vertex_normals; flat = []
    for v, nv in zip(verts, nor): flat.extend(farbe(v[0], v[1], v[2], nv.vector.z))
    ca = me.color_attributes.new(name='Col', type='FLOAT_COLOR', domain='POINT'); ca.data.foreach_set('color', flat); me.update(); return me

def farbe(x, y, z, nz):
    r = math.hypot(x, y); v = 0.5 + 0.5 * noise.fractal(Vector((x * 0.02, y * 0.02, 1.3)), 0.6, 2.0, 3); dm = ufer(x, y)
    gruen = (0.13 + 0.05 * v, 0.35 + 0.07 * v, 0.05)                      # Wiese
    wald = (0.04, 0.10 + 0.03 * v, 0.035)                                   # Nadelwald
    alm = (0.22, 0.27 + 0.04 * v, 0.10)                                     # Hochweide
    fels = (0.30 + 0.06 * v, 0.27 + 0.05 * v, 0.25 + 0.05 * v)              # Fels
    schnee = (0.90, 0.93, 1.0)
    sand = (0.50, 0.44, 0.30)
    c = gruen
    c = mix(c, wald, sm(6, 28, z) * (1 - sm(200, 290, z)))
    c = mix(c, alm, sm(200, 330, z))
    stz = 0.80 + 0.05 * N3(x * 0.05, y * 0.05, 2.2)
    c = mix(c, fels, sm(stz, stz - 0.14, nz) + sm(300, 450, z) * 0.75)
    sn = 400 + 70 * N3(x * 0.004, y * 0.004, 5.0)
    c = mix(c, schnee, sm(sn, sn + 70, z) * sm(0.45, 0.65, nz) + sm(560, 650, z) * 0.9)
    c = mix(c, sand, sm(9, 0, dm))                                  # Strand nur am Ufer
    c = mix(c, (0.03, 0.06, 0.05), sm(SEE_Z - 0.4, SEE_Z - 2.2, z))
    wiese = (1 - sm(6, 30, z)) * (1 - sm(0.84, 0.70, nz)) * sm(8, 20, r) * (1.0 if dm > 30 else 0.0)
    return (*lin(c), klemme(wiese))

def mix(a, b, t):
    t = klemme(t); return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)

# ---------------------------------------------------------------- Bäume und Felsen
def baum_netz(name, art):
    bm = bmesh.new()
    if art == 'kiefer':
        bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.05, radius2=0.04, depth=0.26, matrix=__import__('mathutils').Matrix.Translation((0, 0, 0.13)))
        for z0, r0, hh in ((0.14, 0.30, 0.42), (0.34, 0.23, 0.40), (0.54, 0.16, 0.36), (0.72, 0.09, 0.28)):
            bmesh.ops.create_cone(bm, cap_ends=False, segments=7, radius1=r0, radius2=0.0, depth=hh, matrix=__import__('mathutils').Matrix.Translation((0, 0, z0 + hh / 2)))
    else:
        bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.045, radius2=0.03, depth=0.42, matrix=__import__('mathutils').Matrix.Translation((0, 0, 0.21)))
        bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.36, matrix=__import__('mathutils').Matrix.Translation((0, 0, 0.68)))
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    return me

def felsen_netz(name, seed):
    rnd = random.Random(seed); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    for v in bm.verts:
        d = 1.0 + 0.32 * N3(v.co.x * 1.6 + seed, v.co.y * 1.6, v.co.z * 1.6) + 0.12 * N3(v.co.x * 5 + seed, v.co.y * 5, v.co.z * 5)
        v.co *= d; v.co.z *= 0.62
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    return me

def gelaende(sc, H, n_baeume=1500):
    gm = stoff_gelaende(); g = H.obj('gelaende', gelaende_netz(), gm)
    wm, mapw = stoff_wasser(); wp = H.prim('circle', 'see', wm, loc=(0, 0, SEE_Z), vertices=96, radius=2000, fill_type='NGON')
    # Bäume
    kie = baum_netz('kiefer', 'kiefer'); lau = baum_netz('laubbaum', 'laub')
    mk = stoff_einfach('kiefer', (0.04, 0.12, 0.05), 0.9, haze_dist=2600.0); ml = stoff_einfach('laub', (0.13, 0.27, 0.06), 0.9, haze_dist=2600.0)
    kie.materials.append(mk); lau.materials.append(ml)
    rnd = random.Random(11); n = 0; versuch = 0
    while n < n_baeume and versuch < 90000:
        versuch += 1
        r = 40 + 1300 * rnd.random() ** 1.7; a = rnd.random() * 2 * math.pi; x, y = r * math.cos(a), r * math.sin(a)
        if ufer(x, y) < 30: continue
        z = hoehe(x, y); zx = hoehe(x + 3, y) - z; zy = hoehe(x, y + 3) - z
        if z > 200 or math.hypot(zx, zy) / 3 > 0.62: continue
        dicht = (0.10 + 0.90 * sm(3, 22, z)) * (1 - sm(120, 200, z)) * (0.25 + 0.75 * klemme(0.5 + 0.55 * noise.fractal(Vector((x * 0.012, y * 0.012, 8.2)), 0.6, 2.0, 3)))
        if rnd.random() > dicht: continue
        art = kie if (z > 25 or rnd.random() < 0.65) else lau
        o = bpy.data.objects.new('baum%d' % n, art); sc.collection.objects.link(o)
        s = (8 + 9 * rnd.random()) if art is kie else (7 + 6 * rnd.random())
        o.location = (x, y, z - 0.3); o.rotation_euler.z = rnd.random() * 6.28; o.scale = (s * (0.34 + 0.1 * rnd.random()),) * 2 + (s,); n += 1
    # Felsen am Ufer und rund um die Arena
    fm = stoff_einfach('fels', (0.30, 0.28, 0.26), 0.85)
    fn = [felsen_netz('fels%d' % i, 3 + i * 7) for i in range(4)]
    for m in fn: m.materials.append(fm)
    rr = random.Random(5); i = 0
    while i < 46:
        a = rr.uniform(0, 2 * math.pi); r = rr.uniform(18, 280); x, y = r * math.cos(a), r * math.sin(a); u = ufer(x, y)
        if not (-3 < u < 24): continue
        z = hoehe(x, y); s = rr.uniform(0.35, 1.5) * (1.0 + r / 140.0)
        o = bpy.data.objects.new('fels%d' % i, fn[i % 4]); sc.collection.objects.link(o); o.location = (x, y, z - 0.1 * s); o.rotation_euler.z = rr.random() * 6.28; o.scale = (s * rr.uniform(0.8, 1.4), s * rr.uniform(0.8, 1.4), s); i += 1
    return mapw

# ---------------------------------------------------------------- Gras und Blumen rund um die Platte (Haarpartikel)
def gras(sc, anzahl=90000):
    n = 240; ringe = [20.0 + 1.5 * k for k in range(75)]            # Ringe von 20 bis 131 m um die Arena, Teile im See und weit vom Ufer fallen weg
    verts = []; faces = []; idx = {}
    def ecke(k, i):
        key = (k, i % n)
        if key not in idx:
            a = 2 * math.pi * (i % n) / n; x, y = ringe[k] * math.cos(a), ringe[k] * math.sin(a); idx[key] = len(verts); verts.append((x, y, hoehe(x, y) + 0.01))
        return idx[key]
    for k in range(len(ringe) - 1):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5) / n; rm = 0.5 * (ringe[k] + ringe[k + 1]); u = ufer(rm * math.cos(a), rm * math.sin(a))
            if 4 < u < 32: faces.append((ecke(k, i), ecke(k, i + 1), ecke(k + 1, i + 1), ecke(k + 1, i)))
    me = bpy.data.meshes.new('grasflaeche'); me.from_pydata(verts, [], faces)
    o = bpy.data.objects.new('gras', me); sc.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.particle_system_add(); ps = o.particle_systems[-1]; st = ps.settings
    st.type = 'HAIR'; st.count = anzahl; st.hair_length = 0.42; st.use_advanced_hair = True; st.display_step = 1; st.render_step = 2
    st.child_type = 'INTERPOLATED'; st.child_percent = 3; st.rendered_child_count = 6; st.child_radius = 0.6; st.use_hair_bspline = True; st.emit_from = 'FACE'; st.use_even_distribution = True
    st.root_radius = 0.5; st.tip_radius = 0.0; st.radius_scale = 0.012; o.show_instancer_for_render = False
    st.normal_factor = 0.0; st.object_align_factor = (0, 0, 1)
    st.brownian_factor = 0.15; st.clump_factor = 0.0
    st.length_random = 0.45
    m, nt = stoff('gras'); nt.nodes.clear()
    hi = nt.nodes.new('ShaderNodeHairInfo'); rp = nt.nodes.new('ShaderNodeValToRGB')
    rp.color_ramp.elements[0].position = 0.0; rp.color_ramp.elements[0].color = (*lin((0.05, 0.14, 0.03)), 1); rp.color_ramp.elements[1].position = 1.0; rp.color_ramp.elements[1].color = (*lin((0.45, 0.62, 0.15)), 1)
    nt.links.new(hi.outputs['Intercept'], rp.inputs['Fac'])
    pr = nt.nodes.new('ShaderNodeBsdfPrincipled'); pr.inputs['Roughness'].default_value = 0.55; nt.links.new(rp.outputs['Color'], pr.inputs['Base Color'])
    pr.inputs['Specular IOR Level'].default_value = 0.3
    ou = nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(pr.outputs[0], ou.inputs[0]); o.data.materials.append(m)
    sc.cycles_curves.shape = 'RIBBONS'; sc.cycles_curves.subdivisions = 1
    return o
