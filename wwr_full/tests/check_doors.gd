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
	ui.save_path = "user://test-doors.save"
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
	ui.c.s.wallet = 1010
	ui.c.deposit(1000)
	var reached := {}
	for block in ["home","market","river","uptown"]:
		tap("bus")
		tap("bus_"+block)
		for i in range(4):
			tap("walk")
			if not ui.buttons.has("door_0"):
				expect(false,"No working district entrances")
				quit(1)
				return
			expect(ui.buttons.enter.disabled,"Remote entry")
			tap("door_"+str(i))
			for j in range(150): ui.arena.step(.04)
			ui.nearby_door()
			tap("enter")
			if i==3:
				expect(ui.mode=="bus","Stop didn't open the bus")
				tap("bus_"+block)
				continue
			expect(ui.mode=="venue","No venue actions")
			for q in ui.c.quests:
				if ui.buttons.has("place_"+q.id):
					expect(q.district==block and not reached.has(q.id),"Wrong district or duplicate story")
					reached[q.id]=true
			if block=="market" and i==0:
				tap("place_coupon_wars")
				expect(ui.mode=="story","Failed to open linked story")
				tap("back")
			tap("back")
	expect(reached.size()==14 and ui.c.s.wallet==10 and ui.c.s.slot==0,"Missing venue or travel cost")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: 16 physical entrances, 14 linked stories, bus and no travel cost")
	quit(1 if failures else 0)
