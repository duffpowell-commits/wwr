extends RefCounted
## How everybody fights (Duff, Dec 30: "Do a combat animation review of wrr ... fix as needed, add them where needed"). Bodies only: the
## first check plays whole fights twice, with the street drawing them and without, and wants the same fight to the last number.
const Mover = preload("res://tools/fight/mover.gd")
const Street = preload("res://tests/street_rules.gd")
const Hands = preload("res://tests/hands_rules.gd")
const Held = preload("res://tests/held_rules.gd")
const Bots = preload("res://tools/bots.gd")
const TICK := 1 / 60.0

static func run(check: Callable, tree: SceneTree) -> void:
	var game: Node = tree.root.get_node("Game")
	for path in ["save_path", "real_save", "try_path", "meta_path"]:
		game.set(path, "user://test_street_%s.json" % path)
	game.photo_path = "user://test_street_photo_"
	written(check)
	low(check)
	steps(check, tree)
	same_fight(check, tree)
	duffs(check, tree)
	theirs(check, tree)
	guarding(check, tree)
	pick_up(check, tree)
	broken_off(check, tree)
	layers(check, tree)
	madisons(check, tree)
	tag_team(check, tree)
	through_a_freeze(check, tree)
	leaving(check, tree)
	last_blows(check, tree)
	endings(check, tree)
	in_sight(check, tree)
	over_the_set(check, tree)
	past_the_camera(check, tree)
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("test_street_"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))

static func styles() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/fight_styles.json"))

static func written(check: Callable) -> void:
	for who in ["duff", "madison", "cast"]:
		check.call((load("res://models/fight/%s_moves.res" % who) as AnimationLibrary).get_meta("spec") == Mover.seal(), "%s: fight moves baked from what's written (tools/bake_fight.gd)" % who)
	var all := styles()
	var fighters: Array = Art.data().characters.keys().filter(func(k): return k not in ["duff", "madison", "brittany", "octavia", "sonny"])
	var cast: AnimationLibrary = load("res://models/cast_clips.res")
	var moves: AnimationLibrary = load("res://models/fight/cast_moves.res")
	var bad := fighters.filter(func(k): return not all.has(k) or all[k].size() != 2 or all[k][0] == all[k][1] or not all[k].all(func(c): return (cast.has_animation(c) or moves.has_animation(c)) and moves.get_meta("lands").has(c)))
	check.call(bad.is_empty() and fighters.size() >= 76, "all %d of them have two swings of their own %s" % [fighters.size(), bad])
	var used := {}
	for k in all:
		for c in all[k]: used[c] = used.get(c, 0) + 1
	check.call(used.size() >= 8 and used.values().max() < all.size() / 2, "and no one swing is everybody's %s" % used)

## How low his head goes in a clip, in cm on a man of ordinary height.
static func dips(model: String, clip: Animation) -> float:
	var body: Node = (load("res://models/%s.glb" % model) as PackedScene).instantiate()
	var sk: Skeleton3D = body.find_child("Skeleton3D", true, false)
	var tall: float = sk.get_bone_global_rest(sk.find_bone("Hips")).origin.y / 93.0
	Hands.strike(sk, clip, 0.0)
	var top: float = Held.at(sk, "Head").origin.y
	var least := top
	for i in 21:
		Hands.strike(sk, clip, clip.length * i / 20.0)
		least = minf(least, Held.at(sk, "Head").origin.y)
	body.free()
	return (top - least) / tall

static func low(check: Callable) -> void:
	var roll := dips("duff", (load("res://models/fight/duff_moves.res") as AnimationLibrary).get_animation("dodge"))
	var duck := dips("cast/lot_pete", (load("res://models/fight/cast_moves.res") as AnimationLibrary).get_animation("duck"))
	var was := dips("duff", (load("res://models/duff_clips.res") as AnimationLibrary).get_animation("dodge"))
	check.call(roll > 40 and duck > 40, "DODGE takes Duff's head %.0f cm down and a duck theirs %.0f (the old one: %.0f)" % [roll, duck, was])

## Feet that are down stay where they're put, whichever way he's going.
static func steps(check: Callable, tree: SceneTree) -> void:
	var stage := Node3D.new()
	tree.root.add_child(stage)
	for who in ["lot_pete", "mr_silk", "large_cat"]:
		var a: Node3D = Art.actor(stage, who, 3.0)
		FightReactions.teach(a, who)
		a.face(0.0)  # he faces -Z
		var said := {}
		for way in {"left": Vector3(-1, 0, 0), "right": Vector3(1, 0, 0), "back": Vector3(0, 0, 1), "ahead": Vector3(0, 0, -1)}:
			var go: Vector3 = {"left": Vector3(-1, 0, 0), "right": Vector3(1, 0, 0), "back": Vector3(0, 0, 1), "ahead": Vector3(0, 0, -1)}[way]
			a.locked = 0.0
			for i in 30:
				a.move_by(go)
				a.player.advance(TICK)
			var slid := 0.0; var n := 0; var last := {}
			for i in 72:
				a.position += go * TICK
				a.move_by(go)
				a.player.advance(TICK)
				var feet := {}
				for b in ["LeftFoot", "RightFoot"]:
					feet[b] = a.skeleton.global_transform * Held.at(a.skeleton, b).origin
				var down: String = "LeftFoot" if feet.LeftFoot.y < feet.RightFoot.y else "RightFoot"
				if last.has(down):
					slid += Vector2(feet[down].x - last[down].x, feet[down].z - last[down].z).length()
					n += 1
				last = feet
			said[way] = snappedf(slid / (n * TICK), .01)
		check.call(said.values().all(func(v): return v < .45), "%s: the foot that's down stays down going left, right, back and ahead (it slides, m/s at a 1 m/s walk: %s)" % [who, said])
	stage.free()

