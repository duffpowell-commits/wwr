extends SceneTree
## The night's rules, checked without a screen. Last line "ALL PASS (0 failed)".
const Bots = preload("res://tools/bots.gd")
var passed := 0
var failed := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if ok:
		passed += 1
	else:
		failed += 1

func _init() -> void:
	test_record()
	test_scores()
	test_shapes()
	test_menu()
	test_drill()
	test_expo()
	test_fights()
	test_saves()
	test_words()
	test_only_two_of_them()
	test_web_turns()
	test_red_right_hand()
	print("ALL PASS (0 failed)" if failed == 0 else "FAILED %d of %d" % [failed, passed + failed])
	quit(0 if failed == 0 else 1)

func _night(ratings: Array, pads: int, wins: Array, boss: Array) -> Dictionary:
	var r := Night.fresh(9)
	for i in 3:
		r = Night.close_round(r, {"grade": "B", "rating": ratings[i], "pads": pads, "move": Moves.LIST[i].id}, wins[i])
	for b in boss:
		r = Night.close_boss(r, b)
	return r

func test_record() -> void:
	var r := Night.fresh(9)
	check(r.stage == "night" and int(r.round) == 0 and not Night.is_boss(r), "a new night starts at round one")
	var before := r.duplicate(true)
	var one := Night.close_round(r, {"grade": "A", "rating": .9, "pads": 7, "move": "counter"}, true)
	check(r == before, "closing a round makes a new record and leaves the old one alone")
	check(int(one.round) == 1 and one.moves == ["counter"] and one.rounds == [{"rush": "A", "rating": .9, "pads": 7, "won": true}], "round one is in it, once")
	var lost := Night.close_round(r, {}, false)
	check(int(lost.round) == 1 and lost.moves.is_empty() and not lost.rounds[0].won, "a lost round moves the night on too")
	var end := _night([1, 1, 1], 8, [true, true, true], [false, true])
	check(end.stage == "over" and end.boss_won and int(end.boss_tries) == 2, "the last man down ends the night")
	check(_night([1, 1, 1], 8, [true, true, true], [false]).stage == "night", "losing to him doesn't")
	check(str(Night.read(JSON.stringify(end)).rounds.size()) == "3" and Night.score(Night.read(JSON.stringify(end))) == Night.score(end), "the record reads back from disk")
	check(Night.read("{}").is_empty() and Night.read("not json").is_empty() and Night.read("[1]").is_empty(), "a file that isn't ours is no record")

func test_scores() -> void:
	check(Night.score(_night([1, 1, 1], 8, [true, true, true], [true])) == 100, "a perfect night is 100")
	check(Night.score(Night.call_it(_night([0, 0, 0], 0, [false, false, false], [false]))) == 0, "a night of nothing is 0")
	check(Night.score(_night([1, 1, 1], 8, [true, true, true], [false, true])) == 95, "a second go at the last man costs 5")
	check(Night.grade(100) == "A+" and Night.grade(93) == "A+" and Night.grade(92) == "A" and Night.grade(70) == "B" and Night.grade(33) == "F", "the grade cuts")
	var good := _night([1, 1, 1], 8, [true, true, true], [true])
	var worse := Night.fresh(3, good.best)
	for i in 3:
		worse = Night.close_round(worse, {"rating": .2, "pads": 1}, false)
	worse = Night.call_it(worse)
	check(worse.best == good.best, "a worse night keeps the best one")

