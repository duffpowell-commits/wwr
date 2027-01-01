extends Node
## Plays one whole in-game day through the real screens, with real touch events on the stick and
## the USE button for the first steps, then the play bots. Saves a screenshot at every stage.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 -- --autoplay=<dir>
## Prints PASS/FAIL lines, then "AUTOPLAY PASS" or "AUTOPLAY FAIL".

const Bots = preload("res://tools/bots.gd")
const Nursery = preload("res://scripts/nursery.gd")
const OwnFiles = preload("res://tools/own_files.gd")

var out_dir := "user://autoplay"
var main: Node
var fails := 0
var shot_n := 0
var fights := 1  ## which fights the bars segment plays at a fixed rate (FIGHTS=): the same number is the same punches every time
var fps := 0  ## the fixed frame rate this run was started with (FPS=), 0 = as fast as it draws

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.save_path = "user://autoplay_save.json"
	Game.real_save = "user://autoplay_real_save.json"  # stands in for the player's own: the real files are never opened
	Game.try_path = "user://autoplay_try.json"
	Game.meta_path = "user://autoplay_meta.json"
	Game.photo_path = "user://autoplay_photo_"
	own = OwnFiles.list()
	Game.meta.merge({"finished": 0, "best_fund": 0.0, "endings": [], "lite": false}, true)
	Game.save_meta()
	Game.delete_save()
	for p in Game.photos.values():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_run.call_deferred()

## The player's own files, by content: autoplay stands beside them and never changes or makes one.
var own := {}

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	shot_n += 1
	var img := get_viewport().get_texture().get_image()
	if img:
		var path := out_dir.path_join("%02d_%s.png" % [shot_n, name])
		img.save_png(path)
		print("SHOT ", path)

func has_button(text: String) -> bool:
	return main.find_children("*", "Button", true, false).any(func(b): return b.is_visible_in_tree() and b.text == text)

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

func touch(at: Vector2, pressed: bool, index := 0, canceled := false) -> void:
	var e := InputEventScreenTouch.new()
	e.position = win(at)
	e.pressed = pressed
	e.index = index
	e.canceled = canceled
	Input.parse_input_event(e)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func sonny_count() -> int:
	return Game.play_log.filter(func(l): return "Leaves early to train with Sonny." in l).size()

## After a gesture that must not use anything: still home, still morning, nothing spent or pending.
func no_use(home: Node, start_pos: Vector2, what: String) -> bool:
	await wait(1.5)  # long enough for any delayed walk-and-use to show up
	var still: bool = is_instance_valid(home) and main.current == home
	check(still and Game.slot == "morning" and not Game.activity_done and home.tap_target == ""
		and home._taps.is_empty() and sonny_count() == 0, "%s (slot %s, Sonny %d)" % [what, Game.slot, sonny_count()])
	if still:
		home.pos = start_pos
		await wait(1.5)
	return still

## Finger 0 holds `at` (a usable thing) while finger 1 steers from the stick's centre; then both
## lift in the given order, finger 0 cleanly where it went down. Nothing may be used.
func hold_and_steer(home: Node, at: Vector2, start_pos: Vector2, lift_steer_first: bool, what: String) -> bool:
	var c: Vector2 = home.stick.global_position + Vector2(150, home.stick.size.y - 150)
	touch(at, true, 0)
	await frames(2)
	var sp = home.stick.get("_pending")
	var pending: bool = (sp is Dictionary and sp.has(0)) or home._taps.has(0)
	touch(c, true, 1)
	for i in range(1, 25):
		drag(c + Vector2(80, -60) * minf(1.0, i / 20.0), 1)
		await get_tree().process_frame
	var moved: float = home.pos.distance_to(start_pos)
	check(pending and moved > .3, "%s: finger 1 steers (%.2f m) while finger 0 is held on it" % [what, moved])
	if lift_steer_first:
		touch(c + Vector2(80, -60), false, 1)
		await frames(3)
		touch(at, false, 0)
	else:
		touch(at, false, 0)
		await frames(3)
		touch(c + Vector2(80, -60), false, 1)
	return await no_use(home, start_pos, "%s: lifting %s first uses nothing" % [what, "the steering finger" if lift_steer_first else "the held finger"])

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

func current() -> Node:
	return main.current

func wait_scene(name: String, timeout := 6.0) -> Node:
	var t := 0.0
	while (not is_instance_valid(main.current) or main.current.name != name) and t < timeout:
		await wait(.1)
		t += .1
	await wait(.4)
	return main.current

## The bot works the whole shift at 4x. `mid_shot` = also save a picture part way through.
func run_shift(kitchen: Node, mid_shot := "") -> void:
	kitchen.bot_driven = true
	kitchen.bot = Bots.kitchen
	Engine.time_scale = 4.0
	while not kitchen.finished:
		if mid_shot != "" and kitchen.k.time > 40 and kitchen.k.held != "":
			Engine.time_scale = .05  # hold the moment while the picture is taken
			await shot(mid_shot)
			mid_shot = ""
			Engine.time_scale = 4.0
		await get_tree().process_frame
	Engine.time_scale = 1.0

## Whatever the card before a shift says today: start it, take the duty, and as a trainer or a lead make the plain calls.
const SHIFT_BUTTONS := ["START SHIFT", "START COOKING", "TAKE DUTY", "THE USUAL", "NOT TODAY"]
func open_shift(kitchen: Node) -> void:
	for i in 60:
		if kitchen.started:
			return
		for b in SHIFT_BUTTONS:
			if Ui.press(main, b):
				break
		await wait(.1)
	check(false, "the shift starts from its card (%s)" % [visible_buttons()])

func play_kitchen(tag: String) -> void:
	var kitchen: Node = await wait_scene("Kitchen")
	check(kitchen.name == "Kitchen", "%s: on to the shift at The Ninth Round" % tag)
	await shot(tag + "_shift_intro")
	await open_shift(kitchen)
	await run_shift(kitchen, tag + "_shift")
	check(kitchen.k.served >= 5, "%s: the shift serves real tickets (%d served, grade %s)" % [tag, kitchen.k.served, kitchen.k.grade()])
	await wait(1.2)
	await shot(tag + "_shift_grade")
	# Duff's ruling (Dec 18): the time-bonus row is on every paid grade card, $0 included.
	var early_shown := false
	var bonus_row := false
	for l in kitchen.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			early_shown = early_shown or "Everyone served" in (l as Label).text
			bonus_row = bonus_row or "+ time bonus $" in (l as Label).text
	var secs: int = kitchen.k.time_bonus_seconds()
	if kitchen.k.ended_early:
		check(early_shown and bonus_row and kitchen.k.tickets.is_empty() and kitchen.k.missed == 0,
			"%s: everyone served ends the shift early (%d s left), time bonus %s on the grade card" % [tag,
			secs, Economy.money(Economy.time_bonus(secs))])
	else:
		check(kitchen.k.time >= kitchen.k.length and bonus_row and not early_shown,
			"%s: shift ran the full clock; grade card still shows the time bonus row ($0)" % tag)
	await press("CLOCK OUT")

## Plays the fight that's up (story card -> street) with the bot. Returns what happened.
func play_fight(tag: String) -> Dictionary:
	await wait_scene("Story")
	await shot(tag + "_intro")
	await press("FIGHT")
	var street: Node = await wait_scene("Street")
	check(street.name == "Street", "%s: the fight starts" % tag)
	var place: Node = street.get_node_or_null("Place")
	check(place != null and place.get_child_count() >= 6, "%s: the %s place is built (%d painted surfaces)" % [tag, street.enc.set, place.get_child_count() if place else 0])
	await press(street.enc.get("button", "PUT 'EM UP"))
	street.bot_driven = true
	Engine.time_scale = 1.5
	var shots := {}
	var cash := Game.cash
	while not street.over:
		var inp := Bots.fight(street.f)
		street.bot_move = inp.move
		if inp.action in ["finisher", "tag"] and not shots.has(inp.action):
			shots[inp.action] = true
			street.press(inp.action)
			Engine.time_scale = 1.0
			await wait(.45)
			await shot("%s_%s" % [tag, inp.action])
			Engine.time_scale = 1.5
			continue
		if inp.action != "":
			if inp.action == "grab":
				shots["grab"] = true
			street.press(inp.action)
		if not shots.has("fight") and street.f.time > 2.0:
			shots.fight = true
			Engine.time_scale = 1.0
			await shot(tag + "_fight")
			Engine.time_scale = 1.5
		await get_tree().process_frame
	Engine.time_scale = 1.0
	check(street.f.result == "win", "%s: the bot wins (%d foes, finisher %s)" % [tag, street.f.foes.size(), street.f.last_finisher])
	check(is_equal_approx(Game.cash, cash), "%s: winning didn't change cash" % tag)
	await wait(2.0)
	await shot(tag + "_end")
	var out := {"shots": shots, "foes": street.f.foes.size(), "ally_used": street.f.ally_used}
	await press("CONTINUE")
	return out

## NEW GAME from the title. Over a save it asks first.
func start_over() -> void:
	await press("NEW GAME")
	if has_button("START OVER"):
		await press("START OVER")

## NEW GAME and NEW GAME+ never wipe a save on one tap.
func ask_before_wiping() -> void:
	Game.new_game()
	Game.cash = 77.0
	Game.save_game()
	var mine := FileAccess.get_file_as_string(Game.save_path)
	main.goto("title")
	await wait(.5)
	await press("NEW GAME")
	check(main.current.name == "Title" and has_button("START OVER") and FileAccess.get_file_as_string(Game.save_path) == mine, "NEW GAME over a save asks first, and the save is untouched")
	await shot("title_start_over")
	if has_button("BACK"):
		await press("BACK")
	check(has_button("CONTINUE") and FileAccess.get_file_as_string(Game.save_path) == mine, "BACK leaves the save alone")
	await press("CONTINUE")
	check(is_equal_approx(Game.cash, 77.0), "CONTINUE is still the old game")
	main.goto("title")
	await wait(.5)
	await start_over()
	await wait(.5)
	check(main.current.name == "Home" and Game.day == 1 and not is_equal_approx(Game.cash, 77.0), "START OVER starts a new game")

## NEW GAME slaps the order ticket down over his apartment, and it's gone by itself without eating a tap.
func check_ticket() -> void:
	await wait(2.0)  # the one from START OVER is gone
	Game.delete_save()
	main.goto("title")
	await wait(.3)
	await press("NEW GAME")
	var up := main.get_children().filter(func(c): return c is CanvasLayer and c.layer == 60)
	check(up.size() == 1 and main.current.name == "Home", "a new game starts with the order ticket")
	await wait(.5)
	await shot("ticket")
	var pic: TextureRect = up[0].find_children("*", "TextureRect", true, false)[0]
	check(pic.mouse_filter == Control.MOUSE_FILTER_IGNORE and pic.get_parent().mouse_filter == Control.MOUSE_FILTER_IGNORE, "a tap goes straight through it")
	await wait(2.0)
	check(not is_instance_valid(up[0]), "and it's gone by itself")

## The title on real screen shapes: Duff whole and in frame, the words clear of him, of the shop signs and of each other.
func seg_title() -> void:
	main.goto("title")
	await wait(.5)
	await shot("title_logo")
	await ask_before_wiping()
	await check_ticket()
	for shape in [[844, 390], [2340, 1080], [1920, 1080], [2520, 1080], [390, 844], [1080, 2340], [1080, 1920], [1024, 768], [768, 1024]]:
		var v := SubViewport.new()  # the game's canvas: 960 x 540, stretched to the screen's shape ("expand")
		var k := minf(shape[0] / 960.0, shape[1] / 540.0)
		v.size = Vector2i(Vector2(shape[0], shape[1]) / k)
		add_child(v)
		var t: Node = load("res://scenes/title.gd").new()
		v.add_child(t)
		for n in ["CONTINUE", "NEW GAME+"]:  # the fullest row: a finished save
			if not t._sized.any(func(w): return w[0].text == n):
				t._sized.append([Ui.button(t.row, n, func(): pass, Ui.TEAL, 32), 32, 0])
		await get_tree().process_frame
		t._layout()
		await get_tree().process_frame
		t._layout()
		var full := Rect2(Vector2.ZERO, v.size)
		var tag := "title %dx%d" % shape
		var shot: Dictionary = t.marks["wide" if t.is_wide() else "tall"]
		var him: Rect2 = t.on_screen(shot.duff)
		var words := []
		for w in [t.words, t.row, t.settings, t.studio]:
			words.append(Rect2(w.position, w.size))
		check(full.encloses(him), "%s: Duff is in frame from hair to boots %s in %s" % [tag, him, full])
		check(Rect2(t.art.position, t.art.size).grow(.5).encloses(full), "%s: the picture covers the screen" % tag)
		check(words.all(func(r): return full.encloses(r)), "%s: every word and button is on the screen %s" % [tag, words])
		var hits := []
		for i in words.size():
			for j in range(i + 1, words.size()):
				if words[i].intersects(words[j]): hits.append([i, j])
		check(hits.is_empty(), "%s: words and buttons don't overlap %s" % [tag, hits])
		var on_him := words.filter(func(r): return r.intersects(him)) if t.is_wide() else words.slice(0, 1).filter(func(r): return r.intersects(him))
		check(on_him.is_empty(), "%s: %s clear of Duff" % [tag, "words and buttons are" if t.is_wide() else "the logo is"])
		var signs := []
		for sign_text in shot.signs:
			for r in words:
				if r.intersects(t.on_screen(shot.signs[sign_text])): signs.append(sign_text)
		check(signs.is_empty(), "%s: no word or button sits on a shop sign %s" % [tag, signs])
		v.free()

## The test build's TRY DAY 30, from the title and back, once each way. The real save is compared byte for byte.
func seg_try() -> void:
	Game.new_game()
	Game.save_path = Game.real_save
	Game.debug_jump(2)
	var mine := FileAccess.get_file_as_string(Game.real_save)
	Game.show_try = true
	main.goto("title")
	await wait(.4)
	var full := Rect2(Vector2.ZERO, main.current.words.get_parent_area_size())
	check(full.encloses(Rect2(main.current.row.position, main.current.row.size)), "TRY DAY 30 fits on the title with the other buttons")
	await shot("try_title")
	for way in ["FIGHT", "SHIFT"]:
		await press("TRY DAY 30")
		if way == "FIGHT": await shot("try_card")
		await press(way)
		await wait(.4)
		if way == "FIGHT":
			await press("FIGHT")
			var street: Node = await wait_scene("Street")
			check(Game.day == 30 and street.f.ramp > .6 and street.f.moves.size() == 3, "TRY DAY 30, FIGHT: a day 30 fight with three moves")
			await shot("try_fight_card")
			await press("PUT 'EM UP")
			street.bot_driven = true
			var who := Bots.Person.new("good")
			while not street.over:
				var inp: Dictionary = who.fight(street.f)
				street.bot_move = inp.move
				if inp.action != "": street.press(inp.action)
				await get_tree().process_frame
		else:
			var kitchen: Node = await wait_scene("Kitchen")
			check(Game.day == 30 and is_equal_approx(kitchen.k.ramp, Tune.shift_ramp(30)) and kitchen.coach == null, "TRY DAY 30, SHIFT: a day 30 shift")
			await press("START SHIFT")
			kitchen.bot_driven = true
			kitchen.bot = Bots.kitchen
			Engine.time_scale = 16.0
			while not kitchen.finished:
				await get_tree().process_frame
			Engine.time_scale = 1.0
		for i in 80:
			await wait(.1)
			if has_button("CONTINUE") or has_button("CLOCK OUT"): break
		await press("CONTINUE" if way == "FIGHT" else "CLOCK OUT")
		await wait_scene("Title")
		check(not Game.trying and has_button("CONTINUE") and FileAccess.get_file_as_string(Game.real_save) == mine, "%s, then back at the title with the real save exactly as it was" % way)
	Game.show_try = false
	await press("CONTINUE")
	await wait_scene("Home")
	check(Game.day == 2 and Game.moves.is_empty(), "CONTINUE is still the real day 2")

## The ending on every sideways screen shape: no card and no credits line ever covers Duff, Octavia or Madison.
func seg_ending() -> void:
	Game.new_game()
	Game.fund = 12000.0
	Game.flags = ["kept_block", "rival_partner"]
	for shape in [[844, 390], [2340, 1080], [2520, 1080], [1920, 1080], [1280, 800], [1024, 768]]:
		var v := SubViewport.new()
		v.size = Vector2i(Vector2(shape[0], shape[1]) / minf(shape[0] / 960.0, shape[1] / 540.0))
		v.own_world_3d = true
		add_child(v)
		var c: Node = load("res://scenes/credits.gd").new()
		c.main = main
		v.add_child(c)
		await frames(3)
		var full := Rect2(Vector2.ZERO, v.size)
		var tag := "ending %dx%d" % shape
		var them: Array = c.family_on_screen() if c.has_method("family_on_screen") else []
		check(them.size() == 3 and them.all(func(r): return full.encloses(r)), "%s: all three are in frame %s in %s" % [tag, them, full])
		for i in 3:
			await frames(3)
			var box := Rect2(c.card.global_position, c.card.size)
			check(full.encloses(box) and not them.any(func(r): return r.intersects(box)), "%s: card %d is on screen and clear of the family %s" % [tag, i + 1, box])
			var next: Array = c.card.find_children("*", "Button", true, false)
			next[0].pressed.emit()
		await frames(2)
		var names: Rect2 = c.roll.get_parent().get_global_rect()
		var keep: Button = c.find_children("*", "Button", true, false).filter(func(b): return b.text == "KEEP PLAYING")[0]
		check(not them.any(func(r): return r.intersects(names)) and not names.intersects(keep.get_global_rect()), "%s: the credits roll beside the family and above the button" % tag)
		# the screen changes shape under it: a browser window, a foldable, a turned tablet
		for other in [Vector2i(960, 720), Vector2i(1260, 540), Vector2i(960, 540)]:
			v.size = other
			await frames(3)
			them = c.family_on_screen()
			names = c.roll.get_parent().get_global_rect()
			var line := Rect2(c.roll.global_position.x, names.position.y, c.roll.size.x, names.size.y)
			check(Rect2(Vector2.ZERO, other).encloses(names) and names.grow(1).encloses(line) and not them.any(func(r): return r.intersects(names)) and not names.intersects(keep.get_global_rect())
				and absf(names.end.x - other.x * .98) < 2 and absf(names.end.y - (other.y - 84)) < 2, "%s: resized to %s mid-credits, the names move with it %s" % [tag, other, names])
		c.roll.position.y = c.roll.get_parent().size.y - 1500  # deep into the credits
		v.size = Vector2i(1260, 540)
		await frames(2)
		v.size = Vector2i(960, 720)
		await frames(2)
		var passed: float = c.roll.get_parent().size.y - c.roll.position.y
		check(passed >= 1500 and passed < 1560, "%s: resized deep in the credits, the roll keeps its place (%d of 1500 px passed)" % [tag, passed])
		v.free()

## Station names: all eleven on the first shift ever, then only the ones that matter.
func seg_names() -> void:
	var up := func(k: Node) -> Array: return k.station_nodes.keys().filter(func(id): return k.station_nodes[id].name.visible)
	Game.meta.finished = 0
	Game.new_game()
	Game.set_slot("shift")
	main.goto("kitchen")
	var kitchen: Node = await wait_scene("Kitchen")
	await press("START SHIFT")
	await wait(.6)
	check(up.call(kitchen).size() == 11, "first shift: every station wears its name (%d)" % up.call(kitchen).size())
	await shot("names_first_shift")
	Game.debug_jump(3)
	Game.set_slot("shift")
	main.goto("kitchen")
	kitchen = await wait_scene("Kitchen")
	await press("START SHIFT")
	await wait(.6)
	var now: Array = up.call(kitchen)
	check(now == ["crate_patty"], "day 3, a burger ticket, empty hands: only PATTIES has its name up %s" % [now])
	await shot("names_day_3")
	kitchen.k.held = "patty_raw"
	await wait(.6)
	check("grill" in up.call(kitchen) and "crate_patty" not in up.call(kitchen), "with a raw patty in hand the name moves to the grill %s" % [up.call(kitchen)])
	kitchen.k.held = ""
	kitchen.k.stations.fryer.item = "fries"
	kitchen.k.stations.fryer.t = Tune.FRYER_BURN - 2.0
	await wait(.6)
	check("fryer" in up.call(kitchen), "with empty hands the finished fries are named %s" % [up.call(kitchen)])
	kitchen.k.held = "bun"
	kitchen.k.chef = Vector2(0, .1)
	kitchen.k.tickets = [{"id": 90, "dish": "knockout", "age": 1.0, "patience": 60.0}]
	kitchen.k.stations.fryer.t = Tune.FRYER_BURN - 2.0
	await wait(.6)
	check("fryer" in up.call(kitchen) and kitchen.k.stations.fryer.item == "fries", "a bun in hand, out on the floor: fries about to burn still bring the fryer's name up %s" % [up.call(kitchen)])
	await shot("names_about_to_burn")
	# every drawn frame of a whole later shift, from the first one, with nothing let off for fades
	main.goto("kitchen")
	kitchen = main.current
	var most := 0
	var extra := 0
	var frames_seen := 0
	var first_seen := -1
	for i in 20:  # the card's up, the shift hasn't started
		await get_tree().process_frame
		if first_seen < 0:
			first_seen = up.call(kitchen).size()
		most = maxi(most, up.call(kitchen).size())
	check(first_seen == 0 and most == 0, "before a later shift starts no name shows, from the very first frame (%d, then %d)" % [first_seen, most])
	await press("START SHIFT")
	kitchen.bot_driven = true
	kitchen.bot = Bots.kitchen
	Engine.time_scale = 4.0
	while not kitchen.finished:
		await get_tree().process_frame
		if not kitchen.finished:
			var seen: Array = up.call(kitchen)
			var want: Array = KitchenCoach.names(kitchen.k)
			frames_seen += 1
			most = maxi(most, seen.size())
			extra += int(seen.any(func(id): return id not in want))
	Engine.time_scale = 1.0
	check(frames_seen > 100 and most <= 4 and extra == 0, "a whole shift, %d drawn frames: never more than %d names up, and none that isn't wanted (%d)" % [frames_seen, most, extra])
	await frames(3)
	check(up.call(kitchen).is_empty(), "after the shift no name is left up")
	main.goto("home")
	await wait_scene("Home")

