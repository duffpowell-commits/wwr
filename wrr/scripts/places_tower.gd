class_name PlacesTower
## The Landlord's tower: the lobby (rich once, rotting politely) and his lawyers' floor (dark wood, green lamps, dusk).
## Built with SetKit like scripts/places.gd. Set dressing only: the rules never read any of it.

const P := preload("res://scripts/prop_shapes.gd")
const W := Places.W
const BACK := Places.BACK
const PLUM := Color(.42, .26, .46)
const MARBLE := Color(1.42, 1.32, 1.16)     ## cream stone (stucco)
const VERDE := Color(.50, .66, .58)         ## green stone (stucco)
const MAHOGANY := Color(1.02, .78, .70)     ## the lawyers' wood
const OXBLOOD := Color(.62, .24, .22)
const BOTTLE := Color(.30, .52, .40)        ## bottle green: lamp shades, rug, sign

static func light(parent: Node3D, kind: String) -> void:
	if kind == "lawoffice":
		Look.world(parent, Color(.26, .16, .22), Color(.80, .68, .74), .50)
		Look.sun(parent, -48, 24, Color(1, .84, .66), .62)
		Look.lamp(parent, Vector3(-3.2, 3.0, -2.6), Color(1, .80, .50), 1.3, 7.5)
		Look.lamp(parent, Vector3(3.2, 3.0, -2.6), Color(1, .80, .50), 1.3, 7.5)
		return
	Look.world(parent, Color(.30, .24, .26), Color(.80, .76, .74), .46)
	Look.sun(parent, -56, 24, Color(1, .95, .86), .58)
	Look.lamp(parent, Vector3(-3.0, 3.5, -2.6), Color(1, .84, .56), 1.1, 7.0)
	Look.lamp(parent, Vector3(3.6, 3.5, -2.6), Color(1, .84, .56), 1.1, 7.0)

# ---------------------------------------------------------------- small helpers
## A flat many-sided sheet through 3D points, facing `face` (light on the floor, inlays, the town's avenues).
static func _sheet(k: SetKit, pts: Array, face: Vector3, surf: String, col: Color, mode := "flat") -> void:
	var v := PackedVector3Array(pts)
	var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	var t: float = SetKit.SURFACES[surf]
	for p in v:
		n.append(face)
		uv.append((Vector2(p.x, p.z) if absf(face.y) > .5 else Vector2(p.x, -p.y)) / t)
	var flip := (v[1] - v[0]).cross(v[2] - v[0]).dot(face) > 0
	for i in range(1, v.size() - 1):
		idx.append_array([0, i + 1, i] if flip else [0, i, i + 1])
	k._add(surf, mode, v, n, uv, idx, Transform3D.IDENTITY, col)

## Lettering painted straight onto something flat.
static func _letters(parent: Node, text: String, p: Vector3, px: int, ink: Color, edge := P.INKY, rot := Vector3.ZERO) -> Label3D:
	var l := Look.label(parent, text, p, px, ink)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.rotation_degrees = rot
	l.outline_size = 6
	l.outline_modulate = edge
	l.line_spacing = -14
	return l

## One palm leaf: a ribbon that arches out and droops, saw-toothed down both sides. Seen from both faces.
static func _frond(k: SetKit, p: Vector3, yaw: float, reach: float, rise: float, droop: float, col: Color) -> void:
	var dir := Vector3(cos(yaw), 0, sin(yaw))
	var side := Vector3(-sin(yaw), 0, cos(yaw))
	var n := 6
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	for face in [1.0, -1.0]:
		var base := v.size()
		for i in n + 1:
			var t := float(i) / n
			var c := p + dir * reach * t + Vector3(0, rise * sin(t * PI * .62) - droop * t * t, 0)
			var w := .17 * sin(minf(1.0, t * 1.25 + .14) * PI * .86) * (1.25 if i % 2 else .72)
			v.append(c - side * w - Vector3(0, w * .55, 0)); v.append(c); v.append(c + side * w - Vector3(0, w * .55, 0))
			for q in 3:
				nn.append(Vector3(0, face, 0) + side * (q - 1) * .5 * face); uv.append(Vector2(t * reach, q * .1))
		for i in n:
			for q in 2:
				var a := base + i * 3 + q
				SetKit._quad(idx, [a, a + 1, a + 4, a + 3], face > 0)
	k._add("grass", "", v, nn, uv, idx, Transform3D.IDENTITY, col)

## A palm that nobody has watered since the building was nice.
static func _palm(k: SetKit, p: Vector3, h := 2.0, seed_ := 1, pot := P.BRASS) -> void:
	k.lathe([Vector2(.001, 0), Vector2(.22, 0), Vector2(.25, .05), Vector2(.21, .10), Vector2(.32, .40), Vector2(.35, .52), Vector2(.31, .54), Vector2(.28, .47), Vector2(.001, .45)], p, "paint", pot, Vector3.ZERO, 14)
	var top := p + Vector3(.10, h * .62, .02)
	k.tube([p + Vector3(0, .44, 0), p + Vector3(-.05, h * .42, 0), top], .055, "planks", Color(1.15, .95, .78), 7)
	for i in 8:
		var a := TAU * i / 8.0 + seed_ * .7
		var dead := (i * 3 + seed_) % 3 != 0
		_frond(k, top, a, .74 + .10 * (i % 3), .34 + .10 * (i % 2), .78 if dead else .34, Color(1.75, .98, .62) if dead else Color(1.05, 1.0, .70))
	for i in 3:  # what has already let go
		_sheet(k, [p + Vector3(.42 + i * .16, .012, .22 - i * .13), p + Vector3(.62 + i * .16, .012, .30 - i * .15), p + Vector3(.74 + i * .16, .012, .24 - i * .11), p + Vector3(.56 + i * .16, .012, .17 - i * .12)], Vector3.UP, "grass", Color(1.7, .95, .6))

static func _envelope(k: SetKit, p: Vector3, rot := Vector3.ZERO, s := 1.0, stamp := true) -> void:
	k.box(Vector3(.26, .16, .012) * s, p, "paint", Color(1.62, 1.55, 1.38), rot, .003)
	if stamp:
		k.box(Vector3(.20, .045, .004) * s, p + SetKit._rot(rot) * Vector3(0, -.01, .009) * s, "paint", P.RED * 1.15, rot, .001, "flat")

## A stack of paper, no two sheets square to each other.
static func _papers(k: SetKit, p: Vector3, n := 5, s := 1.0) -> void:
	for i in n:
		k.box(Vector3(.30 * s, .045, .22 * s), p + Vector3(.02 * sin(i * 2.1 + p.x), .023 + i * .045, .015 * cos(i * 1.7)), "paint", [Color(1.62, 1.55, 1.40), Color(1.45, 1.32, 1.02), Color(1.58, 1.52, 1.42)][i % 3], Vector3(0, 9 * sin(i * 2.7 + p.x * 3), 0), .004)

# ---------------------------------------------------------------- the lobby
static func lobby(k: SetKit, parent: Node) -> void:
	_lobby_floor(k)
	_lobby_wall(k)
	_street_door(k, Vector3(-10.4, 0, BACK))
	_elevator(k, parent, Vector3(-5.9, 0, BACK))
	_front_desk(k, parent, Vector3(.4, 0, 0))
	_portrait(k, parent, Vector3(5.95, 2.56, BACK + .08))
	_rope(k, [Vector3(4.55, 0, -3.95), Vector3(5.95, 0, -3.75), Vector3(7.35, 0, -3.95)])
	_chandelier(k, Vector3(-3.15, 3.25, -3.75), 0)
	_chandelier(k, Vector3(3.65, 3.25, -3.75), 1)
	_palm(k, Vector3(-8.15, 0, -4.15), 2.2, 1)
	_palm(k, Vector3(-3.35, 0, -4.62), 2.0, 2)
	_palm(k, Vector3(3.55, 0, -4.66), 2.0, 4)
	# the poor end: house rules, the radiator with a padlock on it, and the leak you pay for
	Places.sign_(k, parent, "HOUSE RULES", Vector3(9.95, 3.15, BACK + .10), Vector2(1.7, .34), PLUM, P.MUSTARD, P.BRASS)
	k.box(Vector3(1.84, 1.20, .06), Vector3(9.95, 2.32, BACK + .06), "paint", P.BRASS)
	k.box(Vector3(1.70, 1.06, .08), Vector3(9.95, 2.32, BACK + .07), "paint", Color(1.50, 1.42, 1.24), Vector3.ZERO, .01)
	_letters(parent, "NO PETS\nNO HEAT\nNO", Vector3(9.95, 2.32, BACK + .13), 42, Color(.40, .14, .14), Color(.96, .90, .78))
	_radiator(k, Vector3(9.95, 0, BACK + .32))
	_water_feature(k, parent, Vector3(8.35, 0, -3.95))
	_tenant_door(k, parent, Vector3(12.5, 0, BACK))
	_owned(k, Vector3(-13.6, 2.6, BACK + .04))

