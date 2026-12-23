extends Node
## Art-pass look check: every place from the game's own camera, HUD hidden. --out=dir [--only=a,b] [--wide]
const FIGHTS := {"street_day": "bus_seat", "street_night": "bus_stop", "alley": "dine_dash", "doorstep": "porch_pirate",
	"garage": "scheme_brawl", "pit": "league_3", "pit_champ": "league_title", "grocery": "coupon_lot", "grocery_queen": "coupon_queen",
	"daycare": "daycare_parents", "daycare_prim": "daycare_director", "nightmare": "nosleep_2", "nightmare_sandman": "nosleep_boss",
	"rival": "rival_crew", "rival_vic": "rival_cookoff", "attic": "cousins", "enforcers": "inspector_enforcers", "walkin_grimes": "inspector_boss",
	"debt1": "debt_1", "debt2": "debt_2", "debt_silk": "debt_boss", "hr": "gent_hr", "office": "gent_managers", "walkin_blaze": "gent_ceo",
	"prelims": "pageant_prelims", "stage": "pageant_finals", "lobby": "landlord_lobby", "lawyers": "landlord_lawyers", "roof": "landlord_boss",
	"garage1": "garage_1", "garage2": "garage_2", "gig1": "gig_1", "gig2": "gig_2", "gig_boss": "gig_boss", "aisle": "coupon_aisle", "night1": "nosleep_1",
	"league10": "league_10", "league7": "league_7", "goons": "inspector_goons", "pets": "falcor_aisle", "reader": "fare_reader"}
const ROOMS := ["kitchen", "home", "training", "milestone", "credits", "city", "title"]
func _ready() -> void:
	var out := "/tmp/sets"; var only := []; var wide := false
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="): out = x.get_slice("=", 1)
		if x.begins_with("--only="): only = Array(x.get_slice("=", 1).split(","))
		if x == "--wide": wide = true
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_path = "user://set_audit_save.json"
	Game.new_game()
	Look.lite = false
	for id in FIGHTS.keys() + ROOMS:
		if not only.is_empty() and not only.has(id): continue
		var st = load("res://scenes/%s.gd" % ("street" if FIGHTS.has(id) else id)).new()
		st.set("main", self)
		if FIGHTS.has(id): st.set("data", {"enc": FIGHTS[id]})
		add_child(st)
		await get_tree().create_timer(.8).timeout
		if wide:
			var cam := Camera3D.new(); cam.fov = 50; st.add_child(cam)
			cam.position = Vector3(0, 5.5, 13.0); cam.look_at(Vector3(0, 1.6, -2.0)); cam.make_current()
		if id not in ["city", "title"]:
			for c in st.find_children("*", "CanvasLayer", true, false): (c as CanvasLayer).visible = false
		for i in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(id + ".png"))
		print("DRAWS ", id, " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" PRIMS ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			" TEXMB ", snapped(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, .1))
		remove_child(st); st.queue_free()
		await get_tree().process_frame
	get_tree().quit()
func advance() -> void: pass
func goto(_s: String, _d := {}) -> void: pass
func after_shift() -> void: pass