## Another fight just like it, with nothing of its own shared.
static func twin_of(f: FightRules) -> FightRules:
	var twin: FightRules = FightRules.new([], [], 0, 0, [])
	for p in f.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.name != "rng":
			var v = f.get(p.name)
			twin.set(p.name, v.duplicate(true) if v is Array or v is Dictionary else v)
	twin.rng.seed = f.rng.seed
	twin.rng.state = f.rng.state
	return twin

static func all_of(f: FightRules) -> String:
	return var_to_str([f.duff, f.foes, f.ally, f.ward, f.time, f.gate, f.temper, f.rng.state, f.result])

## The same fight, to the last number, whether or not anybody draws it.
static func same_fight(check: Callable, tree: SceneTree) -> void:
	var off := []
	for enc in [["bus_stop", ""], ["dine_dash", ""], ["porch_pirate", ""], ["coupon_queen", ""], ["bus_stop", "walk"], ["dine_dash", "talk"]]:
		var game: Node = tree.root.get_node("Game")
		game.new_game()
		game.debug_jump(30)
		game.run_seed = 5
		game.moves = ["counter", "haymaker", "sweep"]
		game.bond = 20
		var st: Node = load("res://scenes/street.gd").new()
		st.data = {"enc": enc[0], "kind": enc[1]}
		tree.root.add_child(st)
		st.set_process(false)
		st.started = true
		st.bot_driven = true
		var f: FightRules = st.f
		var twin := twin_of(f)
		var ticks := 0
		for i in 60 * 60:
			if f.result != "":
				break
			var inp: Dictionary = Bots.fight(f, .7)
			st.bot_move = inp.move
			if inp.action != "":
				st.stick.value = inp.move
				if inp.action == "dodge": twin.dodge(inp.move)
				elif inp.action == "tag": twin.tag_in()
				elif inp.action == "finisher": twin.finisher()
				else: twin.call(inp.action)
				st.press(inp.action)
			var at: float = f.time
			st._process(TICK)
			if f.time > at:
				twin.step(TICK, inp.move)
				twin.take_events()
				ticks += 1
		if all_of(f) != all_of(twin) or ticks < 200:
			off.append("%s %s %d" % [enc[0], enc[1], ticks])
		Engine.time_scale = 1.0
		st.free()
	check.call(off.is_empty(), "six whole fights come out the same drawn and not drawn, to the last number %s" % [off])

## What part of him gets nearest the middle of the other one, and how near.
static func touch(a: Node3D, b: Node3D, with: Array) -> float:
	var mid: Vector3 = b.skeleton.global_transform * Held.at(b.skeleton, "Spine01").origin
	var top: Vector3 = b.skeleton.global_transform * Held.at(b.skeleton, "Head").origin
	var best := INF
	for bone in with:
		var hand := Held.at(a.skeleton, bone)
		var at: Vector3 = a.skeleton.global_transform * (hand.origin + hand.basis.y.normalized() * (0.0 if bone == "Head" else 8.0))
		best = minf(best, at.distance_to(Geometry3D.get_closest_point_to_segment(at, mid, top)))
	return best

static func tick(st: Node) -> void:
	st._process(TICK * Engine.time_scale)
	for a in st.foe_actors + [st.duff]:
		a._process(TICK)
		a.player.advance(TICK)

## Duff's: each has a clip of its own, and it's there when the rules land it.
static func duffs(check: Callable, tree: SceneTree) -> void:
	var seen := {}
	for blow in [["jab", ["light"], .75], ["cross", ["light", "light"], .75], ["hook_r", ["light", "light", "light"], .75], ["haymaker", ["light", "light", "heavy"], .75], ["kick", ["heavy"], 1.0], ["kick", ["heavy"], 1.5], ["jab", ["light"], 1.3], ["sweep", ["heavy"], 1.2]]:
		var st := Street.street(tree, "bus_stop")
		tree.root.get_node("Game").moves = []
		var f: FightRules = st.f
		f.moves = ["sweep"] if blow[0] == "sweep" else ["haymaker"]
		for i in f.foes.size():
			f.foes[i].merge({"hp": 900.0, "pos": Vector2(blow[2], 0) if i == 0 else Vector2(-1.2, .4) if blow[0] == "sweep" and i == 1 else Vector2(6.5, 3 - i)}, true)
		for i in 3: tick(st)
		var clip := ""; var near := INF; var off := INF
		for n in blow[1].size():
			for i in 90:
				if not f.busy(): break
				tick(st)
			f.foes[0].merge({"pos": f.duff.pos + Vector2(blow[2], 0), "state": "circle", "cool": 99.0}, true)
			st.reactions.was[0] = f.foes[0].pos
			st.reactions.slide[0] = Vector3.ZERO
			st.press(blow[1][n])
			clip = st.duff.current
			for i in 60:
				if f.duff.hit_done: break
				near = touch(st.duff, st.foe_actors[0], ["LeftHand", "RightHand", "RightFoot"])  # the frame before: after it, he's on his way
				tick(st)
			if n == blow[1].size() - 1:
				off = absf(st.duff.player.current_animation_position - st.duff.lands[clip]) / st.duff.player.speed_scale
		var most := 0.0
		for i in 40:
			most = maxf(most, Vector2(st.duff.position.x - f.duff.pos.x, st.duff.position.z - f.duff.pos.y).length())
			tick(st)
		var left := Vector2(st.duff.position.x - f.duff.pos.x, st.duff.position.z - f.duff.pos.y).length()
		check.call(most <= st.LUNGE + .001 and left < .001, "%s from %.2f m: he leans in no more than %.1f m, and he's back where the rules have him after it (%.2f, %.3f)" % [clip, blow[2], st.LUNGE, most, left])
		check.call(clip == blow[0] and off < TICK * 2.5, "%s from %.2f m: his own %s, there when it lands (%.3f s off)" % [blow[1], blow[2], clip, off])
		if blow[0] != "sweep":
			check.call(near < .42, "%s from %.2f m: and it touches him (%.2f m from the middle of him)" % [clip, blow[2], near])
		seen[clip] = true
		st.free()

