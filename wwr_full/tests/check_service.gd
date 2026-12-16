extends SceneTree
var ui: Node
var errors := 0
func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, why: String) -> void:
	if not ok:
		errors += 1
		push_error(why)

func tap(id: String) -> void:
	if not ui.buttons.has(id) or ui.buttons[id].disabled:
		check(false,"Missing "+id)
		return
	ui.buttons[id].pressed.emit()

func launch() -> void:
	ui = load("res://scenes/main.tscn").instantiate()
	ui.save_path = "user://test-cold-service.save"
	ui.autoplay = true
	root.add_child(ui)

func run() -> void:
	launch()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	tap("new")
	ui.c.s.day = 8
	tap("rest")
	tap("cook")
	tap("Prep")
	tap(ui.kitchen.orders[0].recipe.steps[1])
	ui.kitchen.tick(.4)
	if not ui.buttons.has("pause_line"):
		push_error("No service break")
		quit(1)
		return
	tap("pause_line")
	var orders: Array = ui.kitchen.orders.duplicate(true)
	var elapsed: float = ui.kitchen.clock
	ui.free()
	launch()
	tap("continue")
	check(ui.mode=="paused_line" and ui.kitchen.clock==elapsed and ui.kitchen.orders==orders,"Active ticket changed at Continue")
	tap("return_line")
	for i in 3:
		ui.kitchen.served=ui.kitchen.total
		ui.kitchen.finished=true
		ui.kitchen.orders=[]
		ui.kitchen.next_order=ui.kitchen.total
		ui.settlement()
		if i<2:
			check(ui.mode=="briefing" and ui.c.s.slot==1 and ui.c.s.wallet==28,"Early paycheck")
			ui.free()
			launch()
			tap("continue")
			check(ui.mode=="briefing","Lost the next seating")
			tap("service_b" if i==1 else "service_a")
			check(ui.mode=="cook" and ui.kitchen.service_name!="","Service reset")
	check(ui.mode=="city" and ui.c.s.slot==2 and ui.c.s.wallet==114 and not ui.c.s.has("rail"),"Payroll or reset")
	ui.free()
	launch()
	tap("continue")
	check(ui.mode=="city" and ui.c.s.wallet==114,"Duplicate payout")
	tap("rest")
	tap("rest")
	tap("rest")
	tap("cook")
	tap("pause_line")
	tap("leave")
	ui.free()
	launch()
	tap("continue")
	check(ui.mode=="city" and ui.c.s.wallet==114,"Ghost ticket or paid exit")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if not errors: print("PASS: live tickets, cold service break, three seatings, once-only payroll and quit")
	quit(1 if errors else 0)
