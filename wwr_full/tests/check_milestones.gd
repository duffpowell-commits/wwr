extends SceneTree

func _initialize() -> void:
	var rules: Script = load("res://scripts/campaign.gd") if ResourceLoader.exists("res://scripts/campaign.gd") else null
	if rules == null:
		push_error("Campaign rules missing: day slots, cooking wages and savings cannot play.")
		quit(1)
		return
	var c = rules.new()
	c.new_game(1148)
	var day: int = c.s.day
	c.fight_result(false, 0)
	if c.s.wallet != 28 or c.s.fund != 0 or c.s.day != day or c.s.slot != 0:
		fail("A loss changed the life simulation")
		return
	c.rest()
	if c.s.slot != 1 or not c.cook_result(5,5):
		fail("Morning did not advance to a playable shift")
		return
	var paid: int = c.s.wallet
	if paid != 114 or c.cook_result(5,5) or c.s.wallet != paid:
		fail("Expected 72 base + 14 tips once for a perfect shift")
		return
	if not c.deposit(100) or c.s.fund != 100 or c.s.photos.size() != 1 or not c.s.moves.has("counter") or not c.s.districts.has("market"):
		fail("Fund milestone missed photo, perk or district")
		return
	var prev: Dictionary = c.s.duplicate(true)
	var file := "user://wr-test.save"
	if not c.save_game(file):
		fail("Save failed")
		return
	c.new_game(12)
	if not c.load_game(file) or c.s != prev:
		fail("Cold Continue did not restore exact state")
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("PASS: slot exclusivity, paycheck/tips, battle/life separation, milestone rewards, exact save")
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
