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
	ui.save_path = "user://test-window.save"
	root.add_child(ui)

func tap(key: String) -> void:
	var button: Button = ui.buttons.get(key)
	if not is_instance_valid(button) or button.disabled:
		expect(false,"Unavailable: "+key)
		return
	button.pressed.emit()

func run() -> void:
	launch()
	for option in 2:
		ui.new_run()
		ui.c.s.wallet=1200
		ui.c.deposit(1000)
		ui.c.bus("uptown")
		ui.c.s.progress.gentrified=2
		ui.c.s.tabled=1
		ui.c.s.slot=1
		ui.to_city()
		for key in ["quest_board","gentrified","a" if option==0 else "b","Prep","Fryer" if option==0 else "Grill"]: tap(key)
		ui.kitchen.tick(2.5)
		tap("Grill" if option==0 else "Fryer")
		ui.kitchen.tick(1.7)
		if option==1:
			tap("Cold")
			ui.kitchen.tick(1)
		tap("Plate")
		if ui.mode!="window":
			push_error("No window call")
			quit(1)
			return
		var first:int=ui.line.guest
		var clock:float=ui.kitchen.clock
		tap("seat_"+str((first+1)%3))
		expect(ui.mode=="window" and ui.line.recalls==1,"Wrong pass accepted")
		ui.free()
		launch()
		tap("continue")
		expect(ui.mode=="window" and ui.line.guest==first and ui.kitchen.clock==clock,"Lost pass")
		tap("seat_"+str(first))
		expect(ui.mode=="cook" and ui.line.handoffs==1 and ui.kitchen.served==1,"Duplicate plate")
		ui.kitchen.finished=true
		ui.kitchen.served=ui.kitchen.total
		ui.settlement()
		expect(ui.c.s.slot==2 and ui.c.s.wallet==286 and ui.c.s.progress.gentrified==3 and ui.c.s.window_log.recalls==1,"Lost guest ledger or duplicated pay")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: guest call on both opening menus, wrong pass, cold Continue, one settlement")
	quit(1 if failures else 0)
