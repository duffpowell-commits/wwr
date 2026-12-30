extends Node
## Every combat move, one at a time, in the real street from the game's own camera (Duff, Dec 30: "Do a combat animation review").
## The rules are stepped at a fixed 60 a second, so the same move films the same on any version. Films, and measures as it goes:
## feet that slide while they're planted, limbs that jump between two frames, and how far a blow is from the man it hits.
## godot --write-movie x.avi --fixed-fps 60 --resolution 1280x720 ... res://tools/fight_moves.tscn -- --out=<dir> [--only=jab,guard] [--close]
const TICK := 1 / 60.0
const PARTS := ["LeftHand", "RightHand", "LeftFoot", "RightFoot", "Head", "Hips"]
var main_stub := Node.new()
var st: Node
var out := "/tmp/moves"
var only := []
var close := false
var log_ := {}
var frame := 0
var name_ := ""

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
		if a.begins_with("--only="): only = Array(a.get_slice("=", 1).split(","))
		if a == "--close": close = true
	DirAccess.make_dir_recursive_absolute(out)
	for path in ["save_path", "real_save", "try_path", "meta_path"]:
		Game.set(path, "user://fight_moves_%s.json" % path)
	Game.photo_path = "user://fight_moves_photo_"
	await get_tree().process_frame
	for m in moves():
		if only.is_empty() or m.name in only:
			await film(m)
	FileAccess.open(out.path_join("moves.json"), FileAccess.WRITE).store_string(JSON.stringify(log_))
	get_tree().quit()

## {name, enc, foes: how many stay, at: his distance, set: before it starts, do: {tick: what}, ticks, stick: Callable}
func moves() -> Array:
	var all := [
		{"name": "stand"},
		{"name": "walk", "ticks": 90, "stick": func(t): return Vector2(-1, 0) if t < 40 else Vector2(0, 1) if t < 60 else Vector2(1, 0)},
		{"name": "jab_jab_hook", "ticks": 100, "at": .75, "hp": 300.0, "do": {10: "light", 34: "light", 58: "light"}},
		{"name": "kick", "ticks": 110, "do": {10: "heavy"}},
		{"name": "haymaker", "ticks": 110, "moves": ["haymaker"], "at": .75, "hp": 300.0, "do": {4: "light", 27: func(): st.f.foes[0].merge({"state": "circle", "cool": 99.0}, true), 28: "light", 50: func(): st.f.foes[0].merge({"state": "circle", "cool": 99.0}, true), 52: "heavy"}},
		{"name": "sweep", "ticks": 110, "foes": 3, "moves": ["sweep"], "do": {10: "heavy"}},
		{"name": "whiff", "ticks": 80, "at": 3.2, "do": {10: "light", 40: "heavy"}},
		{"name": "dodge_counter", "ticks": 130, "moves": ["counter"], "set": func(): swing(.5), "do": {20: "dodge", 48: "light"}},
		{"name": "grab", "ticks": 70, "do": {10: func(): arm("chair", false), 14: "grab"}},
		{"name": "red_right_hand", "ticks": 170, "do": {8: func(): st.f.duff.heat = 100.0, 10: "finisher"}},
		{"name": "chair_finisher", "ticks": 170, "do": {4: func(): arm("chair"), 8: func(): st.f.duff.heat = 100.0, 20: "finisher"}},
		{"name": "tag_team", "ticks": 240, "enc": "madison", "do": {5: func(): st.f.duff.tag = 100.0, 8: "tag", 110: func(): st.f.duff.heat = 100.0; st.f.duff.pos = st.f.foes[0].pos + Vector2(-1.1, 0), 112: "finisher"}},
		{"name": "madison", "ticks": 330, "enc": "madison", "do": {5: func(): st.f.duff.tag = 100.0, 8: "tag", 250: func(): st.f.ally.t = .1}},
		{"name": "duff_hit", "ticks": 90, "set": func(): swing(.4)},
		{"name": "duff_ko", "ticks": 150, "set": func(): swing(.4); st.f.duff.hp = 3.0},
		{"name": "win", "ticks": 150, "set": func(): st.f.foes[0].hp = 3.0, "do": {10: "light"}},
		{"name": "foe_swing_miss", "ticks": 110, "at": 2.6, "set": func(): swing(.62)},
		{"name": "one_two", "ticks": 130, "set": func(): swing(.62); st.f.foes[0]["again"] = true; st.f.duff.iframe = 9.0},
		{"name": "fake", "ticks": 120, "set": func(): swing(.62); st.f.foes[0]["fakes"] = true; st.f.duff.iframe = 9.0},
		{"name": "guard", "ticks": 120, "at": 2.6, "set": func(): st.f.foes[0].merge({"state": "guard", "t": 1.1, "speed": 2.0}, true), "do": {80: "light"}},
		{"name": "guard_break", "ticks": 110, "set": func(): st.f.foes[0].merge({"state": "guard", "t": 2.0}, true), "do": {20: "light", 45: "heavy"}},
		{"name": "duck", "ticks": 80, "do": {8: func(): st.f.foes[0]["ducked"] = Tune.DUCK_TIME; st._on_event("ducked:0"), 5: "heavy"}},
		{"name": "circle", "ticks": 150, "foes": 3, "at": 3.0, "set": func(): roam()},
		{"name": "come_in", "ticks": 120, "at": 5.0, "set": func(): roam(); st.f.foes[0].cool = 0.0},
		{"name": "knockdown_getup", "ticks": 170, "do": {10: "heavy"}, "hp": 300.0},
		{"name": "boss", "ticks": 200, "enc": "boss", "set": func(): swing(.62), "do": {70: "light", 100: "heavy"}},
		{"name": "talk", "ticks": 150, "enc": "talk", "do": {10: "light", 80: "light"}},
	]
	for w in Tune.WEAPONS:
		all.append({"name": w, "ticks": 130, "do": {4: func(): arm(w), 20: "light", 60: "heavy"}})
	return all

