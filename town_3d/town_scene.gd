extends "res://day_scene.gd"
## The full-day preview with a walkable street: home door -> street -> restaurant, plus Grocery, Seen Cafe and
## Club Cloud 9, each entered and left through its own door. Extends the day scene; no station file changes.
const TownDay = preload("res://town_day.gd")
const World = preload("res://town_world.gd")
const Venues = preload("res://town_venues.gd")
const Geo = preload("res://nb_geography.gd")
const Daylight = preload("res://porch_daylight.gd")
## Each zone lives at its own far-apart origin so colliders never overlap; one is shown at a time.
const ORIGINS := {"street": Vector3(0,0,80), "grocery": Vector3(60,0,0), "cafe": Vector3(120,0,0), "club": Vector3(180,0,0)}
const STREET_BOUNDS := Rect2(-31.2,-19.0,62.4,38.0)
const DOORS := {"t_door_home": ["home","Home"], "t_door_fork": ["fork","The Busted Spatula"], "t_door_grocery": ["grocery","Grocery"],
	"t_door_cafe": ["ghoster","Seen Cafe"], "t_door_club": ["djvape","Club Cloud 9"]}
const DOOR_ZONE := {"t_door_grocery": "grocery", "t_door_cafe": "cafe", "t_door_club": "club"}
const SHELVES := {"t_produce": ["Produce crates",["apples","onions"]], "t_dry": ["Dry goods",["pasta","rice"]], "t_cooler": ["Cooler",["milk","eggs"]]}
var zone_name := "home"
var zone_ready := false
var zones := {}
var basket: Array = []
var alt: Button
var light_accum := 0.0
var resume_zone_used := false
## Forced in staging (prepare_town.sh) in place of `loop = Day.new()` in the day scene.
func make_loop(): return TownDay.new()
func build_hud() -> void:
	super.build_hud()
	alt = button("",alt_action); alt.custom_minimum_size = Vector2(360,60); alt.hide()
	var v: VBoxContainer = card.get_child(0)
	v.add_child(alt); v.move_child(alt,2)
func layout_hud() -> void:
	super.layout_hud()
	if card and card.visible and alt:
		card.size = card.get_combined_minimum_size().max(card.size)
		card.position = ((hud.size - card.size) * .5).max(Vector2.ZERO)
# --------------------------------------------------------------------------------------------- zones
func street_door(id: String) -> Vector2:
	for p in Geo.PLACES:
		if p[0] == DOORS[id][0]: return p[3]
	return Vector2(316,180)
func ensure_zone(name: String) -> void:
	if zones.has(name): return
	var node := Node3D.new(); node.name = "Town_" + name; node.position = ORIGINS[name]; add_child(node)
	var info := {}
	match name:
		"street":
			info = World.build(node)
			var spots := {}
			for id in DOORS: spots[id] = [DOORS[id][1],Geo.world(street_door(id))]
			info["spots"] = spots; info["spawn"] = Geo.world(street_door("t_door_home")) + Vector3(0,0,1.6)
		"grocery": info = Venues.build_grocery(node)
		"cafe": info = Venues.build_cafe(node)
		"club": info = Venues.build_club(node)
	var global_spots := {}
	for id in info.spots: global_spots[id] = [info.spots[id][0],info.spots[id][1] + ORIGINS[name]]
	zones[name] = {"node": node, "spots": global_spots, "lamps": info.get("lamps",[]), "light": info.get("light",{}), "kit": info.get("kit",null), "spawn": info.get("spawn",Vector3.ZERO)}
	collide_enabled(node,false); node.hide()
func in_town() -> bool: return zone_name in ORIGINS
func clock_minute() -> float:
	var s: Dictionary = loop.state
	if s.finished: return 420.0
	if s.phase == "evening": return float(Evening.START + Evening.WINDOW - int(s.minutes))
	return float(s.day_clock)
