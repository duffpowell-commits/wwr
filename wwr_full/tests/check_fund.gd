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
	ui.save_path = "user://test-fund.save"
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
	ui.c.s.wallet = 5000
	ui.c.deposit(2500)
	ui.to_city()
	if not ui.buttons.has("late_card"):
		expect(false,"Missing late card")
		quit(1)
		return
	expect(not ui.buttons.has("plan_college"),"Planning unlocked before photo")
	tap("late_card")
	tap("bout_1")
	expect(ui.arena.objective.kind=="guard" and ui.arena.remaining()==4,"Wrong defensive card")
	var z: float = ui.arena.actor.position.z
	ui.arena.move = Vector2.UP
	ui.arena.strike("dodge")
	ui.arena.step(.2)
	expect(z-ui.arena.actor.position.z>2,"Rush is cosmetic")
	ui.arena.hp=0
	ui.arena.step(.1)
	expect(ui.arena.ended,"Second wind arrived early")
	ui.settlement()
	expect(ui.c.s.fund==2500 and ui.c.s.slot==0,"Lost money or time")
	ui.c.deposit(2500)
	ui.to_city()
	tap("late_card")
	tap("bout_0")
	ui.arena.hp=0
	ui.arena.step(.01)
	expect(not ui.arena.ended and ui.arena.hp>0,"No second wind")
	ui.arena.hp=0
	ui.arena.step(.01)
	expect(ui.arena.ended and not ui.arena.won,"Unlimited recoveries")
	ui.settlement()
	tap("plan_college")
	tap("plan_meals")
	tap("plan_books")
	expect(ui.buttons.sign.disabled,"Ambiguous plan accepted")
	tap("plan_bus")
	expect(ui.buttons.plan_housing.disabled,"Could overcommit savings")
	tap("sign")
	expect(ui.c.s.fund==5000 and ui.c.s.slot==1 and not ui.buttons.has("plan_college"),"Planning spent money or replayed")
	ui.free()
	launch()
	tap("continue")
	expect(ui.c.s.future==["meals","books","bus"],"Lost plan")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures == 0: print("PASS: late fight cards, Rush, one recovery, plan cap and cold resume")
	quit(1 if failures else 0)
