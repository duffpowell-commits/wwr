#!/usr/bin/env python3
"""Builds models/props/wrr/fryer.glb: the Ninth Round's twin-basket deep fryer, modelled in code.

    python3 -m pip install bpy        # Blender as a Python module (5.3.1 used), no paid tools
    python3 tools/build_fryer.py [out.glb]

Original studio design: no pack geometry, no brand names. Everything below is in metres in the
game's axes (x right, y up, z toward the player), origin on the floor in the middle of the
1.0 x 1.0 m station, deck at 0.9 m, so it drops on the FRYER station at scale 1.

Nodes: fryer (body) > oil_l, oil_r, basket_l, basket_r (each basket's origin is the middle of its
rim, so it can be dipped by moving y) and fry_spot (an empty in the left basket, for the food item).
One material, one 8 x 4 swatch texture (64 x 32 px), the KayKit way of colouring.
"""
import math
import os
import sys
import tempfile

import bpy  # first: it puts bmesh and mathutils on the path
import bmesh
from mathutils import Matrix, Vector

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "models/props/wrr/fryer.glb")

# name -> sRGB. Tuned in the game's kitchen light, which is bright: anything over about 0.5 grey clips to white there.
COLORS = {
    "steel":  (0.37, 0.41, 0.46),   # cabinet, deck
    "bright": (0.43, 0.47, 0.52),   # doors, splashback
    "shade":  (0.20, 0.22, 0.26),   # well walls, louvres
    "dark":   (0.11, 0.11, 0.14),   # control panel, feet
    "oil":    (0.74, 0.37, 0.03),
    "wire":   (0.80, 0.82, 0.84),   # baskets: the lightest metal, so they lift off the oil
    "red":    (0.91, 0.25, 0.17),   # Ui.RED: grips, knobs
    "yellow": (1.00, 0.80, 0.20),   # Ui.YELLOW: drain lever
    "green":  (0.36, 0.74, 0.30),   # Ui.GREEN: ready lamp
    "white":  (0.95, 0.95, 0.93),
}
NAMES = list(COLORS)


def v(x, y, z):
    """Game axes -> Blender axes (z up, front is -y)."""
    return Vector((x, -z, y))


