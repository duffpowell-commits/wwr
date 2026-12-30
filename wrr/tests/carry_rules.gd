extends RefCounted
## Whatever Duff carries in the kitchen is in both his hands, out in front of him (Duff, Dec 30: "Duff needs to hold the ingredients in front of him").
const Carrier = preload("res://tools/held/carrier.gd")
const Hands = preload("res://tests/hands_rules.gd")
const Held = preload("res://tests/held_rules.gd")
const Bots = preload("res://tools/bots.gd")
const FoodLook = preload("res://scripts/food_look.gd")
const TICK := 1 / 60.0

static func run(check: Callable, tree: SceneTree) -> void:
	poses(check)
	var game: Node = tree.root.get_node("Game")  # the real one, so it writes beside the player's files, never on them
	for path in ["save_path", "real_save", "try_path", "meta_path"]:
		game.set(path, "user://test_carry_%s.json" % path)
	shift(check, tree)
	clear(check, tree)
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("test_carry_"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))

## The clips by themselves: both hands on its sides, standing and walking, in front of his chest and never in it.
static func poses(check: Callable) -> void:
	var food: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/held/carry.json"))
	check.call(KitchenRules.ITEM_NAMES.keys().all(func(k): return food.has(FoodLook.carried(k))), "he knows how to carry everything there is to pick up in the kitchen")
	var body: Node = (load("res://models/duff.glb") as PackedScene).instantiate()
	var sk: Skeleton3D = body.find_child("Skeleton3D", true, false)
	var tall: float = sk.get_bone_global_rest(sk.find_bone("Hips")).origin.y / 93.0
	for kind in food:
		var lib: AnimationLibrary = load("res://models/held/carry_%s.res" % kind)
		check.call(lib.get_meta("spec", "") == Carrier.seal(food[kind]), "%s: baked from what's written (tools/bake_held.gd)" % kind)
		var metre: float = lib.get_meta("metre")
		var loose := 0.0; var low := INF; var gap := INF; var tip := 1.0
		for clip in ["idle", "walking", "running"]:
			for i in 25:
				Hands.strike(sk, lib.get_animation(clip), lib.get_animation(clip).length * i / 24.0)
				var thing := Held.at(sk, "RightHand") * (lib.get_meta("hang") as Transform3D)
				for side in [["LeftHand", 1], ["RightHand", 0]]:
					var on: Vector3 = thing * (Carrier.vec(food[kind].grips[side[1]]) * metre)
					loose = maxf(loose, absf(Held.at(sk, side[0]).origin.distance_to(on) - Carrier.WRIST * tall))
				var chest := Held.at(sk, "Spine01")
				var wide: float = {"plate": .3, "fries": .13}.get(kind, .2) * metre
				var to := thing.origin - chest.origin
				gap = minf(gap, Vector2(to.x, to.z).length() - wide - 11.0 * tall)
				low = minf(low, ((thing * (Carrier.vec(food[kind].grips[0]) * metre)).y - Held.at(sk, "Hips").origin.y) / tall)
				tip = minf(tip, thing.basis.orthonormalized().y.y)
				if clip != "running":
					gap = minf(gap, to.z - 20.0 * tall)
		check.call(loose < 2.0, "%s: both hands stay on it (%.1f cm off at worst)" % [kind, loose])
		check.call(gap > 0.0 and low > 10.0, "%s: out in front of him, up at his chest (%.1f cm clear, his hands %.0f cm over his hips)" % [kind, gap, low])
		check.call(tip > .9, "%s: and level enough to eat off (%.2f)" % [kind, tip])
	body.free()

static func kitchen(tree: SceneTree) -> Node:
	var game: Node = tree.root.get_node("Game")
	game.new_game()
	game.debug_jump(12)
	while KitchenRules.scheduled_incident(game.day, game.run_seed) != "":  # an ordinary shift: a broken grill to reset first isn't this test's
		game.run_seed += 1
	game.set_slot("shift")
	var s: Node = load("res://scenes/kitchen.gd").new()
	tree.root.add_child(s)
	s.set_process(false)
	s.k.recover_equipment_reset()
	s._start()
	s.bot_driven = true
	return s

