extends SceneTree
## Bakes the GLB that art/work_clips/work_clips.py writes from Blender (an intermediate, not committed: run
## that script to make it) into the AnimationLibrary the full-day preview loads: models/work_clips.res.
## Run in a staged full-day project:
##   cp <the GLB work_clips.py wrote> <staged>/work_clips_src.glb
##   godot --headless --path <staged> --import
##   godot --headless --path <staged> --script bake_work_clips.gd
## Rotation tracks only, plus the hips height: the body mesh, its rest pose and its proportions stay each
## character's own, so the same library drives every model on the shared 24-bone rig.
const LOOPS := ["work_idle", "grill_tend", "fry_wait", "scrub", "rinse", "think"]
func _initialize() -> void:
	var scene: Node = (load("res://work_clips_src.glb") as PackedScene).instantiate()
	var player := scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skeleton := scene.find_child("Skeleton3D", true, false) as Skeleton3D
	var hips_rest: Vector3 = skeleton.get_bone_rest(skeleton.find_bone("Hips")).origin
	var lib := AnimationLibrary.new()
	for clip in player.get_animation_list():
		var anim := player.get_animation(clip).duplicate(true) as Animation
		for t in range(anim.get_track_count() - 1, -1, -1):
			var path := str(anim.track_get_path(t)); var kind := anim.track_get_type(t)
			var keep := kind == Animation.TYPE_ROTATION_3D or (kind == Animation.TYPE_POSITION_3D and path.ends_with(":Hips"))
			if not keep: anim.remove_track(t); continue
			if kind == Animation.TYPE_POSITION_3D:
				# Stored as an offset from the authoring rig's rest hips, so the game can add each body's own.
				for k in anim.track_get_key_count(t): anim.track_set_key_value(t, k, (anim.track_get_key_value(t, k) as Vector3) - hips_rest)
		anim.loop_mode = Animation.LOOP_LINEAR if clip in LOOPS else Animation.LOOP_NONE
		lib.add_animation(clip, anim)
		print("WORK_CLIP %s %.2fs tracks=%d loop=%s" % [clip, anim.length, anim.get_track_count(), clip in LOOPS])
	DirAccess.make_dir_recursive_absolute("res://models")
	var err := ResourceSaver.save(lib, "res://models/work_clips.res")
	print("WORK_CLIPS saved=%s clips=%d hips_rest=%s" % [err == OK, lib.get_animation_list().size(), hips_rest])
	scene.free(); quit(0 if err == OK else 1)
