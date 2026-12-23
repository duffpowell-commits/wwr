extends RefCounted
## The whole town as a model on a table, for the city map's picture (tools/backdrop_art.gd, id city_map). One unit is about
## four metres; street furniture is the places' own, shrunk. Five districts you can tell apart from across the room, the
## river, the railway, and the number 7's dashed line through all of them.

const P := preload("res://scripts/prop_shapes.gd")
const S := .27                 ## a real-size prop on this table
const ROAD := Color(.74, .72, .80)
const PLUM := Color(.50, .28, .58)
const LIT := Color(1.85, 1.38, .66)
## Where each district's sign hangs, and the ground it covers (the map dims that when the district is shut).
const SIGNS := {"uptown": Vector3(-8.2, 5.4, -10.6), "oldtown": Vector3(-20.4, 4.6, -5.2), "downtown": Vector3(-12.6, 3.0, .0),
	"eastside": Vector3(-1.6, 2.7, -1.6), "strip": Vector3(-12.6, 2.5, 8.2)}
const GROUND := {"uptown": Rect2(-14.4, -15.6, 13.4, 8.6), "oldtown": Rect2(-24.8, -10.8, 9.0, 12.2), "downtown": Rect2(-15.4, -4.8, 8.6, 8.8),
	"eastside": Rect2(-5.8, -5.6, 8.6, 10.8), "strip": Rect2(-20.0, 5.6, 15.0, 6.6)}
const TALL := {"uptown": 6.4, "oldtown": 5.4, "downtown": 3.2, "eastside": 2.6, "strip": 2.8}
const BANK := [Vector2(34, -58), Vector2(27, -42), Vector2(18, -26), Vector2(10.5, -15), Vector2(7.0, -7), Vector2(6.4, 0), Vector2(8.4, 7), Vector2(7.4, 14), Vector2(3, 26)]
const BUS := [Vector2(-13.8, 4.75), Vector2(-15.55, 4.75), Vector2(-15.55, -6.2), Vector2(-6.35, -6.2), Vector2(-6.35, 4.75), Vector2(-13.8, 4.75)]

static var r := RandomNumberGenerator.new()

static func build(k: SetKit, parent: Node3D) -> void:
	r.seed = 214
	_land(k)
	_roads(k)
	_downtown(k, parent)
	_uptown(k, parent)
	_oldtown(k, parent)
	_eastside(k, parent)
	_strip(k, parent)
	_country(k)

# ---------------------------------------------------------------- pieces
static func _word(parent: Node, text: String, p: Vector3, px: int, ink: Color, edge := P.INKY, rot := Vector3.ZERO, glow := false) -> Label3D:
	var l := Look.label(parent, text, p, px, ink)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.rotation_degrees = rot
	l.outline_size = 8
	l.outline_modulate = edge
	l.shaded = not glow
	return l

static func _sign(k: SetKit, parent: Node, text: String, p: Vector3, w: float, h: float, board: Color, ink: Color, trim := P.MUSTARD) -> void:
	k.box(Vector3(w + .10, h + .10, .10), p, "paint", trim, Vector3(-14, 0, 0))
	k.box(Vector3(w, h, .12), p + Vector3(0, 0, .02), "paint", board, Vector3(-14, 0, 0))
	_word(parent, text, p + Vector3(0, .02, .10), int(minf(h / .0066, w / maxf(1, text.length()) / .0033)), ink, board.darkened(.6), Vector3(-14, 0, 0))

## A flat strip along points on the ground.
static func _way(k: SetKit, pts: Array, w: float, y: float, col: Color, surf := "asphalt") -> void:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d := (b - a).normalized() * w / 2
		var s := Vector2(-d.y, d.x)
		var v := PackedVector3Array(); var uv := PackedVector2Array()
		for q: Vector2 in [a - d + s, a - d - s, b + d - s, b + d + s]:
			v.append(Vector3(q.x, y + i * .0006, q.y))
			uv.append(q / 3.0)
		k._add(surf, "flat", v, PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]), uv, PackedInt32Array([0, 1, 2, 0, 2, 3]), Transform3D.IDENTITY, col)

static func _plate(k: SetKit, at: Rect2, surf: String, col: Color, y := .02) -> void:
	k.floor_(at.size, Vector3(at.get_center().x, y, at.get_center().y), surf, col)

