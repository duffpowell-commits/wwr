class_name Places
## Every fight place, hand-built from SetKit pieces and the studio's own props, behind and beside the fight
## area (Tune.ARENA ends at z -3.4). scenes/street.gd sets the sky and lamps, then calls Places.dress().
## Set dressing only: the rules never read any of it.

const P := preload("res://scripts/prop_shapes.gd")
const W := 22.0   ## half the width of a place: far enough that the camera never sees past its ends
const BACK := -5.2
const SUMMER_BENCH := Vector3(4.35, .15, -4.30)  ## curb strip under the display window, clear of both doors

## This is calendar dressing only. Baked art and the opening days use the stock set.
static func street_dressing(day: int) -> String:
	if day <= 2:
		return ""
	match Cal.month(day):
		5, 6, 7: return "summer"
		11, 0, 1: return "winter"
	return ""

static func dress(parent: Node3D, kind: String, season := "") -> Node3D:
	SetKit.forget()
	var k := SetKit.new()
	match kind:
		"street_day": street(k, parent, false, season)
		"street_night": street(k, parent, true, season)
		"alley": alley(k, parent)
		"doorstep": doorstep(k, parent)
		"pit": pit(k, parent)
		"grocery": grocery(k, parent)
		"daycare": daycare(k, parent)
		"nightmare": nightmare(k, parent)
		"walkin": walkin(k, parent)
		"office": office(k, parent)
		"stage": stage(k, parent)
		"roof": roof(k, parent)
		"garage": garage(k, parent)
		"lobby": PlacesTower.lobby(k, parent)
		"lawoffice": PlacesTower.lawoffice(k, parent)
		"store_lot": PlacesLots.store_lot(k, parent)
		"daycare_lot": PlacesLots.daycare_lot(k, parent)
		"strip": PlacesStrip.strip(k, parent)
		"attic": PlacesAttic.attic(k, parent)
		"kitchen_rush": PlacesKitchen.kitchen_rush(k, parent)
		"bus": PlacesEvents.bus(k, parent)
		"vic_street": PlacesEvents.vic_street(k, parent, false)
		"cookoff": PlacesEvents.vic_street(k, parent, true)
		"pet_store": PlacesPets.pet_store(k, parent)
		"garage_sale": PlacesEvents.garage_sale(k, parent, false)
		"garage_sale_crib": PlacesEvents.garage_sale(k, parent, true)
	return k.done(parent)

## Sky and lamps for the places that carry their own (the older ones are lit in scenes/street.gd). False: not one of them.
static func light(parent: Node3D, kind: String) -> bool:
	match kind:
		"lobby", "lawoffice": PlacesTower.light(parent, kind)
		"store_lot", "daycare_lot": PlacesLots.light(parent, kind)
		"strip": PlacesStrip.light(parent, kind)
		"attic": PlacesAttic.light(parent, kind)
		"kitchen_rush": PlacesKitchen.light(parent, kind)
		"pet_store": PlacesPets.light(parent, kind)
		"bus", "vic_street", "cookoff", "garage_sale", "garage_sale_crib": PlacesEvents.light(parent, kind)
		_: return false
	return true

## A painted sign: board, trim and lettering that sits flat on it.
static var leave_out := []  ## shop names the title picture hangs no sign for, because the logo sits there

static func sign_(k: SetKit, parent: Node, text: String, p: Vector3, size: Vector2, board: Color, ink: Color, trim := P.CREAM, font := 0, glow := false, yaw := 0.0) -> Label3D:
	if text in leave_out:
		var none := Look.label(parent, "", p, 20, ink)
		none.visible = false
		return none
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

static func _curb(k: SetKit) -> void:
	k.floor_(Vector2(W * 2, 7.2), Vector3(0, 0, .2), "asphalt")
	k.floor_(Vector2(W * 2, 5.2), Vector3(0, 0, 6.4), "asphalt")
	for e in [-1, 1]:  # the block goes on past the last shop
		k.box(Vector3(7.0, 7.4, .6), Vector3(e * 22.3, 3.7, BACK - .15), "brick_dark", Color(1.05, .98, 1.05), Vector3.ZERO, .02)
	var x := -W
	while x < W:  # kerbstones, each a little different
		k.box(Vector3(1.55, .20, .22), Vector3(x + .8, .08, -3.42), "concrete", Color(1.12, 1.10, 1.06) * (.94 + .10 * absf(sin(x * 3.1))), Vector3.ZERO, .03)
		x += 1.6
	k.floor_(Vector2(W * 2, 1.75), Vector3(0, .15, -4.35), "sidewalk", Color(1.08, 1.06, 1.04))

static func _road_marks(k: SetKit) -> void:
	for x in range(-18, 19, 3):
		k.blot(.72, .07, Vector3(x, .006, 1.9), Color(1.55, 1.22, .48), "concrete", x + 30, .10, 14)
	for i in 7:  # a worn crosswalk at the bus stop end
		k.blot(.20, 1.35, Vector3(8.4 + i * .62, .005, -1.7), Color(1.55, 1.52, 1.48), "concrete", i + 3, .12, 14)
	for q in [[-4.6, .4, 1.0, .55, 3], [3.4, -1.2, .8, .4, 7], [1.2, 3.0, 1.3, .5, 11], [-8.8, 2.4, 1.1, .6, 13]]:  # patches and oil
		k.blot(q[2], q[3], Vector3(q[0], .003, q[1]), Color(.84, .82, .88), "asphalt", q[4], .3)
	k.lathe([Vector2(.001, .012), Vector2(.36, .012), Vector2(.40, .004)], Vector3(-1.2, 0, .9), "steel", Color(.42, .42, .48), Vector3.ZERO, 18, "flat")
	for i in 4:
		k.box(Vector3(.46, .006, .035), Vector3(-1.2, .016, .72 + i * .12), "paint", P.INKY, Vector3.ZERO, .002, "flat")

## One building: ground-floor shop, sign band, upstairs windows, cornice. x = its left edge, w = its width.
static func shop(k: SetKit, parent: Node, x: float, w: float, name_: String, wall: String, wall_col: Color, trim: Color, sign_col: Color, sign_ink: Color, night: bool, lit := [true, false], awn := true, door_at := .82, goods := 0) -> void:
	var c := x + w / 2
	var f := BACK + .30   # the face of the wall
	k.box(Vector3(w, 3.6, .6), Vector3(c, 5.0, BACK), wall, wall_col, Vector3.ZERO, .03)                       # upstairs
	k.box(Vector3(w, .22, .8), Vector3(c, 3.22, BACK + .04), "paint", trim)                                    # belt course
	for s in [-1, 1]:
		k.box(Vector3(.42, 3.2, .66), Vector3(c + s * (w / 2 - .21), 1.6, BACK + .02), wall, wall_col.darkened(.06))  # piers
	var dx := x + w * door_at
	var gx0 := x + .46 if door_at > .5 else dx + .72
	var gx1 := dx - .72 if door_at > .5 else x + w - .46
	var gw := gx1 - gx0
	var gc := (gx0 + gx1) / 2
	k.box(Vector3(w - .8, 3.1, .12), Vector3(c, 1.6, BACK - .05), "paint", trim.darkened(.45))                  # the dark behind the glass
	k.box(Vector3(gw, .62, .46), Vector3(gc, .46, f - .22), "paint", trim)                                     # stall riser
	k.box(Vector3(gw - .3, .34, .05), Vector3(gc, .46, f + .02), "paint", trim.darkened(.18))
	var open_: bool = lit[0] and night
	k.box(Vector3(gw, 1.62, .04), Vector3(gc, 1.62, f - .10), "steel", Color(1.55, 1.18, .62) if open_ else Color(.30, .40, .50), Vector3.ZERO, .004, "glow" if open_ else "flat")
	for i in 4:  # window frame
		k.box(Vector3(.07, 1.70, .10), Vector3(gx0 + gw * i / 3.0, 1.62, f - .04), "paint", trim, Vector3.ZERO, .01)
	k.box(Vector3(gw + .08, .10, .14), Vector3(gc, 2.45, f - .04), "paint", trim)
	k.box(Vector3(gw + .08, .10, .18), Vector3(gc, .81, f - .02), "paint", trim)
	match goods:
		1:  # washers in the laundromat window
			for i in 4:
				var q := Vector3(gx0 + gw * (i + .5) / 4.0, 1.30, f - .06)
				k.box(Vector3(gw / 4.0 - .12, .80, .05), q, "paint", P.CREAM * (1.15 if open_ else .9), Vector3.ZERO, .02, "flat")
				k.cyl(.20, .05, q + Vector3(0, -.04, .02), "steel", Color(.35, .5, .62), Vector3(90, 0, 0), -1, 16, "flat")
				k.cyl(.13, .06, q + Vector3(0, -.04, .025), "cloth", [P.RED, P.MUSTARD, P.TEAL, P.CREAM][i], Vector3(90, 0, 0), -1, 12, "flat")
		2:  # guitars, a tuba, a clock: pawn
			for i in 5:
				var q := Vector3(gx0 + gw * (i + .5) / 5.0, 1.42, f - .05)
				k.lathe([Vector2(.001, 0), Vector2(.13, .02), Vector2(.10, .20), Vector2(.12, .30), Vector2(.03, .40), Vector2(.022, .85), Vector2(.05, .92), Vector2(.001, .98)], q - Vector3(0, .5, 0), "wood", [P.RED, P.BRASS, P.TEAL, P.BRASS, P.MUSTARD][i] * 1.2, Vector3(0, 0, -8 + i * 4), 10, "flat")
		3:  # a barber's chairs behind half a curtain
			k.box(Vector3(gw - .2, .62, .03), Vector3(gc, 1.18, f - .06), "curtain", Color(1.1, 1.1, 1.1), Vector3.ZERO, .004, "flat")
		_:  # posters and price cards
			for i in 3:
				P.poster(k, Vector3(gx0 + gw * (i * .32 + .20), 1.5 + .12 * (i % 2), f - .05), Vector2(.44, .60), [P.CREAM, P.MUSTARD, P.TEAL][i] * 1.1, [P.RED, P.INKY, P.CREAM][i], -4 + i * 4, i % 2)
	k.box(Vector3(1.30, .16, .60), Vector3(dx, .10, f - .1), "concrete", Color(1.1, 1.08, 1.05))
	P.door(k, Vector3(dx, .16, f - .14), Vector2(.98, 2.12), sign_col.darkened(.12), true, open_, trim)
	sign_(k, parent, name_, Vector3(c, 2.88, f + .08), Vector2(w - .9, .50), sign_col, sign_ink, trim)
	if awn:
		P.awning(k, Vector3(gc, 2.62, f + .02), gw + .1, sign_col.lightened(.05), P.CREAM, .80)
	var n := 3 if w > 6.6 else 2
	for i in n:
		P.window(k, Vector3(x + w * (i + .5) / n, 4.55, f), Vector2(1.05, 1.45), trim, lit[(i + 1) % lit.size()] and night)
	k.box(Vector3(w + .1, .30, .9), Vector3(c, 6.85, BACK), "paint", trim)