func wanted_zone() -> String:
	var ph: String = loop.state.phase
	if loop.state.finished or ph in ["ready","morning"]: return "home"
	if kitchen_phase(): return "kitchen"
	if zone_name == "kitchen": return "street" # just left through the service door
	if not zone_ready and not resume_zone_used:
		resume_zone_used = true
		var z: String = loop.resume_zone
		if z == "club" and ph != "evening": z = "street"
		if z in ["home","street","grocery","cafe","club"]: return z
	return zone_name
func sync_zone() -> void:
	var want := wanted_zone()
	if want == zone_name and zone_ready: return
	var spawn := Vector3.INF
	if zone_name == "kitchen" and want == "street": spawn = ORIGINS.street + Geo.world(street_door("t_door_fork")) + Vector3(0,0,1.6)
	set_zone(want,spawn)
func set_zone(name: String, spawn := Vector3.INF) -> void:
	var prev := zone_name
	var first := not zone_ready
	zone_ready = true
	room.hide(); collide_enabled(room,false)
	if kitchen: kitchen.hide(); collide_enabled(kitchen,false)
	for z in zones.values(): z.node.hide(); collide_enabled(z.node,false)
	zone_name = name; in_kitchen = name == "kitchen"
	match name:
		"home":
			room.show(); collide_enabled(room,true)
			if prev == "kitchen": Outfit.remove(actor)
			if spawn != Vector3.INF: player.position = spawn
			elif not first: player.position = START
		"kitchen":
			if not kitchen: build_kitchen()
			kitchen.show(); collide_enabled(kitchen,true)
			Outfit.apply(actor); player.position = KITCHEN_START
		_:
			ensure_zone(name)
			var z: Dictionary = zones[name]
			z.node.show(); collide_enabled(z.node,true)
			if prev == "kitchen": Outfit.remove(actor)
			player.position = spawn if spawn != Vector3.INF else ORIGINS[name] + z.spawn
	if name in ["home","kitchen"]:
		room_environment.background_color = Color("#211a1c"); morning_light = not daylight() # the apartment's own light re-applies
	else: apply_zone_light()
	player.velocity = Vector3.ZERO; nearest = ""; last_nearest = ""; stop_walk()
	loop.zone_hint = name
	update_camera()
func apply_zone_light() -> void:
	if not in_town() or not zones.has(zone_name) or not room_environment: return
	var z: Dictionary = zones[zone_name]
	if zone_name == "street":
		var key: Dictionary = Daylight.at(clock_minute())
		room_environment.background_color = key.sky; room_environment.ambient_light_color = key.fill; room_environment.ambient_light_energy = key.fill_energy * 1.1
		key_light.rotation_degrees = key.sun_rot; key_light.light_color = key.sun_color; key_light.light_energy = key.sun_energy * .85
		for lamp in z.lamps: lamp.light_energy = key.lamp * .7
		var kit = z.kit
		if kit:
			for n in ["lamp","windows","neon","diner_window"]:
				if kit.palette.has(n): kit.palette[n].emission_energy_multiplier = key.lamp
	else:
		var L: Dictionary = z.light
		room_environment.background_color = L.bg; room_environment.ambient_light_color = L.amb; room_environment.ambient_light_energy = L.amb_e
		key_light.rotation_degrees = L.rot; key_light.light_color = L.key_col; key_light.light_energy = L.key_e
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not in_town(): return
	light_accum += delta
	if light_accum > .5: light_accum = 0.0; apply_zone_light()
	if zone_name == "street" and player.position.distance_squared_to(camera_player) > .0004: update_camera()
