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

## A small round thing that doesn't need k.ball()'s fourteen rings.
static func _blob(k: SetKit, r: float, p: Vector3, surf: String, col: Color, squash := Vector3.ONE, mode := "", seg := 7) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis.IDENTITY.scaled(squash), p)
	k.lathe([Vector2(.0005, -r), Vector2(r * .72, -r * .69), Vector2(r, 0), Vector2(r * .72, r * .69), Vector2(.0005, r)], Vector3.ZERO, surf, col, Vector3.ZERO, seg, mode)
	k.xf = keep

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
	for x in [-17.0, -14.8, -12.6, -10.9, -5.9, -4.15, 1.35, 3.1, 4.85]:
		_bus_pair(k, Vector3(x, 0, -4.28), 62, Color(.44, .50, .86) if int(absf(x * 10)) % 3 else Color(.40, .46, .80))
	_bus_window_seat(k, parent, Vector3(-1.5, 0, -4.25))
	_bus_driver(k, parent)
	_bus_rider(k, Vector3(-5.9, 0, -4.28), 62, Color(.52, .62, .44), true)
	_bus_rider(k, Vector3(1.35, 0, -4.28), 62, Color(.78, .48, .62), false)
	_bus_rider(k, Vector3(-12.6, 0, -4.28), 62, Color(.72, .52, .34), true)
	# poles, the rail and its straps
	for x in [-16.8, -13.2, -6.75, -4.56, -2.52, -.48, 1.56, 3.6]:
		k.cyl(.036, 4.5, Vector3(x, 2.25, -3.52), "steel", P.MUSTARD * 1.35, Vector3.ZERO, -1, 9)
		k.lathe([Vector2(.10, 0), Vector2(.10, .03), Vector2(.05, .08)], Vector3(x, 0, -3.52), "steel", Color(.8, .8, .85), Vector3.ZERO, 12)
		for y in [1.05, 3.12]:
			k.cyl(.052, .13, Vector3(x, y, -3.52), "paint", Color(.34, .34, .40), Vector3.ZERO, -1, 9)
		k.box(Vector3(.10, .15, .07), Vector3(x, 1.42, -3.47), "paint", HOT, Vector3.ZERO, .008)  # the stop button on it
		k.box(Vector3(.05, .05, .03), Vector3(x, 1.42, -3.43), "paint", P.CREAM, Vector3.ZERO, .004)
	k.mark("grab_poles", Vector3(-.48, 1.6, -3.52))
	for seg in [[-W, -9.7], [-7.3, 6.5]]:
		k.tube([Vector3(seg[0], 3.12, -3.52), Vector3(seg[1], 3.12, -3.52)], .032, "steel", P.MUSTARD * 1.35, 8)
	for i in 28:
		var x := -17.6 + i * .86
		if (x < -10 and i % 2) or (x > -9.9 and x < -7.2) or x > 6.2 or (x > -2.4 and x < -.6):
			continue
		var sway := 7.0 + 5.0 * sin(i * 2.3)  # all leaning into the same corner
		k.at(Vector3(x, 3.12, -3.52))
		var tip := Vector3(sin(deg_to_rad(sway)), -cos(deg_to_rad(sway)), 0)
		k.box(Vector3(.045, .34, .014), tip * .17, "cloth", Color(.42, .36, .40), Vector3(0, 0, sway), .003)
		var c := tip * .46
		k.tube([c + Vector3(0, .12, 0), c + Vector3(-.10, -.07, 0), c + Vector3(.10, -.07, 0), c + Vector3(0, .12, 0)], .018, "paint", P.CREAM, 3)
	k.at()

## What the windows look out on: flats, painted small, so the town looks a long way off.
static func _bus_town(k: SetKit) -> void:
	for i in 6:  # a sunrise in six coats
		k.box(Vector3(50, .72, .02), Vector3(0, .85 + i * .70, -8.0 - i * .01), "plaster", [Color(1.95, 1.42, .92), Color(1.95, 1.30, .92), Color(1.72, 1.16, 1.02), Color(1.30, 1.08, 1.22), Color(1.0, 1.10, 1.45), Color(.92, 1.14, 1.55)][i], Vector3.ZERO, .002, "glow")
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
	k.floor_(Vector2(W * 2 + 8, 16), Vector3(2, -.55, 1.0), "asphalt", Color(1.05, 1.0, 1.05))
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
	k.box(Vector3(.10, .52, 9.2), Vector3(BUS_NOSE, -.27, -.55), "paint", P.TEAL, Vector3.ZERO, .002)
	# the bend: a turntable under the bellows
	k.cyl(2.05, .014, Vector3(-8.5, .008, .1), "steel", Color(.42, .42, .52), Vector3.ZERO, -1, 30, "flat")
	k.cyl(1.90, .016, Vector3(-8.5, .010, .1), "steel", Color(.70, .72, .82), Vector3.ZERO, -1, 30, "flat")
	k.cyl(.22, .020, Vector3(-8.5, .012, .1), "steel", Color(.5, .5, .58), Vector3.ZERO, -1, 16, "flat")
	for i in 44:  # its tread
		var a := i * 2.4
		var q := Vector3(cos(a), 0, sin(a)) * (.42 + 1.30 * sqrt(i / 44.0))
		k.box(Vector3(.20, .008, .05), Vector3(-8.5, .022, .1) + q, "paint", Color(.98, .98, 1.06), Vector3(0, 45 if i % 2 else -45, 0), .002, "flat")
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
	# where the back doors were: hatching, a track, the edge everybody trips on
	k.box(Vector3(3.0, .010, .52), Vector3(-.6, .006, 3.45), "leather", Color(.60, .60, .72), Vector3.ZERO, .002, "flat")
	for i in 11:
		k.cut(PackedVector2Array([Vector2(-.10, -.12), Vector2(.04, -.12), Vector2(.14, .12), Vector2(0, .12)]), .004, Vector3(-2.0 + i * .28, .015, 3.62), "paint", P.MUSTARD * 1.15 if i % 2 else P.INKY * 1.2, Vector3(-90, 0, 0), "flat")
	for z in [3.24, 3.40]:
		k.box(Vector3(2.9, .008, .03), Vector3(-.6, .014, z), "steel", Color(1.2, 1.2, 1.3), Vector3.ZERO, .002, "flat")
	for i in 14:  # wet shoes, all heading for the same seat
		var t := i / 13.0
		k.blot(.075, .17, Vector3(lerpf(-.5, -1.9, t) + (.12 if i % 2 else -.12), .027, lerpf(3.0, -3.1, t)), Color(.40, .40, .46), "leather", i, .12, 8)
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
		k.box(Vector3(w - .24, .62, .03), Vector3(x, .82, f + .01), "paint", enamel * .90, Vector3.ZERO, .008)   # kick panel
		k.box(Vector3(w, .10, .04), Vector3(x, 1.30, f + .02), "paint", P.MUSTARD, Vector3.ZERO, .008)
		k.box(Vector3(w, .30, .34), Vector3(x, .14, f + .10), "corrugated", Color(.80, .80, .86), Vector3.ZERO, .008)  # the heater nobody can turn off
		k.box(Vector3(w, .42, .16), Vector3(x, 3.32, f - .08), "paint", P.CREAM, Vector3.ZERO, .008)
		for s in [-1, 1]:  # pillars
			k.box(Vector3(.17, 1.75, .18), Vector3(x + s * (w / 2 - .08), 2.27, f - .05), "paint", P.CREAM * .97, Vector3.ZERO, .03)
		var gx := w - .34
		k.box(Vector3(gx + .06, .08, .14), Vector3(x, 1.47, f - .02), "steel", Color(.95, .95, 1.0), Vector3.ZERO, .008)
		k.box(Vector3(gx + .06, .07, .10), Vector3(x, 3.07, f - .03), "steel", Color(.95, .95, 1.0), Vector3.ZERO, .008)
		k.box(Vector3(gx, .05, .06), Vector3(x, 2.62, f - .05), "steel", Color(.85, .85, .92), Vector3.ZERO, .008)   # the bit that slides, or doesn't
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
		k.tube([Vector3(x, 3.02, f + .09), Vector3(x + BUS_STEP * .5, 2.90, f + .10), Vector3(x + BUS_STEP, 3.02, f + .09)], .012, "paint", Color(1.25, 1.1, .4), 3, "flat")
		k.box(Vector3(.05, .07, .07), Vector3(x, 3.02, f + .07), "steel", Color(.7, .7, .76), Vector3.ZERO, .004)
	# the bellows
	for i in 9:
		var x := -9.55 + i * .2625
		k.box(Vector3(.26, 4.7, .26), Vector3(x, 2.3, f + .02 + .06 * (i % 2)), "leather", Color(.42, .42, .50) if i % 2 else Color(.30, .30, .38), Vector3(0, 45, 0), .03)
	for s in [-1, 1]:
		k.box(Vector3(.14, 4.7, .42), Vector3(-8.5 + s * 1.20, 2.3, f + .10), "steel", Color(.85, .85, .92), Vector3.ZERO, .03)
		k.tube([Vector3(-8.5 + s * 1.05, .95, f + .42), Vector3(-8.5, .90, f + .50)], .035, "steel", P.MUSTARD * 1.35, 8)
	k.box(Vector3(2.3, .5, .5), Vector3(-8.5, 4.55, f + .4), "leather", Color(.34, .34, .42))
	# the cove: ad cards all the way down, tubes above them
	var ads := [["", 0], ["", 1], ["", 2], ["", 3], ["", 4], ["", 0], ["TEETH · CASH ONLY\nNOW WITH CHAIRS", 2], ["RIDE THE 7\nYOU LIVE HERE NOW", 1], ["SUED? SAME.\nHUFF, PUFF & EVICT", 1], ["", 3], ["", 5], ["", 0], ["", 4], ["", 2]]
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
			var a := _word(parent, lines[0], t * Vector3(0, .10, .06), mini(54, int(1.92 / lines[0].length() / .0031)), fg, bg.darkened(.5), Vector3(24, 0, 0))
			a.shaded = false
			_word(parent, lines[1], t * Vector3(0, -.20, .06), 34, fg, bg.darkened(.5), Vector3(24, 0, 0), 4)
		else:
			_ad_picture(k, ad[1], fg, bg)
	k.at()
	for seg in [[-W, -9.75], [-7.25, BUS_NOSE]]:
		var c: float = (seg[0] + seg[1]) / 2
		k.box(Vector3(seg[1] - seg[0], .10, .10), Vector3(c, 3.50, f + .06), "steel", Color(.9, .9, .96), Vector3.ZERO, .02)
		k.box(Vector3(seg[1] - seg[0], .09, .22), Vector3(c, 4.42, f + .56), "paint", Color(1.9, 1.85, 1.65), Vector3.ZERO, .003, "glow")
		k.box(Vector3(seg[1] - seg[0], .30, 1.5), Vector3(c, 4.68, f + .90), "paint", P.CREAM, Vector3.ZERO, .04)
	# STOP REQUESTED, lit since March
	k.box(Vector3(1.72, .46, .18), Vector3(5.35, 3.66, f + .78), "paint", P.INKY, Vector3.ZERO, .03)
	k.box(Vector3(1.60, .34, .02), Vector3(5.35, 3.66, f + .88), "paint", Color(.62, .10, .08), Vector3.ZERO, .004, "glow")
	for s in [-1, 1]:
		k.box(Vector3(.05, .5, .05), Vector3(5.35 + s * .7, 4.12, f + .76), "steel", Color(.7, .7, .76), Vector3.ZERO, .006)
	_word(parent, "STOP REQUESTED", Vector3(5.35, 3.66, f + .90), 33, Color(1, .82, .40), Color(.35, .04, .03), Vector3.ZERO, 5)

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
	k.box(Vector3(1.02, .06, .46), Vector3(0, .36, .02), "steel", Color(.62, .62, .70), Vector3.ZERO, .008)
	for s in [-1, 1]:
		k.box(Vector3(.07, .36, .30), Vector3(s * .34, .18, 0), "steel", Color(.55, .55, .62), Vector3.ZERO, .008)
	k.tube([Vector3(-.48, 1.10, -.34), Vector3(-.44, 1.42, -.40), Vector3(.44, 1.42, -.40), Vector3(.48, 1.10, -.34)], .024, "steel", P.MUSTARD * 1.35, 5)
	k.at()

