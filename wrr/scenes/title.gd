extends Control
## Title: the logo, NEW GAME and CONTINUE.

var main: Node
var data := {}

func _ready() -> void:
	var back := Ui.layer(self, 0)
	var bg := ColorRect.new()
	bg.color = Color(.98, .78, .2)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(bg)
	var burst := Control.new()
	burst.set_anchors_preset(Control.PRESET_FULL_RECT)
	burst.draw.connect(func():
		var c := burst.size / 2
		for i in 24:
			var a := TAU * i / 24.0
			var b := TAU * (i + .5) / 24.0
			burst.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * 1400, c + Vector2.from_angle(b) * 1400]),
				Color(1, 1, 1, .18) if i % 2 == 0 else Color(1, .55, .1, .12)))
	bg.add_child(burst)
	var root := Ui.layer(self)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	root.add_child(v)
	var t1 := Ui.label(v, "WASH, RINSE,", 70, Color.WHITE, 18)
	var t2 := Ui.label(v, "REGRET", 110, Ui.RED, 22)
	for t in [t1, t2]:
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t2.rotation_degrees = -3
	var sub := Ui.label(v, "Work the line. Raise the kid. Fight the whole town.", 24, Ui.INK, 0)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	v.add_child(row)
	Ui.button(row, "NEW GAME", _new, Ui.RED, 32)
	if Game.has_save():
		Ui.button(row, "CONTINUE", _continue, Ui.TEAL, 32)
	var studio := Ui.label(root, "3i'd Fox Studios", 22, Ui.INK, 0)
	studio.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	Game.music("mus_edm_home")
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH

func _new() -> void:
	Game.new_game()
	Game.set_slot("morning")
	main.goto("home")

func _continue() -> void:
	if Game.load_game():
		main.resume()
