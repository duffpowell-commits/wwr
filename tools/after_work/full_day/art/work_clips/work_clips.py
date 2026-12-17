"""WRR kitchen work clips for the shared 24-bone cast rig. Original keyframed studio work.

Run (Blender 4.2 LTS, no GPU needed):
  blender -b --python tools/after_work/full_day/art/work_clips/work_clips.py -- \
      spike_full3d/models/duff.glb <out>/work_clips.glb [<sheet_dir>]

Writes one GLB that holds the skeleton and one animation per clip (no body mesh, no textures), and,
if a sheet directory is given, a strip of rendered frames per clip on Duff's real mesh so the
deformation can be checked by eye. tools/after_work/full_day/bake_work_clips.gd turns the GLB into
the AnimationLibrary the game loads.

Every position below is in the model's own space, in metres: x = Duff's left, -y = forward, z = up.
The work surface (grate, counter, basin rim) sits near z = 1.05 and about 0.45 in front of him.
"""
import math
import os
import sys
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rigpose  # noqa: E402

FPS = 30
# Resting hand poses: palm down on the counter edge, fingers forward.
R_READY = dict(hand=(-.20, -.34, 1.09), elbow=(-.55, .55, -.6), hand_dir=(.12, -1, -.12), thumb=(1, 0, 0))
L_READY = dict(hand=(.20, -.34, 1.09), elbow=(.55, .55, -.6), hand_dir=(-.12, -1, -.12), thumb=(-1, 0, 0))


def R_(x, y, z, d=(.1, -1, -.25), thumb=(.35, 0, 1), elbow=(-.55, .55, -.6)):
    """Right hand holding a tool: fingers forward and a little down, thumb side up."""
    return dict(hand=(x, y, z), elbow=elbow, hand_dir=d, thumb=thumb)


def L_(x, y, z, d=(-.1, -1, -.25), thumb=(-.35, 0, 1), elbow=(.55, .55, -.6)):
    return dict(hand=(x, y, z), elbow=elbow, hand_dir=d, thumb=thumb)


def RP(x, y, z, d=(.12, -1, -.12), elbow=(-.55, .55, -.6)):
    """Right hand flat, palm down."""
    return dict(hand=(x, y, z), elbow=elbow, hand_dir=d, thumb=(1, 0, 0))


def LP(x, y, z, d=(-.12, -1, -.12), elbow=(.55, .55, -.6)):
    return dict(hand=(x, y, z), elbow=elbow, hand_dir=d, thumb=(-1, 0, 0))


L_HIP = dict(hand=(.27, .03, 1.00), elbow=(1, .55, -.1), hand_dir=(-.5, -.3, -.8), thumb=(0, -1, 0))


def pose(R, shift=(0, -.03, -.025), yaw=0, sway=0, lean=10, twist=0, side=0, nod=14, turn=0, tilt=0,
         rh=None, lh=None, shrug=(0, 0), heel=(0, 0)):
    R.reset()
    R.hips(shift, yaw=yaw, sway=sway)
    R.leg("Left", heel=heel[0])
    R.leg("Right", heel=heel[1])
    R.spine(lean=lean, twist=twist, side=side)
    R.head(nod=nod, turn=turn, tilt=tilt)
    if shrug[0]:
        R.shrug("Left", shrug[0])
    if shrug[1]:
        R.shrug("Right", shrug[1])
    R.arm("Left", **(lh or L_READY))
    R.arm("Right", **(rh or R_READY))


