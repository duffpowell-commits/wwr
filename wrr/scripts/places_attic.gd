class_name PlacesAttic
## Grandma's attic on a dusty afternoon: the roof comes down to a knee wall behind the fight, a round window in a
## dormer throws light on the one trunk that matters, and forty years of boxes know what they're doing.
## Built with SetKit like scripts/places.gd. Set dressing only: the rules never read any of it.
## The roof is one plane from the knee wall (z EAVE, y KNEE) rising toward the camera at PITCH; `_up()` turns a
## height into a spot on it. Pieces are split at SPLIT so nothing low hangs over the fight.

const P := preload("res://scripts/prop_shapes.gd")
const W := Places.W
const BACK := Places.BACK
const EAVE := -5.7
const KNEE := 1.45
const RISE := .86                          ## metres up per metre toward the camera
const SPLIT := 3.36                        ## where the roof crosses into the fight's airspace
const DORMER := -1.35                      ## the middle of the round window
const HALF := 1.75
const TIMBER := Color(.98, .96, .94)
const BOARD := Color(.66, .74, .86)

static func light(parent: Node3D, _kind: String) -> void:
	Look.world(parent, Color(.20, .15, .14), Color(.90, .84, .86), .56)
	Look.sun(parent, -50, 26, Color(1, .92, .80), .62)
	Look.lamp(parent, Vector3(DORMER, 2.7, -3.9), Color(1, .86, .58), 1.3, 6.0)
	Look.lamp(parent, Vector3(4.1, 2.7, -3.7), Color(1, .80, .52), 1.0, 5.5)
	Look.lamp(parent, Vector3(-8.4, 1.6, -3.9), Color(1, .82, .56), .8, 4.5)

static func _tilt() -> float:
	return rad_to_deg(atan2(1.0, RISE))    # how far a wall leans to become this roof

static func _up(y: float) -> Vector3:
	return Vector3(0, y, EAVE + (y - KNEE) / RISE)

static func _len(y: float) -> float:       # metres along the slope from the knee wall
	return (y - KNEE) * sqrt(1.0 + 1.0 / (RISE * RISE))

## A timber lying under the roof boards from one (x, height) to another.
static func _rafter(k: SetKit, x0: float, y0: float, x1: float, y1: float, w := .15, d := .20, col := TIMBER) -> void:
	var a := Vector2(x0, _len(y0)); var b := Vector2(x1, _len(y1))
	var m := (a + b) / 2
	var keep := k.xf
	k.xf = keep * Transform3D(SetKit._rot(Vector3(_tilt(), 0, 0)), Vector3(0, KNEE, EAVE))
	k.box(Vector3(w, a.distance_to(b), d), Vector3(m.x, m.y, d / 2 + .02), "wood", col * (.92 + .12 * absf(sin(x0 * 5.0))), Vector3(0, 0, rad_to_deg((b - a).angle()) - 90), .02)
	k.xf = keep

static func _roof(k: SetKit) -> void:
	var s := _len(SPLIT); var top := _len(5.3); var peak := _len(4.62)
	var keep := k.xf
	k.xf = keep * Transform3D(SetKit._rot(Vector3(_tilt(), 0, 0)), Vector3(0, KNEE, EAVE))
	var l := DORMER - HALF; var r := DORMER + HALF
	k.cut(PackedVector2Array([Vector2(-W - 2, 0), Vector2(l, 0), Vector2(l, s), Vector2(-W - 2, s)]), .06, Vector3.ZERO, "planks", BOARD, Vector3.ZERO, "flat")
	k.cut(PackedVector2Array([Vector2(r, 0), Vector2(W + 2, 0), Vector2(W + 2, s), Vector2(r, s)]), .06, Vector3.ZERO, "planks", BOARD, Vector3.ZERO, "flat")
	k.cut(PackedVector2Array([Vector2(-W - 2, s), Vector2(l, s), Vector2(DORMER, peak), Vector2(r, s), Vector2(W + 2, s), Vector2(W + 2, top), Vector2(-W - 2, top)]), .06, Vector3.ZERO, "planks", BOARD, Vector3.ZERO, "flat")
	k.xf = keep
	var x := -18.6
	while x < 19.0:
		if absf(x - DORMER) > HALF + .3:
			_rafter(k, x, KNEE, x, SPLIT - .09)
			_rafter(k, x, SPLIT - .10, x, 5.2)
		x += 1.42
	for s_ in [-1, 1]:  # the dormer's own timbers
		_rafter(k, DORMER + s_ * HALF, KNEE, DORMER + s_ * HALF, SPLIT - .10, .20, .24, TIMBER * 1.12)
		_rafter(k, DORMER + s_ * HALF, SPLIT, DORMER, 4.62, .20, .24, TIMBER * 1.12)
	# nails that came through, and a wasps' nest nobody mentions
	var nest := _up(3.0) + Vector3(-9.0, .60, .84)
	k.lathe([Vector2(.001, -.34), Vector2(.07, -.33), Vector2(.10, -.25), Vector2(.17, -.24), Vector2(.18, -.14), Vector2(.24, -.13), Vector2(.25, .0), Vector2(.22, .02), Vector2(.21, .14), Vector2(.10, .22)], nest, "cardboard", Color(1.25, 1.22, 1.16), Vector3.ZERO, 12)
	k.cyl(.05, .02, nest + Vector3(.02, -.18, .18), "paint", P.INKY, Vector3(70, 0, 0), -1, 8, "flat")

