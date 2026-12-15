extends "res://tools/after_work/day.gd"
## The full-day model plus the neighbourhood's optional stops (Grocery, Seen Cafe, Club Cloud 9).
## Nothing here touches the $72 base shift, the six stations or their grading. Stops are ordinary history
## entries, so the existing save/replay path restores them; the walking zone rides along in the save only
## as a position hint. Daytime stops spend the idle wait before clock-in (the walk replaces the bus, so
## the travel action shrinks by exactly what the stops used and clock-in stays 11:45): no extra time charge.
const SHOP := {"apples": ["Apples",3], "onions": ["Onions",2], "pasta": ["Pasta",2], "rice": ["Rice",3], "milk": ["Milk",3], "eggs": ["Eggs",4]}
const SHOP_MINUTES := 15
## Fixture tuning proposals, like the evening's own: owner reviews before any of this becomes economy.
const STOPS := {
	"cafe_coffee": {"title": "Coffee at Seen Cafe", "minutes": 15, "cash": 4, "energy": 6, "relationship": 0, "quip": "Hot, small, exactly four dollars of comfort."},
	"cafe_talk": {"title": "Stay and talk", "minutes": 30, "cash": 0, "energy": 0, "relationship": 4, "quip": "She laughs, then actually listens. The cup goes cold and nobody minds."},
	"cafe_brief": {"title": "Keep it short", "minutes": 15, "cash": 0, "energy": 0, "relationship": 1, "quip": "A nod, a quick laugh, back to the day."},
	"club_listen": {"title": "Hear the set", "minutes": 45, "cash": 0, "energy": -5, "relationship": 5, "quip": "The piano finds the room. For forty-five minutes nobody needs anything from you."},
	"club_tip": {"title": "Tip jar", "minutes": 15, "cash": 5, "energy": 0, "relationship": 3, "quip": "Five bucks in the jar. The pianist lifts two fingers off the keys in thanks."},
}
var zone_hint := ""
var resume_zone := ""
func opening() -> Dictionary:
	var r := super.opening()
	r["visits"] = []; r["receipt"] = {}; r["venue_minutes"] = 0
	return r
static func is_stop(id: String) -> bool: return STOPS.has(id) or id.begins_with("shop:")
## Which stop window is open: before clock-in (after getting ready) or in the evening.
func stop_phase() -> String:
	if state.finished: return ""
	if state.phase == "travel": return "travel"
	if state.phase == "evening": return "evening"
	return ""
func shop_items(id: String) -> Array:
	var out: Array = []
	for key in id.substr(5).split("+"):
		if SHOP.has(key) and not out.has(key): out.append(key)
	return out
func shop_total(items: Array) -> int:
	var t := 0
	for key in items: t += int(SHOP[key][1])
	return t
static func shop_id(items: Array) -> String:
	var keys: Array = []
	for key in SHOP:
		if items.has(key): keys.append(key)
	return "shop:" + "+".join(keys)
func action(id: String) -> Dictionary:
	if id.begins_with("shop:"):
		var items := shop_items(id)
		return {"title": "Corner grocery", "minutes": SHOP_MINUTES, "cash": shop_total(items), "energy": 0, "relationship": 0, "quip": "Receipt in the bag. The fridge will notice."}
	if STOPS.has(id): return STOPS[id].duplicate()
	var a := super.action(id)
	if id == "travel" and not a.is_empty():
		a.minutes = maxi(0,int(DAY_ACTIONS.travel.minutes) - int(state.venue_minutes))
		a.title = "Walk to work"; a.quip = "You make it in with time to spare. Clock-in is 11:45."
	return a
func visit_key(id: String) -> String: return "shop" if id.begins_with("shop:") else id
func reason(id: String) -> String:
	if not is_stop(id): return super.reason(id)
	if state.finished: return "Day ended"
	var ph := stop_phase()
	if ph == "": return "Not available now"
	if id.begins_with("shop:") and shop_items(id).is_empty(): return "Basket is empty"
	if id.begins_with("club") and ph != "evening": return "Opens this evening"
	if state.visits.has(ph + ":" + visit_key(id)): return "Done today" if ph == "travel" else "Done tonight"
	var a := action(id)
	if ph == "evening" and state.minutes < a.minutes: return "Not enough time"
	if ph == "travel" and int(state.venue_minutes) + int(a.minutes) > int(DAY_ACTIONS.travel.minutes) - 15: return "Not enough time before clock-in"
	if state.cash < a.cash: return "Not enough cash"
	if id.begins_with("cafe_") and id != "cafe_coffee" and (state.visits.has(ph + ":cafe_talk") or state.visits.has(ph + ":cafe_brief")): return "Done today" if ph == "travel" else "Done tonight"
	return ""
func choose(id: String) -> bool:
	if not is_stop(id): return super.choose(id)
	if not reason(id).is_empty(): return false
	var a := action(id); var ph := stop_phase(); var before: int = state.cash
	state.cash -= int(a.cash)
	state.energy = clampi(state.energy + int(a.energy),0,100)
	state.relationship = clampi(state.relationship + int(a.relationship),0,100)
	if ph == "travel": state.day_clock += int(a.minutes); state.venue_minutes += int(a.minutes)
	else: state.minutes -= int(a.minutes)
	state.visits.append(ph + ":" + visit_key(id)); history.append(id)
	if id.begins_with("shop:"):
		var lines: Array = []
		for key in shop_items(id): lines.append([SHOP[key][0],SHOP[key][1]])
		state.receipt = {"lines": lines, "total": int(a.cash), "before": before, "after": int(state.cash), "phase": ph}
	state.last = a.quip
	return true
func finish() -> Dictionary:
	var was: bool = state.phase == "evening"
	super.finish()
	if was and state.finished:
		var shopped := false
		for v in state.visits:
			if str(v).ends_with(":shop"): shopped = true
		if shopped: state.morning.append("The fridge has groceries in it for once.")
		if state.visits.has("evening:club_listen"): state.morning.append("A tune from the club is still in your head.")
	return state.duplicate(true)
func save(path: String = SAVE, position = null, fraction := 0.0) -> bool:
	if not super.save(path,position,fraction): return false
	if zone_hint == "": return true
	var data := SaveGame.read(path)
	data["zone"] = zone_hint
	if not SaveGame.write(data,path): return false
	_mirror_write(path,data)
	return true
func resume(path: String = SAVE) -> bool:
	if not super.resume(path): return false
	var z = SaveGame.read(path).get("zone","")
	resume_zone = z if z is String else ""
	return true
func reset(path: String = SAVE) -> void:
	super.reset(path)
	resume_zone = ""; zone_hint = ""