func arm(kind: String, held := true) -> void:
	if held:
		st.f.duff.weapon = {"kind": kind, "name": Tune.WEAPONS[kind].name, "uses": 3}
	elif not st.f.weapons.is_empty():
		st.f.weapons[0].pos = st.f.duff.pos + Vector2(.7, .3)
		st.weapon_nodes[0].position = Vector3(st.f.weapons[0].pos.x, .04, st.f.weapons[0].pos.y)

func swing(wind: float) -> void:
	st.f.foes[0].merge({"state": "windup", "t": wind, "wind": wind, "again": false, "fakes": false, "on_ward": false}, true)

func roam() -> void:
	for fo in st.f.foes:
		fo.merge({"speed": 2.0, "strafe": 1.0 if fo.pos.y < 0 else -1.0}, true)

func film(m: Dictionary) -> void:
	name_ = m.name
	seed(11)
	Game.new_game()
	Game.debug_jump(12)
	Game.run_seed = 11
	Game.moves = m.get("moves", [])
	var kind: String = m.get("enc", "")
	Game.bond = 20 if kind == "madison" else 0
	var enc := "bus_stop"
	st = load("res://scenes/street.gd").new()
	if kind == "madison":
		enc = "porch_pirate"
	elif kind == "boss":
		enc = m.get("where", "coupon_queen")
	st.data = {"enc": enc, "kind": "talk" if kind == "talk" else ""}
	st.main = self
	add_child(st)
	st.set_process(false)
	for c in st.ui.get_children():
		if c != st.bars: c.hide()
	st.started = true
	st.bot_driven = true
	var f: FightRules = st.f
	f.duff.pos = Vector2(-.6, 0)
	f.duff.face = Vector2(1, 0)
	var keep: int = m.get("foes", 1)
	var at: float = m.get("at", 1.15)
	for i in f.foes.size():
		var spot := [Vector2(at, 0), Vector2(at * .6, 1.0 if at < 2 else 2.4), Vector2(-at * .8, -.8 if at < 2 else -2.0)]
		f.foes[i].merge({"cool": 99.0, "speed": 0.0, "state": "circle", "hp": m.get("hp", 60.0), "pos": f.duff.pos + (spot[i] if i < keep and i < 3 else Vector2(30 + i, 0))}, true)
		if i >= keep:
			f.foes[i].state = "ko"
			st.foe_actors[i].hide()
			st.foe_actors[i].position = Vector3(40, 0, 0)
	st._sync(0.0)
	for i in f.foes.size():
		st.reactions.slide[i] = Vector3.ZERO
		st.reactions.was[i] = f.foes[i].pos
		if "stood" in st: st.stood[i] = Vector3(f.foes[i].pos.x, 0, f.foes[i].pos.y)
	for i in 12: await get_tree().process_frame
	if m.has("set"): m.set.call()
	var rows := []
	var from := frame
	for t in m.get("ticks", 60):
		var act = m.get("do", {}).get(t)
		if act is String: st.press(act)
		elif act is Callable: act.call()
		st.bot_move = m.stick.call(t) if m.has("stick") else Vector2.ZERO
		var had: Array = f.foes.map(func(x): return x.hp)
		var mine: float = f.duff.hp
		st._process(TICK * Engine.time_scale)
		if close:
			var d: Vector3 = st.duff.position
			var c: Vector3 = d.lerp(st.foe_actors[0].position, .5) if keep > 0 else d
			st.cam.position = c + Vector3(0, 2.6, 4.7)
			st.cam.look_at(c + Vector3(0, .9, 0))
		await RenderingServer.frame_post_draw
		var row := {"t": t, "duff": where(st.duff), "foe": where(st.foe_actors[0]), "clip": st.duff.current, "foe_clip": st.foe_actors[0].current, "state": f.duff.state, "foe_state": f.foes[0].state,
			"hit": f.foes[0].hp < had[0], "hurt": f.duff.hp < mine}
		if is_instance_valid(st.madison) and st.madison.visible: row["madison"] = where(st.madison); row["madison_clip"] = st.madison.current
		rows.append(row)
	log_[name_] = {"from": from, "to": frame, "rows": rows}
	print("MOVE ", name_, " ", from, " ", frame)
	Engine.time_scale = 1.0
	st.queue_free()
	await get_tree().process_frame

func _process(_dt: float) -> void:
	frame += 1

func where(a: Node3D) -> Dictionary:
	var sk: Skeleton3D = a.skeleton
	var o := {"at": [a.position.x, a.position.z, a.rotation.y]}
	for b in PARTS:
		var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b)).origin
		o[b] = [snappedf(p.x, .001), snappedf(p.y, .001), snappedf(p.z, .001)]
	return o

func advance() -> void: pass
func goto(_a, _b = null) -> void: pass
var current = null
