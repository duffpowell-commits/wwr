extends RefCounted
## Turns a character's idle, written down as a few numbers (cast.json), into a real looping clip for that body.
## Everything is said on a man standing straight, in centimetres and degrees: x to his left, y up, z the way he faces. Hands and elbows
## move with his chest, feet stay where they're put, and the knees and elbows work themselves out.

const RigActor = preload("res://rig_actor.gd")
const FPS := 10.0
const TORSO := ["Spine02", "Spine01", "Spine"]
const BASE := {
	"hx": 0.0, "hy": -2.0, "hz": 0.0, "hyaw": 0.0, "hroll": 0.0, "hlean": 0.0,   # hips: where, which way, tipped sideways, tipped forward
	"cp": 0.0, "cy": 0.0, "cr": 0.0, "np": 0.0, "ny": 0.0, "nr": 0.0, "sh": 0.0,  # chest and head: nod, turn, tilt. Shoulders up
	"lfx": 13.0, "lfz": 0.0, "lfy": 0.0, "lft": 14.0, "lfp": 0.0,                 # left foot: where, lifted, toes out, heel up
	"rfx": -13.0, "rfz": 0.0, "rfy": 0.0, "rft": 14.0, "rfp": 0.0,
	"lhx": 34.0, "lhy": 80.0, "lhz": 3.0, "lex": .4, "ley": 0.0, "lez": -1.0,     # left hand: where, and which way its elbow points
	"lhold": 0.0, "rhold": 0.0, "ltip": 0.0, "rtip": 0.0,                        # 1: what's in that hand stays level whatever the arm does, tipped this far forward
	"rhx": -34.0, "rhy": 80.0, "rhz": 3.0, "rex": -.4, "rey": 0.0, "rez": -1.0,
}
## Hands, said once: [x, y, z, elbow x, y, z] for the left. The right is its mirror.
const HANDS := {
	"hang": [34, 80, 3, .4, 0, -1], "loose": [38, 84, 8, .7, 0, -.7], "ape": [44, 82, 12, 1, .2, -.4], "fist": [35, 80, -2, .8, .2, -.6],
	"hip": [25, 97, 6, 1, .15, -.55], "pocket": [22, 88, 6, .6, .1, -.9], "belt": [13, 95, 16, 1, -.1, -.6], "back": [5, 92, -19, 1, 0, -.4],
	"cross_in": [-13, 109, 18, .7, -1, .1], "cross_out": [-17, 113, 23, .7, -1, .2], "clasp": [2, 90, 19, .8, -.1, -.7], "belly": [4, 103, 21, .8, -.6, -.5],
	"lapel": [12, 118, 17, .7, -1, -.2], "chest": [-4, 120, 17, .7, -1, 0], "chin": [2, 144, 17, .45, -1, .35], "mouth": [3, 150, 20, .5, -1, .3],
	"guard": [11, 139, 27, .5, -1, .1], "guard_low": [16, 122, 32, .6, -1, -.1], "peek": [8, 148, 20, .35, -1, .3],
	"brow": [17, 163, 10, 1, .1, .1], "neck": [13, 134, -8, 1, .4, .1], "up": [38, 178, 8, 1, 0, -.2], "wave": [46, 152, 16, .6, -1, -.1],
	"out": [62, 122, 12, .1, -1, -.4], "offer": [30, 112, 38, .5, -1, -.2], "tray": [30, 118, 32, .5, -1, -.2], "point": [16, 124, 52, .4, -1, 0],
	"steeple": [3, 114, 26, .8, -.8, -.2], "knee": [15, 66, 22, 1, .3, 0], "phone": [5, 110, 28, .5, -1, -.1], "pinch": [44, 164, 30, 1, .3, 0],
	"flex": [44, 156, 4, .9, -.35, 0], "strap": [13, 116, 17, .7, -1, -.3], "hug": [-17, 112, 15, .9, -.7, .5], "claw": [40, 128, 26, 1, -.3, -.3],
}

var sk: Skeleton3D
var rest := {}
var tall := 1.0

func _init(skeleton: Skeleton3D) -> void:
	sk = skeleton
	for b in sk.get_bone_count():
		rest[sk.get_bone_name(b)] = Transform3D(sk.get_bone_global_rest(b).basis.orthonormalized(), sk.get_bone_global_rest(b).origin)
	tall = rest.Hips.origin.y / 93.0

## What a baked clip was made from, so a test can tell when somebody changed a number and forgot to bake.
static func stamp(spec: Dictionary) -> String:
	return (JSON.stringify(spec) + FileAccess.get_file_as_string("res://tools/idles/poser.gd")).md5_text()

