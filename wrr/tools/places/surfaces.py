#!/usr/bin/env python3
"""Paints the tiling surfaces every WRR place is made of (brick, asphalt, boards, tile...) in the look of Duff's
own texture: brush-mottled colour, soft shade, thin broken ink lines. All code, no outside images.
    python3 surfaces.py            -> ../../models/surfaces/<name>.jpg, 512 px, seamless
How big one tile is in metres lives in scripts/set_kit.gd (SURFACES)."""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage
N = 512; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../models/surfaces")
Y, X = np.mgrid[0:N, 0:N] / N
INK = np.array([.085, .06, .08])

def fnoise(seed, lo=2, hi=24, ax=1., ay=1., p=1.0):
    """Seamless noise, 0 mean, about -1..1. ax, ay > 1 stretch the grain along that axis."""
    r = np.random.default_rng(seed); f = np.fft.fftfreq(N) * N; fy, fx = np.meshgrid(f, f, indexing="ij"); k = np.hypot(fx * ax, fy * ay)
    a = np.where((k >= lo) & (k <= hi), 1 / np.maximum(k, 1) ** p, 0); z = np.fft.ifft2(a * np.exp(2j * np.pi * r.random((N, N)))).real; return z / (np.abs(z).max() * .72)
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def base(c, seed=1, m=.10, brush=.06): c = np.array(c, float); k = 1 + m * fnoise(seed, 1, 6) + brush * fnoise(seed + 50, 8, 90, 1, .25, .6); return c[None, None] * k[..., None]
def mix(img, c, m): m = np.clip(m, 0, 1)[..., None]; return img * (1 - m) + np.array(c, float) * m
def line(d, w, seed=9, brk=.35): return ss(w, w * .45, np.abs(d)) * ss(-brk - .25, -brk + .25, fnoise(seed, 6, 30) + .35)
def cracks(seed, n=5, w=.0022, wander=.05):
    """Wandering ink cracks that wrap round the tile."""
    r = np.random.default_rng(seed); big = np.zeros((N, N))
    for _ in range(n):
        p = r.random(2) * N; a = r.uniform(0, 6.28); L = r.integers(90, 330)
        for i in range(L):
            a += r.normal() * .22 + (.6 if r.random() < .02 else 0) * r.choice([-1, 1]); p = (p + [np.sin(a), np.cos(a)]) % N; s = w * N * (1 - i / L) ** .6 + .3; y, x = int(p[0]), int(p[1]); k = int(np.ceil(s)); yy, xx = np.mgrid[-k:k + 1, -k:k + 1]; big[(y + yy) % N, (x + xx) % N] = np.maximum(big[(y + yy) % N, (x + xx) % N], np.clip(1.2 - np.hypot(yy, xx) / max(s, .6), 0, 1))
    return ndimage.gaussian_filter(big, .5, mode="wrap")
def specks(seed, n, r0, r1):
    r = np.random.default_rng(seed); o = np.zeros((N, N))
    for _ in range(n): c = r.random(2); R = r.uniform(r0, r1); d = np.hypot((X - c[0] + .5) % 1 - .5, ((Y - c[1] + .5) % 1 - .5) * r.uniform(.7, 1.4)); o = np.maximum(o, ss(R, R * .6, d))
    return o
def cells(nx, ny, off=0.):
    """Bricks or tiles: (row, column, x in cell, y in cell), rows shifted by off."""
    r = np.floor(Y * ny).astype(int); x = X * nx + (r % 2) * off; c = np.floor(x).astype(int) % nx; return r, c, x % 1, (Y * ny) % 1