func update_camera() -> void:
	if not camera or not player: return
	if not in_town(): super.update_camera(); return
	var o: Vector3 = ORIGINS[zone_name]
	var at: Vector3; var target: Vector3
	if zone_name == "street":
		var f := Vector3(clampf(player.position.x,o.x-26.0,o.x+26.0),0,clampf(player.position.z,o.z-15.0,o.z+15.0))
		camera.size = 23.0 if portrait else 13.0
		at = f + Vector3(0,11.5,10.0); target = f + Vector3(0,0,-.4)
	else:
		camera.size = 15.5 if portrait else 7.2
		# Interiors sit a little lower on screen so the back wall clears the HUD bar.
		var lift := .5 if portrait else 1.0
		at = o + Vector3(0,6.3,9.0 - lift); target = o + Vector3(0,.55,-.6 - lift)
		if portrait:
			var x := clampf(player.position.x - o.x,-.8,.8); at.x += x; target.x += x
			at.z += (player.position.z - o.z) * .55; target.z += (player.position.z - o.z) * .55
	camera.position = at; camera.look_at(target); camera_player = player.position
# ------------------------------------------------------------------------------------- spots, goals, walking
func active_spots() -> Dictionary:
	if in_town() and zones.has(zone_name): return zones[zone_name].spots
	return super.active_spots()
func goal_spot(id: String) -> Array:
	if id.begins_with("t_"): return active_spots().get(id,[])
	return super.goal_spot(id)
func goal_target() -> String:
	if not in_town(): return super.goal_target()
	if not active or loop.state.finished or not pending.is_empty() or paused_preview or zone_name != "street": return ""
	var id := "t_door_fork" if loop.state.phase == "travel" else "t_door_home"
	return "" if nearest_spot() == id else id
## A storefront door is a wide pad, not a point: walking along the frontage at sidewalk distance must offer the door.
## (Torque, T-063: no Use prompt at the Grocery, Seen Cafe or Club doors; the base 0.92 m radius is for indoor objects.)
const DOOR_RADIUS := 2.1
func nearest_spot() -> String:
	if zone_name != "street" or not in_town(): return super.nearest_spot()
	var found := ""; var best := DOOR_RADIUS
	for id in active_spots():
		var at: Vector3 = active_spots()[id][1]
		var d := Vector2(player.position.x - at.x,player.position.z - at.z).length()
		if d < best: found = id; best = d
	return found
func free_position(p: Vector3) -> bool:
	if not in_town(): return super.free_position(p)
	var o: Vector3 = ORIGINS[zone_name]; var l := p - o
	var b := STREET_BOUNDS if zone_name == "street" else Venues.BOUNDS
	if not b.has_point(Vector2(l.x,l.z)) or absf(p.y) > .1: return false
	var params := PhysicsShapeQueryParameters3D.new(); var shape := CapsuleShape3D.new(); shape.radius = .205; shape.height = 1.35
	params.shape = shape; params.transform = Transform3D(Basis.IDENTITY,p + Vector3(0,.70,0)); params.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(params,1).is_empty()
func walk_grid() -> Dictionary:
	if not in_town() or zone_name == "street": return super.walk_grid()
	if walk_grids.has(zone_name): return walk_grids[zone_name]
	var o: Vector3 = ORIGINS[zone_name]
	var g := AStarGrid2D.new(); var offset := Vector2(o.x - 4.3,o.z - 3.1)
	g.region = Rect2i(0,0,44,27); g.cell_size = Vector2(.2,.2); g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER; g.update()
	var free := {}
	for x in g.region.size.x:
		for y in g.region.size.y: free[Vector2i(x,y)] = free_position(Vector3(offset.x + x * .2,0,offset.y + y * .2))
	for id in free:
		var ok: bool = free[id]
		for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			if ok and free.has(id + d) and not free[id + d]: ok = false
		g.set_point_solid(id,not ok)
	walk_grids[zone_name] = {"grid": g,"offset": offset,"free": free}
	return walk_grids[zone_name]
