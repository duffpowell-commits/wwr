#!/usr/bin/env python3
"""WRR art lane: build the station food sprites (art/food/*.png) in the kf_* house style.

Free sources only: drawn here with Pillow (thick ink outline, flat cel shade, one highlight),
or adapted from the repo's own kf_* food art (assets/art). Deterministic: same output every run.
Run from the repo root: python3 tools/after_work/full_day/art/make_food.py
"""
import math, random
from pathlib import Path
from PIL import Image, ImageDraw, ImageChops, ImageFilter, ImageOps, ImageEnhance

ROOT = Path(__file__).resolve().parents[4]
OUT = Path(__file__).resolve().parent / "food"
KF = ROOT / "assets" / "art"
SS = 4  # supersample
S = 192  # output canvas (square)
INK = (38, 24, 18, 255)
LINE = 5 * SS  # outline width at full res


def hexc(h, a=255):
    h = h.lstrip("#"); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


def shade(c, k):
    """k<0 darker, k>0 lighter."""
    r, g, b, a = c
    if k < 0: return (int(r * (1 + k)), int(g * (1 + k)), int(b * (1 + k)), a)
    return (int(r + (255 - r) * k), int(g + (255 - g) * k), int(b + (255 - b) * k), a)


def P(pts):
    return [(x * SS, y * SS) for x, y in pts]


