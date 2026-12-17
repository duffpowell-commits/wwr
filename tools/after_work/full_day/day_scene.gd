extends "res://apartment_preview.gd"
const Day = preload("res://tools/after_work/day.gd")
const Kitchen = preload("res://kitchen_preview.gd")
const Outfit = preload("res://kitchen_outfit.gd")
const WAKE := Vector3(-1.97,0,1.7)
const KITCHEN_START := Vector3(-3.5,0,.75)
const DAY_SPOTS := {
	"ready":["Bed / get ready", WAKE], "travel":["Front door",Vector3(-3.42,0,-1.0)],
	"prep":["Cold prep",Vector3(1.8,0,-1.03)],"wash":["Dish sink",Vector3(-4.02,0,-.10)],
	"grill":["Grill",Vector3(-4.35,0,-1.65)],"fryer":["Fryer",Vector3(-2.55,0,-1.65)],
	"salad":["Cold orders",Vector3(1.8,0,-1.03)],"pass":["Pass",Vector3(3.0,0,1.2)],
	"close":["Clock out",Vector3(3.0,0,1.2)],"home":["Service door",Vector3(-4.6,0,1.35)],
}
var kitchen: Node3D
var in_kitchen := false
func _ready() -> void:
	loop = Day.new()
	if storage_path == Evening.SAVE: storage_path = Day.DAY_SAVE
	UI.install(); build_room(); build_player(); build_hud()
	loop.resume(storage_path); clock_accum = loop.resume_fraction * clock_seconds_per_minute
	player.position = WAKE; sync_zone()
	await get_tree().physics_frame
	if loop.has_resume_position and free_position(loop.resume_position): player.position = loop.resume_position
	active = true; refresh()
func kitchen_phase() -> bool: return loop.state.phase in ["prep","wash","grill","fryer","salad","pass","close","home"]
func active_spots() -> Dictionary:
	if loop.state.phase == "evening": return SPOTS
	if DAY_SPOTS.has(loop.state.phase): return {loop.state.phase: DAY_SPOTS[loop.state.phase]}
	return {}
func collide_enabled(node: Node, enabled: bool) -> void:
	for n in node.find_children("*","StaticBody3D",true,false): n.collision_layer = 1 if enabled else 0
func build_kitchen() -> void:
	kitchen = Kitchen.new(); kitchen.name = "RecoveredKitchen"; add_child(kitchen)
	kitchen.camera.current = false; camera.current = true
	for n in kitchen.find_children("*","WorldEnvironment",true,false): n.queue_free()
	for n in kitchen.find_children("*","Light3D",true,false): n.shadow_enabled = false
	kitchen.roof.hide(); kitchen.east_wall.hide(); kitchen.south_wall.hide()
	# Original five station transforms retained. Physical preview bounds/counters are independent.
	_collider("KitchenFloor",Vector3(0,-.15,-.5),Vector3(11,.3,6),kitchen)
	_collider("KitchenLeft",Vector3(-5.5,.9,-.5),Vector3(.22,1.8,6),kitchen)
	_collider("KitchenRight",Vector3(5.5,.9,-.5),Vector3(.22,1.8,6),kitchen)
	_collider("KitchenBack",Vector3(0,.9,-3.5),Vector3(11,1.8,.22),kitchen)
	_collider("KitchenFront",Vector3(0,.9,1.95),Vector3(11,1.8,.18),kitchen)
	for entry in [[Vector3(-4.35,.5,-2.55),Vector3(1.65,1,1.0)],[Vector3(-2.55,.5,-2.55),Vector3(1.65,1,1.0)],[Vector3(-.7,.5,-2.55),Vector3(1.8,1,1.0)],[Vector3(1.8,.5,-1.94),Vector3(2.4,1,1.0)],[Vector3(3,.5,2.19),Vector3(3.3,1,1.0)],[Vector3(4.78,1,-2.93),Vector3(1.14,2,1.02)]]: _collider("StationCollider",entry[0],entry[1],kitchen)
	# Existing kitchen has no dish pit; add a small preview steel sink using its own box/material conventions.
	var sink = kitchen.station("DishSink",Vector3(-4.85,0,-.1)); kitchen.base_unit(sink,.75)
	kitchen.box(sink,Vector3(0,1.06,0),Vector3(.55,.08,.55),kitchen.dark)
	kitchen.box(sink,Vector3(0,1.22,-.33),Vector3(.05,.36,.05),kitchen.steel)
	for i in 3: kitchen.cylinder(sink,Vector3(.12,1.1+i*.025,.15),.15,.022,kitchen.ivory)
	_collider("SinkCollider",Vector3(-4.85,.5,-.1),Vector3(.75,1,1.0),kitchen)
func sync_zone() -> void:
	var wants := kitchen_phase()
	if wants == in_kitchen: return
	in_kitchen = wants
	if wants:
		if not kitchen: build_kitchen()
		room.hide(); collide_enabled(room,false); kitchen.show(); collide_enabled(kitchen,true)
		camera.size = 6.5; camera.position = Vector3(0,6.8,9); camera.look_at(Vector3(0,.55,-.7))
		player.position = KITCHEN_START; Outfit.apply(actor)
	else:
		kitchen.hide(); collide_enabled(kitchen,false); room.show(); collide_enabled(room,true)
		camera.size = 6.0; camera.position = Vector3(0,4.7,8.8); camera.look_at(Vector3(0,.65,-.35))
		player.position = START; Outfit.remove(actor)
	player.velocity = Vector3.ZERO; nearest = ""; last_nearest = ""
func free_position(p: Vector3) -> bool:
	if not in_kitchen: return super.free_position(p)
	if absf(p.x) > 5.25 or p.z < -3.26 or p.z > 1.70 or absf(p.y) > .1: return false
	var params := PhysicsShapeQueryParameters3D.new(); var shape := CapsuleShape3D.new(); shape.radius = .205; shape.height = 1.35; params.shape = shape; params.transform = Transform3D(Basis.IDENTITY,p+Vector3(0,.70,0)); params.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(params,1).is_empty()
func confirm_action() -> void:
	if pending == "reset" or pending == "bed" or loop.state.phase == "evening": super.confirm_action(); return
	if pending.is_empty(): return
	var id := pending; pending = ""
	if loop.choose(id): sync_zone(); nearest = ""; last_nearest = ""; checkpoint(); status = loop.state.last
	refresh()
func update_card() -> void:
	super.update_card()
	if pending == "close": card_body.text = "8 station records  |  Grade A\n+$72 pay  |  -20 energy\nClock out once. No meal refill in this fixture."; confirm.text = "Collect pay"
func reset_preview() -> void:
	super.reset_preview(); sync_zone(); player.position = WAKE; status = "7 AM. Get ready first."; refresh()
func refresh() -> void:
	if nearest != "" and not active_spots().has(nearest): nearest = ""
	super.refresh()
	if not hud or loop.state.phase in ["evening","morning"]: return
	var clock: int = loop.state.day_clock
	var hour: int = int(clock/60)%12
	if hour == 0: hour = 12
	var when := "%d:%02d %s" % [hour,clock%60,"AM" if clock<720 else "PM"]
	top.text = "%s   $%d   Energy %d   Rapport %d" % [when,loop.state.cash,loop.state.energy,loop.state.relationship]
	if notice: notice.text = "%s • %s" % [DAY_SPOTS[loop.state.phase][0],status if status != "" else loop.state.last]