def per(r, c, seed, lo, hi): g = np.random.default_rng(seed).uniform(lo, hi, (64, 64)); return g[r % 64, c % 64]
def masonry(col, mortar, nx, ny, off, gx, gy, seed, var=.16, bev=1., worn=.35):
    r, c, x, y = cells(nx, ny, off); wob = .012 * fnoise(seed + 3, 4, 20); ex = np.minimum(x, 1 - x) / nx * 1. + wob * .15; ey = np.minimum(y, 1 - y) / ny + wob * .15; d = np.minimum(ex - gx, ey - gy)
    k = per(r, c, seed, 1 - var, 1 + var); img = base(col, seed) * k[..., None]; hue = per(r, c, seed + 1, -.5, .5); img = img * (1 + np.stack([hue * .10, hue * 0, -hue * .08], -1)); img = img * (1 + .10 * bev * (ss(.5, .0, y) - .5))[..., None]
    img = img * (1 - .20 * ss(.006, .0, d) * bev)[..., None]; img = mix(img, np.array(col) * 1.30, worn * ss(.45, .85, fnoise(seed + 5, 5, 26)) * (d > .003)); img = mix(img, mortar, ss(.0010, -.0010, d)); lo = line(d, .0024, seed + 7, .25) * ((y > .5) | (x > .7)); return mix(img, INK, lo * .85), d
S = {}
def surf(f): S[f.__name__] = f; return f

@surf
def brick(): return grime(masonry((.40, .175, .130), (.33, .27, .245), 5, 12, .5, .0032, .0032, 1)[0], 1)
@surf
def brick_dark(): return grime(masonry((.255, .155, .165), (.185, .155, .165), 5, 12, .5, .0032, .0032, 2)[0], 2)
@surf
def brick_pale(): return grime(masonry((.52, .44, .34), (.40, .355, .30), 5, 12, .5, .0032, .0032, 3, .10)[0], 3)
@surf
def block(): return grime(masonry((.40, .40, .43), (.29, .285, .31), 3, 6, .5, .004, .004, 4, .07)[0], 4)
def grime(img, seed, a=.30): return img * (1 - a * ss(.15, .9, fnoise(seed + 70, 1, 5)) * .8)[..., None]
@surf
def asphalt():
    img = base((.235, .225, .255), 5, .12, .03); img = mix(img, (.36, .35, .38), specks(5, 420, .0012, .0032) * .55); img = mix(img, (.13, .12, .145), specks(6, 330, .0012, .0030) * .7); img = mix(img, (.165, .155, .18), ss(.40, .62, fnoise(8, 1, 4)) * .6); return mix(img, INK, cracks(7, 5, .0030) * .85)
@surf
def concrete():
    img = base((.43, .415, .42), 11, .07, .04); img = mix(img, (.33, .315, .33), specks(12, 160, .001, .0028) * .6); img = mix(img, (.35, .33, .34), ss(.35, .7, fnoise(13, 1, 5)) * .5); return mix(img, INK, cracks(14, 3, .0022) * .75)
@surf
def sidewalk():
    img = concrete(); d = np.minimum(np.minimum(X, 1 - X), np.minimum(Y, 1 - Y)); img = img * (1 - .16 * ss(.05, .0, d))[..., None]; return mix(img, INK, ss(.006, .002, d) * .80)
@surf
def stucco():
    n = fnoise(21, 10, 70, 1, 1, .4); img = base((.50, .46, .42), 21, .07, .03) * (1 + .07 * n)[..., None]; img = mix(img, (.34, .30, .28), ss(.45, .8, fnoise(22, 1, 5)) * .35); return mix(img, INK, cracks(23, 2, .0020) * .6)
@surf
def plaster():
    img = base((.52, .50, .485), 25, .05, .045); img = mix(img, (.42, .395, .39), ss(.30, .75, fnoise(26, 1, 4)) * .35); return mix(img, (.36, .33, .34), cracks(27, 2, .0014) * .5)
