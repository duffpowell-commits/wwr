extends RefCounted
## WRR art lane: kitchen and restaurant-front surfaces and light, applied to the staged kitchen (pinned 24499b58 builder) right after
## it builds. Retunes existing materials and lights in place, then adds appliance detail meshes (lead-approved Dec 1):
## seams, gaskets, handles, vents, knobs, kick plates and trim on the fridge and station fronts, built with the
## builder's own box/cylinder helpers and batched into one mesh per existing material (+3 draws). No colliders,
## lights, station transforms or existing meshes change.
## Staged by prepare_full_day.sh, which adds one call after lighting() in the disposable kitchen copy.

const TILE_CREAM := Color("#c9ab83")
const TILE_RED := Color("#803e35")
const PLASTER := Color("#807267")
const BOOTH_VINYL := Color("#702c28") # restaurant(): booth seats and backs

static func apply(kitchen: Node3D) -> void:
	var mats := {}
	for n in kitchen.find_children("*", "MeshInstance3D", true, false):
		var m = (n as MeshInstance3D).material_override
		if m is StandardMaterial3D: mats[m] = true
	for m in mats:
		var c: Color = m.albedo_color
		if c.is_equal_approx(TILE_CREAM): floor_tile(m, 1, Color("#d4b98f"))
		elif c.is_equal_approx(TILE_RED): floor_tile(m, 2, Color("#8a3b31"))
		elif c.is_equal_approx(PLASTER): plaster(m)
		elif c.is_equal_approx(BOOTH_VINYL): vinyl(m)
	# Steel: the handoff called it too bright and stylized. Deeper, warmer, a touch more metal and sheen.
	var steel: StandardMaterial3D = kitchen.get("steel")
	if steel:
		steel.albedo_color = Color("#9a938d"); steel.metallic = .32; steel.metallic_specular = .62
	var dark: StandardMaterial3D = kitchen.get("dark")
	if dark: dark.albedo_color = Color("#202427"); dark.roughness = .9
	# Wood (booth tables, cutting boards, crates): long grain, a little varnish sheen.
	var wood: StandardMaterial3D = kitchen.get("wood")
	if wood: wood_grain(wood)
	var ivory: StandardMaterial3D = kitchen.get("ivory")
	if ivory: ivory.metallic_specular = .6 # glazed tile and plates catch the lamps
	appliance_detail(kitchen)
	equipment_detail(kitchen)
	station_signs(kitchen)
	# Heat-lamp warmth: same three lamps, a little stronger and longer, so the line pools warm against the cool fill.
	for l in kitchen.find_children("*", "OmniLight3D", true, false):
		var lamp := l as OmniLight3D
		if lamp.light_color.is_equal_approx(Color("#ffc381")):
			lamp.light_energy = 1.75; lamp.omni_range = 4.6; lamp.omni_attenuation = 1.2

static func _grey(v: float) -> Color: return Color(v, v, v)

## Pre-baked textures (imported PNGs with mipmaps) live in res://wrr_tex/, staged from art/kitchen_tex/ by
## prepare_full_day.sh, so a phone loads them instead of building ~180k pixels at kitchen load (~110 ms desktop).
## If a PNG is missing, the same image is built here, so the look never depends on the bake.
const TEX_DIR := "res://wrr_tex/"
const GROUPS := ["floor1", "floor2", "plaster", "vinyl", "wood"]
static var _built := {}

static func images(group: String) -> Dictionary:
	match group:
		"floor1": return floor_images(1)
		"floor2": return floor_images(2)
		"plaster": return plaster_images()
		"vinyl": return vinyl_images()
		"wood": return wood_images()
	return {}

## {"albedo": Texture2D, "rough": Texture2D (if the group has one)}.
static func textures(group: String) -> Dictionary:
	if _built.has(group): return _built[group]
	var out := {}
	var made := {}
	for part in ["albedo", "rough"]:
		var path := "%s%s_%s.png" % [TEX_DIR, group, part]
		if ResourceLoader.exists(path): out[part] = load(path); continue
		if made.is_empty(): made = images(group)
		if made.has(part):
			var img: Image = made[part]; img.generate_mipmaps(); out[part] = ImageTexture.create_from_image(img)
	_built[group] = out
	return out

