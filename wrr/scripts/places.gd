class_name Places
## Out back of The Ninth Round, hand-built from SetKit pieces and the studio's own props, behind and beside the fight
## area (Tune.ARENA ends at z -3.4). Set dressing only: the rules never read any of it.

const P := preload("res://scripts/prop_shapes.gd")
const W := 22.0   ## half the width of a place: far enough that the camera never sees past its ends
const BACK := -5.2

static func sign_(k: SetKit, parent: Node, text: String, p: Vector3, size: Vector2, board: Color, ink: Color, trim := P.CREAM, font := 0, glow := false, yaw := 0.0) -> Label3D:
	k.box(Vector3(size.x + .14, size.y + .14, .08), p, "paint", trim, Vector3(0, yaw, 0))
	k.box(Vector3(size.x, size.y, .10), p + Vector3(0, 0, .012).rotated(Vector3.UP, deg_to_rad(yaw)), "planks" if font < 0 else "paint", board, Vector3(0, yaw, 0))
	var px := absi(font) if absi(font) > 1 else int(clampf(size.x / maxf(1, text.length()) / .0036, 20, size.y / .0050))
	var l := Look.label(parent, text, p + Vector3(0, 0, .075).rotated(Vector3.UP, deg_to_rad(yaw)), px, ink)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.rotation_degrees.y = yaw
	l.outline_size = 6
	l.outline_modulate = board.darkened(.55)
	if glow:
		l.shaded = false
	return l

