extends SceneTree
const Meal=preload("res://scripts/staff_meal.gd")
var ui: Node
var path:="user://staff-supper-test.save"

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
	tap("pause_line")
	var before: Dictionary=ui.c.s.duplicate(true)
	ui.free()
	boot()
	tap("continue")
	assert(ui.c.s==before)
	tap("return_line")

func cook(use_side:=false) -> void:
	var k: RefCounted=ui.kitchen
	var spent:=false
	for n in 1400:
		k.tick(.15)
		ui.update_live()
		if k.finished: break
		for i in k.orders.size():
			var t: Dictionary=k.orders[i]
			var step: String=t.recipe.steps[t.step]
			if t.ready>k.clock or k.busy(step): continue
			tap("ticket"+str(i))
			if k.needs_clean(): tap("Sanitize")
			if use_side and t.id==0 and ui.line.has("regular"):
				assert(ui.buttons.side.disabled)
			if use_side and not spent and not ui.buttons.side.disabled:
				var count: int=ui.line.batch.pans
				tap("side")
				assert(count-1==ui.line.batch.pans and t.recipe.steps[t.step]=="Plate" and ui.buttons.side.disabled)
				Meal.serve(ui.line,k)
				assert(count-1==ui.line.batch.pans)
				spent=true
			else: tap(step)
			break
	assert(spent==use_side and k.finished and k.served==k.total)
	ui.settlement()

func run() -> void:
	for menu in 2:
		var b:=Meal.start(menu)
		Meal.plate(b,"Fryer")
		Meal.plate(b,"Cold")
		assert(b.pans==menu)
		for j in 12:
			Meal.plate(b,"Fryer")
			Meal.plate(b,"Cold" if menu==1 else "Fryer")
		assert(b.pans==3)
	boot()
	for i in 10:
		ui.new_run()
		ui.c.s.day=[6,13,31,55,79][int(i/2.0)]
		ui.c.s.slot=1
		ui.to_city()
		tap("cook")
		cook()
		tap("service_b" if i%2 else "service_a")
		cook()
		assert(ui.line.batch.pans>=2)
		tap("service_a")
		resume()
		cook(true)
		assert(ui.c.s.wallet==114 and ui.c.s.boxed==i%2)
		if i==0:
			var saved: Dictionary=ui.c.s.duplicate(true)
			tap("rest")
			tap("rest")
			assert(not ui.c.s.has("boxed") and not ui.c.s.has("favorite"))
			ui.c.s=saved
			ui.to_city()
		tap("family")
		assert(ui.c.s.favorite==i and ui.c.s.slot==3 and Meal.MENU[i][2] in ui.c.s.note)
		tap("rest")
		tap("rest")
		tap("cook")
		resume()
		assert(ui.kitchen.recipe_for(2).name==Meal.MENU[i][0])
		tap("pause_line")
		tap("leave")
		assert(ui.c.s.favorite==i)
		tap("cook")
		cook()
		assert(ui.line.favorite_served)
		for turn in 2:
			tap("service_b")
			cook()
		assert(not ui.c.s.has("favorite"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS: hot and cold pairings, saved sides, regular protection, expiry, 10 family breakfasts, abandonment, wages")
	quit()
