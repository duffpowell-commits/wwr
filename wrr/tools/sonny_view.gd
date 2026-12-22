extends Node
## Look-dev views of Sonny in the game's own shader. Args: --out=dir --set=turn|face|walk|bend|...
const RigActor = preload("res://rig_actor.gd")
var out := "/tmp/shots"
var cam: Camera3D
var a: Node3D
func _ready() -> void:
	var sets := "turn"
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="): out = x.get_slice("=", 1)
		if x.begins_with("--set="): sets = x.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	Look.lite = false
	var s := Node3D.new(); add_child(s)
	Look.world(s, Color(.42, .43, .5), Color(.8, .76, .78), .6)  # the kitchen's own lights
	Look.sun(s, -62, -18, Color(1, .96, .9), 1.05)
	Look.lamp(s, Vector3(0, 3.2, 0), Color(1, .85, .6), 1.0, 9.0)
	Look.box(s, Vector3(12, .2, 9), Vector3(0, -.1, 0), Color(.36, .35, .4), false)
	cam = Camera3D.new(); s.add_child(cam); cam.make_current()
	a = Art.actor(s, "sonny")
	var view := get_viewport().get_visible_rect().size
	for set in sets.split(","):
		match set:
			"rest":
				a.player.stop(); a.skeleton.reset_bone_poses(); a.set_process(false)
				await _around("rest", 1.06, 6.2, 22)
			"turn":
				a.player.play("rig/idle", 0); a.player.seek(.4, true); a.player.pause()
				await _around("turn", 1.06, 6.2, 22)
			"face":
				a.player.stop(); a.skeleton.reset_bone_poses()
				var h: Vector3 = a.skeleton.global_transform * a.skeleton.get_bone_global_pose(a.skeleton.find_bone("Head")).origin
				for d in [["front", 0], ["q", 38], ["side", 90], ["side2", -90], ["qb", 150]]:
					a.face(PI + deg_to_rad(d[1]))
					cam.fov = 20; cam.position = Vector3(0, h.y + .22, 1.7); cam.look_at(Vector3(0, h.y + .13, 0))
					await _shot("face_" + d[0])
			"walk":
				a.player.play("rig/walking", 0)
				for i in 8:
					a.player.seek(a.player.current_animation_length * i / 8.0, true); a.player.pause()
					a.face(PI + deg_to_rad(50)); _cam(1.06, 6.2, 22)
					await _shot("walk_%d" % i)
			"hands":
				a.player.stop(); a.skeleton.reset_bone_poses(); a.face(PI)
				var h: Vector3 = a.skeleton.global_transform * a.skeleton.get_bone_global_pose(a.skeleton.find_bone("LeftHand")).origin
				for d in [["front", 0], ["out", 75], ["back", 180], ["in", -70]]:
					var r := deg_to_rad(d[1])
					cam.fov = 20; cam.position = h + Vector3(sin(r) * 1.5, .1, cos(r) * 1.5); cam.look_at(h + Vector3(.03, -.08, 0))
					await _shot("hand_" + d[0])
			"bones":
				a.player.stop(); a.skeleton.reset_bone_poses()
				_bones()
				await _around("bones", 1.06, 6.2, 22)
			"bend":
				a.player.stop()
				for b in [["shoulders_up", {"LeftArm": [Vector3(0, 0, 1), 75], "RightArm": [Vector3(0, 0, 1), -75]}, 0],
						["elbows", {"LeftForeArm": [Vector3(-1, 0, 0), 100], "RightForeArm": [Vector3(-1, 0, 0), 100]}, 35],
						["arms_front", {"LeftArm": [Vector3(-1, 0, 0), 80], "RightArm": [Vector3(-1, 0, 0), 80]}, 35],
						["hips", {"LeftUpLeg": [Vector3(-1, 0, 0), 75], "RightUpLeg": [Vector3(1, 0, 0), 25]}, 50],
						["knees", {"LeftUpLeg": [Vector3(-1, 0, 0), 70], "LeftLeg": [Vector3(1, 0, 0), 100], "RightLeg": [Vector3(1, 0, 0), 45]}, 60]]:
					a.skeleton.reset_bone_poses()
					for bone in b[1]:
						_turn_bone(bone, b[1][bone][0], b[1][bone][1])
					a.face(PI + deg_to_rad(b[2])); _cam(1.06, 6.2, 22)
					await _shot("bend_" + b[0])
			"film":   # loops frame by frame: film_<clip>_<view>_NNN.png at 30 fps
				for c in [["walking", 40, 1], ["walking", 90, 1], ["walking", 180, 1], ["idle", 25, 1], ["jab", 40, 1], ["hook", 40, 1], ["dodge", 40, 1]]:
					a.player.play("rig/" + c[0], 0); a.player.pause()
					a.face(PI + deg_to_rad(c[1])); _cam(1.02, 6.4, 22)
					var n := int(round(a.player.current_animation_length * 30))
					for i in n:
						a.player.seek(i / 30.0, true)
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png(out.path_join("film_%s_%d_%03d.png" % [c[0], c[1], i]))
			"clips":
				a.face(PI + deg_to_rad(35)); _cam(1.0, 7.0, 24)
				for c in [["jab", .35], ["hook", .5], ["hit", .3], ["dodge", .4], ["ko", .95], ["taunt", .4], ["throw", .5], ["running", .3]]:
					a.player.play("rig/" + c[0], 0); a.player.seek(a.player.current_animation_length * c[1], true); a.player.pause()
					await _shot("clip_" + c[0])
	get_tree().quit()