static func _bus_bucket(k: SetKit, p: Vector3, col: Color, s := 1.0) -> void:
	k.box(Vector3(.48, .13, .50) * s, p, "leather", col, Vector3(-4, 0, 0), .045)
	k.box(Vector3(.46, .80, .11) * s, p + Vector3(0, .44, -.27) * s, "leather", col, Vector3(-9, 0, 0), .045)
	k.box(Vector3(.30, .50, .02) * s, p + Vector3(0, .46, -.205) * s, "leather", col.lightened(.16), Vector3(-9, 0, 0), .009)

## A regular: asleep on the glass, or behind a paper so nobody asks for help.
static func _bus_rider(k: SetKit, p: Vector3, yaw: float, coat: Color, paper: bool) -> void:
	k.at(p, yaw)
	var x := .26
	var lean := Vector3(-4, 0, 0 if paper else -9)
	k.lathe([Vector2(.001, 0), Vector2(.24, .02), Vector2(.25, .28), Vector2(.24, .46), Vector2(.12, .60), Vector2(.001, .62)], Vector3(x, .52, -.06), "cloth", coat, lean, 12)
	var h := Vector3(x + (0.0 if paper else .13), 1.27, -.02 if paper else .06)
	k.ball(.15, h, "paint", SKIN[0 if paper else 3] * .92, Vector3(.92, 1.1, 1), "", 10)
	k.ball(.165, h + Vector3(0, .06, -.03), "cloth", Color(.46, .34, .34) if paper else Color(.86, .56, .28), Vector3(1, .85, 1), "", 10)
	for s in [-1, 1]:
		k.tube([Vector3(x + s * .11, .56, .05), Vector3(x + s * .12, .56, .42), Vector3(x + s * .12, .08, .46)], .075, "cloth", Color(.36, .36, .48), 5)
		k.box(Vector3(.11, .09, .24), Vector3(x + s * .12, .05, .52), "paint", P.INKY, Vector3.ZERO, .03)
		k.tube([Vector3(x + s * .23, 1.0, -.04), Vector3(x + s * .28, .78, .16), Vector3(x + s * (.22 if paper else .05), .92 if paper else .72, .34)], .055, "cloth", coat * .92, 5)
	if paper:
		for s in [-1, 1]:
			k.box(Vector3(.34, .46, .012), Vector3(x + s * .165, 1.06, .40), "paint", P.CREAM * 1.08, Vector3(-12, s * -14, 0), .003)
			for j in 4:
				k.box(Vector3(.26, .055 if j == 0 else .022, .006), Vector3(x + s * .165, 1.21 - j * .09, .425 - j * -.02), "paint", Color(.42, .40, .46), Vector3(-12, s * -14, 0), .002, "flat")
	else:  # a lunch on the knees
		k.box(Vector3(.26, .30, .18), Vector3(x, .80, .30), "paint", Color(.92, .70, .44), Vector3.ZERO, .03)
	k.at()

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
		_blob(k, .024, Vector3(-.16 + .32 * (i % 2), .86 + (i / 2) * .22, -.17 - (i / 2) * .035), "paint", P.BRASS, Vector3.ONE, "", 6)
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
		_blob(k, .024, Vector3(.0 + i * .01, 1.38 - i * .20, -.165 + i * .03), "paint", P.INKY, Vector3.ONE, "", 6)
	k.at()
	k.mark("window_seat", p + Vector3(0, 1.05, 0))
	# the sticker, on the wheel arch and the glass
	k.box(Vector3(1.86, .62, .02), Vector3(p.x, 2.40, BUS_FACE + .03), "paint", P.CREAM, Vector3(0, 0, 2), .006)
	k.box(Vector3(1.76, .52, .02), Vector3(p.x, 2.40, BUS_FACE + .036), "paint", HOT, Vector3(0, 0, 2), .006)
	_word(parent, "RESERVED\nFOR NOBODY", Vector3(p.x, 2.40, BUS_FACE + .055), 40, P.CREAM, Color(.35, .05, .05), Vector3(0, 0, 2), 4)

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
	k.tube(ring, .030, "paint", P.INKY, 4)
	k.tube([Vector3(8.45, 1.20, -4.50), Vector3(8.85, .85, -4.50)], .05, "paint", P.INKY, 7)
	k.box(Vector3(1.05, .98, 1.5), Vector3(9.35, .62, -4.35), "paint", Color(.34, .36, .44), Vector3(0, 0, 0), .10)
	k.box(Vector3(.80, .06, 1.4), Vector3(9.42, 1.15, -4.35), "leather", Color(.44, .44, .54), Vector3(0, 0, 10), .02)
	for i in 5:
		_blob(k, .045, Vector3(8.95 + i * .13, 1.24 + i * .02, -3.72), "paint", [Color(1.8, .4, .3), Color(.5, 1.6, .6), Color(1.8, 1.4, .4), Color(.5, 1.6, .6), Color(1.8, .4, .3)][i], Vector3.ONE, "glow", 7)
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
	Places.sign_(k, parent, "DON'T TALK TO THE DRIVER.\nHE'LL ANSWER.", Vector3(8.45, 3.66, BUS_FACE + .16), Vector2(2.3, .62), P.CREAM, P.INKY, P.RED, 27)
	# where it's going
	k.box(Vector3(14, 2.2, .1), Vector3(BUS_NOSE + 7.3, .5, -6.75), "paint", Color(.62, .56, .62), Vector3.ZERO, .01)
	k.box(Vector3(9, .20, 1.6), Vector3(BUS_NOSE + 5.4, -.45, -5.6), "concrete", Color(1.1, 1.05, 1.0))
	for i in 4:  # a wall that has been flyered since it went up
		P.poster(k, Vector3(BUS_NOSE + 1.3 + i * 1.5, .45 + .12 * (i % 2), -6.66), Vector2(.7, .95), [P.MUSTARD, P.CREAM, P.TEAL, P.RED][i], [P.RED, P.INKY, P.CREAM, P.MUSTARD][i], -4 + i * 3, i % 2)
	k.cyl(.04, 2.9, Vector3(14.6, 1.1, -5.2), "steel", Color(.7, .7, .75), Vector3.ZERO, -1, 7)
	k.cut(_ring(.38, 8), .04, Vector3(14.6, 2.6, -5.14), "paint", HOT, Vector3(0, 0, 22.5))
	k.box(Vector3(.46, .09, .02), Vector3(14.6, 2.6, -5.11), "paint", P.CREAM, Vector3.ZERO, .003, "flat")
	for i in 3:
		k.box(Vector3(1.0, .01, .10), Vector3(BUS_NOSE + 1.4 + i * 2.2, -.54, -1.4), "paint", P.MUSTARD * 1.2, Vector3.ZERO, .002, "flat")
	P.lamp_post(k, Vector3(12.6, -.35, -5.3), false, 4.2)

# ---------------------------------------------------------------- Vic's side of the street
const VIC_X := -1.8   ## the middle of Vic's front door
const VIC_FACE := BACK + .30

## Right across from The Ninth Round: black, gold, red, and open since this morning. `judges` sets the cook-off up in front.
static func vic_street(k: SetKit, parent: Node, judges: bool) -> void:
	Places._curb(k)
	Places._road_marks(k)
	Places.shop(k, parent, -18.9, 6.3, "MATTRESS FUNERAL", "brick_pale", Color(.98, .96, 1.0), Color(.46, .40, .36), Color(.30, .36, .50), P.CREAM, false, [false, false], true, .18, 0)
	k.box(Vector3(.8, 7.2, .5), Vector3(-6.4, 3.6, BACK - .12), "brick_dark", Color(.7, .62, .66), Vector3.ZERO, .01, "flat")  # no daylight between the buildings
	Places.shop(k, parent, -12.6, 6.1, "MADAME ODDS · PSYCHIC", "stucco", Color(1.06, .86, 1.12), P.CREAM, PLUM, P.MUSTARD, false, [false, false], true, .18, 3)
	Places.shop(k, parent, 2.9, 6.3, "LOST LUGGAGE, FOUND", "block", Color(1.06, 1.02, .88), Color(.66, .62, .54), Color(.24, .46, .44), P.CREAM, false, [false, false], true, .82, 0)
	Places.shop(k, parent, 9.2, 5.2, "SOFT LOANS", "brick", Color(.86, .90, 1.0), Color(.44, .46, .50), Color(.28, .30, .36), P.MUSTARD, false, [false, false], false, .18, 0)
	Places.shop(k, parent, 14.4, 4.9, "KEYS CUT, NO ASKING", "stucco", Color(.80, .96, .88), P.CREAM, Color(.58, .30, .24), P.CREAM, false, [false, false], true, .82, 3)
	_vargas(k, parent, judges)
	for x in [-12.9, 9.1]:
		P.lamp_post(k, Vector3(x, .15, -3.85), false)
	if not judges:
		P.tree(k, Vector3(-15.4, .15, -4.2), 3.3, Color(1.1, 1.0, .75), 9)
		P.tree(k, Vector3(12.4, .15, -4.2), 3.4, Color(1.05, 1.05, .8), 6)
	P.meter(k, Vector3(-10.9, .15, -3.75))
	P.meter(k, Vector3(10.9, .15, -3.75))
	P.trash_can(k, Vector3(8.3, .15, -4.2))
	for i in (45 if judges else 90):  # confetti, swept into the road for somebody else
		var a := i * 2.4
		k.box(Vector3(.17, .005, .09) * (1.0 - .3 * (i % 2)), Vector3(VIC_X + cos(a) * (.7 + i * .095), .013, -.9 + sin(a) * (.5 + i * .042)), "paint", [HOT, GOLD, P.CREAM, P.INKY][i % 4], Vector3(0, i * 47, 0), .001, "flat")
	if judges:
		_cookoff(k, parent)
		return
	k.tube([Vector3(-W, 5.0, -3.2), Vector3(-6.4, 4.78, -3.2), Vector3(3.2, 4.76, -3.2), Vector3(W, 5.1, -3.2)], .012, "paint", P.INKY, 4, "flat")
	P.hydrant(k, Vector3(6.0, .15, -3.85), GOLD)  # he had it repainted
	for q in [[-7.6, -1.7, HOT], [2.2, .9, GOLD], [5.4, -2.4, P.CREAM], [-5.0, 2.7, GOLD]]:  # streamers
		var last := Vector3.INF
		for i in 9:
			var v := Vector3(q[0] + i * .20, .016, q[1] + .16 * sin(i * 1.5))
			if last != Vector3.INF:
				var d := v - last
				k.box(Vector3(d.length() + .03, .006, .07), (v + last) / 2, "paint", q[2], Vector3(0, -rad_to_deg(atan2(d.z, d.x)), 0), .001, "flat")
			last = v
	for i in 5:  # flyers for a place with no prices on them
		var q := Vector3(-6.4 + i * 2.9, .014, 1.2 + 1.5 * sin(i * 2.2))
		k.box(Vector3(.26, .006, .36), q, "paint", P.INKY, Vector3(0, i * 71, 0), .001, "flat")
		k.box(Vector3(.16, .006, .05), q + Vector3(0, .004, 0), "paint", GOLD, Vector3(0, i * 71, 0), .001, "flat")

## A tongue of fire cut out of tin, feet at p.
static func _flame(k: SetKit, p: Vector3, w: float, h: float, col: Color, lean := 0.0, mode := "") -> void:
	var o := PackedVector2Array([Vector2(-.42, 0), Vector2(.42, 0), Vector2(.50, .26), Vector2(.30, .50), Vector2(.34, .72), Vector2(.06, .56), Vector2(.10 + lean, 1.0), Vector2(-.22, .62), Vector2(-.30, .78), Vector2(-.50, .30)])
	for i in o.size():
		o[i] = Vector2(o[i].x * w, o[i].y * h)
	k.cut(o, .03, p, "paint", col, Vector3.ZERO, mode)

