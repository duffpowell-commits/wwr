extends SceneTree
const Arena = preload("res://scripts/arena.gd")
var errors := 0
func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, msg: String) -> void:
	if not ok:
		push_error(msg)
		errors += 1

func run() -> void:
	var a := Arena.new()
	root.add_child(a)
	for boss in ["gentrified","landlord","no_sleep","inspector","rival","daycare"]:
		a.start_world("home",true,3,0,[],false,"",{"boss":boss,"mode":"rounds" if boss=="gentrified" else "clear"})
		if boss=="gentrified":
			check(not a.enemies[0].get("boss",false),"CEO arrived before the second round")
			a.objective.progress=1
			a.spawn_wave(3)
		var e: Dictionary = a.enemies[0]
		if not e.get("boss",false):
			push_error("No designated lead in "+boss)
			quit(1)
			return
		check(not a.enemies[1].boss and e.hp>65,"Boss was just another minion")
		e.node.position = a.actor.position+Vector3(1,0,0)
		a.step(.03)
		check(e.state=="tell","No windup")
		for i in 60: a.step(.02)
		check(a.hp<100 and e.state=="recover","No impact or recovery for "+boss)
		check(a.strike("jab") and a.face.dot(Vector3.RIGHT)>.9,"Did not face the selected rival")
		a.step(.015)
		check(not e.node.get_node("Warning").visible,"Warning stuck after a jab")
	a.start_world("home",true,2,0,[],false)
	check(not a.enemies[0].boss,"Leaked a boss into a regular street fight")
	if not errors: print("PASS: six named leads, second-round entry, tells, contact, return and clean reset")
	quit(1 if errors else 0)