static func street(k: SetKit, parent: Node, night: bool, season := "") -> void:
	if night:
		k.tint = Color(.80, .80, 1.0)
	_curb(k)
	_road_marks(k)
	if night:
		var puddles := [[4.4, .8, 1.5, .5, 8], [.4, -2.7, 1.8, .32, 5]]
		# Only the western puddle lies outside the baked Bus Stop Brawl picture.
		if season != "winter":
			puddles.push_front([-5.6, -1.4, 1.2, .45, 3])
		for q in puddles:
			k.blot(q[2], q[3], Vector3(q[0], .007, q[1]), Color(.50, .56, .86), "steel", q[4], .3)
	shop(k, parent, -18.6, 6.2, "PAWN & ORDER", "brick_dark", Color(1.3, 1.2, 1.25), Color(.50, .56, .50), Color(.30, .42, .34), P.MUSTARD, night, [false, true], true, .82, 2)
	shop(k, parent, -12.4, 6.0, "SPIN CYCLE", "stucco", Color(.72, .92, .95), P.CREAM, Color(.26, .48, .56), P.CREAM, night, [true, false], true, .18, 1)
	# Keep the storefront awnings aligned with the baked story art.
	shop(k, parent, -6.4, 7.2, "THE NINTH ROUND", "brick", Color(1.1, 1.05, 1.0), Color(.30, .25, .25), Color(.62, .16, .14), P.MUSTARD, night, [true, true, false], true, .82, 0)
	shop(k, parent, .8, 5.6, "TEETH · CASH ONLY", "brick_pale", Color(1.0, 1.0, 1.0), Color(.42, .30, .26), P.MUSTARD.darkened(.15), Color(.35, .12, .10), night, [false, true], false, .18, 0)
	shop(k, parent, 6.4, 6.4, "HANK'S CUTS", "block", Color(1.0, .92, 1.02), Color(.72, .70, .72), Color(.42, .26, .46), P.CREAM, night, [false, false], true, .82, 3)
	shop(k, parent, 12.8, 6.4, "WE BUY REGRETS", "brick", Color(.88, .92, 1.0), Color(.56, .50, .40), Color(.24, .27, .36), P.MUSTARD, night, [true, false], true, .82, 2)
	var fn := sign_(k, parent, "FIGHT NIGHT EVERY NIGHT", Vector3(-2.8, 3.92, BACK + .52), Vector2(3.9, .52), Color(.62, .16, .14), P.MUSTARD * 1.1, Color(.30, .25, .25), 0, night)
	fn.name = "FightNight"
	for i in (14 if fn.visible else 0):  # chaser bulbs round it
		k.ball(.045, Vector3(-4.75 + i * .30, 4.24, BACK + .58), "paint", Color(1.8, 1.4, .7) if night else Color(1.1, 1.0, .8), Vector3.ONE, "glow" if night else "", 6)
	P.fire_escape(k, Vector3(3.6, 4.25, BACK + .82), 2.6)
	P.ac_unit(k, Vector3(-9.4, 3.75, BACK + .52))
	for x in [-13.4, -6.4, 3.2, 14.6]:
		P.lamp_post(k, Vector3(x, .15, -3.85), night)
	P.dumpster(k, Vector3(-9.6, .15, -4.25), Color(.36, .58, .46))
	P.bags(k, Vector3(-8.1, .15, -4.2), 3)
	P.hydrant(k, Vector3(-4.7, .15, -3.85))
	P.news_box(k, Vector3(-7.35, .15, -4.0), P.TEAL)
	P.news_box(k, Vector3(-6.95 + .15, .15, -4.45), P.MUSTARD)
	for x in [-11.3, -2.3, 1.2]:
		P.meter(k, Vector3(x, .15, -3.75))
	if season == "summer":
		P.bench(k, SUMMER_BENCH, 1.6)
	P.bus_shelter(k, Vector3(8.3, .15, -4.25))
	P.trash_can(k, Vector3(6.2, .15, -4.0))
	P.tree(k, Vector3(11.8, .15, -4.2), 3.4, Color(1.0, .92, .6), 4)
	k.cyl(.035, 2.9, Vector3(5.7, 1.6, -3.7), "steel", Color(.7, .7, .75), Vector3.ZERO, -1, 8)
	k.lathe([Vector2(.001, -.015), Vector2(.34, -.015), Vector2(.34, .015), Vector2(.001, .015)], Vector3(5.7, 2.95, -3.65), "paint", P.TEAL, Vector3(90, 0, 0), 20)
	var bus := Look.label(parent, "BUS", Vector3(5.7, 2.95, -3.60), 40, P.CREAM)
	bus.name = "BusSign"
	bus.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	bus.outline_size = 6
	k.box(Vector3(.30, .44, .02), Vector3(5.7, 2.28, -3.66), "paint", P.CREAM)
	for i in 4:
		k.box(Vector3(.22, .03, .01), Vector3(5.7, 2.40 - i * .08, -3.645), "paint", P.INKY, Vector3.ZERO, .002, "flat")
	k.tube([Vector3(-W, 5.0, -3.2), Vector3(-6.4, 4.72, -3.2), Vector3(3.2, 4.76, -3.2), Vector3(W, 5.1, -3.2)], .012, "paint", P.INKY, 4, "flat")

## Behind The Ninth Round: loading door, dumpsters, grease, crates, a string of bulbs.
static func alley(k: SetKit, parent: Node) -> void:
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

## In front of the apartment building at dusk.
static func doorstep(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(W * 2, 10.6), Vector3(0, 0, 3.7), "asphalt")
	k.floor_(Vector2(W * 2, 2.4), Vector3(0, .06, -2.65), "sidewalk", Color(1.06, 1.03, 1.0))
	k.box(Vector3(W * 2, .14, .18), Vector3(0, .02, -1.42), "concrete", Color(1.1, 1.06, 1.02))
	k.floor_(Vector2(W * 2, 2.7), Vector3(0, .05, -4.05), "grass", Color(1.1, 1.05, 1.0))
	k.floor_(Vector2(1.7, 1.6), Vector3(2.0, .07, -4.3), "sidewalk", Color(1.05, 1.0, .98))
	for q in [[-3.4, .4, 1.2, .5, 3], [5.0, 2.2, 1.4, .5, 8]]:
		k.blot(q[2], q[3], Vector3(q[0], .004, q[1]), Color(.84, .82, .88), "asphalt", q[4], .3)
	# the building: brick below, siding above
	k.box(Vector3(W * 2, 3.5, .6), Vector3(0, 1.75, BACK - .1), "brick", Color(1.08, 1.0, .95), Vector3.ZERO, .02)
	k.box(Vector3(W * 2, 3.6, .56), Vector3(0, 5.3, BACK - .1), "siding", Color(.90, .92, .88), Vector3.ZERO, .02)
	k.box(Vector3(W * 2, .24, .80), Vector3(0, 3.55, BACK - .05), "paint", P.CREAM)
	k.box(Vector3(W * 2, .40, .70), Vector3(0, .2, BACK - .05), "concrete", Color(.95, .92, .92))
	for x in [-12.6, -9.0, -5.6, -2.2, 6.2, 9.8, 13.4]:
		P.window(k, Vector3(x, 2.05, BACK + .22), Vector2(1.25, 1.35), P.CREAM, x in [-5.6, 6.2, -12.6])
		P.window(k, Vector3(x, 4.95, BACK + .20), Vector2(1.15, 1.4), P.CREAM, x in [-2.2, 9.8])
	P.ac_unit(k, Vector3(-2.2, 1.62, BACK + .52))
	k.box(Vector3(1.5, .14, .34), Vector3(6.2, 1.18, BACK + .42), "wood", Color(.9, .8, .75))  # window box
	for i in 5:
		k.ball(.12, Vector3(5.65 + i * .28, 1.33, BACK + .44), "grass", [Color(1.2, 1.1, 1), Color(3.0, .9, 1.4), Color(1.2, 1.1, 1), Color(3.0, 1.7, .9), Color(1.2, 1.1, 1)][i], Vector3.ONE, "", 7)
	# the stoop
	for i in 3:
		k.box(Vector3(2.5 - i * .1, .20, 1.35 - i * .38), Vector3(2.0, .12 + i * .20, -4.35 - i * .19), "concrete", Color(1.12, 1.08, 1.04))
	P.door(k, Vector3(2.0, .62, BACK + .22), Vector2(1.10, 2.2), Color(.30, .46, .46), true, true)
	k.box(Vector3(2.4, .14, 1.0), Vector3(2.0, 3.15, BACK + .65), "paint", P.CREAM)
	for s in [-1, 1]:
		k.box(Vector3(.14, 2.5, .14), Vector3(2.0 + s * 1.05, 1.86, BACK + 1.05), "paint", P.CREAM)
		k.tube([Vector3(2.0 + s * 1.18, 1.42, BACK + .5), Vector3(2.0 + s * 1.18, .95, -3.65)], .03, "paint", P.INKY, 6)
		for j in 3:
			k.box(Vector3(.035, .85, .035), Vector3(2.0 + s * 1.18, .78 - j * .10, -4.55 + j * .42), "paint", P.INKY, Vector3.ZERO, .004)
	k.ball(.12, Vector3(2.0, 2.98, BACK + .7), "paint", Color(1.8, 1.45, .8), Vector3.ONE, "glow", 9)
	sign_(k, parent, "214", Vector3(3.55, 2.35, BACK + .26), Vector2(.52, .30), Color(.24, .27, .32), P.BRASS, P.CREAM)
	k.box(Vector3(.90, .03, .55), Vector3(2.0, .55, -4.55), "carpet", Color(1.2, .95, .75), Vector3.ZERO, .006)
	for i in 4:  # buzzers
		k.box(Vector3(.05, .05, .02), Vector3(.98, 1.62 + i * .09, BACK + .30), "paint", P.BRASS, Vector3.ZERO, .004)
	# picket fence with a gap at the path
	var x := -W
	while x < W:
		if x < .75 or x > 3.2:
			k.cut(PackedVector2Array([Vector2(-.055, 0), Vector2(.055, 0), Vector2(.055, .72), Vector2(0, .82), Vector2(-.055, .72)]), .03, Vector3(x, .06, -3.92), "paint", P.CREAM * (.92 + .10 * absf(sin(x * 7.0))), Vector3(0, 0, 2.5 * sin(x * 11.0)))
		x += .24
	for seg in [[-W, .75], [3.2, W]]:
		for y in [.26, .56]:
			k.box(Vector3(seg[1] - seg[0], .06, .035), Vector3((seg[0] + seg[1]) / 2, y + .06, -3.95), "paint", P.CREAM * .95, Vector3.ZERO, .006)
	P.tree(k, Vector3(-8.5, .05, -4.75), 3.7, Color(1.05, 1.0, .85), 3)
	P.tree(k, Vector3(8.4, .05, -4.6), 3.5, Color(1.25, .95, .60), 8)
	P.tree(k, Vector3(-15.0, .05, -3.7), 4.0, Color(1.05, .95, .8), 12)
	for q in [[-4.0, 1.3, 2], [.1, .9, 4], [4.4, 1.0, 6], [5.9, 1.2, 9], [-10.4, 1.4, 11], [11.8, 1.3, 14]]:
		P.bush(k, Vector3(q[0], .05, -4.55), q[1], Color(1.0, 1.0, .95), q[2])
	P.lamp_post(k, Vector3(-9.4, .06, -3.6), true)
	P.lamp_post(k, Vector3(9.8, .06, -3.6), true)
	# mailbox, bins, the stroller, a tricycle's worth of toys
	k.box(Vector3(.50, .62, .44), Vector3(-5.5, .78, -3.66), "paint", Color(.34, .46, .70))
	k.cyl(.25, .44, Vector3(-5.5, 1.09, -3.66), "paint", Color(.34, .46, .70), Vector3(90, 0, 0), -1, 16)
	k.box(Vector3(.34, .10, .03), Vector3(-5.5, 1.10, -3.42), "paint", Color(.20, .28, .46))
	for sx in [-1, 1]:
		k.box(Vector3(.06, .46, .34), Vector3(-5.5 + sx * .20, .28, -3.66), "paint", Color(.26, .36, .56))
	P.trash_can(k, Vector3(10.9, .06, -2.2), Color(.55, .70, .62))
	stroller(k, Vector3(-3.4, .06, -3.74), 10)
	P.carton(k, Vector3(7.5, 0, .5), Vector3(.62, .44, .48), 14)  # the diaper box
	var d := Look.label(parent, "DIAPERS", Vector3(7.5, .72, 0.5), 34, Color.WHITE)
	d.name = "Diapers"

