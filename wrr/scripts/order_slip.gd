class_name OrderSlip
extends Control
## The last man's ticket, pinned under Duff's own bars: the punches he called, ticked off as they land.

const CHIP := Vector2(74, 40)
const COLORS := {"light": Ui.YELLOW, "heavy": Ui.RED}
const AT := Vector2(12, 74)

var rules: ExpoRules
var _pop := 0.0
var _shake := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = AT
	size = Vector2(340, 62)

func pulse() -> void:
	_pop = 1.0

func shake() -> void:
	_shake = 1.0

func _process(dt: float) -> void:
	_pop = maxf(0, _pop - dt * 4)
	_shake = maxf(0, _shake - dt * 3)
	queue_redraw()

func _draw() -> void:
	var o: Array = rules.order
	var off := Vector2(sin(_shake * 40) * 8 * _shake, 0)
	if rules.broken > 0:
		draw_style_box(Ui.box_style(Ui.GREEN, 4, 8, 4), Rect2(off, Vector2(326, 56)))
		draw_rect(Rect2(10, 42, 306 * rules.broken / Tune.BREAK_TIME, 6), Color.WHITE)
		_words("GUARD'S DOWN", Vector2(163, 34), 26, Color.WHITE)
		return
	if o.is_empty():
		return
	draw_style_box(Ui.box_style(Ui.PAPER, 4, 8, 4), Rect2(off, Vector2(o.size() * (CHIP.x + 4) + 14, 56)))
	for i in o.size():
		var r := Rect2(off + Vector2(8 + i * (CHIP.x + 4), 8), CHIP)
		var now: bool = i == rules.at
		var done: bool = i < rules.at
		if now:
			r = r.grow(3 + 2 * sin(Game.real_time() * 7))
		draw_style_box(Ui.box_style(Ui.GREEN if done else COLORS[o[i]] if now else (COLORS[o[i]] as Color).lerp(Ui.PAPER, .45), 3, 8, 0), r.grow(_pop * 4 if i == rules.at - 1 else 0.0))
		_words("OK" if done else ExpoRules.NAMES[o[i]], r.get_center() + Vector2(0, 7), 20, Color.WHITE if done or o[i] == "heavy" else Ui.INK)

func _words(text: String, mid: Vector2, fs: int, col: Color) -> void:
	var w := Ui.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(Ui.FONT, mid - Vector2(w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
