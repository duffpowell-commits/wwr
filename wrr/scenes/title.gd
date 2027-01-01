extends Control
## Title: the logo, NEW GAME and CONTINUE.

## The picture comes in two shots (tools/title_art.gd): wide for a phone held sideways, tall for upright and
## tablets. The words are laid out round the marks saved with it, so they never sit on Duff or on a shop sign.

const WIDE_FROM := 1.6  ## screen shapes at least this wide get the sideways shot
const MARGIN := 36.0
const LOGO := 350.0  ## how tall the logo is at scale 1

var main: Node
var data := {}
var art: TextureRect
var shade: Control
var words: VBoxContainer
var logo: TextureRect  ## the gold tattoo letters (Duff's pick, Nov 27)
var row: HBoxContainer
var settings: Button
var studio: Label
var marks := {}
var _sized := []  ## [label or button, font size, outline] at scale 1

func _ready() -> void:
	Game.stop_try()  # back from TRY DAY 30: CONTINUE is the real game again
	marks = JSON.parse_string(FileAccess.get_file_as_string(Art.data().title_card.marks))
	var back := Ui.layer(self, 0)
	art = TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(art)
	shade = Control.new()  # darkens the side the words are on
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.draw.connect(_draw_shade)
	back.add_child(shade)
	var root := Ui.layer(self)
	words = VBoxContainer.new()
	words.add_theme_constant_override("separation", 8)
	root.add_child(words)
	logo = Ui.picture(words, load(Art.data().title_card.logo))
	_word("Raise a kid on burger money. Fight whoever sends one back.", 22, Color.WHITE, 8)
	row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(row)
	_sized.append([Ui.button(row, "NEW GAME", _new, Ui.RED, 32), 32, 0])
	if Game.has_save():
		_sized.append([Ui.button(row, "CONTINUE", _continue, Ui.TEAL, 32), 32, 0])
	if Game.can_new_game_plus():
		_sized.append([Ui.button(row, "NEW GAME+", _new_plus, Ui.PLUM, 32), 32, 0])
	if Game.show_try:
		_sized.append([Ui.button(row, "TRY DAY 30", _try, Ui.PLUM, 32), 32, 0])
	settings = Ui.button(root, "SETTINGS", _settings, Ui.YELLOW, 20)
	settings.custom_minimum_size = Vector2(130, 48)
	studio = Ui.label(root, "3i'd Fox Studios", 22, Color.WHITE, 8)
	Game.music("mus_edm_home")
	root.resized.connect(_layout)
	_layout()

func _word(text: String, size: int, color: Color, outline: int) -> Label:
	var l := Ui.label(words, text, size, color, outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sized.append([l, size, outline])
	return l

func is_wide() -> bool:
	var full := words.get_parent_area_size()
	return full.x >= full.y * WIDE_FROM

## Nothing but the title is up, so the updater may speak (scripts/updater.gd).
func on_title() -> bool:
	return not words.get_parent().get_children().any(func(c): return c.has_meta("card") and not c.is_queued_for_deletion())

## A mark saved with the picture ([left, top, right, bottom] in fractions of it), on the screen as it is now.
func on_screen(mark: Array) -> Rect2:
	var a := Vector2(mark[0], mark[1]) * art.size + art.position
	return Rect2(a, Vector2(mark[2], mark[3]) * art.size + art.position - a)

func _scale_words(k: float) -> void:
	for w in _sized:
		w[0].add_theme_font_size_override("font_size", int(w[1] * k))
		if w[2] > 0:
			w[0].add_theme_constant_override("outline_size", int(w[2] * k))
		else:
			w[0].custom_minimum_size = Vector2(150, 64) * k
	logo.custom_minimum_size = logo.texture.get_size() * (LOGO * k / logo.texture.get_size().y)
	row.add_theme_constant_override("separation", int(24 * k))
	words.reset_size()
	row.reset_size()

func _layout() -> void:
	var full := words.get_parent_area_size()
	if full.x < 1 or full.y < 1:
		return
	var wide := is_wide()
	var shot: Dictionary = marks["wide" if wide else "tall"]
	art.texture = load(Art.data().title_card["wide" if wide else "tall"])
	var pic := art.texture.get_size()
	art.size = pic * maxf(full.x / pic.x, full.y / pic.y)
	# cover the screen, keeping Duff in it: sideways his side, upright his middle, his boots always
	var duff := Vector2((shot.duff[0] + shot.duff[2]) / 2.0, shot.duff[3])
	var keep := Vector2(full.x if wide else full.x / 2.0, full.y * .97)
	var at := Vector2(1.0 if wide else duff.x, duff.y) * art.size
	art.position = (keep - at).clamp(full - art.size, Vector2.ZERO)
	var him := on_screen(shot.duff)
	settings.reset_size()
	settings.position = Vector2(full.x - settings.size.x - 14, 14)
	studio.reset_size()
	studio.position = Vector2(24.0 if wide else full.x - studio.size.x - 24, full.y - studio.size.y - 10)
	_scale_words(1.0)
	if wide:  # the logo and buttons share the clear side of the street
		var right := him.position.x
		for sign_text in shot.signs:
			right = minf(right, on_screen(shot.signs[sign_text]).position.x)
		var room := Vector2(right - MARGIN * 1.5, studio.position.y - 24)
		var need := Vector2(maxf(words.size.x, row.size.x), words.size.y + 14 + row.size.y)
		_scale_words(minf(1.0, minf(room.x / need.x, room.y / need.y)))
		var tall := words.size.y + 14 + row.size.y
		var mid := MARGIN + maxf(words.size.x, row.size.x) / 2.0
		words.position = Vector2(mid - words.size.x / 2.0, (studio.position.y - tall) / 2.0)
		row.position = Vector2(mid - row.size.x / 2.0, words.position.y + words.size.y + 14)
	else:  # the logo over Duff's head, the buttons at his feet
		var top := settings.position.y + settings.size.y + 10
		var room := Vector2(full.x * .92, him.position.y - top - 14)
		var k := minf(room.x / words.size.x, room.y / words.size.y)
		k = minf(k, room.x / row.size.x)
		_scale_words(k)
		words.position = Vector2((full.x - words.size.x) / 2.0, top + (room.y - words.size.y) / 2.0)
		row.position = Vector2((full.x - row.size.x) / 2.0, studio.position.y - row.size.y - 14)
	shade.queue_redraw()

func _draw_shade() -> void:
	var dark := Color(.05, .03, .08, .72)
	var none := Color(dark, 0)
	var full := shade.size
	var end := Vector2(full.x * .62, full.y) if is_wide() else Vector2(full.x, full.y * .55)
	shade.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(end.x, 0), end, Vector2(0, end.y)]),
		PackedColorArray([dark, none, none, dark] if is_wide() else [dark, dark, none, none]))

