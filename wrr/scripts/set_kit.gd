class_name SetKit
## Builds a place out of painted, bevelled pieces and hands back one mesh per surface, so a whole street
## costs a dozen draws instead of a hundred. Every piece carries a painted texture (models/surfaces, made by
## tools/places/surfaces.py) at real-world size, a tint, the toon light and the ink line the cast has.
##   var k := SetKit.new()
##   k.box(Vector3(2, 1, .5), Vector3(0, .5, -4), "wood", Color(.9, .8, .7))
##   k.done(self)
## Set dressing only: nothing here is read by the rules.

## Metres one texture tile covers.
const SURFACES := {"brick": 1.7, "brick_dark": 1.7, "brick_pale": 1.7, "block": 1.9, "asphalt": 6.5, "concrete": 3.0, "sidewalk": 1.6,
	"stucco": 3.0, "plaster": 3.2, "floorboards": 2.0, "stageboards": 2.4, "planks": 1.3, "wood": 1.2, "crate": .9, "siding": 1.6,
	"tile_check": 2.0, "tile_white": 1.3, "lino": 2.0, "carpet": 2.0, "rug": 1.0, "playmat": 1.2, "corrugated": 1.6, "steel": 1.5,
	"paint": 1.6, "curtain": 2.4, "grass": 2.6, "gravel": 2.4, "cardboard": 1.0, "cloth": 1.1, "leather": 1.0, "frost": 2.2,
	"wallpaper": 1.8, "shelfstock": 1.9, "night": 6.0, "books": 1.2}
const GROUND_SHADE := .70  ## how dark a piece gets where it meets the floor
static var audit = null   ## tests set this to [] to collect the box of every standing piece
static var _mats := {}
static var _tex := {}

var parts := {}            ## "surface|mode" -> {v, n, uv, c, i}
var xf := Transform3D.IDENTITY
var tint := Color.WHITE    ## multiplies every piece (night, sunset)
var tris := 0
var marks := {}            ## the things a story talks about ("crib", "judges") -> where they stand; tests look them up

## Work in a local space: k.at(Vector3(3, 0, -4), 30).box(...). Call at() with no arguments to go back.
func at(pos := Vector3.ZERO, yaw_deg := 0.0, scale := 1.0) -> SetKit:
	xf = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)).scaled(Vector3.ONE * scale), pos)
	return self

## Name the thing you just built, so a test can ask whether a place has it and whether the camera sees it.
func mark(what: String, p: Vector3) -> SetKit:
	marks[what] = xf * p
	return self

func _bucket(surf: String, mode: String) -> Dictionary:
	var key := surf + "|" + mode
	if not parts.has(key):
		parts[key] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	return parts[key]

## Adds verts already in the piece's own space. mode: "" lit + ink, "flat" lit without ink (floors, decals), "glow" its own light.
func _add(surf: String, mode: String, v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array, t: Transform3D, col: Color) -> void:
	var b := _bucket(surf, mode)
	var base: int = b.v.size()
	var full := xf * t
	var nb := full.basis.orthonormalized()
	var c := col * tint if mode != "glow" else col
	var bv: PackedVector3Array = b.v; var bn: PackedVector3Array = b.n; var bu: PackedVector2Array = b.uv; var bc: PackedColorArray = b.c; var bi: PackedInt32Array = b.i
	for k in v.size():
		var p := full * v[k]
		bv.append(p)
		bn.append(nb * n[k])
		bu.append(uv[k])
		var g := 1.0 if mode != "" else lerpf(GROUND_SHADE, 1.0, smoothstep(-.02, .75, p.y))
		bc.append(Color(c.r * g * .5, c.g * g * .5, c.b * g * .5))  # halved: vertex colours stop at 1, tints don't (vcol_gain doubles it back)
	if audit != null and mode != "flat" and v.size() > 0:
		var box := AABB(full * v[0], Vector3.ZERO)
		for p in v:
			box = box.expand(full * p)
		audit.append(box)
	for k in idx:
		bi.append(base + k)
	b.v = bv; b.n = bn; b.uv = bu; b.c = bc; b.i = bi
	tris += idx.size() / 3

static func _rot(r: Vector3) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z)))

