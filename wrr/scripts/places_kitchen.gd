class_name PlacesKitchen
## The Ninth Round's kitchen as a fight sees it: from the line, mid lunch rush. The same brick, tile, ropes, stove,
## fryer and counters as the shift (scripts/rooms.gd, scenes/kitchen.gd), stretched to a fight's width, with the
## dining room looking in through the pass.
## Built with SetKit like scripts/places.gd. Set dressing only: the rules never read any of it.

const P := preload("res://scripts/prop_shapes.gd")
const StudioLook := preload("res://scripts/studio_look.gd")
const W := Places.W
const BACK := Places.BACK
const FACE := BACK + .30      ## the front of the back wall
const STOVE := "res://models/props/wrr/stove.glb"
const FRYER := "res://models/props/wrr/fryer.glb"
const COUNTER := "res://models/props/wrr/counter.glb"
const PASS := Rect2(-3.5, 1.16, 6.0, 1.52)   ## the hole in the wall the plates go through: x, bottom, width, height

static func light(parent: Node3D, _kind: String) -> void:
	Look.world(parent, Color(.16, .11, .12), Color(.80, .76, .78), .52)
	Look.sun(parent, -58, 22, Color(1, .96, .88), .62)
	Look.lamp(parent, Vector3(-.5, 2.9, -3.0), Color(1, .80, .48), 1.5, 7.0)
	Look.lamp(parent, Vector3(5.3, 2.4, -3.1), Color(1, .66, .36), 1.0, 5.0)

static func kitchen_rush(k: SetKit, parent: Node) -> void:
	_shell(k, parent)
	_pass(k, parent)
	_line(k, parent)
	_cold_side(k, parent)
	_ends(k, parent)
	_floor_mess(k)

static func _shell(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(W * 2, 14.2), Vector3(0, 0, 1.9), "tile_check", Color(.94, .92, .92))
	# brick round the pass, so the hole is a real hole
	var l := PASS.position.x
	var r := PASS.end.x
	k.box(Vector3(l + W, 7, .6), Vector3((l - W) / 2, 3.5, BACK), "brick", Color(1.12, 1.0, .96), Vector3.ZERO, .02)
	k.box(Vector3(W - r, 7, .6), Vector3((W + r) / 2, 3.5, BACK), "brick", Color(1.12, 1.0, .96), Vector3.ZERO, .02)
	k.box(Vector3(PASS.size.x, PASS.position.y, .6), Vector3((l + r) / 2, PASS.position.y / 2, BACK), "brick", Color(1.12, 1.0, .96), Vector3.ZERO, .02)
	k.box(Vector3(PASS.size.x, 7 - PASS.end.y, .6), Vector3((l + r) / 2, (7 + PASS.end.y) / 2, BACK), "brick", Color(1.12, 1.0, .96), Vector3.ZERO, .02)
	k.box(Vector3(W * 2, 1.18, .05), Vector3(0, .59, FACE + .02), "tile_white", Color(1.04, 1.03, 1.0), Vector3.ZERO, .004)
	k.box(Vector3(W * 2, .09, .10), Vector3(0, 1.20, FACE + .04), "paint", P.TEAL)
	# the old gym's ropes, still tight, between corner pads
	for i in 3:
		var y := 2.86 + i * .24
		k.tube([Vector3(-W, y, FACE + .16), Vector3(-10.0, y - .02, FACE + .16), Vector3(0, y - .04, FACE + .16), Vector3(10.0, y - .02, FACE + .16), Vector3(W, y, FACE + .16)], .034, "cloth", [Color(1.5, .46, .36), P.CREAM * 1.6, Color(.50, 1.1, 1.1)][i], 6)
	for x in [-10.0, 10.0]:
		k.box(Vector3(.34, 3.75, .34), Vector3(x, 1.88, FACE + .16), "leather", Color(1.5, .46, .36) if x < 0 else Color(.46, .74, 1.3), Vector3.ZERO, .05)
	Places.sign_(k, parent, "THE NINTH ROUND", Vector3(-.5, 3.78, FACE + .24), Vector2(4.6, .70), Color(.42, .11, .10), P.MUSTARD, P.BRASS)
	k.mark("ninth_round", Vector3(-.5, 3.78, FACE + .24))
	for q in [[-8.6, P.MUSTARD, P.RED, 0], [-6.9, P.CREAM, P.INKY, 1], [8.2, P.TEAL, P.CREAM, 2], [12.0, P.CREAM, P.RED, 0], [-12.6, P.TEAL, P.CREAM, 1]]:
		Rooms.framed(k, Vector3(q[0], 4.25, FACE + .06), 0, q[1], q[2], q[3])
	k.lathe([Vector2(.001, 0), Vector2(.17, 0), Vector2(.24, .16), Vector2(.20, .30), Vector2(.05, .36), Vector2(.03, .40), Vector2(.001, .42)], Vector3(2.75, 3.62, FACE + .20), "paint", P.BRASS, Vector3.ZERO, 14)   # the round bell
	# the clock: ten past twelve
	k.cyl(.36, .08, Vector3(-3.75, 3.80, FACE + .08), "paint", P.INKY, Vector3(90, 0, 0), -1, 20)
	k.cyl(.31, .09, Vector3(-3.75, 3.80, FACE + .085), "paint", P.CREAM * 1.1, Vector3(90, 0, 0), -1, 20, "flat")
	k.box(Vector3(.035, .24, .01), Vector3(-3.70, 3.90, FACE + .14), "paint", P.INKY, Vector3(0, 0, -22), .002, "flat")
	k.box(Vector3(.045, .17, .01), Vector3(-3.745, 3.87, FACE + .145), "paint", P.RED, Vector3(0, 0, -4), .002, "flat")

