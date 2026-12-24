class_name Rooms
## The lived-in rooms (the kitchen, the apartment, Sonny's gym, the photo wall, the college), hand-built on the
## same SetKit as the fight places. Set dressing only: stations, spots and collisions stay where the scenes
## and rules put them.

const P := preload("res://scripts/prop_shapes.gd")
const WALL_RED := Color(.98, .92, .90)

# ---------------------------------------------------------------- The Ninth Round
## 11 x 8.4 m, seen from above: checker floor, tiled wainscot, ring ropes, the hood line, pots, a pass window.
static func kitchen(parent: Node3D) -> void:
	SetKit.forget()
	var k := SetKit.new()
	k.floor_(Vector2(11, 8.4), Vector3.ZERO, "tile_check", Color(.94, .92, .92))
	k.box(Vector3(11, 3.2, .3), Vector3(0, 1.6, -4.25), "brick", Color(1.12, 1.0, .96), Vector3.ZERO, .02)
	for s in [-1, 1]:
		k.box(Vector3(.3, 3.2, 8.4), Vector3(s * 5.45, 1.6, 0), "brick", Color(.98, .88, .85), Vector3.ZERO, .02)
		k.box(Vector3(.06, 1.25, 8.4), Vector3(s * 5.28, .62, 0), "tile_white", Color(1.04, 1.03, 1.0), Vector3.ZERO, .004)
		k.box(Vector3(.10, .09, 8.4), Vector3(s * 5.27, 1.28, 0), "paint", P.TEAL)
	k.box(Vector3(11, 1.25, .06), Vector3(0, .62, -4.08), "tile_white", Color(1.04, 1.03, 1.0), Vector3.ZERO, .004)
	k.box(Vector3(11, .09, .10), Vector3(0, 1.28, -4.07), "paint", P.TEAL)
	# the old gym's ropes, still tight, on corner posts
	for i in 3:
		k.tube([Vector3(-5.0, 1.62 + i * .30, -4.0), Vector3(-1.9, 1.60 + i * .30, -3.98), Vector3(1.9, 1.60 + i * .30, -3.98), Vector3(5.0, 1.62 + i * .30, -4.0)], .035, "cloth", [Color(1.5, .46, .36), P.CREAM * 1.6, Color(.50, 1.1, 1.1)][i], 7)
	for s in [-1, 1]:
		k.box(Vector3(.22, 1.15, .22), Vector3(s * 5.05, 1.90, -3.98), "leather", Color(1.5, .46, .36) if s < 0 else Color(.46, .74, 1.3), Vector3.ZERO, .05)
	Places.sign_(k, parent, "THE NINTH ROUND", Vector3(0, 2.62, -4.0), Vector2(4.2, .62), Color(.42, .11, .10), P.MUSTARD, P.BRASS)
	# back line: prep bar with a hood over it, fridge, shelves of stock, hanging pans
	k.box(Vector3(1.5, .84, .74), Vector3(-4.35, .44, -3.62), "steel", Color(.92, .95, 1.0))
	k.box(Vector3(1.58, .07, .82), Vector3(-4.35, .89, -3.62), "steel", Color(1.12, 1.15, 1.2))
	for s in [-1, 1]:
		k.box(Vector3(.62, .58, .03), Vector3(-4.35 + s * .35, .44, -3.24), "steel", Color(1.05, 1.08, 1.13), Vector3.ZERO, .015)
		k.box(Vector3(.05, .20, .05), Vector3(-4.35 + s * .10, .50, -3.21), "steel", Color(1.4, 1.42, 1.45), Vector3.ZERO, .012)
	k.cut(PackedVector2Array([Vector2(-.95, 0), Vector2(.95, 0), Vector2(.55, .52), Vector2(-.55, .52)]), .80, Vector3(-4.35, 1.95, -3.62), "steel", Color(1.0, 1.04, 1.08))
	k.box(Vector3(1.94, .10, .86), Vector3(-4.35, 1.93, -3.62), "steel", Color(.80, .84, .90))
	k.box(Vector3(.62, .8, .5), Vector3(-4.35, 2.8, -3.7), "steel", Color(.88, .92, .96))
	fridge(k, Vector3(2.75, 0, -3.60))
	for i in 5:  # pans on a rail
		var x := -2.9 + i * .42
		k.tube([Vector3(x, 1.52, -3.96), Vector3(x, 1.40, -3.93)], .012, "steel", P.INKY, 5)
		k.cyl(.15 - .015 * (i % 3), .05, Vector3(x, 1.10 - .0 * i, -3.92), "steel", [Color(.40, .40, .46), Color(1.2, .74, .48), Color(.40, .40, .46)][i % 3], Vector3(90, 0, 0), -1, 14)
		k.box(Vector3(.035, .24, .03), Vector3(x, 1.30, -3.92), "steel", P.INKY, Vector3.ZERO, .006)
	for i in 4:  # framed fighters, and the menu
		framed(k, Vector3(-5.24, 2.2, -2.6 + i * 1.5), 90, [P.MUSTARD, P.CREAM, P.TEAL, P.CREAM][i], [P.RED, P.INKY, P.CREAM, P.RED][i], i)
		framed(k, Vector3(5.24, 2.2, -2.0 + i * 1.5), -90, [P.CREAM, P.TEAL, P.CREAM, P.MUSTARD][i], [P.INKY, P.CREAM, P.RED, P.INKY][i], i + 1)
	k.lathe([Vector2(.001, 0), Vector2(.17, 0), Vector2(.24, .16), Vector2(.20, .30), Vector2(.05, .36), Vector2(.03, .40), Vector2(.001, .42)], Vector3(4.2, 2.62, -4.02), "paint", P.BRASS, Vector3.ZERO, 14)   # the bell
	k.done(parent)

