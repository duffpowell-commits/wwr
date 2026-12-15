extends SceneTree
## Pass minigame: real injected touches through the GUI. The right item, a wrong item and an early bell (misses
## that change nothing), drag onto the plate, a drag that misses, a cancelled touch, ringing the bell, the one-tap
## button, ticket completion, cancel, pause, background, cold resume, rotation, a long frame, layout, once-only.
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
func to_screen(local: Vector2) -> Vector2: return root.get_final_transform() * (s.pass_ui.get_global_transform() * local)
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
	var p: Vector2 = s.pass_ui.bins[i].get_center(); touch(p,true); await frames(2); touch(p,false); await frames(2)
## Drag from a bin to a point at a human pace.
func drag_from(i: int, to: Vector2, cancel_at_end := false) -> void:
	var a: Vector2 = s.pass_ui.bins[i].get_center()
	touch(a,true); await process_frame
	var n := maxi(1,int(a.distance_to(to)/22.0))
	for k in n: await drag_to(a.lerp(to,float(k+1)/n))
	if cancel_at_end:
		var ce := InputEventScreenTouch.new(); ce.index = 2; ce.pressed = false; ce.canceled = true; ce.position = to_screen(to); Input.parse_input_event(ce); Input.flush_buffered_events(); await frames(3)
	else: touch(to,false); await frames(3)
func settle_wait() -> void:
	var until := Time.get_ticks_msec() + 4000
	while s.pass_ui.settle > 0.0 and Time.get_ticks_msec() < until: await process_frame
func open_at_pass() -> void:
	s.player.position = s.DAY_SPOTS.pass[1]; await physics_frame; await physics_frame
	s.nearest = s.nearest_spot(); s.refresh(); await frames(2)
	check("pass prompt visible",s.prompt.visible and s.prompt.text == "Use Pass")
	await tap(s.prompt); check("one tap on Use opens the pass",s.pass_open and s.pending.is_empty() and not s.card.visible); await frames(3)
	while s.station_shield > 0.0: await physics_frame
func new_scene() -> void:
	var p: PackedScene = load("res://day_scene.tscn"); s = p.instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	var until := Time.get_ticks_msec() + 20000
	while not s.active and Time.get_ticks_msec() < until: await physics_frame
	await frames(3)
func layout_checks(tag: String) -> void:
	if not rendered(): return
	var area := Rect2(Vector2.ZERO,s.hud.size); var k = s.pass_ui
	check(tag+" pass inside viewport",area.encloses(k.get_rect()))
	check(tag+" pass clear of top bar and pause",not k.get_rect().intersects(s.hud.get_node("Bar").get_rect()) and not k.get_rect().intersects(s.pause_button.get_rect()))
	for b in [k.tap_button,k.cancel_button]:
		var physical := root.get_final_transform().basis_xform(b.size)
		check(tag+" touch size "+b.text,physical.x >= 44 and physical.y >= 44 and Rect2(Vector2.ZERO,k.size).encloses(b.get_rect()))
	check(tag+" buttons separate",not k.tap_button.get_rect().intersects(k.cancel_button.get_rect()))
	if s.portrait and k.large:
		var heading: Rect2 = k.title.get_rect()
		check(tag+" ticket heading fits the station",Rect2(Vector2.ZERO,k.size).encloses(heading))
		check(tag+" ticket heading clears Step away and hint",not heading.intersects(k.cancel_button.get_rect()) and not heading.intersects(k.hint.get_rect()))
	var play := Rect2(Vector2.ZERO,k.size); var ok: bool = play.encloses(k.ticket_rect) and play.encloses(k.bowl_rect) and not k.ticket_rect.intersects(k.bowl_rect)
	ok = ok and play.encloses(k.bell_rect) and not k.bell_rect.intersects(k.bowl_rect) and not k.bell_rect.intersects(k.ticket_rect)
	for r in k.bins: ok = ok and play.encloses(r) and not r.intersects(k.bowl_rect) and not r.intersects(k.ticket_rect) and not r.intersects(k.bell_rect) and r.end.y < k.tap_button.position.y
	check(tag+" ticket, plate, bell and items in view, apart, clear of buttons",ok)
	var bin_px := root.get_final_transform().basis_xform(k.bins[0].size)
	var bell_px := root.get_final_transform().basis_xform(k.bell_rect.size)
	check(tag+" items and bell are thumb-sized targets",bin_px.x >= 44 and bin_px.y >= 44 and bell_px.x >= 44 and bell_px.y >= 44)
