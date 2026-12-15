extends Control
## Isolated prep minigame for the full-day preview: FIFO stock rotation, two shelves of three dated tubs.
## Put each shelf in oldest-first order ("USE FIRST" end on the left), the way a real walk-in works.
## Direct play: drag a tub onto another slot to swap them, or tap one tub then another to swap.
## Forgiving tap-only alternative: the big button fixes the next misplaced tub, one tap per fix, no timing.
## No rewards live here: the caller completes the existing prep action on `finished`.
## Interim progress is whole lined-up shelves only (see day.gd record_prep_progress).
signal progressed(done: int)
signal finished
signal cancelled
const UI = preload("res://scripts/ui_style.gd")
const P = preload("res://station_palette.gd")
const Food = preload("res://food_art.gd") # art lane: drawn food sprites (draw-only)
const FOOD := {"DICED TOMATO": "tomato", "RED ONION": "red_onion", "PICKLES": "pickle", "LETTUCE": "romaine", "CHEDDAR": "cheddar", "JALAPEÑO": "jalapeno"}
const SHELVES := 2
const TUBS := 3
const SETTLE_SECONDS := .7 # a lined-up shelf shows its ticks this long before the next one slides in
const TAP_SLOP := 26.0
# Oldest first. Day dots use the usual kitchen colours, and the day is always written too.
const DAYS := ["SAT", "SUN", "MON"]
const DATES := ["11/28", "11/29", "11/30"]
const ITEMS := [["DICED TOMATO", "RED ONION", "PICKLES"], ["LETTUCE", "CHEDDAR", "JALAPEÑO"]]
# Starting order per shelf (slot -> day). Never already sorted.
const START := [[2, 0, 1], [1, 2, 0]]
const QUIPS := ["One shelf rotated. Chef sniffs. Approves, probably.", "FIFO done. Oldest goes out first, like me at parties."]
var shelf := 0 # shelves finished
var order: Array = [] # slot -> day index on the current shelf
var selected := -1 # tap-to-swap: the first tub picked, or -1
var settle := 0.0 # > 0 while a finished shelf shows its ticks
var frozen := false
var completed := false
var swaps := 0
var tub_pos: Array = [] # drawn position per slot (eases toward its slot)
var holding := -1 # slot being dragged
var grab := Vector2.ZERO
var pointer := -99
var press_at := Vector2.ZERO
var time := 0.0
var large := false
var contrast := false
var area := Rect2()
var shelf_rect := Rect2()
var slots: Array = [] # Rect2 per slot
var tub_size := Vector2(80, 100)
var title: Label
var hint: Label
var tap_button: Button
var cancel_button: Button
var slide: AudioStreamPlayer
var chime: AudioStreamPlayer
var tick: AudioStreamPlayer
var tag_text := ""
var tag_t := 0.0

## The quip for a finished round shows briefly, then the next round's own hint comes back (it used to linger
## into the next shelf/ticket, e.g. "Table 4 out" over Table 7).
const QUIP_SECONDS := 2.5
var quip_left := 0.0
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	title = _label(26, UI.GOLD); add_child(title)
	hint = _label(19, UI.CREAM); hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(hint)
	cancel_button = _button("Step away", func(): cancel())
	tap_button = _button("Tap: fix next", func(): tap())
	var rng := RandomNumberGenerator.new(); rng.seed = 71
	slide = _player(_scrape(rng), -14.0); chime = _player(_chime(), -14.0); tick = _player(_tick(), -16.0)
	resized.connect(layout)
	hide()

func _label(font_size: int, color: Color) -> Label:
	var l := Label.new(); l.add_theme_font_override("font", UI.body); l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l

func _button(text: String, callback: Callable) -> Button:
	var b := Button.new(); b.text = text; b.add_theme_font_override("font", UI.display); b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", UI.CREAM)
	for mode in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new(); s.bg_color = Color("#342a22") if mode == "normal" else Color("#493727") if mode != "focus" else Color.TRANSPARENT
		s.border_color = Color("#ca9c52"); s.set_border_width_all(2); s.set_corner_radius_all(9); b.add_theme_stylebox_override(mode, s)
	b.pressed.connect(callback); add_child(b); return b

