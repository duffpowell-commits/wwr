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
	return {} if n.is_empty() or knows(n.step) else n

static func _to(station: String, step: String, text: String) -> Dictionary:
	return {"station": station, "step": step, "text": text}

## The next move for the oldest ticket, whatever the player already knows.
static func next(k: KitchenRules) -> Dictionary:
	if k.held.ends_with("_burnt"):
		return _to("trash", "trash", "BURNT. TOSS IT")
	if k.tickets.is_empty():
		return {}
	var tk: Dictionary = k.tickets[0]
	for t in k.tickets:
		if t.age > tk.age:
			tk = t
	var needs: Array = KitchenRules.MENU[tk.dish].needs
	var at := ""  # the plate this ticket is being built on: the fullest that fits it, else an empty one
	var best := -1
	for id in ["plate_a", "plate_b"]:
		var p: Array = k.stations[id].plate
		if p.size() > best and p.all(func(x): return x in needs):
			best = p.size()
			at = id
	var on_plate: Array = k.stations[at].plate if at != "" else []
	if k.held == "plate":
		var mine := k.held_plate.duplicate()
		mine.sort()
		if k.tickets.any(func(t): return KitchenRules.MENU[t.dish].needs == mine):
			return _to("pass", "pass", "SERVE IT")
		return _to(at, "plate", "SET IT DOWN") if at != "" and on_plate.is_empty() else _to("trash", "trash", "NOBODY ORDERED IT")
	match k.held:
		"patty_raw", "fries_raw":
			var hot := "grill" if k.held == "patty_raw" else "fryer"
			return _to(hot, hot, "COOK IT") if k.stations[hot].item == "" else {}
		"lettuce_raw":
			return _to("board", "board", "CHOP IT") if k.stations.board.item == "" else {}
		"":
			pass
		_:
			if at != "" and k.held in needs and not on_plate.has(k.held):
				return _to(at, "plate", "PLATE IT")
			for t in k.tickets:  # a later ticket wants it
				if k.held in KitchenRules.MENU[t.dish].needs:
					for id in ["plate_a", "plate_b"]:
						if not k.stations[id].plate.has(k.held):
							return _to(id, "plate", "PLATE IT")
			return _to("trash", "trash", "NOBODY ORDERED IT")
	if at != "" and on_plate.size() == needs.size():
		return _to(at, "pickup", "PICK UP THE PLATE")
	var waiting := ""
	var missing := needs.filter(func(x): return not on_plate.has(x))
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
	if not missing.is_empty() and at != "":
		return _to("crate_" + missing[0], "grab", "GRAB " + {"patty": "A PATTY", "bun": "A BUN", "fries": "FRIES", "lettuce": "LETTUCE"}[missing[0]])
	return _to(waiting, "take", "WAIT FOR IT") if waiting != "" else {}
