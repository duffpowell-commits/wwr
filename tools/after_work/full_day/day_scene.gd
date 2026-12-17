extends "res://apartment_preview.gd"
const Day = preload("res://tools/after_work/day.gd")
const Kitchen = preload("res://kitchen_preview.gd")
const Outfit = preload("res://kitchen_outfit.gd")
const Sink = preload("res://dish_sink.gd")
const Grill = preload("res://grill_station.gd")
const WAKE := Vector3(-1.97,0,1.7)
const KITCHEN_START := Vector3(-3.5,0,.75)
const DAY_SPOTS := {
	"ready":["Bed / get ready", WAKE], "travel":["Front door",Vector3(-3.42,0,-1.0)],
	"prep":["Cold prep",Vector3(1.8,0,-1.03)],"wash":["Dish sink",Vector3(-4.02,0,-.10)],
	"grill":["Grill",Vector3(-4.35,0,-1.65)],"fryer":["Fryer",Vector3(-2.55,0,-1.65)],
	"salad":["Cold orders",Vector3(1.8,0,-1.03)],"pass":["Pass",Vector3(3.0,0,1.2)],
	"close":["Clock out",Vector3(3.0,0,1.2)],"home":["Service door",Vector3(-4.6,0,1.35)],
}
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
var portrait := false
var camera_player := Vector3.INF
## Dish-pit minigame replaces only the instant wash confirmation.
var sink: Control
var sink_open := false
## Grill minigame replaces only the instant grill confirmation.
var grill: Control
var grill_open := false
func _ready() -> void:
	loop = Day.new()
	if storage_path == Evening.SAVE: storage_path = Day.DAY_SAVE
	UI.install(); build_room(); build_player(); build_hud()
	get_window().size_changed.connect(update_orientation)
	update_orientation()
	loop.resume(storage_path); clock_accum = loop.resume_fraction * clock_seconds_per_minute
	player.position = WAKE; sync_zone()
	await get_tree().physics_frame
	if loop.has_resume_position and free_position(loop.resume_position): player.position = loop.resume_position
	active = true; update_camera(); refresh()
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
	if paused_preview or sink_open or grill_open:
		update_locomotion(0); return
	super._physics_process(delta)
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
			elif e.physical_keycode in [KEY_E, KEY_SPACE]: sink.tap()
		return
	if grill_open:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.physical_keycode == KEY_ESCAPE: toggle_pause()
			elif e.physical_keycode in [KEY_E, KEY_SPACE]: grill.tap()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE and pending.is_empty():
		toggle_pause(); return
	super._input(e)
func _notification(what: int) -> void:
	super._notification(what)
	if active and what == NOTIFICATION_APPLICATION_PAUSED and not paused_preview and not loop.state.finished: toggle_pause()
func toggle_pause() -> void:
	if not paused_preview and (not active or loop.state.finished): return
	paused_preview = not paused_preview
	stick = Vector2.ZERO; stick_id = -1; player.velocity = Vector3.ZERO
	if paused_preview: checkpoint()
	if sink_open: sink.freeze(paused_preview); sink.visible = not paused_preview
	if grill_open: grill.freeze(paused_preview); grill.visible = not paused_preview
	refresh()