## The pass: heat lamps, a rail of tickets, plates nobody has run, and the whole lunch crowd watching.
static func _pass(k: SetKit, parent: Node) -> void:
	var l := PASS.position.x
	var r := PASS.end.x
	var c := (l + r) / 2
	var y0 := PASS.position.y
	# the dining room behind: warm wall, window, pendant lamps, booths
	k.box(Vector3(9.0, 3.4, .1), Vector3(c, 2.0, BACK - 3.4), "wallpaper", Color(1.55, 1.18, .80), Vector3.ZERO, .004, "glow")
	for s in [-1.0, 1.0]:
		k.box(Vector3(.08, 3.4, 3.2), Vector3(c + s * 4.3, 2.0, BACK - 1.9), "wallpaper", Color(1.2, .92, .66), Vector3.ZERO, .004, "flat")
	k.box(Vector3(9.0, .9, .3), Vector3(c, .75, BACK - 3.1), "leather", Color(1.35, .42, .36), Vector3.ZERO, .05, "flat")
	k.box(Vector3(2.2, .95, .06), Vector3(c + 1.7, 2.55, BACK - 3.3), "paint", Color(1.3, 1.6, 1.75), Vector3.ZERO, .004, "glow")
	k.box(Vector3(2.4, .10, .10), Vector3(c + 1.7, 2.05, BACK - 3.26), "paint", P.CREAM, Vector3.ZERO, .01, "flat")
	for x in [-1.9, .2, 2.2]:
		k.cyl(.20, .16, Vector3(c + x, 2.62, BACK - 2.2), "paint", P.TEAL, Vector3.ZERO, .06, 12, "flat")
		k.ball(.07, Vector3(c + x, 2.53, BACK - 2.2), "paint", Color(1.9, 1.5, .85), Vector3.ONE, "glow", 7)
	# the lunch crowd, up against the glass that isn't there
	for q in [[-2.25, 1.86, Color(.44, .34, .52), 0], [-1.45, 1.98, Color(.62, .34, .28), 0], [-.55, 1.80, Color(.30, .46, .48), 1], [.30, 1.95, Color(.62, .50, .26), 0], [1.20, 1.84, Color(.38, .40, .58), 1], [2.05, 1.96, Color(.50, .32, .36), 0]]:
		_diner(k, Vector3(c + q[0], -.06, BACK - .80 - .22 * absf(sin(q[0] * 5.0))), q[1], q[2], q[3])
	k.mark("customers", Vector3(c - 1.45, 1.75, BACK - .8))
	# the frame and the steel shelf
	for s in [-1.0, 1.0]:
		k.box(Vector3(.14, PASS.size.y + .2, .72), Vector3(c + s * (PASS.size.x / 2 + .02), y0 + PASS.size.y / 2, BACK), "steel", Color(.96, 1.0, 1.05), Vector3.ZERO, .02)
	k.box(Vector3(PASS.size.x + .30, .16, .74), Vector3(c, PASS.end.y + .04, BACK), "steel", Color(.96, 1.0, 1.05), Vector3.ZERO, .02)
	k.box(Vector3(PASS.size.x + .40, .08, 1.06), Vector3(c, y0, BACK + .16), "steel", Color(1.14, 1.17, 1.22), Vector3.ZERO, .02)
	for i in 5:  # heat lamps
		var x := l + .55 + i * (PASS.size.x - 1.1) / 4.0
		k.tube([Vector3(x, PASS.end.y, FACE - .02), Vector3(x, PASS.end.y - .22, FACE - .02)], .014, "paint", P.INKY, 5)
		k.lathe([Vector2(.04, .10), Vector2(.15, -.06), Vector2(.14, -.08)], Vector3(x, PASS.end.y - .30, FACE - .02), "paint", Color(1.05, .42, .30), Vector3.ZERO, 12)
		k.ball(.055, Vector3(x, PASS.end.y - .37, FACE - .02), "paint", Color(2.0, 1.25, .60), Vector3.ONE, "glow", 7)
	# plates up, going cold
	for i in 6:
		var p := Vector3(l + .50 + i * .92, y0 + .04, FACE + .10 + .10 * (i % 2))
		k.lathe([Vector2(.001, 0), Vector2(.17, 0), Vector2(.29, .032), Vector2(.30, .042), Vector2(.18, .018), Vector2(.001, .016)], p, "paint", Color(1.06, 1.05, 1.02), Vector3.ZERO, 14)
		if i == 3:
			continue  # somebody already took this one
		k.cyl(.13, .07, p + Vector3(-.06, .07, 0), "cardboard", Color(1.45, .95, .50), Vector3.ZERO, -1, 11)
		k.cyl(.145, .045, p + Vector3(-.06, .12, 0), "leather", Color(.62, .34, .26), Vector3.ZERO, -1, 11)
		k.cyl(.155, .015, p + Vector3(-.06, .15, 0), "grass", Color(1.5, 1.6, .9), Vector3.ZERO, -1, 9)
		k.ball(.14, p + Vector3(-.06, .18, 0), "cardboard", Color(1.5, .98, .52), Vector3(1, .62, 1), "", 9)
		for j in 4:
			k.box(Vector3(.035, .035, .20), p + Vector3(.13 + .03 * (j % 2), .05 + .025 * j, -.05 + .03 * j), "paint", P.MUSTARD * 1.25, Vector3(8 * j - 10, 35 * j, 0), .004)
	k.lathe([Vector2(.001, 0), Vector2(.10, 0), Vector2(.10, .02), Vector2(.09, .07), Vector2(.03, .11), Vector2(.025, .13), Vector2(.001, .14)], Vector3(r - .30, y0 + .04, FACE + .26), "paint", P.BRASS * 1.1, Vector3.ZERO, 12)
	# the ticket rail: a whole lunch behind
	k.box(Vector3(PASS.size.x + .30, .07, .07), Vector3(c, PASS.end.y + .16, FACE + .14), "steel", Color(1.3, 1.32, 1.38), Vector3.ZERO, .01)
	for i in 15:
		var x := l + .18 + i * .375
		var h := .24 + .09 * absf(sin(i * 2.3))
		k.box(Vector3(.27, h, .012), Vector3(x, PASS.end.y + .14 - h / 2, FACE + .185), "paint", (Color(1.05, .46, .38) if i in [2, 5, 6, 11] else P.CREAM * 1.12), Vector3(3, 0, 5 * sin(i * 4.1)), .003)
		for j in 3:
			k.box(Vector3(.18 - .04 * ((i + j) % 3), .022, .006), Vector3(x, PASS.end.y + .06 - j * .07, FACE + .198), "paint", P.INKY, Vector3(3, 0, 5 * sin(i * 4.1)), .001, "flat")
	k.mark("tickets", Vector3(c - .6, PASS.end.y, FACE + .19))
	# under the pass: two shift counters and the plates between them
	for q in [[-2.35, StudioLook.STATION.values()[0]], [1.35, StudioLook.STATION.values()[1]]]:
		Look.model(parent, COUNTER, Vector3(q[0], 0, -4.28), 0, 1.0, {"@body": q[1]}, 1.6)
	k.box(Vector3(2.4, .07, .62), Vector3(-.50, .88, -4.52), "steel", Color(1.10, 1.13, 1.18), Vector3.ZERO, .02)
	k.box(Vector3(2.3, .05, .56), Vector3(-.50, .34, -4.52), "steel", Color(.96, .99, 1.04), Vector3.ZERO, .012)
	for s in [-1.0, 1.0]:
		k.box(Vector3(.06, .86, .06), Vector3(-.50 + s * 1.12, .43, -4.26), "steel", Color(1.0, 1.03, 1.08), Vector3.ZERO, .008)
	for q in [[-1.2, 7], [-.62, 10], [.05, 5]]:
		for i in q[1]:
			k.cyl(.20, .024, Vector3(q[0] + .008 * sin(i * 3.0), .38 + i * .036, -4.50), "paint", Color(1.06, 1.05, 1.02), Vector3.ZERO, -1, 10)
	for q in [[-1.35, P.RED], [-1.15, P.MUSTARD], [.25, P.CREAM]]:  # squeeze bottles
		k.lathe([Vector2(.001, 0), Vector2(.065, 0), Vector2(.065, .20), Vector2(.03, .24), Vector2(.012, .33), Vector2(.001, .34)], Vector3(q[0], .92, -4.45), "paint", q[1] * 1.1, Vector3.ZERO, 9)
	k.box(Vector3(.46, .04, .32), Vector3(-.40, .94, -4.45), "planks", Color(1.4, 1.15, .85), Vector3(0, 12, 0), .012)
	k.box(Vector3(.34, .10, .012), Vector3(-.38, .99, -4.42), "steel", Color(1.4, 1.42, 1.46), Vector3(70, 20, 0), .003)

