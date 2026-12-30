extends RefCounted
## Nobody stands with his hands over his crotch (Duff, Dec 30: "It looks like he's covering his crotch"), seen from where the game sees him.
const Idles = preload("res://tests/idle_rules.gd")
const Held = preload("res://tests/held_rules.gd")
## How far up each camera looks down from: scenes/street.gd, home.gd, kitchen.gd, training.gd, milestone.gd.
const STREET := 24.3
const HOME := 41.5
const KITCHEN := 47.0
const PHOTO := 5.8
const NEAR := 3.0  ## cm

## A hand can pass by. These two lean on something: a cane, her own knees.
const PASSING := .15
const LEANING := {"stage_grandpa": .25, "the_ref": .25}

static func run(check: Callable) -> void:
	var over := []
	var duff := INF
	for row in everybody():
		var seen := look(row.who, row.clip, row.pitch)
		if seen.share > LEANING.get(row.who, PASSING):
			over.append("%s %.0f%%" % [row.who, seen.share * 100])
		if row.who == "duff":
			duff = minf(duff, seen.gap)
	check.call(over.is_empty(), "nobody stands with a hand over his crotch, from where the game sees him %s" % [over])
	check.call(duff > 12.0, "and Duff's are nowhere near it: %.0f cm at the closest, at home, at work and in the street" % duff)

## Who stands where: {who, clip, where, pitch}.
static func everybody() -> Array:
	var out := []
	for who in JSON.parse_string(FileAccess.get_file_as_string("res://tools/idles/cast.json")):
		out.append({"who": who, "where": "their own", "pitch": STREET, "clip": (load("res://models/idles/%s.res" % who) as AnimationLibrary).get_animation("idle")})
	for spot in [["duff", KITCHEN], ["duff", HOME], ["duff", PHOTO], ["madison", HOME], ["madison", PHOTO], ["sonny", KITCHEN]]:
		out.append({"who": spot[0], "where": "at home/work", "pitch": spot[1], "clip": load("res://models/ordinary/%s.tres" % spot[0])})
	return out

## Put him in a clip at `t`.
static func strike(sk: Skeleton3D, clip: Animation, t: float) -> void:
	Idles.rest(sk)
	for track in clip.get_track_count():
		var bone := sk.find_bone(clip.track_get_path(track).get_concatenated_subnames())
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			sk.set_bone_pose_rotation(bone, clip.rotation_track_interpolate(track, t))
		elif clip.track_get_type(track) == Animation.TYPE_POSITION_3D:
			sk.set_bone_pose_position(bone, clip.position_track_interpolate(track, t))

## A hand as it's drawn, thinned out: points on it, from its own bone.
static func skin(body: Node, bone: String) -> Array:
	var out := []
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if m.skin == null:
			continue
		var sk: Skeleton3D = body.find_child("Skeleton3D", true, false)
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / points.size()
			for v in points.size():
				for j in per:
					var bind := bones[v * per + j]
					if weights[v * per + j] > .6:
						var name_ := str(m.skin.get_bind_name(bind))
						if name_ == "":
							name_ = sk.get_bone_name(m.skin.get_bind_bone(bind))
						if name_ == bone:
							out.append(m.skin.get_bind_pose(bind) * points[v])
	var few := []
	for i in 60:
		few.append(out[i * out.size() / 60])
	return few

## The nearest a hand comes to it on the screen, in cm on a man of ordinary height, whichever way he's turned that shows his front;
## and how much of the time it's all but touching.
static func look(who: String, clip: Animation, pitch: float) -> Dictionary:
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art.json")).characters[who]
	var body: Node = (load("res://models/%s.glb" % c.get("model", who)) as PackedScene).instantiate()
	var sk: Skeleton3D = body.find_child("Skeleton3D", true, false)
	var tall: float = sk.get_bone_global_rest(sk.find_bone("Hips")).origin.y / 93.0
	var out := {"gap": INF, "share": 0.0, "yaw": 0, "at": 0.0, "side": ""}
	var n := 0
	var hands := {"Left": skin(body, "LeftHand"), "Right": skin(body, "RightHand")}
	for i in 48:
		var t := clip.length * i / 48.0
		strike(sk, clip, t)
		var hips := Held.at(sk, "Hips").basis.orthonormalized() * sk.get_bone_global_rest(sk.find_bone("Hips")).basis.orthonormalized().inverse()
		var legs := (Held.at(sk, "LeftUpLeg").origin + Held.at(sk, "RightUpLeg").origin) / 2.0
		var fly := legs + hips * Vector3(0, -2, 11) * tall
		var under := legs + hips * Vector3(0, -24, 13) * tall  # from above, a hand out in front of him covers lower down
		for yaw in range(-60, 61, 20):
			var see := Basis(Vector3.RIGHT, deg_to_rad(pitch)) * Basis(Vector3.UP, deg_to_rad(yaw))  # skeleton to camera: he faces it at 0
			var top := see * fly
			var low := see * under
			var near := INF
			for side in ["Left", "Right"]:
				var hand := Held.at(sk, side + "Hand")
				if (see * hand.origin).z < (see * legs).z:  # behind him: his own body hides it
					continue
				var gap := INF
				for p in hands[side]:
					var at := see * (hand * (p as Vector3))
					var flat := Vector2(at.x, at.y)
					gap = minf(gap, flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, Vector2(low.x, low.y), Vector2(top.x, top.y))) / tall)
				near = minf(near, gap)
				if gap < out.gap:
					out.merge({"gap": gap, "yaw": yaw, "at": t, "side": side.to_lower()}, true)
			n += 1
			if near < NEAR:
				out.share += 1.0
	out.share /= n
	body.free()
	return out
