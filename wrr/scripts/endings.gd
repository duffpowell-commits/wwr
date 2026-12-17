class_name Endings
## Which ending the run earned (story flags) and what the jar covers (fund tier).
static var _data := {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/endings.json"))
	return _data

static func pick(flags: Array) -> Dictionary:
	for e in data().endings:
		if e.flags.all(func(f): return flags.has(f)):
			return e
	return data().endings[-1]

static func fund_tier(fund: float) -> Array:
	for t in data().fund_tiers:
		if fund >= float(t[0]):
			return t
	return data().fund_tiers[-1]
