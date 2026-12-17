extends SceneTree
## Run only in a staged preview with an isolated XDG_DATA_HOME.
const Month = preload("res://tools/wrr_month/wrr_month.gd")
const Morning = preload("res://tools/wrr_month/runtime/morning.gd")
const ENTRY := "res://tools/wrr_month/runtime/morning.tscn"
var failed := 0
func _initialize(): call_deferred("run")
func check(ok: bool, label: String):
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failed += 1
func open_scene():
	change_scene_to_file(ENTRY)
	await scene_changed
	await process_frame
	await process_frame
	return current_scene
func tap(button: Button):
	var pos := root.get_final_transform() * button.get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = pos
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await process_frame
func run():
	if FileAccess.file_exists(Morning.SAVE):
		printerr("Use a fresh test data directory.")
		quit(2)
		return
	var data := Month.load_template("res://tools/wrr_month/november.json")
	var settings := ConfigFile.new()
	settings.set_value("accessibility", "large_text", true)
	settings.set_value("accessibility", "high_contrast", true)
	check(settings.save("user://full_day_preview_settings.cfg") == OK, "isolated large-text and contrast settings saved")
	var covered := {}
	for seed in range(200):
		var expected := Month.new_run(data, seed)
		var cfg := ConfigFile.new()
		cfg.set_value("morning", "state", JSON.stringify(expected))
		Month.wake(data, expected, 1)
		var pick := Month.pick_for(expected, 1)
		var kind := "bill" if not expected.bills_paid.is_empty() else "choice" if pick.has("options") else "event"
		if covered.has(kind): continue
		covered[kind] = true
		check(cfg.save(Morning.SAVE) == OK, kind + " fixture saved")
		var screen = await open_scene()
		check(screen.state == expected, kind + " morning uses the module result")
		check(screen.message.get_theme_font_size("font_size") == 32 and screen.color == Color.BLACK, kind + " respects existing large text and high contrast")
		check(screen.message.text.contains("Rent paid") if kind == "bill" else screen.message.text.contains(pick.text), kind + " headline visible")
		if kind == "choice":
			var last := int(pick.options.size()) - 1
			check(screen.enter.disabled, "authored choice required before handoff")
			var option: Button = screen.options.get_child(last)
			check(screen.get_global_rect().encloses(option.get_global_rect()) and not option.get_global_rect().intersects(screen.enter.get_global_rect()), "choice and start buttons fit separately")
			await tap(option)
			Month.choose(data, expected, 1, pick.options[last].id)
			check(screen.state == expected and not screen.enter.disabled, "ordinary tap applies choice once")
		screen = await open_scene()
		check(screen.state == expected, kind + " reload preserves all state")
		if covered.size() == 3: break
	check(covered.size() == 3, "bill, event and choice morning exercised")
	var last_screen = current_scene
	await tap(last_screen.enter)
	for i in 120:
		if current_scene and current_scene.scene_file_path == Morning.DAY_SCENE: break
		await process_frame
	check(current_scene != null and current_scene.scene_file_path == Morning.DAY_SCENE, "ordinary Start the day tap enters the real full-day scene")
	var cfg := ConfigFile.new()
	cfg.load(Morning.SAVE)
	var saved: Dictionary = JSON.parse_string(cfg.get_value("morning", "state"))
	check(saved.day == 0 and saved.income_lines.is_empty(), "handoff does not close the month day or grant wages")
	print("NOVEMBER MORNING: %d failures" % failed)
	quit(1 if failed else 0)