# clip -> (loop, [(frame, pose kwargs), ...]). A loop's last key repeats its first.
def clips():
    c = {}
    ready = dict()
    c["work_idle"] = (True, [
        (0, ready),
        (36, dict(shift=(.006, -.032, -.031), lean=11.5, nod=16, rh=RP(-.20, -.345, 1.085), lh=LP(.20, -.345, 1.085))),
        (72, ready)])

    # --- grill -------------------------------------------------------------------------------
    tend_a = dict(lean=14, nod=24, rh=R_(-.07, -.31, 1.20), lh=LP(.25, -.30, 1.08))
    tend_b = dict(lean=15.5, nod=26, shift=(0, -.035, -.03), rh=R_(-.07, -.33, 1.165, d=(.1, -1, -.42)), lh=LP(.25, -.30, 1.08))
    c["grill_tend"] = (True, [(0, tend_a), (14, tend_b), (24, tend_a), (38, tend_b), (48, tend_a), (60, tend_a)])
    c["grill_flip"] = (False, [
        (0, tend_a),
        (5, dict(lean=18, nod=28, shift=(0, -.04, -.035), rh=R_(-.06, -.37, 1.145, d=(.05, -1, -.2)), lh=LP(.25, -.30, 1.08))),
        (10, dict(lean=13, nod=22, rh=R_(-.06, -.33, 1.29, d=(.05, -1, .12)), lh=LP(.25, -.30, 1.08), shrug=(0, 6))),
        (14, dict(lean=12, nod=20, rh=R_(-.04, -.35, 1.27, d=(.05, -1, .05), thumb=(-1, 0, -.25)), lh=LP(.25, -.30, 1.08), shrug=(0, 6))),
        (19, dict(lean=14, nod=24, rh=R_(-.07, -.32, 1.19, thumb=(-.2, 0, 1)), lh=LP(.25, -.30, 1.08))),
        (24, tend_a)])
    c["plate_up"] = (False, [
        (0, tend_a),
        (5, dict(lean=18, nod=28, shift=(0, -.04, -.035), rh=R_(-.06, -.37, 1.145, d=(.05, -1, -.2)), lh=LP(.25, -.30, 1.08))),
        (11, dict(lean=12, nod=20, twist=-8, rh=R_(-.20, -.33, 1.26, d=(-.2, -1, 0)), lh=LP(.25, -.30, 1.08))),
        (18, dict(lean=12, nod=22, twist=-20, turn=-14, shift=(-.02, -.03, -.025), rh=R_(-.44, -.27, 1.20, d=(-.55, -1, -.1)), lh=LP(.24, -.29, 1.08))),
        (22, dict(lean=13, nod=24, twist=-20, turn=-14, shift=(-.02, -.03, -.03), rh=R_(-.45, -.28, 1.15, d=(-.55, -1, -.45), thumb=(-.3, 0, 1)), lh=LP(.24, -.29, 1.08))),
        (30, tend_a)])
    c["place_down"] = (False, [
        (0, ready),
        (7, dict(lean=13, nod=20, twist=16, turn=18, shift=(.02, -.03, -.03), lh=LP(.40, -.30, 1.14, d=(.3, -1, -.3)), rh=RP(-.20, -.33, 1.09))),
        (11, dict(lean=12, nod=18, twist=14, turn=12, shift=(.02, -.03, -.025), lh=LP(.38, -.29, 1.24, d=(.2, -1, -.1)), rh=RP(-.20, -.33, 1.09))),
        (17, dict(lean=16, nod=26, twist=2, lh=LP(.05, -.38, 1.20, d=(-.1, -1, -.3)), rh=RP(-.21, -.33, 1.09))),
        (20, dict(lean=17, nod=28, twist=0, shift=(0, -.04, -.035), lh=LP(.04, -.39, 1.13, d=(-.1, -1, -.35)), rh=RP(-.21, -.33, 1.09))),
        (26, ready)])

    # --- fryer -------------------------------------------------------------------------------
    hold_hi = dict(lean=9, nod=18, rh=R_(-.07, -.31, 1.30, thumb=(.6, 0, 1)), lh=L_(.07, -.31, 1.30, thumb=(-.6, 0, 1)))
    hold_lo = dict(lean=17, nod=26, shift=(0, -.04, -.04), rh=R_(-.07, -.36, 1.13, thumb=(.6, 0, 1)), lh=L_(.07, -.36, 1.13, thumb=(-.6, 0, 1)))
    watch_a = dict(lean=8, nod=20, sway=3, shift=(.03, -.02, -.02), rh=R_(-.06, -.35, 1.14, thumb=(.6, 0, 1)), lh=L_HIP)
    watch_b = dict(lean=9, nod=22, sway=3.5, shift=(.034, -.022, -.026), rh=R_(-.06, -.355, 1.155, thumb=(.6, 0, 1)), lh=L_HIP)
    c["fry_lower"] = (False, [(0, hold_hi), (12, hold_lo), (16, hold_lo), (26, watch_a)])
    c["fry_wait"] = (True, [(0, watch_a), (24, watch_b), (30, dict(watch_b, rh=R_(-.06, -.35, 1.175, thumb=(.6, 0, 1)))), (36, watch_b), (60, watch_a)])
    c["fry_lift"] = (False, [
        (0, watch_a), (7, hold_lo), (14, hold_hi),
        (17, dict(hold_hi, rh=R_(-.07, -.31, 1.26, thumb=(.6, 0, 1)), lh=L_(.07, -.31, 1.26, thumb=(-.6, 0, 1)))),
        (20, hold_hi),
        (23, dict(hold_hi, rh=R_(-.07, -.31, 1.26, thumb=(.6, 0, 1)), lh=L_(.07, -.31, 1.26, thumb=(-.6, 0, 1)))),
        (26, hold_hi),
        (34, dict(lean=10, nod=20, twist=-18, turn=-12, rh=R_(-.38, -.26, 1.26, d=(-.5, -1, -.1), thumb=(.2, .3, 1)), lh=L_(-.24, -.34, 1.25, d=(-.5, -1, -.1), thumb=(-.6, 0, 1)))),
        (40, dict(lean=11, nod=24, twist=-18, turn=-12, rh=R_(-.40, -.27, 1.22, d=(-.5, -1, -.6), thumb=(-.5, .3, .8)), lh=L_(-.26, -.35, 1.22, d=(-.5, -1, -.6), thumb=(-1, 0, .2)))),
        (50, ready)])

    # --- dish sink -----------------------------------------------------------------------------
    def scrub(ang, lean=17):
        cx, cz, r = -.03, 1.13, .055
        return dict(lean=lean, nod=27, shift=(0, -.04, -.035), shrug=(0, 5),
                    lh=L_(.13, -.33, 1.10, d=(-.35, -1, -.2), thumb=(-.2, 0, 1)),
                    rh=RP(cx + r * math.cos(ang), -.35, cz + r * math.sin(ang), d=(.25, -1, -.55)))
    c["scrub"] = (True, [(i * 4, scrub(i * math.pi / 2, 17 + (i % 2))) for i in range(8)] + [(32, scrub(0))])
    rinse_a = dict(lean=15, nod=24, rh=R_(-.12, -.40, 1.17, thumb=(.5, 0, 1)), lh=L_(.12, -.40, 1.17, thumb=(-.5, 0, 1)))
    rinse_b = dict(lean=16, nod=26, twist=3, rh=R_(-.12, -.41, 1.20, thumb=(.5, 0, 1)), lh=L_(.12, -.40, 1.13, thumb=(-.5, 0, 1)))
    rinse_c = dict(lean=16, nod=26, twist=-3, rh=R_(-.12, -.40, 1.13, thumb=(.5, 0, 1)), lh=L_(.12, -.41, 1.20, thumb=(-.5, 0, 1)))
    c["rinse"] = (True, [(0, rinse_a), (12, rinse_b), (24, rinse_a), (36, rinse_c), (48, rinse_a)])
    c["rack"] = (False, [
        (0, rinse_a),
        (8, dict(lean=10, nod=18, rh=R_(-.12, -.34, 1.26, thumb=(.5, 0, 1)), lh=L_(.12, -.34, 1.26, thumb=(-.5, 0, 1)))),
        (17, dict(lean=11, nod=20, twist=-24, turn=-16, shift=(-.025, -.03, -.025), rh=R_(-.46, -.20, 1.22, d=(-.7, -1, -.1), thumb=(.2, .4, 1)), lh=L_(-.26, -.34, 1.22, d=(-.7, -1, -.1), thumb=(-.6, 0, 1)))),
        (22, dict(lean=13, nod=24, twist=-24, turn=-16, shift=(-.025, -.03, -.035), rh=R_(-.47, -.21, 1.14, d=(-.7, -1, -.2), thumb=(.2, .4, 1)), lh=L_(-.27, -.35, 1.14, d=(-.7, -1, -.2), thumb=(-.6, 0, 1)))),
        (32, ready)])

    # --- cold prep, salad, pass ---------------------------------------------------------------
    reach = dict(lean=15, nod=10, shift=(0, -.045, -.02), rh=R_(-.29, -.47, 1.22, d=(.2, -1, 0), thumb=(.8, 0, .6)), lh=L_(-.11, -.47, 1.22, d=(-.2, -1, 0), thumb=(-.8, 0, .6)), twist=-9)
    c["stock"] = (False, [
        (0, ready), (8, reach),
        (13, dict(reach, lean=12, rh=R_(-.29, -.44, 1.31, d=(.2, -1, 0), thumb=(.8, 0, .6)), lh=L_(-.11, -.44, 1.31, d=(-.2, -1, 0), thumb=(-.8, 0, .6)))),
        (22, dict(lean=12, nod=10, shift=(.02, -.045, -.02), twist=9, rh=R_(.11, -.44, 1.31, d=(.2, -1, 0), thumb=(.8, 0, .6)), lh=L_(.29, -.44, 1.31, d=(-.2, -1, 0), thumb=(-.8, 0, .6)))),
        (27, dict(lean=15, nod=12, shift=(.02, -.045, -.025), twist=9, rh=R_(.11, -.47, 1.22, d=(.2, -1, 0), thumb=(.8, 0, .6)), lh=L_(.29, -.47, 1.22, d=(-.2, -1, 0), thumb=(-.8, 0, .6)))),
        (38, ready)])
    think_a = dict(lean=3, nod=8, tilt=7, turn=6, sway=-3, shift=(-.03, -.01, -.012),
                   rh=dict(hand=(-.05, -.17, 1.47), elbow=(-.3, -.2, -1), hand_dir=(.25, -.1, 1), thumb=(.3, -1, 0)),
                   lh=dict(hand=(-.13, -.19, 1.15), elbow=(.8, .3, -.5), hand_dir=(-1, -.25, .1), thumb=(0, -.3, 1)))
    think_b = dict(think_a, nod=12, tilt=9, turn=2)
    c["think"] = (True, [(0, think_a), (30, think_b), (60, think_a)])
    c["toss"] = (False, [
        (0, ready),
        (6, dict(lean=15, nod=14, twist=-10, turn=-10, rh=RP(-.30, -.49, 1.18, d=(-.1, -1, -.5)), lh=LP(.20, -.33, 1.09))),
        (11, dict(lean=13, nod=22, twist=-2, rh=R_(-.05, -.39, 1.30, d=(.2, -1, -.5), thumb=(1, 0, .2)), lh=LP(.20, -.33, 1.09))),
        (14, dict(lean=14, nod=24, rh=R_(-.03, -.40, 1.25, d=(.2, -1, -.8), thumb=(.6, .2, .6)), lh=LP(.20, -.33, 1.09))),
        (17, dict(lean=14, nod=24, rh=R_(-.06, -.39, 1.28, d=(.2, -1, -.6), thumb=(1, 0, -.2)), lh=LP(.20, -.33, 1.09))),
        (24, ready)])
    c["bell"] = (False, [
        (0, ready),
        (5, dict(lean=7, nod=8, twist=-10, turn=-12, rh=RP(-.27, -.33, 1.36, d=(.1, -1, .3)), lh=LP(.20, -.33, 1.09), shrug=(0, 7))),
        (9, dict(lean=14, nod=18, twist=-12, turn=-12, shift=(0, -.035, -.035), rh=RP(-.28, -.38, 1.13, d=(.1, -1, -.3)), lh=LP(.20, -.33, 1.09))),
        (12, dict(lean=11, nod=12, twist=-10, turn=-10, rh=RP(-.27, -.36, 1.22, d=(.1, -1, 0)), lh=LP(.20, -.33, 1.09))),
        (20, ready)])

    # --- how the round went --------------------------------------------------------------------
    c["react_good"] = (False, [
        (0, ready),
        (6, dict(lean=3, nod=-4, rh=dict(hand=(-.27, -.20, 1.46), elbow=(-.6, .3, -1), hand_dir=(.1, -.3, 1), thumb=(1, .3, 0)), lh=LP(.21, -.32, 1.09), shrug=(0, 6))),
        (10, dict(lean=7, nod=12, shift=(0, -.03, -.05), rh=dict(hand=(-.25, -.17, 1.27), elbow=(-.5, .7, -.6), hand_dir=(.1, -.5, 1), thumb=(1, .3, 0)), lh=LP(.21, -.32, 1.09))),
        (15, dict(lean=5, nod=2, rh=dict(hand=(-.26, -.19, 1.33), elbow=(-.5, .6, -.8), hand_dir=(.1, -.4, 1), thumb=(1, .3, 0)), lh=LP(.21, -.32, 1.09))),
        (22, dict(lean=7, nod=10, rh=RP(-.21, -.31, 1.13), lh=LP(.20, -.33, 1.09))),
        (30, ready)])
    wince = dict(lean=-3, nod=30, turn=22, tilt=-8, shift=(0, .01, -.02), shrug=(11, 11),
                 rh=dict(hand=(-.03, -.20, 1.63), elbow=(-.8, -.2, -.5), hand_dir=(.5, .1, 1), thumb=(.3, -1, 0)), lh=LP(.22, -.30, 1.09))
    c["react_bad"] = (False, [
        (0, ready),
        (5, dict(lean=-5, nod=6, shift=(0, .015, -.01), shrug=(12, 12), rh=RP(-.24, -.26, 1.22, d=(.1, -1, .5)), lh=LP(.24, -.26, 1.20, d=(-.1, -1, .5)))),
        (12, wince),
        (24, dict(wince, nod=34, turn=26, shift=(0, .01, -.03))),
        (32, dict(lean=6, nod=18, turn=6, shrug=(3, 3), rh=RP(-.21, -.30, 1.16), lh=LP(.21, -.32, 1.09))),
        (40, ready)])
    brow = dict(lean=4, nod=6, tilt=6, sway=-2, shift=(-.02, -.015, -.015), lh=L_HIP,
                rh=dict(hand=(.09, -.19, 1.685), elbow=(-.9, -.35, .1), hand_dir=(1, .1, .25), thumb=(0, -.4, 1)))
    c["wipe_brow"] = (False, [
        (0, ready),
        (10, brow),
        (20, dict(brow, tilt=-4, turn=-8, rh=dict(hand=(-.10, -.20, 1.675), elbow=(-.9, -.35, .1), hand_dir=(1, .1, .25), thumb=(0, -.4, 1)))),
        (28, dict(lean=8, nod=10, lh=L_HIP, rh=dict(hand=(-.30, -.22, 1.34), elbow=(-.7, .3, -.7), hand_dir=(.2, -.6, -.8), thumb=(1, 0, 0)))),
        (40, ready)])
    return c


