extends SceneTree
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(label: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func run() -> void:
	var s = load("res://day_scene.tscn").instantiate(); s.storage_path = "user://motion_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	while not s.active: await physics_frame
	for speed in [.4, 1.3, 2.6]:
		s.update_locomotion(speed) if s.has_method("update_locomotion") else s.actor.move_at(speed)
		check("walk at %.2f m/s" % speed,s.actor.current == "walking")
		check("stride speed matched %.2f" % speed,absf(s.actor.ground["walking"] * s.actor.player.speed_scale-speed) < .04)
	s.update_locomotion(0.0) if s.has_method("update_locomotion") else s.actor.move_at(0.0)
	check("idle on stop",s.actor.current == "idle" and is_equal_approx(s.actor.player.speed_scale,1.0))
	var outfit = load("res://kitchen_outfit.gd"); outfit.apply(s.actor)
	var apron = s.actor.get_meta("line_cook_apron")
	check("apron is directly skinned",apron is MeshInstance3D and apron.get("skin") != null)
	if apron is MeshInstance3D:
		var arrays = apron.mesh.surface_get_arrays(0)
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var valid: bool = weights.size() == arrays[Mesh.ARRAY_VERTEX].size()*4 and weights.size() == bones.size()
		var influences := {}
		for i in range(0,weights.size(),4):
			var sum := 0.0
			for n in 4:
				sum += weights[i+n]
				valid = valid and weights[i+n] >= 0.0 and bones[i+n] < apron.skin.get_bind_count()
				if weights[i+n] > .001: influences[bones[i+n]] = true
			valid = valid and absf(sum-1.0) < .001
		check("apron has four normalized bone weights",valid)
		check("apron uses torso hips and both upper legs",influences.size() == 4)
	outfit.remove(s.actor); await process_frame
	check("outfit removal clears metadata",not s.actor.has_meta("line_cook_apron"))
	quit(failures)