func street_grid() -> AStarGrid2D:
	if walk_grids.has("street"): return walk_grids["street"]
	var g := AStarGrid2D.new(); g.region = Rect2i(0,0,125,77); g.cell_size = Vector2(.5,.5); g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; g.update()
	for x in g.region.size.x:
		for y in g.region.size.y:
			var m := Vector2((-31.0 + x * .5) * 10.0 + 320.0,(-19.0 + y * .5) * 10.0 + 180.0)
			var solid := false
			for p in Geo.PLACES:
				if p[2].grow(6).has_point(m): solid = true
			g.set_point_solid(Vector2i(x,y),solid)
	walk_grids["street"] = g
	return g
func street_cell(g: AStarGrid2D, p: Vector3) -> Vector2i:
	var l := p - ORIGINS.street
	var c := Vector2i(clampi(roundi((l.x + 31.0) / .5),0,124),clampi(roundi((l.z + 19.0) / .5),0,76))
	if not g.is_point_solid(c): return c
	for r in range(1,8):
		for dx in range(-r,r + 1):
			for dy in range(-r,r + 1):
				var n := c + Vector2i(dx,dy)
				if g.is_in_boundsv(n) and not g.is_point_solid(n): return n
	return c
func walk_to(id: String) -> void:
	if zone_name != "street": super.walk_to(id); return
	if id == "" or goal_spot(id).is_empty(): return
	var g := street_grid()
	var a := street_cell(g,player.position); var b := street_cell(g,goal_spot(id)[1])
	auto_path = []
	for c in g.get_id_path(a,b): auto_path.append(Vector3(ORIGINS.street.x - 31.0 + c.x * .5,0,ORIGINS.street.z - 19.0 + c.y * .5))
	auto_path.append(goal_spot(id)[1])
	auto_target = id
# ------------------------------------------------------------------------------------------- the cards
func door_block(id: String) -> String:
	var ph: String = loop.state.phase
	match id:
		"t_door_fork": return "" if ph == "travel" else "Closed for the night. The shift is done."
		"t_door_grocery", "t_door_cafe": return "" if loop.stop_phase() != "" else "Closed right now."
		"t_door_club": return "" if ph == "evening" else "Doors open this evening."
	return ""
func go_outside() -> void:
	pending = ""; stick = Vector2.ZERO
	set_zone("street",ORIGINS.street + Geo.world(street_door("t_door_home")) + Vector3(0,0,1.6))
	actor.turn_to(PI); status = "Fresh air. Doors up the block: Seen Cafe, Grocery, and the restaurant."
	checkpoint(); refresh()
func go_home_inside() -> void:
	pending = ""
	set_zone("home",Vector3(-2.7,0,-1.0)); actor.turn_to(-PI/2); status = "Home."
	checkpoint(); refresh()
func enter_venue(id: String) -> void:
	var zn: String = DOOR_ZONE[id]; pending = ""
	ensure_zone(zn)
	set_zone(zn); actor.turn_to(-PI/2); status = ""
	checkpoint(); refresh()
func leave_venue() -> void:
	var id := ""
	for k in DOOR_ZONE:
		if DOOR_ZONE[k] == zone_name: id = k
	pending = ""
	set_zone("street",ORIGINS.street + Geo.world(street_door(id)) + Vector3(0,0,1.6)); actor.turn_to(PI); status = ""
	checkpoint(); refresh()
func do_stop(id: String) -> void:
	pending = ""
	if loop.choose(id): status = loop.state.last; checkpoint(); status = loop.state.last
	refresh()
func basket_lines() -> String:
	var lines: Array = []
	for key in basket: lines.append("%s  $%d" % [TownDay.SHOP[key][0],TownDay.SHOP[key][1]])
	return "\n".join(lines)
func basket_total() -> int: return loop.shop_total(basket)
func open_stop_phase_label() -> String: return "today" if loop.state.phase == "travel" else "tonight"
func update_card() -> void:
	alt.hide()
	if pending.begins_with("t_"): town_card(); return
	super.update_card()
	if pending == "travel" and loop.state.phase == "travel":
		card_title.text = "Front door"
		card_body.text = "The street is right outside. Clock-in is 11:45 at the Busted Spatula.\nStops on the way don't cost clock time."
		confirm.text = "Step outside"; confirm.disabled = false
	if pending == "social" and loop.state.phase == "evening": alt.show(); alt.text = "Step outside"