## A house or shop: walls, cornice, roof clutter, rows of windows on the front and the right-hand side.
static func _house(k: SetKit, x: float, z: float, w: float, d: float, h: float, surf: String, col: Color, trim: Color, lit := .5, roof := "flat", roofc := Color(.52, .44, .50), shop := Color.TRANSPARENT) -> void:
	k.box(Vector3(w, h, d), Vector3(x, h / 2, z), surf, col, Vector3.ZERO, .04)
	var f := z + d / 2
	if roof == "flat":
		k.box(Vector3(w + .14, .14, d + .14), Vector3(x, h + .02, z), "paint", trim, Vector3.ZERO, .03)
		k.box(Vector3(w - .10, .06, d - .10), Vector3(x, h + .09, z), "gravel", roofc * 1.5, Vector3.ZERO, .004)
		if w > 1.4:
			k.box(Vector3(.34, .24, .30), Vector3(x + w * .22, h + .20, z - d * .15), "paint", Color(.80, .78, .80), Vector3.ZERO, .02)
			k.cyl(.05, .30, Vector3(x - w * .28, h + .22, z - d * .1), "steel", Color(.7, .66, .68), Vector3.ZERO, -1, 7)
	else:  # a pitched roof, its ridge along x
		for s in [-1, 1]:
			k.box(Vector3(w + .24, .07, d * .72), Vector3(x, h + d * .22, z + s * d * .27), "corrugated", roofc * 1.6, Vector3(s * 40, 0, 0), .01)
		for s in [-1, 1]:
			k.cut(PackedVector2Array([Vector2(-d / 2, 0), Vector2(d / 2, 0), Vector2(0, d * .44)]), .05, Vector3(x + s * w / 2, h, z), surf, col, Vector3(0, 90, 0))
		k.box(Vector3(.20, .50, .20), Vector3(x + w * .28, h + d * .42, z - .1), "brick", Color(1.0, .86, .82), Vector3.ZERO, .01)
	var low := .72 if shop.a > 0 else .16
	var rows := maxi(1, int((h - low) / .62))
	var cols := maxi(1, int(w / .52))
	for j in rows:
		var y := low + (h - low) * (j + .5) / rows
		for i in cols:
			_pane(k, Vector3(x - w / 2 + w * (i + .5) / cols, y, f + .01), Vector2(.24, .34), r.randf() < lit, trim)
		for i in maxi(1, int(d / .62)):
			_pane(k, Vector3(x + w / 2 + .01, y, z + d / 2 - d * (i + .5) / maxi(1, int(d / .62))), Vector2(.24, .34), r.randf() < lit, trim, 90)
	if shop.a > 0:  # glass, a striped awning, a door
		k.box(Vector3(w * .62, .34, .03), Vector3(x - w * .12, .34, f + .01), "steel", LIT, Vector3.ZERO, .002, "glow")
		k.box(Vector3(w * .18, .50, .04), Vector3(x + w * .34, .27, f + .01), "paint", shop.darkened(.2), Vector3.ZERO, .004)
		var n := int(w / .20)
		for i in n:
			k.box(Vector3(w / n, .03, .42), Vector3(x - w / 2 + w * (i + .5) / n, .60, f + .16), "cloth", (shop if i % 2 == 0 else P.CREAM) * 1.3, Vector3(26, 0, 0), .003)

static func _pane(k: SetKit, p: Vector3, size: Vector2, on: bool, trim: Color, yaw := 0.0) -> void:
	var t := Vector3(0, yaw, 0)
	k.box(Vector3(size.x + .07, size.y + .07, .02), p, "paint", trim, t, .002, "flat")
	k.box(Vector3(size.x, size.y, .035), p, "steel", LIT if on else Color(.34, .44, .62), t, .002, "glow" if on else "flat")

static func _tree(k: SetKit, x: float, z: float, h := 1.0, col := Color(1.15, 1.1, .85)) -> void:
	k.cyl(.05, h * .5, Vector3(x, h * .25, z), "planks", Color(.9, .72, .6), Vector3.ZERO, -1, 6)
	for q in [[0, .74, 0, .34], [.17, .58, .1, .25], [-.18, .60, .05, .26]]:
		k.ball(h * q[3], Vector3(x + h * q[0], h * q[1], z + h * q[2]), "grass", col * r.randf_range(.88, 1.12), Vector3(1, .92, 1), "", 8)

static func _car(k: SetKit, x: float, z: float, yaw: float, col: Color, kind := "sedan") -> void:
	var keep := k.xf
	k.at(Vector3(x, .05, z), yaw, S * .92)
	PlacesLots.car(k, Vector3.ZERO, 0, col * 1.35, kind, 0)
	k.xf = keep

static func _lamp(k: SetKit, x: float, z: float) -> void:
	k.cyl(.022, .8, Vector3(x, .4, z), "paint", P.INKY, Vector3.ZERO, -1, 6)
	k.ball(.075, Vector3(x, .84, z), "paint", Color(1.9, 1.5, .8), Vector3.ONE, "glow", 7)

# ---------------------------------------------------------------- the ground
static func _land(k: SetKit) -> void:
	k.floor_(Vector2(220, 150), Vector3(0, 0, -20), "grass", Color(1.02, .94, .74))
	for q in [[-29, -2, 3, 5, 1], [-26, 12, 4, 2.4, 2], [14, 10, 5, 3, 3], [22, -4, 6, 4, 4], [-3, 14.5, 4, 1.6, 5]]:
		k.blot(q[2], q[3], Vector3(q[0], .006, q[1]), Color(1.14, 1.12, .78), "grass", q[4], .3)
	# the river comes down from the hills and bends round Eastside
	var river := _smooth(BANK)
	_way(k, river, 5.0, .012, Color(1.35, 1.12, .80), "concrete")
	_way(k, river, 4.2, .05, Color(.36, .62, .80), "steel")
	for i in range(3, river.size() - 2, 2):  # the evening on the water
		var a: Vector2 = river[i]
		k.blot(r.randf_range(.5, 1.0), .06, Vector3(a.x + r.randf_range(-1.2, 1.2), .085, a.y), Color(1.7, 1.2, .82) if i % 4 == 1 else Color(.62, .92, 1.05), "steel", i, .2, 12)

static func _smooth(p: Array) -> Array:
	var out := []
	for i in range(0, p.size() - 1):
		var a: Vector2 = p[maxi(i - 1, 0)]; var d: Vector2 = p[mini(i + 2, p.size() - 1)]
		for j in 6:
			out.append((p[i] as Vector2).cubic_interpolate(p[i + 1], a, d, j / 6.0))
	out.append(p[-1])
	return out

