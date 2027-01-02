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

const INCIDENT_LABELS := {"staff_callout": "Staff callout", "catering_rush": "Catering rush"}
const INCIDENT_BRIEF := {
	"staff_callout": "One ticket at a time for the first 30 seconds. Optional goal: serve the opening ticket.",
	"catering_rush": "Look for catering fries during the rush. Optional goal: serve one catering ticket.",
}

const DUTY_LABELS := {"prep": "Prep", "grill": "Grill", "expo": "Expo", "closing": "Closing duty"}
const DUTY_BRIEF := {
	"prep": "Chop one head of lettuce at the board.",
	"grill": "Cook a patty and serve a burger that uses it.",
	"expo": "Serve two correct plates before their ticket bars turn red.",
	"closing": "Serve an order and finish with hands, board, pans and plates empty.",
}

const NAME_FADE := .18  ## seconds for a station name to come up

var main: Node
var data := {}
var k: KitchenRules
var duff: Node3D
var board_knife: Node3D
var chop_pose := BoardPose.new()
var cam: Camera3D
var ui: Control
var stick
var use_btn
var rail: Control
var clock: Label
var score_lbl: Label
var incident_lbl: Label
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
const REGULAR := Encounters.LIST.bus_stop.foes[0]
var regular: Node3D
var _rail_key := ""
var first := false  ## the first shift ever
var coach: KitchenCoach  ## First shift, with a second chance after a failed opener.
var mark: Node3D
var hint_lbl: Label
var feedback_label: Label
var pending_feedback: Array[Dictionary] = []

func _ready() -> void:
	k = KitchenRules.new(Game.day * 7919 + 3 + Game.run_seed)
	k.ramp = Tune.shift_ramp(Game.day)
	var t := Game.today()
	k.patience_mult = Family.mod(t, "patience", 1.0) * Buffs.total(Game.buffs, Game.day).patience * (1.0 + Tune.EASE_PATIENCE * mini(Game.bad_shifts, 3))
	k.every_mult = Family.mod(t, "every", 1.0)
	if data.get("mode", "") == "cookoff":
		k.length = Tune.COOKOFF_SECONDS
	else:
		k.incident = KitchenRules.scheduled_incident(Game.day, Game.run_seed)
		if KitchenRules.EQUIPMENT_POSITIONS.has(k.incident):
			k.equipment_reset = k.incident
		elif k.incident == "":
			k.duty = KitchenRules.scheduled_duty(Game.day, Game.run_seed)
			k.regular_scheduled = not Game.trying and Game.slot == "shift" \
				and KitchenRules.scheduled_regular(Game.day, Game.run_seed)
	Look.world(self, Color(.1, .09, .12), Color(.8, .76, .78), .6)
	Look.sun(self, -62, -18, Color(1, .96, .9), 1.05)
	Look.lamp(self, Vector3(0, 3.2, 0), Color(1, .85, .6), 1.0, 9.0)
	first = Game.day == 1 and int(Game.meta.get("finished", 0)) == 0 and data.get("mode", "") != "cookoff"
	_build_set()
	duff = Art.actor(self, "duff")
	chop_pose.bind(duff as RigActor, board_knife)
	var sonny := Art.actor(self, "sonny")
	sonny.position = Vector3(4.6, 0, -3.5)
	sonny.face(atan2(.6, -1.0))
	cam = Camera3D.new()
	cam.fov = 44
	cam.position = Vector3(0, 8.6, 8.0)
	add_child(cam)
	cam.look_at(Vector3(0, 0, -.2))
	_build_ui()
	var retry_help: bool = Game.day == 2 and Game.last_grade == "F" and int(Game.meta.get("finished", 0)) == 0 and data.get("mode", "") != "cookoff"
	if first or retry_help:
		coach = KitchenCoach.new()
	if coach != null or k.equipment_reset != "":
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
		var body := Game.line("sonny_intro") + "\n\n"
		var title := "THE NINTH ROUND"
		var quiet: bool = k.incident == "" and k.duty == "" and not k.regular_scheduled and not Game.trying
		var buttons := [["START SHIFT", _calls if quiet else _start, Ui.RED]]
		# When something's different today that's the card's news, in place of how a kitchen works.
		if k.equipment_reset != "":
			title = "EQUIPMENT CHECK"
			body += "Reset the %s before tickets start, or use the backup." % k.equipment_reset
			buttons.append(["USE BACKUP", _use_backup, Ui.TEAL])
		elif INCIDENT_BRIEF.has(k.incident):
			title = INCIDENT_LABELS[k.incident].to_upper()
			body += INCIDENT_BRIEF[k.incident]
		elif k.duty != "":
			title = DUTY_LABELS[k.duty].to_upper() + ("" if k.duty == "closing" else " DUTY")
			body += "Optional today. " + DUTY_BRIEF[k.duty]
			buttons = [["TAKE DUTY", _start, Ui.RED], ["NORMAL SHIFT", _start_standard, Ui.TEAL]]
		else:
			body += "Walk up and tap USE. Yellow grill, cyan fryer. Take food when READY. Build one plate per order. Plates can't combine. Pick up and serve at PASS."
		body += "" if on == "" else "\n\n" + on
		Ui.card(ui, title, body, buttons, Ui.RED)

