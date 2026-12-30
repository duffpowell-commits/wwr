class_name PropShapes
## The studio's own props, shaped from bevelled boxes, turned profiles and pipes onto a SetKit. Real-world
## sizes against Duff (1.8 m). `p` is where a prop stands on the floor; every one faces +Z (the camera).

const INKY := Color(.20, .18, .22)
const CREAM := Color(1.02, .98, .90)
const RED := Color(.86, .28, .22)
const TEAL := Color(.30, .66, .66)
const MUSTARD := Color(.98, .74, .28)
const LEAF := Color(.42, .62, .34)
const BRASS := Color(.92, .72, .34)
const BROWN := Color(.62, .44, .30)

# ---------------------------------------------------------------- street
static func lamp_post(k: SetKit, p: Vector3, lit := true, h := 3.9) -> void:
	k.lathe([Vector2(.001, 0), Vector2(.17, 0), Vector2(.17, .12), Vector2(.10, .30), Vector2(.075, .34), Vector2(.055, 1.0), Vector2(.05, h)], p, "paint", Color(.24, .26, .28), Vector3.ZERO, 10)
	k.tube([p + Vector3(0, h - .1, 0), p + Vector3(0, h + .16, .16), p + Vector3(0, h + .20, .55)], .035, "paint", Color(.24, .26, .28))
	k.lathe([Vector2(.05, .16), Vector2(.09, .12), Vector2(.24, -.02), Vector2(.23, -.05)], p + Vector3(0, h + .10, .62), "paint", Color(.24, .26, .28), Vector3.ZERO, 12)
	k.ball(.13, p + Vector3(0, h + .06, .62), "paint", Color(1.7, 1.4, .85) if lit else Color(.95, .93, .86), Vector3(1, .7, 1), "glow" if lit else "")
	k.box(Vector3(.30, .22, .02), p + Vector3(0, 1.55, .07), "paint", Color(.95, .92, .82), Vector3(0, 0, -3))  # a lost-something flyer

static func hydrant(k: SetKit, p: Vector3, col := RED) -> void:
	k.lathe([Vector2(.001, 0), Vector2(.15, 0), Vector2(.15, .07), Vector2(.105, .09), Vector2(.105, .46), Vector2(.14, .48), Vector2(.14, .54), Vector2(.11, .58), Vector2(.07, .68), Vector2(.03, .70), Vector2(.03, .75), Vector2(.001, .75)], p, "paint", col, Vector3.ZERO, 12)
	for s in [-1, 1]:
		k.cyl(.055, .12, p + Vector3(s * .14, .38, 0), "paint", col.darkened(.15), Vector3(0, 0, 90), -1, 10)
	k.cyl(.075, .12, p + Vector3(0, .36, .13), "paint", col.darkened(.15), Vector3(90, 0, 0), -1, 10)

static func trash_can(k: SetKit, p: Vector3, col := Color(.80, .84, .88), lid := true) -> void:
	k.lathe([Vector2(.001, 0), Vector2(.24, 0), Vector2(.25, .04), Vector2(.30, .70), Vector2(.32, .70), Vector2(.32, .74), Vector2(.28, .74), Vector2(.27, .55), Vector2(.001, .55)], p, "corrugated", col, Vector3.ZERO, 16)
	if lid:
		k.lathe([Vector2(.34, 0), Vector2(.34, .04), Vector2(.22, .10), Vector2(.001, .12)], p + Vector3(.04, .74, 0), "steel", col, Vector3(0, 0, 5), 16)
		k.box(Vector3(.14, .05, .04), p + Vector3(.03, .88, 0), "steel", col.darkened(.3))

static func dumpster(k: SetKit, p: Vector3, col := Color(.36, .60, .46), open := true) -> void:
	k.cut(PackedVector2Array([Vector2(-.55, .12), Vector2(.60, .12), Vector2(.72, 1.12), Vector2(-.55, 1.30)]), 1.9, p, "paint", col, Vector3(0, -90, 0))
	for x in [-.62, 0.0, .62]:
		k.box(Vector3(.09, .92, .07), p + Vector3(x, .62, .66), "paint", col.darkened(.22), Vector3(-7, 0, 0))
	k.box(Vector3(2.0, .10, .10), p + Vector3(0, 1.12, .72), "paint", col.darkened(.22))
	for s in [-1, 1]:
		k.box(Vector3(.92, .05, 1.28), p + Vector3(s * .48, 1.30 if s < 0 or not open else 1.62, .06 if s < 0 or not open else -.42), "paint", Color(.27, .27, .31), Vector3(8 if s < 0 or not open else 78, 0, 0))
		k.box(Vector3(.10, .16, .42), p + Vector3(s * 1.02, .82, .2), "steel", Color(.7, .7, .74))
		k.cyl(.08, .07, p + Vector3(s * .75, .08, .45), "paint", INKY, Vector3(0, 0, 90))
	if open:
		k.ball(.30, p + Vector3(.45, 1.22, .1), "leather", Color(.30, .29, .34), Vector3(1.2, .8, 1))
		k.ball(.22, p + Vector3(.78, 1.26, .22), "leather", Color(.95, .95, .95), Vector3(1, .9, 1))
	k.box(Vector3(.50, .26, .01), p + Vector3(-.32, .68, .69), "paint", CREAM, Vector3(-7, 0, -3), .003)

