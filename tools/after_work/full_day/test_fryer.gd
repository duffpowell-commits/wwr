extends SceneTree
## Fryer minigame: real injected touches (InputEventScreenTouch/Drag) through the GUI for completion,
## deliberate misses (off-well drop, early lift, plate while dripping, burn), cancel, pause, background,
## cold resume, rotation, a long frame and layout. Optional user arg: capture directory (rendered runs).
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
func to_screen(local: Vector2) -> Vector2: return root.get_final_transform() * (s.fryer.get_global_transform() * local)
func touch(at: Vector2, down: bool, index := 2) -> void:
	var e := InputEventScreenTouch.new(); e.index = index; e.pressed = down; e.position = to_screen(at); Input.parse_input_event(e); Input.flush_buffered_events()
func drag_to(at: Vector2, index := 2) -> void:
	var e := InputEventScreenDrag.new(); e.index = index; e.position = to_screen(at); Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func tap(b: Button) -> void:
	var point := root.get_final_transform()*b.get_global_rect().get_center()
	for down in [true,false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = point; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
## Finger on the basket and up again without moving: the direct lift gesture.
func tap_basket() -> void:
	var p: Vector2 = s.fryer.basket_pos; touch(p,true); await frames(2); touch(p,false); await frames(2)
## Pick the basket up and carry it at a human pace (about 22 px per frame).
func carry(to: Vector2) -> void:
	var f = s.fryer; var p: Vector2 = f.basket_pos
	touch(p,true); await process_frame
	var n := maxi(1,int(p.distance_to(to)/22.0))
	for i in n: await drag_to(p.lerp(to,float(i+1)/n))
	touch(to,false); await frames(3)
## Wait on the fry meter. Engine.time_scale only shortens the test's idle waits.
func wait_cook(at_least: float) -> void:
	Engine.time_scale = 4.0
	var until := Time.get_ticks_msec() + 15000
	while s.fryer.cook < at_least and s.fryer.in_oil() and Time.get_ticks_msec() < until: await process_frame
	Engine.time_scale = 1.0
func wait_drained() -> void:
	Engine.time_scale = 4.0
	var until := Time.get_ticks_msec() + 8000
	while not s.fryer.drained() and Time.get_ticks_msec() < until: await process_frame
	Engine.time_scale = 1.0
## Let the basket glide to its spot (headless frames can be very short).
func settle() -> void:
	var until := Time.get_ticks_msec() + 1500
	while s.fryer.basket_pos.distance_to(s.fryer.basket_goal) > 1.0 and Time.get_ticks_msec() < until: await process_frame
func open_at_fryer() -> void:
	s.player.position = s.DAY_SPOTS.fryer[1]; await physics_frame; await physics_frame
	s.nearest = s.nearest_spot(); s.refresh(); await frames(2)
	check("fryer prompt visible",s.prompt.visible and s.prompt.text == "Use Fryer")
	await tap(s.prompt); check("one tap on Use opens the fryer",s.fryer_open and s.pending.is_empty() and not s.card.visible); await frames(3)
	while s.station_shield > 0.0: await physics_frame
func new_scene() -> void:
	var p: PackedScene = load("res://day_scene.tscn"); s = p.instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	# Bounded by wall time, not a frame count: a loaded machine can take longer to restore the save.
	var until := Time.get_ticks_msec() + 20000
	while not s.active and Time.get_ticks_msec() < until: await physics_frame
	await frames(3)
func layout_checks(tag: String) -> void:
	if not rendered(): return
	var area := Rect2(Vector2.ZERO,s.hud.size); var f = s.fryer
	check(tag+" fryer inside viewport",area.encloses(f.get_rect()))
	check(tag+" fryer clear of top bar and pause",not f.get_rect().intersects(s.hud.get_node("Bar").get_rect()) and not f.get_rect().intersects(s.pause_button.get_rect()))
	for b in [f.tap_button,f.cancel_button]:
		var physical := root.get_final_transform().basis_xform(b.size)
		check(tag+" touch size "+b.text,physical.x >= 44 and physical.y >= 44 and Rect2(Vector2.ZERO,f.size).encloses(b.get_rect()))
	check(tag+" buttons separate",not f.tap_button.get_rect().intersects(f.cancel_button.get_rect()))
	var play := Rect2(Vector2.ZERO,f.size)
	check(tag+" meter, rack, well and plate in view",play.encloses(f.meter) and play.encloses(f.rack) and play.encloses(f.well) and play.encloses(f.plate) and f.radius >= 26)
	check(tag+" stations don't overlap",not f.well.intersects(f.rack) and not f.well.intersects(f.plate) and not f.rack.intersects(f.plate) and not f.meter.intersects(f.well))
	check(tag+" play area clear of buttons",f.well.end.y < f.tap_button.position.y and f.plate.end.y < f.tap_button.position.y and f.rack.end.y < f.tap_button.position.y and f.meter.position.y > f.cancel_button.get_rect().end.y - 30)
	check(tag+" basket fits the rack and the well",f.rack.grow(2).encloses(f.basket_rect_for(f.rack_spot(),false)) and f.well.grow(2).encloses(f.basket_rect_for(f.fry_spot(),true)) and f.well.grow(2).encloses(f.basket_rect_for(f.drain_spot(),true)))
	var basket_px := root.get_final_transform().basis_xform(f.basket_size_for(false))
	check(tag+" basket is a thumb-sized target",basket_px.x >= 44 and basket_px.y >= 44)
	check(tag+" meter readable",root.get_final_transform().basis_xform(f.meter.size).y >= 30)
func saved_plated() -> int:
	var file := FileAccess.open("user://full_day_preview_test.json",FileAccess.READ)
	if file == null: return -1
	var data = JSON.parse_string(file.get_as_text())
	return int(data.get("fryer_plated",0)) if data is Dictionary else -1
func run() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else ""
	if out != "": DirAccess.make_dir_recursive_absolute(out)
	await new_scene(); s.reset_preview(); await frames(2)
	for id in ["ready","travel","prep","wash","grill"]: s.loop.choose(id)
	s.sync_zone(); s.checkpoint(); s.refresh(); await frames(3)
	var before: Dictionary = s.loop.state.duplicate(true); var history_before: Array = s.loop.history.duplicate()
	check("fryer is next after the grill",s.loop.state.phase == "fryer" and s.loop.state.stations.size() == 3 and s.loop.history.count("grill") == 1)
	await open_at_fryer()
	check("confirm opens the fryer, not the reward",s.fryer_open and s.fryer.visible and s.loop.state == before and s.loop.history == history_before)
	check("movement and joystick hidden while frying",not s.joy.visible and not s.prompt.visible and not s.card.visible and s.pause_button.visible)
	check("dish pit and grill stay closed",not s.sink_open and not s.sink.visible and not s.grill_open and not s.grill.visible)
	await layout_checks("open"); await snap("fryer-01-open")
	var f = s.fryer
	# Deliberate miss 1: drop the basket beside the well. Nothing fries.
	await carry(f.rack.get_center() + Vector2(0,-f.rack.size.y*.3))
	check("dropping off the well doesn't lower",f.stage == f.Stage.RACK and f.cook == 0.0)
	await frames(10)
	await carry(f.fry_spot())
	check("drag into the oil lowers the basket",f.stage == f.Stage.FRY and f.in_oil())
	await frames(20)
	check("meter climbs while it fries",f.cook > 0.0 and f.cook < f.BAND.x)
	await snap("fryer-02-frying")
	# A drag while frying can't pull the basket out: it stays hooked in the oil.
	var hooked: Vector2 = f.basket_pos
	touch(hooked,true); await process_frame
	for i in 6: await drag_to(hooked + Vector2(0,-12.0*(i+1)))
	touch(hooked + Vector2(0,-72),false); await frames(2)
	check("a drag doesn't yank the basket out of the oil",f.stage == f.Stage.FRY and f.basket_goal.distance_to(f.fry_spot()) < 1.0)
	# Deliberate miss 2: lift before the gold band.
	var misses: int = f.misses
	await settle(); await tap_basket()
	check("early lift is a miss, basket stays in the oil",f.stage == f.Stage.FRY and f.misses == misses + 1 and f.shake > 0.0 and f.hint.text == f.EARLY[0])
	check("an early tap on the basket itself is never queued (direct play keeps its timing)",not f.queued and f.tap_button.text == f.TAP_TEXT[1] and f.cook < f.BAND.x)
	await wait_cook(f.BAND.x + .03)
	check("gold band reached",f.in_band() and f.stage == f.Stage.FRY)
	await snap("fryer-03-band")
	await tap_basket()
	check("tapping in the band lifts to drain",f.stage == f.Stage.DRAIN and f.fried >= f.BAND.x and f.fried < f.BAND.y and f.drain < .5)
	await snap("fryer-04-draining")
	# Deliberate miss 3: plate while it still drips.
	await carry(f.plate.get_center())
	check("plating while dripping is a miss and goes back over the oil",f.stage == f.Stage.DRAIN and f.plated == 0 and f.misses == misses + 2 and f.hint.text == f.EARLY[1])
	await settle()
	check("basket returns over the oil",f.basket_pos.distance_to(f.drain_spot()) < f.radius)
	await wait_drained()
	check("fries drain",f.drained() and f.stage == f.Stage.DRAIN)
	await carry(f.plate.get_center())
	check("drag to the plate once drained plates basket 1",f.plated == 1 and f.stage == f.Stage.RACK and s.loop.fryer_plated == 1 and s.loop.state.phase == "fryer")
	check("basket progress saved, no reward yet",s.loop.state == before and saved_plated() == 1)
	await snap("fryer-05-plated")
	# Deliberate miss 4: forget basket 2 in the oil. It burns and is dumped; a fresh one waits.
	await tap(f.tap_button)
	check("accessible tap lowers",f.stage == f.Stage.FRY)
	var burns: int = f.burns
	Engine.time_scale = 4.0
	var until := Time.get_ticks_msec() + 15000
	while f.burns == burns and Time.get_ticks_msec() < until: await process_frame
	Engine.time_scale = 1.0
	check("forgotten basket burns and is dumped",f.burns == burns + 1 and f.stage == f.Stage.RACK and f.plated == 1 and s.loop.fryer_plated == 1 and s.loop.state == before)
	# Joystick corner touches must not move Duff while the fryer is open.
	var held: Vector3 = s.player.position
	var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = true; e.position = root.get_final_transform()*Vector2(80,s.hud.size.y-80); Input.parse_input_event(e); Input.flush_buffered_events()
	var d := InputEventScreenDrag.new(); d.index = 1; d.position = e.position + Vector2(60,0); Input.parse_input_event(d); Input.flush_buffered_events()
	for i in 10: await physics_frame
	e.pressed = false; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
	check("joystick ignored during fryer",s.player.position.distance_to(held) < .01 and s.stick_id == -1 and s.fryer_open)
	check("thumb in the joystick corner at most lowers the basket",f.stage in [f.Stage.RACK,f.Stage.FRY] and f.plated == 1 and s.loop.state == before)
	if f.stage == f.Stage.RACK: await tap(f.tap_button)
	await frames(10)
	# Cancel mid-basket: no reward, nothing changes in the day.
	await tap(f.cancel_button)
	var cook_at_cancel: float = f.cook
	check("cancel closes the fryer",not s.fryer_open and not f.visible and s.joy.visible)
	check("cancel keeps the task and the day unchanged",s.loop.state == before and s.loop.history == history_before and s.loop.fryer_plated == 1)
	f.finished.emit(); await frames(1)
	check("stray finish after cancel is ignored",s.loop.state.phase == "fryer" and s.loop.state == before)
	await frames(30)
	check("closed fryer doesn't keep frying",is_equal_approx(f.cook,cook_at_cancel))
	await open_at_fryer()
	check("reopen keeps the basket in the oil",s.fryer_open and f.plated == 1 and f.stage == f.Stage.FRY and f.cook >= cook_at_cancel and f.cook < cook_at_cancel + .05)
	# Pause: frozen and hidden; input ignored; resume keeps progress.
	await tap(s.pause_button)
	var mid: float = f.cook
	check("pause hides and freezes the fryer",s.paused_preview and not f.visible and f.frozen and s.pause_sheet.visible)
	for ev in [InputEventScreenTouch.new(),InputEventScreenDrag.new()]:
		ev.index = 2; ev.position = f.basket_pos
		if ev is InputEventScreenTouch: ev.pressed = true
		f._gui_input(ev)
	f.tap(); await frames(20)
	check("paused fryer ignores gestures, taps and the clock",is_equal_approx(f.cook,mid) and f.pointer == -99 and not f.queued and f.stage == f.Stage.FRY)
	await tap(s.large_button); await tap(s.contrast_button); await frames(3)
	check("accessibility reaches the fryer",f.large and f.contrast)
	await tap(s.pause_resume); await frames(3)
	check("resume restores the same basket",not s.paused_preview and f.visible and not f.frozen and f.plated == 1 and f.stage == f.Stage.FRY)
	await layout_checks("large-contrast"); await snap("fryer-06-large-contrast")
	await tap(s.pause_button); await tap(s.large_button); await tap(s.contrast_button); await tap(s.pause_resume); await frames(2)
	# Background, then a cold restart: plated basket kept, the one in play redone, no reward.
	s.notification(Node.NOTIFICATION_APPLICATION_PAUSED); await frames(3)
	check("background pauses and checkpoints the fryer",s.paused_preview and not f.visible and f.frozen and saved_plated() == 1)
	s.notification(Node.NOTIFICATION_APPLICATION_RESUMED); await frames(3)
	check("foreground stays paused",s.paused_preview and s.loop.state == before)
	var pos: Vector3 = s.player.position
	var m_before: int = s.fryer.misses; var b_before: int = s.fryer.burns
	s.fryer.misses = m_before + 3; s.fryer.burns = b_before + 1; await physics_frame; await physics_frame # mistakes are saved the moment they happen
	s.queue_free(); await frames(2); await new_scene()
	check("cold resume reopens the fryer where it left off: fryer still pending, one basket plated",s.loop.state == before and s.loop.fryer_plated == 1 and s.fryer_open and s.player.position.distance_to(pos) < .12)
	while s.station_shield > 0.0: await physics_frame # the reopened station shields its opening tap too
	check("a cold reload keeps the fryer slips and burns",s.fryer.misses == m_before + 3 and s.fryer.burns == b_before + 1)
	check("the reopened station says what was kept and what was lost (%s)" % s.fryer.hint.text,s.fryer.hint.text.begins_with("Picked up where you left off (") and "so far" in s.fryer.hint.text and s.LOST_ON_RELOAD["fryer"] in s.fryer.hint.text)
	s.fryer.misses = m_before; s.fryer.burns = b_before; await physics_frame; await physics_frame
	f = s.fryer
	check("cold resume starts a fresh basket on the rack",s.fryer_open and f.plated == 1 and f.stage == f.Stage.RACK and f.cook == 0.0)
	# A system-cancelled touch (gesture nav, incoming call) over the oil is not a drop.
	var cp: Vector2 = f.basket_pos
	touch(cp,true); await process_frame
	for i in 6: await drag_to(cp.lerp(f.fry_spot(),float(i+1)/6))
	check("basket picked up before the cancel",f.holding and f.pointer == 2)
	var ce := InputEventScreenTouch.new(); ce.index = 2; ce.pressed = false; ce.canceled = true; ce.position = to_screen(f.fry_spot()); Input.parse_input_event(ce); Input.flush_buffered_events(); await frames(2)
	check("cancelled touch doesn't lower the basket",f.stage == f.Stage.RACK and f.pointer == -99 and not f.holding)
	await tap(f.tap_button); await frames(5)
	# One long frame (rotation hitch, GC pause) can't jump the meter past the band.
	var before_hitch: float = f.cook
	check("frying before the hitch",f.stage == f.Stage.FRY and not f.frozen and f.visible)
	f._process(5.0)
	check("a long frame can't skip the band",f.stage == f.Stage.FRY and f.cook > before_hitch and f.cook - before_hitch <= .013)
	# Rotate mid-basket (rendered only): layout re-seats, progress survives.
	if rendered():
		var old := root.size
		root.size = Vector2i(old.y,old.x); DisplayServer.window_set_size(root.size); await frames(8)
		check("rotation keeps the fryer open on basket 2",s.fryer_open and f.plated == 1 and f.stage == f.Stage.FRY and f.basket_pos.distance_to(f.fry_spot()) < 1.0)
		await layout_checks("rotated"); await snap("fryer-07-rotated")
		root.size = old; DisplayServer.window_set_size(old); await frames(8)
	# Basket 2 by the forgiving tap alternative only: early taps are held until allowed.
	var clock_before: int = s.loop.state.day_clock
	var taps := 0
	await tap(f.tap_button); taps += 1
	check("early accessible lift is held, not missed",f.queued and f.stage == f.Stage.FRY and f.tap_button.text == f.QUEUED_TEXT[1])
	Engine.time_scale = 4.0
	until = Time.get_ticks_msec() + 15000
	while f.stage == f.Stage.FRY and Time.get_ticks_msec() < until: await process_frame
	Engine.time_scale = 1.0
	check("held lift fires at the gold band",f.stage == f.Stage.DRAIN and not f.queued and f.fried >= f.BAND.x and f.fried < f.BAND.x + .05)
	await tap(f.tap_button); taps += 1
	check("early accessible plate is held while it drips",f.queued and f.stage == f.Stage.DRAIN and f.tap_button.text == f.QUEUED_TEXT[2])
	Engine.time_scale = 4.0
	until = Time.get_ticks_msec() + 15000
	while s.loop.history.count("fryer") == 0 and Time.get_ticks_msec() < until: await process_frame
	Engine.time_scale = 1.0
	check("reward lands at once and FRIES UP stays up a beat",s.loop.state.phase == "salad" and s.fryer_open and f.visible and f.title.text == "FRIES UP")
	# Pausing during the hold freezes it: the done card is still there after resume, then closes on its own.
	await tap(s.pause_button)
	var paused_until := Time.get_ticks_msec() + 1600
	while Time.get_ticks_msec() < paused_until: await physics_frame
	check("pause during the hold keeps the station for after resume",s.paused_preview and s.fryer_open and s.station_closing == "fryer")
	await tap(s.pause_resume); await frames(3)
	check("resume shows FRIES UP again",not s.paused_preview and s.fryer_open and f.visible and f.title.text == "FRIES UP")
	until = Time.get_ticks_msec() + 5000
	while s.fryer_open and Time.get_ticks_msec() < until: await process_frame
	print("FRYER_TAPS basket2=",taps)
	check("basket 2 completes by taps alone",taps <= 3 and not s.fryer_open)
	check("finishing completes fryer exactly once",not s.fryer_open and s.loop.state.phase == "salad" and s.loop.history.count("fryer") == 1)
	check("fryer reward unchanged",s.loop.state.day_clock == clock_before + 60 and s.loop.state.stations.size() == 5 and s.loop.state.stations[3].id == "pickles" and s.loop.state.stations[4].id == "fryer" and s.loop.state.cash == before.cash and s.loop.state.energy == before.energy and s.loop.state.relationship == before.relationship)
	var after: Dictionary = s.loop.state.duplicate(true)
	s.fryer_finished(); f.finished.emit(); f.tap(); s.open_fryer(); await frames(2)
	check("repeat completion is a no-op",s.loop.state == after and not s.fryer_open and not s.loop.choose("fryer"))
	check("salad is next",s.active_spots().has("salad") and s.loop.reason("salad") == "")
	s.queue_free(); await frames(2); await new_scene()
	check("resume after completion keeps it done",s.loop.state == after and s.loop.fryer_plated == 0)
	s.reset_preview(); quit(1 if fails else 0)