func test_shapes() -> void:
	for i in range(1, Night.SHAPES.size()):
		var a: Dictionary = Night.SHAPES[i - 1]
		var b: Dictionary = Night.SHAPES[i]
		check(b.pace > a.pace and b.strength > a.strength and b.slouch < a.slouch and b.belly < a.belly, "%s is better than %s in every way you can see" % [b.name, a.name])
	var f := FightRules.new(Encounters.get_fight(0).foes, [], 0, 1, [], {"pace": .84})
	var g := FightRules.new(Encounters.get_fight(0).foes, [], 0, 1, [], {"pace": 1.07})
	for i in 30:
		f.step(1.0 / 60, Vector2.RIGHT)
		g.step(1.0 / 60, Vector2.RIGHT)
	check(g.duff.pos.x > f.duff.pos.x + .3, "he really walks faster")
	f.heavy()
	g.heavy()
	check(g.duff.t < f.duff.t, "and swings quicker")
	check(FightRules.new([], [], 0, 1, [], {"hp": Night.HP["A+"]}).max_hp > FightRules.new([], [], 0, 1, [], {"hp": Night.HP["F"]}).max_hp, "a clean rush is more health outside")

func test_menu() -> void:
	for r in Night.ROUNDS:
		var seen := {}
		var served := 0
		var tickets := 0
		for s in 30:
			var k := KitchenRules.new(s, r)
			while not k.done():
				var b := Bots.kitchen(k)
				k.step(1.0 / 30, b.move)
				if b.use:
					k.interact()
				for t in k.tickets:
					seen[t.dish] = true
			served += k.served
			tickets += k.ticket_serial
		check(seen.keys().all(func(d): return KitchenRules.DISH_WEIGHTS[r].has(d)), "round %d only orders what's on tonight: %s" % [r + 1, seen.keys()])
		check(served > tickets * .75 and tickets > 30 * 3, "round %d: a good cook serves most of it (%d of %d)" % [r + 1, served, tickets])

func test_drill() -> void:
	for r in Night.ROUNDS:
		var d := DrillRules.new(4, r)
		while not d.done():
			d.step(1.0 / 60)
			if d.current() != "":
				d.press(d.current())
		check(d.hits == Night.PADS and d.passed(), "round %d's pads can all be hit" % (r + 1))
	var idle := DrillRules.new(4, 0)
	while not idle.done():
		idle.step(1.0 / 60)
	check(idle.hits == 0 and not idle.passed(), "standing there hits none")

func _expo() -> ExpoRules:
	var f := ExpoRules.new(Encounters.get_fight(3).foes, [], 16, 5, [], {"hp": 5000.0})
	f.foes[0].pos = Vector2(0, 0)
	f.duff.pos = Vector2(-1.0, 0)
	while f.order.is_empty():
		f.step(1.0 / 60)
	return f

func _land(f: ExpoRules, punch: String) -> void:
	if f.guarding():
		f.foes[0].state = "circle"
	f.duff.state = "idle"
	f.duff.iframe = 9.0
	f.duff.pos = f.foes[0].pos - Vector2(1.0, 0)
	f.take_events()
	f.call(punch)
	for i in 60:
		f.foes[0].cool = 9.0
		f.step(1.0 / 60)
		if f.duff.state == "idle":
			return

func test_expo() -> void:
	var f := _expo()
	check(f.order.size() == Tune.ORDER_LENGTH[0] and f.guarding(), "he reads out an order with his guard up: %s" % [f.order])
	check(f.order.has("light") and f.order.has("heavy"), "and never the same punch all the way through")
	var hp: float = f.foes[0].hp
	for p in f.order.duplicate():
		_land(f, p)
	check(not f.guarding() and f.order.is_empty(), "hit him in that order and his guard comes down")
	var leak: float = hp - f.foes[0].hp
	hp = f.foes[0].hp
	_land(f, "heavy")
	_land(f, "heavy")
	check(hp - f.foes[0].hp > leak, "and then it really hurts (%d for the order, %d for two after it)" % [leak, hp - f.foes[0].hp])
	for i in int(Tune.BREAK_TIME * 60) + 10:
		f.step(1.0 / 60)
	check(f.guarding(), "it doesn't stay down")
	f = _expo()
	_land(f, f.order[0])
	check(f.at == 1, "one right")
	_land(f, "light" if f.order[1] == "heavy" else "heavy")
	check(f.at == 0 and f.guarding(), "one wrong, and it's back to the top")
	f = _expo()
	f.duff.heat = 100.0
	check(f.finisher_target() < 0, "no FINISH through a guard")

