extends Node3D
## Batched procedural set dressing for the three venues: one MultiMesh per material and shape, plus plain
## static colliders. Procedural geometry only: no generated or bought assets. Textures are either the
## approved painted kit (res://models/kit/*.jpg) or small procedural images (tile, oak planks).
var batches: Dictionary = {}
var mats: Dictionary = {}
const KIT := "res://models/kit/"
func mat(key: String, color: Color, rough := .86, tex := "", tile := 1.0, metal := 0.0, emit := 0.0, alpha := 1.0) -> StandardMaterial3D:
	if mats.has(key): return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color; m.roughness = rough; m.metallic = metal
	if tex != "":
		m.albedo_texture = texture(tex)
		m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3(tile,tile,tile)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if emit > 0.0:
		m.emission_enabled = true; m.emission = color; m.emission_energy_multiplier = emit
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color.a = alpha
	mats[key] = m
	return m
var cache: Dictionary = {}
func texture(name: String) -> Texture2D:
	if cache.has(name): return cache[name]
	var t: Texture2D
	if name.begins_with("kit:"):
		t = load(KIT + name.substr(4)) as Texture2D
	else:
		var n := 128; var img := Image.create(n,n,false,Image.FORMAT_RGB8)
		var rng := RandomNumberGenerator.new(); rng.seed = name.hash()
		for y in n:
			for x in n:
				var v := 1.0
				match name:
					"tile": # cream floor tile, 32 px squares, dark grout, light wear
						if x % 32 < 2 or y % 32 < 2: v = .62
						else: v = rng.randf_range(.93,1.03) - (.05 if ((x / 32) + (y / 32)) % 2 == 0 else 0.0)
					"oak": # honey oak boards with grain and butt joints
						var plank := y / 21
						v = .9 + .1 * sin(x * .11 + plank * 2.3 + sin(y * .5)) + rng.randf_range(-.04,.04)
						if y % 21 < 1: v *= .58
						if x % 64 == 0 and plank % 2 == 0: v *= .7
					"walnut": # dark walnut, long grain
						v = .85 + .15 * sin(y * .9 + sin(x * .06) * 3.0) + rng.randf_range(-.04,.04)
					"plaster":
						v = rng.randf_range(.94,1.04)
				img.set_pixel(x,y,Color(v,v,v))
		img.generate_mipmaps()
		t = ImageTexture.create_from_image(img)
	cache[name] = t
	return t
func shape(kind: String, pos: Vector3, size: Vector3, m: Material, basis := Basis.IDENTITY) -> void:
	var key := str(m.get_instance_id()) + kind
	if not batches.has(key): batches[key] = [kind,m,[]]
	batches[key][2].append(Transform3D(basis.scaled_local(size),pos))
func box(pos: Vector3, size: Vector3, m: Material, yaw := 0.0) -> void: shape("box",pos,size,m,Basis.from_euler(Vector3(0,yaw,0)))
## Vertical cylinder; pos is its centre.
func cyl(pos: Vector3, radius: float, height: float, m: Material) -> void: shape("cyl",pos,Vector3(radius*2,height,radius*2),m)
## Cylinder lying along x or z.
func cyl_lying(pos: Vector3, radius: float, length: float, m: Material, along := "z") -> void:
	var b := Basis.from_euler(Vector3(PI/2,0,0)) if along == "z" else Basis.from_euler(Vector3(0,0,PI/2))
	shape("cyl",pos,Vector3(radius*2,length,radius*2),m,b)
func ball(pos: Vector3, size: Vector3, m: Material) -> void: shape("ball",pos,size,m)
func finish() -> void:
	for b in batches.values():
		var mesh: PrimitiveMesh
		match b[0]:
			"ball":
				var s := SphereMesh.new(); s.radial_segments = 10; s.rings = 5; s.radius = .5; s.height = 1.0; mesh = s
			"cyl":
				var c := CylinderMesh.new(); c.radial_segments = 14; c.rings = 1; c.top_radius = .5; c.bottom_radius = .5; c.height = 1.0; mesh = c
			_:
				var q := BoxMesh.new(); q.size = Vector3.ONE; mesh = q
		mesh.material = b[1]
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = b[2].size()
		for i in b[2].size(): mm.set_instance_transform(i,b[2][i])
		var inst := MultiMeshInstance3D.new(); inst.multimesh = mm; inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(inst)
	batches.clear()
## Static collider on layer 1 (the layer collide_enabled() flips per zone).
static func blocker(parent: Node3D, label: String, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new(); body.name = label; body.collision_layer = 1; body.collision_mask = 2
	var s := BoxShape3D.new(); s.size = size
	var c := CollisionShape3D.new(); c.shape = s; body.add_child(c)
	parent.add_child(body); body.position = at
static func tag(parent: Node3D, text: String, at: Vector3, size := 44, color := Color("#2a2420"), px := .0042) -> Label3D:
	var l := Label3D.new(); l.text = text; l.font_size = size; l.pixel_size = px; l.modulate = color; l.outline_size = 0
	l.shaded = false; l.double_sided = false; l.position = at; parent.add_child(l); return l
static func lamp(parent: Node3D, at: Vector3, color: Color, energy: float, rng_: float) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = at; l.light_color = color; l.light_energy = energy; l.omni_range = rng_; l.shadow_enabled = false; parent.add_child(l); return l