def boards(col, n, seed, gap=.0024, grain=.16, joints=True, vert=False):
    x, y = (Y, X) if vert else (X, Y); b = np.floor(y * n).astype(int); r = np.random.default_rng(seed); sh = r.random(n)[b % n]; tone = r.uniform(.84, 1.14, n)[b % n]; hue = r.uniform(-.5, .5, n)[b % n]; t = (y * n) % 1; g = fnoise(seed, 2, 70, .10 if not vert else 1.4, 1.4 if not vert else .10, .7); rings = np.sin((t * 5 + 2.2 * fnoise(seed + 1, 1, 8, .2 if not vert else 1, 1 if not vert else .2) + sh * 9) * 6.28)
    img = np.array(col, float)[None, None] * (tone * (1 + grain * g * .8 + .05 * rings))[..., None] * (1 + np.stack([hue * .08, 0 * hue, -hue * .08], -1)); img = mix(img, np.array(col) * .5, ss(.72, .98, np.sin((t * 6 + 3 * g + sh * 5) * 6.28)) * .35); d = np.minimum(t, 1 - t) / n; img = img * (1 - .22 * ss(.012, 0, d))[..., None]; out = ss(gap, gap * .4, d)
    if joints: u = (x + sh) % 1; out = np.maximum(out, ss(gap, gap * .4, np.minimum(u, 1 - u))); nail = ss(.0040, .0022, np.minimum(np.hypot(np.minimum(u, 1 - u) - .014, (np.abs(t - .5) - .28) / n), 9)); img = mix(img, INK, nail * .7)
    return mix(img, INK, out * .88)
@surf
def floorboards(): return boards((.42, .265, .160), 6, 31)
@surf
def stageboards(): return boards((.33, .185, .115), 7, 32, grain=.12)
@surf
def planks(): return boards((.36, .265, .175), 5, 33, .0036, .24, False, True)
@surf
def wood(): return boards((.40, .245, .140), 2, 34, .0006, .20, False)
@surf
def crate(): return boards((.47, .345, .205), 4, 35, .0040, .22, False)
@surf
def siding():
    t = (Y * 8) % 1; img = base((.47, .45, .43), 36, .05, .05) * (.80 + .28 * ss(0, .55, t))[..., None]; img = mix(img, INK, ss(.055, .02, t) * .85); return mix(img, (.33, .30, .30), ss(.5, .85, fnoise(37, 3, 30, 1, .3)) * .35)
@surf
def tile_check():
    r, c, x, y = cells(2, 2); d = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)) / 2; dark = (r + c) % 2; img = np.where(dark[..., None] > 0, base((.155, .14, .165), 41, .08, .05), base((.53, .505, .47), 42, .05, .05)); img = img * (1 - .14 * ss(.03, 0, d))[..., None]; img = mix(img, (.62, .60, .57), ss(.004, .0, np.abs((x + y) % 1 - .32) / 2 - .008) * .12); img = mix(img, (.24, .19, .17), ss(.45, .8, fnoise(43, 2, 12)) * .30); return mix(img, INK, ss(.0050, .0020, d) * .85)
@surf
def tile_white():
    img, d = masonry((.54, .54, .53), (.37, .36, .38), 6, 12, .5, .0026, .0026, 44, .05, .6, .0); return mix(img, (.42, .39, .35), ss(.5, .9, fnoise(45, 1, 6)) * .3)
@surf
def lino():
    r, c, x, y = cells(2, 2); d = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)) / 2; img = np.where(((r + c) % 2)[..., None] > 0, base((.46, .47, .44), 46, .05, .03), base((.53, .53, .49), 47, .05, .03)); img = mix(img, (.36, .37, .36), specks(48, 260, .0015, .004) * .5); img = mix(img, (.35, .33, .30), ss(.45, .9, fnoise(49, 1, 6, 1, .4)) * .30); return mix(img, INK, ss(.0032, .0012, d) * .55)
@surf
def carpet():
    img = base((.30, .33, .40), 51, .06, .0) * (1 + .16 * fnoise(52, 40, 200, 1, 1, .1))[..., None]; r, c, x, y = cells(2, 2); d = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)) / 2; img = img * np.where((r + c) % 2, 1.06, .95)[..., None]; img = mix(img, (.50, .42, .25), (np.abs(np.abs(x - .5) + np.abs(y - .5) - .30) < .022) * .55); return mix(img, INK, ss(.0030, .0010, d) * .35)
@surf
def rug():
    img = base((.42, .13, .12), 53, .06, 0) * (1 + .15 * fnoise(54, 40, 200, 1, 1, .1))[..., None]; k = np.abs(X - .5) + np.abs(Y - .5); img = mix(img, (.52, .41, .22), (np.abs(k - .34) < .030) * .85); img = mix(img, (.15, .20, .30), (k < .24) * .85); img = mix(img, (.50, .40, .22), (np.abs((k * 12) % 1 - .5) < .14) * (k < .20) * .8); return mix(img, INK, (np.abs(k - .31) < .004) * .5 + (np.abs(k - .24) < .004) * .5)