## Vic, as Vic sees himself: a coin with a pompadour on it.
static func _vic_coin(k: SetKit, p: Vector3, r: float) -> void:
	k.cyl(r, .10, p, "paint", GOLD, Vector3(90, 0, 0), -1, 20)
	k.cyl(r * .88, .02, p + Vector3(0, 0, .055), "paint", HOT, Vector3(90, 0, 0), -1, 20)
	var z := p + Vector3(0, 0, .075)
	var pts := func(a: Array) -> PackedVector2Array:
		var o := PackedVector2Array()
		for i in range(0, a.size(), 2):
			o.append(Vector2(a[i], a[i + 1]) * r)
		return o
	k.cut(pts.call([-.62, -.84, .62, -.84, .48, -.56, .20, -.44, -.20, -.44, -.48, -.56]), .012, z, "paint", P.INKY, Vector3.ZERO, "flat")                    # shoulders
	k.cut(pts.call([-.34, .22, .34, .22, .36, -.12, .24, -.42, 0, -.54, -.24, -.42, -.36, -.12]), .012, z + Vector3(0, 0, .008), "paint", SKIN[0], Vector3.ZERO, "flat")
	k.cut(pts.call([-.40, -.08, -.32, .20, .24, .18, .35, -.04, .41, -.02, .42, .26, .66, .24, .84, .40, .84, .64, .62, .80, .24, .86, -.16, .80, -.42, .60, -.48, .24]), .016, z + Vector3(0, 0, .016), "paint", P.INKY * .8, Vector3.ZERO, "flat")  # the hair
	k.cut(pts.call([-.30, .40, -.14, .62, .18, .73, .54, .70, .70, .54, .52, .63, .20, .65, -.08, .56]), .012, z + Vector3(0, 0, .026), "paint", Color(.36, .33, .42), Vector3.ZERO, "flat")     # its shine
	k.cut(pts.call([-.28, -.20, 0, -.12, .28, -.20, .22, -.28, 0, -.22, -.22, -.28]), .012, z + Vector3(0, 0, .018), "paint", P.INKY * .8, Vector3.ZERO, "flat")   # moustache
	for s in [-1, 1]:
		k.box(Vector3(.18, .06 if s < 0 else .03, .01) * Vector3(r, r, 1), z + Vector3(s * .16 * r, .06 * r, .018), "paint", P.INKY, Vector3(0, 0, s * 8), .002, "flat")
	k.box(Vector3(.22 * r, .07 * r, .01), z + Vector3(0, -.36 * r, .018), "paint", P.CREAM * 1.1, Vector3.ZERO, .002, "flat")  # teeth

static func _balloon(k: SetKit, p: Vector3, tie: Vector3, col: Color, s := 1.0) -> void:
	_blob(k, .24 * s, p, "paint", col, Vector3(1, 1.2, 1), "", 9)
	k.box(Vector3(.05, .05, .01), p + Vector3(-.08, .12, .22) * s, "paint", P.CREAM * 1.2, Vector3(0, 0, 40), .002, "flat")
	k.tube([p - Vector3(0, .29 * s, 0), tie], .007, "paint", P.CREAM, 3, "flat")

static func _vargas(k: SetKit, parent: Node, judges: bool) -> void:
	var c := VIC_X
	var f := VIC_FACE
	var black := Color(.23, .20, .25)
	k.box(Vector3(9.2, 7.0, .6), Vector3(c + .15, 3.5, BACK), "paint", black, Vector3.ZERO, .03)
	for x in [-6.25, -3.05, -.55, 2.65]:  # gold pilasters, fluted, because one column is for cowards
		k.box(Vector3(.34, 3.0, .26), Vector3(x, 1.62, f + .06), "paint", GOLD * .92, Vector3.ZERO, .02)
		for s in [-1, 0, 1]:
			k.box(Vector3(.035, 2.55, .02), Vector3(x + s * .085, 1.62, f + .195), "paint", GOLD * .55, Vector3.ZERO, .003, "flat")
		k.box(Vector3(.46, .16, .36), Vector3(x, 3.06, f + .08), "paint", GOLD, Vector3.ZERO, .03)
		k.box(Vector3(.46, .22, .36), Vector3(x, .26, f + .08), "paint", GOLD, Vector3.ZERO, .03)
	# two windows full of himself
	for s in [-1, 1]:
		var x: float = c + s * 2.86
		k.box(Vector3(2.78, .62, .30), Vector3(x, .46, f - .02), "paint", HOT, Vector3.ZERO, .02)
		for i in 5:
			_flame(k, Vector3(x - 1.12 + i * .56, .18, f + .15), .46, .50, GOLD if i % 2 else Color(1.3, .56, .20), .1 if i % 2 else -.1, "flat")
		k.box(Vector3(2.70, 1.95, .04), Vector3(x, 1.83, f + .01), "paint", Color(1.85, 1.20, .62), Vector3.ZERO, .004, "glow")
		for q in [-1, 1]:
			k.cut(PackedVector2Array([Vector2(0, 1.95), Vector2(q * -.95, 1.95), Vector2(q * -.62, 1.35), Vector2(q * -.24, .85), Vector2(q * -.34, 0), Vector2(0, 0)]), .03, Vector3(x + q * 1.35, .86, f + .06), "curtain", Color(1.45, 1.2, 1.1), Vector3.ZERO, "flat")
		k.box(Vector3(2.86, .10, .16), Vector3(x, 2.84, f + .08), "paint", GOLD, Vector3.ZERO, .02)
		k.box(Vector3(2.86, .10, .22), Vector3(x, .82, f + .10), "paint", GOLD, Vector3.ZERO, .02)
	k.box(Vector3(2.20, 1.0, .03), Vector3(c - 3.02, 1.68, f + .11), "paint", GOLD, Vector3(0, 0, 2.5), .006)
	k.box(Vector3(2.08, .88, .03), Vector3(c - 3.02, 1.68, f + .12), "cloth", P.CREAM * 1.5, Vector3(0, 0, 2.5), .006)
	_word(parent, "WE HIRED YOUR\nDISHWASHER", Vector3(c - 3.02, 1.68, f + .145), 42, HOT * .9, P.CREAM, Vector3(0, 0, 2.5), 2)
	_vic_coin(k, Vector3(c + 2.86, 1.86, f + .12), .78)
	# the doors, on fire in a tasteful way
	for q in [[-1.02, .40, 2.6, .2], [1.02, .40, 2.6, -.2], [-.86, .42, 2.0, .1], [.86, .42, 2.0, -.1]]:
		_flame(k, Vector3(c + q[0], .15, f + .06 + absf(q[1]) * .05), .72, q[2], HOT if q[2] > 2.2 else Color(1.35, .60, .20), q[3])
	k.box(Vector3(1.84, 2.62, .14), Vector3(c, 1.42, f + .06), "paint", GOLD, Vector3.ZERO, .02)
	for s in [-1, 1]:
		k.box(Vector3(.80, 2.40, .08), Vector3(c + s * .42, 1.36, f + .12), "paint", HOT * .92, Vector3.ZERO, .012)
		k.box(Vector3(.52, 1.10, .03), Vector3(c + s * .42, 1.86, f + .165), "paint", Color(1.9, 1.32, .72), Vector3.ZERO, .004, "glow")
		k.box(Vector3(.52, .52, .03), Vector3(c + s * .42, .66, f + .165), "paint", HOT * .70, Vector3.ZERO, .008)
		k.tube([Vector3(c + s * .10, 1.62, f + .26), Vector3(c + s * .16, 1.10, f + .26)], .032, "paint", GOLD, 6)   # between them, a V
	k.box(Vector3(9.3, .16, .50), Vector3(c + .15, 3.16, f + .06), "paint", GOLD, Vector3.ZERO, .02)
	# the sign, the size of his opinion of it
	var y := 3.74
	k.box(Vector3(7.5, 1.02, .16), Vector3(c + .55, y, f + .20), "paint", GOLD, Vector3.ZERO, .04)
	k.box(Vector3(7.24, .80, .16), Vector3(c + .55, y, f + .23), "paint", Color(.62, .09, .09), Vector3.ZERO, .02)
	_word(parent, "VARGAS VORACIOUS", Vector3(c + .72, y - .01, f + .33), 124, Color(1, .82, .30), Color(.16, .05, .07), Vector3.ZERO, 14)
	for i in 25:
		for s in [-1, 1]:
			k.box(Vector3(.065, .065, .05), Vector3(c - 2.95 + i * .295, y + s * .455, f + .30), "paint", Color(2.0, 1.75, 1.0), Vector3(0, 0, 45), .004, "glow")
	_vic_coin(k, Vector3(c - 3.62, y + .02, f + .32), .66)
	k.mark("vargas_voracious", Vector3(c + .55, y, f + .3))
	for i in 9:  # upstairs, more fire
		_flame(k, Vector3(c - 3.9 + i * 1.0, 4.42, f + .10), .95, 1.3 + .4 * (i % 2), GOLD * .9 if i % 2 else HOT, .12 * (1 if i % 2 else -1))
	# the red carpet: down the steps, over the kerb and into the traffic
	var red := Color(1.55, .26, .24)
	k.box(Vector3(1.90, .03, 1.62), Vector3(c, .17, -4.20), "cloth", red, Vector3.ZERO, .004, "flat")
	k.box(Vector3(1.90, .03, .22), Vector3(c, .10, -3.28), "cloth", red * .8, Vector3(48, 0, 0), .004, "flat")
	k.box(Vector3(1.90, .012, 3.6), Vector3(c, .012, -1.42), "cloth", red, Vector3.ZERO, .002, "flat")
	for s in [-1, 1]:
		k.box(Vector3(.09, .014, 3.6), Vector3(c + s * .84, .014, -1.42), "paint", GOLD, Vector3.ZERO, .002, "flat")
		k.box(Vector3(.09, .034, 1.62), Vector3(c + s * .84, .172, -4.20), "paint", GOLD, Vector3.ZERO, .002, "flat")
	for i in 12:
		k.box(Vector3(.05, .008, .16), Vector3(c - .86 + i * .157, .010, .46), "paint", GOLD, Vector3.ZERO, .001, "flat")
	for q in [[-.5, -1.6, 20], [.35, -.7, -12]]:  # and somebody's already walked on it
		k.blot(.10, .22, Vector3(c + q[0], .020, q[1]), red * .55, "cloth", 4, .15, 10)
	if judges:
		return
	k.box(Vector3(3.9, .52, .03), Vector3(c, 2.98, f + .42), "cloth", P.CREAM * 1.5, Vector3(0, 0, -1.5), .006)
	k.box(Vector3(3.9, .06, .035), Vector3(c, 3.18, f + .42), "paint", HOT, Vector3(0, 0, -1.5), .004)
	k.box(Vector3(3.9, .06, .035), Vector3(c, 2.78, f + .42), "paint", HOT, Vector3(0, 0, -1.5), .004)
	_word(parent, "GRAND OPENING", Vector3(c, 2.97, f + .45), 62, HOT * .9, P.CREAM, Vector3(0, 0, -1.5), 3)
	for s in [-1, 1]:
		var posts := []
		for i in 2:
			var q := Vector3(c + s * 1.22, .15, -3.62 - i * .92)
			posts.append(q + Vector3(0, .92, 0))
			_stanchion(k, q)
		k.tube([posts[0], (posts[0] + posts[1]) / 2 - Vector3(0, .24, 0), posts[1]], .035, "cloth", red, 6)
		if s < 0:
			continue
		var b := Vector3(c + s * 1.85, .15, -4.10)
		k.lathe([Vector2(.001, 0), Vector2(.20, 0), Vector2(.07, .16), Vector2(.06, .62), Vector2(.30, .84), Vector2(.32, .92), Vector2(.001, .86)], b, "paint", P.INKY * 1.2, Vector3.ZERO, 12)
		_flame(k, b + Vector3(0, .88, 0), .56, .62, Color(1.9, .72, .22), .1 * s, "glow")
		_flame(k, b + Vector3(0, .88, .03), .34, .40, Color(2.0, 1.55, .55), -.1 * s, "glow")
	for s in [-1, 1]:
		for i in 6:
			var q := Vector3(c + s * (4.75 + .30 * sin(i * 2.6)) + .15, 2.25 + i * .24, -4.15 + .16 * (i % 3))
			_balloon(k, q, Vector3(c + s * 4.7 + .15, .55, -4.05), [HOT, GOLD, Color(.32, .30, .38)][i % 3])
		k.box(Vector3(.26, .30, .26), Vector3(c + s * 4.7 + .15, .30, -4.05), "paint", GOLD, Vector3.ZERO, .03)
	# a gold bust of the owner, by the owner
	k.box(Vector3(.62, .95, .52), Vector3(-3.38, .62, -3.98), "concrete", Color(1.25, 1.2, 1.15), Vector3.ZERO, .04)
	k.box(Vector3(.40, .13, .02), Vector3(-3.38, .72, -3.71), "paint", GOLD, Vector3.ZERO, .004)
	k.lathe([Vector2(.001, 0), Vector2(.17, 0), Vector2(.12, .08), Vector2(.30, .30), Vector2(.28, .40), Vector2(.10, .48), Vector2(.09, .56), Vector2(.001, .56)], Vector3(-3.38, 1.09, -3.98), "paint", GOLD, Vector3.ZERO, 12)
	_blob(k, .17, Vector3(-3.38, 1.76, -3.98), "paint", GOLD, Vector3(.92, 1.12, 1), "", 10)
	_blob(k, .17, Vector3(-3.35, 1.98, -3.93), "paint", GOLD * .82, Vector3(1.25, .80, 1.25), "", 10)
	k.box(Vector3(.20, .05, .05), Vector3(-3.38, 1.70, -3.81), "paint", GOLD * .7, Vector3.ZERO, .02)
	# the menu, on a stand, behind glass, without a number on it
	k.at(Vector3(2.30, .15, -3.72), -8)
	k.lathe([Vector2(.001, 0), Vector2(.18, 0), Vector2(.03, .05), Vector2(.026, 1.0)], Vector3.ZERO, "paint", GOLD, Vector3.ZERO, 9)
	k.box(Vector3(.60, .74, .06), Vector3(0, 1.20, 0), "paint", GOLD, Vector3(-14, 0, 0), .02)
	k.box(Vector3(.50, .64, .02), Vector3(0, 1.205, .035), "paint", P.INKY, Vector3(-14, 0, 0), .004)
	k.at()
	_word(parent, "MENU\n$$$$", Vector3(2.29, 1.36, -3.65), 34, Color(1, .82, .30), P.INKY, Vector3(-14, -8, 0), 2)

