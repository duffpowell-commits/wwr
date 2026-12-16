extends RefCounted
## Integer cents from shelf tags to receipt; household money changes on explicit checkout.
const GOODS := [
	["Dairy","Milk",496],["Dairy","Yogurt",606],
	["Produce","Apples",371],["Produce","Peppers",429],
	["Pantry","Rice",583],["Pantry","Pasta",467]
]
var products: Array = []
var basket: Array[int] = []
var cash_cents := 0
var match_policy := false

func open(seed_value: int, cash: int, store_match: bool) -> void:
	cash_cents = cash
	match_policy = store_match
	basket.clear()
	products.clear()
	for i in range(GOODS.size()):
		var row: Array = GOODS[i]
		var fluctuation := posmod(seed_value*7+i*77,189)
		var price := int(row[2])+fluctuation
		var saving := 0
		if store_match and i%2 == 0: saving = 75
		if not store_match and i == 2: saving = 100
		products.append({"cat":row[0],"name":row[1],"cents":price,"saving":saving})

func toggle(i: int) -> void:
	if i < 0 or i >= products.size(): return
	if i in basket:
		basket.erase(i)
		return
	for old in basket.duplicate():
		if products[old].cat == products[i].cat: basket.erase(old)
	basket.append(i)

func shelf_total() -> int:
	var amount := 0
	for i in basket: amount += int(products[i].cents)
	return amount

func total() -> int:
	var saving := 0
	var use_count := 0
	for i in basket:
		if products[i].saving > 0 and use_count < (2 if match_policy else 1):
			use_count += 1
			saving += int(products[i].saving)
	return shelf_total()-saving

func valid() -> bool:
	return basket.size() == 3 and total() <= cash_cents

func dollars(cents: int) -> String:
	return "$%.2f" % (cents/100.0)