static func _roads(k: SetKit) -> void:
	for road in [[Vector2(-40, 4.75), Vector2(40, 4.75)], [Vector2(-40, -6.2), Vector2(12, -6.2)], [Vector2(-15.55, -20), Vector2(-15.55, 16)], [Vector2(-6.35, -17), Vector2(-6.35, 16)], [Vector2(-25.0, -12), Vector2(-25.0, 12)]]:
		_way(k, road, 1.75, .03, Color(1.28, 1.22, 1.16), "sidewalk")
		_way(k, road, 1.15, .045, ROAD)
	# the bridge
	k.box(Vector3(7.2, .16, 1.9), Vector3(8.0, .16, 4.75), "concrete", Color(1.2, 1.1, 1.02))
	_way(k, [Vector2(4.6, 4.75), Vector2(11.4, 4.75)], 1.15, .26, ROAD)
	for s in [-1, 1]:
		k.box(Vector3(7.2, .10, .08), Vector3(8.0, .62, 4.75 + s * .92), "paint", P.RED)
		for i in 9:
			k.box(Vector3(.07, .42, .07), Vector3(4.8 + i * .8, .42, 4.75 + s * .92), "paint", P.RED, Vector3.ZERO, .004)
	# the 7's way round, dashed, and the 7 itself
	for i in BUS.size() - 1:
		var a: Vector2 = BUS[i]; var b: Vector2 = BUS[i + 1]
		_dash(k, a, b)
	_dash(k, Vector2(-6.35, 4.75), Vector2(-1.4, 4.75))
	_dash(k, Vector2(-1.4, 4.75), Vector2(-1.4, 2.6))
	_dash(k, Vector2(-15.55, -6.2), Vector2(-20.4, -6.2))
	_dash(k, Vector2(-6.35, -6.2), Vector2(-6.35, -10.2))
	_dash(k, Vector2(-9.2, 4.75), Vector2(-9.2, 7.0))
	k.at(Vector3(-8.9, .05, 4.75))
	k.box(Vector3(1.75, .62, .62), Vector3(0, .46, 0), "paint", P.TEAL * 1.25, Vector3.ZERO, .06)
	k.box(Vector3(1.60, .06, .54), Vector3(0, .80, 0), "paint", P.CREAM)
	k.box(Vector3(1.62, .10, .64), Vector3(0, .28, 0), "paint", P.CREAM)
	for i in 5: k.box(Vector3(.24, .20, .02), Vector3(-.62 + i * .29, .56, .315), "steel", LIT, Vector3.ZERO, .002, "glow")
	for s in [-1, 1]: k.cyl(.13, .66, Vector3(s * .52, .15, 0), "leather", P.INKY, Vector3(90, 0, 0), -1, 12)
	k.at()

static func _dash(k: SetKit, a: Vector2, b: Vector2) -> void:
	var n := maxi(1, int(roundf(a.distance_to(b) / .72)))
	for i in n:
		_way(k, [a.lerp(b, (i + .22) / n), a.lerp(b, (i + .62) / n)], .20, .06, Color(1.9, 1.30, .34), "paint")

# ---------------------------------------------------------------- the five
static func _downtown(k: SetKit, parent: Node) -> void:
	_plate(k, Rect2(-14.7, -5.4, 7.5, 9.3), "sidewalk", Color(1.42, 1.04, .92))
	# the block: The Ninth Round and the shops beside it
	_house(k, -9.2, 1.7, 1.7, 1.7, 2.0, "stucco", Color(.78, 1.0, 1.02), P.CREAM, .4, "flat", Color(.5, .5, .55), P.TEAL)
	_house(k, -13.75, 1.7, 1.6, 1.7, 2.3, "brick_pale", Color(1.1, 1.05, 1.0), Color(.42, .30, .26), .4, "flat", Color(.5, .5, .55), P.MUSTARD)
	_house(k, -11.45, 1.75, 2.7, 1.9, 2.3, "brick", Color(1.35, .96, .90), Color(.42, .20, .18), .8, "flat", Color(.55, .42, .42), P.RED)
	_sign(k, parent, "THE NINTH ROUND", Vector3(-11.45, 1.12, 2.86), 2.6, .44, Color(.66, .14, .12), P.MUSTARD * 1.2)
	k.cyl(.04, .7, Vector3(-11.45, 2.7, 1.7), "steel", Color(.6, .5, .5), Vector3.ZERO, -1, 6)  # and the glove on the roof
	k.at(Vector3(-11.45, 3.25, 1.75))
	k.ball(.42, Vector3(0, .05, 0), "leather", Color(1.75, .36, .28), Vector3(1.0, .95, .85), "", 14)
	k.ball(.20, Vector3(-.34, -.10, .22), "leather", Color(1.75, .36, .28), Vector3(.8, 1.2, .8), "", 10)
	k.cyl(.26, .30, Vector3(.04, -.44, 0), "leather", P.CREAM * 1.3, Vector3.ZERO, .24, 12)
	k.at()
	# home: brick below, siding above, the lit window
	_house(k, -13.1, -3.4, 2.7, 1.8, 2.7, "brick", Color(1.15, 1.0, .92), P.CREAM, .7, "flat", Color(.5, .46, .50))
	k.box(Vector3(2.74, 1.0, 1.84), Vector3(-13.1, 2.18, -3.4), "siding", Color(1.10, 1.10, .98), Vector3.ZERO, .02)
	for i in 4: _pane(k, Vector3(-14.1 + i * .67, 2.2, -2.47), Vector2(.28, .42), i != 2, P.CREAM)
	k.box(Vector3(.36, .72, .05), Vector3(-13.1, .40, -2.47), "paint", Color(.30, .56, .54))
	k.box(Vector3(.8, .08, .5), Vector3(-13.1, .88, -2.3), "paint", P.CREAM)
	# Brittany's garage, and the truck
	_house(k, -9.0, -3.5, 2.6, 1.7, 1.25, "siding", Color(1.18, .98, .86), P.CREAM, 0.0, "gable", Color(.60, .38, .36))
	k.box(Vector3(1.6, .86, .04), Vector3(-9.1, .46, -2.63), "steel", LIT, Vector3.ZERO, .004, "glow")
	k.box(Vector3(1.7, .16, .08), Vector3(-9.1, .92, -2.62), "corrugated", Color(1.1, 1.1, 1.1))
	k.at(Vector3(-9.4, .05, -1.75))
	k.box(Vector3(1.35, .62, .62), Vector3(.0, .50, 0), "paint", Color(1.55, 1.16, .20), Vector3.ZERO, .05)
	k.box(Vector3(.36, .42, .58), Vector3(-.78, .38, 0), "paint", Color(1.55, 1.16, .20), Vector3.ZERO, .05)
	k.box(Vector3(.7, .26, .03), Vector3(.08, .58, .31), "steel", LIT, Vector3.ZERO, .002, "glow")
	k.box(Vector3(.84, .03, .30), Vector3(.08, .76, .44), "cloth", P.RED * 1.4, Vector3(18, 0, 0), .003)
	k.ball(.22, Vector3(.32, .94, 0), "leather", Color(1.6, .98, .42), Vector3(1.2, .7, 1.2), "", 10)
	for s in [-1, 1]: k.cyl(.13, .66, Vector3(s * .48, .15, 0), "leather", P.INKY, Vector3(90, 0, 0), -1, 10)
	k.at()
	for q in [[-14.3, -.9], [-11.0, -1.3], [-7.6, -.6], [-11.2, -4.6], [-7.5, 3.5], [-14.4, 3.5]]: _tree(k, q[0], q[1], .95)
	for x in [-12.4, -10.3]: _lamp(k, x, 3.6)
	_car(k, -12.3, .05, 4, P.RED, "sedan")
	_car(k, -10.6, .1, 176, P.TEAL, "wagon")

