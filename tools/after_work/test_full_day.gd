extends SceneTree
var failures := 0
func check(name: String, ok: bool):
	print(("PASS " if ok else "FAIL ")+name)
	if not ok: failures += 1
func _initialize(): call_deferred("run")
func run():
	var path := "res://tools/after_work/day.gd"
	check("day adapter exists",ResourceLoader.exists(path))
	if failures: quit(1); return
	var D = load(path); var a = D.new(); var b = D.new()
	var route = ["ready","travel","prep","wash","grill","fryer","salad","pass","close","home","bill","eat","rest"]
	check("starts before pay",a.state.cash == 8 and a.state.energy == 58 and a.state.shift_pay == 0 and a.state.phase == "ready")
	check("cannot pay or close early",not a.choose("close") and not a.choose("bill"))
	for id in route:
		check("accept expected action "+id,a.choose(id))
		check("interrupted accepts "+id,b.choose(id))
		check("save "+id,b.save(D.TEST_DAY_SAVE))
		var c = D.new(); check("resume identical after "+id,c.resume(D.TEST_DAY_SAVE) and c.state == b.state); b = c
		if id == "close":
			check("canonical station count/pay/fatigue once",a.state.stations.size() == 8 and a.state.shift_pay == 72 and a.state.cash == 80 and a.state.energy == 38 and a.state.relationship == 45)
			check("cannot close twice",not a.choose("close"))
	check("same morning",a.finish() == b.finish() and a.state.cash == 2 and a.state.energy == 97 and a.state.day == 8)
	check("finish idempotent",a.finish() == a.state and not a.choose("close"))
	b.save(D.TEST_DAY_SAVE); var finished = D.new(); check("finished resume",finished.resume(D.TEST_DAY_SAVE) and finished.state == a.state)
	check("production path rejected",not a.save("user://duffquest_save.json") and not a.save("user://after_work_preview.json"))
	finished.reset(D.TEST_DAY_SAVE); check("reset clears day only",finished.state == D.new().state and not FileAccess.file_exists(D.TEST_DAY_SAVE))
	var timed = D.new(); var split = D.new()
	for id in route:
		if timed.state.phase == "evening": timed.elapse(2); split.elapse(2)
		timed.choose(id); split.choose(id)
		split.save(D.TEST_DAY_SAVE,Vector3(1,0,-1),.625)
		var restored = D.new(); check("timed full day resume "+id,restored.resume(D.TEST_DAY_SAVE) and restored.state == split.state and is_equal_approx(restored.resume_fraction,.625)); split = restored
	check("timed uninterrupted and resumed morning equivalent",timed.finish() == split.finish() and timed.state.cash == 2 and timed.state.shift_pay == 72)
	split.reset(D.TEST_DAY_SAVE)
	# A corrupt completion flag cannot manufacture a morning or mutate a valid active run.
	var live = D.new()
	check("fixture accepts ready",live.choose("ready"))
	check("fixture save with resume metadata",live.save(D.TEST_DAY_SAVE,Vector3(1,0,-1),.625))
	var restored_live = D.new()
	check("fixture resumes metadata",restored_live.resume(D.TEST_DAY_SAVE))
	var prior_state: Dictionary = restored_live.state.duplicate(true)
	var prior_history: Array = restored_live.history.duplicate()
	check("write malformed finished flag",D.SaveGame.write({"after_work_schema":2,"history":[],"finished":true,"fraction":0.0},D.TEST_DAY_SAVE))
	check("reject finished flag before evening",not restored_live.resume(D.TEST_DAY_SAVE))
	check("invalid finished flag preserves live state and resume metadata",restored_live.state == prior_state and restored_live.history == prior_history and restored_live.has_resume_position and restored_live.resume_position == Vector3(1,0,-1) and is_equal_approx(restored_live.resume_fraction,.625))
	restored_live.reset(D.TEST_DAY_SAVE)
	quit(1 if failures else 0)
