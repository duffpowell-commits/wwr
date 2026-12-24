class_name GymSet
## Sonny's ring at The Ninth Round: where the pads, the title and the look in the mirror between rounds all happen.

const PROPS := "res://models/props/dojo/"
const GYM := {"chrome": Color(.42, .44, .48), "mirror": Color(.38, .47, .52), "paper": Color(.50, .46, .38), "leatherBlack": Color(.16, .14, .17), "leather": Color(.44, .13, .11), "timber": Color(.42, .27, .16), "gold": Color(.56, .42, .16)}  ## the dojo pack's bare whites and greys, brought down to Duff's palette
const RING_SCALE := .82  ## the pack ring's canvas is 0.61 m up; this puts it at FLOOR
const FLOOR := .5

static func build(on: Node3D) -> void:
	Look.world(on, Color(.1, .08, .1), Color(.75, .7, .72), .6)
	Look.sun(on, -55, -30, Color(1, .95, .88), 1.0)
	Look.lamp(on, Vector3(0, 3.6, 0), Color(1, .9, .7), 1.4, 8)
	Rooms.gym(on)
	# W12 boxing ring (CC0): scaled so its canvas is at 0.5 m, where Duff and Sonny stand
	Look.model(on, PROPS + "boxing-ring.glb", Vector3(0, 0, -.3), 0, RING_SCALE,
		{"ironDark": Color(.17, .22, .34), "canvas": Color(.50, .455, .40), "blue": Color(.13, .37, .40), "red": Color(.52, .12, .10), "rope": Color(.55, .17, .13), "steel": Color(.40, .42, .46)})
	Look.model(on, PROPS + "corner-stool.glb", Vector3(2.15, .5, -2.45), -45, 1.0, GYM)
	Look.model(on, PROPS + "ring-bell.glb", Vector3(-3.3, 0, -2.6), 30, 1.0, GYM)
	# W13 heavy bag + W14 gym dressing around the ring
	Look.model(on, PROPS + "heavy-bag.glb", Vector3(3.75, 0, -1.2), 0, 1.0, GYM)
	Look.model(on, PROPS + "mirror-wall.glb", Vector3(5.6, 0, -3.38), 0, .8, GYM)
	Look.model(on, PROPS + "weight-rack.glb", Vector3(4.6, 0, -2.7), 0, 1.0, GYM)
	Look.model(on, PROPS + "flat-bench.glb", Vector3(4.3, 0, .6), 90, 1.0, GYM)
	Look.model(on, PROPS + "dumbbell-set.glb", Vector3(-3.6, 0, -1.4), 90, 1.0, GYM)
	Look.model(on, PROPS + "kettlebells.glb", Vector3(-3.5, 0, .3), 80, 1.0, GYM)

## The pads on Sonny's hands.
static func pads(sonny: Node3D) -> void:
	for hand in ["LeftHand", "RightHand"]:
		var pad := Node3D.new()
		var pk := SetKit.new()
		pk.box(Vector3(.16, .24, .08), Vector3.ZERO, "leather", Color(1.5, .46, .36), Vector3.ZERO, .035)
		pk.cyl(.05, .012, Vector3(0, 0, .042), "cloth", PropShapes.CREAM * 1.6, Vector3(90, 0, 0), -1, 14, "flat")
		pk.done(pad)
		sonny.get_parent().add_child(pad)
		sonny.attach(hand, pad, Transform3D(Basis.IDENTITY, Vector3(0, .08, .02)))
