extends Control
## Isolated dish-pit minigame for the full-day preview: scrub -> rinse -> rack, three plates.
## Drag gestures or the big tap button; the caller completes the existing wash action on `finished`.
## No rewards live here. Interim progress is whole racked plates only (see day.gd record_wash_progress).
signal progressed(racked: int)
signal finished
signal cancelled
const UI = preload("res://scripts/ui_style.gd")
const PLATES := 3
const GRID := 9
const SCRUB_DONE := .9 # fraction of the plate's grime removed before it can be rinsed
const RINSE_SECONDS := 1.7 # held under the running tap
const TAP_SCRUB := .25 # each accessible tap removes this share of the original grime
const TAP_RINSE := .34
const STROKE_STEP := 6.0
const STROKE_BITE := .035 # grime removed per brush sample at the brush centre
enum Step {SCRUB, RINSE, RACK, DONE}
const STEP_NAMES := ["SCRUB", "RINSE", "RACK"]
const HINTS := ["Drag back and forth across the grime", "Drag the plate under the running tap", "Drag the clean plate onto the rack"]
const TAP_TEXT := ["Tap: scrub", "Tap: rinse", "Tap: rack"]
const QUIPS := ["One down. The sponge remains undefeated.", "Two. Somewhere a server is stacking more.", "Rack's full. Hands smell like lemon and regret."]
# Plate grime looks: ketchup smear, grease ring, baked-on cheese (two stubborn cells).
const GRIME_COLORS := [Color("#7a3a22"), Color("#5c4a2a"), Color("#8a6a2a")]
var racked := 0
var step := Step.SCRUB
var grime := PackedFloat32Array()
var grime_start := PackedFloat32Array()
var grime_total := 0.0
var rinse := 0.0
var frozen := false
var completed := false
var plate_pos := Vector2.ZERO
var plate_goal := Vector2.ZERO
var holding := false
var grab := Vector2.ZERO
var pointer := -99
var last_point := Vector2.INF
var suds: Array = [] # [pos relative to plate, radius, life]
var drops: Array = [] # [pos, velocity, life]
var sparkle := 0.0
var time := 0.0
var started_at := 0
var large := false
var contrast := false
var rng := RandomNumberGenerator.new()
# Geometry, rebuilt on resize.
var area := Rect2()
var basin := Rect2()
var rack := Rect2()
var home := Vector2.ZERO
var stream_x := 0.0
var radius := 60.0
# Controls.
var title: Label
var hint: Label
var tap_button: Button
var cancel_button: Button
var water: AudioStreamPlayer
var scrub_sound: AudioStreamPlayer
var clink: AudioStreamPlayer
var scrub_cooldown := 0.0
var water_level := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	rng.seed = 26
	title = _label(26, UI.GOLD); add_child(title)
	hint = _label(19, UI.CREAM); hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(hint)
	cancel_button = _button("Step away", func(): cancel())
	tap_button = _button("Tap: scrub", func(): tap())
	water = _player(_noise_loop(), -60.0); scrub_sound = _player(_scrub_burst(), -17.0); clink = _player(_clink_tone(), -13.0)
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
func _wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray(); data.resize(samples.size() * 2)
	for i in samples.size(): data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050; w.stereo = false; w.data = data
	if loop: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = samples.size()
	return w

func _noise_loop() -> AudioStreamWAV:
	# Running tap: low-passed noise with a slow burble, cross-faded so the loop has no click.
	var n := 22050; var raw := PackedFloat32Array(); raw.resize(n); var y := 0.0
	for i in n:
		y += (rng.randf_range(-1, 1) - y) * .16; raw[i] = y * (.75 + .25 * sin(i * TAU * 7.0 / n))
	var out := PackedFloat32Array(); out.resize(n)
	for i in n:
		var t := float(i) / n; out[i] = raw[i] * (1.0 - t) + raw[(i + n / 2) % n] * t
	return _wav(out, true)

func _scrub_burst() -> AudioStreamWAV:
	var n := 2400; var s := PackedFloat32Array(); s.resize(n); var prev := 0.0
	for i in n:
		var x := rng.randf_range(-1, 1); var env := sin(PI * i / n); s[i] = (x - prev) * .55 * env; prev = x
	return _wav(s)

