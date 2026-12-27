extends RefCounted
## WRR additions: rule and actual save/load regressions. No screen or physical-device claim.

static func cents(value: float) -> int:
	return roundi(value * 100.0)

static func old_plan(day: int, seed_value: int) -> Dictionary:
	if day == 1: return {"after_shift": "bus_stop"}
	if day == 2: return {"morning": "bus_seat", "after_shift": "dine_dash", "evening": "porch_pirate"}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + day * 104729
	var p := {"after_shift": ["bus_stop", "dine_dash"][rng.randi() % 2]}
	if rng.randf() < .35: p["morning"] = "bus_seat"
	if rng.randf() < .3: p["evening"] = "porch_pirate"
	return p

static func run(check: Callable) -> void:
	var g = load("res://scripts/game.gd").new()
	g.save_path = "user://test_additions_save.json"
	g.new_game()
	g.lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	var repeats := 0
	var mismatches := 0
	var full_moon := 0
	for sd in range(100):
		g.run_seed = sd
		var previous := []
		for d in range(1, Cal.college_day()):
			g.day = d
			var p: Dictionary = g.day_plan()
			var old := old_plan(d, sd)
			var porch: String = old.get("evening", "")
			if Family.mod(g.today(), "fight", 0.0) > 0:
				porch = "porch_pirate"
				full_moon += 1
			var chain := [p.after_shift, p.get("evening", "")]
			if chain == previous: repeats += 1
			if p.get("morning", "") != old.get("morning", "") or chain[1] != porch: mismatches += 1
			previous = chain
	check.call(repeats == 0, "21,000 seeded day plans: no consecutive identical evening chain")
	check.call(mismatches == 0 and full_moon > 0, "rotation preserves seeded commute and doorstep draws, including full moon")
	check.call(Encounters.plan(1) == old_plan(1, 0) and Encounters.plan(2) == old_plan(2, 0), "fixed opening days are unchanged")
	check.call(Encounters.get_fight("dine_dash", false, 2).foes.size() == 3 and Encounters.get_fight("dine_dash", false, 4).foes.size() == 5, "first Dine and Dash stays three foes and later remains five")

	for grade in Economy.GRADES:
		var p := Economy.pay(grade, 1.25, .35, 1.5)
		var expected := 6600 + 210 + Economy.GRADES.find(grade) * 120
		check.call(cents(p.wage) == expected and cents(p.total) == cents(p.wage) + cents(p.tips) + cents(p.bonus),
			"%s: grade premium plus permanent raise and tips/bonus reconcile" % grade)
	check.call(Economy.pay("F").wage == 66.0 and Economy.pay("A+").wage == 72.0, "$11/hour floor and $1/hour maximum grade premium")
	check.call(Economy.money(25000.01) == "$25,000.01" and Economy.money(999.99) == "$999.99", "large balances retain their actual pennies")
	check.call(Economy.bills_total(1) == 35.0, "day one base bills unchanged")
	var by_night := []
	for d in range(2, 7): by_night.append(Economy.bills(d)[1].amount)
	check.call(by_night == [7.0, 9.0, 8.0, 6.0, 7.0] and Tune.STAGE_BILLS.baby.amount == 9.0, "different supply bills repeat predictably without changing age defaults")
	check.call(Economy.bills_total(5, {"mods": {"bills": 8}}) == Economy.bills_total(5) + 8.0, "existing bills twist applies on top of nightly variance")

	var evening_keys := ["evening_open", "evening_spent", "activity/evening:family", "activity/evening:bond", "activity/evening:strength"]
	for stage in ["toddler", "kid", "big_kid", "teen", "college"]:
		evening_keys.append("family_time/%s/evening" % stage)
	for key in evening_keys:
		g.day = 1
		var odd: String = g.home_line(key)
		g.day = 2
		var even: String = g.home_line(key)
		g.day = 3
		check.call(odd != "" and even != "" and odd != even and g.home_line(key) == odd and odd == g.line(key),
			"alternating evening narration: %s" % key)
	g.day = 2
	check.call(g.home_line("morning_open") == g.line("morning_open") and g.home_line("night_open") == g.line("night_open") and g.home_line("activity/night:strength") == g.line("activity/night:strength"), "other home narration unchanged")

	# A fixture in the existing v7 schema: after payroll and an already-settled old-plan alley fight,
	# on an odd day where the new fresh schedule would offer the bus stop instead.
	var old := {"version": 7, "day": 3, "slot": "shift", "activity_done": false, "cash": 81.25, "fund": 99.99, "owed": 2.75,
		"strength": 8, "family": 0, "bond": 0, "perks": [], "quests": [], "milestones": [], "photos": {},
		"fights_won": 4, "fights_lost": 0, "last_grade": "B", "last_tips": 28.0, "last_pay": 94.0, "moves": [],
		"run_seed": 42, "events_seen": [], "twist_day": 3, "buffs": {}, "texts": {}, "losses": 0, "bad_shifts": 0, "event_day": 0,
		"quest_state": {}, "flags": [], "districts": ["downtown"], "wage_bonus": 0.0, "credits_seen": false, "ng_level": 0,
		"done_today": ["paid", "fight:dine_dash"], "pending_moments": []}
	var file := FileAccess.open(g.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	check.call(g.load_game() and g.to_dict() == old and g.resume_target() == "after_shift", "existing v7 mid-run save opens with exact ledger, progress and schema")
	check.call(Encounters.plan(g.day, g.run_seed).after_shift == "bus_stop" and g.day_plan().after_shift == "dine_dash" and g.done_today.has("fight:" + g.day_plan().after_shift), "Continue skips the already settled legacy walk-home fight, not a new one")
	var before_cash: int = cents(g.cash)
	var before_fund: int = cents(g.fund)
	check.call(g.deposit(.01) == [100] and cents(g.cash) == before_cash - 1 and cents(g.fund) == before_fund + 1 and Economy.bus_fare(g.perks) == 0.0, "one penny crosses exactly $100, grants the bus pass once")
	check.call(g.load_game() and g.milestones == [100] and g.pending_moments == [100] and g.last_pay == 94.0, "cold save retains $100 award and original payroll")
	var due: int = cents(g.bills_total() + g.owed)
	var available: float = g.spare()
	check.call(cents(available) == cents(g.cash) - due, "SPARE now reserves actual varied bills and owed; bus pass is free")
	g.deposit(available)
	var summary: Dictionary = g.end_day()
	check.call(cents(summary.due) == due and cents(summary.paid) == due and cents(g.cash) == 0 and cents(g.owed) == 0, "jar SPARE and actual nightly settlement reconcile to the cent")
	check.call(g.load_game() and g.day == 4 and g.slot == "morning" and g.done_today.is_empty() and g.day_plan().after_shift == "dine_dash", "next-day cold Continue clears only the daily markers")
	check.call(g.milestones.count(100) == 1 and g.perks.count("bus_pass") == 1, "milestone and bus pass are not repeated")
	g.new_game()
	g.day = 8
	g.cash = 72.51
	g.owed = 1.27
	var wage_before: int = cents(g.cash)
	var jar_before: int = cents(g.fund)
	var p: Dictionary = g.get_paid("A", 1.5)
	check.call(cents(g.cash) - wage_before == cents(p.wage) + cents(p.tips) and cents(g.fund) - jar_before == cents(p.bonus), "wage/tips are spendable; time bonus still goes only into the jar")
	g.cash = 10.31
	var total_due: int = cents(g.bills_total() + g.owed)
	var short: Dictionary = g.end_day()
	check.call(cents(short.paid) == 1031 and cents(short.owed) == total_due - 1031 and cents(g.cash) == 0, "partial bills payment carries exact cents forward")
	g.delete_save()
	g.free()
