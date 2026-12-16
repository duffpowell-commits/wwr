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
	ui.save_path = "user://test-pageant.save"
	root.add_child(ui)

func tap(key: String) -> void:
	var button: Button = ui.buttons.get(key)
	if not is_instance_valid(button) or button.disabled:
		expect(false,"Unavailable: "+key)
		return
	button.pressed.emit()

func run() -> void:
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size=Vector2i(450,800)
	launch()
	for route in 2:
		ui.new_run()
		ui.c.s.wallet=140
		ui.c.deposit(100)
		ui.c.bus("market")
		ui.to_city()
		for action in ["quest_board","pageant","a" if route==0 else "b"]: tap(action)
		if ui.mode!="pageant":
			push_error("No photographer")
			quit(1)
			return
		tap("shutter")
		expect(ui.c.s.roll.shots==0 and ui.c.s.slot==0,"Bad shot moved time")
		tap("fr_left" if route==0 else "fr_right")
		ui.free()
		launch()
		tap("continue")
		expect(ui.mode=="pageant" and ui.c.s.roll.x==(-1 if route==0 else 1) and ui.c.s.roll.option==route,"Lost camera on Continue")
		tap("shutter")
		tap("fr_center")
		tap("closer")
		tap("shutter")
		tap("fr_right" if route==0 else "fr_left")
		tap("shutter")
		expect(ui.c.s.roll.shots==3,"Missing contact sheet")
		tap("keep_2")
		expect(ui.mode=="city" and ui.c.s.slot==1 and ui.c.s.wallet==40 and ui.c.s.fund==100 and ui.c.s.pageant_photo.frame==2,"Awarded prize before finale")
		ui.c.s.progress.pageant=2
		ui.c.s.slot=2
		ui.to_city()
		for action in ["quest_board","pageant","b","deposit","fridge","fair_print"]: tap(action)
		expect(ui.c.s.fund==130 and ui.c.s.slot==3 and ui.arena.backdrop.has_node("Octavia"),"Missing album or prize duplicated")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: pageant framing, both routes, saved camera, chosen print and one prize")
	quit(1 if failures else 0)
