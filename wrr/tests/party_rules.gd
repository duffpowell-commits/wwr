extends RefCounted
## How a milestone's celebrated (Duff, Dec 31: "Need more celebration animations for these milestones"): each amount its own way, the three of
## them all in it at whatever age she is, and nobody standing about. Played in the real scene (scenes/milestone.gd), a tick at a time.
const Party = preload("res://scripts/party.gd")
const Bake = preload("res://tools/bake_party.gd")
const Hands = preload("res://tests/hands_rules.gd")
const TICK := 1 / 30.0
const DAYS := {"baby": 2, "toddler": 12, "kid": 40, "big_kid": 80, "teen": 160}
const STILL := .9     ## seconds anybody may go without a hand, a foot or their face moving...
const MOVE := .05     ## ...this far (metres; half that for a baby or a toddler)

static func run(check: Callable, tree: SceneTree) -> void:
	var game: Node = tree.root.get_node("Game")
	var kept := {}
	for path in ["save_path", "real_save", "try_path", "meta_path", "photo_path"]:
		kept[path] = game.get(path)
		game.set(path, "user://test_party_%s" % path)
	written(check)
	picked(check)
	var seen := played(check, tree, game)
	apart(check, seen)
	for path in kept: game.set(path, kept[path])
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("test_party_"): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))

static func written(check: Callable) -> void:
	for who in ["duff", "madison", "baby", "toddler", "adolescent", "teen"]:
		var lib: AnimationLibrary = load("res://models/party/%s.res" % who)
		check.call(lib.get_meta("spec") == Bake.seal(), "%s: celebrations baked from what's written (tools/bake_party.gd)" % who)

static func picked(check: Callable) -> void:
	var used := {}
	for m in Tune.MILESTONES: used[Party.pick(m, "", "toddler")] = m
	check.call(used.size() == Tune.MILESTONES.size(), "all %d milestones are celebrated their own way %s" % [Tune.MILESTONES.size(), used])
	var shows: Dictionary = (load("res://models/party/duff.res") as AnimationLibrary).get_meta("shows")
	var lost := Family.events().filter(func(e): return e.get("photo", "") != "" and not Party.MOMENTS.has(e.id)).map(func(e): return e.id)
	for stage in DAYS:
		for m in Tune.MILESTONES:
			if not shows.has(Party.pick(m, "", stage)): lost.append([m, stage])
	var said := {}
	for m in Tune.MILESTONES:
		var line: String = (Engine.get_main_loop() as SceneTree).root.get_node("Game").line("milestone_opens/%d" % m)
		if line.begins_with(Economy.money(m) + " in the jar.") and line.contains("Madison"): said[line] = m
	check.call(said.size() == Tune.MILESTONES.size(), "and Madison has something of her own to say at each (%d of %d)" % [said.size(), Tune.MILESTONES.size()])
	check.call(lost.is_empty(), "so are the family's own photo days, and every age has a part in all of it %s" % [lost])

static func at(who: Node3D, bone: String) -> Vector3:
	var sk: Skeleton3D = who.find_child("Skeleton3D", true, false)
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin

static func face(who: Node3D) -> Vector3:
	var sk: Skeleton3D = who.find_child("Skeleton3D", true, false)
	var b := sk.find_bone("Head")
	return sk.global_transform.basis.orthonormalized() * (sk.get_bone_global_pose(b).basis.orthonormalized() * sk.get_bone_global_rest(b).basis.orthonormalized().inverse() * Vector3(0, 0, 1))

## Which way a face points on the floor, 0 = straight at the camera, in degrees.
static func facing(who: Node3D) -> float:
	var f := face(who)
	return rad_to_deg(absf(atan2(f.x, f.z)))

## What you'd see move: hands, feet, and the tip of the nose, which goes with a turn of the head.
static func seen_parts(who: Node3D) -> Array:
	return [at(who, "LeftHand"), at(who, "RightHand"), at(who, "LeftFoot"), at(who, "RightFoot"), at(who, "Head") + face(who) * .15]

## What could get in front of a face: fingers, forearms, elbows, feet and shins.
static func limbs(who: Node3D) -> Array:
	var out := []
	for side in ["Left", "Right"]:
		var elbow := at(who, side + "ForeArm")
		var hand := at(who, side + "Hand")
		var knee := at(who, side + "Leg")
		var foot := at(who, side + "Foot")
		out.append_array([[side + "Hand", hand + (hand - elbow).normalized() * .09], [side + " forearm", (hand + elbow) / 2], [side + " elbow", elbow], [side + "Foot", foot], [side + " shin", (foot + knee) / 2]])
	return out

