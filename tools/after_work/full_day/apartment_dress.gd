extends RefCounted
## WRR art lane: the apartment's couch and preview bed, rebuilt as richer visual meshes. Applied once after the
## staged apartment_preview builds its room (prepare_full_day.sh patches one line into the disposable copy).
## Visual mesh only (lead-approved Dec 1): each node keeps its name, transform, material and collider; the new mesh
## stays inside the old bounds and is still one vertex-coloured surface, so the draw count does not change.
## Same free Sculpture convention as the approved apartment (porch_art.gd), no new interactables or lights.
const Art = preload("res://porch_art.gd")

static func apply(room: Node3D) -> void:
	_swap(room, "Couch", couch())
	_swap(room, "PreviewBed", bed())
	# WRR-ART-002 (Duff's phone check, Dec 2): cabinetry, crib and lamp to the same hand-built level. Same rules.
	_swap(room, "Kitchenette", kitchenette())
	_swap(room, "Crib", crib())
	_swap(room, "FloorLamp", floor_lamp())

static func _swap(room: Node3D, id: String, s) -> void:
	var node := room.get_node_or_null(id) as MeshInstance3D
	if node == null: return
	var tmp := Node3D.new()
	var built: MeshInstance3D = s.finish(tmp, id)
	node.mesh = built.mesh
	tmp.free()

## Couch (zone_apartment.gd: centre x -1.0, z -2.65, 2.3 x 1.03 x 0.86). Same blue base the room tints olive.
static func couch():
	var s = Art.Sculpture.new()
	var cx := -1.0; var cz := -2.65
	var fabric := Color("#4f6a78"); var deep := fabric.darkened(.22); var seam := fabric.darkened(.38)
	s.box(Vector3(cx, .05, cz), Vector3(2.2, .1, .78), Color("#2a2024")) # feet shadow line
	for dx in [-1.0, 1.0]:
		for dz in [-.3, .3]: s.box(Vector3(cx + dx, .05, cz + dz), Vector3(.07, .1, .07), Color("#3a2a20")) # legs
	s.box(Vector3(cx, .27, cz), Vector3(2.28, .28, .84), deep) # base
	s.box(Vector3(cx, .2, cz + .425), Vector3(2.1, .1, .01), seam) # skirt seam
	s.box(Vector3(cx, .72, cz - .34), Vector3(2.28, .6, .2), fabric.darkened(.12)) # back frame
	# Two seat cushions with front piping and a sag in the middle.
	for dx in [-.52, .52]:
		s.box(Vector3(cx + dx, .48, cz + .07), Vector3(1.02, .16, .62), fabric)
		s.form(Vector3(cx + dx, .555, cz + .07), Vector3(.48, .035, .28), fabric.lightened(.06))
		s.box(Vector3(cx + dx, .48, cz + .385), Vector3(1.0, .03, .02), seam) # piping
		s.box(Vector3(cx + dx, .41, cz + .385), Vector3(1.0, .015, .02), seam)
	# Two leaning back cushions with button tufts.
	for dx in [-.52, .52]:
		s.form(Vector3(cx + dx, .78, cz - .2), Vector3(.5, .24, .1), fabric.lightened(.03), Vector3(-.18, 0, 0))
		for bx in [-.22, 0.0, .22]:
			s.form(Vector3(cx + dx + bx, .8, cz - .1), Vector3(.022, .022, .012), seam)
	# Rolled arms.
	for dx in [-1.07, 1.07]:
		s.box(Vector3(cx + dx, .45, cz), Vector3(.14, .42, .82), fabric.darkened(.05))
		s.form(Vector3(cx + dx, .67, cz), Vector3(.085, .07, .42), fabric.darkened(.02))
	s.form(Vector3(cx - .78, .74, cz - .16), Vector3(.22, .2, .08), Color("#d9b04a"), Vector3(.2, 0, .3)) # pillow
	return s