## Somebody waiting for lunch: head, hair, shoulders. Lit from behind, so nobody takes them for a foe.
static func _diner(k: SetKit, p: Vector3, h: float, col: Color, hat: int) -> void:
	k.box(Vector3(.56, h * .52, .24), p + Vector3(0, h * .50, 0), "cloth", col, Vector3.ZERO, .10)
	k.ball(.155, p + Vector3(0, h * .92, .02), "plaster", Color(1.30, .92, .72), Vector3(.95, 1.15, 1), "", 9)
	k.ball(.155, p + Vector3(0, h * .96, -.03), "cloth", col.darkened(.45) if hat == 0 else P.RED, Vector3(1, .9, 1), "", 8)
	if hat == 1:
		k.box(Vector3(.20, .025, .16), p + Vector3(0, h * .965, .15), "cloth", P.RED, Vector3(8, 0, 0), .008)
	for s in [-1.0, 1.0]:
		k.box(Vector3(.035, .012, .01), p + Vector3(s * .055, h * .945, .17), "paint", P.INKY, Vector3(0, 0, s * -14), .002, "flat")

## The hot side: hood, grill going, fryer, a stock pot, and flames nobody is watching.
static func _line(k: SetKit, parent: Node) -> void:
	k.cut(PackedVector2Array([Vector2(-2.55, 0), Vector2(2.55, 0), Vector2(1.75, .66), Vector2(-1.75, .66)]), 1.15, Vector3(5.45, 2.40, FACE + .45), "steel", Color(1.0, 1.04, 1.08))
	k.box(Vector3(5.2, .12, 1.22), Vector3(5.45, 2.38, FACE + .45), "steel", Color(.80, .84, .90), Vector3.ZERO, .02)
	k.box(Vector3(1.5, 3.6, .7), Vector3(5.45, 4.8, FACE + .30), "steel", Color(.90, .94, .98), Vector3.ZERO, .02)
	for x in [4.2, 6.7]:
		k.box(Vector3(.9, .04, .30), Vector3(x, 2.33, FACE + .55), "paint", Color(1.8, 1.5, .95), Vector3.ZERO, .004, "glow")
	Look.model(parent, STOVE, Vector3(3.75, 0, -4.18), 0, 1.0, {}, 1.6)
	Look.model(parent, STOVE, Vector3(4.95, 0, -4.18), 0, 1.0, {}, 1.6)
	Look.model(parent, FRYER, Vector3(6.35, 0, -4.18), 0, 1.0, {}, 1.4)
	k.mark("grill", Vector3(3.75, .98, -4.18))
	for q in [[3.52, 0], [3.80, 1], [4.02, 0]]:  # patties, one of them past saving
		k.cyl(.115, .05, Vector3(q[0], 1.02, -4.12 - .16 * q[1]), "leather", Color(.30, .22, .22) if q[1] == 1 else Color(.72, .38, .28), Vector3(0, 0, 0), -1, 11)
	for i in 5:
		_flame(k, Vector3(3.44 + i * .15, 1.03, -4.36), .22 + .16 * absf(sin(i * 2.1)))
	k.lathe([Vector2(.001, 0), Vector2(.30, 0), Vector2(.31, .44), Vector2(.33, .46), Vector2(.28, .46), Vector2(.27, .38), Vector2(.001, .38)], Vector3(4.80, .98, -4.30), "steel", Color(1.12, 1.15, 1.2), Vector3.ZERO, 16)
	k.cyl(.27, .02, Vector3(4.80, 1.36, -4.30), "leather", Color(1.35, .62, .30), Vector3.ZERO, -1, 14, "flat")
	k.tube([Vector3(4.80, 1.36, -4.30), Vector3(5.02, 1.82, -4.18)], .018, "steel", Color(1.3, 1.32, 1.36), 5)
	k.lathe([Vector2(.001, 0), Vector2(.17, 0), Vector2(.22, .05), Vector2(.20, .05), Vector2(.16, .015), Vector2(.001, .015)], Vector3(5.22, .98, -4.02), "steel", Color(.42, .42, .48), Vector3.ZERO, 14)
	k.box(Vector3(.05, .03, .34), Vector3(5.32, 1.02, -3.74), "steel", P.INKY, Vector3(0, 22, 0), .008)
	for i in 6:  # steam and smoke under the hood
		k.ball(.12 + .035 * (i % 3), Vector3(3.62 + .16 * sin(i * 2.0) + (1.2 if i > 2 else 0.0), 1.55 + .22 * (i % 3), -4.35), "plaster", Color(1.25, 1.22, 1.2) if i > 2 else Color(.62, .58, .60), Vector3(1.15, .85, .7), "flat", 8)
	for i in 6:  # tools on the hood's rail
		var x := 3.4 + i * .34
		k.box(Vector3(.028, .30, .02), Vector3(x, 2.16, FACE + 1.02), "steel", P.INKY if i % 2 else Color(1.2, 1.22, 1.26), Vector3.ZERO, .005)
		k.box(Vector3(.10, .13, .015), Vector3(x, 1.97, FACE + 1.02), "steel", Color(1.2, 1.22, 1.26), Vector3.ZERO, .012)
	# the last extinguisher that passed
	k.cyl(.10, .46, Vector3(8.25, 1.55, FACE + .16), "paint", P.RED * 1.1, Vector3.ZERO, -1, 12)
	k.cyl(.045, .12, Vector3(8.25, 1.84, FACE + .16), "paint", P.INKY, Vector3.ZERO, -1, 8)
	k.box(Vector3(.18, .10, .01), Vector3(8.25, 1.58, FACE + .27), "paint", P.CREAM, Vector3.ZERO, .002, "flat")
	_violation(k, parent, Vector3(6.35, 1.62, FACE + .08), -7)

