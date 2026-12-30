extends Node3D
## One clip as a strip: who does what at 0, 1/8, 2/8 ... of it, seen from his left side a bit in front.
func _ready() -> void:
	var who := "mr_silk"; var clips := "ko,flyup,flail,hit"; var out := "/tmp/clips.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="): who = a.get_slice("=", 1)
		if a.begins_with("--clips="): clips = a.get_slice("=", 1)
		if a.begins_with("--out="): out = a.get_slice("=", 1)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(.55, .6, .65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE
	add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 30, 0); add_child(sun)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 9.0; add_child(cam)
	cam.position = Vector3(0, 6, 12); cam.look_at(Vector3(0, 0, 0)); cam.make_current()
	var row := 0
	for c in clips.split(","):
		for k in 9:
			var a: Node3D = Art.actor(self, who, 1.7)
			a.position = Vector3((k - 4) * 1.75, 0, (row - 1.2) * 3.0)
			a.face(PI + 1.0)
			a.player.play("rig/" + c, 0)
			a.player.seek(a.player.get_animation("rig/" + c).length * k / 8.001, true)
			a.player.speed_scale = 0
		row += 1
	for i in 6: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
