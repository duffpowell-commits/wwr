extends Node3D
## The cast side by side, moving. godot --write-movie x.avi --fixed-fps 30 ... res://tools/idle_film.tscn -- --page=all|old|0..9
const COLS := 8
const NAMES := {"server_f": "Server", "server_m": "Server", "the_bagger_b": "The Bagger", "lawyer_f": "Lawyer", "lawyer_m": "Lawyer", "goon_hairnet": "Hairnet Goon",
	"goon_clipboard": "Clipboard Goon", "goon_sanitizer": "Sanitizer Goon", "duff": "Duff", "undercard": "Undercard", "dales_wife": "Dale's Wife", "mr_comped": "Mr. Comped", "ms_prim": "Ms. Prim", "mr_silk": "Mr. Silk", "hr_karen": "HR Karen", "hr_kevin": "HR Kevin", "the_mc": "The MC"}

func _ready() -> void:
	var page := "0"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--page="): page = a.get_slice("=", 1)
	var who: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tools/idles/cast.json")).keys()
	var cols := COLS
	var seconds := 6.5
	if page == "all":
		cols = 20
	elif page == "old":
		who = who.slice(0, COLS)
		seconds = 4.0
	else:
		who = who.slice(int(page) * COLS, int(page) * COLS + COLS)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(.36, .42, .5)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE
	add_child(env)
	var big := page == "all"
	var wide := 1.02 if big else 1.2
	var tall := 2.35
	var rows := ceili(who.size() / float(cols))
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; add_child(cam)
	cam.size = maxf(rows * tall + .3, cols * wide * 9.0 / 16.0)
	cam.position = Vector3(0, 0, 14); cam.make_current()
	for i in who.size():
		var a: Node3D = Art.actor(self, who[i], 1.2 if big else 2.0)
		a.position = Vector3((i % cols - (cols - 1) / 2.0) * wide, ((rows - 1) / 2.0 - i / cols) * tall - 1.0, 0)
		a.face(PI + .45)
		a.turn_target = PI + .45
		if page == "old": a.idle_animation = "rig/idle"
		a.play("idle", true)
		if not big:
			var l := Look.label(self, NAMES.get(who[i], str(who[i]).capitalize()), a.position + Vector3(0, -.2, .5), 34, Color.WHITE)
			l.pixel_size = .0042
	var head: String = {"all": "EVERYBODY IN THE GAME, EACH WITH AN IDLE OF THEIR OWN", "old": "BEFORE: ONE IDLE, SHARED"}.get(page, "NOW")
	var t := Look.label(self, head, Vector3(0, cam.size / 2.0 - .22 * cam.size / 5.4, 5), 44, Color(1, .85, .4))
	t.pixel_size = .0011 * cam.size
	await get_tree().create_timer(seconds).timeout
	get_tree().quit()
