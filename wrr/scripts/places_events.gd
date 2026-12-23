class_name PlacesEvents
## Places a story sets up for a day: the 7:05 bus, Vic's side of the street, the cook-off, the garage sale.
## Built with SetKit like scripts/places.gd. Set dressing only: the rules never read any of it.

const P := preload("res://scripts/prop_shapes.gd")
const W := Places.W
const BACK := Places.BACK
const PLUM := Color(.42, .26, .46)
const GOLD := Color(1.25, .92, .36)
const HOT := Color(1.12, .20, .16)
const SKIN := [Color(1.35, .98, .76), Color(.88, .58, .42), Color(1.5, 1.16, .96), Color(.66, .42, .32)]

static func light(parent: Node3D, kind: String) -> void:
	match kind:
		"bus":  # low sun through the windows, the bus's own tubes on the riders
			Look.world(parent, Color(.98, .80, .62), Color(.88, .82, .84), .62)
			Look.sun(parent, -52, 24, Color(1, .92, .78), .85)
			Look.lamp(parent, Vector3(-1.5, 3.0, -3.1), Color(1, .78, .42), 1.3, 3.6)
		"vic_street", "cookoff":
			Look.world(parent, Color(.55, .75, .95), Color(.85, .85, .9), .65)
			Look.sun(parent, -50, 30, Color(1, .95, .85), 1.1)
		_:
			Look.world(parent, Color(.60, .80, .98), Color(.88, .88, .88), .66)
			Look.sun(parent, -52, 28, Color(1, .95, .82), 1.1)

## Lettering lying on something, at any angle, unlit so it reads on a phone.
static func _word(parent: Node, text: String, p: Vector3, px: int, ink: Color, edge: Color, rot := Vector3.ZERO, outline := 6) -> Label3D:
	var l := Look.label(parent, text, p, px, ink)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.rotation_degrees = rot
	l.outline_size = outline
	l.outline_modulate = edge
	l.shaded = false
	l.line_spacing = -px * .28
	return l

static func _ring(r: float, n := 20) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n:
		o.append(Vector2(cos(TAU * i / n), sin(TAU * i / n)) * r)
	return o

# ---------------------------------------------------------------- the 7:05
const BUS_STEP := 2.3    ## one window and its pillar
const BUS_FACE := -5.05  ## the inside of the far wall
const BUS_NOSE := 10.3   ## where the bus stops and the morning starts

## The inside of the 7:05, near side cut away: a long bendy bus with one good seat.
static func bus(k: SetKit, parent: Node) -> void:
	_bus_town(k)
	_bus_floor(k)
	_bus_wall(k, parent)
	for x in [-18.0, -16.2, -14.4, -12.6, -10.9, -5.9, -4.15, 1.35, 3.1, 4.85]:
		_bus_pair(k, Vector3(x, 0, -4.28), 62, Color(.44, .50, .86) if int(absf(x * 10)) % 3 else Color(.40, .46, .80))
	_bus_window_seat(k, parent, Vector3(-1.5, 0, -4.25))
	_bus_driver(k, parent)
	# poles, the rail and its straps
	for x in [-16.8, -13.2, -6.75, -3.15, .35, 3.95]:
		k.cyl(.036, 4.5, Vector3(x, 2.25, -3.52), "steel", P.MUSTARD * 1.35, Vector3.ZERO, -1, 9)
		k.lathe([Vector2(.10, 0), Vector2(.10, .03), Vector2(.05, .08)], Vector3(x, 0, -3.52), "steel", Color(.8, .8, .85), Vector3.ZERO, 12)
		for y in [1.05, 3.12]:
			k.cyl(.052, .13, Vector3(x, y, -3.52), "paint", Color(.34, .34, .40), Vector3.ZERO, -1, 9)
		k.box(Vector3(.10, .15, .07), Vector3(x, 1.42, -3.47), "paint", HOT, Vector3.ZERO, .02)  # the stop button on it
		k.box(Vector3(.05, .05, .03), Vector3(x, 1.42, -3.43), "paint", P.CREAM, Vector3.ZERO, .004)
	k.mark("grab_poles", Vector3(.35, 1.6, -3.52))
	for seg in [[-W, -9.7], [-7.3, 6.5]]:
		k.tube([Vector3(seg[0], 3.12, -3.52), Vector3(seg[1], 3.12, -3.52)], .032, "steel", P.MUSTARD * 1.35, 8)
	for i in 28:
		var x := -17.6 + i * .86
		if (x > -9.9 and x < -7.2) or x > 6.2 or (x > -2.6 and x < -.5):
			continue
		var sway := 7.0 + 5.0 * sin(i * 2.3)  # all leaning into the same corner
		k.at(Vector3(x, 3.12, -3.52))
		var tip := Vector3(sin(deg_to_rad(sway)), -cos(deg_to_rad(sway)), 0)
		k.box(Vector3(.045, .34, .014), tip * .17, "cloth", Color(.42, .36, .40), Vector3(0, 0, sway), .003)
		var c := tip * .46
		k.tube([c + Vector3(0, .12, 0), c + Vector3(-.10, -.07, 0), c + Vector3(.10, -.07, 0), c + Vector3(0, .12, 0)], .017, "paint", P.CREAM, 6)
	k.at()

