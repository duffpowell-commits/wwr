class_name Ui
## Comic-book UI: thick ink borders, punchy colours, big type for a phone held sideways.

const FONT := preload("res://fonts/Baloo2-ExtraBold.ttf")
const BODY_FONT := preload("res://fonts/Nunito-ExtraBold.ttf")
const INK := Color(0.05, 0.035, 0.06)
const PAPER := Color(1.0, 0.96, 0.86)
const YELLOW := Color(1.0, 0.8, 0.2)
const RED := Color(0.91, 0.25, 0.17)
const TEAL := Color(0.13, 0.68, 0.66)
const PLUM := Color(0.47, 0.25, 0.55)
const GREEN := Color(0.36, 0.74, 0.3)

static var _theme: Theme

static func box_style(bg: Color, border := 5, radius := 14, shadow := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = INK
	s.set_border_width_all(border)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, .45)
	s.shadow_size = 0
	s.shadow_offset = Vector2(shadow, shadow)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	if shadow > 0:
		s.shadow_size = 1
	return s

static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = FONT
	t.default_font_size = 26
	t.set_stylebox("normal", "Button", box_style(YELLOW))
	t.set_stylebox("hover", "Button", box_style(YELLOW.lightened(.15)))
	t.set_stylebox("pressed", "Button", box_style(YELLOW.darkened(.2), 5, 14, 2))
	t.set_stylebox("disabled", "Button", box_style(Color(.6, .58, .55)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(st, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(.3, .3, .3))
	t.set_color("font_color", "Label", Color.WHITE)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", 8)
	_theme = t
	return t

static func layer(parent: Node, z := 5) -> Control:
	var cl := CanvasLayer.new()
	cl.layer = z
	parent.add_child(cl)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme()
	cl.add_child(root)
	return root

static func label(parent: Node, text: String, size := 26, color := Color.WHITE, outline := 8) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

static func button(parent: Node, text: String, on_press: Callable, color := YELLOW, size := 28) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	if color != YELLOW:
		b.add_theme_stylebox_override("normal", box_style(color))
		b.add_theme_stylebox_override("hover", box_style(color.lightened(.15)))
		b.add_theme_stylebox_override("pressed", box_style(color.darkened(.2), 5, 14, 2))
		b.add_theme_color_override("font_color", Color.WHITE if color.get_luminance() < .5 else INK)
		b.add_theme_color_override("font_hover_color", Color.WHITE if color.get_luminance() < .5 else INK)
	b.custom_minimum_size = Vector2(150, 64)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b

## A picture at the size its custom_minimum_size gives it, whole.
static func picture(parent: Node, tex: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r

## The order ticket with the game's name on it, slapped down as a new game starts. Taps go straight through it.
static func ticket(parent: Node) -> CanvasLayer:
	var top := CanvasLayer.new()
	top.layer = 60
	parent.add_child(top)
	var room := Control.new()
	room.set_anchors_preset(Control.PRESET_FULL_RECT)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(room)
	var t := picture(room, load(Art.data().title_card.ticket))
	var full := room.get_viewport_rect().size
	t.size = t.texture.get_size() * minf(full.x * .8 / t.texture.get_size().x, full.y * .64 / t.texture.get_size().y)
	t.position = Vector2((full.x - t.size.x) / 2, full.y * .97 - t.size.y - full.y * .06)  # under the morning's first line
	t.pivot_offset = t.size / 2
	t.rotation_degrees = -14
	t.scale = Vector2.ONE * 1.9
	t.modulate.a = 0
	var tw := t.create_tween()
	tw.tween_property(t, "modulate:a", 1.0, .08)
	tw.parallel().tween_property(t, "scale", Vector2.ONE, .16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(t, "rotation_degrees", -4.0, .16)
	tw.tween_callback(func(): top.get_node("/root/Game").sfx("bonk", .7))
	tw.tween_interval(1.1)
	tw.tween_property(t, "position:y", full.y + 40, .3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(top.queue_free)
	return top

## A comic panel in the middle of the screen: a title, body text and buttons.
## `buttons` is an Array of [text, Callable] or [text, Callable, Color].
## Whoever's talking in it has their portrait beside the words: `who`, or worked out from the words (Art.speaker).
static func card(root: Control, title: String, body: String, buttons: Array, accent := RED, who := "", scroll_body := false) -> PanelContainer:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, root.get_meta("dim", .45))  # lighter over a picture that is already shaded (Backdrops)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box_style(PAPER, 6, 18, 10))
	p.custom_minimum_size = Vector2(620, 0)
	dim.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	if title != "":
		var t := label(v, title, 40, accent, 10)
		t.add_theme_color_override("font_outline_color", INK)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var scroll: ScrollContainer
	if body != "":
		var words: Container = v
		if scroll_body:
			scroll = ScrollContainer.new()
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
			v.add_child(scroll)
			words = scroll
		var face := face_of(who if who != "" else Art.speaker(body), FACE)
		if face:  # the card gets wider, so the words wrap just as they would without it
			var portrait_row := HBoxContainer.new()
			portrait_row.add_theme_constant_override("separation", 20)
			words.add_child(portrait_row)
			words = portrait_row
			words.add_child(face)
		var b := label(words, body, 24, INK, 0)
		b.add_theme_font_override("font", BODY_FONT)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(580, 0)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if face else HORIZONTAL_ALIGNMENT_CENTER
		if face:
			b.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			b.size_flags_vertical = Control.SIZE_FILL
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	for spec in buttons:
		button(row, spec[0], func():
			if scroll_body and dim.is_queued_for_deletion():
				return
			dim.queue_free()
			spec[1].call(), spec[2] if spec.size() > 2 else YELLOW)
	dim.set_meta("card", true)
	if scroll != null:
		var fit := _fit_scroll_card.bind(dim, p, scroll)
		dim.resized.connect(fit, CONNECT_DEFERRED)
		fit.call_deferred()
	return p

## Keep title and button row in the viewport while long receipts scroll in between.
static func _fit_scroll_card(dim: Control, panel: PanelContainer, scroll: ScrollContainer) -> void:
	var chrome := panel.get_combined_minimum_size().y - scroll.get_combined_minimum_size().y
	scroll.custom_minimum_size.y = maxf(0, dim.size.y - chrome - 32)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)

const FACE := 150.0       ## a portrait on a card
const SMALL_FACE := 62.0  ## and beside a line that pops up

## Somebody's portrait, `size` square, or null if they haven't got one. Octavia's is the age she is today.
static func face_of(who: String, size: float) -> TextureRect:
	var tex := Art.portrait(who, Cal.stage(Game.day)) if who != "" else null
	if tex == null:
		return null
	var t := TextureRect.new()
	t.name = "Face"
	t.set_meta("who", who)
	t.texture = tex
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = Vector2(size, size)
	t.size = Vector2(size, size)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## A line that pops up mid-screen for a moment ("SONNY: Behind!").
static func toast(root: Control, text: String, color := YELLOW, seconds := 2.2, y := 0.24) -> Label:
	var l := label(root, text, 30, color, 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_back(l)
	var edge := FightWords.MARGIN * 2
	var words := FONT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, root.size.x * .8 - edge, 30)
	var box := Vector2(minf(words.x + edge + 2, root.size.x * .8), 0)
	l.size = box
	l.set_deferred("size", box)  # a new label is still as wide as its text on one line: it wraps from the next moment on
	var tall := words.y + (roundi(words.y / FONT.get_height(30)) - 1) * l.get_theme_constant("line_spacing")
	l.position = Vector2((root.size.x - box.x) / 2, root.size.y * y if y >= 0 else root.size.y * (1 + y) - tall)
	var who := Art.speaker(text)
	var face := face_of(who, SMALL_FACE) if text.begins_with(who.to_upper()) else null
	if face:
		l.add_child(face)
		face.position = Vector2(-SMALL_FACE - 8, (tall - SMALL_FACE) / 2)
		l.position.x += (SMALL_FACE + 8) / 2
	return _come_and_go(l, seconds)

## Solid dark behind the letters, so a sign or a room's own label can't show through them.
static func _back(l: Label) -> void:
	var back := box_style(INK, 0, 8, 0)
	back.set_content_margin_all(0)
	back.content_margin_left = FightWords.MARGIN
	back.content_margin_right = FightWords.MARGIN
	l.add_theme_stylebox_override("normal", back)

## The same, on one line inside `room`: in the middle of the screen if it can be, and smaller if it has to be.
static func toast_in(root: Control, text: String, color: Color, seconds: float, room: Rect2) -> Label:
	var l := label(root, text, FightWords.line_size(text, room.size.x), color, 10)
	_back(l)
	l.size = l.get_combined_minimum_size()
	l.position.x = clampf((root.size.x - l.size.x) / 2, room.position.x, maxf(room.position.x, room.end.x - l.size.x))
	l.position.y = room.position.y + (room.size.y - l.size.y) / 2
	return _come_and_go(l, seconds)

static func _come_and_go(l: Label, seconds: float) -> Label:
	var tw := l.create_tween()
	l.scale = Vector2(.8, .8)
	l.pivot_offset = l.size / 2
	tw.tween_property(l, "scale", Vector2.ONE, .12)
	tw.tween_interval(seconds)
	tw.tween_property(l, "modulate:a", 0.0, .3)
	tw.tween_callback(l.queue_free)
	return l

## Top strip: day, slot, cash, college fund.
static func top_bar(root: Control) -> Label:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", box_style(Color(.1, .08, .12, .88), 4, 12, 0))
	bar.position = Vector2(12, 10)
	root.add_child(bar)
	var l := label(bar, "", 24, Color.WHITE, 6)
	l.name = "Text"
	refresh_top(l)
	return l

static func refresh_top(l: Label) -> void:
	l.text = "DAY %d · %s · %s     CASH %s     JAR %s" % [Game.day, Cal.label(Game.day),
		Cal.SLOT_NAMES.get(Game.slot, ""), Economy.money(Game.cash), Economy.money(Game.fund)]

## Finds a visible Button by its text and presses it (autoplay and tests).
static func press(root: Node, text: String) -> bool:
	for b in root.find_children("*", "Button", true, false):
		var btn := b as Button
		if btn.is_visible_in_tree() and not btn.disabled and btn.text.to_upper() == text.to_upper():
			btn.pressed.emit()
			return true
	return false