func _new() -> void:
	_start_over(Game.new_game, "Your saved game will be gone for good.")

## Starting again wipes the save, so a save on this phone gets a question first.
func _start_over(start: Callable, what: String) -> void:
	var go := func() -> void:
		start.call()
		Game.set_slot("morning")
		main.goto("home")
		Ui.ticket(main)
	if not Game.has_save():
		go.call()
		return
	Ui.card(words.get_parent(), "START OVER?", what, [["START OVER", go, Ui.RED], ["BACK", func(): pass, Ui.TEAL]], Ui.RED)

## Test build only: one later fight or shift, with a made-up Duff to match. The real save isn't touched.
func _try() -> void:
	var root: Control = words.get_parent()
	Ui.card(root, "TRY DAY 30", "One fight or one shift from day 30, with moves and Strength to match. Then you're back here. Your own game stays just as it is.", [
		["FIGHT", func():
			Game.start_try()
			main.run(main.fight_steps(["dine_dash", "bus_stop", "porch_pirate"].pick_random()) + [{"scene": "title"}]), Ui.RED],
		["SHIFT", func():
			Game.start_try()
			Game.start_shift()
			main.goto("kitchen"), Ui.TEAL],
		["BACK", func(): main.goto("title"), Ui.PLUM]], Ui.PLUM)

func _new_plus() -> void:
	_start_over(Game.new_game_plus, "Your moves and Strength come along. The calendar and the jar start again.")

func _settings() -> void:
	var root: Control = get_child(get_child_count() - 1).get_child(0)
	var labels := func(k: String, on_text: String) -> String:
		return "%s: %s" % [on_text, "ON" if bool(Game.meta.get(k, false)) else "OFF"]
	var toggle := func(k: String) -> void:
		Game.meta[k] = not bool(Game.meta.get(k, false))
		Look.lite = bool(Game.meta.lite)
		Game.muted = not bool(Game.meta.music)
		if Game.muted:
			Game.music("")
		Game.save_meta()
		_settings()
	Ui.card(root, "SETTINGS", "LITE turns off outlines on props, shadows and extra lights for slower phones.\nIt turns itself on if a fight runs slow.%s%s" % [
		"\n\nFinished %d time%s. Best jar %s." % [int(Game.meta.finished), "" if int(Game.meta.finished) == 1 else "s", Economy.money(float(Game.meta.best_fund))] if int(Game.meta.finished) > 0 else "",
		"\n\nBuild %d." % Updater.mine if Updater.on else ""],
		[[labels.call("music", "MUSIC"), toggle.bind("music"), Ui.TEAL], [labels.call("sfx", "SOUND"), toggle.bind("sfx"), Ui.TEAL],
		 [labels.call("lite", "LITE"), toggle.bind("lite"), Ui.TEAL]] + ([["UPDATE", _update, Ui.YELLOW]] if Updater.on else []) + [["DONE", func(): Game.music("mus_edm_home"), Ui.PLUM]], Ui.RED)

## SETTINGS, UPDATE: looks for a newer build now. One that's there is offered by the updater itself; otherwise a line says so.
func _update() -> void:
	Game.music("mus_edm_home")
	if not Updater.checked.is_connected(_say_update):
		Updater.checked.connect(_say_update, CONNECT_ONE_SHOT)
	Updater.look(true)

func _say_update() -> void:
	if Updater.state != "offered":
		Ui.toast(words.get_parent(), Updater.said)

func _continue() -> void:
	if Game.load_game():
		main.resume()
