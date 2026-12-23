extends Node
## Everyone in rows beside Duff, same light and scale. --out= --ids=a,b,... (duff first)
func _ready() -> void:
	var out := "/tmp/lineup.png"; var ids := []
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="): out = x.get_slice("=", 1)
		if x.begins_with("--ids="): ids = Array(x.get_slice("=", 1).split(","))
	Look.lite = false
	var s := Node3D.new(); add_child(s)
	Look.world(s, Color(.62, .66, .74), Color(.8, .78, .8), .6)
	Look.sun(s, -48, -28, Color(1, .96, .9), 1.05)
	Look.box(s, Vector3(40, .2, 30), Vector3(0, -.1, 0), Color(.44, .43, .48), false)
	var cam := Camera3D.new(); s.add_child(cam); cam.make_current()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.62; cam.position = Vector3(0, 1.12, 9)
	for i in ids.size():
		var a := Art.actor(s, ids[i], 2.4)
		a.position.x = (i - (ids.size() - 1) / 2.0) * 1.02
		a.face(PI + deg_to_rad(14)); a.play("idle", true); a.player.seek(.35, true); a.player.pause()
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