var call_ := "usual"  ## what the shift lead called
var cook: Node3D       ## the new cook, when they're in

## A quiet shift: a shift lead sets the pace, a trainer places the new cook. Nobody else is asked anything.
func _calls() -> void:
	if Game.career_progress < Career.LEAD:
		_place_cook()
		return
	var buttons := []
	for id in ["slow", "usual", "pack"]:
		buttons.append([Career.CALLS[id].name, func():
			call_ = id
			k.every_mult *= Career.CALLS[id].every
			_place_cook(), [Ui.TEAL, Ui.YELLOW, Ui.RED][buttons.size()]])
	Ui.card(ui, "YOU RUN THE SHIFT", "\n".join(["slow", "usual", "pack"].map(func(id): return "%s: %s" % [Career.CALLS[id].name, Career.CALLS[id].text])), buttons, Ui.PLUM)

func _place_cook() -> void:
	if Game.career_progress < Career.TRAINER:
		_start()
		return
	var buttons := []
	for id in ["board", "pans", ""]:
		buttons.append([Career.HELP[id].name, func():
			_help(id)
			_start(), [Ui.TEAL, Ui.YELLOW, Ui.PLUM][buttons.size()]])
	var left: int = Tune.HELPER_TRAINED - Game.cook_trained
	var cost := "%d more shift%s and they're trained. Until then they cost you %d%% of your tips." % [left, "" if left == 1 else "s", roundi((1 - Tune.HELPER_CUT) * 100)] \
		if left > 0 else "They're trained now, so they don't cost you any tips."
	Ui.card(ui, "THE NEW COOK", "\n".join(["board", "pans", ""].map(func(id): return "%s: %s" % [Career.HELP[id].name, Career.HELP[id].text])) + "\n\n" + cost, buttons, Ui.TEAL)

func _help(where: String) -> void:
	k.helper = where
	k.helper_chop = Career.chop_time(Game.cook_trained)
	if where == "":
		return
	cook = Art.actor(self, Career.COOK)  # beside their station, off the floor he walks on
	cook.position = {"board": Vector3(-4.3, 0, -1.75), "pans": Vector3(4.3, 0, 1.6)}[where]
	cook.face(PI if where == "board" else 0.0)

func _start_standard() -> void:
	k.duty = ""
	if incident_lbl != null:
		incident_lbl.hide()
	_start()

func _use_backup() -> void:
	k.recover_equipment_reset()
	k.equipment_reset = ""
	_start()

func _start() -> void:
	started = true
	Game.sfx("tele")
	Game.note("Shift starts (%d s)." % int(k.length))

