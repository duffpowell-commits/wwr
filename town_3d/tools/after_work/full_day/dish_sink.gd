extends Control
## Isolated dish-pit minigame for the full-day preview: scrub -> rinse -> rack, three plates.
## Drag gestures or the big tap button; the caller completes the existing wash action on `finished`.
## No rewards live here. Interim progress is whole racked plates only (see day.gd record_wash_progress).
signal progressed(racked: int)
signal finished
signal cancelled
const UI = preload("res://scripts/ui_style.gd")
const P = preload("res://station_palette.gd")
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
const GRIME_COLORS := [P.KETCHUP, P.GREASE, P.CHEESE]
const RACK_TAGS := ["CLEAN-ISH", "HEALTH CODE ADJACENT", "GOOD ENOUGH FOR THE LINE"]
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
## Plates carried during RACK and let go of short of the rack (a minor slip for the grade; the plate just
## stays to rack again). Lifting after holding it under the tap, or a plain tap on the plate, is never a slip.
var misses := 0
var rack_drag_from := Vector2.INF # where a RACK-step pickup started; INF if the pickup began before RACK
var rack_drag_far := false
const SLIP_SLOP := 26.0
## Every counted slip says so: the close card must never name a mistake the player wasn't told about.
const SLIP_LINE := "Missed the rack: that's a slip. Drag it on."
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
# Visual-only state (never read by gameplay): sponge under the finger, food flakes, rack drop.
var vfx := RandomNumberGenerator.new()
var sponge_at := Vector2.INF
var sponge_t := 0.0
var flakes: Array = [] # [pos, velocity, life, colour]
var rack_anim := 0.0

## The quip for a finished round shows briefly, then the next round's own hint comes back (it used to linger
## into the next shelf/ticket, e.g. "Table 4 out" over Table 7).
const QUIP_SECONDS := 2.5
var quip_left := 0.0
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
	# Large portrait headings have their own row at every phase and zoom level.
	if narrow and large:
		title.position = Vector2(16, cancel_button.position.y + cancel_button.size.y + 4)
		title.size = Vector2(size.x - 32, title.get_line_height())
		hint.position.y = title.position.y + title.size.y + 4
		head = hint.position.y + hint.size.y
	# Reserve the tallest between-plate hint before positioning the basin.
	if narrow:
		for quip in QUIPS.slice(0, PLATES - 1):
			var message: String = quip + "  " + HINTS[0]
			var extent := UI.body.get_multiline_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, hint.size.x, 19 + big)
			head = maxf(head, hint.position.y + extent.y + hint.get_theme_constant("line_spacing") * ceilf(extent.y / hint.get_line_height()))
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
					if k % 5 == 0: flake(cell_pos(k))
			sponge_at = plate_pos + Vector2(vfx.randf_range(-.4, .4), vfx.randf_range(-.3, .3)) * radius; sponge_t = .45
			play_scrub(); check_scrub()
		Step.RINSE:
			plate_goal = Vector2(stream_x, plate_pos.y); rinse += TAP_RINSE; spray(); check_rinse()
		Step.RACK:
			plate_goal = rack.get_center(); rack_plate()
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if frozen or completed: accept_event(); return
	var id := -99; var pressed := false; var moved := false; var p := Vector2.ZERO
	if e is InputEventScreenTouch:
		id = e.index; pressed = e.pressed; p = e.position
		# A system-cancelled touch (gesture nav, call) is not a drop: let go of the plate, never rack it.
		if e.canceled and id == pointer:
			accept_event(); pointer = -99; last_point = Vector2.INF; holding = false; plate_goal = plate_pos; return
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
		pointer = id; last_point = p; sponge_at = p; scrub_sample(p)
	elif step in [Step.RINSE, Step.RACK] and on_plate(p):
		pointer = id; holding = true; grab = plate_pos - p
		rack_drag_from = p if step == Step.RACK else Vector2.INF; rack_drag_far = false
	queue_redraw()

