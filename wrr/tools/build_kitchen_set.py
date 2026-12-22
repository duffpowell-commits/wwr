#!/usr/bin/env python3
"""Builds the stove and the counter that match the studio fryer (style mockup, Dec 21).

    python3 -m pip install bpy
    python3 tools/build_kitchen_set.py [out_dir]

Uses build_fryer.py's own shape kit, swatches and material, so metal, bevels and shading are the same
by construction. Same axes and rules as the fryer: metres, origin on the floor in the middle of the
1.0 x 1.0 m station, working surface at 0.9 m, placed at scale 1.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "models/props/wrr")
src = open(os.path.join(HERE, "build_fryer.py")).read()
assert src.rstrip().endswith("\nmain()")
sys.argv = ["build_fryer.py", os.path.join(OUT_DIR, "unused.glb")]
kit = {"__file__": os.path.join(HERE, "build_fryer.py"), "__name__": "fryer_kit"}
exec(compile(src.rstrip()[:-len("main()")], "build_fryer.py", "exec"), kit)
bpy, Part, COLORS = kit["bpy"], kit["Part"], kit["COLORS"]

# Added to the fryer's swatches (slots 10 up); scripts/studio_look.gd recolours "body" per station.
COLORS.update({
    "body":  (0.47, 0.46, 0.44),    # slot 10: counter fronts, the station's colour
    "wood":  (0.66, 0.34, 0.10),    # slot 11: PR #42's orange counter top, just under the clip point
    "woodlo": (0.50, 0.24, 0.07),   # slot 12: seams in the top
    "iron":  (0.15, 0.15, 0.18),    # slot 13: grate
    "ember": (0.95, 0.42, 0.06),    # slot 14: the glow under the grate, the stove's answer to the oil
    "redlo": (0.62, 0.15, 0.11),    # slot 15: oven door, Ui.RED with room for the light bands
})
kit["NAMES"][:] = list(COLORS)


def feet(p):
    for x in (-.37, .37):
        for z in (-.36, .34):
            p.rod((x, 0, z), (x, .13, z), .055, "dark", 8, r2=.04)


def bar_handle(p, x, y, half):
    p.box((x - half, y - .0275, .44), (x + half, y + .0275, .50), "wire", .014)


def stove(mat):
    p = Part()
    feet(p)
    p.box((-.47, .10, -.47), (.47, .66, .41), "steel", .025)
    p.box((-.43, .15, .38), (.43, .60, .45), "redlo", .018)                    # oven door
    p.box((-.27, .21, .44), (.27, .43, .462), "dark", .008)                    # its window
    bar_handle(p, 0, .525, .30)
    p.box((-.47, .62, -.47), (.47, .77, .47), "dark", .015)                    # control band, as on the fryer
    for x in (-.29, 0, .29):
        p.rod((x, .70, .45), (x, .70, .535), .062, "red", 10, .014)
        p.box((x - .012, .70, .53), (x + .012, .755, .548), "white", 0)
    hx, z0, z1 = .39, -.33, .36
    p.deck([-.5, -hx, hx, .5], [-.5, z0, z1, .5], {(1, 1)}, .80, .90, "steel", .018)
    p.well(-hx, hx, z0, z1, .72, .885, "shade")
    p.box((-hx - .004, .74, z0 - .004), (hx + .004, .79, z1 + .004), "ember", 0)
    t = .024                                                                    # grate: few chunky bars, or the ink closes the gaps at 844x390
    for z in (z0 + .02, z1 - .02):
        p.box((-hx + .01, .885, z - t), (hx - .01, .935, z + t), "iron", .008)
    for i in range(5):
        x = -.35 + i * .175
        p.box((x - t, .885, z0 + .02), (x + t, .935, z1 - .02), "iron", .008)
    p.box((-.5, .86, -.50), (.5, 1.24, -.42), "bright", .02)                   # splashback, the fryer's
    for i in range(2):
        for s in (-1, 1):
            p.box((min(s * .46, s * .485), .27 + i * .16, -.28), (max(s * .46, s * .485), .34 + i * .16, .18), "shade", .008)
    return p.finish("stove", (0, 0, 0), mat)


def counter(mat):
    p = Part()
    feet(p)
    p.box((-.47, .10, -.47), (.47, .78, .41), "steel", .025)                   # steel carcass
    for y0, y1 in ((.15, .43), (.465, .745)):                                   # two drawers in the station's colour
        p.box((-.43, y0, .38), (.43, y1, .45), "body", .018)
        bar_handle(p, 0, (y0 + y1) / 2 + .045, .15)
    p.box((-.47, .765, -.47), (.47, .81, .47), "dark", .008)                   # shadow band under the top
    p.box((-.5, .80, -.5), (.5, .90, .5), "wood", .018)                        # butcher block, the fryer deck's size
    for x in (-.17, .17):
        p.box((x - .008, .895, -.47), (x + .008, .9025, .47), "woodlo", 0)
    return p.finish("counter", (0, 0, 0), mat)


def export(name, build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ob = build(kit["material"]())
    path = os.path.abspath(os.path.join(OUT_DIR, name + ".glb"))
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True,
                              export_animations=False, export_image_format="AUTO", export_materials="EXPORT")
    m = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    m.calc_loop_triangles()
    print("TOTAL", name, len(m.loop_triangles), "tris,", os.path.getsize(path), "bytes ->", path)


export("stove", stove)
export("counter", counter)
