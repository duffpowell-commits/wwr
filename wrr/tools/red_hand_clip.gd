extends Node3D
## Films RED RIGHT HAND as the fight plays it (wwr issue 40), one picture a frame:
##   --view=fight  the street fight's own camera and buttons, a phone's 844x390
##   --view=side   a clean profile of him, no buttons
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --fixed-fps 60 res://tools/red_hand_clip.tscn -- --view=fight --out=<dir>
## then: ffmpeg -framerate 60 -i <dir>/%04d.png -pix_fmt yuv420p out.mp4   (-framerate 30 is half speed)

func _ready() -> void:
	var out := "user://red_hand"
	var view := "fight"
	var enc := "dine_dash"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
		if a.begins_with("--view="): view = a.get_slice("=", 1)
		if a.begins_with("--enc="): enc = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_path = "user://red_hand_save.json"
	Game.new_game()
	seed(7)
	var st = load("res://scenes/street.gd").new()
	st.set("main", self)
	st.set("data", {"enc": enc})
	add_child(st)
	st.bot_driven = true
	await get_tree().process_frame
	Ui.press(st, "PUT 'EM UP")
	st.f.duff.pos = Vector2(-1.1, .8)
	for i in st.f.foes.size():
		st.f.foes[i].pos = Vector2(.2, .8) if i == 0 else Vector2(3.6 + i, -1.6)
		st.f.foes[i].state = "held"
		st.f.foes[i].t = 60.0
	st.f.duff.face = Vector2(1, 0)
	st.f.duff.heat = 100.0
	for w in st.f.weapons:
		w.pos = Vector2(-6, -3)
	for i in st.weapon_nodes.size():
		st.weapon_nodes[i].position = Vector3(-6, .04, -3)
	var side: Camera3D
	if view != "fight":
		for c in st.find_children("*", "CanvasLayer", true, false):
			c.visible = false
		for i in range(1, st.foe_actors.size()):
			st.foe_actors[i].visible = false
		side = Camera3D.new()
		side.fov = 32
		st.add_child(side)
		side.position = Vector3(-.75, 1.15, 6.9)
		side.look_at(Vector3(-.75, .95, .8))
	for i in 45:
		await get_tree().process_frame
	var n := 0
	for i in 150:
		if i == 18:
			st.press("finisher")
		if side:
			side.make_current()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("%04d.png" % n))
		n += 1
		await get_tree().process_frame
	print("RED HAND CLIP %d frames" % n)
	get_tree().quit()
