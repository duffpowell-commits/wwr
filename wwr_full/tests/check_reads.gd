extends SceneTree
const Arena=preload("res://scripts/arena.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var a:=Arena.new()
	root.add_child(a)
	for lead in ["seal","scale","inspector","area","district","rival","landlord","gentrified"]:
		a.start_world("market",true,2,0,[],false,"",{"boss":lead})
		var e: Dictionary=a.enemies[0]
		e.node.position=a.actor.position+Vector3.RIGHT
		assert(a.strike("heavy") and a.watch_hint()=="Jab")
		var hp: int=e.hp
		a.step(.48)
		assert(a.strike("heavy") and e.hp==hp and a.flow==18)
		a.step(.48)
		assert(a.strike("jab") and e.hp==hp-17 and a.watch_hint()=="Heavy")
	for trained in [false,true]:
		a.start_world("home",true,2,0,["counter"] if trained else [],false,"",{"boss":"inspector"})
		var e: Dictionary=a.enemies[0]
		e.node.position=a.actor.position+Vector3.RIGHT
		a.step(.01)
		a.step(.4)
		assert(a.strike("dodge"))
		a.step(.23)
		assert(a.hp==100 and a.watch_hint()=="Counter")
		var hp: int=e.hp
		assert(a.strike("jab") and e.hp==hp-(44 if trained else 33))
		assert(a.flow==33 and a.counter_window==0)
		a.step(.29)
		a.flow=75
		e.node.position=a.actor.position+Vector3.RIGHT
		assert(a.strike("finish") and is_instance_valid(a.finish_sign))
		a.step(.81)
		assert(a.finish_sign==null)
	a.start_world("river",true,3,0,[],false)
	assert(a.strike("dodge"))
	a.step(.4)
	assert(a.watch_hint()=="" and a.flow==0)
	print("PASS: repeat reads, alternation, timed Counter, training payoff, panel cleanup and no empty-dodge reward")
	quit()
