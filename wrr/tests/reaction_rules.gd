extends RefCounted
## What a hit does to a body (Duff, Dec 30: "Wrr needs combat reactions too"): scripts/reaction.gd, get_up.gd, fight_reactions.gd.
## That none of it touches the fight is checked on the real street: SEGMENTS=reactions tools/autoplay.sh.

static func run(check: Callable, tree: SceneTree) -> void:
	springs(check)
	getting_up(check, tree)
	sides(check)

static func lean(way: Vector2, power: float, spin := 0.0, low := false) -> PackedFloat32Array:
	var r := Reaction.new()
	r.x.resize(Reaction.N)
	r.v.resize(Reaction.N)
	r.jolt(way, power, spin, low)
	var most := PackedFloat32Array()
	most.resize(Reaction.N)
	for k in 40:
		r.step(1 / 60.0)
		for i in Reaction.N:
			if absf(r.x[i]) > absf(most[i]):
				most[i] = r.x[i]
	for k in 80:
		r.step(1 / 60.0)
	most.append(1.0 if r.still() else 0.0)
	r.free()
	return most

static func springs(check: Callable) -> void:
	var jab := lean(Vector2(0, -1), .5, .35)
	var hay := lean(Vector2(0, -1), 1.3, 1.0)
	var kick := lean(Vector2(0, -1), 1.0, 0.0, true)
	var behind := lean(Vector2(0, 1), 1.0)
	check.call(absf(hay[Reaction.NOD]) > absf(jab[Reaction.NOD]) * 1.5, "a haymaker snaps a head back further than a jab (%.2f, %.2f)" % [hay[Reaction.NOD], jab[Reaction.NOD]])
	check.call(jab[Reaction.NOD] < 0 and jab[Reaction.FOLD] < 0, "one in the face throws him back")
	check.call(kick[Reaction.FOLD] > .4, "a kick to the body folds him over it")
	check.call(behind[Reaction.FOLD] > 0, "one from behind throws him forward")
	check.call(lean(Vector2(0, -1), 1, .8)[Reaction.TURN] > .3 and lean(Vector2(0, -1), 1, -.8)[Reaction.TURN] < -.3, "a left and a right turn his head different ways")
	check.call(lean(Vector2(1, 0), 1)[Reaction.SIDE] > .1 and lean(Vector2(-1, 0), 1)[Reaction.SIDE] < -.1, "and so does the side it came from")
	check.call([jab, hay, kick, behind].all(func(l): return l[Reaction.N] == 1.0), "two seconds on, everybody's standing still again")
	for fps in [10.0, 60.0]:
		var r := Reaction.new()
		r.x.resize(Reaction.N)
		r.v.resize(Reaction.N)
		for k in 12:
			r.jolt(Vector2(1, -1), 2.0, 1.0)
			r.step(1 / fps)
		check.call(range(Reaction.N).all(func(i): return absf(r.x[i]) <= Reaction.LIMIT[i] + .001), "%d fps: a dozen at once still doesn't bend him past what a body does" % fps)
		r.free()

## Bodies are built in code, so this works with no pictures.
static func getting_up(check: Callable, tree: SceneTree) -> void:
	for who in ["mr_silk", "large_cat", "ms_prim", "the_sandman"]:
		var a: Node3D = load("res://rig_actor.gd").make(stage(tree), "cast/" + who, 1.8, "cast")
		var sk: Skeleton3D = a.skeleton
		var low := INF
		var which := ""
		var heads := []
		for k in 13:
			pose(sk, a.player.get_animation("rig/getup"), GetUp.LENGTH * k / 12.0)
			for b in ["LeftFoot", "RightFoot", "LeftHand", "RightHand", "Hips", "Head"]:
				var y := at(sk, sk.find_bone(b)).origin.y
				if y < low and k > 1:  # flat is where the fall leaves him, a hand in the road and all
					low = y
					which = "%s at %.2f s" % [b, GetUp.LENGTH * k / 12.0]
			heads.append(at(sk, sk.find_bone("Head")).origin.y)
		check.call(low > 1.0, "%s gets up off the floor, not through it (%.0f cm, %s)" % [who, low, which])
		check.call(heads[0] < 40 and heads[-1] > 120 and range(1, 13).all(func(k): return heads[k] > heads[k - 1] - 3.0), "%s: flat, then up, and never back down on the way %s" % [who, heads.map(func(h): return int(h))])
		pose(sk, a.player.get_animation("rig/idle"), 0.0)
		var stand: Vector3 = at(sk, sk.find_bone("Head")).origin
		check.call(absf(stand.y - heads[-1]) < 1.0, "%s: and it ends where standing starts" % who)
		a.get_parent().free()

## No frames go by in here, so the clip is read straight onto the bones.
static func pose(sk: Skeleton3D, clip: Animation, when: float) -> void:
	for t in clip.get_track_count():
		var bone := sk.find_bone(clip.track_get_path(t).get_concatenated_subnames())
		if clip.track_get_type(t) == Animation.TYPE_POSITION_3D:
			sk.set_bone_pose_position(bone, clip.position_track_interpolate(t, when))
		else:
			sk.set_bone_pose_rotation(bone, clip.rotation_track_interpolate(t, when))

static func at(sk: Skeleton3D, bone: int) -> Transform3D:
	var up := sk.get_bone_parent(bone)
	return (at(sk, up) if up >= 0 else Transform3D.IDENTITY) * sk.get_bone_pose(bone)

static func stage(tree: SceneTree) -> Node3D:
	var n := Node3D.new()
	tree.root.add_child(n)
	return n

static func sides(check: Callable) -> void:
	var facing := Vector2(1, 0)  # up the street, so his left is away from the camera
	check.call(FightReactions.local(Vector2(1, 0), facing).is_equal_approx(Vector2(0, 1)), "a blow going the way he faces came from behind")
	check.call(FightReactions.local(Vector2(0, -1), facing).is_equal_approx(Vector2(1, 0)), "one going up the screen pushes him to his left")
	var fo := {"state": "circle", "hp": 10.0, "max": 100.0}
	check.call(FightReactions.foe_stance(fo, false, false) == "winded" and FightReactions.foe_stance(fo.merged({"hp": 60.0}, true), false, false) == "", "nearly done shows, and only then")
	check.call(FightReactions.foe_stance(fo, true, false) == "stumble" and FightReactions.foe_stance(fo.merged({"state": "guard"}, true), false, false) == "", "a man who missed stumbles, a man with his hands up doesn't slump")