static func stroller(k: SetKit, p: Vector3, yaw := 0.0, col := Color(.92, .46, .56)) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)
	k.lathe([Vector2(.001, -.14), Vector2(.20, -.13), Vector2(.27, 0), Vector2(.27, .10), Vector2(.24, .10), Vector2(.22, 0), Vector2(.001, -.05)], Vector3(0, .62, 0), "cloth", col * 1.2, Vector3.ZERO, 14)
	k.ball(.27, Vector3(-.06, .76, 0), "cloth", col * 1.05, Vector3(.85, .85, 1.0), "", 12)
	k.box(Vector3(.30, .10, .40), Vector3(.05, .66, 0), "cloth", P.CREAM * 1.6, Vector3(0, 0, -14), .04)
	for s in [-1, 1]:
		k.tube([Vector3(-.28, .13, s * .22), Vector3(.10, .52, s * .22), Vector3(.42, .98, s * .20)], .018, "steel", Color(.8, .8, .85), 6)
		k.tube([Vector3(.28, .13, s * .22), Vector3(-.10, .52, s * .22)], .018, "steel", Color(.8, .8, .85), 6)
		for x in [-.28, .28]:
			k.cyl(.13, .05, Vector3(x, .13, s * .24), "paint", P.INKY, Vector3(90, 0, 0), -1, 14)
			k.cyl(.06, .06, Vector3(x, .13, s * .245), "steel", Color(.8, .8, .85), Vector3(90, 0, 0), -1, 10)
	k.tube([Vector3(.42, .98, -.20), Vector3(.42, .98, .20)], .024, "paint", P.INKY, 6)
	k.xf = keep
## The Pit: level B2 of a parking garage with a rope line, one hard lamp and a crowd that paid cash.
static func pit(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(W * 2, 14.2), Vector3(0, 0, 1.9), "concrete", Color(.74, .72, .78))
	for x in range(-18, 19, 3):
		k.box(Vector3(.12, .01, 2.4), Vector3(x, .006, -2.1), "concrete", Color(1.45, 1.15, .50), Vector3.ZERO, .002, "flat")
	k.blot(3.4, 2.3, Vector3(0, .004, .3), Color(.58, .55, .62), "concrete", 5, .08, 34)      # where people have been standing for years
	k.blot(.7, .4, Vector3(-3.0, .008, 1.2), Color(.62, .24, .22), "concrete", 9, .4)
	k.blot(.4, .3, Vector3(2.4, .008, -.9), Color(.62, .24, .22), "concrete", 13, .4)
	k.box(Vector3(W * 2, 7, .5), Vector3(0, 3.5, BACK - .5), "block", Color(.74, .72, .80), Vector3.ZERO, .02)
	k.box(Vector3(W * 2, .60, .06), Vector3(0, 1.25, BACK - .24), "paint", Color(.80, .30, .22), Vector3.ZERO, .004)
	k.box(Vector3(W * 2, .5, 1.3), Vector3(0, 5.35, -4.7), "concrete", Color(.60, .58, .64))   # ceiling beam
	for x in [-13.5, -7.6, 7.6, 13.5]:
		k.box(Vector3(.95, 7, .95), Vector3(x, 3.5, -4.55), "concrete", Color(.92, .90, .96), Vector3.ZERO, .05)
		for j in 5:  # hazard stripes
			k.box(Vector3(.97, .16, .97), Vector3(x, .20 + j * .26, -4.55), "paint", P.MUSTARD if j % 2 == 0 else P.INKY, Vector3.ZERO, .03)
		var b := Look.label(parent, "B2", Vector3(x, 2.5, -4.05), 90, Color(.62, .16, .14))
		b.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		b.outline_size = 0
	sign_(k, parent, "THE PIT · LEVEL B2", Vector3(0, 4.0, BACK - .16), Vector2(4.8, .74), Color(.16, .14, .17), Color(1.0, .34, .24), Color(.62, .16, .14), 0, true)
	for s in [-1, 1]:  # tube lights, one dying
		k.box(Vector3(2.0, .07, .16), Vector3(s * 4.6, 4.75, -4.0), "paint", Color(1.6, 1.6, 1.7) if s < 0 else Color(.9, .85, .7), Vector3(0, 0, 0.0 if s < 0 else -5.0), .01, "glow")
		k.box(Vector3(2.2, .10, .24), Vector3(s * 4.6, 4.83, -4.0), "paint", P.INKY, Vector3(0, 0, 0.0 if s < 0 else -5.0))
	# the crowd, three deep, somebody's kid on a crate, somebody's fist up
	for i in 26:
		var x := -9.6 + i * .76
		if absf(absf(x) - 7.6) < .7 or absf(x - Corner.SPOT.x) < Corner.ROOM:  # the pillars, and Brittany's corner
			continue
		var row := i % 3
		P.watcher(k, Vector3(x, .02 + row * .16, -3.95 - row * .34), 1.52 + .10 * ((i * 7) % 5), Color(.30, .25, .34).lightened(.05 * ((i * 5) % 4)) if row > 0 else [Color(.40, .24, .27), Color(.24, .31, .38), Color(.38, .33, .24), Color(.29, .24, .37)][i % 4], (i * 5) % 7 == 0, 1 if (i * 3) % 8 == 0 else 0)
	for x in [-9.4, -4.7, 0.0, 4.7, 9.4]:  # rope line in oil-drum stands
		k.lathe([Vector2(.001, 0), Vector2(.24, 0), Vector2(.22, .10), Vector2(.05, .13), Vector2(.045, 1.05), Vector2(.075, 1.08), Vector2(.001, 1.12)], Vector3(x, 0, -3.62), "paint", P.CREAM, Vector3.ZERO, 12)
	for j in 2:
		var pts := []
		for i in 25:
			var t := i / 24.0
			pts.append(Vector3(-9.4 + 18.8 * t, .98 - j * .38 - .12 * absf(sin(t * PI * 4)), -3.62))
		k.tube(pts, .035, "cloth", Color(1.35, .40, .32) if j == 0 else P.CREAM * 1.4, 6)
	P.barrel(k, Vector3(-9.0, 0, -2.9), Color(.62, .30, .26))
	k.ball(.24, Vector3(-9.0, .98, -2.9), "paint", Color(1.9, .95, .30), Vector3(1, 1.3, 1), "glow", 8)
	k.box(Vector3(1.6, .06, .7), Vector3(9.4, .78, -2.9), "planks", Color(1.1, 1.0, .9))     # the bookie's table
	for s in [-1, 1]:
		k.box(Vector3(.05, .76, .60), Vector3(9.4 + s * .7, .38, -2.9), "paint", P.INKY)
	k.box(Vector3(.40, .22, .28), Vector3(9.2, .92, -2.9), "paint", Color(.40, .50, .42))
	k.box(Vector3(.9, 1.2, .04), Vector3(10.6, 1.9, BACK - .20), "paint", Color(.20, .28, .25))   # odds board
	for i in 5:
		k.box(Vector3(.62 - .1 * (i % 3), .05, .01), Vector3(10.55, 2.3 - i * .19, BACK - .17), "paint", P.CREAM, Vector3.ZERO, .002, "flat")
	P.carton(k, Vector3(-11.6, 0, -4.0), Vector3(.8, .6, .6), 10)

