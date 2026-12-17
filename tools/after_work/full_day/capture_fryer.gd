extends SceneTree
## Engine footage of the fryer at a human pace (run with --fixed-fps 30 --write-movie).
## Real injected touches: walk with the joystick, open the fryer, basket 1 by drag and basket tap,
## basket 2 by the big forgiving button. Prints FRYER_PACED_SECONDS (opening the fryer to completion).
var s: Node3D
var ticks := 0
func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await process_frame; ticks += 1
func screen(p: Vector2) -> Vector2: return root.get_final_transform() * (s.fryer.get_global_transform() * p)
func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = 2; e.pressed = down; e.position = screen(at); Input.parse_input_event(e); Input.flush_buffered_events()
func drag(from: Vector2, to: Vector2, px_per_frame := 20.0) -> void:
	var n := maxi(1,int(from.distance_to(to)/px_per_frame))
	for i in n:
		var e := InputEventScreenDrag.new(); e.index = 2; e.position = screen(from.lerp(to,float(i+1)/n)); Input.parse_input_event(e); Input.flush_buffered_events(); await frames(1)
func tap(b: Button) -> void:
	var point := root.get_final_transform()*b.get_global_rect().get_center()
	for down in [true,false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = point; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(4)
func carry(to: Vector2) -> void:
	var p: Vector2 = s.fryer.basket_pos
	touch(p,true); await frames(3); await drag(p,to); touch(to,false); await frames(8)
## A player watches the meter and reacts about 0.4 s after the band opens.
func wait_band() -> void:
	while s.fryer.cook < s.fryer.BAND.x and s.fryer.in_oil(): await frames(1)
	await frames(12)
func run() -> void:
	var portrait := OS.get_cmdline_user_args().has("portrait")
	if portrait: root.size = Vector2i(390,844); DisplayServer.window_set_size(root.size)
	s = load("res://day_scene.tscn").instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	while not s.active: await physics_frame
	s.reset_preview(); for id in ["ready","travel","prep","wash","grill"]: s.loop.choose(id)
	s.sync_zone(); s.player.position = Vector3(-2.9,0,-.6); s.refresh(); await frames(20)
	var origin := Vector2(80,s.hud.size.y-80)
	var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = true; e.position = root.get_final_transform()*origin; Input.parse_input_event(e); Input.flush_buffered_events()
	for i in 90:
		var target: Vector3 = s.DAY_SPOTS.fryer[1]; var d := Vector2(target.x-s.player.position.x,target.z-s.player.position.z)
		if d.length() < .12: break
		var g := InputEventScreenDrag.new(); g.index = 1; g.position = root.get_final_transform()*(origin+d.normalized()*58); Input.parse_input_event(g); Input.flush_buffered_events(); await frames(1)
	e.pressed = false; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(15)
	await tap(s.prompt); await frames(25) # one tap on Use opens the station
	var opened := ticks
	await frames(20) # read the header
	var k = s.fryer
	# Basket 1: drag it down, one early lift (a common miss), lift in the band, drip, drag to the plate.
	await carry(k.fry_spot()); await frames(60)
	touch(k.basket_pos,true); await frames(3); touch(k.basket_pos,false); await frames(10)
	await wait_band(); touch(k.basket_pos,true); await frames(3); touch(k.basket_pos,false)
	while not k.drained(): await frames(1)
	await frames(8); await carry(k.plate.get_center()); await frames(20)
	# Basket 2: the forgiving button only.
	await tap(k.tap_button); await frames(30); await tap(k.tap_button)
	while k.stage == k.Stage.FRY: await frames(1)
	await frames(6); await tap(k.tap_button)
	while s.fryer_open: await frames(1)
	var ok: bool = s.loop.state.phase == "salad" and s.loop.history.count("fryer") == 1
	print("FRYER_PACED_SECONDS ",(ticks-opened)/30.0," phase=",s.loop.state.phase," fryers=",s.loop.history.count("fryer")," misses=",k.misses)
	await frames(45)
	s.reset_preview(); quit(0 if ok else 1)