# ---------------------------------------------------------------- set
## The lines are generated from the exact same rectangle as reach detection, not a guessed spot.
func _mark_grill_zone() -> void:
	var z := Tune.GRILL_ZONE
	var centre := z.get_center()
	var mark_root := Node3D.new()
	mark_root.name = "GrillWorkZone"
	add_child(mark_root)
	var stripe := .07
	for edge in [
		[Vector2(z.size.x, stripe), Vector2(centre.x, z.position.y + stripe / 2)],
		[Vector2(z.size.x, stripe), Vector2(centre.x, z.end.y - stripe / 2)],
		[Vector2(stripe, z.size.y), Vector2(z.position.x + stripe / 2, centre.y)],
		[Vector2(stripe, z.size.y), Vector2(z.end.x - stripe / 2, centre.y)]
	]:
		var plane := PlaneMesh.new()
		plane.size = edge[0]
		var line := Look.mesh(mark_root, plane, Vector3(edge[1].x, .025, edge[1].y), Ui.YELLOW, false, false)
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_set() -> void:
	Rooms.kitchen(self)
	_mark_grill_zone()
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
				board_knife = Look.model(body, KK + "knife.gltf", Vector3(.28, h + .092, .09), 0, .3, WRR_ATLAS, 1.6, true)
				board_knife.rotation_degrees.x = -90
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
		var pan: bool = s.kind in ["grill", "fryer"]
		var bar_w := 1.3 if pan else .86
		var bar_h := h + .42 if pan else h + 1.1
		var bg := Look.box(root, Vector3(bar_w + .08, .18 if pan else .08, .04), Vector3(0, bar_h, 0), Color(.1, .1, .1), false)
		var bar := Look.box(root, Vector3(bar_w, .13 if pan else .06, .03), Vector3(0, bar_h, .04), Ui.GREEN, false)
		bg.visible = false
		bar.visible = false
		var status: Label3D = null
		if pan:
			status = Look.label(root, "", Vector3(0, h + 1.15, 0), 52, Color.WHITE)
			status.name = "CookStatus"
			status.visible = false
		station_nodes[id] = {"root": root, "body": body, "item_key": "", "item": null, "bar_bg": bg, "bar": bar, "bar_w": bar_w, "name": name_lbl, "status": status}
	var torus := TorusMesh.new()
	torus.inner_radius = .55
	torus.outer_radius = .68
	# A fixed cyan fryer target. The coach's moving ring can point to any station.
	var fry := k._reach_point(k.stations.fryer.pos)
	var fryer_cue := Look.mesh(self, torus, Vector3(fry.x, .03, fry.y), Ui.TEAL.lightened(.25), false, false)
	fryer_cue.name = "FryerCue"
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
	rail = Control.new()
	rail.position = Vector2(12, 8)
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(rail)
	clock = Ui.label(ui, "0:00", 34, Color.WHITE, 9)
	clock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	score_lbl = Ui.label(ui, "SERVED 0   WALKED 0", 22, Ui.YELLOW, 7)
	score_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	score_lbl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	score_lbl.offset_top = 58
	if INCIDENT_LABELS.has(k.incident) or k.duty != "":
		var heading: String = INCIDENT_LABELS.get(k.incident, DUTY_LABELS.get(k.duty, ""))
		incident_lbl = Ui.label(ui, heading.to_upper(), 22, Ui.YELLOW, 7)
		incident_lbl.position = Vector2(14, 88)
		incident_lbl.visible = k.duty == ""
	stick = Stick.new()
	ui.add_child(stick)
	use_btn = Pad.new()
	use_btn.setup("USE", Ui.YELLOW, 80)
	use_btn.dock = Vector2(122, 122)
	ui.add_child(use_btn)
	use_btn.pressed.connect(press_use)