func test_fights() -> void:
	for r in 4:
		var won := 0
		for g in 12:
			var enc := Encounters.get_fight(r)
			var s := Night.shape(r)
			var f: FightRules = (ExpoRules if r == 3 else FightRules).new(enc.foes, enc.weapons, s.strength, g * 101 + 7,
				Moves.LIST.slice(0, mini(r + 1, 3)).map(func(m): return m.id), {"hp": 100.0, "heat": 30.0, "pace": s.pace, "ramp": Tune.FIGHT_RAMP[r]})
			var h = Bots.Person.new("good", g * 17 + r)
			while f.result == "" and f.time < 200:
				var b: Dictionary = h.fight(f)
				match b.action:
					"light": f.light()
					"heavy": f.heavy()
					"dodge": f.dodge(b.move)
					"grab": f.grab()
					"finisher": f.finisher()
				f.step(1.0 / 60, b.move)
				f.take_events()
			won += int(f.result == "win")
		check(won >= 11, "%s can be won by somebody good (%d of 12)" % [Encounters.get_fight(r).title, won])

func test_saves() -> void:
	var g = load("res://scripts/game.gd").new()
	g.save_path = "user://test_save.json"
	g.night = Night.fresh(4)
	g.save_game()
	check(FileAccess.get_file_as_string(g.save_path) == g.saved_text and not FileAccess.file_exists(g.save_path + ".part"), "a save is swapped in whole")
	g.turn = {"grade": "A", "rating": .9, "pads": 6, "move": "counter"}
	g.fight_over(true)
	var h = load("res://scripts/game.gd").new()
	h.save_path = g.save_path
	check(h.load_game() and h.night.rounds == g.night.rounds and int(h.night.round) == 1 and h.level() == 1, "a round is on disk the moment its fight is over")
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(g.save_path + ".part"))
	var good: String = g.saved_text
	g.fight_over(false)
	check(FileAccess.get_file_as_string(g.save_path) == good, "a save that can't be written leaves the last good one alone")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path + ".part"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	check(str(ProjectSettings.get_setting("application/config/name")) == "Shape Up, Line Cook" and h.save_path != "user://wrr_save.json", "its own name and its own save: the big game's is never touched")
	g.free()
	h.free()

func test_words() -> void:
	var g = load("res://scripts/game.gd").new()
	g.lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	var need := ["credits", "fight_lose", "boss_win", "boss_lose", "fight/boss", "how/boss", "expo/order", "expo/wrong", "expo/back", "pads/hit", "pads/miss", "pads/pass", "pads/fail", "open",
		"sonny/served", "sonny/missed", "sonny/burnt", "sonny/wrong"]
	for i in 3:
		need += ["rush/%d" % i, "pads/%d" % i, "fight/%d" % i, "how/%d" % i, "fight_win/%d" % i, "shape/%d" % (i + 1)]
	for l in Night.HP:
		need += ["rush_done/" + l, "grade/" + l]
	check(need.all(func(p): return g.line(p) != ""), "every line a screen asks for is written")
	var text := FileAccess.get_file_as_string("res://data/lines.json")
	check(not text.contains("—") and not text.contains("–"), "no long dashes")
	g.free()

## Only Duff and Sonny are in this one: nobody from home, and never the real kitchen's names. Every file that ships.
func test_only_two_of_them() -> void:
	var found := []
	var who := RegEx.create_from_string("(?i)madis" + "on|octa" + "via|britt" + "any|falc" + "or|\\br" + "ay\\b|twist" + "ed")
	for dir in ["res://", "res://scripts", "res://scenes", "res://data", "res://models", "res://models/cast", "res://models/portraits", "res://audio"]:
		for f in DirAccess.get_files_at(dir):
			if who.search(f):
				found.append(f)
			elif f.get_extension() in ["gd", "json", "godot"]:
				var m := who.search(FileAccess.get_file_as_string(dir.path_join(f)))
				if m:
					found.append("%s: %s" % [f, m.get_string()])
	check(found.is_empty(), "nobody from home is in it %s" % [found])

