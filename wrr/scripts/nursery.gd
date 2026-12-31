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


## The first fund photo uses the same bouncer in its more upright position.
## The low seat and back pad support the baby; the old recline is kept for
## other uses. This is a held pose on the existing baby skeleton.
static func photo_bouncer(parent: Node3D, at: Vector3) -> Node3D:
	var seat := Node3D.new()
	seat.name = "Bouncer"
	seat.position = at
	parent.add_child(seat)
	var baby := Look.octavia_model(seat, "baby", Vector3.ZERO)
	var skeleton := baby.find_child("Skeleton3D", true, false) as Skeleton3D if baby else null
	if skeleton == null:
		seat.free()
		return bouncer(parent, at)
	var moves := Look.OctaviaMoves.on(baby)
	if moves:
		moves.player.stop()
		baby.remove_child(moves)
		moves.queue_free()
	skeleton.reset_bone_poses()
	var body := baby.get_child(0) as Node3D
	body.rotation = Vector3(deg_to_rad(-12.0), 0, 0)
	_aim_photo(skeleton, "LeftUpLeg", "LeftLeg", Vector3(.49, -.17, 1))
	_aim_photo(skeleton, "RightUpLeg", "RightLeg", Vector3(-.43, -.20, 1))
	_aim_photo(skeleton, "LeftLeg", "LeftFoot", Vector3(.19, -.51, 1))
	_aim_photo(skeleton, "RightLeg", "RightFoot", Vector3(-.21, -.57, 1))
	_aim_photo(skeleton, "LeftArm", "LeftForeArm", Vector3(.30, -1, .14))
	_aim_photo(skeleton, "RightArm", "RightForeArm", Vector3(-.31, -1, .12))
	_aim_photo(skeleton, "LeftForeArm", "LeftHand", Vector3(-.26, -.72, .62))
	_aim_photo(skeleton, "RightForeArm", "RightHand", Vector3(.28, -.78, .51))
	_aim_photo(skeleton, "Neck", "Head", Vector3(0, 1, .18))
	var pelvis := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Hips")).origin
	baby.global_position += seat.to_global(Vector3(0, .307, .018)) - pelvis

	var k := SetKit.new()
	var teal := Color(.46, .86, .90)
	k.box(Vector3(.60, BOUNCER_BASE, .62), Vector3(0, BOUNCER_BASE / 2, 0), "cloth", teal, Vector3.ZERO, .04)
	k.box(Vector3(.39, .09, .25), Vector3(0, .165, -.01), "cloth", teal * .9, Vector3.ZERO, .03)
	k.box(Vector3(.43, .067, .174), Vector3(0, .2005, .017), "cloth", teal * 1.1, Vector3.ZERO, .03)
	k.box(Vector3(.46, .25, .05), Vector3(0, .382, -.109), "cloth", teal * 1.1, Vector3(-8, 0, 0), .022)
	k.box(Vector3(.32, .31, .052), Vector3(0, .275, -.157), "cloth", teal * .9, Vector3.ZERO, .02)
	k.done(seat, 1.8)
	return seat


## Aim a limb in the baby rig's rest-space axes while keeping its bone length,
## local translation, weights and the original mesh intact.
static func _aim_photo(skeleton: Skeleton3D, bone_name: String, next_name: String, direction: Vector3) -> void:
	var current := skeleton.find_bone(bone_name)
	var child := skeleton.find_bone(next_name)
	var before := skeleton.get_bone_global_pose(current)
	var axis := (skeleton.get_bone_global_pose(child).origin - before.origin).normalized()
	var aim := Basis(Quaternion(axis, direction.normalized()))
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(current)).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(current, (parent.inverse() * aim * before.basis.orthonormalized()).get_rotation_quaternion())