static func bags(k: SetKit, p: Vector3, n := 3) -> void:
	for i in n:
		var q := p + Vector3(i * .42 - .3, .22, (i % 2) * .22)
		k.ball(.28, q, "leather", Color(.28, .27, .32) if i % 2 == 0 else Color(.34, .35, .42), Vector3(1.05, .85, .95))
		k.lathe([Vector2(.05, 0), Vector2(.03, .05), Vector2(.09, .13), Vector2(.001, .10)], q + Vector3(.02, .21, 0), "leather", Color(.28, .27, .32), Vector3(8, 0, -10), 8)

static func cone_(k: SetKit, p: Vector3, tip := 0.0) -> void:
	k.box(Vector3(.34, .04, .34), p + Vector3(0, .02, 0), "paint", INKY)
	k.lathe([Vector2(.13, .03), Vector2(.10, .20), Vector2(.10, .20), Vector2(.075, .34)], p, "paint", Color(1.05, .46, .18), Vector3(0, 0, tip), 12)
	k.lathe([Vector2(.10, .20), Vector2(.075, .32)], p + Vector3(0, 0, 0), "paint", CREAM, Vector3(0, 0, tip), 12)
	k.lathe([Vector2(.075, .32), Vector2(.03, .54), Vector2(.001, .55)], p, "paint", Color(1.05, .46, .18), Vector3(0, 0, tip), 12)

static func news_box(k: SetKit, p: Vector3, col := TEAL) -> void:
	k.box(Vector3(.48, .62, .40), p + Vector3(0, .72, 0), "paint", col)
	k.cyl(.05, .42, p + Vector3(0, .21, 0), "steel", Color(.6, .6, .65))
	k.box(Vector3(.36, .03, .30), p + Vector3(0, .02, 0), "steel", Color(.6, .6, .65))
	k.box(Vector3(.36, .30, .02), p + Vector3(0, .80, .20), "paint", CREAM)
	k.box(Vector3(.30, .05, .03), p + Vector3(0, .88, .21), "paint", INKY, Vector3.ZERO, .003)
	k.box(Vector3(.36, .08, .02), p + Vector3(0, .55, .20), "paint", col.darkened(.35))

static func meter(k: SetKit, p: Vector3) -> void:
	k.cyl(.030, 1.05, p + Vector3(0, .52, 0), "steel", Color(.62, .63, .68), Vector3.ZERO, -1, 8)
	k.lathe([Vector2(.05, 0), Vector2(.10, .06), Vector2(.105, .24), Vector2(.07, .32), Vector2(.001, .34)], p + Vector3(0, 1.02, 0), "paint", Color(.50, .54, .60), Vector3.ZERO, 12)
	k.box(Vector3(.11, .07, .03), p + Vector3(0, 1.22, .085), "paint", Color(.95, .9, .7))
	k.box(Vector3(.10, .035, .03), p + Vector3(0, 1.12, .09), "paint", RED)

static func bench(k: SetKit, p: Vector3, w := 1.9) -> void:
	for i in 3:
		k.box(Vector3(w, .05, .13), p + Vector3(0, .46, -.16 + i * .16), "planks", Color(1.1, .95, .8))
		k.box(Vector3(w, .12, .04), p + Vector3(0, .62 + i * .16, -.27 - i * .03), "planks", Color(1.1, .95, .8), Vector3(-8, 0, 0))
	for s in [-1, 1]:
		k.box(Vector3(.07, .46, .46), p + Vector3(s * (w / 2 - .18), .23, -.02), "paint", INKY)
		k.box(Vector3(.06, .62, .06), p + Vector3(s * (w / 2 - .18), .76, -.28), "paint", INKY, Vector3(-8, 0, 0))

