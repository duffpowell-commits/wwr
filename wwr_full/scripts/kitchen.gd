extends RefCounted

const Neighborhood = preload("res://scripts/neighborhood.gd")
const Rounds = preload("res://scripts/inspection_rounds.gd")
var contract: Dictionary = {}
var family: Dictionary = {}
var breakfast: Dictionary = {}
var local: Dictionary = {}
var aid := ""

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
## Service identity changes actual orders, pace, board policy, and station capacity.
const WEEK := [
	["Blue-plate Monday",["Skillet eggs","Reuben","Tomato toast"],3.4,false],
	["Fish fry",["River basket","Lemon rings","Pickle roll"],2.8,true],
	["Market day",["Pear slaw","Roast squash","Tomato toast"],3.1,true],
	["Graveyard breakfast",["Night stack","Skillet eggs","Hot hash"],2.6,false],
	["Payday rush",["Double stack","Chili fries","Reuben"],2.4,false],
	["Block party",["Lemon rings","Charred corn","Hot hash"],2.8,true],
	["Sunday tables",["Sunday plate","Pickle roll","Pear slaw"],3.3,true]
]
const ROUTES := {
	"Skillet eggs":["GCG",1.6], "Reuben":["CGG",1.2], "Tomato toast":["GC",1.9],
	"River basket":["FFC",3.6], "Lemon rings":["FC",2.2], "Pickle roll":["CGC",1.1],
	"Pear slaw":["CC",1.2], "Roast squash":["GGC",3.3], "Night stack":["GGF",2.2],
	"Hot hash":["FGG",2.4], "Double stack":["GCGC",3.1], "Chili fries":["FGC",2.8],
	"Charred corn":["GFC",1.8], "Sunday plate":["CFGC",1.4]
}
var service_name := ""
var weekday_index := -1
var shared_board := false

func weekday(key: int, tickets: int, day: int) -> void:
	setup(key,tickets)
	weekday_index = posmod(day,7)
	var service: Array = WEEK[weekday_index]
	service_name = service[0]
	shared_board = service[3]
	orders[0].recipe = recipe_for(0)
	ticket_delay = service[2]
	message = "One basket, one grill. Switch tickets while they cook."
	if shared_board: message += " Sanitize before cold prep."

func busy(station: String) -> bool:
	if aid=="market" or (weekday_index < 0 and local.is_empty() and contract.is_empty()) or station not in ["Grill","Fryer"]: return false
	for t in orders:
		if t.ready > clock and t.step > 1 and t.recipe.steps[t.step-1] == station: return true
	return false

func weekly_dish(id: int) -> Dictionary:
	var items: Array = WEEK[weekday_index][1]
	var name: String = items[posmod(seed+id+int(id/4),3)]
	var steps := ["Prep"]
	for symbol in ROUTES[name][0]:
		steps.append({"F":"Fryer","G":"Grill","C":"Cold"}[symbol])
	steps.append("Plate")
	return {"name":name,"steps":steps,"wait":ROUTES[name][1]}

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
	if id==1 and not family.is_empty(): return family.recipe
	if id==2 and not breakfast.is_empty(): return breakfast
	if not contract.is_empty(): return Rounds.dish(contract,id,seed)
	if not local.is_empty(): return Neighborhood.dish(local,id,seed)
	if weekday_index >= 0: return weekly_dish(id)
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
	if not (portable or shared_board) or not dirty_board: return false
	for t: Dictionary in orders:
		if t.id == active and t.step == 0:
			return t.recipe.steps[1] == "Cold"
	return false

