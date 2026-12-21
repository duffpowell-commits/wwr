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
const FOOD := "res://models/props/kenney/food/"  ## Kenney: the knife block (KayKit has none)
## KayKit counters are 2 x 1 x 2 units on a 2-unit grid. Uniform 0.9 would make each counter 1.8 m
## wide and the two PLATE stations (1.6 m apart) would overlap, so counters and the stove keep the
## old 1.0 x 0.9 x 1.0 m footprint: half width and depth, 0.9 height.
const COUNTER := Vector3(.5, .9, .5)
const WRR_ATLAS := {"@atlas": {}}
const FoodLook = preload("res://scripts/food_look.gd")  ## W5 food: a model (and tint) per cook state
const KayKitLook = preload("res://scripts/kaykit_look.gd")
const STATION_NAMES := {"crate_bun": "BUNS", "crate_patty": "PATTIES", "crate_fries": "FRIES", "crate_lettuce": "LETTUCE",
	"grill": "GRILL", "fryer": "FRYER", "board": "CHOP", "trash": "TRASH", "plate_a": "PLATE", "plate_b": "PLATE", "pass": "PASS"}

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
var station_nodes := {}   ## id -> {"root", "item_key", "item", "bar_bg", "bar"}
var ring: MeshInstance3D
var fry_spot := Vector3.ZERO  ## where fries cook: the fryer model's own marker, in its lowered basket
var bot_move := Vector2.ZERO
var bot_driven := false   ## autoplay: the bot drives instead of the thumb
var _rail_key := ""

func _ready() -> void:
	k = KitchenRules.new(Game.day * 7919 + 3 + Game.run_seed)
	var t := Game.today()
	k.patience_mult = Family.mod(t, "patience", 1.0)
	k.every_mult = Family.mod(t, "every", 1.0)
	if data.get("mode", "") == "cookoff":
		k.length = Tune.COOKOFF_SECONDS
	Look.world(self, Color(.1, .09, .12), Color(.8, .76, .78), .6)
	Look.sun(self, -62, -18, Color(1, .96, .9), 1.05)
	Look.lamp(self, Vector3(0, 3.2, 0), Color(1, .85, .6), 1.0, 9.0)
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
	Game.music("mus_edm_kitchen")
	if data.get("mode", "") == "cookoff":
		Ui.card(ui, "THE COOK-OFF", "VIC VARGAS: Same tickets, same clock, the neighborhood judges. Loser eats it.%s" % (
			"\n\nYou've got Grandma's recipe card in your pocket." if Game.flags.has("grandmas_recipe") else ""),
			[["START SHIFT", _start, Ui.RED]], Ui.RED)
	else:
		Ui.card(ui, "THE NINTH ROUND", Game.line("sonny_intro") + "\n\nWalk to a station and tap USE. Build the plate the ticket wants, then serve it at the PASS.",
			[["START SHIFT", _start, Ui.RED]], Ui.RED)

func _start() -> void:
	started = true
	Game.sfx("tele")
	Game.note("Shift starts (%d s)." % int(k.length))