static func played(check: Callable, tree: SceneTree, game: Node) -> Dictionary:
	var out := {}
	var stood := []; var away := []; var sunk := []; var shy := []; var off := []; var pinched := []; var hidden := []; var glum := []
	for stage in DAYS:
		for m in Tune.MILESTONES:
			game.new_game()
			game.debug_jump(DAYS[stage])
			var ms: Node = load("res://scenes/milestone.gd").new()
			ms.data = {"m": m}
			tree.root.add_child(ms)
			var party: Node3D = ms.party
			var tag := "%s %s" % [party.doing, stage]
			var bodies := {"duff": party.duff, "madison": party.madison, "octavia": party.kid}
			var was := {}; var last := {}; var trail := []; var hid := 0; var hid_at := 0.0
			var n := int(party.what.length / TICK)
			for i in n:
				var t := i * TICK
				for who in bodies:
					var ap: AnimationPlayer = bodies[who].find_child("AnimationPlayer", true, false)
					ap.seek(t, true)
				party._process(0.0 if i == 0 else TICK)
				for sk in ms.find_children("*", "Skeleton3D", true, false): sk.force_update_all_bone_transforms()
				for who in bodies:
					var parts := seen_parts(bodies[who])
					if not was.has(who) or range(parts.size()).any(func(k): return parts[k].distance_to(was[who][k]) > MOVE * (.5 if stage in ["baby", "toddler"] and who == "octavia" else 1.0)):
						was[who] = parts
						last[who] = t
					elif t - last[who] > STILL:
						stood.append("%s %s at %.1f" % [tag, who, t])
						last[who] = t
					var low := minf(at(bodies[who], "LeftFoot").y, at(bodies[who], "RightFoot").y)
					if low < -.015: sunk.append("%s %s %.2f at %.1f" % [tag, who, low, t])
				var hips := at(party.duff, "Hips")
				for h in ["LeftHand", "RightHand"]:  # (with his arm round her, it's her it's in front of)
					var g := at(party.duff, h) - hips
					if absf(g.x) < .12 and g.y < .02 and g.y > -.22 and g.z > 0 and not (((at(party.kid, "Hips") + at(party.kid, "Head")) / 2).distance_to(at(party.duff, h)) < .45 and at(party.kid, "Hips").z > hips.z) and party.doing not in ["lift", "aloft"]:
						hid += 1
						hid_at = t
				if i % 6 == 0: trail.append_array([hips - party.duff.position, at(party.duff, "LeftHand") - party.duff.position, at(party.duff, "RightHand") - party.duff.position])
				if absf(t - party.what.peak) < .2:  # a slow phone takes it a frame or three late
					for who in bodies:
						var face_: Vector3 = at(bodies[who], "Head") + Vector3(0, .09, 0)
						var wide: float = ms.cam.unproject_position(face_).distance_to(ms.cam.unproject_position(face_ + Vector3(.13 if who != "octavia" else .07, 0, 0)))
						for other in bodies:
							for part: Array in limbs(bodies[other]):
								if part[1].z > face_.z and ms.cam.unproject_position(part[1]).distance_to(ms.cam.unproject_position(face_)) < wide:
									var it := "%s: %s's %s over %s's face" % [tag, other, part[0], who]
									if it not in hidden: hidden.append(it)
				if absf(t - party.what.peak) < TICK * .5:
					if party.smiling() < 1 or party._face.is_empty() or party._face[0].get_shader_parameter("over_in") < 1: glum.append(tag)
					for who in bodies:
						if facing(bodies[who]) > 40: away.append("%s %s %.0f" % [tag, who, facing(bodies[who])])
						var p: Vector2 = ms.cam.unproject_position(at(bodies[who], "Head"))
						var view: Vector2 = ms.get_viewport().get_visible_rect().size
						if absf(p.x - view.x / 2) > view.y * .675 * .9 or p.y < 0 or p.y > view.y: off.append("%s %s %s" % [tag, who, p])
					if party.what.has("ride"):
						var gap := at(party.kid, "Head").y - at(party.duff, "Head").y
						if gap < .28: pinched.append("%s: her face %.2f over his" % [tag, gap])
			if hid * TICK > .4: shy.append("%s %.1f s, last at %.1f" % [tag, hid * TICK, hid_at])
			out[party.doing] = trail
			ms.free()
	check.call(stood.is_empty(), "nobody goes %.1f s without moving in any of them, at any age %s" % [STILL, stood])
	check.call(away.is_empty(), "when the picture's taken all three look our way %s" % [away])
	check.call(hidden.is_empty(), "nobody's hand, arm or foot is over anybody's face in it %s" % [hidden])
	check.call(glum.is_empty(), "and Duff's smiling in it %s" % [glum])
	check.call(off.is_empty(), "and all three heads are in it %s" % [off])
	check.call(sunk.is_empty(), "nobody's feet go through the floor %s" % [sunk.slice(0, 6)])
	check.call(shy.is_empty(), "Duff's hands stay away from his crotch %s" % [shy])
	check.call(pinched.is_empty(), "up on his shoulders she can see over his hair %s" % [pinched])
	return out

## No two of them are the same dance.
static func apart(check: Callable, seen: Dictionary) -> void:
	var least := INF; var pair := ""
	var names := seen.keys()
	for i in names.size():
		for j in range(i + 1, names.size()):
			if names[i] in ["fives", "lift", "aloft", "tears"] and names[j] in ["fives_big", "champ", "lift", "tears_big"]: continue  # the same thing for a bigger girl
			var n := mini(seen[names[i]].size(), seen[names[j]].size())
			var sum := 0.0
			for k in n: sum += (seen[names[i]][k] as Vector3).distance_to(seen[names[j]][k])
			if sum / n < least:
				least = sum / n
				pair = "%s and %s" % [names[i], names[j]]
	check.call(least > .12, "no two celebrations are alike: the nearest pair are %s, %.0f cm apart all the way through" % [pair, least * 100])