static func fridge(k: SetKit, p: Vector3) -> void:
	k.box(Vector3(1.15, 2.0, .78), p + Vector3(0, 1.0, 0), "steel", Color(1.05, 1.10, 1.16), Vector3.ZERO, .04)
	for s in [-1, 1]:
		k.box(Vector3(.54, 1.72, .05), p + Vector3(s * .28, 1.06, .40), "steel", Color(1.18, 1.22, 1.28), Vector3.ZERO, .02)
		k.box(Vector3(.045, .62, .06), p + Vector3(s * .07, 1.12, .45), "steel", Color(.52, .54, .60), Vector3.ZERO, .012)
	k.box(Vector3(1.0, .12, .03), p + Vector3(0, .10, .40), "paint", P.INKY)
	for q in [[-.36, 1.50, 5, P.MUSTARD], [.34, 1.36, -7, P.CREAM], [.24, 1.66, 4, P.RED]]:
		k.box(Vector3(.16, .19, .008), p + Vector3(q[0], q[1], .43), "cardboard", q[3] * 1.4, Vector3(0, 0, q[2]), .002, "flat")

static func framed(k: SetKit, p: Vector3, yaw: float, bg: Color, fg: Color, kind := 0) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)
	k.box(Vector3(.74, .96, .05), Vector3.ZERO, "wood", Color(.72, .58, .52))
	P.poster(k, Vector3(0, 0, .03), Vector2(.60, .82), bg, fg, 0.0, kind % 3)
	k.xf = keep