static func _dormer(k: SetKit) -> void:
	var c := DORMER
	k.box(Vector3(HALF * 2 + .3, 3.6, .12), Vector3(c, KNEE + 1.6, EAVE - .10), "planks", Color(1.05, 1.06, 1.08), Vector3.ZERO, .01)
	for s in [-1, 1]:  # cheeks
		k.cut(PackedVector2Array([Vector2(0, KNEE), Vector2(0, SPLIT), Vector2(-(SPLIT - KNEE) / RISE, SPLIT)]), .08, Vector3(c + s * (HALF + .04), 0, EAVE), "planks", Color(.80, .82, .88), Vector3(0, 90, 0))
	# its own little roof, back to where the big one takes over
	for s in [-1, 1]:
		var a := Vector3(c + s * HALF, SPLIT, EAVE)
		var top := Vector3(c, 4.62, EAVE)
		var quad := PackedVector3Array([a, a + Vector3(0, 0, (SPLIT - KNEE) / RISE + .1), top + Vector3(0, 0, (4.62 - KNEE) / RISE + .1), top])
		var n := Vector3(-s * (4.62 - SPLIT), -HALF, 0).normalized()
		var uv := PackedVector2Array()
		for q in quad:
			uv.append(Vector2(q.z, (q.y - SPLIT) * 1.7) / SetKit.SURFACES["planks"])
		k._add("planks", "flat", quad, PackedVector3Array([n, n, n, n]), uv, PackedInt32Array([0, 1, 2, 0, 2, 3] if s < 0 else [0, 2, 1, 0, 3, 2]), Transform3D.IDENTITY, Color(.60, .62, .70))
	# the round window
	var y := 2.72
	var o := Vector3(c, y, EAVE + .02)
	k.cyl(.96, .16, o, "wood", TIMBER * 1.25, Vector3(90, 0, 0), .92, 24)
	k.cyl(.78, .04, o + Vector3(0, 0, .08), "paint", Color(1.95, 1.52, .86), Vector3(90, 0, 0), -1, 24, "glow")
	for q in [[-.30, -.34, .34, .20], [.22, -.42, .40, .22], [.02, -.52, .5, .18]]:  # the tree outside
		k.cyl(q[2] * .6, .02, o + Vector3(q[0], q[1], .105), "paint", Color(1.20, 1.05, .30), Vector3(90, 0, 0), -1, 9, "glow")
	for a in [0.0, 90.0]:
		k.box(Vector3(1.60, .07, .07), o + Vector3(0, 0, .13), "wood", TIMBER * 1.1, Vector3(0, 0, a), .01)
	k.box(Vector3(2.1, .10, .34), Vector3(c, y - 1.02, EAVE + .14), "wood", TIMBER * 1.1)
	P.plant(k, Vector3(c + .72, y - .97, EAVE + .16), .34, Color(.80, .44, .30))  # it was alive in 2009
	k.box(Vector3(.26, .16, .12), Vector3(c - .66, y - .89, EAVE + .18), "books", Color(1.1, 1.0, .9), Vector3(0, 8, 0), .01)

## Where the window's light lands: a leaning round of sun with the glazing bars in it, and dust all the way down.
static func _sunbeam(k: SetKit) -> void:
	var at_ := Vector2(DORMER + .75, -1.0)
	var skew := .34
	for q in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
		var v := PackedVector3Array([Vector3.ZERO]); var n := PackedVector3Array([Vector3.UP]); var uv := PackedVector2Array([Vector2.ZERO]); var idx := PackedInt32Array()
		for i in 7:
			var a := PI / 2 * i / 6.0
			v.append(Vector3(q[0] * cos(a) * .92 + q[1] * sin(a) * skew, 0, q[1] * sin(a) * 1.25)); n.append(Vector3.UP); uv.append(Vector2(v[-1].x, v[-1].z) / 2.0)
			if i > 0:
				idx.append_array([0, i, i + 1] if q[0] * q[1] > 0 else [0, i + 1, i])
		k._add("floorboards", "flat", v, n, uv, idx, Transform3D(Basis(), Vector3(at_.x + q[0] * .06 + q[1] * .02, .022, at_.y + q[1] * .07)), Color(1.9, 1.52, .92))
	var r := RandomNumberGenerator.new()
	r.seed = 87
	for i in 150:
		var t := r.randf()
		var from := Vector3(DORMER + r.randf_range(-.6, .6), 2.72 + r.randf_range(-.6, .6), EAVE + .3)
		var to := Vector3(at_.x + r.randf_range(-.8, .8), 0, at_.y + r.randf_range(-.9, .9))
		var p := from.lerp(to, t)
		if p.z < -3.5 or p.y < .14:
			var z := .020 + .026 * r.randf()
			k.box(Vector3(z, z, .004), p, "paint", Color(1.9, 1.7, 1.2), Vector3(0, 0, 45), .001, "glow")

# ---------------------------------------------------------------- what she kept
static func _write(parent: Node, k: SetKit, text: String, p: Vector3, px: int, ink: Color, yaw := 0.0, roll := 0.0) -> void:
	var l := Look.label(parent, text, k.xf * p, px, ink)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.rotation_degrees = Vector3(0, yaw, roll)
	l.outline_size = 0
	l.line_spacing = -px * .55

