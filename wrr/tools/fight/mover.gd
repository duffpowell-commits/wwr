extends "res://tools/idles/poser.gd"
## Fight clips the cast's own library hasn't got (moves.json), and ones made out of those it has: the other hand's punch, somebody else's
## kick, a guard that walks. Everything's worked out on the body it's for.
const Hands = preload("res://tests/hands_rules.gd")
const Held = preload("res://tests/held_rules.gd")
const RATE := 30.0

## How far every bone has turned from the way it rests, and how far the hips have gone, at one moment of a clip.
static func turned(sk: Skeleton3D, clip_: Animation, t: float) -> Dictionary:
	Hands.strike(sk, clip_, t)
	var out := {}
	for b in sk.get_bone_count():
		out[sk.get_bone_name(b)] = Held.at(sk, sk.get_bone_name(b)).basis.orthonormalized() * sk.get_bone_global_rest(b).basis.orthonormalized().inverse()
	var hips := sk.find_bone("Hips")
	out["pos"] = (sk.get_bone_pose_position(hips) - sk.get_bone_rest(hips).origin) / sk.get_bone_global_rest(hips).origin.y
	return out

## In a mirror: what the left did, the right does.
static func mirror(p: Dictionary) -> Dictionary:
	var out := {}
	for bone in p:
		if bone == "pos":
			out.pos = p.pos * Vector3(-1, 1, 1)
			continue
		var q := (p[bone] as Basis).get_rotation_quaternion()
		var other: String = bone.replace("Left", "@").replace("Right", "Left").replace("@", "Right")
		out[other] = Basis(Quaternion(q.x, -q.y, -q.z, q.w))
	return out

## The same punch with his other hand, his feet where they were.
static func other_hand(p: Dictionary) -> Dictionary:
	return half(mirror(p), p)

## On this body: each bone's own rotation.
func wear(p: Dictionary) -> Dictionary:
	var out := {"pos": sk.get_bone_rest(sk.find_bone("Hips")).origin + p.pos * rest.Hips.origin.y}
	for b in sk.get_bone_count():
		var bone := sk.get_bone_name(b)
		var up := sk.get_bone_parent(b)
		var over: Basis = p[sk.get_bone_name(up)] * sk.get_bone_global_rest(up).basis.orthonormalized() if up >= 0 else Basis.IDENTITY
		out[bone] = (over.inverse() * (p[bone] as Basis) * sk.get_bone_global_rest(b).basis.orthonormalized()).get_rotation_quaternion()
	return out

## A clip out of what `at` says he looks like at each moment.
func film(like: Animation, length: float, at: Callable, loop := false, rate := RATE) -> Animation:
	var out := Animation.new()
	out.length = length
	out.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tracks := {}
	for t in like.get_track_count():
		var bone := str(like.track_get_path(t).get_concatenated_subnames())
		var type := like.track_get_type(t)
		if type == Animation.TYPE_ROTATION_3D and rest.has(bone) or type == Animation.TYPE_POSITION_3D and bone == "Hips":
			var n := out.add_track(type)
			out.track_set_path(n, like.track_get_path(t))
			tracks["pos" if type == Animation.TYPE_POSITION_3D else bone] = n
	var n := int(round(length * rate))
	for i in n + 1:
		var p: Dictionary = at.call(length * (i % n if loop else i) / n)
		for key in tracks:
			if p.has(key):
				if key == "pos": out.position_track_insert_key(tracks[key], length * i / n, p.pos)
				else: out.rotation_track_insert_key(tracks[key], length * i / n, p[key])
	for t in range(out.get_track_count() - 1, -1, -1):
		if out.track_get_key_count(t) == 0:
			out.remove_track(t)
	return out

static func leg(bone: String) -> bool:
	return bone in ["Hips", "pos"] or bone.contains("Leg") or bone.contains("Foot") or bone.contains("Toe")

## From the waist up one thing, from the waist down another.
static func half(top: Dictionary, legs: Dictionary) -> Dictionary:
	var out := {}
	for bone in legs:
		out[bone] = legs[bone] if leg(bone) else top.get(bone, legs[bone])
	return out

## Sideways to his left at `speed` cm a second: one foot down going back under him as fast as he goes, the other coming across to be next.
func aside(how: Dictionary, t: float) -> Dictionary:
	var p := BASE.duplicate()
	var stride: float = how.speed * how.loop * .55
	for s in ["l", "r"]:
		var at := fposmod(t / how.loop + (0.0 if s == "l" else .5), 1.0)
		var base: float = how.wide * (1.0 if s == "l" else -1.0)
		if at < .55:  # planted
			p[s + "fx"] = base + stride * (.5 - at / .55)
		else:
			var k := (at - .55) / .45
			p[s + "fx"] = base + stride * (smoothstep(0, 1, k) - .5)
			p[s + "fy"] = sin(PI * k) * 7.0
	p.hy = -6.0 + 1.5 * sin(TAU * t / how.loop * 2.0)
	p.hroll = -3.0
	p.merge(spell({"l": "guard_low", "r": "guard_low"}), true)
	return pose(p)

static func seal() -> String:
	var all := ""
	for f in ["res://tools/fight/moves.json", "res://tools/fight/mover.gd", "res://tools/bake_fight.gd", "res://tools/idles/poser.gd"]:
		all += FileAccess.get_file_as_string(f)
	return all.md5_text()
