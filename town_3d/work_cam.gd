extends Control
## The 3D side of a station: Duff does the job at the real equipment while the station panel takes the taps.
## It only WATCHES the six stations (their public state: stage, cook, plated, misses, burns...). It never
## calls into them and never changes a rule, a timing or a touch target, so every grade comes from the same
## inputs as before.
##
## Two parts:
##  - the work itself, always on: authored work clips on Duff's real rig (models/work_clips.res, built in
##    Blender by art/work_clips/) and real 3D food on the equipment (models/wrr_food3d.glb, art/food3d/);
##  - the "Kitchen cam" picture, a setting: a second camera on that work, shown beside the panel in the
##    screen space a phone has beyond 16:9. Off (the default outside review builds) every station panel
##    keeps exactly its reviewed rectangle.
const CLIPS := "res://models/work_clips.res"
const FOOD := "res://models/wrr_food3d.glb"
const MIN_SLACK := 120.0 # logical px beyond the 16:9 layout; under this the picture would be a sliver
const MAX_BAND := 300.0
const MAX_COLUMN := 330.0
const LOOPS := ["work_idle","grill_tend","fry_wait","scrub","rinse","think"]
const BLEND := .18

## Where Duff works and where the picture is taken from, per station (world metres; kitchen builders'
## station origins). "push" moves only his drawn body toward the equipment; the player body, its saved
## position and its collisions stay on the reviewed spot.
const SPEC := {
	"grill": {"yaw": 0.0, "push": .13,
		"wide": [Vector3(-4.05, 1.62, -3.30), Vector3(-4.40, 1.30, -2.10), 40.0],
		"tall": [Vector3(-3.75, 2.05, -3.15), Vector3(-4.25, 1.18, -2.20), 60.0]},
	"fryer": {"yaw": 0.0, "push": .13,
		"wide": [Vector3(-2.85, 1.62, -3.30), Vector3(-2.50, 1.30, -2.10), 40.0],
		"tall": [Vector3(-2.02, 2.05, -3.15), Vector3(-2.48, 1.18, -2.20), 60.0]},
	"wash": {"yaw": PI / 2, "push": .15,
		"wide": [Vector3(-5.36, 1.52, .62), Vector3(-4.42, 1.28, -.16), 37.0],
		"tall": [Vector3(-5.38, 1.75, .42), Vector3(-4.50, 1.22, -.12), 58.0]},
	"prep": {"yaw": 0.0, "push": .14,
		"wide": [Vector3(3.0, 1.58, -2.10), Vector3(1.80, 1.38, -1.20), 40.0],
		"tall": [Vector3(.85, 1.95, -2.15), Vector3(1.75, 1.22, -1.35), 58.0]},
	"salad": {"yaw": 0.0, "push": .14,
		"wide": [Vector3(3.0, 1.58, -2.10), Vector3(1.80, 1.38, -1.20), 40.0],
		"tall": [Vector3(2.75, 1.95, -2.15), Vector3(1.85, 1.22, -1.35), 58.0]},
	"pass": {"yaw": PI, "push": .12,
		"wide": [Vector3(3.62, 1.50, 3.02), Vector3(2.92, 1.30, 1.50), 37.0],
		"tall": [Vector3(3.50, 1.52, 3.05), Vector3(3.0, 1.34, 1.55), 50.0]},
}
const GRILL_AT := Vector3(-4.35, 0, -2.55)
const FRYER_AT := Vector3(-2.55, 0, -2.55)
const SINK_AT := Vector3(-4.85, 0, -.1)
const PREP_AT := Vector3(1.8, 0, -1.94)
const GRATE_Y := 1.136
const RAW_TINT := Color(.80, .66, .60) # the raw face greys as the underside cooks
const FRY_RAW := Color(1.0, .97, .84)
const FRY_GOLD := Color(1.0, .74, .30)
const FRY_BURNT := Color(.42, .26, .12)