# ---------------------------------------------------------------- set
func _build_set() -> void:
	Look.box(self, Vector3(11, .2, 8.4), Vector3(0, -.1, 0), Color(.86, .86, .82), false)
	for x in range(-5, 6):  # checker tiles
		for z in range(-4, 5):
			if (x + z) % 2 == 0:
				Look.box(self, Vector3(1, .01, 1), Vector3(x, .005, z), Color(.2, .2, .22), false)
	Look.box(self, Vector3(11, 3, .2), Vector3(0, 1.5, -4.2), Color(.7, .2, .18))
	Look.box(self, Vector3(.2, 3, 8.4), Vector3(-5.4, 1.5, 0), Color(.62, .18, .16))
	Look.box(self, Vector3(.2, 3, 8.4), Vector3(5.4, 1.5, 0), Color(.62, .18, .16))
	# ring ropes on the back wall: The Ninth Round used to be a boxing gym
	for i in 3:
		var rope := Look.cyl(self, .04, 10.6, Vector3(0, 1.6 + i * .35, -4.05), [Ui.RED, Color.WHITE, Ui.TEAL][i], false)
		rope.rotation_degrees.z = 90
	var sign_lbl := Look.label(self, "THE NINTH ROUND", Vector3(0, 2.7, -4.0), 90, Ui.YELLOW)
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	# W10 fridge and a W2 bar against the back wall, clear of the stations and Sonny's spot
	Look.model(self, KK + "fridge_A.gltf", Vector3(2.75, 0, -3.35), 0, .7, WRR_ATLAS, 2.0, true)
	Look.model(self, KK + "kitchencounter_straight_B.gltf", Vector3(-4.6, 0, -3.65), 0, COUNTER, WRR_ATLAS, 2.0, true)
	var meal: Array = FoodLook.MODEL["dinner"]  # staff meal on the bar
	Look.model(self, meal[0], Vector3(-4.6, .9, -3.7), 0, meal[1], FoodLook.palette("dinner"), 1.6, true)
	Look.model(self, KK + "extractorhood.gltf", Vector3(-4.6, .75, -3.7), 0, .5, WRR_ATLAS, 2.0, true)  # W2 hood: its mesh starts 1 m up, so it hangs at 1.75 m
	for id in k.stations:
		var s: Dictionary = k.stations[id]
		var root := Node3D.new()
		root.position = Vector3(s.pos.x, 0, s.pos.y)
		add_child(root)
		var h := .9
		match s.kind:
			"grill":  # W1 stove
				Look.model(root, KK + "stove_single.gltf", Vector3.ZERO, 0, COUNTER, WRR_ATLAS, 2.0, true)
			"fryer":  # W2 fryer: made for this station, so no squash; baskets are its own nodes
				var fryer := Look.model(root, FRYER, Vector3.ZERO, 0, 1.0, {}, 1.3)  # thinner ink: 2 px swallows the basket wire at 390 px
				fry_spot = (fryer.find_child("fry_spot", true, false) as Node3D).position
			"crate", "trash":
				Look.box(root, Vector3(1.15, h, 1.0), Vector3(0, h / 2, 0), STATION_COLORS[s.kind])
			_:  # W2 counter: same 0.9 m counter as before, its body in the station's old colour
				Look.model(root, KK + "kitchencounter_straight_A.gltf", Vector3.ZERO, 0, COUNTER,
					{"@atlas": {KayKitLook.BODY: STATION_COLORS[s.kind]}}, 2.0, true)
		match s.kind:
			"board":
				Look.model(root, KK + "cuttingboard.gltf", Vector3(0, h, 0), 0, .5, WRR_ATLAS, 1.6, true)
				# W9 KayKit knife lying on the board; the knife block stays Kenney's (KayKit has none)
				var knife := Look.model(root, KK + "knife.gltf", Vector3(.05, h + .1, .05), 80, .3, WRR_ATLAS, 1.6, true)
				knife.rotation_degrees.x = -90
				Look.model(root, FOOD + "knife-block.glb", Vector3(-.3, h, -.32), 20, .4, {}, 1.6, true)
			"trash":
				Look.cyl(root, .4, .3, Vector3(0, h + .15, 0), Color(.25, .42, .3))
			"pass":
				Look.box(root, Vector3(1.1, .05, .9), Vector3(0, h + .03, 0), Color(.98, .98, .95), false)
				Look.ball(root, .1, Vector3(.35, h + .12, .25), Color(.95, .8, .2))  # the bell
			"crate":
				var demo := _item(s.gives)
				demo.position = Vector3(0, h + .05, 0)
				root.add_child(demo)
		var name_lbl := Look.label(root, STATION_NAMES[id], Vector3(0, h + .75, 0), 56, Color.WHITE)
		name_lbl.name = "Name"
		var bg := Look.box(root, Vector3(.9, .08, .02), Vector3(0, h + 1.1, 0), Color(.1, .1, .1), false)
		var bar := Look.box(root, Vector3(.86, .06, .03), Vector3(0, h + 1.1, .01), Ui.GREEN, false)
		bg.visible = false
		bar.visible = false
		station_nodes[id] = {"root": root, "item_key": "", "item": null, "bar_bg": bg, "bar": bar}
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
		var proto := Node3D.new()
		var m: Array = FoodLook.MODEL[id]
		Look.model(proto, m[0], Vector3(0, m[2], 0), 0, m[1], FoodLook.palette(id), 1.6, true)
		_food_cache[id] = proto
	return (_food_cache[id] as Node3D).duplicate()

func _exit_tree() -> void:
	for proto in _food_cache.values():
		(proto as Node).free()
	_food_cache.clear()

## A food item (or a plate of them) as cel-shaded primitives and W5 models.
func _item(key: String, plate: Array = []) -> Node3D:
	var n := Node3D.new()
	match key:
		"bun":
			var b := Look.ball(n, .18, Vector3(0, .1, 0), Color(.9, .62, .3))
			b.scale = Vector3(1, .5, 1)
		"patty_raw", "patty", "patty_burnt":
			n.add_child(_food(key))
		"fries_raw", "fries", "fries_burnt":
			n.add_child(_food(key))
		"lettuce_raw":
			Look.ball(n, .17, Vector3(0, .15, 0), Color(.45, .85, .35))
		"lettuce":
			for i in 4:
				Look.box(n, Vector3(.1, .03, .1), Vector3(-.1 + (i % 2) * .2, .03, -.08 + (i / 2) * .16), Color(.45, .85, .35), false)
		"plate":
			Look.cyl(n, .3, .04, Vector3(0, .02, 0), Color(.98, .98, .98))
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

func _process(dt: float) -> void:
	if not is_instance_valid(duff):
		return
	var move: Vector2 = bot_move if bot_driven else stick.value
	if started and not finished:
		k.step(dt, move)
		if Input.is_action_just_pressed("use"):
			press_use()
		for e in k.take_events():
			_on_event(e)
		if k.done():
			_finish()
	duff.position = Vector3(k.chef.x, 0, k.chef.y)
	duff.turn_to(atan2(-k.facing.x, -k.facing.y))
	var moving := started and not finished and move.length() > .05
	duff.move_at(move.limit_length(1.0).length() * Tune.CHEF_SPEED if moving else 0.0)
	_sync_held()
	_sync_stations()
	_refresh_rail()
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
				sn.root.add_child(sn.item)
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
				"\nGrandma's recipe bumps you a grade." if Game.flags.has("grandmas_recipe") else ""],
				[["CONTINUE", func(): main.advance(), Ui.TEAL]], Ui.PLUM)
		return
	var p := Game.get_paid(g, Economy.time_bonus(secs))
	var body := "%s\n\nServed %d · Walked out %d · Burnt %d%s\n\n%s%s" % [Game.line("grade/" + g),
		k.served, k.missed, k.burnt, ("\n" + early) if early != "" else "", Economy.pay_line(p),
		"\nTime bonus goes straight into Octavia's jar." if p.bonus > 0 else ""]
	await get_tree().create_timer(.8).timeout
	if not is_inside_tree():
		return
	Ui.card(ui, "GRADE  " + g, body, [["CLOCK OUT", _clock_out, Ui.TEAL]], Ui.GREEN.darkened(.2) if g.begins_with("A") else Ui.RED)

func _clock_out() -> void:
	main.after_shift()
