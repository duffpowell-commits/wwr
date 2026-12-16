extends SceneTree
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var ui = load("res://scenes/main.tscn").instantiate()
	ui.autoplay = true
	ui.save_path = "user://timecard-test.save"
	root.add_child(ui)
	ui.new_run()
	if not ui.has_method("count_run"):
		push_error("No first-run timecard")
		quit(1)
		return
	ui.autoplay=false
	ui.run_idle=0
	ui.count_run(5.0)
	ui.count_run(38.0)
	assert(ui.c.s.timecard.home==30.0)
	ui.run_idle=0
	ui.mode="paused_line"
	ui.count_run(5.0)
	assert(ui.c.s.timecard.home==30.0)
	ui.mode="city"
	ui.run_focused=false
	ui.count_run(80.0)
	assert(ui.c.s.timecard.home==30.0)
	ui.run_focused=true
	ui.c.s.district="market"
	ui.count_run(12.5)
	assert(ui.c.s.timecard.market==12.5)
	ui.save()
	ui.resume()
	assert(ui.elapsed_text(ui.c.s.timecard.values().reduce(func(a,b):return a+b,0.0))=="0:00:42")
	ui.c.s.credits=true
	ui.count_run(28.0)
	assert(ui.c.s.timecard.market==12.5)
	ui.city_action("plus")
	assert(ui.c.s.timecard.is_empty())
	ui.autoplay=true
	ui.count_run(60.0)
	assert(ui.c.s.timecard.is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	print("PASS: saved district time, inactivity ceiling, background exclusion, credits freeze, NG+ reset, automation excluded")
	quit()