var day: Node3D
var view: SubViewport
var box: TextureRect
var frame: Panel
var cam: Camera3D
var props: Node3D
var meshes := {} # name -> [Mesh, Transform3D of child parts]
var ready_ok := false
var id := ""
var loop_clip := ""
var clip := ""
var busy := 0.0
var seen := {} # last watched values of the open station
var move := {} # running prop moves: key -> {node, from, to, t, dur, arc, spin}
var enabled := false
var picture := Rect2()
var line_sig: Array = []
var toss_left := 0.0
var stand := Vector3.ZERO # where the body works, relative to the walked position
var cheer := false # the job just finished: he reacts once his hands are free
var fry_shown := FRY_RAW # colour of the fries in the basket on the last step
var basket_empty := false # just plated: the basket rides back to the rack empty
const STEP_SPEED := 4.0 # m/s, the body easing to and from its working spot

# --- props -----------------------------------------------------------------------------------------
var patty: Node3D
var patty_parts := {}
var tray_raw: Array = []
var grill_plates: Array = [] # [plate, bun_bottom, patty_done, bun_top]
var basket: Node3D
var basket_fries: MeshInstance3D
var fry_plates: Array = [] # [plate, fries]
var sink_plate: Node3D
var sink_plate_parts := {}
var racked: Array = []
var bowl: Node3D
var bowl_greens: MeshInstance3D
var bowls_done: Array = []
var spatula: Node3D
var sponge: Node3D

func setup(owner_day: Node3D) -> void:
	day = owner_day
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame = Panel.new(); frame.name = "Frame"; frame.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(frame)
	var st := StyleBoxFlat.new(); st.bg_color = Color("#14100e"); st.border_color = Color("#b08a4f"); st.set_border_width_all(2); st.set_corner_radius_all(10)
	frame.add_theme_stylebox_override("panel", st)
	view = SubViewport.new(); view.name = "View"; view.own_world_3d = false; view.handle_input_locally = false; view.gui_disable_input = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED; view.msaa_3d = Viewport.MSAA_DISABLED; view.positional_shadow_atlas_size = 0
	add_child(view)
	box = TextureRect.new(); box.name = "Picture"; box.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; box.stretch_mode = TextureRect.STRETCH_SCALE
	box.texture = view.get_texture(); add_child(box)
	cam = Camera3D.new(); cam.name = "WorkCamera"; cam.near = .08; cam.far = 30.0; view.add_child(cam); cam.current = true
	hide()
	ready_ok = ResourceLoader.exists(CLIPS) and ResourceLoader.exists(FOOD)

## Late half of setup: needs the kitchen and Duff's kitchen body, which exist once the shift reaches work.
func ensure_world() -> bool:
	if not ready_ok or not day.kitchen or not day.actor: return false
	var player: AnimationPlayer = day.actor.player
	if not player.has_animation_library("work"):
		var lib: AnimationLibrary = (load(CLIPS) as AnimationLibrary).duplicate(true)
		var sk: Skeleton3D = day.actor.skeleton
		var rest: Vector3 = sk.get_bone_rest(sk.find_bone("Hips")).origin
		for c in lib.get_animation_list():
			var a := lib.get_animation(c)
			a.loop_mode = Animation.LOOP_LINEAR if c in LOOPS else Animation.LOOP_NONE
			for t in a.get_track_count():
				# Hip travel is stored as an offset from the authoring rest; this body's own rest goes back on.
				if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
					for k in a.track_get_key_count(t): a.track_set_key_value(t, k, (a.track_get_key_value(t, k) as Vector3) + rest)
		player.add_animation_library("work", lib)
	if props and is_instance_valid(props): return true
	var scene: Node3D = (load(FOOD) as PackedScene).instantiate()
	for m in scene.find_children("*", "MeshInstance3D", true, false):
		meshes[String(m.name)] = m
	props = Node3D.new(); props.name = "WorkProps"; day.kitchen.add_child(props)
	build_props()
	scene.queue_free()
	return true