func move_to(p: Vector2) -> void:
	if step == Step.SCRUB:
		if last_point == Vector2.INF: last_point = p; return
		var d := last_point.distance_to(p)
		var n := int(d / STROKE_STEP)
		# Distance-based, so duplicated or emulated events at one point add nothing.
		for i in n: scrub_sample(last_point.lerp(p, float(i + 1) / maxf(1, n)))
		if n > 0: last_point = p; sponge_at = p; play_scrub(); check_scrub()
	elif holding:
		plate_pos = (p + grab).clamp(area.position, area.end); plate_goal = plate_pos
		if rack_drag_from != Vector2.INF and p.distance_to(rack_drag_from) > SLIP_SLOP: rack_drag_far = true
	queue_redraw()

func finish_drag() -> void:
	pointer = -99; last_point = Vector2.INF
	if holding:
		holding = false; plate_goal = plate_pos
		if step == Step.RACK:
			if in_rack(): rack_plate()
			elif rack_drag_from != Vector2.INF and rack_drag_far:
				misses += 1; hint.text = SLIP_LINE; quip_left = 0.0; clink.pitch_scale = .55; clink.play()
		rack_drag_from = Vector2.INF; rack_drag_far = false

func scrub_sample(p: Vector2) -> void:
	var brush := radius * .3
	for k in grime.size():
		if grime[k] <= 0.0: continue
		var d := cell_pos(k).distance_to(p)
		if d < brush:
			grime[k] = maxf(0.0, grime[k] - STROKE_BITE * (1.0 - d / brush * .6))
			if vfx.randf() < .05: flake(cell_pos(k))
	sponge_t = .3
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
	racked += 1; rack_anim = 1.0; clink.pitch_scale = 1.0 + racked * .06; clink.play()
	hint.text = QUIPS[racked - 1]; quip_left = QUIP_SECONDS
	if racked >= PLATES:
		completed = true; step = Step.DONE; update_text(); water.stop(); queue_redraw()
		finished.emit()
		return
	progressed.emit(racked)
	new_plate(); hint.text = QUIPS[racked - 1] + "  " + HINTS[0]; quip_left = QUIP_SECONDS

func play_scrub() -> void:
	if scrub_cooldown > 0.0: return
	scrub_cooldown = .09; scrub_sound.pitch_scale = rng.randf_range(.85, 1.25); scrub_sound.play()

func flake(at: Vector2) -> void:
	if flakes.size() < 40:
		var tint: Color = GRIME_COLORS[racked % GRIME_COLORS.size()]
		flakes.append([at, Vector2(vfx.randf_range(-120, 120), vfx.randf_range(-170, -40)), 1.0, tint.darkened(vfx.randf_range(0, .3))])

func spray() -> void:
	for i in 3: drops.append([Vector2(stream_x + rng.randf_range(-radius * .2, radius * .2), plate_pos.y), Vector2(rng.randf_range(-90, 90), rng.randf_range(-160, -40)), 1.0])

func _process(delta: float) -> void:
	if quip_left > 0.0:
		quip_left -= delta
		if quip_left <= 0.0 and not completed: update_text()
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
		for s in suds:
			s[2] -= delta * (1.6 if rinsing else 0.0)
			if rinsing: s[0].y += 70.0 * delta # suds slide off under the tap
		suds = suds.filter(func(s): return s[2] > 0.0)
	for d in drops:
		d[1].y += 520.0 * delta; d[0] += d[1] * delta; d[2] -= delta * 2.2
	drops = drops.filter(func(d): return d[2] > 0.0)
	for f in flakes:
		f[1].y += 600.0 * delta; f[0] += f[1] * delta; f[2] -= delta * 2.0
	flakes = flakes.filter(func(f): return f[2] > 0.0)
	sponge_t = maxf(0.0, sponge_t - delta); rack_anim = maxf(0.0, rack_anim - delta * 1.4)
	queue_redraw()