static func _uptown(k: SetKit, parent: Node) -> void:
	_plate(k, Rect2(-14.4, -16.0, 7.2, 9.0), "tile_white", Color(1.12, .96, 1.22))
	_plate(k, Rect2(-5.5, -14.0, 5.6, 7.0), "tile_white", Color(1.12, .96, 1.22))
	for t in [[-13.3, -13.2, 1.7, 5.4, 0], [-11.1, -14.4, 1.6, 6.8, 1], [-8.8, -13.4, 1.8, 5.0, 2], [-13.4, -10.0, 1.6, 3.6, 1], [-4.2, -13.0, 1.7, 5.6, 0], [-1.6, -13.6, 1.7, 4.2, 2]]:
		_tower(k, t[0], t[1], t[2], t[3], t[4])
	# Flambé Nation: a flame on top
	_tower(k, -10.6, -9.5, 1.9, 4.2, 3)
	k.at(Vector3(-10.6, 4.4, -9.4))
	for q in [[1.0, 1.5, Color(1.9, .52, .20)], [.66, 1.02, Color(1.95, 1.05, .28)], [.34, .56, Color(1.95, 1.7, .8)]]:
		k.cut(Transform2D(0, Vector2(q[0], q[1]), 0, Vector2.ZERO) * PackedVector2Array([Vector2(-.42, 0), Vector2(.42, 0), Vector2(.58, .34), Vector2(.34, .72), Vector2(.30, .50), Vector2(.02, 1.0), Vector2(-.18, .56), Vector2(-.36, .76), Vector2(-.58, .32)]), .10, Vector3(0, .05, .1 + .08 * (1.5 - q[1])), "paint", q[2], Vector3.ZERO, "glow")
	k.at()
	_sign(k, parent, "FLAMBÉ NATION", Vector3(-10.6, 3.5, -8.5), 1.8, .34, Color(.20, .12, .14), Color(1.0, .60, .24), P.RED)
	# the civic center: steps, columns, a green dome
	k.box(Vector3(3.6, .20, 2.2), Vector3(-3.0, .12, -8.7), "concrete", Color(1.3, 1.24, 1.16))
	k.box(Vector3(3.0, 1.2, 1.5), Vector3(-3.0, .8, -9.0), "plaster", Color(1.28, 1.16, 1.0))
	for i in 6: k.cyl(.10, 1.1, Vector3(-4.2 + i * .48, .76, -8.05), "plaster", P.CREAM * 1.25, Vector3.ZERO, -1, 10)
	k.box(Vector3(3.2, .16, 1.8), Vector3(-3.0, 1.42, -8.85), "plaster", P.CREAM * 1.2)
	k.cut(PackedVector2Array([Vector2(-1.6, 0), Vector2(1.6, 0), Vector2(0, .52)]), .12, Vector3(-3.0, 1.5, -8.0), "plaster", P.CREAM * 1.2)
	k.cyl(.72, .40, Vector3(-3.0, 1.70, -9.0), "plaster", P.CREAM * 1.2, Vector3.ZERO, -1, 20)
	k.ball(.72, Vector3(-3.0, 1.88, -9.0), "paint", Color(.52, 1.0, .86), Vector3(1, .95, 1), "", 20)
	k.cyl(.05, .5, Vector3(-3.0, 2.75, -9.0), "paint", P.BRASS * 1.3, Vector3.ZERO, .01, 8)
	for x in [-13.6, -12.3, -8.0, -5.1, -.6]: _tree(k, x, -7.4, .8, Color(.95, 1.15, .9))
	_car(k, -8.3, -8.2, 90, Color(.62, .40, .72), "coupe")