## Foes' health bars in real fights, every drawn frame: small, over their own man, never on anybody's face, never popping.
## Run it with FPS=60 for a true 60 steps a second, however slow the machine draws.  FPS=12 HEADLESS=1 is the slow machine.
func seg_bars() -> void:
	if DisplayServer.get_name() == "headless":
		get_window().size = Vector2i(844, 390)  # it starts out square, which is nobody's phone
	Game.new_game()
	if fps > 0:
		await _slow_motion_edges()
	var jumps := 0  # over all the fights: one is too short to say
	var followed := 0.0
	var knotted := 0.0  # seconds with two bars touching, or a line across another line or bar
	var watched := 0.0
	var his_words := 0
	var hair := 0.0
	var in_front_of := 0.0  # counted apart: a line that has to cross their hair, because his own face is over it
	var list := ["bus_stop", "dine_dash", "gig_boss", "pageant_finals", "landlord_boss"]
	var sets := 3 if fps > 0 and DisplayServer.get_name() == "headless" else 1  # five fights is too few to say how often
	for at in list.size() * sets:
		var enc: String = list[at % list.size()]
		if fps > 0:
			Game.run_seed = fights + at / list.size()
			seed(Game.run_seed)
		main.goto("street", {"enc": enc})
		var street: Node = await wait_scene("Street")
		await press("PUT 'EM UP")
		street.bot_driven = true
		street.f.duff.hp = 9999.0  # the bot isn't what's being tested
		street.f.duff.tag = 100.0
		var n := {"bars": 0, "on a face": 0, "old": 0, "popped": 0, "under a button": 0, "missing": 0, "secs": 0.0, "secs missing": 0.0, "secs on a body": 0.0, "secs on Duff": 0.0, "slow overlaps": 0, "slow motion": 0, "slow fades": 0, "slow missed": 0, "secs on Madison": 0.0, "secs with Madison": 0.0, "wrong length": 0, "frames": 0, "with a line": 0, "reach": 0.0, "stuck under": 0, "line on a face": 0, "somebody else's": 0, "longest gone": 0.0, "longest over": 0.0, "longest boxed": 0.0, "words seen": 0, "his words": 0, "splashes": 0, "mismarked": 0, "tight": 0, "secs hair": 0.0, "longest hair": 0.0, "secs in front": 0.0, "secs tangled": 0.0, "secs touching": 0.0, "longest tangled": 0.0, "secs seen": 0.0, "words on a bar": 0, "words on Duff's bars": 0, "jumps": 0, "secs followed": 0.0}
		var under := {}
		var tangled_for := 0.0
		var hidden_for := {}  # all three in real seconds, slow motion taken out: what an eye would have to wait
		var over_for := {}
		var boxed_for := {}
		var hair_for := {}
		var last := {}
		var shot_at := 3.0
		var taken := []
		var began: float = street.f.time
		var dt := 0.0
		while not street.over and street.f.time < 12.0:
			if street.with_madison and street.f.time > 2.0:  # she has to be there to be measured
				if street.f.can_tag(): street.press("tag")
			if enc in ["dine_dash", "pageant_finals"] and street.f.time > 4.0:  # finishers, one after another: slow motion on top of slow frames
				street.f.duff.heat = 100.0
				for foe in street.f.foes:
					if foe.state != "ko": foe.hp = maxf(foe.hp, foe.max * .8)
			var inp := Bots.fight(street.f)
			street.bot_move = inp.move
			if inp.action != "" and street.f.time > 5.0:  # five seconds of them crowding him first
				street.press(inp.action)
			if DisplayServer.get_name() == "headless":
				await get_tree().process_frame  # just after the last frame was laid out and "drawn"
			else:
				await RenderingServer.frame_post_draw
			var faces: Array = street.foe_actors.map(func(a): return street.face_on_screen(a))
			faces.append(street.face_on_screen(street.duff))
			var deep: Array = street.foe_actors.map(func(a): return street.how_deep(a))
			deep.append(street.how_deep(street.duff))
			if street.madison and street.madison.visible:
				faces.append(street.face_on_screen(street.madison))
				deep.append(street.how_deep(street.madison))
			var was_dt := dt
			dt = street.bar_dt  # real seconds, like the layout's own
			var real := dt
			n["slow motion"] += int(Engine.time_scale < 1.0)
			n.frames += 1
			if fps > 0 and n.frames > 2:  # what a frame must last, from the command line: nothing the game worked out itself
				n["wrong length"] += int(absf(dt * fps - 1.0) > .1)
			n["slow missed"] += int(dt > FoeBars.SLOW and not street.bar_layout.slow)  # slid, or faded, in a frame too long to follow
			var up: Array = street.foe_bars.values().filter(func(b): return b.alpha > .3)
			var mixed := false
			for i in up.size():
				for j in i:
					if up[i].rect.grow(2).intersects(up[j].rect): n["secs touching"] += real; mixed = true
					if FoeBars.tangled(up[i].rect, up[i].line, [up[j].rect], [up[j].line]): mixed = true
			n["secs seen"] += real
			n["secs tangled"] += real if mixed else 0.0
			tangled_for = tangled_for + real if mixed else 0.0
			n["longest tangled"] = maxf(n["longest tangled"], tangled_for)
			for l in street.ui.get_children():  # words on screen: the part with letters in it
				if l is Label and l.modulate.a > .1 and not l.is_queued_for_deletion():
					var wide := minf(l.size.x, l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x)
					var words := Rect2(l.position + Vector2((l.size.x - wide) / 2, 6), Vector2(wide, l.size.y - 12))
					n["words seen"] += 1
					n["words on a bar"] += int(street.foe_bars.values().any(func(b): return b.alpha > .3 and b.rect.intersects(words)))
					n["words on Duff's bars"] += int(words.intersects(Rect2(0, 0, 316, 94 if street.with_madison else 68)))
			n["splashes"] = maxi(n["splashes"], street.find_children("*", "Label3D", false, false).filter(func(l): return l.text in street.POW and not l.is_queued_for_deletion()).size())
			for s in street.said:  # and the words by one man's head: BRACED, BLOCKED...
				n["his words"] += 1
				n["words on a bar"] += int(street.foe_bars.values().any(func(b): return b.alpha > .3 and b.rect.intersects(s.rect)))
				n["words on Duff's bars"] += int(s.rect.intersects(Rect2(0, 0, 316, 94 if street.with_madison else 68)))
			for i in street.f.foes.size():
				for j in i:
					var pair := "%d-%d" % [j, i]
					var both: bool = street.foe_bars.has(i) and street.foe_bars.has(j) and street.foe_bars[i].alpha > .3 and street.foe_bars[j].alpha > .3
					var lap: float = FoeBars.lap(street.foe_bars[i].rect, street.foe_bars[j].rect) if both else 0.0
					over_for[pair] = float(over_for.get(pair, 0.0)) + real if lap > FoeBars.COVER else 0.0
					n["longest over"] = maxf(n["longest over"], over_for[pair])
					n["slow overlaps"] += int(lap > FoeBars.COVER and dt > FoeBars.SLOW)
			var thumbs: Array = street.btn.values().map(func(b): return b.get_rect())
			for i in street.f.foes.size():
				if street.f.foes[i].state == "ko":
					continue
				n.bars += 1
				var old: Vector2 = street.cam.unproject_position(street.foe_actors[i].position + Vector3(0, 2.15, 0)) - Vector2(50, 0)
				n.old += int(faces.any(func(q): return q.intersects(Rect2(old, Vector2(100, 12)).grow(4))))
				var readable: bool = street.foe_bars.has(i) and street.foe_bars[i].alpha > .5
				hidden_for[i] = 0.0 if readable else float(hidden_for.get(i, 0.0)) + real
				n["longest gone"] = maxf(n["longest gone"], hidden_for[i])
				n.missing += int(not readable)
				n.secs += real
				n["secs missing"] += 0.0 if readable else real
				if not street.foe_bars.has(i):
					last.erase(i)
					continue
				var b: Dictionary = street.foe_bars[i]
				n["with a line"] += int(not b.line.is_empty())
				n["secs on a body"] += real if b.alpha > .3 and range(faces.size()).any(func(j): return j != i and j < street.f.foes.size() and street.f.foes[j].state != "ko" and street.body_on_screen(street.foe_actors[j], faces[j]).intersects(b.rect)) else 0.0
				n["on a face"] += int(faces.any(func(q): return q.intersects(b.rect)))
				var hidden: bool = thumbs.any(func(q): return q.intersects(b.rect))
				n["under a button"] += int(hidden)
				under[i] = float(under.get(i, 0.0)) + dt if hidden and not street.bar_layout.state[i].boxed else 0.0
				n["stuck under"] += int(under[i] > .6)
				boxed_for[i] = float(boxed_for.get(i, 0.0)) + real if hidden else 0.0
				n["longest boxed"] = maxf(n["longest boxed"], boxed_for[i])
				if not b.line.is_empty():
					var mine: Rect2 = faces[i]
					var under_his := range(faces.size()).filter(func(j): return deep[j] > deep[i] and FoeBars.lap(faces[j], mine) > FoeBars.HIDDEN).map(func(j): return faces[j])  # his own head is in front of these
					n["line on a face"] += int(faces.any(func(q): return q != mine and q not in under_his and FoeBars.crosses(b.line[0], b.line[1], q.grow(FoeBars.LINE / 2 if not b.tight else -FoeBars.BRUSH - .01))))
					var hider := range(faces.size()).any(func(j): return j != i and deep[j] < deep[i] and FoeBars.lap(faces[j], mine) > FoeBars.HIDDEN)
					var gets_there: bool = b.line[1].distance_to(b.line[1].clamp(mine.position, mine.end)) < .01
					n.mismarked += int(b.behind and not hider) + int(b.behind == gets_there)  # dashed = somebody nearer hides his head and cuts the line short; solid = it reaches his face
				n.tight += int(b.tight)
				var hairy := false  # over Duff's or Madison's hair, bar or line
				var front := false  # he's in front of one of them, and his own line runs over what shows of their hair
				for j in range(street.f.foes.size(), faces.size()):
					var q: Rect2 = faces[j]
					var who: Node3D = street.duff if j == street.f.foes.size() else street.madison
					var box := FoeBars._hair(q, street.body_on_screen(who, q))
					var in_front: bool = deep[j] > deep[i] and FoeBars.lap(q, faces[i]) > FoeBars.HIDDEN  # his own face is over theirs, so his line has to end there
					var shows := [box] if deep[j] <= deep[i] else _without(box, faces[i])  # when he's the one in front, his own face isn't their hair
					var inked := shows.any(func(part): return FoeBars.inks(b, part))
					hairy = hairy or b.rect.intersects(box) or (inked and not in_front)
					front = front or (inked and in_front)
				hairy = hairy and b.alpha > .3
				n["secs hair"] += real if hairy else 0.0
				hair_for[i] = float(hair_for.get(i, 0.0)) + real if hairy else 0.0
				n["longest hair"] = maxf(n["longest hair"], hair_for[i])
				n["secs in front"] += real if front and b.alpha > .3 else 0.0
				var low: Vector2 = b.line[1] if not b.line.is_empty() else Vector2(b.rect.get_center().x, b.rect.end.y)
				var own: float = low.distance_to(low.clamp(faces[i].position, faces[i].end))
				var ours := range(faces.size()).filter(func(j): return j != i and (j >= street.f.foes.size() or street.f.foes[j].state == "ko" or (street.f.foes[j].boss and not street.f.foes[i].boss)) and deep[j] < deep[i] and FoeBars.lap(faces[j], faces[i]) > FoeBars.HIDDEN).map(func(j): return faces[j])  # he's right behind somebody whose bar this can't be
				n["somebody else's"] += int(not b.tight and faces.any(func(q): return q not in ours and low.distance_to(low.clamp(q.position, q.end)) < own - .01))
				n["secs on Duff"] += real if b.alpha > .3 and street.body_on_screen(street.duff, faces[street.f.foes.size()]).intersects(b.rect) else 0.0
				n["slow fades"] += int(dt > FoeBars.SLOW and b.alpha < 1.0)
				if street.madison and street.madison.visible:
					n["secs with Madison"] += real
					n["secs on Madison"] += real if b.alpha > .3 and street.body_on_screen(street.madison, faces[-1]).intersects(b.rect) else 0.0
				var off: Vector2 = street.bar_layout.state[i].off
				n.popped += int(dt <= FoeBars.SLOW and b.alpha > .2 and last.has(i) and off.distance_to(last[i]) > FoeBars.GLIDE * maxf(dt, was_dt) + .1)
				if last.has(i):
					n["secs followed"] += real
					n.jumps += int(off.distance_to(last[i]) > 40)
				last[i] = off
				n.reach += off.length()
			for what in ["word", "dashed"]:  # the first of each in every fight
				if what not in taken and (not street.said.is_empty() if what == "word" else street.foe_bars.values().any(func(b): return b.behind)):
					taken.append(what)
					await shot("bars_%s_%s" % [enc, what])
					last.clear()
			if street.f.time > shot_at:
				shot_at += 4.0
				await shot("bars_%s_%d" % [enc, int(street.f.time)])
				last.clear()  # the picture took a frame that wasn't looked at
		Engine.time_scale = 1.0
		var secs: float = street.f.time - began
		knotted += n["secs tangled"]
		watched += n["secs seen"]
		jumps += n.jumps
		followed += n["secs followed"]
		check(n.bars > 20 and n["on a face"] == 0 and n["line on a face"] == 0 and n["somebody else's"] == 0 and n.mismarked == 0 and n.splashes <= 1 and n["stuck under"] == 0 and n.popped == 0 and n["secs missing"] < n.secs * .08 and n["longest gone"] <= 1.0 and n["longest over"] <= .3 and n["longest boxed"] <= 1.0 and n["secs on a body"] < n.secs * .15 and n["secs on Duff"] < n.secs * .15 and n["secs on Madison"] <= n["secs with Madison"] * .15 and (n["secs with Madison"] > 0 or not street.with_madison) and n["wrong length"] == 0 and n["slow overlaps"] == 0 and n["slow fades"] == 0 and n["slow missed"] == 0 and n["words on a bar"] == 0 and n["words on Duff's bars"] == 0 and n["words seen"] > 0 and n.tight <= n.bars * .06 and (n["secs touching"] < maxf(n["secs seen"] * .02, dt * 2.5) or dt <= FoeBars.SLOW) and (n["slow motion"] > 0 or enc not in ["dine_dash", "pageant_finals"]) and street.bar_layout.fades < secs * 3, "%s: %d bars over %d s, %d on a face (the old ones: %d), %d lines on one, %d marked wrong, %d words by a man's head, %d POW! at once, %d read as somebody else's, %d popped, %d faded over, %d not readable (%.1f%% of the time, %.2f s at the longest), over another bar %.2f s at the longest, %d under a button (%.2f s at the longest), %d with a line, across another man's body %.1f%% of the time and Duff's %.1f%%, Madison's %.1f%% (she was there for %.1f s of bars), %d overlaps and %d half-faded bars in slow frames (%d of them not taken as slow), %d frames of slow motion, %d of %d frames timed wrong, %d px off on average, words over a bar %d times and over Duff's %d (%d looked at), two bars touching %.1f%% of the time, %d squeezed in, over Duff's or Madison's hair %.1f%% of the time" % [
			enc, n.bars, secs, n["on a face"], n.old, n["line on a face"], n.mismarked, n["his words"], n.splashes, n["somebody else's"], n.popped, street.bar_layout.fades, n.missing, n["secs missing"] / n.secs * 100, n["longest gone"], n["longest over"], n["under a button"], n["longest boxed"], n["with a line"], n["secs on a body"] / n.secs * 100, n["secs on Duff"] / n.secs * 100, n["secs on Madison"] / maxf(n["secs with Madison"], .01) * 100, n["secs with Madison"], n["slow overlaps"], n["slow fades"], n["slow missed"], n["slow motion"], n["wrong length"], n.frames, n.reach / n.bars, n["words on a bar"], n["words on Duff's bars"], n["words seen"], n["secs touching"] / n["secs seen"] * 100, n.tight, n["secs hair"] / n.secs * 100])
		for fo in street.f.foes:
			fo.hp = minf(fo.hp, 1.0)  # all but beaten: the bot still has to land the last punch on each of them
		var until: float = street.f.time + 60.0
		while not street.over and street.f.time < until:
			var inp := Bots.fight(street.f)
			street.bot_move = inp.move
			if inp.action != "": street.press(inp.action)
			await get_tree().process_frame
		check(street.f.result == "win", "%s: the bot knocks the last of them down with its own punches" % enc)
		var many: int = Encounters.get_fight(enc).foes.size()
		var card := ""
		for k in 400:  # the card takes a moment, and longer where frames are slow
			card = "\n".join(street.find_children("*", "Label", true, false).map(func(l): return l.text))
			if "You count your teeth" in card: break
			await get_tree().process_frame
		check("%s down. You count your teeth" % FightWords.COUNT[many] in card, "%s: the win card counts the %d he put down" % [enc, many])
		his_words += n["his words"]
		hair += n["secs hair"]
		in_front_of += n["secs in front"]
		check(n["longest hair"] <= maxf(.5, dt * 1.5) and (n["secs hair"] < n.secs * .02 or fps == 0), "%s: over Duff's or Madison's hair %.2f%% of the time, %.2f s at the longest (and %.2f%% on the way to a man in front of them)" % [enc, n["secs hair"] / n.secs * 100, n["longest hair"], n["secs in front"] / n.secs * 100])
	check(his_words > 5, "looked at BRACED, BLOCKED and the rest by a man's head %d times" % his_words)
	check(hair < followed * .01, "in all the fights, a bar, its line or its ring is over Duff's or Madison's hair %.2f%% of the time (and %.2f%% on the way to a man in front of them)" % [hair / followed * 100, in_front_of / followed * 100])
	if fps > 0:
		check(jumps < followed * .4, "at %d frames a second a bar jumps %.2f times a second (%d in %d s of bars)" % [fps, jumps / followed, jumps, followed])
		check(knotted < watched * (.05 if 1.0 / fps > FoeBars.SLOW else .1), "at %d frames a second bars touch or lines cross %.1f%% of the time" % [fps, knotted / watched * 100])

## What's left of `box` with `cut` taken out of it.
func _without(box: Rect2, cut: Rect2) -> Array:
	if not box.intersects(cut):
		return [box]
	var c := box.intersection(cut)
	return [Rect2(box.position, Vector2(box.size.x, c.position.y - box.position.y)), Rect2(box.position.x, c.end.y, box.size.x, box.end.y - c.end.y),
		Rect2(box.position.x, c.position.y, c.position.x - box.position.x, c.size.y), Rect2(c.end.x, c.position.y, box.end.x - c.end.x, c.size.y)].filter(func(r): return r.size.x > 0 and r.size.y > 0)

## For tools/fight_film.sh, which films it: whole fights as a player has them. A day 30 Duff with his own health, foes with
## theirs, and the bot that plays like a good player: it reacts late, misses dodges and fumbles. Nobody is helped along.
func seg_film() -> void:
	for at in [["dine_dash", 5, 1], ["landlord_boss", 2, 1]]:
		var won := false
		for take in range(int(at[2]), int(at[2]) + 6):
			Game.start_try(30)
			Game.run_seed = take
			seed(take)
			var player := Bots.Person.new("good", take)
			main.goto("street", {"enc": at[0]})
			var street: Node = await wait_scene("Street")
			await wait(1.5)
			await press("PUT 'EM UP")
			street.bot_driven = true
			var most: float = street.f.duff.hp
			while not street.over and street.f.time < 180.0:
				var inp: Dictionary = player.fight(street.f)
				street.bot_move = inp.move
				if inp.action != "": street.press(inp.action)
				await get_tree().process_frame
			won = street.f.result == "win"
			print("FILM %s take %d: %s in %d s, %d of %d health left, %d down" % [at[0], take, street.f.result, int(street.f.time), int(maxf(0, street.f.duff.hp)), int(most), street.f.foes.filter(func(fo): return fo.state == "ko").size()])
			await wait(4.0)  # the card
			if won:
				var card := "\n".join(street.find_children("*", "Label", true, false).map(func(l): return l.text))
				check("%s down. You count your teeth" % FightWords.COUNT[at[1]] in card, "%s, played fair and won: the card counts %d" % [at[0], at[1]])
				break
		check(won, "%s: a good player wins it inside six takes" % at[0])
	Game.stop_try()

## Slow motion can start and stop anywhere in a frame. Wherever it does, the bars must take each frame for as long as it
## really is. The length comes from the command line (FPS=12), so a wrong clock can't agree with itself.
func _slow_motion_edges() -> void:
	main.goto("street", {"enc": "dine_dash"})
	var street: Node = await wait_scene("Street")
	await press("PUT 'EM UP")
	street.f.duff.hp = 9999.0
	await frames(3)
	var seen := [0, 0, 0]
	var wrong := []
	var ways := {"before the frame": get_tree().process_frame, "after everybody's turn": null, "after drawing": RenderingServer.frame_post_draw}
	if DisplayServer.get_name() == "headless":
		ways.erase("after drawing")
	for way in ways:
		for phase in 6:  # in and out, three times over
			if ways[way] == null: await get_tree().create_timer(.01, true, false, true).timeout
			else: await ways[way]
			Engine.time_scale = .45 if phase % 2 == 0 else 1.0
			for i in 4:  # the frame it changed in, and three more
				if DisplayServer.get_name() == "headless": await get_tree().process_frame
				else: await RenderingServer.frame_post_draw
				seen[0 if i < 2 and phase % 2 == 0 else 2 if i < 2 else 1] += 1
				if absf(street.bar_dt * fps - 1.0) > .1 or street.bar_layout.slow != (1.0 / fps > FoeBars.SLOW):
					wrong.append([way, "in" if phase % 2 == 0 else "out", i, snappedf(street.bar_dt, .0001), street.bar_layout.slow])
	Engine.time_scale = 1.0
	check(wrong.is_empty(), "slow motion going in (%d frames), on (%d) and out (%d), at %d a second: each frame timed right, slow or not %s" % [seen[0], seen[1], seen[2], fps, wrong.slice(0, 6)])

