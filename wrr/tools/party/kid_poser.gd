extends "res://tools/idles/poser.gd"
## Octavia at any age, posed by the same sort of numbers as everybody else (poser.gd), on her own 21 bones. Her arms and legs are a different
## length at every age, so everything's said in those: hands in arm's lengths from the middle of her chest at shoulder height, feet in leg's
## lengths from where they stand (or, with "sit", from her hip), hips up and down in leg's lengths too. x is to her left.

const KID := {
	"hx": 0.0, "hy": -.04, "hz": 0.0, "hyaw": 0.0, "hroll": 0.0, "hlean": 0.0,
	"cp": 0.0, "cy": 0.0, "cr": 0.0, "np": 0.0, "ny": 0.0, "nr": 0.0, "sh": 0.0,
	"lhx": .62, "lhy": -.86, "lhz": .12, "lex": .5, "ley": -.2, "lez": -1.0,
	"rhx": -.62, "rhy": -.86, "rhz": .12, "rex": -.5, "rey": -.2, "rez": -1.0,
	"lfx": .03, "lfy": 0.0, "lfz": 0.0, "lfp": 0.0, "rfx": -.03, "rfy": 0.0, "rfz": 0.0, "rfp": 0.0,
	"sit": 0.0,
}
const KID_HANDS := {
	"down": [.62, -.86, .12, .5, -.2, -1], "up": [.86, .84, .10, 1, 0, -.2], "high": [.38, 1.0, .10, 1, 0, -.1], "out": [1.28, .12, .20, .1, -1, -.4],
	"clap": [.05, -.05, .72, 1, -.5, 0], "open": [.42, .02, .74, 1, -.4, 0], "cheek": [.26, -.04, .34, 1, -.7, .1], "heart": [.17, -.27, .38, 1, -.6, 0], "hip": [.62, -.55, .10, 1, .1, -.5],
	"point": [.30, .10, .98, .4, -1, 0], "disco": [.95, .84, .18, .6, -.6, -.2], "roll": [.10, -.12, .52, 1, -.4, 0], "head": [.24, .78, .06, 1, .1, 0],
	"hug": [.72, -.04, .62, .8, -.6, 0], "lap": [.30, -.62, .46, 1, -.2, -.3],
}
const SPINE := ["Spine", "Chest"]

var arm := 1.0
var leg_ := 1.0
var socket := {}

func _init(skeleton: Skeleton3D) -> void:
	super(skeleton)
	arm = _length(["LeftArm", "LeftForeArm", "LeftHand"])
	leg_ = _length(["LeftUpLeg", "LeftLeg", "LeftFoot"])

func _length(chain: Array) -> float:
	var out := 0.0
	for i in chain.size() - 1:
		out += (rest[chain[i]].origin as Vector3).distance_to(rest[chain[i + 1]].origin)
	return out

static func spell_kid(p: Dictionary) -> Dictionary:
	var out := {}
	for k in ["l", "r"]:
		if p.has(k):
			var h: Array = KID_HANDS[p[k]]
			var side := 1.0 if k == "l" else -1.0
			for i in 3:
				out[k + "h" + "xyz"[i]] = h[i] * (side if i == 0 else 1.0)
				out[k + "e" + "xyz"[i]] = h[i + 3] * (side if i == 0 else 1.0)
	for k in p:
		if k not in ["l", "r"]:
			out[k] = float(p[k])
	return out

static func moment_kid(spec: Dictionary, t: float) -> Dictionary:
	return between(KID, spec, t, spell_kid)

