extends SceneTree
const C = preload("res://scripts/campaign.gd")
const A = preload("res://scripts/arena.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var c := C.new()
	c.new_game(10)
	c.s.progress.league = 2
	var league: Dictionary = c.quests[0]
	if c.quest_available(league):
		fail("The birthday title card opened before the birthday gate.")
		return
	c.s.day = C.DAYS[1]
	if not c.quest_available(league):
		fail("The birthday does not unlock the title card.")
		return
	var arena := A.new()
	root.add_child(arena)
	for alt in [false,true]:
		arena.start_world("home",true,3,0,[],false,"",{"mode":"rounds","birthday":true,"alternate":alt})
		if arena.remaining() != 1 or not arena.enemies[0].rival or arena.items.size() != 0:
			fail("Title first round must start one-on-one without props.")
			return
		# Seed one strike from a reachable fixture; full route test fights naturally.
		var rival: Dictionary = arena.enemies[0]
		rival.node.position = arena.actor.position + Vector3(0,0,-1)
		rival.hp = 1
		arena.hp = 50
		if not arena.strike("heavy") or arena.ended or arena.hp != (68 if alt else 86):
			fail("Brittany’s corner option did not influence the break.")
			return
		arena.step(1.3)
		if arena.remaining() != (3 if alt else 2):
			fail("Second round did not use the chosen corner’s variant.")
			return
	print("PASS: scheduled birthday gate; solo opener, consequential corner, distinct second round")
	quit()

func fail(why: String) -> void:
	push_error(why)
	quit(1)