## A box with worn edges, centred on `pos`. `bevel` in metres; `fit` stretches one texture tile over each face.
func box(size: Vector3, pos: Vector3, surf := "paint", col := Color.WHITE, rot := Vector3.ZERO, bevel := .025, mode := "", fit := false) -> SetKit:
	if bevel < .012:
		return _plain(size, pos, surf, col, rot, mode)
	var h := size / 2
	var e := minf(bevel, minf(h.x, minf(h.y, h.z)) * .8)
	var tile: float = SURFACES[surf]
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	var at_ := {}  # corner + axis -> vertex
	var off := Vector2(pos.x + pos.y * .37, pos.z) / tile
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			for sz in [-1, 1]:
				for ax in 3:
					var s := Vector3(sx, sy, sz)
					var p := Vector3(sx * (h.x - (e if ax != 0 else 0.0)), sy * (h.y - (e if ax != 1 else 0.0)), sz * (h.z - (e if ax != 2 else 0.0)))
					at_[Vector4i(sx, sy, sz, ax)] = v.size()
					v.append(p)
					var nn := Vector3.ZERO
					nn[ax] = s[ax]
					n.append(nn)
					var u: Vector2
					match ax:
						0: u = Vector2(-p.z * sx, -p.y)
						1: u = Vector2(p.x, p.z)
						_: u = Vector2(p.x * sz, -p.y)
					if fit:
						var full: Vector2 = [Vector2(size.z, size.y), Vector2(size.x, size.z), Vector2(size.x, size.y)][ax]
						uv.append(u / full + Vector2(.5, .5))
					else:
						uv.append(u / tile + off)
	for ax in 3:  # six faces
		var a := (ax + 1) % 3
		var b := (ax + 2) % 3
		for s in [-1, 1]:
			var q := []
			for w in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var c := Vector3i.ZERO
				c[ax] = s; c[a] = w[0]; c[b] = w[1]
				q.append(at_[Vector4i(c.x, c.y, c.z, ax)])
			_quad(idx, q, s > 0)
	for ax in 3:  # twelve edges, along ax
		var a := (ax + 1) % 3
		var b := (ax + 2) % 3
		for sa in [-1, 1]:
			for sb in [-1, 1]:
				var c0 := Vector3i.ZERO; var c1 := Vector3i.ZERO
				c0[ax] = -1; c1[ax] = 1
				c0[a] = sa; c1[a] = sa; c0[b] = sb; c1[b] = sb
				_quad(idx, [at_[Vector4i(c0.x, c0.y, c0.z, a)], at_[Vector4i(c1.x, c1.y, c1.z, a)], at_[Vector4i(c1.x, c1.y, c1.z, b)], at_[Vector4i(c0.x, c0.y, c0.z, b)]], sa * sb < 0)
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			for sz in [-1, 1]:
				var c: Array = [at_[Vector4i(sx, sy, sz, 0)], at_[Vector4i(sx, sy, sz, 1)], at_[Vector4i(sx, sy, sz, 2)]]
				idx.append_array([c[0], c[2], c[1]] if sx * sy * sz > 0 else [c[0], c[1], c[2]])
	_add(surf, mode, v, n, uv, idx, Transform3D(_rot(rot), pos), col)
	return self

## Twelve triangles for the small stuff (trim, stickers, slats): no worn edge to see at that size.
func _plain(size: Vector3, pos: Vector3, surf: String, col: Color, rot: Vector3, mode: String) -> SetKit:
	var h := size / 2
	var tile: float = SURFACES[surf]
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	for ax in 3:
		var a := (ax + 1) % 3
		var b := (ax + 2) % 3
		for s in [-1, 1]:
			if s < 0 and ax == 2 and size.z < .05 and rot == Vector3.ZERO:
				continue  # the back of something flat on a wall
			var base := v.size()
			for w in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var p := Vector3.ZERO
				p[ax] = s * h[ax]; p[a] = w[0] * h[a]; p[b] = w[1] * h[b]
				var nn := Vector3.ZERO
				nn[ax] = s
				v.append(p); n.append(nn); uv.append(Vector2(p[a] + pos.x, -p[b]) / tile if ax == 2 else Vector2(p.x + p.z, p.z - p.y) / tile)
			_quad(idx, [base, base + 1, base + 2, base + 3], s > 0)
	_add(surf, mode, v, n, uv, idx, Transform3D(_rot(rot), pos), col)
	return self

static func _quad(idx: PackedInt32Array, q: Array, flip: bool) -> void:
	if flip:
		idx.append_array([q[0], q[2], q[1], q[0], q[3], q[2]])
	else:
		idx.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])

