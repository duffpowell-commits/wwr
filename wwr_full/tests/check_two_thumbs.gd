extends SceneTree
var ui: Node

func _initialize() -> void:
	call_deferred("run")

func finger(p: Vector2, down: bool, index: int) -> void:
	var event:=InputEventScreenTouch.new()
	event.index=index
	event.pressed=down
	event.position=p
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run() -> void:
	Input.emulate_mouse_from_touch=true
	root.size=Vector2i(450,800)
	root.content_scale_size=root.size
	ui=load("res://scenes/main.tscn").instantiate()
	ui.save_path="user://two-thumb-test.save"
	root.add_child(ui)
	ui.new_run()
	ui.city_action("fight")
	for frame in 5: await process_frame
	var pad: Vector2=ui.stick.get_global_rect().get_center()+Vector2(35,0)
	var dodge: Vector2=ui.buttons.dodge.get_global_rect().get_center()
	finger(pad,true,0)
	await process_frame
	finger(dodge,true,1)
	finger(dodge,false,1)
	await process_frame
	print("Held stick ",ui.stick.vector," dodge ",ui.arena.dash)
	var ok: bool=ui.stick.vector.x>.5 and ui.arena.dash>0
	finger(pad,false,0)
	await process_frame
	ok=ok and ui.stick.vector==Vector2.ZERO
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if ok: print("PASS: simultaneous stick and second-finger dodge, release")
	else: push_error("Two-thumb movement or dodge lost")
	quit(0 if ok else 1)
