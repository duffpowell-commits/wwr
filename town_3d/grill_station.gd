extends Control
## Isolated grill minigame for the full-day preview: place -> watch the meter -> flip -> plate, two patties.
## Direct play: drag the raw patty onto the grate, tap it to flip at the gold band, drag it to the plate.
## Forgiving tap-only alternative: the big button places, and a flip/plate tapped early is held and
## fires the moment the gold band opens, so no timing or dragging is needed.
## No rewards live here: the caller completes the existing grill action on `finished`.
## Interim progress is whole plated patties only (see day.gd record_grill_progress).
signal progressed(plated: int)
signal finished
signal cancelled
const UI = preload("res://scripts/ui_style.gd")
const P = preload("res://station_palette.gd")
const PATTIES := 2
const SIDE_SECONDS := [10.0, 8.5] # meter 0 -> 1 (burnt) for side 1, then side 2
const BAND := Vector2(.6, .85) # gold band: flip (side 1) / plate (side 2). Past it chars, at 1.0 burns.
const TAP_SLOP := 26.0 # finger travel that still counts as a tap on the patty
enum Stage {TRAY, SIDE1, SIDE2, DONE}
const STAGE_NAMES := ["PLACE", "SIDE 1", "SIDE 2"]
const HINTS := ["Drag the patty onto the grill", "Tap the patty to flip it in the gold band", "Drag it to the plate in the gold band"]
const TAP_TEXT := ["Tap: place", "Tap: flip", "Tap: plate"]
const QUEUED_TEXT := ["", "Flip held for the band", "Plate held for the band"]
const QUIPS := ["One up. Ticket's not dead yet.", "Order up. The printer goes quiet. Suspicious."]
const EARLY := ["Still raw. Flip at the gold band.", "Pink in the middle. Back on the grate."]
const PLATE_TAGS := ["ON THE PASS", "CHEF NODDED, PROBABLY"]
var plated := 0
var stage := Stage.TRAY
var cook := 0.0 # current side, 0..1
var sear := 0.0 # side 1 doneness at the flip: the seared face's look
var queued := false
var frozen := false
var completed := false
var misses := 0
var burns := 0
var patty_pos := Vector2.ZERO
var patty_goal := Vector2.ZERO
var holding := false
var grab := Vector2.ZERO
var pointer := -99
var press_at := Vector2.ZERO
var band_flash := 0.0
var time := 0.0
var large := false
var contrast := false
# Geometry, rebuilt on resize.
var area := Rect2()
var grate := Rect2()
var tray := Rect2()
var plate := Rect2()
var meter := Rect2()
var radius := 40.0
# Controls.
var title: Label
var hint: Label
var tap_button: Button
var cancel_button: Button
var sizzle: AudioStreamPlayer
var flip_sound: AudioStreamPlayer
var ding: AudioStreamPlayer
var buzz: AudioStreamPlayer
var clink: AudioStreamPlayer
var sizzle_level := 0.0
# Visual-only state (never read by gameplay): smoke, grease spits, flip arc, plate drop, miss shake.
var vfx := RandomNumberGenerator.new()
var smoke: Array = [] # steam wisps: [pos, velocity, life, size, phase]
var spits: Array = [] # [pos, velocity, life]
var flip_anim := 0.0
var plate_anim := 0.0
var shake := 0.0
var toss_anim := 0.0
var tag_text := ""

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED # baked beef / cast-iron grain tiles
	vfx.seed = 31
	title = _label(26, UI.GOLD); add_child(title)
	hint = _label(19, UI.CREAM); hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(hint)
	cancel_button = _button("Step away", func(): cancel())
	tap_button = _button("Tap: place", func(): tap())
	var rng := RandomNumberGenerator.new(); rng.seed = 47
	sizzle = _player(_sizzle_loop(rng), -60.0); flip_sound = _player(_thwap(rng), -12.0); ding = _player(_bell(), -14.0)
	buzz = _player(_buzz(), -16.0); clink = _player(_clink(), -13.0)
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