func _clink_tone() -> AudioStreamWAV:
	var n := 4400; var s := PackedFloat32Array(); s.resize(n)
	for i in n:
		var t := float(i) / 22050.0; s[i] = (sin(TAU * 1760.0 * t) * .5 + sin(TAU * 2637.0 * t) * .3) * exp(-t * 26.0)
	return _wav(s)

## Open at the saved number of racked plates (never the full count).
func begin(already_racked: int) -> void:
	var target := clampi(already_racked, 0, PLATES - 1)
	# Stepping away and back in the same session keeps the plate in hand; a cold start redoes it.
	var keep := not completed and target == racked and grime.size() == GRID * GRID
	racked = target; completed = false; frozen = false
	started_at = Time.get_ticks_msec(); show(); layout()
	if keep: update_text()
	else: new_plate()
	water.play(); water_level = 0.0

func new_plate() -> void:
	step = Step.SCRUB; rinse = 0.0; holding = false; pointer = -99; last_point = Vector2.INF; suds.clear(); sparkle = 0.0
	plate_pos = home; plate_goal = home
	grime.resize(GRID * GRID); grime_start.resize(GRID * GRID); grime_total = 0.0
	var r := RandomNumberGenerator.new(); r.seed = 900 + racked
	var c := (GRID - 1) * .5
	for j in GRID:
		for i in GRID:
			var k := j * GRID + i; var d := Vector2(i - c, j - c) / c; var g := 0.0
			if d.length() <= .92:
				match racked:
					0: g = clampf(1.15 - absf(d.y - d.x * .45 - .05) * 2.6, 0, 1) # diagonal smear
					1: g = clampf(1.0 - absf(d.length() - .62) * 4.2, 0, 1) # grease ring
					_: g = clampf(1.0 - (d - Vector2(.15, -.1)).length() * 1.5, 0, 1) # baked-on centre
				if g > 0.0: g = clampf(g + r.randf_range(-.15, .15), .25, 1.0)
				if racked == 2 and g > .85: g = 1.6 # stubborn: takes a couple more passes
			grime[k] = g; grime_start[k] = g; grime_total += g
	update_text()

func cell_pos(k: int) -> Vector2:
	var c := (GRID - 1) * .5
	return plate_pos + Vector2(k % GRID - c, floori(float(k) / GRID) - c) * (radius * 1.7 / GRID)

func clean_fraction() -> float:
	if grime_total <= 0.0: return 1.0
	var left := 0.0
	for g in grime: left += g
	return clampf(1.0 - left / grime_total, 0.0, 1.0)

func step_progress() -> float:
	match step:
		Step.SCRUB: return clampf(clean_fraction() / SCRUB_DONE, 0, 1)
		Step.RINSE: return clampf(rinse, 0, 1)
		Step.RACK: return 0.0
	return 1.0

func on_plate(p: Vector2) -> bool: return p.distance_to(plate_pos) <= radius * 1.08

func in_stream() -> bool: return absf(plate_pos.x - stream_x) < radius * .55 and basin.grow(radius * .2).has_point(plate_pos)

func in_rack() -> bool: return rack.grow(radius * .25).has_point(plate_pos)

