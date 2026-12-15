extends Control
## Isolated pass minigame for the full-day preview: two dinner tickets, each plated from the heat lamp
## (sandwich, then garnish) and sent with the service bell. Direct play: tap the right item, or drag it onto the
## plate, then tap the bell. A wrong item, or the bell before the plate is complete, buzzes and changes nothing.
## Forgiving tap-only alternative: the big button does the next step, so nothing can be missed.
## No rewards live here: the caller completes the existing pass action on `finished`.
## Interim progress is whole sent tickets only (see day.gd record_pass_progress).
signal progressed(done: int)
signal finished
signal cancelled
const UI = preload("res://scripts/ui_style.gd")
const P = preload("res://station_palette.gd")
const Food = preload("res://food_art.gd") # art lane: drawn food sprites (draw-only)
const FOOD := ["club", "burger", "melt", "pickle", "slaw", "chips"]
const BOWLS := 2 # tickets
const SETTLE_SECONDS := .7 # a sent ticket shows "SENT" this long before the next one
const TAP_SLOP := 26.0
# Under the heat lamp: three sandwiches (top row) and three garnishes (bottom row). Item 6 is the bell.
const BINS := ["CLUB", "BURGER", "MELT", "PICKLE", "SLAW", "CHIPS"]
const BELL := 6
const STEP_NAMES := ["SANDWICH", "GARNISH", "BELL"]
const TICKETS := [{"name": "TABLE 4", "items": [0, 3, BELL]}, {"name": "TABLE 7", "items": [2, 4, BELL]}]
const WRONG := ["Not on the ticket. Check it again.", "Wrong plate. {table} will riot."]
const EARLY_BELL := "Plate's not done. Don't ring a half plate."
const QUIPS := ["Table 4 out. Somebody claps. Probably sarcastically.", "Last tickets clear. The rail is still judgy."]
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
var bell_t := 0.0 # visual: the bell swings after a ring
var bell_rect := Rect2()
var send_t := 0.0 # visual: the sent plate slides off the pass

## The quip for a finished round shows briefly, then the next round's own hint comes back (it used to linger
## into the next shelf/ticket, e.g. "Table 4 out" over Table 7).
const QUIP_SECONDS := 2.5
var quip_left := 0.0
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	title = _label(26, UI.GOLD); add_child(title)
	hint = _label(19, UI.CREAM); hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(hint)
	cancel_button = _button("Step away", func(): cancel())
	tap_button = _button("Tap: next step", func(): tap())
	var rng := RandomNumberGenerator.new(); rng.seed = 97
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
	# The service bell: a bright strike with a long inharmonic ring.
	var n := 22050; var s := PackedFloat32Array(); s.resize(n)
	for i in n:
		var t := float(i) / 22050.0
		s[i] = (sin(TAU * 2093.0 * t) * .35 + sin(TAU * 2960.0 * t) * .18 + sin(TAU * 4186.0 * t) * .08) * exp(-t * 3.5) * minf(1.0, t * 400.0)
	return _wav(s)

## Open at the saved number of finished bowls (never the full count).
func begin(already_done: int) -> void:
	var target := clampi(already_done, 0, BOWLS - 1)
	# A sent ticket still in its "sent" beat is kept too (like prep keeps a lined-up shelf).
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
	if bell_rect.has_point(p): return BELL
	return -1