static func bus_shelter(k: SetKit, p: Vector3) -> void:
	for x in [-1.5, 1.5]:
		for z in [-.45, .45]:
			k.box(Vector3(.08, 2.45, .08), p + Vector3(x, 1.22, z), "paint", Color(.30, .34, .38))
	k.box(Vector3(3.4, .12, 1.3), p + Vector3(0, 2.50, .06), "paint", Color(.30, .34, .38), Vector3(3, 0, 0))
	k.box(Vector3(3.3, .22, .06), p + Vector3(0, 2.62, .70), "paint", TEAL)
	for i in 3:
		k.box(Vector3(.96, 1.62, .03), p + Vector3(-1.0 + i * 1.0, 1.30, -.46), "steel", Color(.62, .86, .92), Vector3.ZERO, .01)
	k.box(Vector3(3.0, .06, .05), p + Vector3(0, .46, -.45), "paint", Color(.30, .34, .38))
	k.box(Vector3(.03, 1.62, .80), p + Vector3(1.5, 1.30, 0), "paint", MUSTARD)  # the ad panel
	k.box(Vector3(.05, .80, .56), p + Vector3(1.48, 1.45, 0), "paint", RED)
	bench(k, p + Vector3(-.2, 0, -.1), 2.0)
	for q in [[-.9, 1.6, 12], [.2, 1.1, -20], [.9, 1.75, 40]]:  # scratched tags on the glass
		k.box(Vector3(.36, .05, .01), p + Vector3(q[0], q[1], -.43), "paint", Color(.95, .95, .98), Vector3(0, 0, q[2]), .002, "flat")

static func crate(k: SetKit, p: Vector3, s := Vector3(.62, .46, .46), yaw := 0.0, col := Color.WHITE) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)
	k.box(s, Vector3(0, s.y / 2, 0), "crate", col)
	for y in [.06, s.y - .06]:
		k.box(Vector3(s.x + .03, .07, .03), Vector3(0, y, s.z / 2 + .005), "wood", col.darkened(.15))
	for x in [-s.x / 2 + .04, s.x / 2 - .04]:
		k.box(Vector3(.07, s.y, .03), Vector3(x, s.y / 2, s.z / 2 + .012), "wood", col.darkened(.15))
	k.xf = keep

static func milk_crate(k: SetKit, p: Vector3, col := TEAL, yaw := 0.0) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)
	for y in [.04, .16, .29]:
		for s in [-1, 1]:
			k.box(Vector3(.36, .045, .025), Vector3(0, y, s * .17), "paint", col, Vector3.ZERO, .006)
			k.box(Vector3(.025, .045, .36), Vector3(s * .17, y, 0), "paint", col, Vector3.ZERO, .006)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			k.box(Vector3(.05, .32, .05), Vector3(sx * .165, .16, sz * .165), "paint", col, Vector3.ZERO, .008)
	k.box(Vector3(.33, .02, .33), Vector3(0, .03, 0), "paint", col.darkened(.3))
	k.xf = keep

static func carton(k: SetKit, p: Vector3, s: Vector3, yaw := 0.0, tape := true) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)
	k.box(s, Vector3(0, s.y / 2, 0), "cardboard", Color(1.1, 1.05, 1.0))
	if tape:
		k.box(Vector3(.07, .012, s.z + .01), Vector3(0, s.y, 0), "paint", Color(.92, .80, .58), Vector3.ZERO, .003)
		k.box(Vector3(.07, s.y * .35, .012), Vector3(0, s.y * .83, s.z / 2), "paint", Color(.92, .80, .58), Vector3.ZERO, .003)
	k.xf = keep

static func barrel(k: SetKit, p: Vector3, col := Color(.36, .46, .60)) -> void:
	k.lathe([Vector2(.001, 0), Vector2(.29, 0), Vector2(.29, .28), Vector2(.31, .30), Vector2(.29, .32), Vector2(.29, .58), Vector2(.31, .60), Vector2(.29, .62), Vector2(.29, .88), Vector2(.27, .90), Vector2(.27, .87), Vector2(.001, .87)], p, "paint", col, Vector3.ZERO, 16)

static func pallet(k: SetKit, p: Vector3, rot := Vector3.ZERO) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(SetKit._rot(rot), p)
	for i in 5:
		k.box(Vector3(1.1, .03, .15), Vector3(0, .13, -.42 + i * .21), "planks", Color(1.1, 1.0, .9), Vector3.ZERO, .008)
	for i in 3:
		k.box(Vector3(.10, .10, 1.0), Vector3(-.46 + i * .46, .06, 0), "planks", Color(.95, .85, .75), Vector3.ZERO, .01)
	k.xf = keep

