class_name StreetSets
## Kenney city-kit dressing for the street fight sets (scenes/street.gd builds the ground, signs,
## lights and the Ninth Round's own pieces; this adds the city around them). Set dressing only:
## every piece stands behind the fight area (Tune.ARENA ends at z -3.4) or past its sides.

## kind: "street_day", "street_night", "alley" or "doorstep" (the set names in Encounters).
static func dress(parent: Node3D, kind: String) -> void:
	match kind:
		"street_day":
			street(parent, false)
		"street_night":
			street(parent, true)
		"alley":
			alley(parent)
		"doorstep":
			doorstep(parent)

## Main street (bus stop fights): a row of shopfronts (their own awnings) behind the sidewalk, street lamps,
## a dumpster at the west end, a stop sign and a traffic light. Each shop gets its own tint over the
## recoloured walls, like the old five painted facades.
const SHOPS := ["building-a", "building-h", "building-d", "building-b", "building-g"]
const SHOP_TINTS := [Color(1, .62, .62), Color(.7, .78, 1), Color(1, .9, .62), Color(.66, .95, .85), Color(.95, .72, .98)]
const SHOP_SCALE := 6.0
const SHOP_FRONT := -5.1   ## just behind the sidewalk (z -5.0 .. -3.4)
const SIDEWALK_TOP := .15

static func street(parent: Node3D, night: bool) -> void:
	var x := -13.5
	for i in SHOPS.size():
		var s := CityKit.size_of("commercial", SHOPS[i], SHOP_SCALE)
		var tint: Color = SHOP_TINTS[i].darkened(.25) if night else SHOP_TINTS[i]
		CityKit.piece(parent, "commercial", SHOPS[i], Vector3(x + s.x / 2, 0, SHOP_FRONT - s.z / 2), 0, SHOP_SCALE, tint)
		x += s.x
	for lx in [-6.0, 3.4]:  # clear of the FIGHT NIGHT sign over the middle shop
		CityKit.piece(parent, "roads", "light-curved", Vector3(lx, SIDEWALK_TOP, -4.3), 0, 6.0)
	CityKit.piece(parent, "roads", "dumpster", Vector3(-8.7, SIDEWALK_TOP, -4.3), 90, 4.9, Color(.55, .85, .6))
	CityKit.piece(parent, "roads", "road-sign-stop", Vector3(-3.6, SIDEWALK_TOP, -4.5), 0, 5.0)
	CityKit.piece(parent, "roads", "traffic-light", Vector3(9.6, SIDEWALK_TOP, -4.2), 0, 6.0)

## Behind The Ninth Round: dumpsters at both ends of the alley, two wall lamps, traffic cones past the east end.
static func alley(parent: Node3D) -> void:
	for dx in [-8.7, 8.7]:
		CityKit.piece(parent, "roads", "dumpster", Vector3(dx, 0, -3.7), 90, 4.9, Color(.5, .8, .55))
	for lx in [-5.5, 3.6]:
		CityKit.piece(parent, "roads", "light-square", Vector3(lx, 0, -4.2), 90, 5.5)
	for i in 4:
		CityKit.piece(parent, "roads", "construction-cone", Vector3(7.7 + (i % 2) * .5, 0, 2.4 + i * .7), i * 30.0, 6.0)

## In front of the apartment building: a low picket fence along the back of the lawn (a gap at the
## steps), trees and planters on the lawn, and two street lamps past the ends of the fight.
static func doorstep(parent: Node3D) -> void:
	var fence_w := CityKit.size_of("suburban", "fence", 3.0).x
	var fx := -11.0 + fence_w / 2
	while fx < 11.0:
		if fx + fence_w / 2 < .55 or fx - fence_w / 2 > 3.45:
			CityKit.piece(parent, "suburban", "fence", Vector3(fx, .06, -3.75), 0, 3.0)
		fx += fence_w
	for tx in [-8.2, -1.2, 6.8]:
		CityKit.piece(parent, "suburban", "tree-large", Vector3(tx, .06, -4.45), 0, 5.0)
	for px in [.3, 3.7]:
		CityKit.piece(parent, "suburban", "planter", Vector3(px, .06, -4.4), 0, 3.5)
	for lx in [-9.0, 9.0]:
		CityKit.piece(parent, "roads", "light-curved", Vector3(lx, 0, -2.2), 0, 6.0)