## Price Pharaoh: gold trim, painted columns, a sphinx with a price tag, aisles that actually hold groceries.
static func grocery(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(W * 2, 14.2), Vector3(0, 0, 1.9), "lino", Color(1.0, .98, .92))
	k.blot(1.0, .5, Vector3(3.4, .004, 1.6), Color(.82, .52, .30), "lino", 4, .4)            # clean-up on this one
	k.box(Vector3(W * 2, 7, .5), Vector3(0, 3.5, BACK - .5), "plaster", Color(1.05, .92, .70), Vector3.ZERO, .02)
	k.box(Vector3(W * 2, .34, .10), Vector3(0, 2.92, BACK - .20), "paint", Color(.24, .46, .50))
	for i in 38:  # a frieze of little pyramids
		k.cut(PackedVector2Array([Vector2(-.30, 0), Vector2(.30, 0), Vector2(0, .34)]), .05, Vector3(-W + .5 + i * 1.0, 3.12, BACK - .20), "paint", P.MUSTARD if i % 2 else Color(.80, .32, .22))
	for x in [-14.0, -9.2, -4.4, .4, 5.2, 10.0, 14.8]:
		P.shelving(k, Vector3(x, 0, -4.45), 4.0, 2.3, .72, "shelfstock", Color(.96, .92, .84), Color(.24, .46, .50))
	for q in [["CANS", -9.2], ["SUGAR", -4.4], ["MORE SUGAR", .4], ["REGRET", 5.2], ["PETS?", 10.0]]:
		var l := Look.label(parent, q[0], Vector3(q[1], 2.52, -4.36), 42, P.CREAM)
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.outline_size = 6
	for x in [-6.8, 2.8, 12.4, -16.4]:  # painted columns between the aisles
		k.lathe([Vector2(.001, 0), Vector2(.30, 0), Vector2(.30, .16), Vector2(.20, .24), Vector2(.18, 3.0), Vector2(.30, 3.5), Vector2(.34, 3.6), Vector2(.001, 3.62)], Vector3(x, 0, -3.95), "plaster", Color(1.10, .88, .58), Vector3.ZERO, 14)
		for j in 5:
			k.cyl(.195, .10, Vector3(x, .7 + j * .52, -3.95), "paint", [Color(.80, .32, .22), Color(.24, .46, .50), P.MUSTARD][j % 3], Vector3.ZERO, -1, 14)
	sign_(k, parent, "PRICE PHARAOH", Vector3(-2.0, 4.15, BACK - .14), Vector2(5.4, .86), Color(.24, .46, .50), P.MUSTARD, P.BRASS)
	sign_(k, parent, "DOUBLE COUPONS TODAY", Vector3(4.6, 3.98, BACK - .10), Vector2(3.4, .46), Color(.72, .20, .16), P.CREAM, P.MUSTARD)
	sphinx(k, Vector3(-10.2, 0, -2.7), 34)
	# end caps: a pyramid of cans, melons, a freezer chest
	for lvl in 5:
		for i in 5 - lvl:
			k.cyl(.115, .20, Vector3(8.3 + (i - (4 - lvl) / 2.0) * .24, .10 + lvl * .205, -3.72), "paint", P.RED if (i + lvl) % 2 else P.CREAM, Vector3.ZERO, -1, 10)
	k.box(Vector3(1.9, .80, .8), Vector3(-2.0, .40, -3.84), "crate", Color(1.05, .98, .9))
	for i in 11:
		k.ball(.15, Vector3(-2.75 + (i % 6) * .30, .86 + .12 * (i / 6), -4.0 + .22 * ((i * 2) % 3) * .6), "grass", Color(1.25, 1.45, 1.0) if i % 3 else Color(2.0, 1.5, .7), Vector3(1.1, .95, 1), "", 8)
	k.box(Vector3(.50, .30, .02), Vector3(-2.0, .48, -3.425), "paint", P.MUSTARD, Vector3(0, 0, -4))
	for x in [-7.0, -2.0, 3.0, 8.0]:
		k.box(Vector3(1.5, .05, .30), Vector3(x, 5.0, -3.6), "paint", Color(1.55, 1.55, 1.5), Vector3.ZERO, .01, "glow")
	# carts, off the fight's right shoulder
	# nose to the camera: from behind a cart is a plain steel box. The second one is empty.
	for q in [[7.95, 1.5, -62, true], [8.95, 1.1, -70, false]]:
		var cart := Look.model(parent, "res://models/props/wrr/shopping_cart.glb", Vector3(q[0], 0, q[1]), q[2], 1.0, {}, 1.4)
		(cart.find_child("groceries", true, false) as Node3D).visible = q[3]

static func sphinx(k: SetKit, p: Vector3, yaw := 0.0) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)
	var gold := Color(1.16, .88, .46)
	k.box(Vector3(1.0, .22, 2.0), Vector3(0, .11, 0), "concrete", Color(1.05, .95, .80))
	k.box(Vector3(.62, .52, 1.3), Vector3(0, .50, -.20), "plaster", gold, Vector3.ZERO, .12)
	for s in [-1, 1]:
		k.box(Vector3(.20, .18, .85), Vector3(s * .22, .31, .55), "plaster", gold, Vector3.ZERO, .06)
	k.box(Vector3(.50, .60, .42), Vector3(0, .82, .32), "plaster", gold, Vector3.ZERO, .10)
	k.ball(.22, Vector3(0, 1.30, .38), "plaster", gold, Vector3(.9, 1.1, .95), "", 12)
	k.cut(PackedVector2Array([Vector2(-.34, -.30), Vector2(.34, -.30), Vector2(.25, .26), Vector2(.12, .34), Vector2(-.12, .34), Vector2(-.25, .26)]), .24, Vector3(0, 1.28, .26), "paint", Color(.24, .46, .50))
	for j in 4:
		k.box(Vector3(.60 - .05 * j, .05, .26), Vector3(0, 1.05 + j * .13, .26), "paint", P.MUSTARD, Vector3.ZERO, .01)
	for s in [-1, 1]:
		k.box(Vector3(.09, .035, .03), Vector3(s * .085, 1.34, .575), "paint", P.INKY, Vector3(0, 0, s * 6), .004, "flat")
	k.box(Vector3(.12, .03, .03), Vector3(0, 1.19, .57), "paint", Color(.50, .20, .16), Vector3.ZERO, .004, "flat")
	k.box(Vector3(.46, .30, .03), Vector3(.02, .72, .60), "paint", P.CREAM, Vector3(0, 0, -8))
	k.box(Vector3(.30, .06, .01), Vector3(.02, .74, .622), "paint", P.RED, Vector3(0, 0, -8), .002, "flat")
	k.xf = keep

## Little Lambs Academy: a good school with a bad waitlist.
static func daycare(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(W * 2, 14.2), Vector3(0, 0, 1.9), "floorboards", Color(1.12, 1.06, .96))
	for i in 5:
		for j in 3:  # foam mat
			k.box(Vector3(1.18, .03, 1.18), Vector3(-2.4 + i * 1.2, .015, -1.9 + j * 1.2), "playmat", Color(1.05, 1.02, 1.0), Vector3.ZERO, .004, "flat")
	k.box(Vector3(W * 2, 7, .5), Vector3(0, 3.5, BACK - .5), "plaster", Color(.74, .92, .98), Vector3.ZERO, .02)
	k.box(Vector3(W * 2, 1.15, .10), Vector3(0, .58, BACK - .22), "planks", Color(1.5, 1.45, 1.3))
	k.box(Vector3(W * 2, .10, .16), Vector3(0, 1.18, BACK - .20), "paint", P.CREAM)
	for q in [[-11, 3.8, 1.3], [-4.6, 4.3, 1.0], [6.2, 4.4, 1.2], [12.4, 3.9, 1.4]]:  # painted clouds
		for b in [[0, 0, .5], [.55, -.06, .36], [-.55, -.08, .34], [.18, .22, .34]]:
			k.cyl(b[2] * q[2], .02, Vector3(q[0] + b[0] * q[2], q[1] + b[1] * q[2], BACK - .24), "plaster", Color(1.18, 1.20, 1.22), Vector3(90, 0, 0), -1, 16, "flat")
	for q in [[-8.0, 1.0], [-6.6, .8], [8.9, 1.0], [10.3, .82]]:  # painted lambs
		lamb(k, Vector3(q[0], 1.95, BACK - .22), q[1])
	sign_(k, parent, "LITTLE LAMBS ACADEMY", Vector3(0, 3.95, BACK - .16), Vector2(5.4, .72), Color(.46, .28, .52), P.CREAM, P.MUSTARD)
	sign_(k, parent, "WAITLIST: 2 YEARS", Vector3(0, 3.28, BACK - .16), Vector2(2.6, .36), P.CREAM, Color(.62, .16, .14), Color(.46, .28, .52))
	for i in 7:  # masterpieces on a string
		var x := -4.4 + i * 1.45
		if absf(x) < 1.0:
			continue
		P.poster(k, Vector3(x, 2.1 + .06 * sin(i * 2.0), BACK - .20), Vector2(.72, .58), [P.CREAM, P.CREAM, P.MUSTARD, P.CREAM][i % 4], [P.RED, P.TEAL, P.CREAM, Color(.46, .28, .52)][i % 4], -5 + (i * 7) % 11, [1, 0, 2][i % 3])
		k.box(Vector3(.05, .10, .03), Vector3(x, 2.42, BACK - .18), "paint", P.RED, Vector3.ZERO, .004)
	k.tube([Vector3(-5.2, 2.46, BACK - .18), Vector3(0, 2.38, BACK - .18), Vector3(5.2, 2.46, BACK - .18)], .008, "paint", P.INKY, 4, "flat")
	# cubbies with coats, toy shelf, little tables and chairs
	for c in [-9.4, 7.4]:
		k.box(Vector3(3.0, 1.5, .5), Vector3(c, .75, -4.62), "wood", Color(1.25, 1.12, .95))
		for i in 5:
			k.box(Vector3(.50, .56, .04), Vector3(c - 1.18 + i * .59, 1.10, -4.36), "paint", [P.RED, P.MUSTARD, P.TEAL, P.LEAF, Color(.60, .40, .66)][i].darkened(.45), Vector3.ZERO, .01, "flat")
			k.box(Vector3(.50, .52, .04), Vector3(c - 1.18 + i * .59, .42, -4.36), "paint", P.INKY, Vector3.ZERO, .01, "flat")
			k.ball(.15, Vector3(c - 1.18 + i * .59, .38, -4.32), "cloth", [P.TEAL, P.RED, P.MUSTARD, Color(.60, .40, .66), P.LEAF][i] * 1.3, Vector3(1, 1.1, .7), "", 8)
			k.box(Vector3(.22, .34, .08), Vector3(c - 1.18 + i * .59, 1.12, -4.33), "cloth", [P.MUSTARD, P.LEAF, P.RED, P.TEAL, P.CREAM][i] * 1.25, Vector3(0, 0, 3), .03)
	block_tower(k, Vector3(-6.2, 0, -4.1))
	block_tower(k, Vector3(4.7, 0, -4.2), 5)
	teddy(k, Vector3(-3.5, 0, -4.2), 1.15, 14)
	teddy(k, Vector3(9.8, 0, -3.7), .8, -20, Color(1.0, .92, .84))
	for q in [[-1.7, -4.1], [1.6, -4.15]]:
		k.cyl(.50, .06, Vector3(q[0], .48, q[1]), "wood", Color(1.35, 1.2, 1.0), Vector3.ZERO, -1, 18)
		k.cyl(.05, .46, Vector3(q[0], .23, q[1]), "paint", P.CREAM, Vector3.ZERO, -1, 8)
		for s in [-1, 1]:
			var cx: float = q[0] + s * .72
			k.box(Vector3(.30, .05, .30), Vector3(cx, .28, q[1] + .1), "paint", P.RED if s < 0 else P.TEAL)
			k.box(Vector3(.05, .32, .28), Vector3(cx + s * .14, .46, q[1] + .1), "paint", P.RED if s < 0 else P.TEAL)
			for a in [-.11, .11]:
				k.box(Vector3(.035, .27, .035), Vector3(cx + a, .13, q[1] + .22), "paint", P.CREAM, Vector3.ZERO, .005)
	P.plant(k, Vector3(11.0, 0, -4.2), 1.4, P.MUSTARD)
	for i in 6:  # loose blocks, safely past the fight
		k.box(Vector3(.17, .17, .17), Vector3(7.7 + (i % 3) * .34, .085, -2.6 + i * .42), "paint", [P.RED, P.MUSTARD, P.TEAL][i % 3], Vector3(0, i * 31, 0), .02)

