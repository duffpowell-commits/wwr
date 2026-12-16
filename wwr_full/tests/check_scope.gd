extends SceneTree
const Campaign=preload("res://scripts/campaign.gd")
const Table=preload("res://scripts/family_table.gd")
const PLACES := [[2,0,3,1],[2,0,3,1],[2,3,1,0],[0,2,1,3],[1,0,3,2]]
var ui: Node
var path:="user://scope-table-test.save"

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
	var expected: Dictionary=ui.c.s.duplicate(true)
	ui.free()
	boot()
	tap("continue")
	assert(ui.c.s==expected)

func run() -> void:
	var c:=Campaign.new()
	for row in [[0,0],[3,0],[4,6],[5,6],[6,10],[7,10],[8,14]]:
		c.new_game(18)
		c.rest()
		assert(not c.cook_result(9,8))
		assert(c.cook_result(row[0],8))
		assert(c.s.wallet==100+row[1] and not c.cook_result(8,8))
	c.new_game(19)
	for block in ["market","river","uptown"]:
		var intro: Array=Campaign.INTRODUCTIONS[block]
		var arc: Dictionary=c.quests.filter(func(q): return q.id==intro[0])[0]
		assert(not c.bus(block))
		c.s.progress[arc.id]=intro[1]-1
		c.s.slot=0
		var kind: String=c.quest_stage(arc).objective
		assert(not c.resolve_quest(arc,1,kind,false) and not c.bus(block))
		assert(c.resolve_quest(arc,1,kind,true) and c.bus(block))
		assert(c.s.fund==0 and c.s.photos.is_empty())
	assert(not c.can_finish())
	boot()
	for pick in 2:
		ui.new_run()
		ui.c.s.wallet=5000
		assert(ui.c.deposit(5000))
		for i in 5:
			ui.c.s.slot=0
			ui.to_city()
			tap("table")
			tap("guest_0")
			tap("undo")
			for who in PLACES[i]:
				tap("guest_"+str(who))
			resume()
			if pick: tap("swap")
			tap("take")
			assert(ui.c.s.tables.size()==i+1 and ui.c.s.slot==1)
			tap("cook")
			tap("pause_line")
			tap("leave")
			assert(not ui.c.s.tables[i].served)
			tap("cook")
			ui.kitchen.tick(6)
			tap("pause_line")
			resume()
			tap("return_line")
			var k: RefCounted=ui.kitchen
			assert(k.orders[1].recipe.name==Table.TABLES[i].plates[pick])
			tap("ticket1")
			for step in k.orders[1].recipe.steps:
				k.tick(2)
				if k.needs_clean(): tap("Sanitize")
				tap(step)
			assert(k.family.served and not ui.c.s.tables[i].served)
			while not k.finished: k.tick(40)
			ui.settlement()
			assert(ui.c.s.tables[i].served)
		assert(Table.pending(ui.c.s)==-1 and ui.c.s.fund==5000)
		tap("deposit")
		tap("fridge")
		tap("picture_4")
		assert(Table.TABLES[4].plates[pick] in ui.text.text)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS: grade boundaries, three story introductions, 10 meal outcomes, interrupted tickets and fridge")
	quit()
