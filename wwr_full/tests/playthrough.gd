extends SceneTree
## Plays the same button and station entry points as a player. Time is stepped
## deterministically: this is not a first-run duration, render, or device test.
var ui: Node
var issues := 0
var timed_total := 0.0
var shifts := 0
var fights := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		issues += 1
		push_error(what)

func press(id: String) -> bool:
	var b: Button = ui.buttons.get(id)
	if not is_instance_valid(b) or b.disabled:
		check(false,"Missing or locked "+id+" in "+ui.mode)
		return false
	b.pressed.emit()
	return true

func cook() -> void:
	var cook_sim: RefCounted = ui.kitchen
	if ui.mode != "cook": return
	var seen := 0
	for j in range(5000):
		cook_sim.tick(.13)
		ui.update_live()
		if cook_sim.finished: break
		for i in range(cook_sim.orders.size()):
			var item: Dictionary = cook_sim.orders[i]
			if item.ready > cook_sim.clock or cook_sim.busy(item.recipe.steps[item.step]): continue
			press("ticket"+str(i))
			if cook_sim.needs_clean(): press("Sanitize")
			press(item.recipe.steps[item.step])
			if ui.mode=="window":
				var guest:=0
				if "steam" in ui.text.text: guest=1
				if "face" in ui.text.text: guest=2
				press("seat_"+str(guest))
				check(ui.mode=="cook","Wrong handoff at the pass")
			if item.step == item.recipe.steps.size(): seen += 1
			break
	check(cook_sim.finished and cook_sim.served == cook_sim.total and seen == cook_sim.total,"Real station buttons did not fill all tickets")
	timed_total += cook_sim.clock
	ui.settlement()
	if ui.mode=="briefing":
		press("service_a" if (ui.c.s.day+ui.line.index)%2==0 else "service_b")
		cook()
	else:
		shifts += 1

func fight() -> void:
	var arena: Node3D = ui.arena
	for i in range(1500):
		if arena.ended: break
		var e: Dictionary = {}
		var best := INF
		for t in arena.enemies:
			if t.hp <= 0: continue
			var delta: Vector3 = t.node.position-arena.actor.position
			if delta.length() < best:
				best = delta.length()
				e = t
		if arena.objective.kind == "relay" or (arena.objective.kind == "guard" and e.is_empty()):
			var target: Vector2 = arena.objective.target()
			var delta_to_goal := target-Vector2(arena.actor.position.x,arena.actor.position.z)
			arena.move = delta_to_goal.normalized() if delta_to_goal.length() > .35 else Vector2.ZERO
			arena.step(.06)
			continue
		if e.is_empty():
			arena.step(.06)
			continue
		var delta: Vector3 = e.node.position-arena.actor.position
		var toward := Vector2(delta.x,delta.z).normalized()
		arena.move = toward if best > 1.52 else Vector2.ZERO
		arena.step(.06)
		if arena.flow >= 75: press("finish")
		elif arena.assist and arena.remaining() > 2 and best < 2.1:
			ui.update_live()
			if not ui.buttons.tag.disabled: press("tag")
		elif arena.watch_hint() in ["Jab","Counter"]: press("jab")
		else: press("heavy")
	check(arena.ended and arena.won,"Combat path did not finish %s / %s" % [ui.quest.get("id","street"),arena.objective.kind])
	timed_total += arena.phase_time
	fights += 1
	ui.settlement()

func practice() -> void:
	for _i in range(3):
		ui.drill.tick(.80)
		press("drill_dodge")
		press("drill_counter")
	press("finish_drill")

func navigate() -> void:
	press("bus")
	press("bus_"+ui.c.s.district)

