"""Reduce one Meshy GLB to a target triangle count in Blender (bpy), keeping UVs and the baked
texture. The head gets a bigger share of the budget than its area (faces are what the camera
reads): the mesh is split at the neck, each part is collapse-decimated to its own budget, and the
parts are rejoined. Usage: python3 lod.py SRC.glb OUT.glb TARGET_TRIS HEAD_FRACTION HEAD_SHARE"""
import json
import sys

import bpy
import bmesh

src, out = sys.argv[1], sys.argv[2]
target, head_frac, head_share = int(sys.argv[3]), float(sys.argv[4]), float(sys.argv[5])

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
for o in bpy.context.scene.objects:
    o.select_set(o in meshes)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()
body = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
# Meshy GLBs split vertices along every UV seam; weld them so the reduction can't tear the
# surface open along those seams (UVs stay per-loop, so the texture mapping is kept).
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.remove_doubles(threshold=0.00005)
bpy.ops.object.mode_set(mode="OBJECT")


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


src_tris = tris(body)
zs = [v.co.z for v in body.data.vertices]
zmin, zmax = min(zs), max(zs)
cut = zmax - (zmax - zmin) * head_frac

# Split: faces whose centre is above the neck line go to a separate head object.
bpy.ops.object.mode_set(mode="EDIT")
bm = bmesh.from_edit_mesh(body.data)
for f in bm.faces:
    f.select = f.calc_center_median().z >= cut
bmesh.update_edit_mesh(body.data)
bpy.ops.mesh.separate(type="SELECTED")
bpy.ops.object.mode_set(mode="OBJECT")
head = [o for o in bpy.context.selected_objects if o is not body][0]


def decimate(o, budget):
    n = tris(o)
    m = o.modifiers.new("lod", "DECIMATE")
    m.decimate_type = "COLLAPSE"
    m.use_collapse_triangulate = True
    m.ratio = min(1.0, budget / max(n, 1))
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier="lod")


head_tris_src, body_tris_src = tris(head), tris(body)
decimate(head, int(target * head_share))
decimate(body, int(target * (1 - head_share)))
head_tris, body_tris = tris(head), tris(body)

bpy.ops.object.select_all(action="DESELECT")
head.select_set(True)
body.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_apply=True, export_yup=True)
print(json.dumps({"src": src, "out": out, "src_tris": src_tris, "lod_tris": tris(body),
                  "head_tris": head_tris, "body_tris": body_tris,
                  "head_src": head_tris_src, "body_src": body_tris_src}))