## A cardboard box, taped, with her handwriting on it if she had something to say.
static func _box(k: SetKit, parent: Node, p: Vector3, s: Vector3, yaw := 0.0, text := "", px := 40, col := Color(1.15, 1.0, .84), ink := Color(.36, .12, .12)) -> void:
	k.at(p, yaw)
	k.box(s, Vector3(0, s.y / 2, 0), "cardboard", col, Vector3.ZERO, .02)
	k.box(Vector3(.09, .012, s.z + .012), Vector3(0, s.y, 0), "paint", Color(.98, .84, .58), Vector3.ZERO, .003)
	k.box(Vector3(.09, s.y * .30, .012), Vector3(0, s.y * .86, s.z / 2), "paint", Color(.98, .84, .58), Vector3.ZERO, .003)
	k.box(Vector3(s.x * .92, .010, .012), Vector3(0, s.y * .985, s.z / 2 + .004), "paint", Color(.52, .34, .24), Vector3.ZERO, .002, "flat")
	if text != "":
		_write(parent, k, text, Vector3(0, s.y * .42, s.z / 2 + .02), px, ink, yaw, sin(p.x * 7.0) * 3.0)
	k.at()

static func _trunk(k: SetKit, parent: Node, p: Vector3, yaw: float) -> void:
	k.at(p, yaw)
	k.box(Vector3(1.56, .60, .78), Vector3(0, .34, 0), "leather", Color(.34, .62, .62), Vector3.ZERO, .03)
	k.cut(PackedVector2Array([Vector2(-.39, 0), Vector2(.39, 0), Vector2(.36, .14), Vector2(.20, .23), Vector2(-.20, .23), Vector2(-.36, .14)]), 1.56, Vector3(0, .66, 0), "leather", Color(.38, .68, .66), Vector3(0, 90, 0))
	k.box(Vector3(1.62, .07, .84), Vector3(0, .645, 0), "paint", P.BRASS)
	k.box(Vector3(1.62, .08, .84), Vector3(0, .06, 0), "paint", P.BRASS * .85)
	for x in [-.70, -.26, .26, .70]:
		k.box(Vector3(.09, .60, .03), Vector3(x, .35, .40), "wood", TIMBER * 1.3, Vector3.ZERO, .008)
		k.cut(PackedVector2Array([Vector2(-.40, 0), Vector2(.40, 0), Vector2(.375, .15), Vector2(.21, .245), Vector2(-.21, .245), Vector2(-.375, .15)]), .09, Vector3(x, .665, 0), "wood", TIMBER * 1.3, Vector3(0, 90, 0))
	k.box(Vector3(.20, .24, .05), Vector3(0, .62, .43), "paint", P.BRASS * 1.15, Vector3.ZERO, .02)
	k.box(Vector3(.04, .08, .02), Vector3(0, .58, .46), "paint", P.INKY, Vector3.ZERO, .004, "flat")
	for s in [-1, 1]:
		k.tube([Vector3(s * .79, .42, .14), Vector3(s * .87, .34, .10), Vector3(s * .87, .34, -.10), Vector3(s * .79, .42, -.14)], .025, "leather", Color(.62, .36, .24), 6)
	for q in [[-.48, .42, .24, .16, P.RED, 8], [.50, .30, .20, .20, P.MUSTARD, -12], [-.50, .22, .16, .12, P.CREAM, -6]]:  # been places
		k.box(Vector3(q[2], q[3], .01), Vector3(q[0], q[1], .396), "paint", q[4], Vector3(0, 0, q[5]), .002, "flat")
	# the tin
	k.box(Vector3(.62, .03, .40), Vector3(.02, .905, .02), "cloth", Color(1.4, 1.3, 1.15), Vector3(0, 6, 0), .008)  # a doily, for respect
	k.box(Vector3(.44, .26, .28), Vector3(0, 1.05, .02), "paint", Color(1.05, .30, .24), Vector3(0, -8, 0), .03)
	k.box(Vector3(.47, .07, .31), Vector3(0, 1.20, .02), "paint", Color(1.45, 1.05, .42), Vector3(0, -8, 0), .02)
	k.box(Vector3(.30, .13, .01), Vector3(-.02, 1.05, .165), "paint", P.CREAM * 1.15, Vector3(0, -8, 0), .003, "flat")
	k.box(Vector3(.20, .025, .01), Vector3(-.02, 1.07, .172), "paint", P.RED, Vector3(0, -8, 0), .002, "flat")
	k.box(Vector3(.14, .02, .01), Vector3(-.02, 1.03, .172), "paint", P.RED, Vector3(0, -8, 0), .002, "flat")
	k.cut(PackedVector2Array([Vector2(-.13, -.10), Vector2(.10, -.10), Vector2(.13, .08), Vector2(-.10, .10)]), .006, Vector3(.30, 1.0, .20), "paint", P.CREAM * 1.2, Vector3(-20, 0, 16), "flat")  # one card, sticking out
	for a in [0.0, 90.0]:  # it glints
		k.cut(PackedVector2Array([Vector2(-.34, 0), Vector2(0, -.030), Vector2(.34, 0), Vector2(0, .030)]), .004, Vector3(.21, 1.27, .24), "paint", Color(1.95, 1.85, 1.4), Vector3(0, 0, a + 14), "glow")
	k.at()