## One line of cast.json, hands spelled out.
static func spell(p: Dictionary) -> Dictionary:
	var out := {}
	for k in p:
		if k in ["l", "r"]:
			var h: Array = HANDS[p[k]]
			var side := 1.0 if k == "l" else -1.0
			for i in 3:
				out[k + "h" + "xyz"[i]] = h[i] * (side if i == 0 else 1.0)
				out[k + "e" + "xyz"[i]] = h[i + 3] * (side if i == 0 else 1.0)
	for k in p:
		if k not in ["l", "r"] and p[k] is not Array and p[k] is not String:
			out[k] = float(p[k])
	return out

## What he's doing at one moment of the loop.
static func moment(spec: Dictionary, t: float) -> Dictionary:
	var base := BASE.duplicate()
	base.merge(spell(spec.get("pose", {})), true)
	var length: float = spec.get("loop", 6.0)
	var out := base.duplicate()
	var keys: Array = [[0.0, {}]] + spec.get("does", []) + [[length, {}]]
	for i in range(1, keys.size()):
		if t <= float(keys[i][0]) + .0001:
			var a := base.duplicate()
			a.merge(spell(keys[i - 1][1]), true)
			var b := base.duplicate()
			b.merge(spell(keys[i][1]), true)
			var span: float = float(keys[i][0]) - float(keys[i - 1][0])
			var k := smoothstep(0.0, 1.0, (t - float(keys[i - 1][0])) / span) if span > 0 else 1.0
			for p in out:
				out[p] = lerpf(a[p], b[p], k)
			break
	for o in spec.get("rocks", []):  # [what, how far, how many times a loop, where it starts]
		out[o[0]] += float(o[1]) * sin(TAU * (t / length * float(o[2]) + (float(o[3]) if o.size() > 3 else 0.0)))
	var breath := sin(TAU * t / length * float(spec.get("breaths", 2)))
	var deep: float = spec.get("breath", 1.0)
	out.cp -= breath * 1.3 * deep
	out.sh += breath * 1.4 * deep
	out.np += breath * .8 * deep
	return out

func clip(spec: Dictionary, like: Animation) -> Animation:
	var out := Animation.new()
	out.length = spec.get("loop", 6.0)
	out.loop_mode = Animation.LOOP_LINEAR
	var n := int(round(out.length * FPS))
	var tracks := {}
	for t in like.get_track_count():
		var path := like.track_get_path(t)
		var bone := str(path.get_concatenated_subnames())
		var type := like.track_get_type(t)
		if type == Animation.TYPE_POSITION_3D and bone != "Hips":
			continue
		var at := out.add_track(type)
		out.track_set_path(at, path)
		out.track_set_interpolation_type(at, Animation.INTERPOLATION_LINEAR)
		tracks["pos" if type == Animation.TYPE_POSITION_3D else bone] = at
	for i in n + 1:
		var when := out.length * i / n
		var p := pose(moment(spec, fmod(when, out.length) if i < n else 0.0))
		for key in tracks:
			if key == "pos":
				out.position_track_insert_key(tracks[key], when, p.pos)
			elif p.has(key):
				out.rotation_track_insert_key(tracks[key], when, p[key])
	for t in range(out.get_track_count() - 1, -1, -1):
		if out.track_get_key_count(t) == 0:
			out.remove_track(t)
	return out

## Their own way of walking: the cast's legs, with what they do from the waist up carried over the top of them.
func walk(spec: Dictionary, like: Animation) -> Animation:
	var out: Animation = like.duplicate(true)
	var still := pose(moment(spec, 0.0))
	for t in range(out.get_track_count() - 1, -1, -1):
		var bone := str(out.track_get_path(t).get_concatenated_subnames())
		if out.track_get_type(t) == Animation.TYPE_POSITION_3D:  # their own hips and sockets, the same fit the shared clips get (rig_actor.gd, _fitted)
			if bone != "Hips":
				out.remove_track(t)
				continue
			for k in out.track_get_key_count(t):
				out.track_set_key_value(t, k, (out.track_get_key_value(t, k) as Vector3) * (rest.Hips.origin.y / RigActor.CLIP_HIPS))
			continue
		if out.track_get_type(t) != Animation.TYPE_ROTATION_3D or not still.has(bone) or bone == "Hips" or bone.contains("Leg") or bone.contains("Foot") or bone.contains("Toe"):
			continue
		for k in out.track_get_key_count(t):
			out.track_set_key_value(t, k, (out.track_get_key_value(t, k) as Quaternion).slerp(still[bone], .8))
	return out

static func _turn(pitch: float, yaw: float, roll: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(pitch)) * Basis(Vector3.BACK, deg_to_rad(roll))

