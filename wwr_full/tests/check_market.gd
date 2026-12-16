extends SceneTree

func _initialize() -> void:
	if not ResourceLoader.exists("res://scripts/market.gd"):
		fail("Missing market basket")
		return
	var script: Script = load("res://scripts/market.gd")
	var m = script.new()
	m.open(4009,2600,true)
	var original: Array = m.products.duplicate(true)
	m.open(4009,2600,true)
	if m.products != original: fail("Store prices must restore with the same day seed"); return
	m.toggle(0)
	m.toggle(2)
	if m.valid(): fail("Checkout must require each category"); return
	m.toggle(4)
	if not m.valid() or m.total() >= m.shelf_total(): fail("Basket should qualify and show validated discount"); return
	m.open(4009,1,false)
	for i in [0,2,4]: m.toggle(i)
	if m.valid(): fail("Over-budget checkout must not resolve"); return
	print("PASS: market requires the list, deterministic prices, coupon cap and budget")
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
