extends Node3D
## The walk home: a street fight at the bus stop. Draws FightRules, feeds it the stick and the
## LIGHT / HEAVY / DODGE / GRAB / FINISH buttons. Winning or losing never touches money or the job.

const RigActor = preload("res://rig_actor.gd")
const Stick = preload("res://scripts/stick.gd")
const Pad = preload("res://scripts/pad_button.gd")
const FOES := [
	{"name": "SIR SENDS-IT-BACK", "model": "sendback", "pos": Vector2(3.2, 0.2), "hp": 55.0},
	{"name": "COUPON CLIPPER", "model": "coupon", "pos": Vector2(4.4, 1.7), "hp": 45.0},
	{"name": "PARKING LOT PETE", "model": "camper", "pos": Vector2(4.8, -1.6), "hp": 45.0},
]
const WEAPONS := [{"kind": "lid", "name": "TRASH CAN LID", "pos": Vector2(-2.6, -1.4)}]
const POW := ["POW!", "WHAM!", "BAM!", "CRACK!", "THWACK!", "OOF!"]

var main: Node
var data := {}
var f: FightRules
var duff: Node3D
var foe_actors: Array = []
var weapon_nodes: Array = []
var cam: Camera3D
var ui: Control
var bars: Control
var stick
var btn := {}
var started := false
var over := false
var shake := 0.0
var hitstop := 0.0
var rings: Array = []
var held_lid: Node3D
var bot_move := Vector2.ZERO
var bot_driven := false
var _last_state := ""
var _cam_focus := Vector3.ZERO

func _ready() -> void:
	f = FightRules.new(FOES, WEAPONS, Game.strength, Game.day * 131 + 7)
	Look.world(self, Color(.05, .05, .12), Color(.35, .38, .62), .7)
	Look.sun(self, -55, 30, Color(.55, .62, 1.0), .45)
	_build_street()
	duff = RigActor.make(self, "duff", 1.8)
	Look.skin(duff, 3.0)
	for spec in FOES:
		var a := RigActor.make(self, spec.model, 1.78)
		Look.skin(a, 3.0)
		foe_actors.append(a)
		var torus := TorusMesh.new()
		torus.inner_radius = .5
		torus.outer_radius = .62
		var r := Look.mesh(self, torus, Vector3.ZERO, Ui.RED, false, false)
		r.visible = false
		rings.append(r)
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	_build_ui()
	_sync(0.0)
	Game.music("mus_edm_night")
	Ui.card(ui, "BUS STOP BRAWL", "Three of them. One of you. A trash can lid with your name on it.\n\nLIGHT for combos, HEAVY knocks down, DODGE rolls through a swing (watch for the red ring), GRAB picks up the lid. Hit enough and FINISH lights up.",
		[["PUT 'EM UP", func():
			started = true
			Game.sfx("tele"), Ui.RED]], Ui.RED)