## Theirs: all eight, on a few bodies, from as near as they get and as far as it counts.
static func theirs(check: Callable, tree: SceneTree) -> void:
	var bad := []; var n := 0
	for style in ["jab", "cross", "hook", "hook_r", "kick", "overhead", "shove", "slap", "headbutt"]:
		for far in [.95, 1.5]:
			var st := Street.street(tree, "dine_dash")
			var f: FightRules = st.f
			for i in f.foes.size():
				st.styles[st.enc.foes[i].model] = [style, style]
				f.foes[i].pos = Vector2(6.5, 2 - i)
			f.foes[0].merge({"pos": Vector2(far, 0), "state": "windup", "t": .62, "wind": .62, "on_ward": false}, true)
			st.stood[0] = Vector3(far, 0, 0)
			st.reactions.was[0] = f.foes[0].pos
			st.reactions.slide[0] = Vector3.ZERO
			var hp: float = f.duff.hp
			for i in 60:
				tick(st)
				if f.duff.hp < hp: break
			var a: Node3D = st.foe_actors[0]
			var near := touch(a, st.duff, ["Head"] if style == "headbutt" else ["LeftHand", "RightHand", "LeftFoot", "RightFoot"])
			var off: float = absf(a.player.current_animation_position - a.lands[style]) / a.player.speed_scale
			n += 1
			if f.duff.hp == hp or a.current != style or off > TICK * 2.5 or near > .5:
				bad.append("%s from %.2f: %s, %.2f m, %.3f s" % [style, far, a.current, near, off])
			st.free()
	check.call(bad.is_empty(), "their nine swings: there when the ring fills, and touching him (%d of %d) %s" % [n - bad.size(), n, bad])
	var st := Street.street(tree, "bus_stop")  # a one-two is two different ones, and one wind-up is one swing
	st.f.foes[0].merge({"pos": Vector2(1, 0), "state": "windup", "t": .62, "wind": .62, "again": true, "on_ward": false}, true)
	st.f.duff.iframe = 9.0
	var threw := []
	for i in 100:
		tick(st)
		if st.blows.has(0) and (threw.is_empty() or threw[-1] != st.blows[0]): threw.append(st.blows[0])
	check.call(threw == styles()[st.enc.foes[0].model] and st.swings[0] == 2, "a one-two is one of each %s" % [threw])
	st.free()

## Covering up he comes on with his feet, not on a slide, and drops it when he's done.
static func guarding(check: Callable, tree: SceneTree) -> void:
	var st := Street.street(tree, "bus_stop")
	var a: Node3D = st.foe_actors[0]
	st.f.foes[0].merge({"state": "guard", "t": .9, "speed": 2.0, "pos": Vector2(4, 0)}, true)
	st.stood[0] = Vector3(4, 0, 0)
	st.reactions.was[0] = Vector2(4, 0)
	for i in 30: tick(st)
	var walks: String = a.player.current_animation
	st.f.foes[0].merge({"pos": Vector2(.9, 0), "t": 2.0}, true)
	for i in 60: tick(st)
	var stands: String = a.player.current_animation
	st.f.foes[0].merge({"state": "circle", "cool": 99.0}, true)
	for i in 4: tick(st)
	check.call(walks == "fight/guard_walk" and stands == "fight/guard" and a.player.current_animation.begins_with("fight/guard") == false and not a.guarding, "a man covering up walks behind his fists (%s, %s) and then puts them down (%s)" % [walks, stands, a.player.current_animation])
	st.free()

## GRAB: down for it, up with it.
static func pick_up(check: Callable, tree: SceneTree) -> void:
	var st := Street.street(tree, "bus_stop")
	st.f.duff.pos = st.f.weapons[0].pos + Vector2(.5, 0)
	st.f.foes[0].pos = Vector2(5, 2)
	tick(st)
	var from: Vector3 = st.weapon_nodes[0].global_position
	st.press("grab")
	tick(st)
	var first: Vector3 = st.held_weapon.global_position
	var stoops: bool = st.duff.current == "scoop"
	for i in 30: tick(st)
	check.call(stoops and first.distance_to(from) < .05 and not st.held_weapon.top_level and st.held_weapon.get_parent() is BoneAttachment3D, "GRAB: he stoops for it, it leaves the floor from where it lay, and ends up in his hand")
	st.free()

static func endings(check: Callable, tree: SceneTree) -> void:
	for won in [true, false]:
		var st := Street.street(tree, "bus_stop")
		for i in st.f.foes.size():
			if won and i > 0: st.f.foes[i].merge({"hp": 0.0, "state": "ko"}, true)
		if won:  # on the last punch, the way it's always won
			st.f.foes[0].merge({"hp": 1.0, "pos": Vector2(1, 0)}, true)
			st.press("light")
		else:
			st.f.duff.hp = 0.0
		for i in 45: tick(st)
		if won:
			check.call(st.duff.current in ["win", "win2", "win3"] and absf(wrapf(st.duff.rotation.y - PI, -PI, PI)) < .1, "won: he turns to us and shows it (%s)" % st.duff.current)
		else:
			check.call(st.foe_actors.all(func(a): return a.current == "taunt") and st.duff.current == "ko" and st.rings.all(func(r): return not r.visible), "lost: they enjoy it, he's on the floor and no ring's left on")
		st.free()