func build_hud() -> void:
	super.build_hud()
	sink = Sink.new(); sink.name = "DishSink"; hud.add_child(sink)
	sink.progressed.connect(sink_progress); sink.finished.connect(sink_finished); sink.cancelled.connect(sink_cancelled)
	grill = Grill.new(); grill.name = "GrillStation"; hud.add_child(grill)
	grill.progressed.connect(grill_progress); grill.finished.connect(grill_finished); grill.cancelled.connect(grill_cancelled)
	pause_button = button("Pause",toggle_pause); hud.add_child(pause_button)
	pause_sheet = create_sheet(); var v := VBoxContainer.new(); pause_sheet.add_child(v)
	v.add_theme_constant_override("separation",10)
	v.add_child(label("SHIFT ON HOLD",26,UI.GOLD))
	pause_resume = button("Resume",toggle_pause); pause_resume.custom_minimum_size.y = 70; v.add_child(pause_resume)
	large_button = button("Text: standard",func(): large_text = not large_text; apply_accessibility()); large_button.custom_minimum_size.y = 70; v.add_child(large_button)
	contrast_button = button("Contrast: standard",func(): high_contrast = not high_contrast; apply_accessibility()); contrast_button.custom_minimum_size.y = 70; v.add_child(contrast_button)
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
func apply_accessibility() -> void:
	if not pause_sheet: return
	large_button.text = "Text: large" if large_text else "Text: standard"
	contrast_button.text = "Contrast: high" if high_contrast else "Contrast: standard"
	for l in [top,notice,card_title,card_body,journal_text]:
		var base_size := 25 if l == card_title else 18 if l == notice else 22
		l.add_theme_font_size_override("font_size",base_size + (4 if large_text else 0))
		l.add_theme_color_override("font_color",Color.WHITE if high_contrast else UI.GOLD if l == card_title else UI.CREAM)
	for p in [hud.get_node("Bar"),hud.get_node("NoticePanel"),card,journal,pause_sheet]:
		var b: StyleBoxFlat = p.get_theme_stylebox("panel").duplicate()
		b.bg_color = Color.BLACK if high_contrast else Color("#211c19",.98)
		b.border_color = Color.WHITE if high_contrast else Color("#b08a4f")
		p.add_theme_stylebox_override("panel",b)
	if sink: sink.set_accessibility(large_text,high_contrast)
	if grill: grill.set_accessibility(large_text,high_contrast)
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
	joy.position = Vector2(18,sz.y-170); joy.size = Vector2(140,140)
	prompt.position = Vector2(sz.x-248,sz.y-102); prompt.size = Vector2(236,82); prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.position = Vector2(12,sz.y-264) if portrait else Vector2(174,sz.y-100)
	n.size = Vector2(sz.x-24,82) if portrait else Vector2(maxf(160,sz.x-438),88)
	if sink:
		var sink_top := 200.0 if portrait else 94.0
		sink.position = Vector2(12,sink_top); sink.size = Vector2(sz.x-24,sz.y-sink_top-12)
		if grill: grill.position = sink.position; grill.size = sink.size
	notice.size = n.size-Vector2(24,12)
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
func confirm_action() -> void:
	if pending == "reset" or pending == "bed" or loop.state.phase == "evening": super.confirm_action(); return
	if pending.is_empty(): return
	if pending == "wash" and loop.reason("wash").is_empty(): pending = ""; open_sink(); return
	if pending == "grill" and loop.reason("grill").is_empty(): pending = ""; open_grill(); return
	var id := pending; pending = ""
	if loop.choose(id): sync_zone(); nearest = ""; last_nearest = ""; checkpoint(); status = loop.state.last
	refresh()
func update_card() -> void:
	super.update_card()
	if pending == "wash" and loop.reason("wash").is_empty():
		var done: int = loop.wash_racked
		card_body.text = "45 min   |   $0\nScrub, rinse and rack %d plates.\n%s" % [Sink.PLATES,"%d racked. Pick up where you left off." % done if done else "Drag, or tap the big button."]
		confirm.text = "Keep washing" if done else "Start washing"
	if pending == "grill" and loop.reason("grill").is_empty():
		var up: int = loop.grill_plated
		card_body.text = "60 min   |   $0\nGrill %d patties: place, flip at the gold band, plate.\n%s" % [Grill.PATTIES,"%d plated. Pick up where you left off." % up if up else "Drag and tap, or tap the big button."]
		confirm.text = "Keep grilling" if up else "Fire the grill"
	if pending == "close": card_body.text = "8 station records  |  Grade A\n+$72 pay  |  -20 energy\nClock out once. No meal refill in this fixture."; confirm.text = "Collect pay"