## A judge: a neighbour who dressed up for this, seated behind the table with a verdict in the air.
static func _judge(k: SetKit, p: Vector3, skin: Color, hair: Color, top: Color, look: int, score: int) -> void:
	k.lathe([Vector2(.001, 0), Vector2(.27, .02), Vector2(.28, .30), Vector2(.27, .50), Vector2(.12, .64), Vector2(.08, .74), Vector2(.001, .75)], p + Vector3(0, .50, 0), "cloth", top, Vector3.ZERO, 12)
	var h := p + Vector3(0, 1.38, .02)
	_blob(k, .17, h, "paint", skin, Vector3(.92, 1.12, 1), "", 12)
	for s in [-1, 1]:
		k.box(Vector3(.035, .045, .02), h + Vector3(s * .06, .02, .165), "paint", P.INKY, Vector3.ZERO, .004, "flat")
		k.box(Vector3(.075, .018, .02), h + Vector3(s * .065, .075, .160), "paint", P.INKY, Vector3(0, 0, s * -14), .002, "flat")
	k.box(Vector3(.09, .018, .02), h + Vector3(0, -.09, .155), "paint", P.INKY, Vector3.ZERO, .002, "flat")
	match look:
		0:  # the good hat
			k.lathe([Vector2(.32, 0), Vector2(.30, .03), Vector2(.17, .05), Vector2(.15, .18), Vector2(.001, .20)], h + Vector3(0, .09, 0), "cloth", hair, Vector3(-8, 0, 6), 16)
			_blob(k, .06, h + Vector3(.13, .17, .12), "paint", GOLD, Vector3.ONE, "", 7)
			k.lathe([Vector2(.13, 0), Vector2(.16, .03), Vector2(.13, .06)], p + Vector3(0, 1.12, 0), "paint", P.CREAM * 1.15, Vector3.ZERO, 12)
		1:  # Sunday best, no hair to speak of
			for s in [-1, 1]:
				_blob(k, .08, h + Vector3(s * .15, .03, -.02), "cloth", hair, Vector3.ONE, "", 7)
			k.box(Vector3(.09, .32, .03), p + Vector3(0, 1.0, .245), "paint", HOT, Vector3(-6, 0, 0), .006)
			k.box(Vector3(.20, .07, .03), h + Vector3(0, -.055, .165), "cloth", hair, Vector3.ZERO, .012)
		_:  # a set and curl, glasses on a chain
			for i in 7:
				var a := PI * i / 6.0
				_blob(k, .095, h + Vector3(cos(a) * .17, sin(a) * .16 + .02, -.03), "cloth", hair, Vector3.ONE, "", 7)
			for s in [-1, 1]:
				k.box(Vector3(.10, .075, .01), h + Vector3(s * .065, .02, .18), "paint", GOLD, Vector3.ZERO, .003, "flat")
				k.box(Vector3(.07, .045, .01), h + Vector3(s * .065, .02, .186), "paint", P.INKY, Vector3.ZERO, .003, "flat")
	# the arm, the card, the number
	k.tube([p + Vector3(.25, 1.02, .02), p + Vector3(.42, .98, .20), p + Vector3(.42, 1.30, .28)], .055, "cloth", top * .92, 7)
	_blob(k, .06, p + Vector3(.42, 1.34, .29), "paint", skin, Vector3.ONE, "", 7)
	k.box(Vector3(.40, .48, .02), p + Vector3(.42, 1.60, .30), "paint", P.CREAM * 1.12, Vector3(0, 0, -5), .005)
	var on: Array = {0: [0, 1, 2, 3, 4, 5], 1: [1, 2], 2: [0, 1, 6, 4, 3], 3: [0, 1, 6, 2, 3], 9: [0, 1, 2, 3, 5, 6]}[score]
	var seg := [[0, .16, 0], [.09, .08, 1], [.09, -.08, 1], [0, -.16, 0], [-.09, -.08, 1], [-.09, .08, 1], [0, 0, 0]]
	for i in on:
		k.box(Vector3(.055, .17, .012) if seg[i][2] else Vector3(.20, .055, .012), p + Vector3(.42 + seg[i][0], 1.60 + seg[i][1], .316), "paint", HOT * .9, Vector3.ZERO, .002, "flat")

static func _folding_chair(k: SetKit, p: Vector3, yaw: float, col: Color, tip := 0.0) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * SetKit._rot(Vector3(tip, 0, 0)), p)
	k.box(Vector3(.42, .04, .40), Vector3(0, .44, 0), "paint", col, Vector3.ZERO, .01)
	k.box(Vector3(.42, .24, .03), Vector3(0, .80, -.20), "paint", col, Vector3(-8, 0, 0), .01)
	for s in [-1, 1]:
		k.box(Vector3(.03, .98, .03), Vector3(s * .22, .47, -.05), "steel", Color(.8, .8, .86), Vector3(-20, 0, 0), .004)
		k.box(Vector3(.03, .56, .03), Vector3(s * .19, .24, .02), "steel", Color(.8, .8, .86), Vector3(36, 0, 0), .004)
	k.xf = keep

## A cook's table: burners, a pot, a pan going, flames that are somebody's fault.
static func _cook_table(k: SetKit, p: Vector3, cloth: Color) -> void:
	k.box(Vector3(2.1, .06, .72), p + Vector3(0, .84, 0), "steel", Color(.95, .95, 1.05), Vector3.ZERO, .02)
	k.box(Vector3(2.06, .52, .03), p + Vector3(0, .58, .35), "cloth", cloth, Vector3.ZERO, .006)
	for i in 9:
		k.cut(PackedVector2Array([Vector2(-.115, .13), Vector2(.115, .13), Vector2(0, -.08)]), .02, p + Vector3(-.92 + i * .23, .23, .35), "cloth", cloth if i % 2 else P.CREAM * 1.6)
	for sx in [-1, 1]:
		k.box(Vector3(.05, .84, .05), p + Vector3(sx * .98, .42, -.28), "steel", Color(.7, .7, .76), Vector3.ZERO, .006)
	for s in [-1, 1]:
		k.box(Vector3(.52, .09, .46), p + Vector3(s * .56, .91, 0), "paint", P.INKY, Vector3.ZERO, .02)
		for q in 3:
			_flame(k, p + Vector3(s * .56 - .14 + q * .14, .95, .14), .12, .13, Color(1.8, .8, .25), 0, "glow")
	k.lathe([Vector2(.001, 0), Vector2(.22, 0), Vector2(.23, .30), Vector2(.25, .32), Vector2(.21, .32), Vector2(.20, .26), Vector2(.001, .26)], p + Vector3(-.56, 1.02, 0), "steel", Color(.95, .95, 1.05), Vector3.ZERO, 14)
	_blob(k, .17, p + Vector3(-.56, 1.27, 0), "paint", Color(.95, .36, .20), Vector3(1.1, .35, 1.1), "", 9)
	k.tube([p + Vector3(-.50, 1.25, 0), p + Vector3(-.28, 1.70, .06)], .018, "wood", Color(1.2, 1.0, .8), 5)
	k.lathe([Vector2(.001, 0), Vector2(.19, 0), Vector2(.27, .08), Vector2(.25, .08), Vector2(.001, .03)], p + Vector3(.56, 1.02, 0), "steel", Color(.42, .42, .48), Vector3.ZERO, 14)
	k.tube([p + Vector3(.80, 1.08, .05), p + Vector3(1.20, 1.16, .14)], .022, "paint", P.INKY, 5)
	_flame(k, p + Vector3(.56, 1.05, 0), .40, .62, Color(1.9, .75, .22), .1, "glow")
	_flame(k, p + Vector3(.56, 1.05, .03), .24, .38, Color(2.0, 1.6, .6), -.1, "glow")

