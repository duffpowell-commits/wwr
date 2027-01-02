extends SceneTree
## Run in a disposable profile with Godot 4.8 --headless --path wrr --script res://tests/clarity.gd.
## Input events go through the viewport at the project's expanded 844 x 390 resolution.
var game
var vp: SubViewport
var failed := 0
var checked := 0
const PHONE := Vector2i(Vector2(844, 390) / (390.0 / 540.0))

func _init():
	run.call_deferred()

func check(ok: bool, note: String):
	checked += 1
	failed += int(not ok)
	print("PASS " if ok else "FAIL ", note)

func settle():
	for i in 5:
		await process_frame

func touch(p: Vector2, down: bool, finger := 0):
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = p
	e.pressed = down
	vp.push_input(e, true)

func tap(p: Vector2):
	touch(p, true, 1)
	touch(p, false, 1)

func click(button: Button):
	# Godot's ordinary UI buttons receive the mouse events emulated for a tap.
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_rect().get_center()
		event.global_position = event.position
		event.pressed = down
		vp.push_input(event, true)

func card(ui: Control) -> Control:
	for child in ui.get_children():
		if child.has_meta("card") and not child.is_queued_for_deletion():
			return child.get_child(0)
	return null

func words(panel: Control) -> String:
	var out := ""
	for n in panel.find_children("*", "Label", true, false):
		out += n.text + " "
	return out

func scene(path: String, data: Dictionary):
	var node = load("res://scenes/" + path + ".gd").new()
	node.data = data
	vp.add_child(node)
	await settle()
	return node

func fight(id: String):
	var s = await scene("street", {"enc":id})
	var b = s.btn.heavy
	var panel := card(s.ui)
	for shape in [PHONE, Vector2i(960, 540), PHONE]:
		vp.size = shape
		await settle()
		var r := panel.get_global_rect()
		var hit: Rect2 = b.get_global_rect().grow(8)
		check(Rect2(Vector2.ZERO, shape).encloses(r) and not r.grow(6).intersects(hit), "%s %s briefing %s HEAVY %s" % [id, shape, r, hit])
	tap(b.get_global_rect().get_center())
	check(not s.started and s.f.duff.state != "heavy", "briefing blocks premature attacks")
	var go: Button = panel.find_children("*","Button",true,false)[0]
	var rect := go.get_global_rect()
	check(Rect2(Vector2.ZERO, PHONE).encloses(rect) and rect.size.y >= 64.0, "briefing button fully in view %s" % rect)
	click(go)
	await settle()
	tap(b.get_global_rect().get_center())
	check(s.started and s.f.duff.state == "heavy", id + " HEAVY touch starts the existing attack")
	s.free()

func home():
	var h = await scene("home", {"quiet":true})
	var l: Label = h.picker.on_lbl
	for shape in [PHONE, Vector2i(960, 540)]:
		vp.size = shape
		await settle()
		var left := INF
		var clear := true
		for x in [-3.4, 0.0, 3.0, 4.6]:
			for z in [-2.3, 0.2, 3.0]:
				h.pos = Vector2(x,z)
				h._process(.3)
				var at: Vector2 = h.cam.unproject_position(Vector3(2.75, 1.85, -2.7))
				left = minf(left, at.x - 48)
				clear = clear and not Rect2(at - Vector2(48, 27), Vector2(96, 54)).intersects(l.get_global_rect().grow(5))
		check(clear and l.get_global_rect().end.x + 5 < left and "20%" in l.text and l.size.y <= 60 and not h.phone_btn.get_global_rect().intersects(l.get_global_rect()), "TODAY %s %s fund left bound %.1f" % [shape,l.get_global_rect(),left])
	h.free()
	vp.size = PHONE

func kitchen():
	var s = await scene("kitchen", {})
	check(s.coach == null, "normal day two still has no tutorial")
	var intro := card(s.ui)
	var text := words(intro).to_lower()
	check("cyan" in text and "yellow" in text and "one plate" in text and "pass" in text and s.has_node("FryerCue"), "intro explains both colors and plates with a fixed fryer cue")
	check(Rect2(Vector2.ZERO,PHONE).encloses(intro.get_global_rect()), "intro fits %s" % intro.get_global_rect())
	click(intro.find_children("*","Button",true,false)[0])
	await settle()
	s.set_process(false)
	var k: KitchenRules = s.k
	check(s.started, "START SHIFT accepts input")
	# Let ordinary tickets arrive, without a serve.
	while k.tickets.size() < 4 and not k.done():
		k.step(.25)
	s._refresh_rail()
	await settle()
	var a: Vector2 = s.cam.unproject_position(Vector3(-2.1, 2.93, -4))
	var b: Vector2 = s.cam.unproject_position(Vector3(2.1, 2.31, -4))
	var sign := Rect2(a,b-a).grow(5)
	var rects := []
	var avoid := [load("res://scripts/pause_menu.gd").spot(PHONE.x), s.use_btn.get_global_rect(),
		Rect2(69, 279, 202, 202), sign, s.score_lbl.get_global_rect(), s.clock.get_global_rect()]
	var clear := true
	for c in s.rail.get_children():
		var r: Rect2 = c.get_global_rect()
		clear = clear and c.visible and Rect2(Vector2.ZERO,PHONE).encloses(r)
		for other in avoid:
			clear = clear and not r.intersects(other)
		for other in rects:
			clear = clear and not r.intersects(other)
		rects.append(r)
	check(rects.size()==4 and clear,"tickets %s sign %s score %s" % [rects,sign,s.score_lbl.get_global_rect()])
	while not k.done():
		k.step(.25)
	var cash: float = game.cash
	await s._finish()
	await settle()
	var feedback := words(card(s.ui))
	print(feedback)
	check("You lost a table" in feedback and k.burnt == 0 and k.served == 0 and k.missed > 0 and "fryer" not in feedback.to_lower() and "Burnt 0" in feedback and game.cash == cash + 66, "truthful F and original wage")
	s.free()

