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
	ui.save_path = "user://test-hall.save"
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
	for id in ["quest_board","no_sleep","b","quest_board","no_sleep","a"]: tap(id)
	if ui.mode!="monitor":
		expect(false,"Missing monitor")
		quit(1)
		return
	var slot: int = ui.c.s.slot
	for i in range(3):
		expect(ui.c.s.watch.stage==i,"Skipped a watch")
		tap("sound_"+str([0,1,2][i]))
		expect(ui.mode=="monitor","Wrong sound passed")
		tap("sound_"+str([1,2,0][i]))
		expect(ui.mode=="fight" and ui.arena.objective.kind==["guard","relay","rounds"][i],"Wrong dream")
		ui.arena.ended=true
		ui.arena.won=false
		ui.settlement()
		expect(ui.c.s.watch.stage==i and ui.mode=="monitor","Loss lost checkpoint")
		tap("dream_retry")
		ui.arena.ended=true
		ui.arena.won=true
		ui.settlement()
		if i==0:
			ui.free()
			launch()
			tap("continue")
			expect(ui.mode=="monitor" and ui.c.s.watch.stage==1,"Watch not saved")
			tap("street")
			for id in ["quest_board","no_sleep","b"]: tap(id)
			expect(ui.choice==0 and ui.c.s.watch.stage==1,"Wrong corner on resume")
	expect(ui.mode=="city" and ui.c.s.progress.no_sleep==2 and not ui.c.s.has("watch"),"Empty Monitor not unlocked")
	expect(ui.c.s.wallet==28 and ui.c.s.slot==slot and ui.c.s.wins==3,"Life changed during dream")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: monitor clues, three dreams, fail/retry, saved corner and no household penalty")
	quit(1 if failures else 0)
