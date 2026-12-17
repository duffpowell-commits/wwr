extends RefCounted
## WRR-MONTH-PROTO-001: a 30-day month of day-to-day events for WRR, as pure functions over a plain Dictionary.
## Prototype only: no scenes, no autoloads, not wired into the game or its save. Legacy scripts/daily.gd and its
## data are not used or changed (MONTH_001_PREP.md trap 1). The fixed $72 shift pay is never touched by an event;
## optional extra shifts are a separate income line, capped per week.
##
## One headline a day, in this order: authored day > random event > bill notice. A bill waits at most one day:
## once overdue it takes the next day without an authored headline, and no random event rolls that day.
## A day's pick is rolled once from (seed, day), stored in the state, and its effects are applied once, so
## reloading a morning never rerolls or charges twice. Tests: tools/wrr_month/test_wrr_month.gd.

const BASE_PAY := 72 # main shift, fixed (8 legacy pay slots, not the 6 stations)
const NO_REPEAT := 5 # days before the same random event can roll again
const MAX_EXTRA_PER_WEEK := 2
const SAVE_VERSION := 1
const SEED_MASK := 0x7fffffff # seeds held to 31 bits: JSON (float64) keeps them exact

static func load_template(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

static func new_run(data: Dictionary, seed: int) -> Dictionary:
	return {
		"v": SAVE_VERSION, "seed": seed & SEED_MASK, "day": 0,
		"cash": int(data.start.cash), "energy": int(data.start.energy),
		"rel": {}, "fulfill": 0, "flags": {}, "callbacks": {}, "pending_callbacks": [],
		"picks": {}, "applied": {}, "chosen": {}, "headlines": {},
		"bills_paid": [], "extra_by_week": {}, "extra_income": 0, "income_lines": {},
	}

static func week_of(day: int) -> int:
	return (day - 1) / 7 + 1

static func base_pay(_s: Dictionary, _day: int) -> int:
	return BASE_PAY

static func is_workday(day: int) -> bool:
	return day % 7 != 0

static func pick_for(s: Dictionary, day: int) -> Dictionary:
	return s.picks.get(str(day), {})

static func _authored(data: Dictionary, day: int) -> Dictionary:
	for a in data.authored:
		if int(a.day) == day: return a
	return {}

static func _rng(seed: int, day: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, day, "wrr_month"])
	return r

## Rolls the day's random event (or none). Pure: depends only on seed, day and the stored earlier picks.
static func _roll(data: Dictionary, s: Dictionary, day: int) -> Dictionary:
	var r := _rng(int(s.seed), day)
	if r.randf() >= float(data.event_chance): return {}
	var recent := []
	for k in range(1, NO_REPEAT + 1):
		var p := pick_for(s, day - k)
		if not p.is_empty(): recent.append(p.id)
	var theme: String = data.weeks[mini(week_of(day), data.weeks.size()) - 1]
	var pool := []; var total := 0.0
	for e in data.events:
		if e.id in recent: continue
		if e.has("window") and (day < int(e.window[0]) or day > int(e.window[1])): continue
		var w := float(e.get("weight", 1)) * (2.0 if e.get("theme", "") == theme else 1.0)
		pool.append([e, w]); total += w
	if pool.is_empty(): return {}
	var x := r.randf() * total
	for pw in pool:
		x -= pw[1]
		if x <= 0.0: return pw[0]
	return pool[-1][0]

static func _apply(s: Dictionary, fx: Dictionary, day: int) -> void:
	s.cash = int(s.cash) + int(fx.get("cash", 0))
	s.energy = clampi(int(s.energy) + int(fx.get("energy", 0)), 0, 100)
	s.fulfill = int(s.fulfill) + int(fx.get("fulfill", 0))
	for npc in fx.get("rel", {}):
		s.rel[npc] = int(s.rel.get(npc, 0)) + int(fx.rel[npc])
	if fx.has("flag"): s.flags[fx.flag] = day
	if fx.has("callback"):
		var cb: Dictionary = fx.callback
		s.pending_callbacks.append({"id": cb.id, "due": day + int(cb.get("after", 1)), "effects": cb.get("effects", {})})

## Closing the final evening seals this run. A fresh run has its own state.
static func _within_month(data: Dictionary, s: Dictionary, day: int) -> bool:
	var last_day := int(data.days)
	return day >= 1 and day <= last_day and int(s.day) < last_day

