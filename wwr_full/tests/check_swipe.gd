extends SceneTree
var ui: Node
var scroll: ScrollContainer

func _initialize() -> void:
	call_deferred("run")

func press(pos: Vector2, down: bool) -> void:
	var event:=InputEventScreenTouch.new()
	event.position=pos
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func slide(by: float, frames: int) -> void:
	var at: Vector2=scroll.get_global_rect().get_center()+Vector2(-59,-by/2)
	press(at,true)
	for i in range(1,frames+1):
		var move:=InputEventScreenDrag.new()
		move.position=at+Vector2(0,by*i/frames)
		move.relative=Vector2(0,by/frames)
		Input.parse_input_event(move)
		Input.flush_buffered_events()
		await process_frame
	press(at+Vector2(0,by),false)
	await process_frame
	assert(ui.mode=="city" and ui.c.s.slot==0 and ui.c.s.day==0)

func run() -> void:
	Input.emulate_mouse_from_touch=true
	root.size=Vector2i(450,800)
	root.content_scale_size=root.size
	ui=load("res://scenes/main.tscn").instantiate()
	ui.save_path="user://swipe-test.save"
	root.add_child(ui)
	ui.new_run()
	for i in 4: await process_frame
	scroll=ui.rows.get_parent()
	await slide(21,2)
	assert(scroll.scroll_vertical==0)
	await slide(-150,10)
	assert(scroll.scroll_vertical>=145)
	await slide(-150,10)
	assert(scroll.get_global_rect().has_point(ui.buttons.timecard.get_global_rect().get_center()))
	await slide(150,5)
	await slide(150,5)
	assert(scroll.scroll_vertical==0)
	var at: Vector2=ui.buttons.family.get_global_rect().get_center()
	press(at,true)
	press(at,false)
	await process_frame
	assert(ui.c.s.slot==1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	print("PASS: finger drag from a button in both directions, canceled edge tap, normal tap after swipe")
	quit()
