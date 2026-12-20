extends Node3D
## The apartment, for the morning, evening and night slots. Walk to something and press USE:
## one activity per slot (Persona style), the college-fund jar on the fridge is always open,
## the door leads to work in the morning and the bed ends the day at night.

const RigActor = preload("res://rig_actor.gd")
const Stick = preload("res://scripts/stick.gd")
const Pad = preload("res://scripts/pad_button.gd")
const ROOM := Rect2(-4.6, -2.3, 9.2, 5.3)
const PROPS := "res://models/props/"
const KIT := "res://models/props/kenney/furniture/"
const SPOTS := {
	"crib": {"at": Vector2(-3.1, -1.6), "look": Vector2(-3.7, -2.8)},
	"couch": {"at": Vector2(0.3, -1.5), "look": Vector2(0.3, -2.8)},
	"jar": {"at": Vector2(3.0, -1.6), "look": Vector2(2.8, -2.9)},
	"bag": {"at": Vector2(-2.9, 1.5), "look": Vector2(-3.9, 1.9)},
	"bed": {"at": Vector2(2.0, 1.7), "look": Vector2(3.6, 1.8)},
	"door": {"at": Vector2(-4.4, -0.1), "look": Vector2(-5.2, -0.1)},
	"gym": {"at": Vector2(-4.2, -1.35), "look": Vector2(-4.85, -1.35)},
}
const SOLID := [[Vector2(-3.7, -2.9), 0.9], [Vector2(0.3, -3.0), 1.0], [Vector2(3.9, -3.0), 0.7],
	[Vector2(2.7, -3.0), 0.6], [Vector2(3.6, 1.8), 1.15], [Vector2(-3.9, 1.9), 0.55], [Vector2(1.7, -2.1), 0.45]]

var main: Node
var data := {}
var duff: Node3D
var madison: Node3D
var cam: Camera3D
var pos := Vector2(-3.4, 0.2)
var face := Vector2(1, 0)
var ui: Control
var top: Label
var hint: Label
var stick
var use_btn
var ring: MeshInstance3D
var near := ""
var busy := false
var sun: DirectionalLight3D
var env: WorldEnvironment
var window_mat: ShaderMaterial
var bot_move := Vector2.ZERO  ## autoplay steers here instead of the thumb
var jar_panel: Control
var tap_target := ""  ## a spot the player tapped in the room: Duff walks there, then USEs it
var _taps := {}  ## finger index -> press point, for presses outside the stick that may be taps
var tap_time := 0.0
const TAP_REACH := 70.0  ## px around a spot's object (on screen) that counts as tapping it

func _ready() -> void:
	if Game.slot == "morning" and Game.day >= Cal.college_day() and not Game.credits_seen:
		main.goto.call_deferred("credits")
		return
	if Game.moment_to_show() > 0:  # a milestone moment that a quit (or a failed photo) left waiting
		main.goto.call_deferred("milestone", {"m": Game.moment_to_show()})
		return
	_build_room()
	duff = Art.actor(self, "duff")
	madison = Art.actor(self, "madison")
	madison.position = Vector3(1.7, 0, -2.1)
	madison.face(atan2(-(-.4), -(1.0)))
	if data.has("at"):
		pos = data.at
	elif Game.slot != "morning":
		pos = Vector2(-4.0, -0.1)
	cam = Camera3D.new()
	cam.fov = 48
	add_child(cam)
	_build_ui()
	_relight()
	var open := {"morning": "morning_open", "evening": "evening_open", "night": "night_open"}
	if not data.get("quiet", false):
		Ui.toast(ui, Game.line(open.get(Game.slot, "morning_open")), Color.WHITE, 2.6, .18)
		if Game.slot == "evening" and not Game.quests.has("brittanys_big_idea"):
			get_tree().create_timer(3.2).timeout.connect(func():
				if is_instance_valid(ui):
					Ui.toast(ui, Game.line("brittany_text"), Ui.TEAL.lightened(.3), 2.6, .3))
	Game.music("mus_edm_home")
	Game.save_game()
	if Game.slot == "morning" and not data.get("quiet", false):
		var t := Game.start_day()
		if Game.day > 2:
			get_tree().create_timer(.4).timeout.connect(func():
				if is_instance_valid(ui):
					Ui.toast(ui, "TODAY: %s\n%s" % [t.title, t.text], Ui.YELLOW, 3.0, .32))
	if Game.slot == "evening":
		var e := Game.family_event()
		if not e.is_empty():
			busy = true
			get_tree().create_timer(.6).timeout.connect(func(): _family_event(e))

