extends Node3D
## Every hit reaction (scripts/reaction.gd), one row each, the first half second left to right, so they can be looked at one by one.
## godot ... --fixed-fps 24 res://tools/reaction_lab.tscn -- --out=x.png [--who=mr_silk] [--part=0|1]
const SHOW := [["jab", Vector2(0, -1), .45, .5, false], ["hook", Vector2(-.5, -.8), 1.0, -1.0, false], ["kick to the body", Vector2(0, -1), 1.0, 0.0, true],
	["from behind", Vector2(0, 1), .8, 0.0, false], ["from his left", Vector2(-1, 0), .8, -.5, false], ["stumble"], ["winded"], ["cower"]]

func _ready() -> void:
	var out := "/tmp/reactions.png"; var who := "mr_silk"; var part := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
		if a.begins_with("--who="): who = a.get_slice("=", 1)
		if a.begins_with("--part="): part = int(a.get_slice("=", 1))
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(.55, .6, .65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE
	add_child(env)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 9.6; add_child(cam)
	cam.position = Vector3(0, 3, 12); cam.look_at(Vector3(0, 0, 0)); cam.make_current()
	for r in 4:
		var s: Array = SHOW[part * 4 + r]
		for k in 10:
			var a: Node3D = Art.actor(self, who, 1.7)
			a.position = Vector3((k - 4.5) * 1.65, (.9 - r) * 2.3 , 0)
			a.face(PI + 1.0)
			a.player.speed_scale = 0
			if s.size() > 1: a.react.jolt(s[1], s[2], s[3], s[4])
			else: a.react.stand(s[0])
			a.react.step(k * .05)
			a.react.frozen = true
	for i in 5: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
