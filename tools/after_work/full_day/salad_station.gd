extends Control
## Isolated salad minigame for the full-day preview: two cold orders, each built from its ticket in order
## (greens -> topping -> dressing). Direct play: tap the right bin, or drag from a bin into the bowl. A wrong
## bin buzzes and adds nothing. Forgiving tap-only alternative: the big button adds the next item on the
## ticket, so nothing can be missed. No rewards live here: the caller completes the existing salad action on
## `finished`. Interim progress is whole finished bowls only (see day.gd record_salad_progress).
signal progressed(done: int)
signal finished
signal cancelled
const UI = preload("res://scripts/ui_style.gd")
const P = preload("res://station_palette.gd")
const Food = preload("res://food_art.gd") # art lane: drawn food sprites (draw-only)
const FOOD := ["romaine", "spring_mix", "tomato", "cheddar", "ranch", "vinaigrette"]
const BOWLS := 2
const SETTLE_SECONDS := .7 # a finished bowl shows "UP" this long before the next ticket
const TAP_SLOP := 26.0
# Six bins, two per step. The tickets pick one from each pair, in order.
const BINS := ["ROMAINE", "SPRING MIX", "TOMATO", "CHEDDAR", "RANCH", "VINAIGRETTE"]
const STEP_NAMES := ["GREENS", "TOPPING", "DRESSING"]
const TICKETS := [{"name": "HOUSE SALAD", "items": [0, 2, 4]}, {"name": "CHEF SALAD", "items": [1, 3, 5]}]
const WRONG := ["Not on the ticket. Check it again.", "Wrong bin. The ticket's right there."]
const QUIPS := ["One up. The pass light blinks approval.", "Cold orders out. Garnish remains not emotional support."]
var bowl := 0 # bowls finished
var added: Array = [] # bins added to the current bowl, in order
var settle := 0.0
var frozen := false
var completed := false
var misses := 0
var holding := -1 # bin being dragged from
var drag_at := Vector2.ZERO
var pointer := -99
var press_at := Vector2.ZERO
var shake := 0.0
var shake_bin := -1
var time := 0.0
var large := false
var contrast := false
var area := Rect2()
var ticket_rect := Rect2()
var bowl_rect := Rect2()
var bins: Array = [] # Rect2 per bin
var title: Label
var hint: Label
var tap_button: Button
var cancel_button: Button
var plop: AudioStreamPlayer
var buzz: AudioStreamPlayer
var chime: AudioStreamPlayer
var tag_text := ""
var tag_t := 0.0
var drop_t := 0.0 # visual: the last item lands with a little bounce

## The quip for a finished round shows briefly, then the next round's own hint comes back (it used to linger
## into the next shelf/ticket, e.g. "Table 4 out" over Table 7).
const QUIP_SECONDS := 2.5
var quip_left := 0.0
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	title = _label(26, UI.GOLD); add_child(title)
	hint = _label(19, UI.CREAM); hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(hint)
	cancel_button = _button("Step away", func(): cancel())
	tap_button = _button("Tap: add next", func(): tap())
	var rng := RandomNumberGenerator.new(); rng.seed = 83
	plop = _player(_plop(rng), -12.0); buzz = _player(_buzz(), -16.0); chime = _player(_chime(), -14.0)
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

