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

# ---------------------------------------------------------------- the apartment
## 10.4 x 6.6 m. Returns {"window": material that _relight tints}.
static func apartment(parent: Node3D, stage: String) -> Dictionary:
	SetKit.forget()
	var k := SetKit.new()
	k.floor_(Vector2(10.4, 6.6), Vector3.ZERO, "floorboards", Color(1.16, 1.06, .94))
	k.box(Vector3(10.4, 3.3, .3), Vector3(0, 1.65, -3.45), "wallpaper", Color(1.12, 1.08, 1.0), Vector3.ZERO, .01)
	for s in [-1, 1]:
		k.box(Vector3(.3, 3.3, 6.6), Vector3(s * 5.25, 1.65, 0), "plaster", Color(.98, .92, .84), Vector3.ZERO, .01)
		k.box(Vector3(.10, .24, 6.6), Vector3(s * 5.08, .12, 0), "paint", P.CREAM)
	k.box(Vector3(10.4, .24, .12), Vector3(0, .12, -3.27), "paint", P.CREAM)
	k.box(Vector3(10.4, .10, .10), Vector3(0, 2.92, -3.28), "paint", P.CREAM)
	k.floor_(Vector2(3.4, 2.2), Vector3(.3, .012, -1.2), "rug", Color(1.1, 1.05, 1.0))
	for s in [-1, 1]:  # fringe
		for i in 15:
			k.box(Vector3(.09, .012, .035), Vector3(.3 + s * 1.74, .01, -2.2 + i * .143), "cloth", P.CREAM * 1.5, Vector3.ZERO, .002, "flat")
	k.floor_(Vector2(2.6, 1.8), Vector3(3.9, .010, -2.4), "lino", Color(1.05, 1.02, .95))
	# window with curtains, a plant on the sill, the radiator
	k.box(Vector3(2.5, 1.62, .10), Vector3(-1.4, 1.92, -3.29), "paint", P.CREAM)
	k.box(Vector3(2.5, .09, .30), Vector3(-1.4, 1.14, -3.18), "wood", Color(1.35, 1.2, 1.05))
	k.box(Vector3(.07, 1.36, .10), Vector3(-1.4, 1.92, -3.20), "paint", P.CREAM, Vector3.ZERO, .012)
	k.box(Vector3(2.2, .06, .10), Vector3(-1.4, 1.98, -3.20), "paint", P.CREAM, Vector3.ZERO, .012)
	k.tube([Vector3(-3.0, 2.82, -3.12), Vector3(.2, 2.82, -3.12)], .022, "paint", P.BRASS, 7)
	for s in [-1, 1]:
		k.cut(PackedVector2Array([Vector2(-.30, 0), Vector2(.30, 0), Vector2(.18, -1.05), Vector2(.30, -1.9), Vector2(-.30, -1.9), Vector2(-.22, -1.05)]), .10, Vector3(-1.4 + s * 1.22, 2.82, -3.12), "curtain", Color(1.0, 2.6, 2.4), Vector3.ZERO)
	P.plant(k, Vector3(-.75, 1.18, -3.12), .52, P.RED)
	couch(k, Vector3(.3, 0, -2.78))
	coffee_table(k, Vector3(.3, 0, -1.55))
	washer(k, Vector3(-2.45, 0, -2.93), P.CREAM * 1.0)
	washer(k, Vector3(-1.62, 0, -2.93), Color(.86, .96, 1.0))
	k.box(Vector3(.46, .24, .32), Vector3(-1.62, 1.02, -2.95), "crate", Color(1.15, 1.05, .95), Vector3(0, 8, 0), .012)      # laundry basket
	for i in 4:
		k.ball(.12, Vector3(-1.78 + i * .11, 1.17, -2.95 + .05 * (i % 2)), "cloth", [P.RED, P.CREAM, P.TEAL, P.MUSTARD][i] * 1.4, Vector3(1.1, .8, 1), "", 7)
	# kitchenette and shelf
	k.box(Vector3(1.24, .86, .72), Vector3(2.7, .47, -2.92), "paint", Color(.62, .92, .92), Vector3.ZERO, .02)
	k.box(Vector3(1.32, .07, .80), Vector3(2.7, .95, -2.92), "wood", Color(1.4, 1.25, 1.05))
	for s in [-1, 1]:
		k.box(Vector3(.54, .58, .03), Vector3(2.7 + s * .30, .52, -2.55), "paint", Color(.72, 1.02, 1.0), Vector3.ZERO, .012)
		k.ball(.03, Vector3(2.7 + s * .07, .60, -2.51), "paint", P.BRASS, Vector3.ONE, "", 7)
	k.box(Vector3(1.3, .60, .30), Vector3(2.7, 2.32, -3.14), "paint", Color(.62, .92, .92), Vector3.ZERO, .02)
	for s in [-1, 1]:
		k.box(Vector3(.58, .50, .03), Vector3(2.7 + s * .32, 2.32, -2.98), "paint", Color(.72, 1.02, 1.0), Vector3.ZERO, .012)
	home_fridge(k, Vector3(3.9, 0, -3.0))
	side_shelf(k, Vector3(4.9, 0, -1.55))
	bed(k, Vector3(3.75, 0, 1.85))
	# heavy bag on its chain, the front door, a gym bag, shoes by the mat
	k.tube([Vector3(-3.9, 3.3, 1.9), Vector3(-3.9, 2.35, 1.9)], .022, "steel", Color(.7, .7, .76), 6)
	for i in 4:
		var a := TAU * i / 4
		k.tube([Vector3(-3.9, 2.42, 1.9), Vector3(-3.9 + cos(a) * .24, 2.12, 1.9 + sin(a) * .24)], .012, "steel", Color(.7, .7, .76), 5)
	k.lathe([Vector2(.001, .98), Vector2(.27, .99), Vector2(.30, 1.06), Vector2(.31, 1.5), Vector2(.30, 2.06), Vector2(.27, 2.13), Vector2(.001, 2.14)], Vector3(-3.9, 0, 1.9), "leather", Color(1.6, .48, .40), Vector3.ZERO, 18)
	for y in [1.22, 1.30, 1.88]:
		k.lathe([Vector2(.308, y - .02), Vector2(.322, y), Vector2(.308, y + .02)], Vector3(-3.9, 0, 1.9), "cloth", P.CREAM * 1.5, Vector3.ZERO, 18)
	var keep := k.xf
	k.xf = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-5.06, 0, -.1))
	P.door(k, Vector3.ZERO, Vector2(1.05, 2.2), Color(.62, .40, .30), false)
	k.box(Vector3(.16, .05, .06), Vector3(.0, 1.62, .10), "paint", P.BRASS, Vector3.ZERO, .01)
	k.box(Vector3(1.1, .02, .60), Vector3(0, .015, .42), "carpet", Color(1.3, 1.05, .85), Vector3.ZERO, .004, "flat")
	k.xf = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-4.85, 0, -1.35))
	k.lathe([Vector2(.001, -.32), Vector2(.15, -.31), Vector2(.17, -.24), Vector2(.17, .24), Vector2(.15, .31), Vector2(.001, .32)], Vector3(0, .18, 0), "cloth", Color(.42, .44, .60), Vector3(0, 0, 90), 14)
	k.tube([Vector3(-.16, .28, .13), Vector3(-.10, .50, .06), Vector3(.10, .50, .06), Vector3(.16, .28, .13)], .020, "cloth", Color(1.5, .46, .36), 6)
	k.xf = keep
	for s in [-1, 1]:
		k.box(Vector3(.26, .09, .10), Vector3(-4.62, .05, .78 + s * .08), "leather", Color(1.4, .50, .44), Vector3(0, 6 * s, 0), .035)
	# on the walls: a clock, posters from the gym, a crooked frame, coat hooks
	k.cyl(.20, .05, Vector3(.95, 2.42, -3.27), "paint", P.RED, Vector3(90, 0, 0), -1, 20)
	k.cyl(.165, .06, Vector3(.95, 2.42, -3.26), "paint", P.CREAM * 1.1, Vector3(90, 0, 0), -1, 20, "flat")
	k.box(Vector3(.02, .11, .01), Vector3(.95, 2.46, -3.225), "paint", P.INKY, Vector3.ZERO, .002, "flat")
	k.box(Vector3(.08, .02, .01), Vector3(.985, 2.42, -3.225), "paint", P.INKY, Vector3.ZERO, .002, "flat")
	framed(k, Vector3(.10, 2.18, -3.26), 0, P.MUSTARD, P.RED, 0)
	framed(k, Vector3(-4.55, 2.15, -3.26), 0, P.CREAM, Color(.92, .56, .72), 1)
	framed(k, Vector3(5.07, 2.1, .4), -90, P.TEAL, P.CREAM, 1)
	framed(k, Vector3(-5.07, 2.2, 1.6), 90, P.CREAM, P.INKY, 0)
	if stage != "baby":  # her corner: the mat and blocks
		for i in 2:
			for j in 2:
				k.box(Vector3(.80, .02, .62), Vector3(-4.0 + i * .8, .012, -2.92 + j * .62), "playmat", Color.WHITE, Vector3.ZERO, .003, "flat")
		for i in 4:
			k.box(Vector3(.18, .18, .18), Vector3(-4.55 + (i % 3) * .24, .10 + .19 * (i / 3), -2.35), "paint", [P.RED, P.MUSTARD, P.TEAL, P.LEAF][i], Vector3(0, i * 23, 0), .02)
		Places.teddy(k, Vector3(-4.75, 0, -2.95), .7, 24)
	# floor lamp and a plant by the couch
	k.lathe([Vector2(.001, 0), Vector2(.17, 0), Vector2(.15, .03), Vector2(.018, .05), Vector2(.018, 1.62), Vector2(.001, 1.63)], Vector3(1.62, 0, -3.05), "paint", P.BRASS, Vector3.ZERO, 12)
	k.lathe([Vector2(.24, 1.50), Vector2(.15, 1.86)], Vector3(1.62, 0, -3.05), "cloth", Color(1.9, 1.5, 1.0), Vector3.ZERO, 14)
	k.done(parent)
	var win := Look.box(parent, Vector3(2.2, 1.36, .04), Vector3(-1.4, 1.92, -3.225), Color(.6, .8, 1), false)
	win.name = "Window"
	var m: ShaderMaterial = win.material_override
	m.set_shader_parameter("lit", 0.0)
	return {"window": m}

