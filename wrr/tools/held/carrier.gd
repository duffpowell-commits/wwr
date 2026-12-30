extends "res://tools/held/holder.gd"
## Duff carrying food (carry.json): both hands under the sides of it, elbows in, held out in front of his chest (Duff, Dec 30: "needs to hold
## the ingredients in front of him").
const HOW := {"thumb": [-0.55, 0.8, 0.25], "elbow": [-0.12, -0.35, -1], "base": [0, 0, 0], "loop": 3.0,
	"rocks": [["py", 0.8, 1], ["hx", 1.0, 1]],
	"pose": {"px": 0, "py": 116, "pz": 38, "pp": 0, "pw": 0, "pr": 0, "cp": 2, "np": 9, "hy": -3, "lfx": 14, "rfx": -14, "lfz": 5, "rfz": -5, "lft": 14, "rft": 20,
		"lex": 0.5, "ley": -1, "lez": -0.45, "rex": -0.5, "rey": -1, "rez": -0.45}}

static func spec(line: Dictionary) -> Dictionary:
	var out := HOW.duplicate(true)
	out.grips = line.grips
	out.pose.merge(line.get("pose", {}), true)
	return out

## His left hand is his right one in a mirror, instead of two fists on a stick.
func other(at: Transform3D, _p: Dictionary, _chest: Transform3D) -> Transform3D:
	var flip := Vector3(-1, 1, 1)
	var z := at.basis * (vec(how.thumb) * flip).normalized()
	var y := (at.basis * (vec(how.elbow) * flip)).normalized()
	y = (y - z * y.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z) * rest.LeftHand.basis, at * (vec(how.grips[1]) * metre) + y * WRIST * tall)

static func seal(what: Dictionary) -> String:
	return (JSON.stringify(what) + FileAccess.get_file_as_string("res://tools/held/holder.gd") + FileAccess.get_file_as_string("res://tools/held/carrier.gd")).md5_text()
