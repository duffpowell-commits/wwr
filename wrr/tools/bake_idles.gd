extends SceneTree
## Bakes tools/idles/cast.json into models/idles/<who>.res, an idle (and for the cast a walk) per character, worked out on their own body.
## godot --headless --path . --script tools/bake_idles.gd [-- --only=mr_silk,sonny]
const Poser = preload("res://tools/idles/poser.gd")
func _init() -> void:
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = Array(a.get_slice("=", 1).split(","))
	var cast: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/idles/cast.json"))
	var art: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art.json")).characters
	var total := 0
	for who in cast:
		if not only.is_empty() and who not in only: continue
		var c: Dictionary = art[who]
		var body: Node = (load("res://models/%s.glb" % c.get("model", who)) as PackedScene).instantiate()
		var lib: AnimationLibrary = load("res://models/%s_clips.res" % c.get("clips", c.get("model", who)))
		var poser := Poser.new(body.find_child("Skeleton3D", true, false))
		var clip := AnimationLibrary.new()
		clip.add_animation("idle", poser.clip(cast[who], lib.get_animation("idle")))
		if c.has("clips"):  # Duff, Madison and Brittany walk like themselves already
			clip.add_animation("walking", poser.walk(cast[who], lib.get_animation("walking")))
		clip.set_meta("spec", Poser.stamp(cast[who]))
		var path := "res://models/idles/%s.res" % who
		ResourceSaver.save(clip, path, ResourceSaver.FLAG_COMPRESS)
		total += FileAccess.get_file_as_bytes(path).size()
		body.free()
	print("BAKED %d bytes" % total)
	quit()
