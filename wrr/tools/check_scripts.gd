extends SceneTree
## Parse-checks every game script with the autoloads present. Last line "SCRIPTS OK" or "SCRIPTS FAIL".
func _initialize() -> void:
	await process_frame
	var bad := 0
	for dir in ["res://scripts", "res://scenes", "res://tools"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var s = load(dir.path_join(f))
				if s == null or not s.can_instantiate():
					print("BAD ", dir.path_join(f))
					bad += 1
	print("SCRIPTS OK" if bad == 0 else "SCRIPTS FAIL (%d)" % bad)
	quit(0 if bad == 0 else 1)
