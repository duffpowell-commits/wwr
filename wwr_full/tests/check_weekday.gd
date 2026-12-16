extends SceneTree
const K = preload("res://scripts/kitchen.gd")
func _initialize() -> void:
	var k := K.new()
	if not k.has_method("weekday"):
		push_error("No rotating meal services")
		quit(1)
		return
	var seen := {}
	var dishes := {}
	var cleans := 0
	var blocks := 0
	for day in range(7):
		k.weekday(20+day,15,day)
		seen[k.service_name] = true
		for tick in range(2500):
			k.tick(.12)
			if k.finished: break
			for t in k.orders:
				dishes[t.recipe.name] = true
				k.active = t.id
				if t.ready > k.clock: continue
				var step: String = t.recipe.steps[t.step]
				if k.needs_clean():
					assert(not k.use("Prep"))
					assert(k.use("Sanitize"))
					cleans += 1
				if k.busy(step):
					assert(not k.use(step))
					blocks += 1
					continue
				assert(k.use(step))
				break
		assert(k.finished and k.served==15)
	assert(seen.size()==7 and dishes.size()>=14 and cleans>0 and blocks>0)
	k.setup(1,7)
	assert(k.service_name=="" and not k.busy("Grill"))
	print("PASS: seven services, %d dishes, %d cleanups, %d contested station taps, no missed tickets" % [dishes.size(),cleans,blocks])
	quit()
