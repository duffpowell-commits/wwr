extends SceneTree
const C = preload("res://scripts/campaign.gd")
func _initialize() -> void:
	var c := C.new()
	if not c.has_method("daycare_action"):
		fail("Daycare paperwork is missing as a household route.")
		return
	c.new_game(7)
	if c.daycare_action("submit",0) or c.s.wallet != 28:
		fail("Could not reject an incomplete packet without charging it.")
		return
	if not c.daycare_action("notice",0) or not c.daycare_action("contact",0):
		fail("Missing pickup or reference acceptance.")
		return
	# A fight failure never affects the submitted packet.
	c.fight_result(false,0)
	if not c.daycare_action("submit",1) or c.s.daycare.admission != "trial":
		var result: Variant = c.s.get("daycare")
		fail("A prior fight loss blocked daycare admission: "+str(result))
		return
	var slot: int = c.s.slot
	if c.daycare_action("submit",1) or c.s.slot != slot:
		fail("Duplicate form submission spent time again.")
		return
	print("PASS: household daycare paperwork and slot cost independent of sparring")
	quit()

func fail(why: String) -> void:
	push_error(why)
	quit(1)
