"""Re-bake the base colour of a reduced mesh from its full-detail Meshy source, on a fresh UV
layout, so the reduction's collapsed UV seams can't sample the atlas gaps.
Usage: python3 rebake.py SOURCE.glb REDUCED.glb OUT.glb TEX_SIZE"""
import sys

import bpy

src, low, out, size = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])

bpy.ops.wm.read_factory_settings(use_empty=True)


def load(path, name):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.name = name
    return o


hi = load(src, "hi")
lo = load(low, "lo")

# Fresh UVs on the reduced mesh.
bpy.ops.object.select_all(action="DESELECT")
lo.select_set(True)
bpy.context.view_layer.objects.active = lo
for uv in list(lo.data.uv_layers):
    lo.data.uv_layers.remove(uv)
lo.data.uv_layers.new(name="UVMap")
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.004)
bpy.ops.object.mode_set(mode="OBJECT")

# Bake target: one image in a fresh emission-free material on the reduced mesh.
img = bpy.data.images.new("octavia_basecolor", size, size)
mat = bpy.data.materials.new("octavia")
mat.use_nodes = True
nodes = mat.node_tree.nodes
bsdf = nodes["Principled BSDF"]
tex = nodes.new("ShaderNodeTexImage")
tex.image = img
lo.data.materials.clear()
lo.data.materials.append(mat)
nodes.active = tex

scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 1
bake = scene.render.bake
bake.use_selected_to_active = True
bake.use_cage = False
bake.cage_extrusion = 0.02
bake.max_ray_distance = 0.06
bake.margin = 8
bake.use_pass_direct = False
bake.use_pass_indirect = False
bake.use_pass_color = True

bpy.ops.object.select_all(action="DESELECT")
hi.select_set(True)
lo.select_set(True)
bpy.context.view_layer.objects.active = lo
bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"}, use_clear=True)

img.file_format = "PNG"
img.pack()
mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.9

bpy.ops.object.select_all(action="DESELECT")
lo.select_set(True)
bpy.data.objects.remove(hi, do_unlink=True)
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True,
                          export_image_format="JPEG", export_jpeg_quality=90)
tris = sum(len(p.vertices) - 2 for p in lo.data.polygons)
print("baked", out, "tris", tris)
