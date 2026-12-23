extends Node
## Duff at every station the way he really uses it: walked up from an angle, USE pressed, then settled. HUD on, phone size.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 res://tools/station_stills.tscn -- --out=<dir> [--from=.9]
const WORK := {"board": ["lettuce_raw", ""], "grill": ["patty_raw", ""], "fryer": ["fries_raw", ""], "trash": ["patty_burnt", ""],
	"plate_a": ["patty", ""], "plate_b": ["lettuce", ""], "pass": ["plate", ""], "crate_bun": ["", ""], "crate_lettuce": ["", ""]}

func _ready() -> void:
	var out := "/tmp/st"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_path = "user://station_stills.json"
	Game.new_game()
	Game.day = 3
	Look.lite = false
	var s = load("res://scenes/kitchen.gd").new()
	s.main = self
	add_child(s)
	for b in s.find_children("*", "Button", true, false):
		if b.text == "START SHIFT": b.pressed.emit()
	await get_tree().create_timer(.5).timeout
	s.k.stations.plate_a.plate = ["bun"]
	s.k.stations.plate_b.plate = ["bun", "patty"]
	for id in WORK:
		s.k.held = WORK[id][0]
		s.k.held_plate = ["bun", "patty"] if id == "pass" else []
		var at: Vector2 = s.k._reach_point(s.k.stations[id].pos)
		s.k.chef = at + (Vector2.ZERO - at).normalized() * .9
		s.k.facing = Vector2(0, 1)
		if "working" in s.k: s.k.working = ""
		await get_tree().create_timer(.25).timeout
		s.press_use()
		await get_tree().create_timer(.9).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(id + ".png"))
	get_tree().quit()

func after_shift() -> void: pass
func advance() -> void: pass
