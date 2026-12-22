extends Node
## Stills of the fryer (models/props/wrr/fryer.glb) in the game's own look: alone from a few angles, beside
## KayKit's stove and counter, and close up in the real kitchen at the game camera's angle.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x720 res://tools/fryer_stills.tscn -- --out=<dir>

const FRYER := "res://models/props/wrr/fryer.glb"
const KK := "res://models/props/kaykit/"
var out := "user://stills"

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	Look.lite = false
	var s := Node3D.new()
	add_child(s)
	Look.world(s, Color(.36, .34, .4), Color(.8, .76, .78), .6)  # the kitchen's lights
	Look.sun(s, -62, -18, Color(1, .96, .9), 1.05)
	Look.lamp(s, Vector3(0, 3.2, 0), Color(1, .85, .6), 1.0, 9.0)
	Look.box(s, Vector3(12, .2, 9), Vector3(0, -.1, 0), Color(.42, .4, .44), false)
	var cam := Camera3D.new()
	cam.fov = 32
	s.add_child(cam)
	cam.make_current()
	var f := Look.model(s, FRYER, Vector3.ZERO, 0, 1.0, {}, 1.3)
	for shot in [["front", Vector3(0, 1.5, 3.9)], ["left", Vector3(-2.4, 2.1, 2.8)], ["right", Vector3(2.4, 2.1, 2.8)],
			["game_angle", Vector3(-1.4, 3.2, 2.6)], ["top", Vector3(0, 4.3, .9)], ["back", Vector3(-2.2, 2.4, -3.0)]]:
		cam.position = shot[1]
		cam.look_at(Vector3(0, .62, .05))
		await _shot("fryer_" + shot[0])
	f.position.x = 0
	Look.model(s, KK + "stove_single.gltf", Vector3(-1.45, 0, 0), 0, Vector3(.5, .9, .5), {"@atlas": {}}, 2.0, true)
	Look.model(s, KK + "kitchencounter_straight_A.gltf", Vector3(1.45, 0, 0), 0, Vector3(.5, .9, .5), {"@atlas": {}}, 2.0, true)
	cam.position = Vector3(-.6, 3.4, 5.4)
	cam.look_at(Vector3(0, .5, .1))
	await _shot("lineup")
	s.queue_free()
	await _kitchen()
	get_tree().quit()

func _shot(n: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(n + ".png"))
	print("STILL ", n)

## The real kitchen scene at the game camera's height, distance and angle. `kitchen` is the game camera
## untouched; `kitchen_fryer` slides it sideways to the fryer (upright, the game camera's frame is too
## narrow to reach that station); `kitchen_frying` and `kitchen_done` add raw and cooked fries.
func _kitchen() -> void:
	Game.save_path = "user://stills_save.json"
	Game.new_game()
	Look.lite = false
	var s = load("res://scenes/kitchen.gd").new()
	s.main = self
	add_child(s)
	await get_tree().create_timer(1.0).timeout
	for c in s.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	await _shot("kitchen")
	var size := get_viewport().get_visible_rect().size
	s.cam.position.x = 4.2 if size.y > size.x else 2.2
	await _shot("kitchen_fryer")
	s.k.stations.fryer.item = "fries_raw"
	await _shot("kitchen_frying")
	s.k.stations.fryer.item = "fries"
	await _shot("kitchen_done")

func after_shift() -> void:
	pass
