extends SceneTree
## Makes Duff's RED RIGHT HAND clip (wwr issue 40) and puts it in models/duff_clips.res as "red_right_hand".
## 28 frames at 30 a second: 1-6 he drops and coils with the fist at his hip, 7-14 he comes in behind it, 15-18 he stops dead
## on it, 19-28 he settles back to where the next clip can pick him up. Built on his own right straight ("burn"): this lowers
## him into it, chambers the fist, and gives the dash a stride and the stop a lunge. The travel itself isn't in the clip
## (RedRightHand.travel): the fight moves him by how far off the man is.
## Run: godot --headless --path . --script tools/bake_red_right_hand.gd

const FPS := 30.0
const FRAMES := 28
const LIB := "res://models/duff_clips.res"
const NAME := "red_right_hand"

## frame -> [second in "burn", how far his hips drop (cm), lean forward (deg), fist at the hip 0..1, stride 0..1, lunge (cm), arm straight out ahead 0..1]
const KEYS := {
	0: [.02, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], 3: [.36, 13.0, 9.0, .85, 0.0, 5.0, 0.0], 5: [.60, 23.0, 15.0, 1.0, 0.0, 9.0, 0.0], 6: [.66, 25.0, 17.0, 1.0, 0.0, 10.0, 0.0],
	8: [.80, 17.0, 24.0, .45, .75, 14.0, 0.0], 10: [.91, 12.0, 26.0, 0.0, 1.0, 18.0, .7], 12: [.95, 12.0, 22.0, 0.0, .8, 22.0, 1.0],
	14: [.95, 17.0, 15.0, 0.0, 0.0, 27.0, 1.0], 18: [.95, 18.0, 15.0, 0.0, 0.0, 27.0, 1.0],
	22: [1.02, 9.0, 9.0, 0.0, 0.0, 15.0, .35], 25: [1.12, 3.0, 3.0, 0.0, 0.0, 6.0, 0.0], 28: [1.25, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]}

var sk: Skeleton3D
var lib: AnimationLibrary

func _init() -> void:
	lib = load(LIB)
	var body: Node3D = (load("res://models/duff.glb") as PackedScene).instantiate()
	root.add_child(body)
	await process_frame  # a skeleton only works out where its bones are once it's in a running tree
	sk = body.find_child("Skeleton3D", true, false)
	(body.find_child("AnimationPlayer", true, false) as AnimationPlayer).active = false
	var burn := lib.get_animation("burn")
	var out := Animation.new()
	out.length = FRAMES / FPS
	var tracks := {}  # bone -> its rotation track
	for t in burn.get_track_count():
		if burn.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			var to := out.add_track(Animation.TYPE_ROTATION_3D)
			out.track_set_path(to, burn.track_get_path(t))
			tracks[str(burn.track_get_path(t)).get_slice(":", 1)] = to
	for t in burn.get_track_count():
		if burn.track_get_type(t) == Animation.TYPE_POSITION_3D and not str(burn.track_get_path(t)).ends_with(":Hips"):
			burn.copy_track(t, out)
	var hips_path := ""
	for t in burn.get_track_count():
		if burn.track_get_type(t) == Animation.TYPE_POSITION_3D and str(burn.track_get_path(t)).ends_with(":Hips"):
			hips_path = str(burn.track_get_path(t))
	var hips_track := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(hips_track, hips_path)
	var stride := _stride()
	for f in FRAMES + 1:
		_pose(f, stride)
		for bone in tracks:
			out.rotation_track_insert_key(tracks[bone], f / FPS, sk.get_bone_pose_rotation(sk.find_bone(bone)))
		out.position_track_insert_key(hips_track, f / FPS, sk.get_bone_pose_position(sk.find_bone("Hips")))
	if lib.has_animation(NAME):
		lib.remove_animation(NAME)
	lib.add_animation(NAME, out)
	print("BAKED %s: %d frames, %.3f s, %d tracks, save %d" % [NAME, FRAMES, out.length, out.get_track_count(), ResourceSaver.save(lib, LIB)])
	quit()

func _at(f: float) -> Array:
	var ks := KEYS.keys()
	for i in ks.size() - 1:
		if f <= ks[i + 1]:
			var u := smoothstep(0, 1, (f - ks[i]) / float(ks[i + 1] - ks[i]))
			return range(7).map(func(j): return lerpf(KEYS[ks[i]][j], KEYS[ks[i + 1]][j], u))
	return KEYS[FRAMES]

func _show(clip: String, at: float) -> void:
	sk.reset_bone_poses()  # nothing left over from the frame before
	var a := lib.get_animation(clip)
	for t in a.get_track_count():
		var bone := sk.find_bone(str(a.track_get_path(t)).get_slice(":", 1))
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			sk.set_bone_pose_rotation(bone, a.rotation_track_interpolate(t, at))
		elif a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			sk.set_bone_pose_position(bone, a.position_track_interpolate(t, at))
	sk.force_update_all_bone_transforms()