static func couch(k: SetKit, p: Vector3, col := Color(1.45, .56, .42)) -> void:
	k.box(Vector3(2.05, .26, .84), p + Vector3(0, .26, 0), "cloth", col.darkened(.15), Vector3.ZERO, .05)
	k.box(Vector3(2.05, .62, .24), p + Vector3(0, .62, -.34), "cloth", col, Vector3(-6, 0, 0), .08)
	for s in [-1, 1]:
		k.box(Vector3(.88, .20, .66), p + Vector3(s * .46, .46, .08), "cloth", col.lightened(.05), Vector3.ZERO, .07)
		k.box(Vector3(.24, .48, .86), p + Vector3(s * 1.06, .42, 0), "cloth", col.darkened(.06), Vector3.ZERO, .09)
		for z in [-.30, .30]:
			k.cyl(.04, .14, p + Vector3(s * .92, .07, z), "wood", Color(.8, .65, .55), Vector3.ZERO, .05, 8)
	k.box(Vector3(.40, .36, .14), p + Vector3(-.68, .72, -.12), "cloth", P.MUSTARD * 1.3, Vector3(-16, 12, 10), .07)
	k.box(Vector3(.38, .34, .14), p + Vector3(.72, .70, -.12), "cloth", P.TEAL * 1.4, Vector3(-16, -14, -8), .07)
	k.cut(PackedVector2Array([Vector2(-.26, 0), Vector2(.26, 0), Vector2(.26, .62), Vector2(-.26, .62)]), .03, p + Vector3(.30, .44, .43) - Vector3(0, .30, 0), "cloth", P.CREAM * 1.5, Vector3(-4, 0, 0))