## Madison's hits come when the rules say, whatever else is going on: every one of them has her arm out, TAG TEAM before it, after it or
## in the middle of it, or a man she was winding up for going down first (Codex, on #78).
static func madisons(check: Callable, tree: SceneTree) -> void:
	for how in ["on her own", "TAG TEAM, then hers", "hers in the middle of TAG TEAM", "her man goes down first"]:
		var st := Street.street(tree, "porch_pirate", 20.0)
		var f: FightRules = st.f
		f.duff.tag = 100.0
		for i in f.foes.size():
			f.foes[i].merge({"hp": 9000.0, "pos": Vector2(1.0, 0) if i == 0 else Vector2(-1.2, 1.9 + i * .3), "cool": 99.0}, true)
		st.press("tag")
		for i in 60: tick(st)
		var hits := 0; var bad := []; var team := INF; var swung := 0
		f.ally.cool = {"TAG TEAM, then hers": .9, "hers in the middle of TAG TEAM": .3}.get(how, .5)
		f.ally.t = 9.0
		if how.contains("TAG TEAM"):
			f.duff.heat = 100.0
			f.foes[0].merge({"pos": f.duff.pos + Vector2(1.0, 0), "state": "circle"}, true)
			st.press("finisher")
		for i in 60 * 4:
			swung = int(f.ally.get("swing", 0))
			var team_was: bool = f.duff.state == "finisher" and not f.duff.hit_done
			if how == "her man goes down first" and i in [28, 80]:  # he's gone while her arm's on its way
				for fo in f.foes: fo.pos += Vector2(3, 0)
			elif how == "her man goes down first" and i in [45, 110]:
				for n in f.foes.size(): f.foes[n].merge({"pos": f.ally.pos + Vector2(.9, .2 * n), "state": "circle"}, true)
			else:
				for fo in f.foes: fo.cool = 99.0
			f.ally.t = 9.0
			st._process(TICK)
			for a in [st.madison, st.duff]:
				a._process(TICK)
				a.player.advance(TICK)
			if team_was and f.duff.hit_done:
				team = arm_out(st)
			if int(f.ally.swing) > swung:
				var off := INF
				for late in 5:  # a man who walks into her gets it at once, so her arm may be this many frames behind
					off = minf(off, arm_out(st))
					if off <= 2.0: break
					st._process(TICK)
					st.madison._process(TICK)
					st.madison.player.advance(TICK)
				hits += 1
				if off > 2.0: bad.append("hit %d: %s, %.1f frames off" % [hits, st.madison.current, off])
		Engine.time_scale = 1.0
		check.call(hits >= 3 and bad.is_empty(), "Madison, %s: her arm's out for every one of her %d hits %s" % [how, hits, bad])
		if how == "TAG TEAM, then hers":
			check.call(team <= 3.0, "and TAG TEAM's is hers as well (%.1f frames off)" % team)
		st.free()

## How many frames her swing is from landing.
static func arm_out(st: Node) -> float:
	var a: Node3D = st.madison
	if a.current not in ["jab", "cross", "throw"] or a.player.speed_scale <= 0:
		return INF
	var at: float = st.BAG_LANDS if a.current == "throw" else a.lands[a.current]
	return absf(a.player.current_animation_position - at) / a.player.speed_scale / TICK

## Fists up and something in his hands, on and off in any order: he ends up standing the way he should.
static func layers(check: Callable, tree: SceneTree) -> void:
	var stage := Node3D.new()
	tree.root.add_child(stage)
	var wrong := []
	for order in [["up", "arm", "down", "drop"], ["up", "arm", "drop", "down"], ["arm", "up", "down", "drop"], ["arm", "up", "drop", "down"], ["up", "arm", "down", "up", "drop", "down"]]:
		var a: Node3D = Art.actor(stage, "lot_pete", 3.0)
		FightReactions.teach(a, "lot_pete")
		var own := [a.idle_animation, a.walk_animation, a.run_animation]
		var up := false; var armed := false
		for what in order:
			match what:
				"up": a.cover(true); up = true
				"down": a.cover(false); up = false
				"arm": a.arm("pan"); armed = true
				"drop": a.arm(""); armed = false
			var want: Array = ["fight/guard", "fight/guard_walk", "fight/guard_walk"] if up else ["pan/idle", "pan/walking", "pan/running"] if armed else own
			if [a.idle_animation, a.walk_animation, a.run_animation] != want:
				wrong.append("%s after %s: %s" % [what, order, a.idle_animation])
		a.free()
	stage.free()
	check.call(wrong.is_empty(), "covering up and holding something, on and off in every order: he always stands the way he should %s" % [wrong])

