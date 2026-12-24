extends Node
## Phone-size stills of the street fight sets, for before/after looks at the set dressing.
## WRR fights are landscape only (project.godot window/handheld/orientation=4, sensor landscape).
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 res://tools/street_stills.tscn -- --out=<dir>
## Per fight: <enc>_play.png (PUT 'EM UP pressed, HUD on, a second into the fight: the fight camera
## as a player sees it), <enc>_game.png (the fight camera at the start, HUD hidden) and <enc>_wide.png
## (a camera pulled back to show the whole set). Prints "STREET STILLS PASS <n>".

const FIGHTS := ["bus_stop", "bus_seat", "dine_dash", "porch_pirate", "league_10"]

var saved := 0

func _ready() -> void:
	var out := "user://street_stills"
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.get_slice("=", 1)
		if a.begins_with("--fights="):
			only = Array(a.get_slice("=", 1).split(","))
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_path = "user://street_stills_save.json"
	Game.new_game()
	for id in only if not only.is_empty() else FIGHTS:
		var st = load("res://scenes/street.gd").new()
		st.set("main", self)
		st.set("data", {"enc": id})
		add_child(st)
		await get_tree().create_timer(1.5).timeout
		await _shoot(st, out.path_join("%s_game.png" % id))
		for c in st.find_children("*", "CanvasLayer", true, false):
			(c as CanvasLayer).visible = true
		if not Ui.press(st, "PUT 'EM UP"):
			print("STREET STILLS: no PUT 'EM UP button on ", id)
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().save_png(out.path_join("%s_play.png" % id)) == OK:
			saved += 1
		st.set_process(false)  # freeze the fight for the wide shot
		var cam := Camera3D.new()
		cam.fov = 50
		st.add_child(cam)
		cam.position = Vector3(0, 5.5, 13.0)
		cam.look_at(Vector3(0, 1.6, -2.0))
		cam.make_current()
		await _shoot(st, out.path_join("%s_wide.png" % id))
		remove_child(st)
		st.queue_free()
		await get_tree().process_frame
	var want := FIGHTS.size() * 3
	print("STREET STILLS PASS %d" % saved if saved == want else "STREET STILLS FAIL %d" % saved)
	get_tree().quit()

func _shoot(scene: Node, path: String) -> void:
	for c in scene.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if get_viewport().get_texture().get_image().save_png(path) == OK:
		saved += 1
		print("STILL ", path)

## Scenes call these on their router; stills never leave the set.
func advance() -> void:
	pass
func goto(_scene: String, _data := {}) -> void:
	pass
