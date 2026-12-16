extends SceneTree
const C = preload("res://scripts/campaign.gd")
func _initialize() -> void:
	var c := C.new()
	var endings: Dictionary = {}
	for n in range(3):
		c.new_game(12)
		c.s.day = 78
		c.s.fund = 1000
		if n == 1: c.s.community_score = 4
		if n == 2:
			for i in range(8): c.s.choices[str(i)] = 1
		if not c.college_day() or not "college" in c.s.note.to_lower() and not "dorm" in c.s.note.to_lower():
			push_error("College credit scene missing")
			quit(1)
			return
		endings[c.s.ending] = true
	if endings.size() != 3:
		push_error("Branch decisions did not change the ending")
		quit(1)
		return
	print("PASS: three outcomes converge on Octavia's first college day")
	quit()
