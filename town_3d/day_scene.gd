extends "res://apartment_preview.gd"
const Day = preload("res://tools/after_work/day.gd")
const Kitchen = preload("res://kitchen_preview.gd")
const Outfit = preload("res://kitchen_outfit.gd")
const Sink = preload("res://dish_sink.gd")
const Grill = preload("res://grill_station.gd")
const Fryer = preload("res://fryer_station.gd")
const Prep = preload("res://prep_station.gd")
const Salad = preload("res://salad_station.gd")
const PassStation = preload("res://pass_station.gd")
const WorkCam = preload("res://work_cam.gd")
const WAKE := Vector3(-1.97,0,1.7)
const KITCHEN_START := Vector3(-3.5,0,.75)
const DAY_SPOTS := {
	"ready":["Bed / get ready", WAKE], "travel":["Front door",Vector3(-3.42,0,-1.0)],
	"prep":["Cold prep",Vector3(1.8,0,-1.03)],"wash":["Dish sink",Vector3(-4.02,0,-.10)],
	"grill":["Grill",Vector3(-4.35,0,-1.65)],"fryer":["Fryer",Vector3(-2.55,0,-1.65)],
	"salad":["Cold orders",Vector3(1.8,0,-1.03)],"pass":["Pass",Vector3(3.0,0,1.2)],
	"close":["Clock out",Vector3(3.0,0,1.2)],"home":["Service door",Vector3(-4.6,0,1.35)],
}
## What to do next, per phase: the notice line always says it (Blitzo, b2fbd4b: a fresh save gave no way out of the apartment).
const GOALS := {"ready":"Get ready at the bed","travel":"Head to work: walk to the front door","prep":"Walk to Cold prep",
	"wash":"Walk to the Dish sink","grill":"Walk to the Grill","fryer":"Walk to the Fryer","salad":"Walk to Cold orders",
	"pass":"Walk to the Pass","close":"Clock out at the Pass","home":"Head home: the Service door"}
## On-screen pointer to the next spot: an arrow over it, or pinned to the screen edge toward it when it's off-screen.
var goal_guide: Control
var goal_arrow: Polygon2D
var goal_label: Label
var goal_time := 0.0
## Tap the arrow (or its name) to walk there: a path on a 20 cm grid, followed by the same stick the thumb drives.
const WALK_HINT := "Tap the gold arrow to walk there."
const QUIP_MS := 6000 # an action's quip shows this long after it; then the line goes back to the walk hint
var goal_tap: Button
var auto_target := ""
var auto_path: Array = []
var walk_grids := {}
var quip_phase := ""
var quip_until_ms := 0
var kitchen: Node3D
var in_kitchen := false
var paused_preview := false
var pause_button: Button
var pause_sheet: PanelContainer
var pause_resume: Button
var journal_scroll: ScrollContainer
var contrast_button: Button
var large_button: Button
var large_text := false
var high_contrast := false
## Text size and Contrast survive a reload, an app restart and a ?station= review link (owner/Blitzo, Dec 2: they
## used to reset). Kept in their own small file, never in the day save, so saves and their checks are untouched.
## Only the real preview persists them; tests stay in memory unless they set a path.
const SETTINGS_SAVE := "user://full_day_preview_settings.cfg"
var settings_path := ""
## Web: a user:// write reaches IndexedDB only on a later async flush, so a reload or ?station= link right after a
## tap could load the old file (Blitzo, build 1455 b2b9ef0). Like the day save (day.gd), the taps also go to
## localStorage, which writes synchronously, and the newer copy wins. Tests pass a Dictionary in its place.
const SETTINGS_MIRROR := "wrr_full_day:settings"
var settings_mirror = null
var portrait := false
var camera_player := Vector3.INF
## Dish-pit minigame replaces only the instant wash confirmation.
var sink: Control
var sink_open := false
## Grill minigame replaces only the instant grill confirmation.
var grill: Control
var grill_open := false
## Fryer minigame replaces only the instant fryer confirmation.
var fryer: Control
var fryer_open := false
## Prep minigame replaces only the instant prep confirmation.
var prep: Control
var prep_open := false
## Salad minigame replaces only the instant salad confirmation.
var salad: Control
var salad_open := false
## Pass minigame replaces only the instant pass confirmation.
var pass_ui: Control
var pass_open := false
## 3D work at the stations (work_cam.gd). The clips and food are always on; the "Kitchen cam" picture beside
## the panel is a setting, off unless the build carries the "workcam" feature, so every reviewed station
## rectangle stays as it was until the owner turns it on.
var work_cam: Control
var work_view := OS.has_feature("workcam")
var work_button: Button
## After the last item, a station stays up this long so its done card (RACK FULL / ORDER UP / FRIES UP)
## shows. The reward is applied and saved at once; only the close waits.
const STATION_HOLD := 1.0
## Right after a station opens, input is shielded this long so the tap that opened it (or a lagged double
## tap) can never land on a bin, plate or tub underneath. Matters once misses count toward the grade.
## The station opens on the release of the Use tap, so the shield only has to cover stray events from that same
## gesture: 0.12 s of real time (it counted 0.3 s of physics time, which a slow device stretched past the first real tap).
const STATION_SHIELD := .12
var station_shield := 0.0
var shield_until_ms := 0
## Every counted mistake shows up here, at every station: "No slips yet", then "2 slips" / "1 burnt, 1 slip".
var slip_chip: PanelContainer
var slip_label: Label
var slip_shown := ""
var shield: Control
## Tab switches pause stations on web (no APPLICATION_PAUSED there); off on phones, where the OS pauses.
var pause_on_focus_loss := OS.has_feature("web")
var station_closing := ""
var station_hold_left := 0.0 # counts down only while unpaused, so a pause never eats the done card
func _ready() -> void:
	loop = Day.new()
	if storage_path == Evening.SAVE: storage_path = Day.DAY_SAVE
	if settings_path == "" and storage_path == Day.DAY_SAVE: settings_path = SETTINGS_SAVE
	load_settings()
	# Slow phones and software-rendered browsers draw 2-5 frames a second. Godot runs at most 8 physics steps per
	# frame by default, so below ~7.5 fps walking (and the clock) slowed down. Let physics catch up to real time
	# down to 2 fps; a physics step here is cheap next to drawing a frame.
	Engine.max_physics_steps_per_frame = maxi(Engine.max_physics_steps_per_frame, 30)
	UI.install(); build_room(); build_player(); build_hud()
	get_window().size_changed.connect(update_orientation)
	update_orientation()
	loop.resume(storage_path); clock_accum = loop.resume_fraction * clock_seconds_per_minute
	quip_phase = loop.state.phase; quip_until_ms = 0 # a reload isn't a fresh action: no old quip, just the walk hint
	player.position = WAKE; sync_zone()
	await get_tree().physics_frame
	if loop.has_resume_position and free_position(loop.resume_position): player.position = loop.resume_position
	active = true; update_camera(); refresh()
	reopen_station()
	if OS.has_feature("web"):
		# Review shortcut for the isolated web preview: ?station=pass starts a fresh day at that station.
		var want = JavaScriptBridge.eval("new URLSearchParams(location.search).get('station')||''", true)
		if want is String and want != "":
			jump_to(want)
			# One-shot: drop the parameter so a reload resumes this day instead of starting another.
			JavaScriptBridge.eval("history.replaceState(null,'',location.pathname)", true)