@surf
def playmat():
    r, c, x, y = cells(2, 2); cols = np.array([(.47, .17, .15), (.55, .43, .14), (.14, .36, .40), (.24, .38, .18)]); img = cols[(r * 2 + c) % 4] * (1 + .10 * fnoise(55, 30, 160, 1, 1, .2))[..., None]; d = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)) / 2; return mix(img, INK, ss(.0050, .002, d + .004 * np.sin((x + y) * 40)) * .75)
@surf
def corrugated():
    a = np.sin(X * 2 * np.pi * 10); img = base((.41, .42, .45), 61, .07, .05) * (1 + .22 * a)[..., None]; img = mix(img, INK, ss(-.90, -.99, a) * .7); rust = ss(.35, .75, fnoise(62, 2, 14, 1.2, .3)); return mix(img, (.36, .20, .12), rust * .55)
@surf
def steel():
    img = base((.45, .465, .49), 63, .04, .0) * (1 + .07 * fnoise(64, 3, 160, .05, 1, .3))[..., None]; return mix(img, (.57, .585, .60), ss(.35, .75, fnoise(65, 1, 6, .2, 1)) * .4)
@surf
def paint():
    """Painted metal or gloss wall: tint it."""
    img = base((.56, .555, .55), 66, .045, .045); chips = ss(.72, .80, fnoise(67, 5, 34)); img = mix(img, (.33, .27, .25), chips * .7); return mix(img, INK, ss(.05, .0, np.abs(fnoise(67, 5, 34) - .72)) * .35)
@surf
def curtain():
    a = X * 6 + .06 * fnoise(71, 1, 6, 1, .2); t = a % 1; k = .62 + .50 * np.sin(np.pi * t) ** .8; img = base((.44, .075, .10), 72, .05, .04) * k[..., None]; return mix(img, INK, ss(.045, .012, np.minimum(t, 1 - t)) * .85)
@surf
def grass():
    n = fnoise(73, 20, 150, 1, .45, .3); img = base((.215, .315, .135), 74, .12, 0) * (1 + .22 * n)[..., None]; img = mix(img, (.34, .42, .17), ss(.45, .8, fnoise(75, 30, 120, 1.6, .3, .2)) * .6); return mix(img, (.09, .13, .08), ss(.52, .85, -fnoise(76, 30, 120, 1.6, .3, .2)) * .65)
@surf
def gravel():
    img = base((.36, .33, .33), 77, .08, 0); 
    for i, (c, s) in enumerate((((.46, .43, .42), 78), ((.27, .245, .26), 79), ((.41, .36, .33), 80))): img = mix(img, c, specks(s, 420, .003, .0075) * .85)
    return mix(img, INK, ss(.35, .8, fnoise(81, 40, 150, 1, 1, .1)) * .30)
@surf
def cardboard(): img = base((.46, .335, .205), 82, .05, .03); return mix(img, (.36, .25, .15), ss(.5, .9, np.sin(X * 2 * np.pi * 40)) * .16)
@surf
def cloth():
    n = fnoise(83, 3, 20, 1, .5); img = base((.55, .54, .54), 84, .04, .03) * (1 + .10 * n)[..., None]; return mix(img, (.30, .28, .32), ss(.03, .0, np.abs(fnoise(85, 1, 6))) * .30)
@surf
def leather(): img = base((.44, .40, .40), 86, .06, .03) * (1 + .08 * fnoise(87, 20, 90, 1, 1, .3))[..., None]; return mix(img, INK, cracks(88, 6, .0012) * .5)
@surf
def frost():
    img = masonry((.50, .575, .62), (.36, .43, .49), 2, 2, 0, .004, .004, 89, .04, .5, 0.)[0]; return mix(img, (.66, .70, .73), ss(.30, .75, fnoise(90, 2, 24)) * .65)
