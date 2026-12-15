extends SceneTree
## WRR-ART-002 capture only (excluded from both exports like art_shots.gd): the tomato and cheddar views Duff flagged,
## normal and high contrast, same views before and after. Sets the stations' visual state directly; no game files change.
## godot --path <staged> --rendering-driver opengl3 --audio-driver Dummy --resolution 390x844 --script food_shots.gd -- <out> <tag>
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
	var out: String = args[0] if args.size() > 0 else "/tmp/food_shots"; var tag: String = args[1] if args.size() > 1 else "shot"
	DirAccess.make_dir_recursive_absolute(out)
	s = load("res://day_scene.tscn").instantiate(); s.storage_path = "user://full_day_preview_test.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	while not s.active: await physics_frame
	s.reset_preview(); await frames(10)
	for hc in [false, true]:
		var m := "_hc" if hc else ""
		s.jump_to("salad"); await frames(20); s.open_salad(); await frames(60)
		var k = s.salad; k.set_accessibility(false, hc)
		k.added = [0, 2]; k.drop_t = 1.0; k.queue_redraw(); await frames(4); await shot(out, tag, "salad_tomato" + m)
		k.added = [1, 3]; k.queue_redraw(); await frames(4); await shot(out, tag, "salad_cheddar" + m)
		k.added = [0, 2, 4]; k.queue_redraw(); await frames(4); await shot(out, tag, "salad_ranch" + m)
		k.added = [1, 3, 5]; k.queue_redraw(); await frames(4); await shot(out, tag, "salad_vinaigrette" + m)
		k.added = []; s.reset_preview(); await frames(10)
		# Grill: a seared patty on the grate (visual state only), and the fryer basket mid-fry.
		s.jump_to("grill"); await frames(20); s.open_grill(); await frames(60)
		var gr = s.grill; gr.set_accessibility(false, hc)
		gr.stage = gr.Stage.SIDE2; gr.sear = .75; gr.cook = .5; gr.patty_pos = gr.grill_spot(); gr.patty_goal = gr.patty_pos
		gr.queue_redraw(); await frames(4); await shot(out, tag, "grill_seared" + m)
		s.reset_preview(); await frames(10)
		s.jump_to("fryer"); await frames(20); s.open_fryer(); await frames(60)
		var fy = s.fryer; fy.set_accessibility(false, hc)
		fy.queue_redraw(); await frames(4); await shot(out, tag, "fryer_rack" + m)
		fy.stage = fy.Stage.DRAIN; fy.cook = .75; fy.queue_redraw(); await frames(4); await shot(out, tag, "fryer_golden" + m)
		s.reset_preview(); await frames(10)
		s.jump_to("prep"); await frames(20); s.open_prep(); await frames(60)
		var p = s.prep; p.set_accessibility(false, hc)
		p.queue_redraw(); await frames(4); await shot(out, tag, "prep_shelf1" + m)
		p.shelf = 1; p.queue_redraw(); await frames(4); await shot(out, tag, "prep_shelf2" + m)
		s.reset_preview(); await frames(10)
	s.reset_preview(); await frames(2); quit(0)