## Dev/review shortcut (web ?station=<id>): a fresh day with every earlier action done, Duff at the station.
## Uses only the normal Day.choose path, so rewards are exactly what playing up to that point gives.
const JUMP_STATIONS := ["prep","wash","grill","fryer","salad","pass","close","home","evening"]
func jump_to(id: String) -> bool:
	if not id in JUMP_STATIONS: return false
	reset_preview()
	for step in Day.ORDER:
		if step == id: break
		if not loop.choose(step): return false
	loop.shortcut = true
	sync_zone(); player.position = DAY_SPOTS[id][1] if DAY_SPOTS.has(id) else WAKE; checkpoint()
	status = "Review shortcut: fresh day at %s." % (DAY_SPOTS[id][0] if DAY_SPOTS.has(id) else "home, evening"); refresh()
	return true
func kitchen_phase() -> bool: return loop.state.phase in ["prep","wash","grill","fryer","salad","pass","close","home"]
func active_spots() -> Dictionary:
	if loop.state.phase == "evening": return SPOTS
	if DAY_SPOTS.has(loop.state.phase): return {loop.state.phase: DAY_SPOTS[loop.state.phase]}
	return {}
func collide_enabled(node: Node, enabled: bool) -> void:
	for n in node.find_children("*","StaticBody3D",true,false): n.collision_layer = 1 if enabled else 0
func build_kitchen() -> void:
	kitchen = Kitchen.new(); kitchen.name = "RecoveredKitchen"; add_child(kitchen)
	kitchen.camera.current = false; camera.current = true
	kitchen.set_process(false) # The recovered preview has no animated wisps.
	for n in kitchen.find_children("*","WorldEnvironment",true,false): n.queue_free()
	for n in kitchen.find_children("*","Light3D",true,false): n.shadow_enabled = false
	kitchen.roof.hide(); kitchen.east_wall.hide(); kitchen.south_wall.hide()
	# Original five station transforms retained. Physical preview bounds/counters are independent.
	_collider("KitchenFloor",Vector3(0,-.15,-.5),Vector3(11,.3,6),kitchen)
	_collider("KitchenLeft",Vector3(-5.5,.9,-.5),Vector3(.22,1.8,6),kitchen)
	_collider("KitchenRight",Vector3(5.5,.9,-.5),Vector3(.22,1.8,6),kitchen)
	_collider("KitchenBack",Vector3(0,.9,-3.5),Vector3(11,1.8,.22),kitchen)
	_collider("KitchenFront",Vector3(0,.9,1.95),Vector3(11,1.8,.18),kitchen)
	for entry in [[Vector3(-4.35,.5,-2.55),Vector3(1.65,1,1.0)],[Vector3(-2.55,.5,-2.55),Vector3(1.65,1,1.0)],[Vector3(-.7,.5,-2.55),Vector3(1.8,1,1.0)],[Vector3(1.8,.5,-1.94),Vector3(2.4,1,1.0)],[Vector3(3,.5,2.19),Vector3(3.3,1,1.0)],[Vector3(4.78,1,-2.93),Vector3(1.14,2,1.02)]]: _collider("StationCollider",entry[0],entry[1],kitchen)
	# Existing kitchen has no dish pit; add a small preview steel sink using its own box/material conventions.
	var sink = kitchen.station("DishSink",Vector3(-4.85,0,-.1)); kitchen.base_unit(sink,.75)
	kitchen.box(sink,Vector3(0,1.06,0),Vector3(.55,.08,.55),kitchen.dark)
	kitchen.box(sink,Vector3(0,1.22,-.33),Vector3(.05,.36,.05),kitchen.steel)
	for i in 3: kitchen.cylinder(sink,Vector3(.12,1.1+i*.025,.15),.15,.022,kitchen.ivory)
	kitchen.batch_static(sink) # Preserve geometry/materials, combine the added sink draws.
	_collider("SinkCollider",Vector3(-4.85,.5,-.1),Vector3(.75,1,1.0),kitchen)
func sync_zone() -> void:
	var wants := kitchen_phase()
	if wants == in_kitchen: return
	in_kitchen = wants
	if wants:
		if not kitchen: build_kitchen()
		room.hide(); collide_enabled(room,false); kitchen.show(); collide_enabled(kitchen,true)
		camera.size = 6.5; camera.position = Vector3(0,6.8,9); camera.look_at(Vector3(0,.55,-.7))
		player.position = KITCHEN_START; Outfit.apply(actor)
	else:
		kitchen.hide(); collide_enabled(kitchen,false); room.show(); collide_enabled(room,true)
		camera.size = 6.0; camera.position = Vector3(0,4.7,8.8); camera.look_at(Vector3(0,.65,-.35))
		player.position = START; Outfit.remove(actor)
	player.velocity = Vector3.ZERO; nearest = ""; last_nearest = ""
	update_camera()
# Adapt only this full-day scene; the underlying apartment project stays landscape.
func update_orientation() -> void:
	var w := get_window()
	portrait = w.size.y > w.size.x
	w.content_scale_size = Vector2i(540,960) if portrait else Vector2i(960,540)
	update_camera()
	layout_hud()
func update_camera() -> void:
	if not camera or not player: return
	var at := Vector3(0,10.5,8.5) if in_kitchen else Vector3(0,4.7,8.8)
	var target := Vector3(0,.55,-.7) if in_kitchen else Vector3(0,.65,-.35)
	camera.size = 7.3 if in_kitchen else 6.0
	if in_kitchen and not portrait:
		at.z -= .45; target.z -= .45
	if portrait:
		camera.size = 10.0 if in_kitchen else 8.5
		var x := clampf(player.position.x,-3.8,3.8) if in_kitchen else clampf(player.position.x,-2.7,2.7)
		at.x = x; target.x = x
		# Follow depth as well, keeping the actor between the header and controls.
		at.z += player.position.z * .65; target.z += player.position.z * .65
	camera.position = at; camera.look_at(target)
	camera_player = player.position
func _physics_process(delta: float) -> void:
	if station_shield > 0.0:
		station_shield = maxf(0.0,(shield_until_ms - Time.get_ticks_msec()) / 1000.0)
		if station_shield <= 0.0: station_shield = 0.0; shield.hide()
	update_slip_chip()
	if station_closing != "" and not paused_preview:
		station_hold_left -= delta
		if station_hold_left <= 0.0: close_station(station_closing)
	if paused_preview or sink_open or grill_open or fryer_open or prep_open or salad_open or pass_open:
		if goal_guide: goal_guide.hide()
		if marks_changed(): checkpoint()
		if work_cam and paused_preview: work_cam.rest()
		if not (work_cam and not paused_preview and work_cam.tick(delta,open_station_id(),open_station_node())): update_locomotion(0)
		return
	if work_cam: work_cam.tick(delta,"",null)
	follow_walk()
	super._physics_process(delta)
	update_goal_guide(delta)
	if portrait and player.position.distance_squared_to(camera_player) > .000004: update_camera()
# Full-day navigation is walking, not the combat rig's run threshold.
# Match cadence to actual displacement (including partial stick and collisions).
func update_locomotion(speed: float) -> void:
	var moving := speed > (.08 if actor.current == "walking" else .12)
	actor.play("walking" if moving else "idle")
	actor.player.speed_scale = speed / maxf(.01,actor.ground["walking"]) if moving else 1.0