func piece(kind: String, parent: Node3D = null, own_material := false) -> MeshInstance3D:
	var src: MeshInstance3D = meshes[kind]
	var n := MeshInstance3D.new(); n.name = kind; n.mesh = src.mesh
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if own_material: n.material_override = (src.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
	for c in src.get_children():
		if c is MeshInstance3D:
			var g := MeshInstance3D.new(); g.mesh = c.mesh; g.transform = c.transform; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(g)
	(parent if parent else props).add_child(n)
	return n

func slab(at: Vector3, size: Vector3, colour: Color, metallic := .9) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; n.mesh = b
	var m := StandardMaterial3D.new(); m.albedo_color = colour; m.metallic = metallic; m.roughness = .38; n.material_override = m
	n.position = at; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; props.add_child(n)
	return n

func tray_slot(i: int) -> Vector3: return GRILL_AT + Vector3(-.56, GRATE_Y + .034, .36 - i * .19)
func cook_spot() -> Vector3: return GRILL_AT + Vector3(.02, GRATE_Y + .004, .20)
func grill_plate_spot(i: int) -> Vector3: return GRILL_AT + Vector3(.58, GRATE_Y + .03, .34 - i * .30)
func rack_spot() -> Vector3: return FRYER_AT + Vector3(.39, 1.20, -.20)
func oil_spot() -> Vector3: return FRYER_AT + Vector3(.39, 1.035, -.04)
func drain_spot() -> Vector3: return FRYER_AT + Vector3(.39, 1.22, .02)
func fry_plate_spot(i: int) -> Vector3: return FRYER_AT + Vector3(-.39, 1.095, .26 - i * .30)
func basin_spot() -> Vector3: return SINK_AT + Vector3(.02, 1.16, .0)
func tap_spot() -> Vector3: return SINK_AT + Vector3(.0, 1.24, -.16)
func racked_spot(i: int) -> Vector3: return SINK_AT + Vector3(-.16 + i * .07, 1.18, .40)
func bowl_spot() -> Vector3: return PREP_AT + Vector3(.20, 1.037, .24)
func bowl_done_spot(i: int) -> Vector3: return PREP_AT + Vector3(.54 + i * .16, 1.157, .10 + i * .14)

func build_props() -> void:
	# Grill: landing boards at each end (raw on the left, plates on the right, as on the station panel).
	slab(GRILL_AT + Vector3(-.56, GRATE_Y + .012, .26), Vector3(.30, .022, .50), Color("#9aa0a3"))
	slab(GRILL_AT + Vector3(.58, GRATE_Y + .010, .19), Vector3(.34, .020, .66), Color("#9aa0a3"))
	for i in 2:
		tray_raw.append(piece("patty_raw")); tray_raw[i].position = tray_slot(i)
		var plate := piece("plate"); plate.position = grill_plate_spot(i)
		var bun := piece("bun_bottom", plate); bun.position = Vector3(-.035, .008, 0)
		var done := piece("patty_done", plate); done.position = Vector3(-.035, .032, 0)
		var top := piece("bun_top", plate); top.position = Vector3(.075, .028, .01); top.rotation = Vector3(0, .4, -.62)
		grill_plates.append([plate, bun, done, top])
	patty = Node3D.new(); patty.name = "WorkPatty"; props.add_child(patty)
	for kind in ["patty_raw", "patty_seared", "patty_burnt"]: patty_parts[kind] = piece(kind, patty, kind == "patty_raw")
	# Fryer: the working basket in the right well, plates on a cover board over the left one.
	slab(FRYER_AT + Vector3(-.39, 1.085, .11), Vector3(.60, .02, .66), Color("#9aa0a3"))
	basket = piece("basket"); basket.scale = Vector3.ONE * 1.7; basket_fries = piece("fries_basket", basket, true); basket_fries.position = Vector3(0, .008, 0)
	for i in 2:
		var plate := piece("plate"); plate.position = fry_plate_spot(i)
		var f := piece("fries_plate", plate, true); f.position = Vector3(0, .008, 0); (f.material_override as StandardMaterial3D).albedo_color = FRY_GOLD
		fry_plates.append([plate, f])
	# Dish pit: the plate in hand (dirty, then clean) and the clean ones standing in the rack.
	sink_plate = Node3D.new(); sink_plate.name = "WorkPlate"; props.add_child(sink_plate)
	for kind in ["plate_dirty", "plate"]: sink_plate_parts[kind] = piece(kind, sink_plate)
	slab(SINK_AT + Vector3(-.09, 1.05, .40), Vector3(.30, .03, .14), Color("#2a2c2e"), .2)
	for i in 3:
		var p := piece("plate"); p.position = racked_spot(i); p.rotation = Vector3(0, 0, PI / 2 - .22); racked.append(p)
	# Salad: the bowl being built, and the finished ones set down on the board to the right.
	bowl = piece("bowl"); bowl.position = bowl_spot(); bowl_greens = piece("greens", bowl); bowl_greens.position = Vector3(0, .012, 0)
	for i in 2:
		var b := piece("bowl"); b.position = bowl_done_spot(i); b.scale = Vector3.ONE * .82
		var g := piece("greens", b); g.position = Vector3(0, .016, 0)
		bowls_done.append(b)
	# In his hands.
	spatula = piece("spatula"); spatula.scale = Vector3.ONE * 1.25; sponge = piece("sponge")
	day.actor.attach("RightHand", spatula, Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(0, 7, 2)))
	day.actor.attach("RightHand", sponge, Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(-3, 9, 0)))
	# The kitchen outfit re-dresses every mesh under the body each time he walks in; these are tools, not him.
	for held in [spatula, sponge]:
		for m in [held] + held.get_children():
			if m is MeshInstance3D and m.mesh.get_surface_count() == 1: m.material_override = m.mesh.surface_get_material(0)
	spatula.hide(); sponge.hide()

