extends SceneTree
## Frame time, draw calls and memory per zone. Software-rendered (llvmpipe) numbers only: not a phone measurement.
##   xvfb-run -a godot --path <stage> --rendering-driver opengl3 --audio-driver Dummy --resolution 844x390 --script bench_town.gd
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p: PackedScene = load("res://town_scene.tscn"); var s = p.instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	for i in 60:
		if s.active: break
		await physics_frame
	await physics_frame; s.reset_preview(); await physics_frame
	s.loop.choose("ready"); s.sync_zone()
	var size := Vector2i(root.size)
	print("BENCH window %s renderer %s adapter %s" % [size,RenderingServer.get_current_rendering_method(),RenderingServer.get_video_adapter_name()])
	print("BENCH start static_mem_mb %.1f" % (OS.get_static_memory_usage() / 1048576.0))
	var order := [["home",""],["street",""],["grocery",""],["cafe",""],["club",""]]
	for z in order:
		if z[0] == "home": s.set_zone("home",Vector3(-2.2,0,-.25))
		else: s.set_zone(z[0])
		for i in 12: await process_frame
		var t0 := Time.get_ticks_usec()
		for i in 60: await process_frame
		var ms := (Time.get_ticks_usec() - t0) / 60000.0
		RenderingServer.force_draw()
		print("BENCH %s mean_ms %.2f fps %.1f draws %d primitives %d static_mem_mb %.1f video_mem_mb %.1f" % [z[0],ms,1000.0 / ms,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),OS.get_static_memory_usage() / 1048576.0,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	quit(0)