## Preview bed (apartment_preview.gd: centre x -3.0, z 1.72; 1.25 wide, z 0.92..2.48, up to 1.1 high).
static func bed():
	var s = Art.Sculpture.new()
	var x := -3.0; var wood := Color("#594432"); var wood_dark := Color("#3e2f23")
	var sheet := Color("#e6dccb"); var quilt := Color("#8e4834"); var olive := Color("#6b6a3a"); var cream := Color("#d9c7a2")
	# Frame: legs, side rails, footboard.
	for dx in [-.58, .58]:
		for z in [1.0, 2.42]: s.box(Vector3(x + dx, .08, z), Vector3(.08, .16, .08), wood_dark)
		s.box(Vector3(x + dx, .24, 1.72), Vector3(.06, .2, 1.5), wood)
	s.box(Vector3(x, .3, 2.44), Vector3(1.24, .42, .06), wood)
	s.box(Vector3(x, .52, 2.44), Vector3(1.25, .04, .08), wood_dark)
	# Headboard: rails and five slats.
	s.box(Vector3(x, 1.06, .96), Vector3(1.25, .07, .08), wood_dark)
	s.box(Vector3(x, .45, .96), Vector3(1.25, .1, .08), wood)
	for dx in [-.6, .6]: s.box(Vector3(x + dx, .7, .96), Vector3(.07, .8, .08), wood_dark)
	for i in 5: s.box(Vector3(x - .4 + i * .2, .77, .965), Vector3(.1, .52, .04), wood)
	# Mattress and sheet.
	s.box(Vector3(x, .42, 1.72), Vector3(1.14, .2, 1.44), cream)
	s.box(Vector3(x, .53, 1.4), Vector3(1.15, .03, .76), sheet)
	# Two pillows.
	for dx in [-.28, .28]: s.form(Vector3(x + dx, .6, 1.17), Vector3(.25, .07, .14), sheet.lightened(.05))
	# Quilt over the lower two thirds, hanging over the sides, sheet turned down over its top edge.
	s.box(Vector3(x, .58, 1.98), Vector3(1.18, .06, .98), quilt)
	for dx in [-.6, .6]: s.box(Vector3(x + dx, .45, 1.98), Vector3(.02, .26, .98), quilt.darkened(.12))
	s.box(Vector3(x, .615, 1.5), Vector3(1.19, .03, .14), sheet)
	# Plaid: olive bands and cream pinstripes.
	for z in [1.72, 2.06, 2.38]: s.box(Vector3(x, .613, z), Vector3(1.18, .004, .09), olive)
	for dx in [-.38, 0.0, .38]: s.box(Vector3(x + dx, .614, 1.98), Vector3(.06, .004, .96), olive)
	for dx in [-.19, .19]: s.box(Vector3(x + dx, .615, 1.98), Vector3(.012, .004, .96), cream)
	# Clamp reading light on the left headboard post (WRR-ART-002): clamp, arm, cone shade, warm bulb.
	s.box(Vector3(x - .6, 1.0, .96), Vector3(.1, .06, .12), Color("#2a2428"))
	s.box(Vector3(x - .56, 1.14, 1.0), Vector3(.025, .26, .025), Color("#2a2428"), Vector3(.35, 0, 0))
	s.form(Vector3(x - .54, 1.26, 1.1), Vector3(.08, .06, .08), Color("#3c5148"), Vector3(.9, 0, 0), 10)
	s.form(Vector3(x - .54, 1.23, 1.14), Vector3(.035, .035, .035), Color("#ffe3a6"), Vector3.ZERO, 8)
	# A rumple where Duff got up.
	s.form(Vector3(x + .22, .62, 1.7), Vector3(.24, .035, .12), quilt.lightened(.06), Vector3(0, .4, 0))
	return s


