extends Node3D
## Sonny Dutton's training at The Ninth Round (a morning activity): a pad drill. Sonny calls JAB,
## HOOK or SLIP; hit LIGHT, HEAVY or DODGE before the ring closes. Training always builds Strength;
## pass the drill and Sonny teaches the next move Strength allows.

const RigActor = preload("res://rig_actor.gd")
const Pad = preload("res://scripts/pad_button.gd")
const CALL_COLORS := {"light": Ui.YELLOW, "heavy": Ui.RED, "dodge": Ui.TEAL}
const PROPS := "res://models/props/dojo/"
const GYM := {"chrome": Color(.42, .44, .48), "mirror": Color(.38, .47, .52), "paper": Color(.50, .46, .38), "leatherBlack": Color(.16, .14, .17), "leather": Color(.44, .13, .11), "timber": Color(.42, .27, .16), "gold": Color(.56, .42, .16)}  ## the dojo pack's bare whites and greys, brought down to Duff's palette
const RING_SCALE := .82  ## the pack ring's canvas is 0.61 m up; this puts it at 0.5 m (the fighters' floor)

var main: Node
var data := {}
var dr: DrillRules
var duff: Node3D
var sonny: Node3D
var ui: Control
var prompt: Control
var score: Label
var started := false
var finished := false
var btn := {}
var learned := {}

func _ready() -> void:
	dr = DrillRules.new(Game.day * 31 + Game.run_seed, Tune.DRILL_COUNT, Game.day)
	Look.world(self, Color(.1, .08, .1), Color(.75, .7, .72), .6)
	Look.sun(self, -55, -30, Color(1, .95, .88), 1.0)
	Look.lamp(self, Vector3(0, 3.6, 0), Color(1, .9, .7), 1.4, 8)
	_build_ring()
	duff = Art.actor(self, "duff")
	FightReactions.teach(duff, "duff")  # what he drills is what he does out there
	duff.position = Vector3(-.75, .5, 0)
	duff.face(-PI / 2)
	sonny = Art.actor(self, "sonny")
	sonny.position = Vector3(.85, .5, 0)
	sonny.face(PI / 2)
	for hand in ["LeftHand", "RightHand"]:
		var pad := Node3D.new()
		var pk := SetKit.new()
		pk.box(Vector3(.16, .24, .08), Vector3.ZERO, "leather", Color(1.5, .46, .36), Vector3.ZERO, .035)
		pk.cyl(.05, .012, Vector3(0, 0, .042), "cloth", PropShapes.CREAM * 1.6, Vector3(90, 0, 0), -1, 14, "flat")
		pk.done(pad)
		add_child(pad)
		sonny.attach(hand, pad, Transform3D(Basis.IDENTITY, Vector3(0, .08, .02)))
	var cam := Camera3D.new()
	cam.fov = 42
	cam.position = Vector3(0, 2.4, 5.2)
	add_child(cam)
	cam.look_at(Vector3(0, 1.3, 0))
	_build_ui()
	Game.music("mus_edm_kitchen")
	Ui.card(ui, "SONNY'S GYM", Game.line("sonny_training/intro") + "\n\nJAB = LIGHT   ·   HOOK = HEAVY   ·   SLIP = DODGE",
		[["GLOVES ON", func():
			started = true
			Game.sfx("tele"), Ui.RED]], Ui.RED)

func _build_ring() -> void:
	Rooms.gym(self)
	# W12 boxing ring (CC0): scaled so its canvas is at 0.5 m, where Duff and Sonny stand
	Look.model(self, PROPS + "boxing-ring.glb", Vector3(0, 0, -.3), 0, RING_SCALE,
		{"ironDark": Color(.17, .22, .34), "canvas": Color(.50, .455, .40), "blue": Color(.13, .37, .40), "red": Color(.52, .12, .10), "rope": Color(.55, .17, .13), "steel": Color(.40, .42, .46)})
	Look.model(self, PROPS + "corner-stool.glb", Vector3(2.15, .5, -2.45), -45, 1.0, GYM)
	Look.model(self, PROPS + "ring-bell.glb", Vector3(-3.3, 0, -2.6), 30, 1.0, GYM)
	# W13 heavy bag + W14 gym dressing around the ring
	Look.model(self, PROPS + "heavy-bag.glb", Vector3(3.75, 0, -1.2), 0, 1.0, GYM)
	Look.model(self, PROPS + "mirror-wall.glb", Vector3(5.6, 0, -3.38), 0, .8, GYM)
	Look.model(self, PROPS + "weight-rack.glb", Vector3(4.6, 0, -2.7), 0, 1.0, GYM)
	Look.model(self, PROPS + "flat-bench.glb", Vector3(4.3, 0, .6), 90, 1.0, GYM)
	Look.model(self, PROPS + "dumbbell-set.glb", Vector3(-3.6, 0, -1.4), 90, 1.0, GYM)
	Look.model(self, PROPS + "kettlebells.glb", Vector3(-3.5, 0, .3), 80, 1.0, GYM)

