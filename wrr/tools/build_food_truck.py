#!/usr/bin/env python3
"""Builds models/props/wrr/food_truck.glb: Brittany's food truck (the garage fight), modelled in code.

    python3 -m pip install bpy        # Blender as a Python module (5.3.1 used), no paid tools
    python3 tools/build_food_truck.py [out.glb]

Original studio design: no pack geometry, no real brand. A snub-nosed step van seen from its serving side, nose to
the left, with a giant burger on the roof: the roof is what shows over the fighters' heads in the fight camera.
Origin on the floor in the middle; 3.8 long with bumpers, 1.4 deep, so it stands between the garage wall and the fight area.

Nodes: food_truck (body) > awning (origin on its hinge, turn x to shut it), wheels_front, wheels_rear (one axle each,
origin on the axle, turn z to roll) and sign_spot (an empty on the roof board, for the name).
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from prop_kit import Kit  # noqa: E402

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "models/props/wrr/food_truck.glb")

COLORS = {
    "yellow": (0.98, 0.76, 0.20),   # the old box's yellow
    "red":    (0.91, 0.25, 0.17),   # Ui.RED
    "white":  (0.93, 0.91, 0.86),
    "teal":   (0.13, 0.55, 0.55),
    "glass":  (0.22, 0.36, 0.46),
    "glint":  (0.62, 0.82, 0.88),
    "dark":   (0.12, 0.11, 0.14),   # tyres, bumper, board
    "steel":  (0.55, 0.57, 0.62),
    "inside": (0.30, 0.17, 0.20),
    "warm":   (0.95, 0.55, 0.22),   # lit back wall of the kitchen
    "bun":    (0.85, 0.50, 0.18),
    "patty":  (0.34, 0.16, 0.10),
    "green":  (0.36, 0.74, 0.30),   # Ui.GREEN
    "cheese": (1.00, 0.80, 0.20),
}
L, D, ROOF = 1.8, .66, 2.22                    # half length, half depth, roof height
HX0, HX1, HY0, HY1 = -.62, 1.28, 1.06, 1.86    # serving hatch
AXLES, WHEEL_R, WHEEL_Y = (-1.12, 1.12), .36, .348   # 12 sides, flat side down


def body(k):
    p = k.part()
    p.hexa([(-L, .34), (L, .34), (L, ROOF - .05), (L - .05, ROOF), (-1.16, ROOF), (-1.36, ROOF - .14), (-1.58, 1.18), (-L, 1.02)],
           -D, D, "yellow", .045)
    c = k.part()
    c.box((HX0, HY0, D - .32), (HX1, HY1, D + .3), lambda x, y, z: "warm" if z < D - .3 else "inside", 0)   # shallow, so the lit back wall shows from above
    for x in AXLES:
        for s in (-1, 1):
            c.rod((x, WHEEL_Y, s * (D - .3)), (x, WHEEL_Y, s * (D + .2)), WHEEL_R + .08, "dark", 14)
    p.cut(c)
    p.box((-L + .02, .84, D - .02), (HX1 + .46, .95, D + .022), "red", .008)                     # belt stripe
    p.box((HX0 - .08, HY0 - .09, D - .05), (HX1 + .08, HY0, D + .13), "steel", .018)              # serving shelf
    for x, col in ((-.36, "red"), (-.10, "cheese")):                                              # ketchup, mustard
        p.rod((x, HY0, D - .04), (x, HY0 + .27, D - .04), .09, col, 8, .015)
        p.rod((x, HY0 + .26, D - .04), (x, HY0 + .40, D - .04), .042, col, 6, r2=.015)
    p.hexa([(-1.47, 1.16), (-.84, 1.16), (-.84, 1.80), (-1.25, 1.80)], D - .03, D + .02, "glass", .012)   # driver's window
    p.hexa([(-1.21, 1.24), (-1.09, 1.24), (-.96, 1.72), (-1.08, 1.72)], D, D + .028, "glint", 0)
    p.hexa([(-1.60, 1.20), (-1.55, 1.20), (-1.36, 1.98), (-1.41, 1.98)], -D + .10, D - .10, "glass", .012)  # windscreen
    for s in (-1, 1):
        p.rod((-L - .05, .80, s * .46), (-L + .05, .80, s * .46), .13, "white", 10, .02)           # headlights
    p.box((-L - .03, .66, -.26), (-L + .05, .92, .26), "dark", .015)                              # grille
    p.box((-L - .10, .32, -D - .02), (-L + .06, .50, D + .02), "steel", .03)                       # bumpers
    p.box((L - .06, .32, -D - .02), (L + .08, .50, D + .02), "steel", .03)
    # roof: the name board, then the burger
    for x in (-.95, .45):
        p.box((x - .05, ROOF - .03, .16), (x + .05, ROOF + .12, .26), "dark", 0)
    p.box((-1.36, ROOF + .07, .13), (.76, ROOF + .60, .29), "red", .035)
    b = (1.27, ROOF, .05)
    p.lathe(b, [(.26, -.02), (.26, .06)], "dark", 10)
    p.lathe(b, [(.36, .05), (.42, .10), (.42, .19), (.38, .22)], "bun")
    p.lathe(b, [(.44, .21), (.47, .25), (.47, .30), (.44, .34)], "patty")
    p.box((b[0] - .36, b[1] + .33, b[2] - .36), (b[0] + .36, b[1] + .375, b[2] + .36), "cheese", .01)
    p.lathe(b, [(.42, .36), (.50, .40), (.42, .44)], "green", 14, .022)
    p.lathe(b, [(.42, .43), (.44, .50), (.38, .63), (.23, .72), (0, .755)], "bun")
    for x, y, z in ((-.20, .665, .20), (.05, .655, .30), (.24, .665, .13), (-.03, .735, .06)):    # sesame
        p.box((b[0] + x - .035, b[1] + y - .02, b[2] + z - .025), (b[0] + x + .035, b[1] + y + .025, b[2] + z + .025), "white", 0)
    return p.finish("food_truck")


def awning(k, parent):
    """Red and white stripes as one slab, so there are no ink lines between them."""
    hinge = (0, 2.10, D - .01)   # high enough that a fighter backed up to the truck stays in front of it
    x0, x1, n = HX0 - .10, HX1 + .10, 7
    xs = [x0 + (x1 - x0) * i / n for i in range(n + 1)]
    y, z = hinge[1], hinge[2]
    p = k.part()
    p.across([(y - .05, z), (y + .02, z), (y - .15, z + .36), (y - .26, z + .38), (y - .26, z + .33), (y - .20, z + .32)], xs,
             lambda x, _y, _z: "white" if int((x - x0) / (x1 - x0) * n) % 2 else "red")
    return p.finish("awning", hinge, parent)


def axle(k, name, x, parent):
    p = k.part()
    for s in (-1, 1):
        p.rod((x, WHEEL_Y, s * (D - .22)), (x, WHEEL_Y, s * (D + .03)), WHEEL_R, "dark", 12, .04)
        p.rod((x, WHEEL_Y, s * (D + .02)), (x, WHEEL_Y, s * (D + .045)), .19, "white", 8)
    return p.finish(name, (x, WHEEL_Y, 0), parent)


k = Kit("food_truck", COLORS)
truck = body(k)
awning(k, truck)
axle(k, "wheels_front", AXLES[0], truck)
axle(k, "wheels_rear", AXLES[1], truck)
k.marker("sign_spot", (-.30, ROOF + .335, .31), truck)
k.export(OUT)