## Batched geometry: many small shapes become one triangle-array draw per layer (phone draw budget).
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()
func bdisc(c: Vector2, r: float, inner: Color, outer: Color, seg := 10, squash := Vector2.ONE) -> void:
	var base := _pts.size(); _pts.append(c); _cols.append(inner)
	for i in seg:
		var a := TAU * i / seg; _pts.append(c + Vector2(cos(a) * squash.x, sin(a) * squash.y) * r); _cols.append(outer)
	for i in seg: _idx.append_array([base, base + 1 + i, base + 1 + (i + 1) % seg])
func bcircle(c: Vector2, r: float, col: Color) -> void: bdisc(c, r, col, col)
## Ring or arc band; `taper` fades the ends (crescent highlights).
func bring(c: Vector2, r0: float, r1: float, c0: Color, c1: Color, a0 := 0.0, a1 := TAU, seg := 24, taper := false) -> void:
	var base := _pts.size()
	for i in seg + 1:
		var t := float(i) / seg; var a := lerpf(a0, a1, t); var d := Vector2(cos(a), sin(a))
		var f := sin(PI * t) if taper else 1.0
		_pts.append(c + d * r0); _cols.append(Color(c0, c0.a * f)); _pts.append(c + d * r1); _cols.append(Color(c1, c1.a * f))
	for i in seg:
		var k := base + i * 2; _idx.append_array([k, k + 1, k + 3, k, k + 3, k + 2])
## Rect with a vertical (or horizontal) gradient.
func bquad(r: Rect2, c0: Color, c1: Color, vertical := true) -> void:
	var base := _pts.size()
	_pts.append_array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	_cols.append_array([c0, c1 if not vertical else c0, c1, c0 if vertical else c1])
	_idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
func flush() -> void:
	if not _idx.is_empty(): RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols)
	_pts.clear(); _cols.clear(); _idx.clear()

func _draw() -> void:
	var hc := contrast
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK if hc else Color(P.PANEL, .96))
	draw_rect(Rect2(Vector2.ZERO, size), P.hc(P.BORDER, hc), false, 2.0)
	var bar := Rect2(16, area.position.y - 12, size.x - 32, 8)
	bquad(bar, Color("#2a231f"), Color("#3a302a"))
	bquad(Rect2(bar.position, Vector2(bar.size.x * step_progress(), bar.size.y)), P.hc(P.GOLD, hc, "accent"), P.hc(P.AMBER, hc, "accent"))
	flush()
	draw_basin(hc)
	draw_faucet(hc)
	draw_rack(hc)
	if step == Step.RINSE: draw_line(Vector2(stream_x, basin.position.y + 30), Vector2(stream_x, basin.end.y - basin.size.y * .24), Color(P.GOLD, .14 + .12 * sin(time * 6.0)), radius * 1.1)
	if not (sponge_t > 0.0 and step == Step.SCRUB): draw_sponge(basin.position + Vector2(14 + radius * .3, 12 + radius * .2), -.12, 1.0, hc)
	if completed: return
	draw_plate(hc)
	if sponge_t > 0.0 and step == Step.SCRUB and sponge_at != Vector2.INF:
		var wob := sin(time * 40.0) * .12
		draw_sponge(sponge_at, -.3 + wob, 1.0 - .12 * absf(sin(time * 40.0)), hc)
	if step == Step.SCRUB and clean_fraction() < .05:
		var t := fmod(time, 1.6) / 1.6
		draw_circle(plate_pos + Vector2(lerpf(-.5, .5, absf(t * 2.0 - 1.0)) * radius, radius * .1), 10, Color("#f2d28c", .6))