## Miss lines for the ticket in hand (the table name is never another ticket's).
func wrong_lines() -> Array: return WRONG.map(func(l): return l.replace("{table}", ticket().name.capitalize()))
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
	if narrow and large:
		# Give the ticket its own row below Step away at phone widths.
		title.position = Vector2(16, cancel_button.get_rect().end.y + 4)
		title.size = Vector2(size.x - 32, title.get_line_height())
		hint.position.y = title.get_rect().end.y + 4
		head = hint.position.y + maxf(hint.size.y, hint.get_minimum_size().y)
	tap_button.position = Vector2(14, size.y - 80); tap_button.size = Vector2(size.x - 28, 72)
	area = Rect2(14, head + 14, size.x - 28, size.y - head - 14 - foot)
	bins.clear()
	if area.size.x >= area.size.y * 1.4:
		# Landscape: ticket and bowl on the left, a 3x2 rail of bins on the right.
		ticket_rect = Rect2(area.position + Vector2(4, 4), Vector2(area.size.x * .2, area.size.y - 8))
		bowl_rect = Rect2(area.position + Vector2(area.size.x * .23, area.size.y * .08), Vector2(area.size.x * .2, area.size.y * .84))
		bell_rect = Rect2(area.position + Vector2(area.size.x * .44, area.size.y * .3), Vector2(area.size.x * .07, area.size.y * .4))
		var rail := Rect2(area.position + Vector2(area.size.x * .52, 4), Vector2(area.size.x * .48 - 4, area.size.y - 8))
		var bw := rail.size.x / 3.0; var bh := rail.size.y / 2.0
		for i in 6: bins.append(Rect2(rail.position + Vector2(bw * (i % 3), bh * (i / 3)), Vector2(bw, bh)).grow(-4))
	else:
		# Portrait: ticket and bowl on top, two rows of three bins below.
		ticket_rect = Rect2(area.position + Vector2(4, 4), Vector2(area.size.x * .36, area.size.y * .42))
		bowl_rect = Rect2(area.position + Vector2(area.size.x * .39, area.size.y * .04), Vector2(area.size.x * .4, area.size.y * .4))
		bell_rect = Rect2(area.position + Vector2(area.size.x * .81, area.size.y * .12), Vector2(area.size.x * .19 - 4, area.size.y * .24))
		var rail := Rect2(area.position + Vector2(0, area.size.y * .5), Vector2(area.size.x, area.size.y * .5))
		var bw := rail.size.x / 3.0; var bh := rail.size.y / 2.0
		for i in 6: bins.append(Rect2(rail.position + Vector2(bw * (i % 3), bh * (i / 3)), Vector2(bw, bh)).grow(-4))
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
		title.text = "SERVICE DONE"; hint.text = QUIPS[BOWLS - 1]; tap_button.disabled = true; return
	title.text = "TICKET %d/%d  •  %s" % [bowl + 1, BOWLS, STEP_NAMES[mini(added.size(), 2)] if settle <= 0.0 else "SENT"]
	if settle > 0.0: hint.text = "Sent."; tap_button.text = "Sent"; tap_button.disabled = true; return
	if next_item() == BELL:
		hint.text = "Plate's right. Ring the bell to send it"; tap_button.text = "Tap: ring the bell"
	else:
		hint.text = "Tap the %s from the ticket, or drag it on the plate" % STEP_NAMES[added.size()].to_lower()
		tap_button.text = "Tap: plate %s" % BINS[next_item()].to_lower()
	tap_button.disabled = false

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
		misses += 1; shake = 1.0; shake_bin = bin; buzz.play()
		say(EARLY_BELL if bin == BELL else wrong_lines()[misses % WRONG.size()])
		return false
	added.append(bin)
	if bin == BELL:
		bell_t = 1.0; send_t = 1.0; chime.play()
		settle = SETTLE_SECONDS; tag_text = "+1 %s SENT" % ticket().name; tag_t = 1.0
	else:
		drop_t = 1.0; plop.pitch_scale = .95 + .1 * added.size(); plop.play()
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
		# A tap adds it (or rings the bell); a drag adds a food item only when dropped on the plate.
		if p.distance_to(press_at) <= TAP_SLOP or (from != BELL and bowl_rect.grow(12).has_point(p)): add(from)
		queue_redraw()

func _process(delta: float) -> void:
	if quip_left > 0.0:
		quip_left -= delta
		if quip_left <= 0.0 and not completed: update_text()
	if not visible: return
	time += delta; tag_t = maxf(0.0, tag_t - delta * 1.2); shake = maxf(0.0, shake - delta * 3.0); drop_t = maxf(0.0, drop_t - delta * 3.0); bell_t = maxf(0.0, bell_t - delta * 1.5); send_t = maxf(0.0, send_t - delta * 1.6)
	if not frozen and not completed and settle > 0.0:
		settle -= minf(delta, .1) # capped, like the other stations
		if settle <= 0.0: settle = 0.0; bowl_done()
	queue_redraw()