func _build_street() -> void:
	Look.box(self, Vector3(22, .2, 9), Vector3(0, -.1, .5), Color(.2, .2, .25), false)  # asphalt
	for x in range(-9, 10, 3):
		Look.box(self, Vector3(1.4, .01, .14), Vector3(x, .005, 2.2), Color(.95, .82, .3), false)  # lane dashes
	Look.box(self, Vector3(22, .2, 1.6), Vector3(0, .05, -4.2), Color(.55, .55, .6))  # sidewalk
	Look.box(self, Vector3(22, .22, .18), Vector3(0, .06, -3.38), Color(.75, .75, .78))  # curb
	# storefronts
	var colors := [Color(.55, .25, .3), Color(.3, .35, .55), Color(.45, .4, .3), Color(.3, .45, .4), Color(.5, .3, .5)]
	for i in 5:
		var x := -9.0 + i * 4.5
		Look.box(self, Vector3(4.4, 5.5, .4), Vector3(x, 2.75, -5.3), colors[i])
		var w := Look.box(self, Vector3(2.6, 1.4, .1), Vector3(x, 1.6, -5.05), Color(1, .85, .45))
		(w.material_override as ShaderMaterial).set_shader_parameter("lit", 0.0)
		Look.box(self, Vector3(4.4, .3, .5), Vector3(x, 3.0, -5.0), Color(.15, .15, .18))
	var sign_lbl := Look.label(self, "FIGHT NIGHT EVERY NIGHT", Vector3(0, 4.05, -5.0), 70, Ui.RED.lightened(.2))
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	# street lamps
	for x in [-6.0, 0.0, 6.0]:
		Look.cyl(self, .07, 4.0, Vector3(x, 2.0, -3.7), Color(.2, .22, .25))
		Look.box(self, Vector3(.6, .15, .35), Vector3(x, 4.0, -3.5), Color(.2, .22, .25))
		Look.lamp(self, Vector3(x, 3.6, -2.8), Color(1, .82, .5), 2.2, 7.5)
	# bus stop shelter
	Look.box(self, Vector3(2.8, .08, 1.0), Vector3(7.2, 2.4, -4.0), Color(.3, .5, .55))
	Look.box(self, Vector3(2.8, 2.3, .06), Vector3(7.2, 1.2, -4.5), Color(.6, .8, .85))
	Look.box(self, Vector3(2.0, .1, .45), Vector3(7.2, .5, -4.2), Color(.4, .3, .2))
	var bus := Look.label(self, "BUS", Vector3(5.6, 2.8, -3.5), 50, Color.WHITE)
	bus.modulate = Ui.TEAL.lightened(.4)
	# dumpster, trash can (the lid is the weapon)
	Look.box(self, Vector3(1.8, 1.2, 1.0), Vector3(-7.2, .6, -3.0), Color(.2, .45, .3))
	Look.box(self, Vector3(1.9, .12, 1.1), Vector3(-7.2, 1.25, -3.0), Color(.15, .35, .22))
	for w in f.weapons:
		Look.cyl(self, .3, .75, Vector3(w.pos.x - .1, .37, w.pos.y - .55), Color(.6, .62, .65))
		var lid := _lid()
		lid.position = Vector3(w.pos.x, .05, w.pos.y)
		add_child(lid)
		weapon_nodes.append(lid)

func _lid() -> Node3D:
	var n := Node3D.new()
	Look.cyl(n, .34, .05, Vector3.ZERO, Color(.72, .74, .78))
	Look.cyl(n, .05, .08, Vector3(0, .06, 0), Color(.5, .5, .55), false)
	return n

# ---------------------------------------------------------------- HUD
func _build_ui() -> void:
	ui = Ui.layer(self)
	bars = Control.new()
	bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.draw.connect(_draw_bars)
	ui.add_child(bars)
	stick = Stick.new()
	ui.add_child(stick)
	var specs := [
		["light", "LIGHT", Ui.YELLOW, 70, Vector2(118, 118)],
		["heavy", "HEAVY", Ui.RED, 54, Vector2(258, 82)],
		["dodge", "DODGE", Ui.TEAL, 52, Vector2(96, 262)],
		["grab", "GRAB", Ui.GREEN, 44, Vector2(230, 222)],
		["finisher", "FINISH", Ui.PLUM, 50, Vector2(360, 140)],
	]
	for s in specs:
		var b = Pad.new()
		b.setup(s[1], s[2], s[3])
		b.dock = s[4]
		ui.add_child(b)
		b.pressed.connect(press.bind(s[0]))
		btn[s[0]] = b

func press(action: String) -> void:
	if not started or over:
		return
	var ok := false
	match action:
		"light": ok = f.light()
		"heavy": ok = f.heavy()
		"dodge": ok = f.dodge(stick.value if not bot_driven else bot_move)
		"grab": ok = f.grab()
		"finisher": ok = f.finisher()
	if ok:
		_animate_duff(action)

