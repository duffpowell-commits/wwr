extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var u=load("res://scenes/main.tscn").instantiate()
	u.save_path="user://corner-qa"
	root.add_child(u)
	u.c.new_game(4)
	u.c.s.day=u.c.DAYS[1]
	u.c.s.progress.league=2
	var q=u.c.quests[0]
	u.quest=q
	u.mode="scout"
	u.render()
	assert(u.buttons.corner_market.disabled and u.c.quest_available(q))
	u.c.s.rankings={"home":1,"market":1,"river":1,"uptown":1}
	u.render()
	assert(u.buttons.corner_home.disabled and not u.buttons.corner_market.disabled)
	u.c.s.rankings.home=2
	u.render()
	assert(not u.buttons.corner_home.disabled)
	for key in ["market","river","uptown","home"]:
		u.buttons["corner_"+key].pressed.emit()
		assert(u.c.load_game(u.save_path) and u.c.s.title_corner==key and u.c.s.slot==0)
		u.buttons.title_round.pressed.emit()
		u.buttons.a.pressed.emit()
		var a=u.arena
		var e:Dictionary=a.enemies[0]
		e.node.position=a.actor.position+Vector3.FORWARD
		a.step(.02)
		assert(is_equal_approx(e.timer,1.04 if key=="home" else .74))
		e.hp=1
		a.hp=50
		assert(a.strike("heavy") and a.hp==(98 if key=="river" else 86))
		a.step(1.3)
		assert((a.protection>=3)==(key=="market"))
		assert((a.flow==60)==(key=="uptown"))
		assert(a.remaining()==2)
		u.quest=q
		u.mode="scout"
		u.render()
	assert(u.c.s.wallet==28 and u.c.s.fund==0 and u.c.s.slot==0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(u.save_path))
	print("PASS: district scouting, four distinct effects, cold note, no bonus needed or household spend")
	quit()
