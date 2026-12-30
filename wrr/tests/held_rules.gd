extends RefCounted
## What Duff's holding is in his hands and not in him (Vig, on #74: the chair hung edge-on through his body and his hands came off it).
const Holder = preload("res://tools/held/holder.gd")
const Idles = preload("res://tests/idle_rules.gd")
## Points on each thing, in metres, to see where it goes.
const POINTS := {
	"chair": [[-.185, 0, 0], [.185, 0, 0], [-.185, .4, 0], [.185, .4, 0], [0, .3, .02], [0, .5, .02], [0, .7, 0], [-.185, .8, 0], [.185, .8, 0]],
	"lid": [[.33, 0, 0], [-.33, 0, 0], [0, 0, .33], [0, 0, -.33], [.23, 0, .23], [-.23, 0, .23], [.23, 0, -.23], [-.23, 0, -.23], [0, .07, 0]],
	"pan": [[.22, 0, 0], [-.22, 0, 0], [0, 0, -.22], [0, 0, 0], [0, 0, .2], [0, .02, .5]],
	"monitor": [[.09, 0, 0], [-.09, 0, 0], [.09, .26, 0], [-.09, .26, 0], [.065, .47, 0]],
}

static func run(check: Callable) -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/held/held.json"))
	check.call(Tune.WEAPONS.keys().all(func(k): return all.has(k) and POINTS.has(k)), "he knows how to hold everything he can pick up")
	var body: Node = (load("res://models/duff.glb") as PackedScene).instantiate()
	var sk: Skeleton3D = body.find_child("Skeleton3D", true, false)
	var tall: float = sk.get_bone_global_rest(sk.find_bone("Hips")).origin.y / 93.0
	for kind in all:
		var lib: AnimationLibrary = load("res://models/held/%s.res" % kind)
		check.call(lib.get_meta("spec", "") == Holder.seal(all[kind]), "%s: baked from what's written (tools/bake_held.gd)" % kind)
		var hang: Transform3D = lib.get_meta("hang")
		var metre: float = lib.get_meta("metre")
		var loose := 0.0
		var slip := ""
		var close := INF
		var where := ""
		for clip in ["idle", "walking", "running", "swing", "smash"]:
			var a := lib.get_animation(clip)
			for i in 25:
				var t := a.length * i / 24.0
				Idles.rest(sk)
				for track in a.get_track_count():
					var bone := sk.find_bone(a.track_get_path(track).get_concatenated_subnames())
					if a.track_get_type(track) == Animation.TYPE_ROTATION_3D:
						sk.set_bone_pose_rotation(bone, a.rotation_track_interpolate(track, t))
					elif a.track_get_type(track) == Animation.TYPE_POSITION_3D:
						sk.set_bone_pose_position(bone, a.position_track_interpolate(track, t))
				var thing := at(sk, "RightHand") * hang
				var grips: Array = all[kind].grips
				if grips.size() > 1:
					var fist := at(sk, "LeftHand")
					var off := absf(fist.origin.distance_to(thing * (Holder.vec(grips[1]) * metre)) - Holder.WRIST * tall)
					if off > loose:
						loose = off
						slip = "%s at %.2f" % [clip, t]
				var low := at(sk, "Hips").origin
				var neck := at(sk, "neck").origin
				var head := at(sk, "Head").origin + Vector3(0, 8, 0)
				for p in POINTS[kind]:
					var spot: Vector3 = thing * (Holder.vec(p) * metre)
					var gap := minf(spot.distance_to(Geometry3D.get_closest_point_to_segment(spot, low, neck)) - 11.0, spot.distance_to(head) - 10.0)
					if gap < close:
						close = gap
						where = "%s at %.2f" % [clip, t]
		check.call(loose < 1.5, "%s: his other hand never leaves it (%.1f cm at worst, %s)" % [kind, loose, slip])
		check.call(close > 0.0, "%s: and it never goes through him (%.1f cm to spare, %s)" % [kind, close, where])
	body.free()

static func at(sk: Skeleton3D, bone: String) -> Transform3D:
	var b := sk.find_bone(bone)
	var out := Transform3D.IDENTITY
	while b >= 0:
		out = sk.get_bone_pose(b) * out
		b = sk.get_bone_parent(b)
	return out
