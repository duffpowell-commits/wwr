extends SceneTree
## Engine footage of the dish pit at a human pace (run with --fixed-fps 30 --write-movie).
## Real injected touches: walk with the joystick, open the sink, scrub/rinse/rack three plates.
## Prints SINK_PACED_SECONDS (game time from opening the sink to the wash completing).
var s: Node3D
var ticks := 0
func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await process_frame; ticks += 1
func screen(p: Vector2) -> Vector2: return root.get_final_transform() * (s.sink.get_global_transform() * p)
func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = 2; e.pressed = down; e.position = screen(at); Input.parse_input_event(e); Input.flush_buffered_events()
func drag(from: Vector2, to: Vector2, px_per_frame := 26.0) -> void:
	var n := maxi(1,int(from.distance_to(to)/px_per_frame))
	for i in n:
		var e := InputEventScreenDrag.new(); e.index = 2; e.position = screen(from.lerp(to,float(i+1)/n)); Input.parse_input_event(e); Input.flush_buffered_events(); await frames(1)
func tap(b: Button) -> void:
	var point := root.get_final_transform()*b.get_global_rect().get_center()
	for down in [true,false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = point; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(4)
func scrub() -> void:
	var k = s.sink; var r: float = k.radius; var p: Vector2 = k.plate_pos + Vector2(-r*.6,-r*.5)
	touch(p,true); await frames(2); var i := 0
	while k.step == k.Step.SCRUB and i < 60:
		var t: Vector2 = k.plate_pos + Vector2(r*.62 if i % 2 == 0 else -r*.62,-r*.55 + (i % 6) * r*.22)
		await drag(p,t); p = t; i += 1
		await frames(2) # stroke turnaround
	touch(p,false); await frames(12) # reaction to the step change
func carry(to: Vector2) -> void:
	var p: Vector2 = s.sink.plate_pos
	touch(p,true); await frames(3); await drag(p,to,18.0); touch(to,false); await frames(10)
func plate_by_drag() -> void:
	var k = s.sink; var t0 := ticks
	await scrub(); print("SINK_SCRUB_SECONDS ",(ticks-t0)/30.0)
	await carry(Vector2(k.stream_x,k.plate_pos.y))
	while k.step == k.Step.RINSE: await frames(1)
	await frames(10); await carry(k.rack.get_center()); await frames(20)
func run() -> void:
	var portrait := OS.get_cmdline_user_args().has("portrait")
	if portrait: root.size = Vector2i(390,844); DisplayServer.window_set_size(root.size)
	s = load("res://day_scene.tscn").instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	while not s.active: await physics_frame
	s.reset_preview(); for id in ["ready","travel","prep"]: s.loop.choose(id)
	s.sync_zone(); s.player.position = Vector3(-2.6,0,.3); s.refresh(); await frames(20)
	# Walk to the sink with the touch joystick (real displacement, approved walk cycle and apron).
	var origin := Vector2(80,s.hud.size.y-80)
	var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = true; e.position = root.get_final_transform()*origin; Input.parse_input_event(e); Input.flush_buffered_events()
	for i in 90:
		var target: Vector3 = s.DAY_SPOTS.wash[1]; var d := Vector2(target.x-s.player.position.x,target.z-s.player.position.z)
		if d.length() < .12: break
		var g := InputEventScreenDrag.new(); g.index = 1; g.position = root.get_final_transform()*(origin+d.normalized()*58); Input.parse_input_event(g); Input.flush_buffered_events(); await frames(1)
	e.pressed = false; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(15)
	await tap(s.prompt); await frames(25) # one tap on Use opens the station
	var opened := ticks
	await frames(20) # read the header
	await plate_by_drag()
	# Plate 2: accessible taps for the scrub, then drags.
	while s.sink.step == s.sink.Step.SCRUB: await tap(s.sink.tap_button); await frames(6)
	await frames(8); await carry(Vector2(s.sink.stream_x,s.sink.plate_pos.y))
	while s.sink.step == s.sink.Step.RINSE: await frames(1)
	await frames(10); await carry(s.sink.rack.get_center()); await frames(20)
	await plate_by_drag()
	var ok: bool = s.loop.state.phase == "grill" and s.loop.history.count("wash") == 1
	print("SINK_PACED_SECONDS ",(ticks-opened)/30.0," phase=",s.loop.state.phase," washes=",s.loop.history.count("wash"))
	await frames(45)
	s.reset_preview(); quit(0 if ok else 1)