func _sizzle_loop(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# Subtle sizzle: high-passed hiss with sparse fat crackles, cross-faded so the loop has no click.
	var n := 22050; var raw := PackedFloat32Array(); raw.resize(n); var prev := 0.0; var pop := 0.0
	for i in n:
		var x := rng.randf_range(-1, 1); var hiss := (x - prev) * .3; prev = x
		if rng.randf() < .0009: pop = rng.randf_range(.5, .9)
		pop *= .93; raw[i] = hiss + rng.randf_range(-1, 1) * pop
	var out := PackedFloat32Array(); out.resize(n)
	for i in n:
		var t := float(i) / n; out[i] = raw[i] * (1.0 - t) + raw[(i + n / 2) % n] * t
	return _wav(out, true)

func _thwap(rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := 3300; var s := PackedFloat32Array(); s.resize(n)
	for i in n:
		var t := float(i) / 22050.0; s[i] = (sin(TAU * 110.0 * t) * .6 + rng.randf_range(-1, 1) * .35) * exp(-t * 30.0)
	return _wav(s)

func _bell() -> AudioStreamWAV:
	var n := 6600; var s := PackedFloat32Array(); s.resize(n)
	for i in n:
		var t := float(i) / 22050.0; s[i] = (sin(TAU * 1318.5 * t) * .45 + sin(TAU * 1975.5 * t) * .2) * exp(-t * 9.0)
	return _wav(s)

func _buzz() -> AudioStreamWAV:
	var n := 4400; var s := PackedFloat32Array(); s.resize(n)
	for i in n:
		var t := float(i) / 22050.0; s[i] = (1.0 if fmod(t * 140.0, 1.0) < .5 else -1.0) * .22 * minf(1.0, (n - i) / 800.0)
	return _wav(s)

func _clink() -> AudioStreamWAV:
	var n := 4400; var s := PackedFloat32Array(); s.resize(n)
	for i in n:
		var t := float(i) / 22050.0; s[i] = (sin(TAU * 1568.0 * t) * .5 + sin(TAU * 2349.0 * t) * .3) * exp(-t * 26.0)
	return _wav(s)

## Open at the saved number of plated patties (never the full count).
func begin(already_plated: int) -> void:
	var target := clampi(already_plated, 0, PATTIES - 1)
	# Stepping away and back in the same session keeps the patty where it was; a cold start redoes it.
	var keep := not completed and target == plated and stage != Stage.DONE and time > 0.0
	plated = target; completed = false; frozen = false
	show(); layout()
	if not keep: new_patty()
	update_text()

func new_patty() -> void:
	stage = Stage.TRAY; cook = 0.0; sear = 0.0; queued = false; holding = false; pointer = -99
	patty_pos = tray_spot(); patty_goal = patty_pos
	update_text()

func tray_spot() -> Vector2: return tray.get_center()
func grill_spot() -> Vector2: return grate.get_center() + Vector2(0, grate.size.y * .04)
func on_patty(p: Vector2) -> bool: return p.distance_to(patty_pos) <= radius * 1.25
func in_band() -> bool: return cook >= BAND.x
func on_grill() -> bool: return stage in [Stage.SIDE1, Stage.SIDE2]

func layout() -> void:
	if not title: return
	var big := 6 if large else 0
	title.add_theme_font_size_override("font_size", 26 + big); hint.add_theme_font_size_override("font_size", 19 + big)
	# Same frame as the dish pit: Step away top-right, away from the joystick corner; the big tap spans the bottom.
	var narrow := size.x < 700.0
	var head := (128.0 + big * 5.0) if narrow else (80.0 + big * 3.0)
	var foot := 86.0
	cancel_button.size = Vector2(150, 66); cancel_button.position = Vector2(size.x - 164, 8)
	title.position = Vector2(16, 8 if not narrow else 20); title.size = Vector2(size.x - 196, 34 + big)
	hint.position = Vector2(16, 80) if narrow else Vector2(16, 42 + big)
	hint.size = Vector2(size.x - 32 if narrow else size.x - 196, (48 + big * 2) if narrow else 34 + big)
	tap_button.position = Vector2(14, size.y - 80); tap_button.size = Vector2(size.x - 28, 72)
	area = Rect2(14, head + 14, size.x - 28, size.y - head - 14 - foot)
	var meter_h := 48.0 + big * 2.0
	meter = Rect2(area.position + Vector2(area.size.x * .06, 4), Vector2(area.size.x * .88, meter_h))
	var below := Rect2(area.position + Vector2(0, meter_h + 22), Vector2(area.size.x, area.size.y - meter_h - 22))
	if below.size.x >= below.size.y * 1.4:
		tray = Rect2(below.position + Vector2(0, below.size.y * .18), Vector2(below.size.x * .2, below.size.y * .64))
		grate = Rect2(below.position + Vector2(below.size.x * .24, 0), Vector2(below.size.x * .5, below.size.y))
		plate = Rect2(below.position + Vector2(below.size.x * .78, below.size.y * .14), Vector2(below.size.x * .22, below.size.y * .72))
	else:
		grate = Rect2(below.position, Vector2(below.size.x, below.size.y * .6))
		tray = Rect2(below.position + Vector2(below.size.x * .04, below.size.y * .66), Vector2(below.size.x * .4, below.size.y * .34))
		plate = Rect2(below.position + Vector2(below.size.x * .52, below.size.y * .66), Vector2(below.size.x * .44, below.size.y * .34))
	radius = maxf(26.0, minf(minf(grate.size.x, grate.size.y) * .3, tray.size.x * .42))
	# A rotation mid-patty re-seats it from its stage, never from stale pixels.
	release_pointer()
	patty_pos = tray_spot() if stage == Stage.TRAY else grill_spot() if on_grill() else plate.get_center()
	patty_goal = patty_pos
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
	if stage == Stage.DONE:
		title.text = "ORDER UP"; hint.text = QUIPS[PATTIES - 1]; tap_button.disabled = true; return
	title.text = "PATTY %d/%d  •  %s" % [plated + 1, PATTIES, STAGE_NAMES[stage]]
	hint.text = HINTS[stage]
	tap_button.text = QUEUED_TEXT[stage] if queued else TAP_TEXT[stage]; tap_button.disabled = false

func say(text: String) -> void: hint.text = text

func freeze(on: bool) -> void:
	frozen = on; release_pointer()
	if on: sizzle.stop()
	elif visible and not completed: sizzle.play()

func release_pointer() -> void:
	pointer = -99
	if holding:
		holding = false; patty_goal = grill_spot() if on_grill() else tray_spot()

func close() -> void:
	release_pointer(); sizzle.stop(); hide()

func cancel() -> void:
	if completed: return
	close(); cancelled.emit()

## Forgiving alternative: one tap per step. Early flip/plate taps are held until the gold band opens.
func tap() -> void:
	if frozen or completed or not visible: return
	match stage:
		Stage.TRAY: place()
		Stage.SIDE1, Stage.SIDE2:
			if in_band(): act()
			elif not queued:
				queued = true; update_text(); say("Got it. Holding until the gold band.")
	queue_redraw()

func place() -> void:
	if stage != Stage.TRAY or completed: return
	stage = Stage.SIDE1; cook = 0.0; queued = false; patty_goal = grill_spot(); holding = false
	flip_sound.pitch_scale = 1.4; flip_sound.play()
	for i in 6: spit()
	update_text()

## Flip (side 1) or plate (side 2), only inside or past the band. Before it is a miss.
func act() -> bool:
	if not on_grill() or completed: return false
	if not in_band():
		misses += 1; shake = 1.0; buzz.play(); say(EARLY[stage - 1])
		patty_goal = grill_spot(); return false
	queued = false
	if stage == Stage.SIDE1:
		sear = cook; stage = Stage.SIDE2; cook = 0.0; flip_anim = 1.0; steam(4)
		flip_sound.pitch_scale = 1.0; flip_sound.play()
		for i in 8: spit()
		update_text()
		if sear > BAND.y: say("Crispy edges. Chef calls that flavor.")
		return true
	plate_patty(); return true

func plate_patty() -> void:
	plated += 1; plate_anim = 1.0; patty_pos = plate.get_center(); patty_goal = patty_pos
	clink.pitch_scale = 1.0 + plated * .06; clink.play(); tag_text = "+1 " + PLATE_TAGS[(plated - 1) % PLATE_TAGS.size()]
	if plated >= PATTIES:
		completed = true; stage = Stage.DONE; update_text(); sizzle.stop(); queue_redraw()
		finished.emit()
		return
	progressed.emit(plated)
	new_patty(); hint.text = QUIPS[plated - 1] + "  " + HINTS[0]

func burn() -> void:
	burns += 1; misses += 1; toss_anim = 1.0; buzz.play()
	new_patty(); say("Charcoal. Toss it, fire another.")

func _gui_input(e: InputEvent) -> void:
	if frozen or completed: accept_event(); return
	var id := -99; var pressed := false; var moved := false; var p := Vector2.ZERO
	if e is InputEventScreenTouch:
		id = e.index; pressed = e.pressed; p = e.position
		# A system-cancelled touch (gesture nav, call) is not a drop: put the patty back, do nothing.
		if e.canceled and id == pointer: accept_event(); release_pointer(); return
	elif e is InputEventScreenDrag: id = e.index; moved = true; p = e.position
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION: id = -2; pressed = e.pressed; p = e.position
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and pointer == -2: id = -2; moved = true; p = e.position
	else: return
	accept_event()
	if moved:
		if id == pointer and holding: patty_pos = (p + grab).clamp(area.position, area.end); patty_goal = patty_pos; queue_redraw()
	elif pressed:
		if pointer == -99 and on_patty(p): pointer = id; press_at = p; holding = true; grab = patty_pos - p
	elif id == pointer:
		finish_drag(p)

func finish_drag(p: Vector2) -> void:
	pointer = -99
	if not holding: return
	holding = false
	var was_tap := p.distance_to(press_at) <= TAP_SLOP
	match stage:
		Stage.TRAY:
			if grate.has_point(patty_pos): place()
			else: patty_goal = tray_spot()
		Stage.SIDE1:
			# Tap the patty to flip; a drag just slides it back onto the grate.
			if was_tap: act()
			patty_goal = grill_spot()
		Stage.SIDE2:
			if plate.grow(radius * .3).has_point(patty_pos): act()
			else: patty_goal = grill_spot()
	queue_redraw()

func steam(n: int) -> void:
	for i in n:
		if smoke.size() >= 14: return
		smoke.append([grill_spot() + Vector2(vfx.randf_range(-.6, .6) * radius, -radius * vfx.randf_range(.2, .5)), Vector2(vfx.randf_range(-6, 6), vfx.randf_range(-42, -26)), 1.0, vfx.randf_range(.35, .55) * radius, vfx.randf() * TAU])

func spit() -> void:
	if spits.size() < 30:
		var at := grill_spot() + Vector2(vfx.randf_range(-1, 1), vfx.randf_range(-.4, .4)) * radius
		spits.append([at, Vector2(vfx.randf_range(-90, 90), vfx.randf_range(-220, -80)), 1.0])

func _process(delta: float) -> void:
	if not visible: return
	time += delta; band_flash = maxf(0.0, band_flash - delta * 1.5); shake = maxf(0.0, shake - delta * 3.0)
	if not frozen and not completed:
		if not holding: patty_pos = patty_pos.lerp(patty_goal, minf(1.0, delta * 12.0))
		if on_grill():
			var was := cook
			# Capped step: one long frame (rotation hitch, GC) can't skip the gold band and burn the patty.
			cook += minf(delta, .1) / SIDE_SECONDS[stage - 1]
			if was < BAND.x and cook >= BAND.x:
				band_flash = 1.0; ding.play()
				if queued: act()
			if on_grill() and cook >= 1.0: burn()
			if vfx.randf() < .08 + cook * .2: spit()
			# Restrained steam: a few soft wisps, a little busier as it cooks.
			if smoke.size() < 10 and vfx.randf() < .05 + cook * .12: steam(1)
		sizzle_level = lerpf(sizzle_level, (.55 + .45 * cook) if on_grill() else .12, minf(1.0, delta * 6.0))
		sizzle.volume_db = linear_to_db(maxf(.001, sizzle_level)) - 16.0
		if not sizzle.playing: sizzle.play()
	for s in smoke:
		s[0] += s[1] * delta; s[0].x += sin(time * 2.3 + s[4]) * 10.0 * delta; s[2] -= delta * .55; s[3] += delta * 9.0
	smoke = smoke.filter(func(s): return s[2] > 0.0)
	for d in spits:
		d[1].y += 600.0 * delta; d[0] += d[1] * delta; d[2] -= delta * 2.5
	spits = spits.filter(func(d): return d[2] > 0.0)
	flip_anim = maxf(0.0, flip_anim - delta * 2.2); plate_anim = maxf(0.0, plate_anim - delta * 1.2); toss_anim = maxf(0.0, toss_anim - delta * 1.5)
	queue_redraw()

## Batched geometry: many small shapes become one triangle-array draw per layer (phone draw budget).
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()
func bdisc(c: Vector2, r: float, inner: Color, outer: Color, seg := 14, squash := Vector2.ONE) -> void:
	var base := _pts.size(); _pts.append(c); _cols.append(inner)
	for i in seg:
		var a := TAU * i / seg; _pts.append(c + Vector2(cos(a) * squash.x, sin(a) * squash.y) * r); _cols.append(outer)
	for i in seg: _idx.append_array([base, base + 1 + i, base + 1 + (i + 1) % seg])
func bcircle(c: Vector2, r: float, col: Color, seg := 10) -> void: bdisc(c, r, col, col, seg)
func bquad(r: Rect2, c0: Color, c1: Color, vertical := true) -> void:
	var base := _pts.size()
	_pts.append_array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	_cols.append_array([c0, c1 if not vertical else c0, c1, c0 if vertical else c1])
	_idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
func bring(c: Vector2, r0: float, r1: float, c0: Color, c1: Color, seg := 20, squash := Vector2.ONE) -> void:
	var base := _pts.size()
	for i in seg + 1:
		var a := TAU * i / seg; var d := Vector2(cos(a) * squash.x, sin(a) * squash.y)
		_pts.append(c + d * r0); _cols.append(c0); _pts.append(c + d * r1); _cols.append(c1)
	for i in seg:
		var k := base + i * 2; _idx.append_array([k, k + 1, k + 3, k, k + 3, k + 2])
func flush() -> void:
	if not _idx.is_empty(): RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols)
	_pts.clear(); _cols.clear(); _idx.clear()

## High contrast keeps the food's own colour, pushed brighter and stronger on the black panel (it used to go grey,
## so raw and cooked looked the same: Blitzo, 3b65145). The shape cues below carry it for colour-blind players.
static func hc_food(c: Color) -> Color:
	return Color.from_hsv(c.h, minf(1.0, c.s * 1.3), clampf(c.v * 1.2, .35, 1.0), c.a)

## Doneness colour of a face: raw pink -> browned patty -> char.
static func doneness(t: float) -> Color:
	# Maillard ramp from the palette: raw pink -> golden brown (toast) -> deep brown (patty) -> char.
	var browned := P.TOAST.lerp(P.PATTY, .2).lightened(.12)
	var deep := P.TOAST.lerp(P.PATTY, .6)
	if t < BAND.x: return P.RAW_MEAT.lerp(browned, t / BAND.x)
	if t < BAND.y: return browned.lerp(deep, (t - BAND.x) / (BAND.y - BAND.x))
	return deep.lerp(P.CHAR, clampf((t - BAND.y) / (1.0 - BAND.y), 0, 1))

func _draw() -> void:
	var hc := contrast
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK if hc else Color(P.PANEL, .96))
	draw_rect(Rect2(Vector2.ZERO, size), P.hc(P.BORDER, hc), false, 2.0)
	draw_meter(hc)
	draw_tray(hc)
	draw_plate_spot(hc)
	draw_grate(hc)
	if not completed or plate_anim > 0.0: draw_patty(hc)
	for s in smoke:
		# Fade in, then out; tall soft ovals that drift and widen.
		var a: float = .1 * minf(1.0, (1.0 - s[2]) * 5.0) * s[2]
		bdisc(s[0], s[3], Color(Color("#efe9df") if not hc else Color.WHITE, a), Color(Color("#efe9df"), 0), 12, Vector2(.75, 1.15))
	for d in spits: bcircle(d[0], 2.4, Color(P.hc(P.AMBER, hc, "accent").lightened(.3), minf(1.0, d[2])), 6)
	flush()
	if plate_anim > 0.0 and tag_text != "":
		var f := UI.display; var fs := 22 + (4 if large else 0)
		var at := plate.get_center() + Vector2(-f.get_string_size(tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * .5, -radius * 1.5 - (1.0 - plate_anim) * 30.0)
		draw_string(f, at, tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(P.hc(P.GOLD, hc, "accent"), minf(1.0, plate_anim * 1.6)))

func draw_meter(hc: bool) -> void:
	var m := meter; var raw_end := m.position.x + m.size.x * BAND.x; var band_end := m.position.x + m.size.x * BAND.y
	var gold := P.hc(P.GOLD, hc, "accent")
	bquad(Rect2(m.position, Vector2(raw_end - m.position.x, m.size.y)), Color.BLACK if hc else P.RAW_MEAT.darkened(.35), Color.BLACK if hc else P.RAW_MEAT.darkened(.5))
	bquad(Rect2(Vector2(raw_end, m.position.y), Vector2(band_end - raw_end, m.size.y)), gold.lightened(.15 * band_flash), gold.darkened(.25))
	bquad(Rect2(Vector2(band_end, m.position.y), Vector2(m.end.x - band_end, m.size.y)), Color("#333333") if hc else P.RED, Color("#111111") if hc else P.CHAR, false)
	if on_grill():
		bquad(Rect2(m.position + Vector2(0, m.size.y - 6), Vector2(m.size.x * clampf(cook, 0, 1), 6)), Color(1, 1, 1, .5), Color(1, 1, 1, .5))
	flush()
	draw_rect(m, Color.WHITE if hc else P.BORDER, false, 2.0)
	# Hatch the char zone so it reads without colour.
	var hatch := PackedVector2Array()
	var x := band_end + 8.0
	while x < m.end.x:
		hatch.append_array([Vector2(x, m.end.y - 2), Vector2(minf(x + 10, m.end.x), m.position.y + 2)]); x += 12.0
	draw_multiline(hatch, Color(1, 1, 1, .35 if not hc else .7), 1.5)
	var f := UI.display; var fs := 18 + (4 if large else 0)
	var word := "PLATE" if stage == Stage.SIDE2 else "FLIP"
	var tw := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2((raw_end + band_end - tw) * .5, m.get_center().y + fs * .35), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.BLACK)
	draw_string(UI.body, Vector2(m.position.x + 8, m.get_center().y + fs * .35), "RAW", HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, Color.WHITE if hc else P.CERAMIC_RIM)
	if on_grill():
		# Pointer: a big triangle above the bar plus a line through it.
		var px := m.position.x + m.size.x * clampf(cook, 0, 1)
		var col := Color.WHITE if hc or not in_band() else gold.lightened(.4)
		draw_colored_polygon(PackedVector2Array([Vector2(px - 11, m.position.y - 16), Vector2(px + 11, m.position.y - 16), Vector2(px, m.position.y - 1)]), col)
		draw_line(Vector2(px, m.position.y), Vector2(px, m.end.y), Color.BLACK, 4.0)
		draw_line(Vector2(px, m.position.y), Vector2(px, m.end.y), col, 2.0)
	if band_flash > 0.0: draw_rect(Rect2(Vector2(raw_end, m.position.y), Vector2(band_end - raw_end, m.size.y)).grow(4 * band_flash), Color(gold, band_flash), false, 3.0)

