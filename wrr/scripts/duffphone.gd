extends Control
## Duffphone: Duff's phone, opened at home. Two things in it, Messages and Glitch (Duff, Dec 22: "Yes, add Duffphone").
## It never spends a slot or a dollar. Look: panel C of the interface board he approved in November.

signal put_away

const SIZE := Vector2(820, 470)
const CASE := Color(.17, .42, .42)
const SCREEN := Color(.24, .09, .15)
const CARD := Color(.96, .84, .66)
const SAY := Color(1, .98, .93)

var body: Control   ## the case, centred
var page: Control   ## what's on the screen: the home page or Messages
var last_said := "" ## Glitch doesn't say the same thing twice running
var bubble: Label
var more: Button      ## WHAT ELSE?, there when Glitch has more than one thing to say
var msg: Button
var in_messages := false
var read := false  ## he's seen what was waiting in Messages

func _ready() -> void:
	name = "Duffphone"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP  # nothing behind it can be touched
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, .55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	body = Control.new()
	body.size = SIZE
	add_child(body)
	body.draw.connect(_draw_case)
	resized.connect(_lay_out)
	_lay_out()

func _lay_out() -> void:
	var k := minf(1.0, minf(size.x / (SIZE.x + 40), size.y / (SIZE.y + 30)))
	body.scale = Vector2.ONE * k
	body.position = (size - SIZE * k) / 2

func _new_page() -> void:
	if page:
		page.queue_free()
	page = Control.new()
	page.size = SIZE
	body.add_child(page)

# ---------------------------------------------------------------- the home page
func show_home() -> void:
	_new_page()
	in_messages = false
	_label("DUFFPHONE", Vector2(54, 38), 34, Color.WHITE, 8)
	var when := _label("%s  %s" % [Cal.label(Game.day).left(3).to_upper(), Game.slot.to_upper()], Vector2(520, 44), 22, Color(1, .9, .8), 6)
	when.size.x = 160
	when.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var card := Control.new()
	card.name = "Card"
	card.position = Vector2(50, 92)
	card.size = Vector2(470, 330)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(card)
	card.draw.connect(func():
		_fill(card, Ui.INK, 16, Rect2(Vector2.ZERO, card.size))
		_fill(card, CARD, 13, Rect2(Vector2(4, 4), card.size - Vector2(8, 8)))
		card.draw_circle(Vector2(112, 134), 95, Ui.INK)
		_say_box(card, Rect2(222, 104, 226, 196), 176))
	var fox := TextureRect.new()
	fox.texture = load(Art.data().phone.glitch)
	fox.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fox.position = Vector2(22, 44)
	fox.size = Vector2(180, 180)
	fox.material = _round()
	fox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(fox)
	var tag := Ui.label(card, "GLITCH", 44, Ui.YELLOW, 12)
	tag.position = Vector2(240, 24)
	bubble = Ui.label(card, "", 22, Ui.INK, 0)
	bubble.name = "Said"
	bubble.add_theme_font_override("font", Ui.BODY_FONT)
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.position = Vector2(238, 114)
	bubble.custom_minimum_size = Vector2(196, 0)
	bubble.size = Vector2(196, 176)
	more = Ui.button(card, "WHAT ELSE?", ask_glitch, Ui.TEAL, 20)
	more.custom_minimum_size = Vector2(150, 56)
	more.position = Vector2(37, 254)
	ask_glitch()
	msg = _button("MESSAGES", show_messages, Ui.TEAL, Rect2(540, 96, 230, 152))
	msg.add_theme_font_size_override("font_size", 30)
	if Texts.waiting(Game):
		badge(msg, Vector2(212, 8))
	_button("PUT AWAY", close, Ui.PLUM, Rect2(540, 266, 230, 152)).add_theme_font_size_override("font_size", 30)
	if Game.day > 2 and not Game.trying:
		_label(Game.career_summary(), Vector2(54, 426), 20, Color(1, .9, .8), 6)

## A text came in while the phone was in his hand. The page isn't built again: a finger may be on one of its buttons.
func new_text() -> void:
	if in_messages:
		show_messages()
	else:
		badge(msg, Vector2(212, 8))
		ask_glitch()

func ask_glitch() -> void:
	var said := Glitch.next(Game, last_said)
	last_said = said[0]
	bubble.text = said[1]
	more.visible = Glitch.true_lines(Game).size() > 1