static func coffee_table(k: SetKit, p: Vector3) -> void:
	k.box(Vector3(1.05, .06, .58), p + Vector3(0, .40, 0), "wood", Color(1.05, .88, .75), Vector3.ZERO, .02)
	k.box(Vector3(.92, .04, .46), p + Vector3(0, .14, 0), "wood", Color(.92, .76, .65), Vector3.ZERO, .012)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			k.box(Vector3(.06, .40, .06), p + Vector3(sx * .46, .20, sz * .23), "wood", Color(.92, .76, .65), Vector3.ZERO, .012)
	k.lathe([Vector2(.001, 0), Vector2(.035, 0), Vector2(.04, .09), Vector2(.034, .09), Vector2(.001, .02)], p + Vector3(-.28, .43, .06), "paint", P.RED, Vector3.ZERO, 10)
	k.box(Vector3(.26, .025, .19), p + Vector3(.18, .445, -.04), "cardboard", P.TEAL * 1.6, Vector3(0, 18, 0), .004)
	k.lathe([Vector2(.001, 0), Vector2(.035, 0), Vector2(.042, .11), Vector2(.03, .14), Vector2(.012, .16), Vector2(.012, .20), Vector2(.001, .20)], p + Vector3(.40, .43, .12), "paint", P.CREAM, Vector3.ZERO, 10)

