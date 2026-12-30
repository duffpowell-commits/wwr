extends Node3D
## The cast side by side, each in their own idle. godot ... res://tools/idle_lab.tscn -- --who=a,b,c --out=x.png [--at=0.0] [--old] [--cols=12]
func _ready() -> void:
	var who := []; var out := "/tmp/idles.png"; var at := 0.0; var old := false; var cols := 12; var turn := .5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="): who = Array(a.get_slice("=", 1).split(","))
		if a.begins_with("--out="): out = a.get_slice("=", 1)
		if a.begins_with("--at="): at = float(a.get_slice("=", 1))
		if a.begins_with("--cols="): cols = int(a.get_slice("=", 1))
		if a.begins_with("--turn="): turn = float(a.get_slice("=", 1))
		if a == "--old": old = true
	if who.is_empty():
		who = Art.data().characters.keys().filter(func(k): return k != "octavia")
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(.55, .6, .65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE
	add_child(env)
	var rows := ceili(who.size() / float(cols))
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; add_child(cam)
	cam.size = maxf(rows * 2.25, cols * 1.35 * get_viewport().get_visible_rect().size.y / get_viewport().get_visible_rect().size.x)
	cam.position = Vector3(0, 0, 12); cam.make_current()
	for i in who.size():
		var a: Node3D = Art.actor(self, who[i], 1.7)
		a.position = Vector3((i % cols - (cols - 1) / 2.0) * 1.35, ((rows - 1) / 2.0 - i / cols) * 2.25 - .85, 0)
		a.face(PI + turn)
		if old: a.idle_animation = "rig/idle"
		a.player.play(a.idle_animation, 0)  # no blend: at speed 0 it would never finish
		a.player.seek(fmod(at, a.player.current_animation_length), true)
		a.player.speed_scale = 0
		var l := Look.label(self, who[i], a.position + Vector3(0, -.14, .5), 28, Color.WHITE)
		l.pixel_size = .004
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
