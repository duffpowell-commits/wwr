extends Control
## A round thumb button that answers any finger (touch index), so it works while the other
## thumb holds the stick. Mouse clicks reach it too (the project turns mouse into touch).

signal pressed

var text := "USE"
var color := Ui.YELLOW
var radius := 64.0
var enabled := true
var glow := false
var blocked := Callable()  ## optional: true while something is open on top of it, so the finger belongs to that
var dock := Vector2.ZERO  ## centre offset from the bottom-right corner (0 = place by hand)
var _down := false
var _t := 0.0

func setup(label: String, col: Color, r: float) -> void:
	text = label
	color = col
	radius = r
	size = Vector2(r * 2, r * 2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(dt: float) -> void:
	_t += dt
	if dock != Vector2.ZERO and get_parent() is Control:
		position = (get_parent() as Control).size - dock - size / 2
	if glow:
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or (blocked.is_valid() and blocked.call()):
		return
	if event is InputEventScreenTouch and event.pressed:
		var c := global_position + size / 2
		if event.position.distance_to(c) <= radius + 8:
			var vp := get_viewport()
			fire()
			vp.set_input_as_handled()

func fire() -> void:
	if not enabled:
		return
	_down = true
	queue_redraw()
	pressed.emit()
	if not is_inside_tree():  # the press changed the screen
		return
	await get_tree().create_timer(.09).timeout
	_down = false
	queue_redraw()

func set_label(t: String) -> void:
	if t != text:
		text = t
		queue_redraw()

func set_enabled(on: bool) -> void:
	if on != enabled:
		enabled = on
		queue_redraw()

func _draw() -> void:
	var c := size / 2
	var col := color if enabled else Color(.45, .43, .42)
	if _down:
		col = col.darkened(.25)
	if glow and enabled:
		draw_circle(c, radius + 10 + sin(_t * 8) * 4, Color(1, .9, .3, .55))
	draw_circle(c + Vector2(5, 6), radius, Color(0, 0, 0, .45))
	draw_circle(c, radius, col)
	draw_arc(c, radius, 0, TAU, 40, Ui.INK, 6)
	var fs := int(clampf(radius * .42, 16, 30))
	var lines := text.split("\n")
	for i in lines.size():
		var w := Ui.FONT.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var y := c.y + fs * .35 + (i - (lines.size() - 1) / 2.0) * fs * .95
		var pos := Vector2(c.x - w / 2, y)
		draw_string_outline(Ui.FONT, pos, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Ui.INK if col.get_luminance() < .55 else Color(1, 1, 1, .0))
		draw_string(Ui.FONT, pos, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE if col.get_luminance() < .55 else Ui.INK)
