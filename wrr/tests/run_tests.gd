extends SceneTree
## Rule tests (no rendering). Run: godot --headless --path . --script tests/run_tests.gd
## Last line is "ALL PASS (0 failed)" or "FAILED (n failed)".

const Bots = preload("res://tools/bots.gd")
const OwnFiles = preload("res://tools/own_files.gd")

var failed := 0
var passed := 0

func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
		print("PASS ", what)
	else:
		failed += 1
		print("FAIL ", what)

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):  # a quick look while building: -- --only=test_places,test_story_places. Never the whole answer
			for t in a.get_slice("=", 1).split(","):
				await call(t)
			print("ONLY %d passed, %d failed" % [passed, failed])
			quit(1 if failed else 0)
			return
	var own := OwnFiles.list()
	test_sounds_exist()
	test_calendar()
	test_economy()
	test_kitchen_bot_shift()
	test_kitchen_burn_and_wrong()
	test_batch1_rules()
	test_additions_rules()
	test_variety()
	test_counter()
	test_reactions()
	test_idles()
	test_held()
	test_kitchen_expiry()
	test_kitchen_all_served_ends_early()
	test_time_bonus_owner_rules()
	test_fight_bot_wins()
	test_fight_dodge_iframes()
	test_fight_weapon_breaks()
	test_fight_finisher_needs_heat()
	test_fight_attacker_cap()
	test_game_day_and_save()
	test_m2_counter()
	test_m2_haymaker_and_sweep()
	test_m2_weapons()
	test_m2_finisher_names()
	test_m2_madison()
	test_m2_group_of_five()
	test_m2_drill()
	test_m2_moves_and_plan()
	test_art_slots()
	test_portraits()
	test_octavia_models()
	test_sonny_model()
	test_octavia_placement()
	test_places()
	test_story_places()
	test_truck_name_and_carts()
	test_cast_bodies()
	test_kitchen_coach()
	test_coach_detours()
	test_square_to_stations()
	test_station_names()
	test_pan_warning()
	test_sideways()
	test_next_with_mixed_tickets()
	test_foe_bars()
	test_foe_bars_off_bodies()
	test_foe_bars_moving()
	test_foe_bars_slow_moves()
	test_foe_bars_no_knots()
	test_foe_bars_off_hair()
	test_foe_bars_say_behind()
	test_fight_words_fit()
	test_words_by_his_head()
	test_jar_goal_line()
	test_slot_buffs()
	test_madison_hearts()
	test_foe_bars_lines_and_thumbs()
	test_town_gets_harder()
	test_crowd_takes_turns()
	test_fights_reward_reading()
	test_opening_bites()
	test_no_gain_in_losing()
	test_losing_costs_cash()
	test_losing_often_gets_by()
	test_try_day_30()
	test_duffphone()
	test_octavia_ink()
	test_octavia_rig()
	test_octavia_clips()
	test_octavia_scenes()
	test_m3_family()
	test_m4_quests()
	test_small_breaks()
	test_m5()
	test_m6()
	test_save_boundaries()
	test_no_sleep_runs_out()
	test_saves_are_kept()
	test_red_right_hand()
	test_names_guard()
	test_quest_falcors_fleas()
	test_side_quest_rules("falcors_fleas")
	test_quest_bus_pass_math()
	test_side_quest_rules("bus_pass_math")

	test_food_states_read()
	test_kaykit_wrr_atlas()
	test_fryer_model()
	test_madison_lines_cleared()
	test_kitchen_set_models()
	test_milestone_quest_cards()
	test_backdrops()
	test_icon_and_boot()
	test_android_phones()
	await test_street()
	every_test_ran()
	check(OwnFiles.list() == own, "no test made, changed or deleted the player's own save, settings, try-out save or photos (%d files)" % own.size())
	print("ALL PASS (0 failed)" if failed == 0 else "FAILED (%d failed)" % failed)
	quit(0 if failed == 0 else 1)

## A test nobody calls passes forever. (test_idles did, for one build.)
func every_test_ran() -> void:
	var text := FileAccess.get_file_as_string("res://tests/run_tests.gd")
	var calls := text.get_slice("func _init()", 1).get_slice("\nfunc ", 0)
	var forgot := []
	var named := RegEx.create_from_string("(?m)^func (test_\\w+)\\(")
	for m in named.search_all(text):
		if not calls.contains(m.get_string(1) + "("):
			forgot.append(m.get_string(1))
	check(forgot.is_empty(), "every test in here gets run %s" % [forgot])

## The real street needs the game's own nodes, and those are in once a frame has gone by.
func test_street() -> void:
	await process_frame
	load("res://tests/street_rules.gd").run(check, self)
	load("res://tests/carry_rules.gd").run(check, self)
	load("res://tests/moves_rules.gd").run(check, self)
	load("res://tests/party_rules.gd").run(check, self)

func test_calendar() -> void:
	check(Cal.label(1) == "Mon Mar, Year 1", "calendar day 1 is March of Year 1 (%s)" % Cal.label(1))
	check(Cal.label(2) == "Tue Apr, Year 1", "each played day moves a month on (%s)" % Cal.label(2))
	check(Cal.year(11) == 2 and Cal.MONTHS[Cal.month(11)] == "Jan", "the year rolls over in January")
	check(Cal.octavia_months(1) == 6 and Cal.octavia_months(7) == 12, "Octavia is 6 months on day 1 and 1 year on day 7")
	check(Cal.stage(1) == "baby" and Cal.stage(7) == "toddler" and Cal.stage(31) == "kid" and Cal.stage(67) == "big_kid"
		and Cal.stage(151) == "teen" and Cal.stage(Cal.college_day()) == "college", "Octavia grows through her stages")
	check(Cal.college_day() == 211, "college (the credits) is day 211, about 20 hours in")
	check(Cal.next_slot("night") == "morning" and Cal.next_slot("morning") == "shift", "slot order")

func test_economy() -> void:
	var said := [0.0, 22.5, 999.0, 1000.0, 1234.5, 25000.0, 1234567.0, -40.0, -1500.0].map(func(v): return Economy.money(v))
	check(said == ["$0", "$22.50", "$999", "$1,000", "$1,234.50", "$25,000", "$1,234,567", "$-40", "$-1,500"], "big money has commas %s" % [said])
	var p := Economy.pay("A")
	check(is_equal_approx(p.total, (Tune.WAGE + Tune.GRADE_WAGE_PREMIUM["A"]) * Tune.SHIFT_HOURS + Tune.TIPS["A"]), "pay = wage + tips")
	check(Economy.pay("F").tips == 0.0, "an F earns no tips")
	check(Economy.milestones_crossed(62, 120) == [100], "crossing $100 is a milestone")
	check(Economy.milestones_crossed(100, 140) == [], "no milestone twice")
	check(Economy.milestones_crossed(90, 600) == [100, 500], "two milestones in one deposit")
	check(Economy.milestones_crossed(5000, 26000) == [10000, 25000], "the $10,000 and $25,000 fridge moments are milestones (Duff, Dec 18)")
	check(Economy.reward(10000).caption.begins_with("$10,000") and Economy.reward(25000).caption.begins_with("$25,000"),
		"the $10,000 and $25,000 moments use their written captions")
	check(is_equal_approx(Economy.spare(100.0, 5.0, []), 100.0 - Economy.bills_total() - 5.0 - Tune.BUS_FARE),
		"SPARE keeps bills, debts and the bus fare out of the jar")
	check(Economy.spare(10.0, 0.0, []) == 0.0, "SPARE never goes below zero")
	check(Economy.bus_fare(["bus_pass"]) == 0.0 and Economy.bus_fare([]) == Tune.BUS_FARE, "bus pass makes the bus free")

func _play_shift(seed_value: int, bot: bool) -> KitchenRules:
	var k := KitchenRules.new(seed_value)
	var dt := 1.0 / 30.0
	var cool := 0.0
	while not k.done():
		var inp := Bots.kitchen(k) if bot else {"move": Vector2.ZERO, "use": false}
		k.step(dt, inp.move)
		cool -= dt
		if inp.use and cool <= 0:
			k.interact()
			cool = .12  # a thumb can't tap faster than this
	return k

func test_kitchen_bot_shift() -> void:
	var grades := []
	for s in [1, 2, 3, 4, 5]:
		var k := _play_shift(s, true)
		grades.append(k.grade())
		if s == 1:
			print("  bot shift seed 1: served %d missed %d burnt %d left %d grade %s" % [k.served, k.missed, k.burnt, k.tickets.size(), k.grade()])
	print("  bot grades: ", grades)
	check(not grades.has("F") and not grades.has("D"), "a decent player can grade C or better every shift")
	var idle := _play_shift(1, false)
	check(idle.grade() == "F" and idle.missed > 0, "doing nothing grades F (tickets expire)")

func test_kitchen_burn_and_wrong() -> void:
	var k := KitchenRules.new(1)
	k.chef = k._reach_point(k.stations.crate_patty.pos)
	check(k.interact() == "grab:patty_raw", "grab a raw patty from the crate")
	k.chef = k._reach_point(k.stations.grill.pos)
	check(k.interact() == "cook:grill", "put it on the grill")
	for i in int(Tune.GRILL_COOK * 30) + 2:
		k.step(1.0 / 30.0)
	check(k.stations.grill.item == "patty", "patty cooks after GRILL_COOK")
	for i in int((Tune.GRILL_BURN - Tune.GRILL_COOK) * 30) + 2:
		k.step(1.0 / 30.0)
	check(k.stations.grill.item == "patty_burnt" and k.burnt == 1, "left too long it burns")
	k.interact()
	k.chef = k._reach_point(k.stations.plate_a.pos)
	check(k.interact() == "", "a burnt patty can't be plated")
	k.chef = k._reach_point(k.stations.crate_bun.pos)
	k.chef = k._reach_point(k.stations.trash.pos)
	check(k.interact() == "toss:patty_burnt", "trash takes the burnt patty")
	k.chef = k._reach_point(k.stations.crate_bun.pos)
	k.interact()
	k.chef = k._reach_point(k.stations.plate_a.pos)
	k.interact()
	k.interact()
	check(k.held == "plate" and k.held_plate == ["bun"], "pick up a plate with just a bun")
	k.chef = k._reach_point(k.stations.pass.pos)
	check(k.interact() == "wrong" and k.held == "plate", "a plate no ticket wants is refused at the pass")

func test_kitchen_expiry() -> void:
	var k := KitchenRules.new(3)
	k.step(0.1)
	check(k.tickets.size() == 1 and k.tickets[0].dish == "knockout", "first ticket is a Knockout Burger")
	for i in int(Tune.TICKET_PATIENCE * 10) + 5:
		k.step(0.1)
	check(k.missed >= 1, "an ignored ticket walks out")

## Duff's playtest (Dec 18): SERVED 10 / WALKED 0 with 0:03 left and the clock still running.
## Once every customer is served and no more can come, the round ends and the time left pays a bonus.
func _late_round(seed_value: int) -> KitchenRules:
	var k := KitchenRules.new(seed_value)
	k.step(0.1)  # the first ticket (a Knockout Burger) arrives
	k.next_ticket_in = 9999.0
	k.time = k.length - Tune.LAST_TICKET_BEFORE_END + 1.4  # past the last ticket: 23.6 s left
	return k

func _serve_knockout(k: KitchenRules) -> void:
	k.held = "plate"
	k.held_plate = ["bun", "patty"]
	k.chef = k._reach_point(k.stations.pass.pos)
	k.interact()

func test_kitchen_all_served_ends_early() -> void:
	var k := _late_round(3)
	check(k.tickets.size() == 1 and not k.done(), "early end: a customer still waiting keeps the round going")
	k.step(1.0)
	check(not k.done() and not k.ended_early, "early end: nothing changes while an order is open")
	_serve_knockout(k)
	check(k.served == 1 and k.missed == 0 and k.tickets.is_empty(), "early end: the last customer is served")
	var left := k.length - k.time
	check(k.done() and k.ended_early, "early end: everyone served ends the round at once")
	check(k.time_bonus_seconds() == int(floor(left)), "early end: the bonus counts the whole seconds left (%d)" % k.time_bonus_seconds())
	var t := k.time
	k.step(1.0)
	check(k.time == t, "early end: the clock stops when the round ends")
	# Last customer served with 0.4 s left: the round still ends early, but no whole second is left to pay.
	var close := _late_round(3)
	close.time = close.length - 0.4
	_serve_knockout(close)
	check(close.done() and close.ended_early and close.time_bonus_seconds() == 0
		and Economy.pay("A", 1.0, 0.0, Economy.time_bonus(close.time_bonus_seconds())).bonus == 0.0,
		"early end: 0.4 s left ends the round with a $0 bonus")
	# Before the last ticket time, an empty rail is just a lull: more customers are coming.
	var lull := KitchenRules.new(3)
	lull.step(0.1)
	_serve_knockout(lull)
	lull.step(0.1)
	check(not lull.done() and not lull.ended_early, "early end: an empty rail mid-shift is a lull, not the end")
	# Someone walked out: not every customer was served, so the clock runs out as before.
	var walked := _late_round(3)
	walked.missed = 1
	_serve_knockout(walked)
	walked.step(0.1)
	check(not walked.done() and walked.time_bonus_seconds() == 0, "early end: a walk-out means not everyone was served")
	# The bonus is money, paid with the shift.
	var p := Economy.pay("A", 1.0, 0.0, Economy.time_bonus(3))
	check(is_equal_approx(p.bonus, 3 * Tune.TIME_BONUS_PER_SECOND)
		and is_equal_approx(p.total, (Tune.WAGE + Tune.GRADE_WAGE_PREMIUM["A"]) * Tune.SHIFT_HOURS + Tune.TIPS["A"] + 3 * Tune.TIME_BONUS_PER_SECOND),
		"early end: pay = wage + tips + time bonus")
	check(Economy.pay("A").bonus == 0.0, "early end: no early finish, no bonus")

## Duff's ruling (Dec 18 ~10:30 CT, relayed by Torque on #39): cap the bonus at $10, pay it straight
## into Octavia's jar (milestones still count, no double payment), and always show the row, even at $0.
func test_time_bonus_owner_rules() -> void:
	check(is_equal_approx(Economy.time_bonus(19), 9.5), "time bonus: 19 s pays $9.50 (under the cap)")
	for secs in [20, 24, 25]:
		check(is_equal_approx(Economy.time_bonus(secs), Tune.TIME_BONUS_CAP) and Tune.TIME_BONUS_CAP == 10.0,
			"time bonus: %d s pays the $10 cap" % secs)
	var g = load("res://scripts/game.gd").new()
	g.meta_path = "user://test_meta.json"
	g.save_path = "user://test_bonus_save.json"
	g.new_game()
	var cash: float = g.cash
	var fund: float = g.fund
	var p: Dictionary = g.get_paid("A", Economy.time_bonus(3))
	check(is_equal_approx(g.cash - cash, p.wage + p.tips) and is_equal_approx(g.fund - fund, 1.5),
		"time bonus: a 3.4 s finish puts $1.50 in the jar and only wage + tips in cash")
	check(is_equal_approx(p.total, p.wage + p.tips + 1.5), "time bonus: the card total still adds all three")
	# A bonus that crosses a milestone fires it once, through the jar's milestone path.
	g.fund = 99.0
	var p2: Dictionary = g.get_paid("A", 2.0)
	check(g.milestones.count(100) == 1 and g.pending_moments.has(100) and p2.get("crossed", []) == [100],
		"time bonus: crossing $100 in the jar fires that milestone once")
	g.get_paid("A", 2.0)
	check(g.milestones.count(100) == 1, "time bonus: a milestone already given is not given again")
	check(Economy.pay_line(Economy.pay("A")) == "Wage %s + tips %s + time bonus $0 = %s" % [
		Economy.money((Tune.WAGE + Tune.GRADE_WAGE_PREMIUM["A"]) * Tune.SHIFT_HOURS), Economy.money(Tune.TIPS["A"]),
		Economy.money((Tune.WAGE + Tune.GRADE_WAGE_PREMIUM["A"]) * Tune.SHIFT_HOURS + Tune.TIPS["A"])],
		"time bonus: the card row shows even at $0")

func _fight(seed_value: int, use_bot: bool) -> FightRules:
	var f := FightRules.new([
		{"name": "A", "model": "sendback", "pos": Vector2(3, 0), "hp": 55.0},
		{"name": "B", "model": "coupon", "pos": Vector2(4, 1.5), "hp": 45.0},
		{"name": "C", "model": "camper", "pos": Vector2(4.5, -1.5), "hp": 45.0},
	], [{"kind": "lid", "name": "Trash can lid", "pos": Vector2(-2.6, -1.2)}], 0, seed_value)
	var dt := 1.0 / 30.0
	while f.result == "" and f.time < 180:
		var inp := Bots.fight(f) if use_bot else {"move": Vector2.ZERO, "action": ""}
		_act(f, inp)
	return f

func _act(f: FightRules, inp: Dictionary) -> void:
	match inp.action:
		"light": f.light()
		"heavy": f.heavy()
		"dodge": f.dodge(inp.move)
		"grab": f.grab()
		"finisher": f.finisher()
		"tag": f.tag_in()
	f.step(1.0 / 30.0, inp.move if inp.action == "" else Vector2.ZERO)

func _run_fight(enc_id: String, strength: int, moves: Array, seed_value: int) -> FightRules:
	var e := Encounters.get_fight(enc_id)
	var f := FightRules.new(e.foes, e.weapons, strength, seed_value, moves, e.madison)
	while f.result == "" and f.time < 240:
		_act(f, Bots.fight(f))
	return f

func _one(foe_hp := 300.0, at := Vector2(-3.6, 0)) -> Array:
	return [{"name": "A", "model": "sendback", "pos": at, "hp": foe_hp}]

func _swing_once(f: FightRules) -> void:
	for i in 25:
		f.step(1.0 / 30.0)

func test_m2_counter() -> void:
	var Counter = load("res://tests/counter_rules.gd")
	var f := FightRules.new(_one(), [], 0, 1, ["counter"])
	f.foes[0].cool = 99.0
	check(f.light_name() == "LIGHT", "no counter before a dodge")
	f.dodge(Vector2(-1, 0))
	for i in 14:
		f.step(1.0 / 30.0)
	f.foes[0].pos = f.duff.pos + Vector2(1, 0)
	check(f.light_name() == "LIGHT", "nor after one that nobody swung at")
	f.duff.state = "idle"
	Counter.wind_up(f, 0, f.duff.pos + Vector2(1, 0), .2)
	f.dodge(Vector2(-1, 0))
	Counter.rolled(f)
	check(f.light_name() == "COUNTER", "right after he dodges a swing, LIGHT becomes COUNTER")
	var hp: float = f.foes[0].hp
	f.light()
	_swing_once(f)
	check(hp - f.foes[0].hp >= Tune.COUNTER_DMG, "the counter hits for COUNTER_DMG")
	var g := FightRules.new(_one(), [], 0, 1, [])
	g.dodge(Vector2(-1, 0))
	for i in 14:
		g.step(1.0 / 30.0)
	check(g.light_name() == "LIGHT", "no counter until Sonny teaches it")

func test_m2_haymaker_and_sweep() -> void:
	var f := FightRules.new(_one(), [], 0, 1, ["haymaker"])
	f.foes[0].cool = 99.0
	for n in 2:
		f.foes[0].state = "approach"
		f.foes[0].pos = f.duff.pos + Vector2(1, 0)
		f.light()
		for i in 11:
			f.step(1.0 / 30.0)
	check(f.heavy_name() == "HAYMAKER", "LIGHT, LIGHT then HEAVY is a haymaker")
	f.foes[0].state = "approach"
	f.foes[0].pos = f.duff.pos + Vector2(1, 0)
	var hp: float = f.foes[0].hp
	f.heavy()
	_swing_once(f)
	check(hp - f.foes[0].hp >= Tune.HAYMAKER_DMG and f.foes[0].state == "down", "the haymaker lands and launches")
	var two := [{"name": "A", "model": "x", "pos": Vector2(-3.4, 0), "hp": 300.0}, {"name": "B", "model": "x", "pos": Vector2(-5.6, 0.2), "hp": 300.0}]
	var g := FightRules.new(two, [], 0, 1, ["sweep"])
	for fo in g.foes:
		fo.cool = 99.0
	check(g.heavy_name() == "SWEEP", "two foes close = SWEEP")
	g.heavy()
	_swing_once(g)
	check(g.foes[0].hp < 300.0 and g.foes[1].hp < 300.0, "the sweep hits in front and behind")

func test_m2_weapons() -> void:
	var f := FightRules.new([{"name": "A", "model": "x", "pos": Vector2(-3.6, 0), "hp": 500.0},
		{"name": "B", "model": "x", "pos": Vector2(-3.0, 1.6), "hp": 500.0}],
		[{"kind": "monitor", "pos": Vector2(-4.5, 0.4)}], 0, 1)
	for fo in f.foes:
		fo.cool = 99.0
	check(f.grab() and f.duff.weapon.kind == "monitor", "grab the baby monitor")
	f.light()
	_swing_once(f)
	check(f.foes[1].state == "hurt", "the baby monitor's screech stuns a foe it didn't hit")
	var c := FightRules.new(_one(500.0), [{"kind": "chair", "pos": Vector2(-4.5, 0.4)}], 0, 1)
	c.foes[0].cool = 99.0
	c.grab()
	c.light()
	_swing_once(c)
	check(c.foes[0].state == "down", "a chair knocks down even on a jab")
	check(Tune.WEAPONS.pan.uses > Tune.WEAPONS.chair.uses and Tune.WEAPONS.chair.mult > Tune.WEAPONS.pan.mult,
		"the chair hits hardest and breaks soonest")

func test_m2_finisher_names() -> void:
	var f := FightRules.new(_one(), [{"kind": "pan", "pos": Vector2(-4.5, 0.4)}], 0, 1, [], true)
	check(f.finisher_name() == "RED RIGHT HAND", "bare-handed finisher is the Red Right Hand")
	f.grab()
	check(f.finisher_name() == "PAN-DEMONIUM", "a pan in hand changes the finisher")
	f.duff.heat = 100.0
	f.foes[0].cool = 99.0
	f.finisher()
	for i in 40:
		f.step(1.0 / 30.0)
	check(f.duff.weapon.is_empty(), "a weapon finisher spends the weapon")
	f.duff.tag = 100.0
	f.tag_in()
	check(f.finisher_name() == "TAG TEAM", "with Madison in, the finisher is TAG TEAM")

func test_m2_madison() -> void:
	var f := FightRules.new(_one(), [], 0, 1, [], true)
	check(not f.can_tag() and f.duff.tag == Tune.TAG_START, "TAG starts part full at home, not ready")
	for i in int((100.0 - Tune.TAG_START) / Tune.TAG_PER_SEC * 30) + 5:
		f.foes[0].cool = 99.0
		f.foes[0].state = "circle"
		f.step(1.0 / 30.0)
	check(f.can_tag(), "the TAG meter fills over the fight")
	f.foes[0].pos = f.duff.pos + Vector2(1.5, 0)
	check(f.tag_in() and not f.ally.is_empty(), "Madison tags in")
	check(f.foes[0].state == "hurt", "her entrance glare stuns the foe")
	var hp: float = f.foes[0].hp
	for i in 150:
		f.step(1.0 / 30.0)
	check(f.foes[0].hp < hp, "Madison lands hits on her own")
	for i in int(Tune.ALLY_TIME * 30):
		f.step(1.0 / 30.0)
	check(f.ally.is_empty() and not f.can_tag(), "she tags back out and only comes once a fight")
	var g := FightRules.new(_one(), [], 0, 1, [], false)
	g.duff.tag = 100.0
	check(not g.can_tag(), "no Madison away from home")

func test_m2_group_of_five() -> void:
	var wins := 0
	for s in range(1, 11):
		if _run_fight("dine_dash", 1, ["counter", "haymaker", "sweep"], s).result == "win":
			wins += 1
	check(wins >= 7, "a decent player beats the five dine-and-dashers most nights (%d/10)" % wins)
	var e := Encounters.get_fight("dine_dash")
	check(e.foes.size() == 5, "dine and dash is a group of five")
	var p := 0
	for s in range(1, 11):
		if _run_fight("porch_pirate", 1, ["counter"], s).result == "win":
			p += 1
	check(p >= 8, "the porch pirates, with Madison, are beatable (%d/10)" % p)

func test_m2_drill() -> void:
	var d := DrillRules.new(5)
	while not d.done():
		var c := d.current()
		if c != "" and d.t > .3:
			d.press(c)
		d.step(1.0 / 30.0)
	check(d.hits == Tune.DRILL_COUNT and d.passed(), "hitting every call passes Sonny's drill")
	var idle := DrillRules.new(5)
	while not idle.done():
		idle.step(1.0 / 30.0)
	check(idle.misses == Tune.DRILL_COUNT and not idle.passed(), "standing there fails it")
	var wrong := DrillRules.new(5)
	while wrong.current() == "":
		wrong.step(1.0 / 30.0)
	var bad := "dodge" if wrong.current() != "dodge" else "light"
	check(wrong.press(bad) == "miss", "the wrong button is a miss")

func test_m2_moves_and_plan() -> void:
	check(Moves.next_teachable([], 0).id == "counter", "Sonny teaches the counter first")
	check(Moves.next_teachable(["counter"], 0).is_empty(), "the haymaker waits for Strength 1")
	check(Moves.next_teachable(["counter"], 1).id == "haymaker", "Strength 1 unlocks the haymaker")
	check(Encounters.plan(1).after_shift == "bus_stop" and not Encounters.plan(1).has("morning"), "day 1: the bus stop fight")
	var p2 := Encounters.plan(2)
	check(p2.morning == "bus_seat" and p2.after_shift == "dine_dash" and p2.evening == "porch_pirate", "day 2: three fights from three parts of life")
	check(Encounters.plan(9, 42) == Encounters.plan(9, 42), "later days come from the run's seed")

