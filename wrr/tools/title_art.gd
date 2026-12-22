extends Node
## Renders the title picture from the game's own models: Duff on the block at night, the town behind him.
## xvfb-run -a -s "-screen 0 2400x1200x24" godot --path . --rendering-driver opengl3 --resolution 1688x780 res://tools/title_art.tscn -- --out=<png>
const CROWD := [["the_champ", -4.5, -2.0, 38], ["coupon_queen", -3.15, -2.7, 24], ["coupon_clipper", -2.45, -1.05, 26], ["porch_pirate", -5.6, -.7, 48],
	["inspector_grimes", 5.0, -2.4, -34], ["the_landlord", 2.95, -2.9, -14], ["window_warrior", 4.0, -.9, -34], ["birthday_guy", 6.0, -.8, -46], ["boffo", .35, -2.6, -4], ["the_critic", -6.4, -2.6, 44]]
func _ready() -> void:
	var out := "/tmp/title.png"
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="): out = x.get_slice("=", 1)
	Look.lite = false
	var s := Node3D.new(); add_child(s)
	Look.world(s, Color(.05, .05, .12), Color(.36, .38, .66), .62)
	Look.sun(s, -38, 24, Color(.55, .62, 1.0), .42)
	Places.dress(s, "street_night")
	for x in [-6.4, 0.0, 6.4]: Look.lamp(s, Vector3(x, 3.6, -2.6), Color(1, .80, .48), 1.5, 7.0)
	Look.lamp(s, Vector3(3.4, 2.6, 3.6), Color(1, .84, .60), 1.5, 4.2)
	for c in CROWD:
		var a := Art.actor(s, c[0], 3.0)
		a.position = Vector3(c[1], 0, c[2]); a.face(PI + deg_to_rad(c[3]))
		a.player.play("rig/idle", 0); a.player.seek(fmod(absf(c[1]) * 1.7, 4.0), true); a.player.pause()
		if c[0] in ["the_champ", "coupon_queen", "inspector_grimes", "the_landlord"]: a.scale = Vector3.ONE * 1.18
	var d := Art.actor(s, "duff", 3.4)
	d.position = Vector3(1.75, 0, 2.1); d.face(PI + deg_to_rad(-10))
	d.player.play("rig/idle", 0); d.player.seek(.35, true); d.player.pause()
	var cam := Camera3D.new(); s.add_child(cam); cam.fov = 38; cam.position = Vector3(0, 1.15, 6.6); cam.look_at(Vector3(0, 1.62, 0)); cam.make_current()
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
