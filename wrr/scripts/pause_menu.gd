class_name PauseMenu
extends CanvasLayer
## The pause button in the corner of a fight, a shift or a round with Sonny, and the menu behind it. The screen on
## show says when it can be paused, `can_pause()`, and what quitting costs, `quit_note()`. Suspending the native app pauses it too, as does a phone's back button.

const Pad = preload("res://scripts/pad_button.gd")
const RADIUS := 25.0
const SPOT := Vector2(42, 130)  ## its middle, in from the top right corner: under the clock and the words, over every thumb button

var main: Node
var btn: Control
var root: Control
var open := false
var _track := ""

func _ready() -> void:
	layer = 110  # over every screen, under "turn your phone"
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Ui.layer(self, layer)
	btn = Pad.new()
	btn.setup("", Ui.PAPER, RADIUS)
	var bars := Control.new()  # a layer of its own: the button paints its circle after anything drawn on itself
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.draw.connect(func():
		for x in [-10, 3]:
			bars.draw_rect(Rect2(btn.size / 2 + Vector2(x, -10), Vector2(7, 20)), Ui.INK))
	btn.add_child(bars)
	root.add_child(btn)
	btn.pressed.connect(pause)
	btn.visible = false

## Where the button is on a screen this wide, so nothing else goes there.
static func spot(wide: float) -> Rect2:
	return Rect2(wide - SPOT.x - RADIUS, SPOT.y - RADIUS, RADIUS * 2, RADIUS * 2)

func ready_to_pause() -> bool:
	return not open and is_instance_valid(main.current) and main.current.has_method("can_pause") and main.current.can_pause()

func _process(_dt: float) -> void:
	btn.visible = ready_to_pause() and not Game.held()
	btn.position = spot(root.size.x).position

func pause() -> void:
	if not ready_to_pause():
		return
	open = true
	btn.visible = false
	Game.hold("menu", true)
	if "stick" in main.current and main.current.stick:
		main.current.stick._drop()  # a thumb that lifts while everything stands still would never be heard
	_track = Game._music_name
	_card()

func _card() -> void:
	var on := func(k: String, words: String) -> Array:
		return ["%s: %s" % [words, "ON" if bool(Game.meta.get(k, false)) else "OFF"], _toggle.bind(k), Ui.TEAL]
	var card := Ui.card(root, "PAUSED", "Quit, and this try is over." if Game.trying else main.current.quit_note(),
		[["RESUME", resume], on.call("music", "MUSIC"), on.call("sfx", "SOUND"), ["QUIT", quit, Ui.PLUM]], Ui.RED)
	card.get_parent().mouse_filter = Control.MOUSE_FILTER_STOP

func _toggle(k: String) -> void:
	Game.meta[k] = not bool(Game.meta.get(k, false))
	Game.save_meta()
	if k == "music":
		Game.muted = not bool(Game.meta.music)
		Game.music("")
		Game.music(_track)
	_card()

func resume() -> void:
	open = false
	Game.hold("menu", false)

func quit() -> void:
	resume()
	Engine.time_scale = 1.0
	main.flow = []
	main.goto("title")

func _unhandled_key_input(event: InputEvent) -> void:
	if not main.turn_phone.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_P]:
		if open:
			_shut_card()
			resume()
		else:
			pause()

func _shut_card() -> void:
	for d in root.get_children():
		if d.has_meta("card"):
			d.queue_free()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			# A focus-out is not a suspend: browsers can lose focus during ordinary touch gestures.
			# Only a native mobile app actually moving to the background auto-pauses.
			if OS.has_feature("mobile") and not OS.has_feature("web") and is_inside_tree():
				pause()
		NOTIFICATION_WM_GO_BACK_REQUEST:  # project.godot leaves the back button to us
			if open:
				_shut_card()
				resume()
			elif ready_to_pause():
				pause()
			elif Updater.sheet != null:
				Updater.later()
			else:
				get_tree().quit()
