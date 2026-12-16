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
	ui.save_path = "user://test-outings.save"
	root.add_child(ui)

func tap(key: String) -> void:
	var button: Button = ui.buttons.get(key)
	if not is_instance_valid(button) or button.disabled:
		expect(false,"Unavailable: "+key)
		return
	button.pressed.emit()

func visit(at: int) -> void:
	tap("door_"+str(at))
	for i in 150: ui.arena.step(.04)
	ui.nearby_door()
	tap("enter")

func run() -> void:
	launch()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	tap("new")
	if not ui.buttons.has("outing"):
		push_error("No age-specific outings")
		quit(1)
		return
	var d = load("res://scripts/outings.gd")
	ui.c.s.wallet=1000
	ui.c.deposit(1000)
	for i in 5:
		for block in d.TRAILS:
			ui.c.s.day=[0,12,30,54,78][i]
			ui.c.s.slot=0
			ui.c.bus(block)
			ui.to_city()
			tap("outing")
			var trail: Array = d.TRAILS[block][i]
			visit((trail[0]+1)%4)
			expect(ui.c.s.outing.step==0,"Wrong door counted")
			visit(trail[0])
			expect(ui.c.s.outing.step==1,"No second clue")
			if i==0 and block=="home":
				ui.free()
				launch()
				tap("continue")
				expect(ui.mode=="walk" and ui.c.s.outing.step==1,"Outing did not survive a reload")
			visit(trail[2])
			expect(ui.mode=="city" and ui.c.s.slot==1 and not ui.c.s.has("outing"),"Timing or exit")
			ui.c.s.slot=2
			ui.to_city()
			expect(not ui.buttons.has("outing"),"Duplicate outing")
	expect(ui.c.s.relation==20 and ui.c.s.album.size()==20,"Missing scrapbook entries")
	tap("deposit")
	tap("album")
	expect(ui.buttons.size()>=21,"Missing saved memories")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: 20 two-stop outings, wrong doors, cold return, one-slot cost, album and replay guard")
	quit(1 if failures else 0)
