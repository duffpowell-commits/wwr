extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var ui = load("res://scenes/main.tscn").instantiate()
	root.add_child(ui)
	var a = ui.arena
	var player = a.actor
	if not player.has_node("Left") or not player.has_node("Right"):
		push_error("No animated body segments")
		quit(1)
		return
	var rest = player.get_node("Left").rotation
	a.move = Vector2.LEFT
	a.step(.12)
	assert(player.get_node("Left").rotation != rest)
	a.start_world("home",true,2,0,[],false)
	a.enemies[0].node.position = a.actor.position + Vector3.RIGHT
	a.step(.02)
	assert(a.enemies[0].node.get_node("Warning").visible)
	assert(a.strike("jab"))
	a.step(.04)
	assert(not a.enemies[0].node.get_node("Warning").visible)
	assert(a.actor.get_node("Right").rotation.x < -.5)
	a.step(.4)
	assert(absf(a.actor.get_node("Right").rotation.x) < .1)
	print("PASS: walking, jab, windup cue, recovery, reset")
	quit()