static func poster(k: SetKit, p: Vector3, size: Vector2, bg: Color, fg: Color, tilt := 0.0, kind := 0) -> void:
	k.box(Vector3(size.x, size.y, .012), p, "cardboard", bg, Vector3(0, 0, tilt), .003)
	var keep := k.xf
	k.xf = keep * Transform3D(SetKit._rot(Vector3(0, 0, tilt)), p + Vector3(0, 0, .010))
	match kind:
		0:  # two fists
			for s in [-1, 1]:
				k.box(Vector3(size.x * .26, size.y * .20, .008), Vector3(s * size.x * .17, size.y * .04, 0), "paint", fg, Vector3(0, 0, s * 14), .003, "flat")
			k.box(Vector3(size.x * .8, size.y * .10, .008), Vector3(0, size.y * .36, 0), "paint", fg, Vector3.ZERO, .003, "flat")
		1:  # a star
			var star := PackedVector2Array()
			for i in 10:
				var a := TAU * i / 10 + PI / 2
				star.append(Vector2(cos(a), sin(a)) * size.x * (.32 if i % 2 == 0 else .14))
			k.cut(star, .008, Vector3(0, size.y * .08, 0), "paint", fg, Vector3.ZERO, "flat")
		_:  # a face with no eyes
			k.box(Vector3(size.x * .44, size.y * .38, .008), Vector3(0, size.y * .08, 0), "paint", fg, Vector3.ZERO, .003, "flat")
	for i in 3:
		k.box(Vector3(size.x * (.7 - i * .12), size.y * .05, .008), Vector3(0, -size.y * (.24 + i * .09), 0), "paint", fg, Vector3.ZERO, .002, "flat")
	k.xf = keep

static func tree(k: SetKit, p: Vector3, h := 3.2, col := Color(1.0, 1.0, .9), seed_ := 1) -> void:
	k.tube([p, p + Vector3(.04, h * .30, 0), p + Vector3(-.03, h * .52, .02)], .10, "planks", Color(.8, .66, .55), 8)
	for a in [[.30, .16], [-.28, .10]]:
		k.tube([p + Vector3(0, h * .42, 0), p + Vector3(a[0], h * .60, a[1])], .045, "planks", Color(.8, .66, .55), 6)
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	for i in 9:
		var a := TAU * i / 7.0 + r.randf() * .5
		var ring := .58 if i < 7 else .16
		k.ball(h * r.randf_range(.17, .23), p + Vector3(cos(a) * ring * h * .32, h * (.62 + .10 * sin(a * 2) + (.20 if i >= 7 else 0.0)), sin(a) * ring * h * .26), "grass", col * r.randf_range(.86, 1.12), Vector3(1.05, .86, 1.0), "", 9)

static func bush(k: SetKit, p: Vector3, w := 1.0, col := Color.WHITE, seed_ := 1) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_ + 40
	for i in 4:
		k.ball(w * r.randf_range(.22, .30), p + Vector3((i - 1.5) * w * .27, w * r.randf_range(.16, .24), r.randf_range(-.06, .06)), "grass", col * r.randf_range(.86, 1.1), Vector3(1.05, .9, .95), "", 9)

static func fire_escape(k: SetKit, p: Vector3, w := 2.4) -> void:
	var c := Color(.30, .27, .30)
	for i in 9:
		k.box(Vector3(w, .03, .05), p + Vector3(0, 0, -.42 + i * .10), "paint", c, Vector3.ZERO, .005)
	for x in [-w / 2, 0.0, w / 2]:
		k.box(Vector3(.04, .85, .04), p + Vector3(x, .42, .42), "paint", c, Vector3.ZERO, .006)
	for y in [.42, .84]:
		k.box(Vector3(w, .035, .035), p + Vector3(0, y, .42), "paint", c, Vector3.ZERO, .006)
	for s in [-1, 1]:
		k.tube([p + Vector3(s * w * .42, -.02, .40), p + Vector3(s * w * .42, -.62, -.42)], .022, "paint", c, 6)
	for s in [-.20, .20]:
		k.box(Vector3(.035, 1.5, .035), p + Vector3(w * .28 + s, -.74, .40), "paint", c, Vector3.ZERO, .005)
	for i in 5:
		k.box(Vector3(.40, .03, .03), p + Vector3(w * .28, -.18 - i * .28, .40), "paint", c, Vector3.ZERO, .005)

## A sash window in a wall: the wall's face is at p.z.
static func window(k: SetKit, p: Vector3, size := Vector2(1.1, 1.5), frame := CREAM, lit := false, sill := true, bars := 1) -> void:
	k.box(Vector3(size.x + .18, size.y + .18, .10), p, "paint", frame)
	k.box(Vector3(size.x, size.y, .04), p + Vector3(0, 0, .045), "steel", Color(1.75, 1.35, .72) if lit else Color(.34, .44, .56), Vector3.ZERO, .004, "glow" if lit else "flat")
	if not lit:
		for s in [-.18, .06]:
			k.cut(PackedVector2Array([Vector2(-.04, -size.y * .42), Vector2(.05, -size.y * .42), Vector2(.05 + size.y * .28, size.y * .42), Vector2(-.04 + size.y * .28, size.y * .42)]), .004, p + Vector3(size.x * s - size.y * .10, 0, .068), "steel", Color(.62, .76, .86), Vector3.ZERO, "flat")
	else:
		k.box(Vector3(size.x * .30, size.y * .96, .02), p + Vector3(-size.x * .33, 0, .072), "cloth", Color(1.15, .80, .50), Vector3.ZERO, .004, "flat")
	k.box(Vector3(size.x, .06, .06), p + Vector3(0, .02, .075), "paint", frame, Vector3.ZERO, .008)
	for i in bars:
		k.box(Vector3(.05, size.y, .05), p + Vector3(-size.x / 2 + size.x * (i + 1) / (bars + 1), 0, .075), "paint", frame, Vector3.ZERO, .008)
	if sill:
		k.box(Vector3(size.x + .34, .09, .22), p + Vector3(0, -size.y / 2 - .11, .08), "concrete", Color(1.15, 1.12, 1.08))

