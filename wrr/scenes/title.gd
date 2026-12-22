extends Control
## Title: the logo, NEW GAME and CONTINUE.

var main: Node
var data := {}

func _ready() -> void:
	var back := Ui.layer(self, 0)
	var art := TextureRect.new()  # rendered from the game's own models: tools/title_art.tscn
	art.texture = load(Art.data().title_card.texture)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(art)
	var shade := Control.new()  # darkens the left, where the words are
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.draw.connect(func():
		var w := shade.size.x * .72
		var dark := Color(.05, .03, .08, .80)
		shade.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, shade.size.y), Vector2(0, shade.size.y)]),
			PackedColorArray([dark, Color(dark, 0), Color(dark, 0), dark])))
	back.add_child(shade)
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
	var sub := Ui.label(v, "Work the line. Raise the kid. Fight the whole town.", 22, Color.WHITE, 8)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	v.add_child(row)
	Ui.button(row, "NEW GAME", _new, Ui.RED, 32)
	if Game.has_save():
		Ui.button(row, "CONTINUE", _continue, Ui.TEAL, 32)
	if Game.can_new_game_plus():
		Ui.button(row, "NEW GAME+", _new_plus, Ui.PLUM, 32)
	var settings := Ui.button(root, "SETTINGS", _settings, Ui.YELLOW, 20)
	settings.custom_minimum_size = Vector2(130, 48)
	settings.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	var studio := Ui.label(root, "3i'd Fox Studios", 22, Color.WHITE, 8)
	studio.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	Game.music("mus_edm_home")
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 36)
	v.grow_horizontal = Control.GROW_DIRECTION_END
	v.grow_vertical = Control.GROW_DIRECTION_BOTH

func _new() -> void:
	Game.new_game()
	Game.set_slot("morning")
	main.goto("home")

func _new_plus() -> void:
	Game.new_game_plus()
	Game.set_slot("morning")
	main.goto("home")

func _settings() -> void:
	var root: Control = get_child(get_child_count() - 1).get_child(0)
	var labels := func(k: String, on_text: String) -> String:
		return "%s: %s" % [on_text, "ON" if bool(Game.meta.get(k, false)) else "OFF"]
	var toggle := func(k: String) -> void:
		Game.meta[k] = not bool(Game.meta.get(k, false))
		Look.lite = bool(Game.meta.lite)
		Game.muted = not bool(Game.meta.music)
		if Game.muted:
			Game.music("")
		Game.save_meta()
		_settings()
	Ui.card(root, "SETTINGS", "LITE turns off outlines on props, shadows and extra lights for slower phones.\nIt turns itself on if a fight runs slow.%s" % (
		"\n\nFinished %d time%s. Best jar %s." % [int(Game.meta.finished), "" if int(Game.meta.finished) == 1 else "s", Economy.money(float(Game.meta.best_fund))] if int(Game.meta.finished) > 0 else ""),
		[[labels.call("music", "MUSIC"), toggle.bind("music"), Ui.TEAL], [labels.call("sfx", "SOUND"), toggle.bind("sfx"), Ui.TEAL],
		 [labels.call("lite", "LITE"), toggle.bind("lite"), Ui.TEAL], ["DONE", func(): Game.music("mus_edm_home"), Ui.PLUM]], Ui.RED)

func _continue() -> void:
	if Game.load_game():
		main.resume()
