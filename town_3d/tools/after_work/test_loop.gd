extends SceneTree
var failures := 0
func check(label: String, good: bool) -> void:
	print(("PASS " if good else "FAIL ") + label)
	if not good: failures += 1
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var path := "res://tools/after_work/evening.gd"
	check("evening adapter exists", ResourceLoader.exists(path))
	if failures:
		quit(1)
		return
	var E = load(path)
	var a = E.new()
	var b = E.new()
	check("identical fictional shift fixtures", a.state == b.state and a.state.cash == 80)
	check("pay uses canonical shift formula", a.state.shift_pay == 72 and a.state.energy == 38)
	check("pay bill succeeds", a.choose("bill") and a.state.cash == 10 and not a.state.obligations.has("work_shoes"))
	check("unaffordable social option rejected without mutation", not a.choose("social") and a.state.cash == 10)
	check("duplicate obligation cannot be paid", not a.choose("bill"))
	check("eat and rest fit", a.choose("eat") and a.choose("rest"))
	check("time limit rejects chores", not a.choose("chores") and a.state.minutes == 30)
	var first = a.finish()
	check("paid bill stays paid and laundry returns", not first.obligations.has("work_shoes") and first.obligations.has("laundry"))
	check("morning is idempotent", a.finish() == first and not a.choose("eat"))
	b.choose("social"); b.choose("chores"); b.choose("eat")
	var second = b.finish()
	var c = E.new(); c.choose("rest"); c.choose("eat"); var third = c.finish()
	check("three outcomes differ in cash, relationship and next-day obligations", first.cash != second.cash and second.relationship > first.relationship and not second.obligations.has("laundry") and third.obligations.has("work_shoes") and third.energy > second.energy)
	check("deferred bill remains due tomorrow", second.obligations.has("work_shoes"))
	var t = E.new(); t.choose("eat"); t.choose("social")
	var save_path := "user://after_work_preview_test.json"
	check("save uses preview path", t.save(save_path))
	var restored = E.new()
	check("resume exact choice state", restored.resume(save_path) and restored.state == t.state)
	check("resume cannot repeat action", not restored.choose("eat"))
	check("production save path rejected", not t.save("user://duffquest_save.json"))
	restored.reset(save_path)
	check("reset deletes preview save and restores opening", restored.state == E.new().state and not FileAccess.file_exists(save_path))
	check("elapsed clock API exists", t.has_method("elapse"))
	if t.has_method("elapse"):
		for route in [["bill", "eat", "rest"], ["social", "chores", "eat"], ["rest", "eat"]]:
			var uninterrupted = E.new()
			var split = E.new()
			for id in route:
				uninterrupted.elapse(2); uninterrupted.choose(id)
				split.elapse(2); split.choose(id); split.save(save_path)
				var loaded = E.new()
				check("reload preserves exactly-once shift and action " + id, loaded.resume(save_path) and loaded.state == split.state)
				split = loaded
			check("uninterrupted and resumed morning agree " + str(route), uninterrupted.finish() == split.finish())
			split.save(save_path); var morning = E.new()
			check("finished resume cannot replay pay or morning", morning.resume(save_path) and morning.finish() == split.state and morning.state.shift_pay == 72)
		var end = E.new(); end.elapse(999)
		check("elapsed time caps at zero and prevents all actions", end.state.minutes == 0 and not end.choose("eat"))
		end.reset(save_path)
		var precise = E.new(); precise.elapse(2)
		precise.save(save_path, Vector3(1,0,1), .625)
		var precise_load = E.new()
		check("position and fractional minute survive save", precise_load.resume(save_path) and precise_load.resume_position == Vector3(1,0,1) and is_equal_approx(precise_load.resume_fraction, .625))
		precise_load.reset(save_path)
		var Save = load("res://scripts/save_game.gd")
		Save.write({"after_work_schema": 1, "choices": ["bill", "eat"], "finished": false}, save_path)
		var old_save = E.new()
		check("legacy schema 1 resumes without repaying shift", old_save.resume(save_path) and old_save.state.cash == 2 and old_save.state.energy == 63 and not old_save.state.obligations.has("work_shoes"))
		Save.write({"after_work_schema": 2, "history": ["bill", "bill"], "finished": false}, save_path)
		var bad = E.new()
		check("duplicate saved action rejected atomically", not bad.resume(save_path) and bad.state == E.new().state)
		bad.reset(save_path)
	quit(1 if failures else 0)