## Kitchenette (zone_apartment.gd: kx 3.87; base run z -2.35..0.05, front face x 3.56; counter top y .96; upper run
## y 1.55..2.15; fridge x 3.46..4.18, z -3.13..-2.43, 1.8 high). Same olive the room tint multiplies. Lived-in: painted
## doors with worn edges, a real cooktop and oven door, tiled backsplash, under-cabinet light, a split fridge.
static func kitchenette():
	var s = Art.Sculpture.new()
	var kx := 3.87; var fx := kx - .31 # base cabinet front face
	var paint := Color("#5e6e5a"); var paint_up := Color("#6a7a64"); var edge := paint.darkened(.35); var worn := Color("#8a7a62")
	var brass := Color("#b08d4a"); var counter := Color("#d8d2c6"); var steel := Color("#9aa4aa"); var black := Color("#202024")
	s.box(Vector3(kx + .03, .5, -1.15), Vector3(.56, .8, 2.4), paint) # carcass
	s.box(Vector3(fx + .06, .05, -1.15), Vector3(.06, .1, 2.38), Color("#2a2424")) # recessed toe kick
	# Base doors: four along the run, the second is the oven. Each door: panel, inset, gap, knob, worn corner.
	var doors := [-2.05, -1.47, -.89, -.31]
	for i in 4:
		var z: float = doors[i]
		if i == 1:
			s.box(Vector3(fx - .01, .48, z), Vector3(.03, .6, .54), black) # oven door
			s.box(Vector3(fx - .02, .46, z), Vector3(.01, .32, .4), Color("#3b3530")) # window
			s.box(Vector3(fx - .05, .74, z), Vector3(.025, .025, .44), steel) # bar handle
			for dz in [-.2, .2]: s.box(Vector3(fx - .035, .74, z + dz), Vector3(.03, .025, .025), steel)
			s.box(Vector3(fx - .06, .62, z + .1), Vector3(.008, .22, .16), Color("#d9c7a2")) # tea towel over it
			s.box(Vector3(fx - .062, .58, z + .1), Vector3(.004, .02, .16), Color("#8e4834"))
			continue
		s.box(Vector3(fx - .005, .42, z), Vector3(.02, .64, .54), paint.lightened(.04))
		s.box(Vector3(fx - .012, .42, z), Vector3(.008, .46, .38), paint.darkened(.08)) # inset panel
		s.box(Vector3(fx - .03, .62, z + (.2 if i % 2 == 0 else -.2)), Vector3(.03, .03, .03), brass) # knob
		s.box(Vector3(fx - .013, .7, z + (.24 if i % 2 == 0 else -.24)), Vector3(.006, .06, .05), worn) # rubbed paint
		s.box(Vector3(fx - .004, .42, z + .285), Vector3(.012, .64, .012), edge) # door gap
	# Drawer row under the counter top.
	for i in 4:
		var z: float = doors[i]
		s.box(Vector3(fx - .005, .82, z), Vector3(.02, .13, .54), paint.lightened(.02) if i != 1 else black)
		s.box(Vector3(fx - .03, .82, z), Vector3(.025, .02, .14), brass if i != 1 else steel)
		s.box(Vector3(fx - .004, .75, z), Vector3(.012, .01, .56), edge)
	# Counter: laminate top with a darker front band, sink, cooktop.
	s.box(Vector3(kx - .02, .93, -1.15), Vector3(.68, .06, 2.44), counter)
	s.box(Vector3(kx - .36, .93, -1.15), Vector3(.012, .06, 2.44), counter.darkened(.25))
	s.box(Vector3(kx, .962, -1.6), Vector3(.42, .01, .52), steel) # sink rim
	s.box(Vector3(kx, .965, -1.6), Vector3(.34, .01, .44), Color("#5c6468")) # basin shadow
	s.box(Vector3(kx + .22, 1.1, -1.6), Vector3(.03, .28, .03), steel) # faucet
	s.box(Vector3(kx + .1, 1.23, -1.6), Vector3(.26, .025, .025), steel)
	s.box(Vector3(kx, .965, -.47), Vector3(.5, .012, .62), Color("#2a2a2e")) # cooktop
	for dz in [-.62, -.32]:
		s.band(Vector3(kx - .05, .975, dz), .09, black, Vector3.ZERO, .015)
		s.box(Vector3(kx - .05, .98, dz), Vector3(.2, .008, .015), Color("#3c3c40"))
		s.box(Vector3(kx - .05, .98, dz), Vector3(.015, .008, .2), Color("#3c3c40"))
	s.form(Vector3(kx + .05, 1.04, -.62), Vector3(.1, .07, .1), Color("#7a7a7e"), Vector3.ZERO, 12) # dented kettle
	s.box(Vector3(kx - .05, 1.07, -.62), Vector3(.012, .03, .1), Color("#2a2428"))
	# Tiled backsplash with grout lines between counter and uppers.
	s.box(Vector3(kx + .3, 1.22, -1.15), Vector3(.02, .5, 2.4), Color("#e2dccd"))
	for y in [1.08, 1.2, 1.32, 1.44]: s.box(Vector3(kx + .288, y, -1.15), Vector3(.006, .008, 2.4), Color("#a89f8c"))
	for i in 16: s.box(Vector3(kx + .288, 1.26, -2.3 + i * .153), Vector3(.006, .38, .008), Color("#a89f8c"))
	# Upper cabinets: four doors with panels and bottom-corner knobs, crown, an under-cabinet light strip.
	s.box(Vector3(kx + .12, 1.85, -1.15), Vector3(.38, .6, 2.4), paint_up)
	for i in 4:
		var z: float = doors[i]
		s.box(Vector3(kx - .075, 1.85, z), Vector3(.02, .54, .54), paint_up.lightened(.04))
		s.box(Vector3(kx - .082, 1.85, z), Vector3(.008, .38, .38), paint_up.darkened(.08))
		s.box(Vector3(kx - .1, 1.64, z + (.2 if i % 2 == 0 else -.2)), Vector3(.03, .03, .03), brass)
		s.box(Vector3(kx - .074, 1.85, z + .285), Vector3(.012, .54, .012), edge)
	s.box(Vector3(kx + .1, 2.17, -1.15), Vector3(.44, .05, 2.44), paint_up.darkened(.15)) # crown
	s.box(Vector3(kx - .02, 1.545, -1.15), Vector3(.12, .02, 2.3), Color("#fff0c8")) # under-cabinet light
	# Fridge: freezer split, gasket, two handles, magnets and a cereal box on top. Old fridge handle kept in place.
	var ff := kx - .05 - .36
	s.box(Vector3(kx - .05, .9, -2.78), Vector3(.72, 1.8, .7), Color("#e8e6e0"))
	s.box(Vector3(ff - .005, 1.2, -2.78), Vector3(.012, .015, .66), Color("#b8b4aa")) # freezer split
	for dz in [-.34, .34]: s.box(Vector3(ff - .004, .9, -2.78 + dz), Vector3(.01, 1.76, .012), Color("#c8c4ba"))
	s.box(Vector3(ff - .04, .9, -2.6), Vector3(.03, .5, .035), Color("#8a8a8a"))
	s.box(Vector3(ff - .04, 1.45, -2.6), Vector3(.03, .22, .035), Color("#8a8a8a"))
	s.box(Vector3(ff + .02, .04, -2.78), Vector3(.03, .06, .66), Color("#3a3a3a")) # grille
	s.box(Vector3(kx - .1, 1.92, -2.9), Vector3(.12, .24, .18), Color("#c8483c")) # cereal box
	s.box(Vector3(kx - .161, 1.95, -2.9), Vector3(.004, .08, .1), Color("#f2c14e"))
	return s