## The picker: what every slot buys is on screen before you spend it, tapping a chip does it, and it helps the day it says.
func seg_picks() -> void:
	Game.new_game()
	Game.debug_jump(12)
	Game.bond = Tune.HEARTS[0] - 1
	Game.quests = ["the_league"]
	Game.districts = ["downtown", "eastside"]
	main.goto("home", {"quiet": true})
	var home: Node = await wait_scene("Home")
	await wait(.4)
	for shape in [Vector2i(844, 390), Vector2i(2340, 1080), Vector2i(1024, 768), Vector2i(1280, 800)]:
		var v := SubViewport.new()
		v.size = Vector2i(Vector2(shape) / minf(shape.x / 960.0, shape.y / 540.0))
		v.own_world_3d = true
		add_child(v)
		for slot in ["morning", "evening", "night"]:
			Game.slot = slot
			var h: Node = load("res://scenes/home.gd").new()
			h.main = main
			h.data = {"quiet": true}
			v.add_child(h)
			await frames(3)
			var full := Rect2(Vector2.ZERO, v.size)
			var rects: Array = h.picker.chips.values().map(func(c): return c.get_global_rect())
			var use: Rect2 = h.use_btn.get_global_rect()
			var thumb := Rect2(h.stick.global_position + h.stick._center - Vector2.ONE * 100, Vector2.ONE * 200)
			var clear: bool = rects.all(func(r): return full.encloses(r) and not r.intersects(use) and not r.intersects(thumb) and not r.intersects(h.hint.get_global_rect()))
			for i in rects.size():
				for j in i: clear = clear and not rects[i].intersects(rects[j])
			var cut: Array = h.picker.find_children("*", "Label", true, false).filter(func(l): return l.get_parent() is VBoxContainer and l.get_minimum_size().x > l.get_parent().get_parent().size.x - 10)
			check(rects.size() == (2 if slot == "night" else 4) and clear and cut.is_empty() and full.encloses(h.picker.hearts.get_global_rect()),
				"%s %s: %d picks, each saying what it buys, clear of the thumbs and each other" % [shape, slot, rects.size()])
			h.free()
		v.free()
	Game.slot = "evening"
	main.goto("home", {"quiet": true})
	await frames(2)
	home = await wait_scene("Home")
	await wait(.4)
	await shot("picks_evening")
	# real fingers: chips lie partly in the stick's zone, so a tap picks, and a drag that starts on one still steers
	for id in home.picker.chips:
		var r: Rect2 = home.picker.chips[id].get_global_rect().grow(-5)
		for p in [r.get_center(), r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
			home.tap_target = ""
			home.pos = Vector2(0, .6)  # far from everything, so there's time to look at what the tap means before he gets there
			touch(p, true)
			await frames(2)
			var steering: bool = home.stick._touch >= 0
			touch(p, false)
			await frames(1)
			var meant: String = home.tap_target
			home.tap_target = ""
			if steering or meant != id:
				check(false, "a finger on the %s chip at %s means %s (stick took it: %s)" % [id, p, meant, steering])
		home.pos = Vector2(0, 0)
		var from: Vector2 = home.pos
		var down := Vector2(r.position.x, r.get_center().y)  # the left edge: in the stick's zone for the left chips
		touch(down, true)
		await frames(2)
		drag(down + Vector2(0, -60))
		await wait(.3)
		await frames(6)
		var moved: bool = home.pos.distance_to(from) > .1 or home.stick._touch < 0
		touch(down + Vector2(0, -60), false)
		await frames(2)
		var in_zone: bool = down.x < 360
		var steered: bool = home.pos.distance_to(from) > .1
		check(moved and steered == in_zone and home.tap_target == "" and Game.slot == "evening", "%s chip: a drag that starts on it %s and picks nothing" % [id, "steers" if in_zone else "does nothing"])
		touch(down, true)
		await frames(2)
		touch(down, false, 0, true)
		await frames(3)
		check(home.tap_target == "" and Game.slot == "evening", "%s chip: a canceled touch picks nothing" % id)
	check(true, "every chip answers a real finger at its middle and all four corners")
	var on_her: Vector2 = home.picker.chips.couch.get_global_rect().get_center()
	touch(on_her, true)
	await wait(.08)
	touch(on_her, false)
	for i in 60:
		await wait(.1)
		if has_button("NICE"): break
	check(Game.slot == "night" and Game.hearts() == 1 and has_button("NICE"), "tapping MADISON walks him to the couch, spends the evening, and her first heart gets its card")
	await shot("picks_heart")
	await press("NICE")
	await wait(.4)
	check("TOMORROW" in home.picker.on_lbl.text and "MADISON" in home.picker.on_lbl.text and home.picker.chips.size() == 2, "then it says what's on for tomorrow: %s" % home.picker.on_lbl.text)
	await shot("picks_night")
	await walk_to(home, home.SPOTS.bed.at, 10.0)
	home.use()
	await wait(.8)
	await press("NEXT")
	await wait(.3)
	var card: String = " ".join(main.find_children("*", "Label", true, false).map(func(l): return l.text))
	check("HELPING YOU TODAY" in card and "MADISON: +" in card, "the morning card says it again")
	await shot("picks_morning_card")
	await press("WAKE UP")
	home = await wait_scene("Home")
	check("TODAY" in home.picker.on_lbl.text and home.picker.already("madison") and not home.picker.already("octavia"), "and so does the apartment, where coffee now says it's already on")
	main.goto("street", {"enc": "daycare_parents"})
	var street: Node = await wait_scene("Street")
	check(street.f.buff_dmg == Tune.MADISON_DMG and street.with_madison and street.f.ally_ready and street.madison != null and street.btn.has("tag"), "in the fight: +%s damage, and with one heart she's in at the daycare" % street.f.buff_dmg)
	await shot("picks_fight")
	main.goto("kitchen")
	var kitchen: Node = await wait_scene("Kitchen")
	var twist := Family.mod(Game.today(), "patience", 1.0)
	check(is_equal_approx(kitchen.k.patience_mult, twist * Tune.MADISON_PATIENCE), "in the kitchen: customers wait exactly %d%% longer than today's twist alone (x%.2f, twist x%.2f)" % [roundi((Tune.MADISON_PATIENCE - 1) * 100), kitchen.k.patience_mult, twist])
	await shot("picks_kitchen")
	Game.day += 1
	check(Buffs.active(Game.buffs, Game.day).is_empty(), "and the day after it's gone")
	# every other chip, by finger, from the tap to the day it helps
	for slot in Buffs.PICKS:
		for s in Buffs.PICKS[slot]:
			if slot == "evening" and s[0] == "couch": continue  # played through above
			Game.new_game()
			Game.debug_jump(12)
			Game.quests = ["brittanys_big_idea"]
			Game.bond = 1
			Game.set_slot(slot)
			main.goto("home")
			home = await wait_scene("Home")
			await wait(.4)
			if not home.picker.chips.has(s[0]):
				check(false, "%s: the %s chip is there" % [slot, s[0]])
				continue
			var spot: Vector2 = home.picker.chips[s[0]].get_global_rect().get_center()
			var strength: int = Game.strength
			touch(spot, true)
			await wait(.08)
			touch(spot, false)
			var left := false
			for i in 80:
				await wait(.1)
				left = main.current != home
				if left or Game.activity_done or Game.slot != slot: break
			if s[1] in ["gym", "out"]:
				check(left and main.current.name == ("City" if s[1] == "out" else "Story"), "%s, %s: a tap walks him out the door (%s)" % [slot, s[1], main.current.name])
				continue
			var helps: int = 12 if slot == "morning" else 13
			var total := Buffs.total(Game.buffs, helps)
			var want := Buffs.day(s[1])
			check(Buffs.active(Game.buffs, helps) == [s[1]] and want.keys().all(func(k): return is_equal_approx(total[k], want[k])) and Game.strength == strength + int(s[1] == "bag"),
				"%s, %s: a tap does it, and it helps day %d: %s" % [slot, s[1], helps, want])
	main.goto("home")
	await wait_scene("Home")

## Brittany's text: it waits for an answer, NOT NOW brings it back tomorrow, a reply is remembered and opens nothing early.
func seg_text() -> void:
	Game.new_game()
	Game.debug_jump(1)
	for way in ["NOT NOW", "TEXT BACK"]:
		Game.set_slot("evening")
		main.goto("home")
		var home: Node = await wait_scene("Home")
		for i in 60:
			await wait(.1)
			if has_button("TEXT BACK"): break
		await wait(4.0)  # longer than it used to stay up
		check(has_button("TEXT BACK") and has_button("NOT NOW"), "Brittany's text waits, with a way to answer it")
		var box: Rect2 = home.phone.get_global_rect()
		var clear: bool = not home.picker.chips.values().any(func(c): return c.get_global_rect().intersects(box)) and not home.top.get_global_rect().intersects(box) and not home.phone_btn.get_global_rect().intersects(box) and not home.use_btn.get_rect().intersects(box) and not home.stick.get_rect().intersects(box)
		check(clear and Rect2(Vector2.ZERO, home.ui.size).encloses(box), "it covers no chip, button, stick or top bar %s" % box)
		if way == "NOT NOW":
			await shot("text_up")
			var at: Vector2 = home.phone.find_children("*", "Button", true, false)[1].get_global_rect().get_center()
			for p in [box.position + Vector2(60, 16), box.end - Vector2(20, 14), at]:  # the door is right behind it
				check(has_button("TEXT BACK") and home.target_at(p) == "", "a finger on the text at %s isn't on the room behind it" % p)
				touch(p, true)
				await frames(3)
				touch(p, false)
				await frames(3)
			for i in 30:
				await wait(.1)
				if not has_button("TEXT BACK"): break
			check(not has_button("TEXT BACK") and not home.busy and home.tap_target == "" and not Texts.answered(Game), "a finger on NOT NOW puts it away and moves nobody (still up %s, target '%s', busy %s, %d fps)" % [has_button("TEXT BACK"), home.tap_target, home.busy, Engine.get_frames_per_second()])
			Game.end_day()
		else:
			await press("TEXT BACK")
			await shot("text_replies")
			check(home.busy, "Duff stands still while he texts")
			await press("IS IT LEGAL?")
			await shot("text_answer")
			check(not has_button("NO.") and home.duffphone.page.find_children("*", "Label", true, false).any(func(l): return l.text == Game.lines.brittany_replies[1].back.trim_prefix("BRITTANY (text): ")), "his reply and her answer are both in the conversation")
			await press("BACK")
			await press("PUT AWAY")
			check(not home.busy and int(Game.texts.get("brittany_idea", {}).get("reply", -1)) == 1 and Game.slot == "evening" and not Game.activity_done, "answered: the evening isn't spent")
			check(not Game.quests.has("brittanys_big_idea"), "and her quest still waits for the jar's first $100")
	# PHONE opened before the text comes: it lands in his hand, it's saved there and then, and it waits outside if he didn't look
	for way in ["PUT AWAY", "MESSAGES"]:
		Game.texts = {}
		Game.set_slot("evening")
		main.goto("home")
		var home: Node = await wait_scene("Home")
		await tap_at(home.phone_btn.get_global_rect().get_center())
		check(is_instance_valid(home.duffphone) and not Texts.waiting(Game), "PHONE is open before her text comes")
		var under: Vector2 = home.duffphone.page.find_children("*", "Button", true, false).filter(func(b): return b.text == "PUT AWAY")[0].get_global_rect().get_center()
		if way == "MESSAGES":
			await press("MESSAGES")
		else:
			touch(under, true)  # a finger already on a button when it comes
		for i in 60:
			await wait(.1)
			if Texts.waiting(Game): break
		await frames(3)
		var kept = JSON.parse_string(FileAccess.get_file_as_string(Game.save_path))
		check(Texts.waiting(Game) and kept.texts.has("brittany_idea"), "it comes in anyway, and it's in the save at once")
		if way == "MESSAGES":
			check(has_button("NO."), "with Messages open it shows up right there")
			await press("BACK")
		else:
			check(home.duffphone.page.find_child("Badge", true, false) != null and home.duffphone.bubble.text == Game.line("glitch/text"), "a dot on MESSAGES, and Glitch says so: %s" % home.duffphone.bubble.text)
		if way == "MESSAGES":
			await press("PUT AWAY")
		else:
			touch(under, false)
		await wait(.4)
		check(not is_instance_valid(home.duffphone) and home.phone_btn.has_node("Badge") and has_button("TEXT BACK") == (way == "PUT AWAY") and not home.busy, "phone away: a dot on PHONE%s" % (", and her text is up, waiting" if way == "PUT AWAY" else ". He's read it, so it doesn't pop up too"))
	Texts.reply(Game, 1)
	Game.end_day()
	Game.set_slot("evening")
	Game.save_game()
	load_from_disk()
	main.goto("home")
	await wait_scene("Home")
	await wait(4.5)
	check(not has_button("TEXT BACK"), "she doesn't ask again once he's answered")

## Duffphone by finger: opens, says true things, never the same twice running, holds the room still, spends nothing, closes clean.
func seg_phone() -> void:
	Game.new_game()
	main.goto("home")
	var home: Node = await wait_scene("Home")
	check(not has_button("PHONE"), "a brand-new player's first morning has no phone button yet")
	Game.debug_jump(12)
	Game.set_slot("evening")
	Texts.arrive(Game)
	Game.cash = 11.0
	Game.losses = 1
	main.goto("home")
	home = await wait_scene("Home")
	await wait(.4)
	var before := JSON.stringify(Game.to_dict())
	var area: Rect2 = home.phone_btn.get_global_rect()
	check(not area.intersects(home.top.get_global_rect()) and not home.picker.chips.values().any(func(c): return c.get_global_rect().intersects(area)) and not area.intersects(home.stick.get_global_rect()) and Rect2(Vector2.ZERO, home.ui.size).encloses(area) and area.size.y >= 44 and home.phone_btn.has_node("Badge"), "PHONE sits clear of the top bar, with a dot for the waiting text %s" % area)
	await shot("phone_button")
	await tap_at(area.get_center())
	check(is_instance_valid(home.duffphone) and home.busy and has_button("PUT AWAY"), "a finger on PHONE opens Duffphone")
	await shot("phone_home")
	var full := Rect2(Vector2.ZERO, home.ui.size)
	var case_box := Rect2(home.duffphone.body.position, home.duffphone.SIZE * home.duffphone.body.scale)
	check(full.encloses(case_box) and case_box.size.y > full.size.y * .75, "the whole phone is on the screen %s in %s" % [case_box, full.size])
	var heard := []
	var fits := true
	for i in 6:
		heard.append(home.duffphone.bubble.text)
		var said: Label = home.duffphone.bubble
		fits = fits and said.get_line_count() * said.get_line_height() <= 180
		await press("WHAT ELSE?")
	check(range(5).all(func(i): return heard[i] != heard[i + 1]) and fits, "Glitch never says the same thing twice running, and every line fits its bubble")
	check(heard.any(func(t): return Economy.money(Game.bills_total() + Game.owed) in t and "$11" in t), "he has tonight's bills and the cash right: %s" % [heard])
	var was: Vector2 = home.pos
	touch(Vector2(150, home.ui.size.y - 150), true)  # where the stick is, behind the phone
	await frames(2)
	drag(Vector2(220, home.ui.size.y - 150))
	await wait(.4)
	touch(Vector2(220, home.ui.size.y - 150), false)
	await wait(.2)
	check(home.pos == was and home.stick._touch < 0, "the room stays still while the phone is out")
	await press("MESSAGES")
	check(has_button("NO.") and has_button("BACK"), "Messages has Brittany's text, with the replies under it")
	await shot("phone_messages")
	await press("BACK")
	await tap_at(home.duffphone.page.find_children("*", "Button", true, false).filter(func(b): return b.text == "PUT AWAY")[0].get_global_rect().get_center())
	await wait(.6)
	check(not is_instance_valid(home.duffphone) and not home.busy and home.tap_target == "" and Game.slot == "evening", "PUT AWAY gives the room back, and nothing behind it was tapped")
	check(JSON.stringify(Game.to_dict()) == before, "looking at the phone changes nothing in the save: no slot, no money")
	# a thumb still down on the stick when the phone goes away: PUT AWAY pressed, the stick dragged, PUT AWAY let go
	await wait(.6)
	home.pos = was
	await tap_at(home.phone_btn.get_global_rect().get_center())
	var away: Vector2 = home.duffphone.page.find_children("*", "Button", true, false).filter(func(b): return b.text == "PUT AWAY")[0].get_global_rect().get_center()
	var c := Vector2(150, home.ui.size.y - 150)
	touch(away, true, 0)
	await frames(2)
	touch(c, true, 1)
	await frames(2)
	drag(c + Vector2(70, 0), 1)
	await frames(2)
	touch(away, false, 0)
	await frames(4)
	drag(c + Vector2(80, 0), 1)
	await wait(.5)
	check(not is_instance_valid(home.duffphone) and not home.busy and home.pos == was and home.stick.value == Vector2.ZERO, "the phone goes away with a thumb still dragging behind it: Duff doesn't walk off (%s, %s)" % [home.pos - was, home.stick.value])
	touch(c + Vector2(80, 0), false, 1)
	await frames(2)
	touch(c, true, 1)
	await frames(2)
	drag(c + Vector2(80, 0), 1)
	await wait(.4)
	touch(c + Vector2(80, 0), false, 1)
	await frames(2)
	check(home.pos.distance_to(was) > .3, "a fresh press on the stick walks him again")
	await _phone_shapes()
	for shape in [[2340, 1080], [1920, 1080], [1024, 768]]:
		var v := SubViewport.new()
		var k := minf(shape[0] / 960.0, shape[1] / 540.0)
		v.size = Vector2i(Vector2(shape[0], shape[1]) / k)
		add_child(v)
		var p: Control = load("res://scripts/duffphone.gd").new()
		v.add_child(p)
		p.show_home()
		await frames(2)
		check(Rect2(Vector2.ZERO, v.size).encloses(Rect2(p.body.position, p.SIZE * p.body.scale)) and p.body.scale.x > .8, "Duffphone fits a %dx%d screen" % shape)
		v.free()

## Real windows, not only sizes: every button on the phone answers a finger near each of its corners, and in a browser an
## upright phone asks to be turned, with Duffphone still open and working when it's back.
func _phone_shapes() -> void:
	var was := get_window().size
	for shape in [Vector2i(844, 390), Vector2i(1024, 768), Vector2i(960, 540)]:
		get_window().size = shape
		await wait(.3)
		Game.texts = {"brittany_idea": {"day": Game.day}}
		main.goto("home", {"quiet": true})
		var home: Node = await wait_scene("Home")
		await wait(.3)
		var dead := []
		var spots := func(b: Control) -> Array:
			var r := b.get_global_rect().grow(-6)
			return [r.get_center(), r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]
		var find := func(t: String) -> Button: return home.duffphone.page.find_children("*", "Button", true, false).filter(func(b): return b.text == t)[0]
		for i in 5:
			await tap_at(spots.call(home.phone_btn)[i])
			if not is_instance_valid(home.duffphone):
				dead.append(["PHONE", i])
				home.open_phone()
				await frames(2)
			var said: String = home.duffphone.bubble.text
			await tap_at(spots.call(find.call("WHAT ELSE?"))[i])
			if home.duffphone.bubble.text == said: dead.append(["WHAT ELSE?", i])
			await tap_at(spots.call(find.call("MESSAGES"))[i])
			if not home.duffphone.in_messages:
				dead.append(["MESSAGES", i])
				home.duffphone.show_messages()
			await tap_at(spots.call(find.call("BACK"))[i])
			if home.duffphone.in_messages:
				dead.append(["BACK", i])
				home.duffphone.show_home()
			if i == 0:
				main.turn_phone.on = true
				get_window().size = Vector2i(shape.y, shape.x)
				await wait(.4)
				check(main.turn_phone.visible and get_tree().paused and is_instance_valid(home.duffphone), "%s turned upright in a browser: it asks you to turn, and Duffphone stays open behind it" % shape)
				get_window().size = shape
				await wait(.4)
				main.turn_phone.on = false
				var full := Rect2(Vector2.ZERO, home.ui.size)
				check(not get_tree().paused and full.encloses(Rect2(home.duffphone.body.position, home.duffphone.SIZE * home.duffphone.body.scale)), "%s turned back: the whole phone is on the screen again" % shape)
			await tap_at(spots.call(find.call("PUT AWAY"))[i])
			await wait(.6)
			if is_instance_valid(home.duffphone):
				dead.append(["PUT AWAY", i])
				home.duffphone.close()
				await frames(2)
		for n in 3:  # Brittany's replies
			for i in 5:
				Game.texts = {"brittany_idea": {"day": Game.day}}
				home.open_phone(true)
				await frames(3)
				await tap_at(spots.call(find.call(Game.lines.brittany_replies[n].say))[i])
				if int(Game.texts.brittany_idea.get("reply", -1)) != n: dead.append([Game.lines.brittany_replies[n].say, i])
				home.duffphone.close()
				await frames(2)
		check(dead.is_empty() and Game.slot == "evening" and not Game.activity_done and home.tap_target == "", "%s: PHONE and every button on it answer a finger in the middle and at all four corners %s" % [shape, dead])
	get_window().size = was
	await wait(.3)

func tap_at(at: Vector2) -> void:
	touch(at, true)
	await frames(3)
	touch(at, false)
	await frames(2)  # the game hears the finger lift at the start of its next frame, however long this one takes
	await wait(.4)

## Every station on the real kitchen screen: he walks up at an angle, taps USE, and he and the station end up face to face.
func seg_stations() -> void:
	Game.new_game()
	Game.debug_jump(3)
	Game.set_slot("shift")
	main.goto("kitchen")
	var kitchen: Node = await wait_scene("Kitchen")
	await press("START SHIFT")
	kitchen.bot_driven = true
	var item := {"grill": "patty_raw", "fryer": "fries_raw", "board": "lettuce_raw", "trash": "bun", "plate": "bun", "pass": "plate", "crate": ""}
	for id in kitchen.k.stations:
		var kind: String = kitchen.k.stations[id].kind
		kitchen.k.held = item[kind]
		kitchen.k.held_plate = ["bun", "patty"] if kind == "pass" else []
		var spot: Vector2 = kitchen.k._reach_point(kitchen.k.stations[id].pos)
		kitchen.k.chef = (spot + kitchen.k.front(id) * .5 + kitchen.k.front(id).orthogonal() * .3)
		kitchen.bot_move = kitchen.k.front(id).orthogonal() * .2  # sideways on
		await frames(2)
		kitchen.bot_move = Vector2.ZERO
		check(kitchen.k.nearest_station() == id, "%s is the one in reach" % id)
		if kitchen.k.held != "":
			await wait(.35)
			var food: Node3D = kitchen.held_node
			var ahead: Vector3 = kitchen.duff.to_local(food.global_position)  # he faces -Z
			var reach := 0.0
			for hand in kitchen.duff.skeleton.find_children("*", "BoneAttachment3D", false, false):
				if hand.bone_name == "RightHand" and hand.is_ancestor_of(food):
					reach = hand.global_position.distance_to(food.global_position)
			check(reach > .05 and reach < .45 and ahead.z < -.25 and absf(ahead.x) < .1 and ahead.y > .9,
				"%s: the %s is in his hands, out in front of him (%.2f m ahead, %.2f m up)" % [id, kitchen.k.held, -ahead.z, ahead.y])
		kitchen.press_use()
		await wait(.9)
		var body: Node3D = kitchen.station_nodes[id].body
		var to_him: Vector3 = (kitchen.duff.global_position - body.global_position).normalized()
		var his_front: Vector3 = -kitchen.duff.global_transform.basis.z
		check(body.global_transform.basis.z.dot(to_him) > .99 and his_front.dot(-to_him) > .99,
			"%s: its front faces him (%.2f) and he faces it (%.2f)" % [id, body.global_transform.basis.z.dot(to_him), his_front.dot(-to_him)])
		var words: Label3D = kitchen.station_nodes[id].root.get_node("Name")
		check(words.global_transform.basis.is_equal_approx(Basis.IDENTITY), "%s: its name still faces us" % id)
	kitchen.bot_driven = false
	main.goto("home")
	await wait_scene("Home")

var player := "machine"  ## seg_life only: machine, average or sloppy (tools/bots.gd Person)
## seg_life at home. Quests and a weekly gym trip always come first. couch = Madison in the evenings, nothing else. madison =
## her first, the bag at night when she's asleep. octavia, bag = that one in every slot. mix = a different one each day.
var home_time := "couch"
var life_seed := 0  ## pins the run (prices, days, tickets)
var who: Bots.Person
var segments := ["day", "family", "quests", "endgame", "replay", "title", "ending", "stations", "names", "bars", "picks", "first_time", "week", "try", "text", "phone", "faces", "screens", "resume", "big_jar", "pause", "falcors_fleas", "bus_pass_math", "corner", "red_hand", "batch1", "variety", "counter", "reactions"]

## The Dec 21 playtest fixes, on the real screens: Sonny first, the kitchen pointer, and the turn-your-phone screen.
func seg_first_time() -> void:
	var size_was := get_window().size
	for shape in [Vector2i(480, 270), Vector2i(1024, 768), Vector2i(844, 390)]:  # the very first thing a new player sees
		get_window().size = shape
		Game.meta.finished = 0
		Game.new_game()
		main.goto("title")
		await wait_scene("Title")
		main.goto("home")
		var h: Node = await wait_scene("Home")
		await wait(.4)
		var line: Label = h.ui.get_children().filter(func(n): return n is Label and n.text == Game.line("morning_open"))[0]
		var clear := 0
		var looks := 0
		var line_at := Rect2()
		for i in 20:  # it bounces
			await wait(.05)
			if not is_instance_valid(line): break  # a slow machine: the line has had its time
			looks += 1
			line_at = line.get_global_rect()
			var at: Vector2 = h.cam.unproject_position(h.mark.words.global_position)
			clear += int(not line_at.intersects(Rect2(at - Vector2(75, 20), Vector2(150, 40))) and not line_at.intersects(h.top.get_parent().get_global_rect()))
		check(h.mark.visible and looks > 3 and clear == looks, "%s: the first morning's line stays clear of START HERE and the top bar (%d of %d looks) %s" % [shape, clear, looks, line_at])
		await shot("first_morning")
	get_window().size = size_was
	await wait(.2)
	Game.meta.finished = 0
	Game.new_game()
	Game.set_slot("morning")
	main.goto("home")
	var home: Node = await wait_scene("Home")
	await wait(.6)
	check(home.near == "gym" and home.use_btn.text.begins_with("SONNY'S") and home.use_btn.glow, "first morning: the big button starts on Sonny's gym and glows (%s)" % home.near)
	check(home.mark != null and home.mark.visible and "gym bag" in home.hint.text, "first morning: an arrow and the hint both point at the gym bag")
	await wait(2.6)
	await shot("first_morning")
	await walk_to(home, home.SPOTS.door.at)
	check(home.near == "door", "the door is still there to use")
	home.use()
	await wait(.4)
	check(Game.slot == "morning" and has_button("TRAIN FIRST"), "heading to work untrained asks once first")
	await shot("first_morning_skip")
	await press("SKIP IT")
	await wait(.6)
	check(Game.slot == "shift" and not Game.moves.has("counter"), "SKIP IT really goes to work")
	await press("NEXT")
	var kitchen: Node = await wait_scene("Kitchen")
	await press("START SHIFT")
	await wait(.4)
	check(kitchen.coach != null and kitchen.mark.visible and kitchen.hint_lbl.text != "", "first shift: the pointer is up (%s)" % kitchen.hint_lbl.text)
	await shot("first_shift")
	await run_shift(kitchen)
	check(kitchen.coach.knows("pass") and kitchen.coach.knows("plate") and not kitchen.mark.visible, "by the end of the shift the pointer has gone quiet")
	Game.debug_jump(2)
	main.goto("home", {"quiet": true})
	home = await wait_scene("Home")
	check(home.mark == null and home.use_btn.color == Ui.YELLOW, "day 2: no arrow, no nudge")
	Game.set_slot("shift")
	main.goto("kitchen")
	kitchen = await wait_scene("Kitchen")
	check(kitchen.coach == null, "day 2: no kitchen pointer")
	await press("START SHIFT")
	var was := get_window().size
	main.turn_phone.on = true  # what the browser build turns on
	get_window().size = Vector2i(390, 844)
	await wait(.5)
	var clock: float = kitchen.k.time
	await get_tree().create_timer(1.0, true).timeout
	check(main.turn_phone.visible and get_tree().paused and is_equal_approx(kitchen.k.time, clock), "held upright in a browser: it asks you to turn, and the shift waits")
	await shot("turn_your_phone")
	for shape in [Vector2i(270, 480), Vector2i(768, 1024), Vector2i(390, 844)]:
		get_window().size = shape
		await get_tree().create_timer(.4, true).timeout
		var big: Rect2 = main.turn_phone.words.get_global_rect()
		var small: Rect2 = main.turn_phone.small.get_global_rect()
		check(not big.intersects(small) and main.turn_phone.root.get_global_rect().encloses(small) and small.end.y < main.turn_phone.root.size.y * .42, "%s: the small words sit under the big ones, over Duff's head %s %s" % [shape, big, small])
	get_window().size = was
	await get_tree().create_timer(.5, true).timeout
	clock = kitchen.k.time
	await wait(.6)
	check(not main.turn_phone.visible and not get_tree().paused and kitchen.k.time > clock, "turned back: the shift carries on")
	Game.hold("test", true)  # already paused before the phone turns
	get_window().size = Vector2i(390, 844)
	await get_tree().create_timer(.4, true).timeout
	get_window().size = was
	await get_tree().create_timer(.4, true).timeout
	check(not main.turn_phone.visible and get_tree().paused, "a game that was already paused stays paused after turning up and back")
	Game.hold("test", false)
	main.turn_phone.on = false
	get_window().size = Vector2i(390, 844)
	await get_tree().create_timer(.4, true).timeout
	check(not main.turn_phone.visible, "the app never shows it: its screen is locked sideways")
	get_window().size = was
	await wait(.3)

## Days 3 to 5 back to back, every screen, no jumps between days: past where the Dec 21 playtest stopped.
func seg_week() -> void:
	Game.new_game()
	Game.cash = 60.0
	Game.fund = 120.0
	Game.milestones = [100]
	Game.strength = 4
	Game.moves = ["counter"]
	Game.debug_jump(3)
	Game.refresh_unlocks()
	main.goto("home")
	for day in [3, 4, 5]:
		var tag := "d%d" % day
		await settle_moments()
		var home: Node = await wait_scene("Home")
		check(Game.day == day and Game.slot == "morning", "%s: morning at home" % tag)
		await wait(1.2)
		await shot(tag + "_morning")
		await walk_to(home, home.SPOTS.door.at)
		home.use()
		await wait(.8)
		await press("NEXT")
		var fights := 0
		for i in 400:
			var cur: Node = main.current
			if cur.name == "Home":
				break
			if cur.name == "Kitchen":
				await play_kitchen(tag)
			elif cur.name == "Street":
				var r: Dictionary = await play_fight_here("%s_%d" % [tag, fights])
				fights += 1
				check(r.won, "%s: fight %d won" % [tag, fights])
			elif cur.name in ["Milestone", "Story"]:
				if not Ui.press(main, "FIGHT") and not Ui.press(main, "GO"): Ui.press(main, "NEXT")
				await wait(.4)
			else:
				await wait(.3)
		await settle_moments()
		home = await wait_scene("Home")
		await wait(1.0)
		for i in 8:  # a family evening card, if there is one tonight
			if not home.busy: break
			for b in home.find_children("*", "Button", true, false):
				if b.is_visible_in_tree() and b.text != "SAVE & QUIT":
					b.pressed.emit()
					break
			await wait(.8)
			await settle_moments()
			home = await wait_scene("Home")
		check(Game.slot == "evening", "%s: home for the evening after %d fights" % [tag, fights])
		await shot(tag + "_evening")
		await walk_to(home, home.SPOTS.couch.at, 10.0)
		home.use()
		await wait(3.4)
		if day == 4:  # the second evening with Madison: her first heart
			for i in 40:  # on a slow machine the couch takes a little longer
				if has_button("NICE"): break
				await wait(.1)
			check(has_button("NICE") and Game.hearts() == 1, "d4: her first heart gets its card")
			await press("NICE")
		await walk_to(home, home.SPOTS.bed.at, 10.0)
		home.use()
		await wait(.9)
		check(Game.day == day + 1, "%s: slept, day %d starts" % [tag, Game.day])
		await press("NEXT")
		await press("WAKE UP")

## The whole game, day 1 to the ending, no jumps and nothing handed over: trains, works, fights, fills the jar, takes
## every quest the map offers and answers every card. No pictures, so run it with tools/whole_run.sh (headless, minutes).
func seg_life() -> void:
	Game.new_game()
	if life_seed > 0:
		Game.run_seed = life_seed
	main.goto("home")
	who = null if player == "machine" else Bots.Person.new(player)
	var tally := {"shifts": 0, "won": 0, "lost": 0, "moments": 0, "quests": 0, "kitchen_s": 0.0, "fight_s": 0.0}
	var lost := []
	var last := ""
	var stuck := 0
	var jar_day := 0
	var tried := {}
	while stuck < 600:
		await wait(.05)
		var cur: Node = main.current
		var now := "%d %s %s %d" % [Game.day, Game.slot, cur.name, cur.get_instance_id()]
		stuck = stuck + 1 if now == last else 0
		if now != last and cur.name == "Home" and Game.slot == "morning":
			print("LIFE day %d cash %.0f jar %.0f strength %d %s" % [Game.day, Game.cash, Game.fund, Game.strength, tally])
		last = now
		match str(cur.name):
			"Credits":
				break
			"Kitchen":
				if not cur.started:
					for b in SHIFT_BUTTONS:
						if Ui.press(main, b): break
				elif not cur.finished:
					cur.bot_driven = true
					cur.bot = who.kitchen if who else Bots.kitchen
					Engine.time_scale = 16.0
					while not cur.finished:
						await get_tree().process_frame
					Engine.time_scale = 1.0
					tally.shifts += 1
					tally.kitchen_s += cur.k.time
				elif not Ui.press(main, "CLOCK OUT"):
					Ui.press(main, "CONTINUE")
			"Street":
				var cur_enc: String = cur.data.get("enc", "?")
				var rules: FightRules = cur.f
				var r := await play_fight_here("life")
				tally.fight_s += rules.time
				print("LIFE fight day %d %s %s %.0fs health %.0f" % [Game.day, cur_enc, "won" if r.won else "lost", rules.time, rules.duff.hp])
				tally["won" if r.won else "lost"] += 1
				if not r.won:
					lost.append("day %d %s" % [Game.day, cur_enc])
			"Training":
				if not Ui.press(main, "GLOVES ON") and not cur.finished and cur.dr.current() != "" and cur.dr.t > .25:
					cur.press(cur.dr.current())
				elif cur.finished:
					Ui.press(main, "TO THE KITCHEN")
			"Milestone":
				if DisplayServer.get_name() == "headless":
					RenderingServer.frame_post_draw.emit()  # nothing is drawn, so the fridge photo would wait for ever
				if Ui.press(main, "NEXT"):
					tally.moments += 1
			"City":
				var went := false
				for e in Quests.board(Game):
					if e.blocked == "" and not went and not tried.has("%d %s" % [Game.day, e.quest.id]):
						tried["%d %s" % [Game.day, e.quest.id]] = true
						tally.quests += 1
						went = await pick_quest(e.quest.id)
				if not went:
					Ui.press(main, "STAY HOME")
			"Home":
				if cur.busy or cur.jar_panel != null:
					press_any(["SPARE", "DONE"] if cur.jar_panel != null and jar_day != Game.day else ["DONE"])
					if cur.jar_panel == null or jar_day != Game.day:
						jar_day = Game.day
					continue
				var to := "bed"
				var spot: String = {"madison": "couch", "octavia": "crib", "bag": "bag"}.get(home_time, ["couch", "crib", "bag"][Game.day % 3])
				if Game.slot == "morning":
					to = "gym" if Game.day == 1 or Game.day % 7 == 0 else ("door" if Game.activity_done or home_time == "couch" else spot)
				elif Game.slot == "night" and home_time != "couch" and not Game.activity_done:
					to = "bag" if spot == "couch" else spot  # Madison's asleep
				elif Game.slot == "evening":
					to = "jar" if jar_day != Game.day else ("couch" if home_time == "couch" else spot)
					if to != "jar" and Quests.board(Game).any(func(e): return e.blocked == "" and not tried.has("%d %s" % [Game.day, e.quest.id])):
						to = "door"
				cur.pos = cur.SPOTS[to].at
				await wait(.1)
				if is_instance_valid(cur) and main.current == cur and not cur.busy:
					cur.use()
			_:
				press_any([])
	var where := "%s, buttons %s" % [last, visible_buttons()]
	check(main.current.name == "Credits", "the whole game plays from day 1 to the credits with no jumps (%s)" % where)
	check(Game.day == Cal.college_day(), "the credits land on day %d (day %d)" % [Cal.college_day(), Game.day])
	print("LIFE END ", player, " ", home_time, " hearts ", Game.hearts(), " seed ", Game.run_seed, " ", tally, " jar ", Game.fund, " ending ", Endings.pick(Game.flags).id, " lost ", lost)
	var open := []
	for id in Game.quests:
		if not Quests.done(Game, id): open.append(id)
	check(open.is_empty(), "every quest it unlocked is finished (%d of %d)" % [Game.quests.size() - open.size(), Game.quests.size()])
	var never: Array = Quests.data().quests.filter(func(q): return not Quests.done(Game, q.id)).map(func(q): return q.id)
	check(never.is_empty(), "and that's every quest in the game (%d in the book, not finished: %s)" % [Quests.data().quests.size(), never])
	print("LIFE quests unlocked %d, unfinished %s, districts %s" % [Game.quests.size(), open, Game.districts])

func visible_buttons() -> Array:
	return main.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled).map(func(b): return b.text)

