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
	ui.save_path = "user://test-guest.save"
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
	ui.new_run()
	tap("family")
	tap("cook")
	for i in 3: await process_frame
	var cold:Rect2=ui.buttons.Cold.get_global_rect()
	var plate:Rect2=ui.buttons.Plate.get_global_rect()
	ui.kitchen.finished=true
	ui.kitchen.served=ui.kitchen.total
	ui.settlement()
	for side in ["a","b"]:
		tap("quest_board")
		tap("big_idea")
		expect(ui.buttons.a.text.contains("10") and ui.buttons.b.text.contains("13") and ui.work.text.contains("slot"),"Missing service terms")
		tap(side)
		for i in 3: await process_frame
		expect(ui.buttons.Cold.get_global_rect()==cold and ui.buttons.Plate.get_global_rect()==plate,"Station moved")
		tap("pause_line")
		tap("leave")
		expect(ui.c.s.wallet==114 and ui.c.s.slot==2 and ui.c.s.progress.get("big_idea",0)==0 and not ui.c.s.has("rail"),"Abandonment settled")
		expect(not ui.text.text.contains("Shift grade") and ui.text.text.contains("Brittany") and ui.text.text.contains("no progress"),"Stale paycheck after abandoning")
	tap("quest_board")
	tap("big_idea")
	tap("a")
	ui.kitchen.served=3
	ui.kitchen.finished=true
	ui.settlement()
	expect(ui.c.s.wallet==120 and ui.c.s.slot==3 and ui.c.s.progress.get("big_idea",0)==0 and ui.text.text.contains("$6") and not ui.text.text.contains("abandoned"),"Failed service recycled old message")
	tap("quest_board")
	tap("big_idea")
	tap("a")
	ui.kitchen.served=6
	ui.kitchen.finished=true
	ui.settlement()
	expect(ui.c.s.wallet==132 and ui.c.s.slot==0 and ui.c.s.progress.big_idea==1 and ui.text.text.contains("$12"),"Guest service settled incorrectly")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: stall warning, stable station layout, abandon, low sales, successful service")
	quit(1 if failures else 0)
