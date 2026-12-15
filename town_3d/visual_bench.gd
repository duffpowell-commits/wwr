extends SceneTree
## Identical fixed camera/fixture before and after; no production save.
func _initialize() -> void: call_deferred("run")
func frame_count(n: int) -> void:
	for i in n: await process_frame
func shot(name: String, out: String) -> void:
	await frame_count(5); await RenderingServer.frame_post_draw
	var rc := OS.execute("import",PackedStringArray(["-window",str(DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)),out.path_join(name+".png")]))
	print("CAPTURE ",name," ",rc)
func run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var start := Time.get_ticks_usec()
	var s: Node3D = load("res://apartment_preview.tscn").instantiate()
	s.storage_path = "user://after_work_preview_test.json"; s.clock_seconds_per_minute = 99999
	root.add_child(s)
	while not s.active: await physics_frame
	print("READY_MS ",(Time.get_ticks_usec()-start)/1000.0)
	s.reset_preview(); await frame_count(30); await shot("arrival",out)
	var timings: Array[float] = []
	for i in 100:
		var at := Time.get_ticks_usec(); await process_frame; timings.append((Time.get_ticks_usec()-at)/1000.0)
	timings.sort(); var sum := 0.0
	for t in timings: sum += t
	print("BENCH mean_ms=",sum/timings.size()," median_ms=",timings[50]," p95_ms=",timings[95]," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	s.player.position = s.SPOTS.eat[1]; await frame_count(3); await shot("fridge",out); s.open_prompt(); await shot("fridge-choice",out); s.close_prompt()
	s.loop.choose("social"); s.loop.choose("chores"); s.loop.choose("eat"); s.finish_evening(); await shot("morning",out)
	s.reset_preview(); quit()
