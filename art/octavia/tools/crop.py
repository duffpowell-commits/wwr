"""Cut the four ages out of the v3 sheet: flood-fill the paper and floor shadow from the border,
take each figure's bounding box, pad to a square, upscale to 1024, write RGBA PNGs."""
import sys
import cv2
import numpy as np

src, out = sys.argv[1], sys.argv[2]
img = cv2.imread(src)
h, w = img.shape[:2]
hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV)
# paper + grey floor shadows: low saturation, fairly bright
paperish = ((hsv[..., 1] < 40) & (hsv[..., 2] > 150)).astype(np.uint8)
# keep only the paperish region connected to the border
ff = paperish.copy() * 255
mask = np.zeros((h + 2, w + 2), np.uint8)
for x in range(0, w, 8):
    for y in (0, h - 1):
        if ff[y, x] == 255:
            cv2.floodFill(ff, mask, (x, y), 128)
for y in range(0, h, 8):
    for x in (0, w - 1):
        if ff[y, x] == 255:
            cv2.floodFill(ff, mask, (x, y), 128)
bg = ff == 128
fg = (~bg).astype(np.uint8)
fg = cv2.morphologyEx(fg, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
n, lab, stats, _ = cv2.connectedComponentsWithStats(fg)
figs = [i for i in range(1, n) if stats[i, cv2.CC_STAT_AREA] > 5000]
figs.sort(key=lambda i: stats[i, cv2.CC_STAT_LEFT])
names = ["baby", "toddler", "adolescent", "teen"]
assert len(figs) == 4, f"expected 4 figures, got {len(figs)}: {[stats[i].tolist() for i in figs]}"
for name, i in zip(names, figs):
    x, y, bw, bh = stats[i, :4]
    alpha = (lab == i).astype(np.uint8) * 255
    alpha = cv2.GaussianBlur(alpha, (3, 3), 0)
    rgba = cv2.cvtColor(img, cv2.COLOR_BGR2BGRA)
    rgba[..., 3] = alpha
    crop = rgba[y:y + bh, x:x + bw]
    side = int(max(bw, bh) * 1.12)
    canvas = np.zeros((side, side, 4), np.uint8)
    ox, oy = (side - bw) // 2, (side - bh) // 2
    canvas[oy:oy + bh, ox:ox + bw] = crop
    big = cv2.resize(canvas, (1024, 1024), interpolation=cv2.INTER_LANCZOS4)
    cv2.imwrite(f"{out}/{name}.png", big)
    print(name, "bbox", int(x), int(y), int(bw), int(bh))