## Write every group's images as PNGs (bake_textures.gd calls this).
static func bake(dir: String) -> PackedStringArray:
	var written := PackedStringArray()
	DirAccess.make_dir_recursive_absolute(dir)
	for group in GROUPS:
		var made := images(group)
		for part in made:
			var path := "%s/%s_%s.png" % [dir, group, part]
			(made[part] as Image).save_png(path); written.append(path)
	return written

## Quarry tile: worn face, darker bevelled edge and grout shadow, scuffs and chips. 2x2 tiles per texture so
## neighbours differ; world-space triplanar at 0.5 m per tile, lined up with the builder's 0.5 m grid.
static func floor_tile(m: StandardMaterial3D, seed_value: int, base: Color) -> void:
	var t := textures("floor%d" % seed_value)
	m.albedo_color = base
	m.albedo_texture = t.albedo
	m.roughness_texture = t.rough; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness = 1.0
	m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3(1, 1, 1)
	m.uv1_offset = Vector3.ZERO

static func floor_images(seed_value: int) -> Dictionary:
	var size := 256; var cell := size / 2
	var rng := RandomNumberGenerator.new(); rng.seed = 700 + seed_value
	var noise := FastNoiseLite.new(); noise.seed = 700 + seed_value; noise.frequency = .02
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rough := Image.create(size, size, false, Image.FORMAT_L8)
	for y in size:
		for x in size:
			var lx := x % cell; var ly := y % cell
			var edge := minf(minf(lx, cell - 1 - lx), minf(ly, cell - 1 - ly))
			var bevel := clampf(edge / 9.0, 0.0, 1.0)
			var n := noise.get_noise_2d(x, y)
			var v := .86 + n * .08 + rng.randf_range(-.025, .025)
			v *= lerpf(.62, 1.0, bevel * bevel)
			if edge < 1.5: v *= .55 # grout shadow
			img.set_pixel(x, y, _grey(clampf(v, 0.0, 1.0)))
			rough.set_pixel(x, y, _grey(clampf(.6 + (1.0 - bevel) * .3 - n * .1, 0.0, 1.0)))
	# Scuffs (shoe drags), a few chips and a grease bloom per tile.
	for t in 4:
		var o := Vector2i((t % 2) * cell, (t / 2) * cell)
		for s in rng.randi_range(4, 8):
			var p := Vector2(rng.randf_range(12, cell - 12), rng.randf_range(12, cell - 12)); var a := rng.randf_range(-.4, .4)
			for k in rng.randi_range(10, 34):
				var q := p + Vector2(cos(a), sin(a)) * k
				if q.x > 6 and q.y > 6 and q.x < cell - 6 and q.y < cell - 6:
					var px := o + Vector2i(q)
					img.set_pixel(px.x, px.y, img.get_pixel(px.x, px.y).darkened(.16))
		for s in rng.randi_range(1, 3):
			var c := Vector2i(rng.randi_range(3, 8) if rng.randf() < .5 else rng.randi_range(cell - 9, cell - 4), rng.randi_range(8, cell - 8))
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var px := o + c + Vector2i(dx, dy); img.set_pixel(px.x, px.y, img.get_pixel(px.x, px.y).darkened(.3))
		var g := Vector2(rng.randf_range(30, cell - 30), rng.randf_range(30, cell - 30)); var gr := rng.randf_range(14, 26)
		for dy in range(-int(gr), int(gr)):
			for dx in range(-int(gr), int(gr)):
				var d := Vector2(dx, dy).length() / gr
				if d < 1.0:
					var px := o + Vector2i(g) + Vector2i(dx, dy)
					img.set_pixel(px.x, px.y, img.get_pixel(px.x, px.y).darkened(.1 * (1.0 - d)))
					rough.set_pixel(px.x, px.y, _grey(rough.get_pixel(px.x, px.y).r * (.7 + .3 * d)))
	return {"albedo": img, "rough": rough}

## Back-of-house plaster: a cooler tone with soft cloudy water stains and fine grit.
static func plaster(m: StandardMaterial3D) -> void:
	m.albedo_color = Color("#7a6f68")
	m.albedo_texture = textures("plaster").albedo
	m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3(.6, .6, .6)

static func plaster_images() -> Dictionary:
	var size := 128
	var noise := FastNoiseLite.new(); noise.seed = 811; noise.frequency = .05
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var n := noise.get_noise_2d(x, y); var fine := noise.get_noise_2d(x * 6.0, y * 6.0)
			img.set_pixel(x, y, _grey(clampf(.9 + n * .07 + fine * .03 - smoothstep(.25, .6, n) * .08, 0.0, 1.0)))
	return {"albedo": img}