func layout() -> void:
	if not title: return
	var big := 6 if large else 0
	title.add_theme_font_size_override("font_size", 26 + big); hint.add_theme_font_size_override("font_size", 19 + big)
	# Step away sits top-right, away from the thumb's joystick corner; the big tap spans the bottom.
	var narrow := size.x < 700.0
	var head := (128.0 + big * 5.0) if narrow else (80.0 + big * 3.0)
	var foot := 86.0
	cancel_button.size = Vector2(150, 66); cancel_button.position = Vector2(size.x - 164, 8)
	title.position = Vector2(16, 8 if not narrow else 20); title.size = Vector2(size.x - 196, 34 + big)
	# Narrow (portrait) screens put the hint under the header row, full width, two lines.
	hint.position = Vector2(16, 80) if narrow else Vector2(16, 42 + big)
	hint.size = Vector2(size.x - 32 if narrow else size.x - 196, (48 + big * 2) if narrow else 34 + big)
	tap_button.position = Vector2(14, size.y - 80); tap_button.size = Vector2(size.x - 28, 72)
	area = Rect2(14, head + 14, size.x - 28, size.y - head - 14 - foot)
	if area.size.x >= area.size.y * 1.15:
		basin = Rect2(area.position, Vector2(area.size.x * .68, area.size.y))
		rack = Rect2(area.position + Vector2(area.size.x * .72, area.size.y * .08), Vector2(area.size.x * .28, area.size.y * .9))
	else:
		basin = Rect2(area.position, Vector2(area.size.x, area.size.y * .64))
		rack = Rect2(area.position + Vector2(area.size.x * .12, area.size.y * .69), Vector2(area.size.x * .76, area.size.y * .31))
	radius = maxf(30.0, minf(basin.size.x / 4.6, basin.size.y / 2.4))
	var centre := basin.get_center() + Vector2(0, radius * .12)
	home = centre - Vector2(radius * 1.15, 0); stream_x = centre.x + radius * 1.15
	# A rotation mid-plate re-seats it: home to scrub/rinse, under the tap once rinsed.
	release_pointer()
	plate_goal = Vector2(stream_x, centre.y) if step == Step.RACK else home
	plate_pos = plate_goal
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
	if step == Step.DONE:
		title.text = "RACK FULL"; hint.text = QUIPS[PLATES - 1]; tap_button.disabled = true; return
	title.text = "PLATE %d/%d  •  %s" % [racked + 1, PLATES, STEP_NAMES[step]]
	hint.text = HINTS[step]; tap_button.text = TAP_TEXT[step]; tap_button.disabled = false

func freeze(on: bool) -> void:
	frozen = on; release_pointer()
	if on: water.stop(); scrub_sound.stop()
	elif visible and not completed: water.play()

func release_pointer() -> void:
	pointer = -99; last_point = Vector2.INF
	if holding:
		holding = false; plate_goal = plate_pos if area.has_point(plate_pos) else home

func close() -> void:
	release_pointer(); water.stop(); scrub_sound.stop(); hide()

func cancel() -> void:
	if completed: return
	close(); cancelled.emit()

## Accessible alternative: one tap does a fixed share of the current step; no drag needed.
func tap() -> void:
	if frozen or completed or not visible: return
	match step:
		Step.SCRUB:
			for k in grime.size():
				if grime[k] > 0.0:
					grime[k] = maxf(0.0, grime[k] - grime_start[k] * TAP_SCRUB)
					if k % 3 == racked % 3: add_suds(cell_pos(k))
			play_scrub(); check_scrub()
		Step.RINSE:
			plate_goal = Vector2(stream_x, plate_pos.y); rinse += TAP_RINSE; spray(); check_rinse()
		Step.RACK:
			plate_goal = rack.get_center(); rack_plate()
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if frozen or completed: accept_event(); return
	var id := -99; var pressed := false; var moved := false; var p := Vector2.ZERO
	if e is InputEventScreenTouch: id = e.index; pressed = e.pressed; p = e.position
	elif e is InputEventScreenDrag: id = e.index; moved = true; p = e.position
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION: id = -2; pressed = e.pressed; p = e.position
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and pointer == -2: id = -2; moved = true; p = e.position
	else: return
	accept_event()
	if moved:
		if id == pointer: move_to(p)
	elif pressed:
		if pointer == -99: press(id, p)
	elif id == pointer:
		finish_drag()

func press(id: int, p: Vector2) -> void:
	if step == Step.SCRUB and on_plate(p):
		pointer = id; last_point = p; scrub_sample(p)
	elif step in [Step.RINSE, Step.RACK] and on_plate(p):
		pointer = id; holding = true; grab = plate_pos - p
	queue_redraw()

func move_to(p: Vector2) -> void:
	if step == Step.SCRUB:
		if last_point == Vector2.INF: last_point = p; return
		var d := last_point.distance_to(p)
		var n := int(d / STROKE_STEP)
		# Distance-based, so duplicated or emulated events at one point add nothing.
		for i in n: scrub_sample(last_point.lerp(p, float(i + 1) / maxf(1, n)))
		if n > 0: last_point = p; play_scrub(); check_scrub()
	elif holding:
		plate_pos = (p + grab).clamp(area.position, area.end); plate_goal = plate_pos
	queue_redraw()

func finish_drag() -> void:
	pointer = -99; last_point = Vector2.INF
	if holding:
		holding = false; plate_goal = plate_pos
		if step == Step.RACK and in_rack(): rack_plate()