## Whoever talks has their portrait beside the words, on every card and shout they have, on every sideways screen shape.
func seg_faces() -> void:
	var was: int = Game.day
	var cards := []  # [words, who should be there]
	for q in Quests.data().quests:
		for step in q.steps:
			for pages in [step.get("pages", []), step.get("win", {}).get("pages", []), step.get("lose", {}).get("pages", [])]:
				for p in pages: cards.append([p.body, "", ""])
	for e in Family.events():
		cards.append([e.body, e.get("who", ""), e.get("who", "madison" if e.id == "anniversary" else "")])
	for id in Game.lines.fights: cards.append([Game.lines.fights[id].intro, "", ""])
	for g in Game.lines.grade: cards.append([Game.lines.grade[g] + "\n\nServed 12 · Walked out 0 · Burnt 0\nEveryone served with 0:42 on the clock.\n\nPaid $120.\nTime bonus goes straight into Octavia's jar.", "", "sonny"])
	cards.append([Game.lines.sonny_intro + "\n\nWalk to a station and tap USE. Build the plate the ticket wants, then serve it at the PASS.\n\nOCTAVIA: +25% tips\nMADISON: customers wait 20% longer\nOUT IN TOWN: +10% tips", "", "sonny"])
	cards.append(["Tue Apr, Year 15. Octavia is 14 years old.\nShe's a teen now.\n\nHELPING YOU TODAY\nOCTAVIA: +20 health, +25% tips\nMADISON: +4 damage, customers wait 20% longer\nPUNCHING BAG: +1.5 damage", "octavia", "octavia"])
	for shape in [Vector2i(844, 390), Vector2i(1024, 768), Vector2i(1280, 720)]:
		var v := SubViewport.new()
		v.size = Vector2i(Vector2(shape) / minf(shape.x / 960.0, shape.y / 540.0))
		add_child(v)
		var root := Control.new()
		root.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.theme = Ui.theme()
		v.add_child(root)
		var bad := []
		var seen := {}
		for c in cards:
			var want: String = c[2]
			for n in ["SONNY", "MADISON", "BRITTANY"]:
				if want == "" and (n + ": " in c[0] or n + " DUTTON: " in c[0]): want = n.to_lower()
			if want == "" and "Madison" in c[0] and "\"" in c[0]: want = "madison"
			var card := Ui.card(root, "THE NINTH ROUND", c[0], [["NEXT", func(): pass]], Ui.RED, c[1])
			await frames(2)
			var face := card.find_child("Face", true, false) as TextureRect
			var words: Label = card.find_children("*", "Label", true, false).filter(func(l): return l.text == c[0])[0]
			var who: String = face.get_meta("who") if face else ""
			seen[who] = seen.get(who, 0) + 1
			if who != want: bad.append(["wants " + want, who, c[0]])
			if not Rect2(Vector2.ZERO, v.size).encloses(card.get_global_rect()): bad.append(["off the screen", card.get_global_rect(), c[0]])
			if words.size.x < 580: bad.append(["words squeezed", words.size, c[0]])
			if face and (face.size != Vector2(Ui.FACE, Ui.FACE) or face.get_global_rect().intersects(words.get_global_rect())): bad.append(["face on the words", face.get_global_rect(), c[0]])
			card.get_parent().free()
		check(bad.is_empty() and seen.size() == 5, "%s: %d cards, each with the right face or none, all of it on the screen %s %s" % [shape, cards.size(), seen, bad])
		var off := []
		var shouts := 0
		for t in Game.lines.sonny.values().reduce(func(a, x): return a + x, []) + ["TOMORROW: the grocery sale"]:
			var l := Ui.toast(root, t)
			await frames(2)
			var face := l.get_node_or_null("Face") as TextureRect
			if (face != null) != t.begins_with("SONNY"): off.append(["face", t])
			if face:
				shouts += 1
				if not Rect2(Vector2.ZERO, v.size).encloses(Rect2(l.position + face.position, face.size)) or face.position.x + face.size.x > 0: off.append([l.position, face.position, t])
			l.free()
		check(shouts >= 9 and off.is_empty(), "%s: Sonny's face is beside each of his %d shouts, on the screen %s" % [shape, shouts, off])
		v.free()
	# the day card shows her at the age she is
	var ages := {}
	for day in [2, 19, 55, 95, 170]:
		Game.day = day
		ages[Cal.stage(day)] = Ui.face_of("octavia", 100).texture.resource_path.get_file()
	Game.day = was
	check(ages == {"baby": "octavia_baby.png", "toddler": "octavia_toddler.png", "kid": "octavia_adolescent.png", "big_kid": "octavia_adolescent.png", "teen": "octavia_teen.png"}, "Octavia's portrait grows up with her %s" % ages)

## Presses the first of `first` that's up, else whatever a card is offering.
func press_any(first: Array) -> void:
	for t in first:
		if Ui.press(main, t):
			return
	for t in visible_buttons():
		if t not in ["SAVE & QUIT", "SETTINGS", "PHONE", "+$10", "+$25", "ALL", "SPARE", "DONE"]:
			Ui.press(main, t)
			return

func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fights="):
			fights = a.trim_prefix("--fights=").to_int()
		if a.begins_with("--fps="):
			fps = int(a.get_slice("=", 1))
		if a.begins_with("--segments="):
			segments = Array(a.get_slice("=", 1).split(","))
		if a.begins_with("--player="):
			player = a.get_slice("=", 1)
		if a.begins_with("--home="):
			home_time = a.get_slice("=", 1)
		if a.begins_with("--seed="):
			life_seed = int(a.get_slice("=", 1))
	if segments.has("day"):
		await seg_day()
	else:
		await wait(1.0)
		await start_over()
		await wait(1.0)
	for seg in segments:
		if seg != "day":
			await call("seg_" + seg)
	var log_path := out_dir.path_join("play_log.txt")
	var lf := FileAccess.open(log_path, FileAccess.WRITE)
	if lf:
		lf.store_string("\n".join(Game.play_log) + "\n")
	print("PLAYLOG ", log_path)
	check(OwnFiles.list() == own, "the player's own save, settings, try-out save and photos were never made, changed or deleted (%d files)" % own.size())
	print("AUTOPLAY PASS" if fails == 0 else "AUTOPLAY FAIL (%d)" % fails)
	get_tree().quit(0 if fails == 0 else 1)

## Evening at home on a given day: answers the family event (if any) and the photo after it.
func family_evening(to_day: int, tag: String, choice := 0) -> String:
	Game.debug_jump(to_day)
	Game.set_slot("evening")
	main.goto("home")
	var home: Node = await wait_scene("Home")
	await wait(1.0)
	var e := Family.event_for(Game.day, Game.bond, Game.events_seen)
	if e.is_empty():
		await shot(tag + "_evening")
		return ""
	await shot(tag + "_event")
	var c: Dictionary = e.choices[choice]
	var cost := float(c.get("effects", {}).get("cash", 0.0))
	await press(c.label + (" (%s)" % Economy.money(-cost) if cost < 0 else ""))
	await press("NICE")
	if e.has("photo"):
		var ms: Node = await wait_scene("Milestone")
		await wait(1.5)
		await shot(tag + "_photo")
		await wait(3.2)
		await press("NEXT")
		await wait_scene("Home")
	await wait(.6)
	await shot(tag + "_after")
	return e.id

## M3: Octavia grows, family events, fridge photos, random days.
func seg_family() -> void:
	var photos_before := Game.photos.size()
	check(await family_evening(7, "m3_age1", 1) == "birthday", "day 7: Octavia's first birthday")
	check(await family_evening(8, "m3_steps") == "first_steps", "day 8: first steps")
	check(Cal.stage(Game.day) == "toddler" and main.current.find_child("Octavia", true, false) != null, "she's a toddler, standing in the play corner")
	await family_evening(31, "m3_age3")
	check(Cal.stage(Game.day) == "kid", "day 31: a kid")
	await family_evening(151, "m3_teen")
	check(Cal.stage(Game.day) == "teen", "day 151: a teen")
	check(Game.photos.size() >= photos_before + 2, "family photos pile up on the fridge (%d photos)" % Game.photos.size())
	# a random day's twist shows in the morning
	var d := 3
	while Family.today(d, Game.run_seed).id == "normal":
		d += 1
	Game.debug_jump(d)
	main.goto("home")
	await wait_scene("Home")
	await wait(1.0)
	await shot("m3_twist_morning")
	check(Game.twist_day == d, "day %d's twist (%s) is announced in the morning" % [d, Family.today(d, Game.run_seed).title])
	# night bills show the stage line
	Game.debug_jump(160)
	Game.set_slot("night")
	main.goto("home")
	var home: Node = await wait_scene("Home")
	await walk_to(home, home.SPOTS.bed.at, 10.0)
	home.use()
	await wait(.8)
	await shot("m3_teen_bills")
	check(Game.day == 161, "a teen's night ends the day too")
	await press("NEXT")
	await press("WAKE UP")
	await wait_scene("Home")
	await shot("m3_teen_morning")

func press_prefix(prefix: String) -> bool:
	for b in main.find_children("*", "Button", true, false):
		var btn := b as Button
		if btn.is_visible_in_tree() and not btn.disabled and btn.text.begins_with(prefix):
			btn.pressed.emit()
			await wait(.3)
			return true
	return false

## Clicks through quest pages, choices and fights until Duff is home again.
func drive_until_home(tag: String, choice := "") -> Dictionary:
	var seen := {"fight": false, "won": false}
	var shots := 0
	for i in 200:
		var cur: Node = main.current
		if cur.name == "Home":
			break
		if cur.name == "Street":
			var r: Dictionary = await play_fight_here(tag)
			seen.fight = true
			seen.won = r.won
			continue
		if shots < 3 and cur.name in ["Quest", "City"]:
			await shot("%s_%s" % [tag, cur.name.to_lower()])
			shots += 1
		if choice != "" and await press_prefix(choice):
			choice = ""
			continue
		var pressed := false
		for t in ["NEXT", "FIGHT", "HOME", "NICE", "PUT 'EM UP"]:
			if Ui.press(main, t):
				pressed = true
				await wait(.3)
				break
		if not pressed:
			await wait(.3)
	await wait(.6)
	return seen

func play_fight_here(tag: String) -> Dictionary:
	var street: Node = main.current
	await press(street.enc.get("button", "PUT 'EM UP"))
	street.bot_driven = true
	Engine.time_scale = 1.5
	var shot_done := false
	while not street.over:
		var inp := who.fight(street.f) if who else Bots.fight(street.f)
		street.bot_move = inp.move
		if inp.action != "":
			street.press(inp.action)
		if not shot_done and street.f.time > 2.5:
			shot_done = true
			Engine.time_scale = 1.0
			await shot(tag + "_fight")
			Engine.time_scale = 1.5
		await get_tree().process_frame
	Engine.time_scale = 1.0
	var won: bool = street.f.result == "win"
	await wait(2.0)
	await press("CONTINUE")
	return {"won": won}

## Plays through any milestone moments that are waiting (they show before home).
func settle_moments() -> void:
	for i in 60:
		var cur: Node = main.current
		if cur.name != "Milestone" and Game.moment_to_show() == 0:
			return
		if cur.name == "Milestone":
			Ui.press(main, "NEXT")
		elif cur.name == "Home":
			await wait(.5)  # home is about to hand over to the moment
		await wait(.5)

## On the city map: tap the sign of the quest's district, then the quest in the list it opens.
func pick_quest(qid: String) -> bool:
	var q := Quests.get_quest(qid)
	await press_prefix(Quests.district(q.district).name)
	return await press_prefix(q.name + "\n")

## The city map, early (one district) and late (all of them, every quest, big numbers), on every shape of screen: every
## district has its sign, every open quest is in its district's list and scrolls fully into view, nothing is cut off and
## nothing sits on anything else.
func check_city() -> void:
	var kept := [Game.day, Game.cash, Game.fund, Game.districts, Game.quests, Game.quest_state]
	for late in [true, false]:
		Game.day = 197 if late else 3
		Game.cash = 1234.0 if late else 40.0
		Game.fund = 31287.0 if late else 62.0
		Game.districts = Quests.data().districts.keys() if late else ["downtown"]
		Game.quests = Quests.data().quests.map(func(q): return q.id) if late else ["no_sleep", "brittanys_big_idea"]
		Game.quest_state = {"garage_sale_gauntlet": {"step": 1, "next_day": 0}} if late else {}
		for shape in [Vector2i(844, 390), Vector2i(915, 412), Vector2i(960, 540), Vector2i(1180, 820), Vector2i(480, 270), Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1040, 480)]:
			var tag := "%s, %s" % [shape, "late in the game" if late else "early on"]
			var v := SubViewport.new()
			v.size = Vector2i(Vector2(shape) / minf(shape.x / 960.0, shape.y / 540.0))
			add_child(v)
			var c: Control = load("res://scenes/city.gd").new()
			c.main = main
			c.set_anchors_preset(Control.PRESET_FULL_RECT)
			v.add_child(c)
			await frames(5)
			var full := Rect2(Vector2.ZERO, v.size)
			var signs: Dictionary = c.get("signs") if c.get("signs") else {}
			var lists: Array = c.root.find_children("*", "ScrollContainer", true, false).filter(func(n): return n.is_visible_in_tree())
			var on := {"the bar": c.root.get_node("TopBar"), "the question": c.root.get_children().filter(func(n): return n is Label)[0],
				"STAY HOME": c.root.find_children("*", "Button", true, false).filter(func(b): return b.text == "STAY HOME")[0], "the list": lists[0]}
			for d in signs: on[d] = signs[d]
			var bad := []
			for a in on:
				if not full.encloses(on[a].get_global_rect()): bad.append("%s is cut off" % a)
				for b in on:
					if a < b and on[a].get_global_rect().intersects(on[b].get_global_rect()): bad.append("%s is on %s" % [a, b])
			check(bad.is_empty(), "%s: the city map shows the whole jar total, the list and every sign, clear of each other %s" % [tag, bad])
			check(signs.size() == 5 and signs.keys().all(func(d): return signs[d].text == Quests.district(d).name and signs[d].size.y >= 40)
				and signs.keys().all(func(d): return (signs[d].find_child("Closed", true, false) != null) == not Game.districts.has(d)),
				"%s: all five districts have a sign, and the shut ones a CLOSED board" % tag)
			var got := []
			var hard := []
			for d in signs:
				signs[d].pressed.emit()
				await frames(3)
				var list: ScrollContainer = c.root.find_children("*", "ScrollContainer", true, false).filter(func(n): return n.is_visible_in_tree())[0]
				for b in list.find_children("*", "Button", true, false):
					if not b.is_visible_in_tree(): continue
					list.ensure_control_visible(b)
					await frames(2)
					var name_: String = b.text.get_slice("\n", 0)
					got.append(name_)
					var wide: float = Array(b.text.split("\n")).map(func(t): return Ui.FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x).max()
					if not list.get_global_rect().grow(1).encloses(b.get_global_rect()) or b.size.y < 64 or wide > b.size.x - 16: hard.append([name_, b.get_global_rect(), wide])
			var want: Array = Quests.board(Game).map(func(e): return e.quest.name)
			got.sort()
			want.sort()
			check(want.size() == (Quests.data().quests.size() if late else 2) and got == want and hard.is_empty(), "%s: all %d open quests are under their districts' signs, big, whole and in reach %s" % [tag, want.size(), hard if got == want else [got, want]])
			v.free()
	Game.day = kept[0]
	Game.cash = kept[1]
	Game.fund = kept[2]
	Game.districts = kept[3]
	Game.quests = kept[4]
	Game.quest_state = kept[5]

## The screens round the fights and the shift: the city map, and the picture behind every quest page and story card.
func seg_screens() -> void:
	Game.new_game()
	await check_city()
	Game.districts = ["downtown", "eastside", "strip"]
	Game.quests = ["no_sleep", "gig_night"]
	Game.set_slot("evening")
	main.goto("city")
	var city: Node = await wait_scene("City")
	await frames(4)
	await tap_at(city.signs.strip.get_global_rect().get_center())
	check(city.open == "strip", "a finger on THE STRIP's sign opens its quests")
	await frames(3)
	await tap_at(city.rows.get_child(0).get_global_rect().get_center())
	await wait(.3)
	check(main.current.name == "Quest" and main.current.q.id == "gig_night" and Game.slot == "night", "and a finger on GIG NIGHT goes there, for the evening")
	Game.new_game()
	var bad := []
	var seen := 0
	for q in Quests.data().quests:
		for i in q.steps.size():
			Game.quest_state = {q.id: {"step": i, "next_day": 0}}
			main.goto("quest", {"id": q.id})
			await frames(2)
			seen += 1
			if not showing(Backdrops.for_step(q.id, i, q.steps[i])): bad.append("%s %d" % [q.id, i])
	check(seen == Quests.data().quests.reduce(func(n, q): return n + q.steps.size(), 0) and bad.is_empty(), "all %d quest steps play in front of their own picture %s" % [seen, bad])
	Game.quest_state = {}
	bad = []
	for enc in ["bus_stop", "bus_seat", "dine_dash", "porch_pirate"]:
		main.run(main.fight_steps(enc))
		await frames(2)
		if not showing(Backdrops.for_fight(enc)): bad.append(enc)
	check(bad.is_empty(), "each everyday fight is introduced in front of its own place %s" % [bad])
	Game.new_game()
	main.leave_for_work()
	await frames(2)
	check(showing("bus_ride"), "THE BUS is a card on the bus")
	Game.new_game()
	Game.cash = 1.0  # not enough for the fare
	main.leave_for_work()
	await frames(2)
	var words := " ".join(main.current.find_children("*", "Label", true, false).map(func(l): return l.text))
	check(showing("walk_to_work") and "ON FOOT" in words and "you walk" in words and not "7:10" in words and not "THE BUS" in words, "short on fare: he's on foot in the picture and in the words (%s)" % words)
	var turns := []
	var turned := 0
	for q in Quests.data().quests:
		for i in q.steps.size():
			for o in q.steps[i].get("choice", {}).get("options", []):
				for out in o.get("outcomes", [o]):
					if not out.has("fight"): continue
					turned += 1
					Game.new_game()
					Game.quests = [q.id]
					Game.quest_state = {q.id: {"step": i, "next_day": 0}}
					main.goto("quest", {"id": q.id})
					await frames(2)
					var before := showing(Backdrops.for_step(q.id, i, q.steps[i]))
					for c in main.current.root.get_children(): c.queue_free()
					main.current._outcome(out, {})
					await frames(2)
					var during := showing(Backdrops.for_fight(out.fight))
					Game.last_fight_won = true
					main.goto("quest", {"id": q.id, "phase": "after_fight", "enc": out.fight, "quest": {"id": q.id, "step": i, "from_choice": true, "reward": {}, "out": out, "lines": []}})
					await frames(2)
					if not (before and during and showing(Backdrops.for_fight(out.fight))): turns.append("%s %s" % [q.id, o.label])
	check(turned == 4 and turns.is_empty(), "the %d choices that turn into a fight: the page before it and the way home show where it is %s" % [turned, turns])
	Game.new_game()
	Game.set_slot("night")
	main.goto("home", {"quiet": true})
	var home: Node = await wait_scene("Home")
	home._sleep()
	await frames(2)
	check(showing("home_bills"), "the bills come at the kitchen table")
	await press("NEXT")
	await frames(2)
	check(showing("home_morning"), "and the next day starts in the morning")
	Look.lite = true
	main.goto("quest", {"id": "the_league"})
	await wait(1.0)
	check(main.current.find_child("Picture", true, false) != null and main.current.find_child("Picture", true, false).scale == Vector2.ONE, "LITE: the picture stays put")
	Look.lite = false
	main.goto("title")