## Saturday: three judges, two kitchens, one table that has already lost.
static func _cookoff(k: SetKit, parent: Node) -> void:
	# the banner, lamp post to lamp post
	for x in [-7.0, 3.3]:
		k.cyl(.055, 4.9, Vector3(x, 2.55, -3.62), "paint", GOLD * .85, Vector3.ZERO, -1, 9)
	k.box(Vector3(6.4, .60, .03), Vector3(-1.85, 4.44, -3.62), "cloth", P.CREAM * 1.55, Vector3.ZERO, .006)
	k.box(Vector3(6.4, .07, .04), Vector3(-1.85, 4.17, -3.62), "paint", HOT, Vector3.ZERO, .004)
	for s in [-1, 1]:
		k.tube([Vector3(-1.85 + s * 3.2, 4.65, -3.62), Vector3(-1.85 + s * 5.15, 4.72, -3.62)], .014, "paint", P.INKY, 4, "flat")
		k.tube([Vector3(-1.85 + s * 3.2, 4.14, -3.62), Vector3(-1.85 + s * 5.15, 4.0, -3.62)], .014, "paint", P.INKY, 4, "flat")
	_word(parent, "COOK-OFF TODAY · NO BITING", Vector3(-1.85, 4.45, -3.59), 72, HOT * .9, P.CREAM, Vector3.ZERO, 3)
	for run in [[-7.0, -12.9], [3.3, 9.1]]:  # bunting out to the lamps
		var last := Vector3.ZERO
		for i in 13:
			var t := i / 12.0
			var q := Vector3(lerpf(run[0], run[1], t), 3.95 - .55 * sin(t * PI), -3.62)
			if i:
				k.tube([last, q], .010, "paint", P.INKY, 3, "flat")
				k.cut(PackedVector2Array([Vector2(-.16, 0), Vector2(.16, 0), Vector2(0, -.32)]), .01, (last + q) / 2, "cloth", [HOT * 1.3, GOLD * 1.2, P.TEAL * 1.5, P.CREAM * 1.5][i % 4])
			last = q
	# the judges, on a riser, in front of his door
	var j := Vector3(VIC_X, .15, -4.05)
	k.box(Vector3(4.1, .24, 1.30), j + Vector3(0, .12, -.05), "planks", Color(1.2, 1.05, .9), Vector3.ZERO, .02)
	k.box(Vector3(3.7, .06, .62), j + Vector3(0, .98, .22), "paint", GOLD, Vector3.ZERO, .02)
	k.box(Vector3(3.66, .74, .04), j + Vector3(0, .60, .50), "cloth", Color(.42, .34, .46), Vector3.ZERO, .01)
	for i in 8:  # swags
		k.cut(PackedVector2Array([Vector2(-.23, 0), Vector2(.23, 0), Vector2(.16, -.14), Vector2(0, -.20), Vector2(-.16, -.14)]), .03, j + Vector3(-1.61 + i * .46, .94, .53), "cloth", HOT * 1.35 if i % 2 else GOLD * 1.3)
	k.cyl(.23, .03, j + Vector3(0, .50, .53), "paint", GOLD, Vector3(90, 0, 0), -1, 18)
	k.box(Vector3(.24, .05, .03), j + Vector3(-.02, .48, .555), "steel", Color(1.2, 1.2, 1.3), Vector3(0, 0, 45), .004, "flat")
	k.box(Vector3(.24, .05, .03), j + Vector3(.02, .48, .555), "steel", Color(1.2, 1.2, 1.3), Vector3(0, 0, -45), .004, "flat")
	k.mark("judges_table", j + Vector3(0, .9, .3))
	_judge(k, j + Vector3(-1.28, .22, -.32), SKIN[1], Color(.62, .34, .62), Color(1.35, .62, .80), 0, 2)
	_judge(k, j + Vector3(-.06, .22, -.32), SKIN[2], Color(1.25, 1.22, 1.2), Color(.46, .52, .72), 1, 0)
	_judge(k, j + Vector3(1.16, .22, -.32), SKIN[0], Color(1.05, 1.02, 1.12), Color(.44, .74, .60), 2, 9)
	k.mark("judges", j + Vector3(0, 1.6, -.3))
	for i in 3:  # what they were served
		var q := j + Vector3(-1.28 + i * 1.22 - .06, 1.01, .26)
		k.lathe([Vector2(.001, 0), Vector2(.10, 0), Vector2(.17, .03), Vector2(.001, .015)], q, "paint", P.CREAM * 1.1, Vector3.ZERO, 12)
		_blob(k, .08, q + Vector3(0, .04, 0), "paint", [Color(.95, .5, .2), Color(.40, .36, .38), P.LEAF][i], Vector3(1.1, .7, 1), "", 7)
		k.cyl(.035, .15, q + Vector3(.28, .08, .02), "steel", Color(1.0, 1.15, 1.25), Vector3.ZERO, .045, 8)
	_cook_table(k, Vector3(-9.3, .15, -3.98), HOT * 1.3)
	_cook_table(k, Vector3(6.7, .15, -3.98), P.TEAL * 1.5)
	# the third table, on its side since eleven o'clock
	var t := Vector3(1.75, .15, -3.88)
	k.box(Vector3(1.75, .82, .06), t + Vector3(0, .46, 0), "planks", Color(1.35, 1.2, 1.0), Vector3(-14, 0, -5), .015)
	k.box(Vector3(1.85, .08, .09), t + Vector3(.03, .86, -.09), "steel", Color(.9, .9, .98), Vector3(-14, 0, -5), .02)
	for s in [-1, 1]:
		k.box(Vector3(.05, .05, .62), t + Vector3(s * .68, .72 - s * .06, -.38), "steel", Color(.75, .75, .82), Vector3(-14, s * 8, 0), .008)
		k.box(Vector3(.05, .05, .62), t + Vector3(s * .68, .20 - s * .05, -.30), "steel", Color(.75, .75, .82), Vector3(-14, 0, 0), .008)
	k.cut(PackedVector2Array([Vector2(-.45, .30), Vector2(.50, .36), Vector2(.62, -.10), Vector2(.30, -.36), Vector2(.05, -.20), Vector2(-.30, -.38), Vector2(-.55, -.08)]), .03, t + Vector3(.15, .52, .06), "cloth", GOLD * 1.35, Vector3(-14, 0, -5))
	for q in [[-.42, .62, .16], [.52, .38, .12], [-.1, .30, .10]]:  # sauce, on its way down
		k.cut(PackedVector2Array([Vector2(-q[2], .06), Vector2(0, .14), Vector2(q[2], .05), Vector2(q[2] * .6, -.14), Vector2(q[2] * .3, -.10), Vector2(0, -.30), Vector2(-q[2] * .4, -.12)]), .01, t + Vector3(q[0], q[1], .085), "paint", Color(1.05, .24, .14), Vector3(-14, 0, -5), "flat")
	k.mark("flipped_table", t + Vector3(0, .5, 0))
	k.lathe([Vector2(.001, 0), Vector2(.20, 0), Vector2(.21, .28), Vector2(.23, .30), Vector2(.18, .30), Vector2(.17, .05), Vector2(.001, .05)], t + Vector3(-1.10, .19, .10), "steel", Color(.95, .95, 1.05), Vector3(82, 30, 0), 14)
	_folding_chair(k, Vector3(3.55, .15, -4.25), -24, P.RED)
	_folding_chair(k, Vector3(4.35, .42, -3.95), 60, P.RED, -88)
	_folding_chair(k, Vector3(-5.1, .15, -4.25), 20, P.RED)
	_folding_chair(k, Vector3(-11.4, .15, -4.1), 30, P.RED)
	# lunch, all over the road
	for q in [[.6, -2.6, .85, .34, 3, 0], [2.5, -1.7, .62, .26, 6, 0], [-.6, 1.6, .55, .24, 9, 1], [4.4, .9, .70, .30, 4, 2], [-5.6, 2.2, .50, .22, 7, 2], [-3.6, -2.3, .42, .20, 5, 1]]:
		k.blot(q[2], q[3], Vector3(q[0], .015, q[1]), [Color(1.30, .30, .18), Color(1.5, 1.2, .55), Color(.72, .82, .40)][q[5]], "concrete", q[4], .5, 18)
	for i in 16:  # spaghetti
		var a := i * 1.7
		var o := Vector3(.7 + .55 * sin(i * 2.9), .026, -2.6 + .26 * cos(i * 1.3))
		k.box(Vector3(.46, .008, .030), o, "paint", Color(1.5, 1.22, .62), Vector3(0, rad_to_deg(a), 0), .002, "flat")
	for i in 7:
		_blob(k, .075, Vector3(.35 + i * .31, .07, -2.75 + .5 * sin(i * 2.1)), "paint", Color(.62, .36, .24), Vector3.ONE, "", 7)
	for i in 6:
		var q := Vector3(-6.2 + i * 2.15, .06, -1.9 + 3.6 * absf(sin(i * 1.7)))
		_blob(k, .07, q, "paint", [Color(1.1, .24, .16), P.LEAF * 1.2, Color(1.4, .7, .2)][i % 3], Vector3(1, .85, 1), "", 7)
	for q in [[3.5, -2.2, 0], [-1.7, 2.6, 1], [5.6, 1.9, 0], [-6.3, -.6, 1]]:  # plates, whole and otherwise
		k.lathe([Vector2(.001, 0), Vector2(.12, 0), Vector2(.20, .035), Vector2(.001, .018)], Vector3(q[0], .012, q[1]), "paint", P.CREAM * 1.1, Vector3.ZERO, 14)
		if q[2]:
			k.box(Vector3(.03, .05, .46), Vector3(q[0] + .04, .035, q[1]), "asphalt", Color(1, 1, 1), Vector3(0, 28, 0), .002, "flat")
	# the neighbourhood, at what it thinks is a safe distance
	for q in [[-11.9, 1.72, Color(.62, .44, .40), 0, 1], [-11.2, 1.6, Color(.40, .52, .60), 1, 0], [-7.6, 1.68, Color(.60, .52, .34), 0, 0], [4.55, 1.70, Color(.50, .42, .58), 1, 0], [5.15, 1.58, Color(.62, .46, .36), 0, 1], [8.15, 1.74, Color(.38, .50, .48), 1, 1], [8.8, 1.6, Color(.58, .40, .44), 0, 0]]:
		_neighbour(k, Vector3(q[0], .15, -4.72), q[1], q[2], q[3], q[4])

## Somebody watching in daylight: P.watcher with a face-coloured head and a shirt.
static func _neighbour(k: SetKit, p: Vector3, h: float, col: Color, fist: bool, hat: int) -> void:
	k.lathe([Vector2(.18, 0), Vector2(.19, h * .44), Vector2(.24, h * .48), Vector2(.25, h * .74), Vector2(.10, h * .82), Vector2(.001, h * .83)], p, "cloth", col, Vector3.ZERO, 8)
	_blob(k, .135, p + Vector3(0, h * .92, 0), "paint", SKIN[int(h * 100) % 4] * .82, Vector3(.92, 1.12, 1), "", 8)
	_blob(k, .145, p + Vector3(0, h * .95, -.035), "cloth", Color(.36, .30, .32) if hat == 0 else HOT * .9, Vector3(1, .9, 1), "", 8)
	if fist:
		k.tube([p + Vector3(.24, h * .74, 0), p + Vector3(.36, h * .88, .04), p + Vector3(.32, h * 1.10, .06)], .055, "cloth", col, 5)

