extends Node3D
## Isolated adapter around canonical apartment/rig + existing evening consequence model.
const Evening = preload("res://tools/after_work/evening.gd")
const Apartment = preload("res://zone_apartment.gd")
const Rig = preload("res://rig_actor.gd")
const Art = preload("res://porch_art.gd")
const UI = preload("res://scripts/ui_style.gd")
const START := Vector3(-2.2, 0, -.25)
const SPEED := 2.6
const SPOTS := {
	"eat": ["Fridge", Vector3(2.98, 0, -2.57)],
	"rest": ["Couch", Vector3(-1.0, 0, -1.85)],
	"bill": ["Bill tray", Vector3(-.06, 0, -1.05)],
	"chores": ["Laundry", Vector3(.55, 0, -2.04)],
	"social": ["Front door", Vector3(-3.42, 0, -1.0)],
	"bed": ["Bed", Vector3(-1.97, 0, 1.7)],
}
class ZoneAdapter:
	var game
	var doors: Array = []
	var uses: Array = []
	var spots: Dictionary = {}
	var people: Dictionary = {}
var look = null
var loop = Evening.new()
var storage_path := Evening.SAVE
var clock_seconds_per_minute := 4.0
var clock_accum := 0.0
var player: CharacterBody3D
var actor: Node3D
var room: Node3D
var camera: Camera3D
var hud: Control
var top: Label
var notice: Label
var prompt: Button
var save_button: Button
var reset_button: Button
var card: PanelContainer
var card_title: Label
var card_body: Label
var confirm: Button
var cancel: Button
var journal: PanelContainer
var journal_text: Label
var replay: Button
var nearest := ""
var pending := ""
var stick_id := -1
var stick_origin := Vector2.ZERO
var stick := Vector2.ZERO
var joy: Control
var marker: MeshInstance3D
var spot_label: Label3D
var joy_thumb: Panel
var evening_window: Texture2D
var morning_window: Texture2D
var contact_material: ShaderMaterial
var status := ""
var last_nearest := ""
var active := false
var room_environment: Environment
var key_light: DirectionalLight3D
var window_material: StandardMaterial3D
var morning_light := false
func _ready() -> void:
	UI.install()
	build_room()
	build_player()
	build_hud()
	loop.resume(storage_path)
	clock_accum = loop.resume_fraction * clock_seconds_per_minute
	await get_tree().physics_frame
	if loop.has_resume_position and free_position(loop.resume_position): player.position = loop.resume_position
	active = true
	refresh()
func _collider(label: String, at: Vector3, dimensions: Vector3, parent: Node3D = null) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.collision_layer = 1
	body.collision_mask = 2
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var hit := CollisionShape3D.new()
	hit.shape = shape
	body.add_child(hit)
	(parent if parent else self).add_child(body)
	body.position = at