## A family event card with its choices; some end in a fridge photo.
func _family_event(e: Dictionary) -> void:
	if not is_instance_valid(ui):
		return
	Game.sfx("achievement", .9)
	var buttons := []
	for i in e.choices.size():
		var cost := float(e.choices[i].get("effects", {}).get("cash", 0.0))
		var label: String = e.choices[i].label + (" (%s)" % Economy.money(-cost) if cost < 0 else "")
		buttons.append([label, func():
			var c := Game.choose_family(e, i)
			Ui.refresh_top(top)
			Ui.card(ui, e.title, c.line.replace(" [needs Duff's OK]", ""), [["NICE", func():
				busy = false
				if e.has("photo"):
					main.goto("milestone", {"event": e.id, "caption": e.photo, "title": e.title})
				elif Game.moment_to_show() > 0:
					main.goto("milestone", {"m": Game.moment_to_show()})]], Ui.TEAL), Ui.GREEN])
	Ui.card(ui, e.title, e.body.replace(" [needs Duff's OK]", ""), buttons, Ui.PLUM)

# ---------------------------------------------------------------- set
func _build_room() -> void:
	env = Look.world(self, Color(.12, .1, .14), Color(.75, .72, .8), .55)
	sun = Look.sun(self, -50, -25, Color(1, .95, .85), 1.1)
	Look.box(self, Vector3(10.4, .2, 6.6), Vector3(0, -.1, 0), Color(.62, .43, .28), false)  # floor
	for i in 9:  # floor boards
		Look.box(self, Vector3(.04, .01, 6.6), Vector3(-4.6 + i * 1.15, .005, 0), Color(.48, .32, .2), false)
	Look.box(self, Vector3(10.4, 3.2, .2), Vector3(0, 1.6, -3.4), Color(.55, .7, .78))   # back wall
	Look.box(self, Vector3(.2, 3.2, 6.6), Vector3(-5.2, 1.6, 0), Color(.5, .64, .72))    # left wall
	Look.box(self, Vector3(.2, 3.2, 6.6), Vector3(5.2, 1.6, 0), Color(.5, .64, .72))     # right wall
	Look.box(self, Vector3(10.4, .25, .25), Vector3(0, .12, -3.25), Color(.95, .93, .88))  # skirting
	var win := Look.box(self, Vector3(2.2, 1.3, .08), Vector3(-1.4, 1.9, -3.28), Color(.6, .8, 1))
	window_mat = win.material_override
	window_mat.set_shader_parameter("lit", 0.0)
	Look.box(self, Vector3(2.3, .1, .14), Vector3(-1.4, 1.2, -3.24), Color(.95, .93, .88))
	Look.box(self, Vector3(.08, 1.3, .1), Vector3(-1.4, 1.9, -3.22), Color(.95, .93, .88))
	Look.box(self, Vector3(3.4, .02, 2.2), Vector3(0.3, .02, -1.2), Color(.85, .35, .3), false)  # rug
	# crib + Octavia
	var crib := Node3D.new()
	crib.position = Vector3(-3.7, 0, -2.85)
	add_child(crib)
	Look.box(crib, Vector3(1.3, .12, .75), Vector3(0, .45, 0), Color(.97, .95, .9))
	Look.box(crib, Vector3(1.1, .1, .6), Vector3(0, .53, 0), Color(.75, .88, .98), false)
	for x in [-.62, .62]:
		for z in [-.34, .34]:
			Look.box(crib, Vector3(.08, 1.0, .08), Vector3(x, .5, z), Color(.97, .95, .9))
	for i in 7:
		Look.box(crib, Vector3(.04, .45, .04), Vector3(-.5 + i * .166, .8, .34), Color(.97, .95, .9), false)
	Look.box(crib, Vector3(1.3, .06, .06), Vector3(0, 1.0, .34), Color(.97, .95, .9))
	var stage := Cal.stage(Game.day)
	if stage == "baby":
		var baby := Look.baby(crib, Vector3(0, .55, 0))
		baby.rotation_degrees.y = 90
	else:
		crib.visible = false
		Look.box(self, Vector3(1.6, .02, 1.2), Vector3(-3.6, .02, -2.6), Color(.45, .75, .95), false)  # play mat
		for i in 3:
			Look.box(self, Vector3(.2, .2, .2), Vector3(-4.0 + i * .3, .1, -2.3 + (i % 2) * .2), [Ui.RED, Ui.YELLOW, Ui.TEAL][i])
		if stage != "college":  # in college she's away; the play corner stays as she left it
			var kid := Look.kid(self, stage, Vector3(-3.6, 0, -2.6))
			kid.rotation_degrees.y = 20
	# couch (W11, CC0): same spot and width as before, in the apartment's red
	Look.model(self, PROPS + "quaternius/Couch_Medium1.glb", Vector3(0.3, 0, -2.85), 0, .5, {"Couch_Blue": Color(.86, .32, .22)}, 2.0, true)
	Look.box(self, Vector3(1.0, .4, .55), Vector3(0.3, .2, -1.55), Color(.4, .27, .18))  # coffee table
	# W11 washer + dryer under the window, W11 shelf by the fridge: all on the strip Duff can't walk
	Look.model(self, KIT + "washer.glb", Vector3(-2.45, 0, -2.95), 0, 2.0, {}, 2.0, true)
	Look.model(self, KIT + "dryer.glb", Vector3(-1.6, 0, -2.95), 0, 2.0, {}, 2.0, true)
	Look.model(self, PROPS + "quaternius/Shelf_1.glb", Vector3(4.85, 0, -1.6), -90, .5, {"White": Color(.95, .93, .88)}, 2.0, true)
	# kitchenette: counter, jar, fridge
	Look.box(self, Vector3(1.2, .95, .75), Vector3(2.7, .47, -2.95), Color(.92, .88, .78))
	Look.box(self, Vector3(1.25, .06, .8), Vector3(2.7, .97, -2.95), Color(.3, .3, .34))
	var jar := Look.cyl(self, .17, .36, Vector3(2.75, 1.18, -2.8), Color(.75, .92, .95, 1))
	jar.name = "Jar"
	Look.cyl(self, .18, .07, Vector3(2.75, 1.39, -2.8), Color(.95, .7, .2))
	Look.label(self, "COLLEGE\nFUND", Vector3(2.75, 1.85, -2.7), 44, Ui.YELLOW)
	# W6 frying pan with its lid on the counter
	Look.model(self, PROPS + "kenney/food/frying-pan.glb", Vector3(2.3, 1.0, -3.0), 120, .45, {}, 1.6, true)
	Look.model(self, PROPS + "kenney/food/frying-pan-lid.glb", Vector3(2.3, 1.05, -3.05), 0, .45, {}, 1.6, true)
	Look.box(self, Vector3(1.0, 2.1, .8), Vector3(3.9, 1.05, -3.0), Color(.88, .94, .98))
	Look.box(self, Vector3(.06, .5, .06), Vector3(3.5, 1.3, -2.58), Color(.5, .5, .55), false)
	_fridge_photos()
	# punching bag
	Look.cyl(self, .03, 1.0, Vector3(-3.9, 2.6, 1.9), Color(.35, .35, .38), false)
	Look.cyl(self, .3, 1.15, Vector3(-3.9, 1.55, 1.9), Color(.85, .2, .18))
	# bed (W11, CC0): same footprint, headboard to the right wall as before
	Look.model(self, KIT + "bedDouble.glb", Vector3(3.6, 0, 1.85), -90, 2.0, {"carpet": Color(.45, .55, .85), "wood": Color(.4, .3, .25)}, 2.0, true)
	# door
	Look.box(self, Vector3(.12, 2.2, 1.1), Vector3(-5.08, 1.1, -0.1), Color(.55, .3, .18))
	Look.ball(self, .06, Vector3(-5.0, 1.05, .3), Color(.95, .75, .2), false)
	Look.label(self, "WORK", Vector3(-4.7, 2.55, -0.1), 48, Color.WHITE)
	var gym_bag := Look.box(self, Vector3(.6, .35, .3), Vector3(-4.85, .18, -1.35), Color(.15, .15, .2))
	gym_bag.rotation_degrees.y = 90
	var strap := Look.box(self, Vector3(.03, .3, .5), Vector3(-4.85, .45, -1.35), Ui.RED, false)
	strap.rotation_degrees.z = 20
	# ring that marks what USE would use
	var torus := TorusMesh.new()
	torus.inner_radius = .42
	torus.outer_radius = .52
	ring = Look.mesh(self, torus, Vector3.ZERO, Ui.YELLOW, false, false)
	ring.visible = false

