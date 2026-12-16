extends SceneTree
func _initialize() -> void:
	var source = load("res://scripts/dispatch.gd")
	if not source:
		quit(1)
		return
	for i in range(3):
		for alternate in range(2):
			var job: Dictionary = source.start(i,alternate)
			var before := job.duplicate(true)
			assert(not source.travel(job,5) and before == job)
			assert(not source.close_stop(job))
			var stops: Array = source.route(job)
			var paths := [[[1,3],[5]],[[2,4],[5,3]],[[1],[3,5],[4]]]
			for k in range(stops.size()):
				for destination in paths[i][k]:
					assert(source.travel(job,destination))
				assert(source.close_stop(job))
				assert(not source.close_stop(job))
			assert(source.finished(job))
			assert(not source.travel(job,3))
			assert(source.bonus(job) == 5)
	print("PASS: three dispatch routes, invalid turns, required drops, one completion and tip windows")
	quit()