## A turned shape: profile = [Vector2(radius, height)...] from bottom to top, spun round Y. Sharp corners get a crease.
func lathe(profile: Array, pos: Vector3, surf := "paint", col := Color.WHITE, rot := Vector3.ZERO, seg := 14, mode := "") -> SetKit:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	var tile: float = SURFACES[surf]
	var rings := []  # [radius, height, normal2D]
	for k in profile.size() - 1:
		var a: Vector2 = profile[k]
		var b: Vector2 = profile[k + 1]
		var d := (b - a).normalized()
		var nn := Vector2(d.y, -d.x)
		var e := minf(.012, (b - a).length() * .25)
		rings.append([a + d * (e if k > 0 else 0.0), nn])
		rings.append([b - d * (e if k < profile.size() - 2 else 0.0), nn])
	var along := 0.0
	for k in rings.size():
		var r: Vector2 = rings[k][0]
		var nn: Vector2 = rings[k][1]
		if k > 0:
			along += r.distance_to(rings[k - 1][0])
		for j in seg + 1:
			var an := TAU * j / seg
			v.append(Vector3(sin(an) * r.x, r.y, cos(an) * r.x))
			n.append(Vector3(sin(an) * nn.x, nn.y, cos(an) * nn.x))
			uv.append(Vector2(float(j) / seg * maxf(1.0, roundf(TAU * _widest(profile) / tile)), -along / tile))
	for k in rings.size() - 1:
		for j in seg:
			var a0 := k * (seg + 1) + j
			_quad(idx, [a0, a0 + 1, a0 + seg + 2, a0 + seg + 1], true)
	_add(surf, mode, v, n, uv, idx, Transform3D(_rot(rot), pos), col)
	return self

static func _widest(profile: Array) -> float:
	var w := .01
	for p in profile:
		w = maxf(w, p.x)
	return w

func cyl(r: float, h: float, pos: Vector3, surf := "paint", col := Color.WHITE, rot := Vector3.ZERO, top := -1.0, seg := 14, mode := "") -> SetKit:
	var t := r if top < 0 else top
	return lathe([Vector2(.0005, -h / 2), Vector2(r, -h / 2), Vector2(t, h / 2), Vector2(.0005, h / 2)], pos, surf, col, rot, seg, mode)

func ball(r: float, pos: Vector3, surf := "paint", col := Color.WHITE, squash := Vector3.ONE, mode := "", seg := 12) -> SetKit:
	var prof := []
	for k in 8:
		var a := -PI / 2 + PI * k / 7.0
		prof.append(Vector2(maxf(cos(a) * r, .0005), sin(a) * r))
	var keep := xf
	xf = xf * Transform3D(Basis.IDENTITY.scaled(squash), pos)
	lathe(prof, Vector3.ZERO, surf, col, Vector3.ZERO, seg, mode)
	xf = keep
	return self

## A pipe, cable or rope through points.
func tube(pts: Array, r: float, surf := "steel", col := Color.WHITE, seg := 7, mode := "") -> SetKit:
	for k in pts.size() - 1:
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		var d := b - a
		var up := d.normalized()
		var q := Quaternion(Vector3.UP, up) if up.dot(Vector3.UP) > -.999 else Quaternion(Vector3.RIGHT, PI)
		var keep := xf
		xf = xf * Transform3D(Basis(q), (a + b) / 2)
		cyl(r, d.length() + r * .6, Vector3.ZERO, surf, col, Vector3.ZERO, -1.0, seg, mode)
		xf = keep
	return self

## A flat shape cut out of a board: outline in metres (x, y), any simple polygon, `depth` thick, facing +Z.
func cut(outline: PackedVector2Array, depth: float, pos: Vector3, surf := "paint", col := Color.WHITE, rot := Vector3.ZERO, mode := "") -> SetKit:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	var tile: float = SURFACES[surf]
	var o := outline
	if Geometry2D.is_polygon_clockwise(o):
		o = o.duplicate()
		o.reverse()
	var m := o.size()
	var tri := Geometry2D.triangulate_polygon(o)
	for s in [1, -1]:
		var base := v.size()
		for p in o:
			v.append(Vector3(p.x, p.y, s * depth / 2)); n.append(Vector3(0, 0, s)); uv.append(Vector2(p.x * s, -p.y) / tile)
		for k in range(0, tri.size(), 3):
			var t := [tri[k], tri[k + 1], tri[k + 2]]
			var a := o[t[0]]; var b := o[t[1]]; var c := o[t[2]]
			var ccw := (b - a).cross(c - a) > 0
			idx.append_array([base + t[0], base + t[2], base + t[1]] if ccw == (s > 0) else [base + t[0], base + t[1], base + t[2]])
	for k in m:
		var a := o[k]; var b := o[(k + 1) % m]
		var d := (b - a).normalized()
		var nn := Vector3(d.y, -d.x, 0)
		var base := v.size()
		for q in [[a, 1], [b, 1], [b, -1], [a, -1]]:
			v.append(Vector3(q[0].x, q[0].y, q[1] * depth / 2)); n.append(nn); uv.append(Vector2(q[1] * depth / 2 + k, -q[0].y) / tile)
		_quad(idx, [base, base + 1, base + 2, base + 3], false)
	_add(surf, mode, v, n, uv, idx, Transform3D(_rot(rot), pos), col)
	return self