## Is this the picture up now, over the whole screen?
func showing(id: String) -> bool:
	var b: Control = main.current.find_child("Backdrop", true, false)
	return id != "" and b != null and b.get_meta("id") == id and b.get_node("Picture").texture != null and b.size.is_equal_approx(b.get_viewport_rect().size) and b.get_node("Picture").size.is_equal_approx(b.size)

## Evening out: from home, through the door to the city map, into a quest.
func quest_evening(to_day: int, qid: String, tag: String, choice := "") -> Dictionary:
	await settle_moments()
	Game.debug_jump(to_day)
	Game.set_slot("evening")
	Game.event_day = to_day  # skip family events here; M3 covers them
	main.goto("home", {"quiet": true})
	var home: Node = await wait_scene("Home")
	await walk_to(home, home.SPOTS.door.at)
	check(home.near == "door" and home.action("door")[1] == "out", "%s: the door says GO OUT in the evening" % tag)
	home.use()
	await wait_scene("City")
	await shot(tag + "_map")
	var q := Quests.get_quest(qid)
	var ok: bool = await pick_quest(qid)
	check(ok, "%s: %s is on the map" % [tag, q.name])
	var r := await drive_until_home(tag, choice)
	return r

## M4: quests and Eastside.
func seg_quests() -> void:
	Game.new_game()
	Game.cash = 600.0
	Game.strength = 5
	Game.moves = ["counter", "haymaker", "sweep"]
	Game.debug_jump(5)
	Game.set_slot("evening")
	Game.event_day = 5
	main.goto("home", {"quiet": true})
	var home: Node = await wait_scene("Home")
	await walk_to(home, home.SPOTS.jar.at, 10.0)
	home.use()
	await wait(.5)
	await press("+$25")
	await press("ALL")
	for i in 2:
		await wait_scene("Milestone")
		for k in 120:
			if has_button("NEXT"): break
			await wait(.1)
		await shot("m4_milestone_%d" % i)
		for j in 4:
			if not Ui.press(main, "NEXT"):
				break
			await wait(.4)
	await wait_scene("Home")
	check(Game.districts.has("eastside") and Game.milestones.has(500), "the jar's $500 milestone opens Eastside")
	for shape in [Vector2i(844, 390), Vector2i(1024, 768), Vector2i(390, 844)]:
		var v := SubViewport.new()
		v.size = Vector2i(Vector2(shape) / minf(shape.x / 960.0, shape.y / 540.0))
		add_child(v)
		var root := Control.new()
		root.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.add_child(root)
		var out := []
		for m in Tune.MILESTONES:
			if Economy.reward(m).quest == "":
				continue
			var card := Ui.card(root, "NEW QUEST", Economy.quest_card(Economy.reward(m)), [["NEXT", func(): pass]], Ui.PLUM)
			await frames(3)
			if not Rect2(Vector2.ZERO, v.size).encloses(card.get_global_rect()):
				out.append([m, card.get_global_rect()])
			card.get_parent().free()
		check(out.is_empty(), "%s: every milestone's NEW QUEST card fits on the screen %s" % [shape, out])
		v.free()
	# every line that can pop up mid-screen wraps instead of running off the side
	for shape in [Vector2i(480, 270), Vector2i(844, 390), Vector2i(1024, 768)]:
		var v := SubViewport.new()
		v.size = Vector2i(Vector2(shape) / minf(shape.x / 960.0, shape.y / 540.0))
		add_child(v)
		var root := Control.new()
		root.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.add_child(root)
		var off := []
		var said := 0
		for id in Game.lines:
			for t in ([Game.lines[id]] if Game.lines[id] is String else Game.lines[id].filter(func(x): return x is String) if Game.lines[id] is Array else []):
				var l := Ui.toast(root, t)
				await frames(2)
				said += 1
				if not Rect2(Vector2.ZERO, v.size).encloses(Rect2(l.position, l.size)): off.append([id, l.position, l.size])
				l.queue_free()
		check(said > 10 and off.is_empty(), "%s: all %d lines that pop up stay on the screen %s" % [shape, said, off])
		v.free()
	# a fridge moment: the line under it all stays off the amount, and off the edge
	for shape in [Vector2i(480, 270), Vector2i(844, 390), Vector2i(1024, 768)]:
		var bad := []
		for what in [{"m": Tune.MILESTONES[-1]}] if shape.x > 480 else Tune.MILESTONES.map(func(m): return {"m": m}) + Family.events().filter(func(e): return e.get("photo", "") != "").map(func(e): return {"event": e.id, "caption": e.photo, "title": e.title}):
			var v := SubViewport.new()
			v.size = Vector2i(Vector2(shape) / minf(shape.x / 960.0, shape.y / 540.0))
			v.own_world_3d = true
			add_child(v)
			var moment: Node = load("res://scenes/milestone.gd").new()
			moment.main = main
			moment.data = what
			v.add_child(moment)
			await frames(3)
			var line: Label = moment.ui.get_children().filter(func(n): return n is Label)[0]
			var box: AABB = moment.banner.get_aabb()
			var amount := Rect2(moment.cam.unproject_position(moment.banner.global_transform * box.position), Vector2.ZERO)
			for k in 8: amount = amount.expand(moment.cam.unproject_position(moment.banner.global_transform * box.get_endpoint(k)))
			if line.get_rect().intersects(amount) or not Rect2(Vector2.ZERO, v.size).encloses(line.get_rect()): bad.append([what, line.get_rect(), amount])
			v.free()
		check(bad.is_empty(), "%s: every fridge moment's opening line is clear of the amount %s" % [shape, bad])
	await check_city()
	var kept := [Game.day, Game.cash, Game.fund, Game.pending_moments, Game.districts, Game.quests]
	var helping: Dictionary = Game.buffs.duplicate(true)
	Game.buffs = {"octavia": [197], "madison": [197], "bag": [197], "out": [197, 198]}
	var was_slot := Game.slot
	Game.slot = "evening"
	Game.pending_moments = []  # with no picture to save (headless) they stay in line, and home would go there first
	Game.day = 197
	Game.cash = 1234.0
	Game.fund = 31287.0
	for shape in [Vector2i(480, 270), Vector2i(1280, 720), Vector2i(844, 390), Vector2i(1024, 768)]:
		var h: Node = load("res://scenes/home.gd").new()
		var u := SubViewport.new()
		u.size = Vector2i(Vector2(shape) / minf(shape.x / 960.0, shape.y / 540.0))
		u.own_world_3d = true
		add_child(u)
		h.main = main
		h.data = {"quiet": true}
		u.add_child(h)
		await frames(3)
		var quit: Rect2 = h.ui.get_children().filter(func(n): return n is Button and n.text == "SAVE & QUIT")[0].get_global_rect()
		var on: Label = h.picker.on_lbl
		var said := Rect2(on.global_position, on.get_minimum_size())
		check(on.text.count("\n") >= 3 and not [h.phone_btn, h.top.get_parent(), h.quit_btn, h.picker.hearts].any(func(n): return n.visible and n.get_global_rect().intersects(said)), "%s: what's helping you today stays clear of PHONE, the top bar, the hearts and SAVE & QUIT %s %s" % [shape, said, h.phone_btn.get_global_rect()])
		check(h.get_node("DoorSign").text == "TOWN" and not h._hint_text().contains("fridge"), "%s: the door says TOWN, and no tip puts the jar on the fridge" % shape)
		check(not h.top.get_parent().get_global_rect().intersects(quit), "%s: at home the same bar stays clear of SAVE & QUIT %s %s" % [shape, h.top.get_parent().get_global_rect(), quit])
		u.free()
	Game.day = kept[0]
	Game.cash = kept[1]
	Game.fund = kept[2]
	Game.pending_moments = kept[3]
	Game.buffs = helping
	Game.slot = was_slot
	Game.districts = kept[4]
	Game.quests = kept[5]
	for m in [1000, 2500]:
		var seen := Ui.card(main.current.ui, "NEW QUEST", Economy.quest_card(Economy.reward(m)), [["NEXT", func(): pass]], Ui.PLUM)
		await frames(3)
		await shot("m4_new_quest_card_%d" % m)
		seen.get_parent().free()
	var r := await quest_evening(6, "the_league", "m4_league")
	check(r.fight and r.won and int(Game.quest_state.the_league.step) == 1, "The League: win the rank 10 tryout at The Pit")
	check(Game.slot == "night", "a quest spends the evening")
	r = await quest_evening(9, "coupon_wars", "m4_coupon")
	check(r.won and int(Game.quest_state.coupon_wars.step) == 1, "Coupon Wars: win aisle 4 at Price Pharaoh")
	Game.quest_state["daycare_waitlist"] = {"step": 2, "next_day": 0}
	r = await quest_evening(12, "daycare_waitlist", "m4_daycare")
	check(r.won and Game.perks.has("daycare"), "Daycare Waitlist: beat Ms. Prim, Octavia gets in")
	Game.cash += 60.0
	r = await quest_evening(13, "brittanys_big_idea", "m4_brittany", "IN FOR")
	check(int(Game.quest_state.get("brittanys_big_idea", {"step": 0}).step) == 1, "Brittany's Big Idea: the food truck scheme plays out (%s)" % ("brawl" if r.fight else "paid"))
	Game.quest_state["the_league"] = {"step": 3, "next_day": 0}
	r = await quest_evening(19, "the_league", "m4_title")
	check(r.won and Game.perks.has("champ_belt") and Game.flags.has("league_champ"), "Octavia's birthday: win the title fight, take the belt")
	await shot("m4_home_after_title")

## M5: the rest of the quests (a sample through every new place), the cook-off, endings, credits.
func seg_endgame() -> void:
	Game.new_game()
	Game.cash = 200.0
	Game.strength = 10
	Game.moves = ["counter", "haymaker", "sweep"]
	Game.districts = ["downtown", "eastside", "uptown", "oldtown", "strip"]
	Game.quests = ["no_sleep", "the_rival", "grandmas_recipe", "gentrified", "cutest_baby_pageant", "the_landlord",
		"the_inspector", "the_debt", "gig_night", "garage_sale_gauntlet"]
	Game.flags = ["grandmas_recipe"]
	Game.quest_state = {"no_sleep": {"step": 2, "next_day": 0}, "the_rival": {"step": 1, "next_day": 0},
		"gentrified": {"step": 2, "next_day": 0}, "the_landlord": {"step": 2, "next_day": 0},
		"cutest_baby_pageant": {"step": 1, "next_day": 0}, "the_inspector": {"step": 2, "next_day": 0},
		"the_debt": {"step": 2, "next_day": 0}, "gig_night": {"step": 2, "next_day": 0}}
	var r := await quest_evening(20, "no_sleep", "m5_nosleep")
	check(r.won and Game.flags.has("slept_through"), "No Sleep: beat the Sandman, Octavia sleeps through")
	r = await quest_evening(21, "cutest_baby_pageant", "m5_pageant")
	check(r.won and Game.flags.has("pageant_winner"), "Cutest Baby Pageant: win the finals")
	# The Rival's cook-off: a kitchen round judged by the neighborhood, then the brawl
	Game.debug_jump(30)
	Game.set_slot("evening")
	Game.event_day = 30
	main.goto("home", {"quiet": true})
	var home: Node = await wait_scene("Home")
	await walk_to(home, home.SPOTS.door.at)
	home.use()
	await wait_scene("City")
	await pick_quest("the_rival")
	for i in 3:
		await wait(.3)
		Ui.press(main, "NEXT")
	var kitchen: Node = await wait_scene("Kitchen", 10.0)
	check(kitchen.name == "Kitchen" and kitchen.data.get("mode", "") == "cookoff", "The Rival: the cook-off is a real kitchen round")
	await shot("m5_cookoff_intro")
	await press("START COOKING")
	await run_shift(kitchen)
	await wait(1.2)
	await shot("m5_cookoff_judges")
	await press("CONTINUE")
	r = await drive_until_home("m5_rival")
	check(r.won and Game.flags.has("won_cookoff"), "The Rival: win the cook-off, then the brawl (judged %s)" % Game.last_cook_grade)
	r = await quest_evening(33, "the_rival", "m5_rival_choice", "PARTNER UP")
	check(Game.flags.has("rival_partner"), "The Rival: partner with Vic")
	r = await quest_evening(36, "gentrified", "m5_gent")
	check(r.won, "Gentrified: Blaze Bellamy in the walk-in")
	r = await quest_evening(38, "gentrified", "m5_gent_choice", "KEEP THE BLOCK")
	check(Game.flags.has("kept_block"), "Gentrified: keep the block")
	r = await quest_evening(40, "the_landlord", "m5_landlord")
	check(r.won, "The Landlord: the roof")
	r = await quest_evening(42, "the_inspector", "m5_inspector")
	check(r.won and Game.flags.has("inspector_exposed"), "The Inspector: caught mid-inspection")
	r = await quest_evening(44, "the_debt", "m5_debt")
	check(r.won and Game.flags.has("debt_free"), "The Debt: Mr. Silk tears up the ledger")
	r = await quest_evening(46, "gig_night", "m5_gig")
	check(r.won and Game.flags.has("gig_legend"), "Gig Night: the big tipper")
	# the credits: Octavia's first day of college
	Game.fund = 12000.0
	Game.debug_jump(Cal.college_day())
	main.goto("home")
	var cr: Node = await wait_scene("Credits", 8.0)
	check(cr.name == "Credits", "day 211: Octavia's first day of college rolls the credits")
	await wait(1.0)
	await shot("m5_credits_college")
	await press("NEXT")
	await shot("m5_credits_jar")
	await press("NEXT")
	await shot("m5_credits_ending")
	check(Endings.pick(Game.flags).id == "ninth_round_ours", "keeping the block + partnering with Vic earns THE NINTH ROUND IS OURS")
	await press("NEXT")
	await wait(4.0)
	await shot("m5_credits_roll")
	await press("KEEP PLAYING")
	home = await wait_scene("Home")
	check(Game.credits_seen and Game.day == Cal.college_day(), "after the credits the calendar keeps going")
	await shot("m5_after_credits")

## M6: New Game+, settings, LITE mode.
func seg_replay() -> void:
	if not Game.can_new_game_plus():
		Game.moves = ["counter", "haymaker", "sweep"]
		Game.strength = 14
		Game.record_finish("just_dad")
	var saved_meta: Dictionary = Game.meta.duplicate(true)
	main.goto("title")
	await wait_scene("Title")
	await wait(.5)
	await shot("m6_title_ngplus")
	var has_ng := false
	for b in main.find_children("*", "Button", true, false):
		has_ng = has_ng or (b as Button).text == "NEW GAME+"
	check(has_ng, "title shows NEW GAME+ after the credits")
	await press("SETTINGS")
	await shot("m6_settings")
	var was := Look.lite  # the perf guard may already have turned it on under a slow test renderer
	await press_prefix("LITE")
	check(Look.lite != was and bool(Game.meta.lite) == Look.lite, "the LITE switch in settings flips LITE mode")
	if not Look.lite:
		await press_prefix("LITE")
	check(Look.lite, "LITE mode is on for the next fight")
	await press("DONE")
	var kept_moves := Array(Game.meta.get("ng_moves", []))
	await press("NEW GAME+")
	check(has_button("START OVER"), "NEW GAME+ asks before it wipes the calendar and the jar")
	await press("START OVER")
	await wait_scene("Home")
	check(Game.day == 1 and Game.ng_level >= 1 and Game.moves == kept_moves and Game.fund == Tune.START_FUND,
		"New Game+ starts day 1 with a fresh jar and the moves kept (%d moves, Strength %d)" % [Game.moves.size(), Game.strength])
	check(Game.fight_power() >= 1.0 + Tune.NG_PLUS_POWER, "New Game+ fights hit harder (power %.2f)" % Game.fight_power())
	await shot("m6_ngplus_home")
	main.run(main.fight_steps("bus_stop"))
	var r := await play_fight("m6_lite")
	check(r.foes == 3, "a LITE-mode fight plays (outlines on props, shadows and lamps off)")
	Game.meta = saved_meta
	Game.meta.lite = false
	Look.lite = false
	Game.save_meta()

## Closing the game between the bus and the kitchen: CONTINUE picks up what was still to come, and nothing twice.
func seg_resume() -> void:
	var reopen := func() -> void:
		load_from_disk()
		main.flow = []
		main.resume()
	Game.new_game()
	Game.set_slot("morning")
	main.leave_for_work(true)
	var cash: float = Game.cash
	reopen.call()
	check(main.current.name == "Training" and is_equal_approx(Game.cash, cash), "closed on the bus to the gym: CONTINUE opens Sonny's gym, and the fare isn't charged again (%s)" % main.current.name)
	main.current._finish()
	reopen.call()
	check(main.current.name == "Kitchen", "closed after the pads: straight to the kitchen, no second training (%s)" % main.current.name)
	Game.new_game()
	Game.day = 2  # the window seat fight is on the way to work
	Game.set_slot("morning")
	main.leave_for_work(false)
	reopen.call()
	check(main.current.name == "Story" and main.flow.map(func(x): return x.scene) == ["street", "kitchen"], "closed on the bus with a fight ahead: the fight is still there (%s, then %s)" % [main.current.name, main.flow])
	Game.fight_over(false, "bus_seat")
	reopen.call()
	check(main.current.name == "Kitchen", "a fight he's had isn't fought again (%s)" % main.current.name)
	Game.new_game()
	Game.set_slot("morning")
	main.leave_for_work(false)
	reopen.call()
	check(main.current.name == "Kitchen", "no gym picked: CONTINUE opens the kitchen (%s)" % main.current.name)
	await check_walk_to_work(false)
	await check_walk_to_work(true)
	for won in [true, false]:
		for where in ["the K.O. card", "the page after it"]:
			await check_quest_closed("brittanys_big_idea", won, where)
			await check_quest_closed("coupon_wars", won, where)
	for at in [["", 57.5, 0.0], ["", 0.0, 0.0], ["", .01, 0.0], ["", 57.5, 12.0], ["walk", 57.5, 0.0], ["walk", 0.0, 0.0], ["walk", .01, 0.0], ["walk", 57.5, 12.0]]:
		await check_lost_walk_home(at[0], at[1], at[2])
	for pass_holder in [false, true]:
		Game.new_game()
		Game.day = 2
		Game.cash = 1.0 if pass_holder else Tune.BUS_FARE + 1.0
		if pass_holder:
			Game.perks = ["bus_pass"]
		main.leave_for_work()
		var route := "bus pass" if pass_holder else "paid fare"
		check(showing("bus_ride") and is_equal_approx(Game.cash, 1.0), "%s: boards the bus and spends the correct fare" % route)
		await continue_from_disk()
		check(showing("bus_seat") and is_equal_approx(Game.cash, 1.0), "%s: CONTINUE keeps the bus fight and charges nothing again" % route)
		await press("FIGHT")
		check(main.current.name == "Street" and main.current.enc.set == "bus", "%s: the fight stays inside the bus" % route)

## Duff, Jan 1: a lost fight costs a quarter of the cash on him, or nothing while he owes on bills. The card says which, whether he's knocked out or The Intern is
## stopped, and closing the game on it charges nothing more.
func check_lost_walk_home(kind: String, had: float, owes: float) -> void:
	var tag := "lost %s with %s, owing %s" % [kind if kind != "" else "brawl", Economy.money(had), Economy.money(owes)]
	Game.new_game()
	Game.day = 7
	Game.cash = had
	Game.owed = owes
	Game.slot = "shift"
	Game.done_today = ["paid"]
	var enc: String = Game.day_plan().after_shift
	main.run(main.fight_steps(enc, false, kind))
	await press("FIGHT" if kind == "" else "GO")
	await wait_scene("Street")
	await press(main.current.enc.get("button", "PUT 'EM UP"))
	if kind == "":
		main.current.f.duff.hp = 0.0
	main.current.f.result = "lose"
	for i in 40:
		if has_button("CONTINUE"):
			break
		await wait(.1)
	var left := had - (Economy.round_money(had * Tune.LOSS_TAKES) if owes == 0 else 0.0)
	var want := "You had no cash to lose." if had == 0 else "There was only $0.01 on you, so they left it." if had == .01 else "They got $14.38 off you. You have $43.12 left." if owes == 0 else "You're $12 behind on bills, so they took nothing. You still have $57.50."
	check(_words().any(func(t): return want in t) and _words().has("LIGHTS OUT" if kind == "" else "THEY GOT THROUGH"), "%s: the card says \"%s\"" % [tag, want])
	if kind == "":
		check(_words().any(func(t): return Game.line("fight_lose_broke" if had < 1 else "fight_lose" if owes == 0 else "fight_lose_behind") in t), "%s: and the line that goes with it" % tag)
	await shot("lost_%s_%d_%d" % [kind if kind != "" else "brawl", int(had * 100), int(owes)])
	for again in 2:
		load_from_disk()
		main.flow = []
		main.resume()
		await wait(.2)
	check(is_equal_approx(Game.cash, left) and Game.owed == owes and main.current.name != "Street" and not main.flow.any(func(s): return s.scene == "street" and s.data.enc == enc), "%s: closed on the card and opened twice, %s and no rematch" % [tag, Economy.money(Game.cash)])

## Codex on #62: closing the game once a quest's fight is over, on its K.O. card or on a page after it, and opening it again. The
## result is there once: the step, what it paid and what the fight itself gave.
func check_quest_closed(qid: String, won: bool, where: String, at := 0, says := "") -> void:
	Game.new_game()
	Game.run_seed = 1
	Game.cash = 100.0
	Game.quests = [qid]
	Game.districts = ["downtown", "eastside"]
	var step: Dictionary = Quests.get_quest(qid).steps[at]
	Game.quest_state = {qid: {"step": at, "next_day": 0}}
	var from_choice := step.has("choice")
	Game.day = 6
	while from_choice and not Quests.outcome(step.choice.options[0], Game.run_seed * 31 + Game.day * 7 + hash(qid)).has("fight"):
		Game.day += 1
	Game.set_slot("night")  # what the city map does on the way out
	var before := {"fund": Game.fund, "strength": Game.strength, "fights": Game.fights_won + Game.fights_lost}
	main.goto("quest", {"id": qid})
	for i in 12:
		if main.current.name == "Street":
			break
		if not Ui.press(main, "NEXT") and from_choice:
			Ui.press(main, step.choice.options[0].label)
		await wait(.35)
	await press("PUT 'EM UP")
	main.current.f.result = "win" if won else "lose"
	for i in 40:
		if has_button("CONTINUE"):
			break
		await wait(.1)
	if not won:
		var had := 70.0 if from_choice else 100.0
		check(_words().any(func(t): return ("They got %s off you. You have %s left." % [Economy.money(had * Tune.LOSS_TAKES), Economy.money(had * (1.0 - Tune.LOSS_TAKES))]) in t), "%s, lost: the card says what it cost and what's left" % qid)
		await shot("lost_%s" % qid)
	if where != "the K.O. card":
		await press("CONTINUE")
		await wait_scene("Quest")
		check(has_button("NEXT") and (says == "" or _words().has(says)), "%s, %s: there's a page about it %s" % [qid, "won" if won else "lost", says])
	load_from_disk()
	var paid: Dictionary = {} if from_choice else step.get("win" if won else "lose", {}).get("reward", {})
	var want := at + int(won or from_choice)
	var state: Dictionary = Game.quest_state.get(qid, {"step": 0, "next_day": 0})
	check(int(state.step) == want and int(state.next_day) > Game.day and Game.fights_won + Game.fights_lost == before.fights + 1
		and is_equal_approx(Game.fund, before.fund + float(paid.get("fund", 0))) and Game.strength == before.strength + int(won) + int(paid.get("strength", 0))
		and is_equal_approx(Game.cash, (70.0 if from_choice else 100.0) * (1.0 if won else 1.0 - Tune.LOSS_TAKES)) and Game.slot == "night",
		"%s, %s, closed on %s: the result is saved, and only once (step %d, next day %d of %d, jar %.0f, Strength %d, $%.0f)" % [qid, "won" if won else "lost", where, state.step, state.next_day, Game.day, Game.fund, Game.strength, Game.cash])
	main.flow = []
	main.resume()
	await wait_scene("Home")

