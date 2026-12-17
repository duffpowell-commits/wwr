extends SceneTree
## Same warmed 120-frame method as bench_grill.gd: kitchen at the fryer, then with the fryer open and
## frying (bubbles, steam, shimmer, meter, fries). Prints one line per case.
var s: Node3D
func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await process_frame
func perf(name: String) -> void:
	await frames(30)
	var times: Array[float] = []
	for i in 120:
		var t := Time.get_ticks_usec(); await process_frame; times.append((Time.get_ticks_usec()-t)/1000.0)
	times.sort(); var sum := 0.0
	for t in times: sum += t
	print(name," mean=",sum/times.size()," median=",times[60]," p95=",times[114]," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
func run() -> void:
	s = load("res://day_scene.tscn").instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	while not s.active: await physics_frame
	s.reset_preview(); for id in ["ready","travel","prep","wash","grill"]: s.loop.choose(id)
	s.sync_zone(); s.player.position = s.DAY_SPOTS.fryer[1]; s.refresh(); await frames(10)
	await perf("kitchen_at_fryer")
	s.open_fryer(); s.fryer.tap(); await frames(5)
	s.fryer.cook = .2; Engine.time_scale = .1 # hold it in the busy early boil (most bubbles); draw cost is time-independent
	await perf("fryer_open_frying")
	s.reset_preview(); quit()