static func _lobby_floor(k: SetKit) -> void:
	k.floor_(Vector2(W * 2, 14.2), Vector3(0, 0, 1.9), "lino", Color(1.12, 1.02, .90))
	for i in 38:  # black diamonds where the slabs meet
		for j in 11:
			var x := -W + .0 + i
			var z := -5.0 + j
			if j < 10:
				_sheet(k, [Vector3(x - .17, .003, z), Vector3(x, .003, z - .17), Vector3(x + .17, .003, z), Vector3(x, .003, z + .17)], Vector3.UP, "lino", Color(.34, .27, .34) * (.9 + .25 * absf(sin(i * 2.3 + j))))
	k.floor_(Vector2(W * 2, .34), Vector3(0, .004, -4.86), "lino", Color(.36, .30, .36))
	# the runner, door to door, and the branch to the lift nobody can use
	for q in [[Vector2(W * 2, 2.5), Vector3(0, .006, .35)], [Vector2(2.1, 3.9), Vector3(-5.9, .006, -2.85)], [Vector2(2.6, 2.9), Vector3(.4, .006, -2.35)]]:
		var s: Vector2 = q[0]
		var c: Vector3 = q[1]
		k.floor_(s, c, "cloth", PLUM * 1.35)
	for z in [-.78, 1.48]:
		k.floor_(Vector2(W * 2, .09), Vector3(0, .010, z), "cloth", P.BRASS * 1.15)
	for q in [[-5.9, 1.05, -4.8, -.9], [.4, 1.30, -3.8, -.9]]:
		for s in [-1, 1]:
			k.floor_(Vector2(.09, q[3] - q[2]), Vector3(q[0] + s * (q[1] - .12), .010, (q[2] + q[3]) / 2), "cloth", P.BRASS * 1.15)
	for i in 13:  # a tired pattern down the middle
		var x := -18.0 + i * 3.0
		_sheet(k, [Vector3(x - .62, .011, .35), Vector3(x, .011, -.17), Vector3(x + .62, .011, .35), Vector3(x, .011, .87)], Vector3.UP, "cloth", PLUM * .98)
		_sheet(k, [Vector3(x - .34, .013, .35), Vector3(x, .013, .07), Vector3(x + .34, .013, .35), Vector3(x, .013, .63)], Vector3.UP, "cloth", P.BRASS * .95)
	for q in [[-2.2, .7, 1.1, .5, 3], [2.6, .1, .9, .4, 5], [-7.6, .5, 1.0, .45, 9], [8.2, .4, 1.2, .5, 14]]:  # worn to the thread
		k.blot(q[2], q[3], Vector3(q[0], .015, q[1]), Color(.92, .72, .80), "cloth", q[4], .5)
	for q in [[2.2, 2.9, .30, .22, 2], [-3.4, 2.7, .42, .20, 7], [6.4, -2.3, .30, .30, 4]]:  # chipped slabs
		k.blot(q[2], q[3], Vector3(q[0], .005, q[1]), Color(.86, .76, .70), "lino", q[4], .6, 11)
	for q in [[-1.6, -2.9, 20], [-1.05, -3.15, -35], [2.0, -2.7, 64], [2.45, -3.1, 8], [-2.3, -3.2, 110], [1.5, 2.6, -20]]:  # post that fell off the desk
		k.box(Vector3(.28, .012, .18), Vector3(q[0], .022, q[1]), "paint", Color(1.62, 1.55, 1.38), Vector3(0, q[2], 0), .002)
		k.box(Vector3(.20, .004, .05), Vector3(q[0], .031, q[1]), "paint", P.RED * 1.15, Vector3(0, q[2], 0), .001, "flat")

static func _lobby_wall(k: SetKit) -> void:
	k.box(Vector3(W * 2, 3.5, .5), Vector3(0, 2.9, BACK - .25), "wallpaper", Color(1.05, .92, .78), Vector3.ZERO, .01)
	k.box(Vector3(W * 2, 1.05, .58), Vector3(0, .72, BACK - .22), "stucco", MARBLE, Vector3.ZERO, .02)
	k.box(Vector3(W * 2, .24, .70), Vector3(0, .12, BACK - .20), "stucco", VERDE * .8, Vector3.ZERO, .02)
	k.box(Vector3(W * 2, .10, .70), Vector3(0, 1.29, BACK - .20), "paint", P.BRASS * .86)
	var x := -W + 1.1
	while x < W:  # panels let into the stone
		k.box(Vector3(1.36, .56, .03), Vector3(x, .74, BACK + .08), "stucco", VERDE, Vector3.ZERO, .01)
		k.box(Vector3(1.18, .40, .03), Vector3(x, .74, BACK + .095), "stucco", VERDE * 1.16, Vector3.ZERO, .01)
		x += 1.62
	k.box(Vector3(W * 2, .26, .86), Vector3(0, 4.42, BACK - .12), "stucco", MARBLE * .92, Vector3.ZERO, .03)
	k.box(Vector3(W * 2, .10, 1.0), Vector3(0, 4.60, BACK - .08), "paint", P.BRASS * .86)
	k.box(Vector3(W * 2, 1.8, .9), Vector3(0, 5.54, BACK - .12), "stucco", MARBLE * .80, Vector3.ZERO, .02)
	for i in 95:
		if i % 17 != 6 and i % 23 != 9:  # some teeth are missing
			k.box(Vector3(.20, .14, .10), Vector3(-W + .2 + i * .40, 4.26, BACK + .20), "stucco", MARBLE, Vector3.ZERO, .004)
	for q in [[-7.75, 1], [-3.2, 0], [3.5, 2], [8.35, 0], [-12.6, 0], [14.6, 1]]:
		_column(k, Vector3(q[0], 0, BACK + .12), q[1])
	# damp: brown rings creeping down from the ceiling, and a corner of paper that has had enough
	for q in [[8.9, 3.75, .62, .46, 3], [-8.9, 3.85, .5, .34, 6], [2.95, 3.7, .34, .5, 8]]:
		var pts := PackedVector2Array(); var inner := PackedVector2Array()
		for i in 16:
			var a := TAU * i / 16
			var r := 1.0 + .16 * sin(a * 3 + q[4]) + .10 * sin(a * 5)
			pts.append(Vector2(cos(a) * q[2] * r, sin(a) * q[3] * r)); inner.append(pts[-1] * .82)
		k.cut(pts, .006, Vector3(q[0], q[1], BACK + .004), "wallpaper", Color(.74, .50, .34), Vector3.ZERO, "flat")
		k.cut(inner, .006, Vector3(q[0], q[1], BACK + .008), "wallpaper", Color(.94, .74, .54), Vector3.ZERO, "flat")
	k.cut(PackedVector2Array([Vector2(-.26, .5), Vector2(.26, .5), Vector2(.22, -.30), Vector2(.02, -.44), Vector2(-.24, -.36)]), .02, Vector3(-9.0 + .9, 3.62, BACK + .16), "cardboard", Color(1.25, 1.1, .9), Vector3(24, 0, 4))

## Round, fluted, gold on top, and held together with tape where it matters.
static func _column(k: SetKit, p: Vector3, wear := 0) -> void:
	k.box(Vector3(.96, .22, .80), p + Vector3(0, .11, 0), "stucco", VERDE * .8)
	k.lathe([Vector2(.44, .22), Vector2(.46, .30), Vector2(.36, .42), Vector2(.33, .60), Vector2(.29, 3.72), Vector2(.36, 3.80)], p, "stucco", MARBLE * 1.04, Vector3.ZERO, 11)
	for i in 5:
		var a := (i - 2) * .52
		k.box(Vector3(.035, 2.9, .02), p + Vector3(sin(a) * .315, 2.12, cos(a) * .315), "stucco", MARBLE * .62, Vector3(0, rad_to_deg(a), 0), .002, "flat")
	k.lathe([Vector2(.33, 3.70), Vector2(.36, 3.78), Vector2(.34, 3.86), Vector2(.48, 4.12)], p, "paint", P.BRASS, Vector3.ZERO, 14)
	k.box(Vector3(1.04, .16, .84), p + Vector3(0, 4.20, 0), "stucco", MARBLE)
	for s in [-1, 1]:
		k.lathe([Vector2(.001, -.06), Vector2(.13, -.06), Vector2(.15, 0), Vector2(.13, .06), Vector2(.001, .06)], p + Vector3(s * .42, 4.04, .28), "paint", P.BRASS, Vector3(90, 0, 0), 8)
	if wear == 1:  # a crack, taped
		k.cut(PackedVector2Array([Vector2(-.02, .62), Vector2(.05, .30), Vector2(-.05, .02), Vector2(.06, -.30), Vector2(.0, -.66), Vector2(-.03, -.28), Vector2(-.10, .04), Vector2(.01, .30)]), .01, p + Vector3(.05, 2.2, .322), "paint", P.INKY, Vector3.ZERO, "flat")
		for y in [1.95, 2.42]:
			k.box(Vector3(.40, .11, .02), p + Vector3(.04, y, .335), "paint", Color(1.25, 1.25, 1.30), Vector3(0, 0, 9 if y > 2 else -14), .004)
	elif wear == 2:  # a bite out of it, and the bricks it is really made of
		k.cut(PackedVector2Array([Vector2(-.16, .26), Vector2(.13, .30), Vector2(.18, .02), Vector2(.08, -.26), Vector2(-.12, -.20), Vector2(-.19, .04)]), .02, p + Vector3(.02, 1.55, .318), "brick", Color(1.35, 1.2, 1.1), Vector3.ZERO, "flat")
		k.box(Vector3(.16, .10, .12), p + Vector3(.30, .05, .62), "brick", Color(1.3, 1.2, 1.1), Vector3(0, 25, 0))
		k.box(Vector3(.12, .08, .10), p + Vector3(.02, .04, .70), "stucco", MARBLE, Vector3(0, -20, 0))

