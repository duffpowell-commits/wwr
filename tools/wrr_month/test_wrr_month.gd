extends SceneTree
## WRR-MONTH-PROTO-001 headless tests (pure module, no scenes, no runtime integration).
## godot --headless --path . --script tools/wrr_month/test_wrr_month.gd [-- seeds]
## Last line: "WRR MONTH: N passed, 0 failed". Criteria M1-M9 (+ seed precision, Codex review of 078f26b) from the month prep (PR #255); docs/wrr/MONTH_PROTO_001.md.
const M = preload("res://tools/wrr_month/wrr_month.gd")
var passed := 0
var failed := 0

func check(ok: bool, name: String) -> void:
	if ok: passed += 1; print("PASS ", name)
	else: failed += 1; print("FAIL ", name)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds: int = int(args[0]) if args.size() > 0 else 1000
	var data: Dictionary = M.load_template("res://tools/wrr_month/november.json")
	check(not data.is_empty() and data.get("days", 0) == 30, "template loads (30 days, November)")
	test_reload(data)
	test_once_only(data)
	test_month_shape(data, seeds)
	test_deferred_bills(data)
	test_consequence(data)
	test_endings(data)
	test_pay(data)
	test_seed_precision(data)
	for seed in [0, 7, 29, 2147483647]:
		test_terminal_day(data, seed)
	print("WRR MONTH: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

## Play a whole month: wake each day, take the default option, no extra shifts. Returns the state.
func play(data: Dictionary, seed: int, choose := {}, extra_days := []) -> Dictionary:
	var s: Dictionary = M.new_run(data, seed)
	for d in range(1, data.days + 1):
		M.wake(data, s, d)
		var pick: Dictionary = M.pick_for(s, d)
		if not pick.is_empty() and choose.has(pick.id): M.choose(data, s, d, choose[pick.id])
		if d in extra_days: M.take_extra_shift(data, s, d)
		M.end_day(data, s, d)
	return s

## M1 + M6: same seed/day -> same pick; a reload (save dict round-trip) on the same morning never rerolls
## and never re-applies effects.
func test_reload(data: Dictionary) -> void:
	var a := play(data, 7); var b := play(data, 7)
	check(a.picks == b.picks and a.cash == b.cash, "M1 same seed gives the same month")
	var s: Dictionary = M.new_run(data, 11)
	for d in range(1, 13): M.wake(data, s, d); M.end_day(data, s, d)
	M.wake(data, s, 13)
	var before := {"cash": s.cash, "energy": s.energy, "rel": s.rel.duplicate(), "pick": M.pick_for(s, 13)}
	var stable := true
	for i in 5:
		s = M.from_save(JSON.parse_string(JSON.stringify(M.to_save(s))))
		M.wake(data, s, 13)
		stable = stable and s.cash == before.cash and s.energy == before.energy and s.rel == before.rel and M.pick_for(s, 13) == before.pick
	check(stable, "M1/M6 five reloads on one morning: same pick, effects applied once")

## M2: a negative event's cost lands exactly once across save, reload and a kill before the next save.
func test_once_only(data: Dictionary) -> void:
	var s: Dictionary = M.new_run(data, 3)
	var neg_day := -1
	for d in range(1, data.days + 1):
		var cash0: int = s.cash
		M.wake(data, s, d)
		var p: Dictionary = M.pick_for(s, d)
		if not p.is_empty() and p.tone == "negative" and int(p.get("effects", {}).get("cash", 0)) < 0:
			neg_day = d
			var saved: Dictionary = JSON.parse_string(JSON.stringify(M.to_save(s)))
			var after: int = s.cash
			var killed: Dictionary = M.from_save(saved) # kill before the next save, reload the last save
			M.wake(data, killed, d); M.wake(data, killed, d)
			check(killed.cash == after and after == cash0 + int(p.effects.cash), "M2 negative cost charged once (day %d)" % d)
			break
		M.end_day(data, s, d)
	check(neg_day > 0, "M2 found a negative cash event to test")

## M3, M4, M5, M6 over many seeds.
func test_month_shape(data: Dictionary, seeds: int) -> void:
	var quiet := 0; var days := 0; var all_quiet := 0; var no_quiet := 0; var no_pos := 0; var no_neg := 0
	var over_one := 0; var repeats := 0
	for seed in range(1, seeds + 1):
		var s := play(data, seed)
		var q := 0; var pos := 0; var neg := 0
		for d in range(1, data.days + 1):
			var p: Dictionary = M.pick_for(s, d)
			days += 1
			if int(s.headlines.get(str(d), 0)) == 0: q += 1 # quiet = no headline at all (a bill notice is a headline)
			if p.is_empty(): continue
			if p.tone == "positive": pos += 1
			if p.tone == "negative": neg += 1
			if s.headlines.get(str(d), 0) > 1: over_one += 1
			for k in range(1, M.NO_REPEAT + 1):
				var prev: Dictionary = M.pick_for(s, d - k)
				if d - k >= 1 and not prev.is_empty() and prev.id == p.id: repeats += 1
		quiet += q
		if q == data.days: all_quiet += 1
		if q == 0: no_quiet += 1
		if pos == 0: no_pos += 1
		if neg == 0: no_neg += 1
	var rate := float(quiet) / days
	print("  quiet=%.1f%% over %d seeds" % [rate * 100.0, seeds])
	check(rate >= .25 and rate <= .40, "M3 quiet days inside 25-40%% (%.1f%%)" % (rate * 100.0))
	check(all_quiet == 0 and no_quiet == 0, "M3 no all-quiet month, no month without a quiet day")
	check(no_pos == 0 and no_neg == 0, "M4 every month has a positive and a negative event")
	check(over_one == 0, "M5 at most one headline per day")
	check(repeats == 0, "M6 no repeat inside %d days" % M.NO_REPEAT)

## M5: a bill due on a headline day waits for the next free day and is charged once, never lost.
func test_deferred_bills(data: Dictionary) -> void:
	var ok := true; var moved := 0
	for seed in range(1, 201):
		var s := play(data, seed)
		for b in data.bills:
			var paid: Array = s.bills_paid.filter(func(x): return x.id == b.id)
			ok = ok and paid.size() == 1 and int(paid[0].day) >= int(b.due)
			if paid.size() == 1 and int(paid[0].day) > int(b.due): moved += 1
	check(ok, "M5 every bill paid exactly once, on or after its due day")
	check(moved > 0, "M5 some bills were deferred past a headline (%d)" % moved)

## M7: a flag set by a choice on day d is still set after save/reload and fires its callback later.
func test_consequence(data: Dictionary) -> void:
	var fired := 0; var tried := 0
	for seed in range(1, 301):
		var s: Dictionary = M.new_run(data, seed); var covered := false
		for d in range(1, data.days + 1):
			M.wake(data, s, d)
			var p: Dictionary = M.pick_for(s, d)
			if not p.is_empty() and p.id == "vendor_short" and not covered: covered = M.choose(data, s, d, "cover")
			M.end_day(data, s, d)
			s = M.from_save(JSON.parse_string(JSON.stringify(M.to_save(s))))
		if covered: tried += 1
		if covered and s.flags.has("vendor_owes") and s.callbacks.has("vendor_returns"): fired += 1
	check(tried > 0 and fired == tried, "M7 vendor flag survives reloads and its callback fires (%d/%d seeds)" % [fired, tried])

## M8: a scripted route reaches all three endings (all-three epilogue) with at most MAX_EXTRA_PER_WEEK shifts a week.
func test_endings(data: Dictionary) -> void:
	var best := {}
	for seed in range(1, 51):
		var choose := {}
		for e in data.events: if e.has("options"): choose[e.id] = e.options[e.options.size() - 1].id
		var s := play(data, seed, choose, [3, 10, 17, 24])
		var end: Dictionary = M.ending(data, s)
		var per_week_ok := true
		for w in s.extra_by_week.values(): per_week_ok = per_week_ok and int(w) <= M.MAX_EXTRA_PER_WEEK
		if end.all_three and per_week_ok: best = end; break
	check(not best.is_empty(), "M8 all-three ending reachable without grinding")
	var lazy: Dictionary = M.ending(data, play(data, 5))
	check(not lazy.all_three, "M8 doing nothing does not get the all-three ending")
	check(data.has("gala_day") and int(data.gala_day) == 30, "M8 day 30 is the gala/epilogue")
	var fresh: Dictionary = M.fresh_run(data, play(data, 5))
	check(fresh.day == 0 and fresh.cash == int(data.start.cash) and fresh.seed != 5, "M8 fresh run after day 30")

## M9: base shift pay is the fixed $72 every day; extra shifts are a separate line, capped per week.
func test_pay(data: Dictionary) -> void:
	var s := play(data, 9, {}, [1, 2, 3, 4, 8])
	var fixed := true
	for d in range(1, data.days + 1): fixed = fixed and M.base_pay(s, d) == 72
	check(fixed, "M9 base shift pay is $72 on every day, event days included")
	check(int(s.extra_by_week.get("1", 0)) == M.MAX_EXTRA_PER_WEEK, "M9 extra shifts capped at %d a week" % M.MAX_EXTRA_PER_WEEK)
	check(int(s.extra_income) == int(data.extra_shift_pay) * (M.MAX_EXTRA_PER_WEEK + 1) and s.income_lines.has("extra_shift"), "M9 extra-shift income is its own line")

## Codex review of 078f26b: an integer seed above 2^53 changed through a JSON round trip and day 1 diverged.
## Seeds are constrained to 31 bits at new_run, so every stored seed survives JSON exactly.
func test_seed_precision(data: Dictionary) -> void:
	var big := 9007199254740993
	var s: Dictionary = M.new_run(data, big)
	var ok: bool = int(s.seed) >= 0 and int(s.seed) <= M.SEED_MASK
	var r: Dictionary = M.from_save(JSON.parse_string(JSON.stringify(M.to_save(s))))
	ok = ok and int(r.seed) == int(s.seed)
	M.wake(data, s, 1); M.wake(data, r, 1)
	check(ok and M.pick_for(s, 1) == M.pick_for(r, 1), "seed precision: a seed above 2^53 is held to 31 bits and survives JSON (day 1 identical)")
	var neg: Dictionary = M.new_run(data, -5)
	check(int(neg.seed) >= 0 and int(neg.seed) <= M.SEED_MASK, "seed precision: a negative seed is held to 31 bits too")

## Repeated input and JSON reloads after the gala must preserve the entire ending.
func test_terminal_day(data: Dictionary, seed: int) -> void:
	var s := play(data, seed)
	var final_day := int(data.days)
	check(int(s.day) == final_day and M.pick_for(s, final_day).get("gala", false), "day 30 closes on the gala")
	var verdict := M.ending(data, s)
	for attempt in 2:
		if attempt == 1:
			s = M.from_save(JSON.parse_string(JSON.stringify(M.to_save(s))))
		var before := s.duplicate(true)
		var accepted := false
		for day in [final_day, final_day + 1, final_day + 1]:
			M.wake(data, s, day)
			if M.choose(data, s, day, "stop_by"): accepted = true
			if M.take_extra_shift(data, s, day): accepted = true
			M.end_day(data, s, day)
		check(not accepted and s == before and M.ending(data, s) == verdict,
			"completed month is immutable, seed %d replay/reload pass %d" % [seed, attempt])
	var fresh := M.fresh_run(data, s)
	M.wake(data, fresh, 1)
	M.end_day(data, fresh, 1)
	check(int(fresh.day) == 1 and int(fresh.income_lines.shift) == 72, "fresh month earns its first ordinary shift")
