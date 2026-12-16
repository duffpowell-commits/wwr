extends SceneTree
## Clean Hands and Regional Office each have two different leads.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var ui: Node=load("res://scenes/main.tscn").instantiate()
	ui.save_path="user://two-leads-only.save"
	ui.autoplay=true
	root.add_child(ui)
	var a: Node3D=ui.arena
	for story in ["inspector","gentrified"]:
		for pick in 2:
			ui.new_run()
			var s: Dictionary=ui.c.s
			s.wallet=1123
			ui.c.deposit(1000)
			var q: Dictionary=ui.c.quests.filter(func(item): return item.id==story)[0]
			ui.c.bus(q.district)
			s.progress[story]=1
			if story=="gentrified": s.tabled=pick
			var names:=["seal","scale"] if story=="inspector" else ["area","district"]
			if pick==1: names.reverse()
			for win in [false,true]:
				ui.quest=q
				ui.choice=pick
				ui.open_fight(true)
				assert(a.lead==names[0] and a.enemies[0].boss)
				assert(a.remaining()==(2 if story=="gentrified" and pick==1 else 3))
				for wave in 2:
					assert(a.lead==names[wave] and a.enemies[0].boss)
					assert(a.message==a.LESSON[names[wave]])
					var e: Dictionary=a.enemies[0]
					e.node.position=a.actor.position+Vector3.RIGHT
					a.step(.02)
					assert(e.state=="tell" and e.timer==a.LEADS[names[wave]][3])
					if not win and wave==1:
						a.hp=0
						a.step(.02)
						break
					# Isolate transitions from movement. The all-story route plays the fights.
					for foe in a.enemies:
						foe.node.position=e.node.position
						foe.hp=1
					a.flow=75
					assert(a.strike("finish"))
					if wave==0:
						assert(not a.ended and a.break_time>0 and s.progress[story]==1)
						a.step(1.21)
				assert(a.ended and a.won==win)
				ui.settlement()
				assert(s.wallet==123 and s.fund==1000 and s.slot==0 and s.day==0 and s.relation==0)
				assert(s.progress[story]==1+int(win) and s.wins==int(win))
				if win: assert(s.choices[story+":1"]==pick)
				else: assert(not s.choices.has(story+":1"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.save_path))
	print("PASS: both enforcer and manager orders, staff turnout, second-round losses, retries, unchanged household")
	quit()