func scrub_sample(p: Vector2) -> void:
	var brush := radius * .3
	for k in grime.size():
		if grime[k] <= 0.0: continue
		var d := cell_pos(k).distance_to(p)
		if d < brush:
			grime[k] = maxf(0.0, grime[k] - STROKE_BITE * (1.0 - d / brush * .6))
	if rng.randf() < .35: add_suds(p + Vector2(rng.randf_range(-brush, brush), rng.randf_range(-brush, brush)) * .6)

func add_suds(at: Vector2) -> void:
	if suds.size() < 48: suds.append([at - plate_pos, rng.randf_range(4, 10) * radius / 70.0, 1.0])

func check_scrub() -> void:
	if step != Step.SCRUB or clean_fraction() < SCRUB_DONE: return
	for k in grime.size(): grime[k] = 0.0
	step = Step.RINSE; sparkle = 1.0; update_text()

func check_rinse() -> void:
	if step != Step.RINSE or rinse < 1.0: return
	rinse = 1.0; suds.clear(); step = Step.RACK; sparkle = 1.0; update_text()

func rack_plate() -> void:
	if step != Step.RACK or completed: return
	racked += 1; clink.pitch_scale = 1.0 + racked * .06; clink.play()
	hint.text = QUIPS[racked - 1]
	if racked >= PLATES:
		completed = true; step = Step.DONE; update_text(); water.stop(); queue_redraw()
		finished.emit()
		return
	progressed.emit(racked)
	new_plate(); hint.text = QUIPS[racked - 1] + "  " + HINTS[0]

func play_scrub() -> void:
	if scrub_cooldown > 0.0: return
	scrub_cooldown = .09; scrub_sound.pitch_scale = rng.randf_range(.85, 1.25); scrub_sound.play()

func spray() -> void:
	for i in 3: drops.append([Vector2(stream_x + rng.randf_range(-radius * .2, radius * .2), plate_pos.y), Vector2(rng.randf_range(-90, 90), rng.randf_range(-160, -40)), 1.0])

func _process(delta: float) -> void:
	if not visible: return
	time += delta; scrub_cooldown = maxf(0.0, scrub_cooldown - delta); sparkle = maxf(0.0, sparkle - delta * 1.6)
	if not frozen and not completed:
		if not holding: plate_pos = plate_pos.lerp(plate_goal, minf(1.0, delta * 12.0))
		var rinsing := step == Step.RINSE and in_stream()
		if rinsing:
			rinse += delta / RINSE_SECONDS
			if rng.randf() < .6: spray()
			check_rinse()
		water_level = lerpf(water_level, 1.0 if rinsing else .25, minf(1.0, delta * 6.0))
		water.volume_db = linear_to_db(maxf(.001, water_level)) - 15.0
		for s in suds: s[2] -= delta * (1.6 if rinsing else 0.0)
		suds = suds.filter(func(s): return s[2] > 0.0)
	for d in drops:
		d[1].y += 520.0 * delta; d[0] += d[1] * delta; d[2] -= delta * 2.2
	drops = drops.filter(func(d): return d[2] > 0.0)
	queue_redraw()

## Many small circles become one triangle-array draw per layer (phone draw-call budget).
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()
func bcircle(c: Vector2, r: float, col: Color) -> void:
	var base := _pts.size(); _pts.append(c); _cols.append(col)
	for i in 10:
		var a := TAU * i / 10.0; _pts.append(c + Vector2(cos(a), sin(a)) * r); _cols.append(col)
	for i in 10: _idx.append_array([base, base + 1 + i, base + 1 + (i + 1) % 10])
func flush() -> void:
	if not _idx.is_empty(): RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols)
	_pts.clear(); _cols.clear(); _idx.clear()
