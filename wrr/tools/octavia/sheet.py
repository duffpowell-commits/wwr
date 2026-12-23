"""Contact sheet of tools/octavia_motion.tscn frames: python3 tools/octavia/sheet.py <dir> <out.png> <prefix> [prefix ...] (a row each)."""
import glob
import sys

from PIL import Image

d, out, rows = sys.argv[1], sys.argv[2], []
for p in sys.argv[3:]:
    rows.append([Image.open(f).convert("RGB") for f in sorted(glob.glob("%s/%s_[0-9]*.png" % (d, p)))])
s = min(max(r[0].width for r in rows if r), 400)
sheet = Image.new("RGB", (s * max(map(len, rows)), s * len(rows)))
for y, r in enumerate(rows):
    for x, im in enumerate(r):
        sheet.paste(im.resize((s, s), Image.LANCZOS), (x * s, y * s))
sheet.save(out)
