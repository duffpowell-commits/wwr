"""Shared shapes for the studio-made props (build_food_truck.py, build_shopping_cart.py): simple solids,
one swatch texture, one material, GLB out. Needs Blender as a Python module: python3 -m pip install bpy (5.3.1 used).

Every coordinate is in metres in the game's axes (x right, y up, z toward the player). Colours are swatch names;
where a shape takes `color` it can also be a function of a face's centre (x, y, z) that returns a name, so one
unbroken surface can be striped without extra ink lines.
"""
import math
import os
import tempfile

import bpy  # first: it puts bmesh and mathutils on the path
import bmesh
from mathutils import Matrix, Vector


def v(x, y, z):
    """Game axes -> Blender axes (z up, front is -y)."""
    return Vector((x, -z, y))


def back(p):
    return (p.x, p.z, -p.y)


class Kit:
    def __init__(self, name, colors):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.name, self.colors, self.names = name, colors, list(colors)
        assert len(self.names) <= 32
        self.mat = self._material()

    def uv(self, color):
        i = self.names.index(color)
        return (i % 8 + .5) / 8, 1 - (i // 8 + .5) / 4

    def _material(self):
        """8 x 4 swatches on a 64 x 32 texture, the KayKit way of colouring."""
        w, h, px = 64, 32, []
        for y in range(h):          # Blender images start at the bottom row
            for x in range(w):
                i = (h - 1 - y) // 8 * 8 + x // 8
                px += [*(self.colors[self.names[i]] if i < len(self.names) else (1, 0, 1)), 1]
        img = bpy.data.images.new(self.name + "_swatches", w, h)
        img.pixels = px
        img.filepath_raw = os.path.join(tempfile.mkdtemp(), self.name + "_swatches.png")
        img.file_format = "PNG"
        img.save()
        mat = bpy.data.materials.new(self.name)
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

    def part(self):
        return Part(self)

    def marker(self, name, at, parent):
        """An empty the game can read a position from."""
        ob = bpy.data.objects.new(name, None)
        bpy.context.collection.objects.link(ob)
        ob.parent, ob.location = parent, v(*at) - parent.location
        return ob

    def export(self, out):
        os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=os.path.abspath(out), export_format="GLB", export_apply=True, export_yup=True,
                                  export_animations=False, export_image_format="AUTO", export_materials="EXPORT")
        dg, total = bpy.context.evaluated_depsgraph_get(), 0
        for ob in bpy.data.objects:
            if ob.type == "MESH":
                m = ob.evaluated_get(dg).to_mesh()
                m.calc_loop_triangles()
                print("TRIS", ob.name, len(m.loop_triangles))
                total += len(m.loop_triangles)
        print("TOTAL", total, "tris,", len(bpy.data.materials), "material,", os.path.getsize(out), "bytes ->", out)


