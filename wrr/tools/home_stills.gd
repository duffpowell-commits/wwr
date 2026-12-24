extends Node
## The apartment's picker and Madison's hearts, one still per slot, then the morning card, the shift card and a fight card.
## xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --rendering-driver opengl3 --resolution 2340x1080 res://tools/home_stills.tscn -- --out=<dir>
func _ready() -> void:
	var out := "/tmp/home"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_path = "user://home_stills.json"
	Game.new_game()
	Game.debug_jump(12)
	Game.bond = 8
	Game.strength = 9
	Game.quests = ["the_league"]
	Game.fund = 620.0
	Game.buffs = {"madison": [12]}
	for slot in ["morning", "evening", "night"]:
		Game.slot = slot
		if slot == "night":
			Game.add_buff("octavia")
		var s := show_scene("home", {"quiet": true})
		await get_tree().create_timer(1.0).timeout
		await snap("%s/%s.png" % [out, slot])
		s.free()
	Game.day = 13
	Game.slot = "morning"
	Game.buffs = {"madison": [13], "octavia": [13]}
	for sc in [["kitchen", {}], ["street", {"enc": "daycare_parents"}]]:
		var s := show_scene(sc[0], sc[1])
		await get_tree().create_timer(1.0).timeout
		await snap("%s/%s.png" % [out, sc[0]])
		s.free()
	get_tree().quit()

func show_scene(which: String, with: Dictionary) -> Node:
	var s = load("res://scenes/%s.gd" % which).new()
	s.set("main", self)
	s.set("data", with)
	add_child(s)
	return s

func snap(path: String) -> void:
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func goto(_a, _b := {}) -> void: pass
func advance() -> void: pass
func after_shift() -> void: pass