func _ticket_card(tk: Dictionary, top: bool) -> Control:
	var p := PanelContainer.new()
	var urgent: bool = tk.age / tk.patience > KitchenRules.TICKET_URGENT_AT
	var panel := Ui.box_style(Color(1, .85, .85) if urgent else Ui.PAPER, 4, 8, 4)
	# Keep the top pair to the left of the sign, even at the 960-wide base viewport.
	if ui.size.x < 1050:
		panel.content_margin_left = 7
		panel.content_margin_right = 7
	var goal := incident_lbl != null
	if goal or k.regular_scheduled:
		panel.content_margin_top = 4
		panel.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", panel)
	p.custom_minimum_size = Vector2(150, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -3 if goal else 0)
	p.add_child(v)
	if tk.get("regular", false):
		var guest := Ui.label(v, REGULAR.name, 15, Ui.TEAL.darkened(.55), 0)
		guest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var dish: Dictionary = KitchenRules.MENU[tk.dish]
	var title: String = dish.name.to_upper()
	if tk.get("incident_goal", false) and k.incident == "catering_rush":
		title = ("CATERING ·\n" if top else "CATERING · ") + title
	var n := Ui.label(v, title, 17, Ui.INK, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.add_theme_constant_override("line_spacing", -9)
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
	var key := str(ui.size.x) + "|"
	for tk in k.tickets:
		var age_ratio: float = tk.age / tk.patience
		# The 5% bar cache must also refresh on the exact Expo urgency boundary.
		key += "%d:%d:%d," % [tk.id, int(age_ratio * 20), int(age_ratio > KitchenRules.TICKET_URGENT_AT)]
	if key == _rail_key:
		return
	_rail_key = key
	for c in rail.get_children():
		c.queue_free()
	var at := Vector2.ZERO
	var bounds := Vector2.ZERO
	# Read across the top pair, then down the left edge, leaving the bins visible.
	# Keep any shift goal between the pair and the remaining two tickets.
	var gap := 6 if incident_lbl != null else 8
	for i in k.tickets.size():
		var card := _ticket_card(k.tickets[i], i < 2)
		rail.add_child(card)
		card.size = card.get_combined_minimum_size()
		if i >= 2:
			at = Vector2(0, bounds.y + gap)
			if i == 2 and incident_lbl != null:
				at.y += incident_lbl.size.y + gap
		card.position = at
		bounds = bounds.max(at + card.size)
		at.x += card.size.x + 8
		if i < 2 and incident_lbl != null:
			incident_lbl.position.y = rail.position.y + bounds.y + gap
	rail.size = bounds
	_clear_ticket_notice()
	var guest_waiting := not finished and k.tickets.any(func(tk): return tk.get("regular", false))
	if guest_waiting and regular == null:
		regular = Art.actor(self, REGULAR.model)
		regular.position = Vector3(4.0, 0, 2.75)  # customer side of the pass, outside the playable floor
		regular.face(1.05)
	elif not guest_waiting and regular != null:
		regular.queue_free()
		regular = null

# ---------------------------------------------------------------- play
# Local to this kitchen. SkeletonModifier3D runs after locomotion, restores the
# animated bones after skinning, and leaves the hips and both feet alone.
class BoardPose extends SkeletonModifier3D:
	const GRIP := Vector3(0, .245, -.066)
	const KNIFE_AXES := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)
	var board: Node3D
	var resting: Node3D
	var held: Node3D
	var stroke := -1.0
	var lift := 0.0
	var chopped := false
	var settle := 0.0
	var reach_time := 0.0
	var lift_start := 0.0
	var pickup := 0.0
	var grip := GRIP
	var unit := 1.0
	var first_swing := false
	var bones := {}

	func bind(actor: RigActor, knife: Node3D) -> void:
		active = false
		resting = knife
		board = knife.get_parent()
		var sk := actor.skeleton
		for bone in ["Spine02", "Spine01", "Spine", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
				"RightShoulder", "RightArm", "RightForeArm", "RightHand"]:
			bones[bone] = sk.find_bone(bone)
		sk.add_child(self)
		held = knife.duplicate()
		held.visible = false
		board.add_child(held)
		actor.attach("RightHand", held, Transform3D.IDENTITY)
		# RigActor's holder cancels model scale. Account for the GLB root units too.
		unit = (held.get_parent() as Node3D).global_basis.get_scale().x
		held.transform = Transform3D(KNIFE_AXES.scaled(Vector3.ONE * (.3 / unit)), GRIP / unit)

	func swing() -> void:
		first_swing = not held.visible
		lift_start = lift
		stroke = 0.0

	func reset() -> void:
		stroke = -1.0
		reach_time = 0.0
		settle = 0.0
		lift = 0.0
		pickup = 0.0
		active = false
		influence = 0.0
		held.visible = false
		resting.visible = true

	func tick(dt: float, rules: KitchenRules, done: bool, actor: Node3D) -> void:
		if not active and stroke < 0 and rules.working != "board":
			return
		var food: String = rules.stations.board.item
		if done or food == "" or rules.working != "board" or rules.nearest_station() != "board":
			reset()
			return
		if rules.stepping_over() or actor.global_basis.z.dot(board.global_basis.z) < .98:
			if active:
				reset()
			return
		# Prepare on placement. No knife swap or chopping motion until a real hit.
		active = true
		reach_time = minf(1, reach_time + dt / (.033 if stroke >= 0 else .18))
		influence = smoothstep(0, 1, reach_time)
		if stroke >= 0:
			stroke = minf(stroke + dt, .25)
			var start := .033 if first_swing else 0.0
			var peak := .067 if first_swing else .05
			var impact := .097 if first_swing else .085
			if stroke < peak:
				lift = lerpf(lift_start, 1, smoothstep(start, peak, stroke))
			elif stroke < impact:
				lift = 1.0 - pow((stroke - peak) / (impact - peak), 2)
			else:
				lift = .48 * smoothstep(.125, .235, stroke)
			# Roll out of the matching flat pose once. Hold ready through pauses.
			pickup = smoothstep(start, peak, stroke) if first_swing else 1.0
			held.visible = reach_time >= 1
			resting.visible = not held.visible
		chopped = food == "lettuce"
		settle = smoothstep(0, .085, stroke) if chopped else 0.0
		grip = Vector3(0, .245, -.105).lerp(GRIP, pickup)
		var axes := Basis.IDENTITY.slerp(KNIFE_AXES, pickup)
		held.transform = Transform3D(axes.scaled(Vector3.ONE * (.3 / unit)), grip / unit)

	# Duff's bones run along local +Y. Build an orthonormal frame without
	# stretching either arm. The pole keeps each elbow low and outside the ribs.
	func aim(sk: Skeleton3D, id: int, toward: Vector3) -> void:
		var p := sk.get_bone_global_pose(id)
		var y := toward.normalized()
		var z := Vector3.LEFT.cross(y).normalized()
		p.basis = Basis(y.cross(z), y, z)
		sk.set_bone_global_pose(id, p)

	func reach(sk: Skeleton3D, side: String, wrist: Vector3, palm: Basis, sign_x: float) -> void:
		var arm: int = bones[side + "Arm"]
		var fore: int = bones[side + "ForeArm"]
		var hand: int = bones[side + "Hand"]
		var shoulder := sk.get_bone_global_pose(arm).origin
		var a := sk.get_bone_pose_position(fore).length()
		var b := sk.get_bone_pose_position(hand).length()
		var axis := (wrist - shoulder).normalized()
		var dist := clampf(shoulder.distance_to(wrist), absf(a - b) + .01, a + b - .01)
		var along := (a * a - b * b + dist * dist) / (2 * dist)
		var pole := Vector3(sign_x * .78, -1, -.22).slide(axis).normalized()
		var upper := axis * along + pole * sqrt(maxf(0, a * a - along * along))
		aim(sk, arm, upper)
		aim(sk, fore, axis * dist - upper)
		if side == "Left":
			# Share the palm-down rotation with the forearm.
			var twist := sk.get_bone_global_pose(fore)
			twist.basis = twist.basis * Basis(Vector3.UP, .78)
			sk.set_bone_global_pose(fore, twist)
		var p := sk.get_bone_global_pose(hand)
		p.basis = palm
		sk.set_bone_global_pose(hand, p)

	func _process_modification() -> void:
		var sk := get_skeleton()
		# Unwind the idle twist and lean from the waist. Skeleton +Z faces the work.
		for name_ in ["Spine02", "Spine01", "Spine"]:
			var id: int = bones[name_]
			var p := sk.get_bone_global_pose(id)
			p.basis = Basis(Vector3.RIGHT, .59 - .08 * lift)
			sk.set_bone_global_pose(id, p)
		for side in ["Left", "Right"]:
			var id: int = bones[side + "Shoulder"]
			var p := sk.get_bone_global_pose(id)
			var dir := Vector3(1 if side == "Left" else -1, -.12, .40).normalized()
			p.basis = Basis(Quaternion(p.basis.y.normalized(), dir)) * p.basis
			sk.set_bone_global_pose(id, p)
		var frame := sk.global_basis.orthonormalized().inverse() * board.global_basis.orthonormalized()
		var flat := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
		var hand := frame * Basis(Vector3.RIGHT, .16 * lift) * flat
		var contact := lerpf(1.262, 1.0483, settle)
		var pivot := Vector3(.016 + .01 * lift, lerpf(contact, 1.407, lift), .068 + .035 * lift)
		# Clear the crown before crossing over from the side of the board.
		if pickup < 1:
			pivot.x = lerpf(resting.position.x, pivot.x, smoothstep(.45, 1, pickup))
			pivot.z = lerpf(resting.position.z, pivot.z, pickup)
			pivot.y = lerpf(resting.position.y, 1.407, smoothstep(0, .72, pickup))
		var wrist := sk.to_local(board.to_global(pivot) - sk.global_basis.orthonormalized() * (hand * grip))
		reach(sk, "Right", wrist, hand, -1)
		# Plant the inner palm on the far half of the crown. Only its height
		# changes as the last tap replaces the head with chopped leaves.
		var support := Vector3(-.173, 1.1283 if chopped else 1.321, .196)
		var palm := frame * flat * Basis(Vector3.UP, PI / 2)
		reach(sk, "Left", sk.to_local(board.to_global(support)), palm, 1)


