extends Node3D
## Title: Sonny's ring, and Duff in whatever shape tonight has left him in.

var main: Node
var data := {}
var ui: Control
var words: VBoxContainer
var duff: Node3D

func _ready() -> void:
	GymSet.build(self)
	var on := Game.on_now()
	duff = Art.duff(self, Game.level() if on else 0, 3.0)
	duff.position = Vector3(1.05, GymSet.FLOOR, .2)
	duff.face(PI + 1.0)
	var sonny := Art.actor(self, "sonny", 3.0)
	sonny.position = Vector3(2.75, GymSet.FLOOR, -.75)
	sonny.face(PI - .75)
	GymSet.pads(sonny)
	var cam := Camera3D.new()
	cam.fov = 36
	cam.position = Vector3(.25, 1.75, 5.3)
	add_child(cam)
	cam.look_at(Vector3(.25, 1.35, 0))
	ui = Ui.layer(self)
	var shade := TextureRect.new()  # darker where the words are
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(Ui.INK, .85))
	g.gradient.set_color(1, Color(Ui.INK, 0))
	shade.texture = g
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.anchor_right = .62
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(shade)
	words = VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	ui.add_child(words)
	Ui.label(words, "SHAPE UP,", 92, Ui.YELLOW, 22)
	var second := Ui.label(words, "LINE COOK", 92, Ui.RED, 22)
	words.add_theme_constant_override("separation", -34)
	second.rotation_degrees = -2
	Ui.label(words, "One dinner shift. One old boxer. One soft cook.", 22, Color.WHITE, 8)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 80)
	words.add_child(gap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	words.add_child(row)
	if on:
		Ui.button(row, "CONTINUE", main.night_goes_on, Ui.TEAL, 30)
	Ui.button(row, "START OVER" if on else "START THE SHIFT", _new, Ui.RED, 30)
	var best: Dictionary = Game.night.get("best", {})
	if not best.is_empty():
		var b := Ui.label(ui, "Best night: " + best.grade, 24, Color.WHITE, 8)
		b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 28)
	var small := HBoxContainer.new()
	small.add_theme_constant_override("separation", 12)
	ui.add_child(small)
	for k in [["music", "MUSIC"], ["sfx", "SOUND"]]:
		var b := Ui.button(small, "", _toggle.bind(k[0], k[1]), Ui.PAPER, 18)
		b.name = k[0]
		b.custom_minimum_size = Vector2(124, 46)
		_name(b, k[0], k[1])
	Ui.button(small, "CREDITS", _credits, Ui.PAPER, 18).custom_minimum_size = Vector2(110, 46)
	small.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	small.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var studio := Ui.label(ui, "3i'd Fox Studios", 20, Color.WHITE, 8)
	studio.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	studio.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	Game.music("mus_edm_home")
	ui.resized.connect(_layout)
	_layout()

func _layout() -> void:
	words.reset_size()
	var k := minf(1.0, minf((ui.size.y - 40) / words.size.y, ui.size.x * .52 / words.size.x))
	words.scale = Vector2.ONE * k
	words.position = Vector2(maxf(28, ui.size.x * .04), (ui.size.y - words.size.y * k) / 2 + 10)

func _new() -> void:
	Game.new_night()
	Ui.card(ui, "THE NINTH ROUND, 6 PM", "\n\n".join(Game.lines.open), [["YES, SONNY", main.night_goes_on, Ui.RED]], Ui.RED, "sonny")

func _name(b: Button, key: String, word: String) -> void:
	b.text = "%s: %s" % [word, "ON" if Game.meta[key] else "OFF"]

func _toggle(key: String, word: String) -> void:
	Game.meta[key] = not Game.meta[key]
	Game.save_meta()
	if key == "music":
		Game.muted = not Game.meta.music
		Game.music("")
		Game.music("mus_edm_home")
	_name(ui.find_child(key, true, false), key, word)

func _credits() -> void:
	Ui.card(ui, "CREDITS", Game.line("credits"), [["BACK", func(): pass, Ui.TEAL]], Ui.RED)