static func lamb(k: SetKit, p: Vector3, s := 1.0) -> void:
	for b in [[0, 0, .30], [.22, .10, .20], [-.22, .10, .20], [.24, -.08, .19], [-.24, -.08, .19], [0, .18, .20]]:
		k.cyl(b[2] * s, .03, p + Vector3(b[0], b[1], 0) * s, "plaster", Color(1.22, 1.20, 1.16), Vector3(90, 0, 0), -1, 14, "flat")
	k.cyl(.14 * s, .04, p + Vector3(.42, .16, .01) * s, "paint", Color(.36, .30, .34), Vector3(90, 0, 0), -1, 14, "flat")
	for x in [-.18, .18]:
		k.box(Vector3(.06, .24, .02) * s, p + Vector3(x, -.36, 0) * s, "paint", Color(.36, .30, .34), Vector3.ZERO, .004, "flat")
	k.cyl(.022 * s, .05, p + Vector3(.46, .20, .02) * s, "paint", P.CREAM, Vector3(90, 0, 0), -1, 8, "flat")

static func block_tower(k: SetKit, p: Vector3, n := 7) -> void:
	for i in n:
		var row := 0 if i < 3 else (1 if i < 5 else 2)
		var col: int = i - [0, 3, 5][row]
		k.box(Vector3(.36, .36, .36), p + Vector3((col - (2 - row) / 2.0) * .39, .18 + row * .365, .04 * sin(i * 3.0)), "paint", [P.RED, P.MUSTARD, P.TEAL, P.LEAF, Color(.60, .40, .66)][i % 5], Vector3(0, 6 * sin(i * 5.0), 0), .035)
		k.box(Vector3(.20, .20, .01), p + Vector3((col - (2 - row) / 2.0) * .39, .18 + row * .365, .04 * sin(i * 3.0) + .188), "paint", P.CREAM, Vector3(0, 0, 45 * (i % 2)), .003, "flat")

static func teddy(k: SetKit, p: Vector3, s := 1.0, yaw := 0.0, col := Color(.98, .72, .48)) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * s), p)
	k.ball(.26, Vector3(0, .27, 0), "cloth", col, Vector3(1, 1.05, .85), "", 12)
	k.ball(.20, Vector3(0, .64, .02), "cloth", col, Vector3(1.05, .95, .9), "", 12)
	k.ball(.10, Vector3(0, .60, .17), "cloth", col.lightened(.35) * 1.2, Vector3(1.1, .8, .8), "", 9)
	k.ball(.030, Vector3(0, .635, .25), "paint", P.INKY, Vector3(1.3, .8, .8), "", 7)
	for d in [-1, 1]:
		k.ball(.075, Vector3(d * .16, .80, .0), "cloth", col, Vector3(1, 1, .6), "", 9)
		k.ball(.022, Vector3(d * .075, .69, .185), "paint", P.INKY, Vector3.ONE, "", 7)
		k.ball(.11, Vector3(d * .27, .36, .06), "cloth", col, Vector3(.8, 1.4, .8), "", 9)
		k.ball(.13, Vector3(d * .17, .10, .20), "cloth", col, Vector3(.85, .85, 1.3), "", 9)
	k.xf = keep

## No Sleep: Octavia's room at 3 AM, the way four days awake draws it. Everything leans.
static func nightmare(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(W * 2, 14.2), Vector3(0, 0, 1.9), "floorboards", Color(.70, .52, 1.15))
	k.box(Vector3(W * 2, 9, .5), Vector3(0, 4.5, BACK - 1.6), "night", Color(1.7, 1.5, 1.9), Vector3.ZERO, .02, "glow")
	k.tint = Color(.86, .74, 1.10)
	k.blot(4.6, 2.2, Vector3(0, .01, -.6), Color(.72, .62, 1.05), "rug", 3, .10, 34)
	# wallpaper torn away to the sky
	var tear := PackedVector2Array([Vector2(-W, 0), Vector2(W, 0), Vector2(W, 2.6), Vector2(14, 3.4), Vector2(11.5, 2.2), Vector2(9, 3.3), Vector2(7.2, 1.7), Vector2(5, 2.6), Vector2(3.4, 1.5), Vector2(.8, 2.4), Vector2(-1.4, 1.4), Vector2(-3.4, 2.7), Vector2(-5.0, 1.9), Vector2(-7.6, 3.6), Vector2(-9.6, 2.4), Vector2(-12, 3.7), Vector2(-15, 2.7), Vector2(-W, 3.5)])
	k.cut(tear, .20, Vector3(0, 0, BACK - .2), "wallpaper", Color(1.0, .74, 1.15))
	k.box(Vector3(W * 2, .26, .14), Vector3(0, .13, BACK - .06), "paint", Color(1.0, .92, 1.1))
	# the moon, with a face that knows what time it is
	k.cyl(1.15, .16, Vector3(6.4, 3.9, BACK - 1.0), "plaster", Color(1.9, 1.7, 1.15), Vector3(90, 0, 0), -1, 30, "glow")
	for q in [[-.35, .20, .13], [.35, .24, .13]]:
		k.cyl(q[2], .05, Vector3(6.4 + q[0], 3.9 + q[1], BACK - .90), "paint", Color(.40, .28, .50), Vector3(90, 0, 0), -1, 12, "glow")
	k.box(Vector3(.66, .08, .04), Vector3(6.4, 3.52, BACK - .90), "paint", Color(.40, .28, .50), Vector3(0, 0, -8), .01, "glow")
	for i in 15:
		var a := i * 2.399
		var s := .10 + .06 * (i % 3)
		var st := PackedVector2Array()
		for j in 10:
			var b := TAU * j / 10 + PI / 2 + i
			st.append(Vector2(cos(b), sin(b)) * s * (1.0 if j % 2 == 0 else .42))
		k.cut(st, .03, Vector3(-9.5 + i * 1.3, 3.5 + sin(a) * .9, BACK - .9), "plaster", Color(1.9, 1.6, .9), Vector3.ZERO, "glow")
	crib(k, Vector3(-6.6, 0, -4.4), 1.75, 6)
	# the mobile: a giant arm with sheep on strings
	k.tube([Vector3(-9.6, 0, -4.7), Vector3(-9.4, 3.6, -4.6), Vector3(-7.6, 4.4, -4.3), Vector3(-3.6, 4.1, -4.1)], .06, "paint", P.CREAM, 8)
	for i in 4:
		var x := -7.4 + i * 1.25
		var y := 2.95 + .22 * (i % 2)
		k.tube([Vector3(x, 4.35 - .05 * i, -4.2), Vector3(x, y + .3, -4.2)], .010, "paint", P.CREAM, 4, "flat")
		for b in [[0, 0, .24], [.17, .06, .17], [-.17, .06, .17], [0, .14, .16]]:
			k.ball(b[2], Vector3(x + b[0], y + b[1], -4.2), "cloth", Color(1.45, 1.4, 1.5), Vector3.ONE, "", 9)
		k.ball(.13, Vector3(x + .30, y + .12, -4.1), "cloth", Color(.42, .34, .48), Vector3(.9, 1.1, .9), "", 9)
	# the clock that never moves, a leaning dresser, a lamp, blocks that spell nothing good
	var keep := k.xf
	k.xf = Transform3D(SetKit._rot(Vector3(0, 0, 5)), Vector3(2.2, 0, -4.55))
	k.box(Vector3(1.9, 1.35, .60), Vector3(0, .72, 0), "wood", Color(1.05, .82, 1.0))
	for i in 3:
		for s in [-1, 1]:
			k.box(Vector3(.84, .36, .04), Vector3(s * .46, .30 + i * .42, .31), "wood", Color(1.25, .98, 1.15), Vector3.ZERO, .014)
			k.ball(.045, Vector3(s * .46, .30 + i * .42, .35), "paint", P.BRASS, Vector3.ONE, "", 7)
	k.lathe([Vector2(.001, 0), Vector2(.14, 0), Vector2(.05, .08), Vector2(.05, .30), Vector2(.02, .34)], Vector3(-.62, 1.40, 0), "paint", P.TEAL, Vector3.ZERO, 10)
	k.lathe([Vector2(.26, 0), Vector2(.14, .28)], Vector3(-.62, 1.70, 0), "cloth", Color(1.8, 1.25, .75), Vector3.ZERO, 14, "glow")
	k.xf = keep
	sign_(k, parent, "3:07 AM", Vector3(2.85, 1.86, -4.42), Vector2(1.15, .46), Color(.12, .08, .12), Color(1.0, .28, .24), Color(.24, .18, .28), 80, true)
	block_tower(k, Vector3(10.0, 0, -4.1), 7)
	teddy(k, Vector3(8.0, 0, -4.1), 1.7, -16, Color(.74, .56, .70))
	for q in [[-12.2, 1.0], [13.2, 1.2]]:
		P.bush(k, Vector3(q[0], 0, -4.2), 1.4 * q[1], Color(.9, .7, 1.3), int(q[0]))

static func crib(k: SetKit, p: Vector3, s := 1.0, yaw := 0.0, wood := Color(1.35, 1.25, 1.12)) -> void:
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * s), p)
	for z in [-.32, .32]:
		for y in [.34, .98]:
			k.box(Vector3(1.24, .05, .04), Vector3(0, y, z), "wood", wood, Vector3.ZERO, .012)
		for i in 11:
			k.box(Vector3(.025, .62, .025), Vector3(-.55 + i * .11, .66, z), "wood", wood, Vector3.ZERO, .005)
	for x in [-.62, .62]:
		k.box(Vector3(.05, .72, .66), Vector3(x, .70, 0), "wood", wood, Vector3.ZERO, .02)
		for z in [-.32, .32]:
			k.box(Vector3(.06, 1.06, .06), Vector3(x, .53, z), "wood", wood, Vector3.ZERO, .015)
			k.ball(.045, Vector3(x, 1.09, z), "wood", wood, Vector3.ONE, "", 8)
	k.box(Vector3(1.16, .14, .58), Vector3(0, .44, 0), "cloth", Color(1.4, 1.3, 1.45), Vector3.ZERO, .04)
	k.xf = keep