func build_room() -> void:
	room = Node3D.new(); room.name = "CanonicalApartment"; add_child(room)
	var zones := ZoneAdapter.new(); zones.game = self
	Apartment.build(zones, room)
	for lamp in room.get_children():
		if lamp is OmniLight3D: lamp.light_energy *= .34
	apply_room_palette()
	var window: MeshInstance3D = room.get_node("Window")
	window_material = window.material_override
	morning_window = window_material.albedo_texture
	# A narrow view of the actual existing living-room painting, not substitute art.
	var painting: Texture2D = load("res://assets/art/bg_living_night.png")
	var img := painting.get_image()
	if img.is_compressed(): img.decompress()
	var w := img.get_width(); var h := img.get_height()
	evening_window = ImageTexture.create_from_image(img.get_region(Rect2i(roundi(w*.67),roundi(h*.16),roundi(w*.24),roundi(h*.24))))
	window_material.albedo_texture = evening_window; window_material.emission_texture = evening_window
	window_material.albedo_color = Color("#999db9"); window_material.emission = Color("#677da5"); window_material.emission_energy_multiplier = .18
	# Preview is fictional and solo; do not modify original apartment/rig files or introduce dialogue.
	for n in ["MadisonSpot", "BrittanySpot", "MadisonCollider", "BrittanyCollider", "PlayMat", "Bouncer", "BouncerCollider"]:
		var child := room.get_node_or_null(n)
		if child: room.remove_child(child); child.queue_free()
	# Same sculpture/material convention as the approved apartment, with a simple bed in the freed corner.
	var bed := Art.Sculpture.new()
	bed.box(Vector3(-3.0,.23,1.72), Vector3(1.25,.4,1.52), Color("#504238"))
	bed.box(Vector3(-3.0,.48,1.72), Vector3(1.2,.18,1.48), Color("#c5b9a3"))
	bed.box(Vector3(-3.0,.61,1.92), Vector3(1.17,.10,.86), Color("#746457"))
	bed.form(Vector3(-3.0,.65,1.18), Vector3(.42,.10,.20), Color("#d9cdb2"))
	bed.box(Vector3(-3.0,.7,.96), Vector3(1.25,.8,.08), Color("#594432"))
	bed.finish(room,"PreviewBed")
	_collider("BedCollider",Vector3(-3.0,.42,1.72),Vector3(1.25,.84,1.55),room)
	# Add a small readable paper tray to the existing coffee table.
	var tray := Art.Sculpture.new(); tray.box(Vector3(-.72,.47,-.91),Vector3(.28,.05,.20),Color("#5b4633")); tray.box(Vector3(-.72,.505,-.91),Vector3(.23,.015,.16),Color("#efe0ba")); tray.finish(room,"BillTray")
	var world := WorldEnvironment.new(); world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR; world.environment.background_color = Color("#211a1c")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; world.environment.ambient_light_color = Color("#c1b4ae"); world.environment.ambient_light_energy = .54
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	room_environment = world.environment
	add_child(world)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48,-28,0); sun.light_color = Color("#ead7c1"); sun.light_energy = .26; sun.shadow_enabled = false; add_child(sun); key_light = sun
	camera = Camera3D.new(); camera.projection = Camera3D.PROJECTION_ORTHOGONAL; camera.size = 6.0; add_child(camera); camera.position = Vector3(0,4.7,8.8); camera.look_at(Vector3(0,.65,-.35)); camera.current = true
	marker = MeshInstance3D.new(); var ring := TorusMesh.new(); ring.inner_radius = .29; ring.outer_radius = .33; ring.rings = 20; ring.ring_segments = 6; marker.mesh = ring
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color = Color("#e1b66b"); marker.material_override = mat; add_child(marker); marker.hide()
	spot_label = Label3D.new(); spot_label.font = UI.display; spot_label.font_size = 42; spot_label.pixel_size = .0068; spot_label.outline_size = 10; spot_label.modulate = Color("#f2d28c"); spot_label.outline_modulate = Color("#211a18"); spot_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; spot_label.no_depth_test = true; add_child(spot_label); spot_label.hide()
	add_contact_shadows()
func tint_mesh(name: String, color: Color) -> void:
	var mesh: MeshInstance3D = room.get_node(name)
	var mat: StandardMaterial3D = mesh.material_override.duplicate()
	mat.albedo_color = color; mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mesh.material_override = mat
