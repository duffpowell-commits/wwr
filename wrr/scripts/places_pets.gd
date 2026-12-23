class_name PlacesPets
## Paws & Claws, aisle 9: kibble by the ton, a wall of bubbling tanks, a cat tower nobody has bought, and the rack
## of two-dollar flea collars the whole fight is about.
## Built with SetKit like scripts/places.gd. Set dressing only: the rules never read any of it.

const P := preload("res://scripts/prop_shapes.gd")
const W := Places.W
const BACK := Places.BACK
const MINT := Color(.62, .84, .74)
const PINE := Color(.16, .40, .36)
const TAN := Color(1.02, .84, .62)

static func light(parent: Node3D, _kind: String) -> void:
	Look.world(parent, Color(.84, .92, .90), Color(.76, .80, .78), .42)
	Look.sun(parent, -60, 20, Color(1, 1, .96), .55)
	Look.lamp(parent, Vector3(-6.9, 1.9, -3.4), Color(.45, .85, 1), 1.0, 4.5)   # off the tanks

static func _bone(k: SetKit, p: Vector3, s := 1.0, col := P.CREAM, rot := Vector3.ZERO) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(SetKit._rot(rot), p)
	k.box(Vector3(.34, .10, .05) * s, Vector3.ZERO, "paint", col, Vector3.ZERO, .02)
	for x in [-1, 1]:
		for y in [-1, 1]:
			k.cyl(.075 * s, .05 * s, Vector3(x * .18, y * .055, 0) * s, "paint", col, Vector3(90, 0, 0), -1, 10)
	k.xf = keep

static func _paw(k: SetKit, p: Vector3, s: float, col: Color) -> void:
	k.cyl(.13 * s, .05, p, "paint", col, Vector3(90, 0, 0), -1, 14)
	for t in [[-.17, .11], [-.06, .20], [.06, .20], [.17, .11]]:
		k.cyl(.052 * s, .05, p + Vector3(t[0], t[1], 0) * s, "paint", col, Vector3(90, 0, 0), -1, 10)

## A sack of kibble lying on its back: a fat pillow with a label and a sewn top.
static func _sack(k: SetKit, p: Vector3, col: Color, yaw := 0.0) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)
	k.box(Vector3(.92, .24, .56), Vector3(0, .12, 0), "paint", col, Vector3.ZERO, .09)
	k.box(Vector3(.08, .10, .54), Vector3(-.47, .12, 0), "paint", P.CREAM, Vector3.ZERO, .02)
	k.box(Vector3(.46, .13, .02), Vector3(.06, .12, .285), "paint", P.CREAM, Vector3.ZERO, .004, "flat")
	_bone(k, Vector3(.06, .12, .30), .55, col.darkened(.25))
	k.xf = keep

## Six tanks on a stand, lit from above, each with its gravel, its weed and somebody going round.
static func _tanks(k: SetKit, p: Vector3) -> void:
	k.box(Vector3(3.3, 2.36, .62), p + Vector3(0, 1.18, -.06), "paint", PINE.darkened(.35))
	for row in 2:
		for i in 3:
			var c := p + Vector3(-1.06 + i * 1.06, .78 + row * .96, .27)
			k.box(Vector3(.94, .72, .04), c, "paint", Color(.34, .78, .92) if (i + row) % 2 else Color(.28, .66, .90), Vector3.ZERO, .004, "glow")
			k.box(Vector3(.94, .10, .05), c + Vector3(0, -.31, .01), "gravel", [Color(1.6, .9, 1.2), Color(1.5, 1.4, .8), Color(.9, 1.5, 1.4)][i], Vector3.ZERO, .004, "flat")
			for s in 3:
				k.box(Vector3(.035, .24 + .08 * ((s + i) % 3), .02), c + Vector3(-.34 + s * .10, -.15, .03), "paint", Color(.22, .58, .34), Vector3(0, 0, -8 + s * 8), .006, "flat")
			for f in 2:
				var at := c + Vector3(.04 + f * .22, .02 + .16 * ((f + i + row) % 2), .035)
				var fc: Color = [P.MUSTARD, P.RED, P.CREAM][(f + i + row) % 3]
				k.ball(.062, at, "paint", fc, Vector3(1.3, .8, .35), "flat", 10)
				k.cut(PackedVector2Array([Vector2(0, 0), Vector2(.09, .06), Vector2(.09, -.06)]), .012, at + Vector3(.06, 0, -.006), "paint", fc.darkened(.12), Vector3.ZERO, "flat")
			k.box(Vector3(1.0, .07, .10), c + Vector3(0, .39, .02), "paint", P.INKY)
	for x in [-1.62, 1.62]:
		k.box(Vector3(.09, 2.44, .70), p + Vector3(x, 1.22, 0), "paint", PINE)
	k.box(Vector3(3.36, .12, .74), p + Vector3(0, 2.44, 0), "paint", PINE)
	k.mark("fish_tanks", p + Vector3(0, 1.3, .3))