## An ingredient bin: a slatted crate in a steel frame, its label board in the ingredient's colour.
static func bin(root: Node3D, col: Color) -> void:
	var k := SetKit.new()
	for x in [-.52, .52]:
		for z in [-.44, .44]:
			k.box(Vector3(.09, .90, .09), Vector3(x, .45, z), "steel", Color(.72, .74, .80))
	for i in 3:
		k.box(Vector3(1.06, .23, .84), Vector3(0, .18 + i * .27, 0), "crate", Color(1.02, .96, .90) * (1.0 - .05 * (i % 2)), Vector3.ZERO, .02)
	k.box(Vector3(.62, .22, .03), Vector3(0, .45, .45), "paint", col, Vector3.ZERO, .012)
	k.box(Vector3(1.16, .06, 1.0), Vector3(0, .87, 0), "steel", Color(.92, .95, 1.0))
	k.box(Vector3(.92, .02, .76), Vector3(0, .895, 0), "steel", Color(.42, .44, .52), Vector3.ZERO, .004, "flat")
	k.done(root, 1.3)

## A counter's back and sides in its station's colour: with the drawers turned to the cook, these are what we see.
static func counter_panels(root: Node3D, col: Color) -> void:
	var k := SetKit.new()
	k.box(Vector3(.84, .56, .03), Vector3(0, .44, -.47), "paint", col, Vector3.ZERO, .012)
	for s in [-1, 1]:
		k.box(Vector3(.03, .56, .74), Vector3(s * .47, .44, 0), "paint", col, Vector3.ZERO, .012)
	k.done(root, 1.3)

static func trash(root: Node3D) -> void:
	var k := SetKit.new()
	k.lathe([Vector2(.001, 0), Vector2(.36, 0), Vector2(.38, .05), Vector2(.46, .86), Vector2(.50, .86), Vector2(.50, .93), Vector2(.43, .93), Vector2(.40, .62), Vector2(.001, .62)], Vector3.ZERO, "paint", Color(.52, .74, .60), Vector3.ZERO, 18)
	k.lathe([Vector2(.445, .74), Vector2(.52, .90), Vector2(.50, .97), Vector2(.42, .95)], Vector3.ZERO, "leather", Color(.36, .35, .42), Vector3.ZERO, 18)
	k.ball(.20, Vector3(-.10, .74, .06), "cardboard", Color(1.3, 1.25, 1.15), Vector3(1.1, .7, 1), "", 8)
	k.ball(.16, Vector3(.16, .74, -.08), "grass", Color(1.2, 1.1, .8), Vector3(1.1, .7, 1), "", 8)
	k.box(Vector3(.20, .05, .05), Vector3(.05, .80, .16), "cardboard", Color(1.5, 1.4, 1.2), Vector3(12, 30, 20), .006)
	for s in [-1, 1]:
		k.box(Vector3(.08, .06, .20), Vector3(s * .49, .70, 0), "paint", Color(.38, .56, .46))
	k.done(root, 1.3)

## The pass: a warm lamp's worth of steel, a ticket spike and the bell.
static func pass_top(root: Node3D, h: float) -> void:
	var k := SetKit.new()
	k.box(Vector3(1.04, .05, .94), Vector3(0, h + .03, 0), "steel", Color(1.02, 1.05, 1.1))
	k.lathe([Vector2(.001, 0), Vector2(.10, 0), Vector2(.10, .02), Vector2(.09, .07), Vector2(.03, .11), Vector2(.025, .13), Vector2(.001, .14)], Vector3(.36, h + .06, .26), "paint", P.BRASS * 1.1, Vector3.ZERO, 14)
	k.lathe([Vector2(.001, 0), Vector2(.06, 0), Vector2(.05, .015), Vector2(.006, .02), Vector2(.004, .17), Vector2(.001, .18)], Vector3(-.38, h + .06, -.28), "steel", Color(.6, .6, .66), Vector3.ZERO, 10)
	for i in 3:
		k.box(Vector3(.13, .004, .17), Vector3(-.38, h + .085 + i * .012, -.28), "cardboard", P.CREAM * 1.6, Vector3(0, 14 * i - 10, 0), .001, "flat")
	k.done(root, 1.3)

