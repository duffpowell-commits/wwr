extends SceneTree
## Engine footage of the salad station at a human pace (run with --fixed-fps 30 --write-movie). Real injected
## touches: walk to cold orders, bowl 1 with one wrong bin, a tap and a drag, bowl 2 by the big button.
## Prints SALAD_PACED_SECONDS (opening the salad to completion).
var s: Node3D
var ticks := 0
func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await process_frame; ticks += 1
func screen(p: Vector2) -> Vector2: return root.get_final_transform() * (s.salad.get_global_transform() * p)
func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = 2; e.pressed = down; e.position = screen(at); Input.parse_input_event(e); Input.flush_buffered_events()
func tap(b: Button) -> void:
	var point := root.get_final_transform()*b.get_global_rect().get_center()
	for down in [true,false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = point; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(4)
func tap_bin(i: int) -> void:
	var p: Vector2 = s.salad.bins[i].get_center(); touch(p,true); await frames(3); touch(p,false); await frames(14)
func drag_bin(i: int, to: Vector2) -> void:
	var a: Vector2 = s.salad.bins[i].get_center(); touch(a,true); await frames(3)
	var n := maxi(1,int(a.distance_to(to)/18.0))
	for k in n:
		var e := InputEventScreenDrag.new(); e.index = 2; e.position = screen(a.lerp(to,float(k+1)/n)); Input.parse_input_event(e); Input.flush_buffered_events(); await frames(1)
	touch(to,false); await frames(14)
func run() -> void:
	var portrait := OS.get_cmdline_user_args().has("portrait")
	if portrait: root.size = Vector2i(390,844); DisplayServer.window_set_size(root.size)
	s = load("res://day_scene.tscn").instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	while not s.active: await physics_frame
	s.reset_preview(); for id in ["ready","travel","prep","wash","grill","fryer"]: s.loop.choose(id)
	s.sync_zone(); s.player.position = Vector3(.6,0,-.2); s.refresh(); await frames(20)
	var origin := Vector2(80,s.hud.size.y-80)
	var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = true; e.position = root.get_final_transform()*origin; Input.parse_input_event(e); Input.flush_buffered_events()
	for i in 90:
		var target: Vector3 = s.DAY_SPOTS.salad[1]; var d := Vector2(target.x-s.player.position.x,target.z-s.player.position.z)
		if d.length() < .12: break
		var g := InputEventScreenDrag.new(); g.index = 1; g.position = root.get_final_transform()*(origin+d.normalized()*58); Input.parse_input_event(g); Input.flush_buffered_events(); await frames(1)
	e.pressed = false; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(15)
	await tap(s.prompt); await frames(25) # one tap on Use opens the station
	var opened := ticks
	await frames(30) # read the dates
	var k = s.salad
	# Bowl 1: one wrong bin (a common miss), then romaine by tap, tomato by drag, ranch by tap.
	await tap_bin(4); await frames(10)
	await tap_bin(0); await drag_bin(2, k.bowl_rect.get_center()); await tap_bin(4)
	while k.bowl == 0: await frames(1)
	await frames(15)
	# Bowl 2: the forgiving button only.
	while k.added.size() < 3: await tap(k.tap_button); await frames(10)
	while s.salad_open: await frames(1)
	var ok: bool = s.loop.state.phase == "pass" and s.loop.history.count("salad") == 1
	print("SALAD_PACED_SECONDS ",(ticks-opened)/30.0," phase=",s.loop.state.phase," salads=",s.loop.history.count("salad")," misses=",k.misses)
	await frames(45)
	s.reset_preview(); quit(0 if ok else 1)
