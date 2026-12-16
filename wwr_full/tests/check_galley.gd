extends SceneTree
var ui: Node
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size=Vector2i(450,800)
	ui=load("res://scenes/main.tscn").instantiate()
	ui.autoplay=true
	ui.save_path="user://galley-test.save"
	root.add_child(ui)
	ui.new_run()
	ui.city_action("rest")
	ui.city_action("cook")
	for i in 4: await process_frame
	for target in ui.arena.line_spots:
		var p: Vector2 = ui.arena.camera.unproject_position(ui.arena.line_spots[target])
		if p.x<26 or p.x>424 or p.y>ui.footer.global_position.y-12:
			push_error("Station clips: "+target+" at "+str(p))
			quit(1)
			return
	ui.kitchen.tick(6)
	ui.kitchen.tick(6)
	ui.update_live()
	ui.buttons.ticket2.pressed.emit()
	assert(ui.work.text.contains("> 3"))
	assert(ui.buttons.ticket2.text.begins_with(">"))
	ui.buttons.Prep.pressed.emit()
	assert(ui.arena.trays.Prep.visible)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	print("PASS: phone station reach, ticket cue and visible dish")
	quit()
