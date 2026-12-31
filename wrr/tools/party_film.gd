extends Node
## Films every milestone's celebration in the real scene, at whatever age she is.
## xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 --write-movie x.avi --resolution 960x443 res://tools/party_film.tscn -- [--only=100:baby,2500:kid] [--quiet]
## The log says at what second of the film each one starts (FILM).
const DAYS := {"baby": 2, "toddler": 12, "kid": 40, "big_kid": 80, "teen": 160}
const USUAL := ["100:baby", "500:toddler", "1000:toddler", "2500:kid", "5000:big_kid", "10000:teen", "25000:teen"]

func _ready() -> void:
	for path in ["save_path", "real_save", "try_path", "meta_path"]:
		Game.set(path, "user://film_%s.json" % path)
	Game.photo_path = "user://film_photo_"
	var list := USUAL
	var cards := true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): list = Array(a.get_slice("=", 1).split(","))
		if a == "--quiet": cards = false
	await get_tree().process_frame
	for one: String in list:
		var m := one.get_slice(":", 0)
		Game.new_game()
		Game.debug_jump(DAYS[one.get_slice(":", 1)])
		var moment: Node = load("res://scenes/milestone.gd").new()
		moment.main = self
		moment.data = {"m": int(m)} if m.is_valid_int() else {"event": m, "title": m.to_upper().replace("_", " "), "caption": "A photo."}
		add_child(moment)
		print("FILM ", one, " ", moment.party.doing, " at ", Engine.get_process_frames() / 30.0)
		if not cards: moment.ui.visible = false
		await get_tree().create_timer(moment.party.what.peak + (3.6 if cards else 2.6)).timeout
		moment.free()
	get_tree().quit()

func goto(_a, _b = {}) -> void:
	pass