def build(src, out, sheet_dir):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o.parent is None:
            bpy.data.objects.remove(o)  # the importer's bone-shape helper
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    body = next(o for o in bpy.data.objects if o.type == 'MESH')
    arm.animation_data_clear()
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    scene = bpy.context.scene
    scene.render.fps = FPS
    R = rigpose.Rig(arm)
    arm.animation_data_create()
    made = {}
    for name, (loop, keys) in clips().items():
        action = bpy.data.actions.new(name)
        arm.animation_data.action = action
        for frame, kw in keys:
            pose(R, **kw)
            R.key(frame)
        for fc in action.fcurves:
            for k in fc.keyframe_points:
                k.interpolation = 'BEZIER'
                k.handle_left_type = k.handle_right_type = 'AUTO_CLAMPED'
            if loop:
                fc.modifiers.new('CYCLES')
        _unflip(action)
        action.use_fake_user = True
        made[name] = (loop, keys[-1][0])
        print("CLIP %s loop=%s frames=%d keys=%d" % (name, loop, keys[-1][0], len(keys)))
    if sheet_dir:
        sheets(scene, arm, made, sheet_dir)
    export(arm, body, made, out)


def _unflip(action):
    """Keep each bone's quaternion keys on one side so the blend never takes the long way round."""
    by_bone = {}
    for fc in action.fcurves:
        if fc.data_path.endswith("rotation_quaternion"):
            by_bone.setdefault(fc.data_path, [None] * 4)[fc.array_index] = fc
    for curves in by_bone.values():
        n = len(curves[0].keyframe_points)
        prev = None
        for i in range(n):
            q = [c.keyframe_points[i].co[1] for c in curves]
            if prev is not None and sum(a * b for a, b in zip(q, prev)) < 0:
                q = [-v for v in q]
                for c, v in zip(curves, q):
                    c.keyframe_points[i].co[1] = v
            prev = q
        for c in curves:
            c.update()