func open_sink() -> void:
	if sink_open or loop.state.phase != "wash" or loop.state.finished: return
	sink_open = true; stick = Vector2.ZERO; stick_id = -1; player.velocity = Vector3.ZERO
	actor.turn_to(PI/2) # Face the sink basin (west of the spot).
	sink.set_accessibility(large_text,high_contrast); sink.begin(loop.wash_racked)
	status = ""; refresh()
func sink_progress(racked: int) -> void:
	if sink_open and loop.record_wash_progress(racked): checkpoint(); status = sink.hint.text
func sink_finished() -> void:
	# The one place the wash reward is applied; phase/choose guards make a repeat a no-op.
	if not sink_open: return
	sink_open = false; sink.close()
	if loop.choose("wash"): nearest = ""; last_nearest = ""; checkpoint(); status = loop.state.last
	refresh()
func sink_cancelled() -> void:
	if not sink_open: return
	sink_open = false; checkpoint(); status = "Dishes can wait. They will. (%d of %d racked)" % [loop.wash_racked,Sink.PLATES]
	refresh()
func open_grill() -> void:
	if grill_open or sink_open or loop.state.phase != "grill" or loop.state.finished: return
	grill_open = true; stick = Vector2.ZERO; stick_id = -1; player.velocity = Vector3.ZERO
	actor.turn_to(0.0) # Face the grill (north of the spot).
	grill.set_accessibility(large_text,high_contrast); grill.begin(loop.grill_plated)
	status = ""; refresh()
func grill_progress(done: int) -> void:
	if grill_open and loop.record_grill_progress(done): checkpoint(); status = grill.hint.text
func grill_finished() -> void:
	# The one place the grill reward is applied; phase/choose guards make a repeat a no-op.
	if not grill_open: return
	grill_open = false; grill.close()
	if loop.choose("grill"): nearest = ""; last_nearest = ""; checkpoint(); status = loop.state.last
	refresh()
func grill_cancelled() -> void:
	if not grill_open: return
	grill_open = false; checkpoint(); status = "Grill can wait. The ticket can't, but fine. (%d of %d plated)" % [loop.grill_plated,Grill.PATTIES]
	refresh()
func reset_preview() -> void:
	if sink_open: sink_open = false; sink.close()
	if grill_open: grill_open = false; grill.close()
	super.reset_preview(); sync_zone(); player.position = WAKE; status = "7 AM. Get ready first."; refresh()
func refresh() -> void:
	if nearest != "" and not active_spots().has(nearest): nearest = ""
	super.refresh()
	if pause_sheet:
		pause_button.visible = not loop.state.finished and pending.is_empty() and not paused_preview
		pause_sheet.visible = paused_preview
		if paused_preview or sink_open or grill_open:
			for control in [joy,prompt,save_button,reset_button,card,hud.get_node("NoticePanel")]: control.hide()
			if sink_open or grill_open: marker.hide(); spot_label.hide()
		# The world marker stays clear of the HUD; its matching prompt is always readable.
		if in_kitchen or portrait: spot_label.visible = false
		layout_hud.call_deferred()
	if not hud or loop.state.phase in ["evening","morning"]: return
	var clock: int = loop.state.day_clock
	var hour: int = int(clock/60)%12
	if hour == 0: hour = 12
	var when := "%d:%02d %s" % [hour,clock%60,"AM" if clock<720 else "PM"]
	top.text = "%s   $%d   Energy %d   Rapport %d" % [when,loop.state.cash,loop.state.energy,loop.state.relationship]
	if notice: notice.text = "%s • %s" % [DAY_SPOTS[loop.state.phase][0],status if status != "" else loop.state.last]
	if portrait: top.text = "%s   $%d\nEnergy %d   Rapport %d" % [when,loop.state.cash,loop.state.energy,loop.state.relationship]
