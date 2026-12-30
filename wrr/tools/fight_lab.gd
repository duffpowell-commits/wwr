extends Node3D
## One body, one row for each clip, ten moments of it, from the side. --who=duff --clips=dodge,sweep --out=x.png [--turn=1.4]
func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var who := "duff"; var clips := []; var out := "/tmp/fight.png"; var turn := 1.35
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="): who = a.get_slice("=", 1)
		if a.begins_with("--clips="): clips = Array(a.get_slice("=", 1).split(","))
		if a.begins_with("--out="): out = a.get_slice("=", 1)
		if a.begins_with("--turn="): turn = float(a.get_slice("=", 1))
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(.55, .6, .65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE
	add_child(env)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = clips.size() * 2.35; add_child(cam)
	cam.position = Vector3(0, 0, 14); cam.make_current()
	for r in clips.size():
		var y := (clips.size() / 2.0 - r) * 2.35 - 2.05
		for c in 10:
			var a: Node3D = Art.actor(self, who, 1.5)
			FightReactions.teach(a, who)
			a.position = Vector3((c - 4.5) * 1.9, y, 0)
			a.face(PI + turn)
			var length: float = a.player.get_animation(a.named(clips[r])).length
			a.hold(clips[r], length * c / 9.0)
			var floor_ := Look.box(self, Vector3(1.6, .02, .4), Vector3(a.position.x, y - .02, 0), Color(.3, .3, .35), false)
		var l := Look.label(self, clips[r], Vector3(-9.2, y + 1.9, 1), 30, Color.WHITE); l.pixel_size = .006
	for i in 5: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
