class_name KitchenRules
extends RefCounted
## The cooking shift at The Ninth Round as pure rules (no nodes), Overcooked style:
## grab ingredients from crates, cook or chop them, build plates, serve them at the pass
## before the ticket runs out. The 3D scene only draws this and feeds it the stick + USE.

const MENU := {
	"knockout": {"name": "Knockout Burger", "needs": ["bun", "patty"]},
	"ringside": {"name": "Ringside Fries", "needs": ["fries"]},
	"main_event": {"name": "The Main Event", "needs": ["bun", "lettuce", "patty"]},
	"corner": {"name": "Corner Salad", "needs": ["lettuce"]},
}
const DISH_WEIGHTS := {"knockout": 4, "ringside": 3, "main_event": 2, "corner": 2}
const PLATEABLE := ["bun", "patty", "fries", "lettuce"]
const ITEM_NAMES := {
	"bun": "BUN", "patty_raw": "RAW PATTY", "patty": "PATTY", "patty_burnt": "BURNT PATTY",
	"fries_raw": "RAW FRIES", "fries": "FRIES", "fries_burnt": "BURNT FRIES",
	"lettuce_raw": "LETTUCE", "lettuce": "CHOPPED LETTUCE", "plate": "PLATE",
}

## Floor the chef walks on; stations sit on its edges.
const FLOOR := Rect2(-3.4, -2.2, 6.8, 4.4)
const CALLOUT_SECONDS := 30.0
const TICKET_URGENT_AT := .7
const DUTIES := ["prep", "grill", "expo", "closing"]
const EQUIPMENT_POSITIONS := {"grill": Vector2(4.2, -1.3), "fryer": Vector2(4.2, 0.5)}

var stations := {}
var chef := Vector2(0, 0.6)
var facing := Vector2(0, -1)
var held := ""
var working := ""  ## the station he last used, until the stick moves him on: he squares up to it
var held_plate: Array = []
var tickets: Array = []
var time := 0.0
var next_ticket_in := 0.0
var ticket_serial := 0
var served := 0
var regular_scheduled := false
var regular_result := ""  ## empty, visited, or served
var missed := 0
var burnt := 0
var wrong := 0
var speed_bonus := 0.0
var events: Array = []
var rng := RandomNumberGenerator.new()
var length: float = Tune.SHIFT_SECONDS
var patience_mult := 1.0   ## today's twist (M3): critics wait less
var ramp := 0.0            ## how far the dinner rush has got harder (Tune.ramp): closer, less patient, bigger orders
var every_mult := 1.0      ## today's twist: a rush brings tickets faster
var squeezed := false       ## the shift's rush has come
var ended_early := false    ## everyone served before the clock ran out
var time_left_at_end := 0.0 ## seconds on the clock when it ended early
var equipment_reset := ""
var reset_completed := ""
var incident := ""
var incident_goal_met := false
var incident_goal_offered := false
var catering_issued := 0
var duty := ""
var duty_progress := 0
var helper := ""            ## where the new cook stands (Career.HELP): "", "board" or "pans"
var helper_chop: float = Tune.HELPER_CHOP[0]

## One eligible shift per seven days, with ordinary shifts between incident days.
## Rotate the incident types without relying on save history or ticket RNG.
static func scheduled_incident(day: int, run_seed: int) -> String:
	if day < 3:
		return ""
	var week := (day - 3) / 7
	var selected_day := posmod(run_seed * 37 + week * 11, 5)
	if (day - 3) % 7 != selected_day:
		return ""
	match posmod(run_seed / 2 + week, 3):
		1:
			return "staff_callout"
		2:
			return "catering_rush"
		_:
			return "grill" if posmod(run_seed + week, 2) == 0 else "fryer"

## Incident days occupy offsets zero through four. Duty is offered on offset six.
static func scheduled_duty(day: int, run_seed: int) -> String:
	if day < 3 or (day - 3) % 7 != 6:
		return ""
	return DUTIES[posmod(run_seed + (day - 3) / 7, DUTIES.size())]