static func washer(k: SetKit, p: Vector3, col: Color) -> void:
	k.box(Vector3(.76, .88, .70), p + Vector3(0, .46, 0), "paint", col, Vector3.ZERO, .03)
	k.box(Vector3(.70, .14, .03), p + Vector3(0, .80, .355), "paint", Color(.48, .50, .56), Vector3.ZERO, .01)
	k.cyl(.045, .05, p + Vector3(.22, .80, .37), "steel", P.CREAM, Vector3(90, 0, 0), -1, 10)
	k.box(Vector3(.16, .05, .02), p + Vector3(-.18, .80, .375), "paint", Color(.7, 1.6, 1.2), Vector3.ZERO, .003, "glow")
	k.lathe([Vector2(.20, 0), Vector2(.26, .01), Vector2(.26, .05), Vector2(.20, .06)], p + Vector3(0, .40, .345), "steel", Color(1.1, 1.12, 1.18), Vector3(90, 0, 0), 20)
	k.cyl(.20, .03, p + Vector3(0, .40, .36), "steel", Color(.42, .58, .74), Vector3(90, 0, 0), -1, 18, "flat")

static func home_fridge(k: SetKit, p: Vector3) -> void:
	k.box(Vector3(1.0, 2.1, .76), p + Vector3(0, 1.05, -.01), "paint", Color(.98, 1.02, 1.02), Vector3.ZERO, .05)
	k.box(Vector3(.96, .62, .05), p + Vector3(0, 1.75, .385), "paint", Color(1.06, 1.10, 1.10), Vector3.ZERO, .025)
	k.box(Vector3(.96, 1.30, .05), p + Vector3(0, .77, .385), "paint", Color(1.06, 1.10, 1.10), Vector3.ZERO, .025)
	for q in [[1.60, .30], [1.14, .46]]:
		k.box(Vector3(.05, q[1], .06), p + Vector3(-.40, q[0], .43), "steel", Color(.62, .64, .70), Vector3.ZERO, .014)

