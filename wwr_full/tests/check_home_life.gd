extends SceneTree
const C = preload("res://scripts/campaign.gd")

func _initialize() -> void:
	var c := C.new()
	if not c.has_method("complete_home_episode"):
		fail("Morning errands still skip the playable apartment episode.")
		return
	c.new_game(4)
	var should_be: Dictionary = c.home_episode()
	if c.complete_home_episode(0) or c.s.slot != 0:
		fail("A scene with no completed tasks consumed a time slot.")
		return
	for point in should_be.tasks:
		if not c.remember_home_task(point):
			fail("An episode task failed to enter the household ledger.")
			return
	var copy: Dictionary = c.s.duplicate(true)
	var path := "user://wrr-home-test.save"
	if not c.save_game(path):
		fail("Could not checkpoint the unfinished episode.")
		return
	var cold := C.new()
	if not cold.load_game(path) or cold.s != copy:
		fail("Cold Continue lost a partial episode.")
		return
	c = cold
	if not c.complete_home_episode(1) or c.s.slot != 1 or c.s.relation != 2:
		fail("The first episode did not commit its choice and spend exactly one slot.")
		return
	if c.complete_home_episode(0) or c.s.slot != 1:
		fail("The apartment episode could double-award its benefit.")
		return
	c.s.day = C.DAYS[1]
	c.rest()
	if not c.can_start_home_episode() or c.home_episode().tasks == should_be.tasks:
		fail("Octavia aging did not unlock distinct household tasks.")
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS: age-specific home tasks, true partial resume, choice and one-slot commit")
	quit()

func fail(why: String) -> void:
	push_error(why)
	quit(1)
