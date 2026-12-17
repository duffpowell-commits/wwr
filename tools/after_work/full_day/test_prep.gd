extends SceneTree
## Prep minigame: real injected touches (InputEventScreenTouch/Drag) through the GUI. Drag-swap, tap-to-swap,
## cancelled touch, the one-tap fix button, shelf completion, cancel, pause, background, cold resume,
## rotation, a long frame, layout, once-only completion. Optional user arg: capture directory (rendered).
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
func to_screen(local: Vector2) -> Vector2: return root.get_final_transform() * (s.prep.get_global_transform() * local)
func touch(at: Vector2, down: bool, index := 2) -> void:
	var e := InputEventScreenTouch.new(); e.index = index; e.pressed = down; e.position = to_screen(at); Input.parse_input_event(e); Input.flush_buffered_events()
func drag_to(at: Vector2, index := 2) -> void:
	var e := InputEventScreenDrag.new(); e.index = index; e.position = to_screen(at); Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func tap(b: Button) -> void:
	var point := root.get_final_transform()*b.get_global_rect().get_center()
	for down in [true,false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = point; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
## Finger down and up on a tub without moving.
func tap_tub(i: int) -> void:
	var p: Vector2 = s.prep.slot_center(i); touch(p,true); await frames(2); touch(p,false); await frames(2)
## Drag the tub in slot `from` onto slot `to` at a human pace.
func drag_tub(from: int, to: int) -> void:
	var a: Vector2 = s.prep.slot_center(from); var b: Vector2 = s.prep.slot_center(to)
	touch(a,true); await process_frame
	var n := maxi(1,int(a.distance_to(b)/22.0))
	for i in n: await drag_to(a.lerp(b,float(i+1)/n))
	touch(b,false); await frames(3)
func settle_wait() -> void:
	var until := Time.get_ticks_msec() + 4000
	while s.prep.settle > 0.0 and Time.get_ticks_msec() < until: await process_frame
func open_at_prep() -> void:
	s.player.position = s.DAY_SPOTS.prep[1]; await physics_frame; await physics_frame
	s.nearest = s.nearest_spot(); s.refresh(); await frames(2)
	check("prep prompt visible",s.prompt.visible and s.prompt.text == "Use Cold prep")
	await tap(s.prompt); check("one tap on Use opens the prep station",s.prep_open and s.pending.is_empty() and not s.card.visible); await frames(3)
	while s.station_shield > 0.0: await physics_frame
func new_scene() -> void:
	var p: PackedScene = load("res://day_scene.tscn"); s = p.instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	var until := Time.get_ticks_msec() + 20000
	while not s.active and Time.get_ticks_msec() < until: await physics_frame
	await frames(3)
func layout_checks(tag: String) -> void:
	if not rendered(): return
	var area := Rect2(Vector2.ZERO,s.hud.size); var k = s.prep
	check(tag+" prep inside viewport",area.encloses(k.get_rect()))
	check(tag+" prep clear of top bar and pause",not k.get_rect().intersects(s.hud.get_node("Bar").get_rect()) and not k.get_rect().intersects(s.pause_button.get_rect()))
	for b in [k.tap_button,k.cancel_button]:
		var physical := root.get_final_transform().basis_xform(b.size)
		check(tag+" touch size "+b.text,physical.x >= 44 and physical.y >= 44 and Rect2(Vector2.ZERO,k.size).encloses(b.get_rect()))
	check(tag+" buttons separate",not k.tap_button.get_rect().intersects(k.cancel_button.get_rect()))
	check(tag+" shelf in view and clear of buttons",Rect2(Vector2.ZERO,k.size).encloses(k.shelf_rect) and k.shelf_rect.end.y < k.tap_button.position.y and k.shelf_rect.position.y > k.cancel_button.get_rect().end.y - 30)
	var tub_px := root.get_final_transform().basis_xform(k.tub_size)
	check(tag+" tubs are thumb-sized targets",tub_px.x >= 44 and tub_px.y >= 44)
	var apart := true
	for i in k.TUBS - 1: apart = apart and not Rect2(k.slot_center(i) - k.tub_size*.5,k.tub_size).intersects(Rect2(k.slot_center(i+1) - k.tub_size*.5,k.tub_size))
	check(tag+" tubs don't overlap",apart)
func saved_done() -> int:
	var f := FileAccess.open("user://full_day_preview_test.json",FileAccess.READ)
	if f == null: return -1
	var data = JSON.parse_string(f.get_as_text())
	return int(data.get("prep_done",0)) if data is Dictionary else -1
func run() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else ""
	if out != "": DirAccess.make_dir_recursive_absolute(out)
	await new_scene(); s.reset_preview(); await frames(2)
	for id in ["ready","travel"]: s.loop.choose(id)
	s.sync_zone(); s.checkpoint(); s.refresh(); await frames(3)
	var before: Dictionary = s.loop.state.duplicate(true); var history_before: Array = s.loop.history.duplicate()
	check("prep is the first kitchen task",s.loop.state.phase == "prep" and s.loop.state.stations.is_empty())
	await open_at_prep()
	check("confirm opens prep, not the reward",s.prep_open and s.prep.visible and s.loop.state == before and s.loop.history == history_before)
	check("movement and joystick hidden while prepping",not s.joy.visible and not s.prompt.visible and not s.card.visible and s.pause_button.visible)
	await layout_checks("open"); await snap("prep-01-open")
	var k = s.prep
	check("shelf 1 starts out of order",not k.lined_up() and k.order == [2,0,1])
	# A drag that lands back on its own slot swaps nothing.
	var a: Vector2 = k.slot_center(0); touch(a,true); await process_frame
	for i in 5: await drag_to(a + Vector2(0,-8.0*(i+1)))
	touch(a + Vector2(0,-40),false); await frames(3)
	check("a drag back onto its own slot swaps nothing",k.order == [2,0,1] and k.swaps == 0)
	# Drag-swap: slot 0 (MON) onto slot 2 (SUN) -> [1,0,2]; MON is now in place.
	await drag_tub(0,2)
	check("drag a tub onto another slot swaps them",k.order == [1,0,2] and k.in_place(2) and k.swaps == 1)
	await snap("prep-02-swapped")
	# A system-cancelled touch mid-drag is not a drop.
	var c0: Vector2 = k.slot_center(0); touch(c0,true); await process_frame
	for i in 6: await drag_to(c0.lerp(k.slot_center(1),float(i+1)/6))
	check("tub picked up before the cancel",k.holding == 0 and k.pointer == 2)
	var ce := InputEventScreenTouch.new(); ce.index = 2; ce.pressed = false; ce.canceled = true; ce.position = to_screen(k.slot_center(1)); Input.parse_input_event(ce); Input.flush_buffered_events(); await frames(3)
	check("cancelled touch swaps nothing",k.order == [1,0,2] and k.holding == -1 and k.pointer == -99 and k.swaps == 1)
	# Tap-to-swap: tap slot 0, then slot 1 -> [0,1,2]. Lined up, ticks show, then shelf 2.
	await tap_tub(0)
	check("first tap picks a tub",k.selected == 0 and k.order == [1,0,2])
	await snap("prep-03-picked")
	await tap_tub(1)
	check("second tap swaps and lines the shelf up",k.order == [0,1,2] and k.lined_up() and k.settle > 0.0 and k.tap_button.disabled)
	await snap("prep-04-lined-up")
	k.tap(); await frames(2)
	check("taps during the lined-up beat do nothing",k.shelf == 0 and k.order == [0,1,2])
	await settle_wait()
	check("shelf 1 done: progress saved, no reward yet",k.shelf == 1 and s.loop.prep_done == 1 and saved_done() == 1 and s.loop.state == before and k.order == [1,2,0])
	# Joystick corner touches must not move Duff while prep is open.
	var held: Vector3 = s.player.position; var swaps_before: int = k.swaps
	var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = true; e.position = root.get_final_transform()*Vector2(80,s.hud.size.y-80); Input.parse_input_event(e); Input.flush_buffered_events()
	var d := InputEventScreenDrag.new(); d.index = 1; d.position = e.position + Vector2(60,0); Input.parse_input_event(d); Input.flush_buffered_events()
	for i in 10: await physics_frame
	e.pressed = false; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
	check("joystick ignored during prep",s.player.position.distance_to(held) < .01 and s.stick_id == -1 and s.prep_open)
	# The big fix button spans the bottom (as in the other stations); a resting thumb may only press it once.
	check("thumb in the joystick corner at most fixes one tub",k.swaps - swaps_before <= 1 and k.shelf == 1 and s.loop.state == before)
	# One fix by the button (unless the thumb already made it), then cancel mid-shelf: no reward, nothing changes.
	if k.swaps == swaps_before: await tap(k.tap_button)
	check("the button fixes the leftmost misplaced tub",k.in_place(0) and not k.lined_up())
	var mid: Array = k.order.duplicate()
	await tap(k.cancel_button)
	check("cancel closes prep",not s.prep_open and not k.visible and s.joy.visible)
	check("cancel keeps the task and the day unchanged",s.loop.state == before and s.loop.history == history_before and s.loop.prep_done == 1)
	k.finished.emit(); await frames(1)
	check("stray finish after cancel is ignored",s.loop.state.phase == "prep" and s.loop.state == before)
	await open_at_prep()
	check("reopen keeps the shelf as it was",s.prep_open and k.shelf == 1 and k.order == mid)
	# Pause: frozen and hidden; input ignored; resume keeps progress.
	await tap(s.pause_button)
	check("pause hides and freezes prep",s.paused_preview and not k.visible and k.frozen and s.pause_sheet.visible)
	for ev in [InputEventScreenTouch.new(),InputEventScreenDrag.new()]:
		ev.index = 2; ev.position = k.slot_center(1)
		if ev is InputEventScreenTouch: ev.pressed = true
		k._gui_input(ev)
	k.tap(); await frames(10)
	check("paused prep ignores gestures and taps",k.order == mid and k.pointer == -99 and k.holding == -1)
	await tap(s.large_button); await tap(s.contrast_button); await frames(3)
	check("accessibility reaches prep",k.large and k.contrast)
	await tap(s.pause_resume); await frames(3)
	check("resume restores the same shelf",not s.paused_preview and k.visible and not k.frozen and k.order == mid)
	await layout_checks("large-contrast"); await snap("prep-05-large-contrast")
	await tap(s.pause_button); await tap(s.large_button); await tap(s.contrast_button); await tap(s.pause_resume); await frames(2)
	# Background, then a cold restart: shelf 1 kept, shelf 2 redone, no reward.
	s.notification(Node.NOTIFICATION_APPLICATION_PAUSED); await frames(3)
	check("background pauses and checkpoints prep",s.paused_preview and not k.visible and k.frozen and saved_done() == 1)
	s.notification(Node.NOTIFICATION_APPLICATION_RESUMED); await frames(3)
	check("foreground stays paused",s.paused_preview and s.loop.state == before)
	s.queue_free(); await frames(2); await new_scene()
	check("cold resume reopens the prep station where it left off: prep still pending, one shelf done",s.loop.state == before and s.loop.prep_done == 1 and s.prep_open)
	while s.station_shield > 0.0: await physics_frame # the reopened station shields its opening tap too
	k = s.prep
	check("cold resume starts shelf 2 fresh",s.prep_open and k.shelf == 1 and k.order == [1,2,0])
	# Rotate mid-shelf (rendered only): layout re-seats, order survives.
	if rendered():
		var old := root.size
		root.size = Vector2i(old.y,old.x); DisplayServer.window_set_size(root.size); await frames(8)
		check("rotation keeps prep open on shelf 2",s.prep_open and k.shelf == 1 and k.order == [1,2,0] and k.tub_pos[0].distance_to(k.slot_center(0)) < 1.0)
		await layout_checks("rotated"); await snap("prep-06-rotated")
		root.size = old; DisplayServer.window_set_size(old); await frames(8)
	# Shelf 2 by the button alone; a long frame can't skip the lined-up beat.
	var clock_before: int = s.loop.state.day_clock
	var taps := 0
	while not k.lined_up() and taps < 5: await tap(k.tap_button); taps += 1
	check("shelf 2 lines up by taps alone",k.lined_up() and taps <= 2)
	k._process(5.0)
	check("a long frame can't skip the lined-up beat",k.settle > 0.0 and k.shelf == 1)
	var until := Time.get_ticks_msec() + 5000
	while s.loop.history.count("prep") == 0 and Time.get_ticks_msec() < until: await process_frame
	check("reward lands at once and FIFO DONE stays up a beat",s.loop.state.phase == "wash" and s.prep_open and k.visible and k.title.text == "FIFO DONE")
	until = Time.get_ticks_msec() + 5000
	while s.prep_open and Time.get_ticks_msec() < until: await process_frame
	print("PREP_TAPS shelf2=",taps)
	check("finishing completes prep exactly once",not s.prep_open and s.loop.state.phase == "wash" and s.loop.history.count("prep") == 1)
	check("prep reward unchanged",s.loop.state.day_clock == clock_before + 60 and s.loop.state.stations.size() == 1 and s.loop.state.stations[0].id == "quiz" and s.loop.state.cash == before.cash and s.loop.state.energy == before.energy and s.loop.state.relationship == before.relationship)
	var after: Dictionary = s.loop.state.duplicate(true)
	s.prep_finished(); k.finished.emit(); k.tap(); s.open_prep(); await frames(2)
	check("repeat completion is a no-op",s.loop.state == after and not s.prep_open and not s.loop.choose("prep"))
	check("dish pit is next",s.active_spots().has("wash") and s.loop.reason("wash") == "")
	s.queue_free(); await frames(2); await new_scene()
	check("resume after completion keeps it done",s.loop.state == after and s.loop.prep_done == 0)
	s.reset_preview(); quit(1 if fails else 0)
