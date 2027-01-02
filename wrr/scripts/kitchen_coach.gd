class_name KitchenCoach
extends RefCounted
## The first shift's pointer, as pure rules (no nodes): which station is next for the oldest ticket, and what to do
## there. Each kind of step stops being pointed at once the player has done it often enough, so it fades out by itself.

const ENOUGH := {"grab": 3, "grill": 1, "fryer": 1, "take": 2, "board": 2, "plate": 3, "pickup": 2, "pass": 2, "trash": 1}
var done := {}

## Feed it the kitchen's own events ("cook:grill", "plated:plate_a"...).
func saw(event: String) -> void:
	var p := event.split(":")
	var step: String = {"grab": "grab", "take": "take", "place": "board", "chopped": "board", "plated": "plate", "pickup": "pickup",
		"served": "pass", "toss": "trash"}.get(p[0], "")
	if p[0] == "cook":
		step = p[1]
	if step != "":
		done[step] = int(done.get(step, 0)) + 1

func knows(step: String) -> bool:
	return int(done.get(step, 0)) >= int(ENOUGH.get(step, 1))

## {"station", "step", "text"} to point at now, or {} when there's nothing to teach.
func point(k: KitchenRules) -> Dictionary:
	var n := next(k)
	return {} if n.is_empty() or (k.served > 0 and knows(n.step)) else n

static func _to(station: String, step: String, text: String) -> Dictionary:
	return {"station": station, "step": step, "text": text}

const PLATES := ["plate_a", "plate_b"]
const BURN_WARNING := .45  ## share of the time between cooked and burnt before a pan's name comes up

## After the first shift, the station names worth showing right now: the one he's at if he can use it, the one the
## next step needs (a finished plate first, then the oldest ticket), and any pan that's about to burn (or has).
static func names(k: KitchenRules) -> Array:
	var out := []
	if k.hint() != "":
		out.append(k.nearest_station())
	var n := next(k)
	if not n.is_empty() and n.station not in out:
		out.append(n.station)
	for id in ["grill", "fryer"]:
		var s: Dictionary = k.stations[id]
		var cook: float = Tune.GRILL_COOK if id == "grill" else Tune.FRYER_COOK
		var burn: float = Tune.GRILL_BURN if id == "grill" else Tune.FRYER_BURN
		if id not in out and s.item != "" and not s.item.ends_with("_raw") and (s.t - cook) / (burn - cook) >= BURN_WARNING:
			out.append(id)
	return out
const GRAB := {"patty": "A PATTY", "bun": "A BUN", "fries": "FRIES", "lettuce": "LETTUCE"}

static func _fits(food: Array, needs: Array) -> bool:
	return food.all(func(x): return x in needs)

## The plate to build this order on: the fullest one that still fits it, an empty one, or "" when neither has room.
static func _plate_for(k: KitchenRules, needs: Array) -> String:
	var at := ""
	for id in PLATES:
		if _fits(k.stations[id].plate, needs) and (at == "" or k.stations[id].plate.size() > k.stations[at].plate.size()):
			at = id
	return at

## The next move, whatever the player already knows. With his hands free a finished plate goes first, whoever ordered it
## (one step from served, and it frees the plate), then the oldest ticket. It never spoils food that somebody ordered:
## what's in hand only goes on a plate if the two together still fit an open ticket.
static func next(k: KitchenRules) -> Dictionary:
	if k.held.ends_with("_burnt"):
		return _to("trash", "trash", "BURNT. TOSS IT")
	if k.tickets.is_empty():
		return {}
	var orders := k.tickets.duplicate()
	orders.sort_custom(func(a, b): return a.age > b.age)
	orders = orders.map(func(t): return KitchenRules.MENU[t.dish].needs)
	match k.held:
		"":
			return _hands_free(k, orders)
		"plate":
			return _with_plate(k, orders)
		"patty_raw", "fries_raw", "lettuce_raw":
			var where: String = {"patty_raw": "grill", "fries_raw": "fryer", "lettuce_raw": "board"}[k.held]
			if k.stations[where].item == "":
				return _to(where, where, "CHOP IT" if where == "board" else "COOK IT")
			return _to("trash", "trash", "NO ROOM. TOSS IT")
	for needs in orders:
		if k.held in needs:
			for id in _fullest_first(k):
				var food: Array = k.stations[id].plate
				if _fits(food, needs) and not food.has(k.held):
					return _to(id, "plate", "PLATE IT")
	return _to("trash", "trash", "NO ROOM. TOSS IT" if orders.any(func(n): return k.held in n) else "NOBODY ORDERED IT")

static func _fullest_first(k: KitchenRules) -> Array:
	var ids := PLATES.duplicate()
	if k.stations.plate_b.plate.size() > k.stations.plate_a.plate.size():
		ids.reverse()
	return ids

static func _with_plate(k: KitchenRules, orders: Array) -> Dictionary:
	var mine := k.held_plate.duplicate()
	mine.sort()
	if mine in orders:
		return _to("pass", "pass", "SERVE IT")
	if not orders.any(func(n): return _fits(mine, n)):
		return _to("trash", "trash", "NOBODY ORDERED IT")
	for id in PLATES:
		if k.stations[id].plate.is_empty():
			return _to(id, "plate", "SET IT DOWN")
	return _to("trash", "trash", "NO ROOM. TOSS IT")

static func _hands_free(k: KitchenRules, orders: Array) -> Dictionary:
	for needs in orders:
		for id in PLATES:
			if k.stations[id].plate == needs:
				return _to(id, "pickup", "PICK UP THE PLATE")
	var needs: Array = []  # the oldest order that has a plate to be built on
	var at := ""
	for n in orders:
		at = _plate_for(k, n)
		if at != "":
			needs = n
			break
	if at == "":  # both plates hold food nobody is waiting for
		return _to("plate_a", "pickup", "CLEAR THIS PLATE")
	var waiting := ""
	var missing := needs.filter(func(x): return not k.stations[at].plate.has(x))
	for id in ["grill", "fryer", "board"]:
		var item: String = k.stations[id].item
		if item == "":
			continue
		if not item.ends_with("_raw"):
			return _to(id, "take", "BURNT. TAKE IT OFF" if item.ends_with("_burnt") else "TAKE IT, QUICK" if id != "board" else "TAKE IT")
		if id == "board":
			return _to(id, "board", "TAP TO CHOP")
		missing.erase(item.trim_suffix("_raw"))
		waiting = id
	missing.sort_custom(func(a, b): return a == "patty" and b != "patty")  # the slow thing first
	if not missing.is_empty():
		return _to("crate_" + missing[0], "grab", "GRAB " + GRAB[missing[0]])
	return _to(waiting, "take", "WAIT FOR IT") if waiting != "" else {}
