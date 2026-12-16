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
	ui.save_path = "user://test-journal.save"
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
	tap("quest_board")
	if not ui.buttons.has("journal"):
		push_error("No city journal")
		quit(1)
		return
	tap("journal")
	for q in ui.c.quests: expect(ui.buttons.has("log_"+q.id),"Missing page")
	tap("log_rival")
	expect(ui.work.text.contains("1,000") and ui.buttons.follow.disabled,"Travel lock not explained")
	tap("list")
	tap("log_league")
	tap("follow")
	expect(ui.mode=="story" and ui.quest.id=="league","Local lead not followed")
	ui.c.s.wallet=1000
	ui.c.deposit(1000)
	ui.c.s.progress.rival=2
	ui.to_city()
	for key in ["quest_board","journal","log_rival"]: tap(key)
	expect(ui.buttons.follow.disabled and ui.work.text.contains("Grandma"),"Missing recipe lock")
	tap("list")
	tap("log_grandmas_recipe")
	tap("follow")
	expect(ui.c.s.district=="river" and ui.mode=="story" and ui.c.s.slot==0,"Boarding consumed a slot")
	ui.c.s.progress.debt=1
	ui.c.s.monthly.debt=0
	ui.to_city()
	for key in ["quest_board","journal","log_debt"]: tap(key)
	expect(ui.work.text.contains("day 4") and ui.buttons.follow.disabled,"Wrong collector schedule")
	ui.c.s.progress.league=4
	ui.c.s.choices["league:3"]=0
	tap("list")
	tap("log_league")
	expect(ui.buttons.follow.disabled and ui.text.text.contains("sticker"),"No ending memory")
	ui.c.s.day=78
	ui.to_city()
	expect(ui.rows.get_child(0)==ui.buttons.college,"College call to action buried")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: fourteen journal pages, bus, story gates, free route, outcome replay and college priority")
	quit(1 if failures else 0)