## A brass revolving door with the last of the daylight in it.
static func _street_door(k: SetKit, p: Vector3) -> void:
	k.box(Vector3(3.5, 3.5, .30), p + Vector3(0, 1.75, .02), "stucco", VERDE)
	k.box(Vector3(2.9, 2.55, .06), p + Vector3(0, 1.32, .16), "paint", Color(1.05, 1.30, 1.42), Vector3.ZERO, .004, "glow")
	for q in [[-.95, .9], [-.45, 1.4], [.35, 1.1], [.9, 1.6]]:  # the street outside, vaguely
		k.box(Vector3(.46, q[1], .02), p + Vector3(q[0], .1 + q[1] / 2, .20), "paint", Color(.62, .80, .96), Vector3.ZERO, .002, "glow")
	var c := p + Vector3(0, 0, .30)
	var r := 1.28
	k.lathe([Vector2(r - .10, 2.52), Vector2(r + .06, 2.52), Vector2(r + .10, 2.62), Vector2(r + .10, 2.98), Vector2(r + .02, 3.08), Vector2(.001, 3.14)], c, "paint", P.BRASS * .92, Vector3.ZERO, 22)
	k.lathe([Vector2(r + .10, 0), Vector2(r + .06, .07), Vector2(.001, .07)], c, "paint", P.BRASS * .7, Vector3.ZERO, 22, "flat")
	for a in [-78.0, -34.0, 34.0, 78.0]:
		var q := c + Vector3(sin(deg_to_rad(a)) * r, 0, cos(deg_to_rad(a)) * r)
		k.cyl(.05, 2.5, q + Vector3(0, 1.30, 0), "paint", P.BRASS, Vector3.ZERO, -1, 8)
	for s in [-1, 1]:  # curved glass either side of the way in
		for i in 3:
			var a := deg_to_rad(s * (41.0 + i * 15.0))
			k.box(Vector3(.33, .22, .02), c + Vector3(sin(a) * r, .20, cos(a) * r), "paint", P.BRASS * .8, Vector3(0, rad_to_deg(a), 0), .004)
			k.box(Vector3(.05, 2.0, .01), c + Vector3(sin(a) * r, 1.42, cos(a) * r), "steel", Color(1.5, 1.7, 1.8), Vector3(0, rad_to_deg(a), 6), .002, "flat")
	for a in [28.0, 118.0]:  # the wings, stopped halfway
		k.box(Vector3(2.35, .16, .05), c + Vector3(0, .24, 0), "paint", P.BRASS, Vector3(0, a, 0), .01)
		k.box(Vector3(2.35, .10, .05), c + Vector3(0, 1.16, 0), "paint", P.BRASS, Vector3(0, a, 0), .01)
		k.box(Vector3(2.35, .12, .05), c + Vector3(0, 2.42, 0), "paint", P.BRASS, Vector3(0, a, 0), .01)
		for s in [-1, 1]:
			k.box(Vector3(.07, 2.3, .05), c + Vector3(cos(deg_to_rad(a)) * 1.15 * s, 1.30, -sin(deg_to_rad(a)) * 1.15 * s), "paint", P.BRASS, Vector3(0, a, 0), .01)
	k.cyl(.06, 2.5, c + Vector3(0, 1.30, 0), "paint", P.BRASS * .9, Vector3.ZERO, -1, 8)
	k.box(Vector3(2.2, .02, .72), Vector3(p.x, .012, -3.35), "gravel", Color(.72, .66, .66), Vector3.ZERO, .004, "flat")  # the mat

## Brass doors, a dial stuck between floors, and the sign that has always been there.
static func _elevator(k: SetKit, parent: Node, p: Vector3) -> void:
	k.box(Vector3(3.0, 3.98, .34), p + Vector3(0, 1.99, .02), "stucco", VERDE * .92, Vector3.ZERO, .03)
	for s in [-1, 1]:
		k.box(Vector3(.20, 2.62, .14), p + Vector3(s * 1.20, 1.31, .22), "paint", P.BRASS)
		k.box(Vector3(.10, 3.7, .10), p + Vector3(s * 1.40, 1.90, .20), "paint", P.BRASS * .7)
	k.box(Vector3(2.60, .20, .16), p + Vector3(0, 2.64, .22), "paint", P.BRASS)
	k.box(Vector3(2.2, 2.52, .04), p + Vector3(0, 1.26, .18), "paint", Color(.10, .08, .10), Vector3.ZERO, .004, "flat")
	for s in [-1, 1]:  # the doors gave up a hand apart
		var c := p + Vector3(s * .60, 1.26, .24)
		k.box(Vector3(.98, 2.46, .06), c, "paint", P.BRASS * .96)
		for i in 4:
			k.box(Vector3(.05, .98, .03), c + Vector3(-.34 + i * .225, .58 - absf(i - 1.5) * .10, .035), "paint", P.BRASS * .58, Vector3.ZERO, .004, "flat")
			k.box(Vector3(.05, .70, .03), c + Vector3(-.34 + i * .225, -.72 + absf(i - 1.5) * .10, .035), "paint", P.BRASS * .58, Vector3.ZERO, .004, "flat")
		k.cut(PackedVector2Array([Vector2(-.40, 0), Vector2(0, .30), Vector2(.40, 0), Vector2(0, -.30)]), .03, c + Vector3(0, -.10, .035), "paint", P.BRASS * 1.18)
		k.cut(PackedVector2Array([Vector2(-.24, 0), Vector2(0, .18), Vector2(.24, 0), Vector2(0, -.18)]), .03, c + Vector3(0, -.10, .048), "stucco", VERDE)
	# the dial
	var d := p + Vector3(0, 2.86, .24)
	var rim := PackedVector2Array(); var face := PackedVector2Array()
	for i in 17:
		var a := PI * i / 16
		rim.append(Vector2(cos(a), sin(a)) * .94); face.append(Vector2(cos(a), sin(a)) * .82 + Vector2(0, .04))
	k.cut(rim, .12, d, "paint", P.BRASS)
	k.cut(face, .12, d + Vector3(0, 0, .02), "paint", Color(1.62, 1.52, 1.30))
	for i in 9:
		var a := PI * (i + .5) / 9
		k.box(Vector3(.035, .16 if i % 2 == 0 else .10, .01), d + Vector3(cos(a) * .68, sin(a) * .68 + .04, .085), "paint", P.INKY, Vector3(0, 0, rad_to_deg(a) - 90), .002, "flat")
	k.box(Vector3(.055, .66, .02), d + Vector3(-.21, .29, .10), "paint", P.RED, Vector3(0, 0, 36), .004)
	k.lathe([Vector2(.10, -.02), Vector2(.10, .02), Vector2(.001, .05)], d + Vector3(0, .05, .10), "paint", P.BRASS, Vector3(90, 0, 0), 10)
	# OUT OF ORDER, on the lid of a box, on string
	k.box(Vector3(1.66, .54, .03), p + Vector3(.02, 1.52, .345), "cardboard", Color(1.65, 1.55, 1.35), Vector3(0, 0, -5), .006)
	_letters(parent, "OUT OF ORDER", p + Vector3(.02, 1.52, .372), 40, P.RED * .92, Color(.98, .92, .78), Vector3(0, 0, -5))
	for s in [-1, 1]:
		k.box(Vector3(.20, .10, .01), p + Vector3(.02 + s * .80, 1.52 - s * .07 + .20, .366), "paint", Color(1.25, 1.25, 1.30), Vector3(0, 0, s * 38), .002)
	k.box(Vector3(.14, .30, .05), p + Vector3(1.74, 1.55, .06), "paint", P.BRASS)
	k.ball(.035, p + Vector3(1.74, 1.60, .10), "paint", Color(1.9, .5, .4), Vector3.ONE, "glow", 7)
	k.mark("elevator", p + Vector3(0, 1.4, .24))

