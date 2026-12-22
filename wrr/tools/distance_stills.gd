extends Node
## People at the distance a phone shows them, HUD on, the same frozen moment twice: as the game is, and with the ink
## kept off everybody's creases (`behind`, on for Octavia only today).
## xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --rendering-driver opengl3 --resolution 2340x1080 res://tools/distance_stills.tscn -- --out=<dir>
func _ready() -> void:
	var out := "/tmp/dist"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	Look.lite = false
	Game.save_path = "user://distance_stills.json"
	Game.new_game()
	Game.day = 3
	for sc in [["kitchen", {}], ["street", {"enc": "dine_dash"}]]:
		var s = load("res://scenes/%s.gd" % sc[0]).new()
		s.set("main", self)
		s.set("data", sc[1])
		add_child(s)
		for b in s.find_children("*", "Button", true, false):
			if b.text in ["START SHIFT", "PUT 'EM UP"]: b.pressed.emit()
		if sc[0] == "kitchen":
			s.k.chef = Vector2(.8, .3)
			s.k.facing = Vector2(.3, 1).normalized()
		await get_tree().create_timer(.9).timeout
		s.process_mode = Node.PROCESS_MODE_DISABLED
		await snap("%s/%s_now.png" % [out, sc[0]])
		for mi in s.find_children("*", "MeshInstance3D", true, false):
			for i in mi.get_surface_override_material_count() if mi.skin else 0:
				var m = mi.get_surface_override_material(i)
				if m and m.next_pass:
					m.next_pass = Look.ink(m.next_pass.get_shader_parameter("width_px"), .06)
		await snap("%s/%s_clear.png" % [out, sc[0]])
		s.free()
	get_tree().quit()

func snap(path: String) -> void:
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func goto(_a, _b := {}) -> void: pass
func advance() -> void: pass
func after_shift() -> void: pass