func test_web_turns() -> void:
	var js := FileAccess.get_file_as_string("res://web/portrait_rotate.js").strip_edges()
	var c := ConfigFile.new()
	c.load("res://export_presets.cfg")
	check(js != "" and str(c.get_value("preset.0.options", "html/head_include", "")).contains(js), "the browser build carries web/portrait_rotate.js, word for word")

## His special (wwr issue 40): down on his fist, in behind it, stopped at arm's length, and the same punch as before for damage.
func test_red_right_hand() -> void:
	var foes := [{"name": "A", "model": "tab_dodger", "pos": Vector2(1.7, 0), "hp": 500.0}, {"name": "B", "model": "tab_dodger", "pos": Vector2(3.7, 0), "hp": 500.0}]
	var f := FightRules.new(foes, [], 0, 5)
	f.foes[1].state = "held"
	f.foes[1].t = 60.0
	f.duff.pos = Vector2(0, 0)
	f.duff.heat = 100.0
	check(f.finisher_name() == "RED RIGHT HAND" and f.finisher(), "bare hands and full HEAT: RED RIGHT HAND")
	var hit_at := -1.0
	var t := 0.0
	var moved := false
	while f.duff.state == "finisher" and t < 3.0:
		f.step(1.0 / 60.0, Vector2.ZERO)
		t += 1.0 / 60.0
		moved = moved or f.duff.pos != Vector2.ZERO
		if hit_at < 0 and f.take_events().any(func(e): return e.begins_with("finisher_hit")):
			hit_at = t
	check(not moved and f.foes[1].state == "held", "only the picture dashes: the fight has him where he was, and a man 3.7 m off doesn't flinch")
	check(absf(hit_at - RedRightHand.HIT) < .03 and is_equal_approx(500.0 - f.foes[0].hp, Tune.FINISH_DMG), "it lands when the picture says, for the same %d" % int(500.0 - f.foes[0].hp))
	for far in [.6, 1.0, 1.3, Tune.FINISH_RANGE]:
		var gap: float = far - RedRightHand.travel(RedRightHand.HIT, far)
		var most: float = far - RedRightHand.travel(RedRightHand.COIL, far)
		check(is_equal_approx(gap, RedRightHand.REACH) and is_equal_approx(most, RedRightHand.BACK) and is_zero_approx(RedRightHand.travel(Tune.FINISH_TIME, far)) and is_zero_approx(RedRightHand.travel(0, far)), "%.1f m off: back to %.1f, in to %.1f, and home at the end" % [far, most, gap])
	var clip: Animation = (load("res://models/duff_clips.res") as AnimationLibrary).get_animation(RedRightHand.CLIP)
	check(is_equal_approx(clip.length, 28 / 30.0), "28 frames at 30 a second")
	check(RedRightHand.frame_at(RedRightHand.HIT) == 14.0 and RedRightHand.frame_at(Tune.FINISH_TIME) == 28.0, "the stop is on the hit and the last frame on the end")
	var src := FileAccess.get_file_as_string("res://shaders/fist_flame.gdshader")
	var reds := 0
	for m in RegEx.create_from_string("vec3\\(([.0-9]+), ([.0-9]+), ([.0-9]+)\\)").search_all(src.get_slice("float hash", 0)):
		reds += 1
		check(float(m.get_string(2)) < float(m.get_string(1)) * .3, "the fire is red, never yellow: %s" % m.get_string())
	check(reds == 4, "all four of its colours looked at")
