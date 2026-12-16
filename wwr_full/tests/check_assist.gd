extends SceneTree
const A=preload("res://scripts/arena.gd")
var errors:=0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, why: String) -> void:
	if not ok:
		push_error(why)
		errors+=1

func run() -> void:
	var a:=A.new()
	root.add_child(a)
	a.start_world("home",true,3,0,[],true)
	if not a.has_method("tag_move"):
		push_error("No contextual tag")
		quit(1)
		return
	check(a.tag_move()=="Wait" and not a.strike("tag") and a.assist,"Spent tag without contact")
	a.actor.position=a.items[0].node.position
	check(a.strike("grab"),"No prop")
	a.enemies[0].node.position=a.actor.position+Vector3.RIGHT
	check(a.tag_move()=="Check" and a.strike("tag"),"Missing body check")
	check(a.weapon_uses==3 and not a.assist,"Spent Duff’s prop on Madison")
	check(a.ally_visual.position.x>a.actor.position.x,"Wrong entrance")
	a.step(.25)
	check(a.ally_visual.position.x>a.actor.position.x and a.ally_visual.position.distance_to(a.enemies[0].node.position)<.65,"No actual contact")
	a.step(.8)
	check(not is_instance_valid(a.ally_visual),"Stuck assist")
	a.start_world("home",true,2,0,[],true)
	a.hp=25
	a.enemies[0].node.position=a.actor.position+Vector3.LEFT
	a.enemies[0].state="tell"
	check(a.tag_move()=="Cover" and a.strike("tag"),"Missing rescue")
	check(a.protection>=1.1 and a.hp==25 and a.enemies[0].timer>=1.0,"Cover should buy time, not heal")
	a.step(.5)
	check(not a.strike("tag") and a.tag_move()=="Used","Double tag")
	a.start_world("home",true,3,0,[],false)
	check(a.tag_move()=="Locked","Tag without relationship")
	if not errors: print("PASS: Madison contact, rescue, one use, retargeting and independent prop charges")
	quit(1 if errors else 0)