## The villain of the piece: a pegboard of two-dollar collars under a price as big as the shelf.
static func _collars(k: SetKit, parent: Node, p: Vector3) -> void:
	k.box(Vector3(2.5, 2.2, .14), p + Vector3(0, 1.22, 0), "paint", Color(.94, .90, .80))
	for x in [-1.27, 1.27]:
		k.box(Vector3(.10, 2.40, .26), p + Vector3(x, 1.20, .02), "paint", P.RED)
	k.box(Vector3(2.64, .16, .56), p + Vector3(0, .10, .10), "paint", P.RED)
	var cols := [Color(.86, .30, .42), P.MUSTARD, Color(.30, .62, .78), Color(.52, .74, .36)]
	for row in 2:
		for i in 6:
			var c := p + Vector3(-.98 + i * .39, 1.18 - row * .60, .16)
			k.tube([c + Vector3(0, .20, -.10), c + Vector3(0, .20, .06)], .014, "steel", Color(1.2, 1.2, 1.2), 6)
			var ring := []
			for a in 11:
				var t := TAU * a / 10.0
				ring.append(c + Vector3(sin(t) * .13, .06 + cos(t) * .16, .03))
			k.tube(ring, .026, "paint", cols[(i + row * 2) % 4], 6)
			k.box(Vector3(.10, .07, .03), c + Vector3(0, -.10, .05), "steel", Color(1.3, 1.3, 1.3), Vector3.ZERO, .01)
	# the price, on a burst
	var star := PackedVector2Array()
	for i in 24:
		star.append(Vector2.from_angle(TAU * i / 24.0) * (.46 if i % 2 else .56))
	k.cut(star, .05, p + Vector3(.72, 2.10, .14), "paint", P.MUSTARD, Vector3(0, 0, 8))
	var price := Look.label(parent, "$2!", p + Vector3(.72, 2.10, .24), 78, P.RED)
	price.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	price.rotation_degrees.z = 8
	price.outline_size = 8
	price.outline_modulate = P.CREAM
	Places.sign_(k, parent, "FLEA COLLARS", p + Vector3(-.36, 1.92, .12), Vector2(1.45, .34), P.RED, P.CREAM, P.MUSTARD)
	k.mark("flea_collars", p + Vector3(0, 1.2, .2))

## Three decks, two scratching posts, one hole, and a mouse on a string.
static func _cat_tower(k: SetKit, p: Vector3) -> void:
	var rug := Color(1.10, .90, .76)
	k.box(Vector3(1.25, .12, .85), p + Vector3(0, .06, 0), "cloth", rug, Vector3.ZERO, .03)
	for q in [[-.38, 1.02, .12], [.40, 1.62, .12], [-.10, 2.12, 1.10]]:
		k.cyl(.085, q[1] - q[2], p + Vector3(q[0], (q[1] + q[2]) / 2, -.08), "cardboard", Color(1.25, 1.10, .85), Vector3.ZERO, -1, 12)
	k.box(Vector3(.72, .50, .60), p + Vector3(.18, .38, -.06), "cloth", rug.darkened(.10), Vector3.ZERO, .05)
	k.cyl(.16, .03, p + Vector3(.18, .38, .25), "paint", P.INKY, Vector3(90, 0, 0), -1, 16, "flat")
	for q in [[-.30, 1.06, .80], [.34, 1.66, .74], [-.10, 2.16, .62]]:
		k.box(Vector3(q[2], .10, .62), p + Vector3(q[0], q[1], -.06), "cloth", rug, Vector3.ZERO, .04)
	k.tube([p + Vector3(.62, 1.62, .18), p + Vector3(.62, 1.26, .20)], .008, "paint", P.INKY, 5)
	k.ball(.06, p + Vector3(.62, 1.22, .20), "cloth", Color(.62, .60, .66), Vector3(1, .8, 1.3), "", 8)

static func _dog_house(k: SetKit, p: Vector3, yaw := 0.0) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)
	k.cut(PackedVector2Array([Vector2(-.52, 0), Vector2(.52, 0), Vector2(.52, .66), Vector2(0, 1.08), Vector2(-.52, .66)]), .95, Vector3(0, 0, -.48), "planks", Color(1.25, .62, .48))
	var hole := PackedVector2Array([Vector2(-.22, 0), Vector2(.22, 0)])
	for i in 9:
		hole.append(Vector2.from_angle(PI * i / 8.0) * .22 + Vector2(0, .36))
	k.cut(hole, .02, Vector3(0, .05, .48), "paint", P.INKY, Vector3.ZERO, "flat")
	for s in [-1, 1]:
		k.box(Vector3(.78, .07, 1.12), Vector3(s * .30, .90, 0), "planks", PINE * 1.5, Vector3(0, 0, -s * 39), .015)
	_bone(k, Vector3(0, .74, .50), .6)
	k.xf = keep

