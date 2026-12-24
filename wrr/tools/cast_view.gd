extends Node
## Somebody up close: --who=the_expo --out=file.png [--level=0] (Duff's shape). Front, three quarters, side, back.
func _ready() -> void:
	var a := {}
	for x in OS.get_cmdline_user_args():
		a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var s := Node3D.new()
	add_child(s)
	Look.world(s, Color(.62, .66, .74), Color(.8, .78, .8), .6)
	Look.sun(s, -48, -28, Color(1, .96, .9), 1.05)
	var i := 0
	for yaw in [0, 40, 90, 180]:
		var n: Node3D = Art.duff(s, int(a.get("--level", "0")), 3.0) if a.get("--who") == "duff" else Art.actor(s, a["--who"], 3.0)
		n.position.x = -2.1 + i * 1.4
		n.face(PI + deg_to_rad(180 - yaw))
		i += 1
	var cam := Camera3D.new()
	s.add_child(cam)
	cam.fov = 26
	cam.position = Vector3(0, 1.0, 6.6)
	cam.look_at(Vector3(0, .95, 0))
	for f in 20:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a["--out"])
	get_tree().quit()