static func item_color(bin: int) -> Color:
	match bin:
		0: return P.TOAST.lightened(.2)
		1: return P.PATTY.lightened(.15)
		2: return P.TOAST.lerp(P.CHEESE, .4)
		3: return P.GREEN.darkened(.1)
		4: return P.IVORY.lerp(P.GREEN, .2)
		5: return P.AMBER.lightened(.15)
	return P.BRASS

static func item_name(bin: int) -> String: return "RING BELL" if bin == BELL else BINS[bin]

func _draw() -> void:
	var hc := contrast
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK if hc else Color(P.PANEL, .96))
	draw_rect(Rect2(Vector2.ZERO, size), P.hc(P.BORDER, hc), false, 2.0)
	# The pass: a steel shelf under amber heat lamps.
	draw_texture_rect(P.brushed_steel(), area, true, Color.BLACK if hc else P.STEEL_WORN.lightened(.05))
	draw_rect(area, P.hc(P.STEEL_DARK, hc), false, 2.0)
	if not hc and bins.size() == 6:
		var rail := Rect2(bins[0].position, bins[5].end - bins[0].position)
		for k in 3:
			var lx := rail.position.x + rail.size.x * (k + .5) / 3.0
			draw_circle(Vector2(lx, rail.position.y + rail.size.y * .5), rail.size.x * .2, Color(P.AMBER, .08 + .02 * sin(time * 2.0 + k)))
	draw_ticket(hc)
	draw_bowl(hc)
	draw_bell(hc)
	for i in bins.size(): draw_bin(i, hc)
	if holding >= 0 and holding != BELL and drag_at.distance_to(press_at) > TAP_SLOP:
		if hc: # high contrast: the sprite on a black disc with a white ring
			draw_circle(drag_at, 36, Color.BLACK)
			draw_arc(drag_at, 36, 0, TAU, 28, Color.WHITE, 3.0)
		if not Food.at(self, Food.hc_id(FOOD[holding]) if hc else FOOD[holding], drag_at, 64.0):
			draw_circle(drag_at, 22, Color.WHITE if hc else item_color(holding))
			draw_arc(drag_at, 22, 0, TAU, 20, Color.BLACK, 2.0)
	if tag_t > 0.0 and tag_text != "":
		var f := UI.display; var fs := 22 + (4 if large else 0)
		var at := bowl_rect.get_center() + Vector2(-f.get_string_size(tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * .5, -bowl_rect.size.y * .45 - (1.0 - tag_t) * 24.0)
		draw_string(f, at, tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(P.hc(P.GOLD, hc, "accent"), minf(1.0, tag_t * 1.6)))

func draw_ticket(hc: bool) -> void:
	# A dinner ticket on the rail: table, then sandwich, garnish and the bell, ticked off as they're done.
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
		draw_string(UI.body, Vector2(r.position.x + 26, y), item_name(item), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 30, fs - 1, Color(.1, .1, .1) if not done else Color(.35, .35, .35))
		var bx := Vector2(r.position.x + 14, y - fs * .35)
		if done:
			draw_polyline(PackedVector2Array([bx + Vector2(-6, 0), bx + Vector2(-2, 5), bx + Vector2(7, -6)]), Color.BLACK if hc else P.GREEN.darkened(.2), 3.0)
			draw_line(Vector2(r.position.x + 26, y - fs * .3), Vector2(r.position.x + 26 + minf(r.size.x - 34, fs * 6.0), y - fs * .3), Color(0, 0, 0, .5), 1.5)
		else:
			draw_rect(Rect2(bx - Vector2(6, 6), Vector2(12, 12)), Color.BLACK, false, 1.5)

func draw_bowl(hc: bool) -> void:
	# A white dinner plate; it slides right off the pass when the ticket is sent.
	var c := bowl_rect.get_center()
	if settle > 0.0: c.x += (1.0 - settle / SETTLE_SECONDS) * bowl_rect.size.x * .15 # a short nudge toward the dining room
	var rr := minf(bowl_rect.size.x, bowl_rect.size.y) * .46
	if not hc: draw_circle(c + Vector2(4, 6), rr, Color(0, 0, 0, .3))
	draw_circle(c, rr, Color.WHITE if hc else P.CERAMIC_RIM)
	draw_arc(c, rr * .8, 0, TAU, 40, Color.BLACK if hc else P.CERAMIC_SHADE, 3.0)
	if hc: draw_arc(c, rr - 2.0, 0, TAU, 48, Color.BLACK, 4.0) # high contrast: bold rim so the plate reads as a plate
	for k in mini(added.size(), 2):
		var bin: int = added[k]; var col := Color(.7, .7, .7) if hc else item_color(bin)
		var bounce := (1.0 - drop_t) if k == added.size() - 1 and bin != BELL else 1.0
		if k == 0 and Food.at(self, Food.hc_id(FOOD[bin]) if hc else FOOD[bin], c + Vector2(-rr * .12, -rr * .1), rr * 1.25 * bounce):
			pass # Sandwich sprite, centred on the plate.
		elif k > 0 and bin < FOOD.size() and Food.at(self, Food.hc_id(FOOD[bin]) if hc else FOOD[bin], c + Vector2(rr * .5, rr * .45), rr * .62 * bounce):
			pass # Garnish sprite at the side of the plate.
		elif k == 0:
			# Sandwich: a square cut on the diagonal, the two halves pulled slightly apart, filling at the cut.
			var h := rr * .38 * bounce; var o := c + Vector2(-rr * .1, -rr * .05); var gap := Vector2(rr * .05, -rr * .05)
			var halves := [PackedVector2Array([o + Vector2(-h, -h) + gap, o + Vector2(h, -h) + gap, o + Vector2(h, h) + gap]), PackedVector2Array([o + Vector2(-h, -h) - gap, o + Vector2(h, h) - gap, o + Vector2(-h, h) - gap])]
			for half in halves:
				draw_colored_polygon(half, col)
				draw_polyline(PackedVector2Array([half[0], half[1], half[2], half[0]]), col.darkened(.4) if not hc else Color.BLACK, 2.0)
			if not hc:
				var fill: Color = [P.GREEN.lightened(.1), P.PATTY, P.CHEESE][bin]
				draw_line(o + Vector2(-h, -h) + gap * .3, o + Vector2(h, h) + gap * .3, fill, 4.0)
				draw_line(o + Vector2(-h, -h) - gap * .3, o + Vector2(h, h) - gap * .3, P.IVORY.darkened(.1), 2.0)
		else:
			# Garnish at the side of the plate.
			var g := c + Vector2(rr * .5, rr * .45)
			match bin:
				3: draw_rect(Rect2(g - Vector2(rr * .2, rr * .06) * bounce, Vector2(rr * .4, rr * .12) * bounce), col)
				4:
					draw_circle(g, rr * .17 * bounce, Color.WHITE if hc else P.STEEL.lightened(.2)); draw_circle(g, rr * .13 * bounce, col)
				5:
					for j in 5: draw_circle(g + Vector2(cos(j * 1.3), sin(j * 1.3)) * rr * .1, rr * .08 * bounce, col.lightened(.05 * j))
	if settle > 0.0: draw_arc(c, rr + 6, 0, TAU, 40, P.hc(P.GREEN.lightened(.2), hc, "accent"), 4.0)
	draw_arc(c, rr, 0, TAU, 40, Color.WHITE if hc else P.STEEL_DARK, 2.0)

func draw_bell(hc: bool) -> void:
	# Brass service bell on a black base; it swings after a ring and glows gold when it's the next step.
	var r := bell_rect
	var ready := next_item() == BELL and settle <= 0.0 and not completed
	if ready: draw_rect(r.grow(4), Color(P.hc(P.GOLD, hc, "accent"), .5 + .4 * sin(time * 8.0)), false, 3.0)
	# Label strip under the bell (never under the base), text shrunk to fit narrow landscape columns.
	var fs := 13 + (3 if large else 0)
	while fs > 9 and UI.body.get_string_size("BELL", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 6: fs -= 1
	var strip := Rect2(r.position.x, r.end.y - fs - 8, r.size.x, fs + 8)
	var base := Vector2(r.get_center().x, strip.position.y - 4)
	var w := minf(r.size.x, (strip.position.y - r.position.y)) * .42
	var tilt := sin(bell_t * 20.0) * .12 * bell_t
	if BELL == shake_bin and shake > 0.0: base.x += sin(time * 60.0) * 5.0 * shake
	var plinth := Rect2(base - Vector2(w * 1.1, w * .35), Vector2(w * 2.2, w * .35))
	draw_rect(plinth, Color.WHITE if hc else P.RUBBER)
	if hc: draw_rect(plinth, Color.BLACK, false, 2.0)
	var dome := PackedVector2Array()
	for k in 17:
		var a := PI + PI * k / 16.0
		dome.append(base - Vector2(0, w * .35) + Vector2(cos(a) * w, sin(a) * w * .9).rotated(tilt))
	draw_colored_polygon(dome, P.hc(P.BRASS, hc, "accent") if hc else P.BRASS)
	if hc: # high contrast: gold dome with a black outline, like the HUD accent
		var rim := dome.duplicate(); rim.append(dome[0]); draw_polyline(rim, Color.BLACK, 3.0)
	base -= Vector2(0, w * .35)
	if not hc: draw_arc(base + Vector2(-w * .3, -w * .45).rotated(tilt), w * .35, PI * 1.1, PI * 1.5, 8, Color(1, .95, .8, .6), 3.0)
	draw_line(base + Vector2(0, -w * .9).rotated(tilt), base + Vector2(0, -w * 1.15).rotated(tilt), Color.WHITE if hc else P.BRASS.darkened(.3), 4.0)
	draw_circle(base + Vector2(0, -w * 1.2).rotated(tilt), w * .12, Color.WHITE if hc else P.BRASS.darkened(.1))
	draw_rect(strip, Color.BLACK if hc else P.IVORY.lightened(.08))
	draw_rect(strip, Color.WHITE if hc else P.STEEL_DARK, false, 2.0)
	draw_string(UI.body, Vector2(strip.position.x + 3, strip.end.y - 5), "BELL", HORIZONTAL_ALIGNMENT_CENTER, strip.size.x - 6, fs, Color.WHITE if hc else P.STEEL_DARK)

func draw_bin(i: int, hc: bool) -> void:
	var r: Rect2 = bins[i]
	if i == shake_bin and shake > 0.0: r.position.x += sin(time * 60.0) * 6.0 * shake
	# A plate-ready portion under the lamp, on a steel tray with a label strip.
	draw_rect(r, Color(.2, .2, .2) if hc else P.STEEL.darkened(.05))
	var inner := r.grow(-6); inner.size.y -= 20 + (3 if large else 0)
	draw_rect(inner, Color(.3, .3, .3) if hc else P.CERAMIC_RIM.darkened(.05))
	var c := inner.get_center(); var rr := minf(inner.size.x, inner.size.y) * .38
	var col := Color(.65, .65, .65) if hc else item_color(i)
	if hc and Food.hc_tile(self, FOOD[i], inner):
		pass # High contrast: the same portion sprite on a black tile, white frame.
	elif not hc and Food.fit(self, FOOD[i], inner.grow(-3)):
		pass # Plate-ready portion sprite under the lamp.
	elif i < 3:
		draw_colored_polygon(PackedVector2Array([c + Vector2(-rr, rr * .6), c + Vector2(rr, rr * .6), c + Vector2(0, -rr * .8)]), col)
		if not hc: draw_line(c + Vector2(-rr * .5, 0), c + Vector2(rr * .5, 0), [P.GREEN, P.PATTY, P.CHEESE][i], 4.0)
	else:
		match i:
			3: draw_rect(Rect2(c - Vector2(rr, rr * .25), Vector2(rr * 2, rr * .5)), col)
			4: draw_circle(c, rr * .8, col)
			5:
				for j in 6: draw_circle(c + Vector2(cos(j * 1.1), sin(j * 1.1)) * rr * .45, rr * .35, col.lightened(.04 * j))
	var fs := 13 + (3 if large else 0)
	draw_string(UI.body, Vector2(r.position.x + 4, r.end.y - 6), BINS[i], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, fs, Color.WHITE if hc else P.STEEL_DARK)
	draw_rect(r, Color.WHITE if hc else P.STEEL_DARK, false, 2.0)