## A seeded weekday at most once a week. Disruptions and duties take precedence.
static func scheduled_regular(day: int, run_seed: int) -> bool:
	return day > 2 and (day - 3) % 7 == posmod(run_seed, 5) \
		and scheduled_incident(day, run_seed) == "" and scheduled_duty(day, run_seed) == ""

static func scheduled_reset(day: int, run_seed: int) -> String:
	var id := scheduled_incident(day, run_seed)
	return id if EQUIPMENT_POSITIONS.has(id) else ""

func callout_active() -> bool:
	return incident == "staff_callout" and time < CALLOUT_SECONDS

func _init(seed_value := 1) -> void:
	rng.seed = seed_value
	_add("crate_bun", "crate", Vector2(-3.0, -3.0), "bun")
	_add("crate_patty", "crate", Vector2(-1.6, -3.0), "patty_raw")
	_add("crate_fries", "crate", Vector2(-0.2, -3.0), "fries_raw")
	_add("crate_lettuce", "crate", Vector2(1.2, -3.0), "lettuce_raw")
	for id in EQUIPMENT_POSITIONS:
		_add(id, id, EQUIPMENT_POSITIONS[id], "")
	_add("board", "board", Vector2(-4.2, -0.6), "")
	_add("trash", "trash", Vector2(-4.2, 1.6), "")
	_add("plate_a", "plate", Vector2(-1.6, 3.0), "")
	_add("plate_b", "plate", Vector2(0.0, 3.0), "")
	_add("pass", "pass", Vector2(2.4, 3.0), "")
	next_ticket_in = 0.0

func _add(id: String, kind: String, pos: Vector2, gives: String) -> void:
	stations[id] = {"id": id, "kind": kind, "pos": pos, "gives": gives, "item": "", "t": 0.0,
		"chop": 0.0, "plate": []}

func done() -> bool:
	return ended_early or time >= length

## Every customer served, nobody walked, nobody waiting, and no more tickets can come (past the
## last-ticket time). An empty rail earlier in the shift is only a lull.
func all_served() -> bool:
	return served > 0 and missed == 0 and tickets.is_empty() and time >= length - Tune.LAST_TICKET_BEFORE_END

## Ends the round at once when everyone is served: the clock stops and the time left is kept for the bonus.
func _check_all_served() -> void:
	if not ended_early and time < length and all_served():
		ended_early = true
		time_left_at_end = length - time
		events.append("all_served")

## A missing or invalid pre-shift appliance uses the same stock station as a normal shift.
func recover_equipment_reset() -> void:
	if equipment_reset == "":
		return
	var station: Variant = stations.get(equipment_reset)
	if (station is Dictionary and station.get("kind") == equipment_reset
			and station.get("pos") == EQUIPMENT_POSITIONS.get(equipment_reset)
			and station.get("item") is String and station.get("t") is float
			and station.get("plate") is Array):
		return
	if EQUIPMENT_POSITIONS.has(equipment_reset):
		_add(equipment_reset, equipment_reset, EQUIPMENT_POSITIONS[equipment_reset], "")
	events.append("reset_backup")
	equipment_reset = ""

