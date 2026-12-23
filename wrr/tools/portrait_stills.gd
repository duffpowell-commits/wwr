extends Node
## The portraits where people meet them: real scenes, real words, whatever window size it's given.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 res://tools/portrait_stills.tscn -- --out=<dir>
const DAYS := {"baby": 2, "toddler": 19, "kid": 55, "big_kid": 95, "teen": 170}
var out := "user://portrait_stills"
var saved := 0
var on: Node

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_path = "user://portrait_stills_save.json"
	Game.new_game()
	await _up("kitchen", {})
	await _shot("sonny_card")
	Ui.press(on, "START SHIFT")
	await _wait(.6)
	Ui.toast(on.ui, Game.line("sonny/burnt"), Ui.RED.lightened(.2), 9.0, .32)
	await _wait(.4)
	await _shot("sonny_shout")
	Game.debug_jump(4)
	await _up("story", {"pages": [{"title": "PORCH PIRATES", "body": Game.lines.fights.doorstep.intro if Game.lines.fights.has("doorstep") else _find("\"Nope."), "button": "FIGHT"}]})
	await _shot("madison_card")
	Game.bond = 4
	await _up("home", {})
	on._heart_card()
	await _wait(.3)
	await _shot("madison_heart")
	var q: Dictionary = Quests.get_quest("brittanys_big_idea")
	await _up("story", {"pages": q.steps[0].pages, "bg": Color(.12, .2, .3)})
	await _shot("brittany_card")
	await _up("home", {"quiet": true})
	on._show_text()
	await _wait(.3)
	await _shot("brittany_text")
	Texts.arrive(Game)
	on.open_phone(true)
	await _wait(.3)
	await _shot("brittany_messages")
	for st in DAYS:
		Game.debug_jump(DAYS[st])
		await _up("story", {"pages": [{"title": "DAY %d" % Game.day, "body": "%s. Octavia is %s old.\nShe's a %s now.\n\nHELPING YOU TODAY\nMADISON: +3 damage, customers wait 20%% longer" % [Cal.label(Game.day), Cal.age_text(Game.day), Cal.STAGE_NAMES[st].to_lower()], "button": "WAKE UP", "color": Ui.TEAL, "who": "octavia"}], "bg": Color(.08, .08, .16)})
		await _shot("octavia_%s_day" % st)
	Game.debug_jump(75)
	await _up("home", {"quiet": true})
	for e in Family.events():
		if e.id == "lost_tooth": on._family_event(e)
	await _wait(.4)
	await _shot("octavia_tooth")
	print("PORTRAIT STILLS PASS %d" % saved)
	get_tree().quit()

func _find(bit: String) -> String:
	for f in Game.lines.fights.values():
		if bit in f.get("intro", ""): return f.intro
	return ""

func _up(scene: String, data: Dictionary) -> void:
	if on:
		remove_child(on)
		on.queue_free()
	on = load("res://scenes/%s.gd" % scene).new()
	on.set("main", self)
	on.set("data", data)
	add_child(on)
	await _wait(.8)

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var faces := on.find_children("Face", "TextureRect", true, false)
	if get_viewport().get_texture().get_image().save_png(out.path_join(id + ".png")) == OK:
		saved += 1
		print("STILL %s: %s" % [id, faces.map(func(f): return "%s %s" % [f.texture.resource_path.get_file(), f.get_global_rect()])])

func advance() -> void: pass
func goto(_s: String, _d := {}) -> void: pass
func leave_for_work(_t := false) -> void: pass
