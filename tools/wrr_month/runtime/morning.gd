extends ColorRect
## Opt-in November preview. The full-day scene owns its existing save and payroll.
const Month = preload("res://tools/wrr_month/wrr_month.gd")
const SAVE := "user://wrr_november_morning_preview.cfg"
const DAY_SCENE := "res://day_scene.tscn"
var data := Month.load_template("res://tools/wrr_month/november.json")
var state: Dictionary
var large_text := false
var list := VBoxContainer.new()
var message := Label.new()
var options := VBoxContainer.new()
var enter := Button.new()

func _ready() -> void:
	get_window().size_changed.connect(update_orientation)
	update_orientation()
	# Read the day preview's existing settings, including its immediate web mirror.
	var day = load(DAY_SCENE).instantiate()
	day.settings_path = day.SETTINGS_SAVE
	day.load_settings()
	large_text = day.large_text
	if day.high_contrast: color = Color.BLACK
	day.free()
	var scroll := ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 16
	scroll.offset_top = 16
	scroll.offset_right = -16
	scroll.offset_bottom = -16
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.add_child(list)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	var heading := Label.new()
	heading.text = "November 1"
	heading.add_theme_font_size_override("font_size", 40 if large_text else 34)
	list.add_child(heading)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_font_size_override("font_size", 32 if large_text else 26)
	list.add_child(message)
	list.add_child(options)
	enter.text = "Start the day"
	style_button(enter)
	list.add_child(enter)
	enter.pressed.connect(start_day)
	open_morning()

func update_orientation() -> void:
	var window := get_window()
	window.content_scale_size = Vector2i(540, 960) if window.size.y > window.size.x else Vector2i(960, 540)

func open_morning() -> void:
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(SAVE):
		if cfg.load(SAVE) != OK:
			show_error("The November preview could not read its save.")
			return
		var saved = JSON.parse_string(str(cfg.get_value("morning", "state", "")))
		if not saved is Dictionary or saved.get("v") != Month.SAVE_VERSION or not saved.has_all(Month.new_run(data, 0).keys()):
			show_error("The November preview save is incomplete.")
			return
		state = Month.from_save(saved)
	else:
		state = Month.new_run(data, randi())
	Month.wake(data, state, 1)
	if store_state(): render_morning()

func store_state() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("morning", "state", JSON.stringify(Month.to_save(state)))
	var tmp := SAVE + ".tmp"
	if cfg.save(tmp) == OK and DirAccess.rename_absolute(tmp, SAVE) == OK: return true
	show_error("Could not save this November morning. Reopen the preview to retry.")
	return false

func show_error(text: String) -> void:
	message.text = text
	options.hide()
	enter.disabled = true

func style_button(button: Button) -> void:
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.y = 72
	button.add_theme_font_size_override("font_size", 30 if large_text else 24)

func render_morning() -> void:
	var pick := Month.pick_for(state, 1)
	var line := str(pick.get("text", "A quiet morning."))
	for paid in state.bills_paid:
		if int(paid.day) == 1:
			for bill in data.bills:
				if bill.id == paid.id:
					line = "%s paid: $%d." % [str(bill.id).capitalize(), -int(bill.cash)]
	message.text = line + "\nNovember budget: $%d\nShift pay goes into your separate shift wallet." % int(state.cash)
	for child in options.get_children():
		options.remove_child(child)
		child.queue_free()
	var choices: Array = pick.get("options", [])
	enter.disabled = not choices.is_empty() and not state.chosen.has("1")
	for choice in choices:
		var button := Button.new()
		style_button(button)
		button.text = str(choice.id).capitalize()
		var effects: Dictionary = choice.get("effects", {})
		if int(effects.get("cash", 0)) < 0: button.text += " (costs $%d)" % -int(effects.cash)
		button.disabled = state.chosen.has("1")
		options.add_child(button)
		button.pressed.connect(select_option.bind(str(choice.id)))
		if state.chosen.get("1", "") == choice.id: button.text += " — chosen"

func select_option(id: String) -> void:
	if Month.choose(data, state, 1, id) and store_state(): render_morning()

func start_day() -> void:
	if enter.disabled: return
	enter.disabled = true
	if get_tree().change_scene_to_file(DAY_SCENE) != OK:
		show_error("The full-day preview could not open.")