static func _tower(k: SetKit, x: float, z: float, w: float, h: float, kind: int) -> void:
	var glass: Color = [Color(.52, .82, 1.05), Color(.66, .62, 1.05), Color(.50, .98, 1.0), Color(.62, .44, .60)][kind]
	k.box(Vector3(w, h, w), Vector3(x, h / 2, z), "steel", glass, Vector3.ZERO, .05)
	var rows := int(h / .42)
	var cols := int(w / .34)
	for j in rows:
		var y := .30 + (h - .4) * j / rows
		for face in 2:
			for i in cols:
				var u := -w / 2 + w * (i + .5) / cols
				var on := r.randf() < .42
				var c := LIT if on else glass * (.72 + .3 * r.randf())
				k.box(Vector3(w / cols - .07, .28, .02), Vector3(x + u, y, z + w / 2 + .01) if face == 0 else Vector3(x + w / 2 + .01, y, z + u), "steel", c, Vector3(0, face * 90, 0), .002, "glow" if on else "flat")
	k.box(Vector3(w + .10, .12, w + .10), Vector3(x, h + .02, z), "paint", glass.lightened(.4), Vector3.ZERO, .02)
	match kind:
		0:
			k.box(Vector3(w * .6, .5, w * .6), Vector3(x, h + .3, z), "steel", glass, Vector3.ZERO, .03)
			k.cyl(.03, 1.1, Vector3(x, h + 1.0, z), "steel", Color(.8, .8, .9), Vector3.ZERO, .008, 6)
		1:
			k.cut(PackedVector2Array([Vector2(-w / 2, 0), Vector2(w / 2, 0), Vector2(w / 2, .9)]), w, Vector3(x, h + .05, z), "steel", glass * 1.1)
		2: k.cyl(w * .34, .16, Vector3(x, h + .12, z), "paint", P.CREAM, Vector3.ZERO, -1, 18)

static func _oldtown(k: SetKit, parent: Node) -> void:
	_plate(k, Rect2(-24.1, -5.4, 7.7, 9.3), "sidewalk", Color(1.16, .96, .66))
	_plate(k, Rect2(-24.1, -11.0, 7.7, 4.0), "sidewalk", Color(1.16, .96, .66))
	# the Landlord's tower: taller than it needs to be, his name down the front
	k.box(Vector3(3.0, .5, 2.6), Vector3(-20.4, .25, -9.4), "block", Color(1.1, .92, .74))
	k.box(Vector3(2.3, 4.6, 2.0), Vector3(-20.4, 2.5, -9.4), "brick_dark", Color(1.75, 1.30, .92), Vector3.ZERO, .05)
	for s in [-1, 1]:
		k.box(Vector3(.36, 5.0, .36), Vector3(-20.4 + s * 1.1, 2.7, -8.45), "block", Color(1.35, 1.06, .74))
		k.cyl(.26, .6, Vector3(-20.4 + s * 1.1, 5.5, -8.45), "corrugated", Color(.62, .82, .70), Vector3.ZERO, .01, 8)
	k.box(Vector3(2.6, .22, 2.3), Vector3(-20.4, 4.86, -9.4), "paint", P.BRASS * 1.1)
	k.cyl(1.35, 1.1, Vector3(-20.4, 5.5, -9.4), "corrugated", Color(.62, .82, .70), Vector3(0, 45, 0), .2, 4)
	k.cyl(.50, .10, Vector3(-20.4, 4.2, -8.36), "paint", P.BRASS * 1.2, Vector3(90, 0, 0), -1, 20)
	k.cyl(.42, .12, Vector3(-20.4, 4.2, -8.35), "paint", Color(1.7, 1.5, 1.0), Vector3(90, 0, 0), -1, 20, "glow")
	k.box(Vector3(.05, .32, .02), Vector3(-20.4, 4.32, -8.27), "paint", P.INKY, Vector3.ZERO, .002, "flat")
	k.box(Vector3(.24, .05, .02), Vector3(-20.30, 4.2, -8.27), "paint", P.INKY, Vector3.ZERO, .002, "flat")
	k.box(Vector3(.86, 2.7, .05), Vector3(-20.4, 2.2, -8.36), "cloth", PLUM * 1.7, Vector3.ZERO, .004)
	_word(parent, "R\nE\nN\nT", Vector3(-20.4, 2.25, -8.30), 92, P.MUSTARD * 1.1, Color(.22, .08, .26))
	for s in [-1, 1]:
		for j in 6: _pane(k, Vector3(-20.4 + s * .68, .95 + j * .58, -8.38), Vector2(.22, .34), r.randf() < .55, Color(.9, .7, .5))
	# porch houses, no two the same, and somebody's garage sale
	var i := 0
	for q in [[-23.0, -2.9], [-20.6, -3.1], [-18.1, -2.8], [-23.0, 1.9], [-18.0, 2.0]]:
		var c: Color = [Color(1.25, .86, .62), Color(.86, 1.05, .92), Color(1.28, 1.12, .78), Color(1.0, .80, .86), Color(.92, .96, 1.12)][i]
		_house(k, q[0], q[1], 1.75, 1.5, 1.35, "siding", c, P.CREAM, .6, "gable", [Color(.62, .34, .28), Color(.40, .44, .46), Color(.56, .40, .30), Color(.44, .36, .46), Color(.62, .38, .30)][i])
		k.box(Vector3(1.75, .06, .6), Vector3(q[0], .78, q[1] + 1.0), "planks", P.CREAM, Vector3(12, 0, 0), .006)
		for s in [-1, 1]: k.box(Vector3(.06, .74, .06), Vector3(q[0] + s * .78, .38, q[1] + 1.22), "paint", P.CREAM, Vector3.ZERO, .004)
		k.box(Vector3(1.7, .12, .6), Vector3(q[0], .07, q[1] + 1.0), "planks", Color(1.1, .9, .72))
		i += 1
	for t in [[-21.3, 1.4, P.RED], [-19.9, 1.5, P.TEAL], [-20.6, 2.5, P.MUSTARD]]:
		k.box(Vector3(.9, .06, .46), Vector3(t[0], .36, t[1]), "cloth", t[2] * 1.4, Vector3(0, r.randf_range(-12, 12), 0), .004)
		k.box(Vector3(.84, .30, .40), Vector3(t[0], .18, t[1]), "cloth", t[2] * 1.1, Vector3.ZERO, .004)
		for j in 4: k.box(Vector3(.12, .14, .12), Vector3(t[0] - .3 + j * .2, .46, t[1]), "paint", [P.CREAM, P.RED, P.LEAF, P.BRASS][(j + i) % 4] * 1.2, Vector3(0, j * 30, 0), .01)
	k.box(Vector3(.05, .9, .05), Vector3(-20.6, .45, 3.3), "planks", Color(1, .8, .7))
	_sign(k, parent, "SALE", Vector3(-20.6, .95, 3.34), .84, .40, P.CREAM * 1.2, P.RED, P.RED)
	for q in [[-24.0, -.4], [-21.8, -.6], [-19.3, -.7], [-17.0, -.3], [-22.9, -10.0], [-22.5, -7.7], [-18.0, -9.9], [-17.4, -7.6], [-24.0, 3.7]]: _tree(k, q[0], q[1], r.randf_range(1.0, 1.35), Color(1.55, 1.10, .62) if r.randf() < .5 else Color(1.2, 1.1, .74))

