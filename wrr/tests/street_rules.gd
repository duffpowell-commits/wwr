extends RefCounted
## The real street, stepped by hand at a fixed 60 a second: how a hit looks can't change what the fight does or when.
## (scenes/street.gd stands the fight still for a moment on every hit, so that belongs to the rules' numbers alone.)
const TICK := 1 / 60.0
const Counter = preload("res://tests/counter_rules.gd")

static func run(check: Callable, tree: SceneTree) -> void:
	var game: Node = tree.root.get_node("Game")  # the real one, so it writes beside the player's files, never on them
	for path in ["save_path", "real_save", "try_path", "meta_path"]:
		game.set(path, "user://test_street_%s.json" % path)
	game.photo_path = "user://test_street_photo_"
	stands_still(check, tree)
	finisher(check, tree)
	madison(check, tree)
	losing(check, tree)
	holding(check, tree)
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("test_street_"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))

static func street(tree: SceneTree, enc: String, bond := 0.0, kind := "") -> Node:
	var game: Node = tree.root.get_node("Game")
	game.new_game()
	game.debug_jump(12)
	game.moves = ["counter", "haymaker"]
	game.bond = bond
	var st: Node = load("res://scenes/street.gd").new()
	st.data = {"enc": enc, "kind": kind}
	tree.root.add_child(st)
	st.set_process(false)
	st.started = true
	st.bot_driven = true
	for i in st.f.foes.size():
		st.f.foes[i].merge({"cool": 99.0, "speed": 0.0, "state": "circle", "pos": Vector2(4.5, -1.5 + i)}, true)
	st.f.duff.pos = Vector2.ZERO
	st.f.duff.face = Vector2(1, 0)
	st._process(TICK)
	return st

## Ticks the street until `hit` lands on foe 0, then counts the ticks the fight stands still for.
static func pause(st: Node) -> Dictionary:
	var had: float = st.f.foes[0].hp
	for i in 120:
		st._process(TICK)
		if st.f.foes[0].hp < had:
			break
	var out := {"dmg": int(had - st.f.foes[0].hp), "ticks": 0, "kind": st.reactions.kind, "rings": rings(st), "back": st.reactions.countered()}
	var at: float = st.f.time
	while out.ticks < 60:
		st._process(TICK)
		if st.f.time > at:
			break
		out.ticks += 1
	return out

static func rings(st: Node) -> int:
	return st.get_children().filter(func(c): return c is MeshInstance3D and c.mesh is TorusMesh and is_equal_approx(c.mesh.outer_radius, 1.0)).size()

static func due(dmg: int) -> int:
	return ceili((.07 if dmg >= 15 else .035) / TICK)  # what it was before anybody had a reaction

static func stands_still(check: Callable, tree: SceneTree) -> void:
	for again in [true, false]:  # the first swing of a one-two leaves him shut, so 13 it stays. A single one leaves him open
		var st := street(tree, "bus_stop")
		var f: FightRules = st.f
		Counter.wind_up(f, 0, Vector2(1.0, 0), .12)
		f.foes[0]["again"] = again
		st.bot_move = Vector2(-1, 0)
		st.press("dodge")
		for i in 60:
			if f.light_name() == "COUNTER" and not f.busy():
				break
			st._process(TICK)
		st.bot_move = Vector2.ZERO
		st.press("light")
		var got := pause(st)
		check.call(got.back and got.rings == 1 and (got.dmg == 13 or not again), "street: a counter for %d has its own ring" % got.dmg)
		check.call(got.ticks == due(got.dmg), "street: and stops the fight for %d ticks, what %d damage always did (%d)" % [due(got.dmg), got.dmg, got.ticks])
		st.free()
	for action in ["light", "heavy"]:
		var st := street(tree, "bus_stop")
		st.f.foes[0].pos = Vector2(1.0, 0)
		st.press(action)
		var got := pause(st)
		check.call(not got.back and got.rings == 0 and got.ticks == due(got.dmg), "street: %s for %d stops it for %d ticks, and has no counter's ring" % [action, got.dmg, got.ticks])
		st.free()

