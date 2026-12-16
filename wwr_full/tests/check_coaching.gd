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
	ui.save_path = "user://test-coaching.save"
	root.add_child(ui)

func tap(key: String) -> void:
	var button: Button = ui.buttons.get(key)
	if not is_instance_valid(button) or button.disabled:
		expect(false,"Unavailable: "+key)
		return
	button.pressed.emit()

func run() -> void:
	launch()
	ui.new_run()
	tap("train")
	if not ui.buttons.has("lessons"):
		push_error("No curriculum")
		quit(1)
		return
	for course in ["sweep","rush","uppercut"]:
		tap("lessons")
		tap(course)
		expect(not ui.drill.react("jab"),"Early tap registered")
		var slot: int=ui.c.s.slot
		var reps: Array={"sweep":[["jab","heavy"],["dodge","heavy"],["jab","heavy"]],"rush":[["dodge","jab"],["jab","dodge"],["dodge","jab"]],"uppercut":[["jab","counter"],["heavy","counter"],["dodge","counter"]]}[course]
		ui.drill.tick(.8)
		tap("drill_counter")
		expect(ui.drill.progress==0 and ui.drill.phase=="reset","Wrong input did not reset")
		for rep in reps:
			ui.drill.tick(.8)
			tap("drill_"+rep[0])
			tap("drill_"+rep[1])
		tap("finish_drill")
		expect(ui.mode=="city" and course in ui.c.s.moves and ui.c.s.slot==slot+1,"Lesson did not settle")
		ui.free()
		launch()
		tap("continue")
		expect(course in ui.c.s.get("lessons",[]),"No saved lesson")
		tap("train")
	expect(ui.c.s.lessons.size()==3 and ui.c.s.wallet==28 and ui.c.s.wins==0,"Training granted fight wins or household pay")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: three Sonny courses, input errors, unlocks, cold Continue and no simulated fight rewards")
	quit(1 if failures else 0)