static func _eastside(k: SetKit, parent: Node) -> void:
	_plate(k, Rect2(-5.5, -5.4, 8.8, 9.3), "sidewalk", Color(.62, 1.16, 1.10))
	# the parking garage with the Pit under it
	for j in 4:
		k.box(Vector3(3.1, .22, 2.3), Vector3(-3.6, .22 + j * .62, -3.7), "concrete", Color(1.22, 1.16, 1.14), Vector3.ZERO, .02)
		k.box(Vector3(3.1, .20, .08), Vector3(-3.6, .44 + j * .62, -2.56), "concrete", Color(1.34, 1.28, 1.24), Vector3.ZERO, .01)
		if j < 3:
			k.box(Vector3(2.9, .40, 2.0), Vector3(-3.6, .53 + j * .62, -3.75), "paint", Color(.30, .26, .34), Vector3.ZERO, .01)
			for i in 4: k.box(Vector3(.12, .42, .12), Vector3(-4.95 + i * .9, .53 + j * .62, -2.7), "concrete", Color(1.2, 1.12, 1.1), Vector3.ZERO, .01)
	for q in [[-4.4, P.RED, 90], [-3.4, P.MUSTARD, 90], [-2.6, P.TEAL, 270]]: 
		var keep := k.xf
		k.at(Vector3(q[0], 2.19, -3.7), q[2], S * .9)
		PlacesLots.car(k, Vector3.ZERO, 0, q[1] * 1.3, "sedan", 0)
		k.xf = keep
	_sign(k, parent, "THE PIT", Vector3(-3.6, 1.36, -2.42), 1.7, .50, Color(.16, .12, .16), Color(1.0, .34, .26), P.RED)
	k.box(Vector3(.7, .7, .10), Vector3(-5.1, 2.9, -2.7), "paint", Color(.30, .50, .95), Vector3(-14, 0, 0))
	_word(parent, "P", Vector3(-5.1, 2.92, -2.62), 96, P.CREAM, Color(.10, .16, .36), Vector3(-14, 0, 0))
	# Price Pharaoh: sandstone, a pyramid on the roof, the lot
	k.box(Vector3(3.5, 1.15, 2.0), Vector3(1.1, .58, -3.7), "stucco", Color(1.55, 1.20, .72))
	k.box(Vector3(3.7, .18, 2.2), Vector3(1.1, 1.2, -3.7), "paint", P.TEAL * 1.2)
	k.cyl(1.35, 1.35, Vector3(1.1, 1.95, -3.8), "stucco", Color(1.75, 1.36, .74), Vector3(0, 45, 0), .02, 4)
	for s in [-1, 1]: k.cyl(.17, 1.1, Vector3(1.1 + s * 1.5, .58, -2.6), "stucco", Color(1.6, 1.1, .6), Vector3.ZERO, .22, 10)
	k.box(Vector3(1.0, .62, .04), Vector3(1.1, .34, -2.68), "steel", LIT, Vector3.ZERO, .002, "glow")
	_sign(k, parent, "PRICE PHARAOH", Vector3(1.1, 1.16, -2.52), 2.5, .40, Color(.16, .42, .42), P.MUSTARD * 1.15)
	_plate(k, Rect2(-.6, -2.3, 3.7, 2.4), "asphalt", ROAD * 1.1, .035)
	for i in 6: k.box(Vector3(.05, .01, .9), Vector3(-.3 + i * .62, .05, -1.0), "paint", P.CREAM, Vector3.ZERO, .001, "flat")
	_car(k, .02, -1.0, 90, P.MUSTARD, "minivan")
	_car(k, 1.26, -1.0, 90, P.RED, "sedan")
	_car(k, 2.5, -1.0, 270, Color(.6, .7, .9), "wagon")
	# Little Lambs: the blue house with the plum roof, a slide, a sheep on a plinth
	_house(k, .95, 1.6, 2.6, 1.5, 1.15, "siding", Color(.74, 1.02, 1.18), P.CREAM, .8, "gable", Color(.56, .30, .56))
	_sign(k, parent, "LITTLE LAMBS", Vector3(.95, 1.12, 2.46), 1.7, .30, Color(.40, .22, .50), P.CREAM)
	_plate(k, Rect2(-4.8, .4, 3.9, 3.3), "grass", Color(1.35, 1.35, .95), .035)
	for q in [[-4.8, .4, -.9, .4], [-4.8, 3.7, -.9, 3.7], [-4.8, .4, -4.8, 3.7]]:
		var a := Vector3(q[0], .16, q[1]); var b := Vector3(q[2], .16, q[3])
		var n := int(a.distance_to(b) / .22)
		for j in n + 1: k.box(Vector3(.09, .32, .04), a.lerp(b, float(j) / n), "paint", [P.CREAM, P.RED, P.TEAL, P.MUSTARD][j % 4] * 1.2, Vector3.ZERO, .004)
	for s in [-1, 1]: k.tube([Vector3(-3.9, 0, 1.6 + s * .3), Vector3(-3.9, 1.0, 1.6), Vector3(-2.7, 1.0, 1.6), Vector3(-2.7, 0, 1.6 + s * .3)], .035, "paint", P.TEAL * 1.3, 6)
	for x in [-3.6, -3.0]:
		k.box(Vector3(.26, .04, .16), Vector3(x, .34, 1.6), "paint", P.RED * 1.3)
		for s in [-1, 1]: k.tube([Vector3(x + s * .1, 1.0, 1.6), Vector3(x + s * .1, .34, 1.6)], .012, "steel", P.INKY, 4)
	k.box(Vector3(.42, .06, 1.3), Vector3(-1.7, .52, 2.4), "paint", P.MUSTARD * 1.4, Vector3(36, 0, 0), .01)
	k.box(Vector3(.46, .90, .42), Vector3(-1.7, .46, 1.65), "paint", PLUM * 1.2, Vector3.ZERO, .02)
	k.at(Vector3(-3.3, 0, 2.9), 0, .42)
	PlacesLots.statue(k, Vector3.ZERO, 0, 1.0)
	k.at()
	for q in [[-5.0, -.7], [-2.2, -.7], [3.0, .5], [3.0, 3.5], [-.6, 3.6]]: _tree(k, q[0], q[1], .95, Color(1.0, 1.25, .86))

