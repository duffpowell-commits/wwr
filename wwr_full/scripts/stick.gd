extends Control
var vector := Vector2.ZERO
var finger := -2
signal moved(value: Vector2)

func _ready() -> void:
	custom_minimum_size = Vector2(122,125)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _draw() -> void:
	var center := size*.5
	draw_circle(center,53,Color("#2d435c"))
	draw_arc(center,52,0,TAU,40,Color("#8babbb"),2,true)
	draw_circle(center+vector*41,22,Color("#ecc183"))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and finger == -2:
			finger = event.index
			aim(event.position)
		elif not event.pressed and finger == event.index: release()
	elif event is InputEventScreenDrag and event.index == finger:
		aim(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and finger == -2:
			finger = -1
			aim(event.position)
		elif not event.pressed and finger == -1: release()
	elif event is InputEventMouseMotion and finger == -1:
		aim(event.position)

func aim(p: Vector2) -> void:
	vector = ((p-size*.5)/43).limit_length()
	moved.emit(vector)
	queue_redraw()

func release() -> void:
	finger = -2
	vector = Vector2.ZERO
	moved.emit(vector)
	queue_redraw()