static func _flame(k: SetKit, p: Vector3, h: float) -> void:
	k.lathe([Vector2(.001, 0), Vector2(.055, h * .22), Vector2(.045, h * .48), Vector2(.012, h * .85), Vector2(.001, h)], p, "paint", Color(1.95, .92, .28), Vector3(0, 0, 9 * sin(p.x * 30.0)), 6, "glow")
	k.lathe([Vector2(.001, 0), Vector2(.03, h * .16), Vector2(.02, h * .36), Vector2(.001, h * .55)], p + Vector3(0, 0, .035), "paint", Color(2.0, 1.65, .75), Vector3.ZERO, 5, "glow")

## The inspector has been here a while.
static func _violation(k: SetKit, parent: Node, p: Vector3, tilt: float) -> void:
	k.box(Vector3(.62, .40, .015), p, "paint", P.RED * 1.12, Vector3(0, 0, tilt), .004)
	k.box(Vector3(.54, .20, .012), p + Vector3(0, -.05, .010), "paint", P.CREAM * 1.1, Vector3(0, 0, tilt), .003, "flat")
	var l := Look.label(parent, "VIOLATION", p + Vector3(0, -.05, .03), 15, Color(.62, .14, .12))
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.rotation_degrees.z = tilt
	l.outline_size = 0

