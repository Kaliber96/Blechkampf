# Nachbearbeitung: entrauschte Bilder (klar_NNNN.exr) + Tiefe (depth_NNNN.exr) → Dunst, Glühen, Linsenfehler, Vignette, Farbe, Blitz, Einblenden → PNG
# Aufruf: blender -b -P nachbearb.py -- <Ordner> <von> <bis> [--res 1280x720] [--out png]
import bpy, sys, os, math
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
import ablauf as AB
args = sys.argv[sys.argv.index('--') + 1:]
def opt(n, d=None): return args[args.index(n) + 1] if n in args else d
D = args[0]; LISTE = [int(x) for x in args[1].split(',')] if ',' in args[1] else list(range(int(args[1]), int(args[2]) + 1)); fa = LISTE[0]; W, H = [int(x) for x in opt('--res', '1280x720').split('x')]
OUT = os.path.join(D, opt('--out', 'png')); os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene; sc.render.engine = 'BLENDER_WORKBENCH'; sc.render.resolution_x = W; sc.render.resolution_y = H; sc.render.resolution_percentage = 100
sc.view_settings.view_transform = 'Filmic'; sc.view_settings.look = 'High Contrast'
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_depth = '8'; sc.render.image_settings.compression = 15
sc.use_nodes = True; nt = sc.node_tree; nt.nodes.clear()
def node(t, **kw):
    n = nt.nodes.new(t)
    for k, v in kw.items(): setattr(n, k, v)
    return n
def link(a, b, ai=0, bi=0): nt.links.new(a.outputs[ai] if isinstance(ai, int) else a.outputs[ai], b.inputs[bi] if isinstance(bi, int) else b.inputs[bi])
imc = bpy.data.images.load(os.path.join(D, 'klar_%04d.exr' % fa)); imd = bpy.data.images.load(os.path.join(D, 'depth_%04d.exr' % fa)); imd.colorspace_settings.name = 'Non-Color'
nc = node('CompositorNodeImage'); nc.image = imc; nd = node('CompositorNodeImage'); nd.image = imd
# Dunst: je weiter weg, desto mehr Nebelfarbe (der leere Hintergrund bekommt volle Nebelfarbe)
mr = node('CompositorNodeMapRange'); mr.inputs['From Min'].default_value = 1.5; mr.inputs['From Max'].default_value = 34; mr.inputs['To Min'].default_value = 0; mr.inputs['To Max'].default_value = 1; mr.use_clamp = True
link(nd, mr, 0, 0)
pw = node('CompositorNodeMath', operation='POWER'); pw.inputs[1].default_value = 0.8; link(mr, pw, 0, 0)
hz = node('CompositorNodeMixRGB', blend_type='MIX'); hz.inputs[2].default_value = (0.006, 0.020, 0.055, 1)
hmul = node('CompositorNodeMath', operation='MULTIPLY'); hmul.inputs[1].default_value = float(opt('--dunst', '0.0')); link(pw, hmul, 0, 0)
link(hmul, hz, 0, 0); link(nc, hz, 0, 1)
# Leuchten: weiches Glühen (Nebelglühen) + kleine Strahlen bei sehr hellen Stellen
gl = node('CompositorNodeGlare', glare_type='FOG_GLOW', quality='HIGH', threshold=0.9, size=8, mix=0.0); link(hz, gl, 0, 0)
gl2 = node('CompositorNodeGlare', glare_type='STREAKS', quality='MEDIUM', threshold=12.0, streaks=4, angle_offset=0.4, fade=0.88, mix=-0.55, size=6); link(gl, gl2, 0, 0)
# Linsenfehler: leichte Farbsäume am Rand
ld = node('CompositorNodeLensdist'); ld.use_fit = False; ld.inputs['Distortion'].default_value = -0.012; ld.inputs['Dispersion'].default_value = 0.012; link(gl2, ld, 0, 0)
# Vignette
el = node('CompositorNodeEllipseMask', width=0.95, height=0.9, mask_type='ADD'); 
bl = node('CompositorNodeBlur', filter_type='GAUSS', size_x=int(W * 0.18), size_y=int(H * 0.18)); link(el, bl, 0, 0)
inv = node('CompositorNodeInvert'); link(bl, inv, 0, 1)
vg = node('CompositorNodeMixRGB', blend_type='MULTIPLY'); vg.inputs[0].default_value = 0.55
mx = node('CompositorNodeMath', operation='MULTIPLY'); mx.inputs[1].default_value = 1.0
# Maske: außen dunkler. Ellipse = innen 1 → Vignette = 0.4 + 0.6*Maske (weich)
mm = node('CompositorNodeMapRange'); mm.inputs['To Min'].default_value = 0.42; mm.inputs['To Max'].default_value = 1.0; link(bl, mm, 0, 0)
link(mm, vg, 0, 2); link(ld, vg, 0, 1); vg.inputs[0].default_value = 1.0
# Farbe: Schatten leicht ins Blaue, Lichter warm
cb = node('CompositorNodeColorBalance', correction_method='LIFT_GAMMA_GAIN'); cb.lift = (0.97, 0.99, 1.04); cb.gain = (1.04, 1.0, 0.95); link(vg, cb, 0, 1)
# Einblenden aus Schwarz und Blitz (Weiß) – Werte je Bild von Hand
fade = node('CompositorNodeMixRGB', blend_type='MULTIPLY'); fade.inputs[2].default_value = (1, 1, 1, 1); link(cb, fade, 0, 1)
bli = node('CompositorNodeMixRGB', blend_type='ADD'); bli.inputs[2].default_value = (1, 1, 1, 1); link(fade, bli, 0, 1)
co = node('CompositorNodeComposite'); link(bli, co, 0, 0)
# Dateiname ohne Bildnummer des Schreibers: wir schreiben selbst
for f in LISTE:
    t = (f - 1) / AB.FPS
    imc.filepath = os.path.join(D, 'klar_%04d.exr' % f); imc.reload(); imd.filepath = os.path.join(D, 'depth_%04d.exr' % f); imd.reload()
    k = 1.0 - AB.schwarz(t); fade.inputs[2].default_value = (k, k, k, 1)
    bf = AB.blitz(t); bf = bf * bf * (bf if t > 5 else 1.0); bli.inputs[2].default_value = (bf * 12, bf * 12, bf * 12, 1)
    sc.render.filepath = os.path.join(OUT, 'f_%04d.png' % f); bpy.ops.render.render(write_still=True)
    print('NACH', f, flush=True)