## A wire bin of balls and rubber things that squeak.
static func _toy_bin(k: SetKit, p: Vector3) -> void:
	k.cyl(.42, .72, p + Vector3(0, .36, 0), "steel", Color(.70, .72, .76), Vector3.ZERO, .46, 14)
	for y in [.18, .42, .70]:
		k.cyl(.475, .035, p + Vector3(0, y, 0), "paint", P.RED, Vector3.ZERO, -1, 16)
	for i in 14:
		var a := i * 2.4
		var r := .10 + .27 * fmod(i * .37, 1.0)
		k.ball(.115, p + Vector3(cos(a) * r, .76 + .10 * (1.0 - r / .37) + .02 * (i % 3), sin(a) * r), "paint",
			[Color(.80, .90, .30), P.RED, Color(.32, .62, .86), P.MUSTARD][i % 4], Vector3.ONE, "", 10)

static func pet_store(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(W * 2, 14.2), Vector3(0, 0, 1.9), "lino", Color(.92, 1.0, .95))
	for q in [[-1.9, .9, -24], [-1.2, .35, -30], [-.4, .0, -34], [.3, -.6, -40]]:  # somebody small has been through here
		for t in [[0, 0, .10], [-.12, .11, .045], [-.04, .17, .045], [.05, .17, .045], [.13, .10, .045]]:
			var o := Vector2(t[0], -t[1]).rotated(deg_to_rad(-q[2]))
			k.blot(t[2], t[2], Vector3(q[0] + o.x, .005, q[1] + o.y), Color(.70, .62, .50), "lino", 3, .05, 10)
	k.box(Vector3(W * 2, 7, .5), Vector3(0, 3.5, BACK - .5), "plaster", Color(1.14, 1.12, .98), Vector3.ZERO, .02)
	k.box(Vector3(W * 2, 1.3, .06), Vector3(0, .65, BACK - .22), "paint", MINT)
	k.box(Vector3(W * 2, .16, .10), Vector3(0, 2.90, BACK - .20), "paint", PINE)
	for i in 28:
		if i % 2:
			_paw(k, Vector3(-W + .8 + i * 1.6, 3.18, BACK - .20), .95, Color(.86, .46, .34))
		else:
			_bone(k, Vector3(-W + .8 + i * 1.6, 3.24, BACK - .20), 1.25, P.MUSTARD, Vector3(0, 0, 14))
	for q in [[-14.9, "BIRDS"], [-10.6, "FISH"], [-2.9, "DOGS"], [5.6, "CATS"], [10.0, "OTHER"], [14.4, "OTHER OTHER"]]:
		P.shelving(k, Vector3(q[0], 0, -4.45), 4.0, 2.3, .72, "shelfstock", Color(.96, .94, .86), PINE)
		var l := Look.label(parent, q[1], Vector3(q[0], 2.52, -4.36), 42, P.CREAM)
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.outline_size = 6
	_tanks(k, Vector3(-6.9, 0, -4.40))
	_collars(k, parent, Vector3(1.35, 0, -4.05))
	Places.sign_(k, parent, "PAWS & CLAWS", Vector3(-2.6, 4.15, BACK - .14), Vector2(5.0, .86), PINE, P.CREAM, P.MUSTARD)
	k.mark("paws_and_claws", Vector3(-2.6, 4.15, BACK - .14))
	Places.sign_(k, parent, "AISLE 9", Vector3(4.5, 3.98, BACK - .10), Vector2(1.7, .52), Color(.86, .46, .34), P.CREAM, P.CREAM)
	# a pallet of kibble, stacked by somebody who was paid by the hour
	P.pallet(k, Vector3(-3.3, .06, -3.95))
	for lvl in 3:
		for i in 2:
			_sack(k, Vector3(-3.80 + i * 1.0 + .05 * (lvl % 2), .14 + lvl * .235, -3.90), [Color(.80, .34, .26), Color(.26, .50, .62), P.MUSTARD][(lvl + i) % 3], -3 + 4 * lvl)
	_sack(k, Vector3(-3.25, .845, -3.92), Color(.80, .34, .26), 11)
	_cat_tower(k, Vector3(4.6, 0, -3.95))
	_toy_bin(k, Vector3(6.6, 0, -3.98))
	_dog_house(k, Vector3(8.6, 0, -2.6), -34)
	_dog_house(k, Vector3(-9.0, 0, -2.7), 30)
	for x in [-7.0, -2.0, 3.0, 8.0]:
		k.box(Vector3(1.5, .05, .30), Vector3(x, 5.0, -3.6), "paint", Color(1.55, 1.55, 1.5), Vector3.ZERO, .01, "glow")