func town_card() -> void:
	confirm.disabled = false; cancel.text = "Back"
	var id := pending
	if DOORS.has(id):
		var block := door_block(id) if id != "t_door_home" else ""
		card_title.text = DOORS[id][1]
		match id:
			"t_door_home":
				card_body.text = "Back to the apartment."; confirm.text = "Go inside"
			"t_door_fork":
				card_body.text = "Clock-in is 11:45. Ready?" if block == "" else block; confirm.text = "Clock in"
			_:
				card_body.text = "Step in." if block == "" else block; confirm.text = "Go in"
		confirm.disabled = block != ""
		return
	if id == "t_exit":
		card_title.text = "Leave"; card_body.text = "Back out to the street."; confirm.text = "Step outside"; return
	if SHELVES.has(id):
		var items: Array = SHELVES[id][1]; var done: bool = loop.stop_phase() == "" or loop.state.visits.has(loop.stop_phase() + ":shop")
		card_title.text = SHELVES[id][0]
		var l: Array = []
		for key in items: l.append("%s $%d" % [TownDay.SHOP[key][0],TownDay.SHOP[key][1]])
		card_body.text = ("You've already been through the line %s." % open_stop_phase_label()) if done else "%s\nIn the basket: %s" % ["  •  ".join(l),(", ".join(basket.map(func(k): return TownDay.SHOP[k][0])) if not basket.is_empty() else "nothing yet")]
		confirm.text = "%s %s" % ["Put back" if basket.has(items[0]) else "Add",TownDay.SHOP[items[0]][0]]; confirm.disabled = done
		alt.show(); alt.text = "%s %s" % ["Put back" if basket.has(items[1]) else "Add",TownDay.SHOP[items[1]][0]]; alt.disabled = done
		return
	match id:
		"t_checkout":
			card_title.text = "Checkout"
			var sid: String = TownDay.shop_id(basket); var why: String = loop.reason(sid)
			if basket.is_empty() and loop.state.visits.has(loop.stop_phase() + ":shop"): card_body.text = "Already rung up %s." % open_stop_phase_label(); confirm.text = "Done today"
			elif basket.is_empty(): card_body.text = "Pick a few things off the shelves first."; confirm.text = "Basket is empty"
			else: card_body.text = "%s\nTotal $%d   |   %d min   |   Cash $%d" % [basket_lines(),basket_total(),TownDay.SHOP_MINUTES,loop.state.cash]; confirm.text = "Pay $%d" % basket_total() if why == "" else why
			confirm.disabled = basket.is_empty() or why != ""
		"t_receipt":
			var r: Dictionary = loop.state.receipt
			card_title.text = "Receipt"
			var l: Array = []
			for line in r.lines: l.append("%s  $%d" % [line[0],line[1]])
			card_body.text = "%s\nTotal $%d\nCash $%d -> $%d" % ["\n".join(l),r.total,r.before,r.after]; confirm.text = "Thanks"; cancel.hide()
		"t_counter":
			var why: String = loop.reason("cafe_coffee")
			card_title.text = "Counter"; card_body.text = "Coffee $4   |   15 min   |   +6 energy\nA small, hot, affordable comfort."
			confirm.text = "Order coffee" if why == "" else why; confirm.disabled = why != ""
		"t_nook":
			card_title.text = "Meeting nook"
			card_body.text = "The barista sets a cup beside a receipt.\n'You look like you just worked a double.'\n'I only worked one. It had a sequel.'"
			var why: String = loop.reason("cafe_talk")
			confirm.text = "Stay and talk (30 min)" if why == "" else why; confirm.disabled = why != ""
			alt.show(); alt.text = "Keep it short (15 min)" if why == "" else why; alt.disabled = why != ""
		"t_stage":
			var why: String = loop.reason("club_listen")
			card_title.text = "Stage"; card_body.text = "The pianist is mid-set. A burgundy bench, a silver mic nobody's using yet.\n45 min   |   -5 energy   |   +5 rapport"
			confirm.text = "Hear the set" if why == "" else why; confirm.disabled = why != ""
		"t_tip":
			var why: String = loop.reason("club_tip")
			card_title.text = "Tip jar"; card_body.text = "$5 in the jar. 15 min   |   +3 rapport"
			confirm.text = "Drop $5" if why == "" else why; confirm.disabled = why != ""