func _words() -> Array:
	return main.current.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text)

## Codex on #33 and #34: a side quest's choice, tapped on the real screen with $40 in hand. `want` is written out by hand, not read
## from the data: {cash, fund, family, bond, strength} as they should end up, and the one flag it sets.
func check_side_choice(qid: String, at: int, option: String, want: Dictionary, flag: String) -> void:
	Game.new_game()
	Game.cash = 40.0
	Game.fund = 50.0
	Game.day = 20
	Game.quests = [qid]
	Game.quest_state = {qid: {"step": at, "next_day": 0}}
	Game.set_slot("night")
	main.goto("quest", {"id": qid})
	await wait_scene("Quest")
	for i in 12:
		if has_button("HOME"):
			break
		if not Ui.press(main, "NEXT"):
			Ui.press(main, option)
		await wait(.35)
	check(has_button("HOME"), "%s, %s: it plays through to HEADING HOME" % [qid, option])
	load_from_disk()
	var got := {"cash": snappedf(Game.cash, .01), "fund": Game.fund, "family": Game.family, "bond": Game.bond, "strength": Game.strength}
	check(want.keys().all(func(k): return is_equal_approx(float(want[k]), float(got[k]))) and Game.flags == [flag] and int(Game.quest_state[qid].step) == at + 1 and int(Game.quest_state[qid].next_day) == 21,
		"%s, %s: ends with %s and only %s, got %s %s" % [qid, option, want, flag, got, Game.flags])
	main.flow = []

## The same for its fight, opened again after the K.O.: won pays once, lost costs a quarter of his cash, once, and it's on again tomorrow night.
func check_side_fight(qid: String, at: int, won: bool, want: Dictionary, flags: Array) -> void:
	Game.new_game()
	Game.cash = 40.0
	Game.fund = 50.0
	Game.day = 20
	Game.quests = [qid]
	Game.quest_state = {qid: {"step": at, "next_day": 0}}
	Game.set_slot("night")
	main.goto("quest", {"id": qid})
	await wait_scene("Quest")
	for i in 12:
		if main.current.name == "Street":
			break
		Ui.press(main, "NEXT")
		await wait(.35)
	await press("PUT 'EM UP")
	main.current.f.result = "win" if won else "lose"
	for i in 40:
		if has_button("CONTINUE"):
			break
		await wait(.1)
	for again in 2:
		load_from_disk()
	var got := {"cash": snappedf(Game.cash, .01), "fund": Game.fund, "family": Game.family, "bond": Game.bond, "strength": Game.strength}
	check(want.keys().all(func(k): return is_equal_approx(float(want[k]), float(got[k]))) and Game.flags == flags and int(Game.quest_state[qid].step) == at + int(won),
		"%s, %s: ends with %s and %s, got %s %s" % [qid, "won" if won else "lost", want, flags, got, Game.flags])
	if not won:
		var tonight: String = Quests.board(Game)[0].blocked
		Game.day += 1
		check(tonight == "back in 1 day" and Quests.board(Game)[0].blocked == "", "%s: lost tonight, open again tomorrow" % qid)
	main.flow = []

## What was on disk when it closed. The live game is emptied first, so a save that doesn't open can't pass for one that did.
func load_from_disk() -> void:
	var path: String = Game.save_path
	Game.save_path = "user://autoplay_blank.json"
	Game.new_game()
	Game.save_path = path
	check(Game.load_game(), "the save opens")

## Codex on #62: a save that can't be written. SAVE & QUIT stays home and says so, nothing he's done is lost, and trying again works.
func check_save_refused() -> void:
	Game.new_game()
	Game.save_game()
	main.goto("home")
	var home: Node = await wait_scene("Home")
	var part := ProjectSettings.globalize_path(Game.save_path + ".part")
	DirAccess.make_dir_absolute(part)
	Game.cash = 77.0
	home.save_and_quit()
	home.save_and_quit()  # a second tap on top of the first
	await wait(.4)
	var cards := main.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and l.text == "NOT SAVED").size()
	check(main.current == home and cards == 1 and has_button("TRY AGAIN") and is_equal_approx(Game.cash, 77.0), "SAVE & QUIT with nowhere to write: he stays home, told once, with his $77 (%d cards)" % cards)
	await shot("not_saved")
	await press("TRY AGAIN")
	await wait(.4)
	check(main.current == home and has_button("TRY AGAIN"), "still nowhere to write: still home")
	DirAccess.remove_absolute(part)
	await press("TRY AGAIN")
	await wait_scene("Title")
	load_from_disk()
	check(is_equal_approx(Game.cash, 77.0), "with room again, it saves and quits")

## Vig on #34: a browser too slow to keep the win inside the time he's given. No K.O. until it's in, unless he says go on, and
## then the screen keeps saying it isn't saved. `stand_in` answers for the browser.
func check_browser_slow() -> void:
	var gone := Node.new()
	check(await Kept.wait(gone) == Kept.LATE, "asked from a screen he has already left: no error, nothing held")
	gone.free()
	var kept_it := [false]
	Kept.web = true
	Kept.stand_in = func(): return kept_it[0]
	await a_street_fight()
	main.current.f.result = "win"
	while not has_button("GO ON ANYWAY"):
		await frames(1)
		if has_button("CONTINUE"):
			break
	check(has_button("GO ON ANYWAY") and not has_button("CONTINUE"), "the browser hasn't kept the win: he's told, and there's no K.O. card")
	await wait(.6)
	await shot("still_saving")
	await wait(3.0)
	check(not has_button("CONTINUE"), "and it waits as long as he does")
	kept_it[0] = true
	await wait(.8)
	check(has_button("CONTINUE") and not has_button("GO ON ANYWAY") and notes_up().is_empty() and RenderingServer.render_loop_enabled, "the moment it's kept: K.O., by itself, nothing left to warn about %s" % [notes_up()])
	kept_it[0] = false
	await press("CONTINUE")
	while not has_button("GO ON ANYWAY"):  # the page after it waits for its own save
		await frames(1)
	await press("GO ON ANYWAY")
	await wait(.5)
	check(notes_up() == [Kept.NOT_YET], "he went on without it: the screen says it isn't saved %s" % [notes_up()])
	main.goto("training")
	await wait_scene("Training")
	await wait(2.0)
	check(notes_up() == [Kept.NOT_YET], "and still says it on the next screen")
	await shot("not_saved_yet")
	# Codex on #62: that was his choice about that one save. Every save after it asks for itself
	Game.new_game()
	main.goto("home")
	var home: Node = await wait_scene("Home")
	home.save_and_quit()
	await wait(2.5)
	check(main.current == home and has_button("GO ON ANYWAY"), "storage still stuck, SAVE & QUIT: he's asked again and stays till he answers")
	await press("GO ON ANYWAY")
	await wait_scene("Title")
	await a_street_fight()
	main.current.f.result = "win"
	await wait(5.0)
	check(has_button("GO ON ANYWAY") and not has_button("CONTINUE"), "still stuck, another fight won: no K.O. on the strength of an old yes")
	kept_it[0] = true
	await wait(.8)
	check(has_button("CONTINUE"), "and it comes when the save's in")
	kept_it[0] = false
	await press("CONTINUE")
	while not has_button("GO ON ANYWAY"):
		await frames(1)
	await press("GO ON ANYWAY")
	await wait(.4)
	kept_it[0] = true
	await wait(.6)
	check(notes_up() == ["Saved."], "until it is %s" % [notes_up()])
	Kept.stand_in = Callable()
	Kept.web = OS.has_feature("web")

func notes_up() -> Array:
	return get_tree().get_nodes_in_group("kept").filter(func(l): return not l.is_queued_for_deletion()).map(func(l): return l.get_child(0).text)

## Not in the full run: tools/web_save_check.mjs plays this in a real browser and kills it on the K.O. card. WEB lines tell it when.
func seg_web_again() -> void:
	await a_street_fight()
	print("WEB FIGHT")
	await wait(1.0)
	main.current.f.result = "win"
	while not has_button("GO ON ANYWAY") and not has_button("CONTINUE"):
		await frames(1)
	if has_button("GO ON ANYWAY"):
		print("WEB HELD")
		await press("GO ON ANYWAY")
	while not has_button("CONTINUE"):
		await frames(1)
	print("WEB FIRST KO")
	await seg_web_kill(60000)

func seg_web_kill(patience := 15000) -> void:
	await a_street_fight()
	print("WEB FIGHT")
	await wait(1.0)
	main.current.f.result = "win"
	var held := 0
	while not has_button("CONTINUE"):
		if has_button("GO ON ANYWAY"):
			if held == 0:
				held = Time.get_ticks_msec()
				print("WEB HELD")
			elif Time.get_ticks_msec() - held > patience:  # the browser never answered, so he goes on without it
				Ui.press(main, "GO ON ANYWAY")
		await frames(1)
	print("WEB KO")
	print("WEB SAID " + "|".join(get_tree().get_nodes_in_group("kept").map(func(l): return l.get_child(0).text)))
	await wait(600.0)

## Into TRIPLE COUPON SATURDAY's first fight, on day 6.
func a_street_fight() -> void:
	Game.new_game()
	Game.run_seed = 1
	Game.cash = 100.0
	Game.quests = ["coupon_wars"]
	Game.districts = ["downtown", "eastside"]
	Game.day = 6
	Game.set_slot("night")
	main.goto("quest", {"id": "coupon_wars"})
	for i in 60:
		if main.current.name == "Street":
			break
		Ui.press(main, "NEXT")
		await wait(.35)
	await press("PUT 'EM UP")
	await wait(3.0)

## A cook-off lost on the cooking, killed on its first page (tools/web_save_check.mjs cook).
func seg_web_cook() -> void:
	Game.new_game()
	Game.quests = ["the_rival"]
	Game.districts = ["downtown", "eastside"]
	Game.quest_state = {"the_rival": {"step": 1, "next_day": 0}}
	Game.day = 6
	Game.set_slot("night")
	Game.last_cook_grade = "D"
	await wait(3.0)
	print("WEB FIGHT")
	await wait(1.0)
	print("LOG: Cook-off lost.")
	main.goto("quest", {"id": "the_rival", "phase": "after_cook"})
	while not has_button("NEXT"):
		await frames(1)
	print("WEB KO")
	await wait(600.0)

## Discard the live state and use the same title button that loads a save after reopening the game.
func continue_from_disk() -> void:
	Game.new_game()
	main.flow.clear()
	main.goto("title")
	await press("CONTINUE")

func check_walk_to_work(reload: bool) -> void:
	var route := "CONTINUE on foot" if reload else "uninterrupted on foot"
	Game.new_game()
	Game.day = 2
	Game.cash = 1.0
	Game.run_seed = 1
	main.goto("home", {"quiet": true})
	var home: Node = await wait_scene("Home")
	await walk_to(home, home.SPOTS.gym.at)
	check(home.near == "gym", "%s: Sonny's gym is offered at home" % route)
	await tap_at(centre(home.use_btn))
	await wait_scene("Story")
	check(showing("walk_to_work") and is_equal_approx(Game.cash, 1.0) and Game.owes_training(), "%s: walks out to train without paying fare" % route)
	if reload:
		await continue_from_disk()
	else:
		await press("NEXT")
	var words := " ".join(main.current.find_children("*", "Label", true, false).map(func(l): return l.text)).to_lower()
	check(showing("walk_to_work") and "sidewalk" in words and "window seat" not in words, "%s: the fight intro stays on the sidewalk (%s)" % [route, words])
	await press("FIGHT")
	var street: Node = await wait_scene("Street")
	if street.name != "Street":
		check(false, "%s: opens the fight" % route)
		return
	var original := Encounters.get_fight("bus_seat")
	check(street.data.enc == "bus_seat" and street.enc.foes == original.foes and street.enc.weapons == original.weapons, "%s: same encounter, foes and weapon" % route)
	check(street.enc.set == "street_day" and not street.get_node("Place").get_meta("marks").has("window_seat"), "%s: the fight is on the daytime street instead of inside the bus" % route)
	var result := await play_fight_here("d2_walk")
	check(result.won and main.current.name == "Training" and Game.owes_training() and is_equal_approx(Game.cash, 1.0), "%s: the fight leads to the pending training and cash stays at $1" % route)
	await continue_from_disk()
	check(main.current.name == "Training" and Game.done_today.count("fight:bus_seat") == 1 and Game.fights_won == 1 and is_equal_approx(Game.cash, 1.0), "%s: the completed fight is counted once and CONTINUE opens training" % route)
	if main.current.name == "Training":
		main.current._finish()
	await continue_from_disk()
	check(main.current.name == "Kitchen" and not Game.owes_training() and is_equal_approx(Game.cash, 1.0), "%s: once trained, CONTINUE opens the kitchen with no fare charged" % route)

func seg_day() -> void:
	await wait(1.0)
	await shot("title")
	await start_over()
	await wait(1.0)
	var home: Node = main.current
	check(home.name == "Home" and Game.slot == "morning" and Game.day == 1, "new game opens the apartment on day 1 morning")
	await shot("d1_morning")
	var oc: Node = home.find_child("Octavia", true, false)
	var oc_model := oc != null and oc.find_children("*", "MeshInstance3D", true, false).any(
		func(m): return m.owner != null and "octavia_baby" in m.owner.scene_file_path)
	check(oc_model, "Octavia's baby model lies in the crib on day 1 (Duff, Dec 20)")
	var crib_top := Nursery.CRIB_MATTRESS_Y + Nursery.CRIB_MATTRESS.y / 2
	check(oc != null and oc.get_parent().name == "Crib" and is_equal_approx(oc.position.y, crib_top),
		"day 1: her crib is her parent and she lies on its mattress top (tests: containment, contact, face up)")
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
	# Real touch from ONE screen point, the black gym bag, which sits inside the stick's zone:
	# a drag from it steers Duff (no use), a tap on it leaves for Sonny's gym exactly once.
	# (Bug report Dec 19: the tap did nothing. Codex review of PR #41: a drag from it must not use.)
	for _f in 3:  # let the stick drag above finish its release
		await get_tree().process_frame
	var phone_size := get_window().size
	get_window().size = Vector2i(960, 540)  # the 16:9 canvas from the review, where the bag is inside the stick zone
	home.pos = Vector2(-3.4, 0.2)  # the exact morning spawn point
	await wait(2.0)  # camera settles; past the morning toast, like the testers
	var bag_at: Vector2 = home.cam.unproject_position(Vector3(home.SPOTS.gym.look.x, .2, home.SPOTS.gym.look.y))
	var zone := Rect2(s.global_position, s.size).grow(40)
	check(zone.has_point(bag_at) and home.spot_at(bag_at) == "gym",
		"the gym bag on screen (%.0f,%.0f) is inside the stick zone %s" % [bag_at.x, bag_at.y, zone])
	var start_pos: Vector2 = home.pos
	touch(bag_at, true, 0)
	for i in range(1, 25):
		drag(bag_at + Vector2(80, -60) * minf(1.0, i / 20.0), 0)
		await get_tree().process_frame
	touch(bag_at + Vector2(80, -60), false, 0)
	await wait(2.0)  # long enough for any delayed walk-and-use to show up
	var sonny := func() -> int: return Game.play_log.filter(func(l): return "Leaves early to train with Sonny." in l).size()
	var still_home: bool = is_instance_valid(home) and main.current == home
	var moved: float = home.pos.distance_to(start_pos) if still_home else -1.0
	check(still_home and moved > .3 and Game.slot == "morning" and not Game.activity_done
		and home.tap_target == "" and sonny.call() == 0,
		"a drag that starts on the gym bag steers Duff (%.2f m) and uses nothing (slot %s, Sonny %d)" % [moved, Game.slot, sonny.call()])
	if not still_home:
		get_window().size = phone_size
		return
	home.pos = start_pos
	await wait(2.0)
	var again: Vector2 = home.cam.unproject_position(Vector3(home.SPOTS.gym.look.x, .2, home.SPOTS.gym.look.y))
	check(again.distance_to(bag_at) < 4.0, "back at the start, the gym bag is at the same screen point (%.1f px off)" % again.distance_to(bag_at))
	# Codex re-review of #41: a second finger steers while a press is pending; a tap needs a clean lift
	# near the press. Same cases for the bag (stick zone) and a thing outside the stick zone.
	var room_at := Vector2(-1, -1)
	var room_id := ""
	for id in home.SPOTS:
		if id == "gym" or room_id != "":
			continue
		for h in [.9, .2, 1.6]:
			var q: Vector3 = Vector3(home.SPOTS[id].look.x, h, home.SPOTS[id].look.y)
			var pt: Vector2 = home.cam.unproject_position(q)
			if room_id == "" and not zone.has_point(pt) and home.spot_at(pt) == id and Rect2(Vector2(80, 60), home.ui.size - Vector2(160, 120)).has_point(pt):
				room_id = id
				room_at = pt
	check(room_id != "", "a usable thing outside the stick zone to tap (%s at %s)" % [room_id, room_at])
	var cases := [[bag_at, "the gym bag (in the stick zone)"], [room_at, "the %s (outside the stick zone)" % room_id]]
	for cs in cases:
		var at: Vector2 = cs[0]
		var nm: String = cs[1]
		for steer_first in [true, false]:
			if not await hold_and_steer(home, at, start_pos, steer_first, nm):
				get_window().size = phone_size
				return
		touch(at, true, 0)
		await frames(2)
		touch(at + Vector2(80, 0), false, 0)  # lifts far away, with no drag in between
		if not await no_use(home, start_pos, "%s: down, then up 80 px away with no drag, is not a tap" % nm):
			get_window().size = phone_size
			return
		touch(at, true, 0)
		for off in [Vector2(10, 0), Vector2(25, 0), Vector2(40, 0), Vector2(20, 0), Vector2.ZERO]:
			drag(at + off, 0)
			await frames(2)
		touch(at, false, 0)  # back where it started, but it crossed the threshold on the way
		if not await no_use(home, start_pos, "%s: a drag out 40 px and back is not a tap" % nm):
			get_window().size = phone_size
			return
		touch(at, true, 0)
		await frames(2)
		touch(at, false, 0, true)
		if not await no_use(home, start_pos, "%s: a canceled touch is not a tap" % nm):
			get_window().size = phone_size
			return
	touch(bag_at, true, 0)
	touch(bag_at, false, 0)
	var waited := 0.0
	while Game.slot == "morning" and waited < 6.0:
		await wait(.1)
		waited += .1
	await wait(1.0)
	await shot("d1_bus_to_gym")
	get_window().size = phone_size
	check(Game.slot == "shift" and not Game.activity_done and sonny.call() == 1,
		"a tap on that same point walks Duff over and leaves for Sonny's gym exactly once (%.1fs, %d)" % [waited, sonny.call()])
	await press("NEXT")
	var tr: Node = await wait_scene("Training")
	check(tr.name == "Training", "Sonny's training opens at The Ninth Round")
	await shot("d1_training_intro")
	await press("GLOVES ON")
	var shot_mid := false
	while not tr.finished:
		var call: String = tr.dr.current()
		if call != "" and tr.dr.t > .25:
			if not shot_mid:
				shot_mid = true
				await shot("d1_training")
			tr.press(call)
		await get_tree().process_frame
	await wait(.6)
	await shot("d1_training_done")
	check(Game.moves.has("counter") and Game.strength == 1, "passing the drill teaches the COUNTER PUNCH (+1 Strength)")
	await press("TO THE KITCHEN")
	await play_kitchen("d1")
	var cash_after_shift := Game.cash
	check(Game.last_grade != "" and cash_after_shift > Tune.START_CASH, "grade sets tips and pay lands in cash (%s)" % Economy.money(cash_after_shift))
	var st: Dictionary = await play_fight("d1_busstop")
	check(st.shots.has("grab"), "Duff grabs the trash can lid")
	check(st.shots.has("finisher"), "the heat meter fills and a finisher lands")
	home = await wait_scene("Home")
	check(home.name == "Home" and Game.slot == "evening", "home for the evening")
	await shot("d1_evening")
	await walk_to(home, home.SPOTS.jar.at, 10.0)
	check(home.near == "jar", "the jar on the counter is in reach")
	home.use()
	await wait(.5)
	await shot("d1_jar")
	var fund_before := Game.fund
	await press("SPARE")
	await wait(1.0)
	check(Game.fund >= 100 and fund_before < 100, "depositing tonight's spare money crosses $100 (%s)" % Economy.money(Game.fund))
	var ms: Node = main.current
	check(ms.name == "Milestone", "the $100 milestone moment plays")
	check(ms.party.doing == "count", "and they count it twice")
	await wait(1.5)
	check(not has_button("NEXT"), "the celebration's there to see before any card covers it")
	await shot("d1_milestone")
	for i in 120:
		if has_button("NEXT"): break
		await wait(.1)
	await shot("d1_fridge_photo_card")
	check(Game.photos.has("100") and FileAccess.file_exists(Game.photos["100"]), "the milestone photo was saved for the fridge")
	check(Game.perks.has("bus_pass") and Game.quests.has("brittanys_big_idea"), "perk + story unlock applied")
	await press("NEXT")
	await shot("d1_perk")
	await press("NEXT")
	await shot("d1_quest_unlock")
	var card_text := ""
	for l in main.current.find_children("*", "Label", true, false):
		card_text += (l as Label).text + "\n"
	check(card_text.contains("BRITTANY'S BIG IDEA") or card_text.contains("Brittany's Big Idea"), "the NEW QUEST card names Brittany's Big Idea")
	check(card_text.findn("later update") == -1 and card_text.contains("GO OUT") and card_text.contains("DOWNTOWN"),
		"the NEW QUEST card sends you downtown through GO OUT, no 'later update'")
	await press("NEXT")
	home = await wait_scene("Home")
	check(home.find_child("Photo100", true, false) != null, "the photo hangs on the fridge")
	await walk_to(home, home.SPOTS.couch.at, 10.0)
	home.use()
	await wait(3.2)
	check(Game.slot == "night" and Game.bond == 1, "the evening activity moves the day to night")
	await shot("d1_night")
	await walk_to(home, home.SPOTS.bed.at, 10.0)
	home.use()
	await wait(.8)
	await shot("d1_bills")
	check(Game.day == 2 and Game.slot == "morning", "sleeping pays the bills and starts day 2")
	await press("NEXT")
	await press("WAKE UP")
	# ---------------- day 2: three fights from three parts of life
	home = await wait_scene("Home")
	await shot("d2_morning")
	# Real touch: tap the red punching bag in the room -> Duff walks over and shadow boxes.
	await wait(2.0)
	var strength_before := Game.strength
	var red_at: Vector2 = home.cam.unproject_position(Vector3(home.SPOTS.bag.look.x, 1.55, home.SPOTS.bag.look.y))
	touch(red_at, true, 0)
	touch(red_at, false, 0)
	await wait(5.0)
	check(Game.activity_done and Game.strength == strength_before + 1, "a real tap on the red punching bag walks Duff over and he shadow boxes")
	await walk_to(home, home.SPOTS.door.at)
	check(home.near == "door", "the door offers GO TO WORK")
	# Real touch: tap the USE button with a second finger (index 1).
	touch(centre(home.use_btn), true, 1)
	touch(centre(home.use_btn), false, 1)
	await wait(.8)
	check(Game.slot == "shift", "a real tap on USE leaves for work")
	await press("NEXT")
	await play_fight("d2_busseat")
	await play_kitchen("d2")
	var dd: Dictionary = await play_fight("d2_dinedash")
	check(dd.foes == 3, "day 2's dine-and-dash crew is three strong (#70)")
	var pp: Dictionary = await play_fight("d2_porch")
	check(pp.ally_used, "Madison tags in at the doorstep")
	check(Game.strength >= 4, "every win makes Duff stronger (Strength %d)" % Game.strength)
	home = await wait_scene("Home")
	check(Game.slot == "evening" and Game.day == 2, "day 2 evening at home after three fights")
	await walk_to(home, home.SPOTS.crib.at, 10.0)
	home.use()
	await wait(3.2)
	await walk_to(home, home.SPOTS.bed.at, 10.0)
	home.use()
	await wait(.8)
	await press("NEXT")
	await press("WAKE UP")
	await wait_scene("Home")
	await shot("d3_morning")
	var snapshot := Game.to_dict()
	Game.day = 99
	check(Game.load_game() and Game.day == 3 and is_equal_approx(Game.fund, snapshot.fund) and Game.milestones == [100]
		and Game.moves == snapshot.moves, "the save reloads day 3 with the fund, milestone and moves")


