extends Node3D
## The shift at The Ninth Round: Sonny Dutton's boxing-gym-turned-restaurant. Draws KitchenRules,
## feeds it the stick and the USE button, and pays Duff by the grade at the end.

const RigActor = preload("res://rig_actor.gd")
const Stick = preload("res://scripts/stick.gd")
const Pad = preload("res://scripts/pad_button.gd")
const STATION_COLORS := {"crate": Color(.55, .38, .25), "grill": Color(.25, .25, .28),
	"board": Color(.82, .62, .4), "trash": Color(.3, .5, .35), "plate": Color(.92, .9, .86), "pass": Color(.95, .75, .2)}
const KK := "res://models/props/kaykit/"  ## KayKit Restaurant Bits (Duff's pick, Dec 21)
const FRYER := "res://models/props/wrr/fryer.glb"  ## studio-made twin-basket fryer (tools/build_fryer.py)
const STOVE := "res://models/props/wrr/stove.glb"      ## same shape kit as the fryer (tools/build_kitchen_set.py)
const COUNTER_WRR := "res://models/props/wrr/counter.glb"
const StudioLook = preload("res://scripts/studio_look.gd")
const SET_INK := 1.3  ## one ink weight for the studio set
const FOOD := "res://models/props/kenney/food/"  ## Kenney: the knife block (KayKit has none)
## KayKit counters are 2 x 1 x 2 units on a 2-unit grid. Uniform 0.9 would make each counter 1.8 m
## wide and the two PLATE stations (1.6 m apart) would overlap, so counters and the stove keep the
## old 1.0 x 0.9 x 1.0 m footprint: half width and depth, 0.9 height.
const COUNTER := Vector3(.5, .9, .5)
const WRR_ATLAS := {"@atlas": {}}
const FoodLook = preload("res://scripts/food_look.gd")  ## W5 food: a model (and tint) per cook state
const KayKitLook = preload("res://scripts/kaykit_look.gd")
const BIN_COLORS := {"crate_bun": Color(.98, .74, .38), "crate_patty": Color(.86, .34, .28), "crate_fries": Color(1.0, .82, .30), "crate_lettuce": Color(.48, .72, .36)}
const STATION_NAMES := {"crate_bun": "BUNS", "crate_patty": "PATTIES", "crate_fries": "FRIES", "crate_lettuce": "LETTUCE",
	"grill": "GRILL", "fryer": "FRYER", "board": "CHOP", "trash": "TRASH", "plate_a": "PLATE", "plate_b": "PLATE", "pass": "PASS"}

const NAME_FADE := .18  ## seconds for a station name to come up

var main: Node
var data := {}
var k: KitchenRules
var duff: Node3D
var cam: Camera3D
var ui: Control
var stick
var use_btn
var rail: HBoxContainer
var clock: Label
var score_lbl: Label
var started := false
var finished := false
var held_node: Node3D
var held_key := ""
var station_nodes := {}   ## id -> {"root", "body" (turned to face him), "item_key", "item", "bar_bg", "bar", "name"}
var ring: MeshInstance3D
var fry_spot := Vector3.ZERO  ## where fries cook: the fryer model's own marker, in its lowered basket
var bot_move := Vector2.ZERO
var bot_driven := false   ## autoplay: the bot drives instead of the thumb
var bot := Callable()  ## autoplay: asked for its next move 60 times a game second, so a slow test machine plays the same shift
var _bot_cool := 0.0
var _rail_key := ""
var first := false  ## the first shift ever
var coach: KitchenCoach  ## first shift ever: points at the next station until the player has the loop
var mark: Node3D
var hint_lbl: Label