func test_fight_bot_wins() -> void:
	var wins := 0
	var events_seen := {}
	for s in range(1, 11):
		var f := _fight(s, true)
		if f.result == "win":
			wins += 1
	check(wins >= 8, "a decent player beats three foes most nights (%d/10)" % wins)
	var idle := _fight(1, false)
	check(idle.result == "lose", "standing still loses")

func test_fight_dodge_iframes() -> void:
	var f := FightRules.new([{"name": "A", "model": "sendback", "pos": Vector2(-3.4, 0), "hp": 50.0}], [], 0, 1)
	f.foes[0].cool = 0.0
	f.step(1.0 / 30.0)
	check(f.foes[0].state == "windup", "a foe in reach winds up first (telegraph)")
	while f.foes[0].t > .1:
		f.step(1.0 / 30.0)
	f.dodge(Vector2(1, 0))  # roll through him: only the i-frames can save Duff
	var hp: float = f.duff.hp
	for i in 10:
		f.step(1.0 / 30.0)
	check(f.duff.hp == hp, "a dodge roll's i-frames beat the swing")

func test_fight_weapon_breaks() -> void:
	var f := FightRules.new([{"name": "A", "model": "sendback", "pos": Vector2(-3.6, 0), "hp": 500.0}],
		[{"kind": "lid", "name": "Trash can lid", "pos": Vector2(-4.5, 0.5)}], 0, 1)
	f.foes[0].cool = 99.0
	check(f.grab(), "grab the lid in reach")
	var swings := 0
	var broke := false
	while swings < 10 and not broke:
		f.foes[0].state = "approach"
		f.foes[0].pos = f.duff.pos + Vector2(1.0, 0)
		f.light()
		for i in 15:
			f.step(1.0 / 30.0)
		swings += 1
		broke = f.duff.weapon.is_empty()
	check(broke and swings == Tune.WEAPONS.lid.uses, "the lid breaks after its uses run out")
	check(500.0 - f.foes[0].hp > Tune.LIGHT_DMG * Tune.WEAPONS.lid.uses, "a weapon hits harder than fists")

func test_fight_finisher_needs_heat() -> void:
	var f := FightRules.new([{"name": "A", "model": "sendback", "pos": Vector2(-3.6, 0), "hp": 200.0}], [], 0, 1)
	f.foes[0].cool = 99.0
	check(not f.finisher(), "no finisher on an empty heat meter")
	f.duff.heat = 100.0
	check(f.finisher_target() == 0 and f.finisher(), "full heat + a foe in reach = finisher")
	for i in 40:
		f.step(1.0 / 30.0)
	check(200.0 - f.foes[0].hp >= Tune.FINISH_DMG, "the finisher lands its damage")

func test_fight_attacker_cap() -> void:
	var foes := []
	for i in 5:
		foes.append({"name": str(i), "model": "coupon", "pos": Vector2(-3.4 + i * .2, (i - 2) * .3), "hp": 50.0})
	var f := FightRules.new(foes, [], 0, 1)
	var most := 0
	for i in 150:
		f.step(1.0 / 30.0)
		most = maxi(most, f.foes.filter(func(x): return x.state in ["windup", "strike"]).size())
	check(most <= Tune.MAX_ATTACKERS, "never more than MAX_ATTACKERS swinging at once (saw %d)" % most)

func test_game_day_and_save() -> void:
	var g = load("res://scripts/game.gd").new()
	g.meta_path = "user://test_meta.json"
	g.save_path = "user://test_save.json"
	g.new_game()
	g.set_slot("shift")
	g.pay_bus()
	check(is_equal_approx(g.cash, Tune.START_CASH - Tune.BUS_FARE), "bus fare comes out of cash")
	g.get_paid("B")
	var had: float = g.cash
	g.fight_over(false)
	check(is_equal_approx(g.cash, had - Economy.round_money(had * .25)) and is_equal_approx(g.fund, Tune.START_FUND) and g.strength == 0, "losing a fight costs a quarter of the cash on him, and nothing out of the jar")
	var crossed: Array = g.deposit(50)
	check(crossed == [100] and g.perks.has("bus_pass") and g.quests.has("brittanys_big_idea"),
		"$100 milestone gives a perk and unlocks a quest")
	var before_day: int = g.day
	var due: float = g.bills_total()
	var s: Dictionary = g.end_day()
	check(g.day == before_day + 1 and g.slot == "morning", "night moves the calendar to the next morning")
	check(is_equal_approx(s.paid, due) and absf(due - Economy.bills_total()) <= Economy.bills_total() * Tune.PRICE_SWING + 3,
		"bills paid at night (this run's prices)")
	var h = load("res://scripts/game.gd").new()
	h.meta_path = "user://test_meta.json"
	h.save_path = "user://test_save.json"
	check(h.load_game() and h.day == g.day and is_equal_approx(h.fund, g.fund) and h.perks == g.perks
		and h.milestones == [100], "save/load keeps day, fund, perks and milestones")
	g.cash = 5.0
	g.end_day()
	check(g.owed > 0 and g.cash == 0.0, "short on bills: the rest carries over as owed")
	g.delete_save()
	g.free()
	h.free()

func test_m3_family() -> void:
	check(Family.event_for(7, 0, []).id == "birthday", "Octavia's first birthday lands on day 7 (she's 12 months)")
	var seen := [Family.event_key(Family.event_for(7, 0, []), 7)]
	check(Family.event_for(8, 0, seen).id == "first_steps", "first steps come the day after the birthday")
	check(Family.event_for(19, 0, seen).id == "birthday", "she has a birthday every year")
	check(Family.event_key(Family.event_for(19, 0, seen), 19) != seen[0], "each birthday is its own event")
	var nov := 0
	for d in range(1, 30):
		if Cal.MONTHS[Cal.month(d)] == "Nov":
			nov = d
			break
	check(Family.event_for(nov, 0, ["first_steps", "first_word"]).id == "thanksgiving", "November brings Thanksgiving")
	var jun := 4
	check(Family.event_for(jun, 0, []).is_empty() and Family.event_for(jun, 3, []).id == "anniversary",
		"date night with Madison needs bond 3")
	check(Family.today(1, 5).id == "normal" and Family.today(2, 5).id == "normal", "the first two days are plain")
	check(Family.today(40, 5) == Family.today(40, 5), "random days repeat for the same run")
	var kinds := {}
	for d in range(3, 200):
		kinds[Family.today(d, 77).id] = true
	check(kinds.size() >= 7, "a run sees most kinds of day (%d kinds)" % kinds.size())
	var differ := 0
	for d in range(3, 60):
		if Family.today(d, 1).id != Family.today(d, 2).id:
			differ += 1
	check(differ > 20, "two runs get different days (%d of 57 differ)" % differ)
	check(Economy.bills_total(1) == 35.0 and Economy.bills_total(160) > Economy.bills_total(1), "bills grow as she does")
	check(Economy.bills_total(5, {"mods": {"bills": 8}}) == Economy.bills_total(5) + 8, "a rent-hike day adds to tonight's bills")
	check(Economy.pay("A", 1.5).tips == roundf(Tune.TIPS["A"] * 1.5), "big tippers multiply tips")
	var g = load("res://scripts/game.gd").new()
	g.meta_path = "user://test_meta.json"
	g.save_path = "user://test_save3.json"
	g.new_game()
	g.debug_jump(7)
	var e: Dictionary = g.family_event()
	var fund_before: float = g.fund
	g.choose_family(e, 1)
	check(g.fund == fund_before + 10 and g.family == 1, "a family choice has its effects (cupcake + $10 in the jar)")
	check(g.family_event().is_empty(), "the same event doesn't come twice in a day")
	var h = load("res://scripts/game.gd").new()
	h.meta_path = "user://test_meta.json"
	h.save_path = "user://test_save3.json"
	check(h.load_game() and h.events_seen == g.events_seen and h.run_seed == g.run_seed, "the save keeps family events and the run seed")
	g.delete_save()
	g.free()
	h.free()

func _fresh(path: String):
	var g = load("res://scripts/game.gd").new()
	g.meta_path = "user://test_meta.json"
	g.save_path = path
	g.new_game()
	return g

## The small breaks counted on Dec 23 (wrr/next-version.md): a landlord who keeps writing after he's beaten, and
## fights a choice walks into that never said how they went.
func test_small_breaks() -> void:
	var g = _fresh("user://test_save_breaks.json")
	g.day = 3
	while Family.today(g.day, g.run_seed).id != "rent_hike":
		g.day += 1
	check(g.today().id == "rent_hike", "the landlord writes on day %d" % g.day)
	g.quest_state["the_landlord"] = {"step": 2, "next_day": 0}
	check(g.today().id == "rent_hike", "he still writes while he's up on his roof")
	var with_note: float = g.bills_total()
	g.quest_state["the_landlord"] = {"step": 3, "next_day": 0}
	var without: float = g.bills_total()
	check(g.today().id == "normal" and is_equal_approx(with_note - without, roundf(8.0 * g.price_mult())), "no more landlord notes, or their extra bill, once he's beaten (%s, %.2f)" % [g.today().id, with_note - without])
	g.quest_state["the_landlord"] = {"step": 4, "next_day": 0}
	check(g.today().id == "normal", "nor after the deed")
	g.free()
	var silent := []
	var told := 0
	for q in Quests.data().quests:
		for st in q.steps:
			for o in st.get("choice", {}).get("options", []):
				for out in o.get("outcomes", [o]):
					if not out.has("fight"):
						continue
					for how in ["won", "lost"]:
						var pages: Array = Quests.fight_pages(out, how == "won")
						told += 1
						if pages.is_empty() or str(pages[0].get("body", "")).length() < 20 or str(pages[0].body).length() > 130:
							silent.append("%s, %s: %s" % [q.name, st.title, how])
	var says := {  # each result beside the outcome it belongs to: the right one, not just any one
		"IT DID NOT WORK": ["agree to call it even", "can't get their money back"], "TO THE CURB": ["stopped asking you", "You're down twenty bucks"],
		"DOWNLINE": ["Everybody limps home", "You go down in a puddle"], "NO": ["lid won't close", "They leave you out by the bags"]}
	var wrong := []
	for q in Quests.data().quests:
		for st in q.steps:
			for o in st.get("choice", {}).get("options", []):
				for out in o.get("outcomes", [o]):
					if out.has("fight"):
						var pair: Array = says.get(out.pages[0].title, ["(no such outcome)", "(no such outcome)"])
						for i in 2:
							if not pair[i] in str((Quests.fight_pages(out, i == 0) + [{}])[0].get("body", "")):
								wrong.append([out.pages[0].title, ["won", "lost"][i]])
	check(wrong.is_empty(), "each of them says the result that belongs to it %s" % [wrong])
	check(told == 8 and silent.is_empty(), "every fight a choice walks into says how it went, won or lost (%d) %s" % [told, silent])

func test_m4_quests() -> void:
	var g = _fresh("user://test_save4.json")
	check(Quests.board(g).is_empty(), "no quests on the board before the jar's first milestone")
	g.cash = 100.0
	g.deposit(50)
	var b := Quests.board(g)
	check(b.size() == 1 and b[0].quest.id == "brittanys_big_idea" and b[0].blocked == "", "$100 opens Brittany's Big Idea downtown")
	var lines: Array = g.finish_step("brittanys_big_idea", {"fund": 70})
	check(int(g.quest_state.brittanys_big_idea.step) == 1 and g.fund == 182.0, "finishing a step pays out and moves the quest on")
	check(Quests.board(g)[0].blocked.begins_with("back in"), "the next scheme waits a few days")
	g.cash = 400.0
	g.deposit(350)
	check(g.districts.has("eastside") and g.quests.has("the_league") and g.quests.has("coupon_wars") and g.quests.has("daycare_waitlist"),
		"$500 opens Eastside and its three quests")
	check(g.perks.has("hand_wraps"), "$500 also hands over Sonny's wraps")
	var o := {"outcomes": [{"weight": 1, "reward": {"fund": 1}}, {"weight": 1, "fight": "scheme_brawl"}]}
	check(Quests.outcome(o, 9) == Quests.outcome(o, 9), "a scheme's outcome repeats for the same run")
	var hits := {}
	for i in 40:
		hits[Quests.outcome(o, i).has("fight")] = true
	check(hits.size() == 2, "schemes sometimes pay and sometimes end in a brawl")
	g.quest_state["the_league"] = {"step": 3, "next_day": 0}
	g.debug_jump(8)
	var title: Dictionary = Quests.board(g).filter(func(e): return e.quest.id == "the_league")[0]
	check(title.blocked == "only on Octavia's birthday", "the title fight waits for Octavia's birthday")
	g.debug_jump(19)
	title = Quests.board(g).filter(func(e): return e.quest.id == "the_league")[0]
	check(title.blocked == "", "on her birthday the title fight is on")
	g.debug_jump(60)
	var dc: Dictionary = Quests.board(g).filter(func(e): return e.quest.id == "daycare_waitlist")[0]
	check(dc.blocked == "", "the daycare waitlist stays open for late savers (Duff, Dec 18)")
	g.districts.append("uptown")
	g.quests.append("cutest_baby_pageant")
	var pg: Dictionary = Quests.board(g).filter(func(e): return e.quest.id == "cutest_baby_pageant")[0]
	check(pg.blocked == "", "the pageant stays open for late savers (Duff, Dec 18)")
	var before: float = g.fund
	var crossed: Array = g.deposit_gift(1000.0)
	check(crossed.has(1000) and g.perks.has("good_shoes"), "a quest payout can cross a milestone too")
	g.perks.append("daycare")
	var cash: float = g.cash  # some runs have a day 61 that pays or costs a little by itself
	g.debug_jump(61)
	g.start_day()
	var without: float = g.bills_total()
	g.perks.erase("daycare")
	var diff: float = without - g.bills_total()
	g.perks.append("daycare")
	check(is_equal_approx(g.cash, cash + Tune.DAYCARE_INCOME + Family.mod(g.today(), "cash", 0.0)) and diff == Tune.DAYCARE_BILL,
		"daycare: Madison's pay each morning, a little more in the bills")
	var plain := FightRules.new(_one(), [], 0, 1)
	var wrapped := FightRules.new(_one(), [], 0, 1, [], false, 1.0, ["hand_wraps"])
	for f in [plain, wrapped]:
		f.foes[0].cool = 99.0
		f.light()
		_swing_once(f)
	check(300.0 - wrapped.foes[0].hp > 300.0 - plain.foes[0].hp, "Sonny's wraps add damage")
	var h = load("res://scripts/game.gd").new()
	h.meta_path = "user://test_meta.json"
	h.save_path = "user://test_save4.json"
	check(h.load_game() and h.quest_state == g.quest_state and h.districts == g.districts and h.flags == g.flags,
		"the save keeps quests, districts and flags")
	g.delete_save()
	g.free()
	h.free()
	var won := {}
	for enc in ["league_title", "coupon_queen", "daycare_director", "league_3", "coupon_lot"]:
		var w := 0
		for sd in range(1, 9):
			var e := Encounters.get_fight(enc)
			var f := FightRules.new(e.foes, e.weapons, 5, sd, ["counter", "haymaker", "sweep"], e.madison, 1.0, ["hand_wraps"])
			while f.result == "" and f.time < 240:
				_act(f, Bots.fight(f))
			if f.result == "win":
				w += 1
		won[enc] = w
	print("  quest fight wins /8: ", won)
	check(won.values().all(func(x): return x >= 5), "quest bosses are beatable at Strength 5 with the moves")
	var missing := []
	for q in Quests.data().quests:
		for st in q.steps:
			for enc in [st.get("fight", "")] + _choice_fights(st):
				if enc != "" and not Encounters.exists(enc):
					missing.append(enc)
	check(missing.is_empty(), "every quest fight exists %s" % [missing])

func test_m5() -> void:
	## The 14 core quests by id; side quests add to the total (each side quest's own test checks it's in),
	## so two side-quest PRs landing together don't break a fixed count.
	var ids := []
	for q in Quests.data().quests:
		ids.append(q.id)
	var core := ["brittanys_big_idea", "the_league", "coupon_wars", "daycare_waitlist", "no_sleep", "the_rival", "grandmas_recipe",
		"the_inspector", "the_debt", "gentrified", "cutest_baby_pageant", "the_landlord", "garage_sale_gauntlet", "gig_night"]
	var missing := core.filter(func(i): return not ids.has(i))
	check(missing.is_empty() and ids.size() >= core.size(), "all 14 core quests are in, %d in all %s" % [ids.size(), missing])
	var g = _fresh("user://test_save5.json")
	g.debug_jump(2)
	g.start_day()
	check(g.quests.has("no_sleep"), "No Sleep opens on day 2 while Octavia's little")
	g.debug_jump(12)
	g.start_day()
	check(g.quests.has("the_debt"), "The Debt opens on day 12")
	g.owed = 40.0
	g.give({"clear_owed": 1})
	check(g.owed == 0.0, "beating a debt collector clears what's owed")
	g.cash = 6000.0
	g.deposit(5000)
	for dist in ["eastside", "uptown", "oldtown", "strip"]:
		check(g.districts.has(dist), "the jar's milestones open %s" % dist)
	for qid in ["gentrified", "cutest_baby_pageant", "the_rival", "the_landlord", "garage_sale_gauntlet", "the_inspector", "gig_night"]:
		check(g.quests.has(qid), "%s is open by $5,000" % qid)
	var bills: float = g.bills_total()
	g.perks.append("no_rent")
	check(g.bills_total() == bills - roundf(Economy.bills(g.day)[0].amount * g.price_mult()) + roundf(Tune.UPKEEP * g.price_mult()), "owning your building ends rent")
	check(Endings.pick(["kept_block", "rival_partner", "league_champ"]).id == "ninth_round_ours", "keep the block + partner with Vic = The Ninth Round is ours")
	check(Endings.pick(["league_champ"]).id == "champion_dad", "the belt alone = Champion Dad")
	check(Endings.pick(["sold_out"]).id == "sold_out" and Endings.pick([]).id == "just_dad", "selling out and the default ending")
	check(Endings.fund_tier(30000)[1] == "A FULL RIDE" and Endings.fund_tier(100)[1].begins_with("SHE GOT"), "the jar's tier at the credits")
	check(Economy.bump_grade("B", true) == "A" and Economy.bump_grade("A+", true) == "A+" and Economy.bump_grade("C", false) == "C",
		"Grandma's recipe bumps the cook-off a grade")
	check(Economy.grade_at_least("A", "B") and not Economy.grade_at_least("C", "B"), "cook-off needs a B")
	var endings_reachable := {}
	for q in Quests.data().quests:
		for st in q.steps:
			for o in st.get("choice", {}).get("options", []):
				var f = o.get("reward", {}).get("flag", o.get("flag", ""))
				if f != "":
					endings_reachable[f] = true
			for k in ["win", "reward"]:
				var r = st.get(k, {})
				if typeof(r) == TYPE_DICTIONARY:
					var f2 = r.get("reward", r).get("flag", "")
					if f2 != "":
						endings_reachable[f2] = true
	var unreachable := []
	for e in Endings.data().endings:
		for f in e.flags:
			if not endings_reachable.has(f):
				unreachable.append(f)
	check(unreachable.is_empty(), "every ending's flags can be earned in a quest %s" % [unreachable])
	check(Cal.college_day() == 211 and Cal.stage(211) == "college", "the credits day is Octavia's first day of college")
	var won := {}
	for enc in ["nosleep_boss", "rival_cookoff", "inspector_boss", "debt_boss", "gent_ceo", "landlord_boss", "gig_boss", "pageant_finals"]:
		var w := 0
		for sd in range(1, 7):
			var e := Encounters.get_fight(enc)
			var f := FightRules.new(e.foes, e.weapons, 10, sd, ["counter", "haymaker", "sweep"], e.madison, 1.0, ["hand_wraps"])
			while f.result == "" and f.time < 240:
				_act(f, Bots.fight(f))
			if f.result == "win":
				w += 1
		won[enc] = w
	print("  M5 boss wins /6: ", won)
	check(won.values().all(func(x): return x >= 4), "the M5 bosses are beatable at Strength 10")
	g.delete_save()
	g.free()

func test_m6() -> void:
	var g = _fresh("user://test_save6.json")
	var p1: float = g.fight_power()
	g.debug_jump(150)
	check(g.fight_power() > p1 * 1.5, "the town hits harder as the calendar runs (%.2f -> %.2f)" % [p1, g.fight_power()])
	g.ng_level = 1
	check(g.fight_power() > 1.3 * (1.0 + 150.0 / Tune.CALENDAR_HARDER), "New Game+ hits harder again")
	var mults := {}
	for sd in [1, 2, 3, 4, 5, 6, 7, 8]:
		g.run_seed = sd
		var m: float = g.price_mult()
		check(m >= 1.0 - Tune.PRICE_SWING and m <= 1.0 + Tune.PRICE_SWING, "run %d prices stay within the swing (%.3f)" % [sd, m]) if sd == 1 else null
		mults[snappedf(m, .001)] = true
	check(mults.size() >= 6, "each run shuffles prices (%d different)" % mults.size())
	var a := FightRules.new(_one(1000.0), [], 30, 1)
	var b := FightRules.new(_one(1000.0), [], 300, 1)
	check(b._strength_dmg() > a._strength_dmg() and b._strength_dmg() < Tune.STRENGTH_QUICK * Tune.STRENGTH_DMG + Tune.STRENGTH_MORE, "Strength always adds something, slower and slower (%.1f at 30, %.1f at 300)" % [a._strength_dmg(), b._strength_dmg()])
	# New Game+ keeps moves and Strength
	var saved_meta: Dictionary = g.meta.duplicate(true)
	g.moves = ["counter", "haymaker"]
	g.strength = 12
	g.fund = 9000.0
	g.ng_level = 0
	g.record_finish("champion_dad")
	check(g.can_new_game_plus() and Array(g.meta.endings).has("champion_dad"), "finishing records the ending for New Game+")
	g.new_game_plus()
	check(g.day == 1 and g.fund == Tune.START_FUND and g.moves == ["counter", "haymaker"] and g.strength == 12 and g.ng_level == 1,
		"New Game+: day 1 and a fresh jar, but the moves and Strength stay")
	g.meta = saved_meta
	g.save_meta()
	# hard late fight: the moves and Strength you built keep Duff standing longer
	var late_w := 0
	var late_hp := 0.0
	var fresh_hp := 0.0
	var late_t := 0.0
	var fresh_t := 0.0
	for sd in range(1, 9):
		var e := Encounters.get_fight("dine_dash")
		var f := FightRules.new(e.foes, e.weapons, 25, sd, ["counter", "haymaker", "sweep"], false, 1.0 + 150.0 / Tune.CALENDAR_HARDER, ["hand_wraps", "good_shoes"], {"ramp": 1.0, "tough": Tune.tough(150)})
		while f.result == "" and f.time < 240:
			_act(f, Bots.fight(f, .4))
		late_w += 1 if f.result == "win" else 0
		late_hp += f.duff.hp / 8.0
		late_t += f.time / 8.0
		var f2 := FightRules.new(e.foes, e.weapons, 0, sd, [], false, 1.0 + 150.0 / Tune.CALENDAR_HARDER, [], {"ramp": 1.0, "tough": Tune.tough(150)})
		while f2.result == "" and f2.time < 240:
			_act(f2, Bots.fight(f2, .4))
		fresh_hp += f2.duff.hp / 8.0
		fresh_t += f2.time / 8.0
	print("  day-150 dine-and-dash: built-up Duff wins %d/8 with %.0f HP left in %.0f s, a fresh Duff %.0f in %.0f s" % [late_w, late_hp, late_t, fresh_hp, fresh_t])
	check(late_w >= 6 and late_hp > fresh_hp and late_t < fresh_t * .9, "late fights reward the moves and Strength you built")
	# money over a whole run: a B-grade cook saving what's spare lands in the 'most of it' range
	var sim = _fresh("user://test_save6b.json")
	for d in range(1, Cal.college_day()):
		sim.start_day()
		sim.pay_bus()
		sim.get_paid("B")
		sim.deposit(maxf(0.0, sim.cash - sim.bills_total() - Economy.bus_fare(sim.perks) - 5.0))
		sim.end_day()
	print("  B-grade saver at the credits: jar %s, day %d" % [Economy.money(sim.fund), sim.day])
	check(sim.fund >= 2500 and sim.fund < 25000, "a steady B-grade saver reaches college with a real jar but not a full ride (%s)" % Economy.money(sim.fund))
	sim.delete_save()
	sim.free()
	g.delete_save()
	g.free()

func _reload(g):
	var h = load("res://scripts/game.gd").new()
	h.meta_path = "user://test_meta.json"
	h.save_path = g.save_path
	check(h.load_game(), "the save opens")
	return h

## Vig on #34: a win was gone when the browser was killed on the K.O. card. tools/web_save_check.mjs plays that in a real one.
func test_saves_are_kept() -> void:
	var g = _fresh("user://test_save_kept.json")
	g.cash = 41.0
	g.save_game()
	check(FileAccess.get_file_as_string(g.save_path) == g.saved_text and not FileAccess.file_exists(g.save_path + ".part"), "a save is swapped in whole, with nothing left beside it")
	var good: String = g.saved_text
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(g.save_path + ".part"))  # the next one can't be written
	g.cash = 5.0
	g.save_game()
	check(g.save_failed and FileAccess.get_file_as_string(g.save_path) == good and g.saved_text == good, "a save that can't be written leaves the last good one alone, and says it failed")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path + ".part"))
	var h = _reload(g)
	check(h.cash == 41.0, "and the good one still opens")
	check(g.save_game() and not g.save_failed and g.saved_text != good, "the next one that works clears it")
	var where: String = g.save_path
	good = g.saved_text
	FileAccess.open(where, FileAccess.WRITE).store_string("gone wrong")
	g.cash = 3.0
	g.save_again()
	check(FileAccess.get_file_as_string(where) == good, "a second copy is the last good save, word for word, not whatever he's doing now")
	g.save_path = "user://test_save_is_a_folder"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(g.save_path + "/x"))
	var before: String = g.saved_text
	g.cash = 9.0
	check(not g.save_game() and g.save_failed and g.saved_text == before and g.saved_path == where, "written, but it couldn't take the old one's place: that's a failure too")
	for p in ["/x", "", ".part"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path + p))
	g.save_path = where
	h.free()
	g.delete_save()
	g.free()
	var kept := load("res://scripts/kept.gd")
	check(kept.said_yes(3.0, 3) and not kept.said_yes(2, 3) and not kept.said_yes(0, 3) and not kept.said_yes(null, 3), "only the newest save's own yes counts")
	check(kept.ASK_MS <= 8000 and kept.AGAIN_MS <= 1000, "a browser that never answers: he has the choice to go on within 8 seconds, and isn't asked again until it does")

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