## Textured batch: one triangle array per texture (baked beef / cast iron), like flush() for flat shapes.
var _tpts := PackedVector2Array()
var _tcols := PackedColorArray()
var _tuvs := PackedVector2Array()
var _tidx := PackedInt32Array()
func tquad(q: PackedVector2Array, uv: PackedVector2Array, cols: PackedColorArray) -> void:
	var base := _tpts.size(); _tpts.append_array(q); _tuvs.append_array(uv); _tcols.append_array(cols)
	_tidx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
func tflush(tex: Texture2D) -> void:
	if not _tidx.is_empty(): RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _tidx, _tpts, _tcols, _tuvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
	_tpts.clear(); _tcols.clear(); _tuvs.clear(); _tidx.clear()

## Irregular hand-pressed outline, fixed per patty (seed), radius factor at angle a.
static func lumpy(a: float, seed: float) -> float:
	return 1.0 + .045 * sin(a * 5.0 + seed) + .03 * sin(a * 9.0 + seed * 2.3) + .018 * sin(a * 17.0 + seed * .7)

## One textured patty: ground-beef grain under the face colour, a crust that browns in from the edge
## (`crust` 0..1 sets how far), char flecks and natural sear marks (`marks` 0..1 = how dark).
func patty_shape(c: Vector2, r: float, squash: Vector2, face: Color, edge: Color, crust: float, seed: float, marks: float, hc: bool) -> void:
	# The grain averages ~0.7, so lift value and saturation to land on the intended colour.
	if not hc:
		face = Color.from_hsv(face.h, minf(1.0, face.s * 1.3), minf(1.0, face.v * 1.35), face.a)
		edge = Color.from_hsv(edge.h, minf(1.0, edge.s * 1.08), minf(1.0, edge.v * 1.2), edge.a)
	var n := 30; var uv0 := Vector2(fposmod(seed * .37, 1.0), fposmod(seed * .61, 1.0)); var uvr := .36
	var rim := PackedVector2Array(); var dirs := PackedVector2Array()
	for i in n:
		var a := TAU * i / n; var k := lumpy(a, seed); var d := Vector2(cos(a), sin(a))
		rim.append(c + Vector2(d.x * squash.x, d.y * squash.y) * r * k); dirs.append(d * k)
	# Drop shadow and side wall (thickness), then the textured face.
	bdisc(c + Vector2(2, r * .2 * squash.y + 3), r * 1.04, Color(0, 0, 0, .45), Color(0, 0, 0, 0), 20, squash); flush()
	var wall := Vector2(0, r * .14 * (1.0 - squash.y / .82 * .5))
	var inner := clampf(1.0 - (.14 + .34 * crust), .35, .9)
	for i in n:
		var j := (i + 1) % n
		# Side wall: crust colour, darker toward the bottom.
		tquad(PackedVector2Array([rim[i], rim[j], rim[j] + wall, rim[i] + wall]), PackedVector2Array([uv0 + dirs[i] * uvr, uv0 + dirs[j] * uvr, uv0 + dirs[j] * uvr, uv0 + dirs[i] * uvr]), PackedColorArray([edge.darkened(.15), edge.darkened(.15), edge.darkened(.45), edge.darkened(.45)]))
	for i in n:
		var j := (i + 1) % n
		var mi := c + (rim[i] - c) * inner; var mj := c + (rim[j] - c) * inner
		# Centre fan (face) and outer band (crust browning in from the edge), same grain throughout.
		tquad(PackedVector2Array([c, c, mj, mi]), PackedVector2Array([uv0, uv0, uv0 + dirs[j] * uvr * inner, uv0 + dirs[i] * uvr * inner]), PackedColorArray([face.lightened(.06), face.lightened(.06), face, face]))
		tquad(PackedVector2Array([mi, mj, rim[j], rim[i]]), PackedVector2Array([uv0 + dirs[i] * uvr * inner, uv0 + dirs[j] * uvr * inner, uv0 + dirs[j] * uvr, uv0 + dirs[i] * uvr]), PackedColorArray([face, face, edge, edge]))
	tflush(P.ground_beef())
	if marks > 0.0: sear_marks(c, r, squash, marks, seed, hc)
	if hc and marks == 0.0: raw_sheen(c, r, squash, seed) # raw face up: tray, side 1, and the old face mid-flip
	if crust > .2:
		# Char flecks where the crust has set.
		var fr := RandomNumberGenerator.new(); fr.seed = int(seed * 1000.0)
		for i in int(6 + 10 * crust):
			var a := fr.randf() * TAU; var d := lerpf(inner, .97, fr.randf())
			bcircle(c + Vector2(cos(a) * squash.x, sin(a) * squash.y) * r * d * lumpy(a, seed), r * fr.randf_range(.025, .05), Color(P.CHAR, .55), 5)
		flush()