@surf
def wallpaper():
    img = base((.40, .47, .47), 91, .05, .03); s = (X * 6) % 1; img = mix(img, (.46, .53, .52), (s < .5) * .8); r = np.floor(Y * 6).astype(int); u, w = (X * 6 + .25) % 1 - .5, (Y * 6 + (np.floor(X * 6 + .25) % 2) * .5) % 1 - .5; d = np.hypot(u, w); an = np.arctan2(w, u); img = mix(img, (.56, .50, .40), ss(.02, -.02, d - .13 - .06 * np.cos(an * 4)) * .75); img = mix(img, (.44, .20, .17), (d < .055) * .7); return mix(img, (.30, .33, .34), ss(.4, .85, fnoise(92, 1, 5)) * .30)
@surf
def shelfstock():
    """Rows of boxed groceries, one shelf high per half tile."""
    r = np.random.default_rng(93); img = np.tile(np.array([.12, .10, .12]), (N, N, 1)); P = [(.48, .13, .11), (.55, .42, .13), (.13, .34, .37), (.24, .37, .16), (.33, .15, .35), (.55, .53, .49), (.52, .27, .10), (.15, .22, .40)]
    for row in range(3):
        x = 0
        while x < N:
            w = int(r.integers(26, 62)); h = int(N / 3 * r.uniform(.55, .86)); w = min(w, N - x); w = N - x if N - x - w < 22 else w; y1 = int((row + 1) * N / 3 - 12); y0 = y1 - h; c = np.array(P[r.integers(len(P))]); k = np.array(P[r.integers(len(P))]); b = np.tile(c, (h, w, 1)) * np.linspace(1.12, .82, h)[:, None, None]; yy, xx = np.mgrid[0:h, 0:w]; q = r.integers(4)
            if q == 0: b[(np.abs(yy - h * .45) < h * .16)] = k
            elif q == 1: b[np.hypot(xx - w / 2, yy - h * .45) < w * .30] = k
            elif q == 2: b[(yy > h * .2) & (yy < h * .62) & (xx > 4) & (xx < w - 4)] = (.56, .54, .50); b[(np.abs((yy % 9) - 4) < 1.4) & (yy > h * .26) & (yy < h * .56) & (xx > 8) & (xx < w - 8)] = k * .8
            else: b[(xx + yy) % 22 < 9] = k * .95
            b[:2] = INK; b[-2:] = INK; b[:, :2] = INK; b[:, -1:] = INK; img[y0:y1, x:x + w] = b; x += w
        img[int((row + 1) * N / 3 - 12):int((row + 1) * N / 3)] = (.40, .405, .43); img[int((row + 1) * N / 3 - 12):int((row + 1) * N / 3 - 10)] = INK
    return img * (1 + .06 * fnoise(94, 8, 80))[..., None]
@surf
def night():
    img = base((.105, .085, .20), 95, .25, .05); st = specks(96, 26, .0012, .0036); return mix(img, (.60, .56, .44), st * .9)
@surf
def books():
    r = np.random.default_rng(97); img = np.tile(np.array([.11, .08, .08]), (N, N, 1)); P = [(.40, .12, .11), (.14, .24, .34), (.46, .36, .16), (.17, .30, .20), (.30, .16, .30), (.45, .42, .38), (.38, .22, .12)]
    for row in range(3):
        x = 0; y1 = int((row + 1) * N / 3 - 10)
        while x < N: w = int(r.integers(12, 30)); w = N - x if N - x - w < 12 else w; h = int(N / 3 * r.uniform(.60, .85)); c = np.array(P[r.integers(len(P))]) * r.uniform(.8, 1.15); img[y1 - h:y1, x:x + w] = c; img[y1 - h + 10:y1 - h + 15, x + 2:x + w - 2] = (.52, .44, .24); img[y1 - h:y1, x:x + 2] = INK; img[y1 - h:y1 - h + 2, x:x + w] = INK; x += w
        img[y1:int((row + 1) * N / 3)] = (.34, .21, .12)
    return img * (1 + .06 * fnoise(98, 8, 80))[..., None]
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); names = sys.argv[1:] or list(S)
    for n in names: Image.fromarray((np.clip(S[n](), 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, n + ".jpg"), quality=88)
    print("SURFACES", len(names))
