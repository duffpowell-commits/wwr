extends SceneTree

func _initialize() -> void:
	var path := "res://scripts/encounter.gd"
	if not ResourceLoader.exists(path):
		fail("Missing authored arena objective rules; campaigns still use the same last-enemy-win fight.")
		return
	var ScriptRes: Script = load(path)
	var r = ScriptRes.new()
	r.configure("guard", false)
	var anchor: Vector2 = r.target()
	r.tick(1.0, anchor, [anchor+Vector2(0.3,0)])
	if r.progress > 0.0:
		fail("A contested objective counted as guarded.")
		return
	r.tick(5.0, anchor, [])
	if not r.won() or r.failed():
		fail("Securing the marker did not clear the guard objective.")
		return
	r.configure("relay", true)
	var first: Vector2 = r.target()
	r.tick(1.0, first, [])
	if r.index != 1 or r.target() == first:
		fail("Relay lost the next marker or skipped a stage.")
		return
	r.tick(30.0, first, [])
	if not r.failed():
		fail("A missed relay deadline did not lose the round.")
		return
	r.configure("rounds", false)
	if r.on_wave_clear() or not r.on_wave_clear() or not r.won():
		fail("One clear must not skip the second round.")
		return
	print("PASS: contestable hold, ordered relay deadline, multi-wave clear")
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