## Diner booth vinyl: soft creases and seat wear, with a glossy, slightly patchy sheen under the pendants.
static func vinyl(m: StandardMaterial3D) -> void:
	var t := textures("vinyl")
	m.albedo_color = Color("#7a2e29")
	m.albedo_texture = t.albedo
	m.roughness_texture = t.rough; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness = 1.0; m.metallic_specular = .7
	m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3(.8, .8, .8)

static func vinyl_images() -> Dictionary:
	var size := 128
	var noise := FastNoiseLite.new(); noise.seed = 933; noise.frequency = .03
	var crease := FastNoiseLite.new(); crease.seed = 934; crease.frequency = .09; crease.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rough := Image.create(size, size, false, Image.FORMAT_L8)
	for y in size:
		for x in size:
			var n := noise.get_noise_2d(x, y); var c := crease.get_noise_2d(x * 1.6, y)
			var v := clampf(.95 + n * .06 - maxf(0.0, c - .55) * .5, 0.0, 1.0)
			img.set_pixel(x, y, _grey(v))
			rough.set_pixel(x, y, _grey(clampf(.34 + n * .14 + maxf(0.0, c - .55) * .4, 0.0, 1.0)))
	return {"albedo": img, "rough": rough}

## Varnished wood: long grain streaks with a few knots; triplanar so tables and boards both pick it up.
static func wood_grain(m: StandardMaterial3D) -> void:
	m.albedo_texture = textures("wood").albedo
	m.roughness = .55; m.metallic_specular = .55
	m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3(.9, 3.6, .9)

static func wood_images() -> Dictionary:
	var w := 256; var h := 64
	var noise := FastNoiseLite.new(); noise.seed = 955; noise.frequency = .02
	var rng := RandomNumberGenerator.new(); rng.seed = 955
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var knots: Array = []
	for i in 3: knots.append(Vector2(rng.randf() * w, rng.randf() * h))
	for y in h:
		for x in w:
			var warp := noise.get_noise_2d(x * .4, y * 2.0) * 6.0
			for k in knots:
				var d := Vector2(x, y).distance_to(k)
				if d < 14.0: warp += (14.0 - d) * .6 * signf(y - k.y)
			var ring := sin((y + warp) * .9) * .5 + .5
			var v := .82 + ring * .14 + noise.get_noise_2d(x, y * 4.0) * .05 + rng.randf_range(-.015, .015)
			img.set_pixel(x, y, _grey(clampf(v, 0.0, 1.0)))
	return {"albedo": img}

