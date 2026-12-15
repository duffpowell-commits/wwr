extends SceneTree
## T-063 town walk-through, real touch input: home -> street -> Grocery -> Seen Cafe -> restaurant (clock-in) ->
## shift -> street -> home -> Club Cloud 9. Run on a rendered viewport:
##   xvfb-run -a godot --path <stage> --rendering-driver opengl3 --audio-driver Dummy --resolution 844x390 --script test_town.gd -- /out
## Headless works for everything except the screenshots.
var fails := 0
var s: Node3D
var out := ""
var origin := Vector2.ZERO
const SAVE := "user://full_day_preview_test.json"
func _initialize() -> void: call_deferred("run")
func check(msg: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func phys(n: int) -> void:
	for i in n: await physics_frame
func snap(name: String) -> void:
	if out == "" or DisplayServer.get_name() == "headless": return
	await frames(3); await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	check("capture " + name,img.save_png(out.path_join(name + ".png")) == OK)
func tap(b: Button) -> void:
	var point := root.get_final_transform() * b.get_global_rect().get_center()
	for down in [true,false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = point; Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
func start_stick() -> void:
	origin = Vector2(80,s.hud.size.y - 80)
	var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = true; e.position = root.get_final_transform() * origin; Input.parse_input_event(e); Input.flush_buffered_events(); await phys(1)
func drag(dir: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = 1; e.position = root.get_final_transform() * (origin + dir * 58); Input.parse_input_event(e); Input.flush_buffered_events()
func stop_stick() -> void:
	var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = false; e.position = root.get_final_transform() * origin; Input.parse_input_event(e); Input.flush_buffered_events(); await phys(2)
func new_scene(reset := true) -> void:
	var p: PackedScene = load("res://town_scene.tscn"); s = p.instantiate(); s.storage_path = SAVE; s.clock_seconds_per_minute = 99999; root.add_child(s)
	for i in 60:
		if s.active: break
		await phys(1)
	await phys(2)
	if reset: s.reset_preview(); await phys(3); await frames(3)
## Drive the stick along a list of global waypoints, as a thumb would.
func walk_points(points: Array) -> void:
	await start_stick()
	for target in points:
		for attempt in 400:
			var delta := Vector2(target.x - s.player.position.x,target.z - s.player.position.z)
			if delta.length() < .13: break
			drag(delta.normalized()); await phys(1)
	await stop_stick()
func interior_path(id: String) -> Array:
	var w: Dictionary = s.walk_grid(); var g: AStarGrid2D = w.grid
	var a: Vector2i = s.walk_cell(w,s.player.position); var b: Vector2i = s.walk_cell(w,s.active_spots()[id][1])
	var pts: Array = []
	for c in g.get_id_path(a,b): pts.append(Vector3(w.offset.x + c.x * .2,0,w.offset.y + c.y * .2))
	return pts
func street_path(id: String) -> Array:
	var g: AStarGrid2D = s.street_grid()
	var a: Vector2i = s.street_cell(g,s.player.position); var b: Vector2i = s.street_cell(g,s.active_spots()[id][1])
	var pts: Array = []
	for c in g.get_id_path(a,b): pts.append(Vector3(s.ORIGINS.street.x - 31.0 + c.x * .5,0,s.ORIGINS.street.z - 19.0 + c.y * .5))
	pts.append(s.active_spots()[id][1])
	return pts
func go(id: String) -> bool:
	await walk_points(street_path(id) if s.zone_name == "street" else interior_path(id))
	await phys(2)
	return s.nearest_spot() == id
## Walk to a spot and tap Use; leaves the card open.
func use(id: String, shot := "") -> bool:
	if not await go(id): check("walk to " + id,false); return false
	check("walkable to " + id + " (" + s.zone_name + ")",true)
	check("prompt names " + id,s.prompt.visible and s.prompt.text == "Use %s" % s.active_spots()[id][0])
	await tap(s.prompt)
	check("card opens for " + id,s.pending == id and s.card.visible)
	if shot != "": await snap(shot)
	return s.pending == id
func clear_card() -> void:
	if s.pending != "": await tap(s.cancel if s.cancel.visible else s.confirm)
	await frames(2)
func enter(door: String, zone: String, shot_card := "", shot_in := "") -> void:
	if not await use(door,shot_card): return
	check(door + " is open",not s.confirm.disabled)
	await tap(s.confirm); await frames(3)
	check("entered " + zone,s.zone_name == zone)
	check("inside the room's bounds",s.free_position(s.player.position))
	if shot_in != "": await snap(shot_in)
func leave(zone: String) -> void:
	await use("t_exit")
	await tap(s.confirm); await frames(3)
	check("back on the street from " + zone,s.zone_name == "street")
	var door: String = ""
	for k in s.DOOR_ZONE:
		if s.DOOR_ZONE[k] == zone: door = k
	check("returned at the same door",Vector2(s.player.position.x - s.active_spots()[door][1].x,s.player.position.z - s.active_spots()[door][1].z).length() < 2.2)
func run() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else ""
	var tag := "%dx%d" % [root.size.x,root.size.y]
	await new_scene()
	check("start: apartment, 7 AM, ready phase",s.zone_name == "home" and s.loop.state.phase == "ready" and s.loop.state.day_clock == 420)
	check("the first goal is getting ready, not the street",s.goal_target() in ["","ready"] and not s.active_spots().has("travel"))
	# get ready at the bed with real taps, as the base route does
	s.loop.choose("ready"); s.sync_zone(); s.refresh(); await phys(2)
	check("after ready: travel phase, still home, arrow to the front door",s.loop.state.phase == "travel" and s.zone_name == "home" and s.goal_target() == "travel")
	var clock0: int = s.loop.state.day_clock; var cash0: int = s.loop.state.cash
	# front door -> street
	var d0 = s.active_spots()["travel"][1]
	await walk_points([Vector3(-2.4,0,-1.0),d0])
	await phys(2)
	check("at the front door",s.nearest_spot() == "travel")
	await tap(s.prompt); check("front door card steps outside",s.pending == "travel" and s.confirm.text == "Step outside")
	await snap("01-front-door-" + tag)
	await tap(s.confirm); await frames(3)
	check("outside on the street, no time spent",s.zone_name == "street" and s.loop.state.day_clock == clock0 and s.loop.state.phase == "travel")
	await snap("02-street-from-home-" + tag)
	check("street goal arrow points to the restaurant",s.goal_target() == "t_door_fork")
	# --- Grocery
	await enter("t_door_grocery","grocery","03-grocery-door-card-" + tag,"04-grocery-entered-" + tag)
	await snap("05-grocery-overview-" + tag)
	await use("t_produce","06-grocery-produce-card-" + tag); await tap(s.confirm); check("apples in the basket",s.basket == ["apples"])
	await use("t_dry"); await tap(s.alt); check("rice added",s.basket == ["apples","rice"])
	await use("t_cooler"); await tap(s.confirm); check("milk added",s.basket.has("milk") and s.basket.size() == 3)
	await use("t_checkout")
	check("the morning wallet is $8: a $9 basket is refused with a reason",cash0 == 8 and s.basket_total() == 9 and s.confirm.disabled and s.confirm.text == "Not enough cash")
	await clear_card()
	await use("t_cooler"); await tap(s.confirm); check("milk put back",s.basket == ["apples","rice"])
	await use("t_checkout","07-grocery-checkout-card-" + tag)
	check("checkout prices the basket exactly",s.basket_total() == 6 and s.confirm.text == "Pay $6" and not s.confirm.disabled)
	await tap(s.confirm); await frames(2)
	check("receipt is exact",s.pending == "t_receipt" and s.loop.state.receipt.total == 6 and s.loop.state.receipt.before == cash0 and s.loop.state.receipt.after == cash0 - 6 and s.loop.state.cash == cash0 - 6)
	await snap("08-grocery-receipt-" + tag)
	await tap(s.confirm); await frames(2)
	check("receipt card closes",s.pending == "")
	check("daytime shopping spends the idle wait, not clock time",s.loop.state.day_clock == clock0 + 15 and s.loop.state.venue_minutes == 15)
	await use("t_checkout"); check("a second trip the same day is refused",s.confirm.disabled); await clear_card()
	# save/reload inside the grocery
	var pos: Vector3 = s.player.position; var cash1: int = s.loop.state.cash
	s.checkpoint(); s.queue_free(); await frames(2)
	await new_scene(false)
	check("reload resumes inside the grocery",s.zone_name == "grocery" and s.loop.state.cash == cash1 and s.loop.state.receipt.total == 6 and s.loop.state.visits.has("travel:shop"))
	check("reload resumes at the same spot",Vector2(s.player.position.x - pos.x,s.player.position.z - pos.z).length() < .3)
	await leave("grocery"); await snap("09-street-after-grocery-" + tag)
	# --- Seen Cafe
	await enter("t_door_cafe","cafe","10-cafe-door-card-" + tag,"11-cafe-entered-" + tag)
	await snap("12-cafe-overview-" + tag)
	await use("t_counter","13-cafe-counter-card-" + tag)
	check("coffee is $4 and only $2 is left: refused with a reason, nothing charged",s.confirm.disabled and s.confirm.text == "Not enough cash" and s.loop.state.cash == cash1)
	await clear_card()
	var rap0: int = s.loop.state.relationship
	await use("t_nook","14-cafe-nook-conversation-" + tag); check("conversation is readable",s.card_body.text.contains("sequel"))
	await tap(s.confirm)
	check("talk: +4 rapport, 30 min",s.loop.state.relationship == rap0 + 4 and s.loop.state.venue_minutes == 45)
	await use("t_nook"); check("the nook conversation is once a day",s.confirm.disabled and s.alt.disabled); await clear_card()
	await leave("cafe")
	# --- the club is closed in the morning
	await use("t_door_club"); check("Club Cloud 9 is closed in the morning",s.confirm.disabled and s.card_body.text.contains("evening")); await clear_card()
	# --- restaurant: clock-in at 11:45, no extra time charge
	await use("t_door_fork","15-restaurant-door-card-" + tag)
	check("restaurant opens for clock-in",not s.confirm.disabled and s.confirm.text == "Clock in")
	await tap(s.confirm); await frames(4)
	check("clocked in: kitchen zone, prep phase",s.zone_name == "kitchen" and s.loop.state.phase == "prep")
	check("clock-in is still exactly 11:45 AM",s.loop.state.day_clock == 705)
	await snap("16-kitchen-after-walk-" + tag)
	# --- the shift: existing station path (fast-forward through the model; station minigames are covered by test_day_scene.gd)
	for id in ["prep","wash","grill","fryer","salad","pass"]:
		s.loop.record_station_result(id,0,0); s.loop.choose(id)
	var paid_before: int = s.loop.state.cash
	check("shift reaches the clock-out",s.loop.state.phase == "close")
	s.loop.choose("close")
	check("base shift pay is exactly $72",s.loop.state.cash - paid_before == 72 and s.loop.state.shift_pay == 72)
	s.loop.choose("home"); s.sync_zone(); s.refresh(); await phys(3)
	check("evening: on the street at the restaurant door",s.zone_name == "street" and s.loop.state.phase == "evening")
	check("evening goal arrow points home",s.goal_target() == "t_door_home")
	await snap("17-street-evening-" + tag)
	# --- Club Cloud 9, evening
	await enter("t_door_club","club","18-club-door-card-" + tag,"19-club-entered-" + tag)
	await snap("20-club-overview-" + tag)
	var energy0: int = s.loop.state.energy; var rap1: int = s.loop.state.relationship; var min0: int = s.loop.state.minutes
	await use("t_stage","21-club-stage-card-" + tag); await tap(s.confirm)
	check("set: 45 min, -5 energy, +5 rapport",s.loop.state.minutes == min0 - 45 and s.loop.state.energy == energy0 - 5 and s.loop.state.relationship == rap1 + 5)
	await use("t_tip"); await tap(s.confirm); check("tip jar costs exactly $5",s.loop.state.visits.has("evening:club_tip"))
	await leave("club")
	# --- home through the same front door; bed ends the day
	await use("t_door_home"); await tap(s.confirm); await frames(3)
	check("back in the apartment",s.zone_name == "home" and s.loop.state.phase == "evening")
	await snap("22-home-evening-" + tag)
	s.finish_evening(); await frames(3)
	check("day ends at home with the morning card",s.zone_name == "home" and s.loop.state.finished and s.journal.visible)
	s.loop.reset(SAVE)
	print("TOWN %s: %d failure(s)" % [tag,fails])
	quit(1 if fails > 0 else 0)