## The floor: a plain sheet, no ink, lit. Laid in squares, so none of what you see reaches back past the camera: one big sheet had a corner
## come level with it, and a browser drew the whole floor over the fighters (tests/moves_rules.gd past_the_camera).
const SLAB := 2.0
func floor_(size: Vector2, pos: Vector3, surf: String, col := Color.WHITE, turn := false) -> SetKit:
	var t: float = SURFACES[surf]
	var across := ceili(size.x / SLAB); var deep := ceili(size.y / SLAB)
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	for j in deep + 1:
		for i in across + 1:
			var p := Vector3(size.x * (float(i) / across - .5), 0, size.y * (float(j) / deep - .5))
			v.append(p)
			n.append(Vector3.UP)
			uv.append((Vector2(p.z + pos.z, p.x + pos.x) if turn else Vector2(p.x + pos.x, p.z + pos.z)) / t)
			if i < across and j < deep:
				var k := j * (across + 1) + i
				idx.append_array([k, k + 1, k + across + 2, k, k + across + 2, k + across + 1])
	_add(surf, "flat", v, n, uv, idx, Transform3D(Basis(), pos), col)
	return self

## A stain, puddle or painted mark lying on the floor.
func blot(rx: float, rz: float, pos: Vector3, col: Color, surf := "concrete", seed_ := 1, ragged := .25, seg := 22) -> SetKit:
	var r := RandomNumberGenerator.new()
	r.seed = seed_ * 77 + 5
	var ph := [r.randf() * TAU, r.randf() * TAU, r.randf() * TAU]
	var v := PackedVector3Array([Vector3.ZERO]); var n := PackedVector3Array([Vector3.UP]); var uv := PackedVector2Array([Vector2.ZERO]); var idx := PackedInt32Array()
	for k in seg:
		var a := TAU * k / seg
		var w := 1.0 + ragged * (sin(a * 2 + ph[0]) * .5 + sin(a * 3 + ph[1]) * .3 + sin(a * 5 + ph[2]) * .25)
		v.append(Vector3(cos(a) * rx * w, 0, sin(a) * rz * w)); n.append(Vector3.UP); uv.append(Vector2(v[-1].x, v[-1].z) / SURFACES[surf])
		idx.append_array([0, 1 + k, 1 + (k + 1) % seg])
	_add(surf, "flat", v, n, uv, idx, Transform3D(Basis(), pos), col)
	return self

## Let go of the last place's textures and materials (a new place is being built; nothing keeps the old one's).
static func forget() -> void:
	_mats.clear()
	_tex.clear()

static func texture(surf: String) -> Texture2D:
	if not _tex.has(surf):
		_tex[surf] = load("res://models/surfaces/%s.jpg" % surf)
	return _tex[surf]

static func material(surf: String, mode: String, ink_px := 2.0) -> ShaderMaterial:
	var key := "%s|%s|%s|%s" % [surf, mode, ink_px, Look.lite]
	if not _mats.has(key):
		var m := Look.toon(Color.WHITE, texture(surf), mode != "glow")
		m.set_shader_parameter("use_vcol", 1.0)
		m.set_shader_parameter("vcol_gain", 2.0)
		m.set_shader_parameter("rim", .10)
		m.set_shader_parameter("soft", 1.0)
		if mode == "" and not Look.lite:
			m.next_pass = Look.ink(ink_px)
		_mats[key] = m
	return _mats[key]

## Hand the place over: one MeshInstance3D per surface under a holder named "Place".
func done(parent: Node, ink_px := 2.0, shadows := true) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Place"
	parent.add_child(holder)
	holder.set_meta("marks", marks)
	for key in parts:
		var b: Dictionary = parts[key]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = b.v; arr[Mesh.ARRAY_NORMAL] = b.n; arr[Mesh.ARRAY_TEX_UV] = b.uv; arr[Mesh.ARRAY_COLOR] = b.c; arr[Mesh.ARRAY_INDEX] = b.i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = key.replace("|", "_")
		mi.mesh = mesh
		var kind: Array = key.split("|")
		mi.material_override = material(kind[0], kind[1], ink_px)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows and kind[1] == "" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
	return holder