func apply_room_palette() -> void:
	# Muted olive, worn wood and rust textile palette from the existing living-room painting.
	tint_mesh("Floor",Color("#69615b")); tint_mesh("BackWall",Color("#826f69")); tint_mesh("SideWalls",Color("#a29585"))
	tint_mesh("Couch",Color(.77,.76,.34)); tint_mesh("Rug",Color(.65,.57,.49)); tint_mesh("Kitchenette",Color(.83,.80,.74)); tint_mesh("Crib",Color(.78,.77,.72))
	var throw := Art.Sculpture.new(); var rust := Color("#8e4834"); var stripe := Color("#624339")
	throw.box(Vector3(-1.32,.97,-2.91),Vector3(.55,.035,.23),rust)
	throw.box(Vector3(-1.32,.77,-2.78),Vector3(.55,.37,.032),rust,Vector3(-.15,0,0))
	throw.box(Vector3(-1.32,.59,-2.53),Vector3(.55,.035,.48),rust)
	for x in [-1.50,-1.32,-1.14]:
		throw.box(Vector3(x,.994,-2.91),Vector3(.035,.015,.22),stripe)
		throw.box(Vector3(x,.614,-2.53),Vector3(.035,.015,.48),stripe)
	for z in [-2.69,-2.51,-2.36]:
		throw.box(Vector3(-1.32,.615,z),Vector3(.55,.014,.035),Color("#c17c49"))
	throw.finish(room,"WornThrow")
	var edging := Art.Sculpture.new()
	for x in [-2.13,.13]: edging.box(Vector3(x,.035,-1.1),Vector3(.04,.008,1.40),Color("#604b3e"))
	for z in [-1.80,-.40]: edging.box(Vector3(-1.0,.035,z),Vector3(2.26,.008,.04),Color("#604b3e"))
	edging.finish(room,"WornRugEdging")
func add_contact_shadows() -> void:
	# Same soft UV falloff approach as the porch; one batched static draw, no real-time shadow map.
	var shader := Shader.new(); shader.code = "shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never; void fragment(){float d=length(UV-.5)*2.; ALBEDO=vec3(.045,.032,.028); ALPHA=.48*(1.-smoothstep(.12,1.,d));}"
	contact_material = ShaderMaterial.new(); contact_material.shader = shader
	var plane := PlaneMesh.new(); plane.size = Vector2.ONE
	var multi := MultiMesh.new(); multi.transform_format = MultiMesh.TRANSFORM_3D; multi.mesh = plane; multi.instance_count = 5
	var places := [[Vector3(-1,.016,-2.65),Vector3(2.8,1,1.25)],[Vector3(-1,.036,-1.),Vector3(1.55,1,.94)],[Vector3(-3,.016,1.72),Vector3(1.7,1,1.85)],[Vector3(2.2,.016,.9),Vector3(1.45,1,1.2)],[Vector3(1.6,.016,-2.72),Vector3(1.7,1,.95)]]
	for i in places.size(): multi.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(places[i][1]),places[i][0]))
	var m := MultiMeshInstance3D.new(); m.multimesh = multi; m.material_override = contact_material; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; room.add_child(m)
func build_player() -> void:
	player = CharacterBody3D.new(); player.name = "DuffBody"; player.collision_layer = 2; player.collision_mask = 1; add_child(player)
	var shape := CapsuleShape3D.new(); shape.radius = .20; shape.height = 1.35
	var c := CollisionShape3D.new(); c.shape = shape; c.position.y = .675; player.add_child(c)
	player.position = START
	actor = Rig.make(player,"duff",1.7); actor.face(PI)
	var shadow := MeshInstance3D.new(); var plane := PlaneMesh.new(); plane.size = Vector2(1.0,.65); shadow.mesh = plane; shadow.material_override = contact_material; shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; player.add_child(shadow); shadow.position.y = .018
func free_position(p: Vector3) -> bool:
	if absf(p.x) > 4.0 or p.z < -3.0 or p.z > 2.45 or absf(p.y) > .1: return false
	var params := PhysicsShapeQueryParameters3D.new(); var shape := CapsuleShape3D.new(); shape.radius = .205; shape.height = 1.35; params.shape = shape; params.transform = Transform3D(Basis.IDENTITY,p + Vector3(0,.70,0)); params.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(params,1).is_empty()
func active_spots() -> Dictionary: return SPOTS
func nearest_spot() -> String:
	var found := ""; var best := .92
	for id in active_spots():
		var distance := Vector2(player.position.x-active_spots()[id][1].x,player.position.z-active_spots()[id][1].z).length()
		if distance < best: found = id; best = distance
	return found
