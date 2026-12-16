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
	ui.save_path = "user://test-pickup.save"
	root.add_child(ui)

func tap(key: String) -> void:
	var button: Button = ui.buttons.get(key)
	if not is_instance_valid(button) or button.disabled:
		expect(false,"Unavailable: "+key)
		return
	button.pressed.emit()

func visit(at: int) -> void:
	tap("door_"+str(at))
	for i in 150: ui.arena.step(.04)
	ui.nearby_door()
	tap("enter")

func run() -> void:
	launch()
	for option in 2:
		ui.new_run()
		ui.c.s.wallet=110
		ui.c.deposit(100)
		ui.c.bus("market")
		ui.c.s.progress.daycare=2
		ui.c.s.daycare.admission="trial" if option==1 else "full"
		ui.to_city()
		for key in ["quest_board","daycare","a" if option==0 else "b"]: tap(key)
		if ui.mode!="pickup":
			push_error("Pickup handoff missing")
			quit(1)
			return
		tap("collect")
		visit(1)
		expect(ui.c.s.pickup.step==0,"Missed a pickup stop")
		ui.tick_pickup(52.0)
		expect(ui.mode=="pickup" and ui.c.s.slot==0 and ui.c.s.wallet==10,"Late route cost a slot or money")
		tap("untimed")
		visit(0 if option==0 else 3)
		ui.free()
		launch()
		tap("continue")
		expect(ui.mode=="pickup" and ui.c.s.pickup.step==1,"Resume lost a pickup")
		tap("collect")
		ui.tick_pickup(120.0)
		expect(ui.mode=="walk","Untimed expired")
		visit(2 if option==0 else 0)
		visit(1)
		expect(ui.mode=="city" and ui.c.s.slot==1 and ui.c.s.progress.daycare==3,"Incorrect slot settlement")
		expect(ui.c.s.relation==1 and ui.c.s.wallet==10 and ui.c.s.fund==100 and not ui.c.s.has("pickup"),"Duplicate cost or reward")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: daycare routes, wrong stop, clock retry, untimed cold Continue and one household action")
	quit(1 if failures else 0)