func _ready() -> void:
	k = KitchenRules.new(Game.day * 7919 + 3 + Game.run_seed)
	k.ramp = Tune.shift_ramp(Game.day)
	var t := Game.today()
	k.patience_mult = Family.mod(t, "patience", 1.0) * Buffs.total(Game.buffs, Game.day).patience * (1.0 + Tune.EASE_PATIENCE * mini(Game.bad_shifts, 3))
	k.every_mult = Family.mod(t, "every", 1.0)
	if data.get("mode", "") == "cookoff":
		k.length = Tune.COOKOFF_SECONDS
	Look.world(self, Color(.1, .09, .12), Color(.8, .76, .78), .6)
	Look.sun(self, -62, -18, Color(1, .96, .9), 1.05)
	Look.lamp(self, Vector3(0, 3.2, 0), Color(1, .85, .6), 1.0, 9.0)
	first = Game.day == 1 and int(Game.meta.get("finished", 0)) == 0 and data.get("mode", "") != "cookoff"
	_build_set()
	duff = Art.actor(self, "duff")
	var sonny := Art.actor(self, "sonny")
	sonny.position = Vector3(4.6, 0, -3.5)
	sonny.face(atan2(.6, -1.0))
	cam = Camera3D.new()
	cam.fov = 44
	cam.position = Vector3(0, 8.6, 8.0)
	add_child(cam)
	cam.look_at(Vector3(0, 0, -.2))
	_build_ui()
	if first:
		coach = KitchenCoach.new()
		mark = load("res://scripts/coach_mark.gd").new()
		add_child(mark)
		hint_lbl = Ui.label(ui, "", 28, Ui.YELLOW, 10)
		hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Game.music("mus_edm_kitchen")
	var on := Buffs.summary(Game.buffs, Game.day, Buffs.SHIFT)
	if data.get("mode", "") == "cookoff":
		Ui.card(ui, "THE COOK-OFF", "VIC VARGAS: Same tickets, same clock. Just like the old days, except now everybody's watching me win.%s" % (
			"\n\nYou've got Grandma's recipe card in your pocket." if Game.flags.has("grandmas_recipe") else ""),
			[["START COOKING", _start, Ui.RED]], Ui.RED)
	else:
		Ui.card(ui, "THE NINTH ROUND", Game.line("sonny_intro") + "\n\nWalk to a station and tap USE. Build the plate the ticket wants, then serve it at the PASS." + ("" if on == "" else "\n\n" + on),
			[["START SHIFT", _start, Ui.RED]], Ui.RED)

func _start() -> void:
	started = true
	Game.sfx("tele")
	Game.note("Shift starts (%d s)." % int(k.length))

