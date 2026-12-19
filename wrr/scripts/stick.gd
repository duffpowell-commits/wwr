extends Control
## On-screen thumbstick for the left thumb. Works with several fingers on the screen at once
## (it tracks its own touch index), and WASD / arrows on a keyboard for the web build.

const RADIUS := 88.0
var value := Vector2.ZERO
var _touch := -1
var _center := Vector2.ZERO
var _knob := Vector2.ZERO
var ignore_at := Callable()  ## optional: returns true for a press the stick should leave alone

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	size = Vector2(300, 300)
	_reset()

func _reset() -> void:
	_center = Vector2(150, size.y - 150)
	_knob = _center
	value = Vector2.ZERO
	queue_redraw()

func _process(_dt: float) -> void:
	position = Vector2(20, get_parent().size.y - size.y - 10)
	if _touch < 0:
		var k := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		value = k
		_knob = _center + k * RADIUS
		queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var local: Vector2 = event.position - global_position
		if event.pressed and _touch < 0 and Rect2(Vector2.ZERO, size).grow(40).has_point(local) and local.x < size.x + 40 \
				and not (ignore_at.is_valid() and ignore_at.call(event.position)):
			_touch = event.index
			_center = local
			_move(local)
		elif not event.pressed and event.index == _touch:
			_touch = -1
			_reset()
	elif event is InputEventScreenDrag and event.index == _touch:
		_move(event.position - global_position)

func _move(local: Vector2) -> void:
	var d := (local - _center).limit_length(RADIUS)
	_knob = _center + d
	value = d / RADIUS
	if value.length() < .15:
		value = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	draw_circle(_center, RADIUS + 10, Color(0, 0, 0, .35))
	draw_arc(_center, RADIUS + 10, 0, TAU, 48, Color(1, 1, 1, .7), 5)
	draw_circle(_knob, 42, Ui.YELLOW)
	draw_arc(_knob, 42, 0, TAU, 32, Ui.INK, 6)