## Real-life quest: Falcor's Fleas, through the real screens (door, map, cards, fight).
func seg_falcors_fleas() -> void:
	Game.new_game()
	Game.cash = 200.0
	Game.strength = 5
	Game.moves = ["counter", "haymaker", "sweep"]

	Game.debug_jump(3)
	Game.refresh_unlocks()
	check(Game.quests.has("falcors_fleas"), "Falcor's Fleas is open")
	var r := await quest_evening(3, "falcors_fleas", "falcors_fleas_1", "THE GOOD DROPS")
	check(int(Game.quest_state.get("falcors_fleas", {"step": 0}).step) == 1, "Falcor's Fleas: step 1 plays out")
	r = await quest_evening(4, "falcors_fleas", "falcors_fleas_2", "")
	check(Quests.done(Game, "falcors_fleas") and Game.flags.has("falcor_safe"), "Falcor's Fleas: complete (falcor_safe)")
	await shot("falcors_fleas_home_after")
	Game.new_game()
	Game.cash = 18.0
	Game.quests = ["falcors_fleas"]
	main.goto("quest", {"id": "falcors_fleas"})
	for i in 2:
		await press("NEXT")
	await wait(.3)
	var offered: Array = main.current.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree()).map(func(b): return [b.text, b.disabled])
	check(offered == [["THE GOOD DROPS ($18.49)", true], ["BATH AND THE FLEA COMB", false]], "with $18 the drops are out of reach and the bath isn't %s" % [offered])
	for won in [true, false]:
		for where in ["the K.O. card", "the page after it"]:
			await check_quest_closed("falcors_fleas", won, where, 1, "SAFE" if won else "NOT YET")
	await check_side_choice("falcors_fleas", 0, "THE GOOD DROPS ($18.49)", {"cash": 21.51, "fund": 50, "family": 1, "bond": 0, "strength": 0}, "falcor_drops")
	await check_side_choice("falcors_fleas", 0, "BATH AND THE FLEA COMB", {"cash": 40, "fund": 50, "family": 0, "bond": 1, "strength": 0}, "falcor_comb")
	await check_side_fight("falcors_fleas", 1, true, {"cash": 40, "fund": 50, "family": 1, "bond": 0, "strength": 2}, ["falcor_safe"])
	await check_side_fight("falcors_fleas", 1, false, {"cash": 30, "fund": 50, "family": 0, "bond": 0, "strength": 0}, [])


## The $10,000 fridge moment (Duff, Dec 18): it plays like the others and hangs its photo.
func seg_big_jar() -> void:
	Game.new_game()
	Game.cash = 200.0
	Game.fund = 9990.0
	Game.milestones = [100, 500, 1000, 2500, 5000]
	Game.debug_jump(40)
	Game.set_slot("evening")
	Game.event_day = 40
	main.goto("home", {"quiet": true})
	var home: Node = await wait_scene("Home")
	await walk_to(home, home.SPOTS.jar.at, 10.0)
	home.use()
	await wait(.5)
	await press("+$25")
	var ms: Node = await wait_scene("Milestone")
	check(ms.name == "Milestone" and Game.milestones.has(10000), "the jar crossing $10,000 plays its fridge moment")
	await wait(5.0)
	await shot("big_jar_10000")
	for j in 4:
		if not Ui.press(main, "NEXT"):
			break
		await wait(.4)
	await wait_scene("Home")
	check(Game.photos.has("10000"), "the $10,000 photo hangs on the fridge")

## Real-life quest: Bus Pass Math, through the real screens (door, map, cards, fight).
func seg_bus_pass_math() -> void:
	Game.new_game()
	Game.cash = 200.0
	Game.strength = 5
	Game.moves = ["counter", "haymaker", "sweep"]
	Game.perks.append("bus_pass")
	Game.debug_jump(6)
	Game.refresh_unlocks()
	check(Game.quests.has("bus_pass_math"), "Bus Pass Math is open")
	var r := await quest_evening(6, "bus_pass_math", "bus_pass_math_1", "")
	check(int(Game.quest_state.get("bus_pass_math", {"step": 0}).step) == 1, "Bus Pass Math: step 1 plays out")
	r = await quest_evening(7, "bus_pass_math", "bus_pass_math_2", "IT GOES")
	check(Quests.done(Game, "bus_pass_math") and Game.flags.has("bus_money_jar"), "Bus Pass Math: complete (bus_money_jar)")
	await shot("bus_pass_math_home_after")
	for won in [true, false]:
		for where in ["the K.O. card", "the page after it"]:
			await check_quest_closed("bus_pass_math", won, where, 0, "GREEN LIGHT" if won else "NOT YET")
	await check_side_fight("bus_pass_math", 0, true, {"cash": 40, "fund": 50, "family": 0, "bond": 0, "strength": 2}, [])
	await check_side_fight("bus_pass_math", 0, false, {"cash": 30, "fund": 50, "family": 0, "bond": 0, "strength": 0}, [])
	await check_side_choice("bus_pass_math", 1, "IT GOES IN THE JAR", {"cash": 40, "fund": 55, "family": 0, "bond": 0, "strength": 0}, "bus_money_jar")
	await check_side_choice("bus_pass_math", 1, "A NIGHT OUT, JUST US", {"cash": 40, "fund": 50, "family": 0, "bond": 2, "strength": 0}, "bus_money_date")



## The pause button: there while something runs, clear of everything else, and the thing really stands still behind it.
## The League: Brittany's in his corner in every fight at The Pit, outside the rope, and nowhere else.
func seg_corner() -> void:
	for enc in Encounters.LIST:
		var here: bool = Encounters.LIST[enc].set == "pit"
		if not here and enc not in ["bus_stop", "dine_dash"]:
			continue
		Game.new_game()
		main.goto("street", {"enc": enc})
		var st: Node = await wait_scene("Street")
		await wait(.4)
		check((st.corner != null) == here, "%s: %s" % [enc, "Brittany's in his corner" if here else "no Brittany"])
		if not here:
			continue
		check(st.corner.global_position.z < Tune.ARENA.position.y - .3 and st.f.ally.is_empty() and not st.with_madison, "%s: she's outside the rope and not in the fight" % enc)
		await press("PUT 'EM UP")
		await wait(.5)
		await shot("corner_" + enc)
		st._on_event("hit:0:5")
		check(st.corner.her.current == "idle", "%s: a jab doesn't get a rise out of her" % enc)
		st._on_event("hit:0:22")
		check(st.corner.her.current == "jab", "%s: she throws a big one with him" % enc)
		st.set_process(false)  # nothing else happens while she does
		st.corner.react("ko:0")
		var up := 0.0
		var sk: Skeleton3D = st.corner.her.skeleton
		var at := {}  # read as the skeleton finishes: a modifier's arms are only there until the frame is drawn
		sk.skeleton_updated.connect(func(): for b in ["LeftHand", "RightHand", "Head"]: at[b] = sk.get_bone_global_pose(sk.find_bone(b)).origin.y)
		for i in 60:
			up = maxf(up, st.corner.her.position.y)
			if up > .2 and st.corner.cheering(): break
			await get_tree().process_frame
		check(up > .2 and minf(at.LeftHand, at.RightHand) > at.Head, "%s: and lets it out when a man goes down: jumping, both hands over her head (%.2f)" % [enc, up])
		await shot("corner_%s_ko" % enc)
		for i in 80:
			if st.corner._busy <= 0 or not st.corner._jump.is_running(): break
			await wait(.1)
		check(not st.corner.cheering() and is_zero_approx(st.corner.her.position.y), "%s: then she settles, feet on the floor" % enc)

## RED RIGHT HAND in a real fight, once with men left standing and once as the last punch of the night.
func red_hand_fight(last: bool) -> Node:
	Game.new_game()
	main.goto("street", {"enc": "dine_dash"})
	var st: Node = await wait_scene("Street")
	st.bot_driven = true
	await press("PUT 'EM UP")
	await wait(.3)
	st.f.duff.pos = Vector2(-1.1, .8)
	for i in st.f.foes.size():
		st.f.foes[i].pos = Vector2(.2, .8) if i == 0 else Vector2(3.6 + i, -1.6)
		st.f.foes[i].state = "held" if i == 0 or not last else "ko"
		st.f.foes[i].t = 60.0
		if i > 0 and last: st.f.foes[i].hp = 0.0
	st.f.foes[0].hp = 30.0 if last else 200.0
	st.f.duff.state = "idle"
	st.f.duff.face = Vector2(1, 0)
	st.f.duff.heat = 100.0
	await frames(2)
	return st

## Dodge a swing on the real buttons, then COUNTER: he comes back in and it lands, whichever way he rolled.
func seg_counter() -> void:
	for way in [Vector2.ZERO, Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0)]:
		Game.new_game()
		Game.debug_jump(12)
		Game.moves = ["counter"]
		main.goto("street", {"enc": "bus_stop"})
		var st: Node = await wait_scene("Street")
		await press("PUT 'EM UP")
		var fo: Dictionary = st.f.foes[0]
		for other in st.f.foes:
			other.cool = 99.0
		st.f.duff.pos = Vector2(0, 0)
		st.f.duff.face = Vector2(1, 0)
		fo.merge({"pos": Vector2(1.05, 0), "state": "windup", "t": 2.0, "wind": Tune.FOE_WINDUP, "fakes": false, "again": false}, true)
		var had: float = fo.hp
		var mine: float = st.f.duff.hp
		st.bot_driven = true
		st.bot_move = way
		touch(centre(st.btn.dodge), true)
		await frames(2)
		touch(centre(st.btn.dodge), false)
		check(st.f.duff.state == "dodge", "%s: DODGE rolls him" % way)
		fo.t = .05  # and the swing he's rolling away from arrives
		st.bot_move = Vector2.ZERO
		for i in 200:
			if st.f.light_name() == "COUNTER" and not st.f.busy(): break
			await get_tree().process_frame
		var gap: float = st.f.duff.pos.distance_to(fo.pos)
		check(st.btn.light.enabled and st.f.light_name() == "COUNTER", "%s: he rolled, and LIGHT says COUNTER" % way)
		if way == Vector2.ZERO: await shot("counter_1_after_the_roll")
		touch(centre(st.btn.light), true)
		await frames(2)
		touch(centre(st.btn.light), false)
		for i in 200:
			if st.f.duff.state != "light" or st.f.duff.hit_done: break
			await get_tree().process_frame
		await frames(1)
		check(fo.hp < had and st.f.duff.hp == mine, "%s: from %.1f m away the counter lands" % [way, gap])
		check(not st.stepping_in and st.duff.current == "hook", "%s: and he's thrown the punch, not slid there with his fist up (%s)" % [way, st.duff.current])
		if way == Vector2.ZERO: await shot("counter_2_landed")

func seg_red_hand() -> void:
	for last in [false, true]:
		var st: Node = await red_hand_fight(last)
		var hp: float = st.f.duff.hp
		st.press("finisher")
		check(is_instance_valid(st.red_hand) and st.red_hand.fire != null, "full HEAT and bare hands: his fist takes fire")
		var saw := {"low": false, "streak": false, "burst": false}
		var off := 9.0
		var stand: float = st.duff.skeleton.get_bone_global_rest(0).origin.y
		for i in 600:
			if not is_instance_valid(st.red_hand): break
			saw.low = saw.low or st.duff.skeleton.get_bone_global_pose(0).origin.y < stand * .85
			saw.streak = saw.streak or st.red_hand.trail.size() > 1
			if is_instance_valid(st.red_hand.burst) and not saw.burst:
				saw.burst = true
				off = Vector2(st.red_hand.burst.global_position.x - st.red_hand.fist().x, st.red_hand.burst.global_position.y - st.red_hand.fist().y).length()
			await frames(1)
		check(not is_instance_valid(st.red_hand) and saw.values().all(func(v): return v), "he drops, comes in on a streak, it bursts, and the fire's out %s" % saw)
		check(off < .45, "the burst is on his fist, however slow the frames (%.2f m)" % off)
		check(st.f.duff.hp == hp, "nobody touches him in it")
		if last:
			check(st.over and st.f.result == "win", "as the last punch it still plays to the end")
			for i in 100:
				if has_button("CONTINUE"): break
				await wait(.1)
			check(has_button("CONTINUE"), "then the K.O. card")
			await shot("red_hand_ko")
	for last in [false, true]:  # Codex on #66: frames so slow that one of them jumps from the dash clean past the stop
		var st: Node = await red_hand_fight(last)
		st.set_process(false)
		st.press("finisher")
		while Tune.FINISH_TIME - st.f.duff.t < RedRightHand.HIT - .02:
			st._process(minf(.05, RedRightHand.HIT - .01 - (Tune.FINISH_TIME - st.f.duff.t)))
		st.hitstop = 0.0
		st._process(.3)
		var hand: RedRightHand = st.red_hand
		check(is_instance_valid(hand) and hand.at == RedRightHand.HIT and is_instance_valid(hand.burst), "one .3 s frame over the hit: he's drawn at contact, not on his way out")
		if is_instance_valid(hand) and is_instance_valid(hand.burst):
			var gap: Vector3 = hand.burst.global_position - hand.fist()
			check(absf(gap.length() - .3) < .001, "the burst is on that very fist, just in front of it (%.3f m)" % gap.length())
			check(absf(Vector2(st.duff.position.x, st.duff.position.z).distance_to(st.f.duff.pos + st.f.duff.face * RedRightHand.travel(RedRightHand.HIT, hand.far))) < .001, "and he's drawn at the end of the dash")
		if last:
			await wait(2.6)  # past the card's own timer, with the move still not over
			check(st.over and is_instance_valid(st.red_hand) and not has_button("CONTINUE"), "no K.O. card while he's still throwing it")
			st.set_process(true)
			while not has_button("CONTINUE"):
				await frames(1)
			check(st.red_hand == null, "the card comes after the punch is done")

func seg_pause() -> void:
	var menu: PauseMenu = main.pause_menu
	Game.new_game()
	Game.cash = 40.0
	Game.debug_jump(3)
	main.goto("home")
	var home: Node = await wait_scene("Home")
	check(not menu.btn.visible, "no pause button at home: SAVE & QUIT is right there")
	Game.set_slot("shift")
	Game.cash = 40.0  # the morning's own twist may have paid him: SONNY'S IN A GOOD MOOD is $15
	Game.save_game()
	main.goto("kitchen")
	var kitchen: Node = await wait_scene("Kitchen")
	check(not menu.btn.visible, "no pause button before the shift starts")
	await press("START SHIFT")
	await wait(1.0)
	var at := menu.btn.get_global_rect()
	check(menu.btn.visible and Rect2(Vector2.ZERO, kitchen.ui.size).encloses(at) and _in_the_way(at, [kitchen.clock, kitchen.score_lbl, kitchen.rail, kitchen.stick, kitchen.use_btn]).is_empty(), "the shift's pause button is clear of its clock, tickets and thumbs %s" % at)
	await shot("pause_button_shift")
	if DisplayServer.get_name() != "headless":  # its two bars were painted under its own circle once: a blank white dot
		var seen := get_viewport().get_texture().get_image()
		var bar := Vector2i(win(at.get_center() + Vector2(-6.5, 0)))
		var gap := Vector2i(win(at.get_center()))
		check(seen.get_pixelv(bar).get_luminance() < .3 and seen.get_pixelv(gap).get_luminance() > .7, "it has its two bars on it (%.2f, %.2f between)" % [seen.get_pixelv(bar).get_luminance(), seen.get_pixelv(gap).get_luminance()])
	touch(Vector2(150, kitchen.ui.size.y - 150), true, 0)  # one thumb on the stick, the other taps pause
	drag(Vector2(230, kitchen.ui.size.y - 150))
	await wait(.3)
	check(kitchen.stick._touch == 0 and kitchen.stick.value.x > .5, "the first thumb is steering before the second finger comes down")
	touch(at.get_center(), true, 1)
	touch(at.get_center(), false, 1)
	await wait(.3)
	var clock: float = kitchen.k.time
	var stood: Vector3 = kitchen.duff.position
	touch(Vector2(230, kitchen.ui.size.y - 150), false, 0)
	await wait(1.0)
	check(menu.open and has_button("RESUME") and is_equal_approx(kitchen.k.time, clock) and kitchen.duff.position == stood, "a second finger pauses it: the clock and Duff stand still")
	await shot("pause_menu_shift")
	var sound := bool(Game.meta.sfx)
	await press("SOUND: ON" if sound else "SOUND: OFF")
	check(bool(Game.meta.sfx) != sound and menu.open and has_button("RESUME"), "sound can be switched from here, and the menu stays up")
	await press("SOUND: OFF" if sound else "SOUND: ON")
	var tune := Game._music_name
	var music := bool(Game.meta.music)
	await press("MUSIC: ON" if music else "MUSIC: OFF")
	await press("MUSIC: OFF" if music else "MUSIC: ON")
	check(bool(Game.meta.music) == music and Game._music_name == tune, "music off and on again plays the shift's own song (%s)" % tune)
	await press("RESUME")
	await wait(.6)
	check(not menu.open and kitchen.k.time > clock and kitchen.stick._touch < 0 and menu.btn.visible, "RESUME carries on, and the thumb that lifted meanwhile isn't still steering")
	menu.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(.3)
	check(menu.open, "a phone's back button pauses the shift")
	menu.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(.3)
	check(not menu.open and not has_button("RESUME") and not get_tree().paused, "and a second one carries on")
	await check_both_holds(menu, kitchen)
	await tap_at(menu.btn.get_global_rect().get_center())
	await wait(.2)
	await press("QUIT")
	await wait_scene("Title")
	check(not get_tree().paused and not menu.btn.visible, "QUIT goes to the title, and the title isn't frozen")
	await press("CONTINUE")
	await wait(1.2)
	check(Game.day == 3 and Game.slot == "shift" and is_equal_approx(Game.cash, 40.0), "CONTINUE is back before that shift (day %d %s, $%.2f)" % [Game.day, Game.slot, Game.cash])
	for enc in ["dine_dash", "coupon_lot"]:
		Game.bond = 10  # Madison tags in: her button is up too
		main.goto("street", {"enc": enc})
		var street: Node = await wait_scene("Street")
		check(not menu.btn.visible, "%s: no pause button before the bell" % enc)
		await press("PUT 'EM UP")
		await wait(.8)
		at = menu.btn.get_global_rect()
		check(menu.btn.visible and _in_the_way(at, street.btn.values() + [street.stick]).is_empty() and not at.intersects(FightWords.room(street.ui.size.x)) and not at.intersects(FightWords.DUFFS_BARS), "%s: the pause button is clear of the words and every thumb button" % enc)
		if enc == "dine_dash":
			await shot("pause_button_fight")
		await tap_at(at.get_center())
		await wait(.3)
		var t: float = street.f.time
		var hp: float = street.f.duff.hp
		await wait(1.2)
		check(menu.open and is_equal_approx(street.f.time, t) and street.f.duff.hp == hp, "%s: nobody swings while it's paused" % enc)
		if enc == "dine_dash":
			await shot("pause_menu_fight")
		await press("RESUME")
		await wait(.5)
		check(street.f.time > t, "%s: the fight carries on" % enc)
	await check_save_refused()
	await check_browser_slow()
	await check_quit_last_night(menu)
	main.goto("training")
	var gym: Node = await wait_scene("Training")
	await press("GLOVES ON")
	await wait(.5)
	at = menu.btn.get_global_rect()
	check(menu.btn.visible and _in_the_way(at, gym.btn.values() + [gym.score]).is_empty(), "Sonny's round has one too, clear of the pads")
	await tap_at(at.get_center())
	await wait(.3)
	check(menu.open, "and it pauses")
	await press("QUIT")
	await wait_scene("Title")

## Codex on #62: day 24 is NO SLEEP's last night. Quitting that fight costs the step for good, and the card doesn't say otherwise.
func check_quit_last_night(menu: PauseMenu) -> void:
	Game.new_game()
	Game.day = 24
	Game.quests = ["no_sleep"]
	Game.set_slot("night")  # what the city map does on the way out
	main.goto("quest", {"id": "no_sleep"})
	await wait_scene("Quest")
	for i in 12:
		if main.current.name == "Street":
			break
		Ui.press(main, "NEXT")
		await wait(.35)
	await press("PUT 'EM UP")
	await wait(.8)
	await tap_at(menu.btn.get_global_rect().get_center())
	await wait(.3)
	var said: Array = menu.root.find_children("*", "Label", true, false).map(func(l): return l.text)
	check(menu.open and said.has(Quests.QUIT_NOTE), "NO SLEEP's last night: the pause card says what quitting costs %s" % [said])
	await press("QUIT")
	await wait_scene("Title")
	await continue_from_disk()
	await wait_scene("Home")
	check(Game.day == 24 and Game.slot == "night" and not Game.quest_state.has("no_sleep"), "quit, and that night is over with the step not done")
	Game.end_day()
	check(Game.day == 25 and Quests.board(Game)[0].blocked.begins_with("too late"), "and in the morning it's too late for it")

## Codex on #62: the pause menu and "turn your phone" each let go of their own hold only, whichever came first.
func check_both_holds(menu: PauseMenu, kitchen: Node) -> void:
	var was := get_window().size
	var turn := func(up: bool) -> void:
		get_window().size = Vector2i(390, 844) if up else was
	var key := func(code: Key) -> void:
		for down in [true, false]:
			var e := InputEventKey.new()
			e.keycode = code
			e.pressed = down
			Input.parse_input_event(e)
	main.turn_phone.on = true
	for first in ["the menu", "the phone"]:
		var clock: float = kitchen.k.time
		if first == "the menu":
			menu.pause()
			turn.call(true)
		else:
			turn.call(true)
			await wait(.4)
			menu.pause()  # what losing the app's focus does
		await wait(.4)
		clock = kitchen.k.time
		var stood: Vector3 = kitchen.duff.position
		check(main.turn_phone.visible and menu.open and get_tree().paused, "%s first: both hold the shift" % first)
		for code in [KEY_P, KEY_ESCAPE]:
			key.call(code)
			await wait(.3)
		check(main.turn_phone.visible and get_tree().paused and kitchen.k.time == clock and kitchen.duff.position == stood, "%s first: P and Esc don't start it behind TURN YOUR PHONE" % first)
		menu.resume()
		await wait(.3)
		check(get_tree().paused and kitchen.k.time == clock, "%s first: even with the menu gone, the upright phone still holds it" % first)
		menu.pause()
		turn.call(false)
		await wait(.6)
		check(not main.turn_phone.visible and menu.open and get_tree().paused and kitchen.k.time == clock, "%s first: turned back, the menu still holds it" % first)
		key.call(KEY_P)
		await wait(.6)
		check(not menu.open and not has_button("RESUME") and not get_tree().paused and kitchen.k.time > clock, "%s first: P carries on once the phone is level" % first)
	main.turn_phone.on = false

func _in_the_way(at: Rect2, things: Array) -> Array:
	return things.filter(func(c): return (c as Control).get_global_rect().intersects(at)).map(func(c): return c.name)

## Closed-test batch 1: normal-input checks, including a Day-1 burger without the shift bot.
func _batch1_walk_kitchen(kitchen: Node, at: Vector2) -> bool:
	var c: Vector2 = kitchen.stick.global_position + kitchen.stick.size / 2
	touch(c, true, 0)
	var t := 0.0
	while kitchen.k.chef.distance_to(at) > .23 and t < 10.0 and not kitchen.finished:
		var d: Vector2 = (at - kitchen.k.chef).normalized()
		drag(c + d * 80, 0)
		await get_tree().process_frame
		t += get_process_delta_time()
	touch(c, false, 0)
	await frames(3)
	return kitchen.k.chef.distance_to(at) <= .3 and kitchen.stick._touch < 0

func _batch1_use_kitchen(kitchen: Node, id: String, want: String) -> bool:
	var at: Vector2 = kitchen.k._reach_point(kitchen.k.stations[id].pos)
	if id == "grill":
		at = Tune.GRILL_ZONE.get_center()  # deliberately not the old single working point
	var there := await _batch1_walk_kitchen(kitchen, at)
	check(there and kitchen.k.nearest_station() == id and not main.pause_menu.open, "normal stick walk/lift reaches %s" % id)
	if not there or not kitchen.use_btn.enabled:
		return false
	await tap_at(centre(kitchen.use_btn))
	return kitchen.k.held == want

func _batch1_key_use() -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = true
	Input.parse_input_event(e)
	await frames(2)
	e = InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = false
	Input.parse_input_event(e)
	await frames(2)

func _batch1_release_no_pause(scene: Node) -> void:
	var c: Vector2 = scene.stick.global_position + scene.stick.size / 2
	touch(c, true)
	drag(c + Vector2(70, 0))
	await frames(4)
	touch(c + Vector2(70, 0), false)
	# Simulate the focus-loss notifications some web/mobile wrappers emit on touch release.
	main.pause_menu.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	main.pause_menu.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await frames(3)
	check(not main.pause_menu.open and not Game.held() and scene.stick._touch < 0,
		"%s: lifting the stick (even with focus loss) cannot open PAUSED" % scene.name)