## Where the legs are at the widest step of his run.
func _stride() -> Dictionary:
	var best := {}
	var wide := 0.0
	var long := lib.get_animation("running").length
	for i in 24:
		_show("running", long * i / 24.0)
		var gap := sk.get_bone_global_pose(sk.find_bone("LeftFoot")).origin.z - sk.get_bone_global_pose(sk.find_bone("RightFoot")).origin.z
		if gap > wide:  # left foot in front, like his stance: the right leg pushes, the right fist leads
			wide = gap
			best = {}
			for b in ["LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]:
				best[b] = sk.get_bone_global_pose(sk.find_bone(b)).basis.get_rotation_quaternion()
	return best

func _pose(f: int, stride: Dictionary) -> void:
	var k := _at(f)
	_show("burn", k[0])
	var feet := {}
	for side in ["Left", "Right"]:
		feet[side] = sk.get_bone_global_pose(sk.find_bone(side + "Foot"))
	# down, forward and bent over it
	var hips := sk.find_bone("Hips")
	sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + Vector3(0, -k[1], k[5] * .35))
	for b in ["Spine02", "Spine01"]:  # "Spine" has no track in his clips, so it can't take a share
		_turn(b, Quaternion(Vector3.RIGHT, deg_to_rad(k[2] / 2.0)))
	_turn("neck", Quaternion(Vector3.RIGHT, deg_to_rad(-k[2] * 1.4)))  # his eyes stay on the man
	# feet: planted wide for the coil and the stop, a long stride between
	feet.Left.origin.z += k[5]
	feet.Right.origin.z -= k[5] * 1.15
	feet.Right.origin.y += k[5] * .12
	for side in ["Left", "Right"]:
		_reach(side + "UpLeg", side + "Leg", side + "Foot", feet[side].origin, Vector3(.12 if side == "Left" else -.12, 0, 1))
		_aim(side + "Foot", feet[side].basis.get_rotation_quaternion())
	if k[4] > 0:
		for b in ["LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]:
			var now := sk.get_bone_global_pose(sk.find_bone(b)).basis.get_rotation_quaternion()
			_aim(b, now.slerp(stride[b], k[4]))
	# the right fist: down by his hip with the elbow behind him, then straight out ahead, level with his shoulder
	var fist := sk.get_bone_global_pose(sk.find_bone("RightHand")).origin
	if k[3] > 0:
		var hip := sk.get_bone_global_pose(sk.find_bone("RightUpLeg")).origin
		var way := sk.get_bone_global_pose(hips).basis.orthonormalized()
		_reach("RightArm", "RightForeArm", "RightHand", fist.lerp(hip + way * Vector3(-15, 0, 5) + Vector3(0, 9, 0), k[3]), way * Vector3(-.5, .1, -1))
	if k[6] > 0:
		var shoulder := sk.get_bone_global_pose(sk.find_bone("RightArm")).origin
		_reach("RightArm", "RightForeArm", "RightHand", fist.lerp(shoulder + Vector3(5, 5, 60), k[6]), Vector3(-.5, -1, 0))
	if maxf(k[3], k[6]) > 0:  # a straight wrist behind it
		var hand := sk.find_bone("RightHand")
		sk.set_bone_pose_rotation(hand, sk.get_bone_pose_rotation(hand).slerp(sk.get_bone_rest(hand).basis.get_rotation_quaternion(), maxf(k[3], k[6])))

func _turn(bone: String, by: Quaternion) -> void:
	_aim(bone, by * sk.get_bone_global_pose(sk.find_bone(bone)).basis.get_rotation_quaternion())

## Give a bone this rotation in the skeleton's own space.
func _aim(bone: String, q: Quaternion) -> void:
	var i := sk.find_bone(bone)
	var up := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(i, (up.inverse() * q).normalized())
	sk.force_update_all_bone_transforms()

## Two bones put the third at `to`, bending toward `pole`.
func _reach(a: String, b: String, c: String, to: Vector3, pole: Vector3) -> void:
	sk.force_update_all_bone_transforms()
	var pa := sk.get_bone_global_pose(sk.find_bone(a)).origin
	var pb := sk.get_bone_global_pose(sk.find_bone(b)).origin
	var pc := sk.get_bone_global_pose(sk.find_bone(c)).origin
	var la := pa.distance_to(pb)
	var lb := pb.distance_to(pc)
	var line := to - pa
	var d := clampf(line.length(), absf(la - lb) + .5, la + lb - .5)
	var along := line.normalized()
	var out := (pole - along * pole.dot(along)).normalized()
	var x := (la * la - lb * lb + d * d) / (2 * d)
	var knee := pa + along * x + out * sqrt(maxf(0, la * la - x * x))
	_turn(a, Quaternion((pb - pa).normalized(), (knee - pa).normalized()))
	pb = sk.get_bone_global_pose(sk.find_bone(b)).origin
	pc = sk.get_bone_global_pose(sk.find_bone(c)).origin
	_turn(b, Quaternion((pc - pb).normalized(), (pa + along * d - pb).normalized()))
