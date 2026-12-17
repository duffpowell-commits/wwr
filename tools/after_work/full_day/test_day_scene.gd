extends SceneTree
var fails := 0
var s: Node3D
var out := ""
var origin := Vector2.ZERO
var grid := AStarGrid2D.new()
const STEP := .2
var offset := Vector2(-3.8,-2.8)
func _initialize() -> void: call_deferred("run")
func check(msg: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ")+msg)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func phys(n: int) -> void:
	for i in n: await physics_frame
func snap(name: String) -> void:
	if out == "" or DisplayServer.get_name() == "headless": return
	await frames(3); await RenderingServer.frame_post_draw
	var rc := OS.execute("import",PackedStringArray(["-window",str(DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)),out.path_join(name+".png")]))
	check("capture "+name,rc == 0)
func tap(b: Button) -> void:
	var point := root.get_final_transform()*b.get_global_rect().get_center()
	for down in [true,false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = point; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
func start_stick() -> void:
	origin = Vector2(80,s.hud.size.y-80)
	var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = true; e.position = root.get_final_transform()*origin; Input.parse_input_event(e); Input.flush_buffered_events(); await phys(1)
func drag(dir: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = 1; e.position = root.get_final_transform()*(origin+dir*58); Input.parse_input_event(e); Input.flush_buffered_events()
func stop_stick() -> void:
	var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = false; e.position = root.get_final_transform()*origin; Input.parse_input_event(e); Input.flush_buffered_events(); await phys(2)
func grid_point(id: Vector2i) -> Vector3:
	var p := offset+Vector2(id)*STEP; return Vector3(p.x,0,p.y)
func closest(p: Vector3) -> Vector2i:
	var best := INF; var found := Vector2i(-1,-1)
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var id := Vector2i(x,y)
			if grid.is_point_solid(id): continue
			var d := (grid_point(id)-p).length_squared()
			if d < best: best = d; found = id
	return found
func setup_grid() -> void:
	offset = Vector2(-5.2,-3.2) if s.in_kitchen else Vector2(-3.8,-2.8)
	grid.region = Rect2i(0,0,53,25) if s.in_kitchen else Rect2i(0,0,39,26); grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER; grid.update()
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var id := Vector2i(x,y); grid.set_point_solid(id,not s.free_position(grid_point(id)))
func navigate(id: String) -> bool:
	var start := closest(s.player.position); var goal := closest(s.active_spots()[id][1]); var path := grid.get_id_path(start,goal)
	if path.is_empty(): print("No path ",id," ",start," ",goal); return false
	await start_stick()
	for waypoint in path:
		var target := grid_point(waypoint)
		for attempt in 17:
			var delta := Vector2(target.x-s.player.position.x,target.z-s.player.position.z)
			if delta.length() < .11: break
			drag(delta.normalized()); await phys(1)
	await stop_stick()
	return s.nearest_spot() == id
func action(id: String, capture_name := "") -> bool:
	if not await navigate(id): check("navigate to "+id,false); return false
	check("walkable path to "+id,true)
	check("nearby label matches "+id,s.marker.visible and s.prompt.text == "Use %s" % s.active_spots()[id][0])
	await tap(s.prompt)
	if id in s.ONE_TAP:
		check("one tap on Use opens "+id,s.pending.is_empty() and not s.card.visible and s.open_station_id() == id)
		if capture_name != "": await snap(capture_name)
		while s.station_shield > 0.0: await phys(1)
		if id == "wash": return await play_sink(capture_name)
		if id == "grill": return await play_grill(capture_name)
		if id == "fryer": return await play_fryer(capture_name)
		if id == "prep": return await play_prep(capture_name)
		if id == "salad": return await play_salad(capture_name)
		return await play_pass(capture_name)
	check("contextual prompt "+id,s.pending == id and s.card.visible)
	await frames(2); check_layout()
	if capture_name != "": await snap(capture_name)
	if s.confirm.disabled: await tap(s.cancel); return false
	await tap(s.confirm)
	while s.station_shield > 0.0: await phys(1)
	if id == "wash": return await play_sink(capture_name)
	if id == "grill": return await play_grill(capture_name)
	if id == "fryer": return await play_fryer(capture_name)
	if id == "prep": return await play_prep(capture_name)
	if id == "salad": return await play_salad(capture_name)
	if id == "pass": return await play_pass(capture_name)
	return s.pending.is_empty()
## Dish pit: real taps on the accessible button until the sink closes; the wash completes once.
func play_sink(capture_name: String) -> bool:
	check("wash opens the dish pit without reward",s.sink_open and s.loop.state.phase == "wash")
	if capture_name != "": await snap(capture_name+"-sink")
	var taps := 0
	while s.loop.history.count("wash") == 0 and taps < 40: await tap(s.sink.tap_button); taps += 1
	# The station stays up a beat after the last plate (RACK FULL), then closes on its own.
	var until := Time.get_ticks_msec() + 5000
	while s.sink_open and Time.get_ticks_msec() < until: await phys(1)
	check("dish pit completes by %d accessible taps" % taps,not s.sink_open and s.loop.state.phase == "grill" and s.loop.history.count("wash") == 1)
	return s.pending.is_empty() and not s.sink_open
## Grill: real taps on the forgiving button (early taps are held for the band); the grill completes once.
func play_grill(capture_name: String) -> bool:
	check("grill opens the grill station without reward",s.grill_open and s.loop.state.phase == "grill")
	if capture_name != "": await snap(capture_name+"-station")
	# Bounded by game frames (fixed-fps renders) or wall time (headless), whichever is longer.
	var taps := 0; var n := 0; var until := Time.get_ticks_msec() + 90000
	while s.grill_open and (n < 2700 or Time.get_ticks_msec() < until):
		if not s.grill.queued and not s.grill.tap_button.disabled and taps < 12: await tap(s.grill.tap_button); taps += 1
		else: await phys(1)
		n += 1
	check("grill completes by %d accessible taps" % taps,not s.grill_open and s.loop.state.phase == "fryer" and s.loop.history.count("grill") == 1)
	return s.pending.is_empty() and not s.grill_open
## Pass: real taps on the forgiving button (one step per tap); the pass completes once, then the card closes.
func play_pass(capture_name: String) -> bool:
	check("pass opens the pass station without reward",s.pass_open and s.loop.state.phase == "pass")
	if capture_name != "": await snap(capture_name+"-station")
	var taps := 0; var until := Time.get_ticks_msec() + 60000
	while s.loop.history.count("pass") == 0 and Time.get_ticks_msec() < until:
		if not s.pass_ui.tap_button.disabled and taps < 20: await tap(s.pass_ui.tap_button); taps += 1
		else: await phys(1)
	var close_until := Time.get_ticks_msec() + 5000
	while s.pass_open and Time.get_ticks_msec() < close_until: await phys(1)
	check("pass completes by %d accessible taps" % taps,not s.pass_open and s.loop.state.phase == "close" and s.loop.history.count("pass") == 1)
	return s.pending.is_empty() and not s.pass_open
## Salad: real taps on the forgiving button (one item per tap); salad completes once, then the card closes.
func play_salad(capture_name: String) -> bool:
	check("salad opens the salad station without reward",s.salad_open and s.loop.state.phase == "salad")
	if capture_name != "": await snap(capture_name+"-station")
	var taps := 0; var until := Time.get_ticks_msec() + 60000
	while s.loop.history.count("salad") == 0 and Time.get_ticks_msec() < until:
		if not s.salad.tap_button.disabled and taps < 20: await tap(s.salad.tap_button); taps += 1
		else: await phys(1)
	var close_until := Time.get_ticks_msec() + 5000
	while s.salad_open and Time.get_ticks_msec() < close_until: await phys(1)
	check("salad completes by %d accessible taps" % taps,not s.salad_open and s.loop.state.phase == "pass" and s.loop.history.count("salad") == 1)
	return s.pending.is_empty() and not s.salad_open
## Prep: real taps on the forgiving button (one fix per tap); prep completes once, then the card closes.
func play_prep(capture_name: String) -> bool:
	check("prep opens the prep station without reward",s.prep_open and s.loop.state.phase == "prep")
	if capture_name != "": await snap(capture_name+"-station")
	var taps := 0; var until := Time.get_ticks_msec() + 60000
	while s.loop.history.count("prep") == 0 and Time.get_ticks_msec() < until:
		if not s.prep.tap_button.disabled and taps < 20: await tap(s.prep.tap_button); taps += 1
		else: await phys(1)
	var close_until := Time.get_ticks_msec() + 5000
	while s.prep_open and Time.get_ticks_msec() < close_until: await phys(1)
	check("prep completes by %d accessible taps" % taps,not s.prep_open and s.loop.state.phase == "wash" and s.loop.history.count("prep") == 1)
	return s.pending.is_empty() and not s.prep_open
## Fryer: real taps on the forgiving button (early lift/plate taps are held); the fryer completes once.
func play_fryer(capture_name: String) -> bool:
	check("fryer opens the fryer station without reward",s.fryer_open and s.loop.state.phase == "fryer")
	if capture_name != "": await snap(capture_name+"-station")
	var taps := 0; var n := 0; var until := Time.get_ticks_msec() + 90000
	while s.fryer_open and (n < 2700 or Time.get_ticks_msec() < until):
		if not s.fryer.queued and not s.fryer.tap_button.disabled and taps < 12: await tap(s.fryer.tap_button); taps += 1
		else: await phys(1)
		n += 1
	check("fryer completes by %d accessible taps" % taps,not s.fryer_open and s.loop.state.phase == "salad" and s.loop.history.count("fryer") == 1)
	return s.pending.is_empty() and not s.fryer_open
func new_scene() -> void:
	var p: PackedScene = load("res://day_scene.tscn"); s = p.instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	for i in 60:
		if s.active: break
		await phys(1)
	await phys(2)
func check_layout() -> void:
	if DisplayServer.get_name() == "headless": return # No physical viewport or touch scale in the dummy driver.
	var area := Rect2(Vector2.ZERO,s.hud.size)
	var controls: Array = [s.hud.get_node("Bar"),s.pause_button,s.save_button,s.reset_button,s.joy,s.hud.get_node("NoticePanel"),s.prompt,s.card,s.journal,s.pause_sheet]
	for c in controls:
		if c.visible: check("visible HUD within viewport "+c.name,area.encloses(c.get_rect()))
	for a in s.hud.find_children("*", "Button", true, false):
		if a.is_visible_in_tree():
			var physical := root.get_final_transform().basis_xform(a.size)
			check("touch size "+a.text,physical.x >= 44 and physical.y >= 44)
	for a in [s.joy,s.hud.get_node("NoticePanel"),s.prompt]:
		for b in [s.joy,s.hud.get_node("NoticePanel"),s.prompt]:
			if a != b and a.visible and b.visible: check("separate controls",not a.get_rect().intersects(b.get_rect()))
func escape() -> void:
	for down in [true,false]:
		var e := InputEventKey.new(); e.physical_keycode = KEY_ESCAPE; e.pressed = down
		Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
func check_finished_pause() -> void:
	var finished: Dictionary = s.loop.state.duplicate(true)
	await escape()
	check("Escape cannot pause finished journal",not s.paused_preview and not s.pause_sheet.visible and s.journal.visible)
	# Exercise the same lifecycle notifications sent by Android; desktop is not a device test.
	s.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	s.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check("finished journal survives background/restore",not s.paused_preview and s.journal.visible and s.loop.state == finished)
	var scrollbar: VScrollBar = s.journal_scroll.get_v_scroll_bar()
	if scrollbar.max_value > scrollbar.page:
		s.journal_scroll.scroll_vertical = int(scrollbar.max_value); await frames(2)
		check("journal scroll reaches lower text",s.journal_scroll.scroll_vertical > 0 and s.replay.is_visible_in_tree())
	else: check("journal content fits without scrolling",s.journal_text.size.y <= s.journal_scroll.size.y + 1)
	if s.paused_preview: s.toggle_pause() # Restore fixture so the rest of the suite can run red.
## Walking keeps its speed on a slow device (Blitzo's box ran ~3 fps): stick and keyboard, measured in wall time.
## Headless only: rendered runs use --fixed-fps, where every frame is the same short step anyway.
func check_low_fps_walk() -> void:
	for mode in ["stick","keyboard"]:
		var saved: Dictionary = s.loop.state.duplicate(true); var start: Vector3 = s.player.position
		Engine.max_fps = 3
		var key := InputEventKey.new(); key.physical_keycode = KEY_D; key.keycode = KEY_D
		if mode == "stick": s.stick = Vector2(1,0)
		else: key.pressed = true; Input.parse_input_event(key)
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 700: await process_frame
		var t := (Time.get_ticks_msec() - t0) / 1000.0 # wall time: what a player on a slow phone actually waits
		if mode == "stick": s.stick = Vector2.ZERO
		else: key.pressed = false; Input.parse_input_event(key)
		Engine.max_fps = 0
		var moved: float = Vector2(s.player.position.x-start.x,s.player.position.z-start.z).length()
		check("at 3 fps the %s still walks at full speed (%.2f of %.2f m)" % [mode,moved,s.SPEED*t],moved > s.SPEED*t*.85)
		await phys(3); s.player.position = start; s.loop.state = saved; await phys(3)
## Tap-to-walk works on every leg, from the spot before it (the reviewer's grill leg fell back to the joystick):
## the arrow's tap button is on screen, whether the arrow sits over the spot or is pinned to an edge, and one real tap walks there.
func check_goal_tap_every_leg() -> void:
	var prev := {"wash":"prep","grill":"wash","fryer":"grill","salad":"fryer","pass":"salad","home":"close"}
	for id in ["wash","grill","fryer","salad","pass","home"]:
		s.jump_to(id); await phys(3); s.player.position = s.DAY_SPOTS[prev[id]][1]; await phys(4)
		var r: Rect2 = s.goal_tap.get_global_rect()
		var pinned: bool = not is_equal_approx(s.goal_arrow.rotation, PI/2)
		check("%s: the arrow's tap target is on screen (%s)" % [id,"pinned to an edge" if pinned else "over the spot"],s.goal_guide.visible and r.size.x > 60 and Rect2(Vector2.ZERO,s.hud.size).encloses(r))
		var c: Vector2 = root.get_final_transform() * r.get_center()
		for down in [true,false]:
			var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = c; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
		var n := 0
		while s.nearest_spot() != id and n < 900: await phys(1); n += 1
		check("%s: one tap on the arrow walks there (%d frames)" % [id,n],s.nearest_spot() == id)
	# Pinned to the edge for certain: the dish sink from the far end of the kitchen.
	s.jump_to("wash"); await phys(3); s.player.position = Vector3(4.6,0,1.2); s.update_camera()
	var w := 0
	while w < 90 and not (s.goal_guide.visible and not is_equal_approx(s.goal_arrow.rotation, PI/2)): await phys(1); w += 1
	var target: Vector2 = s.camera.unproject_position(s.DAY_SPOTS.wash[1] + Vector3(0,1.0,0))
	var screen := Rect2(Vector2.ZERO,s.hud.size); var pr: Rect2 = s.goal_tap.get_global_rect()
	# A wide screen (the rendered run's landscape check) shows the whole kitchen, so there's nothing to pin there;
	# the headless run (960x960) always has the sink off screen from the far end.
	if not screen.has_point(target):
		check("pinned arrow: the sink is off screen and the guide is pinned to the edge (rotation %.2f, %d frames)" % [s.goal_arrow.rotation,w],s.goal_guide.visible and not is_equal_approx(s.goal_arrow.rotation, PI/2))
	else: print("NOTE pinned arrow: the sink is on screen at %s (whole kitchen visible), so the arrow sits over it" % s.hud.size)
	check("pinned arrow: its tap target is on screen (%s)" % pr,pr.size.x > 60 and screen.encloses(pr))
	var pc: Vector2 = root.get_final_transform() * pr.get_center()
	for down in [true,false]:
		var e2 := InputEventScreenTouch.new(); e2.index = 0; e2.pressed = down; e2.position = pc; Input.parse_input_event(e2); Input.flush_buffered_events(); await frames(2)
	var m := 0
	while s.nearest_spot() != "wash" and m < 1500: await phys(1); m += 1
	check("pinned arrow: one tap walks all the way to the sink (%d frames)" % m,s.nearest_spot() == "wash")
## A cold reload right after opening any station (before any progress or mistake) reopens that station.
func check_reopen_every_station() -> void:
	for id in ["prep","wash","grill","fryer","salad","pass"]:
		s.jump_to(id); await phys(3); s.nearest = s.nearest_spot(); s.refresh(); await frames(2)
		await tap(s.prompt)
		while s.station_shield > 0.0: await phys(1)
		check("one tap opens %s before the reload" % id,s.open_station_id() == id)
		s.queue_free(); await frames(2); await new_scene(); await phys(3)
		check("a cold reload right after opening %s reopens it" % id,s.open_station_id() == id and s.loop.state.phase == id)
## After an action, the next spot is never a mystery: the notice says what's next and an arrow points at it.
func check_goal_guide(phase: String, spot_name: String, goal_words: String) -> void:
	await phys(3)
	var g = s.get("goal_guide"); var a = s.get("goal_arrow"); var l = s.get("goal_label")
	check("after %s the notice says what's next" % s.loop.history[-1],s.loop.state.phase == phase and s.notice.text.begins_with("Next: ") and goal_words in s.notice.text)
	check("an arrow shows the way to the %s" % spot_name,g != null and g.visible and l.text == spot_name)
	if g == null: return
	var target: Vector2 = s.camera.unproject_position(s.DAY_SPOTS[phase][1] + Vector3(0,1.0,0))
	var from: Vector2 = s.camera.unproject_position(s.player.position + Vector3(0,1.0,0))
	check("the arrow points toward the %s" % spot_name,Vector2.from_angle(a.rotation).dot((target-from).normalized()) > .3 or s.hud.get_global_rect().has_point(target) and a.rotation > 1.2 and a.rotation < 1.9)
	var r: Rect2 = Rect2(Vector2.ZERO,s.hud.size)
	check("the %s arrow and its name stay on screen" % spot_name,r.has_point(a.position) and r.encloses(Rect2(l.position,l.size)))
	# Tap-to-walk: one tap on the arrow or its name walks there (real tap on the button over them).
	await tap(s.goal_tap)
	var n := 0
	while s.nearest_spot() != phase and n < 900: await phys(1); n += 1
	await phys(3)
	check("tapping the %s arrow walks there (%d frames)" % [spot_name,n],s.nearest_spot() == phase and s.prompt.visible and s.prompt.text == "Use %s" % spot_name)
	check("arriving stops the walk and the Use prompt takes over",s.auto_target == "" and s.stick == Vector2.ZERO and not g.visible)
	s.quip_until_ms = 0; s.refresh()
	check("at the spot the line says to tap Use, not to walk (%s)" % s.notice.text.get_slice("\n",1),s.notice.text.ends_with("You're here: tap Use %s." % spot_name))
## Station mistakes belong to one day: a dirty day must not carry into Replay, and a cold reload mid-station keeps them.
func check_station_marks() -> void:
	s.grill.misses = 3; s.grill.burns = 1; s.sink.misses = 2 # left over from a dirty day before the replay
	for id in ["ready","travel","prep"]:
		await phys(2); setup_grid()
		if not await action(id): check("marks route "+id,false); return
	await phys(2); setup_grid()
	if not await navigate("wash"): check("marks route wash",false); return
	await tap(s.prompt)
	while s.station_shield > 0.0: await phys(1)
	check("a replayed day opens the dish pit with no old slips",s.sink_open and s.sink.misses == 0)
	s.sink.misses = 1; s.sink.cancel(); await phys(2)
	s.queue_free(); await frames(2); await new_scene(); await phys(2); setup_grid()
	if not await navigate("wash"): check("marks route wash again",false); return
	await tap(s.prompt)
	while s.station_shield > 0.0: await phys(1)
	check("a cold reload mid-station keeps the slips already made",s.sink_open and s.sink.misses == 1)
	await play_sink("")
	check("the reloaded slip still counts once",s.loop.station_results.get("wash",{}).get("misses",-1) == 1)
	await phys(2); setup_grid()
	if not await navigate("grill"): check("marks route grill",false); return
	await tap(s.prompt)
	while s.station_shield > 0.0: await phys(1)
	check("a replayed day opens the grill with no old misses or burns",s.grill_open and s.grill.misses == 0 and s.grill.burns == 0)
	s.grill.misses = 2; s.grill.burns = 1; s.notification(Node.NOTIFICATION_APPLICATION_PAUSED); await phys(2)
	s.queue_free(); await frames(2); await new_scene(); await phys(2); setup_grid()
	if not await navigate("grill"): check("marks route grill again",false); return
	await tap(s.prompt)
	while s.station_shield > 0.0: await phys(1)
	check("a cold reload after backgrounding keeps grill misses and burns",s.grill_open and s.grill.misses == 2 and s.grill.burns == 1)
	await play_grill("")
	check("the grill records the reloaded mistakes once",s.loop.station_results.get("grill",{}) == {"misses":2,"burns":1})
func run() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else ""
	await new_scene(); s.reset_preview(); await phys(3); await frames(3)
	check("the 7 AM wake shows the morning window, not the night skyline",s.morning_light and s.window_material.albedo_texture == s.morning_window)
	check_layout()
	if DisplayServer.get_name() == "headless": await check_low_fps_walk()
	check("text size and contrast are findable: the top button says Settings",s.pause_button.text == "Settings" and s.pause_button.visible)
	await tap(s.pause_button); check("pause opens",s.paused_preview and s.pause_sheet.visible)
	check("Settings shows text size and contrast",s.large_button.is_visible_in_tree() and s.contrast_button.is_visible_in_tree())
	var held: float = s.clock_accum; await phys(10)
	check("paused time holds",s.clock_accum == held)
	# Each Settings button changes only its own setting (Blitzo thought they once toggled together).
	var lt0: bool = s.large_text; var hc0: bool = s.high_contrast
	await tap(s.large_button); await frames(3)
	check("Text changes text size only",s.large_text != lt0 and s.high_contrast == hc0 and s.large_button.text == ("Text: large" if s.large_text else "Text: standard"))
	await tap(s.contrast_button); await frames(3)
	check("Contrast changes contrast only",s.high_contrast != hc0 and s.large_text != lt0 and s.contrast_button.text == ("Contrast: high" if s.high_contrast else "Contrast: standard"))
	check("large text and high contrast",s.large_text and s.high_contrast)
	# High contrast reaches the Settings button and the slips chip too (Blitzo: dim chips at the pass).
	var pb: StyleBoxFlat = s.pause_button.get_theme_stylebox("normal"); var cb: StyleBoxFlat = s.slip_chip.get_theme_stylebox("panel")
	check("high contrast: Settings button is black with a white border and white text",pb.bg_color == Color.BLACK and pb.border_color == Color.WHITE and s.pause_button.get_theme_color("font_color") == Color.WHITE)
	check("high contrast: the slips chip is black with a white border and white text",cb.bg_color == Color.BLACK and cb.border_color == Color.WHITE and s.slip_label.get_theme_color("font_color") == Color.WHITE)
	check_layout(); await snap("pause-accessibility")
	await tap(s.pause_resume); check("resume restores navigation",not s.paused_preview and s.joy.visible)
	await frames(3); check_layout()
	var saved_before_background: Dictionary = s.loop.state.duplicate(true)
	s.notification(Node.NOTIFICATION_APPLICATION_PAUSED); await phys(3)
	check("background checkpoints and pauses",s.paused_preview and s.pause_sheet.visible)
	var background_clock: float = s.clock_accum
	s.notification(Node.NOTIFICATION_APPLICATION_RESUMED); await phys(5)
	check("foreground remains paused without advancing",s.paused_preview and s.clock_accum == background_clock and s.loop.state == saved_before_background)
	await tap(s.pause_resume); check("explicit resume after background",not s.paused_preview and s.joy.visible)
	var route := ["ready","travel","prep","wash","grill","fryer","salad","pass","close","home","bill","eat","rest","bed"]
	var reference: Dictionary = {}
	for replay_index in 2:
		if replay_index == 0:
			await snap("00-wake")
			var started := Time.get_ticks_usec(); await frames(60); print("APARTMENT_PERF mean_ms=",(Time.get_ticks_usec()-started)/60000.0," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		for id in route:
			await phys(2); setup_grid()
			if not await action(id,"%02d-%s" % [route.find(id)+1,id] if replay_index == 0 else ""):
				check("full route action "+id,false); s.reset_preview(); quit(1); return
			check("full route action "+id,true)
			if s.portrait and s.large_text and id in ["ready","wash","close"]:
				var hint_rect: Rect2 = s.notice.get_global_rect()
				check(id + " hint fits the panel",s.hud.get_node("NoticePanel").get_global_rect().encloses(hint_rect))
				check(id + " hint clears MOVE",not hint_rect.intersects(s.joy.get_global_rect()))
			if id == "ready": await check_goal_guide("travel","Front door","Head to work")
			if id == "prep": await check_goal_guide("wash","Dish sink","Dish sink")
			if id == "travel":
				check("kitchen and line cook outfit",s.in_kitchen and s.actor.has_meta("line_cook_apron"))
				if replay_index == 0: await snap("02-kitchen-arrival")
			if id == "pass":
				await phys(3)
				check("after the pass the line says clock out, not walk to the pass (%s)" % s.notice.text.get_slice("\n",0),s.notice.text.begins_with("Next: " + s.GOALS.close) and s.prompt.visible and s.prompt.text == "Use Clock out")
				check("the slips chip is gone once the station closes",not s.slip_chip.visible)
			if id == "close":
				check("pay and fatigue exactly once",s.loop.state.cash == 80 and s.loop.state.energy == 38 and s.loop.state.shift_pay == 72 and s.loop.state.stations.size() == 8)
				check("a clean big-button shift grades S from all six stations, pay still fixed",s.loop.state.grade == "S" and s.loop.station_results.size() == 6)
				check("the clock-out line names the card's grade",s.loop.state.last.contains("Grade %s." % s.loop.state.grade))
			if id == "home": check("home and original outfit restored",not s.in_kitchen and not s.actor.has_meta("line_cook_apron"))
			if id == "home":
				# The evening says how to reach the next morning, and the arrow walks you to the bed.
				await phys(4)
				check("evening: the line says to sleep at the bed",s.notice.text.begins_with("Next: " + s.EVENING_GOAL))
				check("evening: an arrow points to the Bed",s.goal_guide.visible and s.goal_label.text == "Bed")
				s.pending = "bed"; s.update_card(); await frames(2)
				check("evening: the bed card says sleep, not clock out (%s)" % s.card_title.text,s.card_title.text == "Bed • sleep")
				s.close_prompt(); await frames(2)
				var here: Vector3 = s.player.position
				await tap(s.goal_tap)
				var en := 0
				while s.nearest_spot() != "bed" and en < 1200: await phys(1); en += 1
				await phys(3)
				check("evening: tapping the arrow walks to the bed (%d frames) and the prompt offers it" % en,s.nearest_spot() == "bed" and s.prompt.visible and s.notice.text.contains("You're here: tap"))
				s.player.position = here; await phys(3)
			if id == "home": check("after the late shift the window is night again",not s.morning_light and s.window_material.albedo_texture == s.evening_window)
			if id == "bed": check("the next morning shows the morning window",s.morning_light and s.window_material.albedo_texture == s.morning_window)
			if replay_index == 1 and id in ["prep","close","eat"]:
				await tap(s.save_button); var saved: Dictionary = s.loop.state.duplicate(true); var pos: Vector3 = s.player.position
				s.queue_free(); await frames(2); await new_scene(); check("resume at "+id,s.loop.state == saved and s.player.position.distance_to(pos)<.12)
				check("after a reload the message line says how to get there, not an old station's quip (%s)" % s.notice.text.get_slice("\n",1),s.notice.text.ends_with(s.WALK_HINT) or s.notice.text.get_slice("\n",1).begins_with("You're here: tap Use") or s.loop.state.phase in ["evening","morning"])
			if id == "prep" and replay_index == 0:
				var t := Time.get_ticks_usec(); await frames(60); print("KITCHEN_PERF mean_ms=",(Time.get_ticks_usec()-t)/60000.0," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		check("next morning correct",s.loop.state.finished and s.loop.state.cash == 2 and s.loop.state.energy == 97 and s.loop.state.day == 8)
		await frames(3); check_layout(); await check_finished_pause()
		if replay_index == 0:
			reference = s.loop.state.duplicate(true); await snap("15-next-morning")
		else: check("uninterrupted and interrupted UI day identical",reference == s.loop.state)
		await tap(s.replay); check("replay restores pre-pay wake",s.loop.state.phase == "ready" and s.loop.state.cash == 8 and s.loop.state.shift_pay == 0)
		check("replay wakes to the morning window",s.morning_light and s.window_material.albedo_texture == s.morning_window)
	await snap("16-replay")
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(915,412); DisplayServer.window_set_size(root.size); await frames(8); await snap("17-wide-wake")
		await tap(s.prompt); check("wide-phone touch opens ready prompt",s.pending == "ready"); await tap(s.cancel)
	await check_station_marks()
	await check_reopen_every_station()
	await check_goal_tap_every_leg()
	await check_settings_persist()
	s.reset_preview(); quit(1 if fails else 0)
## Text size and Contrast survive a reload and a ?station= review link (jump_to), on a normal new day.
func check_settings_persist() -> void:
	const PATH := "user://full_day_preview_settings_test.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	s.reset_preview(); s.queue_free(); await frames(2)
	var p: PackedScene = load("res://day_scene.tscn"); s = p.instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.settings_path = PATH; s.clock_seconds_per_minute = 99999; root.add_child(s)
	await phys(5)
	check("a new day starts with standard text and contrast",not s.large_text and not s.high_contrast)
	s.toggle_pause(); await frames(2); await tap(s.large_button); await tap(s.contrast_button)
	check("the Settings taps turn on large text and high contrast",s.large_text and s.high_contrast)
	await tap(s.pause_resume); s.queue_free(); await frames(2)
	s = p.instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.settings_path = PATH; s.clock_seconds_per_minute = 99999; root.add_child(s)
	await phys(5)
	check("text and contrast survive a reload",s.large_text and s.high_contrast and s.contrast_button.text == "Contrast: high")
	check("a station review link keeps them",s.jump_to("salad") and s.large_text and s.high_contrast)
	s.open_salad(); await frames(2)
	check("the station opens in high contrast and large text",s.salad_open and s.salad.contrast and s.salad.large)
	s.reset_preview()
	var tests_default: Node = p.instantiate()
	check("tests without a settings path stay in memory",tests_default.settings_path == "")
	tests_default.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	await check_settings_survive_lost_flush()
## Blitzo, build 1455 (b2b9ef0): on web the file write only reaches IndexedDB on a later async flush, so a ?station=
## link or reload right after the tap loaded the old file (reproduced in Chromium: navigate <1.5 s after the tap, or a
## 6x-throttled CPU). The taps must also land in a synchronous mirror (localStorage on web; a Dictionary stands in here)
## that wins when it is newer. Simulated by deleting the file after the taps: the flush that never landed.
func check_settings_survive_lost_flush() -> void:
	const PATH := "user://full_day_preview_settings_test.cfg"
	var mirror := {}
	var p: PackedScene = load("res://day_scene.tscn")
	var make := func() -> Node:
		var n: Node = p.instantiate(); n.storage_path = "user://full_day_preview_test.json"; n.settings_path = PATH; n.set("settings_mirror", mirror); n.clock_seconds_per_minute = 99999; return n
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	s.reset_preview(); s.queue_free(); await frames(2)
	s = make.call(); root.add_child(s); await phys(5)
	s.toggle_pause(); await frames(2); await tap(s.large_button); await tap(s.contrast_button); await tap(s.pause_resume)
	check("the Settings taps reach the synchronous mirror too",not mirror.is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH)) # the IndexedDB flush never landed
	s.queue_free(); await frames(2)
	s = make.call(); root.add_child(s); await phys(5)
	check("text and contrast survive a reload whose file write was lost",s.large_text and s.high_contrast and s.contrast_button.text == "Contrast: high" and s.large_button.text == "Text: large")
	check("...and a ?station= link right after",s.jump_to("grill") and s.large_text and s.high_contrast)
	# Turn both off; the file keeps the old "on" (lost flush again): the newer mirror still wins.
	s.toggle_pause(); await frames(2); await tap(s.large_button); await tap(s.contrast_button); await tap(s.pause_resume)
	var old := ConfigFile.new(); old.set_value("accessibility","large_text",true); old.set_value("accessibility","high_contrast",true); old.set_value("accessibility","saved_ms",1); old.save(PATH)
	s.queue_free(); await frames(2)
	s = make.call(); root.add_child(s); await phys(5)
	check("turning them off survives a lost flush too",not s.large_text and not s.high_contrast)
	# A newer file beats an older mirror (e.g. localStorage full or blocked on a later write).
	var newer := ConfigFile.new(); newer.set_value("accessibility","large_text",true); newer.set_value("accessibility","high_contrast",false); newer.set_value("accessibility","saved_ms",int(Time.get_unix_time_from_system() * 1000.0) + 60000); newer.save(PATH)
	s.queue_free(); await frames(2)
	s = make.call(); root.add_child(s); await phys(5)
	check("a newer file beats an older mirror",s.large_text and not s.high_contrast)
	# Junk in the mirror is ignored, never a crash or a forced setting.
	for k in mirror.keys(): mirror[k] = "{not json"
	s.queue_free(); await frames(2)
	s = make.call(); root.add_child(s); await phys(5)
	check("a junk mirror falls back to the file",s.large_text and not s.high_contrast)
	check("settings never touch the day save",not FileAccess.get_file_as_string("user://full_day_preview_test.json").contains("contrast"))
	s.reset_preview()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
