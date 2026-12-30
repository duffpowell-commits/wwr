extends SceneTree
## Bakes tools/held/held.json into models/held/<thing>.res: how Duff stands, walks, runs and swings with it, and where it is in his hand.
## And tools/held/carry.json into models/held/carry_<food>.res: how he stands and walks with it held out in front of him.
## godot --headless --path . --script tools/bake_held.gd
const Holder = preload("res://tools/held/holder.gd")
const Carrier = preload("res://tools/held/carrier.gd")
func _init() -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/held/held.json"))
	var height: float = JSON.parse_string(FileAccess.get_file_as_string("res://data/art.json")).characters.duff.height
	var body: Node = (load("res://models/duff.glb") as PackedScene).instantiate()
	var rig: AnimationLibrary = load("res://models/duff_clips.res")
	var sk: Skeleton3D = body.find_child("Skeleton3D", true, false)
	for kind in all:
		var h = Holder.new(sk, all[kind], height)
		var lib := _lib(h, all[kind], rig)
		for clip in ["swing", "smash"]:
			lib.add_animation(clip, h.blow(clip, rig.get_animation("idle")))
		lib.set_meta("spec", Holder.seal(all[kind]))
		_save(lib, kind)
	var food: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/held/carry.json"))
	for kind in food:
		var spec := Carrier.spec(food[kind])
		var lib := _lib(Carrier.new(sk, spec, height), spec, rig)
		lib.set_meta("spec", Carrier.seal(food[kind]))
		_save(lib, "carry_" + kind)
	body.free()
	quit()

func _lib(h, spec: Dictionary, rig: AnimationLibrary) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", h.beat({"loop": spec.loop, "pose": spec.pose, "rocks": spec.rocks}, rig.get_animation("idle"), 12.0))
	for clip in ["walking", "running"]:
		lib.add_animation(clip, h.on_the_move(rig.get_animation(clip)))
	lib.set_meta("hang", h.hang)
	lib.set_meta("metre", h.metre)
	lib.set_meta("at", h.stands())
	return lib

func _save(lib: AnimationLibrary, name_: String) -> void:
	var path := "res://models/held/%s.res" % name_
	ResourceSaver.save(lib, path, ResourceSaver.FLAG_COMPRESS)
	print("BAKED ", name_, " ", FileAccess.get_file_as_bytes(path).size())
