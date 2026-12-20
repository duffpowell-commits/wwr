extends Node
## Clean stills of the code-built rooms for the art pass (no HUD, no cards), at phone size.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x540 res://tools/room_stills.tscn -- --out=<dir> --rooms=training,kitchen
## Saves <dir>/<room>.png per room. A room is "<scene>" or "street:<set>" (the Pit, the civic center...).

func _ready() -> void:
	var out := "user://stills"
	var rooms := PackedStringArray(["training"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.get_slice("=", 1)
		elif a.begins_with("--rooms="):
			rooms = a.get_slice("=", 1).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_path = "user://stills_save.json"
	Game.new_game()
	for room in rooms:
		var scene := room.get_slice(":", 0)
		var data := {}
		if room.contains(":"):
			data = {"set": room.get_slice(":", 1)}
		var s = load("res://scenes/%s.gd" % scene).new()
		s.set("main", self)
		s.set("data", data)
		add_child(s)
		await get_tree().create_timer(2.0).timeout
		for c in s.find_children("*", "CanvasLayer", true, false):
			(c as CanvasLayer).visible = false
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var path := out.path_join(room.replace(":", "_") + ".png")
		get_viewport().get_texture().get_image().save_png(path)
		print("STILL ", path)
		if s is Node3D:  # plus a wide look at the whole set, so placement can be reviewed
			var wide := Camera3D.new()
			wide.fov = 55
			s.add_child(wide)
			wide.position = Vector3(0, 7.5, 11.5)
			wide.look_at(Vector3(0, .5, -1))
			wide.make_current()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			path = out.path_join(room.replace(":", "_") + "_wide.png")
			get_viewport().get_texture().get_image().save_png(path)
			print("STILL ", path)
		remove_child(s)
		s.queue_free()
		await get_tree().process_frame
	get_tree().quit()

## Scenes call these on their router; stills never leave the room.
func advance() -> void:
	pass
func goto(_scene: String, _data := {}) -> void:
	pass