## High contrast, raw only: a wet shine (white gloss arc and glints). Cooked meat never has it; it gets black grill
## bars and char flecks instead, so raw vs cooked reads without colour.
func raw_sheen(c: Vector2, r: float, squash: Vector2, seed: float) -> void:
	draw_arc(c + Vector2(-r * .12, -r * .1 * squash.y), r * .55, PI * 1.05, PI * 1.45, 12, Color(1, 1, 1, .85), maxf(3.0, r * .07))
	for i in 3:
		var a := 3.6 + i * .5 + sin(seed) * .1
		draw_circle(c + Vector2(cos(a) * squash.x, sin(a) * squash.y) * r * .38, maxf(2.0, r * .045), Color(1, 1, 1, .85))

## Natural grill marks: tapered, slightly wavy strokes along the bars' direction, broken where the
## patty didn't touch, darker with a longer sear.
func sear_marks(c: Vector2, r: float, squash: Vector2, strength: float, seed: float, hc: bool) -> void:
	var ang := .1 + .06 * sin(seed); var along := Vector2(cos(ang), sin(ang)); var across := Vector2(-along.y, along.x)
	var col := P.hc(P.CHAR, true, "dark") if hc else P.CHAR.darkened(.2).lerp(P.PATTY, .3 - .3 * strength)
	var mr := RandomNumberGenerator.new(); mr.seed = int(seed * 77.0)
	for m in 4:
		var o := (m - 1.5) * r * .42 + mr.randf_range(-.04, .04) * r
		var half := sqrt(maxf(0.0, 1.0 - pow(o / (r * .98), 2.0))) * r * .86
		var w := r * mr.randf_range(.085, .11)
		var segs := 12; var prev_l := Vector2.ZERO; var prev_r := Vector2.ZERO
		for k in segs + 1:
			var t := float(k) / segs
			var along_off := lerpf(-half, half, t)
			var wob := sin(t * 7.0 + seed + m) * r * .012
			var p := c + Vector2((along * along_off + across * (o + wob)).x * squash.x / .82 * .82, (along * along_off + across * (o + wob)).y * squash.y / .82)
			var ww := w * pow(sin(PI * t), .45) * (0.75 + .35 * sin(t * 11.0 + m * 3.0 + seed))
			var lft := p + across * ww * .5; var rgt := p - across * ww * .5
			if k > 0:
				var a := clampf(.65 + .35 * strength, 0, 1) * (.75 + .25 * sin(t * 5.0 + m))
				var cc := Color(col, a)
				var base := _pts.size(); _pts.append_array([prev_l, lft, rgt, prev_r]); _cols.append_array([cc, cc, cc, cc])
				_idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
			prev_l = lft; prev_r = rgt
	flush()