## Appliance detail: surface-mounted parts only (nothing moves, nothing collides), batched per material.
static func appliance_detail(kitchen: Node3D) -> void:
	var steel: StandardMaterial3D = kitchen.get("steel"); var dark: StandardMaterial3D = kitchen.get("dark"); var red: StandardMaterial3D = kitchen.get("red")
	if steel == null or dark == null or red == null or not kitchen.has_method("box") or not kitchen.has_method("batch_static"): return
	var g := Node3D.new(); g.name = "ArtApplianceDetail"; kitchen.add_child(g)
	# Walk-in style cooler on the rear wall (centre 4.78, 1.07, -2.93; 1.14 x 2.14 x 1.02, front face z -2.42).
	var fz := -2.405; var fx := 4.78
	for door in [[.08, 1.0], [1.08, 2.08]]: # gasket outline per door
		var y0: float = door[0]; var y1: float = door[1]
		kitchen.box(g, Vector3(fx, y0 + .01, fz), Vector3(1.06, .014, .012), dark)
		kitchen.box(g, Vector3(fx, y1 - .01, fz), Vector3(1.06, .014, .012), dark)
		for dx in [-.525, .525]: kitchen.box(g, Vector3(fx + dx, (y0 + y1) * .5, fz), Vector3(.014, y1 - y0, .012), dark)
	for y in [.78, 1.55]: # chrome bar pulls on stand-offs, in front of the old dark grips
		kitchen.cylinder(g, Vector3(4.33, y, -2.32), .017, .42, steel)
		for dy in [-.18, .18]: kitchen.box(g, Vector3(4.33, y + dy, -2.36), Vector3(.03, .03, .08), steel)
	kitchen.box(g, Vector3(fx, 2.115, fz), Vector3(1.08, .05, .014), dark) # top vent grille
	for i in 9: kitchen.box(g, Vector3(fx - .44 + i * .11, 2.115, fz + .006), Vector3(.05, .03, .01), steel)
	kitchen.box(g, Vector3(5.12, 1.9, fz), Vector3(.16, .08, .014), dark) # temperature readout
	kitchen.box(g, Vector3(5.16, 1.9, fz + .006), Vector3(.035, .025, .008), red)
	kitchen.box(g, Vector3(fx, .05, fz), Vector3(1.08, .08, .014), dark) # kick plate with louvres
	for i in 3: kitchen.box(g, Vector3(fx, .025 + i * .022, fz + .008), Vector3(1.0, .006, .008), steel)
	# Line stations: centre x, centre z, cabinet width. Front face at z + .46.
	for st in [["grill", -4.35, -2.55, 1.65], ["fryer", -2.55, -2.55, 1.65], ["saute", -.7, -2.55, 1.8], ["cold", 1.8, -1.94, 2.4]]:
		var kind: String = st[0]; var x: float = st[1]; var z: float = st[2] + .465; var w: float = st[3]
		for dx in [-w * .5 + .015, w * .5 - .015]: kitchen.box(g, Vector3(x + dx, .55, z + .006), Vector3(.03, .84, .02), steel) # corner trim
		kitchen.box(g, Vector3(x, .135, z - .07), Vector3(w - .16, .1, .012), dark) # louvred kick front
		for i in 3: kitchen.box(g, Vector3(x, .1 + i * .03, z - .062), Vector3(w - .22, .008, .008), steel)
		for dx in [-w * .5 + .06, w * .5 - .06]: # rivets along the top lip
			for dy in [0.0]: kitchen.box(g, Vector3(x + dx, .965, z + .045), Vector3(.018, .018, .01), dark)
		match kind:
			"grill", "fryer":
				kitchen.box(g, Vector3(x, .885, z + .01), Vector3(w - .14, .1, .014), dark) # control panel strip
				var n := 4 if kind == "grill" else 2
				for i in n:
					var kx := x - (w - .4) * .5 + i * (w - .4) / maxf(1.0, n - 1)
					var knob = kitchen.cylinder(g, Vector3(kx, .885, z + .035), .036, .035, steel); knob.rotation.x = PI / 2
					kitchen.box(g, Vector3(kx, .905, z + .055), Vector3(.008, .022, .006), red) # pointer
				if kind == "grill":
					kitchen.box(g, Vector3(x, 1.06, z - .02), Vector3(w - .2, .035, .05), dark) # grease trough lip
				else:
					kitchen.box(g, Vector3(x, .885, z + .03), Vector3(.12, .05, .012), red) # thermostat face
					for dx in [-.39, .39]: kitchen.box(g, Vector3(x + dx, .7, z + .03), Vector3(.1, .025, .03), red) # drain valve handles
			"saute":
				kitchen.box(g, Vector3(x, .92, z + .005), Vector3(w - .14, .11, .012), dark) # plate behind the existing knobs
			"cold":
				kitchen.box(g, Vector3(x + w * .5 - .22, .885, z + .01), Vector3(.2, .07, .014), dark) # cooler readout
				kitchen.box(g, Vector3(x + w * .5 - .17, .885, z + .018), Vector3(.05, .025, .008), red)
	kitchen.batch_static(g)

## Station signs (GRILL, FRYER, SAUTÉ, COLD PREP, PASS): the builder's Label3D on its dark board, made readable at
## 360x800 with the game's display face, a larger size that still fits each board, warm cream text and a dark outline.
## Same nodes, positions and boards; draw-only.
static func station_signs(kitchen: Node3D) -> void:
	const FACE := "res://assets/fonts/Baloo2-ExtraBold.ttf" # the HUD's display face (ui_style.gd)
	var face: Font = load(FACE) if ResourceLoader.exists(FACE) else null
	for n in kitchen.find_children("*", "Label3D", true, false):
		var l := n as Label3D
		if face: l.font = face
		l.font_size = 56
		l.modulate = Color("#ffe7b8")
		l.outline_size = 10
		l.outline_modulate = Color("#1a1210")