## What the windows look out on: flats, painted small, so the town looks a long way off.
static func _bus_town(k: SetKit) -> void:
	for i in 5:  # a sunrise in five coats
		k.box(Vector3(46, .62, .02), Vector3(0, .85 + i * .60, -8.0 - i * .01), "plaster", [Color(1.95, 1.42, .92), Color(1.95, 1.30, .92), Color(1.72, 1.16, 1.02), Color(1.30, 1.08, 1.22), Color(1.0, 1.10, 1.45)][i], Vector3.ZERO, .002, "glow")
	k.cut(_ring(.46, 24), .01, Vector3(.55, 1.72, -7.94), "paint", Color(2.0, 1.75, 1.15), Vector3.ZERO, "glow")
	for q in [[-11.5, 2.5, 1.1], [-5.2, 2.72, .9], [2.8, 2.6, 1.2], [6.2, 2.8, .8]]:  # clouds
		for j in 3:
			k.box(Vector3(q[2] * [.6, 1.0, .5][j], .07, .01), Vector3(q[0] + [-.2, .1, .4][j] * q[2], q[1] + j * .075, -7.93), "paint", Color(2.0, 1.72, 1.5), Vector3.ZERO, .003, "glow")
	var r := RandomNumberGenerator.new()
	r.seed = 705
	for row in 2:
		var x := -21.0
		while x < 22.0:
			var w := r.randf_range(.55, 1.15) * (1.0 if row else 1.4)
			var h := r.randf_range(.55, 1.15) + (.0 if row else .55)
			var c: Color = [[Color(1.35, .92, .90), Color(1.22, .86, .98), Color(1.42, 1.0, .86)], [Color(.72, .42, .42), Color(.44, .50, .60), Color(.86, .62, .40), Color(.50, .40, .56)]][row][r.randi() % (3 if row == 0 else 4)]
			var y0 := .55
			var z := -7.5 + row * .55
			k.box(Vector3(w, h, .02), Vector3(x + w / 2, y0 + h / 2, z), "paint", c, Vector3.ZERO, .003, "flat")
			k.box(Vector3(w + .06, .05, .02), Vector3(x + w / 2, y0 + h, z + .02), "paint", c.darkened(.35), Vector3.ZERO, .003, "flat")
			if row == 1:
				for j in int(w / .24):
					for l in int((h - .3) / .24):
						if r.randf() < .8:
							k.box(Vector3(.10, .13, .01), Vector3(x + .16 + j * .24, y0 + .42 + l * .24, z + .025), "paint", Color(1.9, 1.5, .8) if r.randf() < .3 else c.darkened(.45), Vector3.ZERO, .002, "flat")
				k.box(Vector3(w * .8, .09, .02), Vector3(x + w / 2, y0 + .27, z + .03), "paint", [P.RED, P.TEAL, P.CREAM, P.MUSTARD][r.randi() % 4], Vector3.ZERO, .002, "flat")
			x += w + r.randf_range(-.02, .10)
	k.box(Vector3(46, .10, .02), Vector3(0, .62, -6.85), "paint", Color(1.1, .95, .92), Vector3.ZERO, .002, "flat")

