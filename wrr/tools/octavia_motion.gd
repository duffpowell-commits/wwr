extends Node3D
## Octavia moving, close up: frames of every clip at every age, then the real home, photo and college scenes.
## Run: xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 844x390 \
##   res://tools/octavia_motion.tscn -- --out=<dir> [--only=teen/hug,home,...] [--frames=8] [--yaw=25]
## <age>_<clip>_<n>.png (square, for a contact sheet: tools/octavia/sheet.py), then home_*, photo_*, college_*.

var out := "user://octavia_motion"
var only := []
var frames := 8
var yaw := 25.0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
		if a.begins_with("--only="): only = Array(a.get_slice("=", 1).split(","))
		if a.begins_with("--frames="): frames = int(a.get_slice("=", 1))
		if a.begins_with("--yaw="): yaw = float(a.get_slice("=", 1))
	DirAccess.make_dir_recursive_absolute(out)
	await _clips()
	Game.save_path = "user://octavia_motion_save.json"
	Game.new_game()
	for s in [["baby", 2], ["toddler", 19], ["kid", 55], ["big_kid", 95], ["teen", 170]]:
		if wants("home_" + s[0]):
			await _home(s[0], s[1])
		if wants("photo_" + s[0]):
			await _photo(s[0], s[1])
	if wants("college"):
		await _college()
	print("OCTAVIA MOTION DONE")
	get_tree().quit()

func wants(what: String) -> bool:
	return only.is_empty() or only.any(func(o): return what.begins_with(o))

func _clips() -> void:
	var set_ := Node3D.new()
	add_child(set_)
	Look.world(set_, Color(.62, .66, .70), Color(.8, .8, .8), .6)
	Look.sun(set_, -40, -30, Color(1, .95, .85), 1.0)
	Look.flat(set_, Vector2(6, 6), Vector3.ZERO, Color(.55, .5, .48))
	var cam := Camera3D.new()
	cam.fov = 20
	set_.add_child(cam)
	for age in {"baby": "baby", "toddler": "toddler", "adolescent": "big_kid", "teen": "teen"}:
		var stage: String = {"adolescent": "big_kid"}.get(age, age)
		var n := Look.kid(set_, stage, Vector3.ZERO)
		var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var h := Look.octavia_height(stage)
		n.rotation_degrees.y = 180
		for clip in ap.get_animation_list():
			if not wants("%s/%s" % [age, clip]):
				continue
			for c in n.get_children():
				c.set_process(false)
			ap.play(clip)
			for i in frames:
				ap.seek(ap.get_animation(clip).length * i / frames, true)
				ap.pause()
				var r := deg_to_rad(yaw)
				if age == "baby":
					cam.position = Vector3(sin(r) * 1.3, 1.9, -1.3)
					cam.look_at(Vector3(0, .05, 0))
				else:
					var back := h * 3.1
					cam.position = Vector3(sin(r) * back, h * .75, cos(r) * back)
					cam.look_at(Vector3(0, h * .53, 0))
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				var w := img.get_width()
				var t := img.get_height()
				img = img.get_region(Rect2i((w - t) / 2, 0, t, t))
				img.save_png("%s/%s_%s_%02d.png" % [out, age, clip, i])
		n.free()
	set_.queue_free()

## Lets `seconds` of game time pass. Run with --fixed-fps 30 so a slow machine films the same thing a phone shows.
func _pass(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()

func _shoot(name_: String, close := Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if close.has_area():
		img = img.get_region(close)
	img.save_png("%s/%s.png" % [out, name_])

func _scene(path: String, data := {}) -> Node:
	var s: Node = load(path).new()
	s.set("main", self)
	s.set("data", data)
	add_child(s)
	return s

func _hide_ui(s: Node) -> void:
	for c in s.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false

## Home: the game's own view, then a camera on her while she idles and while she says hello.
func _home(stage: String, day: int) -> void:
	Game.debug_jump(day)
	var home := _scene("res://scenes/home.gd")
	await _pass(1.5)
	await _shoot("home_%s_game" % stage)
	_hide_ui(home)
	var oc: Node3D = home.find_child("Octavia", true, false)
	var cam := Camera3D.new()
	cam.fov = 40
	home.add_child(cam)
	var h := Look.octavia_height(stage)
	var at := oc.global_position + Vector3(0, .15 if stage == "baby" else h * .55, 0)
	cam.global_position = at + (Vector3(.35, 1.0, 1.1) if stage == "baby" else Vector3(h * .8 + .6, h * .25, h * 1.2 + .8))
	cam.look_at(at)
	cam.make_current()
	var moves: Node = Look.OctaviaMoves.on(oc)
	for i in 4:
		await _shoot("home_%s_%d" % [stage, i])
		await _pass(.9)
	if moves and moves.can("wave"):
		moves.act("wave")
		await _pass(1.1)
		await _shoot("home_%s_wave" % stage)
	remove_child(home)
	home.queue_free()
	await get_tree().process_frame

## The milestone: a run-up of frames, and the picture that really lands on the fridge.
func _photo(stage: String, day: int) -> void:
	Game.debug_jump(day)
	var ms := _scene("res://scenes/milestone.gd", {"event": "octavia_motion", "title": "PHOTO", "caption": "x"})
	for i in 5:
		await _pass(.72)
		await _shoot("photo_%s_%d" % [stage, i])
	while ms.photo_path == "":
		await get_tree().process_frame
	Image.load_from_file(ms.photo_path).save_png("%s/photo_%s_fridge.png" % [out, stage])
	remove_child(ms)
	ms.queue_free()
	await get_tree().process_frame

## The first day of college, a frame every .6 s until she's back in the middle.
func _college() -> void:
	Game.debug_jump(Cal.college_day())
	var cr := _scene("res://scenes/credits.gd")
	await _pass(.4)
	await _shoot("college_game")
	_hide_ui(cr)
	var cam := Camera3D.new()
	cam.fov = 40
	cam.position = Vector3(0, 1.6, 4.9)
	cr.add_child(cam)
	cam.look_at(Vector3(0, .95, 1))
	cam.make_current()
	for i in 39:
		await _shoot("college_%02d" % i)
		await _pass(.6)
	remove_child(cr)
	cr.queue_free()

## Scenes call these on their router; this never leaves the room.
func advance() -> void:
	pass
func goto(_scene_: String, _data := {}) -> void:
	pass