# ---------------------------------------------------------------- Sonny's gym
static func gym(parent: Node3D) -> void:
	SetKit.forget()
	var k := SetKit.new()
	k.floor_(Vector2(16, 11), Vector3(0, 0, 0), "floorboards", Color(.92, .80, .74))
	k.box(Vector3(16, 6, .4), Vector3(0, 3, -3.7), "brick", Color(1.12, 1.0, .96), Vector3.ZERO, .02)
	k.box(Vector3(16, 1.2, .08), Vector3(0, .60, -3.48), "planks", Color(1.0, .86, .78))
	k.box(Vector3(16, .10, .14), Vector3(0, 1.22, -3.46), "wood", Color(1.05, .85, .72))
	Places.sign_(k, parent, "THE NINTH ROUND", Vector3(-.2, 3.55, -3.42), Vector2(3.9, .56), Color(.42, .11, .10), P.MUSTARD, P.BRASS)
	Places.sign_(k, parent, "EST. BY A GUY WHO LOST THE EIGHTH", Vector3(-.2, 3.05, -3.42), Vector2(3.5, .28), P.CREAM, Color(.42, .11, .10), Color(.42, .11, .10))
	var i := 0
	for x in [-6.4, -5.1, -3.8, -2.9, 2.6, 3.5]:
		P.poster(k, Vector3(x, 2.25 + .12 * (i % 2), -3.46), Vector2(.78, 1.08), [P.MUSTARD, P.CREAM, P.TEAL, P.CREAM][i % 4], [P.RED, P.INKY, P.CREAM, P.RED][i % 4], -4 + (i * 5) % 9, i % 3)
		i += 1
	P.window(k, Vector3(-.2, 2.1, -3.48), Vector2(2.2, 1.1), Color(.50, .42, .38), true, true, 3)
	for x in [-5.2, 5.2]:  # hanging lamps
		k.tube([Vector3(x, 5.4, -1.8), Vector3(x, 3.75, -1.8)], .014, "paint", P.INKY, 5)
		k.lathe([Vector2(.34, 3.42), Vector2(.10, 3.70), Vector2(.05, 3.78)], Vector3(x, 0, -1.8), "paint", Color(.30, .46, .42), Vector3.ZERO, 16)
		k.ball(.10, Vector3(x, 3.46, -1.8), "paint", Color(1.9, 1.5, .8), Vector3.ONE, "glow", 8)
	for q in range(3):  # lockers
		k.box(Vector3(.62, 1.9, .5), Vector3(-6.7 + q * .64, .95, -3.15), "paint", Color(.42, .60, .66), Vector3.ZERO, .02)
		for j in 3:
			k.box(Vector3(.34, .025, .02), Vector3(-6.7 + q * .64, 1.68 - j * .06, -2.89), "paint", P.INKY, Vector3.ZERO, .003, "flat")
		k.box(Vector3(.04, .16, .04), Vector3(-6.48 + q * .64, 1.05, -2.88), "steel", Color(.9, .9, .95), Vector3.ZERO, .008)
	# it's still a restaurant: a table shoved to the wall with last night's plates
	k.cyl(.62, .06, Vector3(-4.9, .76, -2.3), "wood", Color(1.1, .92, .80), Vector3.ZERO, -1, 20)
	k.cyl(.06, .74, Vector3(-4.9, .38, -2.3), "steel", P.INKY, Vector3.ZERO, -1, 9)
	k.cyl(.28, .04, Vector3(-4.9, .02, -2.3), "steel", P.INKY, Vector3.ZERO, -1, 14)
	for s in [0, 1, 2]:
		k.lathe([Vector2(.001, 0), Vector2(.09, 0), Vector2(.17, .025), Vector2(.001, .015)], Vector3(-4.95 + .02 * s, .79 + s * .022, -2.3), "paint", P.CREAM * 1.1, Vector3.ZERO, 16)
	k.lathe([Vector2(.001, 0), Vector2(.03, 0), Vector2(.03, .10), Vector2(.012, .15), Vector2(.001, .17)], Vector3(-4.60, .79, -2.15), "paint", P.RED, Vector3.ZERO, 9)
	k.done(parent)