static func side_shelf(k: SetKit, p: Vector3) -> void:
	k.box(Vector3(.36, 1.9, 1.15), p + Vector3(0, .95, 0), "wood", Color(1.15, .98, .85))
	k.box(Vector3(.02, 1.76, 1.03), p + Vector3(-.185, .97, 0), "books", Color(1.05, 1.02, 1.0), Vector3.ZERO, .003)
	P.plant(k, p + Vector3(-.02, 1.90, .25), .46, P.TEAL)
	k.box(Vector3(.20, .24, .28), p + Vector3(0, 2.02, -.28), "paint", P.RED, Vector3(0, 8, 0), .03)

static func bed(k: SetKit, p: Vector3) -> void:
	k.box(Vector3(2.5, .30, 1.75), p + Vector3(0, .22, 0), "wood", Color(.92, .72, .60), Vector3.ZERO, .03)
	k.box(Vector3(.12, 1.10, 1.80), p + Vector3(1.24, .55, 0), "wood", Color(.92, .72, .60), Vector3.ZERO, .04)
	k.box(Vector3(2.36, .26, 1.64), p + Vector3(-.02, .47, 0), "cloth", P.CREAM * 1.6, Vector3.ZERO, .08)
	k.box(Vector3(1.62, .14, 1.76), p + Vector3(-.42, .58, 0), "cloth", Color(.66, .80, 1.35), Vector3.ZERO, .06)
	k.box(Vector3(.34, .16, 1.76), p + Vector3(.52, .60, 0), "cloth", Color(1.0, 1.12, 1.6), Vector3.ZERO, .06)
	for i in 5:
		k.box(Vector3(.03, .02, 1.72), p + Vector3(-1.1 + i * .33, .655, 0), "cloth", Color(.46, .58, 1.05), Vector3(0, 3 * sin(i * 2.0), 0), .003, "flat")
	for s in [-1, 1]:
		k.box(Vector3(.42, .17, .66), p + Vector3(.92, .68, s * .40), "cloth", P.CREAM * 1.7, Vector3(0, 0, 10), .08)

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

# ---------------------------------------------------------------- the photo wall (milestones)
## `jar_there`: false when somebody's got it in their hands.
static func photo_wall(parent: Node3D, jar_there := true) -> void:
	SetKit.forget()
	var k := SetKit.new()
	k.floor_(Vector2(9, 7), Vector3.ZERO, "floorboards", Color(1.16, 1.06, .94))
	k.box(Vector3(9, 3.6, .3), Vector3(0, 1.8, -1.85), "wallpaper", Color(1.12, 1.08, 1.0), Vector3.ZERO, .01)
	k.box(Vector3(9, .24, .12), Vector3(0, .12, -1.67), "paint", P.CREAM)
	home_fridge(k, Vector3(1.9, 0, -1.25))
	for q in [[1.72, 1.80, -6], [2.02, 1.72, 5], [1.80, 1.36, 4], [2.12, 1.30, -5]]:  # kid drawings and magnets
		k.box(Vector3(.22, .20, .01), Vector3(q[0], q[1], -.80), "cardboard", P.CREAM * 1.7, Vector3(0, 0, q[2]), .002, "flat")
		k.ball(.022, Vector3(q[0], q[1] + .08, -.785), "paint", P.RED, Vector3.ONE, "", 6)
	k.box(Vector3(1.36, .86, .72), Vector3(-1.9, .47, -1.28), "paint", Color(.62, .92, .92), Vector3.ZERO, .02)
	k.box(Vector3(1.44, .07, .80), Vector3(-1.9, .95, -1.28), "wood", Color(1.4, 1.25, 1.05))
	for s in [-1, 1]:
		k.box(Vector3(.58, .58, .03), Vector3(-1.9 + s * .33, .52, -.91), "paint", Color(.72, 1.02, 1.0), Vector3.ZERO, .012)
		k.ball(.03, Vector3(-1.9 + s * .08, .60, -.87), "paint", P.BRASS, Vector3.ONE, "", 7)
	if jar_there:
		jar(k, Vector3(-1.85, .985, -1.18))
	framed(k, Vector3(-3.2, 2.1, -1.66), 0, P.CREAM, Color(.92, .56, .72), 1)
	framed(k, Vector3(3.3, 2.1, -1.66), 0, P.TEAL, P.CREAM, 0)
	for i in 13:  # bunting
		var t := i / 12.0
		var y := 3.05 - .20 * absf(sin(t * PI * 3))
		k.cut(PackedVector2Array([Vector2(-.13, 0), Vector2(.13, 0), Vector2(0, -.26)]), .015, Vector3(-3.3 + 6.6 * t, y, -1.62), "cloth", [P.RED, P.MUSTARD, P.TEAL, P.CREAM][i % 4] * 1.4, Vector3(0, 0, 6 * sin(i * 2.0)))
	k.done(parent)