func _fridge_photos() -> void:
	var i := 0
	for m in Game.photos:
		var path: String = Game.photos[m]
		var img := Image.load_from_file(path) if FileAccess.file_exists(path) else null
		if i >= 9:
			break
		var at := Vector3(3.62 + (i % 3) * .27, 1.75 - int(i / 3) * .3, -2.585)
		var frame := Look.box(self, Vector3(.25, .23, .02), at, Color(.98, .98, .96))
		frame.rotation_degrees.z = -6 + (i * 7) % 13
		if img:
			var pic := Look.box(frame, Vector3(.2, .16, .01), Vector3(0, .02, .012), Color.WHITE, false)
			pic.material_override = Look.toon(Color.WHITE, ImageTexture.create_from_image(img), false)
		frame.name = "Photo%s" % m
		i += 1

func _relight() -> void:
	var e := env.environment
	match Game.slot:
		"morning":
			sun.light_color = Color(1, .95, .85)
			sun.light_energy = 1.15
			e.ambient_light_color = Color(.78, .78, .85)
			window_mat.set_shader_parameter("albedo", Color(.62, .85, 1))
		"evening":
			sun.light_color = Color(1, .66, .42)
			sun.light_energy = .95
			e.ambient_light_color = Color(.7, .58, .62)
			window_mat.set_shader_parameter("albedo", Color(1, .55, .32))
		_:
			sun.light_color = Color(.45, .55, .9)
			sun.light_energy = .4
			e.ambient_light_color = Color(.4, .42, .6)
			window_mat.set_shader_parameter("albedo", Color(.12, .16, .35))
	if Game.slot != "morning" and not has_node("Lamp"):
		var l := Look.lamp(self, Vector3(1.2, 2.4, -1.0), Color(1, .8, .55), 1.4, 7.0)
		l.name = "Lamp"
	if top:
		Ui.refresh_top(top)

