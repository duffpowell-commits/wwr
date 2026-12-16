extends SceneTree

func _initialize() -> void:
	var path := "res://scripts/sonny_drill.gd"
	if not ResourceLoader.exists(path):
		fail("League qualification has no playable tell/dodge/counter drill.")
		return
	var lesson: Script = load(path)
	var d = lesson.new()
	d.begin(false)
	if d.react("counter") or d.progress != 0:
		fail("Counter should not succeed before the opponent commits.")
		return
	d.tick(.8)
	if not d.react("dodge") or not d.react("counter") or d.progress != 1:
		fail("A dodge should open the counter window and advance once.")
		return
	if d.react("counter") or d.progress != 1:
		fail("One opening paid the drill twice.")
		return
	for i in range(2):
		d.tick(.8)
		if d.react("dodge"): d.react("counter")
	if not d.passed():
		fail("Three complete reactions did not pass defensive qualification.")
		return
	print("PASS: defense requires timing, repeat punches don't count, three clean reps qualify")
	quit()

func fail(why: String) -> void:
	push_error(why)
	quit(1)
