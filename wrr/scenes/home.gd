extends Node3D
## The apartment, for the morning, evening and night slots. Walk to something and press USE:
## one activity per slot (Persona style), the college-fund jar on the counter is always open,
## the door leads to work in the morning and the bed ends the day at night.

const RigActor = preload("res://rig_actor.gd")
const Stick = preload("res://scripts/stick.gd")
const Pad = preload("res://scripts/pad_button.gd")
const Picker = preload("res://scripts/picker.gd")
const Nursery = preload("res://scripts/nursery.gd")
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
var quit_btn: Button
var bot_move := Vector2.ZERO  ## autoplay steers here instead of the thumb
var jar_panel: Control
var tap_target := ""  ## a spot the player tapped in the room: Duff walks there, then USEs it
var _taps := {}  ## finger index -> press point, for presses outside the stick that may be taps
var tap_time := 0.0
var mark: Node3D  ## first morning only: points at the gym bag
var asked_skip := false
const Duffphone = preload("res://scripts/duffphone.gd")
var duffphone: Control  ## Duffphone, while it's open
var phone_btn: Button
var _put_away := -9999
var _buzzed := false  ## Brittany's text came while Duffphone was open
var phone: Control  ## Brittany's text, up until he answers it or puts it away
var picker: Control  ## what each pick buys, Madison's hearts, and the buffs already on
const HOME_USE_REACH := 1.15
const HOME_FIXTURE_REACH := 1.5  ## bed, jar, door: both the prop and its walk-to point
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
	elif first_morning():
		pos = Vector2(-3.75, -0.85)  # beside the gym bag, so the big button starts on Sonny
	cam = Camera3D.new()
	cam.fov = 48
	add_child(cam)
	_build_ui()
	_relight()
	var open := {"morning": "morning_open", "evening": "evening_open", "night": "night_open"}
	if not data.get("quiet", false):
		var line := Game.home_line(open.get(Game.slot, "morning_open"))
		if first_morning():  # one row, however long the line is: START HERE is right under it
			Ui.toast_in(ui, line, Color.WHITE, 2.6, Rect2(20, ui.size.y * .13, ui.size.x - 40, 46))
		else:
			Ui.toast(ui, line, Color.WHITE, 2.6, .25)  # under PHONE and Madison's hearts
		if Texts.due(Game):
			get_tree().create_timer(3.2).timeout.connect(func():
				if is_instance_valid(ui):
					_phone_buzz())
	Game.music("mus_edm_home")
	Game.save_game()
	if Game.slot == "morning" and not data.get("quiet", false):
		var t := Game.start_day()
		if Game.day > 2:
			get_tree().create_timer(.4).timeout.connect(func():
				if is_instance_valid(ui):
					Ui.toast(ui, "TODAY: %s\n%s" % [t.title, t.text], Ui.YELLOW, 3.0, .36))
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
			Ui.card(ui, e.title, c.line, [["NICE", func():
				busy = false
				if e.has("photo"):
					main.goto("milestone", {"event": e.id, "caption": e.photo, "title": e.title})
				elif Game.moment_to_show() > 0:
					main.goto("milestone", {"m": Game.moment_to_show()})]], Ui.TEAL, Art.speaker(c.line, e.get("who", ""))), Ui.GREEN])
	Ui.card(ui, e.title, e.body, buttons, Ui.PLUM, e.get("who", ""))