## Whatever happens while he's bent down for it, it ends up in his hand or gone, never in the air.
static func broken_off(check: Callable, tree: SceneTree) -> void:
	var bad := []
	for how in ["walks off", "gets hit", "swings at once", "it's used up", "the fight's won"]:
		var st := Street.street(tree, "bus_stop")
		var f: FightRules = st.f
		f.duff.pos = f.weapons[0].pos + Vector2(.5, 0)
		f.foes[0].pos = f.duff.pos + Vector2(1.0, 0) if how in ["gets hit", "swings at once"] else Vector2(5, 2)
		tick(st)
		st.press("grab")
		for i in 6: tick(st)
		match how:
			"walks off": st.bot_move = Vector2(1, 0)
			"gets hit": f.foes[0].merge({"state": "windup", "t": .01, "wind": .62}, true)
			"swings at once": st.press("light")
			"it's used up": f.duff.weapon = {}
			"the fight's won":
				for fo in f.foes: fo.merge({"hp": 0.0, "state": "ko"}, true)
		if how == "walks off":
			tick(st)
			if st.duff.current == "scoop": bad.append("walks off, still bent")
		for i in 50: tick(st)
		if how == "it's used up":
			if st.held_weapon != null or st.duff.holding != "": bad.append(how)
		elif st.held_weapon == null or st.held_weapon.top_level or not st.held_weapon.transform.is_equal_approx(st.held_weapon.get_meta("hang")):
			bad.append(how)
		st.free()
	check.call(bad.is_empty(), "GRAB, broken off five ways: it's in his hand or it's gone %s" % [bad])

## Her own hit can be due at any moment of TAG TEAM. His kick always has her throw beside it, to the frame. Her own has her own swing, or, when
## the two are closer than she can swing twice, that same throw with her arm still out. And the fight is the one it would have been.
static func tag_team(check: Callable, tree: SceneTree) -> void:
	var bad := []; var n := 0; var shared := 0; var changed := 0
	for bag in 2:
		for step in 24:
			for walks_in in [false, true]:
				var due := step * .05
				var st := Street.street(tree, "porch_pirate", 20.0)
				var f: FightRules = st.f
				f.duff.tag = 100.0
				for i in f.foes.size():
					f.foes[i].merge({"hp": 9000.0, "pos": Vector2(1.0, 0) if i == 0 else Vector2(-6.5, 3), "cool": 99.0}, true)
				st.press("tag")
				for i in 60:
					f.ally.cool = 9.0
					tick(st)
				f.foes[0].merge({"pos": f.duff.pos + Vector2(1.0, 0), "state": "circle"}, true)
				var side: Vector2 = f.ally.pos + Vector2(0, .9)
				f.foes[1].pos = side if not walks_in else side + Vector2(0, 3)
				f.ally.merge({"cool": due if not walks_in else 0.0, "swing": bag, "t": 9.0}, true)
				f.duff.heat = 100.0
				st.press("finisher")
				var twin := twin_of(f)
				var since := INF; var own_at := INF; var team_at := INF; var what := "%s due %.2f%s" % [["jab", "bag"][bag], due, " walks in" if walks_in else ""]
				var own_off := INF; var own_clip := ""
				for i in 90:
					if walks_in and i == int(due * 60):  # nobody could see this one coming
						f.foes[1].pos = f.ally.pos + Vector2(0, .9)
						twin.foes[1].pos = f.foes[1].pos
					var swung: int = f.ally.swing
					var hit_before: bool = f.duff.hit_done
					var at: float = f.time
					st._process(TICK)
					st.madison._process(TICK)
					st.madison.player.advance(TICK)
					if f.time > at: twin.step(TICK)
					if f.duff.hit_done and not hit_before and team_at == INF:
						team_at = f.time
						if st.madison.current != "throw" or arm_out(st) > 2.5:
							bad.append("%s: his kick lands on her %s, %.1f frames off" % [what, st.madison.current, arm_out(st)])
					if int(f.ally.swing) > swung and own_at == INF:
						own_at = f.time
					if own_at < INF and f.time - own_at < .06 and arm_out(st) < own_off:
						own_off = arm_out(st)
						own_clip = st.madison.current
				if own_at < INF:
					var apart: float = absf(own_at - team_at)
					if own_clip == "throw" and apart < st.BOTH + TICK * 2.5:
						shared += 1
					elif apart < st.BOTH - TICK * 2.5:
						shared += 1
						if own_clip != "throw": bad.append("%s: both at once and she's in her %s" % [what, own_clip])
					elif own_off > 2.5 or (own_clip == "throw") != (bag == 1):
						bad.append("%s: her own is a %s, %.1f frames off" % [what, own_clip, own_off])
				changed += int(all_of(f) != all_of(twin))
				n += 1
				Engine.time_scale = 1.0
				st.free()
	check.call(bad.is_empty() and shared > 4 and shared < n / 2, "TAG TEAM with a hit of hers due at any moment: both are there to see (%d ways, %d of them one throw for both) %s" % [n, shared, bad.slice(0, 6)])
	check.call(changed == 0, "and none of it changed a number in the fight")

## Madison's hit stands the fight still while somebody else's swing is on its way. The swing waits with it, and is there on time.
static func through_a_freeze(check: Callable, tree: SceneTree) -> void:
	var bad := []
	for who in ["duff", "foe"]:
		for wait in range(0, 20, 2):
			var st := Street.street(tree, "porch_pirate", 20.0)
			var f: FightRules = st.f
			f.foes[0].merge({"hp": 900.0, "pos": Vector2(1.0, 0), "state": "circle", "cool": 99.0}, true)
			f.foes[1].pos = Vector2(-6.5, 3)
			f.foes[2].pos = Vector2(6.5, 3)
			for i in 3: tick(st)
			var a: Node3D = st.duff if who == "duff" else st.foe_actors[0]
			var hp: float = f.duff.hp
			if who == "duff": st.press("heavy")
			else: f.foes[0].merge({"state": "windup", "t": .62, "wind": .62, "on_ward": false}, true)
			var off := INF
			for i in 80:
				if i == wait or i == wait + 14: st.hitstop = .12
				tick(st)
				if (who == "duff" and f.duff.hit_done) or f.duff.hp < hp:
					var clip: String = st.duff.current if who == "duff" else a.current
					off = absf(a.player.current_animation_position - a.lands.get(clip, INF)) / maxf(a.player.speed_scale, .001) / TICK
					break
			if off > 2.0: bad.append("%s, frozen after %d: %.1f frames" % [who, wait, off])
			st.free()
	check.call(bad.is_empty(), "the fight stands still twice while a swing's coming: it's still there on time, his and theirs %s" % [bad])