static func _bus_floor(k: SetKit) -> void:
	k.floor_(Vector2(W * 2, 12), Vector3(0, -.55, 3.0), "asphalt", Color(1.05, 1.0, 1.05))
	var c := (BUS_NOSE - W) / 2
	var w := BUS_NOSE + W
	k.floor_(Vector2(w, 9.0), Vector3(c, 0, -.6), "lino", Color(.92, .98, 1.04))
	k.floor_(Vector2(w, 3.7), Vector3(c, .004, .1), "leather", Color(.62, .62, .74))          # the aisle: black rubber once
	for i in 15:
		k.box(Vector3(w, .010, .045), Vector3(c, .008, -1.55 + i * .236), "leather", Color(.44, .44, .54) if i % 2 else Color(.80, .78, .88), Vector3.ZERO, .002, "flat")
	for z in [-1.80, 2.0]:
		k.box(Vector3(w, .010, .10), Vector3(c, .009, z), "paint", P.MUSTARD * 1.15, Vector3.ZERO, .002, "flat")
	k.box(Vector3(w, .16, .16), Vector3(c, -.02, 3.95), "paint", P.CREAM)                          # where the near side was sawn off
	k.box(Vector3(w, .50, .10), Vector3(c, -.34, 3.98), "paint", P.TEAL)
	# the bend: a turntable under the bellows
	k.cyl(2.05, .014, Vector3(-8.5, .008, .1), "steel", Color(.62, .62, .72), Vector3.ZERO, -1, 40, "flat")
	k.cyl(1.90, .016, Vector3(-8.5, .010, .1), "steel", Color(.92, .92, 1.0), Vector3.ZERO, -1, 40, "flat")
	k.cyl(.22, .020, Vector3(-8.5, .012, .1), "steel", Color(.5, .5, .58), Vector3.ZERO, -1, 16, "flat")
	for i in 26:  # its tread
		var a := i * 2.4
		var q := Vector3(cos(a), 0, sin(a)) * (.38 + 1.35 * sqrt(i / 26.0))
		k.box(Vector3(.20, .008, .05), Vector3(-8.5, .022, .1) + q, "paint", Color(.52, .52, .60), Vector3(0, 45 if i % 2 else -45, 0), .002, "flat")
	for s in [-1, 1]:
		k.box(Vector3(.12, .010, 8.6), Vector3(-8.5 + s * 1.22, .006, -.7), "paint", P.INKY * 1.3, Vector3.ZERO, .002, "flat")
	# the sun, lying down through the windows
	for i in range(-4, 5):
		var x := -1.5 + i * BUS_STEP
		if i == -3:
			continue
		k.at(Vector3(x, .024, 0))
		var v := PackedVector2Array([Vector2(-.55, 3.35), Vector2(.75, 3.35), Vector2(2.0, 1.0), Vector2(.55, 1.0)])
		k.cut(v, .004, Vector3.ZERO, "leather", Color(1.18, .98, .72) if i else Color(1.6, 1.25, .78), Vector3(-90, 0, 0), "flat")
	k.at()
	# a year of mornings: gum, coffee, transfers, somebody's paper
	for i in 13:
		k.blot(.05 + .02 * (i % 3), .045, Vector3(-9.5 + i * 1.53, .026, -2.4 + 5.2 * absf(sin(i * 2.7))), [Color(1.2, .8, .95), Color(.5, .5, .58), Color(.9, 1.1, .9)][i % 3], "lino", i, .3, 9)
	k.blot(.75, .22, Vector3(1.6, .027, 1.2), Color(.62, .42, .30), "lino", 5, .45)
	k.blot(.28, .10, Vector3(2.7, .027, 1.45), Color(.62, .42, .30), "lino", 9, .4)
	k.lathe([Vector2(.001, -.09), Vector2(.05, -.09), Vector2(.07, .09), Vector2(.001, .09)], Vector3(.85, .075, 1.15), "paint", P.CREAM, Vector3(90, 60, 0), 12)
	for i in 12:
		k.box(Vector3(.15, .006, .075), Vector3(-6.6 + i * 1.27, .028, -2.9 + 5.9 * absf(sin(i * 1.9 + 1))), "paint", [P.CREAM, P.CREAM, Color(.95, .62, .52), P.MUSTARD][i % 4] * 1.1, Vector3(0, i * 67, 0), .002, "flat")
	for q in [[4.6, 2.75, 20], [4.95, 2.6, -14]]:
		k.box(Vector3(.62, .008, .42), Vector3(q[0], .028 + q[2] * .0002, q[1]), "paint", P.CREAM * 1.08, Vector3(0, q[2], 0), .002, "flat")
		for j in 5:
			k.box(Vector3(.46, .004, .022), Vector3(q[0], .036 + q[2] * .0002, q[1] - .02) + Vector3(0, 0, -.12 + j * .065).rotated(Vector3.UP, deg_to_rad(q[2])), "paint", Color(.45, .43, .48), Vector3(0, q[2], 0), .002, "flat")