func seg_batch1() -> void:
	var was := get_window().size
	get_window().size = Vector2i(844, 390)
	Game.meta.finished = 0
	Game.new_game()
	Game.set_slot("shift")
	main.goto("kitchen")
	var kitchen: Node = await wait_scene("Kitchen")
	await press("START SHIFT")
	await _batch1_release_no_pause(kitchen)
	check(kitchen.has_node("GrillWorkZone"), "grill marking exists on the real kitchen screen")
	check(await _batch1_use_kitchen(kitchen, "crate_patty", "patty_raw"), "Day 1: take raw patty with touch USE")
	check(await _batch1_use_kitchen(kitchen, "grill", ""), "Day 1: cook patty from the middle of the marked zone")
	check(kitchen.use_btn.text == "COOKING" and not kitchen.use_btn.enabled and kitchen.station_nodes.grill.bar.visible,
		"Day 1: cooking is visibly in progress and USE cannot remove raw food")
	await shot("batch1_cooking")
	# Stay at the grill: wait for READY and observe the warning before the actual normal-input pickup.
	var limit := 0.0
	while kitchen.k.cook_state("grill").phase == "cooking" and limit < 10.0:
		await wait(.1)
		limit += .1
	check(kitchen.k.cook_state("grill").phase == "ready" and kitchen.use_btn.enabled,
		"Day 1: READY lights the cooked pickup")
	await shot("batch1_ready")
	limit = 0.0
	while kitchen.k.cook_state("grill").phase == "ready" and limit < 10.0:
		await wait(.1)
		limit += .1
	check(kitchen.station_nodes.grill.status.text.begins_with("BURNS IN"), "Day 1: warning is shown before burn")
	await shot("batch1_warning")
	await tap_at(centre(kitchen.use_btn))
	check(kitchen.k.held == "patty", "Day 1: still take cooked patty during warning")
	check(await _batch1_use_kitchen(kitchen, "plate_a", ""), "Day 1: plate cooked patty")
	check(await _batch1_use_kitchen(kitchen, "crate_bun", "bun"), "Day 1: get bun")
	check(await _batch1_use_kitchen(kitchen, "plate_a", ""), "Day 1: plate bun")
	check(await _batch1_use_kitchen(kitchen, "plate_a", "plate"), "Day 1: pick up completed burger")
	check(await _batch1_use_kitchen(kitchen, "pass", ""), "Day 1: serve burger at pass")
	check(kitchen.k.served >= 1 and kitchen.k.burnt == 0 and kitchen.k.wrong == 0,
		"Day 1: scripted normal touch input served %d actual customer(s)" % kitchen.k.served)
	await shot("batch1_served")

	# Each fixture has the same action when pressed with E, USE, or a tap on the object.
	for fixture in [["jar", "evening"], ["door", "morning"], ["bed", "night"]]:
		for route in ["E", "USE", "tap"]:
			Game.new_game()
			Game.meta.finished = 1
			Game.set_slot(fixture[1])
			main.goto("home", {"quiet": true})
			var home: Node = await wait_scene("Home")
			await walk_to(home, home.SPOTS[fixture[0]].at)
			check(home.near == fixture[0] and home.use_btn.enabled, "%s in reach for %s" % [fixture[0], route])
			match route:
				"E":
					await _batch1_key_use()
				"USE":
					await tap_at(centre(home.use_btn))
				"tap":
					var look: Vector2 = home.SPOTS[fixture[0]].look
					var screen: Vector2 = home.cam.unproject_position(Vector3(look.x, .9, look.y))
					await tap_at(screen)
			await wait(.8)
			match fixture[0]:
				"jar":
					check(is_instance_valid(home.jar_panel), "fridge jar opens via %s" % route)
				"door":
					check(Game.slot == "shift" and main.current.name != "Home", "door leaves for work via %s" % route)
				"bed":
					check(Game.day == 2 and Game.slot == "morning", "bed sleeps via %s" % route)

	Game.new_game()
	for day in [2, 3]:
		Game.debug_jump(day)
		main.goto("street", {"enc": "dine_dash"})
		var street: Node = await wait_scene("Street")
		check(street.f.foes.size() == (3 if day == 2 else 5) and street.foe_actors.size() == street.f.foes.size(),
			"Day %d: Dine and Dash real scene and rule roster agree" % day)
		await press("PUT 'EM UP")
		await _batch1_release_no_pause(street)
		await tap_at(centre(main.pause_menu.btn))
		check(main.pause_menu.open, "Day %d: deliberate pause still works" % day)
		await press("RESUME")
	get_window().size = was

## The variety work (Duff's seven ideas) on the real screens, at the size of a phone held sideways.
func _card_fits(what: String) -> void:
	await wait(.3)
	var off := []
	for d in main.find_children("*", "ColorRect", true, false):
		if d.has_meta("card") and d.is_visible_in_tree() and not d.is_queued_for_deletion():
			for p in d.find_children("*", "PanelContainer", true, false):
				if not Rect2(Vector2.ZERO, d.size).encloses((p as Control).get_global_rect()):
					off.append((p as Control).get_global_rect())
	check(off.is_empty(), "%s: the whole card is on the screen %s" % [what, off])

func _variety_shift(day: int, progress := 0, history := []) -> Node:
	Game.debug_jump(day)
	Game.career_progress = progress
	Game.regular_history.assign(history)
	Game.set_slot("shift")
	main.goto("kitchen")
	return await wait_scene("Kitchen")

func _first_day(what: Callable) -> int:
	for day in range(3, 60):
		if what.call(day):
			return day
	return -1

func seg_variety() -> void:
	var was := get_window().size
	get_window().size = Vector2i(844, 390)
	var showed := Game.show_drafts
	Game.show_drafts = true
	Game.meta.finished = 1
	Game.new_game()
	Game.run_seed = 4
	Game.cash = 200.0
	var sd := Game.run_seed
	# A: what the shift brings, and one station
	for id in ["staff_callout", "catering_rush", "fryer"]:
		var day := _first_day(func(d): return KitchenRules.scheduled_incident(d, sd) == id)
		var kitchen: Node = await _variety_shift(day)
		await _card_fits(id)
		await shot("variety_" + id + "_card")
		await press("START SHIFT")
		if id == "fryer":
			check(kitchen.k.time == 0.0 and await _batch1_use_kitchen(kitchen, "fryer", ""), "the fryer is reset with the stick and USE")
			await wait(.5)
			check(kitchen.k.equipment_reset == "" and kitchen.k.time > 0, "and the shift starts")
		await run_shift(kitchen, "variety_" + id)
		await wait(1.4)
		await _card_fits(id + " grade")
		await shot("variety_" + id + "_grade")
		var paid := Game.cash
		await press("CLOCK OUT")
		check(Game.done_today.count("paid") == 1 and Game.cash == paid, "%s: paid once" % id)
	for id in KitchenRules.DUTIES:
		var kitchen: Node = await _variety_shift(_first_day(func(d): return KitchenRules.scheduled_duty(d, sd) == id))
		await _card_fits(id)
		await shot("variety_duty_" + id)
		await press("TAKE DUTY")
		await wait(.4)
		check(kitchen.started and kitchen.k.duty == id and kitchen.incident_lbl.visible, "%s: the duty's on, and named on the screen" % id)
	# B: the regular, and the day off
	var guest_day := _first_day(func(d): return KitchenRules.scheduled_regular(d, sd))
	var kitchen: Node = await _variety_shift(guest_day)
	await press("START SHIFT")
	await wait(.8)
	check(is_instance_valid(kitchen.regular) and kitchen.k.tickets[0].get("regular", false), "Sir Sends-It-Back is at the pass and his ticket's up first")
	await shot("variety_regular")
	await run_shift(kitchen)
	await wait(1.4)
	await _card_fits("regular's grade")
	await shot("variety_regular_grade")
	for choice in ["REST", "FAMILY TIME", "TAKE SHIFT"]:
		Game.debug_jump(8)
		Game.cash = 200.0
		Game.fund = 120.0
		main.goto("home")
		var home: Node = await wait_scene("Home")
		await wait(.8)
		if not Game.can_take_day_off():
			for d in range(15, 60, 7):
				Game.debug_jump(d)
				Game.twist_day = d
				if Game.can_take_day_off(): break
			main.goto("home", {"quiet": true})
			home = await wait_scene("Home")
		choice = "FAMILY OUTING" if choice == "FAMILY TIME" and Cal.stage(Game.day) == "kid" else choice
		await walk_to(home, home.SPOTS.door.at)
		await tap_at(centre(home.use_btn))
		await _card_fits("day off")
		if choice == "REST": await shot("variety_day_off")
		await press(choice)
		await wait(.6)
		if choice == "TAKE SHIFT":
			check(Game.slot == "shift", "TAKE SHIFT goes to work")
		else:
			await _card_fits(choice)
			await press("CONTINUE")
			await wait(.4)
			if Ui.press(main, "NICE"):  # two at once is enough for a heart of hers
				await wait(.4)
			check(Game.slot == "night" and Game.cash == 200.0 and main.current == home and not home.busy, "%s: home, and it's night" % choice)
	# C: the walk home that isn't a brawl
	for kind in ["talk", "walk"]:
		for place in ["bus_stop", "dine_dash"]:
			var day := _first_day(func(d): return Encounters.plan(d, sd).after_shift == place and Encounters.variant(place, d, sd) == kind)
			Game.debug_jump(day)
			Game.strength = 12
			Game.set_slot("shift")
			Game.get_paid("B", 0.0, 8)
			main.after_shift()
			await wait_scene("Story")
			await _card_fits("%s %s story" % [place, kind])
			await shot("variety_%s_%s_story" % [place, kind])
			await press("GO")
			var street: Node = await wait_scene("Street")
			await _card_fits("%s %s" % [place, kind])
			await shot("variety_%s_%s_card" % [place, kind])
			check(street.f.mode == kind and street.crosswalk_marker == null, "%s: this one is a %s" % [place, kind])
			await press(street.enc.button)
			street.bot_driven = true
			if kind == "talk":  # FINISH is hidden, but a keyboard still has an F
				street.f.duff.heat = 100.0
				street.f.foes[0].pos = street.f.duff.pos + Vector2(1.0, 0)
				await get_tree().process_frame
				for down in [true, false]:
					var e := InputEventKey.new()
					e.physical_keycode = KEY_F
					e.keycode = KEY_F
					e.pressed = down
					Input.parse_input_event(e)
					await get_tree().process_frame
					await get_tree().process_frame
				check(street.f.last_finisher == "" and street.red_hand == null and street.f.foes.all(func(fo): return fo.hp == fo.max), "%s: F with a full meter does nothing, this is a talk" % place)
				street.f.duff.heat = 0.0
			var brain := Bots.Person.new("good", 5)
			var next := 1.6
			var n := 0
			while not street.over:
				var inp := brain.fight(street.f)
				street.bot_move = inp.move
				if inp.action != "":
					street.press(inp.action)
				if street.f.time > next and n < 3:
					n += 1
					next += 2.2
					await shot("variety_%s_%s_%d" % [place, kind, n])
				await get_tree().process_frame
			check(street.f.result == "win", "%s %s: won (%.0f s)" % [place, kind, street.f.time])
			await wait(2.2)
			await _card_fits("%s %s end" % [place, kind])
			await shot("variety_%s_%s_end" % [place, kind])
			check(Game.done_today.count("fight:" + place) == 1, "%s %s: settled as tonight's walk home" % [place, kind])
			await press("CONTINUE")
	# D: the new cook, and running the shift
	var quiet := func(d): return d > 20 and KitchenRules.scheduled_incident(d, sd) == "" and KitchenRules.scheduled_duty(d, sd) == "" and not KitchenRules.scheduled_regular(d, sd)
	kitchen = await _variety_shift(_first_day(quiet), Career.LEAD)
	await press("START SHIFT")
	await _card_fits("shift lead")
	await shot("variety_lead")
	await press("PACK THE PLACE")
	await _card_fits("new cook")
	await shot("variety_new_cook")
	await press("ON THE BOARD")
	check(kitchen.started and kitchen.k.helper == "board" and is_equal_approx(kitchen.k.every_mult, Career.CALLS.pack.every * Family.mod(Game.today(), "every", 1.0)), "the lead's calls reach the kitchen")
	check(await _batch1_use_kitchen(kitchen, "crate_lettuce", "lettuce_raw") and await _batch1_use_kitchen(kitchen, "board", ""), "lettuce goes down on the board by hand")
	await wait(2.0)
	await shot("variety_board_help")
	for i in 100:
		if kitchen.k.stations.board.item == "lettuce": break
		await wait(.1)
	check(kitchen.k.stations.board.item == "lettuce", "and the new cook chops it with nobody tapping")
	var trained := Game.cook_trained
	await run_shift(kitchen)
	await wait(1.4)
	check(Game.cook_trained == trained + 1, "they learned something")
	await press("CLOCK OUT")
	kitchen = await _variety_shift(_first_day(quiet), Career.TRAINER - 1)
	await press("START SHIFT")
	check(kitchen.started, "before that, nobody's asked anything")
	await run_shift(kitchen)
	await wait(1.4)
	await _card_fits("promotion")
	await shot("variety_promotion")
	Game.show_drafts = showed
	main.goto("home", {"quiet": true})
	await wait_scene("Home")
	get_window().size = was

## A short film of what's new, for Duff: the new cook, a walk home talked down, and The Intern getting to the bus.
## godot --write-movie out.avi --fixed-fps 30 --resolution 844x390 -- --autoplay=dir --segments=variety_film
func seg_variety_film() -> void:
	Game.show_drafts = true
	Game.meta.finished = 1
	Game.new_game()
	Game.run_seed = 4
	Game.career_progress = Career.LEAD
	Game.cook_trained = Tune.HELPER_TRAINED
	var kitchen: Node = await _variety_shift(_first_day(func(d): return d > 20 and KitchenRules.scheduled_incident(d, 4) == "" and KitchenRules.scheduled_duty(d, 4) == "" and not KitchenRules.scheduled_regular(d, 4)), Career.LEAD)
	await wait(1.8)  # past the order ticket
	await press("START SHIFT")
	await wait(1.6)
	await press("PACK THE PLACE")
	await wait(1.8)
	await press("ON THE BOARD")
	kitchen.bot_driven = true
	kitchen.bot = Bots.kitchen
	await wait(7.0)
	for kind in ["talk", "walk"]:
		var place: String = {"talk": "dine_dash", "walk": "bus_stop"}[kind]
		Game.strength = 14
		main.goto("street", {"enc": place, "kind": kind})
		var street: Node = await wait_scene("Street")
		await wait(2.4)
		await press(street.enc.button)
		street.bot_driven = true
		while not street.over:
			var inp := Bots.fight(street.f, .85)
			street.bot_move = inp.move
			if inp.action != "":
				street.press(inp.action)
			await get_tree().process_frame
		check(street.f.result == "win", "%s: won on film" % kind)
		await wait(3.6)

## Each of those moments on the real street: the right thing happens to the body, and none of it touches the fight.
func seg_reactions() -> void:
	for n in REACT_FILM.size():
		var st: Node = await react_moment(n, false)
		var f: FightRules = st.f
		var a: Node3D = st.foe_actors[0]
		var fo: Dictionary = f.foes[0]
		var clips := []
		var most := 0.0
		var lag := 0.0
		var late := 0.0  # still on the floor when the rules have him up
		for i in 400:
			for who in [a, st.duff]:
				if who.current not in clips: clips.append(who.current)
			most = maxf(most, a.react.moved.length() if n not in [3, 4] else st.duff.react.moved.length())
			if i > 1: lag = maxf(lag, Vector2(st.stood[0].x - fo.pos.x, st.stood[0].z - fo.pos.y).length())  # leaning into a blow of his own is something else (tests/moves_rules.gd)
			if fo.state in ["approach", "circle"] and a.current == "getup" and a.locked > 0: late = maxf(late, a.locked)
			if i == 6: await shot("react_%d" % n)
			await get_tree().process_frame
			if f.time > react_t + 1.9: break
		var name_: String = REACT_FILM[n]
		if n > 0: check(most > .03, "%s: the body shows it (head thrown %.2f m)" % [name_, most])
		if n in [0, 1, 2, 7, 8]:
			check("flyup" in clips and "getup" in clips and "flail" not in clips, "%s: he goes down on his back and gets up again %s" % [name_, clips])
			check(late < .12 and fo.state != "down", "%s: he's up when the rules say he is (%.2f s late)" % [name_, late])
		if n in [9, 10]:
			check(fo.state == "ko" and a.current == ("ko" if n == 9 else "flyup"), "%s: and down he stays (%s)" % [name_, a.current])
		check(lag < 1.7 and Vector2(st.stood[0].x - fo.pos.x, st.stood[0].z - fo.pos.y).length() < .02, "%s: the body slides to where the rules have it (%.2f m at most) and gets there" % [name_, lag])
		var was := var_to_str([f.duff, f.foes, f.ally, f.ward, f.time, f.gate, f.rng.state, f.result])
		for e in ["hit:0:20", "hit:0:4:blocked", "ko:0", "finisher_hit:0", "guard_broken:0", "screech", "duff_hurt:1", "whiff", "ally_swing:bag", "hit:1:9"]:
			st.reactions.on_event(e.split(":"))
		st.reactions.step(.02)
		for i in f.foes.size():
			st.reactions.place(i, .02)
			st.reactions.floored(i)
		check(was == var_to_str([f.duff, f.foes, f.ally, f.ward, f.time, f.gate, f.rng.state, f.result]), "%s: and the fight never hears about any of it" % name_)

## Every way a body takes a hit, one after another on the real street, for a clip. It only uses what the street has always had, so the
## same segment run on an older build is the "before":
## godot --write-movie out.avi --fixed-fps 60 --resolution 960x540 -- --autoplay=dir --segments=react_film
const REACT_FILM := ["ONE, TWO, HOOK", "A KICK", "A COUNTER", "ONE FROM THE FRONT", "ONE FROM BEHIND", "HE SWINGS AND MISSES", "HE BLOCKS IT", "HEAVY BREAKS IT", "A HAYMAKER", "THE LAST PUNCH", "THE LAST KICK"]

var film_part := 0   ## --part=1/3 films the second third of them, so three can run at once
var film_parts := 1
func seg_react_film() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			film_part = int(a.get_slice("=", 1).get_slice("/", 0))
			film_parts = int(a.get_slice("/", 1))
	for n in REACT_FILM.size():
		if n % film_parts == film_part:
			await react_moment(n)

var react_t := 0.0
func react_moment(n: int, film := true) -> Node:
	Game.new_game()
	Game.debug_jump(12)
	Game.moves = ["counter", "haymaker"]
	seed(n)
	main.goto("street", {"enc": "bus_stop"})
	var st: Node = await wait_scene("Street")
	await press("PUT 'EM UP")
	st.bars.hide()
	st.cam.fov = 27
	st.stick.hide()
	for id in st.btn:
		st.btn[id].hide()
	var name_: String = REACT_FILM[n]
	var l: Label = Ui.label(st.ui, name_, 34)
	l.position = Vector2(24, 20)
	var f: FightRules = st.f
	var d: Dictionary = f.duff
	var fo: Dictionary = f.foes[0]
	for i in f.foes.size():
		f.foes[i].cool = 99.0
		f.foes[i].speed = 0.0
		f.foes[i].pos = [Vector2(.6, 0), Vector2(2.1, -1.3), Vector2(2.4, .9)][i % 3]
	d.pos = Vector2(-.5, 0)
	d.face = Vector2(1, 0)
	st.bot_driven = true
	fo.hp = fo.max
	var swing := func(i: int, at: Vector2, t: float):
		f.foes[i].merge({"pos": at, "state": "windup", "t": t, "wind": Tune.FOE_WINDUP, "fakes": false, "again": false}, true)
		if st.get("reactions"): st.reactions.was[i] = at  # put there, not knocked there
	var hit := func(action: String):
		while f.busy(): await get_tree().process_frame
		st.press(action)
	st._cam_focus = Vector3(.9, 0, 0)
	if n == 0: f.ramp = 0.0  # nobody gets his hands up halfway through the three
	await wait(.5)
	print("FILM %d %s from %d" % [n, name_, Engine.get_frames_drawn()])
	match n:
		0:
			for k in 3:
				while f.busy(): await get_tree().process_frame
				d.pos = fo.pos - Vector2(1.05, 0)
				await hit.call("light")
				await wait(Tune.LIGHT_TIME + .1)
		1:
			await hit.call("heavy")
		2:
			swing.call(0, Vector2(.5, 0), .32)
			await wait(.12)
			st.bot_move = Vector2(-1, 0)
			st.press("dodge")
			while f.light_name() != "COUNTER" or f.busy(): await get_tree().process_frame
			st.bot_move = Vector2.ZERO
			st.press("light")
		3, 4:
			d.face = Vector2(1, 0)
			swing.call(0, Vector2(.5, 0) if n == 3 else Vector2(-1.55, 0), .5)
		5:
			swing.call(0, Vector2(.5, 0), .4)
			await wait(.2)
			st.bot_move = Vector2(-1, 0)
			st.press("dodge")
			await wait(.4)
			st.bot_move = Vector2.ZERO
		6, 7:
			fo.merge({"state": "guard", "t": 3.0}, true)
			fo.pos = Vector2(.5, 0)
			await wait(.2)
			await hit.call("light" if n == 6 else "heavy")
			if n == 6:
				await wait(.4)
				await hit.call("light")
		8:
			d.combo = 2
			d.combo_t = 1.0
			await hit.call("heavy")
		9, 10:
			fo.hp = 1.0
			await hit.call("light" if n == 9 else "heavy")
	react_t = f.time
	if not film: return st
	await wait(1.9)
	print("FILM %d to %d" % [n, Engine.get_frames_drawn()])
	return st

## Picks each thing up with GRAB, walks, swings it with LIGHT, brings it down with HEAVY, finishes with it, on the real buttons. Then a walk
## home where The Intern goes down and he doesn't. To film it: --write-movie x.avi --fixed-fps 30 ... --segments=held --part=1/3
func seg_held() -> void:
	var part := 0
	var parts := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = int(a.get_slice("=", 1).get_slice("/", 0))
			parts = int(a.get_slice("/", 1))
	var things := [["chair", "dine_dash"], ["lid", "bus_stop"], ["pan", "dine_dash"], ["monitor", "gig_boss"], ["", "bus_stop"]]
	for n in things.size():
		if n % parts != part:
			continue
		var kind: String = things[n][0]
		Game.new_game()
		Game.debug_jump(12)
		Game.moves = ["counter"]
		seed(n)
		main.goto("street", {"enc": things[n][1], "kind": "walk" if kind == "" else ""})
		var st: Node = await wait_scene("Street")
		await wait(.6)
		await press(st.enc.get("button", "PUT 'EM UP"))
		st.cam.fov = 34
		var f: FightRules = st.f
		var fo: Dictionary = f.foes[0]
		st.bot_driven = true
		f.ramp = 0.0
		for i in f.foes.size():
			f.foes[i].merge({"cool": 99.0, "speed": 0.0, "hp": 400.0, "max": 400.0, "pos": Vector2(3.4 + .5 * i, -1.7 + 1.5 * i)}, true)
			st.reactions.was[i] = f.foes[i].pos
		f.duff.pos = Vector2(-1.2, 0)
		f.duff.face = Vector2(1, 0)
		print("FILM %d x from %d" % [n, Engine.get_frames_drawn()])
		if kind == "":
			f.ward.pos = Vector2(.6, 0)
			await wait(.8)
			f.ward.hp = 0.0
			await wait(1.4)
			check(f.result == "lose" and st.duff.current == "idle" and f.duff.hp > 0, "The Intern's out, and Duff's still on his feet (%s)" % st.duff.current)
			await shot("held_escort")
			print("FILM %d to %d" % [n, Engine.get_frames_drawn()])
			continue
		f.weapons[0].merge({"kind": kind, "name": Tune.WEAPONS[kind].name, "uses": Tune.WEAPONS[kind].uses, "held": false, "pos": Vector2(-.9, .3)}, true)
		await wait(.3)
		await touch_button(st.btn.grab)
		await wait(.5)
		check(st.held_kind == kind and st.duff.holding == kind and st.held_weapon.get_parent() is BoneAttachment3D, "GRAB: the %s's in his hand" % kind)
		await shot("held_%s_1_stands" % kind)
		st.bot_move = Vector2(1, 0)
		await wait(.45)
		check(st.duff.player.current_animation in [kind + "/walking", kind + "/running"], "he walks with it (%s)" % st.duff.player.current_animation)
		st.bot_move = Vector2.ZERO
		for blow in [["light", "swing"], ["heavy", "smash"], ["finisher", "smash"]]:
			while f.busy() or fo.state in ["down", "hurt"]:
				await get_tree().process_frame
			await wait(.35)
			fo.merge({"pos": f.duff.pos + Vector2(1.15, 0), "state": "circle"}, true)
			st.reactions.was[0] = fo.pos
			f.duff.heat = 100.0 if blow[0] == "finisher" else 0.0
			await wait(.25)
			var had: float = fo.hp
			await touch_button(st.btn[blow[0]])
			var on: String = st.duff.player.current_animation
			while f.busy() and fo.hp == had:
				await get_tree().process_frame
			check(on == "%s/%s" % [kind, blow[1]] and fo.hp < had, "%s: %s and it lands (%s)" % [blow[0].to_upper(), "he swings it" if blow[1] == "swing" else "down it comes", on])
			if blow[0] == "light":
				await shot("held_%s_2_lands" % kind)
		await wait(1.6)
		check(st.held_weapon == null and st.duff.holding == "", "the finisher breaks it, and his hands are empty")
		print("FILM %d to %d" % [n, Engine.get_frames_drawn()])

func touch_button(b: Control) -> void:
	touch(centre(b), true)
	await frames(2)
	touch(centre(b), false)