static func _front_desk(k: SetKit, parent: Node, p: Vector3) -> void:
	# the wall of post: every hole a tenant, every envelope red
	var w := 4.5
	var y0 := 1.36
	var y1 := 3.12
	k.box(Vector3(w + .24, y1 - y0 + .20, .10), p + Vector3(0, (y0 + y1) / 2, BACK + .04), "wood", Color(.62, .50, .46))
	var cols := 13
	var rows := 5
	for i in cols + 1:
		k.box(Vector3(.05, y1 - y0, .26), p + Vector3(-w / 2 + w * i / cols, (y0 + y1) / 2, BACK + .18), "wood", Color(1.35, 1.12, .92), Vector3.ZERO, .004)
	for j in rows + 1:
		k.box(Vector3(w + .10, .05, .28), p + Vector3(0, y0 + (y1 - y0) * j / rows, BACK + .18), "wood", Color(1.35, 1.12, .92), Vector3.ZERO, .004)
	for i in cols:
		for j in rows:
			var c := p + Vector3(-w / 2 + w * (i + .5) / cols, y0 + (y1 - y0) * (j + .42) / rows, BACK + .20)
			var h := (i * 7 + j * 11 + i * j) % 9
			if h == 0:
				continue
			_envelope(k, c + Vector3(0, .02, .02), Vector3(0, 0, -24 + h * 6), 1.0)
			if h % 3 == 1:
				_envelope(k, c + Vector3(.02, .03, .07), Vector3(-12, 8, 16 - h * 5), 1.0)
	k.box(Vector3(w + .44, .16, .46), p + Vector3(0, y1 + .12, BACK + .20), "wood", Color(1.15, .92, .80))
	for s in [-1, 1]:
		k.box(Vector3(.20, y1 - y0 + .24, .40), p + Vector3(s * (w / 2 + .12), (y0 + y1) / 2, BACK + .18), "wood", Color(1.15, .92, .80))
	Places.sign_(k, parent, "FINAL NOTICES", p + Vector3(-.75, y0 - .06, BACK + .36), Vector2(1.25, .22), P.BRASS * 1.1, P.INKY, P.BRASS * .6)
	# whose tower it is
	k.box(Vector3(4.9, 1.10, .16), p + Vector3(0, 3.86, BACK + .16), "paint", P.BRASS)
	k.box(Vector3(4.72, .94, .18), p + Vector3(0, 3.86, BACK + .18), "paint", PLUM)
	for s in [-1, 1]:
		k.lathe([Vector2(.001, -.05), Vector2(.20, -.05), Vector2(.23, 0), Vector2(.18, .06), Vector2(.001, .09)], p + Vector3(s * 2.45, 3.86, BACK + .26), "paint", P.BRASS * 1.08, Vector3(90, 0, 0), 12)
	_letters(parent, "THE LANDLORD", p + Vector3(0, 3.98, BACK + .285), 92, P.MUSTARD, Color(.16, .08, .18))
	_letters(parent, "· EST. BEFORE YOU ·", p + Vector3(0, 3.57, BACK + .285), 38, P.CREAM, Color(.16, .08, .18))
	k.mark("landlord_name", p + Vector3(0, 3.86, BACK + .28))
	# the desk
	var d := p + Vector3(0, 0, -4.05)
	k.box(Vector3(4.5, 1.02, .72), d + Vector3(0, .55, 0), "wood", Color(.98, .78, .68))
	k.box(Vector3(4.7, .14, .84), d + Vector3(0, .07, .02), "wood", Color(.62, .48, .44))
	k.box(Vector3(4.9, .10, .98), d + Vector3(0, 1.10, .02), "stucco", VERDE * 1.1)
	k.box(Vector3(4.6, .05, .80), d + Vector3(0, 1.03, .02), "paint", P.BRASS)
	for i in 5:
		var x := -1.78 + i * .89
		k.box(Vector3(.74, .66, .03), d + Vector3(x, .56, .37), "wood", Color(1.30, 1.02, .86), Vector3.ZERO, .012)
		k.box(Vector3(.56, .48, .03), d + Vector3(x, .56, .385), "wood", Color(.86, .66, .58), Vector3.ZERO, .012)
		k.cut(PackedVector2Array([Vector2(-.14, 0), Vector2(0, .14), Vector2(.14, 0), Vector2(0, -.14)]), .03, d + Vector3(x, .56, .405), "paint", P.BRASS)
	k.tube([d + Vector3(-2.2, .24, .52), d + Vector3(2.2, .24, .52)], .035, "paint", P.BRASS, 7)
	# on it: the bell, the ledger, a lamp, and more post
	var t := d + Vector3(0, 1.15, 0)
	k.cyl(.17, .04, t + Vector3(-.35, .02, .22), "wood", Color(.55, .42, .40), Vector3.ZERO, -1, 14)
	k.lathe([Vector2(.15, .05), Vector2(.15, .08), Vector2(.11, .17), Vector2(.03, .21), Vector2(.03, .25), Vector2(.001, .26)], t + Vector3(-.35, 0, .22), "paint", P.BRASS * 1.2, Vector3.ZERO, 14)
	k.box(Vector3(.46, .26, .02), t + Vector3(.18, .14, .24), "cardboard", Color(1.65, 1.55, 1.35), Vector3(-12, -6, 0), .004)
	_letters(parent, "DON'T", t + Vector3(.18, .145, .262), 26, P.RED * .9, Color(.98, .92, .78), Vector3(-12, -6, 0))
	k.box(Vector3(.66, .07, .44), t + Vector3(1.05, .035, .08), "leather", OXBLOOD * 1.1, Vector3(0, -8, 0))
	k.box(Vector3(.60, .03, .40), t + Vector3(1.05, .08, .08), "paint", Color(1.62, 1.55, 1.38), Vector3(0, -8, 0), .004)
	for q in [[-1.75, 0], [1.95, 1]]:  # globe lamps, one of them dead
		k.lathe([Vector2(.001, 0), Vector2(.13, 0), Vector2(.10, .05), Vector2(.03, .10), Vector2(.03, .34), Vector2(.09, .38)], t + Vector3(q[0], 0, -.10), "paint", P.BRASS, Vector3.ZERO, 12)
		k.ball(.17, t + Vector3(q[0], .52, -.10), "paint", Color(1.75, 1.45, .92) if q[1] == 0 else Color(1.05, 1.0, .92), Vector3.ONE, "glow" if q[1] == 0 else "", 14)
	for i in 9:
		_envelope(k, t + Vector3(-1.15 + .05 * sin(i * 2.0), .02 + i * .022, .06), Vector3(-86, 0, 17 * sin(i * 1.9)), 1.25, i == 8)
	k.mark("front_desk", d + Vector3(0, .9, .3))

## Himself, in oils, in his bathrobe, one slipper on the town.
static func _portrait(k: SetKit, parent: Node, p: Vector3) -> void:
	k.box(Vector3(2.66, 3.24, .16), p, "paint", P.BRASS * .92, Vector3.ZERO, .05)
	k.box(Vector3(2.36, 2.94, .20), p, "paint", P.BRASS * .58, Vector3.ZERO, .03)
	k.box(Vector3(2.20, 2.78, .21), p, "paint", Color(.36, .30, .30), Vector3.ZERO, .01)
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			k.ball(.16, p + Vector3(sx * 1.27, sy * 1.55, .06), "paint", P.BRASS * 1.1, Vector3(1.1, 1.1, .6), "", 7)
		for i in 5:
			k.box(Vector3(.12, .20, .06), p + Vector3(sx * 1.26, -1.0 + i * .5, .09), "paint", P.BRASS * 1.12, Vector3.ZERO, .02)
	for i in 4:
		for sy in [-1, 1]:
			k.box(Vector3(.20, .12, .06), p + Vector3(-.75 + i * .5, sy * 1.54, .09), "paint", P.BRASS * 1.12, Vector3.ZERO, .02)
	var q := p + Vector3(0, 0, .112)
	var f := func(o: Array, z: float, col: Color, at := Vector2.ZERO, rot := 0.0) -> void:
		k.cut(PackedVector2Array(o), .006, q + Vector3(at.x, at.y, z), "paint", col, Vector3(0, 0, rot), "flat")
	var round_ := func(rx: float, ry: float, z: float, col: Color, at: Vector2) -> void:
		var o := []
		for i in 18:
			o.append(Vector2(cos(TAU * i / 18) * rx, sin(TAU * i / 18) * ry))
		f.call(o, z, col, at)
	round_.call(.98, 1.05, .002, Color(.62, .50, .40), Vector2(0, .22))  # the glow he had the painter put behind him
	round_.call(.76, .86, .005, Color(.84, .66, .46), Vector2(0, .30))
	for i in 7:  # the town, ankle high
		var h := .22 + .16 * absf(sin(i * 2.1 + 1.0))
		f.call([Vector2(-.14, 0), Vector2(.14, 0), Vector2(.14, h), Vector2(-.14, h)], .010, [Color(.52, .36, .40), Color(.40, .32, .44)][i % 2], Vector2(-.95 + i * .315, -1.38))
		for j in 2:
			f.call([Vector2(-.03, -.03), Vector2(.03, -.03), Vector2(.03, .03), Vector2(-.03, .03)], .014, Color(1.6, 1.25, .6), Vector2(-1.0 + i * .315 + j * .10, -1.38 + h * .66))
	# hair down his back, robe, shawl collar, sash, belly first
	f.call([Vector2(-.34, .30), Vector2(-.26, .54), Vector2(0, .64), Vector2(.26, .54), Vector2(.34, .30), Vector2(.42, -.22), Vector2(-.42, -.22)], .016, Color(1.30, 1.26, 1.22), Vector2(0, .44))
	f.call([Vector2(-.44, .64), Vector2(-.20, .74), Vector2(.20, .74), Vector2(.44, .64), Vector2(.66, .20), Vector2(.60, -.28), Vector2(.70, -1.02), Vector2(-.62, -1.02), Vector2(-.60, -.28), Vector2(-.66, .20)], .022, Color(.94, .20, .18), Vector2(0, -.18))
	f.call([Vector2(-.16, .76), Vector2(.16, .76), Vector2(.05, .02), Vector2(-.05, .02)], .026, Color(1.18, .82, .62), Vector2(0, -.18))
	for s in [-1, 1]:
		f.call([Vector2(s * .16, .78), Vector2(s * .32, .72), Vector2(s * .10, -.04), Vector2(0, -.10), Vector2(0, .02)], .030, P.MUSTARD * 1.1, Vector2(0, -.18))
	f.call([Vector2(-.61, .08), Vector2(.61, .08), Vector2(.60, -.10), Vector2(-.60, -.10)], .034, P.MUSTARD * 1.1, Vector2(0, -.38))
	f.call([Vector2(-.02, 0), Vector2(.14, 0), Vector2(.24, -.42), Vector2(.10, -.44)], .036, P.MUSTARD * .92, Vector2(-.12, -.40))
	f.call([Vector2(-.66, .10), Vector2(-.66, -.02), Vector2(.72, -.02), Vector2(.72, .10)], .030, P.MUSTARD * 1.1, Vector2(-.0, -1.20))
	# arms: fist on the hip, deed in the other hand
	f.call([Vector2(-.36, .56), Vector2(-.50, .60), Vector2(-.92, .06), Vector2(-.58, -.26), Vector2(-.46, -.10), Vector2(-.66, .08)], .040, Color(.80, .16, .15), Vector2(0, -.18))
	f.call([Vector2(.36, .56), Vector2(.52, .58), Vector2(.94, .20), Vector2(.88, .46), Vector2(.70, .56), Vector2(.60, .20)], .040, Color(.80, .16, .15), Vector2(0, -.18))
	round_.call(.11, .11, .046, Color(1.30, .90, .68), Vector2(.86, .32))
	f.call([Vector2(-.13, -.24), Vector2(.13, -.24), Vector2(.13, .24), Vector2(-.13, .24)], .050, Color(1.62, 1.52, 1.26), Vector2(.86, .62), -14)
	for i in 3:
		f.call([Vector2(-.08, -.012), Vector2(.08, -.012), Vector2(.08, .012), Vector2(-.08, .012)], .056, P.INKY, Vector2(.88 - i * .02, .72 - i * .08), -14)
	# head: brow, beard, and a look down
	round_.call(.20, .25, .040, Color(1.30, .90, .68), Vector2(0, .76))
	f.call([Vector2(-.21, .08), Vector2(-.11, -.02), Vector2(.11, -.02), Vector2(.21, .08), Vector2(.17, -.20), Vector2(0, -.40), Vector2(-.17, -.20)], .046, Color(1.42, 1.38, 1.34), Vector2(0, .68))
	f.call([Vector2(-.22, -.04), Vector2(-.20, .14), Vector2(0, .22), Vector2(.20, .14), Vector2(.22, -.04), Vector2(.12, .08), Vector2(-.12, .08)], .046, Color(1.42, 1.38, 1.34), Vector2(0, .88))
	for s in [-1, 1]:
		f.call([Vector2(s * .03, -.02), Vector2(s * .13, .02), Vector2(s * .13, .05), Vector2(s * .03, .015)], .052, P.INKY, Vector2(0, .80))
	k.box(Vector3(1.3, .07, .10), p + Vector3(0, 1.74, .34), "paint", P.BRASS)  # his own little lamp
	k.box(Vector3(1.2, .03, .07), p + Vector3(0, 1.695, .34), "paint", Color(1.9, 1.6, 1.05), Vector3.ZERO, .004, "glow")
	for s in [-1, 1]:
		k.box(Vector3(.04, .04, .34), p + Vector3(s * .4, 1.76, .18), "paint", P.BRASS, Vector3.ZERO, .004)
	Places.sign_(k, parent, "HIMSELF", p + Vector3(0, -1.80, .10), Vector2(.95, .22), P.BRASS * 1.1, P.INKY, P.BRASS * .6)

