extends Control
## Isolated fryer minigame for the full-day preview: lower the basket -> watch the meter -> lift and
## drain -> plate the fries, two baskets.
## Direct play: drag the basket down into the oil, tap it to lift in the gold band, let it drip, then
## drag it to the plate. Forgiving tap-only alternative: the big button lowers, and a lift/plate tapped
## early is held and fires the moment it's allowed (gold band / drained), so no timing or dragging.
## No rewards live here: the caller completes the existing fryer action on `finished`.
## Interim progress is whole plated baskets only (see day.gd record_fryer_progress).
signal progressed(plated: int)
signal finished
signal cancelled
const UI = preload("res://scripts/ui_style.gd")
const P = preload("res://station_palette.gd")
const BASKETS := 2
const FRY_SECONDS := [9.0, 8.0] # meter 0 -> 1 (burnt) for basket 1, then basket 2
const BAND := Vector2(.6, .85) # gold band: lift. Past it the fries go dark, at 1.0 they burn.
const DRAIN_SECONDS := 1.4 # hanging over the oil before the fries can be plated
const TAP_SLOP := 26.0 # finger travel that still counts as a tap on the basket
const FRIES := 24 # batons drawn per basket
enum Stage {RACK, FRY, DRAIN, DONE}
const STAGE_NAMES := ["LOAD", "FRY", "DRAIN"] # short: the title must fit beside Step away at large text
const HINTS := ["Drag the basket down into the oil", "Tap the basket to lift it in the gold band", "Let it drip, then drag it to the plate"]
const TAP_TEXT := ["Tap: lower", "Tap: lift", "Tap: plate"]
const QUEUED_TEXT := ["", "Lift held for the band", "Plate held until it drips dry"]
const QUIPS := ["One basket up. Salt's flying.", "Fries up. The fryer sings the song of my people."]
const EARLY := ["Pale and limp. Lift at the gold band.", "Still dripping. Give it a second."]
const PLATE_TAGS := ["CRISPY", "SALTED, PROBABLY"]
var plated := 0
var stage := Stage.RACK
var cook := 0.0 # fry meter, 0..1
var fried := 0.0 # doneness at the lift: the fries' look from then on
var drain := 0.0 # drip progress, 0..1
var queued := false
var frozen := false
var completed := false
var misses := 0
var burns := 0
var basket_pos := Vector2.ZERO
var basket_goal := Vector2.ZERO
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
var well := Rect2()
var rack := Rect2()
var plate := Rect2()
var meter := Rect2()
var radius := 40.0 # basket scale on the rack
var well_r := 40.0 # basket scale hooked in the fryer (bigger: it's the hero of the screen)
# Controls.
var title: Label
var hint: Label
var tap_button: Button
var cancel_button: Button
var bubbling: AudioStreamPlayer
var drop_sound: AudioStreamPlayer
var ding: AudioStreamPlayer
var buzz: AudioStreamPlayer
var rustle: AudioStreamPlayer
var oil_level := 0.0
# Visual-only state (never read by gameplay): bubbles, drips, steam, plating hop, miss shake.
var vfx := RandomNumberGenerator.new()
var bubbles: Array = [] # [pos, radius, life, wobble]
var drips: Array = [] # [pos, velocity]
var smoke: Array = [] # steam wisps: [pos, velocity, life, size, phase]
var splash := 0.0
var plate_anim := 0.0
var shake := 0.0
var toss_anim := 0.0
var tag_text := ""

## The quip for a finished round shows briefly, then the next round's own hint comes back (it used to linger
## into the next shelf/ticket, e.g. "Table 4 out" over Table 7).
const QUIP_SECONDS := 2.5
var quip_left := 0.0
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED # baked fry grain tiles
	vfx.seed = 53
	title = _label(26, UI.GOLD); add_child(title)
	hint = _label(19, UI.CREAM); hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(hint)
	cancel_button = _button("Step away", func(): cancel())
	tap_button = _button("Tap: lower", func(): tap())
	var rng := RandomNumberGenerator.new(); rng.seed = 59
	bubbling = _player(_bubble_loop(rng), -60.0); drop_sound = _player(_whoosh(rng), -10.0); ding = _player(_bell(), -14.0)
	buzz = _player(_buzz(), -16.0); rustle = _player(_rustle(rng), -12.0)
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

