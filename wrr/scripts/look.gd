class_name Look
## The cel-shaded comic look: toon materials, ink outlines, simple props, lights and labels.

const TOON := preload("res://shaders/toon.gdshader")
const KayKitLook = preload("res://scripts/kaykit_look.gd")
const StudioLook = preload("res://scripts/studio_look.gd")
const OctaviaMoves = preload("res://scripts/octavia_moves.gd")
const INK := preload("res://shaders/ink_outline.gdshader")
const INK_COLOR := Color(0.05, 0.035, 0.06)
const FONT := preload("res://fonts/Baloo2-ExtraBold.ttf")
const INK_BEHIND := .06  ## metres: keeps the ink to the silhouette, out of eyes, noses and hair. Duff, Dec 22: "Yeah clear up the faces"
const SKIN_SHARP := 1.5  ## see `sharp` in toon.gdshader: keeps hair-coloured scratches off a dark shirt seen from afar
const HULL := 0.035  ## outline width on props, metres

static var _hull_mat: StandardMaterial3D
## LITE mode for slower phones (M6): no prop outlines, no shadows, fewer lamps.
static var lite := false
static var _ink_mats := {}

static func ink(width_px := 2.6, behind := 0.0) -> ShaderMaterial:
	var key := Vector2(width_px, behind)
	if not _ink_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = INK
		m.set_shader_parameter("color", INK_COLOR)
		m.set_shader_parameter("width_px", width_px)
		m.set_shader_parameter("behind", behind)
		_ink_mats[key] = m
	return _ink_mats[key]