# ---------------------------------------------------------------- Messages
func show_messages() -> void:
	_new_page()
	in_messages = true
	read = read or Texts.waiting(Game)
	_button("BACK", show_home, Ui.PLUM, Rect2(52, 38, 110, 52))
	var talk := Texts.thread(Game)
	if not talk.is_empty():
		var face := Ui.face_of("brittany", 60)
		face.position = Vector2(180, 34)
		page.add_child(face)
	_label("BRITTANY" if not talk.is_empty() else "MESSAGES", Vector2(184 if talk.is_empty() else 254, 38), 34, Color.WHITE, 8)
	if talk.is_empty():
		_label("Nobody's texted yet.", Vector2(184, 210), 24, Color(1, .9, .8), 6)
		return
	var y := 106.0
	for m in talk:
		var l := Ui.label(page, m.text, 22, Ui.INK, 0)
		l.add_theme_font_override("font", Ui.BODY_FONT)
		var wide: float = minf(470, Ui.BODY_FONT.get_string_size(m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 4)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(wide, 0)
		l.size = Vector2(wide, 0)
		var tall: float = Ui.BODY_FONT.get_multiline_string_size(m.text, HORIZONTAL_ALIGNMENT_LEFT, wide, 22).y
		var box := Rect2(Vector2(740 - wide if m.me else 72.0, y), Vector2(wide + 28, tall + 24))
		var back := Panel.new()
		back.add_theme_stylebox_override("panel", Ui.box_style(Ui.TEAL.lightened(.35) if m.me else SAY, 4, 16, 0))
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.position = box.position
		back.size = box.size
		page.add_child(back)
		page.move_child(back, l.get_index())
		l.position = box.position + Vector2(14, 11)
		y = box.end.y + 14
	if Texts.waiting(Game):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.position = Vector2(52, 352)
		row.size = Vector2(716, 64)
		page.add_child(row)
		for i in Game.lines.brittany_replies.size():
			Ui.button(row, Game.lines.brittany_replies[i].say, func():
				Texts.reply(Game, i)
				Game.sfx("pickup", 1.4)
				show_messages(), Ui.TEAL, 24)

func close() -> void:
	put_away.emit()
	queue_free()

# ---------------------------------------------------------------- drawing
## A red dot: something's waiting.
static func badge(on: Control, at: Vector2) -> void:
	var dot := Control.new()
	dot.name = "Badge"
	dot.position = at
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.draw.connect(func():
		dot.draw_circle(Vector2.ZERO, 14, Ui.INK)
		dot.draw_circle(Vector2.ZERO, 10, Ui.RED))
	on.add_child(dot)

func _label(t: String, at: Vector2, font: int, c: Color, outline: int) -> Label:
	var l := Ui.label(page, t, font, c, outline)
	l.position = at
	return l

func _button(t: String, what: Callable, c: Color, at: Rect2) -> Button:
	var b := Ui.button(page, t, what, c, 22)
	b.custom_minimum_size = at.size
	b.position = at.position
	b.size = at.size
	return b

static func _fill(on: Control, c: Color, r: int, at: Rect2) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	on.draw_style_box(s, at)

## A speech bubble with its point toward the left at `y`.
static func _say_box(on: Control, at: Rect2, y: float) -> void:
	var x := at.position.x
	_fill(on, Ui.INK, 18, at)
	on.draw_colored_polygon(PackedVector2Array([Vector2(x + 4, y - 18), Vector2(x - 26, y), Vector2(x + 4, y + 18)]), Ui.INK)
	_fill(on, SAY, 15, at.grow(-4))
	on.draw_colored_polygon(PackedVector2Array([Vector2(x + 8, y - 12), Vector2(x - 17, y), Vector2(x + 8, y + 12)]), SAY)

func _draw_case() -> void:
	_fill(body, Ui.INK, 46, Rect2(Vector2(-6, -4), SIZE + Vector2(12, 14)))
	_fill(body, CASE.lightened(.18), 42, Rect2(Vector2.ZERO, SIZE))
	_fill(body, CASE, 42, Rect2(Vector2(0, 8), SIZE - Vector2(0, 8)))
	_fill(body, Ui.INK, 26, Rect2(Vector2(26, 22), SIZE - Vector2(52, 44)))
	_fill(body, SCREEN, 22, Rect2(Vector2(31, 27), SIZE - Vector2(62, 54)))
	for i in 4:
		body.draw_rect(Rect2(Vector2(692 + i * 9, 66 - i * 5), Vector2(6, 6 + i * 5)), Color.WHITE)
	body.draw_rect(Rect2(Vector2(736, 52), Vector2(32, 18)), Color.WHITE, false, 3)
	body.draw_rect(Rect2(Vector2(741, 57), Vector2(15, 8)), Color.WHITE)

static func _round() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; void fragment(){ COLOR = texture(TEXTURE, UV); COLOR.a *= 1.0 - smoothstep(.488, .5, distance(UV, vec2(.5))); }"
	var m := ShaderMaterial.new()
	m.shader = sh
	return m
