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
	ui.save_path = "user://test-bargain.save"
	root.add_child(ui)

func tap(key: String) -> void:
	var button: Button = ui.buttons.get(key)
	if not is_instance_valid(button) or button.disabled:
		expect(false,"Unavailable: "+key)
		return
	button.pressed.emit()

func run() -> void:
	launch()
	for omit in 3:
		ui.new_run()
		ui.c.s.wallet=1200
		ui.c.deposit(1000)
		ui.c.bus("uptown")
		ui.to_city()
		for key in ["quest_board","gentrified","a" if omit==0 else "b"]: tap(key)
		if ui.mode!="bargain":
			push_error("No open hearing")
			quit(1)
			return
		tap("proposal_0")
		tap("proof_2")
		expect(ui.c.s.hearing.proven.is_empty(),"Wrong evidence accepted")
		tap("proof_1")
		ui.free()
		launch()
		tap("continue")
		expect(ui.mode=="bargain" and ui.c.s.hearing.proven==[0],"Lost testimony")
		for i in [1,2]:
			tap("proposal_"+str(i))
			tap("proof_"+str([1,2,0][i]))
		tap("table_"+str(omit))
		tap("reconsider")
		tap("table_"+str(omit))
		tap("sign")
		expect(ui.c.s.slot==1 and ui.c.s.wallet==200 and ui.c.s.tabled==omit and ui.c.s.progress.gentrified==1,"Settlement changed time or cash")
		for key in ["quest_board","gentrified","a"]: tap(key)
		expect(ui.arena.wave_count==(3 if omit==0 else 2),"Manager count ignores contract")
		ui.arena.won=true
		ui.arena.ended=true
		ui.settlement()
		for key in ["quest_board","gentrified","a"]: tap(key)
		expect(ui.mode=="cook" and ui.kitchen.shared_board==(omit==1),"Board ignores contract")
		ui.kitchen.served=ui.kitchen.total
		ui.kitchen.finished=true
		ui.settlement()
		for key in ["quest_board","gentrified","a"]: tap(key)
		expect(ui.arena.wave_count==(5 if omit==2 else 4) and ui.arena.lead=="gentrified","Walk-in ignores bus or boss")
		ui.arena.won=true
		ui.arena.ended=true
		ui.settlement()
		expect(ui.c.quest_done("gentrified") and ui.c.s.note.contains(ui.TERMS[omit][4]),"No epilogue")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: evidence, cold resume, three contract outcomes and opening-night consequences")
	quit(1 if failures else 0)