# ---------------------------------------------------------------- HUD
func _build_ui() -> void:
	ui = Ui.layer(self)
	top = Ui.top_bar(ui)
	stick = Stick.new()
	ui.add_child(stick)
	stick.hold_at = func(p: Vector2) -> bool: return cam != null and spot_at(p) != ""  # the gym bag etc. sit in the stick zone
	stick.on_tap = tap
	stick.steer_started.connect(func(): _taps.clear())  # steering voids taps waiting outside the stick too
	use_btn = Pad.new()
	use_btn.setup("USE", Ui.YELLOW, 78)
	use_btn.dock = Vector2(120, 120)
	ui.add_child(use_btn)
	use_btn.pressed.connect(use)
	hint = Ui.label(ui, "", 22, Color.WHITE, 7)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var quit := Ui.button(ui, "SAVE & QUIT", func():
		Game.save_game()
		main.goto("title"), Ui.PLUM, 18)
	quit.custom_minimum_size = Vector2(120, 44)
	quit.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)

## What USE does at a spot in this slot: [button label, kind, stat]. Empty label = nothing.
func action(id: String) -> Array:
	var spent := Game.activity_done
	match [Game.slot, id]:
		[_, "jar"]: return ["COLLEGE\nFUND", "jar", ""]
		["morning", "door"]: return ["GO TO\nWORK", "leave", ""]
		["morning", "gym"]: return ["SONNY'S\nGYM", "spent" if spent else "train", ""]
		["evening", "door"]: return (["GO\nOUT", "spent" if spent else "out", ""]) if not Game.quests.is_empty() else ["", "", ""]
		["morning", "crib"]: return [_kid_label("morning"), "spent" if spent else "act", "family"]
		["morning", "bag"]: return ["SHADOW\nBOX", "spent" if spent else "act", "strength"]
		["morning", "couch"]: return ["COFFEE", "spent" if spent else "act", "bond"]
		["evening", "crib"]: return [_kid_label("evening"), "spent" if spent else "act", "family"]
		["evening", "couch"]: return ["COUCH\nTIME", "spent" if spent else "act", "bond"]
		["evening", "bag"]: return ["HIT THE\nBAG", "spent" if spent else "act", "strength"]
		["night", "bed"]: return ["SLEEP", "sleep", ""]
		["night", "crib"]: return [_kid_label("night"), "spent" if spent else "act", "family"]
		["night", "bag"]: return ["LATE\nBAG", "spent" if spent else "act", "strength"]
	return ["", "", ""]

