extends Control
## The apartment's picker: one chip for each thing this slot can go on, all saying what it buys in the same two lines, so
## they can be compared before spending the slot. Tapping a chip walks Duff there and does it: home.gd
## treats a finger on a chip exactly like a finger on the thing itself, because some chips lie in the stick's zone.
## Also Madison's hearts, and a line with the buffs that are already on.

const CHIP := Vector2(262, 72)
const GAP := 8.0
const PINK := Color(.95, .35, .5)

var chips := {}  ## spot -> {"box", "at"}
var near := ""
var on_lbl: Label
var hearts: Control

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	on_lbl = Ui.label(self, "", 18, Ui.YELLOW, 7)
	on_lbl.name = "BuffsOn"
	on_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	on_lbl.position = Vector2(136, 68)  # beside PHONE (home.gd) and under the top bar
	hearts = Control.new()
	hearts.name = "Hearts"
	hearts.size = Vector2(196, 66)
	hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hearts.draw.connect(_draw_hearts)
	add_child(hearts)
	resized.connect(_place)

## Rebuild for the slot. `usable(spot)` says whether the room offers it now.
func refresh(show_chips: bool, usable: Callable) -> void:
	for id in chips:
		chips[id].queue_free()
	chips = {}
	if show_chips:
		for s in Buffs.PICKS.get(Game.slot, []):
			if usable.call(s[0]):
				chips[s[0]] = _chip(s[1])
	var out := []
	for w in [["TODAY", Game.day], ["TOMORROW", Game.day + 1]]:
		if w[0] == "TODAY" and Game.slot == "night":
			continue  # today's are used up
		for id in Buffs.active(Game.buffs, w[1]):
			out.append("%s · %s: %s" % [w[0], Buffs.NAMES[id], Buffs.short(Buffs.day(id))])
	on_lbl.text = "\n".join(out)
	on_lbl.add_theme_constant_override("line_spacing", -8)
	hearts.visible = Game.bond > 0 or Game.day > 1
	hearts.queue_redraw()
	_place()

func _chip(buff: String) -> PanelContainer:
	var b := PanelContainer.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.name = "Pick_" + buff
	b.custom_minimum_size = CHIP
	b.size = CHIP
	add_child(b)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", -5)
	b.add_child(v)
	Ui.label(v, Buffs.NAMES[buff], 19, Ui.YELLOW, 6)
	if buff == "madison":  # time with her always counts toward the next heart, buff or no buff
		var mark := Control.new()
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.draw.connect(func():
			_heart(mark, Vector2(mark.size.x - 14, 14), 11, Ui.INK)
			_heart(mark, Vector2(mark.size.x - 14, 14), 8.5, PINK))
		b.add_child(mark)
	var lines := Buffs.lines(buff)
	if already(buff):
		var kept := lines.filter(func(l): return l not in Buffs.short(Buffs.day(buff)).split(", "))
		lines = kept + ["Already on for %s" % ("today" if Game.buff_day() == Game.day else "tomorrow")]
	for line in lines:
		var l := Ui.label(v, line.left(1).to_upper() + line.substr(1), 15, Color.WHITE, 5)
		l.add_theme_font_override("font", Ui.BODY_FONT)
	_style(b, false)
	return b

func already(buff: String) -> bool:
	return Buffs.active(Game.buffs, Game.buff_day()).has(buff)

func _style(b: PanelContainer, lit: bool) -> void:
	var box := Ui.box_style(Color(.1, .08, .12, .88), 4, 12, 0)
	if lit:
		box.border_color = Ui.YELLOW
	for side in ["left", "right", "top", "bottom"]:
		box.set("content_margin_" + side, 6 if side != "bottom" else 2)
	b.add_theme_stylebox_override("panel", box)

## The pick under a finger, or "".
func pick_at(p: Vector2) -> String:
	if not visible:
		return ""
	for id in chips:
		if chips[id].get_global_rect().has_point(p):
			return id
	return ""

## Light up the chip for the thing he's standing at.
func light(spot: String) -> void:
	if spot == near:
		return
	near = spot
	for id in chips:
		_style(chips[id], id == spot)

## Two by two, on the empty floor between the stick and the USE button, over the hint line.
func _place() -> void:
	# As the camera follows Duff to the right, the jar label approaches the middle.
	var area := Vector2(maxf(1, size.x * .5 - on_lbl.position.x), 0)
	on_lbl.size = area
	on_lbl.set_deferred("size", area)  # recalculate height after the text wraps
	var n := chips.size()
	var cols := 2
	var left := 276.0  # past the stick
	var right := size.x - 206  # short of the USE button
	var wide := minf(CHIP.x, (right - left - GAP) / 2)
	var mid := (left + right) / 2
	var bottom := size.y - 52
	var i := 0
	for id in chips:
		var row := i / cols
		var rows := int(ceil(n / float(cols)))
		chips[id].position = Vector2(mid - wide - GAP / 2 + (i % cols) * (wide + GAP), bottom - (rows - row) * (CHIP.y + GAP) + GAP)
		chips[id].custom_minimum_size.x = wide
		chips[id].size.x = wide
		i += 1
	hearts.position = Vector2(size.x - hearts.size.x - 12, 64)

func _draw_hearts() -> void:
	var have := Game.hearts()
	hearts.draw_style_box(Ui.box_style(Color(.1, .08, .12, .88), 4, 12, 0), Rect2(Vector2.ZERO, hearts.size))
	for i in Tune.HEARTS.size():
		var at := Vector2(24 + i * 37, 24)
		_heart(hearts, at, 15, Ui.INK)
		_heart(hearts, at, 12, PINK if i < have else Color(.34, .28, .36))
	var left := Buffs.to_next(Game.bond)
	var text := "MADISON: ALL FIVE" if left == 0 else "MADISON: NEXT IN %d" % left
	hearts.draw_string(Ui.FONT, Vector2(0, 56), text, HORIZONTAL_ALIGNMENT_CENTER, hearts.size.x, 16, Color.WHITE)

func _heart(on: Control, at: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 28:
		var a := TAU * k / 28.0
		pts.append(at + Vector2(16 * pow(sin(a), 3), -(13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a))) * r / 16.0)
	on.draw_colored_polygon(pts, col)
