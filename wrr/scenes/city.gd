extends Control
## The city map (evening): pick where to spend the evening. The town is a picture (tools/town_model.gd, rendered by
## tools/backdrop_art.gd) with a live sign on each district; tapping one opens its quests in the drawer at the side. Each
## open quest shows its next step; every district but Downtown is a bus ride away. Picking one spends the evening's activity.

const MARGIN := 12.0
const ROW := 70.0            ## a quest's button, at least
const GAP := 8
const SHUT := Color(.07, .04, .13, .66)

var main: Node
var data := {}
var root: Control
var art: TextureRect
var shade: Control
var title: Label
var bar: Control
var home: Button
var drawer: PanelContainer
var head: PanelContainer
var list: ScrollContainer
var rows: VBoxContainer
var more: Control            ## the arrow that says the list goes on
var drawer_room := 0.0       ## how tall the drawer may be
var signs := {}              ## district -> its sign on the map
var marks := {}              ## where each district is in the picture (data/city_marks.json, written with it)
var open := ""               ## the district in the drawer
var board := []

func _ready() -> void:
	marks = JSON.parse_string(FileAccess.get_file_as_string("res://data/city_marks.json"))
	board = Quests.board(Game)
	var back := Ui.layer(self, 0)
	var bg := ColorRect.new()  # shows only if the picture is missing
	bg.color = Color(.93, .88, .75)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(bg)
	art = TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Backdrops.has("city_map"):
		art.texture = load(Backdrops.path("city_map"))
	back.add_child(art)
	shade = Control.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.draw.connect(_draw_shade)
	back.add_child(shade)
	root = Ui.layer(self)
	title = Ui.label(root, "WHERE TONIGHT?", 40, Ui.RED, 16)
	bar = Ui.top_bar(root).get_parent()
	bar.name = "TopBar"
	for did in Quests.data().districts:
		_hang(did)
	_build_drawer()
	home = Ui.button(root, "STAY HOME", func(): main.goto("home", {"quiet": true}), Ui.PLUM, 24)
	open_district(_first_open())
	root.resized.connect(_layout)
	drawer.minimum_size_changed.connect(func(): _fit_rows.call_deferred())  # the blurb has wrapped
	_layout()
	await get_tree().process_frame
	if is_inside_tree():
		_layout()  # the labels know how wide they are now
	Game.music("mus_edm_neighborhood")

func _color(did: String) -> Color:
	var c: Array = Quests.district(did).color
	return Color(c[0], c[1], c[2])

func _quests(did: String) -> Array:  # tonight's first, then the ones that have to wait
	var here := board.filter(func(e): return e.quest.district == did)
	return here.filter(func(e): return e.blocked == "") + here.filter(func(e): return e.blocked != "")

func _first_open() -> String:
	for can in [true, false]:
		for did in Quests.data().districts:
			if _quests(did).any(func(e): return e.blocked == "" or not can):
				return did
	return "downtown"

