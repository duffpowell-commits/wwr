extends SceneTree

var ui: Node
var errors := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, why: String) -> void:
	if not ok:
		errors += 1
		push_error(why)

func tap(id: String) -> void:
	ui.buttons[id].pressed.emit()

func run() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = Vector2i(450,800)
	ui = load("res://scenes/main.tscn").instantiate()
	ui.save_path = "user://wrr-dialogue-guard.save"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	root.add_child(ui)
	tap("new")
	tap("quest_board")
	tap("no_sleep")
	var arena: Node=ui.arena
	if not arena.has_method("stage_story"):
		push_error("No shot for this story")
		quit(1)
		return
	var seen: Dictionary={}
	for q in ui.c.quests:
		for i in q.stages.size():
			arena.stage_story(q.id,i)
			arena.step(.15)
			seen[arena.speaker_id]=true
			for person in [arena.actor,arena.speaker]:
				var head: Vector2=arena.camera.unproject_position(person.global_position+Vector3.UP*1.55)
				var waist: Vector2=arena.camera.unproject_position(person.global_position+Vector3.UP*.75)
				check(head.x>40 and head.x<410 and head.y>96 and waist.y<470,"Cropped "+q.id+" "+str(head)+" "+str(waist))
	check(seen.size()>=10,"Not enough people to tell these stories")
	ui.to_city()
	arena.step(1.0)
	check(arena.speaker_id=="" and not is_instance_valid(arena.speaker),"Actor leaked to street")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	if not errors: print("PASS: all quest two-shots fit 450x800, unique cast, no stale guest")
	quit(1 if errors else 0)