static func door(k: SetKit, p: Vector3, size := Vector2(1.0, 2.15), col := RED, glass := true, lit := false, frame := CREAM) -> void:
	k.box(Vector3(size.x + .22, size.y + .12, .12), p + Vector3(0, size.y / 2 + .06, 0), "paint", frame)
	k.box(Vector3(size.x, size.y, .08), p + Vector3(0, size.y / 2, .05), "paint", col, Vector3.ZERO, .012)
	if glass:
		k.box(Vector3(size.x * .66, size.y * .40, .03), p + Vector3(0, size.y * .70, .09), "steel", Color(1.7, 1.3, .7) if lit else Color(.32, .42, .54), Vector3.ZERO, .004, "glow" if lit else "flat")
	else:
		k.box(Vector3(size.x * .66, size.y * .36, .03), p + Vector3(0, size.y * .70, .085), "paint", col.darkened(.22), Vector3.ZERO, .012)
	k.box(Vector3(size.x * .66, size.y * .28, .03), p + Vector3(0, size.y * .25, .085), "paint", col.darkened(.22), Vector3.ZERO, .012)
	k.ball(.045, p + Vector3(size.x * .39, size.y * .46, .13), "paint", BRASS, Vector3.ONE, "", 8)

static func awning(k: SetKit, p: Vector3, w: float, a: Color, b := CREAM, d := .95) -> void:
	var n := int(round(w / .34))
	var s := w / n
	for i in n:
		var c := a if i % 2 == 0 else b
		var x := -w / 2 + s * (i + .5)
		k.box(Vector3(s, .035, d * 1.10), p + Vector3(x, -.20, d * .48), "cloth", c * 1.25, Vector3(25, 0, 0), .004)
		k.box(Vector3(s * .96, .20, .03), p + Vector3(x, -.50, d * .97), "cloth", c * 1.2, Vector3.ZERO, .02)

static func ac_unit(k: SetKit, p: Vector3) -> void:
	k.box(Vector3(.72, .46, .50), p, "paint", Color(.90, .90, .86))
	for i in 5:
		k.box(Vector3(.58, .025, .02), p + Vector3(0, -.15 + i * .075, .26), "paint", INKY, Vector3.ZERO, .003, "flat")
	k.tube([p + Vector3(.25, -.23, .1), p + Vector3(.25, -.60, .02), p + Vector3(.3, -1.0, 0)], .018, "paint", INKY, 5)

static func pipe(k: SetKit, x: float, z: float, y0: float, y1: float, col := Color(.55, .52, .54)) -> void:
	k.cyl(.07, y1 - y0, Vector3(x, (y0 + y1) / 2, z), "corrugated", col, Vector3.ZERO, -1, 9)
	var y := y0 + .5
	while y < y1:
		k.cyl(.095, .07, Vector3(x, y, z), "steel", col.darkened(.25), Vector3.ZERO, -1, 9)
		y += 1.4

static func bulbs(k: SetKit, x0: float, x1: float, y: float, z: float, n := 14, sag := .28) -> void:
	var last := Vector3.INF
	for i in n + 1:
		var t := float(i) / n
		var p := Vector3(lerpf(x0, x1, t), y - sag * abs(sin(t * PI * 3)), z)
		if last != Vector3.INF:
			k.tube([last, p], .010, "paint", INKY, 4, "flat")
		k.ball(.055, p + Vector3(0, -.07, 0), "paint", Color(1.8, 1.45, .75), Vector3(1, 1.25, 1), "glow", 7)
		last = p