static func _bus_wall(k: SetKit, parent: Node) -> void:
	var f := BUS_FACE
	var enamel := Color(.44, .74, .72)
	for i in range(-8, 6):
		var x := -1.5 + i * BUS_STEP
		if i == -3:
			continue
		var w := BUS_STEP
		if x + w / 2 > BUS_NOSE:
			w = BUS_NOSE - (x - w / 2)
			x = BUS_NOSE - w / 2
		k.box(Vector3(w, 1.42, .16), Vector3(x, .71, f - .08), "paint", enamel, Vector3.ZERO, .02)
		k.box(Vector3(w - .24, .62, .03), Vector3(x, .82, f + .01), "paint", enamel * .90, Vector3.ZERO, .012)   # kick panel
		k.box(Vector3(w, .10, .04), Vector3(x, 1.30, f + .02), "paint", P.MUSTARD, Vector3.ZERO, .008)
		k.box(Vector3(w, .30, .34), Vector3(x, .14, f + .10), "corrugated", Color(.80, .80, .86), Vector3.ZERO, .02)  # the heater nobody can turn off
		k.box(Vector3(w, .42, .16), Vector3(x, 3.32, f - .08), "paint", P.CREAM, Vector3.ZERO, .02)
		for s in [-1, 1]:  # pillars
			k.box(Vector3(.17, 1.75, .18), Vector3(x + s * (w / 2 - .08), 2.27, f - .05), "paint", P.CREAM * .97, Vector3.ZERO, .03)
		var gx := w - .34
		k.box(Vector3(gx + .06, .08, .14), Vector3(x, 1.47, f - .02), "steel", Color(.95, .95, 1.0), Vector3.ZERO, .015)
		k.box(Vector3(gx + .06, .07, .10), Vector3(x, 3.07, f - .03), "steel", Color(.95, .95, 1.0), Vector3.ZERO, .015)
		k.box(Vector3(gx, .05, .06), Vector3(x, 2.62, f - .05), "steel", Color(.85, .85, .92), Vector3.ZERO, .01)   # the bit that slides, or doesn't
		for s in [-1, 1]:
			k.box(Vector3(.05, 1.62, .06), Vector3(x + s * gx / 2, 2.27, f - .05), "paint", P.INKY, Vector3.ZERO, .006)
		if i != 0:
			for s in [-.30, -.10]:  # a shine on the glass
				k.cut(PackedVector2Array([Vector2(-.03, -.5), Vector2(.03, -.5), Vector2(.36, .5), Vector2(.30, .5)]), .004, Vector3(x + s * gx, 2.05, f - .10), "paint", Color(1.7, 1.6, 1.55), Vector3.ZERO, "flat")
	# the pull cord, sagging from pillar to pillar
	for i in range(-8, 5):
		var x := -1.5 + (i - .5) * BUS_STEP
		if i == -3 or x + BUS_STEP > 7.0:
			continue
		k.tube([Vector3(x, 3.02, f + .09), Vector3(x + BUS_STEP * .5, 2.90, f + .10), Vector3(x + BUS_STEP, 3.02, f + .09)], .012, "paint", Color(1.25, 1.1, .4), 5, "flat")
		k.box(Vector3(.05, .07, .07), Vector3(x, 3.02, f + .07), "steel", Color(.7, .7, .76), Vector3.ZERO, .01)
	# the bellows
	for i in 9:
		var x := -9.55 + i * .2625
		k.box(Vector3(.26, 4.7, .26), Vector3(x, 2.3, f + .02 + .06 * (i % 2)), "leather", Color(.42, .42, .50) if i % 2 else Color(.30, .30, .38), Vector3(0, 45, 0), .03)
	for s in [-1, 1]:
		k.box(Vector3(.14, 4.7, .42), Vector3(-8.5 + s * 1.20, 2.3, f + .10), "steel", Color(.85, .85, .92), Vector3.ZERO, .03)
		k.tube([Vector3(-8.5 + s * 1.05, .95, f + .42), Vector3(-8.5, .90, f + .50)], .035, "steel", P.MUSTARD * 1.35, 8)
	k.box(Vector3(2.3, .5, .5), Vector3(-8.5, 4.55, f + .4), "leather", Color(.34, .34, .42))
	# the cove: ad cards all the way down, tubes above them
	var ads := [["", 0], ["", 1], ["", 2], ["", 3], ["PAWN & ORDER\nWE KNOW IT'S NOT YOURS", 4], ["", 0], ["TEETH · CASH ONLY\nNOW WITH CHAIRS", 5], ["RIDE THE 7\nYOU LIVE HERE NOW", 1], ["SUED? SAME.\nHUFF, PUFF & EVICT", 2], ["", 3], ["", 5], ["", 0], ["", 4], ["", 2]]
	for i in range(-8, 5):
		var x := -1.5 + i * BUS_STEP
		if i == -3 or x > 6.0:
			continue
		var t := Transform3D(SetKit._rot(Vector3(24, 0, 0)), Vector3(x, 3.93, f + .20))
		k.xf = t
		k.box(Vector3(BUS_STEP, .92, .06), Vector3.ZERO, "paint", P.CREAM * .92, Vector3.ZERO, .01)
		var ad: Array = ads[i + 8]
		var bg: Color = [P.RED, P.MUSTARD, PLUM, P.TEAL, Color(.26, .40, .34), Color(.96, .92, .82)][ad[1]]
		var fg: Color = [P.CREAM, P.INKY, P.MUSTARD, P.CREAM, P.MUSTARD, P.RED][ad[1]]
		k.box(Vector3(2.02, .72, .03), Vector3(0, 0, .035), "paint", bg, Vector3.ZERO, .006)
		if ad[0] != "":
			var lines: PackedStringArray = ad[0].split("\n")
			var a := _word(parent, lines[0], t * Vector3(0, .12, .06), 46, fg, bg.darkened(.5), Vector3(24, 0, 0))
			a.shaded = false
			_word(parent, lines[1], t * Vector3(0, -.18, .06), 25, fg, bg.darkened(.5), Vector3(24, 0, 0), 4)
		else:
			_ad_picture(k, ad[1], fg, bg)
	k.at()
	for seg in [[-W, -9.75], [-7.25, BUS_NOSE]]:
		var c: float = (seg[0] + seg[1]) / 2
		k.box(Vector3(seg[1] - seg[0], .10, .10), Vector3(c, 3.50, f + .06), "steel", Color(.9, .9, .96), Vector3.ZERO, .02)
		k.box(Vector3(seg[1] - seg[0], .09, .22), Vector3(c, 4.42, f + .56), "paint", Color(1.9, 1.85, 1.65), Vector3.ZERO, .003, "glow")
		k.box(Vector3(seg[1] - seg[0], .30, 1.5), Vector3(c, 4.68, f + .90), "paint", P.CREAM, Vector3.ZERO, .04)
	# STOP REQUESTED, lit since March
	k.box(Vector3(1.72, .46, .18), Vector3(4.15, 3.72, f + .78), "paint", P.INKY, Vector3.ZERO, .03)
	k.box(Vector3(1.60, .34, .02), Vector3(4.15, 3.72, f + .88), "paint", Color(.62, .10, .08), Vector3.ZERO, .004, "glow")
	for s in [-1, 1]:
		k.box(Vector3(.05, .5, .05), Vector3(4.15 + s * .7, 4.15, f + .76), "steel", Color(.7, .7, .76), Vector3.ZERO, .006)
	_word(parent, "STOP REQUESTED", Vector3(4.15, 3.72, f + .90), 33, Color(1, .82, .40), Color(.35, .04, .03), Vector3.ZERO, 5)