func _physics_process(delta: float) -> void:
	if not active: return
	if not loop.state.finished and pending.is_empty():
		var direction := stick
		var keyboard := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		if keyboard.length() > .1: direction = keyboard.normalized()
		player.velocity.x = direction.x * SPEED; player.velocity.z = direction.y * SPEED; player.velocity.y = -1.5
		player.move_and_slide()
		if direction.length() > .1: actor.turn_to(atan2(-direction.x,-direction.y))
		update_locomotion(Vector2(player.get_real_velocity().x,player.get_real_velocity().z).length())
		nearest = nearest_spot()
		if nearest != last_nearest: last_nearest = nearest; refresh()
	else: update_locomotion(0)
	# Time continues even while a choice is being read; revalidate on every minute.
	if not loop.state.finished:
		clock_accum += delta
		while clock_accum >= clock_seconds_per_minute and not loop.state.finished:
			clock_accum -= clock_seconds_per_minute
			loop.elapse(1); checkpoint()
			if loop.state.minutes == 0: finish_evening()
			else: update_card(); refresh()
func update_locomotion(speed: float) -> void:
	actor.move_at(speed)
func _input(e: InputEvent) -> void:
	if not active: return
	if e is InputEventScreenTouch:
		if e.pressed and e.position.x < 220 and e.position.y > hud.size.y - 200 and pending.is_empty() and not loop.state.finished:
			stick_id = e.index; stick_origin = e.position; stick = Vector2.ZERO; update_stick_feedback(); get_viewport().set_input_as_handled()
		elif not e.pressed and e.index == stick_id:
			stick_id = -1; stick = Vector2.ZERO; update_stick_feedback(); checkpoint(); get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and e.index == stick_id:
		stick = ((e.position-stick_origin)/58.0).limit_length(1.0); update_stick_feedback(); get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_E: open_prompt()
		elif e.physical_keycode == KEY_ESCAPE: close_prompt()
func update_stick_feedback() -> void:
	if not joy_thumb: return
	joy_thumb.visible = stick_id >= 0 and pending.is_empty() and not loop.state.finished
	joy_thumb.position = Vector2(46,46) + stick * 42
func _notification(what: int) -> void:
	if active and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST]: checkpoint()
func checkpoint() -> void:
	status = "Saved" if loop.save(storage_path,player.position,clock_accum/clock_seconds_per_minute) else "Save unavailable"
func open_prompt() -> void:
	if not active or loop.state.finished or not pending.is_empty(): return
	nearest = nearest_spot(); if nearest.is_empty(): return
	pending = nearest; stick = Vector2.ZERO; stick_id = -1
	update_card(); refresh()
func update_card() -> void:
	if pending.is_empty() or pending == "reset": return
	if pending == "bed":
		card_title.text = "Bed • clock out again"; card_body.text = "%d min left   |   $0\nSleep now; unused time means more rest tomorrow.\nThe unpaid bills do not evaporate." % loop.state.minutes; confirm.text = "Sleep"; confirm.disabled = false
	else:
		var a: Dictionary = loop.action(pending); var reason: String = loop.reason(pending)
		card_title.text = "%s • %s" % [active_spots()[pending][0],a.title]
		card_body.text = "%d min   |   $%d\n%+d energy   |   %+d rapport\n%s" % [a.minutes,a.cash,a.energy,a.relationship,reason if reason != "" else a.quip]
		confirm.text = "Confirm" if reason.is_empty() else reason; confirm.disabled = not reason.is_empty()
func close_prompt() -> void:
	pending = ""; refresh()
func confirm_action() -> void:
	if pending == "reset":
		reset_preview()
		return
	if pending.is_empty(): return
	var id := pending; close_prompt()
	if id == "bed": finish_evening(); return
	if loop.choose(id):
		status = loop.state.last; checkpoint(); status = loop.state.last
		if loop.state.minutes == 0: finish_evening()
	refresh()
func finish_evening() -> void:
	pending = ""; stick = Vector2.ZERO; loop.finish(); checkpoint(); refresh()
func reset_preview() -> void:
	loop.reset(storage_path); player.position = START; player.velocity = Vector3.ZERO; clock_accum = 0; pending = ""; nearest = ""; last_nearest = ""; stick = Vector2.ZERO; stick_id = -1; status = "Fresh shift. Same feet. Walk to an object."; refresh()
