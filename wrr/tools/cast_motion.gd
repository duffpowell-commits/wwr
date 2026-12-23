extends Node
## Long coats and robes through whole clips, on the real street at the fight's own camera. One PNG per frame.
## godot ... res://tools/cast_motion.tscn -- --out=dir [--clip=walking] [--yaw=90] [--fps=24] [--ids=a,b,...]
var ids := ["mr_silk", "the_landlord", "the_sandman", "coupon_queen", "ms_prim", "inspector_grimes",
	"the_critic", "rain_ron", "sleep_debt", "goon_hairnet", "the_shadow", "closet_shadow"]
const BOSSES := ["mr_silk", "the_landlord", "the_sandman", "coupon_queen", "ms_prim", "inspector_grimes"]
func _ready() -> void:
	var out := "/tmp/motion"; var clip := "walking"; var yaw := 90.0; var fps := 24.0
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="): out = x.get_slice("=", 1)
		if x.begins_with("--clip="): clip = x.get_slice("=", 1)
		if x.begins_with("--yaw="): yaw = float(x.get_slice("=", 1))
		if x.begins_with("--fps="): fps = float(x.get_slice("=", 1))
		if x.begins_with("--ids="): ids = Array(x.get_slice("=", 1).split(","))
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_path = "user://cast_motion_save.json"
	Game.new_game()
	Look.lite = false
	var st = load("res://scenes/street.gd").new()
	st.set("main", self); st.set("data", {"enc": "bus_seat"})
	add_child(st)
	await get_tree().create_timer(.4).timeout
	for c in st.find_children("*", "CanvasLayer", true, false): (c as CanvasLayer).visible = false
	st.process_mode = Node.PROCESS_MODE_DISABLED
	for n in st.find_children("*", "Node3D", true, false):  # clear the fight, keep the place
		if n.get_script() == load("res://rig_actor.gd"): n.visible = false
	var cam := Camera3D.new(); cam.fov = 50; add_child(cam)
	cam.position = Vector3(0, 4.6, 8.2); cam.look_at(Vector3(0, .9, 0)); cam.make_current()  # street.gd's camera
	var stage := Node3D.new(); add_child(stage)
	var cast := []
	for i in ids.size():
		var a := Art.actor(stage, ids[i], 2.6)
		a.position = Vector3((i % 6 - 2.5) * 1.9 + (.5 if i >= 6 else 0.0), 0, -1.7 if i < 6 else 1.5)
		if ids[i] in BOSSES: a.scale *= Tune.BOSS_SCALE
		a.process_mode = Node.PROCESS_MODE_DISABLED
		a.face(PI + deg_to_rad(yaw)); a.player.play("rig/" + clip, 0)
		cast.append(a)
	var length: float = cast[0].player.get_animation("rig/" + clip).length
	for f in int(ceil(length * fps)) + 1:
		for a in cast: a.player.seek(minf(f / fps, length - .001), true)
		for i in 2: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("%s_%03d.png" % [clip, f]))
	print("FRAMES %s %d of %.2f s" % [clip, int(ceil(length * fps)) + 1, length])
	get_tree().quit()
func advance() -> void: pass
func goto(_s: String, _d := {}) -> void: pass
