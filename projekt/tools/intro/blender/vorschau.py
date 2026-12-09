# Schnelle Vorschau: entrauscht Bilder und macht daraus PNGs (grobe Tonwertkurve + Glühen) – nur für die Entwicklung.
# Aufruf: PYTHONPATH=pylibs python3 vorschau.py <Ordner> <von> <bis> [Blatt.jpg]
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, OpenEXR
from PIL import Image, ImageFilter
import denoise as D
d, a, b = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
def tm(x, exp=1.0):
    x = np.maximum(x, 0) * exp
    x = x / (1 + x * 0.22)                      # weiche Schulter
    x = np.where(x <= 0.0031308, 12.92 * x, 1.055 * np.power(x, 1 / 2.4) - 0.055)
    return np.clip(x, 0, 1)
ims = []
for f in range(a, b + 1):
    s = '%04d' % f; k = os.path.join(d, 'klar_%s.exr' % s)
    if not os.path.exists(k):
        be, al, no = D.lies(os.path.join(d, 'beauty_%s.exr' % s)), D.lies(os.path.join(d, 'albedo_%s.exr' % s)), D.lies(os.path.join(d, 'normal_%s.exr' % s))
        D.schreibe(k, D.klar(be, al, no))
    x = D.lies(k)
    hell = np.clip(x - 1.0, 0, 8); g = Image.fromarray((np.clip(hell / 4, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(10))
    g2 = Image.fromarray((np.clip(hell / 4, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(34))
    x2 = x + np.asarray(g, dtype=np.float32) / 255 * 1.2 + np.asarray(g2, dtype=np.float32) / 255 * 1.6
    im = Image.fromarray((tm(x2) * 255).astype(np.uint8)); im.save(os.path.join(d, 'v_%s.png' % s)); ims.append(im)
if len(sys.argv) > 4:
    n = len(ims); cols = min(4, n); rows = (n + cols - 1) // cols; w, h = ims[0].size; sw = 480; sh = int(h * sw / w)
    sheet = Image.new('RGB', (cols * sw, rows * sh))
    for i, im in enumerate(ims): sheet.paste(im.resize((sw, sh)), ((i % cols) * sw, (i // cols) * sh))
    sheet.save(sys.argv[4], quality=88)
