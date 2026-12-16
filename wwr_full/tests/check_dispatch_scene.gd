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
	ui.save_path = "user://test-dispatch.save"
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
	ui.c.s.wallet = 610
	tap("groceries")
	for i in [1,3,4]: tap("grocery_"+str(i))
	tap("checkout")
	ui.c.s.day = 7
	var wallet: int = ui.c.available_cents()
	tap("groceries")
	tap("receipts")
	expect("Last week: $" in ui.text.text and "trips: 1" in ui.text.text,"Receipt ledger missed previous week")
	tap("refill")
	expect(ui.market.basket == [1,3,4] and wallet == ui.c.available_cents(),"Reprice spent money or changed products")
	tap("back")
	tap("deposit")
	for i in range(5): tap("deposit_100")
	tap("back")
	tap("bus")
	tap("bus_river")
	tap("quest_board")
	tap("gig_night")
	tap("a")
	tap("drive_1")
	tap("drive_3")
	tap("trip_drop")
	var state: Dictionary = ui.c.s.duplicate(true)
	ui.free()
	launch()
	tap("continue")
	expect(ui.mode == "dispatch" and ui.c.s == state,"Cold reload lost first stop")
	tap("drive_4")
	tap("drive_5")
	tap("trip_drop")
	var pay: int = 12+ui.c.day_key(18)%8
	tap("trip_finish")
	expect(ui.c.s.wallet == state.wallet+pay and ui.c.s.slot == state.slot+1,"Late arrival lost fee or paid unearned tip")
	ui.finish_trip()
	expect(ui.c.s.wallet == state.wallet+pay,"Duplicate fare")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures == 0: print("PASS: weekly receipts, free same-basket repricing, cold route resume and one late settlement")
	quit(1 if failures else 0)