## Advance the shift. `move` is the stick (length 0..1).
func step(dt: float, move := Vector2.ZERO) -> void:
	if done():
		return
	recover_equipment_reset()
	if move.length() > 0.05:
		var m := move.limit_length(1.0)
		working = ""
		facing = m.normalized()
		chef += m * Tune.CHEF_SPEED * dt
		chef.x = clampf(chef.x, FLOOR.position.x, FLOOR.end.x)
		chef.y = clampf(chef.y, FLOOR.position.y, FLOOR.end.y)
	else:
		_square_up(dt)
	if equipment_reset != "":
		return
	time += dt
	if helper == "board" and stations.board.item == "lettuce_raw":
		stations.board.chop += dt / helper_chop
		if stations.board.chop >= .999:
			stations.board.item = "lettuce"
			events.append("helped:board")
	for id in ["grill", "fryer"]:
		var s: Dictionary = stations[id]
		if s.item == "" or (helper == "pans" and not s.item.ends_with("_raw")):
			continue  # nothing on it, or the new cook has an eye on it
		s.t += dt
		var cook: float = Tune.GRILL_COOK if id == "grill" else Tune.FRYER_COOK
		var burn: float = Tune.GRILL_BURN if id == "grill" else Tune.FRYER_BURN
		var base: String = s.item.split("_")[0]
		if s.item.ends_with("_raw") and s.t >= cook:
			s.item = base
			events.append("cooked:" + id)
		elif s.item == base and s.t >= burn:
			s.item = base + "_burnt"
			burnt += 1
			events.append("burnt:" + id)
	for tk in tickets.duplicate():
		tk.age += dt
		if tk.age >= tk.patience:
			tickets.erase(tk)
			missed += 1
			events.append("missed:" + tk.dish)
	next_ticket_in -= dt
	if not squeezed and time >= length * Tune.SQUEEZE_AT and time < length - Tune.LAST_TICKET_BEFORE_END:
		squeezed = true  # every shift has its squeeze: a table of them walks in at once
		for i in Tune.SQUEEZE:
			if tickets.size() < Tune.RAIL_MAX:
				_new_ticket()
		next_ticket_in = maxf(next_ticket_in, Tune.SQUEEZE_REST)
		events.append("squeeze")
	if (next_ticket_in <= 0 and time < length - Tune.LAST_TICKET_BEFORE_END
			and not (callout_active() and not tickets.is_empty())):
		if tickets.size() < Tune.RAIL_MAX:
			_new_ticket()
		next_ticket_in = (Tune.TICKET_EVERY + rng.randf_range(-Tune.TICKET_JITTER, Tune.TICKET_JITTER)) * every_mult * lerpf(1.0, Tune.RAMP_TICKET, ramp)
	_check_all_served()

func _new_ticket() -> void:
	var dish := "knockout"
	if ticket_serial > 0:
		var weights := DISH_WEIGHTS.duplicate()
		weights.main_event = roundi(lerpf(DISH_WEIGHTS.main_event, Tune.RAMP_MAIN_EVENT, ramp))
		var total := 0
		for k in weights:
			total += weights[k]
		var roll := rng.randi_range(1, total)
		for k in weights:
			roll -= weights[k]
			if roll <= 0:
				dish = k
				break
	# Catering replaces slots in the usual rush/arrival stream, never adding tickets.
	# If the rush rail is full, fill the remaining catering slots on normal later arrivals.
	var catering := incident == "catering_rush" and squeezed and catering_issued < Tune.SQUEEZE
	if catering:
		dish = "ringside"
		catering_issued += 1
	var ticket := {"id": ticket_serial + 1, "dish": dish, "age": 0.0,
		"patience": Tune.TICKET_PATIENCE * patience_mult * lerpf(1.0, Tune.RAMP_PATIENCE, ramp)}
	if catering or (incident == "staff_callout" and ticket_serial == 0):
		ticket["incident_goal"] = true
		incident_goal_offered = true
	# The stock opener is already a Knockout Burger. Identify its guest without
	# changing the ticket sequence, any draws, or the number of orders.
	if regular_scheduled and ticket_serial == 0:
		ticket["regular"] = true
		regular_result = "visited"
	ticket_serial += 1
	tickets.append(ticket)
	events.append("ticket:" + dish)

## Station the chef can use right now ("" if none in reach). Nearest wins.
func nearest_station() -> String:
	# Every point inside the visible grill marking selects the grill, including the clamped floor edge.
	var zone := Tune.GRILL_ZONE
	if chef.x >= zone.position.x and chef.x <= zone.end.x and chef.y >= zone.position.y and chef.y <= zone.end.y:
		return "grill"
	var best := ""
	var best_d := Tune.REACH
	for id in stations:
		var d: float = _reach_point(stations[id].pos).distance_to(chef)
		if d <= best_d:
			best_d = d
			best = id
	return best

## Stations stand just outside the floor; reach is measured to the floor edge in front of them.
func _reach_point(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, FLOOR.position.x, FLOOR.end.x), clampf(p.y, FLOOR.position.y, FLOOR.end.y))

