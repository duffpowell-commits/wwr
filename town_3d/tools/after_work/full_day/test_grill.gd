extends SceneTree
## Grill minigame: real injected touches (InputEventScreenTouch/Drag) through the GUI for completion,
## deliberate misses (early flip, early plate, off-grill drop, burn), cancel, pause, background,
## cold resume, rotation and layout. Optional user arg: capture directory (rendered runs only).
var fails := 0
var s: Node3D
var out := ""
func _initialize() -> void: call_deferred("run")
func check(msg: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ")+msg)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func rendered() -> bool: return DisplayServer.get_name() != "headless"
func snap(name: String) -> void:
	if out == "" or not rendered(): return
	await frames(3); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
func to_screen(local: Vector2) -> Vector2: return root.get_final_transform() * (s.grill.get_global_transform() * local)
func touch(at: Vector2, down: bool, index := 2) -> void:
	var e := InputEventScreenTouch.new(); e.index = index; e.pressed = down; e.position = to_screen(at); Input.parse_input_event(e); Input.flush_buffered_events()
func drag_to(at: Vector2, index := 2) -> void:
	var e := InputEventScreenDrag.new(); e.index = index; e.position = to_screen(at); Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func tap(b: Button) -> void:
	var point := root.get_final_transform()*b.get_global_rect().get_center()
	for down in [true,false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = point; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
## Finger on the patty and up again without moving: the direct flip gesture.
func tap_patty() -> void:
	var p: Vector2 = s.grill.patty_pos; touch(p,true); await frames(2); touch(p,false); await frames(2)
## Pick the patty up and carry it at a human pace (about 22 px per frame).
func carry(to: Vector2) -> void:
	var g = s.grill; var p: Vector2 = g.patty_pos
	touch(p,true); await process_frame
	var n := maxi(1,int(p.distance_to(to)/22.0))
	for i in n: await drag_to(p.lerp(to,float(i+1)/n))
	touch(to,false); await frames(3)
## Wait on the cooking meter. Engine.time_scale only shortens the test's idle waits.
func wait_cook(at_least: float, fast := true) -> void:
	Engine.time_scale = 4.0 if fast else 1.0
	var until := Time.get_ticks_msec() + 15000
	while s.grill.cook < at_least and s.grill.on_grill() and Time.get_ticks_msec() < until: await process_frame
	Engine.time_scale = 1.0
## Let the patty glide to its spot (headless frames can be very short).
func settle() -> void:
	var until := Time.get_ticks_msec() + 1500
	while s.grill.patty_pos.distance_to(s.grill.patty_goal) > 1.0 and Time.get_ticks_msec() < until: await process_frame
func open_at_grill() -> void:
	s.player.position = s.DAY_SPOTS.grill[1]; await physics_frame; await physics_frame
	s.nearest = s.nearest_spot(); s.refresh(); await frames(2)
	check("grill prompt visible",s.prompt.visible and s.prompt.text == "Use Grill")
	await tap(s.prompt); check("one tap on Use opens the grill",s.grill_open and s.pending.is_empty() and not s.card.visible); await frames(3)
	while s.station_shield > 0.0: await physics_frame
func new_scene() -> void:
	var p: PackedScene = load("res://day_scene.tscn"); s = p.instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	for i in 60:
		if s.active: break
		await physics_frame
	await frames(3)
func layout_checks(tag: String) -> void:
	if not rendered(): return
	var area := Rect2(Vector2.ZERO,s.hud.size); var g = s.grill
	check(tag+" grill inside viewport",area.encloses(g.get_rect()))
	check(tag+" grill clear of top bar and pause",not g.get_rect().intersects(s.hud.get_node("Bar").get_rect()) and not g.get_rect().intersects(s.pause_button.get_rect()))
	for b in [g.tap_button,g.cancel_button]:
		var physical := root.get_final_transform().basis_xform(b.size)
		check(tag+" touch size "+b.text,physical.x >= 44 and physical.y >= 44 and Rect2(Vector2.ZERO,g.size).encloses(b.get_rect()))
	check(tag+" buttons separate",not g.tap_button.get_rect().intersects(g.cancel_button.get_rect()))
	var play := Rect2(Vector2.ZERO,g.size)
	check(tag+" meter, tray, grate and plate in view",play.encloses(g.meter) and play.encloses(g.tray) and play.encloses(g.grate) and play.encloses(g.plate) and g.radius >= 26)
	check(tag+" stations don't overlap",not g.grate.intersects(g.tray) and not g.grate.intersects(g.plate) and not g.tray.intersects(g.plate) and not g.meter.intersects(g.grate))
	check(tag+" play area clear of buttons",g.grate.end.y < g.tap_button.position.y and g.plate.end.y < g.tap_button.position.y and g.tray.end.y < g.tap_button.position.y and g.meter.position.y > g.cancel_button.get_rect().end.y - 30)
	var patty_px := root.get_final_transform().basis_xform(Vector2(g.radius*2,g.radius*2))
	check(tag+" patty is a thumb-sized target",patty_px.x >= 44)
	check(tag+" meter readable",root.get_final_transform().basis_xform(g.meter.size).y >= 30)
func saved_plated() -> int:
	var f := FileAccess.open("user://full_day_preview_test.json",FileAccess.READ)
	if f == null: return -1
	var data = JSON.parse_string(f.get_as_text())
	return int(data.get("grill_plated",0)) if data is Dictionary else -1
func run() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else ""
	if out != "": DirAccess.make_dir_recursive_absolute(out)
	await new_scene(); s.reset_preview(); await frames(2)
	for id in ["ready","travel","prep","wash"]: s.loop.choose(id)
	s.sync_zone(); s.checkpoint(); s.refresh(); await frames(3)
	var before: Dictionary = s.loop.state.duplicate(true); var history_before: Array = s.loop.history.duplicate()
	check("grill is next after the dish pit",s.loop.state.phase == "grill" and s.loop.state.stations.size() == 2 and s.loop.history.count("wash") == 1)
	await open_at_grill()
	check("confirm opens the grill, not the reward",s.grill_open and s.grill.visible and s.loop.state == before and s.loop.history == history_before)
	check("movement and joystick hidden while grilling",not s.joy.visible and not s.prompt.visible and not s.card.visible and s.pause_button.visible)
	check("dish pit stays closed",not s.sink_open and not s.sink.visible)
	await layout_checks("open"); await snap("grill-01-open")
	var g = s.grill
	# Deliberate miss 1: drop the raw patty beside the grate. Nothing cooks.
	await carry(g.tray.get_center() + Vector2(0,-g.tray.size.y*.45))
	check("dropping off the grill doesn't place",g.stage == g.Stage.TRAY and g.cook == 0.0)
	await frames(10)
	await carry(g.grill_spot())
	check("drag onto the grate places the patty",g.stage == g.Stage.SIDE1 and g.on_grill())
	await frames(20)
	check("meter climbs while it cooks",g.cook > 0.0 and g.cook < g.BAND.x)
	await snap("grill-02-side1")
	# Deliberate miss 2: flip before the gold band.
	var misses: int = g.misses
	await tap_patty()
	check("early flip is a miss, patty stays on side 1",g.stage == g.Stage.SIDE1 and g.misses == misses + 1 and g.shake > 0.0 and g.hint.text == g.EARLY[0])
	check("an early tap on the patty itself is never queued (direct play keeps its timing)",not g.queued and g.tap_button.text == g.TAP_TEXT[1] and g.cook < g.BAND.x)
	await wait_cook(g.BAND.x + .03)
	check("gold band reached",g.in_band() and g.stage == g.Stage.SIDE1)
	await snap("grill-03-band")
	await tap_patty()
	check("tapping in the band flips",g.stage == g.Stage.SIDE2 and g.cook < .1 and g.sear >= g.BAND.x and g.sear < g.BAND.y)
	# Deliberate miss 3: plate too early.
	await carry(g.plate.get_center())
	check("early plate is a miss and goes back on the grate",g.stage == g.Stage.SIDE2 and g.plated == 0 and g.misses == misses + 2)
	await settle()
	check("patty returns to the grate",g.patty_pos.distance_to(g.grill_spot()) < g.radius)
	await wait_cook(g.BAND.x + .05)
	await snap("grill-04-side2")
	await carry(g.plate.get_center())
	check("drag to the plate in the band plates patty 1",g.plated == 1 and g.stage == g.Stage.TRAY and s.loop.grill_plated == 1 and s.loop.state.phase == "grill")
	check("patty progress saved, no reward yet",s.loop.state == before and saved_plated() == 1)
	await snap("grill-05-plated")
	# Deliberate miss 4: let patty 2 burn. It's tossed and a fresh one waits; nothing else changes.
	await tap(g.tap_button)
	check("accessible tap places",g.stage == g.Stage.SIDE1)
	var burns: int = g.burns
	Engine.time_scale = 4.0
	var until := Time.get_ticks_msec() + 15000
	while g.burns == burns and Time.get_ticks_msec() < until: await process_frame
	Engine.time_scale = 1.0
	check("ignored patty burns and is tossed",g.burns == burns + 1 and g.stage == g.Stage.TRAY and g.plated == 1 and s.loop.grill_plated == 1 and s.loop.state == before)
	# Joystick corner touches must not move Duff while the grill is open.
	var held: Vector3 = s.player.position
	var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = true; e.position = root.get_final_transform()*Vector2(80,s.hud.size.y-80); Input.parse_input_event(e); Input.flush_buffered_events()
	var d := InputEventScreenDrag.new(); d.index = 1; d.position = e.position + Vector2(60,0); Input.parse_input_event(d); Input.flush_buffered_events()
	for i in 10: await physics_frame
	e.pressed = false; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
	check("joystick ignored during grill",s.player.position.distance_to(held) < .01 and s.stick_id == -1 and s.grill_open)
	# The big forgiving button spans the bottom (as in the dish pit); a resting thumb may only press it.
	check("thumb in the joystick corner at most places the patty",g.stage in [g.Stage.TRAY,g.Stage.SIDE1] and g.plated == 1 and s.loop.state == before)
	if g.stage == g.Stage.TRAY: await tap(g.tap_button)
	await frames(10)
	# Cancel mid-patty: no reward, nothing changes in the day.
	await tap(g.cancel_button)
	var cook_at_cancel: float = g.cook
	check("cancel closes the grill",not s.grill_open and not g.visible and s.joy.visible)
	check("cancel keeps the task and the day unchanged",s.loop.state == before and s.loop.history == history_before and s.loop.grill_plated == 1)
	g.finished.emit(); await frames(1)
	check("stray finish after cancel is ignored",s.loop.state.phase == "grill" and s.loop.state == before)
	await frames(30)
	check("closed grill doesn't keep cooking",is_equal_approx(g.cook,cook_at_cancel))
	await open_at_grill()
	check("reopen keeps the patty on the grate",s.grill_open and g.plated == 1 and g.stage == g.Stage.SIDE1 and g.cook >= cook_at_cancel and g.cook < cook_at_cancel + .05)
	# Pause: frozen and hidden; input ignored; resume keeps progress.
	await tap(s.pause_button)
	var mid: float = g.cook
	check("pause hides and freezes the grill",s.paused_preview and not g.visible and g.frozen and s.pause_sheet.visible)
	for ev in [InputEventScreenTouch.new(),InputEventScreenDrag.new()]:
		ev.index = 2; ev.position = g.patty_pos
		if ev is InputEventScreenTouch: ev.pressed = true
		g._gui_input(ev)
	g.tap(); await frames(20)
	check("paused grill ignores gestures, taps and the clock",is_equal_approx(g.cook,mid) and g.pointer == -99 and not g.queued and g.stage == g.Stage.SIDE1)
	await tap(s.large_button); await tap(s.contrast_button); await frames(3)
	check("accessibility reaches the grill",g.large and g.contrast)
	await tap(s.pause_resume); await frames(3)
	check("resume restores the same patty",not s.paused_preview and g.visible and not g.frozen and g.plated == 1 and g.stage == g.Stage.SIDE1)
	await layout_checks("large-contrast"); await snap("grill-06-large-contrast")
	await tap(s.pause_button); await tap(s.large_button); await tap(s.contrast_button); await tap(s.pause_resume); await frames(2)
	# Background, then a cold restart: plated patty kept, the one in play redone, no reward.
	s.notification(Node.NOTIFICATION_APPLICATION_PAUSED); await frames(3)
	check("background pauses and checkpoints the grill",s.paused_preview and not g.visible and g.frozen and saved_plated() == 1)
	s.notification(Node.NOTIFICATION_APPLICATION_RESUMED); await frames(3)
	check("foreground stays paused",s.paused_preview and s.loop.state == before)
	var pos: Vector3 = s.player.position
	s.queue_free(); await frames(2); await new_scene()
	check("cold resume reopens the grill where it left off: grill still pending, one patty plated",s.loop.state == before and s.loop.grill_plated == 1 and s.grill_open and s.player.position.distance_to(pos) < .12)
	while s.station_shield > 0.0: await physics_frame # the reopened station shields its opening tap too
	g = s.grill
	check("cold resume starts a fresh patty on the tray",s.grill_open and g.plated == 1 and g.stage == g.Stage.TRAY and g.cook == 0.0)
	# A system-cancelled touch (gesture nav, incoming call) over the grate is not a drop.
	var cp: Vector2 = g.patty_pos
	touch(cp,true); await process_frame
	for i in 6: await drag_to(cp.lerp(g.grill_spot(),float(i+1)/6))
	check("patty picked up before the cancel",g.holding and g.pointer == 2)
	var ce := InputEventScreenTouch.new(); ce.index = 2; ce.pressed = false; ce.canceled = true; ce.position = to_screen(g.grill_spot()); Input.parse_input_event(ce); Input.flush_buffered_events(); await frames(2)
	check("cancelled touch doesn't place the patty",g.stage == g.Stage.TRAY and g.pointer == -99 and not g.holding)
	# Rotate mid-patty (rendered only): layout re-seats, progress survives.
	await tap(g.tap_button); await frames(5)
	# One long frame (rotation hitch, GC pause) can't jump the meter past the band.
	var before_hitch: float = g.cook
	check("cooking before the hitch",g.stage == g.Stage.SIDE1 and not g.frozen and g.visible)
	g._process(5.0)
	check("a long frame can't skip the band",g.stage == g.Stage.SIDE1 and g.cook > before_hitch and g.cook - before_hitch <= .011)
	if rendered():
		var old := root.size
		root.size = Vector2i(old.y,old.x); DisplayServer.window_set_size(root.size); await frames(8)
		check("rotation keeps the grill open on patty 2",s.grill_open and g.plated == 1 and g.stage == g.Stage.SIDE1 and g.patty_pos.distance_to(g.grill_spot()) < 1.0)
		await layout_checks("rotated"); await snap("grill-07-rotated")
		root.size = old; DisplayServer.window_set_size(old); await frames(8)
	# Patty 2 by the forgiving tap alternative only: early taps are held for the band.
	var clock_before: int = s.loop.state.day_clock
	var taps := 0
	await tap(g.tap_button); taps += 1
	check("early accessible flip is held, not missed",g.queued and g.stage == g.Stage.SIDE1 and g.tap_button.text == g.QUEUED_TEXT[1])
	Engine.time_scale = 4.0
	until = Time.get_ticks_msec() + 15000
	while g.stage == g.Stage.SIDE1 and Time.get_ticks_msec() < until: await process_frame
	Engine.time_scale = 1.0
	check("held flip fires at the gold band",g.stage == g.Stage.SIDE2 and not g.queued and g.sear >= g.BAND.x and g.sear < g.BAND.x + .05)
	await tap(g.tap_button); taps += 1
	Engine.time_scale = 4.0
	until = Time.get_ticks_msec() + 15000
	while s.loop.history.count("grill") == 0 and Time.get_ticks_msec() < until: await process_frame
	Engine.time_scale = 1.0
	check("reward lands at once and ORDER UP stays up a beat",s.loop.state.phase == "fryer" and s.grill_open and g.visible and g.title.text == "ORDER UP")
	# App backgrounded during the hold (Android focus loss, not the pause button): the reward is already
	# saved, the hold freezes, and ORDER UP is back after resume.
	s.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var bg_until := Time.get_ticks_msec() + 1600
	while Time.get_ticks_msec() < bg_until: await physics_frame
	var saved = JSON.parse_string(FileAccess.get_file_as_string("user://full_day_preview_test.json"))
	check("background during the hold freezes it and the reward is saved",s.paused_preview and s.grill_open and s.station_closing == "grill" and saved is Dictionary and saved.history.has("grill"))
	s.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	# The OS bringing the app back is not a tap: the game stays paused and the hold stays frozen until Resume.
	var fg_until := Time.get_ticks_msec() + 1600
	while Time.get_ticks_msec() < fg_until: await physics_frame
	check("foreground without a tap stays paused and keeps the hold",s.paused_preview and s.pause_sheet.visible and s.grill_open and s.station_closing == "grill")
	await tap(s.pause_resume); await frames(3)
	check("back from background shows ORDER UP again",not s.paused_preview and s.grill_open and g.visible and g.title.text == "ORDER UP")
	until = Time.get_ticks_msec() + 5000
	while s.grill_open and Time.get_ticks_msec() < until: await process_frame
	print("GRILL_TAPS patty2=",taps)
	check("patty 2 completes by taps alone",taps <= 3 and not s.grill_open)
	check("finishing completes grill exactly once",not s.grill_open and s.loop.state.phase == "fryer" and s.loop.history.count("grill") == 1)
	check("grill reward unchanged",s.loop.state.day_clock == clock_before + 60 and s.loop.state.stations.size() == 3 and s.loop.state.stations[2].id == "temp" and s.loop.state.cash == before.cash and s.loop.state.energy == before.energy and s.loop.state.relationship == before.relationship)
	var after: Dictionary = s.loop.state.duplicate(true)
	s.grill_finished(); g.finished.emit(); g.tap(); s.open_grill(); await frames(2)
	check("repeat completion is a no-op",s.loop.state == after and not s.grill_open and not s.loop.choose("grill"))
	check("fryer is next",s.active_spots().has("fryer") and s.loop.reason("fryer") == "")
	s.queue_free(); await frames(2); await new_scene()
	check("resume after completion keeps it done",s.loop.state == after and s.loop.grill_plated == 0)
	s.reset_preview(); quit(1 if fails else 0)
