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
	ui.save_path = "user://test-aisle.save"
	root.add_child(ui)

func tap(key: String) -> void:
	var button: Button = ui.buttons.get(key)
	if not is_instance_valid(button) or button.disabled:
		expect(false,"Unavailable: "+key)
		return
	button.pressed.emit()

func walk_to(id: int) -> void:
	tap("shelf_"+str(id))
	for i in 135: ui.arena.step(.04)
	ui.check_aisle()
	tap("browse")

func run() -> void:
	launch()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	tap("new")
	ui.c.s.wallet=150
	ui.c.deposit(100)
	ui.c.bus("market")
	ui.to_city()
	tap("quest_board")
	tap("coupon_wars")
	tap("b")
	if ui.mode!="aisles":
		push_error("Coupon route did not enter the shop")
		quit(1)
		return
	expect(ui.buttons.browse.disabled,"Reached a shelf remotely")
	walk_to(1)
	tap("pick_2")
	ui.free()
	launch()
	tap("continue")
	expect(ui.mode=="aisles" and ui.market.match_policy and ui.market.basket==[2],"Lost discount or basket")
	walk_to(3)
	expect(ui.buttons.checkout.disabled,"Incomplete basket charges at till")
	tap("keep_shopping")
	for i in [0,2]:
		walk_to(i)
		tap("pick_"+str(2*i))
	walk_to(3)
	var cost: int = ui.market.shelf_total()
	tap("checkout")
	expect(ui.c.available_cents()==5000-cost and ui.c.saved_cents()==10150,"Matching cap or charge")
	expect(ui.mode=="city" and ui.c.s.progress.coupon_wars==1 and ui.c.s.slot==1,"Wrong exit")
	expect(not ui.c.s.has("cart"),"Paid basket left open")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: aisle proximity, interrupted shop, match cap and till")
	quit(1 if failures else 0)