# ---------------------------------------------------------------- set
func _build_room() -> void:
	env = Look.world(self, Color(.12, .1, .14), Color(.75, .72, .8), .55)
	sun = Look.sun(self, -50, -25, Color(1, .95, .85), 1.1)
	var stage := Cal.stage(Game.day)
	window_mat = Rooms.apartment(self, stage).window
	# crib + Octavia
	var crib := Nursery.crib(self, Vector3(-3.7, 0, -2.85), stage == "baby")
	if stage != "baby":
		crib.visible = false
		if stage != "college":  # in college she's away; the play corner stays as she left it
			var kid := Look.kid(self, stage, Vector3(-3.6, 0, -2.6))
			kid.rotation_degrees.y = 200  # her model faces -Z like the cast; turn her to the room
			if Look.OctaviaMoves.on(kid):
				Look.OctaviaMoves.on(kid).at_home(func(): return duff)  # she waves or bounces now and then, and when he comes over
	# the college fund jar on the kitchenette, where everything in this apartment points
	var jk := SetKit.new()
	Rooms.jar(jk, Vector3.ZERO, clampf(.18 + Game.fund / 6000.0, .18, .95))
	var jar := jk.done(self, 1.6)
	jar.name = "Jar"
	jar.position = Vector3(2.75, .985, -2.8)
	Look.label(self, "COLLEGE\nFUND", Vector3(2.75, 1.85, -2.7), 44, Ui.YELLOW)
	# W6 frying pan with its lid on the counter
	Look.model(self, PROPS + "kenney/food/frying-pan.glb", Vector3(2.3, 1.0, -3.0), 120, .45, {}, 1.6, true)
	Look.model(self, PROPS + "kenney/food/frying-pan-lid.glb", Vector3(2.3, 1.05, -3.05), 0, .45, {}, 1.6, true)
	_fridge_photos()
	Look.label(self, "TOWN", Vector3(-4.7, 2.55, -0.1), 48, Color.WHITE).name = "DoorSign"  # work in the morning, quests in the evening (Duff: "It shouldn't read work 24/7, maybe just town?")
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
		var at := Vector3(3.68 + (i % 3) * .27, 1.90 - int(i / 3) * .3, -2.565)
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
	stick.hold_at = func(p: Vector2) -> bool: return cam != null and target_at(p) != ""  # the gym bag and some chips sit in the stick zone
	stick.on_tap = tap
	stick.blocked = func() -> bool: return busy or jar_panel != null  # a phone, a card or the jar is up
	stick.steer_started.connect(func(): _taps.clear())  # steering voids taps waiting outside the stick too
	use_btn = Pad.new()
	use_btn.setup("USE", Ui.YELLOW, 78)
	use_btn.dock = Vector2(120, 120)
	ui.add_child(use_btn)
	use_btn.pressed.connect(use)
	use_btn.blocked = stick.blocked
	hint = Ui.label(ui, "", 22, Color.WHITE, 7)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	picker = Picker.new()
	ui.add_child(picker)
	_refresh_picker()
	quit_btn = Ui.button(ui, "SAVE & QUIT", save_and_quit, Ui.PLUM, 18)
	var quit := quit_btn
	quit.custom_minimum_size = Vector2(120, 44)
	quit.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	phone_btn = Ui.button(ui, "PHONE", open_phone, Ui.TEAL, 18)
	phone_btn.custom_minimum_size = Vector2(112, 48)
	phone_btn.size = phone_btn.custom_minimum_size
	phone_btn.position = Vector2(12, 72)  # under the top bar, which reaches right across a 16:9 phone late in the game
	phone_btn.visible = not first_morning()  # one thing at a time on a brand-new player's first morning
	_phone_dot()

## The chips stay away on a brand-new player's first morning (one thing to learn at a time) and once the slot is spent.
func _refresh_picker() -> void:
	picker.refresh(not Game.activity_done and not first_morning(), func(id): return action(id)[0] != "")

## What USE does at a spot in this slot: [button label, kind, stat]. Empty label = nothing.
func action(id: String) -> Array:
	var spent := Game.activity_done
	match [Game.slot, id]:
		[_, "jar"]: return ["COLLEGE\nFUND", "jar", ""]
		["morning", "door"]:
			return ["DAY\nOFF", "day_off", ""] if Game.can_take_day_off() else ["GO TO\nWORK", "leave", ""]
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
	near = nearest_spot()
	picker.light(near)
	picker.visible = not busy and jar_panel == null
	if is_instance_valid(phone):
		phone.visible = picker.visible
	if near != "" and not busy and jar_panel == null:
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
	_point_at_gym()
	hint.text = _hint_text()
	hint.size = Vector2(ui.size.x, 30)
	hint.position = Vector2(0, ui.size.y - 46)
	if tap_target != "" and SPOTS[tap_target].at.distance_to(pos) <= .2:
		var id := tap_target
		tap_target = ""
		use(id)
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
			if target_at(event.position) != "":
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
	var id := target_at(at)
	if id != "":
		tap_target = id
		tap_time = 0.0

## What a finger here means: the chip it's on, else the thing in the room it's on.
func target_at(p: Vector2) -> String:
	if (is_instance_valid(phone) and phone.visible and phone.get_global_rect().has_point(p)) or Time.get_ticks_msec() < _put_away + 500:
		return ""  # that finger is on Brittany's text (or was, a double tap), not on the door behind it
	var chip: String = picker.pick_at(p) if picker else ""
	return chip if chip != "" else spot_at(p)