## Her time can run out at any moment of TAG TEAM. She stays for his kick, throws, and then goes; the rules let her go when they always did.
static func leaving(check: Callable, tree: SceneTree) -> void:
	var bad := []; var changed := 0; var n := 0
	for step in 32:
		for due in [.3, .62, 9.0]:
			var has := .02 + step * .04
			var st := Street.street(tree, "porch_pirate", 20.0)
			var f: FightRules = st.f
			f.duff.tag = 100.0
			for i in f.foes.size():
				f.foes[i].merge({"hp": 9000.0, "pos": Vector2(1.0, 0) if i == 0 else Vector2(-6.5, 3), "cool": 99.0}, true)
			st.press("tag")
			for i in 60:
				f.ally.cool = 9.0
				tick(st)
			f.foes[0].merge({"pos": f.duff.pos + Vector2(1.0, 0), "state": "circle"}, true)
			f.foes[1].pos = f.ally.pos + Vector2(0, .9)
			f.ally.merge({"cool": due, "swing": 0, "t": has}, true)
			f.duff.heat = 100.0
			st.press("finisher")
			var twin := twin_of(f)
			var landed := false; var what := "%.2f s left, hers due in %.2f" % [has, due]
			for i in 200:
				var at: float = f.time
				var hit_before: bool = f.duff.hit_done and f.duff.state == "finisher"
				st._process(TICK)
				st.madison._process(TICK)
				st.madison.player.advance(TICK)
				if f.time > at: twin.step(TICK)
				if not landed and f.duff.hit_done and not hit_before:
					landed = true
					if not st.madison.visible or st.madison.current != "throw" or arm_out(st) > 2.5:
						bad.append("%s: his kick lands on her %s, %.1f frames off" % [what, st.madison.current, arm_out(st)])
				elif not landed and (not st.madison.visible or st.maddy_out > 0):
					bad.append("%s: she's off before his kick" % what)
					landed = true
			if st.madison.visible or st.maddy_out > 0 or not f.ally.is_empty():
				bad.append("%s: she never went" % what)
			changed += int(all_of(f) != all_of(twin))
			n += 1
			Engine.time_scale = 1.0
			st.free()
	check.call(bad.is_empty(), "Madison's time runs out anywhere in TAG TEAM: she throws, then she goes (%d ways) %s" % [n, bad.slice(0, 5)])
	check.call(changed == 0, "and she's gone from the fight itself when she always was")