## Ads nobody reads: a tooth, a sock, a burger, a fist.
static func _ad_picture(k: SetKit, n: int, fg: Color, bg: Color) -> void:
	var z := .055
	match n:
		0:  # a burger
			k.cut(PackedVector2Array([Vector2(-.26, .03), Vector2(.26, .03), Vector2(.20, .19), Vector2(0, .25), Vector2(-.20, .19)]), .01, Vector3(-.55, 0, z), "paint", P.MUSTARD, Vector3.ZERO, "flat")
			k.box(Vector3(.56, .06, .01), Vector3(-.55, -.02, z), "paint", P.LEAF, Vector3.ZERO, .002, "flat")
			k.box(Vector3(.52, .08, .01), Vector3(-.55, -.09, z), "paint", P.BROWN, Vector3.ZERO, .002, "flat")
			k.box(Vector3(.52, .10, .01), Vector3(-.55, -.19, z), "paint", P.MUSTARD, Vector3.ZERO, .002, "flat")
		1:  # a bright idea
			k.cut(_ring(.18, 14), .01, Vector3(-.55, .06, z), "paint", P.CREAM, Vector3.ZERO, "flat")
			k.box(Vector3(.14, .16, .01), Vector3(-.55, -.18, z), "paint", fg, Vector3.ZERO, .002, "flat")
		2, 3:  # one sock
			k.cut(PackedVector2Array([Vector2(-.08, .28), Vector2(.10, .28), Vector2(.10, -.04), Vector2(.30, -.14), Vector2(.28, -.26), Vector2(-.02, -.26), Vector2(-.08, -.12)]), .01, Vector3(-.6, 0, z), "paint", fg, Vector3.ZERO, "flat")
			k.box(Vector3(.18, .05, .01), Vector3(-.59, .20, z + .006), "paint", P.RED, Vector3.ZERO, .002, "flat")
		_:  # a tooth
			k.cut(PackedVector2Array([Vector2(-.20, .12), Vector2(-.12, .24), Vector2(0, .18), Vector2(.12, .24), Vector2(.20, .12), Vector2(.14, -.24), Vector2(.05, -.24), Vector2(0, -.06), Vector2(-.05, -.24), Vector2(-.14, -.24)]), .01, Vector3(-.55, 0, z), "paint", P.CREAM * 1.1 if n == 4 else P.TEAL, Vector3.ZERO, "flat")
	for i in 3:
		k.box(Vector3([1.0, .84, .5][i], [.11, .06, .06][i], .01), Vector3(.28 - [0, .08, .25][i], .16 - i * .16, z), "paint", fg, Vector3.ZERO, .002, "flat")

