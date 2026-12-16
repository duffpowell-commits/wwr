extends SceneTree
const Book=preload("res://scripts/bus_book.gd")
const PATHS := [
	[[0,1,4],[0,3,4]],[[3,4,5,2],[3,0,1,2]],[[6,3,4,1],[6,7,4,1]],
	[[5,2,1,0],[5,4,1,0]],[[7,4,1,2],[7,8,5,2]],[[0,1,4,3,6],[0,3,6]],
	[[2,5,4,7],[2,5,8,7]],[[6,3,4,5],[6,7,8,5]],[[1,2,5,8],[1,4,7,8]],
	[[3,4,7,8],[3,4,5,8]],[[0,1,2,5],[0,3,6,7,8,5]],[[0,1,2,5,8],[0,3,6,7,8]]]
var ui: Node
var path:="user://test-bus-book.save"

func _initialize() -> void:
	call_deferred("run")

func launch() -> void:
	ui=load("res://scenes/main.tscn").instantiate()
	ui.save_path=path
	ui.autoplay=true
	root.add_child(ui)

func tap(id: String) -> void:
	assert(ui.buttons.has(id) and not ui.buttons[id].disabled,id)
	ui.buttons[id].pressed.emit()

func run() -> void:
	Input.emulate_mouse_from_touch=true
	root.size=Vector2i(450,800)
	root.content_scale_size=root.size
	launch()
	for pick in 2:
		ui.new_run()
		for i in PATHS.size():
			ui.c.s.day=30+4*i
			ui.c.s.slot=2
			ui.to_city()
			tap("mapbook")
			for frame in 3: await process_frame
			assert(ui.map_sheet.size.x>=400 and ui.map_sheet.get_global_rect().end.y<ui.footer.global_position.y and not ui.arena.visible)
			assert(ui.c.s.sketch.id==i and not ui.buttons.has("hop_"+str(Book.TRIPS[i][2])))
			var plan: Array=PATHS[i][pick]
			for j in range(1,plan.size()):
				if j==1:
					for down in [true,false]:
						var event:=InputEventScreenTouch.new()
						event.position=ui.map_sheet.global_position+ui.map_sheet.point(plan[j])
						event.pressed=down
						Input.parse_input_event(event)
						Input.flush_buffered_events()
					assert(ui.c.s.sketch.path.size()==2)
				else: tap("hop_"+str(plan[j]))
				if j==1:
					tap("undo_stop")
					tap("hop_"+str(plan[j]))
					assert(not ui.buttons.has("hop_"+str(plan[0])))
					ui.free()
					launch()
					tap("continue")
					assert(ui.mode=="mapbook" and ui.c.s.sketch.path==plan.slice(0,2))
			tap("keep_stop_"+str(pick))
			assert(ui.c.s.bus_book[i].path==plan and ui.c.s.slot==3 and not ui.buttons.has("mapbook"))
		tap("deposit")
		tap("pages")
		tap("page_11")
		assert(ui.map_sheet.visible and ui.text.text==Book.TRIPS[11][7+pick])
		tap("back")
		ui.c.s.day=78
		ui.c.s.wallet=1000
		ui.c.deposit(1000)
		ui.to_city()
		for id in ["college","photo_0","pack_0","pack_1","seal_box","route_0"]: tap(id)
		tap("route_2" if pick else "route_1")
		assert(ui.c.s.departure.detours==1 and ui.c.s.departure.step==3)
		tap("route_1" if pick else "route_2")
		assert(ui.c.s.departure.step==4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS: 24 bus book routes, undo, reload, portrait map and two move-in paths")
	quit()