func draw_basin(hc: bool) -> void:
	var steel := P.brushed_steel()
	# Worn brushed rim (kitchen steel recipe) around a darker, scuffed bowl.
	draw_texture_rect(steel, basin, true, Color.WHITE if hc else P.STEEL.lerp(Color.WHITE, .1))
	# Bowl: the same steel stretched 3x along the brushing and darkened, so streaks read as grain.
	draw_set_transform(basin.position + Vector2(8, 8), 0, Vector2(3, 1))
	draw_texture_rect(steel, Rect2(Vector2.ZERO, (basin.size - Vector2(16, 16)) / Vector2(3, 1)), true, Color(.14, .14, .14) if hc else Color(.3, .32, .33))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var bowl := basin.grow(-8)
	var water_top := basin.end.y - basin.size.y * .24
	# Bowl depth: shade the back wall, a lit lip and side falloff.
	bquad(Rect2(bowl.position, Vector2(bowl.size.x, bowl.size.y * .35)), Color(0, 0, 0, .45), Color(0, 0, 0, 0))
	bquad(Rect2(bowl.position, Vector2(18, bowl.size.y)), Color(0, 0, 0, .35), Color(0, 0, 0, 0), false)
	bquad(Rect2(Vector2(bowl.end.x - 18, bowl.position.y), Vector2(18, bowl.size.y)), Color(0, 0, 0, 0), Color(0, 0, 0, .35), false)
	bquad(Rect2(basin.position, Vector2(basin.size.x, 3)), Color(1, 1, 1, .35), Color(1, 1, 1, .05))
	# Years of waterline and rust freckles.
	bquad(Rect2(Vector2(bowl.position.x, water_top - 9), Vector2(bowl.size.x, 9)), Color(P.RUST, 0), Color(P.RUST, .35))
	for i in 9: bcircle(bowl.position + Vector2(bowl.size.x * fmod(i * .37 + .05, 1.0), bowl.size.y * (.3 + fmod(i * .23, .35))), 1.5 + i % 3, Color(P.RUST, .35))
	# Grey dishwater: gradient body, floating grease sheen, foam that drifts.
	bquad(Rect2(Vector2(bowl.position.x, water_top), Vector2(bowl.size.x, bowl.end.y - water_top)), Color(P.DISHWATER.lightened(.12), .9), Color(P.DISHWATER.darkened(.35), .95))
	for i in 3: bdisc(Vector2(bowl.position.x + bowl.size.x * (.2 + i * .3) + sin(time * .4 + i) * 12, water_top + (bowl.end.y - water_top) * .55), radius * .35, Color(P.AMBER, .12), Color(P.AMBER, 0), 12, Vector2(1.6, .35))
	var drain := Vector2(basin.get_center().x, basin.end.y - basin.size.y * .1)
	bdisc(drain, 11, Color("#0d0f10"), Color("#1f2224"), 14); bring(drain, 10, 13, P.hc(P.CHROME, hc), P.STEEL_WORN, 0, TAU, 16)
	var n := int(bowl.size.x / 13.0)
	for i in n:
		var x := bowl.position.x + 6 + i * 13 + sin(time * .7 + i * 2.1) * 3
		var r := 3.5 + (i * 7 % 5) * (1.0 + .12 * sin(time * 3.0 + i))
		bcircle(Vector2(x, water_top + sin(i * 1.3 + time * 1.5) * 1.5), r, Color(P.FOAM, .45))
		bcircle(Vector2(x - r * .3, water_top - r * .35 + sin(i * 1.3 + time * 1.5) * 1.5), r * .3, Color(1, 1, 1, .5))
	flush()
	# Ripple line on the water and fine scuffs on the steel.
	var ripple := PackedVector2Array()
	for i in 25:
		var x := lerpf(bowl.position.x, bowl.end.x, i / 24.0); ripple.append(Vector2(x, water_top + 6 + sin(x * .08 + time * 2.4) * 1.6))
	draw_polyline(ripple, Color(1, 1, 1, .18 if not hc else .6), 1.5)
	var scuffs := PackedVector2Array()
	for i in 8:
		var a := bowl.position + Vector2(bowl.size.x * (.06 + i * .12), bowl.size.y * (.15 + .07 * (i % 3)))
		scuffs.append_array([a, a + Vector2(bowl.size.x * .06, bowl.size.y * .03)])
	scuffs.append_array([drain - Vector2(9, 0), drain + Vector2(9, 0), drain - Vector2(0, 9), drain + Vector2(0, 9)])
	draw_multiline(scuffs, Color(1, 1, 1, .12) if not hc else Color.WHITE, 1.0)
	if hc: draw_rect(basin, Color.WHITE, false, 3.0)

