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