## Crib (zone_apartment.gd CRIB 1.6,0,-2.72; 1.25 x .9 x .7 plus the mobile). Turned corner posts with finials, rounded
## rails, slats, a printed sheet, a stitched blanket, a teddy with ears, and the mobile on strings.
static func crib():
	var s = Art.Sculpture.new()
	var c := Vector3(1.6, 0, -2.72); var wood := Color("#e9dcc6"); var grain := wood.darkened(.12); var worn := wood.darkened(.22)
	for dx in [-.6, .6]:
		for dz in [-.31, .31]:
			s.box(c + Vector3(dx, .46, dz), Vector3(.06, .92, .06), wood) # corner posts
			s.form(c + Vector3(dx, .95, dz), Vector3(.045, .04, .045), grain, Vector3.ZERO, 10) # finials
			s.form(c + Vector3(dx, .02, dz), Vector3(.04, .02, .04), worn, Vector3.ZERO, 8) # feet
		s.box(c + Vector3(dx, .62, 0), Vector3(.035, .5, .58), wood) # end panels
		s.box(c + Vector3(dx, .87, 0), Vector3(.045, .05, .62), grain) # end caps
		for i in 3: s.box(c + Vector3(dx + (-.02 if dx < 0 else .02), .62, -.18 + i * .18), Vector3(.008, .4, .012), grain) # end grooves
	for dz in [-.31, .31]:
		s.form(c + Vector3(0, .87, dz), Vector3(.6, .028, .028), wood, Vector3.ZERO, 10) # rounded top rail
		s.box(c + Vector3(0, .37, dz), Vector3(1.18, .04, .035), wood) # bottom rail
		for i in 11: s.box(c + Vector3(-.52 + i * .104, .62, dz), Vector3(.026, .46, .026), wood) # slats
		s.box(c + Vector3(-.2, .87, dz + (.016 if dz > 0 else -.016)), Vector3(.18, .02, .006), worn) # teething wear
	s.box(c + Vector3(0, .3, 0), Vector3(1.2, .06, .62), worn) # mattress base
	s.box(c + Vector3(0, .37, 0), Vector3(1.16, .09, .58), Color("#f6f1e6")) # mattress
	for i in 5: # sheet print
		for j in 3: s.form(c + Vector3(-.45 + i * .22, .418, -.18 + j * .18), Vector3(.025, .004, .025), Color("#9ab4e8"), Vector3.ZERO, 6)
	s.box(c + Vector3(.12, .43, .05), Vector3(.52, .035, .42), Color("#a9c7d8")) # blanket
	s.box(c + Vector3(.12, .448, -.14), Vector3(.52, .012, .05), Color("#f6f1e6")) # folded edge
	for dz in [-.19, .23]: s.box(c + Vector3(.12, .449, dz), Vector3(.5, .004, .008), Color("#7f9fb4")) # stitching
	s.form(c + Vector3(-.4, .45, -.05), Vector3(.13, .08, .1), Color("#c79a6a")) # teddy
	s.form(c + Vector3(-.4, .56, -.05), Vector3(.08, .075, .07), Color("#c79a6a"))
	for dx in [-.05, .05]: s.form(c + Vector3(-.4 + dx, .63, -.05), Vector3(.03, .03, .02), Color("#a77a4a"), Vector3.ZERO, 8)
	s.form(c + Vector3(-.4, .55, .015), Vector3(.03, .022, .012), Color("#e9d3b0"), Vector3.ZERO, 8) # muzzle
	# Mobile: arm, hanger, strings, four shapes.
	s.box(c + Vector3(.55, 1.12, 0), Vector3(.03, .52, .03), Color("#d8d2c6"))
	s.box(c + Vector3(.35, 1.37, 0), Vector3(.42, .03, .03), Color("#d8d2c6"))
	s.band(c + Vector3(.15, 1.33, 0), .16, Color("#d8d2c6"), Vector3.ZERO, .01)
	var shapes := [Color("#f2c14e"), Color("#7cc4b4"), Color("#e8869a"), Color("#9ab4e8")]
	for i in 4:
		var a := i * TAU / 4; var at := c + Vector3(.15 + cos(a) * .16, 1.2, sin(a) * .16)
		s.box(at + Vector3(0, .07, 0), Vector3(.004, .12, .004), Color("#d8d2c6"))
		s.form(at, Vector3(.05, .05, .05), shapes[i], Vector3.ZERO, 8)
	return s