static func _strip(k: SetKit, parent: Node) -> void:
	_plate(k, Rect2(-20.2, 5.7, 15.6, 6.6), "asphalt", Color(.62, .38, .92), .036)
	for q in [[-17.4, PlacesStrip.PINK], [-14.0, PlacesStrip.CYAN], [-11.2, PlacesStrip.HOT], [-8.4, PlacesStrip.AMBER], [-6.0, PlacesStrip.CYAN]]:  # what the signs do to the wet road
		for j in 4: k.blot(.9 - j * .16, .10, Vector3(q[0] + .2 * sin(j * 2.0), .045, 10.4 + j * .36), q[1] * .55, "paint", j + int(q[0] * -3), .3, 14)
	var n := 0
	for b in [[-18.4, 2.2, 1.5, Color(.92, .52, .98)], [-15.6, 2.6, 1.8, Color(.62, .56, 1.2)], [-12.3, 3.2, 2.0, Color(.86, .40, .86)], [-9.0, 2.4, 1.6, Color(.46, .70, 1.25)], [-6.2, 2.0, 1.5, Color(.98, .56, .62)]]:
		k.box(Vector3(b[1], b[2], 1.6), Vector3(b[0], b[2] / 2, 8.6), "brick_dark" if n % 2 == 0 else "stucco", b[3] * (1.5 if n % 2 == 0 else 1.0), Vector3.ZERO, .04)
		k.box(Vector3(b[1] + .1, .12, 1.7), Vector3(b[0], b[2], 8.6), "paint", b[3].darkened(.25))
		k.box(Vector3(b[1] - .16, .06, 1.44), Vector3(b[0], b[2] + .06, 8.6), "gravel", Color(.34, .24, .52), Vector3.ZERO, .004)
		k.box(Vector3(b[1] * .92, 1.25, .08), Vector3(b[0], b[2] + .66, 9.38), "paint", Color(.24, .13, .36), Vector3.ZERO, .02)
		k.box(Vector3(b[1] * .7, .5, .04), Vector3(b[0], .36, 9.42), "steel", [PlacesStrip.PINK, PlacesStrip.CYAN, PlacesStrip.HOT, PlacesStrip.CYAN, PlacesStrip.AMBER][n] * .9, Vector3.ZERO, .002, "glow")
		for i in int(b[1] / .16): PlacesStrip._bulb(k, Vector3(b[0] - b[1] / 2 + .08 + i * .16, .72, 9.46), .035)
		n += 1
	PlacesStrip._tubes(k, [PlacesStrip._heart(.62)], Vector3(-18.4, 2.18, 9.46), PlacesStrip.PINK, .06)
	for t in PlacesStrip._taco(): PlacesStrip._tubes(k, t, Vector3(-15.6, 2.02, 9.46), PlacesStrip.LIME if t == PlacesStrip._taco()[1] else PlacesStrip.AMBER, .07, .72)
	PlacesStrip._tubes(k, PlacesStrip._fist(), Vector3(-13.2, 2.78, 9.46), PlacesStrip.HOT, .08, .74)
	PlacesStrip._tubes(k, PlacesStrip._word("K.O.", .78), Vector3(-12.55, 2.25, 9.46), PlacesStrip.PINK, .07)
	PlacesStrip._tubes(k, PlacesStrip._word("BAR", .80), Vector3(-10.0, 1.86, 9.46), PlacesStrip.CYAN, .07)
	PlacesStrip._tubes(k, PlacesStrip._word("TACOS", .42), Vector3(-7.02, 1.95, 9.46), PlacesStrip.AMBER, .045)
	_car(k, -16.9, 11.0, 0, Color(1.2, .8, .16), "sedan")
	_car(k, -7.7, 11.2, 180, Color(1.2, .8, .16), "sedan")
	for x in [-19.6, -14.0, -10.6, -7.5]: _lamp(k, x, 10.0)