class Part:
    """Collects simple shapes into one mesh."""

    def __init__(self, kit):
        self.kit, self.bm = kit, bmesh.new()
        self.bm.loops.layers.uv.new("UVMap")

    def _take(self, tmp, color, xf=None, bevel=0.0):
        """Bevels a finished solid's hard edges, colours it and adds it to the part."""
        if xf is not None:
            bmesh.ops.transform(tmp, matrix=xf, verts=tmp.verts)
        bmesh.ops.recalc_face_normals(tmp, faces=tmp.faces)
        if bevel:
            hard = [e for e in tmp.edges if len(e.link_faces) == 2 and e.calc_face_angle() > .45]
            bmesh.ops.bevel(tmp, geom=hard, offset=bevel, segments=1, affect="EDGES")
            bmesh.ops.recalc_face_normals(tmp, faces=tmp.faces)
        m = bpy.data.meshes.new("tmp")
        tmp.to_mesh(m)
        tmp.free()
        before = len(self.bm.faces)
        self.bm.from_mesh(m)
        bpy.data.meshes.remove(m)
        self.bm.faces.ensure_lookup_table()
        uv = self.bm.loops.layers.uv.active
        for f in self.bm.faces[before:]:
            f.smooth = True
            at = self.kit.uv(color(*back(f.calc_center_median())) if callable(color) else color)
            for loop in f.loops:
                loop[uv].uv = at

    def box(self, lo, hi, color, bevel=.02):
        a, b = Vector(lo), Vector(hi)
        self.hexa([(a.x, a.y), (b.x, a.y), (b.x, b.y), (a.x, b.y)], a.z, b.z, color, bevel)

    def hexa(self, profile, z0, z1, color, bevel=.02, taper=None):
        """A side outline [(x, y)...] pushed through z0..z1. taper(x, y) -> half width instead, for flared shapes."""
        tmp = bmesh.new()
        rings = [[tmp.verts.new(v(x, y, z if taper is None else math.copysign(taper(x, y), z))) for x, y in profile] for z in (z0, z1)]
        n = len(profile)
        tmp.faces.new(rings[0])
        tmp.faces.new(rings[1])
        for i in range(n):
            tmp.faces.new((rings[0][i], rings[0][(i + 1) % n], rings[1][(i + 1) % n], rings[1][i]))
        self._take(tmp, color, bevel=bevel)

    def across(self, outline, xs, color, bevel=.0):
        """An outline in (y, z) run along x with a cut at every xs, so `color` can stripe it by x."""
        tmp = bmesh.new()
        rings = [[tmp.verts.new(v(x, y, z)) for y, z in outline] for x in xs]
        n = len(outline)
        tmp.faces.new(rings[0])
        tmp.faces.new(rings[-1])
        for a, b in zip(rings, rings[1:]):
            for i in range(n):
                tmp.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        self._take(tmp, color, bevel=bevel)

    def rod(self, a, b, r, color, sides=8, bevel=0.0, r2=None):
        """Cylinder from a to b, optionally tapered, with bevelled ends."""
        a, b = v(*a), v(*b)
        d = b - a
        tmp = bmesh.new()
        bmesh.ops.create_cone(tmp, cap_ends=True, segments=sides, radius1=r, radius2=r if r2 is None else r2, depth=d.length)
        if bevel:
            rims = [e for e in tmp.edges if any(len(f.verts) > 4 for f in e.link_faces)]
            bmesh.ops.bevel(tmp, geom=rims, offset=bevel, segments=1, affect="EDGES")
        turn = Matrix.Rotation(math.pi / sides, 4, "Z")
        self._take(tmp, color, Matrix.Translation((a + b) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4() @ turn)

    def lathe(self, at, outline, color, sides=12, wobble=0.0):
        """An outline [(radius, y)...] spun round a vertical axis; wobble lifts every other point (lettuce)."""
        tmp = bmesh.new()
        rings = []
        for r, y in outline:
            if r <= 0:
                rings.append([tmp.verts.new(v(at[0], at[1] + y, at[2]))])
                continue
            rings.append([tmp.verts.new(v(at[0] + r * math.cos(math.tau * i / sides), at[1] + y + (wobble if i % 2 else -wobble),
                                          at[2] + r * math.sin(math.tau * i / sides))) for i in range(sides)])
        for a, b in zip(rings, rings[1:]):
            for i in range(sides):
                j = (i + 1) % sides
                q = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]
                tmp.faces.new(list(dict.fromkeys(q)))
        for ring in (rings[0], rings[-1]):
            if len(ring) > 2:
                tmp.faces.new(ring)
        self._take(tmp, color)

    def cut(self, cutter):
        """Subtracts another part; the new faces keep the cutter's colours."""
        def ob(bm):
            m = bpy.data.meshes.new("cut")
            bm.to_mesh(m)
            bm.free()
            o = bpy.data.objects.new("cut", m)
            bpy.context.collection.objects.link(o)
            return o
        a, b = ob(self.bm), ob(cutter.bm)
        mod = a.modifiers.new("cut", "BOOLEAN")
        mod.operation, mod.solver, mod.object = "DIFFERENCE", "EXACT", b
        dg = bpy.context.evaluated_depsgraph_get()
        m = bpy.data.meshes.new_from_object(a.evaluated_get(dg))
        self.bm = bmesh.new()
        self.bm.from_mesh(m)
        for o in (a, b):
            bpy.data.objects.remove(o)
        bpy.data.meshes.remove(m)

    def finish(self, name, at=(0, 0, 0), parent=None):
        """Bakes the part into a node whose origin is `at`."""
        bmesh.ops.translate(self.bm, vec=-v(*at), verts=self.bm.verts)
        m = bpy.data.meshes.new(name)
        self.bm.to_mesh(m)
        self.bm.free()
        m.materials.clear()
        m.materials.append(self.kit.mat)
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
