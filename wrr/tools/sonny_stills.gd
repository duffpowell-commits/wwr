extends Node
## Sonny in the real kitchen and gym. Run: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390
## res://tools/sonny_stills.tscn -- --out=<dir> [--old]   (--old: the Marketplace Mike repaint, for before/after)
const RigActor = preload("res://rig_actor.gd")
var out := "user://stills"
var old := false
var tag := "new"
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
		if a == "--old": old = true
	if old:
		tag = "old"
		Art.data().characters.sonny = _old()
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_path = "user://sonny_stills_save.json"
	Game.new_game()
	Look.lite = false
	var s = load("res://scenes/kitchen.gd").new()
	s.main = self
	add_child(s)
	await get_tree().create_timer(.8).timeout
	for b in s.find_children("*", "Button", true, false):
		if (b as Button).text == "START SHIFT": (b as Button).pressed.emit()
	await get_tree().create_timer(1.2).timeout
	await _shot("kitchen_game")
	for c in s.find_children("*", "CanvasLayer", true, false): (c as CanvasLayer).visible = false
	var sonny: Node3D = s.find_child("Sonny", true, false)
	s.duff.position = Vector3(3.2, 0, -2.3); s.duff.face(atan2(.2, -1.0))
	s.set_process(false); s.set_physics_process(false)
	await get_tree().create_timer(.3).timeout
	# same angle as the game camera, moved in on Sonny and Duff
	s.cam.position = Vector3(3.9, 3.9, 2.0); s.cam.look_at(Vector3(3.9, 1.0, -3.2))
	await _shot("kitchen_close")
	s.cam.position = Vector3(3.3, 1.7, .5); s.cam.fov = 40; s.cam.look_at(Vector3(4.1, 1.15, -3.3))
	await _shot("kitchen_eye")
	remove_child(s); s.queue_free()
	await get_tree().process_frame
	var t = load("res://scenes/training.gd").new()
	t.main = self
	add_child(t)
	await get_tree().create_timer(.8).timeout
	for c in t.find_children("*", "CanvasLayer", true, false): (c as CanvasLayer).visible = false
	await _shot("gym")
	print("SONNY STILLS PASS ", tag)
	get_tree().quit()
func _old() -> Dictionary:
	return {"model": "mike", "skin": "res://models/sonny_skin.jpg", "height": 1.82}
func _shot(n: String) -> void:
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s.png" % [n, tag]))
func advance() -> void: pass
func goto(_s: String, _d := {}) -> void: pass
func after_shift() -> void: pass