static func toon(color: Color, tex: Texture2D = null, lit := true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", color)
	if tex:
		m.set_shader_parameter("tex", tex)
		m.set_shader_parameter("use_tex", 1.0)
	m.set_shader_parameter("lit", 1.0 if lit else 0.0)
	return m

static func hull_mat() -> StandardMaterial3D:
	if _hull_mat == null:
		_hull_mat = StandardMaterial3D.new()
		_hull_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hull_mat.cull_mode = BaseMaterial3D.CULL_FRONT
		_hull_mat.albedo_color = INK_COLOR
	return _hull_mat

## A prop mesh with toon colour and (optionally) an ink hull a fixed width bigger than it.
static func mesh(parent: Node, m: Mesh, pos: Vector3, color: Color, outline := true, lit := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = toon(color, null, lit)
	mi.position = pos
	parent.add_child(mi)
	if outline and not lite:
		var h := MeshInstance3D.new()
		h.mesh = m
		h.material_override = hull_mat()
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var s := m.get_aabb().size
		h.scale = Vector3((s.x + 2 * HULL) / maxf(s.x, .001), (s.y + 2 * HULL) / maxf(s.y, .001), (s.z + 2 * HULL) / maxf(s.z, .001))
		mi.add_child(h)
	return mi

static func box(parent: Node, size: Vector3, pos: Vector3, color: Color, outline := true) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return mesh(parent, b, pos, color, outline)

static func cyl(parent: Node, r: float, h: float, pos: Vector3, color: Color, outline := true, top := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r if top < 0 else top
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 20
	return mesh(parent, c, pos, color, outline)

static func ball(parent: Node, r: float, pos: Vector3, color: Color, outline := true) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 18
	s.rings = 10
	return mesh(parent, s, pos, color, outline)

static func flat(parent: Node, size: Vector2, pos: Vector3, color: Color) -> MeshInstance3D:
	var p := PlaneMesh.new()
	p.size = size
	return mesh(parent, p, pos, color, false)

## Turn a Meshy character's own materials into cel shading + ink outline.
## `gain` brightens the painted texture (the hand-built cast: Art.CAST_GAIN). `ink_behind` (metres) keeps the outline
## to the silhouette, for faces small enough on screen that ink in the creases would fill them in.
static func skin(actor: Node3D, width_px := 2.6, tex_override: Texture2D = null, gain := 1.0, ink_behind := INK_BEHIND) -> void:
	for mi in actor.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.get_surface_override_material_count():
			var src := m.get_active_material(i)
			var tex: Texture2D = null
			var col := Color.WHITE
			if src is StandardMaterial3D:
				tex = (src as StandardMaterial3D).albedo_texture
				col = (src as StandardMaterial3D).albedo_color
			var t := toon(Color(col.r * gain, col.g * gain, col.b * gain), tex_override if tex_override else tex)
			t.set_shader_parameter("sharp", SKIN_SHARP)
			t.next_pass = ink(width_px, ink_behind)
			m.set_surface_override_material(i, t)

## A coloured light round a fighter's edge, for sets dark enough to swallow a dark coat.
static func back_light(actor: Node3D, col: Color) -> void:
	for mi in actor.find_children("*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).get_surface_override_material_count():
			var m := (mi as MeshInstance3D).get_surface_override_material(i)
			if m is ShaderMaterial:
				(m as ShaderMaterial).set_shader_parameter("back_light", col)

## A CC0 pack model (models/props/<pack>/) placed in a set, in the WRR look: every surface becomes a
## toon material in the model's own colour or texture, with the ink outline (skipped in LITE mode,
## like the primitive props). `scale` is uniform; sizes in the packs are real metres (Duff is 1.8 m).
## `palette` maps a pack material name to a WRR colour (the comic palette over the pack's own greys);
## the key "*" tints every surface (multiplied with a texture: food states, raw/cooked/burnt), and
## the key "~" (0..1) fades a texture toward white first, so a tint can make it paler (raw fries),
## and the key "@atlas" (a swatch -> colour Dictionary, may be empty) swaps a KayKit model's gradient
## atlas for the flat WRR one (scripts/kaykit_look.gd).
## `center` puts the model's footprint centre on `pos` (Kenney models pivot on a corner).
static func model(parent: Node, path: String, pos: Vector3, yaw_deg := 0.0, scale: Variant = 1.0, palette := {}, ink_px := 2.0, center := false) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw_deg
	holder.scale = scale if scale is Vector3 else Vector3.ONE * float(scale)  # a Vector3 squashes a pack piece to a footprint
	parent.add_child(holder)
	var n: Node3D = (load(path) as PackedScene).instantiate()
	holder.add_child(n)
	if center:
		var box := bounds(n)
		n.position = Vector3(-(box.position.x + box.size.x / 2), 0, -(box.position.z + box.size.z / 2))
	if _merge(holder, n, palette, ink_px):
		return holder
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i)
			var tex: Texture2D = null
			var col := Color.WHITE
			if src is BaseMaterial3D:
				tex = (src as BaseMaterial3D).albedo_texture
				col = (src as BaseMaterial3D).albedo_color
			if src and palette.has(src.resource_name):
				col = palette[src.resource_name]
			elif palette.has("*"):
				col = palette["*"]
			if tex and palette.has("@atlas"):  # KayKit: the flat WRR swatch grid (kaykit_look.gd)
				tex = KayKitLook.atlas(palette["@atlas"])
			if tex and palette.has("@body"):  # studio counter: its fronts in the station's colour (studio_look.gd)
				tex = StudioLook.sheet(tex, palette["@body"])
			var t := toon(col, tex)
			if tex and palette.has("~"):
				t.set_shader_parameter("wash", palette["~"])
			if not lite:
				t.next_pass = ink(ink_px)
			m.set_surface_override_material(i, t)
	return holder

## A model with no textures becomes ONE mesh with its material colours as vertex colours, so it
## costs two draws (toon + ink) however many materials it has. Returns false (and changes nothing)
## for textured models, which keep their surfaces. Meshes are cached per model + palette.
static var _merged := {}

static func _merge(holder: Node3D, n: Node3D, palette: Dictionary, ink_px: float) -> bool:
	var parts := n.find_children("*", "MeshInstance3D", true, false)
	for mi in parts:
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var src := (mi as MeshInstance3D).get_active_material(i)
			if src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture:
				return false
	var key := "%s|%s|%s" % [n.scene_file_path, str(palette), str(n.position)]
	if not _merged.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for mi in parts:
			var m := mi as MeshInstance3D
			var xf := Transform3D.IDENTITY
			var cur: Node = m
			while cur != holder and cur is Node3D:
				xf = (cur as Node3D).transform * xf
				cur = cur.get_parent()
			for i in m.mesh.get_surface_count():
				var src := m.get_active_material(i)
				var col := Color.WHITE
				if src is BaseMaterial3D:
					col = (src as BaseMaterial3D).albedo_color
				if src and palette.has(src.resource_name):
					col = palette[src.resource_name]
				elif palette.has("*"):
					col = palette["*"]
				var a := m.mesh.surface_get_arrays(i)
				var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var norms: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var idx = a[Mesh.ARRAY_INDEX]
				var order: PackedInt32Array = idx if idx != null and idx.size() > 0 else PackedInt32Array(range(verts.size()))
				for v in order:
					st.set_color(col)
					st.set_normal((xf.basis * norms[v]).normalized())
					st.add_vertex(xf * verts[v])
		_merged[key] = st.commit()
	var out := MeshInstance3D.new()
	out.mesh = _merged[key]
	var t := toon(Color.WHITE)
	t.set_shader_parameter("use_vcol", 1.0)
	if not lite:
		t.next_pass = ink(ink_px)
	out.material_override = t
	holder.remove_child(n)
	n.free()
	holder.add_child(out)
	return true

## The model-space bounds of every mesh under `root` (root's own transform left out).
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

static func label(parent: Node, text: String, pos: Vector3, size := 48, color := Color(1, .85, .2)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = FONT
	l.font_size = size
	l.pixel_size = .006
	l.modulate = color
	l.outline_modulate = INK_COLOR
	l.outline_size = 14
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	l.position = pos
	parent.add_child(l)
	return l

static func world(parent: Node, bg: Color, ambient: Color, energy := 0.55) -> WorldEnvironment:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = energy
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	parent.add_child(we)
	return we

static func sun(parent: Node, pitch: float, yaw: float, color: Color, energy := 1.0, shadows := true) -> DirectionalLight3D:
	var d := DirectionalLight3D.new()
	d.rotation_degrees = Vector3(pitch, yaw, 0)
	d.light_color = color
	d.light_energy = energy
	d.shadow_enabled = shadows and not lite
	d.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	d.directional_shadow_max_distance = 22.0
	parent.add_child(d)
	return d

static func lamp(parent: Node, pos: Vector3, color: Color, energy := 1.6, rng := 6.0) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = color
	o.light_energy = energy
	o.omni_range = rng
	o.omni_attenuation = 0.6
	o.shadow_enabled = false
	parent.add_child(o)
	return o

## Octavia's height in metres for a calendar stage (the baby: her length, lying down).
static func octavia_height(stage: String) -> float:
	return float(Art.character("octavia").get("heights", {}).get(stage, 1.0))

## Octavia's Meshy model for a calendar stage (data/art.json characters.octavia folds six stages onto
## four ages), scaled to the stage's height, feet on the ground (or lying on her back, head to -Z, when
## `lying`), facing -Z like the rig actors, in the cast's cel shading + ink. null if there's no model.
## Sizes and places are measured on the model at rest (a skinned mesh's box doesn't follow its bones).
static func octavia_model(parent: Node, stage: String, pos: Vector3, lying := false) -> Node3D:
	var oc: Dictionary = Art.character("octavia")
	var path: String = oc.get("ages", {}).get(oc.get("stages", {}).get(stage, ""), "")
	if path == "" or not ResourceLoader.exists(path):
		return null
	var n := Node3D.new()
	n.name = "Octavia"
	n.position = pos
	parent.add_child(n)
	var body: Node3D = (load(path) as PackedScene).instantiate()
	n.add_child(body)
	body.scale = Vector3.ONE * (octavia_height(stage) / maxf(_box_in(body, n).size.y, .001))
	if lying:
		body.rotation.x = -PI / 2  # glTF up (+Y) -> head toward -Z; glTF front (+Z) -> face up
	else:
		body.rotation.y = PI  # glTF faces +Z; the game's characters face -Z
	var b := _box_in(body, n)
	body.position -= Vector3(b.get_center().x, b.position.y, b.get_center().z)
	skin(body, 2.2, null, 1.0, .06)  # her features are finer than the ink is wide
	OctaviaMoves.give(n)  # she idles from here on; scenes ask for more through OctaviaMoves.on(kid)
	return n

## Bounding box of every mesh under `node`, in the space of its ancestor `space` (no scene tree needed).
static func _box_in(node: Node3D, space: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var t := Transform3D.IDENTITY
		var p: Node = m
		while p != space and p is Node3D:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var b: AABB = t * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

## Octavia as a baby, lying down (her model; the old primitives if it's missing): onesie, head, a bow.
static func baby(parent: Node, pos: Vector3) -> Node3D:
	var model := octavia_model(parent, "baby", pos, true)
	if model:
		return model
	var b := Node3D.new()
	b.name = "Octavia"
	b.position = pos
	parent.add_child(b)
	var body := CapsuleMesh.new()
	body.radius = .13
	body.height = .42
	var onesie := mesh(b, body, Vector3(0, .13, 0), Color(.98, .62, .78))
	onesie.rotation_degrees = Vector3(90, 0, 0)
	ball(b, .12, Vector3(0, .17, -.27), Color(.96, .78, .64))
	ball(b, .045, Vector3(.07, .3, -.27), Color(.95, .25, .45))
	ball(b, .045, Vector3(-.07, .3, -.27), Color(.95, .25, .45))
	return b

## A weapon (lid, pan, chair, baby monitor), centred on its grip: hand-built, scripts/prop_shapes.gd.
static func weapon(kind: String) -> Node3D:
	return PropShapes.weapon(kind)

## Octavia at any age: her model for the stage (octavia_model); the old primitives only if a model is
## missing: a baby lies down; from toddler up she stands, taller each stage, hair in pigtails, a pink top.
static func kid(parent: Node, stage: String, pos: Vector3) -> Node3D:
	if stage == "baby":
		return baby(parent, pos)
	var model := octavia_model(parent, stage, pos)
	if model:
		return model
	var h: float = {"toddler": .8, "kid": 1.05, "big_kid": 1.3, "teen": 1.6, "college": 1.65}.get(stage, 1.0)
	var n := Node3D.new()
	n.name = "Octavia"
	n.position = pos
	parent.add_child(n)
	var skin_col := Color(.96, .78, .64)
	var leg := CapsuleMesh.new()
	leg.radius = h * .055
	leg.height = h * .45
	for x in [-1, 1]:
		mesh(n, leg, Vector3(x * h * .06, h * .22, 0), Color(.25, .3, .55))
	var body := CapsuleMesh.new()
	body.radius = h * .1
	body.height = h * .38
	mesh(n, body, Vector3(0, h * .58, 0), Color(.98, .45, .65))
	var arm := CapsuleMesh.new()
	arm.radius = h * .035
	arm.height = h * .32
	for x in [-1, 1]:
		var a := mesh(n, arm, Vector3(x * h * .14, h * .58, 0), skin_col)
		a.rotation_degrees.z = x * 12
	ball(n, h * .11, Vector3(0, h * .86, 0), skin_col)
	ball(n, h * .115, Vector3(0, h * .9, -.02), Color(.35, .22, .12))  # hair
	for x in [-1, 1]:
		ball(n, h * .045, Vector3(x * h * .12, h * .88, -.02), Color(.35, .22, .12))
	return n
