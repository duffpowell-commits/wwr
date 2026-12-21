#!/usr/bin/env python3
"""Recolour the Kenney city-kit colour maps to the WRR comic palette (models/street/*/Textures).

Kenney's kits share one 512x512 swatch atlas per pack (Textures/colormap.png); every model in a pack
samples it. This writes Textures/colormap_wrr.png next to each original (the original stays byte for
byte, so the GLBs still import as shipped). CityKit (scripts/city_kit.gd) puts the WRR copy on the
toon material; each building then gets its own tint on top, so a row of the same pack reads as
different shopfronts.

The mapping is by hue, in HSV:
  - Kenney's cool blue-greys (walls, roofs, trim)  -> warm plum-greys (WRR ink is a plum black)
  - pale blue glass (light, low saturation)       -> pale teal glass
  - near-white walls                               -> WRR paper cream (Ui.PAPER 1, .96, .86)
  - greens (awnings, trim)                         -> WRR teal (Ui.TEAL hue); suburban greens (trees) -> Ui.GREEN
  - blues (glass)                                  -> teal-blue glass
  - purples and pinks                              -> WRR plum (Ui.PLUM hue)
  - oranges, reds, yellows                         -> kept, reds pulled to Ui.RED's hue
Run from wrr/: python3 tools/recolor_city.py   (needs Pillow). Deterministic: same input, same bytes.
"""
import colorsys
import os
import sys

from PIL import Image

PACKS = ["kenney_city_commercial", "kenney_city_suburban", "kenney_city_roads"]
PAPER = (1.0, 0.96, 0.86)
TEAL_H = colorsys.rgb_to_hsv(0.13, 0.68, 0.66)[0]
PLUM_H = colorsys.rgb_to_hsv(0.47, 0.25, 0.55)[0]
RED_H = colorsys.rgb_to_hsv(0.91, 0.25, 0.17)[0]
GREEN_H = colorsys.rgb_to_hsv(0.36, 0.74, 0.3)[0]
# Suburban greens are trees, hedges and lawns: they go to WRR green (Ui.GREEN), not teal.
GREEN_PACKS = {"kenney_city_suburban"}


def remap(r, g, b, green_h):
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    deg = h * 360
    if s < 0.08 and v > 0.85:  # white walls -> paper
        return tuple(round(c * v * 255) for c in PAPER)
    if s < 0.30 and 190 <= deg <= 270 and v < 0.8:  # cool greys -> plum greys, a little warmer and darker
        h, s, v = PLUM_H, min(1.0, s * 0.9 + 0.06), v * 0.92
    elif 90 <= deg < 175:  # greens -> teal (suburban: WRR green)
        h = green_h
    elif 175 <= deg < 250 and (s >= 0.30 or v >= 0.88):  # blues and pale glass -> teal-blue
        h, s = TEAL_H + 0.03, s * 0.85
    elif s < 0.30 and 190 <= deg <= 270:  # light cool greys (trim) -> light plum greys
        h, s = PLUM_H, min(1.0, s * 0.9 + 0.06)
    elif 250 <= deg < 335:  # purples, pinks -> plum
        h = PLUM_H
    elif deg >= 335 or deg < 12:  # reds -> WRR red
        h = RED_H
    r2, g2, b2 = colorsys.hsv_to_rgb(h, s, v)
    return round(r2 * 255), round(g2 * 255), round(b2 * 255)


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models", "street")
    for pack in PACKS:
        src = os.path.join(root, pack, "Textures", "colormap.png")
        im = Image.open(src).convert("RGBA")
        cache = {}
        px = im.load()
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, a = px[x, y]
                key = (r, g, b)
                if key not in cache:
                    cache[key] = remap(r, g, b, GREEN_H if pack in GREEN_PACKS else TEAL_H - 0.015)
                px[x, y] = cache[key] + (a,)
        out = os.path.join(root, pack, "Textures", "colormap_wrr.png")
        im.save(out, optimize=True)
        print("wrote", os.path.relpath(out, os.path.join(root, "..", "..")))
    return 0


if __name__ == "__main__":
    sys.exit(main())