## Floor lamp (zone_apartment.gd: x -2.75, z -2.85; base to shade top 1.71). Weighted base, pole with a knuckle and a
## pull chain, drum shade with rims and a seam. The LampLight itself is unchanged.
static func floor_lamp():
	var s = Art.Sculpture.new()
	var x := -2.75; var z := -2.85; var iron := Color("#2a2428")
	s.form(Vector3(x, .02, z), Vector3(.18, .02, .18), iron, Vector3.ZERO, 16)
	s.form(Vector3(x, .05, z), Vector3(.08, .03, .08), iron.lightened(.08), Vector3.ZERO, 12)
	s.box(Vector3(x, .8, z), Vector3(.03, 1.5, .03), iron)
	s.form(Vector3(x, .9, z), Vector3(.035, .035, .035), Color("#8a6a3a"), Vector3.ZERO, 8) # knuckle
	s.form(Vector3(x, 1.5, z), Vector3(.04, .04, .04), Color("#8a6a3a"), Vector3.ZERO, 8) # socket
	s.form(Vector3(x, 1.62, z), Vector3(.24, .18, .24), Color("#f3d9a6"), Vector3.ZERO, 14) # shade
	s.band(Vector3(x, 1.69, z), .1, Color("#9a7a4a"), Vector3.ZERO, .01)
	s.band(Vector3(x, 1.56, z), .118, Color("#9a7a4a"), Vector3.ZERO, .01)
	s.box(Vector3(x + .05, 1.47, z + .06), Vector3(.006, .14, .006), Color("#b08d4a")) # pull chain
	s.form(Vector3(x + .05, 1.39, z + .06), Vector3(.014, .02, .014), Color("#b08d4a"), Vector3.ZERO, 6)
	return s
