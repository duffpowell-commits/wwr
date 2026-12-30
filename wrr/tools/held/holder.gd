extends "res://tools/idles/poser.gd"
## Duff with something in his hands (held.json). The thing is what's posed (px, py, pz where its grips are, pp, pw, pr how it's tipped, turned and
## rolled) and his hands go to it, so they can't come off. In the game it hangs from his right hand, exactly where it was posed.
const WRIST := 8.0   ## cm from the wrist to the middle of a closed fist

var how: Dictionary
var metre := 100.0   ## how many of the skeleton's units make a metre in the game
var hang := Transform3D.IDENTITY   ## where the thing is in his right hand

func _init(skeleton: Skeleton3D, held: Dictionary, height: float) -> void:
	super(skeleton)
	how = held
	var top: float = rest.Head.origin.y
	metre = 100.0 / (height / ((top + 14.0) * .01))  # the same sum rig_actor.gd makes
	# In his hanging hand the fingers point down and the thumb forward. Round a grip: thumb along it, forearm coming in the way `elbow` says.
	var z := vec(how.thumb).normalized()
	var y := (vec(how.elbow) - z * vec(how.elbow).dot(z)).normalized()
	var grip := Basis(y.cross(z), y, z)  # the hand, turned from how it rests, as the thing sees it
	var wrist := vec(how.grips[0]) * metre + y * WRIST * tall
	hang = Transform3D(grip * rest.RightHand.basis, wrist).affine_inverse()

static func vec(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

## Where the thing is, in skeleton space.
func thing(p: Dictionary, chest: Transform3D) -> Transform3D:
	var tilt := _turn(p.pp, p.pw, p.pr) * _turn(how.base[0], how.base[1], how.base[2])
	var mid := Vector3.ZERO
	for g in how.grips:
		mid += vec(g) / how.grips.size()
	var turned := chest.basis * tilt
	return Transform3D(turned, chest * (Vector3(p.px, p.py, p.pz) * tall) - turned * mid * metre)

## Where it is while he stands there, in metres from between his feet.
func stands() -> Transform3D:
	var p := moment({"loop": 1.0, "pose": how.pose, "breath": 0.0}, 0.0)
	var at := thing(p, stand(super.pose(p)).Spine * (rest.Spine as Transform3D).affine_inverse())
	return Transform3D(at.basis, at.origin / metre)

## His left goes on the other side of it, forearm wherever it comes from.
func other(at: Transform3D, p: Dictionary, chest: Transform3D) -> Transform3D:
	var there := at * (vec(how.grips[1]) * metre)
	var from: Vector3 = chest * (Vector3(p.lex, p.ley, p.lez) * 30.0 * tall + Vector3(18, 125, 0) * tall)
	var z := at.basis * vec(how.thumb).normalized()
	var y := (from - there).normalized()
	y = (y - z * y.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z) * rest.LeftHand.basis, there + y * WRIST * tall)

func pose(p: Dictionary) -> Dictionary:
	p = p.duplicate()
	var chest: Transform3D = stand(super.pose(p)).Spine * (rest.Spine as Transform3D).affine_inverse()
	var at := thing(p, chest)
	var hands := {"RightHand": at * hang.affine_inverse()}
	if how.grips.size() > 1:
		hands["LeftHand"] = other(at, p, chest)
	for bone in hands:
		var to: Vector3 = chest.affine_inverse() * hands[bone].origin / tall
		var s: String = "r" if bone == "RightHand" else "l"
		p[s + "hx"] = to.x
		p[s + "hy"] = to.y
		p[s + "hz"] = to.z
	var out := super.pose(p)
	var world := stand(out)
	for bone in hands:
		out[bone] = ((world[bone.replace("Hand", "ForeArm")].basis as Basis).inverse() * hands[bone].basis).get_rotation_quaternion()
	return out

## A pose's rotations put on the bones: where each one ends up.
func stand(turns: Dictionary) -> Dictionary:
	var world := {}
	for b in sk.get_bone_count():
		var bone := sk.get_bone_name(b)
		var up := sk.get_bone_parent(b)
		var own := Transform3D(Basis(turns[bone]) if turns.has(bone) else sk.get_bone_rest(b).basis.orthonormalized(), turns.pos if bone == "Hips" else sk.get_bone_rest(b).origin)
		world[bone] = (world[sk.get_bone_name(up)] if up >= 0 else Transform3D.IDENTITY) * own
	return world

## The idle clips' clip(), at any rate: ten a second is plenty for standing about, not for a chair coming down.
func beat(spec: Dictionary, like: Animation, fps: float) -> Animation:
	var out := Animation.new()
	out.length = spec.loop
	out.loop_mode = Animation.LOOP_LINEAR
	var tracks := {}
	for t in like.get_track_count():
		var bone := str(like.track_get_path(t).get_concatenated_subnames())
		var type := like.track_get_type(t)
		if type == Animation.TYPE_ROTATION_3D and rest.has(bone) or type == Animation.TYPE_POSITION_3D and bone == "Hips":
			tracks["pos" if type == Animation.TYPE_POSITION_3D else bone] = out.add_track(type)
			out.track_set_path(out.get_track_count() - 1, like.track_get_path(t))
	var n := int(round(out.length * fps))
	for i in n + 1:
		var p := pose(moment(spec, out.length * (i % n) / n))
		for key in tracks:
			if key == "pos":
				out.position_track_insert_key(tracks[key], out.length * i / n, p.pos)
			elif p.has(key):
				out.rotation_track_insert_key(tracks[key], out.length * i / n, p[key])
	for t in range(out.get_track_count() - 1, -1, -1):
		if out.track_get_key_count(t) == 0:
			out.remove_track(t)
	return out

## A swing: from how he holds it, through its moments, and back.
func blow(name_: String, like: Animation) -> Animation:
	var spec := {"loop": 1.0, "pose": how.pose, "does": how[name_], "breath": 0.0}
	var out := beat(spec, like, 60.0)
	out.loop_mode = Animation.LOOP_NONE
	return out

## A clip's legs, with him from the waist up holding on.
func on_the_move(like: Animation) -> Animation:
	var out: Animation = like.duplicate(true)
	var still := pose(moment({"loop": 1.0, "pose": how.pose, "breath": 0.0}, 0.0))
	for t in range(out.get_track_count() - 1, -1, -1):
		var bone := str(out.track_get_path(t).get_concatenated_subnames())
		if out.track_get_type(t) != Animation.TYPE_ROTATION_3D or not still.has(bone) or bone == "Hips" or bone.contains("Leg") or bone.contains("Foot") or bone.contains("Toe"):
			continue
		for k in out.track_get_key_count(t):
			out.track_set_key_value(t, k, still[bone])
	return out

static func seal(what: Dictionary) -> String:
	return (JSON.stringify(what) + FileAccess.get_file_as_string("res://tools/held/holder.gd")).md5_text()