## WRR-ART-002 (Duff's phone check, Dec 2): the generic prep counter, dish sink and rear-wall shelving brought up to the
## cooler/fryer detail level. Same rules as appliance_detail(): surface-mounted parts from the builder's own box/cylinder
## helpers, batched into one mesh per existing material, no colliders, lights, transforms or interactables. Built at the
## fixed world spots the builder and day_scene.gd use (cold prep 1.8,-1.94; dish sink -4.85,-0.1; shelves 2.75,-3.12),
## so neither file changes. Nothing sits on the floor or in a walking path.
static func equipment_detail(kitchen: Node3D) -> void:
	var steel: StandardMaterial3D = kitchen.get("steel"); var dark: StandardMaterial3D = kitchen.get("dark")
	var red: StandardMaterial3D = kitchen.get("red"); var ivory: StandardMaterial3D = kitchen.get("ivory")
	var wood: StandardMaterial3D = kitchen.get("wood"); var green: StandardMaterial3D = kitchen.get("green")
	if steel == null or dark == null or red == null or ivory == null or wood == null or green == null: return
	if not kitchen.has_method("box") or not kitchen.has_method("cylinder") or not kitchen.has_method("batch_static"): return
	var g := Node3D.new(); g.name = "ArtEquipmentDetail"; kitchen.add_child(g)
	# --- Dish sink (day_scene.gd: base unit .75 wide at -4.85,-0.1; dark basin top y 1.10; faucet post z -0.43).
	var sx := -4.85; var sz := -.1
	for e in [[0, .29, .62, .04], [0, -.29, .62, .04]]: kitchen.box(g, Vector3(sx + e[0], 1.105, sz + e[1]), Vector3(e[2], .022, e[3]), steel) # basin rim
	for dx in [-.29, .29]: kitchen.box(g, Vector3(sx + dx, 1.105, sz), Vector3(.04, .022, .62), steel)
	kitchen.cylinder(g, Vector3(sx, 1.103, sz + .02), .045, .006, steel) # drain
	kitchen.cylinder(g, Vector3(sx, 1.104, sz + .02), .022, .006, dark)
	kitchen.box(g, Vector3(sx, 1.21, sz - .44), Vector3(.75, .32, .025), steel) # splash guard
	kitchen.box(g, Vector3(sx, 1.375, sz - .425), Vector3(.75, .02, .05), steel) # its rolled top edge
	kitchen.box(g, Vector3(sx, 1.41, sz - .31), Vector3(.032, .032, .26), steel) # gooseneck spout
	kitchen.box(g, Vector3(sx, 1.37, sz - .185), Vector3(.03, .08, .03), steel)
	for h in [[-.12, red], [.12, dark]]: # hot / cold wrist handles
		kitchen.box(g, Vector3(sx + h[0], 1.15, sz - .42), Vector3(.03, .03, .06), steel)
		kitchen.box(g, Vector3(sx + h[0], 1.17, sz - .38), Vector3(.025, .025, .09), h[1])
	kitchen.cylinder(g, Vector3(sx - .26, 1.52, sz - .4), .012, .8, steel) # pre-rinse riser
	for i in 7: kitchen.cylinder(g, Vector3(sx - .26, 1.4 + i * .035, sz - .4), .03, .014, dark) # its spring coil
	kitchen.box(g, Vector3(sx - .2, 1.88, sz - .4), Vector3(.14, .02, .02), steel) # sprayer arm and head
	kitchen.cylinder(g, Vector3(sx - .13, 1.84, sz - .4), .03, .07, dark)
	kitchen.box(g, Vector3(sx + .25, 1.12, sz + .32), Vector3(.18, .012, .1), green) # scrub pad
	# --- Cold prep (builder: station at 1.8,-1.94, back rail top y 1.18, cutting board top y 1.09 at 1.4,-1.72).
	var cx := 1.8; var cz := -1.94
	for dx in [-1.12, 1.12]: kitchen.box(g, Vector3(cx + dx, 1.3, cz - .4), Vector3(.03, .24, .03), steel) # over-shelf posts
	kitchen.box(g, Vector3(cx, 1.42, cz - .39), Vector3(2.3, .025, .2), steel) # over-shelf
	kitchen.box(g, Vector3(cx, 1.44, cz - .29), Vector3(2.3, .02, .012), steel) # its front lip
	for i in 6: # deli quarts with tape labels, two squeeze bottles
		var qx := cx - .95 + i * .2
		kitchen.cylinder(g, Vector3(qx, 1.49, cz - .4), .055, .11, ivory)
		kitchen.cylinder(g, Vector3(qx, 1.55, cz - .4), .058, .012, [red, green, red, ivory, green, red][i])
		kitchen.box(g, Vector3(qx, 1.48, cz - .345), Vector3(.06, .025, .004), wood)
	for bx in [.55, .7]:
		kitchen.cylinder(g, Vector3(cx + bx, 1.5, cz - .4), .03, .14, red if bx < .6 else ivory)
		kitchen.cylinder(g, Vector3(cx + bx, 1.59, cz - .4), .012, .04, dark)
	kitchen.box(g, Vector3(cx + .95, 1.48, cz - .4), Vector3(.18, .1, .12), dark) # plastic-wrap box
	kitchen.box(g, Vector3(cx + .95, 1.53, cz - .345), Vector3(.18, .012, .012), red)
	kitchen.box(g, Vector3(cx, 1.15, cz - .065), Vector3(2.1, .025, .02), steel) # ticket rail on the rail front
	for t in [[-.7, .02], [-.45, -.04], [.35, .03]]:
		kitchen.box(g, Vector3(cx + t[0], 1.1, cz - .055), Vector3(.1, .11, .004), ivory)
		kitchen.box(g, Vector3(cx + t[0], 1.12, cz - .052), Vector3(.07, .008, .002), dark)
	var bxz := Vector3(1.4, 1.094, -1.72) # knife scoring on the cutting board, then a chef's knife
	for i in 5: kitchen.box(g, bxz + Vector3(-.25 + i * .12, 0, -.05 + (i % 2) * .08), Vector3(.14, .002, .006), wood)
	var blade = kitchen.box(g, bxz + Vector3(.1, .006, .1), Vector3(.26, .006, .045), steel); blade.rotation.y = -.35
	var grip = kitchen.box(g, bxz + Vector3(.3, .012, .17), Vector3(.11, .02, .032), dark); grip.rotation.y = -.35
	kitchen.box(g, Vector3(cx - .85, 1.045, cz + .44), Vector3(.24, .01, .1), ivory) # side towel over the front edge
	kitchen.box(g, Vector3(cx - .85, .95, cz + .495), Vector3(.24, .18, .01), ivory)
	for dy in [.9, .97]: kitchen.box(g, Vector3(cx - .85, dy, cz + .501), Vector3(.24, .012, .004), red)
	# --- Rear-wall shelving (builder: x 1.6-3.9, z -3.395..-2.845, shelves at y 1.75 and 2.4, tubs x 1.9-3.42).
	for y in [1.75, 2.4]:
		kitchen.box(g, Vector3(2.75, y + .05, -2.85), Vector3(2.3, .03, .02), steel) # front wire lip
		for i in 12: kitchen.box(g, Vector3(1.65 + i * .2, y + .04, -3.12), Vector3(.012, .012, .52), steel) # wire deck
		for bx in [1.75, 3.75]: # wall brackets
			kitchen.box(g, Vector3(bx, y - .14, -3.37), Vector3(.03, .22, .03), dark)
			var brace = kitchen.box(g, Vector3(bx, y - .09, -3.22), Vector3(.025, .025, .34), dark); brace.rotation.x = -.5
		for i in 5: # red lids and date tape turn the plain stacks into lidded tubs
			kitchen.cylinder(g, Vector3(1.9 + i * .38, y + .225, -3.08), .136, .025, red if y < 2 else green)
			kitchen.box(g, Vector3(1.9 + i * .38, y + .14, -2.95), Vector3(.1, .03, .004), wood)
	for dx in [1.62, 3.88]: kitchen.box(g, Vector3(dx, 2.08, -2.86), Vector3(.025, .76, .025), steel) # uprights
	for i in 5: kitchen.box(g, Vector3(3.7, 1.8 + i * .03, -3.1), Vector3(.34, .012, .44), steel) # sheet pans
	for i in 3: # cans
		kitchen.cylinder(g, Vector3(1.7, 2.46 + i * .0, -3.25 + i * .14), .055, .12, steel)
		kitchen.cylinder(g, Vector3(1.7, 2.46, -3.25 + i * .14), .057, .05, red)
	for n in g.find_children("*", "MeshInstance3D", true, false): # small parts: 12-sided cylinders keep the triangle cost down
		var cyl := (n as MeshInstance3D).mesh as CylinderMesh
		if cyl: cyl.radial_segments = 12; cyl.rings = 1
	kitchen.batch_static(g)
