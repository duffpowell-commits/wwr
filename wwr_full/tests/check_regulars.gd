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
	ui.save_path = "user://test-regulars.save"
	ui.autoplay = true
	root.add_child(ui)

func dinner(day:int, option:int) -> void:
	ui.c.s.day=day
	ui.c.s.slot=1
	ui.to_city()
	tap("cook")
	for i in 2:
		ui.kitchen.served=ui.kitchen.total
		ui.kitchen.next_order=ui.kitchen.total
		ui.kitchen.finished=true
		ui.kitchen.orders=[]
		ui.settlement()
		if i==0: tap("service_a")
	tap("service_b" if option else "service_a")

func run() -> void:
	launch()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	tap("new")
	dinner(6,1)
	if not ui.line.has("regular"):
		push_error("No first booking")
		quit(1)
		return
	var meal:Dictionary=ui.kitchen.orders[0].recipe
	check(meal.name=="Route hash" and ui.kitchen.orders[0].deadline==32,"Dine-in ticket")
	tap("Prep")
	tap("pause_line")
	ui.free()
	launch()
	tap("continue")
	tap("return_line")
	check(ui.kitchen.orders[0].step==1 and ui.kitchen.orders[0].recipe==meal,"Lost booking")
	for action in meal.steps.slice(1):
		ui.kitchen.tick(2)
		tap(action)
	check(ui.line.regular.served and not ui.c.s.has("regulars"),"Early or missed callback")
	ui.kitchen.served=ui.kitchen.total
	ui.kitchen.finished=true
	ui.kitchen.orders=[]
	ui.kitchen.next_order=ui.kitchen.total
	ui.settlement()
	check(ui.c.s.wallet==114 and ui.c.s.regulars.Inez.visits==1,"Duplicate pay or guest")
	ui.free()
	launch()
	tap("continue")
	dinner(21,0)
	check(ui.kitchen.orders[0].recipe==meal and ui.kitchen.orders[0].deadline==15,"New usual not on the next bus")
	ui.kitchen.tick(16)
	tap("pause_line")
	tap("leave")
	check(ui.c.s.regulars.Inez.visits==1 and ui.c.s.wallet==114,"Abandoned table was counted")
	for day in [11,16]:
		dinner(day,0)
		check(ui.line.regular.who==("Mo" if day==11 else "Alma"),"Wrong booth")
		tap("pause_line")
		tap("leave")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if not errors: print("PASS: ordinary dinner guest routes, cold order and callback, deadline, abandonment, single wage")
	quit(1 if errors else 0)