# ---------------------------------------------------------------- indoors
static func shelving(k: SetKit, p: Vector3, w := 3.4, h := 2.1, d := .60, surf := "shelfstock", frame := Color(.92, .90, .86), topper := Color(.86, .28, .22)) -> void:
	k.box(Vector3(w, h, d - .10), p + Vector3(0, h / 2, -.05), "paint", frame.darkened(.3))
	k.box(Vector3(w - .16, h - .22, .02), p + Vector3(0, h / 2 + .02, d / 2 - .09), surf, Color(1.05, 1.03, 1.0), Vector3.ZERO, .003)
	for i in 4:
		k.box(Vector3(w, .06, d * .55), p + Vector3(0, .10 + i * (h - .22) / 3.0, d / 2 - .06), "paint", frame, Vector3.ZERO, .01)
		if i < 3:
			var n := int(w / .55)
			for j in n:
				if (i * 7 + j * 3) % 4 != 0:
					k.box(Vector3(.12, .055, .01), p + Vector3(-w / 2 + .3 + j * .55, .10 + i * (h - .22) / 3.0, d / 2 + .105), "paint", MUSTARD if (i + j) % 3 else CREAM, Vector3.ZERO, .002, "flat")
	for s in [-1, 1]:
		k.box(Vector3(.08, h + .06, d + .06), p + Vector3(s * w / 2, h / 2, 0), "paint", frame)
	if topper.a > 0:
		k.box(Vector3(w * .72, .34, .06), p + Vector3(0, h + .22, .05), "paint", topper)

static func plant(k: SetKit, p: Vector3, h := 1.2, pot := RED) -> void:
	k.lathe([Vector2(.001, 0), Vector2(.13, 0), Vector2(.18, .28), Vector2(.20, .28), Vector2(.20, .33), Vector2(.16, .33), Vector2(.001, .30)], p, "paint", pot, Vector3.ZERO, 12)
	for i in 9:
		var a := i * 2.4
		var lean := .16 + .16 * (i % 3)
		k.tube([p + Vector3(0, .30, 0), p + Vector3(cos(a) * lean * .5, .30 + h * .42, sin(a) * lean * .5), p + Vector3(cos(a) * lean * 1.5, .30 + h * (.62 - .10 * (i % 3)), sin(a) * lean * 1.5)], .026, "grass", Color(1.1, 1.15, 1.0), 5)

static func desk(k: SetKit, p: Vector3, col := Color(1.05, .95, .85), w := 1.7) -> void:
	k.box(Vector3(w, .06, .80), p + Vector3(0, .75, 0), "wood", col)
	k.box(Vector3(w - .1, .58, .04), p + Vector3(0, .42, .30), "wood", col.darkened(.15))
	k.box(Vector3(.42, .70, .70), p + Vector3(w / 2 - .25, .36, 0), "wood", col.darkened(.08))
	k.box(Vector3(.05, .72, .70), p + Vector3(-w / 2 + .05, .36, 0), "wood", col.darkened(.08))
	k.box(Vector3(.56, .38, .04), p + Vector3(-.15, 1.08, -.05), "paint", INKY)
	k.box(Vector3(.48, .30, .01), p + Vector3(-.15, 1.08, -.078), "paint", Color(.6, 1.2, 1.4), Vector3.ZERO, .002, "glow")
	k.box(Vector3(.08, .14, .06), p + Vector3(-.15, .85, -.05), "paint", INKY)
	k.box(Vector3(.26, .03, .20), p + Vector3(.45, .80, .12), "cardboard", CREAM * 1.6, Vector3(0, 14, 0), .004)
	k.cyl(.04, .10, p + Vector3(.68, .83, -.1), "paint", RED, Vector3.ZERO, -1, 9)

static func office_chair(k: SetKit, p: Vector3, yaw := 0.0, col := Color(.42, .44, .52)) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)
	k.box(Vector3(.50, .10, .48), Vector3(0, .50, 0), "cloth", col, Vector3.ZERO, .04)
	k.box(Vector3(.46, .58, .08), Vector3(0, .88, -.24), "cloth", col, Vector3(-8, 0, 0), .035)
	k.cyl(.03, .40, Vector3(0, .28, 0), "steel", INKY, Vector3.ZERO, -1, 7)
	for i in 5:
		var a := TAU * i / 5
		k.box(Vector3(.28, .04, .05), Vector3(cos(a) * .14, .08, sin(a) * .14), "paint", INKY, Vector3(0, -rad_to_deg(a), 0), .01)
	k.xf = keep

static func bookcase(k: SetKit, p: Vector3, w := 1.2, h := 2.0) -> void:
	k.box(Vector3(w, h, .34), p + Vector3(0, h / 2, 0), "wood", Color(.95, .85, .78))
	k.box(Vector3(w - .12, h - .12, .02), p + Vector3(0, h / 2, .17), "books", Color(1.05, 1.02, 1.0), Vector3.ZERO, .003)

static func cooler(k: SetKit, p: Vector3) -> void:
	k.box(Vector3(.34, .95, .34), p + Vector3(0, .48, 0), "paint", CREAM)
	k.lathe([Vector2(.05, 0), Vector2(.14, .07), Vector2(.15, .36), Vector2(.13, .40), Vector2(.001, .42)], p + Vector3(0, .95, 0), "steel", Color(.62, 1.0, 1.25), Vector3.ZERO, 14)
	k.box(Vector3(.05, .05, .05), p + Vector3(-.06, .78, .18), "paint", TEAL)
	k.box(Vector3(.05, .05, .05), p + Vector3(.06, .78, .18), "paint", RED)