func draw_faucet(hc: bool) -> void:
	var spout := Vector2(stream_x, basin.position.y + 10)
	var pipe_a := Vector2(basin.end.x - 6, spout.y + 2)
	# Chrome pipe: shadow, body, highlight. Red kitchen handle with a worn brass collar.
	draw_line(pipe_a + Vector2(0, 3), spout + Vector2(0, 5), Color(0, 0, 0, .45), 9.0)
	draw_line(pipe_a, spout + Vector2(0, 2), P.hc(P.CHROME.darkened(.15), hc), 9.0)
	draw_line(pipe_a + Vector2(0, -2), spout + Vector2(0, -1), Color(1, 1, 1, .55), 2.0)
	bquad(Rect2(spout + Vector2(-9, -3), Vector2(18, 20)), P.CHROME.lightened(.2), P.STEEL_WORN, false)
	bquad(Rect2(spout + Vector2(-9, 14), Vector2(18, 4)), P.STEEL_DARK, P.STEEL_DARK)
	bquad(Rect2(Vector2(basin.end.x - 28, spout.y - 12), Vector2(12, 26)), P.hc(P.RED.lightened(.15), hc, "accent"), P.RED.darkened(.3), false)
	bquad(Rect2(Vector2(basin.end.x - 30, spout.y + 10), Vector2(16, 5)), P.BRASS, P.BRASS.darkened(.3))
	# Running water: translucent column, highlights that flow downward, a splash ring at the surface.
	var bottom := basin.end.y - basin.size.y * .24
	var flow := .35 + .65 * water_level
	var w := 5.0 + 5.0 * flow
	bquad(Rect2(Vector2(stream_x - w * .5, spout.y + 18), Vector2(w, bottom - spout.y - 18)), Color(P.WATER, .25 + .25 * flow), Color(P.WATER, .45 + .3 * flow), false)
	var length := bottom - spout.y - 18
	for i in 6:
		var y := spout.y + 18 + fmod(time * 260.0 + i * length / 6.0, length)
		bquad(Rect2(Vector2(stream_x - w * .25, y), Vector2(w * .3, 10 + 6 * flow)), Color(1, 1, 1, .5 * flow), Color(1, 1, 1, .5 * flow))
	var ph := fmod(time * 2.5, 1.0)
	bring(Vector2(stream_x, bottom), 6 + 14 * ph, 8 + 14 * ph, Color(1, 1, 1, .5 * (1.0 - ph) * flow), Color(1, 1, 1, 0), PI, TAU, 14)
	bdisc(Vector2(stream_x, bottom), 6.0 + 5.0 * flow, Color(P.FOAM, .55 * flow), Color(P.FOAM, 0), 12, Vector2(1.4, .5))
	flush()