const KID_LABELS := {
	"baby": ["FEED\nOCTAVIA", "PLAY", "NIGHT\nFEED"],
	"toddler": ["CHASE\nHER", "BLOCKS", "STORY\nTIME"],
	"kid": ["PAN-\nCAKES", "CATCH", "STORY\nTIME"],
	"big_kid": ["SCHOOL\nRUN", "HOME-\nWORK", "TALK"],
	"teen": ["DRIVING\nLESSON", "LISTEN", "WAIT\nUP"],
	"college": ["CALL\nHER", "CARE\nPACKAGE", "TEXT\nHER"],
}

func _kid_label(slot: String) -> String:
	return KID_LABELS[Cal.stage(Game.day)][["morning", "evening", "night"].find(slot)]

func _process(dt: float) -> void:
	if duff == null or not is_instance_valid(duff):
		return
	var move: Vector2 = stick.value if bot_move == Vector2.ZERO else bot_move
	if tap_target != "":
		tap_time += dt
		if move != Vector2.ZERO or busy or jar_panel != null or tap_time > 6.0:
			tap_target = ""  # the thumb (or a card) takes over
		elif SPOTS[tap_target].at.distance_to(pos) > .2:
			move = (SPOTS[tap_target].at - pos).normalized()
	if busy or jar_panel != null:
		move = Vector2.ZERO
	if move.length() > .05:
		pos += move.limit_length(1.0) * 3.4 * dt
		face = move.normalized()
		duff.turn_to(atan2(-face.x, -face.y))
	pos.x = clampf(pos.x, ROOM.position.x, ROOM.end.x)
	pos.y = clampf(pos.y, ROOM.position.y, ROOM.end.y)
	for s in SOLID:
		var gap: Vector2 = pos - s[0]
		if gap.length() < s[1]:
			pos = s[0] + gap.normalized() * s[1]
	duff.position = Vector3(pos.x, 0, pos.y)
	if not busy:
		duff.move_at(move.limit_length(1.0).length() * 3.4)
	var target := Vector3(pos.x * .35, .5, -0.4 + pos.y * .25)
	cam.position = cam.position.lerp(target + Vector3(0, 6.2, 7.0), 1.0 if cam.position == Vector3.ZERO else minf(1, dt * 4))
	cam.look_at(target)
	# nearest spot
	near = ""
	var best := 1.15
	for id in SPOTS:
		var d: float = SPOTS[id].at.distance_to(pos)
		if d < best and action(id)[0] != "":
			best = d
			near = id
	if near != "" and not busy:
		var a := action(near)
		use_btn.set_label(a[0])
		use_btn.set_enabled(true)
		ring.visible = true
		var at: Vector2 = SPOTS[near].at
		ring.position = Vector3(at.x, .03, at.y)
	else:
		use_btn.set_label("USE")
		use_btn.set_enabled(false)
		ring.visible = false
	hint.text = _hint_text()
	hint.size = Vector2(ui.size.x, 30)
	hint.position = Vector2(0, ui.size.y - 46)
	if tap_target != "" and SPOTS[tap_target].at.distance_to(pos) <= .2:
		near = tap_target
		tap_target = ""
		use()
	elif Input.is_action_just_pressed("use"):
		use()

