extends Control
## On-screen thumbstick for the left thumb. Works with several fingers on the screen at once
## (it tracks its own touch index), and WASD / arrows on a keyboard for the web build.

const RADIUS := 88.0
var value := Vector2.ZERO
var _touch := -1
var _center := Vector2.ZERO
var _knob := Vector2.ZERO
var hold_at := Callable()  ## optional: true for a press that may be a tap on a thing (held until it moves)
var on_tap := Callable()   ## optional: called with the press point when a held press lifts without moving
var blocked := Callable()  ## optional: true while something is open over the room. No finger steers then, and one that was has to come down again
const TAP_SLOP := 18.0     ## px a held press may move and still count as a tap
var _pending := {}         ## finger index -> press point, for held presses that may still be taps
signal steer_started       ## a finger took the stick: every pending tap is void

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
	if _shut():
		_drop()
	if _touch < 0:
		var k := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		value = k
		_knob = _center + k * RADIUS
		queue_redraw()

func _shut() -> bool:
	return blocked.is_valid() and blocked.call()

## Forget every finger, held ones too.
func _drop() -> void:
	_pending.clear()
	if _touch >= 0:
		_touch = -1
		_reset()

func _input(event: InputEvent) -> void:
	if _shut():
		_drop()
		return
	if event is InputEventScreenTouch:
		var local: Vector2 = event.position - global_position
		if event.pressed:
			if _touch >= 0 or not (Rect2(Vector2.ZERO, size).grow(40).has_point(local) and local.x < size.x + 40):
				return
			if hold_at.is_valid() and hold_at.call(event.position):
				_pending[event.index] = event.position  # maybe a tap on a thing: decided on move or lift
				return
			_steer(event.index, local, local)
		elif _pending.has(event.index):
			var at: Vector2 = _pending[event.index]
			_pending.erase(event.index)
			# a tap: a clean lift near where it went down (crossing the slop already dropped it)
			if not event.canceled and event.position.distance_to(at) <= TAP_SLOP and on_tap.is_valid():
				on_tap.call(at)
		elif event.index == _touch:
			_touch = -1
			_reset()
	elif event is InputEventScreenDrag:
		if _pending.has(event.index) and event.position.distance_to(_pending[event.index]) > TAP_SLOP:
			var at: Vector2 = _pending[event.index]
			_pending.erase(event.index)
			if _touch < 0:  # it's a drag: the stick takes it from where the finger went down
				_steer(event.index, at - global_position, event.position - global_position)
		elif event.index == _touch:
			_move(event.position - global_position)

## A finger takes the stick. Any press still waiting to become a tap can no longer fire.
func _steer(index: int, center: Vector2, at: Vector2) -> void:
	_touch = index
	_center = center
	_pending.clear()
	steer_started.emit()
	_move(at)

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