static func _rope(k: SetKit, posts: Array) -> void:
	for q: Vector3 in posts:
		k.lathe([Vector2(.001, 0), Vector2(.17, 0), Vector2(.16, .04), Vector2(.05, .07), Vector2(.028, .10), Vector2(.028, .84), Vector2(.05, .86)], q, "paint", P.BRASS, Vector3.ZERO, 10)
		k.ball(.075, q + Vector3(0, .93, 0), "paint", P.BRASS * 1.15, Vector3.ONE, "", 10)
	for i in posts.size() - 1:
		var pts := []
		for j in 7:
			var t := j / 6.0
			pts.append((posts[i] as Vector3).lerp(posts[i + 1], t) + Vector3(0, .84 - .30 * sin(t * PI), 0))
		k.tube(pts, .042, "cloth", Color(1.15, .30, .28), 7)

## Brass, eight arms, not all of them still trying.
static func _chandelier(k: SetKit, p: Vector3, sick := 0) -> void:
	var tip := Vector3(0, 0, 7.0 if sick else 0.0)
	var keep := k.xf
	k.tube([p + Vector3(0, .95, 0), p + Vector3(0, 2.4, 0)], .022, "paint", P.BRASS * .7, 5)
	k.xf = keep * Transform3D(SetKit._rot(tip), p + Vector3(0, .95, 0))
	k.lathe([Vector2(.001, -.98), Vector2(.05, -.94), Vector2(.02, -.88), Vector2(.13, -.78), Vector2(.07, -.62), Vector2(.05, -.40), Vector2(.12, -.28), Vector2(.04, -.14), Vector2(.03, .02)], Vector3.ZERO, "paint", P.BRASS, Vector3.ZERO, 10)
	for i in 8:
		var a := TAU * i / 8.0 + .2
		var d := Vector3(cos(a), 0, sin(a))
		if sick and i == 2:  # this one left
			k.tube([Vector3(0, -.62, 0), d * .26 + Vector3(0, -.74, 0)], .022, "paint", P.BRASS, 5)
			continue
		k.tube([Vector3(0, -.62, 0), d * .34 + Vector3(0, -.78, 0), d * .62 + Vector3(0, -.66, 0), d * .68 + Vector3(0, -.52, 0)], .022, "paint", P.BRASS, 4)
		k.lathe([Vector2(.001, -.02), Vector2(.09, 0), Vector2(.08, .02), Vector2(.025, .03), Vector2(.025, .16), Vector2(.001, .16)], d * .68 + Vector3(0, -.50, 0), "paint", P.CREAM * 1.3, Vector3.ZERO, 5)
		if not (sick and i in [5, 7]) and i != 4:
			k.ball(.055, d * .68 + Vector3(0, -.27, 0), "paint", Color(2.0, 1.6, .85), Vector3(.8, 1.5, .8), "glow", 5)
		k.box(Vector3(.045, .10, .045), d * .68 + Vector3(0, -.60, 0), "steel", Color(1.7, 1.9, 2.0), Vector3(0, 45, 0), .001)
		for j in 2:  # beads from the crown to the arms
			k.box(Vector3.ONE * .042, d * (.26 + j * .22) + Vector3(0, -.30 - j * .12, 0), "steel", Color(1.7, 1.9, 2.0), Vector3(35, 45, 0), .001)
	k.xf = keep

static func _radiator(k: SetKit, p: Vector3) -> void:
	for i in 11:
		k.box(Vector3(.12, .72, .20), p + Vector3(-.80 + i * .16, .46, 0), "paint", Color(1.10, 1.06, .98), Vector3.ZERO, .04)
	for y in [.20, .72]:
		k.box(Vector3(1.74, .07, .10), p + Vector3(0, y, 0), "paint", Color(.92, .88, .82))
	k.tube([p + Vector3(.0, .92, .10), p + Vector3(-.60, .58, .14), p + Vector3(.0, .24, .14), p + Vector3(.62, .60, .14), p + Vector3(.0, .92, .10)], .026, "steel", Color(1.0, 1.0, 1.08), 5)  # chained shut
	k.box(Vector3(.20, .18, .08), p + Vector3(.0, .22, .18), "paint", P.MUSTARD)

## The leak, with a price on it.
static func _water_feature(k: SetKit, parent: Node, p: Vector3) -> void:
	k.blot(.95, .46, p + Vector3(.05, .012, .22), Color(.86, 1.02, 1.12), "steel", 5, .35)
	k.lathe([Vector2(.001, 0), Vector2(.18, 0), Vector2(.25, .38), Vector2(.27, .38), Vector2(.27, .42), Vector2(.23, .42), Vector2(.21, .30), Vector2(.001, .30)], p, "steel", Color(1.25, 1.30, 1.36), Vector3.ZERO, 14)
	k.cyl(.215, .02, p + Vector3(0, .34, 0), "steel", Color(.70, 1.15, 1.35), Vector3.ZERO, -1, 14, "flat")
	for i in 5:  # drip, drip
		k.ball(.035, p + Vector3(0, .62 + i * .70, 0), "steel", Color(.85, 1.35, 1.60), Vector3(.8, 1.7, .8), "glow", 6)
	k.cyl(.02, .78, p + Vector3(.78, .39, .0), "paint", P.BRASS, Vector3.ZERO, -1, 7)
	k.cyl(.14, .03, p + Vector3(.78, .02, .0), "paint", P.BRASS, Vector3.ZERO, -1, 10)
	Places.sign_(k, parent, "WATER FEATURE\n+$40 A MONTH", p + Vector3(.78, .98, .02), Vector2(1.12, .42), Color(1.50, 1.42, 1.24), Color(.26, .16, .30), P.BRASS, 21).outline_size = 0

## The door the people who pay for all this use.
static func _tenant_door(k: SetKit, parent: Node, p: Vector3) -> void:
	P.door(k, p + Vector3(0, 0, .06), Vector2(1.05, 2.2), Color(.56, .50, .44), false, false, Color(.80, .74, .66))
	for q in [[1.75, 9], [1.05, -7]]:
		k.box(Vector3(1.5, .20, .05), p + Vector3(0, q[0], .24), "planks", Color(1.5, 1.35, 1.15), Vector3(0, 0, q[1]))
	Places.sign_(k, parent, "TENANTS: USE ALLEY", p + Vector3(0, 2.78, .10), Vector2(2.0, .34), Color(.24, .27, .30), P.CREAM, P.BRASS * .8)

## Little gilt pictures of buildings, each with a red dot: his.
static func _owned(k: SetKit, p: Vector3) -> void:
	for i in 4:
		for j in 2:
			var q := p + Vector3((i - 1.5) * .92 - 1.0, (j - .5) * 1.05, 0)
			k.box(Vector3(.74, .88, .06), q, "paint", P.BRASS)
			k.box(Vector3(.60, .74, .08), q, "paint", Color(1.15, 1.10, .96), Vector3.ZERO, .006)
			var h := .34 + .10 * ((i * 3 + j) % 3)
			k.box(Vector3(.32, h, .02), q + Vector3(0, -.32 + h / 2, .045), "paint", [P.RED, P.TEAL, PLUM, P.MUSTARD][(i + j * 3) % 4] * .9, Vector3.ZERO, .003, "flat")
			k.lathe([Vector2(.07, -.005), Vector2(.07, .005), Vector2(.001, .01)], q + Vector3(.20, .26, .05), "paint", P.RED * 1.2, Vector3(90, 0, 0), 9, "flat")

# ---------------------------------------------------------------- floor 20
static func lawoffice(k: SetKit, parent: Node) -> void:
	_law_floor(k)
	_law_wall(k)
	_town_below(k)
	_windows(k)
	_firm_sign(k, parent)
	_conference(k)
	# books, floor to ceiling, either side
	for i in 4:
		_case(k, Vector3(-11.9 + i * 1.72, 0, BACK + .16), 1.66, i)
	for i in 3:
		_case(k, Vector3(7.25 + i * 1.72, 0, BACK + .16), 1.66, i + 5 if i != 1 else -1)
	Places.sign_(k, parent, "TENANTS' RIGHTS", Vector3(8.97, 3.72, BACK + .42), Vector2(1.42, .26), P.BRASS * 1.1, P.INKY, P.BRASS * .6)
	k.mark("law_books", Vector3(-7.6, 2.2, BACK + .35))
	_ladder(k, Vector3(-9.0, 0, BACK + .40))
	_scales(k, Vector3(5.15, 0, -4.35))
	_rates(k, parent, Vector3(-4.93, 2.62, BACK + .10))
	for q in [[5.15, 3.55, 0], [4.62, 2.75, 1], [5.72, 2.78, 2]]:
		_diploma(k, Vector3(q[0], q[1], BACK + .06), q[2])
	P.plant(k, Vector3(-5.15, 0, -4.55), 1.5, P.BRASS)
	# the paperwork
	_file_boxes(k, parent, Vector3(8.0, 0, -4.05))
	for q in [[-7.5, -4.35, 15], [-7.05, -4.15, 11], [-10.6, -4.2, 13], [10.4, -4.0, 17], [10.85, -4.25, 9]]:
		_papers(k, Vector3(q[0], 0, q[1]), q[2], 1.25)
	_mediation(k, parent, Vector3(13.6, 0, BACK))
	_clock(k, Vector3(-14.6, 0, BACK + .30))

