extends SceneTree
## WRR art lane: still shots of the same views in any staged full-day project (before or after an art change).
## godot --path <staged> --rendering-driver opengl3 --audio-driver Dummy --resolution WxH --script art_shots.gd -- <out_dir> <tag>
## Uses the scene's own review shortcut (jump_to) and open_<station>(); the save goes to the test path and is reset.
## Capture only: it changes no game files and is excluded from both exports (prepare_full_day.sh, web preset).
var s: Node3D
func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await process_frame
func shot(out: String, tag: String, view: String) -> void:
	await frames(3); await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s/%s_%s_%dx%d.png" % [out, view, tag, img.get_width(), img.get_height()])
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/art_shots"; var tag: String = args[1] if args.size() > 1 else "shot"
	DirAccess.make_dir_recursive_absolute(out)
	s = load("res://day_scene.tscn").instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	while not s.active: await physics_frame
	# Apartment at wake-up, then the evening at home.
	s.reset_preview(); await frames(40); await shot(out, tag, "apartment_wake")
	s.jump_to("evening"); await frames(40); await shot(out, tag, "apartment_evening")
	# Kitchen overview at the first station spot (camera follows Duff).
	s.jump_to("prep"); await frames(40); await shot(out, tag, "kitchen")
	s.jump_to("grill"); await frames(40); await shot(out, tag, "kitchen_grill")
	s.jump_to("pass"); await frames(40); await shot(out, tag, "kitchen_pass")
	for id in ["prep", "wash", "grill", "fryer", "salad", "pass"]:
		s.jump_to(id); await frames(20)
		s.call("open_" + ("sink" if id == "wash" else id)); await frames(90)
		await shot(out, tag, id)
		if id == "pass":
			var k = s.pass_ui
			k.add(0); await frames(40); await shot(out, tag, "pass_club")
			k.add(3); await frames(40); await shot(out, tag, "pass_plated")
	# Close-ups for art review only: a temporary camera, then the game camera again.
	if args.has("close"):
		var cam := Camera3D.new(); s.add_child(cam); var prev: Camera3D = root.get_viewport().get_camera_3d()
		s.jump_to("pass"); await frames(20)
		for c in [["close_booths", Vector3(3.9, 2.4, 8.6), Vector3(3.9, .7, 5.0)], ["close_booths_left", Vector3(-3.9, 2.4, 8.6), Vector3(-3.9, .7, 5.0)]]:
			cam.position = c[1]; cam.look_at(c[2]); cam.fov = 55; cam.current = true; await frames(6); await shot(out, tag, c[0])
		s.jump_to("evening"); await frames(20)
		for c in [["close_couch", Vector3(-1.0, 1.9, .2), Vector3(-1.0, .55, -2.6)], ["close_bed", Vector3(-1.4, 2.0, 3.6), Vector3(-3.0, .4, 1.7)]]:
			cam.position = c[1]; cam.look_at(c[2]); cam.fov = 55; cam.current = true; await frames(6); await shot(out, tag, c[0])
		# WRR-ART-002 close views: kitchenette, crib, floor lamp (home) and dish sink, cold prep, rear shelves (kitchen).
		for c in [["close_kitchenette", Vector3(1.6, 2.1, -.6), Vector3(3.7, 1.0, -1.4)], ["close_crib", Vector3(1.6, 2.0, -.6), Vector3(1.6, .6, -2.7)], ["close_lamp", Vector3(-2.2, 2.2, -.8), Vector3(-2.75, 1.0, -2.85)]]:
			cam.position = c[1]; cam.look_at(c[2]); cam.fov = 55; cam.current = true; await frames(6); await shot(out, tag, c[0])
		s.jump_to("prep"); await frames(20)
		for c in [["close_sink", Vector3(-3.6, 2.3, 1.4), Vector3(-4.85, 1.0, -.2)], ["close_coldprep", Vector3(1.8, 2.4, .6), Vector3(1.8, 1.1, -2.0)], ["close_shelves", Vector3(2.75, 2.4, -.6), Vector3(2.75, 1.9, -3.1)]]:
			cam.position = c[1]; cam.look_at(c[2]); cam.fov = 55; cam.current = true; await frames(6); await shot(out, tag, c[0])
		cam.current = false; if prev: prev.current = true
		cam.queue_free()
	s.reset_preview(); await frames(2); quit(0)