func _player(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.stream = stream; p.volume_db = db; add_child(p); return p

## Short procedural PCM clips (no paid or downloaded audio). 22.05 kHz mono 16-bit.
func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray(); data.resize(samples.size() * 2)
	for i in samples.size(): data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050; w.stereo = false; w.data = data
	return w

func _scrape(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# Plastic tub slid on a wire shelf: a short rattly scrape.
	var n := 5500; var s := PackedFloat32Array(); s.resize(n)
	for i in n:
		var t := float(i) / 22050.0; var rattle := 1.0 if fmod(t * 90.0, 1.0) < .3 else .35
		s[i] = rng.randf_range(-1, 1) * .35 * rattle * minf(1.0, t * 60.0) * exp(-t * 7.0)
	return _wav(s)

func _chime() -> AudioStreamWAV:
	var n := 11000; var s := PackedFloat32Array(); s.resize(n)
	for i in n:
		var t := float(i) / 22050.0; var f := 880.0 if t < .12 else 1318.5
		s[i] = (sin(TAU * f * t) * .4 + sin(TAU * f * 2.0 * t) * .12) * exp(-t * 5.0)
	return _wav(s)

func _tick() -> AudioStreamWAV:
	var n := 1800; var s := PackedFloat32Array(); s.resize(n)
	for i in n:
		var t := float(i) / 22050.0; s[i] = sin(TAU * 2200.0 * t) * .3 * exp(-t * 60.0)
	return _wav(s)

## Open at the saved number of lined-up shelves (never the full count).
func begin(already_done: int) -> void:
	var target := clampi(already_done, 0, SHELVES - 1)
	# Stepping away and back in the same session keeps the shelf as it was; a cold start redoes it.
	var keep := not completed and target == shelf and not order.is_empty() and time > 0.0
	shelf = target; completed = false; frozen = false
	show()
	if not keep: new_shelf()
	layout(); update_text()

func new_shelf() -> void:
	order = START[mini(shelf, SHELVES - 1)].duplicate(); selected = -1; settle = 0.0; holding = -1; pointer = -99
	tub_pos.clear()
	for i in TUBS: tub_pos.append(slot_center(i) if slots.size() == TUBS else Vector2.ZERO)
	update_text()

func slot_center(i: int) -> Vector2: return slots[i].get_center() if i < slots.size() else Vector2.ZERO
func in_place(i: int) -> bool: return order[i] == i
func lined_up() -> bool:
	for i in TUBS:
		if not in_place(i): return false
	return true
## Touch targets are the fixed slots, not the gliding tubs, so a quick tap right after a swap lands.
func slot_at(p: Vector2) -> int:
	for i in TUBS:
		if Rect2(slot_center(i) - tub_size * .5, tub_size).grow(8).has_point(p): return i
	return -1
func drop_slot(p: Vector2) -> int:
	for i in TUBS:
		if slots[i].grow(6).has_point(p): return i
	return -1

func layout() -> void:
	if not title: return
	var big := 6 if large else 0
	title.add_theme_font_size_override("font_size", 26 + big); hint.add_theme_font_size_override("font_size", 19 + big)
	# Same frame as the other stations: Step away top-right, the big tap spans the bottom.
	var narrow := size.x < 700.0
	var head := (128.0 + big * 5.0) if narrow else (80.0 + big * 3.0)
	var foot := 86.0
	cancel_button.size = Vector2(150, 66); cancel_button.position = Vector2(size.x - 164, 8)
	title.position = Vector2(16, 8 if not narrow else 20); title.size = Vector2(size.x - 196, 34 + big)
	hint.position = Vector2(16, 80) if narrow else Vector2(16, 42 + big)
	hint.size = Vector2(size.x - 32 if narrow else size.x - 196, (48 + big * 2) if narrow else 34 + big)
	# Large portrait headings have their own row at every phase and zoom level.
	if narrow and large:
		title.position = Vector2(16, cancel_button.position.y + cancel_button.size.y + 4)
		title.size = Vector2(size.x - 32, title.get_line_height())
		hint.position.y = title.position.y + title.size.y + 4
		head = hint.position.y + hint.size.y
	tap_button.position = Vector2(14, size.y - 80); tap_button.size = Vector2(size.x - 28, 72)
	area = Rect2(14, head + 14, size.x - 28, size.y - head - 14 - foot)
	# One wire shelf across the play area; three slots, oldest end ("USE FIRST") on the left.
	var arrow_w := 46.0
	var w := area.size.x - arrow_w - 16
	var slot_w := w / TUBS
	var h := minf(area.size.y * .8, slot_w * 1.55)
	tub_size = Vector2(minf(slot_w * .82, h * .72), minf(h * .86, slot_w * 1.15))
	shelf_rect = Rect2(area.position + Vector2(arrow_w + 8, (area.size.y - h) * .5), Vector2(w, h))
	slots.clear()
	for i in TUBS: slots.append(Rect2(shelf_rect.position + Vector2(slot_w * i, 0), Vector2(slot_w, h)))
	release_pointer()
	tub_pos.clear()
	for i in TUBS: tub_pos.append(slot_center(i))
	apply_style(); queue_redraw()

func set_accessibility(large_text: bool, high_contrast: bool) -> void:
	large = large_text; contrast = high_contrast; layout(); update_text()

func apply_style() -> void:
	for l in [title, hint]: l.add_theme_color_override("font_color", Color.WHITE if contrast else UI.GOLD if l == title else UI.CREAM)
	for b in [tap_button, cancel_button]:
		b.add_theme_font_size_override("font_size", 22 + (4 if large else 0))
		var s: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate(); s.bg_color = Color.BLACK if contrast else Color("#342a22"); s.border_color = Color.WHITE if contrast else Color("#ca9c52")
		b.add_theme_stylebox_override("normal", s)

func update_text() -> void:
	if completed:
		title.text = "FIFO DONE"; hint.text = QUIPS[SHELVES - 1]; tap_button.disabled = true; return
	title.text = "SHELF %d/%d  •  FIFO" % [shelf + 1, SHELVES] # short: fits beside Step away at large text
	if settle > 0.0: hint.text = "Lined up."; tap_button.disabled = true; return
	hint.text = "Swap tubs so the oldest date sits at USE FIRST" if selected < 0 else "Now tap the tub to swap with"
	tap_button.text = "Tap: fix next"; tap_button.disabled = false

func say(text: String) -> void: hint.text = text; quip_left = 0.0 # a new line wins over the round quip

func freeze(on: bool) -> void:
	frozen = on; release_pointer()

func release_pointer() -> void:
	pointer = -99
	if holding >= 0 and holding < tub_pos.size(): tub_pos[holding] = slot_center(holding)
	holding = -1

func close() -> void:
	release_pointer(); hide()

func cancel() -> void:
	if completed: return
	close(); cancelled.emit()

func busy() -> bool: return frozen or completed or not visible or settle > 0.0

## Forgiving alternative: one tap fixes the leftmost misplaced tub by swapping the right one in.
func tap() -> void:
	if busy(): return
	selected = -1
	for i in TUBS:
		if not in_place(i):
			swap(i, order.find(i)); break
	queue_redraw()

func swap(a: int, b: int) -> void:
	if a == b or a < 0 or b < 0 or busy(): return
	var t: int = order[a]; order[a] = order[b]; order[b] = t
	var pa: Vector2 = tub_pos[a]; tub_pos[a] = tub_pos[b]; tub_pos[b] = pa # glide from where they were
	swaps += 1; selected = -1
	slide.pitch_scale = .9 + .1 * a; slide.play()
	if in_place(a) or in_place(b): tick.play()
	if lined_up():
		settle = SETTLE_SECONDS; chime.play(); tag_text = "+1 ROTATED"; tag_t = 1.0
	update_text()

func shelf_done() -> void:
	shelf += 1
	if shelf >= SHELVES:
		completed = true; update_text(); queue_redraw()
		finished.emit()
		return
	progressed.emit(shelf)
	new_shelf(); hint.text = QUIPS[shelf - 1]; quip_left = QUIP_SECONDS

func _gui_input(e: InputEvent) -> void:
	if busy(): accept_event(); return
	var id := -99; var pressed := false; var moved := false; var p := Vector2.ZERO
	if e is InputEventScreenTouch:
		id = e.index; pressed = e.pressed; p = e.position
		# A system-cancelled touch (gesture nav, call) is not a drop: put the tub back, swap nothing.
		if e.canceled and id == pointer: accept_event(); release_pointer(); return
	elif e is InputEventScreenDrag: id = e.index; moved = true; p = e.position
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION: id = -2; pressed = e.pressed; p = e.position
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and pointer == -2: id = -2; moved = true; p = e.position
	else: return
	accept_event()
	if moved:
		if id == pointer and holding >= 0: tub_pos[holding] = (p + grab).clamp(area.position, area.end); queue_redraw()
	elif pressed:
		if pointer == -99:
			var s := slot_at(p)
			# Grab from the slot (the touch target), so a tub still gliding after a swap follows the finger exactly.
			if s >= 0: pointer = id; press_at = p; holding = s; tub_pos[s] = slot_center(s); grab = tub_pos[s] - p
	elif id == pointer:
		finish_drag(p)

func finish_drag(p: Vector2) -> void:
	pointer = -99
	var from := holding; holding = -1
	if from < 0: return
	if p.distance_to(press_at) <= TAP_SLOP:
		# Tap-to-swap: first tap picks, second tap on another tub swaps, same tub again un-picks.
		tub_pos[from] = slot_center(from)
		if selected < 0: selected = from; update_text()
		elif selected == from: selected = -1; update_text()
		else: swap(selected, from)
		queue_redraw(); return
	var to := drop_slot(tub_pos[from])
	if to >= 0 and to != from: swap(from, to)
	else: tub_pos[from] = slot_center(from)
	queue_redraw()

func _process(delta: float) -> void:
	if quip_left > 0.0:
		quip_left -= delta
		if quip_left <= 0.0 and not completed: update_text()
	if not visible: return
	time += delta; tag_t = maxf(0.0, tag_t - delta * 1.2)
	if not frozen and not completed:
		for i in tub_pos.size():
			if i != holding: tub_pos[i] = tub_pos[i].lerp(slot_center(i), minf(1.0, delta * 12.0))
		if settle > 0.0:
			# Capped step, like the other stations: a hitch can't skip the "lined up" beat entirely.
			settle -= minf(delta, .1)
			if settle <= 0.0: settle = 0.0; shelf_done()
	queue_redraw()

## Day-dot colour per day, from the palette (the day is always written on the dot too).
static func dot_color(day: int) -> Color:
	return [P.GREEN, P.AMBER, P.RED][day]

func _draw() -> void:
	var hc := contrast
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK if hc else Color(P.PANEL, .96))
	draw_rect(Rect2(Vector2.ZERO, size), P.hc(P.BORDER, hc), false, 2.0)
	# Walk-in wall: brushed steel, cold and a bit grubby.
	draw_texture_rect(P.brushed_steel(), area, true, Color.BLACK if hc else P.STEEL_WORN.darkened(.25))
	draw_rect(area, P.hc(P.STEEL_DARK, hc), false, 2.0)
	draw_use_first(hc)
	draw_shelf(hc)
	# Tubs: everything but the one in hand first, so the dragged tub draws on top.
	for i in TUBS:
		if i != holding: draw_tub(i, hc)
	if holding >= 0: draw_tub(holding, hc)
	if tag_t > 0.0 and tag_text != "":
		var f := UI.display; var fs := 24 + (4 if large else 0)
		var at := shelf_rect.get_center() + Vector2(-f.get_string_size(tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * .5, -shelf_rect.size.y * .5 - 6 - (1.0 - tag_t) * 24.0)
		draw_string(f, at, tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(P.hc(P.GOLD, hc, "accent"), minf(1.0, tag_t * 1.6)))

func draw_use_first(hc: bool) -> void:
	# Big arrow at the left end of the shelf: this end goes out first.
	var x := area.position.x + 8; var cy := shelf_rect.get_center().y
	var col := P.hc(P.GOLD, hc, "accent")
	draw_colored_polygon(PackedVector2Array([Vector2(x + 34, cy - 26), Vector2(x + 34, cy + 26), Vector2(x + 4, cy)]), col)
	var f := UI.display; var fs := 15 + (3 if large else 0)
	for k in 2:
		var word: String = ["USE", "FIRST"][k]
		draw_string(f, Vector2(x, cy + 44 + k * (fs + 2)), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

func draw_shelf(hc: bool) -> void:
	var r := shelf_rect
	var wire := Color.WHITE if hc else P.CHROME.darkened(.2)
	var y := r.end.y - 6
	# Wire shelf: front rail, back rail, and the cross wires between them.
	draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), wire, 4.0)
	draw_line(Vector2(r.position.x + 6, y - 14), Vector2(r.end.x - 6, y - 14), Color(wire, .6), 2.0)
	var x := r.position.x + 8
	var cross := PackedVector2Array()
	while x < r.end.x - 4:
		cross.append_array([Vector2(x, y - 14), Vector2(x - 3, y)]); x += 12.0
	draw_multiline(cross, Color(wire, .45), 1.5)
	# Slot ticks under each tub once it's in the right place.
	for i in TUBS:
		var c := Vector2(slots[i].get_center().x, y + 16)
		if in_place(i):
			var g := P.hc(P.GREEN.lightened(.2), hc, "accent")
			draw_polyline(PackedVector2Array([c + Vector2(-9, 0), c + Vector2(-3, 6), c + Vector2(10, -7)]), g, 4.0)
		else:
			draw_circle(c, 3.0, Color(1, 1, 1, .3 if not hc else .8))

func draw_tub(i: int, hc: bool) -> void:
	var day: int = order[i]
	var c: Vector2 = tub_pos[i]
	if i == holding: c += Vector2(0, -6)
	var s := tub_size
	var r := Rect2(c - s * .5, s)
	r.position.y = minf(r.position.y, shelf_rect.end.y - 8 - s.y) if i != holding else r.position.y
	# Shadow, translucent deli-quart body, the food inside, then a lid rim.
	if not hc: draw_rect(Rect2(r.position + Vector2(4, 6), r.size), Color(0, 0, 0, .3))
	var item: String = ITEMS[mini(shelf, SHELVES - 1)][day]
	var food := food_color(item)
	var fill := Rect2(r.position + Vector2(4, r.size.y * .3), Vector2(r.size.x - 8, r.size.y * .66))
	draw_rect(fill, Color(.3, .3, .3) if hc else food)
	if Food.tex(FOOD.get(item, "")) != null:
		# Packed tub: the food sprite tiled through the clear quart, fixed per tub (on black in high contrast).
		var fr := RandomNumberGenerator.new(); fr.seed = day * 31 + shelf * 7
		draw_rect(fill, Color.BLACK if hc else food.darkened(.2))
		var span := minf(fill.size.x * .48, fill.size.y * .4)
		for k in 6:
			var at := fill.position + Vector2(fill.size.x * (.3 + .4 * (k % 2)), fill.size.y * (.2 + .3 * (k / 2)))
			Food.at(self, Food.hc_id(Food.piece(FOOD[item])) if hc else Food.piece(FOOD[item]), at, span, fr.randf_range(-.6, .6))
	elif not hc:
		# Food texture: a scatter of lighter and darker bits, fixed per tub.
		var fr := RandomNumberGenerator.new(); fr.seed = day * 31 + shelf * 7
		for k in 22:
			var at := fill.position + Vector2(fr.randf() * fill.size.x, fr.randf() * fill.size.y)
			draw_circle(at, fr.randf_range(1.5, 3.5), food.lightened(.25) if k % 2 else food.darkened(.25))
	draw_rect(r, Color(1, 1, 1, .1 if not hc else 0.0))
	draw_rect(r, Color.WHITE if hc else Color(P.IVORY, .7), false, 2.0)
	draw_rect(Rect2(r.position - Vector2(3, 4), Vector2(r.size.x + 6, 9)), Color.WHITE if hc else P.IVORY.darkened(.05))
	if not hc: draw_line(r.position + Vector2(5, 8), Vector2(r.position.x + 5, r.end.y - 6), Color(1, 1, 1, .35), 2.0)
	# Tape label: item, then the day dot with the day and date written on it (colour is never the only cue).
	var fs := 13 + (3 if large else 0)
	var tape := Rect2(r.position + Vector2(3, r.size.y * .08), Vector2(r.size.x - 6, fs + 6))
	var lines := PackedStringArray([item])
	if UI.body.get_string_size(item, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 1).x > tape.size.x - 8:
		lines = item.split(" ")
	var line_height := UI.body.get_height(fs - 1)
	tape.size.y += (lines.size() - 1) * line_height
	draw_rect(tape, Color.WHITE if hc else P.IVORY.lightened(.1))
	for line in lines:
		draw_string(UI.body, tape.position + Vector2(4, fs + 1), line, HORIZONTAL_ALIGNMENT_LEFT, tape.size.x - 8, fs - 1, Color.BLACK)
		tape.position.y += line_height
	var dr := minf(r.size.x * .3, 30.0 + (4 if large else 0))
	var dc := Vector2(r.get_center().x, r.position.y + r.size.y * .58)
	draw_circle(dc, dr + 2, Color.BLACK)
	draw_circle(dc, dr, Color.WHITE if hc else dot_color(day))
	var f := UI.display; var dfs := int(dr * .62)
	var tw := f.get_string_size(DAYS[day], HORIZONTAL_ALIGNMENT_LEFT, -1, dfs).x
	draw_string(f, dc + Vector2(-tw * .5, dfs * .1), DAYS[day], HORIZONTAL_ALIGNMENT_LEFT, -1, dfs, Color.BLACK)
	var dw := UI.body.get_string_size(DATES[day], HORIZONTAL_ALIGNMENT_LEFT, -1, dfs - 4).x
	draw_string(UI.body, dc + Vector2(-dw * .5, dfs * .1 + dfs - 2), DATES[day], HORIZONTAL_ALIGNMENT_LEFT, -1, dfs - 4, Color.BLACK)
	if i == selected:
		draw_rect(r.grow(6), Color(P.hc(P.GOLD, hc, "accent"), .6 + .4 * sin(time * 8.0)), false, 4.0)
	elif in_place(i) and settle > 0.0:
		draw_rect(r.grow(5), P.hc(P.GREEN.lightened(.2), hc, "accent"), false, 3.0)

static func food_color(item: String) -> Color:
	match item:
		"DICED TOMATO": return P.KETCHUP.lightened(.15)
		"RED ONION": return P.TOWEL.lightened(.25).lerp(P.IVORY, .35)
		"PICKLES": return P.GREEN.darkened(.1)
		"LETTUCE": return P.GREEN.lightened(.25)
		"CHEDDAR": return P.CHEESE
		"JALAPEÑO": return P.GREEN.darkened(.3)
	return P.IVORY