## Codex on #62: NO SLEEP runs out with Octavia's age, so quitting its fight can't promise another night.
func test_no_sleep_runs_out() -> void:
	var g = _fresh("user://test_save_no_sleep.json")
	g.quests = ["no_sleep"]
	for i in Quests.get_quest("no_sleep").steps.size():
		g.quest_state = {"no_sleep": {"step": i, "next_day": 0}}
		g.day = 24  # Octavia is 29 months
		var last: String = Quests.board(g)[0].blocked
		g.day = 25
		check(last == "" and Quests.board(g)[0].blocked.begins_with("too late"), "NO SLEEP, step %d: day 24 is its last night" % (i + 1))
	for word in ["another", "wait", "later", "tomorrow"]:
		check(not Quests.QUIT_NOTE.contains(word), "quitting a quest's fight promises no %s" % word)
	g.delete_save()
	g.free()

## Codex review (Dec 16) found five save boundaries that could pay twice, lose a fare, skip a
## milestone, lose a photo or give an evening back. Each is pinned here.
func test_save_boundaries() -> void:
	# 1. a paid shift can't pay again after a reload during the walk-home fight
	var g = _fresh("user://test_save7.json")
	g.start_shift()
	check(g.resume_target() == "kitchen", "reload before payroll resumes at the kitchen")
	g.get_paid("B")
	var cash_paid: float = g.cash
	var h = _reload(g)
	check(h.slot == "shift" and h.resume_target() == "after_shift" and is_equal_approx(h.cash, cash_paid),
		"reload after payroll skips the kitchen: no second paycheck")
	h.fight_over(true, "bus_stop")
	var k = _reload(h)
	check(k.done_today.has("fight:bus_stop"), "a finished fight is remembered for the rest of the day")
	h.free()
	k.free()
	# 2. the bus fare and the slot change are one save; no fare below zero
	g.debug_jump(2)
	var before: float = g.cash
	var fare: float = g.start_shift()
	h = _reload(g)
	check(fare == Tune.BUS_FARE and is_equal_approx(h.cash, before - Tune.BUS_FARE) and h.slot == "shift", "the fare is in the same save as leaving for work")
	h.free()
	g.debug_jump(3)
	g.cash = 1.0
	check(g.start_shift() < 0 and g.cash == 1.0, "no money for the bus: Duff walks, cash stays above zero")
	g.cash = 0.0
	check(g.pay_bus() < 0 and g.cash == 0.0, "a quest bus ride never takes cash below zero")
	# 3. a family gift into the jar counts toward milestones
	var f = _fresh("user://test_save8.json")
	f.fund = 95.0
	f.debug_jump(7)
	f.choose_family(Family.event_for(7, 0, []), 1)  # cupcake + $10 in the jar
	h = _reload(f)
	check(h.fund == 105.0 and h.milestones == [100] and h.perks.has("bus_pass") and h.quests.has("brittanys_big_idea"),
		"a family gift that crosses $100 gives the milestone, the bus pass and Brittany's quest")
	h.free()
	var old := {"day": 9, "slot": "morning", "fund": 140.0, "milestones": [], "perks": [], "quests": []}
	var fl := FileAccess.open("user://test_save9.json", FileAccess.WRITE)
	fl.store_string(JSON.stringify(old))
	fl.close()
	var o = load("res://scripts/game.gd").new()
	o.meta_path = "user://test_meta.json"
	o.save_path = "user://test_save9.json"
	check(o.load_game(), "the older save opens")
	check(o.milestones == [100] and o.perks.has("bus_pass") and o.pending_moments == [100], "an older save that passed $100 without the milestone gets it on load")
	o.delete_save()
	o.free()
	# 4. the milestone moment survives a quit, a failed capture and a failed write until its photo is saved
	h = _reload(f)
	check(h.pending_moments == [100], "a milestone moment that wasn't shown yet is saved")
	check(not h.photo_taken(100, "100", ""), "an empty capture (no pixels) doesn't count as a photo")
	check(h.moment_to_show() == 0, "after a failed photo the moment waits instead of replaying straight away")
	check(not h.photo_taken(100, "100", "user://no_such_dir/photo_100.png"), "a PNG that didn't get written doesn't count either")
	var k2 = _reload(h)
	check(k2.pending_moments == [100] and k2.photos.is_empty() and k2.moment_to_show() == 100,
		"after a failed photo and a reload the moment is still waiting, with no photo recorded")
	var img := Image.create(8, 8, false, Image.FORMAT_RGB8)
	img.fill(Color.RED)
	check(img.save_png("user://test_photo_100.png") == OK, "(test photo written)")
	check(k2.photo_taken(100, "100", "user://test_photo_100.png"), "a retry with a saved PNG records the photo")
	var k3 = _reload(k2)
	check(k3.pending_moments.is_empty() and k3.photos.get("100", "") == "user://test_photo_100.png" and k3.moment_to_show() == 0,
		"the successful retry clears the moment once and keeps the photo after a reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_photo_100.png"))
	h.free()
	k2.free()
	k3.free()
	# the same running game (the autoload) after a failed photo: CONTINUE and NEW GAME retry it
	var a = _fresh("user://test_save10.json")
	a.cash = 100.0
	a.deposit(60)
	a.photo_taken(100, "100", "")
	check(a.moment_to_show() == 0, "same game: a failed photo isn't replayed straight away")
	a.save_game()
	check(a.load_game() and a.moment_to_show() == 100, "same game: CONTINUE (load) offers the keepsake again")
	a.photo_taken(100, "100", "")
	a.new_game()
	a.cash = 100.0
	a.deposit(60)
	check(a.moment_to_show() == 100, "same game: a NEW GAME's $100 keepsake isn't skipped by an old failure")
	var img2 := Image.create(8, 8, false, Image.FORMAT_RGB8)
	img2.save_png("user://test_photo_100b.png")
	var perks_before: Array = a.perks.duplicate()
	var quests_before: Array = a.quests.duplicate()
	check(a.photo_taken(100, "100", "user://test_photo_100b.png"), "same game: the retry saves the photo")
	a.save_game()
	check(a.load_game(), "the save opens")
	check(a.photos.size() == 1 and a.pending_moments.is_empty() and a.milestones == [100] and a.perks == perks_before
		and a.quests == quests_before, "the retry keeps one photo, clears the queue and grants nothing twice")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_photo_100b.png"))
	a.delete_save()
	a.free()
	f.delete_save()
	f.free()
	# 5. a spent evening stays spent through a reload
	g.debug_jump(4)
	g.set_slot("evening")
	g.do_activity("bond", "night")
	h = _reload(g)
	check(h.slot == "night" and h.bond == g.bond, "an evening activity and the move to night land in one save")
	h.do_activity("family")
	k = _reload(h)
	check(k.slot == "night" and k.activity_done, "a spent night stays spent after a reload (only the bed is left)")
	h.free()
	k.free()
	g.delete_save()
	g.free()

func _choice_fights(st: Dictionary) -> Array:
	var out := []
	for o in st.get("choice", {}).get("options", []):
		for oc in o.get("outcomes", []):
			out.append(oc.get("fight", ""))
		out.append(o.get("fight", ""))
	return out

func test_art_slots() -> void:
	var missing := []
	for id in Art.data().characters:
		var c: Dictionary = Art.data().characters[id]
		if c.has("model"):
			for f in ["res://models/%s.glb" % c.model, "res://models/%s_clips.res" % c.get("clips", c.model)]:
				if not ResourceLoader.exists(f):
					missing.append(f)
		if c.has("skin") and not ResourceLoader.exists(c.skin):
			missing.append(c.skin)
	check(missing.is_empty(), "every art slot points at a file that exists %s" % [missing])
	check(Art.placeholders().is_empty(), "no art slot is a placeholder any more %s" % [Art.placeholders()])

## The four who talk have a portrait, Octavia's is the age she is, and every line shows the right person or nobody.
## (On the cards themselves: autoplay, SEGMENTS=faces.)
func test_portraits() -> void:
	var small := []
	for id in ["sonny", "madison", "brittany"]:
		var t := Art.portrait(id)
		if t == null or t.get_width() < 300 or t.get_width() != t.get_height():
			small.append(id)
	var ages := {}
	for stage in Cal.STAGE_NAMES:
		var t := Art.portrait("octavia", stage)
		if t == null or t.get_width() < 300:
			small.append(stage)
		else:
			ages[stage] = t.resource_path.get_file().get_basename()
			var model: String = Art.character("octavia").ages[Art.character("octavia").stages[stage]]
			if ages[stage] != model.get_file().get_basename():
				small.append("%s is %s, her model is %s" % [stage, ages[stage], model])
	check(small.is_empty() and ages.size() == 6 and ages.values().filter(func(a): return a == "octavia_teen").size() == 2,
		"Sonny, Madison and Brittany have a portrait, and Octavia one for each of her %d stages, the same age as her model %s" % [ages.size(), small])
	check(Art.portrait("vic") == null, "nobody else gets one by accident")
	# who's talking, in every line the game has
	var wrong := []
	var said := {"sonny": 0, "madison": 0, "brittany": 0}
	for text in _strings(JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))) + _strings(Quests.data()) + _strings(JSON.parse_string(FileAccess.get_file_as_string("res://data/family.json"))):
		var who := Art.speaker(text)
		if who != "":
			said[who] += 1
		for name_ in said:
			if (name_.to_upper() + ":" in text or name_.to_upper() + " DUTTON:" in text or name_.to_upper() + " (text):" in text) and who != name_:
				wrong.append([who, text])
		if who == "madison" and not "MADISON:" in text and not "Madison" in text:
			wrong.append([who, text])
	check(wrong.is_empty() and said.sonny >= 20 and said.brittany >= 14 and said.madison >= 6, "every line of theirs shows the right one %s %s" % [said, wrong])
	for quiet in ["VIC VARGAS: Same tickets, same clock.", "Coffee with Madison on the couch. Five minutes, no phones.", "2 of them. One of you.\nMADISON: +3 damage",
			"MADISON: customers wait 20% longer", "SONNY'S GYM: +1", "Next up: BRITTANY'S BIG IDEA", "Sonny is watching."]:
		check(Art.speaker(quiet) == "", "nobody's talking in \"%s\"" % quiet.replace("\n", " "))
	check(Art.speaker("SONNY DUTTON: Get 'em out clean.\n\nMADISON: customers wait 20% longer") == "sonny", "Sonny's shift card stays his with Madison's buff on it")

## Every string in a JSON value, notes left out.
func _strings(v) -> Array:
	match typeof(v):
		TYPE_STRING: return [v]
		TYPE_ARRAY: return v.reduce(func(a, x): return a + _strings(x), [])
		TYPE_DICTIONARY: return v.keys().filter(func(k): return k != "_note").reduce(func(a, k): return a + _strings(v[k]), [])
	return []

## Duff's rule: never the real restaurant's name or the real chef's name in this game.
## (This test file is skipped: it has to spell the patterns.)
func test_names_guard() -> void:
	var bad := []
	var place := RegEx.create_from_string("(?i)twisted\\s*fork")
	var chef := RegEx.create_from_string("\\bRay\\b")
	for path in _files("res://", ["gd", "json", "tscn", "md", "cfg", "html", "txt"]):
		if path.ends_with("run_tests.gd"):
			continue
		var text := FileAccess.get_file_as_string(path)
		if place.search(text) or chef.search(text):
			bad.append(path)
	check(bad.is_empty(), "no real restaurant or chef names in the game files %s" % [bad])

func _files(dir: String, exts: Array) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.get_extension() in exts:
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		if sub.begins_with("."):
			continue
		out += _files(dir.path_join(sub), exts)
	return out

## Real-life quest: Bus Pass Math. Opens once the bus pass is held, plays to the end, and its fight is winnable early.
func test_quest_bus_pass_math() -> void:
	var q := Quests.get_quest("bus_pass_math")
	check(not q.is_empty(), "Bus Pass Math is in the quest list")
	if q.is_empty():
		return
	var g = _fresh("user://test_save_bus_pass_math.json")
	g.refresh_unlocks()
	check(not g.quests.has("bus_pass_math"), "Bus Pass Math is not open on day 1")
	g.debug_jump(20)
	g.refresh_unlocks()
	check(not g.quests.has("bus_pass_math"), "Bus Pass Math waits for the bus pass, not a date")
	g.perks.append("bus_pass")
	g.refresh_unlocks()
	check(g.quests.has("bus_pass_math") and g.districts.has(q.district), "Bus Pass Math opens once the bus pass is held")
	var picks := [0, 0]
	for i in q.steps.size():
		var st: Dictionary = g.quest_step("bus_pass_math")
		var r := {}
		if st.has("choice"):
			var o: Dictionary = st.choice.options[int(picks[i])]
			r = o.get("reward", {}).duplicate()
			if o.has("flag"):
				r["flag"] = o.flag
		elif st.has("fight"):
			r = st.win.get("reward", {})
		g.finish_step("bus_pass_math", r)
	check(Quests.done(g, "bus_pass_math") and g.flags.has("bus_money_jar"), "Bus Pass Math plays to the end (bus_money_jar)")
	var w := 0
	for sd in range(1, 9):
		var e := Encounters.get_fight("fare_reader")
		var f := FightRules.new(e.foes, e.weapons, 2, sd, [], e.madison, 1.0, [])
		while f.result == "" and f.time < 240:
			_act(f, Bots.fight(f))
		if f.result == "win":
			w += 1
	check(w >= 5, "Bus Pass Math: the fare_reader fight is winnable at Strength 2 with no moves (%d/8)" % w)
	var marked := []
	for line in _quest_strings(q):
		if line.contains("needs Duff's OK"):
			marked.append(line)
	check(marked.is_empty(), "Bus Pass Math: Madison's lines are OK'd by Duff (Dec 21), no marker left %s" % [marked])
	## Duff, Dec 21: leave finances out of Madison's lines. Speaker-scoped: a price in a player choice
	## or narration is fine; a MADISON: line with a figure, rent, bills, borrowing or pay is not.
	var money := RegEx.create_from_string("(?i)\\$|[0-9]|\\b(rent|bills?|borrow\\w*|loan|paycheck|check cashed|dollars?|cents?|money|cash|pay|paid|owe\\w*|debt|fares?|zero|math|count\\w*|budget|price\\w*|costs?|afford\\w*|spen[dt]\\w*)\\b")
	var said_money := func(s: String) -> bool: return s.begins_with("MADISON:") and money.search(s) != null
	check(said_money.call("MADISON: Rent's due, hun.") and said_money.call("MADISON: That's 5 a day.") and said_money.call("MADISON: Hun. There and back, every single day. With the pass it's ZERO. I did the math on a napkin btw.") and not said_money.call("What does the bus money do now?"),
		"Bus Pass Math: the no-money guard catches Madison money talk, not a player price")
	var spent := []
	for line in _quest_strings(q):
		if said_money.call(line):
			spent.append(line)
	check(spent.is_empty(), "Bus Pass Math: Madison's lines carry no money (Duff, Dec 21) %s" % [spent])
	g.delete_save()
	g.free()

## Real-life quest: Falcor's Fleas. Opens on day 3, plays to the end, and its fight is winnable early.
func test_quest_falcors_fleas() -> void:
	var q := Quests.get_quest("falcors_fleas")
	check(not q.is_empty(), "Falcor's Fleas is in the quest list")
	if q.is_empty():
		return
	var g = _fresh("user://test_save_falcors_fleas.json")
	g.refresh_unlocks()
	check(not g.quests.has("falcors_fleas"), "Falcor's Fleas is not open on day 1")
	g.debug_jump(2)
	g.refresh_unlocks()
	check(not g.quests.has("falcors_fleas"), "nor on day 2")
	g.debug_jump(3)
	g.refresh_unlocks()
	check(g.quests.has("falcors_fleas") and g.districts.has(q.district), "Falcor's Fleas opens on day 3")
	var picks := [1, 0]
	for i in q.steps.size():
		var st: Dictionary = g.quest_step("falcors_fleas")
		var r := {}
		if st.has("choice"):
			var o: Dictionary = st.choice.options[int(picks[i])]
			r = o.get("reward", {}).duplicate()
			if o.has("flag"):
				r["flag"] = o.flag
		elif st.has("fight"):
			r = st.win.get("reward", {})
		g.finish_step("falcors_fleas", r)
	check(Quests.done(g, "falcors_fleas") and g.flags.has("falcor_safe"), "Falcor's Fleas plays to the end (falcor_safe)")
	var w := 0
	for sd in range(1, 9):
		var e := Encounters.get_fight("falcor_aisle")
		var f := FightRules.new(e.foes, e.weapons, 2, sd, [], e.madison, 1.0, [])
		while f.result == "" and f.time < 240:
			_act(f, Bots.fight(f))
		if f.result == "win":
			w += 1
	check(w >= 5, "Falcor's Fleas: the falcor_aisle fight is winnable at Strength 2 with no moves (%d/8)" % w)
	var marked := []
	for line in _quest_strings(q):
		if line.contains("needs Duff's OK"):
			marked.append(line)
	check(marked.is_empty(), "Falcor's Fleas: Madison's lines are OK'd by Duff (Dec 21), no marker left %s" % [marked])
	## Duff, Dec 21: leave finances out of Madison's lines. Speaker-scoped: a price in a player choice
	## or narration is fine; a MADISON: line with a figure, rent, bills, borrowing or pay is not.
	var money := RegEx.create_from_string("(?i)\\$|[0-9]|\\b(rent|bills?|borrow\\w*|loan|paycheck|check cashed|dollars?|cents?|money|cash|pay|paid|owe\\w*|debt|fares?|zero|math|count\\w*|budget|price\\w*|costs?|afford\\w*|spen[dt]\\w*)\\b")
	var said_money := func(s: String) -> bool: return s.begins_with("MADISON:") and money.search(s) != null
	check(said_money.call("MADISON: Rent's due, hun.") and said_money.call("MADISON: That's 5 a day.") and not said_money.call("THE GOOD DROPS ($18.49)"),
		"Falcor's Fleas: the no-money guard catches Madison money talk, not a player price")
	var spent := []
	for line in _quest_strings(q):
		if said_money.call(line):
			spent.append(line)
	check(spent.is_empty(), "Falcor's Fleas: Madison's lines carry no money (Duff, Dec 21) %s" % [spent])
	g.delete_save()
	g.free()

## What Codex asked of the two extra quests: every choice pays what it says and sets its own flag, a step takes the day, a lost
## fight costs only the evening, a won one pays once however often the save is opened, and a page headed MADISON is said by her.
func test_side_quest_rules(id := "falcors_fleas") -> void:
	var q := Quests.get_quest(id)
	var fight_at := -1
	for i in q.steps.size():
		var st: Dictionary = q.steps[i]
		if st.has("fight"):
			fight_at = i
		for o in st.get("choice", {}).get("options", []):
			var g = _side_quest(id, i)
			var was := [g.fund, g.family, g.bond, g.strength, g.cash]
			var pay: Dictionary = o.get("reward", {}).duplicate()
			pay["flag"] = o.flag
			g.finish_step(id, pay)
			var others: Array = st.choice.options.filter(func(x): return x != o).map(func(x): return x.flag)
			check(is_equal_approx(g.fund, was[0] + float(pay.get("fund", 0))) and g.family == was[1] + int(pay.get("family", 0)) and g.bond == was[2] + int(pay.get("bond", 0))
				and g.strength == was[3] and is_equal_approx(g.cash, was[4]) and g.flags.has(o.flag) and not others.any(func(f): return g.flags.has(f)), "%s, %s: pays what it says and sets only its own flag" % [q.name, o.label])
			var next: Array = Quests.board(g).filter(func(e): return e.quest.id == id)
			check(Quests.done(g, id) if i == q.steps.size() - 1 else next[0].blocked == "back in 1 day", "%s: the next step waits for tomorrow" % q.name)
			g.delete_save()
			g.free()
	var step: Dictionary = q.steps[fight_at]
	for won in [false, true]:
		var g = _side_quest(id, fight_at)
		var was := [g.fund, g.family, g.strength]
		Quests.settle(g, {"id": id, "step": fight_at}, won)
		for again in 2:
			var h = _reload(g)  # a new, empty game each time: a save that didn't open would show
			g.free()
			g = h
		var pay: Dictionary = step.win.reward if won else {}
		check(int(g.quest_state[id].step) == fight_at + int(won) and int(g.quest_state[id].next_day) == g.day + 1 and is_equal_approx(g.fund, was[0] + float(pay.get("fund", 0)))
			and g.family == was[1] + int(pay.get("family", 0)) and g.strength == was[2] + int(pay.get("strength", 0)), "%s, %s and opened again twice: %s" % [q.name, "won" if won else "lost", "paid once" if won else "nothing but the evening is gone, and it's on again tomorrow"])
		g.delete_save()
		g.free()
	var unsaid := []
	for st in q.steps:
		for p in _quest_pages(st):
			if (p.title == "MADISON") != str(p.body).begins_with("MADISON:"):
				unsaid.append(p)
	check(unsaid.is_empty(), "%s: a page headed MADISON is her talking, so the no-money guard hears all of it %s" % [q.name, unsaid])

func _side_quest(id: String, at: int) -> Node:
	var g = _fresh("user://test_save_side_%s.json" % id)
	g.debug_jump(20)
	g.quests = [id]
	g.districts = ["downtown"]
	g.quest_state = {id: {"step": at, "next_day": 0}}
	return g

func _quest_pages(v) -> Array:
	var out := []
	if typeof(v) == TYPE_DICTIONARY:
		if v.has("title") and v.has("body"):
			out.append(v)
		for k in v:
			out += _quest_pages(v[k])
	elif typeof(v) == TYPE_ARRAY:
		for x in v:
			out += _quest_pages(x)
	return out

## Every string in a quest (pages, prompts, labels), for text guards.
func _quest_strings(v) -> Array:
	var out := []
	if typeof(v) == TYPE_STRING:
		out.append(v)
	elif typeof(v) == TYPE_DICTIONARY:
		for k in v:
			out += _quest_strings(v[k])
	elif typeof(v) == TYPE_ARRAY:
		for x in v:
			out += _quest_strings(x)
	return out

## Duff, Dec 20: Octavia's four Meshy models replace the placeholder primitives. Six calendar stages
## fold onto four models (kid + big kid -> adolescent, college -> teen); each stage has its own height;
## the baby lies down; every surface is in the cast's cel shading + ink.
## Sonny Dutton has his own body (built by code, models/sonny.glb) on the cast's shared 24-bone rig, so the
## clips he needs in the kitchen and the gym play on him, at the cast's size and triangle budget.
func test_sonny_model() -> void:
	var c: Dictionary = Art.character("sonny")
	check(c.model == "sonny" and not c.has("skin") and not c.has("placeholder"), "Sonny has his own model, not a repainted Mike")
	var holder := Node3D.new()
	get_root().add_child(holder)
	var sonny: Node3D = Art.actor(holder, "sonny")
	var duff: Node3D = Art.actor(holder, "duff")
	var same: bool = sonny.skeleton.get_bone_count() == duff.skeleton.get_bone_count()
	for i in duff.skeleton.get_bone_count():
		var b: String = duff.skeleton.get_bone_name(i)
		var at: int = sonny.skeleton.find_bone(b)
		if at < 0:
			same = false
			continue
		var up: int = duff.skeleton.get_bone_parent(i)
		var mine: int = sonny.skeleton.get_bone_parent(at)
		if (up < 0) != (mine < 0) or (up >= 0 and sonny.skeleton.get_bone_name(mine) != duff.skeleton.get_bone_name(up)):
			same = false
	check(same, "Sonny's skeleton has the cast's %d bones, joined the same way" % duff.skeleton.get_bone_count())
	for clip in ["idle", "walking", "hit", "jab"]:
		check(sonny.has_clip(clip), "Sonny can play %s" % clip)
	var mi: MeshInstance3D = sonny.find_children("*", "MeshInstance3D", true, false)[0]
	var tris := mi.mesh.get_faces().size() / 3
	check(tris > 8000 and tris <= 15000 and mi.mesh.get_surface_count() == 1, "Sonny is one mesh of %d triangles (cast: 12,000 to 15,000)" % tris)
	var height: float = mi.mesh.get_aabb().size.y * sonny.get_child(0).scale.y
	check(height > 2.0 and height < 2.25, "Sonny stands %.2f m on screen (Duff is about 2.02)" % height)
	holder.free()

func test_octavia_models() -> void:
	var holder := Node3D.new()
	get_root().add_child(holder)
	var want := {"baby": "octavia_baby", "toddler": "octavia_toddler", "kid": "octavia_adolescent",
		"big_kid": "octavia_adolescent", "teen": "octavia_teen", "college": "octavia_teen"}
	var oc: Dictionary = Art.character("octavia")
	check(not oc.has("placeholder"), "Octavia's art slot is no longer a placeholder")
	for stage in want:
		var n: Node3D = Look.baby(holder, Vector3.ZERO) if stage == "baby" else Look.kid(holder, stage, Vector3.ZERO)
		var meshes := n.find_children("*", "MeshInstance3D", true, false)
		var from_model := false
		var toon_ok := not meshes.is_empty()
		for mi in meshes:
			var m := mi as MeshInstance3D
			if m.mesh and want[stage] in str(m.get_parent().scene_file_path) + str(m.owner.scene_file_path if m.owner else ""):
				from_model = true
			for i in m.mesh.get_surface_count():
				var mat := m.get_surface_override_material(i)
				if not (mat is ShaderMaterial and (mat as ShaderMaterial).shader == Look.TOON and mat.next_pass is ShaderMaterial):
					toon_ok = false
		var box := _octavia_box(n)
		var target: float = float(Look.octavia_height(stage))
		if stage == "baby":
			check(from_model and box.size.y < .4 and absf(maxf(box.size.x, box.size.z) - target) < target * .05,
				"the baby is %s lying down: %.2f m long, %.2f m high" % [want[stage], maxf(box.size.x, box.size.z), box.size.y])
		else:
			check(from_model and absf(box.size.y - target) < target * .03,
				"%s uses %s at %.2f m (wants %.2f)" % [stage, want[stage], box.size.y, target])
		check(toon_ok, "%s is in the cast's cel shading with ink" % stage)
		n.free()
	holder.free()

