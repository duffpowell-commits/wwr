extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var arena = load("res://scripts/arena.gd").new()
	root.add_child(arena)
	arena.build_line()
	var ok:bool=arena.camera.keep_aspect==Camera3D.KEEP_WIDTH
	for x in [-4.25,4.25]:
		var p:Vector3=arena.camera.to_local(Vector3(x,1.84,-2.6))
		ok=ok and absf(p.x)<-.94*p.z*tan(deg_to_rad(arena.camera.fov*.5))
	for n in range(2,6):
		arena.start_world("home",true,n,0,[],false)
		ok=ok and arena.camera.keep_aspect==Camera3D.KEEP_HEIGHT
		for frame in 420: arena.step(1.0/60.0)
		var gap:=INF
		for e in arena.enemies:
			for other in arena.enemies:
				if e!=other:
					gap=minf(gap,e.node.position.distance_to(other.node.position))
			ok=ok and e.node.position.distance_to(arena.actor.position)<=1.13
		print(n," nearest pair ",gap)
		ok=ok and gap>.86 and arena.hp<100
	if not ok: push_error("Station cropped or opponent crowding/stuck")
	else: print("PASS: kitchen width and two to five distinct approach lanes")
	quit(0 if ok else 1)
