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
	ui.save_path = "user://test-brunch.save"
	root.add_child(ui)

func tap(key: String) -> void:
	var button: Button = ui.buttons.get(key)
	if not is_instance_valid(button) or button.disabled:
		expect(false,"Unavailable: "+key)
		return
	button.pressed.emit()

func run() -> void:
	launch()
	for opt in 2:
		ui.new_run()
		ui.c.s.day=4
		ui.c.s.progress.big_idea=1
		ui.to_city()
		for key in ["quest_board","big_idea","a" if opt==0 else "b"]: tap(key)
		if ui.mode!="brunch":
			expect(false,"Missing three receipts")
			quit(1)
			return
		tap("piece_1")
		if opt==0: expect(ui.c.s.brunch.pieces==[0,0,0],"Fed a later ticket first")
		else: expect(ui.c.s.brunch.pieces==[0,1,0],"Split failed")
		tap("piece_0")
		ui.free()
		launch()
		tap("continue")
		expect(ui.mode=="brunch" and ui.choice==opt,"Lost brunch")
		if opt==0:
			tap("piece_0")
			tap("piece_0")
		else: tap("piece_2")
		tap("serve_coin")
		expect(ui.mode=="fight","Relay missing")
		ui.arena.ended=true
		ui.arena.won=false
		ui.settlement()
		expect(ui.c.s.progress.big_idea==1 and ui.c.s.wallet==28,"Life changed")
		for key in ["quest_board","big_idea","a","serve_coin"]: tap(key)
		ui.arena.ended=true
		ui.arena.won=true
		ui.settlement()
		expect(ui.c.s.progress.big_idea==2 and ui.c.s.wallet==28 and not ui.c.s.has("brunch"),"Receipt settled twice")
		ui.c.s.day=7
		for key in ["quest_board","big_idea","b"]: tap(key)
		expect(ui.mode=="meeting","Meeting missing")
		tap("audit_0")
		expect(ui.c.s.meeting.step==0,"Flawed agreement accepted")
		tap("audit_1")
		tap("audit_0" if opt==0 else "audit_1")
		tap("audit_2")
		expect(ui.mode=="fight" and ui.c.s.progress.big_idea==3 and ui.c.s.wallet==28 and ui.c.s.fund>=8 and ui.c.s.slot==1,"Recruiter brawl or prior deposit missing")
		var deposited:int=ui.c.s.fund
		ui.arena.ended=true
		ui.arena.won=opt==1
		ui.settlement()
		expect(ui.mode=="city" and ui.c.s.slot==1 and ui.c.s.fund==deposited and ui.c.s.wallet==28 and ui.c.s.progress.big_idea==3,"Recruiter altered the deposit")
		ui.free()
		launch()
		tap("continue")
		expect(ui.mode=="city" and ui.c.s.fund==deposited and not ui.c.s.has("meeting"),"Cold Continue paid twice")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: brunch allocation, cold Continue, relay retry, evidence branch, proceeds into fund once")
	quit(1 if failures else 0)
