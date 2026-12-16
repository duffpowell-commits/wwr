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
	ui.save_path = "user://test-polaroids.save"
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
	ui.c.s.wallet=5000
	var previous:=0
	for i in 5:
		ui.c.s.day=[0,12,30,54,78][i]
		var sum: int=ui.c.FUND[i]
		ui.c.deposit(sum-previous)
		previous=sum
		ui.to_city()
		tap("deposit")
		if not ui.buttons.has("fridge"):
			push_error("No family photographs")
			quit(1)
			return
		tap("fridge")
		tap("picture_"+str(i))
		expect(ui.arena.backdrop.has_node("Octavia") and ui.c.s.photo_ages[i]==i,"Missing age portrait")
		tap("caption_"+str(i%2))
		expect(not ui.buttons.has("caption_0"),"Archive can be rewritten")
		tap("pictures")
		tap("back")
		tap("back")
	ui.free()
	launch()
	tap("continue")
	expect(ui.c.s.inscriptions.size()==5 and ui.c.s.slot==0 and ui.c.s.wallet==0 and ui.c.s.fund==5000,"Duplicate cost or lost memory")
	tap("college")
	tap("photo_0")
	tap("pack_0")
	tap("pack_1")
	tap("seal_box")
	tap("route_0")
	tap("route_2")
	expect(ui.text.text.contains(ui.c.s.inscriptions[0]) and ui.arena.backdrop.has_node("Octavia"),"Dorm lost the old snapshot")
	tap("goodbye_0")
	tap("roll_credits")
	tap("plus")
	expect(not ui.c.s.has("inscriptions") and not ui.c.s.has("photo_ages"),"Old photos entered NG+")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: five staged family photos, ages, unique inscriptions, cold Continue and dorm callback")
	quit(1 if failures else 0)