static func _law_floor(k: SetKit) -> void:
	k.floor_(Vector2(W * 2, 14.2), Vector3(0, 0, 1.9), "stageboards", Color(.92, .82, .80))
	var g := BOTTLE * 1.12
	k.floor_(Vector2(16.4, 6.3), Vector3(0, .005, .15), "cloth", P.BRASS * .92)
	k.floor_(Vector2(16.1, 6.0), Vector3(0, .007, .15), "cloth", g * .72)
	k.floor_(Vector2(14.9, 4.9), Vector3(0, .009, .15), "cloth", P.BRASS * .92)
	k.floor_(Vector2(14.75, 4.75), Vector3(0, .011, .15), "cloth", g)
	for i in 21:  # key pattern in the border
		var x := -7.5 + i * .75
		for z in [-2.575, 2.875]:
			_sheet(k, [Vector3(x - .17, .010, z), Vector3(x, .010, z - .17), Vector3(x + .17, .010, z), Vector3(x, .010, z + .17)], Vector3.UP, "cloth", P.BRASS * .92)
	for i in 5:
		var x := -5.6 + i * 2.8
		_sheet(k, [Vector3(x - .92, .013, .15), Vector3(x, .013, -.72), Vector3(x + .92, .013, .15), Vector3(x, .013, 1.02)], Vector3.UP, "cloth", g * .80)
		_sheet(k, [Vector3(x - .30, .014, .15), Vector3(x, .014, -.14), Vector3(x + .30, .014, .15), Vector3(x, .014, .44)], Vector3.UP, "cloth", P.BRASS * .92)
	for i in 3:  # the sunset, lying on the rug in the shape of the windows
		var x := -2.6 + i * 2.6
		for s in [-1, 1]:
			var x0: float = x + s * .50 - .42
			_sheet(k, [Vector3(x0 - .5, .017, -2.6), Vector3(x0 + .34, .017, -2.6), Vector3(x0 - .52, .017, -.35), Vector3(x0 - 1.42, .017, -.35)], Vector3.UP, "cloth", Color(1.05, .86, .44))
	for q in [[3.4, -2.75, 20], [4.0, -2.35, -40], [-3.7, -2.9, 65], [6.2, -2.9, 10], [-1.2, 2.55, -25], [6.6, 1.9, 48]]:
		k.box(Vector3(.21, .006, .29), Vector3(q[0], .024, q[1]), "paint", Color(1.62, 1.55, 1.40), Vector3(0, q[2], 0), .001, "flat")

static func _law_wall(k: SetKit) -> void:
	for s in [-1, 1]:  # solid either side of the windows
		k.box(Vector3(W - 4.0, 4.9, .5), Vector3(s * (4.0 + (W - 4.0) / 2), 2.45, BACK - .25), "wood", MAHOGANY * .80, Vector3.ZERO, .01)
	k.box(Vector3(8.2, .92, .5), Vector3(0, .46, BACK - .25), "wood", MAHOGANY * .80, Vector3.ZERO, .01)
	k.box(Vector3(W * 2, 1.4, .56), Vector3(0, 4.38, BACK - .24), "wood", MAHOGANY * .72, Vector3.ZERO, .01)
	k.box(Vector3(W * 2, .22, .72), Vector3(0, .11, BACK - .20), "wood", MAHOGANY * .60, Vector3.ZERO, .02)
	k.box(Vector3(W * 2, .16, .90), Vector3(0, 4.76, BACK - .16), "wood", MAHOGANY * 1.1, Vector3.ZERO, .03)
	k.box(Vector3(W * 2, .05, .94), Vector3(0, 4.65, BACK - .16), "paint", P.BRASS * .9, Vector3.ZERO, .01)
	k.box(Vector3(W * 2, 1.8, .8), Vector3(0, 5.74, BACK - .16), "plaster", Color(1.0, .86, .78), Vector3.ZERO, .02)
	for q in [[-5.15, 2.0], [5.15, 2.0], [-16.8, 3.0], [16.8, 3.0], [13.6, 2.9], [-13.7, 1.6]]:  # raised panels where the wall shows
		for v in [[.62, .64], [2.52, 2.66]]:
			k.box(Vector3(q[1], v[1], .05), Vector3(q[0], v[0], BACK + .02), "wood", MAHOGANY * 1.16, Vector3.ZERO, .02)
			k.box(Vector3(q[1] - .22, v[1] - .20, .06), Vector3(q[0], v[0], BACK + .03), "wood", MAHOGANY * .86, Vector3.ZERO, .02)
		k.box(Vector3(q[1] + .2, .09, .12), Vector3(q[0], 1.07, BACK + .04), "wood", MAHOGANY * 1.2)
	for i in 4:  # under the windows
		k.box(Vector3(1.70, .50, .05), Vector3(-2.85 + i * 1.9, .52, BACK + .02), "wood", MAHOGANY * 1.14, Vector3.ZERO, .02)

## Twenty floors down: sunset, a low sun, and streets no wider than a finger.
static func _town_below(k: SetKit) -> void:
	var z := BACK - 2.6
	var sky := [Color(1.62, .92, .50), Color(1.50, .74, .46), Color(1.28, .58, .48), Color(1.02, .46, .52), Color(.76, .38, .54), Color(.56, .32, .54), Color(.42, .28, .52)]
	for i in 7:
		k.box(Vector3(11, .36, .1), Vector3(0, 2.36 + i * .34, z), "plaster", sky[i], Vector3.ZERO, .004, "glow")
	var sun := PackedVector2Array()
	for i in 20:
		sun.append(Vector2(cos(TAU * i / 20), sin(TAU * i / 20)) * .62)
	k.cut(sun, .02, Vector3(1.0, 2.42, z + .07), "plaster", Color(1.9, 1.45, .72), Vector3.ZERO, "glow")
	for q in [[-2.6, 3.0, 1.5, .10], [-1.5, 2.86, 1.0, .07], [2.9, 3.22, 1.7, .10], [2.2, 2.78, .9, .06], [.2, 3.42, 1.2, .07]]:  # clouds, side on
		k.box(Vector3(q[2], q[3], .02), Vector3(q[0], q[1], z + .10), "plaster", Color(1.70, 1.05, .74), Vector3.ZERO, .004, "glow")
	k.box(Vector3(11, 2.3, .1), Vector3(0, 1.10, z + .12), "plaster", Color(.40, .26, .40), Vector3.ZERO, .004, "glow")  # the ground, in its own shadow
	for i in 9:  # avenues running to the horizon
		var x := -4.4 + i * 1.1
		_sheet(k, [Vector3(x * .30 + .2 - .012, 2.24, z + .19), Vector3(x * .30 + .2 + .012, 2.24, z + .19), Vector3(x * 1.25 + .05, .2, z + .19), Vector3(x * 1.25 - .05, .2, z + .19)], Vector3(0, 0, 1), "plaster", Color(1.55, .98, .46), "glow")
	for y in [2.06, 1.78, 1.40]:
		k.box(Vector3(11, .018 + (2.2 - y) * .02, .01), Vector3(0, y, z + .19), "plaster", Color(1.35, .82, .44), Vector3.ZERO, .002, "glow")
	var r := RandomNumberGenerator.new()
	r.seed = 20
	for row in 4:  # roofs, smaller the further off
		var s: float = [.17, .25, .38, .58][row]
		var x := -5.2
		while x < 5.2:
			var w := s * r.randf_range(.9, 1.5)
			var h := s * r.randf_range(.7, 1.9)
			var y: float = [2.14, 1.90, 1.52, .98][row]
			var c: Color = [Color(.74, .40, .46), Color(.58, .32, .42), Color(.46, .27, .38), Color(.34, .21, .32)][row] * r.randf_range(.88, 1.12)
			k.box(Vector3(w, h, .06), Vector3(x + w / 2, y + h / 2, z + .24 + row * .10), "plaster", c, Vector3.ZERO, .004, "glow")
			k.box(Vector3(w, s * .13, .06), Vector3(x + w / 2, y + h, z + .25 + row * .10), "plaster", c * 1.55, Vector3.ZERO, .004, "glow")
			if row > 0:
				for j in 3:
					if r.randf() < .62:
						k.box(Vector3(s * .11, s * .15, .01), Vector3(x + w * (.24 + .26 * j), y + h * r.randf_range(.35, .75), z + .29 + row * .10), "plaster", Color(1.8, 1.35, .62), Vector3.ZERO, .002, "glow")
			x += w + s * r.randf_range(.12, .5)

