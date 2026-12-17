extends SceneTree
# Records full_day_route.json for web_full_day_check.js: walks a fresh-save day with the route test's grid
# pathfinding and real joystick drags, logging per leg the runs of (stick dir, physics frames), plus the centres
# of the Use prompt and of Confirm on each card. Run in the staged preview (not shipped):
#   godot --path <preview> --rendering-driver opengl3 --resolution 390x844 --fixed-fps 60 --script res://record_route.gd
# then copy the ROUTE_JSON line's JSON into full_day_route.json.
var s; var grid := AStarGrid2D.new(); var offset := Vector2.ZERO; const STEP := .2; var origin := Vector2.ZERO
var legs := []; var cur := []
func _initialize() -> void: call_deferred("run")
func phys(n: int) -> void:
	for i in n: await physics_frame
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
	var free := {}
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var id := Vector2i(x,y); free[id] = s.free_position(grid_point(id))
	# One cell (20 cm) of extra clearance, so a replay that drifts a little in the browser doesn't catch a corner.
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var id := Vector2i(x,y); var ok: bool = free[id]
			for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				if ok and free.has(id+d) and not free[id+d]: ok = false
			grid.set_point_solid(id,not ok)
func ev(pressed: bool, pos: Vector2, drag := false) -> void:
	var e
	if drag: e = InputEventScreenDrag.new()
	else: e = InputEventScreenTouch.new(); e.pressed = pressed
	e.index = 1; e.position = root.get_final_transform()*pos; Input.parse_input_event(e); Input.flush_buffered_events()
func add(dir: Vector2) -> void:
	var q := Vector2(snappedf(dir.x,.05),snappedf(dir.y,.05))
	if cur.size() and cur[-1][0] == q.x and cur[-1][1] == q.y: cur[-1][2] += 1
	else: cur.append([q.x,q.y,1])
func navigate(id: String, spots: Dictionary) -> bool:
	await phys(2); setup_grid()
	var path := grid.get_id_path(closest(s.player.position),closest(spots[id][1]))
	origin = Vector2(80,s.hud.size.y-80); ev(true,origin); await phys(1)
	for waypoint in path:
		var target := grid_point(waypoint)
		for attempt in 17:
			var delta := Vector2(target.x-s.player.position.x,target.z-s.player.position.z)
			if delta.length() < .11: break
			var d := delta.normalized(); ev(false,origin+d*58,true); add(d); await phys(1)
	ev(false,origin); await phys(2)
	return s.nearest_spot() == id
func run() -> void:
	var p: PackedScene = load("res://day_scene.tscn"); s = p.instantiate(); s.storage_path = "user://record_route.json"; root.add_child(s)
	await phys(3); s.reset_preview(); await phys(3)
	for id in ["ready","travel","prep","wash","grill","fryer","salad","pass","close","home","bed"]:
		cur = []
		var spots: Dictionary = s.active_spots()
		var ok: bool = await navigate(id,spots)
		var leg := {"id":id,"moves":cur,"ok":ok,"frames":cur.reduce(func(a,m): return a+m[2],0)}
		if not id in s.ONE_TAP:
			s.open_prompt(); s.layout_hud(); await process_frame; await process_frame
			leg["confirm"] = [s.confirm.get_global_rect().get_center().x, s.confirm.get_global_rect().get_center().y]; leg["confirm_text"] = s.confirm.text
		leg["prompt"] = [s.prompt.get_global_rect().get_center().x, s.prompt.get_global_rect().get_center().y]
		legs.append(leg)
		if id == "bed": break
		if id in s.ONE_TAP: s.loop.choose(id); s.refresh()
		else: s.confirm_action()
		await phys(3)
	print("ROUTE_JSON ", JSON.stringify(legs))
	s.reset_preview(); quit()
