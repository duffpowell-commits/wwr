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
	# A rumple where Duff got up.
	s.form(Vector3(x + .22, .62, 1.7), Vector3(.24, .035, .12), quilt.lightened(.06), Vector3(0, .4, 0))
	return s