func style(bg: Color, border: Color, radius := 9) -> StyleBoxFlat:
	var b := StyleBoxFlat.new(); b.bg_color = bg; b.border_color = border; b.set_border_width_all(2); b.set_corner_radius_all(radius); return b
func label(text: String, size: int, color := UI.CREAM) -> Label:
	var l := Label.new(); l.text = text; l.add_theme_font_override("font",UI.body); l.add_theme_font_size_override("font_size",size); l.add_theme_color_override("font_color",color); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
func button(text: String, callback: Callable) -> Button:
	var b := Button.new(); b.text = text; b.add_theme_font_override("font", UI.display); b.add_theme_font_size_override("font_size",22)
	b.add_theme_color_override("font_color",UI.CREAM); b.add_theme_color_override("font_disabled_color",Color("#b4a69c"))
	for mode in ["normal","hover","pressed","disabled","focus"]:
		b.add_theme_stylebox_override(mode,style(Color("#342a22") if mode == "normal" else Color("#493727") if mode in ["hover","pressed"] else Color("#292625") if mode == "disabled" else Color.TRANSPARENT, Color("#ca9c52") if mode != "disabled" else Color("#756653")))
	b.pressed.connect(callback); return b
func create_sheet() -> PanelContainer:
	var p := PanelContainer.new(); var box := style(Color("#211c19",.98),Color("#b08a4f")); box.content_margin_left = 20; box.content_margin_right = 20; box.content_margin_top = 14; box.content_margin_bottom = 14; p.add_theme_stylebox_override("panel",box); hud.add_child(p); return p
func build_hud() -> void:
	var layer := CanvasLayer.new(); add_child(layer)
	hud = Control.new(); layer.add_child(hud); hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := Panel.new(); bar.add_theme_stylebox_override("panel",style(Color("#201a18",.94),Color("#69513b"))); bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(bar); bar.name = "Bar"
	top = label("",22,UI.CREAM); bar.add_child(top); top.position = Vector2(15,12)
	save_button = button("Save",func(): checkpoint(); refresh()); hud.add_child(save_button)
	reset_button = button("Reset",func(): pending = "reset"; card_title.text = "Restart preview?"; card_body.text = "Only the fictional evening save is cleared."; confirm.text = "Restart"; confirm.disabled = false; refresh()); hud.add_child(reset_button)
	var n := Panel.new(); n.name = "NoticePanel"; n.add_theme_stylebox_override("panel",style(Color("#211c19",.88),Color("#69513b"))); n.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(n)
	notice = label("",18,UI.CREAM); notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; n.add_child(notice); notice.position = Vector2(12,8)
	joy = Panel.new(); joy.add_theme_stylebox_override("panel",style(Color("#2b211d",.55),Color("#b08a4f",.8),70)); joy.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(joy)
	var j := label("MOVE",18,UI.GOLD); joy.add_child(j); j.position = Vector2(43,55)
	joy_thumb = Panel.new(); joy_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE; joy_thumb.add_theme_stylebox_override("panel",style(Color("#a68048",.85),Color("#f2d28c"),24)); joy.add_child(joy_thumb); joy_thumb.size = Vector2(48,48); joy_thumb.hide()
	prompt = button("",open_prompt); hud.add_child(prompt)
	card = create_sheet(); var v := VBoxContainer.new(); v.add_theme_constant_override("separation",10); card.add_child(v)
	card_title = label("",25,UI.GOLD); v.add_child(card_title); card_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_body = label("",21); card_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; card_body.custom_minimum_size = Vector2(385,100); v.add_child(card_body)
	var choices := HBoxContainer.new(); choices.add_theme_constant_override("separation",12); v.add_child(choices)
	cancel = button("Back",close_prompt); cancel.custom_minimum_size = Vector2(160,64); choices.add_child(cancel)
	confirm = button("Confirm",confirm_action); confirm.custom_minimum_size = Vector2(200,64); choices.add_child(confirm)
	journal = create_sheet(); var journal_v := VBoxContainer.new(); journal_v.add_theme_constant_override("separation",12); journal.add_child(journal_v)
	var heading := label("DAY 8  /  THE MORNING AFTER",27,UI.GOLD); journal_v.add_child(heading)
	journal_text = label("",21); journal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; journal_text.custom_minimum_size = Vector2(490,220); journal_v.add_child(journal_text)
	replay = button("Replay evening",reset_preview); replay.custom_minimum_size = Vector2(220,64); journal_v.add_child(replay)
	hud.resized.connect(layout_hud); layout_hud(); refresh()
