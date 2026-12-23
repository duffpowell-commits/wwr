#!/usr/bin/env python3
"""The cut-outs from tools/portraits.tscn -> the framed pictures in models/portraits/ (rounded ink frame, halftone, a paper
edge round the person, like the comic cards). python3 tools/portrait_tiles.py <cut-out dir> [models/portraits]"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
S, UP, INK, PAPER = 384, 2, (13, 9, 15), (255, 245, 219)
BACK = {"sonny": (232, 64, 43), "madison": (120, 64, 140), "brittany": (33, 173, 168), "octavia": (255, 204, 51)}  # Ui.RED, PLUM, TEAL, YELLOW
src, out = sys.argv[1], (sys.argv[2:] or ["models/portraits"])[0]
os.makedirs(out, exist_ok=True)
N = S * UP

def mend(cut, who):
    """Two slips in the models' paint and mesh that only a close-up shows (pictures only, the models stay as they are)."""
    p = np.asarray(cut).astype(float).copy()
    if who == "madison":  # a lick of her fringe picked up the cardigan's blue: her own brown, same light and shade
        top = p[:int(N * .45)]
        blue = np.clip((top[..., 2] - top[..., 0] + 14) / 24, 0, 1)[..., None] * (top[..., 3:] > 0)
        box = top[int(N * .24):int(N * .42), int(N * .5):int(N * .66)]
        pale = (box[..., :3].max(-1) - box[..., :3].min(-1) < 48) & (box[..., 3] > 0)
        blue[int(N * .24):int(N * .42), int(N * .5):int(N * .66), 0][pale] = 1
        lum = top[..., :3].mean(-1, keepdims=True) / 70
        top[..., :3] = top[..., :3] * (1 - blue) + np.clip(np.array([112, 70, 28]) * np.clip(lum, .6, 1.25), 0, 255) * blue
    if who == "octavia_teen":  # a chip of bare white in her hair, by the ear
        side = p[int(N * .4):int(N * .62), :int(N * .2)]
        chip = Image.fromarray(((side[..., :3].min(-1) > 150) * 255).astype("uint8")).filter(ImageFilter.MaxFilter(9))
        side[np.asarray(chip) > 0] = [150, 100, 62, 255]
    if who == "octavia_baby":  # the dotted line where her onesie's two halves meet
        band = Image.fromarray(p[int(N * .78):int(N * .87)].astype("uint8"), "RGBA")
        shut = band.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9))
        b, c = np.asarray(band).astype(float), np.asarray(shut).astype(float)
        inside = np.asarray(band.getchannel("A").filter(ImageFilter.MinFilter(21)))[..., None] > 250
        p[int(N * .78):int(N * .87)] = np.where(inside & ((c - b).max(-1, keepdims=True) > 14), c, b)
    out = Image.fromarray(p.astype("uint8"), "RGBA")
    if who == "octavia_teen":  # daylight between two locks of hair: the shadow of the hair instead
        a = out.getchannel("A").point(lambda v: 255 if v > 110 else 0)
        ImageDraw.floodfill(a, (0, 0), 128)
        for x in (N - 1,):
            if a.getpixel((x, 0)) == 0: ImageDraw.floodfill(a, (x, 0), 128)
        hole = a.point(lambda v: 255 if v == 0 else 0).filter(ImageFilter.MaxFilter(7))
        back = Image.new("RGBA", (N, N), (0, 0, 0, 0)); back.paste((96, 62, 38, 255), (0, 0), hole)
        out = Image.alpha_composite(back, out)
    return out

for who in ["sonny", "madison", "brittany", "octavia_baby", "octavia_toddler", "octavia_adolescent", "octavia_teen"]:
    c = BACK[who.split("_")[0]]
    im = Image.new("RGB", (N, N), c)
    d = ImageDraw.Draw(im)
    light = tuple(int(v + (255 - v) * .38) for v in c)
    step = 34 * UP // 2
    for j in range(N // step + 2):          # halftone: dots grow toward the top corner, where the light comes from
        for i in range(N // step + 2):
            x, y = i * step + (step // 2 if j % 2 else 0), j * step
            r = step * .62 * max(0.0, 1 - (x * .55 + y * .8) / N)
            if r > 1: d.ellipse([x - r, y - r, x + r, y + r], fill=light)
    if not os.path.exists(f"{src}/{who}.png"): continue  # only the ones just shot
    cut = Image.open(f"{src}/{who}.png").convert("RGBA").resize((N, N), Image.LANCZOS)
    cut = mend(cut, who)
    a = cut.getchannel("A")
    hard = a.point(lambda v: 255 if v > 110 else 0)
    edge = hard.filter(ImageFilter.MaxFilter(17)).filter(ImageFilter.GaussianBlur(2)).point(lambda v: 255 if v > 128 else 0)
    im.paste(PAPER, (0, 0), edge.filter(ImageFilter.GaussianBlur(1)))
    ink = hard.filter(ImageFilter.MaxFilter(5))
    im.paste(INK, (0, 0), ink)
    im.paste(cut, (0, 0), a)
    d.rounded_rectangle([0, 0, N - 1, N - 1], radius=34 * UP, outline=INK, width=12 * UP)
    m = Image.new("L", (N, N), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, N - 1, N - 1], radius=34 * UP, fill=255)
    im = im.convert("RGBA"); im.putalpha(m)
    im.resize((S, S), Image.LANCZOS).save(f"{out}/{who}.png", optimize=True)
    print(who, os.path.getsize(f"{out}/{who}.png"))
