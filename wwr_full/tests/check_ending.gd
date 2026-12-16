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
	ui.save_path = "user://test-ending.save"
	root.add_child(ui)

func tap(key: String) -> void:
	var button: Button = ui.buttons.get(key)
	if not is_instance_valid(button) or button.disabled:
		expect(false,"Unavailable: "+key)
		return
	button.pressed.emit()

func run() -> void:
	root.content_scale_size=Vector2i(450,800)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	launch()
	var seen:Dictionary={}
	for n in 3:
		ui.new_run()
		ui.c.s.day=78
		ui.c.s.wallet=1000
		ui.c.deposit(1000)
		if n==1: ui.c.s.community_score=4
		if n==2:
			for i in 6: ui.c.s.choices[str(i)]=1
		ui.to_city()
		for action in ["college","photo_0","pack_0","pack_1","seal_box","route_0","route_2","goodbye_"+str(n%2)]: tap(action)
		if ui.mode!="epilogue":
			push_error("No branch scene before credits")
			quit(1)
			return
		expect(ui.arena.backdrop.has_node("Octavia") and ui.arena.backdrop.has_node("Arrival"),"Missing arrival staging")
		for corner in [Vector3(-2.2,1.1,3.95),Vector3(1.35,1.45,3.2)]:
			var point:Vector2=ui.arena.camera.unproject_position(corner)
			expect(point.x>4 and point.x<446 and point.y>90 and point.y<430,"Arrival cropped "+str(point))
		seen[ui.stage_title.text]=true
		ui.free()
		launch()
		tap("continue")
		expect(ui.mode=="epilogue" and ui.stage_title.text==ui.c.s.ending,"Lost scene")
		tap("roll_credits")
		ui.free()
		launch()
		tap("continue")
		expect(ui.mode=="credits" and ui.work.text.contains("Fox Studios"),"Lost credits")
		tap("endless")
		tap("title")
		tap("continue")
		expect(ui.mode=="city" and ui.c.s.credits and not ui.c.s.has("curtain"),"Endless restart trapped in credits")
	expect(seen.size()==3,"Ending branches not distinct")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if failures==0: print("PASS: all three endings precede credits, reloads preserve both scenes and endless exit")
	quit(1 if failures else 0)
