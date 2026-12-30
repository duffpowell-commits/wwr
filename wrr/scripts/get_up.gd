class_name GetUp
## Off the floor and back on his feet, for the cast. There's no clip for it, so it's four poses: flat (where the fall leaves him),
## sitting, a squat with one hand down, standing. Each limb is just told which way to point, so it fits every body on the cast's bones.
## Skeleton space, centimetres: +Z is where he's facing, +X is his left.

const LENGTH := .6
const TORSO := ["Spine02", "Spine01", "Spine"]
## where: hips. lean/chest/look: how far hips, chest and head tip forward (degrees). The rest: which way each limb points (right side; `l_` is his left).
const SIT := {"at": .24, "where": Vector3(0, 18, -16), "lean": -30, "chest": 18, "look": 10, "UpLeg": Vector3(-.25, .78, .65), "Leg": Vector3(-.05, -.75, .6),
	"Arm": Vector3(-.45, -.75, -.55), "ForeArm": Vector3(-.1, -.9, .1), "l_Arm": Vector3(.2, -.6, .75), "l_ForeArm": Vector3(-.1, .1, 1)}
const SQUAT := {"at": .42, "where": Vector3(0, 44, -24), "lean": 40, "chest": 58, "look": 15, "UpLeg": Vector3(-.4, .22, .9), "Leg": Vector3(.05, -1, -.3),
	"Arm": Vector3(-.15, -.95, .25), "ForeArm": Vector3(.05, -.9, .4), "l_Arm": Vector3(.3, -.7, .6), "l_ForeArm": Vector3(-.1, -.5, .85)}

static func clip(lib: AnimationLibrary, sk: Skeleton3D) -> Animation:
	var flat := lib.get_animation("flyup")
	var stand := lib.get_animation("idle")
	var tall := sk.get_bone_global_rest(sk.find_bone("Hips")).origin.y / 93.0
	var out := Animation.new()
	out.length = LENGTH
	var poses := [_pose(sk, SIT), _pose(sk, SQUAT)]
	for t in stand.get_track_count():
		var path := stand.track_get_path(t)
		var bone := sk.find_bone(path.get_concatenated_subnames())
		var from := flat.find_track(path, stand.track_get_type(t))
		if bone < 0 or from < 0:
			continue
		var n := out.add_track(stand.track_get_type(t))
		out.track_set_path(n, path)
		if stand.track_get_type(t) == Animation.TYPE_POSITION_3D:
			out.position_track_insert_key(n, 0, flat.position_track_interpolate(from, flat.length))
			out.position_track_insert_key(n, SIT.at, SIT.where * tall)
			out.position_track_insert_key(n, SQUAT.at, SQUAT.where * tall)
			out.position_track_insert_key(n, LENGTH, stand.position_track_interpolate(t, 0))
		else:
			out.rotation_track_insert_key(n, 0, flat.rotation_track_interpolate(from, flat.length))
			out.rotation_track_insert_key(n, SIT.at, poses[0][bone])
			out.rotation_track_insert_key(n, SQUAT.at, poses[1][bone])
			out.rotation_track_insert_key(n, LENGTH, stand.rotation_track_interpolate(t, 0))
		out.track_set_interpolation_type(n, Animation.INTERPOLATION_LINEAR)
	return out

## Every bone's own rotation for a pose.
static func _pose(sk: Skeleton3D, p: Dictionary) -> Array:
	var turned := []  # how far each bone has turned from where it rests, in skeleton space
	var out := []
	for b in sk.get_bone_count():
		var name_ := sk.get_bone_name(b)
		var up := sk.get_bone_parent(b)
		var by: Basis = turned[up] if up >= 0 else Basis.IDENTITY
		var left := name_.begins_with("Left")
		var limb := name_.trim_prefix("Left").trim_prefix("Right")
		if name_ == "Hips":
			by = _tip(p.lean)
		elif name_ in TORSO:
			by = _tip(lerpf(p.lean, p.chest, (TORSO.find(name_) + 1) / 3.0))
		elif name_ in ["neck", "Head"]:
			by = _tip(p.look if name_ == "Head" else (p.look + p.chest) / 2.0)
		elif limb == "Foot":
			by = Basis.IDENTITY  # flat on the floor
		elif limb in ["UpLeg", "Leg", "Arm", "ForeArm"]:
			var to: Vector3 = p.get("l_" + limb, p[limb] * Vector3(-1, 1, 1)) if left else p[limb]
			var kids := sk.get_bone_children(b)
			var now := (by * (sk.get_bone_global_rest(kids[0]).origin - sk.get_bone_global_rest(b).origin)).normalized()
			by = Basis(Quaternion(now, to.normalized())) * by
		turned.append(by)
		var world := by * sk.get_bone_global_rest(b).basis.orthonormalized()
		var over: Basis = turned[up] * sk.get_bone_global_rest(up).basis.orthonormalized() if up >= 0 else Basis.IDENTITY
		out.append((over.inverse() * world).get_rotation_quaternion())
	return out

static func _tip(deg: float) -> Basis:
	return Basis(Vector3.RIGHT, deg_to_rad(deg))