func _input(e: InputEvent) -> void:
	if paused_preview:
		if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE: toggle_pause()
		return
	if sink_open:
		# Touches go to the sink's own GUI; the joystick never steals them.
		if e is InputEventKey and e.pressed and not e.echo:
			if e.physical_keycode == KEY_ESCAPE: toggle_pause()
			elif e.physical_keycode in [KEY_E, KEY_SPACE] and station_shield <= 0.0: sink.tap()
		return
	if grill_open:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.physical_keycode == KEY_ESCAPE: toggle_pause()
			elif e.physical_keycode in [KEY_E, KEY_SPACE] and station_shield <= 0.0: grill.tap()
		return
	if fryer_open:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.physical_keycode == KEY_ESCAPE: toggle_pause()
			elif e.physical_keycode in [KEY_E, KEY_SPACE] and station_shield <= 0.0: fryer.tap()
		return
	if prep_open:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.physical_keycode == KEY_ESCAPE: toggle_pause()
			elif e.physical_keycode in [KEY_E, KEY_SPACE] and station_shield <= 0.0: prep.tap()
		return
	if salad_open:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.physical_keycode == KEY_ESCAPE: toggle_pause()
			elif e.physical_keycode in [KEY_E, KEY_SPACE] and station_shield <= 0.0: salad.tap()
		return
	if pass_open:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.physical_keycode == KEY_ESCAPE: toggle_pause()
			elif e.physical_keycode in [KEY_E, KEY_SPACE] and station_shield <= 0.0: pass_ui.tap()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE and pending.is_empty():
		toggle_pause(); return
	super._input(e)
func _notification(what: int) -> void:
	super._notification(what)
	if active and what == NOTIFICATION_APPLICATION_PAUSED and not paused_preview and not loop.state.finished: toggle_pause()
	if active and pause_on_focus_loss and what == NOTIFICATION_APPLICATION_FOCUS_OUT and not paused_preview and not loop.state.finished: toggle_pause()
func toggle_pause() -> void:
	if not paused_preview and (not active or loop.state.finished): return
	paused_preview = not paused_preview
	stick = Vector2.ZERO; stick_id = -1; player.velocity = Vector3.ZERO
	if paused_preview: checkpoint()
	if sink_open: sink.freeze(paused_preview); sink.visible = not paused_preview
	if grill_open: grill.freeze(paused_preview); grill.visible = not paused_preview
	if fryer_open: fryer.freeze(paused_preview); fryer.visible = not paused_preview
	if prep_open: prep.freeze(paused_preview); prep.visible = not paused_preview
	if salad_open: salad.freeze(paused_preview); salad.visible = not paused_preview
	if pass_open: pass_ui.freeze(paused_preview); pass_ui.visible = not paused_preview
	refresh()
func build_hud() -> void:
	super.build_hud()
	sink = Sink.new(); sink.name = "DishSink"; hud.add_child(sink)
	sink.progressed.connect(sink_progress); sink.finished.connect(sink_finished); sink.cancelled.connect(sink_cancelled)
	grill = Grill.new(); grill.name = "GrillStation"; hud.add_child(grill)
	grill.progressed.connect(grill_progress); grill.finished.connect(grill_finished); grill.cancelled.connect(grill_cancelled)
	fryer = Fryer.new(); fryer.name = "FryerStation"; hud.add_child(fryer)
	fryer.progressed.connect(fryer_progress); fryer.finished.connect(fryer_finished); fryer.cancelled.connect(fryer_cancelled)
	prep = Prep.new(); prep.name = "PrepStation"; hud.add_child(prep)
	prep.progressed.connect(prep_progress); prep.finished.connect(prep_finished); prep.cancelled.connect(prep_cancelled)
	salad = Salad.new(); salad.name = "SaladStation"; hud.add_child(salad)
	salad.progressed.connect(salad_progress); salad.finished.connect(salad_finished); salad.cancelled.connect(salad_cancelled)
	pass_ui = PassStation.new(); pass_ui.name = "PassStation"; hud.add_child(pass_ui)
	pass_ui.progressed.connect(pass_progress); pass_ui.finished.connect(pass_finished); pass_ui.cancelled.connect(pass_cancelled)
	work_cam = WorkCam.new(); work_cam.name = "WorkCam"; hud.add_child(work_cam); work_cam.setup(self)
	shield = Control.new(); shield.name = "StationShield"; shield.mouse_filter = Control.MOUSE_FILTER_STOP; shield.set_anchors_preset(Control.PRESET_FULL_RECT); shield.hide(); hud.add_child(shield)
	pause_button = button("Settings",toggle_pause); hud.add_child(pause_button) # pauses too; text size and contrast live here
	slip_chip = PanelContainer.new(); slip_chip.name = "SlipChip"; slip_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip_style := StyleBoxFlat.new(); chip_style.bg_color = Color("#211c19",.98); chip_style.border_color = Color("#b08a4f"); chip_style.set_border_width_all(2); chip_style.set_corner_radius_all(10); chip_style.content_margin_left = 10; chip_style.content_margin_right = 10
	slip_chip.add_theme_stylebox_override("panel",chip_style)
	slip_label = label("",22,UI.CREAM); slip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; slip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slip_chip.add_child(slip_label); hud.add_child(slip_chip); slip_chip.hide()
	build_goal_guide()
	pause_sheet = create_sheet(); var v := VBoxContainer.new(); pause_sheet.add_child(v)
	v.add_theme_constant_override("separation",10)
	v.add_child(label("SHIFT ON HOLD • SETTINGS",26,UI.GOLD))
	pause_resume = button("Resume",toggle_pause); pause_resume.custom_minimum_size.y = 70; v.add_child(pause_resume)
	large_button = button("Text: standard",func(): large_text = not large_text; apply_accessibility(); save_settings()); large_button.custom_minimum_size.y = 70; v.add_child(large_button)
	contrast_button = button("Contrast: standard",func(): high_contrast = not high_contrast; apply_accessibility(); save_settings()); contrast_button.custom_minimum_size.y = 70; v.add_child(contrast_button)
	work_button = button("Kitchen cam: off",func(): work_view = not work_view; apply_accessibility(); save_settings()); work_button.custom_minimum_size.y = 70; v.add_child(work_button)
	pause_sheet.hide(); replay.text = "Replay day"
	replay.custom_minimum_size.y = 72
	# Keep the replay action on-screen even when the large-text journal wraps.
	var journal_v := journal_text.get_parent()
	journal_scroll = ScrollContainer.new(); journal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	journal_v.add_child(journal_scroll); journal_v.move_child(journal_scroll,1)
	journal_text.reparent(journal_scroll,false); journal_text.custom_minimum_size = Vector2.ZERO
	journal_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for sheet in [card,journal,pause_sheet]: sheet.minimum_size_changed.connect(func(): layout_hud.call_deferred())
	apply_accessibility(); layout_hud()
func raise_shield() -> void:
	station_shield = STATION_SHIELD; shield_until_ms = Time.get_ticks_msec() + int(STATION_SHIELD*1000.0); shield.show()
func slip_station():
	for pair in [[sink_open,sink],[grill_open,grill],[fryer_open,fryer],[salad_open,salad],[pass_open,pass_ui]]:
		if pair[0]: return pair[1]
	return null
