extends SceneTree

var ui: Node
var errors := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, why: String) -> void:
	if not ok:
		errors += 1
		push_error(why)

func tap(id: String) -> void:
	ui.buttons[id].pressed.emit()

func run() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = Vector2i(450,800)
	ui = load("res://scenes/main.tscn").instantiate()
	ui.save_path = "user://wrr-touch-guard.save"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	root.add_child(ui)
	tap("new")
	for frame in 4: await process_frame
	check(ui.buttons.cook.disabled and ui.work.text.contains("Morning") and ui.work.text.contains("Work shift"),"No shift unlock cue")
	check(ui.buttons.family.text.contains("1 slot"),"Family time hides its cost")
	for name in ["cook","family"]:
		var button:Button=ui.buttons[name]
		check(button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+20<=button.size.x and button.get_global_rect().end.y<790,"First day action clipped")
	tap("bus")
	tap("bus_home")
	check(ui.c.s.slot==0 and ui.c.s.wallet==28,"Browsing changed morning")
	tap("family")
	check(ui.c.s.slot==1 and ui.c.s.wallet==28 and not ui.buttons.cook.disabled and ui.work.text.contains("pay") and ui.buttons.family.text.contains("Skip shift"),"Lost shift or no warning")
	tap("title")
	tap("new")
	check(ui.mode=="replace_save","New game overwrote the family's progress")
	if errors>0:
		quit(1)
		return
	tap("cancel")
	tap("continue")
	check(ui.c.s.slot==1,"Continue after cancel")
	tap("walk")
	for i in 4: await process_frame
	var b: Button = ui.buttons.door_0
	check(b.get_theme_font("font").get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+20 <= b.size.x,"Door name clipped")
	tap("back")
	tap("fight")
	for i in 4: await process_frame
	var a = ui.arena
	var feet: Vector2 = a.camera.unproject_position(a.actor.global_position)
	check(feet.y > 100.0 and feet.y+48 < ui.footer.global_position.y,"Fighter behind panel: "+str(feet))
	a.ended = true
	ui._process(.3)
	for i in 3: await process_frame
	check(ui.buttons.has("finish_activity") and not ui.buttons.has("leave"),"Lost result behind leave button")
	var end_button: Button = ui.buttons.finish_activity
	check(end_button.get_global_rect().end.y <= 790,"Result requires scrolling")
	tap("finish_activity")
	check(ui.mode=="city","Failed to exit")
	tap("cook")
	ui.kitchen.served=ui.kitchen.total
	ui.kitchen.finished=true
	ui._process(.4)
	check(ui.buttons.has("finish_activity") and not ui.buttons.has("leave"),"Shift abandoned on completion")
	tap("finish_activity")
	check(ui.c.s.wallet==114 and ui.c.s.slot==2,"Payroll lost")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if not errors: print("PASS: 450x800 phone save protection, door names, fighter framing and result buttons")
	quit(1 if errors else 0)
