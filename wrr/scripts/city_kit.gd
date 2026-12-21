class_name CityKit
## Kenney city-kit pieces (models/street/, CC0: City Kit Commercial 2.1, Suburban 2.0, Roads 2.2)
## dressed into the street fight sets in the WRR look. Every surface becomes a toon material on the
## pack's WRR-recoloured atlas (Textures/colormap_wrr.png, made by tools/recolor_city.py) times an
## optional tint, with the ink outline (skipped in LITE mode, like the primitive props).
## Set dressing only: nothing here is read by FightRules, and no piece may stand in Tune.ARENA
## (test_city_kit_sets checks every set that uses the kit).

const ROOT := "res://models/street/"
const PACKS := {
	"commercial": "kenney_city_commercial",
	"suburban": "kenney_city_suburban",
	"roads": "kenney_city_roads",
}
const GROUP := "city_kit"

static var _atlas := {}
static var _mats := {}

static func path(pack: String, piece_name: String) -> String:
	return ROOT + PACKS[pack] + "/" + piece_name + ".glb"

static func atlas(pack: String) -> Texture2D:
	if not _atlas.has(pack):
		_atlas[pack] = load(ROOT + PACKS[pack] + "/Textures/colormap_wrr.png")
	return _atlas[pack]

## One shared toon material per pack + tint (a set reuses a handful, not one per building).
static func material(pack: String, tint: Color, ink_px: float) -> ShaderMaterial:
	var key := "%s|%s|%s|%s" % [pack, tint.to_html(), ink_px, Look.lite]
	if not _mats.has(key):
		var t := Look.toon(tint, atlas(pack))
		if not Look.lite:
			t.next_pass = Look.ink(ink_px)
		_mats[key] = t
	return _mats[key]

## Place `piece_name` from `pack` with its footprint centred on `pos` (Kenney pivots vary), standing on
## y = pos.y, turned `yaw_deg` (0 = its front faces the fight camera, +Z) and scaled uniformly
## (the kits are about 1 unit a storey's width; 6 puts a shop door at Duff's height and a half).
static func piece(parent: Node, pack: String, piece_name: String, pos: Vector3, yaw_deg := 0.0, scale := 1.0,
		tint := Color.WHITE, ink_px := 2.0) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Kit_%s" % piece_name.replace("-", "_")
	holder.position = pos
	holder.rotation_degrees.y = yaw_deg
	holder.scale = Vector3.ONE * scale
	holder.add_to_group(GROUP)
	parent.add_child(holder)
	var n: Node3D = (load(path(pack, piece_name)) as PackedScene).instantiate()
	holder.add_child(n)
	var box := bounds(n)
	n.position = Vector3(-(box.position.x + box.size.x / 2), -box.position.y, -(box.position.z + box.size.z / 2))
	var mat := material(pack, tint, ink_px)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, mat)
	return holder

## The size of a piece at `scale` (x = width, z = depth when unturned), for laying rows.
static func size_of(pack: String, piece_name: String, scale := 1.0) -> Vector3:
	var n: Node3D = (load(path(pack, piece_name)) as PackedScene).instantiate()
	var s := bounds(n).size * scale
	n.free()
	return s

## A row of buildings left to right from `x0`, fronts on the line z = `front_z`, each in its own tint.
## Returns the x where the row ended.
static func row(parent: Node, pack: String, names: Array, x0: float, front_z: float, scale: float, tints: Array) -> float:
	var x := x0
	for i in names.size():
		var s := size_of(pack, names[i], scale)
		piece(parent, pack, names[i], Vector3(x + s.x / 2, 0, front_z - s.z / 2), 0, scale, tints[i % tints.size()])
		x += s.x
	return x

## The model-space bounds of every mesh under `root` (root's own transform left out).
## (PR #42 adds the same helper as Look.bounds; this one stays local so the two PRs don't overlap.)
static func bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var cur: Node = mi
		while cur != root and cur is Node3D:
			t = (cur as Node3D).transform * t
			cur = cur.get_parent()
		var a: AABB = t * (mi as MeshInstance3D).get_aabb()
		box = a if first else box.merge(a)
		first = false
	return box

## Where a placed piece sits on the ground, in the set's space (x, z), for the arena check.
static func footprint(holder: Node3D, set_root: Node3D) -> Rect2:
	var box := AABB()
	var first := true
	for mi in holder.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY  # local walk: works before the set is in the tree (tests)
		var cur: Node = mi
		while cur != set_root and cur is Node3D:
			t = (cur as Node3D).transform * t
			cur = cur.get_parent()
		var a: AABB = t * (mi as MeshInstance3D).get_aabb()
		box = a if first else box.merge(a)
		first = false
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
