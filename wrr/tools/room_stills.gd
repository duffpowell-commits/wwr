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
		if s.has_method("_item"):  # the kitchen: every food state, labelled, at phone size
			await _food_shots(s, out)
		remove_child(s)
		s.queue_free()
		await get_tree().process_frame
	get_tree().quit()

## The kitchen's food states, made by the game's own Kitchen._item(), on a steel counter with the room's
## 3D station labels and the cast hidden, so nothing overlaps. Three shots, each named for the window
## size it was rendered at (run once per phone size: --resolution 844x390, then 390x844):
##   kitchen_food_game_<w>x<h>    the six cook states at the real game camera (true in-game size)
##   kitchen_food_states_<w>x<h>  the same six, closer (game camera angle, nearer), one label each
##   kitchen_food_build_<w>x<h>   bun, lettuce and the plate stages, same framing
## Labels are 2D text under each item, so they never collide with each other or the set.
const FOOD_STATES := [["patty_raw", "PATTY\nRAW"], ["patty", "PATTY\nCOOKED"], ["patty_burnt", "PATTY\nBURNT"],
	["fries_raw", "FRIES\nRAW"], ["fries", "FRIES\nCOOKED"], ["fries_burnt", "FRIES\nBURNT"]]
const FOOD_BUILD := [["bun", "BUN"], ["lettuce_raw", "LETTUCE\nWHOLE"], ["lettuce", "LETTUCE\nCHOPPED"],
	["plate", "PLATE\nEMPTY", []], ["plate", "BUN +\nPATTY", ["bun", "patty"]], ["plate", "FULL\nORDER", ["bun", "patty", "lettuce", "fries"]]]

func _food_shots(s: Node3D, out: String) -> void:
	var size := get_viewport().get_visible_rect().size
	var tall := size.y > size.x
	var tag := "%dx%d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y]
	for c in s.find_children("*", "Label3D", true, false):
		(c as Label3D).visible = false
	for c in s.get_children():  # the cast (Duff, Sonny) would stand in the shot
		if c is Node3D and c.has_method("face"):
			(c as Node3D).visible = false
	var game_cam: Camera3D = s.get("cam")
	var pitch_dir := (Vector3(0, 0, -.2) - Vector3(0, 8.6, 8.0)).normalized()  # the game camera's angle
	# 1) the real game camera, six cook states on a counter in the middle of the floor
	await _food_row(s, FOOD_STATES, Vector3(0, 0, 1.2), 3 if tall else 6, .75, game_cam, null, out.path_join("kitchen_food_game_" + tag + ".png"), size,
		"GAME CAMERA, TRUE SIZE\n" + ("PATTY RAW / COOKED / BURNT\nFRIES RAW / COOKED / BURNT" if tall else "LEFT TO RIGHT: PATTY RAW, COOKED, BURNT · FRIES RAW, COOKED, BURNT"))
	# 2) + 3) closer, same angle: 2 columns upright, 3 sideways
	for pair in [[FOOD_STATES, "states"], [FOOD_BUILD, "build"]]:
		var cols := 2 if tall else 3
		var close := Camera3D.new()
		close.fov = 44
		s.add_child(close)
		await _food_row(s, pair[0], Vector3(0, 0, 1.2), cols, 1.0, close, pitch_dir, out.path_join("kitchen_food_%s_%s.png" % [pair[1], tag]), size)
		close.queue_free()

## Lays `items` out in a grid on a steel counter centred at `centre`, frames it with `cam` (moved back
## along `dir` until the grid fits, unless dir is null), labels each item in 2D and saves `path`.
## With a `legend`, the items get no labels of their own (too small at the real game camera) and
## the legend is printed along the bottom instead.
func _food_row(s: Node3D, items: Array, centre: Vector3, cols: int, gap: float, cam: Camera3D, dir, path: String, size: Vector2, legend := "") -> void:
	var rows := int(ceil(items.size() / float(cols)))
	var top := 1.05  # a touch above the stations' tops (.9), so a deep grid swallows any it covers
	var holder := Node3D.new()
	s.add_child(holder)
	var w := cols * gap
	var gz := gap * (1.0 if legend != "" else 1.5)  # rows further apart, so each row's labels have room
	var d := rows * gz
	Look.box(holder, Vector3(w + .2, top, d + .2), centre + Vector3(0, top / 2, 0), Color(.4, .43, .48))
	var spots := []
	for i in items.size():
		var p := centre + Vector3((i % cols - (cols - 1) / 2.0) * gap, top, (i / cols - (rows - 1) / 2.0) * gz)
		var it: Node3D = s._item(items[i][0], items[i][2] if items[i].size() > 2 else [])
		it.position = p
		holder.add_child(it)
		spots.append(p)
	if dir != null:  # fit the grid: back off along the game camera's angle
		var vf := deg_to_rad(cam.fov) / 2.0
		var hf := atan(tan(vf) * size.x / size.y)
		var dist := maxf((w / 2.0 + .3) / tan(hf), (d * .38 + .4) / tan(vf)) + .6
		cam.position = centre + Vector3(0, top, 0) - (dir as Vector3) * dist
		cam.look_at(centre + Vector3(0, top + .05, 0))
	cam.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	var fs := clampi(int(minf(size.x, size.y) / (18.0 if size.y > size.x else 22.0)), 14, 32)
	if legend != "":
		var lg := Ui.label(layer, legend, fs, Color.WHITE, 7)
		lg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lg.custom_minimum_size = Vector2(size.x, 0)
		lg.position = Vector2(0, size.y - fs * (legend.count("\n") + 1) * 1.5 - 10)
	for i in (0 if legend != "" else items.size()):
		var at := cam.unproject_position(spots[i] + Vector3(0, 0, gap * .26))
		var l := Ui.label(layer, items[i][1], fs, Color.WHITE, 7)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(size.x / cols, 0)
		l.position = Vector2(at.x - size.x / cols / 2.0, at.y)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("STILL ", path)
	layer.queue_free()
	holder.queue_free()
	await get_tree().process_frame

## Scenes call these on their router; stills never leave the room.
func advance() -> void:
	pass
func goto(_scene: String, _data := {}) -> void:
	pass
