extends SceneTree
## WRR-MONTH-PREP-001: read-only probe of the legacy daily-event roller (scripts/daily.gd) against the
## WRR-MONTH-001 design criteria. Calls pure functions only; writes nothing, touches no save.
## Run: godot --headless --path . --script tools/wrr_month/probe_legacy_daily.gd [-- SEEDS]
## Output: one line per finding, then PROBE DONE (findings are measurements, not PASS/FAIL gates).
const Daily := preload("res://scripts/daily.gd")
const Shift := preload("res://scripts/shift.gd")
const FIRST_WEEKDAY := 4   # day 1 is a Friday (main.DAY_NAMES: 0 Monday .. 6 Sunday)

func _tone(e: Dictionary) -> String:
	var s := float(e.get("money", 0)) + float(e.get("happy", 0)) + float(e.get("energy", 0)) * 0.5 \
		+ (float(e.get("shift_pay", 1.0)) - 1.0) * 40.0
	return "positive" if s > 0.0 else ("negative" if s < 0.0 else "neutral")

func _run_month(seed_v: int, beaten: int) -> Array:
	var recent: Array = []
	var out: Array = []
	for day in range(1, Daily.MONTH_LEN + 1):
		var id := Daily.roll(day, (FIRST_WEEKDAY + day - 1) % 7, recent, beaten, seed_v)
		recent = Daily.remember(recent, id)
		out.append(id)
	return out

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[0]) if args.size() > 0 else 1000
	var events: Array = Daily.events_data().get("events", [])
	var no_repeat := int(Daily.events_data().get("no_repeat", 5))
	print("legacy events=%d chance=%s no_repeat=%d month_len=%d months=%s" % [events.size(),
		str(Daily.events_data().get("chance")), no_repeat, Daily.MONTH_LEN, str(Daily.MONTHS)])
	var headline_days: Array = []
	for d in range(1, Daily.MONTH_LEN + 1):
		if bool(Daily.entry(d).get("headline", false)): headline_days.append(d)
	print("calendar headline days=%s (random events skipped there)" % str(headline_days))
	# determinism: same seed twice in one process
	var det_ok := true
	for s in range(1, 51):
		if _run_month(s, 5) != _run_month(s, 5): det_ok = false
	print("determinism same-process 50 seeds: %s" % ("identical" if det_ok else "DIFFERENT"))
	var digest := ""
	for s in range(1, 6): digest += ",".join(PackedStringArray(_run_month(s, 5))) + "|"
	print("cross-process digest seeds1-5 sha256=%s" % digest.sha256_text().substr(0, 16))
	for beaten in [0, 5]:
		var quiet := 0; var total := 0; var dup := 0; var on_headline := 0
		var counts := {}; var tones := {"positive": 0, "negative": 0, "neutral": 0}
		var quiet_months := 0; var max_streak := 0
		for s in range(1, seeds + 1):
			var m := _run_month(s * 7919 + 13, beaten)
			var streak := 0; var mq := 0
			for i in m.size():
				total += 1
				var id: String = m[i]
				if id == "":
					quiet += 1; mq += 1; streak = 0
					continue
				streak += 1; max_streak = maxi(max_streak, streak)
				if headline_days.has(i + 1): on_headline += 1
				counts[id] = int(counts.get(id, 0)) + 1
				tones[_tone(Daily.event(id))] += 1
				for j in range(maxi(0, i - no_repeat), i):
					if m[j] == id: dup += 1
			if mq == Daily.MONTH_LEN: quiet_months += 1
		print("beaten=%d seeds=%d days=%d quiet=%.1f%% events_on_headline_days=%d repeats_within_%d_days=%d longest_event_streak=%d all_quiet_months=%d" % [
			beaten, seeds, total, 100.0 * quiet / total, on_headline, no_repeat, dup, max_streak, quiet_months])
		print("  tone of rolled events (by effect sign): %s" % str(tones))
		var keys := counts.keys(); keys.sort()
		var parts: PackedStringArray = []
		for k in keys: parts.append("%s=%d" % [k, counts[k]])
		print("  per-event: %s" % ", ".join(parts))
		var never: PackedStringArray = []
		for e in events:
			if not counts.has(str(e["id"])): never.append(str(e["id"]))
		print("  never rolled: %s" % (", ".join(never) if never.size() else "none"))
	# $72 coupling: WRR day.gd computes pay as compute_pay(full, state.stations.size(), A) * Daily.shift_pay("").
	# Its six player stations append 8 legacy slots (STATION_BATCHES: fryer and pass add two each) = Shift.FULL.
	var slots := Shift.FULL.size()
	var base := int(round(Shift.compute_pay("full", slots, "A", 0, 0.0, 0).total * Daily.shift_pay("")))
	print("WRR pay with no event (day.gd formula, %d legacy slots) = $%d" % [slots, base])
	print("trap: counting the 6 player stations instead gives $%d" % Shift.compute_pay("full", 6, "A", 0, 0.0, 0).total)
	var movers: PackedStringArray = []
	for e in events:
		var p := int(round(Shift.compute_pay("full", slots, "A", 0, 0.0, 0).total * Daily.shift_pay(str(e["id"]))))
		if p != base: movers.append("%s->$%d" % [str(e["id"]), p])
	print("legacy events that would move the fixed pay if passed to that formula: %s" % (", ".join(movers) if movers.size() else "none"))
	print("PROBE DONE")
	quit(0)