func draw_rack(hc: bool) -> void:
	var horizontal := rack.size.x > rack.size.y
	# Rubber drip tray under a chrome wire rack.
	bquad(rack, Color("#1d1a18"), Color("#2a2622"))
	var tray := Rect2(Vector2(rack.position.x + 6, rack.end.y - 16), Vector2(rack.size.x - 12, 10))
	bquad(tray, P.RUBBER.lightened(.1), P.RUBBER.darkened(.4))
	for i in 3: bdisc(tray.position + Vector2(tray.size.x * (.2 + i * .3) + sin(time + i) * 4, 5), 6 + i, Color(P.WATER, .25), Color(P.WATER, 0), 10, Vector2(1.6, .4))
	var slots: Array = []
	for i in PLATES: slots.append(rack.position + (Vector2(rack.size.x * (i + .5) / PLATES, rack.size.y * .6) if horizontal else Vector2(rack.size.x * .5, rack.size.y * (.18 + (i + .5) * .82 / PLATES))))
	for i in PLATES:
		var slot: Vector2 = slots[i]
		var drop := 0.0
		if i == racked - 1 and rack_anim > 0.0: drop = -radius * 1.1 * pow(rack_anim, 2.0) + sin(rack_anim * PI * 3.0) * 4.0 * rack_anim
		if i < racked:
			var r := Rect2(slot - Vector2(radius * .16, radius * .7), Vector2(radius * .32, radius * 1.4)) if horizontal else Rect2(slot - Vector2(radius * .9, radius * .14), Vector2(radius * 1.8, radius * .28))
			r.position.y += drop
			# Edge-on ceramic: lit face, shaded rim, the red diner stripe and a falling drip.
			bquad(r, P.IVORY, P.CERAMIC_SHADE, not horizontal)
			bquad(Rect2(r.position + (Vector2(r.size.x * .42, 0) if horizontal else Vector2(0, r.size.y * .42)), Vector2(r.size.x * .16, r.size.y) if horizontal else Vector2(r.size.x, r.size.y * .16)), Color(P.RED, .55), Color(P.RED, .55))
			var dy := fmod(time * 90.0 + i * 37.0, rack.end.y - 16 - (r.end.y))
			bcircle(Vector2(r.get_center().x, r.end.y + dy), 2.2, Color(P.WATER, .7))
		elif i == racked and step == Step.RACK:
			var g := Rect2(slot - Vector2(radius * .16, radius * .7), Vector2(radius * .32, radius * 1.4)) if horizontal else Rect2(slot - Vector2(radius * .9, radius * .14), Vector2(radius * 1.8, radius * .28))
			bquad(g, Color(P.GOLD, .2 + .2 * sin(time * 6.0)), Color(P.GOLD, .05))
	flush()
	# Wires in three passes, each one draw: shadow, chrome, highlight.
	var wires := PackedVector2Array()
	for s in slots:
		if horizontal:
			for t in [-1, 1]: wires.append_array([s + Vector2(t * radius * .26, -radius * .55), s + Vector2(t * radius * .26, radius * .75)])
		else:
			for t in [-1, 1]: wires.append_array([s + Vector2(-radius, t * radius * .22), s + Vector2(radius, t * radius * .22)])
	if horizontal:
		# Base rails only: tines rise from them like a real dish rack, no fence grid.
		for y in [.86, .93]: wires.append_array([Vector2(rack.position.x + 8, rack.position.y + rack.size.y * y), Vector2(rack.end.x - 8, rack.position.y + rack.size.y * y)])
		for s in slots: wires.append_array([s + Vector2(-radius * .26, radius * .75), Vector2(s.x - radius * .26, rack.position.y + rack.size.y * .86), s + Vector2(radius * .26, radius * .75), Vector2(s.x + radius * .26, rack.position.y + rack.size.y * .86)])
	else:
		for x in [.5 - radius * 1.1 / rack.size.x, .5 + radius * 1.1 / rack.size.x]: wires.append_array([Vector2(rack.position.x + rack.size.x * x, rack.position.y + 34), Vector2(rack.position.x + rack.size.x * x, rack.end.y - 20)])
	var shadow := PackedVector2Array(); var shine := PackedVector2Array()
	for v in wires: shadow.append(v + Vector2(2, 2)); shine.append(v + Vector2(-.6, -.6))
	draw_multiline(shadow, Color(0, 0, 0, .5), 2.5)
	draw_multiline(wires, P.hc(P.CHROME.darkened(.25), hc), 2.5)
	draw_multiline(shine, Color(1, 1, 1, .35 if not hc else .9), 1.0)
	# Rubber-capped tine tips.
	for s in slots:
		for t in [-1, 1]: bcircle(s + (Vector2(t * radius * .26, -radius * .55) if horizontal else Vector2(-radius - 2, t * radius * .22)), 3.0, P.hc(P.RUBBER.lightened(.15), hc))
	flush()
	draw_rect(rack, P.hc(P.STEEL_WORN, hc), false, 3.0)
	draw_string(UI.display, rack.position + Vector2(10, 24), "DRYING RACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, P.hc(P.MUTED, hc))
	if step == Step.RACK: draw_rect(rack.grow(4), Color(P.hc(P.GOLD, hc, "accent"), .5 + .4 * sin(time * 6.0)), false, 3.0)
	if rack_anim > 0.0 and racked > 0:
		draw_rect(Rect2(rack.position + Vector2(4, 30 - 10 * (1.0 - rack_anim)), Vector2(rack.size.x - 8, 22)), Color(0, 0, 0, .75 * minf(1.0, rack_anim * 1.6)))
		draw_string(UI.display, rack.position + Vector2(10, 46 - 10 * (1.0 - rack_anim)), "+1  " + RACK_TAGS[(racked - 1) % RACK_TAGS.size()], HORIZONTAL_ALIGNMENT_LEFT, rack.size.x - 16, 15, Color(P.hc(P.GOLD, hc, "accent"), minf(1.0, rack_anim * 1.6)))

func draw_sponge(at: Vector2, angle: float, squish: float, hc: bool) -> void:
	var sz := Vector2(radius * .62, radius * .38 * squish)
	bdisc(at + Vector2(4, sz.y * .5 + 3), sz.x * .55, Color(0, 0, 0, .35), Color(0, 0, 0, 0), 12, Vector2(1, .35))
	flush()
	draw_set_transform(at, angle, Vector2.ONE)
	draw_texture_rect(P.sponge(), Rect2(-sz * .5, sz), false, Color(1.25, 1.25, 1.25) if hc else Color.WHITE)
	if hc: draw_rect(Rect2(-sz * .5, sz), Color.WHITE, false, 2.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func draw_plate(hc: bool) -> void:
	var r := radius; var c := plate_pos
	# Soft drop shadow, glazed rim, a recessed well and the red diner stripe.
	bdisc(c + Vector2(5, 8), r * 1.04, Color(0, 0, 0, .45), Color(0, 0, 0, 0), 24)
	bdisc(c, r, P.IVORY, P.CERAMIC_RIM.darkened(.12), 32)
	bring(c, r * .84, r * .88, Color(P.RED, .7), Color(P.RED, .7), 0, TAU, 32)
	bdisc(c + Vector2(r * .03, r * .04), r * .74, P.CERAMIC_SHADE, P.CERAMIC_SHADE.darkened(.08), 28)
	bdisc(c - Vector2(r * .05, r * .06), r * .68, P.IVORY.lightened(.08), P.IVORY.darkened(.04), 28)
	# Chipped rim (it's survived worse).
	var chip := c + Vector2(cos(2.3), sin(2.3)) * r * .97
	bdisc(chip, r * .07, P.CERAMIC_SHADE.darkened(.25), P.CERAMIC_SHADE.darkened(.1), 8)
	# Food grime: ketchup smears (glossy), translucent grease ring, crusted cheese with char.
	var kind := racked % GRIME_COLORS.size()
	var tint: Color = GRIME_COLORS[kind]
	var cell := r * 1.7 / GRID
	for k in grime.size():
		var g := grime[k]
		if g <= 0.0: continue
		var at := cell_pos(k)
		var a := minf(.92, g * .85)
		match kind:
			0:
				bdisc(at + Vector2(sin(k * 1.7), cos(k * 2.3)) * cell * .18, cell * (.55 + .2 * minf(1.0, g)), Color(tint.lightened(.08), a), Color(tint.darkened(.3), a * .7), 9)
				if k % 3 == 0: bcircle(at + Vector2(-cell * .15, -cell * .2), cell * .14, Color(1, .85, .8, .5 * a))
			1:
				# Congealed grease: amber-brown film with a darker edge and an oily sheen.
				bdisc(at, cell * (.72 + .22 * minf(1.0, g)), Color(tint.lightened(.1), a * .8), Color(tint.darkened(.35), a * .45), 9)
				if k % 4 == 1: bring(at, cell * .22, cell * .38, Color(P.GOLD, .45 * a), Color(P.WATER, .35 * a), 0, PI, 6)
			_:
				bdisc(at + Vector2(cos(k * 3.1), sin(k * .7)) * cell * .15, cell * (.5 + .22 * minf(1.0, g)), Color(tint.lightened(.1), a), Color(P.TOAST, a * .9), 9)
				if g > .85 or k % 5 == 0: bcircle(at + Vector2(sin(k), cos(k)) * cell * .25, cell * .16, Color(P.CHAR, a))
	# Reflection: a glaze crescent that slides with the plate, brighter under the tap.
	var shine_angle := -2.3 + clampf((plate_pos.x - stream_x) / maxf(1.0, size.x), -.5, .5)
	var lit := 1.0 if step == Step.RINSE and in_stream() else .55
	bring(c, r * .5, r * .62, Color(1, 1, 1, .0), Color(1, 1, 1, .5 * lit), shine_angle - .7, shine_angle + .7, 16, true)
	bring(c, r * .9, r * .97, Color(1, 1, 1, .4 * lit), Color(1, 1, 1, 0), shine_angle - .5, shine_angle + .5, 12, true)
	bcircle(c + Vector2(cos(shine_angle), sin(shine_angle)) * r * .4, r * .05, Color(1, 1, 1, .6 * lit))
	# Suds that wobble, with a bright rim, popping as they rinse away.
	for i in suds.size():
		var s: Array = suds[i]
		var life := minf(1.0, s[2])
		var rad: float = s[1] * (1.0 + .1 * sin(time * 7.0 + i * 1.7))
		var p: Vector2 = c + s[0]
		bdisc(p, rad, Color(1, 1, 1, .25 * life), Color(1, 1, 1, .7 * life), 10)
		bcircle(p - Vector2(rad * .35, rad * .35), rad * .25, Color(1, 1, 1, .9 * life))
		if s[2] < .3: bring(p, rad * 1.2, rad * 1.5, Color(1, 1, 1, s[2] * 2.0), Color(1, 1, 1, 0), 0, TAU, 10)
	if step == Step.RINSE and in_stream():
		# Water sheets over the glaze; splash ring where the stream lands.
		var top := basin.position.y + 28
		bquad(Rect2(Vector2(stream_x - 6, top), Vector2(12, c.y - top)), Color(P.WATER, .55), Color(Color("#e8f4f6"), .75), false)
		var ph := fmod(time * 3.0, 1.0)
		bring(Vector2(stream_x, c.y), 8 + 12 * ph, 11 + 12 * ph, Color(1, 1, 1, .7 * (1.0 - ph)), Color(1, 1, 1, 0), 0, TAU, 18)
		bdisc(Vector2(stream_x, c.y), r * .45, Color(P.WATER, .3), Color(P.WATER, 0), 16)
	for f in flakes: bcircle(f[0], 2.2, Color(f[3], minf(1.0, f[2])))
	for d in drops: bcircle(d[0], 3.2, Color("#d6eef4", minf(1.0, d[2])))
	flush()
	if hc: draw_arc(c, r, 0, TAU, 40, Color.WHITE, 3.0)
	# Hairline crazing in the glaze, plus the clean sparkle.
	var lines := PackedVector2Array()
	for i in 3:
		var a0 := 0.6 + i * 1.9
		lines.append_array([c + Vector2(cos(a0), sin(a0)) * r * .9, c + Vector2(cos(a0 + .12), sin(a0 + .12)) * r * .62])
	if sparkle > 0.0:
		for i in 4:
			var a := TAU * i / 4.0 + time
			var q := c + Vector2(cos(a), sin(a)) * r * .55
			lines.append_array([q - Vector2(0, 8), q + Vector2(0, 8), q - Vector2(8, 0), q + Vector2(8, 0)])
	draw_multiline(lines, Color(P.CERAMIC_SHADE.darkened(.2), .6) if sparkle <= 0.0 else Color(1, 1, 1, maxf(.35, sparkle)), 1.5)