# ---------------------------------------------------------------- the garage sale
## Out in front of home on a bright Saturday: the lawn full of things Octavia is done with. `crib` puts the old crib
## in the middle, roped off like it hangs in a museum.
static func garage_sale(k: SetKit, parent: Node, crib: bool) -> void:
	_home(k, parent)
	# the sign, painted on the back of something
	var sx := -4.0
	for s in [-1, 1]:
		k.box(Vector3(.09, 2.9, .07), Vector3(sx + s * 1.05, 1.45, -4.62), "wood", Color(1.25, 1.1, .95), Vector3(0, 0, s * 2), .01)
	k.box(Vector3(3.0, 1.12, .07), Vector3(sx, 2.50, -4.54), "planks", Color(1.5, 1.35, 1.15), Vector3(0, 0, -2.5), .02)
	k.box(Vector3(2.84, .98, .03), Vector3(sx, 2.50, -4.50), "cloth", P.CREAM * 1.5, Vector3(0, 0, -2.5), .006)
	_word(parent, "GARAGE SALE", Vector3(sx, 2.62, -4.47), 72, Color(.88, .20, .16), P.CREAM, Vector3(0, 0, -2.5), 3)
	_word(parent, "(NO GARAGE)", Vector3(sx + .30, 2.24, -4.47), 36, P.INKY, P.CREAM, Vector3(0, 0, -2.5), 2)
	k.cut(PackedVector2Array([Vector2(-.30, .05), Vector2(.02, .05), Vector2(.02, .14), Vector2(.24, 0), Vector2(.02, -.14), Vector2(.02, -.05), Vector2(-.30, -.05)]), .01, Vector3(sx - .85, 2.22, -4.47), "paint", P.TEAL, Vector3(0, 0, -30), "flat")
	for s in [-1, 1]:
		_balloon(k, Vector3(sx + s * 1.42, 3.30, -4.5), Vector3(sx + s * 1.30, 2.9, -4.5), [P.TEAL, P.MUSTARD][int(s > 0)], .9)
		_balloon(k, Vector3(sx + s * 1.16, 3.42, -4.55), Vector3(sx + s * 1.30, 2.9, -4.5), [P.MUSTARD, Color(.95, .52, .66)][int(s > 0)], .85)
	k.mark("sale_sign", Vector3(sx, 2.50, -4.5))
	_sale_table(k, Vector3(-3.7, .06, -3.92), P.RED * 1.35, 0)
	k.mark("sale_table", Vector3(-3.7, .9, -3.92))
	_sale_table(k, Vector3(6.2, .06, -3.95), P.TEAL * 1.5, 1)
	if crib:
		_museum_crib(k, parent, Vector3(-.75, .06, -4.15))
	else:
		_clothesline(k, -2.05, .80, 5)
		_onesie_box(k, parent, Vector3(-.35, .06, -3.82))
	# the big stuff, on the grass where the movers would have put it
	_floor_lamp(k, Vector3(-5.75, .06, -4.35))
	_tv(k, Vector3(4.15, .06, -4.05))
	_armchair(k, Vector3(-8.0, .06, -4.15), 18)
	Places.stroller(k, Vector3(-9.6, .06, -3.85), 14)
	Places.teddy(k, Vector3(-8.0, .56, -4.02), .9, 10)
	k.at(Vector3(-11.3, .06, -4.35), 6)
	k.box(Vector3(1.25, 1.55, .36), Vector3(0, .78, 0), "wood", Color(1.15, 1.0, .9), Vector3.ZERO, .02)
	k.box(Vector3(1.12, 1.40, .02), Vector3(0, .78, .18), "books", Color(1.1, 1.05, 1.0), Vector3.ZERO, .004, "flat")
	k.at()
	P.carton(k, Vector3(8.55, .06, -3.75), Vector3(.72, .42, .52), -8, false)
	_word(parent, "FREE\n(PLEASE)", Vector3(8.51, .27, -3.475), 26, P.INKY, Color(.80, .60, .36), Vector3(0, -8, 0), 2)
	for i in 4:
		_blob(k, .13, Vector3(8.32 + i * .15, .50 + .05 * (i % 2), -3.75 + .08 * (i % 2)), "paint", [P.TEAL, P.MUSTARD, Color(.95, .52, .66), P.CREAM][i], Vector3.ONE, "", 8)
	# a trike, a ball, some blocks: under a hand tall where people are about to fight
	if not crib:
		_trike(k, Vector3(3.3, .06, -3.72), -24)
	for q in [[-2.0, -3.62, .15, HOT], [5.0, -3.6, .12, P.TEAL], [-6.7, -3.62, .13, P.MUSTARD]]:
		_blob(k, q[2], Vector3(q[0], .06 + q[2], q[1]), "paint", q[3], Vector3.ONE, "", 10)
		k.cyl(q[2] * 1.015, .035, Vector3(q[0], .06 + q[2], q[1]), "paint", P.CREAM * 1.1, Vector3(0, 0, 24), -1, 10)
	for i in 9:
		k.box(Vector3(.13, .13, .13), Vector3(-7.4 + i * 1.65, .125, -3.0 + 2.2 * absf(sin(i * 2.3))), "paint", [P.RED, P.MUSTARD, P.TEAL, Color(.95, .52, .66)][i % 4], Vector3(0, i * 37, 0), .015)
	for i in 14:  # price stickers that lost their grip
		var q := Vector3(-8.0 + i * 1.22, .068 if i % 2 else .012, -2.0 + (.4 if i % 2 else 2.6) * sin(i * 1.9) + (0.0 if i % 2 else 2.4))
		k.cyl(.17, .006, q + Vector3(0, .004, 0), "paint", [Color(1.5, .95, .30), Color(.95, 1.4, .55), Color(1.45, .62, .70)][i % 3], Vector3.ZERO, -1, 9, "flat")
		for j in 3:  # a price, from up here
			k.box(Vector3(.045, .004, .11 - .03 * (j % 2)), q + Vector3(-.07 + j * .07, .011, 0), "paint", P.INKY, Vector3(0, 12 - j * 9, 0), .001, "flat")
	_blanket(k)
	_neighbour(k, Vector3(-12.6, .06, -3.9), 1.64, Color(.56, .44, .60), false, 0)
	_neighbour(k, Vector3(7.55, .06, -4.72), 1.70, Color(.46, .56, .44), false, 1)
	# pennants from the gutter down to the lawn
	for run in [[-12.4, -5.6], [-2.4, 4.2], [4.2, 10.8]]:
		var last := Vector3.ZERO
		for i in 12:
			var t := i / 11.0
			var q := Vector3(lerpf(run[0], run[1], t), 3.98 - .42 * sin(t * PI), -4.35)
			if i:
				k.tube([last, q], .009, "paint", P.INKY, 3, "flat")
				k.cut(PackedVector2Array([Vector2(-.15, 0), Vector2(.15, 0), Vector2(0, -.30)]), .01, (last + q) / 2, "cloth", [P.RED * 1.5, P.MUSTARD * 1.4, P.TEAL * 1.6, P.CREAM * 1.5][i % 4])
			last = q

## 214 by daylight: Places.doorstep's building, stoop and fence, with a deeper lawn.
static func _home(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(W * 2, 10.3), Vector3(0, 0, 3.85), "asphalt", Color(1.12, 1.08, 1.06))
	k.floor_(Vector2(W * 2, 1.45), Vector3(0, .06, -2.02), "sidewalk", Color(1.22, 1.18, 1.10))
	k.box(Vector3(W * 2, .14, .18), Vector3(0, .02, -1.22), "concrete", Color(1.2, 1.16, 1.1), Vector3.ZERO, .02)
	k.floor_(Vector2(W * 2, 2.7), Vector3(0, .05, -4.05), "grass", Color(1.45, 1.35, 1.15))
	k.floor_(Vector2(1.7, 1.5), Vector3(2.0, .064, -3.45), "sidewalk", Color(1.2, 1.15, 1.08))
	var r := RandomNumberGenerator.new()
	r.seed = 214
	for i in 40:  # tufts and dandelions
		var q := Vector3(r.randf_range(-13, 11), .055, r.randf_range(-3.5, -2.8))
		if absf(q.x - 2.0) < 1.0:
			continue
		if i % 3 == 0:
			k.cyl(.05, .02, q + Vector3(0, .02, 0), "paint", P.MUSTARD * 1.4 if i % 2 else P.CREAM * 1.2, Vector3.ZERO, -1, 6, "flat")
		else:
			k.blot(.16, .07, q + Vector3(0, .004, 0), Color(1.05, 1.15, .9), "grass", i, .5, 8)
	for i in 6:  # last year's parking, this year's oil
		k.box(Vector3(.10, .006, 2.2), Vector3(-10.0 + i * 4.2, .006, -.05), "paint", P.CREAM * 1.05, Vector3.ZERO, .001, "flat")
	for q in [[-3.4, 1.0, 1.2, .5, 3], [5.0, 2.6, 1.4, .5, 8]]:
		k.blot(q[2], q[3], Vector3(q[0], .004, q[1]), Color(.90, .88, .94), "asphalt", q[4], .3)
	# somebody small has been at the chalk
	var chalk := Color(1.7, 1.5, 1.55)
	for i in 10:
		var a := TAU * i / 10
		k.box(Vector3(.34, .004, .05), Vector3(-1.4 + cos(a) * .82, .068, -2.0 + sin(a) * .40), "paint", Color(1.75, 1.45, .7), Vector3(0, -rad_to_deg(atan2(sin(a) * .5, cos(a))), 0), .001, "flat")
	k.blot(.50, .22, Vector3(-1.4, .067, -2.0), Color(1.75, 1.45, .7), "paint", 2, .06, 16)
	for i in 5:
		for j in 4:
			k.box([Vector3(.62, .004, .04), Vector3(.04, .004, .62)][j % 2], Vector3(4.0 + i * .66, .068, -2.0) + [Vector3(0, 0, .31), Vector3(.31, 0, 0), Vector3(0, 0, -.31), Vector3(-.31, 0, 0)][j], "paint", chalk, Vector3.ZERO, .001, "flat")
	# the building
	k.box(Vector3(W * 2, 3.5, .6), Vector3(0, 1.75, BACK - .1), "brick", Color(1.18, 1.08, 1.0), Vector3.ZERO, .02)
	k.box(Vector3(W * 2, 3.6, .56), Vector3(0, 5.3, BACK - .1), "siding", Color(1.10, 1.14, 1.04), Vector3.ZERO, .02)
	k.box(Vector3(W * 2, .24, .80), Vector3(0, 3.55, BACK - .05), "paint", P.CREAM)
	k.box(Vector3(W * 2, .40, .70), Vector3(0, .2, BACK - .05), "concrete", Color(1.05, 1.02, 1.0))
	for x in [-12.6, -9.0, -6.2, -.6, 5.2, 8.6, 12.4]:
		P.window(k, Vector3(x, 2.05, BACK + .22), Vector2(1.25, 1.35), P.CREAM)
		P.window(k, Vector3(x, 4.95, BACK + .20), Vector2(1.15, 1.4), P.CREAM)
	for x in [-9.0, 5.2]:
		k.box(Vector3(1.5, .14, .34), Vector3(x, 1.18, BACK + .42), "wood", Color(1.0, .9, .85), Vector3.ZERO, .01)
		for i in 5:
			_blob(k, .13, Vector3(x - .55 + i * .28, 1.33, BACK + .44), "grass", [Color(1.4, 1.3, 1), Color(3.4, .9, 1.5)][i % 2] if x < 0 else [Color(3.4, 1.9, .9), Color(1.4, 1.3, 1)][i % 2], Vector3.ONE, "", 6)
	for i in 3:
		k.box(Vector3(2.5 - i * .1, .20, 1.35 - i * .38), Vector3(2.0, .12 + i * .20, -4.35 - i * .19), "concrete", Color(1.2, 1.16, 1.1))
	P.door(k, Vector3(2.0, .62, BACK + .22), Vector2(1.10, 2.2), Color(.34, .56, .54), true)
	k.box(Vector3(2.4, .14, 1.0), Vector3(2.0, 3.15, BACK + .65), "paint", P.CREAM)
	for s in [-1, 1]:
		k.box(Vector3(.14, 2.5, .14), Vector3(2.0 + s * 1.05, 1.86, BACK + 1.05), "paint", P.CREAM)
		k.tube([Vector3(2.0 + s * 1.18, 1.42, BACK + .5), Vector3(2.0 + s * 1.18, .95, -3.65)], .03, "paint", P.INKY, 5)
	Places.sign_(k, parent, "214", Vector3(3.55, 2.35, BACK + .26), Vector2(.52, .30), Color(.24, .27, .32), P.BRASS, P.CREAM)
	var x := -W
	while x < W:  # the fence, behind the merchandise
		if x < .55 or x > 3.4:
			k.cut(PackedVector2Array([Vector2(-.055, 0), Vector2(.055, 0), Vector2(.055, .72), Vector2(0, .82), Vector2(-.055, .72)]), .03, Vector3(x, .06, -4.80), "paint", P.CREAM * (.98 + .10 * absf(sin(x * 7.0))), Vector3(0, 0, 2.5 * sin(x * 11.0)))
		x += .335
	for seg in [[-W, .55], [3.4, W]]:
		for y in [.26, .56]:
			k.box(Vector3(seg[1] - seg[0], .06, .035), Vector3((seg[0] + seg[1]) / 2, y + .06, -4.83), "paint", P.CREAM, Vector3.ZERO, .006)
	P.tree(k, Vector3(-14.0, .05, -4.3), 3.8, Color(1.35, 1.25, .9), 3)
	P.tree(k, Vector3(10.0, .05, -4.6), 3.6, Color(1.45, 1.25, .75), 8)

## A price sticker, stuck on whatever it's on.
static func _price(k: SetKit, p: Vector3, col := Color(1.5, .95, .30), r := .075) -> void:
	k.cyl(r, .014, p, "paint", col, Vector3(90, 0, 0), -1, 9)
	k.box(Vector3(r * 1.1, r * .30, .006), p + Vector3(0, 0, .011), "paint", P.INKY, Vector3(0, 0, 8), .001, "flat")