func service():
	game.new_game()
	game.run_seed = 42
	game.set_slot("shift")
	var s = await scene("kitchen", {})
	click(card(s.ui).find_children("*","Button",true,false)[0])
	await settle()
	s.set_process(false)
	var k: KitchenRules = s.k
	check(s.started, "first shift entered through the real button")
	var start: Vector2 = s.stick.get_global_rect().get_center()
	touch(start,true)
	var calls := []
	for i in 1200:
		if k.served > 0: break
		var n: Dictionary = s.coach.point(k)
		if n.is_empty(): break
		var goal: Vector2 = k._reach_point(k.stations[n.station].pos)
		var drag := InputEventScreenDrag.new()
		drag.position = start + (goal-k.chef).limit_length(1.0)*88
		vp.push_input(drag,true)
		s._process(1.0/60)
		if goal.distance_to(k.chef) < .17 and k.nearest_station()==n.station and s.use_btn.enabled:
			calls.append([s.hint_lbl.text,s.use_btn.text])
			tap(s.use_btn.get_global_rect().get_center())
	touch(start,false)
	check(k.served == 1 and k.wrong == 0 and k.burnt == 0 and calls.size() == 8 and "YELLOW" in calls[1][0] and "SAME PLATE" in calls[5][0] and "PASS" in calls[7][0], "first burger via stick and USE touches %s" % [calls])
	s.free()

func upright():
	var prompt = load("res://scripts/turn_phone.gd").new()
	prompt.on = true
	vp.add_child(prompt)
	vp.size = Vector2i(Vector2(390, 844) / (390.0 / 960.0))
	await settle()
	check(game.held() and prompt.visible and prompt.words.text.contains("SIDEWAYS"), "390 x 844 rotate prompt holds play")
	vp.size = PHONE
	await settle()
	check(not game.held() and not prompt.visible, "returning to 844 x 390 releases it")
	prompt.free()

func recovery():
	# A failed opening shift gets cues on day two. Normal second shifts keep the original fade.
	game.new_game()
	game.debug_jump(2)
	game.run_seed = 42
	game.set_slot("shift")
	game.last_grade = "F"
	game.bad_shifts = 1
	game.add_buff("madison")
	var s = await scene("kitchen", {})
	click(card(s.ui).find_children("*","Button",true,false)[0])
	await settle()
	s.set_process(false)
	check(s.coach != null and s.mark.visible, "help after an F opener")
	var k: KitchenRules = s.k
	while not k.done():
		k.step(.25)
	await s._finish()
	await settle()
	var grade := words(card(s.ui))
	check("Served 0 · Walked 4 · Burnt 0" in grade and "fryer" not in grade and game.last_pay == 66.0, "repeat after F " + grade.replace("\n"," "))
	s.free()
	game.new_game()
	game.slot = "shift"
	game.run_seed = 42
	s = await scene("kitchen", {})
	click(card(s.ui).find_children("*","Button",true,false)[0])
	await settle()
	s.set_process(false)
	k = s.k
	k.held = "plate"
	k.held_plate = ["bun"]
	k.stations.plate_a.plate = ["patty"]
	s.coach.done["plate"] = 3
	s._coach()
	check(s.mark.visible and "CAN'T COMBINE" in s.hint_lbl.text and s.mark.ring.position.x == k.stations.plate_b.pos.x, "split plates point back to the empty station, even after repeated attempts")
	k.held = "fries_raw"
	k.held_plate = []
	k.tickets[0].dish = "ringside"
	k.chef = k._reach_point(k.stations.fryer.pos)
	s._process(.016)
	var cue = s.get_node_or_null("FryerCue")
	check(cue != null and cue.visible and cue.position == Vector3(k.chef.x, .03,k.chef.y) and not s.ring.visible and "CYAN" in s.hint_lbl.text and k.hint() == "COOK FRIES", "fixed fryer target matches actual usable spot")
	tap(s.use_btn.get_global_rect().get_center())
	check(k.stations.fryer.item == "fries_raw", "touch starts fries on cyan")
	k.served = 1
	k.held = "bun"
	k.tickets[0].dish = "knockout"
	s._coach()
	check(not s.mark.visible, "practiced cues fade after a successful service")
	s.free()

func run():
	game = root.get_node("Game")
	game.meta = {"sfx": false, "finished": 0}
	game.muted = true
	for key in ["save_path","real_save","meta_path","try_path","photo_path"]:
		game.set(key, "user://clarity_" + key)
	game.new_game()
	game.debug_jump(2)
	game.run_seed = 42
	game.add_buff("madison")
	vp = SubViewport.new()
	vp.size = PHONE
	vp.own_world_3d = true
	root.add_child(vp)
	for id in ["bus_seat","dine_dash","porch_pirate"]:
		await fight(id)
	await home()
	game.set_slot("shift")
	await kitchen()
	await service()
	await recovery()
	await upright()
	vp.free()
	await settle()
	print("CLARITY %d checks %d failed" % [checked,failed])
	quit(1 if failed or checked != 36 else 0)
