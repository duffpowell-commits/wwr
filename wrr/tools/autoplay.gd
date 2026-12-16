extends Node
## Plays one whole in-game day through the real screens, with real touch events on the stick and
## the USE button for the first steps, then the play bots. Saves a screenshot at every stage.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 -- --autoplay=<dir>
## Prints PASS/FAIL lines, then "AUTOPLAY PASS" or "AUTOPLAY FAIL".

const Bots = preload("res://tools/bots.gd")

var out_dir := "user://autoplay"
var main: Node
var fails := 0
var shot_n := 0

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.save_path = "user://autoplay_save.json"
	Game.delete_save()
	for p in Game.photos.values():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	shot_n += 1
	var img := get_viewport().get_texture().get_image()
	if img:
		var path := out_dir.path_join("%02d_%s.png" % [shot_n, name])
		img.save_png(path)
		print("SHOT ", path)

func press(text: String) -> void:
	for i in 40:
		if Ui.press(main, text):
			await wait(.25)
			return
		await wait(.1)
	check(false, "button '%s' found" % text)

## Events arrive in window pixels; scenes lay out in the 960x540 canvas. Convert like a real finger.
func win(at: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * at

func touch(at: Vector2, pressed: bool, index := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.position = win(at)
	e.pressed = pressed
	e.index = index
	Input.parse_input_event(e)

func drag(at: Vector2, index := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.position = win(at)
	e.index = index
	Input.parse_input_event(e)

## Screen point of a Control's centre (the CanvasLayer is unscaled, so global == canvas coords).
func centre(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

func walk_to(home: Node, at: Vector2, timeout := 8.0) -> void:
	var t := 0.0
	var last: Vector2 = home.pos
	var stuck := 0.0
	while home.pos.distance_to(at) > .25 and t < timeout:
		var dir: Vector2 = (at - home.pos).normalized()
		if stuck > .4:
			dir = (dir + Vector2(-dir.y, dir.x)).normalized()
		home.bot_move = dir
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		stuck = stuck + dt if home.pos.distance_to(last) < .01 else 0.0
		last = home.pos
	home.bot_move = Vector2.ZERO
	await wait(.15)

func _run() -> void:
	await wait(1.0)
	await shot("title")
	await press("NEW GAME")
	await wait(1.0)
	var home: Node = main.current
	check(home.name == "Home" and Game.slot == "morning" and Game.day == 1, "new game opens the apartment on day 1 morning")
	await shot("morning")
	# Real touch: drag the thumbstick, Duff walks.
	var s: Control = home.stick
	var c := s.global_position + Vector2(150, s.size.y - 150)
	var before: Vector2 = home.pos
	touch(c, true, 0)
	for i in 20:
		drag(c + Vector2(60, -80), 0)
		await get_tree().process_frame
	touch(c + Vector2(60, -80), false, 0)
	check(home.pos.distance_to(before) > .3, "a real touch drag on the stick walks Duff (%.2f m)" % home.pos.distance_to(before))
	await walk_to(home, home.SPOTS.crib.at)
	check(home.near == "crib", "standing at the crib offers FEED OCTAVIA")
	# Real touch: tap the USE button with a second finger (index 1).
	touch(centre(home.use_btn), true, 1)
	touch(centre(home.use_btn), false, 1)
	await wait(.6)
	await shot("morning_activity")
	await wait(2.6)
	check(Game.family == 1 and Game.activity_done, "the morning activity counts and spends the slot")
	await walk_to(home, home.SPOTS.door.at)
	home.use()
	await wait(.8)
	await shot("bus")
	await press("NEXT")
	await wait(1.0)
	var kitchen: Node = main.current
	check(kitchen.name == "Kitchen", "the door leads to the shift at The Ninth Round")
	await shot("shift_intro")
	await press("START SHIFT")
	kitchen.bot_driven = true
	Engine.time_scale = 4.0
	var cool := 0.0
	var mid_shot := false
	while not kitchen.finished:
		var inp := Bots.kitchen(kitchen.k)
		kitchen.bot_move = inp.move
		cool -= get_process_delta_time()
		if inp.use and cool <= 0:
			kitchen.press_use()
			cool = .12
		if not mid_shot and kitchen.k.time > 40 and kitchen.k.held != "":
			mid_shot = true
			Engine.time_scale = 1.0
			await shot("shift")
			Engine.time_scale = 4.0
		await get_tree().process_frame
	Engine.time_scale = 1.0
	check(kitchen.k.served >= 5, "the shift serves real tickets (%d served, grade %s)" % [kitchen.k.served, kitchen.k.grade()])
	await wait(1.2)
	await shot("shift_grade")
	check(Game.last_grade != "" and Game.cash > Tune.START_CASH, "grade sets tips and pay lands in cash (%s)" % Economy.money(Game.cash))
	var cash_after_shift := Game.cash
	await press("CLOCK OUT")
	await wait(.6)
	await shot("walk_home")
	await press("FIGHT")
	await wait(1.0)
	var street: Node = main.current
	check(street.name == "Street", "the walk home turns into a street fight")
	await shot("fight_intro")
	await press("PUT 'EM UP")
	street.bot_driven = true
	Engine.time_scale = 1.5
	var shots := {}
	var saw_grab := false
	var saw_finisher := false
	while not street.over:
		var inp := Bots.fight(street.f)
		street.bot_move = inp.move
		if inp.action != "":
			if inp.action == "grab":
				saw_grab = true
			if inp.action == "finisher":
				saw_finisher = true
				if not shots.has("finisher"):
					shots.finisher = true
					street.press("finisher")
					Engine.time_scale = 1.0
					await wait(.35)
					await shot("finisher")
					Engine.time_scale = 1.5
					continue
			street.press(inp.action)
		if not shots.has("fight") and street.f.time > 2.5:
			shots.fight = true
			Engine.time_scale = 1.0
			await shot("fight")
			Engine.time_scale = 1.5
		await get_tree().process_frame
	Engine.time_scale = 1.0
	check(saw_grab, "Duff grabs the trash can lid")
	check(saw_finisher, "the heat meter fills and a finisher lands")
	check(street.f.result == "win", "the bot wins the fight (result %s)" % street.f.result)
	check(is_equal_approx(Game.cash, cash_after_shift), "the fight didn't change cash")
	await wait(2.0)
	await shot("fight_end")
	await press("GO HOME")
	await wait(1.0)
	home = main.current
	check(home.name == "Home" and Game.slot == "evening", "home for the evening")
	await shot("evening")
	await walk_to(home, home.SPOTS.jar.at, 10.0)
	check(home.near == "jar", "the jar on the fridge is in reach")
	home.use()
	await wait(.5)
	await shot("jar")
	var fund_before := Game.fund
	await press("SPARE")
	await wait(1.0)
	check(Game.fund >= 100 and fund_before < 100, "depositing tonight's money crosses $100 (%s)" % Economy.money(Game.fund))
	var ms: Node = main.current
	check(ms.name == "Milestone", "the $100 milestone moment plays")
	await wait(1.5)
	await shot("milestone")
	await wait(3.2)
	await shot("fridge_photo_card")
	check(Game.photos.has("100") and FileAccess.file_exists(Game.photos["100"]), "the milestone photo was saved for the fridge")
	check(Game.perks.has("bus_pass") and Game.quests.has("brittanys_big_idea"), "perk + story unlock applied")
	await press("NEXT")
	await shot("perk")
	await press("NEXT")
	await shot("quest_unlock")
	await press("NEXT")
	await wait(1.0)
	home = main.current
	check(home.name == "Home" and home.find_child("Photo100", true, false) != null, "the photo hangs on the fridge")
	await shot("fridge")
	await walk_to(home, home.SPOTS.couch.at, 10.0)
	home.use()
	await wait(3.2)
	check(Game.slot == "night" and Game.bond == 1, "the evening activity moves the day to night")
	await shot("night")
	await walk_to(home, home.SPOTS.bed.at, 10.0)
	home.use()
	await wait(.8)
	await shot("bills")
	check(Game.day == 2 and Game.slot == "morning", "sleeping pays the bills and starts day 2")
	await press("NEXT")
	await shot("day2_card")
	await press("WAKE UP")
	await wait(1.2)
	await shot("day2_morning")
	var snapshot := Game.to_dict()
	Game.day = 99
	check(Game.load_game() and Game.day == 2 and is_equal_approx(Game.fund, snapshot.fund) and Game.milestones == [100],
		"the save reloads day 2 with the fund and the milestone")
	var log_path := out_dir.path_join("play_log.txt")
	var lf := FileAccess.open(log_path, FileAccess.WRITE)
	if lf:
		lf.store_string("\n".join(Game.play_log) + "\n")
	print("PLAYLOG ", log_path)
	print("AUTOPLAY PASS" if fails == 0 else "AUTOPLAY FAIL (%d)" % fails)
	get_tree().quit(0 if fails == 0 else 1)
