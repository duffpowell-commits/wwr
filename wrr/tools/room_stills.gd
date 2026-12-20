extends Node
## Clean stills of the code-built rooms for the art pass (no HUD, no cards), at phone size.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x540 res://tools/room_stills.tscn -- --out=<dir> --rooms=training,kitchen
## Saves <dir>/<room>.png per room. A room is "<scene>" or "street:<encounter id>" (its set: the Pit, the civic center...).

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
	Look.lite = false  # full quality (outlines, shadows), whatever the saved settings say
	for room in rooms:
		var scene := room.get_slice(":", 0)
		var data := {}
		if room.contains(":"):
			data = {"enc": room.get_slice(":", 1)}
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
		if s.has_method("_item"):  # the kitchen: every food state in a row, at the game camera's zoom
			var row := [["patty_raw"], ["patty"], ["patty_burnt"], ["fries_raw"], ["fries"], ["fries_burnt"], ["bun"],
				["lettuce_raw"], ["lettuce"], ["plate", []], ["plate", ["bun", "patty"]], ["plate", ["bun", "patty", "lettuce", "fries"]]]
			for i in row.size():
				var it: Node3D = s._item(row[i][0], row[i][1] if row[i].size() > 1 else [])
				it.position = Vector3(-4.4 + i * .8, .9, 1.6)
				s.add_child(it)
				var tag := Look.label(s, row[i][0] + ("+" + str(row[i][1].size()) if row[i].size() > 1 else ""), Vector3(-4.4 + i * .8, .55, 2.1), 28, Color.WHITE)
				tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			var close := Camera3D.new()
			close.fov = 44
			s.add_child(close)
			close.position = Vector3(0, 4.2, 6.2)
			close.look_at(Vector3(0, .9, 1.6))
			close.make_current()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			path = out.path_join(room + "_food.png")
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
