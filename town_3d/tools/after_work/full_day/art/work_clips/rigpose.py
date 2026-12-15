"""Pose helpers for the shared 24-bone cast rig (Blender 4.2, run through work_clips.py).

Original studio work: no third-party clips or mocap. Every clip is keyed from hand targets
(two-bone arm IK), planted ankles (two-bone leg IK) and a few spine/head angles, so the feet
stay on the floor and the hands land where the kitchen props are.

Space: the armature's own space in metres (x = the character's left, -y = forward, z = up).
The armature object is scaled 0.01, so bone data is in centimetres; CM converts.
"""
import math
import bpy
from mathutils import Matrix, Vector, Quaternion

CM = 100.0
SPINE = ["Spine02", "Spine01", "Spine"]


def _update():
    bpy.context.view_layer.update()


class Rig:
    def __init__(self, arm):
        self.obj = arm
        self.pb = arm.pose.bones
        self.rest = {b.name: b.matrix_local.copy() for b in arm.data.bones}
        self.len = {}
        for side in ("Left", "Right"):
            self.len[side + "Arm"] = (self.rest[side + "ForeArm"].translation - self.rest[side + "Arm"].translation).length
            self.len[side + "ForeArm"] = (self.rest[side + "Hand"].translation - self.rest[side + "ForeArm"].translation).length
            self.len[side + "UpLeg"] = (self.rest[side + "Leg"].translation - self.rest[side + "UpLeg"].translation).length
            self.len[side + "Leg"] = (self.rest[side + "Foot"].translation - self.rest[side + "Leg"].translation).length
        # A level standing stance. The rig's own rest pose is mid-stride (right foot back, heel up), so the
        # right leg takes the left leg's rest orientation mirrored (the rig mirrors bones as -x, y, z).
        def mirror(m):
            flip = lambda v: Vector((-v.x, v.y, v.z))
            return Matrix((-flip(m.col[0]), flip(m.col[1]), flip(m.col[2]))).transposed()
        self.ref = {}
        toe_in = 16.0  # the modelled foot splays ~28 degrees; a working stance is closer to 12
        for b in ("UpLeg", "Leg", "Foot", "ToeBase"):
            left = self.rest["Left" + b].to_3x3().normalized()
            if b in ("Foot", "ToeBase"):
                left = Matrix.Rotation(math.radians(toe_in), 3, 'Z') @ left
            self.ref["Left" + b] = left
            self.ref["Right" + b] = mirror(left)
        la = self.rest["LeftFoot"].translation
        self.ankle = {"Left": Vector((la.x * .82, la.y, la.z)), "Right": Vector((-la.x * .82, la.y, la.z))}
        self.hips_rest = self.rest["Hips"].translation.copy()

    # --- low level -------------------------------------------------------------------------
    def reset(self):
        for p in self.pb:
            p.rotation_mode = 'QUATERNION'
            p.rotation_quaternion = Quaternion()
            p.location = Vector()
            p.scale = Vector((1, 1, 1))
        _update()

    def _set_rot(self, name, rot3):
        p = self.pb[name]
        head = p.matrix.translation.copy()
        p.matrix = Matrix.Translation(head) @ rot3.to_4x4()
        if p.parent is not None:
            p.location = Vector()
        _update()

    def world_rot(self, name, axis, deg):
        """Turn a bone about an armature-space axis, on top of what its parent already did."""
        p = self.pb[name]
        r = Matrix.Rotation(math.radians(deg), 3, Vector(axis)) @ p.matrix.to_3x3().normalized()
        self._set_rot(name, r)

    def aim(self, name, direction, roll=0.0, up=None):
        """Point a bone along a direction. `up` pins its local z (used for palms and soles)."""
        p = self.pb[name]
        d = Vector(direction).normalized()
        cur = p.matrix.to_3x3().normalized()
        if up is None:
            q = cur.col[1].normalized().rotation_difference(d)
            r = q.to_matrix() @ cur
        else:
            z = Vector(up) - d * Vector(up).dot(d)
            if z.length < 1e-5:
                z = cur.col[2]
            z.normalize()
            x = d.cross(z).normalized()
            r = Matrix((x, d, z)).transposed()
        if roll:
            r = Matrix.Rotation(math.radians(roll), 3, d) @ r
        self._set_rot(name, r)

    def head_of(self, name):
        return self.pb[name].matrix.translation.copy()

    # --- body parts ------------------------------------------------------------------------
    def hips(self, shift=(0, 0, 0), yaw=0.0, pitch=0.0, sway=0.0):
        p = self.pb["Hips"]
        r = self.rest["Hips"].to_3x3()
        r = Matrix.Rotation(math.radians(yaw), 3, 'Z') @ Matrix.Rotation(math.radians(pitch), 3, 'X') @ Matrix.Rotation(math.radians(sway), 3, 'Y') @ r
        p.matrix = Matrix.Translation(self.hips_rest + Vector(shift) * CM) @ r.to_4x4()
        _update()

    def spine(self, lean=0.0, twist=0.0, side=0.0):
        """lean: forward degrees. twist: turn the chest to the character's left. side: bend to his left."""
        for b in SPINE:
            if lean:
                self.world_rot(b, (1, 0, 0), lean / 3.0)
            if twist:
                self.world_rot(b, (0, 0, 1), twist / 3.0)
            if side:
                self.world_rot(b, (0, 1, 0), -side / 3.0)

    def head(self, nod=0.0, turn=0.0, tilt=0.0):
        """nod: look down degrees. turn: to his left. tilt: ear to his left shoulder."""
        for b, share in (("neck", .4), ("Head", .6)):
            if nod:
                self.world_rot(b, (1, 0, 0), nod * share)
            if turn:
                self.world_rot(b, (0, 0, 1), turn * share)
            if tilt:
                self.world_rot(b, (0, 1, 0), -tilt * share)

    def shrug(self, side, deg):
        s = 1 if side == "Left" else -1
        self.world_rot(side + "Shoulder", (0, 1, 0), -s * deg)

    def _ik(self, root, upper, lower, target, pole, ups=(None, None)):
        a, b = self.len[upper], self.len[lower]
        s = self.head_of(upper)
        to = target - s
        d = max(abs(a - b) + .05, min(a + b - .05, to.length))
        n = to.normalized()
        cos_a = max(-1.0, min(1.0, (a * a + d * d - b * b) / (2 * a * d)))
        perp = pole - n * pole.dot(n)
        if perp.length < 1e-5:
            perp = Vector((0, -1, 0)) - n * Vector((0, -1, 0)).dot(n)
        perp.normalize()
        elbow = s + n * (a * cos_a) + perp * (a * math.sqrt(max(0.0, 1 - cos_a * cos_a)))
        self.aim(upper, elbow - s, up=ups[0])
        self.aim(lower, (s + n * d) - elbow, up=ups[1])

    def arm(self, side, hand, elbow=(0, .3, -1), hand_dir=None, thumb=None, roll=0.0):
        """hand: wrist position in metres. elbow: where the elbow leans (direction hint).
        hand_dir: where the fingers point. thumb: where the thumb side of the hand faces
        (palm down with fingers forward = thumb toward the body's midline; thumb up = a grip)."""
        self._ik(side + "Shoulder", side + "Arm", side + "ForeArm", Vector(hand) * CM, Vector(elbow))
        fore = self.pb[side + "ForeArm"].matrix.to_3x3().col[1].normalized()
        self.aim(side + "Hand", Vector(hand_dir) if hand_dir else fore, roll=roll, up=Vector(thumb) if thumb else None)

    def leg(self, side, ankle=None, knee=(0, -1, .15), heel=0.0):
        """ankle: where the ankle is planted (metres; default the standing spot). heel: degrees the heel lifts."""
        target = (Vector(ankle) * CM) if ankle else self.ankle[side]
        self._ik(None, side + "UpLeg", side + "Leg", target, Vector(knee), ups=(self.ref[side + "UpLeg"].col[2], self.ref[side + "Leg"].col[2]))
        foot = self.ref[side + "Foot"]
        if heel:
            foot = Matrix.Rotation(math.radians(heel), 3, 'X') @ foot
        self._set_rot(side + "Foot", foot)
        self._set_rot(side + "ToeBase", self.ref[side + "ToeBase"])

    def stand(self, shift=(0, 0, 0), yaw=0.0, pitch=0.0, sway=0.0):
        """Hips where asked, both feet planted on the floor."""
        self.hips(shift, yaw, pitch, sway)
        for side in ("Left", "Right"):
            self.leg(side)

    def key(self, frame):
        for p in self.pb:
            p.keyframe_insert("rotation_quaternion", frame=frame)
        self.pb["Hips"].keyframe_insert("location", frame=frame)