## Every bone's own rotation, and where the hips are.
func pose(p: Dictionary) -> Dictionary:
	var world := {}  # bone -> its place in skeleton space
	var out := {}
	var hips := _turn(p.hlean, p.hyaw, p.hroll)
	var at: Vector3 = rest.Hips.origin + Vector3(p.hx, p.hy, p.hz) * tall
	world["Hips"] = Transform3D(hips * rest.Hips.basis, at)
	out["pos"] = at
	var by := hips
	for i in 3:
		by = hips * _turn(p.cp * (i + 1) / 3.0, p.cy * (i + 1) / 3.0, p.cr * (i + 1) / 3.0)
		_hang(world, TORSO[i], "Hips" if i == 0 else TORSO[i - 1], by)
	var look := _turn(p.np, p.ny, p.nr)
	_hang(world, "neck", "Spine", Basis(by.get_rotation_quaternion().slerp(look.get_rotation_quaternion(), .5)))
	_hang(world, "Head", "neck", look)
	var chest: Transform3D = world.Spine * (rest.Spine as Transform3D).affine_inverse()
	for side in ["Left", "Right"]:
		var s := "l" if side == "Left" else "r"
		var sign := 1.0 if side == "Left" else -1.0
		_hang(world, side + "Shoulder", "Spine", by * Basis(Vector3.BACK, deg_to_rad(sign * p.sh)))
		var arm: Vector3 = world[side + "Shoulder"] * ((rest[side + "Shoulder"] as Transform3D).affine_inverse() * rest[side + "Arm"].origin)
		var hand: Vector3 = chest * (Vector3(p[s + "hx"], p[s + "hy"], p[s + "hz"]) * tall)
		var pole: Vector3 = by * Vector3(p[s + "ex"], p[s + "ey"], p[s + "ez"])
		_limb(world, side + "Arm", side + "ForeArm", side + "Hand", arm, hand, pole, by)
		var grip: Basis = world[side + "ForeArm"].basis * rest[side + "ForeArm"].basis.inverse()
		var level := Basis(Vector3.UP, by.get_euler().y) * Basis(Vector3.RIGHT, deg_to_rad(p[s + "tip"]))
		_hang(world, side + "Hand", side + "ForeArm", Basis(grip.get_rotation_quaternion().slerp(level.get_rotation_quaternion(), clampf(p[s + "hold"], 0, 1))))
		var hip: Vector3 = world.Hips * ((rest.Hips as Transform3D).affine_inverse() * rest[side + "UpLeg"].origin)
		var out_ := deg_to_rad(sign * p[s + "ft"])
		var foot := Vector3(p[s + "fx"] * tall, rest[side + "Foot"].origin.y + (maxf(0.0, p[s + "fy"]) + 11.0 * sin(deg_to_rad(maxf(0.0, p[s + "fp"])))) * tall, p[s + "fz"] * tall)
		_limb(world, side + "UpLeg", side + "Leg", side + "Foot", hip, foot, Basis(Vector3.UP, out_) * Vector3(0, .1, 1), Basis(Vector3.UP, out_))
		var toes: Vector3 = rest[side + "ToeBase"].origin - rest[side + "Foot"].origin
		var straight := -atan2(toes.x, toes.z)  # their own toes already point out a bit
		_hang(world, side + "Foot", side + "Leg", Basis(Vector3.UP, out_ + straight) * Basis(Basis(Vector3.UP, -straight) * Vector3.RIGHT, deg_to_rad(p[s + "fp"])))
		_hang(world, side + "ToeBase", side + "Foot", Basis(Vector3.UP, out_ + straight))
	for bone in world:
		var up := sk.get_bone_parent(sk.find_bone(bone))
		var over: Basis = world[sk.get_bone_name(up)].basis if up >= 0 else Basis.IDENTITY
		out[bone] = (over.inverse() * world[bone].basis).get_rotation_quaternion()
	return out

## Put `bone` on the end of `up`, turned `by` from how it rests.
func _hang(world: Dictionary, bone: String, up: String, by: Basis) -> void:
	var at: Vector3 = world[up] * ((rest[up] as Transform3D).affine_inverse() * rest[bone].origin)
	world[bone] = Transform3D(by * rest[bone].basis, at)

## Two bones that have to reach from `from` to `to`, bending towards `pole`.
func _limb(world: Dictionary, upper: String, lower: String, end: String, from: Vector3, to: Vector3, pole: Vector3, by: Basis) -> void:
	var a: float = rest[upper].origin.distance_to(rest[lower].origin)
	var b: float = rest[lower].origin.distance_to(rest[end].origin)
	var way := to - from
	var far := clampf(way.length(), absf(a - b) + .5, (a + b) * .995)
	way = way.normalized()
	var side := (pole - way * pole.dot(way)).normalized()
	var along := (a * a + far * far - b * b) / (2.0 * far)
	var joint := from + way * along + side * sqrt(maxf(0.0, a * a - along * along))
	var tip := from + way * far
	for part in [[upper, from, joint, rest[lower].origin - rest[upper].origin], [lower, joint, tip, rest[end].origin - rest[lower].origin]]:
		var now := (by * (part[3] as Vector3)).normalized()
		by = Basis(Quaternion(now, ((part[2] as Vector3) - (part[1] as Vector3)).normalized())) * by
		world[part[0]] = Transform3D(by * rest[part[0]].basis, part[1])
