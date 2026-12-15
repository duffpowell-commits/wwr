extends SceneTree
# Fixed-duration live engine recording, unchanged route for baseline and candidate.
func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await physics_frame
func run() -> void:
	var s = load("res://day_scene.tscn").instantiate(); s.storage_path = "user://motion_capture.json"; s.clock_seconds_per_minute = 99999; root.add_child(s)
	while not s.active: await physics_frame
	s.reset_preview(); await frames(30)
	s.loop.choose("ready"); s.loop.choose("travel"); s.sync_zone(); s.refresh(); await frames(30)
	# Clear central aisle; actual physics displacement, no moving the body by animation.
	s.player.position = Vector3(-3.4,0,.65); s.actor.face(-PI/2); await frames(30)
	s.stick = Vector2.RIGHT; await frames(115)
	s.stick = Vector2.ZERO; await frames(40)
	s.stick = Vector2.LEFT*.5; await frames(115)
	s.stick = Vector2.ZERO; await frames(40)
	s.stick = Vector2.DOWN*.65; await frames(30)
	s.stick = Vector2.ZERO; await frames(40)
	s.toggle_pause(); await frames(30); s.toggle_pause(); await frames(30)
	quit()