static func tick(s: Node) -> void:
	s._process(TICK)
	s.duff._process(TICK)
	s.duff.player.advance(TICK)

## A real shift, worked by the bot: what the rules say he's holding is what hangs from his hand, the whole way through.
static func shift(check: Callable, tree: SceneTree) -> void:
	var s := kitchen(tree)
	var carried := {}; var wrong := []; var far := 0.0; var cool := 0.0; var sockets := 0
	for i in 60 * 100:
		if s.finished:
			break
		var inp := Bots.kitchen(s.k)
		s.bot_move = inp.move
		cool -= TICK
		if inp.use and cool <= 0:
			cool = .12
			s.press_use()
		tick(s)
		var want: String = "" if s.k.held == "" else "carry_" + FoodLook.carried(s.k.held)
		if s.duff.holding != want or (s.held_node == null) != (want == ""):
			wrong.append("%s with %s" % [s.k.held, s.duff.holding])
		elif s.held_node:
			carried[s.k.held] = true
			if not s.held_node.get_parent() is BoneAttachment3D:
				wrong.append("%s isn't on a hand" % s.k.held)
			elif s.held_up < 1.0:  # on its way off the station
				var to: Vector3 = s.held_node.global_position - s.duff.position
				far = maxf(far, Vector2(to.x, to.z).length())
	check.call(wrong.is_empty() and carried.size() >= 5, "kitchen: a whole shift, and everything he picked up was in his hands %s %s" % [carried.keys(), wrong.slice(0, 3)])
	check.call(far > .3 and far < 1.6, "kitchen: it comes off the station into them (%.2f m)" % far)
	s.k.held = ""
	for i in 3: tick(s)
	check.call(s.held_node == null and s.duff.holding == "" and s.duff.player.current_animation in ["ordinary/idle", "rig/walking", "rig/running"], "kitchen: put down, his hands are his own again (%s)" % s.duff.player.current_animation)
	s.free()

## Standing at any station with anything he'd bring there, it doesn't hide what the station's called.
static func clear(check: Callable, tree: SceneTree) -> void:
	var s := kitchen(tree)
	var hidden := []
	var brings := {"grill": ["patty_raw"], "fryer": ["fries_raw"], "board": ["lettuce_raw"], "trash": ["patty_burnt", "fries_burnt", "plate"],
		"plate": ["bun", "patty", "fries", "lettuce"], "pass": ["plate"], "crate": ["bun", "patty_raw", "fries_raw", "lettuce_raw"]}
	for id in s.k.stations:
		for food in brings[s.k.stations[id].kind]:
			s.k.held = food
			s.k.held_plate = ["bun", "patty", "lettuce", "fries"] if food == "plate" else []
			s.k.chef = s.k._reach_point(s.k.stations[id].pos)
			s.k.facing = s.k.chef.direction_to(s.k.stations[id].pos)
			for i in 20: tick(s)
			var hand: Transform3D = s.duff.skeleton.global_transform * Held.at(s.duff.skeleton, "RightHand")
			var at: Transform3D = hand * s.held_in
			var words: Label3D = s.station_nodes[id].name
			var eye: Vector3 = s.cam.global_position
			var box := words.get_aabb()
			for x in 9:
				for y in 3:
					var spot: Vector3 = words.global_position + s.cam.global_basis * Vector3(box.position.x + box.size.x * x / 8.0, box.position.y + box.size.y * y / 2.0, 0)
					for m: MeshInstance3D in s.held_node.find_children("*", "MeshInstance3D", true, false):
						var into: Transform3D = (at * chain(s.held_node, m)).affine_inverse()
						if m.get_aabb().intersects_segment(into * eye, into * spot) and "%s at %s" % [food, id] not in hidden:
							hidden.append("%s at %s" % [food, id])
	check.call(hidden.is_empty(), "kitchen: what he's holding never covers the name of the station he's at %s" % [hidden])
	s.free()

static func chain(top: Node3D, m: Node3D) -> Transform3D:
	var out := Transform3D.IDENTITY
	while m != top:
		out = m.transform * out
		m = m.get_parent()
	return out