# ---------------------------------------------------------------- set
func _build_set() -> void:
	Rooms.kitchen(self)
	var meal: Array = FoodLook.MODEL["dinner"]  # staff meal on the bar
	Look.model(self, meal[0], Vector3(-4.35, .93, -3.6), 0, meal[1], FoodLook.palette("dinner"), 1.6, true)
	for id in k.stations:
		var s: Dictionary = k.stations[id]
		var root := Node3D.new()
		root.position = Vector3(s.pos.x, 0, s.pos.y)
		add_child(root)
		var front := k.front(id)
		var body := Node3D.new()  # everything solid turns to face the spot he works from; the name and bar stay facing us
		body.name = "Body"
		body.rotation.y = atan2(front.x, front.y)
		root.add_child(body)
		var h := .9
		match s.kind:
			"grill":  # W1 stove
				Look.model(body, STOVE, Vector3.ZERO, 0, 1.0, {}, SET_INK)
			"fryer":  # W2 fryer: made for this station, so no squash; baskets are its own nodes
				var fryer := Look.model(body, FRYER, Vector3.ZERO, 0, 1.0, {}, SET_INK)  # thinner ink: 2 px swallows the basket wire at 390 px
				fry_spot = (fryer.find_child("fry_spot", true, false) as Node3D).position
			"crate":
				Rooms.bin(body, BIN_COLORS.get(id, Ui.TEAL))
			"trash":
				Rooms.trash(body)
			_:  # W2 counter: same 0.9 m counter as before, its body in the station's old colour
				Look.model(body, COUNTER_WRR, Vector3.ZERO, 0, 1.0, {"@body": StudioLook.STATION[s.kind]}, SET_INK)
				Rooms.counter_panels(body, StudioLook.STATION[s.kind] * 1.7)
		match s.kind:
			"board":
				Look.model(body, KK + "cuttingboard.gltf", Vector3(0, h, 0), 0, .5, WRR_ATLAS, 1.6, true)
				# W9 KayKit knife lying on the board; the knife block stays Kenney's (KayKit has none)
				var knife := Look.model(body, KK + "knife.gltf", Vector3(.05, h + .1, .05), 80, .3, WRR_ATLAS, 1.6, true)
				knife.rotation_degrees.x = -90
				Look.model(body, FOOD + "knife-block.glb", Vector3(-.3, h, -.32), 20, .4, {}, 1.6, true)
			"pass":
				Rooms.pass_top(body, h)
			"crate":
				var demo := _item(s.gives)
				demo.position = Vector3(0, h + .05, 0)
				body.add_child(demo)
		var name_lbl := Look.label(root, STATION_NAMES[id], Vector3(0, h + .75, 0), 46 if s.kind == "crate" and first else 56, Color.WHITE)  # all four bins named at once: they stand close together
		name_lbl.name = "Name"
		name_lbl.visible = first  # later shifts bring names up one by one
		if not first:
			name_lbl.modulate.a = 0.0
			name_lbl.outline_modulate.a = 0.0
		var bg := Look.box(root, Vector3(.9, .08, .02), Vector3(0, h + 1.1, 0), Color(.1, .1, .1), false)
		var bar := Look.box(root, Vector3(.86, .06, .03), Vector3(0, h + 1.1, .01), Ui.GREEN, false)
		bg.visible = false
		bar.visible = false
		station_nodes[id] = {"root": root, "body": body, "item_key": "", "item": null, "bar_bg": bg, "bar": bar, "name": name_lbl}
	var torus := TorusMesh.new()
	torus.inner_radius = .55
	torus.outer_radius = .68
	ring = Look.mesh(self, torus, Vector3.ZERO, Ui.YELLOW, false, false)
	ring.visible = false

## W5 food models are built once per state and copied after that (copies share meshes and
## materials), so an item changing hands never stalls a frame.
var _food_cache := {}

func _food(id: String) -> Node3D:
	if not _food_cache.has(id):
		var proto: Node3D
		if FoodLook.MODEL.has(id):
			proto = Node3D.new()
			var m: Array = FoodLook.MODEL[id]
			Look.model(proto, m[0], Vector3(0, m[2], 0), 0, m[1], FoodLook.palette(id), 1.6, true)
		else:  # plate, bun, lettuce: the studio's own shapes
			proto = PropShapes.food(id)
		_food_cache[id] = proto
	return (_food_cache[id] as Node3D).duplicate()

func _exit_tree() -> void:
	for proto in _food_cache.values():
		(proto as Node).free()
	_food_cache.clear()

## A food item (or a plate of them) as cel-shaded models.
func _item(key: String, plate: Array = []) -> Node3D:
	var n := Node3D.new()
	match key:
		"patty_raw", "patty", "patty_burnt", "bun", "lettuce_raw", "lettuce":
			n.add_child(_food(key))
		"fries_raw", "fries", "fries_burnt":
			n.add_child(_food(key))
		"plate":
			n.add_child(_food("plate"))
			if plate.has("bun") and plate.has("patty") and plate.has("lettuce"):  # W5 burger once it's built
				n.add_child(_food("burger"))
				if plate.has("fries"):
					var fr := _item("fries")
					fr.position = Vector3(.2, .05, 0)
					n.add_child(fr)
				return n
			var y := .05
			for p in ["bun", "patty", "lettuce", "fries"]:
				if plate.has(p):
					var sub := _item(p)
					sub.position = Vector3(.12 if p == "fries" else 0, y, 0)
					if p != "fries":
						y += .07
					n.add_child(sub)
	return n