## The cold side: fridge, prep with a hood of its own, hanging pans, bins of buns, the hand sink.
static func _cold_side(k: SetKit, parent: Node) -> void:
	Rooms.fridge(k, Vector3(-4.65, 0, FACE + .55))
	_violation(k, parent, Vector3(-4.42, 1.18, FACE + 1.02), 6)
	k.box(Vector3(2.7, .84, .74), Vector3(-6.95, .44, FACE + .55), "steel", Color(.92, .95, 1.0))
	k.box(Vector3(2.8, .07, .82), Vector3(-6.95, .89, FACE + .55), "steel", Color(1.12, 1.15, 1.2))
	for i in 4:
		k.box(Vector3(.58, .58, .03), Vector3(-7.95 + i * .67, .44, FACE + .93), "steel", Color(1.05, 1.08, 1.13), Vector3.ZERO, .015)
		k.box(Vector3(.05, .20, .05), Vector3(-7.75 + i * .67, .50, FACE + .96), "steel", Color(1.4, 1.42, 1.45), Vector3.ZERO, .008)
	k.box(Vector3(.80, .06, .52), Vector3(-7.5, .95, FACE + .58), "planks", Color(1.4, 1.15, .85), Vector3(0, -6, 0), .015)
	for i in 7:
		k.ball(.09, Vector3(-7.75 + (i % 4) * .16, 1.04, FACE + .50 + .14 * (i / 4)), "grass", Color(2.4, .72, .55) if i % 3 else Color(1.5, 1.6, .9), Vector3(1, .85, 1), "", 7)
	k.box(Vector3(.40, .13, .012), Vector3(-7.05, 1.0, FACE + .66), "steel", Color(1.4, 1.42, 1.46), Vector3(64, 30, 0), .004)
	for i in 3:
		P.carton(k, Vector3(-6.35 + (i % 2) * .50, .93 + .32 * (i / 2), FACE + .52), Vector3(.46, .30, .40), 7 - 9 * i)
	k.tube([Vector3(-8.5, 2.22, FACE + .22), Vector3(-5.5, 2.22, FACE + .22)], .022, "steel", Color(1.0, 1.04, 1.1), 6)  # pans on their rail
	for i in 7:
		var x := -8.25 + i * .42
		k.box(Vector3(.035, .26, .03), Vector3(x, 2.07, FACE + .22), "steel", P.INKY, Vector3.ZERO, .006)
		k.cyl(.17 - .02 * (i % 3), .05, Vector3(x, 1.80, FACE + .24), "steel", [Color(.40, .40, .46), Color(1.25, .76, .50), Color(.62, .64, .70)][i % 3], Vector3(90, 0, 0), -1, 13)
	# buns and potatoes by the crate
	for q in [[-9.05, 0, P.MUSTARD], [-9.05, 1, P.RED]]:
		P.milk_crate(k, Vector3(q[0], q[1] * .33, -4.2), q[2], 6 - 14 * q[1])
	for i in 5:
		k.ball(.10, Vector3(-9.22 + (i % 3) * .16, .72, -4.28 + .16 * (i / 3)), "cardboard", Color(1.5, .98, .52), Vector3(1, .7, 1), "", 7)