func saved_done() -> int:
	var f := FileAccess.open("user://full_day_preview_test.json",FileAccess.READ)
	if f == null: return -1
	var data = JSON.parse_string(f.get_as_text())
	return int(data.get("pass_done",0)) if data is Dictionary else -1
func run() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else ""
	if out != "": DirAccess.make_dir_recursive_absolute(out)
	await new_scene(); s.reset_preview(); await frames(2)
	for id in ["ready","travel","prep","wash","grill","fryer","salad"]: s.loop.choose(id)
	s.sync_zone(); s.checkpoint(); s.refresh(); await frames(3)
	var before: Dictionary = s.loop.state.duplicate(true); var history_before: Array = s.loop.history.duplicate()
	check("the pass is next after the salad",s.loop.state.phase == "pass" and s.loop.state.stations.size() == 6)
	await open_at_pass()
	check("confirm opens the pass, not the reward",s.pass_open and s.pass_ui.visible and s.loop.state == before and s.loop.history == history_before)
	check("movement and joystick hidden while plating",not s.joy.visible and not s.prompt.visible and not s.card.visible and s.pause_button.visible)
	await layout_checks("open"); await snap("pass-01-open")
	var k = s.pass_ui
	check("table 4 first, club next",k.ticket().name == "TABLE 4" and k.next_item() == 0)
	await frames(2); check("the slips chip starts at none",s.get("slip_chip") != null and s.slip_chip.visible and s.slip_label.text == "No slips yet")
	await tap_bin(1)
	check("wrong item is a miss and adds nothing",k.added.is_empty() and k.misses == 1 and k.shake > 0.0 and k.hint.text in k.wrong_lines())
	await frames(2); check("the slip shows on the slips chip (%s)" % s.slip_label.text,s.slip_chip.visible and s.slip_label.text == "1 slip")
	check("the slips chip never covers the kitchen: inside the top bar in portrait, in the button row otherwise",not s.portrait or s.hud.get_node("Bar").get_global_rect().encloses(s.slip_chip.get_global_rect()))
	var bell: Vector2 = k.bell_rect.get_center(); touch(bell,true); await frames(2); touch(bell,false); await frames(2)
	check("ringing the bell on an empty plate is a miss and sends nothing",k.added.is_empty() and k.misses == 2 and k.hint.text == k.EARLY_BELL)
	await tap_bin(0)
	check("tapping the right sandwich plates it",k.added == [0] and k.next_item() == 3)
	await snap("pass-02-sandwich")
	await drag_from(3, k.bins[5].get_center())
	check("a drag that misses the plate adds nothing",k.added == [0])
	await drag_from(3, k.bowl_rect.get_center(), true)
	check("cancelled touch over the plate adds nothing",k.added == [0] and k.pointer == -99 and k.holding == -1)
	await drag_from(3, k.bowl_rect.get_center())
	check("drag the garnish onto the plate",k.added == [0,3] and k.next_item() == k.BELL)
	touch(bell,true); await frames(2); touch(bell,false); await frames(2)
	check("the bell sends the finished plate",k.added == [0,3,k.BELL] and k.settle > 0.0 and k.tap_button.disabled)
	await snap("pass-03-sent")
	# Step away during the sent beat: the sent ticket is kept, as prep keeps a lined-up shelf.
	await tap(k.cancel_button)
	check("step away during the sent beat closes the pass",not s.pass_open and s.loop.state == before)
	await open_at_pass()
	check("reopening keeps the sent ticket",s.pass_open and k.added == [0,3,k.BELL] and k.settle > 0.0)
	k.tap(); await tap_bin(2)
	check("taps during the sent beat do nothing",k.bowl == 0 and k.added == [0,3,k.BELL])
	await settle_wait()
	check("ticket 1 sent: progress saved, no reward yet",k.bowl == 1 and s.loop.pass_done == 1 and saved_done() == 1 and s.loop.state == before and k.added.is_empty() and k.ticket().name == "TABLE 7")
	# Joystick corner touches must not move Duff while the pass is open.
	var held: Vector3 = s.player.position; var adds_before: int = k.added.size()
	var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = true; e.position = root.get_final_transform()*Vector2(80,s.hud.size.y-80); Input.parse_input_event(e); Input.flush_buffered_events()
	var d := InputEventScreenDrag.new(); d.index = 1; d.position = e.position + Vector2(60,0); Input.parse_input_event(d); Input.flush_buffered_events()
	for i in 10: await physics_frame
	e.pressed = false; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
	check("joystick ignored during the pass",s.player.position.distance_to(held) < .01 and s.stick_id == -1 and s.pass_open)
	check("thumb in the joystick corner at most adds one item",k.added.size() - adds_before <= 1 and k.bowl == 1 and s.loop.state == before)
	if k.added.size() == adds_before: await tap(k.tap_button)
	check("the button plates the next item on the ticket",k.added == [2])
	await tap(k.cancel_button)
	check("cancel closes the pass",not s.pass_open and not k.visible and s.joy.visible)
	check("cancel keeps the task and the day unchanged",s.loop.state == before and s.loop.history == history_before and s.loop.pass_done == 1)
	k.finished.emit(); await frames(1)
	check("stray finish after cancel is ignored",s.loop.state.phase == "pass" and s.loop.state == before)
	await open_at_pass()
	check("reopen keeps the plate as it was",s.pass_open and k.bowl == 1 and k.added == [2])
	await tap(s.pause_button)
	check("pause hides and freezes the pass",s.paused_preview and not k.visible and k.frozen and s.pause_sheet.visible)
	for ev in [InputEventScreenTouch.new(),InputEventScreenDrag.new()]:
		ev.index = 2; ev.position = k.bins[3].get_center()
		if ev is InputEventScreenTouch: ev.pressed = true
		k._gui_input(ev)
	k.tap(); await frames(10)
	check("paused pass ignores gestures and taps",k.added == [2] and k.pointer == -99 and k.holding == -1)
	await tap(s.large_button); await tap(s.contrast_button); await frames(3)
	check("accessibility reaches the pass",k.large and k.contrast)
	await tap(s.pause_resume); await frames(3)
	check("resume restores the same plate",not s.paused_preview and k.visible and not k.frozen and k.added == [2])
	await layout_checks("large-contrast"); await snap("pass-04-large-contrast")
	await tap(s.pause_button); await tap(s.large_button); await tap(s.contrast_button); await tap(s.pause_resume); await frames(2)
	s.notification(Node.NOTIFICATION_APPLICATION_PAUSED); await frames(3)
	check("background pauses and checkpoints the pass",s.paused_preview and not k.visible and k.frozen and saved_done() == 1)
	s.notification(Node.NOTIFICATION_APPLICATION_RESUMED); await frames(3)
	check("foreground stays paused",s.paused_preview and s.loop.state == before)
	var m_before: int = s.pass_ui.misses
	s.pass_ui.misses = m_before + 3; await physics_frame; await physics_frame # mistakes are saved the moment they happen
	s.queue_free(); await frames(2); await new_scene()
	check("cold resume reopens the pass where it left off: pass still pending, one ticket sent",s.loop.state == before and s.loop.pass_done == 1 and s.pass_open)
	while s.station_shield > 0.0: await physics_frame # the reopened station shields its opening tap too
	check("a cold reload keeps the pass slips",s.pass_ui.misses == m_before + 3)
	check("the reopened station says what was kept and what was lost (%s)" % s.pass_ui.hint.text,s.pass_ui.hint.text.begins_with("Picked up where you left off (") and "so far" in s.pass_ui.hint.text and s.LOST_ON_RELOAD["pass"] in s.pass_ui.hint.text)
	s.pass_ui.misses = m_before; await physics_frame; await physics_frame
	k = s.pass_ui
	check("cold resume starts ticket 2 fresh",s.pass_open and k.bowl == 1 and k.added.is_empty())
	if rendered():
		var old := root.size
		root.size = Vector2i(old.y,old.x); DisplayServer.window_set_size(root.size); await frames(8)
		check("rotation keeps the pass open on ticket 2",s.pass_open and k.bowl == 1 and k.added.is_empty())
		await layout_checks("rotated"); await snap("pass-05-rotated")
		root.size = old; DisplayServer.window_set_size(old); await frames(8)
	var clock_before: int = s.loop.state.day_clock
	var taps := 0
	while k.added.size() < 3 and taps < 6: await tap(k.tap_button); taps += 1
	check("ticket 2 plates and sends by taps alone",k.added == [2,4,k.BELL] and taps == 3)
	k._process(5.0)
	check("a long frame can't skip the sent beat",k.settle > 0.0 and k.bowl == 1)
	var until := Time.get_ticks_msec() + 5000
	while s.loop.history.count("pass") == 0 and Time.get_ticks_msec() < until: await process_frame
	check("reward lands at once and SERVICE DONE stays up a beat",s.loop.state.phase == "close" and s.pass_open and k.visible and k.title.text == "SERVICE DONE")
	until = Time.get_ticks_msec() + 5000
	while s.pass_open and Time.get_ticks_msec() < until: await process_frame
	print("PASS_TAPS ticket2=",taps)
	check("finishing completes pass exactly once",not s.pass_open and s.loop.state.phase == "close" and s.loop.history.count("pass") == 1)
	check("pass reward unchanged",s.loop.state.day_clock == clock_before + 90 and s.loop.state.stations.size() == 8 and s.loop.state.stations[6].id == "sandwich" and s.loop.state.stations[7].id == "garnish" and s.loop.state.cash == before.cash and s.loop.state.energy == before.energy and s.loop.state.relationship == before.relationship)
	var after: Dictionary = s.loop.state.duplicate(true)
	s.pass_finished(); k.finished.emit(); k.tap(); s.open_pass(); await frames(2)
	check("repeat completion is a no-op",s.loop.state == after and not s.pass_open and not s.loop.choose("pass"))
	check("clock out is next",s.active_spots().has("close") and s.loop.reason("close") == "")
	s.queue_free(); await frames(2); await new_scene()
	check("resume after completion keeps it done",s.loop.state == after and s.loop.pass_done == 0)
	# Review shortcut (web ?station=pass): a fresh day at the pass through the normal choose path only.
	check("jump shortcut rejects unknown stations",not s.jump_to("bogus") and not s.jump_to("bed"))
	check("jump to the pass from a fresh day",s.jump_to("pass") and s.loop.state.phase == "pass" and s.loop.history == ["ready","travel","prep","wash","grill","fryer","salad"] and s.loop.state.stations.size() == 6 and s.player.position.distance_to(s.DAY_SPOTS.pass[1]) < .01)
	var direct = s.Day.new()
	for id in ["ready","travel","prep","wash","grill","fryer","salad"]: direct.choose(id)
	check("jump gives exactly what playing there gives",s.loop.state == direct.state)
	s.queue_free(); await frames(2); await new_scene()
	check("jumped day resumes at the pass",s.loop.state.phase == "pass" and s.loop.history.size() == 7)
	# The opening tap is shielded: a tap on an item right as the station opens is never a miss or an add.
	s.player.position = s.DAY_SPOTS.pass[1]; await physics_frame; s.nearest = s.nearest_spot(); s.refresh(); await frames(2)
	var opened_at := Time.get_ticks_msec()
	await tap(s.prompt)
	k = s.pass_ui
	check("opening the station raises the shield for its own tap",s.pass_open and s.shield_until_ms >= opened_at + 100)
	# The shield is 0.12 s of real time, shorter than a rendered tap: raise it again and tap in the same frame.
	s.raise_shield()
	check("station input is shielded right after it opens",s.station_shield > 0.0 and s.shield.visible)
	var m0: int = k.misses
	var bp: Vector2 = k.bins[1].get_center(); touch(bp,true); touch(bp,false)
	await frames(2)
	check("a tap during the shield is neither a miss nor an add",k.misses == m0 and k.added.is_empty())
	while s.station_shield > 0.0: await physics_frame
	check("the shield lifts on its own",not s.shield.visible)
	# The first tap after it acts (Blitzo: the first tap on a station used to be swallowed).
	await tap_bin(1)
	check("the first tap after the shield acts (a wrong pick counts and shows)",k.misses == m0 + 1 and s.slip_label.text != "No slips yet")
	# Ticket 2's miss line names Table 7 (it used to always say Table 4).
	var t1_until := Time.get_ticks_msec() + 20000
	while k.bowl == 0 and Time.get_ticks_msec() < t1_until:
		if k.settle <= 0.0: await tap(k.tap_button)
		else: await process_frame
	check("ticket 1's quip shows when it's sent",k.bowl == 1 and k.hint.text == k.QUIPS[0])
	var q_until := Time.get_ticks_msec() + 4000
	while k.hint.text == k.QUIPS[0] and Time.get_ticks_msec() < q_until: await process_frame
	check("…then gives way to Table 7's own hint (no \"Table 4 out\" over Table 7)",k.hint.text != k.QUIPS[0] and not k.hint.text.contains("Table 4"))
	var hints: Array = []
	for i in 2:
		await tap_bin(1); hints.append(k.hint.text)
	check("ticket 2's miss line names Table 7, never Table 4",k.ticket().name == "TABLE 7" and hints.any(func(h): return h.contains("Table 7")) and not hints.any(func(h): return h.contains("Table 4")))
	# Misses made at the station reach the grade exactly once, when the station finishes.
	var t2_until := Time.get_ticks_msec() + 20000
	while s.loop.history.count("pass") == 0 and Time.get_ticks_msec() < t2_until:
		if k.settle <= 0.0 and not k.tap_button.disabled: await tap(k.tap_button)
		else: await process_frame
	check("the pass files its misses for the grade",s.loop.station_results.has("pass") and s.loop.station_results.pass.misses == k.misses and k.misses >= 2)
	check("the grade summary reflects the pass slips",s.loop.grade_summary().note.contains("Pass") and s.loop.grade_summary().note.contains("slip"))
	# Clock-out card: the rapport cost is shown, and a shortcut day says so (and keeps saying so after a reload).
	check("jump to clock-out",s.jump_to("close") and s.loop.shortcut and s.loop.state.phase == "close")
	s.queue_free(); await frames(2); await new_scene()
	check("the shortcut mark survives a reload",s.loop.shortcut and s.loop.state.phase == "close")
	s.player.position = s.DAY_SPOTS.close[1]; await physics_frame; s.nearest = s.nearest_spot(); s.open_prompt(); await frames(2)
	check("clock-out card shows the rapport cost and the shortcut note",s.card_body.text.contains("-5 rapport") and s.card_body.text.contains("Review shortcut"))
	s.close_prompt(); await frames(2)
	# After clock-out the service door is reachable by touch: walk there with the joystick from the pass.
	check("jump to the service door step",s.jump_to("home") and s.loop.state.phase == "home")
	s.player.position = s.DAY_SPOTS.close[1]; await frames(5)
	var walk_origin := Vector2(80,s.hud.size.y-80)
	var we := InputEventScreenTouch.new(); we.index = 1; we.pressed = true; we.position = root.get_final_transform()*walk_origin; Input.parse_input_event(we); Input.flush_buffered_events()
	var walk_until := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < walk_until:
		var door: Vector3 = s.DAY_SPOTS.home[1]; var to_door := Vector2(door.x-s.player.position.x,door.z-s.player.position.z)
		if to_door.length() < .12: break
		var wg := InputEventScreenDrag.new(); wg.index = 1; wg.position = root.get_final_transform()*(walk_origin+to_door.normalized()*58); Input.parse_input_event(wg); Input.flush_buffered_events(); await physics_frame
	we.pressed = false; Input.parse_input_event(we); Input.flush_buffered_events(); await frames(5)
	s.nearest = s.nearest_spot(); s.refresh(); await frames(2)
	check("joystick walk from the pass reaches the service door",s.prompt.visible and s.prompt.text == "Use Service door")
	check("jump to the evening",s.jump_to("evening") and s.loop.state.phase == "evening" and not s.in_kitchen)
	check("jump never goes past the evening or to unknown places",not s.jump_to("bed") and not s.jump_to("ready"))
	# Tab switch on web pauses (focus-out); phones keep their own OS pause path.
	s.pause_on_focus_loss = true
	s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT); await frames(2)
	check("focus loss pauses when enabled (web tab switch)",s.paused_preview)
	await tap(s.pause_resume); await frames(2)
	await check_unfinished_ticket_reload()
	s.reset_preview(); quit(1 if fails else 0)