func layout_hud() -> void:
	if not hud or not journal: return
	var size := hud.size
	var bar: Control = hud.get_node("Bar"); bar.position = Vector2(12,12); bar.size = Vector2(minf(570,size.x-218),64)
	save_button.position = Vector2(size.x-198,12); save_button.size = Vector2(86,64)
	reset_button.position = Vector2(size.x-104,12); reset_button.size = Vector2(92,64)
	joy.position = Vector2(18,size.y-159); joy.size = Vector2(140,140)
	prompt.position = Vector2(size.x-235,size.y-88); prompt.size = Vector2(220,70)
	var n: Control = hud.get_node("NoticePanel"); n.position = Vector2(174,size.y-68); n.size = Vector2(maxf(220,size.x-422),58); notice.size = n.size-Vector2(24,8)
	card.position = Vector2((size.x-450)/2,(size.y-270)/2); card.size = Vector2(450,270)
	journal.position = Vector2((size.x-540)/2,(size.y-390)/2); journal.size = Vector2(540,390)
## Daylight in the window: here only the finished night's morning. The full-day preview also wakes at 7 AM.
func daylight() -> bool: return loop.state.finished
func hud_status(when: String, cash: int, energy: int, rapport: int) -> String:
	return "%s   $%d   Energy %d   Rapport %d" % [when,cash,energy,rapport]

func refresh() -> void:
	if not hud or not journal: return
	var s: Dictionary = loop.state
	if morning_light != daylight():
		morning_light = daylight()
		room_environment.ambient_light_color = Color("#c0c7d0") if morning_light else Color("#c1b4ae")
		key_light.light_color = Color("#cfdfff") if morning_light else Color("#ead7c1")
		key_light.light_energy = .48 if morning_light else .26
		window_material.albedo_texture = morning_window if morning_light else evening_window
		window_material.emission_texture = window_material.albedo_texture
		window_material.albedo_color = Color("#b5c1d4") if morning_light else Color("#999db9")
		window_material.emission = Color("#c0d3eb") if morning_light else Color("#677da5")
		window_material.emission_energy_multiplier = .25 if morning_light else .18
	var clock := Evening.START + Evening.WINDOW - int(s.minutes)
	var when := "7:00 AM" if s.finished else "%d:%02d PM" % [int(clock/60)-12,clock%60]
	top.text = hud_status(when,s.cash,s.energy,s.relationship)
	var show_world: bool = not s.finished and pending.is_empty()
	joy.visible = show_world; prompt.visible = show_world and nearest != ""; save_button.visible = show_world; reset_button.visible = show_world
	if nearest != "": prompt.text = "Use %s" % active_spots()[nearest][0]
	marker.visible = show_world and nearest != ""
	spot_label.visible = marker.visible
	if marker.visible:
		marker.position = active_spots()[nearest][1] + Vector3(0,.025,0)
		spot_label.position = active_spots()[nearest][1] + Vector3(0,1.82,0)
		spot_label.text = active_spots()[nearest][0]
	update_stick_feedback()
	notice.text = status if status != "" else "Walk to the fridge, couch, bills, laundry, door or bed."
	hud.get_node("NoticePanel").visible = show_world
	card.visible = not pending.is_empty() and not s.finished; journal.visible = s.finished
	if s.finished: journal_text.text = "Cash $%d  •  Energy %d  •  Rapport %d\n\n%s" % [s.cash,s.energy,s.relationship,"\n\n".join(s.morning.slice(1))]