## Codex fix list (PR #43, Dec 20): baby Octavia must actually sit right, not just be the right model.
## Crib: a child of the crib, inside the mattress footprint, back on the mattress top (no clipping), face up.
## $100 bouncer: lying on the reclined backrest along its whole length, head end raised above her feet,
## face up toward the camera, nothing below the base.
## Every fight place is hand-built (scripts/places.gd). Nothing that stands up may stand where people fight,
## and every surface is one of the painted ones.
func test_places() -> void:
	var kinds := {}
	for id in Encounters.LIST.keys() + Encounters.M5.keys():
		kinds[Encounters.get_fight(id).set] = true
	check(kinds.size() >= 12, "the fights use %d places" % kinds.size())
	SetKit.audit = []
	for kind in kinds:
		var st := Node3D.new()
		get_root().add_child(st)
		SetKit.audit.clear()
		var place := Places.dress(st, kind)
		var inside := []
		for box: AABB in SetKit.audit:
			# flat things (mats, tiles, a tape line) may lie in the arena; anything taller than a hand may not
			if box.end.y > .2 and box.position.y < 2.4 and Tune.ARENA.grow(-.02).intersects(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)):
				inside.append(box)
		check(inside.is_empty(), "%s: nothing stands in the fight area %s" % [kind, inside.slice(0, 3)])
		var ok: bool = place != null and place.get_child_count() >= 6
		for mi in (place.get_children() if place else []):
			var m := (mi as MeshInstance3D).material_override as ShaderMaterial
			ok = ok and m != null and m.get_shader_parameter("tex") is Texture2D
		check(ok, "%s: built from painted surfaces (%d of them)" % [kind, place.get_child_count() if place else 0])
		st.free()
	SetKit.audit = null

## Every fight happens where its story says, and the thing the story talks about is there and in the picture.
## fight -> [place, the things to see]. A mark is named by the builder (SetKit.mark) where the thing stands.
const STORY := {
	"cousins": ["attic", ["rafters", "trunk", "boxes"]],
	"coupon_lot": ["store_lot", ["price_pharaoh", "parked_car", "cart"]],
	"daycare_parents": ["daycare_lot", ["little_lambs", "minivan", "playground"]],
	"inspector_boss": ["kitchen_rush", ["ninth_round", "tickets", "grill", "customers"]],
	"landlord_lobby": ["lobby", ["front_desk", "elevator", "landlord_name"]],
	"landlord_lawyers": ["lawoffice", ["law_sign", "law_books", "conference_table"]],
	"gig_1": ["strip", ["neon", "delivery_bike", "club_door"]], "gig_2": ["strip", ["neon"]], "gig_boss": ["strip", ["neon"]],
	"bus_seat": ["bus", ["window_seat", "driver", "grab_poles"]],
	"rival_crew": ["vic_street", ["vargas_voracious"]],
	"rival_cookoff": ["cookoff", ["vargas_voracious", "judges_table", "judges", "flipped_table"]],
	"garage_1": ["garage_sale", ["sale_sign", "sale_table", "onesies"]],
	"garage_2": ["garage_sale_crib", ["sale_sign", "sale_table", "crib"]],
	"fare_reader": ["bus", ["window_seat", "driver", "grab_poles"]],
	"falcor_aisle": ["pet_store", ["paws_and_claws", "flea_collars", "fish_tanks"]],
	"daycare_director": ["daycare", []], "gent_hr": ["office", []], "gent_managers": ["office", []], "gent_ceo": ["walkin", []],
	"porch_pirate": ["doorstep", []], "bus_stop": ["street_night", []], "inspector_goons": ["alley", []]}

func test_story_places() -> void:
	for id in STORY:
		var want: Array = STORY[id]
		var kind: String = Encounters.get_fight(id).set
		check(kind == want[0], "%s is fought in %s (%s)" % [id, want[0], kind])
		var st := Node3D.new()
		get_root().add_child(st)
		var place := Places.dress(st, kind)
		var marks: Dictionary = place.get_meta("marks", {})
		for what in want[1]:
			var seen: bool = marks.has(what) and _in_first_shot(id, marks[what])
			check(seen, "%s: the %s is there and in the opening shot %s" % [id, what.replace("_", " "), marks.get(what, "(missing)")])
		st.free()

## True if the fight's opening camera (scenes/street.gd: fov 50, 4.6 up, 8.2 back) shows this spot on a 16:9 phone,
## clear of the frame's edge.
func _in_first_shot(id: String, p: Vector3) -> bool:
	var duff: Vector2 = FightRules.new(Encounters.get_fight(id).foes, []).duff.pos
	var c := duff
	var foes: Array = Encounters.get_fight(id).foes
	for f in foes:
		c += f.pos
	c = (c / (foes.size() + 1)).lerp(duff, .4)
	var eye := Vector3(c.x, 4.6, c.y + 8.2)
	var at := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(c.x, .9, c.y)).affine_inverse() * p
	var half := tan(deg_to_rad(25.0))
	return at.z < 0 and absf(at.y / -at.z) < half * .97 and absf(at.x / -at.z) < half * 16.0 / 9.0 * .95
## The food truck wears its name on its roof board, and the two carts show the camera their noses, one loaded
## and one empty, clear of the fight.
func test_truck_name_and_carts() -> void:
	var st := Node3D.new()
	get_root().add_child(st)
	Places.dress(st, "garage")
	var body := st.find_child("food_truck", true, false) as Node3D
	var holder: Node = body
	while holder and holder.get_parent() != st:
		holder = holder.get_parent()
	var names := (holder.find_children("*", "Label3D", true, false) if holder else []).filter(func(l): return l.text == "BRITT'S BITES")
	var roof := (body as MeshInstance3D).get_aabb().end if body else Vector3.ZERO
	check(names.size() == 1 and names[0].position.y > 2.2 and names[0].position.y < roof.y, "garage: the truck's roof board says BRITT'S BITES")
	st.free()
	st = Node3D.new()
	get_root().add_child(st)
	Places.dress(st, "grocery")
	var carts := st.find_children("shopping_cart", "MeshInstance3D", true, false)
	var noses := 0
	var clear := 0
	for c: MeshInstance3D in carts:
		var xf := Transform3D.IDENTITY
		var up: Node = c
		while up != st:  # by hand: nodes have no global transform this early in the test run
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		noses += int((xf.basis * Vector3.RIGHT).z > .5)  # the model's nose is +x, the camera is at +z
		var box := xf * c.get_aabb()
		clear += int(not Tune.ARENA.intersects(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)))
	var loaded := st.find_children("groceries", "MeshInstance3D", true, false).filter(func(g): return g.visible).size()
	check(carts.size() == 2 and noses == 2 and clear == 2 and loaded == 1, "grocery: two carts, noses to the camera, one loaded, clear of the fight (%d, %d, %d, %d)" % [carts.size(), noses, clear, loaded])
	st.free()

## Two foes in one fight never wear the same GLB, whatever their ids say. The only exception is named here, by fight.
const TWINS := {"league_7": "the_twin"}

func _body_file(id: String) -> String:
	return "res://models/%s.glb" % Art.character(id).model

func _shared_bodies(fight: String, ids: Array) -> Array:
	var here := {}
	var out := []
	for id in ids:
		var file := _body_file(id)
		if here.has(file) and not (id == TWINS.get(fight, "") and here[file] == id):
			out.append("%s: %s and %s are both %s" % [fight, here[file], id, file.get_file()])
		here[file] = id
	return out

## What is wrong with a skinned mesh: every surface, every influence, against the skeleton it hangs on.
func _skin_faults(mesh: Mesh, skin: Skin, skel: Skeleton3D) -> Array:
	var out := []
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i) if skin.get_bind_name(i) == &"" else skel.find_bone(skin.get_bind_name(i))
		if bone < 0 or bone >= skel.get_bone_count():
			out.append("bind %d has no bone" % i)
	var binds := skin.get_bind_count()
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var verts: int = arr[Mesh.ARRAY_VERTEX].size()
		if arr[Mesh.ARRAY_WEIGHTS] == null or arr[Mesh.ARRAY_BONES] == null:
			out.append("surface %d has no weights" % si)
			continue
		var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var b: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var per := w.size() / verts
		for v in verts:
			var sum := 0.0
			var bad := ""
			for k in per:
				var x := w[v * per + k]
				if not is_finite(x) or x < 0.0:
					bad = "weight %f" % x
				elif x > 0.0:
					sum += x
					if b[v * per + k] < 0 or b[v * per + k] >= binds:
						bad = "joint %d in slot %d" % [b[v * per + k], k]
			if bad == "" and absf(sum - 1.0) > .02:
				bad = "weights add up to %f" % sum
			if bad != "":
				out.append("surface %d vertex %d: %s" % [si, v, bad])
				break
	return out

## Every named foe stands on a hand-built body: on the cast's 24 bones, moving, inside the phone budget.
func test_cast_bodies() -> void:
	var hall := Node3D.new()
	get_root().add_child(hall)
	var duff: Node3D = Art.actor(hall, "duff")
	var bones := range(duff.skeleton.get_bone_count()).map(func(i): return duff.skeleton.get_bone_name(i))
	bones.sort()
	var seen := {}
	var files := {}
	var shared := []
	for id in Encounters.LIST.keys() + Encounters.M5.keys():
		var ids: Array = Encounters.get_fight(id).foes.map(func(f): return f.model)
		for x in ids:
			seen[x] = true
			files[_body_file(x)] = true
		shared += _shared_bodies(id, ids)
	check(shared.is_empty(), "no two foes in a fight wear the same body file, the named twins aside %s" % [shared])
	check(files.size() >= 76, "the crowd has %d different body files" % files.size())
	var slot := []; var rig := []; var fat := []; var loose := []; var still := []
	for id in seen:
		if not Art.data().characters.has(id) or not ResourceLoader.exists(_body_file(id)):
			slot.append(id)
			continue
		var a: Node3D = Art.actor(hall, id)
		var mine := range(a.skeleton.get_bone_count()).map(func(i): return a.skeleton.get_bone_name(i))
		mine.sort()
		if mine != bones:
			rig.append(id)
		for clip in ["idle", "walking", "running", "jab", "hit", "ko", "taunt", "flyup", "flail"]:
			if not a.has_clip(clip):
				still.append("%s/%s" % [id, clip])
		var tris := 0
		for mi in a.find_children("*", "MeshInstance3D", true, false):
			for si in mi.mesh.get_surface_count():
				tris += mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_INDEX].size() / 3
			var f := _skin_faults(mi.mesh, mi.skin, a.skeleton) if mi.skin else ["no skin"]
			if not f.is_empty():
				loose.append("%s %s" % [id, f])
		if tris > 15500:
			fat.append("%s %d" % [id, tris])
		a.free()
	check(slot.is_empty(), "every foe's body is in data/art.json and on disk %s" % [slot])
	check(rig.is_empty(), "every foe stands on the cast's 24 bones %s" % [rig])
	check(still.is_empty(), "every foe has the fight clips %s" % [still])
	check(fat.is_empty(), "no foe is over 15,500 triangles on all surfaces (Duff is 14,555) %s" % [fat])
	check(loose.is_empty(), "every vertex on every surface is fully weighted to real bones %s" % [loose])
	_cast_checks_catch_breaks(hall)
	hall.free()

## The two checks above, fed broken data on purpose.
func _cast_checks_catch_breaks(hall: Node3D) -> void:
	Art.data().characters["_twin_in_disguise"] = Art.character("the_champ").duplicate()
	check(_shared_bodies("test", ["the_champ", "_twin_in_disguise"]).size() == 1, "two ids on one body file in a fight are caught")
	check(_shared_bodies("test", ["the_twin", "the_twin"]).size() == 1, "twins outside their own fight are caught")
	Art.data().characters.erase("_twin_in_disguise")
	var a: Node3D = Art.actor(hall, "the_champ")
	var mi: MeshInstance3D = a.find_children("*", "MeshInstance3D", true, false).filter(func(n): return n.skin != null)[0]
	var good := mi.mesh.surface_get_arrays(0)
	var breaks := {
		"a bad joint in the second slot": func(x): x[Mesh.ARRAY_BONES][1] = 99; x[Mesh.ARRAY_WEIGHTS][0] = .5; x[Mesh.ARRAY_WEIGHTS][1] = .5; x[Mesh.ARRAY_WEIGHTS][2] = 0.0; x[Mesh.ARRAY_WEIGHTS][3] = 0.0,
		"a bad joint in the fourth slot": func(x): x[Mesh.ARRAY_BONES][3] = 99; x[Mesh.ARRAY_WEIGHTS][0] = .5; x[Mesh.ARRAY_WEIGHTS][1] = 0.0; x[Mesh.ARRAY_WEIGHTS][2] = 0.0; x[Mesh.ARRAY_WEIGHTS][3] = .5,
		"weights that don't add up": func(x): x[Mesh.ARRAY_WEIGHTS][0] = .2; x[Mesh.ARRAY_WEIGHTS][1] = .2; x[Mesh.ARRAY_WEIGHTS][2] = 0.0; x[Mesh.ARRAY_WEIGHTS][3] = 0.0,
	}
	for what in breaks:
		var bad := good.duplicate(true)
		breaks[what].call(bad)
		var m := ArrayMesh.new()  # the break sits on the second surface, the first is sound
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, good)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bad)
		var f := _skin_faults(m, mi.skin, a.skeleton)
		check(f.size() == 1 and str(f[0]).begins_with("surface 1 vertex 0"), "%s on a second surface is caught %s" % [what, f])
	var sound := ArrayMesh.new()
	sound.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, good)
	check(_skin_faults(sound, mi.skin, a.skeleton).is_empty(), "a sound mesh passes the same check")
	a.free()

## The first shift's pointer: a player who does only what it says runs a real shift, and it goes quiet once they know how.
func test_kitchen_coach() -> void:
	for seed_value in [3, 11, 29]:
		var k := KitchenRules.new(seed_value)
		var c := KitchenCoach.new()
		var lost := 0
		var still := 0.0
		var pointed := {}
		var after_ten := 0
		var cool := 0.0
		while not k.done():
			var n := KitchenCoach.next(k)
			var p := c.point(k)
			if not p.is_empty():
				pointed[p.step] = int(pointed.get(p.step, 0)) + 1
				if k.served >= 6: after_ten += 1
			var move := Vector2.ZERO
			cool -= 1.0 / 60
			if not n.is_empty():
				var to: Vector2 = k._reach_point(k.stations[n.station].pos) - k.chef
				if to.length() > .12:
					move = to.normalized()
				elif cool <= 0 and n.text != "WAIT FOR IT":
					cool = .2
					if k.interact() == "": lost += 1
			k.step(1.0 / 60, move)
			for e in k.take_events(): c.saw(e)
		check(k.served >= 6 and k.wrong == 0 and k.burnt <= 1, "seed %d: following only the pointer serves %d, wrong %d, burnt %d" % [seed_value, k.served, k.wrong, k.burnt])
		check(lost <= 2, "seed %d: every station it sends you to has something to do (%d dead presses)" % [seed_value, lost])
		check(["grab", "grill", "plate", "pickup", "pass"].all(func(s): return pointed.has(s)), "seed %d: it teaches grab, cook, plate, pick up and pass %s" % [seed_value, pointed.keys()])
		check(c.knows("pass") and c.knows("plate") and c.knows("grab"), "seed %d: it has stopped pointing at what they've done enough" % seed_value)
	var b := KitchenRules.new(3)
	b.step(.1)
	b.held = "patty_burnt"
	check(KitchenCoach.next(b).station == "trash", "a burnt patty in hand points at the trash")
	b.held = "fries_raw"
	check(KitchenCoach.next(b).station == "fryer", "raw fries in hand point at the fryer")
	b.held = "lettuce"
	b.tickets = [{"id": 1, "dish": "knockout", "age": 0.0, "patience": 60.0}]
	check(KitchenCoach.next(b).station == "trash", "food nobody ordered points at the trash")
	b.held = "plate"
	b.held_plate = ["bun", "patty"]
	check(KitchenCoach.next(b).station == "pass", "a finished plate points at the pass")

## Her face is small on screen: ink in its creases drew a black moustache on her at the ending (Dec 22).
func _fresh_game() -> Node:
	var g: Node = load("res://scripts/game.gd").new()
	g.meta_path = "user://test_meta.json"
	g.save_path = "user://test_buffs_save.json"
	g.new_game()
	return g

## Duff, Dec 22: every time slot gives a buff, Madison's too, and home's are the strongest.
func test_slot_buffs() -> void:
	# every pick the apartment offers buys something, and says so
	var empty := []
	for slot in Buffs.PICKS:
		for s in Buffs.PICKS[slot]:
			var lines := Buffs.lines(s[1])
			if lines.is_empty() or lines.size() > 2 or lines.any(func(l): return l == ""):
				empty.append([slot, s[1], lines])
	check(empty.is_empty(), "every pick in every slot buys something, in one or two short lines %s" % [empty])
	# strongest at home: judged on the same scale, as a share of what each thing is worth without it
	var worth := func(id: String) -> float:
		var b := Buffs.day(id)
		return b.get("dmg", 0.0) / Tune.LIGHT_DMG + b.get("hp", 0.0) / Tune.DUFF_HP + b.get("patience", 1.0) - 1 + b.get("tips", 1.0) - 1
	var away := maxf(worth.call("gym"), worth.call("out"))
	check(["madison", "octavia", "bag"].all(func(id): return worth.call(id) > away * 3) and worth.call("madison") > worth.call("bag") and worth.call("octavia") > worth.call("bag"),
		"home beats going out: %s" % [Buffs.ORDER.map(func(id): return "%s %.2f" % [id, worth.call(id)])])

	var g: Node = _fresh_game()
	g.debug_jump(5)
	g.do_activity("bond")  # coffee: helps today
	check(Buffs.active(g.buffs, 5) == ["madison"] and Buffs.active(g.buffs, 6).is_empty(), "coffee with Madison helps today only")
	g.set_slot("evening")
	g.do_activity("bond", "night")
	g.do_activity("bond")
	check(Buffs.active(g.buffs, 6) == ["madison"] and Buffs.total(g.buffs, 6).dmg == Tune.MADISON_DMG, "couch time helps tomorrow, and twice for one day is still one buff")
	check(g.bond == 3, "but every time with her counts toward her hearts")
	var h: Node = _reload(g)
	check(h.buffs == g.buffs and Buffs.active(h.buffs, 6) == ["madison"], "buffs survive a reload %s" % [h.buffs])
	h.day = 7
	h.slot = "morning"
	h.do_activity("family")
	check(Buffs.active(h.buffs, 7) == ["octavia"] and Buffs.total(h.buffs, 7).dmg == 0.0, "a day later Madison's is over and Octavia's is on")
	h.free()
	# picks a player can really repeat: Octavia in the evening and again at night, the bag morning after morning, and the
	# turn of a week and of a year, reloaded on both sides of the night
	for from in [6, 11, 23, 58]:
		var w: Node = _fresh_game()
		w.debug_jump(from)
		var wrong := []
		for d in 3:
			var today: int = w.day
			w.set_slot("morning")
			w.do_activity("strength")
			if Buffs.active(w.buffs, today) != (["bag"] if d == 0 else ["octavia", "bag"]): wrong.append("day %d %s" % [today, w.buffs])
			w.set_slot("evening")
			w.do_activity("family", "night")
			w.do_activity("family")
			var before_sleep: Node = _reload(w)
			before_sleep.end_day()
			var after_sleep: Node = _reload(before_sleep)
			var t := Buffs.total(after_sleep.buffs, after_sleep.day)
			if after_sleep.day != today + 1 or Buffs.active(after_sleep.buffs, today + 1) != ["octavia"] or t.hp != Tune.OCTAVIA_HP or t.dmg != 0.0: wrong.append("after day %d %s" % [today, after_sleep.buffs])
			w.free()
			before_sleep.free()
			w = after_sleep
		check(wrong.is_empty(), "from day %d (%s): Octavia twice and the bag each morning, three days running with reloads, each helps only its own day %s" % [from, Cal.label(from), wrong])
		w.delete_save()
		w.free()

	# what they do where they count
	var e := Encounters.get_fight("bus_stop")
	var both := Buffs.total({"madison": [1], "octavia": [1]}, 1)
	var plain := FightRules.new(_one(500.0), [], 0, 1)
	var helped := FightRules.new(_one(500.0), [], 0, 1, [], false, 1.0, [], both)
	for f in [plain, helped]:
		f.foes[0].pos = f.duff.pos + Vector2(1, 0)
		f.light()
		for i in 12: f.step(1 / 60.0)
	check(is_equal_approx(plain.foes[0].hp - helped.foes[0].hp, Tune.MADISON_DMG), "Madison's day: every punch lands %s harder" % Tune.MADISON_DMG)
	check(helped.max_hp == Tune.DUFF_HP + Tune.OCTAVIA_HP and plain.max_hp == Tune.DUFF_HP and e.foes.size() == 3, "Octavia's day: %d health instead of %d" % [helped.max_hp, plain.max_hp])
	g.day = 9
	g.run_seed = 1
	g.buffs = {}
	var before: float = g.get_paid("A").tips
	g.buffs = {"octavia": [9]}
	var after: float = g.get_paid("A").tips
	check(after > before * 1.2 and after < before * 1.3, "Octavia's day: tips go from $%d to $%d" % [before, after])
	g.buffs = {}
	g.slot = "evening"
	g.add_buff("out")
	check(Buffs.active(g.buffs, 10) == ["out"], "an evening out counts for tomorrow too")
	g.delete_save()
	g.free()

func test_madison_hearts() -> void:
	check(Buffs.hearts(0) == 0 and Buffs.hearts(Tune.HEARTS[0]) == 1 and Buffs.hearts(999) == 5 and Buffs.to_next(0) == Tune.HEARTS[0] and Buffs.to_next(999) == 0, "hearts fill from time with Madison")
	var g: Node = _fresh_game()
	g.bond = 15
	g.save_game()
	var d: Dictionary = g.to_dict()
	d.erase("buffs")
	d.version = 6
	var h: Node = load("res://scripts/game.gd").new()
	h.meta_path = "user://test_meta.json"
	h.from_dict(d)
	check(h.hearts() == 3 and h.buffs == {}, "an older save opens with the hearts it had already earned (%d) and no buffs" % h.hearts())
	h.free()
	g.delete_save()
	g.free()
	var tags := range(6).map(func(n): return FightRules.new(_one(), [], 0, 1, [], true, 1.0, [], {"hearts": n}).duff.tag)
	check(tags[0] == Tune.TAG_START and tags[5] == 100.0 and range(5).all(func(i): return tags[i + 1] > tags[i]), "each heart starts her TAG fuller, five have it ready %s" % [tags])
	var hits := []
	for n in [0, 5]:
		var f := FightRules.new(_one(900.0), [], 0, 1, [], true, 1.0, [], {"hearts": n})
		f.duff.tag = 100.0
		f.tag_in()
		for i in 60 * 6: f._tick_ally(1 / 60.0)
		hits.append(900.0 - f.foes[0].hp)
	check(hits[1] > hits[0] * 1.3, "and she hits harder: %d with none, %d with five" % hits)
	var need := Encounters.HEARTS_TO_JOIN
	check(need.keys().all(func(id): return Encounters.exists(id) and not Encounters.get_fight(id).madison), "the fights her hearts open are real ones she wasn't in")
	check(not Buffs.joins("coupon_lot", false, 0) and Buffs.joins("coupon_lot", false, Tune.HEARTS[1]) and Buffs.joins("garage_1", true, 0) and not Buffs.joins("bus_stop", false, 999), "she joins when she has the hearts, and where the story has her anyway")

