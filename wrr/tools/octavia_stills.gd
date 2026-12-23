extends Node
## In-game stills of Octavia at every calendar stage, for Duff's look at her models in the real scenes.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 res://tools/octavia_stills.tscn -- --out=<dir>
## Per stage: <stage>_home.png (the game camera, HUD hidden) and <stage>_close.png (a camera on her).
## Plus milestone_baby.png (the $100 photo set, her bouncer) and credits_college.png (the credits shot).
## Prints "OCTAVIA STILLS PASS <n>" when every still was saved.

const SHOTS := [["baby", 2], ["toddler", 19], ["kid", 55], ["big_kid", 95], ["teen", 170]]

var saved := 0

func _ready() -> void:
	var out := "user://octavia_stills"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_path = "user://octavia_stills_save.json"
	Game.new_game()
	for s in SHOTS:
		Game.debug_jump(s[1])
		print("STAGE %s on day %d: %s" % [s[0], s[1], Cal.stage(Game.day)])
		var home = load("res://scenes/home.gd").new()
		home.set("main", self)
		add_child(home)
		await get_tree().create_timer(2.5).timeout
		await _shoot(home, out.path_join("%s_home.png" % s[0]))
		var oc: Node3D = home.find_child("Octavia", true, false)
		if oc:
			var cam := Camera3D.new()
			cam.fov = 40
			home.add_child(cam)
			var h: float = Look.octavia_height(s[0])
			var at: Vector3 = oc.global_position + Vector3(0, .35 if s[0] == "baby" else h * .55, 0)
			# from the room side (+X), so Duff at the morning spawn isn't in the way; the baby from above the crib
			cam.global_position = at + (Vector3(.5, 1.1, .7) if s[0] == "baby" else Vector3(h * 1.1 + .7, h * .2, h * .9 + .5))
			cam.look_at(at)
			cam.make_current()
			await _shoot(home, out.path_join("%s_close.png" % s[0]))
		remove_child(home)
		home.queue_free()
		await get_tree().process_frame
	Game.debug_jump(2)
	var ms = load("res://scenes/milestone.gd").new()
	ms.set("main", self)
	ms.set("data", {"m": 100})
	add_child(ms)
	await get_tree().create_timer(2.5).timeout
	await _shoot(ms, out.path_join("milestone_baby.png"))
	remove_child(ms)
	ms.queue_free()
	Game.debug_jump(Cal.college_day())
	var cr = load("res://scenes/credits.gd").new()
	cr.set("main", self)
	add_child(cr)
	await get_tree().create_timer(2.5).timeout
	await _shoot(cr, out.path_join("credits_college.png"))
	print("OCTAVIA STILLS PASS %d" % saved if saved == 12 else "OCTAVIA STILLS FAIL %d" % saved)
	get_tree().quit()

func _shoot(scene: Node, path: String) -> void:
	for c in scene.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if get_viewport().get_texture().get_image().save_png(path) == OK:
		saved += 1
		print("STILL ", path)

## Scenes call these on their router; stills never leave the room.
func advance() -> void:
	pass
func goto(_scene: String, _data := {}) -> void:
	pass