## Somebody in the dark at the back: a cut-out with a head, shoulders and one raised fist now and then.
static func watcher(k: SetKit, p: Vector3, h := 1.7, col := Color(.24, .20, .27), fist := false, hat := 0) -> void:
	var o := PackedVector2Array([Vector2(-.27, 0), Vector2(.27, 0), Vector2(.29, h * .55), Vector2(.27, h * .76), Vector2(.10, h * .83), Vector2(.09, h * .86), Vector2(.13, h * .92), Vector2(.10, h * .99), Vector2(0, h * 1.01), Vector2(-.10, h * .99), Vector2(-.13, h * .92), Vector2(-.09, h * .86), Vector2(-.10, h * .83), Vector2(-.27, h * .76), Vector2(-.29, h * .55)])
	k.cut(o, .12, p, "cloth", col)
	if hat == 1:
		k.box(Vector3(.34, .05, .20), p + Vector3(.05, h * .96, .02), "cloth", col.lightened(.15), Vector3.ZERO, .01)
		k.box(Vector3(.24, .12, .18), p + Vector3(0, h * 1.01, 0), "cloth", col.lightened(.15), Vector3.ZERO, .04)
	if fist:
		k.box(Vector3(.11, .50, .11), p + Vector3(.30, h * .90, .02), "cloth", col, Vector3(0, 0, -12), .04)
		k.ball(.085, p + Vector3(.36, h * 1.07, .02), "cloth", col.lightened(.10), Vector3.ONE, "", 8)

static func stage_light(k: SetKit, p: Vector3, tilt := 40.0, col := Color(1.9, 1.6, 1.0)) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(SetKit._rot(Vector3(tilt, 0, 0)), p)
	k.lathe([Vector2(.08, .26), Vector2(.13, .18), Vector2(.14, 0), Vector2(.19, -.12)], Vector3.ZERO, "paint", INKY, Vector3.ZERO, 12)
	k.cyl(.13, .02, Vector3(0, -.08, 0), "paint", col, Vector3.ZERO, -1, 12, "glow")
	k.xf = keep
	k.box(Vector3(.03, .24, .03), p + Vector3(0, .22, 0), "paint", INKY, Vector3.ZERO, .004)

# ---------------------------------------------------------------- things people hold
## Street weapons, centred on the grip like the old primitives (Look.weapon keeps the same sizes).
static func weapon(kind: String) -> Node3D:
	var n := Node3D.new()
	var k := SetKit.new()
	match kind:
		"pan":
			k.lathe([Vector2(.001, -.025), Vector2(.19, -.025), Vector2(.235, .035), Vector2(.215, .035), Vector2(.18, -.008), Vector2(.001, -.010)], Vector3.ZERO, "steel", Color(1.12, 1.16, 1.26), Vector3.ZERO, 20)
			k.box(Vector3(.055, .030, .30), Vector3(0, .022, .36), "wood", Color(1.9, 1.15, .62), Vector3(-4, 0, 0), .012)
			k.box(Vector3(.045, .022, .12), Vector3(0, .018, .24), "steel", Color(.72, .72, .80), Vector3.ZERO, .008)
		"chair":
			for x in [-.23, .23]:
				k.tube([Vector3(x, 0, .20), Vector3(x, .46, -.02), Vector3(x, .98, -.27)], .018, "steel", Color(.88, .90, .96), 7)
				k.tube([Vector3(x * .90, 0, -.24), Vector3(x * .90, .46, .16)], .018, "steel", Color(.72, .74, .80), 7)
			k.box(Vector3(.46, .035, .40), Vector3(0, .47, .02), "paint", Color(.92, .44, .32), Vector3(-3, 0, 0), .014)
			k.box(Vector3(.46, .26, .03), Vector3(0, .84, -.215), "paint", Color(.92, .44, .32), Vector3(-26, 0, 0), .014)
			k.tube([Vector3(-.20, .10, -.17), Vector3(.20, .10, -.17)], .012, "steel", Color(.72, .74, .80), 6)
			k.tube([Vector3(-.23, .14, .14), Vector3(.23, .14, .14)], .012, "steel", Color(.88, .90, .96), 6)
		"chair_folded":  # the same chair shut flat, the way anybody swings one: feet at 0, back at the top
			for x in [-.185, .185]:
				k.tube([Vector3(x, 0, 0), Vector3(x, .80, 0)], .016, "steel", Color(.88, .90, .96), 7)
				k.tube([Vector3(x * .86, .03, .035), Vector3(x * .86, .56, .03)], .014, "steel", Color(.72, .74, .80), 7)
			k.box(Vector3(.33, .34, .030), Vector3(0, .43, .018), "paint", Color(.92, .44, .32), Vector3.ZERO, .012)
			k.box(Vector3(.37, .19, .030), Vector3(0, .70, 0), "paint", Color(.92, .44, .32), Vector3.ZERO, .012)
			k.tube([Vector3(-.185, .09, 0), Vector3(.185, .09, 0)], .012, "steel", Color(.88, .90, .96), 6)
			k.tube([Vector3(-.185, .80, 0), Vector3(.185, .80, 0)], .016, "steel", Color(.88, .90, .96), 6)
		"monitor":
			k.box(Vector3(.18, .26, .10), Vector3(0, .13, 0), "paint", CREAM * 1.05, Vector3.ZERO, .035)
			k.box(Vector3(.13, .09, .02), Vector3(0, .185, .052), "steel", Color(.55, 1.5, 1.6), Vector3.ZERO, .004, "glow")
			for i in 4:
				k.box(Vector3(.10, .008, .01), Vector3(0, .055 + i * .018, .052), "paint", INKY, Vector3.ZERO, .002, "flat")
			k.tube([Vector3(.055, .25, 0), Vector3(.065, .46, 0)], .010, "paint", INKY, 6)
			k.ball(.016, Vector3(.066, .47, 0), "paint", RED, Vector3.ONE, "", 7)
			k.ball(.012, Vector3(-.05, .105, .052), "paint", Color(1.9, .5, .4), Vector3.ONE, "glow", 6)
		_:
			k.lathe([Vector2(.001, -.012), Vector2(.33, -.012), Vector2(.345, .0), Vector2(.335, .030), Vector2(.25, .045), Vector2(.12, .070), Vector2(.001, .074)], Vector3.ZERO, "steel", Color(.92, .96, 1.0), Vector3.ZERO, 22)
			k.box(Vector3(.16, .030, .035), Vector3(0, .110, 0), "steel", Color(.62, .64, .70), Vector3.ZERO, .010)
			for s in [-1, 1]:
				k.box(Vector3(.025, .05, .035), Vector3(s * .075, .085, 0), "steel", Color(.62, .64, .70), Vector3.ZERO, .008)
	var holder := k.done(n, 2.2)
	holder.name = "Shape"
	return n