func update_slip_chip() -> void:
	if not slip_chip: return
	var st = slip_station()
	# Gone as soon as the station closes (it used to sit over Save/Reset through the closing beat).
	if st == null or paused_preview or station_closing != "": slip_chip.hide(); slip_shown = ""; return
	var b: int = st.burns if "burns" in st else 0
	var text := "No slips yet" if st.misses == 0 else Day.result_words({"misses":st.misses,"burns":b})
	if text != slip_label.text:
		var bumped: bool = slip_shown != "" and st.misses > 0
		slip_label.text = text; slip_shown = text
		if bumped:
			slip_chip.modulate = Color(1.6,1.2,.7); create_tween().tween_property(slip_chip,"modulate",Color.WHITE,.6)
	if not slip_chip.visible: slip_chip.show(); layout_hud.call_deferred()
func build_goal_guide() -> void:
	goal_guide = Control.new(); goal_guide.name = "GoalGuide"; goal_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(goal_guide)
	var back := Polygon2D.new(); back.polygon = PackedVector2Array([Vector2(-6,-26),Vector2(46,0),Vector2(-6,26)]); back.color = Color("#211a18")
	goal_arrow = Polygon2D.new(); goal_arrow.polygon = PackedVector2Array([Vector2(0,-19),Vector2(38,0),Vector2(0,19)]); goal_arrow.color = Color("#f2d28c")
	goal_arrow.add_child(back); back.show_behind_parent = true; goal_guide.add_child(goal_arrow)
	goal_label = label("",24,Color("#f2d28c")); goal_label.add_theme_constant_override("outline_size",10); goal_label.add_theme_color_override("font_outline_color",Color("#211a18"))
	goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; goal_guide.add_child(goal_label); goal_guide.hide()
	goal_tap = Button.new(); goal_tap.name = "GoalTap"; goal_tap.flat = true; goal_tap.focus_mode = Control.FOCUS_NONE
	for st in ["normal","hover","pressed","focus","disabled"]: goal_tap.add_theme_stylebox_override(st,StyleBoxEmpty.new())
	goal_tap.pressed.connect(func(): walk_to(goal_target())); goal_guide.add_child(goal_tap)
## Grid of free 20 cm cells for one zone, with a cell of clearance so the walk doesn't snag corners.
func walk_grid() -> Dictionary:
	var key := "kitchen" if in_kitchen else "home"
	if walk_grids.has(key): return walk_grids[key]
	var g := AStarGrid2D.new(); var offset := Vector2(-5.2,-3.2) if in_kitchen else Vector2(-3.8,-2.8)
	g.region = Rect2i(0,0,53,25) if in_kitchen else Rect2i(0,0,39,26); g.cell_size = Vector2(.2,.2); g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER; g.update()
	var free := {}
	for x in g.region.size.x:
		for y in g.region.size.y: free[Vector2i(x,y)] = free_position(Vector3(offset.x+x*.2,0,offset.y+y*.2))
	for id in free:
		var ok: bool = free[id]
		for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			if ok and free.has(id+d) and not free[id+d]: ok = false
		g.set_point_solid(id,not ok)
	walk_grids[key] = {"grid":g,"offset":offset,"free":free}
	return walk_grids[key]
func walk_cell(w: Dictionary, p: Vector3) -> Vector2i:
	var g: AStarGrid2D = w.grid; var best := INF; var found := Vector2i(-1,-1)
	for x in g.region.size.x:
		for y in g.region.size.y:
			var id := Vector2i(x,y)
			if g.is_point_solid(id): continue
			var d := Vector2(w.offset.x+x*.2-p.x,w.offset.y+y*.2-p.z).length_squared()
			if d < best: best = d; found = id
	return found
func walk_to(id: String) -> void:
	if id == "" or goal_spot(id).is_empty(): return
	var w := walk_grid(); var g: AStarGrid2D = w.grid
	var a := walk_cell(w,player.position); var b := walk_cell(w,goal_spot(id)[1])
	if a.x < 0 or b.x < 0: return
	auto_path = []
	for c in g.get_id_path(a,b): auto_path.append(Vector3(w.offset.x+c.x*.2,0,w.offset.y+c.y*.2))
	auto_target = id
func stop_walk() -> void:
	if auto_target != "": stick = Vector2.ZERO
	auto_target = ""; auto_path = []
## Drives the stick along the path; any thumb on the stick, a key, a card or a station takes over.
func follow_walk() -> void:
	if auto_target == "": return
	var keys := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_RIGHT)
	if stick_id >= 0 or keys or not pending.is_empty() or goal_target() != auto_target or nearest_spot() == auto_target: stop_walk(); return
	while auto_path.size() and Vector2(auto_path[0].x-player.position.x,auto_path[0].z-player.position.z).length() < .12: auto_path.pop_front()
	if auto_path.is_empty(): stop_walk(); return
	stick = Vector2(auto_path[0].x-player.position.x,auto_path[0].z-player.position.z).normalized()
## Shown while walking to the next spot; hidden at the spot (its Use prompt takes over), in a station, a card or the pause sheet.
## The spot for a goal id: a day phase's spot, or an evening spot (the bed).
func goal_spot(id: String) -> Array: return DAY_SPOTS[id] if DAY_SPOTS.has(id) else SPOTS.get(id, [])
const EVENING_GOAL := "Sleep at the bed when you're done"
func goal_target() -> String:
	var phase: String = loop.state.phase
	if not active or loop.state.finished or not pending.is_empty() or paused_preview: return ""
	# The evening's way to the next morning is the bed (Blitzo couldn't find it: no line, no arrow).
	var id := "bed" if phase == "evening" else phase
	if goal_spot(id).is_empty() or nearest_spot() == id: return ""
	return id
func update_goal_guide(delta: float) -> void:
	if not goal_guide: return
	if quip_until_ms > 0 and Time.get_ticks_msec() > quip_until_ms and notice and not notice.text.ends_with(WALK_HINT): quip_until_ms = 0; refresh()
	var id := goal_target()
	if id == "": goal_guide.hide(); return
	goal_time += delta
	var sz := hud.size; var spot: Vector3 = goal_spot(id)[1] + Vector3(0,1.0,0)
	var p := camera.unproject_position(spot); var behind := camera.is_position_behind(spot)
	var n: Control = hud.get_node("NoticePanel")
	var safe := Rect2(Vector2(40,pause_button.position.y+pause_button.size.y+40),Vector2.ZERO)
	safe.end = Vector2(sz.x-40,minf(n.position.y,prompt.position.y)-40)
	var bob := sin(goal_time*5.0)*6.0
	goal_label.text = goal_spot(id)[0]; goal_label.reset_size()
	if not behind and safe.has_point(p):
		# On screen: an arrow pointing down at the spot, the name above it.
		goal_arrow.rotation = PI/2; goal_arrow.position = p + Vector2(0,-50+bob)
		goal_label.position = p + Vector2(-goal_label.size.x/2,-110+bob)
	else:
		# Off screen: pinned to the safe edge, pointing toward the spot, the name just inside.
		var c := safe.get_center(); var d := p - c
		if behind: d = -d
		if d.length() < 1.0: d = Vector2.DOWN
		var t := INF
		if absf(d.x) > .001: t = minf(t,(safe.size.x/2)/absf(d.x))
		if absf(d.y) > .001: t = minf(t,(safe.size.y/2)/absf(d.y))
		var edge := c + d*t; var dir := d.normalized()
		goal_arrow.rotation = dir.angle(); goal_arrow.position = edge + dir*bob*.5 - dir*20
		var lp := edge - dir*70 - goal_label.size/2
		goal_label.position = Vector2(clampf(lp.x,8,sz.x-goal_label.size.x-8),clampf(lp.y,safe.position.y-30,safe.end.y))
	goal_tap.position = Vector2(minf(goal_label.position.x,goal_arrow.position.x-40),minf(goal_label.position.y,goal_arrow.position.y-40))-Vector2(10,10)
	goal_tap.size = Vector2(maxf(goal_label.size.x,80)+20,goal_label.size.y+100)
	# Keep the whole tap target on screen: pinned to the left edge, the name used to push it a few pixels off.
	goal_tap.position = goal_tap.position.clamp(Vector2.ZERO,(sz-goal_tap.size).max(Vector2.ZERO))
	goal_guide.show()
