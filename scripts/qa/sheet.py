"""Contact sheet: python scripts/qa/sheet.py <dir> <prefix> <out.png> [cols] [thumbW]"""
import sys, glob, os
from PIL import Image, ImageDraw
d, pre, out = sys.argv[1:4]; cols = int(sys.argv[4]) if len(sys.argv) > 4 else 4; tw = int(sys.argv[5]) if len(sys.argv) > 5 else 480
fs = sorted(f for f in glob.glob(os.path.join(d, pre + "*.png")))
ims = [Image.open(f).convert("RGB") for f in fs]
th = max(int(i.height * tw / i.width) for i in ims) + 18
rows = (len(ims) + cols - 1) // cols
S = Image.new("RGB", (cols * tw, rows * th), (40, 40, 40)); dr = ImageDraw.Draw(S)
for k, (f, im) in enumerate(zip(fs, ims)):
    x, y = (k % cols) * tw, (k // cols) * th
    S.paste(im.resize((tw, int(im.height * tw / im.width))), (x, y + 18)); dr.text((x + 4, y + 3), os.path.basename(f), fill=(255, 220, 0))
S.save(out); print(out, S.size, len(fs))