## Past the first shot: dish pit and dry store, the swinging door out front, the back door.
static func _ends(k: SetKit, parent: Node) -> void:
	Places.steel_rack(k, Vector3(-11.2, 0, -4.45), 3)
	P.barrel(k, Vector3(-13.6, 0, -4.2), Color(.62, .72, .80))
	P.bags(k, Vector3(-14.8, 0, -4.2), 2)
	k.box(Vector3(2.6, .80, .74), Vector3(10.6, .42, FACE + .55), "steel", Color(.92, .95, 1.0))   # the dish pit
	for s in [-1.0, 1.0]:
		k.box(Vector3(1.05, .05, .52), Vector3(10.6 + s * .60, .83, FACE + .55), "steel", Color(.46, .50, .58), Vector3.ZERO, .01, "flat")
		k.box(Vector3(1.22, .10, .06), Vector3(10.6 + s * .62, .86, FACE + .90), "steel", Color(1.12, 1.15, 1.2), Vector3.ZERO, .012)
	k.tube([Vector3(10.6, .86, FACE + .24), Vector3(10.6, 1.62, FACE + .24), Vector3(10.6, 1.74, FACE + .44), Vector3(10.6, 1.42, FACE + .60)], .030, "steel", Color(1.3, 1.32, 1.38), 6)
	for i in 9:
		k.cyl(.20, .026, Vector3(9.75 + .03 * sin(i * 5.0), .92 + i * .045, FACE + .52), "paint", Color(1.02, 1.0, .95), Vector3(5 * sin(i * 3.0), 0, 5 * cos(i * 2.0)), -1, 10)
	for i in 6:
		k.ball(.09 + .03 * (i % 3), Vector3(10.95 + (i % 3) * .17, .90, FACE + .48 + .16 * (i / 3)), "plaster", Color(1.35, 1.4, 1.45), Vector3.ONE, "flat", 7)
	Places.sign_(k, parent, "EMPLOYEES MUST WASH HANDS OF THIS", Vector3(10.6, 2.30, FACE + .06), Vector2(2.9, .36), P.CREAM, Color(.24, .40, .44), P.TEAL, 20).outline_size = 0
	P.door(k, Vector3(13.6, .02, FACE), Vector2(1.10, 2.2), Color(.42, .46, .52), true, true, Color(.32, .30, .33))
	P.barrel(k, Vector3(15.6, 0, -4.2), Color(.62, .72, .80))