## Duff, Dec 22: "too easy all around", "All equally", "Dont over do it, no dark souls".
func test_town_gets_harder() -> void:
	var climb := range(1, 212).map(func(d): return Tune.ramp(d))
	check(climb[0] == 0.0 and climb[2] == 0.0 and climb[-1] == 1.0 and range(210).all(func(i): return climb[i + 1] >= climb[i]) and range(210).all(func(i): return climb[i + 1] - climb[i] < .07),
		"the first three days are as they were, then it climbs a little a day, no spikes (day 15 %.2f, 30 %.2f, 60 %.2f)" % [climb[14], climb[29], climb[59]])
	check(Economy.bills_total(1) == 35.0 and Tune.strength_dmg(5) == 3.0, "day 1's bills and punches haven't changed")

	# fights ask for better play: a blocker, a one-two, a step in, a man who won't be floored twice in a row, a third man
	var near := func(r: float, foes := 1) -> FightRules:
		var list := range(foes).map(func(i): return {"name": "A", "model": "x", "pos": Vector2(-3.5 + i * .2, i * .5), "hp": 5000.0})
		var f := FightRules.new(list, [], 0, 4, ["counter", "haymaker", "sweep"], false, 1.0, [], {"ramp": r})
		return f
	var tally := func(r: float) -> Dictionary:
		var seen := {"guard": 0, "blocked": 0, "windup": 0}
		var f: FightRules = near.call(r)
		for i in 60 * 40:
			f.duff.hp = 100.0
			if not f.busy(): f.light()
			f.step(1 / 60.0)
			for e in f.take_events():
				var k: String = e.get_slice(":", 0)
				if seen.has(k): seen[k] += 1
		return seen
	var easy: Dictionary = tally.call(0.0)
	var hard: Dictionary = tally.call(1.0)
	check(easy.guard == 0 and easy.blocked == 0 and hard.guard > 3 and hard.blocked > 3, "mashing LIGHT: nobody blocks at the start, later they do %s %s" % [easy, hard])
	var g: FightRules = near.call(1.0)
	g.foes[0].state = "guard"
	g.foes[0].t = 9.0
	g.light()
	for i in 20: g.step(1 / 60.0)
	var jabbed: float = 5000.0 - g.foes[0].hp
	check(jabbed > 0 and jabbed < Tune.LIGHT_DMG * .5 and g.foes[0].state == "guard", "a jab bounces off a block (%.1f damage)" % jabbed)
	while g.busy(): g.step(1 / 60.0)
	g.foes[0].pos = g.duff.pos + Vector2(1, 0)
	g.heavy()
	for i in 30: g.step(1 / 60.0)
	check(g.foes[0].state == "down" and 5000.0 - g.foes[0].hp - jabbed >= Tune.HEAVY_DMG and g.events.has("guard_broken:0"), "HEAVY breaks it and floors him")
	g.foes[0].state = "approach"
	while g.busy(): g.step(1 / 60.0)
	g.foes[0].state = "approach"
	g.foes[0]["steady"] = 2.0
	g.duff.same_t = 0.0
	g.foes[0].pos = g.duff.pos + Vector2(1, 0)
	g.heavy()
	for i in 24: g.step(1 / 60.0)
	check(g.foes[0].state != "down" and g.events.has("steady:0"), "just up again, he braces and keeps his feet")

	var seconds := func(r: float) -> int:  # how many swings land right behind another
		var f: FightRules = near.call(r)
		var last := -9.0
		var n := 0
		for i in 60 * 60:
			f.duff.hp = 100.0
			f.step(1 / 60.0)
			for e in f.take_events():
				if e.begins_with("windup"):
					n += int(f.time - last < 1.1)
					last = f.time
		return n
	check(seconds.call(0.0) == 0 and seconds.call(1.0) > 3, "one-twos: none at the start, some later")
	var back_off := func(r: float) -> bool:  # stepping straight back from a swing
		var f: FightRules = near.call(r)
		f.foes[0].pos = f.duff.pos + Vector2(1.1, 0)
		f.foes[0].state = "windup"
		f.foes[0].t = .55
		f.foes[0]["wind"] = .55
		for i in 34: f.step(1 / 60.0, Vector2(-.45, 0))
		return f.duff.hp < 100.0
	check(not back_off.call(0.0) and back_off.call(1.0), "backing off gets you clear at the start, later he steps in and you have to dodge")
	check(near.call(1.0, 4).max_attackers() == 3 and near.call(1.0, 2).max_attackers() == 2 and near.call(0.0, 5).max_attackers() == 2, "three at once only later, and only from a crowd")

	# losing in a row takes the edge off, and a win puts it back
	var soft := FightRules.new(_one(), [], 0, 1, [], false, 1.0, [], {"ramp": 1.0, "ease": Tune.ease(5)})
	var full := FightRules.new(_one(), [], 0, 1, [], false, 1.0, [], {"ramp": 1.0})
	check(is_equal_approx(soft.foes[0].dmg, full.foes[0].dmg * .55) and soft.ramp < full.ramp and soft.ramp > 0.0, "three losses running: foes hit 45%% softer and are less sharp (%.2f)" % soft.ramp)
	var gl: Node = _fresh_game()
	for i in 2: gl.fight_over(false)
	gl.get_paid("F")
	var gr: Node = _reload(gl)
	check(gr.losses == 2 and gr.bad_shifts == 1, "the run of bad luck is saved")
	gr.fight_over(true)
	gr.get_paid("B")
	check(gr.losses == 0 and gr.bad_shifts == 0, "and one good night ends it")
	gr.free()
	gl.delete_save()
	gl.free()

	# shifts
	var rush := func(r: float) -> Array:
		var n := 0
		var big := 0
		var wait := 0.0
		for sd in 20:
			var k := KitchenRules.new(sd)
			k.ramp = r
			while not k.done():
				k.step(.1)
				for e in k.take_events():
					if e.begins_with("ticket:"):
						n += 1
						big += int(e == "ticket:main_event")
						wait = k.tickets[-1].patience
		return [n / 20.0, big / float(n), wait]
	var calm: Array = rush.call(0.0)
	var busy: Array = rush.call(1.0)
	check(busy[0] > calm[0] and busy[1] > calm[1] and busy[2] < calm[2] and busy[0] < calm[0] * 1.35 and busy[2] > calm[2] * .8, "shifts: %.1f tickets become %.1f, bigger orders %d%% to %d%%, patience %d s to %d s" % [calm[0], busy[0], calm[1] * 100, busy[1] * 100, calm[2], busy[2]])
	check(Tune.RAMP_PATIENCE * Tune.MADISON_PATIENCE > 1.0, "a day of Madison more than makes up for the impatience")

	# money: someone who fails every shift, never fights for a quest and never plans still gets by, to the last day
	var worst := 0.0
	for sd in [1, 2, 3, 4, 5, 6]:
		var p: Node = _fresh_game()
		p.run_seed = sd * 1000 + 7
		while p.day < Cal.college_day():
			p.start_day()
			p.start_shift()
			p.get_paid("F")
			p.end_day()
			worst = maxf(worst, p.owed)
		check(p.owed == 0.0 or p.owed < 60, "run %d, an F every single day: reaches day %d owing %s" % [sd, p.day, Economy.money(p.owed)]) if p.owed >= 60 else null
		p.delete_save()
		p.free()
	check(worst < 60.0, "an F every day for the whole game never owes more than %s, so there's always a way back" % Economy.money(worst))

## Vig on #58: three men could all land in the same instant, for 33. Now each waits for the one before him.
func test_crowd_takes_turns() -> void:
	for r in [Tune.TOWN_STARTS, 1.0]:
		var closest := 99.0
		var most := 0.0
		var landed := 0
		var both := 0
		for sd in 12:
			var three := range(3).map(func(i): return {"name": "A", "model": "x", "pos": Vector2(-3.4, i - 1.0), "hp": 9999.0})
			var f := FightRules.new(three, [], 0, sd, [], false, 1.0, [], {"ramp": r})
			var hits := []
			for i in 60 * 30:
				var before: float = f.duff.hp
				f.step(1 / 60.0)
				if f.duff.hp < before:
					hits.append([f.time, before - f.duff.hp])
				f.duff.hp = 100.0
				f.take_events()
			for i in hits.size():
				both += int(hits[i][1] > Tune.FOE_DMG * Tune.FOE_HITS + .01)
				if i > 0: closest = minf(closest, hits[i][0] - hits[i - 1][0])
				var sum := 0.0
				for h in hits:
					if h[0] >= hits[i][0] and h[0] < hits[i][0] + 1.0: sum += h[1]
				most = maxf(most, sum)
			landed += hits.size()
		check(both == 0 and closest >= Tune.HURT_SAFE and most <= Tune.FOE_DMG * Tune.FOE_HITS * 3 + .01 and landed > 60,
			"three men round a Duff who just stands there (climb %.2f): never two hits at once, %.2f s apart at the closest, %d health in the worst second (%d hits)" % [r, closest, most, landed])
	# hit once, he can roll out before the next one
	var out := 0
	for sd in 20:
		var three := range(3).map(func(i): return {"name": "A", "model": "x", "pos": Vector2(-3.4, i - 1.0), "hp": 9999.0})
		var f := FightRules.new(three, [], 0, sd, [], false, 1.0, [], {"ramp": 1.0})
		while f.duff.hp == f.max_hp: f.step(1 / 60.0)
		var hp: float = f.duff.hp
		for i in 9: f.step(1 / 60.0)  # .15 s to react
		f.dodge(Vector2(-1, 0))
		for i in int(Tune.DODGE_TIME * 60): f.step(1 / 60.0)
		out += int(f.duff.hp == hp)
	check(out == 20, "and after a hit there's always time to roll clear of the next man (%d of 20)" % out)

## The tricks, one at a time: a pulled swing, a miss that leaves him open, no kicking a man who's down for ever, no HEAVY on repeat.
func test_fights_reward_reading() -> void:
	var one := func(hp := 5000.0) -> FightRules:
		var f := FightRules.new([{"name": "A", "model": "x", "pos": Vector2(-3.5, 0), "hp": hp}], [], 0, 4, [], false, 1.0, [], {"ramp": 1.0})
		f.foes[0].cool = 9.0
		return f
	var ev := func(f: FightRules, secs: float) -> Array:
		var got := []
		for i in int(secs * 60):
			f.step(1 / 60.0)
			got += f.take_events()
		return got
	# a pulled swing: nothing lands at the first twitch, the real one comes behind it
	var f: FightRules = one.call()
	f._wind_up(0, .56)
	f.foes[0]["fakes"] = true
	f.take_events()
	var first: Array = ev.call(f, .5)
	var after: Array = ev.call(f, .6)
	check(first.has("fake:0") and f.duff.hp < 100.0 and not first.any(func(e): return e.begins_with("duff_hurt")) and after.has("windup:0") and after.has("duff_hurt:0"), "a pulled swing: no hit at the first twitch, then a new ring and the real one")
	var early := FightRules.new([{"name": "A", "model": "x", "pos": Vector2(-3.5, 0), "hp": 50.0}], [], 0, 4, [], false, 1.0, [], {"ramp": Tune.TOWN_STARTS})
	var fakes := 0
	for i in 60 * 60:
		early.duff.hp = 100.0
		early.step(1 / 60.0)
		fakes += early.take_events().filter(func(e): return e.begins_with("fake")).size()
	check(fakes == 0, "nobody fakes in the first days")
	# he misses: he's open, and it costs him
	f = one.call()
	f._wind_up(0, .56)
	ev.call(f, .4)
	f.dodge(Vector2(0, 1))
	var missed: Array = ev.call(f, .45)
	check(missed.has("open:0") and f.is_open(f.foes[0]), "dodge his swing and he's left open")
	f.foes[0].pos = f.duff.pos + Vector2(1, 0)
	while f.busy(): f.step(1 / 60.0)
	var was: float = f.foes[0].hp
	f.foes[0].t = 1.0
	f.light()
	var struck: Array = ev.call(f, .2)
	check(struck.has("open_hit:0") and is_equal_approx(was - f.foes[0].hp, Tune.LIGHT_DMG * Tune.OPEN_DMG), "hitting him then does %.1f times the damage" % Tune.OPEN_DMG)
	# on the floor
	f = one.call()
	f.foes[0].state = "down"
	f.foes[0].t = .9
	was = f.foes[0].hp
	f.heavy()
	ev.call(f, .5)
	check(was - f.foes[0].hp < Tune.HEAVY_DMG * .5 and f.foes[0].t < .5, "a man on the floor takes less, and still gets up when he was going to")
	# the same big swing again
	f = one.call()
	f.heavy()
	ev.call(f, .5)
	f.foes[0].state = "circle"
	f.foes[0].pos = f.duff.pos + Vector2(1, 0)
	while f.busy(): f.step(1 / 60.0)
	f.foes[0].state = "circle"
	f.foes[0].cool = 9.0
	was = f.foes[0].hp
	f.heavy()
	check(ev.call(f, .5).has("ducked:0") and f.foes[0].hp == was, "a second HEAVY running gets ducked")
	# the jab that makes him cover up still lands like a jab; only the ones after it bounce off
	var seen := false
	for sd in 40:
		var g := FightRules.new([{"name": "A", "model": "x", "pos": Vector2(-3.5, 0), "hp": 5000.0}], [], 0, sd, [], false, 1.0, [], {"ramp": 1.0})
		g.light()
		var es: Array = ev.call(g, .15)
		if es.has("guard:0"):
			seen = true
			g.foes[0].t = 9.0
			while g.busy(): g.step(1 / 60.0)
			g.take_events()
			g.light()
			var bounced: Array = ev.call(g, .15)
			check(es.any(func(e): return e.begins_with("hit:0") and not e.ends_with("blocked")) and bounced.any(func(e): return e.begins_with("hit:0") and e.ends_with(":blocked")), "the jab that puts his hands up counts as a hit on screen, the next one as blocked")
			break
	check(seen, "a jab can put his hands up")

## Duff, on day 1 to 3 of the harder build: "Still too easy". Made-up players, so this only holds the two apart.
func test_opening_bites() -> void:
	var wins := func(kind: String, day: int) -> int:
		var n := 0
		for sd in 40:
			var e := Encounters.get_fight("bus_stop")
			var f := FightRules.new(e.foes, e.weapons, (day - 1) * 3, sd, [], false, 1.0 + day / Tune.CALENDAR_HARDER, [], {"ramp": Tune.fight_ramp(day), "tough": Tune.tough(day)})
			var who := Bots.Person.new(kind, sd)
			while f.result == "" and f.time < 120:
				_act(f, who.fight(f))
			n += int(f.result == "win")
		return n
	for day in [1, 2, 3]:
		var mash: int = wins.call("masher", day)
		var good: int = wins.call("good", day)
		check(mash <= 20 and good >= 36, "day %d at the bus stop: someone who only mashes wins %d of 40, someone who reads the rings %d" % [day, mash, good])
	# nobody gets stuck on it: lose twice running and even the masher and the slow one win the third
	for kind in ["masher", "sloppy"]:
		var n := 0
		for sd in 40:
			var e := Encounters.get_fight("bus_stop")
			var f := FightRules.new(e.foes, e.weapons, 0, sd, [], false, 1.0 + 1 / Tune.CALENDAR_HARDER, [], {"ramp": Tune.fight_ramp(1), "ease": Tune.ease(2)})
			var who := Bots.Person.new(kind, sd)
			while f.result == "" and f.time < 120:
				_act(f, who.fight(f))
			n += int(f.result == "win")
		check(n >= 30, "day 1 again after two losses: the %s player wins %d of 40" % [kind, n])
	var k := KitchenRules.new(5)
	k.ramp = Tune.shift_ramp(1)
	var at := -1.0
	var most := 0
	while not k.done():
		k.step(.1)
		if k.take_events().has("squeeze"): at = k.time
		most = maxi(most, k.tickets.size())
	check(at > 50 and at < 90 and most >= 3 and most <= Tune.RAIL_MAX, "the very first shift has its rush, %d s in, with %d tickets up" % [at, most])

## Duff, Jan 1: "losing fights in wrr should make you lose money on hand", "A quarter is right". Cash only, once, saved with the result.
func test_losing_costs_cash() -> void:
	var g: Node = _fresh_game()
	for at in [[100.0, 75.0], [57.5, 43.12], [1.0, .75], [.01, .01], [0.0, 0.0]]:
		g.cash = at[0]
		g.fund = 480.0
		g.fight_over(false, "bus_stop")
		check(is_equal_approx(g.cash, at[1]) and g.fund == 480.0 and g.owed == 0.0, "%s on him and a lost fight: %s left (%s), the jar as it was, and nothing owed" % [Economy.money(at[0]), Economy.money(at[1]), Economy.money(g.cash)])
	g.cash = 100.0
	g.fight_over(true, "bus_stop")
	check(g.cash == 100.0, "a win costs nothing")
	# behind on bills: "Skip it when behind" (Duff, Jan 1)
	g.owed = .01
	check(g.fight_over(false, "bus_stop") == 0.0 and g.cash == 100.0 and g.owed == .01, "a cent behind on bills: a loss takes nothing (%s left)" % Economy.money(g.cash))
	g.owed = 0.0
	check(g.fight_over(false, "bus_stop") == 25.0 and g.cash == 75.0, "caught up again: a loss takes its quarter (%s left)" % Economy.money(g.cash))
	g.cash = 100.0
	# closing the game on the card and opening it again, twice: charged once, never given back
	g.slot = "shift"
	g.day = 4
	g.done_today = ["paid"]
	var fight: String = g.day_plan().after_shift
	g.fight_over(false, fight)
	var h: Node = _reload(g)
	var again: Node = _reload(h)
	check(h.cash == 75.0 and again.cash == 75.0 and again.done_today.count("fight:" + fight) == 1 and again.fights_lost == g.fights_lost, "closed on the loss card: %s both times it's opened, and that fight is over" % Economy.money(again.cash))
	h.free()
	again.free()
	# a quest's fight: once too, whatever the quest does after it
	g.quests = ["coupon_wars"]
	g.cash = 40.0
	g.fight_over(false, "coupon_aisle")
	Quests.settle(g, {"id": "coupon_wars", "step": 0}, false)
	h = _reload(g)
	check(h.cash == 30.0 and int(h.quest_state.coupon_wars.step) == 0, "a lost quest fight takes its quarter once (%s)" % Economy.money(h.cash))
	h.free()
	# the card says what went, in numbers that add up
	var said := FightWords.purse(25.0, 75.0, 480.0, 0.0)
	check("$25" in said and "$75" in said and "$480" in said, "the card: what they got, what's left, and the jar (%s)" % said)
	for owes in [0.0, 12.0]:
		var broke := FightWords.purse(0.0, 0.0, 480.0, owes)
		check(not "$0" in broke and "no cash" in broke and "$480" in broke, "with nothing on him it doesn't say they took $0 (%s)" % broke)
	var cent := FightWords.purse(0.0, .01, 480.0, 0.0)
	check("$0.01" in cent and not "no cash" in cent and "$480" in cent, "a last cent they left him is still counted (%s)" % cent)
	for intro in ["intro", "intro_first"]:
		var says: String = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json")).fights.dine_dash[intro]
		check("never comes out of your pay" in says and "out of your wallet" in says, "table nine, %s: losing costs what's in his wallet, never his pay" % intro)
	var behind := FightWords.purse(0.0, 75.0, 480.0, 12.0)
	check("behind on bills" in behind and "$12" in behind and "took nothing" in behind and "$75" in behind and "$480" in behind, "behind on bills: why nothing went, and what he still has (%s)" % behind)
	check([FightWords.lost(25.0, 75.0, 0.0), FightWords.lost(0.0, 0.0, 12.0), FightWords.lost(0.0, 75.0, 12.0), FightWords.lost(0.0, .01, 0.0)] == ["fight_lose", "fight_lose_broke", "fight_lose_behind", "fight_lose_broke"], "each of the three has its own line over it, and a last cent isn't worth a fourth")
	# nothing in the game still says a fight leaves his money alone
	var words := FileAccess.get_file_as_string("res://data/lines.json") + FileAccess.get_file_as_string("res://data/quests.json") + FileAccess.get_file_as_string("res://scenes/street.gd")
	for old in ["untouched", "wallet hasn't moved", "never touches money"]:
		check(not old in words, "nothing says \"%s\" any more" % old)
	g.delete_save()
	g.free()

## And it stings without sinking anybody: whoever loses half his fights, with everything spare in the jar every night, still
## makes his bills, even on an F every day. Seed 2 is a dear run (prices +9%). Before "Skip it when behind" the F cook ended
## that one $1,069 in the hole. docs/BALANCE.md.
func test_losing_often_gets_by() -> void:
	for at in [["F", 60.0, 1000], ["D", 60.0, 2000], ["C", 40.0, 3000], ["B", 20.0, 5000]]:
		var worst := 0.0
		var jar := INF
		for sd in [1, 2, 3, 4]:
			var g: Node = _fresh_game()
			g.run_seed = sd * 1000 + 7
			var rng := RandomNumberGenerator.new()
			rng.seed = sd
			while g.day < Cal.college_day():
				g.start_day()
				g.start_shift()
				var plan: Dictionary = g.day_plan()
				if plan.has("morning"): g.fight_over(rng.randf() < .5, plan.morning)
				g.get_paid(at[0])
				g.fight_over(rng.randf() < .5, plan.after_shift)
				if plan.has("evening"): g.fight_over(rng.randf() < .5, plan.evening)
				g.deposit(g.spare())
				g.end_day()
				worst = maxf(worst, g.owed)
			jar = minf(jar, g.fund)
			g.delete_save()
			g.free()
		check(worst < at[1] and jar > at[2], "a %s every day and half his fights lost: never owes more than %s, and the jar still reaches %s" % [at[0], Economy.money(worst), Economy.money(jar)])

## Vig on #58: does it pay to lose on purpose, for the easier night after? A thrown fight or shift earns nothing.
func test_no_gain_in_losing() -> void:
	var lost: Node = _fresh_game()
	lost.quests = ["the_league"]
	var steps := JSON.stringify([lost.quest_state, lost.quests, lost.districts, lost.flags])
	var before := [lost.strength, lost.fights_won, lost.fund]
	var had: float = lost.cash
	for i in 3: lost.fight_over(false, "bus_stop")
	check(JSON.stringify([lost.quest_state, lost.quests, lost.districts, lost.flags]) == steps, "and no quest, district or story choice moves")
	check([lost.strength, lost.fights_won, lost.fund] == before and lost.cash < had * .5, "three thrown fights: no Strength, nothing toward a quest, and over half his cash gone")
	lost.fight_over(true, "bus_stop")
	var thrown: int = lost.strength
	lost.delete_save()
	lost.free()
	var fair: Node = _fresh_game()
	for i in 2: fair.fight_over(true, "bus_stop")
	check(fair.strength > thrown and Tune.ease(3) <= .45, "so winning even two of those four fights leaves him stronger than throwing three to win one easily")
	fair.delete_save()
	fair.free()
	check(Tune.TIPS.F * 2 + Tune.TIPS.D + Tune.TIPS["A+"] < Tune.TIPS.C * 4, "and three bad shifts thrown for one great one pay less than four plain Cs")

## Duffphone's rules: Glitch only says what's so, with the numbers right, and Messages remembers.
func test_duffphone() -> void:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	var g: Node = _fresh_game()
	g.lines = words
	g.debug_jump(5)
	var ids := func() -> Array: return Glitch.true_lines(g).map(func(l): return l[0])
	g.set_slot("evening")
	g.cash = 500.0
	check(ids.call() == ["quiet"], "nothing going on: one quiet line %s" % [ids.call()])
	g.cash = g.bills_total() - 1.0
	var short: Array = Glitch.true_lines(g)[0]
	check(short[0] == "short" and Economy.money(g.bills_total()) in short[1] and Economy.money(g.cash) in short[1] and not ids.call().has("quiet"), "a dollar short: he says so, with both numbers (%s)" % short[1])
	g.owed = 12.0
	check(Economy.money(g.bills_total() + 12.0) in Glitch.true_lines(g)[0][1], "what's still owed counts too")
	g.owed = 0.0
	g.cash = g.bills_total()
	check(ids.call() == ["quiet"], "exactly enough is enough")
	g.set_slot("shift")
	var had: float = g.cash
	g.get_paid("A+")
	g.set_slot("evening")
	var paid: Array = Glitch.true_lines(g).filter(func(l): return l[0] == "paid")
	check(ids.call().has("a_plus") and paid.size() == 1 and Economy.money(g.cash - had) in paid[0][1], "after an A+ shift: the grade, and exactly what came in (%s)" % paid[0][1])
	g.wage_bonus += 1.5  # a raise from a quest that same evening
	var later: Array = Glitch.true_lines(g).filter(func(l): return l[0] == "paid")
	check(later[0][1] == paid[0][1], "a raise that evening doesn't change what today's shift paid (%s)" % later[0][1])
	g.save_game()
	var again: Node = _reload(g)
	again.lines = words
	check(paid[0] in Glitch.true_lines(again), "and he still has it right after a reload")
	var old: Dictionary = again.to_dict()
	old.erase("last_pay")
	again.from_dict(old)
	check(not Glitch.true_lines(again).any(func(l): return l[0] == "paid"), "a save from before the pay was kept: he leaves it out, no guessing")
	again.free()
	g.perks.append("no_rent")
	check(not ids.call().has("paid"), "no rent joke once there's no rent")
	g.fight_over(false)
	check(ids.call().has("loss"), "a lost fight gets the tip")
	g.fight_over(true)
	check(not ids.call().has("loss"), "and a win ends it")
	Texts.arrive(g)
	check(ids.call()[0] == "text" and not ids.call().has("quiet"), "a waiting text comes first, and it isn't quiet then")
	var last := ""
	var twice := false
	for i in 20:
		var said := Glitch.next(g, last)
		twice = twice or said[0] == last
		last = said[0]
	check(not twice and Glitch.true_lines(g).size() > 1, "twenty taps: never the same line twice running")
	var gave_away := []
	for q in Quests.data().quests:
		for id in g.lines.glitch:
			if g.lines.glitch[id].findn(q.name) >= 0: gave_away.append(id)
	check(gave_away.is_empty(), "no line names a quest")

	# Messages
	var m: Node = _fresh_game()
	m.lines = words
	check(Texts.thread(m).is_empty() and not Texts.waiting(m), "no texts to begin with")
	m.set_slot("evening")
	check(Texts.due(m), "Brittany's text is due in the evening")
	Texts.arrive(m)
	check(Texts.thread(m).size() == 1 and Texts.waiting(m) and Texts.due(m), "it's there, unanswered")
	var quit: Node = _reload(m)
	check(Texts.waiting(quit), "it was saved the moment it came: quitting right then doesn't lose it")
	quit.free()
	m.cash = 500.0
	var says := func() -> Array: return Glitch.true_lines(m).map(func(l): return l[0])
	m.day += 3
	Texts.reply(m, 0)
	check(says.call() == ["text"], "right after a reply, and her answer, he doesn't say nobody texted %s" % [says.call()])
	m.day += 1
	check(says.call() == ["quiet"], "the day after, nobody did %s" % [says.call()])
	var dumb := []
	for cash in [0.0, 500.0]:
		for t in [{}, {"day": m.day}, {"day": m.day, "on": m.day, "reply": 0}, {"day": 2, "reply": 0}, {"day": 2}]:
			for open in [false, true]:
				m.cash = cash
				m.texts = {"brittany_idea": t} if not t.is_empty() else {}
				m.quests = ["brittanys_big_idea"] if open else []
				if Glitch.true_lines(m).is_empty(): dumb.append([cash, t, open])
	check(dumb.is_empty(), "he always has something true to say %s" % [dumb])
	m.quests = []
	for i in m.lines.brittany_replies.size():
		m.texts = {}
		Texts.reply(m, i)
		var r: Node = _reload(m)
		r.lines = words
		var talk := Texts.thread(r)
		check(talk.size() == 3 and talk[1].me and talk[1].text == m.lines.brittany_replies[i].say and not Texts.due(r) and not Texts.waiting(r) and not r.quests.has("brittanys_big_idea"), "reply %d is still there after a reload, and opens nothing" % (i + 1))
		r.free()
	m.texts = {"brittany_idea": {"day": 2.0, "reply": 1.0}}  # as the last app file saved it
	check(Texts.thread(m).size() == 3, "a reply sent from the older build shows up")
	m.texts = {"brittany_idea": {"day": 2.0}}
	m.quests.append("brittanys_big_idea")
	check(Texts.thread(m).size() == 1 and not Texts.waiting(m), "once her quest is open the old text stays, with nothing left to answer")
	for n in [g, m]:
		n.delete_save()
		n.free()