## The walk-in: frost, hanging sides of beef, steel racks, a strip curtain.
static func walkin(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(W * 2, 14.2), Vector3(0, 0, 1.9), "steel", Color(.86, .98, 1.06))
	for q in [[-3.8, .8, 1.6, .7, 3], [4.2, 1.8, 1.9, .6, 8], [1.0, -2.4, 2.2, .4, 5]]:
		k.blot(q[2], q[3], Vector3(q[0], .005, q[1]), Color(1.25, 1.35, 1.42), "frost", q[4], .35)
	k.box(Vector3(W * 2, 7, .5), Vector3(0, 3.5, BACK - .5), "frost", Color(.95, 1.0, 1.04), Vector3.ZERO, .02)
	k.box(Vector3(W * 2, .5, .10), Vector3(0, .25, BACK - .2), "steel", Color(.70, .78, .85))
	for x in [-14.2, -10.2, -6.2, 1.2, 5.2, 12.6]:
		steel_rack(k, Vector3(x, 0, -4.45), int(x * 3))
	# the door and its plastic strips
	k.box(Vector3(2.3, 3.0, .16), Vector3(-2.6, 1.5, BACK - .20), "steel", Color(.62, .68, .74))
	k.box(Vector3(1.9, 2.7, .10), Vector3(-2.6, 1.38, BACK - .12), "paint", Color(.24, .32, .40))
	for i in 7:
		k.box(Vector3(.26, 2.6, .02), Vector3(-3.42 + i * .27, 1.36, BACK - .05 + .02 * (i % 2)), "steel", Color(1.15, 1.35, 1.45), Vector3(0, 0, 1.2 * sin(i * 2.0)), .004)
	k.box(Vector3(.12, .5, .16), Vector3(-1.35, 1.4, BACK - .04), "paint", P.RED)
	sign_(k, parent, "WALK-IN · KEEP DOOR CLOSED", Vector3(-2.6, 3.45, BACK - .16), Vector2(3.9, .46), Color(.20, .36, .46), P.CREAM, P.CREAM)
	# rail and meat
	k.tube([Vector3(-W, 4.25, -3.75), Vector3(W, 4.25, -3.75)], .045, "steel", Color(.7, .75, .82), 7)
	for x in [-8.4, -7.2, -4.9, 3.1, 4.0, 7.2, 8.2, 9.3]:
		side_of_beef(k, Vector3(x, 4.2, -3.80), 1.0 + .12 * sin(x * 3.0), x * 40.0)
	for i in 34:  # icicles
		var x := -W + i * 1.13
		k.lathe([Vector2(.05, 0), Vector2(.03, -.10 - .10 * absf(sin(i * 2.3))), Vector2(.001, -.24 - .26 * absf(sin(i * 2.3)))], Vector3(x, 4.95, -4.3), "frost", Color(1.35, 1.45, 1.5), Vector3.ZERO, 6)
	k.box(Vector3(2.4, .8, .9), Vector3(8.8, 4.3, BACK + .1), "paint", Color(.78, .86, .90))   # the blower
	for s in [-1, 1]:
		k.cyl(.33, .05, Vector3(8.8 + s * .58, 4.3, BACK + .58), "paint", Color(.24, .32, .40), Vector3(90, 0, 0), -1, 18)
		for j in 3:
			k.box(Vector3(.56, .10, .02), Vector3(8.8 + s * .58, 4.3, BACK + .62), "steel", Color(.9, .95, 1.0), Vector3(0, 0, j * 60), .004)
	P.crate(k, Vector3(-8.9, 0, -3.7), Vector3(.8, .5, .5), 8, Color(.9, .95, 1.0))
	P.milk_crate(k, Vector3(9.2, 0, -3.6), P.RED, 14)
	P.milk_crate(k, Vector3(9.2, .33, -3.6), P.TEAL, -6)
	P.barrel(k, Vector3(10.4, 0, -3.9), Color(.80, .88, .94))

static func steel_rack(k: SetKit, p: Vector3, seed_ := 1) -> void:
	for x in [-1.6, 1.6]:
		for z in [-.26, .26]:
			k.box(Vector3(.05, 2.5, .05), p + Vector3(x, 1.25, z), "steel", Color(1.0, 1.05, 1.1), Vector3.ZERO, .008)
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	for i in 4:
		var y := .30 + i * .66
		k.box(Vector3(3.24, .05, .58), p + Vector3(0, y, 0), "steel", Color(1.0, 1.05, 1.1), Vector3.ZERO, .01)
		var x := -1.42
		while x < 1.35:
			match r.randi() % 5:
				0:
					P.carton(k, p + Vector3(x + .16, y + .02, 0), Vector3(.44, .30, .42), r.randf_range(-6, 6))
					x += .52
				1:
					k.lathe([Vector2(.001, 0), Vector2(.15, 0), Vector2(.16, .30), Vector2(.17, .34), Vector2(.001, .36)], p + Vector3(x + .08, y + .02, .02), "paint", Color(1.0, .98, .94), Vector3.ZERO, 12)
					x += .40
				2:
					k.box(Vector3(.36, .26, .40), p + Vector3(x + .10, y + .155, 0), "crate", Color(1.05, 1.0, .95), Vector3.ZERO, .012)
					for j in 3:
						k.ball(.085, p + Vector3(x + j * .11, y + .31, .04), "grass", [Color(2.4, .75, .6), Color(1.2, 1.3, .9), Color(2.6, 1.6, .5)][(seed_ + i) % 3], Vector3.ONE, "", 7)
					x += .46
				3:
					k.box(Vector3(.30, .16, .36), p + Vector3(x + .08, y + .10, 0), "paint", P.CREAM, Vector3.ZERO, .012)
					k.box(Vector3(.30, .05, .36), p + Vector3(x + .08, y + .20, 0), "paint", P.RED, Vector3.ZERO, .008)
					x += .38
				_:
					x += .24

static func side_of_beef(k: SetKit, p: Vector3, s := 1.0, yaw := 0.0) -> void:
	k.tube([p + Vector3(0, .05, 0), p + Vector3(0, -.28, 0)], .02, "steel", Color(.8, .85, .9), 5)
	k.lathe([Vector2(.001, -1.50 * s), Vector2(.13, -1.40 * s), Vector2(.21, -1.05 * s), Vector2(.17, -.78 * s), Vector2(.20, -.52 * s), Vector2(.09, -.32 * s), Vector2(.05, -.20 * s), Vector2(.001, -.18 * s)], p, "leather", Color(1.35, .56, .50), Vector3(0, yaw, 3), 10)
	for i in 4:
		k.box(Vector3(.24, .045, .06), p + Vector3(.02, (-.62 - i * .16) * s, .16), "paint", Color(1.10, .96, .88), Vector3(0, 0, -10 + i * 4), .008)

## Glass and carpet: Flambe Nation HQ, the Landlord's tower.
static func office(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(W * 2, 14.2), Vector3(0, 0, 1.9), "carpet", Color(1.0, 1.0, 1.05))
	k.box(Vector3(W * 2, 1.3, .5), Vector3(0, .65, BACK - .5), "wood", Color(.95, .84, .78), Vector3.ZERO, .02)
	k.box(Vector3(W * 2, 2.6, .5), Vector3(0, 5.6, BACK - .5), "plaster", Color(1.0, .99, .98), Vector3.ZERO, .02)
	k.box(Vector3(W * 2, 4, .2), Vector3(0, 2.9, BACK - 2.4), "paint", Color(1.05, 1.35, 1.65), Vector3.ZERO, .01, "glow")   # the sky, and the town below it
	for i in 26:
		var h := .7 + 1.5 * absf(sin(i * 1.7))
		k.box(Vector3(1.15, h, .3), Vector3(-W + i * 1.5, 1.2 + h / 2, BACK - 2.0), "brick_dark" if i % 3 else "block", Color(1.7, 1.85, 2.2), Vector3.ZERO, .01, "flat")
	for x in range(-18, 19, 3):
		k.box(Vector3(.26, 3.2, .34), Vector3(x, 2.85, BACK - .42), "paint", Color(.88, .88, .92))
	for y in [1.32, 4.30]:
		k.box(Vector3(W * 2, .14, .44), Vector3(0, y, BACK - .40), "paint", Color(.88, .88, .92))
	for x in [-15, -9, 3, 9]:  # blinds half down
		for i in 9:
			k.box(Vector3(2.66, .03, .10), Vector3(x + 1.5, 4.15 - i * .115, BACK - .34), "paint", P.CREAM, Vector3(24, 0, 0), .004)
	sign_(k, parent, "WE ARE A FAMILY™", Vector3(0, 4.0, BACK - .10), Vector2(4.4, .56), Color(.42, .26, .46), P.CREAM, P.BRASS)
	for q in [[-7.4, 0], [6.6, 1]]:
		cubicle(k, Vector3(q[0], 0, -4.2), q[1])
	P.desk(k, Vector3(-2.8, 0, -4.25))
	P.office_chair(k, Vector3(-3.0, 0, -4.85), 0)
	P.bookcase(k, Vector3(1.0, 0, -4.75), 1.5, 2.0)
	P.cooler(k, Vector3(2.4, 0, -4.55))
	P.plant(k, Vector3(-4.6, 0, -4.4), 1.6, P.TEAL)
	P.plant(k, Vector3(9.6, 0, -4.3), 1.5, P.CREAM)
	copier(k, Vector3(3.8, 0, -4.4))
	for x in [-6.6, 0.0, 6.6]:
		k.box(Vector3(2.2, .06, .7), Vector3(x, 5.6, -3.6), "paint", Color(1.55, 1.55, 1.5), Vector3.ZERO, .01, "glow")
	for i in 4:
		k.box(Vector3(.21, .004, .30), Vector3(7.6 + .3 * i, .01, -2.4 + .75 * i), "paint", P.CREAM, Vector3(0, i * 37, 0), .001, "flat")

static func cubicle(k: SetKit, p: Vector3, flip := 0) -> void:
	var c := Color(.92, .86, .98) if flip else Color(.80, .98, 1.0)
	k.box(Vector3(3.0, 1.35, .08), p + Vector3(0, .68, -.55), "cloth", c)
	for s in [-1, 1]:
		k.box(Vector3(.08, 1.35, 1.1), p + Vector3(s * 1.5, .68, 0), "cloth", c.darkened(.06))
		k.box(Vector3(.12, .07, 1.16), p + Vector3(s * 1.5, 1.38, 0), "paint", Color(.6, .6, .66))
	k.box(Vector3(3.1, .07, .12), p + Vector3(0, 1.38, -.55), "paint", Color(.6, .6, .66))
	P.desk(k, p + Vector3(.2 - .4 * flip, 0, -.05), Color(1.05, .98, .92), 1.8)
	P.poster(k, p + Vector3(-.95 + 1.9 * flip, 1.02, -.50), Vector2(.34, .44), P.CREAM, P.RED, 4, 1)
	k.box(Vector3(.12, .12, .01), p + Vector3(.95 - 1.9 * flip, 1.12, -.50), "paint", P.MUSTARD, Vector3(0, 0, 7), .002, "flat")
	k.box(Vector3(.12, .12, .01), p + Vector3(.78 - 1.56 * flip, 1.04, -.50), "paint", Color(.92, .52, .62), Vector3(0, 0, -5), .002, "flat")

