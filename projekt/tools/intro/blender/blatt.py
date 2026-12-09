# Kontaktbogen aus PNG-Bildern: python3 blatt.py <Ordner/png> <Ausgabe.jpg> <Bildnummern,...> [Spalten]
import sys, os
from PIL import Image, ImageDraw
d, out, lst = sys.argv[1], sys.argv[2], [int(x) for x in sys.argv[3].split(',')]
cols = int(sys.argv[4]) if len(sys.argv) > 4 else 4
ims = [Image.open(os.path.join(d, 'f_%04d.png' % f)) for f in lst]
w, h = ims[0].size; sw = 480; sh = int(h * sw / w); rows = (len(ims) + cols - 1) // cols
sheet = Image.new('RGB', (cols * sw, rows * sh))
for i, im in enumerate(ims):
    t = im.resize((sw, sh)); ImageDraw.Draw(t).text((6, 4), 'f%d  t=%.2f' % (lst[i], (lst[i] - 1) / 24), fill=(255, 255, 0)); sheet.paste(t, ((i % cols) * sw, (i // cols) * sh))
sheet.save(out, quality=86)