class Part:
    """Collects simple shapes into one mesh; every face points its UVs at one swatch."""

    def __init__(self):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")

    def _take(self, tmp, color, xf=None):
        if xf is not None:
            bmesh.ops.transform(tmp, matrix=xf, verts=tmp.verts)
        i = NAMES.index(color)
        u, w = (i % 8 + .5) / 8, 1 - (i // 8 + .5) / 4
        bmesh.ops.recalc_face_normals(tmp, faces=tmp.faces)
        m = bpy.data.meshes.new("tmp")
        tmp.to_mesh(m)
        tmp.free()
        before = len(self.bm.faces)
        self.bm.from_mesh(m)
        bpy.data.meshes.remove(m)
        self.bm.faces.ensure_lookup_table()
        for f in self.bm.faces[before:]:
            f.smooth = True
            for loop in f.loops:
                loop[self.uv].uv = (u, w)

    def box(self, lo, hi, color, bevel=.02, tilt=0.0, open_top=False):
        """Bevelled box between two corners (game axes); tilt leans it back, degrees about x."""
        tmp = bmesh.new()
        bmesh.ops.create_cube(tmp, size=1)
        a, b = Vector(lo), Vector(hi)
        size, mid = b - a, (a + b) / 2
        bmesh.ops.scale(tmp, vec=(size.x, size.z, size.y), verts=tmp.verts)
        if bevel:
            bmesh.ops.bevel(tmp, geom=tmp.edges[:], offset=bevel, segments=1, affect="EDGES")
        self._take(tmp, color, Matrix.Translation(v(*mid)) @ Matrix.Rotation(math.radians(tilt), 4, "X"))

    def rod(self, a, b, r, color, sides=8, bevel=0.0, r2=None, caps=True):
        """Cylinder from a to b (game axes), optionally tapered, with bevelled ends."""
        a, b = v(*a), v(*b)
        tmp = bmesh.new()
        d = b - a
        bmesh.ops.create_cone(tmp, cap_ends=caps, segments=sides, radius1=r, radius2=r if r2 is None else r2, depth=d.length)
        if bevel:
            rims = [e for e in tmp.edges if any(len(f.verts) > 4 for f in e.link_faces)]
            bmesh.ops.bevel(tmp, geom=rims, offset=bevel, segments=1, affect="EDGES")
        turn = Matrix.Rotation(math.pi / sides, 4, "Z")
        self._take(tmp, color, Matrix.Translation((a + b) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4() @ turn)

    def deck(self, xs, zs, holes, y0, y1, color, bevel):
        """A slab with rectangular holes: cells of the xs/zs grid, minus the ones in `holes`."""
        tmp = bmesh.new()
        grid = {(i, j): tmp.verts.new(v(x, y0, z)) for i, x in enumerate(xs) for j, z in enumerate(zs)}
        faces = [tmp.faces.new((grid[i, j], grid[i + 1, j], grid[i + 1, j + 1], grid[i, j + 1]))
                 for i in range(len(xs) - 1) for j in range(len(zs) - 1) if (i, j) not in holes]
        up = bmesh.ops.extrude_face_region(tmp, geom=faces)
        bmesh.ops.translate(tmp, vec=(0, 0, y1 - y0), verts=[g for g in up["geom"] if isinstance(g, bmesh.types.BMVert)])
        bmesh.ops.recalc_face_normals(tmp, faces=tmp.faces)
        sharp = [e for e in tmp.edges if len(e.link_faces) == 2 and e.calc_face_angle() > .5]
        bmesh.ops.bevel(tmp, geom=sharp, offset=bevel, segments=1, affect="EDGES")
        flat = [e for e in tmp.edges if len(e.link_faces) == 2 and e.calc_face_angle() < .01]
        bmesh.ops.dissolve_limit(tmp, angle_limit=.01, edges=flat, verts=[])
        self._take(tmp, color)

    def well(self, x0, x1, z0, z1, y0, y1, color):
        """The inside of a tank: four walls facing in (the oil hides the floor)."""
        tmp = bmesh.new()
        ring = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
        lo = [tmp.verts.new(v(x, y0, z)) for x, z in ring]
        hi = [tmp.verts.new(v(x, y1, z)) for x, z in ring]
        for i in range(4):
            n = (i + 1) % 4
            tmp.faces.new((lo[i], lo[n], hi[n], hi[i]))
        i = NAMES.index(color)
        u, w = (i % 8 + .5) / 8, 1 - (i // 8 + .5) / 4
        mid = v((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
        for f in tmp.faces:
            f.normal_update()
            if f.normal.dot(mid - f.calc_center_median()) < 0:
                f.normal_flip()
        m = bpy.data.meshes.new("tmp")
        tmp.to_mesh(m)
        tmp.free()
        before = len(self.bm.faces)
        self.bm.from_mesh(m)
        bpy.data.meshes.remove(m)
        self.bm.faces.ensure_lookup_table()
        for f in self.bm.faces[before:]:
            f.smooth = False
            for loop in f.loops:
                loop[self.uv].uv = (u, w)

    def finish(self, name, at, mat, parent=None):
        """Bakes the part into an object whose origin is `at` (game axes)."""
        bmesh.ops.translate(self.bm, vec=-v(*at), verts=self.bm.verts)
        m = bpy.data.meshes.new(name)
        self.bm.to_mesh(m)
        self.bm.free()
        m.materials.append(mat)
        ob = bpy.data.objects.new(name, m)
        bpy.context.collection.objects.link(ob)
        ob.location = v(*at)
        if parent:
            ob.parent = parent
            ob.location = v(*at) - parent.location
        # big faces keep flat shading, bevels blend between them: clean toon bands and an unbroken ink line
        wn = ob.modifiers.new("normals", "WEIGHTED_NORMAL")
        wn.mode, wn.weight, wn.thresh, wn.keep_sharp = "FACE_AREA", 100, .01, True
        return ob


def material():
    w, h = 64, 32
    px = []
    for y in range(h):          # Blender images start at the bottom row
        for x in range(w):
            i = (h - 1 - y) // 8 * 8 + x // 8
            c = COLORS[NAMES[i]] if i < len(NAMES) else (1, 0, 1)
            px += [*c, 1]
    img = bpy.data.images.new("fryer_swatches", w, h)
    img.pixels = px
    img.filepath_raw = os.path.join(tempfile.mkdtemp(), "fryer_swatches.png")
    img.file_format = "PNG"
    img.save()
    mat = bpy.data.materials.new("fryer")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Metallic"].default_value = 0
    bsdf.inputs["Roughness"].default_value = .5
    mat.use_backface_culling = True
    return mat


WELL_X, WELL_HW, WELL_Z0, WELL_Z1 = .23, .185, -.33, .33   # each well: centre x, half width, back, front
OIL_Y = .80


def body(mat):
    p = Part()
    for x in (-.37, .37):
        for z in (-.36, .34):
            p.rod((x, 0, z), (x, .13, z), .055, "dark", 8, r2=.04)
    p.box((-.47, .10, -.47), (.47, .66, .41), "steel", .025)                   # cabinet
    for s in (-1, 1):                                                           # two doors with bar handles
        p.box((min(s * .03, s * .43), .15, .38), (max(s * .03, s * .43), .60, .45), "bright", .018)
        p.box((s * .23 - .10, .475, .44), (s * .23 + .10, .53, .50), "wire", .014)
    p.box((-.47, .62, -.47), (.47, .77, .47), "dark", .015)                    # control panel band
    for s in (-1, 1):                                                           # a dial and a lamp per tank
        p.rod((s * .29, .70, .45), (s * .29, .70, .535), .062, "red", 10, .014)
        p.box((s * .29 - .012, .70, .53), (s * .29 + .012, .755, .548), "white", 0)
        p.rod((s * .11, .70, .46), (s * .11, .70, .495), .032, "green" if s < 0 else "yellow", 8, .008)
    x0, x1 = WELL_X - WELL_HW, WELL_X + WELL_HW
    p.deck([-.5, -x1, -x0, x0, x1, .5], [-.5, WELL_Z0, WELL_Z1, .5], {(1, 1), (3, 1)}, .80, .90, "steel", .018)
    for s in (-1, 1):
        p.well(s * WELL_X - WELL_HW, s * WELL_X + WELL_HW, WELL_Z0, WELL_Z1, .70, .885, "shade")
    p.box((-.5, .86, -.50), (.5, 1.24, -.42), "bright", .02)                   # splashback
    p.rod((-.42, 1.13, -.375), (.42, 1.13, -.375), .02, "shade", 6)            # the rail baskets hang on
    for i in range(2):                                                          # vents on both sides
        for s in (-1, 1):
            p.box((min(s * .46, s * .485), .27 + i * .16, -.28), (max(s * .46, s * .485), .34 + i * .16, .18), "shade", .008)
    p.rod((0, .20, .40), (0, .20, .52), .035, "shade", 8, .008)                # drain valve and its lever
    p.box((-.018, .19, .49), (.018, .32, .525), "yellow", .008)
    return p.finish("fryer", (0, 0, 0), mat)


def oil(side, mat, parent):
    s = -1 if side == "l" else 1
    p = Part()
    p.box((s * WELL_X - WELL_HW - .004, OIL_Y - .05, WELL_Z0 - .004), (s * WELL_X + WELL_HW + .004, OIL_Y, WELL_Z1 + .004), "oil", 0)
    return p.finish("oil_" + side, (s * WELL_X, OIL_Y, 0), mat, parent)


def basket(side, rim_y, mat, parent):
    """Wire basket: thick rim, chunky bars (thin ones turn into solid ink), front handle with a red grip."""
    s = -1 if side == "l" else 1
    cx, y1, y0 = s * WELL_X, rim_y, rim_y - .20
    w, d, wb, db = .150, .265, .125, .235      # half sizes: rim, floor
    p = Part()
    t = .017
    for z in (-d, d):
        p.box((cx - w - t, y1 - t, z - t), (cx + w + t, y1 + t, z + t), "wire", .006)
    for x in (-w, w):
        p.box((cx + x - t, y1 - t, -d), (cx + x + t, y1 + t, d), "wire", .006)
    r = .014
    for z in (-d, d):                           # ribs down the ends
        for f in (-.36, .36):
            p.rod((cx + f * w, y1, z), (cx + f * wb, y0, math.copysign(db, z)), r, "wire", 4, caps=False)
    for x in (-w, w):                           # ribs down the sides
        for f in (-.56, 0, .56):
            p.rod((cx + x, y1, f * d), (cx + math.copysign(wb, x), y0, f * db), r, "wire", 4, caps=False)
    for f in (-1, 0, 1):                        # floor: few bars, so the oil shows through at 390 px
        p.rod((cx - wb, y0, f * db), (cx + wb, y0, f * db), r, "wire", 4, caps=False)
    for f in (-1, 1):
        p.rod((cx + f * wb, y0, -db), (cx + f * wb, y0, db), r, "wire", 4, caps=False)
    p.rod((cx, y1, d), (cx, y1 + .075, d + .17), .020, "wire", 6)            # handle
    p.rod((cx, y1 + .068, d + .15), (cx, y1 + .125, d + .36), .036, "red", 8, .012)
    p.box((cx - .05, y1 - .01, -d - .055), (cx + .05, y1 + .035, -d), "wire", .008)   # hook at the back
    return p.finish("basket_" + side, (cx, y1, 0), mat, parent)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat = material()
    b = body(mat)
    for side in "lr":
        oil(side, mat, b)
    basket("l", .95, mat, b)     # down in the oil
    basket("r", 1.12, mat, b)    # up on the rail, draining
    spot = bpy.data.objects.new("fry_spot", None)
    bpy.context.collection.objects.link(spot)
    spot.parent, spot.location = b, v(-WELL_X, .82, 0)
    os.makedirs(os.path.dirname(os.path.abspath(OUT)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT), export_format="GLB", export_apply=True, export_yup=True,
                              export_animations=False, export_image_format="AUTO", export_materials="EXPORT")
    dg = bpy.context.evaluated_depsgraph_get()
    total = 0
    for ob in bpy.data.objects:
        if ob.type == "MESH":
            m = ob.evaluated_get(dg).to_mesh()
            m.calc_loop_triangles()
            print("TRIS", ob.name, len(m.loop_triangles))
            total += len(m.loop_triangles)
    print("TOTAL", total, "tris,", len(bpy.data.materials), "material,", os.path.getsize(OUT), "bytes ->", OUT)


main()