# --- picture ----------------------------------------------------------------------------------------
## The space the picture takes from the station panels. Empty when the setting is off, when the screen has
## no room beyond 16:9, or when the art didn't load: then every panel keeps its reviewed rectangle.
func claim(sz: Vector2, portrait: bool, top: float, on: bool) -> Rect2:
	enabled = on and ready_ok
	picture = Rect2()
	if enabled:
		if portrait:
			var band := minf(sz.y - 960.0, MAX_BAND)
			if band >= MIN_SLACK: picture = Rect2(12, top, sz.x - 24, band - 8)
		else:
			var column := minf(sz.x - 960.0, MAX_COLUMN)
			if column >= MIN_SLACK: picture = Rect2(12, top, column - 8, sz.y - top - 12)
	position = picture.position; size = picture.size
	frame.position = Vector2.ZERO; frame.size = size
	box.position = Vector2(3, 3); box.size = Vector2(maxf(8, size.x - 6), maxf(8, size.y - 6))
	# Drawn at the phone's own pixels (capped at 2x the layout), not at layout size and blown up.
	var k := clampf(float(get_window().size.x) / maxf(1.0, sz.x), 1.0, 2.0)
	view.size = Vector2i(box.size * k)
	aim()
	if id != "": unveil()
	return picture

func unveil() -> void:
	visible = picture.has_area()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED

## Settings is open over the station: nothing to watch, nothing to draw.
func rest() -> void:
	hide(); view.render_target_update_mode = SubViewport.UPDATE_DISABLED

func showing() -> bool: return visible and picture.has_area()

func aim() -> void:
	if id == "" or not SPEC.has(id): return
	var shot: Array = SPEC[id]["wide" if picture.size.x >= picture.size.y else "tall"]
	cam.position = shot[0]; cam.look_at(shot[1]); cam.fov = shot[2]

# --- the work ---------------------------------------------------------------------------------------
func play(name: String, one_shot := false) -> void:
	var player: AnimationPlayer = day.actor.player
	if not player.has_animation("work/" + name): return
	if not one_shot and clip == name and busy <= 0.0 and day.actor.current == "work:" + name: return
	clip = name
	day.actor.current = "work:" + name # so the walk/idle call after the station blends back in
	player.speed_scale = 1.0
	player.play("work/" + name, BLEND)
	if one_shot: player.seek(0.0, true); busy = player.get_animation("work/" + name).length
	else: busy = 0.0

func act(name: String) -> void: play(name, true)

func send(key: String, node: Node3D, to: Vector3, dur := .42, arc := .10, spin := 0.0) -> void:
	move[key] = {"node": node, "from": node.position, "to": to, "t": 0.0, "dur": dur, "arc": arc, "spin": spin, "rot": node.rotation}

