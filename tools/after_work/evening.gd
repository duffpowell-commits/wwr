extends RefCounted
## Disposable adapter for the existing life systems. Never touches a live Main or production save.
const Shift = preload("res://scripts/shift.gd")
const Life = preload("res://scripts/life.gd")
const Daily = preload("res://scripts/daily.gd")
const SaveGame = preload("res://scripts/save_game.gd")
const SAVE := "user://after_work_preview.json"
const TEST_SAVE := "user://after_work_preview_test.json"
const START := 1080
const WINDOW := 180
const ACTIONS := {
	"eat": {"title": "Eat leftovers", "minutes": 30, "cash": 8, "energy": 25, "relationship": 0, "quip": "Dinner: the special that survived service."},
	"rest": {"title": "Feet up", "minutes": 90, "cash": 0, "energy": 30, "relationship": 0, "quip": "The couch is not OSHA certified. I trust it anyway."},
	"social": {"title": "Neighbor coffee", "minutes": 60, "cash": 12, "energy": -5, "relationship": 15, "quip": "A conversation without someone yelling 'behind.'"},
	"bill": {"title": "Pay shoe bill", "minutes": 30, "cash": 0, "energy": 0, "relationship": 0, "quip": "One less ticket on the rail. Somehow still my rail."},
	"chores": {"title": "Laundry & dishes", "minutes": 45, "cash": 0, "energy": -10, "relationship": 5, "quip": "I clocked out of one dish pit and into another."},
}
var state: Dictionary
var history: Array = []
var resume_position := Vector3.ZERO
var has_resume_position := false
var resume_fraction := 0.0
func _init() -> void:
	state = opening()
func opening() -> Dictionary:
	var pay := int(Shift.compute_pay("full", Shift.FULL.size(), "A", 0, 0.0, 0).total * Daily.shift_pay(""))
	return {"day": 7, "minutes": WINDOW, "cash": 8 + pay, "shift_pay": pay, "energy": 58 - Shift.ENERGY_COST.full,
		"relationship": 50 - 5, "obligations": {"work_shoes": {"due": 8, "cost": int(Life.EVENTS.work_shoes.cost)}, "laundry": {"due": 8}},
		"choices": [], "finished": false, "last": "Clocked out. Grade A. My feet have filed a formal complaint.", "morning": []}
func action(id: String) -> Dictionary:
	if not ACTIONS.has(id): return {}
	var a: Dictionary = ACTIONS[id].duplicate()
	if id == "bill": a.cash = int(Life.EVENTS.work_shoes.cost)
	return a
func reason(id: String) -> String:
	var a := action(id)
	if a.is_empty(): return "Unknown choice"
	if state.finished: return "Evening ended"
	if state.choices.has(id): return "Done tonight"
	if state.minutes < a.minutes: return "Not enough time"
	if state.cash < a.cash: return "Not enough cash"
	return ""
func choose(id: String) -> bool:
	if not reason(id).is_empty(): return false
	var a := action(id)
	state.minutes -= a.minutes
	state.cash -= a.cash
	state.energy = clampi(state.energy + a.energy, 0, 100)
	state.relationship = clampi(state.relationship + a.relationship, 0, 100)
	if id == "bill": state.obligations.erase("work_shoes")
	if id == "chores": state.obligations.erase("laundry")
	state.choices.append(id)
	history.append(id)
	state.last = a.quip
	return true
## The preview clock consumes whole minutes independently of action costs.
func elapse(minutes: int) -> int:
	if state.finished or minutes <= 0: return 0
	var spent := mini(minutes, state.minutes)
	if spent > 0:
		state.minutes -= spent
		if not history.is_empty() and history.back() is int:
			history[-1] += spent
		else:
			history.append(spent)
	return spent
func finish() -> Dictionary:
	if state.finished: return state.duplicate(true)
	# Existing wake loop restores energy; this preview uses an explicit limited recovery fixture,
	# with unused evening time giving an earlier sleep and a meal reducing tomorrow's fatigue.
	state.energy = clampi(50 + int(state.energy * .4) + int(state.minutes / 15) + (8 if state.choices.has("eat") else 0), 30, 100)
	state.day += 1
	state.finished = true
	state.morning = ["7:00 AM. Coffee. Then everything else.", "Work shoes paid. The next shift has traction." if not state.obligations.has("work_shoes") else "Work shoes due today: $%d. The reminder is still on the fridge." % Life.EVENTS.work_shoes.cost,
		"Clean shirt ready for the line." if not state.obligations.has("laundry") else "Laundry is still waiting; a clean shirt needs time before work.",
		"Neighbor coffee paid off: a friendly wave on the way out." if state.choices.has("social") else "The neighbor's invitation is still open tomorrow."]
	state.last = "Tomorrow's prep list: somehow not empty."
	return state.duplicate(true)
func _safe(path: String) -> bool:
	return path == SAVE or path == TEST_SAVE
func save(path: String = SAVE, position = null, fraction := 0.0) -> bool:
	if not _safe(path): return false
	var payload := {"after_work_schema": 2, "history": history.duplicate(), "finished": state.finished, "fraction": clampf(fraction, 0.0, .999999)}
	if position is Vector3: payload["position"] = [position.x, position.y, position.z]
	return SaveGame.write(payload, path)
func resume(path: String = SAVE) -> bool:
	if not _safe(path): return false
	var data := SaveGame.read(path)
	var schema := int(data.get("after_work_schema", 0))
	var entries = data.get("history") if schema == 2 else data.get("choices")
	if schema not in [1, 2] or not entries is Array or not data.get("finished") is bool: return false
	var old := state
	var old_history := history
	state = opening()
	history = []
	for item in entries:
		var ok := false
		if item is String: ok = choose(item)
		elif schema == 2 and (item is int or item is float) and is_finite(float(item)) and float(item) == int(item) and int(item) > 0 and int(item) <= state.minutes:
			ok = elapse(int(item)) == int(item)
		if not ok:
			state = old
			history = old_history
			return false
	if data.finished:
		finish()
		# A full-day save may claim completion before the day can legally end.
		if not state.finished:
			state = old
			history = old_history
			return false
	has_resume_position = false
	resume_fraction = 0.0
	var fraction = data.get("fraction", 0.0)
	if (fraction is int or fraction is float) and is_finite(float(fraction)):
		resume_fraction = clampf(float(fraction), 0.0, .999999)
	var pos = data.get("position")
	if pos is Array and pos.size() == 3 and pos.all(func(v): return (v is int or v is float) and is_finite(float(v))):
		resume_position = Vector3(pos[0], pos[1], pos[2])
		has_resume_position = true
	return true
func reset(path: String = SAVE) -> void:
	if not _safe(path): return
	SaveGame.erase(path)
	state = opening()
	history = []
	has_resume_position = false
	resume_fraction = 0.0
