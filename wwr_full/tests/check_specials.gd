extends SceneTree
const K = preload("res://scripts/kitchen.gd")
func _initialize() -> void:
	var k = K.new()
	for theme in ["grandmas_recipe","rival","gentrified","family_special"]:
		k.service(892,9,theme,0)
		var first: Dictionary = k.orders[0]
		assert(first.recipe.steps.size() > 3)
		assert(k.use("Prep"))
		assert(k.use(first.recipe.steps[1]))
		assert(not k.use(first.recipe.steps[2]))
		var calls := 2
		for i in range(2000):
			k.tick(.1)
			if k.finished: break
			for order in k.orders:
				if order.ready > k.clock: continue
				k.active = order.id
				if k.use(order.recipe.steps[order.step]): calls += 1
				break
		assert(k.served == 9 and calls > 29)
	k.setup(52,7)
	assert(k.orders[0].recipe.steps.size() == 3)
	print("PASS: composed menus, waiting for each station, mixed tickets and ordinary-service reset")
	quit()