static func copier(k: SetKit, p: Vector3) -> void:
	k.box(Vector3(.86, .92, .62), p + Vector3(0, .48, 0), "paint", Color(.96, .95, .92))
	k.box(Vector3(.90, .10, .66), p + Vector3(0, .99, 0), "paint", Color(.38, .40, .46))
	for i in 3:
		k.box(Vector3(.70, .17, .03), p + Vector3(0, .20 + i * .20, .31), "paint", Color(.84, .84, .84))
		k.box(Vector3(.20, .025, .03), p + Vector3(0, .25 + i * .20, .33), "paint", P.INKY, Vector3.ZERO, .003)
	k.box(Vector3(.22, .02, .16), p + Vector3(.26, 1.06, .22), "paint", Color(.5, 1.2, 1.0), Vector3(24, 0, 0), .003, "glow")
	k.box(Vector3(.24, .05, .32), p + Vector3(-.52, .66, 0), "paint", P.CREAM, Vector3(0, 0, 14), .008)

## The civic center: velvet, footlights, a glitter backdrop and rows of parents.
static func stage(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(W * 2, 14.2), Vector3(0, 0, 1.9), "stageboards", Color(1.15, 1.05, .95))
	k.blot(3.2, 1.9, Vector3(-3, .005, .2), Color(1.55, 1.35, 1.05), "stageboards", 3, .02, 40)
	k.blot(3.2, 1.9, Vector3(3, .005, .2), Color(1.55, 1.20, 1.20), "stageboards", 4, .02, 40)
	k.box(Vector3(W * 2, 8, .3), Vector3(0, 4, BACK - .5), "curtain", Color(1.0, 1.0, 1.0), Vector3.ZERO, .02)
	for s in [-1, 1]:  # tied-back drapes
		k.lathe([Vector2(.72, 0), Vector2(.62, .5), Vector2(.36, 1.55), Vector2(.42, 1.75), Vector2(.95, 3.4), Vector2(1.1, 6.0)], Vector3(s * 7.9, 0, -4.72), "curtain", Color(1.25, 1.1, 1.0), Vector3.ZERO, 18)
		k.lathe([Vector2(.40, -.09), Vector2(.44, 0), Vector2(.40, .09)], Vector3(s * 7.9, 1.62, -4.72), "paint", P.BRASS, Vector3.ZERO, 16)
	for i in 20:  # swag along the top
		k.cut(PackedVector2Array([Vector2(-1.0, .8), Vector2(1.0, .8), Vector2(1.0, .1), Vector2(.6, -.28), Vector2(0, -.42), Vector2(-.6, -.28), Vector2(-1.0, .1)]), .16, Vector3(-W + 1.0 + i * 1.95, 4.7, -4.0), "curtain", Color(1.35, 1.15, 1.0))
		k.box(Vector3(1.7, .06, .18), Vector3(-W + 1.0 + i * 1.95, 4.30, -3.96), "paint", P.BRASS, Vector3.ZERO, .01)
	k.box(Vector3(9.0, .55, 1.0), Vector3(0, .28, -4.35), "stageboards", Color(1.0, .85, .95))
	k.box(Vector3(9.1, .08, 1.06), Vector3(0, .57, -4.35), "paint", P.BRASS)
	for i in 3:  # the podium
		var h: float = [.42, .62, .30][i]
		k.box(Vector3(.95, h, .62), Vector3(-1.0 + i * 1.0, .61 + h / 2, -4.45), "paint", [P.CREAM, P.MUSTARD, P.TEAL][i])
		var n := Look.label(parent, ["2", "1", "3"][i], Vector3(-1.0 + i * 1.0, .61 + h * .5, -4.10), 60, [P.RED, P.CREAM, P.CREAM][i])
		n.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	trophy(k, Vector3(2.9, .61, -4.45), 1.0)
	trophy(k, Vector3(-2.9, .61, -4.45), .8)
	sign_(k, parent, "CUTEST BABY PAGEANT", Vector3(0, 3.35, BACK - .20), Vector2(6.2, .86), Color(.42, .26, .46), P.MUSTARD, P.BRASS, 0, true)
	for i in 22:
		var t := i / 21.0
		k.ball(.065, Vector3(-3.3 + 6.6 * t, 3.88, BACK - .12), "paint", Color(1.9, 1.5, .8), Vector3.ONE, "glow", 7)
		k.ball(.065, Vector3(-3.3 + 6.6 * t, 2.82, BACK - .12), "paint", Color(1.9, 1.5, .8), Vector3.ONE, "glow", 7)
	for q in [[-5.2, 2.6], [-4.7, 3.1], [5.1, 2.5], [5.6, 3.1], [4.5, 3.2], [-5.7, 3.4]]:  # balloons
		k.ball(.27, Vector3(q[0], q[1], -4.5), "paint", [P.RED, P.MUSTARD, P.TEAL, Color(.92, .56, .72)][int(absf(q[0] * 3)) % 4], Vector3(1, 1.2, 1), "", 12)
		k.tube([Vector3(q[0], q[1] - .32, -4.5), Vector3(q[0] * .98, .6, -4.5)], .007, "paint", P.CREAM, 4, "flat")
	for i in 16:  # footlights
		k.lathe([Vector2(.10, 0), Vector2(.13, .10), Vector2(.10, .16)], Vector3(-8.6 + i * 1.15, 0, -3.72), "paint", P.BRASS, Vector3(-20, 0, 0), 10)
		k.ball(.075, Vector3(-8.6 + i * 1.15, .13, -3.74), "paint", Color(1.9, 1.6, 1.0), Vector3.ONE, "glow", 7)
	k.tube([Vector3(-W, 5.05, -3.4), Vector3(W, 5.05, -3.4)], .05, "steel", Color(.6, .6, .66), 7)
	for x in [-7.0, -4.2, -1.4, 1.4, 4.2, 7.0]:
		P.stage_light(k, Vector3(x, 4.75, -3.4), 28, [Color(1.9, 1.6, 1.0), Color(1.9, 1.0, 1.3)][int(x > 0)])
	for i in 9:
		k.box(Vector3(.09, .006, .05), Vector3(-6 + i * 1.6, .012, 1.4 + 1.2 * sin(i * 3.0)), "paint", [P.RED, P.MUSTARD, P.TEAL][i % 3], Vector3(0, i * 53, 0), .001, "flat")

static func trophy(k: SetKit, p: Vector3, s := 1.0) -> void:
	k.box(Vector3(.34, .16, .34) * s, p + Vector3(0, .08 * s, 0), "wood", Color(.7, .55, .5))
	k.lathe([Vector2(.10, .16), Vector2(.03, .26), Vector2(.03, .44), Vector2(.12, .54), Vector2(.20, .72), Vector2(.21, .92), Vector2(.17, .90), Vector2(.001, .66)].map(func(q): return q * s), p, "paint", P.BRASS * 1.1, Vector3.ZERO, 14)
	for d in [-1, 1]:
		k.tube([p + Vector3(d * .19, .86, 0) * s, p + Vector3(d * .31, .82, 0) * s, p + Vector3(d * .29, .68, 0) * s, p + Vector3(d * .15, .60, 0) * s], .018 * s, "paint", P.BRASS * 1.1, 6)

## The Landlord's roof at sunset, with the whole town that owes him below.
static func roof(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(W * 2, 14.2), Vector3(0, 0, 1.9), "gravel", Color(1.05, .92, .92))
	for q in [[-2.4, .6, 2.0, 1.0, 3], [4.6, 2.0, 1.6, .7, 8]]:
		k.blot(q[2], q[3], Vector3(q[0], .005, q[1]), Color(.86, .78, .82), "gravel", q[4], .25)
	for i in 5:  # sunset bands
		k.box(Vector3(60, 2.4, .1), Vector3(0, 9.2 - i * 2.2, -17), "paint", [Color(.62, .44, .72), Color(.98, .52, .56), Color(1.35, .72, .44), Color(1.6, 1.05, .56), Color(1.7, 1.3, .74)][i], Vector3.ZERO, .002, "glow")
	k.cyl(2.2, .1, Vector3(5.4, 4.2, -16.6), "paint", Color(1.95, 1.4, .72), Vector3(90, 0, 0), -1, 40, "glow")
	for layer in 2:
		for i in 22:
			var h := 2.0 + 3.0 * absf(sin(i * 1.9 + layer * 2.0)) - layer * .8
			var z := -14.0 + layer * 4.0
			var x := -24.0 + i * 2.3 + layer * 1.1
			var c := Color(.86, .54, .64) if layer == 0 else Color(.60, .40, .54)
			k.box(Vector3(2.1, h, 1.0), Vector3(x, h / 2 - 1.0, z), "brick_dark" if (i + layer) % 2 else "block", c * (1.9 if (i + layer) % 2 else 1.1), Vector3.ZERO, .02, "flat")
			for w in 5:
				if (i * 5 + w * 3 + layer) % 4 != 0:
					k.box(Vector3(.26, .30, .02), Vector3(x - .5 + (w % 3) * .5, h - 1.7 - (w / 3) * .62, z + .52), "paint", Color(1.8, 1.3, .6), Vector3.ZERO, .002, "glow")
	# parapet, coping, the sign's back
	k.box(Vector3(W * 2, .85, .36), Vector3(0, .42, -4.5), "brick", Color(1.05, .92, .95), Vector3.ZERO, .02)
	k.box(Vector3(W * 2, .14, .52), Vector3(0, .90, -4.5), "concrete", Color(1.1, 1.0, .98))
	water_tower(k, Vector3(6.9, 0, -4.9))
	for q in [[-7.6, 2], [-4.7, 1]]:
		hvac(k, Vector3(q[0], 0, -3.95), q[1])
	k.box(Vector3(2.2, 2.5, 1.0), Vector3(1.0, 1.25, -4.35), "stucco", Color(1.1, .92, .88))   # stairhouse
	k.box(Vector3(2.4, .12, 1.2), Vector3(1.0, 2.55, -4.3), "corrugated", Color(.92, .72, .70))
	P.door(k, Vector3(1.0, .02, -3.84), Vector2(.98, 2.1), Color(.62, .24, .20), false, false, Color(.45, .40, .42))
	k.ball(.08, Vector3(1.0, 2.36, -3.74), "paint", Color(1.9, 1.4, .7), Vector3.ONE, "glow", 8)
	sign_(k, parent, "RENT IS DUE", Vector3(-2.4, 2.30, -4.55), Vector2(3.3, .82), Color(.20, .17, .22), Color(1.0, .42, .28), Color(.55, .20, .18), 0, true)
	for s in [-1, 1]:
		k.box(Vector3(.10, 2.1, .10), Vector3(-2.4 + s * 1.3, 1.0, -4.68), "steel", Color(.6, .5, .5))
	for x in [9.6, -10.4]:
		k.tube([Vector3(x, 0, -4.2), Vector3(x, 3.6, -4.2)], .03, "steel", Color(.7, .6, .6), 6)
		for i in 4:
			k.box(Vector3(1.2 - i * .22, .03, .03), Vector3(x, 3.4 - i * .32, -4.2), "steel", Color(.7, .6, .6), Vector3(0, 20, 0), .004)
	for x in [4.0, 9.4]:
		k.lathe([Vector2(.10, 0), Vector2(.10, .60), Vector2(.17, .62), Vector2(.17, .80), Vector2(.001, .86)], Vector3(x, 0, -4.05), "steel", Color(.85, .74, .72), Vector3.ZERO, 12)
	k.tube([Vector3(-11.5, 2.3, -4.1), Vector3(-7.0, 2.15, -4.1)], .008, "paint", P.INKY, 4, "flat")
	P.crate(k, Vector3(10.6, 0, -3.8), Vector3(.8, .5, .5), 12)