func load_settings() -> void:
	if settings_path == "": return
	var best := {}
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) == OK:
		best = {"large_text": cfg.get_value("accessibility","large_text",false), "high_contrast": cfg.get_value("accessibility","high_contrast",false), "saved_ms": cfg.get_value("accessibility","saved_ms",0)}
		if cfg.has_section_key("view","work_view"): best["work_view"] = cfg.get_value("view","work_view")
	var raw := mirror_get(); var json := JSON.new()
	var mirrored = json.data if raw != "" and json.parse(raw) == OK else null # quiet: junk never logs an engine error
	if mirrored is Dictionary and mirrored.get("saved_ms") is float and (best.is_empty() or not best.saved_ms is int or mirrored.saved_ms > float(best.saved_ms)): best = mirrored
	if best.is_empty(): return
	large_text = best.get("large_text") is bool and best.large_text
	high_contrast = best.get("high_contrast") is bool and best.high_contrast
	if best.get("work_view") is bool: work_view = best.work_view
func save_settings() -> void:
	if settings_path == "": return
	var ms := int(Time.get_unix_time_from_system() * 1000.0)
	mirror_set(JSON.stringify({"large_text": large_text, "high_contrast": high_contrast, "work_view": work_view, "saved_ms": ms}))
	var cfg := ConfigFile.new()
	cfg.set_value("accessibility","large_text",large_text); cfg.set_value("accessibility","high_contrast",high_contrast); cfg.set_value("accessibility","saved_ms",ms)
	cfg.set_value("view","work_view",work_view)
	cfg.save(settings_path)
func mirror_get() -> String:
	if settings_mirror is Dictionary: return str(settings_mirror.get(SETTINGS_MIRROR, ""))
	if not OS.has_feature("web"): return ""
	var raw = JavaScriptBridge.eval("(function(){try{return localStorage.getItem(%s)||''}catch(e){return ''}})()" % JSON.stringify(SETTINGS_MIRROR), true)
	return raw if raw is String else ""
func mirror_set(value: String) -> void:
	if settings_mirror is Dictionary: settings_mirror[SETTINGS_MIRROR] = value; return
	if OS.has_feature("web"): JavaScriptBridge.eval("try{localStorage.setItem(%s,%s)}catch(e){}" % [JSON.stringify(SETTINGS_MIRROR), JSON.stringify(value)], true)
func apply_accessibility() -> void:
	if not pause_sheet: return
	large_button.text = "Text: large" if large_text else "Text: standard"
	contrast_button.text = "Contrast: high" if high_contrast else "Contrast: standard"
	work_button.text = "Kitchen cam: on" if work_view else "Kitchen cam: off"
	for l in [top,notice,card_title,card_body,journal_text]:
		var base_size := 25 if l == card_title else 18 if l == notice else 22
		l.add_theme_font_size_override("font_size",base_size + (4 if large_text else 0))
		l.add_theme_color_override("font_color",Color.WHITE if high_contrast else UI.GOLD if l == card_title else UI.CREAM)
	for p in [hud.get_node("Bar"),hud.get_node("NoticePanel"),card,journal,pause_sheet]:
		var b: StyleBoxFlat = p.get_theme_stylebox("panel").duplicate()
		b.bg_color = Color.BLACK if high_contrast else Color("#211c19",.98)
		b.border_color = Color.WHITE if high_contrast else Color("#b08a4f")
		p.add_theme_stylebox_override("panel",b)
	# The Settings button and the slips chip follow contrast too (they stayed dim gold-on-brown in high contrast).
	for st in ["normal","hover","pressed","focus"]:
		var bs = pause_button.get_theme_stylebox(st)
		if bs is StyleBoxFlat:
			var nb: StyleBoxFlat = bs.duplicate(); nb.bg_color = Color.BLACK if high_contrast else bs.bg_color
			if high_contrast: nb.border_color = Color.WHITE; nb.set_border_width_all(3)
			if high_contrast or not pause_button.has_theme_stylebox_override(st): pause_button.add_theme_stylebox_override(st,nb)
			else: pause_button.remove_theme_stylebox_override(st)
	if high_contrast: pause_button.add_theme_color_override("font_color",Color.WHITE)
	else: pause_button.remove_theme_color_override("font_color")
	if slip_chip:
		var cs: StyleBoxFlat = slip_chip.get_theme_stylebox("panel").duplicate()
		cs.bg_color = Color.BLACK if high_contrast else Color("#211c19",.98); cs.border_color = Color.WHITE if high_contrast else Color("#b08a4f"); cs.set_border_width_all(3 if high_contrast else 2)
		slip_chip.add_theme_stylebox_override("panel",cs)
		slip_label.add_theme_color_override("font_color",Color.WHITE if high_contrast else UI.CREAM)
		slip_label.add_theme_font_size_override("font_size",22 + (4 if large_text else 0))
	if sink: sink.set_accessibility(large_text,high_contrast)
	if grill: grill.set_accessibility(large_text,high_contrast)
	if fryer: fryer.set_accessibility(large_text,high_contrast)
	if prep: prep.set_accessibility(large_text,high_contrast)
	if salad: salad.set_accessibility(large_text,high_contrast)
	if pass_ui: pass_ui.set_accessibility(large_text,high_contrast)
	layout_hud(); refresh()
