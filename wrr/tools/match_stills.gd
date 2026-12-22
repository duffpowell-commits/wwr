extends Node
## Stills for the kitchen style match, taken with whatever set the kitchen scene builds.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 res://tools/match_stills.tscn -- --out=<dir> [--ink=<k>]
## Prints DRAWS for the game camera's own frame.
var out := "user://stills"
var ink := 0.0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
		if a.begins_with("--ink="): ink = float(a.get_slice("=", 1))
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_path = "user://match_stills_save.json"
	Game.new_game()
	Look.lite = OS.get_cmdline_user_args().has("--lite")
	var s = load("res://scenes/kitchen.gd").new()
	s.main = self
	add_child(s)
	if ink > 0:  # try one weight, sized against the screen's height, on every inked model
		for w in Look._ink_mats:
			if w < 2.5:  # props only, the people keep theirs
				Look._ink_mats[w].set_shader_parameter("width_px", ink * get_window().size.y / 390.0)
	await get_tree().create_timer(1.0).timeout
	for c in s.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	s.k.stations.plate_a.plate = ["bun", "patty", "lettuce"]
	await shot("kitchen")
	print("DRAWS ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" PRIMS ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	if get_window().size.x < 1000:
		count(s)
	s.k.stations.grill.item = "patty_raw"
	s.k.stations.fryer.item = "fries"
	await shot("kitchen_cooking")
	s.duff.visible = false
	for c in [["close_right", Vector3(2.7, 4.6, 3.4), Vector3(4.05, .5, -.5), 42], ["close_front", Vector3(.4, 4.0, 7.6), Vector3(.4, .6, 2.6), 46],
			["close_chop", Vector3(-2.6, 3.4, 3.4), Vector3(-4.0, .6, -.2), 40]]:
		s.cam.position = c[1]
		s.cam.look_at(c[2])
		s.cam.fov = c[3]
		await shot(c[0])
	get_tree().quit()

func shot(n: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(n + ".png"))

func after_shift() -> void:
	pass

## Triangles and draw surfaces (ink passes included) under each child of the kitchen.
func count(s: Node) -> void:
	var names := {}
	for id in s.station_nodes:
		names[s.station_nodes[id].root] = id
	for c in s.get_children():
		var tris := 0
		var draws := 0
		var list := c.find_children("*", "MeshInstance3D", true, false)
		if c is MeshInstance3D:
			list.append(c)
		for m: MeshInstance3D in list:
			if m.mesh == null or not m.is_visible_in_tree():
				continue
			for i in m.mesh.get_surface_count():
				var a := m.mesh.surface_get_arrays(i)
				var n: int = (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
				var mat := m.get_active_material(i)
				var passes := 2 if mat and mat.next_pass else 1
				tris += n * passes
				draws += passes
		if draws > 0:
			print("PIECE %s draws=%d tris=%d at=%s" % [names.get(c, c.name), draws, tris, str(c.position) if c is Node3D else ""])