## The test build's TRY DAY 30 has its own save, and the real one comes back untouched.
func test_try_day_30() -> void:
	var g: Node = _fresh_game()
	g.real_save = "user://test_real_save.json"  # stand-ins: a test never opens the player's own files
	g.try_path = "user://test_try.json"
	g.meta_path = "user://test_real_meta.json"
	g.save_path = g.real_save
	g.day = 2
	g.cash = 41.0
	g.save_game()
	g.save_meta()
	var mine := FileAccess.get_file_as_string(g.real_save)
	var meta := FileAccess.get_file_as_string(g.meta_path)
	var before := OwnFiles.list()
	g.start_try()
	check(FileAccess.file_exists(g.try_path) and OwnFiles.list() == before, "TRY DAY 30 in a test saves to the test's file, never the player's try-out save")
	check(g.day == 30 and g.trying and g.moves.size() == 3 and FileAccess.get_file_as_string(g.real_save) == mine, "TRY DAY 30: a day 30 Duff, with the real save left alone")
	g.fight_over(true, "dine_dash")
	g.start_shift()
	g.get_paid("C")
	g.save_game()
	g.meta.finished = 9
	g.save_meta()
	check(mine != "" and meta != "" and FileAccess.get_file_as_string(g.real_save) == mine and FileAccess.get_file_as_string(g.meta_path) == meta, "after a fight and a shift there, still untouched")
	g.stop_try()
	check(g.load_game() and g.day == 2 and g.cash == 41.0 and not g.trying, "back at the title, CONTINUE is the real game")
	check(FileAccess.file_exists(g.try_path), "the made-up game's file is left where it is: a browser still storing it would log an error if it went")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.try_path))
	g.delete_save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.meta_path))
	g.free()

func test_octavia_ink() -> void:
	var holder := Node3D.new()
	for stage in ["baby", "toddler", "kid", "big_kid", "teen", "college"]:
		var o := Look.octavia_model(holder, stage, Vector3.ZERO)
		var inks := []
		for mi in o.find_children("*", "MeshInstance3D", true, false):
			for i in mi.get_surface_override_material_count():
				inks.append(mi.get_surface_override_material(i).next_pass.get_shader_parameter("behind"))
		check(not inks.is_empty() and inks.all(func(b): return b != null and b >= .05), "%s Octavia's outline stays off her face %s" % [stage, inks])
	# Duff, Dec 22: "Yeah clear up the faces" = everybody's, not only hers. Props keep their full outline.
	var ids: Array = Art.data().characters.keys().filter(func(c): return c != "octavia")
	var inky := []
	for id in ids:
		var a := Art.actor(holder, id)
		var behind := []
		for mi in a.find_children("*", "MeshInstance3D", true, false):
			for i in mi.get_surface_override_material_count():
				var m: Material = mi.get_surface_override_material(i)
				behind.append(m.next_pass.get_shader_parameter("behind") if m and m.next_pass else -1.0)
		if behind.is_empty() or behind.any(func(x): return x < .05):
			inky.append("%s %s" % [id, behind])
		a.free()
	check(ids.size() == 80 and inky.is_empty(), "each of the %d people has an outline, and it stays off their face (%d don't: %s)" % [ids.size(), inky.size(), inky.slice(0, 3)])
	check(Look.ink(2.2).get_shader_parameter("behind") == 0.0, "props keep their full outline")
	holder.free()

## Dec 23: Octavia moves. What each age can do, and the SHA-256 of the look Duff approved (points, normals, UVs,
## triangles and painted picture of the four v2 models approved by Duff on Dec 25 at 11:00 CT): bones may never change it.
const OCTAVIA := {
	"baby": {"clips": ["idle"], "look": "25e3ba66ee8f9e5b9ca83cb83662d1f8120d9e6c200a081225878f3899cc597b"},
	"toddler": {"clips": ["idle", "wave", "bounce"], "look": "9a6f24ab3fe68f25995839692199fdfacdd157e8eca523abca63805c4b2f2aaa"},
	"adolescent": {"clips": ["idle", "wave", "pose"], "look": "bc1626118b1bcd0b0121df582417b2d3db6a98a23bc0dfa091f5996c3f164fad"},
	"teen": {"clips": ["idle", "wave", "pose", "hug", "hug_right", "walk"], "look": "8a2dc131d4f21e8f3983326b24d1016433baccb929d79081fc96d9b080ce3f02"},
}
const OCTAVIA_BONES := ["Hips", "Spine", "Chest", "Neck", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm",
	"RightHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]

func _octavia_look(path: String) -> String:
	var raw := FileAccess.get_file_as_bytes(path)
	var n := raw.decode_u32(12)
	var j: Dictionary = JSON.parse_string(raw.slice(20, 20 + n).get_string_from_utf8())
	var prim: Dictionary = j.meshes[0].primitives[0]
	var views: Array = [prim.attributes.POSITION, prim.attributes.NORMAL, prim.attributes.TEXCOORD_0, prim.indices].map(func(i): return j.accessors[int(i)].bufferView)
	views.append(j.images[0].bufferView)
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	for v in views:
		var at := 28 + n + int(j.bufferViews[int(v)].get("byteOffset", 0))
		h.update(raw.slice(at, at + int(j.bufferViews[int(v)].byteLength)))
	return h.finish().hex_encode()

func test_octavia_rig() -> void:
	for age in OCTAVIA:
		var path := "res://models/octavia/octavia_%s.glb" % age
		check(_octavia_look(path) == OCTAVIA[age].look, "%s Octavia still has exactly the shape and paint Duff approved" % age)
		var n: Node = (load(path) as PackedScene).instantiate()
		var sk := n.find_child("Skeleton3D", true, false) as Skeleton3D
		var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
		check(sk != null and sk.get_bone_count() == 21 and OCTAVIA_BONES.all(func(b): return sk.find_bone(b) >= 0), "%s Octavia has a skeleton (%d bones)" % [age, sk.get_bone_count() if sk else 0])
		check(ap != null and OCTAVIA[age].clips.all(func(c): return ap.has_animation(c)), "%s Octavia knows %s" % [age, OCTAVIA[age].clips])
		if sk == null or ap == null:
			n.free()
			continue
		var mi := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var a := mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var bad := 0
		var off := 0.0
		var xf := _octavia_bones(sk, mi.skin)
		for v in verts.size():
			var sum := 0.0
			for k in 4:
				sum += ws[v * 4 + k]
				if bones[v * 4 + k] < 0 or bones[v * 4 + k] >= mi.skin.get_bind_count() or ws[v * 4 + k] < 0 or is_nan(ws[v * 4 + k]):
					bad += 1
			if absf(sum - 1) > .004:
				bad += 1
			off = maxf(off, _octavia_at(verts, bones, ws, xf, v).distance_to(verts[v]))
		check(ws.size() == verts.size() * 4 and bad == 0, "%s: each of %d points follows real bones, weights adding up to 1 (%d don't)" % [age, verts.size(), bad])
		check(off < .001, "%s: standing on her bones at rest she is the old model to the millimetre (off by %.5f)" % [age, off])
		n.free()

func _octavia_bones(sk: Skeleton3D, skin: Skin) -> Array:
	var out := []
	var at := []  # by hand, parents first: outside a running tree get_bone_global_pose keeps its first answer
	for b in sk.get_bone_count():
		var up := sk.get_bone_parent(b)
		at.append(sk.get_bone_pose(b) if up < 0 else at[up] * sk.get_bone_pose(b))
	for i in skin.get_bind_count():
		var b := sk.find_bone(skin.get_bind_name(i)) if skin.get_bind_name(i) != &"" else skin.get_bind_bone(i)
		out.append(at[b] * skin.get_bind_pose(i))
	return out

func _octavia_at(verts: PackedVector3Array, bones: PackedInt32Array, ws: PackedFloat32Array, xf: Array, v: int) -> Vector3:
	var p := Vector3.ZERO
	for k in 4:
		var w := ws[v * 4 + k]
		if w > 0:
			p += (xf[bones[v * 4 + k]] as Transform3D) * verts[v] * w
	return p

## Every clip, 14 moments each, on the real mesh: she really moves, never wildly; her feet stay on the floor while she
## stands about; nothing tears; and each clip leaves her where idle can take over.
func test_octavia_clips() -> void:
	for age in OCTAVIA:
		var n: Node = (load("res://models/octavia/octavia_%s.glb" % age) as PackedScene).instantiate()
		var sk := n.find_child("Skeleton3D", true, false) as Skeleton3D
		var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if sk == null or ap == null:
			check(false, "%s Octavia has clips to look at" % age)
			n.free()
			continue
		var mi := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var a := mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var tris: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var tall: float = mi.mesh.get_aabb().size.y
		var floor_: float = mi.mesh.get_aabb().position.y
		var metres: float = Look.octavia_height({"adolescent": "big_kid"}.get(age, age)) / tall
		var soles := []
		for v in range(0, verts.size(), 3):
			if verts[v].y < floor_ + tall * .012:
				soles.append(v)
		var first := {}
		for clip in OCTAVIA[age].clips:
			if not ap.has_animation(clip):
				check(false, "%s Octavia can %s" % [age, clip])
				continue
			var anim := ap.get_animation(clip)
			var most := 0.0
			var travel := {}
			var lift := 0.0
			var slide := 0.0
			var under := 0.0
			var torn := 0.0
			for f in 15:
				_octavia_pose(sk, anim, anim.length * f / 14.0)
				var xf := _octavia_bones(sk, mi.skin)
				for i in range(0, tris.size(), 21):  # every seventh triangle
					var p := []
					for k in 3:
						p.append(_octavia_at(verts, bones, ws, xf, tris[i + k]))
						var at: Vector3 = p[k]
						var gone := at.distance_to(verts[tris[i + k]])
						most = maxf(most, gone)
						if f > 0:
							travel[i + k] = maxf(travel.get(i + k, 0.0), at.distance_to(first[clip][i + k]))
						else:
							if not first.has(clip):
								first[clip] = {}
							first[clip][i + k] = at
					for k in 3:
						var was := verts[tris[i + k]].distance_to(verts[tris[i + (k + 1) % 3]])
						torn = maxf(torn, (p[k] as Vector3).distance_to(p[(k + 1) % 3]) - was)
				for v in soles:
					var q := _octavia_at(verts, bones, ws, xf, v)
					lift = maxf(lift, q.y - verts[v].y)
					under = maxf(under, floor_ - q.y)
					slide = maxf(slide, Vector2(q.x - verts[v].x, q.z - verts[v].z).length())
			var moved: float = travel.values().max() * metres
			check(moved > .02 and most * metres < metres * tall * .75, "%s %s: she moves %.2f m at most between moments, and nothing gets further than %.2f m from where it rests" % [age, clip, moved, most * metres])
			check(torn < tall * .06, "%s %s: nothing tears (the longest a triangle's edge grows is %.3f m)" % [age, clip, torn * metres])
			if age != "baby":
				check(under * metres < .01, "%s %s: her shoes don't sink into the floor (%.3f m)" % [age, clip, under * metres])
			if clip == "idle" and age != "baby":
				check(lift * metres < .02 and slide * metres < .02, "%s idle: her feet stay where they are (up %.3f m, along %.3f m)" % [age, lift * metres, slide * metres])
			# loops meet, and one-shots end on idle's first pose; the photo stance is held and blended out by OctaviaMoves
			if clip != "pose":
				_octavia_pose(sk, ap.get_animation(clip if clip in ["idle", "walk"] else "idle"), 0.0)
				var start := _octavia_bones(sk, mi.skin)
				_octavia_pose(sk, anim, anim.length)
				var end := _octavia_bones(sk, mi.skin)
				var jump := 0.0
				for i in range(0, tris.size(), 60):
					jump = maxf(jump, _octavia_at(verts, bones, ws, start, tris[i]).distance_to(_octavia_at(verts, bones, ws, end, tris[i])))
				check(jump * metres < .012, "%s %s ends where %s begins (%.3f m apart)" % [age, clip, clip if clip in ["idle", "walk"] else "idle", jump * metres])
		n.free()

func _octavia_pose(sk: Skeleton3D, anim: Animation, t: float) -> void:
	sk.reset_bone_poses()
	for i in anim.get_track_count():
		var b := sk.find_bone(anim.track_get_path(i).get_concatenated_subnames())
		if anim.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			sk.set_bone_pose_rotation(b, anim.rotation_track_interpolate(i, t))
		elif anim.track_get_type(i) == Animation.TYPE_POSITION_3D:
			sk.set_bone_pose_position(b, anim.position_track_interpolate(i, t))

## The real home, photo and college scenes need the game's autoloads, so they run in a game of their own
## (tools/octavia_motion.gd --check, no pictures, its own files folder), and its PASS and FAIL lines count here.
func test_octavia_scenes() -> void:
	var had := OS.get_environment("XDG_DATA_HOME")
	var tmp := OS.get_cache_dir().path_join("wrr_octavia_check")
	OS.set_environment("XDG_DATA_HOME", tmp)
	var said := []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "30", "--audio-driver", "Dummy",
		"res://tools/octavia_motion.tscn", "--", "--check"], said, true)
	if had == "":
		OS.unset_environment("XDG_DATA_HOME")
	else:
		OS.set_environment("XDG_DATA_HOME", had)
	var lines := "".join(said).split("\n")
	for l in lines:
		if l.begins_with("PASS ") or l.begins_with("FAIL "):
			check(l.begins_with("PASS "), l.substr(5))
	check(Array(lines).any(func(l): return l.begins_with("OCTAVIA MOTION DONE")) and not "SCRIPT ERROR" in "".join(said), "home, photo and college ran to the end without a script error")

## Codex on #53: off the happy path the pointer taught the wrong move. Its two cases, then thousands of messy kitchens:
## whatever a new player has done so far, the pointer's next step has to work and must never spoil food someone ordered.
func test_coach_detours() -> void:
	var k := KitchenRules.new(3)
	k.tickets = [{"id": 1, "dish": "knockout", "age": 5.0, "patience": 60.0}]
	k.held = "plate"
	k.held_plate = ["bun"]
	k.stations.plate_a.plate = ["patty"]
	var n := KitchenCoach.next(k)
	check(n.get("station", "") == "plate_b" and n.text == "SET IT DOWN", "a half-built plate goes down on the empty spot, not in the trash %s" % n)
	k = KitchenRules.new(3)
	k.tickets = [{"id": 1, "dish": "ringside", "age": 9.0, "patience": 60.0}, {"id": 2, "dish": "knockout", "age": 2.0, "patience": 60.0}]
	k.held = "patty"
	k.stations.plate_a.plate = ["fries"]
	n = KitchenCoach.next(k)
	check(n.get("station", "") == "plate_b", "a patty for the later burger doesn't land on the finished fries %s" % n)

	var fits := func(food: Array, kk: KitchenRules) -> bool:
		return kk.tickets.any(func(t): return food.all(func(x): return x in KitchenRules.MENU[t.dish].needs))
	var bad := {"silent": [], "dead press": [], "spoiled": [], "wasted": [], "not shown": []}
	var asked := 0
	var pointed := 0
	for sd in 60:
		var rng := RandomNumberGenerator.new()
		rng.seed = sd
		k = KitchenRules.new(sd)
		while not k.done():
			k.step(rng.randf_range(.1, 1.2))
			var id: String = k.stations.keys()[rng.randi() % k.stations.size()]
			if rng.randf() < .6:  # the player's own idea
				k.chef = k._reach_point(k.stations[id].pos)
				k.interact()
				continue
			if k.tickets.is_empty() or k.done():
				continue
			asked += 1
			n = KitchenCoach.next(k)
			var was := "%s holding %s %s plates %s %s" % [k.tickets.map(func(t): return t.dish), k.held, k.held_plate, k.stations.plate_a.plate, k.stations.plate_b.plate]
			var shown := KitchenCoach.new().point(k)  # what a brand new player sees
			pointed += int(not shown.is_empty())
			if shown != n:
				bad["not shown"].append(was)
			if n.is_empty():
				bad.silent.append(was)
				continue
			if n.text == "WAIT FOR IT":
				continue
			var food: Array = k.held_plate.duplicate() if k.held == "plate" else [k.held]
			var room: bool = ["plate_a", "plate_b"].any(func(p): return k.stations[p].plate.is_empty())
			if n.step == "trash" and room and fits.call(food, k):
				bad.wasted.append(was)
			k.chef = k._reach_point(k.stations[n.station].pos)
			var wrong_before := k.wrong
			if k.interact() == "" or k.wrong > wrong_before:
				bad["dead press"].append("%s -> %s" % [was, n])
			elif n.step == "plate" and not fits.call(k.stations[n.station].plate, k):
				bad.spoiled.append("%s -> %s" % [was, n])
	for what in bad:
		check(bad[what].is_empty(), "messy kitchens (%d asks): never %s (%d) %s" % [asked, what, bad[what].size(), bad[what].slice(0, 2)])
	check(asked > 500 and pointed == asked, "messy kitchens: a new player's arrow was up every time (%d of %d)" % [pointed, asked])

## Duff, Dec 22: "He uses all of them off to the side, which isn't really safe."
func test_square_to_stations() -> void:
	var item := {"grill": "patty_raw", "fryer": "fries_raw", "board": "lettuce_raw", "trash": "bun", "plate": "bun", "pass": "plate", "crate": ""}
	var k := KitchenRules.new(3)
	for id in k.stations:
		var s: Dictionary = k.stations[id]
		var spot: Vector2 = k._reach_point(s.pos)
		check(k.front(id).dot((spot - s.pos).normalized()) > .999 and (k.front(id).abs().is_equal_approx(Vector2.RIGHT) or k.front(id).abs().is_equal_approx(Vector2.DOWN)),
			"%s: its front looks straight at the spot he works from %s" % [id, k.front(id)])
		var used := 0
		var square := 0
		var stayed := 0
		for i in 16:  # walked up to from every side, facing the wrong way
			k = KitchenRules.new(3)
			k.step(.01)
			k.held = item[s.kind]
			k.held_plate = ["bun", "patty"] if s.kind == "pass" else []
			var at: Vector2 = (spot + Vector2.from_angle(TAU * i / 16.0) * .6).clamp(KitchenRules.FLOOR.position, KitchenRules.FLOOR.end)
			k.chef = at
			k.facing = Vector2(0, -1).rotated(i)
			if k.nearest_station() != id or k.interact() == "":
				continue
			used += 1
			var other := KitchenRules.new(3)  # same moment, but the thumb keeps going
			other.chef = at
			other.working = id
			other.step(.05, Vector2(0, 1))
			stayed += int(other.working == "" and other.facing == Vector2(0, 1))
			for f in 24:
				k.step(1.0 / 60)
			square += int(k.chef.distance_to(spot) < .02 and k.facing.dot(-k.front(id)) > .999)
		check(used >= 8 and square == used, "%s: used from %d angles, he ends up square in front of it every time (%d)" % [id, used, square])
		check(stayed == used, "%s: a push on the stick moves him on at once" % id)
	k = KitchenRules.new(3)
	k.step(.01)
	k.chef = Vector2(0, .6)
	k.facing = Vector2(1, 0)
	k.step(.1)
	check(k.facing == Vector2(1, 0) and k.chef == Vector2(0, .6), "in the middle of the floor nothing turns or pulls him")

## Vig, Dec 22: too many kitchen labels. After the first shift only a few show, but never without the one that's needed.
func test_station_names() -> void:
	var frames := 0
	var shown := 0
	var most := 0
	var bad := {"next step unnamed": 0, "usable station unnamed": 0, "burning pan unnamed": 0, "burnt pan unnamed": 0}
	var seen := {}
	for sd in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = sd
		var k := KitchenRules.new(sd)
		var messy := sd % 2 == 1  # half play well (the pointer's own steps), half do as they like
		while not k.done():
			var names := KitchenCoach.names(k)
			frames += 1
			shown += names.size()
			most = maxi(most, names.size())
			for id in names:
				seen[id] = true
			var n := KitchenCoach.next(k)
			bad["next step unnamed"] += int(not n.is_empty() and n.station not in names)
			bad["usable station unnamed"] += int(k.hint() != "" and k.nearest_station() not in names)
			for id in ["grill", "fryer"]:
				var it: String = k.stations[id].item
				var burn: float = Tune.GRILL_BURN if id == "grill" else Tune.FRYER_BURN
				bad["burning pan unnamed"] += int(it in ["patty", "fries"] and k.stations[id].t > burn - 3.0 and id not in names)
				bad["burnt pan unnamed"] += int(it.ends_with("_burnt") and id not in names)
			var to: String = n.get("station", "") if not messy or rng.randf() < .3 else k.stations.keys()[rng.randi() % k.stations.size()]
			if to != "":
				k.chef = k._reach_point(k.stations[to].pos)
				k.interact()
			k.step(rng.randf_range(.2, 1.0))
	for what in bad:
		check(bad[what] == 0, "%d looks at a busy kitchen: %s, %d times" % [frames, what, bad[what]])
	check(most <= 4 and float(shown) / frames < 2.2, "names on screen: %.1f on average, never more than %d (it was 11)" % [float(shown) / frames, most])
	check(seen.size() == 11, "every station gets its name shown sooner or later (%d of 11)" % seen.size())

## Codex on #56: a pan's name comes up for the warning alone. He's in the middle of the floor holding a bun for an open
## burger, so nothing else would name a pan.
func test_pan_warning() -> void:
	for id in ["grill", "fryer"]:
		var food: String = "patty" if id == "grill" else "fries"
		var cook: float = Tune.GRILL_COOK if id == "grill" else Tune.FRYER_COOK
		var burn: float = Tune.GRILL_BURN if id == "grill" else Tune.FRYER_BURN
		var k := KitchenRules.new(3)
		k.tickets = [{"id": 1, "dish": "knockout", "age": 5.0, "patience": 60.0}]
		k.held = "bun"
		k.chef = Vector2(0, .1)
		var warn_at := cook + (burn - cook) * KitchenCoach.BURN_WARNING
		var got := {}
		for look in [["raw", food + "_raw", cook - .1], ["just cooked", food, cook + .1], ["a moment before", food, warn_at - .05],
				["a moment after", food, warn_at + .05], ["about to burn", food, burn - .1], ["burnt", food + "_burnt", burn + 5.0], ["taken off", "", 0.0]]:
			k.stations[id].item = look[1]
			k.stations[id].t = look[2]
			got[look[0]] = id in KitchenCoach.names(k)
		check(k.hint() == "" and KitchenCoach.next(k).station in ["plate_a", "plate_b"], "%s: nothing but the warning could name it here" % id)
		check(got == {"raw": false, "just cooked": false, "a moment before": false, "a moment after": true, "about to burn": true, "burnt": true, "taken off": false},
			"%s: its name comes up when it's close to burning, and goes when it's empty %s" % [id, got])

## Codex on #56: what "next" means with several tickets up. A plate that's ready to go comes first, whoever ordered it,
## because it's one step from served and frees the plate. After that it's the oldest ticket.
func test_next_with_mixed_tickets() -> void:
	var k := KitchenRules.new(3)
	k.tickets = [{"id": 1, "dish": "knockout", "age": 30.0, "patience": 60.0}, {"id": 2, "dish": "ringside", "age": 4.0, "patience": 60.0}]
	k.chef = Vector2(0, .1)
	check(KitchenCoach.next(k).station == "crate_patty" and KitchenCoach.names(k) == ["crate_patty"], "an old burger and new fries, nothing made: the burger comes first")
	k.stations.plate_a.plate = ["fries"]
	check(KitchenCoach.next(k).station == "plate_a" and KitchenCoach.next(k).step == "pickup" and KitchenCoach.names(k) == ["plate_a"], "the new fries are plated: they go out first")
	k.held = "plate"
	k.held_plate = ["fries"]
	k.stations.plate_a.plate = []
	check(KitchenCoach.next(k).station == "pass", "and straight to the pass")
	k.tickets.remove_at(1)
	k.held = ""
	k.held_plate = []
	check(KitchenCoach.next(k).station == "crate_patty", "then back to the old burger")
	k.tickets.append({"id": 3, "dish": "corner", "age": 1.0, "patience": 60.0})
	k.stations.plate_b.plate = ["patty"]
	check(KitchenCoach.next(k).station == "crate_bun", "an unfinished plate doesn't jump the queue: the old burger's bun is next")

func _bar_foe(id: int, face: Rect2, size := FoeBars.SIZE) -> Dictionary:
	return {"id": id, "hp": 90 - id * 17, "top": Vector2(face.get_center().x, face.position.y - FoeBars.GAP), "face": face, "size": size, "deep": _deep(face)}

## The camera looks down at the street: whoever is lower on the screen is nearer.
func _deep(face: Rect2) -> float:
	return 1000.0 - face.end.y

## Is his own face in front of most of this one? Then a line that ends on his face can't help touching what's left of it.
func _over(face: Rect2, other: Rect2) -> bool:
	return _deep(face) < _deep(other) and FoeBars.lap(face, other) > FoeBars.HIDDEN

## Whose bar would you say this is? Follow its line if it has one, else take the head right under it.
func _reads_as(b: Dictionary, foes: Array) -> int:
	var at: Vector2 = b.line[1] if not b.line.is_empty() else Vector2(b.rect.get_center().x, b.rect.end.y)
	var best := -1
	var near := INF
	for f in foes:
		var d: float = at.distance_to(at.clamp(f.face.position, f.face.end))
		if d < near:
			near = d
			best = f.id
	return best