## Tapping a thing in the room (the gym bag, the punching bag, the door...) walks Duff to it and
## uses it, same as walking there with the stick and pressing USE. Nothing happens until the finger
## lifts without moving: a drag is movement (the stick takes it), a canceled touch does nothing.
## Taps on the stick, the USE button and other HUD controls never reach here.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if stick._touch >= 0 or stick._pending.has(event.index) or cam == null:
				return  # the stick owns this finger, or another finger is steering
			if spot_at(event.position) != "":
				_taps[event.index] = event.position
				get_viewport().set_input_as_handled()
		elif _taps.has(event.index):
			var at: Vector2 = _taps[event.index]
			_taps.erase(event.index)
			if not event.canceled and event.position.distance_to(at) <= Stick.TAP_SLOP:
				tap(at)
	elif event is InputEventScreenDrag and _taps.has(event.index):
		if event.position.distance_to(_taps[event.index]) > Stick.TAP_SLOP:
			_taps.erase(event.index)

## A finished tap at a screen point: walk to the thing there and use it.
func tap(at: Vector2) -> void:
	if busy or jar_panel != null or cam == null:
		return
	var id := spot_at(at)
	if id != "":
		tap_target = id
		tap_time = 0.0

## The usable spot whose object is under a screen point, or "".
func spot_at(screen: Vector2) -> String:
	var best := TAP_REACH
	var found := ""
	for id in SPOTS:
		if action(id)[0] == "":
			continue
		var look: Vector2 = SPOTS[id].look
		for h in [.2, .9, 1.6]:
			var p := Vector3(look.x, h, look.y)
			if cam.is_position_behind(p):
				continue
			var d := cam.unproject_position(p).distance_to(screen)
			if d < best:
				best = d
				found = id
	return found

func _hint_text() -> String:
	match Game.slot:
		"morning":
			return "Head out the door for your shift." if Game.activity_done else "Pick ONE thing this morning (the black gym bag by the door = train with Sonny), then head out the door."
		"evening":
			return "Pick ONE thing tonight%s. The jar on the fridge is always open." % (" (the door = quests around town)" if not Game.quests.is_empty() else "")
		"night":
			return "One last thing, or straight to bed."
	return ""

func use() -> void:
	if busy or near == "" or jar_panel != null:
		return
	var a := action(near)
	var look: Vector2 = SPOTS[near].look
	duff.face(atan2(-(look.x - pos.x), -(look.y - pos.y)))
	match a[1]:
		"jar":
			open_jar()
		"leave":
			Game.note("Leaves for work.")
			main.leave_for_work(false)
		"train":
			Game.note("Leaves early to train with Sonny.")
			main.leave_for_work(true)
		"out":
			main.goto("city")
		"spent":
			Ui.toast(ui, Game.line("morning_spent" if Game.slot == "morning" else "evening_spent"), Color.WHITE, 2.0)
		"act":
			_activity(a[2])
		"sleep":
			_sleep()

func _activity(stat: String) -> void:
	busy = true
	Game.sfx("pickup")
	if stat == "strength":
		duff.strike("jab", .5)
		get_tree().create_timer(.55).timeout.connect(func():
			if is_instance_valid(duff):
				duff.strike("hook", .6)
				Game.sfx("hit"))
	var key := "activity/%s:%s" % [Game.slot, stat]
	var stage := Cal.stage(Game.day)
	if stat == "family" and stage != "baby" and Game.line("family_time/%s/%s" % [stage, Game.slot]) != "":
		key = "family_time/%s/%s" % [stage, Game.slot]
	Ui.toast(ui, Game.line(key), Color.WHITE, 2.4)
	var was := Game.slot
	Game.do_activity(stat, "night" if was == "evening" else "")  # the slot moves on in the same save
	await get_tree().create_timer(2.7).timeout
	if not is_inside_tree():
		return
	busy = false
	match was:
		"evening":
			Ui.toast(ui, Game.line("evening_spent"), Color.WHITE, 2.0)
			_relight()
		"night":
			_sleep()
		_:
			Ui.refresh_top(top)

