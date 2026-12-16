extends RefCounted

const RECIPES := [
	{"name":"Diner burger","steps":["Prep","Grill","Plate"],"wait":2.4},
	{"name":"Crisp potatoes","steps":["Prep","Fryer","Plate"],"wait":2.0},
	{"name":"Market salad","steps":["Prep","Cold","Plate"],"wait":0.8},
	{"name":"Fish basket","steps":["Prep","Fryer","Plate"],"wait":3.1},
	{"name":"Griddled onion melt","steps":["Prep","Grill","Plate"],"wait":3.5}
]
const SPECIALS := {
	"grandmas_recipe":[
		{"name":"Jammy onions","steps":["Prep","Grill","Cold","Plate"],"wait":2.1},
		{"name":"Pepper relish","steps":["Prep","Cold","Grill","Cold","Plate"],"wait":1.4}],
	"rival":[
		{"name":"Tin lid melt","steps":["Prep","Grill","Cold","Grill","Plate"],"wait":1.9},
		{"name":"Pepper stack","steps":["Prep","Fryer","Grill","Cold","Plate"],"wait":2.1}],
	"gentrified":[
		{"name":"Night bus hash","steps":["Prep","Fryer","Grill","Plate"],"wait":2.0},
		{"name":"Opening platter","steps":["Prep","Grill","Fryer","Cold","Plate"],"wait":2.3}],
	"family_special":[
		{"name":"Sunday melt","steps":["Prep","Grill","Cold","Grill","Plate"],"wait":1.85},
		{"name":"Relish fries","steps":["Prep","Fryer","Cold","Plate"],"wait":2.3}]
}
var specials := ""
var variation := 0

func service(key: int, tickets: int, menu: String, option: int) -> void:
	setup(key,tickets)
	if not SPECIALS.has(menu): return
	specials = menu
	variation = option
	orders[0].recipe = recipe_for(0)
	ticket_delay = 2.7
	message = "Specials need several stations. Switch tickets while the timer runs."

func recipe_for(id: int) -> Dictionary:
	if specials != "" and id % 3 != 2:
		return SPECIALS[specials][posmod(id+variation,2)]
	return RECIPES[posmod(seed + id*3, RECIPES.size())]

func wait_for(station: String) -> float:
	if station in ["Prep","Plate"]: return 0.0
	return .75 if station == "Cold" else 1.65

var orders: Array = []
var total := 0
var served := 0
var mistakes := 0
var next_order := 0
var clock := 0.0
var active := -1
var finished := false
var message := ""
var ticket_delay := 0.0
var seed := 0
var portable := false
var walk_up := false
var dirty_board := false
var cleans := 0

func setup_stall(key: int, alternate: bool) -> void:
	setup(key,13 if alternate else 10)
	portable = true
	walk_up = alternate
	ticket_delay = 4.3 if walk_up else 6.2
	message = "Folding-table service: sanitize after meat before preparing a cold order."

func station_capacity() -> int:
	return 1 if portable and walk_up else (2 if portable else 3)

func needs_clean() -> bool:
	if not portable or not dirty_board: return false
	for t: Dictionary in orders:
		if t.id == active and t.step == 0:
			return t.recipe.steps[1] == "Cold"
	return false

func setup(key: int, tickets: int) -> void:
	specials = ""
	variation = 0
	seed = key
	portable = false
	walk_up = false
	dirty_board = false
	cleans = 0
	total = tickets
	served = 0
	mistakes = 0
	next_order = 0
	active = -1
	clock = 0.0
	orders = []
	finished = false
	ticket_delay = 0.0
	message = "Choose a ticket. Prep, fire at its station, then Plate when ready."
	tick(0)

func tick(dt: float) -> void:
	if finished: return
	clock += dt
	ticket_delay -= dt
	if next_order < total and ticket_delay <= 0.0 and orders.size() < station_capacity():
		var recipe: Dictionary = recipe_for(next_order)
		orders.append({"id":next_order,"recipe":recipe,"step":0,"ready":0.0,"deadline":clock+32.0})
		if active == -1: active = next_order
		next_order += 1
		ticket_delay = (3.8 if next_order % 3 == 0 else 5.8) if portable and walk_up else (6.2 if portable else 5.5)
		if specials != "": ticket_delay = 2.7 if next_order%3 else 5.2
	for i in range(orders.size()-1,-1,-1):
		var t: Dictionary = orders[i]
		if t.deadline <= clock or (t.step >= 2 and clock > t.ready+8.0 and t.recipe.steps[t.step-1] != "Cold"):
			message = t.recipe.name + (" burned." if t.deadline > clock else " timed out.")
			if t.id == active: active = -1
			orders.remove_at(i)
	if active == -1 and not orders.is_empty(): active = orders[0].id
	finished = next_order == total and orders.is_empty()

func use(station: String) -> bool:
	if station == "Sanitize":
		if not portable or not dirty_board: return false
		dirty_board = false
		cleans += 1
		message = "Board clean. Cold prep is clear."
		return true
	if station == "Prep" and needs_clean():
		message = "Sanitize the board before cold prep."
		return false
	for i in range(orders.size()):
		var t: Dictionary = orders[i]
		if t.id != active: continue
		if t.recipe.steps[t.step] != station:
			mistakes += 1
			message = t.recipe.name + " needs " + t.recipe.steps[t.step] + " first."
			return false
		if clock < t.ready:
			message = "Not ready yet. Check another ticket."
			return false
		if portable and station == "Prep" and t.recipe.steps[1] == "Grill": dirty_board = true
		t.step += 1
		if t.step == 2: t.ready = clock + t.recipe.wait
		elif t.step > 2: t.ready = clock + wait_for(station)
		if t.step == t.recipe.steps.size():
			served += 1
			orders.remove_at(i)
			active = -1 if orders.is_empty() else orders[0].id
			message = t.recipe.name + " served."
			if next_order == total and orders.is_empty(): finished = true
		else: message = t.recipe.name + " → " + t.recipe.steps[t.step]
		return true
	return false
