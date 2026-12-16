class_name Look
## The cel-shaded comic look: toon materials, ink outlines, simple props, lights and labels.

const TOON := preload("res://shaders/toon.gdshader")
const INK := preload("res://shaders/ink_outline.gdshader")
const INK_COLOR := Color(0.05, 0.035, 0.06)
const FONT := preload("res://fonts/Baloo2-ExtraBold.ttf")
const HULL := 0.035  ## outline width on props, metres

static var _hull_mat: StandardMaterial3D
static var _ink_mats := {}

static func ink(width_px := 2.6) -> ShaderMaterial:
	if not _ink_mats.has(width_px):
		var m := ShaderMaterial.new()
		m.shader = INK
		m.set_shader_parameter("color", INK_COLOR)
		m.set_shader_parameter("width_px", width_px)
		_ink_mats[width_px] = m
	return _ink_mats[width_px]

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
	if outline:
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
static func skin(actor: Node3D, width_px := 2.6, tex_override: Texture2D = null) -> void:
	for mi in actor.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.get_surface_override_material_count():
			var src := m.get_active_material(i)
			var tex: Texture2D = null
			var col := Color.WHITE
			if src is StandardMaterial3D:
				tex = (src as StandardMaterial3D).albedo_texture
				col = (src as StandardMaterial3D).albedo_color
			var t := toon(col, tex_override if tex_override else tex)
			t.next_pass = ink(width_px)
			m.set_surface_override_material(i, t)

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
	d.shadow_enabled = shadows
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
	parent.add_child(o)
	return o

## Octavia as a placeholder baby (no model yet): onesie, head, a bow.
static func baby(parent: Node, pos: Vector3) -> Node3D:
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

## A weapon as props (lid, pan, chair, baby monitor), centred on its grip.
static func weapon(kind: String) -> Node3D:
	var n := Node3D.new()
	match kind:
		"pan":
			cyl(n, .22, .06, Vector3.ZERO, Color(.12, .12, .14))
			box(n, Vector3(.06, .04, .36), Vector3(0, .02, .38), Color(.35, .2, .12))
		"chair":
			box(n, Vector3(.5, .05, .45), Vector3(0, .45, 0), Color(.75, .75, .8))
			box(n, Vector3(.5, .5, .05), Vector3(0, .72, -.22), Color(.75, .75, .8))
			for x in [-.22, .22]:
				box(n, Vector3(.04, .9, .04), Vector3(x, .45, .1), Color(.4, .4, .45), false)
				box(n, Vector3(.04, .9, .04), Vector3(x, .45, -.18), Color(.4, .4, .45), false)
		"monitor":
			box(n, Vector3(.18, .26, .1), Vector3(0, .13, 0), Color(.96, .96, .98))
			box(n, Vector3(.12, .1, .02), Vector3(0, .18, .055), Color(.3, .75, .95))
			cyl(n, .012, .22, Vector3(.06, .36, 0), Color(.3, .3, .35), false)
		_:
			cyl(n, .34, .05, Vector3.ZERO, Color(.72, .74, .78))
			cyl(n, .05, .08, Vector3(0, .06, 0), Color(.5, .5, .55), false)
	return n