func draw_grate(hc: bool) -> void:
	var g := grate
	# Worn steel housing, inner walls lit warm from the fire bed.
	draw_texture_rect(P.brushed_steel(), g.grow(10), true, P.hc(P.STEEL_WORN, hc, "dark") if hc else P.STEEL_WORN.darkened(.15))
	draw_rect(g.grow(10), P.hc(P.STEEL_DARK, hc), false, 2.0)
	var flick := .85 + .1 * sin(time * 3.1) + .05 * sin(time * 11.0)
	var heat := .25 * cook if on_grill() else 0.0
	bquad(g, Color.BLACK if hc else Color("#140f0d"), Color.BLACK if hc else P.EMBER.darkened(.6))
	if not hc:
		bdisc(g.get_center() + Vector2(0, g.size.y * .22), g.size.x * .55, Color(P.AMBER, .5 * flick + heat * .3), Color(P.EMBER, 0), 24, Vector2(1, .45))
		for i in 11:
			var ex := g.position.x + g.size.x * (.05 + i * .09); var ey := g.end.y - 8.0 - 5.0 * sin(time * 1.7 + i * 2.1)
			bcircle(Vector2(ex, ey), 2.5 + 1.5 * sin(time * 5.0 + i * 1.7), Color(P.AMBER.lightened(.25), .5 + .35 * sin(time * 4.0 + i)), 6)
		# Heat reflection on the housing's inner lip.
		bquad(Rect2(g.position, Vector2(g.size.x, 5)), Color(P.AMBER, .0), Color(P.AMBER, .25 * flick))
	flush()
	# Cast-iron bars: textured, seasoned sheen worn bright where food sits, warm reflections underneath.
	var bars := 7
	var bw := clampf(g.size.y / bars * .5, 8.0, 22.0)
	var x0 := g.position.x + 6; var x1 := g.end.x - 6; var mid := (x0 + x1) * .5
	for i in bars:
		var y := g.position.y + g.size.y * (i + .5) / bars
		var u0 := fposmod(i * .37, 1.0); var u1 := u0 + (x1 - x0) / 128.0
		var top := y - bw * .5; var bot := y + bw * .5
		var dark := Color("#aaaaaa") if hc else P.STEEL_DARK.lerp(P.STEEL_WORN, .2)
		var lit := Color.WHITE if hc else P.STEEL_DARK.lerp(P.STEEL_WORN, .7)
		var warm := Color("#777777") if hc else P.EMBER.lerp(P.STEEL_DARK, .35 - .2 * heat)
		# Two halves so the worn centre can be brighter than the ends.
		for half in 2:
			var xa := x0 if half == 0 else mid; var xb := mid if half == 0 else x1
			var ua := u0 if half == 0 else (u0 + u1) * .5; var ub := (u0 + u1) * .5 if half == 0 else u1
			var ca := dark if half == 0 else lit; var cb := lit if half == 0 else dark
			tquad(PackedVector2Array([Vector2(xa, top), Vector2(xb, top), Vector2(xb, y), Vector2(xa, y)]), PackedVector2Array([Vector2(ua, 0), Vector2(ub, 0), Vector2(ub, .5), Vector2(ua, .5)]), PackedColorArray([ca.lightened(.1), cb.lightened(.1), cb, ca]))
			tquad(PackedVector2Array([Vector2(xa, y), Vector2(xb, y), Vector2(xb, bot), Vector2(xa, bot)]), PackedVector2Array([Vector2(ua, .5), Vector2(ub, .5), Vector2(ub, 1), Vector2(ua, 1)]), PackedColorArray([ca.darkened(.2), cb.darkened(.2), warm, warm]))
	tflush(P.cast_iron())
	if not hc:
		for i in bars:
			var y := g.position.y + g.size.y * (i + .5) / bars
			# Highlight line on the seasoned top, and the ember glow catching the underside.
			bquad(Rect2(x0 + 4, y - bw * .42, x1 - x0 - 8, 1.6), Color(1, .9, .8, .0), Color(1, .9, .8, .18))
			bquad(Rect2(x0, y + bw * .38, x1 - x0, 2.0), Color(P.AMBER, .45 * flick), Color(P.AMBER, .2 * flick))
			# Grease: dark glossy beads with a pin of light, fixed spots.
			for k in 3:
				var gx := x0 + (x1 - x0) * fposmod(.21 + i * .173 + k * .31, 1.0)
				bdisc(Vector2(gx, y - bw * .1), bw * .32, Color(P.GREASE.darkened(.55), .55), Color(P.GREASE.darkened(.4), 0), 8, Vector2(1.8, .55))
				bcircle(Vector2(gx - bw * .15, y - bw * .22), 1.1, Color(1, .95, .85, .45), 4)
		# Old grease stains on the housing lip.
		for i in 5:
			bdisc(g.position + Vector2(g.size.x * (.1 + i * .2), -5), 6.0 + i % 3 * 2.0, Color(P.GREASE.darkened(.4), .45), Color(P.GREASE, 0), 10, Vector2(1.6, .6))
		flush()