func press_use() -> void:
	if not started or finished:
		return
	var r := k.interact()
	if r == "":
		return
	if r.begins_with("reset:"):
		Game.sfx("tele")
	elif r.begins_with("chop"):
		Game.sfx("hit", 1.6)
		chop_pose.swing()
	elif r.begins_with("served"):
		Game.sfx("cash")
	elif r == "wrong":
		Game.sfx("hurt")
	else:
		Game.sfx("pickup", 1.2)

func _bot_steps(dt: float) -> void:
	k.recover_equipment_reset()
	while dt > 0 and not k.done():
		var h := minf(dt, 1.0 / 60)
		dt -= h
		var inp: Dictionary
		if k.equipment_reset == "":
			inp = bot.call(k)
		else:
			var at: Vector2 = k._reach_point(k.stations[k.equipment_reset].pos)
			var in_reach := k.nearest_station() == k.equipment_reset
			inp = {"move": Vector2.ZERO if in_reach else k.chef.direction_to(at), "use": in_reach}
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
	_sync_held(dt)
	_sync_stations()
	chop_pose.tick(dt, k, finished, duff)
	_sync_names(dt)
	_refresh_rail()
	_coach()
	var left := k.time_left_at_end if k.ended_early else maxf(0, k.length - k.time)
	clock.text = "%d:%02d" % [int(left) / 60, int(left) % 60]
	score_lbl.text = "SERVED %d   WALKED %d" % [k.served, k.missed]
	if incident_lbl != null:
		if k.duty != "":
			incident_lbl.visible = started and not finished
			var progress := " · GOAL MET" if k.duty_goal_met() else ""
			if k.duty == "expo" and not k.duty_goal_met():
				progress = " · %d/2 TIMELY PLATES" % k.duty_progress
			incident_lbl.text = DUTY_LABELS[k.duty].to_upper() + progress
		elif INCIDENT_LABELS.has(k.incident):
			var status := " · ONE AT A TIME" if k.callout_active() else ""
			if k.incident_goal_met:
				status += " · GOAL MET"
			incident_lbl.text = INCIDENT_LABELS[k.incident].to_upper() + status
	var near := k.nearest_station()
	var h := k.hint()
	var label := k.use_label()
	use_btn.set_label(label.replace(" ", "\n") if label.length() > 6 else label)
	use_btn.set_enabled(started and not finished and h != "")
	ring.visible = near != "" and near != "fryer"
	if near != "":
		var p: Vector2 = k._reach_point(k.stations[near].pos)
		ring.position = Vector3(p.x, .03, p.y)

