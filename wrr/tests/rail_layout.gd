extends "res://tests/clarity.gd"
## Run in a disposable profile. Exercise live ticket creation and viewport resizing.
const STANDARD := Vector2i(960, 540)

func run():
	game = root.get_node("Game")
	game.meta = {"sfx": false, "finished": 0}
	game.muted = true
	for key in ["save_path", "real_save", "meta_path", "try_path", "photo_path"]:
		game.set(key, "user://rail_" + key)
	vp = SubViewport.new()
	vp.size = STANDARD
	vp.own_world_3d = true
	root.add_child(vp)
	for sample in [[1,42], [2,42], [4,1], [6,4], [9,6], [7,2], [12,42]]:
		await shift(sample[0], sample[1])
	vp.free()
	await settle()
	print("RAIL %d checks %d failed" % [checked, failed])
	quit(1 if failed or checked != 125 else 0)

func shift(day: int, run_seed: int):
	game.new_game()
	if day > 1:
		game.debug_jump(day)
	game.run_seed = run_seed
	game.set_slot("shift")
	if day <= 2:
		game.add_buff("madison")
	var s = await scene("kitchen", {"mode":"cookoff"} if day == 12 else {})
	click(card(s.ui).find_children("*", "Button", true, false)[0])
	await settle()
	s.set_process(false)
	var k: KitchenRules = s.k
	while not k.done() and (k.tickets.size() < 4 or (day == 6 and k.catering_issued < 2)):
		k.step(.25)
	k.take_events()
	check(s.started and k.tickets.size() == 4, "day %d seed %d live %s %s %s" % [day,run_seed,k.incident,k.duty,k.tickets.map(func(t): return t.dish)])
	for step in (3 if day == 6 else 1):
		# Advance the two marked orders into the upper pair by serving the oldest
		# ticket with fixture food, then waiting for the next real arrival.
		if step:
			k.held = "plate"
			k.held_plate = KitchenRules.MENU[k.tickets[0].dish].needs.duplicate()
			k._serve()
			while k.tickets.size() < 4 and not k.done():
				k.step(.25)
			k.take_events()
			check(k.tickets.size() == 4 and k.tickets[2-step].get("incident_goal",false), "marked order moved up %d" % step)
		for shape in [STANDARD, PHONE]:
			vp.size = shape
			await settle()
			s._process(0)
			await settle()
			await inspect_rail(s, shape)
	if day == 2:
		await upright()
		vp.size = STANDARD
		await settle()
		s._process(0)
		await settle()
		await inspect_rail(s, STANDARD)
	s.free()

func inspect_rail(s, shape: Vector2i):
	var a: Vector2 = s.cam.unproject_position(Vector3(-2.1, 2.93, -4))
	var b: Vector2 = s.cam.unproject_position(Vector3(2.1, 2.31, -4))
	var sign := Rect2(a,b-a).grow(5)
	var avoid := [load("res://scripts/pause_menu.gd").spot(shape.x).grow(8), s.use_btn.get_global_rect().grow(8),
		Rect2(69,279,202,202), s.score_lbl.get_global_rect(), s.clock.get_global_rect()]
	if s.incident_lbl != null and s.incident_lbl.visible:
		avoid.append(s.incident_lbl.get_global_rect())
	var cards := []
	var hud := true
	var clear := true
	var content := true
	for i in s.rail.get_child_count():
		var c: Control = s.rail.get_child(i)
		var r := c.get_global_rect()
		var tk: Dictionary = s.k.tickets[i]
		var dish: Dictionary = KitchenRules.MENU[tk.dish]
		var text := words(c).replace("\n"," ")
		content = content and c.visible and dish.name.to_upper() in text and " + ".join(dish.needs).to_upper() in text
		if tk.get("regular",false):
			content = content and s.REGULAR.name in text
		if s.k.incident == "catering_rush" and tk.get("incident_goal",false):
			content = content and "CATERING" in text
		var bars := c.find_children("*", "ProgressBar", true, false)
		content = content and bars.size() == 1 and bars[0].size.x >= 130 and bars[0].size.y >= 10
		for child in c.find_children("*", "Control", true, false):
			content = content and r.encloses(child.get_global_rect())
		hud = hud and Rect2(Vector2.ZERO,shape).encloses(r)
		for other in avoid + cards:
			hud = hud and not r.grow(3).intersects(other)
		clear = clear and not r.grow(5).intersects(sign)
		cards.append(r)
	var note := "Day %d %s" % [game.day,shape]
	check(cards.size() == 4 and cards[0].position.y == cards[1].position.y and cards[0].end.x < cards[1].position.x and cards[2].position.x == cards[0].position.x and cards[3].position.x == cards[0].position.x and cards[2].position.y > maxf(cards[0].end.y, cards[1].end.y) and cards[3].position.y > cards[2].end.y, note + " two on top then two down the left")
	if shape == PHONE:
		var fit := Transform2D.IDENTITY.scaled(Vector2(844, 390) / Vector2(shape))
		print("PROJECTED 844x390 sign ", fit * sign, " cards ", cards.map(func(r): return fit * r))
	check(clear, "%s sign %s tickets %s" % [note, sign, cards])
	check(hud, "%s controls, goals and other tickets clear %s" % [note,avoid.back()])
	check(content and cards.size() == 4, note + " ordered dishes, parts, flags and bars")
	for line in game.lines.sonny.missed:
		for i in 64:
			seed(i)
			if game.line("sonny/missed") == line:
				seed(i)
				break
		s._on_event("missed:knockout")
		await settle()
		var l: Label = s.feedback_label
		await create_timer(.14).timeout
		var bounds := l.get_global_rect()
		for child in l.get_children():
			if child is Control:
				bounds = bounds.merge(child.get_global_rect())
		check(l.text == line and Rect2(Vector2.ZERO,shape).encloses(bounds) and not cards.any(func(r): return r.grow(5).intersects(bounds)), "%s missed %s %s" % [note,l.text,bounds])
		l.free()
		await settle()
