extends SceneTree

var ui: Node
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, reason: String) -> void:
	if ok: return
	failures += 1
	push_error(reason)

func launch() -> void:
	ui = load("res://scenes/main.tscn").instantiate()
	ui.autoplay = true
	ui.save_path = "user://test-evening.save"
	root.add_child(ui)

func tap(key: String) -> void:
	var button: Button = ui.buttons.get(key)
	if not is_instance_valid(button) or button.disabled:
		expect(false,"Unavailable: "+key)
		return
	button.pressed.emit()

func run() -> void:
	launch()
	tap("new")
	ui.c.s.slot = 2
	ui.c.s.relation = 2
	ui.to_city()
	expect(not ui.buttons.has("date"),"Unlocked too early")
	ui.c.s.relation = 3
	ui.to_city()
	if not ui.buttons.has("date"):
		expect(false,"Missing Madison evenings")
		quit(1)
		return
	for i in range(3):
		ui.c.s.relation = [3,8,16][i]
		ui.c.s.slot = 2
		ui.to_city()
		tap("date")
		tap("plan_1")
		var before: Dictionary = ui.c.s.duplicate(true)
		ui.free()
		launch()
		tap("continue")
		expect(ui.mode=="evening" and ui.c.s==before,"Lost Madison’s answer on reload")
		tap("answer_0")
		expect(ui.c.s.slot==3 and ui.c.s.evenings.size()==i+1 and not ui.buttons.has("date"),"Duplicate or free visit")
	ui.c.s.day = 78
	ui.c.s.wallet = 5000
	ui.c.deposit(5000)
	ui.to_city()
	tap("college")
	tap("photo_4")
	tap("pack_0")
	tap("pack_2")
	tap("pack_0")
	tap("pack_1")
	tap("seal_box")
	tap("route_1")
	expect(not ui.c.s.credits and ui.c.s.departure.step==2,"Wrong transfer skipped the trip")
	var state: Dictionary = ui.c.s.duplicate(true)
	ui.free()
	launch()
	tap("continue")
	expect(ui.mode=="departure" and ui.c.s==state,"College trip lost transfer or packing")
	tap("route_0")
	tap("route_2")
	tap("goodbye_1")
	expect(ui.c.s.credits and ui.c.s.departure.photo==4 and ui.c.s.departure.packed==[2,1],"Lost album or box")
	tap("roll_credits")
	tap("plus")
	expect(not ui.c.s.has("departure") and not ui.c.s.has("evenings"),"NG+ reused college day")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures == 0: print("PASS: three Madison evenings, saved choices, packing, transfer retry, cold-load departure and NG+")
	quit(1 if failures else 0)