## Brittany texts. It stays up until it's answered or closed, and closed means she tries again tomorrow evening.
func _phone_buzz() -> void:
	if not Texts.due(Game):
		return
	var fresh := not Texts.waiting(Game)  # she tries again each evening: that one is in Messages already
	Texts.arrive(Game)
	_phone_dot()
	Game.sfx("pickup", 1.4)
	if is_instance_valid(duffphone):  # it's in his hand: it lands there, and waits outside if he puts the phone away without looking
		if fresh:
			duffphone.new_text()
		_buzzed = true
	else:
		_show_text()

func _show_text() -> void:
	phone = PanelContainer.new()
	phone.name = "BrittanyText"
	phone.mouse_filter = Control.MOUSE_FILTER_STOP
	phone.add_theme_stylebox_override("panel", Ui.box_style(Color(.1, .08, .12, .92), 4, 12, 0))
	phone.position = Vector2(136, 66)  # beside the PHONE button it came in on
	ui.add_child(phone)
	var v := VBoxContainer.new()
	phone.add_child(v)
	var said := HBoxContainer.new()
	said.add_theme_constant_override("separation", 12)
	v.add_child(said)
	said.add_child(Ui.face_of("brittany", Ui.SMALL_FACE))
	Ui.label(said, Game.line("brittany_text"), 21, Ui.TEAL.lightened(.45), 6)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for b in [["TEXT BACK", _text_back, Ui.TEAL], ["NOT NOW", _put_phone_away, Ui.PLUM]]:
		Ui.button(row, b[0], b[1], b[2], 20).custom_minimum_size = Vector2(130, 48)

func _put_phone_away() -> void:
	_put_away = Time.get_ticks_msec()
	phone.queue_free()

func _text_back() -> void:
	if busy or jar_panel != null:
		return
	phone.queue_free()
	open_phone(true)

## Duffphone in his hand. The room waits: no walking, no slot spent.
func open_phone(messages := false) -> void:
	if busy or jar_panel != null or is_instance_valid(duffphone):
		return
	busy = true
	tap_target = ""
	_taps.clear()  # a finger already down in the room means nothing any more
	if is_instance_valid(phone):
		phone.queue_free()
	duffphone = Duffphone.new()
	ui.add_child(duffphone)
	duffphone.put_away.connect(func():
		_put_away = Time.get_ticks_msec()
		busy = false
		_phone_dot()
		if _buzzed and not duffphone.read and Texts.waiting(Game):
			_show_text()
		_buzzed = false)
	Game.sfx("pickup", 1.2)
	if messages:
		duffphone.show_messages()
	else:
		duffphone.show_home()

func _phone_dot() -> void:
	var dot := phone_btn.get_node_or_null("Badge")
	if dot:
		dot.name = "Old"
		dot.queue_free()
	if Texts.waiting(Game):
		Duffphone.badge(phone_btn, Vector2(104, 4))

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

## A brand-new player's first morning, until they've trained or left: Sonny's gym is the tutorial.
func first_morning() -> bool:
	return Game.slot == "morning" and Game.day == 1 and not Game.activity_done and int(Game.meta.get("finished", 0)) == 0

func _point_at_gym() -> void:
	var on := first_morning() and not busy
	if on and mark == null:
		mark = load("res://scripts/coach_mark.gd").new()
		add_child(mark)
	if mark == null:
		return
	mark.visible = on
	get_node("DoorSign").visible = not on
	if on:
		mark.point(Vector3(SPOTS.gym.look.x, .95, SPOTS.gym.look.y), SPOTS.gym.at, "START HERE")
	use_btn.glow = on and near == "gym"
	use_btn.color = Color(.66, .62, .60) if on and near == "door" else Ui.YELLOW

## Heading out on the first morning without training: ask once, because it's the only tutorial.
func _ask_skip() -> void:
	asked_skip = true
	busy = true
	Ui.card(ui, "SONNY'S WAITING", "Five minutes in his ring and you'll know how to throw a punch. You'll want that tonight.", [
		["TRAIN FIRST", func():
			busy = false
			Game.note("Leaves early to train with Sonny.")
			main.leave_for_work(true), Ui.YELLOW],
		["SKIP IT", func():
			busy = false
			Game.note("Leaves for work.")
			main.leave_for_work(false), Ui.TEAL]], Ui.RED)

func _hint_text() -> String:
	if first_morning():
		return "Start with the black gym bag: tap it to go train with Sonny. Work can wait five minutes."
	match Game.slot:
		"morning":
			return "Head out the door for your shift." if Game.activity_done else "Pick ONE for today, then head out the door."
		"evening":
			return "Pick ONE tonight. It helps you tomorrow. The jar on the counter is always open."
		"night":
			return "One last thing for tomorrow, or straight to bed."
	return ""

