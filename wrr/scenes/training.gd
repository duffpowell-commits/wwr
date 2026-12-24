extends Node3D
## The pads between the rush and the fight. Sonny calls JAB, HOOK or SLIP; hit LIGHT, HEAVY or DODGE before the ring
## closes. Every pad you hit is HEAT you walk outside with, and enough of them earns the round's move.

const RigActor = preload("res://rig_actor.gd")
const Pad = preload("res://scripts/pad_button.gd")
const CALL_COLORS := {"light": Ui.YELLOW, "heavy": Ui.RED, "dodge": Ui.TEAL}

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
	dr = DrillRules.new(Game.run_seed(), int(Game.night.round))
	GymSet.build(self)
	duff = Art.duff(self, Game.level())
	duff.position = Vector3(-.75, .5, 0)
	duff.face(-PI / 2)
	sonny = Art.actor(self, "sonny")
	sonny.position = Vector3(.85, .5, 0)
	sonny.face(PI / 2)
	GymSet.pads(sonny)
	var cam := Camera3D.new()
	cam.fov = 42
	cam.position = Vector3(0, 2.4, 5.2)
	add_child(cam)
	cam.look_at(Vector3(0, 1.3, 0))
	_build_ui()
	Game.music("mus_edm_kitchen")
	Ui.card(ui, "ROUND %s: THE PADS" % ["ONE", "TWO", "THREE"][int(Game.night.round)], Game.line("pads/%d" % int(Game.night.round)),
		[["GLOVES ON", func():
			started = true
			Game.sfx("tele"), Ui.RED]], Ui.RED)

func can_pause() -> bool:
	return started and not finished

func quit_note() -> String:
	return "Quit, and CONTINUE starts round %d over." % (int(Game.night.round) + 1)

func _build_ui() -> void:
	ui = Ui.layer(self)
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
		Ui.toast(ui, Game.line("pads/hit"), CALL_COLORS[call], .6, .62)
	else:
		Game.sfx("bonk")
		sonny.strike("jab", .5)
		Ui.toast(ui, Game.line("pads/miss"), Color.WHITE, .7, .62)

func _process(dt: float) -> void:
	if started and not finished:
		for a in ["light", "heavy", "dodge"]:
			if Input.is_action_just_pressed(a):
				press(a)
		var before := dr.misses + dr.hits
		dr.step(dt)
		if dr.misses + dr.hits > before and dr.events.size() > 0 and dr.events[-1] == "miss" and dr.current() == "":
			Ui.toast(ui, Game.line("pads/miss"), Color.WHITE, .7, .62)
		dr.events.clear()
		if dr.done():
			_finish()
	score.text = "PADS %d / %d" % [dr.hits, Night.PADS]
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
	Game.turn["pads"] = dr.hits
	var title := "PADS DONE"
	var body := ""
	if dr.passed():
		learned = Moves.LIST[int(Game.night.round)]
		Game.turn["move"] = learned.id
		Game.sfx("achievement")
		title = "NEW MOVE: " + learned.name
		body = Game.line("pads/pass") + "\n\n" + learned.how
	else:
		Game.sfx("sting_ko")
		body = Game.line("pads/fail")
	body += "\n\nPads %d / %d. That's your HEAT when you walk outside." % [dr.hits, Night.PADS]
	Game.note("Pads: %d/%d, learned %s." % [dr.hits, Night.PADS, learned.get("id", "nothing")])
	Ui.card(ui, title, body, [["OUT BACK", func(): main.after_pads(), Ui.TEAL]], Ui.GREEN.darkened(.2) if not learned.is_empty() else Ui.PLUM)