func can_pause() -> bool:
	return started and not finished

func quit_note() -> String:
	return Quests.QUIT_NOTE if data.get("mode", "") == "cookoff" else "Quit, and CONTINUE starts this shift over."

# ---------------------------------------------------------------- HUD
func _build_ui() -> void:
	ui = Ui.layer(self)
	rail = HBoxContainer.new()
	rail.position = Vector2(12, 8)
	rail.add_theme_constant_override("separation", 8)
	ui.add_child(rail)
	clock = Ui.label(ui, "0:00", 34, Color.WHITE, 9)
	clock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	score_lbl = Ui.label(ui, "SERVED 0   WALKED 0", 22, Ui.YELLOW, 7)
	score_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	score_lbl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	score_lbl.offset_top = 58
	stick = Stick.new()
	ui.add_child(stick)
	use_btn = Pad.new()
	use_btn.setup("USE", Ui.YELLOW, 80)
	use_btn.dock = Vector2(122, 122)
	ui.add_child(use_btn)
	use_btn.pressed.connect(press_use)

func _ticket_card(tk: Dictionary) -> Control:
	var p := PanelContainer.new()
	var urgent: bool = tk.age / tk.patience > .7
	p.add_theme_stylebox_override("panel", Ui.box_style(Color(1, .85, .85) if urgent else Ui.PAPER, 4, 8, 4))
	p.custom_minimum_size = Vector2(150, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var dish: Dictionary = KitchenRules.MENU[tk.dish]
	var n := Ui.label(v, dish.name.to_upper(), 17, Ui.INK, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var parts := Ui.label(v, " + ".join(dish.needs.map(func(x): return x.to_upper())), 14, Ui.RED.darkened(.2), 0)
	parts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(130, 10)
	bar.max_value = 1.0
	bar.value = 1.0 - tk.age / tk.patience
	var fill := StyleBoxFlat.new()
	fill.bg_color = Ui.RED if urgent else Ui.GREEN
	bar.add_theme_stylebox_override("fill", fill)
	v.add_child(bar)
	return p

func _refresh_rail() -> void:
	var key := ""
	for tk in k.tickets:
		key += "%d:%d," % [tk.id, int(tk.age / tk.patience * 20)]
	if key == _rail_key:
		return
	_rail_key = key
	for c in rail.get_children():
		c.queue_free()
	for tk in k.tickets:
		rail.add_child(_ticket_card(tk))

# ---------------------------------------------------------------- play
func press_use() -> void:
	if not started or finished:
		return
	var r := k.interact()
	if r == "":
		return
	if r.begins_with("chop"):
		Game.sfx("hit", 1.6)
	elif r.begins_with("served"):
		Game.sfx("cash")
	elif r == "wrong":
		Game.sfx("hurt")
	else:
		Game.sfx("pickup", 1.2)

func _bot_steps(dt: float) -> void:
	while dt > 0 and not k.done():
		var h := minf(dt, 1.0 / 60)
		dt -= h
		var inp: Dictionary = bot.call(k)
		bot_move = inp.move
		k.step(h, inp.move)
		_bot_cool -= h
		if inp.use and _bot_cool <= 0:
			_bot_cool = .12
			press_use()

func _process(dt: float) -> void:
	if not is_instance_valid(duff):
		return
	var move: Vector2 = bot_move if bot_driven else stick.value
	if started and not finished:
		if bot.is_valid():
			_bot_steps(dt)
			move = bot_move
		else:
			k.step(dt, move)
		if Input.is_action_just_pressed("use"):
			press_use()
		for e in k.take_events():
			if coach:
				coach.saw(e)
			_on_event(e)
		if k.done():
			_finish()
	duff.position = Vector3(k.chef.x, 0, k.chef.y)
	duff.turn_to(atan2(-k.facing.x, -k.facing.y))
	var moving := started and not finished and move.length() > .05
	var over := started and not finished and k.stepping_over()
	duff.move_at(move.limit_length(1.0).length() * Tune.CHEF_SPEED if moving else Tune.CHEF_SPEED if over else 0.0)
	_sync_held()
	_sync_stations()
	_sync_names(dt)
	_refresh_rail()
	_coach()
	var left := k.time_left_at_end if k.ended_early else maxf(0, k.length - k.time)
	clock.text = "%d:%02d" % [int(left) / 60, int(left) % 60]
	score_lbl.text = "SERVED %d   WALKED %d" % [k.served, k.missed]
	var near := k.nearest_station()
	var h := k.hint()
	use_btn.set_label(h.replace(" ", "\n") if h.length() > 6 else (h if h != "" else "USE"))
	use_btn.set_enabled(h != "")
	ring.visible = near != ""
	if near != "":
		var p: Vector2 = k._reach_point(k.stations[near].pos)
		ring.position = Vector3(p.x, .03, p.y)

func _coach() -> void:
	if coach == null:
		return
	var p := coach.point(k) if started and not finished else {}
	mark.visible = not p.is_empty()
	hint_lbl.text = p.get("text", "")
	if p.is_empty():
		return
	var at: Vector2 = k.stations[p.station].pos
	mark.point(Vector3(at.x, 1.95, at.y), k._reach_point(at), "")  # the words sit at the bottom, clear of the station names
	hint_lbl.size = Vector2(ui.size.x, 34)
	hint_lbl.position = Vector2(0, ui.size.y - 44)

func _on_event(e: String) -> void:
	var kind := e.get_slice(":", 0)
	match kind:
		"served":
			Ui.toast(ui, Game.line("sonny/served"), Ui.GREEN.lightened(.3), 1.2, .32)
		"missed":
			Ui.toast(ui, Game.line("sonny/missed"), Ui.RED.lightened(.2), 1.6, .32)
			Game.sfx("hurt", .8)
		"burnt":
			Ui.toast(ui, Game.line("sonny/burnt"), Ui.RED.lightened(.2), 1.6, .32)
			Game.sfx("bonk")
		"wrong":
			Ui.toast(ui, Game.line("sonny/wrong"), Ui.YELLOW, 1.2, .32)
		"ticket":
			Game.sfx("tele", 1.4)
		"squeeze":
			Ui.toast(ui, "WATCH THE RAIL. HERE COMES THE RUSH.", Ui.RED.lightened(.2), 1.6, .32)
			Game.sfx("tele", .9)
		"cooked":
			Game.sfx("pickup", 1.6)
		"all_served":
			Game.sfx("win")

func _sync_held() -> void:
	var key := k.held + ("|" + ",".join(k.held_plate) if k.held == "plate" else "")
	if key != held_key:
		held_key = key
		if held_node:
			held_node.queue_free()
			held_node = null
		if k.held != "":
			held_node = _item(k.held, k.held_plate)
			add_child(held_node)
	if held_node:
		var f := Vector3(k.facing.x, 0, k.facing.y) * .45
		held_node.position = duff.position + f + Vector3(0, 1.05, 0)

## First shift: every station wears its name. After that only the ones that matter right now. They fade in and leave at
## once, so what's on screen is never more than what was asked for.
func _sync_names(dt: float) -> void:
	var want: Array = k.stations.keys() if coach else (KitchenCoach.names(k) if started and not finished else [])
	for id in station_nodes:
		var l: Label3D = station_nodes[id].name
		var a := move_toward(l.modulate.a, 1.0, dt / NAME_FADE) if id in want else 0.0
		l.modulate.a = a
		l.outline_modulate.a = a
		l.visible = a > 0

func _sync_stations() -> void:
	for id in k.stations:
		var s: Dictionary = k.stations[id]
		var sn: Dictionary = station_nodes[id]
		var key: String = s.item + "|" + ",".join(s.plate)
		if s.kind == "crate":
			continue
		if key != sn.item_key:
			sn.item_key = key
			if sn.item:
				sn.item.queue_free()
				sn.item = null
			var show := ""
			if s.kind == "plate" and not s.plate.is_empty():
				show = "plate"
			elif s.item != "":
				show = s.item
			if show != "" or s.kind == "plate":
				sn.item = _item(show if show != "" else "plate", s.plate)
				sn.item.position = Vector3(0, .95, 0) if s.kind != "fryer" else fry_spot
				sn.body.add_child(sn.item)
		var frac := -1.0
		var col := Ui.GREEN
		if s.kind == "grill" or s.kind == "fryer":
			var cook: float = Tune.GRILL_COOK if s.kind == "grill" else Tune.FRYER_COOK
			var burn: float = Tune.GRILL_BURN if s.kind == "grill" else Tune.FRYER_BURN
			if s.item.ends_with("_raw"):
				frac = s.t / cook
			elif s.item != "" and not s.item.ends_with("_burnt"):
				frac = 1.0 - (s.t - cook) / (burn - cook)
				col = Ui.YELLOW if frac > .4 else Ui.RED
		elif s.kind == "board" and s.item == "lettuce_raw":
			frac = s.chop
		sn.bar_bg.visible = frac >= 0
		sn.bar.visible = frac >= 0
		if frac >= 0:
			sn.bar.scale.x = clampf(frac, .02, 1.0)
			sn.bar.position.x = -.43 * (1.0 - clampf(frac, .02, 1.0))
			(sn.bar.material_override as ShaderMaterial).set_shader_parameter("albedo", col)

func _finish() -> void:
	finished = true
	var g := k.grade()
	Game.sfx("win" if g in ["A+", "A", "B"] else "sting_ko")
	var secs := k.time_bonus_seconds()
	var early := "Everyone served with %d:%02d on the clock." % [secs / 60, secs % 60] if k.ended_early else ""
	Game.note("Shift over: served %d, walked %d, burnt %d, grade %s.%s" % [k.served, k.missed, k.burnt, g,
		(" " + early) if early != "" else ""])
	if data.get("mode", "") == "cookoff":
		var judged := Economy.bump_grade(g, Game.flags.has("grandmas_recipe"))
		Game.last_cook_grade = judged
		Game.note("Cook-off: grade %s (judged %s)." % [g, judged])
		await get_tree().create_timer(.8).timeout
		if is_inside_tree():
			Ui.card(ui, "JUDGES: " + judged, "Served %d · Walked %d · Burnt %d%s%s" % [k.served, k.missed, k.burnt,
				("\n" + early) if early != "" else "",
				"\nThe judges counted Grandma's recipe." if Game.flags.has("grandmas_recipe") else ""],
				[["CONTINUE", func(): main.advance(), Ui.TEAL]], Ui.PLUM)
		return
	var p := Game.get_paid(g, Economy.time_bonus(secs))
	var body := "%s\n\nServed %d · Walked %d · Burnt %d%s\n\n%s%s" % [Game.line("grade/" + g),
		k.served, k.missed, k.burnt, ("\n" + early) if early != "" else "", Economy.pay_line(p),
		"\nTime bonus goes straight into Octavia's jar." if p.bonus > 0 else ""]
	await get_tree().create_timer(.8).timeout
	await Kept.wait(self)
	if not is_inside_tree():
		return
	Ui.card(ui, "GRADE  " + g, body, [["CLOCK OUT", _clock_out, Ui.TEAL]], Ui.GREEN.darkened(.2) if g.begins_with("A") else Ui.RED)

func _clock_out() -> void:
	if Game.trying:
		main.goto("title")
		return
	main.after_shift()
