class_name Quests
## Quests as rules over data/quests.json: what's open, which step is up, what a choice or a fight
## result does. The quest screen only shows pages and buttons; Game holds the progress.

static var _data := {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/quests.json"))
	return _data

static func get_quest(id: String) -> Dictionary:
	for q in data().quests:
		if q.id == id:
			return q
	return {}

static func district(id: String) -> Dictionary:
	return data().districts.get(id, {"name": id.to_upper(), "blurb": "", "color": [1, 1, 1]})

## Is this step's "need" met today? Returns "" if yes, else why not (for the map).
static func blocked(step: Dictionary, g) -> String:
	var need: Dictionary = step.get("need", {})
	var age := Cal.octavia_months(g.day)
	if need.get("birthday", false) and not (age >= 12 and age % 12 == 0):
		return "only on Octavia's birthday"
	if need.has("age_lt") and age >= int(need.age_lt):
		return "too late: she's started school"
	if need.has("age_ge") and age < int(need.age_ge):
		return "when Octavia is older"
	if need.has("bond") and g.bond < int(need.bond):
		return "needs more time with Madison"
	if need.has("strength") and g.strength < int(need.strength):
		return "needs Strength %d" % int(need.strength)
	if need.has("flag") and not g.flags.has(need.flag):
		return "not yet"
	return ""

## Quests the player can pick tonight: [{quest, step_index, step, blocked}] for open, unfinished quests.
static func board(g) -> Array:
	var out := []
	for id in g.quests:
		var q := get_quest(id)
		if q.is_empty() or not g.districts.has(q.district):
			continue
		var st: Dictionary = g.quest_state.get(id, {"step": 0, "next_day": 0})
		if int(st.step) >= q.steps.size():
			continue
		var step: Dictionary = q.steps[int(st.step)]
		var why := blocked(step, g)
		if why == "" and g.day < int(st.next_day):
			why = "back in %d day%s" % [int(st.next_day) - g.day, "" if int(st.next_day) - g.day == 1 else "s"]
		out.append({"quest": q, "step_index": int(st.step), "step": step, "blocked": why})
	return out

## Picks a weighted outcome for a choice option (seeded so a run is repeatable).
static func outcome(option: Dictionary, seed_value: int) -> Dictionary:
	if not option.has("outcomes"):
		return option
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var total := 0
	for o in option.outcomes:
		total += int(o.weight)
	var roll := rng.randi_range(1, total)
	for o in option.outcomes:
		roll -= int(o.weight)
		if roll <= 0:
			return o
	return option.outcomes[0]

## How a fight that a choice walked into went, in its own pages.
static func fight_pages(out: Dictionary, won: bool) -> Array:
	return out.get("won" if won else "lost", [])

static func done(g, id: String) -> bool:
	var q := get_quest(id)
	return not q.is_empty() and int(g.quest_state.get(id, {"step": 0}).step) >= q.steps.size()