# ---------------------------------------------------------------- the signs
func _hang(did: String) -> void:
	var b := Ui.button(root, Quests.district(did).name, open_district.bind(did), _color(did), 24)
	b.custom_minimum_size = Vector2(0, 52)
	signs[did] = b
	if not Game.districts.has(did):
		var shut := PanelContainer.new()  # a board nailed across the bottom of the sign
		shut.name = "Closed"
		var st := Ui.box_style(Ui.PAPER, 4, 6, 3)
		st.content_margin_top = 0
		st.content_margin_bottom = 0
		st.content_margin_left = 10
		st.content_margin_right = 10
		shut.add_theme_stylebox_override("panel", st)
		shut.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shut.rotation_degrees = -4
		b.add_child(shut)
		Ui.label(shut, "CLOSED", 17, Ui.RED, 0)
		return
	var n := _quests(did).filter(func(e): return e.blocked == "").size()
	if n > 0:  # how many things there are to do there tonight
		var dot := PanelContainer.new()
		dot.name = "Count"
		var st := Ui.box_style(Ui.YELLOW, 4, 16, 0)
		st.set_content_margin_all(0)
		dot.add_theme_stylebox_override("panel", st)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.custom_minimum_size = Vector2(32, 32)
		b.add_child(dot)
		var l := Ui.label(dot, str(n), 18, Ui.INK, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _paint_signs() -> void:
	for did in signs:
		var on: bool = did == open
		var c := _color(did) if Game.districts.has(did) else _color(did).lerp(Color(.3, .27, .33), .62)
		for state in ["normal", "hover", "pressed"]:
			var st := Ui.box_style(c.lightened(.12) if on else c, 5, 12, 2 if on else 6)
			if on:
				st.border_color = Ui.YELLOW
			signs[did].add_theme_stylebox_override(state, st)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			signs[did].add_theme_color_override(state, Color.WHITE)
		signs[did].add_theme_color_override("font_outline_color", Ui.INK)
		signs[did].add_theme_constant_override("outline_size", 8)

# ---------------------------------------------------------------- the drawer
func _build_drawer() -> void:
	drawer = PanelContainer.new()
	drawer.name = "Drawer"
	var paper := Ui.box_style(Ui.PAPER, 6, 16, 8)
	paper.set_content_margin_all(12)
	drawer.add_theme_stylebox_override("panel", paper)
	root.add_child(drawer)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	drawer.add_child(v)
	head = PanelContainer.new()
	v.add_child(head)
	var name_ := Ui.label(head, "", 27, Color.WHITE, 8)
	name_.name = "Name"
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var blurb := Ui.label(v, "", 17, Ui.INK, 0)
	blurb.name = "Blurb"
	blurb.add_theme_font_override("font", Ui.BODY_FONT)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list = ScrollContainer.new()
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(list)
	var grip := Ui.box_style(Ui.INK, 0, 5, 0)
	grip.set_content_margin_all(5)
	var slot := Ui.box_style(Color(Ui.INK, .14), 0, 5, 0)
	slot.set_content_margin_all(5)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		list.get_v_scroll_bar().add_theme_stylebox_override(state, grip)
	list.get_v_scroll_bar().add_theme_stylebox_override("scroll", slot)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", GAP)
	list.add_child(rows)
	more = Control.new()
	more.name = "More"
	more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	more.draw.connect(func():
		more.draw_circle(Vector2.ZERO, 17, Ui.INK, true, -1, true)
		more.draw_circle(Vector2.ZERO, 13, Ui.YELLOW, true, -1, true)
		more.draw_colored_polygon(PackedVector2Array([Vector2(-7, -4), Vector2(7, -4), Vector2(0, 7)]), Ui.INK))
	root.add_child(more)
	list.get_v_scroll_bar().value_changed.connect(_look_for_more)
	list.get_v_scroll_bar().changed.connect(_look_for_more)

## Open a district's page: its name, what's there, and its quests, the ones he can do tonight first.
func open_district(did: String) -> void:
	open = did
	var dist := Quests.district(did)
	var in_town: bool = Game.districts.has(did)
	var strip := Ui.box_style(_color(did), 5, 12, 0)
	strip.content_margin_top = 0
	strip.content_margin_bottom = 0
	head.add_theme_stylebox_override("panel", strip)
	(head.get_node("Name") as Label).text = dist.name + ("" if in_town else "  (CLOSED)")
	(drawer.find_child("Blurb", true, false) as Label).text = dist.blurb if in_town else "Opens when the jar hits a bigger milestone."
	for old in rows.get_children():
		rows.remove_child(old)
		old.queue_free()
	for entry in _quests(did):
		var label: String = "%s\n%s" % [entry.quest.name, entry.step.title]
		if entry.blocked != "":
			label += "\n(" + entry.blocked + ")"
		var b := Ui.button(rows, label, _go.bind(entry.quest.id), Ui.YELLOW if entry.blocked == "" else Color(.7, .68, .64), 20 if entry.blocked == "" else 16)
		b.add_theme_constant_override("line_spacing", -4 if entry.blocked == "" else -7)
		b.add_theme_color_override("font_disabled_color", Color(.16, .13, .17))
		b.disabled = entry.blocked != ""
		b.mouse_filter = Control.MOUSE_FILTER_PASS  # a finger that starts on a button still scrolls the list
		for state in ["normal", "hover", "pressed", "disabled"]:
			var st: StyleBoxFlat = b.get_theme_stylebox(state).duplicate()
			st.content_margin_top = 0
			st.content_margin_bottom = 0
			st.content_margin_left = 8
			st.content_margin_right = 8
			st.shadow_offset = Vector2(4, 4)
			b.add_theme_stylebox_override(state, st)
	list.scroll_vertical = 0
	_paint_signs()
	_fit_rows()
	shade.queue_redraw()

## Whole buttons in the list, however tall the screen: nothing sliced through the middle of a word when it opens, and
## no more paper than the quests need.
func _fit_rows() -> void:
	var rest := drawer.get_combined_minimum_size().y - list.get_combined_minimum_size().y  # the name, the blurb and the edges
	var tall := drawer_room - rest
	var n := maxf(1, floorf((tall + GAP) / (ROW + GAP)))
	var high := floorf(clampf((tall + GAP) / n - GAP, ROW, 100))
	for b in rows.get_children():
		b.custom_minimum_size = Vector2(0, high)
	var seen := mini(rows.get_child_count(), int(n))
	drawer.size.y = rest + maxf(0, seen * (high + GAP) - GAP) + (5 if seen > 0 else 0)
	more.position = Vector2(drawer.position.x + drawer.size.x / 2, drawer.position.y + drawer.size.y - 2)
	_look_for_more.call_deferred()

## An arrow on the drawer's lower edge while there are quests further down.
func _look_for_more(_at := 0.0) -> void:
	var s := list.get_v_scroll_bar()
	more.visible = s.max_value > s.page + 2 and s.value < s.max_value - s.page - 4

# ---------------------------------------------------------------- the screen
func _layout() -> void:
	var full := root.size
	if full.x < 1 or full.y < 1:
		return
	title.reset_size()
	bar.reset_size()
	title.position = Vector2(20, 6)
	bar.position = Vector2(title.position.x + title.size.x + 18, 12)
	var top := bar.position.y + bar.size.y + 10
	if bar.position.x + bar.size.x > full.x - MARGIN:  # late in the game the bar needs the whole width of a 16:9 phone
		bar.position = Vector2(MARGIN, 10)
		top = bar.position.y + bar.size.y + 10
		title.position.y = top - 8
	home.reset_size()
	var wide := clampf(full.x * .36, 340, 420)
	drawer.position = Vector2(full.x - wide - MARGIN - 6, top)
	home.position = Vector2(full.x - MARGIN - 6 - wide, full.y - MARGIN - home.size.y)
	home.size.x = wide
	drawer_room = home.position.y - 14 - top
	drawer.size.x = wide
	_fit_rows.call_deferred()
	# the town: as big as it can be beside the drawer, and always over the whole screen
	var pic := art.texture.get_size() if art.texture else Vector2(1408, 896)
	var town := Rect2(_mark(marks.values()[0].sign), Vector2.ZERO)
	for did in marks:
		for q in marks[did].ground:
			town = town.expand(_mark(q))
	town = town.intersection(Rect2(0, 0, 1, 1))
	var room := Rect2(0, top, drawer.position.x, full.y - top)
	var k := maxf(minf(room.size.x / (town.size.x * pic.x), room.size.y / (town.size.y * pic.y)), maxf(full.x / pic.x, full.y / pic.y))
	art.size = pic * k
	art.position = (room.get_center() - town.get_center() * art.size).clamp(full - art.size, Vector2.ZERO)
	_place_signs(room)
	shade.queue_redraw()

func _mark(q: Array) -> Vector2:
	return Vector2(q[0], q[1])

func _spot(q: Array) -> Vector2:
	return _mark(q) * art.size + art.position

## Each sign over its district, inside the map's part of the screen and off the question and each other.
func _place_signs(room: Rect2) -> void:
	var taken: Array = [title.get_rect().grow(4), bar.get_rect().grow(4)]
	for did in signs:
		var b: Button = signs[did]
		b.reset_size()
		var foot := 16.0 if b.has_node("Closed") else 0.0
		var need := b.size + Vector2(20, foot + 12)
		var lo := Vector2(MARGIN, room.position.y + 8)
		var hi := Vector2(room.end.x - need.x - 4, room.end.y - need.y - 4)
		var at := (_spot(marks[did].sign) - b.size / 2).clamp(lo, hi)
		for step in 40:  # up or down until it's clear
			var tries := [at + Vector2(0, step * 8), at - Vector2(0, step * 8)].filter(func(p): return p.clamp(lo, hi) == p and not taken.any(func(t): return t.intersects(Rect2(p, need))))
			if not tries.is_empty():
				at = tries[0]
				break
		b.position = at.round()
		taken.append(Rect2(b.position, need))
		if b.has_node("Closed"):
			var shut: Control = b.get_node("Closed")
			shut.reset_size()
			shut.position = Vector2((b.size.x - shut.size.x) / 2, b.size.y - 13)
		if b.has_node("Count"):
			b.get_node("Count").position = Vector2(b.size.x - 20, -12)

## The shut districts are dark.
func _draw_shade() -> void:
	for did in marks:
		if not Game.districts.has(did):
			var pts: Array = marks[did].ground.map(_spot)
			var mid := Vector2.ZERO
			for p in pts: mid += p / pts.size()
			for i in pts.size():
				var a: Vector2 = pts[i]
				var b: Vector2 = pts[(i + 1) % pts.size()]
				shade.draw_polygon(PackedVector2Array([mid, a, b]), PackedColorArray([SHUT, SHUT, SHUT]))
				shade.draw_polygon(PackedVector2Array([a, mid + (a - mid) * 1.09, mid + (b - mid) * 1.09, b]), PackedColorArray([SHUT, Color(SHUT, 0), Color(SHUT, 0), SHUT]))

func _go(id: String) -> void:
	var q := Quests.get_quest(id)
	Game.add_buff("out")
	Game.set_slot("night")  # the evening is spent the moment you leave (saved), so a reload can't give it back
	var fare := 0.0
	if q.district != "downtown":
		fare = Game.pay_bus()
		Game.save_game()
	Game.note("Evening out: %s (%s)." % [q.name, Game.quest_step(id).title])
	main.goto("quest", {"id": id, "fare": fare})
