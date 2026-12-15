extends SceneTree
## Frontage approach (T-063 fix round 1): walking along each storefront at sidewalk distance, from either side,
## must offer that door's Use prompt. Headless-safe.
var fails := 0
func _initialize() -> void: call_deferred("run")
func check(msg: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok: fails += 1
func run() -> void:
	var p: PackedScene = load("res://town_scene.tscn"); var s = p.instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	for i in 60:
		if s.active: break
		await physics_frame
	await physics_frame; s.reset_preview(); await physics_frame
	s.loop.choose("ready"); s.sync_zone(); await physics_frame
	for id in ["t_door_home","t_door_fork","t_door_grocery","t_door_cafe","t_door_club"]:
		var door: Vector3 = s.ORIGINS.street + s.Geo.world(s.street_door(id))
		for side in [-1.0,1.0]:
			# the Club's frontage strip is narrow (the Pharmacy stands 1.5 m south of it), so its lanes are tighter
			for lane in ([1.0,1.3] if id == "t_door_club" else [1.3,1.9]):
				s.set_zone("street",Vector3(door.x + side * 6.0,0,minf(door.z + lane,s.ORIGINS.street.z + 18.5))); await physics_frame; await physics_frame
				var hit := false
				for k in 300:
					s.stick = Vector2(-side,0); await physics_frame
					if s.nearest_spot() == id: hit = true; break
				s.stick = Vector2.ZERO; await physics_frame; await physics_frame
				check("%s offered walking along the frontage from the %s at %.1f m out" % [id,"west" if side < 0 else "east",lane],hit and s.prompt.visible)
	print("DOORS: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
