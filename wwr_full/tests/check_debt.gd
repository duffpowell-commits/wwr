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
	ui.save_path = "user://test-debt.save"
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
	ui.c.s.wallet = 620
	ui.c.s.wallet_change = 64
	ui.c.deposit(500)
	ui.c.bus("river")
	ui.to_city()
	for key in ["quest_board","debt","b"]: tap(key)
	expect(ui.mode == "ledger","Missing payment breakdown")
	if failures:
		quit(1)
		return
	tap("reserve")
	expect(ui.c.s.wallet == 120 and ui.c.s.debt == 140,"Preview debited household")
	tap("pay")
	expect(ui.c.s.wallet == 90 and ui.c.s.debt == 110 and ui.c.s.slot == 1,"Incorrect initial reserve payment")
	ui.free()
	launch()
	tap("continue")
	expect(ui.c.s.debt_book.size()==1 and ui.c.s.wallet_change == 64,"Lost receipt or change")
	var loan: Dictionary = ui.c.quests.filter(func(q):return q.id == "debt")[0]
	for i in [1,2]:
		expect(not ui.c.quest_available(loan),"Collector arrived early")
		ui.c.s.day += 3
		var before: int = ui.c.available_cents()
		ui.c.fight_result(false,0)
		expect(not ui.c.resolve_quest(loan,1,"fight",false),"Failure advanced story")
		expect(ui.c.resolve_quest(loan,1,"fight",true),"Collector never arrived")
		expect(ui.c.available_cents()==before and ui.c.s.debt==110 and ui.c.s.slot==1,"Brawl changed household balance or time")
	for key in ["quest_board","debt","a"]: tap(key)
	expect(ui.buttons.reserve.disabled,"Reserve would leave less than rent")
	tap("installment")
	tap("pay")
	expect(not ui.c.quest_done("debt") and ui.c.s.debt == 80 and ui.c.s.wallet == 60,"Partial cleared debt")
	ui.c.s.wallet = 0
	for key in ["quest_board","debt","b"]: tap(key)
	expect(ui.buttons.pay.disabled,"Empty wallet paid debt")
	tap("later")
	ui.c.s.wallet = 180
	for key in ["quest_board","debt","b","balance","pay"]: tap(key)
	expect(ui.c.quest_done("debt") and ui.c.s.debt==0 and ui.c.s.wallet==100 and ui.c.s.debt_book.size()==3,"Final receipt")
	expect(ui.c.s.fund==500 and ui.c.s.wallet_change==64,"Payment took college money or cents")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: collector calendar, loan payment choices, reserve, persistence, fight isolation, settlement")
	quit(1 if failures else 0)