func _draw() -> void:
	var panel := Color.BLACK if contrast else Color("#1b1715", .96)
	draw_rect(Rect2(Vector2.ZERO, size), panel)
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE if contrast else Color("#b08a4f"), false, 2.0)
	# Step progress bar under the header.
	var bar := Rect2(16, area.position.y - 12, size.x - 32, 8)
	draw_rect(bar, Color("#3a302a")); draw_rect(Rect2(bar.position, Vector2(bar.size.x * step_progress(), bar.size.y)), Color("#e1b66b") if not contrast else Color.WHITE)
	# Worn steel basin: rim, scuffed bowl, drain, grey dishwater with foam, a tired sponge.
	draw_rect(basin, Color("#6d7270")); draw_rect(basin.grow(-5), Color("#2b3033")); draw_rect(basin.grow(-9), Color("#3b4144"))
	for i in 7: draw_line(basin.position + Vector2(basin.size.x * (.08 + i * .13), basin.size.y * (.18 + .05 * (i % 3))), basin.position + Vector2(basin.size.x * (.15 + i * .13), basin.size.y * (.22 + .05 * (i % 3))), Color("#596063"), 1.0)
	var water_top := basin.end.y - basin.size.y * .24
	draw_rect(Rect2(Vector2(basin.position.x + 9, water_top), Vector2(basin.size.x - 18, basin.end.y - 9 - water_top)), Color("#56625d", .85))
	for i in int(basin.size.x / 14.0):
		bcircle(Vector2(basin.position.x + 14 + i * 14, water_top + sin(i * 1.3 + time * 1.5) * 1.5), 4.0 + (i * 7 % 5), Color("#c9c9bd", .35))
	draw_circle(Vector2(basin.get_center().x, basin.end.y - basin.size.y * .1), 9, Color("#1f2224")); draw_arc(Vector2(basin.get_center().x, basin.end.y - basin.size.y * .1), 9, 0, TAU, 16, Color("#8a8f8c"), 2.0)
	var sponge := Rect2(basin.position + Vector2(14, 14), Vector2(radius * .55, radius * .32))
	draw_rect(sponge, Color("#b3a33a")); draw_rect(Rect2(sponge.position, Vector2(sponge.size.x, sponge.size.y * .38)), Color("#3f5a2e"))
	for i in 4: bcircle(sponge.position + Vector2(sponge.size.x * (.2 + i * .2), sponge.size.y * .7), 1.6, Color("#5a4f22"))
	flush()
	# Faucet from the back-right wall: pipe, handle, spout.
	var spout := Vector2(stream_x, basin.position.y + 10)
	draw_line(Vector2(basin.end.x - 6, spout.y + 2), spout + Vector2(0, 2), Color("#9a9e9b"), 9.0)
	draw_rect(Rect2(spout + Vector2(-9, -2), Vector2(18, 20)), Color("#b9bcb8")); draw_rect(Rect2(spout + Vector2(-9, 14), Vector2(18, 4)), Color("#6d7270"))
	draw_rect(Rect2(Vector2(basin.end.x - 26, spout.y - 8), Vector2(10, 22)), Color("#8e4834"))
	var stream_bottom := water_top
	var flow := .35 + .65 * water_level
	for i in 4:
		var x := stream_x - 7 + i * 4.5 + sin(time * 9.0 + i) * 1.5
		draw_line(Vector2(x, spout.y + 18), Vector2(x, stream_bottom), Color("#a9cfdc", .25 + .3 * flow), 2.0 + flow)
	draw_circle(Vector2(stream_x, stream_bottom), 6.0 + 5.0 * flow, Color("#d8e6e8", .35 * flow))
	# Wire drying rack: frame, rails, tines; racked plates stand edge-on, the next slot glows.
	draw_rect(rack, Color("#221f1c")); draw_rect(rack, Color("#8a8f8c"), false, 3.0)
	draw_string(UI.display, rack.position + Vector2(10, 24), "DRYING RACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#b4a69c") if not contrast else Color.WHITE)
	var horizontal := rack.size.x > rack.size.y
	for i in PLATES:
		var slot := rack.position + (Vector2(rack.size.x * (i + .5) / PLATES, rack.size.y * .6) if horizontal else Vector2(rack.size.x * .5, rack.size.y * (.18 + (i + .5) * .82 / PLATES)))
		var plate_box := Rect2(slot - Vector2(radius * .16, radius * .7), Vector2(radius * .32, radius * 1.4)) if horizontal else Rect2(slot - Vector2(radius * .9, radius * .14), Vector2(radius * 1.8, radius * .28))
		if i < racked:
			draw_rect(plate_box, Color("#e9dfc6")); draw_rect(plate_box, Color("#c2b597"), false, 2.0)
		elif i == racked and step == Step.RACK:
			draw_rect(plate_box, Color("#e1b66b", .25 + .25 * sin(time * 6.0)))
		var tine := Color("#8a8f8c")
		if horizontal:
			for t in [-1, 1]: draw_line(slot + Vector2(t * radius * .26, -radius * .55), slot + Vector2(t * radius * .26, radius * .75), tine, 2.0)
		else:
			for t in [-1, 1]: draw_line(slot + Vector2(-radius, t * radius * .22), slot + Vector2(radius, t * radius * .22), tine, 2.0)
	if horizontal: draw_line(Vector2(rack.position.x + 8, rack.end.y - 14), Vector2(rack.end.x - 8, rack.end.y - 14), Color("#6f7472"), 3.0)
	else: draw_line(Vector2(rack.position.x + rack.size.x * .5 - radius * 1.1, rack.position.y + 34), Vector2(rack.position.x + rack.size.x * .5 - radius * 1.1, rack.end.y - 8), Color("#6f7472"), 3.0)
	if step == Step.RACK: draw_rect(rack.grow(4), Color("#e1b66b", .5 + .4 * sin(time * 6.0)), false, 3.0)
	if step == Step.RINSE: draw_line(Vector2(stream_x, basin.position.y + 30), Vector2(stream_x, stream_bottom), Color("#e1b66b", .18 + .14 * sin(time * 6.0)), radius * 1.1)
	if completed: return
	# The plate: rim, glaze, grime, suds, sparkle.
	draw_circle(plate_pos + Vector2(4, 6), radius, Color(0, 0, 0, .35))
	draw_circle(plate_pos, radius, Color("#d8ccb0")); draw_circle(plate_pos, radius * .74, Color("#e9dfc6"))
	draw_arc(plate_pos, radius * .74, 0, TAU, 40, Color("#c2b597"), 2.0)
	var tint: Color = GRIME_COLORS[racked % GRIME_COLORS.size()]
	var cell := radius * 1.7 / GRID
	for k in grime.size():
		if grime[k] > 0.0:
			# Two offset blobs per cell read as smeared food rather than dots.
			var a := minf(.9, grime[k] * .8)
			bcircle(cell_pos(k) + Vector2(sin(k * 1.7), cos(k * 2.3)) * cell * .18, cell * (.5 + .25 * minf(1.0, grime[k])), Color(tint, a))
			bcircle(cell_pos(k) + Vector2(cos(k * 3.1), sin(k * .7)) * cell * .3, cell * .32, Color(tint.darkened(.35), a * .8))
	for s in suds: bcircle(plate_pos + s[0], s[1], Color(1, 1, 1, .55 * minf(1.0, s[2])))
	flush()
	if sparkle > 0.0:
		for i in 4:
			var a := TAU * i / 4.0 + time
			var q := plate_pos + Vector2(cos(a), sin(a)) * radius * .55
			draw_line(q - Vector2(0, 7), q + Vector2(0, 7), Color(1, 1, 1, sparkle), 2.0); draw_line(q - Vector2(7, 0), q + Vector2(7, 0), Color(1, 1, 1, sparkle), 2.0)
	if step == Step.RINSE and in_stream():
		# Tap water lands on the plate: stream over the glaze, a splash ring, flying drops.
		var top := basin.position.y + 28
		for i in 4: draw_line(Vector2(stream_x - 7 + i * 4.5 + sin(time * 9.0 + i) * 1.5, top), Vector2(stream_x - 7 + i * 4.5, plate_pos.y), Color("#bfe0ea", .55), 3.0)
		draw_arc(Vector2(stream_x, plate_pos.y), 10 + 8 * fmod(time * 3.0, 1.0), 0, TAU, 18, Color(1, 1, 1, .6 * (1.0 - fmod(time * 3.0, 1.0))), 2.0)
	for d in drops: bcircle(d[0], 3.5, Color("#d6eef4", minf(1.0, d[2])))
	flush()
	if step == Step.SCRUB and clean_fraction() < .05:
		var t := fmod(time, 1.6) / 1.6
		draw_circle(plate_pos + Vector2(lerpf(-.5, .5, absf(t * 2.0 - 1.0)) * radius, radius * .1), 10, Color("#f2d28c", .6))
