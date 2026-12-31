extends SceneTree
## Bakes tools/party/moves.json into models/party/<duff|madison|baby|toddler|adolescent|teen>.res: one clip each for every way they celebrate.
## godot --headless --path . --script tools/bake_party.gd
const Mover = preload("res://tools/fight/mover.gd")
const KidPoser = preload("res://tools/party/kid_poser.gd")
const RATE := 30.0

static func seal() -> String:
	var all := ""
	for f in ["res://tools/party/moves.json", "res://tools/party/kid_poser.gd", "res://tools/bake_party.gd", "res://tools/idles/poser.gd"]:
		all += FileAccess.get_file_as_string(f)
	return all.md5_text()

## Her part, for one age: what's written for it, or for everybody who can stand.
static func part(show: Dictionary, age: String) -> Dictionary:
	var kid: Dictionary = show.kid
	var spec: Dictionary = kid.get(age, kid.get("tall" if age in ["adolescent", "teen"] else "", kid.get("any", {})))
	return spec.merged({"length": show.length})

func _init() -> void:
	var said: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/party/moves.json"))
	DirAccess.make_dir_recursive_absolute("res://models/party")
	for who in ["duff", "madison", "baby", "toddler", "adolescent", "teen"]:
		var grown: bool = who in ["duff", "madison"]
		var body: Node = (load("res://models/%s.glb" % (who if grown else "octavia/octavia_" + who)) as PackedScene).instantiate()
		var sk: Skeleton3D = body.find_child("Skeleton3D", true, false)
		var out := AnimationLibrary.new()
		var like: Animation = (load("res://models/%s_clips.res" % who) as AnimationLibrary).get_animation("idle") if grown else (body.find_child("AnimationPlayer", true, false) as AnimationPlayer).get_animation("idle")
		var m = Mover.new(sk)
		var kid = null if grown else KidPoser.new(sk)
		for name in said:
			if name.begins_with("_"): continue
			var show: Dictionary = said[name]
			var clip: Animation
			if grown:
				var spec: Dictionary = (show[who] as Dictionary).merged({"length": show.length})
				clip = m.film(like, show.length, func(t): return m.pose(KidPoser.between(Mover.BASE, spec, t, Mover.spell)), true, RATE)
			else:
				var spec := part(show, who)
				clip = m.film(like, show.length, func(t): return kid.pose(KidPoser.moment_kid(spec, t)), true, RATE)
			out.add_animation(name, clip)
		out.set_meta("spec", seal())
		var shows := {}  # what scripts/party.gd needs to know besides the clips (tools/ isn't in the game)
		for name in said:
			if not name.begins_with("_"):
				shows[name] = (said[name] as Dictionary).duplicate()
				for w in ["duff", "madison", "kid"]: shows[name].erase(w)
		out.set_meta("shows", shows)
		var path := "res://models/party/%s.res" % who
		ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS)
		print("BAKED ", who, " ", out.get_animation_list().size(), " clips, ", FileAccess.get_file_as_bytes(path).size(), " bytes")
		body.free()
	quit()