func setup(key: int, tickets: int) -> void:
	contract={}
	family={}
	breakfast={}
	local={}
	aid=""
	weekday_index = -1
	service_name = ""
	shared_board = false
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
	if finished or local.has("slip"): return
	clock += dt
	ticket_delay -= dt
	if next_order < total and ticket_delay <= 0.0 and orders.size() < station_capacity():
		var recipe: Dictionary = recipe_for(next_order)
		orders.append({"id":next_order,"recipe":recipe,"step":0,"ready":0.0,"deadline":clock+32.0})
		if (aid=="uptown" and next_order>0) or (aid=="runner" and next_order==1): orders.back().step=1
		if active == -1: active = next_order
		next_order += 1
		ticket_delay = (3.8 if next_order % 3 == 0 else 5.8) if portable and walk_up else (6.2 if portable else 5.5)
		if not contract.is_empty(): ticket_delay=1.4 if next_order%2 else 4.2
		if not local.is_empty(): ticket_delay=Neighborhood.arrival(self,orders.back())
		if weekday_index >= 0: ticket_delay = WEEK[weekday_index][2] + (1.5 if next_order%4==0 else 0.0)
		if specials != "": ticket_delay = 2.7 if next_order%3 else 5.2
	for i in range(orders.size()-1,-1,-1):
		var t: Dictionary = orders[i]
		if t.deadline <= clock or (aid!="river" and t.step >= 2 and clock > t.ready+8.0 and t.recipe.steps[t.step-1] != "Cold"):
			message = t.recipe.name + (" burned." if t.deadline > clock else " timed out.")
			if not local.is_empty(): Neighborhood.lost(local,t.id)
			if t.id == active: active = -1
			orders.remove_at(i)
	if active == -1 and not orders.is_empty(): active = orders[0].id
	finished = next_order == total and orders.is_empty()

func use(station: String) -> bool:
	if local.has("slip"): return false
	if station == "Sanitize":
		if not (portable or shared_board) or not dirty_board: return false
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
			if Neighborhood.cue(self,t): t.miscall=true
			message = t.recipe.name + " needs " + t.recipe.steps[t.step] + " first."
			return false
		if clock < t.ready:
			message = "Not ready yet. Check another ticket."
			return false
		if busy(station):
			message = station+" in use. Try the other station or prep another ticket."
			return false
		if (portable or shared_board) and station == "Prep" and t.recipe.steps[1] in ["Grill","Fryer"]: dirty_board = true
		t.step += 1
		if t.step == 2: t.ready = clock + t.recipe.wait
		elif t.step > 2: t.ready = clock + wait_for(station)
		if t.step == t.recipe.steps.size():
			served += 1
			if t.id==1 and not family.is_empty(): family.served=true
			if not local.is_empty(): Neighborhood.plated(self,t)
			orders.remove_at(i)
			active = -1 if orders.is_empty() else orders[0].id
			message = t.recipe.name + " served."
			if next_order == total and orders.is_empty(): finished = true
		elif Neighborhood.cue(self,t): message=t.recipe.name+" · Pick a finish."
		else: message = t.recipe.name + " > " + t.recipe.steps[t.step]
		return true
	return false

const FIELDS := ["service_name","weekday_index","shared_board","specials","variation","orders","total","served","mistakes","next_order","clock","active","finished","message","ticket_delay","seed","portable","walk_up","dirty_board","cleans"]

func snapshot() -> Dictionary:
	var v := {"local":local,"aid":aid,"contract":contract,"family":family,"breakfast":breakfast}
	for key in FIELDS: v[key] = get(key)
	return v.duplicate(true)

func restore(v: Dictionary) -> bool:
	if not v.has_all(FIELDS): return false
	for key in FIELDS:
		if typeof(v[key]) != typeof(get(key)): return false
	if v.total<1 or v.served<0 or v.served>v.next_order or v.next_order>v.total or v.orders.size()>3: return false
	for order in v.orders:
		if not order is Dictionary or not order.has_all(["id","recipe","step","ready","deadline"]): return false
		if not order.recipe is Dictionary or not order.recipe.has_all(["steps","name","wait"]): return false
		if order.step<0 or order.step>=order.recipe.steps.size(): return false
	if not v.get("local",{}) is Dictionary or not v.get("aid","") is String: return false
	if not v.get("contract",{}) is Dictionary: return false
	if not v.get("family",{}) is Dictionary: return false
	if not v.get("breakfast",{}) is Dictionary: return false
	breakfast=v.get("breakfast",{})
	family=v.get("family",{})
	contract=v.get("contract",{})
	local=v.get("local",{})
	aid=v.get("aid","")
	for key in FIELDS: set(key,v[key])
	return true
