extends Node
## Close-ups of heads and full bodies in the game's shader: --who=a,b --out=dir [--full]
func _ready() -> void:
	var out := "/tmp/close"; var who := ["duff"]; var full := false; var yaws := [0.0, 35.0, 90.0]
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="): out = x.get_slice("=", 1)
		if x.begins_with("--who="): who = Array(x.get_slice("=", 1).split(","))
		if x == "--full": full = true
		if x.begins_with("--yaw="):
			yaws = []
			for y in x.get_slice("=", 1).split(","): yaws.append(float(y))
	DirAccess.make_dir_recursive_absolute(out)
	Look.lite = false
	var s := Node3D.new(); add_child(s)
	Look.world(s, Color(.62, .66, .74), Color(.8, .78, .8), .6)
	Look.sun(s, -48, -28, Color(1, .96, .9), 1.05)
	Look.box(s, Vector3(12, .2, 9), Vector3(0, -.1, 0), Color(.44, .43, .48), false)
	var cam := Camera3D.new(); s.add_child(cam); cam.make_current()
	for id in who:
		var a := Art.actor(s, id, 2.6)
		a.play("idle", true); a.player.seek(.35, true); a.player.pause()
		var h: Vector3 = a.skeleton.global_transform * a.skeleton.get_bone_global_pose(a.skeleton.find_bone("Head")).origin
		for y in yaws:
			a.face(PI + deg_to_rad(y))
			await RenderingServer.frame_post_draw
			h = a.skeleton.global_transform * a.skeleton.get_bone_global_pose(a.skeleton.find_bone("Head")).origin
			cam.fov = 22
			if full:
				cam.position = Vector3(0, 1.35, 5.6); cam.look_at(Vector3(0, .95, 0))
			else:
				cam.position = h + Vector3(0, .12, 1.75); cam.look_at(h + Vector3(0, .06, 0))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s_%d.png" % [id, "full" if full else "head", y]))
		a.free()
	get_tree().quit()
