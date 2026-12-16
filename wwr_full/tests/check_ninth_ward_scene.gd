extends SceneTree
## Follow the scene's action callbacks and movement, not campaign setters.
var scene: Node
var errors := 0

func _initialize() -> void:
	call_deferred("run")

func press(id: String) -> void:
	var b: Button = scene.buttons.get(id)
	check(is_instance_valid(b) and not b.disabled,"missing or disabled "+id)
	if is_instance_valid(b) and not b.disabled: b.pressed.emit()

func check(ok: bool, what: String) -> void:
	if ok: return
	errors += 1
	push_error(what)

func to(goal: Vector2) -> void:
	for _step in range(240):
		var at := Vector2(scene.arena.actor.position.x,scene.arena.actor.position.z)
		var delta := goal-at
		if delta.length() < .4: break
		scene.arena.move = delta.normalized()
		scene.arena.step(.033)
	scene.arena.move = Vector2.ZERO
	scene.show_apartment_status()

func run() -> void:
	scene = load("res://scenes/main.tscn").instantiate()
	scene.save_path = "user://wwr-ward-scene-test.save"
	scene.autoplay = true
	root.add_child(scene)
	press("new")
	press("apartment")
	check(scene.mode == "apartment" and scene.buttons.home_interact.disabled,"can't interact remotely")
	to(Vector2(-2.8,-.2))
	press("home_interact")
	check(scene.c.s.slot == 0 and scene.c.home_task_done("lunch"),"looked on counter without spending morning")
	press("home_exit")
	press("title")
	press("continue")
	press("apartment")
	check(scene.c.home_task_done("lunch"),"re-entered apartment without first task")
	to(Vector2(2.8,-2.1))
	press("home_interact")
	to(Vector2(0,-3.35))
	press("home_interact")
	check(scene.mode == "home_choice","kitchen table did not offer both decisions")
	press("home_b")
	check(scene.mode == "city" and scene.c.s.slot == 1 and scene.c.s.relation == 2,"apartment did not finish with the expected one-slot choice")
	press("train")
	check(scene.mode == "drill","Sonny activity did not enter the drill")
	for i in range(3):
		scene.drill.tick(.8)
		press("drill_dodge")
		press("drill_counter")
	press("finish_drill")
	check(scene.c.s.slot == 2 and "counter" in scene.c.s.moves,"training didn't spend one slot and unlock the counter")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scene.save_path))
	if errors == 0: print("PASS: run opens apartment, walks both tasks, resumes partial state, chooses kitchen-table action, completes Sonny drill by input")
	quit(1 if errors else 0)