func _animate_duff(action: String) -> void:
	match action:
		"light":
			duff.strike("hook" if f.duff.combo == 3 else "jab", Tune.LIGHT_TIME)
			Game.sfx("swing", 1.2)
		"heavy":
			duff.strike("kick", Tune.HEAVY_TIME)
			Game.sfx("swing", .8)
		"dodge":
			duff.strike("dodge", Tune.DODGE_TIME)
			Game.sfx("roll")
		"grab":
			Game.sfx("pickup")
			Ui.toast(ui, "GOT THE LID!", Ui.GREEN.lightened(.3), .8, .3)
		"finisher":
			duff.strike("kick", Tune.FINISH_TIME)
			Game.sfx("achievement")
			Ui.toast(ui, "FINISHER!", Ui.PLUM.lightened(.4), 1.0, .2)
			Engine.time_scale = .45
			get_tree().create_timer(.35, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

func _process(dt: float) -> void:
	if not is_instance_valid(duff):
		return
	if hitstop > 0:
		hitstop -= dt
		return
	var move: Vector2 = bot_move if bot_driven else stick.value
	if started and not over:
		if Input.is_action_just_pressed("light"): press("light")
		if Input.is_action_just_pressed("heavy"): press("heavy")
		if Input.is_action_just_pressed("dodge"): press("dodge")
		if Input.is_action_just_pressed("grab"): press("grab")
		if Input.is_action_just_pressed("finisher"): press("finisher")
		f.step(dt, move)
		for e in f.take_events():
			_on_event(e)
		if f.result != "":
			_end()
	_sync(dt)

func _on_event(e: String) -> void:
	var p := e.split(":")
	match p[0]:
		"hit":
			var i := int(p[1])
			var a: Node3D = foe_actors[i]
			var big := int(p[2]) >= 15
			Game.sfx("hit", randf_range(.9, 1.15))
			_pow(a.position + Vector3(0, 1.6, 0), big)
			hitstop = .07 if big else .035
			shake = .25 if big else .12
		"ko":
			var i := int(p[1])
			foe_actors[i].strike("ko")
			Game.sfx("sting_ko")
			Ui.toast(ui, "%s IS DOWN!" % FOES[i].name, Ui.YELLOW, 1.0, .3)
		"finisher_hit":
			var i := int(p[1])
			foe_actors[i].strike("flyup")
			shake = .5
			hitstop = .12
			_pow(foe_actors[i].position + Vector3(0, 1.8, 0), true)
		"duff_hurt":
			duff.strike("hit", Tune.DUFF_HURT_TIME)
			Game.sfx("hurt")
			shake = .2
		"windup":
			Game.sfx("tele", 1.3)
		"dodged":
			Ui.toast(ui, "SLIPPED IT!", Ui.TEAL.lightened(.4), .7, .34)
		"weapon_break":
			Game.sfx("bonk")
			Ui.toast(ui, "THE LID GAVE OUT", Color.WHITE, 1.0, .3)
		"lose":
			duff.play("ko", true)

func _pow(at: Vector3, big: bool) -> void:
	var l := Look.label(self, POW[randi() % POW.size()], at + Vector3(randf_range(-.3, .3), 0, .3), 90 if big else 64,
		Ui.YELLOW if big else Color.WHITE)
	l.rotation_degrees.z = randf_range(-14, 14)
	l.no_depth_test = true
	var tw := l.create_tween()
	l.scale = Vector3.ONE * .4
	tw.tween_property(l, "scale", Vector3.ONE * 1.15, .08)
	tw.tween_property(l, "scale", Vector3.ONE, .06)
	tw.tween_interval(.25)
	tw.tween_property(l, "modulate:a", 0.0, .2)
	tw.tween_callback(l.queue_free)

func _sync(dt: float) -> void:
	var d: Dictionary = f.duff
	duff.position = Vector3(d.pos.x, 0, d.pos.y)
	var yaw := atan2(-d.face.x, -d.face.y)
	if d.state in ["light", "heavy", "finisher"]:
		duff.face(yaw)
	else:
		duff.turn_to(yaw)
	if d.state == "idle" or d.state == "walk":
		var m: Vector2 = bot_move if bot_driven else stick.value
		duff.move_at(m.limit_length(1.0).length() * Tune.DUFF_SPEED if d.state == "walk" else 0.0)
	for i in f.foes.size():
		var fo: Dictionary = f.foes[i]
		var a: Node3D = foe_actors[i]
		var target := Vector3(fo.pos.x, 0, fo.pos.y)
		var speed := a.position.distance_to(target) / maxf(dt, .001)
		a.position = target
		if fo.state != "ko":
			a.turn_to(atan2(-fo.face.x, -fo.face.y))
		match fo.state:
			"windup":
				if a.current != "jab":
					a.strike("jab", Tune.FOE_WINDUP + Tune.FOE_STRIKE_TIME)
			"hurt":
				if a.current != "hit":
					a.strike("hit", Tune.FOE_HURT)
			"down":
				if a.current not in ["flail", "flyup", "hit"]:
					a.strike("flail", Tune.FOE_DOWN)
			"ko", "held":
				pass
			_:
				a.move_at(speed if dt > 0 else 0.0)
		rings[i].visible = fo.state == "windup"
		if rings[i].visible:
			rings[i].position = target + Vector3(0, .04, 0)
			rings[i].scale = Vector3.ONE * (1.0 + (1.0 - fo.t / Tune.FOE_WINDUP) * .4)
	for wi in f.weapons.size():
		var w: Dictionary = f.weapons[wi]
		weapon_nodes[wi].visible = not w.held
	if not d.weapon.is_empty() and held_lid == null:
		held_lid = _lid()
		held_lid.rotation_degrees.x = 80
		add_child(held_lid)
	elif d.weapon.is_empty() and held_lid:
		held_lid.queue_free()
		held_lid = null
	if held_lid:
		var side := Vector3(d.face.y, 0, -d.face.x) * -.35
		held_lid.position = duff.position + side + Vector3(d.face.x, 0, d.face.y) * .35 + Vector3(0, 1.0, 0)
		held_lid.rotation.y = yaw
	# buttons
	btn.finisher.glow = f.finisher_target() >= 0
	btn.finisher.set_enabled(f.finisher_target() >= 0)
	btn.grab.set_enabled(d.weapon.is_empty() and f.nearest_weapon() != null)
	btn.grab.set_label("GRAB" if d.weapon.is_empty() else "LID x%d" % d.weapon.uses)
	# camera: 3/4 view along the street, framing Duff and the fight
	var c := Vector3(d.pos.x, 0, d.pos.y)
	var n := 1
	for fo in f.foes:
		if fo.state != "ko":
			c += Vector3(fo.pos.x, 0, fo.pos.y)
			n += 1
	c /= n
	c = c.lerp(Vector3(d.pos.x, 0, d.pos.y), .4)
	_cam_focus = c if _cam_focus == Vector3.ZERO else _cam_focus.lerp(c, minf(1, dt * 3))
	shake = maxf(0, shake - dt)
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * .25
	cam.position = _cam_focus + Vector3(0, 4.6, 8.2) + jitter
	cam.look_at(_cam_focus + Vector3(0, .9, 0))
	bars.queue_redraw()

func _draw_bars() -> void:
	var d: Dictionary = f.duff
	var w := 300.0
	_bar(Vector2(16, 14), w, 26, d.hp / Tune.DUFF_HP, Ui.GREEN, "DUFF")
	_bar(Vector2(16, 48), w * .8, 16, d.heat / 100.0, Ui.PLUM.lightened(.25) if d.heat >= 100 else Ui.YELLOW, "HEAT")
	for i in f.foes.size():
		var fo: Dictionary = f.foes[i]
		if fo.state == "ko":
			continue
		var head: Vector3 = foe_actors[i].position + Vector3(0, 2.15, 0)
		if cam.is_position_behind(head):
			continue
		var sp := cam.unproject_position(head)
		_bar(sp - Vector2(50, 0), 100, 12, fo.hp / fo.max, Ui.RED, "")

func _bar(at: Vector2, w: float, h: float, frac: float, col: Color, text: String) -> void:
	bars.draw_rect(Rect2(at - Vector2(4, 4), Vector2(w + 8, h + 8)), Ui.INK)
	bars.draw_rect(Rect2(at, Vector2(w, h)), Color(.25, .2, .25))
	bars.draw_rect(Rect2(at, Vector2(w * clampf(frac, 0, 1), h)), col)
	if text != "":
		bars.draw_string_outline(Ui.FONT, at + Vector2(8, h - 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * .9), 5, Ui.INK)
		bars.draw_string(Ui.FONT, at + Vector2(8, h - 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * .9), Color.WHITE)

func _end() -> void:
	over = true
	Engine.time_scale = 1.0
	var won := f.result == "win"
	Game.sfx("win" if won else "sting_ko")
	if won:
		duff.strike("toss", 1.4)
	Game.fight_over(won)
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():
		return
	var body := Game.line("fight_win" if won else "fight_lose")
	body += "\n\nStrength %d. Cash %s (untouched). Jar %s." % [Game.strength, Economy.money(Game.cash), Economy.money(Game.fund)]
	Ui.card(ui, "K.O.!" if won else "LIGHTS OUT", body, [["GO HOME", func():
		Game.set_slot("evening")
		main.goto("home"), Ui.TEAL]], Ui.GREEN.darkened(.2) if won else Ui.RED)