## Both HUD/keyboard and tap resolve a live, reachable action, not last frame's highlighted spot.
func spot_distance(id: String) -> float:
	var d: float = SPOTS[id].at.distance_to(pos)
	if id in ["bed", "jar", "door"]:
		d = minf(d, SPOTS[id].look.distance_to(pos))
	return d

func spot_reach(id: String) -> float:
	return HOME_FIXTURE_REACH if id in ["bed", "jar", "door"] else HOME_USE_REACH

func nearest_spot() -> String:
	var found := ""
	var best := INF
	for id in SPOTS:
		var d := spot_distance(id)
		if d <= spot_reach(id) and d < best and action(id)[0] != "":
			found = id
			best = d
	return found

func use(id := "") -> void:
	if busy or jar_panel != null:
		return
	var target := nearest_spot() if id == "" else id
	if target == "" or action(target)[0] == "" or spot_distance(target) > spot_reach(target):
		return
	tap_target = ""
	var a := action(target)
	var look: Vector2 = SPOTS[target].look
	duff.face(atan2(-(look.x - pos.x), -(look.y - pos.y)))
	match a[1]:
		"jar":
			open_jar()
		"leave":
			if first_morning() and not asked_skip:
				_ask_skip()
				return
			Game.note("Leaves for work.")
			main.leave_for_work(false)
		"day_off":
			_offer_day_off()
		"train":
			Game.note("Leaves early to train with Sonny.")
			main.leave_for_work(true)
		"out":
			main.goto("city")
		"spent":
			var key := "morning_spent" if Game.slot == "morning" else "evening_spent"
			Ui.toast(ui, Game.home_line(key) if Game.slot == "evening" else Game.line(key), Color.WHITE, 2.0)
		"act":
			_activity(a[2])
		"sleep":
			_sleep()

func _offer_day_off() -> void:
	busy = true
	var choice_open := [true]
	var family_label := "FAMILY OUTING" if Cal.stage(Game.day) == "kid" else "FAMILY TIME"
	var body := "Rest gives +%d Bond. %s gives +%d Family. Either one takes the whole day, so there's no shift pay. Bills are still due tonight.\n\nTake shift for the usual pay." % [
		Tune.DAY_OFF_GAIN, family_label.capitalize(), Tune.DAY_OFF_GAIN]
	if Game.day_off_short() > 0:
		body = body.replace("Bills are still due tonight.", "You'd be %s short on tonight's bills, and that carries over to tomorrow." % Economy.money(Game.day_off_short()))
	Ui.card(ui, "DAY OFF", body,
		[["REST", _choose_day_off.bind("rest", choice_open), Ui.PLUM],
		[family_label, _choose_day_off.bind("family", choice_open), Ui.TEAL],
		["TAKE SHIFT", _choose_day_off.bind("shift", choice_open), Ui.RED]], Ui.PLUM)

func _choose_day_off(choice: String, choice_open: Array) -> void:
	if not choice_open[0]:
		return
	choice_open[0] = false
	if not Game.can_take_day_off():
		busy = false
		return
	if choice == "shift":
		main.leave_for_work(false)
		return
	var hearts := Game.hearts()
	if not Game.take_day_off(choice):
		busy = false
		Ui.toast(ui, "Choice could not be saved. Try again.", Ui.YELLOW)
		return
	await Kept.wait(self)
	if not is_inside_tree():
		return
	_relight()
	_refresh_picker()
	Ui.refresh_top(top)
	var stat := "bond" if choice == "rest" else "family"
	var title := "REST" if choice == "rest" else ("FAMILY OUTING" if Cal.stage(Game.day) == "kid" else "FAMILY TIME")
	Ui.card(ui, title, _activity_line(stat, "evening") + "\n\nNo shift pay today. The usual bills are due at bedtime.",
		[["CONTINUE", _finish_day_off.bind(hearts), Ui.TEAL]], Ui.PLUM)

func _finish_day_off(previous_hearts: int) -> void:
	if Game.hearts() > previous_hearts:
		Game.sfx("achievement")
		await _heart_card()
	if is_inside_tree():
		busy = false

func _activity_line(stat: String, when: String) -> String:
	var key := "activity/%s:%s" % [when, stat]
	var stage := Cal.stage(Game.day)
	if stat == "family" and stage != "baby" and Game.line("family_time/%s/%s" % [stage, when]) != "":
		key = "family_time/%s/%s" % [stage, when]
	return Game.home_line(key)  # both sets of evening words, day by day

