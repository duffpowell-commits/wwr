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
	check("nearby label matches "+id,s.spot_label.visible and s.spot_label.text == s.active_spots()[id][0])
	await tap(s.prompt)
	check("contextual prompt "+id,s.pending == id and s.card.visible)
	if capture_name != "": await snap(capture_name)
	if s.confirm.disabled: await tap(s.cancel); return false
	await tap(s.confirm)
	return s.pending.is_empty()
func new_scene() -> void:
	var p: PackedScene = load("res://day_scene.tscn"); s = p.instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	for i in 60:
		if s.active: break
		await phys(1)
	await phys(2)
func run() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else ""
	await new_scene(); s.reset_preview(); await phys(3)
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
			if id == "travel":
				check("kitchen and line cook outfit",s.in_kitchen and s.actor.has_meta("line_cook_apron"))
				if replay_index == 0: await snap("02-kitchen-arrival")
			if id == "close": check("pay and fatigue exactly once",s.loop.state.cash == 80 and s.loop.state.energy == 38 and s.loop.state.shift_pay == 72 and s.loop.state.stations.size() == 8)
			if id == "home": check("home and original outfit restored",not s.in_kitchen and not s.actor.has_meta("line_cook_apron"))
			if replay_index == 1 and id in ["prep","close","eat"]:
				await tap(s.save_button); var saved: Dictionary = s.loop.state.duplicate(true); var pos: Vector3 = s.player.position
				s.queue_free(); await frames(2); await new_scene(); check("resume at "+id,s.loop.state == saved and s.player.position.distance_to(pos)<.12)
			if id == "prep" and replay_index == 0:
				var t := Time.get_ticks_usec(); await frames(60); print("KITCHEN_PERF mean_ms=",(Time.get_ticks_usec()-t)/60000.0," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		check("next morning correct",s.loop.state.finished and s.loop.state.cash == 2 and s.loop.state.energy == 97 and s.loop.state.day == 8)
		if replay_index == 0:
			reference = s.loop.state.duplicate(true); await snap("15-next-morning")
		else: check("uninterrupted and interrupted UI day identical",reference == s.loop.state)
		await tap(s.replay); check("replay restores pre-pay wake",s.loop.state.phase == "ready" and s.loop.state.cash == 8 and s.loop.state.shift_pay == 0)
	await snap("16-replay")
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(915,412); DisplayServer.window_set_size(root.size); await frames(8); await snap("17-wide-wake")
		await tap(s.prompt); check("wide-phone touch opens ready prompt",s.pending == "ready"); await tap(s.cancel)
	s.reset_preview(); quit(1 if fails else 0)