static func _dress_form(k: SetKit, p: Vector3) -> void:
	k.lathe([Vector2(.001, .60), Vector2(.16, .62), Vector2(.25, .74), Vector2(.23, .92), Vector2(.155, 1.10), Vector2(.21, 1.30), Vector2(.235, 1.40), Vector2(.18, 1.54), Vector2(.075, 1.60), Vector2(.065, 1.68), Vector2(.001, 1.70)], p, "cloth", Color(1.35, 1.10, .88), Vector3(0, 0, 0), 14)
	k.lathe([Vector2(.036, 1.70), Vector2(.05, 1.74), Vector2(.03, 1.80), Vector2(.001, 1.82)], p, "wood", TIMBER * 1.2, Vector3.ZERO, 8)
	k.cyl(.025, .52, p + Vector3(0, .36, 0), "wood", TIMBER, Vector3.ZERO, -1, 8)
	for i in 3:
		var a := TAU * i / 3 + .5
		k.tube([p + Vector3(0, .20, 0), p + Vector3(sin(a) * .28, .03, cos(a) * .28)], .024, "wood", TIMBER, 6)
	k.lathe([Vector2(.36, .56), Vector2(.30, .70), Vector2(.262, .84), Vector2(.18, 1.06)], p, "cloth", Color(.98, .42, .42), Vector3.ZERO, 14)  # half an apron, pinned in 1974
	k.box(Vector3(.05, .52, .02), p + Vector3(.09, 1.32, .215), "paint", P.MUSTARD, Vector3(-4, 0, 6), .003)

static func _rocker(k: SetKit, p: Vector3, yaw: float) -> void:
	k.at(p, yaw)
	var c := Color(1.35, 1.05, .80)
	for s in [-.29, .29]:
		k.tube([Vector3(s, .14, .52), Vector3(s, .05, .26), Vector3(s, .03, 0), Vector3(s, .06, -.30), Vector3(s, .17, -.58)], .026, "wood", c, 6)
		k.tube([Vector3(s, .05, .24), Vector3(s * .95, .46, .22), Vector3(s, .72, .20)], .024, "wood", c, 6)
		k.tube([Vector3(s, .05, -.20), Vector3(s * .95, .46, -.22), Vector3(s * .92, 1.22, -.42)], .026, "wood", c, 6)
		k.box(Vector3(.07, .04, .52), Vector3(s, .74, 0), "wood", c)
	k.box(Vector3(.60, .05, .52), Vector3(0, .47, 0), "wood", c)
	k.box(Vector3(.62, .16, .04), Vector3(0, 1.20, -.415), "wood", c, Vector3(-14, 0, 0))
	for i in 5:
		k.tube([Vector3(-.20 + i * .10, .48, -.22), Vector3(-.20 + i * .10, 1.14, -.40)], .014, "wood", c, 5)
	k.box(Vector3(.56, .08, .48), Vector3(0, .53, .02), "cloth", Color(.52, .82, .80), Vector3.ZERO, .035)
	for i in 4:  # her blanket, over the arm
		k.box(Vector3(.05, .52, .115), Vector3(.325, .52, -.18 + i * .118), "cloth", [P.RED, P.MUSTARD, P.CREAM, P.TEAL][i] * 1.25, Vector3.ZERO, .014)
	k.at()

static func _sewing(k: SetKit, p: Vector3, yaw := 0.0) -> void:
	k.at(p, yaw)
	k.box(Vector3(1.12, .06, .54), Vector3(0, .76, 0), "wood", TIMBER * 1.3)
	k.box(Vector3(1.02, .14, .46), Vector3(0, .67, 0), "wood", TIMBER * 1.05)
	for s in [-1, 1]:
		k.tube([Vector3(s * .50, .02, .22), Vector3(s * .36, .36, 0), Vector3(s * .48, .62, .14)], .024, "paint", P.INKY, 6)
		k.tube([Vector3(s * .50, .02, -.22), Vector3(s * .36, .36, 0), Vector3(s * .48, .62, -.14)], .024, "paint", P.INKY, 6)
	k.box(Vector3(.48, .03, .28), Vector3(0, .14, .06), "paint", P.INKY, Vector3(12, 0, 0))
	k.lathe([Vector2(.16, -.02), Vector2(.20, -.02), Vector2(.20, .02), Vector2(.16, .02)], Vector3(.28, .36, .04), "paint", P.INKY, Vector3(90, 0, 0), 14)
	k.box(Vector3(.62, .07, .22), Vector3(0, .82, .02), "paint", Color(.24, .22, .28), Vector3.ZERO, .02)
	k.box(Vector3(.12, .30, .13), Vector3(.22, .98, .02), "paint", Color(.24, .22, .28), Vector3.ZERO, .035)
	k.box(Vector3(.52, .12, .12), Vector3(-.02, 1.14, .02), "paint", Color(.24, .22, .28), Vector3.ZERO, .04)
	k.box(Vector3(.09, .22, .11), Vector3(-.24, 1.04, .02), "paint", Color(.24, .22, .28), Vector3.ZERO, .025)
	k.box(Vector3(.34, .03, .01), Vector3(0, 1.14, .085), "paint", P.BRASS * 1.2, Vector3.ZERO, .003, "flat")
	k.cyl(.10, .04, Vector3(.32, 1.10, .02), "paint", P.BRASS, Vector3(0, 0, 90), -1, 12)
	k.cyl(.04, .11, Vector3(.10, 1.26, .02), "paint", P.RED, Vector3.ZERO, -1, 8)
	k.box(Vector3(.40, .012, .42), Vector3(-.30, .80, .14), "cloth", Color(.98, .52, .56), Vector3(4, 12, 0), .004)
	k.at()