## Kitchen pieces the packs don't have in our look.
static func food(id: String) -> Node3D:
	var n := Node3D.new()
	var k := SetKit.new()
	match id:
		"plate":
			k.lathe([Vector2(.001, 0), Vector2(.17, 0), Vector2(.29, .032), Vector2(.30, .042), Vector2(.28, .044), Vector2(.18, .016), Vector2(.001, .014)], Vector3.ZERO, "paint", Color(1.02, 1.01, .98), Vector3.ZERO, 24)
			k.lathe([Vector2(.255, .0365), Vector2(.272, .0425)], Vector3.ZERO, "paint", RED, Vector3.ZERO, 24, "flat")
		"bun":
			k.lathe([Vector2(.001, 0), Vector2(.155, .005), Vector2(.175, .035), Vector2(.17, .055), Vector2(.18, .065), Vector2(.165, .12), Vector2(.11, .165), Vector2(.001, .185)], Vector3.ZERO, "cardboard", Color(1.75, 1.35, .85), Vector3.ZERO, 16)
			for i in 9:
				var a := i * 2.4
				k.box(Vector3(.022, .008, .012), Vector3(cos(a) * .022 * sqrt(i * 4.0), .178 - .0035 * i * 1.6, sin(a) * .022 * sqrt(i * 4.0)), "paint", CREAM * 1.3, Vector3(0, i * 50, 0), .003, "flat")
		"lettuce_raw":
			k.ball(.15, Vector3(0, .14, 0), "grass", Color(1.7, 1.75, 1.1), Vector3(1.05, .92, 1.05), "", 12)
			for i in 6:
				var a := TAU * i / 6
				k.lathe([Vector2(.001, 0), Vector2(.10, .015), Vector2(.13, .05), Vector2(.10, .035), Vector2(.001, .02)], Vector3(cos(a) * .09, .10 + .02 * (i % 2), sin(a) * .09), "grass", Color(1.45, 1.6, .95), Vector3(rad_to_deg(sin(a)) * .9, 0, -rad_to_deg(cos(a)) * .9), 9)
		"lettuce":
			for i in 5:
				var a := i * 1.26
				k.box(Vector3(.17, .014, .12), Vector3(cos(a) * .075, .03 + .010 * (i % 3), sin(a) * .075), "grass", Color(1.7, 1.75, 1.1) * (.9 + .1 * (i % 2)), Vector3(8 * sin(a), i * 40, 9), .006)
	k.done(n, 1.4).name = "Shape"
	return n