## Two bucket seats on one frame.
static func _bus_pair(k: SetKit, p: Vector3, yaw: float, col: Color) -> void:
	k.at(p, yaw)
	for s in [-1, 1]:
		_bus_bucket(k, Vector3(s * .26, .46, 0), col * (1.0 if s < 0 else 1.06))
	k.box(Vector3(1.02, .06, .46), Vector3(0, .36, .02), "steel", Color(.62, .62, .70), Vector3.ZERO, .015)
	for s in [-1, 1]:
		k.box(Vector3(.07, .36, .30), Vector3(s * .34, .18, 0), "steel", Color(.55, .55, .62), Vector3.ZERO, .015)
	k.tube([Vector3(-.48, 1.10, -.34), Vector3(-.44, 1.42, -.40), Vector3(.44, 1.42, -.40), Vector3(.48, 1.10, -.34)], .024, "steel", P.MUSTARD * 1.35, 7)
	k.at()

static func _bus_bucket(k: SetKit, p: Vector3, col: Color, s := 1.0) -> void:
	k.box(Vector3(.48, .13, .50) * s, p, "leather", col, Vector3(-4, 0, 0), .045)
	k.box(Vector3(.46, .80, .11) * s, p + Vector3(0, .44, -.27) * s, "leather", col, Vector3(-9, 0, 0), .045)
	k.box(Vector3(.30, .50, .02) * s, p + Vector3(0, .46, -.205) * s, "leather", col.lightened(.16), Vector3(-9, 0, 0), .009)

## The one seat a year of mornings has been about: up on the wheel arch, on its own, with the sun on it.
static func _bus_window_seat(k: SetKit, parent: Node, p: Vector3) -> void:
	k.box(Vector3(1.75, .30, 1.30), p + Vector3(0, .15, -.02), "steel", Color(.86, .86, .94), Vector3.ZERO, .05)
	k.box(Vector3(1.80, .05, .08), p + Vector3(0, .30, .62), "paint", P.MUSTARD, Vector3.ZERO, .012)
	for i in 6:
		k.box(Vector3(.14, .12, .012), p + Vector3(-.70 + i * .28, .15, .64), "paint", P.INKY if i % 2 else P.MUSTARD, Vector3.ZERO, .003, "flat")
	k.at(p + Vector3(-.12, .30, 0), 34)
	var red := Color(1.18, .30, .26)
	k.box(Vector3(.70, .20, .60), Vector3(0, .46, .02), "leather", red, Vector3(-4, 0, 0), .06)
	k.box(Vector3(.68, 1.02, .16), Vector3(0, 1.02, -.29), "leather", red, Vector3(-9, 0, 0), .06)
	for i in 6:  # buttons, because somebody loved it once
		k.ball(.024, Vector3(-.16 + .32 * (i % 2), .86 + (i / 2) * .22, -.17 - (i / 2) * .035), "paint", P.BRASS, Vector3.ONE, "", 6)
	k.tube([Vector3(-.36, 1.36, -.36), Vector3(-.30, 1.66, -.42), Vector3(.30, 1.66, -.42), Vector3(.36, 1.36, -.36)], .028, "steel", P.MUSTARD * 1.45, 8)
	for s in [-1, 1]:
		k.box(Vector3(.09, .07, .50), Vector3(s * .40, .72, .02), "wood", Color(1.1, 1.0, .9), Vector3.ZERO, .025)
		k.box(Vector3(.05, .26, .06), Vector3(s * .40, .57, .18), "steel", Color(.7, .7, .78), Vector3.ZERO, .01)
	k.box(Vector3(.46, .34, .40), Vector3(0, .19, 0), "steel", Color(.62, .62, .70), Vector3.ZERO, .03)
	# the coat that has been saving it: thrown over the back and one arm
	var tweed := Color(.92, .80, .46)
	k.box(Vector3(.52, .10, .30), Vector3(.10, 1.53, -.38), "cloth", tweed, Vector3(-6, 0, 4), .045)
	k.box(Vector3(.44, .72, .07), Vector3(.13, 1.16, -.175), "cloth", tweed, Vector3(-9, 0, 5), .03)
	k.box(Vector3(.17, .66, .10), Vector3(.40, 1.12, -.12), "cloth", tweed * .90, Vector3(-12, 0, 13), .04)
	k.box(Vector3(.40, .07, .34), Vector3(.12, .60, .06), "cloth", tweed * .95, Vector3(-3, 12, 0), .03)
	for i in 3:
		k.ball(.024, Vector3(.0 + i * .01, 1.38 - i * .20, -.165 + i * .03), "paint", P.INKY, Vector3.ONE, "", 6)
	k.at()
	k.mark("window_seat", p + Vector3(0, 1.05, 0))
	# the sticker, on the wheel arch and the glass
	k.box(Vector3(1.30, .40, .02), Vector3(p.x, 2.86, BUS_FACE + .03), "paint", P.CREAM, Vector3(0, 0, 2), .006)
	k.box(Vector3(1.22, .32, .02), Vector3(p.x, 2.86, BUS_FACE + .036), "paint", HOT, Vector3(0, 0, 2), .006)
	_word(parent, "RESERVED\nFOR NOBODY", Vector3(p.x, 2.86, BUS_FACE + .055), 25, P.CREAM, Color(.35, .05, .05), Vector3(0, 0, 2), 4)