func run() -> void:
	ui = load("res://scenes/main.tscn").instantiate()
	ui.save_path = "user://wr-playthrough-test.save"
	ui.autoplay = true
	Engine.max_fps = 0
	root.add_child(ui)
	press("new")
	check(ui.mode == "city","New Game did not begin")
	check(ui.c.quests.size() == 14, "Missing a quest arc")
	var stages := 0
	for q in ui.c.quests: stages += q.stages.size()
	check(stages >= 44, "Missing authored stages")
	press("rest")
	press("cook")
	cook()
	check(ui.c.s.wallet == 114,"Wage loop")
	press("deposit")
	press("deposit_100")
	press("back")
	press("family")
	press("train")
	practice()
	press("fight")
	fight()
	check(ui.c.s.wins > 0,"Fight reward missing")
	for day in range(20):
		while ui.c.s.slot > 0: press("rest")
		if ui.buttons.has("callback"):
			press("callback")
			press("archive")
		if ui.buttons.has("call"):
			press("call")
			press("reply_"+str(day%2))
		else: press("rest")
		press("cook")
		cook()
	press("deposit")
	for _i in range(11):
		if ui.c.s.wallet >= 250: press("deposit_100")
	press("back")
	check(ui.c.s.districts.size() == 4,"Fund did not open all districts")
	var complete := 0
	for q in ui.c.quests:
		if q.id == "rival": continue
		press("bus")
		press("bus_"+q.district)
		for k in range(q.stages.size()):
			for _available in range(20):
				if ui.c.quest_available(q): break
				if ui.c.s.slot == 1:
					press("cook")
					cook()
				else: press("rest")
			press("quest_board")
			if not press(q.id): break
			var objective: String = ui.c.quest_stage(q).objective
			press("a" if k%2 == 0 else "b")
			if ui.mode=="pageant":
				for action in ["fr_left","shutter","fr_center","closer","shutter","fr_right","shutter","keep_1"]: press(action)
			if ui.mode=="bargain":
				for i in 3:
					press("proposal_"+str(i))
					press("proof_"+str([1,2,0][i]))
				press("table_1")
				press("sign")
			if ui.mode == "aisles":
				for aisle in 4:
					press("shelf_"+str(aisle))
					for stride in 135: ui.arena.step(.04)
					ui.check_aisle()
					press("browse")
					if aisle<3: press("pick_"+str(aisle*2))
					else: press("checkout")
			if ui.mode == "sale":
				for buyer in range(5): press("offer")
				press("close_sale")
			if ui.mode=="pickup":
				press("collect")
				for door in [0,2,1]:
					press("door_"+str(door))
					for stride in 150:
						ui.arena.step(.04)
						ui.tick_pickup(.04)
					ui.nearby_door()
					press("enter")
				check(ui.mode=="city","Daycare pickup did not finish")
			if ui.mode=="brunch":
				for plate in 3: press("piece_"+str(plate))
				press("serve_coin")
			if ui.mode=="meeting":
				for answer in [1,1,2]: press("audit_"+str(answer))
				check(ui.mode=="fight" and ui.c.quest_done("big_idea"),"Payout must precede refund desk fight")
				if ui.mode=="fight": fight()
			if ui.mode=="monitor":
				for sound in [1,2,0]:
					press("sound_"+str(sound))
					fight()
				check(ui.mode=="city","Monitor did not clear")
			if ui.mode == "landing":
				for landing in range(4):
					press("climb")
					fight()
				check(ui.mode=="city","Stairwell did not reach the roof")
			if ui.mode == "ledger":
				press("installment" if k == 0 else "balance")
				press("pay")
			if ui.mode == "dispatch":
				press("map")
				press("return_route")
				var paths := [[[1,3],[5]],[[2,4],[5,3]],[[1],[3,5],[4]]]
				for path in paths[k]:
					for d in path: press("drive_"+str(d))
					press("trip_drop")
				press("trip_finish")
			if ui.mode == "inquiry":
				for site in [2,0,1]:
					press("find_"+str(site))
					for stride in range(80): ui.arena.step(.04)
					ui.show_case_status()
					press("inspect_here")
				press("case_book")
				press("file_claim")
				press("theory_2" if q.id == "grandmas_recipe" else "theory_"+str([1,0,2][k]))
			if objective == "cook" and ui.mode == "cook": cook()
			elif objective == "fight" and ui.mode == "fight": fight()
			elif ui.mode == "drill": practice()
			elif ui.mode == "market":
				for idx in [0,2,4]: press("grocery_"+str(idx))
				press("checkout")
			elif ui.mode == "paperwork":
				for id in ["form_notice","form_contact","form_submit"]: press(id)
			if ui.mode != "city": break
		if ui.c.quest_done(q.id): complete += 1
	press("bus")
	press("bus_uptown")
	while not ui.c.quest_done("rival") and issues == 0:
		press("quest_board")
		if not press("rival"): break
		var q = ui.quest
		var objective: String = ui.c.quest_stage(q).objective
		press("b")
		if ui.mode=="rota":
			for i in 3: press("crew_"+str(i))
			press("post_rota")
		if objective == "cook" and ui.mode == "cook": cook()
		elif objective == "fight" and ui.mode == "fight": fight()
	if ui.c.quest_done("rival"): complete += 1
	var missing: PackedStringArray = []
	for q in ui.c.quests:
		if not ui.c.quest_done(q.id): missing.append(q.id)
	check(ui.c.s.get("window_log",{}).get("guests",0)==3,"No opening service handoffs")
	check(complete == 14,"Not all quest arcs complete: "+", ".join(missing))
	for district in ["home","market","river","uptown"]:
		press("bus")
		press("bus_"+district)
		for rank in 3:
			press("ladder")
			if not press("match_"+str(rank)): break
			fight()
		check(ui.c.s.get("rankings",{}).get(district,0)==3,"Missing cards: "+district)
	for i in range(600):
		if ui.c.can_finish(): break
		if ui.c.s.slot == 1:
			press("cook")
			cook()
			if ui.c.s.wallet >= 100:
				press("deposit")
				press("deposit_100")
				press("back")
		elif ui.c.s.slot == 2:
			press("family")
		else: press("rest")
	check(ui.c.can_finish(),"College gate not reached by the calendar")
	var expected: Dictionary = ui.c.s.duplicate(true)
	press("title")
	press("continue")
	check(ui.c.s == expected,"Continue changed state")
	press("college")
	for key in ["photo_0","pack_0","pack_1","seal_box","route_0","route_2","goodbye_0"]: press(key)
	check(ui.mode=="epilogue","No branch scene before credits")
	press("roll_credits")
	check(ui.mode == "credits" and ui.c.s.credits,"Credits not reached")
	var moves: Array = ui.c.s.moves.duplicate()
	press("endless")
	press("rest")
	check(ui.c.s.credits, "Endless play lost completed story")
	press("plus")
	check(ui.c.s.plus == 1 and ui.c.s.moves == moves and ui.c.s.day == 0,"NG+ carry-over failed")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	print("TIMED LOOP seconds=", snappedf(timed_total,.1), " shifts=", shifts, " fights=", fights, " (fast controller decisions; not a human duration)")
	if issues == 0: print("PASS: actual buttons, timed ticket operations, street combat, 14 arcs, cold Continue, credits, endless, and NG+")
	quit(1 if issues else 0)