## What the numbers are at `t`: each line in "does" is laid over the pose, and it goes smoothly from one to the next.
static func between(from: Dictionary, spec: Dictionary, t: float, speller: Callable) -> Dictionary:
	var base := from.duplicate()
	base.merge(speller.call(spec.get("pose", {})), true)
	var keys: Array = [[0.0, {}]] + spec.get("does", []) + [[spec.length, {}]]
	for i in range(1, keys.size()):
		if t <= float(keys[i][0]) + .0001:
			var a := base.duplicate()
			a.merge(speller.call(keys[i - 1][1]), true)
			var b := base.duplicate()
			b.merge(speller.call(keys[i][1]), true)
			var span: float = float(keys[i][0]) - float(keys[i - 1][0])
			var k := smoothstep(0.0, 1.0, (t - float(keys[i - 1][0])) / span) if span > 0 else 1.0
			for p in a:
				a[p] = lerpf(a[p], b[p], k)
			return a
	return base

func pose(p: Dictionary) -> Dictionary:
	var world := {}
	var out := {}
	var hips := _turn(p.hlean, p.hyaw, p.hroll)
	var at: Vector3 = rest.Hips.origin + Vector3(p.hx, p.hy, p.hz) * leg_
	world["Hips"] = Transform3D(hips * rest.Hips.basis, at)
	out["pos"] = at
	var by := hips
	for i in 2:
		by = hips * _turn(p.cp * (i + 1) / 2.0, p.cy * (i + 1) / 2.0, p.cr * (i + 1) / 2.0)
		_hang(world, SPINE[i], "Hips" if i == 0 else SPINE[i - 1], by)
	var look := _turn(p.np, p.ny, p.nr)
	_hang(world, "Neck", "Chest", Basis(by.get_rotation_quaternion().slerp(look.get_rotation_quaternion(), .5)))
	_hang(world, "Head", "Neck", look)
	var chest: Transform3D = world.Chest * (rest.Chest as Transform3D).affine_inverse()
	var middle: Vector3 = (rest.LeftArm.origin + rest.RightArm.origin) / 2
	for side in ["Left", "Right"]:
		var s := "l" if side == "Left" else "r"
		var sign := 1.0 if side == "Left" else -1.0
		_hang(world, side + "Shoulder", "Chest", by * Basis(Vector3.BACK, deg_to_rad(sign * p.sh)))
		var from: Vector3 = world[side + "Shoulder"] * ((rest[side + "Shoulder"] as Transform3D).affine_inverse() * rest[side + "Arm"].origin)
		var hand: Vector3 = chest * (middle + Vector3(p[s + "hx"], p[s + "hy"], p[s + "hz"]) * arm)
		_limb(world, side + "Arm", side + "ForeArm", side + "Hand", from, hand, by * Vector3(p[s + "ex"], p[s + "ey"], p[s + "ez"]), by)
		var grip: Basis = world[side + "ForeArm"].basis * rest[side + "ForeArm"].basis.inverse()
		_hang(world, side + "ForeTwist", side + "ForeArm", grip)
		_hang(world, side + "Hand", side + "ForeTwist", grip)
		var hip: Vector3 = world.Hips * ((rest.Hips as Transform3D).affine_inverse() * rest[side + "UpLeg"].origin)
		var stand: Vector3 = rest[side + "Foot"].origin + Vector3(p[s + "fx"], p[s + "fy"] + .28 * sin(deg_to_rad(maxf(0.0, p[s + "fp"]))), p[s + "fz"]) * leg_
		var hang: Vector3 = hip + hips * (Vector3(p[s + "fx"], p[s + "fy"], p[s + "fz"]) * leg_)
		_limb(world, side + "UpLeg", side + "Leg", side + "Foot", hip, stand.lerp(hang, p.sit), hips * Vector3(sign * .15, .1, 1), hips)
		var flat := Basis.IDENTITY.slerp((world[side + "Leg"].basis * rest[side + "Leg"].basis.inverse() as Basis).orthonormalized(), p.sit)
		_hang(world, side + "Foot", side + "Leg", flat * Basis(Vector3.RIGHT, deg_to_rad(p[s + "fp"])))
	for bone in world:
		var up := sk.get_bone_parent(sk.find_bone(bone))
		var over: Basis = world[sk.get_bone_name(up)].basis if up >= 0 else Basis.IDENTITY
		out[bone] = (over.inverse() * world[bone].basis).get_rotation_quaternion()
	return out
