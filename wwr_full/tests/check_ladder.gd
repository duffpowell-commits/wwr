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
	ui.save_path = "user://test-ladder.save"
	root.add_child(ui)

func tap(key: String) -> void:
	var button: Button = ui.buttons.get(key)
	if not is_instance_valid(button) or button.disabled:
		expect(false,"Unavailable: "+key)
		return
	button.pressed.emit()

func run() -> void:
	launch()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	tap("new")
	ui.c.s.progress.league=1
	ui.to_city()
	if not ui.buttons.has("ladder"):
		push_error("No League circuit")
		quit(1)
		return
	ui.c.s.wallet=1000
	ui.c.deposit(1000)
	var start_day: int=ui.c.s.day
	for district in ["home","market","river","uptown"]:
		ui.c.bus(district)
		ui.to_city()
		for i in 3:
			tap("ladder")
			expect(ui.buttons.has("match_"+str(i)),"Missing next bout")
			if i<2: expect(ui.buttons["match_"+str(i+1)].disabled,"Skipped rank")
			tap("match_"+str(i))
			if i==0:
				ui.arena.hp=0
				ui.arena.step(.04)
				ui.settlement()
				expect(ui.c.s.get("rankings",{}).get(district,0)==0,"Loss awarded a rank")
				tap("ladder")
				tap("match_0")
			ui.arena.ended=true
			ui.arena.won=true
			ui.settlement()
			expect(ui.c.s.rankings[district]==i+1,"Missing rank")
			if i==1:
				ui.free()
				launch()
				tap("continue")
				expect(ui.c.s.rankings[district]==2,"Cold Continue lost ranking")
		tap("ladder")
		tap("match_0")
		ui.arena.ended=true
		ui.arena.won=true
		ui.settlement()
		expect(ui.c.s.rankings[district]==3,"Replay lost rank")
	expect(ui.c.s.day==start_day and ui.c.s.wallet==0 and ui.c.s.slot==0 and ui.c.s.fund==1000,"Changed household")
	expect("sidestep" in ui.c.s.moves and "rhythm" in ui.c.s.moves,"Missing unlocks")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: 12 district cards, rank gates, loss, cold Continue, replay, combat-only rewards")
	quit(1 if failures else 0)