## Owner, Dec 3 (#253 retest): a reload with a half-plated ticket and no wrong pick clears that plate but never adds a
## slip, and the pass then files zero slips for the grade.
func check_unfinished_ticket_reload() -> void:
	check("jump to the pass for the unfinished-ticket reload",s.jump_to("pass"))
	await open_at_pass()
	var k = s.pass_ui
	await tap(k.tap_button); await frames(3) # one right item on ticket 1, then stop: the ticket is unfinished
	check("ticket 1 half-plated with no slips",k.bowl == 0 and k.added.size() == 1 and k.misses == 0 and s.slip_label.text == "No slips yet")
	s.queue_free(); await frames(2); await new_scene()
	while s.station_shield > 0.0: await physics_frame
	k = s.pass_ui; await frames(2)
	check("a reload with an unfinished ticket adds no slip",s.pass_open and k.bowl == 0 and k.added.is_empty() and k.misses == 0 and s.slip_label.text == "No slips yet" and s.loop.station_marks.misses == 0)
	var until := Time.get_ticks_msec() + 20000
	while s.loop.history.count("pass") == 0 and Time.get_ticks_msec() < until:
		if k.settle <= 0.0 and not k.tap_button.disabled: await tap(k.tap_button)
		else: await process_frame
	check("the pass then files zero slips for the grade",s.loop.history.count("pass") == 1 and s.loop.station_results.get("pass",{}).get("misses",-1) == 0)
	until = Time.get_ticks_msec() + 5000
	while s.pass_open and Time.get_ticks_msec() < until: await process_frame