static func _sale_table(k: SetKit, p: Vector3, cloth: Color, load_: int) -> void:
	k.box(Vector3(2.5, .06, .80), p + Vector3(0, .80, 0), "wood", Color(1.4, 1.25, 1.05), Vector3.ZERO, .02)
	for i in 10:  # a checked cloth, near enough
		k.box(Vector3(.252, .34, .02), p + Vector3(-1.134 + i * .252, .67, .41), "cloth", cloth if i % 2 else P.CREAM * 1.55, Vector3(-4, 0, 0), .004)
		k.box(Vector3(.252, .015, .82), p + Vector3(-1.134 + i * .252, .838, 0), "cloth", cloth if i % 2 else P.CREAM * 1.55, Vector3.ZERO, .003)
	for sx in [-1, 1]:
		for z in [-.30, .30]:
			k.box(Vector3(.045, .80, .045), p + Vector3(sx * 1.12, .40, z), "steel", Color(.8, .8, .88), Vector3(0, 0, sx * 4), .006)
	var t := p + Vector3(0, .85, 0)
	if load_ == 0:
		# toaster, cash tin, radio, a stack of plates, a trophy for something, a lamp with no pride
		k.box(Vector3(.40, .27, .24), t + Vector3(-.98, .14, .08), "steel", Color(1.15, 1.18, 1.3), Vector3(0, 12, 0), .06)
		for z in [-.05, .05]:
			k.box(Vector3(.27, .02, .035), t + Vector3(-.98, .278, .08 + z), "paint", P.INKY, Vector3(0, 12, 0), .003)
		k.box(Vector3(.20, .16, .03), t + Vector3(-1.02, .33, .08), "crate", Color(1.7, 1.3, .9), Vector3(0, 12, 4), .01)  # the toast is included
		_price(k, t + Vector3(-.93, .15, .215))
		k.box(Vector3(.34, .17, .24), t + Vector3(-.42, .09, .20), "paint", Color(.34, .56, .42), Vector3(0, -8, 0), .02)   # the cash tin, open
		k.box(Vector3(.34, .03, .24), t + Vector3(-.41, .28, .06), "paint", Color(.34, .56, .42), Vector3(-72, -8, 0), .01)
		for i in 3:
			k.box(Vector3(.09, .012, .17), t + Vector3(-.52 + i * .10, .185, .20), "paint", Color(.62, .92, .58), Vector3(0, -8 + i * 5, 0), .002)
		k.box(Vector3(.46, .28, .16), t + Vector3(.12, .15, -.12), "paint", P.MUSTARD, Vector3(0, -6, 0), .04)
		k.cyl(.085, .02, t + Vector3(.00, .15, -.03), "paint", P.INKY, Vector3(90, 0, 0), -1, 12)
		k.box(Vector3(.16, .05, .02), t + Vector3(.22, .21, -.045), "paint", P.CREAM, Vector3(0, -6, 0), .003)
		k.tube([t + Vector3(.30, .28, -.14), t + Vector3(.46, .66, -.18)], .010, "steel", Color(.9, .9, 1.0), 4)
		_price(k, t + Vector3(.23, .11, -.035), Color(.95, 1.4, .55))
		Places.trophy(k, t + Vector3(.58, 0, .05), .62)
		for i in 5:
			k.lathe([Vector2(.001, 0), Vector2(.10, 0), Vector2(.15, .025), Vector2(.001, .012)], t + Vector3(.94, i * .028, .12), "paint", P.CREAM * (1.0 + .06 * (i % 2)), Vector3.ZERO, 10)
		k.lathe([Vector2(.05, 0), Vector2(.06, .10), Vector2(.05, .10), Vector2(.04, .02)], t + Vector3(.94, .14, .12), "paint", P.TEAL, Vector3.ZERO, 9)
	else:
		# a gramophone, a fan, books, a clock that was right once
		k.box(Vector3(.40, .16, .36), t + Vector3(-.88, .08, 0), "wood", Color(1.3, 1.1, .95), Vector3(0, 10, 0), .02)
		k.lathe([Vector2(.03, 0), Vector2(.05, .16), Vector2(.12, .32), Vector2(.26, .44), Vector2(.24, .44), Vector2(.02, .10)], t + Vector3(-.90, .18, -.04), "paint", GOLD, Vector3(38, 0, -14), 12)
		_price(k, t + Vector3(-.86, .09, .20))
		for i in 6:
			k.box(Vector3(.28, .055, .20), t + Vector3(-.28 + .02 * (i % 3), .03 + i * .057, .08), "cloth", [P.RED, P.TEAL, P.MUSTARD, PLUM, P.CREAM, P.LEAF][i] * 1.35, Vector3(0, i * 13 - 30, 0), .008)
		k.lathe([Vector2(.001, 0), Vector2(.13, 0), Vector2(.04, .05), Vector2(.03, .20)], t + Vector3(.28, 0, 0), "paint", P.TEAL, Vector3.ZERO, 10)
		k.cyl(.19, .05, t + Vector3(.28, .36, .02), "steel", Color(1.1, 1.1, 1.2), Vector3(90, 0, 0), -1, 14)
		for i in 3:
			k.box(Vector3(.08, .30, .012), t + Vector3(.28, .36, .055), "paint", P.TEAL * 1.1, Vector3(0, 0, i * 60), .003, "flat")
		k.cyl(.17, .08, t + Vector3(.72, .18, .06), "paint", P.RED, Vector3(90, 0, 0), -1, 14)
		k.cyl(.135, .02, t + Vector3(.72, .18, .105), "paint", P.CREAM * 1.1, Vector3(90, 0, 0), -1, 14)
		k.box(Vector3(.02, .10, .01), t + Vector3(.72, .215, .12), "paint", P.INKY, Vector3.ZERO, .002, "flat")
		k.box(Vector3(.07, .02, .01), t + Vector3(.75, .18, .12), "paint", P.INKY, Vector3.ZERO, .002, "flat")
		_price(k, t + Vector3(1.02, .10, .20), Color(1.45, .62, .70))
		k.lathe([Vector2(.001, 0), Vector2(.09, 0), Vector2(.13, .16), Vector2(.05, .30), Vector2(.07, .36)], t + Vector3(1.04, 0, .06), "paint", Color(.46, .52, .86), Vector3.ZERO, 11)

## One very small onesie, hung by the shoulders at p.
static func _onesie(k: SetKit, p: Vector3, col: Color, pic: int, tilt := 0.0) -> void:
	k.at(p, 0, 1.28)
	p = Vector3.ZERO
	var o := PackedVector2Array([Vector2(-.09, 0), Vector2(-.17, .0), Vector2(-.34, -.13), Vector2(-.27, -.25), Vector2(-.18, -.19), Vector2(-.20, -.46), Vector2(-.17, -.56), Vector2(-.07, -.66), Vector2(.07, -.66), Vector2(.17, -.56), Vector2(.20, -.46), Vector2(.18, -.19), Vector2(.27, -.25), Vector2(.34, -.13), Vector2(.17, .0), Vector2(.09, 0), Vector2(0, -.06)])
	k.cut(o, .05, p, "cloth", col, Vector3(0, 0, tilt))
	var c := p + Vector3(sin(deg_to_rad(tilt)) * .3, -.30, .032)
	match pic:
		0:
			for i in 3:
				k.box(Vector3(.35, .045, .008), c + Vector3(0, .08 - i * .10, 0), "cloth", P.CREAM * 1.6, Vector3(0, 0, tilt), .002, "flat")
		1:  # a star
			var star := PackedVector2Array()
			for i in 10:
				star.append(Vector2(cos(TAU * i / 10 + PI / 2), sin(TAU * i / 10 + PI / 2)) * (.12 if i % 2 == 0 else .052))
			k.cut(star, .008, c, "paint", P.MUSTARD * 1.3, Vector3(0, 0, tilt), "flat")
		_:  # a heart
			k.cut(PackedVector2Array([Vector2(0, -.12), Vector2(-.12, .02), Vector2(-.10, .09), Vector2(-.05, .11), Vector2(0, .06), Vector2(.05, .11), Vector2(.10, .09), Vector2(.12, .02)]), .008, c, "paint", HOT, Vector3(0, 0, tilt), "flat")
	for s in [-1, 1]:  # pegs
		k.box(Vector3(.03, .12, .06), p + Vector3(s * .12, .02, 0), "wood", Color(1.6, 1.4, 1.1), Vector3.ZERO, .004)
	k.at()

static func _clothesline(k: SetKit, x0: float, x1: float, n: int) -> void:
	var z := -4.30
	for x in [x0, x1]:
		k.box(Vector3(.08, 2.35, .08), Vector3(x, 1.22, z), "wood", Color(1.3, 1.15, 1.0), Vector3(0, 0, 2 if x == x0 else -2), .012)
		k.box(Vector3(.40, .07, .07), Vector3(x, 2.34, z), "wood", Color(1.3, 1.15, 1.0), Vector3.ZERO, .012)
	var pts := []
	for i in 9:
		var t := i / 8.0
		pts.append(Vector3(lerpf(x0, x1, t), 2.36 - .16 * sin(t * PI), z))
	k.tube(pts, .012, "paint", P.CREAM, 4, "flat")
	for i in n:
		var t := (i + .62) / (n + .24)
		_onesie(k, Vector3(lerpf(x0, x1, t), 2.34 - .16 * sin(t * PI), z + .01), [Color(1.35, .62, .80), Color(.52, 1.05, 1.02), Color(1.45, 1.05, .40), Color(.86, .70, 1.25), Color(1.25, .48, .40)][i % 5], i % 3, 4.0 * sin(i * 2.1))

## Box of onesies: $20. The box is not part of the negotiation.
static func _onesie_box(k: SetKit, parent: Node, p: Vector3) -> void:
	P.crate(k, p, Vector3(1.15, .40, .62), 0, Color(1.35, 1.2, 1.05))
	var b := p + Vector3(0, .42, 0)
	k.box(Vector3(1.02, .50, .54), b + Vector3(0, .25, 0), "cardboard", Color(1.35, 1.25, 1.15), Vector3.ZERO, .015)
	for s in [-1, 1]:
		k.box(Vector3(.36, .02, .52), b + Vector3(s * .64, .43, 0), "cardboard", Color(1.45, 1.35, 1.2), Vector3(0, 0, s * -32), .004)
	for i in 9:  # overflowing, rolled the way the video said
		k.cyl(.10, .30, b + Vector3(-.40 + (i % 5) * .20, .52 + (.11 if i > 4 else 0.0), -.10 + .16 * (i % 2)), "cloth", [Color(1.35, .62, .80), Color(.52, 1.05, 1.02), Color(1.45, 1.05, .40), Color(1.5, 1.45, 1.3), Color(.86, .70, 1.25)][i % 5], Vector3(80, i * 9 - 30, 0), -1, 9)
	_word(parent, "ONESIES", b + Vector3(-.05, .20, .285), 36, P.INKY, Color(.85, .64, .40), Vector3.ZERO, 2)
	k.at(b + Vector3(.66, .46, .33), 0)
	k.cyl(.27, .02, Vector3.ZERO, "paint", Color(1.5, 1.1, .30), Vector3(90, 0, 0), -1, 16)
	k.at()
	_word(parent, "$20", b + Vector3(.66, .46, .35), 52, Color(.80, .14, .12), Color(1, .84, .34), Vector3(0, 0, 8), 2)
	k.mark("onesies", b + Vector3(0, .3, 0))