static func _windows(k: SetKit) -> void:
	var y0 := .94
	var y1 := 3.68
	var c := (y0 + y1) / 2
	for x in [-3.9, -1.3, 1.3, 3.9]:
		k.box(Vector3(.34, y1 - y0 + .1, .56), Vector3(x, c, BACK - .20), "wood", MAHOGANY)
		k.box(Vector3(.16, y1 - y0, .06), Vector3(x, c, BACK + .10), "wood", MAHOGANY * 1.3, Vector3.ZERO, .012)
	for i in 3:
		var x := -2.6 + i * 2.6
		k.box(Vector3(.07, y1 - y0, .10), Vector3(x, c, BACK - .14), "paint", P.BRASS * .8, Vector3.ZERO, .01)
		k.box(Vector3(2.3, .07, .10), Vector3(x, 2.92, BACK - .14), "paint", P.BRASS * .8, Vector3.ZERO, .01)
	k.box(Vector3(8.3, .12, .62), Vector3(0, y0, BACK - .12), "wood", MAHOGANY * 1.25)
	k.box(Vector3(8.3, .16, .62), Vector3(0, y1, BACK - .12), "wood", MAHOGANY * 1.1)
	for s in [-1, 1]:  # drapes at the two ends
		for i in 5:
			k.lathe([Vector2(.10, .12), Vector2(.085, 1.5), Vector2(.10, 3.6)], Vector3(s * (4.06 - i * .13), 0, BACK + .20 + .03 * (i % 2)), "cloth", BOTTLE * (1.18 if i % 2 else 1.0), Vector3.ZERO, 8)
		k.box(Vector3(.78, .09, .30), Vector3(s * 3.82, 1.52, BACK + .22), "paint", P.BRASS)
	k.tube([Vector3(-4.35, 3.66, BACK + .24), Vector3(4.35, 3.66, BACK + .24)], .035, "paint", P.BRASS, 7)

static func _firm_sign(k: SetKit, parent: Node) -> void:
	k.box(Vector3(6.9, .92, .12), Vector3(0, 4.16, BACK + .12), "paint", P.BRASS)
	k.box(Vector3(6.74, .78, .14), Vector3(0, 4.16, BACK + .14), "paint", Color(.16, .30, .24))
	_letters(parent, "HUFF, PUFF & EVICT", Vector3(0, 4.25, BACK + .225), 82, P.MUSTARD * 1.05, Color(.05, .12, .09))
	_letters(parent, "ATTORNEYS AT JAW  ·  FLOOR 20", Vector3(0, 3.89, BACK + .225), 30, P.CREAM, Color(.05, .12, .09))
	k.mark("law_sign", Vector3(0, 4.16, BACK + .22))

static func _conference(k: SetKit) -> void:
	var z := -4.12
	k.box(Vector3(7.0, .10, .92), Vector3(0, .80, z), "wood", MAHOGANY * 1.34, Vector3.ZERO, .04)
	k.box(Vector3(6.8, .05, .80), Vector3(0, .73, z), "paint", P.BRASS * .8, Vector3.ZERO, .01)
	k.box(Vector3(6.5, .10, .66), Vector3(0, .66, z), "wood", MAHOGANY * .8)
	for x in [-2.7, 0.0, 2.7]:
		k.lathe([Vector2(.001, 0), Vector2(.30, 0), Vector2(.28, .07), Vector2(.12, .14), Vector2(.09, .24), Vector2(.17, .40), Vector2(.10, .56), Vector2(.20, .64)], Vector3(x, 0, z), "wood", MAHOGANY * .95, Vector3.ZERO, 12)
		k.box(Vector3(1.0, .08, .56), Vector3(x, .04, z), "wood", MAHOGANY * .7)
	for i in 5:
		_chair(k, Vector3(-2.72 + i * 1.36, 0, -4.86), 0.0)
	_chair(k, Vector3(-3.98, 0, -4.05), 74.0)
	_chair(k, Vector3(3.98, 0, -4.05), -74.0)
	var t := .85
	for x in [-2.05, 0.68, 2.72]:
		_banker_lamp(k, Vector3(x, t, z - .05))
	_papers(k, Vector3(-2.9, t, z + .06), 6)
	_papers(k, Vector3(-1.30, t, z + .10), 3)
	_papers(k, Vector3(1.45, t, z - .02), 8)
	_papers(k, Vector3(1.86, t, z + .10), 4)
	_papers(k, Vector3(-.48, t, z + .16), 1, 1.1)
	# a gavel, resting between rounds
	k.cyl(.15, .05, Vector3(-.10, t + .025, z + .16), "wood", MAHOGANY * .9, Vector3.ZERO, -1, 14)
	k.cyl(.085, .26, Vector3(-.10, t + .13, z + .16), "wood", MAHOGANY * 1.6, Vector3(0, 20, 90), -1, 12)
	k.tube([Vector3(-.10, t + .13, z + .16), Vector3(.30, t + .05, z + .30)], .022, "wood", MAHOGANY * 1.6, 6)
	# water, and a stopwatch-sized brass bell: rounds are billed
	k.lathe([Vector2(.001, 0), Vector2(.09, 0), Vector2(.12, .12), Vector2(.07, .24), Vector2(.09, .30)], Vector3(-.95, t, z - .08), "steel", Color(1.35, 1.65, 1.80), Vector3.ZERO, 12)
	k.lathe([Vector2(.10, .03), Vector2(.10, .05), Vector2(.07, .12), Vector2(.02, .15), Vector2(.001, .17)], Vector3(2.25, t, z + .20), "paint", P.BRASS * 1.2, Vector3.ZERO, 12)
	k.mark("conference_table", Vector3(0, .80, z + .3))

static func _chair(k: SetKit, p: Vector3, yaw: float) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)
	var o := PackedVector2Array([Vector2(-.27, 0), Vector2(.27, 0), Vector2(.31, .50), Vector2(.27, .82), Vector2(.14, .92), Vector2(-.14, .92), Vector2(-.27, .82), Vector2(-.31, .50)])
	k.cut(o, .14, Vector3(0, .50, -.20), "leather", OXBLOOD, Vector3(-6, 0, 0))
	for q in [[-.13, .52], [.13, .52], [0, .70], [-.13, .34], [.13, .34]]:  # buttons
		k.box(Vector3(.045, .045, .02), Vector3(q[0], .52 + q[1], -.115 - q[1] * .10), "paint", P.BRASS, Vector3(0, 0, 45), .001)
	k.box(Vector3(.56, .14, .50), Vector3(0, .47, .04), "leather", OXBLOOD * 1.12, Vector3.ZERO, .05)
	for s in [-1, 1]:
		k.box(Vector3(.09, .10, .46), Vector3(s * .30, .70, .04), "leather", OXBLOOD * 1.12, Vector3.ZERO, .035)
		k.box(Vector3(.05, .20, .06), Vector3(s * .30, .57, .18), "wood", MAHOGANY, Vector3.ZERO, .01)
	k.cyl(.04, .34, Vector3(0, .24, 0), "paint", P.BRASS * .7, Vector3.ZERO, -1, 7)
	k.box(Vector3(.56, .06, .07), Vector3(0, .06, 0), "paint", P.BRASS * .7, Vector3(0, 45, 0), .01)
	k.box(Vector3(.56, .06, .07), Vector3(0, .06, 0), "paint", P.BRASS * .7, Vector3(0, -45, 0), .01)
	k.xf = keep

static func _banker_lamp(k: SetKit, p: Vector3) -> void:
	k.box(Vector3(.26, .04, .18), p + Vector3(0, .02, 0), "paint", P.BRASS)
	k.cyl(.02, .36, p + Vector3(0, .20, -.03), "paint", P.BRASS, Vector3.ZERO, -1, 7)
	k.cut(PackedVector2Array([Vector2(-.15, 0), Vector2(.13, 0), Vector2(.09, .10), Vector2(.0, .14), Vector2(-.09, .10)]), .50, p + Vector3(0, .36, .02), "paint", Color(.40, 1.02, .62), Vector3(0, -90, 0))
	k.box(Vector3(.46, .03, .18), p + Vector3(0, .352, .03), "paint", Color(2.0, 1.7, 1.0), Vector3.ZERO, .004, "glow")
	k.blot(.44, .26, p + Vector3(0, .004, .10), Color(1.75, 1.15, .62), "wood", int(absf(p.x) * 7), .04, 16)

## A case of law, 4.5 m of it. kind -1 is the section nobody reads: one thin book.
static func _case(k: SetKit, p: Vector3, w: float, kind: int) -> void:
	var h := 4.52
	k.box(Vector3(w, h, .30), p + Vector3(0, h / 2, 0), "wood", MAHOGANY * .50, Vector3.ZERO, .01)
	for s in [-1, 1]:
		k.box(Vector3(.12, h, .46), p + Vector3(s * w / 2, h / 2, .06), "wood", MAHOGANY * 1.08)
	k.box(Vector3(w + .16, .18, .54), p + Vector3(0, h - .02, .08), "wood", MAHOGANY * 1.2)
	k.box(Vector3(w, .74, .46), p + Vector3(0, .37, .08), "wood", MAHOGANY * .95)
	for s in [-1, 1]:  # cupboards below
		k.box(Vector3(w * .42, .50, .03), p + Vector3(s * w * .23, .42, .32), "wood", MAHOGANY * 1.3, Vector3.ZERO, .014)
		k.box(Vector3.ONE * .05, p + Vector3(s * .07, .46, .35), "paint", P.BRASS, Vector3(0, 0, 45), .001)
	var rows := 6
	var step := (h - .92) / rows
	for j in rows:
		var y := .78 + j * step
		k.box(Vector3(w - .08, .05, .40), p + Vector3(0, y, .08), "wood", MAHOGANY * 1.2, Vector3.ZERO, .006)
		if kind == -1 and j in [1, 2, 3]:
			if j == 2:
				k.box(Vector3(.06, .36, .22), p + Vector3(-.30, y + .20, .14), "leather", P.TEAL * 1.2, Vector3(0, 0, -14), .006)
			continue
		# sets of the same volume, over and over, like real law books
		var x := -w / 2 + .10
		var n := (j * 5 + kind * 3 + 40) % 7
		while x < w / 2 - .12:
			var run: int = 3 + (n * 3 + j) % 5
			var col: Color = [OXBLOOD * 1.1, Color(.82, .62, .38), Color(.34, .50, .42), Color(.88, .76, .56), Color(.34, .36, .52), OXBLOOD * 1.35, Color(.66, .46, .30)][n % 7]
			var bh := .36 + .07 * ((n + j) % 3)
			var len_ := minf(run * .088, w / 2 - .07 - x)
			k.box(Vector3(len_, bh, .22), p + Vector3(x + len_ / 2, y + .025 + bh / 2, .14), "leather", col, Vector3.ZERO, .004)
			for b in int(len_ / .088):  # the gaps between spines, and the gold on them
				if b > 0:
					k.box(Vector3(.012, bh, .004), p + Vector3(x + b * .088, y + .025 + bh / 2, .252), "leather", col * .38, Vector3.ZERO, .001, "flat")
			for g in [.74, .24]:
				k.box(Vector3(len_ - .02, .022, .004), p + Vector3(x + len_ / 2, y + .025 + bh * g, .254), "paint", P.BRASS * 1.1, Vector3.ZERO, .001, "flat")
			x += len_ + (.012 if n % 4 else .11)
			n += 1 + j % 2

