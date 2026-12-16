extends SceneTree
const Rounds=preload("res://scripts/inspection_rounds.gd")
var ui: Node
var path:="user://test-reopening-only.save"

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

func dinner() -> void:
	tap("cook")
	for i in 2:
		while not ui.kitchen.finished: ui.kitchen.tick(34)
		ui.settlement()
		if i==0: tap("service_a")
	tap("contract")

func run() -> void:
	boot()
	var names: Array=[]
	for block in Rounds.FILES:
		for pick in 2:
			ui.new_run()
			var f: Dictionary=Rounds.FILES[block]
			ui.c.s.day=8
			ui.c.s.district=block
			ui.c.s.progress.inspector=f.gate-1
			ui.to_city()
			assert(not ui.buttons.has("followup"))
			ui.c.s.progress.inspector=f.gate
			ui.to_city()
			tap("followup")
			tap("trace_"+str((f.proof[0]+1)%3))
			tap("trace_"+str(f.proof[1]))
			assert(not ui.buttons.has("plan_0"))
			tap("trace_"+str(f.proof[0]))
			tap("park")
			resume()
			assert(ui.mode=="city" and ui.c.s.slot==0)
			tap("followup")
			assert(ui.buttons.has("unpin"))
			tap("trace_"+str(f.proof[1]))
			resume()
			tap("plan_"+str(pick))
			assert(ui.c.s.wallet==28 and ui.c.s.slot==1)
			dinner()
			tap("pause_line")
			tap("leave")
			assert(ui.c.s.repairs[block].service==0)
			dinner()
			tap("pause_line")
			resume()
			tap("return_line")
			var k: RefCounted=ui.kitchen
			assert(k.service_name not in names and k.contract.title==f.plans[pick][0])
			names.append(k.service_name)
			for frame in 1000:
				k.tick(.15)
				if k.finished: break
				for order in k.orders:
					var station: String=order.recipe.steps[order.step]
					if order.ready>k.clock or k.busy(station): continue
					k.active=order.id
					if k.needs_clean(): tap("Sanitize")
					tap(station)
					break
			assert(k.finished and k.served==k.total)
			ui.settlement()
			resume()
			assert(ui.c.s.slot==2 and ui.c.s.repairs[block].service==1 and not ui.buttons.has("followup"))
			var repeated:=Rounds.offer(ui.c.s)
			assert(Rounds.dish(repeated,0,0).name!=Rounds.dish(repeated,4,0).name)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS: 4 districts, 8 dinner crews, evidence retries, parking, cold reload and service rotation")
	quit()
