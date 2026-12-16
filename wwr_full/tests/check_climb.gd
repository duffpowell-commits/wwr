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
	ui.save_path = "user://test-climb.save"
	root.add_child(ui)

func tap(key: String) -> void:
	var button: Button = ui.buttons.get(key)
	if not is_instance_valid(button) or button.disabled:
		expect(false,"Unavailable: "+key)
		return
	button.pressed.emit()

func run() -> void:
	launch()
	tap("new")
	ui.c.s.wallet = 1115
	ui.c.deposit(1000)
	ui.c.bus("uptown")
	ui.to_city()
	for id in ["quest_board","landlord","b","quest_board","landlord","a"]: tap(id)
	if ui.mode!="landing":
		expect(false,"Missing floor cards")
		quit(1)
		return
	var slot: int = ui.c.s.slot
	for i in range(4):
		expect(ui.c.s.climb.floor==i,"Wrong landing")
		tap("climb")
		expect(ui.arena.objective.kind == ["guard","relay","clear","rounds"][i],"Wrong fight rule")
		ui.arena.won = false
		ui.arena.ended = true
		ui.settlement()
		expect(ui.c.s.climb.floor==i and ui.mode=="landing","Failure skipped stage")
		tap("climb")
		ui.arena.won = true
		ui.arena.ended = true
		ui.settlement()
		if i==1:
			var old: Dictionary = ui.c.s.duplicate(true)
			ui.free()
			launch()
			tap("continue")
			expect(ui.mode=="landing" and ui.c.s==old,"Wrong resumed landing")
			tap("street")
			for id in ["quest_board","landlord","b"]: tap(id)
			expect(ui.c.s.climb.option==0 and ui.c.s.climb.floor==2,"Lost agreed route")
	expect(ui.mode=="city" and ui.c.s.progress.landlord==2 and not ui.c.s.has("climb"),"Rooftop remains locked")
	expect(ui.c.s.wallet==115 and ui.c.s.slot==slot and ui.c.s.wins==4,"Life penalty or duplicate progress")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures == 0: print("PASS: floor links, retry, cold Continue, route lock and independent household")
	quit(1 if failures else 0)
