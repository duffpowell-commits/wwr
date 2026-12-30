extends SceneTree
## Bakes tools/held/held.json into models/held/<thing>.res: how Duff stands, walks, runs and swings with it, and where it is in his hand.
## godot --headless --path . --script tools/bake_held.gd
const Holder = preload("res://tools/held/holder.gd")
func _init() -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/held/held.json"))
	var height: float = JSON.parse_string(FileAccess.get_file_as_string("res://data/art.json")).characters.duff.height
	var body: Node = (load("res://models/duff.glb") as PackedScene).instantiate()
	var rig: AnimationLibrary = load("res://models/duff_clips.res")
	for kind in all:
		var h = Holder.new(body.find_child("Skeleton3D", true, false), all[kind], height)
		var lib := AnimationLibrary.new()
		lib.add_animation("idle", h.beat({"loop": all[kind].loop, "pose": all[kind].pose, "rocks": all[kind].rocks}, rig.get_animation("idle"), 12.0))
		for clip in ["walking", "running"]:
			lib.add_animation(clip, h.on_the_move(rig.get_animation(clip)))
		for clip in ["swing", "smash"]:
			lib.add_animation(clip, h.blow(clip, rig.get_animation("idle")))
		lib.set_meta("hang", h.hang)
		lib.set_meta("metre", h.metre)
		lib.set_meta("spec", Holder.seal(all[kind]))
		ResourceSaver.save(lib, "res://models/held/%s.res" % kind, ResourceSaver.FLAG_COMPRESS)
		print("BAKED ", kind, " ", FileAccess.get_file_as_bytes("res://models/held/%s.res" % kind).size())
	body.free()
	quit()
