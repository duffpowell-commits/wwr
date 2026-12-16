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
		check(false,"Missing button "+id)
		return
	ui.buttons[id].pressed.emit()

func launch() -> void:
	ui = load("res://scenes/main.tscn").instantiate()
	ui.save_path = "user://sale-test.save"
	ui.autoplay = true
	root.add_child(ui)

func run() -> void:
	launch()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	tap("new")
	tap("quest_board")
	tap("garage_sale")
	tap("a")
	if ui.mode != "sale":
		push_error("Missing sale setup")
		quit(1)
		return
	tap("counter")
	tap("sale_2")
	check(ui.c.s.sale.sales == [0],"Buyer was priced out")
	check(ui.c.s.slot==0 and ui.c.s.wallet==28,"Early income or time cost")
	ui.free()
	launch()
	tap("continue")
	check(ui.mode=="sale" and ui.c.s.sale.index==1,"Sale did not recover")
	tap("offer")
	tap("counter")
	tap("sale_1")
	tap("offer")
	tap("offer")
	check(ui.buttons.has("close_sale"),"No receipt")
	var earned: int = ui.c.s.sale.sales.reduce(func(a,b):return a+b,0)
	check(earned>0 and earned<45,"Incorrect total")
	tap("close_sale")
	check(ui.c.s.wallet==28 and ui.c.s.slot==1 and ui.c.s.fund==earned,"Settlement failed")
	check(ui.c.s.progress.garage_sale==1,"Sale skipped haggler")
	check(ui.c.s.sale.active==false,"Sale still live")
	ui.c.s.slot=2
	ui.c.s.progress.garage_sale=2
	tap("quest_board")
	tap("garage_sale")
	tap("b")
	check(ui.c.s.wallet==28 and ui.c.s.fund==earned,"Duplicated sale money")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if not errors: print("PASS: haggling, walk-away, cold sale, receipt, slot cost, one jar deposit")
	quit(1 if errors else 0)
