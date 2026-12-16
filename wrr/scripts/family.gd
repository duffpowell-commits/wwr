class_name Family
## Octavia growing up as rules: which family events land on a day, today's random twist,
## and what each age means for bills and family time. Pure functions over the JSON data.

static var _events := []
static var _days := []

static func events() -> Array:
	if _events.is_empty():
		_events = JSON.parse_string(FileAccess.get_file_as_string("res://data/family.json")).events
	return _events

static func day_types() -> Array:
	if _days.is_empty():
		_days = JSON.parse_string(FileAccess.get_file_as_string("res://data/days.json")).days
	return _days

## Key that marks an event as seen (birthdays and holidays repeat, so they carry the year).
static func event_key(e: Dictionary, day: int) -> String:
	var w: Dictionary = e.when
	if w.has("birthday") or w.has("month"):
		return "%s_%d" % [e.id, Cal.year(day) if w.has("month") else int(Cal.octavia_months(day) / 12)]
	return e.id

## The family event waiting this evening, or {} (one a day at most, first in the list wins).
static func event_for(day: int, bond: int, seen: Array) -> Dictionary:
	var age := Cal.octavia_months(day)
	for e in events():
		var w: Dictionary = e.when
		var due := false
		if w.has("age"):
			due = age >= int(w.age) and age < int(w.age) + 3
		elif w.has("birthday"):
			due = age >= 12 and age % 12 == 0
		elif w.has("month"):
			due = Cal.MONTHS[Cal.month(day)] == w.month
		if due and w.has("bond") and bond < int(w.bond):
			due = false
		if due and not seen.has(event_key(e, day)):
			return e
	return {}

## Today's twist from the run's seed. Days 1 and 2 are always plain (the opening is fixed).
static func today(day: int, run_seed: int) -> Dictionary:
	var list := day_types()
	if day <= 2:
		return list[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed * 15485863 + day * 32452843
	var total := 0
	for d in list:
		total += int(d.weight)
	var roll := rng.randi_range(1, total)
	for d in list:
		roll -= int(d.weight)
		if roll <= 0:
			return d
	return list[0]

static func mod(day_type: Dictionary, key: String, fallback: float) -> float:
	return float(day_type.get("mods", {}).get(key, fallback))