## The blow that ends it is seen to the end, whoever's it is, before anybody celebrates it (Codex, on #78: a winning TAG TEAM was cut off on the
## very frame it landed).
static func last_blows(check: Callable, tree: SceneTree) -> void:
	var bad := []; var n := 0
	for how in ["jab", "kick", "sweep", "chair", "TAG TEAM", "TAG TEAM as her time runs out", "hers", "hers while he dodges", "RED RIGHT HAND", "theirs"]:
		var st := Street.street(tree, "porch_pirate", 20.0)
		var f: FightRules = st.f
		var hers: bool = how.contains("TAG TEAM") or how.begins_with("hers")
		if hers:
			f.duff.tag = 100.0
			for i in f.foes.size(): f.foes[i].merge({"hp": 900.0, "pos": Vector2(4, i - 1.0), "cool": 99.0}, true)
			st.press("tag")
			for i in 60:
				f.ally.cool = 9.0
				tick(st)
		for i in range(1, f.foes.size()): f.foes[i].merge({"hp": 0.0, "state": "ko"}, true)
		f.foes[0].merge({"hp": 1.0 if how != "theirs" else 900.0, "pos": f.duff.pos + Vector2(1.0, 0), "state": "circle", "cool": 99.0}, true)
		st.stood[0] = Vector3(f.foes[0].pos.x, 0, f.foes[0].pos.y)
		st.reactions.was[0] = f.foes[0].pos
		st.reactions.slide[0] = Vector3.ZERO
		if how == "chair":
			f.duff.weapon = {"kind": "chair", "name": "CHAIR", "uses": 3}
		for i in 3: tick(st)
		var clip := ""; var a: Node3D = st.duff
		match how:
			"jab": st.press("light"); clip = "jab"
			"kick": st.press("heavy"); clip = "kick"
			"sweep":  # SWEEP wants two of them near, and one's on the floor for good
				f.moves = ["sweep"]
				f.foes[1].merge({"hp": 1.0, "state": "circle", "pos": f.duff.pos + Vector2(-1.0, 0)}, true)
				st.press("heavy"); clip = "sweep"
			"chair": st.press("light"); clip = "swing"
			"theirs":
				f.duff.hp = 1.0
				f.foes[0].merge({"state": "windup", "t": .62, "wind": .62, "on_ward": false}, true)
				a = st.foe_actors[0]
				clip = styles()[st.enc.foes[0].model][0]
			"hers", "hers while he dodges":
				f.foes[0].pos = f.ally.pos + Vector2(.9, 0)
				f.ally.merge({"cool": .3, "swing": 0}, true)
				a = st.madison; clip = "jab"
			"RED RIGHT HAND":
				f.duff.heat = 100.0
				st.press("finisher"); clip = "hold:red_right_hand"
			_:
				f.duff.heat = 100.0
				f.ally.merge({"cool": 9.0, "t": .2 if how.contains("runs out") else 9.0}, true)
				st.press("finisher"); clip = "kick"
		var cut := ""; var at := -1; var off := INF
		for i in 120:
			if how == "hers while he dodges" and i == 10:
				st.bot_move = Vector2(-1, 0)
				st.press("dodge")
			st._process(TICK)
			for b in st.foe_actors + [st.duff, st.madison]:
				b._process(TICK)
				b.player.advance(TICK)
			if at < 0 and f.result != "":
				at = i
				var lands: float = {"swing": st.SWING_LANDS}.get(clip, a.lands.get(clip, 0.0))
				off = absf(a.player.current_animation_position - lands) / maxf(a.player.speed_scale, .001) / TICK
				if a.current != clip or (off > 2.5 and how != "RED RIGHT HAND"): cut = "lands on %s, %.1f frames off" % [a.current, off]
				if how.contains("TAG TEAM") and (st.madison.current != "throw" or arm_out(st) > 2.5): cut = "and she's in her %s" % st.madison.current
			elif at >= 0 and i <= at + 12 and cut == "":
				if a.current != clip: cut = "cut off %d frames after it landed" % (i - at)
				elif how.contains("TAG TEAM") and st.madison.current != "throw": cut = "hers is cut off after %d" % (i - at)
		n += 1
		var after := ""
		if at < 0: cut = "it never ended"
		elif how == "theirs":
			if a.current != "taunt" or st.duff.current != "ko": after = "then %s over a %s" % [a.current, st.duff.current]
		elif st.duff.current not in ["win", "win2", "win3"] or absf(wrapf(st.duff.rotation.y - PI, -PI, PI)) > .1 or absf(st.duff.rotation.x) + absf(st.duff.rotation.z) > .001:
			after = "then he's in %s, %s" % [st.duff.current, st.duff.rotation]
		elif hers and st.madison.current != "taunt": after = "then she's in %s" % st.madison.current
		if cut + after != "": bad.append("%s: %s%s" % [how, cut, after])
		Engine.time_scale = 1.0
		st.free()
	check.call(bad.is_empty(), "the last blow of a fight is seen to the end, and then they celebrate (%d ways) %s" % [n, bad])

## Is this spot behind somebody's body, from there?
const BODY := [["Head", "neck", .28], ["neck", "Hips", .42], ["LeftUpLeg", "LeftFoot", .17], ["RightUpLeg", "RightFoot", .17]]
static func behind(spot: Vector3, eye: Vector3, others: Array) -> bool:
	for a in others:
		for part in BODY:
			var c := Geometry3D.get_closest_points_between_segments(eye, spot, bone_at(a, part[0]), bone_at(a, part[1]))
			if c[0].distance_to(c[1]) < part[2] and c[0].distance_to(spot) > .5:
				return true
	return false

static func bone_at(a: Node3D, bone: String) -> Vector3:
	return a.skeleton.global_transform * a.skeleton.get_bone_global_pose(a.skeleton.find_bone(bone)).origin

## A crowd stands in front of Duff a lot. Whole fights, and how long most of him is out of sight.
static func in_sight(check: Callable, tree: SceneTree) -> void:
	var game: Node = tree.root.get_node("Game")
	var frames := 0; var hidden := 0; var longest := 0; var highest := 0.0; var jump := 0.0
	for way in [["dine_dash", "walk"], ["dine_dash", ""], ["bus_stop", "walk"]]:
		for run in 4:
			seed(run)
			game.new_game()
			game.debug_jump(6)
			game.run_seed = run
			var st: Node = load("res://scenes/street.gd").new()
			st.data = {"enc": way[0], "kind": way[1]}
			tree.root.add_child(st)
			st.set_process(false)
			st.started = true
			st.bot_driven = true
			var spell := 0
			for i in 60 * 40:
				if st.over: break
				var inp: Dictionary = Bots.fight(st.f, .6)
				st.bot_move = inp.move
				if inp.action != "": st.press(inp.action)
				var was: float = st.cam_up
				st._process(TICK)
				jump = maxf(jump, absf(st.cam_up - was))
				highest = maxf(highest, st.cam_up)
				for b in st.foe_actors + [st.duff] + ([st.ward] if st.ward else []):
					b._process(TICK)
					b.player.advance(TICK)
				if i % 2: continue
				frames += 1
				var others: Array = st.foe_actors + ([st.ward] if st.ward else [])
				var lost := ["Head", "neck", "Spine01", "Hips", "LeftArm", "RightArm", "LeftLeg", "RightLeg"].filter(func(b): return behind(bone_at(st.duff, b), st.cam.global_position, others))
				spell = spell + 2 if lost.size() >= 5 else 0
				hidden += 1 if spell > 0 else 0
				longest = maxi(longest, spell)
			Engine.time_scale = 1.0
			st.free()
	check.call(100.0 * hidden / frames < 4.0 and longest <= 36, "nobody stands in front of Duff for long: most of him is hidden %.1f%% of 12 fights, %.2f s at the longest" % [100.0 * hidden / frames, longest / 60.0])
	check.call(highest > .8 and jump < .13, "the camera goes up to look over a man (%.2f), and never jumps (%.3f a frame)" % [highest, jump])

