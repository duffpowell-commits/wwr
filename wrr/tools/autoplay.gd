extends Node
## Plays the night by itself: a bot in the kitchen, on the pads and out back, pressing what a player presses. Saves a
## picture of every screen and prints PASS / FAIL. `--segments=night,lose,resume,pause,phone`; `web_kill` only for
## tools/web_save_check.mjs.

const Bots = preload("res://tools/bots.gd")
var out_dir := "user://autoplay"
var main: Node
var fails := 0
var shot_n := 0
var segments := ["night", "lose", "resume", "pause", "cards", "punch"]

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.save_path = "user://autoplay_save.json"  # never the player's own
	Game.meta_path = "user://autoplay_settings.json"
	Game.night = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--segments="):
			segments = Array(a.get_slice("=", 1).split(","))
	_run.call_deferred()

func _run() -> void:
	await get_tree().process_frame
	for s in segments:
		print("SEGMENT ", s)
		await call("seg_" + s)
	print("AUTOPLAY PASS" if fails == 0 else "AUTOPLAY FAIL (%d)" % fails)
	get_tree().quit(0 if fails == 0 else 1)

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func shot(what: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	shot_n += 1
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(out_dir.path_join("%02d_%s.png" % [shot_n, what]))

func has_button(text: String) -> bool:
	return main.find_children("*", "Button", true, false).any(func(b): return b.is_visible_in_tree() and b.text == text)

func press(text: String) -> void:
	for i in 60:
		if Ui.press(main, text):
			await wait(.25)
			return
		await wait(.1)
	check(false, "button '%s' found" % text)

func wait_scene(what: String, timeout := 8.0) -> Node:
	var t := 0.0
	while (not is_instance_valid(main.current) or main.current.name != what) and t < timeout:
		await wait(.1)
		t += .1
	check(is_instance_valid(main.current) and main.current.name == what, "%s comes up" % what)
	await wait(.4)
	return main.current

func touch(at: Vector2, pressed: bool, index := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.position = get_viewport().get_final_transform() * at
	e.pressed = pressed
	e.index = index
	Input.parse_input_event(e)

func tap_at(at: Vector2) -> void:
	touch(at, true)
	await frames(3)
	touch(at, false)
	await frames(2)
	await wait(.4)

# ---------------------------------------------------------------- one part of a round at a time
func do_rush(tag := "", idle := false) -> void:
	var k: Node = await wait_scene("Kitchen")
	if tag != "":
		await shot(tag + "_rush_card")
	await press("START COOKING")
	k.bot_driven = true
	k.bot = Bots.kitchen if not idle else func(_k): return {"move": Vector2.ZERO, "use": false}
	Engine.time_scale = 4.0
	var pic := tag != ""
	while not k.finished:
		if pic and k.k.time > 26:
			pic = false
			Engine.time_scale = .05
			await shot(tag + "_rush")
			Engine.time_scale = 4.0
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await wait(1.2)
	if tag != "":
		await shot(tag + "_rush_done")
	await press("TO THE PADS")

func do_pads(tag := "", good := true) -> void:
	var g: Node = await wait_scene("Training")
	if tag != "":
		await shot(tag + "_pads_card")
	await press("GLOVES ON")
	var pic := tag != ""
	while not g.finished:
		if g.dr.current() != "":
			if pic:
				await shot(tag + "_pads")
				pic = false
			if g.dr.current() != "" and good:
				g.press(g.dr.current())
		await get_tree().process_frame
	await wait(.3)
	if tag != "":
		await shot(tag + "_pads_done")
	await press("OUT BACK")

func do_fight(tag := "", win := true) -> void:
	var s: Node = await wait_scene("Street")
	if tag != "":
		await shot(tag + "_fight_card")
	await press("PUT 'EM UP")
	s.bot_driven = true
	var t := 0.0
	var pics := 0
	Engine.time_scale = 1.0 if tag != "" else 2.0
	while not s.over and t < 240:
		var b: Dictionary = Bots.fight(s.f, .9) if win else {"move": Vector2.ZERO, "action": ""}
		s.bot_move = b.move
		if b.action != "":
			s.press(b.action)
		if tag != "" and ((pics == 0 and t > 2.5) or (pics == 1 and t > 7) or (pics == 2 and s.boss and s.f.broken > 1.5)):
			pics += 1
			await shot("%s_fight_%d" % [tag, pics])
		await get_tree().process_frame
		t += get_process_delta_time()
	Engine.time_scale = 1.0
	check(s.over, "%s: the fight ends (%.0f s, %s, %d health left)" % [s.enc.title, t, s.f.result, int(s.f.duff.hp)])
	if win:
		check(s.f.result == "win", "%s: the bot wins it" % s.enc.title)
	for i in 60:
		if has_button("CONTINUE") or has_button("ONE MORE GO"):
			break
		await wait(.1)
	if tag != "":
		await shot(tag + "_ko")

func seg_night() -> void:
	main.goto("title")
	await wait_scene("Title")
	await shot("title")
	await press("START THE SHIFT")
	await shot("open")
	await press("YES, SONNY")
	for r in Night.ROUNDS:
		await do_rush("r%d" % (r + 1))
		await do_pads("r%d" % (r + 1))
		await do_fight("r%d" % (r + 1))
		check(int(Game.night.round) == r + 1 and Game.night.rounds.size() == r + 1 and Game.night.moves.size() == r + 1, "round %d is in the record, with its move" % (r + 1))
		await press("CONTINUE")
		await wait_scene("Shape")
		await shot("r%d_shape_before" % (r + 1))
		await wait(2.6)
		await shot("r%d_shape_after" % (r + 1))
		await press(["ROUND TWO", "ROUND THREE", "GO SEE WHO IT IS"][r])
	await do_fight("boss")
	check(Game.night.boss_won and Game.night.stage == "over", "the last man is down, and the night's over")
	await press("CONTINUE")
	await wait_scene("Grade")
	await wait(.5)
	await shot("grade")
	check(Game.night.best.score == Night.score(Game.night), "the best night is kept: %s" % [Game.night.best])
	await press("LOCK UP")
	await wait_scene("Title")
	check(not has_button("CONTINUE"), "locked up: nothing to continue")
	await shot("title_after")

## The screens between rounds and the grade, without playing up to them: nothing sits on anything else.
func seg_cards() -> void:
	Game.new_night()
	for r in Night.ROUNDS:
		Game.night = Night.close_round(Game.night, {"grade": "A", "rating": .9, "pads": 7, "move": ""}, true)
		main.goto("shape")
		var sc: Node = await wait_scene("Shape")
		await wait(2.8)
		var line: Control
		var on: Control
		for c in sc.ui.get_children():
			if c is Label and c.text.begins_with("SONNY"): line = c
			if c is BaseButton: on = c
		check(line.position.y + line.get_minimum_size().y <= on.position.y, "round %d: Sonny's line clears the button (%d, %d)" % [r + 1, line.position.y + line.get_minimum_size().y, on.position.y])
		await shot("shape_%d" % (r + 1))
	Game.night.boss_won = true
	Game.night.stage = "over"
	Game.night["best"] = {"score": Night.score(Game.night), "grade": Night.grade(Night.score(Game.night))}
	main.goto("grade")
	var g: Node = await wait_scene("Grade")
	var duff: Node3D
	for c in g.get_children():
		if c.has_meta("posture"): duff = c
	var at := {}  # read as the skeleton finishes: a modifier's arms are only there until the frame is drawn
	duff.skeleton.skeleton_updated.connect(func(): for b in ["LeftHand", "RightHand", "Head"]: at[b] = duff.skeleton.get_bone_global_pose(duff.skeleton.find_bone(b)).origin.y)
	await wait(1.6)
	check(Night.grade(Night.score(Game.night)).begins_with("A") and minf(at.LeftHand, at.RightHand) > at.Head, "a good night ends with both his fists in the air")
	await shot("grade_a")

## RED RIGHT HAND, the same punch in every shape he's in tonight (the page's clip is cut from this).
func seg_punch() -> void:
	Game.new_night()
	for r in Night.ROUNDS:
		main.goto("street")
		var st: Node = await wait_scene("Street")
		st.bot_driven = true
		await press("PUT 'EM UP")
		await wait(.3)
		st.f.duff.pos = Vector2(-1.1, .8)
		st.f.duff.state = "idle"
		st.f.duff.heat = 100.0
		for i in st.f.foes.size():
			st.f.foes[i].pos = Vector2(.2, .8) if i == 0 else Vector2(3.6 + i, -1.6)
			st.f.foes[i].state = "held" if i == 0 else "ko"
			st.f.foes[i].t = 60.0
			if i > 0: st.f.foes[i].hp = 0.0
		st.f.foes[0].hp = 20.0  # the last punch of the fight
		await frames(3)
		st.press("finisher")
		check(st.red_hand != null and st.duff.current.ends_with(RedRightHand.CLIP), "round %d: FINISH is the punch, not a kick (%s)" % [r + 1, st.duff.current])
		for beat in [["coil", RedRightHand.COIL * .9], ["hit", RedRightHand.HIT]]:
			while st.red_hand and st.red_hand.at < beat[1]:
				await frames(1)
			await shot("punch_%d_%s" % [r + 1, beat[0]])
		while not has_button("CONTINUE"):
			await frames(1)
		check(st.red_hand == null, "round %d: the K.O. card waits until he's done" % (r + 1))
		Game.night.stage = "night"

## Lose everything: nobody gets stuck, and the night still ends in a grade.
func seg_lose() -> void:
	Game.new_night()
	main.night_goes_on()
	for r in Night.ROUNDS:
		await do_rush("", true)
		await do_pads("", false)
		await do_fight("", false)
		check(not Game.night.rounds[r].won and int(Game.night.round) == r + 1, "round %d lost, and the night goes on" % (r + 1))
		await press("CONTINUE")
		await wait_scene("Shape")
		await wait(2.6)
		await press(["ROUND TWO", "ROUND THREE", "GO SEE WHO IT IS"][r])
	await do_fight("", false)
	await shot("boss_lost")
	check(int(Game.night.boss_tries) == 1 and Game.night.stage == "night", "lost to the last man: one go gone")
	await press("ONE MORE GO")
	await do_fight("", false)
	await press("CALL IT A NIGHT")
	await wait_scene("Grade")
	await shot("grade_f")
	check(Night.grade(Night.score(Game.night)) == "F", "nothing done all night is an F")

## Closed at every point a fight's result shows, and opened again from disk.
func seg_resume() -> void:
	for won in [true, false]:
		for after in ["the K.O. card", "the card after it"]:
			Game.new_night()
			main.night_goes_on()
			Game.turn = {"grade": "A", "rating": .9, "pads": 6, "move": "counter"}
			main.goto("street")
			await quick(won)
			if after != "the K.O. card":
				await press("CONTINUE")
				await wait_scene("Shape")
			await reopen()
			check(Game.night.rounds.size() == 1 and Game.night.rounds[0].won == won and int(Game.night.round) == 1 and Game.night.moves == ["counter"], "round one %s, closed on %s: it's there once" % ["won" if won else "lost", after])
			await press("CONTINUE")
			check(main.current.name == "Kitchen" and int(Game.night.round) == 1, "CONTINUE is round two")
	for won in [true, false]:
		Game.new_night()
		Game.night.round = 3
		Game.save_game()
		main.night_goes_on()
		await quick(won)
		await reopen()
		check(Game.night.boss_won == won and int(Game.night.boss_tries) == 1, "the last man %s, closed on the card: it's there once" % ("beaten" if won else "won"))
		await press("CONTINUE")
		await wait(.4)
		check(main.current.name == ("Grade" if won else "Street"), "CONTINUE is %s" % ("Sonny's grade" if won else "another go"))
	Game.new_night()
	main.night_goes_on()
	await do_rush()
	await reopen()
	check(Game.night.rounds.is_empty() and int(Game.night.round) == 0, "closed after the rush: the round starts over, and nothing's counted")

func quick(won: bool) -> void:
	var s: Node = await wait_scene("Street")
	await press("PUT 'EM UP")
	s.f.result = "win" if won else "lose"
	for i in 60:
		if has_button("CONTINUE") or has_button("ONE MORE GO"):
			return
		await wait(.1)

func reopen() -> void:
	Game.night = {}
	Game.turn = {}
	check(Game.load_game(), "the save opens")
	main.goto("title")
	await wait_scene("Title")

func seg_pause() -> void:
	Game.new_night()
	main.night_goes_on()
	var k: Node = await wait_scene("Kitchen")
	check(not main.pause_menu.btn.visible, "no pause button behind a card")
	await press("START COOKING")
	await wait(.8)
	check(main.pause_menu.btn.visible, "a pause button once it's running")
	await shot("pause_button")
	await tap_at(main.pause_menu.btn.get_global_rect().get_center())
	var at: float = k.k.time
	await wait(1.0)
	check(main.pause_menu.open and is_equal_approx(k.k.time, at), "the kitchen stands still")
	await shot("paused")
	await press("RESUME")
	await wait(.5)
	check(k.k.time > at, "and carries on")
	main.pause_menu.pause()
	await wait(.2)
	await press("QUIT")
	await wait_scene("Title")
	check(has_button("CONTINUE") and not get_tree().paused, "QUIT is the title, with the night still on")

## tools/web_save_check.mjs plays this in a real browser and kills it. WEB lines tell it when.
func seg_web_lost() -> void:
	await seg_web_kill(false)

func seg_web_kill(won := true) -> void:
	Game.new_night()
	Game.night.seed = 5
	Game.turn = {"grade": "A", "rating": .9, "pads": 6, "move": "counter"}
	await web_fight(won)
	await web_card(["CONTINUE"])

## The same at the boss: put down, lost to, and lost to and called a night.
func seg_web_boss() -> void:
	await web_boss(true)

func seg_web_boss_lost() -> void:
	await web_boss(false)

func seg_web_call() -> void:
	await web_boss(false, true)

func web_boss(won: bool, call_it := false) -> void:
	Game.new_night()
	for i in Night.ROUNDS:
		Game.night = Night.close_round(Game.night, {"grade": "A", "rating": .9, "pads": 6, "move": ""}, true)
	await web_fight(won)
	if call_it:
		while not has_button("CALL IT A NIGHT"):
			await frames(1)
		await press("CALL IT A NIGHT")
		await web_card(["LOCK UP"])
	else:
		await web_card(["CONTINUE"] if won else ["ONE MORE GO"])

func web_fight(won: bool) -> void:
	main.goto("street")
	await press("PUT 'EM UP")
	await wait(3.0)
	print("WEB FIGHT")
	await wait(1.0)
	main.current.f.result = "win" if won else "lose"

func web_card(words: Array) -> void:
	var held := 0
	while not words.any(has_button):
		if has_button("GO ON ANYWAY"):
			if held == 0:
				held = Time.get_ticks_msec()
				print("WEB HELD")
			elif Time.get_ticks_msec() - held > 15000:  # the browser never answered, so he goes on without it
				Ui.press(main, "GO ON ANYWAY")
		await frames(1)
	print("WEB KO")
	print("WEB SAID " + "|".join(get_tree().get_nodes_in_group("kept").map(func(l): return l.get_child(0).text)))
	await wait(600.0)