## The college fund: a big glass jar, coins to `fill`, a hand-written label.
static func jar(k: SetKit, p: Vector3, fill := .55) -> void:
	k.lathe([Vector2(.001, 0), Vector2(.15, 0), Vector2(.17, .04), Vector2(.17, .27), Vector2(.13, .32), Vector2(.13, .35), Vector2(.001, .35)], p, "steel", Color(1.15, 1.5, 1.55), Vector3.ZERO, 18)
	k.lathe([Vector2(.172, .02), Vector2(.174, .27 * fill)], p, "paint", P.BRASS * 1.15, Vector3.ZERO, 18)
	k.lathe([Vector2(.001, .345), Vector2(.145, .345), Vector2(.145, .40), Vector2(.001, .41)], p, "paint", P.MUSTARD * 1.1, Vector3.ZERO, 18)
	k.box(Vector3(.17, .11, .012), p + Vector3(0, .20, .172), "cardboard", P.CREAM * 1.7, Vector3(0, 0, -3), .003)

# ---------------------------------------------------------------- the first day of college
static func college(parent: Node3D) -> void:
	SetKit.forget()
	var k := SetKit.new()
	k.floor_(Vector2(44, 26), Vector3.ZERO, "grass", Color(1.25, 1.2, 1.05))
	k.floor_(Vector2(3.2, 24), Vector3(0, .015, 0), "sidewalk", Color(1.15, 1.10, 1.05))
	for s in [-1, 1]:
		k.box(Vector3(.14, .10, 14), Vector3(s * 1.66, .04, .4), "concrete", Color(1.05, 1.0, .98))
	k.box(Vector3(18, 8, 2), Vector3(0, 4, -7.6), "brick", Color(1.12, 1.02, .98), Vector3.ZERO, .02)
	k.box(Vector3(18.4, .5, 2.4), Vector3(0, .25, -7.6), "concrete", Color(1.1, 1.05, 1.0))
	k.box(Vector3(18.4, .34, 2.4), Vector3(0, 6.1, -7.6), "concrete", Color(1.15, 1.10, 1.05))
	for x in [-7.2, -5.0, 5.0, 7.2]:
		for y in [2.1, 4.7]:
			P.window(k, Vector3(x, y, -6.58), Vector2(1.25, 1.7), P.CREAM, y > 3 and x < 0)
	for i in 5:  # ivy
		P.bush(k, Vector3(-8.6 + .3 * (i % 2), .8 + i * 1.0, -6.45), .9, Color(.9, 1.05, .8), i + 3)
	# portico: steps, columns, pediment
	for i in 4:
		k.box(Vector3(5.6 - i * .3, .18, 2.2 - i * .42), Vector3(0, .09 + i * .18, -5.4 - i * .21), "concrete", Color(1.18, 1.13, 1.08))
	for x in [-2.1, -1.0, 1.0, 2.1]:
		k.lathe([Vector2(.001, 0), Vector2(.30, 0), Vector2(.30, .14), Vector2(.21, .22), Vector2(.18, 3.4), Vector2(.28, 3.62), Vector2(.28, 3.76), Vector2(.001, 3.76)], Vector3(x, .72, -5.85), "plaster", Color(1.32, 1.28, 1.22), Vector3.ZERO, 16)
	k.box(Vector3(5.2, .62, 1.3), Vector3(0, 4.78, -6.05), "plaster", Color(1.28, 1.24, 1.18))
	k.cut(PackedVector2Array([Vector2(-2.8, 0), Vector2(2.8, 0), Vector2(0, 1.25)]), 1.2, Vector3(0, 5.09, -6.05), "plaster", Color(1.22, 1.18, 1.12))
	P.door(k, Vector3(0, .72, -6.5), Vector2(1.7, 2.7), Color(.34, .26, .28), true, true)
	Places.sign_(k, parent, "STATE COLLEGE", Vector3(0, 4.78, -5.38), Vector2(4.4, .48), Color(.20, .26, .40), P.MUSTARD, P.BRASS)
	for s in [-1, 1]:  # banners
		k.cut(PackedVector2Array([Vector2(-.45, 1.3), Vector2(.45, 1.3), Vector2(.45, -1.0), Vector2(0, -1.35), Vector2(-.45, -1.0)]), .05, Vector3(s * 3.45, 3.5, -6.45), "cloth", Color(.46, .60, 1.05) if s < 0 else P.MUSTARD * 1.4)
		var l := Look.label(parent, "FALL" if s < 0 else "HI MOM", Vector3(s * 3.45, 3.7, -6.40), 40, P.CREAM if s < 0 else Color(.20, .26, .40))
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.outline_size = 0
	P.tree(k, Vector3(-5.2, 0, -2.6), 5.2, Color(1.7, .92, .40), 5)
	P.tree(k, Vector3(5.6, 0, -2.4), 4.8, Color(1.5, 1.15, .45), 9)
	P.tree(k, Vector3(9.4, 0, -4.4), 5.0, Color(1.1, 1.05, .8), 14)
	P.tree(k, Vector3(-9.6, 0, -4.2), 5.2, Color(1.6, .70, .40), 17)
	for i in 26:  # leaves down
		k.box(Vector3(.12, .006, .09), Vector3(-6.4 + fmod(i * 2.37, 12.8), .02, -2.6 + fmod(i * 1.31, 5.2)), "paint", [Color(1.1, .52, .22), P.MUSTARD, Color(.88, .30, .20)][i % 3], Vector3(0, i * 47, 0), .001, "flat")
	P.bench(k, Vector3(3.3, 0, -1.4), 1.8)
	P.lamp_post(k, Vector3(-1.72, 0, -1.6), true, 2.9)
	P.lamp_post(k, Vector3(8.0, 0, -3.0), true, 2.9)
	for q in [[-2.35, 0, .8, .62, .46, 8], [-1.78, 0, .55, .50, .40, -10], [-2.25, .46, .78, .50, .36, -4]]:  # the dorm boxes
		P.carton(k, Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], .46), q[5])
	k.lathe([Vector2(.001, 0), Vector2(.10, 0), Vector2(.08, .02), Vector2(.014, .04), Vector2(.014, .28), Vector2(.001, .29)], Vector3(-2.2, .83, .78), "paint", P.TEAL, Vector3.ZERO, 10)
	k.lathe([Vector2(.13, .26), Vector2(.07, .40)], Vector3(-2.2, .83, .78), "cloth", Color(1.9, 1.5, 1.0), Vector3.ZERO, 12)
	Places.teddy(k, Vector3(-1.62, 0, 1.25), .55, 20)
	k.done(parent)
