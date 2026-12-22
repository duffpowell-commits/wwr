extends RefCounted
## Baby Octavia's furniture, built where she actually lies: the crib at home and the $100 milestone
## bouncer. Kept apart from the scenes (no autoloads) so the tests can build and measure the real thing.

const WOOD := Color(.50, .35, .22)  ## the apartment's warm wood (Rooms.apartment)
const CRIB_MATTRESS := Vector3(1.1, .1, .6)  ## mattress size; its centre sits at CRIB_MATTRESS_Y in the crib
const CRIB_MATTRESS_Y := .53

## The crib (rails, mattress), with baby Octavia lying face up on the mattress if `with_baby`.
## Her back rests on the mattress top (Codex fix list #2, Dec 20: was .55, 3 cm into the mattress).
static func crib(parent: Node3D, pos: Vector3, with_baby: bool) -> Node3D:
	var c := Node3D.new()
	c.name = "Crib"
	c.position = pos
	parent.add_child(c)
	Look.box(c, Vector3(1.3, .12, .75), Vector3(0, .45, 0), WOOD)
	Look.box(c, CRIB_MATTRESS, Vector3(0, CRIB_MATTRESS_Y, 0), Color(.56, .60, .66), false)
	for x in [-.62, .62]:
		for z in [-.34, .34]:
			Look.box(c, Vector3(.08, 1.0, .08), Vector3(x, .5, z), WOOD)
	for i in 7:
		Look.box(c, Vector3(.04, .45, .04), Vector3(-.5 + i * .166, .8, .34), WOOD, false)
	Look.box(c, Vector3(1.3, .06, .06), Vector3(0, 1.0, .34), WOOD)
	if with_baby:
		var baby := Look.baby(c, Vector3(0, CRIB_MATTRESS_Y + CRIB_MATTRESS.y / 2, 0))
		baby.rotation_degrees.y = 90
	return c

const BOUNCER_RECLINE := 35.0  ## degrees the bouncer's backrest leans back: her head end up, feet toward the camera
const BOUNCER_BASE := .12      ## height of the bouncer's base on the floor (m)
const BOUNCER_BACK := Vector3(.46, .05, .84)  ## backrest slab: wider and longer than the baby (.36 x .72 m)

## Octavia's baby bouncer (Codex fix list #1, Dec 20): a base on the floor and a backrest reclined
## BOUNCER_RECLINE degrees with her lying on it, head at the raised back end and face up toward the
## camera, so her whole back (head included) rests on the slab. A post holds up the raised end.
static func bouncer(parent: Node3D, at: Vector3) -> Node3D:
	var col := Color(.24, .44, .48)
	var b := Node3D.new()
	b.name = "Bouncer"
	b.position = at
	parent.add_child(b)
	Look.box(b, Vector3(.6, BOUNCER_BASE, .62), Vector3(0, BOUNCER_BASE / 2, 0), col)
	var tilt := deg_to_rad(BOUNCER_RECLINE)
	var half := BOUNCER_BACK.z / 2
	var recline := Node3D.new()
	recline.name = "Recline"
	recline.rotation.x = tilt  # positive: the -Z (head) end rises
	# the slab's low front-bottom edge (local y=-thick, z=+half) sits on the base top
	recline.position.y = BOUNCER_BASE + BOUNCER_BACK.y * cos(tilt) + half * sin(tilt)
	b.add_child(recline)
	var slab := Look.box(recline, BOUNCER_BACK, Vector3(0, -BOUNCER_BACK.y / 2, 0), col)
	slab.name = "Backrest"
	Look.baby(recline, Vector3.ZERO)  # lying: head to -Z, face +Y, back on the slab's top (y=0)
	# rear post from the base up to the underside of the raised end
	var top_y := recline.position.y - BOUNCER_BACK.y * cos(tilt) + half * sin(tilt) - .02
	var post_z := -BOUNCER_BACK.y * sin(tilt) - half * cos(tilt) + .06
	Look.box(b, Vector3(.4, top_y - BOUNCER_BASE, .05), Vector3(0, (top_y + BOUNCER_BASE) / 2, post_z), col)
	return b
