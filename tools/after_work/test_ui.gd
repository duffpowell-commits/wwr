extends SceneTree
## Graphical integration smoke: actual native touch events and single-window captures.
var fails := 0
var preview: Control
var out := ""
func check(label: String, good: bool) -> void:
	print(("PASS " if good else "FAIL ") + label)
	if not good: fails += 1
func _initialize() -> void:
	call_deferred("run")
func frames(n: int) -> void:
	for i in n: await process_frame
func touch(id: String) -> void:
	var b: Button = preview.controls[id]
	var p := root.get_final_transform() * b.get_global_rect().get_center()
	for pressed in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = p
		e.pressed = pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await frames(2)
func snap(name: String) -> void:
	if out.is_empty(): return
	await RenderingServer.frame_post_draw
	var handle = DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
	var rc = OS.execute("import", PackedStringArray(["-window", str(handle), out.path_join(name + ".png")]))
	check("capture " + name, rc == 0)
func run() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else ""
	var p: PackedScene = load("res://tools/after_work/preview.tscn")
	preview = p.instantiate()
	preview.storage_path = "user://after_work_preview_test.json"
	preview.loop.reset(preview.storage_path)
	root.add_child(preview)
	await frames(8)
	var buttons: Array = preview.controls.values()
	var fit := true
	for i in buttons.size():
		fit = fit and buttons[i].size.y >= 44
		for j in range(i + 1, buttons.size()):
			fit = fit and not buttons[i].get_rect().intersects(buttons[j].get_rect())
	check("all touch targets >= 44 rendered px and nonoverlapping", fit)
	await snap("01-arrival")
	await touch("bill")
	check("touch bill deducts 70", preview.loop.state.cash == 10)
	await touch("social")
	check("disabled touch cannot spend more than cash", preview.loop.state.cash == 10 and not preview.loop.state.choices.has("social"))
	await touch("eat")
	await touch("rest")
	check("touch eats and rests", preview.loop.state.choices == ["bill", "eat", "rest"])
	await touch("chores")
	check("disabled time-limited touch does nothing", preview.loop.state.minutes == 30)
	await snap("02-bill-first-evening")
	await touch("finish")
	check("touch ends and shows next morning", preview.loop.state.finished)
	await snap("03-bill-first-morning")
	await touch("reset")
	check("replay returns to opening", preview.loop.state.cash == 80 and not preview.loop.state.finished)
	await touch("social")
	await snap("07-neighbor-coffee")
	await touch("chores")
	await touch("eat")
	await touch("finish")
	await snap("04-social-morning")
	check("social outcome clears laundry and improves relationship", preview.loop.state.relationship == 65 and not preview.loop.state.obligations.has("laundry"))
	await touch("reset")
	await touch("rest")
	await touch("eat")
	await touch("finish")
	await snap("05-rest-morning")
	check("rest outcome retains both obligations", preview.loop.state.obligations.size() == 2 and preview.loop.state.energy > 85)
	await touch("reset")
	var started := Time.get_ticks_usec()
	await frames(60)
	var ms := (Time.get_ticks_usec() - started) / 60000.0
	print("PERF 60 frames mean ms=", ms, " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " objects=", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	check("performance sample completed", ms > 0 and ms < 1000)
	# Exact phone-size window capture (integer scaling retained from root project).
	root.size = Vector2i(844, 390)
	DisplayServer.window_set_size(root.size)
	await frames(12)
	await snap("06-phone-arrival")
	await touch("eat")
	check("touch at 844x390 maps to the scaled action", preview.loop.state.choices == ["eat"])
	var saved: Dictionary = preview.loop.state.duplicate(true)
	preview.queue_free()
	await frames(2)
	preview = p.instantiate()
	preview.storage_path = "user://after_work_preview_test.json"
	root.add_child(preview)
	await frames(4)
	check("fresh scene resumes saved evening and disables used action", preview.loop.state == saved and preview.controls.eat.disabled)
	preview.loop.reset(preview.storage_path)
	quit(1 if fails else 0)