func run_moves(delta: float) -> void:
	for key in move.keys():
		var m: Dictionary = move[key]
		m.t = minf(1.0, m.t + delta / m.dur)
		var e: float = smoothstep(0.0, 1.0, m.t)
		var n: Node3D = m.node
		n.position = (m.from as Vector3).lerp(m.to, e) + Vector3(0, sin(e * PI) * m.arc, 0)
		if m.spin != 0.0: n.rotation = m.rot + Vector3(e * m.spin, 0, 0)
		if m.t >= 1.0:
			if m.spin != 0.0: n.rotation = m.rot
			move.erase(key)

## Called every physics step by the day scene. `station` is the open station's node, or null.
## Returns true while it is driving Duff's body (the day scene then leaves his clip alone).
func tick(delta: float, open_id: String, station) -> bool:
	if open_id == "" or station == null:
		var was_open := id != ""
		if was_open: leave()
		if day.actor and day.actor.position != Vector3.ZERO: day.actor.position = day.actor.position.move_toward(Vector3.ZERO, STEP_SPEED * delta)
		if not was_open and ((props != null and is_instance_valid(props)) or (day.in_kitchen and ensure_world())):
			var l = day.loop; var sig := [l.grill_plated, l.fryer_plated, l.salad_done, l.wash_racked, l.history.size()]
			if sig != line_sig: line_sig = sig; sync_products()
		return false
	if not ensure_world(): return false
	if open_id != id: enter(open_id, station)
	if not visible and picture.has_area(): unveil() # back from Settings
	day.actor.turn_to(SPEC[id].yaw)
	day.actor.position = day.actor.position.move_toward(stand, STEP_SPEED * delta)
	busy = maxf(0.0, busy - delta)
	if toss_left > 0.0:
		toss_left = maxf(0.0, toss_left - delta)
		if toss_left == 0.0: seen = {} # the burnt one is gone: re-seat the next from the station's state
	run_moves(delta)
	match id:
		"grill": watch_grill(station)
		"fryer": watch_fryer(station)
		"wash": watch_sink(station)
		"prep": watch_prep(station)
		"salad": watch_salad(station)
		"pass": watch_pass(station)
	if not String(day.actor.current).begins_with("work:"): busy = 0.0 # Settings put him at ease mid-move: straight back to the job
	if cheer and busy <= 0.0: cheer = false; act("react_good")
	if busy <= 0.0 and loop_clip != "": play(loop_clip)
	return true

func enter(open_id: String, station) -> void:
	id = open_id; seen = {}; move = {}; clip = ""; busy = 0.0; loop_clip = "work_idle"; toss_left = 0.0; cheer = false; basket_empty = false
	# He works from the station's own spot, a step in from where the walk is allowed to stop: the food and the
	# camera are placed for that spot, and a station opens from anywhere within reach of it.
	var yaw: float = SPEC[id].yaw
	var spot: Vector3 = day.DAY_SPOTS[id][1] - day.player.position if day.DAY_SPOTS.has(id) else Vector3.ZERO
	stand = Vector3(spot.x, 0, spot.z) + Vector3(-sin(yaw), 0, -cos(yaw)) * float(SPEC[id].push)
	spatula.visible = id == "grill"; sponge.visible = id == "wash"
	aim(); unveil()
	sync_products()

func leave() -> void:
	id = ""; move = {}; clip = ""; busy = 0.0; toss_left = 0.0; cheer = false
	hide(); view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if spatula: spatula.hide(); sponge.hide()
	if props and is_instance_valid(props): sync_products()