func _sleep() -> void:
	busy = true
	Game.sfx("whoosh", .8)
	var bill_list := Game.bill_lines()
	var s := Game.end_day()
	var lines := []
	for b in bill_list:
		lines.append("%s: %s" % [b.name, Economy.money(b.amount)])
	var body := Game.line("bills") + "\n\n" + "\n".join(lines)
	body += "\n\nPaid %s. Cash left %s." % [Economy.money(s.paid), Economy.money(Game.cash)]
	if s.owed > 0:
		body += " Still owed: %s." % Economy.money(s.owed)
	body += "\nOctavia's fund: %s." % Economy.money(Game.fund)
	main.goto("story", {"pages": [
		{"title": "BILLS", "body": body, "color": Ui.PLUM},
		{"title": "DAY %d" % Game.day, "body": "%s. Octavia is %s old.%s" % [Cal.label(Game.day), Cal.age_text(Game.day),
			"\nShe's a %s now." % Cal.STAGE_NAMES[Cal.stage(Game.day)].to_lower() if Cal.stage(Game.day) != Cal.stage(Game.day - 1) else ""], "button": "WAKE UP", "color": Ui.TEAL},
	], "next": "home", "bg": Color(.08, .08, .16)})

# ---------------------------------------------------------------- the jar
func open_jar() -> void:
	Game.sfx("cash")
	jar_panel = PanelContainer.new()
	jar_panel.add_theme_stylebox_override("panel", Ui.box_style(Ui.PAPER, 6, 18, 10))
	ui.add_child(jar_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	jar_panel.add_child(v)
	var t := Ui.label(v, "OCTAVIA'S COLLEGE FUND", 36, Ui.RED, 10)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var info := Ui.label(v, "", 26, Ui.INK, 0)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.name = "Info"
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	for amt in [10, 25]:
		Ui.button(row, "+$%d" % amt, func(): _deposit(float(amt)), Ui.GREEN)
	Ui.button(row, "SPARE", func(): _deposit(spare()), Ui.GREEN)
	Ui.button(row, "ALL", func(): _deposit(Game.cash), Ui.GREEN)
	Ui.button(row, "DONE", close_jar, Ui.PLUM)
	_jar_info()
	jar_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	jar_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	jar_panel.grow_vertical = Control.GROW_DIRECTION_BOTH

func _jar_info() -> void:
	var nxt := 0
	for m in Tune.MILESTONES:
		if Game.fund < m:
			nxt = m
			break
	var info: Label = jar_panel.find_child("Info", true, false)
	info.text = "Cash %s   ·   In the jar %s\nNext goal: %s (%s to go)\nBills tonight %s · SPARE keeps that and bus fare" % [
		Economy.money(Game.cash), Economy.money(Game.fund), Economy.money(nxt), Economy.money(maxf(0, nxt - Game.fund)),
		Economy.money(Game.bills_total() + Game.owed)]

## What can go in the jar and still cover tonight's bills and tomorrow's bus.
func spare() -> float:
	return maxf(0.0, Game.cash - Game.bills_total() - Game.owed - Economy.bus_fare(Game.perks))

func _deposit(amount: float) -> void:
	var crossed := Game.deposit(amount)
	Game.sfx("cash", 1.1)
	Ui.refresh_top(top)
	if crossed.is_empty():
		_jar_info()
		return
	close_jar()
	if Game.moment_to_show() > 0:
		main.goto("milestone", {"m": Game.moment_to_show()})

func close_jar() -> void:
	if jar_panel:
		jar_panel.queue_free()
		jar_panel = null