## Behind The Ninth Round: loading door, dumpsters, grease, crates, a string of bulbs.
static func alley(parent: Node, round_ := 0) -> void:
	SetKit.forget()
	var k := SetKit.new()
	k.tint = Color(.92, .88, .98)
	k.floor_(Vector2(W * 2, 14.2), Vector3(0, 0, 1.9), "asphalt", Color(.92, .88, .92))
	for q in [[-3.6, -2.0, 1.3, .5, 3], [3.0, .6, 1.6, .6, 8], [6.4, -2.2, 1.0, .5, 5], [-6.2, 2.0, 1.1, .5, 9]]:
		k.blot(q[2], q[3], Vector3(q[0], .005, q[1]), Color(.46, .50, .72) if q[4] != 3 else Color(.76, .68, .72), "steel" if q[4] != 3 else "asphalt", q[4], .32)
	k.box(Vector3(.5, .05, 9.0), Vector3(-9.4, .0, 0), "steel", Color(.5, .5, .56))  # drain
	k.box(Vector3(13.6, 7, .6), Vector3(-1.4, 3.5, BACK), "brick", Color(1.12, 1.05, 1.0), Vector3.ZERO, .02)
	k.box(Vector3(12, 7, .6), Vector3(-14.4, 3.5, BACK - .5), "brick_dark", Color(1.3, 1.2, 1.25), Vector3.ZERO, .02)
	k.box(Vector3(14, 7, .6), Vector3(12.4, 3.5, BACK - .4), "block", Color(.92, .90, 1.0), Vector3.ZERO, .02)
	k.box(Vector3(13.7, .26, .75), Vector3(-1.4, 4.15, BACK), "concrete", Color(1.0, .96, .94))
	# the kitchen door on its step, hood, sign
	k.box(Vector3(2.4, .22, 1.0), Vector3(-1.0, .11, -4.45), "concrete", Color(1.08, 1.04, 1.02))
	P.door(k, Vector3(-1.0, .22, BACK + .30), Vector2(1.10, 2.15), Color(.42, .46, .52), true, true, Color(.32, .30, .33))
	k.box(Vector3(2.3, .10, .95), Vector3(-1.0, 2.80, BACK + .72), "corrugated", Color(.95, .62, .56), Vector3(9, 0, 0))
	for s in [-1, 1]:
		k.tube([Vector3(-1.0 + s * 1.05, 2.78, BACK + 1.1), Vector3(-1.0 + s * 1.05, 3.25, BACK + .32)], .02, "steel", P.INKY, 5)
	sign_(k, parent, "THE NINTH ROUND · DELIVERIES", Vector3(-1.0, 3.42, BACK + .36), Vector2(4.2, .46), Color(.60, .16, .14), P.MUSTARD, Color(.24, .20, .22))
	# roll-up door
	k.box(Vector3(3.2, 2.9, .10), Vector3(-5.6, 1.45, BACK + .30), "corrugated", Color(.86, .90, .96), Vector3.ZERO, .01)
	for s in [-1, 1]:
		k.box(Vector3(.16, 3.0, .18), Vector3(-5.6 + s * 1.65, 1.5, BACK + .34), "paint", P.MUSTARD)
	k.box(Vector3(3.5, .34, .34), Vector3(-5.6, 3.05, BACK + .40), "paint", Color(.40, .38, .42))
	k.box(Vector3(1.6, .20, .02), Vector3(-5.6, 1.9, BACK + .37), "paint", P.CREAM, Vector3.ZERO, .003, "flat")
	var np := Look.label(parent, "NO PARKING. NO CRYING.", Vector3(-5.6, 1.9, BACK + .40), 26, Color(.5, .12, .10))
	np.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	np.outline_size = 0
	for x in [2.6, 4.7]:
		P.window(k, Vector3(x, 2.9, BACK + .30), Vector2(1.0, .80), Color(.34, .31, .34), x < 3, true, 3)
	P.pipe(k, 1.5, BACK + .42, 0, 7)
	P.pipe(k, -8.0, BACK + .40, 0, 7, Color(.70, .50, .44))
	k.tube([Vector3(1.5, 2.2, BACK + .42), Vector3(3.6, 2.2, BACK + .42), Vector3(3.6, 1.0, BACK + .42)], .05, "steel", Color(.7, .55, .5), 7)
	k.box(Vector3(.34, .46, .16), Vector3(3.6, .95, BACK + .42), "paint", Color(.56, .60, .60))
	P.ac_unit(k, Vector3(5.0, 1.55, BACK + .55))
	P.fire_escape(k, Vector3(9.4, 3.7, BACK + .45), 2.8)
	P.window(k, Vector3(9.4, 5.0, BACK - .08), Vector2(1.1, 1.5), P.CREAM, true)
	P.dumpster(k, Vector3(-9.4, 0, -4.2), Color(.34, .56, .44))
	P.dumpster(k, Vector3(7.6, 0, -4.25), Color(.42, .46, .62), false)
	P.bags(k, Vector3(-7.7, 0, -4.35), 3)
	P.bags(k, Vector3(9.4, 0, -4.3), 4)
	P.crate(k, Vector3(2.4, 0, -4.35), Vector3(.72, .5, .52), 6)
	P.crate(k, Vector3(3.2, 0, -4.30), Vector3(.72, .5, .52), -8, Color(.92, .88, .84))
	P.crate(k, Vector3(2.75, .5, -4.35), Vector3(.72, .5, .52), 14)
	P.milk_crate(k, Vector3(.7, 0, -4.35), P.TEAL, 12)
	P.milk_crate(k, Vector3(.7, .33, -4.35), P.RED, -9)
	P.milk_crate(k, Vector3(1.05, 0, -3.95), P.MUSTARD, 38)
	P.barrel(k, Vector3(5.3, 0, -4.35), Color(.38, .48, .62))
	P.pallet(k, Vector3(-3.35, .55, -4.72), Vector3(0, 0, 82))
	P.trash_can(k, Vector3(-2.75, 0, -4.35))
	for i in 4:
		P.poster(k, Vector3(-3.4 + i * .54, 2.2 + .1 * (i % 2), BACK + .32), Vector2(.48, .66), [P.CREAM, P.MUSTARD, P.CREAM, P.TEAL][i], [P.RED, P.INKY, P.INKY, P.CREAM][i], -5 + i * 4, i % 3) if i < 2 else P.poster(k, Vector3(6.7 + (i - 2) * .56, 2.1, BACK - .08), Vector2(.48, .66), [P.CREAM, P.MUSTARD, P.CREAM, P.TEAL][i], [P.RED, P.INKY, P.INKY, P.CREAM][i], -5 + i * 4, i % 3)
	for x in [-6.9, 3.4]:  # wall lamps
		k.tube([Vector3(x, 3.75, BACK + .3), Vector3(x, 3.95, BACK + .6), Vector3(x, 3.85, BACK + .85)], .03, "paint", P.INKY, 6)
		k.lathe([Vector2(.05, .12), Vector2(.26, -.06), Vector2(.25, -.08)], Vector3(x, 3.76, BACK + .88), "paint", Color(.30, .42, .40), Vector3.ZERO, 14)
		k.ball(.09, Vector3(x, 3.68, BACK + .88), "paint", Color(1.8, 1.45, .8), Vector3.ONE, "glow", 8)
	P.bulbs(k, -8.4, 5.6, 4.02, -4.2, 22, .22)
	for i in 4:
		P.cone_(k, Vector3(8.3 + (i % 2) * .7, 0, 1.6 + i * .7), 0.0)
	# what each round leaves behind
	if round_ == 1:
		for q in [[4.2, 2.6, P.RED], [5.0, 2.9, P.MUSTARD], [-5.6, 2.7, P.TEAL]]:
			k.ball(.20, Vector3(q[0], .20, q[1]), "paint", q[2] * 1.2, Vector3(1, 1.15, 1), "", 12)   # balloons
	elif round_ >= 2:
		for i in 7:
			k.box(Vector3(.21, .004, .28), Vector3(-6 + i * 1.9, .006, -2.4 + 4.9 * (i % 2) + .3 * sin(i * 3.0)), "cardboard", P.CREAM * 1.5, Vector3(0, i * 37, 0), .001, "flat")   # tickets and reviews
	k.done(parent)