## Which way a station's front looks: straight at the spot where Duff stands to use it.
func front(id: String) -> Vector2:
	return (_reach_point(stations[id].pos) - stations[id].pos).normalized()

## Off the stick, Duff turns to the station he could use. Once he's used it, he also steps the last bit over so he's
## square in front of it. A nudge of the stick always wins.
func _square_up(dt: float) -> void:
	if working != "" and nearest_station() != working:
		working = ""  # something moved him away
	var id := working
	if id == "" and hint() != "":
		id = nearest_station()
	if id == "":
		return
	if working != "":
		chef = chef.move_toward(_reach_point(stations[id].pos), Tune.CHEF_SPEED * dt)
	facing = (stations[id].pos - chef).normalized()

## True while he's stepping over to the station he just used.
func stepping_over() -> bool:
	return working != "" and chef.distance_to(_reach_point(stations[working].pos)) > .02

## Shared by the station HUD and USE label. The timers still use the original cook/burn values.
func cook_state(id: String) -> Dictionary:
	var s: Dictionary = stations[id]
	var cook: float = Tune.GRILL_COOK if id == "grill" else Tune.FRYER_COOK
	var burn: float = Tune.GRILL_BURN if id == "grill" else Tune.FRYER_BURN
	if s.item == "":
		return {"phase": "empty", "frac": 0.0, "label": ""}
	if s.item.ends_with("_raw"):
		return {"phase": "cooking", "frac": clampf(s.t / cook, 0.0, 1.0), "label": "COOKING %ds" % ceili(maxf(0, cook - s.t))}
	if s.item.ends_with("_burnt"):
		return {"phase": "burnt", "frac": 0.0, "label": "BURNT"}
	if helper == "pans":
		return {"phase": "ready", "frac": 1.0, "label": "READY"}  # nothing burns while they're watching
	var left := maxf(0, burn - float(s.t))
	var warning := left <= Tune.COOK_BURN_WARNING
	return {"phase": "warning" if warning else "ready", "frac": clampf(left / (burn - cook), 0.0, 1.0),
		"label": ("BURNS IN %ds" if warning else "READY %ds") % ceili(left)}

## What USE would actually do now. Cooking cannot be interrupted by an accidental tap.
func hint() -> String:
	var id := nearest_station()
	if equipment_reset != "":
		return "RESET " + equipment_reset.to_upper() if id == equipment_reset else ""
	if id == "":
		return ""
	var s: Dictionary = stations[id]
	match s.kind:
		"crate":
			return "GRAB " + ITEM_NAMES[s.gives] if held == "" else ""
		"grill", "fryer":
			if held == "" and s.item != "" and not s.item.ends_with("_raw"):
				return "TAKE " + ("COOKED " if not s.item.ends_with("_burnt") else "") + ITEM_NAMES[s.item]
			if held != "" and s.item == "" and held == ("patty_raw" if s.kind == "grill" else "fries_raw"):
				return "COOK " + ("PATTY" if s.kind == "grill" else "FRIES")
		"board":
			if held == "lettuce_raw" and s.item == "":
				return "PUT DOWN"
			if held == "" and s.item == "lettuce_raw":
				return "CHOP"
			if held == "" and s.item == "lettuce":
				return "TAKE LETTUCE"
		"plate":
			if held in PLATEABLE and not s.plate.has(held):
				return "PLATE IT"
			if held == "" and not s.plate.is_empty():
				return "PICK UP PLATE"
			if held == "plate" and s.plate.is_empty():
				return "SET PLATE"
		"pass":
			if held == "plate":
				return "SERVE"
		"trash":
			if held != "":
				return "TOSS"
	return ""

## The disabled button still states why there's nothing to take at a cooking station.
func use_label() -> String:
	var h := hint()
	if h != "":
		return h
	var id := nearest_station()
	if id in ["grill", "fryer"]:
		var phase: String = cook_state(id).phase
		if phase == "cooking":
			return "COOKING"
		if phase == "ready" or phase == "warning" or phase == "burnt":
			return "HANDS FULL"
	return "USE"