## Foes' health bars: small, plainly somebody's, and clear of every face and each other, however people crowd up.
func test_foe_bars() -> void:
	check(FoeBars.SIZE.x * FoeBars.SIZE.y < 100 * 12 * .45, "a foe's bar is well under half the size it was (%s, was 100x12)" % FoeBars.SIZE)
	var one := FoeBars.new().step([_bar_foe(0, Rect2(400, 200, 24, 24))], [], [], .016)
	check(absf(one[0].rect.get_center().x - 412) < .01 and one[0].rect.end.y < 200 and one[0].rect.end.y > 188 and one[0].line.is_empty(), "one foe: his bar sits just over his head, no line needed")

	# a boss's long bar over half of a small one: that's a quarter of the boss's, but the small man's half is gone
	var small := Rect2(400, 200, 52, 12)
	var boss := Rect2(426, 200, 88, 14)
	check(FoeBars._covers(boss, [small]) and FoeBars._covers(small, [boss]), "a boss's bar over half of a small one counts as covering it, whichever of the two was put down first")

	# Vig on #56: one man right behind another. The bars used to stack the wrong way round, with nothing to say so.
	var pair := [_bar_foe(0, Rect2(488, 188, 24, 24)), _bar_foe(1, Rect2(488, 214, 24, 24))]
	var two := FoeBars.new().step(pair, [], [], .016)
	check(_reads_as(two[0], pair) == 0 and _reads_as(two[1], pair) == 1 and not two[1].line.is_empty(), "one behind the other: each bar is plainly his own man's, the moved one by its line %s" % [two])

	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var tight := 0
	var bad := {"on a face": 0, "read as somebody else's": 0, "a line across a face": 0, "moved off with no line": 0, "far from him": 0}
	var bars := 0
	var missing := 0
	var on_hud := 0
	var touching := 0
	var edges := [Rect2(0, 0, 330, 104), Rect2(-500, -500, 1960, 500)]
	for crowd in 2000:
		var n := rng.randi_range(1, 5)
		var mid := Vector2(rng.randf_range(80, 880), rng.randf_range(150, 380))
		var foes := []
		var faces := []
		for i in n + 2:
			var w := rng.randf_range(18, 34)
			faces.append(Rect2(mid + Vector2(rng.randf_range(-90, 90), rng.randf_range(-45, 45)), Vector2(w, w)))
			if i < n:
				foes.append(_bar_foe(i, faces[i], FoeBars.BOSS_SIZE if i == 0 and crowd % 3 == 0 else FoeBars.SIZE))
		var got := FoeBars.new().step(foes, faces.slice(n), edges, .016)
		missing += n - got.size()
		for i in got:
			var b: Dictionary = got[i]
			bars += 1
			bad["on a face"] += int(faces.any(func(q): return q.intersects(b.rect)))
			bad["far from him"] += int(b.rect.get_center().distance_to(faces[i].get_center()) > 170)
			on_hud += int(edges.any(func(q): return q.intersects(b.rect)))
			bad["moved off with no line"] += int(b.line.is_empty() and Vector2(b.rect.get_center().x, b.rect.end.y).distance_to(foes[i].top) > 12)
			tight += int(b.tight)  # hemmed in: his line may brush somebody's hair, or stop at the head right in front of his
			if b.line.is_empty():
				bad["read as somebody else's"] += int(_reads_as(b, foes) != i and not b.tight)
			else:
				for q in faces:
					if q != faces[i] and not _over(faces[i], q):
						bad["a line across a face"] += int(range(7).any(func(k): return q.grow(-FoeBars.BRUSH if b.tight else 0.0).has_point(b.line[0].lerp(b.line[1], k / 6.0))))
			for j in got:
				touching += int(j < i and got[j].rect.grow(3).intersects(b.rect))  # three px of air, or two black edges read as one bar
	for what in bad:
		check(bad[what] == 0, "%d bars in tight crowds: %s, %d times" % [bars, what, bad[what]])
	check(missing < bars * .003 and on_hud < bars * .02 and touching < bars * .002, "tight crowds: a clear spot was found nearly every time (%d of %d not, %d on the HUD, %d touching another bar or as good as)" % [missing, bars + missing, on_hud, touching])
	check(tight < bars * .03, "tight crowds: hardly any had to squeeze in (%d)" % tight)

## Vig, playing d9875e8: whose bar is whose, when men bunch up? A bar lying across another man's chest reads as his.
func test_foe_bars_off_bodies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var bars := 0
	var on_body := 0
	for run in 400:
		var foes := []
		for i in 4:
			var head := Rect2(Vector2(480 + rng.randf_range(-90, 90), 200 + rng.randf_range(-30, 30)), Vector2(24, 24))
			var f := _bar_foe(i, head)
			f.body = Rect2(head.get_center().x - 19, head.end.y, 38, 100)
			foes.append(f)
		var got := FoeBars.new().step(foes, [], [], .016)
		for i in got:
			bars += 1
			on_body += int(foes.any(func(o): return o.id != i and o.body.intersects(got[i].rect)))
	check(bars > 1500 and on_body < bars * .02, "four men bunched up, 400 times: hardly a bar lies across another man's body (%d of %d)" % [on_body, bars])

	# and on a machine that only draws a few frames a second, every frame has to stand by itself
	var bad := {"over another bar": 0, "half faded": 0, "left out": 0, "seen": 0}
	for run in 8:
		var layout := FoeBars.new()
		var ways := range(4).map(func(_i): return [rng.randf_range(420, 540), rng.randf_range(20, 90), rng.randf_range(.8, 2.2), rng.randf_range(0, TAU), rng.randf_range(180, 240)])
		for frame in 60:
			var foes := []
			for i in 4:
				var w: Array = ways[i]
				var head := Rect2(Vector2(w[0] + sin(frame * .2 * w[2] + w[3]) * w[1], w[4] + cos(frame * .2 * w[2]) * 15), Vector2(24, 24))
				var f := _bar_foe(i, head)
				f.body = Rect2(head.get_center().x - 19, head.end.y, 38, 100)
				foes.append(f)
			var got := layout.step(foes, [], [], .2)
			bad.seen += 4
			bad["left out"] += 4 - got.size()
			for i in got:
				bad["half faded"] += int(got[i].alpha < 1.0)
				for j in got:
					bad["over another bar"] += int(j < i and FoeBars.lap(got[i].rect, got[j].rect) > FoeBars.COVER)
	check(bad["over another bar"] == 0 and bad["half faded"] == 0 and bad["left out"] < bad.seen * .02, "at five frames a second every bar is whole, in place and clear of the others %s" % [bad])

## The same at 60 steps a second: people cross in front of each other, over and over. A bar may slide or fade, never pop.
func test_foe_bars_moving() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var tight := 0
	var bad := {"on a face": 0, "popped": 0, "read as somebody else's": 0}
	var fades := 0
	var seconds := 0.0
	var spent := 0
	var slowest := 0
	var longest := 0
	for run in 12:
		var over := {}  # by pair of men
		var layout := FoeBars.new()
		var ways := range(4).map(func(_i): return [rng.randf_range(420, 540), rng.randf_range(20, 90), rng.randf_range(.8, 2.2), rng.randf_range(0, TAU), rng.randf_range(180, 240), rng.randf_range(4, 25)])
		var was := {}
		for frame in 600:
			var t := frame / 60.0
			seconds += 1 / 60.0
			var foes := []
			for i in 4:
				var w: Array = ways[i]
				var at := Vector2(w[0] + sin(t * w[2] + w[3]) * w[1], w[4] + cos(t * w[2] * .7 + w[3]) * w[5])
				foes.append(_bar_foe(i, Rect2(at - Vector2(12, 12), Vector2(24, 24))))
			var tick := Time.get_ticks_usec()
			var got := layout.step(foes, [], [], 1 / 60.0)
			spent += Time.get_ticks_usec() - tick
			slowest = maxi(slowest, Time.get_ticks_usec() - tick)
			for i in got:
				var b: Dictionary = got[i]
				bad["on a face"] += int(foes.any(func(o): return o.face.intersects(b.rect)))
				tight += int(b.tight)
				bad["read as somebody else's"] += int(foes[_reads_as(b, foes)].hp != foes[i].hp and not b.tight)  # what you'd think that man has left
				for j in got:  # two bars lying over each other look like one man's
					if j >= i:
						continue
					var pair := Vector2i(j, i)
					over[pair] = over.get(pair, 0) + 1 if FoeBars.lap(got[j].rect, b.rect) > FoeBars.COVER else 0
					longest = maxi(longest, over[pair])
				var off: Vector2 = b.rect.position - foes[i].top
				if was.has(i) and b.alpha > .12:
					bad["popped"] += int(off.distance_to(was[i]) > FoeBars.GLIDE / 60 + .01)
				was[i] = off
			for pair in over:
				if not (got.has(pair.x) and got.has(pair.y)):
					over[pair] = 0
			for i in was.keys():
				if not got.has(i):
					was.erase(i)
		fades += layout.fades
	for what in bad:
		check(bad[what] == 0, "four men crossing for %d s at 60 steps a second: %s, %d times" % [seconds, what, bad[what]])
	check(longest <= 15, "no two bars lie over each other for more than a quarter of a second (%d frames at worst)" % longest)
	check(fades < seconds, "and a bar has to fade over less than once a second between them (%d in %d s)" % [fades, seconds])
	check(tight < seconds * 60 * 4 * .03, "hardly any had to squeeze in (%d)" % tight)
	print("LOG: bar layout costs %d us a frame on average, %d us at worst" % [spent / 7200, slowest])

## Vig on #59: on a slow machine the bars jumped about. They still have to be whole and safe in every frame, so a bar may
## jump when it has nowhere safe to stop on the way. It used to do it for every move.
func test_foe_bars_slow_moves() -> void:
	for rate in [4.0, 8.0, 15.0]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 59
		var jumps := 0
		var followed := 0.0
		for run in 30:
			var layout := FoeBars.new()
			var ways := range(4).map(func(_i): return [rng.randf_range(420, 560), rng.randf_range(20, 90), rng.randf_range(.4, 1.2), rng.randf_range(0, TAU), rng.randf_range(190, 260), rng.randf_range(4, 25)])
			var was := {}
			for frame in int(15 * rate):
				var t: float = frame / rate
				var foes := []
				for i in 4:
					var w: Array = ways[i]
					var at := Vector2(w[0] + sin(t * w[2] + w[3]) * w[1], w[4] + cos(t * w[2] * .7 + w[3]) * w[5])
					foes.append(_bar_foe(i, Rect2(at - Vector2(12, 12), Vector2(24, 24))))
				var got := layout.step(foes, [], [], 1 / rate)
				for i in 4:
					if not got.has(i):
						was.erase(i)
						continue
					var off: Vector2 = got[i].rect.position - foes[i].top
					if was.has(i):
						followed += 1 / rate
						jumps += int(off.distance_to(was[i]) > 40)
					was[i] = off
		check(jumps < followed * .16, "at %d frames a second a bar jumps %.2f times a second (%d in %d s of bars)" % [rate, jumps / followed, jumps, followed])

## Vig on #59: five men in a crowd, bars overlapping and their lines crossing. How much of the time is any two a knot?
func test_foe_bars_no_knots() -> void:
	for rate in [8.0, 60.0]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 94
		var shown := 0
		var knotted := 0
		var longest := 0
		for run in 20:
			var layout := FoeBars.new()
			var ways := range(6).map(func(_i): return [rng.randf_range(460, 580), rng.randf_range(10, 70), rng.randf_range(.4, 1.2), rng.randf_range(0, TAU), rng.randf_range(195, 250), rng.randf_range(4, 20)])
			var lasting := 0
			for frame in int(12 * rate):
				var t: float = frame / rate
				var faces := ways.map(func(w): return Rect2(Vector2(w[0] + sin(t * w[2] + w[3]) * w[1], w[4] + cos(t * w[2] * .7 + w[3]) * w[5]) - Vector2(12, 12), Vector2(24, 24)))
				var foes := range(5).map(func(i): return _bar_foe(i, faces[i]))
				var got: Array = layout.step(foes, [faces[5]], [], 1 / rate, [], [_deep(faces[5])]).values().filter(func(b): return b.alpha > .3)
				var knot := false
				for i in got.size():
					for j in i:
						knot = knot or FoeBars.tangled(got[i].rect, got[i].line, [got[j].rect], [got[j].line])
				shown += 1
				knotted += int(knot)
				lasting = lasting + 1 if knot else 0
				longest = maxi(longest, lasting)
		check(knotted < shown * (.07 if rate < 20 else .22), "five men and Duff in a knot, at %d frames a second: bars or lines cross %.1f%% of the time (%.2f s at the longest)" % [rate, 100.0 * knotted / shown, longest / rate])

## Vig on build 98: a small man's bar ran through Duff's hair, so it read as Duff's. Hair goes well past the square a face fills.
func test_foe_bars_off_hair() -> void:
	for rate in [6.0, 60.0]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 98
		var shown := 0
		var hairy := 0
		var inked := 0
		var rings := 0
		var ringed := 0
		var longest := 0
		for run in 20:
			var layout := FoeBars.new()
			var ways := range(4).map(func(_i): return [rng.randf_range(460, 580), rng.randf_range(10, 80), rng.randf_range(.4, 1.2), rng.randf_range(0, TAU), rng.randf_range(195, 250), rng.randf_range(4, 20)])
			var squeezed := {}
			for frame in int(12 * rate):
				var t: float = frame / rate
				var faces := ways.map(func(w): return Rect2(Vector2(w[0] + sin(t * w[2] + w[3]) * w[1], w[4] + cos(t * w[2] * .7 + w[3]) * w[5]) - Vector2(12, 12), Vector2(24, 24)))
				var bodies := faces.map(func(q): return Rect2(q.get_center().x - 19, q.position.y - 9, 38, 110))
				var foes := range(3).map(func(i): return _bar_foe(i, faces[i]).merged({"body": bodies[i]}))
				var got := layout.step(foes, [faces[3]], [], 1 / rate, [bodies[3]], [_deep(faces[3])])
				var hair := FoeBars._hair(faces[3], bodies[3])
				for i in 3:
					squeezed[i] = int(squeezed.get(i, 0)) + 1 if got.has(i) and got[i].tight else 0
					longest = maxi(longest, squeezed[i])
				for i in got:
					var b: Dictionary = got[i]
					if b.alpha <= .3: continue
					shown += 1
					hairy += int(b.rect.intersects(hair) or (not b.line.is_empty() and FoeBars.lap(faces[3], faces[i]) <= FoeBars.HIDDEN and FoeBars.crosses(b.line[0], b.line[1], hair)))
					inked += int(FoeBars.inks(b, hair) and not (not b.behind and FoeBars.lap(faces[3], faces[i]) > FoeBars.HIDDEN))  # a man in front of Duff has his own face there
					var by_duff: bool = b.behind and FoeBars.lap(faces[3], faces[i]) > FoeBars.HIDDEN  # it's Duff who hides him, not one of the others
					rings += int(by_duff)
					ringed += int(by_duff and FoeBars.inks(b, hair))
		check(hairy < shown * (.003 if rate < 20 else .0055), "three men round Duff, at %d frames a second: a bar or its line is over his hair %.2f%% of the time" % [rate, 100.0 * hairy / shown])
		check(inked < shown * (.005 if rate < 20 else .01), "and with every line at its full width, and its ring or pin, %.2f%%" % (100.0 * inked / shown))
		check(rings > 0 and ringed == 0, "a man behind Duff never has his ring or his dashes in Duff's hair (%d of %d)" % [ringed, rings])
		check(longest / rate <= 1.2, "and nobody's bar has to squeeze in for more than a second at a time (%.2f s)" % (longest / rate))

## Vig on build 100: the Landlord and the man right behind him both had a line to the same gray hair. The one behind is marked.
func test_foe_bars_say_behind() -> void:
	var boss := Rect2(480, 200, 30, 30)
	var says := func(small: Rect2) -> Array:
		var got := FoeBars.new().step([_bar_foe(0, boss, FoeBars.BOSS_SIZE), _bar_foe(1, small)], [], [], .016)
		return [got[0].get("behind", false), got[1].get("behind", false), got[1].line.is_empty()]
	check(says.call(Rect2(484, 198, 23, 23)) == [false, true, false], "a small man right behind the boss: his bar has a line, and it says he's the one behind")
	check(says.call(Rect2(560, 200, 23, 23)).slice(0, 2) == [false, false], "side by side, neither is marked")
	var duff := Rect2(400, 200, 28, 28)
	var one := FoeBars.new().step([_bar_foe(0, Rect2(402, 197, 23, 23))], [duff], [], .016)
	check(one[0].get("behind", false) and not one[0].line.is_empty(), "right behind Duff: marked too")
	# Vig on build 104: a bar right by the head in front lay over its own ring.
	var rng := RandomNumberGenerator.new()
	rng.seed = 104
	var rings := 0
	var covered := 0
	var wrong := 0
	for crowd in 1500:
		var heads := range(5).map(func(_i): return Rect2(rng.randf_range(440, 560), rng.randf_range(190, 250), 24, 24))
		var stands: Array = heads.map(func(q): return Rect2(q.get_center().x - 19, q.position.y - 9, 38, 110))
		var crowded := FoeBars.new().step(range(4).map(func(i): return _bar_foe(i, heads[i], FoeBars.BOSS_SIZE if i == 0 else FoeBars.SIZE).merged({"body": stands[i]})), [heads[4]], [], .016, [stands[4]], [_deep(heads[4])])
		for i in crowded:
			var b: Dictionary = crowded[i]
			if not b.line.is_empty():
				wrong += int(b.behind == (b.line[1].distance_to(b.line[1].clamp(heads[i].position, heads[i].end)) < .02))
			if b.behind:
				rings += 1
				covered += int(b.line[1].distance_to(b.line[1].clamp(b.rect.position, b.rect.end)) < FoeBars.RING)
	check(rings > 40 and covered == 0, "a dashed line's ring is never under its own bar (%d of %d)" % [covered, rings])
	check(wrong == 0, "and a line is dashed exactly when it doesn't get to his face (%d wrong)" % wrong)
	# Vig on build 102: two heads in one place on screen isn't enough. He has to be the one further away, and his line cut short.
	var near := Rect2(484, 209, 23, 23)
	var got := FoeBars.new().step([_bar_foe(0, boss, FoeBars.BOSS_SIZE), _bar_foe(1, near)], [], [], .016)
	check(FoeBars.lap(boss, near) > FoeBars.HIDDEN and got.has(1) and not got[1].behind and got[1].line[1].distance_to(got[1].line[1].clamp(near.position, near.end)) < .01, "a small man in front of the boss, his head over the boss's: not marked, and his line goes to his own face %s" % [got])
	near = Rect2(402, 207, 23, 23)
	got = FoeBars.new().step([_bar_foe(0, near)], [duff], [], .016, [], [_deep(duff)])
	check(got.has(0) and not got[0].behind and got[0].line[1].distance_to(got[0].line[1].clamp(near.position, near.end)) < .01, "and in front of Duff the same %s" % [got])
	var half := Rect2(498, 204, 23, 23)
	got = FoeBars.new().step([_bar_foe(0, boss, FoeBars.BOSS_SIZE), _bar_foe(1, half)], [], [Rect2(0, 0, 528, 540)], .016)
	check(FoeBars.lap(boss, half) > FoeBars.HIDDEN and _deep(half) > _deep(boss) and got.has(1) and not got[1].behind and not got[1].line.is_empty(), "half behind the boss, with his bar on the side that shows: his line gets to his own face, so it isn't marked %s" % [got])

## Everything a fight says goes on one line beside Duff's own bars, on the narrowest screen (960 wide), in letters you can read.
func test_fight_words_fit() -> void:
	var words := ["MADISON TAGS OUT", "SCREEEECH!", "IT BROKE"]
	words.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json")).tag_in)
	for id in Encounters.LIST.keys() + Encounters.M5.keys():
		for foe in Encounters.get_fight(id).foes:
			words.append("%s IS DOWN!" % foe.name)
	var tells := RegEx.create_from_string("_tell\\(\"\\w+\", \"([^\"]+)\"\\)")
	for m in tells.search_all(FileAccess.get_file_as_string("res://scenes/street.gd")):
		words.append(m.get_string(1))
	var room := FightWords.room(960).size.x
	var small: Array = words.filter(func(w): return FightWords.line_size(w, room) < 24 or FightWords.wide(w, FightWords.line_size(w, room)) + FightWords.MARGIN * 2 > room)
	check(words.size() > 40 and small.is_empty(), "%d lines a fight can say each fit on one line beside Duff's bars %s" % [words.size(), small])

## Vig on build 102: bars covered the word BRACED, and the card said "Three down" after five men.
func test_words_by_his_head() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 102
	var hud := [FightWords.DUFFS_BARS, FightWords.room(960), Rect2(700, 300, 260, 240), Rect2(0, 300, 260, 240), Rect2(-500, -500, 500, 1540), Rect2(960, -500, 500, 1540), Rect2(-500, 540, 1960, 500), Rect2(-500, -500, 1960, 500)]
	var bad := {"on a bar": 0, "on the HUD": 0, "far off": 0, "on a face": 0, "wandered": 0}
	for crowd in 300:
		var foes := range(5).map(func(i): return _bar_foe(i, Rect2(rng.randf_range(400, 600), rng.randf_range(190, 260), 24, 24)))
		var got := FoeBars.new().step(foes, [], hud, .016)
		var laid: Array = got.values().map(func(b): return b.rect)
		var who := crowd % 5
		var others: Array = foes.filter(func(f): return f.id != who).map(func(f): return f.face)
		var size := FightWords.said_size(["BRACED", "BLOCKED", "WIDE OPEN!", "DUCKED IT", "BROKEN!"][crowd % 5])
		var off := FightWords.said_spot(size, foes[who].face, Vector2.INF, hud + laid, others)
		var r := FightWords.said_rect(size, foes[who].face, off)
		bad["on a bar"] += int(laid.any(func(q): return q.intersects(r)))
		bad["on the HUD"] += int(hud.any(func(q): return q.intersects(r)))
		bad["far off"] += int(off.length() > 160)
		bad["on a face"] += int(foes.any(func(q): return q.face.intersects(r)))
		bad["wandered"] += int(FightWords.said_spot(size, foes[who].face, off, hud + laid, others) != off)
	check(bad.values().all(func(n): return n == 0), "BRACED and the rest, 300 times in a crowd of five: never on a health bar, a button or somebody else's face, and it stays put %s" % [bad])
	var line: String = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json")).fight_win
	for many in [1, 2, 3, 5]:
		check(FightWords.down(line, many).begins_with(["", "One", "Two", "Three", "", "Five"][many] + " down. "), "%d down: the card says so (%s)" % [many, FightWords.down(line, many).left(12)])
	var most: int = (Encounters.LIST.keys() + Encounters.M5.keys()).map(func(id): return Encounters.get_fight(id).foes.size()).max()
	check(most < FightWords.COUNT.size(), "and it has a word for the biggest fight (%d)" % most)

func test_jar_goal_line() -> void:
	check(Economy.goal_line(0) == "Next goal: $100 ($100 to go)" and Economy.goal_line(100) == "Next goal: $500 ($400 to go)", "the jar names the next goal and what's left to it (%s)" % Economy.goal_line(100))
	var last: int = Tune.MILESTONES[-1]
	check(Economy.goal_line(last - 1) == "Next goal: %s ($1 to go)" % Economy.money(last), "right up to the last one (%s)" % Economy.goal_line(last - 1))
	for fund in [last, last + 12345.0]:
		check("$0" not in Economy.goal_line(fund) and "Next" not in Economy.goal_line(fund), "with every goal met it doesn't make up another (%s)" % Economy.goal_line(fund))

## Vig on #56: heads move on their own, apart from where the bars hang, so a line that was clear can end up across a face.
## And a bar shouldn't sit under a thumb button when there's a clear spot beside it. Every frame, stroke width included.
func test_foe_bars_lines_and_thumbs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var tight := 0
	var bad := {"a line across a face": 0, "a bar on a face": 0, "read as somebody else's health": 0}
	var lines := 0
	var shown := 0
	var missing := 0
	var no_line := 0
	var dodge := Rect2(560, 150, 104, 104)
	for run in 12:
		var layout := FoeBars.new()
		var ways := range(5).map(func(_i): return [rng.randf_range(430, 640), rng.randf_range(15, 70), rng.randf_range(.6, 1.8), rng.randf_range(0, TAU), rng.randf_range(170, 250), rng.randf_range(3, 9)])
		var bare := {}
		for frame in 480:
			var t := frame / 60.0
			var foes := []
			for i in 5:
				var w: Array = ways[i]
				var at := Vector2(w[0] + sin(t * w[2] + w[3]) * w[1], w[4] + cos(t * w[2] * .7 + w[3]) * 14)
				var nod := Vector2(sin(t * w[5]) * 14, absf(cos(t * w[5] * .8)) * 10)  # swinging, flinching: the head leaves its usual place
				foes.append({"id": i, "hp": 90 - i * 17, "top": at - Vector2(0, 12 + FoeBars.GAP), "face": Rect2(at + nod - Vector2(12, 12), Vector2(24, 24)), "size": FoeBars.SIZE, "deep": _deep(Rect2(at + nod - Vector2(12, 12), Vector2(24, 24)))})
			var got := layout.step(foes, [], [dodge], 1 / 60.0)
			missing += 5 - got.size()
			for i in got:
				var b: Dictionary = got[i]
				shown += 1
				var others: Array = foes.filter(func(f): return f.id != i and not _over(foes[i].face, f.face)).map(func(f): return f.face)
				bad["a bar on a face"] += int(foes.any(func(f): return f.face.intersects(b.rect)))
				tight += int(b.tight)
				bad["read as somebody else's health"] += int(foes[_reads_as(b, foes)].hp != foes[i].hp and not b.tight)
				bare[i] = int(bare.get(i, 0)) + 1 if b.line.is_empty() and FoeBars.tied(b.rect, foes[i], foes.map(func(f): return f.face)) else 0
				no_line = maxi(no_line, bare[i])
				if not b.line.is_empty():
					lines += 1
					var hit := false
					for k in 41:  # every point along it, as wide as it's drawn
						var p: Vector2 = b.line[0].lerp(b.line[1], k / 40.0)
						hit = hit or others.any(func(q): return Rect2(p - Vector2.ONE * 2.5, Vector2.ONE * 5).intersects(q.grow(-FoeBars.BRUSH * 2) if b.tight else q))
					bad["a line across a face"] += int(hit)
	for what in bad:
		check(bad[what] == 0, "%d bars and %d lines among moving heads: %s, %d times" % [shown, lines, what, bad[what]])
	check(missing < shown * .08, "and they're nearly always there to see (%d of %d weren't)" % [missing, shown + missing])
	check(tight < shown * .03, "hardly any had to squeeze in (%d)" % tight)
	check(no_line <= 10, "a sliding bar goes without its line for a moment at most, with nobody else near it (%d frames at worst)" % no_line)
	_check_thumbs("a thumb button", Rect2(560, 150, 104, 104), Vector2(600, 215))
	_check_thumbs("the stick", Rect2(60, 250, 180, 180), Vector2(150, 320))
	_check_thumbs("the bottom edge", Rect2(-500, 440, 1960, 500), Vector2(480, 462))

