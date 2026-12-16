extends SceneTree
const N=preload("res://scripts/neighborhood.gd")
const K=preload("res://scripts/kitchen.gd")
var ui: Node
var path:="user://local-booking-test.save"

func _initialize() -> void:
	call_deferred("run")

func launch() -> void:
	ui=load("res://scenes/main.tscn").instantiate()
	ui.autoplay=true
	ui.save_path=path
	root.add_child(ui)

func tap(id: String) -> void:
	assert(ui.buttons.has(id) and not ui.buttons[id].disabled,id)
	ui.buttons[id].pressed.emit()

func reload_ui() -> void:
	ui.free()
	launch()
	tap("continue")

func serve() -> void:
	var k: RefCounted=ui.kitchen
	for tick in 1200:
		if ui.mode=="slip":
			var saved: Dictionary=k.local.slip.duplicate()
			reload_ui()
			k=ui.kitchen
			assert(ui.mode=="slip" and k.local.slip==saved)
			if k.local.checks==1:
				tap("slip_"+str((saved.issue+1)%3))
				assert(ui.mode=="slip" and k.local.slip.retry)
			tap("slip_"+str(saved.issue))
		if k.finished: break
		k.tick(.12)
		ui.update_live()
		for i in k.orders.size():
			var t: Dictionary=k.orders[i]
			var step: String=t.recipe.steps[t.step]
			if t.ready>k.clock or k.busy(step): continue
			if step=="Plate" and k.local.get("block","")=="river" and t.id!=k.local.queue.front(): continue
			tap("ticket"+str(i))
			if k.needs_clean(): tap("Sanitize")
			tap(step)
			break
	assert(k.finished and k.served==k.total,"%s %d/%d" % [k.service_name,k.served,k.total])
	ui.settlement()

func run() -> void:
	launch()
	ui.new_run()
	var s: Dictionary=ui.c.s
	var names: Array=[]
	for block in N.BOOKINGS:
		for chapter in 3:
			s=ui.c.s
			s.district=block
			s.day=8+chapter
			s.slot=1
			var cash: int=s.wallet
			ui.to_city()
			tap("cook")
			serve()
			tap("local")
			tap("accept")
			assert(ui.kitchen.service_name not in names)
			names.append(ui.kitchen.service_name)
			tap("Prep")
			tap("pause_line")
			reload_ui()
			tap("return_line")
			assert(ui.kitchen.local.chapter==chapter and ui.kitchen.orders[0].step==1)
			serve()
			assert(ui.line.booking.score>=N.target(ui.line.booking),block)
			tap("service_a" if block=="market" else "service_b")
			assert(ui.kitchen.aid==block and ui.c.s.wallet==cash)
			serve()
			reload_ui()
			assert(ui.c.s.bookings[block].visits==chapter+1 and ui.c.s.wallet==cash+86)
	var k:=K.new()
	s=ui.c.s
	s.district="market"
	s.progress.inspector=3
	for pick in 2:
		s.choices["inspector:2"]=pick
		s.choices["inspector:1"]=1-pick
		var j:=N.booking(s)
		N.setup(k,22,j)
		assert(j.bonus==("counter" if pick==0 else "witness"))
		assert(k.shared_board==(pick==0))
		var slip:=N.slip(j,22,0)
		assert(("Number clear" if pick==0 else "Staff saw") in slip.text or ("Duplicate" if pick==0 else "dispute") in slip.text)
		k.weekday(1,8,6)
		N.dinner(j,k)
		assert(k.aid=="")
	s.district="home"
	var home:=N.booking(s)
	N.setup(k,1,home)
	k.tick(33)
	assert(home.score==0 and home.pairs.is_empty())
	home.score=3
	k.weekday(1,8,6)
	N.dinner(home,k)
	assert(not k.shared_board)
	k.weekday(1,8,4)
	k.aid="river"
	k.use("Prep")
	k.use(k.orders[0].recipe.steps[1])
	k.tick(14)
	assert(k.orders[0].id==0)
	k.tick(19)
	assert(k.orders[0].id!=0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS: 12 local lunches, four dinner assists, saved slips, orders and payroll, Inspector paths")
	quit()
