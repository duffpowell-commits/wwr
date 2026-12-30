class_name Reaction
extends SkeletonModifier3D
## What a hit does to a body, on top of whatever clip it's playing (Duff, Dec 30: "needs combat reactions"). A few springs: the
## blow throws them, they swing back. So a jab and a haymaker don't look alike, a left doesn't look like a right, and two quick
## ones add up. It only draws: the fight's rules and its timing never ask it anything.
## Everybody on the cast's 24 bones can wear it. Skeleton space: +Z is where he's facing, +X is his left.

enum {FOLD, SIDE, TWIST, NOD, TILT, TURN, SAG, OUT, UP, N}  ## torso forward/left/turn, head the same, knees, arms out, arms up
const LIMIT := [1.0, .6, .95, .8, .6, 1.0, .75, 1.3, 1.5]
const STIFF := 110.0
const DAMP := 11.0     ## well under critical: they swing back past the middle once, then stand still
const THROW := 24.0    ## how hard a blow of power 1 sets the springs off
## How somebody stands while something's wrong with him. Springs pull him there and back.
const STANCES := {
	"": {},
	"stumble": {FOLD: .7, NOD: .3, TWIST: -.45, SAG: .4, OUT: .7},   # swung at nothing and went with it
	"winded": {FOLD: .26, NOD: .3, SAG: .16, OUT: .12},                 # one more and he's done
	"cower": {FOLD: .3, NOD: .45, SAG: .3, UP: .9},                     # The Intern, till somebody clears the way
}

var x := PackedFloat32Array()
var v := PackedFloat32Array()
var stance := ""
var clock := 0.0
var moved := Vector3.ZERO  ## how far the reaction took his head from where the clip has it (world)
var seen := Vector3.ZERO   ## that, as the health bars last drew it: bones move after the bars do, so it's a frame old
var bones := {}
var frozen := false  ## for looking at one moment of it (tools/reaction_lab.gd)

static func on(sk: Skeleton3D) -> Reaction:
	var r := Reaction.new()
	r.name = "Reaction"
	r.x.resize(N)
	r.v.resize(N)
	sk.add_child(r)
	for b in ["Hips", "Spine02", "Spine01", "Spine", "neck", "Head", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm",
			"LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot"]:
		r.bones[b] = sk.find_bone(b)
	r.active = false
	return r

## `way`: where the blow is going, in his own terms (x: to his left, y: to his front). `spin`: -1..1, which way it turns his
## head (his left is +). `low`: to the body, so he folds over it.
func jolt(way: Vector2, power: float, spin := 0.0, low := false) -> void:
	active = true
	var p := power * THROW
	v[SIDE] += way.x * p * .45
	v[TWIST] += spin * p * .75
	v[SAG] += p * (.4 if low else .2)
	v[OUT] += p * (.35 if low else .55)
	if low:
		v[FOLD] += p * .95
		v[NOD] += p * .5
	else:
		v[FOLD] += way.y * p * .45
		v[NOD] += way.y * p * .75
		v[TURN] += spin * p * 1.1
		v[TILT] += (way.x - spin * .4) * p * .4

func stand(as_what: String) -> void:
	if as_what != stance:
		stance = as_what
		active = true

## On the floor there's nothing to lean on: the clip has him.
func let_go() -> void:
	stance = ""
	x.fill(0.0)
	v.fill(0.0)
	moved = Vector3.ZERO
	active = false

func still() -> bool:
	for i in N:
		if absf(x[i]) > .004 or absf(v[i]) > .03:
			return false
	return stance == ""

func step(delta: float) -> void:
	clock += delta
	var want: Dictionary = STANCES[stance]
	var left := minf(delta, .25)
	while left > 0:
		var dt := minf(left, 1 / 120.0)
		left -= dt
		for i in N:
			var to: float = want.get(i, 0.0)
			if stance == "winded" and i in [FOLD, OUT]:
				to += sin(clock * 5.0) * .06  # getting his breath
			v[i] += (STIFF * (to - x[i]) - DAMP * v[i]) * dt
			x[i] = clampf(x[i] + v[i] * dt, -LIMIT[i], LIMIT[i])

func _process_modification_with_delta(delta: float) -> void:
	if not frozen:
		step(delta)
	if still() and not frozen:
		let_go.call_deferred()
		return
	var sk := get_skeleton()
	var was := sk.get_bone_global_pose(bones.Head).origin
	var body := Basis(Vector3.UP, x[TWIST] / 3.0) * Basis(Vector3.RIGHT, x[FOLD] / 3.0) * Basis(Vector3.BACK, -x[SIDE] / 3.0)
	_bend_knees(sk, maxf(0.0, x[SAG]))
	for b in ["Spine02", "Spine01", "Spine"]:
		_turn(sk, bones[b], body)
	var look := Basis(Vector3.UP, x[TURN] / 2.0) * Basis(Vector3.RIGHT, x[NOD] / 2.0) * Basis(Vector3.BACK, -x[TILT] / 2.0)
	_turn(sk, bones.neck, look)
	_turn(sk, bones.Head, look)
	for side in [1.0, -1.0]:
		var arm: String = "Left" if side > 0 else "Right"
		_turn(sk, bones[arm + "Arm"], Basis(Vector3.BACK, side * maxf(0.0, x[OUT])) * Basis(Vector3.RIGHT, -maxf(0.0, x[UP])))
		if x[UP] > .01:
			_turn(sk, bones[arm + "ForeArm"], Basis(Vector3.RIGHT, -x[UP] * 1.3))
	moved = sk.global_transform.basis * (sk.get_bone_global_pose(bones.Head).origin - was)

## Turn a bone by `by`, said in skeleton space, whatever its parents have done.
func _turn(sk: Skeleton3D, bone: int, by: Basis) -> void:
	if bone < 0:
		return
	var up := sk.get_bone_parent(bone)
	var over := sk.get_bone_global_pose(up).basis.orthonormalized() if up >= 0 else Basis.IDENTITY
	var now := sk.get_bone_global_pose(bone).basis.orthonormalized()
	sk.set_bone_pose_rotation(bone, (over.inverse() * by * now).get_rotation_quaternion())

## Down on his knees by the angle, feet where they were.
func _bend_knees(sk: Skeleton3D, by: float) -> void:
	if by < .01:
		return
	var thigh := sk.get_bone_global_pose(bones.LeftUpLeg).origin.distance_to(sk.get_bone_global_pose(bones.LeftLeg).origin)
	var shin := sk.get_bone_global_pose(bones.LeftLeg).origin.distance_to(sk.get_bone_global_pose(bones.LeftFoot).origin)
	var hips: Vector3 = sk.get_bone_pose_position(bones.Hips)
	sk.set_bone_pose_position(bones.Hips, hips - Vector3(0, (thigh + shin) * (1.0 - cos(by)), 0))
	for side in ["Left", "Right"]:
		_turn(sk, bones[side + "UpLeg"], Basis(Vector3.RIGHT, -by))
		_turn(sk, bones[side + "Leg"], Basis(Vector3.RIGHT, by * 2.0))
		_turn(sk, bones[side + "Foot"], Basis(Vector3.RIGHT, -by))
