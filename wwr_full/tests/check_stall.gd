extends SceneTree
const K = preload("res://scripts/kitchen.gd")
func _initialize() -> void:
	var k := K.new()
	if not k.has_method("setup_stall"):
		failed("Portable service cannot yet model multiple prep surfaces or clean a board.")
		return
	k.setup_stall(0,false)
	if k.station_capacity() != 2 or k.total != 10:
		failed("Preorders need two work slots and ten tickets.")
		return
	for i in range(1500):
		if k.finished: break
		k.tick(.10)
		for t in k.orders:
			var next: String = t.recipe.steps[t.step]
			if next == "Plate" and t.ready > k.clock: continue
			k.active = t.id
			if k.needs_clean():
				if k.use("Prep") or not k.use("Sanitize"):
					failed("Vegetable prep accepted a board in need of sanitation.")
					return
			k.use(next)
			break
	if not k.finished or k.served != 10 or k.cleans < 1:
		failed("Preorder run did not exercise surface cleanup and full service.")
		return
	k.setup_stall(0,true)
	if k.total != 13 or k.station_capacity() != 1:
		failed("Walk-up outcome needs a tighter rack and larger rush.")
		return
	print("PASS: portable service clears orders with sanitation and a branching ticket rack")
	quit()
func failed(why: String) -> void:
	push_error(why)
	quit(1)