func _coach() -> void:
	if mark == null:
		return
	var p := {}
	if started and not finished:
		if k.equipment_reset != "":
			p = {"station": k.equipment_reset, "text": "Reset the %s. Tickets are paused." % k.equipment_reset}
		elif coach != null:
			p = coach.point(k)
	var target: Variant = k.stations.get(p.get("station", ""))
	mark.visible = target is Dictionary and target.get("pos") is Vector2
	hint_lbl.text = p.get("text", "") if mark.visible else ""
	if mark.visible and k.served == 0 and coach != null:
		match p.step:
			"grill": hint_lbl.text = "PATTY ON THE YELLOW GRILL"
			"fryer": hint_lbl.text = "FRIES AT THE CYAN FRYER"
			"plate":
				if k.held == "plate":
					hint_lbl.text = "SET IT DOWN · PLATES CAN'T COMBINE"
				elif not target.plate.is_empty():
					hint_lbl.text = "ADD TO THIS SAME PLATE"
			"pass": hint_lbl.text = "SERVE AT THE PASS"
	if not mark.visible:
		return
	var at: Vector2 = target.pos
	mark.point(Vector3(at.x, 1.95, at.y), k._reach_point(at), "")  # the words sit at the bottom, clear of the station names
	hint_lbl.size = Vector2(ui.size.x, 34)
	hint_lbl.position = Vector2(0, ui.size.y - 44)

