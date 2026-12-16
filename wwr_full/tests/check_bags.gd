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
	ui.save_path = "user://test-bags.save"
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
	ui.new_run()
	tap("gig")
	if ui.mode!="walk" or not ui.c.s.has("bags"):
		push_error("Delivery still skips pickup and handoff")
		quit(1)
		return
	tap("back")
	expect(ui.c.s.slot==0 and ui.c.s.wallet==28 and not ui.c.s.has("bags"),"Cancel cost money or time")
	ui.c.s.wallet=1028
	ui.c.deposit(1000)
	for block in ["home","market","river","uptown"]:
		ui.c.bus(block)
		for idx in 2:
			ui.c.s.slot=idx
			ui.to_city()
			var cash:int=ui.c.s.wallet
			tap("gig")
			var job:Dictionary=ui.c.s.bags
			var tip:int=6+ui.c.day_key(2)%11
			expect(job.dest.size()==2 and job.dest[0]!=job.dest[1],"Two distinct customers required")
			visit(job.dest[0])
			expect(not job.packed,"Wrong door packed food")
			visit(job.pickup)
			visit(job.dest[idx])
			tap("bag_"+str(1-idx))
			expect(job.delivered==[],"Wrong order delivered")
			tap("bag_"+str(idx))
			expect(job.delivered==[idx] and ui.c.s.wallet==cash,"Partial delivery paid early")
			var snapshot:Dictionary=ui.c.s.duplicate(true)
			ui.free()
			launch()
			tap("continue")
			expect(ui.mode=="walk" and snapshot==ui.c.s,"Delivery did not resume")
			visit(job.dest[idx])
			expect(ui.mode=="walk","Duplicate delivery")
			visit(job.dest[1-idx])
			tap("bag_"+str(1-idx))
			expect(ui.mode=="city" and ui.c.s.slot==idx+1 and not ui.c.s.has("bags"),"Bad final handoff or slot")
			expect(ui.c.s.wallet==cash+tip,"Wrong tip")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: four local kitchens, choice of route, wrong customer, eight cold resumes, one tip per run")
	quit(1 if failures else 0)
