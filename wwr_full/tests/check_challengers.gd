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
	ui.save_path = "user://test-challengers.save"
	root.add_child(ui)

func tap(key: String) -> void:
	var button: Button = ui.buttons.get(key)
	if not is_instance_valid(button) or button.disabled:
		expect(false,"Unavailable: "+key)
		return
	button.pressed.emit()

func run() -> void:
	launch()
	var seen:Dictionary={}
	for block in ["home","market","river","uptown"]:
		for seed_value in range(1,18):
			ui.c.new_game(seed_value)
			ui.c.s.district=block
			ui.to_city()
			tap("fight")
			var a:Node=ui.arena
			if not a.enemies[0].has("caller"):
				push_error("No street challenger identity")
				quit(1)
				return
			var starter:String=a.enemies[0].caller
			var role:int=a.enemies[0].role
			var hp:int=a.enemies[0].hp
			expect(starter!="" and a.message.contains(starter),"Street cue missing")
			seen[starter]=true
			a.ended=true
			a.won=false
			ui.settlement()
			expect(ui.c.s.wallet==28 and ui.c.s.slot==0,"Fight touched household")
			ui.c.s.plus=1
			tap("fight")
			expect(a.enemies[0].caller==starter and a.enemies[0].role==role and a.enemies[0].hp==hp+10,"Reroll or missing NG+ scaling")
			a.start_world(block,true,2,0,[],false,"",{"boss":"rival"})
			expect(a.enemies[0].caller=="" and a.enemies[0].boss,"Street regular displaced story boss")
	expect(seen.size()==12,"Not all neighborhood identities active")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: twelve daily street challengers, stable rerolls, NG+ scaling and clean story encounters")
	quit(1 if failures else 0)