## Finished work stays out on the line for the rest of the shift (and clears with a new day).
func sync_products() -> void:
	var l = day.loop
	# A finished station clears its progress counter, so "done today" comes from the day's history.
	var burgers: int = 2 if l.history.has("grill") else l.grill_plated
	var fries_up: int = 2 if l.history.has("fryer") else l.fryer_plated
	var salads: int = 2 if l.history.has("salad") else l.salad_done
	var clean: int = 3 if l.history.has("wash") else l.wash_racked
	for i in 2:
		for n in grill_plates[i].slice(1): n.visible = burgers > i
		fry_plates[i][1].visible = fries_up > i
		bowls_done[i].visible = salads > i
		tray_raw[i].visible = i >= burgers + (1 if id == "grill" else 0)
	for i in 3: racked[i].visible = clean > i
	if id != "grill": patty.hide()
	if id != "wash": sink_plate.hide()
	if id != "salad": bowl.hide()
	if id != "fryer":
		basket.position = rack_spot(); basket.rotation = Vector3.ZERO
		(basket_fries.material_override as StandardMaterial3D).albedo_color = FRY_RAW
		basket_fries.visible = fries_up < 2

func changed(key: String, value) -> bool:
	var was = seen.get(key); seen[key] = value
	return was != null and was != value

func slips(station) -> void:
	var burnt: bool = "burns" in station and changed("burns", station.burns)
	if changed("misses", station.misses) or burnt: act("react_bad")
	if changed("completed", station.completed) and station.completed: cheer = true

func watch_grill(g) -> void:
	var first := seen.is_empty()
	var burnt: bool = seen.has("burns") and g.burns != seen.burns
	slips(g)
	var stage_changed := changed("stage", g.stage)
	var plated_changed := changed("plated", g.plated)
	if burnt: toss_left = .55; move.erase("patty"); patty.position = cook_spot(); patty.show(); for k in patty_parts: patty_parts[k].visible = k == "patty_burnt"
	if burnt: send("patty", patty, cook_spot() + Vector3(.1, .0, -.55), .5, .35)
	if toss_left > 0.0: return
	patty.visible = g.stage != g.Stage.DONE
	for i in 2: tray_raw[i].visible = i >= g.plated + 1
	if first or (stage_changed and g.stage == g.Stage.TRAY and not plated_changed):
		move.erase("patty")
		patty.position = tray_slot(g.plated) if g.stage == g.Stage.TRAY else cook_spot()
	show_patty("patty_raw" if g.stage in [g.Stage.TRAY, g.Stage.SIDE1] else "patty_seared")
	if stage_changed:
		match g.stage:
			g.Stage.SIDE1: act("place_down"); send("patty", patty, cook_spot(), .45, .16)
			g.Stage.SIDE2: act("grill_flip"); send("patty", patty, cook_spot(), .34, .17, PI)
	if plated_changed and g.plated > 0:
		act("plate_up")
		var plate: Array = grill_plates[g.plated - 1]
		for n in plate.slice(1): n.show()
		patty.position = tray_slot(g.plated) if g.plated < g.PATTIES else cook_spot()
	(patty_parts.patty_raw.material_override as StandardMaterial3D).albedo_color = Color.WHITE.lerp(RAW_TINT, clampf(g.cook, 0, 1) if g.stage == g.Stage.SIDE1 else 0.0)
	loop_clip = "grill_tend" if g.on_grill() else "work_idle"

func show_patty(kind: String) -> void:
	if move.has("patty") and float(move.patty.spin) > 0.0 and float(move.patty.t) < .5: return # mid-flip: old face still up
	for k in patty_parts: patty_parts[k].visible = k == kind