static func water_tower(k: SetKit, p: Vector3) -> void:
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			k.tube([p + Vector3(sx * .95, 0, sz * .7), p + Vector3(sx * .72, 1.9, sz * .55)], .06, "steel", Color(.52, .42, .44), 7)
	k.tube([p + Vector3(-.95, .2, .7), p + Vector3(.72, 1.8, .55)], .025, "steel", Color(.52, .42, .44), 5)
	k.tube([p + Vector3(.95, .2, .7), p + Vector3(-.72, 1.8, .55)], .025, "steel", Color(.52, .42, .44), 5)
	k.cyl(1.15, .12, p + Vector3(0, 1.95, 0), "planks", Color(.9, .75, .7), Vector3.ZERO, -1, 20)
	k.cyl(1.05, 1.75, p + Vector3(0, 2.88, 0), "planks", Color(1.35, 1.0, .85), Vector3.ZERO, .98, 22)
	for y in [2.25, 2.85, 3.45]:
		k.lathe([Vector2(1.06, -.03), Vector2(1.09, 0), Vector2(1.06, .03)], p + Vector3(0, y, 0), "steel", Color(.5, .42, .45), Vector3.ZERO, 22)
	k.lathe([Vector2(1.18, 3.74), Vector2(.02, 4.55)], p, "corrugated", Color(.80, .52, .50), Vector3.ZERO, 22)

static func hvac(k: SetKit, p: Vector3, fans := 2) -> void:
	var w := 1.1 * fans
	k.box(Vector3(w, 1.05, 1.0), p + Vector3(0, .62, 0), "paint", Color(1.0, .92, .90))
	k.box(Vector3(w + .1, .10, 1.1), p + Vector3(0, .06, 0), "steel", Color(.5, .45, .48))
	for i in 7:
		k.box(Vector3(w - .24, .04, .03), p + Vector3(0, .30 + i * .11, .51), "paint", P.INKY, Vector3(20, 0, 0), .004)
	for i in fans:
		var x := (i - (fans - 1) / 2.0) * 1.05
		k.lathe([Vector2(.40, 1.14), Vector2(.42, 1.30), Vector2(.36, 1.30), Vector2(.36, 1.18), Vector2(.001, 1.18)], p + Vector3(x, 0, 0), "steel", Color(.8, .74, .74), Vector3.ZERO, 18)
		for j in 2:
			k.box(Vector3(.72, .02, .10), p + Vector3(x, 1.26, 0), "steel", Color(.5, .45, .48), Vector3(0, j * 90 + 20, 0), .003)
	k.tube([p + Vector3(w / 2, .3, .2), p + Vector3(w / 2 + .4, .3, .2), p + Vector3(w / 2 + .4, .03, .2)], .05, "steel", Color(.8, .6, .55), 7)

## Brittany's garage: door rolled up, the food truck, tool wall, string lights.
static func garage(k: SetKit, parent: Node) -> void:
	k.floor_(Vector2(W * 2, 14.2), Vector3(0, 0, 1.9), "concrete", Color(.92, .88, .90))
	for q in [[4.0, -1.6, 1.5, .8, 3], [-3.6, 1.6, 1.0, .5, 8]]:
		k.blot(q[2], q[3], Vector3(q[0], .004, q[1]), Color(.52, .48, .54), "concrete", q[4], .3)
	k.box(Vector3(W * 2, 7, .5), Vector3(0, 3.5, BACK - .5), "siding", Color(1.05, .92, .84), Vector3.ZERO, .02)
	k.box(Vector3(W * 2, .5, .16), Vector3(0, .25, BACK - .2), "concrete", Color(.95, .9, .9))
	k.box(Vector3(W * 2, .22, .30), Vector3(0, 4.35, BACK - .15), "planks", Color(1.1, .95, .85))
	# the open door: night outside, the neighbour's window
	k.box(Vector3(4.7, 3.1, .08), Vector3(-3.0, 1.55, BACK - .22), "night", Color(1.3, 1.2, 1.4), Vector3.ZERO, .01, "glow")
	k.box(Vector3(4.6, .9, .06), Vector3(-3.0, .45, BACK - .17), "grass", Color(.55, .60, .75), Vector3.ZERO, .01, "flat")
	k.box(Vector3(1.7, 1.5, .06), Vector3(-1.8, 1.2, BACK - .15), "siding", Color(.55, .52, .72), Vector3.ZERO, .01, "flat")
	k.cut(PackedVector2Array([Vector2(-1.05, 0), Vector2(1.05, 0), Vector2(0, .75)]), .05, Vector3(-1.8, 1.95, BACK - .14), "paint", Color(.32, .26, .40), Vector3.ZERO, "flat")
	k.box(Vector3(.42, .46, .03), Vector3(-1.8, 1.25, BACK - .11), "paint", Color(1.8, 1.35, .7), Vector3.ZERO, .004, "glow")
	for s in [-1, 1]:
		k.box(Vector3(.22, 3.3, .26), Vector3(-3.0 + s * 2.45, 1.65, BACK - .12), "paint", P.CREAM)
	k.box(Vector3(5.1, .26, .30), Vector3(-3.0, 3.30, BACK - .12), "paint", P.CREAM)
	for i in 3:
		k.box(Vector3(4.6, .30, .10), Vector3(-3.0, 3.02 - i * .06, BACK - .05 + i * .10), "corrugated", Color(1.05, 1.05, 1.05), Vector3(0, 0, 0), .01)
	# tool wall and bench
	k.box(Vector3(3.6, 1.7, .06), Vector3(-9.0, 2.15, BACK - .20), "planks", Color(1.25, 1.1, .95))
	for i in 9:
		var x := -10.5 + i * .38
		match i % 3:
			0:
				k.box(Vector3(.05, .62, .04), Vector3(x, 2.15, BACK - .14), "wood", Color(1.2, 1.0, .8), Vector3.ZERO, .006)
				k.box(Vector3(.22, .12, .06), Vector3(x, 2.48, BACK - .13), "steel", Color(.8, .8, .85), Vector3.ZERO, .012)
			1:
				k.box(Vector3(.05, .52, .03), Vector3(x, 2.12, BACK - .14), "steel", Color(1.1, 1.1, 1.15), Vector3(0, 0, 8), .006)
				k.lathe([Vector2(.08, -.02), Vector2(.08, .02), Vector2(.04, .02), Vector2(.04, -.02)], Vector3(x - .04, 2.42, BACK - .14), "steel", Color(1.1, 1.1, 1.15), Vector3(90, 0, 0), 10)
			_:
				k.cut(PackedVector2Array([Vector2(-.05, 0), Vector2(.05, 0), Vector2(.10, .55), Vector2(-.04, .55)]), .02, Vector3(x, 1.86, BACK - .14), "steel", Color(1.0, 1.0, 1.05))
	k.box(Vector3(3.6, .10, .80), Vector3(-9.0, .95, -4.75), "planks", Color(1.2, 1.05, .9))
	for s in [-1, 0, 1]:
		k.box(Vector3(.12, .92, .70), Vector3(-9.0 + s * 1.65, .46, -4.75), "planks", Color(.95, .82, .72))
	P.carton(k, Vector3(-10.0, 1.0, -4.75), Vector3(.52, .38, .40), 8)
	k.box(Vector3(.62, .30, .34), Vector3(-8.2, 1.16, -4.70), "paint", P.RED)
	k.box(Vector3(.30, .05, .05), Vector3(-8.2, 1.35, -4.70), "steel", Color(.8, .8, .85))
	# boxes and tyres, the fridge nobody opens
	for i in 3:
		k.lathe([Vector2(.17, 0), Vector2(.33, .02), Vector2(.36, .10), Vector2(.33, .20), Vector2(.17, .22), Vector2(.17, 0)], Vector3(-6.3, i * .22, -4.45), "leather", Color(.30, .28, .32), Vector3.ZERO, 18)
	for q in [[.6, 0, .72, .5], [.75, .5, .56, .40], [1.35, 0, .50, .42]]:
		P.carton(k, Vector3(q[0], q[1], -4.6), Vector3(q[2], q[3], .5), 7 * q[2] * 10 - 40)
	sign_(k, parent, "BAD IDEAS WELCOME", Vector3(-9.0, 3.45, BACK - .16), Vector2(3.0, .42), Color(.26, .48, .50), P.CREAM, P.MUSTARD)
	P.poster(k, Vector3(.7, 2.35, BACK - .20), Vector2(.62, .86), P.MUSTARD, P.INKY, -4, 1)
	P.poster(k, Vector3(9.6, 2.30, BACK - .20), Vector2(.62, .86), P.CREAM, P.RED, 5, 0)
	var truck := Look.model(parent, "res://models/props/wrr/food_truck.glb", Vector3(5.0, 0, -4.1), 0, 1.0, {}, 1.6)
	var truck_name := Look.label(truck, "BRITT'S BITES", (truck.find_child("sign_spot", true, false) as Node3D).position, 52, Color.WHITE)
	truck_name.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	P.trash_can(k, Vector3(9.0, 0, -3.9))
	P.cone_(k, Vector3(8.0, 0, -3.0))
	P.bulbs(k, -9.4, 9.4, 4.15, -4.0, 30, .24)
