extends SceneTree
var out := ""
var s: Node3D
func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await process_frame
func shot(name: String) -> void:
	await frames(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
func perf(name: String) -> void:
	await frames(30)
	var times: Array[float] = []
	for i in 120:
		var t := Time.get_ticks_usec(); await process_frame; times.append((Time.get_ticks_usec()-t)/1000.0)
	times.sort(); var sum := 0.0
	for t in times: sum += t
	print(name," mean=",sum/times.size()," median=",times[60]," p95=",times[114]," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
func run() -> void:
	out = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(out)
	s = load("res://day_scene.tscn").instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	while not s.active: await physics_frame
	s.reset_preview(); await frames(4); print("window=",root.size," hud=",s.hud.size); await shot("wake"); await perf("apartment")
	s.toggle_pause(); s.large_text = true; s.high_contrast = true; s.apply_accessibility(); await shot("pause-large"); s.large_text = false; s.high_contrast = false; s.apply_accessibility(); s.toggle_pause()
	s.player.position = s.DAY_SPOTS.ready[1]; await physics_frame; s.open_prompt(); await shot("ready-choice"); s.confirm_action(); s.loop.choose("travel"); s.sync_zone(); s.refresh(); await frames(5); await shot("kitchen"); await perf("kitchen")
	s.player.position = s.DAY_SPOTS.prep[1]; await physics_frame; s.open_prompt(); await shot("prep-choice"); s.close_prompt()
	for action in ["prep","wash","grill","fryer","salad","pass","close","home","bill","eat","rest"]:
		if not s.loop.choose(action): push_error("Audit action failed: "+action); quit(1); return
	s.sync_zone(); s.large_text = true; s.high_contrast = true; s.apply_accessibility(); s.finish_evening(); await shot("morning-large")
	if not Rect2(Vector2.ZERO,s.hud.size).encloses(s.journal.get_rect()): push_error("Journal exceeds viewport"); quit(1); return
	s.reset_preview(); quit()