func watch_fryer(f) -> void:
	var first := seen.is_empty()
	var burnt: bool = seen.has("burns") and f.burns != seen.burns
	slips(f)
	var stage_changed := changed("stage", f.stage)
	var plated_changed := changed("plated", f.plated)
	# The station starts the next basket in the same step it plates or burns one, so the colour of what was
	# just cooked is the one shown a step ago, and it stays with the basket until the basket is back on the rack.
	var cooked := fry_shown
	var tint := FRY_RAW
	match f.stage:
		f.Stage.FRY: tint = FRY_RAW.lerp(FRY_GOLD, clampf(f.cook * 1.15, 0, 1))
		f.Stage.DRAIN, f.Stage.DONE: tint = FRY_GOLD.lerp(FRY_BURNT, clampf((f.fried - .8) * 3.0, 0, 1)) if f.fried > .8 else FRY_RAW.lerp(FRY_GOLD, clampf(f.fried * 1.15, 0, 1))
		f.Stage.RACK:
			if (stage_changed and not first) or move.has("basket"): tint = cooked
	if burnt: tint = FRY_BURNT
	if plated_changed and f.plated > 0 and not first: basket_empty = true
	elif f.stage != f.Stage.RACK or not move.has("basket"): basket_empty = false
	fry_shown = tint
	(basket_fries.material_override as StandardMaterial3D).albedo_color = tint
	basket_fries.visible = f.stage != f.Stage.DONE and not basket_empty
	if first:
		basket.position = rack_spot() if f.stage == f.Stage.RACK else oil_spot() if f.stage == f.Stage.FRY else drain_spot()
	if stage_changed and not burnt:
		match f.stage:
			f.Stage.FRY: act("fry_lower"); send("basket", basket, oil_spot(), .6, .0)
			f.Stage.DRAIN: act("fry_lift"); send("basket", basket, drain_spot(), .7, .0)
			f.Stage.RACK: send("basket", basket, rack_spot(), .5, .05)
	if plated_changed and f.plated > 0:
		act("plate_up"); fry_plates[f.plated - 1][1].show()
		(fry_plates[f.plated - 1][1].material_override as StandardMaterial3D).albedo_color = cooked if f.stage == f.Stage.RACK else tint
	if burnt: send("basket", basket, rack_spot(), .6, .08)
	basket.rotation = Vector3(.22 if f.stage == f.Stage.DRAIN else 0.0, 0, 0)
	loop_clip = "fry_wait" if f.stage == f.Stage.FRY else "work_idle"

func watch_sink(s) -> void:
	var first := seen.is_empty()
	slips(s)
	var step_changed := changed("step", s.step)
	var racked_changed := changed("racked", s.racked)
	sink_plate.visible = s.step != s.Step.DONE
	sink_plate_parts.plate_dirty.visible = s.step == s.Step.SCRUB
	sink_plate_parts.plate.visible = s.step != s.Step.SCRUB
	sink_plate.rotation = Vector3(0, 0, -.55)
	if first or (step_changed and s.step == s.Step.SCRUB): move.erase("plate"); sink_plate.position = basin_spot()
	if step_changed and s.step == s.Step.RINSE: send("plate", sink_plate, tap_spot(), .4, .05)
	if step_changed and s.step == s.Step.RACK: send("plate", sink_plate, basin_spot() + Vector3(0, .10, .12), .35, .03)
	if racked_changed and s.racked > 0: act("rack"); racked[mini(s.racked, 3) - 1].show()
	for i in 3: racked[i].visible = s.racked > i
	loop_clip = "scrub" if s.step == s.Step.SCRUB else "rinse" if s.step == s.Step.RINSE else "work_idle"

func watch_prep(p) -> void:
	slips_prep(p)
	if changed("swaps", p.swaps): act("stock")
	if changed("picked", p.selected) and p.selected >= 0: act("think")
	if changed("shelf", p.shelf) and not p.completed: act("place_down")
	loop_clip = "work_idle"

func slips_prep(p) -> void:
	if changed("completed", p.completed) and p.completed: cheer = true

func watch_salad(s) -> void:
	var first := seen.is_empty()
	slips(s)
	bowl.visible = not s.completed
	var n: int = s.added.size()
	if changed("added", n) and n > 0: act("toss")
	if changed("bowl", s.bowl) and s.bowl > 0:
		if not s.completed: act("place_down")
		bowls_done[mini(s.bowl, 2) - 1].show()
	if first: bowl_greens.scale = Vector3.ONE * .05
	var fill := clampf(n / 4.0, 0.0, 1.0)
	bowl_greens.visible = n > 0
	bowl_greens.scale = bowl_greens.scale.lerp(Vector3.ONE * lerpf(.45, .95, fill), .2)
	loop_clip = "work_idle"

func watch_pass(p) -> void:
	slips(p)
	var n: int = p.added.size()
	if changed("added", n) and n > 0: act("place_down")
	if changed("ringing", p.bell_t > 0.0) and p.bell_t > 0.0: act("bell")
	loop_clip = "work_idle"