func _bubble_loop(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# Fryer roil: soft low-passed rumble with dense little oil pops, cross-faded so the loop has no click.
	var n := 22050; var raw := PackedFloat32Array(); raw.resize(n); var low := 0.0; var pop := 0.0; var ph := 0.0
	for i in n:
		low = lerpf(low, rng.randf_range(-1, 1), .06)
		if rng.randf() < .004: pop = rng.randf_range(.25, .6); ph = rng.randf_range(300.0, 900.0)
		pop *= .985; raw[i] = low * .45 + sin(TAU * ph * i / 22050.0) * pop * .5
	var out := PackedFloat32Array(); out.resize(n)
	for i in n:
		var t := float(i) / n; out[i] = raw[i] * (1.0 - t) + raw[(i + n / 2) % n] * t
	return _wav(out, true)

func _whoosh(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# Basket hits the oil: a bright hiss that swells fast and settles.
	var n := 13000; var s := PackedFloat32Array(); s.resize(n); var prev := 0.0
	for i in n:
		var t := float(i) / 22050.0; var x := rng.randf_range(-1, 1); var hiss := (x - prev) * .5; prev = x
		s[i] = hiss * minf(1.0, t * 40.0) * exp(-t * 4.5)
	return _wav(s)

func _bell() -> AudioStreamWAV:
	var n := 6600; var s := PackedFloat32Array(); s.resize(n)
	for i in n:
		var t := float(i) / 22050.0; s[i] = (sin(TAU * 1174.7 * t) * .45 + sin(TAU * 1760.0 * t) * .2) * exp(-t * 9.0)
	return _wav(s)

func _buzz() -> AudioStreamWAV:
	var n := 4400; var s := PackedFloat32Array(); s.resize(n)
	for i in n:
		var t := float(i) / 22050.0; s[i] = (1.0 if fmod(t * 140.0, 1.0) < .5 else -1.0) * .22 * minf(1.0, (n - i) / 800.0)
	return _wav(s)

func _rustle(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# Fries tipped onto paper: a few dry crinkles.
	var n := 7700; var s := PackedFloat32Array(); s.resize(n); var env := 0.0
	for i in n:
		if rng.randf() < .0025: env = rng.randf_range(.4, .9)
		env *= .995; s[i] = rng.randf_range(-1, 1) * env * .5 * minf(1.0, (n - i) / 1500.0)
	return _wav(s)

## Open at the saved number of plated baskets (never the full count).
func begin(already_plated: int) -> void:
	var target := clampi(already_plated, 0, BASKETS - 1)
	# Stepping away and back in the same session keeps the basket where it was; a cold start redoes it.
	var keep := not completed and target == plated and stage != Stage.DONE and time > 0.0
	plated = target; completed = false; frozen = false
	show(); layout()
	if not keep: new_basket()
	update_text()

func new_basket() -> void:
	stage = Stage.RACK; cook = 0.0; fried = 0.0; drain = 0.0; queued = false; holding = false; pointer = -99
	basket_pos = rack_spot(); basket_goal = basket_pos
	update_text()

func hooked() -> bool: return stage in [Stage.FRY, Stage.DRAIN]
func basket_size_for(in_well: bool) -> Vector2: var r := well_r if in_well else radius; return Vector2(r * 2.2, r * 1.4)
func basket_size() -> Vector2: return basket_size_for(hooked())
func basket_rect_for(at: Vector2, in_well: bool) -> Rect2: return Rect2(at - basket_size_for(in_well) * .5, basket_size_for(in_well))
func basket_rect(at: Vector2) -> Rect2: return basket_rect_for(at, hooked())
func rack_spot() -> Vector2: return rack.get_center()
func fry_spot() -> Vector2: return well.get_center() + Vector2(0, well.size.y * .12)
func drain_spot() -> Vector2: return well.get_center() - Vector2(0, well.size.y * .12)
func oil_top() -> float: return well.position.y + well.size.y * .4
func on_basket(p: Vector2) -> bool: return basket_rect(basket_pos).grow(radius * .3).has_point(p)
func in_band() -> bool: return cook >= BAND.x
func in_oil() -> bool: return stage == Stage.FRY
func drained() -> bool: return drain >= 1.0
func home_spot() -> Vector2:
	match stage:
		Stage.RACK: return rack_spot()
		Stage.FRY: return fry_spot()
		Stage.DRAIN: return drain_spot()
	return plate.get_center()

func layout() -> void:
	if not title: return
	var big := 6 if large else 0
	title.add_theme_font_size_override("font_size", 26 + big); hint.add_theme_font_size_override("font_size", 19 + big)
	# Same frame as the dish pit and grill: Step away top-right, the big tap spans the bottom.
	var narrow := size.x < 700.0
	var head := (128.0 + big * 5.0) if narrow else (80.0 + big * 3.0)
	var foot := 86.0
	cancel_button.size = Vector2(150, 66); cancel_button.position = Vector2(size.x - 164, 8)
	title.position = Vector2(16, 8 if not narrow else 20); title.size = Vector2(size.x - 196, 34 + big)
	hint.position = Vector2(16, 80) if narrow else Vector2(16, 42 + big)
	hint.size = Vector2(size.x - 32 if narrow else size.x - 196, (48 + big * 2) if narrow else 34 + big)
	# Keep the complete phase on its own row when the button consumes its space.
	var title_width := UI.body.get_string_size("BASKET 2/2  •  DRAIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 26 + big).x
	if narrow and title_width > size.x - 196:
		title.position = Vector2(16, cancel_button.position.y + cancel_button.size.y + 4)
		title.size = Vector2(size.x - 32, title.get_line_height())
		hint.position.y = title.position.y + title.size.y + 4
		head = hint.position.y + hint.size.y
	tap_button.position = Vector2(14, size.y - 80); tap_button.size = Vector2(size.x - 28, 72)
	area = Rect2(14, head + 14, size.x - 28, size.y - head - 14 - foot)
	var meter_h := 48.0 + big * 2.0
	meter = Rect2(area.position + Vector2(area.size.x * .06, 4), Vector2(area.size.x * .88, meter_h))
	var below := Rect2(area.position + Vector2(0, meter_h + 22), Vector2(area.size.x, area.size.y - meter_h - 22))
	if below.size.x >= below.size.y * 1.4:
		rack = Rect2(below.position + Vector2(0, below.size.y * .18), Vector2(below.size.x * .2, below.size.y * .64))
		well = Rect2(below.position + Vector2(below.size.x * .24, 0), Vector2(below.size.x * .5, below.size.y))
		plate = Rect2(below.position + Vector2(below.size.x * .78, below.size.y * .14), Vector2(below.size.x * .22, below.size.y * .72))
	else:
		well = Rect2(below.position, Vector2(below.size.x, below.size.y * .6))
		rack = Rect2(below.position + Vector2(below.size.x * .04, below.size.y * .66), Vector2(below.size.x * .4, below.size.y * .34))
		plate = Rect2(below.position + Vector2(below.size.x * .52, below.size.y * .66), Vector2(below.size.x * .44, below.size.y * .34))
	# The basket (2.2 r wide, 1.4 r tall) fits the rack, and its drop and drain spots fit the well.
	radius = maxf(26.0, minf(minf(well.size.x / 2.6, well.size.y * .3), minf(rack.size.x / 2.4, rack.size.y / 1.55)))
	# Hooked in the well it draws bigger, but its drop and drain spots still fit inside.
	well_r = maxf(radius, minf(well.size.x / 2.7, well.size.y * .34))
	# A rotation mid-basket re-seats it from its stage, never from stale pixels.
	release_pointer()
	basket_pos = home_spot(); basket_goal = basket_pos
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
		title.text = "FRIES UP"; hint.text = QUIPS[BASKETS - 1]; tap_button.disabled = true; return
	title.text = "BASKET %d/%d  •  %s" % [plated + 1, BASKETS, STAGE_NAMES[stage]]
	hint.text = HINTS[stage]
	tap_button.text = QUEUED_TEXT[stage] if queued else TAP_TEXT[stage]; tap_button.disabled = false

func say(text: String) -> void: hint.text = text; quip_left = 0.0 # a new line wins over the round quip

func freeze(on: bool) -> void:
	frozen = on; release_pointer()
	if on: bubbling.stop()
	elif visible and not completed: bubbling.play()

func release_pointer() -> void:
	pointer = -99
	if holding:
		holding = false; basket_goal = home_spot()

func close() -> void:
	release_pointer(); bubbling.stop(); hide()

func cancel() -> void:
	if completed: return
	close(); cancelled.emit()

## Forgiving alternative: one tap per step. Early lift/plate taps are held until they're allowed.
func tap() -> void:
	if frozen or completed or not visible: return
	match stage:
		Stage.RACK: lower()
		Stage.FRY:
			if in_band(): act()
			elif not queued:
				queued = true; update_text(); say("Got it. Holding until the gold band.")
		Stage.DRAIN:
			if drained(): act()
			elif not queued:
				queued = true; update_text(); say("Got it. Plating as soon as it stops dripping.")
	queue_redraw()

func lower() -> void:
	if stage != Stage.RACK or completed: return
	stage = Stage.FRY; cook = 0.0; queued = false; basket_goal = fry_spot(); holding = false
	splash = 1.0; drop_sound.play(); steam(5)
	for i in 10: bubble(true)
	update_text()

## Lift (frying) or plate (draining). Before the band / before it drips dry is a miss.
func act() -> bool:
	if stage not in [Stage.FRY, Stage.DRAIN] or completed: return false
	if stage == Stage.FRY:
		if not in_band():
			misses += 1; shake = 1.0; buzz.play(); say(EARLY[0])
			basket_goal = fry_spot(); return false
		queued = false; fried = cook; stage = Stage.DRAIN; drain = 0.0; basket_goal = drain_spot(); steam(4)
		drop_sound.pitch_scale = 1.5; drop_sound.play(); drop_sound.pitch_scale = 1.0
		update_text()
		if fried > BAND.y: say("Extra dark. Chef calls that 'well done', not a compliment.")
		return true
	if not drained():
		misses += 1; shake = 1.0; buzz.play(); say(EARLY[1])
		basket_goal = drain_spot(); return false
	queued = false; plate_fries(); return true

func plate_fries() -> void:
	plated += 1; plate_anim = 1.0; basket_pos = plate.get_center(); basket_goal = basket_pos
	rustle.pitch_scale = 1.0 + plated * .08; rustle.play(); tag_text = "+1 " + PLATE_TAGS[(plated - 1) % PLATE_TAGS.size()]
	if plated >= BASKETS:
		completed = true; stage = Stage.DONE; update_text(); bubbling.stop(); queue_redraw()
		finished.emit()
		return
	progressed.emit(plated)
	new_basket(); hint.text = QUIPS[plated - 1] + "  " + HINTS[0]; quip_left = QUIP_SECONDS

func burn() -> void:
	burns += 1; misses += 1; toss_anim = 1.0; buzz.play()
	new_basket(); say("Burnt to sticks. Dump it, drop a fresh basket.")

func _gui_input(e: InputEvent) -> void:
	if frozen or completed: accept_event(); return
	var id := -99; var pressed := false; var moved := false; var p := Vector2.ZERO
	if e is InputEventScreenTouch:
		id = e.index; pressed = e.pressed; p = e.position
		# A system-cancelled touch (gesture nav, call) is not a drop: put the basket back, do nothing.
		if e.canceled and id == pointer: accept_event(); release_pointer(); return
	elif e is InputEventScreenDrag: id = e.index; moved = true; p = e.position
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION: id = -2; pressed = e.pressed; p = e.position
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and pointer == -2: id = -2; moved = true; p = e.position
	else: return
	accept_event()
	if moved:
		# While frying, the basket stays hooked in the oil: only a tap lifts it.
		if id == pointer and holding and stage != Stage.FRY: basket_pos = (p + grab).clamp(area.position, area.end); basket_goal = basket_pos; queue_redraw()
	elif pressed:
		if pointer == -99 and on_basket(p): pointer = id; press_at = p; holding = true; grab = basket_pos - p
	elif id == pointer:
		finish_drag(p)

func finish_drag(p: Vector2) -> void:
	pointer = -99
	if not holding: return
	holding = false
	var was_tap := p.distance_to(press_at) <= TAP_SLOP
	match stage:
		Stage.RACK:
			if well.has_point(basket_pos): lower()
			else: basket_goal = rack_spot()
		Stage.FRY:
			if was_tap: act()
			basket_goal = home_spot()
		Stage.DRAIN:
			if plate.grow(radius * .3).has_point(basket_pos): act()
			else: basket_goal = drain_spot()
	queue_redraw()

func bubble(big := false) -> void:
	if bubbles.size() >= 40: return
	var b := basket_rect(fry_spot())
	var x := vfx.randf_range(b.position.x, b.end.x) if in_oil() else vfx.randf_range(well.position.x + 14, well.end.x - 14)
	bubbles.append([Vector2(x, oil_top() + vfx.randf_range(4, well.end.y - oil_top() - 10)), vfx.randf_range(3.0, 7.0 if big else 4.5), 1.0, vfx.randf() * TAU])

func steam(n: int) -> void:
	for i in n:
		if smoke.size() >= 14: return
		smoke.append([Vector2(basket_pos.x + vfx.randf_range(-.8, .8) * radius, oil_top() - 4), Vector2(vfx.randf_range(-6, 6), vfx.randf_range(-44, -28)), 1.0, vfx.randf_range(.35, .55) * radius, vfx.randf() * TAU])

func _process(delta: float) -> void:
	if quip_left > 0.0:
		quip_left -= delta
		if quip_left <= 0.0 and not completed: update_text()
	if not visible: return
	time += delta; band_flash = maxf(0.0, band_flash - delta * 1.5); shake = maxf(0.0, shake - delta * 3.0)
	if not frozen and not completed:
		if not holding: basket_pos = basket_pos.lerp(basket_goal, minf(1.0, delta * 10.0))
		# Capped step: one long frame (rotation hitch, GC) can't skip the gold band or burn the fries.
		var step := minf(delta, .1)
		if stage == Stage.FRY:
			var was := cook
			cook += step / FRY_SECONDS[mini(plated, BASKETS - 1)]
			if was < BAND.x and cook >= BAND.x:
				band_flash = 1.0; ding.play()
				if queued: act()
			if stage == Stage.FRY and cook >= 1.0: burn()
			# Real cook's cue: the oil roils hard while the water cooks out, then calms as the fries crisp.
			if vfx.randf() < lerpf(.9, .25, clampf(cook, 0, 1)): bubble(cook < .3)
			if smoke.size() < 10 and vfx.randf() < .04 + (1.0 - cook) * .06: steam(1)
		elif stage == Stage.DRAIN:
			var was_d := drain
			drain = minf(1.0, drain + step / DRAIN_SECONDS)
			if was_d < 1.0 and drain >= 1.0:
				ding.pitch_scale = 1.25; ding.play(); ding.pitch_scale = 1.0
				if queued: act()
			# Oil drips off the basket, slowing as it drains.
			if drips.size() < 24 and vfx.randf() < .7 * (1.0 - drain):
				var b := basket_rect(basket_pos)
				drips.append([Vector2(vfx.randf_range(b.position.x + 6, b.end.x - 6), b.end.y), Vector2(0, vfx.randf_range(20, 60))])
		elif vfx.randf() < .06: bubble()
		oil_level = lerpf(oil_level, (.45 + .55 * (1.0 - cook)) if in_oil() else .14, minf(1.0, delta * 6.0))
		bubbling.volume_db = linear_to_db(maxf(.001, oil_level)) - 14.0
		if not bubbling.playing: bubbling.play()
	for b in bubbles:
		b[0].y -= delta * 24.0; b[0].x += sin(time * 6.0 + b[3]) * 6.0 * delta; b[2] -= delta * 1.6
	bubbles = bubbles.filter(func(b): return b[2] > 0.0 and b[0].y > oil_top() - 2)
	for d in drips:
		d[1].y += 700.0 * delta; d[0] += d[1] * delta
	drips = drips.filter(func(d): return d[0].y < oil_top())
	for s in smoke:
		s[0] += s[1] * delta; s[0].x += sin(time * 2.3 + s[4]) * 10.0 * delta; s[2] -= delta * .55; s[3] += delta * 9.0
	smoke = smoke.filter(func(s): return s[2] > 0.0)
	splash = maxf(0.0, splash - delta * 2.0); plate_anim = maxf(0.0, plate_anim - delta * 1.2); toss_anim = maxf(0.0, toss_anim - delta * 1.5)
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

## Textured batch: one triangle array per texture (fry grain), like flush() for flat shapes.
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

## Doneness colour of a fry: raw potato -> blanched pale -> golden -> deep brown -> burnt.
static func doneness(t: float) -> Color:
	var pale := P.POTATO.lerp(P.AMBER, .25)
	var golden := P.AMBER.lightened(.12)
	var deep := P.TOAST.lerp(P.PATTY, .35)
	if t < BAND.x: return P.POTATO.lerp(pale, t / BAND.x)
	if t < BAND.y: return golden.lerp(P.TOAST, (t - BAND.x) / (BAND.y - BAND.x))
	return P.TOAST.lerp(deep, clampf((t - BAND.y) / (1.0 - BAND.y), 0, 1)).lerp(P.CHAR, clampf((t - .95) / .05, 0, 1))

## A pile of fries in a rect: chunky textured batons in two layers (the back layer in shadow), fixed
## per basket (seed), crisp tips a shade darker, a fried sheen once they're golden.
func fries(r: Rect2, t: float, seed: int, count: int, hc: bool, alpha := 1.0) -> void:
	var col := doneness(t)
	# High contrast keeps the fries' own colour (WRR-ART-002: grey read as wood); each baton gets a black outline instead.
	if hc: col = Color.from_hsv(col.h, minf(1.0, col.s * 1.15), minf(1.0, col.v * 1.25))
	else: col = Color.from_hsv(col.h, minf(1.0, col.s * 1.1), minf(1.0, col.v * 1.18)) # the grain averages ~0.82
	var fr := RandomNumberGenerator.new(); fr.seed = seed
	var flen := r.size.x * .34; var w := maxf(4.0, minf(r.size.y * .13, r.size.x * .075))
	var outlines: Array[PackedVector2Array] = []
	for i in count:
		var back := i < count / 2
		var c := r.position + Vector2(fr.randf_range(.18, .82) * r.size.x, fr.randf_range(.2, .82) * r.size.y)
		var a := fr.randf_range(-.6, .6) + (PI * .5 if i % 5 == 0 else 0.0)
		var along := Vector2(cos(a), sin(a)) * flen * fr.randf_range(.4, .58); var across := Vector2(-sin(a), cos(a)) * w * .5 * fr.randf_range(.85, 1.1)
		var shade := fr.randf_range(.9, 1.08) * (.72 if back else 1.0)
		var mid := Color(col.r * shade, col.g * shade, col.b * shade, alpha); var tip := Color(mid.darkened(.18 + .14 * t), alpha)
		var lit := Color(mid.lightened(.1 if not hc else 0.0), alpha)
		var u := fr.randf() * .6
		# Lit top edge, darker underside: the baton reads as a square-cut stick, not a flat strip.
		tquad(PackedVector2Array([c - along - across, c + along - across, c + along, c - along]), PackedVector2Array([Vector2(0, u), Vector2(0, u + .4), Vector2(.5, u + .4), Vector2(.5, u)]), PackedColorArray([tip, tip, lit, lit]))
		tquad(PackedVector2Array([c - along, c + along, c + along + across, c - along + across]), PackedVector2Array([Vector2(.5, u), Vector2(.5, u + .4), Vector2(1, u + .4), Vector2(1, u)]), PackedColorArray([mid.darkened(.12), mid.darkened(.12), tip.darkened(.15), tip.darkened(.15)]))
		if hc: outlines.append(PackedVector2Array([c - along - across, c + along - across, c + along + across, c - along + across, c - along - across]))
	tflush(P.fry_grain())
	for o in outlines: draw_polyline(o, Color(0, 0, 0, alpha), 1.5)
	if t >= BAND.x * .9 and not hc:
		for i in count / 2:
			var g := r.position + Vector2(fr.randf_range(.25, .75) * r.size.x, fr.randf_range(.3, .7) * r.size.y)
			bcircle(g, maxf(1.2, w * .18), Color(1, .96, .85, .5 * alpha), 4)
		flush()

func _draw() -> void:
	var hc := contrast
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK if hc else Color(P.PANEL, .96))
	draw_rect(Rect2(Vector2.ZERO, size), P.hc(P.BORDER, hc), false, 2.0)
	draw_meter(hc)
	draw_rack(hc)
	draw_plate_spot(hc)
	draw_well(hc)
	if not completed or plate_anim > 0.0: draw_basket(hc)
	for s in smoke:
		var a: float = .1 * minf(1.0, (1.0 - s[2]) * 5.0) * s[2]
		bdisc(s[0], s[3], Color(Color("#efe9df") if not hc else Color.WHITE, a), Color(Color("#efe9df"), 0), 12, Vector2(.75, 1.15))
	flush()
	if plate_anim > 0.0 and tag_text != "":
		var f := UI.display; var fs := 22 + (4 if large else 0)
		var at := plate.get_center() + Vector2(-f.get_string_size(tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * .5, -radius * 1.3 - (1.0 - plate_anim) * 30.0)
		draw_string(f, at, tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(P.hc(P.GOLD, hc, "accent"), minf(1.0, plate_anim * 1.6)))

func draw_meter(hc: bool) -> void:
	var m := meter; var raw_end := m.position.x + m.size.x * BAND.x; var band_end := m.position.x + m.size.x * BAND.y
	var gold := P.hc(P.GOLD, hc, "accent")
	bquad(Rect2(m.position, Vector2(raw_end - m.position.x, m.size.y)), Color.BLACK if hc else P.POTATO.darkened(.45), Color.BLACK if hc else P.POTATO.darkened(.6))
	bquad(Rect2(Vector2(raw_end, m.position.y), Vector2(band_end - raw_end, m.size.y)), gold.lightened(.15 * band_flash), gold.darkened(.25))
	bquad(Rect2(Vector2(band_end, m.position.y), Vector2(m.end.x - band_end, m.size.y)), Color("#333333") if hc else P.TOAST.darkened(.3), Color("#111111") if hc else P.CHAR, false)
	var shown := cook if stage == Stage.FRY else fried if stage == Stage.DRAIN else 0.0
	if stage in [Stage.FRY, Stage.DRAIN]:
		bquad(Rect2(m.position + Vector2(0, m.size.y - 6), Vector2(m.size.x * clampf(shown, 0, 1), 6)), Color(1, 1, 1, .5), Color(1, 1, 1, .5))
	if stage == Stage.DRAIN:
		# Drip bar under the meter: fills while it drains, gold once it can be plated.
		var dr := Rect2(m.position + Vector2(0, m.size.y + 4), Vector2(m.size.x * drain, 6))
		bquad(dr, gold if drained() else Color.WHITE if hc else P.OIL.lightened(.35), gold if drained() else Color.WHITE if hc else P.OIL.lightened(.2))
	flush()
	draw_rect(m, Color.WHITE if hc else P.BORDER, false, 2.0)
	var hatch := PackedVector2Array()
	var x := band_end + 8.0
	while x < m.end.x:
		hatch.append_array([Vector2(x, m.end.y - 2), Vector2(minf(x + 10, m.end.x), m.position.y + 2)]); x += 12.0
	draw_multiline(hatch, Color(1, 1, 1, .35 if not hc else .7), 1.5)
	var f := UI.display; var fs := 18 + (4 if large else 0)
	var word := "LIFT"
	var tw := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2((raw_end + band_end - tw) * .5, m.get_center().y + fs * .35), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.BLACK)
	draw_string(UI.body, Vector2(m.position.x + 8, m.get_center().y + fs * .35), "PALE" if stage != Stage.DRAIN else ("DRIPPING" if not drained() else "DRAINED"), HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, Color.WHITE if hc else P.CERAMIC_RIM)
	if stage in [Stage.FRY, Stage.DRAIN]:
		var px := m.position.x + m.size.x * clampf(shown, 0, 1)
		var col := Color.WHITE if hc or not (shown >= BAND.x) else gold.lightened(.4)
		draw_colored_polygon(PackedVector2Array([Vector2(px - 11, m.position.y - 16), Vector2(px + 11, m.position.y - 16), Vector2(px, m.position.y - 1)]), col)
		draw_line(Vector2(px, m.position.y), Vector2(px, m.end.y), Color.BLACK, 4.0)
		draw_line(Vector2(px, m.position.y), Vector2(px, m.end.y), col, 2.0)
	if band_flash > 0.0: draw_rect(Rect2(Vector2(raw_end, m.position.y), Vector2(band_end - raw_end, m.size.y)).grow(4 * band_flash), Color(gold, band_flash), false, 3.0)

func draw_well(hc: bool) -> void:
	var g := well
	# Worn stainless housing; behind the oil a brushed back wall with the basket hanger rail and thermostat.
	draw_texture_rect(P.brushed_steel(), g.grow(10), true, Color("#222222") if hc else P.STEEL_WORN)
	draw_rect(g.grow(10), P.hc(P.STEEL_DARK, hc), false, 2.0)
	var top := oil_top()
	var wall := Rect2(g.position, Vector2(g.size.x, top - g.position.y))
	draw_texture_rect(P.brushed_steel(), wall, true, Color.BLACK if hc else P.STEEL_WORN.darkened(.35))
	var rail_y := g.position.y + wall.size.y * .16
	draw_line(Vector2(g.position.x + 8, rail_y), Vector2(g.end.x - 8, rail_y), Color.WHITE if hc else P.CHROME.darkened(.25), 4.0)
	for k in 2:
		var hx := g.position.x + g.size.x * (.3 + .4 * k)
		draw_line(Vector2(hx, rail_y), Vector2(hx, rail_y + 10), Color.WHITE if hc else P.CHROME.darkened(.35), 3.0)
	# Thermostat plate: dial, 350°F, a red pilot light that glows while the oil is hot.
	var plate_r := Rect2(Vector2(g.end.x - 104, g.position.y + 8), Vector2(80, 30))
	draw_rect(plate_r, Color.BLACK if hc else P.STEEL_DARK)
	draw_rect(plate_r, Color.WHITE if hc else P.STEEL_WORN, false, 1.5)
	draw_circle(plate_r.position + Vector2(15, 15), 9, Color.WHITE if hc else P.STEEL.darkened(.2))
	draw_line(plate_r.position + Vector2(15, 15), plate_r.position + Vector2(21, 9), Color.BLACK, 2.0)
	draw_string(UI.body, plate_r.position + Vector2(29, 21), "350°F", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE if hc else P.IVORY.darkened(.1))
	var pilot := plate_r.position + Vector2(plate_r.size.x + 10, 15)
	if not hc: draw_circle(pilot, 7, Color(P.RED.lightened(.4), .25 + .15 * sin(time * 2.0)))
	draw_circle(pilot, 3.5, Color.WHITE if hc else P.RED.lightened(.35))
	var oil := Rect2(Vector2(g.position.x + 6, top), Vector2(g.size.x - 12, g.end.y - top - 6))
	var heat := .5 + .5 * oil_level
	# Oil: translucent amber at the surface, deep and dark at the bottom, lit by the elements below.
	bquad(oil, Color("#333333") if hc else P.AMBER.darkened(.42).lerp(P.OIL, .35), Color.BLACK if hc else P.OIL_DEEP.darkened(.2))
	flush()
	if not hc:
		# Old-oil tide line and stains on the steel above the oil.
		bquad(Rect2(Vector2(oil.position.x, top - 8), Vector2(oil.size.x, 8)), Color(P.GREASE.darkened(.3), 0), Color(P.GREASE.darkened(.35), .6))
		for i in 6:
			bdisc(Vector2(g.position.x + g.size.x * (.08 + i * .17), top - 12 - (i % 3) * 7), 5.0 + i % 3 * 2.0, Color(P.GREASE.darkened(.4), .4), Color(P.GREASE, 0), 10, Vector2(1.6, .7))
		# Element coils glowing through the oil near the bottom.
		for i in 3:
			bquad(Rect2(oil.position.x + 10, oil.end.y - 12 - i * 7, oil.size.x - 20, 3), Color(P.EMBER, .0), Color(P.EMBER.lightened(.1), .35 * heat))
		# Glossy surface: a bright meniscus line, then slow shimmer streaks just under it.
		bquad(Rect2(oil.position.x, top, oil.size.x, 3), Color(P.AMBER.lightened(.45), .55), Color(P.AMBER.lightened(.2), .1))
		for i in 5:
			var sy := top + 7 + i * 8 + 2 * sin(time * 1.3 + i)
			var sx := oil.position.x + oil.size.x * fposmod(.12 + i * .21 + time * .025 * (1 + i % 2), .72)
			bquad(Rect2(sx, sy, oil.size.x * .26, 2.0), Color(P.AMBER.lightened(.35), 0), Color(P.AMBER.lightened(.35), .2 * heat), false)
		# Reflection of the hood light, a soft vertical smear.
		bquad(Rect2(oil.position.x + oil.size.x * .08, top + 4, oil.size.x * .07, oil.size.y * .6), Color(1, .9, .7, .08), Color(1, .9, .7, 0))
		flush()
	if hc: draw_line(Vector2(oil.position.x, top), Vector2(oil.end.x, top), Color.WHITE, 2.0)
	# Bubbles rising through the oil (drawn here so they show with or without a basket).
	for bb in bubbles:
		var a: float = bb[2]
		if hc: draw_arc(bb[0], bb[1], 0, TAU, 8, Color(1, 1, 1, .7 * a), 1.0)
		else:
			bring(bb[0], bb[1] * .65, bb[1], Color(P.AMBER.lightened(.4), .45 * a), Color(P.IVORY, .8 * a), 10)
			bcircle(bb[0] - Vector2(bb[1] * .3, bb[1] * .3), bb[1] * .22, Color(1, 1, 1, .7 * a), 4)
	flush()

func draw_basket_body(c: Vector2, hc: bool, t: float, seed: int, submerged: bool) -> void:
	var b := basket_rect(c); var radius := b.size.x / 2.2
	var wire := Color.WHITE if hc else P.CHROME.darkened(.15)
	# Handle: steel rod up and right to a black rubber grip.
	var hook := Vector2(b.end.x - 4, b.position.y + 4)
	# Short enough to stay inside the well housing when the basket is hooked in.
	draw_line(hook, hook + Vector2(radius * .5, -radius * .36), Color.WHITE if hc else P.STEEL_WORN, maxf(3.0, radius * .08))
	draw_line(hook + Vector2(radius * .42, -radius * .3), hook + Vector2(radius * .78, -radius * .56), Color.WHITE if hc else P.RUBBER, maxf(6.0, radius * .18))
	# Back of the basket, the fries inside, then the front mesh over them.
	bquad(b, Color(0, 0, 0, .55) if not hc else Color(.1, .1, .1), Color(0, 0, 0, .7) if not hc else Color(.1, .1, .1)); flush()
	fries(b.grow(-radius * .08), t, seed, FRIES, hc)
	if submerged and not hc and stage == Stage.FRY:
		# Foam: a crown of small bubbles boiling up around the fries, fading as the water cooks out.
		var foam := clampf(1.0 - cook * 1.1, .15, 1.0)
		var fr := RandomNumberGenerator.new(); fr.seed = 7
		for i in int(26 * foam):
			var fx := b.position.x + fr.randf() * b.size.x; var fy := oil_top() + fr.randf_range(-2, 6)
			var rr := fr.randf_range(2.0, 4.5) * (1.0 + .3 * sin(time * 9.0 + i))
			bring(Vector2(fx, fy), rr * .6, rr, Color(P.IVORY, .35 * foam), Color(P.IVORY, .75 * foam), 8)
		flush()
	if submerged and not hc:
		# Oil over the submerged part: the fries read through it, darker and warmer.
		var top := oil_top()
		if b.end.y > top: bquad(Rect2(Vector2(b.position.x - 2, maxf(top, b.position.y)), Vector2(b.size.x + 4, b.end.y - maxf(top, b.position.y) + 2)), Color(P.AMBER.darkened(.4), .38), Color(P.OIL_DEEP, .62)); flush()
	var mesh := PackedVector2Array(); var step := maxf(7.0, radius * .16)
	var x := b.position.x + step
	while x < b.end.x:
		mesh.append_array([Vector2(x, b.position.y), Vector2(x, b.end.y)]); x += step
	var y := b.position.y + step
	while y < b.end.y:
		mesh.append_array([Vector2(b.position.x, y), Vector2(b.end.x, y)]); y += step
	draw_multiline(mesh, Color(wire, .45 if not hc else .7), 1.0)
	# Heavy-gauge fry basket (WRR-ART-002): rolled rim, corner rods, bottom skids, a front hook to hang it on the rail.
	draw_rect(b, wire, false, 3.0)
	var rim := Rect2(b.position - Vector2(3, 3), Vector2(b.size.x + 6, 6))
	draw_rect(rim, Color.WHITE if hc else P.CHROME.darkened(.05))
	draw_rect(rim, Color.BLACK if hc else P.STEEL_DARK, false, 1.0)
	for rx in [b.position.x + 1.5, b.end.x - 1.5]: draw_line(Vector2(rx, b.position.y), Vector2(rx, b.end.y), wire, 4.0)
	for sx in [b.position.x + b.size.x * .2, b.end.x - b.size.x * .2]:
		draw_line(Vector2(sx - 6, b.end.y + 3), Vector2(sx + 6, b.end.y + 3), Color.WHITE if hc else P.STEEL_DARK, 3.0)
	var front_hook := Vector2(b.position.x + 4, b.position.y - 2)
	draw_polyline(PackedVector2Array([front_hook, front_hook + Vector2(-7, -4), front_hook + Vector2(-9, 3)]), Color.WHITE if hc else P.CHROME.darkened(.2), 3.0)
	if not hc:
		draw_line(rim.position + Vector2(2, 1.5), Vector2(rim.end.x - 2, rim.position.y + 1.5), Color(1, 1, 1, .5), 1.5)
		for i in 3: draw_circle(Vector2(b.position.x + b.size.x * (.25 + i * .25), b.end.y - 2), 2.0, Color(P.GREASE.darkened(.2), .6)) # old oil

func draw_rack(hc: bool) -> void:
	var t := rack
	draw_texture_rect(P.brushed_steel(), t, true, Color.BLACK if hc else P.STEEL.darkened(.1))
	draw_rect(t, Color.WHITE if hc else P.STEEL_DARK, false, 3.0)
	# Waiting baskets of cut potatoes: everything but the plated ones and the one in play.
	for i in maxi(0, BASKETS - plated - 1):
		var r := Rect2(t.position + Vector2(t.size.x * .12 + i * 6, t.size.y * .1 + i * 6), Vector2(t.size.x * .5, t.size.y * .4))
		bquad(r, Color(0, 0, 0, .4), Color(0, 0, 0, .55)); flush()
		fries(r.grow(-3), 0.0, 77 + plated + i, 8, hc, .9)
		draw_rect(r, Color.WHITE if hc else P.CHROME.darkened(.3), false, 2.0)
	draw_string(UI.body, Vector2(t.position.x + 8, t.end.y - 8), "CUT FRIES", HORIZONTAL_ALIGNMENT_LEFT, -1, 15 + (4 if large else 0), Color.WHITE if hc else P.STEEL_DARK)

func draw_plate_spot(hc: bool) -> void:
	var c := plate.get_center(); var r := minf(plate.size.x, plate.size.y) * .42
	# Red plastic fry basket lined with checked paper.
	var boat := Rect2(c - Vector2(r, r * .72), Vector2(r * 2.0, r * 1.44))
	bquad(boat.grow(4).grow_individual(0, 0, 3, 5), Color(0, 0, 0, .35), Color(0, 0, 0, 0))
	bquad(boat, Color.BLACK if hc else P.RED.lightened(.08), Color.BLACK if hc else P.RED.darkened(.25))
	var paper := boat.grow(-r * .14)
	bquad(paper, Color.BLACK if hc else P.IVORY, Color.BLACK if hc else P.IVORY.darkened(.06))
	flush()
	if not hc:
		var check := PackedVector2Array(); var cs := maxf(8.0, r * .22)
		var x := paper.position.x + cs
		while x < paper.end.x:
			check.append_array([Vector2(x, paper.position.y), Vector2(x, paper.end.y)]); x += cs
		var y := paper.position.y + cs
		while y < paper.end.y:
			check.append_array([Vector2(paper.position.x, y), Vector2(paper.end.x, y)]); y += cs
		draw_multiline(check, Color(P.RED, .35), 2.0)
		# Grease spots soaked into the paper.
		for i in 3: bdisc(paper.position + paper.size * Vector2(.25 + i * .25, .3 + .2 * (i % 2)), r * .12, Color(P.GREASE, .25), Color(P.GREASE, 0), 10)
		flush()
	# The new batch lands with a small hop while the "+1" tag rises.
	if plated > 0: plated_fries(Rect2(paper.position - Vector2(0, sin(plate_anim * PI) * 10.0), paper.size), hc)
	draw_rect(boat, Color.WHITE if hc else P.RED.darkened(.4), false, 2.0)
	var ready := stage == Stage.DRAIN and drained()
	if ready: draw_rect(boat.grow(6), Color(P.hc(P.GOLD, hc, "accent"), .6 + .4 * sin(time * 8.0)), false, 4.0)
	if plated > 0 and stage != Stage.DONE:
		draw_string(UI.body, Vector2(plate.position.x + 4, plate.end.y - 4), "%d/%d up" % [plated, BASKETS], HORIZONTAL_ALIGNMENT_LEFT, -1, 15 + (4 if large else 0), Color.WHITE if hc else P.MUTED)

## Fries tipped onto the paper, golden, with a scatter of salt.
func plated_fries(paper: Rect2, hc: bool) -> void:
	fries(paper.grow(-2), BAND.x + .1, 300 + plated, 10 + plated * 4, hc)
	if not hc:
		var sr := RandomNumberGenerator.new(); sr.seed = 9 + plated
		for i in 26: bcircle(paper.position + Vector2(sr.randf() * paper.size.x, sr.randf() * paper.size.y), .9, Color(1, 1, 1, .8), 4)
		flush()

func draw_basket(hc: bool) -> void:
	var c := basket_pos
	if shake > 0.0: c.x += sin(time * 60.0) * 6.0 * shake
	if plate_anim > 0.0: c.y -= sin(plate_anim * PI) * 10.0
	var seed := 11 + plated * 7 + burns * 3
	var t := 0.0
	match stage:
		Stage.FRY: t = cook
		Stage.DRAIN, Stage.DONE: t = fried
	var submerged := stage == Stage.FRY or (holding and stage == Stage.RACK and well.has_point(c))
	draw_basket_body(c, hc, t, seed, submerged and stage == Stage.FRY)
	var b := basket_rect(c)
	# Bubbles and the splash ring sit on top of the basket in the oil.
	var top := oil_top()
	if splash > 0.0 and not hc:
		bring(Vector2(fry_spot().x, top), radius * (1.4 - splash * .4), radius * (1.4 - splash * .4) + 3, Color(P.AMBER.lightened(.4), splash * .7), Color(P.AMBER.lightened(.4), 0), 24, Vector2(1.2, .25))
	for d in drips: bdisc(d[0], 1.8, Color(P.AMBER.lightened(.2), .85), Color(P.AMBER, .4), 6, Vector2(.7, 1.4))
	flush()
	if hc and in_band() and stage == Stage.FRY: draw_rect(b.grow(5), Color(P.hc(P.GOLD, true, "accent")), false, 3.0)
	elif stage == Stage.FRY and in_band(): draw_rect(b.grow(5), Color(P.GOLD, .5 + .4 * sin(time * 8.0)), false, 3.0)
	if toss_anim > 0.0:
		# The burnt batch goes in the bin.
		var tc := fry_spot() + Vector2(-(1.0 - toss_anim) * 160.0, -sin(toss_anim * PI) * 60.0)
		var r := Rect2(tc - basket_size() * .35, basket_size() * .7)
		fries(r, 1.0, 5, 8, hc, toss_anim)
