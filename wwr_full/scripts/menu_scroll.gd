extends ScrollContainer

## A drag can start directly on a button. Web browsers don't always report
## a touchscreen to the engine, so use the original finger positions.
var finger := -1
var start_y := 0.0
var origin := 0
var moving := false

func cancel_swipe() -> void:
	if moving: propagate_notification(Control.NOTIFICATION_SCROLL_END)
	finger=-1
	moving=false

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_swipe()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed:
			if event.index==finger: cancel_swipe()
			return
		if finger!=-1 or not is_visible_in_tree() or not get_global_rect().has_point(event.position): return
		var bar:=get_v_scroll_bar()
		if bar.max_value<=bar.page or bar.get_global_rect().has_point(event.position): return
		finger=event.index
		start_y=event.position.y
		origin=scroll_vertical
	elif event is InputEventScreenDrag and finger==event.index:
		var delta_y: float=start_y-event.position.y
		if not moving:
			if absf(delta_y)<10.0: return
			moving=true
			# Cancel the pressed button even at the end of the list.
			propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
		scroll_vertical=origin+roundi(delta_y)
		get_viewport().set_input_as_handled()