static func _museum_crib(k: SetKit, parent: Node, p: Vector3) -> void:
	k.box(Vector3(3.0, 2.35, .06), p + Vector3(0, 1.30, -.62), "cloth", PLUM * 1.25, Vector3.ZERO, .01)   # a bedsheet, playing velvet
	for i in 9:
		k.box(Vector3(.05, 2.2, .03), p + Vector3(-1.3 + i * .325, 1.28, -.58), "cloth", PLUM * (.95 if i % 2 else 1.5), Vector3.ZERO, .008)
	k.box(Vector3(3.2, .10, .12), p + Vector3(0, 2.50, -.60), "paint", GOLD, Vector3.ZERO, .02)
	for s in [-1, 1]:
		_blob(k, .09, p + Vector3(s * 1.62, 2.50, -.60), "paint", GOLD, Vector3.ONE, "", 8)
	k.box(Vector3(2.7, .44, 1.06), p + Vector3(0, .22, -.02), "planks", Color(1.35, 1.2, 1.05), Vector3.ZERO, .03)
	k.box(Vector3(2.4, .02, .90), p + Vector3(0, .455, -.02), "rug", Color(1.3, 1.2, 1.2), Vector3.ZERO, .004, "flat")
	k.box(Vector3(2.78, .06, .06), p + Vector3(0, .41, .51), "paint", GOLD, Vector3.ZERO, .01)
	Places.crib(k, p + Vector3(0, .46, -.05), 1.42, 8, Color(1.9, 1.75, 1.5))
	k.at(p + Vector3(0, .46, -.05), 8, 1.42)
	_blob(k, .13, Vector3(-.30, .60, .02), "cloth", Color(1.65, .95, 1.1), Vector3(1.3, .7, 1), "", 9)   # her old pillow
	for s in [-1, 1]:  # the ribbon, corner to corner, and its bow
		k.box(Vector3(.07, .70, .012), Vector3(0, .66, s * .345), "cloth", HOT * 1.35, Vector3.ZERO, .002)
	k.box(Vector3(1.30, .08, .014), Vector3(0, .80, .350), "cloth", HOT * 1.35, Vector3.ZERO, .002)
	for s in [-1, 1]:
		k.cut(PackedVector2Array([Vector2(0, 0), Vector2(s * .20, .12), Vector2(s * .24, 0), Vector2(s * .20, -.10)]), .04, Vector3(0, .82, .375), "cloth", HOT * 1.5)
		k.cut(PackedVector2Array([Vector2(0, 0), Vector2(s * .16, -.26), Vector2(s * .08, -.28), Vector2(s * -.02, -.05)]), .02, Vector3(0, .80, .372), "cloth", HOT * 1.3)
	_blob(k, .045, Vector3(0, .82, .40), "cloth", HOT * 1.5, Vector3.ONE, "", 8)
	k.at()
	k.mark("crib", p + Vector3(0, 1.35, 0))
	var posts := []
	for i in 4:
		var q: Vector3 = p + [Vector3(-1.55, 0, -.35), Vector3(-1.55, 0, .54), Vector3(1.55, 0, .54), Vector3(1.55, 0, -.35)][i]
		_stanchion(k, q)
		posts.append(q + Vector3(0, .92, 0))
	for i in 3:
		var a: Vector3 = posts[i]; var b: Vector3 = posts[i + 1]
		var sag := .40 if i == 1 else .18
		k.tube([a, a.lerp(b, .25) - Vector3(0, sag * .75, 0), a.lerp(b, .5) - Vector3(0, sag, 0), a.lerp(b, .75) - Vector3(0, sag * .75, 0), b], .036, "cloth", Color(1.45, .28, .26), 6)
	# the tag
	k.box(Vector3(.80, .42, .02), p + Vector3(1.10, 1.92, .46), "paint", GOLD, Vector3(0, 0, -7), .006)
	k.box(Vector3(.72, .34, .02), p + Vector3(1.10, 1.92, .466), "cloth", P.CREAM * 1.55, Vector3(0, 0, -7), .006)
	k.tube([p + Vector3(.92, 2.10, .46), p + Vector3(.86, 2.0, .30)], .012, "paint", P.INKY, 4)
	_word(parent, "SOLD?", p + Vector3(1.10, 1.92, .485), 46, Color(.80, .14, .12), P.CREAM, Vector3(0, 0, -7), 2)

static func _stanchion(k: SetKit, p: Vector3) -> void:
	k.lathe([Vector2(.001, 0), Vector2(.17, 0), Vector2(.16, .05), Vector2(.03, .08), Vector2(.028, .90), Vector2(.07, .94), Vector2(.05, 1.02), Vector2(.001, 1.04)], p, "paint", GOLD, Vector3.ZERO, 9)

## The road's share of it: chalk arrows, odd socks, and a blanket of things that are all the same price.
static func _blanket(k: SetKit) -> void:
	var chalk := Color(1.75, 1.45, .75)
	for q in [[-4.2, .9, 38], [1.1, .7, -32], [4.9, 2.7, -52]]:  # this way
		k.at(Vector3(q[0], .010, q[1]), 90 - q[2])
		k.box(Vector3(1.05, .004, .12), Vector3(-.25, 0, 0), "paint", chalk, Vector3.ZERO, .001, "flat")
		for s in [-1, 1]:
			k.box(Vector3(.55, .004, .12), Vector3(.12, .002, s * .17), "paint", chalk, Vector3(0, s * 40, 0), .001, "flat")
	k.at(Vector3(-1.6, .010, 2.45), 7)
	k.box(Vector3(3.0, .012, 1.35), Vector3.ZERO, "cloth", P.CREAM * 1.45, Vector3.ZERO, .002, "flat")
	for i in 6:
		k.box(Vector3(.25, .006, 1.35), Vector3(-1.25 + i * .5, .008, 0), "cloth", Color(.62, .92, 1.10), Vector3.ZERO, .001, "flat")
	for i in 3:
		k.box(Vector3(3.0, .006, .21), Vector3(0, .011, -.45 + i * .45), "cloth", Color(.42, .66, .92), Vector3.ZERO, .001, "flat")
	for i in 5:  # paperbacks and tapes
		k.box(Vector3(.26, .045, .36), Vector3(-1.15 + i * .31, .035, -.34 + .10 * (i % 2)), "cloth", [P.RED, P.MUSTARD, P.TEAL, PLUM, P.LEAF][i] * 1.35, Vector3(0, i * 31 - 40, 0), .008)
		k.box(Vector3(.16, .004, .05), Vector3(-1.15 + i * .31, .061, -.38 + .10 * (i % 2)), "paint", P.CREAM, Vector3(0, i * 31 - 40, 0), .001, "flat")
	for i in 3:  # toy cars
		var q := Vector3(-.95 + i * .46, .055, .34)
		k.box(Vector3(.26, .06, .13), q, "paint", [HOT, P.TEAL, P.MUSTARD][i], Vector3(0, i * 50 - 20, 0), .02)
		k.box(Vector3(.13, .05, .11), q + Vector3(0, .05, 0), "paint", P.CREAM, Vector3(0, i * 50 - 20, 0), .015)
	k.cyl(.13, .03, Vector3(.62, .035, .30), "paint", P.INKY, Vector3.ZERO, -1, 16)                 # a record
	k.cyl(.045, .034, Vector3(.62, .036, .30), "paint", P.RED, Vector3.ZERO, -1, 10)
	_blob(k, .075, Vector3(1.02, .08, .18), "paint", Color(.95, .52, .66), Vector3.ONE, "", 9)       # a rattle
	k.tube([Vector3(1.05, .05, .20), Vector3(1.24, .04, .36)], .018, "paint", P.CREAM, 5)
	k.lathe([Vector2(.001, 0), Vector2(.13, 0), Vector2(.21, .05), Vector2(.001, .03)], Vector3(.86, .02, -.36), "paint", P.MUSTARD, Vector3.ZERO, 12)
	k.at()
	for q in [[-4.3, 2.9, 20, 0], [.9, -.7, -40, 1], [4.6, 3.0, 70, 2], [-7.9, .3, 10, 1], [3.4, 2.2, 140, 0], [7.8, .7, 200, 2]]:  # odd socks
		k.at(Vector3(q[0], .014, q[1]), q[2])
		k.cut(PackedVector2Array([Vector2(-.07, .20), Vector2(.07, .20), Vector2(.07, -.02), Vector2(.20, -.09), Vector2(.18, -.18), Vector2(-.03, -.18), Vector2(-.07, -.08)]), .02, Vector3.ZERO, "cloth", [Color(1.35, .62, .80), Color(.52, 1.05, 1.02), Color(1.45, 1.05, .40)][q[3]], Vector3(-90, 0, 0), "flat")
		k.box(Vector3(.14, .004, .045), Vector3(0, .012, -.16), "cloth", P.CREAM * 1.5, Vector3.ZERO, .001, "flat")
	k.at()

static func _floor_lamp(k: SetKit, p: Vector3) -> void:
	k.lathe([Vector2(.001, 0), Vector2(.20, 0), Vector2(.17, .05), Vector2(.03, .09), Vector2(.025, 1.35)], p, "paint", GOLD * .8, Vector3(0, 0, -4), 10)
	k.lathe([Vector2(.34, 0), Vector2(.20, .40), Vector2(.18, .40), Vector2(.31, .02)], p + Vector3(.10, 1.28, 0), "cloth", Color(1.55, .78, .52), Vector3(0, 0, -13), 14)
	for i in 8:  # the fringe
		var a := PI * i / 7.0
		k.box(Vector3(.02, .10, .02), p + Vector3(.10 + cos(a) * .32, 1.25 - cos(a) * -.07, sin(a) * .32), "cloth", P.MUSTARD * 1.4, Vector3.ZERO, .002)
	_price(k, p + Vector3(.14, 1.46, .29))

static func _tv(k: SetKit, p: Vector3) -> void:
	P.milk_crate(k, p + Vector3(-.20, 0, 0), P.RED, 4)
	P.milk_crate(k, p + Vector3(.22, 0, 0), P.TEAL, -3)
	var t := p + Vector3(0, .33, 0)
	k.box(Vector3(1.0, .74, .50), t + Vector3(0, .37, 0), "wood", Color(1.3, 1.1, .95), Vector3.ZERO, .04)
	k.box(Vector3(.66, .56, .03), t + Vector3(-.12, .38, .25), "paint", P.INKY, Vector3.ZERO, .01)
	k.box(Vector3(.58, .48, .03), t + Vector3(-.12, .38, .262), "steel", Color(.62, .84, .92), Vector3.ZERO, .008)
	k.cut(PackedVector2Array([Vector2(-.12, -.20), Vector2(-.04, -.20), Vector2(.12, .20), Vector2(.04, .20)]), .004, t + Vector3(-.22, .38, .282), "paint", Color(1.5, 1.6, 1.6), Vector3.ZERO, "flat")
	for i in 2:
		k.cyl(.05, .04, t + Vector3(.36, .54 - i * .16, .265), "paint", GOLD, Vector3(90, 0, 0), -1, 10)
	for s in [-1, 1]:
		k.tube([t + Vector3(0, .74, 0), t + Vector3(s * .34, 1.22, -.05)], .011, "steel", Color(1.0, 1.0, 1.1), 4)
	_price(k, t + Vector3(.36, .20, .27), Color(.95, 1.4, .55), .09)

static func _armchair(k: SetKit, p: Vector3, yaw: float) -> void:
	k.at(p, yaw)
	var col := Color(.62, .80, .46)
	k.box(Vector3(1.0, .30, .80), Vector3(0, .30, 0), "cloth", col, Vector3.ZERO, .06)
	k.box(Vector3(.62, .16, .66), Vector3(0, .50, .05), "cloth", col * 1.25, Vector3.ZERO, .06)
	k.box(Vector3(.96, .86, .22), Vector3(0, .78, -.32), "cloth", col, Vector3(-8, 0, 0), .09)
	for s in [-1, 1]:
		k.box(Vector3(.22, .42, .78), Vector3(s * .44, .56, .02), "cloth", col * 1.1, Vector3.ZERO, .08)
		k.box(Vector3(.07, .14, .07), Vector3(s * .42, .08, .34), "wood", Color(.9, .8, .7), Vector3.ZERO, .01)
	k.box(Vector3(.24, .20, .02), Vector3(.30, .92, -.19), "cloth", P.MUSTARD * 1.4, Vector3(-8, 0, 12), .004)  # a patch, honestly disclosed
	_price(k, Vector3(-.44, .62, .42), Color(1.45, .62, .70), .09)
	k.at()

static func _trike(k: SetKit, p: Vector3, yaw: float) -> void:
	k.at(p, yaw)
	for q in [[.34, 0.0, .17], [-.26, .17, .12], [-.26, -.17, .12]]:
		k.cyl(q[2], .05, Vector3(q[0], q[2], q[1]), "paint", P.INKY, Vector3(90, 0, 0), -1, 12)
		k.cyl(q[2] * .55, .06, Vector3(q[0], q[2], q[1]), "paint", P.CREAM, Vector3(90, 0, 0), -1, 10)
	k.tube([Vector3(-.26, .12, 0), Vector3(-.10, .30, 0), Vector3(.22, .34, 0), Vector3(.34, .17, .05)], .028, "paint", HOT, 6)
	k.tube([Vector3(.22, .34, 0), Vector3(.16, .56, 0)], .024, "paint", HOT, 6)
	k.tube([Vector3(.16, .56, -.18), Vector3(.16, .56, .18)], .022, "steel", Color(1.0, 1.0, 1.1), 6)
	k.box(Vector3(.22, .05, .18), Vector3(-.10, .36, 0), "leather", Color(.4, .4, .48), Vector3.ZERO, .02)
	k.at()