static func _birdcage(k: SetKit, p: Vector3, r := .27) -> void:  # p: the ring on top
	k.cyl(r + .02, .06, p - Vector3(0, .84, 0), "paint", P.BRASS, Vector3.ZERO, -1, 14)
	for i in 10:
		var a := TAU * i / 10
		var d := Vector3(sin(a), 0, cos(a)) * r
		k.tube([p + d - Vector3(0, .82, 0), p + d - Vector3(0, .32, 0), p + d * .62 - Vector3(0, .13, 0), p - Vector3(0, .05, 0)], .009, "paint", P.BRASS * 1.1, 4)
	k.lathe([Vector2(r, -.40), Vector2(r + .012, -.38), Vector2(r, -.36)], p, "paint", P.BRASS, Vector3.ZERO, 14)
	k.tube([p + Vector3(-.12, -.52, 0), p + Vector3(.12, -.52, 0)], .012, "wood", TIMBER, 5)  # a perch, vacant
	k.ball(.035, p, "paint", P.BRASS, Vector3.ONE, "", 7)

static func _floor_lamp(k: SetKit, p: Vector3, lit: bool, shade: Color, lean := 0.0) -> void:
	k.at(p)
	var keep := k.xf
	k.xf = keep * Transform3D(SetKit._rot(Vector3(0, 0, lean)), Vector3.ZERO)
	k.lathe([Vector2(.001, 0), Vector2(.20, 0), Vector2(.18, .05), Vector2(.05, .10), Vector2(.026, .16), Vector2(.026, .70), Vector2(.05, .74), Vector2(.026, .78), Vector2(.024, 1.42)], Vector3.ZERO, "paint", P.BRASS, Vector3.ZERO, 10)
	k.lathe([Vector2(.36, 1.34), Vector2(.30, 1.44), Vector2(.17, 1.74), Vector2(.15, 1.74)], Vector3.ZERO, "cloth", shade * (1.5 if lit else 1.0), Vector3.ZERO, 14, "glow" if lit else "")
	k.lathe([Vector2(.372, 1.31), Vector2(.372, 1.36)], Vector3.ZERO, "paint", P.MUSTARD, Vector3.ZERO, 14)
	k.at()

## Framed photos with their faces to the wall. One of them slipped.
static func _frames(k: SetKit, p: Vector3) -> void:
	for q in [[0.0, .92, 1.16, 0.0, 0], [.52, .74, .92, .16, 0], [-.46, .62, .78, .22, 0], [.96, .56, .66, .28, 1]]:
		k.at(p + Vector3(q[0], 0, q[3]))
		var s := Vector2(q[1], q[2])
		k.xf = k.xf * Transform3D(SetKit._rot(Vector3(-13, 0, 2.0 - q[0] * 5.0)), Vector3(0, s.y / 2 + .02, 0))
		for e in [-1, 1]:
			k.box(Vector3(s.x, .08, .06), Vector3(0, e * (s.y / 2 - .04), 0), "wood", TIMBER * (1.25 if q[4] == 0 else 1.6), Vector3.ZERO, .012)
			k.box(Vector3(.08, s.y, .06), Vector3(e * (s.x / 2 - .04), 0, 0), "wood", TIMBER * (1.25 if q[4] == 0 else 1.6), Vector3.ZERO, .012)
		if q[4] == 0:
			k.box(Vector3(s.x - .12, s.y - .12, .02), Vector3(0, 0, -.005), "cardboard", Color(1.20, .98, .76), Vector3.ZERO, .003)
			k.tube([Vector3(-s.x * .40, s.y * .22, .035), Vector3(0, s.y * .32, .05), Vector3(s.x * .40, s.y * .22, .035)], .008, "steel", Color(.9, .9, .9), 4, "flat")
			k.box(Vector3(.20, .10, .01), Vector3(.04, -s.y * .22, .012), "paint", P.CREAM, Vector3(0, 0, 4), .002, "flat")
		else:  # Uncle Somebody, from the moustache down
			k.box(Vector3(s.x - .12, s.y - .12, .02), Vector3(0, 0, -.005), "paint", Color(.62, .66, .52), Vector3.ZERO, .003, "flat")
			k.cut(PackedVector2Array([Vector2(-.17, -.26), Vector2(.17, -.26), Vector2(.15, -.10), Vector2(.05, -.05), Vector2(-.05, -.05), Vector2(-.15, -.10)]), .01, Vector3(0, 0, .012), "paint", P.INKY, Vector3.ZERO, "flat")
			k.cyl(.095, .012, Vector3(0, .05, .012), "paint", Color(1.0, .72, .54), Vector3(90, 0, 0), -1, 10, "flat")
			k.box(Vector3(.16, .035, .01), Vector3(0, .02, .024), "paint", P.INKY, Vector3.ZERO, .003, "flat")
	k.at()

static func _hatch(k: SetKit, p: Vector3) -> void:
	k.floor_(Vector2(1.10, .92), p + Vector3(0, .012, 0), "paint", Color(1.6, 1.10, .50))
	k.box(Vector3(.94, .012, .70), p + Vector3(0, .012, .03), "paint", Color(1.75, 1.25, .62), Vector3.ZERO, .002, "glow")  # the hall light, on downstairs
	for s in [-1, 1]:
		k.box(Vector3(.10, .07, 1.02), p + Vector3(s * .56, .03, 0), "wood", TIMBER * 1.2)
		k.box(Vector3(1.22, .07, .10), p + Vector3(0, .03, s * .47), "wood", TIMBER * 1.2)
		k.box(Vector3(.07, 1.55, .05), p + Vector3(s * .27, .72, -.22), "wood", TIMBER * 1.45, Vector3(-16, 0, 0), .012)
	for i in 4:
		k.box(Vector3(.52, .045, .08), p + Vector3(0, .16 + i * .36, -.06 - i * .103), "wood", TIMBER * 1.45, Vector3(-16, 0, 0), .010)
	k.box(Vector3(1.10, .92, .07), p + Vector3(0, .50, -.62), "planks", Color(1.1, 1.05, 1.0), Vector3(-10, 0, 0))  # the lid, propped
	for y in [.24, .78]:
		k.box(Vector3(1.0, .09, .03), p + Vector3(0, y, -.545 - y * .16), "wood", TIMBER, Vector3(-10, 0, 0), .008)
	k.box(Vector3(.22, .04, .05), p + Vector3(0, .92, -.61), "steel", Color(.62, .60, .64), Vector3(-10, 0, 0), .01)

