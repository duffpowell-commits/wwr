extends SceneTree
## Prints the dish pit's input geometry (plate, stream, rack, buttons, tuning) as one JSON line, so a
## visual-only change can be diffed against its base: identical output = identical touch targets.
func _initialize() -> void: call_deferred("run")
func r2(r: Rect2) -> Array: return [snappedf(r.position.x, .01), snappedf(r.position.y, .01), snappedf(r.size.x, .01), snappedf(r.size.y, .01)]
func run() -> void:
	var s = load("res://day_scene.tscn").instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	while not s.active: await physics_frame
	s.reset_preview(); for id in ["ready","travel","prep"]: s.loop.choose(id)
	s.sync_zone(); s.player.position = s.DAY_SPOTS.wash[1]; s.refresh()
	for i in 4: await process_frame
	s.open_sink()
	for i in 4: await process_frame
	var k = s.sink
	var out := {"size": r2(Rect2(Vector2.ZERO, k.size)), "pos": [k.position.x, k.position.y], "area": r2(k.area), "basin": r2(k.basin), "rack": r2(k.rack),
		"radius": snappedf(k.radius, .01), "home": [snappedf(k.home.x, .01), snappedf(k.home.y, .01)], "stream_x": snappedf(k.stream_x, .01),
		"tap": r2(k.tap_button.get_rect()), "cancel": r2(k.cancel_button.get_rect()),
		"tuning": [k.PLATES, k.GRID, k.SCRUB_DONE, k.RINSE_SECONDS, k.TAP_SCRUB, k.TAP_RINSE, k.STROKE_STEP, k.STROKE_BITE]}
	print("SINK_GEOMETRY ", JSON.stringify(out))
	s.reset_preview(); quit()
