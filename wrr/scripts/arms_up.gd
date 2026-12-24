class_name ArmsUp
extends SkeletonModifier3D
## Both fists over his head, laid over whatever clip he's in. The clips have punches and falls but nobody ever won anything.

var amount := 0.0

## Up they go, a few jumps, and they stay there.
static func cheer(who: Node3D, jumps := 3) -> ArmsUp:
	var a := ArmsUp.new()
	who.skeleton.add_child(a)
	var floor_y := who.position.y
	var t := who.create_tween()
	t.tween_property(a, "amount", 1.0, .14)
	for i in jumps:
		t.tween_property(who, "position:y", floor_y + .2, .16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(who, "position:y", floor_y, .16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_interval(.08)
	return a

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or amount <= .001:
		return
	var across := sk.get_bone_global_pose(sk.find_bone("LeftArm")).origin - sk.get_bone_global_pose(sk.find_bone("RightArm")).origin
	across = Vector3(across.x, 0, across.z).normalized()
	for side in ["Left", "Right"]:
		var out: Vector3 = across * (.5 if side == "Left" else -.5)
		for pair in [["Arm", "ForeArm", 1.0], ["ForeArm", "Hand", .2]]:
			var bone := sk.find_bone(side + pair[0])
			var pose := sk.get_bone_global_pose(bone)
			var now := (sk.get_bone_global_pose(sk.find_bone(side + pair[1])).origin - pose.origin).normalized()
			var turn := Quaternion.IDENTITY.slerp(Quaternion(now, (Vector3.UP + out * pair[2]).normalized()), amount)
			sk.set_bone_global_pose(bone, Transform3D(Basis(turn) * pose.basis, pose.origin))
