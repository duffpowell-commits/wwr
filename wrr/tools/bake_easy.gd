extends SceneTree
## The idles for home and the kitchen (models/ordinary) stay as Duff approved them; this only says again where the hands are, as written in
## tools/idles/easy.json ([x, y, z, elbow x, y, z] like cast.json, and how far each hand's turned in). Baking twice changes nothing.
## godot --headless --path . --script tools/bake_easy.gd
const Poser = preload("res://tools/idles/poser.gd")
const Hands = preload("res://tests/hands_rules.gd")
const Held = preload("res://tests/held_rules.gd")
func _init() -> void:
	var easy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/idles/easy.json"))
	for who in easy:
		var body: Node = (load("res://models/%s.glb" % who) as PackedScene).instantiate()
		var sk: Skeleton3D = body.find_child("Skeleton3D", true, false)
		var p := Poser.new(sk)
		var path := "res://models/ordinary/%s.tres" % who
		var clip: Animation = load(path)
		var tracks := {}
		for t in clip.get_track_count():
			if clip.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				tracks[str(clip.track_get_path(t).get_concatenated_subnames())] = t
		for side in ["Left", "Right"]:
			var at: Array = easy[who][side[0].to_lower()]
			var turn: float = easy[who][side[0].to_lower() + "turn"]
			for k in clip.track_get_key_count(tracks[side + "Arm"]):
				Hands.strike(sk, clip, clip.track_get_key_time(tracks[side + "Arm"], k))
				var spine := Held.at(sk, "Spine").orthonormalized()
				var chest: Transform3D = spine * (p.rest.Spine as Transform3D).affine_inverse()
				var world := {"Spine": spine}
				p._hang(world, side + "Shoulder", "Spine", chest.basis)
				var arm: Vector3 = world[side + "Shoulder"] * ((p.rest[side + "Shoulder"] as Transform3D).affine_inverse() * p.rest[side + "Arm"].origin)
				p._limb(world, side + "Arm", side + "ForeArm", side + "Hand", arm, chest * (Vector3(at[0], at[1], at[2]) * p.tall), chest.basis * Vector3(at[3], at[4], at[5]), chest.basis)
				p._hang(world, side + "Hand", side + "ForeArm", world[side + "ForeArm"].basis * p.rest[side + "ForeArm"].basis.inverse() * Basis(Vector3.UP, deg_to_rad(turn)))
				for bone in [side + "Shoulder", side + "Arm", side + "ForeArm", side + "Hand"]:
					var up: String = sk.get_bone_name(sk.get_bone_parent(sk.find_bone(bone)))
					clip.track_set_key_value(tracks[bone], k, (world[up].basis.inverse() * world[bone].basis).get_rotation_quaternion())
		ResourceSaver.save(clip, path)
		body.free()
		print("BAKED ", who)
	quit()
