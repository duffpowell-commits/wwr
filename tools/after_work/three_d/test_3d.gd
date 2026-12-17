extends SceneTree
var fails := 0
var s: Node3D
var out := ""
var origin := Vector2.ZERO
var grid := AStarGrid2D.new()
const STEP := .2
const OFFSET := Vector2(-3.8,-2.8)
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
	var p := OFFSET+Vector2(id)*STEP; return Vector3(p.x,0,p.y)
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
	grid.region = Rect2i(0,0,39,26); grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER; grid.update()
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var id := Vector2i(x,y); grid.set_point_solid(id,not s.free_position(grid_point(id)))
func navigate(id: String) -> bool:
	var start := closest(s.player.position); var goal := closest(s.SPOTS[id][1]); var path := grid.get_id_path(start,goal)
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
	check("nearby label matches "+id,s.spot_label.visible and s.spot_label.text == s.SPOTS[id][0])
	await tap(s.prompt)
	check("contextual prompt "+id,s.pending == id and s.card.visible)
	if capture_name != "": await snap(capture_name)
	if s.confirm.disabled: await tap(s.cancel); return false
	await tap(s.confirm)
	return s.pending.is_empty()
func new_scene() -> void:
	var p: PackedScene = load("res://apartment_preview.tscn"); s = p.instantiate(); s.storage_path = "user://after_work_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	for i in 60:
		if s.active: break
		await phys(1)
	await phys(2)
func run() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else ""
	await new_scene(); s.reset_preview(); await phys(2); setup_grid(); check("canonical Duff rig loads",s.actor.who == "duff" and s.actor.has_clip("walking"))
	check("solo visual pass avoids family rigs and shadow map",not s.room.has_node("MadisonSpot") and not s.room.has_node("BrittanySpot") and not s.key_light.shadow_enabled)
	check("six distinct reachable spots",s.SPOTS.size() == 6 and s.SPOTS.keys().all(func(id): return not grid.get_id_path(closest(s.player.position),closest(s.SPOTS[id][1])).is_empty()))
	await snap("01-arrival")
	var initial: Vector3 = s.player.position; await start_stick(); drag(Vector2(1,0)); await phys(12); check("joystick indicator responds to drag",s.joy_thumb.visible and s.joy_thumb.position.x > 60); await stop_stick(); check("touch joystick actually walks",s.player.position.distance_to(initial) > .2)
	check("joystick indicator releases",not s.joy_thumb.visible)
	check("pay tray",await action("bill","02-bill-choice")); check("pay applies once",s.loop.state.cash == 10 and not s.loop.state.obligations.has("work_shoes"))
	check("door reachable",await navigate("social")); await tap(s.prompt); check("unaffordable door disabled",s.pending == "social" and s.confirm.disabled); await tap(s.cancel)
	await start_stick(); drag(Vector2(-1,0)); await phys(35); await stop_stick(); check("front door wall blocks exit",s.player.position.x > -4.5)
	check("fridge meal",await action("eat","03-fridge-choice")); check("couch rest",await action("rest","04-couch-choice")); check("time limited laundry reachable",await navigate("chores")); await tap(s.prompt); check("time limit disables chores",s.confirm.disabled); await tap(s.cancel)
	check("bed ends evening",await action("bed","05-bed-choice")); check("bill-first morning",s.loop.state.finished and s.loop.state.cash == 2 and s.loop.state.obligations.has("laundry")); await snap("05-bill-morning")
	await tap(s.replay); check("replay resets exactly once",s.loop.state.cash == 80 and s.loop.state.energy == 38 and s.loop.state.choices.is_empty())
	check("social via front door",await action("social","06-door-choice")); check("laundry via basket",await action("chores","07-laundry-choice")); check("meal via fridge",await action("eat")); check("bed social route",await action("bed")); check("social morning consequence",s.loop.state.relationship == 65 and s.loop.state.cash == 60 and not s.loop.state.obligations.has("laundry")); await snap("08-social-morning")
	await tap(s.replay); check("rest route couch",await action("rest")); check("rest route meal",await action("eat")); await tap(s.save_button); check("save in room",FileAccess.file_exists(s.storage_path)); var before: Dictionary = s.loop.state.duplicate(true); var at: Vector3 = s.player.position
	s.queue_free(); await frames(2); await new_scene(); setup_grid(); check("resume state and room position",s.loop.state == before and s.player.position.distance_to(at) < .08); check("bed after resume",await action("bed")); check("rest morning",s.loop.state.cash == 72 and s.loop.state.energy == 99 and s.loop.state.obligations.size() == 2); await snap("09-rest-morning")
	await tap(s.replay); s.clock_accum = 0; s.clock_seconds_per_minute = .04; await phys(7); check("continuous clock consumes idle time",s.loop.state.minutes < 180); s.clock_seconds_per_minute = 99999
	check("route to clock test prompt",await navigate("eat")); await tap(s.prompt)
	var prior: int = s.loop.state.minutes; s.clock_accum = 0; s.clock_seconds_per_minute = .04; await phys(7)
	check("clock continues through confirmation",s.pending == "eat" and s.loop.state.minutes < prior)
	s.clock_seconds_per_minute = 99999; await tap(s.cancel)
	var t := Time.get_ticks_usec(); await frames(60); print("PERF mean ms=",(Time.get_ticks_usec()-t)/60000.0," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)); await snap("10-mobile-apartment")
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(915,412); DisplayServer.window_set_size(root.size); await frames(10)
		await snap("11-mobile-wide")
		await tap(s.prompt); check("wide-phone touch still opens context",s.pending == "eat"); await tap(s.cancel)
	# Advance fixture to one remaining minute, then let the real timer cross closing time.
	s.loop.elapse(s.loop.state.minutes - 1); s.clock_accum = 0; s.clock_seconds_per_minute = .04
	await phys(7)
	check("9 PM automatically opens morning exactly once",s.loop.state.finished and s.loop.state.day == 8 and s.loop.state.shift_pay == 72 and s.journal.visible)
	s.reset_preview(); quit(1 if fails else 0)
