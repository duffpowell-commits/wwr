class_name ExpoGear
## What The Expo wears to work: a headset, a sash of tickets and a towel, hung on his bones.

const P := preload("res://scripts/prop_shapes.gd")

static func give(a: Node3D) -> void:
	_on(a, "Head", func(k: SetKit):
		var arc := []
		for i in 13:
			var t := PI * i / 12.0
			arc.append(Vector3(cos(t) * .122, .115 + sin(t) * .135, -.005))
		k.tube(arc, .013, "paint", P.INKY, 7)
		for s in [-1, 1]:
			k.cyl(.040, .034, Vector3(s * .124, .110, -.002), "leather", Color(1.9, .70, .16), Vector3(0, 0, 90), -1, 14)
		k.tube([Vector3(.126, .095, .015), Vector3(.120, .030, .09), Vector3(.055, .000, .150)], .007, "paint", P.INKY, 6)
		k.ball(.017, Vector3(.050, .000, .152), "paint", P.INKY, Vector3.ONE, "", 8))
	_on(a, "Spine02", func(k: SetKit):
		for i in 9:  # tickets, pinned one under the other from his shoulder to his hip
			var t := i / 8.0
			var at := Vector3(lerpf(.20, -.17, t), lerpf(.17, -.30, t), lerpf(.175, .262, sin(minf(t * 1.25, 1.0) * PI * .62)) + .012 * (i % 2))
			k.box(Vector3(.085, .115, .005), at, "paint", Color(1.12, 1.08, .98) if i % 3 else Color(1.1, .80, .34), Vector3(-6, lerpf(14, -12, t), -38 + (i * 17) % 13), .001)
			k.box(Vector3(.05, .008, .003), at + Vector3(0, .02, .006), "paint", P.INKY, Vector3(-6, lerpf(14, -12, t), -38 + (i * 17) % 13), .001, "flat"))

static func _on(a: Node3D, bone: String, make: Callable) -> void:
	var n := Node3D.new()
	var k := SetKit.new()
	make.call(k)
	k.done(n)
	a.add_child(n)
	a.attach(bone, n, Transform3D.IDENTITY)