static func _bus_driver(k: SetKit, parent: Node) -> void:
	var x := 7.75
	# the partition he hides behind
	k.box(Vector3(.10, 1.45, 1.35), Vector3(6.55, .72, -4.35), "paint", Color(.30, .52, .52), Vector3.ZERO, .02)
	for z in [-5.0, -3.70]:
		k.box(Vector3(.09, 3.0, .09), Vector3(6.55, 2.9, z), "steel", Color(.9, .9, .96), Vector3.ZERO, .02)
	k.box(Vector3(.08, .08, 1.35), Vector3(6.55, 3.1, -4.35), "steel", Color(.9, .9, .96), Vector3.ZERO, .02)
	k.box(Vector3(1.9, .24, 1.55), Vector3(7.75, .12, -4.28), "steel", Color(.70, .70, .78), Vector3.ZERO, .03)
	# the driver, who has seen nothing for eleven years
	k.at(Vector3(x, .24, -4.30), 118)
	k.box(Vector3(.62, .16, .56), Vector3(0, .50, 0), "leather", Color(.36, .36, .44), Vector3.ZERO, .05)
	k.box(Vector3(.60, .86, .14), Vector3(0, .92, -.34), "leather", Color(.36, .36, .44), Vector3(-6, 0, 0), .05)
	k.cyl(.12, .44, Vector3(0, .22, 0), "steel", Color(.6, .6, .68), Vector3.ZERO, .16, 12)
	var shirt := Color(.62, .78, 1.05)
	k.lathe([Vector2(.001, 0), Vector2(.27, .02), Vector2(.29, .30), Vector2(.30, .52), Vector2(.22, .68), Vector2(.09, .74), Vector2(.001, .75)], Vector3(0, .56, -.06), "cloth", shirt, Vector3(4, 0, 0), 14)
	for s in [-1, 1]:
		k.tube([Vector3(s * .28, 1.10, -.06), Vector3(s * .36, .86, .12), Vector3(s * .20, .94, .48)], .075, "cloth", shirt * .95, 8)
		k.ball(.075, Vector3(s * .20, .95, .52), "paint", SKIN[1], Vector3.ONE, "", 8)
		k.tube([Vector3(s * .14, .62, .1), Vector3(s * .16, .60, .48), Vector3(s * .16, .12, .58)], .095, "cloth", Color(.34, .36, .48), 8)
	k.cyl(.085, .14, Vector3(0, 1.33, -.03), "paint", SKIN[1], Vector3.ZERO, -1, 10)
	k.ball(.185, Vector3(0, 1.53, -.02), "paint", SKIN[1], Vector3(.92, 1.08, 1.0), "", 14)
	k.ball(.19, Vector3(0, 1.52, -.055), "cloth", Color(.78, .74, .74), Vector3(.95, .95, .95), "", 12)
	k.lathe([Vector2(.17, 0), Vector2(.19, .02), Vector2(.23, .13), Vector2(.21, .16), Vector2(.001, .17)], Vector3(0, 1.62, -.03), "cloth", Color(.30, .34, .52), Vector3(-6, 0, 0), 16)
	k.box(Vector3(.32, .03, .16), Vector3(0, 1.63, .18), "paint", P.INKY, Vector3(12, 0, 0), .01)
	k.at()
	k.mark("driver", Vector3(x, 1.4, -4.30))
	# wheel, dash, windscreen
	var ring := []
	for i in 15:
		ring.append(Vector3(8.45, 1.22, -4.50) + SetKit._rot(Vector3(0, 0, 42)) * Vector3(cos(TAU * i / 14) * .34, 0, sin(TAU * i / 14) * .34))
	k.tube(ring, .030, "paint", P.INKY, 6)
	k.tube([Vector3(8.45, 1.20, -4.50), Vector3(8.85, .85, -4.50)], .05, "paint", P.INKY, 7)
	k.box(Vector3(1.05, .98, 1.5), Vector3(9.35, .62, -4.35), "paint", Color(.34, .36, .44), Vector3(0, 0, 0), .10)
	k.box(Vector3(.80, .06, 1.4), Vector3(9.42, 1.15, -4.35), "leather", Color(.44, .44, .54), Vector3(0, 0, 10), .02)
	for i in 5:
		k.ball(.045, Vector3(8.95 + i * .13, 1.24 + i * .02, -3.72), "paint", [Color(1.8, .4, .3), Color(.5, 1.6, .6), Color(1.8, 1.4, .4), Color(.5, 1.6, .6), Color(1.8, .4, .3)][i], Vector3.ONE, "glow", 7)
	for z in [-5.0, -3.55]:
		k.box(Vector3(.14, 3.3, .14), Vector3(10.02, 2.75, z), "paint", P.TEAL, Vector3(0, 0, 8), .03)
	k.box(Vector3(.22, 1.2, 1.7), Vector3(10.28, .55, -4.30), "paint", P.TEAL, Vector3.ZERO, .05)
	k.box(Vector3(.26, .18, 1.75), Vector3(10.34, .98, -4.30), "paint", P.CREAM, Vector3.ZERO, .03)
	k.box(Vector3(.36, .26, 1.8), Vector3(10.40, -.10, -4.30), "steel", Color(.7, .7, .78), Vector3.ZERO, .05)
	k.cyl(.17, .08, Vector3(10.40, .50, -3.75), "paint", Color(2, 1.8, 1.2), Vector3(0, 0, 90), -1, 14, "glow")
	k.box(Vector3(.6, .5, 1.7), Vector3(9.9, 4.35, -4.3), "paint", P.TEAL, Vector3.ZERO, .06)
	k.tube([Vector3(10.0, 3.6, -3.5), Vector3(10.7, 3.5, -3.45), Vector3(10.75, 3.1, -3.45)], .03, "paint", P.INKY, 7)
	k.box(Vector3(.10, .62, .32), Vector3(10.72, 2.75, -3.45), "paint", P.INKY, Vector3(0, -30, 0), .03)
	# the fare box
	k.at(Vector3(7.05, 0, -3.62), -6)
	k.box(Vector3(.34, 1.02, .30), Vector3(0, .51, 0), "steel", Color(.80, .82, .92), Vector3.ZERO, .03)
	k.box(Vector3(.42, .30, .36), Vector3(0, 1.14, 0), "paint", P.RED, Vector3.ZERO, .04)
	k.box(Vector3(.20, .025, .03), Vector3(0, 1.20, .19), "paint", P.INKY, Vector3.ZERO, .004)
	k.lathe([Vector2(.05, 0), Vector2(.14, .12), Vector2(.12, .12), Vector2(.04, .02)], Vector3(0, 1.28, 0), "steel", Color(.9, .9, .98), Vector3.ZERO, 12)
	k.box(Vector3(.30, .30, .012), Vector3(0, .72, .157), "paint", P.CREAM, Vector3(0, 0, -3), .003)
	k.at()
	_word(parent, "EXACT\nCHANGE", Vector3(7.03, .72, -3.445), 17, P.RED, P.CREAM, Vector3(0, -6, -3), 2)
	Places.sign_(k, parent, "DON'T TALK TO THE DRIVER. HE'LL ANSWER.", Vector3(7.95, 3.62, BUS_FACE + .16), Vector2(2.7, .36), P.CREAM, P.INKY, P.INKY)
	# where it's going
	k.box(Vector3(14, 2.2, .1), Vector3(BUS_NOSE + 7.3, .5, -6.75), "paint", Color(.62, .56, .62), Vector3.ZERO, .01)
	k.box(Vector3(9, .20, 1.6), Vector3(BUS_NOSE + 5.4, -.45, -5.6), "concrete", Color(1.1, 1.05, 1.0))
	for i in 3:
		k.box(Vector3(1.0, .01, .10), Vector3(BUS_NOSE + 1.4 + i * 2.2, -.54, -1.4), "paint", P.MUSTARD * 1.2, Vector3.ZERO, .002, "flat")
	P.lamp_post(k, Vector3(12.6, -.35, -5.3), false, 4.2)
	P.hydrant(k, Vector3(11.7, -.35, -5.2))

static func vic_street(k: SetKit, _parent: Node, _judges: bool) -> void:
	k.floor_(Vector2(W * 2, 11), Vector3(0, 0, .3), "concrete")

static func garage_sale(k: SetKit, _parent: Node, _crib: bool) -> void:
	k.floor_(Vector2(W * 2, 11), Vector3(0, 0, .3), "concrete")