static func _ladder(k: SetKit, p: Vector3) -> void:
	k.tube([Vector3(-12.7, 3.92, p.z + .02), Vector3(-6.0, 3.92, p.z + .02)], .03, "paint", P.BRASS, 7)
	for s in [-1, 1]:
		k.tube([p + Vector3(s * .26, .04, .66), p + Vector3(s * .22, 4.02, .06)], .035, "wood", MAHOGANY * 1.8, 6)
		k.lathe([Vector2(.001, -.03), Vector2(.07, -.03), Vector2(.07, .03), Vector2(.001, .03)], p + Vector3(s * .26, .07, .70), "paint", P.BRASS, Vector3(0, 0, 90), 10)
	for i in 9:
		var t := (i + .7) / 9.8
		k.box(Vector3(.50, .045, .11), p + Vector3(0, .04 + 3.98 * t, .66 - .60 * t), "wood", MAHOGANY * 2.0, Vector3.ZERO, .008)

## Justice, weighed. The heavy side is not the house.
static func _scales(k: SetKit, p: Vector3) -> void:
	k.box(Vector3(.96, .12, .72), p + Vector3(0, .06, 0), "wood", MAHOGANY * .8)
	k.box(Vector3(.80, .56, .58), p + Vector3(0, .38, 0), "wood", MAHOGANY * 1.15)
	k.box(Vector3(.94, .09, .70), p + Vector3(0, .70, 0), "wood", MAHOGANY * 1.35)
	var b := p + Vector3(0, .74, 0)
	k.lathe([Vector2(.001, 0), Vector2(.28, 0), Vector2(.26, .06), Vector2(.10, .14), Vector2(.05, .24), Vector2(.09, .40), Vector2(.045, .52), Vector2(.045, 1.62), Vector2(.10, 1.70), Vector2(.05, 1.80), Vector2(.001, 1.88)], b, "paint", P.BRASS * 1.08, Vector3.ZERO, 12)
	var tilt := deg_to_rad(-17.0)
	var hub := b + Vector3(0, 1.62, .06)
	for s in [-1, 1]:
		var e := hub + Vector3(cos(tilt) * .84 * s, sin(tilt) * .84 * s, 0)
		k.tube([hub, hub.lerp(e, .5) + Vector3(0, .05, 0), e], .035, "paint", P.BRASS * 1.08, 7)
		k.ball(.055, e, "paint", P.BRASS * 1.2, Vector3.ONE, "", 8)
		var pan := e + Vector3(0, -.72 if s > 0 else -.70, .02)
		for i in 3:
			var a := TAU * i / 3 + .5
			k.tube([e, pan + Vector3(cos(a) * .27, .03, sin(a) * .20)], .010, "paint", P.BRASS * .8, 4)
		k.lathe([Vector2(.001, -.09), Vector2(.18, -.06), Vector2(.31, .03), Vector2(.29, .04), Vector2(.17, -.03), Vector2(.001, -.05)], pan, "paint", P.BRASS * 1.1, Vector3.ZERO, 16)
		if s > 0:  # three bags of rent
			for q in [[-.11, 0, .15], [.12, .02, .14], [.0, .19, .14]]:
				k.ball(q[2], pan + Vector3(q[0], .09 + q[1], .02), "cloth", Color(1.45, 1.20, .80), Vector3(1, .95, .9), "", 9)
				k.lathe([Vector2(.04, 0), Vector2(.03, .04), Vector2(.07, .10), Vector2(.001, .08)], pan + Vector3(q[0], .20 + q[1], .02), "cloth", Color(1.45, 1.20, .80), Vector3.ZERO, 7)
		else:  # one very small house
			k.box(Vector3(.15, .12, .12), pan + Vector3(0, .02, .0), "paint", P.CREAM * 1.2, Vector3.ZERO, .008)
			k.cut(PackedVector2Array([Vector2(-.11, 0), Vector2(.11, 0), Vector2(0, .10)]), .15, pan + Vector3(0, .08, 0), "paint", P.RED)

static func _rates(k: SetKit, parent: Node, p: Vector3) -> void:
	k.box(Vector3(1.96, 1.96, .08), p, "paint", P.BRASS)
	k.box(Vector3(1.82, 1.82, .10), p, "paint", Color(.20, .19, .22), Vector3.ZERO, .012)
	_letters(parent, "BILLED BY\nTHE PUNCH", p + Vector3(0, .52, .06), 46, P.MUSTARD, Color(.08, .07, .09))
	_letters(parent, "JAB            $200\nHOOK        $450\nSORRY        N/A", p + Vector3(0, -.36, .06), 36, P.CREAM, Color(.08, .07, .09))
	k.box(Vector3(1.5, .025, .01), p + Vector3(0, .13, .055), "paint", P.BRASS, Vector3.ZERO, .002, "flat")

static func _diploma(k: SetKit, p: Vector3, kind: int) -> void:
	var s := Vector2(.98, .72) if kind == 0 else Vector2(.74, .60)
	k.box(Vector3(s.x, s.y, .07), p, "paint", P.BRASS if kind != 1 else Color(.30, .22, .20))
	k.box(Vector3(s.x - .12, s.y - .12, .08), p, "paint", Color(1.60, 1.50, 1.26), Vector3.ZERO, .006)
	k.box(Vector3(s.x * .56, .06, .006), p + Vector3(0, s.y * .22, .043), "paint", P.INKY, Vector3.ZERO, .002, "flat")
	for i in 3:
		k.box(Vector3(s.x * (.60 - .1 * i), .022, .006), p + Vector3(-.03, s.y * (.06 - i * .09), .043), "paint", Color(.62, .55, .50), Vector3.ZERO, .002, "flat")
	k.lathe([Vector2(.075, -.004), Vector2(.075, .006), Vector2(.001, .010)], p + Vector3(s.x * .27, -s.y * .22, .045), "paint", P.RED * 1.15, Vector3(90, 0, 0), 10, "flat")

static func _file_boxes(k: SetKit, parent: Node, p: Vector3) -> void:
	for q in [[0.0, 0.0, 0.0, 4], [.86, 0.0, .05, -6], [.36, .46, -.02, 3], [-.86, 0.0, -.06, -3]]:
		P.carton(k, p + Vector3(q[0], q[1], q[2]), Vector3(.78, .44, .52), q[3], false)
		k.box(Vector3(.82, .10, .56), p + Vector3(q[0], q[1] + .42, q[2]), "cardboard", Color(1.35, 1.25, 1.10), Vector3(0, q[3], 0), .01)
	_letters(parent, "EVICTIONS\nA – C", p + Vector3(.36, .66, .27), 24, P.RED * .85, Color(.98, .84, .62), Vector3(0, 3, 0))
	_papers(k, p + Vector3(.36, .95, 0), 7, 1.1)
	_papers(k, p + Vector3(-.86, .48, -.06), 9, 1.1)

## Where they settle things. The glass has been settled at.
static func _mediation(k: SetKit, parent: Node, p: Vector3) -> void:
	P.door(k, p + Vector3(0, 0, .08), Vector2(1.25, 2.5), MAHOGANY * .9, true, true, Color(.66, .46, .38))
	Places.sign_(k, parent, "MEDIATION", p + Vector3(0, 2.95, .12), Vector2(1.35, .28), Color(.16, .30, .24), P.MUSTARD, P.BRASS)
	for i in 7:
		var a := TAU * i / 7 + .3
		k.box(Vector3(.26, .014, .006), p + Vector3(.10 + cos(a) * .15, 1.82 + sin(a) * .15, .20), "paint", P.INKY, Vector3(0, 0, rad_to_deg(a)), .001, "flat")

static func _clock(k: SetKit, p: Vector3) -> void:
	k.box(Vector3(.74, .50, .46), p + Vector3(0, .25, 0), "wood", MAHOGANY)
	k.box(Vector3(.54, 1.40, .36), p + Vector3(0, 1.20, 0), "wood", MAHOGANY * 1.25)
	k.box(Vector3(.36, 1.10, .02), p + Vector3(0, 1.20, .19), "paint", Color(.16, .13, .15), Vector3.ZERO, .004, "flat")
	k.box(Vector3(.80, .84, .48), p + Vector3(0, 2.30, 0), "wood", MAHOGANY)
	k.lathe([Vector2(.32, -.02), Vector2(.32, .02), Vector2(.001, .03)], p + Vector3(0, 2.30, .25), "paint", Color(1.62, 1.52, 1.30), Vector3(90, 0, 0), 18)
	k.box(Vector3(.03, .24, .01), p + Vector3(.05, 2.39, .285), "paint", P.INKY, Vector3(0, 0, -24), .002, "flat")
	k.box(Vector3(.03, .17, .01), p + Vector3(-.07, 2.32, .285), "paint", P.INKY, Vector3(0, 0, 70), .002, "flat")
	k.tube([p + Vector3(.05, 1.70, .21), p + Vector3(.08, 1.0, .21)], .012, "paint", P.BRASS, 5)
	k.lathe([Vector2(.10, -.01), Vector2(.10, .01), Vector2(.001, .02)], p + Vector3(.08, .96, .22), "paint", P.BRASS * 1.1, Vector3(90, 0, 0), 12)