func layout_hud() -> void:
	if not hud or not journal or not pause_button: return
	var sz := hud.size
	var bar: Control = hud.get_node("Bar"); var n: Control = hud.get_node("NoticePanel")
	var btn_h := 76.0 if portrait else 70.0
	var btn_w := 100.0
	bar.position = Vector2(12,12)
	bar.size = Vector2(sz.x-24 if portrait else sz.x-348,92 if portrait else 70)
	top.position = Vector2(12,8); top.size = bar.size-Vector2(24,16); top.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 3:
		var b: Button = [pause_button,save_button,reset_button][i]
		b.position = Vector2(sz.x-12-(3-i)*(btn_w+8),112 if portrait else 12); b.size = Vector2(btn_w,btn_h)
	if slip_chip:
		# Save and Reset hide inside a station; the chip takes their place, next to Settings.
		# Portrait: inside the opaque top bar, right side, so it never covers a kitchen sign (Blitzo: over "ORDER UP").
		if portrait: slip_chip.position = Vector2(sz.x-12-12-200,12+16); slip_chip.size = Vector2(200,60)
		else: slip_chip.position = Vector2(sz.x-12-2*(btn_w+8)+8,12); slip_chip.size = Vector2(2*btn_w,btn_h)
	joy.position = Vector2(18,sz.y-170); joy.size = Vector2(140,140)
	prompt.position = Vector2(sz.x-248,sz.y-102); prompt.size = Vector2(236,82); prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.position = Vector2(12,sz.y-264) if portrait else Vector2(174,sz.y-100)
	n.size = Vector2(sz.x-24,82) if portrait else Vector2(maxf(160,sz.x-438),88)
	if sink:
		var sink_top := 200.0 if portrait else 94.0
		sink.position = Vector2(12,sink_top); sink.size = Vector2(sz.x-24,sz.y-sink_top-12)
		# Kitchen cam on: its picture takes the screen beyond 16:9, and the panels keep their 16:9 size beside it.
		var picture: Rect2 = work_cam.claim(sz,portrait,sink_top,work_view) if work_cam else Rect2()
		if picture.has_area():
			if portrait: sink.position.y = picture.end.y+8; sink.size.y = sz.y-sink.position.y-12
			else: sink.position.x = picture.end.x+8; sink.size.x = sz.x-sink.position.x-12
		if grill: grill.position = sink.position; grill.size = sink.size
		if fryer: fryer.position = sink.position; fryer.size = sink.size
		if prep: prep.position = sink.position; prep.size = sink.size
		if salad: salad.position = sink.position; salad.size = sink.size
		if pass_ui: pass_ui.position = sink.position; pass_ui.size = sink.size
	notice.size = n.size-Vector2(24,12)
	if portrait:
		n.size.y = maxf(82, notice.get_minimum_size().y + 16)
		n.position.y = joy.position.y - 12 - n.size.y
		notice.size.y = n.size.y - 16
	for sheet in [card,journal,pause_sheet]:
		var width := minf(sz.x-24,(520 if portrait else 680) if sheet == journal else 480)
		card_body.custom_minimum_size.x = minf(385,sz.x-70)
		if journal_scroll: journal_scroll.custom_minimum_size.y = 360 if portrait else 230
		cancel.custom_minimum_size = Vector2(150,72); confirm.custom_minimum_size = Vector2(180,72)
		var min_size: Vector2 = sheet.get_combined_minimum_size()
		sheet.size.x = maxf(width,min_size.x)
		sheet.size.y = maxf(290,sheet.get_combined_minimum_size().y)
		sheet.position = (sz-sheet.size)*.5
func free_position(p: Vector3) -> bool:
	if not in_kitchen: return super.free_position(p)
	if absf(p.x) > 5.25 or p.z < -3.26 or p.z > 1.70 or absf(p.y) > .1: return false
	var params := PhysicsShapeQueryParameters3D.new(); var shape := CapsuleShape3D.new(); shape.radius = .205; shape.height = 1.35; params.shape = shape; params.transform = Transform3D(Basis.IDENTITY,p+Vector3(0,.70,0)); params.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(params,1).is_empty()
## One tap on Use opens a station straight away (Blitzo, b2fbd4b): the confirm card stays for actions with a cost or a reward.
const ONE_TAP := ["prep","wash","grill","fryer","salad","pass"]
func open_prompt() -> void:
	super.open_prompt()
	if pending in ONE_TAP and loop.reason(pending).is_empty(): confirm_action()
func confirm_action() -> void:
	if pending == "reset" or pending == "bed" or loop.state.phase == "evening": super.confirm_action(); return
	if pending.is_empty(): return
	if pending == "wash" and loop.reason("wash").is_empty(): pending = ""; open_sink(); return
	if pending == "grill" and loop.reason("grill").is_empty(): pending = ""; open_grill(); return
	if pending == "fryer" and loop.reason("fryer").is_empty(): pending = ""; open_fryer(); return
	if pending == "prep" and loop.reason("prep").is_empty(): pending = ""; open_prep(); return
	if pending == "salad" and loop.reason("salad").is_empty(): pending = ""; open_salad(); return
	if pending == "pass" and loop.reason("pass").is_empty(): pending = ""; open_pass(); return
	var id := pending; pending = ""
	if loop.choose(id): sync_zone(); nearest = ""; last_nearest = ""; checkpoint(); status = loop.state.last
	refresh()
func update_card() -> void:
	super.update_card()
	if pending == "bed": card_title.text = "Bed • sleep" # at home in the evening it isn't a clock-out
	if pending == "wash" and loop.reason("wash").is_empty():
		var done: int = loop.wash_racked
		card_body.text = "45 min   |   $0\nScrub, rinse and rack %d plates.\n%s" % [Sink.PLATES,"%d racked. Pick up where you left off." % done if done else "Drag, or tap the big button."]
		confirm.text = "Keep washing" if done else "Start washing"
	if pending == "grill" and loop.reason("grill").is_empty():
		var up: int = loop.grill_plated
		card_body.text = "60 min   |   $0\nGrill %d patties: place, flip at the gold band, plate.\n%s" % [Grill.PATTIES,"%d plated. Pick up where you left off." % up if up else "Drag and tap, or tap the big button."]
		confirm.text = "Keep grilling" if up else "Fire the grill"
	if pending == "fryer" and loop.reason("fryer").is_empty():
		var fr: int = loop.fryer_plated
		card_body.text = "60 min   |   $0\nFry %d baskets: lower, lift at the gold band, drain, plate.\n%s" % [Fryer.BASKETS,"%d plated. Pick up where you left off." % fr if fr else "Drag and tap, or tap the big button."]
		confirm.text = "Keep frying" if fr else "Drop the basket"
	if pending == "prep" and loop.reason("prep").is_empty():
		var sh: int = loop.prep_done
		card_body.text = "60 min   |   $0\nRotate %d shelves: oldest date to USE FIRST.\n%s" % [Prep.SHELVES,"%d done. Pick up where you left off." % sh if sh else "Drag or tap tubs to swap, or tap the big button."]
		confirm.text = "Keep rotating" if sh else "Start lineup"
	if pending == "salad" and loop.reason("salad").is_empty():
		var bw: int = loop.salad_done
		card_body.text = "45 min   |   $0\nBuild %d cold orders from the ticket.\n%s" % [Salad.BOWLS,"%d up. Pick up where you left off." % bw if bw else "Tap or drag from the bins, or tap the big button."]
		confirm.text = "Keep building" if bw else "Pull the tickets"
	if pending == "pass" and loop.reason("pass").is_empty():
		var sent: int = loop.pass_done
		card_body.text = "90 min   |   $0\nPlate and send %d dinner tickets.\n%s" % [PassStation.BOWLS,"%d sent. Pick up where you left off." % sent if sent else "Tap or drag plates, ring the bell, or tap the big button."]
		confirm.text = "Keep sending" if sent else "Work the pass"
	if pending == "close":
		var g: Dictionary = loop.grade_summary()
		card_body.text = "Grade %s  (%d%%)  |  6 stations graded\n%s\n+$72 pay (fixed)  |  -20 energy  |  -5 rapport (long shift)" % [g.grade, int(round(g.avg * 100.0)), loop.breakdown()]
		if loop.shortcut: card_body.text += "\nReview shortcut: earlier stations auto-completed."
		confirm.text = "Collect pay"
## Mistakes at a station live in the day loop: a reload restores them, a new day starts clean.
func load_marks(st) -> void:
	st.misses = loop.station_marks.misses
	if "burns" in st: st.burns = loop.station_marks.burns
