extends RefCounted
## The player's own files in user://: the save, the settings, TRY DAY 30's save and the fridge photos.
## Tests and autoplay take a list of them before and after. A file that isn't there isn't in the list, so one that
## got made, changed or deleted all show up.

static func list() -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("wrr_") or f.begins_with("photo_"):
			out[f] = FileAccess.get_sha256("user://" + f)
	return out