class Canvas:
    def __init__(self, w=S, h=S):
        self.w, self.h = w * SS, h * SS
        self.img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))

    def mask(self, poly=None, ellipse=None):
        m = Image.new("L", (self.w, self.h), 0); d = ImageDraw.Draw(m)
        if poly: d.polygon(P(poly), fill=255)
        if ellipse: d.ellipse([v * SS for v in ellipse], fill=255)
        return m

    def fill(self, m, color, clip=None):
        if clip is not None: m = ImageChops.multiply(m, clip)
        layer = Image.new("RGBA", (self.w, self.h), color)
        self.img.paste(layer, (0, 0), m)

    def outline(self, m, width=LINE, color=INK):
        # Ink line centred on the mask edge: dilate minus erode.
        k = width // 2 * 2 + 1
        edge = ImageChops.subtract(m.filter(ImageFilter.MaxFilter(k)), m.filter(ImageFilter.MinFilter(k)))
        self.fill(edge, color)

    def body(self, m, color, dark=.28, light=.35, light_box=None, dark_from=.62):
        """Flat base, a cel-shaded lower band and one soft highlight, then ink."""
        self.fill(m, color)
        bb = m.getbbox()
        if bb:
            x0, y0, x1, y1 = bb; cut = y0 + (y1 - y0) * dark_from
            band = Image.new("L", (self.w, self.h), 0); ImageDraw.Draw(band).rectangle([0, cut, self.w, self.h], fill=255)
            self.fill(band, shade(color, -dark), clip=m)
            hl = Image.new("L", (self.w, self.h), 0)
            if light_box: ImageDraw.Draw(hl).ellipse([v * SS for v in light_box], fill=255)
            else:
                ImageDraw.Draw(hl).ellipse([x0 + (x1 - x0) * .12, y0 + (y1 - y0) * .1, x0 + (x1 - x0) * .5, y0 + (y1 - y0) * .32], fill=255)
            self.fill(hl, shade(color, light), clip=m)
        self.outline(m)

    def save(self, name, size=S):
        out = self.img.resize((self.w // SS, self.h // SS), Image.LANCZOS)
        bb = out.getbbox(); out = out.crop(bb) if bb else out
        out.thumbnail((size, size), Image.LANCZOS)
        OUT.mkdir(parents=True, exist_ok=True); out.save(OUT / f"{name}.png", optimize=True)
        return out


def wavy(x0, x1, y, amp, n, phase=0.0, down=True, thick=8.0):
    """A ruffled strip (lettuce, cheese drape) from x0 to x1 around y."""
    top, bot = [], []
    for i in range(n + 1):
        t = i / n; x = x0 + (x1 - x0) * t
        w = math.sin(t * math.pi * 2 * (n / 4) + phase) * amp
        top.append((x, y - thick / 2 + (w if not down else 0)))
        bot.append((x, y + thick / 2 + (abs(w) * 1.4 if down else w)))
    return top + bot[::-1]


# ---------- Sandwiches (drawn) ----------
TOAST = hexc("#d9a35a"); CRUST = hexc("#9b5e2a"); CRUMB = hexc("#f0d9a8")
LETTUCE = hexc("#7fb33a"); TOMATO = hexc("#d6422e"); BACON = hexc("#a8432c"); TURKEY = hexc("#efc7a8")
CHEDDAR = hexc("#f2a531"); PATTY = hexc("#6a3f26"); SESAME = hexc("#f6e7c2"); BUN = hexc("#d98b3a")
RYE = hexc("#b47a44"); ONION = hexc("#c98a3c")


def tri_half(c, apex, left, right, bands, crust_w=7, seed=1):
    """Cut face of a sandwich half: a triangle filled with horizontal layer bands, a crust rim, ink."""
    rng = random.Random(seed)
    tri = c.mask([apex, left, right])
    y0, y1 = apex[1], left[1]
    total = sum(b[1] for b in bands); y = y0
    for color, frac, kind in bands:
        h = (y1 - y0) * frac / total
        band = Image.new("L", (c.w, c.h), 0); d = ImageDraw.Draw(band)
        if kind == "ruffle":
            d.polygon(P(wavy(left[0] - 20, right[0] + 20, y + h / 2, 2.5, 18, rng.random() * 3, True, h)), fill=255)
        else:
            d.rectangle([0, y * SS, c.w, (y + h) * SS + 1], fill=255)
        c.fill(band, color, clip=tri)
        if kind == "bread":  # crumb speckle
            sp = Image.new("L", (c.w, c.h), 0); sd = ImageDraw.Draw(sp)
            for _ in range(int(h * 3)):
                px = rng.uniform(left[0], right[0]); py = rng.uniform(y + 1, y + h - 1); r = rng.uniform(.6, 1.3)
                sd.ellipse([(px - r) * SS, (py - r) * SS, (px + r) * SS, (py + r) * SS], fill=255)
            c.fill(sp, shade(color, -.12), clip=tri)
        if kind == "bacon":  # fat streaks
            st = Image.new("L", (c.w, c.h), 0); sd = ImageDraw.Draw(st)
            sd.line([(left[0] * SS, (y + h * .5) * SS), (right[0] * SS, (y + h * .4) * SS)], fill=255, width=int(h * .25 * SS))
            c.fill(st, hexc("#f0b894"), clip=tri)
        y += h
        # thin dark seam between layers
        seam = Image.new("L", (c.w, c.h), 0); ImageDraw.Draw(seam).line([(0, y * SS), (c.w, y * SS)], fill=255, width=SS * 1)
        c.fill(seam, (60, 35, 20, 120), clip=tri)
    # Crust rim along the two upper edges.
    rim = Image.new("L", (c.w, c.h), 0); d = ImageDraw.Draw(rim)
    d.line(P([left, apex, right]), fill=255, width=crust_w * SS, joint="curve")
    d.line(P([left, right]), fill=255, width=int(crust_w * .8) * SS)
    c.fill(rim, CRUST, clip=tri)
    c.outline(tri)
    return tri


def toothpick(c, x, y_top, y_bot, frill=hexc("#d8352a")):
    m = c.mask([(x - 1.2, y_top), (x + 1.2, y_top), (x + 1.2, y_bot), (x - 1.2, y_bot)])
    c.body(m, hexc("#e6cf9a"), dark=.1, light=.2)
    fr = c.mask(ellipse=[x - 6, y_top - 10, x + 6, y_top + 2]); c.body(fr, frill, dark=.25, light=.3)


def make_club():
    c = Canvas()
    club = [(TOAST, .9, "bread"), (LETTUCE, .8, "ruffle"), (TOMATO, .8, ""), (BACON, .8, "bacon"),
            (TOAST, .8, "bread"), (TURKEY, 1.0, ""), (LETTUCE, .6, "ruffle"), (TOAST, .9, "bread")]
    # Two triangle halves standing on their crusts, cut faces to the viewer; the back one sits up and right.
    # Right-angle halves: base = 2 x height, like a real club cut corner to corner.
    tri_half(c, (132, 40), (76, 104), (188, 104), club, crust_w=6, seed=5)
    tri_half(c, (82, 74), (4, 166), (160, 166), club, crust_w=7, seed=3)
    toothpick(c, 132, 28, 78, frill=hexc("#3b8d4a"))
    toothpick(c, 82, 60, 118)
    return c.save("club")


def toast_top(c, poly, seed, color=hexc("#d39a4c")):
    """Griddled bread seen from above: golden, mottled brown, darker crust rim."""
    rng = random.Random(seed); m = c.mask(poly); c.fill(m, color)
    mot = Image.new("L", (c.w, c.h), 0); md = ImageDraw.Draw(mot)
    xs = [p[0] for p in poly]; ys = [p[1] for p in poly]
    for _ in range(26):
        x = rng.uniform(min(xs), max(xs)); y = rng.uniform(min(ys), max(ys)); r = rng.uniform(4, 11)
        md.ellipse([(x - r) * SS, (y - r * .7) * SS, (x + r) * SS, (y + r * .7) * SS], fill=255)
    c.fill(mot.filter(ImageFilter.GaussianBlur(3 * SS)), hexc("#a8642a"), clip=m)
    hl = Image.new("L", (c.w, c.h), 0); ImageDraw.Draw(hl).ellipse([(min(xs) + 14) * SS, (min(ys) + 10) * SS, (min(xs) + 60) * SS, (min(ys) + 30) * SS], fill=255)
    c.fill(hl.filter(ImageFilter.GaussianBlur(4 * SS)), hexc("#f1c77e"), clip=m)
    rim = Image.new("L", (c.w, c.h), 0); ImageDraw.Draw(rim).line(P(poly + [poly[0]]), fill=255, width=9 * SS, joint="curve")
    c.fill(rim, hexc("#8a4e1f"), clip=m); c.outline(m)
    return m


def make_melt():
    c = Canvas()
    # A griddled melt cut on the diagonal, seen from above: two halves pulled apart, cheese stretching across the cut.
    a = [(8, 18), (142, 18), (8, 152)]
    b = [(186, 46), (186, 180), (52, 180)]
    # Plate shadow under the gap, then stretched cheese strands bridging the two cut edges.
    for t in (.12, .3, .5, .7, .88):
        x0, y0 = 142 + (8 - 142) * t, 18 + (152 - 18) * t
        x1, y1 = 186 + (52 - 186) * t, 46 + (180 - 46) * t
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2; w = 5 if t in (.3, .7) else 7
        strand = c.mask([(x0 - w, y0 + w), (x0 + w, y0 - w), (mx + w * .4, my - w * .4), (x1 + w, y1 - w), (x1 - w, y1 + w), (mx - w * .4, my + w * .4)])
        c.body(strand, CHEDDAR, dark=.15, light=.3)
    toast_top(c, a, 3); toast_top(c, b, 4)
    # Cheese lip spilling over each cut edge, with drips.
    for (x0, y0), (x1, y1), sgn in [((142, 18), (8, 152), 1), ((186, 46), (52, 180), -1)]:
        pts = []
        for k in range(9):
            t = k / 8; x = x0 + (x1 - x0) * t; y = y0 + (y1 - y0) * t
            off = (5 + (6 if k % 3 == 1 else 0)) * sgn
            pts.append((x + off * .7, y + off * .7))
        lip = c.mask([(x0, y0), (x1, y1)] + pts[::-1]); c.body(lip, CHEDDAR, dark=.1, light=.35)
    return c.save("melt")


def make_burger():
    c = Canvas()
    # Side view stack, bottom up.
    bb = c.mask([(30, 150), (162, 150), (166, 168), (150, 178), (42, 178), (26, 168)]); c.body(bb, BUN, dark=.25, light=.2)
    pat_pts = []
    rng = random.Random(4)
    for i in range(25):
        t = i / 24; pat_pts.append((22 + 148 * t, 122 + rng.uniform(-2, 2)))
    for i in range(25):
        t = i / 24; pat_pts.append((170 - 148 * t, 152 + rng.uniform(-2.5, 2.5)))
    pm = c.mask(pat_pts); c.body(pm, PATTY, dark=.3, light=.18, dark_from=.55)
    # Cheese slab with two drapes.
    ch = c.mask([(24, 112), (168, 112), (168, 124), (140, 124), (132, 142), (124, 124), (70, 124), (60, 146), (50, 124), (24, 124)])
    c.body(ch, CHEDDAR, dark=.12, light=.3)
    tm = c.mask([(30, 98), (162, 98), (164, 112), (28, 112)]); c.body(tm, TOMATO, dark=.2, light=.3)
    lm = c.mask(wavy(18, 174, 94, 4, 20, 0, True, 9)); c.body(lm, LETTUCE, dark=.2, light=.3)
    top = c.mask(ellipse=[24, 24, 168, 150]); clip = c.mask([(0, 0), (S, 0), (S, 92), (0, 92)])
    tb = ImageChops.multiply(top, clip); c.body(tb, BUN, dark=.18, light=.35, light_box=[44, 34, 96, 58], dark_from=.75)
    rng = random.Random(9)
    for _ in range(16):
        x = rng.uniform(46, 146); y = rng.uniform(42, 82)
        if (x - 96) ** 2 / 72 ** 2 + (y - 87) ** 2 / 63 ** 2 > .8: continue
        a = rng.uniform(0, math.pi)
        pts = [(x + math.cos(a) * 3.2, y + math.sin(a) * 1.6), (x + math.cos(a + 1.57) * 1.6, y + math.sin(a + 1.57) * 1.6),
               (x - math.cos(a) * 3.2, y - math.sin(a) * 1.6), (x - math.cos(a + 1.57) * 1.6, y - math.sin(a + 1.57) * 1.6)]
        c.fill(c.mask(pts), SESAME)
    return c.save("burger")


def make_chips():
    c = Canvas(); rng = random.Random(11)
    # A pile of thin kettle chips: wavy rims, pale centres, browned edges; back ones first.
    spots = [(56, 62), (130, 58), (40, 112), (96, 92), (152, 110), (78, 146), (130, 150)]
    for i, (x, y) in enumerate(spots):
        r = rng.uniform(36, 42); tilt = rng.uniform(.38, .55); rot = rng.uniform(-.5, .5)
        pts = []
        for k in range(22):
            a = k / 22 * math.tau; rr = r * (1 + .07 * math.sin(a * 5 + i)) * rng.uniform(.94, 1.0)
            px, py = math.cos(a) * rr, math.sin(a) * rr * tilt
            pts.append((x + px * math.cos(rot) - py * math.sin(rot), y + px * math.sin(rot) + py * math.cos(rot)))
        m = c.mask(pts)
        c.fill(m, hexc("#d6993e"))
        inner = m.filter(ImageFilter.MinFilter(int(7 * SS) // 2 * 2 + 1)).filter(ImageFilter.GaussianBlur(2 * SS))
        c.fill(inner, shade(hexc("#f6d97c"), rng.uniform(-.03, .08)))
        hl = Image.new("L", (c.w, c.h), 0); ImageDraw.Draw(hl).ellipse([(x - r * .5) * SS, (y - r * tilt * .6) * SS, (x) * SS, (y - r * tilt * .1) * SS], fill=255)
        c.fill(hl.filter(ImageFilter.GaussianBlur(3 * SS)), hexc("#fbe39a"), clip=m)
        b = Image.new("L", (c.w, c.h), 0); bd = ImageDraw.Draw(b)
        for _ in range(3):
            bx = x + rng.uniform(-r * .5, r * .5); by = y + rng.uniform(-r * .25, r * .25)
            bd.ellipse([(bx - 2.6) * SS, (by - 1.6) * SS, (bx + 2.6) * SS, (by + 1.6) * SS], fill=255)
        c.fill(b, hexc("#b8722a"), clip=m)
        c.outline(m, width=4 * SS)
    return c.save("chips")


def make_slaw():
    c = Canvas()
    cup = c.mask([(36, 70), (156, 70), (146, 166), (46, 166)]); c.body(cup, hexc("#f1ece0"), dark=.12, light=.2)
    rib = Image.new("L", (c.w, c.h), 0); rd = ImageDraw.Draw(rib)
    for k in range(9): rd.line(P([(48 + k * 12.5, 78), (54 + k * 10.5, 162)]), fill=255, width=2 * SS)
    c.fill(rib, hexc("#cfc7b4"), clip=cup); c.outline(cup)
    mound = c.mask(ellipse=[30, 30, 162, 98]); c.body(mound, hexc("#dfe6c4"), dark=.08, light=.15)
    rng = random.Random(5); sh = Image.new("RGBA", (c.w, c.h), (0, 0, 0, 0)); sd = ImageDraw.Draw(sh)
    for _ in range(170):
        x = rng.uniform(34, 156); y = rng.uniform(38, 92); a = rng.uniform(-.8, .8); L = rng.uniform(8, 16)
        col = rng.choice([hexc("#ffffff"), hexc("#d9e8b0"), hexc("#b6d277"), hexc("#ef8f35"), hexc("#9a5aa8")])
        sd.line([(x * SS, y * SS), ((x + math.cos(a) * L) * SS, (y + math.sin(a) * L) * SS)], fill=col, width=int(3.2 * SS))
    c.img.paste(sh, (0, 0), ImageChops.multiply(sh.getchannel("A"), mound))
    c.outline(mound)
    return c.save("slaw")


def make_cheddar_shreds():
    c = Canvas(); rng = random.Random(8)
    for _ in range(64):
        r_ = math.sqrt(rng.random()); t_ = rng.uniform(0, math.tau); x = 96 + math.cos(t_) * r_ * 70; y = 100 + math.sin(t_) * r_ * 52; a = rng.uniform(0, math.pi); L = rng.uniform(22, 34); w = 5.2
        dx, dy = math.cos(a) * L / 2, math.sin(a) * L / 2; nx, ny = -math.sin(a) * w, math.cos(a) * w
        m = c.mask([(x - dx + nx, y - dy + ny), (x + dx + nx, y + dy + ny), (x + dx - nx, y + dy - ny), (x - dx - nx, y - dy - ny)])
        c.fill(m, shade(hexc("#ffb733"), rng.uniform(-.04, .14))); c.outline(m, width=2 * SS, color=(110, 60, 20, 255))
    return c.save("cheddar")


# ---------- Adapted from kf_* ----------
def kf(name):
    return Image.open(KF / f"kf_{name}.png").convert("RGBA")


def save_img(im, name, size=S):
    bb = im.getbbox(); im = im.crop(bb) if bb else im; im.thumbnail((size, size), Image.LANCZOS)
    OUT.mkdir(parents=True, exist_ok=True); im.save(OUT / f"{name}.png", optimize=True); return im


def hue_to_green(im):
    """kf_onion rings (purple) -> jalapeño rings (green): keep the ink and shading, swap the hue."""
    r, g, b, a = im.split()
    hsv = im.convert("RGB").convert("HSV"); h, s, v = hsv.split()
    h = h.point(lambda x: 64)  # ~90 deg = green
    rgb = Image.merge("HSV", (h, s, v)).convert("RGB"); rgb = ImageEnhance.Brightness(rgb).enhance(.85)
    out = rgb.convert("RGBA"); out.putalpha(a); return out


def make_adapted():
    save_img(kf("pickles"), "pickle")
    save_img(kf("lettuce"), "romaine")
    save_img(kf("greens"), "spring_mix")
    save_img(kf("diced"), "tomato")
    save_img(kf("ranch"), "ranch")
    save_img(kf("vin"), "vinaigrette")
    save_img(kf("onion"), "red_onion")
    save_img(hue_to_green(kf("onion")), "jalapeno")


def make_hc_variants():
    """High-contrast copies (<id>_hc.png): the sprite on a solid white halo around its silhouette, so dark food and
    the black ink outline still separate from the black high-contrast tile (halo vs black 21:1)."""
    for f in sorted(OUT.glob("*.png")):
        if f.stem.endswith("_hc"): continue
        im = Image.open(f).convert("RGBA"); pad = 6
        big = Image.new("RGBA", (im.width + pad * 2, im.height + pad * 2), (0, 0, 0, 0)); big.paste(im, (pad, pad), im)
        a = big.getchannel("A").point(lambda v: 255 if v > 90 else 0).filter(ImageFilter.MaxFilter(9))
        halo = Image.new("RGBA", big.size, (255, 255, 255, 0)); halo.putalpha(a)
        halo.alpha_composite(big); halo.save(OUT / f"{f.stem}_hc.png", optimize=True)


if __name__ == "__main__":
    for f in (make_club, make_burger, make_melt, make_chips, make_slaw, make_cheddar_shreds, make_adapted, make_hc_variants): f()
    print("wrote", sorted(p.name for p in OUT.glob("*.png")))
