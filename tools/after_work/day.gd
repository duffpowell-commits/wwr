extends "res://tools/after_work/evening.gd"
## Full-day preview adapter. Existing Evening owns evening consequences/replay; Shift owns pay and grade.
const DAY_SAVE := "user://full_day_preview.json"
const TEST_DAY_SAVE := "user://full_day_preview_test.json"
const ORDER := ["ready","travel","prep","wash","grill","fryer","salad","pass","close","home"]
const DAY_ACTIONS := {
	"ready": {"title":"Get ready", "minutes":30,"quip":"Coffee, clean tee. The uniform of questionable decisions."},
	"travel": {"title":"Bus + wait for shift", "minutes":255,"quip":"The bus finally arrives. Clock-in is 11:45."},
	"prep": {"title":"Lineup and FIFO stock", "minutes":60,"quip":"Label, date, rotate. Chef calls this a personality."},
	"wash": {"title":"Wash, rinse, sanitize", "minutes":45,"quip":"Three sinks. One sponge with more seniority than me."},
	"grill": {"title":"Check cook temperatures", "minutes":60,"quip":"Dinner rush. The ticket printer has opinions."},
	"fryer": {"title":"Bread, fry, drain baskets", "minutes":60,"quip":"Fryer sings the song of my people."},
	"salad": {"title":"Finish cold orders", "minutes":45,"quip":"Salad. The garnish is not emotional support."},
	"pass": {"title":"Plate and send dinner tickets", "minutes":90,"quip":"Last tickets clear. Somehow the rail is still judgy."},
	"close": {"title":"Close shift / collect pay", "minutes":0,"quip":"Clock out. Grade A. My feet have filed a formal complaint."},
	"home": {"title":"Bus home", "minutes":15,"quip":"Home. The second shift is called being alive."},
}
## Dish-sink minigame: plates racked before the single wash reward. Never the reward itself.
const WASH_PLATES := 3
var wash_racked := 0
## Grill minigame: patties plated before the single grill reward. Never the reward itself.
const GRILL_PATTIES := 2
var grill_plated := 0
const STATION_BATCHES := {"prep":["quiz"],"wash":["prep"],"grill":["temp"],"fryer":["pickles","fryer"],"salad":["salad"],"pass":["sandwich","garnish"]}
func opening() -> Dictionary:
	var result := super.opening()
	result.cash = 8; result.energy = 58; result.relationship = 50; result.shift_pay = 0
	result["phase"] = "ready"; result["day_clock"] = 420; result["stations"] = []; result["grade"] = ""; result["paid"] = false
	result.last = "7 AM. Clock in later. Get ready first."
	return result
func action(id: String) -> Dictionary:
	if not DAY_ACTIONS.has(id): return super.action(id)
	var a: Dictionary = DAY_ACTIONS[id].duplicate(); a.cash = 0; a.energy = -Shift.ENERGY_COST.full if id == "close" else 0; a.relationship = -5 if id == "close" else 0
	return a
func reason(id: String) -> String:
	if state.finished: return "Day ended"
	if DAY_ACTIONS.has(id): return "" if state.phase == id else "Not available yet"
	if state.phase != "evening": return "Finish the shift first"
	return super.reason(id)
func choose(id: String) -> bool:
	if not reason(id).is_empty(): return false
	if not DAY_ACTIONS.has(id): return super.choose(id)
	var a := action(id)
	state.day_clock += int(a.minutes)
	if STATION_BATCHES.has(id):
		for station in STATION_BATCHES[id]: state.stations.append({"id":station,"score":.86})
	if id == "close":
		# Same Grade A fixture as the verified after-work loop. Existing Shift computes grade and wages.
		var total_score := 0.0
		for st in state.stations: total_score += st.score
		state.grade = Shift.grade_for(total_score / state.stations.size())
		state.shift_pay = int(round(Shift.compute_pay("full",state.stations.size(),state.grade,0,0.0,0).total * Daily.shift_pay("")))
		state.cash += state.shift_pay; state.energy = maxi(1,state.energy-Shift.ENERGY_COST.full); state.relationship -= 5; state.paid = true
	state.phase = "evening" if id == "home" else ORDER[ORDER.find(id)+1]
	state.last = a.quip; history.append(id)
	if id == "wash": wash_racked = 0
	if id == "grill": grill_plated = 0
	return true
## Interim sink progress. Capped below the plate count: only choose("wash") completes the task.
func record_wash_progress(racked: int) -> bool:
	if state.finished or state.phase != "wash": return false
	wash_racked = clampi(racked,0,WASH_PLATES-1)
	return true
## Interim grill progress. Capped below the patty count: only choose("grill") completes the task.
func record_grill_progress(done: int) -> bool:
	if state.finished or state.phase != "grill": return false
	grill_plated = clampi(done,0,GRILL_PATTIES-1)
	return true
func elapse(minutes: int) -> int:
	# Daytime is scheduled by completed shift actions; the original continuous clock is evening-only.
	return super.elapse(minutes) if state.phase == "evening" else 0
func finish() -> Dictionary:
	if state.phase != "evening": return state.duplicate(true)
	super.finish(); state.phase = "morning"; state.day_clock = 420
	return state.duplicate(true)
func _safe(path: String) -> bool: return path == DAY_SAVE or path == TEST_DAY_SAVE
func save(path: String = SAVE, position = null, fraction := 0.0) -> bool:
	if not _safe(path): return false
	var payload := {"after_work_schema": 2, "history": history.duplicate(), "finished": state.finished, "fraction": clampf(fraction, 0.0, .999999)}
	if position is Vector3: payload["position"] = [position.x, position.y, position.z]
	if state.phase == "wash" and wash_racked > 0: payload["wash_racked"] = wash_racked
	if state.phase == "grill" and grill_plated > 0: payload["grill_plated"] = grill_plated
	return SaveGame.write(payload, path)
func resume(path: String = SAVE) -> bool:
	var prior := wash_racked; var prior_grill := grill_plated
	# A rejected save restores the live run, including its interim sink and grill progress.
	if not super.resume(path): wash_racked = prior; grill_plated = prior_grill; return false
	wash_racked = 0; grill_plated = 0
	if state.phase == "wash":
		var racked = SaveGame.read(path).get("wash_racked", 0)
		if (racked is int or racked is float) and is_finite(float(racked)): wash_racked = clampi(int(racked),0,WASH_PLATES-1)
	if state.phase == "grill":
		var done = SaveGame.read(path).get("grill_plated", 0)
		if (done is int or done is float) and is_finite(float(done)): grill_plated = clampi(int(done),0,GRILL_PATTIES-1)
	return true
func reset(path: String = SAVE) -> void:
	super.reset(path)
	if _safe(path): wash_racked = 0; grill_plated = 0