## `swing` still says "counter" from the last one he threw. A finisher isn't that.
static func finisher(check: Callable, tree: SceneTree) -> void:
	for held in ["", "lid"]:
		for last in [false, true]:
			var st := street(tree, "bus_stop")
			var f: FightRules = st.f
			f.foes[0].pos = Vector2(1.0, 0)
			if last:
				f.foes[0].hp = 1.0
			f.duff.swing = "counter"
			f.duff.heat = 100.0
			if held != "":
				f.duff.weapon = {"kind": held, "name": "LID", "uses": 3}
				st._process(TICK)
			st.press("finisher")
			var got := pause(st)
			var name_ := "street: %s after a counter%s" % [f.last_finisher, ", the last one" if last else ""]
			check.call(got.kind == "finisher" and not got.back and got.rings == 0, "%s is a finisher, with no counter's ring (%s)" % [name_, got.kind])
			check.call(st.foe_actors[0].current == "flyup", "%s: and he goes flying (%s)" % [name_, st.foe_actors[0].current])
			st.free()

## Whatever Duff's holding, a jab of hers is a jab.
static func madison(check: Callable, tree: SceneTree) -> void:
	for held in ["", "lid"]:
		for bag in [false, true]:
			var st := street(tree, "pageant_finals")
			var f: FightRules = st.f
			f.duff.swing = "haymaker"
			if held != "":
				f.duff.weapon = {"kind": held, "name": "LID", "uses": 3}
			f.ally = {"pos": Vector2(3, 1.5), "t": 5.0, "cool": .05, "swing": int(bag), "face": Vector2(1, 0)}
			f.foes[0].merge({"pos": Vector2(3.8, 1.5), "hp": 1.0}, true)
			for i in range(1, f.foes.size()):
				f.foes[i].pos = Vector2(-4, -1.5 + i)
			st._process(TICK)
			check.call(st.held_kind == held, "street: he's holding %s" % ("nothing" if held == "" else "the " + held))
			for i in 30:
				st._process(TICK)
				if f.foes[0].state == "ko":
					break
			var a: Node3D = st.foe_actors[0]
			check.call(f.foes[0].state == "ko" and st.reactions.by == "madison" and a.current == ("flyup" if bag else "ko"), "street: Madison's %s puts him down like a %s does (%s, %s)" % [["jab", "diaper bag"][int(bag)], ["jab", "diaper bag"][int(bag)], st.reactions.kind, a.current])
			st.free()

## He only falls down when he's the one who's out (Vig, on #74).
static func losing(check: Callable, tree: SceneTree) -> void:
	for his in [false, true]:
		var st := street(tree, "bus_stop", 0.0, "walk")
		var f: FightRules = st.f
		if his:
			f.duff.hp = 0.0
		else:
			f.ward.hp = 0.0
		for i in 3:
			st._process(TICK)
		check.call(f.result == "lose" and (st.duff.current == "ko") == his, "street: %s, and Duff's %s (%s)" % ["he's knocked out" if his else "The Intern's out", "down" if his else "still standing", st.duff.current])
		st.free()

## He picks it up, it's in his hand, he swings that and not his fist, and when it breaks his hands are empty.
static func holding(check: Callable, tree: SceneTree) -> void:
	for kind in Tune.WEAPONS:
		var st := street(tree, "bus_stop")
		var f: FightRules = st.f
		f.duff.weapon = {"kind": kind, "name": Tune.WEAPONS[kind].name, "uses": 2}
		st._process(TICK)
		var socket: Node = st.held_weapon.get_parent()
		check.call(socket is BoneAttachment3D and socket.bone_name == "RightHand" and st.duff.player.current_animation == kind + "/idle", "street: the %s's in his hand, and he stands like he's holding it" % kind)
		var said := []
		for blow in [["light", "swing"], ["heavy", "smash"]]:
			f.foes[0].merge({"pos": f.duff.pos + Vector2(1.0, 0), "state": "circle", "hp": 300.0}, true)
			while f.busy():
				st._process(TICK)
			st.press(blow[0])
			said.append(st.duff.player.current_animation == "%s/%s" % [kind, blow[1]])
			for i in 60:
				if f.duff.hit_done: break
				st._process(TICK)
				st.duff.player.advance(TICK)  # the street tells the clip how long it has left, so it has to be playing
			var lands: float = {"swing": st.SWING_LANDS, "smash": st.SMASH_LANDS}[blow[1]]
			said.append(f.duff.hit_done and absf(st.duff.player.current_animation_position - lands) / st.duff.player.speed_scale < TICK * 1.5)
		check.call(said.all(func(x): return x), "street: LIGHT swings it, HEAVY brings it down, and it gets there when the hit does %s" % [said])
		for i in 90:
			st.duff._process(TICK)
			st._process(TICK)
		check.call(st.held_weapon == null and st.duff.holding == "" and st.duff.player.current_animation == "own/idle", "street: used up, his hands are empty (%s)" % st.duff.player.current_animation)
		st.free()