## Up there, nothing that belongs to a place hangs in the way, wherever two men stand. And with nobody in front it's the view it always was.
static func over_the_set(check: Callable, tree: SceneTree) -> void:
	var bad := []; var lines := 0; var places := {}; var moved := []
	for id in Encounters.LIST.keys() + Encounters.M5.keys():
		var kind: String = Encounters.get_fight(id).set
		if places.has(kind): continue
		var st: Node = load("res://scenes/street.gd").new()
		st.data = {"enc": id}
		tree.root.add_child(st)
		st.set_process(false)
		var tris := []
		for m in st.find_children("*", "MeshInstance3D", true, false):
			var mine := true
			var up: Node = m
			while up != st:
				if up in st.foe_actors or up in [st.duff, st.madison, st.ward, st.held_weapon] or up in st.weapon_nodes or up in st.rings: mine = false
				up = up.get_parent()
			if not mine or m.mesh == null or not m.is_visible_in_tree(): continue
			var box: AABB = m.global_transform * m.get_aabb()
			if box.end.y < .3: continue
			var faces: PackedVector3Array = m.mesh.get_faces()
			for i in range(0, faces.size(), 3):
				var t := [m.global_transform * faces[i], m.global_transform * faces[i + 1], m.global_transform * faces[i + 2]]
				if maxf(t[0].z, maxf(t[1].z, t[2].z)) > -3.4 and maxf(t[0].y, maxf(t[1].y, t[2].y)) > .3: tris.append(t)
		places[kind] = tris.size()
		var blocked := {}
		for x in [-6.5, -3.0, 0.0, 3.0, 6.5]:
			for z in [-3.2, 0.0, 3.2]:
				for up in [0.0, .5, 1.0]:
					var eye: Vector3 = Vector3(x, 0, z) + st.CAM_AT.lerp(st.CAM_OVER, up)
					for h in [1.2, 2.6]:
						lines += 1
						for t in tris:
							if Geometry3D.segment_intersects_triangle(eye, Vector3(x, h, z), t[0], t[1], t[2]) != null:
								blocked[up] = blocked.get(up, 0) + 1
								break
		if blocked.get(1.0, 0) + blocked.get(.5, 0) > 2 * blocked.get(0.0, 0): bad.append([kind, blocked])
		for i in st.foe_actors.size(): st.f.foes[i].merge({"pos": st.f.duff.pos + Vector2(2.5 + i, -.5), "speed": 0.0, "cool": 99.0, "state": "circle"}, true)
		for i in 60: st._sync(TICK)
		if st.cam_up > .01: moved.append([kind, st.cam_up])
		st.free()
	check.call(bad.is_empty() and places.size() > 15 and places.values().max() > 1000, "from up there no place gets in the way (%d lines in %d places, %d triangles) %s" % [lines, places.size(), places.values().reduce(func(a, b): return a + b), bad])
	check.call(moved.is_empty(), "with nobody in front of him the camera stays where it always was %s" % [moved])

## Vig's build 213: for 1.5 s the alley's floor was drawn over the fighters. It was two triangles 44 m long, and the corner of one was level with
## the camera (.00 m ahead of it), where a renderer has nothing to divide by. Anything you can see has to stop well before that.
static func past_the_camera(check: Callable, tree: SceneTree) -> void:
	var bad := {}; var places := {}
	for id in Encounters.LIST.keys() + Encounters.M5.keys():
		var kind: String = Encounters.get_fight(id).set
		if places.has(kind): continue
		var st: Node = load("res://scenes/street.gd").new()
		st.data = {"enc": id}
		tree.root.add_child(st)
		st.set_process(false)
		var tris := []
		for m in st.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.is_visible_in_tree() or (m.global_transform * m.get_aabb()).end.z < 4.0: continue
			var faces: PackedVector3Array = m.mesh.get_faces()
			for i in range(0, faces.size(), 3):
				var t := [m.global_transform * faces[i], m.global_transform * faces[i + 1], m.global_transform * faces[i + 2]]
				if maxf(t[0].z, maxf(t[1].z, t[2].z)) > 4.0: tris.append(t)
		places[kind] = tris.size()
		var tan_up := tan(deg_to_rad(st.cam.fov / 2)); var tan_side := tan_up * 2.4  # a long phone
		for up in [0.0, .5, 1.0]:
			for z in range(-34, 35, 4):
				for x in [-7.0, 0.0, 7.0]:
					var focus := Vector3(x, 0, z / 10.0)
					var eye := Transform3D(Basis(), focus + st.CAM_AT.lerp(st.CAM_OVER, up)).looking_at(focus + Vector3(0, .9, 0)).affine_inverse()
					for t in tris:
						var c := PackedVector3Array([eye * t[0], eye * t[1], eye * t[2]])
						if maxf(c[0].z, maxf(c[1].z, c[2].z)) < -.5: continue  # all of it's well ahead
						for wall in [Plane(Vector3(0, 0, 1), -.1), Plane(Vector3(1, 0, tan_side).normalized(), 0), Plane(Vector3(-1, 0, tan_side).normalized(), 0),
								Plane(Vector3(0, 1, tan_up).normalized(), 0), Plane(Vector3(0, -1, tan_up).normalized(), 0)]:
							c = Geometry3D.clip_polygon(c, wall)
							if c.is_empty(): break
						if not c.is_empty():
							bad[kind] = bad.get(kind, 0) + 1
		st.free()
	check.call(places.size() >= 20 and bad.is_empty(), "nothing in any of the %d places runs from what you see back past the camera %s" % [places.size(), bad])