## Turn a bone around an axis of the body (X = his left, Z = front), on top of the rest pose.
func _turn_bone(bone: String, axis: Vector3, deg: float) -> void:
	var sk: Skeleton3D = a.skeleton
	var i := sk.find_bone(bone)
	var g := sk.get_bone_global_pose(i).basis.orthonormalized()
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.orthonormalized()
	sk.set_bone_pose_rotation(i, (parent.inverse() * Basis(axis, deg_to_rad(deg)) * g).get_rotation_quaternion())
## Draw the skeleton on top of the body.
func _bones() -> void:
	var sk: Skeleton3D = a.skeleton
	for i in sk.get_bone_count():
		var p := sk.get_bone_parent(i)
		var at := sk.get_bone_global_rest(i).origin
		_blob(sk, at, at + Vector3(0, .01, 0), 1.7, Color(1, .85, .1))
		if p >= 0:
			_blob(sk, sk.get_bone_global_rest(p).origin, at, .75, Color(.1, .95, 1))
func _blob(sk: Node3D, from: Vector3, to: Vector3, r: float, c: Color) -> void:
	var m := MeshInstance3D.new()
	var cm := CapsuleMesh.new(); cm.radius = r; cm.height = from.distance_to(to) + r * 2
	m.mesh = cm
	var mat := StandardMaterial3D.new(); mat.albedo_color = c; mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.no_depth_test = true
	mat.render_priority = 100 if r > 1 else 50
	m.material_override = mat
	sk.add_child(m)
	m.position = (from + to) / 2
	var d := (to - from).normalized()
	if absf(d.y) < .999: m.basis = Basis(Quaternion(Vector3.UP, d))
func _cam(y: float, dist: float, fov: float) -> void:
	cam.fov = fov; cam.position = Vector3(0, y + .5, dist); cam.look_at(Vector3(0, y, 0))
func _around(n: String, y: float, dist: float, fov: float) -> void:
	_cam(y, dist, fov)
	for d in [["front", 0], ["q", 40], ["side", 90], ["back", 180]]:
		a.face(PI + deg_to_rad(d[1]))
		await _shot("%s_%s" % [n, d[0]])
func _shot(n: String) -> void:
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(n + ".png"))
