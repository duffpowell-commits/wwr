extends SceneTree

var ui: Node
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func boot() -> void:
	ui = load("res://scenes/main.tscn").instantiate()
	ui.autoplay = true
	ui.save_path = "user://inspection-controls.save"
	root.add_child(ui)

func tap(id: String) -> void:
	var b: Button = ui.buttons.get(id)
	if not is_instance_valid(b) or b.disabled:
		push_error("Unavailable: "+id)
		failures += 1
		return
	b.pressed.emit()

func expect(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)

func run() -> void:
	boot()
	tap("new")
	ui.c.s.wallet = 130
	tap("deposit")
	tap("deposit_100")
	tap("back")
	tap("bus")
	tap("bus_market")
	tap("quest_board")
	tap("inspector")
	tap("b")
	if ui.mode != "inquiry":
		push_error("No inspection scene")
		quit(1)
		return
	expect(ui.buttons.inspect_here.disabled,"Remote interaction")
	tap("find_1")
	for i in range(80): ui.arena.step(.04)
	ui.show_case_status(); tap("inspect_here")
	var before: Dictionary = ui.c.s.duplicate(true)
	ui.free()
	boot()
	tap("continue")
	expect(ui.mode == "inquiry" and ui.c.s == before and ui.choice == 1,"Lost case on cold load")
	tap("case_book")
	expect(ui.buttons.file_claim.disabled,"Premature case")
	tap("case_back")
	for i in [0,2]:
		tap("find_"+str(i))
		for j in range(80): ui.arena.step(.04)
		ui.show_case_status(); tap("inspect_here")
	tap("case_book")
	tap("file_claim")
	tap("theory_0")
	expect(ui.mode == "theory" and ui.c.s.slot == 0,"Wrong inference costs time")
	tap("theory_1")
	expect(ui.mode == "city" and ui.c.s.slot == 1 and ui.c.s.progress.inspector == 1 and ui.c.s.wallet == 30,"Case settlement")
	tap("quest_board")
	tap("inspector")
	tap("a")
	expect(ui.mode == "inquiry" and ui.c.s.casework.read.is_empty(),"Second kitchen missing")
	tap("case_exit")
	tap("title")
	tap("continue")
	expect(ui.mode == "city","Leaving case trapped player")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures == 0: print("PASS: Inspector proximity, casebook, cold save, inference retry, settlement, next kitchen, exit")
	quit(1 if failures else 0)
