extends Node3D
## Octavia moving, close up: frames of every clip at every age, then the real home, photo and college scenes.
## Run: xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 844x390 \
##   res://tools/octavia_motion.tscn -- --out=<dir> [--only=teen/hug,home,...] [--frames=8] [--yaw=25]
## --check (headless, --fixed-fps 30): no pictures, PASS / FAIL lines on what she does in the real scenes (test_octavia_scenes).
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
	if "--check" in OS.get_cmdline_user_args():
		await _check()
		print("OCTAVIA MOTION DONE")
		get_tree().quit()
		return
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
	cam.fov = 22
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
	_hide_ui(home)  # the words cover her corner of the room
	await _shoot("home_%s_game" % stage)
	var oc: Node3D = home.find_child("Octavia", true, false)
	var cam := Camera3D.new()
	cam.fov = 30 if stage == "baby" else 40
	home.add_child(cam)
	var h := Look.octavia_height(stage)
	var at := oc.global_position + Vector3(0, .15 if stage == "baby" else h * .55, 0)
	cam.global_position = at + (Vector3(.1, 1.75, .35) if stage == "baby" else Vector3(h * .8 + .6, h * .25, h * 1.2 + .8))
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

func _says(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)

## The clip that is really playing on her right now, and whether her bones are off their rest.
func _playing(oc: Node) -> String:
	var ap := oc.find_child("AnimationPlayer", true, false) as AnimationPlayer if oc else null
	return ap.current_animation if ap and ap.is_playing() else ""

func _hand(oc: Node) -> Vector3:
	var sk := oc.find_child("Skeleton3D", true, false) as Skeleton3D
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LeftHand")).origin if sk else Vector3.ZERO

func _check() -> void:
	Game.save_path = "user://octavia_motion_save.json"
	Game.photo_path = "user://octavia_motion_photo_"
	Game.new_game()
	for s in [["baby", 2], ["toddler", 19], ["kid", 55], ["big_kid", 95], ["teen", 170]]:
		Game.debug_jump(s[1])
		var home := _scene("res://scenes/home.gd", {"at": Vector2(3.0, -1.0)})
		await _pass(.5)
		var oc: Node3D = home.find_child("Octavia", true, false)
		var was := _hand(oc)
		var clip := _playing(oc)
		await _pass(1.3)
		_says(clip == "idle" and _hand(oc).distance_to(was) > .002, "%s at home: she's in her idle, and it moves her (%s, hand %.3f m)" % [s[0], clip, _hand(oc).distance_to(was)])
		if s[0] != "baby":
			home.pos = Vector2(oc.global_position.x + 1.1, oc.global_position.z + 1.1)
			await _pass(.4)
			_says(_playing(oc) in ["wave", "bounce"], "%s at home: she says hello when he walks up (%s)" % [s[0], _playing(oc)])
			await _pass(4.0)
			_says(_playing(oc) == "idle", "%s at home: and goes back to her idle (%s)" % [s[0], _playing(oc)])
			var by_herself := false
			for i in 40:
				await _pass(.4)
				by_herself = by_herself or _playing(oc) in ["wave", "bounce"]
			_says(by_herself, "%s at home: and does it now and then with nobody asking" % s[0])
		remove_child(home)
		home.queue_free()
		await get_tree().process_frame
		var ms := _scene("res://scenes/milestone.gd", {"event": "octavia_motion", "title": "PHOTO", "caption": "x"})
		await _pass(4.0)   # when _run takes the picture
		oc = ms.find_child("Octavia", true, false)
		var want: String = {"baby": "idle", "toddler": "wave"}.get(s[0], "pose")
		var ap := oc.find_child("AnimationPlayer", true, false) as AnimationPlayer
		_says(_playing(oc) == want and (want != "pose" or ap.current_animation_position > 1.2), "%s in the photo: %s as the shutter goes (%s at %.1f s)" % [s[0], want, _playing(oc), ap.current_animation_position if ap and ap.is_playing() else -1.0])
		remove_child(ms)
		ms.queue_free()
		await get_tree().process_frame
	Game.debug_jump(Cal.college_day())
	var cr := _scene("res://scenes/credits.gd")
	await get_tree().process_frame
	var kid: Node3D = cr.family[1]
	var hugs := []
	var t := 0.0
	var held := -1.0
	while t < 30.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		var p := _playing(kid)
		if p.begins_with("hug"):
			var who := "Duff" if kid.position.distance_to(cr.family[0].position) < kid.position.distance_to(cr.family[2].position) else "Madison"
			var ap := kid.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if held < 0 or ap.current_animation_position < held:
				hugs.append([who, 0.0, 9.0])
			held = ap.current_animation_position
			hugs[-1][1] += get_process_delta_time()
			var them: Node3D = cr.family[0 if who == "Duff" else 2]
			hugs[-1][2] = minf(hugs[-1][2], _hand(kid).distance_to(them.global_position + Vector3(0, _hand(kid).y - them.global_position.y, 0)))
		else:
			held = -1.0
	_says(hugs.map(func(h): return h[0]) == ["Madison", "Duff", "Duff"], "college: she hugs Madison first, then Duff, then Duff again (%s)" % [hugs])
	_says(hugs.size() == 3 and hugs[2][1] > hugs[1][1] + 1.0, "college: the last one is longer")
	_says(hugs.size() == 3 and hugs.all(func(h): return h[2] < .32), "college: her hand comes round their back each time")
	_says(_playing(kid) in ["idle", "wave"], "college: and she ends up back between them (%s)" % _playing(kid))

## Scenes call these on their router; this never leaves the room.
func advance() -> void:
	pass
func goto(_scene_: String, _data := {}) -> void:
	pass