## Lunch, on the floor. Flat, so nobody trips over it but the eye.
static func _floor_mess(k: SetKit) -> void:
	k.box(Vector3(5.6, .02, .95), Vector3(-.5, .012, -2.85), "leather", Color(.34, .32, .38), Vector3.ZERO, .004, "flat")   # rubber mat along the pass
	for i in 13:
		k.box(Vector3(.05, .008, .80), Vector3(-3.05 + i * .425, .026, -2.85), "leather", Color(.20, .19, .24), Vector3.ZERO, .002, "flat")
	k.blot(.72, .42, Vector3(2.3, .006, 1.5), Color(.92, .40, .28), "lino", 6, .2)          # somebody's soup
	k.blot(.34, .24, Vector3(-2.7, .006, 2.2), Color(1.5, 1.12, .42), "lino", 9, .2)             # mustard
	k.blot(1.5, .75, Vector3(5.6, .005, -1.6), Color(.80, .84, .98), "steel", 4, .3)            # the ice machine again
	for i in 5:  # a plate in pieces
		var a := i * 1.31
		k.box(Vector3(.17, .014, .13), Vector3(2.75 + cos(a) * .34, .016, 1.15 + sin(a) * .26), "paint", Color(1.08, 1.06, 1.02), Vector3(0, a * 60, 0), .003, "flat")
	for i in 16:  # fries
		k.box(Vector3(.035, .03, .19), Vector3(3.2 + 1.1 * sin(i * 2.7), .018, 1.7 + .75 * cos(i * 4.3)), "paint", P.MUSTARD * 1.3, Vector3(0, i * 47, 0), .003, "flat")
	for q in [[-4.9, 1.9, 24], [.5, 2.9, -18], [1.0, -1.1, 40], [6.3, 2.4, 70]]:  # tickets underfoot
		k.box(Vector3(.24, .006, .42), Vector3(q[0], .010, q[1]), "paint", P.CREAM * 1.1, Vector3(0, q[2], 0), .001, "flat")
		for j in 3:
			k.box(Vector3(.15, .004, .025), Vector3(q[0], .015, q[1]) + Vector3(0, 0, -.10 + j * .09).rotated(Vector3.UP, deg_to_rad(q[2])), "paint", P.INKY, Vector3(0, q[2], 0), .001, "flat")