## Morning. Safe to call any number of times for the same day (reloads): rolls once, applies once.
static func wake(data: Dictionary, s: Dictionary, day: int) -> void:
	if not _within_month(data, s, day): return
	var key := str(day)
	if not s.picks.has(key):
		var a := _authored(data, day)
		if not a.is_empty(): s.picks[key] = a
		elif _overdue_bill(data, s, day): s.picks[key] = {} # a bill that already waited a day takes the slot
		else: s.picks[key] = _roll(data, s, day)
	if s.applied.has(key): return
	s.applied[key] = true
	var pick := pick_for(s, day)
	var heads := 0
	if not pick.is_empty():
		heads = 1
		_apply(s, pick.get("effects", {}), day)
	# Callbacks set by earlier choices (not a headline: they ride along with the day).
	var still := []
	for cb in s.pending_callbacks:
		if int(cb.due) <= day:
			s.callbacks[cb.id] = day
			_apply(s, cb.effects, day)
		else:
			still.append(cb)
	s.pending_callbacks = still
	# One bill notice, only on a day with no other headline; later bills wait.
	if heads == 0:
		for b in data.bills:
			if int(b.due) > day or _paid(s, b.id): continue
			s.cash = int(s.cash) + int(b.cash)
			s.bills_paid.append({"id": b.id, "day": day})
			heads = 1
			break
	s.headlines[key] = heads

static func _overdue_bill(data: Dictionary, s: Dictionary, day: int) -> bool:
	for b in data.bills:
		if int(b.due) < day and not _paid(s, b.id): return true
	return false

static func _paid(s: Dictionary, id: String) -> bool:
	for p in s.bills_paid:
		if p.id == id: return true
	return false

## Pick an option of today's event. Once per day; a second call is ignored.
static func choose(data: Dictionary, s: Dictionary, day: int, option_id: String) -> bool:
	if not _within_month(data, s, day): return false
	var key := str(day)
	var pick := pick_for(s, day)
	if pick.is_empty() or not pick.has("options") or s.chosen.has(key): return false
	for o in pick.options:
		if o.id == option_id:
			s.chosen[key] = option_id
			_apply(s, o.get("effects", {}), day)
			return true
	return false

## Optional extra shift: separate income line, energy cost, capped per week. Returns false when refused.
static func take_extra_shift(data: Dictionary, s: Dictionary, day: int) -> bool:
	if not _within_month(data, s, day): return false
	var wk := str(week_of(day))
	if int(s.extra_by_week.get(wk, 0)) >= MAX_EXTRA_PER_WEEK: return false
	s.extra_by_week[wk] = int(s.extra_by_week.get(wk, 0)) + 1
	var pay := int(data.extra_shift_pay)
	s.extra_income = int(s.extra_income) + pay
	s.income_lines["extra_shift"] = int(s.income_lines.get("extra_shift", 0)) + pay
	s.cash = int(s.cash) + pay
	s.energy = clampi(int(s.energy) + int(data.extra_shift_energy), 0, 100)
	return true

## Evening: the fixed main shift on workdays (an unchosen event takes its first option), then the day closes.
static func end_day(data: Dictionary, s: Dictionary, day: int) -> void:
	if not _within_month(data, s, day): return
	if int(s.day) >= day: return
	var pick := pick_for(s, day)
	if pick.has("options") and not s.chosen.has(str(day)): choose(data, s, day, pick.options[0].id)
	if is_workday(day):
		s.cash = int(s.cash) + base_pay(s, day)
		s.income_lines["shift"] = int(s.income_lines.get("shift", 0)) + base_pay(s, day)
	s.day = day

static func ending(data: Dictionary, s: Dictionary) -> Dictionary:
	var rel := 0
	for v in s.rel.values(): rel += int(v)
	var e: Dictionary = data.endings
	var fin := int(s.cash) >= int(e.financial.cash)
	var friends := rel >= int(e.relationship.rel)
	var full := int(s.fulfill) >= int(e.fulfillment.fulfill)
	return {"financial": fin, "relationship": friends, "fulfillment": full, "all_three": fin and friends and full,
		"cash": int(s.cash), "rel": rel, "fulfill": int(s.fulfill)}

## Day 30 closes the month; a fresh run starts over (no carry-over in the first milestone).
static func fresh_run(data: Dictionary, old: Dictionary) -> Dictionary:
	return new_run(data, int(hash([int(old.seed), "fresh"])) & 0x7fffffff)

static func to_save(s: Dictionary) -> Dictionary:
	return s.duplicate(true)

## JSON round-trips turn ints into floats; normalise the counters back.
static func from_save(d: Dictionary) -> Dictionary:
	var s := d.duplicate(true)
	for k in ["v", "seed", "day", "cash", "energy", "fulfill", "extra_income"]: s[k] = int(s.get(k, 0))
	for k in ["rel", "flags", "callbacks", "headlines", "extra_by_week", "income_lines"]:
		var m: Dictionary = s.get(k, {})
		for kk in m.keys(): m[kk] = int(m[kk])
		s[k] = m
	for cb in s.pending_callbacks: cb.due = int(cb.due)
	for b in s.bills_paid: b.day = int(b.day)
	return s
