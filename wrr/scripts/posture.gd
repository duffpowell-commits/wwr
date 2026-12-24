class_name Posture
extends SkeletonModifier3D
## What shape he's in, laid over whatever clip is playing: `slouch` 1 bends his back, drops his head and hangs his arms,
## 0 leaves the clip as it is, and a little under 0 puts his chest out. `belly` 1 is a fork's worth of staff meal.

const LEAN := {"Spine": 15.0, "Spine01": 15.0, "Spine02": 15.0, "neck": 20.0, "Head": -41.0}  ## degrees forward, at slouch 1
const ARMS := -34.0                          ## the arms hang straight down whatever the back does
const BELLY := Vector3(1.2, 1.0, 1.5)      ## how much wider and deeper his middle gets, at belly 1

var slouch := 0.0
var belly := 0.0

func take(level: int) -> void:
	var s := Night.shape(level)
	slouch = s.slouch
	belly = s.belly

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var hips := sk.find_bone("Hips")
	var turned := sk.get_bone_global_pose(hips).basis.orthonormalized() * sk.get_bone_global_rest(hips).basis.orthonormalized().inverse()
	_across = (turned * Vector3.RIGHT * Vector3(1, 0, 1)).normalized()  # across his hips, whichever way he's standing
	for b in LEAN:
		_turn(sk, b, LEAN[b] * slouch)
	for b in ["LeftArm", "RightArm"]:
		_turn(sk, b, ARMS * slouch)
	var mid := sk.find_bone("Spine01")
	var up := sk.find_bone("Spine02")
	var k := Vector3.ONE.lerp(BELLY, belly)
	sk.set_bone_pose_scale(mid, k)
	sk.set_bone_pose_scale(up, Vector3.ONE / k)

var _across := Vector3.RIGHT

## Turn a bone forward about the line across his hips, whatever its rest pose is.
func _turn(sk: Skeleton3D, bone: String, degrees: float) -> void:
	var i := sk.find_bone(bone)
	if i < 0 or absf(degrees) < .01:
		return
	var g := sk.get_bone_global_pose(i)
	g.basis = Basis(_across, deg_to_rad(degrees)) * g.basis
	sk.set_bone_global_pose(i, g)
