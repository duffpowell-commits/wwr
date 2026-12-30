extends Node3D
## Duff with each thing in his hands: standing, walking, then the swing and the smash moment by moment, one row each.
## godot ... res://tools/held_lab.tscn -- --kind=chair --out=x.png [--turn=1.2]
func _ready() -> void:
	var kind := "chair"; var out := "/tmp/held.png"; var turn := 1.1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kind="): kind = a.get_slice("=", 1)
		if a.begins_with("--out="): out = a.get_slice("=", 1)
		if a.begins_with("--turn="): turn = float(a.get_slice("=", 1))
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(.55, .6, .65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE
	add_child(env)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 7.6; add_child(cam)
	cam.position = Vector3(0, 0, 12); cam.make_current()
	var rows := [[["idle", 0.0, 0.0], ["idle", 0.0, -1.1], ["idle", 0.0, 2.2], ["walking", .2, 0.0], ["walking", .6, 0.0], ["running", .15, 0.0], ["running", .4, 0.0]],
		range(7).map(func(i): return ["swing", [.0, .18, .28, .375, .46, .56, .8][i], 0.0]), range(7).map(func(i): return ["smash", [.0, .2, .32, .45, .55, .74, .9][i], 0.0])]
	for r in 3:
		for c in 7:
			var a: Node3D = Art.actor(self, "duff", 1.7)
			a.position = Vector3((c - 3) * 1.85, 1.6 - r * 2.5, 0)
			a.arm(kind, Art.prop({"chair": "chair_folded"}.get(kind, kind)))
			a.face(PI + turn + rows[r][c][2])
			a.hold(rows[r][c][0], rows[r][c][1])
	for i in 5: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