# ---------------------------------------------------------------- out of town
static func _country(k: SetKit) -> void:
	var bank := _smooth(BANK)
	# the railway, over the river and far away
	_way(k, [Vector2(-40, -18.4), Vector2(40, -18.4)], 1.3, .03, Color(.96, .84, .78), "gravel")
	for i in 90: k.box(Vector3(.16, .05, 1.0), Vector3(-36 + i * .8, .07, -18.4), "planks", Color(.8, .62, .54), Vector3.ZERO, .004, "flat")
	for s in [-1, 1]: k.box(Vector3(74, .07, .07), Vector3(0, .12, -18.4 + s * .30), "steel", Color(1.0, .9, .9), Vector3.ZERO, .004, "flat")
	for i in 6:
		k.box(Vector3(1.9, .74, .78), Vector3(-1.5 + i * 2.1, .56, -18.4), "corrugated" if i else "paint", [P.RED, P.MUSTARD, P.TEAL, P.RED, Color(.8, .6, .5), P.TEAL][i] * 1.25, Vector3.ZERO, .04)
	# fields, a farm and woods over the river
	var i := 0
	for q in [[13.5, -9, 5.5, 4.2, -8], [20.4, -9.6, 6, 4.4, -4], [13.8, -.6, 5.6, 3.6, 4], [21, -1.6, 6.2, 5.0, 6], [15.0, 9.6, 6.5, 4.2, 3], [23, 8, 6, 5, 9], [-31, -8, 5, 6, 3], [-31, 3, 5, 7, -4]]:
		var c: Color = [Color(1.5, 1.24, .60), Color(.92, 1.10, .62), Color(1.30, 1.36, .70), Color(1.55, 1.05, .56)][i % 4]
		k.box(Vector3(q[2], .05, q[3]), Vector3(q[0], .03, q[1]), "grass", c, Vector3(0, q[4], 0), .004, "flat")
		var b := Basis(Vector3.UP, deg_to_rad(q[4]))
		for j in int(q[3] / .5): k.box(Vector3(q[2] - .3, .10, .14), Vector3(q[0], .07, q[1]) + b * Vector3(0, 0, -q[3] / 2 + .3 + j * .5), "grass", c * .80, Vector3(0, q[4], 0), .01, "flat")
		i += 1
	_house(k, 17.2, 5.2, 2.2, 1.6, 1.5, "siding", Color(1.5, .50, .40), P.CREAM, .3, "gable", Color(.46, .40, .44))
	k.cyl(.5, 2.4, Vector3(19.2, 1.2, 5.0), "corrugated", Color(1.0, .96, .98), Vector3.ZERO, -1, 14)
	k.ball(.5, Vector3(19.2, 2.4, 5.0), "paint", Color(1.3, .6, .5), Vector3(1, .7, 1), "", 14)
	for q in [[-30, -25, 7, 5, 4], [-19, -26, 8, 5, -5], [-6, -27, 7, 6, 3], [3.5, -26, 6, 5, -4], [24, -24, 8, 6, 6], [33, -14, 7, 6, -3], [32, 0, 6, 7, 4]]:
		k.box(Vector3(q[2], .05, q[3]), Vector3(q[0], .03, q[1]), "grass", [Color(1.5, 1.14, .56), Color(.96, 1.04, .60), Color(1.34, 1.22, .66)][(i + 1) % 3], Vector3(0, q[4], 0), .004, "flat")
		i += 1
	var woods := func(x0: float, x1: float, z0: float, z1: float, n: int) -> void:  # trees keep off the roads, the rails and the water
		for j in n:
			var x := r.randf_range(x0, x1)
			var z := r.randf_range(z0, z1)
			if absf(z - 4.75) < 1.7 or absf(z + 18.4) < 1.6: continue
			var wet := false
			for q in bank: wet = wet or Vector2(x, z).distance_to(q) < 3.4
			if not wet: _tree(k, x, z, r.randf_range(.9, 1.6), [Color(1.0, 1.0, .68), Color(1.55, .92, .46), Color(1.25, 1.06, .62), Color(.80, .96, .74)][r.randi() % 4] * r.randf_range(.9, 1.15))
	woods.call(10.6, 38, -16, 18, 70)
	woods.call(-40, -26.8, -17, 18, 46)
	woods.call(-28, 4, 13.6, 19, 34)
	woods.call(-1.5, 3.2, 6.4, 13, 9)
	woods.call(-40, 40, -40, -21, 90)
	woods.call(-6, 3.5, -17, -15, 7)
	for j in 26: _tree(k, -42 + j * 3.4 + r.randf_range(-1, 1), -41 + r.randf_range(-2, 2), r.randf_range(2.2, 3.4), Color(.86, .82, .78))
	for q in [[-34, -52, 16, 7], [-10, -54, 18, 9], [14, -52, 15, 6], [38, -53, 20, 10]]:  # hills
		k.ball(1.0, Vector3(q[0], -1.5, q[1]), "grass", Color(1.05, .80, .92), Vector3(q[2], q[3], 6), "", 26)
