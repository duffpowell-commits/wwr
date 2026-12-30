extends RefCounted
## Everybody in the game stands their own way (Duff, Dec 30: "individualized idles for each character").
const Poser = preload("res://tools/idles/poser.gd")
const SHARED := ["octavia"]  # she has a model per age and scenes of her own

static func run(check: Callable) -> void:
	var cast: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/idles/cast.json"))
	var all: Array = Art.data().characters.keys().filter(func(k): return k not in SHARED)
	check.call(all.size() >= 80 and all.all(func(k): return cast.has(k)), "all %d characters have an idle of their own written down %s" % [all.size(), all.filter(func(k): return not cast.has(k))])
	check.call(all.all(func(k): return str(cast.get(k, {}).get("why", "")) != ""), "each with the reason they stand like that")
	walks(check, all)
	var stale := []; var open := []; var sunk := []; var still := []; var held := []
	var bones := ["Spine", "Head", "LeftArm", "LeftForeArm", "RightArm", "RightForeArm", "LeftUpLeg", "RightUpLeg", "Hips"]
	var poses := {}
	for who in all:
		var path := "res://models/idles/%s.res" % who
		if not ResourceLoader.exists(path) or not cast.has(who):
			stale.append(who)
			continue
		var lib: AnimationLibrary = load(path)
		if lib.get_meta("spec", "") != Poser.stamp(cast[who]):
			stale.append(who)
		var clip := lib.get_animation("idle")
		var c: Dictionary = Art.character(who)
		var body: Node = (load("res://models/%s.glb" % c.get("model", who)) as PackedScene).instantiate()
		var sk: Skeleton3D = body.find_child("Skeleton3D", true, false)
		var tall: float = sk.get_bone_global_rest(sk.find_bone("Hips")).origin.y / 93.0
		var ankle: float = sk.get_bone_global_rest(sk.find_bone("LeftFoot")).origin.y
		var seen := []
		var moved := 0.0
		for i in 13:
			var at := clip.length * i / 12.0
			var now := {}
			for t in clip.get_track_count():
				var bone := str(clip.track_get_path(t).get_concatenated_subnames())
				var b := sk.find_bone(bone)
				if clip.track_get_type(t) == Animation.TYPE_ROTATION_3D:
					now[bone] = clip.rotation_track_interpolate(t, at)
					sk.set_bone_pose_rotation(b, now[bone])
				elif clip.track_get_type(t) == Animation.TYPE_POSITION_3D:
					sk.set_bone_pose_position(b, clip.position_track_interpolate(t, at))
			var feet := []
			for f in ["LeftFoot", "RightFoot"]:
				feet.append((place(sk, f).y - ankle) / tall)
			if minf(feet[0], feet[1]) < -1.5 or (minf(feet[0], feet[1]) > 7.0 and who != "mobile_sheep"):  # tiptoe is as high as both ever get, but the sheep hangs from a string
				sunk.append([who, at, feet])
			seen.append(now)
			if i > 0:
				moved = maxf(moved, apart(seen[0], now, bones))
		if apart(seen[0], seen[12], bones) > .02:
			open.append(who)
		if moved < .03:
			still.append(who)
		if moved > 3.0:
			held.append(who)
		poses[who] = seen[0]
		body.free()
	check.call(stale.is_empty(), "and every one is baked from what's written (tools/bake_idles.gd) %s" % [stale])
	check.call(open.is_empty(), "they loop without a jump %s" % [open])
	check.call(sunk.is_empty(), "nobody floats or sinks through the floor %s" % [sunk.slice(0, 4)])
	check.call(still.is_empty(), "nobody's a statue %s" % [still])
	var twins := []
	var keys := poses.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			if apart(poses[keys[i]], poses[keys[j]], bones) < .25:
				twins.append([keys[i], keys[j], snappedf(apart(poses[keys[i]], poses[keys[j]], bones), .01)])
	check.call(twins.is_empty(), "no two of them stand alike %s" % [twins])

