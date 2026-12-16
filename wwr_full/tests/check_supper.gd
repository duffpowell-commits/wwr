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
	ui.save_path = "user://test-supper.save"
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
	ui.c.s.wallet=900
	for i in 8:
		ui.c.s.day=[0,12,30,54,78,79,80,81][i]
		ui.c.s.slot=0
		ui.to_city()
		tap("groceries")
		for id in [4+i%2,2+(i/2)%2,(i/4)%2]: tap("grocery_"+str(id))
		expect(ui.work.text.contains("Dinner"),"No dinner preview")
		tap("checkout")
		expect(not ui.buttons.has("supper"),"Dinner on shift")
		tap("rest")
		if not ui.buttons.has("supper"):
			push_error("Nothing to cook at home")
			quit(1)
			return
		var cash:int=ui.c.available_cents()
		tap("supper")
		tap("later")
		expect(ui.c.s.slot==2,"Backing out costs time")
		tap("supper")
		tap("use_2")
		expect(ui.c.s.supper.step==0,"Cold garnish cooked first")
		tap("use_0")
		var snapshot:Dictionary=ui.c.s.duplicate(true)
		ui.free()
		launch()
		tap("continue")
		expect(ui.mode=="supper" and ui.c.s==snapshot,"Lost saved family meal")
		tap("use_1")
		tap("use_2")
		tap("answer_"+str(i%2))
		expect(ui.c.s.slot==3 and not ui.buttons.has("supper") and ui.c.available_cents()==cash and ui.c.s.fund==0,"Slot, reuse or cash issue")
		expect(ui.c.s.get("recipes",{}).size()==i+1,"Missing dinner")
	tap("deposit")
	tap("cookbook")
	expect(ui.buttons.size()>=9,"Recipe book not filled")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: eight distinct baskets, market previews, saved cooking, eight dinner memories, no extra spend")
	quit(1 if failures else 0)