func _activity(stat: String) -> void:
	busy = true
	Game.sfx("pickup")
	if stat == "strength":
		duff.strike("jab", .5)
		get_tree().create_timer(.55).timeout.connect(func():
			if is_instance_valid(duff):
				duff.strike("hook", .6)
				Game.sfx("hit"))
	Ui.toast(ui, _activity_line(stat, Game.slot), Color.WHITE, 2.4)
	var was := Game.slot
	var hearts := Game.hearts()
	Game.do_activity(stat, "night" if was == "evening" else "")  # the slot moves on in the same save
	await get_tree().create_timer(2.7).timeout
	if not is_inside_tree():
		return
	_refresh_picker()
	if Game.hearts() > hearts:
		Game.sfx("achievement")
		await _heart_card()
		if not is_inside_tree():
			return
	busy = false
	match was:
		"evening":
			Ui.toast(ui, Game.home_line("evening_spent"), Color.WHITE, 2.0)
			_relight()
		"night":
			_sleep()
		_:
			Ui.refresh_top(top)

## A new heart: say plainly what it brought.
func _heart_card() -> void:
	var read := [false]
	Ui.card(ui, "MADISON: HEART %d" % Game.hearts(), Buffs.heart_text(Game.hearts()), [["NICE", func(): read[0] = true]], Ui.PLUM, "madison")
	while not read[0] and is_inside_tree():
		await get_tree().process_frame

func _sleep() -> void:
	busy = true
	Game.sfx("whoosh", .8)
	var bill_list := Game.bill_lines()
	var carried := Game.owed
	var s := Game.end_day()
	var lines := []
	for b in bill_list:
		lines.append("%s: %s" % [b.name, Economy.money(b.amount)])
	if carried > 0:
		lines.append("Carried over: %s" % Economy.money(carried))
	var body := Game.line("bills") + "\n\n" + "\n".join(lines)
	body += "\n\nPaid %s. Cash left %s." % [Economy.money(s.paid), Economy.money(Game.cash)]
	if s.owed > 0:
		body += " Still owed: %s." % Economy.money(s.owed)
	body += "\nOctavia's fund: %s." % Economy.money(Game.fund)
	main.goto("story", {"pages": [
		{"title": "BILLS", "body": body, "color": Ui.PLUM, "backdrop": "home_bills", "scroll_body": true},
		{"title": "DAY %d" % Game.day, "body": "%s. Octavia is %s old.%s" % [Cal.label(Game.day), Cal.age_text(Game.day),
			"\nShe's a %s now." % Cal.STAGE_NAMES[Cal.stage(Game.day)].to_lower() if Cal.stage(Game.day) != Cal.stage(Game.day - 1) else ""] + _today_line(), "button": "WAKE UP", "color": Ui.TEAL, "who": "octavia", "backdrop": "home_morning"},
	], "next": "home", "bg": Color(.08, .08, .16)})

## Last night's picks, on the morning card.
func _today_line() -> String:
	var on := Buffs.summary(Game.buffs, Game.day)
	return "" if on == "" else "\n\nHELPING YOU TODAY\n" + on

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
	var info: Label = jar_panel.find_child("Info", true, false)
	info.text = "Cash %s   ·   In the jar %s\n%s\nBills tonight %s · SPARE keeps that and bus fare" % [
		Economy.money(Game.cash), Economy.money(Game.fund), Economy.goal_line(Game.fund),
		Economy.money(Game.bills_total() + Game.owed)]

## What can go in the jar and still cover tonight's bills and tomorrow's bus.
func spare() -> float:
	return Game.spare()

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

## Leaves only once tonight's really saved. If the file couldn't be written, or this browser keeps nothing, he stays home
## and gets told: everything he's done is still here, so he can try again.
func save_and_quit() -> void:
	if quit_btn.disabled:
		return  # one tap is plenty, and it stays shut while the card below is up
	quit_btn.disabled = true
	Game.save_game()
	var kept: int = await Kept.wait(self, false)  # a failed one gets the card below
	if not is_inside_tree():
		return
	if kept in [Kept.YES, Kept.LATE]:
		main.goto("title")
		return
	busy = true
	var stay := func():
		busy = false
		quit_btn.disabled = false
	Ui.card(ui, "NOT SAVED", Kept.WORDS[kept], ([["TRY AGAIN", func():
		stay.call()
		save_and_quit(), Ui.TEAL]] if kept == Kept.FAILED else []) + [["STAY HERE", stay], ["QUIT ANYWAY", main.goto.bind("title"), Ui.PLUM]], Ui.RED)
