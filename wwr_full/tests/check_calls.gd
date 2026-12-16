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
	ui.save_path = "user://test-day-calls.save"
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
	ui.c.s.day=1
	ui.to_city()
	if not ui.buttons.has("call"):
		push_error("No day calls")
		quit(1)
		return
	var ids: Array=[]
	for i in 12:
		tap("call")
		var idx: int=ui.calls.today(ui.c)
		expect(idx>=0 and idx not in ids,"Call repeated before the deck was out")
		ids.append(idx)
		tap("reply_"+str(i%2))
		expect(ui.mode=="city" and not ui.buttons.has("call") and ui.c.s.slot==1,"One reply per day")
		for k in 3: tap("rest")
		if i==0:
			ui.free()
			launch()
			tap("continue")
			expect(ui.c.s.get("voicemail",{}).id==idx,"Lost message")
		tap("callback")
		expect(ui.text.text==ui.calls.DECK[idx][4+i%2],"Wrong branch")
		tap("archive")
		expect(ui.c.s.slot==0 and not ui.buttons.has("callback"),"Reading consumed an activity")
	expect(ui.c.s.relation==12 and ui.c.s.fund==0 and ui.c.s.wallet==0,"Errand touched pay")
	expect(ui.c.s.get("messages",[]).size()==12,"Archive incomplete")
	ui.c.s.slot=1
	ui.to_city()
	expect(not ui.buttons.has("call"),"Call stole a shift")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: twelve shuffled day scenes, branch-specific callbacks, cold Continue, archive and one-slot cost")
	quit(1 if failures else 0)