func draw_tray(hc: bool) -> void:
	var t := tray
	draw_texture_rect(P.brushed_steel(), t, true, Color.BLACK if hc else P.STEEL.darkened(.1))
	draw_rect(t, Color.WHITE if hc else P.STEEL_DARK, false, 3.0)
	if not hc:
		# Butcher paper under the waiting patties.
		bquad(t.grow(-6), Color(P.IVORY, .85), Color(P.IVORY.darkened(.08), .85)); flush()
	# Not yet taken: everything but the plated ones and the one in play.
	for i in maxi(0, PATTIES - plated - 1):
		var at := t.get_center() + Vector2(radius * .3 * (i + 1), radius * .15 * (i + 1))
		var raw := P.RAW_MEAT if not hc else hc_food(P.RAW_MEAT)
		patty_shape(at, minf(radius * .8, t.size.y * .42 / .8), Vector2(1, .8), raw.lightened(.12), raw.darkened(.08), 0.0, 3.0 + plated + i, 0.0, hc)
	draw_string(UI.body, Vector2(t.position.x + 8, t.end.y - 8), "RAW", HORIZONTAL_ALIGNMENT_LEFT, -1, 15 + (4 if large else 0), Color.WHITE if hc else P.STEEL_DARK)

func draw_plate_spot(hc: bool) -> void:
	var c := plate.get_center(); var r := minf(plate.size.x, plate.size.y) * .42
	bdisc(c + Vector2(3, 5), r * 1.02, Color(0, 0, 0, .35), Color(0, 0, 0, 0), 22)
	bdisc(c, r, Color.BLACK if hc else P.CERAMIC_SHADE, Color.BLACK if hc else P.CERAMIC_RIM, 22)
	bring(c, r * .86, r * .9, Color.WHITE if hc else P.RED, Color.WHITE if hc else P.RED, 28)
	# Toasted bun heel: golden rim, darker toasted face.
	bdisc(c, r * .64, Color.BLACK if hc else P.TOAST.darkened(.1), Color.BLACK if hc else P.TOAST.lightened(.2), 22, Vector2(1, .9))
	flush()
	if plated > 0 and plate_anim <= 0.0: plated_patty(c, r, hc)
	if hc: draw_arc(c, r, 0, TAU, 32, Color.WHITE, 3.0)
	var ready := stage == Stage.SIDE2 and in_band()
	if ready: draw_arc(c, r + 6, 0, TAU, 32, Color(P.hc(P.GOLD, hc, "accent"), .6 + .4 * sin(time * 8.0)), 4.0)
	if plated > 0 and stage != Stage.DONE:
		draw_string(UI.body, Vector2(plate.position.x + 4, plate.end.y - 4), "%d/%d up" % [plated, PATTIES], HORIZONTAL_ALIGNMENT_LEFT, -1, 15 + (4 if large else 0), Color.WHITE if hc else P.MUTED)