func _build_ui() -> void:
	ui = Ui.layer(self)
	var top := Ui.top_bar(ui)
	Ui.refresh_top(top)
	score = Ui.label(ui, "", 26, Color.WHITE, 8)
	score.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	score.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	prompt = Control.new()
	prompt.set_anchors_preset(Control.PRESET_FULL_RECT)
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt.draw.connect(_draw_prompt)
	ui.add_child(prompt)
	for s in [["light", "JAB", Ui.YELLOW, 70, Vector2(118, 118)], ["heavy", "HOOK", Ui.RED, 58, Vector2(262, 84)],
			["dodge", "SLIP", Ui.TEAL, 56, Vector2(100, 262)]]:
		var b = Pad.new()
		b.setup(s[1], s[2], s[3])
		b.dock = s[4]
		ui.add_child(b)
		b.pressed.connect(press.bind(s[0]))
		btn[s[0]] = b

func can_pause() -> bool:
	return started and not finished

func quit_note() -> String:
	return "Quit, and CONTINUE starts this round over."

func press(action: String) -> void:
	if not started or finished:
		return
	var call := dr.current()
	var r := dr.press(action)
	if r == "":
		return
	duff.strike({"light": "jab", "heavy": "hook", "dodge": "dodge"}[action], .45)
	if r == "hit":
		Game.sfx("hit", 1.2)
		sonny.strike("hit", .4)
		Ui.toast(ui, Game.line("sonny_training/hit"), CALL_COLORS[call], .6, .62)
	else:
		Game.sfx("bonk")
		sonny.strike("jab", .5)
		Ui.toast(ui, Game.line("sonny_training/miss"), Color.WHITE, .7, .62)

func _process(dt: float) -> void:
	if started and not finished:
		for a in ["light", "heavy", "dodge"]:
			if Input.is_action_just_pressed(a):
				press(a)
		var before := dr.misses + dr.hits
		dr.step(dt)
		if dr.misses + dr.hits > before and dr.events.size() > 0 and dr.events[-1] == "miss" and dr.current() == "":
			Ui.toast(ui, Game.line("sonny_training/miss"), Color.WHITE, .7, .62)
		dr.events.clear()
		if dr.done():
			_finish()
	score.text = "PADS %d / %d" % [dr.hits, Tune.DRILL_COUNT]
	prompt.queue_redraw()

func _draw_prompt() -> void:
	var c := dr.current()
	if c == "" or finished:
		return
	var center := Vector2(prompt.size.x * .2, prompt.size.y * .42)
	var col: Color = CALL_COLORS[c]
	prompt.draw_circle(center, 92, Color(0, 0, 0, .55))
	prompt.draw_arc(center, 40 + 50 * dr.left(), 0, TAU, 48, col, 10)
	var text: String = DrillRules.CALLS[c]
	var fs := 56
	var w := Ui.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	prompt.draw_string_outline(Ui.FONT, center + Vector2(-w / 2, 20), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Ui.INK)
	prompt.draw_string(Ui.FONT, center + Vector2(-w / 2, 20), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

func _finish() -> void:
	finished = true
	Game.done_today.append("trained")
	Game.do_activity("strength", "", "gym")
	var title := "DRILL DONE"
	var body := ""
	if dr.passed():
		learned = Game.learn_next()
		if learned.is_empty():
			body = Game.line("sonny_training/nothing")
		else:
			Game.sfx("achievement")
			title = "NEW MOVE: " + learned.name
			body = Game.line("sonny_training/pass") + "\n\n" + learned.how
	else:
		Game.sfx("sting_ko")
		body = Game.line("sonny_training/fail")
	body += "\n\nPads %d / %d. Strength %d." % [dr.hits, Tune.DRILL_COUNT, Game.strength]
	Game.note("Training: %d/%d pads, learned %s." % [dr.hits, Tune.DRILL_COUNT, learned.get("id", "nothing")])
	await Kept.wait(self)
	if not is_inside_tree():
		return
	Ui.card(ui, title, body, [["TO THE KITCHEN", func(): main.advance(), Ui.TEAL]], Ui.GREEN.darkened(.2) if not learned.is_empty() else Ui.PLUM)