static func _web(k: SetKit, p: Vector3, r: float, from: float, to: float, tilt := Vector3.ZERO) -> void:
	k.at()
	k.xf = Transform3D(SetKit._rot(tilt), p)
	var c := Color(1.30, 1.22, 1.12)
	var n := 4
	for i in n + 1:
		var a := deg_to_rad(lerpf(from, to, float(i) / n))
		var d := Vector3(cos(a), sin(a), 0)
		k.box(Vector3(r, .010, .004), d * r / 2, "paint", c, Vector3(0, 0, rad_to_deg(a)), .001, "flat")
		if i > 0:
			var b := deg_to_rad(lerpf(from, to, float(i - 1) / n))
			for j in 3:
				var q := r * (.34 + .27 * j)
				var u := Vector3(cos(a), sin(a), 0) * q; var w := Vector3(cos(b), sin(b), 0) * q
				var m := (u + w) / 2 * .90  # it sags between the spokes
				for e in [[u, m], [m, w]]:
					k.box(Vector3(e[0].distance_to(e[1]), .008, .004), (e[0] + e[1]) / 2, "paint", c, Vector3(0, 0, rad_to_deg(atan2(e[1].y - e[0].y, e[1].x - e[0].x))), .001, "flat")
	k.at()

static func _tree_in_a_bag(k: SetKit, p: Vector3) -> void:  # up since January
	k.at(p)
	k.xf = k.xf * Transform3D(SetKit._rot(Vector3(0, 0, 12)), Vector3.ZERO)
	k.cyl(.05, .3, Vector3(0, .12, 0), "wood", TIMBER, Vector3.ZERO, -1, 7)
	for i in 4:
		k.lathe([Vector2(.001, 0), Vector2(.52 - .11 * i, -.03), Vector2(.12 - .02 * i, .50), Vector2(.001, .52)], Vector3(0, .24 + i * .36, 0), "grass", Color(.62, .86, .62), Vector3.ZERO, 10)
	for i in 13:
		var a := i * 2.4
		var y := .30 + i * .10
		k.ball(.05, Vector3(cos(a) * (.50 - y * .24), y, absf(sin(a)) * (.50 - y * .24)), "paint", [P.RED, P.MUSTARD, P.TEAL][i % 3], Vector3.ONE, "", 6)
	k.at()