func _plop(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# A handful dropped into a bowl: a soft thud with a leafy rustle.
	var n := 5000; var s := PackedFloat32Array(); s.resize(n)
	for i in n:
		var t := float(i) / 22050.0
		s[i] = (sin(TAU * (180.0 - t * 400.0) * t) * .5 * exp(-t * 25.0)) + rng.randf_range(-1, 1) * .18 * exp(-t * 14.0)
	return _wav(s)

func _buzz() -> AudioStreamWAV:
	var n := 4400; var s := PackedFloat32Array(); s.resize(n)
	for i in n:
		var t := float(i) / 22050.0; s[i] = (1.0 if fmod(t * 140.0, 1.0) < .5 else -1.0) * .22 * minf(1.0, (n - i) / 800.0)
	return _wav(s)

func _chime() -> AudioStreamWAV:
	var n := 11000; var s := PackedFloat32Array(); s.resize(n)
	for i in n:
		var t := float(i) / 22050.0; var f := 1046.5 if t < .12 else 1568.0
		s[i] = (sin(TAU * f * t) * .4 + sin(TAU * f * 2.0 * t) * .1) * exp(-t * 5.0)
	return _wav(s)

## Open at the saved number of finished bowls (never the full count).
func begin(already_done: int) -> void:
	var target := clampi(already_done, 0, BOWLS - 1)
	# A finished bowl still in its "up" beat is kept too (like prep keeps a lined-up shelf).
	var keep := not completed and target == bowl and time > 0.0
	bowl = target; completed = false; frozen = false
	show()
	if not keep: new_bowl()
	layout(); update_text()

func new_bowl() -> void:
	added = []; settle = 0.0; holding = -1; pointer = -99; shake_bin = -1
	update_text()

func ticket() -> Dictionary: return TICKETS[mini(bowl, BOWLS - 1)]
func next_item() -> int: return ticket().items[added.size()] if added.size() < 3 else -1
func bin_at(p: Vector2) -> int:
	for i in bins.size():
		if bins[i].has_point(p): return i
	return -1
func busy() -> bool: return frozen or completed or not visible or settle > 0.0

func layout() -> void:
	if not title: return
	var big := 6 if large else 0
	title.add_theme_font_size_override("font_size", 26 + big); hint.add_theme_font_size_override("font_size", 19 + big)
	var narrow := size.x < 700.0
	var head := (128.0 + big * 5.0) if narrow else (80.0 + big * 3.0)
	var foot := 86.0
	cancel_button.size = Vector2(150, 66); cancel_button.position = Vector2(size.x - 164, 8)
	title.position = Vector2(16, 8 if not narrow else 20); title.size = Vector2(size.x - 196, 34 + big)
	hint.position = Vector2(16, 80) if narrow else Vector2(16, 42 + big)
	hint.size = Vector2(size.x - 32 if narrow else size.x - 196, (48 + big * 2) if narrow else 34 + big)
	# Keep the complete phase on its own row when the button consumes its space.
	var title_width := UI.body.get_string_size("BOWL 2/2  •  DRESSING", HORIZONTAL_ALIGNMENT_LEFT, -1, 26 + big).x
	if narrow and title_width > size.x - 196:
		title.position = Vector2(16, cancel_button.position.y + cancel_button.size.y + 4)
		title.size = Vector2(size.x - 32, title.get_line_height())
		hint.position.y = title.position.y + title.size.y + 4
		head = hint.position.y + hint.size.y
	tap_button.position = Vector2(14, size.y - 80); tap_button.size = Vector2(size.x - 28, 72)
	area = Rect2(14, head + 14, size.x - 28, size.y - head - 14 - foot)
	bins.clear()
	if area.size.x >= area.size.y * 1.4:
		# Landscape: ticket and bowl on the left, a 3x2 rail of bins on the right.
		ticket_rect = Rect2(area.position + Vector2(4, 4), Vector2(area.size.x * .2, area.size.y - 8))
		bowl_rect = Rect2(area.position + Vector2(area.size.x * .23, area.size.y * .08), Vector2(area.size.x * .26, area.size.y * .84))
		var rail := Rect2(area.position + Vector2(area.size.x * .52, 4), Vector2(area.size.x * .48 - 4, area.size.y - 8))
		var bw := rail.size.x / 3.0; var bh := rail.size.y / 2.0
		for i in 6: bins.append(Rect2(rail.position + Vector2(bw * (i / 2), bh * (i % 2)), Vector2(bw, bh)).grow(-4))
	else:
		# Portrait: ticket and bowl on top, two rows of three bins below.
		ticket_rect = Rect2(area.position + Vector2(4, 4), Vector2(area.size.x * .42, area.size.y * .42))
		bowl_rect = Rect2(area.position + Vector2(area.size.x * .46, area.size.y * .04), Vector2(area.size.x * .54 - 4, area.size.y * .4))
		var rail := Rect2(area.position + Vector2(0, area.size.y * .5), Vector2(area.size.x, area.size.y * .5))
		var bw := rail.size.x / 3.0; var bh := rail.size.y / 2.0
		for i in 6: bins.append(Rect2(rail.position + Vector2(bw * (i / 2), bh * (i % 2)), Vector2(bw, bh)).grow(-4))
	release_pointer()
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
		title.text = "ORDERS UP"; hint.text = QUIPS[BOWLS - 1]; tap_button.disabled = true; return
	title.text = "BOWL %d/%d  •  %s" % [bowl + 1, BOWLS, STEP_NAMES[mini(added.size(), 2)] if settle <= 0.0 else "UP"]
	if settle > 0.0: hint.text = "Bowl up."; tap_button.text = "Bowl up"; tap_button.disabled = true; return
	hint.text = "Tap the %s from the ticket, or drag it in" % STEP_NAMES[added.size()].to_lower()
	tap_button.text = "Tap: add %s" % BINS[next_item()].to_lower(); tap_button.disabled = false

func say(text: String) -> void: hint.text = text; quip_left = 0.0 # a new line wins over the round quip

func freeze(on: bool) -> void:
	frozen = on; release_pointer()

func release_pointer() -> void:
	pointer = -99; holding = -1

func close() -> void:
	release_pointer(); hide()

func cancel() -> void:
	if completed: return
	close(); cancelled.emit()

## Forgiving alternative: one tap adds the next item on the ticket.
func tap() -> void:
	if busy(): return
	add(next_item()); queue_redraw()

## Add a bin's item to the bowl if it's the next one on the ticket; otherwise a miss (buzz, nothing added).
func add(bin: int) -> bool:
	if busy() or bin < 0: return false
	if bin != next_item():
		misses += 1; shake = 1.0; shake_bin = bin; buzz.play(); say(WRONG[misses % WRONG.size()])
		return false
	added.append(bin); drop_t = 1.0
	plop.pitch_scale = .95 + .1 * added.size(); plop.play()
	if added.size() >= 3:
		settle = SETTLE_SECONDS; chime.play(); tag_text = "+1 %s UP" % ticket().name; tag_t = 1.0
	update_text()
	return true

func bowl_done() -> void:
	bowl += 1
	if bowl >= BOWLS:
		completed = true; update_text(); queue_redraw()
		finished.emit()
		return
	progressed.emit(bowl)
	new_bowl(); hint.text = QUIPS[bowl - 1]; quip_left = QUIP_SECONDS

func _gui_input(e: InputEvent) -> void:
	if busy(): accept_event(); return
	var id := -99; var pressed := false; var moved := false; var p := Vector2.ZERO
	if e is InputEventScreenTouch:
		id = e.index; pressed = e.pressed; p = e.position
		# A system-cancelled touch (gesture nav, call) is not a drop or a tap: add nothing.
		if e.canceled and id == pointer: accept_event(); release_pointer(); return
	elif e is InputEventScreenDrag: id = e.index; moved = true; p = e.position
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION: id = -2; pressed = e.pressed; p = e.position
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and pointer == -2: id = -2; moved = true; p = e.position
	else: return
	accept_event()
	if moved:
		if id == pointer and holding >= 0: drag_at = p; queue_redraw()
	elif pressed:
		if pointer == -99:
			var b := bin_at(p)
			if b >= 0: pointer = id; press_at = p; holding = b; drag_at = p
	elif id == pointer:
		var from := holding; release_pointer()
		# A tap on the bin adds it; a drag adds it only when dropped on the bowl.
		if p.distance_to(press_at) <= TAP_SLOP or bowl_rect.grow(12).has_point(p): add(from)
		queue_redraw()

func _process(delta: float) -> void:
	if quip_left > 0.0:
		quip_left -= delta
		if quip_left <= 0.0 and not completed: update_text()
	if not visible: return
	time += delta; tag_t = maxf(0.0, tag_t - delta * 1.2); shake = maxf(0.0, shake - delta * 3.0); drop_t = maxf(0.0, drop_t - delta * 3.0)
	if not frozen and not completed and settle > 0.0:
		settle -= minf(delta, .1) # capped, like the other stations
		if settle <= 0.0: settle = 0.0; bowl_done()
	queue_redraw()

static func item_color(bin: int) -> Color:
	match bin:
		0: return P.GREEN.lightened(.1)
		1: return P.GREEN.lerp(P.RED, .35)
		2: return P.KETCHUP.lightened(.2)
		3: return P.CHEESE
		4: return P.IVORY
		5: return P.AMBER.lerp(P.GREASE, .3)
	return P.IVORY

func _draw() -> void:
	var hc := contrast
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK if hc else Color(P.PANEL, .96))
	draw_rect(Rect2(Vector2.ZERO, size), P.hc(P.BORDER, hc), false, 2.0)
	draw_texture_rect(P.brushed_steel(), area, true, Color.BLACK if hc else P.STEEL_WORN)
	draw_rect(area, P.hc(P.STEEL_DARK, hc), false, 2.0)
	draw_ticket(hc)
	draw_bowl(hc)
	for i in bins.size(): draw_bin(i, hc)
	if holding >= 0 and drag_at.distance_to(press_at) > TAP_SLOP:
		draw_circle(drag_at, 22, Color.WHITE if hc else item_color(holding))
		draw_arc(drag_at, 22, 0, TAU, 20, Color.BLACK, 2.0)
	if tag_t > 0.0 and tag_text != "":
		var f := UI.display; var fs := 22 + (4 if large else 0)
		var at := bowl_rect.get_center() + Vector2(-f.get_string_size(tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * .5, -bowl_rect.size.y * .45 - (1.0 - tag_t) * 24.0)
		draw_string(f, at, tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(P.hc(P.GOLD, hc, "accent"), minf(1.0, tag_t * 1.6)))

func draw_ticket(hc: bool) -> void:
	# A thermal ticket clipped to the rail: name, then the three items with a tick once added.
	var r := ticket_rect
	draw_rect(r, Color.WHITE if hc else P.IVORY.lightened(.08))
	if not hc: draw_rect(Rect2(r.position + Vector2(r.size.x * .35, -6), Vector2(r.size.x * .3, 12)), P.CHROME.darkened(.3))
	var fs := 15 + (3 if large else 0); var f := UI.display
	draw_string(f, r.position + Vector2(8, fs + 10), ticket().name, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, fs, Color.BLACK)
	var line := (r.size.y - fs - 22) / 3.0
	for k in 3:
		var y := r.position.y + fs + 22 + line * k + line * .6
		var item: int = ticket().items[k]
		var done := k < added.size(); var now := k == added.size() and not completed
		if now: draw_rect(Rect2(r.position.x + 3, y - line * .55, r.size.x - 6, line * .8), Color(P.hc(P.GOLD, hc, "accent"), .35 if not hc else .6))
		draw_string(UI.body, Vector2(r.position.x + 26, y), BINS[item], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 30, fs - 1, Color(.1, .1, .1) if not done else Color(.35, .35, .35))
		var bx := Vector2(r.position.x + 14, y - fs * .35)
		if done:
			draw_polyline(PackedVector2Array([bx + Vector2(-6, 0), bx + Vector2(-2, 5), bx + Vector2(7, -6)]), Color.BLACK if hc else P.GREEN.darkened(.2), 3.0)
			draw_line(Vector2(r.position.x + 26, y - fs * .3), Vector2(r.position.x + 26 + minf(r.size.x - 34, fs * 7.0), y - fs * .3), Color(0, 0, 0, .5), 1.5)
		else:
			draw_rect(Rect2(bx - Vector2(6, 6), Vector2(12, 12)), Color.BLACK, false, 1.5)

func draw_bowl(hc: bool) -> void:
	# A white steel salad bowl seen from above; each added item is a layer of bits.
	var c := bowl_rect.get_center(); var rr := minf(bowl_rect.size.x, bowl_rect.size.y) * .46
	if not hc: draw_circle(c + Vector2(4, 6), rr, Color(0, 0, 0, .3))
	draw_circle(c, rr, Color.WHITE if hc else P.STEEL.lightened(.15))
	draw_circle(c, rr * .86, Color(.15, .15, .15) if hc else P.CERAMIC_RIM)
	var fr := RandomNumberGenerator.new(); fr.seed = 5 + bowl * 13
	for k in added.size():
		var bin: int = added[k]; var col := Color(.7, .7, .7) if hc else item_color(bin)
		var bounce := (1.0 - drop_t) if k == added.size() - 1 else 1.0
		if k < 2 and Food.tex(FOOD[bin]) != null:
			# Greens: a heap of leaves; topping: a scatter on top. Fixed per bowl, so it never flickers.
			var n := 7 if k == 0 else 5
			for j in n:
				var a := fr.randf() * TAU; var d := sqrt(fr.randf()) * rr * (.42 if k == 0 else .4)
				Food.at(self, Food.hc_id(Food.piece(FOOD[bin])) if hc else Food.piece(FOOD[bin]), c + Vector2(cos(a), sin(a)) * d, rr * (.95 if k == 0 else .5) * bounce, fr.randf_range(-.9, .9))
			continue
		match k:
			0:
				for j in 26:
					var a := fr.randf() * TAU; var d := sqrt(fr.randf()) * rr * .78
					draw_circle(c + Vector2(cos(a), sin(a)) * d, rr * fr.randf_range(.1, .16) * bounce, col.lightened(fr.randf_range(-.15, .15)))
			1:
				for j in 10:
					var a := fr.randf() * TAU; var d := sqrt(fr.randf()) * rr * .55
					draw_circle(c + Vector2(cos(a), sin(a)) * d, rr * fr.randf_range(.06, .1) * bounce, col.lightened(fr.randf_range(-.1, .2)))
			2:
				draw_dressing(c, rr, bin, bounce, hc, fr)
	if settle > 0.0: draw_arc(c, rr + 6, 0, TAU, 40, P.hc(P.GREEN.lightened(.2), hc, "accent"), 4.0)
	draw_arc(c, rr, 0, TAU, 40, Color.WHITE if hc else P.STEEL_DARK, 2.0)

## Dressing (WRR-ART-002, Duff: the old spiral looked polygonal): a hand-poured ribbon that thins and pools, with a
## wet sheen. Ranch is creamy with herb flecks; vinaigrette is dark balsamic with gold oil beads. High contrast keeps the
## real colour (identity) on a black outline instead of greying it. Draw-only; fixed per bowl by the bowl's RNG.
func draw_dressing(c: Vector2, rr: float, bin: int, bounce: float, hc: bool, fr: RandomNumberGenerator) -> void:
	var ranch := bin == 4
	var base := Color("#f3ecdc") if ranch else Color("#6e2e16", .82)
	var dark := base.darkened(.22) if ranch else Color("#3a160c", .85)
	var w := maxf(2.6, rr * .045) * bounce * (1.0 if ranch else (.42 if hc else .55))
	var phase := fr.randf() * TAU
	var path := PackedVector2Array(); var widths := PackedFloat32Array()
	for j in 3: # three passes of the squeeze bottle / spoon across the bowl
		var y0 := (-.28 + j * .28) * rr
		for i in 34:
			var t := float(i) / 33.0
			var x := (t - .5) * rr * 1.25 * (1.0 - absf(y0) / rr * .6)
			var y := y0 + sin(t * TAU * 1.6 + phase + j) * rr * .08 + fr.randf_range(-1.0, 1.0)
			path.append(c + Vector2(x, y) * bounce)
			widths.append(w * (.55 + .7 * absf(sin(t * PI * 3.0 + j))) * fr.randf_range(.85, 1.15))
	var pools := []
	for i in (5 if ranch else (4 if hc else 8)): pools.append([path[fr.randi_range(0, path.size() - 1)] + (Vector2.ZERO if ranch else Vector2(fr.randf_range(-.2, .2), fr.randf_range(-.2, .2)) * rr), w * fr.randf_range(1.4, 2.1)])
	# Outline (high contrast) or soft shadow (normal) under the ribbon, then the ribbon and pools.
	for i in path.size():
		if hc: draw_circle(path[i], widths[i] + (2.0 if ranch else 1.0), Color.WHITE if not ranch else Color.BLACK) # balsamic on dark leaves needs a light edge
		else: draw_circle(path[i] + Vector2(0, 1.5), widths[i], Color(0, 0, 0, .18))
	for p in pools: draw_circle(p[0], p[1] + ((2.0 if ranch else 1.0) if hc else 0.0), (Color.BLACK if ranch else Color.WHITE) if hc else Color(0, 0, 0, .15))
	for i in path.size(): draw_circle(path[i], widths[i], base if i % 3 else dark.lerp(base, .6))
	for p in pools: draw_circle(p[0], p[1], base)
	# Wet sheen on the upper edge, then flecks (ranch herbs / vinaigrette oil beads).
	for i in range(0, path.size(), 4): draw_circle(path[i] - Vector2(0, widths[i] * .35), widths[i] * .3, Color(1, 1, 1, .55))
	for p in pools: draw_circle(p[0] - Vector2(p[1] * .3, p[1] * .3), p[1] * .32, Color(1, 1, 1, .6))
	for i in 18:
		var at: Vector2 = path[fr.randi_range(0, path.size() - 1)] + Vector2(fr.randf_range(-1.5, 1.5), fr.randf_range(-1.5, 1.5))
		if ranch: draw_circle(at, maxf(1.0, w * .22), Color("#3f7a2e"))
		else: draw_circle(at, maxf(1.2, w * .55), Color("#f0b848", .9)) # olive-oil beads

func draw_bin(i: int, hc: bool) -> void:
	var r: Rect2 = bins[i]
	if i == shake_bin and shake > 0.0: r.position.x += sin(time * 60.0) * 6.0 * shake
	# Steel 1/6 pan with the food in it and a label strip.
	draw_rect(r, Color(.2, .2, .2) if hc else P.STEEL.darkened(.05))
	var inner := r.grow(-6); inner.size.y -= 20 + (3 if large else 0)
	draw_rect(inner, Color(.45, .45, .45) if hc else item_color(i))
	if hc and Food.hc_tile(self, FOOD[i], inner):
		pass # High contrast: the same food sprite on a black tile, white frame.
	elif not hc and Food.tex(FOOD[i]) != null:
		draw_rect(inner, P.STEEL_DARK.lightened(.35)) # the pan's inside
		Food.fit(self, FOOD[i], inner.grow(-3))
	elif not hc:
		var fr := RandomNumberGenerator.new(); fr.seed = 40 + i
		for j in 16: draw_circle(inner.position + Vector2(fr.randf() * inner.size.x, fr.randf() * inner.size.y), fr.randf_range(1.5, 3.5), item_color(i).darkened(.25) if j % 2 else item_color(i).lightened(.25))
	var fs := 13 + (3 if large else 0)
	draw_string(UI.body, Vector2(r.position.x + 4, r.end.y - 6), BINS[i], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, fs, Color.WHITE if hc else P.STEEL_DARK)
	draw_rect(r, Color.WHITE if hc else P.STEEL_DARK, false, 2.0)