## A finished patty on the bun: a ruffle of lettuce, the seared face with grill marks and a juice glisten.
func plated_patty(c: Vector2, r: float, hc: bool) -> void:
	if not hc:
		for i in 14:
			var a := TAU * i / 14.0 + .2
			bdisc(c + Vector2(cos(a), sin(a) * .9) * r * .55, r * .14, P.GREEN.lightened(.15), Color(P.GREEN.darkened(.2), .9), 8, Vector2(1.2, .8))
		flush()
	var face := doneness(BAND.x + .12) if not hc else hc_food(doneness(BAND.x + .12))
	patty_shape(c + Vector2(0, -r * .04), r * .5, Vector2(1, .86), face.lightened(.05), face.darkened(.25), .85, 11.0 + plated, .9, hc)
	if not hc: draw_arc(c + Vector2(-r * .1, -r * .14), r * .28, PI * 1.05, PI * 1.5, 8, Color(1, .95, .85, .3), 2.0)

func draw_patty(hc: bool) -> void:
	var c := patty_pos
	if shake > 0.0: c.x += sin(time * 60.0) * 6.0 * shake
	var r := radius
	var seed := 5.0 + plated * 2.7 + burns * 1.3
	# Flip: lifted on the spatula, turns over edge-on, lands with a small squash. Old face for the first half.
	var p := 1.0 - flip_anim if flip_anim > 0.0 else 1.0
	var turn := absf(cos(p * PI)) if flip_anim > 0.0 else 1.0
	var lift := sin(p * PI) * r * .75 if flip_anim > 0.0 else 0.0
	var land := 1.0 + .08 * sin(clampf((p - .8) / .2, 0, 1) * PI) if flip_anim > 0.0 else 1.0
	if plate_anim > 0.0: c.y -= sin(plate_anim * PI) * 10.0
	var squash := Vector2(land, .82 * maxf(.1, turn) / land)
	var old_face := flip_anim > 0.0 and p < .5
	var face: Color; var edge: Color; var crust := 0.0; var marks := 0.0
	match stage:
		Stage.TRAY: face = P.RAW_MEAT.lightened(.12); edge = P.RAW_MEAT.darkened(.05)
		Stage.SIDE1:
			# Raw top greys slightly as heat climbs; the crust browns in from the bottom edge.
			face = P.RAW_MEAT.lightened(.12).lerp(P.TOAST, cook * .18); edge = doneness(cook); crust = cook
		_:
			face = doneness(sear).lightened(.15); edge = doneness(maxf(cook, sear * .75)); crust = .6 + .4 * cook; marks = clampf(sear, .4, 1.0)
	if stage == Stage.DONE: face = doneness(sear).lightened(.15); edge = doneness(BAND.x); crust = 1.0; marks = clampf(sear, .4, 1.0)
	if old_face:
		face = P.RAW_MEAT.lightened(.12).lerp(P.TOAST, sear * .18); crust = sear; marks = 0.0
	if hc: face = hc_food(face); edge = hc_food(edge)
	if lift > 0.0:
		# Shadow stays on the grate and tightens as the patty rises.
		bdisc(c + Vector2(0, r * .2), r * (1.0 - lift / r * .35), Color(0, 0, 0, .35), Color(0, 0, 0, 0), 18, Vector2(1, .6)); flush()
	var at := c - Vector2(0, lift)
	if flip_anim > 0.0 and p < .75:
		# Worn steel spatula slid under the patty: the blade peeks out at the right, handle angled up.
		var sp := at + Vector2(r * .55, r * .12 * squash.y)
		var blade := PackedVector2Array([sp + Vector2(-r * .7, -r * .32), sp + Vector2(r * .55, -r * .26), sp + Vector2(r * .6, r * .26), sp + Vector2(-r * .65, r * .32)])
		var steel := Color.WHITE if hc else P.STEEL.darkened(.1)
		draw_colored_polygon(blade, steel, PackedVector2Array(), null)
		draw_polyline(PackedVector2Array([blade[1], blade[2]]), Color.WHITE if hc else P.CHROME.lightened(.2), 2.0)
		draw_line(sp + Vector2(r * .58, 0), sp + Vector2(r * .85, -r * .12), Color.WHITE if hc else P.STEEL_DARK, maxf(3.0, r * .08))
		draw_line(sp + Vector2(r * .85, -r * .12), sp + Vector2(r * 1.6, -r * .5), Color.WHITE if hc else P.WOOD.darkened(.25), maxf(5.0, r * .16))
	patty_shape(at, r, squash, face, edge, crust, seed, marks, hc)
	if stage == Stage.SIDE1 and cook >= BAND.x * .85 and not hc and not old_face:
		# Real cook's cue: juice beads pooling on the raw top just before flip time.
		for i in 7:
			var a := TAU * i / 7.0 + .4; var bead := at + Vector2(cos(a) * squash.x, sin(a) * squash.y) * r * (.3 + .15 * (i % 2))
			var br := r * .055 * (1.0 + .25 * sin(time * 4.0 + i))
			bcircle(bead, br, Color(P.KETCHUP.lightened(.3), .75), 7); bcircle(bead - Vector2(br * .3, br * .3), br * .35, Color(1, 1, 1, .6), 4)
		flush()
	if not hc and squash.y > .4:
		# Fat glisten that slides with the patty.
		draw_arc(at + Vector2(-r * .18, -r * .14 * squash.y), r * .5, PI * 1.08, PI * 1.42, 10, Color(1, .96, .9, .22), maxf(2.0, r * .05))
	if hc: draw_arc(at, r, 0, TAU, 28, Color(P.hc(P.GOLD, true, "accent") if on_grill() and in_band() else Color.WHITE), 3.0)
	elif on_grill() and in_band(): draw_arc(at, r * 1.08, 0, TAU, 28, Color(P.GOLD, .5 + .4 * sin(time * 8.0)), 3.0)
	if toss_anim > 0.0:
		# The burnt one flies off to the bin.
		var tc := grill_spot() + Vector2(-(1.0 - toss_anim) * 160.0, -sin(toss_anim * PI) * 60.0)
		var char_col := Color(P.CHAR.darkened(.3), toss_anim)
		patty_shape(tc, r * .8, Vector2(1, .8), char_col, Color(0, 0, 0, toss_anim), 1.0, 2.0, 1.0, hc)
