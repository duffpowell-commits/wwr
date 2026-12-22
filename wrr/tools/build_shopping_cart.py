#!/usr/bin/env python3
"""Builds models/props/wrr/shopping_cart.glb: Price Pharaoh's shopping cart (the grocery fights), modelled in code.

    python3 -m pip install bpy        # Blender as a Python module (5.3.1 used), no paid tools
    python3 tools/build_shopping_cart.py [out.glb]

Original studio design: no pack geometry, no real brand. The basket is solid panels with painted slots, because real
wire turns into solid ink at phone size. Origin on the floor in the middle, handle at -x, nose at +x; 1.06 long.

Nodes: shopping_cart (frame and basket) > wheels_front, wheels_rear (one axle each, origin on the axle, turn z to
roll) and groceries (hide it for an empty cart).
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from prop_kit import Kit  # noqa: E402

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "models/props/wrr/shopping_cart.glb")

# Price Pharaoh is lit very brightly: anything over about 0.5 grey clips to white there.
COLORS = {
    "steel":  (0.44, 0.49, 0.56),
    "slot":   (0.17, 0.19, 0.25),
    "inside": (0.27, 0.31, 0.38),
    "dark":   (0.12, 0.11, 0.14),
    "red":    (0.88, 0.22, 0.15),   # Ui.RED: handle, seat, bumper
    "gold":   (0.95, 0.70, 0.12),   # the Pharaoh's plate
    "green":  (0.30, 0.62, 0.26),
    "teal":   (0.10, 0.52, 0.52),
    "bread":  (0.78, 0.46, 0.18),
    "white":  (0.80, 0.80, 0.78),
}
# basket corners, side on: (x, y) and the half width there
TOP_R, TOP_F, BOT_F, BOT_R = (-.46, .96), (.52, .86), (.42, .46), (-.34, .46)
W_TOP, W_BOT, T = .30, .22, .035
AXLES, WHEEL_R = (-.36, .36), .10


def half(x, y):
    """Half width of the basket at a height: it flares upward."""
    return W_BOT + (W_TOP - W_BOT) * (y - .46) / .45


def edge(a, b, t):
    return a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t


def body(k):
    p = k.part()
    p.hexa([BOT_R, BOT_F, TOP_F, TOP_R], -1, 1, "steel", .015, half)
    c = k.part()                                                    # hollow it
    inner = [(BOT_R[0] + .03, .50), (BOT_F[0] - .03, .50), (TOP_F[0] - .02, 1.05), (TOP_R[0] + .02, 1.15)]
    c.hexa(inner, -1, 1, "inside", 0, lambda x, y: half(x, y) - T)
    p.cut(c)
    n = 6
    for s in (-1, 1):                                               # slots down the sides
        for i in range(n):
            f0, f1 = (i + .28) / n, (i + .80) / n
            quad = [edge(edge(BOT_R, BOT_F, f), edge(TOP_R, TOP_F, f), h) for f, h in ((f0, .20), (f1, .20), (f1, .80), (f0, .80))]
            side(p, quad, s)
    for i in range(3):                                              # and across the nose
        z = (i - 1) * .145
        lo, hi = edge(BOT_F, TOP_F, .22), edge(BOT_F, TOP_F, .78)
        p.hexa([(lo[0] - .02, lo[1]), (lo[0] + .012, lo[1]), (hi[0] + .012, hi[1]), (hi[0] - .02, hi[1])], z - .042, z + .042, "slot", 0)
    r = .028
    for s in (-1, 1):                                               # frame: one bent tube a side
        p.rod((-.36, .20, s * .23), (-.42, .74, s * .27), r, "steel", 6)
        p.rod((-.44, .92, s * .30), (-.56, 1.04, s * .30), r, "steel", 6)
        p.rod((-.40, .21, s * .23), (.40, .21, s * .19), r, "steel", 6)
        p.rod((.30, .21, s * .19), (.14, .48, s * .19), r, "steel", 6)
    p.box((-.38, .20, -.21), (.36, .235, .21), "slot", 0)           # bottom rack
    p.rod((-.56, 1.04, -.34), (-.56, 1.04, .34), .045, "red", 8, .012)
    p.box((-.625, .985, -.12), (-.50, 1.095, .12), "gold", .015)     # plate on the handle
    p.hexa([(-.40, .84), (-.36, .84), (-.42, 1.09), (-.46, 1.09)], -.24, .24, "red", .012)   # child seat back
    p.box((.50, .80, -.30), (.565, .875, .30), "red", .015)          # nose bumper
    return p.finish("shopping_cart")


def side(p, quad, s):
    """A painted slot lying on one flared side, 4 mm proud."""
    import bmesh
    from prop_kit import v
    tmp = bmesh.new()
    vs = [tmp.verts.new(v(x, y, s * (half(x, y) + .004))) for x, y in quad]
    f = tmp.faces.new(vs)
    f.normal_update()
    want = v(0, 0, s)
    if f.normal.dot(want) < 0:
        f.normal_flip()
    m = p.kit
    uv = tmp.loops.layers.uv.new("UVMap")
    for loop in f.loops:
        loop[uv].uv = m.uv("slot")
    import bpy
    me = bpy.data.meshes.new("slot")
    tmp.to_mesh(me)
    tmp.free()
    p.bm.from_mesh(me)
    bpy.data.meshes.remove(me)


def axle(k, name, x, parent):
    p = k.part()
    for s in (-1, 1):
        z = s * (.23 if x < 0 else .19)
        p.rod((x, WHEEL_R, z - .035), (x, WHEEL_R, z + .035), WHEEL_R, "dark", 10, .015)
        p.rod((x, WHEEL_R, z + s * .03), (x, WHEEL_R, z + s * .045), .045, "white", 6)
    return p.finish(name, (x, WHEEL_R, 0), parent)


def groceries(k, parent):
    p = k.part()
    p.box((-.28, .50, -.18), (-.04, .98, .06), "teal", .02)          # cereal
    p.box((.02, .50, -.17), (.22, 1.02, .02), "white", .02)          # milk, with its peaked top
    p.hexa([(.02, 1.00), (.22, 1.00), (.12, 1.10)], -.17, .02, "red", .008)
    p.rod((-.16, .84, .14), (.30, .90, .12), .075, "bread", 8, .03)  # a loaf
    p.lathe((.33, .60, -.07), [(0, 0), (.11, .06), (.13, .16), (.08, .27), (0, .31)], "green", 8)   # a cabbage
    return p.finish("groceries", (0, .5, 0), parent)


k = Kit("shopping_cart", COLORS)
cart = body(k)
axle(k, "wheels_front", AXLES[1], cart)
axle(k, "wheels_rear", AXLES[0], cart)
groceries(k, cart)
k.export(OUT)
