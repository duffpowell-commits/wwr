extends SceneTree
## Salad minigame: real injected touches through the GUI. Tap the right bin, a wrong bin (a miss that adds
## nothing), drag from a bin into the bowl, a drag that misses the bowl, a cancelled touch, the one-tap add
## button, bowl completion, cancel, pause, background, cold resume, rotation, a long frame, layout, once-only.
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
func to_screen(local: Vector2) -> Vector2: return root.get_final_transform() * (s.salad.get_global_transform() * local)
func touch(at: Vector2, down: bool, index := 2) -> void:
	var e := InputEventScreenTouch.new(); e.index = index; e.pressed = down; e.position = to_screen(at); Input.parse_input_event(e); Input.flush_buffered_events()
func drag_to(at: Vector2, index := 2) -> void:
	var e := InputEventScreenDrag.new(); e.index = index; e.position = to_screen(at); Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func tap(b: Button) -> void:
	var point := root.get_final_transform()*b.get_global_rect().get_center()
	for down in [true,false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = point; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
## Finger down and up on a bin without moving.
func tap_bin(i: int) -> void:
	var p: Vector2 = s.salad.bins[i].get_center(); touch(p,true); await frames(2); touch(p,false); await frames(2)
## Drag from a bin to a point at a human pace.
func drag_from(i: int, to: Vector2, cancel_at_end := false) -> void:
	var a: Vector2 = s.salad.bins[i].get_center()
	touch(a,true); await process_frame
	var n := maxi(1,int(a.distance_to(to)/22.0))
	for k in n: await drag_to(a.lerp(to,float(k+1)/n))
	if cancel_at_end:
		var ce := InputEventScreenTouch.new(); ce.index = 2; ce.pressed = false; ce.canceled = true; ce.position = to_screen(to); Input.parse_input_event(ce); Input.flush_buffered_events(); await frames(3)
	else: touch(to,false); await frames(3)
func settle_wait() -> void:
	var until := Time.get_ticks_msec() + 4000
	while s.salad.settle > 0.0 and Time.get_ticks_msec() < until: await process_frame
func open_at_salad() -> void:
	s.player.position = s.DAY_SPOTS.salad[1]; await physics_frame; await physics_frame
	s.nearest = s.nearest_spot(); s.refresh(); await frames(2)
	check("salad prompt visible",s.prompt.visible and s.prompt.text == "Use Cold orders")
	await tap(s.prompt); check("one tap on Use opens the salad station",s.salad_open and s.pending.is_empty() and not s.card.visible); await frames(3)
	while s.station_shield > 0.0: await physics_frame
func new_scene() -> void:
	var p: PackedScene = load("res://day_scene.tscn"); s = p.instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	var until := Time.get_ticks_msec() + 20000
	while not s.active and Time.get_ticks_msec() < until: await physics_frame
	await frames(3)
func layout_checks(tag: String) -> void:
	if not rendered(): return
	var area := Rect2(Vector2.ZERO,s.hud.size); var k = s.salad
	check(tag+" salad inside viewport",area.encloses(k.get_rect()))
	check(tag+" salad clear of top bar and pause",not k.get_rect().intersects(s.hud.get_node("Bar").get_rect()) and not k.get_rect().intersects(s.pause_button.get_rect()))
	for b in [k.tap_button,k.cancel_button]:
		var physical := root.get_final_transform().basis_xform(b.size)
		check(tag+" touch size "+b.text,physical.x >= 44 and physical.y >= 44 and Rect2(Vector2.ZERO,k.size).encloses(b.get_rect()))
	check(tag+" buttons separate",not k.tap_button.get_rect().intersects(k.cancel_button.get_rect()))
	var play := Rect2(Vector2.ZERO,k.size); var ok: bool = play.encloses(k.ticket_rect) and play.encloses(k.bowl_rect) and not k.ticket_rect.intersects(k.bowl_rect)
	for r in k.bins: ok = ok and play.encloses(r) and not r.intersects(k.bowl_rect) and not r.intersects(k.ticket_rect) and r.end.y < k.tap_button.position.y
	check(tag+" ticket, bowl and bins in view, apart, clear of buttons",ok)
	var bin_px := root.get_final_transform().basis_xform(k.bins[0].size)
	check(tag+" bins are thumb-sized targets",bin_px.x >= 44 and bin_px.y >= 44)
func saved_done() -> int:
	var f := FileAccess.open("user://full_day_preview_test.json",FileAccess.READ)
	if f == null: return -1
	var data = JSON.parse_string(f.get_as_text())
	return int(data.get("salad_done",0)) if data is Dictionary else -1
func run() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else ""
	if out != "": DirAccess.make_dir_recursive_absolute(out)
	await new_scene(); s.reset_preview(); await frames(2)
	for id in ["ready","travel","prep","wash","grill","fryer"]: s.loop.choose(id)
	s.sync_zone(); s.checkpoint(); s.refresh(); await frames(3)
	var before: Dictionary = s.loop.state.duplicate(true); var history_before: Array = s.loop.history.duplicate()
	check("salad is next after the fryer",s.loop.state.phase == "salad" and s.loop.state.stations.size() == 5)
	await open_at_salad()
	check("confirm opens salad, not the reward",s.salad_open and s.salad.visible and s.loop.state == before and s.loop.history == history_before)
	check("movement and joystick hidden while building",not s.joy.visible and not s.prompt.visible and not s.card.visible and s.pause_button.visible)
	await layout_checks("open"); await snap("salad-01-open")
	var k = s.salad
	check("house salad ticket first, romaine next",k.ticket().name == "HOUSE SALAD" and k.next_item() == 0)
	# Deliberate miss: a bin that isn't next on the ticket. Buzz, nothing added.
	await frames(2); check("the slips chip starts at none",s.get("slip_chip") != null and s.slip_chip.visible and s.slip_label.text == "No slips yet")
	await tap_bin(4)
	check("wrong bin is a miss and adds nothing",k.added.is_empty() and k.misses == 1 and k.shake > 0.0 and k.hint.text in k.WRONG)
	await frames(2); check("the slip shows on the slips chip (%s)" % s.slip_label.text,s.slip_chip.visible and s.slip_label.text == "1 slip")
	await tap_bin(0)
	check("tapping the right bin adds it",k.added == [0] and k.next_item() == 2)
	await snap("salad-02-greens")
	# A drag that doesn't reach the bowl adds nothing.
	await drag_from(2, k.bins[5].get_center())
	check("a drag that misses the bowl adds nothing",k.added == [0])
	# A system-cancelled touch over the bowl adds nothing.
	await drag_from(2, k.bowl_rect.get_center(), true)
	check("cancelled touch over the bowl adds nothing",k.added == [0] and k.pointer == -99 and k.holding == -1)
	await drag_from(2, k.bowl_rect.get_center())
	check("drag from the bin into the bowl adds it",k.added == [0,2])
	await tap_bin(4)
	check("the third item finishes the bowl",k.added == [0,2,4] and k.settle > 0.0 and k.tap_button.disabled)
	await snap("salad-03-up")
	# Step away during the bowl-up beat: the finished bowl is kept, as prep keeps a lined-up shelf.
	await tap(k.cancel_button)
	check("step away during the bowl-up beat closes the salad",not s.salad_open and s.loop.state == before)
	await open_at_salad()
	check("reopening keeps the finished bowl",s.salad_open and k.added == [0,2,4] and k.settle > 0.0)
	k.tap(); await tap_bin(1)
	check("taps during the bowl-up beat do nothing",k.bowl == 0 and k.added == [0,2,4])
	await settle_wait()
	check("bowl 1 done: progress saved, no reward yet",k.bowl == 1 and s.loop.salad_done == 1 and saved_done() == 1 and s.loop.state == before and k.added.is_empty() and k.ticket().name == "CHEF SALAD")
	# Joystick corner touches must not move Duff while the salad is open.
	var held: Vector3 = s.player.position; var adds_before: int = k.added.size()
	var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = true; e.position = root.get_final_transform()*Vector2(80,s.hud.size.y-80); Input.parse_input_event(e); Input.flush_buffered_events()
	var d := InputEventScreenDrag.new(); d.index = 1; d.position = e.position + Vector2(60,0); Input.parse_input_event(d); Input.flush_buffered_events()
	for i in 10: await physics_frame
	e.pressed = false; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
	check("joystick ignored during salad",s.player.position.distance_to(held) < .01 and s.stick_id == -1 and s.salad_open)
	check("thumb in the joystick corner at most adds one item",k.added.size() - adds_before <= 1 and k.bowl == 1 and s.loop.state == before)
	if k.added.size() == adds_before: await tap(k.tap_button)
	check("the button adds the next item on the ticket",k.added == [1])
	await tap(k.cancel_button)
	check("cancel closes salad",not s.salad_open and not k.visible and s.joy.visible)
	check("cancel keeps the task and the day unchanged",s.loop.state == before and s.loop.history == history_before and s.loop.salad_done == 1)
	k.finished.emit(); await frames(1)
	check("stray finish after cancel is ignored",s.loop.state.phase == "salad" and s.loop.state == before)
	await open_at_salad()
	check("reopen keeps the bowl as it was",s.salad_open and k.bowl == 1 and k.added == [1])
	await tap(s.pause_button)
	check("pause hides and freezes salad",s.paused_preview and not k.visible and k.frozen and s.pause_sheet.visible)
	for ev in [InputEventScreenTouch.new(),InputEventScreenDrag.new()]:
		ev.index = 2; ev.position = k.bins[3].get_center()
		if ev is InputEventScreenTouch: ev.pressed = true
		k._gui_input(ev)
	k.tap(); await frames(10)
	check("paused salad ignores gestures and taps",k.added == [1] and k.pointer == -99 and k.holding == -1)
	await tap(s.large_button); await tap(s.contrast_button); await frames(3)
	check("accessibility reaches salad",k.large and k.contrast)
	await tap(s.pause_resume); await frames(3)
	check("resume restores the same bowl",not s.paused_preview and k.visible and not k.frozen and k.added == [1])
	await layout_checks("large-contrast"); await snap("salad-04-large-contrast")
	await tap(s.pause_button); await tap(s.large_button); await tap(s.contrast_button); await tap(s.pause_resume); await frames(2)
	s.notification(Node.NOTIFICATION_APPLICATION_PAUSED); await frames(3)
	check("background pauses and checkpoints salad",s.paused_preview and not k.visible and k.frozen and saved_done() == 1)
	s.notification(Node.NOTIFICATION_APPLICATION_RESUMED); await frames(3)
	check("foreground stays paused",s.paused_preview and s.loop.state == before)
	var m_before: int = s.salad.misses
	s.salad.misses = m_before + 3; await physics_frame; await physics_frame # mistakes are saved the moment they happen
	s.queue_free(); await frames(2); await new_scene()
	check("cold resume reopens the salad station where it left off: salad still pending, one bowl up",s.loop.state == before and s.loop.salad_done == 1 and s.salad_open)
	while s.station_shield > 0.0: await physics_frame # the reopened station shields its opening tap too
	check("a cold reload keeps the salad station slips",s.salad.misses == m_before + 3)
	check("the reopened station says what was kept and what was lost (%s)" % s.salad.hint.text,s.salad.hint.text.begins_with("Picked up where you left off (") and "so far" in s.salad.hint.text and s.LOST_ON_RELOAD["salad"] in s.salad.hint.text)
	s.salad.misses = m_before; await physics_frame; await physics_frame
	k = s.salad
	check("cold resume starts bowl 2 fresh",s.salad_open and k.bowl == 1 and k.added.is_empty())
	if rendered():
		var old := root.size
		root.size = Vector2i(old.y,old.x); DisplayServer.window_set_size(root.size); await frames(8)
		check("rotation keeps salad open on bowl 2",s.salad_open and k.bowl == 1 and k.added.is_empty())
		await layout_checks("rotated"); await snap("salad-05-rotated")
		root.size = old; DisplayServer.window_set_size(old); await frames(8)
	var clock_before: int = s.loop.state.day_clock
	var taps := 0
	while k.added.size() < 3 and taps < 6: await tap(k.tap_button); taps += 1
	check("bowl 2 builds by taps alone",k.added == [1,3,5] and taps == 3)
	k._process(5.0)
	check("a long frame can't skip the bowl-up beat",k.settle > 0.0 and k.bowl == 1)
	var until := Time.get_ticks_msec() + 5000
	while s.loop.history.count("salad") == 0 and Time.get_ticks_msec() < until: await process_frame
	check("reward lands at once and ORDERS UP stays up a beat",s.loop.state.phase == "pass" and s.salad_open and k.visible and k.title.text == "ORDERS UP")
	until = Time.get_ticks_msec() + 5000
	while s.salad_open and Time.get_ticks_msec() < until: await process_frame
	print("SALAD_TAPS bowl2=",taps)
	check("finishing completes salad exactly once",not s.salad_open and s.loop.state.phase == "pass" and s.loop.history.count("salad") == 1)
	check("salad reward unchanged",s.loop.state.day_clock == clock_before + 45 and s.loop.state.stations.size() == 6 and s.loop.state.stations[5].id == "salad" and s.loop.state.cash == before.cash and s.loop.state.energy == before.energy and s.loop.state.relationship == before.relationship)
	var after: Dictionary = s.loop.state.duplicate(true)
	s.salad_finished(); k.finished.emit(); k.tap(); s.open_salad(); await frames(2)
	check("repeat completion is a no-op",s.loop.state == after and not s.salad_open and not s.loop.choose("salad"))
	check("the pass is next",s.active_spots().has("pass") and s.loop.reason("pass") == "")
	s.queue_free(); await frames(2); await new_scene()
	check("resume after completion keeps it done",s.loop.state == after and s.loop.salad_done == 0)
	s.reset_preview(); quit(1 if fails else 0)