## Their own walk is the shared one from the waist down, fitted to their own hips and legs just like it. Every key of both, side by side.
static func walks(check: Callable, all: Array) -> void:
	var rig: GDScript = load("res://rig_actor.gd")
	var off := []; var skate := []; var plain := []
	var n := 0
	for who in all:
		var c: Dictionary = Art.character(who)
		var lib: AnimationLibrary = load("res://models/idles/%s.res" % who)
		if not c.has("clips"):
			if lib.has_animation("walking"):
				off.append([who, "has a walk already"])
			continue
		n += 1
		var body: Node = (load("res://models/%s.glb" % c.get("model", who)) as PackedScene).instantiate()
		var sk: Skeleton3D = body.find_child("Skeleton3D", true, false)
		var shared: Animation = rig._fitted(load("res://models/%s_clips.res" % c.clips), c.clips, sk).get_animation("walking")
		var own := lib.get_animation("walking")
		var moved := range(own.get_track_count()).filter(func(t): return own.track_get_type(t) == Animation.TYPE_POSITION_3D).map(func(t): return str(own.track_get_path(t).get_concatenated_subnames()))
		if moved != ["Hips"] or not is_equal_approx(own.length, shared.length):
			off.append([who, moved])
		var feet := 0.0
		var arms := 0.0
		for i in 25:
			var seen := []
			for clip in [shared, own]:
				rest(sk)
				var turned := {}
				for t in clip.get_track_count():
					var bone := str(clip.track_get_path(t).get_concatenated_subnames())
					if clip.track_get_type(t) == Animation.TYPE_ROTATION_3D:
						turned[bone] = clip.rotation_track_interpolate(t, clip.length * i / 24.0)
						sk.set_bone_pose_rotation(sk.find_bone(bone), turned[bone])
					elif clip.track_get_type(t) == Animation.TYPE_POSITION_3D:
						sk.set_bone_pose_position(sk.find_bone(bone), clip.position_track_interpolate(t, clip.length * i / 24.0))
				seen.append([place(sk, "LeftFoot"), place(sk, "RightFoot"), place(sk, "Hips"), turned])
			for k in 3:
				feet = maxf(feet, (seen[0][k] as Vector3).distance_to(seen[1][k]))
			arms = maxf(arms, apart(seen[0][3], seen[1][3], ["LeftArm", "RightArm", "Spine", "Head"]))
		if feet > .1:
			skate.append([who, snappedf(feet, .1)])
		if arms < .2:
			plain.append(who)
		body.free()
	check.call(n >= 70 and off.is_empty(), "%d of them have a walk of their own, and only the hips are moved in it, never the leg sockets %s" % [n, off.slice(0, 4)])
	check.call(skate.is_empty(), "feet and hips go exactly where the shared walk puts them on that body, so nobody skates (cm off: %s)" % [skate.slice(0, 5)])
	check.call(plain.is_empty(), "and the rest of them is their own %s" % [plain])

static func rest(sk: Skeleton3D) -> void:
	for b in sk.get_bone_count():
		sk.set_bone_pose(b, sk.get_bone_rest(b))

## How different two poses are: the angle between the bones that make up a silhouette, the biggest one, in radians.
static func apart(a: Dictionary, b: Dictionary, bones: Array) -> float:
	var far := 0.0
	for bone in bones:
		far = maxf(far, (a[bone] as Quaternion).angle_to(b[bone]))
	return far

static func place(sk: Skeleton3D, bone: String) -> Vector3:
	var b := sk.find_bone(bone)
	var at := Transform3D.IDENTITY
	while b >= 0:
		at = sk.get_bone_pose(b) * at
		b = sk.get_bone_parent(b)
	return at.origin

## And they're what plays, in a fight and out of one.
static func used(check: Callable, root: Node) -> void:
	for who in ["mr_silk", "madison"]:
		var a: Node3D = Art.actor(root, who)
		check.call(a.player.current_animation == "own/idle", "%s stands their own way" % who)
		a.ground = {"walking": 1.3, "running": 3.0}  # no feet to measure without a screen
		a.move_at(.6)
		check.call(a.player.current_animation == ("own/walking" if who == "mr_silk" else "rig/walking"), "and walks it")
		a.move_at(0.0)
		check.call(a.player.current_animation == "own/idle", "and goes back to it")
		a.free()
