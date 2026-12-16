extends SceneTree
const Radio=preload("res://scripts/kitchen_radio.gd")
const Partners=preload("res://scripts/partners.gd")
var ui: Node
var path:="user://test-household-recordings.save"

func _initialize() -> void:
	call_deferred("run")

func boot() -> void:
	ui=load("res://scenes/main.tscn").instantiate()
	ui.save_path=path
	ui.autoplay=true
	root.add_child(ui)

func tap(id: String) -> void:
	assert(ui.buttons.has(id) and not ui.buttons[id].disabled,id)
	ui.buttons[id].pressed.emit()

func resume() -> void:
	var before: Dictionary=ui.c.s.duplicate(true)
	ui.free()
	boot()
	tap("continue")
	assert(ui.c.s==before)

func run() -> void:
	boot()
	ui.new_run()
	for i in 5:
		var s: Dictionary=ui.c.s
		s.day=[2,12,30,54,78][i]
		s.slot=2
		ui.to_city()
		tap("partners")
		tap("job_"+str((i+1)%3))
		resume()
		tap("job_"+str((i+2)%3))
		tap("reverse")
		tap("job_"+str((i+2)%3))
		tap("agree")
		s=ui.c.s
		assert(Partners.role(s)==i%3 and s.slot==3 and not Partners.ready(s))
		if i==0:
			tap("groceries")
			for n in [0,2,4]: tap("grocery_"+str(n))
			assert(ui.market.shelf_total()-ui.market.total()==150)
			ui.to_city()
		tap("radio")
		tap("clip_1")
		resume()
		tap("clip_2")
		tap("rewind")
		tap("clip_0")
		tap("air_"+str(i%2))
		s=ui.c.s
		assert(s.slot==0 and s.relation==i+1 and not Radio.available(ui.c))
		tap("rest")
		tap("cook")
		tap("pause_line")
		tap("leave")
		assert(not s.shows[i].played)
		tap("cook")
		var k: RefCounted=ui.kitchen
		var steps: Array=k.orders[0].recipe.steps
		assert(" > ".join(steps.slice(1,3))==Radio.route(s.shows[i]))
		for station in steps:
			k.tick(2)
			tap(station)
		assert(ui.line.radio.served and not s.shows[i].played)
		if i%3==1: assert(k.orders[0].step==1)
		for n in ui.line.rounds:
			while not k.finished: k.tick(35)
			ui.settlement()
			if ui.mode=="briefing": tap("service_a")
		assert(s.shows[i].played and s.slot==2)
	ui.c.s.wallet=1200
	ui.c.deposit(1000)
	ui.to_city()
	for key in ["college","photo_0","pack_0","pack_1","seal_box","route_0","route_2","postcard"]: tap(key)
	assert("Hall special" in ui.text.text and "breakfast" in ui.work.text)
	tap("goodbye_1")
	tap("roll_credits")
	tap("plus")
	assert(not ui.c.s.has("shows") and Partners.role(ui.c.s)==-1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS: five ages, clips to actual breakfast, three jobs, grocery discount, cold saves, dorm and NG+")
	quit()