func open_prompt() -> void:
	cancel.show(); alt.disabled = false
	super.open_prompt()
func close_prompt() -> void:
	cancel.show(); alt.hide(); alt.disabled = false
	super.close_prompt()
func alt_action() -> void:
	if pending == "social": go_outside(); return
	if pending.begins_with("t_"): town_confirm(true)
func confirm_action() -> void:
	if pending.begins_with("t_"): town_confirm(false); return
	if pending == "travel" and loop.state.phase == "travel": go_outside(); return
	super.confirm_action()
func toggle_item(key: String) -> void:
	if basket.has(key): basket.erase(key); status = "%s back on the shelf." % TownDay.SHOP[key][0]
	else: basket.append(key); status = "%s in the basket." % TownDay.SHOP[key][0]
	pending = ""; close_prompt(); refresh()
func town_confirm(use_alt: bool) -> void:
	var id := pending
	if DOORS.has(id):
		if id != "t_door_home" and door_block(id) != "": return
		match id:
			"t_door_home": go_home_inside()
			"t_door_fork":
				pending = ""
				if loop.choose("travel"): sync_zone(); nearest = ""; last_nearest = ""; checkpoint(); status = loop.state.last
				refresh()
			_: enter_venue(id)
		return
	if SHELVES.has(id): toggle_item(SHELVES[id][1][1 if use_alt else 0]); return
	match id:
		"t_exit": leave_venue()
		"t_checkout":
			var sid: String = TownDay.shop_id(basket)
			if loop.choose(sid):
				basket = []; status = loop.state.last; checkpoint()
				pending = "t_receipt"; update_card(); refresh()
		"t_receipt": close_prompt()
		"t_counter": do_stop("cafe_coffee")
		"t_nook": do_stop("cafe_brief" if use_alt else "cafe_talk")
		"t_stage": do_stop("club_listen")
		"t_tip": do_stop("club_tip")
func reset_preview() -> void:
	basket = []; loop.zone_hint = ""
	super.reset_preview()
func town_goal() -> String:
	var ph: String = loop.state.phase
	match zone_name:
		"street":
			return "Walk to the Busted Spatula for the 11:45 clock-in" if ph == "travel" else "Head home when you're done out here"
		"home": return ""
	return "Leave through the door when you're done"
func refresh() -> void:
	if player and hud and room and zone_ready: sync_zone()
	super.refresh()
	if not hud or not notice or not in_town() or loop.state.finished: return
	var hint: String
	match zone_name:
		"street": hint = "Seen Cafe, Grocery" + (", Club Cloud 9" if loop.state.phase == "evening" else "") + " and home are on the block. " + WALK_HINT if loop.state.phase != "travel" else "The Grocery and Seen Cafe are on the way. " + WALK_HINT
		"grocery": hint = "Shelves, cooler and checkout. Prices are on the shelf."
		"cafe": hint = "Order at the counter or take the meeting nook."
		_: hint = "Stage, bar, and the whole floor is yours."
	var said: String = status if status != "" and status != "Saved" else hint
	notice.text = "Next: %s\n%s" % [town_goal(),said]
	if nearest_spot() != "" and prompt.visible and Time.get_ticks_msec() > quip_until_ms and (status == "" or status == "Saved"): notice.text = "Next: %s\nYou're here: tap %s." % [town_goal(),prompt.text]
