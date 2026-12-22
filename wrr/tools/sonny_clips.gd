extends SceneTree
## Sonny plays the cast's clips: same 24 bones and same rest pose as sendback, so they copy over as they are.
## godot --headless --path . --script tools/sonny_clips.gd   -> models/sonny_clips.res
func _initialize() -> void:
	var src: AnimationLibrary = load("res://models/sendback_clips.res")
	var lib := AnimationLibrary.new()
	for c in src.get_animation_list():
		lib.add_animation(c, src.get_animation(c).duplicate(true))
	ResourceSaver.save(lib, "res://models/sonny_clips.res")
	print("SONNY CLIPS ", lib.get_animation_list())
	quit()
