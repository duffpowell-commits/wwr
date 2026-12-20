"""Render a GLB in Blender Cycles (CPU): front, three-quarter and back on a light grey studio,
one PNG strip per model. Also a 390-px-tall phone-size front still.
Usage: python3 render.py MODEL.glb OUT_PREFIX"""
import math
import sys

import bpy
from mathutils import Vector

src, prefix = sys.argv[1], sys.argv[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
center = (lo + hi) / 2
h = hi.z - lo.z

scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 24
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("w")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.92, 0.92, 0.92, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.9

key = bpy.data.lights.new("key", "SUN")
key.energy = 3.0
ko = bpy.data.objects.new("key", key)
ko.rotation_euler = (math.radians(50), 0, math.radians(30))
scene.collection.objects.link(ko)

cam_data = bpy.data.cameras.new("cam")
cam_data.type = "ORTHO"
cam_data.ortho_scale = h * 1.15
cam = bpy.data.objects.new("cam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam


def shoot(angle_deg, path, w, hgt):
    a = math.radians(angle_deg)
    d = h * 3
    # glTF imports with -Y as the model's front in Blender after Y-up conversion
    cam.location = center + Vector((math.sin(a) * d, -math.cos(a) * d, 0))
    direction = center - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.render.resolution_x, scene.render.resolution_y = w, hgt
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


for ang, tag in ((0, "front"), (35, "three_quarter"), (180, "back")):
    shoot(ang, f"{prefix}_{tag}.png", 512, 640)
shoot(0, f"{prefix}_phone390.png", 312, 390)
print("rendered", prefix)