def sheets(scene, arm, made, out):
    os.makedirs(out, exist_ok=True)
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 10
    scene.cycles.use_denoising = False
    scene.cycles.device = 'CPU'
    world = bpy.data.worlds.new("w")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (.86, .86, .9, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 1.15
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", 'SUN'))
    sun.data.energy = 3
    sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
    scene.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.lens = 42
    pos, look = Vector((-1.7, -2.5, 1.75)), Vector((0, -.2, 1.12))
    cam.location = pos
    cam.rotation_euler = (look - pos).to_track_quat('-Z', 'Y').to_euler()
    scene.render.resolution_x, scene.render.resolution_y = 300, 400
    for name, (loop, last) in made.items():
        arm.animation_data.action = bpy.data.actions[name]
        n = 6
        for i in range(n):
            scene.frame_set(round(last * i / (n - (0 if loop else 1))))
            scene.render.filepath = os.path.join(out, "%s_%d.png" % (name, i))
            bpy.ops.render.render(write_still=True)


def export(arm, body, made, out):
    # Body mesh and textures stay out of the clip file: a one-triangle stand-in keeps the skin (and
    # so the Skeleton3D) in the export.
    mesh = bpy.data.meshes.new("clip_anchor")
    mesh.from_pydata([(0, 0, 0), (.001, 0, 0), (0, .001, 0)], [], [(0, 1, 2)])
    anchor = bpy.data.objects.new("clip_anchor", mesh)
    bpy.context.scene.collection.objects.link(anchor)
    anchor.parent = arm
    for b in arm.data.bones:
        anchor.vertex_groups.new(name=b.name)
    anchor.vertex_groups["Hips"].add([0, 1, 2], 1.0, 'REPLACE')
    anchor.modifiers.new("Armature", 'ARMATURE').object = arm
    bpy.data.objects.remove(body)
    arm.animation_data.action = None
    for name in made:
        track = arm.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, 0, bpy.data.actions[name])
    bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_animations=True,
                              export_animation_mode='NLA_TRACKS', export_force_sampling=True,
                              export_frame_step=1, export_optimize_animation_size=False,
                              export_optimize_animation_keep_anim_armature=True,
                              export_materials='NONE', export_skins=True, export_def_bones=False,
                              export_yup=True, export_apply=False)
    print("WROTE", out, os.path.getsize(out))


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    build(argv[0], argv[1], argv[2] if len(argv) > 2 else "")