static func attic(k: SetKit, parent: Node) -> void:
	k.tint = Color(.98, .99, 1.02)
	# floor
	k.floor_(Vector2(W * 2, 14.8), Vector3(0, 0, 1.6), "floorboards", Color(.86, .92, 1.04))
	k.box(Vector3(W * 2, KNEE + .1, .14), Vector3(0, KNEE / 2, EAVE - .08), "planks", Color(.76, .82, .92), Vector3.ZERO, .01)
	k.box(Vector3(W * 2, .16, .22), Vector3(0, KNEE, EAVE + .05), "wood", TIMBER, Vector3.ZERO, .02)
	k.box(Vector3(W * 2, .12, .10), Vector3(0, .06, EAVE + .04), "wood", TIMBER * .8, Vector3.ZERO, .02)
	_roof(k)
	_dormer(k)
	# purlin, posts and braces: the beam everything hangs from
	k.box(Vector3(W * 2, .24, .22), Vector3(0, 3.02, -3.66), "wood", TIMBER * 1.18, Vector3.ZERO, .03)
	k.mark("rafters", Vector3(DORMER, 3.02, -3.66))
	for x in [-15.6, -10.6, -5.9, 3.0, 7.9, 12.8, 17.4]:
		k.box(Vector3(.24, 2.92, .24), Vector3(x, 1.46, -3.68), "wood", TIMBER * 1.10, Vector3.ZERO, .03)
		k.box(Vector3(.36, .12, .36), Vector3(x, .06, -3.68), "wood", TIMBER * .9)
		for s in [-1, 1]:
			k.box(Vector3(.14, 1.04, .14), Vector3(x + s * .36, 2.60, -3.67), "wood", TIMBER * 1.10, Vector3(0, 0, -s * 45), .02)
	# the rug, older than all three cousins
	k.floor_(Vector2(8.6, 4.5), Vector3(-.2, .008, .35), "rug", Color(.72, .58, .56))
	k.floor_(Vector2(7.9, 3.8), Vector3(-.2, .012, .35), "rug", Color(1.15, 1.20, .95))
	k.floor_(Vector2(7.6, 3.5), Vector3(-.2, .016, .35), "rug", Color(.62, .94, 1.0))
	for s in [-1, 1]:
		for i in 23:
			k.box(Vector3(.20, .006, .035), Vector3(-.2 + s * 4.40, .010, -1.72 + i * .19), "paint", Color(1.10, .94, .72), Vector3(0, sin(i * 4.0) * 12, 0), .001, "flat")
	_sunbeam(k)
	_trunk(k, parent, Vector3(DORMER + .10, 0, -4.35), 4)
	k.mark("trunk", Vector3(DORMER + .10, .6, -4.35))
	# boxes
	_box(k, parent, Vector3(.55, 0, -4.70), Vector3(1.02, .72, .74), -5, "TAXES\n1987", 52)
	_box(k, parent, Vector3(1.72, 0, -4.62), Vector3(1.10, .66, .78), 4, "DO NOT", 46)
	k.mark("boxes", Vector3(1.72, .4, -4.62))
	_box(k, parent, Vector3(1.10, .72, -4.72), Vector3(.92, .56, .62), 7, "CORDS??", 34, Color(1.0, .92, .80))
	_box(k, parent, Vector3(-3.30, 0, -4.62), Vector3(1.14, .78, .80), 5, "XMAS", 54, Color(1.15, 1.0, .84), Color(.12, .34, .18))
	_box(k, parent, Vector3(-3.42, .78, -4.70), Vector3(.86, .46, .62), -9, "XMAS\n(BAD)", 38, Color(1.05, .94, .80), Color(.12, .34, .18))
	var last := Vector3(-3.0, .80, -4.24)
	for i in 12:  # lights out of the box and across the floor
		var t := (i + 1) / 12.0
		var q := Vector3(-3.0 + 1.0 * t + .05 * sin(i * 2.0), maxf(.03, .80 - 1.9 * t), -4.20 + .55 * t)
		k.tube([last, q], .010, "grass", Color(.5, .7, .5), 4, "flat")
		k.box(Vector3(.06, .08, .05), q + Vector3(0, .02, .03), "paint", [Color(1.8, .5, .35), Color(1.8, 1.4, .5), Color(.5, 1.5, 1.4)][i % 3], Vector3(0, 0, i * 40), .012, "glow")
		last = q
	# left
	_dress_form(k, Vector3(-4.75, 0, -4.75))
	_sewing(k, Vector3(-7.0, 0, -4.62), 6)
	_hatch(k, Vector3(-8.9, 0, -4.25))
	_tree_in_a_bag(k, Vector3(-10.9, 0, -4.9))
	_box(k, parent, Vector3(-12.1, 0, -4.6), Vector3(1.1, .8, .8), 6)
	_box(k, parent, Vector3(-12.2, .8, -4.65), Vector3(.8, .5, .6), -8)
	P.crate(k, Vector3(-13.6, 0, -4.7), Vector3(.9, .7, .7), 5)
	# right
	_rocker(k, Vector3(4.10, 0, -4.35), -24)
	_floor_lamp(k, Vector3(5.15, 0, -4.85), true, Color(1.10, .72, .34))
	k.box(Vector3(1.75, 3.0, 1.0), Vector3(6.55, 1.5, EAVE + .45), "brick", Color(1.0, .86, .80), Vector3.ZERO, .04)  # the chimney, passing through
	k.box(Vector3(1.90, .14, 1.12), Vector3(6.55, 1.72, EAVE + .45), "brick", Color(.86, .72, .66), Vector3.ZERO, .03)
	_frames(k, Vector3(6.10, 0, -4.42))
	_box(k, parent, Vector3(8.75, 0, -4.7), Vector3(1.0, .7, .74), -6)
	_box(k, parent, Vector3(8.65, .7, -4.7), Vector3(.8, .5, .6), 8)
	P.bookcase(k, Vector3(10.3, 0, -5.2), 1.5, 1.7)
	_floor_lamp(k, Vector3(11.6, 0, -4.7), false, Color(.92, .50, .46), 7)
	P.crate(k, Vector3(13.5, 0, -4.6), Vector3(1.0, .75, .7), -8)
	_box(k, parent, Vector3(15.0, 0, -4.6), Vector3(1.1, .8, .8), 4)
	k.lathe([Vector2(.001, -1.3), Vector2(.19, -1.3), Vector2(.19, 1.3), Vector2(.001, 1.3)], Vector3(-15.0, .20, -4.4), "rug", Color(.58, .70, .52), Vector3(0, 0, 88), 12)
	# up in the beam
	_birdcage(k, Vector3(4.55, 2.74, -3.68))
	k.tube([Vector3(4.55, 2.92, -3.68), Vector3(4.55, 2.74, -3.68)], .010, "steel", Color(.7, .7, .7), 4)
	k.tube([Vector3(1.75, 2.92, -3.60), Vector3(1.75, 2.56, -3.60)], .012, "paint", P.INKY, 4)
	k.cyl(.035, .08, Vector3(1.75, 2.53, -3.60), "paint", P.INKY, Vector3.ZERO, -1, 7)
	k.ball(.085, Vector3(1.75, 2.42, -3.60), "paint", Color(1.95, 1.65, .95), Vector3(1, 1.2, 1), "glow", 9)
	for s in [0, 1]:  # skates, by the laces
		k.tube([Vector3(-4.35 + s * .10, 2.92, -3.54), Vector3(-4.42 + s * .24, 2.56 - s * .08, -3.52)], .008, "paint", P.CREAM, 4)
		k.box(Vector3(.12, .24, .11), Vector3(-4.42 + s * .24, 2.44 - s * .08, -3.52), "leather", Color(1.5, 1.4, 1.3), Vector3.ZERO, .03)
		k.box(Vector3(.26, .10, .11), Vector3(-4.35 + s * .24, 2.35 - s * .08, -3.52), "leather", Color(1.5, 1.4, 1.3), Vector3.ZERO, .03)
		k.box(Vector3(.30, .04, .015), Vector3(-4.34 + s * .24, 2.27 - s * .08, -3.52), "steel", Color(1.1, 1.1, 1.2), Vector3.ZERO, .003)
	for q in [[-7.4, P.LEAF], [-7.0, Color(.72, .52, .60)], [-6.7, P.LEAF]]:  # herbs, theoretically
		k.lathe([Vector2(.001, -.48), Vector2(.07, -.46), Vector2(.13, -.30), Vector2(.03, 0)], Vector3(q[0], 2.88, -3.58), "grass", q[1] * 1.3, Vector3.ZERO, 7)
	_web(k, Vector3(3.14, 2.88, -3.55), .82, -88, -4)
	_web(k, Vector3(-6.04, 2.88, -3.55), .78, 184, 268)
	_web(k, Vector3(7.76, 2.88, -3.55), .70, 184, 268)
	_web(k, Vector3(DORMER + HALF - .12, KNEE + 1.72, EAVE + .02), .72, 184, 268)
	# the floor's own story
	for i in 9:  # who has been up here lately
		k.blot(.085, .17, Vector3(-8.4 + i * .62, .007 + (.018 if i > 5 else 0.0), -2.7 + i * .16 + .16 * (i % 2)), Color(.50, .48, .50), "floorboards", i, .15, 9)
	for q in [[6.6, 1.0, 1.1, .5, 3], [-7.4, 1.6, 1.3, .6, 6], [9.8, -1.4, 1.5, .5, 8], [-10.6, -.8, 1.4, .5, 2]]:
		k.blot(q[2], q[3], Vector3(q[0], .005, q[1]), Color(1.12, 1.14, 1.16), "floorboards", q[4], .4)
	for i in 14:
		var a := i * 2.399
		k.box(Vector3(.20, .004, .14), Vector3(3.6 + cos(a) * .34 * sqrt(i) * 1.6, .028, -2.4 + sin(a) * .22 * sqrt(i)), "paint", P.CREAM * (.86 + .02 * i), Vector3(0, i * 47, 0), .001, "flat")  # 1987 got out
	# two boards up, and what's under every attic
	k.box(Vector3(1.7, .012, .46), Vector3(-5.1, .006, 2.95), "paint", Color(.16, .11, .12), Vector3.ZERO, .002, "flat")
	for i in 7:
		k.blot(.17, .15, Vector3(-5.75 + i * .22, .016, 2.95 + .05 * sin(i * 2.6)), Color(1.15, .62, .68) * (.9 + .12 * (i % 2)), "paint", i + 2, .3, 10)
	k.box(Vector3(1.75, .05, .24), Vector3(-4.9, .05, 3.42), "wood", TIMBER * 1.15, Vector3(0, 7, 0), .012)
	k.box(Vector3(1.2, .05, .24), Vector3(-6.5, .05, 2.45), "wood", TIMBER * 1.05, Vector3(0, -24, 0), .012)
	# the train set, half a loop of it
	var rail := []
	for i in 13:
		var a := lerpf(-.35, PI + .5, i / 12.0)
		rail.append(Vector3(4.7 + cos(a) * 1.35, .02, 3.55 - sin(a) * 1.15))
	for i in 12:
		var a: Vector3 = rail[i]; var b: Vector3 = rail[i + 1]
		var d := b - a
		var yaw := -rad_to_deg(atan2(d.z, d.x))
		k.at((a + b) / 2, yaw)
		for e in [-.16, .16]:
			k.box(Vector3(d.length(), .012, .06), Vector3(-.13, .0, 0), "wood", TIMBER * .7, Vector3(0, 90, 0), .002, "flat") if e < 0 else k.box(Vector3(d.length() * .7, .012, .06), Vector3(.13, .0, 0), "wood", TIMBER * .7, Vector3(0, 90, 0), .002, "flat")
			k.box(Vector3(d.length() + .02, .014, .025), Vector3(0, .012, e * .55), "steel", Color(.9, .9, 1.0), Vector3.ZERO, .002, "flat")
		if i in [5, 6, 7]:
			var c: Color = [P.RED, P.MUSTARD, P.TEAL][i - 5]
			k.box(Vector3(.36, .10, .17), Vector3(0, .09, 0), "paint", c * 1.1, Vector3.ZERO, .012)
			if i == 7:
				k.box(Vector3(.11, .04, .15), Vector3(.10, .155, 0), "paint", P.INKY, Vector3.ZERO, .008)
		k.at()
	for q in [[-1.7, 3.2, 20], [-1.3, 3.45, -14], [-2.15, 3.55, 55], [1.6, 2.95, -30]]:  # snapshots with the heads cut off
		k.box(Vector3(.30, .006, .34), Vector3(q[0], .012, q[1]), "paint", P.CREAM * 1.1, Vector3(0, q[2], 0), .002, "flat")
		k.box(Vector3(.24, .006, .22), Vector3(q[0], .017, q[1]), "paint", Color(.52, .56, .50), Vector3(0, q[2], 0), .002, "flat")
		k.box(Vector3(.10, .006, .15), Vector3(q[0], .022, q[1]), "paint", [P.RED, P.TEAL, P.MUSTARD][absi(int(q[2])) % 3], Vector3(0, q[2], 0), .002, "flat")
