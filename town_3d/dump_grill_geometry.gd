extends SceneTree
## Prints the grill's input geometry (meter, tray, grate, plate, patty spots, buttons) and every timing
## constant as one JSON line, so a visual-only change can be diffed against its base: identical output =
## identical touch targets, timing band and pacing.
func _initialize() -> void: call_deferred("run")
func r2(r: Rect2) -> Array: return [snappedf(r.position.x, .01), snappedf(r.position.y, .01), snappedf(r.size.x, .01), snappedf(r.size.y, .01)]
func v2(v: Vector2) -> Array: return [snappedf(v.x, .01), snappedf(v.y, .01)]
func run() -> void:
	var s = load("res://day_scene.tscn").instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	while not s.active: await physics_frame
	s.reset_preview(); for id in ["ready","travel","prep","wash"]: s.loop.choose(id)
	s.sync_zone(); s.player.position = s.DAY_SPOTS.grill[1]; s.refresh()
	for i in 4: await process_frame
	s.open_grill()
	for i in 4: await process_frame
	var g = s.grill
	var out := {"size": r2(Rect2(Vector2.ZERO, g.size)), "pos": v2(g.position), "area": r2(g.area), "meter": r2(g.meter), "tray": r2(g.tray), "grate": r2(g.grate), "plate": r2(g.plate),
		"radius": snappedf(g.radius, .01), "tray_spot": v2(g.tray_spot()), "grill_spot": v2(g.grill_spot()), "tap": r2(g.tap_button.get_rect()), "cancel": r2(g.cancel_button.get_rect()),
		"tuning": [g.PATTIES, g.SIDE_SECONDS, [g.BAND.x, g.BAND.y], g.TAP_SLOP, g.on_patty(g.patty_pos + Vector2(g.radius * 1.24, 0)), g.on_patty(g.patty_pos + Vector2(g.radius * 1.26, 0))]}
	print("GRILL_GEOMETRY ", JSON.stringify(out))
	s.reset_preview(); quit()