## Kitchen notices share one lane. Keep each message readable for its full lifetime.
func _queue_feedback(text: String, color: Color, duration: float, y := .32) -> void:
	pending_feedback.append({"text": text, "color": color, "duration": duration, "y": y})
	_show_next_feedback()

func _show_next_feedback() -> void:
	if is_instance_valid(feedback_label) or pending_feedback.is_empty():
		return
	var notice: Dictionary = pending_feedback.pop_front()
	feedback_label = Ui.toast(ui, notice.text, notice.color, notice.duration, notice.y)
	_clear_ticket_notice()
	feedback_label.tree_exited.connect(_show_next_feedback.call_deferred)

# Clear the lower cards with both the words and the speaker portrait.
func _clear_ticket_notice() -> void:
	if not is_instance_valid(feedback_label):
		return
	var face := Ui.SMALL_FACE + 8 if feedback_label.get_child_count() else 0.0
	for c in rail.get_children():
		if not c.is_queued_for_deletion() and c.get_global_rect().end.y + 14 > feedback_label.position.y:
			feedback_label.position.x = maxf(feedback_label.position.x, c.get_global_rect().end.x + 8 + face)

func _on_event(e: String) -> void:
	var kind := e.get_slice(":", 0)
	match kind:
		"served":
			_queue_feedback(Game.line("sonny/served"), Ui.GREEN.lightened(.3), 1.2)
		"missed":
			# Keep this long notice below the cooking-status labels.
			var y := .65 if Game.day > 2 and data.get("mode", "") != "cookoff" else .32
			_queue_feedback(Game.line("sonny/missed"), Ui.RED.lightened(.2), 1.6, y)
			Game.sfx("hurt", .8)
		"burnt":
			_queue_feedback(Game.line("sonny/burnt"), Ui.RED.lightened(.2), 1.6)
			Game.sfx("bonk")
		"wrong":
			_queue_feedback(Game.line("sonny/wrong"), Ui.YELLOW, 1.2)
		"reset_backup":
			_queue_feedback("Equipment check skipped. Using the backup.", Ui.YELLOW, 1.6)
		"ticket":
			Game.sfx("tele", 1.4)
		"squeeze":
			_queue_feedback("WATCH THE RAIL. HERE COMES THE RUSH.", Ui.RED.lightened(.2), 1.6)
			Game.sfx("tele", .9)
		"helped":
			Game.sfx("pickup", 1.4)
		"cooked":
			Game.sfx("pickup", 1.6)
		"all_served":
			Game.sfx("win")

## What he's carrying is in both his hands, out in front of him (Duff, Dec 30; models/held/carry_*). It comes off the station into them while
## his arms come up, and from there it's his.
const LIFT := .12  ## the blend his arms come up in (rig_actor.gd)
var held_from: Transform3D  ## the station he took it off
var held_in: Transform3D    ## where it hangs from his hand
var held_up := 1.0

