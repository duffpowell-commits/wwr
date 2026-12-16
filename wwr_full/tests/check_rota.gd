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
	ui.save_path = "user://test-rota.save"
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
		ui.to_city()
		for key in ["quest_board","rival","a" if option==0 else "b"]: tap(key)
		if ui.mode!="rota":
			push_error("Missing crew rota")
			quit(1)
			return
		tap("crew_2")
		expect(ui.c.s.rota.jobs.is_empty(),"Closer assigned to breakfast")
		tap("crew_1")
		ui.free()
		launch()
		tap("continue")
		expect(ui.mode=="rota" and ui.c.s.rota.jobs==[1] and ui.choice==option,"Lost agreed opening")
		tap("undo_rota")
		tap("crew_0")
		tap("crew_1")
		tap("crew_2")
		tap("post_rota")
		expect(ui.c.s.slot==1 and ui.c.s.wallet==200 and ui.c.s.progress.rival==1 and ui.c.s.get("crew_week",[])==[0,1,2],"Wrong rota settlement")
		ui.c.s.progress.rival=2
		ui.c.s.progress.grandmas_recipe=3
		for key in ["quest_board","rival","a"]: tap(key)
		expect(ui.mode=="cook" and ui.line.rounds==3,"Missing cook-off")
		for i in 3:
			if i>0: tap("service_a")
			expect(ui.kitchen.specials==["rival","grandmas_recipe","rival"][i],"Wrong judge menu")
			ui.kitchen.served=ui.kitchen.total
			ui.kitchen.finished=true
			ui.settlement()
			if i<2: expect(ui.c.s.wallet==200 and ui.c.s.slot==1,"Double pay")
		expect(ui.mode=="city" and ui.c.s.wallet==286 and ui.c.s.slot==2 and ui.c.s.progress.rival==3,"Missing cook-off results")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: two crew plans, boundaries, undo, cold Continue and single cook-off pay")
	quit(1 if failures else 0)