func keep_marks() -> void:
	for pair in [[sink_open,sink,"wash"],[grill_open,grill,"grill"],[fryer_open,fryer,"fryer"],[salad_open,salad,"salad"],[pass_open,pass_ui,"pass"]]:
		if pair[0]: loop.record_station_marks(pair[2], pair[1].misses, pair[1].burns if "burns" in pair[1] else 0)
	loop.open_station = open_station_id() if station_closing == "" else ""
func open_station_node():
	return {"prep":prep,"wash":sink,"grill":grill,"fryer":fryer,"salad":salad,"pass":pass_ui}.get(open_station_id())
func open_station_id() -> String:
	for pair in [[prep_open,"prep"],[sink_open,"wash"],[grill_open,"grill"],[fryer_open,"fryer"],[salad_open,"salad"],[pass_open,"pass"]]:
		if pair[0]: return pair[1]
	return ""
## A mistake is saved the moment it happens: a browser reload or a killed app never sends a background notice.
func marks_changed() -> bool:
	for pair in [[sink_open,sink],[grill_open,grill],[fryer_open,fryer],[salad_open,salad],[pass_open,pass_ui]]:
		if pair[0] and station_closing == "":
			var b: int = pair[1].burns if "burns" in pair[1] else 0
			return pair[1].misses != int(loop.station_marks.misses) or b != int(loop.station_marks.burns)
	return false
## After a reload inside a station: open it again at its saved round and say what was kept.
const LOST_ON_RELOAD := {"prep":"This shelf starts over.","wash":"The plate in your hands went back in the stack.",
	"grill":"The patty on the grill was lost; start this one again.","fryer":"The basket in the oil was lost; drop a fresh one.",
	"salad":"The half-built bowl was tossed; build it again.","pass":"The half-plated ticket was cleared; plate it again."}
func reopen_station() -> void:
	var id: String = loop.open_station
	if id == "" or id != loop.state.phase or loop.state.finished: return
	player.position = DAY_SPOTS[id][1]; update_camera()
	match id:
		"prep": open_prep()
		"wash": open_sink()
		"grill": open_grill()
		"fryer": open_fryer()
		"salad": open_salad()
		"pass": open_pass()
	var st = {"wash":sink,"grill":grill,"fryer":fryer,"prep":prep,"salad":salad,"pass":pass_ui}[id]
	var m := int(loop.station_marks.misses); var b := int(loop.station_marks.burns)
	# Finished rounds and slips survive a reload; the round in progress doesn't. Say so, so it doesn't read as a bug.
	var kept := "" if m == 0 else " (%s so far)" % Day.result_words({"misses":m,"burns":b})
	st.hint.text = "Picked up where you left off%s. %s" % [kept,LOST_ON_RELOAD[id]]
func checkpoint() -> void:
	keep_marks(); super.checkpoint()
func open_sink() -> void:
	if sink_open or loop.state.phase != "wash" or loop.state.finished: return
	sink_open = true; stick = Vector2.ZERO; stick_id = -1; player.velocity = Vector3.ZERO
	actor.turn_to(PI/2) # Face the sink basin (west of the spot).
	raise_shield(); sink.set_accessibility(large_text,high_contrast); sink.begin(loop.wash_racked); load_marks(sink); checkpoint() # saved as open at once: a reload before any progress still reopens it
	status = ""; refresh()
func sink_progress(racked: int) -> void:
	if sink_open and loop.record_wash_progress(racked): checkpoint(); status = sink.hint.text
func sink_finished() -> void:
	# The one place the wash reward is applied; phase/choose guards make a repeat a no-op.
	if not sink_open or station_closing != "": return
	loop.record_station_result("wash", sink.misses, 0)
	if loop.choose("wash"): nearest = ""; last_nearest = ""; checkpoint(); status = loop.state.last
	station_closing = "sink"; station_hold_left = STATION_HOLD; refresh() # HUD clock and status update now; only the close waits
func sink_cancelled() -> void:
	if not sink_open: return
	keep_marks(); sink_open = false; checkpoint(); status = "Dishes can wait. They will. (%d of %d racked)" % [loop.wash_racked,Sink.PLATES]
	refresh()
func open_grill() -> void:
	if grill_open or sink_open or loop.state.phase != "grill" or loop.state.finished: return
	grill_open = true; stick = Vector2.ZERO; stick_id = -1; player.velocity = Vector3.ZERO
	actor.turn_to(0.0) # Face the grill (north of the spot).
	raise_shield(); grill.set_accessibility(large_text,high_contrast); grill.begin(loop.grill_plated); load_marks(grill); checkpoint() # saved as open at once: a reload before any progress still reopens it
	status = ""; refresh()
func grill_progress(done: int) -> void:
	if grill_open and loop.record_grill_progress(done): checkpoint(); status = grill.hint.text
func grill_finished() -> void:
	# The one place the grill reward is applied; phase/choose guards make a repeat a no-op.
	if not grill_open or station_closing != "": return
	loop.record_station_result("grill", grill.misses, grill.burns)
	if loop.choose("grill"): nearest = ""; last_nearest = ""; checkpoint(); status = loop.state.last
	station_closing = "grill"; station_hold_left = STATION_HOLD; refresh() # HUD clock and status update now; only the close waits
func grill_cancelled() -> void:
	if not grill_open: return
	keep_marks(); grill_open = false; checkpoint(); status = "Grill can wait. The ticket can't, but fine. (%d of %d plated)" % [loop.grill_plated,Grill.PATTIES]
	refresh()
func open_pass() -> void:
	if pass_open or salad_open or prep_open or fryer_open or grill_open or sink_open or loop.state.phase != "pass" or loop.state.finished: return
	pass_open = true; stick = Vector2.ZERO; stick_id = -1; player.velocity = Vector3.ZERO
	actor.turn_to(0.0)
	raise_shield(); pass_ui.set_accessibility(large_text,high_contrast); pass_ui.begin(loop.pass_done); load_marks(pass_ui); checkpoint() # saved as open at once: a reload before any progress still reopens it
	status = ""; refresh()
func pass_progress(done: int) -> void:
	if pass_open and loop.record_pass_progress(done): checkpoint(); status = pass_ui.hint.text
func pass_finished() -> void:
	# The one place the pass reward is applied; phase/choose guards make a repeat a no-op.
	if not pass_open or station_closing != "": return
	loop.record_station_result("pass", pass_ui.misses, 0)
	if loop.choose("pass"): nearest = ""; last_nearest = ""; checkpoint(); status = loop.state.last
	station_closing = "pass"; station_hold_left = STATION_HOLD; refresh() # HUD clock and status update now; only the close waits
func pass_cancelled() -> void:
	if not pass_open: return
	keep_marks(); pass_open = false; checkpoint(); status = "The pass can wait. The rail disagrees. (%d of %d sent)" % [loop.pass_done,PassStation.BOWLS]
	refresh()
func open_salad() -> void:
	if salad_open or prep_open or fryer_open or grill_open or sink_open or loop.state.phase != "salad" or loop.state.finished: return
	salad_open = true; stick = Vector2.ZERO; stick_id = -1; player.velocity = Vector3.ZERO
	actor.turn_to(0.0)
	raise_shield(); salad.set_accessibility(large_text,high_contrast); salad.begin(loop.salad_done); load_marks(salad); checkpoint() # saved as open at once: a reload before any progress still reopens it
	status = ""; refresh()