func _sync_held(dt: float) -> void:
	var key := k.held + ("|" + ",".join(k.held_plate) if k.held == "plate" else "")
	if key != held_key:
		held_key = key
		if held_node:
			held_node.get_parent().queue_free()  # and the hand it hung from
			held_node = null
		if k.held == "":
			duff.arm("")
		else:
			held_node = _item(k.held, k.held_plate)
			duff.arm("carry_" + FoodLook.carried(k.held), held_node)
			var near := k.nearest_station()
			held_up = 1.0
			if near != "":
				held_up = 0.0
				held_in = held_node.transform
				held_from = Transform3D((duff.global_transform * duff.carried_at()).basis, Vector3(k.stations[near].pos.x, .95, k.stations[near].pos.y))
				held_node.top_level = true
	if held_node and held_node.top_level:
		held_up = minf(1.0, held_up + dt / LIFT)
		held_node.global_transform = held_from.interpolate_with(duff.global_transform * duff.carried_at(), smoothstep(0, 1, held_up))
		if held_up >= 1.0:
			held_node.top_level = false
			held_node.transform = held_in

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
			var state := k.cook_state(id)
			sn.status.visible = state.phase != "empty"
			sn.status.text = state.label
			if state.phase != "empty":
				frac = state.frac
				match state.phase:
					"cooking": col = Ui.TEAL
					"ready": col = Ui.GREEN
					"warning", "burnt": col = Ui.RED
				sn.status.modulate = col if state.phase != "cooking" else Color.WHITE
		elif s.kind == "board" and s.item == "lettuce_raw":
			frac = s.chop
		sn.bar_bg.visible = frac >= 0
		sn.bar.visible = frac >= 0
		if frac >= 0:
			sn.bar.scale.x = clampf(frac, .02, 1.0)
			sn.bar.position.x = -float(sn.bar_w) * .5 * (1.0 - clampf(frac, .02, 1.0))
			(sn.bar.material_override as ShaderMaterial).set_shader_parameter("albedo", col)

func _finish() -> void:
	if finished:
		return
	finished = true
	if regular != null:
		regular.hide()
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
	var previous_career := Game.career_progress
	var p := Game.get_paid(g, Economy.time_bonus(secs), k.served, k.regular_result,
		{"tips": Career.CALLS[call_].tips * Career.help_cut(k.helper, Game.cook_trained), "helper": k.helper})
	if p.is_empty():
		_clock_out()
		return
	var title := "GRADE  " + g
	if Game.career_progress > previous_career:
		match Game.career_progress:
			1: title += "  ·  FIRST SERVICE EARNED"
			2: title += "  ·  TRUST 1/2"
			Career.TRUSTED: title += "  ·  TRUST EARNED"
			Career.TRAINER: title += "  ·  YOU'RE A TRAINER NOW"
			Career.LEAD: title += "  ·  YOU'RE A SHIFT LEAD NOW"
	var verdict := Game.line("grade/" + g)
	if g == "F" and k.burnt == 0:
		# Reuse Sonny's existing missed-table reaction only if a table actually left.
		verdict = Game.lines.sonny.missed[0] if k.missed > 0 else ""
	var body := "%sServed %d · Walked %d · Burnt %d%s\n\n%s%s" % [verdict + "\n\n" if verdict != "" else "",
		k.served, k.missed, k.burnt, ("\n" + early) if early != "" else "", Economy.pay_line(p),
		"\nTime bonus goes straight into Octavia's jar." if p.bonus > 0 else ""]
	if k.reset_completed != "":
		body += "\nEquipment check: %s reset." % k.reset_completed.capitalize()
	elif INCIDENT_LABELS.has(k.incident):
		var result := "optional goal met" if k.incident_goal_met else "optional goal not met"
		if not k.incident_goal_offered:
			result = "no goal ticket issued"
		body += "\n%s: %s." % [INCIDENT_LABELS[k.incident], result]
	elif k.duty != "":
		var result := "met" if k.duty_goal_met() else "not met"
		body += "\n%s duty %s. %s" % [DUTY_LABELS[k.duty] if k.duty != "closing" else "Closing", result, DUTY_BRIEF[k.duty]]
	if not k.regular_result.is_empty():
		var favorites := Game.regular_history.filter(func(visit): return visit.favorite_served).size()
		var result := "Favorite served" if k.regular_result == "served" else "Favorite not served"
		body += "\n%s: %s · %d/%d recent visits" % [REGULAR.name, result.to_lower(), favorites, Game.regular_history.size()]
	await get_tree().create_timer(.8).timeout
	await Kept.wait(self)
	if not is_inside_tree():
		return
	Ui.card(ui, title, body, [["CLOCK OUT", _clock_out, Ui.TEAL]], Ui.GREEN.darkened(.2) if g.begins_with("A") else Ui.RED)

func _clock_out() -> void:
	if Game.trying:
		main.goto("title")
		return
	main.after_shift()
