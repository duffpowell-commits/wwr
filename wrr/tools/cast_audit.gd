extends Node
## Art-pass look check: every cast member beside Duff, same light, same camera, in the game's shader.
## godot ... res://tools/cast_audit.tscn -- --out=/tmp/audit [--who=a,b] [--yaw=20] [--clip=idle]
var out := "/tmp/audit"
var who := ["sonny", "madison", "brittany", "sir_sendsback", "coupon_clipper", "lot_pete", "porch_pirate"]
var yaws := [25.0]
var clip := "idle"
func _ready() -> void:
	var lite := false
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="): out = x.get_slice("=", 1)
		if x.begins_with("--who="): who = Array(x.get_slice("=", 1).split(","))
		if x.begins_with("--clip="): clip = x.get_slice("=", 1)
		if x.begins_with("--yaw="):
			yaws = []
			for y in x.get_slice("=", 1).split(","): yaws.append(float(y))
		if x == "--lite": lite = true
	DirAccess.make_dir_recursive_absolute(out)
	Look.lite = lite
	var s := Node3D.new(); add_child(s)
	Look.world(s, Color(.62, .66, .74), Color(.8, .78, .8), .6)
	Look.sun(s, -48, -28, Color(1, .96, .9), 1.05)
	Look.box(s, Vector3(12, .2, 9), Vector3(0, -.1, 0), Color(.44, .43, .48), false)
	var cam := Camera3D.new(); s.add_child(cam); cam.make_current()
	cam.fov = 22; cam.position = Vector3(0, 1.35, 6.1); cam.look_at(Vector3(0, .97, 0))
	var duff := Art.actor(s, "duff", 2.6)
	duff.position.x = -.62
	for id in who:
		var a := Art.actor(s, id, 2.6)
		a.position.x = .62
		for y in yaws:
			for n in [duff, a]:
				n.face(PI + deg_to_rad(y))
				n.play(clip if n.has_clip(clip) else "idle", true)
				n.player.seek(.35, true); n.player.pause()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s_%d.png" % [id, clip, y]))
		a.free()
	get_tree().quit()