## The USE button. Returns what happened ("" = nothing).
func interact() -> String:
	if done():
		return ""
	if equipment_reset != "":
		recover_equipment_reset()
		if equipment_reset == "" or nearest_station() != equipment_reset:
			return ""
		reset_completed = equipment_reset
		equipment_reset = ""
		return "reset:" + reset_completed
	var id := nearest_station()
	if id == "":
		return ""
	var s: Dictionary = stations[id]
	var r := ""
	match s.kind:
		"crate":
			if held == "":
				held = s.gives
				r = "grab:" + held
		"grill", "fryer":
			var raw := "patty_raw" if s.kind == "grill" else "fries_raw"
			if held == raw and s.item == "":
				s.item = raw
				s.t = 0.0
				held = ""
				r = "cook:" + id
			elif held == "" and s.item != "" and not s.item.ends_with("_raw"):
				held = s.item
				s.item = ""
				r = "take:" + held
		"board":
			if held == "lettuce_raw" and s.item == "":
				s.item = "lettuce_raw"
				s.chop = 0.0
				held = ""
				r = "place:board"
			elif held == "" and s.item == "lettuce_raw":
				s.chop += Tune.CHOP_PER_TAP
				r = "chop"
				if s.chop >= 0.999:
					s.item = "lettuce"
					r = "chopped"
					if duty == "prep":
						duty_progress = 1
			elif held == "" and s.item == "lettuce":
				held = "lettuce"
				s.item = ""
				r = "take:lettuce"
		"plate":
			if held in PLATEABLE and not s.plate.has(held):
				s.plate.append(held)
				s.plate.sort()
				held = ""
				r = "plated:" + id
			elif held == "" and not s.plate.is_empty():
				held = "plate"
				held_plate = s.plate.duplicate()
				s.plate = []
				r = "pickup:" + id
			elif held == "plate" and s.plate.is_empty():
				s.plate = held_plate.duplicate()
				held = ""
				held_plate = []
				r = "setdown:" + id
		"pass":
			if held == "plate":
				r = _serve()
		"trash":
			if held != "":
				r = "toss:" + held
				held = ""
				held_plate = []
	if r != "":
		working = id
		events.append(r)
	return r

func _serve() -> String:
	var plate := held_plate.duplicate()
	plate.sort()
	var best = null
	for tk in tickets:
		if MENU[tk.dish].needs == plate and (best == null or tk.age > best.age):
			best = tk
	if best == null:
		wrong += 1
		return "wrong"
	tickets.erase(best)
	if best.get("regular", false):
		regular_result = "served"
	if best.get("incident_goal", false):
		incident_goal_met = true
	if duty == "grill" and "patty" in plate:
		duty_progress = 1
	elif duty == "expo" and best.age / best.patience <= TICKET_URGENT_AT:
		duty_progress = mini(duty_progress + 1, 2)
	served += 1
	speed_bonus += clampf(1.0 - best.age / best.patience, 0.0, 1.0)
	held = ""
	held_plate = []
	_check_all_served()
	return "served:" + best.dish

## 0..1 share of the shift's work done well. Tickets still up at the end count half.
func rating() -> float:
	var total := served + missed + tickets.size() * 0.5
	if total <= 0:
		return 0.0
	return clampf(served / total - burnt * Tune.BURN_PENALTY, 0.0, 1.0)

func grade() -> String:
	var r := rating()
	for cut in Tune.GRADE_CUTS:
		if r >= cut[0]:
			return cut[1]
	return "F"

## Whole seconds left when the round ended early (what the clock showed), 0 otherwise.
func time_bonus_seconds() -> int:
	return int(floor(time_left_at_end)) if ended_early else 0

func duty_goal_met() -> bool:
	match duty:
		"prep", "grill":
			return duty_progress >= 1
		"expo":
			return duty_progress >= 2
		"closing":
			return (done() and served > 0 and held == "" and stations.grill.item == ""
				and stations.fryer.item == "" and stations.board.item == ""
				and stations.plate_a.plate.is_empty() and stations.plate_b.plate.is_empty())
	return false

func take_events() -> Array:
	var out := events
	events = []
	return out