## Two men drift about round one control, so their bars keep ending up under it. Whether there was a clear spot to go to is
## worked out here from scratch, every few pixels, not by asking the layout.
func _check_thumbs(what: String, control: Rect2, at: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var under := 0
	var had_room := 0
	var worst := 0
	for run in 8:
		var layout := FoeBars.new()
		var ways := range(2).map(func(i): return [at.x + (i * 2 - 1) * 45.0, rng.randf_range(30, 110), rng.randf_range(.5, 1.4), rng.randf_range(0, TAU), rng.randf_range(15, 70)])
		var stuck := {}
		for frame in 480:
			var t := frame / 60.0
			var foes := []
			for i in 2:
				var w: Array = ways[i]
				foes.append(_bar_foe(i, Rect2(Vector2(w[0] + sin(t * w[2] + w[3]) * w[1], at.y + cos(t * w[2] * .8 + w[3]) * w[4]) - Vector2(12, 12), Vector2(24, 24))))
			var got := layout.step(foes, [], [control], 1 / 60.0)
			for i in 2:
				if not got.has(i) or not got[i].rect.intersects(control):
					stuck[i] = 0
					continue
				under += 1
				var size: Vector2 = got[i].rect.size
				var other: Dictionary = foes[1 - i]
				var room := false
				for x in range(-80, 81, 8):
					for y in range(-80, 81, 8):
						if room: continue
						var r := Rect2(foes[i].top - Vector2(size.x / 2, size.y) + Vector2(x, y), size)
						var l := FoeBars.line(r, foes[i].face)
						room = not (r.intersects(control) or r.intersects(foes[0].face) or r.intersects(foes[1].face) or (got.has(1 - i) and r.intersects(got[1 - i].rect))
							or range(21).any(func(k): return other.face.grow(3).has_point(l[0].lerp(l[1], k / 20.0))))
				had_room += int(room)
				stuck[i] = int(stuck.get(i, 0)) + 1 if room else 0
				worst = maxi(worst, stuck[i])
	check(under > 60 and had_room > 30 and worst <= 30, "%s: a bar that drifts under it with a clear spot near by is out in half a second (%d frames at worst; under it %d times, %d with room)" % [what, worst, under, had_room])

## Played sideways: the app is locked that way, and only an upright browser page is asked to turn.
func test_sideways() -> void:
	check(int(ProjectSettings.get_setting("display/window/handheld/orientation")) == DisplayServer.SCREEN_SENSOR_LANDSCAPE, "the phone app is locked sideways (either way round)")
	check(Tune.upright(Vector2(390, 844)) and Tune.upright(Vector2(768, 1024)), "an upright phone or tablet page is asked to turn")
	check(not Tune.upright(Vector2(844, 390)) and not Tune.upright(Vector2(1024, 768)), "a sideways one never is")

func test_octavia_placement() -> void:
	var Nursery: GDScript = load("res://scripts/nursery.gd")
	var holder := Node3D.new()
	get_root().add_child(holder)
	var crib: Node3D = Nursery.crib(holder, Vector3.ZERO, true)
	var oc := crib.get_node_or_null("Octavia") as Node3D
	check(oc != null, "day 1: baby Octavia is a child of the crib")
	if oc:
		var box := _octavia_box(oc, crib)
		var top: float = Nursery.CRIB_MATTRESS_Y + Nursery.CRIB_MATTRESS.y / 2
		var half: Vector3 = Nursery.CRIB_MATTRESS / 2
		check(absf(box.position.y - top) < .005,
			"day 1: her back rests on the mattress top (lowest point %.3f m, mattress top %.3f m)" % [box.position.y, top])
		check(box.position.x >= -half.x and box.end.x <= half.x and box.position.z >= -half.z and box.end.z <= half.z,
			"day 1: she fits inside the mattress (x %.2f..%.2f, z %.2f..%.2f)" % [box.position.x, box.end.x, box.position.z, box.end.z])
		var face := _octavia_basis(oc, crib) * Vector3(0, 0, 1)
		check(face.normalized().dot(Vector3.UP) > .95, "day 1: she lies face up in the crib (face dir %s)" % face.normalized())
	var b: Node3D = Nursery.bouncer(holder, Vector3.ZERO)
	var recline := b.get_node_or_null("Recline") as Node3D
	var baby := b.find_child("Octavia", true, false) as Node3D
	check(recline != null and baby != null and baby.get_parent() == recline, "$100 bouncer: the baby lies on the reclined backrest")
	if recline and baby:
		var half_back: Vector3 = Nursery.BOUNCER_BACK / 2
		var on := _octavia_box(baby, recline)
		check(absf(on.position.y) < .005 and on.position.z >= -half_back.z and on.end.z <= half_back.z
			and on.position.x >= -half_back.x and on.end.x <= half_back.x,
			"$100 bouncer: her whole back, head included, rests on the backrest (gap %.3f m, z %.2f..%.2f)" % [on.position.y, on.position.z, on.end.z])
		var basis := _octavia_basis(baby, b)
		var head := (basis * Vector3(0, 1, 0)).normalized()  # glTF up = her head end
		var face := (basis * Vector3(0, 0, 1)).normalized()
		check(head.y > .4, "$100 bouncer: her head end is raised above her feet (head dir y %.2f)" % head.y)
		check(face.y > .7 and face.z > 0, "$100 bouncer: she faces up and toward the camera (face dir %s)" % face)
		var all := _octavia_box(baby, b)
		check(all.position.y >= Nursery.BOUNCER_BASE - .005, "$100 bouncer: nothing of her dips into the base (lowest %.3f m)" % all.position.y)
	holder.free()

## Rotation from Octavia's model (the GLB root under her node) up to `space`: glTF +Y is her head, +Z her face.
func _octavia_basis(n: Node3D, space: Node3D) -> Basis:
	var body := n.get_child(0) as Node3D
	var t := Transform3D.IDENTITY
	var p: Node = body
	while p != space and p is Node3D:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t.basis.orthonormalized()

func _octavia_box(n: Node3D, space: Node3D = null) -> AABB:
	if space == null:
		space = n
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.material_override == Look.hull_mat():
			continue
		var t := Transform3D.IDENTITY  # walk up to n by hand: no running tree in _init, so no global_transform
		var p: Node = m
		while p != space and p is Node3D:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var b: AABB = t * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

## PR #42 review: raw and cooked fries looked alike. Each cook state gets its own look, and raw fries
## fade their texture toward white (the toon shader's `wash`), so the three read pale, gold and dark.
const FoodLook = preload("res://scripts/food_look.gd")

func _food_look(key: String) -> Dictionary:
	var parent := Node3D.new()
	var m: Array = FoodLook.MODEL[key]
	Look.model(parent, m[0], Vector3.ZERO, 0, m[1], FoodLook.palette(key), 1.6, true)
	var mat: ShaderMaterial = null
	for mi in parent.find_children("*", "MeshInstance3D", true, false):
		mat = (mi as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
		break
	var look := {"tint": mat.get_shader_parameter("albedo") if mat else null, "wash": 0.0,
		"tex": mat.get_shader_parameter("tex") if mat else null, "model": m[0]}
	if mat and mat.get_shader_parameter("wash") != null:
		look["wash"] = float(mat.get_shader_parameter("wash"))
	parent.free()
	return look

func test_food_states_read() -> void:
	var raw := _food_look("fries_raw")
	var cooked := _food_look("fries")
	var burnt := _food_look("fries_burnt")
	check(raw["tint"] != null and cooked["tint"] != null, "food: the fries model gets the toon material")
	check(raw["wash"] >= .4 and cooked["wash"] == 0.0 and burnt["wash"] == 0.0,
		"food: raw fries fade toward white (wash %.2f), cooked and burnt keep the texture" % raw["wash"])
	check(raw["tint"] != cooked["tint"] and cooked["tint"] != burnt["tint"] and raw["tint"] != burnt["tint"],
		"food: raw, cooked and burnt fries each have their own tint")
	# Dec 21 (Duff): the kitchen set is KayKit, which has its own model per patty state
	var p_raw := _food_look("patty_raw")
	var p_cooked := _food_look("patty")
	var p_burnt := _food_look("patty_burnt")
	check(p_raw["model"] != p_cooked["model"] and p_cooked["model"] != p_burnt["model"] and p_raw["model"] != p_burnt["model"]
		and str(p_raw["model"]).contains("/kaykit/"), "food: raw, cooked and burnt patties are three KayKit models")
	var flat: Texture2D = KayKitLook.atlas()
	check(p_cooked["tex"] == flat and _food_look("burger")["tex"] == flat,
		"food: KayKit food wears the flat WRR swatch atlas, not the pack's gradients")

## Dec 21 (Duff): KayKit pieces are recoloured to WRR, one flat colour per swatch, and each station's
## counter keeps its colour on the body swatch.
const KayKitLook = preload("res://scripts/kaykit_look.gd")

func _near(a: Color, b: Color) -> bool:  # 8-bit texture: within one step per channel
	return absf(a.r - b.r) < .006 and absf(a.g - b.g) < .006 and absf(a.b - b.b) < .006

func test_kaykit_wrr_atlas() -> void:
	var img := KayKitLook.atlas().get_image()
	var c := Vector2i(1, 1)  # the pack's red swatch -> WRR red
	check(_near(img.get_pixel(c.x * 32 + 16, c.y * 32 + 16), Color(0.91, 0.25, 0.17)),
		"kaykit: the red swatch is WRR red")
	var top := img.get_pixel(c.x * 32 + 16, c.y * 32 + 2)
	var bottom := img.get_pixel(c.x * 32 + 16, c.y * 32 + 29)
	check(top.is_equal_approx(bottom), "kaykit: swatches are flat (no gradient for the toon bands to fight)")
	var b := KayKitLook.BODY
	var yellow := KayKitLook.atlas({b: Color(.95, .75, .2)}).get_image()
	check(_near(yellow.get_pixel(b.x * 32 + 16, b.y * 32 + 16), Color(.95, .75, .2))
		and not _near(img.get_pixel(b.x * 32 + 16, b.y * 32 + 16), Color(.95, .75, .2)),
		"kaykit: a station's colour goes on its own counter's body swatch only")
	check(KayKitLook.atlas({b: Color(.95, .75, .2)}) == KayKitLook.atlas({b: Color(.95, .75, .2)}),
		"kaykit: each recolour is built once and shared")

## The stove and counter made to match the fryer (tools/build_kitchen_set.py): station size at scale 1,
## one surface each (two draws with ink), the working surface at 0.9 m, and one shared metal.
func test_kitchen_set_models() -> void:
	var steel := {}
	for n in ["fryer", "stove", "counter"]:
		var f: Node3D = (load("res://models/props/wrr/%s.glb" % n) as PackedScene).instantiate()
		var body := f.find_child(n, true, false) as MeshInstance3D
		var box := body.get_aabb()
		check(absf(box.position.y) < .01 and box.size.x <= 1.02 and box.size.z <= 1.07 and box.end.y >= .9 and box.end.y <= 1.25,
			"kitchen set: %s stands on the floor inside its station (%.2f x %.2f x %.2f)" % [n, box.size.x, box.size.y, box.size.z])
		check(body.mesh.get_surface_count() == 1, "kitchen set: %s body is one surface" % n)
		var img := (body.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture.get_image()
		if img.is_compressed():
			img.decompress()
		steel[n] = [img.get_pixel(4, 4), img.get_pixel(12, 4), img.get_pixel(28, 4)]
		f.free()
	check(steel.stove == steel.fryer and steel.counter == steel.fryer, "kitchen set: all three use the same steel, door and band colours")

## The studio-made fryer (tools/build_fryer.py): fits the FRYER station at scale 1, baskets are separate
## nodes inside their own tank, and its fry_spot marker (kitchen.gd puts the fries there) is in the lowered one.
func test_fryer_model() -> void:
	var f: Node3D = (load("res://models/props/wrr/fryer.glb") as PackedScene).instantiate()
	var body := f.find_child("fryer", true, false) as MeshInstance3D
	var box := body.get_aabb() if body else AABB()
	check(body != null and is_zero_approx(box.position.y) and box.size.x <= 1.001 and box.position.z >= -.501,
		"fryer: stands on the floor inside its 1 m station (%.2f wide, %.2f tall)" % [box.size.x, box.size.y])
	var ok := true
	for side in ["l", "r"]:
		var b := f.find_child("basket_" + side, true, false) as MeshInstance3D
		var o := f.find_child("oil_" + side, true, false) as MeshInstance3D
		if b == null or o == null:
			ok = false
			continue
		var bb := b.get_aabb()
		var ob := o.get_aabb()
		ok = ok and bb.position.x + b.position.x > ob.position.x + o.position.x and bb.end.x + b.position.x < ob.end.x + o.position.x
	check(ok, "fryer: two separate baskets, each narrower than its own oil tank, so it can dip")
	var spot := f.find_child("fry_spot", true, false) as Node3D
	var dip := f.find_child("basket_l", true, false) as MeshInstance3D
	check(spot != null and dip != null and (Transform3D(Basis(), dip.position) * dip.get_aabb()).has_point(spot.position),
		"fryer: the spot where fries cook is inside the lowered basket")
	f.free()
## Duff OK'd Madison's lines (Dec 21, 2026), so no "needs Duff's OK" marker is left in the game, where
## one used to reach the screen (the Porch Pirates fight card). Locked tag-in bark: "Down but never out."
func test_madison_lines_cleared() -> void:
	var bad := []
	for path in _files("res://data", ["json"]) + _files("res://scenes", ["gd"]) + _files("res://scripts", ["gd"]):
		if FileAccess.get_file_as_string(path).contains("needs Duff's OK"):
			bad.append(path)
	check(bad.is_empty(), "no Madison OK marker left in game text %s" % [bad])
	var lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	check(str(lines.fights.porch_pirate.intro).contains("HERS"), "Porch Pirates card has Madison's line")
	check(lines.get("tag_in", []) == ["MADISON: Down but never out."], "Madison's tag-in bark is Duff's lock")

## Every milestone that opens quests says where to find them, and none says "later update":
## all 14 quests are in the game (M4, M5).
func test_milestone_quest_cards() -> void:
	var stale := []
	var no_where := []
	for m in Tune.MILESTONES:
		var r := Economy.reward(m)
		if r.quest == "":
			continue
		var body: String = Economy.quest_card(r)
		if body.findn("later update") != -1:
			stale.append(m)
		if body.find("GO OUT") == -1:
			no_where.append(m)
		for id in r.quest.split(","):  # where the quest itself says it is, not the district the milestone opens
			var q := Quests.get_quest(id)
			var where: String = Quests.district(q.district).name
			var named: bool = Array(body.split("\n")).any(func(l): return l.begins_with(where + ": ") and l.contains(q.name))
			var only: bool = body.contains("Find it in %s:" % where) or body.contains("Find them in %s:" % where)
			if not named and not only or (only and Array(r.quest.split(",")).any(func(o): return Quests.get_quest(o).district != q.district)):
				no_where.append([m, id, where])
	check(stale.is_empty(), "no milestone quest card says the quest opens in a later update %s" % [stale])
	check(no_where.is_empty(), "each milestone quest card sends you to the GO OUT door and to where each quest really is %s" % [no_where])

## Every sound and song the scenes ask for is in the game: a missing one plays nothing and says nothing.
func test_sounds_exist() -> void:
	var call_re := RegEx.create_from_string("(sfx|music)\\(([^\n]*)")
	var name_re := RegEx.create_from_string("\"([a-z][a-z0-9_]+)\"")
	var missing := []
	var seen := {}
	for path in _files("res://scenes", ["gd"]) + _files("res://scripts", ["gd"]):
		for m in call_re.search_all(FileAccess.get_file_as_string(path)):
			var first := name_re.search(m.get_string(2))
			if first == null or not m.get_string(2).strip_edges().begins_with("\""):
				continue
			var file := "res://audio/%s.%s" % [first.get_string(1), "wav" if m.get_string(1) == "sfx" else "ogg"]
			seen[file] = true
			if not ResourceLoader.exists(file) and not missing.has("%s in %s" % [file, path]):
				missing.append("%s in %s" % [file, path])
	check(seen.size() > 8 and missing.is_empty(), "all %d sounds and songs the scenes play are there %s" % [seen.size(), missing])

## Every card has a picture of the game's own places behind it: each quest step, each everyday fight, the bus and the
## bills. A step with a fight shows that fight's place with somebody from it, so a page can't promise the wrong one.
const BackdropArt = preload("res://tools/backdrop_art.gd")
const BACKDROP_KB := 110.0      ## one picture
const BACKDROPS_MB := 3.0       ## all of them, the city map too
func test_backdrops() -> void:
	var none := []
	var wrong := []
	var steps := 0
	var wanted := {"bus_ride": true, "walk_to_work": true, "home_bills": true, "home_morning": true}
	for q in Quests.data().quests:
		for i in q.steps.size():
			var step: Dictionary = q.steps[i]
			var id := Backdrops.for_step(q.id, i, step)
			steps += 1
			wanted[id] = true
			var what := "%s, %s: %s" % [q.name, step.title, id]
			if not Backdrops.has(id) or not BackdropArt.SHOTS.has(id):
				none.append(what)
				continue
			var shot: Dictionary = BackdropArt.SHOTS[id]
			if step.has("fight") and (shot.set != Encounters.get_fight(step.fight).set or not _in_it(shot, step.fight)):
				wrong.append("%s is %s" % [what, shot.set])
	check(steps > 0 and none.is_empty(), "backdrops: every one of the %d quest steps has its picture %s" % [steps, none])
	check(wrong.is_empty() and none.is_empty(), "backdrops: a step with a fight shows that fight's own place, with one of its foes in it %s" % [wrong])
	var everyday := []
	for enc in Encounters.LIST.keys() + Encounters.M5.keys():
		var id := Backdrops.for_fight(enc)
		wanted[id] = true
		if not Backdrops.has(id) or BackdropArt.SHOTS.get(id, {}).get("set", "") != Encounters.get_fight(enc).set or not _in_it(BackdropArt.SHOTS[id], enc):
			everyday.append(enc)
	var turns := []
	var turned := 0
	for q in Quests.data().quests:  # a choice that ends in a fight: its page and its way home show that fight, not the room he chose in
		for i in q.steps.size():
			for o in q.steps[i].get("choice", {}).get("options", []):
				for out in o.get("outcomes", [o]):
					var id := Backdrops.for_outcome(q.id, i, q.steps[i], out)
					turned += int(out.has("fight"))
					if id != (Backdrops.for_fight(out.fight) if out.has("fight") else Backdrops.for_step(q.id, i, q.steps[i])) or not Backdrops.has(id):
						turns.append("%s %d %s" % [q.id, i, o.label])
	check(turned == 4 and turns.is_empty(), "backdrops: the %d choices that turn into a fight show it %s" % [turned, turns])
	check(Backdrops.for_commute(2.5) == "bus_ride" and Backdrops.for_commute(0.0) == "bus_ride" and Backdrops.for_commute(-1.0) == "walk_to_work"
		and BackdropArt.SHOTS.walk_to_work.set == "street_day", "backdrops: with the fare he's on the bus, without it he's on foot, out on the street")
	check(everyday.is_empty(), "backdrops: every fight in the game has a picture of its own place and foes %s" % [everyday])
	var bad := []
	var total := 0.0
	for id in wanted.keys() + ["city_map"]:
		var bytes := _carried(Backdrops.path(id))
		total += bytes / 1048576.0
		var tex := load(Backdrops.path(id)) as Texture2D if ResourceLoader.exists(Backdrops.path(id)) else null
		if bytes <= 0 or tex == null or tex.get_width() < 1000 or tex.get_height() < 460 or bytes > BACKDROP_KB * 1024 * (2.6 if id == "city_map" else 1.0):
			bad.append("%s %.0f KB" % [id, bytes / 1024.0])
	check(_carried("res://models/backdrops/nobody_took_this.webp") == 0, "backdrops: a picture whose packed copy is missing weighs nothing, and nothing is a failure below")
	check(bad.is_empty() and total < BACKDROPS_MB, "backdrops: %d pictures load, big enough for a phone and light enough to carry, %.2f MB together %s" % [wanted.size() + 1, total, bad])
	var spare := []
	for f in _files("res://models/backdrops", ["webp"]):
		var id: String = f.get_file().get_basename()
		if not wanted.has(id) and id != "city_map":
			spare.append(id)
	check(spare.is_empty(), "backdrops: no picture is carried that no card shows %s" % [spare])

## How big a picture is as the phone gets it: Godot's own packed copy, not the file in the repo.
func _carried(path: String) -> int:
	var how := ConfigFile.new()
	if how.load(path + ".import") != OK:
		return 0
	return FileAccess.get_file_as_bytes(how.get_value("remap", "path", "")).size()

func _in_it(shot: Dictionary, enc: String) -> bool:
	return Encounters.get_fight(enc).foes.any(func(f): return shot.who.any(func(w): return w[0] == f.model))

## The icon is a picture of the game (it was a yellow square with letters on it), in every size a phone asks for, and
## the first thing on the screen is the studio's own badge, whole, instead of the engine's.
func test_icon_and_boot() -> void:
	var path: String = ProjectSettings.get_setting("application/config/icon")
	var tex := load(path) as Texture2D if ResourceLoader.exists(path) else null
	check(path != "res://icon.svg" and tex != null and tex.get_size() == Vector2(512, 512), "icon: a 512 px picture, not the old letters (%s)" % path)
	if tex:
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.resize(48, 48, Image.INTERPOLATE_LANCZOS)
		var tones := {}
		for y in 48:
			for x in 48:
				var c := img.get_pixel(x, y)
				tones[Vector3i(int(c.r * 7.99), int(c.g * 7.99), int(c.b * 7.99))] = true
		check(tones.size() > 60, "icon: at 48 px it is still a picture (%d tones; the old one had a handful)" % tones.size())
	var ex := ConfigFile.new()
	ex.load("res://export_presets.cfg")
	var sizes := []
	for key in [["main_192x192", 192], ["adaptive_foreground_432x432", 432], ["adaptive_background_432x432", 432]]:
		var f: String = ex.get_value("preset.1.options", "launcher_icons/" + key[0], "")
		var t := Image.load_from_file(ProjectSettings.globalize_path(f)) if f != "" and FileAccess.file_exists(f) else null
		if t == null or t.get_size() != Vector2i.ONE * key[1]:
			sizes.append(key[0])
	check(sizes.is_empty(), "icon: Android gets its launcher icon and both adaptive layers at their sizes %s" % [sizes])
	var boot: String = ProjectSettings.get_setting("application/boot_splash/image", "")
	var shown := Image.load_from_file(ProjectSettings.globalize_path(boot)) if boot != "" and FileAccess.file_exists(boot) else null
	check(boot.ends_with(".png") and shown != null and shown.get_width() >= 700 and shown.get_width() > shown.get_height() * 1.6,
		"opening screen: the studio badge is there, wide enough to stand clear of a phone's edges (%s)" % boot)
	check(int(ProjectSettings.get_setting("application/boot_splash/minimum_display_time", 0)) >= 1000 and bool(ProjectSettings.get_setting("application/boot_splash/show_image", true)),
		"opening screen: it stays up long enough to read")

## One app for both kinds of phone (Duff, Dec 30: "Yes, add 32-bit"), and still the app people already have.
func test_android_phones() -> void:
	var ex := ConfigFile.new()
	ex.load("res://export_presets.cfg")
	var on := func(what: String): return ex.get_value("preset.1.options", what, null)
	check(ex.get_value("preset.1", "name", "") == "Android" and on.call("architectures/arm64-v8a") and on.call("architectures/armeabi-v7a"), "Android: 64-bit phones and 32-bit ones")
	check(on.call("package/unique_name") == "com.duffpowell.wrr" and int(on.call("version/code")) >= 10 and on.call("package/signed"), "Android: the same app, never an older version, signed")

func test_batch1_rules() -> void:
	preload("res://tests/batch1_rules.gd").run(check)


func test_counter() -> void:
	load("res://tests/counter_rules.gd").run(check)

func test_reactions() -> void:
	load("res://tests/reaction_rules.gd").run(check, self)

func test_idles() -> void:
	load("res://tests/idle_rules.gd").run(check)
	var room := Node3D.new()
	root.add_child(room)
	load("res://tests/idle_rules.gd").used(check, room)
	room.free()

func test_held() -> void:
	load("res://tests/held_rules.gd").run(check)
	load("res://tests/hands_rules.gd").run(check)

func test_variety() -> void:
	load("res://tests/variety_rules.gd").run(check)

func test_additions_rules() -> void:
	preload("res://tests/additions_rules.gd").run(check)