func salad_progress(done: int) -> void:
	if salad_open and loop.record_salad_progress(done): checkpoint(); status = salad.hint.text
func salad_finished() -> void:
	# The one place the salad reward is applied; phase/choose guards make a repeat a no-op.
	if not salad_open or station_closing != "": return
	loop.record_station_result("salad", salad.misses, 0)
	if loop.choose("salad"): nearest = ""; last_nearest = ""; checkpoint(); status = loop.state.last
	station_closing = "salad"; station_hold_left = STATION_HOLD; refresh() # HUD clock and status update now; only the close waits
func salad_cancelled() -> void:
	if not salad_open: return
	keep_marks(); salad_open = false; checkpoint(); status = "Cold orders can wait. They're cold. (%d of %d up)" % [loop.salad_done,Salad.BOWLS]
	refresh()
func open_prep() -> void:
	if prep_open or fryer_open or grill_open or sink_open or loop.state.phase != "prep" or loop.state.finished: return
	prep_open = true; stick = Vector2.ZERO; stick_id = -1; player.velocity = Vector3.ZERO
	actor.turn_to(0.0)
	raise_shield(); prep.set_accessibility(large_text,high_contrast); prep.begin(loop.prep_done); checkpoint() # saved as open at once: a reload before any progress still reopens it
	status = ""; refresh()
func prep_progress(done: int) -> void:
	if prep_open and loop.record_prep_progress(done): checkpoint(); status = prep.hint.text
func prep_finished() -> void:
	# The one place the prep reward is applied; phase/choose guards make a repeat a no-op.
	if not prep_open or station_closing != "": return
	loop.record_station_result("prep", 0, 0)
	if loop.choose("prep"): nearest = ""; last_nearest = ""; checkpoint(); status = loop.state.last
	station_closing = "prep"; station_hold_left = STATION_HOLD; refresh() # HUD clock and status update now; only the close waits
func prep_cancelled() -> void:
	if not prep_open: return
	prep_open = false; checkpoint(); status = "Stock can wait. The health inspector can't. (%d of %d shelves)" % [loop.prep_done,Prep.SHELVES]
	refresh()
func open_fryer() -> void:
	if fryer_open or grill_open or sink_open or loop.state.phase != "fryer" or loop.state.finished: return
	fryer_open = true; stick = Vector2.ZERO; stick_id = -1; player.velocity = Vector3.ZERO
	actor.turn_to(0.0) # Face the fryer (north of the spot).
	raise_shield(); fryer.set_accessibility(large_text,high_contrast); fryer.begin(loop.fryer_plated); load_marks(fryer); checkpoint() # saved as open at once: a reload before any progress still reopens it
	status = ""; refresh()
func fryer_progress(done: int) -> void:
	if fryer_open and loop.record_fryer_progress(done): checkpoint(); status = fryer.hint.text
func fryer_finished() -> void:
	# The one place the fryer reward is applied; phase/choose guards make a repeat a no-op.
	if not fryer_open or station_closing != "": return
	loop.record_station_result("fryer", fryer.misses, fryer.burns)
	if loop.choose("fryer"): nearest = ""; last_nearest = ""; checkpoint(); status = loop.state.last
	station_closing = "fryer"; station_hold_left = STATION_HOLD; refresh() # HUD clock and status update now; only the close waits
func fryer_cancelled() -> void:
	if not fryer_open: return
	keep_marks(); fryer_open = false; checkpoint(); status = "Fries can wait. Nobody's ever said that before. (%d of %d plated)" % [loop.fryer_plated,Fryer.BASKETS]
	refresh()
## Closes a finished station after its hold (no-op if it already closed, e.g. reset during the hold).
func close_station(id: String) -> void:
	if station_closing != id: return
	station_closing = ""
	match id:
		"sink": if sink_open: sink_open = false; sink.close()
		"grill": if grill_open: grill_open = false; grill.close()
		"fryer": if fryer_open: fryer_open = false; fryer.close()
		"prep": if prep_open: prep_open = false; prep.close()
		"salad": if salad_open: salad_open = false; salad.close()
		"pass": if pass_open: pass_open = false; pass_ui.close()
	refresh()
func reset_preview() -> void:
	station_closing = ""
	station_shield = 0.0; if shield: shield.hide()
	if sink_open: sink_open = false; sink.close()
	if grill_open: grill_open = false; grill.close()
	if fryer_open: fryer_open = false; fryer.close()
	if prep_open: prep_open = false; prep.close()
	if salad_open: salad_open = false; salad.close()
	if pass_open: pass_open = false; pass_ui.close()
	super.reset_preview(); sync_zone(); player.position = WAKE; status = "7 AM. Get ready first."; refresh()
## The day starts at 7 AM: morning light from waking until the drive to work, and again the next morning.
func daylight() -> bool: return loop.state.finished or loop.state.phase in ["ready","travel"]
func refresh() -> void:
	if nearest != "" and not active_spots().has(nearest): nearest = ""
	super.refresh()
	if pause_sheet:
		pause_button.visible = not loop.state.finished and pending.is_empty() and not paused_preview
		pause_sheet.visible = paused_preview
		if paused_preview or sink_open or grill_open or fryer_open or prep_open or salad_open or pass_open:
			for control in [joy,prompt,save_button,reset_button,card,hud.get_node("NoticePanel")]: control.hide()
			if sink_open or grill_open or fryer_open or prep_open or salad_open or pass_open: marker.hide(); spot_label.hide()
		# The world marker stays clear of the HUD; its matching prompt is always readable.
		if in_kitchen or portrait: spot_label.visible = false
		layout_hud.call_deferred()
	if hud and notice and loop.state.phase == "evening" and not loop.state.finished:
		var said: String = status if status != "" and status != "Saved" else "Fridge, couch, bills, laundry and the door are open too."
		if nearest_spot() == "bed" and prompt.visible: said = "You're here: tap %s." % prompt.text
		notice.text = "Next: %s\n%s" % [EVENING_GOAL,said]
	if not hud or loop.state.phase in ["evening","morning"]: return
	var clock: int = loop.state.day_clock
	var hour: int = int(clock/60)%12
	if hour == 0: hour = 12
	var when := "%d:%02d %s" % [hour,clock%60,"AM" if clock<720 else "PM"]
	top.text = "%s   $%d   Energy %d   Rapport %d" % [when,loop.state.cash,loop.state.energy,loop.state.relationship]
	if notice:
		# The quip of what you just finished shows for a few seconds; after that (and after a reload) the line
		# says how to get to the next spot, so an old station's line never sits under a new goal.
		if quip_phase != loop.state.phase:
			quip_until_ms = Time.get_ticks_msec() + QUIP_MS if quip_phase != "" else 0
			quip_phase = loop.state.phase
		var said: String = status if status != "" and status != "Saved" else loop.state.last
		if Time.get_ticks_msec() > quip_until_ms:
			# Already at the spot: the Use button is the next step, not the arrow (which is hidden there anyway).
			said = "You're here: tap %s." % prompt.text if nearest_spot() == loop.state.phase and prompt.visible else WALK_HINT
		notice.text = "Next: %s\n%s" % [GOALS[loop.state.phase],said]
	if portrait: top.text = "%s   $%d\nEnergy %d   Rapport %d" % [when,loop.state.cash,loop.state.energy,loop.state.relationship]
