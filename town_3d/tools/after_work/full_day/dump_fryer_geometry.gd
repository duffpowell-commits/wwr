extends SceneTree
## Prints the fryer's input geometry (meter, rack, well, plate, basket spots, buttons) and every timing
## constant as one JSON line, so a later visual-only change can be diffed against this candidate.
func _initialize() -> void: call_deferred("run")
func r2(r: Rect2) -> Array: return [snappedf(r.position.x, .01), snappedf(r.position.y, .01), snappedf(r.size.x, .01), snappedf(r.size.y, .01)]
func v2(v: Vector2) -> Array: return [snappedf(v.x, .01), snappedf(v.y, .01)]
func run() -> void:
	var s = load("res://day_scene.tscn").instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	while not s.active: await physics_frame
	s.reset_preview(); for id in ["ready","travel","prep","wash","grill"]: s.loop.choose(id)
	s.sync_zone(); s.player.position = s.DAY_SPOTS.fryer[1]; s.refresh()
	for i in 4: await process_frame
	s.open_fryer()
	for i in 4: await process_frame
	var f = s.fryer
	var out := {"size": r2(Rect2(Vector2.ZERO, f.size)), "pos": v2(f.position), "area": r2(f.area), "meter": r2(f.meter), "rack": r2(f.rack), "well": r2(f.well), "plate": r2(f.plate),
		"radius": snappedf(f.radius, .01), "well_r": snappedf(f.well_r, .01), "basket_rack": v2(f.basket_size_for(false)), "basket_well": v2(f.basket_size_for(true)), "rack_spot": v2(f.rack_spot()), "fry_spot": v2(f.fry_spot()), "drain_spot": v2(f.drain_spot()),
		"tap": r2(f.tap_button.get_rect()), "cancel": r2(f.cancel_button.get_rect()),
		"baskets": f.BASKETS, "fry_seconds": f.FRY_SECONDS, "band": v2(f.BAND), "drain_seconds": f.DRAIN_SECONDS, "tap_slop": f.TAP_SLOP}
	print("FRYER_GEOMETRY ", JSON.stringify(out))
	s.reset_preview(); quit()
